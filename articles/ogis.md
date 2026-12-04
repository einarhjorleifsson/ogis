# Get started

ogis draws interactive maps of marine data from R: vessel tracks, survey
stations, effort by cell, depth. The maps are drawn in the browser by
[MapLibre](https://maplibre.org), and the data stay in DuckDB and reach
the page a tile at a time, so a map of millions of rows pans and zooms
as easily as one of a hundred.

## What you get

- Maps built with the pipe, a layer at a time: points, paths, lines,
  segments, areas and text.
- Data from a data frame, an sf object, a lazy DuckDB table or a parquet
  file, with no conversion.
- A side panel on every map, where the reader turns layers on and off,
  changes what they are coloured by, picks which rows to show and
  searches, with no code of yours.
- One-line maps of common kinds: the sea floor
  ([`og_relief()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md),
  [`og_contour()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md)),
  values by cell
  ([`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md)),
  place names
  ([`og_names()`](https://einarhjorleifsson.github.io/ogis/reference/og_names.md))
  and vessel tracks with a time panel
  ([`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)).
- A map shown from R, drawn live in a Quarto document, or written as a
  folder that opens with no R.

## Installation

``` r

# install.packages("remotes")
remotes::install_git("https://github.com/einarhjorleifsson/ogis", git = "external")
```

The example data are stored with Git LFS, which
`install_git(git = "external")` fetches and `install_github()` does not.

## Basic usage

A map takes four steps:

1.  Start with the data: a table with a row for each thing to draw.
2.  Add a layer with a layer function, such as
    [`og_point()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md),
    and say which column colours it.
3.  Add more layers with the pipe, if you want them.
4.  Print the map to show it.

``` r

library(ogis)

positions <- og_example("trawlsurvey")   # a row a position: vid, lon, lat, time, speed, behaviour

positions |>
  og_point(colour = behaviour)
```

That is a whole map. The example data are the positions of four vessels
on the Icelandic groundfish survey in March 2019.
[`og_point()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md)
found the columns `lon` and `lat`, gave each value of `behaviour` a
colour and a legend, and opened the map on the data. Pan it, zoom it,
and click a point to see its row.

## Adding to it

[`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)
starts a map that several layers share, and holds what belongs to the
whole map, such as its title. Here a line for each vessel, and the
positions over it:

``` r

og_map(positions, title = "Groundfish survey, March 2019") |>
  og_path(group = vid, time = time, name = "Tracks") |>
  og_point(colour = c(behaviour, speed),
           popup = c(vid, time, speed, behaviour),
           name = "Positions")
```

Each layer has a row in the side panel, under the name you gave it.
Untick *Tracks* to hide the lines. `colour` was given two columns, so
*Colour by* under *Positions* lets you switch between them.

A layer can bring its own data. The survey’s tows are lines in a file of
their own:

``` r

og_map(positions) |>
  og_point(colour = behaviour, name = "Positions") |>
  og_line(og_example("trawlsurveytows"), colour = "#9aa7b4", name = "Tows")
```

## Next steps

Read
[Layers](https://einarhjorleifsson.github.io/ogis/articles/layers.md)
and [The side
panel](https://einarhjorleifsson.github.io/ogis/articles/side-panel.md)
first: between them they cover what most maps need. Then, as you need
them:

- [Base
  maps](https://einarhjorleifsson.github.io/ogis/articles/basemaps.md):
  the ones that come with ogis, and your own.
- [Showing and sharing a
  map](https://einarhjorleifsson.github.io/ogis/articles/share.md): from
  R, in a document, or as a folder.
- [Labels](https://einarhjorleifsson.github.io/ogis/articles/labels.md):
  text on the map.
- [The sea
  floor](https://einarhjorleifsson.github.io/ogis/articles/sea-floor.md):
  depth, relief and contours.
- [Values by cell, and place
  names](https://einarhjorleifsson.github.io/ogis/articles/cells.md):
  effort grids and gazetteers.
- [Vessel
  tracks](https://einarhjorleifsson.github.io/ogis/articles/tracks.md):
  pings with a time panel under the map.
- [A page of your
  own](https://einarhjorleifsson.github.io/ogis/articles/own-page.md): a
  script of yours on the map, for pages that do more than show.

Every function’s help page has examples to copy from;
[`?og_point`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md)
is the one to keep open.
