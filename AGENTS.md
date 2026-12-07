# ogis — agent notes

*Seeded 2026-11-18 by Claude (AI), from ogis's code, NEWS and git log, its Claude memories and fishycode's records;
not yet read by the maintainer. What is true now: keep it short and current, and change it in the same commit as the
fact it records.*

## What ogis is

Interactive maps for marine data, drawn in the browser by MapLibre GL JS. The data stay in DuckDB and reach the page
as vector tiles, so a map of millions of rows stays fast. A map is served from R on the local machine (`og_serve()`)
or written as a folder that opens from its `index.html` with no R (`og_bundle()`). It is a general package, in the
company of leaflet, mapview and tmap: generic, not Icelandic, not for fishing alone.

There are three doors to a map (fishycode plan 072):

- the layer functions in the pipe, named after ggplot2's geoms (`og_map() |> og_point() |> og_path()`);
- a layer in MapLibre's own terms (`og_layer()`, `og_add_layer()`);
- one-line maps of a known kind (`og_tracks()`, `og_cells()`, `og_names()`, `og_relief()`, `og_contour()`).

`og_view()` is still to come. ogis began as ramb's map viewer (`rb_map*()`). It moved out as rebelrebel (`rr_`) on
2026-11-10 and was renamed ogis (`og_`) on 2026-11-18 (fishycode decision 327). Older NEWS entries and fishycode's
plans keep the names of their day.

## Where things are

| Path | Holds |
|---|---|
| `R/map.R` | `og_map()`, `og_section()`, `og_layer()`, the page's config. `.og_map_engine` (now 7) must equal `ENGINE` in the page; change both together whenever the page and the server stop fitting each other. |
| `R/serve.R` | `og_serve()`, `og_stop()`, the server (`.og_map_app()`): `/config.json`, `/meta`, `/time`, `/fit`, `/row`, `/search`, `/data`, `/tiles`, `/notes`, `/verdicts`, and a map's own routes under `/x/`. `.og_map_query()` reads every query the way a form writes it (`+` is a space). |
| `R/layers.R` | The layer functions: `og_point()`, `og_path()`, `og_line()`, `og_segment()`, `og_polygon()`, `og_text()`. |
| `R/time.R`, `R/tracks.R` | `og_time()`, the time panel under the map; `og_tracks()`, vessel tracks in one line. |
| `R/cells.R`, `R/names.R`, `R/relief.R` | `og_cells()`, `og_names()`, `og_relief()`, `og_contour()`. |
| `R/tiles.R`, `R/pmtiles.R`, `R/bundle.R` | Tile makers (`og_tiles_table()`, `og_tiles_dem()`, `og_tiles_mbtiles()`), the PMTiles writer, `og_bundle()`. |
| `R/notes.R`, `R/script.R`, `R/quick.R` | Readers' notes and verdicts; `og_script()`, a page's own script; `og_add_layer()`. |
| `R/colours.R`, `R/palettes.R`, `R/duckdb.R`, `R/example.R` | Colours, palettes and base maps; DuckDB connections; `og_example()`. |
| `inst/engine/index.html` | The page: one file (~2,950 lines) of HTML, CSS and JavaScript, served and bundled alike. |
| `inst/engine/vendor/` | MapLibre GL JS 6.19.0 repackaged as classic scripts, pmtiles.js, maplibre-contour and uPlot, each with its licence (`inst/COPYRIGHTS`). |
| `inst/extdata/` | The example parquet files, stored with Git LFS (`og_example()`). |
| `tests/testthat/` | Tests. Helpers: `helper-browser.R` (headless Chrome through chromote: `open_page()`, `page_eval()`, `wait_until()`, `serve_dir()`), `helper-spatial.R` (`skip_if_no_spatial()`, `mvt_count()`), `helper-pmtiles.R`. |
| `vignettes/articles/` | Quarto articles with live maps, built into the pkgdown site and grouped in `_pkgdown.yml`: `ogis` (Get started), `layers`, `side-panel`, `basemaps`, `share`, `labels`, `sea-floor`, `cells`, `tracks`, `own-page`. `pkgdown/extra.css` hides the "On this page" list. |
| `tools/` | Run by hand at each MapLibre update: `vendor-maplibre.R <version>`, then `firefox-check.R`. |
| `data-raw/` | How the example files were changed. |
| `.github/workflows/` | R CMD check on macOS, Windows and Ubuntu; the pkgdown site, rebuilt on every push to `main`. |

