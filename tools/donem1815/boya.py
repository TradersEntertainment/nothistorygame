# boya.py: ORTAK PARCA (duz python: numpy, scipy, PIL). kit.py'nin .npz'sini el boyamasi gibi boyar ve .glb yazar.
#   boya.py <giris.npz> <cikti.glb> [koken x,y,z]
# Malzeme: MALZEME tablosu (ad -> renk, doku turu, kir). Yeni malzeme = tek satir. Butun desen 3B yerden gelir: dikis izi, uzama yok.
import sys,os,json,struct,io,numpy as np
from PIL import Image
from scipy import ndimage as ND
def smo(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def hx(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)/255
# --- 3B gurultu (deger gurultusu, 0..1)
_r=np.random.default_rng(1815); _T=_r.random((64,64,64),dtype=np.float32)
def gur(P,olcek,okt=1,sert=.5):
    P=np.asarray(P,np.float32); top=np.zeros(len(P),np.float32); g=1.; s=0.
    for o in range(okt):
        q=P/np.asarray(olcek,np.float32)*(2.03**o)+17.3*o; i=np.floor(q); f=q-i; f=f*f*(3-2*f); i=i.astype(np.int64)&63; j=(i+1)&63; x,y,z=f.T; T=_T
        a=T[i[:,0],i[:,1],i[:,2]]*(1-x)+T[j[:,0],i[:,1],i[:,2]]*x; b=T[i[:,0],j[:,1],i[:,2]]*(1-x)+T[j[:,0],j[:,1],i[:,2]]*x
        c=T[i[:,0],i[:,1],j[:,2]]*(1-x)+T[j[:,0],i[:,1],j[:,2]]*x; d=T[i[:,0],j[:,1],j[:,2]]*(1-x)+T[j[:,0],j[:,1],j[:,2]]*x
        top+=g*((a*(1-y)+b*y)*(1-z)+(c*(1-y)+d*y)*z); s+=g; g*=sert
    return top/s
def sirt(P,olcek,okt=2): return 1-abs(2*gur(P,olcek,okt)-1)      # sirtli gurultu (kirisik, catlak)
# --- UV'de tarama: her pikselin ucgeni ve agirligi
def tara(UV,F,en,boy):
    tid=np.full((boy,en),-1,np.int32); bar=np.zeros((boy,en,3),np.float32); T=UV[F]*[en,boy]-.5
    for t in range(len(F)):
        q=T[t]; x0,y0=np.ceil(q.min(0)-.7).astype(int); x1,y1=np.floor(q.max(0)+.7).astype(int); x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,en-1),min(y1,boy-1)
        if x1<x0 or y1<y0: continue
        D=(q[1,1]-q[2,1])*(q[0,0]-q[2,0])+(q[2,0]-q[1,0])*(q[0,1]-q[2,1])
        if abs(D)<1e-12: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); a=((q[1,1]-q[2,1])*(gx-q[2,0])+(q[2,0]-q[1,0])*(gy-q[2,1]))/D; b=((q[2,1]-q[0,1])*(gx-q[2,0])+(q[0,0]-q[2,0])*(gy-q[2,1]))/D; c=1-a-b
        e=.7/np.sqrt(abs(D)); m=(a>=-e)&(b>=-e)&(c>=-e); ic=(a>=0)&(b>=0)&(c>=0); es=tid[y0:y1+1,x0:x1+1]; m&=(es<0)|ic
        es[m]=t; bar[y0:y1+1,x0:x1+1][m]=np.stack([a,b,c],-1)[m]
    return tid,bar
def tasir(R,dolu,px=24):      # ada disina renk tasirma (mip sizintisi olmasin); uzak bosluk ortalama renk
    d,ix=ND.distance_transform_edt(~dolu,return_indices=True); o=R[ix[0],ix[1]].copy(); o[d>px]=R[dolu].mean(0); return o
