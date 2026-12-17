# needed if we want github actions to pass
skip_on_ci()

test_year <- 2020:2021
test_flag <- c("FJ", "PH")

test_extract <- get_aggregated_catch(flag = test_flag[1], year = test_year[1])
test_extract_sch <- get_aggregated_catch(
  flag = test_flag[1],
  year = test_year[1],
  group_schools = FALSE
)
test_extract2 <- get_aggregated_catch(flag = test_flag, year = test_year)
test_extract_sch2 <- get_aggregated_catch(
  flag = test_flag,
  year = test_year,
  group_schools = FALSE
)

expected_colnames <-
  c(
    "flag_code",
    "gear_code",
    "sp_code",
    "year",
    "month",
    "catch_mt",
    "lat",
    "lon360",
    "latlon_res"
  )


test_that("returns a tibble", {
  expect_s3_class(test_extract, "tbl_df")
  expect_s3_class(test_extract_sch, "tbl_df")
  expect_s3_class(test_extract2, "tbl_df")
  expect_s3_class(test_extract_sch2, "tbl_df")
})

test_that("has correct columns", {
  expect_named(test_extract, expected_colnames)
  expect_named(test_extract2, expected_colnames)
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
})

test_that("sum of school grouping is equal to ungrouped summed", {
  expect_equal(
    sum(test_extract$catch_mt, na.rm = TRUE),
    sum(test_extract_sch$catch_mt, na.rm = TRUE)
  )
  expect_equal(
    sum(test_extract2$catch_mt, na.rm = TRUE),
    sum(test_extract_sch2$catch_mt, na.rm = TRUE)
  )
})


test_that("filtering works correctly", {
  catch_filter2 <-
    test_extract2 |>
    dplyr::filter(flag_code == test_flag[1], year == test_year[1]) |>
    dplyr::pull(catch_mt) |>
    sort()

  catch_filter <-
    test_extract |>
    dplyr::pull(catch_mt) |>
    sort()

  catch_filter_sch2 <-
    test_extract_sch2 |>
    dplyr::filter(flag_code == test_flag[1], year == test_year[1]) |>
    dplyr::pull(catch_mt) |>
    sort()

  catch_filter_sch <-
    test_extract_sch |>
    dplyr::pull(catch_mt) |>
    sort()

  expect_equal(catch_filter, catch_filter2)
  expect_equal(catch_filter_sch, catch_filter_sch2)
})
