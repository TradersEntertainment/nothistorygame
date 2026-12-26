extends Node3D
## Oyuncunun arkasından kapanan kapı: oyuncu güvenli yana geçince kanatlar kapanır. Karar kapanış boyunca her adımda verilir:
## dönen ya da kapıya yürüyen olursa kanatlar geri açılır, sürgü ancak kapı kapalıyken kimse yanaşmazsa iner. Oyuncu yanlış
## yanda kilitli kalmaz. Saat, oyuncunun yürüdüğü fizik saatidir: takılan ya da yavaş karede kapı oyuncuyu geçmez.
## Kurulum: Kapanis.kur(host, yer, ayar): yer kapı düzleminde bir nokta (host yereli); kapı, oyuncu +z yanına geçince kapanır
## (yaw ile çevrilir). Kendi başına yaşar; beklemek isteyen: `if not await k.bitti: return`. Ayarlar: VARSAYILAN.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const VARSAYILAN := {
	"yaw": 0.0,                  # derece; güvenli yan +z
	"pay": 1.4,                  # kapı düzleminden bu kadar geçen oyuncu "geçmiş" sayılır (m)
	"yakin": 6.0,                # bu uzaklıktan yakında kapıya yürüyene kapı açık tutulur (m)
	"hiz": 0.3,                  # kapıya yürüme sayılan hız (m/sn)
	"sure": 2.0,                 # kanatların kapanma süresi (sn)
	"bekle": 0.6,                # kapalı kapıda kimse yanaşmadan geçmesi gereken süre (sn)
	"kanatlar": [],              # menteşesinden dönen düğümler; bulunduğu açıdan kapali_aci'ya döner
	"kapali_aci": 0.0,           # derece
	"uygula": Callable(),        # func(e: float): 0 açık, 1 kapalı (kanadı iten kişiler, özel kanatlar)
	"surer": Callable(),         # func() -> bool: yanlış olunca kapanış bırakılır (sahne değişti)
	"kati": Vector3.ZERO,        # kapanınca konan görünmez engelin boyu; sıfırsa konmaz
	"kati_yer": Vector3.ZERO,    # engelin ortası (kapı noktasına göre)
	"gicir": ["wood_creak", -5.0, 0.8],
	"carpma": ["door_metal", -5.0, 0.7],
	"surgu": ["wood_creak", -9.0, 1.2],      # çarpmadan 0,2 sn sonra; boşsa çalmaz
}

## Kapı kilitlendi (doğru) ya da kapanış bırakıldı (yanlış)
signal bitti(kapandi: bool)

var kapandi := false
var ayar: Dictionary
var _acik: Array[float] = []
var _k := 0.0
var _kapali := 0.0
var _oz := INF
var _hiz := 0.0
var _kapaniyor := false
var _pl: Player


static func kur(host: Node, yer: Vector3, a := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/level/kapi_kapanis.gd") as GDScript).new()
	n.name = "KapiKapanis"
	n.ayar = VARSAYILAN.merged(a, true)
	n.position = yer
	n.rotation_degrees.y = n.ayar["yaw"]
	host.add_child(n)
	return n


func _ready() -> void:
	for l: Node3D in ayar["kanatlar"]:
		_acik.append(l.rotation.y)


func _physics_process(dt: float) -> void:
	if (ayar["surer"] as Callable).is_valid() and not ayar["surer"].call():
		_son(false)
		return
	if not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player") as Player
		if _pl == null:
			return
	var z := to_local(_pl.global_position).z
	_hiz = lerpf(_hiz, 0.0 if _oz == INF else (z - _oz) / dt, 1.0 - exp(-8.0 * dt))
	_oz = z
	var gecti: bool = z > ayar["pay"] and not (z < ayar["yakin"] and _hiz < -ayar["hiz"])
	if gecti != _kapaniyor:
		_kapaniyor = gecti
		if gecti or _k > 0.0:
			_ses("gicir")
	_k = move_toward(_k, 1.0 if gecti else 0.0, dt / maxf(ayar["sure"], 0.01))
	var e := smoothstep(0.0, 1.0, _k)
	for i in _acik.size():
		if is_instance_valid(ayar["kanatlar"][i]):
			ayar["kanatlar"][i].rotation.y = lerpf(_acik[i], deg_to_rad(ayar["kapali_aci"]), e)
	if (ayar["uygula"] as Callable).is_valid():
		ayar["uygula"].call(e)
	_kapali = _kapali + dt if _k >= 1.0 else 0.0
	if _kapali >= ayar["bekle"]:
		_kilitle()


func _kilitle() -> void:
	kapandi = true
	set_physics_process(false)
	if ayar["kati"] != Vector3.ZERO:
		Mutfak.kati(self, ayar["kati"], ayar["kati_yer"])
	_ses("carpma")
	get_tree().create_timer(0.2, false).timeout.connect(_ses.bind("surgu"))
	_son(true)


func _son(oldu: bool) -> void:
	set_physics_process(false)
	bitti.emit(oldu)


func _ses(ad: String) -> void:
	var s: Array = ayar[ad]
	if not s.is_empty():
		Audio.sfx(s[0], s[1], s[2])