## How a change lands

1. **Work in a worktree on a branch** (`git worktree add`) when another session may be using `~/R/Pakkar/ogis`: one
   may hold uncommitted work there, or serve maps from it. Never switch that checkout's branch.
2. **A test that fails before the change and passes after it.** A change to the page also gets a headless-Chrome
   test: served (`og_serve(wait = FALSE)` and `open_page()`), or bundled (`og_bundle()` and `serve_dir()`).
3. **Bump the version** in `DESCRIPTION` with each change: `YYYY.MM.DD` for the day's first, then `.1`, `.2`.
4. **Add a NEWS.md entry** under a heading `# ogis <version>` at the top: bullets with a bold lead, what changed and
   why, the maintainer's words where the choice was theirs, and measured numbers.
5. **Run R under `LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8`.** R in Claude's shell does not start in UTF-8. There,
   `devtools::document()` writes `<U+00F6>` into other Rd files (revert those), and eight notes and verdicts tests
   skip.
6. **Check**: `devtools::test()`. It sets `NOT_CRAN`; without it the Chrome tests skip. Two tests run only against the installed ogis: a Quarto document's maps, and
   `og_serve(wait = TRUE)` from Rscript. Then `devtools::check()`, and `pkgdown::build_article()` for an article.
   The change is done when CI passes on all three systems.
7. **Commit message**: what changed, with the version in brackets, e.g. `og_cells() and og_names(): ... (2026.11.18.15)`.
   Commit as work lands; push only when asked, since each push to `main` rebuilds the public site.
8. **Install** from a clone with LFS: `remotes::install_git("https://github.com/einarhjorleifsson/ogis",
   git = "external", force = TRUE)`. `install_github()` installs the LFS pointers instead of the data, and over such an
   install, from the same commit, remotes skips without `force = TRUE`. `packageDescription("ogis")`
   says what is installed; `RemoteSha` is empty after an install from the local tree.

## Rules

