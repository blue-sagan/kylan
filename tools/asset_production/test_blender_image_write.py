import bpy
img = bpy.data.images.new('PixelTest', width=16, height=16, alpha=True)
values = [0.45, 0.40, 0.35, 1.0] * (16 * 16)
img.pixels[:] = values
print('PIXELS_BEFORE', list(img.pixels[:8]))
img.filepath_raw = r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\pixel_test.png'
img.file_format = 'PNG'
img.save()
print('PIXELS_AFTER', list(img.pixels[:8]))
