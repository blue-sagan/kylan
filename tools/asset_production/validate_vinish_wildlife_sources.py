import json,struct,pathlib
base=pathlib.Path(r'C:\KYLAN\art_source\wildlife\vinish_wildlife_ccby4\wildlife')
for species in ['giraffe','zebra','rhino','hippo','camel','dog','cat']:
 p=base/(species+'.glb'); b=p.read_bytes(); magic,version,length=struct.unpack_from('<4sII',b,0); assert magic==b'glTF' and version==2 and length==len(b)
 o=12; doc=None
 while o<len(b):
  size,kind=struct.unpack_from('<I4s',b,o); o+=8; chunk=b[o:o+size]; o+=size
  if kind==b'JSON': doc=json.loads(chunk.decode('utf-8').rstrip(' \0'))
 accessors=doc.get('accessors',[]); meshes=doc.get('meshes',[]); tris=0
 for m in meshes:
  for prim in m.get('primitives',[]):
   if 'indices' in prim: tris += accessors[prim['indices']]['count']//3
   elif 'attributes' in prim and 'POSITION' in prim['attributes']: tris += accessors[prim['attributes']['POSITION']]['count']//3
 print('SPECIES',species,'BYTES',len(b),'MESHES',len(meshes),'TRIANGLES',tris,'NODES',len(doc.get('nodes',[])),'ANIMATIONS',[(a.get('name'),len(a.get('channels',[]))) for a in doc.get('animations',[])],'IMAGES',[(i.get('mimeType'), 'bufferView' in i) for i in doc.get('images',[])])
