# Visualise a VMS track

Maps Vessel Monitoring System (VMS) positions, as returned by
[`get_vms()`](https://pacificcommunity.github.io/fishextract/reference/get_vms.md),
over a Pacific basemap. Tracks are coloured by vessel and can be
displayed as a static or interactive plot.

## Usage

``` r
plot_vms(
  vms_extract,
  show_eez = FALSE,
  eez = NULL,
  show_points = TRUE,
  show_line = TRUE,
  show_legend = FALSE,
  line_alpha = 0.5,
  point_alpha = 0.5,
  interactive = FALSE
)
```

## Arguments

- vms_extract:

  A data frame returned by
  [`get_vms()`](https://pacificcommunity.github.io/fishextract/reference/get_vms.md),
  containing the columns `vessel_id`, `vessel_name`, `datetime`, `lat`
  and `lon360` (longitude on a 0-360 scale). If `eez_code` is present,
  it is included in the hover text when `interactive = TRUE`.

- show_eez:

  Logical. Should Exclusive Economic Zone (EEZ) boundaries be drawn? Set
  to `TRUE` automatically if `eez` is supplied.

- eez:

  Character vector of flag codes selecting which EEZs to draw, passed to
  the `eez_flag` argument of
  [`plot_pacific()`](https://pacificcommunity.github.io/fishextract/reference/plot_pacific.md).
  If `NULL` (default), no flag filter is applied.

- show_points:

  Logical. Should individual positions be drawn?

- show_line:

  Logical. Should positions be joined, in time order, into a track for
  each vessel?

- show_legend:

  Logical. Should the vessel legend be shown below the plot?

- line_alpha, point_alpha:

  Opacity of the track lines and points, from 0 (transparent) to 1
  (opaque).

- interactive:

  Logical. If `TRUE`, return a `plotly` plot with hover text giving
  vessel name, vessel ID, time, position and EEZ.

## Value

A `ggplot` object, or a `plotly` object if `interactive = TRUE`.

## Details

Rows with a missing `vessel_id`, `lat` or `lon360` are removed before
plotting. Legend labels combine the vessel name with the last four
characters of the vessel ID. Map limits extend 1° beyond the range of
the data.

## See also

[`get_vms()`](https://pacificcommunity.github.io/fishextract/reference/get_vms.md),
[`plot_pacific()`](https://pacificcommunity.github.io/fishextract/reference/plot_pacific.md)

## Examples

``` r
if (FALSE) { # \dontrun{
vms <- get_vms() # add your query arguments

plot_vms(vms)
plot_vms(vms, show_points = FALSE, show_legend = TRUE)
plot_vms(vms, interactive = TRUE)
} # }
```
