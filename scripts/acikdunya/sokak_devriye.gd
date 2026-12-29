extends Node
## SOKAK DEVRİYESİ: gece şehrinde fenerli iki nöbetçi (level/fener_devriye.gd) bir yolda gidip gelir. Işığına giren oyuncuya
## seslenir, peşinden koşarlar (npc/kovalayan.gd). Uzaklaşan, köşeyi dönen ya da samana saklanan kurtulur; yakalanan kolundan tutulup
## geldiği yana birkaç adım götürülür ve salınır (level/yakalanma.gd). Can, eşya, görev kaybı ve kararma yok.
##   const SokakDevriye := preload("res://scripts/acikdunya/sokak_devriye.gd")
##   var d := SokakDevriye.kur(self, player, hud, [A, B], {"geri": rampa_basi, "gizli": kural.gizli, "zemin": func(x, z) -> float})
##   d.birak()                     # boru çaldı: kovalama biter, kimseyi aramazlar
##   SokakDevriye.hat(self, player, orta, yan, 14.0)      # ortanın iki yanında yürünebilen en uzun çizgi ([]: yer yok)

signal kovaladi
signal kurtuldu
signal yakaladi(kez: int)

const Devriye := preload("res://scripts/level/fener_devriye.gd")
const Kovalayan := preload("res://scripts/npc/kovalayan.gd")
const Yakalanma := preload("res://scripts/level/yakalanma.gd")
const UZAK := 17.0              # bundan uzağa kaçan görülmez
const KAYIP_SN := 2.6
const KIM := ["SPK_CITY_GUARD", "UI_STREET_BYZSOL"]
const AYAR := {"geri": Vector3.INF, "gizli": Callable(), "zemin": Callable(), "gor": "CL_BARK_CURFEW", "tut": ["DST_WARN_B_1", "DST_WARN_B_2"],
	"sal": "DST_WARN_B_3", "cubuk": "UI_CHASE17E", "gotur": 9.0, "hiz": 1.3}

var a := {}
var d: Node3D
var kez := 0                    # yakalanma
var kovalama := 0
var _host: Node3D
var _p: Player
var _hud: Hud
var _kov: Node
var _kayip := 0.0
var _gor_t := 0.0
var _goruyor := true


static func kur(host: Node3D, player: Player, hud: Hud, yol: Array, ayar := {}) -> Node:
	var n: Node = load("res://scripts/acikdunya/sokak_devriye.gd").new()
	n.name = "SokakDevriye"
	n._host = host
	n._p = player
	n._hud = hud
	n.a = AYAR.merged(ayar, true)
	host.add_child(n)
	n.d = Devriye.kur(host, player, hud, yol, {"hiz": n.a["hiz"]})
	n.d.connect("yakaladi", n._gordu)
	return n


## Ortadan iki yana, önü kapanana ya da zemin sıçrayana dek yürünen çizginin iki ucu
static func hat(host: Node3D, player: Player, orta: Vector3, yan: Vector3, boy := 14.0) -> Array:
	var uz := host.get_world_3d().direct_space_state
	var uclar: Array = []
	for s: float in [-1.0, 1.0]:
		var p := orta
		var git := 0.0
		while git < boy:
			var q := p + yan * s * 1.0
			var fy := Unclip.floor_y(player, q, 1.2, 1.6)
			if is_nan(fy) or absf(fy - p.y) > 0.45:
				break
			q.y = fy
			var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), q + yan * s * 0.7 + Vector3(0, 0.9, 0), 1, [player.get_rid()])
			if not uz.intersect_ray(r).is_empty() or Unclip.in_solid(player, q + Vector3(0, 0.95, 0), 0.35):
				break
			p = q
			git += 1.0
		uclar.append(p)
	return uclar if (uclar[0] as Vector3).distance_to(uclar[1]) > 6.0 else []


func birak() -> void:
	_kov_bitir()
	if is_instance_valid(d):
		d.call("birak")


