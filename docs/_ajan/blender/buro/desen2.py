# desen2.py [parke|yazi] : büronun ikinci tur dokuları -> buro/d/*.png (parke haritaları, daktilo sayfaları, takvim, saat, pano notları, şema, plakalar)
import sys, math, random, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
from scipy.ndimage import gaussian_filter, map_coordinates
O = "/root/is/blender/buro/d/"; YF = "/root/is/w19/kapi/cevA/assets/fonts/"; MONO = "/usr/share/fonts/truetype/freefont/FreeMonoBold.ttf"; EL = "/usr/share/fonts/truetype/freefont/FreeSerifBoldItalic.ttf"; SERIF = "/usr/share/fonts/truetype/freefont/FreeSerifBold.ttf"
F = lambda ad, b: ImageFont.truetype(ad if "/" in ad else YF+ad, b)
hx = lambda h: tuple(int(h[i:i+2],16) for i in (0,2,4))
def parke(N=4096, x0=-3.07, z0=-0.12, B=6.14, w=0.058, n=7):
    """balıksırtı: her piksel için çıta kimliği ve çıta içi konum; düz, dar çıtalar, ince derz, sürekli cila"""
    rg = np.random.default_rng(1453); y, x = np.mgrid[0:N,0:N].astype(np.float32); X = x0+(x+0.5)/N*B; Z = z0+(y+0.5)/N*B; s2 = math.sqrt(0.5); p = (X+Z)*s2+20.; q = (Z-X)*s2+20.; del x, y, X, Z
    c = np.floor(p/w).astype(np.int32); r = np.floor(q/w).astype(np.int32); k = np.mod(c-r, 2*n); yat = k < n; fp = p/w-c; fq = q/w-r
    s = np.where(yat, k+fp, 2*n-1-k+fq)*w; t = np.where(yat, fq, fp)*w; m = np.floor_divide(c-r, 2*n); kim = np.where(yat, r*7919+m*104729, c*15485+m*32452+555)%65521; del c, r, k, fp, fq, m, p, q
    L = n*w; T = rg.random((4,65521)).astype(np.float32); e = np.minimum(np.minimum(t, w-t), np.minimum(s, L-s)); r0, r1, r2, r3 = (T[i][kim] for i in range(4))
    def dok(gx, gy, boy=1024):
        g = gaussian_filter(rg.standard_normal((boy,boy)).astype(np.float32),(gy,gx),mode='wrap'); return (g-g.mean())/g.std()
    def al(D, os, ot): return map_coordinates(D, [np.mod(t*ot+r1*977., D.shape[0]), np.mod(s*os+r2*1571., D.shape[1])], order=1, mode='wrap').astype(np.float32)
    lif = al(dok(26,1.3), 700., 700.); dam = al(dok(60,5.), 640., 640.); ben = al(dok(9,9), 260., 260.)
    # yıllık halka: çıta boyunca hafif eğilen damar çizgileri
    hal = np.sin((t*(150.+90.*r3)+0.55*dam+s*(r0-0.5)*5.)*TAU*0.5+r1*9.); hal = np.clip(hal,-0.2,1.)
    a = np.array([0.300,0.128,0.050],np.float32); b = np.array([0.150,0.055,0.022],np.float32); ac = np.array([0.420,0.200,0.085],np.float32)      # doğrusal
    ton = (0.80+0.44*r0)[...,None]; k1 = np.clip(0.30+0.22*hal+0.10*lif+0.10*dam,0,1)[...,None]; R = (a*(1-k1)+b*k1)*ton; k2 = np.clip((r3-0.72)*2.2,0,0.5)[...,None]; R = R*(1-k2)+ac*k2*ton*(1-0.5*k1)
    G = gaussian_filter(rg.standard_normal((N//8,N//8)).astype(np.float32),40,mode='wrap'); G = np.asarray(Image.fromarray(G/G.std()).resize((N,N),Image.BICUBIC)); R *= (1+0.06*G)[...,None]
    pk = B/N; dz = np.clip(1-(e-0.0005)/(pk*1.1),0,1); golge = np.exp(-e/0.0035)*0.16; R *= (1-0.72*dz-golge*(1-dz))[...,None]
    R = np.clip(R,0,1); R_L = (R*np.array([0.2126,0.7152,0.0722],np.float32)).sum(-1,keepdims=True); R = (R_L+(R-R_L)*0.76)*1.05      # masa koyu ceviz, parke ondan soluk: iki ahşap ayrılsın
    im = np.where(R <= 0.0031308, R*12.92, 1.055*np.power(np.clip(R,1e-6,1),1/2.4)-0.055); Image.fromarray((np.clip(im,0,1)*255+0.5).astype(np.uint8)).save(O+"parke_renk.png"); del R, im
    P = 0.445+0.035*G+0.015*ben+0.03*(r1-0.5)+0.35*dz; Image.fromarray((np.clip(P,0.39,0.9)*255+0.5).astype(np.uint8)).save(O+"parke_puruz.png")
    Hh = 0.62-0.5*dz+0.02*lif+0.05*(r2-0.5); Image.fromarray((np.clip(Hh,0,1)*255+0.5).astype(np.uint8)).save(O+"parke_yuk.png"); print("PARKE")
TAU = math.tau
def eskit(im, g=0.10, leke=0.12, tohum=1, kenar=0.10):
    """kâğıt: hafif lif, yaşlanmış kenar, geniş leke"""
    w,h = im.size; rg = np.random.default_rng(tohum); A = np.asarray(im.convert("RGB")).astype(np.float32)/255; n = gaussian_filter(rg.standard_normal((h//4+1,w//4+1)).astype(np.float32),2.2); n = np.asarray(Image.fromarray(n/n.std()).resize((w,h),Image.BICUBIC)); l = gaussian_filter(rg.standard_normal((h//16+1,w//16+1)).astype(np.float32),max(2,w//160)); l = np.asarray(Image.fromarray(l/l.std()).resize((w,h),Image.BICUBIC))
    y,x = np.mgrid[0:h,0:w]; e = np.minimum(np.minimum(x,w-1-x)/w,np.minimum(y,h-1-y)/h); lk = np.clip(l-0.7,0,1.6); k = 1+n*g*0.12-lk*leke*0.35-kenar*np.exp(-e/0.035); A *= k[...,None]; A[...,2] *= 1-lk*leke*0.55-0.25*kenar*np.exp(-e/0.05); return Image.fromarray((np.clip(A,0,1)*255).astype(np.uint8))
def daktilo_yaz(d, x, y, t, boy, renk=(38,34,40), ara=1.62, tohum=1, f=None):
    """satır satır daktilo: harf harf hafif kayma ve basınç farkı"""
    rn = random.Random(tohum); f = f or F(MONO,boy); en = f.getlength("M")
    for i,s in enumerate(t):
        for j,c in enumerate(s):
            if c != " ": k = rn.uniform(0.0,0.30); d.text((x+j*en+rn.uniform(-.5,.5)*boy*0.03, y+i*boy*ara+rn.uniform(-.5,.5)*boy*0.05), c, font=f, fill=tuple(int(q+(225-q)*k) for q in renk))
def damga(im, x, y, t, renk, boy, don=-12, cerc=True):
    f = F("title.ttf",boy); w = int(f.getlength(t))+boy; h = int(boy*1.9); q = Image.new("L",(w,h),0); d = ImageDraw.Draw(q); d.text((w/2,h/2),t,font=f,fill=215,anchor="mm")
    if cerc: d.rounded_rectangle([3,3,w-4,h-4],boy//4,outline=215,width=max(2,boy//12))
    n = np.random.default_rng(x+y).standard_normal((h,w)); n = gaussian_filter(n,1.6); q = Image.fromarray((np.asarray(q)*np.clip(0.80+1.6*n,0,1)).astype(np.uint8)).rotate(don,expand=True,resample=Image.BICUBIC); im.paste(Image.new("RGB",q.size,renk),(int(x-q.size[0]/2),int(y-q.size[1]/2)),q)
METIN = ["  Denetimde, 14 numaralı","tüpten çıkan kapsülün, henüz","gönderilmediği anlaşılmıştır.","","  Kapsül evrak kalemine iade","edilmiş, kalem ise kapsülü bir","evvelki güne havale etmiştir.","","  Bir evvelki gün, kapsülün","ulaşmadığını yazı ile","bildirmiştir. Yazı ektedir.","","  Ek de henüz ulaşmamıştır."]
METIN2 = ["  Saat on ikiyi, on iki geçe","çalmıştır. Saatçi çağrılmış,","saatçinin dün geldiği","öğrenilmiştir.","","  Dün gelen saatçinin faturası","yarına kesilmiştir.","","  Muhasebe, yarını kabul","etmemektedir."]
def sayfa(ad, metin, w=620, h=880, zem="efe6cd", tohum=1, bas=True, dam=None, bos=0):
    im = Image.new("RGB",(w,h),hx(zem)); d = ImageDraw.Draw(im)
    if bas: d.text((w/2,58),"T.C.",font=F(SERIF,24),fill=(60,50,48),anchor="mm") if False else None; d.text((w/2,62),"ZAMAN BÜROSU",font=F("title.ttf",38),fill=(52,44,52),anchor="mm"); d.text((w/2,100),"DENETİM MÜDÜRLÜĞÜ",font=F(MONO,20),fill=(80,72,72),anchor="mm"); d.line([60,124,w-60,124],fill=(90,80,76),width=3)
    daktilo_yaz(d,62,160 if bas else 60,metin,27,tohum=tohum)
    if dam: damga(im,int(w*0.68),int(h*0.86),dam,(150,34,38),40)
    eskit(im,tohum=tohum).save(O+ad+".png")
def yazilar():
    sayfa("kagit1",["Sayı : 1453/14","Konu : Kapsül h.",""]+METIN,tohum=2); sayfa("kagit2",["Sayı : 0012","Konu : Saat h.",""]+METIN2,tohum=3,dam="HAVALE",zem="eadfc2"); sayfa("kagit3",["Sayı : 1977/3","Konu : Çay h.","","  Çay ocağının, çayı ikram","edilmeden evvel soğutması","hususu incelenmiştir.","","  Çay, ikram tarihinden önce","demlenmiştir.","","  İşlem yoktur."],tohum=5,zem="f2ead6",dam="ASLI GİBİ")
    # boş form (damga vurulacak yer boş kalır)
    w,h = 640,900; im = Image.new("RGB",(w,h),hx("ece2c6")); d = ImageDraw.Draw(im); m = (92,78,70); d.text((w/2,58),"FORM Z-2",font=F("title.ttf",46),fill=(120,34,38),anchor="mm"); d.text((w/2,102),"İHLAL TESPİT TUTANAĞI",font=F(MONO,24),fill=m,anchor="mm"); d.rectangle([40,132,w-40,h-40],outline=m,width=3)
    for i,t in enumerate(("Tarih","Bu tarih","Öteki tarih","Memur")): y = 150+i*56; d.text((58,y+8),t,font=F(MONO,24),fill=m); d.line([40,y+50,w-40,y+50],fill=m,width=2); d.line([250,y-18 if i else 132,250,y+50],fill=m,width=2)
    d.text((58,578),"Açıklama",font=F(MONO,22),fill=m); d.line([40,566,w-40,566],fill=m,width=2); [d.line([58,640+i*38,w-58,640+i*38],fill=(168,152,132),width=2) for i in range(4)]; d.text((58,800),"Memur",font=F(MONO,22),fill=m); d.text((420,800),"İmza",font=F(MONO,22),fill=m); eskit(im,tohum=9).save(O+"form.png")
    # takvim yaprağı: hep bugün
    w,h = 560,660; im = Image.new("RGB",(w,h),hx("f1e8d0")); d = ImageDraw.Draw(im); K = (150,30,34); S = (44,36,38); d.text((w/2,52),"ZAMAN BÜROSU",font=F("title.ttf",34),fill=S,anchor="mm"); d.line([40,86,w-40,86],fill=S,width=4); d.line([40,95,w-40,95],fill=S,width=2); d.text((w/2,152),"GÜNLERDEN",font=F("title.ttf",40),fill=S,anchor="mm"); d.text((w/2,290),"BUGÜN",font=F("title.ttf",122),fill=K,anchor="mm"); d.line([40,398,w-40,398],fill=S,width=2)
    for i,(a,b) in enumerate((("DÜN","iptal"),("YARIN","havale"),("ÖĞLE ARASI","yok"))): y = 438+i*50; d.text((56,y),a,font=F("title.ttf",32),fill=S,anchor="lm"); d.text((w-56,y),b,font=F(EL,42),fill=K,anchor="rm"); d.line([56,y+25,w-56,y+25],fill=(190,174,146),width=2)
    d.text((w/2,614),"koparınca değişmez",font=F(EL,34),fill=(96,80,72),anchor="mm"); eskit(im,0.08,0.10,4,0.08).save(O+"takvim.png")
    # saat halkası (dönen) ve kadran (akrep/yelkovanın solmamış izi)
    N = 2048; im = Image.new("RGB",(N,N),hx("efe4c8")); d = ImageDraw.Draw(im); c = N/2; pm = N/0.52; S = (34,27,24); f = F(SERIF,228)
    for i,t in enumerate(["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]):
        q = Image.new("L",(560,300),0); dd = ImageDraw.Draw(q); dd.text((280,150),t,font=f,fill=255,anchor="mm",stroke_width=5,stroke_fill=255); bw = q.getbbox(); q = q.crop(bw); q = q.resize((min(q.size[0],330),q.size[1])); tu = Image.new("L",(620,620),0); tu.paste(q,(310-q.size[0]//2,310-q.size[1]//2)); a = 360*i/12; tu = tu.rotate(-a,resample=Image.BICUBIC); r = 0.199*pm; x_ = c+math.sin(math.radians(a))*r; y_ = c-math.cos(math.radians(a))*r; im.paste(Image.new("RGB",tu.size,(150,28,30) if i == 0 else S),(int(x_-310),int(y_-310)),tu)
    for r_,e in ((0.2465,6),(0.1535,6)): d.ellipse([c-r_*pm,c-r_*pm,c+r_*pm,c+r_*pm],outline=S,width=e)
    eskit(im,0.05,0.07,11,0.0).resize((1024,1024),Image.LANCZOS).save(O+"saat_halka.png")
    N = 1536; im = Image.new("RGB",(N,N),hx("d9c79c")); c = N/2; pm = N/0.60; d = ImageDraw.Draw(im)
    for i in range(60): a = TAU*i/60; u = 0.255 if i%5 else 0.250; d.line([(c+math.sin(a)*u*pm,c-math.cos(a)*u*pm),(c+math.sin(a)*0.271*pm,c-math.cos(a)*0.271*pm)],fill=S,width=5 if i%5 else 13)
    d.ellipse([c-0.273*pm,c-0.273*pm,c+0.273*pm,c+0.273*pm],outline=S,width=5); iz = Image.new("L",(N,N),0); q = ImageDraw.Draw(iz)
    def ibre(aci, boy, en, kuy):      # Breguet ibresi izi
        a = math.radians(aci); u = (math.sin(a),-math.cos(a)); v = (-u[1],u[0]); P = lambda b,e: (c+(u[0]*b+v[0]*e)*pm,c+(u[1]*b+v[1]*e)*pm); q.polygon([P(-kuy,en*0.8),P(boy*0.70,en*0.5),P(boy,0),P(boy*0.70,-en*0.5),P(-kuy,-en*0.8)],fill=255); m_ = P(boy*0.74,0); R_ = en*2.1*pm; q.ellipse([m_[0]-R_,m_[1]-R_,m_[0]+R_,m_[1]+R_],fill=255); q.ellipse([m_[0]-R_*0.52,m_[1]-R_*0.52,m_[0]+R_*0.52,m_[1]+R_*0.52],fill=0)
    ibre(-58,0.102,0.0095,0.030); ibre(62,0.143,0.0072,0.038); q.ellipse([c-0.026*pm,c-0.026*pm,c+0.026*pm,c+0.026*pm],fill=255); hal = ImageChops.subtract(iz.filter(ImageFilter.GaussianBlur(11.0)).point(lambda v: min(255,int(v*1.5))),iz).point(lambda v: int(v*0.42)); im = Image.composite(Image.new("RGB",(N,N),hx("6b5232")),im,hal); iz = iz.filter(ImageFilter.GaussianBlur(2.0)).point(lambda v: int(v*0.80)); im = Image.composite(Image.new("RGB",(N,N),hx("fbf4de")),im,iz); d = ImageDraw.Draw(im); d.text((c,c+0.075*pm),"ZAMAN BÜROSU",font=F(SERIF,40),fill=(70,52,40),anchor="mm") ; eskit(im,0.06,0.16,12,0.0).resize((768,768),Image.LANCZOS).save(O+"saat_kadran.png")
    # basınç göstergesi
    N = 512; im = Image.new("RGB",(N,N),hx("f2ead2")); d = ImageDraw.Draw(im); c = N/2; d.arc([70,70,N-70,N-70],135,45,fill=(40,34,32),width=5); d.arc([84,84,N-84,N-84],-10,45,fill=(176,30,32),width=26); d.arc([84,84,N-84,N-84],135,215,fill=(58,110,72),width=14)
    for i in range(11): a = math.radians(135+27*i); r1 = 150 if i%2 == 0 else 164; d.line([(c+math.cos(a)*r1,c+math.sin(a)*r1),(c+math.cos(a)*186,c+math.sin(a)*186)],fill=(34,28,28),width=9 if i%2 == 0 else 5)
    for i in range(0,11,2): a = math.radians(135+27*i); d.text((c+math.cos(a)*118,c+math.sin(a)*118-(14 if i in (0,10) else 0)),str(i),font=F(SERIF,44),fill=(34,28,28),anchor="mm")
    d.text((c,c+128),"BASINÇ",font=F(SERIF,40),fill=(34,28,28),anchor="mm"); d.text((c,c+172),"hava",font=F(EL,34),fill=(110,40,40),anchor="mm"); eskit(im,0.04,0.05,13,0.0).save(O+"gosterge.png")
    def plaka(ad, t, w, h, zem, yz, boy, cer=True, alt=None, font="title.ttf"):
        im = Image.new("RGB",(w,h),hx(zem)); d = ImageDraw.Draw(im)
        if cer: d.rounded_rectangle([10,10,w-11,h-11],14,outline=hx(yz),width=5)
        d.text((w/2,h/2-(h*0.12 if alt else 0)+2),t,font=F(font,boy),fill=hx(yz),anchor="mm")
        if alt: d.text((w/2,h*0.76),alt,font=F(SERIF,int(boy*0.42)),fill=hx(yz),anchor="mm")
        im.save(O+ad+".png")
    plaka("p_kapsul","KAPSÜL",512,128,"e9dcb4","3a1d14",84); plaka("p_gelen","GELEN",320,96,"e9dcb4","3a1d14",60); plaka("p_hava","PNÖMATİK POSTA",768,128,"1c3a2c","e2c46c",70); plaka("p_marka","KRONOTİP",640,160,"14291f","e2c46c",92,False,"MODEL 0"); plaka("p_anahtar","ANAHTARLAR",640,110,"3a2214","e6cf8e",70); plaka("p_evrak1","DÜN",256,96,"ece2c8","2c2422",60); plaka("p_evrak2","BUGÜN",256,96,"ece2c8","96222a",56); plaka("p_evrak3","YARIN",256,96,"ece2c8","2c2422",56)
    im = Image.new("RGB",(1024,1024),hx("e8dcbc")); d = ImageDraw.Draw(im)      # anahtar künyeleri 4x2, dolap etiketleri, klasör sırtları
    for i,t in enumerate(("1453","1789","1839","1908","1923","1969","1977","2026")): x, y = (i%4)*256, (i//4)*170; d.rectangle([x+6,y+6,x+250,y+164],outline=(120,40,36),width=6); d.text((x+128,y+88),t,font=F("title.ttf",80),fill=(60,30,26),anchor="mm")
    for i,t in enumerate(("A – Ç","D – Ğ","H – K","L – Ö","P – Ş","T – Z")): x, y = (i%3)*341, 340+(i//3)*170; d.text((x+170,y+85),t,font=F(MONO,96),fill=(44,38,40),anchor="mm")
    for i,t in enumerate(("KAYIP YILLAR","ÖĞLE ARALARI","TEKERRÜR","MÜKERRER GÜN")): y = 680+i*86; d.rectangle([0,y,1023,y+85],fill=hx(("d9c9a0","e6dcc0","d2bf92","e2d3ac")[i])); d.text((512,y+44),t,font=F("title.ttf",58),fill=hx(("7a1e22","2c2a30","243e34","5a3418")[i]),anchor="mm")
    im.save(O+"kunye.png")
    pano(); sema(); tuslar(); telefon(); kilim(); fotograf(); gravur(); belge()
def pano():
    """mantar panonun kâğıtları: 1024² içinde 6 bölge (x,y,w,h piksel) — ek.py NOT sözlüğü aynı"""
    im = Image.new("RGB",(1024,1024),hx("efe6cd")); d = ImageDraw.Draw(im)
    def bol(x,y,w,h,z_): d.rectangle([x,y,x+w-1,y+h-1],fill=hx(z_))
    bol(0,0,400,560,"efe5ca"); d.text((200,44),"DUYURU",font=F("title.ttf",52),fill=(150,30,34),anchor="mm"); d.line([30,80,370,80],fill=(60,50,48),width=4); daktilo_yaz(d,34,104,["Dünkü toplantı","yarın yapılmıştır.","","Gelmeyenlerin","geldiği tespit","edilmiştir.","","Tutanak: ektedir","Ek: yoktur"],27,tohum=21); damga(im,276,500,"MÜHÜR",(150,34,38),30)
    bol(400,0,340,340,"f0d56a"); f = F(EL,52); [d.text((430,44+i*62),t,font=f,fill=(40,46,96)) for i,t in enumerate(("Kapsülü","sor!","Kime?","— N."))]
    bol(740,0,284,400,"cdb58a"); r = np.random.default_rng(5); d.rectangle([756,18,1008,330],fill=(92,74,50)); d.polygon([(756,330),(756,250),(830,215),(900,236),(960,200),(1008,224),(1008,330)],fill=(58,44,30)); d.rectangle([850,120,914,252],fill=(150,126,88)); d.polygon([(842,120),(882,70),(922,120)],fill=(70,52,34)); d.ellipse([866,140,898,172],fill=(222,204,160)); d.text((882,366),"kule, saat ?",font=F(EL,36),fill=(60,40,30),anchor="mm")
    bol(0,560,400,220,"e3e8dc"); d.text((200,600),"TREN SEFERLERİ",font=F(SERIF,36),fill=(30,70,52),anchor="mm"); [daktilo_yaz(d,30,630+i*34,[t],24,tohum=30+i) for i,t in enumerate(("Haydarpaşa  09:10","Haydarpaşa  09:10","Haydarpaşa  09:10","Haydarpaşa  dün"))]
    bol(400,340,340,440,"d9c7a0"); d2 = d; [d2.line([(410+i*36,350),(400+i*36+r.integers(-20,20),770)],fill=(150,128,90),width=3) for i in range(10)]; P = [(430,700),(500,610),(560,640),(610,520),(690,470),(715,400)]; d.line(P,fill=(60,96,110),width=16,joint="curve"); [d.ellipse([a-9,b-9,a+9,b+9],fill=(150,30,34)) for a,b in (P[1],P[3],P[4])]; d.line([P[1],P[3],P[4]],fill=(150,30,34),width=5); d.text((560,740),"1453 : giriş",font=F(EL,40),fill=(60,40,30),anchor="mm")
    bol(740,400,284,380,"efe6cd"); d.text((882,440),"KAYIP",font=F("title.ttf",50),fill=(150,30,34),anchor="mm"); d.rectangle([780,480,984,640],fill=(84,70,54)); d.pieslice([800,540,964,740],180,360,fill=(40,32,26)); d.ellipse([846,500,918,590],fill=(40,32,26)); d.rectangle([780,640,984,700],fill=hx("efe6cd")); daktilo_yaz(d,776,668,["Bir öğleden sonra","Görenler: yok"],20,tohum=41)
    bol(0,780,512,244,"f1ead8"); daktilo_yaz(d,28,806,["BİLET","Edirne — Dersaadet","tek gidiş / tek yıl"],34,tohum=44); damga(im,400,850,"1453",(40,70,120),42)
    bol(512,780,512,244,"e7dcc0"); d.text((768,830),"ÇAY : 3 saat önce",font=F(EL,52),fill=(90,44,26),anchor="mm"); d.text((768,900),"ŞEKER : öbür hafta",font=F(EL,48),fill=(40,46,96),anchor="mm"); d.line([560,960,976,966],fill=(150,30,34),width=6)
    eskit(im,0.10,0.08,22,0.0).save(O+"pano.png"); eskit(Image.new("RGB",(64,64),hx("efe6cd")),0.05).save(O+"bos.png")
    # mantar: iri tane
    N = 1024; rg = np.random.default_rng(8); a = gaussian_filter(rg.standard_normal((N,N)).astype(np.float32),3.0,mode='wrap'); a /= a.std(); b = gaussian_filter(rg.standard_normal((N,N)).astype(np.float32),7.0,mode='wrap'); b /= b.std(); C = np.array([0.74,0.55,0.35])*(1+0.07*a+0.06*b)[...,None]; C = np.where((a > 1.7)[...,None],C*0.55,C); C = np.where((b > 1.9)[...,None],C*1.16,C); Image.fromarray((np.clip(C,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)).save(O+"mantar.png")
def sema():
    """teşkilat şeması (batı duvarındaki büyük ince çerçeve)"""
    w,h = 1600,1060; im = Image.new("RGB",(w,h),hx("e6d9b6")); d = ImageDraw.Draw(im); S = (52,40,36); d.rectangle([26,26,w-27,h-27],outline=S,width=8); d.rectangle([42,42,w-43,h-43],outline=(150,40,38),width=3); d.text((w/2,112),"ZAMAN BÜROSU",font=F("title.ttf",92),fill=(140,32,34),anchor="mm"); d.text((w/2,186),"TEŞKİLÂT ŞEMASI",font=F("title.ttf",48),fill=S,anchor="mm")
    def k(x,y,t,b=250,hh=84,c="f3ead0",kes=False): d.rounded_rectangle([x-b/2+7,y-hh/2+7,x+b/2+7,y+hh/2+7],10,fill=(196,178,138)); d.rounded_rectangle([x-b/2,y-hh/2,x+b/2,y+hh/2],10,fill=hx(c),outline=S,width=5); [d.text((x,y+(i-(len(t)-1)/2)*34),q,font=F("title.ttf",30),fill=S,anchor="mm") for i,q in enumerate(t)]
    L = lambda *p: d.line(p,fill=S,width=6)
    L((800,300),(800,440)); L((800,440),(800,560)); L((260,560),(1340,560)); [L((x,560),(x,650)) for x in (260,620,980,1340)]; [L((x,690),(x,850)) for x in (260,620,980,1340)]
    k(800,300,["KURUCU"],300,92,"d9b25a"); k(800,440,["GENEL MÜDÜRLÜK"],420); [k(x,680,t,300,104,c) for x,t,c in ((260,["TASHİH"],"c9d6b8"),(620,["DENETİM"],"e2b59a"),(980,["ARŞİV"],"b9cdd2"),(1340,["EVRAK","KAPSÜL"],"dcc48c"))]; [k(x,870,t,300,96) for x,t in ((260,["DÜN"]),(620,["BUGÜN"]),(980,["KAYIP YILLAR"]),(1340,["YARIN"]))]
    for i in range(0,36,2): a = (1340-150*0-i*0,870)      # kesik ok: YARIN -> DÜN
    for i in range(27): x = 1330-i*40; d.line([(x,962),(x-22,962)],fill=(150,40,38),width=5)
    L((260,918),(260,962)); d.polygon([(260,922),(248,946),(272,946)],fill=(150,40,38)); d.text((800,1000),"aslı gibidir",font=F(EL,40),fill=(110,60,44),anchor="mm"); eskit(im,0.08,0.14,31,0.10).save(O+"sema.png")
def tuslar():
    """daktilo tuşları (F klavye): 11 x 4 göz"""
    S = ["1234567890-","FGĞIODRNHPQ","UİEAÜTKMLYŞ","JÖVCÇZSB.,?"]; im = Image.new("RGB",(1056,384),hx("ede4ca")); d = ImageDraw.Draw(im)
    for r,s in enumerate(S):
        for c,h in enumerate(s): d.text((c*96+48,r*96+48),h,font=F(SERIF,66),fill=(30,24,24),anchor="mm")
    im.save(O+"tus.png")
def telefon():
    N = 512; im = Image.new("RGB",(N,N),hx("ece2c8")); d = ImageDraw.Draw(im); c = N/2
    for i in range(10): a = math.radians(-60+30*i+90-90); x,y = c+math.cos(a)*188, c+math.sin(a)*188; d.ellipse([x-38,y-38,x+38,y+38],fill=hx("f4ecd6")); d.text((x,y),str((10-i)%10),font=F(SERIF,56),fill=(26,22,22),anchor="mm")
    im.save(O+"telefon.png"); im = Image.new("RGB",(256,256),hx("efe6cd")); d = ImageDraw.Draw(im); d.text((128,100),"DAHİLÎ",font=F(SERIF,46),fill=(60,40,36),anchor="mm"); d.text((128,160),"14",font=F("title.ttf",74),fill=(150,30,34),anchor="mm"); im.save(O+"telefon_g.png")
def kilim():
    W = H = 96; K = [hx(q) for q in ("1f4a40","c9a24a","8a2a26","e6d8b4","16302a","b86a34")]; im = Image.new("RGB",(W,H),K[0]); px = im.load()
    for y in range(H):
        for x in range(W):
            u = abs(x-47.5); v = abs(y-47.5); r = u*0.9+v; b = max(u,v); c = K[0]
            if b > 43: c = K[4]
            elif b > 40: c = K[1]
            elif b > 32: c = K[2] if ((x+y)//4)%2 else K[3]
            elif b > 30: c = K[1]
            else:
                q = r%22
                c = K[3] if q < 2 else K[2] if q < 9 else K[1] if q < 11 else K[5] if q < 15 else K[4] if q < 17 else K[0]
                if r < 9: c = K[1] if r > 5 else K[2]
            px[x,y] = c
    A = np.asarray(im.resize((768,768),Image.NEAREST)).astype(np.float32); rg = np.random.default_rng(3); y,x = np.mgrid[0:768,0:768]; A *= (0.93+0.07*np.cos(y*TAU/8))[...,None]*(1+0.03*np.repeat(rg.standard_normal((96,1)),8,0).repeat(768,1))[...,None]; Image.fromarray(np.clip(A,0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)).save(O+"kilim.png")
def fotograf():
    """toplu hatıra fotoğrafı: siluetler (sepya)"""
    w,h = 900,640; im = Image.new("RGB",(w,h),(164,138,98)); d = ImageDraw.Draw(im)
    for y in range(h): k = 0.72+0.40*math.sin(math.pi*min(1,y/h*1.1)); d.line([0,y,w,y],fill=tuple(int(c*k) for c in (176,150,108)))
    d.rectangle([60,70,w-60,h-150],fill=(136,112,78)); [d.rectangle([100+i*180,110,210+i*180,330],fill=(196,172,128)) for i in range(4)]; [d.line([155+i*180,110,155+i*180,330],fill=(120,96,66),width=8) for i in range(4)]; rn = random.Random(4)
    for sira,(y0,n,b) in enumerate(((250,6,0.92),(330,7,1.05))):
        for i in range(n):
            x = 110+(w-220)*(i+0.5*(sira == 0)*0.0+0.0)/(n-1); c = tuple(int(q*(0.55 if sira else 0.75)) for q in rn.choice(((70,54,38),(60,46,34),(84,66,46)))); s = b*rn.uniform(0.94,1.06); d.rounded_rectangle([x-54*s,y0+44*s,x+54*s,h-96],int(34*s),fill=c); d.ellipse([x-27*s,y0-28*s,x+27*s,y0+42*s],fill=(206,176,132) if not (sira == 1 and i == 3) else (164,138,98)); d.polygon([(x-14*s,y0+44*s),(x+14*s,y0+44*s),(x,y0+104*s)],fill=(214,192,150)); d.line([(x,y0+52*s),(x,y0+100*s)],fill=c,width=int(8*s))
            if rn.random() < 0.6: d.rounded_rectangle([x-46*s,y0-26*s,x+46*s,y0-16*s],4,fill=(46,36,28)); d.rounded_rectangle([x-28*s,y0-56*s,x+28*s,y0-18*s],10,fill=(46,36,28))
            if rn.random() < 0.6 and not (sira == 1 and i == 3): d.rounded_rectangle([x-12*s,y0+14*s,x+12*s,y0+19*s],3,fill=(70,50,36))
    d.rectangle([0,h-96,w,h],fill=(222,206,170)); d.text((w/2,h-50),"Denetim Kalemi  ·  geçen yarın",font=F(EL,46),fill=(80,54,38),anchor="mm"); im = im.filter(ImageFilter.GaussianBlur(1.3)); eskit(im,0.12,0.16,51,0.16).save(O+"foto.png")
def gravur():
    """taş baskı liman: tarama çizgileriyle kubbeler, minareler, kayıklar"""
    W,H_ = 1100,700; g = np.full((H_,W),0.92,np.float32); y,x = np.mgrid[0:H_,0:W].astype(np.float32); rg = np.random.default_rng(6); uf = 410
    def kub(cx,r,yy): return ((x-cx)/r)**2+((y-yy)/(r*0.82))**2 < 1
    kit = np.zeros((H_,W),bool); isikli = np.zeros((H_,W),np.float32)
    for cx,r,yy in ((420,120,300),(300,62,346),(540,62,346),(250,40,372),(590,40,372),(850,70,340),(790,36,372),(910,36,372)): k = kub(cx,r,yy)&(y < yy+6); isikli = np.where(k,(x-cx)/r,isikli); kit |= k
    for a,b,c in ((230,610,330),(770,930,350),(0,1100,384)): kit |= (x > a)&(x < b)&(y > c)&(y < uf)
    for cx,t in ((196,120),(644,120),(748,190),(952,190)): kit |= (np.abs(x-cx) < 7)&(y > t+40)&(y < uf); kit |= (y > t)&(y < t+42)&(np.abs(x-cx) < (y-t)*0.17); kit |= (np.abs(x-cx) < 12)&(np.abs(y-(t+92)) < 5)
    tepe = 384-22*np.sin(x/90.)-14*np.sin(x/37.+1); kit |= (y > tepe)&(y < uf); den = y >= uf
    ton_ = np.where(kit,0.50+0.30*np.clip(isikli,-1,1),np.where(den,0.36+0.24*np.sin(y*0.09)*np.sin(x*0.012+y*0.05)+0.10*(y-uf)/290,0.10+0.12*(np.sin(x*0.008+np.sin(y*0.02)*2)*np.sin(y*0.021)))); hat = 0.5+0.5*np.sin(np.where(kit,(x+y)*0.62,np.where(den,y*0.80+2*np.sin(x*0.03),y*0.55+3*np.sin(x*0.012)))); g = np.where(hat < ton_,0.16,0.90); im = Image.fromarray((np.stack([g*1.0,g*0.93,g*0.78],-1)*255).clip(0,255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for cx,cy,b in ((250,540,90),(720,500,64),(930,590,110)): d.polygon([(cx-b,cy),(cx+b,cy-6),(cx+b*0.7,cy+b*0.26),(cx-b*0.7,cy+b*0.26)],fill=(46,34,26)); d.line([(cx,cy),(cx,cy-b*1.5)],fill=(46,34,26),width=5); d.polygon([(cx+4,cy-b*1.45),(cx+4,cy-b*0.15),(cx+b*0.85,cy-b*0.25)],fill=(226,208,168),outline=(46,34,26))
    ot = Image.new("RGB",(1300,900),hx("e4d8b8")); ot.paste(im.filter(ImageFilter.GaussianBlur(0.7)),(100,80)); d = ImageDraw.Draw(ot); d.rectangle([92,72,1208,788],outline=(70,52,38),width=5); d.text((650,840),"Liman, henüz yokken",font=F(EL,48),fill=(80,56,40),anchor="mm"); eskit(ot,0.10,0.16,81,0.12).save(O+"gravur.png")
def belge():
    w,h = 760,560; im = Image.new("RGB",(w,h),hx("eadfc0")); d = ImageDraw.Draw(im); S = (56,44,40); [d.rectangle([a,a,w-1-a,h-1-a],outline=c,width=b) for a,b,c in ((24,10,(40,86,70)),(42,3,S))]; d.text((w/2,112),"TAKDİRNAME",font=F("title.ttf",66),fill=(40,86,70),anchor="mm"); daktilo_yaz(d,86,180,["Bir dakikayı bir asır","bekletmeden işleyen","memurumuza verilmiştir."],36,tohum=61); d.text((180,440),"Genel Müdür",font=F(EL,40),fill=(40,46,96),anchor="mm"); d.ellipse([540,380,670,510],fill=(150,34,38)); d.ellipse([558,398,652,492],outline=(210,120,100),width=5); eskit(im,0.08,0.12,61,0.08).save(O+"belge.png")
    # kurucu: solmuş kumaş, ortada daha az solmuş dikdörtgen; dört fotoğraf köşeliği
    w,h = 560,740; y,x = np.mgrid[0:h,0:w].astype(np.float32); g = np.sin(x*TAU/70)*np.sin(y*TAU/94+np.sin(x*TAU/70)*1.2); A = np.array([0.86,0.68,0.50])*(1+0.055*np.sign(g)*np.clip(np.abs(g)*3,0,1))[...,None]; ic = (np.abs(x-w/2) < 158)&(np.abs(y-h/2+14) < 214); Kk = gaussian_filter(ic.astype(np.float32),1.6)[...,None]; A = A*(1-Kk)+A*np.array([0.66,0.30,0.29])*Kk; im = Image.fromarray((np.clip(A,0,1)*255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for sx in (-1,1):
        for sy in (-1,1): a,b = w/2+sx*161, h/2-14+sy*217; d.polygon([(a,b),(a-sx*46,b),(a,b-sy*46)],fill=(34,26,24)); d.line([(a-sx*46,b),(a,b-sy*46)],fill=(120,90,60),width=3)
    d.ellipse([w/2-7,54,w/2+7,68],fill=(200,170,100)); d.line([(w/2,61),(w/2-40,130)],fill=(120,90,60),width=2); d.line([(w/2,61),(w/2+40,130)],fill=(120,90,60),width=2); eskit(im,0.08,0.14,71,0.14).save(O+"kurucu.png")
import os; os.makedirs(O,exist_ok=True); a = sys.argv[1] if len(sys.argv) > 1 else "hepsi"
if a in ("parke","hepsi"): parke()
if a in ("yazi","hepsi"): yazilar(); print("YAZI")
