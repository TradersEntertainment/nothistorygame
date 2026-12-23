# desen3.py : büronun üçüncü tur dokuları -> buro/d/*.png (kitap sırtları, bakım levhası, ıstampa kapağı, kâğıt arkası, not kâğıdı ve büyüteç camı)
import sys; sys.argv = ["desen2.py","yok"]
exec(open("/root/is/blender/buro/desen2.py").read())
def sirtlar():
    """16 kitap/defter sırtı: 1024 x 512, her biri 64 px"""
    im = Image.new("RGB",(1024,512),(40,30,26)); d = ImageDraw.Draw(im); rn = random.Random(12); R_ = ["5a2220","26443a","6b4a24","2a3a56","7a3024","3a2a22","8a6a3a","20363a","6a2a30","4a5236","2c2a3c","7a5528","5c1c1e","30503f","403022","8a7446"]
    ET = ["DÜN","I","II","III","1453","ZABIT","1789","KAYIP","IV","1908","ÇAY","V","1923","SAAT","1977","VI"]
    for i in range(16):
        x = i*64; c = hx(R_[i]); d.rectangle([x,0,x+63,511],fill=c); [d.line([(x+j,0),(x+j,511)],fill=tuple(int(q*(0.62+0.52*math.sin(math.pi*(j+0.5)/64)**0.7)) for q in c)) for j in range(64)]
        A = (206,166,84)
        for y in ((36,44,150,158,360,368,470,478) if i%3 != 1 else (60,64,440,444)): d.line([(x+3,y),(x+60,y)],fill=A,width=3)
        q = Image.new("L",(190,52),0); dd = ImageDraw.Draw(q); f = F("title.ttf",40 if len(ET[i]) < 5 else 34); dd.text((95,26),ET[i],font=f,fill=255,anchor="mm"); q = q.rotate(90,expand=True)
        if i%4 == 2: d.rectangle([x+7,168,x+56,350],fill=(228,214,178)); im.paste(Image.new("RGB",q.size,(60,34,28)),(x+6,164),q)
        else: im.paste(Image.new("RGB",q.size,A),(x+6,164),q)
    eskit(im,0.10,0.18,61,0.04).save(O+"sirt.png")
def levhalar():
    def plaka(ad,t,w,h,zem,yz,boy,alt=None,ab=0.42):
        im = Image.new("RGB",(w,h),hx(zem)); d = ImageDraw.Draw(im); d.rounded_rectangle([9,9,w-10,h-10],12,outline=hx(yz),width=5); boy = next(b for b in range(boy,8,-1) if F("title.ttf",b).getlength(t) < w-64); d.text((w/2,h/2-(h*0.14 if alt else 0)+2),t,font=F("title.ttf",boy),fill=hx(yz),anchor="mm")
        if alt: d.text((w/2,h*0.74),alt,font=F(SERIF,int(boy*ab)),fill=hx(yz),anchor="mm")
        im.save(O+ad+".png")
    plaka("p_bakim","BAKIM KAPAĞI",640,176,"e9dcb4","3a1d14",74,"yalnız dün açılır",0.52); plaka("p_basinc","BASINÇ VAR",512,120,"8c1c20","f0dca0",70); plaka("p_istampa","ISTAMPA",512,300,"e4d3a2","7a1c20",104,"yalnız kırmızı",0.44)
    plaka("p_kutu1","1453 – 1977",512,200,"ece2c8","3a2a26",80,"eksiksiz",0.5); plaka("p_kutu2","ÖĞLE ARALARI",512,200,"ece2c8","6a1e22",64,"cilt 1 – 9",0.6)
    # daktilo kâğıdının arkası: yazı ışığa karşı ters ve soluk görünür
    im = Image.open(O+"kagit3.png").convert("RGB"); g = np.asarray(im.transpose(Image.FLIP_LEFT_RIGHT).convert("L").filter(ImageFilter.GaussianBlur(0.9))).astype(np.float32)/255; z_ = np.array(hx("efe6cd"),np.float32); k = np.clip((0.86-g)/0.42,0,1)*0.74; A = z_*(1-k[...,None])+np.array((62,50,52),np.float32)*k[...,None]; eskit(Image.fromarray(A.astype(np.uint8)),0.10,0.12,33,0.10).save(O+"kagit3a.png")
