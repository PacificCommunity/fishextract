skip_on_ci()

expected_col_names <-
  c(
    "vms_trip_id",
    "vessel_id",
    "departure_date",
    "return_date",
    "departure_port_id",
    "return_port_id",
    "eez_code",
    "year",
    "day_at_sea",
    "day_fishing",
    "month",
    "rfmo",
    "non_fishing_period_applied",
    "flag_code",
    "data_source"
  )


test_that("vms extracts for a given flag", {
  res1 <- get_vms(flag = "FJ")
  res2 <- get_vms(flag = c("FJ", "TO"))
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
