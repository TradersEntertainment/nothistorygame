extends Node3D
## İş başının kandili: taşın üstünde yanan yağ kandili. İş ilerledikçe ekip onu alıp yeni yerine koyar (kazı yüzü, gece işi).
## Kur: `var k := IsKandili.kur(self, yer, {"guc": 1.2})`; `k.git(yeni_yer, tasiyan)`; ışığı `k.isik`, söndürme `k.son()`.
## Ayarlar: aşağıdaki AYAR. `titre` false ise ışığın gücünü çağıran sürer.

const Lagim := preload("res://scripts/level/lagim_model.gd")
const TekTween := preload("res://scripts/level/tek_tween.gd")
const AYAR := {
	"guc": 1.2, "menzil": 5.0,
	"yaw": 0.0,
	"tas": Vector3(0.40, 0.34, 0.36),      # altındaki taş; Vector3.ZERO: taşsız, düz yere konur
	"sure": 1.1,                          # taşınması (sn)
	"titre": true,
}

var isik: OmniLight3D
var _a: Dictionary
var _t := 0.0


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var n: Node3D = load("res://scripts/level/is_kandili.gd").new()
	n.name = "IsKandili"
	n.set("_a", AYAR.merged(ayar, true))
	n.position = yer
	host.add_child(n)
	return n


func _ready() -> void:
	var tas: Vector3 = _a["tas"]
	if tas != Vector3.ZERO:
		Lagim.topak(self, tas, Vector3(0, tas.y * 0.36, 0), 0.1)
	Lagim.kandil(self, Vector3(0, tas.y * 0.80, 0), float(_a["yaw"]), float(_a["guc"]), float(_a["menzil"]))
	isik = Lagim.isiklar(self).back()
	set_process(bool(_a["titre"]))


func _process(dt: float) -> void:
	_t += dt
	isik.light_energy = float(_a["guc"]) * (1.0 + sin(_t * 7.0) * 0.08 + sin(_t * 17.0) * 0.05)


## Yeni yerine geçer: taşıyan uzanır, kandil yerden kalkıp iner. Taşıyan yoksa yalnız yeri değişir
func git(yer: Vector3, tasiyan: Node3D = null) -> void:
	if position.distance_to(yer) < 0.05:
		return
	if tasiyan == null or Stage.fast():
		TekTween.dur(self)
		position = yer
		return
	if tasiyan.has_method("reach_to"):
		tasiyan.call("reach_to", global_position + Vector3(0, 0.4, 0), 0.5)
	var a := position
	TekTween.al(self).tween_method(func(k: float) -> void: position = a.lerp(yer, k) + Vector3(0, 0.45 * sin(PI * k), 0), 0.0, 1.0, float(_a["sure"])).set_trans(Tween.TRANS_SINE)


## Söner: alevi ve hâlesi de gider
func son() -> void:
	set_process(false)
	isik.light_energy = 0.0
	for m in find_children("*", "MeshInstance3D", true, false):
		if (m as Node3D).global_position.distance_to(isik.global_position) < 0.12:
			(m as Node3D).visible = false
