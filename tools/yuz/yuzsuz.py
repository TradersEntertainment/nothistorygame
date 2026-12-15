#!/usr/bin/env python3
"""G33b: yüzlü GLB'den YÜZSÜZ kaynak geri kurar (yuz.py'nin eklediklerini söker): yüz kemiği ağırlıkları Head'e döner,
ek üçgenler (tri0 sonrası: perde, diş, kapak) atılır, dudak yarığı kopyası köşeler (aynı konum + UV + normal) asıllarına
kaynar, kullanılmayan köşeler atılır, yüz kemikleri (son 7 düğüm / eklem) ve COLOR_0 / TEXCOORD_1 kalkar.
Gerekçe: halil2 yüzle birlikte üretildi (0.99.141), geçmişte yüzsüz sürümü yok; G31 nirengisi ağzı sarığa koymuştu.
  python3 tools/yuz/yuzsuz.py <ad> <çıktı_dizin> [--yol=<yüzlü glb>]
      → <çıktı_dizin>/<ad>.glb (YUZ_KAYNAK_DIZIN ile yuz.py'ye verilir)
  halil2 (G33b): --yol=<taban 9634d267 halil2.glb>; ardından olcu.json "elle" nirengisiyle yuz.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle
from glb import ekle, yaz
from yuz import YUZ_KEMIK, YUZ_KEMIK_G31, sikistir


def main(ad, dizin, yol=None):
    m = yukle(ad, yol)
    j, b = m["j"], m["b"]
    sk = j["skins"][0]
    adl = m["adlar"]
    # G31/G33b: 7 yüz kemiği; G33c: 9 (DudakUst, DudakAlt)
    ny = 9 if adl[-9:] == YUZ_KEMIK else 7
    assert adl[-ny:] == (YUZ_KEMIK if ny == 9 else YUZ_KEMIK_G31), adl[-ny:]
    nj = len(adl) - ny
    hi = adl.index("Head")
    J = m["J"].copy(); W = m["W"].copy()
    yz = J >= nj
    # yüz kemiği payları Head'e
    for i in np.nonzero(yz.any(1))[0]:
        d = {}
        for jj, ww in zip(J[i], W[i]):
            if ww <= 0:
                continue
            k = hi if jj >= nj else int(jj)
            d[k] = d.get(k, 0.0) + ww
        sr = sorted(d.items(), key=lambda t: -t[1])[:4]
        tw = sum(v for _, v in sr)
        J[i] = [a for a, _ in sr] + [0] * (4 - len(sr))
        W[i] = [v / tw for _, v in sr] + [0.0] * (4 - len(sr))
    assert not (J[W > 0] >= nj).any()
    # G33c: atılan üçgenler yalnız ek alanlar (perde/diş/kapak/rulo/dil). G31'in dudak yolunu bölerken eklediği deri
    # üçgenleri (bol_yol: tri0'dan SONRA eklenir) deridir: "[:tri0]" onları da atıyor, kaynakta kesik boyunca delik kalıyordu
    ex_ = m["g31b"]
    at_ = np.zeros(len(m["I"]), bool)
    for k_ in ("perde_tri", "dis_tri", "kapak_tri", "rulo_tri", "dil_tri"):
        if k_ in ex_:
            at_[ex_[k_][0]:ex_[k_][1]] = True
    I = m["I"][~at_].copy()
    # kaynak: aynı konum + UV köşe → en küçük indeks (G33c: normal anahtardan çıktı: G31 alt dudak kopyalarının normali
    # ters çevrilmişti, kaynamıyor ve kesik yüzsüz kaynakta kalıyordu; en küçük indeks = özgün köşe, normali doğru)
    anahtar = np.concatenate([np.round(m["P"] / 1e-6), np.round(m["UV"] / 1e-6)], 1).astype(np.int64)
    _, ilk, ters = np.unique(anahtar, axis=0, return_index=True, return_inverse=True)
    esle = ilk[ters.reshape(-1)]
    I = esle[I]
    # Not: G31 kesiğinin sarıktaki kalıntısı (eski dudak yolu boyunca astar adasının UV'si, küçük açık kıymıklar) kalır:
    # yakın dış köşeden UV aktarımı denendi, daha kötü (koyu leke) oldu.
    kul = np.unique(I)
    yeni = -np.ones(len(m["P"]), np.int64); yeni[kul] = np.arange(len(kul))
    I = yeni[I]
    pr = m["pr"]; at = pr["attributes"]
    for k in ("COLOR_0", "TEXCOORD_1"):
        at.pop(k, None)
    at["POSITION"] = ekle(j, b, m["P"][kul].astype(np.float32), "VEC3", 5126, 34962)
    at["NORMAL"] = ekle(j, b, m["N"][kul].astype(np.float32), "VEC3", 5126, 34962)
    at["TEXCOORD_0"] = ekle(j, b, m["UV"][kul].astype(np.float32), "VEC2", 5126, 34962)
    jt = 5121 if nj < 256 else 5123
    at["JOINTS_0"] = ekle(j, b, J[kul].astype(np.uint8 if jt == 5121 else np.uint16), "VEC4", jt, 34962)
    at["WEIGHTS_0"] = ekle(j, b, W[kul].astype(np.float32), "VEC4", 5126, 34962)
    ict = 5125 if len(kul) > 65535 else 5123
    pr["indices"] = ekle(j, b, I.reshape(-1).astype(np.uint32 if ict == 5125 else np.uint16), "SCALAR", ict, 34963)
    sk["inverseBindMatrices"] = ekle(j, b, m["ibm"][:nj].transpose(0, 2, 1).reshape(-1, 16).astype(np.float32), "MAT4", 5126)
    yuz_dugum = sk["joints"][nj:]
    assert sorted(yuz_dugum) == list(range(len(j["nodes"]) - ny, len(j["nodes"]))), yuz_dugum
    sk["joints"] = sk["joints"][:nj]
    for n in j["nodes"]:
        if "children" in n:
            n["children"] = [c for c in n["children"] if c not in yuz_dugum]
            if not n["children"]:
                del n["children"]
    j["nodes"] = j["nodes"][:len(j["nodes"]) - ny]
    for sc in j.get("scenes", []):
        sc["nodes"] = [x for x in sc["nodes"] if x not in yuz_dugum]
    ex = j.get("extras", {})
    for k in ("g31_yuz", "g31b"):
        ex.pop(k, None)
    j2, b2 = sikistir(j, b)
    os.makedirs(dizin, exist_ok=True)
    yaz(os.path.join(dizin, ad + ".glb"), j2, b2)
    print("YUZSUZ model=%s kose=%d->%d ucgen=%d->%d eklem=%d" % (ad, len(m["P"]), len(kul), len(m["I"]), len(I), nj))


if __name__ == "__main__":
    yol = None
    for a in sys.argv[3:]:
        if a.startswith("--yol="):
            yol = a[6:]
    main(sys.argv[1], sys.argv[2], yol)