def isikli(N,yon,sarma=.35): y=np.asarray(yon,np.float32); y/=np.linalg.norm(y); return np.clip((N@y+sarma)/(1+sarma),0,1)
def renk_oyna(c,mik,n): return c*(1+(n[:,None]-.5)*2*mik)
# ------------------------------------------------------------------ malzemeler
# tur: agac | boyali | metal | deri | kumas | kayis | post | tugla.. ; renk: temel; koyu: golge rengi; cizik: kenar asinmasi (renk,guc); kir: camur orani
MALZEME={
 'ceviz':        dict(tur='agac',renk='6a3f22',koyu='2c160b',damar=.55,parlak=.30,kenar=('a5713f',.45)),
 'mese':         dict(tur='agac',renk='8d7350',koyu='43321f',damar=.45,parlak=.08,kenar=('b89d74',.35)),
 'sap':          dict(tur='agac',renk='a58a60',koyu='58432a',damar=.35,parlak=.12,kenar=('c5aa7c',.3)),
 'boyali_yesil': dict(tur='boyali',renk='4e5a30',koyu='1f2614',damar=.20,parlak=.10,kenar=('8f7a55',.55),kir=.55),
 'pirinc':       dict(tur='metal',renk='b98a3c',koyu='4c3214',acik='ffe09a',parlak=.75,leke=('5d6b45',.22)),
 'tunc':         dict(tur='metal',renk='94703a',koyu='2c1f0e',acik='f7dda0',parlak=.80,ayna=.85,leke=('4b4a30',.30)),
 'celik':        dict(tur='metal',renk='959a9d',koyu='26292d',acik='f2f6f8',parlak=.95,leke=('5b4431',.16)),
 'demir':        dict(tur='metal',renk='3b3b3c',koyu='141415',acik='8b8f92',parlak=.35,leke=('6b4529',.34)),
 'tas_cakmak':   dict(tur='metal',renk='6d665c',koyu='2b2824',acik='b9b2a4',parlak=.3,leke=('8d8474',.3)),
 'deri_siyah':   dict(tur='deri',renk='26221f',koyu='0b0a09',kenar=('6b5a48',.35),parlak=.38),
 'deri_kahve':   dict(tur='deri',renk='5b3a22',koyu='241409',kenar=('94683f',.4),parlak=.22),
 'kayis_beyaz':  dict(tur='kayis',renk='cfc7b2',koyu='71664f',kenar=('ece6d6',.35),parlak=.05,kir=.25),
 'ip':           dict(tur='kumas',renk='a08a62',koyu='4c3d26',iplik=.0025,parlak=0),
 'koyun_postu':  dict(tur='post',renk='7d766a',koyu='2f2b26',parlak=0),
 'su':           dict(tur='duz',renk='2b3331',koyu='0d1211',parlak=.5),
 'torba_bezi':   dict(tur='kumas',renk='b3a688',koyu='54492f',iplik=.0022,parlak=0),
 'demir_gulle':  dict(tur='metal',renk='333335',koyu='101011',acik='85888b',parlak=.30,leke=('6b4529',.25)),
 'delik':        dict(tur='duz',renk='080706',koyu='030303',parlak=0),
 'altin':        dict(tur='metal',renk='c4933e',koyu='5a3a12',acik='fff0b8',parlak=.95,ayna=.9,leke=('8a6a30',.12)),
 'mine':         dict(tur='duz',renk='f1ede2',koyu='b9b2a2',parlak=.35),
 'kagit':        dict(tur='kumas',renk='cdbb92',koyu='7d6844',iplik=.0012,parlak=0),
 'murekkep':     dict(tur='duz',renk='4a3524',koyu='2a1c12',parlak=0),
 'dere':         dict(tur='duz',renk='5f7f8c',koyu='3c5660',parlak=0),
 'boya_mavi':    dict(tur='duz',renk='2b4580',koyu='141f40',parlak=.2),
 'boya_kirmizi': dict(tur='duz',renk='a3302a',koyu='4a120f',parlak=.2),
 'kumas_mavi':   dict(tur='kumas',renk='27397a',koyu='121a3c',iplik=.0022,parlak=0),
 'kumas_beyaz':  dict(tur='kumas',renk='ddd8ca',koyu='8c8674',iplik=.0022,parlak=0),
 'kumas_kirmizi':dict(tur='kumas',renk='a82c30',koyu='541216',iplik=.0022,parlak=0),
 'mavi_celik':   dict(tur='metal',renk='26315e',koyu='0c1026',acik='8fa4e0',parlak=.8,leke=('3a3140',.10)),
}
ISIK=(-.35,.85,.40)
def boya(P,N,G,kenar,uzak,yakin,m,uv=None,zemin=0.,rng=0):
    """P yer (metre), N yuzey yonu, G damar yonu (nx3), kenar/uzak/yakin pisirme, m malzeme sozlugu -> nx3 dogrusal olmayan renk"""
    t=m['tur']; c=hx(m['renk']); k=hx(m['koyu']); n=len(P); g1=gur(P,.22,3); g2=gur(P,.035,3); g3=gur(P,.0045,2); en=np.clip((.985-kenar)/.22,0,1)
    boyuna=(P*G).sum(1,keepdims=True)*G; Q=(P-boyuna)+boyuna*.07; R=np.repeat(c[None],n,0)
    if t in('agac','boyali'):
        d=gur(Q+gur(P,.09,2)[:,None]*.012,.006,3); s=sirt(Q,.011,2); dm=.6*(d-.5)+.5*(s-.55)
        if t=='agac': R=R*(1+dm[:,None]*2.0*m['damar'])*(1+(g1[:,None]-.5)*.45)
        else:
            R=R*(1+(g1[:,None]-.5)*.38)*(1+dm[:,None]*m['damar']*1.5); soluk=smo(.55,.8,g1*.6+g2*.4); R=R*(1-soluk[:,None]*.25)+soluk[:,None]*.25*(c*1.35+.06)
    elif t=='metal':
        cz=gur(Q,.0016,2); R=R*(1+(g1[:,None]-.5)*.30)*(1+(cz[:,None]-.5)*(.10 if m.get('ayna') else .22)); lr,lg=m['leke']; l=smo(.52,.78,g2*.65+g1*.35+(1-uzak)*.25)*lg*2; R=R*(1-l[:,None])+hx(lr)*l[:,None]*(.8+.4*g3[:,None])
    elif t=='deri': R=R*(1+(g1[:,None]-.5)*.5)*(1+(g3[:,None]-.5)*.35); cr=smo(.84,.98,sirt(P,.016,2)); R=R*(1-.13*cr[:,None])
    elif t=='kayis': R=R*(1+(g1[:,None]-.5)*.22)*(1+(g2[:,None]-.5)*.16)*(1+(g3[:,None]-.5)*.10); cr=smo(.90,.99,sirt(P,.022,2)); R=R*(1-.018*cr[:,None])      # damar gorunmesin: beyaz kilin surulmus manda derisi puruzsuzdur
    elif t=='kumas': R=R*(1+(g1[:,None]-.5)*.3)*(1+(gur(P,m.get('iplik',.002),2)[:,None]-.5)*.6)
    elif t=='post': y=gur(P*[1,.35,1],.008,3); R=R*(.55+.9*y[:,None])*(1+(g1[:,None]-.5)*.4)
    # isik: ustten yumusak gun + tam golge rengi (el boyamasi)
    L=isikli(N,ISIK); go=np.clip(uzak,0,1)**.9; ya=np.clip(yakin,0,1); a=np.clip((.42+.62*L)*(.30+.70*go)*(.35+.65*ya),0,1.12)
    R=k*(1-np.clip(a,0,1))[:,None]*.55+R*a[:,None]
    if m.get('parlak'):
        H=np.array(ISIK)/np.linalg.norm(ISIK)+np.array([0,.25,.6]); H/=np.linalg.norm(H); sp=np.clip(N@H.astype(np.float32),0,1); ac=hx(m['acik']) if 'acik' in m else np.array([.9,.92,.95],np.float32)
        us=14 if t=='metal' else 22; f=(sp**us*.75+(smo(.25,.9,N[:,1])*.22 if t=='metal' else sp**4*.10))*m['parlak']*(.45+.9*g2)*go*ya; R=R+(ac-R)*np.clip(f,0,.85)[:,None]
        if m.get('ayna'): ay=np.interp(N[:,1]+(g2-.5)*.10,[-1,-.55,-.18,.02,.30,.62,.85,1],[.62,.80,.40,.52,.92,1.42,1.22,1.05]).astype(np.float32); R=R*(1+(ay-1)*m['ayna'])[:,None]      # yuvarlak metal: gok parlagi, koyu ufuk, yerden sicak yansima
        if t=='metal': ufuk=np.exp(-((N[:,1]+.12)/.13)**2)*.30*m['parlak']; R=R*(1-ufuk[:,None])
    if 'kenar' in m or t=='metal':
        kr,kg=m['kenar'] if 'kenar' in m else (m['acik'],.5*m['parlak']); w=en*smo(.25,.65,ya)*(.35+.9*smo(.38,.7,g2*.6+g3*.4))*kg*1.3; R=R+(hx(kr)*np.clip(.55+.5*a,0,1.1)[:,None]-R)*np.clip(w,0,.9)[:,None]
    return R
