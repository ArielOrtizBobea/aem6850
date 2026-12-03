# Figures for the session 27 page and slides (Google Earth Engine).
# Base R, terra and sf. Run from fall-2026/sessions:
#   Rscript _figures-27.R              # every block
#   Rscript _figures-27.R f04_valley   # setup, then one block (and its DEPS)
# Writes figures/27-satellite-gee/<name>.png. Inputs: data/27-satellite-gee/ (the session project).
# Drawn at res 200. A figure W inches wide shown at about 100 * W px on the 1050 x 700 slide
# keeps its point sizes; every label is 10.5 pt or more at that width.
# Numbers typed into a figure carry their source beside them (the fact files in _planning/).

# ---- Run named blocks only: Rscript _figures-27.R <block> [<block> ...] ----
local({
  want <- commandArgs(trailingOnly = TRUE)
  self <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
  if (!length(self)) return(invisible())
  src <- readLines(self)
  s <- grep("^# ==== BLOCK: ", src); e <- grep("^# ==== END BLOCK ====", src)
  nm <- sub("^# ==== BLOCK: ([^ ]+).*", "\\1", src[s])
  if (!length(want)) want <- nm
  dp <- lapply(src[s], function(l) if (grepl("DEPS:", l))
    strsplit(sub(".*DEPS: *([^ ]+).*", "\\1", l), ",")[[1]] else character())
  done <- character()
  run <- function(b) {
    if (b %in% done) return()
    k <- match(b, nm); if (is.na(k)) stop("no block named ", b)
    for (d in c("setup", dp[[k]])) if (d != b) run(d)
    cat("block", b, "\n")
    eval(parse(text = src[(s[k] + 1):(e[e > s[k]][1] - 1)]), envir = globalenv())
    done <<- c(done, b)
  }
  for (b in want) run(b)
  quit(save = "no")
})

# ==== BLOCK: setup ====
suppressPackageStartupMessages({library(terra); library(sf)})
terraOptions(progress = 0)
out <- "figures/27-satellite-gee"; dat <- "data/27-satellite-gee"
dir.create(out, showWarnings = FALSE, recursive = TRUE)
ink <- "#222222"; acc <- "#B31B1B"; grey <- "#666666"; light <- "#E4E2DC"; rule <- "#BBBBBB"
blue <- "#3A6C9C"; amber <- "#E6A700"; teal <- "#2A9D8F"; land <- "#F1EFEA"
col_open   <- "#1F6B3A"                         # open golf courses
col_closed <- "#B31B1B"                         # the closed course
fig <- function(name, w, h, mar = c(0, 0, 0, 0), ps = 12) {
  png(file.path(out, name), width = w, height = h, units = "in", res = 200, pointsize = ps)
  par(mar = mar, family = "sans", xpd = NA)
}
dpath <- function(...) file.path(dat, ...)
fmt <- function(x, d = 0) formatC(x, format = "f", digits = d, big.mark = ",")
# text with a halo, so it reads over a map
halo <- function(x, y, s, col = ink, bg = "white", r = 0.014, ...) {
  for (a in seq(0, 2 * pi, length.out = 17)[-17]) text(x + xinch(r * cos(a)), y + yinch(r * sin(a)), s, col = bg, ...)
  text(x, y, s, col = col, ...)
}
# a scale bar in map units (metres): a black bar with a white edge, its label above
sbar <- function(x, y, len, label, cex = 1) {
  h <- yinch(0.05)
  rect(x, y, x + len, y + h, col = ink, border = "white", lwd = 1.2)
  halo(x + len / 2, y + h + yinch(0.04), label, adj = c(0.5, 0), font = 2, cex = cex)
}
# a one-layer raster drawn as an image, classed by breaks
rimg <- function(r, pal, br, na = "transparent") {
  v <- values(r, mat = FALSE); k <- findInterval(v, br, all.inside = TRUE)
  col <- ifelse(is.na(v), na, pal[k]); e <- as.vector(ext(r))
  rasterImage(as.raster(matrix(col, nrow(r), ncol(r), byrow = TRUE)), e[1], e[3], e[2], e[4], interpolate = FALSE)
}
# a rounded box with centred lines of text; the first line bold
rbox <- function(x0, y0, x1, y1, lines, fill = "white", border = ink, cex = 1, font1 = 2) {
  rect(x0, y0, x1, y1, col = fill, border = border, lwd = 1.4)
  n <- length(lines); yy <- (y0 + y1) / 2 + (rev(seq_len(n)) - (n + 1) / 2) * strheight("M", cex = cex) * 1.55
  for (i in seq_len(n)) text((x0 + x1) / 2, yy[i], lines[i], cex = cex, font = if (i == 1) font1 else 1)
}
# ==== END BLOCK ====

