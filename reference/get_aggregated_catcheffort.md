# Extract aggregated catch and effort data (either at 1x1 or 5x5 gridcell)

Queries `best.A_BEST_AGG` for effort (effort type determined by the
selected gear) summed by flag, gear, species, year and location, with
optional filters to include/exclude specific flags, gears, species,
years, and to restrict to the WCPFC convention area.

## Usage

``` r
get_aggregated_catcheffort(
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
  show_sql = FALSE,
  ...
)
```

## Arguments

- in_wcpfc:

  Logical; if `TRUE` (the default), restrict results to the WCPFC
  convention area.

- year:

  Optional numeric vector of years (`YY`) to include. Defaults to `NULL`
  (all years).

- flag:

  Optional character vector of flag codes to include. Defaults to `NULL`
  (all flags).

- fleet:

  Optional character vector of fleet codes to include. Defaults to
  `NULL` (all fleets).

- gear:

  Optional character vector of gear codes to include. Defaults to `NULL`
  (all gears).

- species:

  Optional character vector of species codes to include. Defaults to
  `NULL` (all species).

- group_species:

  Logical. Groups all seleceted species into a single catch value.
  Defaults to `FALSE`.

- group_schools:

  Logical. Groups all schools-association types together. Defaults to
  `TRUE`.

- exclude_flag:

  Optional character vector of flag codes to exclude. Defaults to
  `NULL`.

- exclude_gear:

  Optional character vector of gear codes to exclude. Defaults to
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

A data frame with columns `flag_code`, `gear_code`, `sp_code`, `year`,
`catch_mt`, `lat`, `lon360`, and `data_source` and aditional columns for
the effort metrics, which are determined by the gear selected.

## Examples

``` r
if (FALSE) { # \dontrun{
get_aggregated_catcheffort(year = 2020:2023)
get_aggregated_catcheffort(in_wcpfc = FALSE, exclude_gear = "S")
} # }
```
