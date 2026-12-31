# needed if we want github actions to pass
skip_on_ci()

test_year <- 2020:2021
test_flag <- c("FJ", "PH")

test_extract <- get_aggregated_catcheffort(
  flag = test_flag[1],
  year = test_year[1]
)
test_extract_sch <- get_aggregated_catcheffort(
  flag = test_flag[1],
  year = test_year[1],
  group_schools = FALSE
)
test_extract_spp <- get_aggregated_catcheffort(
  flag = test_flag[1],
  year = test_year[1],
  group_species = TRUE
)

test_extract2 <- get_aggregated_catcheffort(flag = test_flag, year = test_year)
test_extract_sch2 <- get_aggregated_catcheffort(
  flag = test_flag,
  year = test_year,
  group_schools = FALSE
)
test_extract_spp2 <- get_aggregated_catcheffort(
  flag = test_flag,
  year = test_year,
  group_species = TRUE
)

expected_colnames <-
  c(
    "flag_code",
    "fleet_code",
    "gear_code",
    "year",
    "month",
    "lat",
    "lon360",
    "latlon_res",
    # "catch_mt",
    "vessels_n",
    "days_n",
    "sets_n",
    "hooks_n",
    "catch"
  )


test_that("returns a tibble", {
  expect_s3_class(test_extract, "tbl_df")
  expect_s3_class(test_extract_sch, "tbl_df")
  expect_s3_class(test_extract_spp, "tbl_df")
  expect_s3_class(test_extract2, "tbl_df")
  expect_s3_class(test_extract_sch2, "tbl_df")
  expect_s3_class(test_extract_spp2, "tbl_df")
})

test_that("has correct columns", {
  expect_named(
    test_extract,
    c(expected_colnames),
    ignore.order = TRUE
  )
  expect_named(
    test_extract2,
    c(expected_colnames),
    ignore.order = TRUE
  )
  expect_named(
    test_extract_sch,
    c(expected_colnames, "school_name"),
    ignore.order = TRUE
  )
  expect_named(
    test_extract_sch2,
    c(expected_colnames, "school_name"),
    ignore.order = TRUE
  )

  expect_in("catch_mt", colnames(test_extract_spp |> tidyr::unnest(catch)))
  expect_in("catch_mt", colnames(test_extract_spp2 |> tidyr::unnest(catch)))
  expect_in(
    c("catch_mt", "sp_code"),
    colnames(test_extract |> tidyr::unnest(catch))
  )
  expect_in(
    c("catch_mt", "sp_code"),
    colnames(test_extract2 |> tidyr::unnest(catch))
  )
})

test_that("totals match with and without school columns", {
  value_cols <- c("vessels_n", "days_n", "sets_n", "hooks_n")

  col_sums <- \(x) {
    dplyr::summarise(
      x,
      dplyr::across(dplyr::all_of(value_cols), \(v) sum(v, na.rm = TRUE))
    )
  }
  expect_equal(col_sums(test_extract), col_sums(test_extract_sch))
  # second extract (two flags, two years)
  expect_equal(col_sums(test_extract2), col_sums(test_extract_sch2))
})


test_that("filtering works correctly", {
  value_cols <- c("vessels_n", "days_n", "sets_n", "hooks_n")

  filter_first <- \(x) {
    dplyr::filter(x, flag_code == test_flag[1], year == test_year[1])
  }
  tidy_rows <- \(x) {
    x |>
      dplyr::select(dplyr::all_of(value_cols)) |>
      dplyr::arrange(dplyr::pick(dplyr::everything()))
  }

  expect_equal(tidy_rows(test_extract), tidy_rows(filter_first(test_extract2)))
  expect_equal(
    tidy_rows(test_extract_sch),
    tidy_rows(filter_first(test_extract_sch2))
  )
})
