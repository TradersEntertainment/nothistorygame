extends Node3D
## FENERLİ DEVRİYE: iki nöbetçi (biri meşaleli) belli bir yolda gidip gelir. Tehlike gözle görülür: meşalenin yerde aydınlattığı
## daire. Dairenin içinde, önlerinde ve arada duvar yokken kalan oyuncuyu önce durup süzerler, üstüne yürürler; sürerse
## `yakaladi` yayılır. Ne olacağını bölüm söyler (geri götürür); can, iş ve eşya kaybı yoktur. class_name YOK:
##   const Devriye := preload("res://scripts/level/fener_devriye.gd")
##   var d := Devriye.kur(self, player, hud, [Vector3…])      # yol noktaları sahne koordinatında; uçtan uca gidip gelir
##   d.yakaladi.connect(…)      # d.kisi[0]: konuşacak nöbetçi (meta "spk")
##   d.mesgul = true            # oyuncu bir işin başında, kaçamaz: devriye uzak uca çekilip bekler
##   d.basa(12.0)               # yakaladıktan sonra (kararma altında): uzak uçta bu kadar bekler, sonra yola düşer

signal yakaladi

const Goz := preload("res://scripts/acikdunya/kusku_gozu.gd")
const ISIK_M := 7.0              # önlerinde bu kadar uzağı görürler (meşalenin yere vuran ışığı)
const YAKIN_M := 2.4             # arkalarından bu kadar yaklaşan da duyulur
const DOLU_SN := 1.5             # ışığın kıyısında bu kadar kalan yakalanır (dibindeyse yarısı)

var oyuncu: Player
var hud: Hud
var yol: Array = []
var kisi: Array[Person] = []
var hiz := 1.25
var mesgul := false:
	set(v):
		if mesgul == v:
			return
		mesgul = v
		if not is_inside_tree() or _durdu:
			return
		if v:
			_bakiyor = false
			_supheli = 0.0
			_goz.call("goster", 0.0, 0)
			_git(_en_uzak())
		else:
			_mola = 1.0

var _i := 0
var _yon := 1
var _w: Array = []
var _mola := 0.0
var _supheli := 0.0
var _bakiyor := false
var _durdu := false              # yakaladı: bölüm `basa` diyene dek yerinde
var _son_gor := Vector3.INF
var _tik := 0.0
var _goz: Control


static func kur(ust: Node3D, p_oyuncu: Player, p_hud: Hud, noktalar: Array, opts := {}) -> Node3D:
	var d: Node3D = load("res://scripts/level/fener_devriye.gd").new()
	d.name = "FenerDevriye"
	d.set("oyuncu", p_oyuncu)
	d.set("hud", p_hud)
	d.set("yol", noktalar.duplicate())
	d.set("hiz", float(opts.get("hiz", 1.25)))
	ust.add_child(d)
	return d


## Yerde öten telsiz (player/telsiz.gd): çift, kendi yolunun telsize en yakın yerine yürür, o yana bakar, sonra yoluna döner. Yoldan
## çıkmadıkları için duvara girmezler; gözleri açıktır. İki kez kanarlar.
const DUY_M := 20.0
var _kandi := 0


func duyar_mi() -> bool:
	return not _durdu and not mesgul and _kandi < 2 and not kisi.is_empty() and kisi[0].is_visible_in_tree()


func duy(yer: Vector3, alet: Node3D) -> bool:
	if not duyar_mi() or _bakiyor or yol.size() < 2 or kisi[0].global_position.distance_to(yer) > DUY_M:
		return false
	_kandi += 1
	var en: Vector3 = yol[0]
	var yon := Vector3.FORWARD
	for i in yol.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(yer, yol[i], yol[i + 1])
		if i == 0 or q.distance_to(yer) < en.distance_to(yer):
			en = q
			yon = ((yol[i + 1] as Vector3) - (yol[i] as Vector3)).normalized()
	if en.distance_to(yer) < 1.2:      # telsiz yolun üstünde: üstüne basmazlar
		en += (kisi[0].global_position - yer).normalized() * 1.2
	_dur()
	_mola = INF
	for k in 2:
		kisi[k].look_target = alet
		_w.append(Walker.go(kisi[k], en + (Vector3.ZERO if k == 0 else Vector3(-yon.z, 0, yon.x) * 0.8 - yon * 0.6), hiz * 1.3))
	(_w[0] as Walker).arrived.connect(func() -> void: _mola = 9.0 if is_instance_valid(alet) and alet.get("bantli") else 4.5, CONNECT_ONE_SHOT)
	return true


func _ready() -> void:
	add_to_group("ses_duyar")
	for i in 2:
		var p := Person.new({"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "beard": i == 1,
			"skin": Color("d9a07a")})
		p.set_meta("spk", "SPK_CITY_GUARD" if i == 0 else "SPK_DEFENDER")
		add_child(p)
		p.global_position = _yer(0, i)
		if i == 0:
			p.equip("torch")
		else:
			p.equip("spear_shield", Color("9a1a22"))
		kisi.append(p)
	# Yerdeki ışık dairesi: oyuncu neresinin tehlikeli olduğunu görür
	var l := OmniLight3D.new()
	l.light_color = Color("ffa95a")
	l.light_energy = 2.6
	l.omni_range = ISIK_M + 1.5
	l.omni_attenuation = 0.9
	l.shadow_enabled = true
	l.position = Vector3(-0.28, 2.05, 0.45)
	kisi[0].add_child(l)
	_goz = Goz.new()
	hud.add_child(_goz)
	_mola = 2.0


