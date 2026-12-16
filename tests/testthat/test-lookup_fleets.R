skip_on_ci()

test_that("fleet lookup table returns tibble", {
  res <- lookup_fleets()
  expect_s3_class(res, "tbl_df")
  expect_s3_class(res, "tbl")
  expect_s3_class(res, "data.frame")
  expect_equal(
    colnames(res),
    c("flag_code", "gear_code", "fleet_code", "fleet_name")
  )
  expect_true(nrow(res) > 0)
})

test_that("fleet lookup table correctly filters tibble", {
  res1 <- lookup_fleets(fleet = "AU")
  res2 <- lookup_fleets(fleet = "DW")
  res3 <- lookup_fleets(fleet = c("US", "HW"))
  expect_s3_class(res1, "tbl_df")
  expect_s3_class(res1, "tbl")
  expect_s3_class(res1, "data.frame")
  expect_s3_class(res2, "tbl_df")
  expect_s3_class(res2, "tbl")
  expect_s3_class(res2, "data.frame")
  expect_s3_class(res3, "tbl_df")
  expect_s3_class(res3, "tbl")
  expect_s3_class(res3, "data.frame")
  expect_equal(
    colnames(res1),
    c("flag_code", "gear_code", "fleet_code", "fleet_name")
  )
  expect_equal(
    colnames(res2),
    c("flag_code", "gear_code", "fleet_code", "fleet_name")
  )
  expect_equal(
    colnames(res3),
    c("flag_code", "gear_code", "fleet_code", "fleet_name")
  )
  expect_true(nrow(res1) > 0)
  expect_true(nrow(res2) > 0)
  expect_true(nrow(res3) > 0)
})
