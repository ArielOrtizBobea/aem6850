# The steps of code/1_golf_et.js through Earth Engine's Python client, for people who
# prefer a terminal to the Code Editor. Needs the earthengine-api package and an
# Earth Engine account (earthengine authenticate). Run from the project folder:
#   python3 tools/golf_et.py
# Writes data/golf_et_monthly.csv and data/et_2024_07.tif.
import urllib.request
import ee

ee.Initialize()

courses = ee.FeatureCollection("projects/landsat-et-extraction/assets/lv_golf_courses")
openet = ee.ImageCollection("projects/openet/assets/ensemble/conus/gridmet/monthly/v2_1")

et = (openet.filterDate("2019-01-01", "2026-01-01")
            .filterBounds(courses)
            .select("et_ensemble_mad"))
print("Images", et.size().getInfo())


def per_month(image):
    rows = image.reduceRegions(collection=courses,
                               reducer=ee.Reducer.mean().setOutputs(["et_mm"]),
                               scale=30)
    return rows.map(lambda course: course.set("month", image.date().format("YYYY-MM")))


table = et.map(per_month).flatten()
url = table.getDownloadURL(filetype="csv", filename="golf_et_monthly",
                           selectors=["course_id", "name", "status", "acres", "month", "et_mm"])
urllib.request.urlretrieve(url, "data/golf_et_monthly.csv")

# One month as an image, on OpenET's own 30 m grid, cut to the box around the courses
july = (openet.filterDate("2024-07-01", "2024-08-01").filterBounds(courses)
              .select("et_ensemble_mad").first())
box = courses.geometry().bounds().buffer(1000).bounds()
grid = july.projection().getInfo()          # the image's own grid: its crs and its transform
url = july.getDownloadURL({"region": box, "crs": grid["crs"], "crs_transform": grid["transform"],
                           "format": "GEO_TIFF"})
urllib.request.urlretrieve(url, "data/et_2024_07.tif")
print("done")
