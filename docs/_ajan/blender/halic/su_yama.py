#!/usr/bin/env python3
"""su.gdshader'a 18B'nin ekleri (topla.py'den SONRA, bir kez): python3 su_yama.py [oyun kökü]
Taban P8'in 30. turu (ayna yansıması, yeni köpük).
1) ayna_ekran: P8'in ayna hesabı duvarın NERESİNE bakıldığını doğru buluyor, ama yüzünü formülle çiziyor (düz taş sırası).
   Burada o nokta ekrana geri izdüşürülüp gerçek karenin rengi okunur: kemer, kapı, kule, diş ve üstündeki gök suya olduğu gibi
   döner. Yansıyan ışın bakışla aynı düşey düzlemdedir, bu yüzden nokta hep ekranın aynı sütunundadır; ekranın üstüne taşan
   örnekte P8'in formülü kalır. Kuleler duvardan 3,1 m önde ayrı kutu olarak kesilir.
2) sur_ayak: köpük surun düzlemine göreydi, taş topuk 0,4–3,7 m önde olduğu için taşın altında kalıyordu. Topuğun, kulelerin
   ve iskelenin çevresine uzaklık alanıyla dantel köpük ve geri çekilen ikinci çizgi.
3) orta_dalga: surun üstünden (5–20 m) bakınca dalganın göğe dönük yüzü açılır, öne dönük yüzü koyulur."""
import sys
K = (sys.argv[1] if len(sys.argv) > 1 else ".") + "/assets/models/g/halic/gok/su.gdshader"
s = open(K, encoding="utf-8").read()
if "ayna_ekran" in s: sys.exit("yama zaten var")


def koy(a, b, once=False, yerine=False):
    global s
    assert s.count(a) == 1, (s.count(a), a[:70])
    s = s.replace(a, b if yerine else (b + a if once else a + b))


koy("uniform float dalgacik = 1.0;", """uniform float ayna_ekran = 0.0;        // surun yansıması: 1 karenin kendisinden okunur, 0 P8'in formülü
uniform sampler2D ekran_doku : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 ayna_ton = vec3(1.36, 1.21, 0.98);      // yansıyan taşın sıcaklığı: suyun mavisiyle karışınca mora dönüyordu
uniform float kat = 4.0;               // glow açıkken motor kareyi ¼ parlaklıkta saklar
uniform float orta_dalga = 0.0;        // 5–20 m yüksekten bakışta dalga yüzlerinin açık-koyu karşıtlığı
uniform vec4 sur_ayak = vec4(0.0);     // surun suya giren topuğu: x bir kulenin ekseni, y kule aralığı, z kulenin topuklu yarı eni, w perde topuğunun z'si (0: yok)
uniform vec3 sur_kule = vec3(3.1, 3.1, 16.2);   // kulenin yarı eni, duvardan çıkıntısı, dişleriyle boyu (m)
uniform vec4 sur_iskele = vec4(0.0);   // kapının iskelesi: x orta, y yarı en, z ön kenarın z'si (y 0: yok)
""", True)

# ---- 1) ayna
koy("// Surun yansıması: düz duvarın ayna görüntüsü", """// Surun topuğuna yatay uzaklık (m); kulelerin ekseni perde topuğunun 0,4 m gerisinde
float topuk_uz(vec2 p) {
	float kx = abs(mod(p.x - sur_ayak.x + 0.5 * sur_ayak.y, sur_ayak.y) - 0.5 * sur_ayak.y); vec2 k = vec2(kx, abs(p.y - sur_ayak.w - 0.4)) - sur_ayak.z;
	float d = min(sur_ayak.w - p.y, length(max(k, 0.0)) + min(max(k.x, k.y), 0.0));
	if (sur_iskele.y > 0.0) { vec2 i = vec2(abs(p.x - sur_iskele.x) - sur_iskele.y, sur_iskele.z - p.y); d = min(d, length(max(i, 0.0)) + min(max(i.x, i.y), 0.0)); }
	return d;
}

// Noktanın ekrandaki yeri (xy) ve ekranda olup olmadığı (z). Ekran dokusu yalnız fragment()'ta okunabilir: örnekler dizide taşınır
vec3 ekran_yeri(vec3 h, mat4 gorus, mat4 izd) {
	vec4 c = izd * (gorus * vec4(h, 1.0)); vec2 u = c.xy / max(c.w, 1e-3) * 0.5 + 0.5;
	float ic = step(1e-3, c.w) * smoothstep(0.0, 0.03, 1.0 - u.y) * smoothstep(-0.002, 0.002, u.x) * smoothstep(-0.002, 0.002, 1.0 - u.x) * step(0.0, u.y);
	return vec3(clamp(u, vec2(0.001), vec2(0.999)), ic);
}

""", True)
koy("vec4 duvar_yansi(vec3 yan, vec2 p, vec2 dy, float mu, float eg, float yana, float s, out float ay, out float ic) {",
    "vec4 duvar_yansi(vec3 yan, vec2 p, vec2 dy, float mu, float eg, float yana, float s, float yz, mat4 gorus, mat4 izd, inout vec3 au[9], inout vec2 aw[9], out float ay, out float ic) {", yerine=True)
