#' Extract aggregated effort data (either at 1x1 or 5x5 gridcell)
#'
#' Queries `best.A_BEST_AGG` for effort (effort type determined by the selected gear)
#' summed by flag, gear, species, year and location, with optional filters
#' to include/exclude specific flags, gears, species, years, and to
#' restrict to the WCPFC convention area.
#'
#' @param in_wcpfc Logical; if `TRUE` (the default), restrict results to
#'   the WCPFC convention area.
#' @param year Optional numeric vector of years (`YY`) to include. Defaults
#'   to `NULL` (all years).
#' @param flag Optional character vector of flag codes to include. Defaults
#'   to `NULL` (all flags).
#' @param fleet Optional character vector of fleet codes to include. Defaults
#'   to `NULL` (all fleets).
#' @param gear Optional character vector of gear codes to include. Defaults
#'   to `NULL` (all gears).
#' @param group_schools Logical. Groups all schools-association types together. Defaults to `TRUE`.
#' @param exclude_flag Optional character vector of flag codes to exclude.
#'   Defaults to `NULL`.
#' @param exclude_gear Optional character vector of gear codes to exclude.
#'   Defaults to `NULL`.

#' @param show_sql Logical.  If `TRUE`, prints the SQL code used to extract the data.
#' @param ... optional arguments that get passed to `db_query()` such as
#'   the database server and connection
#'
#' @return A data frame with columns `flag_code`, `gear_code`, `sp_code`,
#'   `year`, `catch_mt`, `lat`, `lon360`, and `data_source`
#'   and aditional columns for the effort metrics, which are determined by the gear selected.
#'
#' @examples
#' \dontrun{
#' get_aggregated_effort(year = 2020:2023)
#' get_aggregated_effort(in_wcpfc = FALSE, exclude_gear = "S")
#' }
#'
#' @export
get_aggregated_effort <- function(
  in_wcpfc = TRUE,
  year = NULL,
  flag = NULL,
  fleet = NULL,
  gear = c("L", "S", "T", "P", "O"),
  group_schools = TRUE,
  exclude_flag = NULL,
  exclude_gear = NULL,
  # broad_scale = FALSE,
  show_sql = FALSE,
  ...
) {
  # verify the inputted gear list
  gear <- match.arg(gear, lookup_gears()$gear_code, several.ok = TRUE)

  # fix at the all table for now
  # can modify function later to extract the higher resoulation for S gear (if required)
  gear_table <- "A"

  select_columns <-
    c(
      "FLAG_CODE AS flag_code",
      "NULLIF(FLEET_CODE, '') AS fleet_code",
      "GEAR_CODE AS gear_code",
      "YY AS year",
      "MM AS month",
      if (!group_schools) "r.CODE_DESC AS school_name",
      "CAST(latd AS DECIMAL) AS lat",
      "CAST(lond AS DECIMAL) + CASE WHEN lond < 0 THEN 360 ELSE 0 END AS lon360",
      "CAST(astrat_code AS DECIMAL) AS latlon_res"
    )

  effort_columns <- c(
    "SUM(a.VESS_N) AS vessels_n",
    "SUM(s.days_sch) AS days_n",
    "SUM(s.sets_sch) AS sets_n",
    "SUM(a.hhooks) AS hooks_n"
  )

  joined_tables <- glue::glue(
    "
  best.{gear_table}_BEST_AGG a
    FULL JOIN best.{gear_table}_BEST_AGG_SCHEFF s 
      ON s.{gear_table}_BEST_ID = a.{gear_table}_BEST_ID
    FULL JOIN ref.sch_act_codes r 
      ON s.Schass_code = r.CODE_ID AND r.FIELD_ID = 'SCH_ID'
      "
  )

  filters <- list(
    in_wcpfc_area = numeric_if_notnull(in_wcpfc),
    YY = year,
    FLAG_CODE = flag,
    FLEET_CODE = fleet,
    GEAR_CODE = gear
  )

  exclusions <- list(
    FLAG_CODE = exclude_flag,
    GEAR_CODE = exclude_gear
  )

  .sql_and <- function(include = list(), exclude = list()) {
    clauses <- c(
      purrr::imap_chr(include, \(x, col) .sql_filter(col, x)),
      purrr::imap_chr(exclude, \(x, col) .sql_filter(col, x, exclude = TRUE))
    )
    paste0("AND ", clauses[nzchar(clauses)], recycle0 = TRUE, collapse = "\n")
  }

  sql_query <-
    glue::glue(
      "
      SELECT {.vec_to_sql(c(select_columns, effort_columns))}
      FROM {joined_tables}
      WHERE 1 = 1
         {.sql_and(filters, exclusions)}
      GROUP BY {select_columns |> .remove_rename() |> .vec_to_sql()}
  "
    )

  #   effort_columns <- dplyr::if_else(
  #     group_schools,
  #     "SUM(a.VESS_N) AS vessels_n, SUM(a.days) AS days_n, SUM(a.sets) AS sets_n, SUM(a.hhooks) AS hooks_n",
  #     "a.VESS_N AS vessels_n, s.days_sch AS days_n, s.sets_sch  AS sets_n, a.hhooks AS hooks_n",
  #   )

  #   school_columns <- dplyr::if_else(
  #     group_schools,
  #     "",
  #     ", r.CODE_DESC AS school_name"
  #   )

  #   grouping_columns <-
  #     glue::glue(
  #       "
  #     FLAG_CODE AS flag_code,
  #     NULLIF(FLEET_CODE, '') AS fleet_code,
  #     GEAR_CODE AS gear_code,
  #     YY AS year,
  #     MM AS month,
  #     CAST(latd AS DECIMAL) AS lat,
  #     CAST(lond AS DECIMAL) + CASE WHEN lond < 0 THEN 360 ELSE 0 END AS lon360
  # {school_columns}
  #       "
  #     )

  # select_columns <-
  #   glue::glue(
  #     "{grouping_columns},{effort_columns}
  #     "
  #   )

  # the below code chunk was used when we went switching up between gears
  # effort_columns <-
  #   switch(
  #     .gear,
  #     L = "hhooks, VESS_N, NULL AS days, NULL AS sets",
  #     S = "days, NULL AS hhooks, NULL AS VESS_N, NULL AS sets",
  #     T = "days, NULL AS VESS_N, NULL AS sets, NULL AS hhooks",
  #     P = "days, NULL AS VESS_N, NULL AS sets, NULL AS hhooks",
  #     O = "VESS_N, days, sets, hhooks",
  #     A = "VESS_N, days, sets, hhooks"
  #   )

  # numeric_if_notnull <- function(x) if (is.null(x)) NULL else as.numeric(x)

  # sql_query <-
  #   glue::glue(
  #     "
  # SELECT
  #   {select_columns}
  # FROM best.{gear_table}_BEST_AGG a
  #     FULL JOIN best.{gear_table}_BEST_AGG_SCHEFF s ON s.{gear_table}_BEST_ID = a.{gear_table}_BEST_ID
  #     FULL JOIN ref.sch_act_codes r ON s.Schass_code = r.CODE_ID AND r.FIELD_ID = 'SCH_ID'
  # WHERE 1 = 1
  #   AND {.sql_filter('in_wcpfc_area', numeric_if_notnull(in_wcpfc))}
  #   AND {.sql_filter('YY', year)}
  #   AND {.sql_filter('FLAG_CODE', flag)}
  #   AND {.sql_filter('FLEET_CODE', fleet)}
  #   AND {.sql_filter('GEAR_CODE', gear)}
  #   AND {.sql_filter('FLAG_CODE', exclude_flag, exclude = TRUE)}
  #   AND {.sql_filter('GEAR_CODE', exclude_gear, exclude = TRUE)}
  # GROUP BY {.remove_rename(grouping_columns)}
  # "
  #   )

  if (show_sql) {
    .clean_sql(sql_query)
  }

  out <-
    db_query(sql_query, ...) |>
    dplyr::mutate(dplyr::across(dplyr::any_of("school_name"), \(x) {
      stringr::str_remove(x, "SCHOOL ASSOC : ")
    }))

  return(out)
}
