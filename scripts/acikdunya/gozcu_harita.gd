extends Control
## GÖZCÜ HARİTA KATMANI: büyük haritanın (WorldMap, M) üstüne biner; WorldMap'e dokunmaz, onun dönüşümünü okur.
## Açılmamış yerler eskimiş kâğıtla örtülür; gözcü noktasından bakılan daire açılır, içindeki yapıların adı, yan görevler ve
## bütün gözcü noktaları işaretlenir. Oyuncunun çevresi, hedef ve seçenekler her zaman açıktır.
## Arayüz: const GozcuHarita := preload("res://scripts/acikdunya/gozcu_harita.gd")
##         GozcuHarita.ekle(harita: WorldMap, ortu := true) -> Control      hud.open_world_map'te add_child(_world_map)'ten sonra

const Gozcu := preload("res://scripts/acikdunya/gozcu_noktasi.gd")
const DELIK := 32
const OYUNCU_R := 95.0           # oyuncunun çevresinde her zaman açık yarıçap (dünya m)
const HEDEF_R := 60.0
const RENK_IS := Color("e0a020")
const RENK_NOKTA := Color("2c6a94")

const ORTU := "
shader_type canvas_item;
uniform vec2 kaydir;
uniform float olcek = 1.0;
uniform vec2 harita = vec2(2267.0, 1600.0);
uniform vec3 delik[32];
uniform int delik_n = 0;
uniform vec4 kagit : source_color = vec4(0.80, 0.72, 0.55, 1.0);
varying vec2 vp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { vp = VERTEX; }
void fragment() {
	vec2 m = (vp - kaydir) / olcek;
	float n = gur(m * 0.030) * 0.55 + gur(m * 0.085) * 0.30 + gur(m * 0.24) * 0.15;
	float a = 1.0;
	for (int i = 0; i < delik_n; i++) {
		float r = delik[i].z;
		a = min(a, smoothstep(r * 0.86, r * 1.08 + 6.0, distance(m, delik[i].xy) + (n - 0.5) * min(r * 0.35, 42.0)));
	}
	float ic = step(0.0, m.x) * step(0.0, m.y) * step(m.x, harita.x) * step(m.y, harita.y);
	vec3 c = kagit.rgb * (0.86 + 0.24 * n);
	c *= 1.0 - 0.22 * smoothstep(0.35, 0.02, abs(a - 0.5));      /* yırtık kenar gölgesi */
	COLOR = vec4(c, a * 0.96 * ic);
}
"
static var _golgelendirici: Shader

var harita: WorldMap
var _ortu: ColorRect
var _mat: ShaderMaterial
var _nokta: Array = []           # [{"id", "px", "acik"}]
var _isaret: Array = []
var _son := Vector3.INF


## Katmanı açık haritaya ekler. ortu = false: yalnız işaretler, örtü yok
static func ekle(h: WorldMap, ortu := true) -> Control:
	if h == null or h._view == null or h._field == null:
		return null
	var k = load("res://scripts/acikdunya/gozcu_harita.gd").new()
	k.harita = h
	k.name = "GozcuKatmani"
	h._view.add_child(k)
	k._kur(ortu)
	return k


func _kur(ortu: bool) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in Gozcu.YERLER:
		var p := Gozcu.harita_yeri(k)
		if p != Vector2.INF and MapView.inside(p):
			_nokta.append({"id": k, "px": MapView.world_pixel(p), "acik": Gozcu.acik(k)})
	_isaret = Gozcu.isaretler(get_tree())
	for m: Dictionary in _isaret:
		m["px"] = MapView.world_pixel(m["p"])
	if ortu:
		_ortu_kur()
	_guncelle()


