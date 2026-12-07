# og_cells(): values by cell coloured per km², chosen by the cells' other columns; summed by DuckDB to about a pixel a
# zoom as the page asks, or by the browser in a bundle; the cells given, or the file named by OGIS_CELLS

# The sizes these tests were written on: 0.01 to 0.5 degrees and the ICES rectangle, the page opening on cells
# following the zoom. og_cells() offers 0.05, 0.01, 0.005 and 0.001 by default since 2026.12.06.1 and opens on 0.01;
# the defaults are tested at the end
px_cells <- function(...) {
  a <- list(...)
  # `ices`, the tests' own: the ICES rectangle after the sizes, as og_cells(ices = TRUE) added it until 2026.12.07
  ices <- !isFALSE(a$ices)
  a$ices <- NULL
  if (is.null(a$sizes)) a$sizes <- c(0.01, 0.05, 0.1, 0.5)
  if (ices) a$sizes <- c(as.list(a$sizes), list(c(1, 0.5)))
  if (is.null(a$cell)) a$cell <- "zoom"
  if (isFALSE(a$zoom) && identical(a$cell, "zoom")) a$cell <- NULL
  do.call(og_cells, a)
}


# five 0.01-degree cells (corners in thousandths of a degree) off Iceland: trawl in all five, longline in one; two
# presets (two counts of the same hours), 2020 and 2021
cells_df <- function() {
  d <- expand.grid(ix = c(-23000, -22990, -22980, -22970, -22960), iy = 65000, gear = c("trawl", "longline"),
                   preset = c("haul", "flow"), year = c(2020L, 2021L), stringsAsFactors = FALSE)
  d <- d[d$gear == "trawl" | d$ix == -23000, ]
  d$hours <- ifelse(d$gear == "trawl", 2, 10) * ifelse(d$preset == "flow", 1.5, 1)
  d$kwh <- d$hours * 500
  d$n <- 3L
  d
}

# the tile over the cells at zoom z, as og_cells() makes it for the page's choices
tile_at <- function(l, z, params = list(), lon = -22.98, lat = 65.005) {
  x <- floor((lon + 180) / 360 * 2^z)
  y <- floor((1 - log(tan(lat * pi / 180) + 1 / cos(lat * pi / 180)) / pi) / 2 * 2^z)
  unname(mvt_count(l$tiles(z, x, y, params))["cells"])
}

test_that("og_cells(): a grid layer of the cells' values per km², a control for each column chosen by", {
  skip_if_no_spatial()
  m <- px_cells(cells_df(), one_of = "preset", name = "Fishing effort")
  expect_identical(vapply(m$config$layers, `[[`, "", "id"), "cells")
  expect_identical(vapply(m$config$groups, `[[`, "", "title"), "Fishing effort")
  l <- m$layers$cells
  cf <- l$config
  expect_identical(cf$kind, "grid")
  expect_identical(cf$label, "Fishing effort")
  # gear and preset as lists (all first, but for a one_of), the year as a span, the value coloured, the cells' size
  expect_identical(vapply(cf$filters, `[[`, "", "id"), c("cells_gear", "cells_preset", "cells_year", "metric", "cells_px"))
  f <- stats::setNames(cf$filters, vapply(cf$filters, `[[`, "", "id"))
  expect_identical(f$cells_gear$options[[1]]$value, "")
  expect_length(f$cells_preset$options, 0)
  expect_identical(f$cells_year$type, "range")
  expect_identical(unlist(f$cells_year$params), c("cells_year_from", "cells_year_to"))
  expect_identical(vapply(cf$metrics, `[[`, "", "field"), c("hours_km2", "kwh_km2"))
  expect_identical(vapply(cf$metrics, `[[`, "", "label"), c("hours", "kwh")) # the page adds what a value is per
  expect_identical(vapply(cf$popup$fields, `[[`, "", "field"), c("hours_km2", "kwh_km2", "n"))
  expect_identical(cf$opacity, 85)
  # where the cells lie, the map's first view
  expect_equal(unlist(cf$bounds), c(-23, 65, -22.95, 65.01))
  # the lists' values by their share of the first value, a one_of's in their own order; the years' span
  mt <- l$meta()
  expect_identical(mt$options$cells_gear$value, c("trawl", "longline"))
  expect_identical(mt$options$cells_preset$value, c("flow", "haul"))
  expect_identical(mt$ranges$cells_year, c(2020L, 2021L))
  # what the page opens with
  expect_identical(cf$start[c("palette", "stretch", "opacity")], list(palette = "moss", stretch = "even", opacity = 85))

  # the start as arguments; codes naming a column's values
  m2 <- px_cells(cells_df(), one_of = "preset", filter = list(gear = c("trawl", "longline"), year = 2021, preset = "haul"),
                 metric = "kwh", palette = "blues", opacity = 60, limits = c(0.5, 50), stretch = "equal",
                 codes = list(gear = c(trawl = "Bottom trawl (OTB)")), id = "effort", section = "Effort")
  s2 <- m2$layers$effort$config$start
  expect_identical(s2[c("palette", "stretch", "opacity", "floor", "cap", "metric")],
                   list(palette = "blues", stretch = "equal", opacity = 60, floor = 0.5, cap = 50, metric = "kwh_km2"))
  expect_identical(s2[c("effort_gear", "effort_year_from", "effort_year_to", "effort_preset")],
                   list(effort_gear = "trawl,longline", effort_year_from = "2021", effort_year_to = "2021",
                        effort_preset = "haul"))
  expect_identical(m2$layers$effort$meta()$options$effort_gear$name, c("Bottom trawl (OTB)", NA))
  # labels of the reader's own
  l3 <- px_cells(cells_df(), labels = c(gear = "Gear", hours = "Hours"))$config$layers[[1]]
  expect_identical(l3$filters[[1]]$label, "Gear")
  expect_identical(l3$metrics[[1]]$label, "Hours")
  expect_error(px_cells(cells_df(), labels = "Gear"), "named character vector")
  # one value coloured: no choice of it
  expect_false("metric" %in% vapply(px_cells(cells_df(), values = "hours")$config$layers[[1]]$filters, `[[`, "", "id"))
})

test_that("a tile: the cells summed to a size following its zoom, no finer than their own, the choices applied", {
  skip_if_no_spatial()
  l <- px_cells(cells_df(), one_of = "preset")$layers$cells
  z <- list(cells_px = "z")
  # following the zoom, a cell at most four pixels wide, of round sizes: at zoom 9 a pixel is 0.0014 degrees, the
  # cells' own 0.01 the finest; zoom 1, a pixel 0.35 degrees: one cell of 1 degree
  expect_identical(tile_at(l, 9, z), 5)
  expect_identical(tile_at(l, 1, z), 1)
  # zoom 6, a pixel 0.011 degrees: cells of 0.02 (0.05 would be wider than four pixels), three for the five
  expect_identical(tile_at(l, 6, z), 3)
  # zoom 5, a pixel 0.022 degrees: cells of 0.05, one
  expect_identical(tile_at(l, 5, z), 1)
  # an address of before, a number of pixels a cell: read as following the zoom
  expect_identical(tile_at(l, 6, list(cells_px = "1")), 3)
  # no choice in the address: the first size, 0.01 degrees
  expect_identical(tile_at(l, 6), 5)
  expect_identical(tile_at(l, 9, list(cells_gear = "longline")), 1)
  expect_identical(tile_at(l, 9, list(cells_gear = "trawl,longline", cells_year_from = "2021", cells_year_to = "2021")), 5)
  # none where there are no cells
  expect_identical(unname(mvt_count(l$tiles(9, 0, 0, list()))["cells"] %||% 0), 0)
})

