#' Get weight-frequency data
#'
#' @param year,flag,gear,species filters to include (`NULL` = no filter).
#' @param exclude_flag,exclude_gear,exclude_species filters to exclude.
#'
#' @return A tibble of weight-frequency records.
#' @export
get_weights <- function(
  year = NULL,
  flag = NULL,
  gear = NULL,
  species = NULL,
  exclude_flag = NULL,
  exclude_gear = NULL,
  exclude_species = NULL
) {
  glue::glue(
    "
  SELECT 
    FLAG_ID AS flag_code, 
    FLEET_ID AS fleet_code,
    LAT_SHORT,
    LON_SHORT,
    GR AS gear_code, 
    SP_ID AS species_code, 
    YR AS year, 
    MON AS month,
    WT AS weight_bin,
    FREQ AS n,
    ORIGIN_ID AS data_origin 
  FROM wt.WT_MASTER
  WHERE 1 = 1
    AND {.sql_filter('YR', year)}
    AND {.sql_filter('FLAG_ID', flag)}
    AND {.sql_filter('GR', gear)}
    AND {.sql_filter('SP_ID', species)}
    AND {.sql_filter('FLAG_ID', exclude_flag, exclude = TRUE)}
    AND {.sql_filter('GR', exclude_gear, exclude = TRUE)}
    AND {.sql_filter('SP_ID', exclude_species, exclude = TRUE)}
  "
  ) |>
    db_query() |>
    dplyr::mutate(data_source = "weight_frequency") |>
    dplyr::mutate(
      lat = coord_as_decimal(.data$LAT_SHORT),
      lon360 = coord_as_decimal(.data$LON_SHORT) |> lon_to_360(),
      .after = "fleet_code"
    ) |>
    dplyr::select(-c(.data$LAT_SHORT, .data$LON_SHORT))
}
