extends Node
## Dok: oyuncunun gösterdiği şişe (Player.show_prop) kapaksız uzanır, hedefin üstünde eğilir, içindeki incecik akar, sonra doğrulur.
## Kurulum: player.show_prop("cologne", 3.6); Dok.kur(player, kapagin_yeri, {"iz": fici})      # beklemek için: await Dok.kur(…).bitti
## Ayarlar (AYAR): bekle (şişe elde görünene dek), el (bileğin ilk yeri), uzan (kolun en çok boyu), yuk (ağzın hedefe yüksekliği),
##   pay (akışın hedefin ortasından kayabileceği yer, m), egim (ağzın yere bakması 0–1), sn (akma), kalin (akış yarıçapı), renk, ses,
##   kapak (şişe boyunun bu payından üstü kapaktır, çıkarılır; 1: kapağı yok), iz (ıslaklığın bağlandığı düğüm; yoksa iz kalmaz), iz_boy
##   Kol omuzdan uzanır, şişe ön kolun burgusuyla eğilir: eşyayı tek başına döndürmek kolu ters çeviriyordu.

signal bitti

const SagTut := preload("res://scripts/player/sag_tut.gd")
const AYAR := {"bekle": 0.7, "el": Vector3(0.08, 0.0, -0.4), "uzan": 0.95, "yuk": 0.13, "pay": 0.16, "egim": 0.14, "sn": 1.6, "kalin": 0.0045,
	"renk": Color(0.95, 0.97, 0.78, 0.6), "ses": ["dok", -15.5, 1.28], "kapak": 0.82, "iz": null, "iz_boy": 0.26}
const DON_SN := 0.45
const BURGU_EN := 165          # ön kolun en çok burgusu (derece)
const ISLAK := 0.62            # ıslak yerin koyuluğu
const KURU_SN := 40.0
const HALKA := 8
const BOGUM := 18

var player: Player
var hedef := Vector3.ZERO
var a := {}
var _sise: Node3D
var _agiz := Vector3.ZERO      # şişenin yerelinde
var _el := Vector3.ZERO
var _el0: Transform3D
var _bag: Transform3D          # şişenin eldeki yeri


static func kur(oyuncu: Player, nereye: Vector3, ayar := {}) -> Node:
	var d := new()
	d.name = "Dok"
	d.player = oyuncu
	d.hedef = nereye
	d.a = AYAR.merged(ayar, true)
	oyuncu.add_child(d)
	return d


func _ready() -> void:
	_sise = player._prop_item
	if is_instance_valid(_sise) and not Stage.fast():
		_kapaksiz()
	await get_tree().create_timer(0.05 if Stage.fast() else float(a["bekle"]), false).timeout
	if is_instance_valid(_sise) and player.hand != null and not Stage.fast():
		_el0 = player.hand.transform
		_bag = _el0.affine_inverse() * _sise.transform
		await _dok()
	bitti.emit()
	queue_free()


## Kapak ağdan çıkarılır (şişe tek parça model): kapağı takılı şişeden sıvı akıyordu
func _kapaksiz() -> void:
	var kb: AABB = SagTut.kutu(_sise)
	var sinir := kb.position.y + kb.size.y * float(a["kapak"])
	_agiz = Vector3(kb.get_center().x, sinir, kb.get_center().z)
	if float(a["kapak"]) >= 1.0:
		return
	var ters := _sise.global_transform.affine_inverse()
	for mi: MeshInstance3D in _sise.find_children("*", "MeshInstance3D", true, false):
		if mi.visible and mi.mesh is ArrayMesh:
			mi.mesh = _kes(mi.mesh, ters * mi.global_transform, sinir)


static func _kes(ag: ArrayMesh, x: Transform3D, sinir: float) -> ArrayMesh:
	var yeni := ArrayMesh.new()
	for s in ag.get_surface_count():
		var d := ag.surface_get_arrays(s)
		var p: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(p.size()))
		var kalan := PackedInt32Array()
		var ust := PackedByteArray()
		ust.resize(p.size())
		var ters := x.affine_inverse()
		for i in p.size():      # sınırın üstündeki köşe sınıra iner: ağız düz kesilir (testere dişi gibi kalıyordu)
			var q := x * p[i]
			if q.y > sinir:
				ust[i] = 1
				p[i] = ters * Vector3(q.x, sinir, q.z)
		for i in range(0, ix.size(), 3):
			if ust[ix[i]] + ust[ix[i + 1]] + ust[ix[i + 2]] < 3:
				kalan.append_array([ix[i], ix[i + 1], ix[i + 2]])
		if kalan.is_empty():
			continue
		d[Mesh.ARRAY_VERTEX] = p
		d[Mesh.ARRAY_INDEX] = kalan
		yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		yeni.surface_set_material(yeni.get_surface_count() - 1, ag.surface_get_material(s))
	return yeni if yeni.get_surface_count() > 0 else ag


## Bilek w'de, kol omuzdan uzanmış, ön kol b derece burulmuşken şişenin yeri
func _poz(w: Vector3, b: float) -> Transform3D:
	var z := (SagTut.OMUZ - w).normalized()
	var q := Quaternion((_el0.basis * Vector3.BACK).normalized(), z)
	return Transform3D(Basis(z, deg_to_rad(b)) * Basis(q) * _el0.basis, w) * _bag


