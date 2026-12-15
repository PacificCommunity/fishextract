# Get VMS trip and effort data

Extracts Vessel Monitoring System (VMS) trips joined to their effort
records (by EEZ, year and month) from the `tufman2` database. Each trip
is matched to the vessel's flag using the vessel instance that was valid
on the trip's departure date. All filters are optional; with no
arguments, every trip is returned.

## Usage

``` r
get_vms(year = NULL, flag = NULL, exclude_flag = NULL, show_sql = FALSE, ...)
```

## Arguments

- year:

  Optional numeric vector of years to include (matched against the
  effort `year`). Defaults to `NULL` (all years).

- flag:

  Optional character vector of flag codes to include. Defaults to `NULL`
  (all flags).

- exclude_flag:

  Optional character vector of flag codes to exclude. Defaults to `NULL`
  (no exclusions).

- show_sql:

  Logical. If `TRUE`, the cleaned SQL query is displayed before it is
  run. The query is still executed. Defaults to `FALSE`.

- ...:

  Currently unused.

## Value

A tibble with one row per trip-effort record and the columns:

- vms_trip_id:

  Unique VMS trip identifier.

- vessel_id:

  Unique vessel identifier.

- departure_date, return_date:

  Trip departure and return dates.

- departure_port_id, return_port_id:

  Departure and return port unique identifiers.

- eez_code:

  EEZ in which the effort occurred.

- year, month:

  Year and month of the effort.

- day_at_sea:

  Days at sea.

- day_fishing:

  Days spent fishing or searching (need to confirm that this includes
  searching).

- rfmo:

  Regional fisheries management organisation area code (value of 1 or
  3).

- non_fishing_period_applied:

  Whether a non-fishing period was applied to the record.

- flag_code:

  Flag of the vessel at the time of departure.

- data_source:

  Constant `"vms"`, for identifying the source when combined with other
  datasets.