func _ortu_kur() -> void:
	if _golgelendirici == null:
		_golgelendirici = Shader.new()
		_golgelendirici.code = ORTU
	_ortu = ColorRect.new()
	_ortu.show_behind_parent = true
	_ortu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ortu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = _golgelendirici
	_ortu.material = _mat
	add_child(_ortu)
	var d := delikler()
	_mat.set_shader_parameter("harita", Vector2(MapView.W, MapView.H))
	_mat.set_shader_parameter("delik_n", d.size())
	var dolu := PackedVector3Array(d)
	dolu.resize(DELIK)
	_mat.set_shader_parameter("delik", dolu)


## Örtüdeki açıklıklar (harita pikseli x, y, yarıçap)
func delikler() -> Array:
	var d: Array = []
	var ekle_ := func(px: Vector2, r: float) -> void:
		if d.size() < DELIK:
			d.append(Vector3(px.x, px.y, r / MapView.MPP))
	ekle_.call(harita._player_px, OYUNCU_R)
	if harita._obj_px is Vector2:
		ekle_.call(harita._obj_px, HEDEF_R)
	for c: Array in harita._choice_px:
		ekle_.call(c[0], HEDEF_R)
	for g: Array in Gozcu.daireler():
		ekle_.call(MapView.world_pixel(g[0]), float(g[1]))
	for m: Dictionary in harita._marks:        # gezilip deftere yazılmış yapının çevresi
		if m["seen"]:
			ekle_.call(m["px"], 45.0)
	return d


func _process(_dt: float) -> void:
	_guncelle()


func _guncelle() -> void:
	if not is_instance_valid(harita):
		return
	var o := harita._to_view(Vector2.ZERO)
	var s := Vector3(o.x, o.y, harita._scale())
	if s == _son:
		return
	_son = s
	if _mat:
		_mat.set_shader_parameter("kaydir", o)
		_mat.set_shader_parameter("olcek", s.z)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(harita):
		return
	var k := clampf(harita._zoom / 2.0, 0.8, 1.5)
	var yakin := harita._zoom >= WorldMap.NAMES_AT
	var adlar: Array = []                # yazılan adların kutuları: kule simgesi üstlerine binmesin
	# Bölge ve gezilmiş yapı adları örtünün altında yarım kalıyordu: haritanın kendi yeri ve boyuyla örtünün üstüne yazılır
	if _ortu:
		for r: Array in MapView.region_labels():
			_ad_yaz(adlar, tr(r[0]), harita._to_view(MapView.world_pixel(r[1])), int(float(r[2]) * k), Color(WorldMap.INK, 0.75), float(r[3]))
		if yakin:
			for m: Dictionary in harita._marks:
				if m["seen"]:
					_ad_yaz(adlar, tr(m["name_key"]), harita._to_view(m["px"]) + Vector2(0, -14), int(14 * k), WorldMap.INK)
	for m: Dictionary in _isaret:
		var p := harita._to_view(m["px"])
		if m["tur"] == "yapi":
			if m["gorulen"]:
				continue
			# Uzaktan görülmüş, henüz gezilmemiş yapı: "?" yerine adı ve içi boş halka
			draw_circle(p, 8.5, WorldMap.PAPER)
			draw_arc(p, 6.0, 0.0, TAU, 20, Color("9a3a2a"), 2.0, true)
			if yakin:
				_ad_yaz(adlar, m["ad"], p + Vector2(0, -14), int(14 * k), Color(WorldMap.INK, 0.9))
		else:
			_is_simgesi(p, bool(m["gorulen"]))
			if yakin and String(m["ad"]) != "":
				_ad_yaz(adlar, m["ad"], p + Vector2(0, 20), int(13 * k), Color("7a4a08"))
	var kagit := Rect2(harita._to_view(Vector2.ZERO), Vector2(MapView.W, MapView.H) * harita._scale())
	for n: Dictionary in _nokta:
		var p := harita._to_view(n["px"])
		var ad_ := "" if bool(n["acik"]) or not yakin else Gozcu.ad(n["id"])
		var s := _simge_yeri(p, kagit, adlar, ad_, int(13 * k))
		if s.distance_to(p) > 26.0:
			draw_line(p, s + (p - s).normalized() * 12.0, WorldMap.INK, 1.4, true)
			draw_circle(p, 2.4, WorldMap.INK)
		_kule_simgesi(s, bool(n["acik"]))
		adlar.append(Rect2(s - Vector2(9, 12), Vector2(18, 24)))
		if ad_ != "":
			_ad_yaz(adlar, ad_, s + Vector2(0, -20 if s.y <= p.y else 22), int(13 * k), RENK_NOKTA)