koy("""	float gun_alan = smoothstep(-0.35, 0.65, -dot(dy, gunes_yon)), h0 = u * max(mu + 2.0 * eg, 0.0);
	vec3 c0 = dog(kiyi_yansima.rgb) * vec3(0.90, 0.78, 0.56) * (0.75 + 1.15 * gun_alan), tp = vec3(0.0);""", """	if (ayna_ekran > 0.0) {      // kule kutusu: önce ön yüz, sonra bakana dönük yan yüz, yoksa perde
		vec2 yd = normalize(dy + vec2(-dy.y, dy.x) * yana); float dn_ = abs(yd.x * n.y - yd.y * n.x), ds_ = dot(yd, n), s0 = dot(p - kiyi_duvar.xy, n), ek = sur_ayak.x - dot(kiyi_duvar.xy, n);
		float up = ay / max(dn_, 1e-3), uo = (ay - sur_kule.y) / max(dn_, 1e-3), so = s0 + ds_ * uo - ek, kk = so - sur_ayak.y * floor(so / sur_ayak.y + 0.5), sy = ds_ < 0.0 ? -1.0 : 1.0; bool kl = false;
		if (uo > 0.0) {
			if (abs(kk) < sur_kule.x) { up = uo; kl = true; }
			else { float ys = mod(-sy * kk - sur_kule.x, sur_ayak.y), us = uo + ys / max(abs(ds_), 1e-4); if (us < up) { up = us; kl = true; } }
		}
		ust = kl ? sur_kule.z : kiyi_boy + 0.7;
		float yh = 0.35 + 0.02 * up * s; vec2 yn2 = vec2(-yd.y, yd.x);
		for (int i = 0; i < 9; i++) {
			float g = (float(i) - 4.0) * 0.50, sl = eg + s * g, mi = abs(mu + 2.0 * sl), h = up * mi;
			aw[i] = vec2(exp(-0.5 * g * g) * max(mu + sl, 0.12 * mu), 1.0 - smoothstep(ust - yh, ust + yh + 8.0, h));      // duvarın hemen üstündeki gökte de gövde yeşili sızmaz
			au[i] = ekran_yeri(vec3(p.x, yz, p.y) + vec3(yd.x, mi, yd.y) * (h < sur_kule.z + 0.5 ? up : 400.0) + vec3(yn2.x, 0.0, yn2.y) * ((fract(float(i) * 0.618 + 0.2) - 0.5) * min(up * s * 1.15, 2.4) + yana * min(up * 0.55, 5.0)), gorus, izd);
		}
		return vec4(0.0);
	}
""", True)
koy("y4 = mix(y4, duvar_yansi(yan, yer.xz, -Vh, mu, ", "vec3 au_[9]; vec2 aw_[9]; vec4 dy4 = duvar_yansi(yan, yer.xz, -Vh, mu, ", yerine=True)
koy("0.002 + mix(0.021, 0.040, min(streaks, 1.0)) * S, dv_ay, dv_i), dv_i);", """0.002 + mix(0.021, 0.040, min(streaks, 1.0)) * S, yer.y, VIEW_MATRIX, PROJECTION_MATRIX, au_, aw_, dv_ay, dv_i);
				if (ayna_ekran > 0.0 && dv_i > 0.0) {
					vec4 to_ = vec4(0.0); float tw_ = 0.0;
					for (int i = 0; i < 9; i++) {
						vec3 e_ = dog(min(textureLod(ekran_doku, au_[i].xy, 0.0).rgb * kat, vec3(1.0))) / poz * ayna_ton;
						to_ += vec4(mix(yan, e_, au_[i].z), aw_[i].y * au_[i].z) * aw_[i].x; tw_ += aw_[i].x;
					}
					dy4 = to_ / max(tw_, 1e-5) * vec4(1.0, 1.0, 1.0, dv_i);
				}
				y4 = mix(y4, dy4, dv_i);""", yerine=True)

# ---- 2) topuk köpüğü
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

