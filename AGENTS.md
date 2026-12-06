# ogis — agent notes

*Seeded 2026-11-18 by Claude (AI), from ogis’s code, NEWS and git log,
its Claude memories and fishycode’s records; not yet read by the
maintainer. What is true now: keep it short and current, and change it
in the same commit as the fact it records.*

## What ogis is

Interactive maps for marine data, drawn in the browser by MapLibre GL
JS. The data stay in DuckDB and reach the page as vector tiles, so a map
of millions of rows stays fast. A map is served from R on the local
machine
([`og_serve()`](https://einarhjorleifsson.github.io/ogis/reference/og_serve.md))
or written as a folder that opens from its `index.html` with no R
([`og_bundle()`](https://einarhjorleifsson.github.io/ogis/reference/og_bundle.md)).
It is a general package, in the company of leaflet, mapview and tmap:
generic, not Icelandic, not for fishing alone.

There are three doors to a map (fishycode plan 072):

- the layer functions in the pipe, named after ggplot2’s geoms
  (`og_map() |> og_point() |> og_path()`);
- a layer in MapLibre’s own terms
  ([`og_layer()`](https://einarhjorleifsson.github.io/ogis/reference/og_layer.md),
  [`og_add_layer()`](https://einarhjorleifsson.github.io/ogis/reference/og_add_layer.md));
- one-line maps of a known kind
  ([`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md),
  [`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md),
  [`og_names()`](https://einarhjorleifsson.github.io/ogis/reference/og_names.md),
  [`og_relief()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md),
  [`og_contour()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md)).

`og_view()` is still to come. ogis began as ramb’s map viewer
(`rb_map*()`). It moved out as rebelrebel (`rr_`) on 2026-11-10 and was
renamed ogis (`og_`) on 2026-11-18 (fishycode decision 327). Older NEWS
entries and fishycode’s plans keep the names of their day.

## Where things are

| Path | Holds |
|----|----|
| `R/map.R` | [`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md), [`og_section()`](https://einarhjorleifsson.github.io/ogis/reference/og_section.md), [`og_layer()`](https://einarhjorleifsson.github.io/ogis/reference/og_layer.md), the page’s config. `.og_map_engine` (now 7) must equal `ENGINE` in the page; change both together whenever the page and the server stop fitting each other. |
| `R/serve.R` | [`og_serve()`](https://einarhjorleifsson.github.io/ogis/reference/og_serve.md), [`og_stop()`](https://einarhjorleifsson.github.io/ogis/reference/og_serve.md), the server (`.og_map_app()`): `/config.json`, `/meta`, `/time`, `/fit`, `/row`, `/search`, `/data`, `/tiles`, `/notes`, `/verdicts`, and a map’s own routes under `/x/`. `.og_map_query()` reads every query the way a form writes it (`+` is a space). |
| `R/layers.R` | The layer functions: [`og_point()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md), [`og_path()`](https://einarhjorleifsson.github.io/ogis/reference/og_path.md), [`og_line()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md), [`og_segment()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md), [`og_polygon()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md), [`og_text()`](https://einarhjorleifsson.github.io/ogis/reference/og_point.md). |
| `R/time.R`, `R/tracks.R` | [`og_time()`](https://einarhjorleifsson.github.io/ogis/reference/og_time.md), the time panel under the map; [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md), vessel tracks in one line. |
| `R/cells.R`, `R/names.R`, `R/relief.R` | [`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md), [`og_names()`](https://einarhjorleifsson.github.io/ogis/reference/og_names.md), [`og_relief()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md), [`og_contour()`](https://einarhjorleifsson.github.io/ogis/reference/og_relief.md). |
| `R/tiles.R`, `R/pmtiles.R`, `R/bundle.R` | Tile makers ([`og_tiles_table()`](https://einarhjorleifsson.github.io/ogis/reference/og_tiles_table.md), [`og_tiles_dem()`](https://einarhjorleifsson.github.io/ogis/reference/og_tiles_dem.md), [`og_tiles_mbtiles()`](https://einarhjorleifsson.github.io/ogis/reference/og_tiles_mbtiles.md)), the PMTiles writer, [`og_bundle()`](https://einarhjorleifsson.github.io/ogis/reference/og_bundle.md). |
| `R/notes.R`, `R/script.R`, `R/quick.R` | Readers’ notes and verdicts; [`og_script()`](https://einarhjorleifsson.github.io/ogis/reference/og_script.md), a page’s own script; [`og_add_layer()`](https://einarhjorleifsson.github.io/ogis/reference/og_add_layer.md). |
| `R/colours.R`, `R/palettes.R`, `R/duckdb.R`, `R/example.R` | Colours, palettes and base maps; DuckDB connections; [`og_example()`](https://einarhjorleifsson.github.io/ogis/reference/og_example.md). |
| `inst/engine/index.html` | The page: one file (~2,950 lines) of HTML, CSS and JavaScript, served and bundled alike. |
| `inst/engine/vendor/` | MapLibre GL JS 6.19.0 repackaged as classic scripts, pmtiles.js, maplibre-contour and uPlot, each with its licence (`inst/COPYRIGHTS`). |
| `inst/extdata/` | The example parquet files, stored with Git LFS ([`og_example()`](https://einarhjorleifsson.github.io/ogis/reference/og_example.md)). |
| `tests/testthat/` | Tests. Helpers: `helper-browser.R` (headless Chrome through chromote: `open_page()`, `page_eval()`, `wait_until()`, `serve_dir()`), `helper-spatial.R` (`skip_if_no_spatial()`, `mvt_count()`), `helper-pmtiles.R`. |
| `vignettes/articles/` | Quarto articles with live maps, built into the pkgdown site and grouped in `_pkgdown.yml`: `ogis` (Get started), `layers`, `side-panel`, `basemaps`, `share`, `labels`, `sea-floor`, `cells`, `tracks`, `own-page`. `pkgdown/extra.css` hides the “On this page” list. |
| `tools/` | Run by hand at each MapLibre update: `vendor-maplibre.R <version>`, then `firefox-check.R`. |
| `data-raw/` | How the example files were changed. |
| `.github/workflows/` | R CMD check on macOS, Windows and Ubuntu; the pkgdown site, rebuilt on every push to `main`. |

## How a change lands

1.  **Work in a worktree on a branch** (`git worktree add`) when another
    session may be using `~/R/Pakkar/ogis`: one may hold uncommitted
    work there, or serve maps from it. Never switch that checkout’s
    branch.
2.  **A test that fails before the change and passes after it.** A
    change to the page also gets a headless-Chrome test: served
    (`og_serve(wait = FALSE)` and `open_page()`), or bundled
    ([`og_bundle()`](https://einarhjorleifsson.github.io/ogis/reference/og_bundle.md)
    and `serve_dir()`).
3.  **Bump the version** in `DESCRIPTION` with each change: `YYYY.MM.DD`
    for the day’s first, then `.1`, `.2`.
4.  **Add a NEWS.md entry** under a heading `# ogis <version>` at the
    top: bullets with a bold lead, what changed and why, the
    maintainer’s words where the choice was theirs, and measured
    numbers.
5.  **Run R under `LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8`.** R in Claude’s
    shell does not start in UTF-8. There, `devtools::document()` writes
    `<U+00F6>` into other Rd files (revert those), and eight notes and
    verdicts tests skip.
6.  **Check**: `devtools::test()`. It sets `NOT_CRAN`; without it the
    Chrome tests skip. Two tests run only against the installed ogis: a
    Quarto document’s maps, and `og_serve(wait = TRUE)` from Rscript.
    Then `devtools::check()`, and
    [`pkgdown::build_article()`](https://pkgdown.r-lib.org/reference/build_articles.html)
    for an article. The change is done when CI passes on all three
    systems.
7.  **Commit message**: what changed, with the version in brackets,
    e.g. `og_cells() and og_names(): ... (2026.11.18.15)`. Commit as
    work lands; push only when asked, since each push to `main` rebuilds
    the public site.
8.  **Install** from a clone with LFS:
    `remotes::install_git("https://github.com/einarhjorleifsson/ogis", git = "external", force = TRUE)`.
    `install_github()` installs the LFS pointers instead of the data,
    and over such an install, from the same commit, remotes skips
    without `force = TRUE`. `packageDescription("ogis")` says what is
    installed; `RemoteSha` is empty after an install from the local
    tree.

## Rules

- **The repository and the site are public.** Never put Icelandic
  internal data into the package, its tests, articles or site: the depth
  model, the effort cells, the place names, vessel data, or anything
  made from them. Each of these reaches ogis as one file, named by
  `OGIS_DEPTH`, `OGIS_CELLS` or `OGIS_NAMES` in `.Renviron`. Articles
  use public data:
  [`og_example()`](https://einarhjorleifsson.github.io/ogis/reference/og_example.md)
  (ramb’s `dansk`, the 2019 March survey), EMODnet, GEBCO.
- **Platform independent** (the maintainer, 2026-11-17): Linux, macOS
  and Windows alike. Use
  [`file.path()`](https://rdrr.io/r/base/file.path.html) and
  [`tempfile()`](https://rdrr.io/r/base/tempfile.html), never `/tmp` or
  a shell call. Write files as UTF-8 explicitly. Tests that need Chrome
  skip where there is none.
- **Articles are the feedback loop** (2026-11-17): each feature lands
  with an article that builds a real map with it. Code that is long or
  awkward in an article, or needs `:::`, means the functions are wrong.
- **ogis does not depend on ramb.** ramb is installed only for the
  site’s tracks article (`Config/Needs/website`).
- **ogis views; it does not edit** (2026-11-17, fishycode plan 076). A
  page that edits builds on ogis’s documented surface:
  [`og_script()`](https://einarhjorleifsson.github.io/ogis/reference/og_script.md),
  `og_serve(routes = )`, and in the page `og.on()`, `og.state()`,
  `og.fetch()`, `og.window()`. It uses no `:::` and no copied page. A
  fault such a page finds is fixed in ogis, with a test.
- **Keep it simple** (2026-11-11): options studied and set aside are not
  built unasked. These include MLT, GeoArrow with deck.gl, DuckDB-WASM,
  FlatGeobuf, and a `.duckdb` file as the store (parquet stays the
  store).
- **MapLibre is pinned.** It changes only at a chosen version, through
  `tools/vendor-maplibre.R`, checked in Chrome (the suite), Firefox
  (`tools/firefox-check.R`) and Safari (fishycode plan 077, decision
  328).

## Records

ogis keeps no plans or decisions of its own. NEWS.md says what changed,
and fishycode (`~/stasi/fishycode`) holds the designs and choices:

- **plans**: 072 (the package), 076 (a foundation for pages built on
  it), 077 (MapLibre 6);
- **decisions**: 327 (the rename), 328 (MapLibre 6.19), 329 (the
  Icelandic example data for ramb and ogis);
- **TODO** item 198;
- **from ramb’s map viewer**: decisions 220, 228 and 277-281, and plans
  046, 063 and 064.

The studies are under `$FISHYDATA/archive/` (`2026-11-11-rebelrebel-*`
and others).

## State (2026-12-06)

- **2026.12.06 and .1**, the first two commits on the branch
  `effort-cells-and-offline` (merged since, below). 2026.12.06: a map
  draws with no network (a base map whose style cannot be fetched is
  drawn without it, said in the status line), and the four plain base
  maps are tiles alone, the layers’ texts and their faces in the
  browser’s own font (the maintainer: “Yes, browser font”).
  2026.12.06.1:
  [`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md)
  and
  [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)
  offer 0.05, 0.01, 0.005 and 0.001 degrees and open on 0.01, no size
  following the zoom unless asked (`pixel = TRUE`); `sizes` is the
  user’s, rectangles too. `devtools::test()` under UTF-8: 1,971 pass, 2
  skip (they need the installed ogis); every example runs; the nine
  articles render; `devtools::check()`: no error, no warning, 2 notes
  (`angle` in
  [`og_names()`](https://einarhjorleifsson.github.io/ogis/reference/og_names.md),
  example lines over 100 characters), both there before.
- **2026.12.06.2**, a third commit there: what a cell’s value is per
  (`og_cells(per = , ratio = )`, the page’s *Per*: km², square nautical
  mile, or the cell’s sum; a swept area as a ratio), the legend naming
  it (the maintainer: “the denominator is important”).
- **2026.12.06.3**, a fourth commit there, articles only: *Values by
  cell* has the sections *Cell sizes* and *The unit of a value* (with
  the swept area ratio worked on the survey’s tows), and *Vessel tracks*
  points to them. Both articles render; no code changed, so the suite
  was not rerun.
- **Merged, installed and pushed on 2026-12-06** at the maintainer’s
  word (“Merge and install”; then “update the state note, rebuild the
  site and push”): `main` fast-forwarded to the four commits, ogis
  2026.12.06.3 installed in R’s library, the site built locally before
  the push, which rebuilds the public one.
- **Thought of, not built**: H3 has no article yet (the maintainer,
  2026-12-06: later). “H3, following the zoom” is still offered where a
  table has an H3 column.

## State (2026-12-04)

- **2026.12.04 to .2**, merged into `main` and pushed on 2026-12-04 at
  the maintainer’s word (“merge into main and push”): the documentation
  made practical (Get started short, articles by topic, *The side
  panel*, examples in the help pages, no “On this page” list); a map
  started from data keeps
  [`og_map()`](https://einarhjorleifsson.github.io/ogis/reference/og_map.md)’s
  `texts`, `languages`, `about` and `palettes`; a map opens on the dark
  grey base map (`og_basemaps(first = "dark")`), with the defaults a
  ground decides following the map’s first base map (`.og_map_dark()`),
  and the plain base maps taking a Carto style’s fonts.
  `devtools::test()`: 1,940 pass, 2 skip (they need the installed ogis);
  every example runs; the site builds. `devtools::check()` not run. Not
  installed in R’s library: the installed ogis is still 2026.12.02.9.

## State (2026-12-01)

- **Local, not pushed** (commits on `main` after 424c1b3; 2026.12.01.2,
  the effort in `moss` on a dark map; 2026.12.02, a switch for the time
  panel’s joining line and its labels larger; 2026.12.02.1, `span_open`,
  the panel taller under many lanes, `by_label` and the comparison marks
  told apart; 2026.12.02.2, a numeric legend’s steps round (the default
  limits widened) and `units`; 2026.12.02.3, *Selection* on top of the
  side panel and the joining line among the layers, pushed 2026-12-02 at
  6bfd850; 2026.12.02.4, an sf line or area passed at full precision,
  pushed at e489d2b; 2026.12.02.5, `og_tracks(ping_size = )`, 6 px at
  the least; 2026.12.02.6, a *Size* slider under *Pings*; 2026.12.02.7,
  times with a time zone taken as plain UTC; 2026.12.02.8,
  `og_basemaps(first = )`, pushed at d8c8362; 2026.12.02.9,
  `og_tracks(data = )` (`pings` gone), local, the whole suite passing):
  2026.12.01,
  [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)
  given a map shows the chosen vessel’s pings alone (a layer with rows
  of its own takes the time panel’s group on a map with no data);
  2026.12.01.1, new defaults at the maintainer’s word (“move the new
  defaults into ogis”): four key-free base maps (`dark`, `light`,
  `satellite`, `osm`),
  [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)
  opening on `dark` with the speed from pale yellow to purple, a band
  under fishing, hauling and setting stretches, a class’s colours by its
  value, pings 3 to 16 pixels, the joining line thin and the time panel
  dark on a dark base map. `devtools::test()`: 1,851 pass but one test’s
  two expectations of the old lane colours, since updated (its file and
  test-tracks.R pass, 859). `devtools::check()` and the tracks article’s
  build not run. Installed 2026.12.01.1 from the local tree
  (`devtools::install()`). The colours are Claude’s choices, tried on
  the page; the maintainer has not judged them.

## State (2026-11-26)

- **`main`** is at 2026.11.26.3 on GitHub, pushed on 2026-11-26 at the
  maintainer’s word (“Yes, scrub and push”). Before the push, the twelve
  local commits after 93170cd (2026.11.21.2) had their messages and
  notes reworded to take out work outside ogis; no code changed, and the
  commits as they were are on the local branch
  `backup/pre-scrub-2026-11-26`. 2026.11.26.3 words
  [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)’
  help, a test’s name, the tracks article and NEWS alike. The versions
  in the push: 2026.11.22 (c5eb655), `og.window()` and
  `og.on("window")`; 2026.11.22.1 (6c15a84), `og_time(dots = )`;
  2026.11.22.2 (9439689), `og_time(follow = )`, the window by default
  (the maintainer’s choice); 2026.11.22.3 (f26df14), *On top* on every
  point layer coloured by a number; 2026.11.22.4 (28900dd),
  [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)’
  pings by speed in Inferno, `palette = list(<column> = )`; 2026.11.22.5
  (5af9bac), the own-page article’s window stepped a day at a time;
  2026.11.26 (dd74c85), H3’s hexagons in
  [`og_cells()`](https://einarhjorleifsson.github.io/ogis/reference/og_cells.md);
  2026.11.26.1 (2b26095), a grid cell with no value grey (the user: “fix
  the no-soak colour in ogis”); 2026.11.26.2 (35b08ac),
  `og_cells(pixel = FALSE)` and a bundle carrying every size offered.
  `devtools::test()` passed as each landed (1,739 on 2026.11.22.5; two
  tests skip that need the installed ogis), and `devtools::check()` on
  2026.11.22.5 gave 0 errors, 0 warnings and two notes (a worktree’s
  `.git` file, and
  [`og_names()`](https://einarhjorleifsson.github.io/ogis/reference/og_names.md)’
  `angle`, there since 2026.11.19.1). CI runs on the push.
- **Installed**: 2026.11.26.2, from `main`’s local tree
  (`devtools::install()`, `RemoteSha` empty), for an effort page; before
  it 2026.11.22.5, from the branch’s local tree (the LFS example data
  whole, dansk.parquet 6,583,218 bytes), at the maintainer’s word, for a
  trip check page. The tests that run only against an installed ogis
  pass against it (test-knit.R’s Quarto test, test-script.R’s
  `og_serve(wait = TRUE)`).
- **Open**: a vessel id with a comma is still refused by the effort’s
  cells, since the server splits a filter’s values at commas (fishycode
  TODO 203); a tile address for dem and contour layers, the S3 route for
  the Icelandic depth model (TODO 204).
- **Next**:
  [`og_tracks()`](https://einarhjorleifsson.github.io/ogis/reference/og_tracks.md)
  as a quick visual check of each step of a track’s processing, with
  ramb doing the processing.
