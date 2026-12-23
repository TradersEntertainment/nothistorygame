# batarya5.py — dev topun üstüne oturan ince iş (bat_topek.glb): tornalanmış yuvarlak namlu dudağı (128 dilim), isli namlu içi, dövme kare başlı çiviler.
# Dökümhanenin modeli (dev_namlu, dev_kizak) DEĞİŞMEZ; bu parçalar onun köşeli dudağını ve altıgen perçinlerini örter, aynı atlasları okur.
import sys, math, random, struct, json; import numpy as np; sys.path.insert(0,'/root/is/blender/toplar')
import bpy; from araz import C4; from mathutils import Vector, noise
G = "/home/user/nothistorygame/assets/models/g/top/"; OUT = "/root/is/cikti/"; TAU = 2*math.pi
def oku(ad):
    """glb → köşe, uv, üçgen"""
    d = open(G+ad+".glb","rb").read(); n = struct.unpack("<I",d[12:16])[0]; j = json.loads(d[20:20+n]); b = d[28+n:]; CT = {5126:("f4",4),5123:("u2",2),5125:("u4",4)}; NC = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
    def a(i): q = j["accessors"][i]; v = j["bufferViews"][q["bufferView"]]; t,_ = CT[q["componentType"]]; c = NC[q["type"]]; return np.frombuffer(b,dtype="<"+t,count=q["count"]*c,offset=v.get("byteOffset",0)+q.get("byteOffset",0)).reshape(-1,c)
    p = j["meshes"][0]["primitives"][0]; return a(p["attributes"]["POSITION"]),a(p["attributes"]["TEXCOORD_0"]),a(p["indices"]).reshape(-1,3)
def nn(*p): return noise.noise(Vector(p))
def yaz(ad, V, F, UV=None, C=None, duz=False):
    me = bpy.data.meshes.new(ad); me.from_pydata([tuple(C4 @ Vector(q)) for q in V],[],F); me.update(); o = bpy.data.objects.new(ad,me); bpy.context.scene.collection.objects.link(o)
    uv = me.uv_layers.new(name="UV")
    for l in me.loops: uv.data[l.index].uv = (UV[l.vertex_index][0],1-UV[l.vertex_index][1]) if UV else (0.,0.)
    if C: ca = me.color_attributes.new(name="Col",type='FLOAT_COLOR',domain='POINT'); ca.data.foreach_set("color",[u for q in C for u in (*q,1.)]); me.color_attributes.active_color = ca
    me.polygons.foreach_set("use_smooth",[not duz]*len(me.polygons)); me.update(); print(ad,sum(len(p.vertices)-2 for p in me.polygons),"ucgen"); return o
