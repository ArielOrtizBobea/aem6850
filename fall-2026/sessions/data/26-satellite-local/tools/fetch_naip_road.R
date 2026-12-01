# AEM 6850, session 26. Downloads USDA's aerial photo (NAIP) of Pennell St NE beside the corn-trial drone photo, to see
# whether the Census road line or the drone photo is the layer that sits off (slide "The drone photo sits 4 m off").
# Run in the 26-satellite-local folder (open 26-satellite-local.Rproj first):
#   source("tools/fetch_naip_road.R")
# Needs the network, no account. About 30 seconds. A file already on disk is never fetched again.
# Source: Microsoft Planetary Computer, collection naip (USDA Farm Service Agency, National Agriculture Imagery
#   Program), item nc_m_3508104_se_17_030_20250829: 29 August 2025, 0.3 m pixels, NAD83 / UTM zone 17N
#   (EPSG:26917). NAIP is public domain. The asset links are signed anonymously.
#   Checked on 2026-11-30 against the 2022 flight (4 October 2022, 0.6 m): the same result within 1 m.
# Reads: nothing.
# Writes: data/drone/naip_2025_pennell.tif: red, green and blue, 8-bit, 0.3 m, a window of 120 by 90 m around the
#   middle of the road's stretch beside the drone photo.
# Coordinates: NAD83 and WGS 84 differ here by about 1.1 m. The project moves the Census lines from NAD83 to WGS 84
#   with sf's default step, which keeps the same numbers, so the aerial photo's numbers compare with them directly.

# 1). Preliminary ----
  # Clean up workspace and load or install necessary packages if necessary
  rm(list = ls())
  want <- c("terra", "httr2")
  need <- want[!(want %in% installed.packages()[,"Package"])]
  if (length(need)) install.packages(need)
  lapply(want, function(i) require(i, character.only = TRUE))
  rm(want, need)
  terraOptions(progress = 0, memmax = 2)
  setGDALconfig("GDAL_HTTP_USERAGENT", "aem6850-course-data-script")
  misc <- list()
  misc$item <- "nc_m_3508104_se_17_030_20250829"
  misc$out  <- "data/drone/naip_2025_pennell.tif"
  misc$win  <- ext(453066, 453186, 3975790, 3975880)       # 120 x 90 m, UTM zone 17N, centred on the road's middle

# 2). Find the item, sign its link and save the window ----
  if (!file.exists(misc$out)) {
    it <- request("https://planetarycomputer.microsoft.com/api/stac/v1/collections/naip/items") |>
      req_url_path_append(misc$item) |> req_user_agent("aem6850-course-data-script") |>
      req_perform() |> resp_body_json()
    href <- (request("https://planetarycomputer.microsoft.com/api/sas/v1/sign") |>
               req_url_query(href = it$assets$image$href) |> req_user_agent("aem6850-course-data-script") |>
               req_perform() |> resp_body_json())$href
    na <- crop(rast(paste0("/vsicurl/", href))[[1:3]], misc$win)   # red, green, blue (layer 4 is near-infrared)
    names(na) <- c("red", "green", "blue")
    writeRaster(na, misc$out, datatype = "INT1U", gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2"), overwrite = TRUE)
  }
  na <- rast(misc$out)
  na
  cat("file MB:", round(file.size(misc$out) / 1e6, 2), "\n")

# the end ----
