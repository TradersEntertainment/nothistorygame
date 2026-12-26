shader_type spatial;
// Çadır bezine içeriden vuran ışık ve üç kişinin gölgesi (Bölüm 25, otağın arkası). Bez ışık geçirmediği için ışık
// lekesi bezin hemen dışındaki eğri şeride toplanarak çizilir; gölge, ışığın eklenmediği yerdir. UV metre cinsinden:
// x sağa (bakanın sağı), y yukarı (0: zemin).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float isik = 1.0;
uniform vec3 renk : source_color = vec3(1.0, 0.52, 0.20);
uniform vec3 konus = vec3(0.0);      // Halil (solda), Sultan (ortada), Zağanos (sağda): sözü söyleyen 1
uniform vec3 orada = vec3(1.0);      // çadırdan çıkan 0
uniform float ayakta = 0.0;          // Sultan kararını ayağa kalkarak söyler

float kapsul(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}

float kat(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float yumurta(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	return (length(q) - 1.0) * min(r.x, r.y);
}

// yon: yüzünün döndüğü yan (+1 sağ, -1 sol) · tur: 0 Halil (dik kavuk), 1 Sultan (iri sarık, sorguç), 2 Zağanos (yayvan sarık)
float kisi(vec2 p, float yon, float s, int tur, float t) {
	p.x *= yon;
	float sal = sin(t * 0.9 + float(tur) * 2.1) * 0.012 + s * sin(t * 2.3) * 0.022;
	p.x -= sal * clamp(p.y, 0.0, 2.0);
	float d = kapsul(p, vec2(0.0, 0.10), vec2(0.0, 1.22), 0.40, 0.25);
	d = kat(d, kapsul(p, vec2(-0.16, 1.32), vec2(0.13, 1.32), 0.12, 0.12), 0.16);
	vec2 bas = vec2(0.04 + s * 0.02 * sin(t * 3.1), 1.64 + s * 0.012 * sin(t * 4.3));
	d = kat(d, kapsul(p, vec2(0.0, 1.40), bas, 0.10, 0.09), 0.08);
	d = kat(d, yumurta(p, bas, vec2(0.145, 0.185)), 0.03);
	d = min(d, kapsul(p, bas + vec2(0.09, -0.005), bas + vec2(0.165, -0.035), 0.055, 0.026));     // burun
	d = kat(d, kapsul(p, bas + vec2(0.07, -0.12), bas + vec2(0.15, -0.28), 0.075, 0.025), 0.04);   // sakal
	if (tur == 1) {
		d = kat(d, yumurta(p, bas + vec2(-0.03, 0.17), vec2(0.30, 0.20)), 0.03);
		d = min(d, kapsul(p, bas + vec2(0.10, 0.30), bas + vec2(0.05, 0.58), 0.022, 0.045));
	} else if (tur == 0) {
		d = kat(d, kapsul(p, bas + vec2(-0.02, 0.10), bas + vec2(-0.05, 0.38), 0.170, 0.135), 0.03);
	} else {
		d = kat(d, yumurta(p, bas + vec2(-0.02, 0.14), vec2(0.255, 0.15)), 0.03);
	}
	// Öndeki kol: susarken kuşağın üstünde, konuşurken açılıp iner kalkar
	vec2 omuz = vec2(0.17, 1.34);
	vec2 el0 = vec2(0.30, 1.00);
	vec2 el1 = vec2(0.74 + 0.05 * sin(t * 1.7), 1.42 + 0.16 * sin(t * 2.6) + 0.05 * sin(t * 5.1));
	vec2 el = mix(el0, el1, s);
	vec2 dir = mix(vec2(0.42, 1.06), vec2(0.46, 1.10 + 0.05 * sin(t * 2.6)), s);
	d = kat(d, kapsul(p, omuz, dir, 0.095, 0.085), 0.05);
	d = kat(d, kapsul(p, dir, el, 0.080, 0.048), 0.03);
	d = min(d, kapsul(p, el, el + vec2(0.09, 0.03) * mix(0.4, 1.0, s), 0.045, 0.028));
	return d;
}

float golge(float d) {
	return 1.0 - smoothstep(-0.035, 0.075, d);
}

void fragment() {
	vec2 p = UV;
	float t = TIME;
	// Kandil titreşimi: gölgeler hafif büyür küçülür
	float tit = 0.5 + 0.5 * sin(t * 7.3 + sin(t * 3.1) * 2.0);
	vec2 q = p;
	q.y = (q.y - 0.12) / (1.24 + 0.012 * tit);
	q.x /= 1.24 + 0.012 * tit;
	float g = golge(kisi(q - vec2(-1.62, 0.0), 1.0, konus.x, 0, t)) * orada.x;
	g = max(g, golge(kisi(q - vec2(1.62, 0.0), -1.0, konus.z, 2, t + 1.7)) * orada.z);
	// Sultan alçak tahtta oturur; karar anında kalkar
	vec2 s = q - vec2(0.0, mix(-0.42, 0.02, ayakta));
	vec2 tk = abs(q - vec2(0.0, 0.50)) - vec2(0.50, 0.48);
	float taht = length(max(tk, 0.0)) + min(max(tk.x, tk.y), 0.0) - 0.05;
	taht = min(taht, length(vec2(abs(q.x) - 0.52, q.y - 1.10)) - 0.075);
	g = max(g, golge(taht) * 0.55);
	g = max(g, golge(kisi(s, 1.0, konus.y, 1, t + 0.6)) * orada.y);
	// Işık lekesi: ortası parlak, kenara doğru söner; bezin katlarında ince koyuluk
	float leke = exp(-pow(abs(p.x) / 3.3, 2.6)) * exp(-pow(abs(p.y - 1.55) / 1.75, 4.0));
	float kenar = smoothstep(0.0, 0.35, UV2.x) * smoothstep(0.16, 0.42, p.y) * (1.0 - smoothstep(2.66, 3.08, p.y));
	float katlar = 0.86 + 0.14 * sin(p.x * 5.2 + 0.7 * sin(p.x * 1.9));
	ALBEDO = renk * leke * kenar * katlar * (0.90 + 0.10 * tit) * mix(1.0, 0.05, g) * isik;
}
