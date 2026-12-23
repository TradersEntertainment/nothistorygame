# gok.py <hedef dizin> : pencerenin arkası. bulut.py'nin üç boyutlu bulutlarından iki doku kurar (elde yazılmış yerleşim, hazır görsel yok):
#   pencere_gok.jpg  4096x1126 : gök resmi, x -2..2, y -0,35..0,75 (gölgelendiricinin gök koordinatı), yanları birbirine eklenir
#   pencere_deniz.png 2048x640 : bulut denizi şeridi (RGBA), yanları eklenir; adaların altında ve uzakta iki kademede kullanılır
import sys, numpy as np, random; from PIL import Image; from scipy.ndimage import gaussian_filter as G, map_coordinates
O = "/root/is/blender/buro/out/"; H = sys.argv[1]
def oku(i):
    import OpenImageIO as oi
    b = oi.ImageBuf(O+f"bulut_{i}.png"); a = b.get_pixels(oi.FLOAT); return np.clip(a,0,1)
try: import OpenImageIO; B = [oku(i) for i in range(8)]
except ImportError: B = [np.asarray(Image.open(O+f"bulut_{i}.png").convert("RGBA")).astype(np.float32)/255 for i in range(8)]
def kirp(a):
    y, x = np.nonzero(a[...,3] > .02); return a[y.min():y.max()+1,x.min():x.max()+1]
B = [kirp(b) for b in B]
for b in B: k = b[...,:3].mean(-1,keepdims=True); b[...,:3] = np.clip(b[...,:3]*(0.52+0.50*k)*np.array([1.0,.86,.84])+np.clip(k-.62,0,1)*np.array([.20,.07,-.12]),0,1)      # gün batımı: gölge mora iner, güneş gören yüz şeftali
hx = lambda h: np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],np.float32); ss = lambda p,q,v: (lambda t: t*t*(3-2*t))(np.clip((v-p)/(q-p),0,1))
def gren(L, v):      # duraklı geçiş (sRGB'de boya gibi)
    k = [q for q,_ in L]; C = np.stack([hx(c) for _,c in L]); return np.stack([np.interp(v,k,C[:,i]) for i in range(3)],-1).astype(np.float32)
def koy(T, b, x, y, en, ayna=False, sis=0., sisr=None, alt=0.35, guc=1.0, boya=None):
    """b bulutunu tabanı (x, y) pikselinde ortalı, en piksel genişlikte T'ye (h,w,3|4) yapıştırır; yanlardan sarar. alt: tabanın sise karışan payı"""
    k = en/b.shape[1]; hh = max(2,int(b.shape[0]*k)); im = Image.fromarray((b*255+.5).astype(np.uint8),"RGBA").resize((int(en),hh),Image.LANCZOS); s = np.asarray(im).astype(np.float32)/255; s = s[:,::-1] if ayna else s
    c, a = s[...,:3].copy(), G(s[...,3],0.7)*guc; v = 1-np.arange(hh)/max(1,hh-1); a = a*ss(0.,alt,v+0.10*np.sin(np.arange(s.shape[1])/s.shape[1]*23.)[None,:].T.T[0][None,:].repeat(1,0).mean()) [:,None]
    if boya is not None: c = boya(c)
    if sis > 0: q = np.clip(sis+0.55*(1-ss(0.,0.75,v)),0,1)[:,None,None]; c = c*(1-q)+np.asarray(sisr,np.float32)*q
    w = T.shape[1]; X = (np.arange(int(en))+int(x-en/2)) % w; Y = np.arange(hh)+int(y)-hh; ok = (Y >= 0) & (Y < T.shape[0]); a_ = a[ok][...,None]; P = T[Y[ok]][:,X]
    if T.shape[2] == 4: ya = a_+P[...,3:]*(1-a_); R = np.concatenate([(c[ok]*a_+P[...,:3]*P[...,3:]*(1-a_))/np.maximum(ya,1e-4),ya],-1)
    else: R = P*(1-a_)+c[ok]*a_
    T[np.ix_(Y[ok],X)] = R
def gurultu(h, w, L, t):      # yanları eklenen yumuşak gürültü. L: (dikey göz, yatay göz, pay)
    r = np.random.default_rng(t); s = 0
    for a,b,p in L: g = r.standard_normal((a+4,b)); g = np.concatenate([g[:,-4:],g,g[:,:4]],1); s = s+map_coordinates(g,np.meshgrid(np.arange(h)*a/h+2,np.arange(w)*b/w+4,indexing="ij"),order=3,mode="nearest")*p
    return s
