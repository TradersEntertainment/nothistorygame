#!/usr/bin/env python3
"""su.gdshader'a 18B'nin iki eki (topla.py'den SONRA, bir kez): python3 su_yama.py [oyun kökü]
1) duvar_kir: surun yansıması düz ve açık renk bir örtüydü ("çamur"). Su taştan koyu ve soğuk döner; göğe bakan dalga
   yüzleri yansımayı yatay kısa çizgilerle böler, duvardan uzaklaştıkça çoğalır: mavi suya geçiş kesik bir sınır olmaz.
2) sur_ayak: köpük surun düzlemine göreydi, taş topuk 0,4–3,7 m önde olduğu için taşın altında kalıyordu. Topuğun, kulelerin
   ve iskelenin çevresine uzaklık alanıyla dantel köpük ve geri çekilen ikinci çizgi.
3) orta_dalga: surun üstünden (5–20 m) bakınca yüzey tek renkti: dalganın göğe dönük yüzü açılır, öne dönük yüzü koyulur,
   esintinin değdiği öbeklerde kısa ince köpük."""
import sys
K = (sys.argv[1] if len(sys.argv) > 1 else ".") + "/assets/models/g/halic/gok/su.gdshader"
s = open(K, encoding="utf-8").read()
if "duvar_kir" in s: sys.exit("yama zaten var")
def koy(a, b, once=False):
    global s
    assert s.count(a) == 1, (s.count(a), a[:70])
    s = s.replace(a, b + a if once else a + b)
