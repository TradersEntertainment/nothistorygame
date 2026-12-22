import bpy,time
bpy.ops.wm.read_factory_settings(use_empty=False)
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=32; s.cycles.use_denoising=True; s.render.resolution_x=800; s.render.resolution_y=450; s.render.filepath='/root/is/blender/hiz.png'
t=time.time(); bpy.ops.render.render(write_still=True); print('SN',time.time()-t)
