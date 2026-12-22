#!/usr/bin/env python3
"""agizR tur 2 TANI: g_deri_yuz.gd _UZAK_KOD'undan ADAY gölgelendirici (oyun kodu değişmez; tani.gd kod=<dosya> ile yalnız
tanı sürecinde yüklenir). r2a: uzak iç (cep + bakana dönük olmayan rulo + arka yüzler) düz tek renk yerine açıklık içindeki
yerine göre: kenarda (dudağın iç yanı) agiz_ic_uzak_kenar, altta dil (agiz_ic_uzak_dil, agiz_dil_ac ile), ortada agiz_ic_renk;
albedo × agiz_ic_uzak_al sahne ışığıyla (normal agiz_ic_uzak_n payıyla kameraya: yüzün önü gibi aydınlanır) + ışıma
× agiz_ic_uzak_isik. Kullanım: python3 -I kod_varyant2.py <çıktı dizini>"""
import os, re, sys

K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
src = open(os.path.join(K, "scripts", "npc", "g_deri_yuz.gd"), encoding="utf-8").read()
kod = re.search(r'const _UZAK_KOD := """(.*?)"""', src, re.S).group(1)

ESKI = """		ALBEDO = mix(ALBEDO, agiz_ic_renk * agiz_ic_uzak_al, g33r_f * g33r_ic);
		EMISSION = mix(EMISSION, agiz_ic_renk * agiz_ic_uzak_isik, g33r_f * g33r_ic);
"""
YENI = """		// agizR tur 2: iç açıklıktaki yerine göre (bakış ışınının ağız düzlemini kestiği nokta, açıklığın alt/üst kenarı
		// agiz_kes): kenarda dudağın iç yanı, altta dil, ortada koyu; albedo sahne ışığıyla (normal kameraya), ışıma tabanı
		vec3 g33r_c = INV_VIEW_MATRIX[3].xyz;
		vec3 g33r_dd = (g33e_p + agiz_m) - g33r_c;
		float g33r_dn = dot(g33r_dd, agiz_n);
		vec2 g33r_e = g33e_uv;
		if (g33r_dn < -1e-6) {
			vec3 g33r_q = g33r_c + g33r_dd * (dot(agiz_m - g33r_c, agiz_n) / g33r_dn) - agiz_m;
			g33r_e = vec2(dot(g33r_q, agiz_x) / g33e_xx, dot(g33r_q, agiz_y) / g33e_yy);
		}
		float g33r_u = clamp(g33r_e.x / 0.87, -1.0, 1.0);
		float g33r_w = max(1.0 - g33r_u * g33r_u, 0.05);
		float g33r_vv = clamp((g33r_e.y - agiz_kes.y * g33r_w) / max((agiz_kes.x - agiz_kes.y) * g33r_w, 1e-3), 0.0, 1.0);
		float g33r_kn = max(1.0 - smoothstep(0.0, agiz_ic_uzak_kb, min(g33r_vv, 1.0 - g33r_vv)), smoothstep(0.55, 0.9, abs(g33r_u)));
		float g33r_dl = (1.0 - smoothstep(agiz_ic_uzak_dy.x, agiz_ic_uzak_dy.y, g33r_vv)) * agiz_dil_ac;
		vec3 g33r_r = mix(mix(agiz_ic_renk, agiz_ic_uzak_dil, g33r_dl), agiz_ic_uzak_kenar, g33r_kn);
		float g33r_m = g33r_f * g33r_ic;
		ALBEDO = mix(ALBEDO, g33r_r * agiz_ic_uzak_al, g33r_m);
		EMISSION = mix(EMISSION, g33r_r * agiz_ic_uzak_isik, g33r_m);
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 0.0, 1.0), g33r_m * agiz_ic_uzak_n));
"""
UNI_ESKI = "uniform float agiz_ic_uzak_son = 3.2;\n"
UNI = UNI_ESKI + """uniform vec3 agiz_ic_uzak_dil = vec3(0.16, 0.06, 0.055);
uniform vec3 agiz_ic_uzak_kenar = vec3(0.20, 0.09, 0.075);
uniform float agiz_ic_uzak_kb = 0.3;
uniform vec2 agiz_ic_uzak_dy = vec2(0.25, 0.45);
uniform float agiz_ic_uzak_n = 1.0;
"""
for a in (ESKI, UNI_ESKI):
    assert kod.count(a) == 1, a
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
var = {"taban": kod, "r2a": kod.replace(ESKI, YENI).replace(UNI_ESKI, UNI)}
# r2b: r2a + uzakta dudak rulosunun ÖN yüzü (sınıf boyaması r2/tani/hik2 s1: açıklığın çevresindeki koyu halka bu yüzler;
# yakın yolda bakana yan dönük olanı × agiz_rulo_k ve normali aşağı-ileri: oyun kamerasında koyu kontur) koyulaştırılmaz,
# normali kameraya: yüzün önü gibi aydınlanır; dudak tonu (agizR r1 UZAK_DUDAK_*) aynen
RK = "			ALBEDO *= mix(1.0, agiz_rulo_k, (1.0 - smoothstep(0.15, 0.65, NORMAL.z)) * g33h_rulo);\n"
assert kod.count(RK) == 1
RK2 = """			float g33r_fr = smoothstep(agiz_uzak_bas, agiz_ic_uzak_son, length(VERTEX));
			ALBEDO *= mix(1.0, agiz_rulo_k, (1.0 - smoothstep(0.15, 0.65, NORMAL.z)) * g33h_rulo * (1.0 - g33r_fr));
"""
NY = "		NORMAL = normalize(mix(NORMAL, vec3(0.0, 0.0, 1.0), g33r_m * agiz_ic_uzak_n));\n"
SON0 = "		ALBEDO = mix(ALBEDO, mix(g33r_da, ALBEDO, agiz_dudak_uzak_doyum), g33r_dw);\n"
NY2 = SON0 + """		// rulonun ön yüzü ve iç uzakta kameraya bakan normalle (sahne ışığını yüzün önü gibi alır)
		float g33r_rn = (FRONT_FACING ? 1.0 : 0.0) * (g33e_ic - g33g_cep);
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 0.0, 1.0), g33r_f * clamp(g33r_ic + g33r_rn, 0.0, 1.0) * agiz_ic_uzak_n));
"""
var["r2b"] = var["r2a"].replace(RK, RK2).replace(NY, "").replace(SON0, NY2)
assert var["r2b"].count("g33r_rn") == 2
# r2c: r2b + uzakta dudak rulosunun ön yüzünün albedosu köşe rengi (COLOR: rulonun koyu dudak33g rengi) OLMADAN doku
# rengi (agiz_dudak_uzak_tex payı): r2/tani/hik3 c4'te r2b'nin normal/rulo_k düzeltmesi koyu halkayı açmadı
TONO = "		float g33r_on = (FRONT_FACING ? 1.0 : 0.0) * (g33e_ic - g33g_cep) * smoothstep(0.3, 0.7, NORMAL.z);\n"
assert var["r2b"].count(TONO) == 1
TEX = """		float g33r_rt = (FRONT_FACING ? 1.0 : 0.0) * (g33e_ic - g33g_cep) * (1.0 - g33r_ic) * g33r_f * agiz_dudak_uzak_tex;
		ALBEDO = mix(ALBEDO, albedo.rgb * texture(texture_albedo, UV).rgb, g33r_rt);
""" + TONO
var["r2c"] = var["r2b"].replace(TONO, TEX).replace(UNI, UNI + "uniform float agiz_dudak_uzak_tex = 1.0;\n")
# r2s (yalnız tanı): sınıf boyaması — cep yeşil, rulo arka yüz mavi, rulo ön yüz yana (n.z < 0,3) camgöbeği, rulo ön yüz
# bakana (n.z ≥ 0,3) sarı, ağızdan görünen arka yüz (g33r_arka) eflatun, diş beyaz; ötekiler (deri) olduğu gibi
SON = "		ALBEDO = mix(ALBEDO, mix(g33r_da, ALBEDO, agiz_dudak_uzak_doyum), g33r_dw);\n"
assert kod.count(SON) == 1
SINIF = SON + """		{
			float sr = smoothstep(253.6, 253.9, g33e_a) * (1.0 - smoothstep(254.6, 254.9, g33e_a)) * g33h_et;
			vec3 sc = vec3(-1.0);
			if (g33e_dis > 0.5) sc = vec3(1.0);
			else if (g33g_cep > 0.5) sc = vec3(0.0, 1.0, 0.0);
			else if (sr > 0.5 && !FRONT_FACING) sc = vec3(0.0, 0.0, 1.0);
			else if (sr > 0.5 && NORMAL.z < 0.3) sc = vec3(0.0, 1.0, 1.0);
			else if (sr > 0.5) sc = vec3(1.0, 1.0, 0.0);
			else if (g33r_arka > 0.5) sc = vec3(1.0, 0.0, 1.0);
			if (sc.x >= 0.0) { ALBEDO = vec3(0.0); EMISSION = sc * 0.6; }
		}
"""
var["r2s"] = var["r2a"].replace(SON, SINIF)
for k, v in var.items():
    open(os.path.join(out, k + ".gdshader"), "w").write(v)
    print("KOD", k, len(v))
