skip_on_ci()

expected_col_names <-
  c(
    "vessel_id",
    "vessel_name",
    "gear_code",
    "lat",
    "lon360",
    "datetime",
    "year",
    "activity_code",
    "trip_id",
    "eez_code",
    "flag_code",
    "data_source"
  )


test_that("vms extracts for a given flag", {
  res1 <- get_vms(flag = "FJ", date_min = "2022-01-01", date_max = "2024-12-31")
  res2 <- get_vms(
    flag = c("FJ", "TO"),
    date_min = "2022-01-01",
    date_max = "2024-12-31"
  )
  expect_s3_class(res1, "tbl_df")
  expect_s3_class(res1, "tbl")
  expect_s3_class(res1, "data.frame")
  expect_s3_class(res2, "tbl_df")
  expect_s3_class(res2, "tbl")
  expect_s3_class(res2, "data.frame")
  expect_equal(colnames(res1), expected_col_names)
  expect_equal(colnames(res2), expected_col_names)
  expect_true(nrow(res1) > 0)
  expect_true(nrow(res2) > 0)
  expect_equal(unique(res1$flag_code), "FJ")
  expect_equal(sort(unique(res2$flag_code)), c("FJ", "TO"))
})


test_that("vms correctly filters for year", {
  res1 <- get_vms(flag = "FJ", year = 2019, gear = "L")
  expect_s3_class(res1, "tbl_df")
  expect_in(
    unique(format(as.Date(res1$datetime, format = "%d/%m/%Y"), "%Y")),
    c(2019, 2020)
  )
  expect_equal(unique(res1$year), 2019)
  expect_equal(unique(res1$flag_code), "FJ")
})
