extends Node3D
## Uzaktan verilen işaret ışığı (kulede, gemide, surda fener): art arda birkaç kez kısılıp açılır, bir süre yanar, yineler.
## Kur: `var f := IsaretIsigi.kur(self, yer, {"kac": 2})`; `f.visible = true` işareti başlatır, false söndürür (sönük kurulur).
## Ayarlar: aşağıdaki AYAR. Hedef, fotoğraf ve bakış için düğümün kendisi verilir.

const Donanma := preload("res://scripts/level/donanma.gd")
const AYAR := {
	"boy": 1.5,                       # fenerin büyüklüğü (uzaktan seçilsin diye)
	"kac": 2,                         # art arda kaç kez kısılır
	"kis": 0.35, "sonuk": 0.25, "ac": 0.3, "acik": 0.35,      # bir kısılmanın süreleri (sn)
	"ara": 3.5,                       # iki işaret arasında yandığı süre (sn)
	"en_az": 0.08,                    # kısıkken kalan pay
	"renk": Color("ffc060"), "guc": 6.0, "menzil": 40.0,
}

var _a: Dictionary
var _isik: OmniLight3D
var _t := 0.0


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var n: Node3D = load("res://scripts/level/isaret_isigi.gd").new()
	n.name = "IsaretIsigi"
	n.set("_a", AYAR.merged(ayar, true))
	n.position = yer
	n.visible = false
	host.add_child(n)
	return n


func _ready() -> void:
	Donanma.isaret_feneri(self)
	_isik = OmniLight3D.new()
	_isik.light_color = _a["renk"]
	_isik.omni_range = _a["menzil"]
	add_child(_isik)
	visibility_changed.connect(func(): _t = 0.0)
	_olcek(1.0)


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	var bir: float = float(_a["kis"]) + float(_a["sonuk"]) + float(_a["ac"]) + float(_a["acik"])
	var tur: float = bir * int(_a["kac"])
	var u := fmod(_t, tur + float(_a["ara"]))
	if u >= tur:
		_olcek(1.0)
		return
	u = fmod(u, bir)
	var kapali: float = float(_a["kis"]) + float(_a["sonuk"])
	_olcek(1.0 - smoothstep(0.0, _a["kis"], u) if u < kapali else smoothstep(kapali, kapali + float(_a["ac"]), u))


func _olcek(k: float) -> void:
	k = lerpf(_a["en_az"], 1.0, k)
	scale = Vector3.ONE * float(_a["boy"]) * k
	_isik.light_energy = float(_a["guc"]) * k
