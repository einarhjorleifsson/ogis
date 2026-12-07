# og_tracks(): pings as a track, a time panel of speed (a vessel, then a trip), and the effort by cell, whatever the
# vessel chosen there; ramb's columns or upper-case ones

# two vessels off Jutland, a ping every 10 minutes: A two gillnet trips, B one trawl trip; fishing in each trip's middle
track_pings <- function() {
  one <- function(vid, trip, gear, t0, lon0) {
    n <- 36
    data.frame(
      vid = vid, time = as.POSIXct(t0, tz = "UTC") + (seq_len(n) - 1) * 600,
      lon = lon0 + seq_len(n) * 0.004, lat = 56.5 + sin(seq_len(n) / 6) * 0.02,
      speed = c(rep(8, 10), rep(2.5, 16), rep(8, 10)), behaviour = c(rep("Other", 10), rep("Fishing", 16), rep("Other", 10)),
      trip_id = trip, gear = c(rep(NA, 10), rep(gear, 16), rep(NA, 10)), hours = 1 / 6, stringsAsFactors = FALSE
    )
  }
  rbind(one("A", 1, "GN", "2020-05-01 04:00", 10.0), one("A", 2, "GN", "2020-05-03 04:00", 10.1),
        one("B", 1, "OTB", "2020-05-02 04:00", 10.3))
}

test_that("og_tracks(): given a map, its pings still show the panel's vessel alone", {
  skip_if_no_spatial()
  # a map with no data of its own (for its base maps, say): the pings carry the panel's vessel as on a map started
  # from the pings, so a window shows the chosen vessel's positions and not every vessel's of those hours
  own <- og_tracks(track_pings(), effort = FALSE)$config$time$layers
  given <- og_tracks(og_map(), data = track_pings(), effort = FALSE)$config$time$layers
  expect_identical(own[[1]]$by, "vid")
  expect_identical(given, own)
  # a layer of other rows that lack the vessel is left as it is
  m <- og_point(og_tracks(og_map(), data = track_pings(), effort = FALSE),
                data = data.frame(lon = 10, lat = 60, time = as.POSIXct("2020-05-01", tz = "UTC")), id = "other")
  expect_null(Filter(function(l) l$id == "other", m$config$time$layers)[[1]]$by)
})

