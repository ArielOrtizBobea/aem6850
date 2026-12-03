# AEM 6850, session 27 (Google Earth Engine). Water on Las Vegas golf courses
# Script 2 of 3 - the table from Earth Engine in R: months to years, mm to acre-feet per acre, the two figures
# of part 5, then Practice tasks 1 to 5
# Reads: data/golf_et_monthly.csv (the table that code/1_golf_et.js exported: 39 courses x 84 months, 3,276 rows)
#        and data/golf_ring_et_monthly.csv (the same months in a 500 m ring around each course)
# Writes: nothing
# Open 27-satellite-gee.Rproj first, so R starts in the project folder; then
#   source("code/2_golf_water.R")
# Sections 2 to 4 hold the code of the slides as shown. Sections 5 to 9 are the Practice tasks; the numbers in
# the comments are what each line prints. Base R only. Takes about 1 second.

# 1). Preliminary ----
# Clean up workspace. This script uses base R only, so it loads no packages.
  rm(list = ls())
  options(width = 100)

# 2). The table in R ----
  # One row per course and month. Summing months to years and dividing by 304.8 gives acre-feet per acre.
  golf <- read.csv("data/golf_et_monthly.csv")
  head(golf, 3)
  golf$year <- substr(golf$month, 1, 4)
  yr <- aggregate(et_mm ~ name + status + year, data = golf, FUN = sum)
  yr$af_acre <- yr$et_mm / 304.8          # 304.8 mm of water = 1 acre-foot per acre
  open <- yr[yr$status == "open", ]
  round(tapply(open$af_acre, open$year, median), 2)
  # 2019 2020 2021 2022 2023 2024 2025
  # 2.29 2.51 2.40 2.36 2.11 2.23 2.13      the median of the 38 open courses

# 3). Water by month ----
  # In a typical month, open courses lose 16 mm of water in January and 104 mm in June.
  # The closed course's typical month never passes 28 mm.
  golf$mon <- as.integer(substr(golf$month, 6, 7))
  is_open <- golf$status == "open"
  m_open <- tapply(golf$et_mm[is_open], golf$mon[is_open], median)
  m_bad  <- tapply(golf$et_mm[!is_open], golf$mon[!is_open], median)
  plot(1:12, m_open, type = "b", pch = 19, ylim = c(0, 110),
       xaxt = "n", xlab = "Month", ylab = "mm of water in the month")
  lines(1:12, m_bad, type = "b", pch = 1)
  axis(1, at = 1:12, labels = month.abb)
  legend("topleft", c("Open courses (median)", "Badlands, closed since 2016"),
         pch = c(19, 1))

# 4). Each course, year by year, against the land around it ----
  # The ring is the land within 500 m of a course, minus every golf course (tools/golf_ring_et.py, Earth Engine).
  # It has the course's weather, so the course minus its ring nets out a hot or a cool year.
  med <- tapply(open$af_acre, open$year, median)     # the yearly medians, for Practice 2 and 5
  bad <- yr[yr$status == "closed", ]                # Badlands, closed since 2016
  ring <- read.csv("data/golf_ring_et_monthly.csv")
  both <- merge(golf, ring[, c("course_id", "month", "et_ring_mm")])
  y2 <- aggregate(cbind(et_mm, et_ring_mm) ~ name + status + year, data = both, FUN = sum)
  y2$gap <- (y2$et_mm - y2$et_ring_mm) / 304.8          # course minus ring, acre-feet per acre
  w <- reshape(y2[, c("name", "status", "year", "gap")], idvar = c("name", "status"),
               timevar = "year", direction = "wide")
  rel <- as.matrix(w[, paste0("gap.", 2019:2025)]) - w$gap.2023   # change since 2023
  is_open <- w$status == "open"
  ev <- 2019:2025 - 2024                                # years since the cut took effect
  par(mar = c(4.2, 4.6, 1, 6.5), las = 1, cex = 1.15)
  plot(range(ev), c(-0.5, 0.65), type = "n", xaxt = "n", bty = "l",
       xlab = "Years since the cut took effect (0 = 2024)", ylab = "Change since 2023 (acre-feet per acre)")
  rect(-0.5, -1, 1.5, 1, col = "grey93", border = NA)             # the years with the new budget
  abline(h = 0, col = "grey40", lty = 3)
  axis(1, at = ev, labels = paste0(ev, "\n", 2019:2025), padj = 0.5)
  matlines(ev, t(rel[is_open, ]), lty = 1, col = adjustcolor("grey50", 0.45))
  med_rel <- apply(rel[is_open, ], 2, median)
  lines(ev, med_rel, lwd = 4); points(ev, med_rel, pch = 19, cex = 1.2)
  lines(ev, rel[!is_open, ], lwd = 3, lty = 2, col = "firebrick")
  text(1.1, med_rel[7], "Median course", adj = 0, font = 2, xpd = NA)
  text(1.1, rel[!is_open, 7] - 0.06, "Badlands", adj = 0, col = "firebrick", font = 2, xpd = NA)
  text(0.5, 0.62, "New budget", font = 3, xpd = NA)
  round(apply(rel[is_open, ], 2, median), 2)
  # 0.09 0.27 0.13 0.12 0.00 0.12 0.05      the median course, 2019 to 2025, against 2023
  sum(rel[is_open, "gap.2025"] > 0)
  # 29      of the 38 open courses lost more water in 2025 than in 2023, against their ring

