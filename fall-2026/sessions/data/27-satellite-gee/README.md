# 27-satellite-gee

The project for AEM 6850, session 27, Google Earth Engine (Thursday, December 3,
2026). The session asks how much water leaves the golf courses of Las Vegas each
year, and whether it fell after the water budget for golf was cut in 2024. An
Earth Engine script (`code/1_golf_et.js`) averaged OpenET's monthly
evapotranspiration inside 39 course outlines for each month from January 2019 to
December 2025. Earth Engine returned a table of 3,276 rows, which ships in
`data/`. The R scripts turn the table into acre-feet per acre a year and compare
it with the budget. They then recompute July 2024 from one OpenET image on your
own computer.

Open `27-satellite-gee.Rproj` first. R then starts in this folder, and every path
in the slides and the scripts below is relative to it. Script 3 installs the
packages it uses (`sf`, `terra`, `exactextractr`) if they are missing; script 2
uses base R only. Nobody needs an Earth Engine account, a key or the network to
run the R scripts: the table and the image were downloaded before class.

## What is where

```
27-satellite-gee/
  27-satellite-gee.Rproj
  README.md              this file
  run_everything.R       runs the two R scripts in order
  code/                  the scripts, numbered in the order the lecture uses them
  data/                  raw files, exactly as downloaded
    golf_et_monthly.csv    the table from Earth Engine: course_id, name, status, acres, month, et_mm
                           (39 courses x 84 months = 3,276 rows, 206 KB)
    et_2024_07.tif         OpenET, July 2024, mm of water in the month, 30 m cells in EPSG:32611
                           (UTM zone 11N), cut to a box around the courses (1,434 x 1,390 cells, 1.7 MB)
    osm_golf_raw.json      the OpenStreetMap pull of golf courses in the valley (52 elements, 690 KB)
  data_clean/            files computed from data/
    golf_courses.gpkg      the 39 course outlines: course_id, name, status, osm_type, osm_id, acres
    cleaning_log.csv       one row per raw OpenStreetMap element: kept, merged or dropped, and why
  tools/                 the steps that need the network or an Earth Engine account (not in the zip)
```

| Script | Part of the lecture | What it reads | What it does |
|---|---|---|---|
| `code/1_golf_et.js` | 5 · An application to Las Vegas golf courses | the outlines and OpenET, in Earth Engine | runs in the Earth Engine Code Editor, not in R: keeps the 84 monthly OpenET images of 2019 to 2025, draws July 2024 on the map, averages the 30 m cells inside each outline for each month, and exports the table to Google Drive |
| `code/2_golf_water.R` | 5 · An application to Las Vegas golf courses | `data/golf_et_monthly.csv` | the R code of the slides: months to years, mm to acre-feet per acre (divide by 304.8), the median of the 38 open courses, water by month and water by year against the 4.0 budget; then Practice 1 to 5 |
| `code/3_july_check.R` | Practice 6 | `data/et_2024_07.tif`, `data_clean/golf_courses.gpkg`, `data/golf_et_monthly.csv` | July 2024 recomputed with `exact_extract()`; the 39 means are within 0.052 mm of Earth Engine's (median difference 0.014 mm) |
| `run_everything.R` | all | | runs scripts 2 and 3 in order |

Neither R script writes a file. Figures drawn by the code go to the screen only.

| Tool (instructor prep, not in the zip) | What it does |
|---|---|
| `tools/fetch_osm.sh` | pulls the golf courses from OpenStreetMap through the Overpass API into `data/osm_golf_raw.json` (needs the network) |
| `tools/clean_courses.R` | turns the pull into `data_clean/golf_courses.gpkg` and `data_clean/cleaning_log.csv`; rerunning it gives the same two files |
| `tools/golf_et.py` | the steps of `code/1_golf_et.js` through Earth Engine's Python client; it downloaded `data/golf_et_monthly.csv` and `data/et_2024_07.tif` (needs an Earth Engine account) |
| `tools/make_zip.sh` | builds the class zip |

The zip leaves out `tools/`, as session 26's does: every tool needs the network or
an Earth Engine account, or rebuilds a file that already ships. The tools are in
the course repository.