test_that("og_tracks(): the track, the pings by speed or by what the vessel did, a panel of speed with its trips, the effort", {
  skip_if_no_spatial()
  m <- og_tracks(track_pings())
  expect_identical(vapply(m$config$layers, `[[`, "", "id"), c("cells", "band", "pings"))
  # with no map given, the page opens on the dark base map
  expect_identical(m$config$basemaps[[1]]$id, "dark")
  expect_true(m$config$basemaps[[1]]$dark)
  tp <- m$config$time
  expect_identical(vapply(tp$vessels, `[[`, "", "value"), c("A", "B"))
  # a vessel's trips, known by the vessel too
  lab <- vapply(tp$vessels[[1]]$spans, function(s) .og_or(s$label, ""), "")[-1]
  expect_identical(substr(lab, 1, 16), c("A 1 \u00b7 2020-05-01", "A 2 \u00b7 2020-05-03"))
  expect_setequal(vapply(tp$lanes, `[[`, "", "label"), c("behaviour", "trip"))
  # the pings are the panel's rows: its own points are not drawn over them
  expect_false(tp$dots)
  # the pings coloured by speed, the slowest the lightest, or by what the vessel was doing (fishing a warm yellow,
  # the rest a grey); slow or fast on top
  p <- m$config$layers[[3]]
  expect_identical(vapply(p$variants$options, `[[`, "", "value"), c("speed", "behaviour"))
  inferno <- function(paint) { cc <- unlist(paint[["circle-color"]]); cc[grepl("^#", cc)][1:9] }
  expect_identical(inferno(p$style[[1]]$paint), .og_track_speed)
  cls <- unlist(p$variants$options[[2]]$paint[[1]][["circle-color"]])
  expect_identical(unname(cls[which(cls == "Fishing") + 1]), "#FBD54A")
  expect_identical(unname(cls[which(cls == "Other") + 1]), "#8B93A1")
  expect_identical(p$state[[1]]$id, "ontop")
  # a band under the fishing stretches alone, in the lanes' colour for fishing; the pings and the band show the
  # panel's vessel
  b <- m$config$layers[[2]]
  expect_identical(vapply(b$legend, `[[`, "", "label"), "Fishing")
  expect_identical(unique(unname(unlist(b$legend[[1]]$swatch))), "#1F7A99")
  expect_setequal(vapply(tp$layers, function(l) paste(l$id, l$by), ""), c("band vid", "pings vid"))
  lane <- m$time$series("A", "all")$lanes[["1"]]
  expect_setequal(unique(as.character(lane$fill)), c("#1F7A99", "#33383F"))
  # no band where it is turned off, or where no value is a class
  expect_identical(vapply(og_tracks(track_pings(), effort = FALSE, band = FALSE)$config$layers, `[[`, "", "id"), "pings")
  d2 <- transform(track_pings(), behaviour = ifelse(behaviour == "Fishing", "towing", "sailing"))
  expect_identical(vapply(og_tracks(d2, effort = FALSE)$config$layers, `[[`, "", "id"), "pings")
  # with no activity, by speed alone
  q <- og_tracks(track_pings()[, setdiff(names(track_pings()), "behaviour")], effort = FALSE)$config$layers[[1]]
  expect_null(q$variants)
  expect_identical(inferno(q$style[[1]]$paint), .og_track_speed)
  # the effort: the fishing pings' hours by cell, vessel, gear and year, each chosen in the sidebar
  cl <- m$layers$cells
  expect_null(cl$config$follow)
  expect_identical(vapply(cl$config$filters, `[[`, "", "id"), c("cells_vid", "cells_gear", "cells_year", "cells_px"))
  expect_identical(cl$config$start[["cells_px"]], "s0.01")
  mt <- cl$meta()
  expect_null(mt$follow)
  expect_setequal(mt$options$cells_vid$value, c("A", "B"))
  expect_setequal(mt$options$cells_gear$value, c("GN", "OTB"))
  # no effort; the effort given; the arguments passed on to og_cells()
  expect_identical(vapply(og_tracks(track_pings(), effort = FALSE)$config$layers, `[[`, "", "id"), c("band", "pings"))
  expect_identical(og_tracks(track_pings(), palette = "blues")$layers$cells$config$start$palette, "blues")
  # the effort's colours: on the dark map made here, moss (dim to pale); a palette given kept; on a map given whose
  # first base map is light, og_cells()' own
  expect_identical(m$layers$cells$config$start$palette, "moss")
  expect_identical(og_tracks(og_map(), data = track_pings())$layers$cells$config$start$palette, "moss")
  expect_identical(og_tracks(og_map(basemaps = og_basemaps("light")),
                             data = track_pings())$layers$cells$config$start$palette, "magma")
  dark_first <- og_map(basemaps = Filter(function(b) b$id %in% c("dark", "none"), og_basemaps()))
  expect_identical(og_tracks(dark_first, data = track_pings())$layers$cells$config$start$palette, "moss")
})

test_that("ramb's voyage_key is a trip's key as it is, taken before its trip_id", {
  skip_if_no_spatial()
  d <- track_pings()
  d$voyage_key <- paste0(d$vid, ":2020:", d$trip_id)
  lab <- vapply(og_tracks(d, effort = FALSE)$config$time$vessels[[1]]$spans, function(s) .og_or(s$label, ""), "")[-1]
  expect_identical(substr(lab, 1, 8), c("A:2020:1", "A:2020:2"))
})

