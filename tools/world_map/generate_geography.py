#!/usr/bin/env python3
"""Build Kivala's deterministic physical geography and exact 68% dense-forest mask."""
from __future__ import annotations

import json
import math
from pathlib import Path

from .generate_map import generate_elevation_121x121

BASE = Path(__file__).resolve().parents[2]
WORLD = BASE / "world"
OUTPUT = BASE / "output"
SIZE = 120
CELL = 0.25
SEED = 20261227

MOUNTAINS = [
    {"id": "mount_kivala", "name": "Mount Kivala", "region": "kivala_highlands",
     "center_km": [9.5, 27.0], "summit_m": 4320, "base_m": 2350, "prominence_m": 1970, "radius_km": 3.4, "type": "volcanic_massif"},
    {"id": "mount_iron", "name": "Mount Iron", "region": "iron_ridge",
     "center_km": [23.5, 25.5], "summit_m": 3290, "base_m": 1650, "prominence_m": 1640, "radius_km": 2.8, "type": "rugged_mountain"},
]

HILLS = [
    ("hill_01","Mwamba Hill",3.0,27.0,"kivala_highlands",420),
    ("hill_02","Eagle Crest",5.5,25.4,"kivala_highlands",360),
    ("hill_03","Kifaru Knoll",13.0,27.0,"kivala_highlands",310),
    ("hill_04","Cloudrest Hill",15.5,25.0,"kivala_highlands",390),
    ("hill_05","Bamboo Rise",2.8,20.8,"ndera_forest",260),
    ("hill_06","Ndera Crown",7.0,22.0,"ndera_forest",340),
    ("hill_07","Misty Ridge",11.0,23.0,"ndera_forest",280),
    ("hill_08","Kijani Hill",14.0,21.5,"ndera_forest",230),
    ("hill_09","Ironcap Rise",20.0,28.0,"iron_ridge",380),
    ("hill_10","Redstone Knoll",26.5,27.5,"iron_ridge",420),
    ("hill_11","Mwamba wa Chuma",28.0,23.0,"iron_ridge",320),
    ("hill_12","Ridgeview Hill",19.5,22.0,"iron_ridge",270),
    ("hill_13","Mavuno View",2.5,15.0,"mavuno",230),
    ("hill_14","Harvest Hill",5.5,12.0,"mavuno",190),
    ("hill_15","Acacia Rise",9.0,14.0,"mavuno",250),
    ("hill_16","Golden Knoll",12.0,11.5,"mavuno",210),
    ("hill_17","Kalo North Hill",15.0,18.5,"kalo_city",180),
    ("hill_18","Kalo West Rise",17.0,15.5,"kalo_city",150),
    ("hill_19","Civic Hill",21.5,16.5,"kalo_city",210),
    ("hill_20","Airport Ridge",23.0,12.0,"kalo_city",170),
    ("hill_21","Red Valley Rim",8.0,7.0,"red_valley",320),
    ("hill_22","Acacia Bluff",11.0,3.0,"red_valley",250),
    ("hill_23","Saltpan Hill",16.0,5.0,"red_valley",290),
    ("hill_24","Riftwatch Rise",21.5,6.0,"red_valley",360),
    ("hill_25","Eastport Bluff",26.0,16.0,"eastport",220),
    ("hill_26","Harbour Hill",27.5,12.5,"eastport",180),
    ("hill_27","Coral Rise",25.8,6.0,"eastport",160),
    ("hill_28","Palmcrest Hill",28.0,3.5,"eastport",140),
    ("hill_29","Riverbend Knoll",4.0,5.0,"mavuno",200),
    ("hill_30","Lookout Hill",8.0,9.5,"mavuno",260),
    ("hill_31","Old Fort Hill",14.0,8.0,"red_valley",240),
    ("hill_32","Sunset Rise",22.0,18.5,"iron_ridge",300),
]
HILLS = [
    {"id": i, "name": n, "center_km": [x, y], "region": r,
     "prominence_m": p, "radius_km": 0.9, "type": "isolated_hill"}
    for i, n, x, y, r, p in HILLS
]

