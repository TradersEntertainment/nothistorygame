# kume.py — oyuna giden kümeler: parça listesi (ad, kurucu, yer, ayna) ve düğüm ağacı. Her küme tek atlas.
import json, struct
import kucuk_top as K, dev_top as D, bombard as B, esya as E, esya2 as E2
from araz import ic, grup
N0 = (0,0,0)
E_ONEM = {"Gabion":0.62,"SiperPano":0.75,"SiperKalasi":0.8,"GulleYigini":0.75,"FitilCubugu":1.6,"Hartuc":1.15,"HartucYatik":1.15,"Kepce":1.15,"Tokmak":1.1,"Sunger":1.1,"FiciKapali":1.45,"FiciAcik":1.35,"FiciKapak":1.3}
KUME = {
 "kucuk_top": dict(uz=2.0,ao=0.40,teker_x=(0.365,0.570),parca=[
    dict(ad="Kundak",kur=K.kundak), dict(ad="Namlu",kur=K.namlu,yer=(K.MUY,(0,0,0)),onem=1.45), dict(ad="Teker",kur=K.teker,yer=((0.455,0.345,0.03),(0,0,0)),adet=2)]),
 "dev_namlu": dict(uz=6.0,ao=1.0,komsu=lambda: _k_dev(True),parca=[dict(ad="Namlu",kur=D.namlu,yer=(D.PIV,N0),ayna=True), dict(ad="Hazne",kur=D.hazne,yer=(D.PIV,N0),ayna=True), dict(ad="FalyaKapak",kur=D.falya_kapak,yer=((0,2.485,2.700),(-112,0,0)),onem=1.2)]),
 "dev_kizak": dict(uz=6.0,ao=1.0,komsu=lambda: _k_dev(False),parca=[dict(ad="Kizak",kur=D.kizak,ayna=True), dict(ad="Kama",kur=D.kama,yer=((0.46,0.712,2.755),N0),adet=2), dict(ad="Takoz",kur=D.takoz,yer=((1.355,0,4.97),N0),adet=2)]),
 "dev_cevre": dict(uz=6.0,ao=0.8,parca=[dict(ad="GeriDuvar",kur=D.duvar), dict(ad="GulleA",kur=lambda: D.gulle(1),yer=((-4.6,0.39,0),N0),onem=1.3), dict(ad="GulleB",kur=lambda: D.gulle(2),yer=((4.6,0.39,0),(20,0,30)),onem=1.3)]),
 "bombard_namlu": dict(uz=5.0,ao=0.7,komsu=lambda: _k_bom(True),parca=[dict(ad="Namlu",kur=B.namlu,yer=(B.EKS,N0),ayna=True)]),
 "bombard_kizak": dict(uz=5.0,ao=0.7,komsu=lambda: _k_bom(False),parca=[dict(ad="Kizak",kur=B.kizak,ayna=True), dict(ad="Gulle",kur=lambda: B.gulle(1),yer=((3.4,0.265,0),N0),onem=1.3), dict(ad="Kama",kur=B.kama,yer=((-3.2,0,0),N0))]),
 "bombard_araba": dict(uz=3.0,ao=0.5,teker_x=(0.735,1.000),parca=[dict(ad="Araba",kur=B.araba,ayna=True), dict(ad="Teker",kur=B.araba_teker,yer=((0.86,B.AR,0.92),N0),adet=4), dict(ad="Yastik",kur=lambda: B.yastik(0.628),yer=((4.,0,0),N0),ayna_yok=True), dict(ad="YastikDar",kur=lambda: B.yastik(0.458),yer=((7.,0,0),N0)), dict(ad="Halat",kur=lambda: B.baglama(0.632,0.925,3,1),yer=((10.,0.3,0),N0),onem=0.9), dict(ad="HalatDar",kur=lambda: B.baglama(0.462,0.925,2,3),yer=((13.,0.3,0),N0),onem=0.9)]),
 "mevzi_esya2": dict(uz=2.5,ao=0.30,parca=[dict(ad=a,kur=f,yer=((4.0*i,0. if i < 2 else 0.054,0),N0),onem={"Tapa":1.5,"GulleTek":1.4}.get(a,1.)) for i,(a,f) in enumerate(E2.LISTE.items())]),
 "mevzi_esya": dict(uz=2.5,ao=0.30,parca=[dict(ad=a,kur=f,yer=((4.0*i,0.13 if a == "FiciKapak" else 0.282 if a == "KovaKulp" else 0.,0),N0),onem=E_ONEM.get(a,1.)) for i,(a,f) in enumerate(E.LISTE.items())]),
}
def _k_dev(kizak):
    """AO komşusu: namlu pişerken kızak, kızak pişerken namlu"""
    grup("k")
    if kizak: D.kizak()
    else:
        with ic(D.PIV): D.namlu(); D.hazne()
