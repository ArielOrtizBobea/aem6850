#!/bin/zsh
# AEM 6850 - Session 27. Builds the class zip, run from anywhere:
#   zsh fall-2026/sessions/data/27-satellite-gee/tools/make_zip.sh
# 27-satellite-gee.zip holds the .Rproj, README.md, run_everything.R, code/ (the Earth Engine script and the two
# R scripts), every file in data/ and data_clean/. It leaves out tools/ (they need the network or an Earth Engine
# account). No .Rhistory, Rplots.pdf, .DS_Store.
set -e
cd "$(dirname "$0")/../.."
rm -f 27-satellite-gee.zip
p=27-satellite-gee
files=(
  $p/27-satellite-gee.Rproj
  $p/README.md
  $p/run_everything.R
  $p/code/1_golf_et.js
  $p/code/2_golf_water.R
  $p/code/3_july_check.R
  $p/data/golf_et_monthly.csv
  $p/data/golf_ring_et_monthly.csv
  $p/data/badlands_yearly.csv
  $p/data/et_2024_07.tif
  $p/data/osm_golf_raw.json
  $p/data_clean/golf_courses.gpkg
  $p/data_clean/cleaning_log.csv
)
for f in $files; do [[ -f $f ]] || { echo "missing: $f"; exit 1 }; done
zip -q 27-satellite-gee.zip $files -x '*.DS_Store' '*.Rhistory' '*Rplots.pdf'
ls -la 27-satellite-gee.zip
