#' Extract aggregated catch and effort data (either at 1x1 or 5x5 gridcell)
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
#' @param species Optional character vector of species codes to include.
#'   Defaults to `NULL` (all species).
#' @param exclude_flag Optional character vector of flag codes to exclude.
#'   Defaults to `NULL`.
#' @param exclude_gear Optional character vector of gear codes to exclude.
#'   Defaults to `NULL`.
#' @param exclude_species Optional character vector of species codes to
#'   exclude. Defaults to `NULL`.
#' @param group_species Logical. Groups all seleceted species into a single catch value.
#'   Defaults to `FALSE`.
#' @param group_schools Logical. Groups all schools-association types together. Defaults to `TRUE`.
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
#' get_aggregated_catcheffort(year = 2020:2023)
#' get_aggregated_catcheffort(in_wcpfc = FALSE, exclude_gear = "S")
#' }
#'
#' @export
get_aggregated_catcheffort <- function(
  in_wcpfc = TRUE,
  year = NULL,
  flag = NULL,
  fleet = NULL,
  gear = c("L", "S", "T", "P", "O"),
  species = NULL,
  group_species = FALSE,
  group_schools = TRUE,
  exclude_flag = NULL,
  exclude_gear = NULL,
  exclude_species = NULL,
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
      "astrat_code AS latlon_res",
      if (!group_species) "SP_CODE AS sp_code"
    )

  summarised_columns <- c(
    "SUM(SP_MT) AS catch_mt",
    "SUM(a.VESS_N) AS vessels_n",
    "SUM(s.days_sch) AS days_n",
    "SUM(s.sets_sch) AS sets_n",
    "SUM(a.hhooks) AS hooks_n"
  )

  joined_tables <- glue::glue(
    "
  best.{gear_table}_BEST_AGG_CATCH c
	  FULL JOIN best.{gear_table}_BEST_AGG a 
      ON a.{gear_table}_BEST_ID = c.{gear_table}_BEST_ID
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
    GEAR_CODE = gear,
    SP_CODE = species
  )

  exclusions <- list(
    FLAG_CODE = exclude_flag,
    GEAR_CODE = exclude_gear,
    SP_CODE = exclude_species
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
      SELECT {.vec_to_sql(c(select_columns, summarised_columns))}
      FROM {joined_tables}
      WHERE 1 = 1
         {.sql_and(filters, exclusions)}
      GROUP BY {select_columns |> .remove_rename() |> .vec_to_sql()}
  "
    )

  # effort_columns_grouping <- "VESS_N, days, sets, hhooks"
  # effort_columns_grouping_col <- "VESS_N AS vessels_n, days, sets, hhooks AS hooks_n"

  # sql_query <-
  #   glue::glue(
  #     "
  # SELECT
  #   FLAG_CODE AS flag_code,
  #   NULLIF(FLEET_CODE, '') AS fleet_code,
  #   SP_CODE AS sp_code,
  #   GEAR_CODE AS gear_code,
  #   YY AS year,
  #   MM AS month,
  #   CAST(a.latd AS DECIMAL) AS latd,
  #    CAST(a.lond AS DECIMAL) + CASE WHEN a.lond < 0 THEN 360 ELSE 0 END AS lon360
  #   SUM(SP_MT) AS catch_mt,
  #   {effort_columns_grouping_col}
  # FROM best.{gear_table}_BEST_AGG_CATCH c
  #   FULL JOIN best.{gear_table}_BEST_AGG a ON a.{gear_table}_BEST_ID = c.{gear_table}_BEST_ID
  # WHERE 1 = 1
  #   AND {.sql_filter('in_wcpfc_area', numeric_if_notnull(in_wcpfc))}
  #   AND {.sql_filter('YY', year)}
  #   AND {.sql_filter('FLAG_CODE', flag)}
  #   AND {.sql_filter('FLEET_CODE', fleet)}
  #   AND {.sql_filter('GEAR_CODE', gear)}
  #   AND {.sql_filter('SP_CODE', species)}
  #   AND {.sql_filter('FLAG_CODE', exclude_flag, exclude = TRUE)}
  #   AND {.sql_filter('GEAR_CODE', exclude_gear, exclude = TRUE)}
  #   AND {.sql_filter('SP_CODE', exclude_species, exclude = TRUE)}
  # GROUP BY
  #   FLAG_CODE,
  #   NULLIF(FLEET_CODE, ''),
  #   SP_CODE,
  #   GEAR_CODE,
  #   YY,
  #   MM,
  #   CAST(latd AS DECIMAL),
  #   CAST(lond AS DECIMAL),
  #   {effort_columns_grouping}
  # "
  #   )

  if (show_sql) {
    .clean_sql(sql_query)
  }
  if (!group_species) {
    .message_once(
      "Important note: Effort refers to the activity (or set) level, 
      whereas each row corresponds to a species catch. It is therefore 
      important to not simply sum up the effort columns as this would
       result in replicated effort (e.g. 100 hooks for 10mt BET and 
       same 100 hooks to catch 5mt SKJ, the total effort is 100 hooks, 
       not 200 hooks.)",
      id = "effort_replicate"
    )
  }

  out <-
    db_query(sql_query, ...) |>
    dplyr::mutate(dplyr::across(dplyr::any_of("school_name"), \(x) {
      stringr::str_remove(x, "SCHOOL ASSOC : ")
    }))

  return(out)
}
