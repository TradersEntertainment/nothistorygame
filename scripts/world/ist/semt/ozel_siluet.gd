extends RefCounted
## ŞEHİR SİLUETİ (S3): çevrim dışı pişmiş iki tek ağ, birer çizim, doku yok. class_name YOK. Araç: docs/_kanit_semt/s3/arac/siluet/
## ÇAĞRI: const Siluet := preload("res://scripts/world/ist/semt/ozel_siluet.gd") → sur(ebeveyn: Node3D, xf_yerelden_v2: Transform3D, on_yer := true) -> Node3D · eski(parent: Node3D, free: Callable, region: String, keep: Array = []) -> MeshInstance3D; bayrak kapalıysa ya da ağ yoksa ikisi de null döner (çağıran eskisini kurar)
##   sur: sur bölümleri, iç surdan doğuya bakan şehir (P6'nın sur_set_sahne.gd'si). xf = bölümün yereli → v2
##   eski: eski dünya (World1453), yedi tepe ve anıt kümeleri; Landmarks1453.skyline ile aynı imza (S1, S2)
## Işık ve pus bölümün kendi güneşinden ve ortamından okunur (Esit): gündüz, akşam, gece, şafak için ayrıca çağrı gerekmez.
const SEMT := "Şehir silueti"          # bayrak: --semt=sehir_silueti
const DUNYA := "yok"                   # kur() yok: SemtKur çağırmaz, yukarıdaki iki işlevi sahibi çağırır
const BAYRAK := "res://scripts/world/ist/semt/semt_bayrak.gd"
const SUR := "res://assets/ist3d/s3/siluet_sur.res"
const ESKI := "res://assets/ist3d/s3/siluet_eski.res"
## Eski dünya: YAKIN'dan yakında küme görünmez (asıl yapılar orada durur), RAMPA boyunca yükselir (Landmarks1453.SK_NEAR, SK_RAMP ile aynı)
const YAKIN := 650.0
const RAMPA := 500.0
## Oyuncunun şehre girmediği bölgelerde kümeler daha yakından görünür: [yakın, rampa, dikey kat]. Ordugâhta şehir 19 m'lik kulelerin ardında kalır: bir kat dikleşir
const BOLGE := {"camp": [470.0, 260.0, 1.3], "galata": [560.0, 240.0, 1.0]}
## Köşe alfası: tür × 32 + (örtme ya da türe özel pay) × 31
const KOD := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back, depth_draw_opaque;
uniform vec3 gun_yon = vec3(0.5, 0.7, 0.3);
uniform vec3 gun_renk = vec3(1.0, 0.9, 0.75);
uniform vec3 ust = vec3(0.45, 0.52, 0.62);
uniform vec3 alt = vec3(0.30, 0.27, 0.22);
uniform vec3 pus_renk = vec3(0.6, 0.7, 0.8);
uniform vec3 g_ufuk = vec3(0.25, 0.32, 0.40);      // göğün ufku (ist_gok.gdshader'ın y≈0 satırları; ufuk_ortak.gdshaderinc ile aynı hesap): uzak pus buna döner
uniform vec3 g_pus = vec3(0.29, 0.42, 0.57);
uniform vec3 g_hale = vec3(1.0, 0.92, 0.75);
uniform float g_ates = 0.0;
uniform float g_isi = 0.0;
uniform float g_haleg = 0.0;
uniform vec3 ara_ton = vec3(0.84, 0.94, 1.06);      // orta uzaklığın pusu ufuktan bir ton koyu ve mavi
uniform float pus_yog = 0.0018;
uniform float pus_bas = 260.0;
uniform float pus_uzak = 0.34;
uniform float pus_son = 0.80;
uniform float gece = 0.0;
//KUME uniform vec4 taban[24];
//KUME uniform float yakin = 650.0;
//KUME uniform float rampa = 500.0;
//KUME uniform float boy = 1.0;
varying flat vec4 ev;          // rgb renk (doğrusal), a ev karması
varying flat float tur;
varying float pay;
varying vec3 mp;
varying vec3 wn;
varying float ek_pus;