test_that("upper-case names are found; what is missing said", {
  skip_if_no_spatial()
  d <- track_pings()
  names(d) <- c("VESSEL_ID", "DATE_TIME", "LONGITUDE", "LATITUDE", "SPEED", "ACTIVITY", "TRIP_ID", "GEAR", "hours")
  d$OBSERVED <- d$ACTIVITY
  m <- og_tracks(d, lanes = c(observed = "OBSERVED"))
  expect_identical(vapply(m$config$time$vessels, `[[`, "", "value"), c("A", "B"))
  expect_setequal(vapply(m$config$time$lanes, `[[`, "", "label"), c("ACTIVITY", "trip", "observed"))
  expect_error(og_tracks(d[c("DATE_TIME", "LONGITUDE", "LATITUDE", "SPEED")]), "no vessel")
  expect_error(og_tracks(d[setdiff(names(d), "hours")]), "need `activity` and `hours`")
  expect_error(og_tracks(d, lanes = "NOPE"), "`lanes` names columns")
  expect_error(og_tracks(d, cell = 0), "`cell` is one of `sizes`")
  expect_error(og_tracks(d, sizes = c(0.01, 0.00005)), "`sizes` are the effort's cell sizes")
})

test_that("a segment with a time follows the panel, as a point does", {
  skip_if_no_spatial()
  sets <- data.frame(vid = c("A", "B"), time = as.POSIXct(c("2020-05-01 06:00", "2020-05-02 06:00"), tz = "UTC"),
                     lon = c(10.02, 10.32), lat = c(56.5, 56.5), lon_end = c(10.06, 10.36), lat_end = c(56.51, 56.51))
  m <- og_tracks(track_pings(), effort = FALSE) |>
    og_segment(sets, lon_end = "lon_end", lat_end = "lat_end", name = "Sets", id = "sets")
  expect_true("sets" %in% vapply(m$config$time$layers, `[[`, "", "id"))
})

