# batarya_zemin.py [ao] — mevzinin yeri: ağ (bat_yer.glb), maske (R kuytu gölgesi, G çamur/nem, B saman/kuru ot, A is-barut-kül) ve iz kabartması.
# Alan: x −17…17, z −15…19 (34 m). Çarpışma levhası (y 0) değişmez; ağ düzlükte y ≈ 0, düşman yanında toprak set.
import sys, math, os, json, time; sys.path.insert(0,'/root/is/blender/toplar')
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
X0,Z0,S = -17.,-15.,34.; N = 2048; NM = 1024; OUT = "/root/is/cikti/"; rs = np.random.default_rng(1453)
def gur(n, m, ok=6, pur=0.55, tohum=0):
    """n×n fbm, en iri dalga boyu m metre; 0..1 (ort 0,5)"""
    r = np.random.default_rng(1000+tohum); t = np.zeros((n,n)); a = 1.; s_ = 0.; yy,xx = np.mgrid[0:n,0:n]/n*S
    for o in range(ok):
        g = max(2,int(S/m*2**o)); 
        if g > n/2: break
        G = r.random((g+4,g+4)); t += a*map_coordinates(G,[yy/S*g+1,xx/S*g+1],order=3,mode='reflect'); s_ += a; a *= pur
    t /= s_; t = (t-t.mean())/(t.std()*5)+0.5; return np.clip(t,0,1)
def sm(x,a,b): t = np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def izgara(n): u = (np.arange(n)+0.5)/n*S; return np.meshgrid(u+X0,u+Z0)      # [z][x]
def set_y(x, z, g=0.5, g2=0.5):
    """toprak setin yüksekliği (m): gabionların ardında, düşman yanında; yanlarda alçak set (z < 3)"""
    ax = np.abs(x); on = sm(ax,4.55,6.2)*(1-sm(ax,14.6,16.4)); H = 1.50*on*(0.82+0.42*g); ic = np.where(ax < 8.75,-7.05,-7.95); p = np.where(z > -8.75,sm(z,ic+0.12,-8.75) if False else 1-sm(z,-8.75,ic),sm(z,-12.4,-8.95)**0.85); y = H*p
    yn = sm(ax,13.35,14.35)*(1-sm(ax,14.75,16.6)); boy = sm(z,-9.4,-7.0)*(1-sm(z,1.6,3.0)); y2 = 1.05*yn*boy*(0.78+0.5*g2); return np.maximum(y,y2)
def cizgi(n, P, w, x, z):
    """kırık çizgiye uzaklık (m), çizgi boyunca yol (m)"""
    d = np.full(x.shape,1e9); s = np.zeros(x.shape); L = 0.
    for (a,b) in zip(P,P[1:]):
        vx,vz = b[0]-a[0],b[1]-a[1]; l = math.hypot(vx,vz); t = np.clip(((x-a[0])*vx+(z-a[1])*vz)/l**2,0,1); q = np.hypot(x-a[0]-t*vx,z-a[1]-t*vz); k = q < d; d[k] = q[k]; s[k] = (L+t*l)[k]; L += l
    return d,s
