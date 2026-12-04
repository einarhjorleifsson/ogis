# The side panel

Every map has a panel on its left. It is where the reader turns layers
on and off, changes what they are coloured by, picks which rows to show,
searches, and changes the base map. Nothing in it needs code of yours:
each control is there because of an argument you gave, and this page
goes through them from the top of the panel to its foot.

``` r

library(ogis)
positions <- og_example("trawlsurvey")
tows <- og_example("trawlsurveytows")
```

## A map to try it on

The example data are the positions of four vessels on the Icelandic
groundfish survey in March 2019, and the tows they took. This one map
has most of what a panel can hold; the sections below take it apart.

``` r

og_map(positions, title = "Groundfish survey, March 2019",
       choose = vid,
       sections = list(Reference = list(open = FALSE))) |>
  og_path(group = vid, time = time, name = "Tracks",
          info = "Each vessel's positions joined in the order of time.") |>
  og_point(colour = c(behaviour, speed), choose = speed,
           units = c(speed = "kn"),
           popup = c(vid, time, speed, behaviour),
           name = "Positions",
           info = "One row a position, with whether a tow was on.") |>
  og_line(tows, colour = "#9aa7b4", popup = id.lgs, search = id.lgs,
          name = "Tows", section = "Reference")
```

Try it:

1.  Untick *Tracks* to hide the lines.
2.  Under *Positions*, change *Colour by* from `behaviour` to `speed`.
3.  At the top, untick vessel `1131`, or press › to step through the
    vessels one at a time.
4.  Type `4906` in *Find* and click one of the tows it lists.
5.  Open *Base map* at the foot and pick another.

## The panel from top to foot