test_that("in the page (a bundle), the effort is the fleet's whatever the panel's vessel, a vessel or gear chosen in the sidebar", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  dir <- withr::local_tempdir()
  og_bundle(og_tracks(track_pings()), dir, overwrite = TRUE)
  b <- open_page(paste0(serve_dir(dir), "index.html?tv=B"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('cells') && !!document.getElementById('t-vessel').value")), 40))
  st <- function() page_eval(b, paste(
    "({ vessel: document.getElementById('t-vessel').value, vid: document.getElementById('cells_vid').value,",
    "   gear: document.getElementById('cells_gear').value, follow: document.getElementById('cells_follow') === null })"))
  set <- function(id, v) page_eval(b, sprintf("(() => { const s = document.getElementById('%s'); s.value = '%s'; s.dispatchEvent(new Event('change', { bubbles: true })); return true; })()", id, v))
  # the cells do not follow the panel's vessel (2026.12.07): all vessels, all gears, and no control for it
  expect_identical(st(), list(vessel = "B", vid = "", gear = "", follow = TRUE))
  set("t-vessel", "A")
  expect_identical(st(), list(vessel = "A", vid = "", gear = "", follow = TRUE))
  # a vessel chosen in the sidebar stays as the panel's changes
  set("cells_vid", "B")
  set("t-vessel", "B")
  expect_identical(st(), list(vessel = "B", vid = "B", gear = "", follow = TRUE))
})

test_that("in the page, og_tracks() opens dark: the base map, the time panel with it, a thin line, the band under the pings", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  dir <- withr::local_tempdir()
  og_bundle(og_tracks(track_pings(), effort = FALSE), dir, overwrite = TRUE)
  b <- open_page(paste0(serve_dir(dir), "index.html"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('og-time-line') && !!map.getLayer('pings-dot') && !!document.getElementById('t-vessel').value")), 40))
  look <- function() page_eval(b, paste(
    "({ base: document.querySelector('#bases input:checked').value, dark: document.body.classList.contains('base-dark'),",
    "   panel: getComputedStyle(document.getElementById('timep')).backgroundColor,",
    "   line: map.getPaintProperty('og-time-line', 'line-width'), casing: map.getPaintProperty('og-time-case', 'line-width'),",
    "   order: map.getStyle().layers.map(l => l.id).filter(i => /^(band|pings|og-time-line)/.test(i)).join(' '),",
    "   vessel: JSON.stringify(map.getFilter('pings-dot')).includes('\"vid\"') })"))
  v <- look()
  expect_identical(v$base, "dark")
  expect_true(v$dark)
  expect_identical(v$panel, "rgb(23, 24, 26)")
  expect_identical(c(v$line, v$casing), c(0.8, 1.8))
  # the band under the joining line, the pings over both
  expect_identical(v$order, "band-line og-time-line pings-dot")
  expect_true(v$vessel)
  # a light base map: the panel light again
  page_eval(b, "(() => { const r = document.querySelector('#bases input[value=\"light\"]'); r.checked = true; r.dispatchEvent(new Event('change', { bubbles: true })); return true; })()")
  expect_true(wait_until(function() identical(look()$panel, "rgb(255, 255, 255)"), 20))
  expect_false(look()$dark)
})

test_that("span_open: a vessel opens on its whole series, its first trip or its latest", {
  skip_if_no_spatial()
  open_on <- function(...) {
    v <- og_tracks(track_pings(), effort = FALSE, ...)$time$config$vessels[[1]]
    c(v$span, v$spans[[2]]$value, v$spans[[length(v$spans)]]$value)
  }
  w <- open_on()
  expect_identical(w[1], "all")
  f <- open_on(span_open = "first")
  expect_identical(f[1], f[2])
  l <- open_on(span_open = "last")
  expect_identical(l[1], l[3])
  expect_false(identical(f[1], l[1]))
  expect_error(og_tracks(track_pings(), span_open = "middle"), "should be one of")
  # no trips: the whole series, whatever is asked
  d <- track_pings()
  d$trip_id <- NULL
  expect_identical(og_tracks(d, effort = FALSE, span_open = "first")$time$config$vessels[[1]]$span, "all")
})

test_that("the group's select is called Vessel, and a source compared twice has its marks told apart", {
  skip_if_no_spatial()
  d <- track_pings()
  d$o1 <- d$behaviour
  d$o2 <- d$behaviour
  d$o1[5] <- NA
  d$o2[3] <- NA
  cf <- og_tracks(d, effort = FALSE, compare = list(c(mine = "behaviour", one = "o1"), c(mine = "behaviour", two = "o2")))$time$config
  expect_identical(cf$by_label, "Vessel")
  labs <- vapply(cf$marks, function(x) x$label, "")
  expect_true(all(c("mine only (against one)", "mine only (against two)") %in% labs))
  expect_false(anyDuplicated(labs) > 0)
  # one pair: the names as they were
  one <- og_tracks(d, effort = FALSE, compare = c(mine = "behaviour", one = "o1"))$time$config
  expect_true("mine only" %in% vapply(one$marks, function(x) x$label, ""))
})

test_that("speed_unit: the unit after the last step of the pings' legend", {
  skip_if_no_spatial()
  leg <- function(...) {
    ls <- og_tracks(track_pings(), effort = FALSE, ...)$config$layers
    p <- ls[[which(vapply(ls, function(l) identical(l$id, "pings"), NA))]]
    vapply(p$colour$options[[1]]$legend %||% p$legend, `[[`, "", "label")
  }
  expect_match(utils::tail(leg(speed_unit = "kn"), 1), " kn$")
  expect_false(grepl("kn$", utils::tail(leg(), 1)))
})

test_that("in the page, the time panel is taller under many lanes", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  h <- function(lanes) {
    dir <- withr::local_tempdir()
    d <- track_pings()
    for (k in seq_len(lanes)) d[[paste0("l", k)]] <- d$behaviour
    og_bundle(og_tracks(d, effort = FALSE, lanes = if (lanes) paste0("l", seq_len(lanes))), dir, overwrite = TRUE)
    b <- open_page(paste0(serve_dir(dir), "index.html"))
    expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('og-time-line') && !!document.getElementById('t-vessel').value")), 40))
    page_eval(b, "document.getElementById('timep').getBoundingClientRect().height")
  }
  expect_equal(h(6) - h(0), 6 * 24)
})

test_that("in the page, the vessel and the trip are chosen above the time and the layers; the joining line is among the layers", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  dir <- withr::local_tempdir()
  og_bundle(og_tracks(track_pings(), effort = FALSE), dir, overwrite = TRUE)
  b <- open_page(paste0(serve_dir(dir), "index.html"))
  expect_true(wait_until(function() isTRUE(page_eval(b, "typeof map !== 'undefined' && !!map.getLayer('og-time-line') && !!document.getElementById('t-vessel').value")), 40))
  v <- page_eval(b, paste(
    "(() => { const g = id => document.getElementById(id)?.closest('.group')?.id ?? null;",
    "  const kids = [...document.getElementById('groups').children].filter(e => !e.hidden).map(e => e.id);",
    "  const rows = [...document.getElementById('lyr-pings').parentElement.children].map(e => e.id);",
    "  return { first: kids[0], order: kids.join(' '), vessel: g('t-vessel'), span: g('t-span'), whole: g('t-whole'),",
    "           line: g('t-line'), pings: g('pings'), after: rows.indexOf('lyr-t-line') - rows.indexOf('lyr-pings') }; })()"))
  expect_identical(v$first, "g-pick")
  expect_identical(c(v$vessel, v$span), c("g-pick", "g-pick"))
  expect_identical(v$whole, "g-time")
  expect_identical(v$line, v$pings)
  expect_identical(v$after, 1L)
  expect_true(regexpr("g-pick", v$order) < regexpr("g-time", v$order))
})

