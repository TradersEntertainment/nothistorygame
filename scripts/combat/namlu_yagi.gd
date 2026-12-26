extends Node3D
## Atıştan sonra kızgın namluya yağ: oyuncu küpten testiyi doldurur, namlunun tüten yerlerine sırayla döker; yağ değen yerin dumanı kesilir.
## Kurulur: `var y := NamluYagi.kur(self, top, {"kup": Vector3(-3.4, 0, -2.0)})`; `await y.bitti` ya da `y.suruyor()`; erken kapatmak: `y.birak()`
## Ayarlar AYAR tablosunda. Yerler topun yerelinde (namlu ekseni z, ağız -Z); top: hazır top düğümü (ör. TopIsi.top).

const PATH := "res://scripts/combat/namlu_yagi.gd"
const Mutfak := preload("res://scripts/level/mutfak.gd")

signal bitti

const AYAR := {
	"kup": Vector3(-3.4, 0.0, -2.0),      # yağ küpünün yeri
	"kup_kur": false,                     # küp sahnede yoksa modeli de konur
	"noktalar": [-2.4, 0.3, 2.6],         # namlu boyunca kızgın yerler (z); küpe yakın olandan başlanır
	"sirt": Vector2(0.45, 1.9),           # yağın değdiği yer: eksenden yana, topun tabanından yukarı
	"en": 2.7,                            # E'nin namlunun iki yanında tuttuğu genişlik
	"dok_sn": 1.5,
	"baktir": Callable(),                 # her döküşten sonra (kaçıncı: int), ör. ustanın başını sallaması
	"yazi": {"al": "UI_TOP_YAG_AL", "dok": "UI_TOP_YAG_DOK", "e_al": "UI_TOP_YAG_E_AL", "e_dok": "UI_TOP_YAG_E_DOK"},
}

static var _sayac := 0

var a := {}
var _no := ""      # bir sahnede iki top: etkileşim adları karışmasın
var top: Node3D
var player: Player
var hud: Hud
var dokulen := 0
var _hal := ""              # "al" küpten al, "dok" sıradaki yere dök, "dokuyor", "" bitti
var _testi: Node3D
var _kup_e: Node3D
var _yer_e: Node3D
var _z: Array = []
var _duman_t := 0.0
var _yazdim := false


static func kur(host: Node3D, p_top: Node3D, ayar := {}) -> Node3D:
	var n: Node3D = load(PATH).new()
	n.set("a", AYAR.merged(ayar, true))
	n.set("top", p_top)
	n.name = "NamluYagi"
	host.add_child(n)
	return n


func _ready() -> void:
	_sayac += 1
	_no = str(_sayac)
	player = get_tree().get_first_node_in_group("player") as Player
	hud = get_tree().get_first_node_in_group("hud") as Hud
	_z = (a["noktalar"] as Array).duplicate()
	var kz: float = (a["kup"] as Vector3).z
	_z.sort_custom(func(x: float, y: float) -> bool: return absf(x - kz) < absf(y - kz))
	if a["kup_kur"]:
		Mutfak.esya(top, "esya_toprak_comlek", a["kup"], Vector3(0.8, 0.95, 0.8), 40.0)
	_kup_e = Props.interactable(top, "nyagi_kup" + _no, Vector3(1.2, 1.5, 1.2), (a["kup"] as Vector3) + Vector3(0, 0.75, 0))
	_hal = "al"
	player.focus_changed.connect(_odak)
	player.interacted.connect(_kullan)
	_yaz(tr(a["yazi"]["al"]), (a["kup"] as Vector3) + Vector3(0, 0.9, 0))
	player.odak_yenile()


func suruyor() -> bool:
	return _hal != ""


## İşi olduğu yerde kapatır (bölüm bitiyor): testi elden iner
func birak() -> void:
	if _hal == "":
		return
	_hal = ""
	if player.focus_changed.is_connected(_odak):
		player.focus_changed.disconnect(_odak)
		player.interacted.disconnect(_kullan)
	for e: Variant in [_kup_e, _yer_e]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
		if is_instance_valid(e):
			e.queue_free()
	if is_instance_valid(_testi):
		player.release_both()
		player.drop_prop()
	if hud:
		hud.set_objective("")
		if _yazdim:
			hud.set_prompt("")
	bitti.emit()


func _exit_tree() -> void:
	if is_instance_valid(_testi) and is_instance_valid(player):
		player.release_both()


