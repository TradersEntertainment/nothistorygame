#!/usr/bin/env python3
"""agizR TANI: g_deri_yuz.gd _UZAK_KOD'undan ADAY gölgelendirici kodları üretir (oyun kodu değişmez; tani.gd kod=<dosya>
ile yalnız tanı sürecinde yüklenir). Kullanım: python3 -I kod_varyant.py <çıktı dizini>"""
import os, re, sys

K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
src = open(os.path.join(K, "scripts", "npc", "g_deri_yuz.gd"), encoding="utf-8").read()
kod = re.search(r'const _UZAK_KOD := """(.*?)"""', src, re.S).group(1)

ESKI = """		ALBEDO = mix(ALBEDO, agiz_ic_renk, g33e_f * g33g_ic);
		EMISSION += agiz_ic_renk * (agiz_ic_uzak_isik * g33e_f * g33g_ic);
"""
assert kod.count(ESKI) == 1
YERINE = """		// ADAY vA: iç renk ve ışıma uzaklıkla YERİNE geçer (yakın yolun ışıması üstüne eklenmez; sahne ışığı payı korunur)
		ALBEDO = mix(ALBEDO, agiz_ic_renk * agiz_ic_uzak_al, g33e_f * g33g_ic);
		EMISSION = mix(EMISSION, agiz_ic_renk * agiz_ic_uzak_isik, g33e_f * g33g_ic);
"""
DUDAK = """		// ADAY vB: rulonun öne bakan (dudak) yüzü uzaklıkla daha az doygun
		float g33r_on = (FRONT_FACING ? 1.0 : 0.0) * (g33e_ic - g33g_cep) * smoothstep(0.3, 0.7, NORMAL.z);
		vec3 g33r_lm = vec3(dot(ALBEDO, vec3(0.30, 0.59, 0.11)));
		ALBEDO = mix(ALBEDO, mix(g33r_lm, ALBEDO, agiz_dudak_uzak_doyum), g33e_f * g33r_on);
		EMISSION = mix(EMISSION, mix(vec3(dot(EMISSION, vec3(0.30, 0.59, 0.11))), EMISSION, agiz_dudak_uzak_doyum), g33e_f * g33r_on);
"""
UNI_ESKI = "uniform float agiz_ic_uzak_isik = 0.6;\n"
assert kod.count(UNI_ESKI) == 1
UNI = UNI_ESKI + "uniform float agiz_ic_uzak_al = 0.14;\nuniform float agiz_dudak_uzak_doyum = 1.0;\n"

# ADAY vC: vA + uzak iç maskesi BÜTÜN iç: cep, rulonun bakana dönük olmayan ön yüzleri, rulonun ARKA yüzleri (dudak içi,
# dil) ve ağız düzleminin içinden/önünden görünen baş iç yüzleri (g33h_arka: gırtlak karası, g33h_k2 bandı)
A1 = "	bool g33h_var = dot(agiz_n, agiz_n) > 0.5 && dot(agiz_x, agiz_x) > 1e-12;\n"
A2 = "						ALBEDO = mix(ALBEDO, g33h_ir * agiz_ic_dil_k, g33h_k);\n"
A3 = "			ALBEDO = mix(ALBEDO, agiz_ic_yakin * 0.5, g33h_k2);\n"
for x in (A1, A2, A3):
    assert kod.count(x) == 1, x
YERINE_C = """		// ADAY vC: bütün iç (arka yüzler dahil) uzaklıkla tek renge YERİNE geçer
		float g33r_ic = clamp(g33g_cep + (g33e_ic - g33g_cep) * (FRONT_FACING ? (1.0 - smoothstep(0.3, 0.7, NORMAL.z)) : 1.0) + g33r_arka, 0.0, 1.0);
		ALBEDO = mix(ALBEDO, agiz_ic_renk * agiz_ic_uzak_al, g33e_f * g33r_ic);
		EMISSION = mix(EMISSION, agiz_ic_renk * agiz_ic_uzak_isik, g33e_f * g33r_ic);
		RIM *= 1.0 - g33e_f * g33r_ic;
		SPECULAR *= 1.0 - g33e_f * g33r_ic;
"""
kodC = (kod.replace(A1, "	float g33r_arka = 0.0;\n" + A1)
        .replace(A2, A2 + "						g33r_arka = g33h_k;\n")
        .replace(A3, A3 + "			g33r_arka = max(g33r_arka, g33h_k2);\n")
        .replace(UNI_ESKI, UNI).replace(ESKI, YERINE_C))