float h1(float n) { return fract(sin(n) * 43758.5453); }
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float gur(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }

// Compatibility göğü çıktısını doğrusala çevirmeden pozlar: ağ aynı sayıyı vermezse şehir gökten ayrı bir bant olur
vec3 cik(vec3 e) { return max(1.055 * pow(max(e, vec3(0.0)), vec3(0.41666667)) - 0.055, vec3(0.0)); }
vec3 gok_ufku(vec3 yon) {
	float ca = dot(normalize(yon.xz + vec2(1e-5)), normalize(gun_yon.xz + vec2(1e-5))) * 0.5 + 0.5;
	vec3 h = mix(g_ufuk, g_pus, 0.76);
	h = mix(h, g_hale, g_ates * 0.90 * (0.12 + 0.88 * ca * ca * ca));
	h = mix(h, mix(vec3(0.86, 1.0, 1.16), g_hale * vec3(1.03, 1.0, 0.94), 0.12 + 0.55 * ca * ca) * dot(g_pus, vec3(0.3, 0.5, 0.2)) * (1.80 + 0.55 * ca * ca), g_isi * 0.88);
	return cik(h + g_hale * g_haleg * 0.16 * pow(max(dot(yon, gun_yon), 0.0), 6.0));
}

void vertex() {
	float q = floor(COLOR.a * 255.0 + 0.5);
	tur = floor(q / 32.0);
	pay = (q - tur * 32.0) / 31.0;
	ev = vec4(pow(COLOR.rgb, vec3(2.2)), h1(dot(COLOR.rgb, vec3(311.7, 74.7, 191.3))));
	mp = VERTEX;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ek_pus = 0.0;
	//KUME vec4 tb = taban[int(UV2.x + 0.5)];
	//KUME vec3 km = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	//KUME float ku = distance(km.xz, tb.xz);
	//KUME float kk = smoothstep(yakin, yakin + rampa, ku);
	//KUME float dy = VERTEX.y - tb.y;          // kıyıya inen etek yükselmez: rampa yalnız tepeyi küçültür
	//KUME VERTEX.y = tb.y + min(dy, 0.0) + max(dy, 0.0) * kk * boy - (1.0 - kk) * tb.w;
	//KUME if (ku < yakin) { VERTEX = vec3(0.0, -4000.0, 0.0); }
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	if (tur > 5.5 && tur < 6.5) {      // kandil: gündüz yok, gece en az 2,8 piksel yarıçap
		float bo = max(0.42, -v.z * 5.6 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y)) * step(0.25, gece);
		v.xy += (UV - vec2(0.5)) * 2.0 * bo;
		v.z += 3.0;
		//KUME v.z += 5.0;
		//KUME v.xy = mix((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xy, v.xy, 0.62);
		POSITION = PROJECTION_MATRIX * v;
		if (bo <= 0.0) { POSITION = vec4(0.0, 0.0, 2.0, 1.0); }
	}
}

