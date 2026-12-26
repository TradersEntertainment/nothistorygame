extends RefCounted
## ASCI 44: Nöbetçi Hırdavat'ın (Bölüm 8) içi ve cephesi. Eskiden düz kutulardan bir depoydu; artık kırk yıllık,
## tıklım tıklım bir mahalle hırdavatçısı: aşınmış karo zemin, yarısı yağlı boya duvar, alet panoları, anahtar tahtası,
## vida çekmeceleri, tavandan sarkan kovalar ve hortumlar, camlı tezgâh; dışarıda 5. bölümün yağmurlu sokağı.
## Düzen, engeller ve çarpışma HardwareStore'daki gibi. class_name YOK, preload kullan.
const Ofis := preload("res://scripts/level/ofis.gd")
const Koridor := preload("res://scripts/level/buro_koridor.gd")
const HW := 7.0
const DIP := -16.0

const KOD := """shader_type spatial;
render_mode cull_back;
uniform int tur = 0;            // 0 zemin, 1 duvar, 2 tavan, 3 cephe, 4 komşunun sağır duvarı
varying vec3 dp; varying vec3 dn;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float g2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return g2(p) * 0.5 + g2(p * 2.1 + 3.7) * 0.27 + g2(p * 4.3 + 9.1) * 0.15 + g2(p * 8.7) * 0.08; }
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
void vertex() { dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; dn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 c = vec3(0.5); float rg = 0.85; float sp = 0.3;
	if (tur == 0) {
		// 25 cm çini karo: krem zeminde yeşil-kiremit yıldız; geçitlerde aşınmış, araları kirli
		vec2 k = dp.xz / 0.25; vec2 i = floor(k); vec2 f = fract(k) - 0.5;
		float d = abs(f.x) + abs(f.y);
		float s = max(abs(f.x), abs(f.y));
		vec3 krem = vec3(0.70, 0.64, 0.52), yes = vec3(0.30, 0.37, 0.33), kir = vec3(0.50, 0.27, 0.19);
		c = mix(krem, yes, smoothstep(0.50, 0.485, d) * smoothstep(0.30, 0.315, d));
		c = mix(c, kir, smoothstep(0.17, 0.155, d));
		c = mix(c, yes, smoothstep(0.62, 0.635, d) * 0.85);
		float asin = fb(dp.xz * 0.8 + 2.0);
		float gecit = max(smoothstep(1.0, 0.2, abs(abs(dp.x) - 1.75)), smoothstep(1.2, 0.2, abs(dp.z + 3.8)));
		c = mix(c, vec3(0.52, 0.49, 0.42), clamp(smoothstep(0.35, 0.8, asin) * 0.45 + gecit * 0.28, 0.0, 0.62));
		c *= 0.88 + 0.2 * h2(i);
		c *= mix(1.0, 0.42, smoothstep(0.480, 0.494, s));
		c *= 1.0 - 0.30 * smoothstep(0.55, 0.85, fb(dp.xz * 2.7 + 11.0));
		rg = mix(0.34, 0.62, asin); sp = 0.5;
	} else if (tur == 1) {
		float u = abs(dn.x) > 0.5 ? dp.z : dp.x;
		vec2 p = vec2(u, dp.y);
		float dk = fb(p * vec2(1.3, 0.6)) ;
		vec3 ust = mix(vec3(0.82, 0.77, 0.65), vec3(0.74, 0.68, 0.55), smoothstep(0.35, 0.8, dk));
		ust *= 1.0 - 0.18 * smoothstep(0.5, 0.95, fb(vec2(u * 3.1, dp.y * 0.35) + 5.0)) * smoothstep(1.6, 3.3, dp.y);      // tavandan inen su izi
		vec3 alt = vec3(0.32, 0.47, 0.42) * (0.86 + 0.24 * fb(p * vec2(2.0, 5.0)));
		float dokuk = smoothstep(0.66, 0.70, fb(p * 5.0 + 21.0)) * smoothstep(0.75, 0.0, dp.y);
		alt = mix(alt, vec3(0.62, 0.57, 0.47), dokuk);
		float ser = 1.25;
		c = mix(alt, ust, step(ser, dp.y));
		c = mix(c, vec3(0.42, 0.16, 0.12), step(ser, dp.y) * step(dp.y, ser + 0.05));
		c = mix(c, vec3(0.20, 0.15, 0.11), step(dp.y, 0.11));
		rg = dp.y < ser ? 0.38 : 0.92; sp = dp.y < ser ? 0.45 : 0.2;
	} else if (tur == 2) {
		vec2 k = dp.xz / 0.60; vec2 f = abs(fract(k) - 0.5); vec2 i = floor(k);
		c = vec3(0.70, 0.68, 0.61) * (0.93 + 0.1 * h2(i));
		float nok = smoothstep(0.42, 0.40, length(fract(dp.xz * 21.0) - 0.5) * 1.4) * 0.10;
		c *= 1.0 - nok;
		float lk = fb(dp.xz * 0.9 + 31.0);
		c = mix(c, vec3(0.60, 0.50, 0.33), smoothstep(0.62, 0.70, lk) * 0.30 + smoothstep(0.60, 0.63, lk) * smoothstep(0.67, 0.63, lk) * 0.25);
		c = mix(c, vec3(0.80, 0.79, 0.74), smoothstep(0.478, 0.486, max(f.x, f.y)));
		rg = 0.95;
	} else if (tur == 4) {
		// komşu binanın sağır duvarı: yamalı sıva, tuğlası çıkmış yer, su izleri; sokak lambası önden vurur
		vec2 p = vec2(dp.z, dp.y);
		float n1 = fb(p * vec2(1.1, 0.7)), n2 = fb(p * vec2(4.0, 0.5) + 7.0);
		c = mix(vec3(0.52, 0.45, 0.36), vec3(0.36, 0.32, 0.28), smoothstep(0.35, 0.75, n1));
		c *= 1.0 - 0.35 * smoothstep(0.5, 0.9, n2);
		vec2 tk = p / vec2(0.24, 0.085); tk.x += 0.5 * mod(floor(tk.y), 2.0); vec2 tf = abs(fract(tk) - 0.5);
		vec3 tug = mix(vec3(0.42, 0.20, 0.13), vec3(0.30, 0.15, 0.11), h2(floor(tk))) * mix(1.0, 0.5, step(0.42, tf.x) + step(0.36, tf.y) > 0.5 ? 1.0 : 0.0);
		c = mix(c, tug, smoothstep(0.63, 0.655, fb(p * 0.75 + 15.0)));
		float on = exp(-max(-dp.z, 0.0) * 0.28) * mix(1.0, 0.25, smoothstep(5.0, 14.0, dp.y));
		EMISSION = lin(c) * mix(vec3(0.10, 0.09, 0.15), vec3(0.95, 0.52, 0.24), on * 0.8) * 1.0;
	} else {
		// cephe: 1970'lerin küçük bal rengi mozaik kaplaması, altta mermer süpürgelik
		float u = abs(dn.x) > 0.5 ? dp.z : dp.x;
		vec2 k = vec2(u, dp.y) / vec2(0.05, 0.05); vec2 i = floor(k); vec2 f = abs(fract(k) - 0.5);
		float r = h2(i);
		c = mix(vec3(0.42, 0.29, 0.17), vec3(0.62, 0.47, 0.29), r);
		c = mix(c, vec3(0.30, 0.33, 0.29), step(0.9, h2(i + 7.0)));
		c *= mix(1.0, 0.35, smoothstep(0.42, 0.47, max(f.x, f.y)));
		c *= 1.0 - 0.45 * smoothstep(0.45, 0.9, fb(vec2(u * 2.0, dp.y * 0.5)));
		vec3 mer = vec3(0.56, 0.55, 0.53) * (0.72 + 0.45 * fb(vec2(u * 1.4 + dp.y * 2.0, dp.y * 3.0)));
		c = mix(c, mer, step(dp.y, 0.30));
		rg = 0.35; sp = 0.5;
	}
	if (tur < 3) {      // köşe ve dip karartması (gölge haritası yok)
		float ax = HWX - abs(dp.x), az = min(-dp.z, dp.z + 16.0);
		float ay = tur == 0 ? 9.0 : (tur == 2 ? 9.0 : min(dp.y, 3.35 - dp.y));
		if (tur == 1) { if (abs(dn.x) > 0.5) ax = 9.0; else az = 9.0; }
		float ao = 1.0 - 0.42 * exp(-ax * 3.2) - 0.42 * exp(-max(az, 0.0) * 3.2) - 0.38 * exp(-ay * 4.5);
		if (tur == 0) {      // rafların ve tezgâhın dibi
			for (int r = 0; r < 4; r++) {
				vec4 q = r == 0 ? vec4(-3.5, -9.15, 0.5, 3.55) : r == 1 ? vec4(0.0, -9.15, 0.5, 3.55) : r == 2 ? vec4(3.5, -9.15, 0.5, 3.55) : vec4(5.0, -2.6, 0.5, 1.6);
				vec2 e = abs(dp.xz - q.xy) - q.zw;
				ao *= 1.0 - 0.62 * exp(-max(length(max(e, vec2(0.0))), 0.0) * 5.5);
			}
		}
		c *= clamp(ao, 0.18, 1.0);
	}
	if (tur == 2) EMISSION = lin(c) * vec3(0.10, 0.10, 0.09);
	ALBEDO = lin(c); ROUGHNESS = rg; SPECULAR = sp;
}
"""

static var _sh: Shader


static func acik() -> bool:
	return Koridor.acik()


static func yuzey(tur: int) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = KOD.replace("HWX", "6.85")
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("tur", tur)
	return m


static func boya(n: Node, tur: int) -> void:
	for mi in ([n] + n.find_children("*", "MeshInstance3D", true, false)):
		if mi is MeshInstance3D:
			mi.material_override = yuzey(tur)


## Sokak: 5. bölümün bitmiş yağmurlu sokağı, dükkânın 14 m'lik cephesi kadar açılarak
static func sokak(s: Node3D) -> Node3D:
	var S := load("res://scripts/level/sokak_model.gd")
	var g := Node3D.new()
	g.name = "Sokak8"
	g.position = Vector3(0, 0, -3.2)
	s.add_child(g)
	S.dukkan_kipi = true
	var kok: Node3D = S.kur(g)
	S.dukkan_kipi = false
	S.yagmur(g, kok, Vector3(0, 7.5, 10.4), Vector3(16, 0.8, 6.9), 540)
	S.yagmur_isikli(g)
	S.haleler(g, kok)
	return g


## Sokaktaki araba, direk, ağaç, motor ve çöp kovalarının görünmez katı gövdesi (sokak2.json yerleri; bu kipte kurulmayanlar
## atlanır). s: HardwareStore, sokak kökü z −3,2'de
static func sokak_katilari(s: Node3D, x_son := 15.5) -> void:
	var MMd := preload("res://scripts/level/mekan_model.gd")
	var Mutfak := preload("res://scripts/level/mutfak.gd")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MMd.KOK + "sokak/sokak2.json"))
	var kutu := {}
	for y: Dictionary in j.yer:
		var ad: String = y.ad
		var ince := ad == "lamba" or ad.begins_with("agac")
		if not (ince or ad.begins_with("araba") or ad in ["cop", "bisiklet", "moped", "skuter"]) or absf(y.p[0]) > x_son or y.p[2] > 17.0:
			continue
		if y.p[2] < 6.5 and ad in ["araba", "moped"] and absf(y.p[0]) < 9.0:
			continue
		if not kutu.has(ad):
			var ag: Mesh = MMd.ag("sokak", ad)
			kutu[ad] = AABB(Vector3(-0.16, 0, -0.16), Vector3(0.32, 3.0, 0.32)) if ince or ag == null else ag.get_aabb()
		var ab: AABB = kutu[ad]
		var o := Vector3(y.p[0], y.p[1], y.p[2] - 3.2) + Basis(Vector3.UP, deg_to_rad(y.yaw)) * ab.get_center()
		Mutfak.kati(s, ab.size * Vector3(0.94, 1.0, 0.94), o, float(y.yaw))


## Belediyenin yol kapatma bariyeri (boru çerçeve, ince çubuklar, iki ayak; levha: kırmızı beyaz ok şeritli). p: ortasının yeri,
## yaw: borunun uzandığı yön (0: x boyunca). Çarpışması çağıranda.
static func bariyer(o: Ofis, p: Vector3, yaw := 0.0, en := 2.1, levha := false) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	var cel := Color("8f959b")
	var h := 1.06
	var w := en * 0.5
	var dis := [Vector3(-w, 0.20, 0), Vector3(-w, h - 0.12, 0), Vector3(-w + 0.04, h - 0.035, 0), Vector3(-w + 0.13, h, 0), Vector3(w - 0.13, h, 0), Vector3(w - 0.04, h - 0.035, 0), Vector3(w, h - 0.12, 0), Vector3(w, 0.20, 0)]
	for i in dis.size() - 1:
		o.boru(xf * (dis[i] as Vector3), xf * (dis[i + 1] as Vector3), 0.019, cel, "parlak", 8)
	o.boru(xf * Vector3(-w, 0.20, 0), xf * Vector3(w, 0.20, 0), 0.015, cel, "parlak", 7)
	var n := int(en / 0.15)
	for i in range(1, n):
		var x := -w + en * i / n
		o.boru(xf * Vector3(x, 0.20, 0), xf * Vector3(x, h, 0), 0.0065, cel.darkened(0.08 * (i % 2)), "parlak", 5)
	for s: float in [-1.0, 1.0]:      # yassı demirden ayak: yerden kalkık ortası, iki ucu yerde
		var fx := s * (w - 0.18)
		o.boru(xf * Vector3(fx, 0.012, -0.30), xf * Vector3(fx, 0.10, 0), 0.012, cel, "parlak", 6)
		o.boru(xf * Vector3(fx, 0.012, 0.30), xf * Vector3(fx, 0.10, 0), 0.012, cel, "parlak", 6)
		o.boru(xf * Vector3(fx, 0.08, 0), xf * Vector3(fx, 0.22, 0), 0.014, cel, "parlak", 6)
	if levha:
		for yz: float in [1.0, -1.0]:
			o.kutu(xf * Transform3D(Basis(), Vector3(0, 0.72, yz * 0.026)), Vector3(0.96, 0.26, 0.006), 0.002, Color("e6e4de"))
			for k in 4:      # sağa bakan kırmızı oklar
				for u: float in [1.0, -1.0]:
					o.kutu(xf * Transform3D(Basis(Vector3.BACK, u * -0.75), Vector3(-0.34 + k * 0.23, 0.72 + u * 0.057, yz * 0.030)), Vector3(0.155, 0.062, 0.004), 0.001, Color("b32a20"))


# ---------------------------------------------------------------- eşya parçaları

static func _kova(o: Ofis, p: Vector3, r: float, h: float, renk: Color, kulp := true, tur := "parlak") -> void:
	o.torna(Transform3D(Basis(), p), [[0.0, 0.005], [r * 0.74, 0.0], [r, h], [r * 1.05, h + 0.008], [r * 0.97, h + 0.006], [r * 0.72, 0.02], [0.0, 0.02]], renk, 16, tur)
	if kulp:
		for i in 8:
			var a0 := PI * i / 8.0
			var a1 := PI * (i + 1) / 8.0
			o.boru(p + Vector3(cos(a0) * r, h + sin(a0) * r * 0.85, 0), p + Vector3(cos(a1) * r, h + sin(a1) * r * 0.85, 0), 0.004, Color("8d9298"), "parlak", 5)


static func _kangal(o: Ofis, xf: Transform3D, r: float, kal: float, renk: Color, tur_say := 3) -> void:
	if r >= 0.18:      # bahçe hortumu: tek parça, kat kat sarılmış, iki yerinden bağlı, ucunda pirinç başlık (iç içe on dört köşeli halkalardı)
		var n := 26
		var son := tur_say * 2 * n
		var yer := func(i: int) -> Vector3:
			var a := TAU * i / n
			var t := float(i) / n
			var rr := r - 0.004 - kal * 1.75 * absf(fposmod(t, 4.0) - 2.0) + 0.006 * sin(a * 3.0 + t * 2.1)
			return xf * Vector3(cos(a) * rr, sin(a) * rr, kal * 1.55 * (t * 0.5) + 0.004 * sin(a * 2.0 + t * 1.7))
		for i in son:
			o.boru(yer.call(i), yer.call(i + 1), kal, renk.darkened(0.06 * (i / n % 2)), "parlak", 7)
		var uc: Vector3 = yer.call(son)
		var yon := (uc - (yer.call(son - 1) as Vector3)).normalized()
		o.boru(uc, uc + yon * 0.045, kal * 1.35, Color("c49a48"), "metal", 10)
		o.boru(uc + yon * 0.045, uc + yon * 0.062, kal * 0.95, Color("b08a3c"), "metal", 10)
		var kat := kal * 1.55 * tur_say
		for a: float in [0.75, 3.7]:      # bağ
			var ic := r - kal * 4.8
			var dis := r + kal * 1.6
			var k: Array = []
			for q: Array in [[ic, -kal * 1.3], [dis, -kal * 1.3], [dis, kat + kal * 1.3], [ic, kat + kal * 1.3]]:
				k.append(xf * Vector3(cos(a) * float(q[0]), sin(a) * float(q[0]), q[1]))
			for j in 4:
				o.boru(k[j], k[(j + 1) % 4], 0.0035, Color("e8e4d8"), "mat", 5)
		return
	for t in tur_say:
		for i in 14:
			var a0 := TAU * i / 14.0
			var a1 := TAU * (i + 1) / 14.0
			var rr := r - 0.012 * t
			o.boru(xf * Vector3(cos(a0) * rr, sin(a0) * rr, kal * 1.7 * t), xf * Vector3(cos(a1) * rr, sin(a1) * rr, kal * 1.7 * t), kal, renk, "parlak", 6)


