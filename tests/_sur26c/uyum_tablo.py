#!/usr/bin/env python3
"""G26c Faz 0: kule modeli ↔ oyun yuvası uyum tablosu (DÜZELTME 2/4/9). Kullanım: python3 -I tests/_sur26c/uyum_tablo.py

Model gövde ölçüleri glb_olc.py çıktısından (katalog ölçeğinde, gövde kesiti; tepe konsolu/dendan taşması hariç) ve teras
kotu (dikey ışın). Oyun yuvaları kurucuların k=1 ölçüleri (surlar.gd dims, plan_ic/plan_dis, marmara_sur.gd dims, …).
Uyum: eksen başına gereken çarpan r = oyun / model; tekdüze ölçek u = √(min r · max r) seçilince en büyük sapma
√(max/min) − 1 (eksen başına host ölçeği bunu karşılar). Sınır ±%10 (DÜZELTME 2). Döndürme (90°) de denenir.
Geçit/kapı şartı ayrı sütun: oyun yolu kulenin içinden ya da terasından geçiyorsa modelde aynı yerde açıklık olmalı."""
import math

# ad: (en x, derinlik z, teras y, açıklık notu)
MODEL = {
    "sur_ic_kule_sekiz4": (10.00, 9.93, 16.99, "açıklık yok (yan kapı yok)"),
    "sur_ic_kule_alti4": (11.90, 11.90, 15.29, "11–13,5 m'de dört yüzde girinti; içinden geçen yok"),
    "sur_ic_kule_kare3": (6.90, 9.20, 17.21, "ön/arka 8,5–12,5 m girinti; yan yüzde 9,5–10,5 m pencere"),
    "sur_kapi_kulesi4": (10.00, 11.90, 19.50, "zeminde x boyunca 0,25–7,75 m geçit (kapı kemeri)"),
    "sur_dis_kule_yarim4": (6.46, 7.35, 10.61, "x boyunca 4,75–8,0 m geçit"),
    "sur_dis_kule3": (5.11, 3.23, 11.78, "z boyunca 6,5–9,0 m geçit"),
    "deniz_kule_kare": (7.18, 7.20, 14.12, "açıklık yok; teras korkuluğu dört yanda kapalı"),
    "deniz_kule_yuvarlak": (9.55, 10.24, 14.07, "açıklık yok"),
    "blakherna_kule": (10.70, 10.85, 19.20, "açıklık yok"),
    "galata_kule": (4.90, 5.05, 12.06, "açıklık yok"),
}

# yuva: (en x, derinlik z, teras y, yol şartı, aday modeller)
YUVA = {
    "kara iç kule tur 0 kare (surlar.gd _inner_tower)": (9.0, 11.15, 19.0, "sur yolu x yüzlerinden 12,03 m'de kapıyla geçer (z −1,1…1,1; 3 m)", ["sur_ic_kule_kare3", "sur_ic_kule_sekiz4", "sur_ic_kule_alti4"]),
    "kara iç kule tur 1 sekizgen": (9.0, 11.15, 19.0, "aynı", ["sur_ic_kule_sekiz4"]),
    "kara iç kule tur 2 altıgen": (9.0, 11.15, 19.0, "aynı", ["sur_ic_kule_alti4"]),
    "kara büyük kapı kulesi (bigw 1,3 / bigp 1,2)": (11.7, 12.35, 19.0, "aynı; kapı yolu kuleler ARASINDA (kule içinden değil)", ["sur_kapi_kulesi4"]),
    "kara dış kule tur 0 kare (_outer_tower)": (4.5, 6.6, 13.0, "sur yolundan (8,5) iki yandan basamakla terasa (13); teras korkuluğunda x yanlarında 1,8 m ağız", ["sur_dis_kule3", "sur_dis_kule_yarim4"]),
    "kara dış kule tur 1 U": (4.5, 6.6, 13.0, "aynı", ["sur_dis_kule_yarim4", "sur_dis_kule3"]),
    "Marmara kulesi (marmara_sur.gd, v2 K_SUR=1)": (8.0, 7.6, 14.5, "teras yürünmez yol değil: üç yanda 1,6 m, şehir yanında 1,0 m korkuluk (kapalı)", ["deniz_kule_kare", "deniz_kule_yuvarlak"]),
    "Haliç kulesi (halic_sur.gd)": (7.0, 7.0, 14.0, "sur yolu 9 m'de kuleden geçit (z −0,9…0,9; 2,4 m) + teras kapısı", ["deniz_kule_kare", "deniz_kule_yuvarlak"]),
    "deniz seti kulesi (sea_walls.gd)": (6.0, 6.5, None, "bölüme göre", ["deniz_kule_kare"]),
    "Blakherna seti kulesi (blak_set.gd)": (8.0, 8.0, 17.0, "sur yolu 12,03 m'de yan kapılarla geçer", ["blakherna_kule"]),
    "Blakherna bölüm kulesi (blachernae.gd, horn_world.gd)": (9.0, 9.0, None, "aynı", ["blakherna_kule"]),
    "Galata burcu (galata_sur.gd)": (7.0, 8.6, 10.0, "teras sur yolu düzeyinde", ["galata_kule"]),
}


def uyum(W, D, T, w, d, t):
    r = [W / w, D / d] + ([T / t] if T else [])
    lo, hi = min(r), max(r)
    u = math.sqrt(lo * hi)
    return [x / u for x in r], math.sqrt(hi / lo) - 1.0, u


print("| yuva | oyun en×derin×teras | model | model gövde | döndür | eksen çarpanları (x, z, y) | en büyük sapma | ±%10 | yol şartı / modelde açıklık |")
print("|---|---|---|---|---|---|---|---|---|")
for yn, (W, D, T, sart, adaylar) in YUVA.items():
    for m in adaylar:
        w, d, t, acik = MODEL[m]
        best = None
        for rot in (False, True):
            ww, dd = (d, w) if rot else (w, d)
            f, sap, u = uyum(W, D, T, ww, dd, t)
            if best is None or sap < best[1]:
                best = (f, sap, u, rot)
        f, sap, u, rot = best
        ok = "UYAR" if sap <= 0.10 else "UYMAZ"
        fs = ", ".join("%.3f" % x for x in f)
        print(f"| {yn} | {W}×{D}×{T if T else '—'} | `{m}` | {w}×{d}×{t} | {'90°' if rot else '—'} | {fs} (u={u:.3f}) | {sap*100:.1f} % | {ok} | {sart} / {acik} |")
