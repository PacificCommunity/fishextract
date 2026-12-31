.validate_gear <- function(g) {
  valid <- lookup_gears()$gear_code
  bad <- setdiff(g, valid)
  if (length(bad)) {
    stop(
      "Invalid gear code(s): ",
      toString(bad),
      ". Valid gear codes are: ",
      toString(valid),
      call. = FALSE
    )
  }
  invisible(g)
}

.validate_species <- function(s) {
  valid <- lookup_species()$sp_code
  bad <- setdiff(s, valid)
  if (length(bad)) {
    stop(
      "Invalid species code(s): ",
      toString(bad),
      ". See `lookup_species()` for valid species codes.",
      call. = FALSE
    )
  }
  invisible(s)
}
