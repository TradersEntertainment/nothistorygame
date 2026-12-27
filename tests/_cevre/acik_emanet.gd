extends Node
## AÇIK DÜNYA · P3 denemesi: ordugâh (CampDay) sahneler arasında yeniden kurulmadan taşınır (acikdunya/emanet.gd).
## Bakılan: düğüm, yetim ve bellek artmaz · oyuncu yere basar · tek güneş, tek ortam · genel ayarlar yerinde · gece/gündüz dönüşü
## ikilenmez · iki Urban, iki Kadri yok · çıkış, giriş ve bölümün açılış süresi. Sonda birak(): kimse istemezse ayarlar temizlenir.
## Başsız (boş sahneler):  SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_emanet.tscn
## Gerçek bölümlerle, görüntülü, 24o → 43o → 25, üç tur (kareler C:/oyun/kare/p3/):
##   SURE=700 bash C:/oyun/arac/kapak_once.sh 24o --adet=0 --kodbekle=660 --kod='var t = load("res://tests/_cevre/acik_emanet.gd").new()|t.gercek_ch = ch|ch.get_tree().root.add_child.call_deferred(t)'
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
const BOLUM := ["chapter24o", "chapter43o", "chapter25", "chapter43o", "chapter25", "chapter43o", "chapter25"]
const KARE := "C:/oyun/kare/p3/"

var gercek_ch: Node3D
var sahne: Node3D
var hata := 0
var t0 := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	t0 = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(KARE)
	_kos.call_deferred()


func _bak(ad: String, olur: bool, ek := "") -> void:
	if not olur:
		hata += 1
	print("EMANET %s %s %s" % ["tamam" if olur else "HATA", ad, ek])


func _kare(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _bos_sahne(ad: String) -> Node3D:
	var s := Node3D.new()
	s.name = "Bolum_" + ad
	s.scene_file_path = "res://scenes/%s.tscn" % ad
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	s.add_child(Hud.new())
	var p := Player.new()
	s.add_child(p)
	p.global_position = Vector3(-11, 0.3, -3)
	return s


func _camp(k: Node) -> CampDay:
	for n in get_tree().get_nodes_in_group("emanet"):
		if n is CampDay and k.is_ancestor_of(n) and not n.is_queued_for_deletion():
			return n
	return null


func _say(k: Node, tur: String) -> int:
	# Hud'un portre penceresi (SubViewport) sayılmaz
	return k.find_children("*", tur, true, false).filter(func(n: Node) -> bool: return n.get_viewport() == get_viewport()).size()


func _alt(n: Node) -> int:
	var t := 1
	for c in n.get_children():
		t += _alt(c)
	return t


## Oyuncunun bastığı şey (yer değilse adı)
func _altinda(p: Player) -> String:
	var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 0.5, 0), p.global_position - Vector3(0, 0.4, 0), p.collision_mask, [p.get_rid()])
	var h := p.get_world_3d().direct_space_state.intersect_ray(q)
	return "" if h.is_empty() else str(sahne.get_path_to(h["collider"]))


## Sınıf ve betik başına düğüm sayısı: artan varsa neyin arttığı görünsün
var _sayim := {}
var _aglar := {}
func _fark(ad: String) -> void:
	var s := {}
	for n in get_tree().root.find_children("*", "", true, false):
		var b := n.get_script() as Script
		var k := b.resource_path.get_file() if b else n.get_class()
		s[k] = int(s.get(k, 0)) + 1
	if _sayim.has(ad):
		var f: Array = []
		for k in s.keys() + (_sayim[ad] as Dictionary).keys():
			var e := int(s.get(k, 0)) - int((_sayim[ad] as Dictionary).get(k, 0))
			if e != 0 and not "%s %+d" % [k, e] in f:
				f.append("%s %+d" % [k, e])
		print("EMANET fark %s %s" % [ad, f])
	_sayim[ad] = s
	# Ordugâhta aynı bölümün önceki turundan sonra doğan ağlar: kim ekliyor
	var a := {}
	for n in (sahne.get("day") as Node if sahne.get("day") else sahne).find_children("*", "MeshInstance3D", true, false):
		a[n.get_instance_id()] = str(sahne.get_path_to(n))
	if _aglar.has(ad):
		var y := a.keys().filter(func(k: int) -> bool: return not (_aglar[ad] as Dictionary).has(k)).map(func(k: int) -> String: return a[k])
		var g := (_aglar[ad] as Dictionary).keys().filter(func(k: int) -> bool: return not a.has(k)).map(func(k: int) -> String: return _aglar[ad][k])
		print("EMANET yeni ag %s %d %s" % [ad, y.size(), y.slice(0, 14)])
		print("EMANET giden ag %s %d %s" % [ad, g.size(), g.slice(0, 14)])
	_aglar[ad] = a


