"""kilic_yap.py <kilic|spathion> <cikti.glb>: Osmanlı kılıcı ve Bizans düz kılıcı. Tripo modellerinin namlusu yandan önü kadar
kalındı (4,5–6 cm), kılıcın siperi H biçimindeydi. Ölçü, eksen ve kabza yeri eski modelle aynı: elin tutuşu değişmez.
Kurulum: +Y uç, Z ağız düzlemi (kılıçta uç +Z'ye kıvrılır, ağız -Z), X kalınlık."""
import bpy,bmesh,sys,math,os
import numpy as np
from mathutils import Vector
from PIL import Image,ImageFilter
TUR,CIK=sys.argv[-2],sys.argv[-1]
rng=np.random.default_rng(1453)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
# ---------------------------------------------------------------- doku (1024): namlu 0..320, çelik 320..672 (üst), kabza 672..1024 (üst), topuz 320..672 (alt), deri altı 672..1024 (alt)
def gur(h,w,kx,ky,s=1.0):
    a=rng.standard_normal((max(2,h//ky),max(2,w//kx))).astype('f4')
    a=np.asarray(Image.fromarray(a,mode='F').resize((w,h),Image.BICUBIC),'f4');return (a-a.mean())/(a.std()+1e-6)*s
R=1024;D=np.zeros((R,R,3),'f4')+90
def celik(h,w,b,boyuna=True):
    n=(gur(h,w,1,60,5)+gur(h,w,3,160,4)) if boyuna else (gur(h,w,24,2,4)+gur(h,w,60,4,3))
    n+=gur(h,w,40,40,4)+gur(h,w,2,2,1.6)
    c=np.array([0.985,1.0,1.03]);return (b+n)[...,None]*c
def namlu(kilic):
    h,w=1024,320;v=np.linspace(0,1,w)[None,:];s=np.linspace(0,1,h)[:,None]
    a=celik(h,w,136);a+=(gur(h,w,200,170,9)+7*np.sin(s*9.0+1.0))[...,None]      # göğün boyuna yansıması
    def ek(m):a[:]=a+np.asarray(m)[...,None]
    if kilic:
        y=1-sm(.62,.70,s)                                    # oluk yelmandan önce biter
        ek(y*(-62*sm(.12,.16,v)*(1-sm(.17,.25,v))+44*sm(.27,.33,v)*(1-sm(.33,.38,v))-14*sm(.15,.2,v)*(1-sm(.28,.31,v))))
        ek(sm(.80,.83,v)*46-26*sm(.60,.80,v)*(1-sm(.80,.82,v)));ek(20*sm(.965,.985,v));ek(20*(1-sm(.03,.12,v)))
        ek(sm(.70,.735,s)*(16*(1-sm(.0,.14,v))+30*np.exp(-((v-.42)/.02)**2)+16*(1-sm(.36,.42,v))-10*sm(.44,.5,v)))
        su=np.sin(s*170+gur(h,w,16,26,1.6)+v*9)*2.6;ek(su)
    else:
        y=1-sm(.60,.68,s);o=np.abs(v-.5)*2
        ek(y*(-58*(1-sm(.24,.34,o))*(.75+.5*v)+42*sm(.32,.37,o)*(1-sm(.37,.50,o))));ek((1-y)*(18*np.exp(-(o/.05)**2)))
        ek(sm(.80,.84,o)*42-18*sm(.55,.80,o)*(1-sm(.80,.82,o))+16*sm(.95,.98,o));ek((1-y)*np.where(v<.5,12,-12))
    for _ in range(26):                                      # çentik ve çizik
        x,yy,l=rng.integers(4,w-4),rng.integers(20,h-60),rng.integers(8,46);k=rng.uniform(-22,20)
        for t in range(l):
            xx=int(x+t*rng.uniform(.25,.35));
            if xx<w:a[yy+t,xx]+=k
    kir=sm(.0,.05,s);ek(-46*(1-kir));ek(-10*(1-sm(.0,.25,s))+gur(h,w,30,40,3)*(1-sm(0,.5,s)))
    return a
kil=TUR=='kilic'
D[:,0:320]=namlu(kil)
h,w=512,352
a=celik(h,w,112,False);v=np.linspace(0,1,h)[:,None];a+=(44*sm(.76,.92,v)-34*np.exp(-(v/.16)**2)+gur(h,w,14,14,5))[...,None];D[0:512,320:672]=a      # siper: v 0 orta, 1 uç
u=np.linspace(0,1,w)[None,:];v=np.linspace(0,1,h)[:,None]
# deri sargı: eğik şerit; şeridin kenarı koyu, sırtı açık
f=(v*(15 if kil else 13)+u*1.0+gur(h,w,30,30,.03));t=f%1.0
g=np.where(t<.13,-1+t/.13*1.3,.3*np.cos((t-.13)/.87*math.pi*.9))
b=np.array([74,47,35.]) if kil else np.array([66,40,34.])
a=b*(1+.42*g+gur(h,w,3,3,.05)+gur(h,w,18,10,.06)+.16*np.sin(v*math.pi))[...,None];a+=(gur(h,w,50,40,3))[...,None];D[0:512,672:1024]=a
mb=np.array([146,112,62.]) if not kil else np.array([122,124,130.])
a=mb*(1+gur(h,w,10,10,.05)+gur(h,w,60,40,.07)-.42*np.exp(-((v)/.12)**2)+.34*sm(.45,.95,v))[...,None];D[512:1024,320:672]=a      # başlık/topuz: v 0 kabza yanı
a=mb*(1+gur(h,w,12,6,.05)+.22*np.cos(v*math.pi*6)-.1)[...,None];D[512:1024,672:1024]=a      # bilezik
os.makedirs('C:/oyun/kare',exist_ok=True)
img=Image.fromarray(np.clip(D,0,255).astype('u1'))
dy=f'C:/oyun/kare/{"silah_kilic" if kil else "silah_spathion"}_renk.jpg';img.save(dy,quality=93)
def UV(x0,x1,y0,y1):
    return lambda u,v:((x0+3+(x1-x0-6)*u)/R,1-(y0+3+(y1-y0-6)*v)/R)
NAM,SIP,KAB,TOP,BIL=UV(0,320,0,1024),UV(320,672,0,512),UV(672,1024,0,512),UV(320,672,512,1024),UV(672,1024,512,1024)
# ---------------------------------------------------------------- ağ
bpy.ops.wm.read_factory_settings(use_empty=True)
bm=bmesh.new();ul=bm.loops.layers.uv.new('UVMap')
def yuz(P,U):
    if len({tuple(round(c,7) for c in p.co) for p in P})<3:return
    P2,U2=[],[]
    for p,q in zip(P,U):
        if p not in P2:P2.append(p);U2.append(q)
    if len(P2)<3:return
    try:f=bm.faces.new(P2)
    except ValueError:return
    f.smooth=True
    for l,q in zip(f.loops,U2):l[ul].uv=q
def halka(H,kapali,harita,u0=0.,u1=1.,vs=None):
    """H: halkalar (nokta listesi); komşu halkalar dörtgenle bağlanır"""
    V=[[bm.verts.new(p) for p in h] for h in H];n=len(H[0]);vs=vs if vs is not None else np.linspace(0,1,len(H))
    for i in range(len(H)-1):
        for j in range(n if kapali else n-1):
            k=(j+1)%n;a,b=u0+(u1-u0)*j/(n if kapali else n-1),u0+(u1-u0)*(j+1)/(n if kapali else n-1)
            yuz([V[i][j],V[i][k],V[i+1][k],V[i+1][j]],[harita(a,vs[i]),harita(b,vs[i]),harita(b,vs[i+1]),harita(a,vs[i+1])])
    return V
def kapak(h,c,harita,v):
    m=bm.verts.new(c)
    for j in range(len(h)):yuz([h[j],h[(j+1)%len(h)],m],[harita(j/len(h),v),harita((j+1)/len(h),v),harita((j+.5)/len(h),min(1,v+.12))])
def boru(ist,harita,n=16,us=1.0,kap=(True,True),v0=0.,v1=1.,eks='y'):
    """ist: (y, rx, rz, cx, cz) kesitleri; süper elips"""
    H=[]
    for y,rx,rz,cx,cz in ist:
        P=[]
        for j in range(n):
            t=2*math.pi*j/n;c,s=math.cos(t),math.sin(t);p=(cx+rx*math.copysign(abs(c)**us,c),y,cz+rz*math.copysign(abs(s)**us,s))
            P.append(Vector(p) if eks=='y' else Vector((p[0],p[2],p[1])))
        H.append(P)
    d=[0.]
    for i in range(1,len(ist)):d.append(d[-1]+max(1e-4,abs(ist[i][0]-ist[i-1][0])+.4*abs(ist[i][1]-ist[i-1][1])))
    vs=[v0+(v1-v0)*x/d[-1] for x in d];V=halka(H,True,harita,vs=vs)
    for k,q,i in((0,kap[0],0),(1,kap[1],-1)):
        if q:
            y,rx,rz,cx,cz=ist[i];c=(cx,y,cz) if eks=='y' else (cx,cz,y);kapak(V[i],c,harita,vs[i]*.9)
    return V
def namlu_ag(Y0,Y1,kes,merkez,S):
    """kes(s) -> [(z, h)] sırttan ağza; iki yüz aynı doku"""
    H1,H2=[],[];vv=None
    for s in S:
        y=Y0+(Y1-Y0)*s;c=merkez(s);d=1e-3;t=Vector((0,(Y1-Y0)*2*d,merkez(min(1,s+d))-merkez(max(0,s-d)) if 0<s<1 else (merkez(1)-merkez(1-d))*2)).normalized() if s>0 else Vector((0,1,0))
        n=Vector((0,-t.z,t.y));K=kes(s);O=Vector((0,y,c))
        H1.append([O+n*z+Vector((h,0,0)) for _,z,h in K]);H2.append([O+n*z-Vector((h,0,0)) for _,z,h in K]);vv=[k[0] for k in K]
    for H,ters in((H1,0),(H2,1)):
        V=[[bm.verts.new(p) for p in h] for h in H]
        for i in range(len(H)-1):
            for j in range(len(vv)-1):
                P=[V[i][j],V[i][j+1],V[i+1][j+1],V[i+1][j]];U=[NAM(vv[j],S[i]),NAM(vv[j+1],S[i]),NAM(vv[j+1],S[i+1]),NAM(vv[j],S[i+1])]
                yuz(P[::-1] if ters else P,U[::-1] if ters else U)
    for ic in((0,1),):                                        # sırtın düz kalınlığı
        V=[[bm.verts.new(H1[i][0]),bm.verts.new(H2[i][0])] for i in range(len(S))]
        for i in range(len(S)-1):yuz([V[i][0],V[i+1][0],V[i+1][1],V[i][1]],[NAM(.02,S[i]),NAM(.02,S[i+1]),NAM(.08,S[i+1]),NAM(.08,S[i])])
if kil:
    Y0,Y1,B=-.330,.499,-.322
    mer=lambda s:.060*max(0,(s-.10)/.90)**2.1
    S=sorted(set([round(x,4) for x in np.linspace(0,.66,17)]+[.69,.71,.725,.74,.76,.80,.84,.88,.915,.945,.97,.987,1.0]))
    def kes(s):
        y=float(sm(.66,.735,s));uc=max(0.,(s-.80)/.20);yay=math.sqrt(max(0.,1-uc**2.2)) if uc>0 else 1.
        ws=(.0215-.0045*s/.7) if s<.71 else (.017+.0068*float(sm(.71,.74,s)));ws=ws if s<.74 else .0238*(1-max(0,(s-.74)/.26)**1.55)
        we=(.0225-.0025*s)*yay;kal=1-.30*s;F=1-float(sm(.62,.69,s));K=[]
        for v,h in((0,.0046),(.10,.0052),(.17,.0052-.0024*F),(.27,.0052-.0026*F),(.34,.0054),(.55,.0050),(.80,.0034),(.93,.0015),(1,.0003)):
            hy=.0052*max(0.,1-abs(v-.44)/.46)**.8+.0003       # yelman: iki ağızlı, ortası sırtlı
            z=ws-(ws+we)*v;K.append((v,z,(h*(1-y)+hy*y)*kal*(1 if s<.97 else max(.15,(1-s)/.03))))
        return K
    namlu_ag(Y0,Y1,kes,mer,S)
    # siper: ağız düzleminde (±Z) incelen kollar, uçları topuzlu; ortası baklava; namlu yüzlerine oturan dil
    for i in(1,-1):boru([(0,.0165,.0120,0,B),(.018*i,.0150,.0110,0,B),(.034*i,.0105,.0088,0,B),(.060*i,.0085,.0074,0,B),(.074*i,.0084,.0074,0,B),(.079*i,.0112,.0100,0,B),(.087*i,.0134,.0122,0,B),(.095*i,.0118,.0106,0,B),(.1005*i,.0060,.0054,0,B)],SIP,12,.8,(False,True),0,1,'z')
    for i in(1,-1):
        P=[(B-.012,.0165,.017),(B+.002,.0175,.018),(B+.016,.0135,.0150),(B+.034,.0100,.0098),(B+.050,.0078,.0050),(B+.060,.0056,.0008)];H=[]
        for y,x,z in P:H.append([Vector((i*x*.45,y,-z)),Vector((i*x*.93,y,-z*.62)),Vector((i*x*1.06,y,0)),Vector((i*x*.93,y,z*.62)),Vector((i*x*.45,y,z))][::i])
        halka(H,False,SIP,.1,.9,[.05,.12,.3,.55,.8,.95])
    boru([(-.331,.0220,.0245,0,0),(-.336,.0262,.0290,0,0),(-.346,.0266,.0296,0,0),(-.351,.0246,.0276,0,0)],BIL,18,.92,(True,True))
    boru([(-.349,.0244,.0274,0,0),(-.362,.0262,.0296,0,0),(-.385,.0280,.0312,0,0),(-.408,.0284,.0312,0,-.0004),(-.428,.0276,.0302,0,-.0018),(-.446,.0264,.0296,0,-.0046),(-.462,.0258,.0302,0,-.0082)],KAB,18,.92,(False,False))
    boru([(-.458,.0272,.0316,0,-.0078),(-.463,.0286,.0334,0,-.0088),(-.470,.0284,.0340,0,-.0106),(-.480,.0268,.0326,0,-.0128),(-.490,.0212,.0262,0,-.0146),(-.4965,.0120,.0150,0,-.0154),(-.499,.0040,.0050,0,-.0156)],TOP,18,.92,(True,True))
else:
    Y0,Y1,B=-.284,.499,-.272
    S=sorted(set([round(x,4) for x in np.linspace(0,.60,13)]+[.64,.68,.74,.80,.86,.90,.935,.965,.985,1.0]))
    def kes(s):
        uc=max(0.,(s-.84)/.16);w=(.0275-.0085*s)*(math.sqrt(max(0.,1-uc**1.7)) if uc>0 else 1);F=1-float(sm(.60,.68,s));kal=(1-.32*s)*(1 if s<.96 else max(.15,(1-s)/.04));K=[]
        for v in(0,.05,.14,.32,.37,.5,.63,.68,.86,.95,1):
            o=abs(v-.5)*2;h=.0062*(1-o**1.7)+.0003;h-=F*.0034*(1-float(sm(.22,.36,o)))
            K.append((v,w-2*w*v,max(.0003,h)*kal))
        return K
    namlu_ag(Y0,Y1,kes,lambda s:0.,S)
    for i in(1,-1):boru([(0,.0165,.0125,0,B),(.020*i,.0150,.0112,0,B),(.050*i,.0120,.0098,0,B),(.080*i,.0118,.0104,0,B),(.091*i,.0136,.0128,0,B),(.0965*i,.0128,.0120,0,B),(.0985*i,.0092,.0086,0,B)],SIP,12,.55,(False,True),0,1,'z')
    boru([(-.283,.0238,.0250,0,0),(-.287,.0282,.0296,0,0),(-.295,.0284,.0298,0,0),(-.299,.0266,.0280,0,0)],BIL,18,.95,(True,True))
    boru([(-.297,.0262,.0276,0,0),(-.315,.0284,.0298,0,0),(-.345,.0296,.0308,0,0),(-.375,.0288,.0300,0,0),(-.402,.0262,.0276,0,0),(-.424,.0232,.0246,0,0)],KAB,18,.95,(False,False))
    boru([(-.421,.0244,.0258,0,0),(-.425,.0256,.0270,0,0),(-.431,.0240,.0254,0,0)],BIL,18,.95,(True,True))
    Yc,r=-.4625,.0365                                        # teker topuz: ağız düzleminde yuvarlak, yüzleri kabara
    pr=[(.0,.0250),(.0100,.0240),(.0128,.0205),(.0165,.0205),(.0270,.0195),(.0330,.0160),(.0365,.0100),(.0365,-.0100),(.0330,-.0160),(.0270,-.0195),(.0165,-.0205),(.0128,-.0205),(.0100,-.0240),(.0,-.0250)]
    n=22;H=[[Vector((x,Yc+q*math.sin(2*math.pi*j/n),q*math.cos(2*math.pi*j/n))) for j in range(n)] for q,x in pr]
    halka(H,True,TOP,0,1,[abs(i/(len(pr)-1)*2-1)*.9+.05 for i in range(len(pr))])
if not kil:                                                  # kabza tek yumrukluk: 4,5 cm kısalır, topuz ona göre kalkar (yumruğun altında uzun kabza kalıyordu)
    for v in bm.verts:
        y=v.co.y
        if y<-.297:v.co.y=-.297+(y+.297)*(.082/.127) if y>-.424 else y+.045
bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
me=bpy.data.meshes.new('agi');bm.to_mesh(me);bm.free()
o=bpy.data.objects.new('silah_kilic' if kil else 'silah_spathion',me);bpy.context.scene.collection.objects.link(o)
if not kil:                                                  # eski modelin eksenleri: uç -Y, ağız düzlemi X
    for v in me.vertices:x,y,z=v.co;v.co=(z,-y,x)
me.update();me.set_sharp_from_angle(angle=math.radians(38))
m=bpy.data.materials.new('silah');m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Metallic'].default_value=0;b.inputs['Roughness'].default_value=.62
t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(dy);t.image.name='renk';m.node_tree.links.new(t.outputs[0],b.inputs['Base Color']);me.materials.append(m)
bpy.ops.export_scene.gltf(filepath=CIK,export_format='GLB',export_yup=True,export_image_format='JPEG',export_jpeg_quality=93,export_animations=False)
print('UCGEN',sum(len(p.vertices)-2 for p in me.polygons),'KOSE',len(me.vertices))
