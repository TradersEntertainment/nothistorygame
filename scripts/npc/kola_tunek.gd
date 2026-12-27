extends Node
## Kişinin uzattığı ön kola tüneyen hayvan ya da kuş (tavuk, doğan, papağan): kol öne uzanır, baş hayvana döner, hayvan çizilen
## kolun üstünde kare kare taşınır (küçük eşya gibi ele verilince kolun üstünde, havada duruyordu).
## Kurulum: t = KolaTunek.kur(kisi, ayar) · await t.uzat() · hayvanı t.yeri(hayvan) noktasına uçur · t.kondur(hayvan) · t.birak().
## Ayarlar: VARSAYILAN.

const VARSAYILAN := {
	"yan": "l",                          # hangi kol: "l" / "r" (rig.arm_l / arm_r)
	"kol": Vector3(-0.95, 0.0, 0.32),    # üst kolun açısı (radyan; z dışa doğru: hayvan kişinin yüzünü örtmesin)
	"dirsek": -0.7,
	"bas": Vector3(0.12, 0.4, 0.0),      # hayvana bakan baş (y tünediği yana)
	"sure": 0.35,
	"oran": 0.62,                        # dirsekten ele doğru tünediği yer (0..1)
	"kalin": 0.012,                      # kol kemiğinden pençenin bastığı yere (m; ince çocuk kolu 0,012, yetişkin 0,03)
	"donuk": 0.7,                        # hayvanın kişinin baktığı yönden sapması (radyan)
}

var ayar: Dictionary
var hayvan: Node3D
var _kisi: Node3D
var _g                                    # kişinin rig'i
var _uzandi := false
var _nokta := Vector3.INF                # kolun üstü, kare başında ölçülmüş
var _alt := 0.0                          # tüneyen hayvanın ayağı, köküne göre


static func kur(kisi: Node3D, a := {}) -> Node:
	if kisi.get("rig") == null or kisi.rig.get("arm_l") == null or kisi.rig.get("elbow_l") == null:
		return null
	var n: Node = (load("res://scripts/npc/kola_tunek.gd") as GDScript).new()
	n.name = "KolaTunek"
	n.ayar = VARSAYILAN.merged(a, true)
	n._kisi = kisi
	n._g = kisi.rig
	kisi.add_child(n)
	return n


func _kol() -> Node3D:
	return _g.arm_l if ayar["yan"] == "l" else _g.arm_r


func _dirsek() -> Node3D:
	return _g.elbow_l if ayar["yan"] == "l" else _g.elbow_r


func uzat() -> void:
	if _uzandi:
		return
	_uzandi = true
	_g.lock += 1
	if not get_tree().process_frame.is_connected(_tasi):
		get_tree().process_frame.connect(_tasi)      # kare başı: kolun çizilen son hâli okunur
	var s := signf(_kol().position.x)
	await _dur((ayar["kol"] as Vector3) * Vector3(1, 1, s), ayar["dirsek"], (ayar["bas"] as Vector3) * Vector3(1, s, 1))


func kondur(h: Node3D) -> void:
	hayvan = h
	_alt = _taban(h)
	if not get_tree().process_frame.is_connected(_tasi):
		get_tree().process_frame.connect(_tasi)
	_yerlestir()


## Hayvan serbest kalır, kol iner; düğüm kendini siler
func birak() -> void:
	hayvan = null
	if get_tree().process_frame.is_connected(_tasi):
		get_tree().process_frame.disconnect(_tasi)
	if _uzandi:
		_uzandi = false
		await _dur(Vector3(0, 0, _g.arm_rest_z * signf(_kol().position.x)), 0.0, Vector3.ZERO)
		_g.lock = maxi(0, _g.lock - 1)
	queue_free()


func _exit_tree() -> void:
	if get_tree().process_frame.is_connected(_tasi):
		get_tree().process_frame.disconnect(_tasi)


## Hayvanın kökü nereye gelsin ki ayağı kola bassın (kök ile çizilen ayağın farkı: zemine uyum payı, gövde sekmesi)
func yeri(h: Node3D) -> Vector3:
	return ustu() - Vector3(0, _taban(h), 0)


## Çizilen gövdenin en alçak noktası, köke göre (m)
func _taban(h: Node3D) -> float:
	var alt := INF
	var ters := h.global_transform.affine_inverse()
	for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var xf := ters * m.global_transform
		var k := m.get_aabb()
		for i in 8:
			alt = minf(alt, (xf * k.get_endpoint(i)).y)
	return alt if alt < INF else 0.0


## Uzanan ön kolun üstündeki nokta (dünya). Karenin ortasında kemikler yarım yazılmış oluyor (kuş 40 cm öteye uçup koluna
## sıçrıyordu): kare başında ölçülen verilir
func ustu() -> Vector3:
	return _nokta if _nokta != Vector3.INF else _olc()


## Modelin kol kemiği, yoksa bebeğin kolu
func _olc() -> Vector3:
	var d := _dirsek()
	var a := d.global_position
	var b: Vector3 = _g._em_bebek_el(d)
	var gd := _kisi.get_node_or_null("GDeri")
	var sk: Skeleton3D = gd.get("skel") as Skeleton3D if gd != null and gd.has_method("giyili") and gd.giyili() else null
	if sk != null:
		var yan := signf(_kisi.to_local(_kol().global_position).x)
		for t: String in ["L_", "R_"]:
			var on := sk.find_bone(t + "Forearm")
			var el := sk.find_bone(t + "Hand")
			if on < 0 or el < 0:
				continue
			var p := sk.global_transform * sk.get_bone_global_pose(on).origin
			if signf(_kisi.to_local(p).x) == yan:
				a = p
				b = sk.global_transform * sk.get_bone_global_pose(el).origin
	return a.lerp(b, ayar["oran"]) + Vector3(0, ayar["kalin"], 0)


func _tasi() -> void:
	_nokta = _olc()
	_yerlestir()


func _yerlestir() -> void:
	if not is_instance_valid(hayvan) or not hayvan.is_inside_tree():
		return
	hayvan.global_position = ustu() - Vector3(0, _alt, 0)
	hayvan.global_rotation = Vector3(0, lerp_angle(hayvan.global_rotation.y, _kisi.global_rotation.y - ayar["donuk"] * signf(_kol().position.x), 0.12), 0)


func _dur(kol: Vector3, dirsek: float, bas: Vector3) -> void:
	var tw := _kisi.create_tween().set_parallel()
	tw.tween_property(_kol(), "rotation", kol, ayar["sure"]).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_dirsek(), "rotation:x", dirsek, ayar["sure"]).set_trans(Tween.TRANS_SINE)
	if _g.head:
		tw.tween_property(_g.head, "rotation", bas, ayar["sure"])
	await tw.finished
