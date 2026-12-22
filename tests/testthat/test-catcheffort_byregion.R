skip_on_ci()

bb <- tibble::tribble(
  ~region_id , ~lon , ~lat ,
  "1"        ,  110 ,   -0 ,
  "1"        ,  110 ,   20 ,
  "1"        ,  150 ,   20 ,
  "1"        ,  150 ,    0 ,
  "2"        ,  160 ,   -0 ,
  "2"        ,  160 ,   -5 ,
  "2"        ,  190 ,   -5 ,
  "2"        ,  190 ,  -10 ,
  "2"        ,  200 ,  -10 ,
  "2"        ,  200 ,    0
)

x <- get_aggregated_catcheffort(
  flag = "KI",
  year = 2020:2025,
  species = "YFT",
  gear = c("L", "S"),
  group_schools = FALSE
)
x_groupSCH <- get_aggregated_catcheffort(
  flag = "KI",
  year = 2020:2025,
  species = "YFT",
  gear = c("L", "S"),
  group_schools = TRUE
)
x_groupSPP <- get_aggregated_catcheffort(
  flag = "KI",
  year = 2020:2025,
  species = "YFT",
  gear = c("L", "S"),
  group_schools = FALSE,
  group_species = TRUE
)
x_groupSCH_groupSPP <- get_aggregated_catcheffort(
  flag = "KI",
  year = 2020:2025,
  species = "YFT",
  gear = c("L", "S"),
  group_schools = TRUE,
  group_species = TRUE
)
y <- as_region(bb)

out <- catcheffort_byregion(x, y, facet_by = gear_code) |> suppressMessages()
out_groupSCH <-
  catcheffort_byregion(x_groupSCH, y, facet_by = gear_code)
out_groupSPP <-
  catcheffort_byregion(x_groupSPP, y, facet_by = gear_code)
out_groupSCH_groupSPP <-
  catcheffort_byregion(x_groupSCH_groupSPP, y, facet_by = gear_code)

expected_colnames <-
  c(
    "region_id",
    "sp_code",
    "gear_code",
    "school_name",
    "year",
    "catch_mt",
    "days_n",
    "sets_n",
    "hooks_n"
  )

test_that("returns a tibble", {
  expect_s3_class(out, "tbl_df")
  expect_s3_class(out_groupSCH, "tbl_df")
  expect_s3_class(out_groupSPP, "tbl_df")
  expect_s3_class(out_groupSCH_groupSPP, "tbl_df")
})


test_that("has correct columns", {
  expect_named(out, expected_colnames, ignore.order = TRUE)
  expect_named(
    out_groupSCH,
    setdiff(expected_colnames, "school_name"),
    ignore.order = TRUE
  )
  expect_named(
    out_groupSPP,
    setdiff(expected_colnames, "sp_code"),
    ignore.order = TRUE
  )
  expect_named(
    out_groupSCH_groupSPP,
    setdiff(expected_colnames, c("sp_code", "school_name")),
    ignore.order = TRUE
  )
})