test_that("served: the choices checked against the cells' own values; bundled with no word of its rows", {
  skip_if_no_spatial()
  m <- px_cells(cells_df(), one_of = "preset")
  app <- .og_map_app(m)
  get <- function(path, q = "") app$call(list(REQUEST_METHOD = "GET", PATH_INFO = path, QUERY_STRING = q,
                                              HTTP_HOST = "localhost:8811"))
  meta <- jsonlite::fromJSON(get("/meta")$body)
  expect_identical(meta$layers$cells$options$cells_gear$value, c("trawl", "longline"))
  z <- 9
  x <- floor((-22.98 + 180) / 360 * 2^z)
  y <- floor((1 - log(tan(65.005 * pi / 180) + 1 / cos(65.005 * pi / 180)) / pi) / 2 * 2^z)
  ok <- get(sprintf("/tiles/cells/%d/%d/%d.pbf", z, x, y), "cells_gear=longline&cells_preset=haul")
  expect_identical(ok$status, 200L)
  expect_identical(unname(mvt_count(ok$body)["cells"]), 1)
  expect_identical(get(sprintf("/tiles/cells/%d/%d/%d.pbf", z, x, y), "cells_gear=seine")$status, 400L)
  expect_identical(get(sprintf("/tiles/cells/%d/%d/%d.pbf", z, x, y), "cells_year_from=1990&cells_year_to=2021")$status, 400L)

  dir <- withr::local_tempdir()
  expect_no_message(og_bundle(m, dir, overwrite = TRUE), message = "Left out")
  expect_true(dir.exists(file.path(dir, "grids", "cells")))
  # the cells at every size offered and at the round sizes a size following the zoom is drawn at, from 0.01 degrees
  # (their own here) to a degree, in steps of their thousandths
  expect_setequal(list.files(file.path(dir, "grids", "cells")), c("10", "20", "50", "100", "200", "500", "1000"))
})

test_that("a Parquet file: read where it is, labelled by its dictionary; OGIS_CELLS when none is given", {
  skip_if_no_spatial()
  f <- withr::local_tempfile(fileext = ".parquet")
  con <- DBI::dbConnect(duckdb::duckdb())
  duckdb::duckdb_register(con, "c", cells_df()[cells_df()$preset == "haul", setdiff(names(cells_df()), "preset")])
  dict <- jsonlite::toJSON(list(columns = list(
    list(name = "gear", label = "Gear", values = list(trawl = "Botnvarpa (OTB)", longline = "Lína (LLS)")),
    list(name = "hours", label = "Hours"), list(name = "n", label = "Fixes")
  )), auto_unbox = TRUE)
  DBI::dbExecute(con, sprintf("COPY (SELECT * FROM c ORDER BY ix, iy) TO '%s' (FORMAT parquet, KV_METADATA {'data_dict': %s})",
                              f, DBI::dbQuoteString(con, dict)))
  DBI::dbDisconnect(con, shutdown = TRUE)
  m <- px_cells(f)
  cf <- m$config$layers[[1]]
  expect_identical(cf$filters[[1]]$label, "Gear")
  expect_identical(cf$metrics[[1]]$label, "Hours")
  expect_identical(cf$popup$fields[[3]]$label, "Fixes")
  expect_identical(m$layers$cells$meta()$options$cells_gear$name, c("Botnvarpa (OTB)", "Lína (LLS)"))
  # the file's time, and ogis's version
  expect_match(m$layers$cells$meta()$v, "^[0-9.]+_[0-9.]+_[0-9a-f]{8}$")

  withr::local_envvar(OGIS_CELLS = f)
  expect_identical(suppressMessages(og_map() |> og_cells())$config$layers[[1]]$id, "cells")
  withr::local_envvar(OGIS_CELLS = NA)
  expect_error(og_cells(), "needs the cells.*OGIS_CELLS.*Renviron")
  withr::local_envvar(OGIS_CELLS = file.path(tempdir(), "no-such-cells.parquet"))
  expect_error(og_cells(), "OGIS_CELLS names .*no such file")
  expect_error(px_cells(file.path(tempdir(), "cells.csv")), "no such file")
})

test_that("og_cells(): its arguments checked", {
  skip_if_no_spatial()
  d <- cells_df()
  expect_error(px_cells(d[c("gear", "hours")]), "corners")
  expect_error(px_cells(d[c("ix", "iy", "gear")]), "no `values`")
  expect_error(px_cells(d, by = "nope"), "`by` names columns")
  expect_error(px_cells(d, filter = list(nope = 1)), "`filter` is a list")
  expect_error(px_cells(d, filter = list(year = "2020")), "first and last of a span")
  expect_error(px_cells(d, one_of = "preset", filter = list(preset = c("haul", "flow"))), "one value")
  expect_error(px_cells(d, metric = "n"), "`metric` is one of `values`")
  expect_error(px_cells(d, palette = "nonesuch"), "palettes for a grid")
  expect_error(px_cells(d, limits = c(5, 1)), "floor below the cap")
  expect_error(px_cells(d, opacity = 120), "percentage")
  expect_error(px_cells(d, d), "the cells go to `cells`")
  expect_error(px_cells(og_map(), d) |> px_cells(d, id = "more"), "one grid layer")
  expect_error(px_cells(transform(d, ix = ix + 0.5)), "whole steps of `unit`")
  names(d)[names(d) == "gear"] <- "gear type"
  expect_error(px_cells(d), "rename gear type")
  names(d)[names(d) == "gear type"] <- "px"
  expect_error(px_cells(d), "rename px")
})

