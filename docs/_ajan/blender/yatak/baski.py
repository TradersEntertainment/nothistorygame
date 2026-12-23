# baski.py : düz mürekkepli baskılar (4 kat örneklenip küçültülür; kontur, kabartma yok) → baski/<ad>.png
#   afis, belge (yazısını oyun koyar), takvim, kitap kapakları ve sırtları, üç küçük resim, çanta baskısı
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import numpy as np
K = os.path.dirname(os.path.abspath(__file__)); C = K+"/baski/"; os.makedirs(C, exist_ok=True)
YF = "/home/user/nothistorygame/assets/fonts/"; S = 3
def hx(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
def yf(ad, b): return ImageFont.truetype(YF+ad, int(b))
class T:
    """tuval: birim = cm, köşe sol üst"""
    def __init__(s, en, boy, pk, zemin): s.k = pk*S; s.en, s.boy = en, boy; s.im = Image.new("RGB", (int(en*s.k), int(boy*s.k)), hx(zemin)); s.d = ImageDraw.Draw(s.im)
    def p(s, L): return [(x*s.k, y*s.k) for x, y in L]
    def cok(s, L, r): s.d.polygon(s.p(L), fill=hx(r))
    def kutu(s, x, y, w, h, r, yr=0.): s.d.rounded_rectangle((x*s.k, y*s.k, (x+w)*s.k, (y+h)*s.k), yr*s.k, fill=hx(r))
    def cer(s, x, y, w, h, r, kal): s.d.rectangle((x*s.k, y*s.k, (x+w)*s.k, (y+h)*s.k), outline=hx(r), width=max(1, int(kal*s.k)))
    def dai(s, x, y, a, r, b=None): b = a if b is None else b; s.d.ellipse(((x-a)*s.k, (y-b)*s.k, (x+a)*s.k, (y+b)*s.k), fill=hx(r))
    def ciz(s, L, r, kal): s.d.line(s.p(L), fill=hx(r), width=max(1, int(kal*s.k)), joint="curve")
    def yaz(s, t, x, y, b, r, f="ui_bold.ttf", ara=0., yer="mm"):
        fo = yf(f, b*s.k)
        if not ara: s.d.text((x*s.k, y*s.k), t, font=fo, fill=hx(r), anchor=yer); return
        w = [s.d.textlength(q, font=fo) for q in t]; top = sum(w)+ara*s.k*(len(t)-1); xx = x*s.k-(top/2 if yer[0] == "m" else 0)
        for q, a in zip(t, w): s.d.text((xx, y*s.k), q, font=fo, fill=hx(r), anchor="l"+yer[1]); xx += a+ara*s.k
    def gec(s, x, y, w, h, a, b):
        """dikey renk geçişi"""
        n = int(h*s.k); g = np.linspace(0, 1, n)[:, None, None]; q = (np.array(hx(a))*(1-g)+np.array(hx(b))*g).astype(np.uint8); s.im.paste(Image.fromarray(np.repeat(q, int(w*s.k), 1)), (int(x*s.k), int(y*s.k))); s.d = ImageDraw.Draw(s.im)
    def bitir(s, ad, lif=3., leke=5., seed=1):
        im = s.im.resize((s.im.width//S, s.im.height//S), Image.LANCZOS); rn = np.random.default_rng(seed); a = np.asarray(im).astype(np.float32); h, w = a.shape[:2]
        i = rn.normal(0, 1, (h, w)).astype(np.float32); i = np.asarray(Image.fromarray(i).filter(ImageFilter.GaussianBlur(1.6))) if False else i
        b = np.asarray(Image.fromarray(((rn.normal(0, 1, (h//40+2, w//40+2))*40+128).clip(0, 255)).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32)/128-1
        a = a+(b*leke)[:, :, None]; Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(C+ad+".png"); print("BASKI", ad, im.size)
rn = random.Random(7)
def yildiz(t, x, y, r, c): t.cok([(x+(r if i % 2 == 0 else r*.42)*math.sin(math.pi*i/5), y-(r if i % 2 == 0 else r*.42)*math.cos(math.pi*i/5)) for i in range(10)], c)
def afis():
    W, H = 62., 86.; t = T(W, H, 33, "eadfc4"); x0, y0, w, h = 5., 5., 52., 64.
    t.gec(x0, y0, w, 26, "b8472c", "dd8a48"); t.gec(x0, y0+26, w, 12, "dd8a48", "efb667"); t.dai(38, 24, 9.6, "f7e6b4")
    for i, (y, a, b) in enumerate(((13, 7, 17), (17.5, 20, 34), (31, 8, 20), (12, 41, 53))): t.kutu(a, y, b-a, 0.55, "f0b070" if i < 3 else "d9764a", 0.27)
    def kub(x, y, r, c, o=0.80): t.cok([(x-r, y)]+[(x-r*math.cos(math.pi*i/40), y-r*o*math.sin(math.pi*i/40)) for i in range(41)]+[(x+r, y)], c); t.kutu(x-0.10, y-r*o-1.0, 0.2, 1.1, c)
    def min_(x, y, b, c): t.cok([(x-.55, y), (x+.55, y), (x+.48, y-b*.60), (x+.95, y-b*.615), (x+.95, y-b*.645), (x+.42, y-b*.655), (x+.38, y-b*.80), (x, y-b), (x-.38, y-b*.80), (x-.42, y-b*.655), (x-.95, y-b*.645), (x-.95, y-b*.615), (x-.48, y-b*.60)], c)
    U = "a24a35"; t.cok([(5, 46), (5, 39.5), (9, 39.2), (13, 38.4), (18, 38.8), (24, 39.6), (31, 39.2), (38, 39.6), (44, 38.6), (50, 39.2), (57, 38.8), (57, 46)], U)
    for x, r in ((15, 4.2), (20.5, 2.2), (9.5, 2.0), (49, 3.8), (54, 1.9)): kub(x, 39.4, r, U)
    for x, b in ((21.8, 16), (8.0, 16), (44.4, 14), (55.0, 14)): min_(x, 40.5, b, U)
    O = "3a2338"; t.cok([(5, 50), (5, 46.2), (10, 45.4), (17, 45.0), (23, 45.6), (23, 44), (46, 44), (46, 45.6), (52, 45.2), (57, 46.0), (57, 50)], O); kub(34.4, 44.2, 7.2, O, .82); [kub(34.4+q*7.4, 44.4, 3.4, O) for q in (-1, 1)]; [min_(34.4+q, 48, 22.5, O) for q in (-13, 13)]; t.kutu(27.4, 43.4, 14, 3, O)
    for q in range(5): t.kutu(29.6+q*2.1, 45.0, .7, 1.5, "7a4a4a", .35)
    t.cok([(9.4, 48), (14.6, 48), (14.6, 35.2), (15.3, 35.2), (15.3, 34.2), (14.5, 34.2), (12, 28.0), (9.5, 34.2), (8.7, 34.2), (8.7, 35.2), (9.4, 35.2)], O); [t.kutu(q, 37.2, .6, 1.3, "e8a85c", .3) for q in (10.6, 11.7, 12.8)]
    t.gec(x0, 50, w, 19, "2c6076", "16303f")
    for k, (y, c) in enumerate(((52.2, "3d7a8c"), (55.6, "255266"), (59.4, "2f6679"), (63.2, "1b3d4e"), (66.6, "24505f"))): t.cok([(5, y+1.5)]+[(5+52*i/160, y+0.42*math.sin(i*.36+k*1.9)+.18*math.sin(i*.9+k)) for i in range(161)]+[(57, y+1.5)]+[(5+52*i/160, y+1.5+0.42*math.sin(i*.36+k*1.9+.9)) for i in range(160, -1, -1)], c)
    for i in range(9): y = 51.2+i*1.75; t.kutu(38-(4.6-.42*i)+math.sin(i*2.3)*.9, y, 2*(4.6-.42*i), .55, "e8b46a", .27)
    # vapur
    t.cok([(15, 57.2), (31.5, 57.2), (33.0, 54.6), (13.6, 54.6)], "1b1a22"); t.kutu(15.4, 53.0, 15.6, 1.7, "f3ead2"); t.kutu(16.8, 51.2, 11.6, 1.8, "e6d9b8"); t.kutu(18.4, 49.9, 6.6, 1.3, "f3ead2"); t.cok([(20.4, 49.9), (22.6, 49.9), (22.4, 46.6), (20.7, 46.6)], "d9962e"); t.kutu(20.65, 47.2, 1.8, .7, "1b1a22"); [t.kutu(16.4+q*1.35, 53.4, .7, .7, "2b4a5c") for q in range(11)]; [t.kutu(17.6+q*1.5, 51.7, .8, .7, "2b4a5c") for q in range(7)]
    for x, y, r in ((22.4, 44.8, 1.0), (24.0, 43.2, 1.45), (26.4, 41.8, 1.9)): t.dai(x, y, r, "c9a58c", r*.72)
    t.cok([(13.0, 57.2), (33.2, 57.2), (35.4, 58.0), (11.6, 58.0)], "cfe0dc")
    for x, y, b in ((43.5, 33.5, 1.7), (47.6, 30.8, 1.4), (50.6, 34.4, 1.2)): t.ciz([(x-b, y-.35*b), (x-.45*b, y-.62*b), (x, y), (x+.45*b, y-.62*b), (x+b, y-.35*b)], "f7eedb", .34)
    t.cer(5., 5., 52., 64., "3a2338", .16)
    t.yaz("İSTANBUL", 31, 75.6, 6.6, "2e1c30", "title.ttf", .75); t.kutu(12, 80.6, 38, .22, "a24a35")
    t.bitir("afis", leke=3.)
def belge():
    W, H = 53., 37.; t = T(W, H, 28, "efe6cd"); L = "24406a"
    t.cer(1.7, 1.7, W-3.4, H-3.4, L, .34); t.cer(2.5, 2.5, W-5., H-5., L, .10)
    for sx in (0, 1):
        for sy in (0, 1):
            cx = 4.3 if not sx else W-4.3; cy = 4.3 if not sy else H-4.3
            for r, c in ((1.5, L), (1.1, "efe6cd"), (.7, "b98a35")): t.dai(cx, cy, r, c)
    g = "d8c9a0"
    for i in range(60): a = math.tau*i/60; t.ciz([(26.5+4*math.cos(a), 18.5+4*math.sin(a)), (26.5+11.5*math.cos(a+.25), 18.5+11.5*math.sin(a+.25))], "e7dcbd", .10)
    t.cok([(26.5-2.6, 6.1), (26.5+2.6, 6.1), (26.5+2.6, 8.0), (26.5, 9.8), (26.5-2.6, 8.0)], L); yildiz(t, 26.5, 7.7, 1.15, "efe6cd")
    # mühür + imza
    for i in range(24): a = math.tau*i/24; t.dai(43.6+2.55*math.cos(a), 28.0+2.55*math.sin(a), .42, "a82418")
    t.dai(43.6, 28.0, 2.55, "a82418"); t.dai(43.6, 28.0, 1.95, "c23a28"); t.dai(43.6, 28.0, 1.7, "a82418"); yildiz(t, 43.6, 28.0, 1.2, "efc98a")
    t.cok([(42.3, 30.2), (43.5, 30.6), (42.9, 34.0), (42.0, 33.2), (41.2, 33.7)], "8a1c14"); t.cok([(43.7, 30.6), (44.9, 30.2), (46.0, 33.7), (45.2, 33.2), (44.3, 34.0)], "8a1c14")
    t.ciz([(7.5, 30.6), (18.5, 30.6)], "4a4a52", .07); P = [(8.4+9.*i/60+.35*math.sin(i*.7), 29.4-.95*math.sin(i*.55)*math.exp(-i/45.)-.35*math.sin(i*1.3)) for i in range(61)]; t.ciz(P, "1d2c5a", .16)
    t.bitir("belge", leke=4., seed=3)
def takvim():
    W, H = 30., 42.; t = T(W, H, 36, "ece7da"); t.kutu(0, 0, W, 12.6, "9c2a22"); t.cok([(9.6, 7.2), (15, 2.4), (20.4, 7.2), (18.8, 7.2), (18.8, 10.6), (16.1, 10.6), (16.1, 8.0), (13.9, 8.0), (13.9, 10.6), (11.2, 10.6), (11.2, 7.2)], "f2ead4"); t.kutu(0, 12.6, W, .5, "6e1b16")
    t.yaz("EMNİYET SİGORTA", 15, 14.9, 1.75, "5a1713", "ui_bold.ttf", .12)
    for i, g in enumerate(("Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz")): t.yaz(g, 3.7+i*3.77, 18.2, 1.45, "8a8576" if i < 5 else "b0463a")
    t.ciz([(2., 19.5), (28., 19.5)], "b9b19c", .07)
    for i in range(31):
        k = i+2; x, y = 3.7+(k % 7)*3.77, 21.4+(k//7)*3.75; t.yaz(str(i+1), x, y, 2.05, "2c2c32" if k % 7 < 5 else "b0301f")
        if i in (3, 9, 10): t.ciz([(x-1.1, y+1.05), (x+1.1, y-1.05)], "3a5a9a", .16)
    k = 17+2; x, y = 3.7+(k % 7)*3.77, 21.4+(k//7)*3.75; t.d.arc(((x-1.75)*t.k, (y-1.6)*t.k, (x+1.8)*t.k, (y+1.7)*t.k), 10, 385, fill=hx("c4281c"), width=int(.20*t.k))
    t.bitir("takvim", leke=3., seed=5)
def kapak(ad, w, h, sirt, zem, cizim, seed=1):
    """arka+sırt+ön açık kapak yerine: önyüz (w×h) + sağında sırt şeridi (sirt×h)"""
    t = T(w+sirt, h, 44, zem); cizim(t, w, h, sirt); t.bitir("kapak_"+ad, leke=5., seed=seed)
def k_roman(t, w, h, s):
    t.cer(.9, .9, w-1.8, h-1.8, "e2b65a", .13); t.cer(1.2, 1.2, w-2.4, h-2.4, "e2b65a", .05); t.yaz("KAYIP", w/2, h*.20, 1.9, "f1dba0", "title.ttf", .1); t.yaz("SAAT", w/2, h*.31, 1.9, "f1dba0", "title.ttf", .1); r = w*.23; cy = h*.60; t.dai(w/2, cy, r, "e2b65a"); t.dai(w/2, cy, r*.88, "5c1a16")
    for i in range(12): a = math.tau*i/12; t.ciz([(w/2+r*.72*math.sin(a), cy-r*.72*math.cos(a)), (w/2+r*.82*math.sin(a), cy-r*.82*math.cos(a))], "e2b65a", .10)
    t.ciz([(w/2, cy), (w/2+r*.48, cy+.0)], "f1dba0", .17); t.ciz([(w/2, cy), (w/2, cy-r*.62)], "f1dba0", .12); t.dai(w/2, cy, .16, "f1dba0"); t.kutu(w/2-1.6, h*.875, 3.2, .16, "e2b65a"); [t.kutu(w+.0, h*q, s, .16, "e2b65a") for q in (.07, .10, .90, .93)]      # sırtına telefon yaslanır: yazı iki yanından beyaz parça gibi taşıyordu
def k_sigorta(t, w, h, s):
    t.kutu(0, h*.62, w, h*.38, "e6dcc2"); t.yaz("SİGORTA", w/2, h*.13, 1.75, "f2e8cc", "title.ttf", .06); t.yaz("HUKUKU", w/2, h*.225, 1.75, "f2e8cc", "title.ttf", .06); cx = w/2; t.cok([(cx-2.5, h*.36), (cx, h*.335), (cx+2.5, h*.36), (cx+2.3, h*.50), (cx, h*.585), (cx-2.3, h*.50)], "d9a441"); t.ciz([(cx-1.0, h*.455), (cx-.2, h*.49), (cx+1.2, h*.41)], "1d3a52", .34); t.yaz("Temel Bilgiler", cx, h*.70, .95, "1d3a52"); t.yaz("9. baskı", cx, h*.90, .7, "7a6a4a", "ui_regular.ttf"); sirt_yaz(t, w, h, s, "SİGORTA HUKUKU", "f2e8cc", "d9a441")
def k_deniz(t, w, h, s):
    t.gec(0, 0, w, h*.55, "e9c46a", "e08a4a"); t.dai(w*.62, h*.36, w*.16, "fbeecb"); t.gec(0, h*.55, w, h*.45, "2f7a86", "173f4e"); t.cok([(w*.22, h*.60), (w*.62, h*.60), (w*.55, h*.66), (w*.28, h*.66)], "3a2a22"); t.cok([(w*.42, h*.58), (w*.42, h*.33), (w*.24, h*.57)], "f6efe0"); t.cok([(w*.44, h*.58), (w*.44, h*.37), (w*.58, h*.57)], "f6efe0"); t.yaz("LODOS", w/2, h*.13, 2.0, "2a3a44", "title.ttf", .12); t.yaz("öyküler", w/2, h*.90, .95, "e9dcc0", "ui_regular.ttf"); sirt_yaz(t, w, h, s, "LODOS", "2a3a44", "2f7a86")
def k_sozluk(t, w, h, s): t.kutu(1, h*.12, w-2, h*.2, "e4d7b0"); t.yaz("SÖZLÜK", w/2, h*.22, 1.9, "243a2c", "title.ttf", .08); t.cer(1, h*.40, w-2, h*.50, "c9b36a", .12); t.yaz("A–Z", w/2, h*.65, 3.2, "e4d7b0", "title.ttf"); sirt_yaz(t, w, h, s, "SÖZLÜK", "e4d7b0", "c9b36a")
def k_polis(t, w, h, s): t.cok([(0, h*.35), (w, h*.18), (w, h*.62), (0, h*.80)], "c8a03a"); t.yaz("SON", w/2, h*.42, 2.5, "1c1c24", "title.ttf", .1); t.yaz("VAPUR", w/2, h*.56, 2.2, "1c1c24", "title.ttf", .05); t.yaz("polisiye", w/2, h*.92, .9, "d9cfae", "ui_regular.ttf"); sirt_yaz(t, w, h, s, "SON VAPUR", "e4cf8a", "c8a03a")
def sirt_yaz(t, w, h, s, m, r, b):
    """sırt şeridi: iki bant, dikey yazı"""
    t.kutu(w+s*.08, h*.07, s*.84, .14, b); t.kutu(w+s*.08, h*.93-.14, s*.84, .14, b); fo = yf("title.ttf", min(s*.52, 1.5)*t.k); w_ = int(t.d.textlength(m, font=fo))+8; im = Image.new("L", (w_, int(s*t.k)), 0); ImageDraw.Draw(im).text((4, im.height/2), m, font=fo, fill=255, anchor="lm"); im = im.rotate(-90, expand=True)
    if im.height > h*.8*t.k: im = im.resize((im.width, int(h*.8*t.k)), Image.LANCZOS)
    t.im.paste(Image.new("RGB", im.size, hx(r)), (int((w+s/2)*t.k-im.width/2), int(h/2*t.k-im.height/2)), im)
def raf_sirt():
    """raftaki on altı sırt: yan yana (her biri 3 cm × 22 cm)"""
    R = (("6a2a22", "MESNEVİ", "e3c27a"), ("27465e", "TRAFİK KANUNU", "dfe6e2"), ("c39a3e", "ÇALIKUŞU", "4a2416"), ("35503e", "BAHÇE", "e8dfb8"), ("8a5230", "ANADOLU", "f0dcae"), ("d8cfb8", "NUTUK", "8a1c1c"), ("2a2d36", "POLİÇE 2024", "c9ccd2"), ("7a3446", "ŞİİRLER", "f0d9c0"), ("3d6b78", "KAPTAN", "f0e6c8"), ("b5532e", "YEMEK", "fbeccb"), ("4b4168", "RÜYALAR", "e0d2f0"), ("e2dac4", "SATRANÇ", "26262e"), ("23503f", "KUŞLAR", "e6d9a0"), ("91302a", "TİYATRO", "f2dcb0"), ("394a7a", "GÖKYÜZÜ", "e8e2c4"), ("a88246", "HALI", "3a1c14"))
    t = T(48, 22, 40, "202020"); q0 = random.Random(3)
    for i, (z, m, r) in enumerate(R): t.kutu(i*3, 0, 3, 22, z); t2 = q0.choice((0, 1, 2)); [t.kutu(i*3+.15, y, 2.7, k_, r) for y, k_ in (((1.4, .16), (1.8, .08), (20.4, .16)), ((2.6, .5), (18.9, .5)), ((1.2, .12), (20.6, .12)))[t2]]; fo = yf("title.ttf" if i % 3 else "ui_bold.ttf", 1.55*t.k); w_ = int(t.d.textlength(m, font=fo))+8; im = Image.new("L", (w_, int(2.4*t.k)), 0); ImageDraw.Draw(im).text((4, im.height/2), m, font=fo, fill=255, anchor="lm"); im = im.rotate(-90, expand=True); im = im if im.height < 14*t.k else im.resize((im.width, int(14*t.k)), Image.LANCZOS); t.im.paste(Image.new("RGB", im.size, hx(r)), (int((i*3+1.5)*t.k-im.width/2), int(10.6*t.k-im.height/2)), im)
    t.bitir("raf", leke=7., seed=8)
def resimler():
    # kedi portresi
    t = T(20, 26, 40, "e8dcc0"); t.gec(1.6, 1.6, 16.8, 22.8, "d9a05a", "c0703e"); O = "2c2a34"; t.cok([(4, 24.4), (4.6, 18.4), (7, 15.6), (13, 15.6), (15.4, 18.4), (16, 24.4)], O); t.dai(10, 12.4, 4.7, O, 4.2); t.cok([(5.7, 11.4), (5.4, 5.6), (9.2, 8.8)], O); t.cok([(14.3, 11.4), (14.6, 5.6), (10.8, 8.8)], O); t.cok([(6.4, 9.8), (6.2, 7.2), (8.0, 8.8)], "b8685a"); t.cok([(13.6, 9.8), (13.8, 7.2), (12.0, 8.8)], "b8685a")
    for s in (-1, 1): t.dai(10+s*2.0, 12.0, .95, "e8c84a", .85); t.dai(10+s*2.0, 12.0, .30, "16161c", .75); t.dai(10+s*2.0-.2, 11.65, .16, "fffbe8"); [t.ciz([(10+s*1.6, 14.0+q*.35), (10+s*5.6, 13.6+q*.9)], "e8dcc0", .07) for q in (0, 1, 2)]
    t.cok([(9.5, 13.5), (10.5, 13.5), (10, 14.1)], "d98a80"); t.ciz([(10, 14.1), (10, 14.7), (9.2, 15.1)], "e8dcc0", .09); t.ciz([(10, 14.7), (10.8, 15.1)], "e8dcc0", .09); t.cok([(7.4, 17.0), (12.6, 17.0), (12.3, 18.2), (7.7, 18.2)], "a82a22"); t.dai(10, 18.6, .7, "e8c84a"); t.bitir("resim_kedi", leke=4., seed=11)
    # Boğaz köprüsü
    t = T(30, 21, 40, "ece4d0"); t.gec(1.6, 1.6, 26.8, 11.2, "27466e", "e0935a"); t.gec(1.6, 12.8, 26.8, 6.6, "2f6272", "173846"); t.dai(21.4, 10.2, 1.7, "fbe3b0"); t.cok([(1.6, 12.8), (1.6, 10.6), (5, 9.9), (8, 11.2), (11, 12.0), (13, 12.8)], "26323f"); t.cok([(28.4, 12.8), (28.4, 9.9), (25, 10.6), (22, 11.7), (19, 12.8)], "2d3a48"); D = "e9dcc4"
    for x in (8.4, 21.6): [t.kutu(x+q, 4.6, .32, 8.2, D) for q in (-.55, .25)]; [t.kutu(x-.55, y, 1.1, .3, D) for y in (4.8, 7.4)]
    t.kutu(1.6, 10.5, 26.8, .32, D); f = lambda x: 4.8+5.2*(1-((x-15)/6.6)**2) if 8.4 <= x <= 21.6 else 4.8+5.7*(((8.4-x) if x < 8.4 else (x-21.6))/6.8); t.ciz([(1.6+26.8*i/120, f(1.6+26.8*i/120)) for i in range(121)], D, .13); [t.ciz([(1.6+i*.95, f(1.6+i*.95)), (1.6+i*.95, 10.5)], D, .05) for i in range(29)]
    [t.kutu(15-1.1+.1*i+(.6 if i % 2 else -.5), 13.4+i*.85, 5.0-.5*i, .22, "e8a868", .1) for i in range(6)]; t.bitir("resim_kopru", leke=4., seed=12)
    # lunapark/çay: ince belli bardak
    t = T(20, 26, 40, "e8dcc0"); t.kutu(1.6, 1.6, 16.8, 22.8, "2f5a5e"); t.dai(10, 20.2, 5.4, "e9e0c8", 1.35); t.dai(10, 19.9, 3.6, "b8402e", .85); G = [(7.0, 7.6), (7.7, 11.0), (8.1, 12.6), (7.6, 15.0), (7.8, 17.8), (8.6, 19.4)]; t.cok(G+[(20-x, y) for x, y in G[::-1]], "dfeee8"); G2 = [(7.35, 9.0), (7.85, 11.2), (8.3, 12.6), (7.85, 15.0), (8.05, 17.6), (8.8, 18.9)]; t.cok(G2+[(20-x, y) for x, y in G2[::-1]], "b23c18"); t.dai(10, 9.0, 2.65, "d9622a", .42); t.ciz([(12.4, 5.2), (11.4, 12.0)], "d8d8d0", .22)
    [t.ciz([(8.6+q*1.5+.4*math.sin(i*.35+q), 7.0-i*.16) for i in range(24)], "cfe0dc", .13) for q in (0, 1, 2)]; t.bitir("resim_cay", leke=4., seed=13)
def canta():
    t = T(36, 40, 26, "c8b68e"); R = "2c4660"; t.cok([(11, 17.6), (18, 11.2), (25, 17.6), (23, 17.6), (23, 23.4), (19.6, 23.4), (19.6, 19.0), (16.4, 19.0), (16.4, 23.4), (13, 23.4), (13, 17.6)], R); t.yaz("EMNİYET", 18, 26.6, 2.7, R, "title.ttf", .12); t.yaz("SİGORTA", 18, 29.6, 2.1, R, "title.ttf", .34); t.bitir("canta", leke=2., seed=15)
def harita():
    """katlanıp açılmış vapur hatları haritası: Boğaz, Haliç, Marmara; kesik çizgili hatlar, iskeleler"""
    W, H = 60., 44.; t = T(W, H, 30, "2f6b78"); KR = "e2d3a8"; KY = "c9b380"
    A = [(0, 0), (33.5, 0), (32.0, 3.2), (33.4, 6.5), (31.2, 9.6), (32.0, 12.6), (29.6, 15.4), (28.2, 18.0), (25.4, 19.6), (23.2, 21.2), (21.0, 21.0), (17.6, 18.6), (14.0, 17.4), (13.6, 18.4), (17.2, 20.2), (20.4, 22.8), (22.6, 24.2), (21.6, 26.4), (18.0, 28.6), (13.0, 31.0), (7.0, 32.4), (0, 35.6)]      # Avrupa yakası, Haliç içeri girer
    Z = [(60, 0), (36.4, 0), (35.6, 3.6), (37.0, 7.0), (34.8, 10.4), (35.2, 13.6), (32.8, 16.6), (30.6, 19.6), (28.8, 22.4), (29.4, 24.6), (32.0, 26.0), (30.8, 28.4), (32.6, 31.0), (37.6, 33.8), (44.0, 36.4), (52.0, 39.0), (60, 42.6)]
    for L in (A, Z): t.ciz(L[1:] if L is Z else L[1:], "8fb8b4", 1.7)
    for L in (A, Z): t.ciz(L[1:], "5f979c", .8)
    for L in (A, Z): t.cok(L, KR); t.ciz(L[1:], "8a6f42", .16)
    q = random.Random(5)
    for L, n in ((A, 26), (Z, 26)):      # semt lekeleri ve yollar
        for _ in range(n):
            x, y = (q.uniform(1, 24), q.uniform(1, 30)) if L is A else (q.uniform(38, 58), q.uniform(1, 34))
            if t.im.getpixel((int(x*t.k), int(y*t.k))) == hx(KR): t.kutu(x, y, q.uniform(1.0, 2.6), q.uniform(.8, 1.8), KY, .3)
    for P in ([(2, 26), (9, 22), (16, 15), (22, 9), (27, 2)], [(40, 3), (42, 12), (39, 20), (41, 27), (52, 35)], [(3, 10), (12, 12), (22, 9)], [(42, 12), (55, 15)]): t.ciz(P, "b5673e", .22)
    for i, (x, y) in enumerate(((38.5, 40.2), (42.0, 41.6), (45.6, 42.4))): t.dai(x, y, 1.1-.15*i, KR, .7)
    IS = dict(EMİNÖNÜ=(22.9, 23.4), KARAKÖY=(23.4, 21.0), BEŞİKTAŞ=(28.4, 17.6), ÜSKÜDAR=(29.6, 21.6), KADIKÖY=(31.4, 28.0), ADALAR=(38.4, 39.4), BEBEK=(32.0, 9.8), SARIYER=(33.5, 3.4))
    def hat(P, c):
        for (x0, y0), (x1, y1) in zip(P, P[1:]):
            m = math.hypot(x1-x0, y1-y0); n = max(1, int(m/.75)); [t.ciz([(x0+(x1-x0)*i/n, y0+(y1-y0)*i/n), (x0+(x1-x0)*(i+.55)/n, y0+(y1-y0)*(i+.55)/n)], c, .24) for i in range(n)]
    hat([IS["EMİNÖNÜ"], (26.2, 24.6), IS["ÜSKÜDAR"]], "f2e6c0"); hat([IS["KARAKÖY"], (25.6, 23.0), (27.0, 26.6), IS["KADIKÖY"]], "e8a04a"); hat([IS["BEŞİKTAŞ"], (29.4, 19.4), IS["ÜSKÜDAR"]], "f2e6c0"); hat([IS["KADIKÖY"], (30.0, 33.0), (34.0, 37.4), IS["ADALAR"]], "e8a04a"); hat([IS["BEŞİKTAŞ"], (31.4, 15.8), (33.4, 12.6), IS["BEBEK"], (34.6, 7.4), IS["SARIYER"]], "f2e6c0")
    for ad, (x, y) in IS.items():
        t.dai(x, y, .52, "8a2a22"); t.dai(x, y, .22, "f2e6c0"); sg = ad in ("ÜSKÜDAR", "KADIKÖY", "ADALAR"); t.yaz(ad, x+(1.0 if sg else -1.0), y-.1, 1.25, "f2e6c0" if ad == "ADALAR" else "3a2a20", "ui_bold.ttf", 0, "lm" if sg else "rm")
    t.cok([(5.0, 38.2), (11.0, 38.2), (11.8, 37.0), (4.2, 37.0)], "f2e6c0"); t.kutu(5.4, 36.0, 4.6, 1.0, "f2e6c0"); t.cok([(7.0, 36.0), (8.2, 36.0), (8.1, 34.4), (7.1, 34.4)], "e8a04a")
    t.kutu(40.4, 2.2, 17.4, 6.4, "8a2a22", .5); t.yaz("ŞEHİR HATLARI", 49.1, 4.7, 1.62, "f2e6c0", "title.ttf", .06); t.yaz("vapur haritası", 49.1, 7.0, 1.2, "e8c48a", "ui_regular.ttf")
    a = np.asarray(t.im).astype(np.float32); h, w = a.shape[:2]; X = np.arange(w)/w; Y = np.arange(h)/h      # kat yerleri: her panelin bir yanı koyu, kat çizgisi aşınmış
    g = sum(np.exp(-((X-k/4)/.0022)**2)*.55-.10*np.exp(-np.maximum(0, X-k/4)/.05)*(X > k/4) for k in (1, 2, 3))[None, :]+sum(np.exp(-((Y-k/3)/.003)**2)*.5-.10*np.exp(-np.maximum(0, Y-k/3)/.06)*(Y > k/3) for k in (1, 2))[:, None]
    a = a*(1-np.maximum(-g, 0))[..., None]+(236-a)*np.clip(g, 0, .6)[..., None]; t.im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); t.d = ImageDraw.Draw(t.im); t.bitir("harita", leke=9., seed=21)
def pano_kagit():
    """biletler ve anlık fotoğraflar (10x13, altı göz) + yapışkan notlar (8x8, altı göz)"""
    t = T(60, 13, 34, "e9dfc4")
    def foto(i, f): x = i*10.; t.kutu(x, 0, 10, 13, "e6dfcc"); f(x+.7, .7, 8.6, 9.2)
    def f1(x, y, w, h): t.gec(x, y, w, h*.6, "3a5a86", "e09a62"); t.gec(x, y+h*.6, w, h*.4, "2f6272", "173846"); t.dai(x+w*.62, y+h*.5, 1.0, "fbe3b0"); t.cok([(x, y+h*.6), (x+1.4, y+h*.5), (x+3.4, y+h*.56), (x+5, y+h*.6)], "26323f"); t.cok([(x+1.2, y+h*.74), (x+4.4, y+h*.74), (x+4.9, y+h*.68), (x+.9, y+h*.68)], "1b1a22"); t.kutu(x+1.6, y+h*.62, 2.4, .55, "f3ead2")
    def f2(x, y, w, h): t.gec(x, y, w, h, "c98a4a", "8a4a2c"); t.dai(x+w*.36, y+h*.52, 1.5, "e8bd94", 1.7); t.dai(x+w*.36, y+h*.36, 1.6, "2c2018", .9); t.kutu(x+w*.12, y+h*.70, 4.0, h*.30, "2c4660", .8); t.dai(x+w*.70, y+h*.48, 1.4, "e8bd94", 1.6); t.dai(x+w*.70, y+h*.33, 1.5, "8a8a88", .8); t.kutu(x+w*.48, y+h*.66, 4.2, h*.34, "6b3b2a", .8)
    def f3(x, y, w, h): t.gec(x, y, w, h, "5a7a4a", "2f4a30"); t.dai(x+w*.5, y+h*.62, 2.2, "2c2a34", 1.9); t.dai(x+w*.5, y+h*.40, 1.5, "2c2a34", 1.35); [t.cok([(x+w*.5+s*1.4, y+h*.38), (x+w*.5+s*1.2, y+h*.14), (x+w*.5+s*.2, y+h*.30)], "2c2a34") for s in (-1, 1)]; [t.dai(x+w*.5+s*.6, y+h*.40, .28, "e8c84a") for s in (-1, 1)]
    foto(0, f1); foto(2, f2); foto(4, f3)
    for i, z, r, m, n in ((1, "2c6076", "f2e6c0", "VAPUR", "tam"), (3, "8a2a22", "f0d9a0", "KONSER", "açık hava"), (5, "c39a3e", "2c2018", "MAÇ", "kale arkası")):
        x = i*10.; t.kutu(x, 0, 10, 13, z); t.cer(x+.6, .6, 8.8, 11.8, r, .14); t.yaz(m, x+5, 4.0, 1.75 if len(m) < 6 else 1.5, r, "title.ttf", .05); t.yaz(n, x+5, 6.0, 1.2, r, "ui_regular.ttf"); [t.kutu(x+1.6+k*.62, 9.0, (.18, .34, .12)[k % 3], 2.0, r) for k in range(11)]; [t.dai(x+k*1.0+.5, 7.6, .13, r) for k in range(10)]
    t.bitir("biletler", leke=6., seed=22)
    t = T(48, 8, 40, "e8c95a"); q = random.Random(9)
    for i, z in enumerate(("e3c456", "d98a72", "8fb4b8", "e3c456", "a9bf7a", "ece4d0")):
        x = i*8.; t.kutu(x, 0, 8, 8, z); t.kutu(x, 0, 8, 1.3, "%02x%02x%02x" % tuple(int(c*.93) for c in hx(z))); n = (4, 3, 2, 4, 3, 5)[i]
        for k in range(n):      # el yazısı: okunmaz kıvrımlar
            y = 2.5+k*(4.8/n); u = q.uniform(3.6, 6.2); t.ciz([(x+.9+u*j/60, y+.30*math.sin(j*.9+k*2+i)*q.uniform(.5, 1.)) for j in range(61)], "3a3440", .13)
        if i == 2: t.ciz([(x+5.0, 5.4), (x+5.7, 6.3), (x+7.0, 4.4)], "8a2a22", .28)
        if i == 4: t.ciz([(x+.9, 6.6), (x+6.4, 6.4)], "8a2a22", .22)
    t.bitir("notlar", leke=5., seed=23)
if __name__ == "__main__":
    if len(sys.argv) > 1: [globals()[k]() for k in sys.argv[1].split(",")]; sys.exit()
    afis(); belge(); takvim(); raf_sirt(); resimler(); canta(); harita(); pano_kagit()
    for a, w, h, s, z, f in (("roman", 12.5, 18.5, 3., "6e1f1a", k_roman), ("sigorta", 13.5, 19.5, 3.2, "1d3a52", k_sigorta), ("deniz", 13., 19., 2.4, "e9c46a", k_deniz), ("sozluk", 14., 20., 4., "2f4a38", k_sozluk), ("polis", 12.5, 18.5, 2.6, "2c3340", k_polis)): kapak(a, w, h, s, z, f)
