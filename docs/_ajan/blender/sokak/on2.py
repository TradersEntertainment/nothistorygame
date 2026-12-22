# on2.py <gruplar> <göz x,y,z> <hedef x,y,z> <fov> <çıkış> [en] : hızlı gündüz ön izleme
import sys; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import math, importlib
import sokak as S, sokak2, araba, isaret
for m in ("bina","esya","uzak"): importlib.import_module(m)
from kit import *
A=sys.argv; f3=lambda q: tuple(float(v) for v in q.split(","))
for a in A[1].split(","): S.BINA[a]()
sc=bpy.context.scene; w=bpy.data.worlds.new("w"); sc.world=w; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(0.55,0.62,0.75,1); b.inputs[1].default_value=0.8
l=bpy.data.lights.new("g",'SUN'); l.energy=2.2; o=bpy.data.objects.new("g",l); o.rotation_euler=(math.radians(50),0,math.radians(-35)); sc.collection.objects.link(o)
c=bpy.data.cameras.new("k"); c.sensor_fit='VERTICAL'; c.angle=math.radians(float(A[4])); c.clip_start=0.01; k=bpy.data.objects.new("k",c); sc.collection.objects.link(k); a=C4@Vector(f3(A[2])); q=C4@Vector(f3(A[3])); k.location=a; k.rotation_euler=(q-a).to_track_quat('-Z','Y').to_euler(); sc.camera=k
sc.render.engine='CYCLES'; sc.cycles.samples=20; sc.cycles.use_denoising=True; sc.cycles.max_bounces=3; en=int(A[6]) if len(A)>6 else 800; sc.render.resolution_x=en; sc.render.resolution_y=en*9//16; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.render.filepath=A[5]; bpy.ops.render.render(write_still=True); print("ON",A[5])
