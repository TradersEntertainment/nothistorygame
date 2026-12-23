#!/usr/bin/env python3
"""Model izi: kişinin kendi gölgesi (scripts/npc/kisi_ao.gd) köşe NUMARASIYLA okunan, diske yazılan bir veridir; anahtarında yalnız
köşe sayısı var. Ağız kesimi yenilenince gövdenin köşe sırası değişip sayısı aynı kalırsa eski dosya kullanılır, yüzde köşeli lekeler
olur. Depodaki GLB'lerin izi (köşe yerleri + üçgenler) g_deri_yuz_yama_veri.gd IZ'e yazılır, anahtara girer (g_deri_yuz_yama.gd ao_ek).

    python3 tools/agiz35/iz.py        # GLB değişince koşun (yama.py da yazar)"""
import json
import os
import re
import sys
import zlib

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yuzey                                       # noqa: F401,E402  (tools/model yolunu ekler)
from glb import acc, oku                           # noqa: E402
VERI = os.path.join(KOK, "scripts", "npc", "g_deri_yuz_yama_veri.gd")


def iz(ad):
    j, b = oku(os.path.join(KOK, "assets", "models", "g", "kadro", ad + ".glb"))
    c = 0
    for m in j["meshes"]:
        for p in m["primitives"]:
            for k in (p["attributes"]["POSITION"], p["attributes"].get("JOINTS_0"), p["attributes"].get("WEIGHTS_0"), p.get("indices")):
                if k is not None:
                    c = zlib.crc32(acc(j, b, k).tobytes(), c)
    return "%08x" % (c & 0xFFFFFFFF)


def satir():
    ay = json.load(open(os.path.join(KOK, "tools", "agiz35", "ayar.json")))
    return "const IZ := {%s}" % ", ".join('"%s": "%s"' % (a, iz(a)) for a in ay if not a.startswith("_"))


if __name__ == "__main__":
    s = open(VERI).read()
    y = satir()
    s = re.sub(r"(?m)^const IZ := .*$", y, s) if "const IZ :=" in s else s.rstrip("\n") + "\n## Depodaki GLB'nin izi (tools/agiz35/iz.py): pişmiş gölgenin disk anahtarına girer\n" + y + "\n"
    open(VERI, "w").write(s)
    print(y)