# ------------------------------------------------------------------ gök
w, h = 4096, 1126; px = w/4.; X = (np.arange(w)+.5)/px-2; Y = 0.75-(np.arange(h)+.5)/px; X, Y = np.meshgrid(X.astype(np.float32),Y.astype(np.float32)); gx, gy = 0.60, 0.034      # güneş
GR = [(-.35,"6a3a63"),(-.12,"c8646a"),(-.02,"ff9c5a"),(.06,"fc8a50"),(.145,"ec6c56"),(.225,"b85272"),(.33,"6c3c8c"),(.46,"372775"),(.75,"191548")]
T = gren(GR,Y+0.012*gurultu(h,w,((5,9,1.),),2)); uz = np.hypot((X-gx)*0.62,Y-gy); hal = np.exp(-uz/0.10)*0.70+np.exp(-uz/0.34)*0.26
f = lambda d: 1-(1-T)*(1-hx("ffb85e")*d[...,None]); T = f(np.clip(hal,0,1)); g = ss(.0480,.0462,np.hypot(X-gx,Y-gy)); T = T*(1-g[...,None])+hx("fff2c8")*g[...,None]
# ince yüksek bulutlar: rüzgârla taranmış, altı mercan
c = gurultu(h,w,((14,10,1.),(38,22,.55),(110,52,.28)),7); e = gurultu(h,w,((4,7,1.),),9); si = ss(.55,2.1,c+0.55*e)*ss(.16,.26,Y)*ss(.66,.46,Y); T = T*(1-si[...,None]*.62)+(gren([(.16,"ffa878"),(.32,"f2849a"),(.55,"a568c0")],Y))*si[...,None]*.62
r = np.random.default_rng(12)      # yıldızlar: az, üç boy
for _ in range(620):
    x_, y_ = r.integers(3,w-3), int(r.uniform(0,(0.75-.24)*px)); k = ss(.24,.52,0.75-y_/px)*r.uniform(.25,1.)**2; b_ = r.choice([.7,1.0,1.7],p=[.6,.33,.07]); q = 5; yy, xx = np.mgrid[-q:q+1,-q:q+1]; m = np.exp(-(xx*xx+yy*yy)/(2*b_*b_))*k; T[max(0,y_-q):y_+q+1,(np.arange(-q,q+1)+x_)%w] += (m[...,None]*np.array([1.,.94,.86]))[max(0,q-y_):]
# saatin ayı: bulutların arasından doğan kadran
from PIL import ImageDraw, ImageFont
R = 0.082; mx, my = -.500, .150; S = 4; D = int(R*2*px*S); im = Image.new("L",(D,D),0); d = ImageDraw.Draw(im); F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",int(D*.088)); o = D/2
for q,k in ((.985,.012),(.72,.005)): d.ellipse([o-o*q,o-o*q,o+o*q,o+o*q],outline=255,width=int(D*k))
for i,m in enumerate("XII I II III IV V VI VII VIII IX X XI".split()):
    k = Image.new("L",(int(D*.3),int(D*.14)),0); ImageDraw.Draw(k).text((k.width/2,k.height/2),m,255,font=F,anchor="mm"); k = k.rotate(-i*30,resample=Image.BICUBIC,expand=True); t = np.pi/2-np.pi/6*i; im.paste(255,(int(o+.845*o*np.cos(t)-k.width/2),int(o-.845*o*np.sin(t)-k.height/2)),k)
