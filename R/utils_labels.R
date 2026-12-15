#' Look up display labels for known ACE grouping columns
#'
#' Internal helper returning a named lookup vector for columns with
#' package-defined display names, or `NULL` if `var_name` has no lookup
#' (in which case callers should fall back to default labelling).
#'
#' @param var_name String. Column name, e.g. `"gear_code"`.
#' @param abbreviate_flags Logical. Abbreviates the flag names (useful for plotting purposes).
#' @return A named character vector, or `NULL`.
#' @export
label_lookup <- function(var_name, abbreviate_flags = FALSE) {
  switch(
    var_name,
    gear_code = pkg_gears_lookup(),
    sp_code = pkg_species_lookup(),
    ocean_code = pkg_ocean_lookup(),
    flag_code = pkg_flag_lookup(abbreviate_flags),
    NULL
  )
}

pkg_flag_lookup <- function(abbreviate_flags = FALSE) {
  lookup_flags() |>
    dplyr::select(
      .data$flag_code,
      dplyr::all_of(if (abbreviate_flags) "flag_name_abbr" else "flag_name")
    ) |>
    tibble::deframe()
}

pkg_gears_lookup <- function() {
  lookup_gears() |>
    tibble::deframe()
}

pkg_species_lookup <- function() {
  c(
    BET = "Bigeye",
    YFT = "Yellowfin",
    SKJ = 'Skipjack',
    ALB = "Albacore",
    BILL = 'Billfish',
    OTH = 'Other',
    BLM = 'Black Marlin',
    BUM = "Blue Marlin",
    MLS = "Striped Marlin",
    SWO = "Swordfish",
    THR = "Thresher",
    MAK = "Mako"
  )
}

pkg_ocean_lookup <- function() {
  c(
    "AO" = "Atlantic Ocean",
    "IO" = "Indian Ocean",
    "NP" = "North Pacific",
    "SP" = "South Pacific",
    "EP" = "East Pacific",
    "WP" = "West Pacific",
    "WX" = "WCPFC-CA"
  )
}
