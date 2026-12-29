extends Node3D
## OK TOPLU: havadaki ve saplanıp yanan oklar (gövde, alev, iç alev, hale) tek tek değil, 16 m'lik hücre başına birer çoklu ağla çizilir.
## Yanan ok başına dört çizim, gövdenin gölge dilimleri de üstüne: 68 yanan ok 26'da karenin 250 çizimiydi. Ağ, malzeme, gölge, yer aynı.
## Kurulum gerekmez: Flame.add alevi hücumun (Assault) okuna takınca kendisi yazar; o andan sonra aynı hücumun attığı bütün oklar alınır.
## Elle: OkToplu.kur(okların üst düğümü, hücre metresi); alevi olmayan ekipte (PoseCrew) hücre iri olabilir. Okun düğümü yerinde kalır (uçuşu, saplanması, silinmesi eskisi gibi), yalnız kendi çizimi susar.
## OKTOPLU0=1: kapalı.

const HUCRE := 16.0        # yanan ok: alevler saydamdır, dumana göre sıraya hücrece girer: iri hücre sırayı bozar
const TEK := 4096.0        # alevi olmayan ekip (PoseCrew): seyrek 28 ok sur boyunca, hepsi bir çizim
const SIFIR := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)      # çizilmeyen örnek: yeri hücresinde kalır ki kutu ve saydam sırası bozulmasın

static var KAPALI := OS.has_environment("OKTOPLU0") or DisplayServer.get_name() == "headless"

var _ok := {}              # düğüm kimliği -> {n, xf, h, i, alev: [[malzeme, dönüşüm]…], ai}
var _hucre := {}           # Vector2i -> {govde: takım, alev: [takım…]}
var _mal: Material
var _h := HUCRE
var _golge := 1
var _katman := 1


static func kur(hucum: Node3D, hucre := HUCRE) -> Node3D:
	if KAPALI or hucum == null:
		return null
	if hucum.has_meta("ok_toplu") and is_instance_valid(hucum.get_meta("ok_toplu")):
		return hucum.get_meta("ok_toplu")
	var t: Node3D = (load("res://scripts/level/ok_toplu.gd") as GDScript).new()
	t.name = "OkToplu"
	t._h = hucre
	t.top_level = true
	hucum.set_meta("ok_toplu", t)
	hucum.add_child(t, false, Node.INTERNAL_MODE_BACK)
	hucum.child_entered_tree.connect(t._cocuk)
	for n in hucum.get_children():
		t._cocuk(n)
	return t


## Flame.add'den: üst düğüm hücumun okuysa alevini de bu çizer. parca: [[malzeme, dönüşüm (alevin düğümüne göre)]…]
static func yak(ok: Node3D, yer: Vector3, parca: Array) -> bool:
	if KAPALI or not (ok is MeshInstance3D) or not ok.is_inside_tree() or not (ok.get_parent() is Assault) or (ok as MeshInstance3D).mesh != Assault.arrow_mesh():
		return false
	var t := kur(ok.get_parent())
	t._cocuk(ok)
	var k = t._ok.get(ok.get_instance_id())
	if k == null:
		return false
	if not (k["alev"] as Array).is_empty():
		return false
	for p: Array in parca:
		k["alev"].append([p[0], Transform3D(Basis.IDENTITY, yer) * (p[1] as Transform3D)])
	t._cikar(k)
	return true


func _ready() -> void:
	global_transform = Transform3D.IDENTITY
	RenderingServer.frame_pre_draw.connect(_yaz)


func _cocuk(n: Node) -> void:
	var mi := n as MeshInstance3D
	if mi == null or mi.mesh != Assault.arrow_mesh() or mi.material_override == null or _ok.has(mi.get_instance_id()):
		return
	if _mal == null:
		_mal = mi.material_override
		_golge = mi.cast_shadow
		_katman = mi.layers
	elif mi.material_override != _mal or mi.cast_shadow != _golge or mi.layers != _katman:
		return
	RenderingServer.instance_set_base(mi.get_instance(), RID())
	_ok[mi.get_instance_id()] = {"n": mi, "xf": Transform3D(), "h": null, "i": -1, "alev": [], "ai": -1, "yer": Vector3.ZERO}
	mi.tree_exiting.connect(_gitti.bind(mi.get_instance_id()), CONNECT_ONE_SHOT)


func _gitti(id: int) -> void:
	if not _ok.has(id):
		return
	var k: Dictionary = _ok[id]
	_cikar(k)
	_ok.erase(id)
	var n: MeshInstance3D = k["n"]
	if not n.is_queued_for_deletion() and n.mesh != null:
		RenderingServer.instance_set_base(n.get_instance(), n.mesh.get_rid())


