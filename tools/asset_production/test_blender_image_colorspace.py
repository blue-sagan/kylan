import bpy
img = bpy.data.images.new('PixelTestCS', width=256, height=256, alpha=True)
img.pixels[:] = [0.45, 0.40, 0.35, 1.0] * (256 * 256)
print('BEFORE', list(img.pixels[:4]))
img.colorspace_settings.name = 'sRGB'
print('AFTER', list(img.pixels[:4]))
img.filepath_raw = r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\pixel_test_cs.png'
img.file_format = 'PNG'
img.save()
