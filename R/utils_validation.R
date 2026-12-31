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
