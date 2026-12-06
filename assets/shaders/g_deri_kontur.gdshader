shader_type spatial;
// G31c GDERİ KONTURU (scripts/npc/g_deri.gd _malzeme): eski StandardMaterial konturuyla aynı (ışıksız, ön yüz ayıklanır,
// normal boyunca büyür, derinlik yazmaz) + köşe başına genişlik maskesi (tools/yuz/yuz.py kontur_maske):
// COLOR_0 alfası 0–200 = genişlik oranı (alfa/200), 250–254 = yüz eki sınıf etiketi (ağız içi, diş, kapak, kirpik: 0),
// 255 = tam. Köşe rengi olmayan ağda COLOR = (1,1,1,1) → tam (gövde/silüet konturu aynı).
// Neden: oyunun dış konturu yüzün iç girintilerinde (burun kanadı, bıyık altı, ağız cebi) ön yüze siyah çizgi olarak taşıyordu.
render_mode unshaded, cull_front, depth_draw_never;

uniform vec4 renk : source_color = vec4(0.0784, 0.0941, 0.1294, 1.0);
uniform float buyume = 0.012;
// 0.99.138 (Fable: Fatih'in sarığında ortadan alına inen kara "çatlak"): kontur kameradan bakış ışını boyunca bu kadar
// (dünya metresi) geri itilir. Silüette arkasında yüzey olmadığı için görünür kalır; iç kıvrımlarda (sarık ortası, sorguç
// yuvası, miğfer içi) ön yüzeyin arkasında kalır.
uniform float itme = 0.03;
varying float maske;

void vertex() {
	float a = COLOR.a * 255.0;
	float m = a > 254.5 ? 1.0 : (a > 249.5 ? 0.0 : clamp(a / 200.0, 0.0, 1.0));
	maske = m;
	VERTEX += NORMAL * buyume * m;
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vp.xyz += normalize(vp.xyz) * itme;
	POSITION = PROJECTION_MATRIX * vp;
}

void fragment() {
	// maske < 0,3: kontur çizilmez (az büyümüş arka yüz yüzeye çok yakın kalıp z-çekişmesiyle koyu benek yapardı)
	if (maske < 0.3) {
		discard;
	}
	ALBEDO = renk.rgb;
}
