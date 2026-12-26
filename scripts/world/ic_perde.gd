extends Node3D
## İç perde: kapalı bir yapının içindeyken ve kapısı kadrajda değilken duvarın ardındaki uzak dünya çizilmez (hız; görüntü aynıdır).
## Kurmak: load("res://scripts/world/ic_perde.gd").kur(yapinin_koku, {"ic": [AABB, …], "kapi": [AABB, …], "dunya": Callable})
## ayar: ic (yapının içi ve kapı eşikleri, kökün yerelinde) · kapi (dışarının görüldüğü açıklıklar: kapı, açık pencere; biri kadraja
## girince her şey geri gelir) · dunya (uzak dünyanın kökünü veren işlev; kök değişirse liste yeniden kurulur) · en_az (üçgen).
## Duvardaki örtücüler kilometrelik tek parça ağları eleyemez (kutuları kamerayı da içine alır). Düğümlerin "visible" değerine dokunulmaz,
## yalnız çizim örneği kapatılır. GDERI_PERDE0=1: kapalı.
const DILIM := 250             # karede taranan düğüm (ilk girişte takılma olmasın)

var _ic: Array = []
var _kapi: Array = []
var _kok: Callable
var _en_az := 2000             # bundan küçük ağ listeye girmez
var _aday: Array = []
var _uzak: Array[GeometryInstance3D] = []
var _dunya: Node
var _kapali := false


static func kur(yapi: Node3D, ayar: Dictionary) -> Node3D:
	var p := (load("res://scripts/world/ic_perde.gd") as GDScript).new() as Node3D
	p.name = "IcPerde"
	p._ic = ayar["ic"]
	p._kapi = ayar.get("kapi", [])
	p._kok = ayar["dunya"]
	p._en_az = int(ayar.get("en_az", 2000))
	yapi.add_child(p)
	return p


func _ready() -> void:
	if OS.has_environment("GDERI_PERDE0"):
		set_process(false)


func _exit_tree() -> void:
	_ayarla(false)


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var yer := global_transform.affine_inverse() * cam.global_position
	var icte := _ic.any(func(a: AABB) -> bool: return a.has_point(yer))
	if icte:
		_topla()
	_ayarla(icte and not _kapi.any(func(a: AABB) -> bool: return _kadrajda(cam, a)))


func _kadrajda(cam: Camera3D, kutu: AABB) -> bool:
	var ak := global_transform * kutu
	for pl: Plane in cam.get_frustum():
		if pl.distance_to(ak.get_support(-pl.normal)) > 0.0:
			return false
	return true


func _topla() -> void:
	var d: Node = _kok.call()
	if _dunya != d:
		_ayarla(false)
		_uzak.clear()
		_dunya = d
		_aday = _dunya.find_children("*", "GeometryInstance3D", true, false) if is_instance_valid(_dunya) else []
	for i in mini(DILIM, _aday.size()):
		var n = _aday.pop_back()
		if is_instance_valid(n) and _ucgen(n) >= _en_az:
			_uzak.append(n)
			if _kapali:
				RenderingServer.instance_set_visible((n as GeometryInstance3D).get_instance(), false)


static func _ucgen(n: Object) -> int:
	var kat := 1
	var me: Mesh = null
	if n is MeshInstance3D:
		me = (n as MeshInstance3D).mesh
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		me = mm.mesh
		kat = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	if not me is ArrayMesh:
		return kat * 200 if me != null else 0
	var t := 0
	for i in me.get_surface_count():
		var ix := (me as ArrayMesh).surface_get_array_index_len(i)
		t += (ix if ix > 0 else (me as ArrayMesh).surface_get_array_len(i)) / 3
	return t * kat


func _ayarla(kapat: bool) -> void:
	if kapat == _kapali:
		return
	_kapali = kapat
	for g in _uzak:
		if is_instance_valid(g) and g.is_inside_tree():
			RenderingServer.instance_set_visible(g.get_instance(), not kapat and g.is_visible_in_tree())
