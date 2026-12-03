# AEM 6850, session 27 (Google Earth Engine). The 39 golf-course outlines, from OpenStreetMap
# Tool (instructor prep) - turns the raw OpenStreetMap pull of golf courses in the Las Vegas valley into one
# outline per club, and logs what happened to each raw element
# Reads: data/osm_golf_raw.json (Overpass "out geom", pulled 2026-12-01 04:11 UTC by tools/fetch_osm.sh, 52 elements)
# Writes: data_clean/golf_courses.gpkg (39 outlines: course_id, name, status, osm_type, osm_id, acres),
#         data_clean/cleaning_log.csv (one row per raw element: kept, merged or dropped, and why)
# Open 27-satellite-gee.Rproj first, so R starts in the project folder; then
#   source("tools/clean_courses.R")
# It needs no network. The outlines were then uploaded to Earth Engine by hand as the table
# projects/landsat-et-extraction/assets/lv_golf_courses (fields course_id, name, status, acres).
# Takes about 10 seconds.

# 1). Preliminary ----
# Clean up workspace and load or install necessary packages if necessary
  rm(list = ls())
  want <- c("sf", "jsonlite")
  need <- want[!(want %in% installed.packages()[,"Package"])]
  if (length(need)) install.packages(need)
  lapply(want, function(i) require(i, character.only=TRUE))
  rm(want, need)
  options(width = 100)
  sf_use_s2(FALSE)                         # all geometry work is planar, in an equal-area projection
  misc <- list()
  misc$raw      <- "data/osm_golf_raw.json"
  misc$out      <- "data_clean/golf_courses.gpkg"
  misc$log      <- "data_clean/cleaning_log.csv"
  misc$albers   <- 5070                    # CONUS Albers equal-area (EPSG:5070)
  misc$m2_acre  <- 4046.8564224            # square metres in one acre
  misc$min_acre <- 40                      # an element below this size is not a course on its own

# 2). Read the Overpass result ----
  raw <- fromJSON(misc$raw, simplifyVector = FALSE)
  els <- raw$elements
  key <- function(type, id) paste(type, format(id, scientific = FALSE))
  names(els) <- sapply(els, function(e) key(e$type, e$id))
  tag <- function(e, k) if (is.null(e$tags[[k]])) NA_character_ else e$tags[[k]]
  length(els)                              # 52 elements: 21 ways and 31 relations

