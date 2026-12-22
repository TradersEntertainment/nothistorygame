# yansi.py : pişmiş modüllerden iki yakanın düz (ortografik) gece görüntüsü → out/yansi_karsi.exr (z 17,5) ve out/yansi_yakin.exr (z 3,2). 48×18 m.
import sys, os, time; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import math, yerlesim, sokak as S
from kit import *
import pismis; O=pismis.O; sc=bpy.context.scene; t=time.time(); pismis.kur(sc)
w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(0.045/0.6,0.055/0.6,0.085/0.6,1); b.inputs[1].default_value=0.6
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.cycles.max_bounces=1; sc.render.resolution_x=2048; sc.render.resolution_y=768; sc.render.image_settings.file_format='OPEN_EXR'; sc.render.image_settings.color_depth='16'
for ad,z0,yon in (("karsi",9.6,1),("yakin",11.2,-1)):
    c=bpy.data.cameras.new("k"); c.type='ORTHO'; c.ortho_scale=48; ko=bpy.data.objects.new("k",c); sc.collection.objects.link(ko); a=C4@Vector((0,9,z0)); q=C4@Vector((0,9,z0+yon)); ko.location=a; ko.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); c.clip_start=0.01; c.clip_end=40
    sc.camera=ko; sc.render.filepath=f"{O}yansi_{ad}.exr"; bpy.ops.render.render(write_still=True); im=bpy.data.images.load(sc.render.filepath)
    if yon==1:    # +z'ye bakan kamerada x ters: dünya x'i soldan sağa artsın
        import numpy as np; p=np.empty(len(im.pixels),np.float32); im.pixels.foreach_get(p); p=p.reshape(768,2048,-1)[:,::-1]; im.pixels.foreach_set(p.ravel()); im.save()
    print("YANSI",ad,round(time.time()-t),flush=True)
