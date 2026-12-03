#!/bin/bash
# AEM 6850, session 27 (Google Earth Engine). Tool (instructor prep, needs the network).
# Pulls the golf-course outlines in the Las Vegas valley from OpenStreetMap through the Overpass API:
# every way and relation tagged leisure=golf_course in latitude 35.93 to 36.33 and longitude -115.40 to -114.93,
# with their geometry. Tries three public Overpass servers, waiting longer after each failed round.
# Writes: data/osm_golf_raw.json (the file in the project was pulled 2026-12-01 04:11 UTC, 52 elements)
# Run from anywhere:  bash tools/fetch_osm.sh
# Then tools/clean_courses.R turns the pull into data_clean/golf_courses.gpkg.
cd "$(dirname "$0")/.."
Q='[out:json][timeout:90];(way["leisure"="golf_course"](35.93,-115.40,36.33,-114.93);relation["leisure"="golf_course"](35.93,-115.40,36.33,-114.93););out geom;'
out=data/osm_golf_raw.json
tmp=data/osm_try.json
wait=20
for i in 1 2 3 4 5 6 7 8; do
  for ep in https://overpass-api.de/api/interpreter https://maps.mail.ru/osm/tools/overpass/api/interpreter https://overpass.kumi.systems/api/interpreter; do
    curl -s -m 100 -A "course-prep-script" --data-urlencode "data=$Q" "$ep" -o $tmp
    if head -c 1 $tmp | grep -q "{"; then mv $tmp $out; echo "ok from $ep on try $i"; exit 0; fi
    echo "try $i fail $ep"
  done
  /bin/sleep $wait; wait=$((wait*2)); [ $wait -gt 160 ] && wait=160
done
rm -f $tmp
echo "all tries failed"; exit 1