# 5). Practice 1: courses ranked in 2024 ----
  # Which three open courses lost the most acre-feet per acre of outline in 2024, and which lost the least?
  o24 <- open[open$year == "2024", ]
  o24 <- o24[order(-o24$af_acre), c("name", "af_acre")]
  head(o24, 3)    # Shadow Creek 3.92, Las Vegas Golf Club 3.33, Las Vegas National 3.33
  tail(o24, 1)    # The Revere 1.60
  # No open course is above 4.0 in 2024. Only one course-year passes 4.0: Shadow Creek in 2020, 4.004.
  yr[yr$af_acre > 4, c("name", "year", "af_acre")]

# 6). Practice 2: years compared ----
  # reshape() puts one course per row, with a column per year.
  w <- reshape(open[, c("name", "year", "af_acre")], idvar = "name", timevar = "year", direction = "wide")
  sum(w$af_acre.2023 < w$af_acre.2022)    # 37 of 38 courses lost less in 2023 than in 2022
  sum(w$af_acre.2024 > w$af_acre.2023)    # 35 of 38 lost more in 2024 than in 2023
  # Each course's mean for 2024-2025 against its mean for 2019-2022
  before <- rowMeans(w[, paste0("af_acre.", 2019:2022)])
  after  <- rowMeans(w[, paste0("af_acre.", 2024:2025)])
  w$change <- after - before
  sum(after < before)                     # 33 of 38 are lower after the cut
  round(median(w$change), 2)              # -0.10
  round(c(median(before), median(after)), 2)   # 2.38 and 2.21
  head(w[order(w$change), c("name", "change")], 3)
  # Canyon Gate -0.49, Anthem -0.36, Bear's Best -0.33

# 7). Practice 3: summer's share ----
  # Weight each course by its acres. What share of the open courses' 2024 water left in June, July and August?
  s <- golf[golf$status == "open" & golf$year == "2024", ]
  summer <- s$mon %in% 6:8
  round(100 * sum(s$et_mm[summer] * s$acres[summer]) / sum(s$et_mm * s$acres), 1)   # 44.0
  round(100 * sum(s$et_mm[summer]) / sum(s$et_mm), 1)    # 44.6, each course counted the same

# 8). Practice 4: total acre-feet ----
  # Keep acres in the yearly table, multiply acre-feet per acre by acres, and sum over the open courses.
  yr2 <- aggregate(et_mm ~ name + status + acres + year, data = golf, FUN = sum)
  yr2$af <- yr2$et_mm / 304.8 * yr2$acres
  o2 <- yr2[yr2$status == "open", ]
  round(tapply(o2$af, o2$year, sum))
  # 16,826 18,034 17,260 17,169 15,494 16,821 15,951 acre-feet, 2019 to 2025
  round(c(median(o2$af[o2$year == "2024"]), mean(o2$af[o2$year == "2024"])))   # 406 and 443 in 2024

# 9). Practice 5: the closed course ----
  # Badlands' yearly value over the open median
  round(bad$af_acre / med, 2)             # 0.28 to 0.36

# the end ----