## Panoda asılı tek alet; xf: pano yüzü (+z dışarı), y yukarı
static func _alet(o: Ofis, xf: Transform3D, t: int, rng: RandomNumberGenerator) -> void:
	var sap: Color = [Color("a8743c"), Color("b8342c"), Color("d8a020"), Color("2f5fa8"), Color("c06a2c")][rng.randi() % 5]
	var cel := Color("a9afb6").darkened(rng.randf() * 0.2)
	match t:
		0:      # çekiç
			o.boru(xf * Vector3(0, -0.15, 0.02), xf * Vector3(0, 0.13, 0.02), 0.012, Color("b07c44"))
			o.kutu(xf * Transform3D(Basis(), Vector3(0.0, 0.14, 0.02)), Vector3(0.11, 0.030, 0.030), 0.006, cel, "parlak")
			o.kutu(xf * Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.065, 0.128, 0.02)), Vector3(0.05, 0.010, 0.026), 0.003, cel, "parlak")
		1:      # el testeresi
			o.kutu(xf * Transform3D(Basis(Vector3.BACK, -0.08), Vector3(0.04, -0.03, 0.012)), Vector3(0.34, 0.085, 0.003), 0.001, cel.lightened(0.2), "parlak")
			o.kutu(xf * Transform3D(Basis(Vector3.BACK, 0.25), Vector3(-0.17, 0.0, 0.016)), Vector3(0.085, 0.12, 0.022), 0.010, sap)
		2:      # ingiliz anahtarı takımı: küçükten büyüğe
			for k in 5:
				var b := 0.12 + k * 0.028
				var q := Vector3(-0.12 + k * 0.06, 0.12 - b * 0.5, 0.012)
				o.kutu(xf * Transform3D(Basis(), q), Vector3(0.012, b, 0.006), 0.002, cel, "parlak")
				o.torna(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), q + Vector3(0, b * 0.5, -0.005)), [[0.006, 0.0], [0.017, 0.0], [0.017, 0.010], [0.006, 0.010]], cel, 10, "parlak")
				o.kutu(xf * Transform3D(Basis(Vector3.BACK, 0.3), q + Vector3(0, -b * 0.5, 0)), Vector3(0.030, 0.026, 0.008), 0.003, cel, "parlak")
		3:      # pense
			for s: float in [-1.0, 1.0]:
				o.boru(xf * Vector3(s * 0.028, -0.11, 0.016), xf * Vector3(s * 0.006, 0.02, 0.016), 0.009, sap, "parlak", 6)
				o.boru(xf * Vector3(s * 0.006, 0.02, 0.016), xf * Vector3(-s * 0.004, 0.085, 0.016), 0.009, cel, "parlak", 6)
		4:      # tornavida dizisi
			for k in 6:
				var q := Vector3(-0.125 + k * 0.05, 0.06, 0.016)
				o.boru(xf * q, xf * (q + Vector3(0, 0.075, 0)), 0.011, [Color("b8342c"), Color("d8a020"), Color("2f5fa8")][k % 3], "parlak", 7)
				o.boru(xf * (q + Vector3(0, -0.07 - 0.012 * k, 0)), xf * q, 0.0035, cel, "parlak", 5)
		5:      # boya fırçaları
			for k in 4:
				var q := Vector3(-0.10 + k * 0.066, 0, 0.014)
				var e := 0.022 + 0.010 * k
				o.kutu(xf * Transform3D(Basis(), q + Vector3(0, 0.07, 0)), Vector3(0.018, 0.10, 0.012), 0.005, Color("c89a5c"))
				o.kutu(xf * Transform3D(Basis(), q + Vector3(0, 0.005, 0)), Vector3(e, 0.034, 0.014), 0.003, Color("b08a3c"), "parlak")
				o.kutu(xf * Transform3D(Basis(), q + Vector3(0, -0.045, 0)), Vector3(e, 0.070, 0.012), 0.004, Color("3a2c22") if k % 2 == 0 else Color("d8c8a0"))
		6:      # makas (budama)
			for s: float in [-1.0, 1.0]:
				o.boru(xf * Vector3(s * 0.045, -0.13, 0.014), xf * Vector3(0, 0.02, 0.014), 0.010, sap, "parlak", 6)
				o.kutu(xf * Transform3D(Basis(Vector3.BACK, s * 0.16), Vector3(-s * 0.010, 0.08, 0.014 + 0.003 * s)), Vector3(0.020, 0.13, 0.004), 0.001, cel, "parlak")
		7:      # mala
			o.kutu(xf * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0, -0.06, 0.012)), Vector3(0.10, 0.10, 0.003), 0.001, cel, "parlak")
			o.boru(xf * Vector3(0, 0.03, 0.02), xf * Vector3(0, 0.14, 0.02), 0.014, Color("b07c44"))
		8:      # küçük kangal (kablo, zincir)
			_kangal(o, xf * Transform3D(Basis(), Vector3(0, 0, 0.012)), 0.085, 0.006, [Color("c8322a"), Color("26282c"), Color("d8b030"), Color("3a7a4a")][rng.randi() % 4], 3)
		9:      # keser / balta
			o.boru(xf * Vector3(0, -0.20, 0.02), xf * Vector3(0, 0.13, 0.02), 0.013, Color("a8743c"))
			o.kutu(xf * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.045, 0.115, 0.02)), Vector3(0.11, 0.075, 0.014), 0.005, Color("8a2a24"), "parlak")
		10:      # su terazisi: sarı profil, üç hava kabarcığı
			o.kutu(xf * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0, 0.02, 0.014)), Vector3(0.34, 0.052, 0.020), 0.004, Color("d8a020"), "parlak")
			for k: float in [-0.13, 0.0, 0.13]:
				o.kutu(xf * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(k, 0.02 + k * 0.05, 0.0245)), Vector3(0.040, 0.020, 0.002), 0.001, Color("c8e86a"), "parlak")
		11:      # şerit metreler
			for k: float in [-0.085, 0.085]:
				var R := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(k, 0.03, 0.004))
				o.torna(R, [[0.0, 0.0], [0.040, 0.0], [0.045, 0.006], [0.045, 0.026], [0.040, 0.032], [0.0, 0.032]], sap if k < 0.0 else Color("d8a020"), 16, "parlak")
				o.torna(R * Transform3D(Basis(), Vector3(0, 0.032, 0)), [[0.0, 0.0], [0.024, 0.0], [0.022, 0.002], [0.0, 0.002]], Color("e8e6de"), 14)
				o.kutu(xf * Transform3D(Basis(), Vector3(k + 0.036, -0.055, 0.016)), Vector3(0.0015, 0.110, 0.016), 0.0004, Color("f0d84a"), "parlak")
		12:      # boya rulosu
			o.boru(xf * Vector3(0, -0.16, 0.018), xf * Vector3(0, -0.04, 0.018), 0.013, sap, "parlak", 9)
			o.boru(xf * Vector3(0, -0.04, 0.018), xf * Vector3(0, 0.02, 0.018), 0.004, cel, "metal", 6)
			o.boru(xf * Vector3(0, 0.02, 0.018), xf * Vector3(0.115, 0.05, 0.018), 0.004, cel, "metal", 6)
			o.boru(xf * Vector3(0.115, 0.05, 0.018), xf * Vector3(0.115, 0.11, 0.022), 0.004, cel, "metal", 6)
			o.boru(xf * Vector3(0.105, 0.11, 0.030), xf * Vector3(-0.095, 0.11, 0.030), 0.028, Color("e8e2d2"), "mat", 14)
		13:      # ayarlı anahtar (kurbağacık)
			o.kutu(xf * Transform3D(Basis(), Vector3(0, -0.05, 0.012)), Vector3(0.026, 0.23, 0.010), 0.004, cel, "metal")
			o.kutu(xf * Transform3D(Basis(Vector3.BACK, -0.26), Vector3(0.006, 0.085, 0.012)), Vector3(0.060, 0.050, 0.014), 0.008, cel, "metal")
			for k: float in [-0.022, 0.018]:
				o.kutu(xf * Transform3D(Basis(Vector3.BACK, -0.26), Vector3(k + 0.022, 0.122, 0.012)), Vector3(0.015, 0.046, 0.013), 0.004, cel, "metal")
			o.torna(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.148, 0.006)), [[0.005, 0.0], [0.013, 0.0], [0.013, 0.013], [0.005, 0.013]], cel.darkened(0.2), 12, "metal")
		14:      # marangoz gönyesi
			o.kutu(xf * Transform3D(Basis(), Vector3(-0.085, 0.0, 0.012)), Vector3(0.030, 0.24, 0.018), 0.004, Color("8a4a2a"))
			o.kutu(xf * Transform3D(Basis(), Vector3(0.045, 0.098, 0.010)), Vector3(0.235, 0.040, 0.0025), 0.0008, cel.lightened(0.15), "metal")
			for k in 11:
				o.kutu(xf * Transform3D(Basis(), Vector3(-0.055 + k * 0.020, 0.112, 0.0118)), Vector3(0.0012, 0.012 if k % 2 == 0 else 0.007, 0.0008), 0.0002, Color("26282c"))
		15:      # asma kilitler: büyükten küçüğe
			for k in 3:
				var w := 0.036 - k * 0.007
				var q := Vector3(-0.10 + k * 0.095, 0.02, 0.014)
				o.kutu(xf * Transform3D(Basis(), q - Vector3(0, w * 0.6, 0)), Vector3(w * 2.0, w * 1.7, 0.018), 0.005, Color("c49a48"), "metal")
				for a in 8:
					var a0 := PI * a / 8.0
					var a1 := PI * (a + 1) / 8.0
					o.boru(xf * (q + Vector3(cos(a0) * w * 0.68, w * 0.24 + sin(a0) * w * 0.95, 0)), xf * (q + Vector3(cos(a1) * w * 0.68, w * 0.24 + sin(a1) * w * 0.95, 0)), 0.0048, Color("c8ccd0"), "metal", 6)
				o.kutu(xf * Transform3D(Basis(), q + Vector3(0, -w * 0.85, 0.0095)), Vector3(0.004, 0.010, 0.0008), 0.0002, Color("1e1c1a"))
		16:      # demir testeresi: boru çerçeve, gergin ince lama
			o.boru(xf * Vector3(-0.13, 0.08, 0.016), xf * Vector3(0.15, 0.08, 0.016), 0.007, cel, "metal", 7)
			o.boru(xf * Vector3(0.15, 0.08, 0.016), xf * Vector3(0.15, -0.012, 0.016), 0.007, cel, "metal", 7)
			o.boru(xf * Vector3(-0.13, 0.08, 0.016), xf * Vector3(-0.13, -0.012, 0.016), 0.007, cel, "metal", 7)
			o.kutu(xf * Transform3D(Basis(), Vector3(0.01, -0.006, 0.016)), Vector3(0.28, 0.013, 0.0015), 0.0004, Color("3a3c42"), "metal")
			o.boru(xf * Vector3(-0.142, 0.055, 0.016), xf * Vector3(-0.160, -0.060, 0.016), 0.014, sap, "parlak", 9)
		17:      # ıskarpela takımı: ağaç sap, bilezik, yassı ağız
			for k in 4:
				var q := Vector3(-0.105 + k * 0.070, 0, 0.015)
				o.torna(xf * Transform3D(Basis(), q + Vector3(0, 0.020, 0)), [[0.0, 0.0], [0.008, 0.0], [0.011, 0.030], [0.013, 0.070], [0.010, 0.092], [0.0, 0.096]], Color("c08a48"), 10)
				o.torna(xf * Transform3D(Basis(), q + Vector3(0, 0.010, 0)), [[0.0075, 0.0], [0.0088, 0.002], [0.0088, 0.012], [0.0075, 0.014]], Color("c49a48"), 10, "metal")
				o.kutu(xf * Transform3D(Basis(), q + Vector3(0, -0.050, 0)), Vector3(0.008 + 0.005 * k, 0.125, 0.004), 0.001, cel, "metal")
	# fiyat kâğıdı
	o.kutu(xf * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1)), Vector3(0.0, -0.235, 0.004)), Vector3(0.07, 0.04, 0.002), 0.0005, Color("f2ead0") if rng.randf() < 0.7 else Color("f0c840"))


## Alet panosu: çerçeveli sunta, üstünde sıra sıra alet. x: duvar yüzü, yon: +1 sol duvar (içeri +x), −1 sağ
static func pano(o: Ofis, x: float, yon: float, z0: float, z1: float, y0: float, y1: float, rng: RandomNumberGenerator) -> void:
	var c := Vector3(x, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var B := Basis(Vector3.UP, PI * 0.5 * yon)
	o.kutu(Transform3D(B, c + Vector3(yon * 0.012, 0, 0)), Vector3(z1 - z0, y1 - y0, 0.018), 0.004, Color("8a6238"))
	for s: float in [-1.0, 1.0]:
		o.kutu(Transform3D(B, c + Vector3(yon * 0.022, s * (y1 - y0) * 0.5, 0)), Vector3(z1 - z0 + 0.05, 0.045, 0.030), 0.006, Color("5a3a20"))
		o.kutu(Transform3D(B, c + Vector3(yon * 0.022, 0, s * (z1 - z0) * 0.5)), Vector3(0.045, y1 - y0, 0.030), 0.006, Color("5a3a20"))
	var ny := int((y1 - y0) / 0.60)
	var nz := int((z1 - z0) / 0.44)
	# aynı panoda alet yinelenmesin: karışık sıra, her pano sırasının başka yerinden başlar (satırlar birbirinin eşiydi)
	const SIRA := [0, 12, 4, 15, 1, 8, 13, 5, 10, 6, 17, 9, 11, 2, 16, 7, 14, 3]
	var bas := absi(int(round(z0 * 5.0 + yon * 7.0))) % SIRA.size()
	for iy in ny:
		for iz in nz:
			var q := Vector3(x + yon * 0.022, y1 - (y1 - y0) * (iy + 0.5) / ny + 0.03, z0 + (z1 - z0) * (iz + 0.5) / nz)
			_alet(o, Transform3D(B.scaled(Vector3.ONE * 1.22), q), SIRA[(bas + iy * nz + iz) % SIRA.size()], rng)


## Yüksek raf: tavana yakın, üstünde boya tenekeleri
static func boya_rafi(o: Ofis, x: float, yon: float, z0: float, z1: float, y: float, rng: RandomNumberGenerator) -> void:
	o.kutu(Transform3D(Basis(), Vector3(x + yon * 0.17, y, (z0 + z1) * 0.5)), Vector3(0.32, 0.03, z1 - z0), 0.006, Color("7a5230"))
	var z := z0 + 0.4
	while z < z1:
		o.boru(Vector3(x, y - 0.24, z), Vector3(x + yon * 0.28, y - 0.015, z), 0.012, Color("3a3d42"), "parlak", 6)
		z += 1.3
	z = z0 + 0.16
	var rk := [Color("e8e4d8"), Color("c83a2c"), Color("2f66a8"), Color("e0b030"), Color("4a8a4a"), Color("d87a2a"), Color("7a4a8a")]
	while z < z1 - 0.12:
		var r := rng.randf_range(0.075, 0.115)
		var h := r * rng.randf_range(1.9, 2.3)
		if rng.randf() < 0.88:
			for kat in (2 if r < 0.095 and rng.randf() < 0.55 else 1):
				var p := Vector3(x + yon * 0.18, y + 0.016 + kat * (h + 0.004), z)
				var et: Color = rk[rng.randi() % 7]
				o.torna(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), [[0.0, 0.0], [r, 0.0], [r, h * 0.16]], Color("b9bdc2"), 14, "parlak")
				o.torna(Transform3D(Basis(), p), [[r * 1.004, h * 0.15], [r * 1.004, h * 0.84]], et, 14, "parlak")
				o.torna(Transform3D(Basis(), p), [[r, h * 0.84], [r, h * 0.97], [r * 1.05, h * 0.98], [r * 1.05, h], [r * 0.86, h], [r * 0.84, h * 0.97], [0.0, h * 0.97]], Color("c4c8cc"), 14, "parlak")
		z += r * 2.0 + rng.randf_range(0.02, 0.07)


## Tavandan sarkan mal: kova, leğen, süpürge, hortum, sepet, çaydanlık; reyon aralarında, baştan yüksekte
static func asili(o: Ofis, rng: RandomNumberGenerator) -> void:
	for x: float in [-5.4, -1.75, 1.75, 5.5]:
		o.boru(Vector3(x, 3.22, -14.6), Vector3(x, 3.22, -4.6), 0.016, Color("4a4d52"), "parlak", 6)
		var z := -14.2
		var i := rng.randi() % 7
		while z < -4.9:
			var u := rng.randf_range(0.04, 0.16)
			var p := Vector3(x + rng.randf_range(-0.05, 0.05), 3.20 - u, z)
			o.boru(Vector3(p.x, 3.22, z), p, 0.003, Color("c8b48c"), "mat", 4)
			match i % 7:
				0: _kova(o, p - Vector3(0, 0.3975, 0), 0.15, 0.27, [Color("c83a2c"), Color("2f66a8"), Color("e0b030")][rng.randi() % 3])
				1: _kangal(o, Transform3D(Basis(Vector3.UP, rng.randf() * 3.0), p - Vector3(0, 0.22, 0)), 0.21, 0.013, [Color("3f8a45"), Color("d8b030"), Color("b8342c")][rng.randi() % 3], 4)
				2:
					for k in 5:      # süpürge demeti (ters asılı)
						var d := Vector3(cos(k * 1.257), 0, sin(k * 1.257)) * 0.045
						o.boru(p + d * 0.3 - Vector3(0, 0.05, 0), p + d - Vector3(0, 0.30, 0), 0.030, Color("c8a052").darkened(0.07 * (k % 3)), "mat", 6)
						o.boru(p + d * 0.9 - Vector3(0, 0.30, 0), p + d * 2.1 - Vector3(0, 0.62, 0), 0.045, Color("d8b464").darkened(0.06 * (k % 3)), "mat", 6)
				3:
					var g := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), p - Vector3(0, 0.27, 0))
					o.torna(g, [[0.0, 0.0], [0.20, 0.0], [0.26, 0.10], [0.275, 0.105], [0.255, 0.10], [0.195, 0.012], [0.0, 0.012]], [Color("4a9ac0"), Color("d86a8a"), Color("6aa84a")][rng.randi() % 3], 20, "parlak")
				4:
					_kova(o, p - Vector3(0, 0.302, 0), 0.12, 0.20, Color("9aa0a6"))      # kulbun tepesi ipin ucunda (10 cm havadaydı)
					_kova(o, p - Vector3(0.0, 0.422, 0), 0.11, 0.20, Color("9aa0a6"), false)
				5:      # çaydanlık
					o.torna(Transform3D(Basis(), p - Vector3(0, 0.34, 0)), [[0.0, 0.0], [0.085, 0.0], [0.115, 0.05], [0.100, 0.115], [0.055, 0.145], [0.012, 0.150], [0.012, 0.172], [0.0, 0.175]], [Color("b8322a"), Color("2f66a8"), Color("c4c8cc")][rng.randi() % 3], 18, "parlak")
					o.boru(p + Vector3(0.09, -0.27, 0), p + Vector3(0.18, -0.20, 0), 0.014, Color("c4c8cc"), "parlak", 7)
					for k in 6:
						var a0 := PI * k / 6.0
						var a1 := PI * (k + 1) / 6.0
						o.boru(p + Vector3(cos(a0) * 0.10, -0.22 + sin(a0) * 0.20, 0), p + Vector3(cos(a1) * 0.10, -0.22 + sin(a1) * 0.20, 0), 0.007, Color("26282c"), "parlak", 5)
				6:      # file içinde toplar / hasır sepet
					for k in 6:
						o.torna(Transform3D(Basis(), p - Vector3(0, 0.36 - k * 0.030, 0)), [[0.115 + k * 0.012, 0.0], [0.128 + k * 0.012, 0.014], [0.120 + k * 0.012, 0.028]], Color("b88a4c").darkened(0.10 * (k % 2)), 18)
					o.boru(p + Vector3(-0.17, -0.18, 0), p, 0.006, Color("a87a40"), "mat", 5)
					o.boru(p + Vector3(0.17, -0.18, 0), p, 0.006, Color("a87a40"), "mat", 5)
			i += 1 + rng.randi() % 2
			z += rng.randf_range(0.55, 0.85)


