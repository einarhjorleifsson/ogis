# Base maps

The base map is what lies under your layers. A map comes with a list of
them,
[`og_basemaps()`](https://einarhjorleifsson.github.io/ogis/reference/og_palettes.md),
and the reader switches between them under *Base map* at the foot of the
side panel.

``` r

library(ogis)
positions <- og_example("trawlsurvey")
```

## The ones that come with ogis

``` r

vapply(og_basemaps(), `[[`, "", "label")
#> [1] "Dark grey (Esri)"           "Sea floor (EMODnet)"       
#> [3] "Sea floor, dark (EMODnet)"  "Sea floor, light (EMODnet)"
#> [5] "Ocean (Esri)"               "Light grey (Esri)"         
#> [7] "Satellite (Esri)"           "OpenStreetMap"             
#> [9] "None"
```

None of them needs a key or an account. The first in the list is the one
a map opens on: the dark grey, on which the layers’ colours stand out.
To open on another, name it by its `id`:

``` r

og_map(positions, basemaps = og_basemaps("satellite")) |>
  og_point(colour = speed, name = "Positions")
```

Some defaults follow the ground the map opens on, so that they can be
read on it: on a dark base map a text is pale with a dark halo, an
area’s outline is pale, place names are white, and a grid of cells is
coloured in `moss`, which runs from dim to pale. On a light one they are
dark, and the grid in `magma`.

To offer only some of them, subset the list. Here two, and the map opens
on the first:

``` r

ids <- vapply(og_basemaps(), `[[`, "", "id")
og_map(positions, basemaps = og_basemaps()[ids %in% c("light", "satellite")])
```

`"none"` is an empty base map: your layers on a plain background, with
no network needed at all.

## A base map of your own

A base map is a MapLibre style, or a picture’s tiles by address: by zoom
and place (`{z}/{x}/{y}`), or a WMS’s `GetMap` with each tile’s box
(`{bbox-epsg-3857}`). The first given is the one the map opens on, the
others choices under *Base map*. Here GEBCO’s shaded sea floor from its
WMS, which reaches past Europe’s seas, then ogis’s own:

``` r

gebco <- list(
  id = "gebco", label = "Sea floor (GEBCO)",
  attribution = "Imagery reproduced from the GEBCO Grid, GEBCO Compilation Group",
  tiles = paste0(
    "https://wms.gebco.net/mapserv?SERVICE=WMS&VERSION=1.3.0&REQUEST=GetMap",
    "&LAYERS=GEBCO_LATEST&STYLES=&FORMAT=image/png&CRS=EPSG:3857",
    "&WIDTH=256&HEIGHT=256&BBOX={bbox-epsg-3857}"
  )
)
og_map(positions, basemaps = c(list(gebco), og_basemaps())) |>
  og_point(colour = behaviour, name = "Positions")
```

A picture alone has no place names, and the layers’ texts are drawn in
the browser’s own font. `labels`, a style’s address, puts that style’s
names over it with its fonts, as on
[`og_basemaps()`](https://einarhjorleifsson.github.io/ogis/reference/og_palettes.md)’s,
which take Carto’s.