def _k_bom(kizak):
    grup("k")
    if kizak: B.kizak()
    else:
        with ic(B.EKS): B.namlu()
# düğüm ağacı: ad -> (ağ, yer, dönüş kuaterniyonu, çocuklar)
AGAC = {
 "dev_namlu": ("DevTopNamlu",None,N0,None,[("Namlu","Namlu",N0,None,[]),("Hazne","Hazne",N0,None,[("FalyaKapak","FalyaKapak",(0,0.885,2.700),None,[])]),("Agiz",None,(0,0,D.AGIZ),None,[]),("Falya",None,D.FAL,None,[])]),
 "dev_kizak": ("DevTopKizak",None,N0,None,[("Kizak","Kizak",N0,None,[("Pivot",None,D.PIV,None,[])]),("Kama_R","Kama",(0.46,0.712,2.755),None,[]),("Kama_L","Kama",(-0.46,0.712,2.755),None,[]),("Takoz_R","Takoz",(1.355,0,4.97),None,[]),("Takoz_L","Takoz",(-1.355,0,4.97),None,[])]),
 "dev_cevre": ("DevTopCevre",None,N0,None,[("GeriDuvar","GeriDuvar",N0,None,[]),("GulleA","GulleA",N0,None,[]),("GulleB","GulleB",N0,None,[])]),
 "bombard_namlu": ("BombardNamlu",None,N0,None,[("Namlu","Namlu",N0,None,[("Agiz",None,(0,0,B.AGIZ),None,[]),("Falya",None,B.FAL,None,[])])]),
 "bombard_kizak": ("BombardKizak",None,N0,None,[("Kizak","Kizak",N0,None,[("Pivot",None,B.EKS,None,[])]),("Gulle","Gulle",N0,None,[]),("Kama","Kama",N0,None,[])]),
 "bombard_araba": ("BombardAraba",None,N0,None,[("Araba","Araba",N0,None,[("KasaUstu",None,(0,B.KASA,0),None,[]),("CekiHalkasi",None,(0,0.64,-1.995),None,[]),("ArkaKanca",None,(0,0.60,1.65),None,[])])]+[("Teker_%s%d"%("R" if s > 0 else "L",i),"Teker",(s*0.86,B.AR,z),None if s > 0 else (0,1,0,0),[]) for i,z in enumerate((-0.92,0.92)) for s in (1,-1)]+[(a,a,N0,None,[]) for a in ("Yastik","YastikDar","Halat","HalatDar")]),
 "mevzi_esya2": ("MevziEsya2",None,N0,None,[(a,a,N0,None,[]) for a in E2.LISTE]),
 "mevzi_esya": ("MevziEsya",None,N0,None,[(a,a,N0,None,[]) for a in E.LISTE]),
 "kucuk_top": ("KucukTop",None,(0,0,0),None,[("Kundak","Kundak",(0,0,0),None,[("Kuyruk",None,(0,0.02,1.68),None,[]),("HalkaL",None,(-0.31,0.36,0.48),None,[]),("HalkaR",None,(0.31,0.36,0.48),None,[])]),
    ("Namlu","Namlu",K.MUY,None,[("Agiz",None,(0,0,-1.36),None,[]),("Falya",None,K.FAL,None,[])]),("Teker_R","Teker",(0.455,0.345,0.03),None,[]),("Teker_L","Teker",(-0.455,0.345,0.03),(0,1,0,0),[])]),
}
def agac(k, ham, hedef):
    """düz glb -> oyunun düğüm ağacı (isimler ve konumlar sözleşme)"""
    b = open(ham,"rb").read(); n = struct.unpack("<I",b[12:16])[0]; j = json.loads(b[20:20+n]); bi = b[20+n:]; ms = {q["name"]:q["mesh"] for q in j["nodes"] if "mesh" in q}; N = []
    def yaz(d):
        ad,ag,yer,dn,co = d; i = len(N); N.append({"name":ad})
        if ag: N[i]["mesh"] = ms[ag]
        if any(yer): N[i]["translation"] = [round(float(q),5) for q in yer]
        if dn: N[i]["rotation"] = list(dn)
        c = [yaz(q) for q in co]
        if c: N[i]["children"] = c
        return i
    kok = yaz(AGAC[k]); j["nodes"] = N; j["scenes"] = [{"nodes":[kok]}]; j["scene"] = 0; s = json.dumps(j,separators=(",",":")).encode(); s += b" "*(-len(s)%4)
    open(hedef,"wb").write(b"glTF"+struct.pack("<II",2,12+8+len(s)+len(bi))+struct.pack("<I4s",len(s),b"JSON")+s+bi)