CAMUR=(hx('695640'),hx('3a2d20'))
def camur(R,P,N,m,guc,ya=1.,bnk=.85):      # guc 0..1 (nx): kuru acik ve islak koyu camur, benekli kenar
    g=gur(P,.05,4)*.6+gur(P,.009,3)*.4; w=smo(.62,.38,g+(.5-guc)*1.05); benek=smo(.80,.86,gur(P+3.1,.0062,2,.35))*smo(.02,.35,guc); w=np.clip(np.maximum(w*smo(0,.06,guc),benek*bnk),0,1)
    r=gur(P+9,.03,3)[:,None]; C=CAMUR[0]*r*1.25+CAMUR[1]*(1-r); C=C*(.62+.5*isikli(N,ISIK))[:,None]*(.5+.5*np.clip(ya,0,1))[:,None] if np.ndim(ya) else C*(.62+.5*isikli(N,ISIK))[:,None]
    return R*(1-w[:,None]*.93)+C*w[:,None]*.93
def damar_yonu(V,F,par):       # her parcanin en uzun ekseni (agac damari, firca izi)
    G=np.zeros((len(F),3),np.float32)
    for p in np.unique(par):
        f=par==p; Q=V[np.unique(F[f])]; Q=Q-Q.mean(0); w,e=np.linalg.eigh(Q.T@Q); G[f]=e[:,-1]
    return G
