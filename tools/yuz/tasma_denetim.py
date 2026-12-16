#!/usr/bin/env python3
"""G31b YUZTASMA (DÜZELTME 2): ağız içi perdesi / diş bandı / göz kapağı yüz silüetinin ya da dudak açıklığının dışına
taşıyor mu. Yüzlü GLB yüklenir, poz uygulanır (doğrusal deri, oyundaki POZ tablosu), z-tamponlu üçgen kimliği
tamponuyla 0°, ±45°, ±90° çizilir.
  Ölçüt (a): görünür perde/diş pikseli, izdüşürülmüş dudak açıklığı çokgeninin (+1 px) dışında = 0  (0°, ±45°)
  Ölçüt (b): arka plana (4-komşu) değen perde/diş/kapak pikseli = 0                                    (bütün açılar)
  G33d (b, YENİ TANIM — ölçüt sahibinin kararı): taşma = ağız içi (rulo, cep, diş, dil) pikselinin, aynı açıdan ve aynı
     pozda ağız içi GİZLENMİŞ yüzün (deri + dudak dış hattı) siluetinin DIŞINA çıkması. Dudak dış hattı = pozlu dudak
     halkası köşelerinin (DudakUst/DudakAlt ağırlıklı ve kesik köşeleri) izdüşümünün dışbükey zarfı: dudak aralığından
     (profilde dudaklar arasındaki çentikten) görünen ağız içi gerçek ağız görünüşüdür, taşma değildir. Eski (b) yan
     sütunda (ESKI_B, TASMA_ESKI=1 ile eski tanım ölçüt olur). Kapak pikseli eski kuraldadır.
Pozlar: agiz_ac, agiz_o, agiz_e, agiz_ac+gulumse/uzgun/alay, konuşma (0,7 agiz_ac + 0,8 agiz_o), goz_kirp, ve ağız kapalı
gulumse / uzgun / alay (G31b: köşeler oynarken diş ve perde deriden sızmamalı; kapalı ağızda dudak çokgeni alansız).
Satır: YUZTASMA model=<ad> piksel=<N> a=<N> b=<N> [en_kotu=<poz@açı>]; son satır YUZTASMA_TOPLAM.
Kullanım: tasma_denetim.py [--kare=<klasör>] [--cikti=test/yuztasma.txt] [ad...]"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, cizdoku, ON, rot_y, agirlik
from sayfa import uygula, poz_karisim

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")
POZLAR = {
    "agiz_ac": {"agiz_ac": 1.0},
    # G33b: vizem köşe pozları oyundaki en büyük bileşimleriyle (çene = statik vizem çenesi × model cene_a, aşağıda;
    # tools/agiz/statik_poz.json = LipSync.statik_poz)
    "agiz_o": {"agiz_ac": 0.6907, "agiz_o": 0.8},
    "agiz_e": {"agiz_ac": 0.5567, "agiz_e": 0.8},
    "ac+gulumse": {"agiz_ac": 1.0, "gulumse": 1.0},
    "ac+uzgun": {"agiz_ac": 1.0, "uzgun": 1.0},
    "ac+alay": {"agiz_ac": 1.0, "alay": 1.0},
    "konusma": {"agiz_ac": 0.7, "agiz_o": 0.8},
    "goz_kirp": {"goz_kirp": 1.0},
    # G33b vizem pozları: tools/agiz/statik_poz.json (LipSync.statik_poz: tutulan, vurgulu vizem); agiz_ac burada vizem
    # çenesidir, denetle() model başına cene_a ile çarpar (g_deri_yuz.gd: ag.x × cene_a)
    "vz_ACIK": {"agiz_ac": 1.0, "agiz_e": 0.25},
    "vz_O": {"agiz_ac": 0.6907, "agiz_o": 0.8},
    "vz_U": {"agiz_ac": 0.6082, "agiz_o": 0.85},
    "vz_E": {"agiz_ac": 0.5567, "agiz_e": 0.8},
    "vz_I": {"agiz_ac": 0.4845, "agiz_e": 0.9799},
    "vz_DIS": {"agiz_ac": 0.1443, "agiz_e": 0.2957},
    "vz_F": {"agiz_ac": 0.1237, "agiz_e": 0.1532, "agiz_f": 1.0},     # G33c: alt dudak üst dişe (LipSync.poz_ek)
    "vz_ORTA": {"agiz_ac": 0.1959, "agiz_e": 0.1209},
    "vz_KAPALI": {"agiz_m": 1.0},     # G33c: dudaklar birleşik basık (agiz_m)     # dudaklar dinlenmede birleşik (lip_sync.gd POZ KAPALI = 0, 0, 0)
    # gülümserken geniş köşe gülümsemeye yer bırakır (g_deri_yuz.gd: agiz_e × (1 − gulumse))
    "vz_ACIK+gulumse": {"agiz_ac": 1.0, "agiz_e": 0.25 * 0.25, "gulumse": 0.75},
    # G31b (motor içi karede bulundu): ağız KAPALIYKEN ifade — köşeler oynar, diş/perde deriden sızmamalı
    "gulumse": {"gulumse": 1.0},
    "uzgun": {"uzgun": 1.0},
    "alay": {"alay": 1.0},
}
# G33d: vizem pozlarının çene / köşe değerleri tools/agiz/statik_poz.json'dan (LipSync.statik_poz; elle kopya kayıyordu)
_ST = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "agiz", "statik_poz.json")))
for _v, _k in (("ACIK", "A"), ("O", "O"), ("U", "U"), ("E", "E"), ("I", "I"), ("DIS", "DIS"), ("F", "F"), ("ORTA", "ORTA")):
    _x = _ST[_k]
    _d = {"agiz_ac": _x[0]}
    if _x[1] > 0:
        _d["agiz_o"] = _x[1]
    if _x[2] > 0:
        _d["agiz_e"] = _x[2]
    if _v == "F":
        _d["agiz_f"] = 1.0
    POZLAR["vz_" + _v] = _d
POZLAR["agiz_o"] = dict(POZLAR["vz_O"])
POZLAR["agiz_e"] = dict(POZLAR["vz_E"])
ACILAR = [0, 45, -45, 90, -90]
BOY = 256
AYRINTI = os.environ.get("TASMA_AYRINTI") == "1"
ESKI = os.environ.get("TASMA_ESKI") == "1"
## son denetle() çağrısında eski tanımlı (b) toplamı (yan sütun)
ESKI_B = [0]


def denetle(ad, olc, kare_dir=None, yol=None, ayrinti=False, suclu=None, secim=None, kotu=None):
    """Dönüş: (a, b, en_kötü) ya da ayrinti=True ise (a, b_ağız (perde/diş), b_kapak).
    suclu: verilirse taşan piksellerin üçgenlerinin köşe indeksleri {köşe: "a"|"b"} buraya yazılır (araç düzeltmesi).
    secim: yalnız bu (poz, açı) çiftleri (araç düzeltme döngüsü hızı); kotu: taşan (poz, açı) çiftleri buraya."""
    m = yukle(ad, yol)
    ex = m.get("g31b") or {}
    if "perde_tri" not in ex:
        return None
    ipd = olc["ipd"]
    sinif = np.zeros(len(m["I"]), np.int8)          # 1 perde/diş, 2 kapak
    for k in ("perde_tri", "dis_tri"):
        a, b = ex[k]; sinif[a:b] = 1
    a, b = ex["kapak_tri"]; sinif[a:b] = 2
    ust = np.array(ex["dudak_ust"]); alt = np.array(ex["dudak_alt"])
    # yüz bölgesi: ağız ortasına 2,6 ipd içindeki üçgenler (kesik kenarı ağızdan uzak)
    mc = 0.5 * (m["P"][ust[0]] + m["P"][ust[-1]])
    from PIL import Image, ImageDraw
    from scipy.ndimage import binary_dilation
    top_a = 0; top_b = 0; en = (0, ""); top_bk = 0; top_eski = 0
    # G33d: dudak dış hattı köşeleri (pozlu izdüşümün dışbükey zarfı siluete eklenir)
    dudak_k = np.nonzero((agirlik(m, "DudakUst") > 0.2) | (agirlik(m, "DudakAlt") > 0.2))[0]
    dudak_k = np.unique(np.concatenate([dudak_k, ust, alt]))
    kareler = []
    for pz, ag in POZLAR.items():
        if secim is not None and not any(pz == s_[0] for s_ in secim):
            continue
        if pz.startswith("vz_") or pz in ("agiz_o", "agiz_e"):
            # G33: oyundaki model başına vizem köşe çarpanı (g_deri_yuz.gd: agiz_o/agiz_e × kose)
            ko = float(olc.get("kose_o", 1.0)); ke = float(olc.get("kose_e", 1.0))
            ca = float(olc.get("cene_a", 0.8))
            kg = float(olc.get("kose_g", 1.0))      # G33b: konuşurken (çene açık) gülümseme köşesi model başına
            ag = {k: (x * ko if k == "agiz_o" else x * ke if k == "agiz_e" else x * ca if k == "agiz_ac"
                      else x * (1.0 - (1.0 - kg) * min(ag.get("agiz_ac", 0.0), 1.0)) if k == "gulumse" else x) for k, x in ag.items()}
        P2 = uygula(m, poz_karisim(ad, olc, ag))
        for aci in ACILAR:
            if secim is not None and (pz, aci) not in secim:
                continue
            R = ON @ rot_y(aci).T
            q = mc @ R.T
            ol = 1.5 * ipd
            # bütün ağ (kesik yok: silüet gerçek); pencereye düşmeyen üçgenler önceden elenir
            Qa = P2 @ R.T
            vx = (Qa[:, 0] - q[0]) / ol; vy = (Qa[:, 1] - q[1] - 0.3 * ipd) / ol
            tx = vx[m["I"]]; ty = vy[m["I"]]
            tri = np.nonzero((tx.max(1) > -1.05) & (tx.min(1) < 1.05) & (ty.max(1) > -1.05) & (ty.min(1) < 1.05))[0]
            Is = m["I"][tri]; sn = sinif[tri]
            _, tid, _ = cizdoku(P2, Is, m["UV"], np.zeros((2, 2, 3), np.uint8), R, (q[0], q[1] + 0.3 * ipd), ol, boy=BOY, isik=False)
            dolu = tid >= 0
            sc = np.where(dolu, sn[np.maximum(tid, 0)], -1)
            ozel = sc >= 1
            # (b) arka plana komşu
            bos = ~dolu
            kom = np.zeros_like(bos)
            kom[1:, :] |= bos[:-1, :]; kom[:-1, :] |= bos[1:, :]; kom[:, 1:] |= bos[:, :-1]; kom[:, :-1] |= bos[:, 1:]
            nb_eski = int((ozel & kom).sum())
            top_eski += nb_eski
            nb = nb_eski
            if not ESKI:
                # G33d: ağız içi gizli yüz (deri + kapak) siluetine dudak dış hattı zarfı eklenir; ağız içi bunun dışındaysa taşma
                deri = sn != 1
                _, tid2, _ = cizdoku(P2, Is[deri], m["UV"], np.zeros((2, 2, 3), np.uint8), R, (q[0], q[1] + 0.3 * ipd), ol,
                                     boy=BOY, isik=False)
                sil = tid2 >= 0
                Qd = P2[dudak_k] @ R.T
                dx = (Qd[:, 0] - q[0]) / ol * (BOY / 2) + BOY / 2
                dy = BOY / 2 - (Qd[:, 1] - (q[1] + 0.3 * ipd)) / ol * (BOY / 2)
                try:
                    from scipy.spatial import ConvexHull
                    pts = np.stack([dx, dy], 1)
                    hv = ConvexHull(pts).vertices
                    imh = Image.new("L", (BOY, BOY), 0)
                    ImageDraw.Draw(imh).polygon([tuple(pts[i]) for i in hv], fill=1, outline=1)
                    sil |= np.asarray(imh) > 0
                except Exception:   # noqa: BLE001  (düz zarf: dudak köşesi yok)
                    pass
                sil = binary_dilation(sil, iterations=1)
                nb = int(((sc == 1) & ~sil).sum()) + int(((sc == 2) & kom).sum())
            top_bk += int(((sc == 2) & kom).sum())
            na = 0
            if abs(aci) <= 45 and pz != "goz_kirp":
                Q = P2 @ R.T
                sx = (Q[:, 0] - q[0]) / ol * (BOY / 2) + BOY / 2
                sy = BOY / 2 - (Q[:, 1] - (q[1] + 0.3 * ipd)) / ol * (BOY / 2)
                cok = [(sx[i], sy[i]) for i in ust] + [(sx[i], sy[i]) for i in alt[::-1]]
                im = Image.new("L", (BOY, BOY), 0)
                ImageDraw.Draw(im).polygon(cok, fill=1, outline=1)
                poli = binary_dilation(np.asarray(im) > 0, iterations=1)
                na = int(((sc == 1) & ~poli).sum())
            top_a += na; top_b += nb
            if kotu is not None and na + nb:
                kotu.add((pz, aci))
            if suclu is not None and na + nb:
                ma = ((sc == 1) & ~poli) if (abs(aci) <= 45 and pz != "goz_kirp") else np.zeros_like(ozel)
                mb = (ozel & kom) if ESKI else (((sc == 1) & ~sil) | ((sc == 2) & kom))
                for tur, mk in (("a", ma), ("b", mb)):
                    for t in set(tid[mk].tolist()):
                        for v in Is[t].tolist():
                            suclu.setdefault(v, tur)
            if AYRINTI and na + nb:
                ys, xs = np.nonzero((ozel & kom) | ((sc == 1) & ~poli if (abs(aci) <= 45 and pz != "goz_kirp") else np.zeros_like(ozel)))
                print("  %s@%d a=%d b=%d sinif=%s yx=%s" % (pz, aci, na, nb, sorted(set(sc[ys, xs].tolist())), list(zip(ys[:4].tolist(), xs[:4].tolist()))))
            if na + nb > en[0]:
                en = (na + nb, "%s@%d" % (pz, aci))
            if kare_dir is not None and pz in ("agiz_ac", "konusma", "goz_kirp"):
                img = np.full((BOY, BOY, 3), 40, np.uint8)
                img[dolu] = (150, 150, 150)
                img[sc == 1] = (200, 40, 40)
                img[sc == 2] = (40, 160, 220)
                if abs(aci) <= 45 and pz != "goz_kirp":
                    img[(sc == 1) & ~poli] = (255, 255, 0)
                img[ozel & kom] = (255, 0, 255)
                kareler.append(img)
    if kare_dir is not None and kareler:
        os.makedirs(kare_dir, exist_ok=True)
        sat = [np.concatenate(kareler[i:i + len(ACILAR)], 1) for i in range(0, len(kareler), len(ACILAR))]
        Image.fromarray(np.concatenate(sat, 0)).save(os.path.join(kare_dir, ad + ".png"))
    ESKI_B[0] = top_eski
    if ayrinti:
        return top_a, top_b - top_bk, top_bk
    return top_a, top_b, en[1]


if __name__ == "__main__":
    olc = json.load(open(OLCU))
    kare_dir = None; cikti = None
    adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--kare="):
            kare_dir = a[7:]
        elif a.startswith("--cikti="):
            cikti = a[8:]
        else:
            adlar.append(a)
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz"))
    satir = []; top = 0; say = 0
    for ad in adlar:
        r = olc.get(ad, {})
        if not r.get("yuz"):
            continue
        s = denetle(ad, r, kare_dir)
        if s is None:
            t = "YUZTASMA model=%s HATA g31b_yok" % ad
            top += 1
        else:
            t = "YUZTASMA model=%s piksel=%d a=%d b=%d eski_b=%d%s" % (ad, s[0] + s[1], s[0], s[1], ESKI_B[0],
                                                                     (" en_kotu=" + s[2]) if s[2] else "")
            top += s[0] + s[1]
            r["tasma"] = s[0] + s[1]
        say += 1
        print(t, flush=True); satir.append(t)
    son = "YUZTASMA_TOPLAM %s model=%d piksel=%d" % ("PASS" if top == 0 else "FAIL", say, top)
    print(son); satir.append(son)
    if cikti:
        open(cikti, "a").write("\n".join(satir) + "\n")