## Tezgâhın müşteri yüzü (−x): çerçeve ve aynalar gerçek parça, kaplaması damarlı, kenarı aşınmış, dibi ayakkabı izli (tezgah_on.gdshader);
## üstünde bantla tutturulmuş anahtarcı afişi ve kancadan sarkan fiyat kartları. (Düz kahverengi levhalardı.)
static func _tezgah_onu(s: Node3D, c: Vector3) -> void:
	var f := Ofis.new()
	var DIK := Color(0.2, 0, 0)
	var YAT := Color(0.4, 0, 0)
	var AYNA := Color(0.6, 0, 0)
	f.kutu(Transform3D(Basis(), c + Vector3(0.004, 0.50, 0)), Vector3(0.932, 0.92, 3.14), 0.008, DIK)
	f.kutu(Transform3D(Basis(), c + Vector3(-0.012, 0.05, 0)), Vector3(0.92, 0.10, 3.12), 0.004, Color(0.8, 0, 0))
	f.kutu(Transform3D(Basis(), c + Vector3(-0.01, 1.00, 0)), Vector3(1.04, 0.055, 3.26), 0.018, YAT)      # tabla ve altındaki silme de aynı ağaç
	f.kutu(Transform3D(Basis(), c + Vector3(0, 1.080, 0)), Vector3(1.08, 0.050, 3.30), 0.016, Color(0.45, 0, 0))
	f.kutu(Transform3D(Basis(), c + Vector3(-0.472, 0.898, 0)), Vector3(0.026, 0.112, 3.14), 0.005, YAT)
	f.kutu(Transform3D(Basis(), c + Vector3(-0.472, 0.150, 0)), Vector3(0.026, 0.100, 3.14), 0.005, YAT)
	for k in 8:
		f.kutu(Transform3D(Basis(), c + Vector3(-0.4715, 0.521, clampf(-1.54 + k * 0.44, -1.5275, 1.5275))), Vector3(0.0255, 0.642, 0.085), 0.005, DIK)
	for k in 7:
		var z := -1.32 + k * 0.44
		f.kutu(Transform3D(Basis(), c + Vector3(-0.468, 0.521, z)), Vector3(0.022, 0.560, 0.272), 0.010, AYNA)      # kabarık ayna
		for e: float in [-1.0, 1.0]:      # çevresinde yarım yuvarlak çıta
			f.boru(c + Vector3(-0.468, 0.206, z + e * 0.171), c + Vector3(-0.468, 0.836, z + e * 0.171), 0.0070, DIK, "mat", 8)
			f.boru(c + Vector3(-0.468, 0.521 + e * 0.315, z - 0.171), c + Vector3(-0.468, 0.521 + e * 0.315, z + 0.171), 0.0070, YAT, "mat", 8)
	var on := Node3D.new()
	on.name = "TezgahOnu"
	s.add_child(on)
	f.kur(on)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/tezgah_on.gdshader")
	m.set_shader_parameter("doku", Dressing.siva_doku())
	m.set_shader_parameter("to_kok", (s.global_transform * c) if s.is_inside_tree() else c)
	for mi: MeshInstance3D in on.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
	# Afiş: köşesi kıvrık, dört yanı bantlı
	var o := Ofis.new()
	var ab := Basis(Vector3.RIGHT, 0.030)
	var ap := c + Vector3(-0.4825, 0.545, -0.88)
	o.kutu(Transform3D(ab, ap), Vector3(0.0016, 0.40, 0.285), 0.0006, Color("f1e7c8"))
	o.kutu(Transform3D(ab, ap + ab * Vector3(-0.0012, 0.135, 0)), Vector3(0.0010, 0.105, 0.265), 0.0004, Color("b3261e"))
	o.kutu(Transform3D(ab, ap + ab * Vector3(-0.0012, -0.176, 0)), Vector3(0.0010, 0.022, 0.265), 0.0004, Color("1f3c6e"))
	for y: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			o.kutu(Transform3D(ab * Basis(Vector3.RIGHT, 0.78 * y * z), ap + ab * Vector3(-0.0016, y * 0.197, z * 0.139)), Vector3(0.0008, 0.030, 0.062), 0.0003, Color("d9c58a"), "parlak")
	var hal := Color("23211f")      # anahtar resmi
	for i in 14:
		var a0 := TAU * i / 14.0
		var a1 := TAU * (i + 1) / 14.0
		o.boru(ap + ab * Vector3(-0.0022, 0.012 + sin(a0) * 0.034, -0.062 + cos(a0) * 0.034), ap + ab * Vector3(-0.0022, 0.012 + sin(a1) * 0.034, -0.062 + cos(a1) * 0.034), 0.0052, hal, "mat", 5)
	o.boru(ap + ab * Vector3(-0.0022, 0.012, -0.028), ap + ab * Vector3(-0.0022, 0.012, 0.098), 0.0052, hal, "mat", 5)
	for z: float in [0.058, 0.074, 0.092]:
		o.boru(ap + ab * Vector3(-0.0022, 0.012, z), ap + ab * Vector3(-0.0022, -0.016, z), 0.0048, hal, "mat", 5)
	# Fiyat kartları: üst kayıta çakılı çividen ipiyle sarkar
	var kart := [["DÜBEL 100'LÜ", "45 TL", 0.00, "f3d64a"], ["KOLİ BANDI", "60 TL", 0.44, "f4efe0"], ["SİLİKON", "110 TL", 0.88, "f3d64a"], ["AMPUL", "35 TL", -0.44, "f4efe0"]]
	for k in kart.size():
		var q: Array = kart[k]
		var kp := c + Vector3(-0.4905, 0.768 - 0.012 * (k % 2), float(q[2]) + 0.012 * (k % 3))
		var kb := Basis(Vector3.RIGHT, [0.05, -0.07, 0.03, -0.04][k])
		var civi := kp + Vector3(0.002, 0.112, 0)
		o.boru(civi + Vector3(0.010, 0, 0), civi - Vector3(0.006, 0, 0), 0.0030, Color("9a9ea4"), "parlak", 6)
		for z: float in [-1.0, 1.0]:
			o.boru(civi - Vector3(0.003, 0, 0), kp + kb * Vector3(0, 0.040, z * 0.050), 0.0011, Color("e6dfcc"), "mat", 4)
		o.kutu(Transform3D(kb, kp), Vector3(0.0022, 0.092, 0.145), 0.0008, Color(String(q[3])))
		for t: Array in [[q[0], 0.024, 22, "26221e", 0.128], [q[1], -0.016, 44, "a81f18", 0.120]]:
			var l := Props.label(s, t[0], kp + kb * Vector3(-0.0022, t[1], 0), t[2], Color(String(t[3])), Vector3(0, -90, 0), t[4])
			l.double_sided = false
			l.outline_size = 0
	o.kur(s)
	for t: Array in [["ANAHTAR", 0.150, 40, "fbf3dc", 0.235], ["YAPILIR", 0.112, 30, "fbf3dc", 0.180], ["ev · dükkân · asma kilit", -0.062, 16, "2a2622", 0.230], ["5 DAKİKADA HAZIR", -0.110, 22, "1f3c6e", 0.225]]:
		var l := Props.label(s, t[0], ap + ab * Vector3(-0.0032, t[1], 0), t[2], Color(String(t[3])), Vector3(0, -90, 0), t[4])
		l.rotation = (Basis(Vector3.RIGHT, 0.030) * Basis(Vector3.UP, -PI * 0.5)).get_euler()
		l.double_sided = false
		l.outline_size = 0


## Tezgâh: çakma lambrili ahşap ön, camlı üst göz, üstünde kırk yılın eşyası
static func tezgah(s: Node3D, o: Ofis, c: Vector3, rng: RandomNumberGenerator) -> void:
	_tezgah_onu(s, c)
	var y := c.y + 1.106
	_yazarkasa(o, Transform3D(Basis(Vector3.UP, 0.36), Vector3(c.x + 0.10, y, c.z - 0.95)), Vector3(c.x - 0.10, y, c.z - 1.16))
	# ince belli çay, tabağı
	Ofis.new()
	o.cay(Vector3(c.x - 0.14, y, c.z + 0.30))
	# veresiye defteri Cemil'in önünde durur, kendi düğümüdür (veresiye.gd; hardware_store kurar): müşterinin önünde açık duruyordu
	for t in 16:
		rng.randf()      # sıra bozulmasın: öbür eşya yerinde kalır
	# terazi yerine çift kefeli çivi terazisi
	var T := Vector3(c.x + 0.24, y, c.z + 1.18)
	o.torna(Transform3D(Basis(), T), [[0.0, 0.0], [0.10, 0.0], [0.095, 0.02], [0.018, 0.035], [0.013, 0.30], [0.020, 0.31], [0.0, 0.325]], Color("b08a3c"), 16, "parlak")
	o.boru(T + Vector3(0, 0.285, -0.19), T + Vector3(0, 0.30, 0.19), 0.006, Color("c49a48"), "parlak", 6)
	for t: float in [-1.0, 1.0]:
		var k2 := T + Vector3(0, 0.2925 + t * 0.0075, t * 0.19)
		for q in 3:
			var a := TAU * q / 3.0
			o.boru(k2, k2 + Vector3(cos(a) * 0.075, -0.17, sin(a) * 0.075), 0.0016, Color("c49a48"), "parlak", 4)
		o.torna(Transform3D(Basis(), k2 + Vector3(0, -0.195, 0)), [[0.0, 0.0], [0.05, 0.004], [0.080, 0.025], [0.076, 0.026], [0.048, 0.008], [0.0, 0.005]], Color("c49a48"), 16, "parlak")
	# vida kavanozları
	for k in 5:
		var q := Vector3(c.x + 0.12 + 0.02 * (k % 2), y, c.z - 0.615 + k * 0.106)
		o.torna(Transform3D(Basis(), q), [[0.0, 0.004], [0.044, 0.004], [0.044, 0.07 + 0.008 * (k % 3)], [0.0, 0.075]], [Color("9a9ea4"), Color("b08a3c"), Color("6a5a48"), Color("a8aeb4"), Color("c49a48")][k], 12)
		o.torna(Transform3D(Basis(), q), [[0.050, 0.0], [0.050, 0.105], [0.042, 0.118]], Color(0.85, 0.95, 1.0, 0.20), 14, "cam")
		o.torna(Transform3D(Basis(), q + Vector3(0, 0.117, 0)), [[0.045, 0.0], [0.047, 0.002], [0.047, 0.020], [0.0, 0.022]], [Color("b8342c"), Color("2f66a8"), Color("d8a020")][k % 3], 14, "parlak")
	# masa lambası: sıcak ışık adası
	var L := Vector3(c.x + 0.30, y, c.z + 0.66)
	o.torna(Transform3D(Basis(), L), [[0.0, 0.0], [0.075, 0.0], [0.070, 0.016], [0.012, 0.024]], Color("1f4a38"), 16, "parlak")
	o.boru(L + Vector3(0, 0.02, 0), L + Vector3(0, 0.30, 0), 0.008, Color("b08a3c"), "parlak", 8)
	o.boru(L + Vector3(0, 0.30, 0), L + Vector3(-0.16, 0.37, 0), 0.008, Color("b08a3c"), "parlak", 8)
	o.torna(Transform3D(Basis(), L + Vector3(-0.16, 0.265, 0)), [[0.105, 0.0], [0.098, 0.04], [0.050, 0.085], [0.020, 0.105], [0.0, 0.108]], Color("1f4a38"), 18, "parlak")
	o.torna(Transform3D(Basis(), L + Vector3(-0.16, 0.262, 0)), [[0.0, 0.0], [0.030, 0.012], [0.034, 0.035], [0.0, 0.05]], Color("fff0c8"), 12, "parlak")
	var il := OmniLight3D.new()
	il.position = L + Vector3(-0.20, 0.42, 0)
	il.light_color = Color("ffc680")
	il.light_energy = 1.5
	il.omni_range = 3.6
	il.omni_attenuation = 1.2
	s.add_child(il)
	# Cemil'in arkası (sağ duvar): çekmeceli vida dolabı ve anahtar tahtası
	var W := HW - 0.16
	o.kutu(Transform3D(Basis(), Vector3(W - 0.10, 0.62, c.z)), Vector3(0.20, 1.24, 3.0), 0.008, Color("5a3a20"))
	for iy in 8:
		for iz in 17:
			var q := Vector3(W - 0.205, 0.11 + iy * 0.146, c.z - 1.40 + iz * 0.175)
			o.kutu(Transform3D(Basis(), q), Vector3(0.018, 0.130, 0.160), 0.005, Color("8a5c34").darkened(0.10 * rng.randf()))
			o.kutu(Transform3D(Basis(), q + Vector3(-0.010, 0.026, 0)), Vector3(0.003, 0.034, 0.075), 0.001, Color("efe6cc"))
			o.torna(Transform3D(Basis(Vector3.BACK, PI * 0.5), q + Vector3(-0.008, -0.026, 0)), [[0.006, 0.0], [0.006, 0.010], [0.013, 0.016], [0.0, 0.022]], Color("c49a48"), 8, "parlak")
	o.kutu(Transform3D(Basis(), Vector3(W - 0.11, 1.26, c.z)), Vector3(0.24, 0.035, 3.08), 0.008, Color("7a4c2a"))
	_anahtar_tahtasi(o, W, c.z, rng)


## Döküm kömür sobası: ayaklar, kaburgalı gövde, mandallı kapak, küllük ızgarası, halkalı ocak üstü, bilezikli boru ve dirsek
static func _soba(o: Ofis, p: Vector3) -> void:
	var dk := Color("2a2a2c")
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		o.boru(p + Vector3(cos(a) * 0.17, 0.10, sin(a) * 0.17), p + Vector3(cos(a) * 0.23, 0.0, sin(a) * 0.23), 0.016, dk, "mat", 7)
	o.torna(Transform3D(Basis(), p), [[0.0, 0.080], [0.215, 0.080], [0.245, 0.092], [0.245, 0.112], [0.215, 0.126], [0.205, 0.150], [0.214, 0.300], [0.214, 0.440], [0.204, 0.560], [0.212, 0.578], [0.250, 0.588], [0.252, 0.606], [0.240, 0.616], [0.0, 0.618]], dk, 32, "mat")
	for k in 26:      # döküm kaburgalar (kapağın olduğu yüz boş)
		var a := TAU * k / 26.0
		if absf(angle_difference(a, -2.2)) < 0.55:
			continue
		o.boru(p + Vector3(cos(a) * 0.206, 0.155, sin(a) * 0.206), p + Vector3(cos(a) * 0.207, 0.555, sin(a) * 0.207), 0.0105, dk.lightened(0.03), "mat", 5)
	for y: float in [0.300, 0.440]:
		o.torna(Transform3D(Basis(), p + Vector3(0, y, 0)), [[0.212, -0.012], [0.224, -0.008], [0.224, 0.008], [0.212, 0.012]], Color("3a3a3c"), 32, "parlak")
	for q: Array in [[0.150, 0.6215], [0.090, 0.6235]]:      # ocak halkaları
		o.torna(Transform3D(Basis(), p + Vector3(0, float(q[1]) - 0.005, 0)), [[float(q[0]) + 0.004, 0.0], [float(q[0]), 0.005], [0.0, 0.006]], Color("343436"), 28, "mat")
	# kapak dükkânın içine bakar: menteşe, mandal, üç delikli hava sürgüsü, altında küllük
	var F := Transform3D(Basis(Vector3.UP, PI * 0.5 + 2.2), p) * Transform3D(Basis(), Vector3(0, 0, 0.206))
	o.kutu(F * Transform3D(Basis(), Vector3(0, 0.375, 0.006)), Vector3(0.210, 0.210, 0.034), 0.014, Color("343436"), "mat")
	o.kutu(F * Transform3D(Basis(), Vector3(0, 0.375, 0.025)), Vector3(0.165, 0.165, 0.012), 0.010, Color("3e3e41"), "parlak")
	for k in 5:
		o.kutu(F * Transform3D(Basis(), Vector3(-0.052 + k * 0.026, 0.395, 0.0305)), Vector3(0.011, 0.072, 0.004), 0.002, [Color("d8641c"), Color("f08a2a"), Color("ffb04a"), Color("f08a2a"), Color("d8641c")][k], "parlak")      # mika camın ardında kor
	for t: float in [-0.065, 0.065]:
		o.boru(F * Vector3(-0.112, 0.375 + t - 0.018, 0.018), F * Vector3(-0.112, 0.375 + t + 0.018, 0.018), 0.009, Color("4a4a4d"), "metal", 8)
	o.boru(F * Vector3(0.096, 0.345, 0.030), F * Vector3(0.096, 0.345, 0.052), 0.006, Color("9aa0a4"), "metal", 7)
	o.boru(F * Vector3(0.096, 0.315, 0.052), F * Vector3(0.096, 0.375, 0.052), 0.008, Color("9aa0a4"), "metal", 8)
	o.kutu(F * Transform3D(Basis(), Vector3(0, 0.200, 0.008)), Vector3(0.200, 0.080, 0.030), 0.010, Color("343436"), "mat")
	for k in 7:
		o.kutu(F * Transform3D(Basis(), Vector3(-0.066 + k * 0.022, 0.200, 0.0235)), Vector3(0.010, 0.046, 0.003), 0.001, Color("0c0b0b"))
	# boru: bilezikli ekler, perçin, dirsekle duvara
	var bo := Color("55585c")
	o.boru(p + Vector3(0, 0.60, 0.10), p + Vector3(0, 1.95, 0.10), 0.058, bo, "metal", 18)
	for y: float in [0.625, 1.05, 1.52, 1.93]:
		o.torna(Transform3D(Basis(), p + Vector3(0, y, 0.10)), [[0.058, -0.014], [0.064, -0.010], [0.064, 0.010], [0.058, 0.014]], bo.darkened(0.18), 18, "metal")
	for k in 5:      # dirsek: sağ duvara döner, duvarda rozet
		var a0 := PI * 0.5 * k / 5.0
		var a1 := PI * 0.5 * (k + 1) / 5.0
		o.boru(p + Vector3(0.10 - 0.10 * cos(a0), 1.95 + 0.10 * sin(a0), 0.10), p + Vector3(0.10 - 0.10 * cos(a1), 1.95 + 0.10 * sin(a1), 0.10), 0.058, bo, "metal", 18)
	o.boru(p + Vector3(0.09, 2.05, 0.10), Vector3(HW - 0.14, p.y + 2.05, p.z + 0.10), 0.058, bo, "metal", 18)
	o.torna(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(HW - 0.15, p.y + 2.05, p.z + 0.10)), [[0.0, 0.0], [0.110, 0.0], [0.106, 0.010], [0.060, 0.022], [0.0, 0.022]], bo.lightened(0.10), 22, "metal")
	# üstünde çaydanlık, yanında kömür kovası ve maşa
	o.torna(Transform3D(Basis(), p + Vector3(-0.02, 0.626, -0.05)), [[0.0, 0.0], [0.080, 0.0], [0.092, 0.020], [0.092, 0.062], [0.066, 0.092], [0.030, 0.098], [0.030, 0.106], [0.010, 0.112], [0.010, 0.124], [0.0, 0.126]], Color("b4b8be"), 22, "metal")
	o.boru(p + Vector3(-0.10, 0.665, -0.05), p + Vector3(-0.165, 0.715, -0.05), 0.011, Color("b4b8be"), "metal", 8)
	for k in 6:
		var a0 := lerpf(-1.1, 1.1, k / 6.0)
		var a1 := lerpf(-1.1, 1.1, (k + 1) / 6.0)
		o.boru(p + Vector3(0.068 + 0.045 * cos(a0), 0.680 + 0.040 * sin(a0), -0.05), p + Vector3(0.068 + 0.045 * cos(a1), 0.680 + 0.040 * sin(a1), -0.05), 0.0055, Color("1f1f21"), "mat", 6)