LAKES = [
    {"id":"lake_ndera","name":"Lake Ndera","center_km":[5.0,23.5],"radii_km":[0.85,0.55],"surface_m":2180,"type":"freshwater_montane"},
    {"id":"lake_mavuno","name":"Lake Mavuno","center_km":[4.0,8.0],"radii_km":[0.72,0.48],"surface_m":1120,"type":"freshwater"},
    {"id":"lake_kivala","name":"Lake Kivala Crater","center_km":[11.8,27.0],"radii_km":[0.48,0.36],"surface_m":2860,"type":"crater_lake"},
    {"id":"lake_red_valley","name":"Lake Nyota","center_km":[18.0,4.2],"radii_km":[1.05,0.52],"surface_m":620,"type":"rift_saline"},
    {"id":"lake_iron","name":"Lake Chuma","center_km":[25.7,22.0],"radii_km":[0.55,0.38],"surface_m":1420,"type":"freshwater"},
]

RIVERS = [
    {"id":"river_kivala","name":"Kivala River","class":"major","points_km":[[11.8,27.0],[13.5,21.0],[15.2,18.0],[17.0,15.0],[19.5,13.2],[22.2,12.1],[25.0,11.2],[29.7,10.2]],
     "water_levels_m":[2860,2500,1800,1300,950,500,100,0.5],"width_m":[28,42,48,55,60,75,110,180],"mouth":"eastport_coast"},
    {"id":"river_ndera","name":"Ndera River","class":"major_tributary","points_km":[[2.5,25.0],[4.8,23.2],[7.4,21.0],[9.5,19.5],[11.4,20.1],[13.5,21.0]],
     "water_levels_m":[3500,3300,3100,2850,2650,2500],"width_m":[18,20,22,26,30,42],"mouth":"river_kivala"},
    {"id":"river_mavuno","name":"Mavuno River","class":"major_tributary","points_km":[[2.5,16.5],[5.5,15.2],[8.5,14.3],[11.8,13.8],[15.5,13.4],[19.5,13.2]],
     "water_levels_m":[1700,1500,1300,1180,1050,950],"width_m":[18,22,26,32,38,60],"mouth":"river_kivala"},
    {"id":"river_red","name":"Red River","class":"major","points_km":[[7.0,4.0],[10.5,5.2],[14.5,6.1],[18.5,7.2],[22.5,8.4],[26.5,9.4],[29.7,10.2]],
     "water_levels_m":[1450,1200,980,720,430,120,3],"width_m":[22,24,28,34,45,80,170],"mouth":"eastport_coast"},
    {"id":"river_east","name":"Eastport River","class":"coastal","points_km":[[23.5,27.0],[25.0,24.0],[26.5,21.0],[27.5,18.0],[28.5,15.0],[29.7,12.0]],
     "water_levels_m":[2850,2200,1600,1050,430,2],"width_m":[16,20,25,35,55,130],"mouth":"eastport_coast"},
]

COAST = [[27.0,0.0],[27.5,3.0],[28.0,6.0],[28.7,9.0],[29.15,12.0],[29.3,15.0],[28.8,18.0],[28.9,21.0],[29.4,24.0],[29.1,27.0],[28.7,30.0]]

def lerp(a,b,t):
    return a + (b-a)*t

def coast_x(y):
    for a,b in zip(COAST, COAST[1:]):
        if a[1] <= y <= b[1]:
            return lerp(a[0],b[0],(y-a[1])/(b[1]-a[1]))
    return COAST[0][0] if y < 0 else COAST[-1][0]

def segment_distance(px,py,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]
    den=dx*dx+dy*dy
    t=0.0 if den==0 else max(0.0,min(1.0,((px-a[0])*dx+(py-a[1])*dy)/den))
    qx,qy=a[0]+t*dx,a[1]+t*dy
    return math.hypot(px-qx,py-qy),t

def river_distance_and_level(x,y,river):
    best=(1e9,0.0,0)
    pts,levels=river["points_km"],river["water_levels_m"]
    for i,(a,b) in enumerate(zip(pts,pts[1:])):
        d,t=segment_distance(x,y,a,b)
        if d<best[0]:
            best=(d,lerp(levels[i],levels[i+1],t),i)
    return best

