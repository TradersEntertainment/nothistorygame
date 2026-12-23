import bpy, numpy as np, json, math, sys
d=np.load('/root/is/cikti/bat_yara.npz'); P,I,K,UV=d['P'],d['I'],d['K'],d['UV']; KE=json.load(open('/root/is/cikti/bat_yara_kenar.json'))
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def ag(ad,P,I,K=None,r=None):
    me=bpy.data.meshes.new(ad); me.from_pydata([(p[0],-p[2],p[1]) for p in P],[],[tuple(map(int,t)) for t in I]); me.update(); ob=bpy.data.objects.new(ad,me); bpy.context.collection.objects.link(ob); m=bpy.data.materials.new(ad); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.95
    if K is not None: a=me.color_attributes.new('C','BYTE_COLOR','POINT'); a.data.foreach_set('color_srgb',np.c_[K[:,:3],np.ones(len(K))].astype(np.float32).ravel()); n=m.node_tree.nodes.new('ShaderNodeVertexColor'); n.layer_name='C'; m.node_tree.links.new(n.outputs[0],b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value=(*r,1)
    me.materials.append(m)
X=[0.,16.]
P=P.copy(); P[:,0]+=np.array(X)[UV[:,0].round().astype(int)]
ag('y',P,I,K)
V=[];F=[]
def dik(x0,x1,xa,xb,y0,y1): n=len(V); V.extend([(x0,y0,0),(x1,y0,0),(xb,y1,0),(xa,y1,0)]); F.extend([(n,n+1,n+2),(n,n+2,n+3)])
H=12.2; N=256
for i in range(int(H/16*N)):
    y0,y1=i/N*16,(i+1)/N*16; ed=[-14.]
    for q,k in enumerate(KE):
        l,r=KE[k][0][i],KE[k][1][i]
        if l>-7.99: ed+=[X[q]+l,X[q]+r]
    ed.append(30.)
    for a,b in zip(ed[::2],ed[1::2]): dik(a,b,a,b,y0,y1)
ag('d',np.array(V),F,r=(.52,.44,.31)); ag('z',np.array([(-60,0,-1),(60,0,-1),(60,0,60),(-60,0,60)],float),[(0,1,2),(0,2,3)],r=(.25,.19,.12))
s=bpy.data.objects.new('S',bpy.data.lights.new('S','SUN')); s.data.energy=4.2; s.data.angle=.02; s.rotation_euler=(math.radians(56),0,math.radians(-50)); bpy.context.collection.objects.link(s)
w=bpy.data.worlds.new('W'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.5,.8,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
c=bpy.data.objects.new('C',bpy.data.cameras.new('C')); bpy.context.collection.objects.link(c); sc.camera=c
a=sys.argv[1] if len(sys.argv)>1 else 'on'
c.location=(-16,-60,6) if a=='yan' else (8,-60,6); c.data.lens=70 if a!='yan' else 62; import mathutils; c.rotation_euler=(mathutils.Vector((8,0,6.2))-c.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.device='CPU'; sc.render.resolution_x=1500; sc.render.resolution_y=640; sc.view_settings.view_transform='Standard'; sc.render.filepath='/root/is/p2/bak_%s.png'%a; bpy.ops.render.render(write_still=True)
