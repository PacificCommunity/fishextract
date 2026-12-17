# Add Stock assessment region boundaries to a Pacific map

Add Stock assessment region boundaries to a Pacific map

## Usage

``` r
plot_assessment_region(
  bounding_box,
  linewidth = 0.5,
  buffer = 0.05,
  plot = NULL,
  ...
)
```

## Arguments

- bounding_box:

  sf object either outputted from `get_md2_shp` or

- linewidth:

  Boundary line width. Defaults to `0.5`.

- buffer:

  Optional numeric. Buffer around outside of plotting area.

- plot:

  Optional ggplot object for the assessment regions to be plotted over

- ...:

  optional arguments to be passed to the `plot_pacific` function

## Value

A ggplot object with region boundary polygons added.

## Examples

``` r
if (FALSE) { # \dontrun{
plot_assessment_region(bounding_box = get_md2_shp(species ="YFT"))

# custom region
areas <- tibble::tribble(
  ~region_id, ~lon, ~lat,
  "1",         110,  0,
  "1",         145,  0,
  "1",         145,  20,
  "1",         110,  20,
  "2",         160,  0,
  "2",         165,  -20,
  "2",         190,  -15
)

plot_assessment_region(bounding_box = as_region(areas))
} # }
```
