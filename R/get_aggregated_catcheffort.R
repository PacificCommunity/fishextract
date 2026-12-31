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
  .validate_gear(gear)
  .validate_species(species)

  # fix at the all table for now
  # can modify function later to extract the higher resoulation for S gear (if required)
  gear_table <- "A"

  catch <- get_aggregated_catch(
    in_wcpfc = in_wcpfc,
    year = year,
    flag = flag,
    fleet = fleet,
    gear = gear,
    species = species,
    group_species = group_species,
    group_schools = group_schools,
    exclude_flag = exclude_flag,
    exclude_gear = exclude_gear,
    exclude_species = exclude_species,
    show_sql = show_sql,
    ...
  )

  effort <- get_aggregated_effort(
    in_wcpfc = in_wcpfc,
    year = year,
    flag = flag,
    fleet = fleet,
    gear = gear,
    group_species = group_species,
    group_schools = group_schools,
    exclude_flag = exclude_flag,
    exclude_gear = exclude_gear,
    exclude_species = exclude_species,
    show_sql = show_sql,
    ...
  )

  catch |>
    tidyr::nest(catch = dplyr::any_of(c('sp_code', 'catch_mt'))) |>
    dplyr::full_join(effort)
}
