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
import os, sys
K, H = sys.argv[1], sys.argv[2]
YAMA = [
    ("uniform float son = 1.0;", "uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;"),
    ("vec3 g = LIGHT_COLOR * gm * nlp *", "vec3 lr = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR * (1.0 - 0.65 * dr_l * dr_l), g = lr * gm * nlp *"),
    ("(LIGHT_IS_DIRECTIONAL ? golgeli : lamba_golgeli) > 0.5 ?", "(LIGHT_IS_DIRECTIONAL ? golgeli > 0.5 : SPECULAR_AMOUNT < 0.01) ?"),
]
# Kömür tabanı: isli koyu ahşapta albedo sıfıra iniyor, renk eğrisi de sıfırı laciverte boyuyordu (kamera 6'nın sol altı, sur dibi izi, kapı içi: "siyah kıymık").
# Gerçek kömür ışığın ≈ %4'ünü yansıtır; taban dokunun kendi pürtüğüyle oynar, isin koyuluk sırası bozulmaz.
# (Gözeneğin içi, yakın tane ve oyuk kenarı P1 2901d684'ten beri P1'in kendi gövdesinde; P6'nın eski TABAN 2–4 ve YAKIN ekleri kalktı.)
TABAN = [("a = mix(a, a * (kat > 9.5 && kat < 12.5 ? vec3(0.47, 0.40, 0.31) : vec3(0.36, 0.31, 0.25)), kr);", "a = mix(a, a * (kat > 9.5 && kat < 12.5 ? vec3(0.47, 0.40, 0.31) : vec3(0.36, 0.31, 0.25)), kr); { float kt = 0.150 + 0.060 * clamp(lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05), 0.0, 1.6); a += vec3(1.06, 1.0, 0.92) * kt * clamp(1.0 - dot(a, vec3(0.30, 0.59, 0.11)) / kt, 0.0, 1.0); }")]
# Uzak sade yol (GOZ_ISIK_K5 madde 4): 25 m'den sonra taş yüzü tek doku okur (renk; uzak sayfada + kabartması). Mercek taneciği, üst mipten ton, eğim/pürüz/kuytu sayfası ve
# 16 m'lik makro leke okunmaz: hepsi zaten mip ile ortalamasına iniyor. 19–25 m arasında ortalamaya yumuşak geçer. QO: katmanın ortalama pürüzü ve kuytusu (ist_nrk B, A; ölçüldü).
# hata_ayikla=4: 25 m'den uzak pikseller beyaz (fark ölçümü için).
QO = "0.859,0.986 0.878,0.986 0.898,0.987 0.918,0.985 0.619,0.990 0.876,0.955 0.876,0.955 0.946,0.969 0.799,0.991 0.838,0.990 0.916,0.995 0.918,0.993 0.938,0.987 0.958,0.963 0.817,0.967 0.859,0.953 0.935,0.960 0.837,0.969 0.966,0.974 0.798,0.992 0.946,0.973 0.549,0.976 0.946,0.988 0.939,0.886"
UZAK = [
    ("varying flat vec3 ort_r;", "varying flat vec3 ort_r; varying flat vec2 ort_q;\nconst vec2 QO[24] = vec2[24](" + ", ".join("vec2(%s)" % q.replace(",", ", ") for q in QO.split()) + ");"),
    ("ort_r = ORT[min(int(kat + 0.5), 23)];", "ort_r = ORT[min(int(kat + 0.5), 23)]; ort_q = QO[min(int(kat + 0.5), 23)];"),
    ("float uzk = length(VERTEX);", "float uzk = length(VERTEX), up = smoothstep(19.0, 25.0, uzk); bool ut = uzk > 25.0;"),
    ("vec4 q = uz ? textureGrad(uzak_nrk, uv, u1, u2) : textureGrad(ist_nrk, vec3(uk, kat), u1, u2);",
     "vec4 q = vec4(0.5, 0.5, ort_q); if (uz) q = textureGrad(uzak_nrk, uv, u1, u2); else if (!ut) q = mix(textureGrad(ist_nrk, vec3(uk, kat), u1, u2), q, up);"),
    ("if (lod < 3.0) rt = textureLod(ist_renk,", "if (lod < 3.0 && !ut) rt = textureLod(ist_renk,"),
    ("vec3 mk = textureGrad(ist_makro, (dpv + (nc.rg - 0.5) * 0.12 * min(ig, 1.0)) / 16.0, dFdx(dpv) / 16.0, dFdy(dpv) / 16.0).rgb;",
     "vec2 mkv = dpv / 16.0, mkx = dFdx(mkv), mky = dFdy(mkv); vec3 mk = vec3(0.5); if (!ut) mk = mix(textureGrad(ist_makro, mkv + (nc.rg - 0.5) * 0.0075 * min(ig, 1.0), mkx, mky).rgb, mk, up);"),
    ("hata_ayikla == 3 ? boya : Np * 0.5 + 0.5", "hata_ayikla == 3 ? boya : hata_ayikla == 4 ? vec3(step(25.0, uzk)) : Np * 0.5 + 0.5"),
]
# Çok sekme: gök payı %5–15 olan dar aralıkta (sur dibi, geçit, kapı içi) yalnız ilk sekme sayılıyordu; derz ve kaldırım dibi sıfıra iniyor, renk eğrisi de sıfırı laciverte
# çeviriyordu (kamera 3: "lacivert şerit"). Açık renkli taş yüzler arasında ışık yeniden seker: gök ufku × taş rengi + yer sekmesi, yalnız göğü az gören yüzde; derin çatlakta yarıya iner.
SEKME = [("+ yer_sekme * skm + yangin * 0.55", "+ yer_sekme * skm + %s * (gok_ufuk * vec3(0.60, 0.55, 0.46) + yer_sekme) * (1.0 - smoothstep(0.0, 0.5, COLOR.r * dun_o.x)) * mix(0.5, 1.0, smoothstep(0.0, 0.6, COLOR.r + COLOR.g)) + yangin * 0.55" % (os.environ.get("SEKME", "0.12")))]
# Gölgede kabartı (ara 11 kör turu: "taş düz levha"): ortam ışığı yalnız yukarı-aşağı değişiyordu, dik duvarda yana bakan yontu hiç okunmuyordu. Işık sokakta açık yandan gelir:
# pikselin eğimi o yöne dönükse açılır, ters yandaysa koyulur. Ağın kendi normaline göre fark olduğundan duvarın ortalaması değişmez.
SEKME.append(("\tfloat sulu = yer * smoothstep(0.60", "\tisi *= clamp(1.0 + yon_guc * dot(Np - Ng, vec3(0.64, 0.30, 0.64)), 0.45, 1.65);\n\tfloat sulu = yer * smoothstep(0.60"))
SEKME.append(("uniform float poz = 1.0;", "uniform float yon_guc = 1.9;\nuniform float poz = 1.0;"))
# Yakın işçilik (isci.py, ara 8 kör turu): taşta yontma izi (≤ 8 m), derzde kum-çakıl-tuğla kırığı, sıvada mala-saman-kılcal çatlak; sıvada 25 m'ye dek dünya konumundan okunan
# 4 m'lik orta ölçek: badananın kalktığı yer (altındaki kaba kireç), solma, akıntı, büyük çatlak. Dünya konumlu okumanın eğimi parçanın UV yönüne çevrilir (yu). Gözenek kümesi
# dünya konumuyla seyrekleşir: 2 m'de bir aynı nokta dizisi seçiliyordu. isci_guc = 0 eski hâli verir.
ISCI = [
    ("uniform sampler2D ist_ince :", "uniform sampler2DArray ist_isci : filter_linear_mipmap_anisotropic, repeat_enable;    // P6 isci.py: 0 taş · 1 harç · 2 sıva · 3 sıva orta ölçek; RG eğim ±0,6 · B parlaklık · A pay\nuniform float isci_guc = 1.0; uniform float ince_kis = 0.10;\nuniform sampler2D ist_ince :"),
    ("\tvec3 a = a4.rgb * boya *", """\t// --- yakın işçilik
	vec4 w = vec4(0.5, 0.5, 0.5, 0.0), wo = w; float wg = 0.0, wt = 0.0; vec2 yu = vec2(1.0); vec3 by = boya; bool tsi = kat < 4.5 || (kat > 7.5 && kat < 9.5), hrc = kat > 6.5 && kat < 7.5, svl = kat > 9.5 && kat < 12.5, tpr = kat > 17.5 && kat < 18.5;
	if (!uz && uzk < 8.0 && (tsi || hrc || svl || tpr)) { float ws = hrc ? 4.0 : tpr ? 1.7 : tsi ? 3.4 : 2.0; wg = isci_guc * (1.0 - smoothstep(hrc || tpr ? 2.0 : 3.0, 8.0, uzk)); wt = wg * (kat > 7.5 && kat < 9.5 ? 0.70 : kat > 3.5 && kat < 4.5 ? 0.35 : kat > 2.5 && kat < 3.5 ? 0.70 : 1.0); w = textureGrad(ist_isci, vec3(UV * ws, hrc || tpr ? 1.0 : svl ? 2.0 : 0.0), u1 * ws, u2 * ws); }
	if (tsi || svl) { nc = mix(nc, vec4(0.5, 0.5, 0.5, 1.0), ince_kis * isci_guc); cu *= 1.0 - ince_kis * isci_guc; }    // yakın yüzün yontusunu isci dokusu, pürüzünü P1'in tanesi taşır (ara 12: kısılmış tane taşı kil gibi gösteriyordu)
	if (kat > 9.5 && kat < 11.5 && !ut && dik > 0.5) {
		wo = mix(vec4(0.5, 0.5, 0.5, 0.0), textureGrad(ist_isci, vec3(mkv * 4.0, 3.0), mkx * 4.0, mky * 4.0), isci_guc * (1.0 - up)); yu = vec2(mkx.x * u1.x + mky.x * u2.x < 0.0 ? -1.0 : 1.0, mkx.y * u1.y + mky.y * u2.y < 0.0 ? -1.0 : 1.0);
		by = mix(boya, boya * 0.55 + vec3(0.33, 0.30, 0.25), clamp((wo.b - 0.52) * 3.2, 0.0, 0.42)); by = mix(by, vec3(0.64, 0.565, 0.455), 0.88 * wo.a);    // güneşin soldurduğu yer; badananın altındaki kaba kireç
	}
	vec3 a = a4.rgb * by *"""),
    ("\ta *= 1.0 + 0.07 * kenar;", "\ta *= (1.0 + (w.b - 0.5) * wt * (hrc ? 1.1 : 0.9)) * (1.0 + (wo.b - 0.5) * 1.0); if (hrc) a = mix(a, a * vec3(1.06, 0.74, 0.60), 0.85 * w.a * wg);\n\ta *= 1.0 + 0.07 * kenar;"),
    # sıvada kılcal ağ mürekkep karalaması gibi okunuyordu: çizginin koyusu ve oyuk payı yarıya. İs sıvada akan boya değil, öbek öbek duman lekesi; yatay ahşapta aşağı akan sütun kalkar
    ("float sk = smoothstep(0.61, 0.75,", "float ls = dot(a4.rgb, vec3(0.30, 0.59, 0.11)) / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.02); a4.rgb *= mix(1.0, max(ls, 0.5 * ls + 0.5 * 0.90) / max(ls, 0.05), step(ls, 0.90)); float sk = smoothstep(0.61, 0.75,"),
    ("ak = (kat > 9.5 && kat < 12.5 ? 0.24 : 0.72) * akm *", "ak = (kat > 9.5 && kat < 15.5 ? 0.20 : 0.72) * akm *"),
    ("+ 0.32 * (mz.b - 0.5) + 1.3", "+ (kat > 9.5 && kat < 12.5 ? 1.15 : 0.32) * (mz.b - 0.5) + 1.3"),
    ("+ (nc.rg * 2.0 - 1.0) * 0.88 * ig * pf)", "+ (nc.rg * 2.0 - 1.0) * 0.88 * ig * pf + (w.rg * 2.0 - 1.0) * 1.18 * wt + (wo.rg * 2.0 - 1.0) * 0.60 * yu)"),
]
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
    for a, b in TABAN:
        assert s.count(a) == 1, (ad, a, s.count(a))
        s = s.replace(a, b)
    for a, b in SEKME:
        assert s.count(a) == 1, (ad, a, s.count(a))
        s = s.replace(a, b)
    for a, b in UZAK:
        assert s.count(a) == 1, (ad, a[:60], s.count(a))
        s = s.replace(a, b)
    for a, b in ISCI if ad == "ist3d" else []:
        assert s.count(a) == 1, (ad, a[:60], s.count(a))
        s = s.replace(a, b)
    if ad == "ist3d_kumas":
        assert s.count("g += LIGHT_COLOR * gm * (1.0 - nlp)") == 1
        s = s.replace("g += LIGHT_COLOR * gm * (1.0 - nlp)", "g += lr * gm * (1.0 - nlp)")
    open(f"{H}/{ad}.gdshader", "w").write("// Kaynak: IST3D P1 teslimi + tools/ist3d/golgelendirici.py (elle değiştirilmez)\n" + s)
    print(ad, len(s))
