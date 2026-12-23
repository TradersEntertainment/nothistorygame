# sahne.py — önizleme/hüküm sahneleri: "sur" (18B mazgalı), "ordugah" (kuşatma toprağı, uzakta surlar), "yol". Işık: "gun", "aksam"
import sys, time; sys.path.append("/root/is/blender/top")
from malzeme import *
import numpy as np
def _zem(m):
    w = m.dunya; g = m.gur(w,0.55,7,0.6); g2 = m.gur(w,4.2,7,0.66); g3 = m.gur(w,38.,5,0.7); cr = m.vor(w,17.); cc = m.ayir(m.vor(w,17.,'F1',"Color")); cak = m.car(m.ara(cr,0.30,0.20),m.ara(cc[0],0.80,0.82)); c = hx("70583e")
    a = m.kar(m.ara(g,0.32,0.68),k_(c,0.72),k_(c,1.18)); a = m.kar(m.ara(g2,0.35,0.70,0.5,0.),a,k_(c,0.52)); a = m.kar(m.ara(g3,0.35,0.7,0.35,0.),a,k_(c,0.45)); a = m.kar(cak,a,m.kar(cc[1],hx("8f8472"),hx("655b4d"))); ot = m.car(m.ara(m.gur(w,0.8,6,0.68),0.52,0.62),m.ara(g3,0.3,0.6)); a = m.kar(m.car(ot,0.75),a,m.kar(g3,hx("5a5a2e"),hx("7c7443")))
    return m.son(a,0.95,0.,m.top_(m.car(m.cik(g2,0.5),0.05),m.car(m.cik(g3,0.5),0.012),m.car(cak,0.010)),1.0,bevel=0.)
def zemin(boy=60, n=300, iz=(), rng=None):
    """çiğnenmiş ordugâh toprağı: engebe + tekerlek izi. iz: [(x, en)]"""
    rng = rng or random.Random(9); bm = bmesh.new(); g = []
    u = [math.copysign(abs(t)**2.2,t)*boy for t in np.linspace(-1,1,n)]
    def yuk(x,z):
        h = 0.05*NS(Vector((x*0.35,z*0.35,1.)))+0.022*NS(Vector((x*1.7,z*1.7,5.)))+0.008*NS(Vector((x*7,z*7,9.)))
        for x0,e in iz: h -= 0.035*math.exp(-((x-x0-0.10*NS(Vector((z*0.4,x0,0))))/e)**2)
        return h+0.0006*max(0,abs(x)+abs(z)-14)**2*(0.6+0.8*NS(Vector((x*0.03,z*0.03,2.))))
    for x in u: g.append([bm.verts.new((x,yuk(x,z)-0.012,z)) for z in u])
    for i in range(n-1):
        for j in range(n-1): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    grup("zemin"); o = ekle(bm,bir("zemin_o",_zem),eksen=0,ad="zemin"); return yuk
def cakil(yuk, n, r0, r1, rng, sx=9, bos=None):
    ms = [gulle2("8f8675",0.3,"c1"),gulle2("6f675a",0.3,"c2")]
    for _ in range(n):
        x,z = rng.uniform(-sx,sx),rng.uniform(-sx,sx)
        if bos and bos(x,z): continue
        rr = r0+(r1-r0)*rng.random()**3; bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2 if rr < 0.05 else 3,radius=rr); f = Vector((rng.uniform(-9,9),)*3)
        for v in bm.verts: q = v.co.normalized(); v.co *= 1+0.45*NS(q*1.6+f); v.co.y *= 0.62
        ekle(bm,rng.choice(ms),(x,yuk(x,z)+rr*0.15,z),(0,rng.uniform(0,360),0),ad="cakil")
