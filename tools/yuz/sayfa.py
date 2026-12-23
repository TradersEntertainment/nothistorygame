#!/usr/bin/env python3
"""G31 ifade sayfası (Python önizleme, oyundaki pozlarla aynı tablo): yüzlü GLB'yi yükler, yüz kemiklerine pozu uygular
(doğrusal deri), önden ve 3/4 yakın çizer. Kullanım: sayfa.py <çıktı.png> ad1 ad2 ...
POZ tablosu scripts/npc/g_deri_yuz.gd POZ ile AYNI tutulur (birim: ipd = göz arası, açılar radyan)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, doku, cizdoku, ON, rot_y, KADRO

IFADE = ["notr", "agiz_ac", "agiz_o", "agiz_e", "gulumse", "uzgun", "kas_kalk", "kas_cat", "goz_kirp", "alay"]
# Poz: kemik → (dönme ekseni (model uzayı), açı, öteleme (ipd biriminde, model uzayı x ön, y yukarı, z sağ))
# Köşe ve kaşlarda yan işareti: "+z" ötelemesi sağ kemikte +, sol kemikte − (dışa) — "dis" anahtarıyla.
# G31c (madde 6): kaş (üzgün iç uç 0,25 → 0,7 rad, kızgın) büyüdü; ağız köşesi pozları G31b
# değerinde (büyütülünce cep/diş dudak dışından taşıyordu — YUZTASMA)
POZ = {
    # G33d-2: çene ile alt dudak birlikte iner, üst dudak biraz kalkar (stilize açıklık; çene ucu inişi değişmez)
    "agiz_ac": {"Jaw": {"rz": -0.30}, "DudakAlt": {"t": [0.0, -0.08, 0.0]}, "DudakUst": {"t": [0.0, 0.06, 0.0]}},
    # G33: yalnız dudak köşesi (çene agiz_ac'tan; vizem çizelgesi çeneyi ayrı sürer)
    # G33 (2. tur, inceleme: "O hiç yuvarlak değil"): köşe daha içe, dudak daha öne
    # G33c: O/U'da dudak ortaları öne (yuvarlak, bıyığın altından alt dudak görünür); E/I'de üst dudak kalkar (üst dişler)
    # G33d: O/U daha toplu (köşe daha içe, dudak ortaları öne ve üst yukarı / alt aşağı: açıklık yüksekliği/genişliği
    # 0,34–0,43 → 0,42–0,54); çene O 0,70 → 0,58 (lip_sync.gd POZ; O açıklığı/yüz ≤ 0,06 kalır)
    "agiz_o": {"Agiz": {"t": [0.16, 0.0, -0.26]}, "DudakUst": {"t": [0.17, 0.045, 0.0]}, "DudakAlt": {"t": [0.17, -0.035, 0.0]}},
    "agiz_e": {"Agiz": {"t": [-0.03, 0.04, 0.18]}, "DudakUst": {"t": [-0.01, 0.035, 0.0]}, "DudakAlt": {"t": [-0.01, -0.01, 0.0]}},
    "gulumse": {"Agiz": {"t": [-0.03, 0.13, 0.08]}, "Kas": {"t": [0, 0.03, 0]}},
    "uzgun": {"Agiz": {"t": [0.0, -0.1, -0.03]}, "Kas": {"t": [0, 0.05, 0], "ic": 0.7}},
    "kas_kalk": {"Kas": {"t": [0.01, 0.18, 0]}},
    "kas_cat": {"Kas": {"t": [0.0, -0.12, -0.07], "ic": -0.4}},
    "goz_kirp": {"Kapak": {"kapa": 1.0}},
    "alay": {"Agiz_R": {"t": [-0.03, 0.14, 0.08]}, "Kas_L": {"t": [0, 0.09, 0]}},
    # G33c dudak halkası (IFADE dışı; LipSync.poz_ek sürer): F/V alt dudak üst dişlere, m/b/p dudaklar birleşik hafif basık
    "agiz_f": {"DudakAlt": {"t": [0.0, 0.04, 0.0]}, "DudakUst": {"t": [0.01, 0.05, 0.0]}},
    "agiz_m": {"DudakUst": {"t": [0.0, -0.01, 0.0]}, "DudakAlt": {"t": [0.0, 0.01, 0.0]}},
}
# G33c: DudakUst / DudakAlt (üst ve alt dudak ortası). DudakAlt çeneyle gider (uygula: önce çene dönmesi, sonra kendi ötelemesi)
YUZ_KEMIK = ["Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L", "DudakUst", "DudakAlt"]


def rotz(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def rotx(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def kemik_matris(ad, olc, poz, agirlik=1.0):
    """model uzayında kemik başına 4x4 deri matrisi (dinlenme = birim)"""
    ipd = olc["ipd"]
    M = {}
    for k, v in poz.items():
        hedef = [k] if k in YUZ_KEMIK else [k + "_R", k + "_L"]
        for h in hedef:
            sag = h.endswith("_R")
            R = np.eye(3); t = np.zeros(3)
            if "rz" in v:
                R = rotz(v["rz"] * agirlik * (olc.get("jaw_aci", 0.30) / 0.30 if h == "Jaw" else 1.0))
            if "t" in v:
                t = np.array(v["t"], float) * ipd * agirlik
                if not sag:
                    t[2] = -t[2]
            if "ic" in v:
                # kaşın iç ucu aşağı (+) / yukarı (−): ön eksen çevresinde dönme; iç uç merkeze bakan yan
                R = rotx((v["ic"] if sag else -v["ic"]) * agirlik) @ R
            if "kapa" in v:
                a = olc["kapak"][0 if sag else 1]
                if a is None:
                    continue
                R = rotz(-a * v["kapa"] * agirlik)
            M[h] = (R, t)
    return M


def yuvarlak_k(olc):
    """G33b: O/U köşe içe ötelemesi ağız yarı genişliğiyle orantılı (POZ değeri yarı genişliği 0,40 ipd olan ağız için;
    dar ağızda -0,26 ipd sabit öteleme köşeleri ortada birleştirip O'yu noktaya çeviriyordu)"""
    y = olc.get("agiz_yar")
    return float(y) / float(olc["ipd"]) / 0.40 if y else 1.0


def poz_karisim(ad, olc, agirliklar, m=None, ek=None):
    """Birden çok ifadenin bileşimi (oyundaki _uygula gibi): öteleme toplanır, dönmeler çarpılır; toplam çene açısı
    tam açık çene açısıyla sınırlı (DÜZELTME 8)."""
    ipd = olc["ipd"]
    rot = {k: np.eye(3) for k in YUZ_KEMIK}; tr = {k: np.zeros(3) for k in YUZ_KEMIK}
    jaw = 0.0
    cene = olc.get("jaw_aci", 0.30)
    tum = dict(agirliklar)
    for k, v in (ek or {}).items():
        tum[k] = v
    for ifd, a in tum.items():
        if a <= 0.001:
            continue
        for kn, v in POZ[ifd].items():
            for h in ([kn] if kn in YUZ_KEMIK else [kn + "_R", kn + "_L"]):
                sag = h.endswith("_R")
                if "rz" in v:
                    if h == "Jaw":
                        jaw += v["rz"] * cene / 0.30 * a
                    else:
                        rot[h] = rotz(v["rz"] * a) @ rot[h]
                if "t" in v:
                    t = np.array(v["t"], float) * ipd * a
                    if ifd == "agiz_o":
                        if kn == "Agiz":
                            # agizR: model başına O/U köşe öne / içe (olcu.json kose_on / kose_ic; yoksa POZ değeri;
                            # scripts/npc/g_deri_yuz.gd _uygula ile aynı)
                            t[0] = float(olc.get("kose_on", v["t"][0])) * ipd * a
                            t[2] = float(olc.get("kose_ic", v["t"][2])) * ipd * a
                        t[2] *= yuvarlak_k(olc)
                    if not sag:
                        t[2] = -t[2]
                    tr[h] = tr[h] + t
                if "ic" in v:
                    rot[h] = rotx((v["ic"] if sag else -v["ic"]) * a) @ rot[h]
                if "kapa" in v:
                    ka = (olc.get("kapak") or [None, None])[0 if sag else 1]
                    if ka:
                        rot[h] = rotz(-ka * v["kapa"] * a) @ rot[h]
    jaw = max(jaw, -cene)
    rot["Jaw"] = rotz(jaw) @ rot["Jaw"]
    return {k: (rot[k], tr[k]) for k in YUZ_KEMIK}


def uygula(m, Mk):
    adl = m["adlar"]
    P = m["P"]
    out = np.zeros_like(P)
    kal = np.ones(len(P))
    for k, (R, t) in Mk.items():
        if k not in adl:
            continue
        bi = adl.index(k)
        o = m["bag"][bi][:3, 3]
        w = (m["W"] * (m["J"] == bi)).sum(1)
        if k == "DudakAlt" and "Jaw" in adl:
            # G33c: alt dudak ortası çeneyle döner (çene menteşesi çevresinde), sonra kendi ötelemesi (dönmesi yok)
            Rj, _ = Mk["Jaw"]
            oj = m["bag"][adl.index("Jaw")][:3, 3]
            q = (P - oj) @ Rj.T + oj + t
        else:
            q = (P - o) @ R.T + o + t
        out += w[:, None] * q
        kal -= w
    return out + kal[:, None] * P


def sayfa(ad, olc, yol=None, boy=300, acilar=(0, 35), ifadeler=None):
    m = yukle(ad)
    tex = doku(m)
    from ortak import agirlik as ag
    wh = ag(m, "Head")
    for k in YUZ_KEMIK:
        if k in m["adlar"]:
            wh = wh + ag(m, k)
    sel = wh >= 0.3
    tri = m["I"][sel[m["I"]].any(1)]
    ph = m["P"][sel]
    G = olc.get("G")
    satirlar = []
    for aci in acilar:
        R = ON @ rot_y(aci).T if aci else ON
        Q = ph @ R.T
        # yakın: yüz (göz–çene) karenin yarısı
        cy = Q[:, 1].min() + 0.42 * (Q[:, 1].max() - Q[:, 1].min())
        cx = (Q[:, 0].min() + Q[:, 0].max()) / 2
        ol = (Q[:, 1].max() - Q[:, 1].min()) * 0.42
        sat = []
        for ifd in (ifadeler or IFADE):
            P2 = m["P"] if ifd == "notr" else uygula(m, poz_karisim(ad, olc, {ifd: 1.0}))
            img, _, _ = cizdoku(P2, tri, m["UV"], tex, R, (cx, cy), ol, boy=boy, vc=m["C"])
            from PIL import Image, ImageDraw
            im = Image.fromarray(img); d = ImageDraw.Draw(im)
            d.text((4, 4), ifd, fill=(255, 255, 255))
            sat.append(np.asarray(im))
        satirlar.append(np.concatenate(sat, 1))
    from PIL import Image, ImageDraw
    im = Image.fromarray(np.concatenate(satirlar, 0))
    ImageDraw.Draw(im).text((4, boy - 14), ad, fill=(255, 255, 0))
    if yol:
        im.save(yol)
    return im


if __name__ == "__main__":
    olc = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")))
    ims = [sayfa(a, olc[a]) for a in sys.argv[2:] if olc.get(a, {}).get("yuz")]
    if not ims:
        sys.exit(0)
    from PIL import Image
    W = max(i.width for i in ims); H = sum(i.height for i in ims)
    out = Image.new("RGB", (W, H))
    y = 0
    for i in ims:
        out.paste(i, (0, y)); y += i.height
    out.save(sys.argv[1])
