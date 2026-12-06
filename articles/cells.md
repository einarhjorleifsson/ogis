# Values by cell, and place names

Two one-line maps for data that are already summarised:
[`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md)
for a table of cells with a value, such as fishing effort, and
[`og_names()`](https://einarhjorleifsson.github.io/ogis/reference/og_names.md)
for a list of place names. Each is also a layer in a pipe, over the sea
floor or under your own points.

``` r

library(ogis)
positions <- og_example("trawlsurvey")
```

## Values by cell

[`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md)
colours a table of cells by a value per square kilometre, such as hours
of fishing by cell, gear and year; the page has a control for each of
the table’s other columns, and the colours’ own. As the page asks for a
tile, DuckDB sums the cells under it to the size chosen in the page’s
*Cells*, the reader’s choices applied. Here the survey’s positions
counted by 0.02-degree cell (each corner in thousandths of a degree),
vessel and what it was doing; choose a vessel, or hauling:

``` r

by_cell <- positions |>
  dplyr::mutate(ix = floor(lon * 50) * 20, iy = floor(lat * 50) * 20, one = 1) |>
  dplyr::count(vid, behaviour, ix, iy, wt = one, name = "positions")
og_map() |>
  og_cells(by_cell, name = "Positions by cell",
           labels = c(vid = "Vessel", behaviour = "Doing", positions = "Positions"))
```

`labels` names the columns where the file’s data dictionary does not, as
it can a gear’s code (`codes`). A column of years is chosen as a span,
from and to; `one_of` names a column whose values are ways of counting
the same thing (two definitions of fishing), shown one at a time. The
arguments are where the map starts:

``` r

og_cells(effort, filter = list(gid = 6, year = c(2015, 2020)), one_of = "preset",
         palette = "blues", opacity = 60, limits = c(0.5, 300), name = "Fishing effort")
```

## Cell sizes

The page’s *Cells* draws the cells at 0.05, 0.01, 0.005 or 0.001
degrees, and opens on 0.01. The first is the c-square of the ICES VMS
datacall. A size is offered only where the table’s own cells allow it: a
table of 0.01-degree cells is drawn at 0.05 and 0.01, never finer.
`sizes` lists your own, in the order the page shows them, and the page
then opens on the first, or on `cell`:

``` r

og_cells(effort, sizes = c(0.02, 0.01, 0.002))
og_cells(effort, sizes = c(0.02, 0.01, 0.002), cell = 0.002)
```

A size may be a rectangle, its width and height in degrees. A degree of
longitude is shorter than one of latitude, by half at 60 degrees north,
so a cell half as high as wide is about square on the ground from 60 to
66 degrees north:

``` r

og_cells(effort, sizes = list(c(0.02, 0.01), c(0.01, 0.005), c(0.002, 0.001)))
```

Every size must be a whole number of the table’s cells, so cells summed
at 0.001 degrees allow most choices.
[`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)
takes `sizes` and `cell` too, and sums its effort in the largest cells
that every size is a whole number of.

## The unit of a value

A cell’s sum depends on the cell. Ten hours in a 0.05-degree cell and
ten hours in a 0.001-degree cell are not the same intensity of fishing:
the first cell is 2,500 times the larger. And cells of one size in
degrees are not one size on the ground: a 0.01-degree cell is about 0.56
km² at 63 degrees north and 0.48 km² at 67. So
[`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md)
divides a value by its cell’s area, and the colours mean the same at
every size and latitude. What the area is counted in is the reader’s
choice, the page’s *Per*, and `per` says where the page starts:

| `per` | A value is drawn | Use |
|----|----|----|
| `"km2"` | per square kilometre (the default) | intensity, in the unit most reports use |
| `"nmi2"` | per square nautical mile | the same picture, 3.43 times the numbers |
| `"cell"` | as the cell’s plain sum | totals, to be read at one cell size |

