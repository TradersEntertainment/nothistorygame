import sys,time; sys.path.insert(0,'/root/is/blender/sokak'); sys.argv=["x","-","4","0.5"]
import runpy, bpy
src=open('/root/is/blender/sokak/pisir_isik.py').read().split("for a in AD:")[0]; exec(src)
sc=bpy.context.scene; hazirla(sc); y=[q for q in YR.Y if q["isik"]=="bina1_1"][0]; ob=SH.kur(sc,(y["p"][0],y["p"][2]),48.); o=ob["bina1_1"]
m=o.data.materials[0].copy(); o.data.materials[0]=m; nt=m.node_tree; n=nt.nodes.new("ShaderNodeTexImage"); nt.nodes.active=n; im=bpy.data.images.new("p",512,512,float_buffer=True); n.image=im; o.select_set(True); bpy.context.view_layer.objects.active=o
for spp,b in ((1,3),(8,3),(16,3),(16,1)):
    sc.cycles.samples=spp; sc.cycles.diffuse_bounces=b; sc.cycles.max_bounces=b+1; t=time.time(); bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'}); print("OLC",spp,b,round(time.time()-t,1),flush=True)
