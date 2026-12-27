# govde.py: ORTAK PARCA. Kadro .glb'sini oyundaki dokusuyla okur (kose, normal, uv, agirlik, kemik) ve ek parca/yeni doku ile geri yazar.
#   g=Govde('fesli_efendi'); g.V,g.N,g.UV,g.F,g.J,g.W,g.C,g.kem{ad:yer},g.doku(PIL) ; g.yaz(yol,ad,V,N,UV,F,J,W,C,doku)
# Iskelet, klipler ve kemik sirasi kaynaktan birebir kalir: rig.gd, kavrama.gd ve yuz kemikleri degismeden calisir.
import sys,json,struct,io,glob,os; sys.path.insert(0,'C:/oyun/arac/kadro')
import numpy as np
from glb2 import ac
from kadro_ekle import agac,dinlen
KADRO=os.environ.get('KADRO','C:/oyun/f2r/assets/models/g/kadro/')
class Govde:
    def __init__(s,ad,kadro=KADRO):
        s.ad=ad; s.yol=kadro+ad+'.glb'; s.j,s.A=ac(s.yol); j,A=s.j,s.A; s.pr=j['meshes'][0]['primitives'][0]; a=s.pr['attributes']; al=lambda k,t:A(a[k]).astype(t)
        s.V=al('POSITION',float); s.N=al('NORMAL',float); s.UV=al('TEXCOORD_0',float); s.UV2=al('TEXCOORD_1',float) if 'TEXCOORD_1' in a else s.UV.copy()
        s.J=al('JOINTS_0',int); s.W=al('WEIGHTS_0',float); s.C=al('COLOR_0',float) if 'COLOR_0' in a else np.ones((len(s.V),4)); s.F=A(s.pr['indices']).reshape(-1,3).astype(int)
        s.N_,par,sira=agac(j); s.R,s.P=dinlen(s.N_,par,sira); s.ek=[s.N_[i]['name'] for i in j['skins'][0]['joints']]; s.kem={s.N_[i].get('name'):s.P[i] for i in sira}
        s.cm=(s.kem['Head'][1]-s.kem['L_Foot'][1])/150.      # yaklasik; asil olcu asker tablosundaki 'boy'dan
    def agirlik(s,*ad):       # kosenin bu kemiklere (ad basiyla) toplam agirligi
        from fnmatch import fnmatchcase as fm; ix=[i for i,n in enumerate(s.ek) if any(fm(n,a) or fm(n[2:] if n[:2] in ('L_','R_') else n,a) for a in ad)]
        return (s.W*np.isin(s.J,ix)).sum(1)
    def doku_yolu(s):
        F=[f for f in glob.glob(s.yol[:-4]+'_Color*') if not f.endswith('.import')]; return F[0]
    def doku(s):
        from PIL import Image; return Image.open(s.doku_yolu()).convert('RGB')
    def yaz(s,yol,ad,V,N,UV,F,J,W,C,doku_jpg,UV2=None):       # doku_jpg: bayt
        j=json.loads(json.dumps(s.j)); bin_=bytearray(); bv=[]; acs=[]
        def gor(b,hd=None):
            while len(bin_)%4: bin_.append(0)
            v={'buffer':0,'byteOffset':len(bin_),'byteLength':len(b)}
            if hd: v['target']=hd
            bv.append(v); bin_.extend(b); return len(bv)-1
        TT={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}
        def ek(v,tip,ct=5126,hd=None,mm=False,nr=False):
            v=np.ascontiguousarray(v,TT[ct]); a={'bufferView':gor(v.tobytes(),hd),'componentType':ct,'count':len(v),'type':tip}
            if nr: a['normalized']=True
            if mm: a['min']=np.atleast_1d(v.min(0)).tolist(); a['max']=np.atleast_1d(v.max(0)).tolist()
            acs.append(a); return len(acs)-1
        W=W/W.sum(1,keepdims=True); N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
        at={'POSITION':ek(V,'VEC3',hd=34962,mm=True),'NORMAL':ek(N,'VEC3',hd=34962),'TEXCOORD_0':ek(UV,'VEC2',hd=34962),'JOINTS_0':ek(J,'VEC4',5121,34962),'WEIGHTS_0':ek(W,'VEC4',hd=34962)}
        if 'TEXCOORD_1' in s.pr['attributes']: at['TEXCOORD_1']=ek(UV if UV2 is None else UV2,'VEC2',hd=34962)
        if 'COLOR_0' in s.pr['attributes']: at['COLOR_0']=ek(np.round(np.clip(C,0,1)*255),'VEC4',5121,34962,nr=True)
        ix=ek(F.reshape(-1),'SCALAR',5123 if len(V)<65535 else 5125,34963); yeni={}
        def kopya(i,mm=False):
            if i not in yeni:
                a=s.j['accessors'][i]; v=s.A(i); assert not a.get('normalized'); yeni[i]=ek(v,a['type'],a['componentType'],mm=mm)
            return yeni[i]
        j['skins'][0]['inverseBindMatrices']=kopya(j['skins'][0]['inverseBindMatrices'])
        for an in j.get('animations',[]):
            for q in an['samplers']: q['input']=kopya(q['input'],True); q['output']=kopya(q['output'])
        gir={}
        for ka,kan in getattr(s,'ekklip',{}).items():      # klip.py'nin tasidigi klipler
            sm=[]; ch=[]
            for dg,yol_,t,v in kan:
                h=t.tobytes(); gir[h]=gir.get(h) if h in gir else ek(t.reshape(-1),'SCALAR',mm=True); sm.append({'input':gir[h],'output':ek(v,'VEC4' if yol_=='rotation' else 'VEC3'),'interpolation':'LINEAR'}); ch.append({'sampler':len(sm)-1,'target':{'node':dg,'path':yol_}})
            j['animations'].append({'name':ka,'samplers':sm,'channels':ch})
        j['meshes']=[{'name':ad,'primitives':[{'attributes':at,'indices':ix,'material':0,'mode':4}]}]
        for n in j['nodes']:
            if 'mesh' in n: n['name']=ad
        j['materials']=[{'name':ad,'doubleSided':True,'pbrMetallicRoughness':{'roughnessFactor':.9,'metallicFactor':0,'baseColorTexture':{'index':0}}}]
        j['textures']=[{'source':0,'sampler':0}]; j['samplers']=[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}]
        j['images']=[{'name':'Color','mimeType':'image/jpeg','bufferView':gor(doku_jpg)}]; j['asset']={'generator':'donem1815/asker','version':'2.0'}; j.pop('extras',None)
        while len(bin_)%4: bin_.append(0)
        j['accessors']=acs; j['bufferViews']=bv; j['buffers']=[{'byteLength':len(bin_)}]; js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
        open(yol,'wb').write(b'glTF'+struct.pack('<II',2,20+len(js)+8+len(bin_))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bin_))+b'BIN\0'+bytes(bin_))
        return len(bin_)//1024