test_that("in the page, the joining line has a switch, kept in the link", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  dir <- withr::local_tempdir()
  og_bundle(og_tracks(track_pings(), effort = FALSE), dir, overwrite = TRUE)
  url <- paste0(serve_dir(dir), "index.html")
  ready <- "typeof map !== 'undefined' && !!map.getLayer('og-time-line') && !!document.getElementById('t-vessel').value"
  look <- function(b) page_eval(b, paste(
    "({ box: document.getElementById('t-line')?.checked ?? null, link: location.search,",
    "   line: map.getLayoutProperty('og-time-line', 'visibility') ?? 'visible',",
    "   casing: map.getLayoutProperty('og-time-case', 'visibility') ?? 'visible' })"))
  b <- open_page(url)
  expect_true(wait_until(function() isTRUE(page_eval(b, ready)), 40))
  v <- look(b)
  expect_true(v$box)
  expect_identical(c(v$line, v$casing), c("visible", "visible"))
  expect_false(grepl("tline", v$link))
  page_eval(b, "(() => { document.getElementById('t-line').click(); return true; })()")
  expect_true(wait_until(function() grepl("tline=0", look(b)$link), 20))
  v <- look(b)
  expect_false(v$box)
  expect_identical(c(v$line, v$casing), c("none", "none"))
  # the link opens with the line off
  b2 <- open_page(paste0(url, "?tline=0"))
  expect_true(wait_until(function() isTRUE(page_eval(b2, ready)), 40))
  v <- look(b2)
  expect_false(v$box)
  expect_identical(c(v$line, v$casing), c("none", "none"))
})