- **The repository and the site are public.** Never put Icelandic internal data into the package, its tests,
  articles or site: the depth model, the effort cells, the place names, vessel data, or anything made from them. Each
  of these reaches ogis as one file, named by `OGIS_DEPTH`, `OGIS_CELLS` or `OGIS_NAMES` in `.Renviron`. Articles
  use public data: `og_example()` (ramb's `dansk`, the 2019 March survey), EMODnet, GEBCO.
- **Platform independent** (the maintainer, 2026-11-17): Linux, macOS and Windows alike. Use `file.path()` and
  `tempfile()`, never `/tmp` or a shell call. Write files as UTF-8 explicitly. Tests that need Chrome skip where
  there is none.
- **Articles are the feedback loop** (2026-11-17): each feature lands with an article that builds a real map with it.
  Code that is long or awkward in an article, or needs `:::`, means the functions are wrong.
- **ogis does not depend on ramb.** ramb is installed only for the site's tracks article
  (`Config/Needs/website`).
- **ogis views; it does not edit** (2026-11-17, fishycode plan 076). A page that edits builds on ogis's documented
  surface: `og_script()`, `og_serve(routes = )`, and in the page `og.on()`, `og.state()`, `og.fetch()`,
  `og.window()`. It uses no
  `:::` and no copied page. A fault such a page finds is fixed in ogis, with a test.
- **Keep it simple** (2026-11-11): options studied and set aside are not built unasked. These include MLT,
  GeoArrow with deck.gl, DuckDB-WASM, FlatGeobuf, and a `.duckdb` file as the store (parquet stays the store).
- **MapLibre is pinned.** It changes only at a chosen version, through `tools/vendor-maplibre.R`, checked in Chrome
  (the suite), Firefox (`tools/firefox-check.R`) and Safari (fishycode plan 077, decision 328).

## Records

ogis keeps no plans or decisions of its own. NEWS.md says what changed, and fishycode (`~/stasi/fishycode`) holds the
designs and choices:

- **plans**: 072 (the package), 076 (a foundation for pages built on it), 077 (MapLibre 6);
- **decisions**: 327 (the rename), 328 (MapLibre 6.19), 329 (the Icelandic example data for ramb and ogis);
- **TODO** item 198;
- **from ramb's map viewer**: decisions 220, 228 and 277-281, and plans 046, 063 and 064.

The studies are under `$FISHYDATA/archive/` (`2026-11-11-rebelrebel-*` and others).

## State (2026-12-06)

- **2026.12.06 and .1**, the first two commits on the branch `effort-cells-and-offline` (merged since, below). 2026.12.06: a map draws with no network (a base map whose
  style cannot be fetched is drawn without it, said in the status line), and the four plain base maps are tiles
  alone, the layers' texts and their faces in the browser's own font (the maintainer: "Yes, browser font").
  2026.12.06.1: `og_cells()` and `og_tracks()` offer 0.05, 0.01, 0.005 and 0.001 degrees and open on 0.01, no size
  following the zoom unless asked (`pixel = TRUE`); `sizes` is the user's, rectangles too.
  `devtools::test()` under UTF-8: 1,971 pass, 2 skip (they need the installed ogis); every example runs; the nine
  articles render; `devtools::check()`: no error, no warning, 2 notes (`angle` in `og_names()`, example lines over
  100 characters), both there before.
- **2026.12.06.2**, a third commit there: what a cell's value is per (`og_cells(per = , ratio = )`, the page's
  *Per*: km², square nautical mile, or the cell's sum; a swept area as a ratio), the legend naming it (the
  maintainer: "the denominator is important").
