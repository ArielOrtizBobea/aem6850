# Water leaving Badlands Golf Club, which closed in 2016, and its 500 m ring, each year 2000 to 2025, from OpenET.
# Needs an Earth Engine account (earthengine authenticate). Run from the project folder:
#   python3 tools/badlands_history.py
# Writes data/badlands_yearly.csv (year, n_months, et_course_mm, et_ring_mm).
import urllib.request
import ee

ee.Initialize()
courses = ee.FeatureCollection("projects/landsat-et-extraction/assets/lv_golf_courses")
bad = courses.filter(ee.Filter.eq("name", "Badlands Golf Club")).geometry()
ring = bad.buffer(500).difference(courses.geometry().buffer(30), 1)
zones = ee.FeatureCollection([ee.Feature(bad, {"zone": "course"}), ee.Feature(ring, {"zone": "ring"})])
et = (ee.ImageCollection("projects/openet/assets/ensemble/conus/gridmet/monthly/v2_1")
      .filterBounds(bad).select("et_ensemble_mad"))

def year_sum(y):
    y = ee.Number(y)
    c = et.filter(ee.Filter.calendarRange(y, y, "year"))
    s = c.sum()
    rows = s.reduceRegions(collection=zones, reducer=ee.Reducer.mean().setOutputs(["et_mm"]), scale=30)
    return rows.map(lambda f: f.set({"year": y, "n_months": c.size()}).setGeometry(None))

table = ee.FeatureCollection(ee.List.sequence(2000, 2025).map(year_sum)).flatten()
url = table.getDownloadURL(filetype="csv", filename="badlands_yearly",
                           selectors=["year", "zone", "n_months", "et_mm"])
urllib.request.urlretrieve(url, "data/badlands_yearly.csv")
print("done")
