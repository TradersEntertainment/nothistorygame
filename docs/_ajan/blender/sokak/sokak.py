# sokağın geometrisi. Binalar: ön yüz z=0, +z'ye bakar, ortası x=0. Yol/kaldırım: Garage koordinatları (x -8..8 modülü).
import os, sys; sys.path.insert(0,'/root/is/blender/garaj'); sys.path.insert(0,'/root/is/blender/sokak')
from kit import *
import kit, malz2 as z
YF = "/root/is/w19/kapi/cevA/assets/fonts/"; YT = "/root/is/blender/sokak/yazi_tipi/"      # YT: tabela yazıları (hepsi OFL; yalnız harf biçimi geometriye girer)
DEM = z.metal("3b3d40",0.5,ok=0.45); KRM = z.metal("b9bdc2",0.2,0.3); ALU = z.metal("8f949a",0.42,ok=0.1); SAC = z.boyali("8b8f92",0.45,0.8); MERM = z.duz("938e82",0.42); KAUCUK = z.lastik(); PVC = z.duz("a29e92",0.40); AHC = z.ahsap("6b4527",0.5); KARA = z.boyali("23262a",0.45); GRI = z.boyali("6f757a",0.45); YES = z.boyali("27503f",0.4); CAMK = z.gece_cam()
SICAK = z.isik_cam("ffb964",2.6); SICAK2 = z.isik_cam("ffd9a0",2.0); SOGUK = z.isik_cam("9fc4ff",1.1,0.4); TV = z.isik_cam("6f9dff",0.9,0.9,"tv"); MERD = z.isik_cam("ffe2b0",1.5,0.); VITR = z.isik_cam("ffd8a0",2.4,0.)
def k1(s,p,m,r=(0,0,0),pah=0.004,**k): return kutu(s,p,m,r,pah,seg=1,**k)
def duzlem(w,h,p,mat,r=(0,0,0)):
    bm = bmesh.new(); vs = [bm.verts.new(q) for q in ((-w/2,-h/2,0),(w/2,-h/2,0),(w/2,h/2,0),(-w/2,h/2,0))]; bm.faces.new(vs); return ekle(bm,mat,p,r,duz=True,eksen=0,ad="duz")
def cephe(w,y0,y1,delik,mat,z0=0.,kal=0.18,x0=None):
    """delikli düz cephe + pencere yanakları"""
    xa = -w/2 if x0 is None else x0; xs = sorted({xa,xa+w,*[q for d in delik for q in d[:2]]}); ys = sorted({y0,y1,*[q for d in delik for q in d[2:4]]}); bm = bmesh.new()
    def q4(a,b,c,d): bm.faces.new([bm.verts.new(v) for v in (a,b,c,d)])
    for i in range(len(xs)-1):
        for j in range(len(ys)-1):
            cx, cy = (xs[i]+xs[i+1])/2, (ys[j]+ys[j+1])/2
            if any(d[0] < cx < d[1] and d[2] < cy < d[3] for d in delik): continue
            q4((xs[i],ys[j],z0),(xs[i+1],ys[j],z0),(xs[i+1],ys[j+1],z0),(xs[i],ys[j+1],z0))
    for a,b,c,d in [e[:4] for e in delik]:
        q4((a,c,z0-kal),(a,d,z0-kal),(a,d,z0),(a,c,z0)); q4((b,c,z0),(b,d,z0),(b,d,z0-kal),(b,c,z0-kal)); q4((a,d,z0-kal),(b,d,z0-kal),(b,d,z0),(a,d,z0)); q4((a,c,z0),(b,c,z0),(b,c,z0-kal),(a,c,z0-kal))
    return ekle(bm,mat,duz=True,eksen=0,ad="cephe")
def yan(w,y0,y1,der,mat,z0=0.):   # iki yan yüz
    for s in (-1,1):
        bm = bmesh.new(); p = [(s*w/2,y0,z0),(s*w/2,y0,z0-der),(s*w/2,y1,z0-der),(s*w/2,y1,z0)]; bm.faces.new([bm.verts.new(q) for q in (p if s < 0 else p[::-1])][::-1]); ekle(bm,mat,duz=True,eksen=0,ad="yan")
def pencere(x,y,w,h,cam=None,cer=None,kan=2,denizlik=True,z0=0.,ust=False):
    cer = cer or PVC; cam = cam or CAMK
    with ic((x,y,z0-0.12)):
        duzlem(w,h,(0,0,-0.02),cam)
        for s in (-1,1): k1((0.055,h,0.05),(s*(w/2-0.0275),0,0),cer); k1((w-0.11,0.055,0.05),(0,s*(h/2-0.0275),0),cer)
        for i in range(1,kan): k1((0.06,h-0.11,0.045),(-w/2+w*i/kan,0,0.002),cer)
        if ust: k1((w-0.11,0.05,0.045),(0,h/2-0.38,0.002),cer)
        if denizlik: k1((w+0.14,0.04,0.24),(0,-h/2-0.02,0.10),MERM,(3,0,0),pah=0.008)
