# tests/testthat/test-get_aggregated_catch.R
#
# Requires: testthat (>= 3.2.0), DBI, duckdb, dplyr, tibble, withr
#
# Strategy
#  1. Integration-style tests: `db_query()` is mocked to run the *real* generated SQL
#     against an in-memory DuckDB holding a tiny, hand-checkable fixture.
#  2. SQL-structure tests: `db_query()` is mocked to return the SQL string itself.

skip_if_not_installed("duckdb")
skip_if_not_installed("DBI")

# Fixture ---------------------------------------------------------------------

#' Build the fixture DB, mock the package's DB-facing functions, and clean up
#' when the calling test finishes.
local_test_db <- function(env = parent.frame()) {
  # shared_home = FALSE keeps tests from reading/writing the user's ~/.duckdb
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con, shutdown = TRUE), envir = env)
  DBI::dbExecute(con, "CREATE SCHEMA best")

  # this is the format that is within the db
  agg <- tibble::tribble(
    ~A_BEST_ID , ~FLAG_CODE , ~FLEET_CODE , ~GEAR_CODE , ~YY  , ~MM , ~latd , ~lond  , ~in_wcpfc_area ,
             1 , "AU"       , "F1"        , "L"        , 2020 ,   1 , -10.5 ,  150.5 ,              1 ,
             2 , "AU"       , "F2"        , "L"        , 2020 ,   1 , -10.5 ,  150.5 ,              1 ,
             3 , "JP"       , "F3"        , "S"        , 2021 ,   2 ,   5.5 , -170.5 ,              1 ,
             4 , "US"       , ""          , "P"        , 2021 ,   3 ,   0.5 , -120.0 ,              0 ,
             5 , "KR"       , "F5"        , "L"        , 2022 ,   4 , -20.5 ,  160.5 ,              1
  )

  catch <- tibble::tribble(
    ~A_BEST_ID , ~SP_CODE , ~SP_MT ,
             1 , "SKJ"    ,     10 ,
             1 , "YFT"    ,      5 ,
             2 , "SKJ"    ,     20 ,
             3 , "SKJ"    ,    100 ,
             4 , "BET"    ,      7 ,
             5 , "BET"    ,      3 ,
             5 , "SKJ"    ,      2
  )

  DBI::dbWriteTable(con, DBI::Id("best", "A_BEST_AGG"), agg)
  DBI::dbWriteTable(con, DBI::Id("best", "A_BEST_AGG_CATCH"), catch)

  testthat::local_mocked_bindings(
    db_query = function(sql, ...) tibble::as_tibble(DBI::dbGetQuery(con, sql)),
    lookup_gears = function(...) tibble::tibble(GEAR_CODE = c("L", "S", "P")),
    .env = env
  )
  invisible(con)
}

#' Run the function against the fixture, returning a deterministically ordered tibble
run <- function(...) {
  get_aggregated_catch(...) |>
    dplyr::arrange(dplyr::across(dplyr::any_of(c(
      "year",
      "flag_code",
      "fleet_code",
      "sp_code"
    ))))
}

# Output structure ------------------------------------------------------------

test_that("default output has the expected columns and types", {
  local_test_db()
  out <- run()

  expect_s3_class(out, "data.frame")
  expect_named(
    out,
    c(
      "flag_code",
      "gear_code",
      "sp_code",
      "year",
      "month",
      "catch_mt",
      "lat",
      "lon360"
    )
  )
  expect_type(out$catch_mt, "double")
  expect_type(out$lat, "double")
  expect_type(out$lon360, "double")
})

test_that("default call returns only WCPFC-area rows with correct catch totals", {
  local_test_db()
  out <- run()

  expect_setequal(out$flag_code, c("AU", "JP", "KR")) # US row is outside WCPFC
  expect_equal(sum(out$catch_mt), 140) # 10 + 5 + 20 + 100 + 3 + 2
})

test_that("catch is summed correctly within a cell when fleets are grouped", {
  local_test_db()
  out <- run(flag = "AU")

  # AU F1 + F2 share a cell, so SKJ = 10 + 20 and YFT = 5
  expect_equal(nrow(out), 2)
  expect_equal(out$catch_mt[out$sp_code == "SKJ"], 30)
  expect_equal(out$catch_mt[out$sp_code == "YFT"], 5)
})