test_that("compare: two columns as lanes, and marks where one has a ping the other has not, or gives it otherwise", {
  skip_if_no_spatial()
  d <- track_pings()
  # another method's trips: the first trip two pings later, B's none
  d$other_trip <- ifelse(d$vid == "B", NA, d$trip_id)
  d$other_trip[1:2] <- NA
  # an observer's activity: fishing two pings earlier on A's first trip
  d$observed <- d$behaviour
  d$observed[9:10] <- "Fishing"
  m <- og_tracks(d, compare = list(c(ramb = "trip_id", other = "other_trip"),
                                   c(rule = "behaviour", observer = "observed")), effort = FALSE)
  tp <- m$config$time
  expect_setequal(vapply(tp$lanes, `[[`, "", "label"), c("behaviour", "trip", "other", "observer"))
  # trips: B's and A's first two pings in ramb's alone, none in the other's alone (left out), the values of two id
  # systems not compared; activity: two pings given differently, none missing on either side
  expect_setequal(vapply(tp$marks, `[[`, "", "label"), c("ramb only", "rule ≠ observer"))
  expect_setequal(vapply(tp$marks, `[[`, "", "field"), c("og_cmp1a", "og_cmp2d"))
  expect_error(og_tracks(d, compare = c("trip_id", "nope")), "`compare` is two columns")
  expect_error(og_tracks(d, compare = "trip_id"), "`compare` is two columns")
})

test_that("the pings named, with no map, start one; something else in the map's place is refused", {
  skip_if_no_spatial()
  m <- og_tracks(data = track_pings(), effort = FALSE)
  expect_s3_class(m, "og_map")
  expect_identical(vapply(m$config$layers, `[[`, "", "id"), c("band", "pings"))
  expect_identical(vapply(m$config$time$vessels, `[[`, "", "value"), c("A", "B"))
  expect_error(og_tracks(track_pings(), data = track_pings()), "`map` is an og_map\\(\\); the pings go to `data`")
})

test_that("served: a vessel's id with a space or a plus reaches the effort's tiles and the panel's series", {
  skip_if_no_spatial()
  d <- track_pings()
  d$vid <- unname(c(A = "vessel 4", B = "A+B 7")[d$vid])
  m <- og_tracks(d)
  app <- .og_map_app(m)
  get <- function(path, q = "") app$call(list(REQUEST_METHOD = "GET", PATH_INFO = path, QUERY_STRING = q,
                                              HTTP_HOST = "localhost:8811"))
  z <- 9
  x <- floor((10.1 + 180) / 360 * 2^z)
  y <- floor((1 - log(tan(56.5 * pi / 180) + 1 / cos(56.5 * pi / 180)) / pi) / 2 * 2^z)
  tile <- function(q) get(sprintf("/tiles/cells/%d/%d/%d.pbf", z, x, y), q)
  # the page writes the tiles' query as a form does (URLSearchParams): a space as "+", a plus as "%2B"
  r <- tile("cells_vid=vessel+4")
  expect_identical(r$status, 200L)
  expect_gt(unname(mvt_count(r$body)["cells"]), 0)
  expect_identical(tile("cells_vid=vessel%204")$status, 200L)
  expect_identical(tile("cells_vid=A%2BB+7")$status, 200L)
  expect_identical(tile("cells_vid=vessel+5")$status, 400L)
  # the panel's series: the page's %20, and a form's "+"
  vs <- m$config$time$vessels
  span <- utils::URLencode(vs[[1]]$spans[[2]]$value, reserved = TRUE)
  expect_identical(get("/time", paste0("v=vessel%204&span=", span))$status, 200L)
  expect_identical(get("/time", paste0("v=vessel+4&span=", span))$status, 200L)
  expect_identical(get("/time", paste0("v=A%2BB%207&span=", utils::URLencode(vs[[2]]$spans[[2]]$value, reserved = TRUE)))$status, 200L)
})