test_that("in the page (a bundle): the cells drawn with the choices and colours given, the address winning", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  dir <- withr::local_tempdir()
  m <- og_map(view = list(center = c(-22.98, 65.005), zoom = 9)) |>
    px_cells(cells_df(), one_of = "preset", filter = list(gear = "longline", preset = "haul"), palette = "blues",
             limits = c(1, 100))
  og_bundle(m, dir, overwrite = TRUE)
  b <- open_page(paste0(serve_dir(dir), "index.html"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && map.loaded() && map.areTilesLoaded()")), 40))
  st <- function() page_eval(b, paste(
    "({ gear: document.getElementById('cells_gear').value, preset: document.getElementById('cells_preset').value,",
    "   palette: document.getElementById('palette').value, lo: +document.getElementById('lo').value,",
    "   hi: +document.getElementById('hi').value,",
    "   n: map.querySourceFeatures('cells', { sourceLayer: 'cells' }).length })"
  ))
  expect_true(wait_until(function() st()$n > 0, 20))
  s <- st()
  expect_identical(s[c("gear", "preset", "palette")], list(gear = "longline", preset = "haul", palette = "blues"))
  expect_equal(c(s$lo, s$hi), c(0, 2))
  # the longline's one cell, then every gear's five
  expect_identical(length(unique(unlist(page_eval(b, "map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f => f.properties.hours_km2.toFixed(3))")))), 1L)
  page_eval(b, "(() => { const g = document.getElementById('cells_gear'); g.value = ''; g.dispatchEvent(new Event('change')); return true; })()")
  expect_true(wait_until(function() {
    v <- unlist(page_eval(b, "map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f => f.properties.hours_km2.toFixed(3))"))
    length(unique(v)) == 2
  }, 20))
  # the address wins over what the layer starts with
  b2 <- open_page(paste0(serve_dir(dir), "index.html?cells_gear=trawl&palette=magma"))
  expect_true(wait_until(function() isTRUE(page_eval(b2, "typeof map !== 'undefined' && !!map.getLayer('cells')")), 40))
  expect_identical(page_eval(b2, "document.getElementById('cells_gear').value"), "trawl")
  expect_identical(page_eval(b2, "document.getElementById('palette').value"), "magma")
})

test_that("in the page (served): the cells drawn with the choices given, the address winning", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  # a guard (2026-11-19): a served map's `filter` was reported to open at "all" and no years, drawing nothing; it did
  # not, but nothing served tested it in a browser
  m <- og_map(view = list(center = c(-22.98, 65.005), zoom = 9)) |>
    px_cells(cells_df(), one_of = "preset", filter = list(gear = "longline", preset = "haul", year = c(2021, 2021)))
  url <- og_serve(m, open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  # hours per km² of one 0.01-degree cell at 65 N, as the tiles compute it
  per_km2 <- function(h) h / ((10 * 0.001 * 111.32 * cos(65.005 * pi / 180)) * (10 * 0.001 * 110.574))
  st <- function(b) page_eval(b, paste(
    "({ gear: document.getElementById('cells_gear').value, preset: document.getElementById('cells_preset').value,",
    "   from: document.getElementById('cells_year_from').value, to: document.getElementById('cells_year_to').value,",
    "   years: document.getElementById('cells_year_from').options.length, search: location.search,",
    "   hours: [...new Set(map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f => f.properties.hours_km2))] })"
  ))
  drawn <- function(b) {
    wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && map.loaded() && map.areTilesLoaded()")), 40) &&
      wait_until(function() length(st(b)$hours) > 0, 20)
  }
  # the choices given: the longline's one cell in 2021, its controls set from the options /meta gave
  b <- open_page(url)
  expect_true(drawn(b))
  s <- st(b)
  expect_identical(s[c("gear", "preset", "from", "to", "years")],
                   list(gear = "longline", preset = "haul", from = "2021", to = "2021", years = 2L))
  expect_equal(unlist(s$hours), per_km2(10), tolerance = 1e-5)
  expect_match(s$search, "cells_gear=longline")
  expect_match(s$search, "cells_year_from=2021&cells_year_to=2021")
  # the address wins over the choices given: trawl in both years, the preset still the one given
  b2 <- open_page(paste0(url, "?cells_gear=trawl&cells_year_from=2020&cells_year_to=2021"))
  expect_true(drawn(b2))
  s2 <- st(b2)
  expect_identical(s2[c("gear", "preset", "from", "to")], list(gear = "trawl", preset = "haul", from = "2020", to = "2021"))
  expect_equal(unlist(s2$hours), per_km2(2 + 2), tolerance = 1e-5)
})

# ten 0.01-degree cells in a row along 65 N, from 23.00 W; vessel A in all, B in the first four, C in the first two
vessel_cells <- function() {
  d <- expand.grid(ix = seq(-23000, -22910, by = 10), iy = 65000, vid = c("A", "B", "C"), stringsAsFactors = FALSE)
  d <- d[d$vid == "A" | (d$vid == "B" & d$ix < -22960) | (d$vid == "C" & d$ix < -22980), ]
  d$hours <- 1
  d
}

test_that("the cells' size, live: a size chosen (a c-square, an ICES rectangle) at every zoom, or one following the zoom", {
  skip_if_no_spatial()
  l <- px_cells(vessel_cells())$layers$cells
  f <- stats::setNames(l$config$filters, vapply(l$config$filters, `[[`, "", "id"))
  expect_identical(vapply(f$cells_px$options, `[[`, "", "value"),
                   c("s0.01", "s0.05", "s0.1", "s0.5", "r1x0.5", "z"))
  expect_match(f$cells_px$options[[2]]$label, "c-square")
  expect_match(f$cells_px$options[[5]]$label, "ICES rectangle")
  expect_identical(f$cells_px$options[[6]]$label, "following the zoom")
  # no trace of the sizes by pixel of before
  expect_false(any(grepl("pixel|finer|coarser|heavy", vapply(f$cells_px$options, `[[`, "", "label"))))
  expect_identical(l$config$start$cells_px, "z")
  # at zoom 9 (a pixel 0.0014 degrees): the cells' own 0.01; c-squares, two of them (23.00-22.95, 22.95-22.90); 0.5
  # and the ICES rectangle, one
  expect_identical(tile_at(l, 9, lon = -22.96), 10)
  expect_identical(tile_at(l, 9, list(cells_px = "s0.05"), lon = -22.96), 2)
  expect_identical(tile_at(l, 9, list(cells_px = "s0.5"), lon = -22.96), 1)
  expect_identical(tile_at(l, 9, list(cells_px = "r1x0.5"), lon = -22.96), 1)
  # a size narrower than half a pixel is drawn at a whole number of it: 0.01 at zoom 5 (a pixel 0.022) as 0.02
  lad <- unlist(l$config$size$square$ladder)
  expect_identical(lad, 10 * c(1, 2, 5, 10, 20, 50, 100))
  expect_identical(.og_cell_size("s0.01", 5, 0.001, 10, lad), c(20, 20))
  expect_identical(.og_cell_size("r1x0.5", 2, 0.001, 10, lad), c(1000, 500))
  # following the zoom: the largest round size at most four pixels wide, never finer than the cells' own
  expect_identical(.og_cell_size("z", 12, 0.001, 10, lad), c(10, 10))
  expect_identical(.og_cell_size("z", 9, 0.001, 10, lad), c(10, 10))
  expect_identical(.og_cell_size("z", 6, 0.001, 10, lad), c(20, 20))
  expect_identical(.og_cell_size("z", 5, 0.001, 10, lad), c(50, 50))
  expect_identical(.og_cell_size("z", 4, 0.001, 10, lad), c(100, 100))
  expect_identical(.og_cell_size("z", 2, 0.001, 10, lad), c(500, 500))
  # at every zoom a cell is at most four pixels wide, and more than a pixel and a half once coarser than the cells' own
  for (zz in 2:12) {
    k <- .og_cell_size("z", zz, 0.001, 10, lad)[1]; wide <- k / (360 / 2^zz / 512 / 0.001)
    expect_true(k == 10 || (wide <= 4 && wide > 1.5), info = paste("zoom", zz))
  }
  # sizes not a whole number of the cells' own are not offered; the start chosen
  l2 <- px_cells(vessel_cells(), sizes = c(0.005, 0.05), ices = FALSE, cell = 0.05)$layers$cells
  expect_identical(vapply(l2$config$filters[[2]]$options, `[[`, "", "value"), c("s0.05", "z"))
  # `zoom = FALSE`: the sizes alone, and no opening on what is not offered
  l3 <- og_cells(vessel_cells(), sizes = 0.05, zoom = FALSE)$layers$cells
  expect_identical(vapply(l3$config$filters[[2]]$options, `[[`, "", "value"), "s0.05")
  expect_error(og_cells(vessel_cells(), zoom = FALSE, cell = "zoom"), "`cell` is one of `sizes`")
  expect_error(og_cells(vessel_cells(), zoom = NA), "`zoom` is TRUE or FALSE")
  expect_identical(l2$config$start$cells_px, "s0.05")
  expect_identical(px_cells(vessel_cells(), cell = c(1, 0.5))$layers$cells$config$start$cells_px, "r1x0.5")
  expect_error(px_cells(vessel_cells(), cell = 0.005), "`cell` is one of `sizes`")
  expect_error(px_cells(vessel_cells(), sizes = -1), "`sizes` are cell sizes")
})

test_that("in the page (a bundle), the sizes as the server's, and a vessel chosen like any column", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  dir <- withr::local_tempdir()
  og_bundle(og_map(view = list(center = c(-22.95, 65.005), zoom = 9)) |> px_cells(vessel_cells()), dir, overwrite = TRUE)
  expect_true("50" %in% list.files(file.path(dir, "grids", "cells")))
  b <- open_page(paste0(serve_dir(dir), "index.html"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells')")), 40))
  cells_now <- function(id = NULL, v = NULL) {
    if (!is.null(id)) {
      page_eval(b, sprintf("(() => { const s = document.getElementById('%s'); s.value = '%s'; s.dispatchEvent(new Event('change', { bubbles: true })); return true; })()", id, v))
    }
    Sys.sleep(0.5)
    wait_until(function() isTRUE(page_eval(b, "map.loaded() && map.areTilesLoaded()")), 20)
    page_eval(b, "map.querySourceFeatures('cells', { sourceLayer: 'cells' }).length")
  }
  expect_true(wait_until(function() cells_now() > 0, 20))
  # no count of vessels, no control for the fewest (2026.12.07): the vessel is a column to choose by
  expect_true(page_eval(b, "document.getElementById('cells_atleast') === null && !!document.getElementById('cells_vid')"))
  expect_false(page_eval(b, "'vessels' in map.querySourceFeatures('cells', { sourceLayer: 'cells' })[0].properties"))
  # ten cells of 0.01 degrees, vessel C in two of them
  expect_identical(cells_now("cells_px", "s0.01"), 10L)
  expect_identical(cells_now("cells_vid", "C"), 2L)
})

# H3 -------------------------------------------------------------------------------------------------------------------
skip_if_no_h3 <- function() {
  skip_if_no_spatial()
  skip_if(inherits(try(.og_h3(.og_connection()), silent = TRUE), "try-error"), "DuckDB's h3 extension is not available")
}
# vessel_cells()'s ten 0.01-degree cells, each with the resolution 9 H3 cell of its centre (edge 200 m: the ten cells,
# 470 m apart at 65 N, in ten hexagons); or the hexagons alone
hex_cells <- function(squares = TRUE) {
  d <- vessel_cells()
  con <- .og_connection()
  .og_h3(con)
  d$h3 <- DBI::dbGetQuery(con, sprintf("SELECT h3_latlng_to_cell_string(65.005, unnest([%s]), 9) AS h",
                                       paste((d$ix + 5) / 1000, collapse = ", ")))$h
  if (!squares) d$ix <- d$iy <- NULL
  d
}

test_that("H3: hexagons offered beside the squares, at a resolution following the zoom or one at every zoom", {
  skip_if_no_h3()
  l <- px_cells(hex_cells())$layers$cells
  f <- stats::setNames(l$config$filters, vapply(l$config$filters, `[[`, "", "id"))
  # the h3 column is the cells' grid, not a choice
  expect_false("cells_h3" %in% names(f))
  expect_identical(vapply(f$cells_px$options, `[[`, "", "value"),
                   c("s0.01", "s0.05", "s0.1", "s0.5", "r1x0.5", "z", "h", paste0("h", 9:2)))
  expect_identical(f$cells_px$options[[7]]$label, "H3, following the zoom")
  expect_match(f$cells_px$options[[8]]$label, "H3 resolution 9 \\(0.11 km²\\)")
  expect_identical(f$cells_px$default, "s0.01")
  # ten hexagons at the cells' own resolution; one at resolution 4 (edge 26 km); the squares as before
  expect_identical(tile_at(l, 9, list(cells_px = "h9"), lon = -22.96), 10)
  expect_identical(tile_at(l, 9, list(cells_px = "h4"), lon = -22.96), 1)
  expect_identical(tile_at(l, 9, list(cells_px = "s0.05"), lon = -22.96), 2)
  # the choices as on the squares
  expect_identical(tile_at(l, 9, list(cells_px = "h9", cells_vid = "C"), lon = -22.96), 2)
  # following the zoom: the finest whose hexagons are four pixels across or more (an edge of two), at most the cells'
  # own, as fine as the squares following the zoom. At 65 N a pixel is 129 m at zoom 8 and 65 m at zoom 9
  edge <- c(1281256, 483057, 182513, 68979, 26072, 9854, 3725, 1406, 531.4, 200.8, 75.9, 28.7)
  expect_identical(.og_h3_res("h", 8, 65, 9, edge), 8L)
  expect_identical(.og_h3_res("h", 9, 65, 9, edge), 9L)
  expect_identical(.og_h3_res("h", 14, 65, 9, edge), 9L)
  expect_identical(.og_h3_res("h", 2, 65, 9, edge), 4L)   # a pixel 8.3 km: resolution 4's edge is 26 km, 5's 9.9
  # resolution 9 asked at zoom 4 (a pixel 2.1 km at 65 N): the finest with an edge of half a pixel or more, 7
  expect_identical(.og_h3_res("h9", 4, 65, 9, edge), 7L)
  # what the page needs to say which is drawn: the cells' resolution, each resolution's edge and area, one latitude
  expect_equal(l$config$size$h3$res, 9)
  expect_equal(l$config$size$h3$lat, 65.005, tolerance = 1e-3)
  expect_length(l$config$size$h3$edge_m, 16)
  expect_identical(l$config$size$px, 4)
  # the start: an H3 resolution, or following the zoom
  expect_identical(px_cells(hex_cells(), cell = "h3_7")$layers$cells$config$start$cells_px, "h7")
  expect_identical(px_cells(hex_cells(), cell = "h3")$layers$cells$config$start$cells_px, "h")
  expect_error(px_cells(hex_cells(), cell = "h3_10"), "`cell` is one of")
  expect_error(px_cells(vessel_cells(), cell = "h3"), "`cell` is one of")
  # none wanted: the h3 column is then a choice like any other
  expect_true("cells_h3" %in% vapply(px_cells(hex_cells(), h3 = FALSE)$config$layers[[1]]$filters, `[[`, "", "id"))
})

test_that("H3 alone: hexagons only, following the zoom when the page opens; a bundle leaves them out", {
  skip_if_no_h3()
  m <- px_cells(hex_cells(squares = FALSE))
  l <- m$layers$cells
  f <- stats::setNames(l$config$filters, vapply(l$config$filters, `[[`, "", "id"))
  expect_identical(vapply(f$cells_px$options, `[[`, "", "value"), c("h", paste0("h", 9:2)))
  expect_identical(f$cells_px$default, "h")
  expect_equal(unlist(l$config$bounds)[c(2, 4)], c(65.005, 65.005), tolerance = 0.01)
  expect_identical(tile_at(l, 9, list(cells_px = "h9"), lon = -22.96), 10)
  expect_gt(tile_at(l, 9, list(), lon = -22.96), 0)
  expect_null(l$bundle_grid)
  dir <- withr::local_tempdir()
  expect_message(og_bundle(m, dir, overwrite = TRUE), "Left out of the bundle")
})

test_that("a bundle of cells with both grids keeps the squares and says the hexagons are left out", {
  skip_if_no_h3()
  dir <- withr::local_tempdir()
  expect_message(og_bundle(px_cells(hex_cells(), cell = "h3_8"), dir, overwrite = TRUE), "H3's hexagons left out")
  # the page's config, in its index.html: no hexagon offered, nor opened on
  page <- paste(readLines(file.path(dir, "index.html"), warn = FALSE), collapse = "\n")
  expect_false(grepl('"value":"h9"', page, fixed = TRUE))
  expect_false(grepl("H3, following the zoom", page, fixed = TRUE))
  expect_true(grepl('"label":"following the zoom"', page, fixed = TRUE))
  expect_false(grepl('"cells_px":"h', page, fixed = TRUE))
  expect_true(grepl("c-square", page, fixed = TRUE))
})

test_that("in the page (served): hexagons drawn, each cell's value per km² of its own area", {
  skip_if_no_h3()
  skip_if_no_chrome()
  m <- og_map(view = list(center = c(-22.95, 65.005), zoom = 11)) |> px_cells(hex_cells(), cell = "h3_9")
  url <- og_serve(m, open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  b <- open_page(url)
  feats <- function() page_eval(b, paste(
    "map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f =>",
    "  ({ ring: f.geometry.coordinates[0].length, hours: f.properties.hours_km2 }))"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && map.loaded() && map.areTilesLoaded()")), 40))
  expect_true(wait_until(function() length(feats()) > 0, 20))
  ff <- feats()
  # a hexagon's ring: six corners and the first again (one cut by a tile's edge may have more)
  expect_true(all(vapply(ff, `[[`, 0, "ring") >= 7))
  expect_true(any(vapply(ff, `[[`, 0, "ring") == 7))
  # the first cell's three vessels' hours (3) over its hexagon's area, about 0.1 km² at resolution 9
  h <- max(vapply(ff, `[[`, 0, "hours"))
  expect_gt(h, 3 / 0.13)
  expect_lt(h, 3 / 0.08)
  expect_identical(page_eval(b, "document.getElementById('cells_px').value"), "h9")
  # the legend says which resolution is drawn, as the Cells list names it
  expect_true(wait_until(function() identical(page_eval(b, "document.getElementById('unitlab').textContent"),
                                              "hours per km² · H3 resolution 9 (0.11 km²)"), 20))
  # back to the squares: about a pixel at zoom 11 (0.01-degree cells, their own)
  page_eval(b, "(() => { const s = document.getElementById('cells_px'); s.value = '1'; s.dispatchEvent(new Event('change', { bubbles: true })); return true; })()")
  Sys.sleep(0.5)
  expect_true(wait_until(function() isTRUE(page_eval(b, "map.loaded() && map.areTilesLoaded()")), 20))
  expect_true(wait_until(function() all(vapply(feats(), `[[`, 0, "ring") == 5), 20))
})

# A value missing ---------------------------------------------------------------------------------------------------
test_that("a cell whose every row lacks the value is grey, served and bundled, said so in the legend and the popup", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  # vessel_cells()'s ten cells: a soak in the first five, none in the last five
  d <- vessel_cells()
  d$soak <- ifelse(d$ix < -22950, 2, NA)
  m <- og_map(view = list(center = c(-22.95, 65.005), zoom = 9)) |> px_cells(d, metric = "soak")
  look <- function(b) {
    expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && map.loaded() && map.areTilesLoaded()")), 40))
    expect_true(wait_until(function() length(page_eval(b, "map.queryRenderedFeatures({ layers: ['cells'] })")) > 0, 20))
    Sys.sleep(0.5)
    page_eval(b, paste(
      "(() => { const f = map.queryRenderedFeatures({ layers: ['cells'] });",
      "  const c = x => { const k = x.layer.paint['fill-color']; return [k.r, k.g, k.b].map(v => Math.round(v * 255)).join(','); };",
      "  return { with: f.filter(x => 'soak_km2' in x.properties).length, without: f.filter(x => !('soak_km2' in x.properties)).length,",
      "           hours: f.every(x => x.properties.hours_km2 > 0),",
      "           grey: [...new Set(f.filter(x => !('soak_km2' in x.properties)).map(c))],",
      "           coloured: [...new Set(f.filter(x => 'soak_km2' in x.properties).map(c))].length,",
      "           legend: !document.getElementById('novalue').hidden }; })()"))
  }
  # served: the server leaves a missing value out of its tile
  url <- og_serve(m, open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  b <- open_page(url)
  s <- look(b)
  expect_gt(s$with, 0)
  expect_gt(s$without, 0)
  expect_true(s$hours)
  expect_identical(unlist(s$grey), "153,153,153")
  expect_true(s$legend)
  # the popup of a cell with no soak says so, its hours given
  page_eval(b, paste(
    "(() => { const f = map.queryRenderedFeatures({ layers: ['cells'] }).find(x => !('soak_km2' in x.properties));",
    "  const c = f.geometry.coordinates[0], x = c.reduce((a, p) => a + p[0], 0) / c.length, y = c.reduce((a, p) => a + p[1], 0) / c.length;",
    "  const p = map.project([x, y]); map.fire('click', { point: p, lngLat: map.unproject(p), originalEvent: {} }); return true; })()"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "!!document.querySelector('.maplibregl-popup')")), 10))
  expect_match(page_eval(b, "document.querySelector('.maplibregl-popup').textContent"), "hours per km².*no value soak per km²")
  b$close()
  # bundled: the bundle keeps the missing sum missing (it wrote 0 before), and the browser leaves it out
  dir <- withr::local_tempdir()
  og_bundle(m, dir, overwrite = TRUE)
  b2 <- open_page(paste0(serve_dir(dir), "index.html"))
  s2 <- look(b2)
  expect_gt(s2$with, 0)
  expect_gt(s2$without, 0)
  expect_identical(unlist(s2$grey), "153,153,153")
  expect_true(s2$legend)
  # a coarser cell holding some cells with a soak and some without: the soak of those that have one, no grey
  page_eval(b2, "(() => { const s = document.getElementById('cells_px'); s.value = 's0.5'; s.dispatchEvent(new Event('change', { bubbles: true })); return true; })()")
  Sys.sleep(1)
  s3 <- look(b2)
  expect_identical(s3$without, 0L)
  expect_false(s3$legend)
})

# The fixed sizes alone ------------------------------------------------------------------------------------------------
# vessel_cells() on 0.005-degree cells: each 0.01-degree cell split in two, twenty in a row
fine_cells <- function() {
  d <- vessel_cells()
  e <- d
  e$ix <- e$ix + 5
  rbind(d, e)
}

test_that("zoom = FALSE: the fixed sizes alone, opening on the first; a bundle carries every size offered", {
  skip_if_no_spatial()
  l <- px_cells(fine_cells(), sizes = c(0.005, 0.01, 0.05), zoom = FALSE)$layers$cells
  f <- stats::setNames(l$config$filters, vapply(l$config$filters, `[[`, "", "id"))
  expect_identical(vapply(f$cells_px$options, `[[`, "", "value"), c("s0.005", "s0.01", "s0.05", "r1x0.5"))
  expect_identical(f$cells_px$default, "s0.005")
  # a tile asked with no size: the finest, the twenty cells at zoom 9 (a pixel 0.0014 degrees)
  expect_identical(tile_at(l, 9, lon = -22.96), 20)
  expect_identical(tile_at(l, 9, list(cells_px = "s0.01"), lon = -22.96), 10)
  # the bundle's levels: every size offered, 0.005 too, under the base of 0.01 (before, no level divided it, and a
  # bundle drew 0.01-degree cells for it)
  expect_true(all(c(5, 10, 50, 500) %in% l$bundle_grid$levels))
  expect_true(5 %in% px_cells(fine_cells(), sizes = c(0.005, 0.01))$layers$cells$bundle_grid$levels)
  # and the round sizes a size following the zoom is drawn at, from the finest size offered up
  expect_identical(unlist(px_cells(fine_cells(), sizes = c(0.005, 0.01))$layers$cells$bundle_grid$ladder), c(5, 10, 25, 50, 100, 250, 500, 1000))
  # no size given is a whole number of the cells' own: their own size is the one offered
  expect_identical(vapply(px_cells(fine_cells(), sizes = 0.003, ices = FALSE, zoom = FALSE)$layers$cells$config$filters[[2]]$options,
                          `[[`, "", "value"), "s0.005")
  expect_error(px_cells(fine_cells(), zoom = NA), "TRUE or FALSE")
})

test_that("in the page (a bundle), zoom = FALSE opens on the first size and draws it as itself", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  dir <- withr::local_tempdir()
  og_bundle(og_map(view = list(center = c(-22.95, 65.005), zoom = 9)) |>
              px_cells(fine_cells(), sizes = c(0.005, 0.01, 0.05), zoom = FALSE), dir, overwrite = TRUE)
  expect_true("5" %in% list.files(file.path(dir, "grids", "cells")))
  b <- open_page(paste0(serve_dir(dir), "index.html"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && map.loaded() && map.areTilesLoaded()")), 40))
  n <- function() length(unique(unlist(page_eval(b, "map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f => JSON.stringify(f.geometry.coordinates))"))))
  expect_true(wait_until(function() n() > 0, 20))
  expect_identical(page_eval(b, "document.getElementById('cells_px').value"), "s0.005")
  expect_identical(n(), 20L)
})

# The sizes by default, and rectangles ---------------------------------------------------------------------------------

test_that("by default the page offers 0.05, 0.01, 0.005 and 0.001 degrees and opens on 0.01; following the zoom is the last choice", {
  skip_if_no_spatial()
  one <- data.frame(ix = c(-23000L, -22999L, -22995L), iy = c(65000L, 65001L, 65005L), hours = c(1, 2, 3), n = 1L)
  f <- og_cells(one)$layers$cells$config$filters
  px <- f[[which(vapply(f, function(x) identical(x$label, "Cells"), NA))]]
  expect_identical(vapply(px$options, `[[`, "", "value"), c("s0.05", "s0.01", "s0.005", "s0.001", "z"))
  expect_identical(vapply(px$options, `[[`, "", "label"),
                   c("0.05\u00b0 (c-square, 3 nmi)", "0.01\u00b0 (0.6 nmi)", "0.005\u00b0 (0.3 nmi)", "0.001\u00b0 (0.06 nmi)", "following the zoom"))
  expect_identical(px$default, "s0.01")
  # sizes given: their order is the page's, the first the one it opens on; cells of 0.005 degrees have no 0.001
  f <- og_cells(fine_cells(), sizes = c(0.02, 0.01, 0.005, 0.001))$layers$cells$config$filters[[2]]
  expect_identical(vapply(f$options, `[[`, "", "value"), c("s0.02", "s0.01", "s0.005", "z"))
  expect_identical(f$default, "s0.02")
  # cells coarser than every size: their own
  coarse <- data.frame(ix = c(-23000L, -22980L), iy = c(65000L, 65020L), hours = 1, n = 1L)
  expect_identical(vapply(og_cells(coarse)$layers$cells$config$filters[[1]]$options, `[[`, "", "value"), c("s0.02", "z"))
})

test_that("a size may be a rectangle, its width and height: drawn so, and carried by a bundle", {
  skip_if_no_spatial()
  one <- data.frame(ix = c(-23000L, -22999L, -22995L, -22995L), iy = c(65000L, 65001L, 65005L, 65004L), hours = 1, n = 1L)
  l <- og_cells(one, sizes = list(c(0.01, 0.005), 0.001), cell = c(0.01, 0.005))$layers$cells
  px <- l$config$filters[[1]]
  expect_identical(vapply(px$options, `[[`, "", "value"), c("r0.01x0.005", "s0.001", "z"))
  expect_identical(px$options[[1]]$label, "0.01\u00b0 \u00d7 0.005\u00b0 (0.3 nmi)")
  expect_identical(l$config$start$cells_px, "r0.01x0.005")
  # ten steps across, five up
  expect_identical(.og_cell_size("r0.01x0.005", 12, 0.001, 1, c(1, 2, 5, 10)), c(10, 5))
  # the four cells: 0.001-degree cells, four; rectangles 0.01 by 0.005, two (iy 65000-65004, 65005-65009)
  expect_identical(tile_at(l, 12, list(cells_px = "s0.001"), lon = -22.998, lat = 65.003), 4)
  expect_identical(tile_at(l, 12, list(cells_px = "r0.01x0.005"), lon = -22.998, lat = 65.003), 2)
  expect_true(5 %in% l$bundle_grid$levels) # the level both sides are a whole number of
  expect_error(og_cells(one, sizes = list(c(0.01, 0.005, 1))), "`sizes` are cell sizes")
  expect_error(og_cells(one, cell = c(0.01, 0.002)), "`cell` is one of `sizes`")
})

# What a value is per --------------------------------------------------------------------------------------------------

# two 0.01-degree cells at 65 N, each 10 hours and 0.2 km² swept
per_cells <- function() data.frame(ix = c(-23000L, -22990L), iy = 65000L, hours = 10, swept = 0.2, n = 1L)
cell_km2 <- (10 * 0.001 * 111.32 * cos(65.005 * pi / 180)) * (10 * 0.001 * 110.574)

test_that("a value is per km² of its cell, and nothing else: no Per, no ratio, no vessel count, no follow", {
  skip_if_no_spatial()
  l <- og_cells(per_cells())$layers$cells
  expect_identical(vapply(l$config$filters, `[[`, "", "label"), c("Value", "Cells"))
  expect_null(l$config$per)
  expect_null(l$config$follow)
  expect_identical(names(l$config$size), c("id", "px", "square"))
  # a metric's label is the column's: the page adds "per km²"
  expect_identical(lapply(l$config$metrics, `[`, c("label", "per")),
                   list(list(label = "hours", per = TRUE), list(label = "swept", per = TRUE)))
  expect_identical(l$bundle_grid$fields[1:2], list(hours_km2 = c("hours", "km2"), swept_km2 = c("swept", "km2")))
  expect_false(any(c("per", "vessels") %in% names(l$bundle_grid)))
  # the arguments taken out in 2026.12.07
  for (a in list(list(per = "nmi2"), list(ratio = "swept"), list(ices = TRUE), list(vessels = "vid"),
                 list(min_vessels = 2), list(follow = "fleet"), list(gear = "gear"))) {
    expect_error(do.call(og_cells, c(list(per_cells()), a)), "unused argument", info = names(a))
  }
  expect_error(og_cells(per_cells(), cell = "ices"), "`cell` is one of `sizes`")
  # their names are the cells' own again: a column `per`, `follow` or `atleast` is one to choose by
  d <- data.frame(ix = 1L, iy = 1L, per = "a", follow = "c", atleast = "d", hours = 1, n = 1L)
  expect_identical(vapply(og_cells(d)$layers$cells$config$filters, `[[`, "", "id"),
                   c("cells_per", "cells_follow", "cells_atleast", "cells_px"))
  expect_error(og_cells(data.frame(ix = 1L, iy = 1L, px = "a", hours = 1, n = 1L)), "and not px")
})

test_that("in the page, served and bundled: values per km², the legend and the popup say so", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  m <- og_map(view = list(center = c(-22.995, 65.005), zoom = 11)) |>
    og_cells(per_cells(), labels = c(hours = "Hours", swept = "Swept area (km²)"))
  url <- og_serve(m, open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  dir <- withr::local_tempdir()
  og_bundle(m, dir, overwrite = TRUE)
  # an address of before, naming a square nautical mile, opens the same page: per km²
  for (page in c(url, paste0(serve_dir(dir), "index.html"), paste0(url, "?cells_per=nmi2"))) {
    b <- open_page(page)
    # the two cells are alike: any one's values
    vals <- function() page_eval(b, paste(
      "(() => { const p = map.querySourceFeatures('cells', { sourceLayer: 'cells' })[0]?.properties;",
      "return p ? [p.hours_km2, p.swept_km2] : null; })()"))
    expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && map.loaded() && map.areTilesLoaded()")) &&
                             !is.null(vals()), 40), info = page)
    # the area swept per km² of its cell is the swept area ratio
    expect_equal(unlist(vals()), c(10, 0.2) / cell_km2, tolerance = 1e-5, info = page)
    expect_identical(page_eval(b, "document.getElementById('unitlab').textContent"), "Hours per km² · cells 0.01° (0.6 nmi)", info = page)
    expect_identical(unlist(page_eval(b, "[...document.getElementById('metric').options].map(o => o.textContent)")),
                     c("Hours per km²", "Swept area (km²) per km²"), info = page)
    expect_true(page_eval(b, "document.getElementById('cells_per') === null"), info = page)
    # a click on the cell: its values named with what they are per
    page_eval(b, "(() => { const p = map.project([-22.995, 65.005]); map.fire('click', { point: p, lngLat: map.unproject(p), originalEvent: {} }); return true; })()")
    expect_true(wait_until(function() !is.null(page_eval(b, "document.querySelector('.maplibregl-popup-content')?.textContent ?? null")), 10), info = page)
    pop <- page_eval(b, "document.querySelector('.maplibregl-popup-content').innerText")
    expect_match(pop, "Hours per km²", info = page)
    expect_match(pop, "Swept area \\(km²\\) per km²", info = page)
  }
})

# A size following the zoom -------------------------------------------------------------------------------------------

# 20,000 cells of 0.001 degrees, 0.2 degrees across and 0.1 up, off Iceland: hours that differ from cell to cell, so
# that a cell's value per km² changes with the size it is summed to
dense_cells <- function() {
  d <- expand.grid(ix = seq(-23100L, -22901L), iy = seq(65000L, 65099L))
  d$hours <- 0.1 + ((d$ix * 7 + d$iy * 13) %% 97) * ((d$ix + d$iy) %% 5 == 0)
  d$n <- 1L
  d
}
# in the page: the widest cell drawn, in degrees (a cell cut by a tile's edge is narrower), and the legend's line
drawn_width <- function(b) page_eval(b, paste(
  "Math.max(0, ...map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f => {",
  "  const xs = f.geometry.coordinates[0].map(c => c[0]); return Math.max(...xs) - Math.min(...xs); }))"))
drawn_height <- function(b) page_eval(b, paste(
  "Math.max(0, ...map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f => {",
  "  const ys = f.geometry.coordinates[0].map(c => c[1]); return Math.max(...ys) - Math.min(...ys); }))"))
# a height in degrees as the legend's nautical miles: a minute of latitude is one
nmi_of <- function(h) format(signif(h * 60, 2), scientific = FALSE, drop0trailing = TRUE)
legend_line <- function(b) page_eval(b, "document.getElementById('unitlab')?.textContent ?? ''")
settled <- function(b) wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && map.loaded() && map.areTilesLoaded()")), 40)
zoom_to <- function(b, z, centre = c(-23, 65.05)) {
  page_eval(b, sprintf("(() => { window.__idle = false; map.jumpTo({ zoom: %s, center: [%s, %s] }); map.once('idle', () => { window.__idle = true; }); return true; })()",
                       z, centre[1], centre[2]))
  wait_until(function() isTRUE(page_eval(b, "window.__idle")), 40)
}
# the floor as the page would fit it to the cells in view now: their second percentile
fit_floor <- function(b) page_eval(b, paste(
  "(() => { const v = map.queryRenderedFeatures({ layers: ['cells'] }).map(f => Math.log10(+f.properties.hours_km2)).filter(isFinite).sort((a, b) => a - b);",
  "  return v.length < 10 ? null : +v[Math.min(v.length - 1, Math.floor(0.02 * v.length))].toFixed(2); })()"))

test_that("the tiles' version carries ogis's and the layer's settings, so a browser shows no tile made otherwise", {
  skip_if_no_spatial()
  f <- withr::local_tempfile(fileext = ".parquet")
  con <- DBI::dbConnect(duckdb::duckdb())
  duckdb::duckdb_register(con, "c", transform(cells_df(), swept = hours * 0.1))
  DBI::dbExecute(con, sprintf("COPY (SELECT * FROM c) TO '%s' (FORMAT parquet)", f))
  DBI::dbDisconnect(con, shutdown = TRUE)
  v <- function(...) og_cells(f, ...)$layers$cells$meta()$v
  expect_match(v(), paste0("_", utils::packageVersion("ogis"), "_[0-9a-f]{8}$"))
  # the same file and settings: the same tiles, kept by the browser
  expect_identical(v(), v())
  # the same file made into other tiles: other columns summed
  expect_false(identical(v(), v(values = "hours")))
  # what only the page reads leaves the tiles as they are
  expect_identical(v(), v(palette = "blues", name = "Effort", cell = "zoom"))
})

test_that("in the page, following the zoom: the legend names the size drawn at every zoom, served and bundled alike", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  m <- og_map(view = list(center = c(-23, 65.05), zoom = 8)) |> og_cells(dense_cells(), cell = "zoom", labels = c(hours = "Hours"))
  url <- og_serve(m, open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  dir <- withr::local_tempdir()
  og_bundle(m, dir, overwrite = TRUE)
  # a bundle holds the same round sizes, down to the finest size offered
  expect_setequal(list.files(file.path(dir, "grids", "cells")), c("1", "2", "5", "10", "20", "50", "100", "200", "500", "1000"))
  # the size at each zoom: at most four pixels wide, of 0.001 degrees times 1, 2, 5, 10, ...
  want <- c(`6` = 0.02, `8` = 0.01, `9` = 0.005, `10` = 0.002, `11` = 0.001, `12` = 0.001, `9.9` = 0.005)
  for (page in c(url, paste0(serve_dir(dir), "index.html"))) {
    b <- open_page(page)
    expect_true(settled(b), info = page)
    expect_identical(page_eval(b, "document.getElementById('cells_px').value"), "z", info = page)
    for (z in names(want)) {
      expect_true(zoom_to(b, as.numeric(z)), info = paste(page, z))
      expect_true(wait_until(function() abs(drawn_width(b) / want[[z]] - 1) < 0.1 && abs(drawn_height(b) / want[[z]] - 1) < 0.1, 20),
                  info = sprintf("%s zoom %s: cells drawn %s by %s degrees, wanted %s", page, z, format(drawn_width(b)), format(drawn_height(b)), want[[z]]))
      expect_identical(legend_line(b), sprintf("Hours per km² · cells %s° (%s nmi)", format(want[[z]], scientific = FALSE, drop0trailing = TRUE), nmi_of(want[[z]])),
                       info = paste(page, z))
    }
    # one size chosen: drawn as itself where a cell is half a pixel or more, and said so; far out a whole number of it
    page_eval(b, "(() => { const s = document.getElementById('cells_px'); s.value = 's0.001'; s.dispatchEvent(new Event('change', { bubbles: true })); return true; })()")
    expect_true(zoom_to(b, 11), info = page)
    expect_true(wait_until(function() identical(legend_line(b), "Hours per km² · cells 0.001° (0.06 nmi)"), 20), info = page)
    expect_true(zoom_to(b, 7), info = page)   # a pixel 0.0055 degrees: 0.001 as 0.003
    expect_true(wait_until(function() identical(legend_line(b), "Hours per km² · cells 0.003° (0.18 nmi)"), 20), info = page)
    expect_true(wait_until(function() abs(drawn_width(b) / 0.003 - 1) < 0.15, 20), info = page)
  }
})

test_that("in the page, following the zoom: the colours are fitted again when the size drawn changes, unless set by hand", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  m <- og_map(view = list(center = c(-23, 65.05), zoom = 9)) |> og_cells(dense_cells(), cell = "zoom", labels = c(hours = "Hours"))
  url <- og_serve(m, open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  b <- open_page(url)
  expect_true(settled(b))
  lo <- function() page_eval(b, "+document.getElementById('lo').value")
  # the first fit, at 0.005 degrees
  expect_true(wait_until(function() !is.null(fit_floor(b)) && isTRUE(all.equal(lo(), fit_floor(b))), 20))
  lo9 <- lo()
  # zoom 11, cells of 0.001 degrees: other values (no cell's hours averaged with its neighbours'), the colours fitted to them
  expect_true(zoom_to(b, 11))
  expect_true(wait_until(function() identical(legend_line(b), "Hours per km² · cells 0.001° (0.06 nmi)"), 20))
  expect_true(wait_until(function() !is.null(fit_floor(b)) && isTRUE(all.equal(lo(), fit_floor(b))), 20))
  expect_false(isTRUE(all.equal(lo(), lo9)))
  # within one size the colours stay: zoom 12 draws the same cells
  lo11 <- lo()
  expect_true(zoom_to(b, 12))
  Sys.sleep(1)
  expect_identical(lo(), lo11)
  # a floor set by hand is kept when the size changes, and goes to the address
  page_eval(b, "(() => { const s = document.getElementById('lo'); s.value = -0.5; s.dispatchEvent(new Event('input', { bubbles: true })); return true; })()")
  expect_true(zoom_to(b, 9))
  expect_true(wait_until(function() identical(legend_line(b), "Hours per km² · cells 0.005° (0.3 nmi)"), 20))
  Sys.sleep(1)
  expect_identical(lo(), -0.5)
  # an address of before, a number of pixels a cell: opened following the zoom
  b2 <- open_page(paste0(url, "?cells_px=1"))
  expect_true(settled(b2))
  expect_identical(page_eval(b2, "document.getElementById('cells_px').value"), "z")
  expect_true(wait_until(function() identical(legend_line(b2), "Hours per km² · cells 0.005° (0.3 nmi)"), 20))
})

test_that("H3 following the zoom: one resolution at a zoom whatever a tile's latitude, and as fine as the squares", {
  skip_if_no_h3()
  con <- .og_connection()
  # resolution 8 cells in two clusters far apart in latitude, 56 and 72 N: taken at each tile's own latitude, the two
  # were drawn at two resolutions at some zooms
  d <- DBI::dbGetQuery(con, "
    SELECT DISTINCT h3_latlng_to_cell_string(lat + i * 0.01, 0.5 + j * 0.02, 8) AS h3, 1.0 AS hours
    FROM (VALUES (56.0), (72.0)) t(lat), range(40) a(i), range(40) b(j)")
  l <- og_cells(d, cell = "zoom")$layers$cells
  expect_identical(l$config$start$cells_px, "h")
  lat0 <- l$config$size$h3$lat
  expect_equal(lat0, 64.2, tolerance = 0.02)
  edge <- unlist(l$config$size$h3$edge_m)
  parents <- function(lat, r) DBI::dbGetQuery(con, sprintf(
    "SELECT count(DISTINCT h3_cell_to_parent(h3, %d)) AS n FROM d WHERE h3_cell_to_lat(h3) BETWEEN %f AND %f", r, lat - 1, lat + 1))$n
  duckdb::duckdb_register(con, "d", d)
  withr::defer(duckdb::duckdb_unregister(con, "d"))
  for (z in 4:9) {
    r <- .og_h3_res("h", z, lat0, 8L, edge)
    # every hexagon of each cluster, summed over the tiles that hold it: as many as the cluster's cells at the one
    # resolution, at both latitudes
    for (lat in c(56.2, 72.2)) {
      n <- 2^z
      xs <- floor((c(0.4, 1.4) + 180) / 360 * n)
      ys <- floor((1 - log(tan((lat + c(0.5, -0.5)) * pi / 180) + 1 / cos((lat + c(0.5, -0.5)) * pi / 180)) / pi) / 2 * n)
      got <- sum(vapply(seq(xs[1], xs[2]), function(x) sum(vapply(seq(ys[1], ys[2]), function(y) {
        unname(mvt_count(l$tiles(z, x, y, list(cells_px = "h")))["cells"] %||% 0)
      }, 0)), 0))
      # a hexagon on a tile's edge is in both tiles: at least the cluster's cells, and fewer than at the next finer
      expect_gte(got, parents(lat, r))
      if (r < 8) expect_lt(got, parents(lat, r + 1L))
    }
    # as fine as the squares: a hexagon four pixels across or more at the layer's latitude, the next finer not
    pix <- 40075016.686 * cos(lat0 * pi / 180) / 2^z / 512
    expect_gte(2 * edge[r + 1] / pix, 4)
    if (r < 8) expect_lt(2 * edge[r + 2] / pix, 4)
  }
})

# The aspect: a cell wider in degrees than high, where asked for -------------------------------------------------------

# three 0.001-degree cells at a latitude: two side by side, one above
cells_at <- function(lat) {
  data.frame(ix = c(-23000L, -22999L, -23000L), iy = as.integer(lat * 1000) + c(0L, 0L, 1L), hours = c(1, 2, 3), n = 1L)
}
cells_filter <- function(l) l$config$filters[[which(vapply(l$config$filters, function(x) identical(x$label, "Cells"), NA))]]

test_that("aspect: squares by default; given, a size is a cell's height and its width that many times it", {
  skip_if_no_spatial()
  # by default squares in degrees, whatever the latitude: the three cells drawn as three
  for (lat in c(38, 65, 74)) {
    l1 <- og_cells(cells_at(lat))$layers$cells
    expect_identical(l1$config$size$square$aspect, 1L)
    expect_identical(l1$bundle_grid$aspect, 1L)
    expect_identical(vapply(cells_filter(l1)$options, `[[`, "", "value"), c("s0.05", "s0.01", "s0.005", "s0.001", "z"))
    expect_identical(cells_filter(l1)$default, "s0.01")
  }
  expect_identical(tile_at(l1 <- og_cells(cells_at(65))$layers$cells, 12, list(cells_px = "s0.001"), lon = -22.9995, lat = 65.001), 3)
  # aspect = 2: a cell twice as wide as high, named so; the page opens on the cell 0.01 degrees high
  l <- og_cells(cells_at(65), aspect = 2)$layers$cells
  px <- cells_filter(l)
  expect_identical(l$config$size$square$aspect, 2L)
  expect_identical(l$bundle_grid$aspect, 2L)
  expect_identical(vapply(px$options, `[[`, "", "value"), c("r0.1x0.05", "r0.02x0.01", "r0.01x0.005", "r0.002x0.001", "z"))
  expect_identical(vapply(px$options, `[[`, "", "label"),
                   c("0.1° × 0.05° (3 nmi)", "0.02° × 0.01° (0.6 nmi)", "0.01° × 0.005° (0.3 nmi)",
                     "0.002° × 0.001° (0.06 nmi)", "following the zoom"))
  # the ICES rectangle, 30 minutes high
  expect_identical(cells_filter(og_cells(cells_at(65), sizes = list(0.05, 0.01, 0.005, 0.001, c(1, 0.5)), aspect = 2)$layers$cells)$options[[5]]$label,
                   "1° × 0.5° (ICES rectangle, 30 nmi)")
  expect_identical(px$default, "r0.02x0.01")
  # the two cells side by side are one cell 0.002 by 0.001 degrees, the one above another
  expect_identical(tile_at(l, 12, list(cells_px = "r0.002x0.001"), lon = -22.9995, lat = 65.001), 2)
  # the same at any latitude, and four times as wide
  expect_identical(cells_filter(og_cells(cells_at(38), aspect = 2)$layers$cells)$default, "r0.02x0.01")
  expect_identical(vapply(cells_filter(og_cells(cells_at(74), aspect = 4)$layers$cells)$options, `[[`, "", "value"),
                   c("r0.2x0.05", "r0.04x0.01", "r0.02x0.005", "r0.004x0.001", "z"))
  # a size given by both its sides is drawn as given, a square too; `cell` names a size as `sizes` does
  l2 <- og_cells(cells_at(65), sizes = list(c(0.05, 0.05), 0.01), cell = c(0.05, 0.05), aspect = 2)$layers$cells
  expect_identical(vapply(cells_filter(l2)$options, `[[`, "", "value"), c("s0.05", "r0.02x0.01", "z"))
  expect_identical(cells_filter(l2)$options[[1]]$label, "0.05° (c-square, 3 nmi)")
  expect_identical(l2$config$start$cells_px, "s0.05")
  expect_identical(og_cells(cells_at(65), cell = 0.005, aspect = 2)$layers$cells$config$start$cells_px, "r0.01x0.005")
  # following the zoom: the height from the ladder, the width `aspect` times it and at most four pixels
  lad <- c(1, 2, 5, 10, 20, 50, 100)
  expect_identical(.og_cell_size("z", 8, 0.001, 1, lad, 2), c(10, 5))    # a pixel 0.00275 degrees: 0.01 wide is 3.6
  expect_identical(.og_cell_size("z", 8, 0.001, 1, lad, 1), c(10, 10))
  expect_identical(.og_cell_size("z", 8, 0.001, 1, lad, 4), c(8, 2))
  expect_identical(.og_cell_size("z", 12, 0.001, 1, lad, 2), c(2, 1))    # never finer than the cells' own, side by side
  # the tiles' version tells the aspects apart; what is not a whole number from 1 is refused, NULL too (no guess)
  v <- function(...) og_cells(cells_at(65), ...)$layers$cells$meta()$v
  expect_false(identical(sub("^[^_]*_", "", v()), sub("^[^_]*_", "", v(aspect = 2))))
  expect_error(og_cells(cells_at(65), aspect = 1.5), "`aspect` is how many times")
  expect_error(og_cells(cells_at(65), aspect = 0), "`aspect` is how many times")
  expect_error(og_cells(cells_at(65), aspect = "auto"), "`aspect` is how many times")
  expect_error(og_cells(cells_at(65), aspect = NULL), "`aspect` is how many times")
})

test_that("in the page, cells of aspect 2 at 65 N are drawn twice as wide as high, served and bundled, and the legend says both sides", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  m <- og_map(view = list(center = c(-23, 65.05), zoom = 8)) |> og_cells(dense_cells(), cell = "zoom", aspect = 2, labels = c(hours = "Hours"))
  expect_identical(m$layers$cells$config$size$square$aspect, 2L)
  url <- og_serve(m, open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  dir <- withr::local_tempdir()
  og_bundle(m, dir, overwrite = TRUE)
  # the height at each zoom, the width twice it and at most four pixels
  want <- c(`6` = 0.02, `8` = 0.005, `9` = 0.002, `10` = 0.001, `12` = 0.001, `9.9` = 0.002)
  num <- function(d) format(d, scientific = FALSE, drop0trailing = TRUE)
  for (page in c(url, paste0(serve_dir(dir), "index.html"))) {
    b <- open_page(page)
    expect_true(settled(b), info = page)
    for (z in names(want)) {
      expect_true(zoom_to(b, as.numeric(z)), info = paste(page, z))
      expect_true(wait_until(function() abs(drawn_width(b) / (2 * want[[z]]) - 1) < 0.1 && abs(drawn_height(b) / want[[z]] - 1) < 0.1, 20),
                  info = sprintf("%s zoom %s: cells drawn %s by %s degrees, wanted %s by %s", page, z, format(drawn_width(b)),
                                 format(drawn_height(b)), 2 * want[[z]], want[[z]]))
      expect_identical(legend_line(b), sprintf("Hours per km² · cells %s° × %s° (%s nmi)", num(2 * want[[z]]), num(want[[z]]), nmi_of(want[[z]])), info = paste(page, z))
    }
    # on the screen a cell is about square: 1.2 times as high as wide at 65 N (a square in degrees is 2.4 times)
    r <- page_eval(b, paste(
      "(() => { const f = map.querySourceFeatures('cells', { sourceLayer: 'cells' }).map(f => f.geometry.coordinates[0]).filter(r => r.length === 5)[0];",
      "  const xs = f.map(c => c[0]), ys = f.map(c => c[1]), a = map.project([Math.min(...xs), Math.min(...ys)]), c = map.project([Math.max(...xs), Math.max(...ys)]);",
      "  return (a.y - c.y) / (c.x - a.x); })()"))
    expect_gt(r, 1.05)
    expect_lt(r, 1.35)
  }
})
