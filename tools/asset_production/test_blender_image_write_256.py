import bpy
from array import array
img = bpy.data.images.new('PixelTest256', width=256, height=256, alpha=True)
values = array('f', [0.45, 0.40, 0.35, 1.0] * (256 * 256))
print('LEN', len(values), 'FIRST', list(values[:8]))
img.pixels[:] = list(values)
print('PIXELS', list(img.pixels[:8]))
img.filepath_raw = r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\pixel_test_256.png'
img.file_format = 'PNG'
img.save()
