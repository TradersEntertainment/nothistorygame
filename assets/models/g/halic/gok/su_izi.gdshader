shader_type spatial;
// Gövdenin su çizgisindeki köpük: dibinde ıslak ince hat, ardında uzaklaştıkça sönen dantel. (Dıştaki soluk halkalar kalktı: kopru karesinde gri çember okunuyordu.) Gündüz sahnesi (18B).
// UV.x halka boyunca m, UV.y gövdeden uzaklık m
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec3 renk : source_color = vec3(0.80, 0.86, 0.88);
uniform float yay = 1.0;      // köpüğün genişliği (köprünün yanında döşeme suyun kenarını örter: köpük dışına taşmalı)
uniform float kaldir = 0.0;   // >0: derinlikte bu kadar metre yüksek sayılır (yatık bakışta 12 cm'lik dalga tepesi köpüğü örtüp yakıp söndürüyordu)
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 w;
varying float uz;      // gözden gerçek uzaklık (öne çekilmeden)
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.y); }
float gur(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float u = max(length(v.xyz), 1.0), dik = max(abs(dot(v.xyz / u, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)), 0.05);
	uz = length(v.xyz);
	v.xyz *= 1.0 - min(max(0.40, kaldir / dik), u * 0.2) / u;      // dalga yükselince altında kalmasın
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float t = TIME, d = UV.y / yay, px = max(fwidth(d), 1e-4);
	float a = gur(w.xz * 1.3 + t * 0.10) * 0.6 + gur(w.xz * 3.7 - t * 0.14) * 0.4, b = gur(w.xz * 7.5 + t * 0.2) * 0.6 + gur(w.xz * 17.0 - t * 0.3) * 0.4;
	float e = d - 0.05 * sin(t * 0.9 + w.x * 0.8 + w.z * 0.6);
	float sn = 1.0 - smoothstep(0.55, 0.85, d);
	float hat = (1.0 - smoothstep(0.01 + 0.05 * a, 0.07 + 0.14 * a + px, e)) * smoothstep(0.30, 0.78, a * 0.55 + b * 0.45) * smoothstep(0.30, 0.62, gur(vec2(UV.x * 1.4 + 0.7, t * 0.06)));      // su çizgisi boyunca kopuk: kesintisiz bant dubanın önünde beyaz dikdörtgendi
	float agi = exp(-max(e, 0.0) * 3.4) * smoothstep(0.44, 0.74, b) * smoothstep(0.28, 0.72, a) * sn;
	ALBEDO = renk * (0.88 + 0.12 * b);
	// köpük öne çekiliyor: ardında kaldığı dubanın, fıçının, kalasın üstüne beyaz levha gibi biniyordu. Önünde katı cisim varsa çizilmez.
	vec4 k = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, textureLod(derinlik, SCREEN_UV, 0.0).r) * 2.0 - 1.0, 1.0);
	ALPHA = clamp(max(hat * 0.42, agi * 0.40), 0.0, 1.0) * smoothstep(-0.005, 0.03, length(k.xyz / k.w) - uz);
}
