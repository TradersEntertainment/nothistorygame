shader_type spatial;
// G31c GDERİ KONTURU (scripts/npc/g_deri.gd _malzeme): eski StandardMaterial konturuyla aynı (ışıksız, ön yüz ayıklanır,
// normal boyunca büyür, derinlik yazmaz) + köşe başına genişlik maskesi (tools/yuz/yuz.py kontur_maske):
// COLOR_0 alfası 0–200 = genişlik oranı (alfa/200), 250–254 = yüz eki sınıf etiketi (ağız içi, diş, kapak, kirpik: 0),
// 255 = tam. Köşe rengi olmayan ağda COLOR = (1,1,1,1) → tam (gövde/silüet konturu aynı).
// Neden: oyunun dış konturu yüzün iç girintilerinde (burun kanadı, bıyık altı, ağız cebi) ön yüze siyah çizgi olarak taşıyordu.
render_mode unshaded, cull_front, depth_draw_never;

uniform vec4 renk : source_color = vec4(0.0784, 0.0941, 0.1294, 1.0);
uniform float buyume = 0.012;
varying float maske;

void vertex() {
	float a = COLOR.a * 255.0;
	float m = a > 254.5 ? 1.0 : (a > 249.5 ? 0.0 : clamp(a / 200.0, 0.0, 1.0));
	maske = m;
	VERTEX += NORMAL * buyume * m;
}

void fragment() {
	// maske ≈ 0: kontur hiç çizilmez (büyümesiz arka yüz yüzeyle aynı derinlikte kalıp z-çekişmesiyle koyu benek yapardı)
	if (maske < 0.03) {
		discard;
	}
	ALBEDO = renk.rgb;
}
