# Evapotranspiration inside each golf course and in a ring around it, by month, 2019 to 2025.
# The ring is the land within 500 m of the course outline, minus every golf course. It shares the
# course's weather, so the course minus its ring nets out a hot or a cool year.
# Needs an Earth Engine account (earthengine authenticate). Run from the project folder:
#   python3 tools/golf_ring_et.py
# Writes data/golf_ring_et_monthly.csv (course_id, name, status, month, et_ring_mm).
import urllib.request
import ee

ee.Initialize()
courses = ee.FeatureCollection("projects/landsat-et-extraction/assets/lv_golf_courses")
all_golf = courses.geometry().buffer(30)           # every course, with a one-cell margin

def ring(course):
    g = course.geometry()
    r = g.buffer(500).difference(all_golf, 1)
    return course.setGeometry(r)

rings = courses.map(ring)
et = (ee.ImageCollection("projects/openet/assets/ensemble/conus/gridmet/monthly/v2_1")
      .filterDate("2019-01-01", "2026-01-01").filterBounds(courses).select("et_ensemble_mad"))

def per_month(image):
    rows = image.reduceRegions(collection=rings, reducer=ee.Reducer.mean().setOutputs(["et_ring_mm"]), scale=30)
    return rows.map(lambda f: f.set("month", image.date().format("YYYY-MM")).setGeometry(None))

table = et.map(per_month).flatten()
url = table.getDownloadURL(filetype="csv", filename="golf_ring_et_monthly",
                           selectors=["course_id", "name", "status", "month", "et_ring_mm"])
urllib.request.urlretrieve(url, "data/golf_ring_et_monthly.csv")
print("done")
