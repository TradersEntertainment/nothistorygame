extends Node3D
## Yol rehberi (scripts/acikdunya/yol_rehberi.gd) mantık denemesi, görüntüsüz:
##   N=60 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yol_rehberi_dene.tscn
const Rehber := preload("res://scripts/acikdunya/yol_rehberi.gd")
const Yoldas := preload("res://scripts/npc/yoldas.gd")
## Dönemeçli iz (9>10l'deki gibi): bir sıra çadırın önünden gidip ardından geri döner
const IZ := [Vector3(10, 0, -4), Vector3(28, 0, -6), Vector3(40, 0, -4), Vector3(41, 0, 12), Vector3(24, 0, 30), Vector3(4, 0, 32), Vector3(3, 0, 50), Vector3(-14, 0, 70), Vector3(-15, 0, 96)]
var hud: Hud
var player: Player
var kisi: Person
var hata := 0
var _yolu: Array = []
var _hiz := 3.2


func bak(ad: String, ok: bool, ek := "") -> void:
	if not ok:
		hata += 1
	print("YR %s %s %s" % ["TAMAM" if ok else "HATA ", ad, ek])


func _ready() -> void:
	GameState.autotest = false
	Props.solid(self, Vector3(300, 1, 300), Vector3(0, -0.5, 0), Color.GRAY)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	kisi = Person.new({"coat": Color("3a6b3a"), "pants": Color("2a3a2a"), "hat": "turban"})
	add_child(kisi)
	_kos()


func _physics_process(d: float) -> void:
	if _yolu.is_empty() or not is_instance_valid(player):
		return
	var v: Vector3 = _yolu[0] - player.global_position
	v.y = 0
	if v.length() < 0.6:
		_yolu.remove_at(0)
		return
	player.global_position += v.normalized() * minf(v.length(), _hiz * d)
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-v.x, -v.z), minf(d * 6.0, 1.0))


func sn(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func uz() -> float:
	return Vector2(player.global_position.x - kisi.global_position.x, player.global_position.z - kisi.global_position.z).length()


func son() -> float:
	return Vector2(IZ[-1].x - kisi.global_position.x, IZ[-1].z - kisi.global_position.z).length()


func bas() -> void:
	player.global_position = Vector3(0, 0.05, 0)
	kisi.global_position = Vector3(1.5, 0, -1.5)


func _kos() -> void:
	await sn(0.5)
	# 1) Oyuncu yerinde: kişi 11 m'de bekler
	bas()
	var y = Rehber.gotur(kisi, player, IZ, {})
	await sn(9.0)
	bak("geride kalan beklenir", y.bekliyor and uz() > 9.5 and uz() < 14.0, "uzaklik=%.1f" % uz())
	# 2) Oyuncu yürür: hep yakında, sonunda durakta
	_yolu = IZ.duplicate()
	_hiz = 3.2
	var en := 0.0
	for i in 160:
		await sn(0.4)
		en = maxf(en, uz())
		if _yolu.is_empty() and y.bitti:
			break
	bak("yürüyen oyuncunun yanında gider", en < 16.0 and y.bitti and son() < 1.5, "en uzak=%.1f sona=%.1f yetişme=%d" % [en, son(), y.yetisti])
	# 3) Oyuncu koşar, kişi 6 sn geç kalkar: yetişir, oyuncu gelince durakta
	bas()
	_yolu = IZ.duplicate()
	_hiz = 5.2
	await sn(6.0)
	y = Rehber.gotur(kisi, player, IZ, {})
	en = 0.0
	var gor := [0]
	for i in 160:
		await sn(0.4)
		if i > 10:
			en = maxf(en, uz())
		if _yolu.is_empty() and y.bitti:
			break
	bak("koşan oyuncuya yetişir", en < 26.0 and y.bitti and son() < 1.5, "en uzak=%.1f sona=%.1f yetişme=%d" % [en, son(), y.yetisti])
	# 4) Önü duvar: yolun başında "vardı" saymaz
	bas()
	var duvar := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = Vector3(0.6, 3, 26)
	duvar.add_child(c)
	add_child(duvar)
	duvar.global_position = Vector3(6, 1.5, 0)
	_yolu = [Vector3(0, 0, -16), Vector3(10, 0, -16)] + IZ
	_hiz = 3.0
	y = Rehber.gotur(kisi, player, IZ, {})
	for i in 200:
		await sn(0.4)
		if _yolu.is_empty() and y.bitti:
			break
	bak("önü kapanan yetişir", y.bitti and son() < 1.5, "sona=%.1f yetişme=%d takılma=%d" % [son(), y.yetisti, y._takildi])
	duvar.queue_free()
	# Karşılaştırma (sınanmaz): ortak yoldaş aynı izde, oyuncu 6 sn önde
	bas()
	_yolu = IZ.duplicate()
	_hiz = 3.2
	await sn(6.0)
	y = Yoldas.onden(kisi, player, IZ, {"hiz": 2.6, "hizli": 4.6, "geri": 11.0, "yakin": 6.0})
	for i in 100:
		await sn(0.4)
		if _yolu.is_empty() and y.bitti:
			break
	print("YR BILGI npc/yoldas.gd ile: sona=%.1f bitti=%s bekliyor=%s" % [son(), y.bitti, y.bekliyor])
	print("YR SONUC hata=%d" % hata)
	get_tree().quit(1 if hata else 0)