## Yazar kasa (1990'ların elektronik kasası): para çekmecesi, eğimli tuş takımı, dik ekran, fişi sarkan yazıcı, kilit; müşteri göstergesi
## ayrı direkte. X: tezgâhta yeri, önü (tuşlar) +z. (Üst üste üç bej kutuydu.)
static func _yazarkasa(o: Ofis, X: Transform3D, direk: Vector3) -> void:
	var bej := Color("cdc5b0")
	var koyu := Color("26282b")
	var k := func(p: Vector3, s: Vector3, r: float, renk: Color, tur := "mat", ex := 0.0) -> void:
		o.kutu(X * Transform3D(Basis(Vector3.RIGHT, ex), p), s, r, renk, tur)
	o.golge(X.origin - Vector3(0, 0.0045, 0), rad_to_deg(X.basis.get_euler().y), 0.42, 0.44, 0.5, 0.05)
	for a: float in [-0.17, 0.17]:
		for b: float in [-0.18, 0.18]:
			k.call(Vector3(a, 0.004, b), Vector3(0.04, 0.010, 0.04), 0.003, koyu)
	# para çekmecesi: gövde, koyu aralık, ön yüz, tutamak oyuğu, kilit
	k.call(Vector3(0, 0.058, 0), Vector3(0.42, 0.098, 0.44), 0.010, bej.darkened(0.10))
	k.call(Vector3(0, 0.058, 0.2175), Vector3(0.402, 0.082, 0.008), 0.002, koyu)
	k.call(Vector3(0, 0.058, 0.2245), Vector3(0.392, 0.072, 0.014), 0.005, bej.darkened(0.04))
	k.call(Vector3(-0.05, 0.082, 0.2310), Vector3(0.15, 0.012, 0.004), 0.0015, koyu)
	o.torna(X * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.13, 0.058, 0.2310)), [[0.0125, 0.0], [0.0125, 0.0035], [0.0095, 0.005], [0.0, 0.005]], Color("c2c6ca"), 16, "metal")
	k.call(Vector3(0.13, 0.058, 0.2362), Vector3(0.0022, 0.011, 0.0012), 0.0004, koyu)
	# üst gövde: arkada yüksek kısım, önde eğimli tuş yatağı
	k.call(Vector3(0, 0.1115, 0.005), Vector3(0.388, 0.012, 0.402), 0.003, koyu)
	k.call(Vector3(0, 0.170, -0.120), Vector3(0.392, 0.118, 0.178), 0.018, bej)
	k.call(Vector3(0, 0.143, 0.075), Vector3(0.392, 0.062, 0.262), 0.012, bej, "mat", 0.27)
	k.call(Vector3(-0.020, 0.1735, 0.075), Vector3(0.330, 0.006, 0.226), 0.003, koyu.lightened(0.10), "mat", 0.27)
	var D := X * Transform3D(Basis(Vector3.RIGHT, 0.27), Vector3(-0.020, 0.1770, 0.075))
	for r in 5:
		for t in 8:
			if t == 7 and r == 3:
				continue      # nakit tuşu iki sıra boyunda
			var renk := Color("ece7d8")
			if t < 2:
				renk = Color("8f979d")
			elif t == 5 or t == 6:
				renk = [Color("3c6ea6"), Color("4d8a58"), Color("c98a2c"), Color("3c6ea6"), Color("4d8a58")][r]
			elif t == 7:
				renk = Color("b23a30") if r == 4 else Color("8f979d")
			var iki := t == 7 and r == 4
			o.kutu(D * Transform3D(Basis(), Vector3(-0.1400 + t * 0.0400, 0.0085, -0.0880 + r * 0.0440 - (0.022 if iki else 0.0))), Vector3(0.0325, 0.0170, 0.0790 if iki else 0.0350), 0.0045, renk, "parlak")
			if t > 1 and t < 5:      # rakamlar: tuş üstünde koyu işaret
				o.kutu(D * Transform3D(Basis(), Vector3(-0.1400 + t * 0.0400, 0.0172, -0.0880 + r * 0.0440)), Vector3(0.0032 + 0.0050 * float((r + t) % 2), 0.0008, 0.0130), 0.0003, koyu)
	o.torna(X * Transform3D(Basis(Vector3.RIGHT, 0.27), Vector3(0.171, 0.1660, 0.060)), [[0.016, 0.0], [0.016, 0.010], [0.010, 0.012], [0.0, 0.012]], Color("c2c6ca"), 16, "metal")      # görev kilidi ve anahtarı
	k.call(Vector3(0.171, 0.188, 0.064), Vector3(0.0030, 0.030, 0.016), 0.001, Color("b8bcc2"), "metal", 0.27)
	# kasiyer ekranı: arkaya yatık başlık, koyu cam, yanan rakam kuşağı
	k.call(Vector3(0.060, 0.246, -0.085), Vector3(0.250, 0.078, 0.050), 0.014, bej, "mat", -0.42)
	k.call(Vector3(0.060, 0.2565, -0.0615), Vector3(0.216, 0.050, 0.006), 0.003, Color("101614"), "parlak", -0.42)
	for q in 6:      # 0.00 biçimli yedi parçalı rakamlar
		if q == 3:
			continue
		var x := 0.132 - q * 0.0270
		for w: Array in [[0.0, 0.0125, 0.0105, 0.0024], [0.0, -0.0125, 0.0105, 0.0024], [0.0058, 0.0062, 0.0024, 0.0110], [-0.0058, 0.0062, 0.0024, 0.0110], [0.0058, -0.0062, 0.0024, 0.0110], [-0.0058, -0.0062, 0.0024, 0.0110]]:
			o.kutu(X * Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0.060, 0.2565, -0.0615)) * Transform3D(Basis(), Vector3(x - 0.060 + float(w[0]) - 0.012, w[1], 0.0034)), Vector3(w[2], w[3], 0.0008), 0.0003, Color("a8ffd8"), "parlak")
	# fiş yazıcısı: kapak, kesici ağız, kıvrılıp arkaya düşen fiş
	k.call(Vector3(-0.125, 0.236, -0.120), Vector3(0.110, 0.026, 0.130), 0.008, bej.darkened(0.06))
	k.call(Vector3(-0.125, 0.2500, -0.088), Vector3(0.080, 0.004, 0.012), 0.001, koyu)
	var fis := [Vector3(-0.125, 0.246, -0.088), Vector3(-0.125, 0.290, -0.092), Vector3(-0.125, 0.325, -0.108), Vector3(-0.125, 0.342, -0.136), Vector3(-0.125, 0.338, -0.166), Vector3(-0.125, 0.316, -0.186)]
	for q in fis.size() - 1:
		var a: Vector3 = fis[q]
		var b: Vector3 = fis[q + 1]
		var y := (b - a).normalized()
		o.kutu(X * Transform3D(Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y)), (a + b) * 0.5), Vector3(0.058, a.distance_to(b) + 0.0015, 0.0008), 0.0003, Color("f4f1e8"))
		for w in 3:
			o.kutu(X * Transform3D(Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y)), a.lerp(b, 0.2 + w * 0.3)), Vector3(0.036 + 0.010 * float((q + w) % 2), 0.0020, 0.0014), 0.0002, Color("5a5c66"))
	for s: float in [-1.0, 1.0]:      # yanlarda hava yarıkları
		for q in 6:
			k.call(Vector3(s * 0.1962, 0.150 + q * 0.0105, -0.125), Vector3(0.0020, 0.0040, 0.100), 0.0008, koyu)
	# müşteri göstergesi: tezgâha basan direk, iki yana bakan yeşil kutu (yanan yüzü HardwareStore'da)
	o.torna(Transform3D(Basis(), direk), [[0.0, 0.0], [0.052, 0.0], [0.050, 0.010], [0.016, 0.018], [0.013, 0.022], [0.013, 0.250], [0.0, 0.252]], koyu, 18, "mat")
	o.kutu(Transform3D(Basis(), direk + Vector3(0, 0.285, 0)), Vector3(0.046, 0.082, 0.250), 0.010, koyu, "mat")
	o.boru(direk + Vector3(0.03, 0.006, 0.0), Vector3(X.origin.x, direk.y + 0.006, X.origin.z - 0.12), 0.004, koyu, "mat", 5)


## Anahtarcının tahtası: çerçeveli boyalı levha, her sırada kanca; ham anahtarlar kalın, üç ayrı baş ve iki boyda, duvara gölgesi düşer
static func _anahtar_tahtasi(o: Ofis, W: float, cz: float, rng: RandomNumberGenerator) -> void:
	var yz := W - 0.024      # levhanın yüzü (−x'e bakar)
	o.kutu(Transform3D(Basis(), Vector3(W - 0.012, 2.00, cz)), Vector3(0.022, 1.10, 2.5), 0.004, Color("74302a"))
	for t: float in [-1.0, 1.0]:
		o.kutu(Transform3D(Basis(), Vector3(W - 0.024, 2.00 + t * 0.565, cz)), Vector3(0.050, 0.055, 2.61), 0.010, Color("6a4426"))
		o.kutu(Transform3D(Basis(), Vector3(W - 0.024, 2.00, cz + t * 1.275)), Vector3(0.048, 1.12, 0.055), 0.010, Color("6a4426"))
	var B0 := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))      # yerel +y duvardan dışarı, +z aşağı
	for iy in 6:
		var y := 2.455 - iy * 0.168
		o.kutu(Transform3D(Basis(), Vector3(yz - 0.0035, y + 0.018, cz)), Vector3(0.007, 0.016, 2.40), 0.002, Color("8a5c34"))      # kanca çıtası
		var tur := rng.randi() % 3
		for iz in 19:
			var q := Vector3(yz, y + 0.018, cz - 1.14 + iz * 0.1267 + rng.randf_range(-0.004, 0.004))
			o.boru(q, q + Vector3(-0.034, 0.004, 0), 0.0024, Color("8d9196"), "metal", 5)
			o.boru(q + Vector3(-0.034, 0.003, 0), q + Vector3(-0.036, 0.014, 0), 0.0024, Color("8d9196"), "metal", 5)
			if rng.randf() < 0.16:
				continue
			if rng.randf() < 0.22:
				tur = rng.randi() % 3
			var mt: Color = [Color("c49a48"), Color("b4b8be"), Color("a9adb3"), Color("b0823e"), Color("8f7a58")][rng.randi() % 5]
			var kk := rng.randf_range(0.92, 1.12) * (1.28 if tur == 2 else 1.0)
			for ust in 1 + int(rng.randf() < 0.45):      # aynı kancada bir ya da iki anahtar
				var K := Transform3D(Basis(Vector3.LEFT, rng.randf_range(-0.13, 0.13) + 0.16 * ust) * B0 * Basis.from_scale(Vector3.ONE * kk), q + Vector3(-0.014 - 0.009 * ust, 0.007, 0))
				if ust == 0:
					o.golge_x(Transform3D(B0, Vector3(yz - 0.0012, q.y - 0.046 * kk, q.z + 0.012)), 0.016 * kk, 0.066 * kk, 0.42, 0.014)
				match tur:
					0:      # yuvarlak baş, ortası delik
						o.torna(K * Transform3D(Basis(), Vector3(0, 0, 0.010)), [[0.0055, 0.0], [0.0155, 0.0], [0.0165, 0.0012], [0.0165, 0.0032], [0.0155, 0.0044], [0.0055, 0.0044], [0.0055, 0.0]], mt, 14, "metal")
					1:      # üç loblu baş
						for w: Vector2 in [Vector2(-0.0095, 0.013), Vector2(0.0095, 0.013), Vector2(0, 0.024)]:
							o.torna(K * Transform3D(Basis(), Vector3(w.x, 0, w.y - 0.003)), [[0.0, 0.0], [0.0092, 0.0], [0.0098, 0.0010], [0.0098, 0.0034], [0.0092, 0.0044], [0.0, 0.0044]], mt, 10, "metal")
					_:      # eski kapı anahtarı: halka baş, yuvarlak sap, dil
						for w in 10:
							var a0 := TAU * w / 10.0
							var a1 := TAU * (w + 1) / 10.0
							o.boru(K * Vector3(cos(a0) * 0.012, 0.003, 0.010 + sin(a0) * 0.014), K * Vector3(cos(a1) * 0.012, 0.003, 0.010 + sin(a1) * 0.014), 0.0024, mt, "metal", 5)
						o.boru(K * Vector3(0, 0.003, 0.024), K * Vector3(0, 0.003, 0.074), 0.0030, mt, "metal", 7)
						o.kutu(K * Transform3D(Basis(), Vector3(0.0075, 0.003, 0.066)), Vector3(0.012, 0.0030, 0.011), 0.0006, mt, "metal")
				if tur < 2:      # kanallı düz dil ve dişler
					o.kutu(K * Transform3D(Basis(), Vector3(0, 0.0022, 0.045)), Vector3(0.0085, 0.0030, 0.044), 0.0008, mt, "metal")
					for w in 3:
						o.boru(K * Vector3(0.003, 0.0022, 0.038 + w * 0.0105), K * Vector3(0.0062 + 0.0014 * (w % 2), 0.0022, 0.038 + w * 0.0105), 0.0022, mt, "metal", 4)


## Duvar süsü: esnaf belgesi, takvim, afişler, saat, naylon poşetlik; arka duvarda dolu raf ve boru sepeti
static func duvarlar(s: Node3D, o: Ofis, rng: RandomNumberGenerator) -> void:
	var L := -HW + 0.155
	var B := Basis(Vector3.UP, PI * 0.5)
	pano(o, L, 1.0, -4.05, -1.25, 1.32, 2.50, rng)
	# arka duvar rafı: gondolun tek yüzü, duvara dayalı
	var a := Ofis.new()
	for k in KAT.size():
		var y: float = KAT[k]
		a.kutu(Transform3D(Basis(), Vector3(0.255, y - 0.012, 0)), Vector3(0.47, 0.024, 3.2), 0.004, Color("8e9496"))
		a.kutu(Transform3D(Basis(Vector3.BACK, 0.18), Vector3(0.492, y - 0.014, 0)), Vector3(0.012, 0.046, 3.2), 0.003, Color("d8d4c6"), "parlak")
		for i in 3:
			_goz(a, 1.0, y, -1.55 + i * 1.06, -1.55 + i * 1.06 + 0.98, k, rng)
	for i in 4:
		for d: float in [0.02, 0.47]:
			a.kutu(Transform3D(Basis(), Vector3(d, 0.98, -1.58 + i * 1.053)), Vector3(0.035, 1.92, 0.035), 0.006, Color("9a3026"), "parlak")
	a.kutu(Transform3D(Basis(), Vector3(0.25, 1.945, 0)), Vector3(0.50, 0.03, 3.24), 0.006, Color("8e9496"))
	for k in 5:      # rafın üstünde koliler
		a.kutu(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), Vector3(0.24, 2.10, -1.25 + k * 0.62)), Vector3(0.36, 0.28 - 0.04 * (k % 2), 0.46), 0.008, Color("b98f5c").darkened(0.08 * (k % 3)))
	var n := Node3D.new()
	n.name = "ArkaRaf"
	n.position = Vector3(-1.75, 0, DIP + 0.16)
	n.rotation.y = -PI * 0.5
	a.kur(n)
	s.add_child(n)
	# arka duvarın sağı: çerçeveli belgeler, takvim; köşede boru ve profil destesi
	var A := DIP + 0.155
	for k in 3:
		var q := Vector3(3.55 + k * 0.62, 1.98 + 0.06 * (k % 2), A + 0.012)
		o.kutu(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)), q), Vector3(0.44, 0.56 if k != 1 else 0.40, 0.022), 0.006, [Color("5a3a20"), Color("26282c"), Color("8a6a30")][k])
		o.kutu(Transform3D(Basis(), q + Vector3(0, 0, 0.011)), Vector3(0.36, 0.48 if k != 1 else 0.32, 0.004), 0.001, Color("efe6cc"))
		o.kutu(Transform3D(Basis(), q + Vector3(0, 0.13 if k != 1 else 0.07, 0.014)), Vector3(0.24, 0.035, 0.003), 0.001, Color("9a3026"))
		for t in 5:
			o.kutu(Transform3D(Basis(), q + Vector3(0, 0.06 - t * 0.045 - (0.05 if k == 1 else 0.0), 0.014)), Vector3(0.28 - 0.07 * rng.randf(), 0.008, 0.002), 0.0005, Color("5a5a60"))
	for k in 9:
		var x := 6.15 + 0.075 * (k % 5) + 0.03 * (k / 5)
		o.boru(Vector3(x, 0.02, A + 0.30 + 0.08 * (k / 5)), Vector3(x + rng.randf_range(-0.05, 0.05), 2.35 + rng.randf() * 0.35, A + 0.03), 0.017 + 0.006 * (k % 3), [Color("c4c8cc"), Color("b0713a"), Color("ece8dc")][k % 3], "parlak", 9)
	# sol duvar, kapı yanı: takvim (kocaman 24'ü olan yaprak), elektrik panosu
	var T := Transform3D(B, Vector3(L + 0.006, 1.95, -0.86))
	o.kutu(T, Vector3(0.34, 0.50, 0.010), 0.003, Color("efe6cc"))
	o.kutu(T * Transform3D(Basis(), Vector3(0, 0.15, 0.007)), Vector3(0.32, 0.18, 0.004), 0.001, Color("3a7ab8"))
	for iy in 5:
		for ix in 7:
			o.kutu(T * Transform3D(Basis(), Vector3(-0.123 + ix * 0.041, 0.02 - iy * 0.05, 0.007)), Vector3(0.022, 0.020, 0.002), 0.0005, Color("c8322a") if ix == 6 else Color("4a4a50"))


