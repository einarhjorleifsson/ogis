# Vessel tracks: the track, a time panel of speed, trips, and the effort by cell

`og_tracks()` draws vessel tracks, a row a ping, for a look at what a
track's processing made of them: a time panel under the map with a
vessel's speed over time and lanes of what it was doing and of its trips
(a vessel chosen there, then one of its trips), the map showing the path
and pings of the window shown on the chart, the pings coloured by speed,
the slowest the lightest, or by what the vessel was doing, and slow or
fast pings on top (*On top*); a band under the stretches where it was
fishing, hauling or setting; and the fishing effort by cell, summed from
the fishing pings' hours, showing the chosen vessel's, its gear's or the
fleet's
([`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md)'s
`follow`).

## Usage

``` r
og_tracks(
  map = NULL,
  data = NULL,
  vessel = NULL,
  time = NULL,
  lon = NULL,
  lat = NULL,
  speed = NULL,
  activity = NULL,
  trip = NULL,
  gear = NULL,
  hours = NULL,
  lanes = NULL,
  marks = NULL,
  compare = NULL,
  band = TRUE,
  fishing = NULL,
  effort = TRUE,
  sizes = c(0.05, 0.01, 0.005, 0.001),
  cell = NULL,
  span_open = c("whole", "first", "last"),
  speed_unit = NULL,
  ping_size = c(6, 16),
  time_label = "UTC",
  title = "Tracks",
  ...
)
```

## Arguments

- map:

  A map the pipe makes
  ([`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)),
  or the pings, which start one.

- data:

  The pings: a data frame, a lazy DuckDB table, or a parquet file's
  path; given here with no map, they start one, as in the map's place.

- vessel, time, lon, lat, speed, activity, trip, gear, hours:

  The columns, as strings, where their names are not found: the vessel,
  the time, the position, the speed (more than one: the first shown, the
  others ticked on in the panel; the first the pings' colour), what the
  vessel was doing (a lane, and the pings' other colour), its trip
  (chosen in the panel, a trip at a time), its gear, and the hours each
  ping stands for (the effort's).

- lanes:

  More lanes under the panel's chart, columns as strings
  (`c(observed = "ACTIVITY_L1")`): another method's trips, an observer's
  activity, ...

- marks:

  Columns that mark pings, as
  [`og_time()`](https://einarhjorleifsson.github.io/ogis/reference/og_time.md)'s
  `marks`.

- compare:

  Two columns to hold against each other, as strings, named for their
  sources (`c(ramb = "trip_id", other = "TRIP_ID")`), or a list of such
  pairs: two methods' trips, an inferred activity against an observer's.
  Each is a lane, and the panel marks, each a row of its own, the pings
  that one has and the other has not (in a trip by one method alone),
  and, where the two share their values (`"fishing"` in both), the pings
  they give differently.

- band:

  Whether the stretches of `activity` that are fishing, hauling or
  setting (values beginning "fish", "haul" or "set", any case) have a
  band under the track. `TRUE` by default; there is none without
  `activity`.

- fishing:

  The values of `activity` that are fishing, for the effort: by default
  those beginning "fish" (any case), or `TRUE` in a logical column.

- effort:

  The effort by cell: `TRUE`, summed from the fishing pings' `hours` by
  vessel, gear and year, and drawn at the sizes of `sizes` (the page's
  *Cells*); `FALSE`, none; or a table of cells for
  [`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md).

- sizes:

  The effort's cell sizes in degrees that the page offers, in the order
  given: by default 0.05 (a c-square, the ICES VMS datacall's), 0.01,
  0.005 and 0.001; `c(0.02, 0.01)` for others. A number is a square's
  side; a list holds rectangles too, each its width and height:
  `list(c(0.01, 0.005), c(0.002, 0.001))`, cells half as high in degrees
  as they are wide, about square on the ground at 60 to 66 degrees
  north.

- cell:

  The effort's cell size when the page opens: one of `sizes`; by default
  0.01 of the default sizes, the first of sizes given.

- span_open:

  With `trip`, what a vessel opens on: `"whole"`, its whole series (the
  default), `"first"`, its first trip, or `"last"`, its latest; as
  [`og_time()`](https://einarhjorleifsson.github.io/ogis/reference/og_time.md)'s.

- speed_unit:

  The speed's unit (`"kn"`), shown after the last step of the pings'
  legend and in their popup: by default the column's own, where the data
  give one.

- ping_size:

  The pings' diameter in pixels: two numbers, the least and the most, a
  size that follows the zoom (6 to 16 by default; the least where the
  pings stop lying on one another, growing as a size on the ground
  would), or one, a size that stays.

- time_label:

  The clock the times are on, shown beside them in the panel ("UTC" by
  default; "as written" for a file whose zone is not known).

- title:

  The page's title.

- ...:

  More for
  [`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md):
  `palette` (on a dark map `"moss"` by default, dim to pale), `per`
  (what the hours are per: `"km2"`, `"nmi2"` or `"cell"`), `follow`, ...

## Value

The map.

## Details

The map opens on a dark base map, and the colours are chosen for it. A
slow ping is what a reader looks for, so the speed runs from a pale
yellow (slow) through orange and red to a purple (fast), every colour
lighter than the ground. The effort's cells are a quiet green, dim where
little and pale where much. A band is a muted teal (fishing, hauling) or
violet (setting), darker than any ping on it: it says what a stretch is,
and the pings keep their own colour. The lanes take the bands' colours,
so a teal stretch of a lane is the teal band on the map. Given a map of
one's own (`map`), its base maps are kept.

The columns are found by their names: ramb's (`vid`, `time`, `lon`,
`lat`, `speed`, `voyage_key` or `trip_id`, `gear`, `hours`, and
`behaviour` or `activity`) or upper-case ones (`VESSEL_ID`, `DATE_TIME`,
`LONGITUDE`, `LATITUDE`, `SPEED`, `TRIP_ID`, `ACTIVITY`, `GEAR`), or
given.

## See also

[`og_time()`](https://einarhjorleifsson.github.io/ogis/reference/og_time.md),
[`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md);
ramb, which makes trips, fishing and hours of a track.

## Examples

``` r
# \donttest{
# the Danish small-scale vessels' tracks, as they come: behaviour, gear, no trips or hours
og_example("dansk") |>
  dplyr::filter(vessel_id %in% c("EX_1", "EX_12")) |>
  og_tracks(effort = FALSE)
#> <og_map> Tracks
#>   layers: band (geojson), pings (geojson)
#>   time panel: speed over time, 2 groups; lanes: behaviour
# }
```
