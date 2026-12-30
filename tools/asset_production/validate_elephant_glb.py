import json, struct, pathlib
p=pathlib.Path(r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\african_elephant_cc0_animated_lods.glb')
b=p.read_bytes(); magic,version,length=struct.unpack_from('<4sII',b,0); assert magic==b'glTF' and version==2 and length==len(b),(magic,version,length,len(b))
o=12; doc=None; bin_size=0
while o<len(b):
 n,kind=struct.unpack_from('<I4s',b,o); o+=8; chunk=b[o:o+n]; o+=n
 if kind==b'JSON': doc=json.loads(chunk.decode('utf-8').rstrip(' \0'))
 elif kind==b'BIN\x00': bin_size=n
assert doc is not None
nodes=doc.get('nodes',[]); meshes=doc.get('meshes',[]); skins=doc.get('skins',[]); anims=doc.get('animations',[]); images=doc.get('images',[]); materials=doc.get('materials',[]); accessors=doc.get('accessors',[])
print('GLB_BYTES',len(b),'BIN_BYTES',bin_size,'NODES',len(nodes),'MESHES',len(meshes),'SKINS',len(skins),'ANIMATIONS',len(anims),'IMAGES',len(images),'MATERIALS',len(materials))
for i,n in enumerate(nodes): print('NODE',i,n.get('name'),'MESH',n.get('mesh'),'SKIN',n.get('skin'))
for a in anims: print('ANIMATION',a.get('name'),'CHANNELS',len(a.get('channels',[])))
for i in images: print('IMAGE',i.get('name'),i.get('mimeType'),'EMBEDDED',('bufferView' in i))
for i,m in enumerate(meshes):
 tri=sum(accessors[p['indices']]['count']//3 if 'indices' in p else 0 for p in m.get('primitives',[])); print('MESH_DETAIL',i,m.get('name'),'TRIANGLES',tri)
for s in skins: print('SKIN_JOINTS',len(s.get('joints',[])))
assert len(anims)>=11, 'Animation set incomplete'
assert len(skins)>=1, 'Skeleton missing'
assert len(images)>=3 and all('bufferView' in i for i in images), 'Embedded PBR textures missing'
assert any('LOD1' in (n.get('name') or '') for n in nodes), 'LOD1 node missing'
assert any('LOD2' in (n.get('name') or '') for n in nodes), 'LOD2 node missing'
assert not any(n.get('name') in ('Cube','Icosphere') for n in nodes), 'Unexpected helper mesh node in export'
print('GLB_VALIDATION_PASS')