## Çizimden hemen önce: bu karede oynayan okların yeri (duranlara yalnız bakılır)
func _yaz() -> void:
	if _ok.is_empty() or not is_visible_in_tree():
		return
	for k: Dictionary in _ok.values():
		var n: MeshInstance3D = k["n"]
		var xf := n.global_transform
		if not n.visible:
			xf.basis = SIFIR
		if xf == k["xf"] and k["h"] != null:
			continue
		k["xf"] = xf
		var h := Vector2i(floori(xf.origin.x / _h), floori(xf.origin.z / _h))
		if k["h"] == null or h != k["h"]:
			_cikar(k)
			_tak(k, h)
		k["yer"] = xf.origin
		var c: Dictionary = _hucre[h]
		(c["govde"]["mm"] as MultiMesh).set_instance_transform(k["i"], xf)
		if int(k["ai"]) >= 0:
			for j in (k["alev"] as Array).size():
				(c["alev"][j]["mm"] as MultiMesh).set_instance_transform(k["ai"], xf * (k["alev"][j][1] as Transform3D))


func _tak(k: Dictionary, h: Vector2i) -> void:
	if not _hucre.has(h):
		_hucre[h] = {"govde": _takim(Assault.arrow_mesh(), _mal, _golge, 0.0), "alev": []}
	var c: Dictionary = _hucre[h]
	k["h"] = h
	k["i"] = _yer_al(c["govde"])
	if not (k["alev"] as Array).is_empty():
		if (c["alev"] as Array).is_empty():
			for j in (k["alev"] as Array).size():
				var m: ShaderMaterial = k["alev"][j][0]
				# Dıştan içe hep aynı sırayla: alev, sıcak çekirdek, hale
				c["alev"].append(_takim(Flame.flame_mesh() if int(m.get_shader_parameter("mode")) == 0 else Flame.glow_mesh(), m, 0, 0.2 * j))
		for a: Dictionary in c["alev"]:
			k["ai"] = _yer_al(a)      # takımlar birlikte dolar, sıraları hep aynıdır


func _cikar(k: Dictionary) -> void:
	if k["h"] == null:
		return
	var c: Dictionary = _hucre[k["h"]]
	var bos := Transform3D(SIFIR, (k["yer"] as Vector3))
	_yer_ver(c["govde"], k["i"], bos)
	if int(k["ai"]) >= 0:
		for a: Dictionary in c["alev"]:
			_yer_ver(a, k["ai"], bos)
	k["h"] = null
	k["i"] = -1
	k["ai"] = -1


## Boş yer listeli çoklu ağ: silinenin yeri boş kalır, sonraki onu alır (alevin titreme evresi sırasından gelir: sıra kaymasın)
func _takim(ag: Mesh, m: Material, golge: int, one: float) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag
	mm.instance_count = 32
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = golge as GeometryInstance3D.ShadowCastingSetting
	mi.layers = _katman
	mi.sorting_offset = one
	mi.extra_cull_margin = 0.5 if golge == 0 else 0.0      # kameraya dönen dörtgen kutusundan taşar
	mi.visible = false
	add_child(mi)
	return {"mm": mm, "n": mi, "bos": [], "son": 0, "dolu": 0}


func _yer_al(t: Dictionary) -> int:
	var i := -1
	var mm: MultiMesh = t["mm"]
	if (t["bos"] as Array).is_empty():
		i = t["son"]
		t["son"] = i + 1
		if i >= mm.instance_count:      # yer büyüyünce örnekler sıfırlanır: eskiler geri yazılır
			var e: Array = []
			for j in i:
				e.append(mm.get_instance_transform(j))
			mm.instance_count *= 2
			for j in i:
				mm.set_instance_transform(j, e[j])
		mm.visible_instance_count = i + 1
	else:
		i = (t["bos"] as Array).pop_back()
	t["dolu"] += 1
	(t["n"] as Node3D).visible = true
	return i


func _yer_ver(t: Dictionary, i: int, bos: Transform3D) -> void:
	(t["mm"] as MultiMesh).set_instance_transform(i, bos)
	(t["bos"] as Array).append(i)
	t["dolu"] -= 1
	if int(t["dolu"]) == 0:
		(t["bos"] as Array).clear()
		t["son"] = 0
		(t["mm"] as MultiMesh).visible_instance_count = 0
		(t["n"] as Node3D).visible = false
