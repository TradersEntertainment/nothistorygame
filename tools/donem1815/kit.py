# kit.py: ORTAK PARCA (Blender icinde calisir). Oyun eksenli (X, Y yukari, Z one; metre) model kurma takimi: torna, boru, loft, levha, pahli kutu, gergin kayis.
#   m=Model('fr_tufek'); m.dugum('Govde',(0,0,0)); m.torna([(z,r)..],mal='demir'); ...; m.bitir('D:/.../fr_tufek.npz',atlas=(2048,1024))
# bitir(): acilim (UV), kenar + golge pisirme (Cycles) ve ham ag -> .npz. Boyayip .glb yazan: boya.py (ayni malzeme adlari).
import bpy,bmesh,math,numpy as np
from mathutils import Vector
from paket import paketle
from mathutils.bvhtree import BVHTree
A_=np.asarray
def bir(v): v=A_(v,float); return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def dik(t,ust):         # t'ye dik cerceve (yan, ust)
    t=bir(t); y=np.cross(ust,t)
    if np.linalg.norm(y)<1e-6: y=np.cross([1,0,0] if abs(t[0])<.9 else [0,1,0],t)
    y=bir(y); return y,np.cross(t,y)
def egri(N,n,kapali=False):     # noktalardan gecen yumusak egri (Catmull-Rom), n ornek (yay boyunca esit)
    N=A_(N,float); k=len(N); P=[]
    ix=(lambda i:N[i%k]) if kapali else (lambda i:N[i] if 0<=i<k else (2*N[0]-N[1] if i<0 else 2*N[-1]-N[-2]))
    for i in range(k if kapali else k-1):
        a,b,c,d=ix(i-1),ix(i),ix(i+1),ix(i+2)
        for t in np.linspace(0,1,24,endpoint=False): P.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    P.append(ix(0) if kapali else N[-1]); P=A_(P); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]
    u=np.linspace(0,s[-1],n+1)[:-1] if kapali else np.linspace(0,s[-1],n); return np.stack([np.interp(u,s,P[:,i]) for i in range(P.shape[1])],1)
def superkesit(n,us=2.0,basla=0.):       # birim superelips cokgeni (us=2 daire, 4 yuvarlak kare)
    a=np.linspace(0,2*np.pi,n,endpoint=False)+basla; c,s=np.cos(a),np.sin(a); return np.stack([np.sign(c)*abs(c)**(2/us),np.sign(s)*abs(s)**(2/us)],1)