| Part | What it does | Comes from |
|----|----|----|
| Title | The page’s name | `og_map(title = )` |
| 🔗 | Copies a link to the map exactly as it now looks | always there |
| Language buttons | Switch the page’s language | `og_map(languages = )`, with two or more |
| *Find* | Searches a column’s values and goes to the row | `search =` on a layer |
| Choices for the whole map | Pick which rows every layer shows | `og_map(choose = )` |
| *Selection* and *Time* | The time panel’s group, span and columns | [`og_time()`](https://einarhjorleifsson.github.io/ogis/reference/og_time.md), [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md) |
| Boxes of layers | One row for each layer, in boxes that fold | `section =` on a layer |
| *Notes* | Notes pinned on a served map | `og_serve(notes = )` |
| *Base map* | The base maps to choose from | `og_map(basemaps = )` |
| *About* | A text about the map | `og_map(about = )` |
| Status line | “loading tiles…”, then the zoom | always there |

On a narrow screen, such as a phone, the panel starts closed behind a ☰
button, and ✕ closes it again.

## A layer’s row

Each layer has one row: a box to tick, its name, and how many rows it
holds (“8,918 points”).

``` r

og_point(colour = behaviour,
         name = "Positions",   # the name beside the box
         info = "One row a position, with whether a tow was on.",  # behind ⓘ
         visible = FALSE)      # unticked when the page opens
```

- **`name`** is what the reader sees. Give every layer one; without it
  the layer is called after its kind (“Points”).
- **`info`** is a sentence or two about the layer, shown when the reader
  clicks ⓘ. Say here what a row is and where the data come from.
- **`visible = FALSE`** starts the layer off. Use it for layers that are
  there for reference, so the map opens uncluttered.

When a layer is ticked, its controls and its legend show under its name;
unticked, they fold away.

## Boxes

Layers sit in boxes that fold. With nothing said, every layer goes into
one box, *Layers*. `section` names another, and a box is made the first
time a layer names it:

``` r

og_map(positions, sections = list(Reference = list(open = FALSE))) |>
  og_point(name = "Positions") |>                      # in "Layers"
  og_line(tows, name = "Tows", section = "Reference")  # in "Reference"
```

`sections` in
[`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)
is only needed to start a box folded (`open = FALSE`). The boxes are a
way to arrange the panel; they do not change which layer is drawn over
which. That is the order of the pipe (see
[Layers](https://einarhjorleifsson.github.io/ogis/articles/layers.md)).

## Colour by

Give `colour` several columns and the reader chooses between them. The
first is the one shown when the page opens, and the legend follows the
choice.

``` r

og_map(positions) |>
  og_point(colour = c(behaviour, speed, vid), name = "Positions")
```

A layer coloured by a number also has *On top*: whether the rows are
drawn in their own order, or with the low or the high values over the
others. Slow positions are easily hidden under fast ones; *low values*
brings them up.

## Choosing rows

`choose` names columns whose values the reader picks from. There are two
places for it, and they differ in reach:

``` r

og_map(positions, choose = vid) |>   # above the boxes: drives every layer
  og_path(group = vid, time = time) |>
  og_point(choose = speed)           # under the layer's name: this layer alone
```

The kind of control follows the column:

- **Text, a factor, a logical or a whole number** (a vessel, a gear, a
  year) is a list of its values, each with its number of rows. Up to
  twelve values are boxes to tick, so several can show at once; more
  than twelve are a drop-down list, one at a time.
- **A fraction, a date or a time** (a speed, a depth, a day) is a slider
  with two handles, a low and a high.

Three buttons sit beside each: ‹ and › step to the value before and
after, which is a quick way to look at one vessel or one day after
another, and *all* shows everything again. Several `choose` columns are
linked: each offers only the values the others have left.

``` r

og_map(positions, choose = c(vid, behaviour)) |>
  og_point(colour = speed, choose = time, name = "Positions")
```

## Finding a row

`search` names a column for the *Find* box at the top of the panel. As
the reader types, the box lists the rows that match: whole matches
first, then values that begin with what was typed, then values that hold
it anywhere. Case and accents do not matter. A click on one takes the
map there, turns the layer on if it was off, and shows the row.

``` r

og_map() |>
  og_line(tows, colour = "#9aa7b4", popup = id.lgs, search = id.lgs,
          name = "Tows")
```

Type `4906`. Several layers may each have a `search` column; *Find*
looks through them all.

## Clicking the map

A click on a mark shows its row. `popup` chooses the columns, and
`labels` and `units` say how they are written:

``` r

og_map(positions) |>
  og_point(colour = behaviour,
           popup = c(vid, time, speed),
           labels = c(vid = "Vessel", time = "Time (UTC)", speed = "Speed"),
           units = c(speed = "kn"),
           hover = vid,
           name = "Positions")
```

`popup = TRUE`, the default, shows every column, and `popup = FALSE`
none. `hover` writes one column’s value beside the pointer as it passes
over a mark, with no click.

## The link remembers everything

Every choice the reader makes is written into the page’s address as it
is made: the layers that are on, what they are coloured by, the rows
chosen, the base map, and the place and zoom. So the address is always a
link to the map as it now looks. 🔗 copies it; a colleague who opens it
on the same served map, or in a copy of the same bundle, sees the same
view.

You can open a map on such settings from R too. They are the address’s
own names, the part after the `?`:

``` r

m <- og_map(positions, choose = vid) |>
  og_point(colour = c(behaviour, speed), name = "Positions")
og_serve(m, query = list(vid = "1277", positions_by = "speed", base = "satellite"))
```

The layer’s part of a name is its `id`, made from its `name` in lower
case (“Positions” is `positions`). Give `id` yourself when you want a
name that stays put while the wording of `name` changes.

## A title, an About box and languages

`title` names the page, at the top of the panel and on the browser’s
tab. `about` adds a box at the foot of the panel for a text about the
map: who made it, from what, and when. Its paragraphs are kept in
`texts`, each under a name of your choosing, and `about` lists the
names:

``` r

og_map(positions, title = "Groundfish survey, March 2019",
       texts = list(what = "Positions of four vessels on the Icelandic groundfish survey in March 2019.",
                    who = "Example data of the ogis package."),
       about = c("what", "who")) |>
  og_point(colour = behaviour, name = "Positions")
```

`texts` is also how a page speaks two languages. Give a text once for
each language under one name, use that name where the text would go (a
title, a layer’s `name` or `info`), and list the languages. The page
then has a button for each, at the top of the panel:

``` r

og_map(positions, title = "title",
       languages = c("en", "is"),
       texts = list(title = list(en = "Groundfish survey", is = "Stofnmæling botnfiska"),
                    pos = list(en = "Positions", is = "Staðsetningar"))) |>
  og_point(colour = behaviour, name = "pos")
```

## The sea floor, cells and tracks have controls of their own

The one-line maps add their own controls to their rows: a depth’s
colours and light folded under ▸ ([The sea
floor](https://einarhjorleifsson.github.io/ogis/articles/sea-floor.md)),
a grid’s filters, palette and colour scale ([Values by
cell](https://einarhjorleifsson.github.io/ogis/articles/cells.md)), and
the time panel’s *Selection* and *Time* boxes ([Vessel
tracks](https://einarhjorleifsson.github.io/ogis/articles/tracks.md)).