def in_lake(x,y,lake):
    cx,cy=lake["center_km"]; rx,ry=lake["radii_km"]
    return ((x-cx)/rx)**2+((y-cy)/ry)**2 <= 1.0

def smooth_noise(x,y):
    return (0.42*math.sin(x*0.57+0.7)*math.cos(y*0.43-0.3)
            +0.27*math.sin(x*1.21+y*0.61)
            +0.18*math.cos(x*0.31-y*0.82)
            +0.13*math.sin(x*2.4+math.cos(y*1.7)))

def add_peak(elevation, feature, is_mountain):
    cx,cy=feature["center_km"]
    radius=feature["radius_km"]
    for iy in range(121):
        y=iy*CELL
        for ix in range(121):
            x=ix*CELL
            d=math.hypot(x-cx,y-cy)
            if d <= radius*2.2:
                if is_mountain:
                    value=feature["base_m"]+feature["prominence_m"]*math.exp(-2.2*(d/radius)**2)
                    value=min(value,feature["summit_m"])
                else:
                    base=elevation[iy][ix]
                    value=base+feature["prominence_m"]*math.exp(-2.8*(d/radius)**2)
                if is_mountain:
                    elevation[iy][ix]=min(max(elevation[iy][ix],value),feature["summit_m"])
                else:
                    elevation[iy][ix]=max(elevation[iy][ix],value)

