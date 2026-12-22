mock_vms <- function() {
  tibble::tibble(
    vessel_id = c("abc-1111", "abc-1111", "def-2222", NA),
    vessel_name = c("Alpha", "Alpha", "Bravo", "Charlie"),
    datetime = as.POSIXct("2025-01-01", tz = "UTC") + c(3600, 0, 7200, 0),
    lat = c(-10, -12, -8, 0),
    lon360 = c(170, 172, 185, 200),
    eez_code = c("FJ", "FJ", "TO", NA)
  )
}

geoms <- function(p) vapply(p$layers, \(l) class(l$geom)[1], character(1))

hover_text <- function(p) {
  unlist(lapply(plotly::plotly_build(p)$x$data, `[[`, "text"))
}

# Replaces plot_pacific() for one test, recording the arguments it receives
local_spy_pacific <- function(env = parent.frame()) {
  spy <- new.env()
  testthat::local_mocked_bindings(
    plot_pacific = function(...) {
      spy$args <- list(...)
      ggplot2::ggplot()
    },
    .env = env
  )
  spy
}

test_that("returns a ggplot with path and point layers", {
  p <- plot_vms(mock_vms())

  expect_s3_class(p, "ggplot")
  expect_true(all(c("GeomPath", "GeomPoint") %in% geoms(p)))
  expect_no_error(ggplot2::ggplot_build(p))
})

test_that("layers can be switched off", {
  expect_false("GeomPath" %in% geoms(plot_vms(mock_vms(), show_line = FALSE)))
  expect_false(
    "GeomPoint" %in% geoms(plot_vms(mock_vms(), show_points = FALSE))
  )
})

test_that("data are cleaned, ordered and labelled", {
  local_spy_pacific()
  d <- plot_vms(mock_vms())$layers[[1]]$data

  expect_equal(nrow(d), 3)
  expect_false(is.unsorted(d$datetime))
  expect_setequal(
    as.character(d$vessel_nickname),
    c("Alpha (1111)", "Bravo (2222)")
  )
})

test_that("limits and EEZ arguments are passed to plot_pacific()", {
  spy <- local_spy_pacific()

  plot_vms(mock_vms())
  expect_equal(spy$args$xlim, c(169, 186))
  expect_equal(spy$args$ylim, c(-13, -7))
  expect_false(spy$args$show_eez)
  expect_null(spy$args$eez_flag)

  plot_vms(mock_vms(), eez = "FJ")
  expect_true(spy$args$show_eez)
  expect_equal(spy$args$eez_flag, "FJ")
})

test_that("legend is hidden unless requested", {
  expect_equal(plot_vms(mock_vms())$theme$legend.position, "none")
  expect_equal(
    plot_vms(mock_vms(), show_legend = TRUE)$theme$legend.position,
    "bottom"
  )
})

test_that("interactive plot includes EEZ in hover text when available", {
  skip_if_not_installed("plotly")
  p <- plot_vms(mock_vms(), interactive = TRUE)

  expect_s3_class(p, "plotly")
  expect_true(any(grepl("EEZ: FJ", hover_text(p))))
})

test_that("interactive plot works without eez_code", {
  skip_if_not_installed("plotly")
  vms <- dplyr::select(mock_vms(), -eez_code)
  text <- hover_text(plot_vms(vms, interactive = TRUE))

  expect_true(any(grepl("Vessel: Alpha", text)))
  expect_false(any(grepl("EEZ:", text)))
})
