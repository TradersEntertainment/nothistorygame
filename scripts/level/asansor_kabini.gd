extends Node3D
## Büro'nun saha asansörünün içi: ceviz lambri, pirinç kafes, yıl düğmeleri, ayna, tutamak, damalı zemin, sütlü cam lamba.
## İbre (kapının ve aynanın üstünde) yılı gösterir; kabin giderken kafesin ardından yılların katları akar.
## Sıfır noktası kabin zemininin ortasıdır, kapı +x yanındadır. Model: arac/buro_kapi/kabin.py (ölçüler oradakiyle AYNI olmalı).

const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const YilMasasi := preload("res://scripts/level/yillar_masasi.gd")
const KLASOR := "res://assets/models/buro_kapi/"
const YILLAR := [-2560, -776, -44, 1215, 1347, 1453, 1455, 1492, 1517, 1687, 1769, 1789, 1815, 1903, 1914, 1945, 1969, 1989, 2026, 2150]
const ACI := 81.0                                  # kadranda ilk ve son yılın açısı
const IBRE_ON := Vector3(0.638, 2.680, 0.0)        # kapının üstü
const IBRE_ARKA := Vector3(-0.780, 2.590, 0.0)     # aynanın üstü
const KAFES := Vector3(0.625, 0.0, -0.86)
const TOPLU := 0.12                                # iç kapı açıkken katlandığı pay
const AYNA := Vector2(0.835, 1.322)