# ------------------------------------------------------------------ BATARYA (dev topun mevzisi)
import batarya as BT, batarya2 as BT2, batarya3 as BT3, batarya4 as BT4
def _k_iskele():
    """siperlik pişerken gölgeleyen iskele"""
    grup("k")
    with ic((0,-4.3,6.5)): BT.iskele()
_SO = {"Kup":1.15,"IriGulleA":0.95,"IriGulleB":0.95,"IriGulleC":0.95,"GulleYatagi":0.8,"CitIpA":0.9,"CitIpB":0.9,"Direk":0.8,"Tahta":1.35,"Ortu":1.0,"Sehpa":1.0,"CitKazikA":0.9,"CitKazikB":0.9,"CitKazikC":0.9,"SancakA":0.85,"SancakB":0.85,"KirintiTasA":1.2,"KirintiTasB":1.2,"KirintiYonga":1.3,"KirintiSamanA":1.6,"KirintiSamanB":1.6}
KUME.update({
 "bat_siperlik": dict(uz=4.0,ao=0.45,zemin=False,parca=[dict(ad="Siperlik",kur=BT.siperlik,tekduze=True)]),
 "bat_iskele": dict(uz=4.0,ao=0.45,parca=[dict(ad="Iskele",kur=BT.iskele,ayna=True,yerde=True), dict(ad="Bocurgat",kur=BT.bocurgat,yer=((12.,1.16,0),N0),adet=2), dict(ad="HalatBoy",kur=BT.halat_boy,yer=((14.,1.6,0),N0),adet=2), dict(ad="HalatDugum",kur=BT.halat_dugum,yer=((15.,1.,0),N0),adet=2)]),
 "bat_sepet": dict(uz=2.5,ao=0.35,parca=[dict(ad=a,kur=f,yer=((3.4*i,0,0),N0),yerde=True,onem={"SepetUzak":0.55,"SepetUzak2":0.55,"TorbaA":1.1,"TorbaB":1.1,"Ok":1.4}.get(a,1.)) for i,(a,f) in enumerate(BT2.LISTE.items())]),
 "bat_depo": dict(uz=2.5,ao=0.35,parca=[dict(ad=a,kur=f,yer=((5.2*i,0,0),N0),yerde=not a.startswith("Sancak"),onem=_SO.get(a,1.)) for i,(a,f) in enumerate((a,f) for a,f in BT3.LISTE.items() if a[0] != "_")]),
})
AGAC.update({
 "bat_siperlik": ("BatSiperlik",None,N0,None,[("Siperlik","Siperlik",N0,None,[])]),
 "bat_iskele": ("BatIskele",None,N0,None,[(a,a,N0,None,[]) for a in ("Iskele","Bocurgat","HalatBoy","HalatDugum")]),
 "bat_sepet": ("BatSepet",None,N0,None,[(a,a,N0,None,[]) for a in BT2.LISTE]),
 "bat_depo": ("BatDepo",None,N0,None,[(a,a,N0,None,[]) for a in BT3.LISTE if a[0] != "_"]),
})
KUME.update({
 "bat_doseme": dict(uz=2.5,ao=0.25,parca=[dict(ad="DosemeKenar",kur=BT4.LISTE["DosemeKenar"],yerde=True,tekduze=True),dict(ad="DosemeOrta",kur=BT4.LISTE["DosemeOrta"],yerde=True,tekduze=True,onem=0.42)]),
 "bat_uzak": dict(uz=4.0,ao=0.7,parca=[dict(ad=a,kur=BT4.LISTE[a],yer=((x,0,0),N0),yerde=True,onem=o) for a,x,o in (("KomsuA",0.,1.),("KomsuB",22.,1.),("KomsuC",44.,1.),("UzakMevzi",80.,0.55))]+[dict(ad="UzakSiperlik",kur=BT4.LISTE["UzakSiperlik"],yer=((110.,4.3,0),N0),onem=0.55)]),
})
AGAC.update({
 "bat_doseme": ("BatDoseme",None,N0,None,[(a,a,N0,None,[]) for a in ("DosemeKenar","DosemeOrta")]),
 "bat_uzak": ("BatUzak",None,N0,None,[(a,a,N0,None,[]) for a in ("KomsuA","KomsuB","KomsuC","UzakMevzi","UzakSiperlik")]),
})
