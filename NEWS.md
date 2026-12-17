# fishextract (development version)

# fishextract 1.1.0

## New features

* Added ability to extract aggregated catch and effort data separated by school

## Breaking changes

* standardise column names that are outputted from the `get_*` and `lookup_*` functions
    * `*_id` = unique identifier (no realworld meaning)
    * `*_code` = readable shorthand code (e.g., `gear_code` = "L") that can be used in the lookup tables
    * `*_name` = readable description (e.g., `gear_name` = "Longline")
    * `*_mt` = unit of metric tonnes
    * `*_n` = count of something (e.g., `hooks_n`)
* renamed the function `lookup_flagnames()` to `lookup_flags()` to be consistent with the other lookup functions

## New features

* add `get_vms()` function to extract VMS information 

## Bug fixes

* `get_logbook_catch()` bug fix; now correct decimal conversion of kg to tonnes without rounding error

# fishextract 0.0.0.9000

* development version
