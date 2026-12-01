# AEM 6850, session 26. Downloads a Sentinel-2 image and USDA's aerial photo (NAIP) around the corn-trial drone photo,
# for the zoom from satellite to plane to drone (slide "Pixel size depends on camera and height" and its viewer).
# Run in the 26-satellite-local folder (open 26-satellite-local.Rproj first):
#   source("tools/fetch_zoom.R")
# Needs the network, no account. About 1 minute. A file already on disk is never fetched again.
# Sources: Earth Search by Element 84, collection sentinel-2-l2a, item S2B_17SMV_20241116_0_L2A (16 November 2024,
#   four days after the drone flight; true-colour file, 10 m; "Contains modified Copernicus Sentinel data (2024)").
#   Microsoft Planetary Computer, collection naip, item nc_m_3508104_se_17_030_20250829 (29 August 2025, 0.3 m,
#   NAD83 / UTM zone 17N; public domain). NAD83 and WGS 84 numbers are used as the same, as for the Census lines.
# Reads: nothing.
# Writes: data/zoom/s2_tci_20241116_lenoir.tif (true colour, 10 m, 4 x 4 km around the field),
#         data/zoom/naip_2025_lenoir.tif (red, green, blue, 0.3 m, 600 x 600 m around the field).
# These two files only feed the zoom figure and viewer (_figures-26.R), so the class zip leaves them out.

# 1). Preliminary ----
  # Clean up workspace and load or install necessary packages if necessary
  rm(list = ls())
  want <- c("terra", "rstac", "httr2")
  need <- want[!(want %in% installed.packages()[,"Package"])]
  if (length(need)) install.packages(need)
  lapply(want, function(i) require(i, character.only = TRUE))
  rm(want, need)
  terraOptions(progress = 0, memmax = 2)
  setGDALconfig("GDAL_HTTP_USERAGENT", "aem6850-course-data-script")
  misc <- list()
  misc$centre <- c(453158, 3975758)                         # middle of the drone photo, UTM zone 17N
  misc$s2id   <- "S2B_17SMV_20241116_0_L2A"
  misc$naipid <- "nc_m_3508104_se_17_030_20250829"
  misc$s2out  <- "data/zoom/s2_tci_20241116_lenoir.tif"
  misc$naout  <- "data/zoom/naip_2025_lenoir.tif"
  dir.create("data/zoom", showWarnings = FALSE)
  sq <- function(half) ext(misc$centre[1] - half, misc$centre[1] + half, misc$centre[2] - half, misc$centre[2] + half)

# 2). Sentinel-2, 4 x 4 km ----
  if (!file.exists(misc$s2out)) {
    fs <- (stac("https://earth-search.aws.element84.com/v1") |>
             stac_search(collections = "sentinel-2-l2a", bbox = c(-81.54, 35.91, -81.50, 35.94),
                         datetime = "2024-11-16T00:00:00Z/2024-11-16T23:59:59Z") |>
             post_request())$features
    it  <- fs[[which(sapply(fs, function(f) f$id) == misc$s2id)]]
    tci <- crop(rast(paste0("/vsicurl/", it$assets$visual$href)), sq(2000), datatype = "INT2U")
    writeRaster(clamp(tci, upper = 254), misc$s2out, datatype = "INT1U", gdal = "COMPRESS=DEFLATE", overwrite = TRUE)
  }

# 3). The aerial photo, 600 x 600 m ----
  if (!file.exists(misc$naout)) {
    it <- request("https://planetarycomputer.microsoft.com/api/stac/v1/collections/naip/items") |>
      req_url_path_append(misc$naipid) |> req_user_agent("aem6850-course-data-script") |>
      req_perform() |> resp_body_json()
    href <- (request("https://planetarycomputer.microsoft.com/api/sas/v1/sign") |>
               req_url_query(href = it$assets$image$href) |> req_user_agent("aem6850-course-data-script") |>
               req_perform() |> resp_body_json())$href
    na <- crop(rast(paste0("/vsicurl/", href))[[1:3]], sq(300), datatype = "INT2U")
    names(na) <- c("red", "green", "blue")
    writeRaster(clamp(na, upper = 254), misc$naout, datatype = "INT1U", gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2"),
                overwrite = TRUE)
  }
  rast(misc$s2out); rast(misc$naout)
  cat("MB:", round(file.size(c(misc$s2out, misc$naout)) / 1e6, 1), "\n")

# the end ----
