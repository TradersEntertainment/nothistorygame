# yansima3.py [en] [spp] : odanın panoraması (0;1,5;0,6), atolye.blend + isik.py → out/yansima.exr. Dönen halkalar ve makine kolu yok.
import sys, math; sys.path.insert(0,'/root/is/blender/garaj'); EN = int(sys.argv[1]) if len(sys.argv) > 1 else 1024; SPP = int(sys.argv[2]) if len(sys.argv) > 2 else 48
import bpy; bpy.ops.wm.open_mainfile(filepath="/root/is/k0/atolye.blend")
from kit import *; import isik as IS
sc = bpy.context.scene; IS.isiklar(sc); c = bpy.data.cameras.new("k"); c.type = 'PANO'; c.panorama_type = 'EQUIRECTANGULAR'; o = bpy.data.objects.new("k",c); sc.collection.objects.link(o); o.location = C4 @ Vector((0,1.5,0.6)); o.rotation_euler = (math.pi/2,0,0); sc.camera = o
sc.render.engine = 'CYCLES'; sc.cycles.samples = SPP; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.view_settings.view_transform = 'Standard'; sc.view_settings.exposure = 0.; sc.render.resolution_x = EN; sc.render.resolution_y = EN//2; st = sc.render.image_settings
if hasattr(st,"media_type"): st.media_type = 'IMAGE'
st.file_format = 'OPEN_EXR'; st.color_depth = '16'; sc.render.filepath = '/root/is/blender/garaj/out/yansima.exr'; bpy.ops.render.render(write_still=True); print("YANSIMA",EN)