def main():
    OUTPUT.mkdir(parents=True,exist_ok=True)
    polygons=json.loads((WORLD/"region_polygons.json").read_text(encoding="utf-8"))
    elevation=generate_elevation_121x121(polygons)
    for hill in HILLS: add_peak(elevation,hill,False)
    for mountain in MOUNTAINS: add_peak(elevation,mountain,True)

    # Sea-level shelf: the east edge is a real ocean inside the playable 30 km boundary.
    for iy in range(121):
        y=iy*CELL
        for ix in range(121):
            x=ix*CELL
            if x>=coast_x(y): elevation[iy][ix]=0.0

    # Carve river valleys into the heightfield, preserving strictly descending water profiles.
    for iy in range(121):
        y=iy*CELL
        for ix in range(121):
            x=ix*CELL
            for river in RIVERS:
                d,level,_=river_distance_and_level(x,y,river)
                if d<0.20:
                    bank=level+min(85.0,d*420.0)
                    elevation[iy][ix]=min(elevation[iy][ix],bank)
    for iy in range(121):
        for ix in range(121): elevation[iy][ix]=max(0.0,min(4500.0,elevation[iy][ix]))
    for feature in MOUNTAINS + HILLS:
        fx,fy=feature["center_km"]
        feature["summit_m"]=round(elevation[round(fy*4)][round(fx*4)])
    (OUTPUT/"elevation.json").write_text(json.dumps(elevation,separators=(",",":")),encoding="utf-8")

    forest_candidates=[]
    forest_mask=[[False]*SIZE for _ in range(SIZE)]
    water_mask=[[False]*SIZE for _ in range(SIZE)]
    river_mask=[[False]*SIZE for _ in range(SIZE)]
    ocean_cells=lake_cells=river_cells=0
    region_polys=polygons
    def region_at(x,y):
        for key,p in region_polys.items():
            v=p.get("vertices_km",[])
            inside=False
            for i in range(len(v)):
                a,b=v[i],v[(i+1)%len(v)]
                if (a["y"]>y)!=(b["y"]>y) and x < (b["x"]-a["x"])*(y-a["y"])/(b["y"]-a["y"])+a["x"]:
                    inside=not inside
            if inside:return key
        return "mavuno"

    landcover=[[""]*SIZE for _ in range(SIZE)]
    for iy in range(SIZE):
        y=(iy+0.5)*CELL
        for ix in range(SIZE):
            x=(ix+0.5)*CELL
            ocean=x>=coast_x(y)
            lake=next((l for l in LAKES if in_lake(x,y,l)),None)
            near_river=any(river_distance_and_level(x,y,r)[0] <= max(r["width_m"])*0.0005+0.055 for r in RIVERS)
            is_river=near_river and not ocean and lake is None
            water=ocean or lake is not None or is_river
            water_mask[iy][ix]=water
            ocean_cells+=int(ocean); lake_cells+=int(lake is not None); river_cells+=int(is_river)
            river_mask[iy][ix]=is_river
            if ocean: landcover[iy][ix]="ocean"
            elif lake: landcover[iy][ix]="lake"
            elif is_river: landcover[iy][ix]="river"
            else:
                region=region_at(x,y)
                # High, coherent forest preference with moist corridors; low-frequency noise
                # avoids checkerboards and creates contiguous, thick forest blocks.
                biases={"ndera_forest":5.2,"kivala_highlands":3.5,"iron_ridge":3.1,
                        "mavuno":1.7,"red_valley":1.35,"eastport":1.15,"kalo_city":0.25}
                score=biases.get(region,1.0)+smooth_noise(x,y)*1.35
                score+=0.55*math.exp(-river_distance_and_level(x,y,RIVERS[0])[0]/1.2)
                score+=0.35*math.sin((x+y)*0.19)
                # Protect the dense capital core and the immediate harbour / industrial belt.
                if region=="kalo_city" and ((x-19.0)/2.7)**2+((y-15.0)/2.0)**2<1.0: score-=8
                if region=="eastport" and x>coast_x(y)-0.45: score-=4
                tie=((ix*73856093)^(iy*19349663)^SEED)&0xffffffff
                forest_candidates.append((score,tie,ix,iy))
                landcover[iy][ix]="pending"
    required=round(SIZE*SIZE*0.68)
    if len(forest_candidates)<required: raise RuntimeError(f"Only {len(forest_candidates)} land cells available for {required} forest cells")
    forest_candidates.sort(reverse=True)
    for _,_,x,y in forest_candidates[:required]:
        forest_mask[y][x]=True
        landcover[y][x]="dense_forest"

    # Remaining land gets readable, region-specific cover classes.
    for iy in range(SIZE):
        y=(iy+0.5)*CELL
        for ix in range(SIZE):
            if landcover[iy][ix]!="pending": continue
            x=(ix+0.5)*CELL; region=region_at(x,y)
            if region=="kalo_city" and ((x-19.0)/3.3)**2+((y-15.0)/2.5)**2<1: landcover[iy][ix]="urban"
            elif region=="mavuno": landcover[iy][ix]="farmland" if smooth_noise(x,y)>-0.25 else "savanna"
            elif region=="red_valley": landcover[iy][ix]="wetland" if y<7.5 else "scrub"
            elif region=="eastport": landcover[iy][ix]="coastal_woodland" if x<coast_x(y)-0.7 else "beach"
            elif region=="kalo_city": landcover[iy][ix]="urban_fringe"
            else: landcover[iy][ix]="highland_grassland"

    forest_cells=sum(sum(row) for row in forest_mask)
    if forest_cells!=required: raise RuntimeError(f"Forest mask count mismatch: {forest_cells}/{required}")
    total=SIZE*SIZE
    ocean_area=ocean_cells*CELL*CELL
    geography={
        "world":{"name":"Kivala","dimensions_km":[30,30],"area_km2":900,"seed":SEED,"coordinate_system":"southwest-origin; x east; y north; elevation metres ASL"},
        "ocean":{"id":"kivala_eastern_ocean","name":"Kivala Ocean","coastline_km":COAST,"area_km2":round(ocean_area,3),"shoreline":"irregular_eastern_coast","features":["sandy_beaches","rocky_headlands","estuaries","tidal_flats","mangrove_bays"]},
        "mountains":MOUNTAINS,"hills":HILLS,"lakes":LAKES,"rivers":RIVERS,
        "landcover":{"width":SIZE,"height":SIZE,"cell_size_m":250,"total_cells":total,"forest_cells":forest_cells,"forest_percent":round(forest_cells/total*100,2),"forest_area_km2":round(forest_cells*CELL*CELL,2),"forest_character":"dense_multilayer","forest_layers":["emergent_canopy","closed_upper_canopy","midstory","bamboo_and_palm_understory","ferns_vines_and_groundcover"],"ocean_cells":ocean_cells,"lake_cells":lake_cells,"river_cells":river_cells,"classes":sorted({v for row in landcover for v in row})},
        "forest_ecology":{"canopy_cover_percent":92,"tree_density_per_hectare":650,"canopy_height_m":[18,45],"emergent_height_m":[45,62],"understory_density":"very_dense","ground_cover_percent":88,"typical_visibility_m":[6,18],"layers":["emergent_canopy","closed_upper_canopy","midstory","bamboo_and_palm_understory","ferns_vines_and_groundcover"],"vegetation_types":["montane_evergreen","tropical_broadleaf","bamboo_groves","riparian_gallery_forest","coastal_forest","mangrove"]},
        "forest_mask":forest_mask,"water_mask":water_mask,"river_mask":river_mask,"landcover_raster":landcover,
        "notes":["Exactly two named major mountains and exactly 32 named hills.","Forest coverage is exactly 68% of all 14,400 landcover cells, not 68% of land-only cells.","Water masks are excluded from the forest mask.","Rivers are authored as descending source-to-mouth networks."]
    }
    (OUTPUT/"geography.json").write_text(json.dumps(geography,separators=(",",":")),encoding="utf-8")
    print(f"Geography generated: {len(MOUNTAINS)} mountains, {len(HILLS)} hills, {len(LAKES)} lakes, {len(RIVERS)} rivers")
    print(f"Ocean: {ocean_area:.2f} km2 | dense forest: {forest_cells}/{total} cells = {forest_cells/total*100:.2f}% ({forest_cells*CELL*CELL:.2f} km2)")
    print(f"Landcover classes: {geography['landcover']['classes']}")
    print(f"Elevation range: {min(map(min,elevation)):.1f} to {max(map(max,elevation)):.1f} m")
    generate_svg(geography,polygons)

