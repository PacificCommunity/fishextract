#' Build a SQL filter clause, or a no-op if no values supplied
#'
#' Returns an `IN` clause for the given column, or `"1=1"` (a filter that
#' always evaluates to `TRUE`) if `x` is `NULL`, so that omitted filters
#' don't restrict the query.
#'
#' @param column A string giving the SQL column name to filter on.
#' @param x A character vector of values to filter on, or `NULL` to skip
#'   filtering on this column.
#'
#' @return A string containing a SQL condition.
#'
#' @importFrom glue glue
#'
#' @noRd
.sql_filter <- function(column, x, exclude = FALSE) {
  if (is.null(x)) {
    return("1 = 1")
  }
  option <- if (exclude) "NOT IN" else "IN"
  glue::glue("{column} {option} {.Rstr_to_SQLstring(x)}")
}


.sql_filter_between <- function(column, x, y, exclude = FALSE) {
  if (is.null(x)) {
    return("1 = 1")
  }
  option <- if (exclude) "NOT BETWEEN" else "BETWEEN"
  glue::glue(
    "{column} {option} {.Rstr_to_SQLstring(x)} AND {.Rstr_to_SQLstring(y)}"
  )
}

#' Convert a vector to a SQL string
#'
#' Sorts a character vector and collapses it into a single string formatted
#' as a comma-separated, quoted list suitable for use in a SQL `IN` clause.
#'
#' @param x A character vector of values to include in the SQL string.
#'
#' @return A single string of the form `"('a', 'b', 'c')"`, with elements
#'   wrapped in single quotes.
#'
#' @examples
#' .Rstr_to_SQLstring(c("YFT", "BET", "SKJ"))
#' # "('YFT', 'BET', 'SKJ')"
#'
#' @noRd
.Rstr_to_SQLstring <- function(x) {
  paste0("('", paste(x, collapse = "', '"), "')")
}


# clean up sql queries to be printed to the screen
#' @noRd
.clean_sql <- function(query) {
  cleaned <- query |>
    stringr::str_replace_all(c(
      "(?m)^[ \\t]+|[ \\t]+$" = "", # trim indentation and trailing spaces per line
      "(?m)^AND 1 = 1$" = "", # drop placeholder filter lines
      "\\n{2,}" = "\n" # collapse blank lines
    )) |>
    stringr::str_trim()

  cat(
    "\n------- START OF STRING -------\n",
    cleaned,
    "\n------- END OF STRING -------\n",
    sep = ""
  )

  invisible(cleaned)
}

# given a vector of columns with renames (i.e., with ... AS ...) then remove the second part
# so only used in the grouping variable part
.remove_rename <- function(x) {
  stringr::str_remove(
    x,
    stringr::regex("\\s+AS\\s+[^\\s,()]+\\s*$", ignore_case = TRUE)
  )
}

# convert list to SQL AND clauses, with optional negation
.sql_and <- function(include = list(), exclude = list()) {
  clauses <- c(
    purrr::imap_chr(include, \(x, col) .sql_filter(col, x)),
    purrr::imap_chr(exclude, \(x, col) .sql_filter(col, x, exclude = TRUE))
  )
  paste0("AND ", clauses[nzchar(clauses)], recycle0 = TRUE, collapse = "\n")
}


.remove_oldname <- function(x) {
  stringr::str_remove(x, "^(.*)\\sAS\\s") |>
    stringr::str_trim()
}

.vec_to_sql <- function(x) {
  paste(x, collapse = ",\n")
}

numeric_if_notnull <- function(x) if (is.null(x)) NULL else as.numeric(x)