def oku(yol): z=np.load(yol,allow_pickle=False); return {k:z[k] for k in z.files}
def hazirla(z):
    en,boy=[int(x) for x in z['atlas']]; tid,bar=tara(z['UV'],z['F'],en,boy); on=tid>=0; t=tid[on]; b=bar[on]; F=z['F'][t]
    P=(z['V'][F]*b[...,None]).sum(1).astype(np.float32); N=(z['N'][F]*b[...,None]).sum(1); N=(N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)).astype(np.float32); G=damar_yonu(z['V'],z['F'],z['par'])[t]
    pis=z['pis'].astype(np.float32)[on]; return dict(on=on,tid=t,P=P,N=N,G=G,mal=z['mal'][t],par=z['par'][t],dug=z['dug'][t],kenar=pis[:,0],uzak=pis[:,1],yakin=pis[:,2],en=en,boy=boy)
def renklendir(z,h,ozel=None,tablo=None):
    R=np.zeros((len(h['P']),3),np.float32); tb=dict(MALZEME); tb.update(tablo or {})
    for i,ad in enumerate(z['mallar']):
        s=h['mal']==i
        if s.any():
            m=tb[str(ad)]; q=h['P'][s]; R[s]=boya(q,h['N'][s],h['G'][s],h['kenar'][s],h['uzak'][s],h['yakin'][s],m)
            if m.get('kir') and ozel is None: R[s]=camur(R[s],q,h['N'][s],m,np.clip(m['kir']*(.55+.0*q[:,1]),0,1)*smo(1.1,.0,q[:,1]) if q[:,1].max()>.5 else np.full(s.sum(),m['kir']*.25,np.float32),h['yakin'][s])
    for c in (z['camur'] if 'camur' in z else []):      # m.camur satirlari: 'dugum|yer|tam|yok|guc' (yukseklik, m) ya da 'dugum|teker|yok|tam|guc' (pivottan uzaklik, X ekseninde doner)
        d,t_,a,b,gc=str(c).split('|'); i=[str(x) for x in z['dugumler']].index(d); s=h['dug']==i; q=h['P'][s]; p=z['pivot'][i]; u=q[:,1] if t_=='yer' else np.hypot(q[:,1]-p[1],q[:,2]-p[2]); g=smo(float(b),float(a),u) if t_=='yer' else smo(float(a),float(b),u); R[s]=camur(R[s],q,h['N'][s],None,(g*float(gc)).astype(np.float32),h['yakin'][s])
    if ozel: R=ozel(R,h,z)
    im=np.zeros((h['boy'],h['en'],3),np.float32); im[h['on']]=np.clip(R,0,1); return (np.clip(tasir(im,h['on']),0,1)*255+.5).astype(np.uint8)
