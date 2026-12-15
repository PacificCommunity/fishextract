#' Get VMS trip and effort data
#'
#' Extracts Vessel Monitoring System (VMS) trips joined to their effort
#' records (by EEZ, year and month) from the `tufman2` database. Each trip is
#' matched to the vessel's flag using the vessel instance that was valid on the
#' trip's departure date. All filters are optional; with no arguments, every
#' trip is returned.
#'
#' @param year Optional numeric vector of years to include (matched against the
#'   effort `year`). Defaults to `NULL` (all years).
#' @param flag Optional character vector of flag codes to include. Defaults to
#'   `NULL` (all flags).
#' @param exclude_flag Optional character vector of flag codes to exclude.
#'   Defaults to `NULL` (no exclusions).
#' @param show_sql Logical. If `TRUE`, the cleaned SQL query is displayed
#'   before it is run. The query is still executed. Defaults to `FALSE`.
#' @param ... Currently unused.
#'
#' @return A tibble with one row per trip-effort record and the columns:
#'   \describe{
#'     \item{vms_trip_id}{Unique VMS trip identifier.}
#'     \item{vessel_id}{Unique vessel identifier.}
#'     \item{departure_date, return_date}{Trip departure and return dates.}
#'     \item{departure_port_id, return_port_id}{Departure and return port
#'       unique identifiers.}
#'     \item{eez_code}{EEZ in which the effort occurred.}
#'     \item{year, month}{Year and month of the effort.}
#'     \item{day_at_sea}{Days at sea.}
#'     \item{day_fishing}{Days spent fishing or searching (need to confirm that this includes searching).}
#'     \item{rfmo}{Regional fisheries management organisation area code (value of 1 or 3).}
#'     \item{non_fishing_period_applied}{Whether a non-fishing period was
#'       applied to the record.}
#'     \item{flag_code}{Flag of the vessel at the time of departure.}
#'     \item{data_source}{Constant `"vms"`, for identifying the source when
#'       combined with other datasets.}
#'   }
#'
#' @export
get_vms <- function(
  year = NULL,
  flag = NULL,
  exclude_flag = NULL,
  show_sql = FALSE,
  ...
) {
  sql_query <-
    glue::glue(
      "
  SELECT 
  t.vms_trip_id,
  t.vessel_id,
  t.departure_date,
  t.return_date,
   t.departure_port_id,
   t.return_port_id,
   e.eez_code, 
   e.year,
   e.day_at_sea,
   e.day_fishing,
   e.month, 
   e.rfmo, 
   e.non_fishing_period_applied,
   vi.flag_id AS flag_code
  FROM vms.vms_trips t
  INNER JOIN vms.vms_trip_efforts e ON e.vms_trip_id = t.vms_trip_id
  INNER JOIN ref.vessel_instances vi ON vi.vessel_id = t.vessel_id
      AND t.departure_date BETWEEN vi.start_date AND vi.calculated_end_date
  WHERE 1 = 1
    AND {.sql_filter('year', year)}
    AND {.sql_filter('FLAG_ID', flag)}
    AND {.sql_filter('FLAG_ID', exclude_flag, exclude = TRUE)}
  "
    )

  if (show_sql) {
    .clean_sql(sql_query)
  }

  out <-
    sql_query |>
    db_query(database = "tufman2") |>
    dplyr::mutate(data_source = "vms")

  return(out)
}