func _ad_yaz(adlar: Array, yazi: String, p: Vector2, fs: int, renk: Color, aci := 0.0) -> void:
	harita._label(self, yazi, p, fs, renk, aci)
	adlar.append(_ad_kutusu(yazi, p, fs, aci))


func _ad_kutusu(yazi: String, p: Vector2, fs: int, aci := 0.0) -> Rect2:
	var b := harita._font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
	var y := Vector2(absf(cos(aci)) * b + absf(sin(aci)) * fs * 0.5, absf(sin(aci)) * b + absf(cos(aci)) * fs * 0.5) + Vector2(2, 1)
	return Rect2(p - y, y * 2.0)


## Kule simgesinin yeri: noktanın üstü; orada ad varsa ya da harita bitiyorsa altı, daha yukarısı, yanları
func _simge_yeri(p: Vector2, kagit: Rect2, adlar: Array, ad_: String, fs: int) -> Vector2:
	for o: Vector2 in [Vector2(0, -24), Vector2(0, 24), Vector2(0, -42), Vector2(0, 42), Vector2(26, 0), Vector2(-26, 0), Vector2(30, -30), Vector2(-30, 30)]:
		var s := p + o
		var r := Rect2(s - Vector2(9, 12), Vector2(18, 24))
		if not kagit.encloses(r):
			continue
		if ad_ != "":
			r = r.merge(_ad_kutusu(ad_, s + Vector2(0, -20 if o.y <= 0.0 else 22), fs))
		if not adlar.any(func(a: Rect2) -> bool: return a.intersects(r)):
			return s
	return p + Vector2(0, -24 if kagit.has_point(p - Vector2(0, 36)) else 24)


## Yan görev: ucu kıvrık küçük kâğıt; bitmişse soluk
func _is_simgesi(p: Vector2, bitti: bool) -> void:
	var c := Color(RENK_IS, 0.45 if bitti else 1.0)
	var u := PackedVector2Array([p + Vector2(-6, -8), p + Vector2(4, -8), p + Vector2(7, -5), p + Vector2(7, 8), p + Vector2(-6, 8)])
	draw_colored_polygon(u, c)
	u.append(u[0])
	draw_polyline(u, WorldMap.INK, 1.6, true)
	for y: float in [-3.0, 0.5, 4.0]:
		draw_line(p + Vector2(-3, y), p + Vector2(4, y), Color(WorldMap.INK, 0.7), 1.2)


## Gözcü noktası: mazgallı kule; açılmışsa dolu, açılmamışsa kâğıt renginde
func _kule_simgesi(p: Vector2, dolu: bool) -> void:
	var g := PackedVector2Array([Vector2(-6, 11), Vector2(-5, -3), Vector2(-8, -5), Vector2(-8, -11), Vector2(-5, -11), Vector2(-5, -8), Vector2(-1.5, -8),
		Vector2(-1.5, -11), Vector2(1.5, -11), Vector2(1.5, -8), Vector2(5, -8), Vector2(5, -11), Vector2(8, -11), Vector2(8, -5), Vector2(5, -3), Vector2(6, 11)])
	for i in g.size():
		g[i] += p
	draw_colored_polygon(g, RENK_NOKTA if dolu else WorldMap.PAPER)
	g.append(g[0])
	draw_polyline(g, WorldMap.INK, 1.6, true)
	draw_circle(p + Vector2(0, 3), 1.8, WorldMap.PAPER if dolu else WorldMap.INK)