test_that("longitudes are converted to 0-360 and latitudes are unchanged", {
  local_test_db()
  out <- run()

  expect_true(all(out$lon360 >= 0 & out$lon360 <= 360))
  # AU and KR have one row per species in the same cell, so compare distinct values
  expect_equal(unique(out$lon360[out$flag_code == "JP"]), 189.5) # -170.5 + 360
  expect_equal(unique(out$lon360[out$flag_code == "AU"]), 150.5) # unchanged
  expect_equal(unique(out$lat[out$flag_code == "KR"]), -20.5)
})

# Grouping --------------------------------------------------------------------

test_that("group_species = TRUE collapses species and drops sp_code", {
  local_test_db()
  out <- run(group_species = TRUE, flag = "AU")

  expect_false("sp_code" %in% names(out))
  expect_equal(nrow(out), 1)
  expect_equal(out$catch_mt, 35) # 10 + 5 + 20
})

test_that("group_fleets = FALSE keeps fleets separate and adds fleet_code", {
  local_test_db()
  out <- run(group_fleets = FALSE, group_species = TRUE, flag = "AU")

  expect_true("fleet_code" %in% names(out))
  expect_setequal(out$fleet_code, c("F1", "F2"))
  expect_equal(out$catch_mt[out$fleet_code == "F1"], 15)
  expect_equal(out$catch_mt[out$fleet_code == "F2"], 20)
})

test_that("empty fleet codes are returned as NA when fleets are not grouped", {
  local_test_db()
  out <- run(group_fleets = FALSE, in_wcpfc = FALSE)

  expect_true(is.na(out$fleet_code))
})

test_that("grouping never changes total catch", {
  local_test_db()
  totals <- c(
    sum(run()$catch_mt),
    sum(run(group_species = TRUE)$catch_mt),
    sum(run(group_fleets = FALSE)$catch_mt),
    sum(run(group_species = TRUE, group_fleets = FALSE)$catch_mt)
  )
  expect_equal(totals, rep(140, 4))
})

# Include filters -------------------------------------------------------------

test_that("year filter works for single and multiple years", {
  local_test_db()

  expect_setequal(run(year = 2020)$year, 2020)
  expect_setequal(run(year = c(2020, 2022))$year, c(2020, 2022))
  expect_equal(nrow(run(year = 1999)), 0)
})

test_that("flag filter works", {
  local_test_db()

  expect_setequal(run(flag = "JP")$flag_code, "JP")
  expect_setequal(run(flag = c("JP", "KR"))$flag_code, c("JP", "KR"))
})

test_that("fleet filter works", {
  local_test_db()
  out <- run(fleet = "F1", group_fleets = TRUE)

  expect_equal(sum(out$catch_mt), 15) # only F1's SKJ + YFT
})

test_that("gear filter works", {
  local_test_db()

  expect_setequal(run(gear = "S")$gear_code, "S")
  expect_setequal(run(gear = c("L", "S"))$gear_code, c("L", "S"))
})

test_that("species filter works and catch only includes the selected species", {
  local_test_db()
  out <- run(species = "SKJ")

  expect_setequal(out$sp_code, "SKJ")
  expect_equal(sum(out$catch_mt), 132) # 10 + 20 + 100 + 2
})

test_that("group_species sums only the selected species", {
  local_test_db()
  out <- run(species = c("SKJ", "YFT"), group_species = TRUE)

  expect_equal(sum(out$catch_mt), 137) # all WCPFC catch bar BET (3)
})

# Exclude filters -------------------------------------------------------------

test_that("exclude_flag removes the selected flags", {
  local_test_db()
  out <- run(exclude_flag = c("AU", "JP"))

  expect_setequal(out$flag_code, "KR")
})

test_that("exclude_gear removes the selected gears", {
  local_test_db()
  out <- run(exclude_gear = "S")

  expect_false("S" %in% out$gear_code)
  expect_equal(sum(out$catch_mt), 40) # 140 minus the 100 t of S gear
})

test_that("exclude_species removes the selected species", {
  local_test_db()
  out <- run(exclude_species = "SKJ")

  expect_false("SKJ" %in% out$sp_code)
  expect_equal(sum(out$catch_mt), 8) # YFT 5 + BET 3
})