func _olc(ad: String, d: CampDay) -> Dictionary:
	var gok := 0
	for c in d.get_children():
		if c is SkyBody and not c.is_queued_for_deletion():
			gok += 1
	var o := {"dugum": get_tree().get_node_count(), "kamp": _alt(d), "yetim": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"nesne": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1),
		"gunes": _say(sahne, "DirectionalLight3D"), "ortam": _say(sahne, "WorldEnvironment"), "gok": gok}
	print("EMANET olcum %d sn %s %s" % [(Time.get_ticks_msec() - t0) / 1000, ad, o])
	return o


## Görünen Kadri ve Urban sayısı (yüz adıyla)
func _kisi(yuz: String) -> int:
	var n := 0
	for p in sahne.find_children("*", "Node3D", true, false):
		if p is Person and (p as Person).is_visible_in_tree() and (p as Person).face_id == yuz:
			n += 1
	return n


func _yere_basar(ad: String) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var eski := p.global_position
	var donuk := p.frozen
	p.frozen = false
	for yer: Vector3 in [Vector3(-11, 1.2, -3), Vector3(4, 1.2, -40), Vector3(-30, 1.2, 10)]:
		p.global_position = yer + Vector3(0, CampDay.height(yer.x, yer.z), 0)
		p.velocity = Vector3.ZERO
		await _kare(45)
		if yer.z == -40.0:
			var c := CylinderShape3D.new()
			c.radius = 0.5
			c.height = 1.2
			print("EMANET (4,-40) dolu: ", _dolu_yol(c, yer))
		_bak("yere basar %s %s" % [ad, yer], p.is_on_floor() and absf(p.global_position.y - CampDay.height(yer.x, yer.z)) < 0.5, "y=%.3f %s" % [p.global_position.y, _altinda(p)])
	p.global_position = eski
	p.frozen = donuk


## Durak ve çıkış yerleri buradan ölçülür: oyun alanındaki çadırlar (kapısının önü boş mu), kılıç talimine boş yer
func _yerler(d: CampDay) -> void:
	var sekil := CylinderShape3D.new()
	sekil.radius = 0.45
	sekil.height = 1.5
	var uzay := d.get_world_3d().direct_space_state
	for c in d.cadirlar:
		var p := c.position
		if absf(p.x) > 42.0 or p.z > 36.0 or p.z < -60.0:
			continue
		var r: float = c.get_meta("yaricap")
		var on := p + Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)) * (r + 1.2)
		print("EMANET cadir yer=%s r=%.2f yaw=%.2f on=%s dolu=%s" % [p.snapped(Vector3.ONE * 0.1), r, c.rotation.y, on.snapped(Vector3.ONE * 0.1), _dolu(uzay, sekil, on)])
	for y: Vector3 in [Vector3(9.38, 0, -3.0), Vector3(9.0, 0, -4.4), Vector3(-19.0, 0, -4.0), Vector3(-19.0, 0, -9.0), Vector3(-20.0, 0, 0)]:
		print("EMANET yer %s dolu=%s" % [y, _dolu(uzay, sekil, y)])
	for r: float in [7.0, 5.5]:      # kılıç talimine boş, düz yer
		sekil.radius = r
		var bos: Array = []
		for x in range(-60, 61, 4):
			for z in range(-84, 60, 4):
				if _dolu(uzay, sekil, Vector3(x, 0, z)).is_empty():
					bos.append(Vector2i(x, z))
		print("EMANET bos r=%.1f %s" % [r, bos])


