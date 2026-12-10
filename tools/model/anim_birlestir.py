#!/usr/bin/env python3
"""Aynı iskeletli Tripo GLB'lerinin animasyonlarını tek dosyada birleştirir (kadro modeli: rig v1.0 + iki retarget).

Kullanım: anim_birlestir.py <çıktı.glb> <taban.glb> [ek.glb ...] [--ref <eski_model.glb>]
- Taban dosyanın ağı, derisi ve dinlenme dönüşümleri korunur; eklerin animasyonları düğüm ADIYLA eşlenip eklenir.
- İskelet tutarlılığı: eklerin eklem adları ve ebeveynleri tabanla aynı, dinlenme TRS farkı ≤ 1e-4 değilse DURUR
  (sessiz yanlış birleştirme yok). --ref verilirse tabanın eklemleri eski modelin ilk eklemleriyle (ad + ebeveyn) aynı olmalı
  (g_deri.gd ve kavrama.gd kemikleri adla okur).
- Animasyon adlarından "preset:biped:", "Armature|" gibi önekler atılır (g_deri.gd "idle", "walk", ... adlarını arar).
- WEIGHTS_0 float32'ye çevrilir (parmak_nakil.py float ister); örnekleyici girdilerine min/max yazılır.
Çıktı: ANIMBIRLESTIR satırı (animasyon adları, kanal sayıları)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import oku, acc, ekle, yaz


def dur(msg):
    print("ANIMBIRLESTIR HATA " + msg)
    sys.exit(1)


def eklemler(j):
    if len(j.get("skins", [])) != 1:
        dur("deri sayısı %d (1 olmalı)" % len(j.get("skins", [])))
    js = j["skins"][0]["joints"]
    eb = {}
    for i, n in enumerate(j["nodes"]):
        for c in n.get("children", []):
            eb[c] = i
    adlar = [j["nodes"][i].get("name", "") for i in js]
    ebeveyn = [j["nodes"][eb[i]].get("name", "") if i in eb else "" for i in js]
    return js, adlar, ebeveyn


def trs(n):
    return (np.array(n.get("translation", [0, 0, 0]), float), np.array(n.get("rotation", [0, 0, 0, 1]), float),
            np.array(n.get("scale", [1, 1, 1]), float))


def temiz_ad(a):
    for ay in ("|", ":"):
        if ay in a:
            a = a.split(ay)[-1]
    return a.strip()


def main():
    args = sys.argv[1:]
    ref = None
    if "--ref" in args:
        k = args.index("--ref")
        ref = args[k + 1]
        del args[k:k + 2]
    if len(args) < 2:
        print(__doc__)
        sys.exit(2)
    cikti, taban, ekler = args[0], args[1], args[2:]
    j, b = oku(taban)
    if len(j.get("meshes", [])) != 1 or len(j["meshes"][0]["primitives"]) != 1:
        dur("ağ/primitive sayısı 1 değil")
    js, adlar, ebeveyn = eklemler(j)
    if ref:
        rj, _ = oku(ref)
        _, radlar, reb = eklemler(rj)
        for i, (a, e) in enumerate(zip(adlar, ebeveyn)):
            if i >= len(radlar) or radlar[i] != a or reb[i] != e:
                dur("eklem %d %s/%s eski modelde %s/%s" % (i, a, e, radlar[i] if i < len(radlar) else "-",
                                                         reb[i] if i < len(reb) else "-"))
    ad_dugum = {j["nodes"][i].get("name", ""): i for i in js}
    # Ağırlıklar float32
    pr = j["meshes"][0]["primitives"][0]
    wa = j["accessors"][pr["attributes"]["WEIGHTS_0"]]
    if wa["componentType"] != 5126:
        w = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(np.float64)
        w /= 255.0 if wa["componentType"] == 5121 else 65535.0
        s = w.sum(1, keepdims=True)
        w = np.where(s > 0, w / np.maximum(s, 1e-12), w)
        pr["attributes"]["WEIGHTS_0"] = ekle(j, b, w.astype(np.float32), "VEC4", 5126, 34962)
    # Taban animasyonlarının adları
    for an in j.get("animations", []):
        an["name"] = temiz_ad(an.get("name", ""))
    j.setdefault("animations", [])
    for ek in ekler:
        ej, eb = oku(ek)
        ejs, eadlar, eeb = eklemler(ej)
        if sorted(zip(eadlar, eeb)) != sorted(zip(adlar, ebeveyn)):
            dur("%s eklem adları/ebeveynleri tabanla aynı değil" % ek)
        for i in ejs:
            a = ej["nodes"][i].get("name", "")
            t0, r0, s0 = trs(j["nodes"][ad_dugum[a]])
            t1, r1, s1 = trs(ej["nodes"][i])
            if np.abs(t0 - t1).max() > 1e-4 or min(np.abs(r0 - r1).max(), np.abs(r0 + r1).max()) > 1e-4 or np.abs(s0 - s1).max() > 1e-4:
                dur("%s dinlenme TRS farkı: %s" % (ek, a))
        for an in ej.get("animations", []):
            yeni = {"name": temiz_ad(an.get("name", "")), "samplers": [], "channels": []}
            for sm in an["samplers"]:
                gi = acc(ej, eb, sm["input"]).astype(np.float32)
                go = acc(ej, eb, sm["output"]).astype(np.float32)
                ia = ekle(j, b, gi, "SCALAR", 5126)
                ot = ej["accessors"][sm["output"]]["type"]
                oa = ekle(j, b, go, ot, 5126)
                yeni["samplers"].append({"input": ia, "output": oa, "interpolation": sm.get("interpolation", "LINEAR")})
            for ch in an["channels"]:
                hd = ch["target"].get("node")
                if hd is None:
                    continue
                a = ej["nodes"][hd].get("name", "")
                if a not in ad_dugum:
                    dur("%s animasyon %s: düğüm %s tabanda yok" % (ek, yeni["name"], a))
                yeni["channels"].append({"sampler": ch["sampler"], "target": {"node": ad_dugum[a], "path": ch["target"]["path"]}})
            j["animations"].append(yeni)
    # Ad çakışması yok; örnekleyici girdilerinde min/max
    adl = [an["name"] for an in j["animations"]]
    if len(set(adl)) != len(adl):
        dur("aynı adlı animasyon: %s" % adl)
    if "idle" not in adl:
        dur("idle yok: %s" % adl)
    for an in j["animations"]:
        for sm in an["samplers"]:
            a = j["accessors"][sm["input"]]
            if "min" not in a:
                v = acc(j, b, sm["input"])
                a["min"] = [float(v.min())]
                a["max"] = [float(v.max())]
    yaz(cikti, j, b)
    print("ANIMBIRLESTIR TAMAM %s eklem=%d anim=%s" % (cikti, len(js),
          ",".join("%s:%d" % (an["name"], len(an["channels"])) for an in j["animations"])))


if __name__ == "__main__":
    main()