test_that("in the page (served), the effort's tiles come for a vessel whose id has a space", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  d <- track_pings()
  d$vid <- unname(c(A = "vessel 4", B = "vessel 7")[d$vid])
  url <- og_serve(og_tracks(d), open = FALSE, wait = FALSE)
  withr::defer(og_stop(as.integer(sub(".*:([0-9]+)/$", "\\1", url))))
  b <- open_page(paste0(url, "?tv=vessel%204&cells_vid=vessel%204"))
  # the vessel chosen in the address: the page asks for its cells as a form writes it (cells_vid=vessel+4); refused,
  # it draws none (its status says so only until the next reload of the tiles)
  drawn <- function() isTRUE(page_eval(b, paste(
    "typeof map !== 'undefined' && !!map.getSource('cells') && map.getSource('cells').tiles[0].includes('cells_vid=vessel+4')",
    "&& map.areTilesLoaded() && map.queryRenderedFeatures({ layers: ['cells'] }).length > 0")))
  expect_true(wait_until(drawn, 40))
  expect_identical(page_eval(b, "document.getElementById('cells_vid').value"), "vessel 4")
})

test_that("og_tracks(): the pings are 6 px across at the least by default, and `ping_size` sets the bounds", {
  skip_if_no_spatial()
  radius <- function(m) {
    r <- unlist(m$config$layers[[3]]$style[[1]]$paint[["circle-radius"]])
    v <- suppressWarnings(as.numeric(r)); v <- v[!is.na(v)]
    v[c(length(v) - 2, length(v))] # the radius at the least and at the most
  }
  expect_equal(radius(og_tracks(track_pings())), c(3, 8))
  expect_equal(radius(og_tracks(track_pings(), ping_size = c(8, 20))), c(4, 10))
  expect_error(og_tracks(track_pings(), ping_size = c(10, 5)), "least first")
})

test_that("in the page, the pings' size is set with a slider under Pings, kept in the link", {
  skip_if_no_spatial()
  skip_if_no_chrome()
  m <- og_tracks(track_pings(), effort = FALSE)
  expect_identical(m$config$layers[[length(m$config$layers)]]$resize$value, 1)
  # kept as a layer is added after
  m2 <- og_point(m, data.frame(lon = -20, lat = 64), name = "More", id = "more")
  expect_identical(Filter(function(l) l$id == "pings", m2$config$layers)[[1]]$resize$value, 1)
  sid <- m$config$layers[[length(m$config$layers)]]$style[[1]]$id
  dir <- withr::local_tempdir()
  og_bundle(m, dir, overwrite = TRUE)
  url <- paste0(serve_dir(dir), "index.html")
  ready <- "typeof map !== 'undefined' && !!map.getLayer('pings-dot') && !!document.getElementById('pings-size')"
  # the radius at the least and at the most of the zoom's stops, and the link
  look <- function(b) page_eval(b, paste(
    "(() => { const r = map.getPaintProperty('pings-dot', 'circle-radius');",
    "  return { lo: r[4], hi: r[r.length - 1], link: location.search,",
    "           group: document.getElementById('pings-size').closest('.layer').id }; })()"))
  b <- open_page(url)
  expect_true(wait_until(function() isTRUE(page_eval(b, ready)), 40))
  v0 <- look(b)
  expect_identical(v0$group, "lyr-pings")
  expect_false(grepl("pings_size", v0$link))
  page_eval(b, paste(
    "(() => { const el = document.getElementById('pings-size'); el.value = '2';",
    "  el.dispatchEvent(new Event('input')); return true; })()"))
  expect_true(wait_until(function() grepl("pings_size=2", look(b)$link), 20))
  v <- look(b)
  expect_equal(c(v$lo, v$hi), 2 * c(v0$lo, v0$hi))
  # the link opens at that size
  b2 <- open_page(paste0(url, v$link))
  expect_true(wait_until(function() isTRUE(page_eval(b2, ready)), 40))
  expect_equal(look(b2)$lo, 2 * v0$lo)
})