def egri(P, n=26):
    P = [np.array(p,float) for p in P]; o = []
    for i in range(len(P)-1):
        a,b,c,d = P[max(0,i-1)],P[i],P[i+1],P[min(len(P)-1,i+2)]
        for k in range(n//(len(P)-1)): u = k*(len(P)-1)/n; o.append(0.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    return o+[P[-1]]
TEKER = [[(10.8,19),(9.4,13.4),(8.6,9.2),(7.3,5.0),(6.9,1.0)],[(-7.5,19),(-8.4,13.0),(-7.6,8.6),(-5.9,4.4),(-5.6,0.4)],[(1.8,19),(1.4,14.),(0.4,10.),(0.,7.2)]]
YOL = [([(-2.7,2.3),(-2.45,0.),(-2.6,-3.0),(-2.2,-5.2)],70),([(3.7,-0.5),(3.0,-2.0),(2.7,-3.8),(2.0,-5.3)],60),([(2.8,5.4),(2.6,3.2),(2.5,0.6),(2.8,-3.0),(2.2,-5.2)],80),([(-2.8,5.6),(-2.4,3.4),(-2.5,0.)],50),([(-2.6,5.2),(0.,7.2),(2.8,5.2)],60),([(4.6,4.4),(3.4,5.6),(1.6,7.4)],36),([(-14.,13.7),(-7.,13.2),(0.,13.8),(7.,13.3),(14.,13.9)],230),([(-13.,12.7),(0.,12.8),(13.,12.6)],150),([(-8.5,10.),(-5.,7.),(-3.,5.4)],50),([(9.,10.),(7.,7.),(6.3,4.6)],50),([(6.4,3.6),(8.5,1.),(9.,-3.)],44),([(-4.6,2.),(-6.8,-0.5),(-6.8,-4.4)],46)]
def haritalar():
    x,z = izgara(N); g1 = gur(N,5.,6,0.55,1); g2 = gur(N,1.6,6,0.6,2); g3 = gur(N,0.35,4,0.6,3); H = 0.030*(g1-0.5)+0.022*(g2-0.5)+0.010*(g3-0.5); cam = np.zeros((N,N)); acik = np.zeros((N,N))
    gx = (gur(N,3.,3,0.5,4)-0.5)*0.5
    for t in TEKER:
        P = egri(t)
        for s in (-0.62,0.62):
            Q = []
            for i,p in enumerate(P): d = P[min(i+1,len(P)-1)]-P[max(i-1,0)]; d = d/np.linalg.norm(d); Q.append((p[0]-d[1]*s,p[1]+d[0]*s))
            d,yol = cizgi(N,Q,0.1,x+gx*0.9+(g2-0.5)*0.30,z); boy = sum(math.hypot(b[0]-a[0],b[1]-a[1]) for a,b in zip(Q,Q[1:])); gucu = (0.20+0.80*sm(g1*0.5+g2*0.5,0.36,0.62))*sm(boy-yol,0.2,4.5); H -= 0.040*np.exp(-(d/0.055)**4)*gucu; H += 0.016*np.exp(-((d-0.105)/0.040)**2)*gucu; cam = np.maximum(cam,0.52*np.exp(-(d/0.11)**2)*gucu); acik = np.maximum(acik,0.7*np.exp(-((d-0.12)/0.06)**2)*gucu)
    def ayak(px,pz,a,gc,sol):
        w = int(0.24/S*N)+1; j,i = int((px-X0)/S*N),int((pz-Z0)/S*N)
        if j-w < 0 or i-w < 0 or j+w >= N or i+w >= N: return
        xx,zz = x[i-w:i+w,j-w:j+w]-px,z[i-w:i+w,j-w:j+w]-pz; u = xx*math.cos(a)+zz*math.sin(a); v = -xx*math.sin(a)+zz*math.cos(a); v = v-sol*0.012*np.cos(u*11); e = np.minimum(np.hypot((u-0.045)/0.092,v/0.047),np.hypot((u+0.098)/0.046,v/0.038)); H[i-w:i+w,j-w:j+w] += gc*(-0.017*(1-sm(e,0.72,1.0))+0.0085*np.exp(-((e-1.16)/0.16)**2)); cam[i-w:i+w,j-w:j+w] = np.maximum(cam[i-w:i+w,j-w:j+w],0.42*gc*(1-sm(e,0.7,1.05)))
    asi = np.zeros((N,N))
    for P,n in YOL:
        P = egri(P,30); d,_ = cizgi(N,P,0.5,x+gx,z); asi = np.maximum(asi,np.exp(-(d/0.62)**2)); L_ = len(P)
        for q in range(n): t = rs.random()*(L_-1.01); i = int(t); p = P[i]+(P[i+1]-P[i])*(t-i); y_ = P[i+1]-P[i]; a = math.atan2(y_[1],y_[0])+(math.pi if rs.random() < 0.5 else 0)+rs.normal(0,0.22); ayak(p[0]+rs.normal(0,0.34),p[1]+rs.normal(0,0.34),a,rs.uniform(0.45,1.),1 if rs.random() < 0.5 else -1)
    zk = z+gx*2.2+(g2-0.5)*1.1; asi = np.maximum(asi,sm(zk,11.9,12.9)*(1-sm(zk,14.4,15.8))*(0.55+0.45*sm(g1,0.36,0.60))); H -= 0.020*asi
    # ıslak: su fıçısının ve küpün dibi, sünger kovası; çukurda birikinti
    for px,pz,r in ((-3.4,1.0,0.85),(-3.05,0.95,0.55),(-3.4,-2.0,0.60),(8.9,8.9,1.2),(-7.7,9.4,1.0)): cam = np.maximum(cam,0.88*(1-sm(np.hypot(x-px,z-pz)+(g2-0.5)*1.3+(g3-0.5)*0.5,r*0.10,r)))
    cam = np.maximum(cam,0.55*sm(g1*0.6+g2*0.4,0.70,0.80)*(0.35+0.65*sm(np.abs(x),6.,11.)))      # seyrek çamur: iri yuvarlak leke yok
    teker = cam.copy(); cam = np.maximum(cam,0.27*np.clip(asi*1.25+0.35*(g2-0.5),0,1))                  # 0–0,27: çiğnenmiş yol (gölgelendirici soluk, sıkışmış toprak çizer)
    kar = np.hypot(x*0.92,(z-4.2)); yay = np.exp(-((kar-2.55-(g2-0.5)*0.9)/0.62)**2)*sm(z,4.7,5.9)*(0.55+0.45*sm(g3,0.35,0.6))
    # saman: depo çevresi, çit dibi, yem yolu
    sam = 0.70*sm(g2*0.6+g3*0.4,0.62,0.72)*(1-asi)*sm(np.maximum(np.abs(x)-9.5,z-9.),0.,3.)
    for px,pz,r in ((-4.7,2.6,1.6),(-3.0,6.7,1.3),(6.2,2.5,1.2),(9.4,4.6,1.8),(-9.6,3.6,2.0),(0.4,9.4,1.6)): sam = np.maximum(sam,0.95*(1-sm(np.hypot(x-px,z-pz)+(g2-0.5)*1.8,r*0.35,r)))
    # is/barut: ağız önü yelpazesi (düşman yanına), falya altı, dökülmüş barut izi; kül: meşale dibi
    r = np.hypot(x*1.15,(z+7.6)*0.72); iss = 0.95*(1-sm(r+(g1-0.5)*3.2+(g2-0.5)*2.0,1.4,5.2))*(1-sm(z,-5.4,-3.6)); 
    for px,pz,r0,k in ((-3.0,2.05,0.55,0.9),(-3.3,1.55,0.50,0.7),(0.95,3.3,0.8,0.6),(-0.95,3.3,0.8,0.6),(-8.62,-5.28,0.6,0.6),(8.40,-5.22,0.6,0.6),(-6.9,12.15,0.6,0.6),(6.9,12.15,0.6,0.6)): iss = np.maximum(iss,k*(1-sm(np.hypot(x-px,z-pz)+(g2-0.5)*0.8+(g3-0.5)*0.35,r0*0.2,r0)))
    iss = np.maximum(iss,0.62*yay)                      # topun arkasında kararmış yay (geri tepme ve ağızotu isi)
    d,_ = cizgi(N,egri([(-3.1,2.0),(-2.7,0.6),(-2.65,-1.5),(-2.2,-4.0),(-1.7,-5.1)],30),0.1,x+gx*0.5,z); iss = np.maximum(iss,0.62*np.exp(-(d/0.055)**2)*sm(g2,0.42,0.62))
    G = np.gradient(H,S/N); nz,nx = -G[0],-G[1]; k = 1.0; L_ = np.sqrt((nx*k)**2+(nz*k)**2+1); nrm = np.stack([nx*k/L_,nz*k/L_],2)*0.5+0.5; hh = np.clip((H-gaussian_filter(H,40))/0.07+0.5,0,1)
    Image.fromarray((np.concatenate([nrm,hh[:,:,None]],2)*255+0.5).astype(np.uint8)).save(OUT+"bat_yer_iz.png")
    kuc = lambda a: np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).resize((NM,NM),Image.LANCZOS))
    np.savez(OUT+"bat_yer_maske.npz",cam=kuc(cam),sam=kuc(sam),iss=kuc(iss)); print("HARITA",cam.mean(),sam.mean(),iss.mean(),"iz",nrm.min(),nrm.max(),flush=True)