def not_():
    """büyütecin altındaki pusula: 148 x 105 mm; mercek aynı kâğıdı 2,1 kat iri gösterir"""
    S = 10; w,h = 148*S,105*S; im = Image.new("RGB",(w,h),hx("eadfbe")); d = ImageDraw.Draw(im); d.text((w/2,120),"PUSULA",font=F("title.ttf",110),fill=(140,32,34),anchor="mm"); d.line([90,196,w-90,196],fill=(80,64,58),width=8)
    for i,t in enumerate(("Saat 14'teki toplantı","saat 13'e alınmıştır.","Toplantı bitmiştir.","","                    N. Z.")): daktilo_yaz(d,96,270+i*142,[t],88,tohum=70+i)
    im = eskit(im,0.10,0.12,34,0.08); im.save(O+"not.png")
    # mercek: merkez (cx,cy) mm, 0,0 sol üst; çap 81 mm
    N = 768; cx,cy = 84.,58.; y,x = np.mgrid[0:N,0:N].astype(np.float32); u = (x+0.5)/N*2-1; v = (y+0.5)/N*2-1; r = np.sqrt(u*u+v*v); k = (1/2.1)*(1+0.34*np.clip(r,0,1.05)**4); A = np.asarray(im).astype(np.float32); px = (cx+u*40.5*k)*S; py = (cy+v*40.5*k)*S
    L = np.stack([map_coordinates(A[...,i],[py,px],order=1,mode='nearest') for i in range(3)],-1)/255; L *= (1-0.62*np.clip((r-0.80)/0.20,0,1)**1.6)[...,None]*np.array([0.84,0.88,0.87])
    par = np.exp(-((r-0.74)/0.055)**2)*np.exp(-((np.arctan2(v,u)+2.25)/0.42)**2)*0.80+np.exp(-((r-0.80)/0.035)**2)*np.exp(-((np.arctan2(v,u)-0.90)/0.30)**2)*0.35; L = L*(1-par[...,None])+np.array([1.0,0.97,0.90])*par[...,None]; Image.fromarray((np.clip(L,0,1)*255).astype(np.uint8)).save(O+"mercek.png")
def kat_izi(im, dik, yat, g=0.16):
    """katlanıp açılmış afiş: kat yerinde ince açık çizgi, iki yanında geniş gölge ve ışık"""
    A = np.asarray(im.convert("RGB")).astype(np.float32); h,w = A.shape[:2]; k = np.ones((h,w),np.float32)
    for ek,L,n in ((1,dik,w),(0,yat,h)):
        x = np.arange(n,dtype=np.float32)
        for q in L: d = (x-q*n)/n; p = 1+g*0.55*np.clip(1-np.abs(d+0.030)/0.030,0,1)-g*np.clip(1-np.abs(d-0.022)/0.022,0,1)+g*1.3*np.exp(-(d*n/2.2)**2); k *= p[None,:] if ek else p[:,None]
    return Image.fromarray(np.clip(A*k[...,None],0,255).astype(np.uint8))