## Vitrin içi ve arka duvar: merdiven, kova piramidi, süpürgeler; halat ve zincir makaraları, anten askısı
static func vitrin_ve_arka(s: Node3D, o: Ofis, rng: RandomNumberGenerator) -> void:
	# sol vitrin: kova kulesi, içinde süpürgeler olan bidon, çim biçme makarası
	for k in 4:
		_kova(o, Vector3(-5.6, 0.05 + k * 0.10, -0.45), 0.19, 0.30, [Color("c83a2c"), Color("e0b030"), Color("2f66a8"), Color("4a8a4a")][k], k == 3)
	_kova(o, Vector3(-4.5, 0.05, -0.45), 0.17, 0.42, Color("7a8086"), false)
	for k in 6:
		var a := k * 1.05
		var d := Vector3(cos(a) * 0.09, 0, sin(a) * 0.07)
		var ust := Vector3(-4.5, 1.32 + 0.05 * (k % 3), -0.45) + d * 2.2
		o.boru(Vector3(-4.5, 0.10, -0.45) + d, ust, 0.011, Color("c8a060"))
		if k % 2 == 0:
			o.kutu(Transform3D(Basis(Vector3.UP, a), ust + Vector3(0, 0.02, 0)), Vector3(0.24, 0.04, 0.05), 0.012, Color("8a5a30"))
			o.kutu(Transform3D(Basis(Vector3.UP, a), ust + Vector3(0, 0.075, 0)), Vector3(0.23, 0.08, 0.045), 0.010, Color("3a2a20"))
	for k in 5:
		o.torna(Transform3D(Basis(), Vector3(-3.0 + 0.24 * (k % 3) + (0.12 if k > 2 else 0.0), 0.05 + (0.21 if k > 2 else 0.0), -0.42)), [[0.0, 0.0], [0.11, 0.0], [0.11, 0.20], [0.0, 0.205]], [Color("e8e4d8"), Color("c83a2c"), Color("2f66a8"), Color("e0b030"), Color("4a8a4a")][k], 16, "parlak")
	# açılır merdiven
	for t: float in [-1.0, 1.0]:
		o.boru(Vector3(-2.1 + t * 0.22, 0.05, -0.28), Vector3(-2.1 + t * 0.15, 1.75, -0.50), 0.018, Color("b88a50"))
		o.boru(Vector3(-2.1 + t * 0.22, 0.05, -0.74), Vector3(-2.1 + t * 0.15, 1.75, -0.52), 0.015, Color("a87a44"))
	for k in 5:
		var f := (k + 0.6) / 5.6
		o.kutu(Transform3D(Basis(), Vector3(-2.1, 0.05 + 1.7 * f, lerpf(-0.28, -0.50, f))), Vector3(0.44 - 0.12 * f, 0.022, 0.08), 0.005, Color("c89a5c"))
	# sağ vitrin: soba borusu, el arabası, bahçe cücesi yok; tüp ve ocak, hasır
	for k in 3:
		o.torna(Transform3D(Basis(), Vector3(2.0 + k * 0.34, 0.05, -0.45)), [[0.0, 0.0], [0.13, 0.0], [0.15, 0.03], [0.15, 0.26], [0.10, 0.33], [0.04, 0.35], [0.04, 0.39], [0.0, 0.40]], [Color("3a6ab0"), Color("8a9096"), Color("c86a2a")][k], 18, "parlak")
	_soba(o, Vector3(5.6, 0.05, -0.45))
	for k in 3:
		_kangal(o, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(3.55 + 0.45 * k, 0.30, -0.50)), 0.20, 0.014, [Color("3f8a45"), Color("d8b030"), Color("b8342c")][k], 4)
	# iki vitrinin üstünde ampul dizisi
	for k in 24:
		if absf(-6.4 + k * 0.557) < 1.15:
			continue
		var p := Vector3(-6.4 + k * 0.557, 2.86 - 0.05 * absf(sin(k * 1.3)), -0.22)
		o.boru(p, p + Vector3(0, 0.05, 0), 0.012, Color("26282c"), "mat", 6)
		if k < 23:
			o.boru(p + Vector3(0, 0.045, 0), Vector3(-6.4 + (k + 1) * 0.557, 2.905 - 0.05 * absf(sin((k + 1) * 1.3)), -0.22), 0.003, Color("26282c"), "mat", 4)
	# arka duvar: dört makara (halat, zincir, kablo, naylon ip), demir askıda
	o.boru(Vector3(0.1, 0.55, DIP + 0.46), Vector3(3.1, 0.55, DIP + 0.46), 0.022, Color("4a4d52"), "parlak", 8)
	for t: float in [0.1, 3.1]:
		o.kutu(Transform3D(Basis(), Vector3(t, 0.29, DIP + 0.46)), Vector3(0.05, 0.56, 0.30), 0.006, Color("3a3d42"))
	for k in 4:
		var M := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.95 + k * 0.70, 0.55, DIP + 0.46))
		var ip: Color = [Color("c8a868"), Color("8d9298"), Color("26282c"), Color("d86a2a")][k]
		o.torna(M, [[0.0, 0.0], [0.30, 0.0], [0.30, 0.03], [0.12, 0.03]], Color("9a7040"), 22)
		o.torna(M, [[0.12, 0.53], [0.30, 0.53], [0.30, 0.56], [0.0, 0.56]], Color("9a7040"), 22)
		for w in 10:
			o.torna(M, [[0.20, 0.035 + w * 0.049], [0.232, 0.045 + w * 0.049], [0.232, 0.070 + w * 0.049], [0.20, 0.082 + w * 0.049]], ip.darkened(0.10 * (w % 2)), 20)
	for k in 5:      # çatı antenleri: gövde ve kısalan kollar
		var bz := DIP + 0.34
		var ay := 1.05 + k * 0.32
		o.boru(Vector3(-6.3, ay, bz), Vector3(-5.0, ay, bz), 0.011, Color("c4c8cc"), "parlak", 6)
		for t in 8:
			var kh := 0.24 - 0.016 * t
			o.boru(Vector3(-6.2 + t * 0.155, ay - kh * 0.5, bz + 0.004), Vector3(-6.2 + t * 0.155, ay + kh * 0.5, bz + 0.004), 0.005, Color("d4d8dc"), "parlak", 5)
		o.kutu(Transform3D(Basis(), Vector3(-5.62, ay, bz + 0.02)), Vector3(0.07, 0.05, 0.05), 0.008, Color("26282c"))


## Dış cephe: mozaik kaplı ayaklar, çerçeveli vitrin, tente, ışıklı tabela kasası, çatı parapeti; kaldırımda mal
static func cephe(s: Node3D, o: Ofis) -> void:
	var gv := Color("2e3238")
	for t: float in [-1.0, 1.0]:
		for k in 4:      # vitrin doğramaları
			o.kutu(Transform3D(Basis(), Vector3(t * (1.05 + k * 1.93), 1.90, 0.02)), Vector3(0.06, 2.24, 0.10), 0.008, gv, "parlak")
		o.kutu(Transform3D(Basis(), Vector3(t * 4.0, 0.84, 0.02)), Vector3(6.0, 0.07, 0.22), 0.012, Color("8a8d92"))
		o.kutu(Transform3D(Basis(), Vector3(t * 4.0, 2.42, 0.02)), Vector3(5.9, 0.05, 0.09), 0.008, gv, "parlak")
	# sarılı tente: kutusu ve öne düşen dişli eteği
	o.boru(Vector3(-6.9, 3.02, 0.32), Vector3(6.9, 3.02, 0.32), 0.075, Color("d8d2c0"), "mat", 12)
	for k in 46:
		var x := -6.75 + k * 0.3
		var rk := Color("b8342c") if k % 2 == 0 else Color("ece4d0")
		o.kutu(Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(x, 2.86, 0.385)), Vector3(0.298, 0.24, 0.006), 0.002, rk)
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 2.74, 0.387)), [[0.0, 0.0], [0.145, 0.0], [0.145, 0.004], [0.0, 0.004]], rk, 12)
	# tabela kasası ve iki yandan aydınlatan kollu lambalar
	o.kutu(Transform3D(Basis(), Vector3(0, 3.80, 0.10)), Vector3(6.7, 0.92, 0.16), 0.030, Color("14161c"), "parlak")
	for t: float in [-1.0, 1.0]:
		o.kutu(Transform3D(Basis(), Vector3(0, 3.80 + t * 0.44, 0.19)), Vector3(6.6, 0.018, 0.018), 0.006, Color("ff7aa8"), "parlak")
		o.kutu(Transform3D(Basis(), Vector3(t * 3.30, 3.80, 0.19)), Vector3(0.018, 0.88, 0.018), 0.006, Color("ff7aa8"), "parlak")
		o.boru(Vector3(t * 5.2, 3.75, 0.0), Vector3(t * 5.2, 3.95, 0.55), 0.016, gv, "parlak", 8)
		o.torna(Transform3D(Basis(), Vector3(t * 5.2, 3.80, 0.55)), [[0.15, 0.0], [0.13, 0.05], [0.05, 0.12], [0.0, 0.14]], Color("1f4a38"), 16, "parlak")
		o.torna(Transform3D(Basis(), Vector3(t * 5.2, 3.785, 0.55)), [[0.0, 0.0], [0.045, 0.02], [0.04, 0.05], [0.0, 0.06]], Color("fff0c8"), 12, "parlak")
	# çatı: parapet harpuştası, klima, çanak, su deposu
	o.kutu(Transform3D(Basis(), Vector3(0, 4.42, -0.02)), Vector3(14.4, 0.09, 0.42), 0.015, Color("7a766c"))
	o.kutu(Transform3D(Basis(), Vector3(5.4, 4.02, 0.18)), Vector3(0.78, 0.52, 0.26), 0.03, Color("d4d0c4"))
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(5.26, 4.02, 0.31)), [[0.0, 0.0], [0.20, 0.0], [0.205, 0.012], [0.0, 0.016]], Color("5a5c60"), 20)
	o.torna(Transform3D(Basis(Vector3.RIGHT, 0.9) * Basis(Vector3.BACK, 0.3), Vector3(-5.0, 5.0, -0.8)), [[0.0, -0.01], [0.25, 0.02], [0.45, 0.11], [0.44, 0.11], [0.25, 0.03], [0.0, 0.0]], Color("b8b6b0"), 24)
	o.boru(Vector3(-5.0, 4.3, -0.9), Vector3(-5.0, 5.0, -0.85), 0.025, Color("5a5c60"), "parlak", 8)
	o.torna(Transform3D(Basis(), Vector3(3.4, 4.35, -2.6)), [[0.0, 0.0], [0.62, 0.0], [0.62, 1.3], [0.30, 1.5], [0.0, 1.52]], Color("4a6a86"), 24, "parlak")
	# kaldırımda sergi: galvaniz kovalar, tüpler, süpürge fıçısı, portatif merdiven (kapı ağzı açık)
	for k in 3:
		_kova(o, Vector3(-1.75, 0.0 + k * 0.09, 0.42), 0.17, 0.27, Color("a2a8ae"), k == 2)
	for k in 3:
		o.torna(Transform3D(Basis(), Vector3(-2.35 - k * 0.36, 0.0, 0.40)), [[0.0, 0.0], [0.13, 0.0], [0.155, 0.03], [0.155, 0.42], [0.10, 0.50], [0.05, 0.52], [0.05, 0.56], [0.0, 0.57]], [Color("3a6ab0"), Color("3a6ab0"), Color("8a9096")][k], 18, "parlak")
	_kova(o, Vector3(1.75, 0.0, 0.42), 0.20, 0.50, Color("6a4a30"), false, "mat")
	for k in 7:
		var a := k * 0.9
		var d := Vector3(cos(a) * 0.10, 0, sin(a) * 0.08)
		var ust := Vector3(1.75, 1.22 + 0.06 * (k % 3), 0.38) + d * 2.0
		o.boru(Vector3(1.75, 0.08, 0.42) + d, ust, 0.011, [Color("c8a060"), Color("b8342c"), Color("2f66a8")][k % 3], "mat", 6)
		o.boru(ust, ust + d * 0.6 + Vector3(0, 0.26, 0), 0.040, Color("d8b464").darkened(0.08 * (k % 3)), "mat", 7)
	for k in 4:
		o.torna(Transform3D(Basis(Vector3.UP, k * 0.3), Vector3(2.45, 0.02 + k * 0.055, 0.44)), [[0.0, 0.0], [0.20, 0.0], [0.27, 0.12], [0.285, 0.125], [0.26, 0.12], [0.19, 0.012], [0.0, 0.012]], [Color("4a9ac0"), Color("d86a8a"), Color("6aa84a"), Color("e0b030")][k], 22, "parlak")
	for g: Array in [[Vector3(-1.75, 0, 0.42), 0.42, 0.42], [Vector3(-2.7, 0, 0.40), 1.1, 0.36], [Vector3(1.75, 0, 0.42), 0.46, 0.46], [Vector3(2.45, 0, 0.44), 0.6, 0.6]]:
		o.golge(g[0], 0, g[1], g[2], 0.5, 0.14)


# ---------------------------------------------------------------- raflar (gondol)

const KAT := [0.13, 0.55, 0.97, 1.42]      # kat tahtalarının üst yüzü
const RENK := [Color("c8452c"), Color("2f66a8"), Color("dcae38"), Color("4a8a4a"), Color("ece4d0"), Color("d87a2a"), Color("7a4a8a"), Color("3aa0a0")]


## Sac gondol: ortada delikli sırt, iki yüzde dört kat, uçta pervaz; malın tamamı tek ağda. Merkez (0,0,0), boy z'de
static func gondol(o: Ofis, boy: float, rng: RandomNumberGenerator) -> void:
	var sac := Color("8e9496")
	var ac := Color("d8d4c6")
	o.kutu(Transform3D(Basis(), Vector3(0, 0.98, 0)), Vector3(0.03, 1.94, boy), 0.004, Color("6c6f6c"))
	o.kutu(Transform3D(Basis(), Vector3(0, 0.055, 0)), Vector3(0.90, 0.11, boy - 0.04), 0.008, Color("3a3d40"))
	o.kutu(Transform3D(Basis(), Vector3(0, 1.965, 0)), Vector3(0.12, 0.05, boy + 0.02), 0.010, Color("9a3026"), "parlak")
	var n := 6
	var gz := boy / n
	for t: float in [-1.0, 1.0]:      # uç pervazı: kırmızı çerçeveli sac levha, delik sıraları
		var z := t * (boy * 0.5 - 0.012)
		o.kutu(Transform3D(Basis(), Vector3(0, 1.0, z)), Vector3(0.96, 1.90, 0.018), 0.006, Color("8b8778"))
		_reyon_basi(o, Transform3D(Basis(Vector3.UP, 0.0 if t > 0.0 else PI), Vector3(0, 0, z + t * 0.009)), rng)
		for s: float in [-1.0, 1.0]:
			o.kutu(Transform3D(Basis(), Vector3(s * 0.485, 1.0, z)), Vector3(0.045, 1.98, 0.040), 0.010, Color("9a3026"), "parlak")
		for y: float in [0.05, 1.95]:
			o.kutu(Transform3D(Basis(), Vector3(0, y, z)), Vector3(0.96, 0.05, 0.040), 0.010, Color("9a3026"), "parlak")
	for i in n + 1:
		var z := -boy * 0.5 + i * gz
		o.kutu(Transform3D(Basis(), Vector3(0, 0.98, clampf(z, -boy * 0.5 + 0.03, boy * 0.5 - 0.03))), Vector3(0.065, 1.92, 0.035), 0.006, sac, "parlak")
	for s: float in [-1.0, 1.0]:
		for k in KAT.size():
			var y: float = KAT[k]
			o.kutu(Transform3D(Basis(), Vector3(s * 0.255, y - 0.012, 0)), Vector3(0.47, 0.024, boy - 0.05), 0.004, sac)
			o.kutu(Transform3D(Basis(Vector3.BACK, s * 0.18), Vector3(s * 0.492, y - 0.014, 0)), Vector3(0.012, 0.046, boy - 0.05), 0.003, ac, "parlak")
			for i in n:
				var z0 := -boy * 0.5 + i * gz + 0.05
				_goz(o, s, y, z0, z0 + gz - 0.10, k, rng)
				for e in 3:      # fiyat etiketleri
					if rng.randf() < 0.75:
						o.kutu(Transform3D(Basis(Vector3.BACK, s * 0.18), Vector3(s * 0.499, y - 0.014, z0 + (e + 0.5 + rng.randf_range(-0.2, 0.2)) * gz / 3.4)), Vector3(0.004, 0.032, 0.062), 0.001, [Color("fbf6e2"), Color("f4cc3c"), Color("fbf6e2")][rng.randi() % 3])


