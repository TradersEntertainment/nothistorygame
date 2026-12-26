extends Node3D
## KUBBE ALEVİ: kubbenin eteğinden doğup tepesine yürüyen, orada toplanıp göğe yükselen kızıl ışık (kayıtlardaki Ayasofya ışığı;
## yanan kubbe, kutsal ateş, kule tepesi yangını için de). Kasnak pencereleri tutuşur, alev halkası daralarak çıkar, ardında kor kalır,
## lambası çevredeki yüzlere ve çatılara vurur.
## Kurulum: var a := KubbeAlevi.kur(ust, eteğin ortası, {"yari": 11.17, "basik": 0.424}); a.basla(11.0)  ya da her karede a.yuru(0..1)
## Ayarlar: yari (kubbe yarıçapı), basik (yükseklik/yarıçap), kasnak {pencere, yari, alt, ust} (yoksa penceresiz), son (ışığın vardığı
##   yer, eteğe göre), bakan (ışığın doğduğu yan: kubbeden seyirciye yön), lamba (en güçlü hâli), menzil,
##   ek [{yer, guc, menzil}] (uzaktaki kalabalığa düşen kızıllık; yer eteğe göre)

const Flame := preload("res://scripts/level/flame.gd")

const ORTAK := """
float h3(vec3 p) { p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3)); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float alev(vec3 p) { return n3(p) * 0.6 + n3(p * 2.1 + 5.3) * 0.28 + n3(p * 4.3 + 1.7) * 0.12; }
vec3 renk(float k) {
	vec3 c = mix(vec3(0.42, 0.02, 0.015), vec3(0.93, 0.16, 0.04), smoothstep(0.0, 0.42, k));
	c = mix(c, vec3(1.0, 0.50, 0.14), smoothstep(0.38, 0.74, k));
	return mix(c, vec3(1.0, 0.88, 0.62), smoothstep(0.74, 1.0, k));
}
"""
## Kurşunun üstünde yürüyen ışık: bant (0 etek, 1 tepe), önünde alev dilleri, ardında sönen kor
const ORTU := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform float bant = 0.0;
uniform float guc = 0.0;
uniform float kor = 0.0;
uniform float basik = 0.424;
varying vec3 v;
""" + ORTAK + """
void vertex() { v = VERTEX; }
void fragment() {
	vec3 y = normalize(vec3(v.x, v.y / basik, v.z));      // basık kabuk: halkayla aynı yükselti ölçüsü
	float el = asin(clamp(y.y, 0.0, 1.0)) / 1.5708;
	vec3 q = vec3(y.x * 5.0, el * 6.5 - TIME * 0.85, y.z * 5.0);
	float n = alev(q);
	float d = el - bant;
	float on = d > 0.0 ? smoothstep(0.05 + 0.42 * n * n, 0.0, d) : exp(d * mix(11.0, 5.0, n));
	float iz = kor * step(d, 0.0) * (0.25 + 0.5 * n) * smoothstep(-1.7, 0.0, d);
	float k = clamp(on * (0.55 + 0.75 * n) + iz * 0.5, 0.0, 1.0);
	// kurşunun dikişleri ışığı keser: örtü kubbenin kendisi gibi okunur
	float dikis = smoothstep(0.02, 0.10, abs(fract(atan(y.x, y.z) * 6.3662) - 0.5));
	ALBEDO = renk(k) * mix(0.78, 1.0, dikis);
	ALPHA = clamp(on * 1.15 + iz, 0.0, 0.94) * guc;
}
"""
## Bandın üstünde yükselen alev halkası: yukarı çıktıkça daralır, tepede tek alevde toplanır
const HALKA := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float bant = 0.0;
uniform float guc = 0.0;
uniform float boy = 2.0;
uniform float yari = 11.25;
uniform float yuk = 4.70;
varying vec3 w;
varying float h;
""" + ORTAK + """
void vertex() {
	float e = bant * 1.5708;
	float r = max(yari * cos(e), 0.55);
	h = VERTEX.y;
	vec3 p = vec3(VERTEX.x, 0.0, VERTEX.z) * (r + 0.22 * h * (1.0 - bant) - 0.35 * h * bant);
	p.y = yuk * sin(e) - 0.12 + h * boy;
	w = p;
	VERTEX = p;
}
void fragment() {
	float n = alev(vec3(w.x * 0.62, w.y * 0.55 - TIME * 1.9, w.z * 0.62));
	float f = (1.0 - h) * 1.15 + (n - 0.5) * 2.1 - 0.42;
	float a = smoothstep(0.0, 0.42, f) * smoothstep(0.0, 0.10, h);
	ALBEDO = renk(clamp(f * 0.95, 0.0, 1.0));
	ALPHA = a * 0.9 * guc;
}
"""
## Kasnağın pencerelerinden taşan ışık
const KASNAK := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform float guc = 0.0;
uniform float pencere = 40.0;
uniform float yari = 11.3;
uniform float orta = -1.6;
varying vec3 v;
""" + ORTAK + """
void vertex() { v = VERTEX; }
void fragment() {
	float u = abs(fract(atan(v.x, v.z) * pencere / 6.28319 + 0.5) - 0.5) * 6.28319 * yari / pencere;
	float y = v.y - orta;
	float n = alev(vec3(v.x * 0.8, v.y * 0.9 - TIME * 1.3, v.z * 0.8));
	float cam = smoothstep(0.34, 0.24, u) * smoothstep(0.80, 0.66, abs(y));
	float hale = exp(-u * 2.4) * exp(-max(abs(y - 0.35) - 0.5, 0.0) * 1.7) * (0.35 + 0.65 * n);
	ALBEDO = renk(clamp(cam * (0.62 + 0.5 * n) + hale * 0.45, 0.0, 1.0));
	ALPHA = clamp(cam * 0.96 + hale * 0.75, 0.0, 1.0) * guc;
}
"""

var yari := 11.17
var basik := 0.424
var son := Vector3(0, 8.9, 0)
var bakan := Vector3(0, 0, 1)
var lamba := 17.0
var uc: Node3D                 # ışığın yürüyen ucu (kamera ve bakışlar bunu izler)
var _m: Dictionary = {}
var _oz: Node3D
var _hale: Node3D
var _sutun: Node3D
var _lamba: OmniLight3D
var _ek: Array = []


static func kur(ust: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var a := new()
	a.visible = false
	ust.add_child(a)
	a.position = yer
	for ad: String in ["yari", "basik", "son", "bakan", "lamba"]:
		if ayar.has(ad):
			a.set(ad, ayar[ad])
	a._yap(ayar.get("kasnak", {}), float(ayar.get("menzil", 42.0)))
	for e: Dictionary in ayar.get("ek", []):
		a.ek_isik(e["yer"], e.get("guc", 2.6), e.get("menzil", 22.0))
	return a


## Flame'in haleleri gündüz söner (Flame.update_day) ve akşamın pembe göğü yarı gündüz sayılır: büyük ışığın halesi soluk kalıyordu.
## Kendi malzemesi olan hale sönmez
static func sonmez(m: GeometryInstance3D) -> GeometryInstance3D:
	return Flame.sonmez(m)


## Işıkla birlikte güçlenen lamba (aşağıdaki kalabalığın üstüne düşen kızıllık); yer eteğe göre
func ek_isik(yer: Vector3, guc := 2.6, menzil := 22.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color("ff6a44")
	l.light_energy = 0.0
	l.omni_range = menzil
	l.position = yer
	add_child(l)
	_ek.append([l, guc])


## Basık yarım küre, dış yüzü görünür (hiçbir mekânın dosyasına bağlı değil: parça tek başına taşınır)
func _kabuk(dilim: int, kat: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in dilim:
		for j in kat:
			var q: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var a := TAU * c.x / dilim
				var e := PI * 0.5 * c.y / kat
				q.append(Vector3(cos(e) * sin(a), sin(e) * basik, cos(e) * cos(a)) * yari)
			for s: int in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[s])
	return st.commit()


func _kat(ad: String, kod: String, ag: Mesh, sira: int, degerler: Dictionary) -> void:
	var sh := Shader.new()
	sh.code = kod
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = sira
	for d: String in degerler:
		m.set_shader_parameter(d, degerler[d])
	_m[ad] = m
	var mi := MeshInstance3D.new()
	mi.mesh = ag
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := yari * 1.17
	mi.custom_aabb = AABB(Vector3(-g, -yari * 0.36, -g), Vector3(g * 2.0, yari * 1.6, g * 2.0))
	add_child(mi)


func _yap(kasnak: Dictionary, menzil: float) -> void:
	var halka := SurfaceTool.new()
	halka.begin(Mesh.PRIMITIVE_TRIANGLES)
	var serit := SurfaceTool.new()
	serit.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kr: float = kasnak.get("yari", yari * 1.012)
	var y0 := Vector3(0, kasnak.get("alt", 0.0), 0)
	var y1 := Vector3(0, kasnak.get("ust", 0.0), 0)
	var n := 120
	for i in n:
		var a := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n))
		var b := Vector3(sin(TAU * (i + 1) / n), 0, cos(TAU * (i + 1) / n))
		for j in 8:
			var u0 := Vector3(0, j / 8.0, 0)
			var u1 := Vector3(0, (j + 1) / 8.0, 0)
			for q: Vector3 in [a + u0, b + u1, b + u0, a + u0, a + u1, b + u1]:
				halka.add_vertex(q)
		for q: Vector3 in [a * kr + y0, b * kr + y1, b * kr + y0, a * kr + y0, a * kr + y1, b * kr + y1]:
			serit.add_vertex(q)
	_kat("ortu", ORTU, _kabuk(64, 20), 1, {"basik": basik})
	_kat("halka", HALKA, halka.commit(), 2, {"yari": yari * 1.007, "yuk": yari * basik * 0.992})
	if not kasnak.is_empty():
		_kat("kasnak", KASNAK, serit.commit(), 1, {"pencere": float(kasnak.get("pencere", 40)), "yari": kr, "orta": (y0.y + y1.y) * 0.5 + 0.035})
	_hale = sonmez(Flame.glow(self, Vector3(0, yari * 0.27, 0), 30.0, 0.5, Color("ff6a4a"), Color("b81c14")))      # kubbeyi saran kızıl hale
	uc = Node3D.new()
	add_child(uc)
	_oz = sonmez(Flame.glow(uc, Vector3.ZERO, 4.6, 2.0, Color("ffe0bc"), Color("ff4a24")))
	_sutun = sonmez(Flame.glow(uc, Vector3.ZERO, 1.0, 0.95, Color("ffc09a"), Color("ff4426")))      # göğe uzanan ince iz
	_lamba = OmniLight3D.new()
	_lamba.light_color = Color("ff5a34")
	_lamba.omni_range = menzil
	_lamba.omni_attenuation = 0.8
	uc.add_child(_lamba)
	yuru(0.0)


## Kendi başına doğar, yürür, tepede kalır
func basla(sure := 11.0) -> Tween:
	visible = true
	var tw := create_tween()
	tw.tween_method(yuru, 0.0, 1.0, sure)
	return tw


## Işığın yürüyüşü (0..1): pencereler tutuşur, halka etekten tepeye çıkar, orada toplanır, göğe yükselir. Sonunda da kubbede kor,
## tepede alev kalır
func yuru(k: float) -> void:
	var o := yari / 11.17      # ölçü
	var dogus := smoothstep(0.0, 0.12, k)
	var bant := smoothstep(0.08, 0.76, k)
	var topla := smoothstep(0.66, 0.82, k)
	var yuksel := smoothstep(0.80, 1.0, k)
	var ortu: ShaderMaterial = _m["ortu"]
	ortu.set_shader_parameter("bant", bant)
	ortu.set_shader_parameter("guc", dogus * lerpf(1.0, 0.85, yuksel))
	ortu.set_shader_parameter("kor", smoothstep(0.1, 0.5, k) * lerpf(0.75, 0.9, yuksel))
	var halka: ShaderMaterial = _m["halka"]
	halka.set_shader_parameter("bant", minf(bant, 0.985))
	halka.set_shader_parameter("guc", dogus)
	halka.set_shader_parameter("boy", lerpf(lerpf(0.4, 1.9, dogus), 4.4, topla) * o)
	if _m.has("kasnak"):
		(_m["kasnak"] as ShaderMaterial).set_shader_parameter("guc", dogus * lerpf(1.0, 0.6, bant))
	var e := bant * PI * 0.5
	var halkada := bakan * yari * 1.02 * cos(e) + Vector3(0, yari * basik * 0.992 * sin(e) + 0.8 * o, 0)
	uc.position = halkada.lerp(son, yuksel)
	_oz.scale = Vector3.ONE * maxf(4.6 * o * topla, 0.01)
	_hale.scale = Vector3.ONE * lerpf(6.0, 30.0, smoothstep(0.0, 0.5, k)) * o
	_sutun.visible = yuksel > 0.02
	_sutun.scale = Vector3(1.5, lerpf(2.0, 34.0, yuksel), 1.5) * o
	_sutun.position = Vector3(0, _sutun.scale.y * 0.30, 0)
	# Lamba alevin biraz üstünde: çatıya, korkuluğa, ellere ve yüzlere kızıllık vurur; uzaklaştıkça güçlenir
	_lamba.position = Vector3(0, 2.4 * (1.0 - yuksel), 0)
	_lamba.light_energy = lerpf(0.35, 1.0, bant) * lamba * dogus
	for l: Array in _ek:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * dogus
