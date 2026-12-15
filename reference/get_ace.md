# Summarise ACE catch by ocean/EEZ, flag, fleet, gear, species and year

Queries the ACE database and returns total catch (in metric tonnes),
aggregated in the database. Any filter left as `NULL` is not applied, so
all values for that field are included.

## Usage

``` r
get_ace(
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
)
```

## Arguments

- ocean:

  Character vector of ocean codes to filter on (e.g. `"WX"`), or `NULL`
  to include all oceans. Ignored when `ungroup_eez = TRUE`. Default =
  `"WX"`.

- year:

  Numeric or character vector of years (e.g. `2024:2025`), or `NULL`
  (default) for all years.

- flag, fleet, gear, species:

  Character vectors of codes to filter on, or `NULL` (default) to
  include all.

- eez:

  Character vector of EEZ codes to filter on. Only used when
  `ungroup_eez = TRUE`.

- in_archipelagic:

  Logical. If `TRUE`, keep archipelagic waters only; if `FALSE`, exclude
  them. `NULL` (default) applies no filter. Uses the ACE-by-EEZ tables,
  which involve raising assumptions.

- exclude_flag, exclude_fleet, exclude_gear, exclude_species,
  exclude_eez:

  Character vectors of codes to exclude. `exclude_eez` is only used when
  `ungroup_eez = TRUE`. Default = `NULL`.

- group_flags, group_fleets, group_gears, group_species:

  Logical. If `TRUE`, catch is combined across all values of that field
  and the column is omitted from the output. Defaults:
  `group_fleets = TRUE`, others `FALSE`.

- ungroup_eez:

  Logical. If `TRUE`, catch is returned by the EEZ in which it occurred
  (`eez_code`) rather than by ocean. Default = `FALSE`.

- show_sql:

  Logical. If `TRUE`, prints the SQL used to extract the data.

## Value

A
[`tibble::tibble()`](https://tibble.tidyverse.org/reference/tibble.html)
with one row per unique combination of the ungrouped fields. Possible
columns are `ocean_code`, `flag_code`, `fleet_code`, `eez_code`,
`in_arch`, `gear_code`, `sp_code` and `year`, plus `catch_mt` (catch in
metric tonnes) and `data_source`. Fields that are grouped (e.g.
`group_species = TRUE`) are omitted.

## Details

Assumes `.sql_filter(column, values, exclude = FALSE)` returns a valid
SQL condition for any input, including `NULL` (e.g. `"1 = 1"`).

## Examples

``` r
if (FALSE) { # \dontrun{
get_ace(
  ocean   = "WX",
  flag    = c("ID", "VN"),
  gear    = "L",
  species = c("YFT", "SKJ"),
  year    = 2024:2025
)

# All oceans, flags, gears, species and years
get_ace(ocean = NULL)

# Catch by EEZ, combined across gears
get_ace(ungroup_eez = TRUE, group_gears = TRUE, year = 2024)
} # }
```
