#' Visualise a VMS track
#'
#' Maps Vessel Monitoring System (VMS) positions, as returned by [get_vms()],
#' over a Pacific basemap. Tracks are coloured by vessel and can be displayed
#' as a static or interactive plot.
#'
#' @param vms_extract A data frame returned by [get_vms()], containing the
#'   columns `vessel_id`, `vessel_name`, `datetime`, `lat` and `lon360`
#'   (longitude on a 0-360 scale). If `eez_code` is present, it is included in
#'   the hover text when `interactive = TRUE`.
#' @param show_eez Logical. Should Exclusive Economic Zone (EEZ) boundaries be
#'   drawn? Set to `TRUE` automatically if `eez` is supplied.
#' @param eez Character vector of flag codes selecting which EEZs to draw,
#'   passed to the `eez_flag` argument of [plot_pacific()]. If `NULL`
#'   (default), no flag filter is applied.
#' @param show_points Logical. Should individual positions be drawn?
#' @param show_line Logical. Should positions be joined, in time order, into a
#'   track for each vessel?
#' @param show_legend Logical. Should the vessel legend be shown below the plot?
#' @param line_alpha,point_alpha Opacity of the track lines and points, from 0
#'   (transparent) to 1 (opaque).
#' @param interactive Logical. If `TRUE`, return a `plotly` plot with hover text
#'   giving vessel name, vessel ID, time, position and EEZ.
#'
#' @details
#' Rows with a missing `vessel_id`, `lat` or `lon360` are removed before
#' plotting. Legend labels combine the vessel name with the last four
#' characters of the vessel ID. Map limits extend 1° beyond the range of the
#' data.
#'
#' @return A `ggplot` object, or a `plotly` object if `interactive = TRUE`.
#'
#' @seealso [get_vms()], [plot_pacific()]
#'
#' @examples
#' \dontrun{
#' vms <- get_vms() # add your query arguments
#'
#' plot_vms(vms)
#' plot_vms(vms, show_points = FALSE, show_legend = TRUE)
#' plot_vms(vms, interactive = TRUE)
#' }
#'
#' @export
plot_vms <- function(
  vms_extract,
  show_eez = FALSE,
  eez = NULL,
  show_points = TRUE,
  show_line = TRUE,
  show_legend = FALSE,
  line_alpha = 0.5,
  point_alpha = 0.5,
  interactive = FALSE
) {
  if (!is.null(eez)) {
    show_eez <- TRUE
  }
  vms_extract_clean <-
    vms_extract |>
    tidyr::drop_na(.data$vessel_id, .data$lat, .data$lon360) |>
    dplyr::arrange(.data$datetime) |>
    dplyr::mutate(
      vessel_nickname = glue::glue(
        "{vessel_name} ({stringr::str_sub(vessel_id, start = -4)})"
      )
    )

  mapping <- ggplot2::aes(
    x = .data$lon360,
    y = .data$lat,
    colour = .data$vessel_nickname,
    group = .data$vessel_id
  )

  if (interactive) {
    has_eez <- "eez_code" %in% names(vms_extract_clean)

    vms_extract_clean <-
      vms_extract_clean |>
      dplyr::mutate(
        hover = sprintf(
          "Vessel: %s<br>Vessel ID: %s<br>Time: %s<br>Longitude: %.2f\u00B0<br>Latitude: %.2f\u00B0",
          .data$vessel_name,
          .data$vessel_id,
          format(.data$datetime, "%Y-%m-%d %H:%M"),
          .data$lon360,
          .data$lat
        ),
        hover = if (has_eez) {
          paste0(.data$hover, "<br>EEZ: ", .data$eez_code)
        } else {
          .data$hover
        }
      )
    mapping <- utils::modifyList(mapping, ggplot2::aes(text = .data$hover))
  }

  # stops the annoying warning out unused text
  add_layer <- function(geom, alpha) {
    suppressWarnings(geom(mapping, data = vms_extract_clean, alpha = alpha))
  }

  p <-
    plot_pacific(
      xlim = range(vms_extract_clean$lon360) + c(-1, 1),
      ylim = range(vms_extract_clean$lat) + c(-1, 1),
      show_eez = show_eez,
      eez_flag = eez
    ) +
    (if (show_line) add_layer(ggplot2::geom_path, line_alpha)) +
    (if (show_points) add_layer(ggplot2::geom_point, point_alpha)) +
    ggplot2::labs(col = NULL) +
    ggplot2::theme(legend.position = ifelse(show_legend, "bottom", "none"))

  if (interactive) plotly::ggplotly(p, tooltip = "text") else p
}
