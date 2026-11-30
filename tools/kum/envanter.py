#!/usr/bin/env python3
"""KUM HAVUZU D0: dört sınıflı varlık envanteri.

Girdi: tests/_kum/varlik_envanter.tscn'nin günlüğü (VARLIK satırları: v2 kataloğunun her kaydı düz zeminde tek başına
kurulup ölçülür). Katalog dışındaki kurucular (ev tipleri, CC0 eşya modelleri, çadır, merdiven, kuşatma kulesi, at,
asker, bölüme gömülü toplar) kaynak taramasıyla eklenir.
Kullanım:
  godot --headless --path . res://tests/_kum/varlik_envanter.tscn > /tmp/varlik.log
  python3 tools/kum/envanter.py /tmp/varlik.log [ÇIKTI.md]      (varsayılan docs/_kum/VARLIK_ENVANTERI.md)
"""
import glob
import os
import re
import sys

KOK = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
SINIF_AD = {
    "anit": "coğrafyaya bağlı anıt",
    "serpme": "serpme (fırça)",
    "tekil": "tekil",
    "baglam": "bağlama bağımlı",
}


def oku(log):
    rows = []
    rx = re.compile(r"^VARLIK id=(\S+) mod=(\S+) tur=(\S*) sinif=(\S+) ms=([\d.]+) ucgen=(\d+) dugum=(\d+) boyut=(\S+) ad=(.*)$")
    for raw in open(log, encoding="utf-8", errors="replace"):
        m = rx.match(raw.strip())
        if m:
            rows.append({"id": m.group(1), "mod": m.group(2), "tur": m.group(3), "sinif": m.group(4), "ms": float(m.group(5)),
                         "ucgen": int(m.group(6)), "dugum": int(m.group(7)), "boyut": m.group(8),
                         "ad": m.group(9).replace("_", " ")})
    return rows


