# DEIS Urban Band 1 & Post Primary Schools Map

A lightweight Leaflet map of all Irish DEIS **Primary Urban Band 1** and
**Post Primary** schools (2025/26), colour-coded by whether the school was
awarded **DEIS Plus**.

**Live map:** https://barraroantree.github.io/deis-plus-map/

## Data sources

- `DEIS_Schools_2025_26.xls` — official DEIS School Support Programme lists
  for 2025/26 (`Primary Urban Band 1` and `Post Primary` sheets), Department
  of Education.
- `20260721_DEIS_Plus_Schools.xlsx` — schools awarded DEIS Plus (`Primary`
  and `Post Primary` sheets), matched to the lists above by roll number.
- School coordinates: the Department of Education's own published ArcGIS
  feature layer ("Schools Map_WFL1", owner `statistics_unit_DOE`), pulled
  live via its public REST API — the authoritative national roll-number-keyed
  school locations dataset. 534 of 537 schools matched by roll number (99.4%);
  the 3 unmatched are printed as a warning when the build script runs.

## Rebuilding

```
Rscript build_school_map_data.r   # -> school_map_data.json
python3 build_school_map.py       # -> index.html
```

Requires R packages `readxl`, `dplyr`, `httr`, `jsonlite`.

## Stack

Single self-contained `index.html`: [Leaflet](https://leafletjs.com/) loaded
from a CDN, [CARTO](https://carto.com/) Positron basemap tiles, no build
step or server beyond static file hosting.