# ADAY vE / vF: vC / vD, iç değişimi AYRI uzaklık rampasıyla (agiz_uzak_bas … agiz_ic_uzak_son; oyun kamerası 2,4 m'de
# g33e_f ≈ 0,5: yakın yolun parlak iç ışımasının yarısı kalıyordu). Yakın (≤ agiz_uzak_bas) yine 0.
RAMPA = "		float g33r_f = smoothstep(agiz_uzak_bas, agiz_ic_uzak_son, length(VERTEX));\n"
UNI_E = "uniform float agiz_ic_uzak_son = 3.2;\n"
def rampali(k):
    k2 = k.replace(YERINE_C, RAMPA + YERINE_C.replace("g33e_f * g33r_ic", "g33r_f * g33r_ic"))
    k2 = k2.replace(DUDAK, DUDAK.replace("g33e_f * g33r_on", "g33r_f * g33r_on"))
    return k2.replace(UNI, UNI + UNI_E)

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
var = {
    "taban": kod,
    "vA": kod.replace(UNI_ESKI, UNI).replace(ESKI, YERINE),
    "vB": kod.replace(UNI_ESKI, UNI).replace(ESKI, YERINE + DUDAK),
    "vC": kodC,
    "vD": kodC.replace(YERINE_C, YERINE_C + DUDAK),
}
var["vE"] = rampali(var["vC"])
var["vF"] = rampali(var["vD"])
# ADAY vG: vE + dudak ön yüzü uzaklıkla TEN TONUNA (agiz_dudak_uzak_ton: doğrusal, düşük doygun ten rengi yönü) parlaklığı
# × agiz_dudak_uzak_parlak; agiz_dudak_uzak_doyum: dokudaki rengin kalan payı (kör inceleme: "ruj")
DUDAK_G = """		// ADAY vG: rulonun öne bakan (dudak) yüzü uzaklıkla ten tonunda, düşük doygun
		float g33r_on = (FRONT_FACING ? 1.0 : 0.0) * (g33e_ic - g33g_cep) * smoothstep(0.3, 0.7, NORMAL.z);
		vec3 g33r_ton = agiz_dudak_uzak_ton / max(dot(agiz_dudak_uzak_ton, vec3(0.30, 0.59, 0.11)), 1e-4);
		vec3 g33r_da = g33r_ton * (dot(ALBEDO, vec3(0.30, 0.59, 0.11)) * agiz_dudak_uzak_parlak);
		vec3 g33r_de = g33r_ton * (dot(EMISSION, vec3(0.30, 0.59, 0.11)) * agiz_dudak_uzak_parlak);
		ALBEDO = mix(ALBEDO, mix(g33r_da, ALBEDO, agiz_dudak_uzak_doyum), g33r_f * g33r_on);
		EMISSION = mix(EMISSION, mix(g33r_de, EMISSION, agiz_dudak_uzak_doyum), g33r_f * g33r_on);
"""
UNI_G = "uniform vec3 agiz_dudak_uzak_ton = vec3(1.0, 0.66, 0.52);\nuniform float agiz_dudak_uzak_parlak = 1.0;\n"
var["vG"] = var["vE"].replace(UNI + UNI_E, UNI + UNI_E + UNI_G)
_y = RAMPA + YERINE_C.replace("g33e_f * g33r_ic", "g33r_f * g33r_ic")
assert var["vG"].count(_y) == 1
var["vG"] = var["vG"].replace(_y, _y + DUDAK_G)
# ADAY vH: vE + uzak blokta EN SONDA dudak (ağız elipsindeki deri — dokuya boyalı dudak — ve rulonun öne bakan yüzü):
# yalnız tenden KIZIL pikseller (doğrusal (R−G)/R, agiz_dudak_uzak_kz aralığında 0→1; ten ≈ 0,4, boyalı dudak ≈ 0,9)
# parlaklığı × agiz_dudak_uzak_parlak, tonu agiz_dudak_uzak_ton (düşük doygun ten yönü), dokudaki rengin payı doyum
SON = "		ALBEDO *= mix(vec3(1.0), agiz_dudak_k, g33e_f * clamp(g33e_d, 0.0, 1.0));\n"
DUDAK_H = """		// ADAY vH: dudak uzaklıkla ten türevi tonda (yalnız tenden kızıl pikseller)
		float g33r_on = (FRONT_FACING ? 1.0 : 0.0) * (g33e_ic - g33g_cep) * smoothstep(0.3, 0.7, NORMAL.z);
		float g33r_kz = (ALBEDO.r - ALBEDO.g) / max(ALBEDO.r, 1e-4);
		float g33r_dw = g33r_f * max(clamp(g33e_d, 0.0, 1.0), g33r_on) * smoothstep(agiz_dudak_uzak_kz.x, agiz_dudak_uzak_kz.y, g33r_kz);
		vec3 g33r_ton = agiz_dudak_uzak_ton / max(dot(agiz_dudak_uzak_ton, vec3(0.30, 0.59, 0.11)), 1e-4);
		vec3 g33r_da = g33r_ton * (dot(ALBEDO, vec3(0.30, 0.59, 0.11)) * agiz_dudak_uzak_parlak);
		ALBEDO = mix(ALBEDO, mix(g33r_da, ALBEDO, agiz_dudak_uzak_doyum), g33r_dw);
"""
UNI_H = UNI_G + "uniform vec2 agiz_dudak_uzak_kz = vec2(0.5, 0.75);\n"
var["vH"] = var["vE"].replace(UNI + UNI_E, UNI + UNI_E + UNI_H)
assert var["vH"].count(SON) == 1
var["vH"] = var["vH"].replace(SON, SON + DUDAK_H)
for ad, k in var.items():
    open(os.path.join(out, ad + ".gdshader"), "w", encoding="utf-8").write(k)
    print("KODVARYANT", ad, len(k))