def korkuluk(w,d,mat,h=0.95,ara=0.115,tip=0):
    """balkon korkuluğu: ön + iki yan; kök döşeme üstü, z 0..d"""
    yol = [((-w/2,0),(w/2,0),d),]; 
    for yy in (0.08,h): k1((w,0.035,0.035),(0,yy,d-0.03),mat); [k1((0.035,0.035,d-0.05),(s*(w/2-0.018),yy,(d-0.05)/2),mat) for s in (-1,1)]
    n = int(w/ara)
    for i in range(n+1):
        x = -w/2+0.018+(w-0.036)*i/n
        if tip == 1 and i%2 and 0 < i < n: simit(0.05,0.006,(x,0.5,d-0.03),mat,(90,0,0),10,4)
        k1((0.014,h-0.08,0.014),(x,h/2+0.04,d-0.03),mat,pah=0)
    for s in (-1,1):
        for i in range(1,int(d/ara)): k1((0.014,h-0.08,0.014),(s*(w/2-0.018),h/2+0.04,i*ara),mat,pah=0)
def balkon(x,y,w,d,kor,tip=0,dolu=None,doseme=None):
    with ic((x,y,0)):
        k1((w,0.14,d),(0,-0.07,d/2),doseme or z.siva("a39c8e"),pah=0.012); k1((w+0.04,0.035,d+0.04),(0,0.0175,d/2),MERM,pah=0.006)
        with ic((0,0.035,0)):
            if dolu: k1((w,0.72,0.08),(0,0.36,d-0.05),dolu,pah=0.01); [k1((0.08,0.72,d-0.08),(s*(w/2-0.04),0.36,(d-0.08)/2),dolu,pah=0.01) for s in (-1,1)]; k1((w-0.065,0.035,0.045),(0,0.95,d-0.05),kor,pah=0.006); [k1((0.045,0.035,d-0.03),(s*(w/2-0.05),0.95,(d-0.03)/2),kor,pah=0.006) for s in (-1,1)]; k1((w-0.09,0.018,0.018),(0,0.835,d-0.05),kor); [k1((0.018,0.018,d-0.06),(s*(w/2-0.05),0.835,(d-0.06)/2),kor) for s in (-1,1)]; [k1((0.03,0.23,0.03),(q,0.835,d-0.05),kor) for q in (-w/2+0.05,-w/6,w/6,w/2-0.05)]; [k1((0.03,0.23,0.03),(s*(w/2-0.05),0.835,0.30),kor) for s in (-1,1)]      # boru üç yanı döner, iki ucu duvara girer
            else: korkuluk(w,d,kor,tip=tip)
def klima(x,y,boru_y=None):
    with ic((x,y,0)):
        for s in (-0.28,0.28): k1((0.035,0.035,0.42),(s,-0.30,0.21),DEM); k1((0.035,0.34,0.02),(s,-0.15,0.012),DEM)
        k1((0.80,0.54,0.28),(0,0,0.23),PVC,pah=0.015); torna([(0.215,0),(0.23,0.004),(0.23,0.014),(0.215,0.014)],(-0.12,0,0.37),KARA,(90,0,0),24,kapali=True); silindir(0.21,0.004,(-0.12,0,0.372),KARA,(90,0,0),24,0)
        for r_ in (0.06,0.11,0.16,0.20): simit(r_,0.0035,(-0.12,0,0.381),PVC,(90,0,0),20,5)
        for a in range(4): k1((0.42,0.006,0.005),(-0.12,0,0.381),PVC,(0,0,a*45+20),pah=0)
        for i in range(7): k1((0.13,0.012,0.008),(0.29,-0.16+i*0.05,0.372),GRI,pah=0)
        boru([(0.34,-0.18,0.2),(0.46,-0.20,0.14),(0.47,-0.6,0.05),(0.46,boru_y if boru_y else -1.5,0.03)],0.016,PVC,7)
def canak(x,y,zz,yon=30):
    if zz < 0.6:      # duvar kolu: levha, yatay boru, payanda
        a_ = math.radians(yon); q = (x-0.1*math.sin(a_),y,zz-0.1*math.cos(a_)); boru([(q[0],y-0.30,0.0),(q[0],y-0.30,q[2]+0.01)],0.016,GRI,8,False); boru([(q[0],y-0.52,0.0),(q[0],y-0.32,q[2]*0.8)],0.010,GRI,6,False); k1((0.09,0.34,0.012),(q[0],y-0.40,0.006),GRI)
    with ic((x,y,zz),(0,yon,0)):
        boru([(0,-0.35,-0.1),(0,0,-0.1),(0,0.05,0.0)],0.018,GRI,8,False)
        with ic((0,0.1,0.06),(62,0,0)): torna([(0,0),(0.15,0.012),(0.28,0.045),(0.38,0.09),(0.385,0.095),(0.28,0.055),(0.15,0.022),(0,0.01)],(0,0,0),SAC,n=30); boru([(0.36,0.09,0),(0.18,0.30,0),(0,0.40,0)],0.008,GRI,6); silindir(0.028,0.07,(0,0.40,0),PVC,(0,0,0),12)