koy("uniform float dalgacik = 1.0;", """uniform float duvar_kir = 0.0;         // sur yansımasını gören dalga yüzleri göğün parıltısıyla bölünür (0: düz ayna)
uniform float orta_dalga = 0.0;        // 5–20 m yüksekten bakışta dalga yüzlerinin açık-koyu karşıtlığı
uniform vec4 sur_ayak = vec4(0.0);     // surun suya giren topuğu: x bir kulenin ekseni, y kule aralığı, z kulenin topuklu yarı eni, w perde topuğunun z'si (0: yok)
uniform vec4 sur_iskele = vec4(0.0);   // kapının iskelesi: x orta, y yarı en, z ön kenarın z'si (y 0: yok)
""", True)
koy("// Surun yansıması: düz duvarın ayna görüntüsü", """// Surun topuğuna yatay uzaklık (m); kulelerin ekseni perde topuğunun 0,4 m gerisinde
float topuk_uz(vec2 p) {
	float kx = abs(mod(p.x - sur_ayak.x + 0.5 * sur_ayak.y, sur_ayak.y) - 0.5 * sur_ayak.y); vec2 k = vec2(kx, abs(p.y - sur_ayak.w - 0.4)) - sur_ayak.z;
	float d = min(sur_ayak.w - p.y, length(max(k, 0.0)) + min(max(k.x, k.y), 0.0));
	if (sur_iskele.y > 0.0) { vec2 i = vec2(abs(p.x - sur_iskele.x) - sur_iskele.y, sur_iskele.z - p.y); d = min(d, length(max(i, 0.0)) + min(max(i.x, i.y), 0.0)); }
	return d;
}

""", True)
koy("""			duvar = y4.a; y4.a = 0.0;
			if (yakin_su""", """			if (duvar_kir > 0.0 && dv_i > 0.0) {
				vec2 sn_ = normalize(kiyi_duvar.zw - kiyi_duvar.xy); vec2 pv = vec2(dot(yer.xz, sn_), dv_ay); float sn = smoothstep(0.05, 0.60, ayak);      // desenin ekseni surunki: bakışla dönmez
				pv += vec2(1.0 * (w2.b - 0.5), 0.62 * (w1.b - 0.5) + 0.22 * (w2.b - 0.5) + 0.12 * tepe2 + 0.05 * tepe1);
				float yz = vnoise(vec2(pv.x * 0.22 + t * 0.05, pv.y * 0.95 - t * 0.22)) * 0.36 + vnoise(vec2(pv.x * 0.55 + 9.0, pv.y * 2.6 + t * 0.40)) * 0.34 * (1.0 - 0.6 * sn) + vnoise(vec2(pv.x * 1.5 + 4.0, pv.y * 7.5 - t * 0.7)) * 0.30 * (1.0 - sn) + 0.25 * sn;
				float py = mix(0.10, 0.58, smoothstep(1.5, 24.0, dv_ay)), gs = mix(0.13, 0.24, sn), ac = smoothstep(0.80 - 0.50 * py - gs, 0.80 - 0.50 * py + gs, yz + 0.07 * kir_a);
				vec3 ko = y4.rgb * vec3(0.52, 0.60, 0.62);
				y4.rgb = mix(y4.rgb, mix(ko, yan, ac * 0.80), duvar_kir * dv_i * clamp(y4.a, 0.0, 1.0));
			}
""", True)
koy("		if (dv_ay < 6.0) {      // sur dibi", """		if (sur_ayak.w > 0.0) {      // topuğa çarpan suyun danteli: eni değişir, arkasında geri çekilen ince ikinci çizgi
			float tu = topuk_uz(world_pos.xz);
			if (tu < 3.0) {
				float al = vnoise(world_pos.xz * 0.75 + t * 0.06) * 0.6 + vnoise(world_pos.xz * 2.6 - t * 0.08) * 0.4, ge = max(tu - 0.10 * tepe2, 0.0), en_ = mix(0.12, 0.95, smoothstep(0.32, 0.70, al));
				float da = smoothstep(0.28, 0.62, dn * 0.6 + vnoise(world_pos.xz * 5.5 + t * 0.2) * 0.4), on_ = 1.0 - smoothstep(en_ * 0.35, en_ + 0.6 * ayak, ge);
				float ik_ = exp(-kare((ge - 1.05 - 0.75 * al) / max(0.07, 0.8 * ayak))) * 0.42 * smoothstep(0.42, 0.66, vnoise(world_pos.xz * 0.6 + 9.0)) * min(0.12 / max(ayak, 0.01), 1.0);
				kopuk = max(kopuk, max(on_ * mix(0.40, 1.0, da) * 0.82, ik_ * da) * kiyi_kopuk);
			}
		}
""", True)
koy("		kopuk = max(kopuk, akinti);\n", """		if (orta_dalga > 0.0 && firtina < 1.0) {
			float od_ = orta_dalga * smoothstep(0.12, 0.34, V.y) * (1.0 - yuk) * (1.0 - firtina) * smoothstep(5.0, 14.0, uzak) * (1.0 - y4.a);
			vec2 yo_ = normalize(Vh * 0.55 + vec2(0.423, 0.906) * 0.85); float ns = inversesqrt(0.5 * (A1 * A1 + A2 * A2 + A3 * A3));
			vec2 rk = cevir(q, vec2(0.423, 0.906)); rk += vec2(0.55 * (w1.b - 0.5), 0.9 * (w2.b - 0.5));      // rüzgâra dik uzanan kısa sırtlar
			float si = vnoise(vec2(rk.x / 1.25 - t * 0.55, rk.y / 3.6)) * 0.6 + vnoise(vec2(rk.x / 0.52 - t * 0.8, rk.y / 1.5 + 7.0)) * 0.4;
			float sg = dot(e1 * A1 + e2 * A2 + e3 * A3 * 0.8, yo_) * ns * 0.75 + (si - 0.5) * 3.4;
			float es = smoothstep(0.30, 0.68, vnoise(q / 13.0 + vec2(t * 0.02, 5.0)) * 0.62 + vnoise(q / 5.5 + 11.0) * 0.38);      // esinti öbeği
			govde *= 1.0 + od_ * (0.30 * clamp(sg, -1.4, 1.8) + 0.24 * (es - 0.5)) * (0.55 + 0.75 * es);
			F += od_ * (0.050 * smoothstep(0.35, 2.0, sg) * (0.45 + 0.9 * es) + 0.012 * es);
			kopuk = max(kopuk, od_ * 0.42 * smoothstep(1.85, 2.5, sg + 0.9 * (es - 0.6)) * smoothstep(0.52, 0.74, dn) * smoothstep(0.55, 0.85, es));
		}
""", True)
open(K, "w", encoding="utf-8").write(s); print("tamam")