# ---- 3) orta yükseklikten dalga yüzü
koy("		kopuk = max(kopuk, akinti);\n", """		if (orta_dalga > 0.0 && firtina < 1.0) {
			float od_ = orta_dalga * smoothstep(0.12, 0.34, V.y) * (1.0 - yuk) * (1.0 - firtina) * smoothstep(5.0, 14.0, uzak) * (1.0 - y4.a);
			vec2 yo_ = normalize(Vh * 0.55 + vec2(0.423, 0.906) * 0.85); float ns = inversesqrt(0.5 * (A1 * A1 + A2 * A2 + A3 * A3));
			vec2 rk = cevir(q, vec2(0.423, 0.906)); rk += vec2(0.55 * (w1.b - 0.5), 0.9 * (w2.b - 0.5));      // rüzgâra dik uzanan kısa sırtlar
			float si = vnoise(vec2(rk.x / 1.25 - t * 0.55, rk.y / 3.6)) * 0.6 + vnoise(vec2(rk.x / 0.52 - t * 0.8, rk.y / 1.5 + 7.0)) * 0.4;
			float sg = dot(e1 * A1 + e2 * A2 + e3 * A3 * 0.8, yo_) * ns * 0.75 + (si - 0.5) * 3.4;
			float es = smoothstep(0.30, 0.68, vnoise(q / 13.0 + vec2(t * 0.02, 5.0)) * 0.62 + vnoise(q / 5.5 + 11.0) * 0.38);      // esinti öbeği
			govde *= 1.0 + od_ * (0.30 * clamp(sg, -1.4, 1.8) + 0.24 * (es - 0.5)) * (0.55 + 0.75 * es);
			F += od_ * (0.050 * smoothstep(0.35, 2.0, sg) * (0.45 + 0.9 * es) + 0.012 * es);
		}
""", True)
# ---- 4) sur dibinde açık seçik, bize doğru dalga dalga kopan yansıma; koyu yeri mavi değil (kapının yansıması mavi delik okunuyordu)
koy("				vec3 au_[9]; vec2 aw_[9];", """				vec2 nd_ = normalize(kiyi_duvar.zw - kiyi_duvar.xy); float kd2 = ayna_ekran * smoothstep(3.0, 21.0, abs((kiyi_duvar.x - yer.x) * nd_.y - (kiyi_duvar.y - yer.z) * nd_.x));      // sur dibinde açık seçik, bize doğru dalga dalga kopuk
				if (kd2 > 0.0) { vec2 qk = q + eb * 1.6; eg *= 1.0 + 0.9 * kd2; eg += kd2 * (0.050 * kirisik(qk + vec2(t * 0.24, -t * 0.16), Vh, 0.95, 3.4) + 0.030 * kirisik(qk - vec2(t * 0.18, t * 0.30), Vh, 0.40, 1.5) * (1.0 - smoothstep(0.10, 0.30, ayak))); }
""", True)
koy("(streaks, 1.0)), 0.002 + mix(0.021, 0.040, min(streaks, 1.0)) * S, ", "(streaks, 1.0)), (0.002 + mix(0.021, 0.040, min(streaks, 1.0)) * S) * (1.0 + 0.8 * kd2), ", yerine=True)
koy("govde *= 1.0 - 0.55 * smoothstep(0.30, 1.0, duvar);", "govde *= mix(vec3(1.0), ayna_ekran > 0.0 ? vec3(0.34, 0.27, 0.17) : vec3(0.45), smoothstep(0.30, 1.0, duvar));", yerine=True)
koy("float dg = yansima_guc * (1.0 - 0.94 * firtina);", "float dg = mix(yansima_guc, 1.0, 0.45 * ayna_ekran) * (1.0 - 0.94 * firtina);", yerine=True)
koy("mix(y4.rgb, yan * vec3(0.34, 0.70, 0.84), 0.08)", "mix(y4.rgb, yan * vec3(0.34, 0.70, 0.84), 0.08 * (1.0 - ayna_ekran))", yerine=True)
# ---- 5) yansıma basamaksız ve suyun yeşiline çalan (5. tur: kahverengi, kare kare kütle okunuyordu). Kare süzülmüş kademesinden okunur
koy("uniform sampler2D ekran_doku : hint_screen_texture, filter_linear, repeat_disable;", "uniform sampler2D ekran_doku : hint_screen_texture, filter_linear_mipmap, repeat_disable;", yerine=True)
koy("vec3 e_ = dog(min(textureLod(ekran_doku, au_[i].xy, 0.0).rgb * kat, vec3(1.0))) / poz * ayna_ton;",
    "vec3 e_ = dog(min(textureLod(ekran_doku, au_[i].xy, mix(0.4, 2.6, kd2)).rgb * kat, vec3(1.0))) / poz * mix(ayna_ton, ayna_ton * vec3(0.56, 0.84, 0.94), kd2);      // bize yaklaştıkça bulanık ve suyun yeşiline çalar", yerine=True)