def _otm(m): d = m.ayir(m.loc); a = m.kar(m.rnd,hx("6d6a33"),hx("98895a")); return m.son(m.kar(m.ara(m.gur(m.dunya,6.,2),0.4,0.65,0.,0.6),a,hx("49522a")),0.8,0.,bevel=0.)
def otlar(yuk, n, rng, sx=9, bos=None):
    import tasci
    m = bir("ot_o",_otm)
    for _ in range(n):
        x,z = rng.uniform(-sx,sx),rng.uniform(-sx,sx)
        if bos and bos(x,z): continue
        tasci.ot((x,yuk(x,z)-0.015,z),rng,m,rng.uniform(0.07,0.20),rng.randint(16,34))
def tepeler(z0=-190, h=34, renk=("8d875a","6b7043"), tohum=0., boy=900, dagil=0.006, dip=-1.5):
    bm = bmesh.new(); N = 140; K = 34; g = []
    for i in range(N+1):
        s = []
        for j in range(K): x = -boy+2*boy*i/N; z = z0-j*14; q = min(1,j/18); s.append(bm.verts.new((x,dip+(h+h*0.4*NS(Vector((x*dagil,1.3+tohum,0)))+h*0.18*NS(Vector((x*0.02,z*0.02,4+tohum))))*q*q*(3-2*q)+1.2*NS(Vector((x*0.05,z*0.05,0))),z)))
        g.append(s)
    for i in range(N):
        for j in range(K-1): bm.faces.new((g[i][j],g[i+1][j],g[i+1][j+1],g[i][j+1]))
    def f(m):
        w = m.dunya; a = m.kar(m.ara(m.gur(w,0.02,6,0.6),0.4,0.6),hx(renk[0]),hx(renk[1])); a = m.kar(m.ara(m.vor(m.kay(w,m.olc(m.n_renk(w,0.10),(4.,)*3)),0.10),0.20,0.42,1.,0.),a,hx("3c4a2a")); a = m.kar(m.ara(m.gur(w,0.35,5),0.45,0.7,0.,0.5),a,hx("4d512f")); return m.son(m.kar(0.34,a,hx("9fb0bd")),1.0,0.,bevel=0.)
    grup("uzak"); ekle(bm,bir("tepe_o"+str(tohum),f),eksen=0,ad="tepe")
def surlar_uzak(z=-95., y0=0.):
    """ufukta Theodosius surları: iç/dış sur, kuleler, tuğla bant (uzak dekor)"""
    def f(m):
        w = m.dunya; d = m.ayir(w); b = m.mat('FRACT',m.mat('DIVIDE',d[2],2.6)); g = m.gur(w,0.5,6); i = m.gur(w,3.,5); a = m.kar(g,hx("a89a7f"),hx("8a7d66")); a = m.kar(m.ara(b,0.80,0.82,0.,0.75),a,hx("9a5f48")); a = m.kar(m.ara(i,0.4,0.7,0.4,0.),a,hx("5c5344")); return m.son(m.kar(0.26,a,hx("aebccb")),1.,0.,m.car(i,0.05),1.0,bevel=0.)
    mt = bir("uzaksur",f); grup("uzak"); rng = random.Random(4)
    def dizi(z,h,k,ad,kh,ke):
        kutu((520,h,3.),(0,y0+h/2,z),mt,pah=0.); n = 520//2
        bm = bmesh.new()
        for i in range(n):
            if i%2: continue
            v = bmesh.ops.create_cube(bm,size=1)["verts"]
            for q in v: q.co = Vector((q.co.x*1.25-260+i*2.+1,q.co.y*1.3+y0+h+0.6,q.co.z*1.0+z+1.0))
        ekle(bm,mt,ad="mazgal")
        for i in range(-7,8):
            x = i*k+ad; o = kutu((ke,kh,ke),(x,y0+kh/2,z+ke*0.35),mt,pah=0.); bm = bmesh.new()
            for a in range(5):
                for (u,w_) in ((-0.5+0.25*a,0.46),(-0.5+0.25*a,-0.46),(0.46,-0.5+0.25*a),(-0.46,-0.5+0.25*a)):
                    if a%2 == 0:
                        for q in bmesh.ops.create_cube(bm,size=1)["verts"]: q.co = Vector((q.co.x*1.3+x+u*ke,q.co.y*1.4+y0+kh+0.6,q.co.z*1.3+z+ke*0.35+w_*ke))
            ekle(bm,mt,ad="mazgal")
    dizi(z,9.,34.,17.,12.5,7.); dizi(z-18,12.5,36.,0.,19.,10.)
