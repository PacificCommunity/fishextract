# Retrieve logbook catch data

Queries logbook catch-and-effort tables for one or more gear types and
returns total catch (metric tonnes) summarised by flag, year, species
and gear.

## Usage

``` r
get_logbook_catch(
  in_wcpfc = TRUE,
  year = NULL,
  flag = NULL,
  fleet = NULL,
  eez = NULL,
  gear = c("P", "S", "L", "T", "O"),
  species = NULL,
  exclude_flag = NULL,
  exclude_species = NULL,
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

- species:

  Optional character vector of species codes to filter by.

- exclude_flag:

  Optional character vector of flag codes to exclude. Defaults to
  `NULL`.

- exclude_species:

  Optional character vector of species codes to exclude. Defaults to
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

- FLAG_CODE:

  Flag code.

- YY:

  Year.

- SP_CODE:

  Species code.

- sp_mt:

  Catch, in metric tonnes.

- GEAR_CODE:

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
