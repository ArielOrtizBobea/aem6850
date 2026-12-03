# Surface water around Lake Mead from the JRC Global Surface Water map (Pekel et al., Nature, 2016),
# read through Earth Engine's Python client. Needs an Earth Engine account (earthengine authenticate).
# Writes the two bands the slides draw, occurrence (% of months with water) and transition (the change
# between the first and the last year, 1984 and 2021), at 60 m, to gsw_lake_mead.tif.
# The session's figure script reads the copy in fall-2026/sessions/figures/27-satellite-gee/raw/.
import urllib.request
import ee

ee.Initialize()
gsw = ee.Image("JRC/GSW1_4/GlobalSurfaceWater")
box = ee.Geometry.Rectangle([-114.95, 35.95, -114.05, 36.55], None, False)
img = gsw.select(["occurrence", "transition"]).unmask(0).toByte()
url = img.getDownloadURL({"region": box, "scale": 60, "crs": "EPSG:32611", "format": "GEO_TIFF"})
urllib.request.urlretrieve(url, "gsw_lake_mead.tif")