def kaynak_tara():
    """Katalog dışındaki tekil ve bağlam kurucuları: dosya:satır ile."""
    out = []

    def ara(dosya, rx, sinif, aciklama, coklu=False):
        p = os.path.join(KOK, dosya)
        if not os.path.exists(p):
            return
        for i, ln in enumerate(open(p, encoding="utf-8"), 1):
            m = re.search(rx, ln)
            if m:
                out.append({"sinif": sinif, "kurucu": m.group(1) if m.groups() else ln.strip()[:60], "yer": "%s:%d" % (dosya, i),
                            "aciklama": aciklama})
                if not coklu:
                    return

    ara("scripts/world/ist/evler.gd", r"static func (build_\w+)\(", "tekil", "ev tipi (sıra ev, dükkânlı, kule ev, kulübe...)", True)
    ara("scripts/world/ist/ordugah_cadir.gd", r"static func (mesh)\(", "tekil", "ordugâh çadırı (tür: kind)")
    ara("scripts/level/night.gd", r"static func (tent)\(", "tekil", "eski çadır (gece ordugâhı)")
    ara("scripts/level/kit.gd", r"static func (prop)\(", "tekil", "CC0 eşya modeli (assets/models/props: %d model)" % len(
        glob.glob(os.path.join(KOK, "assets/models/props/*.gltf"))))
    ara("scripts/level/kit.gd", r"static func (horse)\(", "tekil", "iskeletli at (Farm Animals)")
    ara("scripts/level/kit.gd", r"static func (food)\(", "tekil", "yiyecek modeli")
    ara("scripts/level/kit.gd", r"static func (house)\(", "tekil", "modüler köy evi (Medieval Village MegaKit)")
    ara("scripts/level/items.gd", r"static func (build)\(", "tekil", "çanta eşyası (telefon, bant, kitap...)")
    ara("scripts/level/ladder.gd", r"^(class_name Ladder)", "tekil", "kuşatma merdiveni (dayanır, tırmanılır)")
    ara("scripts/level/siege_tower.gd", r"^(class_name SiegeTower)", "tekil", "kuşatma kulesi")
    ara("scripts/npc/soldier.gd", r"^(class_name Soldier)", "tekil", "Osmanlı askeri / işçi (tam karakter)")
    ara("scripts/npc/person.gd", r"^(class_name Person)", "tekil", "kişi (Bizans askeri, sivil; tam karakter)")
    ara("scripts/npc/crowd.gd", r"static func (place)\(", "serpme", "donmuş asker kalabalığı (MultiMesh)")
    ara("scripts/level/pose_crew.gd", r"^(class_name PoseCrew)", "serpme", "poz değiştiren kalabalık (MultiMesh)")
    ara("scripts/level/scenery.gd", r"static func (scatter)\(", "serpme", "genel MultiMesh serpme")
    ara("scripts/level/zemin.gd", r"static func (ortu_ekle)\(", "serpme", "yer örtüsü (ot, çiçek, taş)")
    ara("scripts/level/dressing.gd", r"^(class_name Dressing)", "serpme", "bölge süsleme (parçaları 24 m'lik ağa birleştirir)")
    ara("scripts/world/ist/surlar.gd", r"^(class_name IstSurlar)", "baglam", "sur kalemi (dilim, kule, hendek; çizgiye bağlı)")
    ara("scripts/world/ist/surlar_kapi.gd", r"^(class_name \w+)", "baglam", "sur kapısı (sur dilimine bağlı)")
    ara("scripts/world/ist/sur_set.gd", r"^(class_name \w+)", "baglam", "yeni sur seti bağdaştırıcısı (bölüm kesiti)")
    ara("scripts/world/ist/sur_oyun.gd", r"^(class_name \w+)", "baglam", "SurOyun: yol, dayama, batarya, gedik, doğma noktası")
    ara("scripts/world/ist/sokak.gd", r"^(class_name \w+)", "baglam", "sokak ağı ve sokağa dizilen evler")
    ara("scripts/world/ist/mahalle_doku.gd", r"^(class_name \w+)", "baglam", "mahalle dokusu (bitki/ayrıntı kitlerini serper)")
    ara("scripts/world/wall_rear.gd", r"^(class_name \w+)", "baglam", "sur ardı şeridi")
    # Bölüme gömülü toplar: ortak kurucu yok
    for p in sorted(glob.glob(os.path.join(KOK, "scripts", "**", "*.gd"), recursive=True)):
        rel = os.path.relpath(p, KOK)
        for i, ln in enumerate(open(p, encoding="utf-8"), 1):
            m = re.match(r"\s*(?:static )?func (_build_gun|_gun)\(", ln)
            if m and "gunner" not in rel:
                out.append({"sinif": "tekil", "kurucu": m.group(1), "yer": "%s:%d" % (rel, i),
                            "aciklama": "top modeli (bölüme gömülü; ortak kurucu yok)"})
    return out


