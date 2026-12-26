extends Node
## Tutustur: ahşap bir eşyayı yakar. Alev, duman, ışık ve çıtırtı başlar; tahtaları ortadan kenara doğru yavaş yavaş kararır.
## Kurulum: Tutustur.kur(esya, {"boy": 1.1})      # esya: ağları doğrudan çocuğu olan Node3D (perde, sepet, araba, kapı)
## Ayarlar (AYAR): alev (yereldeki yeri), boy (alevin boyu), sn (kararma süresi), koyu (0–1), ses, perde (sesin tizliği)

const AYAR := {"alev": Vector3(0, 0.4, 0.1), "boy": 1.0, "sn": 7.0, "koyu": 0.6, "ses": -4.0, "perde": 1.0}
const ILK := 0.12            # ilk karedeki kararma payı
const KENAR := 0.6           # kenardaki parçanın gecikmesi (0: hepsi birlikte kararır)

var a := {}
var ates: Node3D             # Vfx.fire kökü (söndürmek için)
var _t := 0.0
var _is: Array[Callable] = []


static func kur(esya: Node3D, ayar := {}) -> Node:
	var k := new()
	k.a = AYAR.merged(ayar, true)
	k.name = "Tutustur"
	esya.add_child(k)
	return k


func _ready() -> void:
	var esya := get_parent() as Node3D
	Audio.sfx("fire_crackle", a["ses"], a["perde"])
	for c in esya.get_children():
		if c is MultiMeshInstance3D:
			_coklu(c)
		elif c is MeshInstance3D and (c as MeshInstance3D).visible:
			_tek(c)
	ates = Vfx.fire(esya, a["alev"], a["boy"])
	_uygula(1.0 if Stage.fast() else ILK)
	set_process(not Stage.fast())


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / maxf(0.01, float(a["sn"])), 0.0, 1.0)
	_uygula(lerpf(ILK, 1.0, k))
	if k >= 1.0:
		set_process(false)


func _uygula(k: float) -> void:
	for f in _is:
		f.call(k)


func _tek(mi: MeshInstance3D) -> void:
	var mat := mi.get_active_material(0)
	if not mat is BaseMaterial3D:
		return
	var dm := mat.duplicate() as BaseMaterial3D
	var r0 := dm.albedo_color
	var koyu := float(a["koyu"])
	mi.material_override = dm
	_is.append(func(k: float) -> void: dm.albedo_color = r0.darkened(koyu * k))


func _coklu(c: MultiMeshInstance3D) -> void:
	if c.multimesh == null or not c.multimesh.use_colors:
		return
	var mm := c.multimesh.duplicate() as MultiMesh      # ağ başka eşyayla ortak olabilir
	c.multimesh = mm
	var renk: Array[Color] = []
	for j in mm.instance_count:
		renk.append(mm.get_instance_color(j))
	var koyu := float(a["koyu"])
	_is.append(func(k: float) -> void:
		for j in renk.size():
			var uc := absf(j / maxf(1.0, renk.size() - 1.0) - 0.5) * 2.0
			mm.set_instance_color(j, renk[j].darkened(koyu * clampf(k * (1.0 + KENAR) - KENAR * uc, 0.0, 1.0))))