void fragment() {
	float d = length(VERTEX);          // [1][1] Compatibility'de eksi gelebilir
	float pix = d * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	vec3 bak = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 n = normalize(wn);
	vec3 c = ev.rgb;
	float ao = pay;
	float nl = max(dot(n, gun_yon), 0.0);
	float isi = 0.0;
	if (tur < 0.5) {
		c *= 0.92 + 0.16 * gur(mp.xz * 0.9 + mp.y);
	} else if (tur < 1.5) {            // duvar: uv.x boy, uv.y saçaktan aşağı
		float v = UV.y;
		if (v < 30.0) {
			float en = 2.1 + 1.1 * ev.a;
			vec2 g = vec2(UV.x / en, (v - 0.85) / 2.8);
			vec2 id = floor(g);
			vec2 f = fract(g);
			float var_ = step(h2(id + ev.a * 97.0), 0.72) * step(0.0, v - 0.85);
			float ke = pix / en * 0.6;
			float p = smoothstep(0.17 + ke, 0.17 - ke, abs(f.x - 0.5)) * smoothstep(0.37 + pix * 0.25, 0.37 - pix * 0.25, f.y) * var_;
			c *= 1.0 - 0.74 * p;
			c *= mix(0.62, 1.0, smoothstep(0.0, 0.9, v));                      // saçak altı gölgesi
			c *= 0.90 + 0.18 * gur(vec2(mp.x + mp.z, mp.y * 1.7) * 0.8);
			c *= mix(1.0, 0.86 + 0.24 * step(0.5, fract(v * 2.2 + 0.5 * floor(fract(UV.x * 0.9) * 2.0))), clamp(1.0 - pix * 4.0, 0.0, 1.0) * step(0.5, ev.a));
		} else if (v < 75.0) {         // anıt duvarı: kemerli pencere dizisi, tuğla kuşak
			vec2 g = vec2(UV.x / 3.3, v / 4.6);
			vec2 f = fract(g) - vec2(0.5, 0.5);
			float ar = max(abs(f.x) * 3.3 - 0.62, abs(f.y) * 4.6 - 1.15);
			c *= 1.0 - 0.60 * smoothstep(pix, -pix * 0.5, ar) * (1.0 - step(1.5, abs(n.y) * 3.0));
			c = mix(c, c * vec3(0.94, 0.74, 0.62), 0.55 * smoothstep(0.30, 0.45, abs(fract(v / 1.9) - 0.5)) * clamp(1.6 - pix, 0.0, 1.0));
		} else {
			c *= 0.86 + 0.26 * gur(vec2(UV.x * 1.3, v * 2.4));
			if (v > 99.0) {            // sur: 3,4 m'de bir tuğla kuşağı, üstte mazgal dişi
				c = mix(c, c * vec3(0.86, 0.60, 0.48), 0.75 * smoothstep(0.34 + pix * 0.1, 0.40 + pix * 0.1, abs(fract((v - 100.0) / 3.4) - 0.5)) * clamp(1.8 - pix, 0.0, 1.0));
				if (v < 101.4 && fract(UV.x / 2.6) > 0.56 && pix < 1.6) { discard; }
			}
		}
	} else if (tur < 2.5) {            // dam: uv.x mahya boyu, uv.y mahyadan aşağı
		float k = clamp(1.25 - pix * 3.2, 0.0, 1.0);
		c *= 1.0 + 0.16 * k * (abs(fract(UV.x * 3.4) - 0.5) * 2.0 - 0.5) - 0.13 * k * smoothstep(0.75, 1.0, fract(UV.y * 2.5));
		float le = gur(mp.xz * 0.55 + ev.a * 31.0);
		c = mix(c, c * vec3(0.72, 0.74, 0.70), 0.55 * smoothstep(0.52, 0.80, le));
		c = mix(c, c * vec3(1.22, 1.16, 1.08), 0.45 * smoothstep(0.55, 0.85, gur(mp.xz * 0.9 + 11.0)));
		c *= mix(1.16, 1.0, smoothstep(0.10, 0.30, UV.y));
	} else if (tur < 3.5) {            // ağaç: kenarı yaprak yaprak kesilir
		float h = max(0.42, exp2(ceil(log2(pix * 2.2))));
		vec3 q = floor(mp / h);
		float r = h2(q.xz + q.y * 17.0);
		float ke = abs(dot(n, -bak));
		if (ke < 0.44 * r) { discard; }
		float y = gur((mp.xz + mp.y * 0.7) * 1.25);
		c *= 0.74 + 0.30 * y + 0.24 * r;
		nl = clamp(dot(n, gun_yon) * 0.62 + 0.34, 0.0, 1.0);
	} else if (tur < 4.5) {            // yer: bostan, bağ, sürülmüş tarla, çayır; pay = tarla payı
		ao = 1.0;
		vec2 p = vec2(mp.x * 0.94 - mp.z * 0.34, mp.x * 0.34 + mp.z * 0.94);
		float se = floor(p.y / 24.0);
		float px = p.x + h1(se + 3.0) * 60.0;
		vec2 id = vec2(floor(px / 37.0), se);
		float t = h2(id + 5.0);
		vec2 yr = vec2(fract(px / 37.0) * 37.0, fract(p.y / 24.0) * 24.0);
		float kn = min(min(yr.x, 37.0 - yr.x), min(yr.y, 24.0 - yr.y));
		float bz = gur(mp.xz * 0.11);
		vec3 tk = c * (0.92 + 0.22 * bz);
		float s = h2(id + 9.0) > 0.5 ? yr.x : yr.y;
		if (t < 0.24) { tk = mix(vec3(0.235, 0.160, 0.098), vec3(0.31, 0.215, 0.135), bz) * (1.0 + 0.17 * sin(s * 5.2) * clamp(1.2 - pix * 2.2, 0.0, 1.0)); }
		else if (t < 0.50) { float a = sin(s * 3.6); tk = mix(vec3(0.17, 0.125, 0.075), vec3(0.135, 0.215, 0.062) * (0.8 + 0.6 * bz), clamp(0.66 + a * 0.75 * clamp(1.3 - pix * 1.6, 0.0, 1.0), 0.0, 1.0)); }
		else if (t < 0.66) { float a = sin(s * 4.4) + 0.55 * sin((yr.x + yr.y - s) * 5.7); tk = mix(vec3(0.33, 0.25, 0.155), vec3(0.15, 0.20, 0.075), clamp(0.40 + a * 0.75 * clamp(1.5 - pix * 1.9, 0.0, 1.0), 0.0, 1.0)); }
		else if (t < 0.80) { tk = mix(vec3(0.30, 0.265, 0.115), vec3(0.24, 0.25, 0.10), bz); }
		tk = mix(tk, vec3(0.085, 0.115, 0.045), 0.75 * smoothstep(1.0 + pix, 0.35, kn) * step(0.35, h2(id + 21.0)));
		tk = mix(tk, vec3(0.42, 0.34, 0.235), 0.7 * smoothstep(0.9 + pix, 0.0, abs(kn - 1.7)) * step(0.55, h2(id + 2.0)));
		c = mix(c * (0.84 + 0.32 * gur(mp.xz * 0.23)), tk, smoothstep(0.35, 0.85, pay));
		c *= (0.93 + 0.14 * gur(mp.xz * 1.7)) * (1.0 + 1.1 * gece);
		float yk = clamp(1.0 - pix * 14.0, 0.0, 1.0);          // yakında toprak tanesi, ot öbeği
		c *= 1.0 + yk * (0.34 * gur(mp.xz * 7.0) + 0.22 * gur(mp.xz * 19.0) - 0.28);
		c = mix(c, vec3(0.115, 0.165, 0.055) * (0.7 + 0.7 * gur(mp.xz * 13.0)), yk * 0.8 * smoothstep(0.60, 0.74, gur(mp.xz * 1.9 + 3.0) * 0.72 + gur(mp.xz * 8.0) * 0.28));
	} else if (tur < 5.5) {            // deniz
		float fr = pow(1.0 - clamp(-bak.y, 0.0, 1.0), 5.0);
		c = mix(c * (ust + gun_renk * 0.3), pus_renk * 0.92, 0.25 + 0.6 * fr);
	}
	vec3 ort = mix(alt, ust, 0.5 + 0.5 * n.y);
	//KUME ort *= mix(2.2, 1.0, gece);          // eski dünyanın kutu şehri gölgede de açık durur
	vec3 r = c * ao * (gun_renk * nl + ort);
	r = mix(r, dot(r, vec3(0.25, 0.60, 0.15)) * vec3(0.72, 0.92, 1.55), gece * 0.62);
	//KUME r = mix(r, dot(r, vec3(0.25, 0.60, 0.15)) * vec3(0.62, 0.86, 1.75), gece * 0.6);          // ay ışığında renk seçilmez
	if (tur > 4.5 && tur < 5.5) { r = c; }
	float od = pus_yog * (min(d, pus_bas) + pus_uzak * max(d - pus_bas, 0.0));
	//KUME od *= 1.12;                   // eski dünyanın kendi arazisi ve surları aynı uzaklıkta çok daha puslu
	float f = min(1.0 - exp(-od), pus_son);
	if (tur > 6.5) { f = pay; r = c * (gun_renk * (0.35 + 0.65 * nl) + ust); }
	if (tur > 5.5 && tur < 6.5) {
		float u = length(UV - vec2(0.5)) * 2.0;
		if (u > 1.0) { discard; }
		r = vec3(1.0, 0.50, 0.15) * (3.2 * exp(-u * u * 5.0) + 0.12) * gece;
		f = 0.15 + 0.25 * f;
	}
	vec3 u = gok_ufku(bak);
	vec3 pr = mix(pus_renk, u * mix(ara_ton, vec3(1.0), smoothstep(0.5, 0.9, f)) * mix(1.0, 0.72, gece), smoothstep(80.0, 600.0, d));
	//KUME pr = mix(pr, pus_renk * vec3(7.5, 8.0, 6.5), gece * 0.8);            // gece surların ve arazinin pusu göğünkinden mavi
	ALBEDO = mix(r, pr, f);
}
"""
static var _mal := {}


## SemtBayrak (kanca-1a) varsa o söyler; yoksa komut satırında --semt=…sehir_silueti… ya da --semt=hepsi
static func acik() -> bool:
	if ResourceLoader.exists(BAYRAK):
		return bool(load(BAYRAK).call("acik", SEMT))
	for a: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--semt="):
			var l := a.trim_prefix("--semt=").split(",")
			return "sehir_silueti" in l or "hepsi" in l
	return false


static func malzeme(kume: bool) -> ShaderMaterial:
	if not _mal.has(kume):
		var sh := Shader.new()
		sh.code = KOD.replace("//KUME ", "") if kume else KOD
		var m := ShaderMaterial.new()
		m.shader = sh
		_mal[kume] = m
	return _mal[kume]


static func _dugum(ad: String, ag: Mesh, mal: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = ag
	mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	mi.set_meta("no_audit", true)
	mi.set_meta("birlik_yok", true)          # gorsel_dil.gd gölgelendiriciyi kopyalamasın: Esit özgün malzemeye yazar
	var e := Esit.new()
	e.name = "Esit"
	e.mal = mal
	mi.add_child(e)
	return mi


## Sur bölümleri. xf_yerelden_v2: ebeveynin yereli → v2 (SurSetSahne'de `sur.a.xf * Transform3D(Basis.IDENTITY, -sur.ofs)`)
## on_yer: iç surun dibinden 97 m'ye setin çıplak levhasının 5 cm üstüne bostan yeri de serilir; bölüm kendi yerini kuruyorsa false
static func sur(ebeveyn: Node3D, xf_yerelden_v2: Transform3D, on_yer := true) -> Node3D:
	if not acik() or not ResourceLoader.exists(SUR):
		return null
	var ag: ArrayMesh = load(SUR)
	if not on_yer:
		var a := ag.surface_get_arrays(0)
		a[Mesh.ARRAY_INDEX] = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(0, int(ag.get_meta("on_yer")))
		ag = ArrayMesh.new()
		ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := _dugum("Siluet", ag, malzeme(false))
	mi.transform = xf_yerelden_v2.affine_inverse()
	ebeveyn.add_child(mi)
	return mi


## Eski dünya: free(x, z, pay) bölümün alanı dışı mı; keep: bölümün alanları (dünya). Kapalı kümenin üçgeni ağa hiç girmez.
static func eski(parent: Node3D, free: Callable, region: String, keep: Array = []) -> MeshInstance3D:
	if not acik() or not ResourceLoader.exists(ESKI):
		return null
	var ag: ArrayMesh = load(ESKI)
	var kume: Array = ag.get_meta("kume")           # [ad, x, y, z, batma, yarıçap, bas, son (dizin aralığı)]
	var acik := []
	var tb := PackedVector4Array()
	tb.resize(24)
	for i in kume.size():
		var k: Array = kume[i]
		tb[i] = Vector4(k[1], k[2], k[3], k[4])
		var ac: bool = free.call(k[1], k[3], float(k[5]) * 0.35) and not _hep_yakin(Vector2(k[1], k[3]), keep)
		if String(k[0]) == "ayasofya" and region == "byz_aya":
			ac = false
		acik.append(ac)
	var mal := malzeme(true)
	mal.set_shader_parameter("taban", tb)
	var yr: Array = BOLGE.get(region, [YAKIN, RAMPA, 1.0])
	mal.set_shader_parameter("yakin", yr[0])
	mal.set_shader_parameter("rampa", yr[1])
	mal.set_shader_parameter("boy", yr[2])
	if acik.has(false):
		if not acik.has(true):
			return null
		var a := ag.surface_get_arrays(0)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var yeni := PackedInt32Array()
		for i in kume.size():
			if acik[i]:
				yeni.append_array(ix.slice(int(kume[i][6]), int(kume[i][7])))
		a[Mesh.ARRAY_INDEX] = yeni
		ag = ArrayMesh.new()
		ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := _dugum("Skyline", ag, mal)
	mi.extra_cull_margin = 60.0
	parent.add_child(mi)
	return mi


## Bölümün alanının her köşesinden YAKIN'ın içinde kalan küme hiç görünmez: kurulmaz (Landmarks1453._sk_never ile aynı ölçüt)
static func _hep_yakin(c: Vector2, keep: Array) -> bool:
	if keep.is_empty():
		return false
	for r: Rect2 in keep:
		for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			if c.distance_to(q) > YAKIN * 0.9:
				return false
	return true


## Bölümün güneşi ve ortamı → siluetin değişkenleri (saniyede beş kez; şafak geçişi de böyle izlenir)
class Esit extends Node:
	## Kit duvarları motorun güneşini ve ortamını katlayarak alır (ist3d_gun.gd gunes_carpan); siluet onların yanında durur
	const ORTAM_K := 1.35
	const GUN_K := 1.6
	var mal: ShaderMaterial
	var gun: DirectionalLight3D
	var _t := 0.0

	func _ready() -> void:
		esitle()

	func _process(dt: float) -> void:
		_t -= dt
		if _t <= 0.0:
			_t = 0.2
			esitle()

	func _gun_bul() -> void:
		var en := -1.0
		for l: Node in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			var li := l as DirectionalLight3D
			if li.is_visible_in_tree() and li.light_energy > en:
				en = li.light_energy
				gun = li

	func esitle() -> void:
		if not is_inside_tree():
			return
		if gun == null or not is_instance_valid(gun) or not gun.is_visible_in_tree():
			_gun_bul()
		var e := (get_parent() as Node3D).get_world_3d().environment
		if e == null:
			return
		var gr := Vector3.ZERO
		if gun != null:
			var c := gun.light_color.srgb_to_linear()
			gr = Vector3(c.r, c.g, c.b) * gun.light_energy * GUN_K
			mal.set_shader_parameter("gun_yon", gun.global_basis.z.normalized())
		gr = gr.lerp(Vector3.ONE * gr.dot(Vector3(0.30, 0.55, 0.15)), 0.40)       # alçak güneşte bütün şehir tek turuncuya boyanmasın
		mal.set_shader_parameter("gun_renk", gr)
		var o := Color.BLACK
		if e.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR:
			o = e.ambient_light_color.srgb_to_linear()
		else:
			var gm: Material = e.sky.sky_material if e.sky != null else null
			o = Color(0.35, 0.42, 0.5)
			if gm is ProceduralSkyMaterial:
				o = (gm as ProceduralSkyMaterial).sky_top_color.srgb_to_linear().lerp((gm as ProceduralSkyMaterial).sky_horizon_color.srgb_to_linear(), 0.55)
			elif gm is ShaderMaterial and (gm as ShaderMaterial).get_shader_parameter("tepe") is Vector3:
				var g3: Vector3 = ((gm as ShaderMaterial).get_shader_parameter("tepe") as Vector3).lerp((gm as ShaderMaterial).get_shader_parameter("ufuk"), 0.55) * 1.5
				o = Color(g3.x, g3.y, g3.z)
		var ov := Vector3(o.r, o.g, o.b) * e.ambient_light_energy * ORTAM_K * (1.0 if e.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR else 1.8)      # eski dünyanın gök ortamı kısık yazılı, yapıları ise parlak durur
		# gece: filmik eğri koyu rengi siyaha ezer, şehir gökten ayrı bir leke olurdu
		var kr := clampf(1.0 - (ov.x + ov.y + ov.z) * 1.1, 0.0, 1.0)
		ov += Vector3(0.075, 0.102, 0.180) * kr
		mal.set_shader_parameter("ust", ov * 1.12)
		mal.set_shader_parameter("alt", ov * Vector3(0.86, 0.78, 0.66))
		var p := e.fog_light_color.srgb_to_linear()
		var pv := Vector3(p.r, p.g, p.b) * e.fog_light_energy
		mal.set_shader_parameter("pus_renk", pv)
		_gok(e, pv)
		var y := e.fog_density if e.fog_enabled and e.fog_mode == Environment.FOG_MODE_EXPONENTIAL else 0.0018
		mal.set_shader_parameter("pus_yog", y if e.fog_enabled else 0.0008)
		# Yakında motorun pusuyla aynı eğri; pus_bas'tan ötede şehir seçilsin diye yavaşlar
		mal.set_shader_parameter("pus_bas", clampf(0.42 / maxf(y, 0.0004), 35.0, 320.0))
		mal.set_shader_parameter("pus_uzak", clampf(0.0010 / maxf(y, 0.0004), 0.06, 1.0))
		mal.set_shader_parameter("gece", clampf(1.0 - (pv.x + pv.y + pv.z) * 2.2, 0.0, 1.0))

	func _gok(e: Environment, pv: Vector3) -> void:
		var sm: Material = e.sky.sky_material if e.sky != null else null
		if sm is ShaderMaterial and (sm as ShaderMaterial).get_shader_parameter("pus") is Vector3:       # Haliç göğü
			for a: Array in [["g_ufuk", "ufuk"], ["g_pus", "pus"], ["g_hale", "hale_renk"], ["g_ates", "ufuk_ates"], ["g_isi", "ufuk_isi"], ["g_haleg", "hale"]]:
				mal.set_shader_parameter(a[0], (sm as ShaderMaterial).get_shader_parameter(a[1]))
			mal.set_shader_parameter("ara_ton", Vector3(0.84, 0.94, 1.06))
			return
		var u := pv
		if sm is ProceduralSkyMaterial:
			var h := (sm as ProceduralSkyMaterial).sky_horizon_color.srgb_to_linear()
			u = Vector3(h.r, h.g, h.b).lerp(pv, 0.3)          # eski gökte arazi ve kutu şehir ortam sisine boyanır: silüet ikisinin arasında durur
		mal.set_shader_parameter("ara_ton", Vector3(0.95, 0.96, 0.98))
		mal.set_shader_parameter("g_ufuk", u)
		mal.set_shader_parameter("g_pus", u)
		for a: String in ["g_ates", "g_isi", "g_haleg"]:
			mal.set_shader_parameter(a, 0.0)