def ag_ve_ao():
    import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
    from araz import C4, T, R, ic, grup, GRUP; from mathutils import Matrix, Vector, noise
    import batarya as BT, batarya2 as BT2, batarya3 as BT3, esya as ES, batarya_yer as YR
    t0 = time.time(); xs = list(np.arange(-17,17.01,0.85)); zs = [-15,-14,-13.2,-12.5,-11.8,-11.1,-10.4,-9.8,-9.3,-8.9,-8.5,-8.1,-7.75,-7.4,-7.05,-6.6,-6.0,-5,-3.8,-2.6,-1.4,-0.2,0.8,1.6,2.3,3.0,4.2,5.6,7,8.6,10.2,11.8,13.4,15,16.8,19]
    nn = lambda x,z,k,o=0.: noise.noise(Vector((x*k+o,z*k-o*0.7,o)))
    V = []; 
    for z in zs:
        for x in xs: xx = x+(0.16*nn(x,z,1.3,5.) if abs(x) < 16.9 else 0); y = float(set_y(np.array(xx),np.array(z),0.5+0.9*nn(xx,z,0.55),0.5+0.9*nn(xx,z,0.6,3.))); y += 0.16*nn(xx,z,1.7,8.)*min(1.,y/0.5)+0.010*nn(xx,z,0.8,2.)-(0.012 if y < 0.01 else 0.); V.append((xx,y,z))
    nx = len(xs); F = [(j*nx+i,(j+1)*nx+i,(j+1)*nx+i+1,j*nx+i+1) for j in range(len(zs)-1) for i in range(nx-1)]
    me = bpy.data.meshes.new("Yer"); me.from_pydata([tuple(C4 @ Vector(v)) for v in V],[],F); me.update(); o = bpy.data.objects.new("Yer",me); bpy.context.scene.collection.objects.link(o)
    if me.polygons[0].normal.z < 0: me.flip_normals()
    uv = me.uv_layers.new(name="UV")
    for l in me.loops: v = V[l.vertex_index]; uv.data[l.index].uv = ((v[0]-X0)/S,1-(v[2]-Z0)/S)
    me.polygons.foreach_set("use_smooth",[True]*len(me.polygons)); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=OUT+"bat_yer.glb",use_selection=True,export_format='GLB',export_yup=True,export_materials='NONE',export_tangents=True); print("YER",len(F)*2,"ucgen",flush=True)
    # eşyayı yerine koy (her parça bir kez kurulur, kopyalanır)
    hz = {}; ur = {}; ur.update(BT.LISTE); ur.update(BT2.LISTE); ur.update(BT3.LISTE); ur.update(ES.LISTE); sc = bpy.context.scene
    def koy(ad, M):
        if ad not in hz: GRUP.clear(); grup("x"); ur[ad](); hz[ad] = [(q.data,q.matrix_world.copy()) for q in GRUP["x"]]; [bpy.data.objects.remove(q) for q in GRUP["x"]]
        for d,m in hz[ad]: q = bpy.data.objects.new("k",d); sc.collection.objects.link(q); q.matrix_world = C4 @ M @ C4.inverted() @ m
    for ku,p,x,y,z,ry,rx,rz,s in YR.L:
        if p in ("KovaKulp","SancakA","SancakB"): continue
        koy(p,T((x,y,z)) @ R(rx,ry,rz) @ Matrix.Scale(s,4))
    koy("Iskele",Matrix.Identity(4)); koy("Siperlik",T((0,4.3,-6.5)))
    for x in (4.25,-4.25): koy("Bocurgat",T((x,1.16,-6.03)))
    for d,m in hz["Iskele"]: q = bpy.data.objects.new("k",d); sc.collection.objects.link(q); q.matrix_world = Matrix.Scale(-1,4,(1,0,0)) @ m
    for sx in (-1.3,1.3): bpy.ops.mesh.primitive_cube_add(size=1,location=C4 @ Vector((sx,0.36,0))); bpy.context.object.scale = (0.62,9.2,0.72)
    bpy.ops.mesh.primitive_cube_add(size=1,location=C4 @ Vector((0,0.4,0))); bpy.context.object.scale = (2.0,8.6,0.5); bpy.ops.mesh.primitive_cylinder_add(radius=1.05,depth=8.6,location=C4 @ Vector((0,1.6,0)),rotation=(math.pi/2,0,0))
    print("SAHNE",len(sc.objects),round(time.time()-t0),"sn",flush=True)
    m = bpy.data.materials.new("ao"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); a = nt.nodes.new("ShaderNodeAmbientOcclusion"); a.samples = 24; a.inputs["Distance"].default_value = 1.15; e = nt.nodes.new("ShaderNodeEmission"); c = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(a.outputs["AO"],e.inputs[0]); nt.links.new(e.outputs[0],c.inputs[0]); im = bpy.data.images.new("ao",NM,NM); im.colorspace_settings.name = 'Non-Color'; q = nt.nodes.new("ShaderNodeTexImage"); q.image = im; nt.nodes.active = q; o.data.materials.append(m)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 8; sc.cycles.use_denoising = False; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; sc.render.bake.margin = 4; bpy.ops.object.bake(type='EMIT'); p = np.zeros(NM*NM*4,np.float32); im.pixels.foreach_get(p); ao = p.reshape(NM,NM,4)[::-1,:,0]; ao = gaussian_filter(ao,0.7); np.save(OUT+"bat_yer_ao.npy",ao); print("AO",ao.min(),ao.mean(),round(time.time()-t0),"sn",flush=True)
def birlestir():
    q = np.load(OUT+"bat_yer_maske.npz"); ao = np.load(OUT+"bat_yer_ao.npy"); Image.fromarray(np.stack([(np.clip(ao,0,1)*255).astype(np.uint8),q["cam"],q["sam"],np.maximum(q["iss"],1)],2)).save(OUT+"bat_yer_maske.png"); print("MASKE")
if __name__ == "__main__":
    a = sys.argv[1:] or ["harita","ao"]
    if "harita" in a: haritalar()
    if "ao" in a: ag_ve_ao()
    birlestir()
