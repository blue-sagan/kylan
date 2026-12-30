#!/usr/bin/env python3
"""Generate SVG world map from canonical data."""
import json
from pathlib import Path

sectors = json.loads(Path('output/sectors.json').read_text())
polygons = json.loads(Path('world/region_polygons.json').read_text())

svg_width = 1600
svg_height = 1600
scale = svg_width / 30  # 1 km = svg_width/30 pixels

svg_lines = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{svg_width}" height="{svg_height}">']

# Draw grid lines (1 km intervals)
for i in range(31):
    x = i * scale
    svg_lines.append(f'  <line x1="{x}" y1="0" x2="{x}" y2="{svg_height}" stroke="#cccccc" stroke-width="0.5"/>')
    y = i * scale
    svg_lines.append(f'  <line x1="0" y1="{y}" x2="{svg_width}" y2="{y}" stroke="#cccccc" stroke-width="0.5"/>')

# Draw region polygons
colors = {
    'kalo_city': '#ff6b6b',
    'mavuno': '#4ecdc4',
    'ndera_forest': '#2a9d8f',
    'kivala_highlands': '#e9c46a',
    'eastport': '#f4a261',
    'red_valley': '#e76f51',
    'iron_ridge': '#264653'
}

for region_key, color in colors.items():
    poly = next(p for key, p in polygons.items() if key == region_key)
    verts = poly['vertices_km']
    svg_verts = []
    for v in verts:
        sx = v['x'] * scale
        sy = (30 - v['y']) * scale
        svg_verts.append(f"{sx},{sy}")
    svg_verts_str = " ".join(svg_verts)
    svg_lines.append(f'  <polygon points="{svg_verts_str}" fill="{color}" fill-opacity="0.3" stroke="{color}" stroke-width="1"/>')
    # Add region label at centroid
    cx = sum(v['x'] for v in verts) / len(verts) * scale
    cy = (30 - sum(v['y'] for v in verts) / len(verts)) * scale
    svg_lines.append(f'  <text x="{cx}" y="{cy}" font-family="sans-serif" font-size="14" fill="{color}">{region_key.replace("_", " ").title()}</text>')

# Add boundary rectangle
svg_lines.append(f'  <rect x="0" y="0" width="{svg_width}" height="{svg_height}" fill="none" stroke="#000000" stroke-width="2"/>')

# Add 30 km grid labels
for i in range(31):
    x = i * scale
    svg_lines.append(f'  <text x="{x}" y="{svg_height - 5}" font-family="sans-serif" font-size="8" fill="#000000">{i}</text>')
    y = i * scale
    svg_lines.append(f'  <text x="5" y="{y}" font-family="sans-serif" font-size="8" fill="#000000">{i}</text>')

svg_lines.append('</svg>')

(Path('output/map.svg').write_text('\n'.join(svg_lines)))
print("SVG generated: output/map.svg")