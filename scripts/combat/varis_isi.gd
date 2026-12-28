extends Node
## VARINCA İŞ (ortak parça): yerine varan asker boş durmaz. Kalkanının ardına siner, siperden bakar, ok ya da taş atar, merdivene
## tırmanıp geri atılır. Hareketlerin hepsi var olan parçalardan (Nisanci, DostTepki, ClimbAnim, "crouch" ve "fall" duruşları).
## Kurulum:
##   const VarisIsi := preload("res://scripts/combat/varis_isi.gd")
##   VarisIsi.ver(azap, "siper", {"bak": gedik, "oyuncu": player})
##   VarisIsi.yuru(azap, yer, _zemin, 3.4, "ok", {"bak": sur_ustu, "oyuncu": player, "nisanci": {"dost": savunanlar}})
##   VarisIsi.dagit(dalga, ["kalkan", "ok", "siper"], {"bak": gedik, "oyuncu": player, "merdivenler": [m1, m2]})
## İşler: "kalkan" (kalkanı varsa başının üstüne kaldırıp siner, ara sıra indirip bakar) · "siper" (çömelir, doğrulup bakar) ·
## "ok" / "tas" (Nisanci) · "tirman" (merdiven ister; tepeye varmadan geri atılır, düşer, doğrulur, yine dener) · "bekle"
## Ayar: "bak": Vector3 ya da Node3D · "oyuncu": Player · "tepki": true (DostTepki takılıysa dokunulmaz, değilse takılır) · "siner":
## Vector2(2.5, 5) sn · "bakar": Vector2(0.9, 1.8) sn · "hedefler": [Vector3, …] okun/taşın gideceği yerler (mazgallar; kimseye hasar
## vermez) · "nisanci": Nisanci'nin kendi ayarları ("dost": vurulacak kişiler) · "merdiven" · "atilir": 0.75 (merdivenin bu kadarına
## çıkınca) · "tekrar": true · "geri": Vector3 (tekrar yoksa düşenin çekildiği yer) · "zemin": (x, z) -> y
## İşin sonu: `await v.dur()` (asker ayağa kalkar, silahını indirir; merdivendeki kayarak iner, düşen doğrulur; ardından yürütülebilir).
## Kaç kişi, kim ölür, dalga kaç sn: bölümündür.

