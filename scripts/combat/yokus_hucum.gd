extends Node
## YOKUŞ HÜCUMU (ortak parça): gediğin, barikatın, setin önüne varan askerler orada bekleşmez. Sırayla yokuşa tırmanır, yukarıdan
## atılan taş ya da okla durur, kimi geri geri iner, kimi yuvarlanır, kalkar, yerine döner; bekleyen siner, bakar, kalkanını kaldırır.
## Kurulum:
##   const YokusHucum := preload("res://scripts/combat/yokus_hucum.gd")
##   var h := YokusHucum.kur(self, dalga, {"dip": gedik_dibi, "tepe": gedik_tepesi, "zemin": _zemin, "oyuncu": player, "atanlar": [tasci]})
##   h.ekle(asker)              # sonradan varan; h.ekle(asker, "kalkan"): beklerken işi bu
##   await h.birak(asker)       # bölüm onu başka yere yürütecek (yuvarlanan önce doğrulur)
##   h.dur()                    # hücum bitti: herkes bırakılır
## Ayar: "dip"/"tepe": yokuşun ayağı ve üstü · "en": 3.0 m (yana yayılma) · "kadar": Vector2(0.55, 0.85) yokuşun ne kadarına çıkılır ·
## "ayni_anda": 2 · "ara": Vector2(0.8, 2.2) sn · "isler": ["kalkan", "siper"] bekleyenin işi (VarisIsi) · "is_ayar": VarisIsi ayarları ·
## "atanlar": [Nisanci, …] tırmanana taşı/oku bunlardan boştaki en yakını atar (yoksa ayağı kayar) · "yuvarlanir": 3 (kaç inişte bir
## yuvarlanma) · "ses": true.
## Kimse ölmez, kimseye hasar verilmez: kaç kişi düşer, dalga kaç sn, bölümündür. Görünmeyen hücumda (uzak, gizli) de zararsızdır.

const PATH := "res://scripts/combat/yokus_hucum.gd"
const VarisIsi := preload("res://scripts/combat/varis_isi.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")

signal geri_atildi(kisi: Node3D)

var ayar := {}
var cikis := 0                    # ölçüm: kaç tırmanış oldu
var _k := {}                      # kişi -> {"yer": bekleme yeri, "is": iş adı, "hal": "bek" | "cik" | "dus"}
var _sira: Array = []
var _t := 1.0
var _bitti := false
var _rng := RandomNumberGenerator.new()
var _ses_t := -100.0
var _birakan := 0


static func kur(host: Node3D, kisiler: Array, p_ayar := {}) -> Node:
	var n: Node = (load(PATH) as GDScript).new()
	n.name = "YokusHucum"
	n.set("ayar", p_ayar)
	host.add_child(n)
	for k in kisiler:
		n.call("ekle", k)
	return n


func _ready() -> void:
	_rng.seed = 1453 + get_index()
	set_process(not Stage.fast())


## Asker durduğu yerde beklemeye başlar ve tırmanma sırasına girer
func ekle(kisi: Node3D, is_adi := "") -> void:
	if _bitti or not is_instance_valid(kisi) or _k.has(kisi):
		return
	var isler: Array = ayar.get("isler", ["kalkan", "siper"])
	_k[kisi] = {"yer": kisi.global_position, "is": is_adi if is_adi != "" else str(isler[_k.size() % isler.size()]), "hal": "bek"}
	_sira.append(kisi)
	_beklesin(kisi)


func birak(kisi: Node3D) -> void:
	if not _k.has(kisi):
		return
	var d: Dictionary = _k[kisi]
	_k.erase(kisi)
	_sira.erase(kisi)
	_birakan += 1
	while d["hal"] == "dus" and is_instance_valid(kisi):      # yuvarlanan önce doğrulur
		await get_tree().process_frame
	if is_instance_valid(kisi):
		await Stage.settle(kisi)      # başladığı adım biter: iki yürüyüş aynı kişiyi çekmesin
	_topla(kisi)
	_birakan -= 1


func dur() -> void:
	if _bitti:
		return
	_bitti = true
	set_process(false)
	for k in _k.keys():
		if is_instance_valid(k):
			birak(k)
	while _birakan > 0:
		await get_tree().process_frame
	queue_free()


