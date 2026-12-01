# Convert coordinate strings to decimal degrees

This function will automatically detect latiude (presence of N or S), or
longitude (presence of E or W), and convert accordingly. Longitude is
outputed on the 0 to 360 degree scale.

## Usage

``` r
coord_as_decimal(x)
```

## Arguments

- x:

  chr vector. E.g., "00N" or "155E" to be converted to decimal
