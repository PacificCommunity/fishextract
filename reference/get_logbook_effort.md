# Retrieve WCPFC logbook effort data

Queries logbook catch-and-effort tables for one or more gear types and
returns total effort (as determined by gear) summarised by flag, year,
species and gear.

## Usage

``` r
get_logbook_effort(
  in_wcpfc = TRUE,
  year = NULL,
  flag = NULL,
  fleet = NULL,
  eez = NULL,
  gear = c("P", "S", "L", "T"),
  exclude_flag = NULL,
  show_sql = FALSE,
  ...
)
```

## Arguments

- in_wcpfc:

  Optional filter passed to `.sql_filter()` restricting records to those
  inside (or outside) the WCPFC Convention Area.

- year:

  Optional numeric vector of years to filter by.

- flag:

  Optional character vector of flag codes to filter by.

- fleet:

  Optional character vector of fleet codes to filter by.

- eez:

  Optional character vector of eez codes to filter by.

- gear:

  Character vector of gear codes to query. One or more of `"P"` (purse
  seine), `"S"` (pole-and-line), `"L"` (longline), or `"T"` (troll).
  Defaults to all four.

- exclude_flag:

  Optional character vector of flag codes to exclude. Defaults to
  `NULL`.

- show_sql:

  Logical. If `TRUE`, prints the SQL code used to extract the data.

- ...:

  optional arguments that get passed to
  [`db_query()`](https://pacificcommunity.github.io/fishextract/reference/db_query.md)
  such as the database server and connection

## Value

A tibble with one row per flag/year/species/gear combination,
containing:

- flag_code:

  Flag code.

- year:

  Year.

- sp_code:

  Species code.

- :

  The effort column(s) are determined by the gear_code provided

- gear_code:

  Gear code (`"P"`, `"S"`, `"L"`, or `"T"`).

## Examples

``` r
if (FALSE) { # \dontrun{
# All gears, all flags/species/years
get_logbook_catch()

# Purse seine and longline catch for one flag, 2020-2023
get_logbook_catch(flag = "FJ", gear = c("P", "L"), year = 2020:2023)
} # }
```