func _topla(kisi: Node3D) -> void:
	if not is_instance_valid(kisi):
		return
	kisi.remove_meta("geri_yuru")
	var v := kisi.get_node_or_null(^"VarisIsi")
	if v != null:
		VarisIsi.birak(kisi)
	elif _saglam(kisi):
		_isle(kisi, "", "crouch")


func _beklesin(kisi: Node3D) -> void:
	var a: Dictionary = (ayar.get("is_ayar", {}) as Dictionary).duplicate()
	a.merge({"bak": ayar["tepe"], "oyuncu": ayar.get("oyuncu"), "zemin": ayar.get("zemin", Callable())})
	VarisIsi.ver(kisi, _k[kisi]["is"], a)


func _saglam(kisi: Variant) -> bool:
	return is_instance_valid(kisi) and kisi.is_inside_tree() and kisi.is_visible_in_tree() and not kisi.has_meta("corpse") \
		and not kisi.has_meta("yarali") and not kisi.has_meta("gun_down") and not kisi.has_meta("yigilma")


func _mesgul(kisi: Node3D) -> bool:
	var t := kisi.get_node_or_null(^"DostTepki")
	return t != null and bool(t.call("mesgul"))


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or _sira.is_empty():
		return
	var ara: Vector2 = ayar.get("ara", Vector2(0.8, 2.2))
	_t = _rng.randf_range(ara.x, ara.y)
	_sira = _sira.filter(func(k: Variant) -> bool: return is_instance_valid(k))
	var cikan := 0
	for k in _sira:
		cikan += 0 if _k[k]["hal"] == "bek" else 1
	if cikan >= int(ayar.get("ayni_anda", 2)):
		return
	for i in _sira.size():      # sıra başındaki uygun kişi çıkar, sona geçer
		var k: Node3D = _sira[i]
		if _k[k]["hal"] == "bek" and _saglam(k) and not _mesgul(k):
			_sira.remove_at(i)
			_sira.append(k)
			_cik(k)
			return


func _surer(kisi: Variant) -> bool:
	return not _bitti and is_inside_tree() and _k.has(kisi) and _saglam(kisi)


func _cik(kisi: Node3D) -> void:
	var d: Dictionary = _k[kisi]
	d["hal"] = "cik"
	cikis += 1
	var sira := cikis
	VarisIsi.birak(kisi)
	var zemin := YerSor.bic(ayar.get("zemin", Callable()))
	var dip: Vector3 = ayar["dip"]
	var tepe: Vector3 = ayar["tepe"]
	var yan := Vector3(tepe.x - dip.x, 0, tepe.z - dip.z).normalized().cross(Vector3.UP) * _rng.randf_range(-0.5, 0.5) * float(ayar.get("en", 3.0))
	var kadar: Vector2 = ayar.get("kadar", Vector2(0.55, 0.85))
	var son := dip.lerp(tepe, _rng.randf_range(kadar.x, kadar.y)) + yan * 0.7
	_seslen(kisi, "heave_shout", -7.0)
	await Stage.walk_on_ground(kisi, dip + yan, zemin, 3.2)
	if _surer(kisi):
		await Stage.walk_on_ground(kisi, son, zemin, 2.3)
	if _surer(kisi):
		Stage.face(kisi, tepe)
		var atan := _atan(kisi)
		if atan != null and bool(atan.call("at_simdi", kisi.global_position + Vector3(0, 0.2, 0))):
			# Taşı kaldırıldığını görür: kalkanının ardına siner, taş iner
			var sn: float = atan.call("varis_sn", kisi.global_position)
			await _bekle(maxf(sn - 0.8, 0.1))
			if _surer(kisi):
				_isle(kisi, "crouch")
			await _bekle(minf(sn, 0.8))
		else:
			_isle(kisi, "crouch")
			await _bekle(_rng.randf_range(0.6, 1.2))
	if _surer(kisi):
		_isle(kisi, "", "crouch")
		if sira % maxi(int(ayar.get("yuvarlanir", 3)), 1) == 0:
			d["hal"] = "dus"
			await _yuvarlan(kisi, dip + yan, zemin)
			d["hal"] = "cik"
			if is_instance_valid(kisi):
				geri_atildi.emit(kisi)
		else:
			_seslen(kisi, "zorlan", -6.0)
			await _geri_geri(kisi, dip + yan, zemin)
	if _surer(kisi):
		await Stage.walk_on_ground(kisi, d["yer"], zemin, 2.0, tepe)
	if is_instance_valid(kisi) and _k.has(kisi):
		d["hal"] = "bek"
		if _surer(kisi):
			_beklesin(kisi)


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout


