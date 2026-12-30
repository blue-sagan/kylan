from pathlib import Path
p=Path(r"C:\KYLAN\godot\scenes\assets\nderaforest_bandit_hideout.tscn")
t=p.read_bytes().decode("utf-8-sig").replace("\r\n","\n")
old="size = Vector3(12.2, 0.32, 0.28)"
assert t.count(old)==1
t=t.replace(old,"size = Vector3(4.8, 0.32, 0.28)",1)
oldnode='''[node name="BarricadeBeam" type="CollisionShape3D" parent="Collision"]
position = Vector3(0, 1.45, 5.5)
shape = SubResource("Box_barricade_beam")
'''
assert t.count(oldnode)==1
newnode='''[node name="BarricadeBeamLeft" type="CollisionShape3D" parent="Collision"]
position = Vector3(-3.7, 1.45, 5.5)
shape = SubResource("Box_barricade_beam")

[node name="BarricadeBeamRight" type="CollisionShape3D" parent="Collision"]
position = Vector3(3.7, 1.45, 5.5)
shape = SubResource("Box_barricade_beam")
'''
t=t.replace(oldnode,newnode,1)
p.write_bytes(t.replace("\n","\r\n").encode("utf-8"))
print("OUTPOST_COLLISION_PATCH_OK",p)
