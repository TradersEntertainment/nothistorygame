# baski.py : garajın bütün basılı yüzeyleri (PIL): patent afişi, uyarı levhası, 1977 takvimi, pano notları, çerçeve içi, etiketler.
#   Çıktı /root/is/blender/garaj/baski/<ad>.png (Türkçe) ve <ad>_en.png (İngilizce). Yazı tipleri OFL: Oswald, Caveat, Patrick Hand, Courier Prime.
import math, random, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
O = "/root/is/blender/garaj/baski/"; F = "/root/is/font/"; os.makedirs(O, exist_ok=True); rn = random.Random(1977); S = 2   # S: süper örnekleme
def yt(ad, b): return ImageFont.truetype(F+ad+".ttf", int(b))
OS, OSB, CV, CVB, PH, CP, CPB = "oswald-400", "oswald-700", "caveat-400", "caveat-700", "patrick-hand-400", "courier-prime-400", "courier-prime-700"
MUR = (30,34,44); KIR = (150,28,24); GRI = (96,96,98)
def gur(w, h, k, sg=60):
    n = Image.effect_noise((max(2,int(w/k)),max(2,int(h/k))),sg).resize((w,h),Image.BICUBIC); return n
def kagit(w, h, renk, sari=0.5, leke=0.5):
    """eskimiş kâğıt: kenarı sararmış, lekeli, lifli"""
    im = Image.new("RGB",(w,h),renk); lif = gur(w,h,2.2,26); bul = gur(w,h,w/7,70); m = Image.blend(lif,bul,0.5)
    im = Image.blend(im, ImageChops.overlay(im, Image.merge("RGB",(m,)*3)), 0.35)
    k = Image.new("L",(w,h),0); d = ImageDraw.Draw(k); d.rectangle([w*0.03,h*0.03,w*0.97,h*0.97],fill=255); k = k.filter(ImageFilter.GaussianBlur(min(w,h)*0.05)); k = ImageChops.subtract(ImageChops.invert(k), ImageChops.invert(bul).point(lambda v: v*0.35)).point(lambda v: int(v*sari))
    im = Image.composite(Image.new("RGB",(w,h),(168,122,62)), im, k)
    if leke:
        d = ImageDraw.Draw(im,"RGBA")
        for _ in range(int(26*leke)): x,y,r = rn.uniform(0,w),rn.uniform(0,h),rn.uniform(.002,.007)*w; d.ellipse([x-r,y-r,x+r,y+r],fill=(140,96,48,rn.randint(16,50)))
    return im
def yazi(d, p, t, f, renk, bagla="mm", ara=0, en=0): 
    if en:       # en genişliğine sığana dek küçült
        while f.getlength(t)+ara*len(t) > en and f.size > 8: f = ImageFont.truetype(f.path, int(f.size*0.95)); ara *= 0.95
    if not ara: d.text(p,t,font=f,fill=renk,anchor=bagla); return
    w = sum(f.getlength(c)+ara for c in t)-ara; x = p[0]-(w/2 if bagla[0] == "m" else (w if bagla[0] == "r" else 0))
    for c in t: d.text((x,p[1]),c,font=f,fill=renk,anchor="l"+bagla[1]); x += f.getlength(c)+ara
def el(im, p, t, f, renk, aci=0., tit=0.035, ara=0):
    """el yazısı: harf harf hafif oynak"""
    while p[0]+f.size*0.3+f.getlength(t)*1.03 > im.size[0]*0.965 and f.size > 8: f = ImageFont.truetype(f.path, int(f.size*0.95))
    b = f.size; k = Image.new("L",(int(f.getlength(t)*1.15+b+ara*len(t)),int(b*2.2)),0); d = ImageDraw.Draw(k); x = b*0.3
    for c in t: d.text((x,b*1.1+rn.uniform(-tit,tit)*b),c,font=f,fill=255,anchor="lm"); x += f.getlength(c)*(1+rn.uniform(-tit,tit)*0.5)+ara
    k = k.rotate(aci,expand=True,resample=Image.BICUBIC); im.paste(Image.new("RGB",k.size,renk),(int(p[0]),int(p[1]-k.size[1]/2)),k)
def cizgi(d, nok, renk, w, tit=0.): 
    q = [(x+rn.uniform(-tit,tit),y+rn.uniform(-tit,tit)) for x,y in nok]; d.line(q,fill=renk,width=max(1,int(w)),joint="curve")
    for x,y in (q[0],q[-1]): r = w/2; d.ellipse([x-r,y-r,x+r,y+r],fill=renk)
def yay(cx,cy,rx,ry,a0,a1,n=60,don=0.): c,s = math.cos(don),math.sin(don); return [(cx+c*rx*math.cos(t)-s*ry*math.sin(t),cy+s*rx*math.cos(t)+c*ry*math.sin(t)) for t in [math.radians(a0+(a1-a0)*i/n) for i in range(n+1)]]
def kes(d, a, b, renk, w, uz=16, bos=9):
    L = math.dist(a,b); t = 0; ux,uy = (b[0]-a[0])/L,(b[1]-a[1])/L
    while t < L: e = min(L,t+uz); d.line([(a[0]+ux*t,a[1]+uy*t),(a[0]+ux*e,a[1]+uy*e)],fill=renk,width=int(w)); t = e+bos
def ok(d, a, b, renk, w, iki=True):
    d.line([a,b],fill=renk,width=int(w)); L = math.dist(a,b); ux,uy = (b[0]-a[0])/L,(b[1]-a[1])/L; h = w*5
    for (x,y),s in ((b,1),)+(((a,-1),) if iki else ()): d.polygon([(x,y),(x-s*ux*h-uy*h*0.38,y-s*uy*h+ux*h*0.38),(x-s*ux*h+uy*h*0.38,y-s*uy*h-ux*h*0.38)],fill=renk)
def makine(d, cx, cy, k, renk, w, tit=0.):
    """Zamanatör'ün önden teknik görünüşü. k: birim (halka yarıçapı 1)"""
    L = lambda p,q,ww=1.: cizgi(d,[(cx+p[0]*k,cy-p[1]*k),(cx+q[0]*k,cy-q[1]*k)],renk,w*ww,tit)
    def P(n,ww=1.,kap=False): cizgi(d,[(cx+x*k,cy-y*k) for x,y in (n+[n[0]] if kap else n)],renk,w*ww,tit)
    for r in (1.06,0.98): cizgi(d,yay(cx,cy,r*k,r*k,0,360,90),renk,w*1.2,tit*0.4)
    for r in (0.88,0.81): cizgi(d,yay(cx,cy,r*k,r*k*0.42,0,360,90,-0.45),renk,w,tit*0.4)
    for r in (0.72,0.66): cizgi(d,yay(cx,cy,r*k*0.36,r*k,0,360,90,0.35),renk,w,tit*0.4)
    d.ellipse([cx-k*.1,cy-k*.1,cx+k*.1,cy+k*.1],outline=renk,width=max(1,int(w)))
    for i in range(12): a = TAU*i/12; L((math.cos(a)*.14,math.sin(a)*.14),(math.cos(a)*.21,math.sin(a)*.21),0.8)
    for s in (-1,1):
        P([(s*1.30,-1.22),(s*1.30,1.12),(s*1.50,1.12),(s*1.50,-1.22)],1.,True); P([(s*1.20,-1.22),(s*1.60,-1.22),(s*1.60,-1.32),(s*1.20,-1.32)],1.,True)
        for i in range(19): y = -0.86+i*0.085; P([(s*1.25,y),(s*1.27,y+.03),(s*1.53,y+.055),(s*1.55,y+.03)],0.7)
        d.ellipse([cx+(s*1.40-.17)*k,cy-(0.95+.17)*k,cx+(s*1.40+.17)*k,cy-(0.95-.17)*k],outline=renk,width=max(1,int(w)),fill=None); L((s*1.40,0.95),(s*1.40+.07,1.05),1.)
    P([(-1.62,1.12),(1.62,1.12),(1.62,1.28),(-1.62,1.28)],1.1,True); [L((-1.4+i*0.35,1.12),(-1.4+i*0.35,1.28),0.6) for i in range(9)]
    P([(-0.07,1.28),(-0.07,1.46),(0.07,1.46),(0.07,1.28)]); cizgi(d,yay(cx,cy-1.54*k,0.24*k,0.085*k,0,360,40),renk,w)
    P([(-1.12,-1.18),(1.12,-1.18),(1.22,-1.26),(1.22,-1.34),(-1.22,-1.34),(-1.22,-1.26)],1.,True)
