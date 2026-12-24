class_name SalonPerde
extends Node3D
## KARAR 12 (üçgen bütçesi): kapalı taht salonunun içindeyken ve kapı kadrajda değilken duvarın ardındaki uzak dünya çizilmez.
## Duvarlardaki örtücüler tek parça, kilometrelik ağları (duman, karşı kıyı ağaçları, ordugâh, sur ateşleri) eleyemiyor: kutuları
## kameranın kendisini de içine alıyor. Görüntü aynıdır; kapı göründüğü anda hepsi geri gelir. Düğümlerin "visible" değerine
## dokunulmaz (betikler onu kullanıyor), yalnız çizim örneği kapatılır. GDERI_PERDE0=1: kapalı.
const IC := AABB(Vector3(-5.2, -0.3, -7.95), Vector3(15.7, 9.3, 15.9))      # salonun içi (kök yereli); doğu yüzünün iç kenarına kadar
const ESIK := AABB(Vector3(10.4, -0.3, -1.35), Vector3(0.8, 4.0, 2.7))        # kapı boşluğunun içi: eşikte içeri bakan da dışarıyı görmez
const KAPI := AABB(Vector3(11.2, -0.1, -1.7), Vector3(0.8, 4.0, 3.4))      # kapının dış düzlemi, payıyla: dışarısı yalnız buradan görülür
const EN_AZ := 2000            # bundan küçük ağ listeye girmez
const DILIM := 250             # karede taranan düğüm (ilk girişte takılma olmasın)

var _aday: Array = []
var _uzak: Array[GeometryInstance3D] = []
var _dunya: Node
var _kapali := false


func _ready() -> void:
	name = "SalonPerde"
	if OS.has_environment("GDERI_PERDE0"):
		set_process(false)


func _exit_tree() -> void:
	_ayarla(false)


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var yer := global_transform.affine_inverse() * cam.global_position
	var icte := IC.has_point(yer) or ESIK.has_point(yer)
	if icte:
		_topla()
	_ayarla(icte and not _kapi_kadrajda(cam))


func _kapi_kadrajda(cam: Camera3D) -> bool:
	var ak := global_transform * KAPI
	for pl: Plane in cam.get_frustum():
		if pl.distance_to(ak.get_support(-pl.normal)) > 0.0:
			return false
	return true


func _topla() -> void:
	if _dunya != IstBaglama.dunya:
		_ayarla(false)
		_uzak.clear()
		_dunya = IstBaglama.dunya
		_aday = _dunya.find_children("*", "GeometryInstance3D", true, false) if is_instance_valid(_dunya) else []
	for i in mini(DILIM, _aday.size()):
		var n = _aday.pop_back()
		if is_instance_valid(n) and _ucgen(n) >= EN_AZ:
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