# 3). One polygon per OpenStreetMap element ----
  # A way's node list as a line in longitude and latitude (EPSG:4326)
  line_of <- function(g) st_linestring(cbind(sapply(g, `[[`, "lon"), sapply(g, `[[`, "lat")))
  # Close a set of lines into the area they enclose. The lines are unioned first, so several open ways
  # that together form one ring are joined.
  area_of_lines <- function(lines) {
    if (length(lines) == 0) return(st_sfc(crs = misc$albers))
    u <- st_union(st_transform(st_sfc(lines, crs = 4326), misc$albers))
    st_union(st_collection_extract(st_polygonize(u), "POLYGON"))
  }
  # A multipolygon relation: every way member that is not "inner" counts as outer (some members carry an
  # empty role). Inner rings are cut out.
  build_multipolygon <- function(e) {
    ways  <- Filter(function(m) m$type == "way" && length(m$geometry) > 1, e$members)
    role  <- sapply(ways, function(m) if (is.null(m$role)) "" else m$role)
    outer <- area_of_lines(lapply(ways[role != "inner"], function(m) line_of(m$geometry)))
    inner <- area_of_lines(lapply(ways[role == "inner"], function(m) line_of(m$geometry)))
    if (length(inner) == 0) return(outer)
    st_difference(outer, inner)
  }
  # A site relation groups other elements. Its member ways carry geometry; its member relations do not,
  # so they are looked up among the polygons already built.
  build_site <- function(e, built) {
    parts <- list()
    for (m in e$members) {
      k <- key(m$type, m$ref)
      if (m$type == "way" && length(m$geometry) > 1) {
        parts[[k]] <- area_of_lines(list(line_of(m$geometry)))
      } else if (!is.null(built[[k]])) {
        parts[[k]] <- built[[k]]
      } else {
        message("  site ", e$id, ": member ", k, " is not in the pull, skipped")
      }
    }
    st_union(do.call(c, parts))
  }
  # Any result as one valid MULTIPOLYGON
  tidy <- function(g) {
    g <- st_make_valid(g)
    if (any(st_geometry_type(g) == "GEOMETRYCOLLECTION")) g <- st_collection_extract(g, "POLYGON")
    st_cast(st_union(g), "MULTIPOLYGON")
  }
  # Ways and multipolygons first, then sites (which reuse other elements)
  built <- list()
  for (k in names(els)) {
    e <- els[[k]]
    if (e$type == "way") {
      built[[k]] <- tidy(area_of_lines(list(line_of(e$geometry))))
    } else if (identical(tag(e, "type"), "multipolygon")) {
      built[[k]] <- tidy(build_multipolygon(e))
    }
  }
  for (k in names(els)) {
    e <- els[[k]]
    if (e$type == "relation" && identical(tag(e, "type"), "site")) built[[k]] <- tidy(build_site(e, built))
  }
  stopifnot(all(names(els) %in% names(built)))
  raw_sf <- st_sf(key      = names(els),
                  osm_type = sapply(els, `[[`, "type"),
                  osm_id   = sapply(els, function(e) format(e$id, scientific = FALSE)),
                  name     = sapply(els, tag, "name"),
                  access   = sapply(els, tag, "access"),
                  geometry = do.call(c, built[names(els)]))
  raw_sf$acres <- as.numeric(st_area(raw_sf)) / misc$m2_acre

# 4). The overlaps behind the decisions ----
  # For every pair of elements that intersect, the share of the smaller one covered by the larger one
  overlap_table <- function(x, label) {
    hits <- st_intersects(x)
    out  <- NULL
    for (i in seq_along(hits)) for (j in hits[[i]]) if (j > i) {
      inter <- sum(as.numeric(st_area(st_intersection(st_geometry(x)[i], st_geometry(x)[j]))))
      small <- min(as.numeric(st_area(st_geometry(x)[c(i, j)])))
      out <- rbind(out, data.frame(a = x[[label]][i], b = x[[label]][j], share_of_smaller = round(inter / small, 3)))
    }
    out
  }
  overlap_table(raw_sf, "key")

# 5). The cleaning decisions ----
  # Each club is a list of elements whose outlines are unioned. The first element gives the name.
  clubs <- list(
    list(name = "Spanish Trail Golf Club",
         keys = c("relation 1839686", "relation 13507258", "relation 13518861",
                  "relation 13518862", "way 1009707490"),
         why  = paste("27-hole club (site relation 1839686); its Sunrise, Lakes",
                      "and Canyon nines lie within 100 m of each other")),
    list(name = "Angel Park Golf Club",
         keys = c("way 1378768387", "way 1382635695", "way 1409842811"),
         why  = paste("one club (36 holes); the Palm course lies 100 m north;",
                      "unnamed way 1409842811 lies 29 m west and also shares",
                      "700 m of border with TPC Las Vegas")),
    list(name = "The Legacy Golf Club",
         keys = c("relation 1836463"),
         why  = paste("way 136332086 is the relation's outer ring without its",
                      "5 inner holes; the relation is the more detailed outline")),
    list(name = "Stallion Mountain Golf Club",
         keys = c("relation 3558655"),
         why  = paste("way 232819008 is one of the relation's two outer rings;",
                      "the relation covers it fully"))
  )
  # The elements dropped, with the reason
  drops <- c(
    "way 136332086"  = "duplicate: same course as relation 1836463 (100% inside it)",
    "way 232819008"  = "duplicate: outer member of relation 3558655 (100% inside it)",
    "way 464590771"  = paste("8.5-acre clubhouse parcel (landuse=retail) touching",
                             "relation 6858796; no overlap, under 40 acres"),
    "way 466038831"  = paste("5-acre clubhouse parcel (landuse=retail) touching",
                             "relation 6881750; no overlap, under 40 acres"),
    "way 1201568404" = "Las Vegas Golf Center is a driving range, not a course",
    "way 704730374"  = "unnamed, 19 acres, nearest course 4.6 km away; under 40 acres",
    "way 972637748"  = "unnamed, 18.5 acres, nearest course 2 km away; under 40 acres"
  )
  used <- c(unlist(lapply(clubs, `[[`, "keys")), names(drops))
  stopifnot(!anyDuplicated(used), all(used %in% raw_sf$key))
  # Every element not named above stands as its own course
  for (k in setdiff(raw_sf$key, used)) {
    clubs[[length(clubs) + 1]] <- list(name = raw_sf$name[raw_sf$key == k], keys = k, why = "")
  }

