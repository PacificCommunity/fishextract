# Changelog

## fishextract (development version)

#### Breaking changes

- [`get_aggregated_catcheffort()`](https://pacificcommunity.github.io/fishextract/reference/get_aggregated_catcheffort.md)
  now outputs catch as a nested column within the effort table, this
  avoids potential duplication of effort (summing up muliple effort
  values).
- `get_logbook_*()` functions now output a column called `lat` instead
  of `latd`

#### New features

- get_vms() now has a `year` filter, which filters for the year of the
  departure date.

#### Minor changes (bug fixes and improvements)

- changed the `ungroup_eez` arugment to `group_eez` to keep consistent
  with the other grouping argument naming conventions
- added `group_fleet`, `group_year`, `group_flag`, and `group_month`
  functions to the `catcheffort_byregion` function, these are optional
  arguments that allow the separation of certain groupings (e.g., if you
  want to get the catch for a given fleet within a assesment region)

## fishextract 1.2.0

### New features

- updated `get_vms` so that it actually returns the tracks for a given
  vessel or trip, rather than just the trip information.
- added `plot_vms` function to generate visualisation of vms track, this
  includes an interactive mapping feature - using the argument
  `interative = TRUE`

## fishextract 1.1.0

### New features

- Added ability to extract aggregated catch and effort data separated by
  school

## fishextract 1.0.0

### Breaking changes

- standardise column names that are outputted from the `get_*` and
  `lookup_*` functions
  - `*_id` = unique identifier (no realworld meaning)
  - `*_code` = readable shorthand code (e.g., `gear_code` = “L”) that
    can be used in the lookup tables
  - `*_name` = readable description (e.g., `gear_name` = “Longline”)
  - `*_mt` = unit of metric tonnes
  - `*_n` = count of something (e.g., `hooks_n`)
- renamed the function `lookup_flagnames()` to
  [`lookup_flags()`](https://pacificcommunity.github.io/fishextract/reference/lookup_flags.md)
  to be consistent with the other lookup functions

### New features

- add
  [`get_vms()`](https://pacificcommunity.github.io/fishextract/reference/get_vms.md)
  function to extract VMS information

### Bug fixes

- [`get_logbook_catch()`](https://pacificcommunity.github.io/fishextract/reference/get_logbook_catch.md)
  bug fix; now correct decimal conversion of kg to tonnes without
  rounding error

## fishextract 0.0.0.9000

- development version
