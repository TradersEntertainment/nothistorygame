# pismis.py : pişmiş modülleri (out/*.glb + _gi.exr) sade malzemeyle sahneye dizer
import bpy, os, math, yerlesim, malz as z
from kit import *
O="/root/is/blender/sokak/out/"; AG={}
def ag(ad):
    if ad in AG: return AG[ad]
    if not os.path.exists(O+ad+".glb"): AG[ad]=None; return None
    onc=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=O+ad+".glb"); y=[o for o in bpy.data.objects if o not in onc]; m=[o for o in y if o.type=='MESH'][0]; me=m.data; mt=me.materials[0]; nt=mt.node_tree
    ren=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0].inputs["Base Color"].links[0].from_socket
    cik=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]; g=nt.nodes.new("ShaderNodeTexImage"); g.image=bpy.data.images.load(O+ad+"_gi.exr"); g.image.colorspace_settings.name='Non-Color'
    e=nt.nodes.new("ShaderNodeEmission"); nt.links.new(g.outputs[0],e.inputs[0]); d=nt.nodes.new("ShaderNodeBsdfDiffuse"); nt.links.new(ren,d.inputs[0]); a=nt.nodes.new("ShaderNodeAddShader"); nt.links.new(e.outputs[0],a.inputs[0]); nt.links.new(d.outputs[0],a.inputs[1]); nt.links.new(a.outputs[0],cik.inputs[0])
    [bpy.data.objects.remove(o) for o in y]; AG[ad]=me; return me
def kur(sc, atla=("yol","kaldirim","kablolar"), lamba=True):
    for y in yerlesim.Y:
        if y[0] in atla: continue
        me=ag(y[0])
        if me is None: print("EKSIK",y[0]); continue
        o=bpy.data.objects.new(y[0],me); sc.collection.objects.link(o); o.matrix_world=C4@T(y[1:4])@R(0,y[4],0)@Matrix.Diagonal((y[5],1,1,1))@C4.inverted()
    if lamba:
        for p in yerlesim.LAMBA:
            l=bpy.data.lights.new("i",'POINT'); l.energy=420; l.color=z.hx("ff9c48"); l.shadow_soft_size=0.12; o=bpy.data.objects.new("i",l); o.location=C4@Vector(p); sc.collection.objects.link(o)