ILK15 = [
    ("çadır (iki tür)", "OrdugahCadir.mesh(kind) — scripts/world/ist/ordugah_cadir.gd", "tekil"),
    ("sıra ev", "IstEvler.build_sira_ev — scripts/world/ist/evler.gd", "tekil"),
    ("dükkânlı ev", "IstEvler.build_dukkanli_ev", "tekil"),
    ("kule ev", "IstEvler.build_kule_ev", "tekil"),
    ("kulübe", "IstEvler.build_kulube", "tekil"),
    ("ağaç (servi, çınar, zeytin...)", "bitki kit kimlikleri (IstSehir.KITS)", "serpme → tekil koyma"),
    ("fıçı", "Kit.prop(\"Barrel\")", "tekil"),
    ("sandık", "Kit.prop(\"Crate_Wooden\")", "tekil"),
    ("tezgâh", "Kit.prop(\"Stall_Empty\")", "tekil"),
    ("el arabası", "Kit.prop(\"Stall_Cart_Empty\")", "tekil"),
    ("sancak", "Kit.prop(\"Banner_1\")", "tekil"),
    ("at", "Kit.horse", "tekil"),
    ("kuşatma merdiveni", "Ladder", "tekil"),
    ("asker (Osmanlı / Bizans)", "Crowd donmuş figür; yakında Soldier / Person", "tekil (birlik katmanına bağlanır)"),
    ("top", "bölümlerden biri çıkarılıp kayda bağlanır (aday: arena.gd) — G-model örneği de top", "tekil (yeni kayıt)"),
]


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    rows = oku(sys.argv[1])
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(KOK, "docs", "_kum", "VARLIK_ENVANTERI.md")
    kay = kaynak_tara()
    say = {}
    for r in rows:
        say[r["sinif"]] = say.get(r["sinif"], 0) + 1
    ksay = {}
    for k in kay:
        ksay[k["sinif"]] = ksay.get(k["sinif"], 0) + 1
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as f:
        f.write("# Varlık envanteri (KUM HAVUZU D0)\n\n")
        f.write("Kaynak: `tests/_kum/varlik_envanter.tscn` (v2 kataloğunun her kaydı düz zeminde tek başına kurulup ölçülür: "
                "kurucunun varsayılanlarıyla, lod 0) + `tools/kum/envanter.py` kaynak taraması. Süreler başsız kapta, tek "
                "çekirdek; üçgenler MultiMesh örnekleri dahil, en ayrıntılı katman.\n\n")
        f.write("## Dört sınıf\n\n| Sınıf | Katalogda | Katalog dışı kurucu | Kum havuzunda |\n|---|---|---|---|\n")
        f.write("| coğrafyaya bağlı anıt | %d | – | Haritada yeri sabit; editörde taşınmaz, yalnız açılır/kapanır ve durumu (hasar, gece) değişir |\n" % say.get("anit", 0))
        f.write("| serpme (fırça) | %d | %d | Fırça aracı: alan boyanır, kit tohumla dağılır |\n" % (say.get("serpme", 0), ksay.get("serpme", 0)))
        f.write("| tekil | %d | %d | Koy, taşı, döndür, sil; tek kök düğüm + kendi çarpışması |\n" % (say.get("tekil", 0), ksay.get("tekil", 0)))
        f.write("| bağlama bağımlı | %d | %d | Hat aracı (sur, yol) ya da bir başka varlığa bağlı (kapı → sur dilimi) |\n\n" % (
            say.get("baglam", 0), ksay.get("baglam", 0)))
        f.write("**Bulgular**\n\n")
        f.write("- v2 kataloğunda hiç tekil varlık yok: 145 kaydın hepsi ya gerçek konumlu anıt ya konumsuz kit. Tekil yapılar "
                "(ev tipleri, çadır, eşya) katalog dışında, kendi kurucularıyla duruyor. D1'in ilk işi bunları kayda bağlamak.\n")
        f.write("- Top modeli bölümlere gömülü (ortak kurucu yok). G-model'in top örneği bunu tek kayda bağlar.\n")
        agir = sorted(rows, key=lambda r: -r["ucgen"])[:5]
        f.write("- En ağır kayıtlar (üçgen): " + ", ".join("%s %.0f bin" % (r["id"], r["ucgen"] / 1000) for r in agir) + ".\n")
        yavas = sorted(rows, key=lambda r: -r["ms"])[:5]
        f.write("- En yavaş kurulanlar: " + ", ".join("%s %.0f ms" % (r["id"], r["ms"]) for r in yavas) + ".\n\n")
        f.write("## D1 için ilk 15 varlık önerisi (düz ova, mini editör)\n\n| # | Varlık | Kurucu | Sınıf |\n|---|---|---|---|\n")
        for i, (ad, kur, sn) in enumerate(ILK15, 1):
            f.write("| %d | %s | %s | %s |\n" % (i, ad, kur, sn))
        f.write("\n## Katalog dışı kurucular (kaynak taraması)\n\n| Sınıf | Kurucu | Yer | Açıklama |\n|---|---|---|---|\n")
        for k in kay:
            f.write("| %s | `%s` | `%s` | %s |\n" % (SINIF_AD[k["sinif"]], k["kurucu"], k["yer"], k["aciklama"]))
        f.write("\n## v2 kataloğu (%d kayıt)\n\n| Kimlik | Modül | Tür | Sınıf | Kurma ms | Üçgen | Düğüm | Kutu (m) | Ad |\n" % len(rows))
        f.write("|---|---|---|---|---|---|---|---|---|\n")
        for r in sorted(rows, key=lambda r: (r["sinif"], r["mod"], r["id"])):
            f.write("| %s | %s | %s | %s | %.1f | %d | %d | %s | %s |\n" % (r["id"], r["mod"], r["tur"], SINIF_AD[r["sinif"]], r["ms"],
                                                                     r["ucgen"], r["dugum"], r["boyut"], r["ad"]))
    print("yazıldı:", out, "katalog", len(rows), "kaynak", len(kay), say, ksay)


if __name__ == "__main__":
    main()