TAU = math.tau
def kase(im, cx, cy, w, h, t, alt, aci, renk=(166,30,26)):
    """içi dolu lastik kaşe: mürekkep yer yer tutmamış"""
    k = Image.new("L",(w,h),0); d = ImageDraw.Draw(k); d.rounded_rectangle([0,0,w-1,h-1],h*0.12,fill=255); d.rounded_rectangle([h*.06,h*.06,w-h*.06,h-h*.06],h*0.09,outline=0,width=int(h*.022)); yazi(d,(w/2,h*(0.40 if alt else 0.5)),t,yt(OSB,h*0.50),0,"mm",h*0.03,w*0.84)
    if alt: yazi(d,(w/2,h*0.80),alt,yt(CPB,h*0.17),0)
    n = gur(w,h,3,90).point(lambda v: 255 if v > 78 else int(max(0,(v-40)*6.7))); b = gur(w,h,w/5,110).point(lambda v: min(255,int(130+v*1.1))); k = ImageChops.multiply(ImageChops.multiply(k,n),b).rotate(aci,expand=True,resample=Image.BICUBIC).point(lambda v: int(v*0.90))
    im.paste(Image.new("RGB",k.size,renk),(int(cx-k.size[0]/2),int(cy-k.size[1]/2)),k)
def bitir(im, ad): w,h = im.size; im.resize((w//S,h//S),Image.LANCZOS).save(O+ad+".png"); print(ad,w//S,h//S,flush=True)
def afis(en):
    w,h = 1360*S,1000*S; u = w/1360; im = kagit(w,h,(236,226,198),0.8,1.); d = ImageDraw.Draw(im)
    d.rectangle([34*u,34*u,w-34*u,h-34*u],outline=MUR,width=int(5*u)); d.rectangle([46*u,46*u,w-46*u,h-46*u],outline=MUR,width=int(2*u))
    d.rectangle([46*u,46*u,w-46*u,212*u],fill=(38,62,70)); yazi(d,(w/2,128*u),"PATENT PENDING" if en else "PATENT BEKLEMEDE",yt(OSB,118*u),(240,230,204),"mm",7*u)
    yazi(d,(74*u,262*u),"CHRONO-MATIC 3000" if en else "ZAMANATÖR 3000",yt(OSB,56*u),MUR,"lm",2*u); yazi(d,(w-74*u,250*u),"APPLICATION No. 1977 / 40" if en else "BAŞVURU No. 1977 / 40",yt(CPB,30*u),KIR,"rm"); yazi(d,(w-74*u,284*u),"applicant: Hikmet, retired electrician" if en else "başvuran: Hikmet, emekli elektrikçi",yt(CP,24*u),GRI,"rm"); d.line([(70*u,312*u),(w-70*u,312*u)],fill=MUR,width=int(3*u))
    # Şekil 1
    cx,cy,k = 440*u,622*u,172*u; kes(d,(cx-330*u,cy),(cx+330*u,cy),(120,116,108),2*u,20*u,9*u); kes(d,(cx,cy-300*u),(cx,cy+262*u),(120,116,108),2*u,20*u,9*u); makine(d,cx,cy,k,MUR,3.4*u)
    ok(d,(cx-1.06*k,cy+1.46*k),(cx+1.06*k,cy+1.46*k),MUR,2.6*u); d.rectangle([cx-52*u,cy+1.46*k-20*u,cx+52*u,cy+1.46*k+20*u],fill=(232,221,192)); yazi(d,(cx,cy+1.46*k),"Ø 220",yt(OS,30*u),MUR)
    ok(d,(cx-1.80*k,cy-1.28*k),(cx-1.80*k,cy+1.32*k),MUR,2.6*u); t = Image.new("L",(int(110*u),int(44*u)),0); yazi(ImageDraw.Draw(t),(55*u,22*u),"265 cm",yt(OS,30*u),255); t = t.rotate(90,expand=True); im.paste(Image.new("RGB",t.size,(232,221,192)),(int(cx-1.80*k-t.size[0]/2),int(cy-t.size[1]/2))); im.paste(Image.new("RGB",t.size,MUR),(int(cx-1.80*k-t.size[0]/2),int(cy-t.size[1]/2)),t)
    for n,(x,y),(tx,ty) in ((1,(0.74,0.72),(1.86,1.45)),(2,(1.50,0.30),(1.98,0.72)),(3,(0.08,0.02),(1.98,-0.10)),(4,(1.10,-1.26),(1.86,-0.98))):
        d.line([(cx+x*k,cy-y*k),(cx+tx*k,cy-ty*k)],fill=MUR,width=int(2.4*u)); d.ellipse([cx+x*k-5*u,cy-y*k-5*u,cx+x*k+5*u,cy-y*k+5*u],fill=MUR); r = 22*u; d.ellipse([cx+tx*k-r,cy-ty*k-r,cx+tx*k+r,cy-ty*k+r],outline=MUR,width=int(3*u),fill=(236,226,198)); yazi(d,(cx+tx*k,cy-ty*k),str(n),yt(OSB,28*u),MUR)
    # sağ sütun: parça listesi + Şekil 2 (bobin kesiti)
    L = [("1","twin ring gyroscope"),("2","copper coil, 340 turns"),("3","time core"),("4","platform (one person)")] if en else [("1","çift halkalı jiroskop"),("2","bakır bobin, 340 sarım"),("3","zaman çekirdeği"),("4","platform (bir kişilik)")]
    for i,(a,b) in enumerate(L): y = (356+i*44)*u; yazi(d,(862*u,y),a+" —",yt(OSB,30*u),MUR,"lm"); yazi(d,(918*u,y),b,yt(PH,35*u),MUR,"lm")
    x0,y0 = 930*u,680*u
    for i in range(8): d.rounded_rectangle([x0-70*u,y0-112*u+i*28*u,x0+70*u,y0-92*u+i*28*u],10*u,outline=MUR,width=int(3*u)); [d.line([(x0-60*u+j*26*u,y0-94*u+i*28*u),(x0-46*u+j*26*u,y0-110*u+i*28*u)],fill=MUR,width=int(1.8*u)) for j in range(5)]
    d.rectangle([x0-26*u,y0-140*u,x0+26*u,y0+132*u],outline=MUR,width=int(3*u)); yazi(d,(1010*u,600*u),"Fig. 2 — coil" if en else "Şekil 2 — bobin",yt(CP,25*u),GRI,"lm"); yazi(d,(1010*u,634*u),"(tape: 3 rolls)" if en else "(koli bandı: 3 rulo)",yt(CP,23*u),GRI,"lm")
    yazi(d,(74*u,h-70*u),"Fig. 1 — Twin ring assembly, front view" if en else "Şekil 1 — Çift halkalı düzenek, önden görünüş",yt(CPB,26*u),GRI,"lm")
    # kahve lekesi ve kaşe
    lk = Image.new("L",(w,h),0); q = ImageDraw.Draw(lk); q.ellipse([742*u,790*u,902*u,946*u],outline=130,width=int(9*u)); q.ellipse([738*u,784*u,896*u,940*u],outline=60,width=int(4*u)); lk = ImageChops.multiply(lk.filter(ImageFilter.GaussianBlur(1.6*u)),gur(w,h,w/22,110)); im.paste(Image.new("RGB",(w,h),(112,66,30)),(0,0),lk)
    kase(im,1130*u,846*u,int(330*u),int(190*u),"WAIT" if en else "BEKLEYİN","14 APR 1978" if en else "14 NİSAN 1978",8)
    # kat izleri
    d = ImageDraw.Draw(im,"RGBA")
    for x in (w/2,): d.line([(x,0),(x,h)],fill=(90,70,40,44),width=int(3*u)); d.line([(x+4*u,0),(x+4*u,h)],fill=(255,250,230,70),width=int(3*u))
    d.line([(0,h/2),(w,h/2)],fill=(90,70,40,44),width=int(3*u)); d.line([(0,h/2+4*u),(w,h/2+4*u)],fill=(255,250,230,70),width=int(3*u)); bitir(im,"patent"+en*"_en")
def simsek(d, cx, cy, k, renk): d.polygon([(cx+x*k,cy+y*k) for x,y in ((.10,-1.),(-.46,.10),(-.06,.10),(-.20,1.),(.50,-.22),(.08,-.22),(.36,-1.))],fill=renk)
def levha(en):
    w,h = 900*S,640*S; u = w/900; im = Image.new("RGB",(w,h),(236,180,26)); d = ImageDraw.Draw(im); K = (22,20,20)
    d.rounded_rectangle([20*u,20*u,w-20*u,h-20*u],34*u,outline=K,width=int(15*u))
    cx,cy,r = 206*u,296*u,140*u; d.polygon([(cx,cy-r*1.12),(cx-r*1.02,cy+r*0.72),(cx+r*1.02,cy+r*0.72)],fill=K); d.polygon([(cx,cy-r*0.84),(cx-r*0.78,cy+r*0.58),(cx+r*0.78,cy+r*0.58)],fill=(244,196,44)); simsek(d,cx,cy+r*0.06,r*0.50,K)
    a,b = ("HIGH","VOLTAGE") if en else ("YÜKSEK","GERİLİM"); yazi(d,(600*u,186*u),a,yt(OSB,170*u),K,"mm",0,430*u); yazi(d,(600*u,366*u),b,yt(OSB,170*u),K,"mm",0,430*u)
    d.rectangle([56*u,494*u,w-56*u,586*u],fill=(168,28,24)); yazi(d,(w/2,539*u),"DANGER — DO NOT TOUCH" if en else "TEHLİKE — DOKUNMA",yt(OSB,64*u),(250,240,214),"mm",5*u,730*u)
    g = gur(w,h,w/9,80); im = Image.blend(im, ImageChops.overlay(im,Image.merge("RGB",(g,)*3)),0.25)
    # emaye atıkları (delik ve kenar çevresi)
    m = Image.new("L",(w,h),0); q = ImageDraw.Draw(m)
    for (x,y,r) in [(52,52,24),(848,52,30),(52,588,20),(848,588,26),(450,8,22),(900,330,26),(6,420,18),(700,636,20)]:
        n = 26; q.polygon([((x+math.cos(TAU*i/n)*r*rn.uniform(.55,1.25))*u,(y+math.sin(TAU*i/n)*r*rn.uniform(.55,1.25))*u) for i in range(n)],fill=255)
    hl = m.filter(ImageFilter.GaussianBlur(9*u)).point(lambda v: min(255,int(v*1.2))); im.paste(Image.new("RGB",(w,h),(104,52,22)),(0,0),hl); im.paste(Image.new("RGB",(w,h),(44,30,26)),(0,0),m); d = ImageDraw.Draw(im,"RGBA")
    for x in (52,848): d.polygon([((x-8)*u,60*u),((x+8)*u,60*u),((x+4)*u,230*u),((x-2)*u,250*u)],fill=(104,52,22,70))
    bitir(im,"levha"+en*"_en")
def takvim(en):
    w,h = 920*S,1320*S; u = w/920; im = kagit(w,h,(240,233,212),0.55,0.6); d = ImageDraw.Draw(im); H1 = 560
    # resim: Boğaz'da akşam (düz renkli taş baskı)
    g = Image.new("RGB",(1,int(H1*u))); [g.putpixel((0,y),tuple(int(a+(b-a)*t) for a,b in zip((238,150,74),(248,214,140)))) for y in range(int(H1*u)) for t in (y/(H1*u*0.66),) if t <= 1]; [g.putpixel((0,y),tuple(int(a+(b-a)*t) for a,b in zip((226,140,92),(60,110,122)))) for y in range(int(H1*u*0.66),int(H1*u)) for t in ((y/(H1*u)-0.66)/0.34,)]
    rs = g.resize((int(w-80*u),int(H1*u))); q = ImageDraw.Draw(rs); W1 = rs.size[0]; hz = H1*u*0.66; q.ellipse([W1*.60-92*u,hz-150*u,W1*.60+92*u,hz+34*u],fill=(252,232,176))
    for i in range(3):
        c = [(206,116,84),(152,84,80),(84,62,78)][i]; nk = [(0,hz)]+[(x*u, hz-(40+34*i*0.4+46*math.sin(x*0.006*(1+.4*i)+i*2.1)+18*math.sin(x*0.017+i))*u*(1-.18*i)) for x in range(0,860,10)]+[(W1,hz)]; q.polygon(nk,fill=c)
    dk = (52,44,60)
    for cx,k in ((210,1.),):       # kubbeler ve minareler
        for r,x in ((58,0),(34,-62),(34,62),(22,-98),(22,98)): q.pieslice([(cx+x-r)*u,hz-(r*0.9+26)*u,(cx+x+r)*u,hz+(r*0.9-26)*u],180,360,fill=dk)
        q.rectangle([(cx-122)*u,hz-28*u,(cx+122)*u,hz],fill=dk)
        for x in (-140,-104,104,140): q.polygon([((cx+x-5)*u,hz),((cx+x-4)*u,hz-128*u),((cx+x)*u,hz-156*u),((cx+x+4)*u,hz-128*u),((cx+x+5)*u,hz)],fill=dk)
    q.rectangle([0,hz-1*u,W1,hz+4*u],fill=(70,64,82))
    for i in range(26): y = hz+(8+i*7)*u; a = 90-i*2.6; x = W1*.60+rn.uniform(-14,14)*u; q.line([(x-a*u*rn.uniform(.5,1),y),(x+a*u*rn.uniform(.5,1),y)],fill=(250,206,132),width=int(3*u))
    fx,fy = 520*u,hz+64*u; q.polygon([(fx-120*u,fy),(fx+120*u,fy),(fx+100*u,fy+26*u),(fx-104*u,fy+26*u)],fill=(40,36,48)); q.rectangle([fx-90*u,fy-22*u,fx+84*u,fy],fill=(236,224,196)); q.rectangle([fx-60*u,fy-40*u,fx+50*u,fy-20*u],fill=(236,224,196)); q.polygon([(fx-10*u,fy-40*u),(fx+14*u,fy-40*u),(fx+12*u,fy-82*u),(fx-8*u,fy-82*u)],fill=(188,60,40)); q.rectangle([fx-9*u,fy-82*u,fx+13*u,fy-72*u],fill=(40,36,48))
    [q.ellipse([(fx+(20+i*22)*u-(9+i*5)*u),fy-(92+i*9)*u-(7+i*4)*u,(fx+(20+i*22)*u+(9+i*5)*u),fy-(92+i*9)*u+(7+i*4)*u],fill=(208,140,108)) for i in range(4)]; [q.rectangle([fx-(80-i*19)*u,fy-15*u,fx-(70-i*19)*u,fy-6*u],fill=(60,70,84)) for i in range(8)]
    n = gur(*rs.size,3,40); rs = Image.blend(rs,ImageChops.overlay(rs,Image.merge("RGB",(n,)*3)),0.3); im.paste(rs,(int(40*u),int(56*u))); d.rectangle([40*u,56*u,w-40*u,(56+H1)*u],outline=(70,50,44),width=int(3*u))
    # koyu bant: yıl
    y0 = 640; d.rectangle([40*u,y0*u,w-40*u,(y0+128)*u],fill=(112,22,24)); yazi(d,(72*u,(y0+62)*u),"APRIL" if en else "NİSAN",yt(OSB,84*u),(246,234,206),"lm",5*u); yazi(d,(w-70*u,(y0+62)*u),"1977",yt(OSB,108*u),(246,234,206),"rm",4*u)
    gn = ["MON","TUE","WED","THU","FRI","SAT","SUN"] if en else ["PZT","SAL","ÇAR","PER","CUM","CMT","PAZ"]; X = lambda c: (104+c*118.6)*u
    for i,a in enumerate(gn): yazi(d,(X(i),812*u),a,yt(OS,34*u),KIR if i == 6 else MUR)
    d.line([(52*u,842*u),(w-52*u,842*u)],fill=MUR,width=int(3*u))
    for g_ in range(1,31):
        s = g_-1+4; c,r = s%7,s//7; x,y = X(c),(898+r*88)*u; yazi(d,(x,y),str(g_),yt(OSB if c == 6 else OS,60*u),KIR if c in (6,) or g_ == 23 else MUR)
        if g_ < 22 and g_ > 3: cizgi(d,[(x-26*u,y+22*u),(x+24*u,y-20*u)],(60,74,120),4*u,3*u)
        if g_ == 22:
            for k in range(2): cizgi(d,yay(x,y+3*u,(54+k*5)*u,(44-k*4)*u,-70+k*20,310,50,0.12*k),(190,24,26),7*u,1.6*u)
    bitir(im,"takvim"+en*"_en")
def notlar(en):
    M = (34,48,104); S_ = (28,28,32); K = (178,28,30); L = []
    def not_(w,h,renk,cizgili=False): w,h = w*S,h*S; im = kagit(w,h,renk,0.28,0.25); d = ImageDraw.Draw(im); [d.line([(0,y),(w,y)],fill=tuple(int(c*0.86) for c in renk),width=S) for y in range(int(58*S),h,int(34*S))] if cizgili else None; L.append(im); return im,d,S
    KR,SR,MV,AK = (242,234,212),(240,214,106),(190,214,226),(246,243,232)
    # 0: 1453?
    im,d,u = not_(420,360,SR); el(im,(40*u,130*u),"1453?",yt(CVB,190*u),K,5); cizgi(d,[(60*u,228*u),(330*u,204*u)],K,7*u,4*u); el(im,(56*u,292*u),"why there?!" if en else "neden orası?!",yt(CV,72*u),M,3)
    # 1: makine eskizi (büyük)
    im,d,u = not_(640,560,AK); makine(d,320*u,280*u,128*u,M,3.2*u,1.6*u); el(im,(20*u,46*u),"plan no. 7" if en else "taslak no. 7",yt(CVB,78*u),K,2); el(im,(400*u,500*u),"340 turns" if en else "340 sarım",yt(CVB,72*u),M,-3); ok(d,(560*u,470*u),(512*u,360*u),M,3*u,False)
    # 2: denklem
    im,d,u = not_(460,330,KR,True); el(im,(28*u,104*u),"E = mc² (?)",yt(CVB,112*u),M,2); el(im,(34*u,206*u),"m = 78 kg (Tolga)" if False else ("m = me = 78 kg" if en else "m = 78 kg"),yt(CVB,96*u),M,1); el(im,(34*u,276*u),"blows the fuse!" if en else "sigorta atar!",yt(CVB,92*u),K,1)
    # 3: t = ?
    im,d,u = not_(340,330,MV); el(im,(36*u,120*u),"t = ?",yt(CVB,128*u),S_,-4); el(im,(40*u,226*u),"t = −40 yrs ✓" if False else ("t = now − 40" if en else "şimdi − 40"),yt(CVB,80*u),M,-2); el(im,(40*u,284*u),"(or + 40?)" if en else "ya da + 40?",yt(CVB,72*u),K,-2)
    # 4: yapılacaklar
    im,d,u = not_(380,500,KR,True); el(im,(30*u,44*u),"TO DO" if en else "YAPILACAK",yt(CVB,72*u),K,1)
    for i,(t,v) in enumerate((("fuse 30 A",1),("tape × 3",1),("roasted chickpeas",1),("oil the shutter",0),("call the patent office",0),("save time",0)) if en else (("sigorta 30 A",1),("koli bandı × 3",1),("leblebi",1),("kepengi yağla",0),("patent dairesini ara",0),("zamanı kurtar",0))):
        y = (124+i*62)*u; d.rectangle([34*u,y-16*u,64*u,y+14*u],outline=M,width=3*S); el(im,(74*u,y),t,yt(CV,50*u if len(t) > 16 else 58*u),M,0); 
        if v: cizgi(d,[(38*u,y-4*u),(48*u,y+10*u),(74*u,y-30*u)],K,5*u,1.5*u)
    # 5: grafik
    im,d,u = not_(440,340,AK); ok(d,(50*u,290*u),(410*u,290*u),S_,4*u,False); ok(d,(50*u,290*u),(50*u,36*u),S_,4*u,False); cizgi(d,[((50+x)*u,(286-0.0021*x*x-22*math.sin(x*.05)*(x/330))*u) for x in range(0,330,6)],K,6*u,1.5*u); el(im,(300*u,262*u),"rpm" if en else "devir",yt(CVB,66*u),M); el(im,(66*u,56*u),"time" if en else "zaman",yt(CVB,66*u),M); el(im,(66*u,126*u),"here!!" if en else "burası!",yt(CVB,72*u),K,6); ok(d,(268*u,136*u),(318*u,130*u),K,4*u,False)
    # 6: surlar eskizi
    im,d,u = not_(560,360,KR); Y = 250
    for i in range(4):
        x = 40+i*128; cizgi(d,[(x*u,Y*u),(x*u,110*u),((x+56)*u,110*u),((x+56)*u,Y*u)],S_,4*u,1.5*u); cizgi(d,[(x*u,110*u)]+[((x+j*9.3)*u,(110-(16 if j%2 else 0))*u) for j in range(7)]+[((x+56)*u,110*u)],S_,3*u,1*u)
        if i < 3: cizgi(d,[((x+56)*u,162*u)]+[((x+56+j*12)*u,(162-(12 if j%2 else 0))*u) for j in range(7)],S_,3*u,1*u)
    cizgi(d,[(20*u,Y*u),(540*u,(Y+4)*u)],S_,4*u,2*u); el(im,(30*u,302*u),"Constantinople, 29 May" if en else "29 Mayıs 1453",yt(CVB,96*u),M,1); el(im,(330*u,50*u),"DON'T GO!" if en else "GİTME!",yt(CVB,92*u),K,4)
    # 7: telefon
    im,d,u = not_(330,250,SR); el(im,(16*u,50*u),"fuse box:" if en else "sigortacı:",yt(CVB,76*u),S_,2); el(im,(16*u,120*u),"0212 · · ·",yt(CVB,92*u),M,2); el(im,(16*u,188*u),"never came" if en else "gelmedi!",yt(CVB,76*u),K,2)
    # 8: halka hesabı
    im,d,u = not_(420,430,MV,True); cizgi(d,yay(210*u,160*u,120*u,120*u,0,360,60),M,5*u,1.5*u); cizgi(d,yay(210*u,160*u,86*u,86*u,0,360,60),M,4*u,1.5*u); ok(d,(210*u,160*u),(322*u,118*u),K,4*u,False); el(im,(150*u,196*u),"r = 1,02 m",yt(CV,46*u),K,0); el(im,(26*u,330*u),"speed × 3 = noise" if en else "hız×3 = gürültü",yt(CVB,88*u),M,1); el(im,(26*u,394*u),"(earplugs!)" if en else "kulak tıkacı!",yt(CVB,72*u),M,1)
    # 9: leblebi
    im,d,u = not_(330,300,AK); el(im,(12*u,50*u),"Chickpea law" if en else "LEBLEBİ:",yt(CVB,80*u),S_,1); el(im,(12*u,122*u),"what falls" if en else "yere düşen",yt(CVB,80*u),M,1); el(im,(12*u,184*u),"goes back" if en else "geri gelir",yt(CVB,80*u),M,1); el(im,(12*u,244*u),"in time." if en else "zamanla.",yt(CVB,80*u),M,1)
    for i,im in enumerate(L): bitir(im,f"not{i}"+en*"_en")
def cerceve():
    """fotoğrafı eksik çerçeve: sararmış mukavva, güneş görmemiş koyu dikdörtgen iz, köşebent yerleri"""
    w,h = 1184*S,864*S; u = w/1184; im = kagit(w,h,(206,182,134),0.75,1.4); d = ImageDraw.Draw(im); a,b,c,e = 212*u,150*u,w-212*u,h-196*u
    iz = Image.new("L",(w,h),0); ImageDraw.Draw(iz).rectangle([a,b,c,e],fill=255); iz = iz.filter(ImageFilter.GaussianBlur(3*u)); ic_ = kagit(w,h,(226,214,182),0.10,0.15); im = Image.composite(ic_,im,iz)
    k = Image.new("L",(w,h),0); ImageDraw.Draw(k).rectangle([a-2*u,b-2*u,c+2*u,e+2*u],outline=150,width=int(3*u)); im.paste(Image.new("RGB",(w,h),(116,84,46)),(0,0),k.filter(ImageFilter.GaussianBlur(1.6*u))); d = ImageDraw.Draw(im,"RGBA")
    # paspartu çizgileri ve yapışkan bant artığı
    d.rectangle([120*u,82*u,w-120*u,h-124*u],outline=(150,116,70,120),width=int(3*u)); d.rectangle([110*u,72*u,w-110*u,h-114*u],outline=(150,116,70,70),width=int(2*u)); d.polygon([(560*u,b+30*u),(664*u,b+24*u),(668*u,b+70*u),(562*u,b+74*u)],fill=(196,160,92,70)); bitir(im,"cerceve")
def pirinc():
    w,h = 420*S,110*S; im = Image.new("RGB",(w,h),(176,134,62)); d = ImageDraw.Draw(im); u = w/420; d.rounded_rectangle([6*u,6*u,w-6*u,h-6*u],12*u,outline=(96,66,24),width=int(3*u)); yazi(d,(w/2,h/2),"1977",yt(OSB,72*u),(70,44,16),"mm",10*u); bitir(im,"plaka")
def kilim():
    """eski Anadolu kilimi: bordürde kurt izi, göbekte basamaklı üç baklava; solgun, tezgâh önünde ayakla aşınmış, bir ucunda yağ lekesi"""
    w,h = 1500,900; K,L_,M,H,Y = (142,44,34),(38,58,84),(48,40,38),(214,196,156),(186,132,52); im = Image.new("RGB",(w,h),K); d = ImageDraw.Draw(im); b = 15
    def bas(cx,cy,n,renk,bx=b,by=b):      # basamaklı baklava
        for i in range(-n,n+1): g = (n-abs(i))*bx+bx/2; d.rectangle([cx-g,cy+i*by-by/2,cx+g,cy+i*by+by/2-0.5],fill=renk)
    d.rectangle([0,0,w,h],fill=M); d.rectangle([22,22,w-22,h-22],fill=H)
    for x in range(36,w-36,60):
        for y in (64,h-64): d.polygon([(x,y+22),(x+30,y-22),(x+60,y+22)],fill=L_ if (x//60)%2 else K)
    for y in range(110,h-110,60):
        for x in (64,w-64): d.polygon([(x-22,y),(x+22,y+30),(x-22,y+60)],fill=L_ if (y//60)%2 else K)
    d.rectangle([104,104,w-104,h-104],fill=M); d.rectangle([114,114,w-114,h-114],fill=K)
    for cx in (345,750,1155): bas(cx,h/2,20,H,9.6,15); bas(cx,h/2,18,L_,9.6,15); bas(cx,h/2,13,Y,9.6,15); bas(cx,h/2,10,K,9.6,15); bas(cx,h/2,6,H,9.6,15); bas(cx,h/2,3,M,9.6,15)
    for cx in (142,547,953,1358):
        for cy in (190,h-190): bas(cx,cy,5,H,7,10); bas(cx,cy,3,L_,7,10)
    for x in range(190,w-150,90):
        for y in (140,h-140): d.rectangle([x-13,y-5,x+13,y+5],fill=Y); d.rectangle([x-5,y-13,x+5,y+13],fill=Y)
    # dokuma: atkı çizgileri, abraj (yatay renk dalgası), solma, aşınma, leke
    at = Image.effect_noise((w,h//3),46).resize((w,h),Image.NEAREST).filter(ImageFilter.GaussianBlur(0.8)); im = Image.blend(im,ImageChops.overlay(im,Image.merge("RGB",(at,)*3)),0.42)
    ab = Image.effect_noise((3,h//26),70).resize((w,h),Image.BICUBIC); im = Image.blend(im,ImageChops.overlay(im,Image.merge("RGB",(ab,)*3)),0.38); im = Image.blend(im,Image.new("RGB",(w,h),(122,100,78)),0.27)
    a = Image.new("L",(w,h),0); ImageDraw.Draw(a).ellipse([430,150,1090,h-40],fill=150); a = a.filter(ImageFilter.GaussianBlur(110)); n = gur(w,h,9,80); a = ImageChops.multiply(a,n); im = Image.composite(Image.new("RGB",(w,h),(166,146,116)),im,a)
    k = Image.new("L",(w,h),0); e = ImageDraw.Draw(k); [e.ellipse([x-r,y-r*0.8,x+r,y+r*0.8],fill=v) for x,y,r,v in ((1240,650,70,170),(1300,700,40,150),(1180,720,16,190),(260,210,34,90))]; im = Image.composite(Image.new("RGB",(w,h),(34,28,24)),im,k.filter(ImageFilter.GaussianBlur(9)))
    im.save(O+"kilim.png"); print("kilim",flush=True)
ET = {}
def ortala(p, s_, u):      # kavanoz yazısı ortalı ve kenardan pay bırakır: silindire sarılınca son harf kesiliyordu
    m = Image.new("L",(600*u,400*u),0); el(m,(120*u,200*u),s_,yt(CVB,86*u),(255,255,255),0,0.02); m = m.crop(m.getbbox())      # mürekkebin kendi sınırından ortalanır: eğik yazı sağa ve aşağı kaçıyordu
    k = min(138*u/m.size[0],52*u/m.size[1]); m = m.resize((int(m.size[0]*k),int(m.size[1]*k)),Image.LANCZOS); p.paste((30,36,70),(int(100*u-m.size[0]/2),int(71*u-m.size[1]/2)),m)
def etiketler():
    """etiket.png: 3072×3072, küçük etiketlerin hepsi; yerleri etiket.json (u0,v0,u1,v1; v aşağıdan)"""
    import json; w = 3072; im = Image.new("RGB",(w,w),(120,100,70)); kon = [8,8,0]
    def koy(ad,p):
        p = p.resize((p.size[0]//S,p.size[1]//S),Image.LANCZOS); a,b = p.size
        if kon[0]+a+8 > w: kon[0] = 8; kon[1] += kon[2]+10; kon[2] = 0
        x,y = kon[0],kon[1]; im.paste(p,(x,y)); kon[0] += a+10; kon[2] = max(kon[2],b); assert y+b < w, ad; ET[ad] = ((x+1.5)/w,1-(y+b-1.5)/w,(x+a-1.5)/w,1-(y+1.5)/w)
    def kart(a,b,renk,f): p = kagit(a*S,b*S,renk,0.5,0.4); f(p,ImageDraw.Draw(p),S); return p
    # kavanoz ve çekmece etiketleri
    for t in ("VİDA M4","SOMUN","PUL","RONDELA","KLEMENS","YAY","LEHİM","DİRENÇ","CIVATA","BİLYE","PABUÇ","FİŞ","PİM"):
        def f(p,d,u,t=t): d.rounded_rectangle([8*u,8*u,p.size[0]-8*u,p.size[1]-8*u],10*u,outline=(150,30,26),width=4*u); d.line([(8*u,38*u),(p.size[0]-8*u,38*u)],fill=(150,30,26),width=2*u); ortala(p,t.split()[0],u)
        koy("kav_"+t.split()[0],kart(200,112,(240,232,208),f))
    # koli yazıları (kalın keçeli kalem)
    for ad,t,a in (("bobin","BOBİN",1),("evrak","EVRAK 1974",1),("lamba","LAMBA",1),("kablo","KABLO",1),("saat","SAAT PARÇASI",1),("kis","KIŞ LASTİĞİ",1),("tente","TENTE",1),("atma","ATMA! (LAZIM)",1),("ucmaz","UÇMAZ",1),("soba","SOBA BORUSU",1),("yazlik","YAZLIK",1),("fis","FİŞLER",1),("hurda","HURDA",1),("boru","BORU",1)):
        p = Image.new("RGB",(int(yt(PH,110*S).getlength(t)+(60+9*len(t))*S),150*S),(216,196,154)); el(p,(8*S,80*S),t,yt(PH,110*S),(28,24,24),0,0.03,9*S)
        if ad == "atma": p = Image.new("RGB",(430*S,240*S),(216,196,154)); el(p,(10*S,74*S),"ATMA!",yt(PH,118*S),(150,28,22),0,0.03,9*S); el(p,(10*S,180*S),"LAZIM",yt(PH,92*S),(28,24,24),0,0.03,9*S)
        if ad in ("saat","soba"): p = Image.new("RGB",(480*S,230*S),(216,196,154)); [el(p,(10*S,(66+i*100)*S),q_,yt(PH,104*S),(28,24,24),0,0.03,9*S) for i,q_ in enumerate(t.split())]
        koy("koli_"+ad,p)
    # dergi kapakları
    for i,(t,al,r1,r2) in enumerate((("RADYO","amatör · sayı 41",(188,58,40),(240,214,150)),("BİLİM","ve gelecek",(28,84,110),(236,226,196)),("ELEKTRİK","teknik mecmua",(216,160,44),(40,44,60)),("USTA","elişi · tamir",(66,104,70),(238,226,190)))):
        p = Image.new("RGB",(300*S,400*S),r1); d = ImageDraw.Draw(p); u = S; d.rectangle([0,0,300*u,96*u],fill=r2); yazi(d,(150*u,48*u),t,yt(OSB,74*u if len(t) < 7 else 60*u),r1,"mm",2*u); yazi(d,(150*u,116*u),al,yt(OS,24*u),r2)
        cx,cy = 150*u,250*u
        if i == 0: d.rounded_rectangle([50*u,180*u,250*u,330*u],16*u,fill=r2); [d.line([(66*u,(200+j*18)*u),(150*u,(200+j*18)*u)],fill=r1,width=5*u) for j in range(7)]; d.ellipse([170*u,196*u,232*u,258*u],outline=r1,width=7*u); d.line([(201*u,227*u),(220*u,206*u)],fill=r1,width=5*u); d.line([(80*u,180*u),(30*u,130*u)],fill=r2,width=5*u)
        elif i == 1: [d.ellipse([cx-r*u,cy-r*0.4*u,cx+r*u,cy+r*0.4*u],outline=r2,width=5*u) for r in (110,)]; cizgi(d,yay(cx,cy,110*u,44*u,0,360,60,1.05),r2,5*u); cizgi(d,yay(cx,cy,110*u,44*u,0,360,60,-1.05),r2,5*u); d.ellipse([cx-18*u,cy-18*u,cx+18*u,cy+18*u],fill=r2)
        elif i == 2: simsek(d,cx,cy,110*u,r2)
        else: d.rectangle([140*u,190*u,160*u,350*u],fill=r2); d.rounded_rectangle([90*u,170*u,215*u,210*u],8*u,fill=(200,196,186))
        yazi(d,(150*u,380*u),"5 LİRA",yt(OSB,26*u),r2); n = gur(*p.size,3,40); p = Image.blend(p,ImageChops.overlay(p,Image.merge("RGB",(n,)*3)),0.35); koy(f"dergi{i}",p)
    # teneke / yağ / boya / bant / çakıl
    def ten(a,b,r1,r2,t,al,koy_):
        p = Image.new("RGB",(a*S,b*S),r1); d = ImageDraw.Draw(p); d.rectangle([0,b*.26*S,a*S,b*.74*S],fill=r2); yazi(d,(a*S/2,b*.46*S),t,yt(OSB,b*.30*S),r1,"mm",0,a*S*.86); yazi(d,(a*S/2,b*.66*S),al,yt(OS,b*.10*S),r1); n = gur(*p.size,4,60); p = Image.blend(p,ImageChops.overlay(p,Image.merge("RGB",(n,)*3)),0.4); koy(koy_,p)
    ten(420,300,(24,70,60),(238,190,60),"MOTOR YAĞI","20 W 50 · 1 litre","yag"); ten(420,300,(150,34,28),(240,230,204),"BOYA","petrol mavisi · 1 kg","boya0"); ten(420,300,(38,72,112),(240,230,204),"ASTAR","gri · 1 kg","boya1"); ten(420,300,(196,150,60),(64,40,28),"VERNİK","parlak · 1 kg","boya2"); ten(420,300,(222,214,192),(150,34,28),"GRES","rulman için","gres")
    # radyo kadranı
    p = Image.new("RGB",(700*S,220*S),(255,226,160)); d = ImageDraw.Draw(p); u = S
    for r_,(y,ad) in enumerate(((60,"UD"),(120,"OD"),(180,"KD"))):
        yazi(d,(34*u,y*u),ad,yt(OSB,30*u),(120,40,24)); d.line([(70*u,(y+18)*u),(680*u,(y+18)*u)],fill=(70,40,24),width=2*u)
        for i,t in enumerate((["150","180","210","240","280"],["ANKARA","İZMİR","İSTANBUL","SOFYA","ROMA"],["6","9","12","15","18"])[r_]): yazi(d,((130+i*122)*u,(y-2)*u),t,yt(OS,26*u),(70,40,24)); [d.line([((100+i*122+j*20)*u,(y+18)*u),((100+i*122+j*20)*u,(y+(8 if j%3 else 2))*u)],fill=(70,40,24),width=2*u) for j in range(6)]
    koy("radyo",p)
    # kepenk kutusundaki üretici levhası; sövedeki emaye uyarı
    p = Image.new("RGB",(680*S,200*S),(36,52,60)); d = ImageDraw.Draw(p); u = S; d.rounded_rectangle([10*u,10*u,670*u,190*u],12*u,outline=(206,196,166),width=5*u); yazi(d,(340*u,76*u),"EMEK KEPENK",yt(OSB,92*u),(214,204,174),"mm",3*u); yazi(d,(340*u,150*u),"KARAKÖY · 1968 · No. 214",yt(OS,40*u),(196,186,156),"mm",2*u); n = gur(*p.size,4,50); p = Image.blend(p,ImageChops.overlay(p,Image.merge("RGB",(n,)*3)),0.55); koy("kutu_ad",p)
    p = Image.new("RGB",(300*S,440*S),(232,226,206)); d = ImageDraw.Draw(p); d.rounded_rectangle([8*u,8*u,292*u,432*u],18*u,outline=(168,30,24),width=9*u); d.ellipse([62*u,44*u,238*u,220*u],outline=(168,30,24),width=17*u); d.rectangle([92*u,122*u,190*u,142*u],fill=(40,38,36)); d.rectangle([190*u,122*u,206*u,142*u],fill=(206,120,40)); d.line([(90*u,72*u),(210*u,192*u)],fill=(168,30,24),width=15*u); yazi(d,(150*u,278*u),"SİGARA",yt(OSB,70*u),(168,30,24),"mm",2*u); yazi(d,(150*u,370*u),"İÇİLMEZ",yt(OSB,64*u),(168,30,24),"mm",2*u); n = gur(*p.size,4,40); p = Image.blend(p,ImageChops.overlay(p,Image.merge("RGB",(n,)*3)),0.5); koy("sigara",p)
    # panel yazıları
    for ad,t,a in (("hedef","HEDEF YIL",460),("guc","GÜÇ",170),("faz","FAZ",170),("devir","DEVİR",200),("kapak","ZAMANATÖR 3000 · MOD. 7",640)):
        b = 70 if a > 300 else 92; p = Image.new("RGB",(a*S,b*S),(28,30,32)); d = ImageDraw.Draw(p); yazi(d,(a*S/2,(35 if a > 300 else 44)*S),t,yt(OSB,(44 if a > 300 else 58)*S),(236,230,212),"mm",(4 if a > 300 else 1)*S); koy("pl_"+ad,p)
    # sütun kadranı: rakamlar, kırmızı bölge, birim; panel ampermetresi (yazısız: birim simgesi)
    p = Image.new("RGB",(640*S,640*S),(239,230,204)); d = ImageDraw.Draw(p); u = S*640/257.; c = 320*S; d.arc([c-117*u,c-117*u,c+117*u,c+117*u],-90+72,-90+120,fill=(178,34,26),width=int(9*u))      # 257 birim = kadran çapı (mm)
    for i in range(41):
        a = math.radians(-120+6*i); b = i%10 == 0; m = i%5 == 0; r0 = 96 if b else 101 if m else 106; kl = (168,28,24) if i > 32 else (30,30,32); d.line([(c+math.sin(a)*r0*u,c-math.cos(a)*r0*u),(c+math.sin(a)*(117 if i <= 32 else 108)*u,c-math.cos(a)*(117 if i <= 32 else 108)*u)],fill=kl,width=int((4.6 if b else 3.0 if m else 1.8)*u))
    for i,t in enumerate(("0","10","20","30","40")): a = math.radians(-120+60*i); yazi(d,(c+math.sin(a)*74*u,c-math.cos(a)*74*u),t,yt(OSB,32*u),(168,28,24) if i == 4 else (30,30,32))
    yazi(d,(c,c+50*u),"kV",yt(OSB,28*u),(30,30,32)); d.line([(c-20*u,c+70*u),(c+20*u,c+70*u)],fill=(30,30,32),width=int(2.4*u)); d.ellipse([c-124*u,c-124*u,c+124*u,c+124*u],outline=(120,104,72),width=int(1.6*u)); n = gur(*p.size,3,30); p = Image.blend(p,ImageChops.overlay(p,Image.merge("RGB",(n,)*3)),0.14); koy("kadran",p)
    p = Image.new("RGB",(438*S,258*S),(239,230,204)); d = ImageDraw.Draw(p); u = 3*S; X,Y_ = 73*u,83*u
    for i in range(26):
        a = math.radians(-50+4*i); b = i%5 == 0; d.line([(X+math.sin(a)*(60 if b else 64)*u,Y_-math.cos(a)*(60 if b else 64)*u),(X+math.sin(a)*70*u,Y_-math.cos(a)*70*u)],fill=(168,28,24) if i > 19 else (30,30,32),width=int((1.6 if b else 0.9)*u))
        if b: yazi(d,(X+math.sin(a)*51*u,Y_-math.cos(a)*51*u),str(i*2),yt(OSB,10*u),(168,28,24) if i > 19 else (30,30,32))
    yazi(d,(X,Y_-25*u),"A",yt(OSB,15*u),(30,30,32)); koy("amper",p)
    # eskiz (tezgâhta açık duran), el feneri kutusu, kibrit, koli bandı göbeği
    def es(p,d,u): makine(d,270*u,200*u,92*u,(34,48,104),2.4*u,1.2*u); el(p,(330*u,52*u),"bobin: 340",yt(CVB,40*u),(178,28,30),2); el(p,(22*u,366*u),"kol çekilince:  + 40 yıl ?",yt(CVB,46*u),(34,48,104),1); el(p,(420*u,330*u),"40 yıl!",yt(CVB,70*u),(178,28,30),6)
    koy("eskiz",kart(600,410,(246,243,232),es)); 
    def ds(p,d,u): [d.line([(0,(40+i*22)*u),(420*u,(40+i*22)*u)],fill=(196,206,214),width=u) for i in range(24)]; [el(p,(20*u,(52+i*44)*u),t,yt(CV,44*u),(34,48,104),0) for i,t in enumerate(("3 Mart: ark var, ses yok","9 Mart: ses var, ark yok","17 Mart: sigorta attı","18 Mart: gene attı","2 Nisan: TERLİK KAYBOLDU","   nereye gitti?!","6 Nisan: terlik geldi","   ıslak ve çamurlu","   demek ki çalışıyor"))]
    koy("defter",kart(420,520,(244,238,218),ds)); p = Image.new("RGB",(300*S,300*S),(188,150,96)); d = ImageDraw.Draw(p); d.ellipse([10*S,10*S,290*S,290*S],outline=(150,30,26),width=8*S); yazi(d,(150*S,130*S),"KOLİ",yt(OSB,80*S),(150,30,26)); yazi(d,(150*S,204*S),"BANDI",yt(OSB,64*S),(150,30,26)); koy("bant",p)
    def asi(p,d,u): d.rectangle([0,0,p.size[0],60*u],fill=(160,30,26)); yazi(d,(p.size[0]/2,30*u),"DİKKAT",yt(OSB,46*u),(246,236,210),"mm",4*u); el(p,(18*u,110*u),"Kepenk takılıyor.",yt(CVB,54*u),(30,36,70)); el(p,(18*u,170*u),"Zinciri yavaş çek!",yt(CVB,54*u),(30,36,70)); el(p,(210*u,228*u),"— Hikmet",yt(CV,48*u),(30,36,70))
    p = Image.new("RGB",(400*S,400*S),(214,178,126)); d = ImageDraw.Draw(p); u = S; d.ellipse([60*u,84*u,340*u,364*u],outline=(168,36,28),width=9*u); d.ellipse([78*u,102*u,322*u,346*u],outline=(44,104,56),width=5*u)
    d.polygon([(200*u,330*u),(128*u,170*u),(272*u,170*u)],fill=(232,178,72)); d.rounded_rectangle([118*u,150*u,282*u,180*u],14*u,fill=(176,104,48)); [d.ellipse([(x-13)*u,(y-13)*u,(x+13)*u,(y+13)*u],fill=(172,40,30)) for x,y in ((170,206),(226,204),(202,250),(190,288))]
    yazi(d,(200*u,42*u),"PİZZA",yt(OSB,66*u),(168,36,28),"mm",3*u); yazi(d,(200*u,384*u),"sıcak servis · odun ateşinde",yt(OS,18*u),(44,104,56)); n = gur(*p.size,3,36); p = Image.blend(p,ImageChops.overlay(p,Image.merge("RGB",(n,)*3)),0.30); d = ImageDraw.Draw(p,"RGBA"); [d.ellipse([(x-r)*u,(y-r)*u,(x+r)*u,(y+r)*u],fill=(120,80,36,46)) for x,y,r in ((330,120,20),(60,320,28),(300,356,14))]; koy("pizza",p)
    koy("kepenk",kart(380,260,(244,238,218),asi))
    # panel tuşları: zemin tuşun kendi rengi
    for i,t in enumerate("1234567890+−×÷="):
        r_,c_ = i//5,i%5; p = Image.new("RGB",(64*S,64*S),[(230,223,201),(230,223,201),(194,58,40),(230,223,201),(217,162,42)][(c_+r_*2)%5]); yazi(ImageDraw.Draw(p),(32*S,31*S),t,yt(OSB,50*S),(246,240,226) if (c_+r_*2)%5 == 2 else (34,32,30)); koy("tus%d" % i,p)
    p = Image.new("RGB",(420*S,190*S),(222,178,52)); d = ImageDraw.Draw(p); u = S; d.rectangle([0,132*u,420*u,190*u],fill=(150,30,26)); yazi(d,(210*u,66*u),"AKÜ 12 V",yt(OSB,92*u),(28,28,30),"mm",3*u); yazi(d,(210*u,160*u),"+          60 Ah          −",yt(OSB,44*u),(244,234,206)); koy("aku",p)
    im.save(O+"etiket.png"); json.dump(ET,open(O+"etiket.json","w")); print("etiket",kon,len(ET),flush=True)
def tebesir():
    """yerdeki tebeşir karalaması (beyaz: tebeşir): makinenin yandan taslağı, 1453 – 1977 – 2026 çizgisi, üstünden atlayan oklar, soru işareti. Yazı yok, rakam var: iki dilde aynı."""
    w,h = 1900,1300; im = Image.new("L",(w,h),0); d = ImageDraw.Draw(im); C = 235
    T = 940; cizgi(d,[(110+i*40,T+rn.uniform(-3,3)) for i in range(43)],C,11,2); cizgi(d,[(1740,T-36),(1800,T),(1742,T+34)],C,11,2)
    for x,t in ((250,"1453"),(900,"1977"),(1560,"2026")): cizgi(d,[(x,T-34),(x+3,T+34)],C,12,2); el(im,(x-150,T+130),t,yt(CVB,190),(C,C,C),rn.uniform(-3,3))
    for a,b,y in ((1560,900,250),(900,250,330),(1560,250,470)):
        P = [(a+(b-a)*k/40,T-60-y*math.sin(math.pi*k/40)) for k in range(41)]
        if y > 400: [cizgi(d,P[k:k+3],C-30,8,2) for k in range(0,40,4)]
        else: cizgi(d,P,C,10,2)
        x,yy = P[-1]; cizgi(d,[(x+56,yy-46),(x,yy),(x-14,yy-72)],C,10,2)
    el(im,(1090,250),"?",yt(CVB,330),(C,C,C),-6); makine(d,330,250,150,C,8,2.5)
    for k in range(3): cizgi(d,yay(1560,230,120-k*34,120-k*34,20,340-k*40,40),C,9,3)
    cizgi(d,[(1560,230),(1560,160)],C,9,2); cizgi(d,[(1560,230),(1612,254)],C,9,2)
    toz = gur(w,h,3.0,90); im = ImageChops.multiply(im.filter(ImageFilter.GaussianBlur(1.6)),toz.point(lambda v: 255 if v > 118 else int(max(0,v-58)*4.2))); im = ImageChops.lighter(im,im.filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v*0.55))); im.save(O+"tebesir.png")
if __name__ == "__main__":
    tebesir()
    for en in (False,True): afis(en); levha(en); takvim(en); notlar(en)
    cerceve(); pirinc(); kilim(); etiketler()
