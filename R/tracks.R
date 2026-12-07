# tracks.R — vessel tracks as one layer function: og_tracks() draws pings (ramb's columns, or upper-case ones) as
# a track and its pings, a time panel of speed under the map (a vessel, then a trip), and the fishing effort by cell,
# every vessel's or one chosen in the sidebar. A quick look at each step of a track's processing: trips, fishing, gear,
# effort. Built on og_path(), og_point(), og_time() and og_cells().

#' Vessel tracks: the track, a time panel of speed, trips, and the effort by cell
#'
#' `og_tracks()` draws vessel tracks, a row a ping, for a look at what a track's processing made of them: a time panel
#' under the map with a vessel's speed over time and lanes of what it was doing and of its trips (a vessel chosen
#' there, then one of its trips), the map showing the path and pings of the window shown on the chart, the pings
#' coloured by speed, the slowest the lightest, or by what the vessel was doing, and slow or fast pings on top (*On
#' top*); a band under the stretches where it was fishing, hauling or setting; and the fishing effort by cell, summed
#' from the fishing pings' hours: the whole fleet's, or a vessel's or a gear's chosen in the sidebar ([og_cells()]).
#'
#' The map opens on a dark base map, and the colours are chosen for it. A slow ping is what a reader looks for, so
#' the speed runs from a pale yellow (slow) through orange and red to a purple (fast), every colour lighter than the
#' ground. The effort's cells are a quiet green, dim where little and pale where much. A band is a muted teal (fishing, hauling) or violet (setting), darker than any ping on it: it says what a
#' stretch is, and the pings keep their own colour. The lanes take the bands' colours, so a teal stretch of a lane is
#' the teal band on the map. Given a map of one's own (`map`), its base maps are kept.
#'
#' The columns are found by their names: ramb's (`vid`, `time`, `lon`, `lat`, `speed`, `voyage_key` or `trip_id`,
#' `gear`, `hours`, and `behaviour` or `activity`) or upper-case ones (`VESSEL_ID`, `DATE_TIME`, `LONGITUDE`, `LATITUDE`, `SPEED`,
#' `TRIP_ID`, `ACTIVITY`, `GEAR`), or given.
#'
#' @param map A map the pipe makes ([og_map()]), or the pings, which start one.
#' @param data The pings: a data frame, a lazy DuckDB table, or a parquet file's path; given here with no map, they
#'   start one, as in the map's place.
#' @param vessel,time,lon,lat,speed,activity,trip,gear,hours The columns, as strings, where their names are not found:
#'   the vessel, the time, the position, the speed (more than one: the first shown, the others ticked on in the panel;
#'   the first the pings' colour), what the vessel was doing (a lane, and the pings' other colour), its trip (chosen in the panel, a trip at a time), its
#'   gear, and the hours each ping stands for (the effort's).
#' @param lanes More lanes under the panel's chart, columns as strings (`c(observed = "ACTIVITY_L1")`): another
#'   method's trips, an observer's activity, ...
#' @param marks Columns that mark pings, as [og_time()]'s `marks`.
#' @param compare Two columns to hold against each other, as strings, named for their sources (`c(ramb = "trip_id",
#'   other = "TRIP_ID")`), or a list of such pairs: two methods' trips, an inferred activity against an observer's.
#'   Each is a lane, and the panel marks, each a row of its own, the pings that one has and the other has not (in a
#'   trip by one method alone), and, where the two share their values (`"fishing"` in both), the pings they give
#'   differently.
#' @param band Whether the stretches of `activity` that are fishing, hauling or setting (values beginning "fish",
#'   "haul" or "set", any case) have a band under the track. `TRUE` by default; there is none without `activity`.
#' @param fishing The values of `activity` that are fishing, for the effort: by default those beginning "fish" (any
#'   case), or `TRUE` in a logical column.
#' @param effort The effort by cell: `TRUE`, summed from the fishing pings' `hours` by vessel, gear and year, and
#'   drawn at the sizes of `sizes` (the page's *Cells*); `FALSE`, none; or a table of cells for [og_cells()].
#' @param sizes The effort's cell sizes in degrees that the page offers, in the order given: by default 0.05, 0.01,
#'   0.005 and 0.001; `c(0.02, 0.01)` for others. A number is a square's side. A list also holds cells given by both
#'   sides, width and height: `list(c(0.02, 0.01), 0.01)`.
#' @param cell The effort's cell size when the page opens: one of `sizes`, or `"zoom"`, a size following the zoom
#'   (see [og_cells()]); by default 0.01 of the default sizes, the first of sizes given.
#' @param span_open With `trip`, what a vessel opens on: `"whole"`, its whole series (the default), `"first"`, its
#'   first trip, or `"last"`, its latest; as [og_time()]'s.
#' @param speed_unit The speed's unit (`"kn"`), shown after the last step of the pings' legend and in their popup:
#'   by default the column's own, where the data give one.
#' @param ping_size The pings' diameter in pixels: two numbers, the least and the most, a size that follows the zoom
#'   (6 to 16 by default; the least where the pings stop lying on one another, growing as a size on the ground would),
#'   or one, a size that stays.
#' @param time_label The clock the times are on, shown beside them in the panel ("UTC" by default; "as written" for a
#'   file whose zone is not known).
#' @param title The page's title.
#' @param ... More for [og_cells()]: `palette` (on a dark map `"moss"` by default, dim to pale), `aspect` (how many times
#'   as wide in degrees as high a cell is: 2 is about square on the ground from 45 to 69 degrees north), `opacity`, ...
#' @return The map.
#' @seealso [og_time()], [og_cells()]; ramb, which makes trips, fishing and hours of a track.
#' @export
#' @examples
#' \donttest{
#' # the Danish small-scale vessels' tracks, as they come: behaviour, gear, no trips or hours
#' og_example("dansk") |>
#'   dplyr::filter(vessel_id %in% c("EX_1", "EX_12")) |>
#'   og_tracks(effort = FALSE)
#' }
og_tracks <- function(
  map = NULL, data = NULL,
  vessel = NULL, time = NULL, lon = NULL, lat = NULL, speed = NULL, activity = NULL, trip = NULL, gear = NULL,
  hours = NULL, lanes = NULL, marks = NULL, compare = NULL, band = TRUE, fishing = NULL, effort = TRUE, sizes = c(0.05, 0.01, 0.005, 0.001), cell = NULL,
  span_open = c("whole", "first", "last"), speed_unit = NULL, ping_size = c(6, 16), time_label = "UTC", title = "Tracks",
  ...
) {
  pings <- data
  span_open <- match.arg(span_open)
  if (!is.numeric(ping_size) || !length(ping_size) %in% 1:2 || anyNA(ping_size) || any(ping_size <= 0) ||
      (length(ping_size) == 2 && ping_size[1] > ping_size[2])) {
    stop("og_tracks(): `ping_size` is a diameter in pixels, or two, the least and the most, the least first.", call. = FALSE)
  }
  if (!inherits(map, "og_map")) {
    # the pings as the first argument, or by name with no map; anything else in the map's place is refused
    if (!is.null(map) && !is.null(pings)) {
      stop("og_tracks(): `map` is an og_map(); the pings go to `data`.", call. = FALSE)
    }
    if (is.null(pings)) pings <- map
    map <- NULL
  }
  if (is.character(pings) && length(pings) == 1) pings <- .og_data(pings)
  if (!is.data.frame(pings) && !inherits(pings, "tbl_lazy")) {
    stop("og_tracks(): the pings are a data frame, a lazy table or a parquet file's path.", call. = FALSE)
  }
  cols <- colnames(pings)
  find <- function(given, usual, what, need = TRUE) {
    if (!is.null(given)) {
      if (!is.character(given) || !all(given %in% cols)) {
        stop(sprintf("og_tracks(): `%s` names columns of the pings: %s.", what, paste(setdiff(given, cols), collapse = ", ")),
             call. = FALSE)
      }
      return(given)
    }
    hit <- intersect(usual, cols)[1]
    if (is.na(hit)) {
      if (need) stop(sprintf("og_tracks(): the pings have no %s: give its column, `%s`.", what, what), call. = FALSE)
      return(NULL)
    }
    hit
  }
  vessel <- find(vessel, c("vid", "vessel_id", "VESSEL_ID", "vessel", "mmsi"), "vessel")
  time <- find(time, c("time", "time_stamp", "DATE_TIME", "timestamp"), "time")
  lon <- find(lon, c("lon", "LONGITUDE", "longitude"), "lon")
  lat <- find(lat, c("lat", "LATITUDE", "latitude"), "lat")
  speed <- find(speed, c("speed", "SPEED", "speed_kn"), "speed")
  activity <- find(activity, c("behaviour", "activity", "ACTIVITY", "fishing", "state"), "activity", need = FALSE)
  trip <- find(trip, c("voyage_key", "trip_key", "trip_id", "TRIP_ID", "trip"), "trip", need = FALSE)
  gear <- find(gear, c("gear", "GEAR", "gid", "gear_code"), "gear", need = FALSE)
  hours <- find(hours, c("hours", "HOURS"), "hours", need = FALSE)
  if (!is.null(lanes) && (!is.character(lanes) || !all(lanes %in% cols))) {
    stop("og_tracks(): `lanes` names columns of the pings, as strings.", call. = FALSE)
  }

  # the pings with the names the layer functions look for, a trip known by its vessel too where its key is not its
  # own (a vessel's trips numbered from 1): ramb's `voyage_key` ("EX_1:2018:1") carries its vessel and year
  sym <- rlang::sym
  x <- dplyr::rename(pings, vid = !!sym(vessel), time = !!sym(time), lon = !!sym(lon), lat = !!sym(lat))
  if (!is.null(trip)) {
    own <- trip %in% c("voyage_key", "trip_key")
    x <- dplyr::mutate(x, og_trip = dplyr::if_else(
      is.na(!!sym(trip)), NA_character_,
      !!(if (own) rlang::expr(as.character(!!sym(trip))) else rlang::expr(paste(as.character(!!sym("vid")), as.character(!!sym(trip)))))
    ))
  }
  # where two columns disagree (two methods' trips, an inferred activity against an observer's): a row of marks for
  # the pings one has and the other has not, and, where the two share their values, for those they give differently
  cmp_marks <- character()
  cmp_lanes <- character()
  cmp_other <- character()
  pairs <- if (is.null(compare)) list() else if (is.list(compare)) compare else list(compare)
  for (i in seq_along(pairs)) {
    pr <- pairs[[i]]
    if (!is.character(pr) || length(pr) != 2 || !all(pr %in% colnames(x))) {
      stop("og_tracks(): `compare` is two columns of the pings, as strings (`c(ramb = \"trip_id\", other = \"TRIP_ID\")`), or a list of such pairs.",
           call. = FALSE)
    }
    lab <- if (!is.null(names(pr)) && all(nzchar(names(pr)))) names(pr) else unname(pr)
    a <- sym(pr[1])
    b <- sym(pr[2])
    vals <- function(cn) stats::na.omit(as.character(dplyr::pull(dplyr::distinct(dplyr::select(x, dplyr::all_of(cn))))))
    shared <- length(intersect(vals(pr[1]), vals(pr[2]))) > 0
    k <- paste0("og_cmp", i, c("a", "b", "d"))
    x <- dplyr::mutate(x, !!!stats::setNames(list(
      rlang::expr(dplyr::if_else(!is.na(!!a) & is.na(!!b), "only", NA_character_)),
      rlang::expr(dplyr::if_else(is.na(!!a) & !is.na(!!b), "only", NA_character_)),
      if (shared) {
        rlang::expr(dplyr::if_else(!is.na(!!a) & !is.na(!!b) & as.character(!!a) != as.character(!!b), "differs",
                                   NA_character_))
      } else {
        NA_character_
      }
    ), k))
    keep <- if (is.data.frame(x)) vapply(k, function(cn) any(!is.na(x[[cn]])), NA) else c(TRUE, TRUE, shared)
    cmp_marks <- c(cmp_marks, stats::setNames(k, c(paste(lab[1], "only"), paste(lab[2], "only"),
                                                   paste(lab[1], "\u2260", lab[2])))[keep])
    cmp_other <- c(cmp_other, c(lab[2], lab[1], NA)[keep])
    cmp_lanes <- c(cmp_lanes, stats::setNames(pr, lab)[!pr %in% c(activity, trip, lanes)])
  }
  # a source held against two others: its marks say against which
  twice <- names(cmp_marks) %in% names(cmp_marks)[duplicated(names(cmp_marks))]
  names(cmp_marks)[twice] <- sprintf("%s (against %s)", names(cmp_marks)[twice], cmp_other[twice])
  marks <- c(if (!is.null(marks)) if (is.null(names(marks))) stats::setNames(marks, marks) else marks, cmp_marks)
  if (!length(marks)) marks <- NULL
  popup <- unique(c("vid", "time", speed, activity, trip, gear, unlist(pairs)))
  # the time panel first: it draws the chosen vessel's span (its path) itself, and the pings added after it carry its
  # vessel, so they show that vessel and span alone, on the path; the panel's own points would be the same rows. A path
  # of each vessel's whole series, as a layer of its own, ran over every span's ends and was drawn whole: on a year of a
  # vessel, a tangle over the trip chosen
  ln <- c(if (!is.null(activity)) stats::setNames(activity, activity), if (!is.null(trip)) c(trip = "og_trip"),
          if (!is.null(lanes)) if (is.null(names(lanes))) stats::setNames(lanes, lanes) else lanes, cmp_lanes)
  # the values of the lanes that are a class (fishing, hauling, setting, or none of them), each its colour in every
  # lane; a value that is no class (a trip, a gear) keeps the panel's own
  vals <- function(cn) stats::na.omit(as.character(dplyr::pull(dplyr::distinct(dplyr::select(x, dplyr::all_of(cn))))))
  lane_vals <- unique(unlist(lapply(setdiff(unname(ln), "og_trip"), vals)))
  lane_pal <- .og_track_class(lane_vals, "lane")
  lane_pal <- stats::setNames(lane_pal, lane_vals)[!is.na(lane_pal)]
  panel <- function(m, data = NULL) {
    og_time(m, col = !!speed, lanes = if (length(ln)) as.list(ln), marks = !!marks, data = data,
            lane_palette = if (length(lane_pal)) lane_pal,
            time = "time", by = !!sym("vid"),
            span = if (!is.null(trip)) c(trip = "og_trip"), span_open = span_open, time_label = time_label, title = title,
            by_label = "Vessel", dots = FALSE)
  }
  # the effort's colours on a dark map (the one made here, or a map given whose first base map is dark): `moss`, dim
  # to pale, unless `palette` is given; magma and the others end dark, and their highest cells are lost on it
  on_dark <- .og_map_dark(map)
  more <- list(...)
  if (on_dark && is.null(more$palette)) more$palette <- "moss"
  effort_cells <- function(m, d, ...) do.call(og_cells, c(list(m, d, name = "Fishing effort", ...), more))
  # with no map given, one that opens on the dark base map, which the colours here are chosen for
  if (is.null(map)) {
    bases <- og_basemaps()
    is_dark <- vapply(bases, function(b) identical(b$id, "dark"), NA)
    map <- og_map(title = title, basemaps = c(bases[is_dark], bases[!is_dark]))
  }
  m <- panel(map, x)

  # the effort by cell: the fishing pings' hours, by vessel, gear and year
  if (is.data.frame(effort) || inherits(effort, "tbl_lazy") || (is.character(effort) && length(effort) == 1)) {
    m <- effort_cells(m, effort)
  } else if (isTRUE(effort)) {
    if (is.null(hours) || is.null(activity)) {
      stop("og_tracks(): the effort is summed from the fishing pings' hours: the pings need `activity` and `hours` (ramb's rb_add_effort() gives them), or `effort = FALSE`.",
           call. = FALSE)
    }
    is_fishing <- if (!is.null(fishing)) {
      rlang::expr(!!sym(activity) %in% !!fishing)
    } else {
      rlang::expr(grepl("^fish", tolower(as.character(!!sym(activity)))))
    }
    if (inherits(x, "tbl_lazy")) x_eff <- dplyr::collect(x) else x_eff <- x
    v <- x_eff[[activity]]
    keep <- if (is.logical(v) && is.null(fishing)) v %in% TRUE else rlang::eval_tidy(is_fishing, x_eff)
    own_sizes <- !missing(sizes)
    sizes <- if (is.list(sizes)) sizes else as.list(sizes)
    ok <- length(sizes) && all(vapply(sizes, function(d) is.numeric(d) && length(d) %in% 1:2 && !anyNA(d) && all(d > 0), NA))
    k <- if (ok) unlist(sizes) / 1e-4
    if (!ok || any(abs(k - round(k)) > 1e-6)) {
      stop("og_tracks(): `sizes` are the effort's cell sizes in degrees, each a square's side or a rectangle's width and ",
           "height, no finer than 0.0001: c(0.05, 0.01, 0.005, 0.001), or list(c(0.01, 0.005), c(0.002, 0.001)).", call. = FALSE)
    }
    if (is.null(cell)) cell <- if (own_sizes) sizes[[1]] else 0.01
    if (!identical(cell, "zoom") &&
          (!is.numeric(cell) || !any(vapply(sizes, function(d) length(d) == length(cell) && isTRUE(all.equal(d, cell)), NA)))) {
      stop("og_tracks(): `cell` is one of `sizes`, or \"zoom\" (following the zoom): the size the effort opens at.", call. = FALSE)
    }
    # summed once, in cells of the largest step every size is a whole number of
    gcd <- function(a, b) if (b == 0) a else gcd(b, a %% b)
    step <- Reduce(gcd, as.integer(round(k))) * 1e-4
    e <- x_eff[keep & !is.na(x_eff[[hours]]) & !is.na(x_eff$lon) & !is.na(x_eff$lat), , drop = FALSE]
    cells <- data.frame(
      ix = floor(e$lon / step), iy = floor(e$lat / step), vid = as.character(e$vid),
      gear = if (!is.null(gear)) dplyr::coalesce(as.character(e[[gear]]), "unknown") else "all",
      year = as.integer(format(e$time, "%Y")), hours = as.numeric(e[[hours]]), stringsAsFactors = FALSE
    )
    if (is.null(gear)) cells$gear <- NULL
    if (!nrow(cells)) {
      message("og_tracks(): no fishing pings with hours: no effort drawn.")
    } else {
      cells <- dplyr::summarise(dplyr::group_by(cells, dplyr::across(-"hours")), hours = sum(hours), n = dplyr::n(),
                                .groups = "drop")
      more$sizes <- sizes
      more$cell <- cell
      more$unit <- step
      m <- effort_cells(m, cells, labels = c(vid = "Vessel", gear = "Gear", year = "Years", hours = "Hours", n = "Pings"))
    }
  } else if (!isFALSE(effort)) {
    stop("og_tracks(): `effort` is TRUE, FALSE or a table of cells.", call. = FALSE)
  }

  # a band under the stretches of a class: each run of pings of one value a wide line in the class's colour, under
  # the pings and the line that joins them (the maintainer, 2026-12-01: "the 'haul' band as a background ... then the
  # points colored by speed or whatever on top"). It carries the panel's vessel and time, so it shows the window's
  # stretches. A run of one ping has no line, so no band
  if (isTRUE(band) && !is.null(activity)) {
    act <- vals(activity)
    band_pal <- .og_track_class(act, "band")
    band_pal <- stats::setNames(band_pal, act)[!is.na(band_pal)]
    if (length(band_pal)) {
      runs <- dplyr::transmute(x, vid = as.character(!!sym("vid")), time = !!sym("time"), lon = !!sym("lon"),
                               lat = !!sym("lat"), og_band = as.character(!!sym(activity)))
      runs <- if (inherits(runs, "tbl_lazy")) dbplyr::window_order(runs, !!sym("vid"), !!sym("time")) else
        dplyr::arrange(runs, !!sym("vid"), !!sym("time"))
      runs <- dplyr::mutate(dplyr::group_by(runs, !!sym("vid")), og_new = dplyr::if_else(
        dplyr::coalesce(!!sym("og_band"), "") != dplyr::coalesce(dplyr::lag(!!sym("og_band")), ""), 1L, 0L))
      runs <- dplyr::mutate(runs, og_run = cumsum(!!sym("og_new")))
      runs <- dplyr::filter(dplyr::select(dplyr::ungroup(runs), -"og_new"), !!sym("og_band") %in% !!names(band_pal))
      if (inherits(runs, "tbl_lazy")) runs <- dplyr::compute(runs)
      m <- og_path(m, data = runs, group = c(!!sym("vid"), !!sym("og_run")), time = !!sym("time"), max_gap_s = 3600,
                   colour = !!sym("og_band"), palette = band_pal, opacity = 0.7, popup = FALSE,
                   name = "Stretches", id = "band",
                   info = "A band under each stretch of pings with this label. The pings on it keep their own colour.",
                   "line-width" = list("interpolate", list("linear"), list("zoom"), 9, 4, 13, 12, 16, 22))
    }
  }

  # the pings coloured by speed, the slowest the lightest (the maintainer, 2026-11-22: "the device speed should be the
  # default colour of pings"; 2026-12-01, of Inferno, black the slowest: "not nice on a black background"), or by what
  # the vessel was doing, chosen in the page: a class in its colour, any other value in Okabe-Ito's
  pal <- stats::setNames(list(.og_track_speed), speed[1])
  if (!is.null(activity)) {
    act <- vals(activity)
    cls <- .og_track_class(act, "point")
    rest <- setdiff(.og_okabe_ito, c("#000000", cls))
    cls[is.na(cls)] <- rep_len(rest, sum(is.na(cls)))
    pal[[activity]] <- stats::setNames(cls, act)
  }
  og_point(m, data = x,
           colour = !!(if (!is.null(activity)) rlang::expr(c(!!sym(speed[1]), !!sym(activity))) else sym(speed[1])),
           palette = pal, size = !!ping_size, popup = !!popup, name = "Pings",
           units = if (!is.null(speed_unit)) stats::setNames(rep(speed_unit, length(speed)), speed)) |>
    .og_track_resize("pings")
}