func _exit_tree() -> void:
	if is_instance_valid(_goz):
		_goz.queue_free()


## i. nokta; ikinci nöbetçi bir adım yanda ve geride yürür
func _yer(i: int, kim: int) -> Vector3:
	var p: Vector3 = yol[i]
	if kim == 0:
		return p
	var o: Vector3 = yol[i - 1] if i > 0 else yol[1]
	var u := (p - o).normalized() if i > 0 else (o - p).normalized()
	return p - u * 1.1 + Vector3(-u.z, 0, u.x) * 0.8


func _en_uzak() -> int:
	var en := 0
	for i in yol.size():
		if (yol[i] as Vector3).distance_to(oyuncu.global_position) > (yol[en] as Vector3).distance_to(oyuncu.global_position):
			en = i
	return en


func _dur() -> void:
	for w in _w:
		if is_instance_valid(w):
			w.queue_free()
	_w.clear()


## Yolun i. noktasına (aradaki noktalardan geçerek değil, sıradaki noktadan başlayarak) yürürler
func _git(i: int) -> void:
	_dur()
	_i = i
	_mola = 0.0
	for k in 2:
		kisi[k].look_target = null
		_w.append(Walker.go(kisi[k], _yer(i, k), hiz))
	(_w[0] as Walker).arrived.connect(_vardi, CONNECT_ONE_SHOT)


func _vardi() -> void:
	_mola = 1.8 if not mesgul else INF


func _sonraki() -> void:
	if yol.size() < 2:
		return
	if _i + _yon < 0 or _i + _yon >= yol.size():
		_yon = -_yon
	_git(_i + _yon)


## Yakalananı bölüm geri götürdükten sonra: ikisi de ondan en uzak uçta, `bekle` sn sonra yola düşerler
func basa(bekle := 8.0) -> void:
	_dur()
	var i := _en_uzak()
	_i = i
	_yon = 1 if i == 0 else -1
	for k in 2:
		kisi[k].look_target = null
		kisi[k].global_position = _yer(i, k)
	_supheli = 0.0
	_bakiyor = false
	_goz.call("goster", 0.0, 0)
	_mola = bekle
	_durdu = false


## Bölüm geceyi bitirdi: kimseyi aramazlar, oldukları yerde dururlar
func birak() -> void:
	_durdu = true
	_goz.call("goster", 0.0, 0)
	_dur()


func _process(delta: float) -> void:
	if _durdu or kisi.is_empty() or not is_instance_valid(oyuncu):
		return
	if _mola > 0.0 and _mola != INF and not _bakiyor:
		_mola -= delta
		if _mola <= 0.0:
			_sonraki()
	_tik += delta
	if _tik < 0.1:
		return
	var dt := _tik
	_tik = 0.0
	var u := _gorunen() if not mesgul else INF
	if u < INF:
		_son_gor = oyuncu.global_position
		_supheli = minf(1.0, _supheli + dt / (DOLU_SN * lerpf(0.5, 1.0, clampf(u / ISIK_M, 0.0, 1.0))))
	else:
		_supheli = maxf(0.0, _supheli - dt * 0.4)
	_goz.call("goster", _supheli, 1 if _supheli < 0.5 else 2)
	if _supheli >= 1.0:
		_durdu = true
		_dur()
		for p in kisi:
			p.look_target = oyuncu
		_goz.call("goster", 0.0, 0)
		yakaladi.emit()
		return
	if _supheli > 0.2 and not _bakiyor:
		# Durup o yana dönerler, meşaleyi kaldırıp son gördükleri yere doğru birkaç adım atarlar
		_bakiyor = true
		_dur()
		kisi[0].look_target = oyuncu
		kisi[1].look_target = oyuncu
		Audio.sfx("cloth", -8.0, 0.8)
	elif _bakiyor and _supheli > 0.45 and _w.is_empty():
		var h := kisi[0].global_position + (_son_gor - kisi[0].global_position).limit_length(4.0)
		_w.append(Walker.go(kisi[0], h, hiz * 1.3))
	elif _bakiyor and _supheli <= 0.02:
		_bakiyor = false
		_git(_i)


## Oyuncuyu görüyorlarsa uzaklığı, görmüyorlarsa INF
func _gorunen() -> float:
	var g := kisi[0]
	var a := g.global_position + Vector3(0, 1.6, 0)
	var b := oyuncu.global_position + Vector3(0, 1.2, 0)
	var f := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var u := f.length()
	if u > ISIK_M or absf(b.y - a.y) > 3.0:
		return INF
	if u > YAKIN_M:
		var on := g.global_transform.basis.z
		on.y = 0.0
		if on.normalized().dot(f / u) < 0.2:
			return INF
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [oyuncu.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and (r["position"] as Vector3).distance_to(b) > 0.45:
		return INF
	return u
