# Build data for a Leaflet map of DEIS Urban Band 1 (primary) + Post Primary
# schools, coloured by whether they were awarded DEIS Plus.
# ------------------------------------------------------------------------------
#
# Sources:
# - DEIS_Schools_2025_26.xls: official DEIS School Support Programme lists for
#   2025/26 ("Primary Urban Band 1" and "Post Primary" sheets). No coordinates.
# - 20260721_DEIS_Plus_Schools.xlsx: schools awarded DEIS Plus ("Primary" and
#   "Post Primary" sheets), matched by roll number.
# - School coordinates: the Department of Education's own published ArcGIS
#   feature layer ("Schools Map_WFL1", owner statistics_unit_DOE, item
#   e71d0ca28fc54513b9a169dac2ebc28d on arcgis.com) -- Roll_Number, Latitude,
#   Longitude, School, County. Pulled live below (3,938 schools nationally;
#   paginated, the service caps at 2,000 records per request).
#
# Output: school_map_data.json, one row per Urban Band 1 / Post Primary DEIS
# school with lat/lon and deis_plus flag, for map.html to embed directly.

library(readxl)
library(dplyr)
library(httr)
library(jsonlite)

DATA_DIR <- "."

# ---- Pull school locations from the DoE ArcGIS feature layer --------------

fields <- "Roll_Number,School,County,Latitude,Longitude,School_Type"
base_url <- "https://services-eu1.arcgis.com/9HteQxumPOXiqlpG/arcgis/rest/services/Schools_Map_WFL1/FeatureServer/0/query"

fetch_page <- function(offset) {
  resp <- GET(base_url, query = list(
    where = "1=1", outFields = fields, resultOffset = offset,
    resultRecordCount = 2000, f = "json"
  ))
  stop_for_status(resp)
  parsed <- content(resp, as = "parsed", simplifyVector = TRUE)
  parsed$features$attributes
}

message("Fetching school locations from the Department of Education ArcGIS layer...")
locations <- bind_rows(fetch_page(0), fetch_page(2000))
message(sprintf("  %d schools fetched nationally", nrow(locations)))

# Normalise roll numbers: strip ASCII whitespace AND non-breaking spaces
# (U+00A0), which trimws() alone doesn't catch -- one DEIS Post Primary roll
# number in the source workbook has a trailing U+00A0 that silently broke a
# naive join.
clean_roll <- function(x) toupper(gsub("[\\s ]+$|^[\\s ]+", "", x, perl = TRUE))

locations <- locations %>%
  transmute(roll = clean_roll(Roll_Number), name = School, county = County,
            lat = Latitude, lon = Longitude)

# ---- Load the two DEIS school lists (Urban Band 1 primary + Post Primary) --

ub1 <- read_excel(file.path(DATA_DIR, "DEIS_Schools_2025_26.xls"), sheet = "Primary Urban Band 1", skip = 1)
names(ub1) <- make.names(names(ub1))
ub1 <- ub1 %>% transmute(roll = clean_roll(Roll.Number), school_name = School.Name, level = "Primary (Urban Band 1)")

pp <- read_excel(file.path(DATA_DIR, "DEIS_Schools_2025_26.xls"), sheet = "Post Primary", skip = 1)
names(pp) <- make.names(names(pp))
pp <- pp %>% transmute(roll = clean_roll(Roll.Number), school_name = School.Name, level = "Post Primary")

deis_schools <- bind_rows(ub1, pp)
message(sprintf("DEIS list: %d Urban Band 1 primary + %d Post Primary = %d schools", nrow(ub1), nrow(pp), nrow(deis_schools)))

# ---- DEIS Plus roll numbers (both sheets -- Plus was awarded at both levels) --

plus_pri <- read_excel(file.path(DATA_DIR, "20260721_DEIS_Plus_Schools.xlsx"), sheet = "Primary")
plus_pp <- read_excel(file.path(DATA_DIR, "20260721_DEIS_Plus_Schools.xlsx"), sheet = "Post Primary")
deis_plus_rolls <- clean_roll(c(plus_pri$ROLL_NO, plus_pp$ROLL_NO))
message(sprintf("DEIS Plus: %d schools (both levels combined)", length(deis_plus_rolls)))

# ---- Join --------------------------------------------------------------------

map_data <- deis_schools %>%
  left_join(locations, by = "roll") %>%
  mutate(deis_plus = roll %in% deis_plus_rolls)

n_missing <- sum(is.na(map_data$lat))
if (n_missing > 0) {
  message(sprintf("WARNING: %d of %d schools had no coordinate match and are excluded from the map:", n_missing, nrow(map_data)))
  print(map_data %>% filter(is.na(lat)) %>% select(roll, school_name, level))
}
map_data <- map_data %>% filter(!is.na(lat))

message(sprintf(
  "Final map data: %d schools (%d DEIS Plus, %d not) -- %d Urban Band 1, %d Post Primary",
  nrow(map_data), sum(map_data$deis_plus), sum(!map_data$deis_plus),
  sum(map_data$level == "Primary (Urban Band 1)"), sum(map_data$level == "Post Primary")
))

out <- map_data %>%
  transmute(
    roll, name = coalesce(name, school_name), county, level, deis_plus,
    lat = round(lat, 5), lon = round(lon, 5)
  )

write_json(out, file.path(DATA_DIR, "school_map_data.json"), auto_unbox = TRUE, pretty = TRUE)
message("Wrote ", file.path(DATA_DIR, "school_map_data.json"))