const KUYU := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D levha : source_color, filter_linear_mipmap, repeat_disable;
uniform float kat = 18.0;
uniform float hiz = 0.0;
uniform vec3 isik : source_color = vec3(1.0, 0.85, 0.62);
const float H = 2.6;
const float DERIN = 0.34;
varying vec3 yer;
varying vec3 goz;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 cag(float k) {
	if (k < 2.5) return vec3(1.0, 0.76, 0.40);
	if (k < 8.5) return vec3(1.0, 0.52, 0.20);
	if (k < 13.5) return vec3(1.0, 0.80, 0.52);
	if (k < 18.5) return vec3(0.72, 0.86, 1.0);
	return vec3(0.35, 0.95, 1.0);
}
vec3 duvar(vec2 p, float px) {
	float f = kat + p.y / H;
	float k = floor(f);
	float v = (f - k) * H;
	// tuğla
	vec2 t = vec2(p.x / 0.215, (k * H + v) / 0.072);
	t.x += 0.5 * mod(floor(t.y), 2.0);
	vec2 b = abs(fract(t) - 0.5);
	float derz = smoothstep(0.46 - px * 3.0, 0.485, b.x) + smoothstep(0.40 - px * 9.0, 0.46, b.y);
	float ton = h2(floor(t));
	vec3 c = mix(vec3(0.150, 0.066, 0.040), vec3(0.235, 0.112, 0.066), ton) * (0.75 + 0.5 * gur(p * vec2(9.0, 9.0) + k * 7.0));
	c = mix(c, vec3(0.105, 0.088, 0.070), clamp(derz, 0.0, 1.0) * 0.8);
	// kat döşemesi: çelik kiriş ve perçinler
	if (v < 0.30) {
		float g = 0.5 + 0.5 * sin((v / 0.30) * 3.14159);
		c = vec3(0.070, 0.085, 0.085) * (0.6 + 0.9 * g) * (0.8 + 0.4 * gur(p * 14.0));
		float pr = length(vec2(fract(p.x / 0.13) - 0.5, (v - 0.15) / 0.13));
		c = mix(vec3(0.20, 0.19, 0.16), c, smoothstep(0.10, 0.16, pr));
		c = mix(c, vec3(0.36, 0.24, 0.09), smoothstep(0.262, 0.270, v));
	}
	// katın ışıklı kemerli penceresi: her çağın ışığı kendi renginde
	vec2 w = vec2(p.x - 0.30, v - 1.05);
	float ust = 0.95;
	float d = w.y > ust ? length(vec2(w.x, w.y - ust)) - 0.27 : max(abs(w.x) - 0.27, -w.y);
	vec3 cr = cag(k);
	c += cr * 0.16 * exp(-max(d, 0.0) * 7.0);
	if (d < 0.0) {
		vec2 q = abs(fract(vec2(w.x / 0.18, w.y / 0.27) + 0.5) - 0.5);
		float kayit = 1.0 - smoothstep(0.035, 0.050, min(q.x, q.y * 1.5));
		vec3 cam = cr * (0.55 + 0.45 * gur(vec2(w.x * 7.0, w.y * 4.0) + k * 3.7)) * (0.75 + 0.35 * smoothstep(1.2, 0.0, w.y));
		c = mix(cam * 0.95, vec3(0.055, 0.035, 0.022), kayit);
	}
	c = mix(vec3(0.33, 0.22, 0.10) * (0.8 + 0.4 * gur(p * 20.0)), c, smoothstep(0.018, 0.024, abs(d - 0.012)));
	// mine yıl levhası
	vec2 l = vec2((p.x + 0.36) / 0.50, (v - 1.68) / 0.20);
	if (abs(l.x) < 0.53 && abs(l.y) < 0.57) {
		c = vec3(0.42, 0.29, 0.12);
		if (abs(l.x) < 0.5 && abs(l.y) < 0.5) {
			float n = mod(k + 200.0, 20.0);
			vec2 uv = vec2((mod(n, 4.0) + 0.5 + l.x * 0.97) / 4.0, (floor(n / 4.0) + 0.5 - l.y * 0.94) / 5.0);
			c = textureLod(levha, uv, clamp(log2(px * 2600.0), 0.0, 5.0)).rgb * 0.85;
		}
	}
	return c;
}
void vertex() {
	yer = VERTEX;
	goz = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec3 d = yer - goz;
	float t = DERIN / max(-d.z, 0.02);
	vec2 p = yer.xy + d.xy * t;
	p.y = clamp(p.y, -3.0, 7.0);
	float px = max(length(fwidth(p)), 0.0004);
	vec3 c = vec3(0.0);
	float s = clamp(hiz * 0.013, 0.0, 0.42);
	for (int i = 0; i < 6; i++) {
		c += duvar(p + vec2(0.0, (float(i) / 5.0 - 0.5) * s * H), px);
	}
	c /= 6.0;
	// kafesin hemen ardı kabin ışığını alır, yukarı ve aşağı doğru kararır
	float ko = exp(-pow(abs(p.y - 1.75) * 0.62, 2.0)) * exp(-pow(abs(p.x) * 0.55, 2.0));
	ALBEDO = c * isik * (0.35 + 1.05 * ko);
}
"""

var acik := false          # koridor kapısı açık mı (kapalıyken dışarıdan görünmez, çizilmez)
var kat := 18.0            # kafesin ardındaki kat (YILLAR sırası, ara değer olabilir)
var _hedef := 18.0         # ibrenin gösterdiği yer
var _ib := 18.0
var _ibhiz := 0.0
var _titre := 0.0
var _on: Node3D
var _arka: Node3D
var _kafes: Node3D
var _kuyu: ShaderMaterial
var _ayna: Mirror
var _eski := 18.0


static func hazir() -> bool:
	return ResourceLoader.exists(KLASOR + "kabin.glb") and ResourceLoader.exists(KLASOR + "kabin_doku.jpg")


## "MÖ 44", "1453", "9 NİSAN 1453" -> YILLAR sırası (ara yıl iki komşunun arasına düşer); okunamazsa -1
static func sira(metin: String) -> float:
	var y := metin.split(" ")[-1].to_int()
	if y == 0:
		return -1.0
	if metin.begins_with("MÖ") or metin.begins_with("BC"):
		y = -y
	for i in YILLAR.size():
		if y <= int(YILLAR[i]):
			if i == 0 or y == int(YILLAR[i]):
				return float(i)
			return i - 1 + float(y - int(YILLAR[i - 1])) / float(int(YILLAR[i]) - int(YILLAR[i - 1]))
	return YILLAR.size() - 1.0


func kur() -> void:
	name = "AsansorKabini"
	var kok := SahneAc.ornek(KLASOR + "kabin.glb")
	var mal := YilMasasi._malzeme("kabin")
	var ag := {}
	for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		ag[String(mi.name)] = mi.mesh
	kok.free()
	_parca(self, ag.get("kabin"), mal)
	_kafes = Node3D.new()
	_kafes.position = KAFES
	_kafes.scale.z = TOPLU
	add_child(_kafes)
	_parca(_kafes, ag.get("kafes"), mal)
	_on = Node3D.new()
	_on.position = IBRE_ON
	add_child(_on)
	_parca(_on, ag.get("ibre"), mal)
	_arka = Node3D.new()
	_arka.position = IBRE_ARKA
	add_child(_arka)
	_parca(_arka, ag.get("ibre"), mal).rotation.y = PI
	var cam := StandardMaterial3D.new()
	cam.albedo_color = Color("fff1d2")
	cam.emission_enabled = true
	cam.emission = Color("ffe2b0")
	cam.emission_energy_multiplier = 1.1
	if ag.has("cam"):
		_parca(self, ag["cam"], cam)
	# Kafesin ardı: asansör kuyusu, derinliği gölgelendiricide
	_kuyu = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = KUYU
	_kuyu.shader = sh
	_kuyu.set_shader_parameter("levha", load(KLASOR + "levha.jpg"))
	for s: float in [-1.0, 1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.50, 1.62)
		q.mesh = qm
		q.position = Vector3(-0.05, 1.79, s * 0.985)
		q.rotation.y = PI if s > 0.0 else 0.0
		q.material_override = _kuyu
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
	_ayna = Mirror.make(self, AYNA, Vector3(-0.788, 1.781, 0.0), Vector3.RIGHT)
	_ayna.oran = 0.8
	_ayna.dik = true
	(_ayna._glass.material_override as ShaderMaterial).set_shader_parameter("dik", true)
	_ayna.visible = false
	visible = false
	_yaz()


func _parca(ust: Node3D, ag: Mesh, mal: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ag
	mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi


## İbre yıla gider (yazı okunmuyorsa yerinde kalır)
func goster(metin: String) -> void:
	var i := sira(metin)
	if i >= 0.0:
		_hedef = i


## İç kapı: pirinç kafes yandan uzanır ya da katlanır
func kafes(kapali: bool, sn: float) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_kafes, "scale:z", 1.0 if kapali else TOPLU, sn)


## Kabin gider: katlar akar, ibre onlarla döner, istenen yılda yavaşlar
func git(metin: String, sn: float) -> void:
	var son := sira(metin)
	if son < 0.0:
		son = 18.0
	var ilk := 0.0 if son > 9.5 else 19.0
	kat = ilk
	_eski = ilk
	_hedef = ilk
	_titre = 1.0
	var tw := create_tween()
	tw.tween_method(_kat_ver, ilk, son, sn).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_titre", 0.0, 0.3)
	await get_tree().create_timer(sn, false).timeout


func _kat_ver(k: float) -> void:
	kat = k
	_hedef = k


func isik(renk: Color) -> void:
	_kuyu.set_shader_parameter("isik", renk)


func _yaz() -> void:
	var a := deg_to_rad(lerpf(-ACI, ACI, _ib / (YILLAR.size() - 1.0)))
	_on.rotation.x = a
	_arka.rotation.x = -a


func _process(dt: float) -> void:
	var k := get_viewport().get_camera_3d()
	if k == null:
		return
	var l := to_local(k.global_position)
	var icte := absf(l.x) < 1.0 and absf(l.z) < 1.02 and l.y > -0.2 and l.y < 3.2
	visible = acik or icte
	_ayna.visible = visible and l.x > -0.72 and l.length() < 6.5
	if not visible:
		_ib = _hedef
		_ibhiz = 0.0
		return
	# İbre: yaylı, hafif salınır
	dt = minf(dt, 0.05)
	_ibhiz += ((_hedef - _ib) * 260.0 - _ibhiz * 20.0) * dt
	_ib = clampf(_ib + _ibhiz * dt, -0.3, YILLAR.size() - 0.7)
	if _titre > 0.0:
		_ib += sin(Time.get_ticks_msec() * 0.055) * 0.05 * _titre
	_yaz()
	_kuyu.set_shader_parameter("kat", kat)
	_kuyu.set_shader_parameter("hiz", absf(kat - _eski) / maxf(dt, 0.001))
	_eski = kat