def jpg(im,kalite=92): o=io.BytesIO(); Image.fromarray(im).save(o,'JPEG',quality=kalite,subsampling=0); return o.getvalue()
def glb_yaz(yol,ad,z,im,koken=(0,0,0)):
    bin_=bytearray(); bv=[]; acs=[]; K=np.asarray(koken,float)
    def gor(b,hd=None):
        while len(bin_)%4: bin_.append(0)
        v={'buffer':0,'byteOffset':len(bin_),'byteLength':len(b)}
        if hd: v['target']=hd
        bv.append(v); bin_.extend(b); return len(bv)-1
    def ek(v,tip,ct,hd=None,mm=False):
        v=np.ascontiguousarray(v,{5126:np.float32,5123:np.uint16,5125:np.uint32}[ct]); a={'bufferView':gor(v.tobytes(),hd),'componentType':ct,'count':len(v),'type':tip}
        if mm: a['min']=v.min(0).tolist(); a['max']=v.max(0).tolist()
        acs.append(a); return len(acs)-1
    dug=[{'name':ad,'children':[]}]; mes=[]; D=[str(x) for x in z['dugumler']]; U=[str(x) for x in z['ustler']]; piv=z['pivot'].astype(float); no={}
    for i,d in enumerate(D):
        f=z['F'][z['dug']==i]
        if not len(f): continue
        u,ter=np.unique(f,return_inverse=True); p=piv[i]; ust=U[i]; pu=piv[D.index(ust)] if ust else K
        mes.append({'name':d,'primitives':[{'attributes':{'POSITION':ek(z['V'][u]-(p if i or ust else K),'VEC3',5126,34962,True),'NORMAL':ek(z['N'][u],'VEC3',5126,34962),'TEXCOORD_0':ek(z['UV'][u],'VEC2',5126,34962)},'indices':ek(ter.ravel(),'SCALAR',5123 if len(u)<65535 else 5125,34963),'material':0}]})
        n={'name':d,'mesh':len(mes)-1}; tr=(p-pu) if (i or ust) else np.zeros(3)
        if abs(tr).max()>1e-9: n['translation']=[float(x) for x in tr]
        dug.append(n); no[d]=len(dug)-1; (dug[no[ust]] if ust in no else dug[0]).setdefault('children',[]).append(no[d])
    c={'asset':{'generator':'donem1815/boya','version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':dug,'meshes':mes,'materials':[{'name':ad,'doubleSided':False,'pbrMetallicRoughness':{'roughnessFactor':.85,'metallicFactor':0,'baseColorTexture':{'index':0}}}],
       'textures':[{'source':0,'sampler':0}],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}],'images':[{'name':'Color','mimeType':'image/jpeg','bufferView':gor(jpg(im))}]}
    while len(bin_)%4: bin_.append(0)
    c['accessors']=acs; c['bufferViews']=bv; c['buffers']=[{'byteLength':len(bin_)}]; js=json.dumps(c,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(yol,'wb').write(b'glTF'+struct.pack('<II',2,20+len(js)+8+len(bin_))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bin_))+b'BIN\0'+bytes(bin_))
    V=z['V']-K; print(ad,'ucgen',len(z['F']),'dugum',[n['name'] for n in dug[1:]],'kutu',V.min(0).round(3),V.max(0).round(3),len(bin_)//1024,'KB')
if __name__=='__main__':
    z=oku(sys.argv[1]); ad=os.path.basename(sys.argv[2])[:-4]; h=hazirla(z); im=renklendir(z,h); Image.fromarray(im).save(sys.argv[2][:-4]+'_boya.jpg',quality=88)
    glb_yaz(sys.argv[2],ad,z,im,tuple(float(x) for x in sys.argv[3].split(',')) if len(sys.argv)>3 else (0,0,0))
