#!/usr/bin/env python3
"""KUM HAVUZU D0: bölüm × dünya matrisi.

63 bölüm dosyasını (scripts/chapter*.gd) tarar: hangi dünya/set kurucularını kullanıyor, kaç sabit Vector3, await ve
autotest başvurusu var; birincil dünyayı ve taşıma düzeyi adayını (L0/L1/set) önerir.
Kullanım: python3 tools/kum/bolum_matrisi.py [ÇIKTI.md]   (varsayılan docs/_kum/BOLUM_MATRISI.md)
"""
import glob
import os
import re
import sys

KOK = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
# Dünya aileleri: öncelik sırasıyla (ilk eşleşen birincil)
AILELER = [
    ("yeni sur seti (v2 kesiti)", ["SurSet", "SurSetSahne", "SurHub", "SurOyun", "Blachernae"]),
    # ByzCity yeni kipte v2 şehrini IstBaglama ile kurar (6, 10h, 13, 23, 44b)
    ("İstanbul v2 hub", ["IstBaglama", "ByzCity"]),
    ("Haliç / deniz / Galata", ["HornWorld", "Horn", "SeaWalls", "SeaBattle", "Galata", "GalataView", "Bogaz", "Petrion"]),
    ("eski dünya: ordugâh / ova", ["CampDay", "World1453", "SiegeField", "Camp", "Garrison", "ThraceRoad", "TrainingYard", "Slipway"]),
    ("eski dünya: şehir", ["FallenCity", "Ayasofya", "LandWalls"]),
    ("ayrı set (iç mekân / başka yer)", ["Bureau", "Street1977", "Street2026", "EdirneYard", "EdirnePalace", "OtagHall", "Garage",
                                        "Bedroom", "HardwareStore", "Monday", "Cistern", "Vista"]),
]
ELLE = {
    "8y_towel": ("yeni sur seti (v2 kesiti)", "8y'nin beyaz havlu yan dosyası (8y sahnesinde koşar)"),
    "21o": ("ayrı set (iç mekân / başka yer)", "yeraltı: lağım (kendi seti)"),
    "10l": ("ayrı set (iç mekân / başka yer)", "yeraltı: lağım (kendi seti)"),
}
KADRO = ["Assault", "WaveRunner", "StoryDuel", "Duelist", "CannonCrew", "Gunner", "Crowd", "PoseCrew", "NightArmy", "Rout",
         "Walker", "RectNav", "Melee"]
DUZEY = {
    "yeni sur seti (v2 kesiti)": "L1 adayı (dünya zaten v2; betik adlı noktaya)",
    "İstanbul v2 hub": "L1 adayı (hub; çapa sözleşmesi gerekir)",
    "Haliç / deniz / Galata": "L0 (deniz ailesi, D7)",
    "eski dünya: ordugâh / ova": "L0 (önce dünyası v2'ye; mesafe/süre büyür)",
    "eski dünya: şehir": "L0 (önce dünyası v2'ye)",
    "ayrı set (iç mekân / başka yer)": "set .kum (kendi orijinli, kapıyla bağlı)",
    "özel": "elle bakılacak",
}