## Ağzı yeterince yere bakana dek burulur (bakış açısına göre değişir)
func _burgu() -> int:
	var asagi := player.camera.global_basis.inverse() * Vector3.DOWN
	for b in range(0, BURGU_EN, 5):
		if _poz(_el, b).basis.y.normalized().dot(asagi) >= float(a["egim"]):
			return b
	return BURGU_EN


## Bilek, şişenin ağzı hedefin üstüne gelecek yere uzanır (kolun yettiği kadar)
func _uzat(b: float) -> void:
	var c := player.camera
	for i in 5:
		_el += c.to_local(hedef + Vector3.UP * float(a["yuk"])) - _poz(_el, b) * _agiz
		var u: Vector3 = _el - SagTut.OMUZ
		_el = SagTut.OMUZ + u.limit_length(float(a["uzan"]))


func _git(k0: float, k1: float, b: int) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(_sise):
			_sise.transform = _poz(_el0.origin.lerp(_el, smoothstep(0.0, 0.8, k)), b * smoothstep(0.15, 1.0, k)), k0, k1, DON_SN)
	await tw.finished


func _dok() -> void:
	_el = a["el"]
	_uzat(_burgu())
	var b := _burgu()
	_uzat(b)
	await _git(0.0, 1.0, b)
	if not is_instance_valid(_sise):
		return
	var s: Array = a["ses"]
	Audio.sfx(s[0], s[1], s[2])
	# Akış ağızdan düşer; hedefin ağza yakın yerine değer
	var bas := _sise.to_global(_agiz)
	var yan := Vector3(bas.x - hedef.x, 0, bas.z - hedef.z).limit_length(float(a["pay"]))
	var son := hedef + yan
	var ak := MeshInstance3D.new()
	ak.mesh = _akis_ag(son - bas, float(a["kalin"]))
	ak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = _golge()
	m.set_shader_parameter("renk", a["renk"])
	m.set_shader_parameter("bas", 0.0)      # geçiş (tween) ancak değeri olan ayarda kurulur
	m.set_shader_parameter("son", 0.0)
	ak.material_override = m
	add_child(ak)
	ak.global_position = bas
	var t := sqrt(2.0 * maxf(0.05, bas.y - son.y) / 9.8)
	var tw := create_tween()
	tw.tween_property(m, "shader_parameter/bas", 1.0, t)
	await tw.finished
	if is_instance_valid(a["iz"]):
		_islat(a["iz"], hedef.lerp(son, 0.5), float(a["iz_boy"]))
	await get_tree().create_timer(float(a["sn"]), false).timeout
	tw = create_tween()
	tw.tween_property(m, "shader_parameter/son", 1.0, t)
	if is_instance_valid(_sise):
		await _git(1.0, 0.0, b)
	ak.queue_free()


## Islanan yer koyulaşır, hiçbir ışıkta açılmaz (ışıklı leke gece ay ışığında koyu barutun üstünde süt gibi açık mavi duruyordu)
static func _islat(ust: Node, yer: Vector3, boy: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Vfx._puddle_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0, 0, 0, 0.0)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	mi.global_transform = Transform3D(Basis.from_scale(Vector3(boy, 1.0, boy)), yer + Vector3.UP * 0.012)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", ISLAK, 0.8)      # sıvı değdikçe yayılır
	tw.tween_interval(KURU_SN * 0.6)
	tw.tween_property(m, "albedo_color:a", 0.0, KURU_SN * 0.4)
	tw.tween_callback(mi.queue_free)


## Ağızdan d kadar öteye düşen ince akış: düştükçe hızlanır, incelir. UV.y: 0 ağız, 1 dip
static func _akis_ag(d: Vector3, kalin: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in BOGUM + 1:
		var t := float(j) / BOGUM
		var c := Vector3(d.x * t, d.y * t * t, d.z * t)
		var teg := Vector3(d.x, 2.0 * d.y * t - 0.02, d.z).normalized()
		var x := teg.cross(Vector3.RIGHT if absf(teg.x) < 0.8 else Vector3.BACK).normalized()
		var y := teg.cross(x)
		for i in HALKA + 1:
			var n := x * cos(TAU * i / HALKA) + y * sin(TAU * i / HALKA)
			st.set_normal(n)
			st.set_uv(Vector2(float(i) / HALKA, t))
			st.add_vertex(c + n * kalin * lerpf(1.0, 0.55, sqrt(t)))
	for j in BOGUM:
		for i in HALKA:
			var q := j * (HALKA + 1) + i
			for k: int in [q, q + 1, q + HALKA + 1, q + 1, q + HALKA + 2, q + HALKA + 1]:
				st.add_index(k)
	return st.commit()


static var _sh: Shader
static func _golge() -> Shader:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec4 renk : source_color = vec4(1.0);
uniform float bas = 0.0;
uniform float son = 0.0;
void vertex() {
	VERTEX += NORMAL * sin(UV.y * 40.0 - TIME * 30.0) * 0.0009 * UV.y;
}
void fragment() {
	if (UV.y > bas || UV.y < son) discard;
	float kenar = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = renk.rgb;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	ALPHA = renk.a * mix(0.55, 1.0, kenar);
}
"""
	return _sh
