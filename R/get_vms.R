#' Get VMS trip and effort data
#'
#' Extracts Vessel Monitoring System (VMS) trips joined to their effort
#' records (by EEZ, year and month) from the `tufman2` database. Each trip is
#' matched to the vessel's flag using the vessel instance that was valid on the
#' trip's departure date. All filters are optional; with no arguments, every
#' trip is returned.
#'
#' @param flag Optional character vector of flag codes to include. Defaults to
#'   `NULL` (all flags).
#' @param gear Optional (chr). Filter for gear type, based on the gear that is registered to the vessel.
#' @param year Optional (int). Filter for year of trip departure date.
#' @param date_min Optional (chr: YYYY-MM-DD). Minimum date filter for VMS track. Note: this filter applies to the date of the VMS track, and therefore may split a trip - if you wish to keep trips whole, you can filter using the `year` argument.
#' @param date_max Optional (chr: YYYY-MM-DD). Maximum date filter for VMS track. Note: this filter applies to the date of the VMS track, and therefore may split a trip - if you wish to keep trips whole, you can filter using the `year` argument.
#' @param eez Optional character vector of eez codes to include.
#' @param vessel_id Optional (but recommended) character vector of vessel_id values to include.
#' @param trip_id Optional character vector of trip_id values to include.
#' @param exclude_flag Optional character vector of flag codes to exclude.
#'   Defaults to `NULL` (no exclusions).
#' @param show_sql Logical. If `TRUE`, the cleaned SQL query is displayed
#'   before it is run. The query is still executed. Defaults to `FALSE`.
#'
#'
#' @export
get_vms <- function(
  flag = NULL,
  year = NULL,
  date_min = "1900-01-01",
  date_max = "2099-12-31",
  eez = NULL,
  gear = NULL,
  vessel_id = NULL,
  trip_id = NULL,
  exclude_flag = NULL,
  show_sql = FALSE
) {
  select_columns <- c(
    "p.vessel_id",
    "vi.vesselname AS vessel_name",
    "v.gear AS gear_code",
    "p.latitude AS lat",
    "p.longitude + CASE WHEN p.longitude < 0 THEN 360 ELSE 0 END AS lon360",
    "p.date_time AS datetime",
    "YEAR(t.departure_date) AS year",
    "p.activity_code",
    "e.trip_id AS trip_id",
    # "t.vessel_id",
    # "t.departure_date",
    # "t.return_date",
    # "t.departure_port_id",
    # "t.return_port_id",
    "p.eez_code",
    # "e.year",
    # "e.day_at_sea",
    # "e.day_fishing",
    # "e.month",
    # "e.rfmo",
    # "e.non_fishing_period_applied",
    "vi.flag_id AS flag_code"
  )

  joined_tables <- "
dbo.vms_position p
  INNER JOIN ref.vessels v
      ON v.vessel_id = p.vessel_id
  INNER JOIN ref.vessel_instances vi
      ON vi.vessel_id = p.vessel_id
      AND p.date_time BETWEEN vi.start_date AND vi.calculated_end_date
  INNER JOIN dbo.vms_effort e
      ON e.vessel_id = p.vessel_id 
      AND e.date = CAST(p.date_time AS date)
  INNER JOIN dbo.vms_trip t
      ON e.trip_id = t.id  
  
  "
  # dbo.vms_trip t
  #   INNER JOIN dbo.vms_effort e
  #     ON e.trip_id = t.id
  #   INNER JOIN ref.vessel_instances vi
  #     ON vi.vessel_id = t.vessel_id
  #     AND t.departure_date BETWEEN vi.start_date AND vi.calculated_end_date
  #   INNER JOIN dbo.vms_position p
  #     ON p.vms_trip_id = t.id

  filters <- list(
    `YEAR(t.departure_date)` = year,
    flag_id = flag,
    p.vessel_id = vessel_id,
    e.trip_id = trip_id,
    p.eez_code = eez,
    v.gear = gear
    # FLEET_CODE = fleet,
    # GEAR_CODE = gear
  )

  between_filters <- list(
    date_time = c(date_min, date_max)
  )

  exclusions <- list(
    FLAG_CODE = exclude_flag
    # GEAR_CODE = exclude_gear
  )

  .sql_and <- function(include = list(), exclude = list(), between = list()) {
    clauses <- c(
      purrr::imap_chr(include, \(x, col) .sql_filter(col, x)),
      purrr::imap_chr(exclude, \(x, col) .sql_filter(col, x, exclude = TRUE)),
      purrr::imap_chr(between, \(x, col) {
        .sql_filter_between(col, x[1], x[2])
      })
    )
    paste0("AND ", clauses[nzchar(clauses)], recycle0 = TRUE, collapse = "\n")
  }

  sql_query <-
    glue::glue(
      "
  SELECT {.vec_to_sql(select_columns)}
  FROM {joined_tables}
  WHERE 1 = 1
         {.sql_and(filters, exclusions, between_filters)}
  "
    )

  # sql_query <-
  #   glue::glue(
  #     "
  # SELECT
  #   t.vms_trip_id,
  #   t.vessel_id,
  #   t.departure_date,
  #   t.return_date,
  #  t.departure_port_id,
  #  t.return_port_id,
  #  e.eez_code,
  #  e.year,
  #  e.day_at_sea,
  #  e.day_fishing,
  #  e.month,
  #  e.rfmo,
  #  e.non_fishing_period_applied,
  #  vi.flag_id AS flag_code
  # FROM vms.vms_trips t
  # INNER JOIN vms.vms_trip_efforts e ON e.vms_trip_id = t.vms_trip_id
  # INNER JOIN ref.vessel_instances vi ON vi.vessel_id = t.vessel_id
  #     AND t.departure_date BETWEEN vi.start_date AND vi.calculated_end_date
  # WHERE 1 = 1
  #   AND {.sql_filter('year', year)}
  #   AND {.sql_filter('FLAG_ID', flag)}
  #   AND {.sql_filter('FLAG_ID', exclude_flag, exclude = TRUE)}
  # "
  #   )

  if (show_sql) {
    .clean_sql(sql_query)
  }

  out <-
    sql_query |>
    db_query(server = "NOUFAMESQL01", database = "vms") |>
    dplyr::mutate(data_source = "vms")

  #   track <- glue::glue(
  #     "
  #   SELECT
  # [vessel_id]
  # ,[latitude]
  # ,[longitude]
  # ,[date_time]
  # ,[activity_code]
  # ,[port_id]
  # ,[source]
  # ,[eez_code]
  # ,[state]
  # ,[rfmo]
  # ,[archipelagic_id],
  #   geo_point.Lat AS lat,
  #   geo_point.Long AS long,
  #   geo_point.STAsText() AS geo_wkt
  # FROM
  #   dbo.vms_position
  # WHERE 1 = 1
  #   AND {.sql_filter('vessel_id', vessel_id)}
  #   AND {.sql_filter_between('date_time', date_min, date_max)}
  # "
  #   ) |>
  #     db_query(
  #       server = "NOUFAMESQL01",
  #       database = "vms"
  #     )

  return(out)
}

# THE GET VMS SHOULD ALSO INCLUDE THE ACTUAL TRACK, not just the trip info
#   "
# SELECT
# [vessel_id]
# ,[latitude]
# ,[longitude]
# ,[date_time]
# ,[activity_code]
# ,[port_id]
# ,[source]
# ,[eez_code]
# ,[state]
# ,[rfmo]
# ,[archipelagic_id],
#   geo_point.Lat AS lat,
#   geo_point.Long AS long,
#   geo_point.STAsText() AS geo_wkt
# FROM
#   dbo.vms_position
# WHERE
#   vessel_id = '7aa87889-64e9-0932-57d5-39d163309535'
# AND
#  date_time BETWEEN '2025-03-06' AND '2025-03-18'
# " |>
#   db_query(
#     server = "NOUFAMESQL01",
#     database = "vms"
#   )