def say(rx, s):
    return len(re.findall(rx, s))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(KOK, "docs", "_kum", "BOLUM_MATRISI.md")
    rows = []
    for p in sorted(glob.glob(os.path.join(KOK, "scripts", "chapter*.gd"))):
        ad = os.path.basename(p)[len("chapter"):-3]
        s = open(p, encoding="utf-8").read()
        kul = {}
        for _, ks in AILELER:
            for k in ks:
                n = say(r"\b%s\b" % k, s)
                if n:
                    kul[k] = n
        birincil = "özel"
        ikincil = []
        for aile, ks in AILELER:
            if any(k in kul for k in ks):
                if birincil == "özel":
                    birincil = aile
                else:
                    ikincil.append(aile)
        notu = ""
        if ad in ELLE:
            birincil, notu = ELLE[ad]
        elif len(ikincil) >= 2:
            notu = "çok dünyalı: " + "; ".join(ikincil)
        elif ikincil:
            notu = "ayrıca: " + ikincil[0]
        kadro = [k for k in KADRO if re.search(r"\b%s\b" % k, s)]
        rows.append({
            "ad": ad, "satir": s.count("\n") + 1, "v3": say(r"Vector3\(", s), "aw": say(r"\bawait\b", s),
            "at": say(r"autotest", s), "aile": birincil,
            "kur": ", ".join("%s×%d" % (k, n) for k, n in sorted(kul.items(), key=lambda x: -x[1])[:6]),
            "kadro": ", ".join(kadro), "not": notu,
        })

    def anahtar(r):
        m = re.match(r"(\d+)(.*)", r["ad"])
        return (int(m.group(1)), m.group(2)) if m else (999, r["ad"])

    rows.sort(key=anahtar)
    # L1 adayları içinde pilot kolaylığı: daha az sabit konum ve await daha kolay
    l1 = [r for r in rows if r["aile"].startswith("yeni sur") or r["aile"].startswith("İstanbul v2")]
    l1.sort(key=lambda r: r["v3"] + r["aw"])
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as f:
        f.write("# Bölüm × dünya matrisi (KUM HAVUZU D0)\n\n")
        f.write("Otomatik tarama: `python3 tools/kum/bolum_matrisi.py`. Birincil dünya, bölümün kullandığı kurucuların öncelik sırasıyla ilk "
                "eşleşen ailesidir (yeni sur seti > v2 hub > deniz > eski ova > eski şehir > ayrı set). Sayılar betikteki sabit "
                "`Vector3(`, `await` ve `autotest` geçişleri: taşımanın kabaca iş yükü.\n\n")
        aileler = {}
        for r in rows:
            aileler.setdefault(r["aile"], []).append(r["ad"])
        f.write("## Özet\n\n| Birincil dünya | Bölüm sayısı | Düzey adayı | Bölümler |\n|---|---|---|---|\n")
        for aile, _ in AILELER + [("özel", [])]:
            if aile in aileler:
                f.write("| %s | %d | %s | %s |\n" % (aile, len(aileler[aile]), DUZEY[aile], ", ".join(aileler[aile])))
        f.write("\nToplam %d bölüm dosyası, %d satır, %d sabit Vector3, %d await.\n\n" % (
            len(rows), sum(r["satir"] for r in rows), sum(r["v3"] for r in rows), sum(r["aw"] for r in rows)))
        f.write("## Pilot (D5) için en kolay L1 adayları\n\nSabit konum + await toplamı en az olanlar (pilot önerisi 28o: suru fon olan, zaten yeni sette):\n\n")
        f.write("| Bölüm | Satır | Vector3 | await | Kadro |\n|---|---|---|---|---|\n")
        for r in l1[:12]:
            f.write("| %s | %d | %d | %d | %s |\n" % (r["ad"], r["satir"], r["v3"], r["aw"], r["kadro"]))
        f.write("\n## Bütün bölümler\n\n| Bölüm | Satır | Vector3 | await | autotest | Birincil dünya | Kurucular (ilk 6) | Kadro katmanı | Düzey adayı | Not |\n")
        f.write("|---|---|---|---|---|---|---|---|---|---|\n")
        for r in rows:
            f.write("| %s | %d | %d | %d | %d | %s | %s | %s | %s | %s |\n" % (r["ad"], r["satir"], r["v3"], r["aw"], r["at"],
                                                                           r["aile"], r["kur"], r["kadro"], DUZEY[r["aile"]], r["not"]))
    print("yazıldı:", out, len(rows), "bölüm")
    for aile in aileler:
        print("  %-36s %2d" % (aile, len(aileler[aile])))


if __name__ == "__main__":
    main()