def deniz():
    def f(m): w = m.dunya; a = m.gur(m.olc(w,(0.35,0.9,1.)),1.,6,0.62); b = m.gur(m.olc(w,(1.2,2.6,1.)),1.,5,0.6); return m.son(hx("16414f"),0.12,0.,m.mat('ADD',a,m.mat('MULTIPLY',b,0.35)),0.55,bevel=0.)
    grup("uzak"); kutu((900,0.1,260),(0,-9.62,-133),bir("deniz_o",f),pah=0.)
ISIK = {"gun":dict(yon=(-0.66,0.62,0.52),guc=4.3,renk="ffe9cb",aci=0.012,gok=0.85,poz=0.0,el=36),"aksam":dict(yon=(-0.80,0.20,0.42),guc=3.0,renk="ffb476",aci=0.02,gok=1.25,poz=0.50,el=9)}
def gok(isik="gun", yon=None):
    sc = bpy.context.scene; q = ISIK[isik]; L = bpy.data.lights.new("g",'SUN'); L.energy = q["guc"]; L.color = hx(q["renk"]); L.angle = q["aci"]; o = bpy.data.objects.new("g",L); sc.collection.objects.link(o); v = C4.to_3x3() @ Vector(yon or q["yon"]); o.rotation_euler = v.to_track_quat('Z','Y').to_euler()
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; nt = w.node_tree; b = nt.nodes["Background"]; N = nt.nodes.new; k = nt.links.new
    tc = N("ShaderNodeTexCoord"); sp = N("ShaderNodeSeparateXYZ"); k(tc.outputs["Generated"],sp.inputs[0]); cr = N("ShaderNodeValToRGB"); k(sp.outputs[2],cr.inputs[0]); e = cr.color_ramp.elements
    D = [(0.0,"e2dccb"),(0.05,"d3d8d6"),(0.18,"a4c0d6"),(0.7,"4a7fb4")] if isik == "gun" else [(0.0,"f0a56a"),(0.05,"e9b083"),(0.16,"b9a7a4"),(0.38,"7f8ea8"),(0.8,"465b82")]
    e[0].position,e[0].color = D[0][0],(*hx(D[0][1]),1); e[1].position,e[1].color = D[-1][0],(*hx(D[-1][1]),1)
    for p,c in D[1:-1]: z = e.new(p); z.color = (*hx(c),1)
    # ince bulut: yön / (yükseklik + pay) düzleminde gürültü
    ad = N("ShaderNodeMath"); ad.operation = 'ADD'; k(sp.outputs[2],ad.inputs[0]); ad.inputs[1].default_value = 0.10; bo = N("ShaderNodeVectorMath"); bo.operation = 'DIVIDE'; k(tc.outputs["Generated"],bo.inputs[0]); cb = N("ShaderNodeCombineXYZ"); [k(ad.outputs[0],cb.inputs[i]) for i in range(3)]; k(cb.outputs[0],bo.inputs[1])
    ns = N("ShaderNodeTexNoise"); k(bo.outputs[0],ns.inputs["Vector"]); ns.inputs["Scale"].default_value = 0.85; ns.inputs["Detail"].default_value = 9; ns.inputs["Roughness"].default_value = 0.58; ns.inputs["Distortion"].default_value = 0.4
    mr = N("ShaderNodeMapRange"); mr.interpolation_type = 'SMOOTHSTEP'; k(ns.outputs[0],mr.inputs[0]); mr.inputs[1].default_value = 0.50; mr.inputs[2].default_value = 0.78; mr.inputs[4].default_value = 0.75; yk = N("ShaderNodeMapRange"); k(sp.outputs[2],yk.inputs[0]); yk.inputs[1].default_value = 0.02; yk.inputs[2].default_value = 0.16
    ca = N("ShaderNodeMath"); ca.operation = 'MULTIPLY'; k(mr.outputs[0],ca.inputs[0]); k(yk.outputs[0],ca.inputs[1]); mx = N("ShaderNodeMix"); mx.data_type = 'RGBA'; k(ca.outputs[0],mx.inputs[0]); k(cr.outputs[0],mx.inputs[6]); mx.inputs[7].default_value = (*hx("f4f1ea" if isik == "gun" else "f3c3a0"),1); k(mx.outputs[2],b.inputs[0]); b.inputs[1].default_value = q["gok"]
    sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = q["poz"]