## Reyon başı: girişe bakan boş sac levhaydı. Delikli pano, kancalarda kart ambalajlı mallar, altta sepet, üstte fiyat kartı.
## t: levhanın yüzü (+z öne, y 0 zemin)
static func _reyon_basi(o: Ofis, t: Transform3D, rng: RandomNumberGenerator) -> void:
	var s := o._al("mat")
	for i in 14:      # delikler
		for j in 25:
			var c := t * Vector3(-0.416 + i * 0.064, 0.32 + j * 0.064, 0.0012)
			var g: Array = []
			for k in 6:
				g.append(c + t.basis * Vector3(cos(k * TAU / 6.0) * 0.0055, sin(k * TAU / 6.0) * 0.0055, 0))
			var n := t.basis.z
			for k in range(1, 5):
				o._ucgen(s, [g[0], g[k], g[k + 1]], [n, n, n], Color("3b392f"))
	# üstte kampanya kartı (yazısız: iri renk şeritleri, yuvarlak fiyat pulu)
	o.kutu(t * Transform3D(Basis(), Vector3(0, 1.80, 0.012)), Vector3(0.80, 0.20, 0.010), 0.004, Color("e8b52c"))
	o.kutu(t * Transform3D(Basis(), Vector3(-0.07, 1.835, 0.018)), Vector3(0.56, 0.050, 0.003), 0.001, Color("a02a20"))
	o.kutu(t * Transform3D(Basis(), Vector3(-0.13, 1.765, 0.018)), Vector3(0.44, 0.026, 0.003), 0.001, Color("3a2a20"))
	o.torna(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.31, 1.80, 0.018)), [[0.074, 0.0], [0.072, 0.005], [0.0, 0.006]], Color("b8281e"), 24)
	o.torna(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.31, 1.80, 0.024)), [[0.058, 0.0], [0.057, 0.001], [0.0, 0.0012]], Color("f8efd8"), 24)
	var kr := [Color("c8322a"), Color("2f66a8"), Color("dcae38"), Color("3a7a4a"), Color("d86a2a"), Color("e8e2d0")]
	for sira in 4:
		var y := 1.60 - sira * 0.300
		var adet: int = [6, 5, 7, 5][sira]
		var tur: int = (sira + rng.randi() % 3) % 5
		var zem: Color = kr[rng.randi() % 5]
		for i in adet:
			if rng.randf() < 0.08:
				continue
			var x := -0.40 + 0.80 * (i + 0.5) / adet
			o.boru(t * Vector3(x, y, 0.0), t * Vector3(x, y, 0.105), 0.0032, Color("b9bdc2"), "parlak", 6)
			o.boru(t * Vector3(x, y, 0.105), t * Vector3(x, y + 0.014, 0.113), 0.0032, Color("b9bdc2"), "parlak", 6)
			var kat := rng.randi_range(2, 5)
			var en := 0.80 / adet - 0.022
			for k in kat:      # kancada arka arkaya kartlar
				var zz := 0.018 + k * 0.018
				var kt := t * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)), Vector3(x, y - 0.118, zz))
				o.kutu(kt, Vector3(en, 0.235, 0.0022), 0.0008, zem)
				if k < kat - 1:
					continue
				o.kutu(kt * Transform3D(Basis(), Vector3(0, 0.082, 0.0016)), Vector3(en, 0.052, 0.0012), 0.0004, Color("f4ecd4"))
				o.kutu(kt * Transform3D(Basis(), Vector3(0, 0.082, 0.0024)), Vector3(en * 0.66, 0.016, 0.0010), 0.0003, zem.darkened(0.45))
				var u := kt * Transform3D(Basis(), Vector3(0, -0.030, 0.004))
				match tur:
					0:      # asma kilit
						o.kutu(u * Transform3D(Basis(), Vector3(0, -0.018, 0.008)), Vector3(0.050, 0.042, 0.018), 0.007, Color("c79a3c"), "parlak")
						for e: float in [-1.0, 1.0]:
							o.boru(u * Vector3(e * 0.015, 0.0, 0.008), u * Vector3(e * 0.015, 0.024, 0.008), 0.0040, Color("c4c8cc"), "parlak", 7)
						o.boru(u * Vector3(-0.015, 0.024, 0.008), u * Vector3(0, 0.036, 0.008), 0.0040, Color("c4c8cc"), "parlak", 7)
						o.boru(u * Vector3(0.015, 0.024, 0.008), u * Vector3(0, 0.036, 0.008), 0.0040, Color("c4c8cc"), "parlak", 7)
					1:      # bant makarası
						o.torna(u * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [[0.020, 0.0], [0.044, 0.0], [0.046, 0.006], [0.046, 0.016], [0.044, 0.020], [0.020, 0.020], [0.019, 0.0]], kr[(i + 1) % 5].darkened(0.1), 20, "parlak")
					2:      # tornavida
						o.boru(u * Vector3(0, -0.055, 0.010), u * Vector3(0, 0.005, 0.010), 0.0036, Color("c4c8cc"), "parlak", 7)
						o.boru(u * Vector3(0, 0.005, 0.010), u * Vector3(0, 0.052, 0.010), 0.0100, kr[(i + sira) % 5], "parlak", 9)
					3:      # fırça
						o.kutu(u * Transform3D(Basis(), Vector3(0, -0.045, 0.008)), Vector3(0.046, 0.040, 0.010), 0.003, Color("2a2420"))
						o.kutu(u * Transform3D(Basis(), Vector3(0, -0.016, 0.008)), Vector3(0.050, 0.020, 0.013), 0.003, Color("c4c8cc"), "parlak")
						o.kutu(u * Transform3D(Basis(), Vector3(0, 0.022, 0.008)), Vector3(0.018, 0.060, 0.010), 0.005, Color("b8743a"), "parlak")
					_:      # iş eldiveni
						o.kutu(u * Transform3D(Basis(), Vector3(0, -0.012, 0.007)), Vector3(0.050, 0.050, 0.014), 0.007, Color("d8b46a"))
						for e in 4:
							o.boru(u * Vector3(-0.019 + e * 0.0127, 0.008, 0.007), u * Vector3(-0.022 + e * 0.0147, 0.046 - absf(e - 1.5) * 0.007, 0.007), 0.0062, Color("d8b46a"), "mat", 7)
						o.boru(u * Vector3(0.024, -0.018, 0.007), u * Vector3(0.040, 0.008, 0.007), 0.0062, Color("d8b46a"), "mat", 7)
						o.kutu(u * Transform3D(Basis(), Vector3(0, -0.048, 0.007)), Vector3(0.056, 0.024, 0.017), 0.006, Color("a02a20"))
	# altta tel sepet: rulo zımpara ve küçük fırçalar
	for y: float in [0.16, 0.25, 0.34]:
		for q: Array in [[Vector3(-0.38, y, 0.004), Vector3(-0.38, y, 0.20)], [Vector3(-0.38, y, 0.20), Vector3(0.38, y, 0.20)], [Vector3(0.38, y, 0.20), Vector3(0.38, y, 0.004)]]:
			o.boru(t * (q[0] as Vector3), t * (q[1] as Vector3), 0.0040, Color("b9bdc2"), "parlak", 6)
	for i in 17:
		var x := -0.38 + i * 0.0475
		o.boru(t * Vector3(x, 0.16, 0.20), t * Vector3(x, 0.34, 0.20), 0.0026, Color("b9bdc2"), "parlak", 5)
	o.kutu(t * Transform3D(Basis(), Vector3(0, 0.162, 0.10)), Vector3(0.76, 0.006, 0.19), 0.002, Color("6c6f6c"))
	for i in 9:
		var c: Color = [Color("8a4a30"), Color("6a6e72"), Color("b08a50")][i % 3]
		var b := t * Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.16, 0.10)) * Basis(Vector3.BACK, rng.randf_range(-0.10, 0.10)), Vector3(-0.33 + i * 0.082, 0.168, 0.095 + 0.035 * (i % 2)))
		o.torna(b, [[0.0, 0.0], [0.033, 0.0], [0.034, 0.004], [0.034, 0.26 + 0.03 * (i % 3)], [0.030, 0.262 + 0.03 * (i % 3)], [0.018, 0.25 + 0.03 * (i % 3)], [0.0, 0.24]], c, 14)


## Bir göz mal: tür seçilir, boydan boya dizilir; kasten eksik ve hafif eğri (dükkân, müze değil)
static func _goz(o: Ofis, s: float, y: float, z0: float, z1: float, kat: int, rng: RandomNumberGenerator) -> void:
	var yk: float = (KAT[kat + 1] if kat < 3 else 1.93) - y - 0.06      # kullanılabilir yükseklik
	var x := s * 0.45
	var tur: int = [[0, 5, 6, 7, 0], [1, 2, 0, 3, 6], [2, 3, 4, 1, 8], [0, 3, 4, 1, 0]][kat][rng.randi() % 5]
	var z := z0
	var ana: Color = RENK[rng.randi() % 8]
	var iki: Color = RENK[rng.randi() % 8]
	match tur:
		0:      # karton kutular: marka şeritli, iki üç sıra üst üste
			while z < z1 - 0.12:
				var e := rng.randf_range(0.13, 0.24)
				if z + e > z1:
					break
				var h := rng.randf_range(0.08, 0.15)
				var d := rng.randf_range(0.26, 0.36)
				var rk: Color = [Color("b98f5c"), Color("c49c68"), Color("ddd4bc"), ana.lerp(Color("c8b8a0"), 0.25)][rng.randi() % 4]
				var ust := y
				for kk in maxi(1, int(yk * rng.randf_range(0.65, 1.0) / h)):
					var B := Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
					var p := Vector3(x - s * d * 0.5 - s * rng.randf_range(0.0, 0.03), ust + h * 0.5, z + e * 0.5)
					o.kutu(Transform3D(B, p), Vector3(d, h - 0.004, e - 0.006), 0.005, rk)
					o.kutu(Transform3D(B, p + B * Vector3(s * d * 0.5, h * 0.06, 0)), Vector3(0.003, h * 0.42, e * 0.72), 0.001, iki if kk % 2 == 0 else ana)
					o.kutu(Transform3D(B, p + B * Vector3(s * (d * 0.5 + 0.001), h * 0.10, 0)), Vector3(0.003, h * 0.12, e * 0.50), 0.001, Color("f6f0de"))
					ust += h
				z += e + rng.randf_range(0.0, 0.03)
		1:      # konserve/vernik tenekeleri
			var r := rng.randf_range(0.045, 0.062)
			while z + r * 2.0 < z1:
				var h := r * 2.4
				for kk in (2 if h * 2.1 < yk and rng.randf() < 0.75 else 1):
					var p := Vector3(x - s * r, y + kk * (h + 0.002), z + r)
					o.torna(Transform3D(Basis(), p), [[0.0, 0.0], [r, 0.0], [r, h * 0.12]], Color("b9bdc2"), 12, "parlak")
					o.torna(Transform3D(Basis(), p), [[r, h * 0.12], [r, h * 0.55]], ana, 12, "parlak")
					o.torna(Transform3D(Basis(), p), [[r, h * 0.55], [r, h * 0.88]], Color("f2ecd8"), 12, "parlak")
					o.torna(Transform3D(Basis(), p), [[r, h * 0.88], [r * 1.03, h * 0.9], [r * 1.03, h], [r * 0.9, h * 0.97], [0.0, h * 0.97]], Color("c4c8cc"), 12, "parlak")
				z += r * 2.0 + 0.008 + (0.10 if rng.randf() < 0.10 else 0.0)
		2:      # sprey ve tiner şişeleri
			while z + 0.07 < z1:
				var rk: Color = RENK[rng.randi() % 8]
				var p := Vector3(x - s * 0.04, y, z + 0.035)
				o.torna(Transform3D(Basis(), p), [[0.0, 0.0], [0.032, 0.0], [0.032, 0.155], [0.022, 0.175]], Color("ece8dc") if rng.randf() < 0.5 else rk.darkened(0.25), 10, "parlak")
				o.torna(Transform3D(Basis(), p), [[0.0330, 0.05], [0.0330, 0.12]], rk, 10, "parlak")
				o.torna(Transform3D(Basis(), p + Vector3(0, 0.168, 0)), [[0.027, 0.0], [0.027, 0.045], [0.0, 0.050]], rk, 10, "parlak")
				z += 0.072 + (0.08 if rng.randf() < 0.12 else 0.0)
		3:      # öne eğik plastik gözler: içi vida, dübel, rakor
			var e := 0.155
			for kk in (2 if yk > 0.34 else 1):
				z = z0
				while z + e < z1:
					var B := Basis(Vector3.BACK, -s * 0.10)
					var p := Vector3(x - s * 0.13, y + 0.012 + kk * 0.165, z + e * 0.5)
					var rk: Color = [Color("2f66a8"), Color("c8452c"), Color("dcae38")][(kat + kk) % 3]
					o.kutu(Transform3D(B, p + Vector3(0, 0.008, 0)), Vector3(0.24, 0.010, e - 0.008), 0.003, rk)
					for t: float in [-1.0, 1.0]:
						o.kutu(Transform3D(B, p + Vector3(0, 0.055, t * (e * 0.5 - 0.008))), Vector3(0.24, 0.10, 0.007), 0.003, rk, "parlak")
					o.kutu(Transform3D(B, p + B * Vector3(s * 0.118, 0.035, 0)), Vector3(0.007, 0.062, e - 0.010), 0.003, rk, "parlak")
					o.kutu(Transform3D(B, p + B * Vector3(s * 0.123, 0.034, 0)), Vector3(0.003, 0.030, 0.075), 0.001, Color("f6f0de"))
					var mal: Color = [Color("a0a4a8"), Color("b8923c"), Color("6e7276"), Color("c86a3a"), Color("d8d4c8")][rng.randi() % 5]
					for q in 7:
						o.torna(Transform3D(Basis.from_euler(Vector3(rng.randf() * 3.0, rng.randf() * 3.0, rng.randf() * 3.0)), p + Vector3(s * rng.randf_range(-0.05, 0.09), 0.048 + rng.randf() * 0.016, rng.randf_range(-0.05, 0.05))), [[0.0, -0.022], [0.014, -0.018], [0.014, 0.018], [0.0, 0.022]], mal.darkened(rng.randf() * 0.25), 6, "parlak")
					z += e
		4:      # kablo ve bant makaraları
			while z + 0.17 < z1:
				var ust := y
				var rk: Color = [Color("26282c"), Color("c8322a"), Color("dcae38"), Color("3a7a4a"), Color("ece4d0")][rng.randi() % 5]
				for kk in rng.randi_range(2, 5):
					if ust + 0.055 > y + yk:
						break
					o.torna(Transform3D(Basis(), Vector3(x - s * 0.082, ust, z + 0.085)), [[0.040, 0.002], [0.074, 0.0], [0.080, 0.012], [0.080, 0.040], [0.074, 0.052], [0.040, 0.050], [0.038, 0.004]], rk.darkened(0.08 * (kk % 2)), 16, "parlak")
					ust += 0.053
				z += 0.172
		5:      # takım çantaları
			while z + 0.40 < z1 + 0.05:
				var p := Vector3(x - s * 0.13, y, z + 0.20)
				var rk: Color = [Color("c8452c"), Color("2f66a8"), Color("3a4a3c")][rng.randi() % 3]
				o.kutu(Transform3D(Basis(), p + Vector3(0, 0.080, 0)), Vector3(0.20, 0.16, 0.37), 0.014, rk, "parlak")
				o.kutu(Transform3D(Basis(), p + Vector3(0, 0.185, 0)), Vector3(0.18, 0.050, 0.37), 0.020, rk.darkened(0.15), "parlak")
				for t: float in [-0.10, 0.10]:
					o.kutu(Transform3D(Basis(), p + Vector3(s * 0.103, 0.150, t)), Vector3(0.010, 0.045, 0.030), 0.003, Color("c4c8cc"), "parlak")
					o.boru(p + Vector3(0, 0.205, t), p + Vector3(0, 0.250, t * 0.8), 0.006, Color("c4c8cc"), "parlak", 6)
				o.boru(p + Vector3(0, 0.250, -0.08), p + Vector3(0, 0.250, 0.08), 0.011, Color("26282c"), "parlak", 8)
				z += 0.40
		6:      # bidonlar ve plastik kovalar
			while z + 0.21 < z1 + 0.02:
				if rng.randf() < 0.5:
					var rk: Color = [Color("e8e4d8"), Color("2f66a8"), Color("dcae38")][rng.randi() % 3]
					var p := Vector3(x - s * 0.10, y, z + 0.10)
					o.kutu(Transform3D(Basis(), p + Vector3(0, 0.12, 0)), Vector3(0.14, 0.24, 0.18), 0.026, rk, "parlak")
					o.torna(Transform3D(Basis(), p + Vector3(0, 0.235, 0.045)), [[0.024, 0.0], [0.024, 0.035], [0.0, 0.038]], Color("c8322a"), 10, "parlak")
					o.boru(p + Vector3(0, 0.255, -0.06), p + Vector3(0, 0.265, 0.02), 0.011, rk, "parlak", 7)
					o.kutu(Transform3D(Basis(), p + Vector3(s * 0.071, 0.11, 0)), Vector3(0.002, 0.10, 0.12), 0.0005, iki)
				else:
					_kova(o, Vector3(x - s * 0.105, y, z + 0.10), 0.095, 0.20, ana, false)
					_kova(o, Vector3(x - s * 0.105, y + 0.05, z + 0.10), 0.095, 0.20, iki, false)
				z += 0.21
		7:      # soba borusu, dirsek, metal ibrikler
			while z + 0.15 < z1:
				o.torna(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.05 * s if s > 0.0 else -0.05, y + 0.072, z + 0.072)) if s < 0.0 else Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.05, y + 0.072, z + 0.072)),
					[[0.0, 0.0], [0.066, 0.0], [0.066, 0.30], [0.070, 0.305], [0.070, 0.32], [0.066, 0.325], [0.066, 0.39], [0.058, 0.39], [0.056, 0.20], [0.0, 0.20]], Color("8d9298").darkened(0.10 * rng.randf()), 14, "parlak")
				if z + 0.22 < z1 and yk > 0.27:
					o.torna(Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(0.05 * s, y + 0.190, z + 0.144)),
						[[0.0, 0.0], [0.066, 0.0], [0.066, 0.33], [0.070, 0.335], [0.070, 0.345], [0.058, 0.345], [0.056, 0.16], [0.0, 0.16]], Color("7a7f85"), 14, "parlak")
				z += 0.148
		8:      # ampul kutuları ve duran ampuller
			while z + 0.07 < z1:
				for kk in 3:
					o.kutu(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)), Vector3(x - s * 0.035, y + 0.045 + kk * 0.091, z + 0.034)), Vector3(0.062, 0.088, 0.062), 0.003, Color("dcae38") if (kk + int(z * 10.0)) % 2 == 0 else Color("2f4f8a"))
					o.torna(Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(x - s * 0.003, y + 0.050 + kk * 0.091, z + 0.034)), [[0.016, 0.0], [0.016, 0.002], [0.0, 0.002]], Color("fff4d0"), 10)
				z += 0.069


## Üç gondol: iki ayrı ağ kurulur, üçüncüsü ilkinin tersten konmuşu (yükleme süresi)
static func raflar(s: Node3D, yerler: Array) -> void:
	var ag: Array[Node3D] = []
	for k in 2:
		var o := Ofis.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 77 + k * 5
		gondol(o, (yerler[0] as Rect2).size.y, rng)
		var n := Node3D.new()
		n.name = "Gondol%d" % k
		o.kur(n)
		ag.append(n)
	ag.append(ag[0].duplicate())
	ag[2].rotation.y = PI
	for i in 3:
		var r: Rect2 = yerler[i]
		ag[i].position = Vector3(r.get_center().x, 0, r.get_center().y)
		s.add_child(ag[i])


