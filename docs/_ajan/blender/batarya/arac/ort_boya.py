import bpy, numpy as np
from PIL import Image, ImageDraw, ImageFilter
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='/root/is/cikti/bat_depo.glb')
o=[x for x in bpy.data.objects if x.name.startswith('Ortu') and x.type=='MESH'][0]; me=o.data; uv=me.uv_layers[0].data
im=Image.open('/root/is/cikti/bat_depo_renk.png'); W,H=im.size; m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m)
for p in me.polygons: d.polygon([(uv[i].uv.x*W,(1-uv[i].uv.y)*H) for i in p.loop_indices],fill=255)
m=m.filter(ImageFilter.MaxFilter(9)); a=np.asarray(im.convert('RGB')).astype(float); k=(np.asarray(m)/255.)[:,:,None]; print('pay',k.mean(), a[k[:,:,0]>0].mean(0))
b=a*np.array([0.80,0.755,0.69]); r=a*(1-k)+b*k; print(r[k[:,:,0]>0].mean(0)); Image.fromarray(r.clip(0,255).astype(np.uint8)).save('/root/is/cikti/bat_depo_renk.png')
