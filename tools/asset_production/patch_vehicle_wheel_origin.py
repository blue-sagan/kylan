from pathlib import Path
p=Path(r"C:\KYLAN\tools\asset_production\build_kivala_utility_4x4.py")
t=p.read_text(encoding="utf-8")
old='''wheel_path=os.path.join(OUT,"kivala_utility_4x4_wheel.glb")
export_selection(wheel_assemblies[0],wheel_path)
'''
new='''wheel_path=os.path.join(OUT,"kivala_utility_4x4_wheel.glb")
# Center the reusable wheel asset at its own origin before export. The editable
# source .blend was already saved with all four wheels in vehicle positions.
wheel_center=Vector((-0.96,1.45,0.43))
for wheel_object in wheel_assemblies[0]:
    wheel_object.location -= wheel_center
export_selection(wheel_assemblies[0],wheel_path)
'''
assert t.count(old)==1
p.write_text(t.replace(old,new,1),encoding="utf-8")
print("WHEEL_EXPORT_ORIGIN_FIX_OK")