# A slider in the page under a point layer, its size times 0.5 to 3 (the maintainer, 2026-12-02: the pings' least
# size set by the reader too, not only by `ping_size`)
.og_track_resize <- function(m, id) {
  r <- list(value = 1, min = 0.5, max = 3, step = 0.25)
  # in the layer's own config too, and in the map's state, from which the map is made again as a layer is added after
  m$layers[[id]]$config$resize <- r
  q <- attr(m, "quick")
  if (!is.null(q)) {
    j <- which(vapply(q$layers, function(l) identical(l$config$id, id), NA))
    q$layers[[j]]$config$resize <- r
    attr(m, "quick") <- q
  }
  i <- which(vapply(m$config$layers, function(l) identical(l$id, id), NA))
  m$config$layers[[i]]$resize <- r
  m
}

# The speed's colours on a dark ground, slow to fast: a pale yellow, through orange and red, to a purple
.og_track_speed <- c("#FCFFA4", "#FBD54A", "#FAA51A", "#F3771F", "#E2543B", "#C73D63", "#A12F7E", "#7F2A8C", "#6B2A9A")

# A class's colour by its value, NA for a value that is no class: fishing or hauling, setting, and the rest ("not
# fishing", "other", none). As a point, light and warm on the dark map and on a band; as a band, cool, muted and
# darker than any point, the rest having none; as a lane, the band's, the rest a grey a shade off the panel's dark
.og_track_class <- function(values, what = c("point", "band", "lane")) {
  what <- match.arg(what)
  v <- tolower(as.character(values))
  kind <- ifelse(grepl("^(not|non|no|other|steam|transit)", v), "rest",
                 ifelse(grepl("^set", v), "setting", ifelse(grepl("^(fish|haul)", v), "haul", NA_character_)))
  pal <- switch(what,
    point = c(haul = "#FBD54A", setting = "#F08ACB", rest = "#8B93A1"),
    band = c(haul = "#1F7A99", setting = "#7A5CC2"),
    lane = c(haul = "#1F7A99", setting = "#7A5CC2", rest = "#33383F")
  )
  unname(pal[as.character(kind)])
}