def inis(x,y0,y1,mat=None):
    mat = mat or SAC; boru([(x,y1,0.30),(x,y1-0.15,0.10),(x,y1-0.4,0.075),(x,y0+0.35,0.075),(x,y0+0.14,0.11),(x,y0+0.05,0.24)],0.052,mat,12,adim=4)
    for i in range(int((y1-y0)/2)+1): simit(0.058,0.006,(x,y0+0.7+i*2,0.075),DEM,n=16,m=5); k1((0.02,0.02,0.07),(x,y0+0.7+i*2,0.03),DEM)
def kablo(a,b,sark,rr=0.008,n=9): boru([tuple(Vector(a).lerp(Vector(b),i/n)-Vector((0,sark*4*(i/n)*(1-i/n),0))) for i in range(n+1)],rr,KAUCUK,5,False)
_font = {}; say_ = [0]; import isaret as isaret_
def yazi(t,p,boy,mat,der=0.02,r=(0,0,0),font="title.ttf",orta=True):
    f = _font.setdefault(font, bpy.data.fonts.load(YT+font if os.path.exists(YT+font) else YF+font)); c = bpy.data.curves.new("y",'FONT'); c.body = t; c.font = f; c.size = boy; c.extrude = der/2; c.bevel_depth = min(0.004,der*0.45) if boy > 0.2 else 0.; c.bevel_resolution = 0; c.resolution_u = 3 if boy > 0.2 else 2; c.space_character = 1.08 if boy > 0.2 else 1.; c.align_x = 'CENTER' if orta else 'LEFT'; c.align_y = 'CENTER'
    o = bpy.data.objects.new("y",c); bpy.context.scene.collection.objects.link(o); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o); bm = bmesh.new(); bm.from_mesh(me)
    for v in bm.verts: v.co = Vector(v.co)
    o = ekle(bm,mat,p,r,duz=True,eksen=0,ad="yazi"); say_[0] += 1
    if boy > 0.2: isaret_._ek(o,"harf",'FLOAT',float(say_[0]))      # paket2 harf yüzünün ışığını pürüzsüzleştirir
    return o
def kepenk(x,w,h,renk,y0=0.,z0=0.):
    with ic((x,y0,z0-0.10)):
        duzlem(w,h,(0,h/2,0),z.oluklu(renk)); k1((w,0.07,0.05),(0,0.035,0.02),DEM); [k1((0.06,h,0.07),(s*(w/2-0.03),h/2,0.02),DEM) for s in (-1,1)]; k1((w,0.24,0.20),(0,h-0.12,0.06),z.boyali(renk,0.45,1.0),pah=0.02); [k1((0.10,0.05,0.03),(s*w*0.3,0.10,0.05),KRM) for s in (-1,1)]
def tente(x,y,w,d,h,h2,egim=26,kapali=False):
    with ic((x,y,0)):
        silindir(0.075 if kapali else 0.05,w,(0,0,0.10),z.bez(h,h2),(0,0,90),14)
        if kapali: k1((w+0.05,0.06,0.03),(0,-0.09,0.12),ALU); return
        n, k = 24, 6; e = math.radians(egim); bm = bmesh.new(); vs = [[bm.verts.new((-w/2+w*i/n, -math.sin(e)*d*j/k-0.03*math.sin(math.pi*j/k)*(1+0.3*math.sin(i*1.7)), 0.12+math.cos(e)*d*j/k)) for i in range(n+1)] for j in range(k+1)]
        al = [bm.verts.new((-w/2+w*i/n, -math.sin(e)*d-(0.17 if i%2 else 0.20), 0.12+math.cos(e)*d+0.012*math.sin(i*2.1))) for i in range(n+1)]; vs.append(al)
        for j in range(k+1):
            for i in range(n): bm.faces.new((vs[j+1][i],vs[j+1][i+1],vs[j][i+1],vs[j][i]))
        o = ekle(bm,z.bez(h,h2),eksen=0); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.006
        for s in (-1,1): boru([(s*w*0.46,-0.55,0.02),(s*w*0.46,-math.sin(e)*d+0.0,0.12+math.cos(e)*d-0.02)],0.014,ALU,7,False)
        silindir(0.018,w,(0,-math.sin(e)*d,0.12+math.cos(e)*d),ALU,(0,0,90),8)