- **2026.12.06.3**, a fourth commit there, articles only: *Values by cell* has the sections *Cell sizes* and *The
  unit of a value* (with the swept area ratio worked on the survey's tows), and *Vessel tracks* points to them.
  Both articles render; no code changed, so the suite was not rerun.
- **Merged, installed and pushed on 2026-12-06** at the maintainer's word ("Merge and install"; then "update the
  state note, rebuild the site and push"): `main` fast-forwarded to the four commits, ogis 2026.12.06.3 installed
  in R's library, the site built locally before the push, which rebuilds the public one.
- **2026.12.07**, one commit on the branch `cells-following-the-zoom`, not merged into `main`, not installed (the
  maintainer, 2026-12-07: "one commit - do not merge with main"; "do not fold into main branch in the end"). `main`
  and the public site are without it. It holds what was 2026.12.06.4 to .6 and a
  trim of them:
  - A size following the zoom back as one choice of *Cells* (the maintainer: dropping it "was a wrong call"; "test
    this really well ... i never felt is worked in the earlier version"). What was wrong, measured in a browser on
    a large table of effort, and done: the colours were fitted once (now again whenever the size drawn changes,
    unless set by hand); the reader could not tell which size was drawn (the legend says it, for every choice); a
    cell was a pixel (now at most four, on round sizes, 1-2-5 times the cells' own: `.og_zoom_px`); H3 took its
    resolution at each tile's latitude, two in one view (now one latitude, the cells' middle, and as fine as the
    squares); a browser kept tiles a day by address (the address now carries ogis's version and the layer's
    settings). `og_cells(zoom = , cell = "zoom")`; `pixel` gone.
  - A size's height in nautical miles after its degrees, in the page's *Cells* and the legend ("0.01° (0.6
    nmi)"), at the maintainer's word.
  - `og_cells(aspect = )`, a plain argument, 1 by default (squares): with 2, every cell twice as wide in degrees
    as high and a size its height. Measured in a browser: a cell's height over its width on the screen 1.2 at 65
    degrees north with 2 (2.4 as a square), 0.9 at 56 (1.8).
  - **Tried and taken out** (the maintainer, 2026-12-07: "starting to make ogis a bit too smart"; "users can
    always generate their own metric"): the aspect chosen from the cells' latitude (the power of two nearest 1 /
    cos of the median latitude; it made one `sizes` draw different cells in different seas and drew the table's
    own cells two side by side), with its rule for old addresses.
  - **The trim** (the maintainer, 2026-12-07: "take a little broader view of what is of use and what is just
    bling"). Each cell feature is written twice, in SQL for a served map and in JavaScript for a bundle, and
    tested twice; the features were ranked by that upkeep against their use outside ogis's own tests and
    articles. Taken out, seven arguments of `og_cells()` (26 left): `per` and the page's *Per* (per nmi² was the
    same picture, the cell's sum changes with the cell's size; a value is always per km²); `ratio` (a measure of
    one's own is a column made before the map); the vessel count, `vessels` and `min_vessels`, with the page's
    *Vessels, at least* (it hid cells without protecting them, a bundle holding every row); `follow` and `gear`,
    the cells following the time panel's vessel, with the page's *Show*; `ices` (the rectangle is a size like any
    other, `c(1, 0.5)`, still named so in the page).
  - **H3 is kept** (the maintainer, 2026-12-07: "keep h3 in ogis then"). It was first on the list to drop, on a
    search of the callers of `og_cells()` that found no table with an H3 index. The search missed the code that
    makes such tables for `og_cells()` without calling it. Before a feature is called unused, search for what
    produces its input too, not only for calls.
  - `aspect` and the nautical miles in the labels, weighed with these, stay (the maintainer, 2026-12-07: "keep
    aspect and the nautical miles").
  - Thought of, not built: a grid in minutes of arc (`unit = 1/600` is drawn today, its sizes named in degrees).
  - `devtools::test()` under UTF-8: 2,225 pass, 2 skip; the examples run; the ten articles render;
    `devtools::check()`: no error, no warning, the 2 notes of before. (A run of the cell and track tests alone had one
    page not load within a minute; that test passed three times on its own and in the full run.)
- **When measuring a served map in a browser, give each run its own port**: Chrome keeps tiles a day by address,
  and `Network.setCacheDisabled` did not stop it.
- **Thought of, not built**: `og_tracks()` sums its effort in squares, so it has no hexagons. A bundle has no
  hexagons either.

## State (2026-12-04)

- **2026.12.04 to .2**, merged into `main` and pushed on 2026-12-04 at the maintainer's word ("merge into main and
  push"): the documentation made practical (Get started short, articles by topic, *The side panel*, examples in the
  help pages, no "On this page" list); a map started from data keeps `og_map()`'s `texts`, `languages`, `about` and
  `palettes`; a map opens on the dark grey base map (`og_basemaps(first = "dark")`), with the defaults a ground
  decides following the map's first base map (`.og_map_dark()`), and the plain base maps taking a Carto style's
  fonts. `devtools::test()`: 1,940 pass, 2 skip (they need the installed ogis); every example runs; the site builds.
  `devtools::check()` not run. Not installed in R's library: the installed ogis is still 2026.12.02.9.

## State (2026-12-01)

- **Local, not pushed** (commits on `main` after 424c1b3; 2026.12.01.2, the effort in `moss` on a dark map; 2026.12.02, a switch for the time panel's joining line and its labels larger; 2026.12.02.1, `span_open`, the panel taller under many lanes, `by_label` and the comparison marks told apart; 2026.12.02.2, a numeric legend's steps round (the default limits widened) and `units`; 2026.12.02.3, *Selection* on top of the side panel and the joining line among the layers, pushed 2026-12-02 at 6bfd850; 2026.12.02.4, an sf line or area passed at full precision, pushed at e489d2b; 2026.12.02.5, `og_tracks(ping_size = )`, 6 px at the least; 2026.12.02.6, a *Size* slider under *Pings*; 2026.12.02.7, times with a time zone taken as plain UTC; 2026.12.02.8, `og_basemaps(first = )`, pushed at d8c8362; 2026.12.02.9, `og_tracks(data = )` (`pings` gone), local, the whole suite passing): 2026.12.01, `og_tracks()` given a map shows the
  chosen vessel's pings alone (a layer with rows of its own takes the time panel's group on a map with no data);
  2026.12.01.1, new defaults at the maintainer's word ("move the new defaults into ogis"): four key-free base maps
  (`dark`, `light`, `satellite`, `osm`), `og_tracks()` opening on `dark` with the speed from pale yellow to purple,
  a band under fishing, hauling and setting stretches, a class's colours by its value, pings 3 to 16 pixels, the
  joining line thin and the time panel dark on a dark base map. `devtools::test()`: 1,851 pass but one test's two
  expectations of the old lane colours, since updated (its file and test-tracks.R pass, 859). `devtools::check()`
  and the tracks article's build not run. Installed 2026.12.01.1 from the local tree (`devtools::install()`).
  The colours are Claude's choices, tried on the page; the maintainer has not judged them.

## State (2026-11-26)

- **`main`** is at 2026.11.26.3 on GitHub, pushed on 2026-11-26 at the maintainer's word ("Yes, scrub and push"). Before
  the push, the twelve local commits after 93170cd (2026.11.21.2) had their messages and notes reworded to take out
  work outside ogis; no code changed, and the commits as they were are on the local branch
  `backup/pre-scrub-2026-11-26`. 2026.11.26.3 words `og_tracks()`' help, a test's name, the tracks article and NEWS
  alike. The versions in the push: 2026.11.22 (c5eb655), `og.window()` and `og.on("window")`; 2026.11.22.1 (6c15a84),
  `og_time(dots = )`; 2026.11.22.2 (9439689), `og_time(follow = )`, the window by default (the maintainer's choice);
  2026.11.22.3 (f26df14), *On top* on every point layer coloured by a number; 2026.11.22.4 (28900dd), `og_tracks()`'
  pings by speed in Inferno, `palette = list(<column> = )`; 2026.11.22.5 (5af9bac), the own-page article's window
  stepped a day at a time; 2026.11.26 (dd74c85), H3's hexagons in `og_cells()`; 2026.11.26.1 (2b26095), a grid cell
  with no value grey (the user: "fix the no-soak colour in ogis"); 2026.11.26.2 (35b08ac), `og_cells(pixel = FALSE)`
  and a bundle carrying every size offered. `devtools::test()` passed as each landed (1,739 on 2026.11.22.5;
  two tests skip that need the installed ogis), and `devtools::check()` on 2026.11.22.5 gave 0 errors, 0 warnings and
  two notes (a worktree's `.git` file, and `og_names()`' `angle`, there since 2026.11.19.1). CI runs on the push.
- **Installed**: 2026.11.26.2, from `main`'s local tree (`devtools::install()`, `RemoteSha` empty), for an
  effort page; before it 2026.11.22.5, from the branch's local tree (the LFS example
  data whole, dansk.parquet 6,583,218 bytes), at the maintainer's word, for a trip check page. The tests that run only
  against an installed ogis pass against it (test-knit.R's Quarto test, test-script.R's `og_serve(wait = TRUE)`).
- **Open**: a vessel id with a comma is still refused by the effort's cells, since the server splits a filter's
  values at commas (fishycode TODO 203); a tile address for dem and contour layers, the S3 route for the Icelandic
  depth model (TODO 204).
- **Next**: `og_tracks()` as a quick visual check of each step of a track's processing, with ramb doing the
  processing.
