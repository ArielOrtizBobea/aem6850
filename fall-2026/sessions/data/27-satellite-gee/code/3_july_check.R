# AEM 6850, session 27 (Google Earth Engine). July 2024 recomputed on your own computer
# Script 3 of 3 - Practice 6: the mean of July 2024 inside each outline, computed in R from one OpenET image,
# against the table that Earth Engine returned
# Reads: data/et_2024_07.tif (OpenET, July 2024, 30 m cells in EPSG:32611, cut to a box around the courses, 1.7 MB),
#        data_clean/golf_courses.gpkg (the 39 outlines, longitude and latitude),
#        data/golf_et_monthly.csv (the table from Earth Engine)
# Writes: nothing
# Open 27-satellite-gee.Rproj first, so R starts in the project folder; then
#   source("code/3_july_check.R")
# exact_extract() weights each cell by the share of it inside the outline, as Earth Engine's mean does.
# Takes about 5 seconds.

# 1). Preliminary ----
# Clean up workspace and load or install necessary packages if necessary
  rm(list = ls())
  want <- c("sf", "terra", "exactextractr")
  need <- want[!(want %in% installed.packages()[,"Package"])]
  if (length(need)) install.packages(need)
  lapply(want, function(i) require(i, character.only=TRUE))
  rm(want, need)
  options(width = 100)
  misc <- list()
  misc$image   <- "data/et_2024_07.tif"            # OpenET July 2024, mm of water in the month
  misc$courses <- "data_clean/golf_courses.gpkg"   # the 39 outlines
  misc$table   <- "data/golf_et_monthly.csv"       # the table from Earth Engine

# 2). The mean inside each outline, in R ----
  r <- rast(misc$image)
  r                                                   # 1,434 x 1,390 cells of 30 m, EPSG:32611
  courses <- st_read(misc$courses, quiet = TRUE)
  courses <- st_transform(courses, crs(r))            # the outlines on the image's projection
  courses$et_r <- exact_extract(r, courses, "mean", progress = FALSE)

# 3). Against Earth Engine's table ----
  golf <- read.csv(misc$table)
  jul <- golf[golf$month == "2024-07", c("name", "et_mm")]
  both <- merge(st_drop_geometry(courses)[, c("name", "et_r")], jul, by = "name")
  nrow(both)                                          # 39 courses
  both$diff <- abs(both$et_r - both$et_mm)
  round(median(both$diff), 3)                         # 0.014 mm
  round(max(both$diff), 3)                            # 0.052 mm
  head(both[order(-both$et_mm), c("name", "et_r", "et_mm")], 3)

# the end ----
