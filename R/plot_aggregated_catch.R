#' @inheritParams plot_aggregate
#' @rdname plot_aggregate
#' @export
plot_aggregated_catch <- function(
  aggregated_data,
  colour_by = NULL,
  facet_by = NULL,
  pie_radius = NULL,
  alpha = 1,
  xlim = NULL,
  ylim = NULL,
  lim_buffer = 0.1,
  water_fill = "white"
) {
  .Deprecated("plot_aggregate")

  plot_aggregate(
    aggregated_data,
    var = "sum_catch_mt",
    colour_by = {{ colour_by }},
    facet_by = {{ facet_by }},
    pie_radius = pie_radius,
    alpha = alpha,
    xlim = xlim,
    ylim = ylim,
    lim_buffer = lim_buffer,
    water_fill = water_fill
  )
}
