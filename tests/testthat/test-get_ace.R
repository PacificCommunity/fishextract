test_ocean <- "WX"
test_year <- 2024

# Replace with your own connection check. A top-level skip skips the whole file.
skip_if_not(db_available())

# One extract shared by every test, rather than a database call per test
ungrouped <- get_ace(ocean = test_ocean, year = test_year)

# Compare a grouped extract against a manual re-sum of the ungrouped one
expect_grouping_matches <- function(grouped, dropped) {
  expect_false(any(dropped %in% names(grouped)))

  # Same columns and row order on both sides
  tidy <- function(x) {
    x |>
      dplyr::select(dplyr::all_of(names(grouped))) |>
      dplyr::arrange(dplyr::pick(-catch_mt))
  }

  manual <- ungrouped |>
    dplyr::summarise(
      catch_mt = sum(catch_mt),
      .by = -c(dplyr::all_of(dropped), catch_mt)
    )

  expect_equal(tidy(grouped), tidy(manual))
  # Total catch is conserved (no rows silently dropped)
  expect_equal(sum(grouped$catch_mt), sum(ungrouped$catch_mt))
}

test_that("get_ace returns a well-formed tibble", {
  expect_s3_class(ungrouped, "tbl_df")
  expect_setequal(
    names(ungrouped),
    c(
      "ocean_code",
      "flag_code",
      "gear_code",
      "species_code",
      "year",
      "catch_mt",
      "data_source"
    )
  )
  expect_gt(nrow(ungrouped), 0)
  expect_false(anyNA(ungrouped$catch_mt))
  expect_true(all(ungrouped$catch_mt >= 0))
})

test_that("year filter is enforced by the DB query", {
  expect_true(all(ungrouped$year == test_year))

  years <- c(test_year, test_year + 1)
  out_multi <- get_ace(ocean = test_ocean, year = years)
  expect_true(all(out_multi$year %in% years))
})

test_that("ocean filter is enforced by the DB query", {
  expect_true(all(ungrouped$ocean_code == test_ocean))
})

test_that("group_species = TRUE matches manual aggregation", {
  grouped <- get_ace(ocean = test_ocean, year = test_year, group_species = TRUE)
  expect_grouping_matches(grouped, "species_code")
})

test_that("group_flags = TRUE matches manual aggregation", {
  grouped <- get_ace(ocean = test_ocean, year = test_year, group_flags = TRUE)
  expect_grouping_matches(grouped, "flag_code")
})

test_that("grouping several fields at once matches manual aggregation", {
  grouped <- get_ace(
    ocean = test_ocean,
    year = test_year,
    group_species = TRUE,
    group_flags = TRUE
  )
  expect_grouping_matches(grouped, c("species_code", "flag_code"))
})

test_that("a gear filter returns exactly the matching rows", {
  gear <- ungrouped$gear_code[1]
  narrow <- get_ace(ocean = test_ocean, year = test_year, gear = gear)
  matching <- ungrouped[ungrouped$gear_code == gear, ]

  expect_true(all(narrow$gear_code == gear))
  expect_equal(nrow(narrow), nrow(matching))
  expect_equal(sum(narrow$catch_mt), sum(matching$catch_mt))
})
