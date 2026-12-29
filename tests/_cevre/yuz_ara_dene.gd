extends Node3D
## YÜZ ARASI ve HALKA ALANI denemesi (görüntüsüz): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yuz_ara_dene.tscn → YUZARADENE PASS/FAIL

var _p: Player
var _kotu := 0


func _bak(ad: String, ok: bool, ne: String) -> void:
	print("YUZARADENE %s %s %s" % ["tamam" if ok else "KOTU", ad, ne])
	if not ok:
		_kotu += 1


func _ara(k: Node3D) -> float:
	return Vector2(k.global_position.x - _p.global_position.x, k.global_position.z - _p.global_position.z).length()


func _bekle(sn: float) -> void:
	for i in int(sn * 60.0):
		await get_tree().physics_frame


func _kisi(yer: Vector3, bakar: bool) -> Person:
	var k := Person.new({"coat": Color("8a3a2e"), "hat": "turban", "mustache": true})
	add_child(k)
	k.global_position = yer
	if bakar:
		k.look_target = _p
	return k


func _oyuncu(yer: Vector3, bak: Vector3) -> void:
	_p.global_position = yer
	_p.velocity = Vector3.ZERO
	_p.face(bak + Vector3(0, 1.4, 0))


func _ready() -> void:
	Props.solid(self, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("6a6a6a"))
	_p = Player.new()
	add_child(_p)
	_p.frozen = false
	await _bekle(0.5)
	# 1: karşısında bakan kişi: çekilir, oyuncu yerinde kalır
	_oyuncu(Vector3(0, 0, 0), Vector3(0, 0, -1))
	var k := _kisi(Vector3(0, 0, -0.7), true)
	var o := _p.global_position
	await _bekle(3.0)
	_bak("bakan", _ara(k) > 1.1 and _ara(k) < 1.5 and _p.global_position.distance_to(o) < 0.08 and not k.has_meta("geri_yuru"), "ara=%.2f oyuncu=%.2f" % [_ara(k), _p.global_position.distance_to(o)])
	k.queue_free()
	# 2: arkası duvar: yana çekilir, duvara girmez
	_oyuncu(Vector3(10, 0, 0), Vector3(10, 0, -1))
	Props.solid(self, Vector3(4, 3, 0.2), Vector3(10, 1.5, -1.1), Color("6a6a6a"))
	k = _kisi(Vector3(10, 0, -0.7), true)
	await _bekle(4.0)
	_bak("duvar", k.global_position.z > -0.8 and absf(k.global_position.x - 10.0) > 0.3, "yer=%s ara=%.2f" % [k.global_position.snapped(Vector3.ONE * 0.01), _ara(k)])
	k.queue_free()
	# 3: dokunulmayacaklar: işaretli kişi; oyuncuya bakmayan kişi
	_oyuncu(Vector3(20, 0, 0), Vector3(20, 0, -1))
	k = _kisi(Vector3(20, 0, -0.7), true)
	k.set_meta("no_yield", true)
	await _bekle(1.5)
	_bak("isaretli", absf(k.global_position.z + 0.7) < 0.03, "yer=%s" % k.global_position)
	k.queue_free()
	await _bekle(0.1)
	k = _kisi(Vector3(20, 0, -0.7), false)
	await _bekle(1.5)
	_bak("bakmayan", absf(k.global_position.z + 0.7) < 0.03, "yer=%s" % k.global_position)
	k.queue_free()
	# 4: Hikmet konuşurken; bölüm çağrısı (Stage.approach dibindekini geri çeker)
	_oyuncu(Vector3(0, 0, 10), Vector3(0, 0, 9))
	var h := Hikmet.new()
	add_child(h)
	h.global_position = Vector3(0.1, 0, 9.35)
	h.talking = true
	await _bekle(3.0)
	_bak("hikmet", _ara(h) > 1.1, "ara=%.2f" % _ara(h))
	h.talking = false
	h.look_target = null
	h.global_position = Vector3(0.1, 0, 9.35)
	await _bekle(0.3)
	await Stage.approach(h, _p.global_position, 1.15, 1.4)
	_bak("yanas", _ara(h) > 1.05 and _ara(h) < 1.35, "ara=%.2f" % _ara(h))
	h.queue_free()
	# 5: makinenin halkaları: dik dönerken girilmez, yatınca girilir; içerideyken açılmaz
	var g := Garage.new()
	add_child(g)
	g.global_position = Vector3(0, 0, -20)
	await _bekle(0.5)
	var m := g.to_global(Garage.PLATFORM_POS)
	for kipi: Array in [["dik", false], ["yatik", true]]:
		g.occupied = kipi[1]
		_oyuncu(m + Vector3(0.05, 0.02, 2.2), m)
		_p.move_mode = "script"
		var en := 9.0
		for i in 120:
			_p.script_velocity = Vector3(0, 0, -2.0) if _p.global_position.z > m.z else Vector3.ZERO
			await get_tree().physics_frame
			en = minf(en, Vector2(_p.global_position.x - m.x, _p.global_position.z - m.z).length())
		_p.script_velocity = Vector3.ZERO
		_bak("halka_" + str(kipi[0]), en < 0.3 if kipi[1] else en > 1.3, "en yakin=%.2f" % en)
	g.occupied = false
	await _bekle(0.5)
	_bak("halka_icinde", Vector2(_p.global_position.x - m.x, _p.global_position.z - m.z).length() < 0.4 and g._halka_alani.disabled, "itilmedi")
	_oyuncu(m + Vector3(0, 0.02, 2.2), m)
	await _bekle(0.2)
	_bak("halka_kapandi", not g._halka_alani.disabled, "")
	print("YUZARADENE ", "PASS" if _kotu == 0 else "FAIL %d" % _kotu)
	get_tree().quit(0 if _kotu == 0 else 1)