# ==== BLOCK: golf_data ====
# the session's table, the outlines and the July 2024 image, as the slides read them
et   <- read.csv(dpath("data", "golf_et_monthly.csv"))
et$year <- as.integer(substr(et$month, 1, 4)); et$mon <- as.integer(substr(et$month, 6, 7))
golf <- st_read(dpath("data_clean", "golf_courses.gpkg"), quiet = TRUE)
july <- rast(dpath("data", "et_2024_07.tif"))
golf_u <- st_transform(golf, crs(july))
# the classes of July 2024 water (mm in the month), shared by f04, f08 and f10
br  <- c(0, 15, 30, 50, 75, 100, 130, 160, 400)
pal <- c("#EFE7D6", "#E3D9B8", "#CFD79B", "#A8CD86", "#73B974", "#3F9F67", "#1F7F63", "#0B5C5A")
lab <- c("0 to 15", "15 to 30", "30 to 50", "50 to 75", "75 to 100", "100 to 130", "130 to 160", "over 160")
nocol <- "#D9D9D9"
# the key, boxed, in its own plot region: a title line, then a stepped colour bar labelled at the class
# breaks (the last class is "over 160"), and a separate swatch for cells with no value. sw = one class, in inches
etkey <- function(sw = 0.5, cex = 0.9) {
  par(mar = c(0, 0, 0, 0))
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  W <- diff(grconvertX(c(0, 1), "user", "inches")); H <- diff(grconvertY(c(0, 1), "user", "inches"))
  gap <- 0.35; nw <- 0.55                                    # gap before the no-value swatch, its width
  tw <- (length(pal) * sw + gap + nw) / W; x0 <- (1 - tw) / 2
  yt <- 1 - 0.4 / H; yb <- yt - 0.2 / H
  rect(x0 - 0.15 / W, 0.04 / H, x0 + tw + 0.15 / W, 1 - 0.04 / H, col = "white", border = ink, lwd = 1.2)
  text(0.5, 1 - 0.22 / H, "mm of water in July 2024", font = 2, cex = cex)
  xs <- x0 + (0:length(pal)) * sw / W
  rect(xs[-length(xs)], yb, xs[-1], yt, col = pal, border = NA)
  rect(xs[1], yb, xs[length(xs)], yt, border = rule, lwd = 0.5)
  segments(xs[-length(xs)], yb, xs[-length(xs)], yb - 0.05 / H, col = ink, lwd = 0.8)
  text(xs[-length(xs)], yb - 0.09 / H, br[-length(br)], adj = c(0.5, 1), cex = cex)
  xn <- xs[length(xs)] + gap / W
  rect(xn, yb, xn + nw / W, yt, col = nocol, border = rule, lwd = 0.5)
  text(xn + nw / 2 / W, yb - 0.09 / H, "no value", adj = c(0.5, 1), cex = cex)
}
# a course over its 30 m cells, cropped to a box of w x h metres around it
cells <- function(course, w, h, lwd = 2.4, veil = FALSE) {
  b <- st_bbox(course); cxy <- c((b[1] + b[3]) / 2, (b[2] + b[4]) / 2)     # the box's centre
  z <- crop(july, ext(cxy[1] - w / 2, cxy[1] + w / 2, cxy[2] - h / 2, cxy[2] + h / 2)); ez <- as.vector(ext(z))
  plot(NA, xlim = ez[1:2], ylim = ez[3:4], asp = 1, axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  rimg(z, pal, br, na = nocol)
  xy <- xyFromCell(z, 1:ncell(z)); hc <- 15
  rect(xy[, 1] - hc, xy[, 2] - hc, xy[, 1] + hc, xy[, 2] + hc, border = "#FFFFFF66", lwd = 0.3)
  if (veil) {                                    # pale out what lies outside the outline, holes included
    box <- st_as_sfc(st_bbox(setNames(unname(ez[c(1, 3, 2, 4)]), c("xmin", "ymin", "xmax", "ymax")), crs = st_crs(course)))
    plot(st_difference(box, st_union(st_geometry(course))), add = TRUE, col = "#FFFFFF8C", border = NA)
  }
  plot(st_geometry(course), add = TRUE, border = ink, lwd = lwd)
  invisible(ez)
}
# ==== END BLOCK ====

# ==== BLOCK: f01_timeline ====
# Dates from _planning/session27_facts_history_limits.md (USGS, Google's blog, the papers' records).
ev <- data.frame(
  year = c(2008, 2010, 2013, 2016, 2017, 2022),
  l1 = c("USGS makes the", "Google announces", "Hansen et al. map", "Pekel et al. map", "Gorelick et al.,",
         "A paid service"),
  l2 = c("Landsat archive free", "Earth Engine", "forest change", "surface water", "the paper to cite",
         "for business opens."),
  l3 = c("", "", "for the globe", "for the globe", "", "Research stays free."),
  up = c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE))
