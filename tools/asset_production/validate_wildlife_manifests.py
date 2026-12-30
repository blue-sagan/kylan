import json, pathlib, sys
ROOT=pathlib.Path(r'C:\KYLAN')
BASE=ROOT/'godot'/'assets'/'wildlife'
files=sorted(list(BASE.rglob('asset_manifest_cc0.json')) + list(BASE.rglob('asset_manifest_vinish_ccby4.json')))
errors=[]
for p in files:
 try: data=json.loads(p.read_text(encoding='utf-8'))
 except Exception as e: errors.append(f'{p}: invalid JSON: {e}'); continue
 for field in ['asset_id','name','source','godot_glb','godot_scene','controller']:
  if field not in data: errors.append(f'{p}: missing {field}')
 for field in ['godot_glb','godot_scene','source_blend']:
  rel=data.get(field)
  if rel and not (ROOT/pathlib.Path(rel.replace('/', '\\'))).exists(): errors.append(f'{p}: missing referenced {field}: {rel}')
 print('MANIFEST_OK',data.get('asset_id'),data.get('name'))
print('MANIFEST_COUNT',len(files))
if errors:
 print('ERRORS'); print('\n'.join(errors)); sys.exit(1)
print('WILDLIFE_MANIFEST_VALIDATION_PASS')