def sema2():
    w,h = 1600,1060; im = Image.new("RGB",(w,h),hx("e6d9b6")); d = ImageDraw.Draw(im); S = (52,40,36); d.rectangle([26,26,w-27,h-27],outline=S,width=8); d.rectangle([42,42,w-43,h-43],outline=(150,40,38),width=3); d.text((w/2,112),"ZAMAN BÜROSU",font=F("title.ttf",104),fill=(140,32,34),anchor="mm"); d.text((w/2,200),"TEŞKİLÂT ŞEMASI",font=F("title.ttf",62),fill=S,anchor="mm")
    def k(x,y,t,b,hh,c="f3ead0"):
        d.rounded_rectangle([x-b/2+8,y-hh/2+8,x+b/2+8,y+hh/2+8],12,fill=(196,178,138)); d.rounded_rectangle([x-b/2,y-hh/2,x+b/2,y+hh/2],12,fill=hx(c),outline=S,width=7); by = 58
        while max(F("title.ttf",by).getlength(q) for q in t) > b-34: by -= 1
        [d.text((x,y+(i-(len(t)-1)/2)*by*1.02),q,font=F("title.ttf",by),fill=S,anchor="mm") for i,q in enumerate(t)]
    L = lambda *p: d.line(p,fill=S,width=8); X = (240,613,987,1360)
    L((800,300),(800,590)); L((X[0],590),(X[3],590)); [L((x,590),(x,880)) for x in X]
    k(800,316,["KURUCU"],420,112,"d9b25a"); k(800,466,["GENEL MÜDÜRLÜK"],620,108); [k(x,690,t,326,136,c) for x,t,c in zip(X,(["TASHİH"],["DENETİM"],["ARŞİV"],["EVRAK","KAPSÜL"]),("c9d6b8","e2b59a","b9cdd2","dcc48c"))]; [k(x,872,t,326,112) for x,t in zip(X,(["DÜN"],["BUGÜN"],["KAYIP"],["YARIN"]))]
    for i in range(28): x = 1350-i*40; d.line([(x,972),(x-24,972)],fill=(150,40,38),width=9)
    d.line([(X[0],934),(X[0],976)],fill=(150,40,38),width=9); d.polygon([(X[0],930),(X[0]-18,960),(X[0]+18,960)],fill=(150,40,38)); d.line([(1360,930),(1360,976)],fill=(150,40,38),width=9); kat_izi(eskit(im,0.16,0.42,31,0.20).filter(ImageFilter.GaussianBlur(0.7)),(0.25,0.5,0.75),(0.5,)).save(O+"sema.png")
def hali_sakin():
    """halı kareyi bastırmasın: doygunluk ve karşıtlık dörtte bir iner, yürünen yerler hafif solar (hali_ham.png: desen.py çıktısı)"""
    from scipy.ndimage import zoom
    a = np.asarray(Image.open(B_K+"hali_ham.png").convert("RGB")).astype(np.float32); h,w = a.shape[:2]; L = (a*[0.3,0.59,0.11]).sum(-1,keepdims=True); a = np.asarray(Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32); L = (a*[0.3,0.59,0.11]).sum(-1,keepdims=True); b = L+(a-L)*0.60; m = b.reshape(-1,3).mean(0); b = m+(b-m)*0.64+2;      # ipliğin ince gürültüsü alındı: boyanmış gibi, büyük lekeli (ara kör tur 2)
    Lb = (b*[0.3,0.59,0.11]).sum(-1,keepdims=True); k_ = np.clip((Lb-92)/50,0,1); b = b*(1-0.43*k_*k_*(3-2*k_))      # beyaz çiçek ve sular üçte bir koyu (ek 6)
    r = np.random.default_rng(4); n = sum(zoom(r.random((k,int(k*1.42)+1)),(h/k,w/(int(k*1.42)+1)),order=1)[:h,:w]*g for k,g in ((4,0.55),(11,0.35),(37,0.10))); n = (n-n.mean())/n.std(); b = b*(1+0.085*n[...,None]); X_ = (np.arange(w)/w-0.5)*3.4; Z_ = np.arange(h)/h; yol = np.exp(-((X_[None,:]-0.30*np.sin(Z_[:,None]*2.4+0.6))/0.40)**2)*(0.75+0.25*np.clip(n,-1.5,1.5)); L2 = (b*[0.3,0.59,0.11]).sum(-1,keepdims=True); as_ = np.clip(yol,0,1)[...,None]*0.34; b = b*(1-as_)+(L2*0.55+np.array([112,86,68])*0.55)*as_; b = b+(np.array([150,120,92])-b)*np.clip(0.05+0.05*n[...,None],0,0.2)
    # tur 4: masa, halı ve perde aynı kızıl ailedeydi. Lacivert petrole, kırmızı soluk şaraba döner; çiçekler kısılır (sıcak ışıkta masa halıdan ayrılsın)
    hm_ = np.asarray(Image.open(B_K+"hali_ham.png").convert("RGB").filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32); mv = np.clip((hm_[...,2]-hm_[...,0])/46,0,1)[...,None]; kr = np.clip((hm_[...,0]-1.9*np.maximum(hm_[...,1],hm_[...,2]))/26,0,1)[...,None]
    s_ = b.mean(-1,keepdims=True); b = s_+(b-s_)*0.9; b = b*(1-0.22*np.clip((s_-84)/50,0,1)); L3 = b.mean(-1,keepdims=True); g_ = lambda k: L3/max(1e-3,float((L3*k).sum()/k.sum())); b = b*(1-mv)+np.array([30,54,64])*(0.35+0.65*g_(mv))*mv; b = b*(1-kr)+np.array([74,40,46])*(0.35+0.65*g_(kr))*kr
    s_ = b.mean(-1,keepdims=True); b = b*(1-0.20*np.clip((s_-62)/45,0,1)); m = b.reshape(-1,3).mean(0); b = m+(b-m)*0.88      # tur 6: desen masanın önüne geçmesin
    Image.fromarray(np.clip(b,0,255).astype(np.uint8)).save(B_K+"hali.png")
