extends RefCounted
## Karşı kıyı köylerinin uzak evi: ortak kitin gölgelendiricisine (ist3d.gdshader) DUVAR ve DAM türü ekler.
## Aynı altı ev (P4 k2) her köyde başka malzemeyle okunur; doku, ışık ve poz kitin kendisidir, yeni dosya yok.
## Ek yerleri: köşede kitin kendi //KUMAS işareti; parçada rengin kurulduğu "vec3 a = a4.rgb" satırının ardı (ışık ondan sonra hesaplanır).
## INSTANCE_CUSTOM: x ton (0–1) · y duvar/8 (0 kitin duvarı, 1 kerpiç, 2 badana, 3 taş alt + ahşap üst kat, 4 tahta baraka, 5 gri moloz) · z dam (0 kiremit, 1 saz) · w kat yüksekliği/8
## Palet 1 + katman 31 = taş yüz (kaide, kuru duvar, taraça): rengi UV'dedir.
const DUNYA := "yok"                  # yardımcı dosya: kanca çağırmaz
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const BAS := "
varying flat vec4 oz_k; varying flat float pal_k; varying float yy_k;
// uzak sayfanın bir gözünden metreyle döşeme; aynalı tekrar (ek yeri görünmez), göz kenarı içeriden okunur
vec3 goz_k(vec4 g, vec2 m, vec2 mx, vec2 my) { vec2 f = abs(fract(m * 0.5) * 2.0 - 1.0); return textureGrad(uzak_renk, g.xy + g.zw * (0.04 + 0.92 * f), mx * g.zw, my * g.zw).rgb; }
"
const KOSE := "oz_k = INSTANCE_CUSTOM; pal_k = float((k0 >> 5) & 127); yy_k = VERTEX.y;
"
const RENK := "{
	vec3 tk = normalize(vec3(Ng.z, 0.0, -Ng.x) + vec3(1e-4, 0.0, 0.0)); vec2 mm = vec2(dot(dp, tk), -dp.y); if (abs(Ng.y) > 0.7) mm = dp.xz; vec2 mx = dFdx(mm), my = dFdy(mm);
	const vec4 MOLOZ = vec4(0.0, 0.75, 0.375, 0.125); const vec4 SIVA = vec4(0.375, 0.75, 0.125, 0.125); const vec4 TAHTA = vec4(0.875, 0.625, 0.125, 0.125);
	const vec2 KM = vec2(0.08, 0.25);
	float isik_k = (0.90 + 0.20 * ton_o);
	if (uz && pal_k > 0.5 && pal_k < 1.5) { a = goz_k(MOLOZ, mm * KM, mx * KM, my * KM); float l = dot(a, vec3(0.30, 0.59, 0.11)); a = mix(a, vec3(l), 0.45) * vec3(UV.x, UV.y, UV.y * 0.87) * 1.55; }
	else {
		bool duvar = uz ? UV2.x < 0.75 && pal_k < 0.5 : kat > 9.5 && kat < 12.5 && pal_k < 33.5; bool dam = uz && !duvar && Ng.y > 0.25; float tur = floor(oz_k.y * 8.0 + 0.5);
		if (tur > 0.5 && duvar) {
			vec3 s = goz_k(SIVA, mm * vec2(0.25, 0.5), mx * vec2(0.25, 0.5), my * vec2(0.25, 0.5)) / 0.80, t = goz_k(TAHTA, mm * vec2(0.25, 0.4), mx * vec2(0.25, 0.4), my * vec2(0.25, 0.4)) / 0.79, z = goz_k(MOLOZ, mm * KM, mx * KM, my * KM);
			float dip = smoothstep(1.3, 0.0, yy_k);
			if (tur < 1.5) { a = s * mix(vec3(0.60, 0.48, 0.35), vec3(0.72, 0.60, 0.44), ton_o); a *= mix(1.0, 0.72, dip); }
			else if (tur < 2.5) { a = s * mix(vec3(0.82, 0.79, 0.71), vec3(0.92, 0.90, 0.84), ton_o); a *= mix(vec3(1.0), vec3(0.80, 0.75, 0.66), dip * 0.8); }
			else if (tur < 3.5) a = yy_k > oz_k.w * 8.0 ? t * mix(vec3(0.36, 0.26, 0.18), vec3(0.56, 0.43, 0.31), ton_o) : z * isik_k;
			else if (tur < 4.5) a = t * mix(vec3(0.44, 0.38, 0.31), vec3(0.60, 0.54, 0.46), ton_o);
			else a = mix(vec3(dot(z, vec3(0.30, 0.59, 0.11))), z, 0.35) * isik_k;
		}
		if (dam && oz_k.z > 0.5) {
			float cz = fract(sin(dot(floor(vec2(mm.x * 9.0, yy_k * 2.2)), vec2(12.99, 78.23))) * 43758.5);
			a = mix(vec3(0.42, 0.36, 0.26), vec3(0.62, 0.54, 0.38), clamp(0.25 + 0.30 * ton_o + 0.45 * (cz - 0.3) * (1.0 - smoothstep(0.3, 1.2, fwidth(mm.x) * 9.0)), 0.0, 1.0));
		} else if (dam) a *= mix(vec3(0.94, 0.96, 0.97), vec3(1.16, 1.05, 0.98), ton_o);
	}
}
"
const ISIK := ["gok_ust", "gok_ufuk", "yer_sekme", "yangin", "islak", "poz", "son", "gunes_carpan", "golgeli", "lamba_golgeli"]


static func turet(kit: ShaderMaterial) -> ShaderMaterial:
	var t := kit.shader.code
	var i := t.find("vec3 a = a4.rgb")
	if t.count("//KUMAS") != 1 or t.count("vec3 a = a4.rgb") != 1 or not t.contains("void vertex() {"):
		push_error("SEMT EKSIK s3/koy_ev: ortak gölgelendiricide ek yeri yok (//KUMAS, vec3 a)")
		return kit
	i = t.find("\n", i) + 1
	t = t.substr(0, i) + RENK + t.substr(i)
	var s := Shader.new()
	s.code = t.replace("void vertex() {", BAS + "void vertex() {").replace("//KUMAS", KOSE)
	var m := kit.duplicate() as ShaderMaterial
	m.shader = s
	for u: Dictionary in kit.shader.get_shader_uniform_list():
		m.set_shader_parameter(u["name"], kit.get_shader_parameter(u["name"]))
	S3.mal_ekle(m, func(y: ShaderMaterial, _kip: String) -> void:
		for a: String in ISIK:
			y.set_shader_parameter(a, kit.get_shader_parameter(a)), kit)
	return m
