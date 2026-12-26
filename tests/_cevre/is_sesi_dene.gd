extends Node3D
## İş sesi denemesi (EFEKT): her işten bir kişi çalıştırır, 10 sn'de vuruşunun sesi kaç kez çıktı sayar; kılıç çekme ve tekerlek de denenir.
##   SURE=200 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/is_sesi_dene.tscn   → IS_SESI gecti=… kaldi=0

const ISLER := {"hammer": "cekic", "axe": "balta", "cleaver": "dogra", "shovel": "kazma", "broom": "supurge", "saw": "testere", "ladle": "kazan"}

var _n := {}
var _g := 0
var _k := 0


func _ready() -> void:
	Audio.efekt_caldi.connect(func(ad: String, _d: String, _y: Variant, _db: float) -> void: _n[ad] = int(_n.get(ad, 0)) + 1)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.6, 4)
	kam.current = true
	for alet: String in ISLER:
		_n.clear()
		var k := Person.new()
		add_child(k)
		await get_tree().process_frame
		k.give_tool(alet)
		await get_tree().create_timer(10.0).timeout
		var s: int = _n.get(ISLER[alet], 0)
		_de(s >= 3 and s <= 25, "%s → %s: 10 sn'de %d kez  %s" % [alet, ISLER[alet], s, _n])
		k.queue_free()
	for is_ad in ["clap", "whittle"]:
		_n.clear()
		var k := Person.new()
		add_child(k)
		await get_tree().process_frame
		k.set_activity(is_ad)
		await get_tree().create_timer(8.0).timeout
		_de(_n.size() == 1 and int(_n.values()[0]) >= 4, "%s: %s" % [is_ad, _n])
		k.queue_free()
	_n.clear()
	var a := Soldier.new()
	add_child(a)
	a.equip("spear")
	await get_tree().create_timer(2.0).timeout
	_de(_n.is_empty(), "doğarken kuşanan sessiz: %s" % _n)
	a.equip("sword")
	await get_tree().process_frame
	_de(_n.has("kilic_cek"), "kılıç çekme: %s" % _n)
	a.queue_free()
	var ar := Node3D.new()
	add_child(ar)
	ar.add_to_group("tekerli")
	var en := -80.0
	for i in 120:
		ar.position.x += 1.2 * get_process_delta_time()
		await get_tree().process_frame
		for c in ar.get_children():
			if c is AudioStreamPlayer3D:
				en = maxf(en, c.volume_db)
	_de(en > -20.0, "tekerlek yürürken duyulur: %.1f dB" % en)
	await get_tree().create_timer(3.0).timeout
	_de(ar.get_child_count() == 0, "durunca susar")
	print("IS_SESI gecti=%d kaldi=%d" % [_g, _k])
	get_tree().quit()


func _de(iyi: bool, s: String) -> void:
	_g += int(iyi)
	_k += int(not iyi)
	print("  %s %s" % ["geçti" if iyi else "KALDI", s])
