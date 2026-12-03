# = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = =
# AEM 6850 -- Empirical Methods for Applied Economists
# Prof. Ariel Ortiz-Bobea
# Session 27 -- Google Earth Engine
# Thursday, Dec 3, 2026
#
# Run it one line at a time: put the cursor on a line and press Cmd-Return
# (Mac) or Ctrl-Enter (Windows).
# = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = =

# = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = =
# Exercise 1 (3 minutes) ----
# Exercise 1 (3 minutes). The monthly night-lights dataset in the Earth Engine catalog.
# We read a dataset's pixel size, dates, unit and terms on its catalog page, before we write
# any code. In your browser, with no account.
# 1. Open developers.google.com/earth-engine/datasets.
# 2. Type "VIIRS monthly" in the Search box at the top and press Enter. VIIRS is the satellite
#    sensor that records lights at night. Open one of the first two results.
# 3. Write down the first month, under Dataset Availability.
# 4. In the Bands tab, write down the pixel size and the unit of avg_rad, the band of average
#    brightness.
# 5. In the Terms of Use tab, write down what you may do with the data.
# 6. One acre is about 4,047 square metres. Our median golf course covers 173 acres. How many of
#    these pixels cover it?
# Two answers to compare with the room: the first month you found, and the pixels per golf course.
# = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = =




# The table in R ----
golf <- read.csv("data/golf_et_monthly.csv")
head(golf, 3)
golf$year <- substr(golf$month, 1, 4)
yr <- aggregate(et_mm ~ name + status + year, data = golf, FUN = sum)
yr$af_acre <- yr$et_mm / 304.8          # 304.8 mm of water = 1 acre-foot per acre
open <- yr[yr$status == "open", ]
round(tapply(open$af_acre, open$year, median), 2)


# Water by month ----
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


# Badlands before and after it closed ----
bh <- read.csv("data/badlands_yearly.csv")
bh$af <- bh$et_mm / 304.8                     # mm to acre-feet per acre
crs <- bh[bh$zone == "course", ]; rng <- bh[bh$zone == "ring", ]
par(mar = c(4.2, 4.6, 1, 8), las = 1, cex = 1.15)
plot(crs$year, crs$af, type = "n", ylim = c(0, 2.6), bty = "l",
     xlab = "Year", ylab = "Acre-feet per acre")
rect(2016.5, -1, 2030, 3, col = "grey93", border = NA)  # after the course closed in 2016
lines(rng$year, rng$af, type = "b", pch = 21, bg = "white", col = "grey35", lwd = 2)
lines(crs$year, crs$af, type = "b", pch = 19, col = "firebrick", lwd = 3)
text(2025.6, crs$af[crs$year == 2025], "Badlands", adj = 0, col = "firebrick", font = 2, xpd = NA)
text(2025.6, rng$af[rng$year == 2025], "Land within\n500 m", adj = 0, col = "grey35", font = 2, xpd = NA)
text(2021, 2.5, "Closed", font = 3)


# Each course, year by year, against the land around it ----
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
sum(rel[is_open, "gap.2025"] > 0)                      # courses above their 2023 level in 2025


# = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = =
# Practice ----
# Practice. Tasks 1 to 6 run in the 27-satellite-gee folder after the slides' code has built
# golf, yr, open, med and bad. Task 7 needs only a browser.

# The table
#  1. Courses ranked in 2024. Which three open courses lost the most acre-feet per acre of
#     outline, and which lost the least?
#  2. Years compared. How many of the 38 open courses lost less in 2023 than in 2022, and how
#     many lost more in 2024 than in 2023? Then compare each course's mean for 2024-2025 with
#     its mean for 2019-2022. Hint: reshape() puts one course per row with a column per year.
#  3. Summer's share. Weight each course by its acres. What share of the open courses' 2024
#     water left in June, July and August?
#  4. Total acre-feet. Keep acres in the yearly table with
#     aggregate(et_mm ~ name + status + acres + year, ...). Multiply acre-feet per acre by acres
#     and sum over the open courses for each year.
#  5. The closed course. Divide Badlands' yearly value by the open median.
# On your own computer
#  6. July 2024 in R. Use exactextractr::exact_extract(r, courses, "mean") on
#     data/et_2024_07.tif and data_clean/golf_courses.gpkg, after st_transform() to the image's
#     coordinate system (EPSG:32611). Compare with the table's 2024-07 rows.
# In the catalog
#  7. Rainfall's page. Find CHIRPS daily in the Earth Engine catalog. Report its pixel size,
#     first date, unit and terms of use.
# = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = = =


# The end
