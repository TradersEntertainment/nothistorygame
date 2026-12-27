extends Node3D
## Sur tamiri: yığınlardan yük alınır, gediğe taşınır, konan yük orada görünür kalır ve set yükselir; iş bitince biter.
## Kur:  preload("res://scripts/level/sur_tamiri.gd").kur(host, yer, {ayar})      yer: setin ortası (zeminde); düğüm oraya konur.
##       Oyuncuyu ve ekranı kendi bulur, bölümden değişken istemez.
## Ayar: yaw 0 (setin baktığı yön, radyan; +Z dışarı), sira ["barrel", "earth", "plank"] (yük türleri, elde_yuk.gd TURLER),
##       adet 6 (kaç yük), en 2,6 (setin eni, m), yiginlar {} (tür -> yerel Vector3; verilmeyen iç yana dizilir), serbest true
##       (false: yalnız sıradaki tür konur), yuk {} (elde_yuk ayarı), kondu: Callable(tür, kaç), bitti: Callable().

const Yuk := preload("res://scripts/level/elde_yuk.gd")
const AYAR := {"yaw": 0.0, "sira": ["barrel", "earth", "plank"], "adet": 6, "en": 2.6, "yiginlar": {}, "serbest": true, "yuk": {}}
const YIGIN_Z := -5.0          # yığınlar setin bu kadar içerisinde (m)
const YIGIN_ARA := 2.6
const BOY := {"barrel": 0.82, "earth": 0.44, "plank": 0.13, "arrows": 0.44, "demet": 0.2}      # yatan yükün yüksekliği (m)
const YIGIN := [Vector3(-0.36, 0, 0), Vector3(0.36, 0, 0.05), Vector3(0.0, 1, 0.02)]      # y: kat

static var _sayac := 0
var ayar := {}
var konan := 0
var elde := ""
var _no := 0
var _yuk: Node3D
var _oyuncu: Player
var _hud: Node


static func kur(host: Node3D, yer: Vector3, p_ayar := {}) -> Node3D:
	var n: Node3D = new()
	n.ayar = AYAR.merged(p_ayar, true)
	_sayac += 1
	n._no = _sayac
	n.position = yer
	n.rotation.y = float(n.ayar["yaw"])
	host.add_child(n)
	return n


func _ready() -> void:
	var tur_n: int = (ayar["sira"] as Array).size()
	for i in tur_n:
		var tur: String = ayar["sira"][i]
		var y := Node3D.new()
		y.position = (ayar["yiginlar"] as Dictionary).get(tur, Vector3((i - (tur_n - 1) * 0.5) * YIGIN_ARA, 0.0, YIGIN_Z))
		add_child(y)
		for k: Vector3 in YIGIN:
			_parca(y, tur, Vector3(k.x * (0.7 if tur == "plank" else 1.0), k.y * float(BOY[tur]), k.z))
		Props.interactable(y, _kimlik("al", tur), Vector3(1.8, 1.8, 1.8), Vector3(0, 0.9, 0))
	Props.interactable(self, _kimlik("koy", ""), Vector3(float(ayar["en"]) + 0.6, 2.2, 1.8), Vector3(0, 1.1, -0.3))
	_bagla()


func _bagla() -> void:
	while is_inside_tree() and not is_instance_valid(_oyuncu):
		_oyuncu = get_tree().get_first_node_in_group("player") as Player
		_hud = get_tree().get_first_node_in_group("hud")
		if _oyuncu == null:
			await get_tree().process_frame
	if is_instance_valid(_oyuncu):
		_oyuncu.focus_changed.connect(_bakti)
		_oyuncu.interacted.connect(_bas)


func _kimlik(is_: String, tur: String) -> String:
	return "tamir%d_%s_%s" % [_no, is_, tur]


## Yatan yük (yığında ve sette). Fıçı dik durur, öbürleri yatık.
func _parca(ata: Node3D, tur: String, yer: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	ata.add_child(n)
	Yuk.model(n, tur)
	match tur:
		"barrel":
			n.rotation = Vector3(-PI * 0.5, 0, yaw)
		"plank":
			n.rotation.y = PI * 0.5 + yaw
		_:
			n.rotation.y = yaw
	n.position = yer + Vector3(0, float(BOY[tur]) * 0.5, 0)
	return n


func siradaki() -> String:
	return "" if bitti() else ayar["sira"][konan % (ayar["sira"] as Array).size()]


func bitti() -> bool:
	return konan >= int(ayar["adet"])


func _bakti(id: String) -> void:
	if _hud == null or not id.begins_with("tamir%d_" % _no):
		return
	var tur := id.get_slice("_", 2)
	var yazi := ""
	if tur != "" and elde == "" and not bitti() and (ayar["serbest"] or tur == siradaki()):
		yazi = tr("UI_PROMPT20_TAKE") % tr("UI_ITEM20_" + tur.to_upper())
	elif tur == "" and elde != "":
		yazi = tr("UI_PROMPT20_PUT")
	_hud.set_prompt(yazi)


func _bas(id: String) -> void:
	if not id.begins_with("tamir%d_" % _no):
		return
	var tur := id.get_slice("_", 2)
	if tur != "":
		al(tur)
	else:
		koy()
	_bakti(_oyuncu.focus_id)


func al(tur: String) -> bool:
	if elde != "" or bitti() or not (ayar["serbest"] or tur == siradaki()):
		return false
	elde = tur
	_yuk = Yuk.al(_oyuncu, tur, ayar["yuk"])
	return true


func koy() -> bool:
	if elde == "" or bitti():
		return false
	var tur := elde
	elde = ""
	Yuk.indir(_oyuncu, _yuk, self, global_position + Vector3(0, 0.8, 0))
	_yuk = null
	_yerlestir(tur)
	return true


## Konan yük sette yerini alır: boş olan en alçak sütuna oturur, set boydan boya yükselir
var _sutun: Array = []

func _yerlestir(tur: String) -> void:
	var n := maxi(int(float(ayar["en"]) / 0.68), 1)
	while _sutun.size() < n:
		_sutun.append(0.0)
	var i := 0
	for k in n:
		if float(_sutun[k]) < float(_sutun[i]) - 0.01:
			i = k
	var x := (i - (n - 1) * 0.5) * 0.68
	var y := float(_sutun[i])
	if tur == "plank":      # kalas boydan boya, en yüksek sütunun üstüne yatar
		x = 0.0
		y = float(_sutun.max())
		for k in n:
			_sutun[k] = y + float(BOY[tur])
	else:
		_sutun[i] = y + float(BOY[tur])
	var p := _parca(self, tur, Vector3(x, y, 0.0), randf_range(-0.08, 0.08))
	konan += 1
	Audio.sfx_at("tas", p, -10.5, 1.07)
	Vfx.dust(self, p.global_position, 0.4)
	Props.solid(self, Vector3(float(ayar["en"]) if tur == "plank" else 0.66, float(BOY[tur]), 0.7), Vector3(x, y + float(BOY[tur]) * 0.5, 0.0), Color.WHITE).get_child(0).visible = false
	_cagir("kondu", [tur, konan])
	if bitti():
		_cagir("bitti", [])


func _cagir(ad: String, d: Array) -> void:
	var cb: Callable = ayar.get(ad, Callable())
	if cb.is_valid():
		cb.callv(d)


func _exit_tree() -> void:
	if elde != "" and is_instance_valid(_oyuncu):
		Yuk.birak(_oyuncu, _yuk)
