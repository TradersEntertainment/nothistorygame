import sys; sys.path.insert(0,'/root/is/blender/toplar')
import bpy, math, numpy as np, time
t=time.time(); import batarya3 as B; P,Nx,Nz=B._ortu_coz(); print('sure',time.time()-t, Nx,Nz)
bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('o'); me.from_pydata([(p[0],-p[2],p[1]) for p in P],[],[(i*Nz+j,i*Nz+j+1,(i+1)*Nz+j+1,(i+1)*Nz+j) for i in range(Nx-1) for j in range(Nz-1)]); 
for f in me.polygons: f.use_smooth=True
o=bpy.data.objects.new('o',me); sc=bpy.context.scene; sc.collection.objects.link(o)
for x,z,_ in B.DEPO_FICI: bpy.ops.mesh.primitive_cylinder_add(radius=.27,depth=.68,location=(x,-z,.34))
bpy.ops.mesh.primitive_plane_add(size=6)
l=bpy.data.lights.new('s','SUN'); l.energy=4; lo=bpy.data.objects.new('s',l); lo.rotation_euler=(.8,.2,-.9); sc.collection.objects.link(lo); w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[1].default_value=.5
c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co
from mathutils import Vector
co.location=(2.2,-3.0,1.65); co.rotation_euler=(Vector((0,0,.35))-co.location).to_track_quat('-Z','Y').to_euler(); c.lens=55
sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.render.resolution_x=900; sc.render.resolution_y=700; sc.render.filepath='/root/is/kare/k.png'; bpy.ops.render.render(write_still=True)
