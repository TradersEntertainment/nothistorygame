#!/usr/bin/env python3
"""agizR tur 3 TANI: g_deri_yuz.gd _UZAK_KOD'undan tanı gölgelendiricileri (oyun kodu değişmez; tani.gd kod=<dosya> ile yalnız
tanı sürecinde yüklenir). s3: sınıf boyaması (r2s ile aynı renkler) — cep yeşil, rulo arka yüz mavi, rulo ön yüz yana
(n.z < 0,3) camgöbeği, rulo ön yüz bakana (n.z ≥ 0,3) sarı, ağızdan görünen arka yüz eflatun, diş beyaz; deri olduğu gibi.
Kullanım: python3 -I kod_varyant3.py <çıktı dizini>"""
import os, re, sys

K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
src = open(os.path.join(K, "scripts", "npc", "g_deri_yuz.gd"), encoding="utf-8").read()
kod = re.search(r'const _UZAK_KOD := """(.*?)"""', src, re.S).group(1)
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
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
var = {"taban": kod, "s3": kod.replace(SON, SINIF)}
for k, v in var.items():
    open(os.path.join(out, k + ".gdshader"), "w").write(v)
    print("KOD", k, len(v))