fig("f01_timeline.png", 10, 3.3)
plot(NA, xlim = c(2006.3, 2023.7), ylim = c(-1.75, 1.75), axes = FALSE, xlab = "", ylab = "")
segments(2006.6, 0, 2023.4, 0, col = ink, lwd = 2.5)
yrs <- seq(2008, 2022, 2)
segments(yrs, -0.07, yrs, 0.07, col = ink, lwd = 1.2)
for (i in seq_len(nrow(ev))) {
  s <- if (ev$up[i]) 1 else -1
  segments(ev$year[i], 0, ev$year[i], s * 0.55, col = acc, lwd = 2)
  points(ev$year[i], 0, pch = 21, bg = acc, col = "white", cex = 2, lwd = 1.5)
  lab <- c(ev$l1[i], ev$l2[i], ev$l3[i]); lab <- lab[nzchar(lab)]
  y0 <- s * 0.72; dy <- 0.27
  text(ev$year[i], y0 + s * 0, ev$year[i], font = 2, col = acc, cex = 1.15, adj = c(0.5, if (s > 0) 0 else 1))
  yy <- if (s > 0) y0 + 0.33 + (rev(seq_along(lab)) - 1) * dy else y0 - 0.33 - (seq_along(lab) - 1) * dy
  text(ev$year[i], yy, lab, cex = 0.95, adj = c(0.5, if (s > 0) 0 else 1))
}
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f02_request DEPS: golf_data ====
# The numbers are this session's own run (see _planning/session27_prep_results.md): 84 monthly images over
# Las Vegas, each 19,000 x 30,000 cells; one band at 16 bits is 1.1 GB, so about 96 GB in all.
nrows <- nrow(et); kb <- round(file.size(dpath("data", "golf_et_monthly.csv")) / 1000)
skb <- file.size(dpath("code", "1_golf_et.js")) / 1000
fig("f02_request.png", 10, 4.1)
plot(NA, xlim = c(0, 10), ylim = c(0, 4.1), axes = FALSE, xlab = "", ylab = "", asp = 1)
rbox(0.15, 0.95, 2.75, 3.15, c("Your computer", "the script you wrote,", "then the table"), fill = "#F6F4EF")
rbox(5.75, 0.3, 9.9, 3.8, character(), fill = "#EEF3F8")
text(7.825, 3.47, "Google's computers", font = 2)
# a stack of monthly images
for (k in 8:0) rect(6.0 + k * 0.08, 1.5 + k * 0.08, 7.15 + k * 0.08, 2.35 + k * 0.08, col = "#CFE0C4", border = "#5E8C4A", lwd = 0.8)
text(8.85, 2.25, "the mean inside\neach of 39 outlines,\nmonth by month", cex = 0.95, adj = c(0.5, 0.5))
text(7.825, 1.07, "84 monthly images of Las Vegas", cex = 0.95)
text(7.825, 0.72, "19,000 x 30,000 cells each, about 96 GB", cex = 0.95)
arrows(2.9, 2.6, 5.6, 2.6, length = 0.13, lwd = 2.5, col = acc)
text(4.25, 2.88, sprintf("the script, %s KB", fmt(skb, 0)), font = 2, col = acc)
arrows(5.6, 1.5, 2.9, 1.5, length = 0.13, lwd = 2.5, col = blue)
text(4.25, 1.22, sprintf("a table, %s rows", fmt(nrows)), font = 2, col = blue)
text(4.25, 0.9, sprintf("%s KB, a few seconds later", fmt(kb)), col = blue, cex = 0.95)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f03_uses ====
# Amani et al. (IEEE Journal of Selected Topics in Applied Earth Observations and Remote Sensing, 2020),
# Figs. 7-8: 443 papers that used Earth Engine, each in one group. "Soils" is their "Pedosphere".
u <- data.frame(
  use = c("Vegetation", "Agriculture", "Hydrology", "Land cover", "Urban", "Natural disaster",
          "Atmosphere and climate", "Image processing", "Soils", "Others"),
  n = c(90, 77, 68, 53, 40, 40, 31, 17, 14, 13))
