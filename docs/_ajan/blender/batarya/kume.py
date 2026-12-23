# kume.py — oyuna giden kümeler: parça listesi (ad, kurucu, yer, ayna) ve düğüm ağacı. Her küme tek atlas.
import json, struct
from araz import ic, grup
N0 = (0,0,0)
KUME = {}; AGAC = {}               # dökümhanenin kendi kümeleri (küçük top, dev top, bombard, eşya) burada yok: yalnız bat_*
# düğüm ağacı: ad -> (ağ, yer, dönüş kuaterniyonu, çocuklar)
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
KUME.update({"bat_alet": dict(uz=1.2,ao=0.18,zemin=False,parca=[dict(ad=a,kur=f,yer=((4.*i,0,0),N0),onem={"Balyoz":1.8}.get(a,1.)) for i,(a,f) in enumerate(BT3.ALET.items())])})
AGAC.update({"bat_alet": ("BatAlet",None,N0,None,[(a,a,N0,None,[]) for a in BT3.ALET])})
