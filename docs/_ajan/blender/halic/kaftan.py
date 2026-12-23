"""kaftan.py [oyun kökü] [önizleme.png] : surun okçusu tek modelden çoğalıyor, üçü yan yana aynı kahverengi kaftanla duruyordu.
Modelin dokusundan üç kaftan yapar (toprak, koyu yeşil, soluk mavi). Yüz, ok kesesi, kemer ve şalvar DEĞİŞMEZ; el, çizme ve kürk şerit
sıcak güneşte aynı doygun turuncuya düşüyordu: el tene, çizme koyu kahveye, şerit ağarmış yüne çekilir:
maske modelin kendi üçgenlerinden, bedendeki yerine göre çıkar. Model dosyasına yazılmaz."""
import json,struct,numpy as np,colorsys,sys
from PIL import Image,ImageDraw,ImageFilter
K=sys.argv[1] if len(sys.argv)>1 else "."
b=open(K+"/assets/models/g/kadro/biz_okcu.glb","rb").read()
n=struct.unpack("<I",b[12:16])[0]; j=json.loads(b[20:20+n]); bi=b[20+n+8:]
CT={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}; NC={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
def acc(i):
    a=j["accessors"][i]; v=j["bufferViews"][a["bufferView"]]; o=v.get("byteOffset",0)+a.get("byteOffset",0); c=NC[a["type"]]; t=CT[a["componentType"]]
    st=v.get("byteStride",0) or c*np.dtype(t).itemsize
    r=np.lib.stride_tricks.as_strided(np.frombuffer(bi,np.uint8,offset=o,count=st*(a["count"]-1)+c*np.dtype(t).itemsize).copy(),(a["count"],c*np.dtype(t).itemsize),(st,1)).copy()
    x=r.view(t).reshape(a["count"],c).astype(np.float64)
    return x/np.iinfo(t).max if a.get("normalized") else x
p=j["meshes"][0]["primitives"][0]; A=p["attributes"]
P=acc(A["POSITION"]); UV=acc(A["TEXCOORD_0"]); T=acc(p["indices"]).astype(int).reshape(-1,3); J=acc(A["JOINTS_0"]).astype(int); W=acc(A["WEIGHTS_0"])
ad=[j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
bas=np.array(ad)[J[np.arange(len(J)),W.argmax(1)]]
im=Image.open(K+"/assets/models/g/kadro/biz_okcu_Color_6da2ddcd-37b6-4548-afd5-28c922edecd9.jpg").convert("RGB"); I=np.asarray(im).astype(float)/255
H=I.shape[0]
c=I[np.clip((UV[:,1]*H).astype(int),0,H-1),np.clip((UV[:,0]*H).astype(int),0,H-1)]
def ciz(col,yon,B=760):
    # yon: 0 +x'ten, 1 -x'ten, 2 yandan(+z), 3 -z
    ax={0:(2,-1,0,1),1:(2,1,0,-1),2:(0,1,2,1),3:(0,-1,2,-1)}[yon]
    X=(P[:,ax[0]]*ax[1])*B*0.95+B*0.5; Y=B*0.98-P[:,1]*B*0.95; D=P[:,ax[2]]*ax[3]
    im=Image.new("RGB",(B,B),(120,150,180)); d=ImageDraw.Draw(im)
    f=T[np.argsort(D[T].mean(1))]
    e1=P[f[:,1]]-P[f[:,0]]; e2=P[f[:,2]]-P[f[:,0]]; N=np.cross(e1,e2); N/=np.linalg.norm(N,axis=1)[:,None]+1e-9
    L=0.65+0.35*np.abs(N[:,1]*0.5+N[:,ax[2]]*ax[3]*0.8)
    for t,l in zip(f,L):
        k=np.clip(col[t].mean(0)*l*2.0,0,1)*255
        d.polygon([(X[i],Y[i]) for i in t],fill=tuple(int(v) for v in k))
    return im

Q=P[T].mean(1); cy=c[T].mean(1); par=cy.max(1); doy=(cy.max(1)-cy.min(1))/np.maximum(cy.max(1),1e-3)
ten=(par>0.46)&(doy>0.38)
govde=(Q[:,1]>0.395)&(Q[:,1]<0.818)&~((Q[:,0]<-0.049)&(Q[:,1]>0.515))&~(np.abs(Q[:,2])>0.268)&~((Q[:,1]>0.549)&(Q[:,1]<0.583))
salvar=(Q[:,1]<0.47)&(cy[:,2]>cy[:,0]*0.80)
kaftan=govde&~salvar&(Q[:,1]<0.80)
kulah=(Q[:,1]>0.904)&(np.abs(Q[:,2])<0.09)&(Q[:,0]>-0.09)&~ten&(par>0.17)
def maske(sec):
    m=Image.new("L",(H*2,H*2),0); d=ImageDraw.Draw(m)
    for t in T[sec]: d.polygon([(UV[i,0]*H*2,UV[i,1]*H*2) for i in t],fill=255,outline=255)
    return np.asarray(m.filter(ImageFilter.MaxFilter(3)).resize((H,H),Image.BOX)).astype(float)/255
elk=np.array(['Hand' in x or 'Finger' in x or 'Thumb' in x for x in bas])[T].mean(1)>0.5
Me=maske(elk&ten); Mc=maske(Q[:,1]<0.235); Ms=maske(((Q[:,1]>0.905)&(np.hypot(Q[:,0],Q[:,2])>0.052)&(par>0.30)&~kulah)|((Q[:,1]>0.880)&(Q[:,1]<0.945)&(Q[:,0]<0.02)&(np.abs(Q[:,2])<0.10)&(par>0.20)&(doy>0.35)))
Mk,Mh=maske(kaftan),maske(kulah)
Y=(I*[0.30,0.59,0.11]).sum(2); kenar=np.clip((I.max(2)-0.42)/0.16,0,1)      # açık şerit (harç) kalır
def boya(hk,hh):
    r=I.copy()
    for M,h,u in ((Mk*(1-0.85*kenar),hk,1.0),(Mh,hh,1.0)):
        if h is None: continue
        ort=(Y*M).sum()/M.sum(); n=np.array(h)[None,None]*((Y/ort)**u)[...,None]
        r=r*(1-M[...,None])+np.clip(n,0,1)*M[...,None]
    y=(r*[0.30,0.59,0.11]).sum(2)[...,None]
    r=r*(1-Me[...,None])+np.clip((y+(r-y)*0.80)*[0.97,1.0,1.10],0,1)*Me[...,None]
    r=r*(1-Mc[...,None])+np.clip((y+(r-y)*0.55)*0.72,0,1)*Mc[...,None]
    s=Ms[...,None]; r=r*(1-s)+np.clip((y+(r-y)*0.34)*1.15,0,1)*s
    k=(np.maximum(Mk,0)*kenar)[...,None]; y=(r*[0.30,0.59,0.11]).sum(2)[...,None]; r=r*(1-k)+(y+(r-y)*0.45)*0.9*k
    return r
RENK={"toprak":((0.185,0.140,0.105),(0.25,0.21,0.17)),"yesil":((0.122,0.140,0.092),(0.20,0.145,0.105)),"mavi":((0.195,0.222,0.250),(0.33,0.31,0.27))}
if __name__=="__main__":
    W=Image.new("RGB",(2280,1520))
    for n,(ad,(hk,hh)) in enumerate(RENK.items()):
        r=boya(hk,hh); Image.fromarray((r*255+0.5).astype(np.uint8)).save(K+"/assets/models/g/halic/ordu/okcu_%s.webp"%ad,quality=86,method=6)
        c2=r[np.clip((UV[:,1]*H).astype(int),0,H-1),np.clip((UV[:,0]*H).astype(int),0,H-1)]
        for y in range(2): W.paste(ciz(c2,y),(n*760,y*760))
    if len(sys.argv)>2: W.save(sys.argv[2])