func _dolu_yol(sekil: Shape3D, p: Vector3) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sekil
	q.transform = Transform3D(Basis(), Vector3(p.x, CampDay.height(p.x, p.z) + 0.8, p.z))
	return sahne.get_world_3d().direct_space_state.intersect_shape(q, 8).map(func(h: Dictionary) -> String: return "%s ust=%s" % [sahne.get_path_to(h["collider"]), (h["collider"] as Node3D).global_position.snapped(Vector3.ONE * 0.1)])


func _dolu(uzay: PhysicsDirectSpaceState3D, sekil: Shape3D, p: Vector3) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sekil
	q.transform = Transform3D(Basis(), Vector3(p.x, CampDay.height(p.x, p.z) + 1.0, p.z))
	return uzay.intersect_shape(q, 4).map(func(h: Dictionary) -> String: return String((h["collider"] as Node).name))


## Oyuncu gözü boyundan kare (yalnız görüntülü koşuda); y zeminden
func _cek(ad: String, goz: Vector3, hedef: Vector3, fov := 65.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var hud := get_tree().get_first_node_in_group("hud") as CanvasLayer
	var eski := get_viewport().get_camera_3d()
	var k := Camera3D.new()
	k.fov = fov
	k.far = 3000.0
	add_child(k)
	goz.y += CampDay.height(goz.x, goz.z)
	hedef.y += CampDay.height(hedef.x, hedef.z)
	k.look_at_from_position(goz, hedef)
	k.make_current()
	if hud:
		hud.visible = false
	await _kare(14)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(KARE + ad + ".jpg", 0.88)
	if hud and is_instance_valid(hud):
		hud.visible = true
	if is_instance_valid(eski):
		eski.make_current()
	k.queue_free()


func _kareler(ad: String) -> void:
	await _cek(ad + "_mutfak", Vector3(-6.5, 1.65, 3.0), Vector3(-13.0, 1.0, -7.0))
	await _cek(ad + "_yol", Vector3(0.8, 1.65, -14.0), Vector3(0.0, 2.5, -50.0))
	await _cek(ad + "_ates1", Vector3(6.4, 1.65, -3.6), Vector3(11.0, 0.7, -3.0))
	await _cek(ad + "_bosluk", Vector3(-22.0, 1.65, -3.0), Vector3(-34.0, 1.2, -6.0))
	await _cek(ad + "_sur", Vector3(2.0, 1.65, 6.0), Vector3(-6.0, 5.0, 60.0))


func _hazir(d: CampDay) -> void:
	var ww := d.world.get_node_or_null("WorldWalk") as WorldWalk if d.world else null
	var n := 0
	while n < 4000 and ((ww and not ww.done) or d._t < 1.0):
		await get_tree().process_frame
		n += 1
	var cl := d.world.get_node_or_null("CityLife") as CityLife if d.world else null
	while cl and not cl.graph_ready and n < 6000:
		await get_tree().process_frame
		n += 1
	await _kare(60)
	print("EMANET hazir %d ms kare=%d in_world=%s citylife=%s" % [Time.get_ticks_msec() - t0, n, d.in_world, cl != null])


func _kos() -> void:
	var gercek := gercek_ch != null
	var d: CampDay
	if gercek:
		sahne = gercek_ch
		get_tree().current_scene = sahne
		d = sahne.get("day")
	else:
		sahne = _bos_sahne(BOLUM[0])
		d = CampDay.al(sahne, {"avoid": [Rect2(-40.0, -18.0, 16.0, 25.0)], "gece": true})
		print("EMANET kurulum %d ms" % (Time.get_ticks_msec() - t0))
	await _hazir(d)
	if "--yakinsiz" in OS.get_cmdline_user_args():      # surun yakın dilimi (eski_sur.gd Yakin) kapalı: bellek artışı ondan mı
		for y in d.find_children("EskiSurYakin", "", true, false):
			y.set_process(false)
			print("EMANET yakin dilim kapatildi")
	_bak("emanet_olur", d.emanet_olur())
	await _yere_basar("kurulu")
	_yerler(d)
	_olc("tur0 gece", d)
	if gercek:
		var tg := Time.get_ticks_usec()
		d.gunduz(true)
		d.sabah()
		print("EMANET gunduz(true) %.0f ms" % ((Time.get_ticks_usec() - tg) / 1000.0))
		sahne.set("moon", null)
		await _kare(20)
		_olc("tur0 sabah", d)
		await _kareler("24o_sabah")
	var g_ref := {}
	var kimlik := d.get_instance_id()
	for tur in range(1, BOLUM.size()):
		var ad: String = BOLUM[tur]
		var eski := sahne
		_bak("tut", Emanet.tut(eski))
		_bak("genel ayar durur", CampDay.world_mode and SiegeField.world_on and not SiegeField.flat_rects.is_empty())
		get_tree().current_scene = null
		eski.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		var t1 := Time.get_ticks_usec()
		if gercek:
			sahne = (load("res://scenes/%s.tscn" % ad) as PackedScene).instantiate()
			get_tree().root.add_child(sahne)
			get_tree().current_scene = sahne
			d = sahne.get("day")
		else:
			sahne = _bos_sahne(ad)
			d = CampDay.al(sahne, {"gece": tur % 2 == 0, "senlik": tur % 2 == 0})
		_bak("ayni ordugah", d.get_instance_id() == kimlik, "bolum acilisi=%.0f ms cikis=%.1f giris=%.1f" % [(Time.get_ticks_usec() - t1) / 1000.0,
			Emanet.olcum.get("cikis_ms", -1.0), Emanet.olcum.get("giris_ms", -1.0)])
		await _kare(60)
		await _yere_basar(ad)
		var o := _olc("tur%d %s" % [tur, ad], d)
		_fark(ad)
		_bak("tek gunes tek ortam", o["gunes"] == 1 and o["ortam"] == 1 and o["gok"] == 1, "%d %d %d" % [o["gunes"], o["ortam"], o["gok"]])
		if gercek:
			_bak("tek Kadri", _kisi("kadri") == 1, str(_kisi("kadri")))
			_bak("tek Urban", _kisi("urban") <= 1, str(_kisi("urban")))
		if g_ref.has(ad):
			var r: Dictionary = g_ref[ad]
			_bak("dugum artmaz", o["dugum"] <= r["dugum"] + 5, "%d -> %d" % [r["dugum"], o["dugum"]])
			_bak("yetim artmaz", o["yetim"] <= r["yetim"] + 5, "%d -> %d" % [r["yetim"], o["yetim"]])
			_bak("bellek artmaz", o["mb"] <= r["mb"] + 8.0, "%.1f -> %.1f MB" % [r["mb"], o["mb"]])
		else:
			g_ref[ad] = o
			await _kareler(ad.trim_prefix("chapter"))
	# ikinci make_night ikilemez; geceden gündüze ve geri aynı sayıya döner
	var k0 := _alt(d)
	d.make_night(true)
	await _kare(10)
	_bak("make_night ikilenmez", absi(_alt(d) - k0) <= 5, "%d -> %d" % [k0, _alt(d)])
	d.gunduz()
	await _kare(5)
	d.make_night(true)
	await _kare(10)
	_bak("gece-gunduz-gece", absi(_alt(d) - k0) <= 5, "%d -> %d" % [k0, _alt(d)])
	var son := sahne
	_bak("tut son", Emanet.tut(son))
	get_tree().current_scene = null
	son.queue_free()
	Emanet.birak()
	await _kare(5)
	_bak("birak temizler", not CampDay.world_mode and not SiegeField.world_on and SiegeField.flat_rects.is_empty() and not Emanet.tasiyor)
	print("EMANET sonuc hata=%d sure=%d sn" % [hata, (Time.get_ticks_msec() - t0) / 1000])
	get_tree().quit()