im = np.asarray(im.resize((D//S,D//S),Image.LANCZOS)).astype(np.float32)/255; n = D//S; y0, x0 = int((0.75-my-R)*px), int((mx-R+2)*px); q = np.hypot(*(np.mgrid[0:n,0:n]-n/2+.5))/(n/2); dk = ss(1.0,.985,q); g2 = np.mgrid[0:n,0:n]; yz = hx("ffd39c")*(0.70+0.24*(g2[1]/n)[...,None])*(1-.05*np.clip(gurultu(n,n,((5,5,1.),(12,12,.5)),4),-1,2)[...,None]); P = T[y0:y0+n,x0:x0+n]; yz = yz*(1-im[...,None]*.62)+hx("7a4a8c")*im[...,None]*.62
hl = np.exp(-np.maximum(np.hypot(X-mx,Y-my)-R,0)/.055)*.24; T = 1-(1-T)*(1-hx("ffc9a0")*hl[...,None]); T[y0:y0+n,x0:x0+n] = T[y0:y0+n,x0:x0+n]*(1-dk[...,None]*.90)+yz*dk[...,None]*.90
yer = lambda x,y: ((x+2)*px,(0.75-y)*px); rr = random.Random(5)
def yon(x): d = (x-gx+2)%4-2; return d > 0      # güneşin sağındaki bulut soldan aydınlanır
ufuk = lambda x: hx("ffb27c")*np.exp(-abs(x-gx)/.9)+hx("ec7c74")*(1-np.exp(-abs(x-gx)/.9))
for i in range(30):      # en uzak: ufukta ince sıra
    x = -2+4*(i+rr.uniform(-.4,.4))/30; b = rr.choice((2,3,4,5,6)); koy(T,B[b],*yer(x,-.030+rr.uniform(-.006,.012)),px*rr.uniform(.16,.34),yon(x),.62,ufuk(x),.5,.9)
for x,y,b,e in ((-1.70,.000,1,.62),(-.86,.012,0,.60),(-1.25,-.02,4,.50),(1.42,.006,7,.70),(1.86,-.01,2,.52),(1.04,-.015,3,.46),(-.47,-.008,2,.38),(-.28,-.030,4,.30),(.80,-.030,6,.40),(.14,-.004,1,.46),(.40,-.040,5,.34)): koy(T,B[b],*yer(x,y-.02),px*e,yon(x),.20 if e > .55 else .34,ufuk(x),.42)
for x,y,b,e in ((-1.02,.245,5,.26),(1.08,.285,6,.30),(.78,.205,5,.22),(-1.55,.300,6,.32),(1.66,.33,5,.24),(-.20,.24,6,.26)): koy(T,B[b],*yer(x,y),px*e,yon(x),.30,hx("c06a94"),.55,.75)      # yüksekte yassı küçükler
a = ss(-.075,-.02,Y)[...,None]; T = T*a+(gren([(-.35,"6a3a63"),(-.14,"b45a6c"),(-.03,"f59a74")],Y)*.985+.015)*(1-a)
T = 1-(1-T)*(1-hx("ffb465")*(np.exp(-uz/0.18)*.26)[...,None])      # güneşin parlaması bulutların önünde de kalır
Image.fromarray((np.clip(T+(np.random.default_rng(1).random(T.shape)-.5)/255,0,1)*255+.5).astype(np.uint8)).save(H+"/pencere_gok.jpg",quality=94,subsampling=0)
# ------------------------------------------------------------------ bulut denizi
w, h = 2048, 640; T = np.zeros((h,w,4),np.float32); rr = random.Random(9)
for kat,(ty,e0,e1,n,sis,sr) in enumerate(((330,300,520,11,.42,"ee9078"),(420,380,640,10,.24,"d47880"),(520,460,820,9,.10,"9a5a80"),(650,620,980,7,.0,"6a4274"))):
    for i in range(n): x = w*(i+rr.uniform(-.35,.35))/n; koy(T,B[rr.choice((2,3,4,5,6,3,4))],x,ty+rr.uniform(-22,22),rr.uniform(e0,e1),False,sis,hx(sr),.30)
    v = np.arange(h)[:,None]; d = ss(ty-60,ty+30,v)[...,None]*np.ones((1,w,1)); c = gren([(330,"e88c78"),(430,"b8667a"),(540,"7e4a78"),(640,"54356a")],v*np.ones((1,w))); ya = d+T[...,3:]*(1-d)*1.0; al = d*.80      # aralar pusla dolu
    C = (T[...,:3]*T[...,3:]*(1-al*(1-T[...,3:]))+c*al*(1-T[...,3:]))/np.maximum(T[...,3:]*(1-al*(1-T[...,3:]))+al*(1-T[...,3:]),1e-4); T = np.concatenate([C,T[...,3:]+(1-T[...,3:])*d],-1)
rgb = T[...,:3]; bos = T[...,3] < .02; from scipy.ndimage import distance_transform_edt as edt; ix = edt(bos,return_distances=False,return_indices=True); rgb = rgb[ix[0],ix[1]]
Image.fromarray((np.clip(np.dstack([rgb,T[...,3]]),0,1)*255+.5).astype(np.uint8),"RGBA").save(H+"/pencere_deniz.png",optimize=True); print("GOK")