koy("ayna_ekran > 0.0 ? vec3(0.34, 0.27, 0.17) : vec3(0.45)", "ayna_ekran > 0.0 ? mix(vec3(0.34, 0.27, 0.17), vec3(0.62, 0.74, 0.66), ayn_u) : vec3(0.45)", yerine=True)
koy("dv_ay = 1e3,", "dv_ay = 1e3, ayn_u = 0.0,", yerine=True)
koy("abs((kiyi_duvar.x - yer.x) * nd_.y - (kiyi_duvar.y - yer.z) * nd_.x));", "abs((kiyi_duvar.x - yer.x) * nd_.y - (kiyi_duvar.y - yer.z) * nd_.x)); ayn_u = kd2;", yerine=True)
# ---- 6) 6. tur: yansıma yana kırılır ve dik bakışta söner, topuk köpüğü seyrek, enkazın üstünde köpük yok
koy('kirisik(qk - vec2(t * 0.18, t * 0.30), Vh, 0.40, 1.5) * (1.0 - smoothstep(0.10, 0.30, ayak))); }',
    'kirisik(qk - vec2(t * 0.18, t * 0.30), Vh, 0.40, 1.5) * (1.0 - smoothstep(0.10, 0.30, ayak))); yn_ += kd2 * (0.34 * kirisik(qk + 23.0 + vec2(t * 0.20, t * 0.12), Vh, 0.62, 4.2) + 0.22 * kirisik(qk + 41.0 - vec2(t * 0.26, t * 0.15), Vh, 0.26, 2.0) * (1.0 - smoothstep(0.08, 0.24, ayak))); }      // kulenin dik kenarı cetvelle çekilmiş levha gibi inmez: yatay dalga dilimleri onu yana kırar', yerine=True)
koy('+ yana * min(up * 0.55, 5.0))',
    '+ yana * min(up * 0.80, 10.0))', yerine=True)
koy('float dg = mix(yansima_guc, 1.0, 0.45 * ayna_ekran) * (1.0 - 0.94 * firtina);',
    'float dg = mix(yansima_guc, 1.0, 0.45 * ayna_ekran) * (1.0 - 0.94 * firtina) * (1.0 - 0.52 * ayna_ekran * smoothstep(0.13, 0.46, V.y));      // dik bakışta su aynadan çok kendi rengini gösterir\n\t\t\t', yerine=True)
koy('kopuk = max(kopuk, max(on_ * mix(0.40, 1.0, da) * 0.82, ik_ * da) * kiyi_kopuk);',
    'float kr_ = smoothstep(0.34, 0.66, vnoise(world_pos.xz * vec2(9.0, 13.0) + t * 0.3) * 0.55 + vnoise(world_pos.xz * 3.7 - t * 0.12) * 0.45);\n\t\t\t\tkopuk = max(kopuk, max(on_ * mix(0.08, 1.0, da) * mix(0.25, 1.0, kr_) * 0.58, ik_ * da) * kiyi_kopuk);', yerine=True)
koy('* 0.92 * min(0.35 / ge_ + 0.45, 1.0) * kiyi_kopuk);',
    '* 0.50 * min(0.35 / ge_ + 0.45, 1.0) * kiyi_kopuk);', yerine=True)
koy('\t\t// kıyı çizgisi (shore_z / foam_width)\n',
    '\t\tfor (int i = 0; i < 4; i++) { if (enkaz[i].z > 0.0) { float eu_ = 1.0 - smoothstep(enkaz[i].z * 0.75, enkaz[i].z, length(world_pos.xz - enkaz[i].xy)); kopuk *= 1.0 - eu_; T *= mix(1.0, exp(-od * 3.2), eu_); } }      // yüzen tahtanın üstündeki bir parmak suda köpük danteli olmaz; batık ucu suyun rengine gömülür\n\t\t// kıyı çizgisi (shore_z / foam_width)\n', yerine=True)
koy('uniform float orta_dalga = 0.0;',
    'uniform vec4 enkaz[4];                 // yüzen fıçı ve kalaslar: xy yer (x, z), z yarıçap (m; 0: yok)\nuniform float orta_dalga = 0.0;', yerine=True)
open(K, "w", encoding="utf-8").write(s); print("tamam")
