# Layers

A map is built as a ggplot is: start it, then add a layer at a time with
the pipe. Each layer function draws one kind of mark, one mark for each
row of the data.

| Function | Draws | The data |
|----|----|----|
| [`og_point()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md) | a dot at each row’s position | `lon` and `lat`, or sf points |
| [`og_path()`](https://einarhjorleifsson.github.io/ogis/reference/og_path.md) | a line through the rows in the order of time, one for each group | `lon`, `lat` and a time |
| [`og_line()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md) | each row’s own line | sf lines, or a `geometry` column |
| [`og_segment()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md) | a straight line from a start to an end | two positions in each row |
| [`og_polygon()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md) | each row’s area | sf polygons, or a `geometry` column |
| [`og_text()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md) | a column’s value written at the row’s position | see [Labels](https://einarhjorleifsson.github.io/ogis/articles/labels.md) |

``` r

library(ogis)
positions <- og_example("trawlsurvey")
```

A map opens on a dark grey base map, on which colours stand out; [Base
maps](https://einarhjorleifsson.github.io/ogis/articles/basemaps.md) has
the others.

## The data

A layer takes its rows from a data frame, an sf object, a lazy DuckDB
table, or a parquet file given by its path (one file, a folder of them,
or a pattern such as `"pings/*.parquet"`). ogis hands them to DuckDB,
which cuts them into tiles as the page asks, so a file of millions of
rows is as easy to map as a small data frame.
[`og_example()`](https://einarhjorleifsson.github.io/ogis/reference/og_example.md)
returns a lazy table on an example file; the three lines below draw the
same map:

``` r

og_example("trawlsurvey") |> og_point()                    # a lazy table
og_example("trawlsurvey") |> dplyr::collect() |> og_point() # a data frame
og_point("my_folder/trawlsurvey.parquet")                   # a file, by its path
```

Positions are longitude and latitude in degrees (WGS 84). The columns
are taken to be `lon` and `lat`; name them if yours are called something
else:

``` r

og_point(my_data, lon = longitude, lat = latitude)
```

## Colour, size and opacity

`colour` is either a colour, in quotes, or a column, written bare. A
column gets a legend. Text and factors get a colour for each value;
numbers, dates and times a ramp between the 1st and the 99th percentile.

``` r

og_map(positions) |>
  og_point(colour = speed, size = 5, opacity = 0.7)
```

Change the ramp with `palette`, its ends with `limits`, and name the
unit the legend ends on with `units`:

``` r

og_map(positions) |>
  og_point(colour = speed, palette = "inferno", limits = c(0, 12),
           units = c(speed = "kn"))
```

For a column of text, name a colour for each value:

``` r

og_map(positions) |>
  og_point(colour = behaviour,
           palette = c(hauling = "#c0392b", "not hauling" = "#95a5a6"))
```

Left alone, a point’s `size` follows the zoom: 2 pixels when zoomed out,
growing to 8 as you zoom in. One number gives a size that stays; two
give other bounds, `size = c(1, 12)`.

## Layers with the pipe

[`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)
starts a map from data, and each layer function adds a layer over the
ones before. Here a line per vessel in the order of time, and the
positions over it: two columns to colour by (the first shown; the other
is a choice in the page), and a click that shows the row.

``` r

og_map(positions) |>
  og_path(group = vid, time = time, name = "Tracks") |>
  og_point(
    colour = c(behaviour, speed),
    popup = c(vid, time, speed, behaviour),
    name = "Positions"
  )
```

[`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)
with no data starts a map whose layers bring their own. The survey’s
tows are lines, one a row:

``` r

og_map() |>
  og_line(og_example("trawlsurveytows"), name = "Tows") |>
  og_point(positions, colour = behaviour, name = "Positions",
           visible = FALSE)
```

`visible = FALSE` leaves a layer off when the page opens; its box in the
sidebar turns it on.

## Rings and outlines

`stroke` draws each point as a ring of its colour, `stroke` pixels wide,
hollow, `size` across; `fill = NA` an area’s outline alone. A click
inside either still shows its row. Here the positions faster than 12
knots ringed over the others:

``` r

fast <- dplyr::filter(positions, speed > 12)
og_map(positions) |>
  og_point(colour = behaviour, name = "Positions") |>
  og_point(fast, colour = "#00a5c8", size = 14, stroke = 2,
           name = "Over 12 knots")
```

## The order of layers

Each layer is drawn over the ones before it, whatever box of the sidebar
it sits in (`section`). `order` in
[`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)
draws the layers it names first, by their `id`, under the others; the
sidebar keeps its own order. Here the tows, listed last under
*Reference*, drawn under the positions:

``` r

og_map(positions, order = "tows") |>
  og_point(colour = behaviour, name = "Positions") |>
  og_line(og_example("trawlsurveytows"), colour = "#9aa7b4", id = "tows",
          name = "Tows", section = "Reference")
```

## In MapLibre’s own terms

Every layer function takes MapLibre’s paint and layout properties by
their own names, in quotes, for what its own arguments do not reach; and
`id`, the name a page’s address and a script know the layer by. Here the
tows dashed:

``` r

og_map() |>
  og_line(og_example("trawlsurveytows"), colour = "#9aa7b4", name = "Tows",
          "line-dasharray" = list(2, 1))
```

## Where next

- [The side
  panel](https://einarhjorleifsson.github.io/ogis/articles/side-panel.md):
  what the reader can switch, choose and find, and the argument behind
  each control.
- [Labels](https://einarhjorleifsson.github.io/ogis/articles/labels.md):
  [`og_text()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md).
- [`?og_point`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md)
  lists every argument the layer functions share.
