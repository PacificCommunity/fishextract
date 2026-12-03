#' Summarise ACE catch by ocean/EEZ, flag, fleet, gear, species and year
#'
#' Queries the ACE database and returns total catch (in metric tonnes),
#' aggregated in the database. Any filter left as `NULL` is not applied, so
#' all values for that field are included.
#'
#' @param ocean Character vector of ocean codes to filter on (e.g. `"WX"`),
#'   or `NULL` to include all oceans. Ignored when `ungroup_eez = TRUE`.
#'   Default = `"WX"`.
#' @param year Numeric or character vector of years (e.g. `2024:2025`), or
#'   `NULL` (default) for all years.
#' @param flag,fleet,gear,species Character vectors of codes to filter on, or
#'   `NULL` (default) to include all.
#' @param eez Character vector of EEZ codes to filter on. Only used when
#'   `ungroup_eez = TRUE`.
#' @param in_archipelagic Logical. If `TRUE`, keep archipelagic waters only;
#'   if `FALSE`, exclude them. `NULL` (default) applies no filter. Uses the
#'   ACE-by-EEZ tables, which involve raising assumptions.
#' @param exclude_flag,exclude_fleet,exclude_gear,exclude_species,exclude_eez
#'   Character vectors of codes to exclude. `exclude_eez` is only used when
#'   `ungroup_eez = TRUE`. Default = `NULL`.
#' @param group_flags,group_fleets,group_gears,group_species Logical. If
#'   `TRUE`, catch is combined across all values of that field and the column
#'   is omitted from the output. Defaults: `group_fleets = TRUE`, others
#'   `FALSE`.
#' @param ungroup_eez Logical. If `TRUE`, catch is returned by the EEZ in which
#'   it occurred (`eez_code`) rather than by ocean. Default = `FALSE`.
#' @param show_sql Logical. If `TRUE`, prints the SQL used to extract the data.
#'
#' @return A [tibble::tibble()] with one row per unique combination of the
#'   ungrouped fields. Possible columns are `ocean_code`, `flag_code`,
#'   `fleet_code`, `eez_code`, `in_arch`, `gear_code`, `species_code` and
#'   `year`, plus `catch_mt` (catch in metric tonnes) and `data_source`.
#'   Fields that are grouped (e.g. `group_species = TRUE`) are omitted.
#'
#' @details
#' Assumes `.sql_filter(column, values, exclude = FALSE)` returns a valid SQL
#' condition for any input, including `NULL` (e.g. `"1 = 1"`).
#'
#' @examples
#' \dontrun{
#' get_ace(
#'   ocean   = "WX",
#'   flag    = c("ID", "VN"),
#'   gear    = "L",
#'   species = c("YFT", "SKJ"),
#'   year    = 2024:2025
#' )
#'
#' # All oceans, flags, gears, species and years
#' get_ace(ocean = NULL)
#'
#' # Catch by EEZ, combined across gears
#' get_ace(ungroup_eez = TRUE, group_gears = TRUE, year = 2024)
#' }
#'
#' @export
get_ace <- function(
  ocean = "WX",
  year = NULL,
  flag = NULL,
  fleet = NULL,
  gear = NULL,
  species = NULL,
  eez = NULL,
  in_archipelagic = NULL,
  exclude_flag = NULL,
  exclude_fleet = NULL,
  exclude_gear = NULL,
  exclude_species = NULL,
  exclude_eez = NULL,
  group_flags = FALSE,
  group_fleets = TRUE,
  group_gears = FALSE,
  group_species = FALSE,
  ungroup_eez = FALSE,
  show_sql = FALSE
) {
  # `missing()` must be checked before `ocean` is used or modified
  ocean_supplied <- !missing(ocean) && !is.null(ocean)

  # Validate inputs ----
  stopifnot(
    rlang::is_bool(group_flags),
    rlang::is_bool(group_fleets),
    rlang::is_bool(group_gears),
    rlang::is_bool(group_species),
    rlang::is_bool(ungroup_eez),
    rlang::is_bool(show_sql),
    is.null(in_archipelagic) || rlang::is_bool(in_archipelagic)
  )

  if (ungroup_eez && ocean_supplied) {
    message("Note: `ocean` is ignored when `ungroup_eez = TRUE`.")
  }
  if (!ungroup_eez && !(is.null(eez) && is.null(exclude_eez))) {
    warning("`eez` and `exclude_eez` are ignored when `ungroup_eez = FALSE`.")
  }
  if (!is.null(in_archipelagic)) {
    message(
      "Note: `in_archipelagic` uses the ACE-by-EEZ tables, which involves 
      raising estimates based on available operational data."
    )
  }

  use_eez_table <- ungroup_eez || !is.null(in_archipelagic)
  abbr <- if (use_eez_table) "_EZ" else ""

  all_cols <- c(
    ocean_code = "OCEAN_CODE",
    flag_code = "FLAG_CODE",
    fleet_code = "NULLIF(FLEET_CODE, '')",
    eez_code = "EEZ_CODE",
    in_arch = "in_arch",
    gear_code = "GEAR_CODE",
    species_code = "SP_CODE",
    year = "YY"
  )
  keep <- c(
    ocean_code = !ungroup_eez,
    flag_code = !group_flags,
    fleet_code = !group_fleets,
    eez_code = ungroup_eez,
    in_arch = !is.null(in_archipelagic),
    gear_code = !group_gears,
    species_code = !group_species,
    year = TRUE
  )
  group_cols <- all_cols[keep]

  select_sql <- paste0(
    group_cols,
    " AS ",
    names(group_cols),
    collapse = ",\n    "
  )
  group_sql <- paste(group_cols, collapse = ",\n    ")

  # Filters (`NULL` inputs are handled by `.sql_filter()`) ----
  arch <- if (!is.null(in_archipelagic)) {
    if (in_archipelagic) "T" else "F"
  }

  filters <- c(
    .sql_filter("OCEAN_CODE", if (!ungroup_eez) ocean),
    .sql_filter("YY", year),
    .sql_filter("FLAG_CODE", flag),
    .sql_filter("FLEET_CODE", fleet),
    .sql_filter("GEAR_CODE", gear),
    .sql_filter("SP_CODE", species),
    .sql_filter("EEZ_CODE", if (ungroup_eez) eez),
    .sql_filter("in_arch", arch),
    .sql_filter("FLAG_CODE", exclude_flag, exclude = TRUE),
    .sql_filter("FLEET_CODE", exclude_fleet, exclude = TRUE),
    .sql_filter("GEAR_CODE", exclude_gear, exclude = TRUE),
    .sql_filter("SP_CODE", exclude_species, exclude = TRUE),
    .sql_filter("EEZ_CODE", if (ungroup_eez) exclude_eez, exclude = TRUE)
  )
  where_sql <- paste("AND", filters, collapse = "\n    ")

  # Query ----
  sql_query <- glue::glue(
    "
    SELECT
      {select_sql},
      SUM(SP_MT) AS catch_mt
    FROM ace.A_ACE{abbr} a
      INNER JOIN ace.A_ACE{abbr}_CATCH c
        ON a.ACE{abbr}_ID = c.ACE{abbr}_ID
    WHERE 1 = 1
      {where_sql}
    GROUP BY
      {group_sql}
    "
  )

  if (show_sql) {
    .clean_sql(sql_query)
  }

  sql_query |>
    db_query() |>
    dplyr::mutate(data_source = if (use_eez_table) "ace_byEEZ" else "ace")
}