const PATH := "res://scripts/combat/varis_isi.gd"
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const Tirman := preload("res://scripts/npc/climb_anim.gd")
const Donus := preload("res://scripts/npc/donus.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const ISLER := ["kalkan", "siper", "ok", "tas", "tirman", "bekle"]

signal atildi(kisi: Node3D)      # merdivenden geri atıldı

var kisi: Node3D
## Rig.STATIC_POSES sırası: gövde, bacaklar, dizler, kollar, dirsekler, kol açıklığı, gövdenin inişi ("crouch" + eller tepede)
const BAS_ORT := [0.42, -1.5, -1.35, 2.3, 2.1, -2.9, -2.9, -0.9, -0.9, -0.6, -0.46]

var is_adi := "siper"
var ayar := {}
var sayi := 0                    # yapılan iş turu (ölçüm)
var _tepki: Node
var _nisanci: Node
var _t := 0.0
var _sindi := false
var _bitti := false
var _tirman_no := 0
var _dusuyor := false
var _rng := RandomNumberGenerator.new()


static func ver(p_kisi: Node3D, p_is: String, p_ayar := {}) -> Node:
	assert(p_is in ISLER, "VarisIsi: böyle iş yok: " + p_is)
	birak(p_kisi)
	var n: Node = (load(PATH) as GDScript).new()
	n.name = "VarisIsi"
	n.set("kisi", p_kisi)
	n.set("is_adi", p_is)
	n.set("ayar", p_ayar)
	p_kisi.add_child(n)
	return n


## Yürüyüp varınca işe başlar. Yürürken bölüm kişiyi başka yere yollarsa (meta "stage_walk" değişir) iş başlamaz
static func yuru(p_kisi: Node3D, yer: Vector3, zemin: Callable, hiz: float, p_is: String, p_ayar := {}) -> void:
	birak(p_kisi)
	await Stage.walk_on_ground(p_kisi, yer, zemin, hiz)
	if is_instance_valid(p_kisi) and p_kisi.is_inside_tree() and Vector2(p_kisi.global_position.x - yer.x, p_kisi.global_position.z - yer.z).length() < 1.5:
		var a := p_ayar.duplicate()
		a["zemin"] = p_ayar.get("zemin", zemin)
		ver(p_kisi, p_is, a)


## Kalabalığa sırayla iş dağıtır. "merdivenler": her merdivene bir tırmanan; merdiveni kalmayan "tirman" siper alır
static func dagit(kisiler: Array, desen: Array, p_ayar := {}) -> Array:
	var bos: Array = (p_ayar.get("merdivenler", []) as Array).duplicate()
	var cikan: Array = []
	for i in kisiler.size():
		if not is_instance_valid(kisiler[i]):
			continue
		var a := p_ayar.duplicate()
		var j: String = desen[i % desen.size()]
		if j == "tirman" and not a.has("merdiven"):
			if bos.is_empty():
				j = "siper"
			else:
				a["merdiven"] = bos.pop_front()
		cikan.append(ver(kisiler[i], j, a))
	return cikan


static func birak(p_kisi: Node) -> void:
	var eski := p_kisi.get_node_or_null(^"VarisIsi") if is_instance_valid(p_kisi) else null
	if eski != null:
		eski.name = "VarisIsiEski"
		eski.call("dur")


func _ready() -> void:
	_rng.seed = int(kisi.get_instance_id() % 1000003) + 1453
	_t = _rng.randf_range(0.1, 0.9)      # yan yana varanlar aynı anda çömelmesin
	if Stage.fast():
		set_process(false)
		return
	var oyuncu: Player = ayar.get("oyuncu")
	_tepki = kisi.get_node_or_null(^"DostTepki")
	if _tepki == null and ayar.get("tepki", true) and oyuncu != null:
		_tepki = DostTepki.tak(kisi, oyuncu, {"izle": false})
	match is_adi:
		"ok", "tas":
			var a: Dictionary = {"silah": "yay" if is_adi == "ok" else "tas", "yurur": false}
			if ayar.has("hedefler"):
				a["pay"] = 0.0
			elif not (ayar.get("nisanci", {}) as Dictionary).has("dost"):
				a["bos"] = Vector2(9, 16) if is_adi == "ok" else Vector2(5, 9)      # hedef verilmediyse baktığı yöne atar
				a["pay"] = 0.0
			a.merge(ayar.get("nisanci", {}), true)
			var p := _bak_yeri()
			if p != Vector3.INF:
				Stage.face(kisi, p)      # Nisanci durduğu yönü "evi" sayar
			_nisanci = Nisanci.tak(kisi, oyuncu, a)
			_t = _rng.randf_range(0.6, 2.4)
		"tirman":
			if is_instance_valid(ayar.get("merdiven")):
				_tirman_dongu()
			else:
				is_adi = "siper"


func dur() -> void:
	if _bitti:
		return
	_bitti = true
	_tirman_no += 1
	set_process(false)
	if is_instance_valid(_nisanci):
		_nisanci.call("dur")
		_nisanci.queue_free()
	if is_instance_valid(kisi):
		var ca := Tirman.of(kisi)
		if ca != null and is_adi == "tirman":      # merdivende: ellerini dikmede kaydırıp iner, havada bırakılmaz
			ca.set("brace", 0.0)
			ca.set("sliding", true)
			ca.call("go_to", 0.0, 3.0)
			var t := 0.0
			while is_instance_valid(ca) and is_instance_valid(kisi) and float(ca.get("s")) > 0.05 and t < 6.0:
				await get_tree().process_frame
				t += get_process_delta_time()
			if is_instance_valid(ca):
				ca.call("release", true, "")
		while _dusuyor and is_instance_valid(kisi):
			await get_tree().process_frame
		if is_instance_valid(kisi):
			_dogrul()
	queue_free()


func _rig() -> Rig:
	return kisi.get("rig") as Rig if is_instance_valid(kisi) else null


func _saglam() -> bool:
	return not _bitti and is_inside_tree() and is_instance_valid(kisi) and kisi.is_visible_in_tree() and not kisi.has_meta("corpse") \
		and not kisi.has_meta("yigilma") and not kisi.has_meta("gun_down") and not kisi.has_meta("yarali")


func _process(delta: float) -> void:
	if is_adi == "tirman" or not _saglam():
		return
	if is_adi in ["ok", "tas"]:
		_hedefe_at(delta)
		return
	var r := _rig()
	if r == null or bool(kisi.get("talking")) or (_tepki != null and is_instance_valid(_tepki) and bool(_tepki.call("mesgul"))):
		return
	if r.lock > 0:
		return
	_yone_don(delta)
	if is_adi == "bekle":
		return
	_t -= delta
	if _t > 0.0:
		return
	if _sindi:
		_dogrul()
		var b: Vector2 = ayar.get("bakar", Vector2(0.9, 1.8))
		_t = _rng.randf_range(b.x, b.y)
	else:
		_sin()
		var s: Vector2 = ayar.get("siner", Vector2(2.5, 5.0))
		_t = _rng.randf_range(s.x, s.y)
		sayi += 1


## "hedefler": iki atış arası Nisanci'nin kendi "bekle"si kadar; siperdeyken (tehdit) atmaz
func _hedefe_at(delta: float) -> void:
	var h: Array = ayar.get("hedefler", [])
	if h.is_empty() or not is_instance_valid(_nisanci) or not str(_nisanci.get("durum")) in ["bek", "sip"]:
		return
	_t -= delta
	if _t > 0.0 or (is_instance_valid(_tepki) and bool(_tepki.call("mesgul"))):
		return
	var b: Vector2 = _nisanci.get("bekle")
	_t = _rng.randf_range(b.x, b.y)
	if _nisanci.call("at_simdi", h[_rng.randi() % h.size()]):
		sayi += 1


func _isle(a: String) -> void:
	var r := _rig()
	if r != null:
		r.activity = a
	if kisi is Person:
		(kisi as Person).activity = a


func _sin() -> void:
	_sindi = true
	var r := _rig()
	if r == null or not r.activity in ["", "sohbet_dinle", "sohbet_el", "goge_bak"]:
		return
	_isle("crouch")
	# Eli boş olan başını kollarıyla örter: çömelme duruşu siperde silah ya da kalkan tutana göre, boş avuçlar öne açık kalıyordu
	if r.poz_ek.is_empty() and not r._el_dolu(0) and not r._el_dolu(1) and r.arm_shield == null:
		r.poz_ek = BAS_ORT.duplicate()
	# Kalkanı ön kolunda taşıyan Person başının üstüne kaldırır; Soldier'ınki kolunda, önünde kalır (tek duruşu o)
	if is_adi == "kalkan" and kisi is Person and is_instance_valid(r.shield_node) and r.arm_shield == r.shield_node:
		BattleExtras.kalkan_kaldir(kisi as Person)


func _dogrul() -> void:
	if not _sindi:
		return
	_sindi = false
	var r := _rig()
	if r == null:
		return
	if r.poz_ek == BAS_ORT:
		r.poz_ek = []
	if r.activity == "crouch":
		_isle("")
	if is_adi == "kalkan" and kisi is Person and is_instance_valid(r.shield_node) and r.shield_up > 0 and kisi.has_meta("armed"):
		BattleExtras.kalkan_indir(kisi as Person)


func _bak_yeri() -> Vector3:
	var b: Variant = ayar.get("bak")
	if b is Vector3:
		return b
	if typeof(b) == TYPE_OBJECT and is_instance_valid(b) and b is Node3D:
		return (b as Node3D).global_position
	return Vector3.INF


func _yone_don(delta: float) -> void:
	var p := _bak_yeri()
	if p == Vector3.INF:
		return
	var yon := p - kisi.global_position
	var ust := kisi.get_parent() as Node3D      # güverte gibi dönen yerde ebeveyn çerçevesinde
	if ust != null:
		yon = ust.global_basis.inverse() * yon
	if Vector2(yon.x, yon.z).length() > 0.3:
		Donus.adim(kisi, atan2(yon.x, yon.z), delta)


# ---------------------------------------------------------------- merdiven

func _sn(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _tirman_dongu() -> void:
	_tirman_no += 1
	var no := _tirman_no
	var m: Node3D = ayar["merdiven"]
	var zemin := YerSor.bic(ayar.get("zemin", Callable()))
	await _sn(_rng.randf_range(0.2, 1.4))
	while no == _tirman_no and _saglam() and is_instance_valid(m):
		var on: Vector3 = m.call("front_dir")
		var dip: Vector3 = m.call("point_at", 0.0)
		var ayak := dip + on * 0.55
		if Vector2(kisi.global_position.x - ayak.x, kisi.global_position.z - ayak.z).length() > 0.7:
			await Stage.approach(kisi, ayak, 0.0, 2.6, Vector3.ZERO, zemin)
			if no != _tirman_no or not _saglam() or not is_instance_valid(m):
				return
		var r := _rig()
		if r != null:
			r.activity = ""
		var ca: Node = Tirman.attach(kisi, m, 0.0, "varis")
		ca.call("blend_from", kisi.global_position, 0.5)
		ca.call("go_to", float(m.get("height")) * clampf(float(ayar.get("atilir", 0.75)), 0.2, 1.0), 1.2)
		var t := 0.0
		while is_instance_valid(ca) and t < 25.0 and float(ca.get("s")) < float(ca.get("goal")) - 0.02:
			await get_tree().process_frame
			if no != _tirman_no or not is_instance_valid(kisi):
				return
			if not get_tree().paused:
				t += get_process_delta_time()
		if not is_instance_valid(ca):
			return
		sayi += 1
		ca.set("brace", 1.0)      # yukarıdan itilir: önce basamağa yapışır, sonra kopar
		await _sn(0.5)
		if no != _tirman_no or not is_instance_valid(kisi) or not is_instance_valid(ca):
			return
		await _dus(ca, on, zemin)
		if no != _tirman_no or not _saglam():
			return
		if not ayar.get("tekrar", true):
			if ayar.has("geri"):
				await Stage.approach(kisi, ayar["geri"], 0.0, 1.8, Vector3.ZERO, zemin)
			is_adi = "siper"      # yaşadıysa siper alır, yeniden çıkmaz
			return
		_sin()
		await _sn(_rng.randf_range(2.0, 4.5))
		_dogrul()


## Kopuş ve düşüş: sırtüstü geriye savrulur, bir süre yatar, doğrulur (30'un devrilen merdivenindeki yol)
func _dus(ca: Node, on: Vector3, zemin: Callable) -> void:
	var k := kisi
	_dusuyor = true
	var donmez: bool = k.has_meta("no_turn")
	k.set_meta("no_turn", true)
	ca.call("release", true, "fall")
	atildi.emit(k)
	if sayi <= 1:      # her düşüşte çığlık atılmaz
		Audio.sfx_at("fall_scream", k, -9.0)
	var yer := k.global_position + Vector3(on.x, 0, on.z).normalized() * 3.2
	var dip: float = float(zemin.call(yer.x, yer.z)) if zemin.is_valid() else YerSor.y(k, Callable(), yer, (ayar["merdiven"] as Node3D).global_position.y)
	var bas := k.global_position
	var sn := clampf(sqrt(maxf(bas.y - dip, 0.5) / 4.9), 0.45, 1.3)
	var tw := k.create_tween()
	tw.tween_method(func(u: float) -> void:
		k.global_position = Vector3(lerpf(bas.x, yer.x, u), lerpf(bas.y, dip, u * u), lerpf(bas.z, yer.z, u))
		k.rotation.x = -1.4 * smoothstep(0.0, 1.0, u), 0.0, 1.0, sn)
	await _sn(sn)
	if not is_instance_valid(k):
		return
	Audio.sfx_at("dus_govde", k, -10.0)
	await _sn(2.2)
	if not is_instance_valid(k):
		return
	var tk := k.create_tween()
	tk.tween_property(k, "rotation:x", 0.0, 0.9)
	await _sn(0.95)
	if not is_instance_valid(k):
		return
	var r := k.get("rig") as Rig
	if r != null and r.activity == "fall":
		r.activity = ""
	if not donmez:
		k.remove_meta("no_turn")
	_dusuyor = false
