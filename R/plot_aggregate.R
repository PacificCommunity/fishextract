#' Plot aggregated catch as scatterpies on a Pacific basemap
#'
#' Aggregates catch data by location (and optionally by colour and facet
#' variables), then plots each location as a pie chart ("scatterpie") whose
#' radius is proportional to total catch and whose wedges show the
#' proportional breakdown of `colour_by`. A size legend is added
#' automatically, and the plot can optionally be faceted.
#'
#' @param aggregated_data A data frame of catch data with, at minimum,
#'   `latd`, `lond` and `sum_catch_mt` columns.
#' @param var A string to indicate the column used for plotting
#' @param var_lab A string to indicate the title used in the legend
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
#' @param cell_size Numeric. Gridcell size in degrees. If NULL it is inferred from the data
#'
#' @return A `ggplot` object.
#'
#' @examples
#'
#' agg_catch <- get_aggregated_catch(year = 2020:2023, species = c("YFT", "SKJ"))
#' plot_aggregate(agg_catch)
#' plot_aggregate(agg_catch, colour_by = SP_CODE, facet_by = year)
#'
#'
#' @export
plot_aggregate <- function(
  aggregated_data,
  var = "sum_catch_mt",
  colour_by = NULL,
  facet_by = NULL,
  pie_radius = NULL,
  alpha = 1,
  xlim = NULL,
  ylim = NULL,
  lim_buffer = 0.1,
  water_fill = "white",
  var_lab = NULL,
  cell_size = NULL
) {
  # smallest gap between unique values, or 1 degree if there is only one value
  .grid_res <- function(x) {
    res <- suppressWarnings(min(diff(sort(unique(x)))))
    if (is.finite(res)) res else 1
  }

  cell_size <- cell_size %||% .grid_res(aggregated_data$latd)
  offset <- cell_size / 2

  .pad_range <- function(x, buffer, min_width = 20) {
    rng <- range(x, na.rm = TRUE)
    rng + c(-cell_size, cell_size) * buffer * max(diff(rng), min_width)
  }

  xlim <- xlim %||%
    .pad_range(lon_to_360(aggregated_data$lond), lim_buffer)
  ylim <- ylim %||% .pad_range(aggregated_data$latd, lim_buffer)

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
    "sum_catch_mt" = "Total catch (mt)",
    "hhooks" = "# Hooks",
    "days" = "# days",
    "sets" = "# sets"
  )
  variable_label <- var_lab %||% unname(lookup_title[var])

  group_vars <- c("latd", "lond", colour_var, facet_var)
  pie_vars <- setdiff(group_vars, colour_var)

  pie_data <-
    aggregated_data |>
    dplyr::filter(is.finite(latd), is.finite(lond)) |>
    dplyr::summarise(
      yval = sum(.data[[var]], na.rm = TRUE),
      .by = dplyr::all_of(group_vars)
    ) |>
    dplyr::filter(yval > 0) |>
    dplyr::mutate(
      lond_360 = lon_to_360(lond),
      total_yval = sum(yval),
      r = sqrt(total_yval) / 150,
      prop = yval / total_yval,
      end = cumsum(prop) * 2 * pi,
      start = dplyr::lag(end, default = 0),
      .by = dplyr::all_of(pie_vars)
    ) |>
    dplyr::arrange(dplyr::desc(r), dplyr::pick(dplyr::all_of(pie_vars))) |>
    dplyr::mutate(draw_id = dplyr::row_number())

  if (nrow(pie_data) == 0) {
    cli::cli_abort("No rows with `{var}` > 0 to plot.")
  }

  # auto-calculate the pie radius if it isn't provided
  pie_radius <- pie_radius %||%
    (0.04 * min(diff(xlim), diff(ylim)) / max(pie_data$r))

  p <- plot_pacific(xlim = xlim, ylim = ylim, water_fill = water_fill)

  if (has_colour) {
    p <-
      p +
      ggforce::geom_arc_bar(
        mapping = ggplot2::aes(
          x0 = lond_360 + offset,
          y0 = latd + offset,
          r0 = 0,
          r = r * pie_radius,
          start = start,
          end = end,
          fill = !!colour_by,
          group = draw_id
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
          x = lond_360 + offset,
          y = latd + offset,
          fill = total_yval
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
