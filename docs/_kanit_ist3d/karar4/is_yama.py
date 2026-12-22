# is_yama.py <giris> <cikis> : kir/is gecisinin kenarini dokuyla kirar (kose verisi duz gecis verir → puskurtme gorunusu)
import sys
s = open(sys.argv[1]).read()
i = s.index("	float cukur = 1.0 - q.a, kb = COLOR.b, kr = clamp("); j = s.index("\n", i); eski = s[i:j]; print(eski[:260])
yeni = """	float cukur = 1.0 - q.a, kb = COLOR.b;
	// geçişin ORTASI dokuyla yırtılır (0 ve 1 yerinde kalır): dik yüzde yukarı yalayan dil + sıvanın kendi pürtüğü. Köşeden köşeye düz geçiş püskürtme boya gibi okunuyordu
	vec2 dpv = vec2(dp.x + dp.z, mix(dp.x - dp.z, dp.y, step(0.5, dik))); vec3 mz = texture(ist_makro, dpv * vec2(0.42, 0.19)).rgb;
	float syv = kat > 9.5 && kat < 12.5 ? 1.0 : 0.18; float yrt = (1.00 * (mz.g - 0.5) + 0.45 * (mk.g - 0.5)) * dik + 0.32 * (mz.b - 0.5) + 1.3 * (lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05) - 1.0) * float(!uz) + 0.7 * (cukur - 0.12) + 0.5 * (nc.b - 0.5) * (1.0 - smoothstep(3.0, 9.0, uzk));
	float kr = clamp(kb * (1.0 + 0.9 * cukur) + 4.0 * kb * (1.0 - kb) * clamp(yrt, -0.50, 0.42) * syv - 0.14 * kenar * kb, 0.0, 1.0); kr = mix(kr, smoothstep(0.08, 0.92, kr), 0.45 * syv);"""
s = s[:i] + yeni + s[j:]
open(sys.argv[2], "w").write(s)
