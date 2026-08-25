#!/usr/bin/env python3
"""Build index.html from school_map_data.json (run build_school_map_data.r first)."""
import json
from pathlib import Path

DIR = Path(__file__).resolve().parent
data = json.loads((DIR / "school_map_data.json").read_text(encoding="utf-8"))
data_json = json.dumps(data, separators=(",", ":"))

n_plus = sum(1 for r in data if r["deis_plus"])
n_total = len(data)

html = """<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>DEIS Urban Band 1 &amp; Post Primary Schools</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
<style>
  html, body { margin: 0; padding: 0; height: 100%; font-family: -apple-system, "Segoe UI", sans-serif; }
  #map { position: absolute; top: 0; bottom: 0; width: 100%; }
  .panel {
    position: absolute; top: 12px; right: 12px; z-index: 1000;
    background: #fff; border: 1px solid #ccc; border-radius: 6px;
    padding: 10px 14px; font-size: 13px; box-shadow: 0 2px 8px rgba(0,0,0,0.15);
    max-width: 240px;
  }
  .panel h1 { font-size: 14px; margin: 0 0 6px; }
  .panel .sub { color: #666; font-size: 11.5px; margin-bottom: 8px; }
  .legend-row { display: flex; align-items: center; gap: 7px; margin: 3px 0; }
  .dot { width: 11px; height: 11px; border-radius: 50%; border: 1px solid rgba(0,0,0,0.3); flex: none; }
  .size-row { display: flex; align-items: center; gap: 7px; margin: 3px 0; }
  .size-row .ring { border-radius: 50%; border: 1.5px solid #555; background: transparent; flex: none; }
  .leaflet-popup-content b { display: block; margin-bottom: 2px; }
  .leaflet-popup-content .meta { color: #666; font-size: 12px; }
</style>
</head>
<body>
<div id="map"></div>
<div class="panel">
  <h1>DEIS Urban Band 1 &amp; Post Primary schools</h1>
  <div class="sub">__N_TOTAL__ schools (__N_PLUS__ awarded DEIS Plus)</div>
  <div class="legend-row"><span class="dot" style="background:#C0392B"></span> DEIS Plus</div>
  <div class="legend-row"><span class="dot" style="background:#5B7A94"></span> DEIS, not Plus</div>
  <div class="size-row"><span class="ring" style="width:10px;height:10px"></span> Primary (Urban Band 1)</div>
  <div class="size-row"><span class="ring" style="width:15px;height:15px"></span> Post Primary</div>
</div>
<script>
var SCHOOLS = __DATA_JSON__;

var map = L.map('map').setView([53.4, -7.9], 7);
L.tileLayer('https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png', {
  attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors &copy; <a href="https://carto.com/attributions">CARTO</a>',
  maxZoom: 19
}).addTo(map);

var bounds = [];
SCHOOLS.forEach(function (s) {
  var radius = s.level.indexOf('Post Primary') === 0 ? 7 : 4.5;
  var color = s.deis_plus ? '#C0392B' : '#5B7A94';
  var marker = L.circleMarker([s.lat, s.lon], {
    radius: radius,
    color: '#333',
    weight: 0.6,
    fillColor: color,
    fillOpacity: 0.8
  }).addTo(map);
  marker.bindPopup(
    '<b>' + s.name + '</b>' +
    '<div class="meta">' + s.level + (s.deis_plus ? ' &middot; DEIS Plus' : '') + '<br>' +
    'Roll no. ' + s.roll + '<br>' + s.county + '</div>'
  );
  bounds.push([s.lat, s.lon]);
});
if (bounds.length) map.fitBounds(bounds, { padding: [20, 20] });
</script>
</body>
</html>
"""

html = html.replace("__DATA_JSON__", data_json).replace("__N_TOTAL__", str(n_total)).replace("__N_PLUS__", str(n_plus))
out_path = DIR / "index.html"
out_path.write_text(html, encoding="utf-8")
print(f"wrote {out_path} ({len(html):,} bytes)")
