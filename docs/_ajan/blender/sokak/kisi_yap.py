# kisi_yap.py [önizleme.png] : şemsiyeli yolcu (kod heykel). Tek ağ; köşe rengi = boya, UV.x = bacak (0 gövde, 0.5 sol, 1 sağ), UV.y = açıklık (AO; Blender 1-v yazar). Yürüyüşü sokak_model.gd'nin KISI gölgelendiricisi verir.
# Model +z'ye yürür, ayak tabanı y=0, kalça ekseni y 0,92, diz y 0,50.
import sys,math; sys.path[0:0]=['/root/is/blender/sokak','/root/is/blender']
import bpy, bmesh, numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
bpy.ops.wm.read_factory_settings(use_empty=True)
hx = lambda h: tuple(((int(h[i:i+2],16)/255+0.055)/1.055)**2.4 if int(h[i:i+2],16)/255 > 0.04045 else int(h[i:i+2],16)/255/12.92 for i in (0,2,4))
V, F, C, B, N = [], [], [], [], []                 # köşe, üçgen, renk, bacak
def ekle(v,f,renk,bacak=0.):
    k = len(V); V.extend(v); F.extend([tuple(i+k for i in q) for q in f]); C.extend([hx(renk) if isinstance(renk,str) else renk]*len(v) if not callable(renk) else [renk(p) for p in v]); B.extend([bacak]*len(v))
def kapsul(bm,a,b,ra,rb,ez=1.,n=14):
    a, b = Vector(a), Vector(b); d = b-a; q = d.to_track_quat('Z','X').to_matrix(); hal = []; m = 6; L = d.length
    prof = [(-ra*math.cos(math.pi/2*i/m),ra*math.sin(math.pi/2*i/m)) for i in range(m+1)]+[(L*t,ra+(rb-ra)*t) for t in (0.25,0.5,0.75)]+[(L+rb*math.sin(math.pi/2*i/m),rb*math.cos(math.pi/2*i/m)) for i in range(m+1)]
    for h,r in prof: hal.append([bm.verts.new(a+q@Vector((max(r,1e-4)*math.cos(2*math.pi*k/n),max(r,1e-4)*math.sin(2*math.pi*k/n),h))) for k in range(n)])
    for i in range(len(hal)-1):
        for k in range(n): bm.faces.new((hal[i][k],hal[i][(k+1)%n],hal[i+1][(k+1)%n],hal[i+1][k]))
    bm.faces.new(hal[0][::-1]); bm.faces.new(hal[-1])
def elips(bm,p,r,rot=(0,0,0)):
    from mathutils import Euler
    bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1.,matrix=Matrix.Translation(p)@Euler([math.radians(x) for x in rot]).to_matrix().to_4x4()@Matrix.Diagonal((*r,1)))