func kovaliyor() -> bool:
	return is_instance_valid(_kov)


func _soyle(key: String) -> void:
	if key != "" and not _hud.line_open:
		_hud.witness_bark(d.kisi[0], KIM[1], KIM[0], key)


func _kov_bitir() -> void:
	if is_instance_valid(_kov):
		_kov.call("dur")
		_hud.set_chase("", 0.0)
	_kov = null


func _gordu() -> void:
	kovalama += 1
	_soyle(a["gor"])
	_kayip = 0.0
	_goruyor = true
	_kov = Kovalayan.kur(_host, d.kisi, {"zemin": a["zemin"], "engel": 1, "basla": 1.1, "hiz": 3.9, "kesen_hiz": 4.2, "gor": 12.0})
	_kov.connect("yakaladi", _tuttu)
	kovaladi.emit()


func _process(dt: float) -> void:
	if not is_instance_valid(_kov) or not is_instance_valid(_p):
		return
	_hud.set_chase(tr(a["cubuk"]), float(_kov.get("yakinlik")))
	_gor_t -= dt
	if _gor_t <= 0.0:
		_gor_t = 0.2
		_goruyor = _gorur()
	_kayip = 0.0 if _goruyor else _kayip + dt
	if _kayip > KAYIP_SN:
		_kov_bitir()
		kurtuldu.emit()
		_devam(3.0)


func _gorur() -> bool:
	if (a["gizli"] as Callable).is_valid() and (a["gizli"] as Callable).call():
		return false
	var uz := _p.get_world_3d().direct_space_state
	for k: Person in d.kisi:
		if k.global_position.distance_to(_p.global_position) > UZAK:
			continue
		var q := PhysicsRayQueryParameters3D.create(k.global_position + Vector3(0, 1.6, 0), _p.global_position + Vector3(0, maxf(0.7, _p.eye_height - 0.2), 0), 1, [_p.get_rid()])
		var h := uz.intersect_ray(q)
		if h.is_empty() or (h["position"] as Vector3).distance_to(q.to) < 0.6:
			return true
	return false


## Yola dönerler: önce oyuncudan uzak uca yürürler
func _devam(bekle: float) -> void:
	d.set("_durdu", false)
	d.set("mesgul", false)
	d.set("mesgul", true)
	await get_tree().create_timer(bekle, false).timeout
	if is_instance_valid(d):
		d.set("mesgul", false)


func _tuttu(kisi: Node3D) -> void:
	kez += 1
	_kov_bitir()
	yakaladi.emit(kez)
	_soyle((a["tut"] as Array)[mini(kez, (a["tut"] as Array).size()) - 1])
	var bas := _p.global_position
	var geri: Vector3 = a["geri"]
	var yon := (geri - bas) * Vector3(1, 0, 1) if geri != Vector3.INF else (bas - kisi.global_position) * Vector3(1, 0, 1)
	var m := minf(float(a["gotur"]), yon.length())
	yon = yon.normalized()
	var r := PhysicsRayQueryParameters3D.create(bas + Vector3(0, 0.9, 0), bas + yon * (m + 0.8) + Vector3(0, 0.9, 0), 1, [_p.get_rid()])
	var h := _p.get_world_3d().direct_space_state.intersect_ray(r)
	if not h.is_empty():
		m = maxf(0.0, bas.distance_to(h["position"]) - 1.0)
	if m > 2.5:
		var hedef := bas + yon * m
		if (a["zemin"] as Callable).is_valid():
			hedef.y = float((a["zemin"] as Callable).call(hedef.x, hedef.z))
		await Yakalanma.geri(_host, hedef, {"tutan": kisi, "kisa": 1000.0, "doner": false, "zemin": a["zemin"]})
	else:
		await Yakalanma.it(_host, kisi.global_position, 2.0)
	if not is_inside_tree():
		return
	_soyle(a["sal"])
	_devam(9.0)
