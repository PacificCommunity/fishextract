#' Plot aggregated catch as scatterpies on a Pacific basemap
#'
#' Aggregates catch data by location (and optionally by colour and facet
#' variables), then plots each location as a pie chart ("scatterpie") whose
#' radius is proportional to total catch and whose wedges show the
#' proportional breakdown of `colour_by`. A size legend is added
#' automatically, and the plot can optionally be faceted.
#'
#' @param aggregated_data A data frame of catch data with, at minimum,
#'   `lat`, `lon360` and `catch_mt` columns.
#' @param var A string to indicate the column used for plotting
#' @param colour_by <[`data-masked`][rlang::args_data_masking]> Column used
#'   to fill and split each pie into wedges (e.g. species code). Set to
#'   `NULL` to omit colour splitting and plot single-colour pies.
#' @param facet_by <[`data-masked`][rlang::args_data_masking]> Optional
#'   column to facet the plot by (e.g. year, gear type). Defaults to `NULL`
#'   (no faceting).
#' @param pie_radius Numeric scalar; multiplier applied to pie and legend
#'   circle radii. Defaults to `1`.
#' @param alpha Numeric scalar; fill transparency for the pie wedges.
#'   Defaults to `1`.
#' @param xlim Numeric vector of length 2 giving longitude limits (0--360
#'   convention). Defaults to `c(100, 292)`.
#' @param ylim Numeric vector of length 2 giving latitude limits. Defaults
#'   to `c(-62, 60)`.
#' @param lim_buffer Numeric. Buffer around the outermost data points. Defaults to `0.1`.
#' @param water_fill Character string. Fill colour of the water.
#' @param var_lab Character string. Title of the legend (Optional).
#' @param cell_size Numeric. Gridcell size in degrees.
#'
#' @return A `ggplot` object.
#'
#' @examples
#'\dontrun{
#' agg_catch <- get_aggregated_catch(year = 2020:2023, species = c("YFT", "SKJ"))
#' plot_aggregate(agg_catch)
#' plot_aggregate(agg_catch, colour_by = sp_code, facet_by = year)
#'}
#'
#' @export
plot_aggregate <- function(
  aggregated_data,
  var = "catch_mt",
  colour_by = NULL,
  facet_by = NULL,
  pie_radius = NULL,
  alpha = 1,
  xlim = NULL,
  ylim = NULL,
  lim_buffer = 0.1,
  water_fill = "white",
  var_lab = NULL,
  cell_size = 5
) {
  if (
    !is.numeric(cell_size) ||
      length(cell_size) != 1 ||
      !is.finite(cell_size) ||
      cell_size <= 0
  ) {
    cli::cli_abort("{.arg cell_size} must be a single positive number.")
  }
  .pad_range <- function(x, buffer, min_width = 20) {
    rng <- range(x, finite = TRUE)
    pad <- buffer * max(diff(rng), min_width)
    c(rng[1] - pad, rng[2] + cell_size + pad)
  }

  xlim <- xlim %||%
    .pad_range(lon_to_360(aggregated_data$lon360), lim_buffer)
  ylim <- ylim %||% .pad_range(aggregated_data$lat, lim_buffer)

  # legend position
  x0 <- max(xlim) - 0.2 * diff(xlim)
  y0 <- min(ylim) + 0.05 * diff(ylim)

  facet_by <- rlang::enquo(facet_by)
  colour_by <- rlang::enquo(colour_by)
  has_colour <- !rlang::quo_is_null(colour_by)
  colour_var <- if (has_colour) rlang::as_name(colour_by)
  facet_var <- if (!rlang::quo_is_null(facet_by)) rlang::as_name(facet_by)

  fill_values <- if (has_colour) lookup_colour(colour_var)
  fill_labels <- if (has_colour) label_lookup(colour_var)

  lookup_title <- c(
    "catch_mt" = "Total catch (mt)",
    "hooks_n" = "# Hooks",
    "days" = "# days",
    "sets" = "# sets"
  )
  variable_label <- var_lab %||% unname(lookup_title[var])

  group_vars <- c("lat", "lon360", colour_var, facet_var)
  pie_vars <- setdiff(group_vars, colour_var)

  pie_data <-
    aggregated_data |>
    dplyr::filter(is.finite(.data$lat), is.finite(.data$lon360)) |>
    dplyr::summarise(
      yval = sum(.data[[var]], na.rm = TRUE),
      .by = dplyr::all_of(group_vars)
    ) |>
    dplyr::filter(.data$yval > 0) |>
    dplyr::mutate(
      total_yval = sum(.data$yval),
      r = sqrt(.data$total_yval) / 150,
      prop = .data$yval / .data$total_yval,
      end = cumsum(.data$prop) * 2 * pi,
      start = dplyr::lag(.data$end, default = 0),
      .by = dplyr::all_of(pie_vars)
    ) |>
    dplyr::arrange(
      dplyr::desc(.data$r),
      dplyr::pick(dplyr::all_of(pie_vars))
    ) |>
    dplyr::mutate(draw_id = dplyr::row_number())

  if (nrow(pie_data) == 0) {
    cli::cli_abort("No rows with `{var}` > 0 to plot.")
  }

  auto_scale <- 0.04 * min(diff(xlim), diff(ylim)) / max(pie_data$r)
  pie_radius <- auto_scale * (pie_radius %||% 1)

  p <- plot_pacific(xlim = xlim, ylim = ylim, water_fill = water_fill)
  offset <- cell_size / 2
  if (has_colour) {
    p <-
      p +
      ggforce::geom_arc_bar(
        mapping = ggplot2::aes(
          x0 = .data$lon360 + offset,
          y0 = .data$lat + offset,
          r0 = 0,
          r = .data$r * pie_radius,
          start = .data$start,
          end = .data$end,
          fill = !!colour_by,
          group = .data$draw_id
        ),
        data = pie_data,
        colour = "black",
        linewidth = 0.2,
        alpha = alpha,
        inherit.aes = FALSE
      ) +
      .build_size_legend_geom(
        pie_data,
        x0 = x0,
        y0 = y0,
        pie_radius = pie_radius
      ) +
      ggplot2::labs(fill = NULL)

    if (!is.null(fill_values)) {
      p <-
        p +
        ggplot2::scale_fill_manual(
          values = fill_values,
          labels = fill_labels %||% ggplot2::waiver()
        )
    }
  } else {
    tile_layer <-
      ggplot2::geom_tile(
        mapping = ggplot2::aes(
          x = .data$lon360 + offset,
          y = .data$lat + offset,
          fill = .data$total_yval
        ),
        data = pie_data,
        width = cell_size,
        height = cell_size,
        inherit.aes = FALSE
      )

    # draw tiles beneath the land layers
    p$layers <- append(p$layers, list(tile_layer), after = 0)

    p <-
      p +
      ggplot2::scale_fill_viridis_c(
        name = variable_label,
        transform = "log10",
        labels = scales::label_number(scale_cut = scales::cut_short_scale())
      )
  }

  .add_optional_facet(p, facet_by = facet_var, facet_scales = "fixed")
}
