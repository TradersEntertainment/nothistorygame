# manzara.py <en> <spp> [çağ,çağ] : pencerenin dışındaki sekiz çağ adası (kendi modellerimiz; hazır model yok). Cycles, dik izdüşüm, şeffaf zemin.
#   Ada 10 m = pencere gölgelendiricisinde bir hücre. Çıktı: out/cag_<n>_isik.png (gün batımı ışığı, RGBA), out/cag_<n>_yan.png (yalnız yanan pencere/ateş). manzara_atlas.py birleştirir.
import sys, math, random; sys.path[0:0] = ["/root/is/blender/garaj"]
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *; from mathutils import noise
EN = int(sys.argv[1]); SPP = int(sys.argv[2]); CAG = [int(c) for c in sys.argv[3].split(",")] if len(sys.argv) > 3 else list(range(9)); r_ = random.Random(77)
_m = {}
def hx(h): return tuple(((int(h[i:i+2],16)/255+0.055)/1.055)**2.4 if int(h[i:i+2],16) > 10 else int(h[i:i+2],16)/255/12.92 for i in (0,2,4))
def b(h, p=0.8, met=0., gur=0.16, sira=0., olc=1.4, isik=0.):
    """boya: leke + (sira>0) yatay taş/tuğla sırası + altta koyulaşma. isik>0: yanan yüz (ikinci geçişte)"""
    k = (h,p,met,gur,sira,olc,isik)
    if k in _m: return _m[k]
    m = bpy.data.materials.new("c%d"%len(_m)); m.use_nodes = True; t = m.node_tree; B = t.nodes["Principled BSDF"]; B.inputs["Roughness"].default_value = p; B.inputs["Metallic"].default_value = met; c = hx(h)
    if isik > 0: B.inputs["Base Color"].default_value = (0.05,0.03,0.03,1); B.inputs["Emission Color"].default_value = (1,1,1,1); B.inputs["Emission Strength"].default_value = isik; m["yan"] = isik
    else:
        g = t.nodes.new("ShaderNodeNewGeometry"); n = t.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = olc; n.inputs["Detail"].default_value = 5; t.links.new(g.outputs["Position"],n.inputs["Vector"])
        a = t.nodes.new("ShaderNodeMapRange"); a.inputs[1].default_value = 0.30; a.inputs[2].default_value = 0.70; a.inputs[3].default_value = 1-gur*1.6; a.inputs[4].default_value = 1+gur; t.links.new(n.outputs[0],a.inputs[0]); son = a.outputs[0]
        if sira > 0:
            s = t.nodes.new("ShaderNodeSeparateXYZ"); t.links.new(g.outputs["Position"],s.inputs[0]); q = t.nodes.new("ShaderNodeMath"); q.operation = 'FRACT'; u = t.nodes.new("ShaderNodeMath"); u.operation = 'DIVIDE'; u.inputs[1].default_value = sira; t.links.new(s.outputs[2],u.inputs[0]); t.links.new(u.outputs[0],q.inputs[0])
            w = t.nodes.new("ShaderNodeMapRange"); w.inputs[1].default_value = 0.0; w.inputs[2].default_value = 0.16; w.inputs[3].default_value = 0.62; w.inputs[4].default_value = 1.0; t.links.new(q.outputs[0],w.inputs[0]); x = t.nodes.new("ShaderNodeMath"); x.operation = 'MULTIPLY'; t.links.new(son,x.inputs[0]); t.links.new(w.outputs[0],x.inputs[1]); son = x.outputs[0]
        v = t.nodes.new("ShaderNodeVectorMath"); v.operation = 'SCALE'; v.inputs[0].default_value = c; t.links.new(son,v.inputs[3]); t.links.new(v.outputs[0],B.inputs["Base Color"])
    _m[k] = m; return m
YAN = lambda g=1.0: b("ffffff",isik=round(g,2))
def pencereler(p, u, v, nu, nv, su, sv, gu, gv, oran=0.6, koyu="2b2436"):
    """bir yüze pencere ızgarası: p köşe, u/v birim yön; yanan ve sönük pencereler ayrı iki örgü"""
    p, u, v = Vector(p), Vector(u), Vector(v); n = u.cross(v)*0.012
    for yan in (0.55,1.0,0):
        bm = bmesh.new(); q0 = random.Random(int(p.x*997+p.y*131+p.z*17+nu*3))
        for i in range(nu):
            for j in range(nv):
                h = q0.random(); tur = 0 if h > oran else (1.0 if h < oran*0.55 else 0.55)
                if tur != yan: continue
                a = p+u*(i*su)+v*(j*sv)+n; bm.faces.new([bm.verts.new(a+u*x+v*y) for x,y in ((0,0),(gu,0),(gu,gv),(0,gv))])
        if len(bm.faces): ekle(bm, YAN(yan) if yan else b(koyu,0.25), duz=True)
        else: bm.free()
def kemerli(w, h, k, p, mat, r=(0,0,0), n=8):      # kemerli küçük yüz (pencere, kapı)
    return levha([(-w/2,0),(w/2,0)]+[(math.cos(math.pi*i/n)*w/2, h-w/2+math.sin(math.pi*i/n)*w/2) for i in range(n+1)], k, p, mat, r, pah=0)