stopifnot(sum(u$n) == 443)
u <- u[rev(seq_len(nrow(u))), ]
fig("f03_uses.png", 7, 4.3, mar = c(3.2, 10.2, 0.4, 1.6))
b <- barplot(u$n, horiz = TRUE, col = blue, border = NA, axes = FALSE, xlim = c(0, 100), space = 0.35)
axis(1, at = seq(0, 100, 20), col = rule, col.axis = ink, lwd = 0, lwd.ticks = 1, mgp = c(2, 0.6, 0))
mtext("papers, of 443", side = 1, line = 2.0)
text(-2, b, u$use, adj = c(1, 0.5))
text(u$n + 1.5, b, u$n, adj = c(0, 0.5), font = 2)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f04_valley DEPS: golf_data ====
# July 2024 evapotranspiration over the Las Vegas valley (OpenET, 30 m cells) with the 39 outlines.
# For the right half of a slide. Course names as in data_clean/golf_courses.gpkg.
e <- as.vector(ext(july))
fig("f04_valley.png", 5.2, 6.35)
layout(matrix(1:2, 2), heights = c(5.2 * (e[4] - e[3]) / (e[2] - e[1]), 0.98)); par(cex = 1)
par(mar = c(0, 0, 0, 0))
plot(NA, xlim = e[1:2], ylim = e[3:4], asp = 1, axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
rimg(july, pal, br, na = nocol)
plot(st_geometry(golf_u[golf_u$status == "open", ]), add = TRUE, border = ink, lwd = 0.9)
plot(st_geometry(golf_u[golf_u$status == "closed", ]), add = TRUE, border = acc, col = adjustcolor(acc, 0.35), lwd = 1.8)
# three named courses, and the closed one; each label sits in open ground with a short leader line
pt <- function(n) st_coordinates(st_point_on_surface(st_geometry(golf_u[golf_u$name == n, ])))
lead <- function(n, x, y, s, col = ink, adj = c(0, 0.5)) {
  p <- pt(n); segments(p[1], p[2], x, y, col = col, lwd = 1.2)
  halo(x + if (adj[1] == 0) 250 else -250, y, s, col = col, font = 2, cex = 0.9, adj = adj)
}
lead("Shadow Creek Golf Course", 674500, 4016600, "Shadow Creek")
lead("Wynn Golf Course",         670000, 3997500, "Wynn")
lead("TPC Las Vegas",            657000, 4009200, "TPC Las Vegas")
lead("Badlands Golf Club",       657000, 4002600, "closed since 2016", col = acc)
sbar(e[2] - 11500, e[3] + 1500, 10000, "10 km", cex = 0.9)
etkey(sw = 0.46)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f10_wynn DEPS: golf_data ====
# Wynn Golf Course over the 30 m cells of July 2024 (data/et_2024_07.tif). The boxed mean is the table's
# own July 2024 row for Wynn (data/golf_et_monthly.csv), computed in Earth Engine.
et <- read.csv(dpath("data", "golf_et_monthly.csv"))
wm <- et$et_mm[et$name == "Wynn Golf Course" & et$month == "2024-07"]
stopifnot(length(wm) == 1, round(wm, 1) == 145.4)
wynn <- golf_u[golf_u$name == "Wynn Golf Course", ]
fig("f10_wynn.png", 5, 5.88)
layout(matrix(1:2, 2), heights = c(4.9, 0.98)); par(cex = 1)
par(mar = c(0, 0, 0, 0))
ez <- cells(wynn, 2050, 2050 * 4.9 / 5)
sbar(ez[1] + 120, ez[3] + 110, 500, "500 m", cex = 0.9)
s <- sprintf("Wynn Golf Course, July 2024: mean %s mm", fmt(wm, 1))
bw <- strwidth(s, cex = 0.95, font = 2); bh <- strheight(s, cex = 0.95) * 2.4
xm <- mean(ez[1:2]); yb <- ez[4] - yinch(0.12)
rect(xm - bw / 2 - xinch(0.1), yb - bh, xm + bw / 2 + xinch(0.1), yb, col = "white", border = ink, lwd = 1.2)
text(xm, yb - bh / 2, s, font = 2, cex = 0.95)
etkey(sw = 0.45)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f05_landsat_bars ====
# USGS, "Free and open Landsat data unleashed the power of remote sensing a decade ago": 53 scenes a day
# before the 2008 policy, 5,775 a day after (_planning/session27_facts_history_limits.md, item 1).
n <- c(53, 5775)
fig("f05_landsat_bars.png", 5, 4.2, mar = c(2.6, 4.4, 2.0, 0.6))
b <- barplot(n, col = c(grey, blue), border = NA, axes = FALSE, ylim = c(0, 6500), width = 1, space = 0.6,
             names.arg = c("Before 2008", "After 2008"), cex.names = 1.05, mgp = c(2, 0.7, 0))
axis(2, at = seq(0, 6000, 2000), labels = fmt(seq(0, 6000, 2000)), las = 1, col = rule, lwd = 0, lwd.ticks = 1)
mtext("Landsat scenes downloaded per day", side = 3, line = 0.7, adj = 0, at = par("usr")[1] - xinch(0.75))
text(b, n + 120, fmt(n), font = 2, cex = 1.2, adj = c(0.5, 0))
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f06_three_tests ====
# Four cases against the three tests of the slide "Three tests for Earth Engine". The first passes all three;
# each of the others fails exactly one (his request, 2 December 2026).
tests <- c("Many images or a large area", "The data are in Google's catalog", "The output is small")
case  <- list(list(head = c("Rainfall in every", "US county, 20 years"), ok = c(TRUE, TRUE, TRUE),  end = "Earth Engine"),
              list(head = c("Greenness of one", "field on one day"),     ok = c(FALSE, TRUE, TRUE), end = "Your computer"),
              list(head = c("Your own drone photos", "of 500 farms"),    ok = c(TRUE, FALSE, TRUE), end = "Upload first"),
              list(head = c("A 10 m land map of", "the US, as a file"),  ok = c(TRUE, TRUE, FALSE), end = "Summarise first"))
mark <- function(x, y, ok, s = 0.12) {          # a tick or a cross, drawn in inches around (x, y)
  if (ok) lines(x + xinch(c(-s, -s * 0.25, s * 1.1)), y + yinch(c(0, -s * 0.8, s * 0.9)), col = col_open, lwd = 5)
  else { segments(x - xinch(s), y - yinch(s), x + xinch(s), y + yinch(s), col = acc, lwd = 5)
         segments(x - xinch(s), y + yinch(s), x + xinch(s), y - yinch(s), col = acc, lwd = 5) }
}
fig("f06_three_tests.png", 10, 3.4)
plot(NA, xlim = c(0, 10), ylim = c(0, 3.4), axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
cx <- c(3.75, 5.3, 6.95, 8.65); yr <- c(2.05, 1.5, 0.95)            # case columns, test rows
for (i in 1:3) {
  if (i %% 2 == 1) rect(0.1, yr[i] - 0.275, 9.9, yr[i] + 0.275, col = "#F6F4EF", border = NA)
  text(0.2, yr[i], tests[i], adj = c(0, 0.5), cex = 1.05)
}
for (j in seq_along(case)) {
  text(cx[j], c(3.08, 2.75), case[[j]]$head, font = 2, cex = 0.85)
  for (i in 1:3) mark(cx[j], yr[i], case[[j]]$ok[i])
  arrows(cx[j], 0.66, cx[j], 0.5, length = 0.08, lwd = 1.5, col = ink)
  rbox(cx[j] - 0.74, 0.1, cx[j] + 0.74, 0.46, case[[j]]$end, fill = if (j == 1) "#EEF3F8" else "#F6F4EF", cex = 0.95)
}
segments(0.1, 2.4, 9.9, 2.4, col = rule)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f07_golf_tests DEPS: golf_data ====
# The three tests for the golf question. 84 images and 3,276 rows come from the table (data/golf_et_monthly.csv);
# about 96 GB is 84 images of one band at 16 bits, 19,000 x 30,000 cells each (_planning/session27_prep_results.md).
nimg <- length(unique(et$month)); nrows <- nrow(et); kb <- round(file.size(dpath("data", "golf_et_monthly.csv")) / 1000)
stopifnot(nimg == 84, nrows == 3276, kb == 206)
tests <- c("Many images or a large area", "The dataset is in Google's catalog", "The answer is a table or a small image")
ans <- c(sprintf("%d images, about 96 GB: yes", nimg), "OpenET is in the catalog: yes",
         sprintf("%s rows, %d KB: yes", fmt(nrows), kb))
fig("f07_golf_tests.png", 10, 3)
plot(NA, xlim = c(0, 10), ylim = c(0, 3), axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
yr <- c(2.6, 2.05, 1.5)
for (i in 1:3) {
  if (i %% 2 == 1) rect(0.15, yr[i] - 0.275, 9.85, yr[i] + 0.275, col = "#F6F4EF", border = NA)
  text(0.35, yr[i], tests[i], adj = c(0, 0.5), cex = 1.1)
  arrows(4.55, yr[i], 5.05, yr[i], length = 0.08, lwd = 1.5, col = grey)
  text(5.25, yr[i], ans[i], adj = c(0, 0.5), cex = 1.1, font = 2, col = col_open)
}
arrows(5, 1.2, 5, 0.86, length = 0.09, lwd = 2, col = col_open)
rbox(2.6, 0.12, 7.4, 0.8, "Earth Engine, then the table in R", fill = "#EEF3F8", cex = 1.15)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f08_outline_mix DEPS: golf_data ====
# Two outlines over their July 2024 cells (data/et_2024_07.tif). The share under 40 mm and the median are computed
# here from the cells whose centres fall inside each outline (terra::extract).
mix <- function(n) { v <- terra::extract(july, vect(golf_u[golf_u$name == n, ]))[, 2]
  c(n = length(v), under40 = 100 * mean(v < 40), median = median(v)) }
two <- c("The Revere Golf Club", "Badlands Golf Club")
mm <- sapply(two, mix); print(round(mm, 1))
mixplot <- function(names, file) {
  fig(file, 10, 5.0)
  layout(matrix(c(1, 2, 3, 3), 2, byrow = TRUE), heights = c(4.0, 0.98)); par(cex = 1)
  for (k in 1:2) {
    par(mar = c(0.15, 0.15 + (k == 2) * 0.2, 0.45, 0.15 + (k == 1) * 0.2))
    co <- golf_u[golf_u$name == names[k], ]; bb <- st_bbox(co)
    pw <- 4.75; ph <- 3.9                                      # the panel's box in inches
    w <- max(bb[3] - bb[1], (bb[4] - bb[2]) * pw / ph) * 1.25
    ez <- cells(co, w, w * ph / pw, lwd = 2.2, veil = TRUE)
    sl <- if (w > 3000) 500 else 250
    sbar(ez[1] + w * 0.04, ez[3] + w * 0.04, sl, paste(sl, "m"), cex = 0.9)
    v <- mix(names[k])
    s <- sprintf("%.0f%% of cells under 40 mm, median %.0f mm", v["under40"], v["median"])
    bw <- strwidth(s, cex = 0.9); bh <- strheight(s, cex = 0.9) * 2.4
    rect(ez[2] - xinch(0.08) - bw - xinch(0.16), ez[3] + yinch(0.08), ez[2] - xinch(0.08), ez[3] + yinch(0.08) + bh,
         col = "white", border = ink, lwd = 1.2)
    text(ez[2] - xinch(0.16) - bw / 2, ez[3] + yinch(0.08) + bh / 2, s, cex = 0.9)
    mtext(LETTERS[k], side = 3, line = -1.4, adj = 0.015, font = 2, cex = 1.3)
    halo(ez[1] + xinch(0.42), ez[4] - yinch(0.2), names[k], adj = c(0, 0.5), font = 2, cex = 1.05)
  }
  etkey(sw = 0.75)
  dev.off()
}
mixplot(two, "f08_outline_mix.png")
mixplot(c("Rio Secco Golf Club", "Badlands Golf Club"), "f08_outline_mix_alt.png")
# ==== END BLOCK ====

# ==== BLOCK: f09_hansen ====
# Hansen et al. (Science, 2013), global forest change, drawn through Earth Engine into hansen_rondonia.png
# (longitude -64.2 to -60.8, latitude -11.6 to -9.2, Rondonia, Brazil). 1 degree of longitude is about 109 km
# at 10.4 degrees south (111.32 km x cos 10.4).
img <- png::readPNG(file.path(out, "hansen_rondonia.png"))
lon <- c(-64.2, -60.8); lat <- c(-11.6, -9.2)
km_deg <- 111.32 * cos(10.4 * pi / 180)
mw <- 7.1; mh <- mw * dim(img)[1] / dim(img)[2]                # the map keeps the PNG's shape
fig("f09_hansen.png", 10, mh)
layout(matrix(1:2, 1), widths = c(mw, 10 - mw)); par(cex = 1)
par(mar = c(0, 0, 0, 0))
plot(NA, xlim = lon, ylim = lat, axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
rasterImage(img, lon[1], lat[1], lon[2], lat[2], interpolate = FALSE)
sb <- 50 / km_deg; x0 <- lon[1] + xinch(0.3); y0 <- lat[1] + yinch(0.3)
rect(x0 - xinch(0.12), y0 - yinch(0.1), x0 + sb + xinch(0.12), y0 + yinch(0.36), col = "white", border = ink, lwd = 1)
rect(x0, y0, x0 + sb, y0 + yinch(0.05), col = ink, border = NA)
text(x0 + sb / 2, y0 + yinch(0.09), "50 km", adj = c(0.5, 0), font = 2, cex = 0.95)
par(mar = c(0, 0.25, 0, 0))
plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
leg <- c("Forest in 2000", "Forest lost, 2001 to 2025", "No forest in 2000")
lc  <- c("#1F6B3A", "#C0392B", "#F1EFEA")                       # the PNG's three colours, read off its pixels
legend("center", leg, pch = 22, pt.bg = lc, col = ink, pt.cex = 2.6, cex = 1.05, y.intersp = 1.8,
       box.col = ink, box.lwd = 1.2, bg = "white", inset = 0, x.intersp = 1.2)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f11_lake_mead ====
# Lake Mead in the JRC Global Surface Water map (Pekel et al., Nature, 2016; dataset JRC/GSW1_4, 1984 to
# 2021), read through Earth Engine at 60 m (data/27-satellite-gee/tools/fetch_gsw_lake_mead.py), copy in
# figures/27-satellite-gee/raw/. The band "transition" compares the first year (1984) with the last (2021):
# 1 permanent, 2 new permanent, 3 lost permanent, 4 seasonal, 5 new seasonal, 6 lost seasonal,
# 7 seasonal to permanent, 8 permanent to seasonal, 9 and 10 ephemeral (catalog page, read 2 December 2026).
gsw <- rast(file.path(out, "raw", "gsw_lake_mead.tif"))
tr <- gsw[[2]]
cls <- c(0, 1, 2, 2, 3, 3, 3, 2, 3, 3, 3)    # 0 land; 1 water in both years; 2 water lost; 3 other water
names(cls) <- 0:10
grp <- classify(tr, cbind(0:10, cls))
area <- function(v) sum(values(tr) %in% v) * prod(res(tr)) / 1e6
lost <- area(3); kept <- area(1); to_seas <- area(8)
share_lost <- lost / (lost + kept + to_seas)
cat(sprintf("lost %.0f km2, kept %.0f, to seasonal %.0f, share lost %.3f\n", lost, kept, to_seas, share_lost))
pal <- c("#F1EFEA", "#2F6DB5", "#C0392B", "#A9CBE8")
e <- as.vector(ext(grp))
fig("f11_lake_mead.png", 7, 5.1, mar = c(0.2, 0.2, 0.2, 0.2))
plot(NA, xlim = e[1:2], ylim = e[3:4], asp = 1, axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
rimg(grp, pal, c(-0.5, 0.5, 1.5, 2.5, 3.5))
rect(e[1], e[3], e[2], e[4], border = rule)
sbar(e[1] + 3000, e[3] + 3000, 20000, "20 km")
lx <- e[1] + 2500; ly <- e[4] - 2500; lw <- 39000
rect(lx, ly - 13500, lx + lw, ly, col = "white", border = rule)
labs <- c("Water in 1984 and 2021", "Water in 1984, land by 2021", "Water some months only")
for (k in 1:3) {
  yy <- ly - 2200 - (k - 1) * 3900
  rect(lx + 1500, yy - 1200, lx + 4000, yy + 1200, col = pal[k + 1], border = NA)
  text(lx + 5200, yy, labs[k], adj = c(0, 0.5), cex = 0.95)
}
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: f12_what_ee ====
# What Earth Engine is: data in one place, computers next to the data, three ways to send code.
# Facts: the catalog listing (1,190 datasets counted 30 November 2026, _planning/session27_facts_catalog.md);
# publisher catalogs such as OpenET; uploads as private assets; the Code Editor (JavaScript), the Python
# client and the R package rgee (_planning/session27_facts_history_limits.md, items 6 and 8).
fig("f12_what_ee.png", 10, 3.6, ps = 13)
plot(NA, xlim = c(0, 10), ylim = c(0, 3.6), axes = FALSE, xlab = "", ylab = "", asp = 1)
rect(0.05, 0.1, 4.55, 3.5, col = "#EEF3F8", border = ink, lwd = 1.4)
text(2.3, 3.22, "Data, stored by Google", font = 2)
rbox(0.3, 2.15, 4.3, 2.9, c("Google's catalog", "Landsat, Sentinel, MODIS, weather"), fill = "white")
rbox(0.3, 1.2, 4.3, 1.95, c("Publishers' datasets", "kept by their makers, such as OpenET"), fill = "white")
rbox(0.3, 0.25, 4.3, 1.0, c("Your uploads", "private unless you share them"), fill = "white")
rect(4.75, 0.6, 6.95, 3.0, col = "#FBEDED", border = acc, lwd = 1.6)
text(5.85, 2.2, "Google's", font = 2); text(5.85, 1.85, "computers", font = 2)
text(5.85, 1.35, "run code next", cex = 0.95); text(5.85, 1.05, "to the data", cex = 0.95)
rect(7.15, 0.1, 9.95, 3.5, col = "#F6F4EF", border = ink, lwd = 1.4)
text(8.55, 3.22, "Ways to send code", font = 2)
rbox(7.35, 2.15, 9.75, 2.9, c("Code Editor", "JavaScript, in a browser"), fill = "white")
rbox(7.35, 1.2, 9.75, 1.95, c("Python", "Google's client library"), fill = "white")
rbox(7.35, 0.25, 9.75, 1.0, c("R", "the rgee package"), fill = "white")
arrows(4.6, 1.8, 4.72, 1.8, length = 0.08, lwd = 2, col = ink)
arrows(7.1, 1.8, 6.98, 1.8, length = 0.08, lwd = 2, col = ink)
dev.off()
# ==== END BLOCK ====

# ==== BLOCK: wynn_viewer DEPS: golf_data ====
# An interactive viewer for the slide on averaging over areas: Wynn Golf Course seen as OpenET's July 2024
# cells and as USDA's aerial photo (NAIP, 11 June 2022, 1.2 m), with the course outline, buttons to switch
# layers and zoom by wheel, pinch or buttons. Box: 2.4 km square on UTM zone 11N, aligned to OpenET's cells
# (664425 to 666825 east, 3998265 to 4000665 north). The photo comes from
# data/27-satellite-gee/tools/fetch_naip_wynn.py, copy in figures/27-satellite-gee/raw/naip_wynn.tif.
# Writes figures/27-satellite-gee/wynn.html and wynn/ (no library, no network request).
vdir <- file.path(out, "wynn"); dir.create(vdir, showWarnings = FALSE)
bx <- ext(664425, 666825, 3998265, 4000665)
naip <- rast(file.path(out, "raw", "naip_wynn.tif"))
naip <- crop(naip, bx)
jpeg(file.path(vdir, "photo.jpg"), width = ncol(naip), height = nrow(naip), quality = 88)
par(mar = c(0, 0, 0, 0)); plotRGB(naip, r = 1, g = 2, b = 3, maxcell = Inf, axes = FALSE, mar = 0, stretch = "lin")
dev.off()
etc <- crop(july, bx)
br <- c(0, 15, 30, 50, 75, 100, 130, 160, 400)
pal <- c("#EFE7D6", "#E3D9B8", "#CFD79B", "#A8CD86", "#73B974", "#3F9F67", "#1F7F63", "#0B5C5A")
v <- values(etc, mat = FALSE); k <- findInterval(v, br, all.inside = TRUE)
cols <- ifelse(is.na(v), "#D9D9D9", pal[k])
png(file.path(vdir, "et.png"), width = ncol(etc), height = nrow(etc))
par(mar = c(0, 0, 0, 0)); plot.new(); plot.window(c(0, 1), c(0, 1), xaxs = "i", yaxs = "i")
rasterImage(as.raster(matrix(cols, nrow(etc), ncol(etc), byrow = TRUE)), 0, 0, 1, 1, interpolate = FALSE)
dev.off()
wynn <- golf_u[golf_u$name == "Wynn Golf Course", ]
xy <- st_coordinates(st_cast(st_geometry(wynn), "MULTIPOLYGON"))
path <- paste0(tapply(seq_len(nrow(xy)), interaction(xy[, "L1"], xy[, "L2"], xy[, "L3"], drop = TRUE), function(ix)
  paste0("M", paste(sprintf("%.1f,%.1f", xy[ix, "X"] - 664425, 4000665 - xy[ix, "Y"]), collapse = "L"), "Z")), collapse = "")
mean_jul <- et$et_mm[et$name == "Wynn Golf Course" & et$month == "2024-07"]
html <- readLines(file.path(out, "raw", "wynn_template.html"))
html <- sub("@PATH@", path, html, fixed = TRUE)
html <- sub("@MEAN@", sprintf("%.1f", mean_jul), html, fixed = TRUE)
writeLines(html, file.path(out, "wynn.html"))
cat("viewer written; July 2024 mean", mean_jul, "\n")
# ==== END BLOCK ====

# ==== BLOCK: valley_viewer DEPS: golf_data ====
# An interactive map for the budget slide: OpenET's July 2024 cells over the whole valley (the extent of
# data/27-satellite-gee/data/et_2024_07.tif) with the 39 outlines; hover shows each course's name and its
# July 2024 mean from the table. Writes figures/27-satellite-gee/valley.html and valley/et.png.
vdir <- file.path(out, "valley"); dir.create(vdir, showWarnings = FALSE)
br <- c(0, 15, 30, 50, 75, 100, 130, 160, 400)
pal <- c("#EFE7D6", "#E3D9B8", "#CFD79B", "#A8CD86", "#73B974", "#3F9F67", "#1F7F63", "#0B5C5A")
v <- values(july, mat = FALSE); k <- findInterval(v, br, all.inside = TRUE)
cols <- ifelse(is.na(v), "#D9D9D9", pal[k])
png(file.path(vdir, "et.png"), width = ncol(july), height = nrow(july))
par(mar = c(0, 0, 0, 0)); plot.new(); plot.window(c(0, 1), c(0, 1), xaxs = "i", yaxs = "i")
rasterImage(as.raster(matrix(cols, nrow(july), ncol(july), byrow = TRUE)), 0, 0, 1, 1, interpolate = FALSE)
dev.off()
e <- as.vector(ext(july)); W <- e[2] - e[1]; H <- e[4] - e[3]
jul <- et[et$month == "2024-07", c("name", "et_mm")]
paths <- vapply(seq_len(nrow(golf_u)), function(i) {
  xy <- st_coordinates(st_cast(st_geometry(golf_u[i, ]), "MULTIPOLYGON"))
  grp <- interaction(xy[, "L1"], xy[, "L2"], xy[, "L3"], drop = TRUE)
  d <- paste0(tapply(seq_len(nrow(xy)), grp, function(ix)
    paste0("M", paste(sprintf("%.0f,%.0f", xy[ix, "X"] - e[1], e[4] - xy[ix, "Y"]), collapse = "L"), "Z")), collapse = "")
  nm <- golf_u$name[i]; mm <- jul$et_mm[jul$name == nm]
  sprintf('<path class="%s" d="%s"><title>%s: %.0f mm in July 2024</title></path>',
          golf_u$status[i], d, gsub("&", "&amp;", nm), mm)
}, character(1))
html <- readLines(file.path(out, "raw", "valley_template.html"))
html <- gsub("@W@", sprintf("%.0f", W), html, fixed = TRUE); html <- gsub("@H@", sprintf("%.0f", H), html, fixed = TRUE)
html <- sub("@PATHS@", paste(paths, collapse = ""), html, fixed = TRUE)
writeLines(html, file.path(out, "valley.html"))
cat("valley viewer written", W, H, "\n")
# ==== END BLOCK ====