## Boştaki en yakın nişancı
func _atan(kisi: Node3D) -> Node:
	var en: Node = null
	var eu := 14.0
	for n in ayar.get("atanlar", []):
		if not is_instance_valid(n) or not bool(n.call("saglam")) or not str(n.get("durum")) in ["bek", "sip"]:
			continue
		var u := (n.get("kisi") as Node3D).global_position.distance_to(kisi.global_position)
		if u < (eu if str(n.get("silah")) == "tas" else 40.0) and (en == null or u < eu):
			eu = u
			en = n
	return en


func _isle(kisi: Node3D, a: String, yalniz := "") -> void:
	var r := kisi.get("rig") as Rig
	if r == null or (yalniz != "" and r.activity != yalniz):
		return
	r.activity = a
	if kisi is Person:
		(kisi as Person).activity = a


func _seslen(kisi: Node3D, ses: String, db: float) -> void:
	if ayar.get("ses", true) and absf(GameState.play_time - _ses_t) > 2.2:
		_ses_t = GameState.play_time
		Audio.sfx_at(ses, kisi, db, _rng.randf_range(0.92, 1.12))


## Yüzü yukarı dönük, geri geri iner
func _geri_geri(kisi: Node3D, yer: Vector3, zemin: Callable) -> void:
	kisi.set_meta("geri_yuru", true)
	while _surer(kisi):
		var d := Vector3(yer.x - kisi.global_position.x, 0, yer.z - kisi.global_position.z)
		if d.length() < 0.12:
			break
		if not get_tree().paused:
			var q := kisi.global_position + d.normalized() * minf(d.length(), 1.5 * get_process_delta_time())
			var ad := Vector3(q.x, YerSor.y(kisi, zemin, q, kisi.global_position.y), q.z) - kisi.global_position
			kisi.global_position += ad
			if kisi is Person:
				(kisi as Person).discount_move(ad)
		await get_tree().process_frame
	if is_instance_valid(kisi):
		kisi.remove_meta("geri_yuru")


## Sırtüstü geriye savrulur, yokuşun dibine kayar, yatar, doğrulur. Zemine her adımda basar (eğimde havada kalmaz)
func _yuvarlan(kisi: Node3D, yer: Vector3, zemin: Callable) -> void:
	var donmez := kisi.has_meta("no_turn")
	kisi.set_meta("no_turn", true)
	Audio.sfx_at("fall_scream", kisi, -13.0, _rng.randf_range(0.9, 1.1))
	DostTepki.tehdit(kisi.get_tree(), kisi.global_position, "tas", 0.0, true)
	_isle(kisi, "fall")
	var bas := kisi.global_position
	var tw := kisi.create_tween()
	tw.tween_method(func(u: float) -> void:
		var q := bas.lerp(yer, u)
		q.y = YerSor.y(kisi, zemin, q, lerpf(bas.y, yer.y, u)) + 0.55 * sin(minf(u * 1.8, 1.0) * PI)
		kisi.global_position = q
		kisi.rotation.x = -1.4 * smoothstep(0.0, 0.55, u), 0.0, 1.0, clampf(bas.distance_to(yer) / 3.4, 0.7, 1.6)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not is_instance_valid(kisi):
		return
	Audio.sfx_at("dus_govde", kisi, -9.0)
	await _bekle(_rng.randf_range(1.2, 2.4))
	if not is_instance_valid(kisi):
		return
	var tk := kisi.create_tween()
	tk.tween_property(kisi, "rotation:x", 0.0, 0.9)
	await tk.finished
	if is_instance_valid(kisi):
		_isle(kisi, "", "fall")
		if not donmez:
			kisi.remove_meta("no_turn")
