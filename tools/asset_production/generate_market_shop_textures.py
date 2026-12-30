import os, random, math
import numpy as np
from PIL import Image, ImageFilter

ROOT = r"C:\KYLAN\godot\assets\architecture\rural_market_shop\textures"
SIZE = 512
MATERIALS = {
    "plaster": ((184,145,99), 0.91, "plaster"),
    "concrete": ((87,87,77), 0.94, "concrete"),
    "paint": ((199,59,23), 0.68, "paint"),
    "cream": ((219,199,153), 0.80, "plaster"),
    "wood": ((71,33,14), 0.82, "wood"),
    "metal": ((61,69,71), 0.52, "metal"),
    "roof": ((51,59,61), 0.64, "metal"),
    "glass": ((31,64,74), 0.16, "glass"),
    "cloth": ((173,31,15), 0.94, "cloth"),
    "dark": ((11,14,13), 0.86, "metal"),
    "produce": ((204,122,20), 0.82, "organic"),
    "green": ((46,87,31), 0.92, "organic"),
}

def tileable_noise(seed, size, blur):
    rng = np.random.default_rng(seed)
    raw = rng.normal(0, 1, (size, size))
    tile = np.tile(raw, (2, 2))
    lo = float(tile.min()); hi = float(tile.max())
    img = Image.fromarray(np.uint8(np.clip((tile-lo)/(hi-lo)*255,0,255)))
    blurred = img.filter(ImageFilter.GaussianBlur(radius=blur))
    a = np.asarray(blurred, dtype=np.float32)
    return (a[:size,:size] - 127.5) / 127.5

os.makedirs(ROOT, exist_ok=True)
for index, (name, (base, roughness, style)) in enumerate(MATERIALS.items()):
    seed = 731 + index * 101
    fine = tileable_noise(seed, SIZE, 1.2)
    medium = tileable_noise(seed+1, SIZE, 6.0)
    broad = tileable_noise(seed+2, SIZE, 18.0)
    yy, xx = np.mgrid[0:SIZE,0:SIZE]
    if style == "plaster":
        streak = np.sin(xx * 0.035 + np.sin(yy*0.012)*1.8) * 0.10
        height = medium*0.25 + broad*0.65 + fine*0.10 + streak
        variation = fine*5.0 + medium*9.0 + broad*6.0 + streak*8.0
    elif style == "wood":
        grain = np.sin(yy*0.11 + np.sin(xx*0.008)*4.0)
        height = grain*0.16 + medium*0.30 + fine*0.08
        variation = grain*9.0 + medium*8.0 + fine*4.0
    elif style == "metal":
        scratches = np.sin(yy*0.7 + np.sin(xx*0.03)*2.0) * 0.06
        height = medium*0.18 + fine*0.12 + scratches
        variation = medium*7.0 + fine*3.0 + scratches*12.0
    elif style == "cloth":
        weave = (np.sin(xx*0.65)*np.sin(yy*0.65))*0.08
        height = weave + medium*0.22 + fine*0.06
        variation = weave*8.0 + medium*5.0 + fine*3.0
    elif style == "glass":
        height = medium*0.08 + fine*0.025
        variation = medium*2.0 + fine*1.0
    else:
        height = medium*0.25 + broad*0.30 + fine*0.08
        variation = medium*8.0 + broad*5.0 + fine*3.0

    base_arr = np.array(base, dtype=np.float32)[None,None,:]
    rgb = np.clip(base_arr + variation[:,:,None], 0, 255).astype(np.uint8)
    Image.fromarray(rgb, "RGB").save(os.path.join(ROOT, name+"_basecolor.png"), optimize=True)

    dx, dy = np.gradient(height)
    nx = -dx * 3.0
    ny = -dy * 3.0
    nz = np.ones_like(nx)
    length = np.sqrt(nx*nx + ny*ny + nz*nz)
    normal = np.stack((nx/length*0.5+0.5, ny/length*0.5+0.5, nz/length*0.5+0.5), axis=-1)
    normal = np.clip(normal*255,0,255).astype(np.uint8)
    Image.fromarray(normal, "RGB").save(os.path.join(ROOT, name+"_normal.png"), optimize=True)

    rough_map = np.clip(roughness*255 + medium*10 + fine*4, 0, 255).astype(np.uint8)
    Image.fromarray(rough_map, "L").save(os.path.join(ROOT, name+"_roughness.png"), optimize=True)
    print(name, "maps generated")
print("TEXTURE_MAPS_OK", len(MATERIALS)*3, "maps", SIZE, "x", SIZE)
