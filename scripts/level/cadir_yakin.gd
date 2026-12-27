extends Node3D
## Ordugâhın oynanan alandan uzak çadırları (Scenery.camp): uzakta eski hafif ağ, oyuncu yaklaşınca gerçek çadır modeli.
## Seçim yalnız kurulumda yapılıyordu: ordugâhın derinine ya da yan ordugâhlara yürüyünce çadırlar kaba hâliyle kalıyordu.
## Ebeveyn başına bir düğüm; model örnekleri küçük bir havuzda. Kamera durunca iş yapılmaz.

const AC := 118.0                  # bundan yakını model olur
const KAPA := 128.0                # bundan uzağı eski ağa döner (sınırda titremesin)
const HUCRE := 40.0

var _hucre := {}                   # Vector2i -> [kayıt…]; kayıt: [model dönüşümü, tür anahtarı, eski düğüm, sıra, eski dönüşüm]
var _tur := {}                     # tür anahtarı -> [ağlar, malzeme sınıfı, [düğüm…]]
var _acik := {}                    # açık kayıtlar: kayıt kimliği (eski düğüm kimliği, sıra) -> kayıt
var _t := 0.0
var _son := Vector3.INF
var _bekle := {}


static func al(parent: Node3D) -> Node3D:
	var n := parent.get_node_or_null("CadirYakin") as Node3D
	if n == null:
		n = load("res://scripts/level/cadir_yakin.gd").new()
		n.name = "CadirYakin"
		parent.add_child(n)
	return n


## liste: [[modelin dönüşümü, eski düğümdeki sırası, eski dönüşüm]…]
func ekle(ad: String, hedef: Dictionary, eski: MultiMeshInstance3D, liste: Array) -> void:
	var k := "%s|%s" % [ad, hash(hedef)]
	if not _tur.has(k):
		_tur[k] = [ad, hedef, []]
	for l: Array in liste:
		var o: Vector3 = (l[0] as Transform3D).origin
		var h := Vector2i(floori(o.x / HUCRE), floori(o.z / HUCRE))
		if not _hucre.has(h):
			_hucre[h] = []
		(_hucre[h] as Array).append([l[0], k, eski, l[1], l[2]])


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.35
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var p := global_transform.affine_inverse() * cam.global_position
	if _son.is_finite() and Vector2(p.x - _son.x, p.z - _son.z).length() < 5.0:
		return
	_son = p
	var degisen := {}
	for id: Vector2i in _acik.keys():
		var e: Array = _acik[id]
		if _uzaklik(e, p) > KAPA:
			_acik.erase(id)
			degisen[e[1]] = true
			_eski(e, true)
	var n := ceili(AC / HUCRE)
	var c := Vector2i(floori(p.x / HUCRE), floori(p.z / HUCRE))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			for e: Array in _hucre.get(c + Vector2i(i, j), []):
				var id := Vector2i(hash((e[2] as Object).get_instance_id()) if is_instance_valid(e[2]) else 0, e[3])
				if not _acik.has(id) and _uzaklik(e, p) < AC:
					_acik[id] = e
					degisen[e[1]] = true
					_eski(e, false)
	for k: String in degisen:
		_kur(k)


func _uzaklik(e: Array, p: Vector3) -> float:
	var o: Vector3 = (e[0] as Transform3D).origin
	return Vector2(o.x - p.x, o.z - p.z).length()


func _eski(e: Array, gorunur: bool) -> void:
	if not is_instance_valid(e[2]):
		return
	var m := (e[2] as MultiMeshInstance3D).multimesh
	m.set_instance_transform(e[3], e[4] if gorunur else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), (e[4] as Transform3D).origin))


func _kur(k: String) -> void:
	var t: Array = _tur[k]
	var xs: Array = []
	for e: Array in _acik.values():
		if e[1] == k:
			xs.append(e[0])
	if (t[2] as Array).is_empty():
		if xs.is_empty():
			return
		t[2] = GModel.coklu(self, t[0], t[1], [xs[0]], false, true, "", 0.0)
		for m: MultiMeshInstance3D in t[2]:
			m.remove_meta("xforms")
	for m: MultiMeshInstance3D in t[2]:
		if m.multimesh.instance_count < xs.size():
			m.multimesh.instance_count = xs.size() + 24      # yer açar; dönüşümler aşağıda yeniden yazılır
		for i in xs.size():
			m.multimesh.set_instance_transform(i, xs[i])
		m.multimesh.visible_instance_count = xs.size()
