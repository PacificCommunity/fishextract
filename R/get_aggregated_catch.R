#' Pull 5x5 aggregated catch data
#'
#' Queries `best.A_BEST_AGG_CATCH` (joined to `best.A_BEST_AGG`) for catch
#' summed by flag, gear, species, year and location, with optional filters
#' to include/exclude specific flags, gears, species, years, and to
#' restrict to the WCPFC convention area.
#'
#' @param in_wcpfc Logical; if `TRUE` (the default), restrict results to
#'   the WCPFC convention area.
#' @param year Optional numeric vector of years (`year`) to include. Defaults
#'   to `NULL` (all years).
#' @param flag Optional character vector of flag codes to include. Defaults
#'   to `NULL` (all flags).
#' @param fleet Optional character vector of fleet codes to include. Defaults
#'   to `NULL` (all fleets).
#' @param gear Optional character vector of gear codes to include. Defaults
#'   to `NULL` (all gears).
#' @param species Optional character vector of species codes to include.
#'   Defaults to `NULL` (all species).
#' @param group_species Logical. Groups all selected species into a single catch value.
#'   Defaults to `FALSE`.
#' @param group_schools Logical. Groups all schools-association types together. Defaults to `TRUE`.
#' @param group_fleets Logical. Groups all selected fleets into a single catch value.
#'   Defaults to `TRUE`.
#' @param exclude_flag Optional character vector of flag codes to exclude.
#'   Defaults to `NULL`.
#' @param exclude_gear Optional character vector of gear codes to exclude.
#'   Defaults to `NULL`.
#' @param exclude_species Optional character vector of species codes to
#'   exclude. Defaults to `NULL`.
#' @param show_sql Logical.  If `TRUE`, prints the SQL code used to extract the data.
#' @param ... optional arguments that get passed to `db_query()` such as
#'   the database server and connection
#'
#' @return A data frame with columns `flag_code`, `gear_code`, `sp_code`, `school_name`(optional),
#'   `year`, `month`,`catch_mt`, `lat`, `lon360`, and `data_source`
#'   (`"aggregated_catch"`).
#'
#' @examples
#' \dontrun{
#' get_aggregated_catch(year = 2020:2023, species = "SKJ")
#' get_aggregated_catch(in_wcpfc = FALSE, exclude_gear = "S")
#' }
#'
#' @export
get_aggregated_catch <- function(
  in_wcpfc = TRUE,
  year = NULL,
  flag = NULL,
  fleet = NULL,
  gear = NULL,
  species = NULL,
  group_species = FALSE,
  group_schools = TRUE,
  group_fleets = TRUE,
  exclude_flag = NULL,
  exclude_gear = NULL,
  exclude_species = NULL,
  # broad_scale = FALSE,
  show_sql = FALSE,
  ...
) {
  # verify the inputted gear list
  if (!is.null(gear)) {
    bad_gears <- setdiff(gear, lookup_gears()$gear_code)
    if (length(bad_gears) > 0) {
      stop("Unknown gear code(s): ", toString(bad_gears), call. = FALSE)
    }
  }

  # fix at the 'A_BEST' table for now (all gears, low res for S)
  # can modify function later to extract the higher resoulation for S gear (if required)
  gear_table <- "A"

  sp_grouping <- dplyr::if_else(group_species, "", "SP_CODE,")
  sp_grouping_col <- dplyr::if_else(group_species, "", "SP_CODE AS sp_code,")

  school_grouping <- dplyr::if_else(
    group_schools,
    "",
    "
    --Schass_code,
    r.CODE_DESC,"
  )
  school_grouping_col <- dplyr::if_else(
    group_schools,
    "",
    "
    --Schass_code AS school_id,
    r.CODE_DESC AS school_name,"
  )

  fleet_grouping <- dplyr::if_else(group_fleets, "", "NULLIF(FLEET_CODE, ''),")
  fleet_grouping_col <- dplyr::if_else(
    group_fleets,
    "",
    "NULLIF(FLEET_CODE, '') AS fleet_code,"
  )

  sql_query <-
    glue::glue(
      "
  SELECT 
    FLAG_CODE AS flag_code, 
    {fleet_grouping_col}
    GEAR_CODE AS gear_code, 
    {sp_grouping_col}
    {school_grouping_col}
    YY AS year, 
    MM AS month, 
    SUM(SP_MT) AS catch_mt, 
    CAST(latd AS DECIMAL) AS lat, 
    CAST(lond AS DECIMAL) + CASE WHEN lond < 0 THEN 360 ELSE 0 END AS lon360, 
    astrat_code AS latlon_res
  FROM best.{gear_table}_BEST_AGG_CATCH c
	  FULL JOIN best.{gear_table}_BEST_AGG a ON a.{gear_table}_BEST_ID = c.{gear_table}_BEST_ID
    LEFT JOIN best.{gear_table}_BEST_AGG_SCHEFF s ON s.{gear_table}_SET_ID = c.{gear_table}_SET_ID
    LEFT JOIN ref.sch_act_codes r ON s.Schass_code = r.CODE_ID AND r.FIELD_ID = 'SCH_ID'
  WHERE 1 = 1
    AND {.sql_filter('in_wcpfc_area',  numeric_if_notnull(in_wcpfc))}
    AND {.sql_filter('YY', year)}
    AND {.sql_filter('GEAR_CODE', gear)}
    AND {.sql_filter('FLAG_CODE', flag)}
    AND {.sql_filter('FLEET_CODE', fleet)}
    AND {.sql_filter('SP_CODE', species)}
    AND {.sql_filter('FLAG_CODE', exclude_flag, exclude = TRUE)}
    AND {.sql_filter('GEAR_CODE', exclude_gear, exclude = TRUE)}
    AND {.sql_filter('SP_CODE', exclude_species, exclude = TRUE)}
  GROUP BY 
    FLAG_CODE, 
    {fleet_grouping} 
    GEAR_CODE,
    {sp_grouping}
    {school_grouping}
    YY, 
    MM, 
    latd, 
    lond,
    astrat_code
  "
    )

  if (show_sql) {
    .clean_sql(sql_query)
  }

  out <-
    db_query(sql_query, ...) |>
    dplyr::mutate(dplyr::across(dplyr::any_of("school_name"), \(x) {
      stringr::str_remove(x, "SCHOOL ASSOC : ")
    })) |>
    dplyr::mutate(latlon_res = as.numeric(.data$latlon_res))
  return(out)
}
