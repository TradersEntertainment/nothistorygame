# desen.py : büronun resim dokuları (PIL): halı, küre haritası, duvar haritası, saat kadranı
import struct, zipfile, glob, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
import sys
GEO = sys.argv[1]; O = "/root/is/blender/buro/"; YF = "/root/is/w19/kapi/cevA/assets/fonts/"
rn = random.Random(1453)
def poligonlar():
    z = zipfile.ZipFile(glob.glob(GEO+"/geopandas*.whl")[0]); b = z.read("geopandas/datasets/naturalearth_lowres/naturalearth_lowres.shp"); i = 100; hep = []
    while i < len(b):
        n = struct.unpack(">i", b[i+4:i+8])[0]*2; r = b[i+8:i+8+n]; i += 8+n
        if struct.unpack("<i", r[:4])[0] != 5: continue
        np_, nt = struct.unpack("<ii", r[36:44]); ps = list(struct.unpack(f"<{np_}i", r[44:44+4*np_]))+[nt]; k = 44+4*np_
        p = struct.unpack(f"<{2*nt}d", r[k:k+16*nt]); hep.append([[(p[2*j],p[2*j+1]) for j in range(ps[q],ps[q+1])] for q in range(np_)])
    return hep
P = poligonlar()
def harita(w, h, kara, deniz, sinir, ad):
    """eş aralıklı izdüşüm: el basması eski harita"""
    im = Image.new("RGB",(w,h),deniz); d = ImageDraw.Draw(im); X = lambda q: ((q[0]+180)/360*w,(90-q[1])/180*h); km = Image.new("L",(w,h),0); kd = ImageDraw.Draw(km)
    for u in P:
        for r in u: kd.polygon([X(q) for q in r], fill=255)
    # kıyı gölgelemesi (gravür çizgileri) ve kıyı koyuluğu
    for g,a in ((h//50,70),(h//110,90)):
        s = km.filter(ImageFilter.GaussianBlur(g)); im = Image.composite(Image.new("RGB",(w,h),tuple(int(c*0.62) for c in deniz)), im, s.point(lambda v,a=a: min(255,int(v*a/128))))
    kr = Image.new("RGB",(w,h),kara[0]); d = ImageDraw.Draw(kr)
    for u in P:
        c = kara[rn.randrange(len(kara))]
        for r in u: d.polygon([X(q) for q in r], fill=c)
    for u in P:
        for r in u: d.line([X(q) for q in r], fill=sinir, width=max(1,w//1400))
    im = Image.composite(kr, im, km); d = ImageDraw.Draw(im); kn = km.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(3)); im = Image.composite(Image.new("RGB",(w,h),tuple(int(c*0.5) for c in sinir)), im, kn); d = ImageDraw.Draw(im,"RGBA")
    for i in range(0,360,15): d.line([(i/360*w,0),(i/360*w,h)], fill=(40,25,12,70), width=max(1,w//2000))
    for i in range(15,180,15): d.line([(0,i/180*h),(w,i/180*h)], fill=(40,25,12,130 if i == 90 else 70), width=max(1,w//2000)*(2 if i == 90 else 1))
    im = kagit(im); im.save(O+ad); return im
def kagit(im, g=0.16):
    w,h = im.size; n = Image.effect_noise((w//6,h//6),60).resize((w,h),Image.BICUBIC); n2 = Image.effect_noise((max(2,w//160),max(2,h//160)),90).resize((w,h),Image.BICUBIC)
    m = Image.blend(n,n2,0.35).point(lambda v: max(0,min(255,int(128+(v-128)*0.75)))); return Image.blend(im, ImageChops.overlay(im, Image.merge("RGB",(m,m,m))), 0.55)
harita(4096,2048,[(196,160,98),(178,140,84),(206,176,120),(168,128,80),(190,150,110)],(86,112,112),(88,58,32),"kure.png")
# ---- duvar haritası: çerçeve, lejand, iğneler sahnede
w,h = 3000,1900; im = Image.new("RGB",(w,h),(214,196,156)); hr = harita(2720,1360,[(208,186,140),(196,168,116),(182,160,120),(200,176,146),(176,170,132)],(178,186,170),(96,66,40),"gecici.png"); im.paste(hr,(140,230)); d = ImageDraw.Draw(im)
for a,b in ((60,8),(80,3),(134,4)): d.rectangle([a,a if a < 130 else 224,w-a,h-a if a < 130 else 1596], outline=(70,44,24), width=b)
f = ImageFont.truetype(YF+"title.ttf",96); t = "ZAMAN HARİTASI"; d.text((w/2,152),t,font=f,fill=(72,40,22),anchor="mm"); f2 = ImageFont.truetype(YF+"title.ttf",44); d.text((w/2,1700),"MÖ 2560  ·  MÖ 44  ·  1453  ·  1789  ·  1977  ·  2187",font=f2,fill=(96,60,34),anchor="mm")
kagit(im).save(O+"duvar_haritasi.png")
# ---- halı: Uşak madalyonu, bordürler; ilmek ilmek (8 mm yerine 5 mm)
W,H = 680,480; K = dict(z=(110,26,24), z2=(88,18,20), l=(26,38,66), k=(214,186,132), y=(62,92,78), t=(178,96,40), s=(24,16,14), b=(228,212,176)); im = Image.new("RGB",(W,H),K["z"]); d = ImageDraw.Draw(im)
def yildiz(cx,cy,r,r2,n,renk,don=0.): d.polygon([(cx+math.cos(don+math.pi*i/n)*(r if i%2 == 0 else r2)*1.0, cy+math.sin(don+math.pi*i/n)*(r if i%2 == 0 else r2)) for i in range(2*n)], fill=renk)
def cicek(cx,cy,r,a,b,c):
    for i in range(8): q = math.tau*i/8; d.ellipse([cx+math.cos(q)*r*0.62-r*0.36,cy+math.sin(q)*r*0.62-r*0.36,cx+math.cos(q)*r*0.62+r*0.36,cy+math.sin(q)*r*0.62+r*0.36], fill=a if i%2 else b)
    d.ellipse([cx-r*0.42,cy-r*0.42,cx+r*0.42,cy+r*0.42], fill=c); d.ellipse([cx-r*0.18,cy-r*0.18,cx+r*0.18,cy+r*0.18], fill=K["s"])
# zemin: kıvrık dal + çiçek
B = 74
for sy in range(-3,4):
    pts = [(B+i, H/2+sy*46+math.sin(i*0.055+sy*1.3)*15) for i in range(0,W-2*B,3)]; d.line(pts, fill=K["z2"], width=5); d.line(pts, fill=K["y"], width=2)
    for i in range(0,W-2*B,29):
        x = B+i+(sy%2)*14; y = H/2+sy*46+math.sin((x-B)*0.055+sy*1.3)*15
        if B+8 < x < W-B-8 and B+8 < y < H-B-8: cicek(x,y+(9 if (i//29)%2 else -9),6.5 if (i//29)%3 else 8.5,K["k"],K["t"],K["l"])
# köşelikler ve madalyon
for sx in (0,1):
    for sy in (0,1):
        cx,cy = (B if not sx else W-B),(B if not sy else H-B)
        for r,c in ((122,K["s"]),(118,K["l"]),(92,K["k"]),(89,K["l"]),(56,K["t"]),(52,K["z"]),(30,K["k"]),(26,K["l"])): yildiz(cx,cy,r,r*0.80,16,c)
        for i in range(12): q = math.tau*i/12+0.13; cicek(cx+math.cos(q)*73,cy+math.sin(q)*73,8,K["k"],K["t"],K["b"])
for r,c in ((142,K["s"]),(138,K["l"]),(112,K["k"]),(108,K["l"]),(78,K["t"]),(74,K["z"]),(44,K["k"]),(40,K["y"]),(22,K["b"])):
    n = 16; d.polygon([(W/2+math.cos(math.pi*i/n)*(r if i%2 == 0 else r*0.84)*1.28, H/2+math.sin(math.pi*i/n)*(r if i%2 == 0 else r*0.84)) for i in range(2*n)], fill=c)
for i in range(16): q = math.tau*i/16+0.2; cicek(W/2+math.cos(q)*93*1.28,H/2+math.sin(q)*93,10,K["k"],K["t"],K["b"])
for i in range(10): q = math.tau*i/10; cicek(W/2+math.cos(q)*59*1.28,H/2+math.sin(q)*59,8,K["b"],K["k"],K["l"])
cicek(W/2,H/2,19,K["t"],K["k"],K["l"])
# bordürler
def bant(a,b,renk):
    for i in range(a,b): d.rectangle([i,i,W-1-i,H-1-i], outline=renk)
bant(0,B,K["l"]); bant(0,5,K["s"]); bant(5,8,K["k"]); bant(8,18,K["z"]); bant(18,20,K["k"]); bant(20,22,K["s"]); bant(52,54,K["s"]); bant(54,56,K["k"]); bant(56,68,K["t"]); bant(68,71,K["k"]); bant(71,B,K["s"])
def dolas(m, ad, f):
    n1 = round((W-2*m)/ad); n2 = round((H-2*m)/ad)
    for i in range(n1+1): x = m+(W-2*m)*i/n1; f(x,m,i); f(x,H-m,i)
    for i in range(1,n2): y = m+(H-2*m)*i/n2; f(m,y,i); f(W-m,y,i)
dolas(37,31,lambda x,y,i: (cicek(x,y,12,K["k"],K["t"],K["z"]) if i%2 else cicek(x,y,10,K["b"],K["y"],K["t"])))
dolas(37,15.5,lambda x,y,i: d.rectangle([x-1,y-1,x+1,y+1],fill=K["k"]) if i%2 else None)
dolas(13,9,lambda x,y,i: d.polygon([(x-3,y),(x,y-3),(x+3,y),(x,y+3)],fill=K["k"] if i%2 else K["l"]))
dolas(62,11,lambda x,y,i: d.polygon([(x-4,y),(x,y-4),(x+4,y),(x,y+4)],fill=K["l"] if i%2 else K["b"]))
# ilmek renginde oynama (abraj) ve aşınma
px = im.load()
for y in range(H):
    ab = 1+0.07*math.sin(y*0.05)+0.05*math.sin(y*0.31+1)+rn.uniform(-.035,.035)
    for x in range(W): k = ab*rn.uniform(0.86,1.12); px[x,y] = tuple(max(0,min(255,int(c*k))) for c in px[x,y])
im.resize((W*4,H*4),Image.NEAREST).filter(ImageFilter.GaussianBlur(1.1)).save(O+"hali.png")
print("DESEN")
