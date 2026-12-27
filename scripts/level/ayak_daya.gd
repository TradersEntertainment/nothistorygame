extends Node
## İp elden kayınca ayağını dayama: oyuncu tuttuğu ipin sarıldığı kazığa doğru çekilir, istem çıkar; basınca bacağı uzanıp kazığa basar.
## Kur: `var d := AyakDaya.kur(self, player, hud, "UI_ISTEM", {})`, yük binince `d.basla(kazigin_dibi)`; oyuncunun durduğu yerden ölçer.
## Bölüm `d.durum` okur ("" / "kayiyor" / "dayadi") ve `bitti(tuttu)` dinler; `kes()` yarıda bırakır. Ayarlar: aşağıdaki AYAR.

signal bitti(tuttu: bool)

const AYAR := {
	"sure": 1.6,            # basmak için verilen süre (sn)
	"dayan": 1.2,           # ayak kazıkta kaldığı süre
	"yaricap": 0.25,        # kazığın yarıçapı
	"yukseklik": 0.82,      # topuğun bastığı yer (kazığın dibinden); burun yukarıda
	"yan": 1.2,             # taban kazığın bakılan yana dönük yüzüne basar (0: tam oyuncuya dönük yüzü; kadrajın dışında kalır)
	"egil": 9.0,            # dayanırken bakış öne iner (derece): bastığı ayağını görür, bırakınca geri kalkar
	"cekis": 0.3,           # dayanmazsa kazığa çekildiği yol (m)
	"cekis_dayali": 0.12,
	"tus": "jump",
	"ses_kayma": "surukle", "ses_basma": "inis", "ses_gicirti": "wood_creak",
}
const BILEK := 1.02         # bacak düğümünün kökünden bileğe uzunluk
const TABAN := 0.115        # bilekten tabana
const PAY := 0.02           # sarılı ipin kalınlığı kadar dışarıda

var durum := ""
var bacak := 0.0            # bacağın uzanması 0..1

var _p: Player
var _hud: Node
var _yazi := ""
var _a: Dictionary
var _t := 0.0
var _cek := 0.0
var _dip := Vector3.ZERO
var _yer := Vector3.ZERO
var _egik := 0.0            # bakışa eklenen eğim (radyan); oyuncunun kendi bakışı bozulmaz


static func kur(host: Node3D, p: Player, hud: Node, yazi: String, ayar := {}) -> Node:
	var n: Node = load("res://scripts/level/ayak_daya.gd").new()
	n.name = "AyakDaya"
	n.set("_p", p)
	n.set("_hud", hud)
	n.set("_yazi", yazi)
	n.set("_a", AYAR.merged(ayar, true))
	host.add_child(n)
	return n


func basla(dip: Vector3) -> void:
	if durum != "":
		return
	if _cek <= 0.0:
		_yer = _p.global_position
	_dip = dip
	_t = 0.0
	durum = "kayiyor"
	Audio.sfx(_a["ses_kayma"], 4.0)
	Audio.sfx(_a["ses_gicirti"], -4.0, 0.7)
	_p.shake(0.3)


## Yarıda bırakır: istem kalkar, bacak iner
func kes() -> void:
	if durum == "kayiyor":
		_hud.call("set_prompt", "")
	durum = ""
	_cek = 0.0
	bacak = 0.0
	_bacak_koy()


func _process(dt: float) -> void:
	if durum == "" and bacak <= 0.0 and _cek <= 0.0:
		return
	if durum != "":
		_t += dt
		if fmod(_t, 0.3) < dt:
			Vfx.dust(get_parent(), _dip + Vector3(0, float(_a["yukseklik"]) + 0.16, 0), 0.2)      # sürtünen ip tüter
	if durum == "dayadi" and _t > float(_a["dayan"]):
		durum = ""
		bitti.emit(true)
	elif durum == "kayiyor":
		_hud.call("set_prompt", tr(_yazi))
		if Input.is_action_just_pressed(_a["tus"]) or (GameState.autotest and _t > 0.3):
			durum = "dayadi"
			_t = 0.0
			_hud.call("set_prompt", "")
			Audio.sfx(_a["ses_basma"], -9.5, 1.05)
		elif _t > float(_a["sure"]):      # dayanamadı: kazığa çarpar
			durum = ""
			_hud.call("set_prompt", "")
			_p.shake(0.7)
			Fx.trauma(0.35)
			Audio.sfx(_a["ses_basma"], -5.0, 0.95)
			bitti.emit(false)
	var acik := durum != ""
	bacak = move_toward(bacak, 1.0 if durum == "dayadi" else 0.0, dt * (6.0 if acik else 3.0))
	_cek = move_toward(_cek, float(_a["cekis_dayali" if durum == "dayadi" else "cekis"]) if acik else 0.0, dt * (0.9 if acik else 0.5))
	var to := (_dip - _yer).slide(Vector3.UP).normalized()
	_p.global_position.x = _yer.x + to.x * _cek
	_p.global_position.z = _yer.z + to.z * _cek
	_bacak_koy()


## Oyuncunun bacağı (tekmedeki) aşağıdan uzanır, tabanı kazığa basar
func _bacak_koy() -> void:
	var e := deg_to_rad(float(_a["egil"])) * smoothstep(0.0, 1.0, bacak)
	_p.camera.rotation.x -= e - _egik
	_egik = e
	var leg: Node3D = _p.leg
	if leg == null:
		return
	var ayakkabi: Node3D = null
	for n in leg.get_children():
		if n is Node3D and not n is GeometryInstance3D:
			ayakkabi = n
	if bacak <= 0.02:
		if leg.has_meta("dayali"):
			if ayakkabi:
				ayakkabi.basis = leg.get_meta("dayali")
			leg.remove_meta("dayali")
			leg.visible = false
		return
	if not leg.has_meta("dayali"):
		leg.set_meta("dayali", ayakkabi.basis if ayakkabi else Basis())
	leg.visible = true
	var cam := _p.camera.global_position
	var to := (_dip - cam).slide(Vector3.UP).normalized()
	var yan := (-_p.global_basis.z).slide(Vector3.UP).slide(to).normalized() * float(_a["yan"])
	var dis := (yan - to).normalized()      # kazığın basılan yüzü
	var bilek := _dip + dis * (float(_a["yaricap"]) + PAY + TABAN) + Vector3(0, _a["yukseklik"], 0)
	var kalca := cam + Vector3(0, -0.78, 0) - to * 0.05
	var y := Vector3.UP.slerp((kalca - bilek).normalized(), bacak).normalized()
	var burun := to.lerp(Vector3.UP, bacak)
	var z := -(burun - y * burun.dot(y)).normalized()
	leg.global_transform = Transform3D(Basis(y.cross(z), y, z), kalca.lerp(bilek + y * BILEK, bacak))
	if ayakkabi:      # taban yüze yatar, burun yukarıda (bacağın ucu yönünde uzanıp kazığın içinde kalıyordu)
		var bos: Basis = leg.global_basis.orthonormalized() * (leg.get_meta("dayali") as Basis)
		ayakkabi.global_basis = bos.orthonormalized().slerp(Basis(Vector3.UP.cross(dis), dis, Vector3.DOWN), bacak)
