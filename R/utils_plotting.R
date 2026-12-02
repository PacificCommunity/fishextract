.add_optional_facet <- function(plot, facet_by = NULL, facet_scales = "free") {
  if (is.null(facet_by)) {
    return(plot)
  }

  facet_lookup <- label_lookup(facet_by)

  plot +
    ggplot2::facet_wrap(
      facet_by,
      scales = facet_scales,
      labeller = if (is.null(facet_lookup)) {
        ggplot2::label_value
      } else {
        ggplot2::as_labeller(facet_lookup)
      }
    )
}

#' @importFrom rlang .data
.build_size_legend_geom <- function(
  pie_data,
  x0,
  y0,
  breaks = NULL,
  pie_radius = 1,
  spacing = 3
) {
  breaks <- breaks %||%
    scales::extended_breaks(n = 3)(c(0, max(pie_data$total_yval)))
  breaks <- breaks[breaks > 0]

  legend_data <- tibble::tibble(catch = sort(breaks, decreasing = TRUE)) |>
    dplyr::mutate(
      r = sqrt(catch) / 150 * pie_radius,
      x0 = x0,
      y_centre = y0 + r,
      y_top = y0 + 2 * r,
      x_lead = x0 + max(r) + spacing
    )

  list(
    ggforce::geom_circle(
      ggplot2::aes(x0 = x0, y0 = y_centre, r = r),
      data = legend_data,
      fill = "grey70",
      colour = "black",
      linewidth = 0.2,
      inherit.aes = FALSE
    ),
    ggplot2::geom_segment(
      ggplot2::aes(x = x0, y = y_top, xend = x_lead, yend = y_top),
      data = legend_data,
      linewidth = 0.2,
      inherit.aes = FALSE
    ),
    ggplot2::geom_text(
      ggplot2::aes(x = x_lead + 0.5, y = y_top, label = scales::comma(catch)),
      data = legend_data,
      hjust = 0,
      size = 3,
      inherit.aes = FALSE
    )
  )
}


add_line <- function(
  plot,
  type,
  x_position,
  y_position,
  colour = "red",
  linewidth = 0.8,
  linetype = "solid"
) {
  layer <-
    ggplot2::geom_path(
      data = .mapping_lines(type),
      ggplot2::aes(x = .data$x, y = .data$y),
      colour = colour,
      linewidth = linewidth,
      linetype = linetype,
      inherit.aes = FALSE
    )

  plot$layers <- append(plot$layers, list(layer), after = 0)

  plot
}

add_text <- function(
  plot,
  type,
  colour = "red",
  size = 5,
  ...
) {
  text <- .mapping_text(type)

  plot +
    ggplot2::geom_text(
      data = text,
      ggplot2::aes(x = .data$x, y = .data$y, label = .data$label),
      colour = colour,
      size = size,
      inherit.aes = FALSE,
      ...
    )
}