# ---------------------------------------------------------------- toplanacak parçalar (yerleri HardwareStore.PARTS)

## Parça alınınca dükkânda kalan bölümü (mühür çantası, askı tahtası): parçanın yanında ayrı düğüm. Parça listede yoksa
## HardwareStore.hide_part bunu da kaldırır
static func _sabit(n: Node3D, o: Ofis) -> Node3D:
	var s := Node3D.new()
	s.name = "Sabit"
	s.position = n.position
	n.get_parent().add_child(s)
	n.set_meta("sabit", s)
	o.kur(s)
	return s


## Izgara yüzey: f(u, v) → nokta; v çevreyi dolanıyorsa sar. ters: içe bakan yüz (kapüşonun astarı)
static func _kabuk(o: Ofis, xf: Transform3D, f: Callable, nu: int, nv: int, renk: Callable, sar := true, ters := false) -> void:
	var p: Array = []
	for i in nu + 1:
		var s: Array = []
		for j in nv + 1:
			s.append(xf * (f.call(float(i) / nu, float(j) / nv) as Vector3))
		p.append(s)
	var nr: Array = []
	for i in nu + 1:
		var s: Array = []
		for j in nv + 1:
			var a: Vector3 = p[mini(i + 1, nu)][j] - p[maxi(i - 1, 0)][j]
			var sag := (1 if j == nv else j + 1) if sar else mini(j + 1, nv)
			var sol := (nv - 1 if j == 0 else j - 1) if sar else maxi(j - 1, 0)
			var b: Vector3 = p[i][sag] - p[i][sol]
			s.append(b.cross(a).normalized() * (-1.0 if ters else 1.0))
		nr.append(s)
	var st := o._al("parlak")
	for i in nu:
		for j in nv:
			var c: Color = renk.call((i + 0.5) / nu, (j + 0.5) / nv)
			o._ucgen(st, [p[i][j], p[i][j + 1], p[i + 1][j + 1]], [nr[i][j], nr[i][j + 1], nr[i + 1][j + 1]], c)
			o._ucgen(st, [p[i][j], p[i + 1][j + 1], p[i + 1][j]], [nr[i][j], nr[i + 1][j + 1], nr[i + 1][j]], c)


const YAGMURLUK_RENK := Color("a4acb6")

## İnce muşamba yağmurluk: arkaya düşmüş kapüşon (ağzı açık, bağcıklı), omuz kapağı, çıtçıtlı ön şerit, kapaklı cepler, lastikli
## kol ağzı. xf: askı çengelinin dibi; ön yüz +z, etek 1,0 m aşağıda
static func _yagmurluk(o: Ofis, xf: Transform3D) -> void:
	var g := YAGMURLUK_RENK
	var govde := func(t: float, v: float) -> Vector3:
		var a := TAU * v
		var om := smoothstep(0.0, 0.085, t)
		var en := lerpf(lerpf(lerpf(0.062, 0.200, om), 0.196, smoothstep(0.12, 0.35, t)), 0.262, smoothstep(0.40, 1.0, t))
		var de := lerpf(lerpf(lerpf(0.052, 0.060, om), 0.068, smoothstep(0.12, 0.35, t)), 0.098, smoothstep(0.40, 1.0, t))
		var kv := smoothstep(0.22, 1.0, t)
		var k := 1.0 + kv * (0.10 * sin(a * 6.0 + 0.7) + 0.06 * sin(a * 11.0 + 2.1 + t * 3.0)) + 0.014 * sin(a * 5.0 + t * 16.0)
		var y := -maxf(t, lerpf(0.050, 0.085, minf(t / 0.085, 1.0)))      # yaka kapüşonun dibinde biter
		return Vector3(cos(a) * en * k, y - absf(cos(a)) * 0.05 * om * (1.0 - smoothstep(0.1, 0.3, t)), sin(a) * de * k)
	_kabuk(o, xf, govde, 34, 56, func(t: float, v: float) -> Color:
		if t > 0.972:
			return g.darkened(0.14)
		return g.darkened(0.16 * smoothstep(0.22, 1.0, t) * (0.5 - 0.5 * sin(TAU * v * 6.0 + 0.7))))
	# Gövdenin üstüne dikilen parçalar: aynı yüzeyi birkaç mm dışından izler, kenarı gövdeye iner
	var yama := func(t0: float, t1: float, v0: float, v1: float, kal: float, renk: Color, nu: int, nv: int) -> void:
		_kabuk(o, xf, func(u: float, v: float) -> Vector3:
			var vv := lerpf(v0, v1, v)
			var p: Vector3 = govde.call(lerpf(t0, t1, u), vv)
			var k := kal * (1.0 - pow(absf(2.0 * v - 1.0), 8.0)) * (1.0 - pow(absf(2.0 * u - 1.0), 14.0))
			return p + Vector3(cos(TAU * vv) * 0.4, 0.0, sin(TAU * vv)).normalized() * k,
			nu, nv, func(_u: float, _v: float) -> Color: return renk, false)
	yama.call(0.075, 0.215, 0.015, 0.485, 0.008, g.lightened(0.05), 8, 36)        # omuz kapağı
	yama.call(0.055, 0.965, 0.232, 0.268, 0.012, g.lightened(0.10), 34, 6)        # ön şerit
	for k in 7:
		var dp: Vector3 = govde.call(0.115 + k * 0.118, 0.25)
		o.torna(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), dp + Vector3(0, 0, 0.011)), [[0.0088, 0.0], [0.0088, 0.0022], [0.0060, 0.0040], [0.0, 0.0034]], Color("e8ebee"), 14, "parlak")
	for s: float in [-1.0, 1.0]:
		var v0 := 0.25 + s * 0.070
		var v1 := 0.25 + s * 0.185
		yama.call(0.575, 0.705, minf(v0, v1), maxf(v0, v1), 0.005, g.darkened(0.05), 8, 12)
		yama.call(0.555, 0.605, minf(v0, v1) - 0.004, maxf(v0, v1) + 0.004, 0.011, g.lightened(0.05), 5, 12)
		# Kol: omuzdan aşağı boş sarkar, dirsekte kırışır, ağzı lastikli
		var kol := func(t: float, v: float) -> Vector3:
			var a := TAU * v
			var bas := smoothstep(0.0, 0.18, t)
			var rr := lerpf(0.060, 0.054, t) * (1.0 + 0.09 * sin(t * 19.0 + a * 2.0 + s) + 0.05 * sin(a * 3.0 + t * 8.0)) * lerpf(0.12, 1.0, sqrt(bas))
			rr *= 1.0 - 0.22 * smoothstep(0.90, 0.95, t)
			var orta := Vector3(s * lerpf(0.150, 0.205 + 0.050 * sin(t * 1.6), sqrt(bas)), -0.120 - t * 0.545, 0.012 * sin(t * 4.0) + 0.035 * t)
			return orta + Vector3(cos(a) * rr * 0.80, 0.0, sin(a) * rr)
		_kabuk(o, xf, kol, 20, 18, func(t: float, _v: float) -> Color: return g.darkened(0.16 if t > 0.91 else 0.05 + 0.07 * t))
		# Kapüşon bağcığı ve boncuğu
		o.boru(xf * Vector3(s * 0.040, -0.066, 0.064), xf * Vector3(s * 0.050, -0.205, 0.082), 0.0028, Color("e8ebee"), "parlak", 6)
		o.torna(xf * Transform3D(Basis(), Vector3(s * 0.0495, -0.200, 0.082)), [[0.0, -0.012], [0.0070, -0.009], [0.0070, 0.009], [0.0, 0.012]], Color("3a3f46"), 10, "parlak")
		o.boru(xf * Vector3(s * 0.120, -0.110, 0), xf * Vector3(0, -0.050, 0), 0.009, Color("7a5a38"))
	# Kapüşon: ağzı öne ve yukarı bakan yumuşak torba, içi koyu, kenarı kıvrık
	var kb := Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0, -0.030))
	var kap := func(u: float, v: float, kc: float) -> Vector3:
		var th := 2.0 * u
		var ph := TAU * v
		var r := kc * (1.0 + 0.030 * sin(ph * 5.0 + th * 3.0) + 0.020 * sin(ph * 3.0 - th * 6.0))
		return kb * (Vector3(sin(th) * cos(ph) * 0.126, sin(th) * sin(ph) * 0.105, -cos(th) * 0.110) * r)
	_kabuk(o, xf, func(u: float, v: float) -> Vector3: return kap.call(u, v, 1.0), 14, 28, func(_u: float, _v: float) -> Color: return g)
	_kabuk(o, xf, func(u: float, v: float) -> Vector3: return kap.call(u, v, 0.955), 14, 28, func(u: float, _v: float) -> Color: return g.darkened(0.62 - 0.22 * u), true, true)
	for k in 28:
		o.boru(xf * (kap.call(1.0, k / 28.0, 0.985) as Vector3), xf * (kap.call(1.0, (k + 1) / 28.0, 0.985) as Vector3), 0.0065, g.lightened(0.05), "parlak", 7)
	# Askı çengeli kapüşonun önünden çıkar
	var ce := Color("b8b4aa")
	o.boru(xf * Vector3(0, -0.050, 0), xf * Vector3(0, 0.115, 0), 0.004, ce, "parlak", 6)
	for k in 6:
		var a0 := PI * (1.0 - k / 6.0 * 1.15)
		var a1 := PI * (1.0 - (k + 1) / 6.0 * 1.15)
		o.boru(xf * Vector3(0.016 + 0.016 * cos(a0), 0.132 + 0.016 * sin(a0), 0), xf * Vector3(0.016 + 0.016 * cos(a1), 0.132 + 0.016 * sin(a1), 0), 0.004, ce, "parlak", 6)
	o.boru(xf * Vector3(0, 0.112, 0), xf * Vector3(0, 0.133, 0), 0.004, ce, "parlak", 6)


## Masa üstü laminasyon makinesi: önünde ısıtmalı ağız ve merdane, ağızdan çıkan plastik kart, ısı düğmesi, açma tuşu, yanan iki
## ışık, arkadan duvardaki prize giden kablo. Raftan alınınca fişi çekilir (fisten_cek): ışık söner, kablo toplanır. (Düz beyaz kutuydu.)
static func _laminasyon(n: Node3D, o: Ofis) -> void:
	var R := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)      # ağzı dükkânın içine (+x) bakar
	var acik := Color("e4e0d4")
	var koyu := Color("3c4148")
	var siyah := Color("101215")
	var k := func(p: Vector3, s: Vector3, r: float, renk: Color, tur := "parlak", ex := 0.0) -> void:
		o.kutu(R * Transform3D(Basis(Vector3.RIGHT, ex), p), s, r, renk, tur)
	# Duvardaki priz ve masadaki örnek kartlar dükkânda kalır
	o.kutu(Transform3D(Basis(), Vector3(-0.936, 0.10, 0.10)), Vector3(0.030, 0.090, 0.090), 0.010, Color("e8e4d8"), "parlak")
	o.torna(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-0.9225, 0.10, 0.10)), [[0.030, 0.0], [0.030, 0.003], [0.024, 0.003], [0.022, 0.0005], [0.0, 0.0005]], Color("d8d4c6"), 20, "parlak")
	for i in 3:
		var kx := Transform3D(Basis(Vector3.UP, 0.25 - 0.3 * i), Vector3(0.300 - 0.012 * i, -0.0585 + 0.0016 * i, -0.215 + 0.010 * i))
		o.kutu(kx, Vector3(0.060, 0.0012, 0.092), 0.0005, Color("f4efe0"))
		o.kutu(kx * Transform3D(Basis(), Vector3(-0.022, 0.0008, 0)), Vector3(0.014, 0.0006, 0.088), 0.0002, [Color("b8342c"), Color("2f66a8"), Color("4d8a58")][i])
	_sabit(n, o)
	for a: float in [-0.185, 0.185]:
		for b: float in [-0.070, 0.070]:
			k.call(Vector3(a, -0.056, b), Vector3(0.030, 0.010, 0.022), 0.003, siyah, "mat")
	k.call(Vector3(0, -0.032, 0), Vector3(0.440, 0.044, 0.190), 0.014, koyu)
	k.call(Vector3(0, 0.012, -0.006), Vector3(0.424, 0.056, 0.172), 0.024, acik)
	# Ağız: iki dudak arasında koyu yarık, içinde merdane
	k.call(Vector3(-0.030, -0.004, 0.082), Vector3(0.332, 0.017, 0.022), 0.003, siyah, "mat")
	k.call(Vector3(-0.030, 0.0085, 0.089), Vector3(0.346, 0.008, 0.016), 0.0035, Color("9aa1a8"), "metal")
	k.call(Vector3(-0.030, -0.0155, 0.092), Vector3(0.346, 0.007, 0.018), 0.003, Color("9aa1a8"), "metal")
	o.boru(R * Vector3(-0.190, -0.0095, 0.088), R * Vector3(0.130, -0.0095, 0.088), 0.0052, Color("8a3a2c"), "mat", 10)
	k.call(Vector3(-0.030, -0.040, 0.142), Vector3(0.330, 0.004, 0.104), 0.0015, Color("565c64"), "parlak", 0.14)      # çıkış tablası
	for a: float in [-0.196, 0.136]:
		k.call(Vector3(a, -0.036, 0.142), Vector3(0.006, 0.014, 0.104), 0.002, koyu, "parlak", 0.14)
	# Üstte ısı ızgarası, sarı sıcak uyarısı, sağda düğmeler
	for i in 9:
		k.call(Vector3(-0.150 + i * 0.026, 0.0402, -0.036), Vector3(0.017, 0.0016, 0.052), 0.0006, Color("8e8a7e"), "mat")
	k.call(Vector3(-0.150, 0.0402, 0.036), Vector3(0.040, 0.0014, 0.024), 0.0005, Color("e0b020"))
	k.call(Vector3(0.166, 0.0402, -0.004), Vector3(0.066, 0.0030, 0.138), 0.0014, koyu)
	o.torna(R * Transform3D(Basis(), Vector3(0.166, 0.0415, -0.040)), [[0.0, 0.0], [0.0215, 0.0], [0.0205, 0.004], [0.0150, 0.005], [0.0138, 0.016], [0.0, 0.017]], Color("d8d4c8"), 22, "parlak")
	k.call(Vector3(0.166, 0.0588, -0.047), Vector3(0.0030, 0.0012, 0.013), 0.0005, Color("b8342c"))
	k.call(Vector3(0.166, 0.0440, 0.004), Vector3(0.022, 0.0070, 0.030), 0.0025, Color("b8342c"), "parlak", 0.10)
	for i in 2:
		k.call(Vector3(0.150 + i * 0.032, 0.0425, 0.044), Vector3(0.014, 0.0050, 0.014), 0.0022, siyah)
	# Ağızdan çıkan kart: saydam kılıf, içinde vesikalıklı kimlik
	var K := R * Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(-0.045, -0.0085, 0.142))
	o.kutu(K, Vector3(0.118, 0.0012, 0.120), 0.0004, Color(0.92, 0.97, 1.0, 0.42), "cam")
	o.kutu(K * Transform3D(Basis(), Vector3(0, 0, 0.006)), Vector3(0.098, 0.0017, 0.072), 0.0005, Color("f6f1e2"), "parlak")
	o.kutu(K * Transform3D(Basis(), Vector3(0, 0.0010, -0.023)), Vector3(0.098, 0.0006, 0.013), 0.0002, Color("2f66a8"), "parlak")
	o.kutu(K * Transform3D(Basis(), Vector3(-0.031, 0.0010, 0.012)), Vector3(0.026, 0.0006, 0.034), 0.0002, Color("9fb4c8"), "parlak")
	o.torna(K * Transform3D(Basis(), Vector3(-0.031, 0.0013, 0.006)), [[0.0070, 0.0], [0.0070, 0.0004], [0.0, 0.0004]], Color("d9a07a"), 14, "parlak")
	o.kutu(K * Transform3D(Basis(), Vector3(-0.031, 0.0013, 0.0225)), Vector3(0.020, 0.0006, 0.011), 0.0002, Color("3a4658"), "parlak")
	for i in 4:
		o.kutu(K * Transform3D(Basis(), Vector3(0.017 - (0.008 if i == 3 else 0.0), 0.0010, -0.006 + i * 0.0105)), Vector3(0.048 - (0.016 if i == 3 else 0.0), 0.0006, 0.0030), 0.0002, Color("6a7078"), "parlak")
	var ad := Props.label(n, "LAMİNASYON A4", R * Vector3(-0.030, 0.0418, 0.036), 26, Color("3c4148"), Vector3.ZERO, 0.150)
	ad.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)) * Basis.from_scale(ad.scale)      # üstte yatar, önden okunur
	ad.double_sided = false
	ad.outline_size = 0
	# Fişteyken: yanan ışıklar ve prize giden kablo (kökü makinenin arkasında, oraya toplanır)
	var fis := Node3D.new()
	fis.name = "Fiste"
	fis.position = Vector3(-0.094, -0.036, 0.100)
	n.add_child(fis)
	var kb := Ofis.new()
	var yol: Array[Vector3] = [Vector3(0.004, 0, 0), Vector3(-0.060, -0.018, 0.012), Vector3(-0.190, -0.0195, 0.030), Vector3(-0.316, -0.0165, 0.018), Vector3(-0.372, -0.045, 0.014),
		Vector3(-0.470, -0.165, 0.008), Vector3(-0.590, -0.215, 0.002), Vector3(-0.700, -0.140, 0.0), Vector3(-0.762, 0.010, 0.0), Vector3(-0.790, 0.118, 0.0), Vector3(-0.806, 0.136, 0.0)]
	var onc := yol[0]
	for i in yol.size() - 1:
		var a := yol[maxi(i - 1, 0)]
		var d := yol[mini(i + 2, yol.size() - 1)]
		for j in 5:
			var q := yol[i].cubic_interpolate(yol[i + 1], a, d, (j + 1) / 5.0)
			kb.boru(onc, q, 0.0042, siyah, "mat", 7)
			onc = q
	kb.torna(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.800, 0.136, 0.0)), [[0.0, 0.0], [0.010, 0.0], [0.019, 0.012], [0.019, 0.026], [0.0, 0.028]], siyah, 16, "parlak")
	kb.kur(fis)
	for i in 2:
		Props.box(fis, Vector3(0.0085, 0.0040, 0.0085), R * Vector3(0.150 + i * 0.032, 0.0452, 0.044) - fis.position, Color("ff5038") if i == 0 else Color("58f08a"), Vector3.ZERO, 1.6)
	var sar := Node3D.new()      # fişi çekilince: kablo kangal olur, telle bağlı
	sar.name = "Sarili"
	sar.visible = false
	n.add_child(sar)
	var sa := Ofis.new()
	for i in 3:
		var yc := Vector3(-0.112 - 0.006 * i, -0.028 + 0.004 * i, 0.100 + 0.004 * i)
		for j in 18:
			var a0 := TAU * j / 18.0
			var a1 := TAU * (j + 1) / 18.0
			sa.boru(yc + Vector3(0, sin(a0) * 0.024, cos(a0) * 0.046), yc + Vector3(0, sin(a1) * 0.024, cos(a1) * 0.046), 0.0042, siyah, "mat", 6)
	sa.kutu(Transform3D(Basis(), Vector3(-0.118, -0.024, 0.104)), Vector3(0.026, 0.060, 0.010), 0.004, Color("d8d4c8"), "mat")
	sa.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.118, -0.036, 0.148)), [[0.0, 0.0], [0.010, 0.0], [0.017, 0.010], [0.017, 0.022], [0.0, 0.024]], siyah, 14, "parlak")
	sa.kur(sar)


