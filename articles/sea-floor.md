# The sea floor

A depth model is drawn three ways, each a layer of its own: its depth in
colour, its relief shaded
([`og_relief()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md)
draws both), and its lines of equal depth
([`og_contour()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md)).
All three are made in the page from one set of elevation tiles, so the
reader changes the colours, the light and the lines without anything
being fetched again.

``` r

library(ogis)
```

## Depth, relief and contours

[`og_relief()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md)
draws a depth model’s depth in colour and its relief shaded;
[`og_contour()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md)
the lines of equal depth, the charts’ depths a little heavier and
labelled, thinner lines between. Here the Danish waters’ depths, made
into tiles once by
[`og_tiles_dem()`](https://einarhjorleifsson.github.io/ogis/reference/og_tiles_dem.md)
and given to both, under the harbours:

``` r

depth <- og_tiles_dem(og_example("dansk_relief"), maxzoom = 6)
og_map(view = list(bounds = c(2.5, 54.5, 13, 58.5))) |>
  og_relief(depth) |>
  og_contour(depth) |>
  og_polygon(og_example("dansk_harbours"), fill = NA, colour = "#b2182b",
             name = "Harbours")
```

The arguments are where the map starts; the page’s controls, folded
under ▸ beside each layer’s name, change the colours, the shading and
the lines. The depth is grey at 75 % by default, quiet under the map’s
own data; a map whose subject is the sea floor might start otherwise:

``` r

og_relief(depth, palette = "seabed", opacity = 100, limits = c(5, 60), shade = 0.8)
og_contour(depth, major = c(10, 20, 30, 50), minor = FALSE)
```

A depth model kept as an MBTiles file in its own place on each computer
can be named once there, by a line in `.Renviron`
(`usethis::edit_r_environ()` opens it), so a script shared between
colleagues carries no path:

    OGIS_DEPTH=D:/data/depth.mbtiles

``` r

og_map() |> og_relief() |> og_contour() # the model OGIS_DEPTH names
```

## Where the depth comes from

[`og_tiles_dem()`](https://einarhjorleifsson.github.io/ogis/reference/og_tiles_dem.md)
makes the tiles from a grid: a raster file, a `terra` raster, or a table
of longitude, latitude and elevation, as `og_example("dansk_relief")`
is. Making them takes a moment, so make them once and give the result to
both layers, as above. A model that is already an MBTiles file is read
as it is by
[`og_tiles_mbtiles()`](https://einarhjorleifsson.github.io/ogis/reference/og_tiles_mbtiles.md),
or named once by `OGIS_DEPTH`.

## A layer of your own

What the layer functions do not draw, an
[`og_layer()`](https://einarhjorleifsson.github.io/ogis/reference/og_layer.md)
does, in MapLibre’s own terms: a style of your own on elevations,
contours or tiles of your own.
[`og_add_layer()`](https://einarhjorleifsson.github.io/ogis/reference/og_add_layer.md)
puts one into the pipe, in a box of the sidebar of its own. Here the
Danish depths again, in colour by a layer written out in full, as
[`og_relief()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md)
writes it:

``` r

own <- og_layer(
  "depth", "dem", label = "Depth",
  tiles = og_tiles_dem(og_example("dansk_relief"), maxzoom = 6),
  style = list(list(id = "depth-colour", type = "color-relief")),
  colour = list(palette = "seabed", opacity = 75)
)
og_map(view = list(bounds = c(2.5, 54.5, 13, 58.5))) |>
  og_add_layer(own, section = "Sea floor") |>
  og_polygon(og_example("dansk_harbours"), fill = NA, colour = "#b2182b",
             name = "Harbours")
```

The harbours, their outlines alone, reach from Greenland to the Black
Sea, so `view` opens the map on the grid’s box. Elevations and contours
go under the base map’s place names, whatever their order in the pipe;
the box *Depth* has the colours’ controls.
