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
# ------------------------------------------------------------------ ORDUGÂH (F1)
import ordugah1 as O1, ordugah2 as O2
_OY = {"Koruk":(6.,0,0),"Tabela":(0,2.50,-0.70)}
KUME.update({
 "ord_ocak": dict(uz=3.5,ao=0.40,parca=[dict(ad="Ocak",kur=O1.LISTE["Ocak"],yerde=True),dict(ad="KorYatagi",kur=O1.LISTE["KorYatagi"],onem=0.62),dict(ad="Tabela",kur=O1.LISTE["Tabela"],yer=((0,9.,0),(0,0,0)),onem=1.2),dict(ad="Koruk",kur=O2.LISTE["Koruk"],yer=((6.,0,0),(0,0,0)),yerde=True)]),
 "ord_dokum": dict(uz=3.0,ao=0.40,parca=[dict(ad=a,kur=O2.LISTE[a],yer=((x,y,0),(0,0,0)),yerde=a != "VincYuk",onem=o) for a,x,y,o in (("Kalip",44,0,1.45),("Vinc",0,0,0.9),("VincYuk",6,5.,1.),("Cukur",12,0,0.85),("KalipDibi",16,0,1.),("TakimAskisi",20,0,1.15),("KulceYigini",24,0,1.2),("KomurYigini",28,0,1.),("OdunIstifi",32,0,0.9),("SuTeknesi",36,0,1.),("Curuf",40,0,1.))]),
})
for k_ in ("ord_ocak","ord_dokum"): AGAC[k_] = (k_.title().replace("_",""),None,N0,None,[(p["ad"],p["ad"],N0,None,[]) for p in KUME[k_]["parca"]])
import ordugah3 as O3, ordugah4 as O4, ordugah5 as O5
def _ord(L, l, uz=3.0, ao=0.40): return dict(uz=uz,ao=ao,parca=[dict(ad=a,kur=L[a],yer=((x,y,0),(0,0,0)),yerde=y == 0,onem=o) for a,x,y,o in l])
KUME.update({
 "ord_mutfak": _ord(O3.LISTE,(("TenteDirek",0,0,0.80),("KazanA",8,0,1.25),("KazanB",12,0,1.35),("KazanC",16,0,1.25),("DevKazan",21,0,0.95),("Cuvallar",31,0,1.0),("Aski",36,0.001,1.25),("Kutuk",42,0,1.1))),
 "ord_sofra": _ord({**O4.LISTE,"Tezgah":O3.LISTE["Tezgah"]},(("Tezgah",22,0,1.35),("Dograma",0,0,1.6),("SofraSol",5,0,1.35),("SofraSag",10,0,1.35),("ErzakYer",16,0,0.85)),2.0,0.22),
 "ord_meydan": _ord(O5.LISTE,(("Tabela",0,0,1.0),("BayrakDirek",6,0,0.75),("HattatMasa",12,0,1.15),("TercumanMasa",18,0,1.15),("Ors",24,0,1.1),("GulleTezgah",30,0,1.0),("YaySehpa",36,0,0.9),("OkSepeti",40,0,0.8),("OturmaOcagi",44,0,0.95),("Fener",48,3.0,1.1),("FenerDirek",51,0,0.8))),
 "ord_agil": _ord(O3.LISTE,(("Kumes",0,0,1.0),("CitPanoA",5,0,0.9),("CitPanoB",9,0,0.9))),
})
for k_ in ("ord_mutfak","ord_sofra","ord_meydan","ord_agil"): AGAC[k_] = (k_.title().replace("_",""),None,N0,None,[(p["ad"],p["ad"],N0,None,[]) for p in KUME[k_]["parca"]])

# bezler (iki yüzlü çizilir), esir alanı, pazar
import ordugah6 as O6
KUME.update({
 "ord_bez": _ord({**O3.LISTE,**O5.LISTE,**O6.LISTE},(("TenteBez",0,0.001,1.0),("BayrakBez",9,3.0,1.2),("PazarTente",16,0.001,1.0))),
 "ord_esir": _ord(O6.LISTE,(("KazikA",0,0,0.80),("KazikB",5,0,0.80),("SiperA",10,0,1.0),("SiperB",14,0,1.0),("SiperC",18,0,1.0),("Mangal",22,0,1.1),("MangalKor",24,0.001,0.9),("KampAtesi",42,0,1.0),("KampKor",45,0.001,0.9),("Mesale",48,5.0,0.8),("EsirTahta",26,3.0,1.2),("Hasir",30,0,0.8),("OrtuluMal",35,0,0.9))),
 "ord_pazar": _ord(O6.LISTE,(("PazarTezgah",0,0,0.95),("MalMeyve",6,0,1.25),("MalSebze",11,0,1.25),("MalEkmek",16,0,1.25),("MalBalik",21,0,1.25),("MalKap",26,0,1.25)),2.0,0.22),
})
for k_ in ("ord_bez","ord_esir","ord_pazar"): AGAC[k_] = (k_.title().replace("_",""),None,N0,None,[(p["ad"],p["ad"],N0,None,[]) for p in KUME[k_]["parca"]])