# 6). The clean outlines ----
  rows <- lapply(clubs, function(cl) {
    r <- raw_sf[match(cl$keys, raw_sf$key), ]
    st_sf(name = cl$name, osm_type = paste(unique(r$osm_type), collapse = ";"),
          osm_id = paste(r$osm_id, collapse = ";"), access = r$access[1],
          geometry = tidy(st_union(st_geometry(r))))
  })
  courses <- do.call(rbind, rows)
  # A single course with no name would be named from its OpenStreetMap id here
  no_name <- is.na(courses$name)
  courses$name[no_name] <- paste0("Unnamed golf course (OSM ", courses$osm_id[no_name], ")")
  # Badlands (relation 7126303, access=no) closed in 2016; all others are open
  courses$status <- ifelse(courses$osm_id == "7126303", "closed", "open")
  courses$acres <- round(as.numeric(st_area(courses)) / misc$m2_acre, 1)
  courses <- courses[order(courses$name), ]
  courses$course_id <- seq_len(nrow(courses))
  stopifnot(all(courses$acres >= misc$min_acre))
  # No two outlines share more than 1% of the smaller one
  ov <- overlap_table(courses, "course_id")
  stopifnot(is.null(ov) || max(ov$share_of_smaller) <= 0.01, all(st_is_valid(courses)))
  # Back to longitude and latitude for the file
  courses <- st_transform(courses, 4326)
  courses <- courses[, c("course_id", "name", "status", "osm_type", "osm_id", "acres")]
  st_write(courses, misc$out, delete_dsn = TRUE, quiet = TRUE)
  nrow(courses)                            # 39 courses
  sum(courses$acres)                       # 7,473.5 acres

# 7). The cleaning log, one row per raw element ----
  action <- setNames(rep("kept", nrow(raw_sf)), raw_sf$key)
  reason <- setNames(rep("stands alone, over 40 acres", nrow(raw_sf)), raw_sf$key)
  for (cl in clubs) {
    if (length(cl$keys) == 1 && cl$why == "") next
    action[cl$keys] <- paste("merged into", cl$name)
    reason[cl$keys] <- cl$why
    action[cl$keys[1]] <- "kept"
  }
  action[names(drops)] <- "dropped"
  reason[names(drops)] <- drops
  reason["relation 7126303"] <- "closed in 2016 (access=no); kept with status closed"
  log <- data.frame(osm_type = raw_sf$osm_type, osm_id = raw_sf$osm_id, name = raw_sf$name,
                    raw_acres = round(raw_sf$acres, 1), action = action[raw_sf$key], reason = reason[raw_sf$key])
  log <- log[order(log$action, log$name), ]
  write.csv(log, misc$log, row.names = FALSE)
  table(sub(" into .*", "", log$action))   # 39 kept, 6 merged, 7 dropped

# the end ----
