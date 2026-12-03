# USDA's aerial photo (NAIP) over Wynn Golf Course, Las Vegas, for the session's interactive viewer.
# Needs an Earth Engine account (earthengine authenticate). Writes naip_wynn.tif: the latest NAIP
# photo over the box, red, green and blue at 1.2 m, on UTM zone 11N (EPSG:32611), the box aligned to
# OpenET's 30 m cells. The figure script reads the copy in fall-2026/sessions/figures/27-satellite-gee/raw/.
import urllib.request
import ee

ee.Initialize()
box = ee.Geometry.Rectangle([664425, 3998265, 666825, 4000665], "EPSG:32611", False)
naip = (ee.ImageCollection("USDA/NAIP/DOQQ").filterBounds(box)
        .sort("system:time_start", False))
latest = ee.Date(naip.first().get("system:time_start"))
print("NAIP date:", latest.format("YYYY-MM-dd").getInfo())
img = (naip.filterDate(latest.advance(-60, "day"), latest.advance(1, "day"))
       .mosaic().select(["R", "G", "B"]).toByte())
url = img.getDownloadURL({"region": box, "crs": "EPSG:32611",
                          "crs_transform": [1.2, 0, 664425, 0, -1.2, 4000665],
                          "format": "GEO_TIFF"})
urllib.request.urlretrieve(url, "naip_wynn.tif")
