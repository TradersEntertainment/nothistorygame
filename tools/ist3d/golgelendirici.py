#!/usr/bin/env python3
# golgelendirici.py — P1'in üç gölgelendiricisini oyuna alır ve P6'nın iki ekini işler:
#   python3 tools/ist3d/golgelendirici.py <p1/cikti> <hedef klasör (scripts/world/ist)>
# KARAR 2'nin ışık toplamı (is_l, T, Ti, poz, son) P1'in kendi gövdesindedir. P6'nın ekleri:
#   · gunes_carpan: motorun güneşi kişilerin (StandardMaterial, sRGB'de düzeltmesiz toplam) bugünkü değerinde kalır; kitin güneşi bunun
#     katıdır (GUN tablosu / motor, kanal kanal doğrusal).
#   · lamba ayrımı lamba başına: gölgesiz lamba ana geçişin içindedir, doğrusal toplanır; gölgeli lamba AYRI geçiştedir ve düzeltme ister.
#     Gölgeli lambanın light_specular'ı 0 verilir, gölgelendirici onu SPECULAR_AMOUNT'tan tanır (P1'de sahne başına tek `lamba_golgeli` vardı).
#   · ateş lambası gölgesizdir (maliyet) ve duvarın içinden odaya geçer: kapalı yerde (dr_l) payı kısılır.
# Beklenen satırlardan biri P1'de değişmişse araç DURUR (sessizce yanlış yama yok).
import sys
K, H = sys.argv[1], sys.argv[2]
YAMA = [
    ("uniform float son = 1.0;", "uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;"),
    ("vec3 g = LIGHT_COLOR * gm * nlp *", "vec3 lr = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR * (1.0 - 0.65 * dr_l * dr_l), g = lr * gm * nlp *"),
    ("(LIGHT_IS_DIRECTIONAL ? golgeli : lamba_golgeli) > 0.5 ?", "(LIGHT_IS_DIRECTIONAL ? golgeli > 0.5 : SPECULAR_AMOUNT < 0.01) ?"),
]
# Kirin geniş lekesi yarıya (docs/_kanit_ist3d/BULUT_KOK.md): gölgede 4–40 cm'lik "solucan" lekeyi bu iki pay büyütüyordu. P1 kendi dosyasına alınca bu adım kendiliğinden boşa düşer.
# Kömür tabanı: isli koyu ahşapta albedo sıfıra iniyor, renk eğrisi de sıfırı laciverte boyuyordu (kamera 6'nın sol altı, sur dibi izi, kapı içi: "siyah kıymık").
# Gerçek kömür ışığın ≈ %4'ünü yansıtır; taban dokunun kendi pürtüğüyle oynar, isin koyuluk sırası bozulmaz.
# Gözenek: deliğin içi doku rengi × 0,50 ile zifiri nokta ("karabiber") oluyordu; taşın koyu tonunda kalır.
TABAN = [("a = mix(a, a * vec3(0.36, 0.31, 0.25), kr);", "a = mix(a, a * vec3(0.36, 0.31, 0.25), kr); { float kt = 0.150 + 0.060 * clamp(lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05), 0.0, 1.6); a += vec3(1.06, 1.0, 0.92) * kt * clamp(1.0 - dot(a, vec3(0.30, 0.59, 0.11)) / kt, 0.0, 1.0); }"),
         ("(kat > 9.5 && kat < 12.5 ? 0.25 : 0.50) * gz", "(kat > 9.5 && kat < 12.5 ? 0.18 : 0.24) * gz")]
KIR = [("0.55 * (mk.b - 0.5)", "0.28 * (mk.b - 0.5)"), ("0.9 * (mk.g - 0.5)", "0.45 * (mk.g - 0.5)")]
for ad in ("ist3d", "ist3d_kumas", "ist3d_temas"):
    s = open(f"{K}/{ad}.gdshader").read()
    if "düşer is_l = al" in s:                                                      # P1 ffbd2148: ortam ışığının ataması satır içi yorumun arkasında kalmıştı, gölge simsiyahtı
        s = s.replace("düşer is_l = al", "düşer\n\tis_l = al")
        print(ad, "P1 KUSURU: is_l yorumun içindeydi, alt satıra alındı")
    kod = "\n".join(l.split("//")[0] for l in s.split("\n"))
    for k in ("is_l = al", "al_l = al", "ao_l = ", "ALBEDO = a", "EMISSION = cik(is_l)"):      # yorumsuz metinde durmalı
        assert k in kod, (ad, k, "çalışan kodda yok")
    for a, b in YAMA:
        assert s.count(a) == 1, (ad, a, s.count(a))
        s = s.replace(a, b)
    for a, b in KIR if "//IS{" not in s else []:                                    # KARAR 4: P1 kir geçişini `IS` bloğunda baştan yazdı, bu iki pay orada yok
        assert s.count(a) + s.count(b) == 1, (ad, a)
        s = s.replace(a, b)
    for a, b in TABAN:
        assert s.count(a) == 1, (ad, a, s.count(a))
        s = s.replace(a, b)
    if ad == "ist3d_kumas":
        assert s.count("g += LIGHT_COLOR * gm * (1.0 - nlp)") == 1
        s = s.replace("g += LIGHT_COLOR * gm * (1.0 - nlp)", "g += lr * gm * (1.0 - nlp)")
    open(f"{H}/{ad}.gdshader", "w").write("// Kaynak: IST3D P1 teslimi + tools/ist3d/golgelendirici.py (elle değiştirilmez)\n" + s)
    print(ad, len(s))