def generate_svg(data,polygons):
    # The 30 km land footprint is shown at full scale with a 5 km eastern
    # Indian Ocean cartographic margin. The JSON geography remains untouched.
    w,h=2600,2400
    pad=100
    ocean_margin_km=5
    scale=(w-2*pad)/(30+ocean_margin_km)
    map_right=pad+30*scale
    map_bottom=pad+30*scale

    def xy(x,y):
        return (pad+x*scale,pad+(30-y)*scale)

    colors={"ocean":"#1f6f91","lake":"#3e9fba","river":"#50b7d2","dense_forest":"#174d32","urban":"#777c82","urban_fringe":"#99977f","farmland":"#c5a45b","savanna":"#a9a05d","wetland":"#637e56","scrub":"#9b8c62","coastal_woodland":"#47724c","beach":"#d8c18a","highland_grassland":"#8a9a69"}
    parts=[
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">',
        '<title>Kivala master physical geography — 30 km land map with eastern Indian Ocean margin</title>',
        '<rect width="100%" height="100%" fill="#e8e3d4"/>',
        f'<rect id="ocean-margin" x="{map_right:.1f}" y="{pad}" width="{ocean_margin_km*scale:.1f}" height="{30*scale:.1f}" fill="#1f6f91"/>',
        f'<text x="{w/2:.1f}" y="52" text-anchor="middle" font-family="Arial" font-size="36" font-weight="bold" fill="#182c2a">KIVALA — MASTER PHYSICAL GEOGRAPHY</text>'
    ]

    raster=data["landcover_raster"]
    for iy,row in enumerate(raster):
        start=0
        last=row[0]
        for ix in range(1,SIZE+1):
            val=row[ix] if ix<SIZE else None
            if val!=last:
                x0,y0=xy(start*CELL,(iy+1)*CELL)
                x1,y1=xy(ix*CELL,iy*CELL)
                parts.append(f'<rect x="{x0:.1f}" y="{y0:.1f}" width="{x1-x0:.1f}" height="{y1-y0:.1f}" fill="{colors.get(last,"#888")}"/>')
                start=ix
                last=val

    # Hypsometric tint: subtle elevation bands retain the underlying biome colours.
    elevation=json.loads((OUTPUT/"elevation.json").read_text(encoding="utf-8"))
    if isinstance(elevation,dict):
        elevation=elevation.get("elevation_m",elevation.get("elevation"))
    cell_px=CELL*scale
    elevation_bands=[
        (250,"#d9bd85"),(500,"#c7a86b"),(1000,"#b4a36f"),
        (1500,"#91a078"),(2000,"#71937a"),(2500,"#638b83"),
        (3000,"#88958f"),(3500,"#b2b7b0"),(4321,"#e8e5dc")
    ]
    band_paths={colour:[] for _limit,colour in elevation_bands}
    for iy in range(SIZE):
        for ix in range(SIZE):
            average=(elevation[iy][ix]+elevation[iy][ix+1]+elevation[iy+1][ix+1]+elevation[iy+1][ix])/4.0
            for limit,colour in elevation_bands:
                if average<limit:
                    x=pad+ix*cell_px
                    y=pad+(30-(iy+1)*CELL)*scale
                    band_paths[colour].append(f"M{x:.1f},{y:.1f}h{cell_px:.1f}v{cell_px:.1f}h-{cell_px:.1f}Z")
                    break
    parts.append('<g id="hypsometric-relief" opacity=".18">')
    for limit,colour in elevation_bands:
        path_data="".join(band_paths[colour])
        if path_data:
            parts.append(f'<path d="{path_data}" fill="{colour}" fill-rule="nonzero"><title>Terrain below {limit} metres</title></path>')
    parts.append('</g>')

    # Marching-squares contours from the existing 250 m elevation lattice.
    contour_segments={level:[] for level in range(250,4500,250)}
    water_classes={"ocean","lake","river"}
    for iy in range(SIZE):
        for ix in range(SIZE):
            if data["landcover_raster"][iy][ix] in water_classes:
                continue
            values=[
                elevation[iy][ix],
                elevation[iy][ix+1],
                elevation[iy+1][ix+1],
                elevation[iy+1][ix]
            ]
            positions=[
                xy(ix*CELL,iy*CELL),
                xy((ix+1)*CELL,iy*CELL),
                xy((ix+1)*CELL,(iy+1)*CELL),
                xy(ix*CELL,(iy+1)*CELL)
            ]
            for level in contour_segments:
                intersections=[]
                for edge in range(4):
                    next_edge=(edge+1)%4
                    va=float(values[edge])
                    vb=float(values[next_edge])
                    if (va<level<=vb) or (vb<level<=va):
                        fraction=(level-va)/(vb-va)
                        ax,ay=positions[edge]
                        bx,by=positions[next_edge]
                        intersections.append((ax+(bx-ax)*fraction,ay+(by-ay)*fraction))
                if len(intersections)==2:
                    contour_segments[level].append(intersections)
                elif len(intersections)==4:
                    contour_segments[level].append((intersections[0],intersections[1]))
                    contour_segments[level].append((intersections[2],intersections[3]))
    parts.append('<g id="elevation-contours" fill="none" stroke="#3c3a32" opacity=".48">')
    for level,segments in contour_segments.items():
        commands=[]
        for (ax,ay),(bx,by) in segments:
            commands.append(f"M{ax:.1f},{ay:.1f}L{bx:.1f},{by:.1f}")
        if commands:
            width="2.4" if level%1000==0 else "1.35"
            parts.append(f'<path d="{"".join(commands)}" stroke-width="{width}"><title>{level} metre elevation contour</title></path>')
    parts.append('</g>')

    for key,p in polygons.items():
        pts=" ".join(f'{xy(v["x"],v["y"])[0]:.1f},{xy(v["x"],v["y"])[1]:.1f}' for v in p.get("vertices_km",[]))
        if pts:
            parts.append(f'<polygon points="{pts}" fill="none" stroke="#263a31" stroke-width="2" stroke-dasharray="9 6" opacity=".78"/>')

    coastline_pts=" ".join(f'{xy(x,y)[0]:.1f},{xy(x,y)[1]:.1f}' for x,y in COAST)
    parts.append(f'<polyline id="coastline" points="{coastline_pts}" fill="none" stroke="#f4e4b6" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>')

    for lake in LAKES:
        x,y=xy(*lake["center_km"])
        rx,ry=lake["radii_km"]
        parts.append(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx*scale:.1f}" ry="{ry*scale:.1f}" fill="#3e9fba" stroke="#d9f3f7" stroke-width="3"/>')
        parts.append(f'<text x="{x:.1f}" y="{y-ry*scale-11:.1f}" text-anchor="middle" font-family="Arial" font-size="17" fill="#123d50" stroke="#e8e3d4" stroke-width="3" paint-order="stroke">{lake["name"]}</text>')

    for river in RIVERS:
        pts=" ".join(f'{xy(*p)[0]:.1f},{xy(*p)[1]:.1f}' for p in river["points_km"])
        parts.append(f'<polyline points="{pts}" fill="none" stroke="#50b7d2" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>')
        mx,my=xy(*river["points_km"][len(river["points_km"])//2])
        parts.append(f'<text x="{mx+11:.1f}" y="{my-11:.1f}" font-family="Arial" font-size="15" fill="#d9f3f7" stroke="#1f6f91" stroke-width="3" paint-order="stroke">{river["name"]}</text>')

    for mountain in MOUNTAINS:
        x,y=xy(*mountain["center_km"])
        parts.append(f'<path d="M{x-35:.1f},{y+26:.1f} L{x:.1f},{y-41:.1f} L{x+36:.1f},{y+26:.1f} Z" fill="#6d6c64" stroke="#f1eee3" stroke-width="3"/>')
        parts.append(f'<text x="{x:.1f}" y="{y-52:.1f}" text-anchor="middle" font-family="Arial" font-size="21" font-weight="bold" fill="#202b25" stroke="#e8e3d4" stroke-width="4" paint-order="stroke">{mountain["name"]} {mountain["summit_m"]}m</text>')

    for index,hill in enumerate(HILLS,1):
        x,y=xy(*hill["center_km"])
        number=hill["id"].split("_")[-1]
        parts.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="8" fill="#e4b95c" stroke="#493d25" stroke-width="2"/>')
        parts.append(f'<text x="{x+10:.1f}" y="{y-8:.1f}" font-family="Arial" font-size="12" font-weight="bold" fill="#2b271b" stroke="#e8e3d4" stroke-width="3" paint-order="stroke">{number}</text>')

    region_labels=[("KALO CITY",19,15),("MAVUNO",7,10),("NDERA FOREST",7,19),("KIVALA HIGHLANDS",8,29),("EASTPORT",27,10),("RED VALLEY",17,5),("IRON RIDGE",24,28)]
    for label,x,y in region_labels:
        tx,ty=xy(x,y)
        parts.append(f'<text x="{tx:.1f}" y="{ty:.1f}" text-anchor="middle" font-family="Arial" font-size="24" font-weight="bold" fill="#f4f0df" stroke="#26352b" stroke-width="4" paint-order="stroke">{label}</text>')

    # A legible one-kilometre grid and matching coordinate ticks.
    for km in range(31):
        gx0,gy0=xy(km,0)
        gx1,gy1=xy(km,30)
        hx0,hy0=xy(0,km)
        hx1,hy1=xy(30,km)
        parts.append(f'<line x1="{gx0:.1f}" y1="{gy0:.1f}" x2="{gx1:.1f}" y2="{gy1:.1f}" stroke="#f2ecdc" stroke-width="1.3" opacity=".28"/>')
        parts.append(f'<line x1="{hx0:.1f}" y1="{hy0:.1f}" x2="{hx1:.1f}" y2="{hy1:.1f}" stroke="#f2ecdc" stroke-width="1.3" opacity=".28"/>')
        parts.append(f'<text x="{gx0:.1f}" y="{pad-10}" text-anchor="middle" font-family="Arial" font-size="11" fill="#24352c">{km}</text>')
        parts.append(f'<text x="{pad-14}" y="{hy0+4:.1f}" text-anchor="end" font-family="Arial" font-size="11" fill="#24352c">{km}</text>')

    legend_x=map_right+10
    legend_y=pad+210
    parts.append(f'<g id="legend" transform="translate({legend_x} {legend_y})"><rect width="320" height="252" rx="12" fill="#f5f1e5" fill-opacity=".96" stroke="#263a31" stroke-width="2"/><text x="18" y="30" font-family="Arial" font-size="20" font-weight="bold" fill="#182c2a">MAP LEGEND</text><text x="18" y="62" font-family="Arial" font-size="16" fill="#182c2a">Dense multilayer forest — 68%</text><text x="18" y="88" font-family="Arial" font-size="16" fill="#182c2a">Ocean, lakes and rivers</text><text x="18" y="114" font-family="Arial" font-size="16" fill="#182c2a">Urban, farmland and wetlands</text><text x="18" y="140" font-family="Arial" font-size="16" fill="#182c2a">2 major mountains</text><text x="18" y="166" font-family="Arial" font-size="16" fill="#182c2a">32 numbered and named hills</text><text x="18" y="192" font-family="Arial" font-size="16" fill="#182c2a">5 rivers · 5 lakes · 7 regions</text><text x="18" y="216" font-family="Arial" font-size="16" fill="#182c2a">1 km grid · 5 km scale bar</text><text x="18" y="240" font-family="Arial" font-size="16" fill="#182c2a">SCALE: 30 km map span</text></g>')

    # The sea-margin index lists every named hill; map markers use matching IDs.
    hill_panel_x=map_right+9
    hill_panel_y=pad+480
    hill_panel_width=ocean_margin_km*scale-18
    parts.append(f'<g id="hill-index" transform="translate({hill_panel_x:.1f} {hill_panel_y:.1f})"><rect width="{hill_panel_width:.1f}" height="420" rx="10" fill="#f5f1e5" fill-opacity=".96" stroke="#263a31" stroke-width="2"/><text x="12" y="26" font-family="Arial" font-size="17" font-weight="bold" fill="#182c2a">NAMED HILLS (32)</text>')
    for index,hill in enumerate(HILLS,1):
        column=0 if index<=16 else 1
        row=(index-1)%16
        x=10+column*(hill_panel_width/2)
        y=54+row*21
        number=hill["id"].split("_")[-1]
        parts.append(f'<text x="{x:.1f}" y="{y:.1f}" font-family="Arial" font-size="11.5" fill="#182c2a">{number} {hill["name"]}</text>')
    parts.append('</g>')

    north_x=map_right+ocean_margin_km*scale*0.5
    parts.append(f'<g id="north-arrow"><text x="{north_x:.1f}" y="{pad+38}" text-anchor="middle" font-family="Arial" font-size="22" font-weight="bold" fill="#f4f0df">N</text><path d="M{north_x:.1f},{pad+50} L{north_x-17:.1f},{pad+100} L{north_x:.1f},{pad+88} L{north_x+17:.1f},{pad+100} Z" fill="#f4f0df" stroke="#163d52" stroke-width="3"/></g>')
    parts.append(f'<text x="{north_x:.1f}" y="{pad+165}" text-anchor="middle" font-family="Arial" font-size="17" font-weight="bold" fill="#eaf2f5">INDIAN OCEAN</text>')

    # Five-kilometre alternating scale bar in the lower map margin.
    scale_x=pad+18
    scale_y=map_bottom+58
    segment=scale
    parts.append('<g id="scale-bar-5km">')
    for part in range(5):
        fill="#263a31" if part%2==0 else "#f5f1e5"
        parts.append(f'<rect x="{scale_x+part*segment:.1f}" y="{scale_y:.1f}" width="{segment:.1f}" height="15" fill="{fill}" stroke="#263a31" stroke-width="2"/>')
    parts.append(f'<text x="{scale_x:.1f}" y="{scale_y+37:.1f}" font-family="Arial" font-size="17" fill="#24352c">0</text><text x="{scale_x+5*segment:.1f}" y="{scale_y+37:.1f}" text-anchor="end" font-family="Arial" font-size="17" fill="#24352c">5 km</text></g>')

    parts.append(f'<rect x="{pad}" y="{pad}" width="{30*scale:.1f}" height="{30*scale:.1f}" fill="none" stroke="#25372e" stroke-width="4"/>')
    parts.append(f'<text x="{pad}" y="{map_bottom+128:.1f}" font-family="Arial" font-size="17" fill="#24352c">30 km × 30 km land footprint · 900 km² · 68% dense forest · 2 mountains · 32 hills</text>')
    parts.append('</svg>')
    (OUTPUT/"map.svg").write_text("\n".join(parts),encoding="utf-8")

if __name__=="__main__":
    main()