The legend names the value and its unit under the bar (“Hours per km²”),
and so do the *Value* list and a cell’s popup. Between a square
kilometre and a square nautical mile only the numbers change: the floor
and the cap of the colours move by the same factor, and the map looks
the same. The cell’s sum is another picture, which grows with the cell’s
size, so the colours are fitted to the view again. Choose it when the
number wanted is a total, such as the hours in an ICES rectangle; do not
compare it between cell sizes.

### Swept area ratio

For a towed gear the value often wanted is the swept area ratio: the
area the gear swept in a cell over the cell’s own area. It has no unit;
1 says the gear swept an area as large as the cell, 2 that it did so
twice. It says nothing of where in the cell: half of it may have been
swept four times and the rest never.

ogis does not know a gear’s width, so the swept area is yours to make,
as a column in square kilometres: the distance towed times the gear’s
width. `ratio` names that column. It is then always divided by its
cell’s area in km², whatever *Per* is, and labelled with no unit.

Here the survey’s hauling pings, each given the time to the next ping
(ten minutes; never over fifteen), in 0.005-degree cells. The width, 100
m between the trawl doors, is made up for the example:

``` r

width_km <- 0.1
swept <- positions |>
  dplyr::collect() |>
  dplyr::arrange(vid, time) |>
  dplyr::group_by(vid) |>
  dplyr::mutate(hours = pmin(as.numeric(dplyr::lead(time) - time, units = "hours"), 0.25)) |>
  dplyr::ungroup() |>
  dplyr::filter(behaviour == "hauling", !is.na(hours)) |>
  dplyr::mutate(ix = floor(lon * 200) * 5, iy = floor(lat * 200) * 5,
                swept = speed * 1.852 * hours * width_km) |>
  dplyr::summarise(hours = sum(hours), swept = sum(swept), .by = c(vid, ix, iy))
og_map() |>
  og_cells(swept, ratio = "swept", name = "Trawling",
           labels = c(vid = "Vessel", hours = "Hours", swept = "Swept area ratio"))
```

*Value* has the two: the hours follow *Per*, the ratio does not. Change
*Cells* from 0.01 to 0.05: the hours per km² fall where a few tows lie
in a large cell, and the sum (*Per*: cell) rises.

## Place names

[`og_names()`](https://einarhjorleifsson.github.io/ogis/reference/og_names.md)
writes a list of place names, each from its own zoom (`min_zoom`), the
larger first where they meet (`level`); the page’s *Find* box looks
through them, accents aside and `ð` as `d`, and a click on one shows
what else the table holds. Its controls, folded under ▸, set the names’
colour and the zoom they appear at; where the names have areas, those
are a layer of their own. Here a few of Iceland’s bays and banks, at
rough places:

``` r

places <- data.frame(
  name = c("Faxaflói", "Breiðafjörður", "Ísafjarðardjúp", "Húnaflói", "Skagafjörður",
           "Eyjafjörður", "Skjálfandi", "Þistilfjörður", "Vopnafjörður", "Selvogsbanki"),
  lon = c(-22.6, -23.1, -22.8, -20.6, -19.6, -18.3, -17.5, -15.4, -14.6, -21.6),
  lat = c(64.4, 65.25, 66.12, 65.8, 65.95, 65.95, 66.12, 66.2, 65.8, 63.6),
  min_zoom = c(5, 5, 6, 5, 6, 6, 6, 6, 7, 6), level = c(1, 1, 2, 1, 2, 2, 2, 2, 3, 2),
  kind = c("bay", "bay", "fjord", "bay", "fjord", "fjord", "bay", "fjord", "fjord",
           "bank")
)
og_map() |>
  og_cells(by_cell, name = "Positions by cell",
           labels = c(vid = "Vessel", behaviour = "Doing", positions = "Positions")) |>
  og_names(places)
```

Type `thistil` in *Find*. A list of names kept as a file in its own
place on each computer is named once, as the depth model is; and the
cells too:

    OGIS_NAMES=D:/data/ornefni.parquet
    OGIS_CELLS=D:/data/effort.parquet

``` r

og_map() |>
  og_relief() |> og_contour() |> og_cells(name = "Fishing effort") |> og_names()
```
