# Get VMS trip and effort data

Extracts Vessel Monitoring System (VMS) trips joined to their effort
records (by EEZ, year and month) from the `tufman2` database. Each trip
is matched to the vessel's flag using the vessel instance that was valid
on the trip's departure date. All filters are optional; with no
arguments, every trip is returned.

## Usage

``` r
get_vms(
  flag = NULL,
  year = NULL,
  date_min = "1900-01-01",
  date_max = "2099-12-31",
  eez = NULL,
  gear = NULL,
  vessel_id = NULL,
  trip_id = NULL,
  exclude_flag = NULL,
  show_sql = FALSE
)
```

## Arguments

- flag:

  Optional character vector of flag codes to include. Defaults to `NULL`
  (all flags).

- year:

  Optional (int). Filter for year of trip departure date.

- date_min:

  Optional (chr: YYYY-MM-DD). Minimum date filter for VMS track. Note:
  this filter applies to the date of the VMS track, and therefore may
  split a trip - if you wish to keep trips whole, you can filter using
  the `year` argument.

- date_max:

  Optional (chr: YYYY-MM-DD). Maximum date filter for VMS track. Note:
  this filter applies to the date of the VMS track, and therefore may
  split a trip - if you wish to keep trips whole, you can filter using
  the `year` argument.

- eez:

  Optional character vector of eez codes to include.

- gear:

  Optional (chr). Filter for gear type, based on the gear that is
  registered to the vessel.

- vessel_id:

  Optional (but recommended) character vector of vessel_id values to
  include.

- trip_id:

  Optional character vector of trip_id values to include.

- exclude_flag:

  Optional character vector of flag codes to exclude. Defaults to `NULL`
  (no exclusions).

- show_sql:

  Logical. If `TRUE`, the cleaned SQL query is displayed before it is
  run. The query is still executed. Defaults to `FALSE`.
