skip_on_ci()

# Fixtures ----------------------------------------------------------------

make_catch <- function() {
  tidyr::expand_grid(
    lon360 = c(150, 155, 160),
    lat = c(-5, 0, 5),
    sp_code = c("YFT", "SKJ"),
    year = 2020:2021
  ) |>
    dplyr::mutate(
      lond = lon360,
      latd = lat,
      catch_mt = seq_len(dplyr::n()) * 10,
      hooks_n = catch_mt * 100
    )
}

layer_geoms <- \(p) purrr::map_chr(p$layers, \(l) class(l$geom)[[1]])

catch <- make_catch()

# Input validation --------------------------------------------------------

test_that("invalid `cell_size` is rejected", {
  purrr::walk(
    list(0, -5, "5", c(5, 10), NA_real_, NULL),
    \(x) expect_error(plot_aggregate(catch, cell_size = x), "cell_size")
  )
})

test_that("errors when there is nothing positive to plot", {
  zero_catch <- dplyr::mutate(catch, catch_mt = 0)
  expect_error(plot_aggregate(zero_catch), "No rows")
})

test_that("non-finite coordinates are dropped rather than plotted", {
  bad <- dplyr::bind_rows(
    catch,
    dplyr::mutate(catch[1, ], lat = NA, lon360 = Inf)
  )
  p <- plot_aggregate(bad, colour_by = sp_code)
  arc_data <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]$data
  expect_true(all(is.finite(arc_data$lat), is.finite(arc_data$lon360)))
})

# Return value ------------------------------------------------------------

test_that("returns a renderable ggplot with and without colour_by", {
  p_colour <- plot_aggregate(catch, colour_by = sp_code)
  p_plain <- plot_aggregate(catch)

  expect_s3_class(p_colour, "ggplot")
  expect_s3_class(p_plain, "ggplot")
  expect_no_error(ggplot2::ggplot_build(p_colour))
  expect_no_error(ggplot2::ggplot_build(p_plain))
})

# Pie branch --------------------------------------------------------------

test_that("colour_by draws arc bars and no tiles", {
  p <- plot_aggregate(catch, colour_by = sp_code)

  expect_contains(layer_geoms(p), "GeomArcBar")
  expect_false("GeomTile" %in% layer_geoms(p))
})

test_that("a manual fill scale is added when a colour lookup exists", {
  local_mocked_bindings(
    lookup_colour = \(x) c(YFT = "gold", SKJ = "steelblue"),
    label_lookup = \(x) c(YFT = "Yellowfin", SKJ = "Skipjack")
  )
  fill_scale <- plot_aggregate(catch, colour_by = sp_code)$scales$get_scales(
    "fill"
  )

  expect_s3_class(fill_scale, "ScaleDiscrete")
  expect_identical(
    fill_scale$get_labels(c("YFT", "SKJ")),
    c("Yellowfin", "Skipjack")
  )
})

test_that("no manual fill scale is added when no colour lookup exists", {
  local_mocked_bindings(
    lookup_colour = \(x) NULL,
    label_lookup = \(x) NULL
  )
  p <- plot_aggregate(catch, colour_by = sp_code)

  expect_null(p$scales$get_scales("fill"))
  expect_no_error(ggplot2::ggplot_build(p))
})

test_that("pie wedges sum to a full circle at every location", {
  p <- plot_aggregate(catch, colour_by = sp_code)
  pies <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]$data

  full_circle <-
    pies |>
    dplyr::summarise(span = sum(end - start), .by = c(lat, lon360)) |>
    dplyr::pull(span)

  expect_equal(full_circle, rep(2 * pi, length(full_circle)))
})

test_that("wedge proportions match the aggregated catch", {
  p <- plot_aggregate(catch, colour_by = sp_code)
  pies <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]$data

  expected <-
    catch |>
    dplyr::summarise(yval = sum(catch_mt), .by = c(lat, lon360, sp_code)) |>
    dplyr::mutate(prop = yval / sum(yval), .by = c(lat, lon360))

  joined <- dplyr::inner_join(
    pies,
    expected,
    by = c("lat", "lon360", "sp_code")
  )
  expect_equal(joined$prop.x, joined$prop.y)
  expect_equal(nrow(joined), nrow(expected))
})

test_that("pie radius scales with total catch", {
  p <- plot_aggregate(catch, colour_by = sp_code)
  pies <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]$data

  one_per_loc <- dplyr::distinct(pies, lat, lon360, r, total_yval)
  expect_equal(one_per_loc$r, sqrt(one_per_loc$total_yval) / 150)
})

test_that("`alpha` is passed to the wedges", {
  p <- plot_aggregate(catch, colour_by = sp_code, alpha = 0.4)
  arc <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]
  expect_equal(arc$aes_params$alpha, 0.4)
})

# Tile branch -------------------------------------------------------------

test_that("without colour_by, tiles sit beneath the other layers", {
  p <- plot_aggregate(catch)

  expect_identical(layer_geoms(p)[[1]], "GeomTile")
  expect_false("GeomArcBar" %in% layer_geoms(p))
})

test_that("tile fill uses a log10 viridis colourbar with the right title", {
  fill_scale <- plot_aggregate(catch)$scales$get_scales("fill")

  expect_s3_class(fill_scale, "ScaleContinuous")
  expect_identical(fill_scale$name, "Total catch (mt)")
  expect_identical(fill_scale$trans$name, "log-10")
})

test_that("legend title follows `var` and `var_lab`", {
  title_of <- \(p) p$scales$get_scales("fill")$name

  expect_identical(title_of(plot_aggregate(catch, var = "hooks_n")), "# Hooks")
  expect_identical(
    title_of(plot_aggregate(catch, var_lab = "Effort")),
    "Effort"
  )
})


# Faceting ----------------------------------------------------------------

test_that("facet_by splits the plot and `NULL` leaves it unfaceted", {
  p_facet <- plot_aggregate(catch, colour_by = sp_code, facet_by = year)
  p_none <- plot_aggregate(catch, colour_by = sp_code)

  expect_false(inherits(p_none$facet, "FacetWrap"))
  expect_s3_class(p_facet$facet, "FacetWrap")
  expect_no_error(ggplot2::ggplot_build(p_facet))
})

test_that("facets get independent pies (one set per facet level)", {
  p <- plot_aggregate(catch, colour_by = sp_code, facet_by = year)
  pies <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]$data

  expect_setequal(pies$year, unique(catch$year))
  expect_equal(
    pies |>
      dplyr::summarise(span = sum(end - start), .by = c(lat, lon360, year)) |>
      dplyr::pull(span),
    rep(2 * pi, dplyr::n_distinct(pies$lat, pies$lon360, pies$year))
  )
})

# Data handling -----------------------------------------------------------

test_that("zero-catch rows are removed before plotting", {
  zeroed <- dplyr::mutate(
    catch,
    catch_mt = dplyr::if_else(sp_code == "SKJ", 0, catch_mt)
  )
  p <- plot_aggregate(zeroed, colour_by = sp_code)
  pies <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]$data

  expect_true(all(pies$yval > 0))
  expect_setequal(pies$sp_code, "YFT")
})

test_that("`draw_id` is unique and ordered largest pie first", {
  p <- plot_aggregate(catch, colour_by = sp_code)
  pies <- p$layers[[which(layer_geoms(p) == "GeomArcBar")]]$data

  expect_equal(pies$draw_id, seq_len(nrow(pies)))
  expect_false(is.unsorted(rev(pies$r)))
})