def dudak():
    """elips kesitli halka: köşeli profilin (4 düz pah) 3–10 mm dışında; yalnız dışa doğru döküm pürüzü"""
    P,U,_ = oku("dev_namlu"); r = np.hypot(P[:,0],P[:,1]); k = (P[:,2] < -4.38) & (r > 0.9); fi = np.abs(np.degrees(np.arctan2(P[k,1],P[k,0]))-90.); fi = np.where(fi > 180,360-fi,fi); v = U[k,1]; o = np.argsort(fi); fi,v = fi[o],v[o]; q = np.unique(np.round(fi,1)); vt = np.array([v[np.abs(fi-a) < 0.3].mean() for a in q])
    N = 128; za,ra,A,B = -4.503,1.246,0.116,0.124; hal = [(-4.606,1.190,0.4175)]
    for t in list(np.linspace(-78,96,13))+[118,140,160,176]: a = math.radians(t); hal.append((za-A*math.cos(a),ra+B*math.sin(a),float(np.interp(t,(-78,-20,20,48,90,130,160,190),(0.4193,0.4240,0.4300,0.4392,0.4503,0.4618,0.4705,0.4792)))))
    hal.append((-4.392,1.215,0.4800)); V = []; UV = []; F = []; M = N+2      # iki dikiş: tepe ve dip (aynalı açılım)
    A_ = [math.pi/2+TAU*i/N for i in range(N//2+1)]+[math.pi/2+TAU*i/N for i in range(N//2,N+1)]      # sol yarı (x<0), sağ yarı
    for j,(z,rr,u) in enumerate(hal):
        for i,a in enumerate(A_):
            p = 0.0035*max(0.,nn(math.cos(a)*3.1,math.sin(a)*3.1,z*4+2))+0.002*max(0.,nn(math.cos(a)*9,math.sin(a)*9,z*9)); e = p if 0 < j < len(hal)-1 else 0.; q_ = abs(math.degrees(a)-90.); q_ = 360-q_ if q_ > 180 else q_
            V.append((math.cos(a)*(rr+e),math.sin(a)*(rr+e),z-e*0.5)); UV.append((u+(1. if i <= N//2 else 0.),float(np.interp(q_,q,vt))))
    for j in range(len(hal)-1):
        for i in range(M-1):
            if i == N//2: continue
            a = j*M+i; F.append((a,a+M,a+M+1,a+1))
    return yaz("Dudak",V,F,UV)
def namlu_ici():
    """namlunun içi: ağızda is lekeli tunç, içe doğru kapkara; dipte kapalı"""
    V = []; F = []; C = []; N = 56; Z = (-4.565,-4.49,-4.38,-4.22,-4.0,-3.7,-3.3,-2.7)
    for j,z in enumerate(Z):
        d = z+4.565
        for i in range(N):
            a = TAU*i/N; rr = 0.852 if j else 0.866; V.append((math.cos(a)*rr,math.sin(a)*rr,z)); isl = min(1.,max(0.,d*1.5+0.10+0.55*nn(math.cos(a)*4,math.sin(a)*4,z*0.8)+0.25*nn(math.cos(a)*11,math.sin(a)*11,z*2))); isl = isl**0.6; C.append(tuple(p*(1-isl)+q*isl for p,q in zip((0.34,0.245,0.145),(0.050,0.044,0.040) if d < 0.9 else (0.02,0.018,0.018))))
    for j in range(len(Z)-1):
        for i in range(N): a,b = j*N+i,j*N+(i+1)%N; F.append((a,b,b+N,a+N))
    n = len(V); V.append((0,0,Z[-1])); C.append((0.012,0.012,0.012)); F.extend([(n-N+i,n-N+(i+1)%N,n) for i in range(N)]); return yaz("Namluici",V,F,None,C)
def civiler():
    """dövme, kare başlı, dört yüzlü, eğri çakılmış çiviler: kızaktaki altıgen perçinlerin yerinde"""
    P,U,I = oku("dev_kizak"); X = 1.30; L = []; KZ = [z*0.985 for z in (-4.20,-1.40,1.40,4.20)]; x_ = (1,0,0)
    for s in (-1,1): L += [((X+x,y,s*4.602),(0,0,s),0.034,0.022) for x in (-0.22,0.,0.22) for y in (0.46,0.64)]+[((X+0.3305,y,s*4.42),x_,0.030,0.020) for y in (0.47,0.64)]
    for z in (-3.5,0.,3.5): L += [((1.904,y,z),x_,0.028,0.020) for y in (0.09,0.23)]+[((1.70,0.311,z),(0,1,0),0.028,0.020)]
    for i,z in enumerate(KZ): L += [((X+x,0.739,z),(0,1,0),0.046,0.040) for x in (-0.20,0.20)]
    for z in KZ: L += [((X+0.330,y,z+0.026*(-1)**int(y*6)),x_,0.036,0.026) for y in (0.12,0.29,0.46,0.63)]
    L += [((X+0.326,0.555,0.765+q),x_,0.028,0.020) for q in (-0.24,-0.10,0.10,0.24)]
    for z in (-2.35,2.35): L += [((X+0.327,0.46+a,z+b),x_,0.018,0.013) for a in (-0.085,0.085) for b in (-0.085,0.085)]
    for z,x in ((-2.60,1.10),(1.602,1.10)): L += [((x+0.016,y,z),x_,0.026,0.018) for y in (0.81,1.00)]
    # demirin atlastaki yeri: burun levhasının ortasındaki üçgenler
    m = P[I].mean(1); e1,e2 = P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]; al = np.linalg.norm(np.cross(e1,e2),axis=1); k = (np.abs(m[:,2]-4.60) < 0.02)&(np.abs(m[:,1]-0.556) < 0.18)&(np.abs(m[:,0]-1.30) < 0.33); t = np.argmax(np.where(k,al,0)); uv0 = U[I[t]].mean(0); p_,q_ = U[I[t][1]]-U[I[t][0]],U[I[t][2]]-U[I[t][0]]; ol = math.sqrt(abs(p_[0]*q_[1]-p_[1]*q_[0])/al[t]); print("demir uv",uv0,"olcek",ol)
    r = random.Random(77); V = []; F = []; UV = []
    for sx in (1,-1):
        for p,d,rr,h in L:
            D = Vector(d); a_ = Vector((0,1,0)) if abs(D.y) < 0.5 else Vector((0,0,1)); u = D.cross(a_).normalized(); w = u.cross(D); t = r.uniform(-0.30,0.30); u,w = u*math.cos(t)+w*math.sin(t),w*math.cos(t)-u*math.sin(t); s = rr*r.uniform(1.04,1.16); uc = (r.uniform(-.22,.22)*s,r.uniform(-.22,.22)*s); n = len(V); du = (r.uniform(-.10,.10),r.uniform(-.03,.03))
            K = [(cx*s*r.uniform(0.97,1.10),cy*s*r.uniform(0.97,1.10)) for cx,cy in ((-1,-1),(1,-1),(1,1),(-1,1))]
            for y,q in ((-0.004,1.0),(h*0.80,0.92)):
                for a,b in K: V.append(Vector(p)+u*a*q+w*b*q+D*y); UV.append((a,b))
            V.append(Vector(p)+u*uc[0]+w*uc[1]+D*h*r.uniform(1.28,1.50)); UV.append(uc); UV[n:] = [(uv0[0]+(du[0]+a)*ol,uv0[1]+(du[1]+b)*ol) for a,b in UV[n:]]
            q = [(n+i,n+(i+1)%4,n+4+(i+1)%4,n+4+i) for i in range(4)]+[(n+4+i,n+4+(i+1)%4,n+8) for i in range(4)]
            if sx < 0:
                for i in range(n,len(V)): V[i] = Vector((-V[i].x,V[i].y,V[i].z))
            # dışa dönük sarım
            c = sum((V[i] for i in range(n,n+9)),Vector())/9
            for f in q: N_ = (V[f[1]]-V[f[0]]).cross(V[f[2]]-V[f[0]]); F.append(f if N_.dot(V[f[0]]+V[f[2]]-c*2) > 0 else f[::-1])
    return yaz("Civi",V,F,UV,duz=True)
if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True); dudak(); namlu_ici(); civiler(); bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=OUT+"bat_topek.glb",use_selection=True,export_format='GLB',export_yup=True,export_materials='NONE',export_tangents=True,export_vertex_color='ACTIVE')
