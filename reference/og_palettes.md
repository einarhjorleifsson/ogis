# The palettes and base maps of a map

`og_palettes()`: nineteen palettes, each marked by `use` for the grid's
colours, a depth's or both.

## Usage

``` r
og_palettes()

og_basemaps(first = "dark")
```

## Arguments

- first:

  The `id` of the base map to put first, the one a map opens on: by
  default `"dark"`; `NULL` for the list's own order.

## Value

A list, each element with `id` and `label`: a palette with `source`,
`colors` and `use` (`"grid"`, `"depth"` or both); a base map with
`style` (a MapLibre style's address) or `tiles` (a raster address) with
`maxzoom` and `attribution`, and optionally `paint` (MapLibre's raster
paint, such as `raster-brightness-max`), `background` (the colour beyond
the picture's tiles), `labels` (a MapLibre style whose names are drawn
over the picture, with its fonts) and `label_layers` (a regular
expression for which of its layers: by default its symbol layers whose
id starts `place_`, `watername_` or `waterway_label`), or neither
(none). A raster address names a tile by `{z}`, `{x}` and `{y}`, or is a
WMS's GetMap in `EPSG:3857` whose box is `BBOX={bbox-epsg-3857}`;
MapLibre fills them in for each tile, and the server must allow the page
to read its pictures (CORS). Any base map may be the first, the one a
map opens on. One with neither `style` nor `labels` has no fonts of its
own: the layers' texts are drawn in the browser's. A style served by the
map's own server (a route of
[`og_serve()`](https://einarhjorleifsson.github.io/ogis/reference/og_serve.md)'s
`routes`) is given by a relative address, `"/x/style"`: the page may be
opened as `localhost` or as `127.0.0.1`, two origins to a browser, which
refuses the other's address. A palette of your own, given to
[`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)'s
`palettes`, needs `id`, `label` and `colors`; with no `use` it is
offered to the grid.

## Details

- For the grid, thirteen of nine colours. Ten run light (low) to dark
  (high), for a light base map, and change in lightness steadily
  (OKLab): from viridisLite (magma, viridis, plasma) and tidyterra
  (deep, scotland, population_dens, etopo1_bathy, colombia_bathy, gn_yl,
  blues). `moss` runs the other way, for a dark base map: a dim green a
  shade off the ground (low) to a pale one (high), where a palette that
  ends dark loses its highest cells;
  [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)'
  effort opens on it. The last two, terrain palettes, rise and fall in
  lightness.

- For a depth, seven looks, the colours a dem layer offers by default
  (its `colour$palettes`), shallow to deep: `quiet`, pale cyan-grey to
  mid grey-blue, low in chroma and stopping at mid lightness, so the
  relief's shading reads through it (the default); `seabed`, sand
  shading into mud seen through the water, a look and not a substrate;
  `deep`, the grid's too; `chart`, the nautical chart's convention, the
  shallows blue and the deeps near white; `grey`, a ground for other
  layers, pulling no overlay's hue; and two daring ones, `drained`, the
  seabed as if the sea were drained (GMT's globe hypsometry, the deeps
  green lowland, the banks brown hills), and `haxby`, marine geology's
  multibeam palette, orange shallows through green to deep blue. Each
  ends at least 0.03 in OKLab from the light base maps' land, so the
  shallowest water does not read as land. They were made for a
  bathymetry map of Icelandic waters (2026-11-09): quiet, seabed, chart
  and grey designed in OKLCh, drained and haxby resampled from tidyterra
  to 17 stops at even steps in OKLab, their whitest stops dropped.

`og_basemaps()`: base maps that show the sea floor, and none: EMODnet's
sea floor (its 2020 base layer), the same darkened, EMODnet's lighter
atlas (v12), and Esri's ocean, which reaches beyond Europe's seas. Each
is a picture with the place and sea names of a Carto style over it,
Positron's on the light ones and Dark Matter's on the dark. Then four
plain ones with no names over them (tiles alone, with no style to fetch:
the layers' texts are drawn in the browser's own font), where the layers
carry the colour: Esri's dark and light grey canvases (`dark`, `light`),
its satellite picture (`satellite`) and OpenStreetMap (`osm`). None
needs a key. A base map with `dark = TRUE` has a dark ground (`dark`,
`satellite`, `emodnet_dark`): the time panel
([`og_time()`](https://einarhjorleifsson.github.io/ogis/reference/og_time.md))
is dark on it, and the layer functions choose for it the defaults a
ground decides: a text pale with a dark halo, an area's outline pale,
the place names white, a grid in `moss`. A map opens on the first of its
base maps: by default Esri's dark grey, on which the layers' colours
stand out (the maintainer, 2026-12-04: "make dark the default basemap");
`og_basemaps("emodnet")` puts another first, and `og_basemaps(NULL)`
gives the list in its own order, EMODnet's sea floor first.

## Examples

``` r
# The palettes, and what each is for
p <- og_palettes()
data.frame(id = vapply(p, `[[`, "", "id"),
           use = vapply(p, function(x) paste(x$use, collapse = ", "), ""))
#>                 id         use
#> 1            magma        grid
#> 2          viridis        grid
#> 3           plasma        grid
#> 4             deep grid, depth
#> 5         scotland        grid
#> 6  population_dens        grid
#> 7     etopo1_bathy        grid
#> 8   colombia_bathy        grid
#> 9            gn_yl        grid
#> 10           blues        grid
#> 11            moss        grid
#> 12     high_relief        grid
#> 13            bcyr        grid
#> 14           quiet       depth
#> 15          seabed       depth
#> 16           chart       depth
#> 17            grey       depth
#> 18         drained       depth
#> 19           haxby       depth

# The base maps: the first, the dark grey, is the one a map opens on
b <- og_basemaps()
data.frame(id = vapply(b, `[[`, "", "id"), label = vapply(b, `[[`, "", "label"))
#>              id                      label
#> 1          dark           Dark grey (Esri)
#> 2       emodnet        Sea floor (EMODnet)
#> 3  emodnet_dark  Sea floor, dark (EMODnet)
#> 4 emodnet_light Sea floor, light (EMODnet)
#> 5         ocean               Ocean (Esri)
#> 6         light          Light grey (Esri)
#> 7     satellite           Satellite (Esri)
#> 8           osm              OpenStreetMap
#> 9          none                       None

# \donttest{
positions <- og_example("trawlsurvey")

# A map that opens on the satellite picture, the others still to choose from
og_map(positions, basemaps = og_basemaps("satellite")) |> og_point(colour = speed)
#> <og_map> Map
#>   layers: points (geojson)

# Only two to choose from
ids <- vapply(b, `[[`, "", "id")
og_map(positions, basemaps = b[ids %in% c("light", "satellite")]) |> og_point()
#> <og_map> Map
#>   layers: points (geojson)

# A palette by name for a layer's colours
positions |> og_point(colour = speed, palette = "plasma")
#> <og_map> Map
#>   layers: points (geojson)
# }
```