def ada(ust, kaya="6b5868", kaya2="4d4058", tohum=1, rx=4.72, rz=2.5, h=2.75, cim=True):
    """yüzen ada: köşeli, katmanlı kaya; üstte toprak/taş dudak"""
    N, K = 88, 24; bm = bmesh.new(); hal = []
    for j in range(K+1):
        t = j/K; y = -h*t; kes = (1-t**1.25)**0.72 if t < 1 else 0.0
        s = []
        for i in range(N):
            a = TAU*i/N; g = noise.noise(Vector((math.cos(a)*2.1+tohum*7,math.sin(a)*2.1,y*0.55))); kb = abs(noise.noise(Vector((math.cos(a)*5+tohum,math.sin(a)*5,y*0.9)))); kat = 0.05*(1 if int((y+9)*3.1)%2 else -1)
            rr = max(0.02, kes*(1+0.30*g*t**0.4-0.30*kb*min(1,t*4)+kat*min(1,t*6))); s.append(bm.verts.new((math.cos(a)*rx*rr, y-0.35*max(0,g)*t, math.sin(a)*rz*rr)))
        hal.append(s)
    for q,w in zip(hal,hal[1:]):
        for i in range(N): bm.faces.new((q[i],q[(i+1)%N],w[(i+1)%N],w[i]))
    bm.faces.new(hal[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); o = ekle(bm,b(kaya,0.95,0,0.32,0.31,0.9),duz=True)
    for x,z_,q in ((-2.9,0.5,1.3),(-1.4,0.9,0.9),(1.9,0.7,1.5),(3.1,0.3,0.8),(0.4,1.1,0.7)):
        torna([(0.42*q/1.4,0),(0.34*q/1.4,-0.4*q),(0.16*q/1.4,-0.9*q),(0,-1.35*q)],(x,-0.45-abs(x)*0.10,z_),b(kaya2,0.95,0,0.3),(0,x*50,x*2),n=7)
    pr = [(0,0.05),(rx*0.97,0.05),(rx*1.0,0.02),(rx*1.012,-0.10),(rx*0.985,-0.24),(rx*0.93,-0.28)]; e = torna(pr,(0,0,0),b(ust,0.95,0,0.22,0,2.2),n=72)
    for v in e.data.vertices: a = math.atan2(v.co.z,v.co.x); k = 1+0.045*noise.noise(Vector((math.cos(a)*4+tohum,math.sin(a)*4,3.0))); v.co.x *= k; v.co.z *= k*rz/rx; v.co.y += 0.0 if v.co.y > 0 else -0.10*max(0,noise.noise(Vector((math.cos(a)*9,math.sin(a)*9,tohum))))
def servi(x,z_,h): torna([(0,0),(0.06,0),(0.06,0.18),(0.17*h,0.24),(0.21*h,0.42*h),(0.13*h,0.82*h),(0,1.0*h)],(x,0,z_),b("35553f",0.95,0,0.35,0,5),n=12)
def agac(x,z_,h): boru([(x,0,z_),(x+0.03,h*0.5,z_)],0.05,b("5a4030"),6,False); [kure(h*q,(x+a*h,h*(0.75+c),z_+d_*h),b("4f7046",0.95,0,0.35,0,4),n=12) for q,a,c,d_ in ((0.34,0,0.05,0),(0.25,0.24,-0.08,0.1),(0.24,-0.24,-0.04,0.12))]
def palmiye(x,z_,h,e=0.2):
    boru([(x,0,z_),(x+e*0.4,h*0.5,z_),(x+e,h,z_)],0.055,b("8a6240",0.9,0,0.3,0.12),7)
    for i in range(9):
        a = TAU*i/9; L = 0.62; bm = bmesh.new(); s = []
        for j in range(6):
            t = j/5; q = Vector((x+e+math.cos(a)*L*t, h+0.16*math.sin(t*2.4)-0.42*t*t, z_+math.sin(a)*L*t)); w = 0.10*math.sin(math.pi*min(1,0.12+t*0.88)); y = Vector((-math.sin(a),0.25,math.cos(a)))*w; s.append((bm.verts.new(q-y),bm.verts.new(q+y)))
        for c,d_ in zip(s,s[1:]): bm.faces.new((c[0],c[1],d_[1],d_[0]))
        ekle(bm,b("4d7a48",0.8,0,0.3))
def insan(x,z_,h=0.26,renk="7a3a34"): torna([(0,0),(0.05,0),(0.055,0.10),(0.03,h*0.75),(0,h*0.78)],(x,0.05,z_),b(renk),n=8); kure(0.032,(x,0.05+h*0.88,z_),b("d9a882"),n=8)
# ------------------------------------------------------------------ çağlar
def misir():
    ada("e0b878","8a6a58","6a4f50",1); KUM, KIR = b("e6bd7c",0.9,0,0.14,0,3), b("f4e6c8",0.7,0,0.06)
    for x,z_,w,h,n,kap in ((1.35,-0.5,5.2,3.35,26,1),(-1.95,-0.1,3.7,2.35,20,0),(3.75,0.55,1.5,0.95,10,0)):
        for i in range(n): k = 1-i/n; kutu((w*k,h/n*1.02,w*k*0.62),(x+0.0,0.05+h*(i+0.5)/n,z_),KIR if kap and i > n*0.78 else KUM,pah=0.018,seg=1)
        if kap: torna([(0.16,0),(0,0.17)],(x,0.05+h*0.985,z_),b("ffcf60",0.25,1.0),(0,45,0),n=4)
        kutu((0.42,0.46,0.5),(x,0.26,z_+w*0.31),KUM,pah=0.02); kutu((0.20,0.30,0.02),(x,0.20,z_+w*0.31+0.255),YAN(1.0),pah=0)
    for x,z_,h in ((-4.10,0.55,2.2),(-3.62,0.85,1.7)): kutu((0.20,h,0.20),(x,0.05+h/2+0.12,z_),b("d9a06a",0.7,0,0.12,0,3),pah=0.01,cekik=(0.62,0.62)); torna([(0.09,0),(0,0.17)],(x,0.17+h,z_),b("ffcf60",0.25,1.0),(0,45,0),n=4); kutu((0.40,0.13,0.40),(x,0.11,z_),KUM,pah=0.02)
    G = b("dfae70",0.9,0,0.2,0.12); kutu((1.05,0.30,0.40),(-0.55,0.25,1.45),G,pah=0.10,seg=3); [kutu((0.46,0.13,0.13),(0.10,0.12,1.45+s*0.14),G,pah=0.04) for s in (-1,1)]; kutu((0.30,0.42,0.30),(-0.02,0.58,1.45),G,pah=0.07,seg=3); torna([(0.30,-0.22),(0.24,0.05),(0.10,0.26),(0,0.28)],(-0.05,0.62,1.45),b("c98f5a",0.9,0,0.1,0.07),n=10)
    [palmiye(*q) for q in ((-3.0,1.25,1.05,0.18),(-2.65,1.45,0.80,-0.14),(2.75,1.40,0.95,0.2),(3.15,1.2,0.70,-0.1),(-4.4,0.1,0.8,-0.16))]
    for x,z_ in ((0.75,1.7),(1.15,1.8)): torna([(0.24,0),(0.05,0.30),(0,0.34)],(x,0.05,z_),b("c25a3c"),n=6)
    [insan(x,1.75,0.22,c) for x,c in ((-1.4,"efe2c4"),(-1.6,"efe2c4"),(1.7,"7a3a34"))]
def roma():
    ada("7d8f57","77605e","55465a",2); TAS, MER = b("e3c9a0",0.85,0,0.15,0.19,2), b("f3e6d2",0.6,0,0.06)
    def goz(x, w, y0, h, kal, z_, r):      # tek kemer gözü: ayak + kemer kesilmiş levha
        k = [(-w/2,0),(-r,0),(-r,h-r-0.22)]+[(-math.cos(math.pi*i/10)*r,h-r-0.22+math.sin(math.pi*i/10)*r) for i in range(1,10)]+[(r,h-r-0.22),(r,0),(w/2,0),(w/2,h),(-w/2,h)]; levha(k,kal,(x,y0,z_),TAS,pah=0.0)
        [kutu((w/2-r+0.06,0.07,kal+0.07),(x+s*(w/2+r)/2,y0+h-r-0.24,z_),MER,pah=0.01) for s in (-1,1)]
    for i in range(7): goz(-4.05+i*1.35,1.35,0.0,1.75,0.62,-0.9,0.47); kutu((0.34,0.10,0.80),(-4.05+i*1.35-0.675,0.10,-0.9),TAS,pah=0.02)
    kutu((9.6,0.12,0.78),(0,1.80,-0.9),MER,pah=0.02)
    for i in range(15): goz(-4.34+i*0.62,0.62,1.86,0.86,0.50,-0.9,0.20)
    kutu((9.5,0.12,0.66),(0,2.77,-0.9),MER,pah=0.02); kutu((9.3,0.05,0.30),(0,2.84,-0.9),b("58b8c8",0.1),pah=0)
    for i in range(4): kutu((3.7-i*0.16,0.11,2.1-i*0.16),(0.3,0.10+i*0.11,1.0),MER,pah=0.012)
    for i in range(6): x = 0.3-1.40+i*0.56; torna([(0.17,0),(0.17,0.06),(0.13,0.10),(0.125,0.8),(0.105,1.42),(0.17,1.52),(0.17,1.58),(0,1.58)],(x,0.48,1.72),MER,n=14); torna([(0.12,0),(0.10,1.55),(0,1.55)],(x,0.48,0.45),MER,n=8)
    kutu((2.75,1.5,0.9),(0.3,1.22,0.75),b("d9a486",0.8,0,0.1),pah=0.01); kutu((0.52,1.1,0.03),(0.3,1.05,1.215),YAN(1.0),pah=0); [kutu((0.24,0.5,0.03),(0.3+s*0.84,1.4,1.215),YAN(0.55),pah=0) for s in (-1,1)]
    kutu((3.35,0.16,1.85),(0.3,2.14,1.05),MER,pah=0.02); kutu((3.42,0.14,1.92),(0.3,2.30,1.05),b("c65b44"),pah=0.02); levha([(-1.76,0),(1.76,0),(0,0.72)],1.95,(0.3,2.37,1.05),MER,pah=0.02); levha([(-1.40,0.07),(1.40,0.07),(0,0.60)],0.02,(0.3,2.37,2.035),b("b9543f"),pah=0); kure(0.13,(0.3,2.60,2.05),b("ffcf60",0.3,1.),n=12)
    [levha([(-0.05,0),(1.86,0.0),(1.86,0.07),(-0.05,0.07)],2.02,(0.3 if s > 0 else 0.3,3.10,1.05),b("b5523a",0.85,0,0.2,0),(0,0,-22.2) if s > 0 else (0,180,-22.2),pah=0.01) for s in (-1,1)]
    [servi(x,z_,h) for x,z_,h in ((-2.4,1.1,1.6),(-2.85,1.3,1.25),(-3.3,0.9,1.7),(2.9,1.2,1.5),(3.35,1.0,1.8),(-4.2,0.5,1.1),(4.2,0.5,1.2))]
    for x in (-1.75,2.35): kutu((0.30,0.5,0.30),(x,0.30,2.0),MER,pah=0.02); torna([(0.05,0),(0.10,0.1),(0.07,0.30),(0.11,0.42),(0.04,0.50),(0.07,0.58),(0,0.66)],(x,0.55,2.0),b("ffcf60",0.35,1.),n=10)
    [insan(x,2.15,0.24,c) for x,c in ((-0.6,"f3e6d2"),(-0.42,"a83a34"),(1.6,"f3e6d2"))]
def konst():
    ada("8b8a63","74606e","524560",3); DUV, KUR, MER = b("d98d74",0.85,0,0.16,0.20,1.6), b("8da0ad",0.45,0.35,0.10,0,2), b("f2e2cc",0.6,0,0.06); ALT = b("ffcf60",0.25,1.)
    def kubbe(r, p, dil=16, bas=0.94, kas=0.0, nn=0):
        x,y,z_ = p; torna([(r*1.04,0),(r*1.04,0.05*r)]+[(math.cos(q)*r,0.05*r+math.sin(q)*r*bas) for q in [math.pi/2*i/12 for i in range(13)]],p,KUR,n=44)
        for i in range(dil): a = TAU*i/dil; boru([(x+math.cos(a)*math.cos(q)*r*1.006,y+0.05*r+math.sin(q)*r*bas*1.006,z_+math.sin(a)*math.cos(q)*r*1.006) for q in [math.pi/2*j/9 for j in range(9)]],0.014*r+0.006,KUR,5,False)
        torna([(0.02,0),(0.05,0.04),(0.02,0.09),(0.045,0.14),(0.012,0.20),(0.012,0.32),(0,0.34)],(x,y+r*(0.05+bas)-0.01,z_),ALT,n=10)
    kutu((5.7,1.95,3.2),(0,1.0,-0.2),DUV,pah=0.03); kutu((5.9,0.12,3.4),(0,1.98,-0.2),MER,pah=0.03); kutu((3.7,0.7,2.6),(0,2.30,-0.2),DUV,pah=0.03); kutu((3.85,0.09,2.75),(0,2.66,-0.2),MER,pah=0.02)
    for s in (-1,1): kubbe(0.95,(s*2.05,2.02,0.05),12); kubbe(0.50,(s*2.45,1.98,1.05),8); kutu((0.42,2.75,0.62),(s*1.72,1.38,1.35),DUV,pah=0.03,cekik=(0.86,0.7)); kutu((0.50,0.10,0.55),(s*1.72,2.78,1.28),KUR,pah=0.02); kutu((0.50,1.5,0.9),(s*3.0,0.78,0.9),DUV,pah=0.03,cekik=(0.9,0.6))
    torna([(1.78,0),(1.78,0.06),(1.70,0.08),(1.70,0.50),(1.80,0.54),(1.80,0.60)],(0,2.68,-0.2),DUV,n=48)
    for i in range(26): a = TAU*(i+0.5)/26; kemerli(0.21,0.34,0.03,(math.cos(a)*1.715,2.80,-0.2+math.sin(a)*1.715),YAN(0.95),(0,90-math.degrees(a),0),6); kutu((0.09,0.46,0.16),(math.cos(a+TAU/52)*1.74,2.98,-0.2+math.sin(a+TAU/52)*1.74),MER,(0,90-math.degrees(a+TAU/52),0),pah=0.01)
    kubbe(1.68,(0,3.24,-0.2),26,0.86)
    for i in range(7): kemerli(0.30,0.62,0.03,(-1.32+i*0.44,1.15,1.415),YAN((0.95,0.55)[i%3 == 1])); kemerli(0.38,0.70,0.06,(-1.32+i*0.44,1.12,1.392),MER)
    kutu((3.6,0.62,0.75),(0,0.36,1.75),DUV,pah=0.02); kutu((3.7,0.08,0.85),(0,0.70,1.75),MER,pah=0.02)
    for i in range(9): kubbe(0.17,(-1.6+i*0.4,0.73,1.75),0); kemerli(0.24,0.46,0.03,(-1.6+i*0.4,0.10,2.135),YAN(0.8) if i%2 == 0 else b("3a2c3c"))
    for x,z_,h in ((-3.62,0.7,4.7),(3.62,0.7,4.7),(-3.35,-1.3,5.1),(3.35,-1.3,5.1)):
        kutu((0.52,0.9,0.52),(x,0.5,z_),MER,pah=0.03); torna([(0.20,0.9),(0.165,1.1),(0.155,h*0.62),(0.17,h*0.62+0.05),(0.27,h*0.62+0.16),(0.27,h*0.62+0.30),(0.13,h*0.62+0.31),(0.125,h*0.82),(0.14,h*0.82+0.04),(0.22,h*0.82+0.13),(0.22,h*0.82+0.25),(0.11,h*0.82+0.26),(0.105,h*0.94),(0.15,h*0.95),(0,h*1.13)],(x,0,z_),MER,n=16); torna([(0.155,0),(0.0,h*0.19)],(x,h*0.945,z_),KUR,n=16); torna([(0.012,0),(0.03,0.06),(0.01,0.12),(0,0.24)],(x,h*1.12,z_),ALT,n=8); kutu((0.06,0.10,0.02),(x,h*0.62+0.40,z_+0.13),YAN(0.9),pah=0)
    [servi(x,z_,h) for x,z_,h in ((-4.15,1.0,1.25),(-2.6,1.8,0.95),(2.65,1.75,1.05),(4.2,0.9,1.4),(3.0,1.7,0.75),(-4.4,0.2,1.0))]; [agac(x,z_,0.75) for x,z_ in ((-2.2,2.0),(2.2,2.0),(4.35,0.1))]; [insan(x,2.25,0.22,c) for x,c in ((-0.9,"a83a34"),(0.1,"efe2c4"),(0.3,"35553f"),(1.3,"d9a24a"))]
def surlar():
    ada("8a7a56","705a5c","4d3f4e",4); TAS, TUG, KIR = b("cdae8c",0.9,0,0.18,0.17,1.7), b("b05a42",0.9,0,0.12,0.07), b("a8322e",0.8); BOS = b("2a2030")
    def sur(x0,x1,h,z_,k,mz=0.30):
        kutu((x1-x0,h,k),((x0+x1)/2,h/2,z_),TAS,pah=0.02); [kutu((x1-x0+0.01,0.11,k+0.03),((x0+x1)/2,h*q,z_),TUG,pah=0.008) for q in (0.36,0.70)]; kutu((x1-x0,0.08,k+0.14),((x0+x1)/2,h,z_),TAS,pah=0.02); n = int((x1-x0)/mz); [kutu((mz*0.56,0.24,0.16),(x0+(i+0.5)*(x1-x0)/n,h+0.15,z_+k/2),TAS,pah=0.02) for i in range(n)]
    sur(-4.6,0.55,2.0,-0.5,0.6); sur(2.0,4.6,2.0,-0.5,0.6); sur(-4.7,4.7,0.85,0.95,0.32,0.26)
    for x,h,w in ((-3.05,3.5,1.18),(0.05,3.15,1.12),(3.10,3.7,1.22)):
        kutu((w,h,1.1),(x,h/2,-0.15),TAS,pah=0.03); [kutu((w+0.03,0.13,1.13),(x,h*q,-0.15),TUG,pah=0.01) for q in (0.18,0.36,0.54,0.72)]; kutu((w+0.18,0.13,1.28),(x,h,-0.15),TAS,pah=0.03); [kutu((0.21,0.28,0.16),(x+(i-1.5)*w/3.4,h+0.19,-0.15+0.53),TAS,pah=0.02) for i in range(4)]; [kutu((0.16,0.28,0.21),(x+w/2-0.02,h+0.19,-0.15+(i-1)*0.38),TAS,pah=0.02) for i in range(3)]
        for q in (0.27,0.45,0.63): [kemerli(0.15,0.34,0.03,(x+s*0.27,h*q-0.10,0.405),YAN(0.9) if (q+s*0.1+x)%0.5 > 0.18 else BOS) for s in (-1,1)]; kemerli(0.13,0.30,0.03,(x+w/2+0.01,h*q-0.08,-0.15),BOS,(0,90,0))
    boru([(3.1,3.7,-0.15),(3.1,5.55,-0.15)],0.03,b("5a4030"),6,False); bm = bmesh.new(); s = [[bm.verts.new((3.12+i*0.10,5.48-j*0.32+0.07*math.sin(i*0.8)-0.01*i,-0.15+0.10*math.sin(i*0.9))) for j in range(3)] for i in range(13)]; [bm.faces.new((s[i][j],s[i+1][j],s[i+1][j+1],s[i][j+1])) for i in range(12) for j in range(2)]; ekle(bm,b("d8342c",0.8)); boru([(-3.05,3.5,-0.15),(-3.05,4.6,-0.15)],0.025,b("5a4030"),6,False); levha([(0,0),(0.8,-0.18),(0,-0.36)],0.02,(-3.03,4.55,-0.15),b("e8b040"),pah=0)
    # gedik: yıkık sur, moloz, yangın
    for i in range(46): q = r_.uniform(0.10,0.30); kutu((q*1.3,q,q),(1.28+r_.gauss(0,0.42),0.08+abs(r_.gauss(0,0.30)),-0.3+r_.gauss(0,0.45)),TAS if i%4 else TUG,(r_.uniform(0,90),r_.uniform(0,90),r_.uniform(0,90)),pah=0.02)
    [kutu((0.42,h,0.6),(x,h/2,-0.5),TAS,(0,0,s),pah=0.05) for x,h,s in ((0.72,1.55,-4),(0.98,0.95,-9),(1.86,1.35,6))]
    for i in range(26):
        h = r_.uniform(0.35,1.35); x = 1.30+r_.gauss(0,0.33); w = 0.10+0.06*h; levha([(-w*0.5,0),(w*0.5,0),(w,0.22*h),(w*0.72,0.48*h),(w*0.9,0.60*h),(w*0.35,0.74*h),(w*0.15,h),(-w*0.25,0.70*h),(-w*0.55,0.80*h),(-w*0.8,0.42*h),(-w,0.24*h)],0.02,(x,0.15,r_.uniform(-0.3,0.35)),YAN(r_.choice((0.55,1.0))),(0,r_.uniform(-25,25),r_.uniform(-9,9)),pah=0)
    kemerli(0.62,0.95,0.05,(-1.45,0.0,-0.18),BOS); kemerli(0.80,1.10,0.04,(-1.45,0.0,-0.20),TUG)
    for x,z_,q,c in ((-3.6,1.8,0.62,"a8322e"),(-2.5,2.0,0.50,"e6d3a8"),(3.55,1.75,0.58,"a8322e"),(-4.35,1.2,0.42,"5f7f8a")): torna([(q*0.62,0),(q*0.60,q*0.62),(q*0.74,q*0.60),(q*0.34,q*1.05),(0,q*1.42)],(x,0.05,z_),b(c,0.9,0,0.12),n=12); kutu((q*0.24,q*0.44,0.02),(x,0.05+q*0.22,z_+q*0.60),YAN(0.8),pah=0); kure(0.05,(x,0.05+q*1.45,z_),b("ffcf60",0.3,1.),n=8)
    with ic((1.9,0.05,1.85),(0,20,0)): boru([(0.55,0.26,0),(-0.55,0.46,0)],0.16,b("7a5a34",0.45,0.8),14,False); [torna([(0.05,-0.05),(0.24,-0.05),(0.24,0.05),(0.05,0.05)],(0.18,0.22,s*0.24),b("6a4630"),(90,0,0),n=16) for s in (-1,1)]
    [insan(x,z_,0.26,c) for x,z_,c in ((1.2,2.1,"a8322e"),(1.0,1.95,"35553f"),(2.7,2.0,"efe2c4"),(-1.2,2.15,"a8322e"),(-0.95,2.2,"5f7f8a"),(-0.7,2.1,"efe2c4"))]
def kalyon():
    ada("3c8f98","6a5b70","4a4060",5); DEN = b("49a3a8",0.18,0,0.25,0,1.2); KOP = b("eafaf4",0.7)
    o = torna([(0,0.10),(4.4,0.10),(4.72,0.02),(4.76,-0.12)],(0,0,0),DEN,n=80)
    for v in o.data.vertices: a = math.atan2(v.co.z,v.co.x); v.co.z *= 0.55; v.co.y += 0.06*noise.noise(Vector((v.co.x*1.7,v.co.z*3.,1.)))
    for i in range(150): a = TAU*i/150+r_.uniform(-0.03,0.03); k = 0.05+0.06*r_.random(); kure(k,(math.cos(a)*(4.72+r_.uniform(-0.10,0.03)),0.05-0.03*r_.random(),math.sin(a)*(2.58+r_.uniform(-0.08,0.02))),KOP,s=(1.6,0.6,1.2),n=8)
    for x0,x1,L in ((-3.9,-2.9,1.5),(-1.9,-0.3,2.2),(0.5,1.2,1.3),(2.2,3.5,1.9)):      # kenardan dökülen su perdeleri
        bm = bmesh.new(); n = 26; s = [[bm.verts.new((x0+(x1-x0)*i/n+0.03*math.sin(i*2.1+j)*j/8, 0.03-0.02*j-(L*(0.72+0.28*math.sin(i*1.7)*math.sin(i*0.6+1)))*(j/8)**1.5, 2.6*math.sqrt(max(0,1-((x0+(x1-x0)*i/n)/4.75)**2))+0.02+0.20*(j/8)**0.5+0.035*math.sin(i*1.3))) for j in range(9)] for i in range(n+1)]
        [bm.faces.new((s[i][j],s[i+1][j],s[i+1][j+1],s[i][j+1])) for i in range(n) for j in range(8)]; ekle(bm,b("9fdcd8",0.25,0,0.35,0,3))
    AH, AHK, ALT, YEL = b("8a5630",0.6,0,0.2,0.16,1.5), b("5c3622",0.7,0,0.2,0.13), b("ffcf60",0.3,1.), b("f4e3bf",0.9,0,0.07,0,1.1)
    NX, NA = 40, 12; bm = bmesh.new(); hal = []
    def kes(t):      # t 0 pruva (-x) .. 1 kıç
        x = -3.35+6.5*t; g = 0.98*min(1,(math.sin(math.pi*min(1,t*0.62+0.03)))**0.62)*(1 if t < 0.8 else 1-0.22*(t-0.8)/0.2); ust = 1.42+0.62*(t-0.45)**2*2.2+(0.0 if t < 0.72 else 0.58*min(1,(t-0.72)/0.03))+(0.30*min(1,max(0,(0.12-t)/0.03))); return x,g,ust
    for i in range(NX+1):
        t = i/NX; x,g,ust = kes(t); s = []
        for j in range(-NA,NA+1):
            q = j/NA; a = abs(q); y = 0.02+(ust-0.02)*a**1.5; w = g*(1-(1-a)**2.6)*(1-0.14*max(0,a-0.7)/0.3); s.append(bm.verts.new((x-(0.55*(1-t)**3)*(a-0.4) ,y,w*(1 if q > 0 else -1) if j else 0)))
        hal.append(s)
    for p,q in zip(hal,hal[1:]):
        for j in range(2*NA): bm.faces.new((p[j],p[j+1],q[j+1],q[j]))
    bm.faces.new(hal[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); ekle(bm,AH)
    for yo,rr,mt in ((0.98,0.035,ALT),(0.80,0.03,AHK),(0.55,0.05,AHK),(1.0,0.0,AHK)):
        if rr: boru([(kes(t)[0]-(0.55*(1-t)**3)*0.5, 0.02+(1.40+0.62*(t-0.45)**2*2.2)*yo, kes(t)[1]*(1-(1-yo**0.667)**2.6)+0.015) for t in [i/22 for i in range(23)]],rr,mt,6,False)
    boru([(kes(t)[0]-(0.55*(1-t)**3)*0.6, kes(t)[2]+0.02, kes(t)[1]*0.88) for t in [i/60 for i in range(61)]],0.045,ALT,6,False)
    for i in range(9): t = 0.16+i*0.075; x,g,u = kes(t); kutu((0.19,0.17,0.05),(x,0.92,g*0.975),YAN(0.85) if i%3 else b("2a1c20"),pah=0); kutu((0.24,0.05,0.10),(x,1.05,g*0.99),AHK,pah=0.01); boru([(x,0.90,g*0.9),(x,0.90,g*0.98+0.20)],0.042,b("3a3438",0.4,0.8),8,False)
    for i in range(4): x = 1.62+i*0.42; [kemerli(0.22,0.30,0.05,(x,1.42+k*0.42,kes((x+3.35)/6.5)[1]*(0.965-0.05*k)),YAN(1.0)) for k in (0,)]; kutu((0.30,0.05,0.12),(x,1.76,kes((x+3.35)/6.5)[1]*0.95),ALT,pah=0.01)
    torna([(0.07,0),(0.14,0.06),(0.14,0.26),(0.05,0.34),(0,0.40)],(3.2,2.65,0.3),YAN(1.0),n=8); boru([(-3.3,1.75,0),(-4.55,2.55,0)],0.055,AHK,7,False)
    for x,h in ((-1.95,5.6),(-0.05,6.35),(1.85,5.4)):
        boru([(x,1.0,0),(x,h,0)],0.062,AHK,8,False); torna([(0.05,0),(0.22,0.05),(0.22,0.16),(0.05,0.18)],(x,h*0.66,0),AH,n=12)
        for k,(yy,w,hh) in enumerate(((h*0.985-0.15,0.72,0.92),(h*0.985-1.22,1.05,1.18),(h*0.985-2.55,1.28,1.28))):
            boru([(x+0.05,yy,-w),(x+0.05,yy,w)],0.04,AHK,6,False); bm = bmesh.new(); s = [[bm.verts.new((x-0.02-0.46*math.sin(math.pi*min(1,(i+0.6)/8.6))*(1-0.4*(2*j/10-1)**2),yy-0.02-hh*i/8,(-w+2*w*j/10)*(0.92+0.10*i/8))) for j in range(11)] for i in range(9)]; [bm.faces.new((s[i][j],s[i][j+1],s[i+1][j+1],s[i+1][j])) for i in range(8) for j in range(10)]
            with ic((x,0,0),(0,-62,0)):
                for v in bm.verts: v.co.x -= x
                ekle(bm,YEL)
        for s_ in (-1,1): [boru([(x,h*0.80,0),(x+s_*e,1.55,0.72)],0.013,AHK,4,False) for e in (0.55,0.80,1.05)]
        bm = bmesh.new(); s = [[bm.verts.new((x+0.05+i*0.09,h+0.02-j*0.13+0.05*math.sin(i*0.9),0.06*math.sin(i))) for j in range(3)] for i in range(9)]; [bm.faces.new((s[i][j],s[i+1][j],s[i+1][j+1],s[i][j+1])) for i in range(8) for j in range(2)]; ekle(bm,b("d8342c",0.8))
def yetmis():
    ada("8f8a80","6c5f6a","4a4256",6); r = random.Random(5); BET = b("d8d0bc",0.8,0,0.08)
    kutu((8.6,0.06,1.3),(0,0.05,1.75),b("55525c",0.9,0,0.1),pah=0.02); [kutu((0.4,0.02,0.06),(-3.7+i*0.92,0.09,1.75),b("f2e2b0"),pah=0) for i in range(9)]
    for x,w,kat,c,z_ in ((-2.55,2.35,8,"d9a05e",-0.2),(0.05,2.5,6,"7fa39a",0.1),(2.85,2.4,7,"d77f68",-0.1)):
        h = kat*0.56+0.5; kutu((w,h,1.7),(x,h/2,z_),b(c,0.85,0,0.14,0,1.4),pah=0.03); kutu((w+0.16,0.12,1.86),(x,h+0.02,z_),BET,pah=0.02); zf = z_+0.85
        kutu((w-0.2,0.36,0.03),(x,0.28,zf+0.005),YAN(0.9),pah=0); [kutu((0.05,0.40,0.06),(x-w/2+0.1+i*(w-0.2)/5,0.28,zf+0.01),b("4a3830"),pah=0) for i in range(6)]; bm = bmesh.new(); s = [[bm.verts.new((x-w/2+0.05+i*(w-0.1)/12,0.60-j*0.13,zf+0.02+j*0.32)) for j in range(2)] for i in range(13)]; [bm.faces.new((s[i][0],s[i+1][0],s[i+1][1],s[i][1])) for i in range(12)]; ekle(bm,b(("c0392f","2f6f7a","d8a23a")[int(x)%3],0.8))
        for k in range(1,kat):
            y = 0.5+k*0.56-0.06; n = 4; g = (w-0.3)/n
            for i in range(n):
                xx = x-w/2+0.15+(i+0.5)*g; bl = (i+k)%2 == 0; e = r.random(); mt = YAN(1.0) if e < 0.42 else (YAN(0.55) if e < 0.62 else b("33303f",0.2)); kutu((g*0.50,0.34 if not bl else 0.42,0.02),(xx,y,zf+0.006),mt,pah=0); [kutu((0.03,0.44,0.05),(xx+s*g*0.27,y,zf+0.01),BET,pah=0) for s in (-1,1)]; kutu((g*0.60,0.035,0.07),(xx,y+0.22,zf+0.01),BET,pah=0)
                if bl:
                    kutu((g*0.92,0.05,0.42),(xx,y-0.24,zf+0.20),BET,pah=0.01); kutu((g*0.92,0.22,0.03),(xx,y-0.12,zf+0.40),b(c,0.8,0,0.1),pah=0.005); q = r.random()
                    if q < 0.4: [kutu((0.10,0.16,0.012),(xx-0.18+j*0.12,y+0.02,zf+0.44),b(r.choice(["f4efe0","d8342c","5f8fa8","e8b040"])),pah=0) for j in range(4)]
                    elif q < 0.65: [kure(0.06,(xx-0.12+j*0.12,y+0.03,zf+0.36),b("4f7a46"),n=8) for j in range(3)]
        yt = h+0.08; kutu((0.62,0.46,0.6),(x-w*0.22,yt+0.46,z_),b("8fa0a6",0.5,0.4),pah=0.05); [boru([(x-w*0.22+a*0.24,yt,z_+c_*0.22),(x-w*0.22+a*0.24,yt+0.26,z_+c_*0.22)],0.025,b("4a3830"),5,False) for a in (-1,1) for c_ in (-1,1)]
        kutu((0.30,0.62,0.30),(x+w*0.30,yt+0.30,z_-0.2),b("b05a42",0.9,0,0.1,0.09),pah=0.01)
        for a,L in ((x+w*0.06,1.0),(x-w*0.40,0.7)): boru([(a,yt,z_+0.3),(a,yt+L,z_+0.3)],0.018,b("5a5560"),5,False); [boru([(a-0.26+0.03*j,yt+L-0.09*j,z_+0.3),(a+0.26-0.03*j,yt+L-0.09*j,z_+0.3)],0.012,b("5a5560"),4,False) for j in range(4)]
    boru([(-1.35,4.0,0.4),(-0.6,3.72,0.6),(0.0,3.62,0.7)],0.012,b("4a3830"),4)
    for x,c in ((-1.2,"e8b040"),(1.9,"5f8fa8"),(3.6,"d8342c")):
        kutu((0.82,0.20,0.40),(x,0.26,1.95),b(c,0.3),pah=0.05,seg=3); kutu((0.46,0.18,0.36),(x-0.02,0.44,1.95),b("2f2c3a",0.15),pah=0.05,cekik=(0.8,0.85)); [torna([(0,-0.04),(0.09,-0.04),(0.09,0.04),(0,0.04)],(x+s*0.24,0.15,2.15),b("26222a"),(90,0,0),n=12) for s in (-1,1)]; kutu((0.03,0.07,0.10),(x-0.41,0.27,2.0),YAN(1.0),pah=0)
    for x in (-3.9,-0.1,4.0): boru([(x,0,1.25),(x,1.25,1.25),(x+0.08,1.38,1.35),(x+0.24,1.40,1.5)],0.025,b("4a4650"),6); kure(0.07,(x+0.26,1.36,1.52),YAN(1.0),n=10)
    [agac(x,1.2,0.8) for x in (-1.2,1.45,4.3)]
def modern():
    ada("8a8f96","62606e","45425a",7); r = random.Random(9); CAM = [b(c,0.12,0.55,0.06,0,1) for c in ("5f7f9c","6f8fa0","4f6a88","8a7f98","7f98a0")]; CZ = b("cfd4da",0.4,0.3)
    for i,(x,z_,w,h,tip) in enumerate(((-3.95,-0.4,1.0,3.3,0),(-2.75,-0.9,1.1,5.3,1),(-1.55,-0.2,1.05,3.9,2),(0.35,-1.0,1.25,5.7,0),(1.60,-0.3,1.1,4.4,3),(2.75,-0.9,1.15,6.1,1),(3.85,-0.2,1.0,3.7,2),(-0.55,0.75,1.1,2.5,0),(2.3,0.85,1.2,2.2,3),(-2.5,0.9,1.2,1.9,0),(3.6,0.95,0.9,1.6,0))):
        d_ = w*0.85; m = CAM[i%5]
        if tip == 1: kutu((w,h*0.72,d_),(x,h*0.36,z_),m,pah=0.02); kutu((w*0.72,h*0.28,d_*0.72),(x,h*0.86,z_),m,pah=0.02); boru([(x,h,z_),(x,h+0.75,z_)],0.022,CZ,5,False)
        elif tip == 3: kutu((w,h,d_),(x,h/2,z_),m,pah=0.16,seg=5)
        elif tip == 2: kutu((w,h,d_),(x,h/2,z_),m,pah=0.02); levha([(-w/2,0),(w/2,0),(w/2,0.62)],d_,(x,h,z_),m,pah=0.01)
        else: kutu((w,h,d_),(x,h/2,z_),m,pah=0.02); kutu((w*0.5,0.18,d_*0.5),(x,h+0.09,z_),CZ,pah=0.02); [kutu((0.16,0.12,0.16),(x+w*0.3,h+0.06,z_+q*0.2),CZ,pah=0.01) for q in (-1,1)]
        hh = h*0.70 if tip == 1 else h; n = 5 if w < 1.05 else 6; s = (w-0.14)/n; k = int((hh-0.25)/0.20); [kutu((w+0.03,0.028,d_+0.03),(x,0.10+0.20*j*2,z_),CZ,pah=0) for j in range(1,k//2+1)]
        pencereler((x-w/2+0.09,0.16,z_+d_/2+0.004),(1,0,0),(0,1,0),n,k,s,0.20,s*0.66,0.12,0.50); pencereler((x+w/2+0.004,0.16,z_+d_/2-0.06),(0,0,-1),(0,1,0),4,k,(d_-0.12)/4,0.20,(d_-0.12)/4*0.66,0.12,0.35)
        if tip == 1: pencereler((x-w*0.36+0.06,h*0.74,z_+d_*0.36+0.004),(1,0,0),(0,1,0),4,int(h*0.26/0.2),w*0.17,0.20,w*0.11,0.12,0.6)
    x = -1.05; torna([(0.17,0),(0.09,2.0),(0.07,4.9),(0.10,5.0),(0.34,5.16),(0.36,5.30),(0.30,5.42),(0.09,5.50),(0.045,5.7),(0.012,7.1),(0,7.1)],(x,0,-0.9),CZ,n=20); torna([(0.352,0),(0.365,0.06),(0.352,0.12)],(x,5.17,-0.9),YAN(1.0),n=20)
    VN = b("e8a83a",0.6); boru([(3.05,2.0,-0.1),(3.05,6.35,-0.4)],0.035,VN,4,False); boru([(2.1,6.1,-0.4),(4.7,6.1,-0.4)],0.03,VN,4,False); boru([(3.05,6.4,-0.4),(4.5,6.12,-0.4)],0.012,VN,4,False); boru([(4.4,6.1,-0.4),(4.4,5.0,-0.4)],0.010,b("3a3438"),4,False)
    kutu((9.0,0.10,0.55),(0,0.36,1.65),CZ,pah=0.02); [kutu((0.14,0.36,0.3),(-4+i*1.33,0.18,1.65),CZ,pah=0.02) for i in range(7)]; kutu((1.7,0.20,0.28),(0.6,0.52,1.65),b("d8342c",0.25),pah=0.08,seg=3); pencereler((-0.2,0.50,1.80),(1,0,0),(0,1,0),8,1,0.20,0.2,0.14,0.09,1.0); [agac(q,1.9,0.55) for q in (-3.6,-2.9,1.9,3.2,3.9)]
def roket():
    ada("9a9488","6a5f6e","4a4258",8); AK, KIR, CEL, SI = b("f4eee2",0.35,0,0.05), b("d8342c",0.4), b("8f9aa4",0.4,0.7), b("2a2630",0.5)
    kutu((4.6,0.34,2.6),(0,0.20,0),b("b8b0a0",0.9,0,0.14),pah=0.06); kutu((3.0,0.22,1.9),(0,0.46,0),b("8f887c",0.9,0,0.14),pah=0.04); [kutu((0.36,0.02,2.4),(-2.0+i*0.55,0.375,0),b("e8b040") if i%2 else SI,(0,0,0),pah=0) for i in (0,1,6,7)]
    x = 0.55; torna([(0.30,0.75),(0.42,0.62),(0.42,0.80),(0.60,0.95),(0.60,3.35),(0.62,3.37),(0.62,3.45),(0.58,3.47),(0.44,4.05),(0.44,5.00),(0.46,5.02),(0.46,5.08),(0.40,5.40),(0.24,5.80),(0.08,6.12),(0.03,6.18),(0.02,6.75),(0,6.78)],(x,0,0),AK,n=40)
    for y,h,c in ((1.45,0.30,KIR),(2.75,0.16,SI),(4.35,0.30,KIR)): rr = 0.604 if y < 3.4 else 0.444; torna([(rr,y),(rr+0.006,y),(rr+0.006,y+h),(rr,y+h)],(x,0,0),c,n=40)
    for i in range(4): a = TAU*i/4+0.5; kutu((0.30,0.32,0.02),(x+math.cos(a)*0.595,2.2,math.sin(a)*0.595),SI if i%2 else KIR,(0,90-math.degrees(a),0),pah=0)
    for a in (0.35,0.35+TAU/3,0.35+2*TAU/3):
        with ic((x,0.55,0),(0,-math.degrees(a),0)): levha([(0.55,0.45),(1.15,-0.10),(1.15,0.30),(0.58,1.35)],0.07,(0,0,0),KIR,pah=0.02)
    for a in (1.4,1.4+TAU/3): torna([(0.10,0.62),(0.17,0.70),(0.17,2.35),(0.08,2.75),(0,2.85)],(x+math.cos(a)*0.76,0,math.sin(a)*0.76),AK,n=16)
    torna([(0.075,0),(0.085,0.012),(0.075,0.024)],(x,4.72,0.435),SI,(90,0,0),n=16); torna([(0,0.012),(0.066,0.012)],(x,4.72,0.440),YAN(1.0),(90,0,0),n=16)
    # kafes kule
    tx = -1.35; w = 0.42
    for a in (-1,1):
        for c in (-1,1): boru([(tx+a*w,0.5,c*w),(tx+a*w,6.1,c*w)],0.045,KIR,4,False)
    for j in range(10):
        y = 0.55+j*0.56
        for c in (-1,1): boru([(tx-w,y,c*w),(tx+w,y,c*w)],0.026,KIR,4,False); boru([(tx-w,y,c*w),(tx+w,y+0.56,c*w)] if j%2 else [(tx+w,y,c*w),(tx-w,y+0.56,c*w)],0.022,KIR,4,False); boru([(tx+c*w,y,-w),(tx+c*w,y+0.56,w)],0.022,KIR,4,False)
        kutu((0.86,0.03,0.86),(tx,y,0),CEL,pah=0) if j%2 == 0 else None; kure(0.05,(tx+w,y+0.1,w),YAN(1.0),n=8) if j%3 == 0 else None
    for y in (2.6,4.1,5.0): kutu((1.55 if y < 3 else 1.75,0.10,0.24),(tx+0.95,y,0.05),CEL,pah=0.01); kutu((1.4,0.16,0.02),(tx+0.95,y+0.13,0.17),KIR,pah=0)
    boru([(tx,6.1,0),(tx,7.0,0)],0.03,CEL,5,False); kure(0.07,(tx,7.02,0),YAN(1.0),n=8)
    # alev ve duman
    torna([(0.30,0),(0.36,-0.12),(0.20,-0.40),(0,-0.62)],(x,0.80,0),YAN(1.0),n=16); q = random.Random(3); DU = b("f2dccb",1.0,0,0.05)
    for i in range(150):
        a = q.uniform(0,TAU); d_ = q.uniform(0.35,2.4); k = 0.13+0.22*q.random()*(1-abs(d_-1.3)/2.2); o = kure(k,(x+math.cos(a)*d_*1.25,0.46+k*0.55+0.25*q.random()*(1-d_/2.4),math.sin(a)*d_*0.62+0.2),DU,n=20)
        for v in o.data.vertices: v.co *= 1+0.30*noise.noise(v.co*7+Vector((i,0,0)))
    for xx in (-3.5,-2.75,3.45): kure(0.42,(xx,0.75,0.3),AK,n=20); [boru([(xx+a*0.26,0.05,0.3+c*0.26),(xx+a*0.26,0.7,0.3+c*0.26)],0.03,CEL,5,False) for a in (-1,1) for c in (-1,1)]
    kutu((1.3,0.55,0.8),(3.5,0.32,1.35),b("cfc6b2",0.8),pah=0.04); pencereler((2.95,0.30,1.755),(1,0,0),(0,1,0),6,1,0.19,0.2,0.14,0.18,0.9); torna([(0,0),(0.34,0.16),(0.40,0.30),(0.36,0.30),(0.02,0.08)],(3.7,0.62,1.35),AK,(38,-30,0),n=22); [insan(x_,1.75,0.24,"f4eee2") for x_ in (2.4,2.6,-3.2)]
def buro():
    ada("7f7a68","66586c","463e58",9,3.6,2.1,2.4); TUG, MER, CAT, PIR_ = b("a8583f",0.85,0,0.12,0.09), b("ead9bd",0.7,0,0.08), b("3f6a68",0.6,0.2,0.12), b("d9a44a",0.3,0.9)
    for x,w,h,z_ in ((0,2.3,3.4,0.0),(-1.95,1.7,2.5,-0.1),(1.95,1.7,2.5,-0.1)):
        kutu((w,h,1.8),(x,h/2,z_),TUG,pah=0.02); kutu((w+0.16,0.14,1.96),(x,h,z_),MER,pah=0.03); kutu((w+0.10,0.10,1.90),(x,0.62,z_),MER,pah=0.02); kutu((w+0.08,0.8,1.8),(x,h+0.45,z_),CAT,pah=0.03,cekik=(0.72,0.5)); kutu((w*0.76,0.07,0.98),(x,h+0.87,z_),MER,pah=0.01)
        n = 5 if x == 0 else 4; k = int((h-0.7)/0.62)
        for i in range(n):
            xx = x-w/2+(i+0.5)*w/n
            for j in range(k): kemerli(w/n*0.52,0.42,0.03,(xx,0.76+j*0.62,z_+0.905),YAN((1.0,0.55)[(i*3+j)%4 == 0]) if (i*7+j*5)%6 else b("2b2436",0.3)); kemerli(w/n*0.70,0.50,0.03,(xx,0.72+j*0.62,z_+0.892),MER)
            kutu((w/n*0.42,0.34,0.24),(xx,h+0.42,z_+0.78),MER,pah=0.02); kutu((w/n*0.24,0.20,0.02),(xx,h+0.42,z_+0.91),YAN(0.9),pah=0)
    kutu((1.25,1.9,1.25),(0,4.9,0.0),TUG,pah=0.03); kutu((1.42,0.14,1.42),(0,5.85,0),MER,pah=0.03); kutu((1.42,0.12,1.42),(0,4.20,0),MER,pah=0.03); torna([(0.92,0),(0.60,0.42),(0.10,1.35),(0,1.40)],(0,5.90,0),CAT,(0,45,0),n=4); torna([(0.03,0),(0.08,0.08),(0.03,0.16),(0.012,0.6),(0,0.62)],(0,7.25,0),PIR_,n=10)
    torna([(0,0),(0.50,0),(0.50,0.03),(0,0.03)],(0,5.05,0.625),YAN(0.55),(90,0,0),n=40); torna([(0.48,0),(0.57,0),(0.57,0.07),(0.48,0.07)],(0,5.05,0.625),PIR_,(90,0,0),n=40); [kutu((0.035,0.10,0.02),(math.sin(TAU*i/12)*0.40,5.05+math.cos(TAU*i/12)*0.40,0.665),b("2b2028"),(0,0,-i*30),pah=0) for i in range(12)]
    kemerli(0.62,0.60,0.05,(0,0.05,0.93),YAN(1.0)); kutu((1.1,0.10,0.5),(0,0.72,1.1),MER,pah=0.02); [torna([(0.06,0),(0.05,0.62),(0,0.62)],(s*0.44,0.06,1.25),MER,n=10) for s in (-1,1)]; [boru([(s*2.6,0.3,0.8),(s*2.75,1.6,0.85),(s*2.4,2.9,0.5),(s*1.2,3.9,0.5),(s*0.62,4.4,0.4)],0.07,PIR_,8) for s in (-1,1)]
    [servi(x,z_,h) for x,z_,h in ((-3.1,0.9,1.1),(3.1,0.9,1.2),(-0.9,1.6,0.7),(0.9,1.6,0.7))]
# ------------------------------------------------------------------ sahne
sc = bpy.context.scene; ADLAR = [misir,roma,konst,surlar,kalyon,yetmis,modern,roket,buro]
W = bpy.data.worlds.new("w"); sc.world = W; W.use_nodes = True; bg = W.node_tree.nodes["Background"]
cam = bpy.data.cameras.new("k"); co = bpy.data.objects.new("k",cam); sc.collection.objects.link(co); sc.camera = co; cam.type = 'ORTHO'; cam.ortho_scale = 11.0; cam.sensor_fit = 'VERTICAL'
eg = math.radians(6.0); hed = C4@Vector((0,2.5,0,1)); co.location = (0,-40*math.cos(eg),2.5+40*math.sin(eg)); co.rotation_euler = (math.radians(90)-eg,0,0)
IS = []
def gun(yon, guc, renk, yay):
    l = bpy.data.lights.new("g","SUN"); l.energy = guc; l.color = hx(renk); l.angle = math.radians(yay); o = bpy.data.objects.new("g",l); sc.collection.objects.link(o); o.rotation_euler = (C4@Vector((*yon,0))).xyz.to_track_quat('-Z','Y').to_euler(); IS.append(o)
gun((-0.80,-0.42,-0.42),4.6,"ffa06a",3)        # sağdan, bakanın yanından alçak güneş: sağ yüzler ılık
gun((-0.55,-0.20,0.80),3.0,"ff8a78",6)         # arkadan ufuk ışığı: ince kenar
gun((0.75,-0.55,-0.35),0.85,"8f78e8",40)       # soldan gökyüzü moru
gun((0.05,0.92,-0.35),0.55,"48c8e8",50)        # alttan zaman nehri
sc.render.engine = 'CYCLES'; sc.cycles.use_denoising = True; sc.render.film_transparent = True; sc.render.resolution_x = EN; sc.render.resolution_y = int(EN*1.1); sc.render.resolution_percentage = 100; sc.view_settings.view_transform = 'Standard'; sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'; sc.render.image_settings.color_depth = '16'; sc.cycles.max_bounces = 4; sc.cycles.filter_width = 1.2
for c in CAG:
    grup(f"c{c}"); GRUP[f"c{c}"] = []; ADLAR[c](); O = list(GRUP[f"c{c}"])
    for gec in ("isik","yan"):
        y = gec == "yan"
        for o in IS: o.hide_render = y
        bg.inputs[0].default_value = (*hx("a06a9a"),1); bg.inputs[1].default_value = 0.0 if y else 0.55
        for m in _m.values():
            if "yan" in m: m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = m["yan"] if y else 0.0
        sc.cycles.samples = SPP//2 if y else SPP; sc.render.filepath = f"/root/is/blender/buro/out/cag_{c}_{gec}.png"; bpy.ops.render.render(write_still=True)
    say = sum(len(o.data.polygons) for o in O); [bpy.data.objects.remove(o,do_unlink=True) for o in O]; print("CAG",c,ADLAR[c].__name__,len(O),say,flush=True)
