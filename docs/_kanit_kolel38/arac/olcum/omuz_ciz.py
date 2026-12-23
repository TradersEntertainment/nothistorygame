# omuz_ciz.py <cikti.jpg> <ad,...> [ara]  : raw GLB'den sarkik/on45 duruşlarını gri Cycles ile çizer
import sys,bpy,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from omuz_olc import M
from PIL import Image
CZ=[12,420]
def ciz(P,F,mrk,on,sol,up,boy,yol,gz):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    sc.render.engine='CYCLES'; sc.cycles.samples=CZ[0]; sc.cycles.use_denoising=False; sc.render.resolution_x=sc.render.resolution_y=CZ[1]; sc.render.image_settings.file_format='JPEG'
    # yerel eksen: sol=x, on=-y, up=z
    X=np.c_[(P-mrk)@sol,-(P-mrk)@on,(P-mrk)@up]/boy
    me=bpy.data.meshes.new('m'); me.from_pydata(X.tolist(),[],F.tolist()); me.shade_smooth(); ob=bpy.data.objects.new('o',me); sc.collection.objects.link(ob)
    mt=bpy.data.materials.new('g'); mt.use_nodes=True; mt.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.45,.4,.36,1); mt.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.6; me.materials.append(mt)
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.angle=.42
    from mathutils import Vector
    g=Vector(gz).normalized(); co.location=g*.95; co.rotation_euler=(-g).to_track_quat('-Z','Y').to_euler()
    li=bpy.data.lights.new('l','SUN'); li.energy=3; lo=bpy.data.objects.new('l',li); lo.rotation_euler=(.7,.5,.3); sc.collection.objects.link(lo)
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.55,.6,1); w.node_tree.nodes['Background'].inputs[1].default_value=.6
    sc.render.filepath=yol; bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    cik=sys.argv[1]; T=[]
    for ad in sys.argv[2].split(','):
        m=M(ad); a=m.pos['L_Upperarm']; Fk=m.F
        for n in ('sarkik','on45'):
            for ara in ((False,True) if len(sys.argv)>3 else (False,)):
                Q,_=m.poz(m.yonler()[n],ara)
                for i,gz in enumerate(((.45,-1,.25),(1,-.25,.2))):
                    y='/tmp/claude-0/s/752809200498/scratchpad/st/_o.jpg'; ciz(Q,Fk,a-.08*m.boy*m.up,m.on,m.sol,m.up,m.boy,y,gz); T.append(Image.open(y).copy())
    k=4; o=Image.new('RGB',(k*420,-(-len(T)//k)*420))
    for i,t in enumerate(T): o.paste(t,((i%k)*420,(i//k)*420))
    o.save(cik)