## Laminasyon makinesi raftan alınınca: fiş prizden çıkar, ışıklar söner, kablo makineye toplanır
static func fisten_cek(n: Node3D, sure := 0.25) -> void:
	var f := n.get_node_or_null("Fiste") as Node3D
	var s := n.get_node_or_null("Sarili") as Node3D
	if f == null or s == null:
		return
	if sure <= 0.0 or not n.is_inside_tree():
		f.queue_free()
		s.visible = true
		return
	for c in f.get_children():
		if not String(c.name).begins_with("Ofis_"):
			c.queue_free()
	var tw := n.create_tween()
	tw.tween_property(f, "scale", Vector3.ONE * 0.05, sure).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		s.visible = true
		f.queue_free())


## Dönen değer: işaret halkasının parçaya göre kayması
static func parca(n: Node3D, id: String) -> Vector3:
	var o := Ofis.new()
	var kay := Vector3.ZERO
	var cel := Color("b8bcc2")
	match id:
		"capacitor":      # iri kondansatör: rafın önünde, iki vidalı ucu yukarıda
			kay = Vector3(-0.13, 0.0, 0)
			o.torna(Transform3D(Basis(), kay + Vector3(0, -0.08, 0)), [[0.0, 0.0], [0.058, 0.0], [0.062, 0.006], [0.062, 0.150], [0.056, 0.158], [0.050, 0.154], [0.0, 0.154]], Color("2f5fa8"), 22, "parlak")
			o.torna(Transform3D(Basis(), kay + Vector3(0, -0.08, 0)), [[0.0626, 0.030], [0.0626, 0.110]], Color("e8e4d8"), 22, "parlak")
			for t: float in [-0.022, 0.022]:
				o.torna(Transform3D(Basis(), kay + Vector3(0, 0.074, t)), [[0.0, 0.0], [0.010, 0.0], [0.010, 0.016], [0.005, 0.017], [0.005, 0.030], [0.0, 0.031]], cel, 8, "parlak")
			Props.label(n, "1453 µF", kay + Vector3(0.0642, -0.01, 0), 24, Color("1c2c4c"), Vector3(0, 90, 0), 0.075)
		"antenna":      # çatı anteni: gövde, kısalan kollar, kablo kutusu
			o.boru(Vector3(-0.56, 0, 0), Vector3(0.56, 0, 0), 0.012, cel, "parlak", 8)
			for k in 7:
				var h := 0.27 - k * 0.020
				o.boru(Vector3(-0.5 + k * 0.165, 0.006, -h), Vector3(-0.5 + k * 0.165, 0.006, h), 0.006, cel.lightened(0.15), "parlak", 6)
				o.kutu(Transform3D(Basis(), Vector3(-0.5 + k * 0.165, 0.004, 0)), Vector3(0.024, 0.026, 0.036), 0.005, Color("26282c"))
			o.kutu(Transform3D(Basis(), Vector3(-0.09, -0.03, 0)), Vector3(0.08, 0.05, 0.06), 0.008, Color("26282c"))
		"glass":      # cam levha: köşeleri kartonlu, rafın üstüne yaslı
			kay = Vector3(0.15, 0.225, 0)
			var B := Basis(Vector3.BACK, -0.14)
			o.kutu(Transform3D(B, kay), Vector3(0.008, 0.30, 0.50), 0.002, Color(0.70, 0.90, 0.92, 0.35), "cam")
			for a: float in [-1.0, 1.0]:
				o.kutu(Transform3D(B, kay + B * Vector3(0, a * 0.149, 0)), Vector3(0.012, 0.006, 0.50), 0.002, Color("7ac0b0"), "parlak")
				for b: float in [-1.0, 1.0]:
					o.kutu(Transform3D(B, kay + B * Vector3(0, a * 0.122, b * 0.222)), Vector3(0.020, 0.066, 0.066), 0.005, Color("b98f5c"))
		"tape":      # mühürlü sac çanta ve son bant rulosu
			o.kutu(Transform3D(Basis(), Vector3(0, 0.095, 0)), Vector3(0.60, 0.28, 0.40), 0.022, Color("6a6e76"), "parlak")
			for t: float in [-0.24, 0.0, 0.24]:
				o.kutu(Transform3D(Basis(), Vector3(t, 0.095, 0)), Vector3(0.028, 0.29, 0.41), 0.006, Color("585c64"), "parlak")
			for a: float in [-1.0, 1.0]:
				for b: float in [-1.0, 1.0]:
					o.kutu(Transform3D(Basis(), Vector3(a * 0.285, 0.21, b * 0.185)), Vector3(0.05, 0.05, 0.05), 0.012, Color("c4a24c"), "parlak")
				o.kutu(Transform3D(Basis(), Vector3(a * 0.12, 0.175, 0.205)), Vector3(0.045, 0.07, 0.016), 0.005, Color("c4a24c"), "parlak")
			o.boru(Vector3(-0.07, 0.165, 0.225), Vector3(0.07, 0.165, 0.225), 0.010, Color("26282c"), "parlak", 8)
			# Çanta masada kalır, yalnız rulo alınır (bütün çanta ele geliyordu)
			Props.label(_sabit(n, o), n.tr("UI_SIGN8_SEALCASE"), Vector3(0, 0.055, 0.212), 16, Color("ff5a4a"), Vector3.ZERO, 0.50)
			o.torna(Transform3D(Basis(), Vector3(0.12, 0.240, 0)), [[0.052, 0.0], [0.100, 0.0], [0.103, 0.004], [0.103, 0.062], [0.100, 0.066], [0.052, 0.066], [0.050, 0.060], [0.050, 0.004]], Color("c98a3a"), 26, "parlak")
			o.torna(Transform3D(Basis(), Vector3(0.12, 0.240, 0)), [[0.040, 0.066], [0.040, 0.0]], Color("b98f5c"), 22)
		"cutter":      # demir makası: uzun kırmızı kollar, mafsal, kısa çene
			for t: float in [-1.0, 1.0]:
				o.boru(Vector3(-0.20, 0, t * 0.016), Vector3(0.36, 0, t * 0.075), 0.013, Color("c8323a"), "parlak", 9)
				o.boru(Vector3(0.24, 0, t * 0.0625), Vector3(0.37, 0, t * 0.076), 0.017, Color("26282c"), "mat", 9)
				o.kutu(Transform3D(Basis(Vector3.UP, t * 0.16), Vector3(-0.335, 0, t * 0.020)), Vector3(0.15, 0.022, 0.030), 0.006, Color("5a5e64"), "parlak")
				o.torna(Transform3D(Basis(), Vector3(-0.235, -0.018, t * 0.016)), [[0.0, 0.0], [0.013, 0.0], [0.013, 0.036], [0.0, 0.038]], cel, 8, "parlak")
			o.kutu(Transform3D(Basis(), Vector3(-0.235, 0.013, 0)), Vector3(0.05, 0.008, 0.075), 0.003, Color("5a5e64"), "parlak")
		"laminator":
			_laminasyon(n, o)
		"raincoat":      # duvar askısında gri yağmurluk (düğmeli yün palto gibi duruyordu)
			o.kutu(Transform3D(Basis(), Vector3(-0.41, 0.55, 0)), Vector3(0.030, 0.10, 0.60), 0.008, Color("6e4426"))
			o.boru(Vector3(-0.41, 0.555, 0), Vector3(-0.26, 0.560, 0), 0.008, cel, "parlak", 7)
			_sabit(n, o)      # askı tahtası duvarda kalır
			_yagmurluk(o, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.28, 0.42, 0)))
			kay = Vector3(-0.28, 0.25, 0)
	o.kur(n)
	return kay


# ---------------------------------------------------------------- masalar

## Arka çalışma tezgâhı (1,8 x 0,9 x 0,8 dolu bloktu): kalın kalas tabla, çekmeceler, alt rafta teneke ve takım çantası, mengene
static func is_tezgahi(s: Node3D, c: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1960
	var ah := Color("7a5634")
	var ko := Color("4c3420")
	o.golge(c, 0.0, 1.76, 0.74, 0.6, 0.22)
	for k in 5:      # tabla kalasları: aşınmış, aralıklı
		o.kutu(Transform3D(Basis(), c + Vector3(0, 0.868, -0.32 + k * 0.16)), Vector3(1.84, 0.064, 0.154), 0.008, ah.darkened(0.06 * ((k * 2) % 3)))
	for x: float in [-0.82, 0.82]:
		for z: float in [-0.33, 0.33]:
			o.kutu(Transform3D(Basis(), c + Vector3(x, 0.418, z)), Vector3(0.095, 0.836, 0.095), 0.010, ko)
		o.kutu(Transform3D(Basis(), c + Vector3(x, 0.16, 0)), Vector3(0.05, 0.08, 0.60), 0.008, ko)
	for z: float in [-0.335, 0.335]:
		o.kutu(Transform3D(Basis(), c + Vector3(0, 0.765, z)), Vector3(1.58, 0.14, 0.036), 0.007, ko.lightened(0.05))
	for k in 5:
		o.kutu(Transform3D(Basis(), c + Vector3(0, 0.205, -0.26 + k * 0.13)), Vector3(1.60, 0.024, 0.120), 0.005, ah.darkened(0.22))
	for k in 3:      # çekmeceler (öne, +z)
		var p := c + Vector3(-0.50 + k * 0.50, 0.765, 0.352)
		o.kutu(Transform3D(Basis(), p), Vector3(0.46, 0.118, 0.022), 0.008, ah.lightened(0.04))
		o.kutu(Transform3D(Basis(), p + Vector3(0, 0.012, 0.012)), Vector3(0.11, 0.040, 0.006), 0.002, Color("b99a4c"), "parlak")
		o.boru(p + Vector3(-0.036, -0.018, 0.022), p + Vector3(0.036, -0.018, 0.022), 0.0065, Color("b99a4c"), "parlak", 8)
	# alt raf: boya tenekeleri, takım çantası, kablo kangalı
	for k in 4:
		var p := c + Vector3(-0.62 + k * 0.205, 0.217, -0.02 + 0.06 * (k % 2))
		var rk: Color = RENK[rng.randi() % 8]
		o.torna(Transform3D(Basis(), p), [[0.0, 0.0], [0.088, 0.0], [0.088, 0.19], [0.092, 0.194], [0.092, 0.206], [0.080, 0.202], [0.0, 0.202]], Color("b9bdc2"), 20, "parlak")
		o.torna(Transform3D(Basis(), p), [[0.0886, 0.030], [0.0890, 0.034], [0.0890, 0.158], [0.0886, 0.162]], rk, 20, "parlak")
	var tk := c + Vector3(0.40, 0.217, 0.04)
	o.kutu(Transform3D(Basis(Vector3.UP, 0.12), tk + Vector3(0, 0.088, 0)), Vector3(0.44, 0.176, 0.22), 0.012, Color("a83228"), "parlak")
	o.kutu(Transform3D(Basis(Vector3.UP, 0.12), tk + Vector3(0, 0.205, 0)), Vector3(0.44, 0.058, 0.20), 0.022, Color("8e281f"), "parlak")
	o.boru(tk + Vector3(-0.10, 0.262, 0.012), tk + Vector3(0.10, 0.262, -0.012), 0.012, Color("26282c"), "parlak", 9)
	for x: float in [-0.10, 0.10]:
		o.boru(tk + Vector3(x, 0.228, -x * 0.12), tk + Vector3(x, 0.262, -x * 0.12), 0.007, Color("c4c8cc"), "parlak", 7)
	# mengene: sol önde, tablaya cıvatalı
	var m := c + Vector3(-0.66, 0.900, 0.24)
	var dk := Color("2f5a78")
	o.kutu(Transform3D(Basis(), m + Vector3(0, 0.014, 0)), Vector3(0.17, 0.028, 0.18), 0.008, dk, "parlak")
	o.kutu(Transform3D(Basis(), m + Vector3(0, 0.065, -0.030)), Vector3(0.10, 0.090, 0.10), 0.016, dk, "parlak")
	o.kutu(Transform3D(Basis(), m + Vector3(0, 0.128, -0.020)), Vector3(0.150, 0.052, 0.050), 0.010, dk, "parlak")
	o.kutu(Transform3D(Basis(), m + Vector3(0, 0.128, 0.068)), Vector3(0.150, 0.052, 0.044), 0.010, dk, "parlak")
	o.kutu(Transform3D(Basis(), m + Vector3(0, 0.080, 0.060)), Vector3(0.060, 0.060, 0.16), 0.010, dk.darkened(0.2), "parlak")
	for z: float in [0.010, 0.042]:
		o.kutu(Transform3D(Basis(), m + Vector3(0, 0.142, z)), Vector3(0.140, 0.030, 0.010), 0.002, Color("b4b8bc"), "parlak")
	o.boru(m + Vector3(0, 0.080, 0.13), m + Vector3(0, 0.080, 0.185), 0.013, Color("c4c8cc"), "parlak", 12)
	o.boru(m + Vector3(-0.085, 0.118, 0.178), m + Vector3(0.085, 0.042, 0.178), 0.0065, Color("c4c8cc"), "parlak", 9)
	for e: float in [-1.0, 1.0]:
		o.torna(Transform3D(Basis(), m + Vector3(e * 0.085, 0.080 - e * 0.038 - 0.011, 0.178)), [[0.0, 0.0], [0.010, 0.004], [0.011, 0.012], [0.0, 0.022]], Color("c4c8cc"), 10, "parlak")
	# tablada çekiç, talaş, cam kavanozda çiviler
	var ck := Transform3D(Basis(Vector3.UP, 0.5), c + Vector3(-0.28, 0.915, 0.20))
	o.boru(ck * Vector3(-0.15, 0, 0), ck * Vector3(0.13, 0, 0), 0.0125, Color("b8824c"), "mat", 10)
	o.kutu(ck * Transform3D(Basis(), Vector3(0.142, 0.002, -0.004)), Vector3(0.030, 0.030, 0.112), 0.008, Color("6a6e72"), "parlak")
	for k in 2:
		var kv := c + Vector3(0.72, 0.900, -0.22 + k * 0.13)
		for q in 16:
			var a := rng.randf() * TAU
			var u := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.006, 0.030)
			o.boru(kv + u + Vector3(0, 0.008, 0), kv + u * 0.4 + Vector3(rng.randf_range(-0.012, 0.012), rng.randf_range(0.045, 0.072), rng.randf_range(-0.012, 0.012)), 0.0022, Color("8f9498") if k == 0 else Color("b8923c"), "parlak", 5)
		o.torna(Transform3D(Basis(), kv), [[0.0, 0.002], [0.040, 0.002], [0.042, 0.010], [0.042, 0.086], [0.034, 0.098], [0.034, 0.108]], Color(0.90, 0.96, 1.0, 0.22), 20, "cam")
		o.torna(Transform3D(Basis(), kv + Vector3(0, 0.104, 0)), [[0.036, 0.0], [0.037, 0.018], [0.0, 0.020]], Color("a83228"), 18, "parlak")
	o.kur(s)


## Girişin solundaki teşhir masası (0,8 x 0,6): tornalı ayaklar, etek tahtası, fiyat ayağı, elektrik fişi
static func teshir_masasi(s: Node3D, c: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	var ah := Color("82592f")
	o.golge(c, 0.0, 0.74, 0.54, 0.55, 0.18)
	o.kutu(Transform3D(Basis(), c + Vector3(0, 0.872, 0)), Vector3(0.84, 0.036, 0.64), 0.014, ah, "parlak")
	o.kutu(Transform3D(Basis(), c + Vector3(0, 0.846, 0)), Vector3(0.79, 0.018, 0.59), 0.006, ah.darkened(0.2))
	for z: float in [-1.0, 1.0]:
		o.kutu(Transform3D(Basis(), c + Vector3(0, 0.785, z * 0.255)), Vector3(0.68, 0.105, 0.022), 0.006, ah.darkened(0.08))
	for x: float in [-1.0, 1.0]:
		o.kutu(Transform3D(Basis(), c + Vector3(x * 0.350, 0.785, 0)), Vector3(0.022, 0.105, 0.48), 0.006, ah.darkened(0.12))
		for z: float in [-1.0, 1.0]:
			var p := c + Vector3(x * 0.345, 0, z * 0.250)
			o.kutu(Transform3D(Basis(), p + Vector3(0, 0.77, 0)), Vector3(0.058, 0.142, 0.058), 0.006, ah.darkened(0.1))
			o.torna(Transform3D(Basis(), p), [[0.0, 0.0], [0.017, 0.0], [0.021, 0.018], [0.015, 0.050], [0.020, 0.120], [0.026, 0.330], [0.024, 0.520], [0.017, 0.580], [0.029, 0.606], [0.029, 0.622], [0.018, 0.644], [0.026, 0.700]], ah.darkened(0.1), 14, "parlak")
	o.kutu(Transform3D(Basis(), c + Vector3(0.0, 0.250, 0)), Vector3(0.66, 0.020, 0.47), 0.006, ah.darkened(0.18))
	for k in 3:      # alt rafta laminasyon film kutuları
		o.kutu(Transform3D(Basis(Vector3.UP, 0.08 * (k - 1)), c + Vector3(-0.08, 0.294 + k * 0.068, 0.0)), Vector3(0.36, 0.064, 0.26), 0.004, [Color("dcd4bc"), Color("c8d0d4"), Color("dcd4bc")][k])
		o.kutu(Transform3D(Basis(Vector3.UP, 0.08 * (k - 1)), c + Vector3(-0.08, 0.294 + k * 0.068, 0.0)), Vector3(0.362, 0.022, 0.262), 0.002, Color("2f66a8"))
	o.kur(s)
