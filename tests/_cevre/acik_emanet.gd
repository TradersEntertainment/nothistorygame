extends Node
## AÇIK DÜNYA · P3 denemesi (başsız): ordugâh (CampDay) boş iki sahne arasında ÜÇ TUR yeniden kurulmadan taşınır.
## Bakılan: düğüm ve nesne sayısı, yetim düğüm, bellek artmaz · oyuncu yere basar · tek güneş, tek ortam · genel ayarlar yerinde ·
## gece/gündüz dönüşü ikilenmez · çıkış ve giriş süresi. Son tur birak(): kimse istemezse dünya ve ayarları temizlenir.
## Koşu: SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_emanet.tscn
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
const BOLUM := ["chapter24o", "chapter43o", "chapter25", "chapter43o", "chapter25"]

var sahne: Node3D
var hata := 0


func _ready() -> void:
	_kos.call_deferred()


func _bak(ad: String, olur: bool, ek := "") -> void:
	if not olur:
		hata += 1
	print("EMANET %s %s %s" % ["tamam" if olur else "HATA", ad, ek])


func _kare(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _yeni_sahne(ad: String) -> Node3D:
	var s := Node3D.new()
	s.name = "Bolum_" + ad
	s.scene_file_path = "res://scenes/%s.tscn" % ad
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	var h := Hud.new()
	s.add_child(h)
	var p := Player.new()
	s.add_child(p)
	p.global_position = Vector3(-11, 0.3, -3)
	return s


func _say(k: Node, tur: String) -> int:
	return k.find_children("*", tur, true, false).size()


func _olc(ad: String, d: CampDay) -> Dictionary:
	var o := {"dugum": get_tree().get_node_count(), "kamp": _alt(d), "yetim": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"nesne": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "mb": OS.get_static_memory_usage() / 1048576.0,
		"gunes": _say(sahne, "DirectionalLight3D"), "ortam": _say(sahne, "WorldEnvironment"), "gok": _gok(d)}
	print("EMANET olcum %s %s" % [ad, o])
	return o


func _alt(n: Node) -> int:
	var t := 1
	for c in n.get_children():
		t += _alt(c)
	return t


func _gok(d: Node) -> int:
	var n := 0
	for c in d.get_children():
		if c is SkyBody and not c.is_queued_for_deletion():
			n += 1
	return n


func _yere_basar(ad: String) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	for yer: Vector3 in [Vector3(-11, 1.2, -3), Vector3(4, 1.2, -40), Vector3(-30, 1.2, 10)]:
		p.global_position = yer
		p.velocity = Vector3.ZERO
		await _kare(45)
		_bak("yere basar %s %s" % [ad, yer], p.is_on_floor() and absf(p.global_position.y) < 0.35, "y=%.3f" % p.global_position.y)


func _kos() -> void:
	var t0 := Time.get_ticks_msec()
	sahne = _yeni_sahne(BOLUM[0])
	var d := CampDay.al(sahne, {"avoid": [Rect2(-40.0, -18.0, 16.0, 25.0)], "gece": true})
	print("EMANET kurulum %d ms" % (Time.get_ticks_msec() - t0))
	var ww := d.world.get_node_or_null("WorldWalk") as WorldWalk if d.world else null
	var n := 0
	while n < 4000 and (ww == null or not ww.done or d._t < 1.0):
		await get_tree().process_frame
		n += 1
	var cl := d.world.get_node_or_null("CityLife") as CityLife if d.world else null
	while cl and not cl.graph_ready and n < 6000:
		await get_tree().process_frame
		n += 1
	await _kare(60)
	print("EMANET hazir %d ms kare=%d in_world=%s citylife=%s" % [Time.get_ticks_msec() - t0, n, d.in_world, cl != null])
	_bak("emanet_olur", d.emanet_olur())
	await _yere_basar("kurulu")
	var ilk := _olc("tur0 gece", d)
	var g_ref := {}
	var once_id := d.get_instance_id()
	for tur in range(1, BOLUM.size()):
		var gece: bool = tur % 2 == 0
		var eski := sahne
		_bak("tut", Emanet.tut(eski))
		_bak("genel ayar durur", CampDay.world_mode and SiegeField.world_on and not SiegeField.flat_rects.is_empty())
		eski.queue_free()
		get_tree().current_scene = null
		await get_tree().process_frame
		await get_tree().process_frame
		sahne = _yeni_sahne(BOLUM[tur])
		var t1 := Time.get_ticks_usec()
		d = CampDay.al(sahne, {"gece": gece, "senlik": gece})
		var ms := (Time.get_ticks_usec() - t1) / 1000.0
		_bak("ayni ordugah", d.get_instance_id() == once_id, "al=%.0f ms cikis=%.1f giris=%.1f" % [ms, Emanet.olcum.get("cikis_ms", -1.0), Emanet.olcum.get("giris_ms", -1.0)])
		await _kare(60)
		await _yere_basar(BOLUM[tur])
		var o := _olc("tur%d %s" % [tur, "senlik" if gece else "gunduz"], d)
		_bak("tek gunes tek ortam", o["gunes"] == 1 and o["ortam"] == 1 and o["gok"] == 1, "%d %d %d" % [o["gunes"], o["ortam"], o["gok"]])
		if g_ref.has(gece):
			var r: Dictionary = g_ref[gece]
			_bak("dugum artmaz", o["dugum"] <= r["dugum"] + 5, "%d -> %d" % [r["dugum"], o["dugum"]])
			_bak("yetim artmaz", o["yetim"] <= r["yetim"] + 5, "%d -> %d" % [r["yetim"], o["yetim"]])
			_bak("bellek artmaz", o["mb"] <= r["mb"] + 8.0, "%.1f -> %.1f MB" % [r["mb"], o["mb"]])
		else:
			g_ref[gece] = o
	# ikinci make_night ikilemez
	d.make_night(true)
	await _kare(10)
	var o2 := _olc("ikinci make_night", d)
	_bak("make_night ikilenmez", absi(o2["kamp"] - (g_ref[true] as Dictionary)["kamp"]) <= 5, "%d -> %d" % [g_ref[true]["kamp"], o2["kamp"]])
	# kimse istemezse
	var eski2 := sahne
	_bak("tut son", Emanet.tut(eski2))
	eski2.queue_free()
	Emanet.birak()
	await _kare(10)
	_bak("birak temizler", not CampDay.world_mode and not SiegeField.world_on and SiegeField.flat_rects.is_empty() and not Emanet.tasiyor)
	print("EMANET sonuc hata=%d sure=%d sn (ilk %s)" % [hata, (Time.get_ticks_msec() - t0) / 1000, ilk])
	get_tree().quit()