test_that("og_tracks(): times with a time zone (a CSV's '...Z', read by DuckDB) are taken as plain UTC", {
  skip_if_no_spatial()
  con <- DBI::dbConnect(duckdb::duckdb())
  withr::defer(DBI::dbDisconnect(con, shutdown = TRUE))
  p <- track_pings()
  DBI::dbWriteTable(con, "p0", p)
  DBI::dbExecute(con, "CREATE TABLE p AS SELECT * REPLACE (time::TIMESTAMPTZ AS time) FROM p0")
  x <- dplyr::tbl(con, "p")
  expect_identical(DBI::dbGetQuery(con, "SELECT typeof(time) t FROM p LIMIT 1")$t, "TIMESTAMP WITH TIME ZONE")
  y <- .og_as_lazy(x, con)
  expect_identical(DBI::dbGetQuery(con, sprintf("SELECT typeof(time) t FROM (%s) LIMIT 1", .og_sql(y)))$t, "TIMESTAMP")
  expect_equal(dplyr::pull(y, time), p$time)
  m <- og_tracks(x, effort = FALSE)
  expect_identical(vapply(m$config$time$vessels, `[[`, "", "value"), c("A", "B"))
})

test_that("og_tracks(): the pings are `data`, as in the layer functions", {
  skip_if_no_spatial()
  ids <- function(m) vapply(m$config$time$vessels, `[[`, "", "value")
  expect_identical(ids(og_tracks(data = track_pings(), effort = FALSE)), c("A", "B"))
  expect_identical(ids(og_tracks(og_map(), data = track_pings(), effort = FALSE)), c("A", "B"))
  expect_identical(ids(og_tracks(og_map(), track_pings(), effort = FALSE)), c("A", "B"))
})

test_that("the effort's cells: 0.05, 0.01, 0.005 and 0.001 degrees by default, opening on 0.01; the sizes given, rectangles too", {
  skip_if_no_spatial()
  px <- function(m) {
    f <- m$layers$cells$config$filters
    f[[which(vapply(f, function(x) identical(x$label, "Cells"), NA))]]
  }
  m <- og_tracks(track_pings())
  f <- px(m)
  # squares in degrees
  expect_identical(vapply(f$options, `[[`, "", "value"), c("s0.05", "s0.01", "s0.005", "s0.001", "z"))
  expect_match(f$options[[1]]$label, "c-square")
  expect_identical(m$layers$cells$config$start$cells_px, "s0.01")
  expect_false(any(grepl("pixel|finer|coarser", vapply(f$options, `[[`, "", "label"))))
  # og_cells()'s `aspect` through `...`: a size is a cell's height, its width twice that
  m2 <- og_tracks(track_pings(), aspect = 2)
  expect_identical(vapply(px(m2)$options, `[[`, "", "value"), c("r0.1x0.05", "r0.02x0.01", "r0.01x0.005", "r0.002x0.001", "z"))
  expect_identical(m2$layers$cells$config$start$cells_px, "r0.02x0.01")
  # the sizes given, in their order; the one it opens on
  m <- og_tracks(track_pings(), sizes = c(0.02, 0.01), cell = 0.01)
  expect_identical(vapply(px(m)$options, `[[`, "", "value"), c("s0.02", "s0.01", "z"))
  expect_identical(m$layers$cells$config$start$cells_px, "s0.01")
  # cells given by both their sides, drawn as given, summed in cells both are a whole number of
  m <- og_tracks(track_pings(), sizes = list(c(0.01, 0.005), c(0.001, 0.0005)))
  expect_identical(vapply(px(m)$options, `[[`, "", "value"), c("r0.01x0.005", "r0.001x0.0005", "z"))
  expect_identical(m$layers$cells$config$start$cells_px, "r0.01x0.005")
  # opened on the size following the zoom
  expect_identical(og_tracks(track_pings(), cell = "zoom")$layers$cells$config$start$cells_px, "z")
  expect_error(og_tracks(track_pings(), cell = "pixel"), "`cell` is one of `sizes`, or \"zoom\"")
  # the hours are per km², with no other choice
  expect_null(og_tracks(track_pings())$layers$cells$config$per)
})