test_that("include and exclude filters combine (include minus exclude)", {
  local_test_db()
  out <- run(flag = c("AU", "KR"), exclude_species = "YFT")

  expect_setequal(out$flag_code, c("AU", "KR"))
  expect_false("YFT" %in% out$sp_code)
  expect_equal(sum(out$catch_mt), 35) # AU SKJ 30 + KR BET 3 + KR SKJ 2
})

test_that("all filters together can return an empty result", {
  local_test_db()
  out <- run(flag = "AU", gear = "S")

  expect_equal(nrow(out), 0)
})

# WCPFC area ------------------------------------------------------------------

test_that("in_wcpfc = NULL applies no area filter", {
  local_test_db()
  out <- run(in_wcpfc = NULL)

  expect_true("US" %in% out$flag_code)
  expect_equal(sum(out$catch_mt), 147)
})

test_that("in_wcpfc = FALSE returns only non-WCPFC rows", {
  local_test_db()
  out <- run(in_wcpfc = FALSE)

  # NB: FALSE means "outside the convention area", not "no filter"
  expect_setequal(out$flag_code, "US")
  expect_equal(sum(out$catch_mt), 7)
})

# Input validation ------------------------------------------------------------

test_that("invalid gear codes are rejected", {
  local_test_db()

  expect_error(get_aggregated_catch(gear = "ZZZ"), "Unknown gear code")
  # partially invalid input must also fail, not be silently dropped
  expect_error(get_aggregated_catch(gear = c("L", "ZZZ")), "ZZZ")
  expect_error(get_aggregated_catch(gear = c("L", "YYY", "ZZZ")), "YYY, ZZZ")
})

# SQL structure (no database needed) ------------------------------------------

local_sql_capture <- function(env = parent.frame()) {
  testthat::local_mocked_bindings(
    db_query = function(sql, ...) as.character(sql),
    lookup_gears = function(...) tibble::tibble(GEAR_CODE = c("L", "S", "P")),
    .env = env
  )
}

test_that("SQL selects from the A_BEST tables", {
  local_sql_capture()
  sql <- get_aggregated_catch()

  expect_match(sql, "best.A_BEST_AGG_CATCH", fixed = TRUE)
  expect_match(sql, "best.A_BEST_AGG ", fixed = TRUE)
})

test_that("species and fleet columns appear in SELECT and GROUP BY only when not grouped", {
  local_sql_capture()

  default_sql <- get_aggregated_catch()
  expect_match(default_sql, "SP_CODE AS sp_code", fixed = TRUE)
  expect_no_match(default_sql, "FLEET_CODE, '') AS fleet_code", fixed = TRUE)

  flipped_sql <- get_aggregated_catch(
    group_species = TRUE,
    group_fleets = FALSE
  )
  expect_no_match(flipped_sql, "SP_CODE AS sp_code", fixed = TRUE)
  expect_match(
    flipped_sql,
    "NULLIF(FLEET_CODE, '') AS fleet_code",
    fixed = TRUE
  )
})

test_that("supplied filter values appear in the SQL", {
  local_sql_capture()
  sql <- get_aggregated_catch(
    year = 2021,
    flag = "JP",
    species = "SKJ",
    exclude_gear = "S"
  )

  expect_match(sql, "2021", fixed = TRUE)
  expect_match(sql, "JP", fixed = TRUE)
  expect_match(sql, "SKJ", fixed = TRUE)
})

test_that("`...` is passed through to db_query()", {
  testthat::local_mocked_bindings(
    db_query = function(sql, ...) list(...),
    lookup_gears = function(...) tibble::tibble(GEAR_CODE = "L")
  )

  expect_equal(
    get_aggregated_catch(server = "test_server"),
    list(server = "test_server")
  )
})

test_that("show_sql = TRUE calls .clean_sql(), and FALSE does not", {
  called <- FALSE
  testthat::local_mocked_bindings(
    db_query = function(sql, ...) tibble::tibble(),
    lookup_gears = function(...) tibble::tibble(GEAR_CODE = "L"),
    .clean_sql = function(sql) called <<- TRUE
  )

  get_aggregated_catch(show_sql = FALSE)
  expect_false(called)

  get_aggregated_catch(show_sql = TRUE)
  expect_true(called)
})