def siluet(p, yon=0., boy=1.75, renk="7d7f82"):
    """ölçek için sade insan: metaball gövde, tek renk"""
    mb = bpy.data.metaballs.new("ins"); mb.resolution = 0.035; mb.render_resolution = 0.022; mb.threshold = 0.35; o = bpy.data.objects.new("ins",mb); bpy.context.scene.collection.objects.link(o); s = boy/1.75
    def kap(a,b,r0,r1,n=7):
        for i in range(n): t = i/(n-1); e = mb.elements.new(); q = Vector(a).lerp(Vector(b),t); e.co = (q.x*s,-q.z*s,q.y*s); e.radius = (r0+(r1-r0)*t)*s*1.62; e.stiffness = 2.0
    for x in (-1,1):
        kap((x*0.085,0.90,0),(x*0.095,0.50,0.012),0.078,0.054); kap((x*0.095,0.50,0.012),(x*0.10,0.10,-0.015),0.052,0.036); kap((x*0.10,0.045,-0.03),(x*0.115,0.035,0.13),0.036,0.030,5)
        kap((x*0.185,1.40,0),(x*0.245,1.13,0.0),0.048,0.038,6); kap((x*0.245,1.13,0.0),(x*0.255,0.86,0.06),0.036,0.026,6); kap((x*0.255,0.83,0.07),(x*0.250,0.75,0.085),0.028,0.022,3)
    kap((0,0.93,0),(0,1.12,0),0.118,0.104,5); kap((-0.055,1.15,0),(-0.10,1.36,-0.005),0.098,0.082,5); kap((0.055,1.15,0),(0.10,1.36,-0.005),0.098,0.082,5); kap((0,1.44,0),(0,1.52,0.01),0.046,0.044,3); kap((0,1.585,0.012),(0,1.665,0.014),0.068,0.066,4)
    m = bpy.data.materials.new("ins"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*hx(renk),1); b.inputs["Roughness"].default_value = 0.8; mb.materials.append(m)
    o.matrix_world = C4 @ EBEVEYN[-1] @ T(p) @ R(0,yon,0) @ C4.inverted(); return o
def kam(p, h, fov, dof=None):
    c = bpy.data.cameras.new("k"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(fov); c.clip_start = 0.03; c.clip_end = 3000; k = bpy.data.objects.new("k",c); bpy.context.scene.collection.objects.link(k); a = C4 @ Vector(p); b = C4 @ Vector(h); k.location = a; k.rotation_euler = (b-a).to_track_quat('-Z','Y').to_euler(); return k
def ayar(spp=48, en=1280, boy=None, dal=4):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = dal; sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.024; sc.render.threads_mode = 'AUTO'; sc.render.resolution_x,sc.render.resolution_y = en,boy or en*9//16; sc.render.use_persistent_data = True
def cek(k, yol):
    sc = bpy.context.scene; sc.camera = kam(*k); sc.render.image_settings.file_format = 'JPEG'; sc.render.image_settings.quality = 93; sc.render.filepath = yol; t = time.time(); bpy.ops.render.render(write_still=True); print("KARE",yol.split("/")[-1],round(time.time()-t),"sn",flush=True)