class Model:
    def __init__(s,ad):
        s.ad=ad; s.nes=[]; s.eti=[]; s.dug=[]; s.simdi=0; s.mal=[]; s.bol=None
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        s.S=bpy.context.scene; s.dugum('Govde')
    def dugum(s,ad,yer=(0,0,0),ust=None):        # ayri hareket edecek parca: .glb'de kendi dugumu ve pivotu olur
        for i,d in enumerate(s.dug):
            if d[0]==ad: s.simdi=i; return
        s.dug.append((ad,tuple(float(x) for x in yer),ust or '')); s.simdi=len(s.dug)-1
    def ekle(s,V,F,mal,uv=None,pah=0.,seg=2,alt=0,aci=38,yog=1.,etiket=''):
        """V nx3, F yuz listesi, mal malzeme adi; uv: yuz kosesi basina (metre) ya da None (kendisi acar); pah: kenar kirma (m); alt: yuvarlatma; yog: dokudaki yer payi"""
        me=bpy.data.meshes.new(mal); me.from_pydata([tuple(map(float,v)) for v in V],[],[tuple(int(i) for i in f) for f in F]); me.validate()
        if uv is not None and sum(len(f) for f in F)==len(me.loops):
            l=me.uv_layers.new(name='uv'); l.data.foreach_set('uv',A_([q for f in uv for q in f],np.float32).ravel())
        b=bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(me); b.free()      # kapali bicimin yuzu hep disari
        o=bpy.data.objects.new(mal,me); s.S.collection.objects.link(o)
        if alt: d=o.modifiers.new('a','SUBSURF'); d.levels=d.render_levels=alt
        if pah: d=o.modifiers.new('p','BEVEL'); d.width=pah; d.segments=seg; d.limit_method='ANGLE'; d.angle_limit=math.radians(28); d.harden_normals=False; d.miter_outer='MITER_ARC' if seg>1 else 'MITER_SHARP'
        if alt or pah:
            dg=bpy.context.evaluated_depsgraph_get(); m2=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=m2; me=m2
        me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(aci))
        if mal not in s.mal: s.mal.append(mal)
        for ad,d in (('mal',s.mal.index(mal)),('dug',s.simdi),('par',len(s.nes))):
            at=me.attributes.new(ad,'INT','FACE'); at.data.foreach_set('value',[d]*len(me.polygons))
        o['kendi_uv']=uv is not None and bool(me.uv_layers); o['yog']=yog; s.eti.append(etiket); s.nes.append(o); return o
    # --- bicimler
    def loft(s,K,mal,uc=(True,True),uv=True,kapali=True,**k):
        """K: ayni sayida noktali kesitler listesi (m x 3); uc: bas/son kapagi"""
        K=[A_(q,float) for q in K]; m=len(K[0]); V=np.concatenate(K); F=[]; U=[]
        cev=[np.r_[0,np.cumsum(np.linalg.norm(np.roll(q,-1,0)-q,axis=1))] for q in K]; ort=np.r_[0,np.cumsum([np.linalg.norm((K[i+1]-K[i]),axis=1).mean() for i in range(len(K)-1)])]
        bol=k.pop('bol',s.bol); g=0; g0=0.
        for i in range(len(K)-1):
            if bol and ort[i+1]-g0>bol and ort[i]>g0: g+=1; g0=ort[i]          # uzun parca atlasta birkac adaya bolunur (dikis gorunmez: desen 3B)
            y=g*50.
            for a in range(m if kapali else m-1):
                b=(a+1)%m; F.append((i*m+a,i*m+b,(i+1)*m+b,(i+1)*m+a)); U.append(((cev[i][a]+y,ort[i]),(cev[i][a+1]+y,ort[i]),(cev[i+1][a+1]+y,ort[i+1]),(cev[i+1][a]+y,ort[i+1])))
        for i,on in ((0,uc[0]),(len(K)-1,uc[1])):
            if on:
                f=tuple(i*m+a for a in (range(m-1,-1,-1) if i==0 else range(m))); q=K[i]; c=q.mean(0); e1=bir(q[0]-c); n=bir(np.cross(q[0]-c,q[m//4]-c)); e2=np.cross(n,e1); F.append(f)
                U.append(tuple((float((V[j]-c)@e1)+2.+i,float((V[j]-c)@e2)-3.) for j in f))
        return s.ekle(V,F,mal,uv=U if uv else None,**k)
    def torna(s,profil,mal,merkez=(0,0,0),eksen=(0,0,1),n=16,ust=(0,1,0),**k):
        """profil: (eksen boyunca yer, yaricap) listesi; yaricap 0 ise uc kapanir"""
        t=bir(eksen); y,u=dik(t,A_(ust,float)); c=superkesit(n); K=[A_(merkez)+t*z+(c[:,:1]*y+c[:,1:]*u)*max(r,1e-5) for z,r in profil]
        uc=k.pop('uc',(profil[0][1]>1e-4,profil[-1][1]>1e-4)); return s.loft(K,mal,uc=uc,**k)
    def boru(s,yol,r,mal,n=8,us=2.,ust=(0,1,0),kapali=False,uc=(True,True),**k):
        """yol boyunca kesit: r sayi, (en,boy) ya da nokta basina liste; ust: kesitin yukarisi (sabit ya da nokta basina)"""
        Y=A_(yol,float); R=A_(r,float); R=np.broadcast_to(R if R.ndim==2 else (R[:,None] if R.ndim==1 and len(R)==len(Y) and len(Y)!=2 else R.reshape(1,-1)),(len(Y),R.shape[-1] if (R.ndim==2 or (R.ndim==1 and len(R)==2)) else 1)); R=np.repeat(R,2,1) if R.shape[1]==1 else R
        T=bir(np.gradient(Y,axis=0)) if not kapali else bir(np.roll(Y,-1,0)-np.roll(Y,1,0)); U=A_(ust,float); U=np.broadcast_to(U,Y.shape) if U.ndim==1 else U; c=superkesit(n,us,np.pi/n); K=[]
        for i in range(len(Y)): y,u=dik(T[i],U[i]); K.append(Y[i]+c[:,:1]*y*R[i,0]+c[:,1:]*u*R[i,1])
        if kapali: K.append(K[0]); uc=(False,False)
        return s.loft(K,mal,uc=uc,**k)
    def levha(s,cevre,kal,mal,merkez=(0,0,0),e1=(0,0,1),e2=(0,1,0),**k):
        """2B cevre (e1,e2 duzleminde) kalinlik kadar uzatilir; e1 x e2 yonunde ortali"""
        C=A_(cevre,float); e1=bir(e1); e2=bir(e2); n=np.cross(e1,e2); m=len(C); T=A_(merkez)+C[:,:1]*e1+C[:,1:]*e2
        if ((C[:,0]*np.roll(C[:,1],-1)-np.roll(C[:,0],-1)*C[:,1]).sum())<0: T=T[::-1]
        V=np.concatenate([T-n*kal/2,T+n*kal/2]); F=[tuple(range(m-1,-1,-1)),tuple(range(m,2*m))]+[(a,(a+1)%m,m+(a+1)%m,m+a) for a in range(m)]; return s.ekle(V,F,mal,**k)
    def kutu(s,boy,mal,merkez=(0,0,0),R=None,pah=.004,ince=None,**k):
        """pahli kutu; ince: (x,z) ust yuzun daralma orani"""
        b=A_(boy,float)/2; V=A_([[x,y,z] for y in(-1,1) for z in(-1,1) for x in(-1,1)],float)
        if ince is not None: V[4:,0]*=ince[0]; V[4:,2]*=ince[1]
        V=V*b
        if R is not None: V=V@A_(R).T
        F=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]; return s.ekle(V+A_(merkez),F,mal,pah=pah,**k)
    def percin(s,yer,yon,r,mal,h=None,n=8,**k):      # kubbeli civi/percin basi
        h=h or r*.55; return s.torna([(-r*.3,r),(0,r),(h*.65,r*.72),(h,0)],mal,merkez=yer,eksen=yon,n=n,aci=60,**k)
    def halka(s,merkez,eksen,R,r,mal,n=16,m=6,bas=0,son=360,**k):
        y,u=dik(eksen,A_([0,1,0.])); tam=abs(son-bas)>=359; a=np.radians(np.linspace(bas,son,n,endpoint=not tam)); Y=A_(merkez)+R*(np.cos(a)[:,None]*y+np.sin(a)[:,None]*u); return s.boru(Y,r,mal,n=m,ust=bir(eksen),kapali=tam,**k)
    # --- gergin kayis: govde yuzeyine yatan serit
    def kayis(s,yol,yuzey,en,kal,mal,n=60,kapali=False,bosluk=.0015,tur=60,kati=5,yon=None,ek=None,**k):
        """yol: denetim noktalari; yuzey: BVHTree; serit gerilir (duzlesir) ama yuzeyin icine girmez. ek: bosluk ekleyen islev(P)->m (ust uste binen kayis)"""
        P=egri(yol,n,kapali); sabit=np.zeros(len(P),bool)
        if not kapali: sabit[[0,-1]]=True
        def it(P,h):
            N=np.zeros_like(P)
            for i,p in enumerate(P):
                q,nr,_,d=yuzey.find_nearest(Vector(p)); q,nr=A_(q),A_(nr); hh=h+(ek(p) if ek else 0); a=(p-q)@nr; N[i]=nr
                if a<hh: P[i]=q+nr*hh
            return N
        N=it(P,bosluk)
        for t in range(tur):
            Q=.5*(np.roll(P,1,0)+np.roll(P,-1,0)); Q=np.where(sabit[:,None],P,Q); P=Q; N=it(P,bosluk)
        for _ in range(8): N=bir(np.roll(N,1,0)+N+np.roll(N,-1,0)) if kapali else bir(np.r_[N[:1],N[:-1]]+N+np.r_[N[1:],N[-1:]])
        T=bir(np.roll(P,-1,0)-np.roll(P,1,0)) if kapali else bir(np.gradient(P,axis=0)); B=bir(np.cross(T,N))
        if yon is not None: B=bir(B*.35+bir(A_(yon)-T*(T@A_(yon))[:,None])*np.sign((B@A_(yon)))[:,None]*.65)
        o=np.linspace(-.5,.5,kati); Al=[]
        for x in o:
            R=P+B*x*en; it(R,bosluk); Al.append(R)
        for _ in range(3): Al=[(.5*Al[i]+.25*(np.roll(Al[i],1,0)+np.roll(Al[i],-1,0))) if kapali else np.r_[Al[i][:1],.5*Al[i][1:-1]+.25*(Al[i][:-2]+Al[i][2:]),Al[i][-1:]] for i in range(kati)]
        for R in Al: it(R,bosluk)
        K=[]
        for i in range(len(P)):
            alt=[Al[j][i] for j in range(kati)]; ust=[Al[j][i]+N[i]*(kal if 0<j<kati-1 else kal*.72) for j in range(kati)]; K.append(A_(ust+alt[::-1]))
        if kapali: K.append(K[0])
        s.son_kayis=(P,N,B); return s.loft(K,mal,uc=(not kapali,not kapali),aci=k.pop('aci',50),**k)
    def pisir(s,o,en,boy,ornek,kenar,yakin,uzak):       # (kenar, uzak golge, yakin golge) tek gecis; ust satir v=0 (glTF)
        me=o.data; me.materials.clear(); mt=bpy.data.materials.new('pis'); mt.use_nodes=True; nt=mt.node_tree; nt.nodes.clear(); N=nt.nodes.new; L=nt.links.new
        im=bpy.data.images.new('p',en,boy,float_buffer=True,is_data=True); ti=N('ShaderNodeTexImage'); ti.image=im; nt.nodes.active=ti
        be=N('ShaderNodeBevel'); be.samples=8; be.inputs['Radius'].default_value=kenar; ge=N('ShaderNodeNewGeometry'); dt=N('ShaderNodeVectorMath'); dt.operation='DOT_PRODUCT'; L(be.outputs[0],dt.inputs[0]); L(ge.outputs['Normal'],dt.inputs[1])
        a1=N('ShaderNodeAmbientOcclusion'); a1.inputs['Distance'].default_value=uzak; a1.samples=8; a2=N('ShaderNodeAmbientOcclusion'); a2.inputs['Distance'].default_value=yakin; a2.samples=8
        cr=N('ShaderNodeCombineXYZ'); L(dt.outputs['Value'],cr.inputs[0]); L(a1.outputs['AO'],cr.inputs[1]); L(a2.outputs['AO'],cr.inputs[2]); em=N('ShaderNodeEmission'); L(cr.outputs[0],em.inputs[0]); ou=N('ShaderNodeOutputMaterial'); L(em.outputs[0],ou.inputs[0]); me.materials.append(mt)
        S=s.S; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=ornek; S.cycles.use_denoising=False; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        for p in me.polygons: p.material_index=0
        bpy.ops.object.bake(type='EMIT',margin=12,use_clear=True); px=np.zeros(en*boy*4,np.float32); im.pixels.foreach_get(px); return px.reshape(boy,en,4)[::-1,:,:3].copy()
    # --- bitir
    def bitir(s,yol,atlas=(1024,1024),engel=None,ornek=24,kenar=.004,yakin=.03,uzak=.35,ara=5,govde=None):
        """engel: (V,F) golge duseren ama yazilmayan ag (govde). Cikti npz: V N UV F mal dug par + pisirme (kenar, uzak golge, yakin golge)"""
        for o in s.nes:
            bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
            if not o['kendi_uv']:
                while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
                o.data.uv_layers.new(name='uv'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.0); bpy.ops.object.mode_set(mode='OBJECT')
            o.data.uv_layers[0].name='uv'
            # yogunluk: gercek alan / uv alani esitlenir, 'yog' ile carpilir
            me=o.data; me.calc_loop_triangles(); T=np.array([t.loops for t in me.loop_triangles]); VI=np.array([t.vertices for t in me.loop_triangles]); P=np.array([v.co for v in me.vertices]); U=np.zeros(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,2)
            al=np.linalg.norm(np.cross(P[VI[:,1]]-P[VI[:,0]],P[VI[:,2]]-P[VI[:,0]]),axis=1).sum(); q=U[T]; au=abs(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])).sum(); U*=math.sqrt(al/max(au,1e-12))*o['yog']; me.uv_layers[0].data.foreach_set('uv',U.ravel())
        bpy.ops.object.select_all(action='DESELECT')
        for o in s.nes: o.select_set(True)
        o=s.nes[0]; bpy.context.view_layer.objects.active=o
        if len(s.nes)>1: bpy.ops.object.join()
        me=o.data; en,boy=atlas; U=np.zeros(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,2); lv=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',lv); PG=np.zeros(len(me.polygons),np.int32); me.attributes['par'].data.foreach_get('value',PG)
        me.calc_loop_triangles(); LT=np.array([t.loops for t in me.loop_triangles]); pp=np.zeros(len(me.loops),int); pp[LT.ravel()]=np.repeat(PG[[t.polygon_index for t in me.loop_triangles]],3)
        _,ters=np.unique(np.c_[lv,pp,np.round(U*1e5)].astype(np.int64),axis=0,return_inverse=True); ters=ters.ravel(); u0=np.zeros((ters.max()+1,2)); u0[ters]=U; P2,olc,nad=paketle(u0,ters[LT],en,boy,ara); U=P2[ters].astype(np.float32); U[:,1]=1-U[:,1]; me.uv_layers[0].data.foreach_set('uv',U.ravel())
        if engel is not None:
            e=bpy.data.meshes.new('engel'); e.from_pydata([tuple(map(float,v)) for v in engel[0]],[],[tuple(int(i) for i in f) for f in engel[1]]); eo=bpy.data.objects.new('engel',e); s.S.collection.objects.link(eo)
        px=s.pisir(o,en,boy,ornek,kenar,yakin,uzak); ek={}
        if govde is not None:       # var olan ag kendi UV'siyle: yeni parcalarin golgesi onun dokusuna da duser
            gm=bpy.data.meshes.new('gov'); gm.from_pydata([tuple(map(float,v)) for v in govde['V']],[],[tuple(int(i) for i in f) for f in govde['F']]); u=gm.uv_layers.new(name='uv'); q=govde['UV'][np.asarray(govde['F']).ravel()].astype(np.float32).copy(); q[:,1]=1-q[:,1]; u.data.foreach_set('uv',q.ravel()); gm.shade_smooth()
            go=bpy.data.objects.new('gov',gm); s.S.collection.objects.link(go); eo.hide_render=True; ek['pis_govde']=s.pisir(go,govde['en'],govde['boy'],ornek,kenar,govde['yakin'],govde['uzak']).astype(np.float16)
        me.calc_loop_triangles(); L3=np.array([t.loops for t in me.loop_triangles]); pg=np.array([t.polygon_index for t in me.loop_triangles]); lv=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',lv)
        P=np.zeros(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',P); P=P.reshape(-1,3); CN=np.zeros(len(me.loops)*3,np.float32); me.corner_normals.foreach_get('vector',CN); CN=CN.reshape(-1,3); U=np.zeros(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,2); U[:,1]=1-U[:,1]
        at={}
        for k in ('mal','dug','par'):
            q=np.zeros(len(me.polygons),np.int32); me.attributes[k].data.foreach_get('value',q); at[k]=q[pg]
        dug_l=np.zeros(len(me.loops),int); dug_l[L3.ravel()]=np.repeat(at['dug'],3); par_l=np.zeros(len(me.loops),int); par_l[L3.ravel()]=np.repeat(at['par'],3)
        an=np.c_[lv,dug_l,par_l,np.round(CN*500),np.round(U*2e5)].astype(np.int64); _,ilk,ters=np.unique(an,axis=0,return_index=True,return_inverse=True); ters=ters.ravel()
        np.savez_compressed(yol,V=P[lv[ilk]],N=CN[ilk],UV=U[ilk],F=ters[L3],mal=at['mal'],dug=at['dug'],par=at['par'],vpar=par_l[ilk],pis=px.astype(np.float16),mallar=np.array(s.mal),etiketler=np.array(s.eti),dugumler=np.array([d[0] for d in s.dug]),pivot=np.array([d[1] for d in s.dug]),ustler=np.array([d[2] for d in s.dug]),camur=np.array(getattr(s,'camur',[]),dtype=str),atlas=np.array(atlas),**ek)
        print('NE',s.ad,'ucgen',len(L3),'kose',len(ilk),'malzeme',s.mal,'dolu %.2f'%float((px.sum(2)>0).mean()),'%.0f px/m'%olc,'ada',nad)
