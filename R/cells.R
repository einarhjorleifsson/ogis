# cells.R — values summed by cell as one layer function: og_cells() colours a table of cells (each row a cell's corner,
# the values of the columns a reader chooses by, and the values summed) by a value per square kilometre. DuckDB sums
# the cells to about a screen pixel at each zoom as the page asks for a tile, the reader's choices applied; the
# colours, the histogram and the fit are the grid layer's. Given once, or named once on each computer by OGIS_CELLS.
# fishycode's effort map (decision 220) on ogis's grid layer.

#' Values by cell: fishing effort and the like, chosen by gear, year or any column
#'
#' `og_cells()` colours a table of cells by a value per square kilometre, such as hours of fishing, summed by cell, gear
#' and year. The page has a control for each column the cells are chosen by (all of a gear, one, or several from the
#' address; a span of years), and the colours' own: the palette, the stretch, the floor and the cap on a histogram of
#' the cells in view, fitted to the view. As the page asks for a tile, DuckDB sums the cells under it to the size
#' chosen, the reader's choices applied; a cell's value is its sum over its area. A click on a cell shows its
#' values.
#'
#' The area is always a square kilometre, and the page names a value so ("Hours per km²"). Another measure is a
#' column you make before the map: the area a trawl swept, in square kilometres, is drawn per square kilometre of
#' its cell, which is the swept area ratio.
#'
#' The page's *Cells* sets their size, live. Four sizes are each one size at every zoom: squares of 0.05 degrees (a
#' c-square, the ICES VMS datacall's), 0.01, which the page opens on, 0.005 and 0.001 (those the cells' own size
#' allows), so the reader sees what a grid's resolution does to the picture. Other sizes are given by `sizes`, a
#' cell by both its sides too: `c(1, 0.5)` is the ICES statistical rectangle. Far out, a size narrower than half a
#' screen pixel is drawn at a whole number of it that is not.
#'
#' A square in degrees is not square on the ground: a degree of longitude shrinks towards the poles, so the cell is
#' 1.3 times as high as wide at 38 degrees north, 1.8 times at 56 and 2.4 times at 65. `aspect` makes every cell
#' that many times as wide in degrees as it is high: with `aspect = 2`, which suits 45 to 69 degrees north, a size
#' is the cell's height and its width twice that (0.02 by 0.01 degrees, about 0.6 by 0.6 nautical miles at 60
#' degrees north). The height is the side named because a degree of latitude is the same distance everywhere: a
#' minute of it is a nautical mile, so 0.05 degrees are 3 nautical miles (5.6 km) and 0.01 degrees 0.6 (1.1 km).
#'
#' The last choice, *following the zoom*, is a size that changes with the zoom: of round sizes (1, 2 and 5 times the
#' cells' own, and ten times those: 0.001, 0.002, 0.005, 0.01, 0.02, 0.05 degrees and so on, each `aspect` times as
#' wide) the largest that is no more than four screen pixels wide at the zoom, never finer than the cells' own. It is
#' for looking around: a picture as fine as the screen can show, at every zoom. A value quoted from it is quoted with
#' its size.
#'
#' Whatever the choice, the legend says under its bar which size is drawn now and its height in nautical miles
#' ("Hours per km² · cells 0.02° (1.2 nmi)", or "cells 0.04° × 0.02° (1.2 nmi)", width by height, for a cell that is
#' not a square). The page's choices name a size the same way. And as
#' a cell's value per area changes with the cell's size (a small cell on a tow line holds a high value, a large
#' cell around it the same hours over more sea), the colours are fitted to the view again each time the size drawn
#' changes, unless the reader has set the floor and cap by hand.
#'
#' Where the cells also carry their H3 cell (`h3`), the same control offers H3's hexagons: at a resolution following
#' the zoom (the finest whose hexagons are four screen pixels across or more, one resolution for the whole
#' map at each zoom), or at one resolution at every zoom, from the cells' own to coarser; a square and a hexagon are
#' two grids over the same values.
#'
#' The arguments are the starting look and choices; the page's controls change them, and a value in the page's address
#' wins over both.
#'
#' @section The cells: `cells` is a table with a row for each cell and combination of the columns chosen by, one of:
#'   * nothing (`NULL`): the file named by the environment variable `OGIS_CELLS`, a line in `.Renviron`
#'     (`OGIS_CELLS=D:/data/effort.parquet`), so a script shared between colleagues carries no path;
#'   * the path of a Parquet file (or several, a glob), read where it is: a file sorted by the cell's corner reads
#'     fastest;
#'   * a data frame, or a lazy table on DuckDB.
#'
#'   Its columns:
#'   * `ix` and `iy` (or `x` and `y`): the cell's south-west corner, in whole steps of `unit` degrees of longitude and
#'     latitude (thousandths of a degree by default). The cells' own size is read from the corners: a table of
#'     0.005-degree cells is drawn no finer than that;
#'   * `h3` (optional, or the column named by `h3`): the cell's H3 index, as text or a whole number, all of one
#'     resolution, the finest drawn. A table may have both a square and an H3 cell on each row (a row for each pair
#'     that meets), or either alone. H3 needs DuckDB's community extension
#'     h3, installed on first use;
#'   * `values`: the columns summed, each coloured per square kilometre; by default every column of fractions;
#'   * `count`: a column of whole numbers summed and shown on a click, not coloured (`n`, the records, by default);
#'   * `by`: the columns the reader chooses by, the others by default: each a list of its values ("all" first, then
#'     the values by their share of the first value, the largest first), or for a column of years (`range`) a span of
#'     two.
#'
#'   Labels come from the file's data dictionary (data-dict.tidyverse.org's, in the Parquet file's metadata) where it
#'   has one: a column's `label` names its control or its value, and its `values` name a code (a gear's id as its
#'   name); else from `codes`, else the column's own name.
#'
#' @param map A map the pipe makes ([og_map()], with data or none, and any layer functions). Given the cells instead
#'   (or nothing), a map is started for them.
#' @param cells The cells (see *The cells*).
#' @param values,count,by The columns summed and coloured, the count summed, and those chosen by (see *The cells*).
#' @param one_of Columns of `by` whose values are ways of counting the same thing, not parts of it (two definitions of
#'   fishing, say): one value shown at a time, the first by default, with no "all".
#' @param range Columns of `by` chosen as a span of two values, from and to: `"year"` by default, where there is one.
#' @param unit The degrees of one step of `ix` and `iy`.
#' @param h3 The column of the cells' H3 index: by default `"h3"` where the cells have one; `FALSE`, none.
#' @param sizes The cell sizes in degrees the page offers, in the order given: those that are a whole number of
#'   the cells' own (where none is, the cells' own size). A number is a square's side (a cell's height, its width
#'   `aspect` times that, where `aspect` is given). A list also holds cells given by both sides, width and height,
#'   drawn as given whatever `aspect` is: `list(c(0.02, 0.01), 0.01)`, or `c(1, 0.5)`, the ICES statistical
#'   rectangle. A bundle carries every size offered.
#' @param aspect How many times as wide as high a cell is, in degrees: a whole number, 1 by default, a square in
#'   degrees. 2 makes a cell about square on the ground from 45 to 69 degrees north, 4 from 69 to 80. It is the width
#'   of a size given as one number, and of the cells following the zoom. With 2 or more a cell drawn is two or more
#'   of the cells' own, side by side.
#' @param zoom Whether the page also offers a size following the zoom, after the sizes: round sizes, each cell at
#'   most four screen pixels wide (see the details). `TRUE` by default; `FALSE`, the sizes alone (and H3's).
#' @param cell The cells' size when the page opens: `NULL`, 0.01 degrees of the default sizes, the first of `sizes`
#'   given (H3 following the zoom where the cells have no squares); one of `sizes`, as given there (`0.01`, or both
#'   sides, `c(0.02, 0.01)`); `"zoom"`, the size following the zoom (H3's where the cells have no squares); `"h3"`,
#'   H3 following the zoom; or `"h3_<resolution>"`, such as `"h3_9"`.
#' @param filter The choices when the page opens, by column: `list(gid = 6, year = c(2015, 2020))`, a value or several
#'   of a list (several, comma-separated in the address), the first and last of a span. Those not given: all, the
#'   whole span, or the first of `one_of`.
#' @param metric The value coloured when the page opens, one of `values`.
#' @param palette The colours, one of the map's palettes for a grid ([og_palettes()]): by default `"moss"` on a map that opens
#'   on a dark base map (dim where little, pale where much), else `"magma"`, which ends dark.
#' @param opacity The cells' opacity, 0-100.
#' @param limits The values per square kilometre the palette's ends stand at, `c(floor, cap)`; by default fitted to the
#'   view (the 2nd and 98th percentiles of the cells in view), until the reader sets them.
#' @param stretch How the values are spread over the palette: `"even"` on a log scale, or `"equal"`, each colour an
#'   equal share of the cells in view.
#' @param labels The columns' names as the page shows them, where the file's dictionary has none: a named character
#'   vector, column to label (`c(gid = "Gear", h = "Hours")`); a value's is followed by "per km²".
#' @param codes The names of codes in the columns chosen by, where the file's dictionary has none: a named list by
#'   column, each a named vector, code to name (`list(gid = c("6" = "Bottom trawl (OTB)"))`).
#' @param name,info The layer's name in the sidebar and the text behind its ⓘ.
#' @param id The layer's id, its key in the page's address, and the start of its controls' keys (`<id>_<column>`).
#' @param section The sidebar's box the layer sits in, by its title.
#' @param visible Whether the cells are on when the page opens.
#' @return The map, with the layer. A map has one such layer at most. [og_bundle()] carries it with no further word,
#'   summed by the browser from the cells at the sizes offered; a size following the zoom is there never finer than
#'   0.01 degrees or the finest size offered. H3's hexagons are drawn on a served map only, so a bundle offers the
#'   squares alone, and leaves out cells that have no squares.
#' @seealso [og_layer()]'s `"grid"`, which it makes; [og_relief()] and [og_names()], for a sea floor and its names
#'   under it.
#' @export
#' @examples
#' # hours by 0.01-degree cell, gear and year
#' set.seed(1)
#' cells <- expand.grid(ix = seq(-24000, -22000, by = 10), iy = seq(65000, 66000, by = 10),
#'                      gear = c("trawl", "longline"), year = 2020:2022)
#' cells$hours <- rexp(nrow(cells)) * ifelse(cells$gear == "trawl", 3, 1)
#' og_cells(cells, labels = c(gear = "Gear", year = "Years", hours = "Hours"), name = "Fishing effort")
#'
#' # trawls in 2021 alone, coloured from 0.5 to 50 hours a km², in blues
#' og_cells(cells, filter = list(gear = "trawl", year = c(2021, 2021)), limits = c(0.5, 50),
#'          palette = "blues")
#'
#' # your own measure, made before the map: the area swept (made up here: 0.3 square km an hour),
#' # which per square km of its cell is the swept area ratio
#' cells$swept <- cells$hours * 0.3
#' og_cells(cells, labels = c(hours = "Hours", swept = "Swept area (km²)"))
#'
#' # these cells lie at 65 degrees north, where a square in degrees is a tall strip on the ground:
#' # every cell twice as wide in degrees as high, about square there
#' og_cells(cells, aspect = 2)
#'
#' # your own sizes, the first the one the page opens on: a square of 0.02 degrees,
#' # and a cell given by both its sides (width, height)
#' og_cells(cells, sizes = list(0.02, c(0.1, 0.05)))
#'
#' # opened on the size following the zoom: round sizes, a cell at most four pixels wide
#' og_cells(cells, cell = "zoom")
#'
#' # the same hours on H3's hexagons too, beside the squares (each row a square and the hexagon it meets)
#' \dontrun{
#' con <- DBI::dbConnect(duckdb::duckdb())
#' DBI::dbExecute(con, "INSTALL h3 FROM community; LOAD h3")
#' duckdb::duckdb_register(con, "cells", cells)
#' hex <- DBI::dbGetQuery(con, "SELECT ix, iy, h3_latlng_to_cell_string((iy + 5) / 1000, (ix + 5) / 1000, 8) AS h3,
#'                                     gear, year, hours FROM cells")
#' og_cells(hex, cell = "h3_7", name = "Fishing effort")
#' # the hexagons following the zoom
#' og_cells(hex, cell = "h3", name = "Fishing effort")
#' }
#'
#' # cells named once, by OGIS_CELLS in .Renviron, over the sea floor:
#' # og_map() |> og_relief() |> og_cells(name = "Fishing effort", one_of = "preset")
og_cells <- function(
  map = NULL, cells = NULL,
  values = NULL, count = "n", by = NULL, one_of = NULL, range = "year", unit = 0.001, h3 = NULL,
  sizes = c(0.05, 0.01, 0.005, 0.001), zoom = TRUE, aspect = 1, cell = NULL,
  filter = list(), metric = NULL, palette = NULL, opacity = 85, limits = NULL, stretch = c("even", "equal"),
  labels = NULL, codes = NULL, name = "Cells", id = "cells", info = NULL, section = name, visible = TRUE
) {
  stretch <- match.arg(stretch)
  s <- .og_cells_start(map, cells)
  map <- s$map
  .og_seafloor_common(TRUE, visible, "og_cells")
  if (!is.numeric(unit) || length(unit) != 1 || is.na(unit) || unit <= 0) {
    stop("og_cells(): `unit` is the degrees of one step of the cells' corners, above 0.", call. = FALSE)
  }
  if (!is.numeric(opacity) || length(opacity) != 1 || is.na(opacity) || opacity < 0 || opacity > 100) {
    stop("og_cells(): `opacity` is a percentage, 0 to 100.", call. = FALSE)
  }
  if (!is.null(limits) && (!is.numeric(limits) || length(limits) != 2 || anyNA(limits) || limits[1] <= 0 ||
                           limits[1] >= limits[2])) {
    stop("og_cells(): `limits` is c(floor, cap), above 0, the floor below the cap.", call. = FALSE)
  }
  palette <- palette %||% if (.og_map_dark(map)) "moss" else "magma"
  pals <- Filter(function(p) is.null(p$use) || "grid" %in% p$use, .og_or(map$config$palettes, og_palettes()))
  if (!is.character(palette) || length(palette) != 1 || !palette %in% vapply(pals, `[[`, "", "id")) {
    stop(sprintf("og_cells(): `palette` is one of the map's palettes for a grid: %s.",
                 paste(vapply(pals, `[[`, "", "id"), collapse = ", ")), call. = FALSE)
  }

  d <- .og_cells_data(s$cells)
  con <- d$con
  src <- d$src
  ty <- DBI::dbGetQuery(con, sprintf("DESCRIBE SELECT * FROM %s s", src))
  types <- stats::setNames(toupper(ty$column_type), ty$column_name)
  cols <- names(types)
  whole <- grepl("^(TINYINT|SMALLINT|INTEGER|BIGINT|HUGEINT|UTINYINT|USMALLINT|UINTEGER|UBIGINT)$", types)
  fraction <- grepl("^(FLOAT|DOUBLE|REAL|DECIMAL)", types)
  names(whole) <- names(fraction) <- cols
  xy <- if (all(c("ix", "iy") %in% cols)) c("ix", "iy") else if (all(c("x", "y") %in% cols)) c("x", "y")
  hcol <- if (isFALSE(h3)) NULL else if (is.null(h3)) intersect("h3", cols)[1] else h3
  if (identical(hcol, NA_character_)) hcol <- NULL
  if (!is.null(hcol) && !(is.character(hcol) && length(hcol) == 1 && hcol %in% cols &&
                          (whole[[hcol]] || grepl("^VARCHAR", types[[hcol]])))) {
    stop("og_cells(): `h3` names the cells' column of H3 indexes (text or whole numbers), or is FALSE.", call. = FALSE)
  }
  if ((is.null(xy) && is.null(hcol)) || (!is.null(xy) && !all(whole[xy] | fraction[xy]))) {
    stop("og_cells(): the cells need their corners as numbers of steps, `ix` and `iy` (or `x` and `y`), or their H3 ",
         "index (`h3`).", call. = FALSE)
  }
  need <- function(v, what) {
    if (!is.null(v) && (!is.character(v) || !all(v %in% cols))) {
      stop(sprintf("og_cells(): `%s` names columns of the cells: %s.", what,
                   paste(setdiff(v, cols), collapse = ", ")), call. = FALSE)
    }
  }
  need(values, "values")
  need(by, "by")
  need(one_of, "one_of")
  count <- if (!is.null(count) && count %in% cols && whole[[count]]) count
  if (is.null(values)) {
    values <- setdiff(cols[fraction], c(xy, count, by, hcol))
  }
  if (!length(values) || !all(fraction[values] | whole[values])) {
    stop("og_cells(): the cells have no `values` to sum: columns of numbers.", call. = FALSE)
  }
  if (is.null(by)) {
    by <- setdiff(cols, c(xy, values, count, hcol))
  }
  by <- union(by, one_of)
  range <- intersect(intersect(range, by), cols[whole])
  named <- c(by, values, count)
  if (length(bad <- named[!grepl("^[A-Za-z][A-Za-z0-9_]*$", named) | named %in% "px"])) {
    stop(sprintf("og_cells(): a column of the cells' is named with letters, digits and _, and not px (the page's own): rename %s.",
                 paste(bad, collapse = ", ")), call. = FALSE)
  }
  # a size: a square's side, or a rectangle's two (across, up)
  own_sizes <- !missing(sizes)
  sizes <- if (is.list(sizes)) sizes else as.list(sizes)
  if (!length(sizes) || !all(vapply(sizes, function(d) is.numeric(d) && length(d) %in% 1:2 && !anyNA(d) && all(d > 0), NA))) {
    stop("og_cells(): `sizes` are cell sizes in degrees, above 0, each a square's side or a rectangle's two, ",
         "list(c(0.01, 0.005), 0.001).", call. = FALSE)
  }
  if (!(is.numeric(aspect) && length(aspect) == 1 && !is.na(aspect) && aspect >= 1 && aspect <= 20 &&
        aspect == round(aspect))) {
    stop("og_cells(): `aspect` is how many times as wide as high a cell is in degrees, a whole number from 1 (a ",
         "square, the default): 2 suits 45 to 69 degrees north.", call. = FALSE)
  }
  if (!is.null(metric) && !(is.character(metric) && length(metric) == 1 && metric %in% values)) {
    stop("og_cells(): `metric` is one of `values`.", call. = FALSE)
  }
  if (!is.list(filter) || (length(filter) && (is.null(names(filter)) || !all(names(filter) %in% by)))) {
    stop(sprintf("og_cells(): `filter` is a list of choices by the columns chosen by: %s.",
                 paste(by, collapse = ", ")), call. = FALSE)
  }

  if (!is.null(labels) && (!is.character(labels) || is.null(names(labels)))) {
    stop("og_cells(): `labels` is a named character vector, a column's name to its label: c(gid = \"Gear\").",
         call. = FALSE)
  }
  dict <- .og_dict_parquet(con, src)
  label <- function(cn) if (cn %in% names(labels)) labels[[cn]] else .og_or(dict[[cn]]$label, cn)
  code_names <- function(cn) {
    cd <- .og_or(codes[[cn]], dict[[cn]]$codes)
    if (!is.null(cd)) stats::setNames(as.character(cd), names(cd))
  }
  fid <- function(cn) paste0(id, "_", cn)
  q <- function(v) as.character(DBI::dbQuoteIdentifier(con, v))

  # the cells' own size, read from a sample of their corners, and their extent (all but the farthest few)
  finest <- NULL
  if (!is.null(xy)) {
    smp <- DBI::dbGetQuery(con, sprintf("SELECT %s AS x, %s AS y FROM %s s USING SAMPLE 20000 ROWS",
                                        q(xy[1]), q(xy[2]), src))
    if (!nrow(smp)) stop("og_cells(): the cells are none.", call. = FALSE)
    steps <- Filter(function(k) all(smp$x %% k == 0 & smp$y %% k == 0), .og_cell_k)
    if (!length(steps)) {
      stop(sprintf("og_cells(): the cells' corners are whole steps of `unit` (%s degrees): %s and %s.", format(unit),
                   xy[1], xy[2]), call. = FALSE)
    }
    finest <- max(steps)
    ext <- c(stats::quantile(smp$x, 0.005), stats::quantile(smp$y, 0.005),
             stats::quantile(smp$x, 0.995) + finest, stats::quantile(smp$y, 0.995) + finest) * unit
  }
  aspect <- as.integer(aspect)
  # a size given as one number is a cell's height: its width is `aspect` times that. One given as two is as given
  shape <- function(d) {
    if (length(d) == 1) return(if (aspect > 1) c(aspect * d, d) else d)
    if (isTRUE(all.equal(d[1], d[2]))) d[1] else d
  }
  sizes <- lapply(sizes, shape)
  # the H3 cells' own resolution, the finest drawn, and every resolution's mean edge and area
  if (!is.null(hcol)) {
    .og_h3(con)
    hs <- DBI::dbGetQuery(con, sprintf(
      "SELECT h3_get_resolution(%1$s) AS r, h3_cell_to_lng(%1$s) AS x, h3_cell_to_lat(%1$s) AS y FROM %2$s s
       WHERE %1$s IS NOT NULL USING SAMPLE 20000 ROWS", q(hcol), src))
    if (!nrow(hs)) stop("og_cells(): the cells' H3 indexes are none.", call. = FALSE)
    if (length(unique(hs$r)) != 1) {
      stop(sprintf("og_cells(): the cells' H3 indexes (%s) are of one resolution, the finest drawn: here %s.", hcol,
                   paste(sort(unique(hs$r)), collapse = ", ")), call. = FALSE)
    }
    h3_res <- hs$r[1]
    h3_size <- DBI::dbGetQuery(con, "SELECT r, h3_get_hexagon_edge_length_avg(r::INTEGER, 'm') AS edge_m,
                                            h3_get_hexagon_area_avg(r::INTEGER, 'km^2') AS km2 FROM range(16) t(r) ORDER BY r")
    if (is.null(xy)) {
      pad <- h3_size$edge_m[h3_res + 1] / 110574
      ext <- c(stats::quantile(hs$x, 0.005) - pad, stats::quantile(hs$y, 0.005) - pad,
               stats::quantile(hs$x, 0.995) + pad, stats::quantile(hs$y, 0.995) + pad)
    }
  }
  ext <- pmin(pmax(unname(ext), c(-180, -85, -180, -85)), c(180, 85, 180, 85))
  # one latitude for the whole layer, the middle of the cells': a hexagon's size on the screen is taken there, so every
  # tile of a zoom draws one resolution (taken at each tile's own latitude, two rows of one view drew two)
  h3_lat <- mean(ext[c(2, 4)])

  # the controls: a list of each column's values (all first, but for one_of), a span for a range, the value coloured,
  # and the cells' size
  filters <- lapply(by, function(cn) {
    if (cn %in% range) {
      return(list(id = fid(cn), type = "range", label = label(cn), params = paste0(fid(cn), c("_from", "_to"))))
    }
    list(id = fid(cn), label = label(cn), meta = TRUE,
         options = if (cn %in% one_of) list() else list(list(value = "", label = "all")))
  })
  if (length(values) > 1) {
    filters <- c(filters, list(list(id = "metric", type = "metric", label = "Value")))
  }
  # the cells' size: about a pixel at each zoom, or one of the sizes offered (a whole number of the cells' own), fixed
  # at every zoom: `s<degrees>`, or `r<x>x<y>` for a rectangle
  px_id <- fid("px")
  fits <- function(d) {
    k <- d / unit
    all(abs(k - round(k)) < 1e-6 & round(k) >= finest & round(k) %% finest == 0)
  }
  if (!isTRUE(zoom) && !isFALSE(zoom)) stop("og_cells(): `zoom` is TRUE or FALSE.", call. = FALSE)
  zoom <- zoom && !is.null(xy)
  # in the order given: the page lists them so, and opens on the first
  sq <- if (!is.null(xy)) unique(Filter(fits, sizes)) else list()
  # none of the sizes a whole number of the cells' own (cells of 0.02 or 0.05 degrees): the cells' own size
  if (!is.null(xy) && !length(sq)) sq <- list(finest * unit)
  num <- function(d) format(d, scientific = FALSE, drop0trailing = TRUE)
  size_value <- function(d) if (length(d) == 1) paste0("s", num(d)) else paste0("r", num(d[1]), "x", num(d[2]))
  # a size's height in nautical miles, after its degrees: a minute of latitude is a nautical mile
  nmi <- function(d) paste0(format(signif(d[length(d)] * 60, 2), scientific = FALSE, drop0trailing = TRUE), " nmi")
  fixed <- lapply(sq, function(d) {
    list(value = size_value(d),
         label = if (length(d) == 1) {
           paste0(num(d), "\u00b0 (", if (isTRUE(all.equal(d, 0.05))) "c-square, ", nmi(d), ")")
         } else {
           paste0(num(d[1]), "\u00b0 \u00d7 ", num(d[2]), "\u00b0 (", if (isTRUE(all.equal(d, c(1, 0.5)))) "ICES rectangle, ", nmi(d), ")")
         })
  })
  h3_label <- function(r) sprintf("H3 resolution %d (%s km\u00b2)", r,
                                  format(signif(h3_size$km2[r + 1], 2), big.mark = ",", scientific = FALSE))
  # H3's hexagons: a resolution following the zoom, or one at every zoom, from the cells' own down to seven coarser
  hexes <- if (!is.null(hcol)) {
    c(list(list(value = "h", label = "H3, following the zoom",
                tip = "Hexagons a few screen pixels across: a coarser resolution as you zoom out. The legend says which")),
      lapply(seq(h3_res, max(0, h3_res - 7)), function(r) list(value = paste0("h", r), label = h3_label(r))))
  }
  # a size following the zoom, `z`: of round sizes (1, 2 and 5 times the cells' own, and ten times those) the largest
  # no wider than some screen pixels (.og_zoom_px) at the tile's zoom
  ladder <- if (!is.null(finest)) {
    k <- finest * c(1, 2, 5, 10, 20, 50, 100, 200, 500, 1000)
    # none wider than a degree: four pixels are 0.7 degrees at the least zoom drawn
    k[k == finest | k * unit <= 1]
  }
  follows <- if (zoom) {
    list(list(value = "z", label = "following the zoom",
              tip = "Cells a few screen pixels wide: a larger round size as you zoom out. The legend says which"))
  }
  # the size the page opens on where `cell` gives none: the first size offered, else H3's; of the default sizes,
  # 0.01 degrees where the cells allow it
  px_default <- if (length(fixed)) fixed[[1]]$value else "h"
  if (!own_sizes && size_value(shape(0.01)) %in% vapply(fixed, `[[`, "", "value")) px_default <- size_value(shape(0.01))
  filters <- c(filters, list(list(
    id = px_id, label = "Cells", default = px_default,
    options = c(fixed, follows, hexes)
  )))
  # a value is drawn per square kilometre of its cell, and the page names it so ("Hours per km²")
  metrics <- lapply(values, function(v) list(field = paste0(v, "_km2"), label = label(v), per = TRUE))
  popup <- list(fields = c(
    lapply(metrics, function(m) list(field = m$field, label = m$label, format = "value", per = m$per)),
    if (!is.null(count)) list(list(field = count, label = label(count), format = "count"))
  ))

  # the first of each one_of, a tile's choice where none is given; the lists' values, by their share of the first
  # value (a one_of's in their own order, the first its default); the ranges' ends
  first <- new.env(parent = emptyenv())
  meta <- function() {
    options <- list()
    for (cn in setdiff(by, range)) {
      o <- DBI::dbGetQuery(con, sprintf(
        "SELECT CAST(%1$s AS VARCHAR) AS value FROM %2$s s WHERE %1$s IS NOT NULL GROUP BY %1$s ORDER BY %3$s",
        q(cn), src, if (cn %in% one_of) sprintf("min(%s)", q(cn)) else sprintf("sum(%s) DESC NULLS LAST", q(values[1]))
      ))
      nm <- code_names(cn)
      if (!is.null(nm)) o$name <- unname(nm[o$value])
      options[[fid(cn)]] <- o
      if (cn %in% one_of) assign(cn, o$value[1], envir = first)
    }
    ranges <- list()
    for (cn in range) {
      r <- DBI::dbGetQuery(con, sprintf("SELECT min(%1$s) AS a, max(%1$s) AS b FROM %2$s s", q(cn), src))
      ranges[[fid(cn)]] <- c(r$a, r$b)
    }
    # the tiles' version, in their address: the cells' own, ogis's, and what this layer makes of them. A browser keeps
    # a tile a day by its address, and would show one made by an older ogis's rule, or from the same file with other
    # columns summed
    list(options = options, ranges = ranges, v = paste0(d$v(), "_", utils::packageVersion("ogis"), "_", how))
  }

  # what the tiles are made with, beside the cells and the page's choices: as a short text, for their version
  how <- substr(rlang::hash(list(values, count, by, one_of, range, unit, xy, hcol, ladder, aspect, .og_zoom_px,
                                 if (!is.null(hcol)) h3_lat)), 1, 8)
  lit <- function(cn, v) {
    if (whole[[cn]] || fraction[[cn]]) {
      n <- suppressWarnings(as.numeric(v))
      if (anyNA(n)) stop("not a number", call. = FALSE)
      format(n, scientific = FALSE, trim = TRUE)
    } else {
      as.character(DBI::dbQuoteString(con, v))
    }
  }
  tiles <- function(z, x, y, params) {
    v <- .og_or(params[[px_id]], px_default)
    hex <- is.null(xy) || (!is.null(hcol) && grepl("^h[0-9]*$", v))
    n2 <- 2^z
    lat <- function(t) atan(sinh(pi * (1 - 2 * t / n2))) * 180 / pi
    bd <- c(x / n2 * 360 - 180, lat(y + 1), (x + 1) / n2 * 360 - 180, lat(y))
    if (hex) {
      if (!grepl("^h[0-9]*$", v)) v <- "h"
      r <- .og_h3_res(v, z, h3_lat, h3_res, h3_size$edge_m)
      # every cell of a hexagon that meets the tile: the cells within three of its edges of the tile
      my <- 3 * h3_size$edge_m[r + 1] / 110574
      mx <- 3 * h3_size$edge_m[r + 1] / (111320 * cos(min(85, max(abs(bd[c(2, 4)]))) * pi / 180))
      where <- c(if (!is.null(xy)) {
        sprintf("%1$s >= %3$.0f AND %1$s < %4$.0f AND %2$s >= %5$.0f AND %2$s < %6$.0f", q(xy[1]), q(xy[2]),
                floor((bd[1] - mx) / unit) - finest, ceiling((bd[3] + mx) / unit) + finest,
                floor((bd[2] - my) / unit) - finest, ceiling((bd[4] + my) / unit) + finest)
      } else {
        sprintf("h3_cell_to_lng(%1$s) BETWEEN %2$.10f AND %3$.10f AND h3_cell_to_lat(%1$s) BETWEEN %4$.10f AND %5$.10f",
                q(hcol), bd[1] - mx, bd[3] + mx, bd[2] - my, bd[4] + my)
      }, sprintf("%s IS NOT NULL", q(hcol)))
    } else {
      kxy <- .og_cell_size(v, z, unit, finest, ladder, aspect)
      kx <- kxy[1]
      ky <- kxy[2]
      b <- bd / unit
      where <- sprintf("%1$s >= %3$.0f AND %1$s < %4$.0f AND %2$s >= %5$.0f AND %2$s < %6$.0f", q(xy[1]), q(xy[2]),
                       floor(b[1] / kx) * kx - kx, ceiling(b[3] / kx) * kx + kx, floor(b[2] / ky) * ky - ky,
                       ceiling(b[4] / ky) * ky + ky)
    }
    for (cn in by) {
      if (cn %in% range) {
        a <- params[[paste0(fid(cn), "_from")]]
        e <- params[[paste0(fid(cn), "_to")]]
        if (!is.null(a) && !is.null(e)) {
          where <- c(where, sprintf("%s BETWEEN %s AND %s", q(cn), lit(cn, a), lit(cn, e)))
        }
        next
      }
      v <- params[[fid(cn)]]
      if ((is.null(v) || !nzchar(v)) && cn %in% one_of) {
        if (is.null(first[[cn]])) meta()
        v <- first[[cn]]
      }
      if (!is.null(v) && nzchar(v)) {
        vs <- strsplit(v, ",", fixed = TRUE)[[1]]
        where <- c(where, sprintf("CAST(%s AS VARCHAR) IN (%s)", q(cn), paste(DBI::dbQuoteString(con, vs), collapse = ", ")))
      }
    }
    sums <- paste(c(sprintf("sum(%1$s) AS %1$s", vapply(values, q, "")),
                    if (!is.null(count)) sprintf("CAST(sum(%1$s) AS BIGINT) AS %1$s", q(count))), collapse = ", ")
    fields <- paste(c(sprintf("'%s_km2': CAST(%s / km2 AS FLOAT)", values, vapply(values, q, "")),
                      if (!is.null(count)) sprintf("'%s': %s", count, q(count))), collapse = ", ")
    if (hex) {
      # the cells summed to the H3 cell that holds them at the resolution drawn, each hexagon on its exact area
      sql <- sprintf("
        WITH c AS (SELECT h3_cell_to_parent(%1$s, %2$d) AS og_h3, %3$s FROM %4$s s WHERE %5$s GROUP BY 1),
        m AS (SELECT *, h3_cell_area(og_h3, 'km^2') AS km2,
                     ST_Transform(ST_GeomFromText(h3_cell_to_boundary_wkt(og_h3)), 'EPSG:4326', 'EPSG:3857',
                                  always_xy := true) AS env
              FROM c)
        SELECT ST_AsMVT({'geometry': ST_AsMVTGeom(env, ST_Extent(ST_TileEnvelope(%6$d, %7$d, %8$d)), 4096, 64, true), %9$s},
                        'cells', 4096) AS tile
        FROM m", q(hcol), as.integer(r), sums, src, paste(where, collapse = " AND "),
        as.integer(z), as.integer(x), as.integer(y), fields)
      t <- DBI::dbGetQuery(con, sql)$tile[[1]]
      return(if (is.null(t)) raw(0) else t)
    }
    sql <- sprintf("
      WITH c AS (
        SELECT floor(%1$s / %3$d) AS cx, floor(%2$s / %12$d) AS cy, %4$s FROM %5$s s WHERE %6$s GROUP BY ALL),
      g AS (SELECT *, cx * %3$d * %7$.10g AS lon0, (cx + 1) * %3$d * %7$.10g AS lon1,
                      cy * %12$d * %7$.10g AS lat0, (cy + 1) * %12$d * %7$.10g AS lat1 FROM c),
      m AS (
        SELECT *, (%3$d * %7$.10g * 111.32 * cos(radians((lat0 + lat1) / 2))) * (%12$d * %7$.10g * 110.574) AS km2,
               ST_MakeEnvelope(radians(lon0) * 6378137, ln(tan(pi() / 4 + radians(lat0) / 2)) * 6378137,
                               radians(lon1) * 6378137, ln(tan(pi() / 4 + radians(lat1) / 2)) * 6378137) AS env
        FROM g)
      SELECT ST_AsMVT({'geometry': ST_AsMVTGeom(env, ST_Extent(ST_TileEnvelope(%8$d, %9$d, %10$d)), 4096, 64, true), %11$s},
                      'cells', 4096) AS tile
      FROM m", q(xy[1]), q(xy[2]), as.integer(kx), sums, src, paste(where, collapse = " AND "), unit,
      as.integer(z), as.integer(x), as.integer(y), fields, as.integer(ky))
    r <- DBI::dbGetQuery(con, sql)$tile[[1]]
    if (is.null(r)) raw(0) else r
  }

  layer <- og_layer(
    id, "grid", label = name, info = info, visible = visible, tiles = tiles, meta = meta, filters = filters,
    metrics = metrics, popup = popup, source_layer = "cells", minzoom = 2, maxzoom = 12, opacity = opacity
  )
  # where the cells lie, for the map's first view
  layer$config$bounds <- as.list(ext)
  # the first view: the choices and the colours given, the page's address winning
  start <- list(palette = palette, stretch = stretch, opacity = opacity)
  if (!is.null(metric)) start$metric <- paste0(metric, "_km2")
  if (!is.null(cell)) {
    v <- if (is.numeric(cell) && length(cell) %in% 1:2) size_value(shape(cell))
    if (is.character(cell) && length(cell) == 1 && grepl("^h3(_[0-9]+)?$", cell)) v <- sub("^h3_?", "h", cell)
    # following the zoom: the squares', or H3's where the cells have no squares
    if (identical(cell, "zoom")) v <- if (is.null(xy) && !is.null(hcol)) "h" else "z"
    if (is.null(v) || !v %in% vapply(c(fixed, follows, hexes), `[[`, "", "value")) {
      stop("og_cells(): `cell` is one of `sizes` (a whole number of the cells' own), \"zoom\" (following the zoom, ",
           "unless `zoom = FALSE`), or with H3 cells \"h3\" or \"h3_<resolution>\" (the cells' own or coarser).",
           call. = FALSE)
    }
    start[[px_id]] <- v
  }
  if (!is.null(limits)) start[c("floor", "cap")] <- as.list(limits)
  for (cn in names(filter)) {
    v <- filter[[cn]]
    if (cn %in% range) {
      if (!is.numeric(v) || !length(v) || anyNA(v)) {
        stop(sprintf("og_cells(): `filter$%s` is the first and last of a span: c(2015, 2020).", cn), call. = FALSE)
      }
      start[paste0(fid(cn), c("_from", "_to"))] <- as.list(as.character(range(v)))
    } else {
      if (!length(v) || anyNA(v)) stop(sprintf("og_cells(): `filter$%s` is a value or several.", cn), call. = FALSE)
      if (cn %in% one_of && length(v) > 1) {
        stop(sprintf("og_cells(): `filter$%s` is one value: its values are shown one at a time.", cn), call. = FALSE)
      }
      start[[fid(cn)]] <- paste(v, collapse = ",")
    }
  }
  layer$config$start <- start
  # what the page needs to say which size is drawn at a zoom, as the tiles choose it
  layer$config$size <- Filter(Negate(is.null), list(
    id = px_id, px = .og_zoom_px,
    square = if (!is.null(xy)) list(unit = unit, ladder = as.list(ladder), aspect = aspect),
    h3 = if (!is.null(hcol)) list(res = h3_res, edge_m = as.list(h3_size$edge_m), lat = h3_lat,
                                  labels = lapply(0:15, h3_label))
  ))
  # a bundle's: the cells summed by the browser, at sizes from 0.01 degrees up; squares only (H3's are a served map's)
  if (!is.null(xy)) {
    base <- finest * max(1, ceiling(0.01 / unit / finest))
    # every size offered, a finer one than the base too (drawn at another size before, as no level divided it)
    # a rectangle is drawn from the level that divides both its sides
    gcd <- function(a, b) if (b == 0) a else gcd(b, a %% b)
    # and the round sizes a size following the zoom is drawn at, from the finest of those up: the same as a served map's
    own <- unlist(lapply(sq, function(d) Reduce(gcd, round(d / unit))))
    levels <- sort(unique(c(own, ladder[ladder >= min(c(base, own))])))
    layer$bundle_grid <- list(
      rows = d$tbl, unit = unit, levels = levels, x = xy[1], y = xy[2],
      columns = stats::setNames(by, vapply(by, fid, "")), sums = c(values, count),
      fields = c(stats::setNames(lapply(values, function(v) c(v, "km2")), paste0(values, "_km2")),
                 if (!is.null(count)) stats::setNames(list(count), count)),
      px = px_id, ladder = as.list(levels), zoom_px = .og_zoom_px, aspect = aspect
    )
  }
  og_add_layer(map, layer, section = section)
}

# The cells' own size is read as the largest of these steps that every corner is a whole number of
.og_cell_k <- c(1, 2, 3, 4, 5, 7, 10, 15, 20, 30, 40, 50, 70, 100, 150, 200, 300, 500, 1000)

# How many screen pixels wide a cell following the zoom may be, at the most, at a tile's own zoom (between two zooms
# the same cells are drawn up to twice as wide). Chosen by measure on a large table of effort (4 million cells): at
# one pixel a view held 275,000 cells in megabytes of tiles, at four 55,000
.og_zoom_px <- 4

# A tile's cell, in steps of the unit across and up. Following the zoom (`z`, or a number, as the page's addresses
# held before): the largest of `ladder` no wider than .og_zoom_px screen pixels at the tile's zoom, the finest where
# none is. A size chosen (`s<degrees>`, `r<x>x<y>`): that size, at a whole number of it no narrower than half a pixel
.og_cell_size <- function(v, z, unit, finest, ladder, aspect = 1) {
  pix <- 360 / 2^z / 512 / unit
  m <- regmatches(v, regexec("^([sr])([0-9.]+)(?:x([0-9.]+))?$", v))[[1]]
  if (length(m)) {
    d <- if (m[2] == "s") rep(as.numeric(m[3]), 2) else as.numeric(m[3:4])
    k <- round(d / unit)
    if (!anyNA(k) && all(k >= 1)) return(k * max(1, ceiling(pix / 2 / min(k))))
  }
  k <- max(ladder[ladder <= max(pix * .og_zoom_px / aspect, finest)])
  c(aspect * k, k)
}

# The H3 resolution drawn at a zoom, one for every tile of it: a hexagon's size on the screen is taken at one latitude,
# the middle of the cells'. `h`, following the zoom: the finest whose hexagons are .og_zoom_px screen pixels across or
# more (a mean edge of half that), at most the cells' own, as fine as the squares following the zoom; `h<r>`, that
# one, coarser where its edge is under half a pixel
.og_h3_res <- function(v, z, lat, finest, edge_m) {
  pix_m <- 40075016.686 * cos(lat * pi / 180) / 2^z / 512
  if (identical(v, "h")) {
    ok <- which(edge_m[seq_len(finest + 1)] >= .og_zoom_px / 2 * pix_m) - 1L
    return(if (length(ok)) max(ok) else 0L)
  }
  r <- min(as.integer(sub("^h", "", v)), finest)
  while (r > 0 && edge_m[r + 1] < pix_m / 2) r <- r - 1L
  as.integer(r)
}

# DuckDB's h3 extension on ogis's connection: loaded, or installed from the community repository first
.og_h3 <- function(con) {
  ok <- function(sql) !inherits(try(DBI::dbExecute(con, sql), silent = TRUE), "try-error")
  if (ok("LOAD h3") || (ok("INSTALL h3 FROM community") && ok("LOAD h3"))) {
    return(invisible(TRUE))
  }
  stop("og_cells(): H3 cells need DuckDB's community extension h3, which could not be loaded or installed here (it is ",
       "fetched once from the internet). Give `h3 = FALSE` to draw the squares alone.", call. = FALSE)
}

# The map and the cells: a map given first, or the cells (or nothing), which start one
.og_cells_start <- function(map, cells) {
  if (inherits(map, "og_map")) {
    return(list(map = map, cells = cells))
  }
  if (!is.null(map) && !is.null(cells)) {
    stop("og_cells(): `map` is an og_map(); the cells go to `cells`.", call. = FALSE)
  }
  list(map = og_map(), cells = if (is.null(map)) cells else map)
}

# The cells as a query on ogis's DuckDB (`src`, a subquery in brackets), a lazy table of it (`tbl`, for a bundle), and
# their version (`v`, a file's time, else when they were read): one given, or the file given or named by OGIS_CELLS
.og_cells_data <- function(x) {
  con <- .og_connection()
  .og_extension(con, "spatial")
  started <- format(as.numeric(Sys.time()), digits = 15)
  if (inherits(x, "tbl_lazy")) {
    if (!identical(dbplyr::remote_con(x), con)) {
      stop("og_cells(): a lazy table of cells is on ogis's own DuckDB, or given as its file or a data frame.",
           call. = FALSE)
    }
    return(list(con = con, src = sprintf("(%s)", dbplyr::sql_render(x)), tbl = x, v = function() started))
  }
  if (is.data.frame(x)) {
    nm <- .og_name(con, "og_cells_")
    duckdb::duckdb_register(con, nm, as.data.frame(x))
    return(list(con = con, src = sprintf("(SELECT * FROM %s)", nm), tbl = dplyr::tbl(con, nm), v = function() started))
  }
  from_env <- is.null(x)
  if (from_env) {
    x <- Sys.getenv("OGIS_CELLS")
    if (!nzchar(x)) {
      stop(paste0(
        "og_cells() needs the cells, `cells`: a table, or the path of a Parquet file of them; or the file named once ",
        "on this computer by OGIS_CELLS: a line `OGIS_CELLS=<path>` in your .Renviron (usethis::edit_r_environ()), ",
        "then restart R."
      ), call. = FALSE)
    }
  }
  if (!is.character(x) || length(x) != 1 || is.na(x) || !nzchar(x)) {
    stop("og_cells(): `cells` is a table, or the path of a Parquet file of cells.", call. = FALSE)
  }
  x <- path.expand(x)
  whose <- if (from_env) sprintf("The environment variable OGIS_CELLS names %s", x) else sprintf("`cells` (%s)", x)
  glob <- grepl("[*?]", x)
  if (!glob && (!file.exists(x) || dir.exists(x))) {
    stop(sprintf("%s: no such file.", whose), call. = FALSE)
  }
  if (!grepl("[.]parquet$", x, ignore.case = TRUE)) {
    stop(sprintf("%s: not a Parquet file.", whose), call. = FALSE)
  }
  if (!glob) x <- normalizePath(x, winslash = "/")
  if (from_env) {
    rlang::inform(sprintf("Cells from %s (OGIS_CELLS).", x), .frequency = "once", .frequency_id = paste0("ogis_cells:", x))
  }
  read <- sprintf("SELECT * FROM read_parquet(%s)", DBI::dbQuoteString(con, x))
  list(con = con, src = sprintf("(%s)", read), tbl = dplyr::tbl(con, dplyr::sql(read)),
       v = function() format(max(as.numeric(file.mtime(Sys.glob(x)))), digits = 15))
}