## Yağ bekleyen yerler ince ince tüter
func _process(delta: float) -> void:
	_duman_t -= delta
	if _hal == "" or _duman_t > 0.0 or not is_instance_valid(top):
		return
	_duman_t = 1.1
	for i in range(dokulen, _z.size()):
		Vfx.steam(self, to_local(top.to_global(Vector3(0, (a["sirt"] as Vector2).y + 0.2, _z[i]))), false, 1.0)


func _yaz(yazi: String, yer: Vector3) -> void:
	if hud:
		hud.set_objective(yazi, top.to_global(yer))


func _odak(id: String) -> void:
	var k := ""
	if id == "nyagi_kup" + _no and _hal == "al":
		k = a["yazi"]["e_al"]
	elif id == "nyagi_yer" + _no and _hal == "dok":
		k = a["yazi"]["e_dok"]
	if k != "":
		_yazdim = true
		hud.set_prompt.call_deferred(tr(k))      # bölümün kendi odak işleyicisi aynı anda istemi silebilir
	elif _yazdim:
		_yazdim = false
		hud.set_prompt("")


func _kullan(id: String) -> void:
	if id == "nyagi_kup" + _no and _hal == "al":
		_al()
	elif id == "nyagi_yer" + _no and _hal == "dok":
		_dok()


func _al() -> void:
	Audio.sfx("bronze_pour", -20.0, 1.5)
	_testi = Node3D.new()
	Mutfak.esya(_testi, "esya/el/esya_testi", Vector3(0, -0.16, 0), Vector3(0.2, 0.32, 0.2), 200.0)
	Props.strip_outlines(_testi)
	player.hold_model(_testi)
	_testi.position = Vector3(0.05, -0.29, -0.5)
	_testi.rotation = Vector3(0, 0, -0.08)
	player.hold_both(Vector3(-0.1, -0.03, 0.02), Vector3(0.1, 0.0, 0.02), _testi)      # iki avuç testinin karnında
	_siradaki()


func _siradaki() -> void:
	if is_instance_valid(_yer_e):
		_yer_e.queue_free()
	_hal = "dok"
	var z: float = _z[dokulen]
	_yer_e = Props.interactable(top, "nyagi_yer" + _no, Vector3(a["en"], 2.6, 1.7), Vector3(0, 1.3, z))
	var sayi := " · %d/%d" % [dokulen, _z.size()] if _z.size() > 1 else ""
	_yaz(tr(a["yazi"]["dok"]) + sayi, Vector3(0, (a["sirt"] as Vector2).y, z))
	player.odak_yenile()


func _dok() -> void:
	_hal = "dokuyor"
	hud.set_prompt("")
	_yazdim = false
	var sirt: Vector2 = a["sirt"]
	var yan := -1.0 if top.to_local(player.global_position).x < 0.0 else 1.0
	var son := top.to_global(Vector3(yan * sirt.x, sirt.y, _z[dokulen]))
	player.frozen = true
	Stage.oyuncu_don(player, son, 0.25)
	if is_instance_valid(_testi):
		create_tween().tween_property(_testi, "rotation", Vector3(-1.25, 0, 0.15), 0.4).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.42, false).timeout
	# Yağ testinin ağzından namlunun sırtına akar; değdiği yer cızırdayıp tüter
	var bas: Vector3 = _testi.to_global(Vector3(0, 0.155, -0.035)) if is_instance_valid(_testi) else player.camera.to_global(Vector3(0.05, -0.25, -0.7))
	var v := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(bas, bas.lerp(son, 1.4) + Vector3(0, -0.5, 0), 1))
	if not v.is_empty():
		son = v["position"]
	var ak := Node3D.new()
	add_child(ak)
	Stage.rope(ak, to_local(bas), to_local(son), 0.02, 0.012, Color("c9a02c"))
	Audio.sfx("bronze_pour", -16.0, 1.6)
	Audio.sfx("fuse_burn", -8.0, 0.8)
	Vfx.steam(self, to_local(son), true, a["dok_sn"])
	await get_tree().create_timer(float(a["dok_sn"]), false).timeout
	ak.queue_free()
	if is_instance_valid(_testi):
		create_tween().tween_property(_testi, "rotation", Vector3(0, 0, -0.08), 0.25)
	if _hal != "dokuyor":      # bu arada kapatıldı
		return
	player.frozen = false
	dokulen += 1
	if (a["baktir"] as Callable).is_valid():
		(a["baktir"] as Callable).call(dokulen)
	if dokulen < _z.size():
		_siradaki()
	else:
		birak()
