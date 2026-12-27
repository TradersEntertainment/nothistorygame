# saha_bl.py : 1815 kapisinin Blender cevresinden (buro_kapi/esya.py) GERCEK BOYDA uzak cevre modelleri: avlulu ciftlik, agaclar, cit, cavdar. Cikti D:/oyun_gecici/donem1815/<ad>.glb
# C:/oyun/pisir/env/Scripts/python.exe -X utf8 saha_bl.py [ad,ad]   ·   sonra: koy.py esya <ad..>
import sys,os,math,random; sys.path.insert(0,'C:/oyun/arac/buro_kapi')
from esya import *
G='D:/oyun_gecici/donem1815/'; SEC=sys.argv[1].split(',') if len(sys.argv)>1 else None
def al(ad): return SEC is None or ad in SEC
def ver(o,ad):
    bpy.ops.object.select_all(action='DESELECT'); o.name=ad; o.data.name=ad; o.hide_render=False; o.hide_set(False); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.export_scene.gltf(filepath=G+ad+'.glb',use_selection=True,export_format='GLB',export_yup=True,export_animations=False,export_image_format='JPEG',export_jpeg_quality=92,export_apply=True,export_attributes=False,export_vertex_color='NONE')
    o.data.calc_loop_triangles(); print('SAHA',ad,'ucgen',len(o.data.loop_triangles),'boy',[round(x,2) for x in o.dimensions],os.path.getsize(G+ad+'.glb')//1024,'KB',flush=True)
def tek_malzeme(o,ad,img,cift=False):
    m=bpy.data.materials.new(ad); m.use_nodes=True; n=m.node_tree; b=n.nodes['Principled BSDF']; t=n.nodes.new('ShaderNodeTexImage'); t.image=img; n.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.9; m.use_backface_culling=not cift
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index=0
# --- palet: her yuz tek renk; 64x4 kare, kenar tasmasi olmasin diye 8 px'lik kareler
def paletli(ad,V,F,C,N=None,boy=1.0):
    C=np.clip(np.array(C),0,1); from numpy.random import default_rng; k=64; rg=default_rng(3); m=C[rg.choice(len(C),k,replace=len(C)<k)].copy()
    for _ in range(12):
        d=((C[:,None]-m[None])**2).sum(2).argmin(1); m=np.array([C[d==i].mean(0) if (d==i).any() else m[i] for i in range(k)])
    d=((C[:,None]-m[None])**2).sum(2).argmin(1); s=np.where(m<=.0031308,m*12.92,1.055*m**(1/2.4)-.055); im=np.ones((64,64,4),np.float32)
    for i in range(k): y,x=divmod(i,8); im[y*8:y*8+8,x*8:x*8+8,:3]=s[i]
    g=bpy.data.images.new(ad+'_p',64,64); g.pixels.foreach_set(im.ravel()); g.pack(); me=bpy.data.meshes.new(ad); me.from_pydata([tuple(float(q)*boy for q in v) for v in V],[],F); u=me.uv_layers.new(name='uv')
    for p,i in zip(me.polygons,d):
        y,x=divmod(int(i),8); q=((x+.25)/8,(y+.25)/8),((x+.75)/8,(y+.25)/8),((x+.75)/8,(y+.75)/8),((x+.25)/8,(y+.75)/8)
        for j,l in enumerate(p.loop_indices): u.data[l].uv=q[j%4]
        p.use_smooth=True
    o=bpy.data.objects.new(ad,me); bpy.context.scene.collection.objects.link(o)
    if N is not None: me.normals_split_custom_set_from_vertices([tuple(map(float,n)) for n in N])
    tek_malzeme(o,ad+'_m',g); return o
def agacver(ad,L,boy,tohum,kab='5a4a3a'):
    gov,yap=L; rg=random.Random(tohum); V,F,C,N=[],[],[],[]; k0=np.array(lin(kab)[:3])
    me=gov.data; P=[v.co.copy() for v in me.vertices]; V+=P; N+=[v.normal.copy() for v in me.vertices]
    for p in me.polygons: F.append(tuple(p.vertices)); C.append(k0*rg.uniform(.7,1.25))
    ym=yap.data; co=[v.co.copy() for v in ym.vertices]; mrk=sum(co,Vector())/len(co); at=ym.color_attributes[0]; nokta=at.domain=='POINT'
    for p in ym.polygons:
        vi=list(p.vertices); c=np.array((at.data[vi[0]] if nokta else at.data[p.loop_indices[0]]).color[:3]); m=sum((co[i] for i in vi),Vector())/4; d=(m-mrk); ic=min(1,d.length/.36); c=c*(.52+.48*ic)*(.80+.35*min(1,max(0,(m.z-.35)/.6)))      # icte ve altta golgeli
        n=(d.normalized()+Vector((0,0,.35))).normalized(); q=len(V); V+=[co[i] for i in vi]+[co[i] for i in vi]; N+=[n]*8; F+=[(q,q+1,q+2,q+3),(q+7,q+6,q+5,q+4)]; C+=[c,c*.86]
    ver(paletli(ad,V,F,C,N,boy),ad)
basla(yani=-1,sure=1,tohum=1815); PUS['renk']=None
R=(('4a5c34','5f7040','37482a','747a48'),('5a6a3a','748048','445230','8a8c54'),('3e5030','546440','2c3a22','687048'))
if al('saha_mese'): agacver('saha_mese',agac((0,0,0),1.0,1500,11,R[0],(.80,.76,.46),.030,dal=9,ad='a1',kume=24,bosluk=.5,egik=.1),11.0,1)
if al('saha_disbudak'): agacver('saha_disbudak',agac((0,0,0),1.0,1300,23,R[1],(.46,.42,.68),.030,dal=8,ad='a2',kume=22,bosluk=.5),14.0,2)
if al('saha_kavak'): agacver('saha_kavak',agac((0,0,0),1.0,1100,37,R[2],(.17,.17,.74),.026,dal=6,ad='a3',kume=30,bosluk=.45),17.0,3)
if al('saha_cali'): agacver('saha_cali',agac((0,0,-.38),.8,700,41,R[2],(.84,.66,.32),.040,dal=4,ad='a4',kume=16,bosluk=.5),2.6,4)
if al('saha_cavdar'):      # yer yer yatmis cavdar: 5 m'lik oba, adam boyu
    rg=random.Random(9); V,F,C,N=[],[],[],[]; K=[np.array(lin(c)[:3]) for c in ('8f8a4e','a59a5a','7a7c44','b3a566','6c7040')]
    for i in range(620):
        r=2.6*math.sqrt(rg.random()); a=rg.uniform(0,math.tau); x,y=r*math.cos(a)*1.25,r*math.sin(a); b=rg.uniform(.85,1.35)*(1-.35*(r/2.6)**3); yt=rg.gauss(.22,.14)+.9*max(0,math.sin(x*1.3+1)*math.sin(y*1.1)-.45); e=rg.uniform(.018,.034); q=rg.uniform(0,math.pi); w=Vector((math.cos(q)*e,math.sin(q)*e,0)); u=Vector((.86,.5,0))
        p0=Vector((x,y,-.05)); p1=p0+Vector((0,0,b*.62))+u*yt*b*.35; p2=p0+Vector((0,0,b*(1-.4*min(1,yt))))+u*yt*b; n=(Vector((w.y,-w.x,0)).normalized()*.4+Vector((0,0,1))).normalized(); c=K[rg.randrange(5)]*rg.uniform(.75,1.15); m=len(V)
        V+=[p0-w,p0+w,p1+w*.8,p1-w*.8,p2+w*1.5,p2-w*1.5]; N+=[n]*6
        for f,k in (((0,1,2,3),.55),((3,2,4,5),1.0)): F+=[tuple(m+j for j in f),tuple(m+j for j in f[::-1])]; C+=[c*k,c*k]
    ver(paletli('saha_cavdar',V,F,C,N,1.0),'saha_cavdar')
if al('saha_ciftlik'):
    n0=len(S.uzak); avlulu_ciftlik('cif',(0,0,0),0,1.0,kirec=(222,214,194)); L=S.uzak[n0:]; K=9.0
    T=[]
    for o in L: q=bpy.data.objects.new(o.name,o.data.copy()); bpy.context.scene.collection.objects.link(q); q.matrix_world=o.matrix_world; q.hide_render=False; T.append(q)
    for o in list(bpy.context.scene.objects):
        if o not in T: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in T: o.select_set(True)
    bpy.context.view_layer.objects.active=T[0]; bpy.ops.object.join(); o=T[0]
    bpy.ops.object.mode_set(mode='EDIT'); o.data.uv_layers.new(name='B'); o.data.uv_layers.active=o.data.uv_layers['B']; bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.003,correct_aspect=False); bpy.ops.object.mode_set(mode='OBJECT')
    im=bpy.data.images.new('ciftlik',2048,2048,float_buffer=True); w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
    zr=ag('zemin',[(-9,-9,0),(9,-9,0),(9,9,0),(-9,9,0)],[(0,1,2,3)],m_duz('zem','5a4a34',.9))
    for m in o.data.materials:
        t=m.node_tree; i=t.nodes.new('ShaderNodeTexImage'); i.image=im; t.nodes.active=i
    sc=bpy.context.scene; sc.cycles.samples=24; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; sc.render.bake.margin=6
    def pis(tip,**k): bpy.ops.object.bake(type=tip,**k); a=np.zeros(2048*2048*4,np.float32); im.pixels.foreach_get(a); return a.reshape(2048,2048,4).copy()
    r=pis('DIFFUSE',pass_filter={'COLOR'}); sc.cycles.samples=48; g=pis('AO')[...,:3].mean(2,keepdims=True); c=r[...,:3]*(.38+.62*g); s=np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-6)**(1/2.4)-.055)
    j=bpy.data.images.new('ciftlik_renk',2048,2048); q=np.ones((2048,2048,4),np.float32); q[...,:3]=np.clip(s,0,1); j.pixels.foreach_set(q.ravel()); j.pack(); bpy.data.objects.remove(zr)
    for u in [u.name for u in o.data.uv_layers if u.name!='B']: o.data.uv_layers.remove(o.data.uv_layers[u])
    tek_malzeme(o,'ciftlik_m',j); o.data.transform(Matrix.Scale(K,4)@o.matrix_world); o.matrix_world=Matrix(); ver(o,'saha_ciftlik')