def kasalar(p,ne):
    with ic(p):
        for i,(x,zz,a) in enumerate(ne):
            with ic((x,0.0+0.0,zz),(0,a,0)):
                for yk in range(2 if i%2 == 0 else 1):
                    with ic((0,yk*0.24,0)):
                        for y in (0.03,0.11,0.19): [k1((0.52,0.055,0.012),(0,y,s*0.17),AHC) for s in (-1,1)]; [k1((0.012,0.055,0.33),(s*0.255,y,0),AHC) for s in (-1,1)]
                        [k1((0.03,0.22,0.03),(a_*0.24,0.11,b_*0.15),AHC) for a_ in (-1,1) for b_ in (-1,1)]; k1((0.5,0.01,0.33),(0,0.01,0),AHC)
def saksi(x,y,zz,s=1.,cins=0):
    rn = random.Random(int(x*100+y*10)); 
    with ic((x,y,zz)):
        torna([(0,0),(0.10*s,0),(0.14*s,0.20*s),(0.155*s,0.205*s),(0.155*s,0.235*s),(0.13*s,0.235*s),(0.125*s,0.19*s),(0,0.19*s)],(0,0,0),z.duz("8a4a2e",0.75),n=18); yapraklar(26 if cins == 0 else 40,(0,0.36*s,0),(0.17*s,0.17*s,0.17*s),0.075*s,z.yaprak("2f4a22"),rn); [boru([(0,0.18*s,0),(rn.uniform(-.08,.08)*s,0.45*s,rn.uniform(-.08,.08)*s)],0.006*s,z.yaprak("3c4a24"),4,False) for _ in range(4)]
def yapraklar(n,mer,yr,boy,mat,rn,kup=1):
    bm = bmesh.new()
    for _ in range(n):
        while True:
            v = Vector((rn.uniform(-1,1),rn.uniform(-1,1),rn.uniform(-1,1)))
            if 0.35 < v.length < 1.: break
        c = Vector((v.x*yr[0],v.y*yr[1],v.z*yr[2]))+Vector(mer); nrm = (v+Vector((rn.uniform(-.7,.7),rn.uniform(-.2,1.),rn.uniform(-.7,.7)))).normalized(); t = nrm.cross(Vector((rn.uniform(-1,1),rn.uniform(-1,1),rn.uniform(-1,1)))).normalized(); b = nrm.cross(t); s = boy*rn.uniform(0.7,1.3)
        q = [c-t*s, c-b*s*0.42+nrm*s*0.12, c+t*s, c+b*s*0.42+nrm*s*0.12]; bm.faces.new([bm.verts.new(k) for k in q])
    return ekle(bm,mat,duz=False,ad="yaprak")
def govde(w,h,der,mat,cati=True):
    yan(w,0,h,der,mat); k1((w+0.02,0.05,der),(0,h-0.4,-der/2),GRI,pah=0)
def sacak(w,y,mat,c=0.35,kal=0.16): k1((w+0.12,kal,c+0.1),(0,y,c/2-0.05),mat,pah=0.02); k1((w+0.04,kal*0.6,c*0.6),(0,y-kal*0.75,c*0.3-0.02),mat,pah=0.02)
def cati_ustu(w,h,der,rn):
    for i in range(2): x = rn.uniform(-w*.35,w*.35); k1((0.55,1.1,0.55),(x,h+0.45,-der*0.4-i),z.siva("8d8272")); [silindir(0.09,0.35,(x+a*0.13,h+1.15,-der*0.4-i),z.duz("8a4a2e",0.8),n=12) for a in (-1,1)]
    with ic((rn.uniform(-w*.3,w*.3),h,-1.4)): torna([(0,0.35),(0.62,0.35),(0.64,0.5),(0.64,1.5),(0.55,1.62),(0.2,1.70),(0,1.70)],(0,0,0),z.duz("2d4f78",0.45),n=22); [k1((0.06,0.4,0.06),(a*0.45,0.17,b*0.45),DEM) for a in (-1,1) for b in (-1,1)]
    for _ in range(3): canak(rn.uniform(-w*.42,w*.42),h+0.45,-0.35,rn.uniform(10,50))
    x = rn.uniform(-w*.3,w*.3); boru([(x,h,-0.8),(x,h+2.6,-0.8)],0.02,ALU,7,False); [k1((0.5+0.07*i,0.012,0.012),(x,h+1.9+0.12*i,-0.8),ALU,(0,25,0),pah=0) for i in range(6)]