def heykel(yap,vx,renk,bacak=0.,oran=0.35,kiv=None,yum=6):
    bm = bmesh.new(); yap(bm); me = bpy.data.meshes.new("h"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("h",me); bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("v",'REMESH'); m.mode = 'VOXEL'; m.voxel_size = vx; s = o.modifiers.new("s",'SMOOTH'); s.factor = 0.5; s.iterations = yum
    dg = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(dg).to_mesh(); b2 = bmesh.new(); b2.from_mesh(e); b2.normal_update()
    if kiv:
        yer = [(v,v.co+v.normal*kiv(v.co)) for v in b2.verts]
        for v,p in yer: v.co = p
    m2 = bpy.data.meshes.new("h2"); b2.to_mesh(m2); b2.free(); o2 = bpy.data.objects.new("h2",m2); bpy.context.scene.collection.objects.link(o2); d = o2.modifiers.new("d",'DECIMATE'); d.ratio = oran; d.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get(); e = o2.evaluated_get(dg).to_mesh(); e.calc_loop_triangles(); ekle([tuple(v.co) for v in e.vertices],[tuple(t.vertices) for t in e.loop_triangles],renk,bacak); [bpy.data.objects.remove(q) for q in (o,o2)]
def tup(yol,r,renk,n=7,bacak=0.):
    P = [Vector(p) for p in yol]; v, f = [], []; on = Vector((0,0,1))
    for i,p in enumerate(P):
        t = (P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); a = t.cross(on if abs(t.dot(on)) < 0.95 else Vector((1,0,0))).normalized(); b = t.cross(a); rr = r[i] if isinstance(r,(list,tuple)) else r
        v += [tuple(p+(a*math.cos(2*math.pi*k/n)+b*math.sin(2*math.pi*k/n))*rr) for k in range(n)]
    for i in range(len(P)-1):
        for k in range(n): a,b,c,d = i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k; f += [(a,b,c),(a,c,d)]
    ekle(v,f,renk,bacak)
gr = lambda p,s: noise.noise(Vector(p)*s)
PARDOSU, KEMER, PANT, AYAK, TEN, SAC, ATKI = "9c8762","56432e","20242c","15110f","a8765a","1c1512","8a3a2c"
# pardösü: omuz, gövde, kemerde boğum, dize inen etek (arkada yırtmaç); düşey kıvrımlar
def pard(b):
    elips(b,(0,1.24,0.0),(0.195,0.27,0.128)); kapsul(b,(-0.155,1.425,-0.005),(0.155,1.425,-0.005),0.072,0.072); elips(b,(0,1.44,-0.01),(0.13,0.085,0.10))
    for i in range(45): t = i/44; elips(b,(0,1.10-0.52*t,-0.014*t),(0.163+0.056*t**1.2,0.045,0.118+0.066*t**1.2))
    kapsul(b,(0.185,1.415,0.0),(0.245,1.17,0.015),0.064,0.056); kapsul(b,(0.245,1.17,0.015),(0.150,1.255,0.205),0.056,0.043)
    kapsul(b,(-0.185,1.415,0.0),(-0.240,1.155,-0.020),0.064,0.055); kapsul(b,(-0.240,1.155,-0.020),(-0.245,0.915,0.030),0.054,0.044)
def kv(p):
    e = min(max((1.02-p.z*0-p.y)/0.42,0),1); a = math.atan2(p.z,p.x); s = 0.010*math.sin(a*7+gr(p,2.2)*2.5)*e*e+0.007*gr((p.x*9,p.y*3.2,p.z*9),1.)+0.004*gr((p.x*22,p.y*9,p.z*22),1.)
    if p.z < -0.05 and p.y < 0.86: s -= 0.030*math.exp(-(p.x/0.016)**2)      # yırtmaç
    return s-0.013*math.exp(-((p.y-1.075)/0.022)**2)*(abs(p.x) < 0.19)
def pr_(p): k = abs(p[1]-1.075) < 0.021 and abs(p[0]) < 0.19 and p[2] < 0.16; t = 0.88+0.20*gr((p[0]*3,p[1]*2,p[2]*3),1.); isl = 1.-0.38*min(max((0.74-p[1])/0.16,0),1)-0.25*min(max((p[1]-1.38)/0.08,0),1); return tuple(x*t*isl for x in hx(KEMER if k else PARDOSU))
heykel(pard,0.009,pr_,0.,0.17,kv)
heykel(lambda b: ([elips(b,(0,1.505,-0.005),(0.082,0.045,0.080)),elips(b,(0,1.535,-0.012),(0.070,0.030,0.070))]),0.010,ATKI,0.,0.5,lambda p: 0.004*math.sin(p.y*230+3*gr(p,9)))
tup([(0.075,1.50,0.05),(0.085,1.42,0.112),(0.080,1.30,0.140),(0.082,1.20,0.138)],[0.020,0.026,0.026,0.024],ATKI,8)
heykel(lambda b: (elips(b,(0,1.640,0.022),(0.072,0.098,0.086)),elips(b,(0,1.585,0.050),(0.049,0.050,0.056)),elips(b,(0,1.628,0.108),(0.011,0.019,0.015)),kapsul(b,(0,1.49,0.),(0,1.57,0.01),0.047,0.045),[elips(b,(s*0.073,1.630,0.012),(0.011,0.027,0.017)) for s in (-1,1)]),0.008,TEN,0.,0.3)
heykel(lambda b: (elips(b,(0,1.676,-0.006),(0.082,0.088,0.092)),elips(b,(0,1.625,-0.052),(0.070,0.062,0.050)),[elips(b,(s*0.064,1.645,-0.010),(0.020,0.050,0.050)) for s in (-1,1)]),0.008,SAC,0.,0.25,lambda p: 0.0035*math.sin(p.x*170+4*gr(p,8)))
heykel(lambda b: (elips(b,(0.140,1.268,0.232),(0.034,0.044,0.034)),elips(b,(-0.247,0.858,0.040),(0.026,0.046,0.036))),0.007,TEN,0.,0.5)
# bacaklar
for s,k in ((-1,0.5),(1,1.0)):
    heykel(lambda b: (kapsul(b,(s*0.088,0.92,0),(s*0.092,0.50,0.012),0.088,0.066),kapsul(b,(s*0.092,0.50,0.012),(s*0.094,0.115,-0.008),0.066,0.060),elips(b,(s*0.094,0.105,0.0),(0.064,0.035,0.070))),0.011,PANT,k,0.22,lambda p: 0.006*gr((p.x*9,p.y*13,p.z*9),1.)+(0.006*math.sin(p.y*95) if p.y < 0.24 else 0))
    heykel(lambda b: (elips(b,(s*0.098,0.050,0.075),(0.043,0.038,0.095)),elips(b,(s*0.095,0.058,-0.030),(0.038,0.048,0.052)),elips(b,(s*0.097,0.018,0.035),(0.045,0.017,0.140))),0.008,AYAK,k,0.25)
# bakkal poşeti: ince, buruşuk, dibi dolu
heykel(lambda b: (elips(b,(-0.262,0.560,0.045),(0.060,0.120,0.105)),elips(b,(-0.260,0.665,0.045),(0.034,0.075,0.062)),kapsul(b,(-0.255,0.72,0.045),(-0.249,0.835,0.042),0.017,0.010)),0.008,lambda p: tuple(x*(0.86+0.3*gr((p[0]*14,p[1]*9,p[2]*14),1.)) for x in hx("d8d6ce")),0.,0.2,lambda p: 0.007*gr((p.x*24,p.y*11,p.z*24),1.)+0.004*math.sin(math.atan2(p.z-0.045,p.x+0.26)*9+p.y*20))
# şemsiye: sekiz telli kubbe, teller arasında gergin bez içe çöker; ucu öne eğik
Me = Matrix.Translation((0.050,1.955,0.075))@Matrix.Rotation(math.radians(9),4,'X')@Matrix.Rotation(math.radians(5),4,'Z'); R, H, TN, RN = 0.56, 0.235, 64, 12; v, f, r_ = [], [], []
def kub(t,u): q = 0.5-0.5*math.cos(8*t); rr = u*R*(1-0.075*q*u*u); y = H*(1-(u**2.1))-0.030*q*u*u*(1-u*0.4)*2; return Me@Vector((rr*math.cos(t),y,rr*math.sin(t)))
for j in range(RN+1):
    for i in range(TN): v.append(tuple(kub(2*math.pi*i/TN,max(j/RN,0.002)))); r_.append(tuple(x*(1.35 if i%8 == 0 and j > 0 else 1.0)*(0.92+0.2*gr((i*0.2,j*0.4,3.),1.)) for x in hx("28505e")))
for j in range(RN):
    for i in range(TN): a,b,c,d = j*TN+i,j*TN+(i+1)%TN,(j+1)*TN+(i+1)%TN,(j+1)*TN+i; f += [(a,b,c),(a,c,d)]
k = len(V); ekle(v,f,"28505e",0.1); C[k:] = r_
CEL = "7c8084"; tup([tuple(Me@Vector((0,H+0.055,0))),tuple(Me@Vector((0,H-0.01,0)))],[0.004,0.007],"4a4d50",8); el = Vector((0.140,1.20,0.236)); tup([tuple(Me@Vector((0,H,0))),tuple(el)],0.0055,CEL,8); tup([tuple(el),tuple(el+Vector((0.004,-0.075,0.01))),tuple(el+Vector((0.006,-0.105,0.03))),tuple(el+Vector((0.006,-0.105,0.055))),tuple(el+Vector((0.005,-0.080,0.070)))],0.012,"3a2416",9)
for i in range(8): t = 2*math.pi*i/8; tup([tuple(Me@Vector((0,0.02,0))),tuple(kub(t,0.50)-Vector((0,0.022,0)))],0.0022,"3a3d40",4); tup([tuple(kub(t,0.985)),tuple(kub(t,1.02))],0.0045,CEL,5)
V = np.array(V); F_ = np.array(F)
bv = BVHTree.FromPolygons([tuple(p) for p in V],[tuple(q) for q in F]); nn = np.zeros_like(V); fn = np.cross(V[F_[:,1]]-V[F_[:,0]],V[F_[:,2]]-V[F_[:,0]]); [np.add.at(nn,F_[:,i],fn) for i in range(3)]; nn /= np.linalg.norm(nn,axis=1,keepdims=True)+1e-12
g = np.random.default_rng(3); D = g.normal(size=(56,3)); D /= np.linalg.norm(D,axis=1,keepdims=True); ao = np.ones(len(V))
for i in range(len(V)):
    n = nn[i]; d = D*np.sign(D@n)[:,None]; w = np.abs(D@n); o = Vector(V[i]+n*0.004); ao[i] = 1-sum(w[j]*(1-hit[3]/0.7) for j in range(56) for hit in (bv.ray_cast(o,Vector(d[j]),0.7),) if hit[0] is not None)/w.sum()
me = bpy.data.meshes.new("kisi"); me.from_pydata([(p[0],-p[2],p[1]) for p in V],[],[tuple(q) for q in F]); me.update(); ca = me.color_attributes.new("Col",'FLOAT_COLOR','POINT'); ca.data.foreach_set("color",np.concatenate([np.array(C),np.ones((len(V),1))],1).astype(np.float32).ravel()); uv = me.uv_layers.new(name="UV"); li = np.array([l.vertex_index for l in me.loops]); uv.data.foreach_set("uv",np.stack([np.array(B)[li],1-ao[li]],1).astype(np.float32).ravel()); [setattr(p,'use_smooth',True) for p in me.polygons]
o = bpy.data.objects.new("kisi",me); bpy.context.scene.collection.objects.link(o); mt = bpy.data.materials.new("k"); mt.use_nodes = True; at = mt.node_tree.nodes.new("ShaderNodeVertexColor"); at.layer_name = "Col"; mt.node_tree.links.new(at.outputs[0],mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"]); mt.use_backface_culling = False; me.materials.append(mt)
o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.export_scene.gltf(filepath="/root/is/blender/sokak/out/kisi.glb",export_format='GLB',use_selection=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_active_vertex_color_when_no_material=True)
print("KISI",len(V),"köşe",len(F),"üçgen AO",round(float(ao.mean()),2))
if len(sys.argv) > 1:
    sc = bpy.context.scene; w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.5,.55,.65,1); sc.world = w; l = bpy.data.lights.new("s",'SUN'); l.energy = 3; lo = bpy.data.objects.new("s",l); lo.rotation_euler = (math.radians(50),0,math.radians(30)); sc.collection.objects.link(lo); sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.render.resolution_x = 560; sc.render.resolution_y = 900
    for i,(x,z) in enumerate(((0.8,-4.2),(4.2,-0.8),(2.4,3.6))):
        c = bpy.data.cameras.new("c"); c.angle = math.radians(34); co = bpy.data.objects.new("c",c); sc.collection.objects.link(co); co.location = (x,-z,1.5); co.rotation_euler = (Vector((0,0,1.08))-co.location).to_track_quat('-Z','Y').to_euler(); sc.camera = co; sc.render.filepath = sys.argv[1]+str(i)+".png"; bpy.ops.render.render(write_still=True)
