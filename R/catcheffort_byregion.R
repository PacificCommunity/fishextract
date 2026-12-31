#' Aggregate catch and effort by assessment region
#'
#' Assigns gridded catch and effort data to assessment regions and sums them by
#' region, species and gear. Regions with no data for a given species and gear
#' combination are retained with zeros, so the output is a complete grid.
#'
#' @details
#' Grid cells are assigned to regions using their centre point. The cell size is
#' taken as the smallest gap between unique `lat` values, and each coordinate
#' is shifted by half that gap (`lon360`/`lat` are assumed to be the
#' south-west corner of each cell, and the same resolution is assumed for
#' longitude). Because centres sit away from the cell edges, cells are not
#' lost when a region boundary lies on a grid line (for example, at 150°).
#' Region boundaries that cut through the middle of a cell will assign it to
#' whichever region contains its centre.
#'
#' Cells are matched with [sf::st_within()], so any cell centre falling
#' exactly on a region boundary, or outside every region, is dropped.
#'
#' `vessels_n` is summed across cells, so vessels operating in more than one cell
#' are counted more than once. Treat it as vessel-cell counts rather than
#' unique vessels.
#'
#' @param catcheffort A data frame of gridded catch and effort, such as the
#'   output of [get_aggregated_catcheffort()]. Must contain the columns `lon360`,
#'   `lat`, `sp_code`, `gear_code`, `catch_mt`, `hooks_n`, `vessels_n`, `days_n`
#'   and `sets_n`.
#' @param assessment_region An `sf` object of assessment region polygons with a
#'   `region_id` column, such as the output of [as_region()] or
#'   [get_md2_shp()].
#' @param crs Coordinate reference system of `catcheffort` coordinates, passed
#'   to [sf::st_as_sf()]. Defaults to `4326` (WGS 84).
#' @param cell_size Integer. Value of the gridcell (e.g., a value of 5 represents a 5x5 grid).
#'   Default value is NULL, in which case it is estimated based on the minimum distance between
#'   latitude values. Note this can cause issues if you only have very sparse grid cells
#'   (i.e., if only four gridcells that are more than 10 degrees apart the estimated gridcell size
#'   would be 10x10 degrees.)
#' @param show_plot Logical. If `TRUE`, prints a map of the aggregated catch
#'   overlaid with the assessment regions before aggregating. Defaults to
#'   `FALSE`.
#' @param group_year Logical. If `FALSE`, aggregated catch value is separated by year. Defaults to
#'   `FALSE`.
#' @param group_month Logical. If `FALSE`, aggregated catch value remain separated by month. Defaults to
#'   `TRUE`.
#' @param group_flag Logical. If `FALSE`, aggregated catch value remain separated by flag. Defaults to
#'   `TRUE`.
#' @param group_fleet Logical. If `FALSE`, aggregated catch value remain separated by fleet. Defaults to
#'   `TRUE`.
#' @param ... Additional arguments passed to [plot_aggregate()] when
#'   `show_plot = TRUE`, for example `facet_by = gear_code`. Ignored otherwise.
#'
#' @return A nested tibble with one row per combination of `region_id`, and
#'   `gear_code`, containing the `catch` as a nested list (`sp_code` and `catch_mt`), `hooks_n`, `vessels_n`,
#'   `days_n` and `sets_n`. Combinations with no data are filled with `0`.
#'
#' @seealso [get_aggregated_catcheffort()], [as_region()], [get_md2_shp()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Define a simple two-region assessment area from vertices
#' bb <- tibble::tribble(
#'   ~region_id , ~lon , ~lat ,
#'   "1"        ,  110 ,   -0 ,
#'   "1"        ,  110 ,   20 ,
#'   "1"        ,  150 ,   20 ,
#'   "1"        ,  150 ,    0 ,
#'   "2"        ,  160 ,   -0 ,
#'   "2"        ,  160 ,   -5 ,
#'   "2"        ,  190 ,   -5 ,
#'   "2"        ,  190 ,  -10 ,
#'   "2"        ,  200 ,  -10 ,
#'   "2"        ,  200 ,    0
#' )
#'
#' x <- get_aggregated_catcheffort(
#'   flag = "KI",
#'   year = 2020:2025,
#'   species = "YFT",
#'   gear = c("L", "S")
#' )
#' y <- as_region(bb)
#' # or get regions from MD2 by model_id or species:
#' # y <- get_md2_shp(model_id = 130)
#'
#' # Aggregate and plot, faceting the map by gear
#' catcheffort_byregion(x, y, show_plot = TRUE, facet_by = gear_code)
#' }
catcheffort_byregion <- function(
  catcheffort,
  assessment_region,
  crs = 4326,
  cell_size = NULL,
  show_plot = FALSE,
  group_year = FALSE,
  group_month = TRUE,
  group_flag = TRUE,
  group_fleet = TRUE,
  ...
) {
  if (show_plot) {
    print(plot_assessment_region(
      assessment_region,
      plot = catcheffort |>
        tidyr::unnest(.data$catch) |>
        plot_aggregate(...)
    ))
  }

  cell_size <- cell_size %||% min(diff(sort(unique(catcheffort$lat))))
  offset <- cell_size / 2

  cell_region <-
    catcheffort |>
    dplyr::distinct(.data$lon360, .data$lat) |>
    dplyr::mutate(x = .data$lon360 + offset, y = .data$lat + offset) |>
    sf::st_as_sf(coords = c("x", "y"), crs = crs) |>
    sf::st_join(
      assessment_region["region_id"],
      join = sf::st_within,
      left = FALSE
    ) |>
    sf::st_drop_geometry()

  # have to make sure that the regions fall along the 5 degree lat-lon cells
  if (anyDuplicated(cell_region[c("lon360", "lat")])) {
    warning(
      "Some gridcells fall in more than one region and will be counted in each."
    )
  }

  with_region <- dplyr::inner_join(
    catcheffort,
    cell_region,
    by = c("lon360", "lat")
  )

  catch_out <-
    with_region |>
    tidyr::unnest(.data$catch) |>
    dplyr::summarise(
      catch_mt = sum(.data$catch_mt, na.rm = TRUE),
      .by = c(
        "region_id",
        if ("sp_code" %in% unique(unlist(lapply(catcheffort$catch, names)))) {
          "sp_code"
        },
        if ("year" %in% colnames(catcheffort) && !group_year) "year",
        if ("month" %in% colnames(catcheffort) && !group_month) "month",
        if ("flag_code" %in% colnames(catcheffort) && !group_flag) {
          "flag_code"
        },
        if ("fleet_code" %in% colnames(catcheffort) && !group_fleet) {
          "fleet_code"
        },
        if ("school_name" %in% colnames(catcheffort)) "school_name",
        "gear_code"
      )
    )

  # effort repeats across species rows, so keep one row per effort record
  effort_out <-
    with_region |>
    dplyr::select(
      "region_id",
      "flag_code",
      "fleet_code",
      "gear_code",
      dplyr::any_of("school_name"),
      "year",
      "month",
      "lon360",
      "lat",
      "hooks_n",
      "days_n",
      "sets_n"
    ) |>
    dplyr::distinct() |>
    dplyr::summarise(
      dplyr::across(
        c("hooks_n", "days_n", "sets_n"),
        \(x) sum(x, na.rm = TRUE)
      ),
      .by = c(
        "region_id",
        "gear_code",
        if ("school_name" %in% colnames(catcheffort)) "school_name",
        if ("year" %in% colnames(catcheffort) && !group_year) "year",
        if ("month" %in% colnames(catcheffort) && !group_month) "month",
        if ("flag_code" %in% colnames(catcheffort) && !group_flag) "flag_code",
        if ("fleet_code" %in% colnames(catcheffort) && !group_fleet) {
          "fleet_code"
        }
      )
    )

  catch_out |>
    dplyr::left_join(
      effort_out,
      by = c(
        "region_id",
        "gear_code",
        if ("school_name" %in% colnames(catcheffort)) "school_name",
        if ("year" %in% colnames(catcheffort) && !group_year) "year",
        if ("month" %in% colnames(catcheffort) && !group_month) "month",
        if ("flag_code" %in% colnames(catcheffort) && !group_flag) "flag_code",
        if ("fleet_code" %in% colnames(catcheffort) && !group_fleet) {
          "fleet_code"
        }
      )
    )
}
