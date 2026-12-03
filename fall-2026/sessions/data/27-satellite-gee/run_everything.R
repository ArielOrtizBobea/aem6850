# AEM 6850, session 27 (Google Earth Engine). Runs the two R scripts in order.
# Open 27-satellite-gee.Rproj first, so R starts in the project folder; then
#   source("run_everything.R")
# code/1_golf_et.js runs in the Earth Engine Code Editor, not in R. Its table ships in data/.
# Script 3 installs the packages it needs (sf, terra, exactextractr) if they are missing. Nothing in tools/ runs.
rm(list = ls())
for (f in c("code/2_golf_water.R", "code/3_july_check.R")) {
  cat("\n==== ", f, " ====\n"); source(f, echo = FALSE, print.eval = TRUE)
}
