#!/usr/bin/env python3
"""HIZ 44: profil.py çıktılarını parçalara toplar (işlevin kendi süresi, ms/kare → kişi başı µs). Kullanım: tablo.py KISI ad=dosya ..."""
import re, sys
PARCA = [
    ("ayak kilidi / yere basma (g_ayak, _ayak34*)", r"npc/g_ayak|_ayak34|_durus|_diz|_klip_t|_son_ayak|ayak_taban|_yon_gor|_sal_il|_hiz34|_egil_b|_bb|_hip_pay|_zemin_tut|_bacak_anim|_kok|_eylem|_kyuru|_yolda"),
    ("sarkık kol (_kol_sark3, _sark_*, _bilek, _goz)", r"_sark|_bilek|_goz_|_dur_|_duz_|_fxa_|_fxd_onde"),
    ("kol salınımı, göğüs (_kol_salla, _gogus)", r"_kol_salla|_gogus|_gd_dondur|_kol_konum|_uzanma"),
    ("kavrama, eşya, parmak", r"kavrama|_kavra|_tutus|_dinlen|_goster|_okun|_oku|_yaprak|_yassi|_esya|_kalkan|_omuz_kalas|_hamle|_halat|_tufek|_kucak|_kuc|_parmak|_rahat|_cimdik|_og_|_alet|_kart|_iki_el|_koltuk|_dizgin|_tepsi|_el_|_bk_|_kol_anlik|_devir|_jw|_jest_sapma|_tutuyor|items|esya"),
    ("aktarım, IK, burulma (_son_ic, _ik)", r"g_deri\.gd.*::(_son|_son_ic|_ik|_burulma|_onkol|_tw_|_gk_|_tum|_guncelle|_dirsek|_baldir|_onculuk|_canli|_bas_ekle|_otur|_donus|_don_|_etek|_dis_yazar|_kaydet|_aynasiz|_ciz)"),
    ("animasyon okuma ve seçimi (_isle, _animasyon)", r"_isle|_animasyon|_k1_mi|_suz|_karisim|_kosu|_cikis|klip_duzelt|_govde|_hip_sab|_la_|_kol_dinlende|_seyrek|_cati|_bacak_kuyruk|_tepki"),
    ("yüz (g_deri_yuz*, lip_sync)", r"yuz|lip_sync"),
    ("yen ve kumaş", r"_yen|kumas"),
    ("rig.gd (bebek pozu, jest)", r"npc/rig"),
    ("ayak.gd (bebek ayağı)", r"npc/ayak"),
    ("person.gd (karar, yol verme)", r"npc/person"),
    ("öbür g_deri", r"npc/g_deri"),
    ("öbür (unclip, stage, ...)", r"."),
]
n = float(sys.argv[1]); kol = []; tab = {p: [] for p, _ in PARCA}
for a in sys.argv[2:]:
    ad, yol = a.split("=", 1); kol.append(ad); t = {p: 0.0 for p, _ in PARCA}
    for l in open(yol, encoding="utf8"):
        m = re.match(r"\s*([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+(\S.*)$", l)
        if not m or "_hiz44" in l: continue
        for p, r in PARCA:
            if re.search(r, m.group(5)): t[p] += float(m.group(1)); break
    for p in t: tab[p].append(t[p] * 1000.0 / n)
print("| parça (kendi süresi, µs/kişi/kare) | " + " | ".join(kol) + " |"); print("|---|" + "---:|" * len(kol))
for p, _ in PARCA: print("| %s | %s |" % (p, " | ".join("%.0f" % x for x in tab[p])))
print("| **toplam** | " + " | ".join("**%.0f**" % sum(tab[p][i] for p in tab) for i in range(len(kol))) + " |")