B_K = "/root/is/blender/buro/"
def parke_iz():
    """kapıdan masaya, panoya ve pencereye yürünen yollar: cila gitmiş, renk açılmış ve solmuş; arada kalan yer koyu (parke_ham.png: desen2.py)"""
    from scipy.ndimage import zoom
    a = np.asarray(Image.open(O+"parke_ham.png").convert("RGB")).astype(np.float32); h,w = a.shape[:2]; k_ = 8; X = (np.arange(w//k_)+0.5)*k_/w*6.14-3.07; Z = (np.arange(h//k_)+0.5)*k_/h*6.14-0.12; X,Z = np.meshgrid(X,Z); T = np.zeros_like(X); r = np.random.default_rng(9)
    n = sum(zoom(r.random((q,q)),(X.shape[0]/q,X.shape[1]/q),order=1)[:X.shape[0],:X.shape[1]]*g for q,g in ((5,0.5),(13,0.3),(41,0.2))); n = (n-n.mean())/n.std()
    for yol,en in (([(0,-0.1),(0.0,0.9),(-0.05,1.7)],0.46),([(-0.1,0.7),(-1.2,1.2),(-2.05,2.2),(-2.15,3.7),(-1.75,4.9),(-0.6,5.4)],0.38),([(0.2,0.8),(1.5,1.1),(2.0,1.9),(2.0,3.4)],0.34)):
        for (x0,z0),(x1,z1) in zip(yol,yol[1:]):
            dx,dz = x1-x0,z1-z0; t = np.clip(((X-x0)*dx+(Z-z0)*dz)/(dx*dx+dz*dz),0,1); T = np.maximum(T,np.exp(-(np.hypot(X-x0-t*dx,Z-z0-t*dz)/(en*(1+0.30*n)))**2))
    T = np.asarray(Image.fromarray((np.clip(T*(0.85+0.15*n),0,1)*255).astype(np.uint8)).resize((w,h),Image.BICUBIC)).astype(np.float32)[...,None]/255; L = (a*[0.3,0.59,0.11]).sum(-1,keepdims=True)
    b = a*(0.90+0.03*np.asarray(Image.fromarray(np.clip(n*40+128,0,255).astype(np.uint8)).resize((w,h),Image.BICUBIC)).astype(np.float32)[...,None]/64); b = b*(1-T)+(L+(a-L)*0.82)*1.10*T; Image.fromarray(np.clip(b,0,255).astype(np.uint8)).save(O+"parke_renk.png")
    p = O+"parke_puruz_ham.png"
    if not os.path.exists(p): Image.open(O+"parke_puruz.png").save(p)
    q = np.asarray(Image.open(p).convert("L")).astype(np.float32); T2 = np.asarray(Image.fromarray((T[...,0]*255).astype(np.uint8)).resize(q.shape[::-1],Image.BICUBIC)).astype(np.float32)/255; Image.fromarray(np.clip(q*(1-0.18*(1-T2))+T2*46,0,255).astype(np.uint8)).save(O+"parke_puruz.png")
hali_sakin(); parke_iz(); sirtlar(); levhalar(); not_(); sema2(); print("DESEN3")