# ---------------------------------------------------------------- binalar
def apartman_btb(ad="bina1",w=12.4,kat=4):
    """70'ler apartmanı: yeşil-krem mozaik, çıkma katlar, dolu/demir balkonlar; zeminde kepenkli dükkân + ışıklı vitrin"""
    grup(ad); rn = random.Random(71); H0 = 3.5; HK = 2.95; h = H0+kat*HK+0.7; gv = z.btb("8fa08c","7c9080","cfcab4"); bt = z.siva("a8a294"); C = 0.55
    d0 = [(-5.7,-2.35,0.,2.75),(-1.95,1.35,0.42,2.75),(1.75,2.95,0.,2.6),(3.3,5.8,0.,2.75)]
    cephe(w,0,H0-0.1,d0,z.tas("8e8778")); kepenk(-4.025,3.35,2.75,"51606b"); kepenk(4.55,2.5,2.75,"7a6a4a")
    # vitrin (bakkal): yanan cam, raflar siluet
    with ic((-0.3,0,-0.10)):
        duzlem(3.3,2.33,(0,1.585,-0.30),VITR); [k1((3.1,0.03,0.22),(0,0.85+i*0.42,-0.18),AHC) for i in range(4)]
        for i in range(4):
            x = -1.5
            while x < 1.5:
                q = rn.uniform(0.07,0.13); hh = rn.uniform(0.14,0.30); mt = z.duz(rn.choice(["a83226","c79a2c","2f6a48","2b4f8c","d8cfb8","8a3a5a"]),0.35); (silindir(q*0.45,hh,(x+q/2,0.865+i*0.42+hh/2,-0.13),mt,n=10,pah=0) if rn.random() < 0.5 else k1((q,hh,0.1),(x+q/2,0.865+i*0.42+hh/2,-0.13),mt,pah=0)); x += q+rn.uniform(0.01,0.05)
        [k1((0.06,2.33,0.06),(x,1.585,0.03),ALU) for x in (-1.62,-0.55,0.55,1.62)]; [k1((3.3,0.06,0.06),(0,y,0.03),ALU) for y in (0.45,2.72)]
    k1((3.6,0.5,0.14),(-0.3,3.03,0.07),z.boyali("7a1f1c",0.4,0.8),pah=0.012); yazi("BAKKAL",(-0.3,3.02,0.155),0.36,z.duz("f0e2b8",0.4),0.02); tente(-0.3,2.78,3.6,1.15,"8a2a24","d9cfb6",24); kasalar((-1.4,0,0.45),((0,0,4),(0.62,0.05,-6),(1.9,0,3)))
    # apartman kapısı
    with ic((2.35,0,-0.13)):
        duzlem(1.2,2.6,(0,1.3,-0.03),MERD); [k1((0.07,2.6,0.06),(s*0.565,1.3,0),KARA) for s in (-1,1)]; [k1((1.06,0.07,0.06),(0,y,0),KARA) for y in (0.04,2.1,2.56)]; [k1((0.022,2.0,0.022),(-0.45+i*0.15,1.1,0.01),KARA,pah=0) for i in range(7)]; [simit(0.07,0.008,(-0.375+i*0.15,1.1,0.012),KARA,(90,0,0),14,5) for i in range(6)]; boru([(0.46,0.95,0.04),(0.46,1.0,0.09),(0.46,1.25,0.09),(0.46,1.3,0.04)],0.012,z.metal("c69a48",0.25),8)
    k1((1.5,0.13,0.45),(2.35,0.065,0.15),MERM,pah=0.01); k1((0.16,0.30,0.03),(3.12,1.45,0.012),ALU); [silindir(0.011,0.012,(3.10+0.04*(i%2),1.36+0.045*(i//2),0.03),KRM,(90,0,0),8,0) for i in range(8)]
    k1((2.5,0.5,0.10),(4.55,3.03,0.05),z.boyali("2a4a6a",0.4,0.8),pah=0.012); yazi("TERZİ",(4.55,3.02,0.115),0.34,z.duz("e8e0c8",0.4)); k1((3.35,0.5,0.10),(-4.025,3.03,0.05),z.boyali("3a4a3c",0.4,1.),pah=0.012); yazi("HIRDAVAT",(-4.025,3.02,0.115),0.34,z.duz("d8c890",0.4))
    # çıkma katlar
    k1((w,0.16,C),(0,H0-0.02,C/2),bt,pah=0.01)
    with ic((0,0,C)):
        dl = []; bal = [(-4.35,2.9),(4.35,2.9)]; isikli = {(0,1):SICAK,(1,3):TV,(2,0):SICAK2,(3,2):SOGUK}
        for k in range(kat):
            y = H0+k*HK
            for x in (-1.35,1.35): dl.append((x-0.8,x+0.8,y+0.95,y+2.4))
            for x,_ in bal: dl.append((x-1.2,x+1.2,y+0.12,y+2.4))
        cephe(w,H0,h,dl,gv,kal=0.2); yan(w,H0,h,C,gv)
        for k in range(kat):
            y = H0+k*HK; k1((w+0.05,0.10,0.07),(0,y+0.0,0.03),bt,pah=0.01)
            for i,x in enumerate((-1.35,1.35)): pencere(x,y+1.675,1.6,1.45,isikli.get((k,i+1)),kan=3 if (k+i)%3 else 2)
            for i,(x,bw) in enumerate(bal):
                cm = isikli.get((k,i*3)); pencere(x-0.45,y+1.26,1.5,2.28,cm,cer=PVC if (k+i)%2 else AHC,kan=2,denizlik=False,ust=True); pencere(x+0.75,y+1.26,0.9,2.28,cm,cer=PVC if (k+i)%2 else AHC,kan=1,denizlik=False)
                balkon(x,y+0.09,bw,0.95,DEM,tip=(k+i)%2,dolu=gv if (k%2 == 0) else None)
                if (k*2+i)%3 == 0: [saksi(x-0.9+j*0.42,y+0.12,0.72,0.9) for j in range(3)]
        for x,y in ((0.0,H0+HK+0.75),(0.0,H0+2*HK+0.75)): klima(x,y,-2.2)
        canak(-3.2,H0+3*HK+1.2,0.92,25); canak(5.2,H0+HK+1.25,0.92,40); sacak(w,h-0.05,bt,0.42); inis(-6.05,H0,h-0.3)
        boru([(0.0,h-0.5,0.02),(0.03,H0+6,0.02),(-0.02,H0+3,0.02),(0.02,H0+0.1,0.02)],0.012,KAUCUK,5); boru([(0.09,h-0.5,0.02),(0.07,H0+5,0.02),(0.11,H0+0.1,0.02)],0.008,KAUCUK,5)
    govde(w,H0,9,z.siva("8d877a")); 
    with ic((0,0,0)): yan(w,H0,h,9,z.siva("8d877a"))
    k1((w,0.05,9),(0,h-0.5,-4.4),GRI,pah=0); cati_ustu(w,h-0.45,7,rn)
def ahsap_konak(ad="bina2",w=9.0):
    """üç katlı ahşap İstanbul evi: cumba, giyotin pencereler, ferforje; zeminde kapalı berber"""
    grup(ad); rn = random.Random(12); th = z.tahta("6e3b2a"); sv = z.ahsap("cfc3a6",0.6); H0 = 3.4; HK = 3.1; h = H0+2*HK+0.5; dl = [(-3.9,-1.2,0.,2.6),(-0.45,0.75,0.,2.7),(1.5,2.6,0.95,2.6),(3.0,4.1,0.95,2.6)]
    cephe(w,0,H0,dl,z.siva("9a8468")); k1((w+0.06,0.45,0.05),(0,0.225,0.02),z.tas("7c766a"),pah=0.01); kepenk(-2.55,2.7,2.6,"5c3a34"); k1((2.7,0.46,0.09),(-2.55,2.92,0.05),z.boyali("20485a",0.4,0.8),pah=0.012); yazi("BERBER",(-2.55,2.91,0.11),0.33,z.duz("efe6cf",0.4))
    with ic((-4.15,2.1,0.06)): k1((0.05,0.05,0.12),(0,0.42,-0.01),DEM); silindir(0.075,0.7,(0,0,0.10),z.bez("c8c0b0","a02a24",0.05),(0,0,0),18); [torna([(0,0),(0.09,0),(0.09,0.03),(0.05,0.06),(0,0.07)],(0,s*0.35,0.10),KRM,(0 if s > 0 else 180,0,0),18) for s in (-1,1)]
    with ic((0.15,0,-0.12)):
        [k1((0.56,2.1,0.05),(s*0.29,1.05,0),z.ahsap("4a2f1f",0.55)) for s in (-1,1)]; [k1((0.38,p,0.02),(s*0.29,q,0.03),z.ahsap("4a2f1f",0.55),pah=0.008) for s in (-1,1) for p,q in ((0.6,0.45),(0.85,1.5))]; duzlem(1.14,0.5,(0,2.42,0),MERD); [k1((0.03,0.5,0.03),(-0.4+i*0.2,2.42,0.02),DEM,pah=0) for i in range(5)]; torna([(0.03,0),(0.035,0.02),(0.02,0.035),(0,0.04)],(0.06,1.05,0.03),z.metal("c69a48",0.25),(90,0,0),16)
    [k1((0.12,2.85,0.08),(0.15+s*0.66,1.42,0.03),sv,pah=0.01) for s in (-1,1)]; k1((1.6,0.16,0.16),(0.15,2.86,0.06),sv,pah=0.02); [k1((1.9-0.25*i,0.15,0.62-0.28*i),(0.15,0.075+0.15*i,0.31-0.14*i),z.tas("7c766a"),pah=0.012) for i in range(2)]
    for x in (2.05,3.55):
        pencere(x,1.775,1.1,1.65,None,sv,1,ust=True); [k1((0.018,1.6,0.018),(x-0.45+i*0.15,1.775,0.02),DEM,pah=0) for i in range(7)]; [k1((1.05,0.025,0.02),(x,1.775+q,0.02),DEM,pah=0) for q in (-0.7,0.,0.7)]
    # üst katlar + cumba
    cx, cw, cc = 0.0, 4.2, 0.95
    ust = []; 
    for k in range(2):
        y = H0+k*HK
        for x in (-3.55,-2.65,2.65,3.55): ust.append((x-0.36,x+0.36,y+0.75,y+2.45))
    cephe(w,H0,h,ust,th,kal=0.14); k1((w+0.10,0.20,0.10),(0,H0,0.04),sv,pah=0.02)
    def giyotin(x,y,cm,z0=0.):
        pencere(x,y,0.72,1.7,cm,sv,1,denizlik=False,z0=z0+0.04); k1((0.66,0.05,0.05),(x,y,z0-0.05),sv); k1((0.025,1.6,0.03),(x,y,z0-0.055),sv)
        for s in (-1,1): k1((0.11,1.9,0.045),(x+s*0.42,y,z0+0.018),sv,pah=0.008)
        k1((1.02,0.12,0.09),(x,y+0.96,z0+0.03),sv,pah=0.015); k1((0.98,0.07,0.12),(x,y-0.93,z0+0.04),sv,pah=0.015)
    isk = {(0,2):SICAK2,(1,0):None,(1,1):SICAK}
    for k in range(2):
        for i,x in enumerate((-3.55,-2.65,2.65,3.55)): giyotin(x,H0+k*HK+1.6,SICAK if (k,i) == (0,0) else None)
        k1((w+0.08,0.18,0.08),(0,H0+(k+1)*HK,0.03),sv,pah=0.02)
    with ic((cx,0,0)):
        y0, y1 = H0+0.05, H0+2*HK-0.05; dc = [(x-0.36,x+0.36,H0+k*HK+0.75,H0+k*HK+2.45) for k in range(2) for x in (-1.45,-0.49,0.49,1.45)]
        with ic((0,0,cc)):
            cephe(cw,y0,y1,dc,th,kal=0.14); yan(cw,y0,y1,cc,th)
            for k in range(2):
                for x in (-1.45,-0.49,0.49,1.45): giyotin(x,H0+k*HK+1.6,(SICAK2 if k == 1 and x > 0 else None))
                k1((cw+0.10,0.16,0.10),(0,H0+(k+1)*HK-0.10,0.03),sv,pah=0.02)
            [k1((0.12,y1-y0,0.12),(s*cw/2,(y0+y1)/2,-0.02),sv,pah=0.012) for s in (-1,1)]; k1((cw+0.14,0.22,0.12),(0,y0+0.04,0.02),sv,pah=0.02)
        k1((cw,0.06,cc),(0,y0-0.02,cc/2),th,pah=0.); k1((cw+0.5,0.10,cc+0.35),(0,y1+0.10,cc/2+0.05),sv,pah=0.02)
        for s in (-1,-0.33,0.33,1):   # eliböğründe
            boru([(s*(cw/2-0.15),y0-0.95,0.03),(s*(cw/2-0.15),y0-0.75,0.28),(s*(cw/2-0.15),y0-0.35,0.62),(s*(cw/2-0.15),y0-0.08,0.88)],0.055,sv,8); k1((0.12,0.9,0.05),(s*(cw/2-0.15),y0-0.5,0.02),sv,pah=0.01)
    k1((w+0.9,0.10,1.0),(0,h-0.05,0.25),sv,pah=0.02); [k1((0.07,0.12,0.75),(-w/2+0.3+i*0.6,h-0.16,0.36),sv) for i in range(int(w/0.6)+1)]; silindir(0.075,w+0.9,(0,h+0.02,0.80),SAC,(0,0,90),12)
    bm = bmesh.new(); vs = [bm.verts.new(q) for q in ((-w/2-0.4,h,0.8),(w/2+0.4,h,0.8),(w/2+0.4,h+1.9,-3.5),(-w/2-0.4,h+1.9,-3.5))]; bm.faces.new(vs); ekle(bm,z.duz("6a3a2a",0.8,ol=30.,kab=0.01),duz=True,eksen=0)
    yan(w,0,h,9,th); inis(w/2-0.12,0,h-0.05); kablo((-4.3,H0-0.15,0.06),(4.3,H0-0.12,0.06),0.05); canak(3.9,H0+HK+0.55,0.35,35)
def apartman_siva(ad="bina3",w=11.2,kat=5):
    """boyalı sıva apartman: hardal; düz cephe, küçük demir balkonlar, klima ve çanaklar; zeminde yanan nöbetçi eczane"""
    grup(ad); rn = random.Random(33); H0 = 3.4; HK = 2.85; h = H0+kat*HK+0.75; gv = z.siva("b08a4e"); bt = z.siva("c9bfa6"); d0 = [(-5.2,-2.6,0.,2.6),(-2.2,-1.1,0.,2.5),(-0.7,5.2,0.35,2.75)]
    cephe(w,0,H0,d0,z.tas("9a8f7c")); kepenk(-3.9,2.6,2.6,"6a7078"); k1((2.6,0.5,0.10),(-3.9,2.95,0.05),z.boyali("8a6a1e",0.4,1.),pah=0.012); yazi("KIRAATHANE",(-3.9,2.94,0.115),0.27,z.duz("2a1c12",0.5))
    with ic((-1.65,0,-0.13)):
        duzlem(1.1,2.5,(0,1.25,-0.03),MERD); [k1((0.07,2.5,0.06),(s*0.515,1.25,0),z.boyali("3b2a20",0.4)) for s in (-1,1)]; [k1((0.96,0.07,0.06),(0,y,0),z.boyali("3b2a20",0.4)) for y in (0.04,1.0,2.05,2.46)]; k1((0.05,2.4,0.05),(0,1.25,0.005),z.boyali("3b2a20",0.4)); [boru([(-0.4+i*0.16,1.05,0.01),(-0.4+i*0.16+0.05*(-1)**i,1.5,0.01),(-0.4+i*0.16,2.0,0.01)],0.008,DEM,5) for i in range(6)]
    ECZ = z.isik_cam("e4f2ff",2.2,0.); BEY = z.duz("dcdcd6",0.35)
    with ic((2.25,0,-0.10)):
        duzlem(5.9,2.4,(0,1.55,-0.35),ECZ); [k1((5.7,0.03,0.24),(0,0.75+i*0.44,-0.20),PVC) for i in range(4)]
        for i in range(4):
            x = -2.8
            while x < 2.8:
                q = rn.uniform(0.06,0.14); hh = rn.uniform(0.08,0.26); k1((q,hh,0.09),(x+q/2,0.766+i*0.44+hh/2,-0.15),z.duz(rn.choice(["e8e6de","d8dfe6","4a8a6a","b8c8d8","c8584a","e0c060"]),0.4),pah=0); x += q+rn.uniform(0.01,0.09)
        [k1((0.06,2.4,0.06),(x,1.55,0.03),ALU) for x in (-2.92,-1.45,0,1.45,2.92)]; [k1((5.9,0.06,0.06),(0,y,0.03),ALU) for y in (0.38,2.72)]
    k1((5.9,0.55,0.12),(2.25,3.03,0.06),BEY,pah=0.012); yazi("ECZANE",(2.25,3.02,0.135),0.40,z.isik_cam("ff3a2a",3.2,0.,"ecz"),0.03)
    with ic((5.35,3.35,0.0)): k1((0.05,0.05,0.7),(0,0.3,0.35),DEM); [k1((0.12,0.62 if q else 0.22,0.22 if q else 0.62),(0,0.0,0.42),z.isik_cam("58ff8a",2.6,0.,"hac"),pah=0.01) for q in (0,1)]
    dl = []; xs = (-4.2,-1.5,1.5,4.2)
    for k in range(kat):
        for i,x in enumerate(xs): y = H0+k*HK; dl.append((x-0.65,x+0.65,y+0.95,y+2.35) if i in (0,3) else (x-0.7,x+0.7,y+0.12,y+2.35))
    cephe(w,H0,h,dl,gv); isikli = {(0,3):SICAK,(1,1):SICAK2,(2,2):TV,(3,0):SICAK,(4,3):SOGUK}
    for k in range(kat):
        y = H0+k*HK; k1((w+0.08,0.14,0.08),(0,y+0.02,0.03),bt,pah=0.015)
        for i,x in enumerate(xs):
            cm = isikli.get((k,i))
            if i in (0,3):
                pencere(x,y+1.65,1.3,1.4,cm,AHC if (k+i)%3 == 0 else PVC,2); [k1((0.10,1.62,0.05),(x+s*0.71,y+1.66,0.02),bt,pah=0.01) for s in (-1,1)]; k1((1.66,0.13,0.10),(x,y+2.47,0.04),bt,pah=0.02)
                if (k*3+i)%4 == 1: klima(x+(1.15 if i == 0 else -1.15),y+0.55,-1.6)
                if (k+i)%4 == 0: [saksi(x-0.35+j*0.36,y+0.97,0.10,0.7) for j in range(2)]
            else:
                pencere(x,y+1.235,1.4,2.23,cm,PVC if k%2 else AHC,2,denizlik=False,ust=True)
                if (k+i)%2 == 0: balkon(x,y+0.12,2.1,0.85,DEM,tip=1)
                else: balkon(x,y+0.12,1.7,0.30,DEM)
    [canak(x,H0+k*HK+0.7,0.25,a) for x,k,a in ((-2.9,2,30),(2.9,4,45),(0.1,3,20))]; sacak(w,h-0.05,bt,0.5,0.2); inis(5.45,0,h-0.3); inis(-5.45,0,h-0.3); govde(w,h,9,z.siva("8d877a")); cati_ustu(w,h-0.35,7,rn)
    boru([(0.0,h-0.5,0.02),(0.04,9,0.02),(-0.02,6,0.02),(0.0,H0-0.1,0.02)],0.013,KAUCUK,5); kablo((-5.5,H0-0.12,0.07),(5.3,H0-0.12,0.07),0.05)
BINA = {"bina1":apartman_btb,"bina2":ahsap_konak,"bina3":apartman_siva}