if __name__=='__main__':
    g=Govde(sys.argv[1]); print(len(g.V),'kose',len(g.F),'ucgen',g.doku_yolu(),g.doku().size)
    for n in ('Hip','Waist','Spine01','Spine02','NeckTwist01','NeckTwist02','Head','L_Clavicle','L_Upperarm','L_Forearm','L_Hand','L_Thigh','L_Calf','L_Foot','L_ToeBase','Kapak_L','DudakAlt','Jaw'): print(n,np.round(g.kem.get(n,np.zeros(3)),4))
BASK=('Head','Jaw','Agiz_*','Kas_*','Kapak_*','DudakUst','DudakAlt')
def kafa_al(g,ad,ayar=None,en=2048):
    """kadrodaki baska kisinin basini (yuz, sac, boyun derisi) bu govdeye tasir: gozler ust uste gelir, kemik agirliklari aynen (iskelet sirasi ortak).
    ayar: buyut (1), kay (x,y,z model birimi), tam=1 boyun yakaya dek kesintisiz. -> dict V N J W C F, uv/uv2 (serit pikseli), serit (HxWx3 uint8), bas, s (olcek)"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    a=ayar or {}; d=Govde(ad); assert d.ek==g.ek; im=np.asarray(d.doku()); H,Wd=im.shape[:2]; bas=d.agirlik(*BASK); boy=d.agirlik('NeckTwist*'); F=d.F
    m=d.UV[F].mean(1); c=im[(m[:,1]*H).astype(int).clip(0,H-1),(m[:,0]*Wd).astype(int).clip(0,Wd-1)].astype(float); ten=(c[:,0]>c[:,1]*1.13)&(c[:,0]>c[:,2]*1.25)&(c[:,0]>60)&(c[:,1]>c[:,0]*.42)
    f=(bas[F].min(1)>.5)|(((bas+boy)[F].min(1)>.45)&ten); hf=bas[F].min(1)>.5; o=d.V[F].mean(1); ek_=d.kem['NeckTwist02']; r_=np.hypot(o[:,0]-ek_[0]-(o[:,1]-ek_[1])*.25,o[:,2]-ek_[2]); alcak=o[:,1]<d.kem['DudakAlt'][1]-np.where(o[:,0]>d.kem['DudakAlt'][0]-.045,(ayar or {}).get('cene',.026),.026); kukul=~ten&(o[:,1]<d.kem['DudakAlt'][1]-.010)&(o[:,0]<ek_[0]+.030); gy=(d.kem['Kapak_L'][1]+d.kem['Kapak_R'][1])/2; kukul|=(~ten&(c.mean(1)>92)&(o[:,0]<ek_[0]+.030)&(o[:,1]<gy))|(~ten&(c[:,2]>c[:,0]*1.03)&(o[:,0]<ek_[0]+.030)&(o[:,1]<gy)); kukul|=alcak&((c[:,0]<c[:,1]*1.24)|~ten)      # cene altinda ten olmayan her sey donorun yakasidir
    f&=(hf&~(alcak&(r_>.056))&~kukul)|((r_<.052)&~kukul&(o[:,1]>d.kem['NeckTwist01'][1]-.004))      # boyundan yalniz dar halka: donorun yaka ve pelerin parcasi gelmesin
    if a.get('tam'): f=(((bas+boy)[F].min(1)>.30)&ten&(o[:,1]>d.kem['NeckTwist01'][1]-.012))|(hf&~(~ten&(o[:,1]<d.kem['DudakAlt'][1]-.004)&(r_<.075)&(o[:,0]<d.kem['DudakAlt'][0]-.02)&(c.max(1)>95))&~(~ten&(o[:,1]<d.kem['DudakAlt'][1]-.040))); alcak=np.ones(len(F),bool)      # boyun kesintisiz gelir (donorun yakasi ayri renkte)
    F=F[f]; hf=hf[f]; tek=np.unique(np.round(d.V,4),axis=0,return_inverse=True)[1].ravel(); g_=tek[F]; e=np.concatenate([g_[:,[0,1]],g_[:,[1,2]]]); _,pr=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(tek.max()+1,)*2),False); pf=pr[g_[:,0]]; say=np.bincount(pf,hf); ana=np.nonzero(say>=max(1,.02*say.max()))[0]; F=F[np.isin(pf,ana)|(hf&~alcak[f])]      # basa bagli olmayan kirpinti atilir
    ku=np.unique(F); es=np.full(len(d.V),-1); es[ku]=np.arange(len(ku)); F=es[F]
    goz=lambda k:(k['Kapak_L']+k['Kapak_R'])/2; el=lambda k:goz(k)[1]-k['DudakAlt'][1]; r=el(g.kem)/el(d.kem); s=(r if .88<r<1.12 else 1.)*a.get('buyut',1); V=(d.V[ku]-goz(d.kem))*s+goz(g.kem)+np.array(a.get('kay',(0,0,0)),float)
    # uv adalari serite dizilir
    n=len(ku); e=np.concatenate([F[:,[0,1]],F[:,[1,2]]]); _,ada=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False); px=d.UV[ku]*[Wd,H]; px2=d.UV2[ku]*[Wd,H]; na=ada.max()+1; lo=np.full((na,2),1e9); hi=np.full((na,2),-1e9)
    np.minimum.at(lo,ada,px); np.maximum.at(hi,ada,px); lo=np.floor(lo-4).clip(0).astype(int); hi=np.minimum(np.ceil(hi+4),[Wd,H]).astype(int); ek=np.unique(np.round(px2[abs(px2-px).max(1)>.5]),axis=0); lo=np.r_[lo,(ek-5).clip(0).astype(int).reshape(-1,2)]; hi=np.r_[hi,(ek+5).astype(int).reshape(-1,2)]
    b=hi-lo; yer=np.zeros_like(lo); x=y=h=0
    for i in np.argsort(-b[:,1]):
        if x+b[i,0]>en: x=0; y+=h; h=0
        yer[i]=(x,y); x+=b[i,0]; h=max(h,b[i,1])
    S=np.zeros((int(np.ceil((y+h)/64)*64),en,3),np.uint8)
    for i in range(len(lo)): S[yer[i,1]:yer[i,1]+b[i,1],yer[i,0]:yer[i,0]+b[i,0]]=im[lo[i,1]:hi[i,1],lo[i,0]:hi[i,0]]
    uv=px-lo[ada]+yer[ada]; uv2=uv.copy()
    for j,q in enumerate(ek): z=abs(np.round(px2)-q).max(1)<.6; z&=abs(px2-px).max(1)>.5; uv2[z]=px2[z]-lo[na+j]+yer[na+j]
    print('kafa',ad,'ucgen',len(F),'olcek %.3f'%s,'(goz-dudak orani %.2f)'%r,'ada',na,'serit',S.shape); return dict(V=V,N=d.N[ku],J=d.J[ku],W=d.W[ku],C=d.C[ku],F=F,uv=uv,uv2=uv2,serit=S,bas=np.minimum(bas[ku]+0.,1),s=s)