## Provenance and licences

- **The table, `data/golf_et_monthly.csv`.** Computed in Earth Engine on
  2026-12-01 by the steps of `code/1_golf_et.js` (through `tools/golf_et.py`, the
  same steps in Python), from two inputs. The first is OpenET's ensemble of
  monthly evapotranspiration for the contiguous United States, Earth Engine ID
  `projects/openet/assets/ensemble/conus/gridmet/monthly/v2_1` (version 2.1),
  band `et_ensemble_mad`, in mm of water in the month, on 30 m cells. The second
  is the public table `projects/landsat-et-extraction/assets/lv_golf_courses`,
  the 39 outlines of `data_clean/golf_courses.gpkg` uploaded to Earth Engine
  (fields course_id, name, status, acres); anyone can read it. Each value is the
  mean of the cells inside one outline, each cell weighted by its share inside.
  The same script run in the Code Editor printed the same first row. Licence of
  OpenET's data: CC BY 4.0
  (https://creativecommons.org/licenses/by/4.0/). Credit: "OpenET, CC BY 4.0".
- **The image, `data/et_2024_07.tif`.** The July 2024 image of the same OpenET
  collection and band, downloaded on 2026-12-01 by `tools/golf_et.py` on
  OpenET's own 30 m cells (EPSG:32611), cut to the box around the outlines plus
  1 km. CC BY 4.0, credit "OpenET, CC BY 4.0".
- **The OpenStreetMap pull, `data/osm_golf_raw.json`.** Every way and relation
  tagged `leisure=golf_course` in latitude 35.93 to 36.33 and longitude −115.40
  to −114.93, with geometry, from the Overpass API, pulled 2026-12-01 at 04:11 UTC
  with the query in `tools/fetch_osm.sh`. 52 elements: 21 ways and 31
  relations. Licence: Open Database License (ODbL,
  https://opendatacommons.org/licenses/odbl/). Credit: "© OpenStreetMap
  contributors (ODbL)". The outlines in `data_clean/` are derived from it and
  carry the same licence and credit.

## How the 39 outlines were made

`tools/clean_courses.R` read the 52 elements of the pull and made one outline per
club. `data_clean/cleaning_log.csv` gives the decision for each element.

- 39 elements stand as courses, 6 were merged into two clubs, and 7 were dropped.
- Spanish Trail Golf Club is one 27-hole club. Its site relation (1839686) and its
  Sunrise, Lakes and Canyon nines were merged into one outline.
- Angel Park Golf Club joins its two courses and an unnamed piece of 157 acres
  (way 1409842811). The piece lies 29 m west of Angel Park and also shares 700 m
  of border with TPC Las Vegas, so it may belong to TPC Las Vegas instead.
- Dropped: Las Vegas Golf Center (a driving range), two duplicate ways of The
  Legacy and Stallion Mountain, two clubhouse parcels of The Revere and Rio Secco,
  and two unnamed pieces of 18 and 19 acres far from any course.
- Badlands Golf Club closed in 2016 (tagged `access=no`). It keeps
  `status = "closed"`; the other 38 are open.
- The 39 outlines cover 7,473.5 acres. Acres are measured in an equal-area
  projection (EPSG:5070). An outline holds rough, desert and buildings as well as
  watered grass, so these are acres of outline, not irrigated acres.

## Running the Earth Engine script yourself

The R scripts need no account. To run `code/1_golf_et.js` you need:

1. A Google account.
2. A Google Cloud project registered for noncommercial use of Earth Engine.
   Google's page on access walks through it:
   https://developers.google.com/earth-engine/guides/access
3. Open https://code.earthengine.google.com, paste `code/1_golf_et.js` into the
   script panel and press Run.

The Console then prints the number of images (84) and the first rows of the
table, and the map shows July 2024 with the outlines. The export appears in the
Tasks tab. Press Run there to write the table to your Google Drive.

OpenET may reprocess its data or give it a new ID, so a later run can give
slightly different numbers. The table in `data/` is the run of 2026-12-01.

## Credits

- OpenET, CC BY 4.0.
- © OpenStreetMap contributors (ODbL).
