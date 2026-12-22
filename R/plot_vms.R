#' Visualise a VMS track
#'
#' Takes a Vessel Monitoring System (VMS) track from the `get_vms()` function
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
  # xx <- get_vms(
  #   date_min = "2022-05-01",
  #   flag = "FJ",
  #   date_max = "2022-06-01",
  #   gear = "L"
  # )

  if (!is.null(eez)) {
    show_eez <- TRUE
  }
  vms_extract_clean <-
    vms_extract |>
    tidyr::drop_na(vessel_id, lat, lon360) |>
    dplyr::arrange(datetime) |>
    dplyr::mutate(
      vessel_nickname = glue::glue(
        "{vessel_name} ({stringr::str_sub(vessel_id, start = -4)})"
      )
    )

  mapping <- ggplot2::aes(
    x = lon360,
    y = lat,
    colour = vessel_nickname,
    group = vessel_id
  )

  if (interactive) {
    vms_extract_clean <-
      vms_extract_clean |>
      dplyr::mutate(
        hover = sprintf(
          "Vessel: %s<br>Vessel ID: %s<br>Time: %s<br>Longitude: %.2f\u00B0<br>Latitude: %.2f\u00B0<br>EEZ: %s",
          vessel_name,
          vessel_id,
          format(datetime, "%Y-%m-%d %H:%M"),
          lon360,
          lat,
          eez_code
        )
      )
    mapping <- utils::modifyList(mapping, ggplot2::aes(text = hover))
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
