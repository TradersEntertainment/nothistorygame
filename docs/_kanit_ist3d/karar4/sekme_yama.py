# sekme_yama.py <giris.gdshader> <cikis> : komsu yapinin kapattigi gok ve golgedeki zemin sifir degil, sekme verir (yalniz dolayli isik satiri)
import sys
s = open(sys.argv[1]).read()
E = "	vec3 isi = (mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * Np.y, 0.0, 1.0)) * g + (yer_sekme + yangin) * y) * mix(1.0, q.a, 0.85);"
Y = """	// --- seken ışık: komşu yapının kapattığı gök yönünden o yapının yüzü görünür (güneşli sokakta parlak), gölgedeki zemin de göğü sektirir. Dip kapalı yerde (geçit) söner
	float ack = 0.25 + 0.75 * smoothstep(0.0, 0.45, dun_o.x), skm = (COLOR.r * (1.0 - dun_o.x) * (0.40 + 0.45 * dun_o.y) + COLOR.g * (1.0 - dun_o.y) * 0.35) * ack;
	vec3 isi = (mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * Np.y, 0.0, 1.0)) * g + (yer_sekme + yangin) * y + yer_sekme * skm) * mix(1.0, q.a, 0.85);"""
assert s.count(E) == 1, s.count(E)
open(sys.argv[2], "w").write(s.replace(E, Y))
