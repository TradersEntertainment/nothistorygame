extends Node
## ÖNÜNE GEÇEN: girilmeyecek bir yere (tahtın dibi, kapalı kapının eşiği) yaklaşanın önüne nöbetçiler adım atar, yazı ne
## olduğunu söyler, biri geri duracağı yeri gösterir; oyuncu çekilince yerlerine dönerler. Kararma, ışınlanma, donma yok.
##   const OnuneGec := preload("res://scripts/npc/onune_gec.gd")
##   var o := OnuneGec.kur(self, player, hud, {"kisi": [m1, m2], "yer": [Vector3…, Vector3…],
##       "gir": func(p: Vector3, onde: bool) -> bool: return p.x < (2.4 if onde else 2.0), "yazi": tr("UI_…")})
## gir: oyuncu orada mı (onde: önü kesilmiş hâli; çıkış eşiği biraz geniş tutulsun ki gidip gelmesinler)
## engel: {"yer", "boy"}: nöbetçiler geçtiğinde kapanan, yalnız oyuncuya çarpan kutu (ön yüzü nöbetçinin yerinden en az 0.5 m ileride:
##   oyuncu dibine girince nöbetçi yerine varamıyordu) · acik: func() -> bool: iş bitti, kendini siler

const Donus := preload("res://scripts/npc/donus.gd")
const AYAR := {"kisi": [], "yer": [], "gir": Callable(), "acik": Callable(), "yazi": "", "hiz": 1.8, "engel": {}, "goster": false}

signal kesti
signal cekildi

var a := {}
var onde := false
var kez := 0
var _p: Player
var _hud: Hud
var _ev: Array = []            # [yer, dönüş]
var _is := false
var _kutu: StaticBody3D
var _yazi_t := 0.0


static func kur(host: Node, player: Player, hud: Hud, ayar: Dictionary) -> Node:
	var n: Node = load("res://scripts/npc/onune_gec.gd").new()
	n.name = "OnuneGec"
	n._p = player
	n._hud = hud
	n.a = AYAR.merged(ayar, true)
	host.add_child(n)
	return n


func _ready() -> void:
	for k: Node3D in a["kisi"]:
		_ev.append([k.global_position, k.global_rotation.y])
	var e: Dictionary = a["engel"]
	if not e.is_empty():
		_kutu = StaticBody3D.new()
		_kutu.add_to_group("player_only")
		_kutu.set_meta("no_climb", true)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = e["boy"]
		cs.shape = b
		cs.disabled = true
		_kutu.add_child(cs)
		add_child(_kutu)
		_kutu.global_position = e["yer"]


func _physics_process(delta: float) -> void:
	_yazi_t -= delta
	if onde and is_instance_valid(_p):      # yol kesen gözünü ayırmaz (boş bakış arası başını yana çeviriyordu)
		for k: Node3D in a["kisi"]:
			if is_instance_valid(k):
				Donus.bak(k, _p, true)
	if _is or not is_instance_valid(_p):
		return
	var bitti: bool = (a["acik"] as Callable).is_valid() and (a["acik"] as Callable).call()
	var ister: bool = not bitti and (a["gir"] as Callable).call(_p.global_position, onde)
	if ister != onde:
		_degis(ister)
	elif bitti and not onde:
		queue_free()


func _degis(v: bool) -> void:
	onde = v
	_is = true
	if _kutu:
		(_kutu.get_child(0) as CollisionShape3D).set_deferred("disabled", not v)
	if v:
		kez += 1
		kesti.emit()
		if _yazi_t <= 0.0 and String(a["yazi"]) != "":
			_yazi_t = 5.0
			_hud._toast(String(a["yazi"]), Color("ffd98a"), 2.6)
	var kisi: Array = a["kisi"]
	var say := [0]
	for i in kisi.size():
		var y: Vector3 = (a["yer"] as Array)[i] if v else _ev[i][0]
		_yuru(kisi[i], y, float(_ev[i][1]), say)
	while is_inside_tree() and say[0] < kisi.size():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if v and a["goster"] and is_instance_valid(kisi[0]):
		(kisi[0] as Person).look_target = _p
		(kisi[0] as Person).emote("point")
	elif not v:
		cekildi.emit()
	_is = false


func _yuru(k: Node3D, yer: Vector3, don: float, say: Array) -> void:
	if is_instance_valid(k):
		k.set("look_target", _p if onde else null)
		await Stage.approach(k, yer, 0.0, float(a["hiz"]) if onde else 1.5)
	if is_instance_valid(k) and is_inside_tree() and not onde:      # öndeyken bakışı döndürür; yerine dönünce eski yönüne
		Donus.cevir(k, k.rotation.y + angle_difference(k.global_rotation.y, don))
	say[0] += 1
