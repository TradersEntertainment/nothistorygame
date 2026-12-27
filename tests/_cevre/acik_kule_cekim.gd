extends Node
## Gözcü noktalarının kareleri: kapak.sh içinden --kod ile köke eklenir, oyuncunun gözünden kareleri kendi çeker, bitince çıkar.
## bash arac/kapak.sh 23 --kod='var n = load("res://tests/_cevre/acik_kule_cekim.gd").new()|n.ch = ch|n.pl = pl|ch.get_tree().root.add_child(n)' --kodbekle=660
const Gozcu := preload("res://scripts/acikdunya/gozcu_noktasi.gd")
const GozcuHarita := preload("res://scripts/acikdunya/gozcu_harita.gd")
const YER := "C:/oyun/kare/ajan/kule/"
var yerler: Array = ["sur_kharisios", "bozdogan", "otag", "ayasofya", "galata"]
var ch: Node3D
var pl: Player
var hud: Hud
var _t0 := 0


func _de(m: String) -> void:
	print("KULECEK [%.0f] %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, m])


func kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(YER + "%s.jpg" % ad, 0.92)
	_de("kare " + ad)


func bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func kosul(f: Callable, sn: float) -> bool:
	var t := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t > sn * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(YER)
	get_tree().create_timer(840.0).timeout.connect(get_tree().quit)
	get_tree().current_scene = ch
	GameState.shots_dir = ""
	GameState.autotest = false
	# Bölümün konuşması ve perdesi kareye girmesin: denemenin kendi HUD'u
	var eski: Hud = ch.get("hud")
	eski.remove_from_group("hud")
	eski.offset.y = 6000.0
	hud = Hud.new()
	ch.add_child(hud)
	hud.set_fade(0.0)
	var l: Array = Gozcu.kur(ch, {"donem": "kusatma", "gece": false})
	_de("noktalar: %s" % [l.map(func(x: Node) -> String: return x.yer)])
	# Mantık: v2'nin bütün noktaları, harita yerleriyle tutuyor mu
	var alan := MapView.field(get_tree())
	for v in l:
		var p := Gozcu.harita_yeri(v.yer)
		var g := MapView.to_world(alan, v.kayit["tepe"])
		_de("%s %s tepe=%s arazi=%.1f harita=%s sapma=%.0f m" % ["tamam" if p != Vector2.INF and MapView.inside(p) and p.distance_to(g) < float(Gozcu.YERLER[v.yer]["r"]) * 0.6 else "HATA", v.yer, v.kayit["tepe"], IstGeo.h(g.x, g.y), p, p.distance_to(g)])
	_de("%s nokta sayisi %d/%d" % ["tamam" if l.size() == Gozcu.toplam() else "HATA", l.size(), Gozcu.toplam()])
	for ad: String in yerler:
		for v in l:
			if v.yer == ad:
				await _nokta(v)
				if ad == yerler[0]:
					await _harita("harita_uzak", 1.0)
					await _harita("harita_yakin", 2.6)
	await _harita("harita_son", 1.0)
	_de("bitti")
	get_tree().quit()


func _nokta(v) -> void:
	var y: String = v.yer
	var k: Dictionary = v.kayit
	pl.frozen = true
	pl.pinned = true
	pl.global_position = (k["tepe"] as Vector3) + Vector3(0, 0.1, 0)
	pl.velocity = Vector3.ZERO
	var ok: bool = await kosul(func() -> bool: return v._oturdu, 45.0)
	_de("%s oturdu=%s tepe=%s" % [y, ok, k["tepe"]])
	if not ok:
		return
	pl.global_position = (k["tepe"] as Vector3) + Vector3(0, 0.1, 0)
	pl.pinned = false
	pl.frozen = false
	pl.face(k["bak"])
	pl.camera.rotation.x = deg_to_rad(-4.0)
	await bekle(5.0)          # çevre yüklensin
	await kosul(func() -> bool: return pl.focus_id == Gozcu.ONEK + y, 8.0)
	_de("%s odak=%s istem=%s inis=%s" % [y, pl.focus_id, hud.prompt_text(), v.inis])
	await kare(y + "_1goz")
	v.bak()
	await kosul(func() -> bool: return Gozcu.acik(y), 12.0)
	for i in 2:
		await bekle(4.0)
		if v._busy:
			await kare("%s_2tur%d" % [y, i])
	await kosul(func() -> bool: return not v._busy, 30.0)
	await bekle(0.6)
	await kare(y + "_3son")
	await kosul(func() -> bool: return v.inis.has("tur") and not v._araniyor, 20.0)
	var tur := String(v.inis.get("tur", ""))
	if tur == "":
		return
	var tu := Time.get_ticks_usec()
	var kare0 := Engine.get_process_frames()
	var gb: bool = await v._gorunen_bos(v.inis["yer"], v.kenar, v.inis["yon"])
	_de("%s inis=%s gorunen ag denetimi %.1f ms, %d kare, %d ag (araba kuruluyken: %s)" % [y, tur, (Time.get_ticks_usec() - tu) / 1000.0,
		Engine.get_process_frames() - kare0, v._yuzler.size(), gb])
	pl.global_position = (v.kenar as Vector3) + Vector3(0, 0.05, 0)
	pl.face(v.inis["yer"])
	var d: Vector3 = (v.inis["yer"] as Vector3) - pl.camera.global_position
	pl.camera.rotation.x = clampf(atan2(d.y, Vector2(d.x, d.z).length()) + 0.25, -1.3, 0.0)
	await bekle(0.8)
	await kare(y + "_4kenar_" + tur)
	v.in_asagi()
	await bekle(0.55)
	await kare(y + "_5inis")
	await kosul(func() -> bool: return not v._busy, 20.0)
	# Yerden, oyuncu gözüyle: araba ve yapı
	var yy: Vector3 = v.inis["yon"]
	var ar: Vector3 = v.inis["yer"]
	pl.global_position = v.inis["cik"]
	for a: float in [0.5, -0.5, 1.0, -1.0, 0.0, 1.6, -1.6]:
		var q := ar + yy.rotated(Vector3.UP, a) * 5.2
		var h: Dictionary = v._isin(q + Vector3(0, 2.0, 0), q - Vector3(0, 3.0, 0))
		if h.is_empty() or not v._isin(q + Vector3(0, 1.6, 0), ar + yy.rotated(Vector3.UP, a) * 1.6 + Vector3(0, 1.9, 0)).is_empty():
			continue
		pl.global_position = (h["position"] as Vector3) + Vector3(0, 0.1, 0)
		break
	pl.velocity = Vector3.ZERO
	await bekle(0.7)
	pl.face((v.inis["yer"] as Vector3) + Vector3(0, 1.0, 0))
	pl.camera.rotation.x = deg_to_rad(-6.0)
	await bekle(1.2)
	await kare(y + "_6yer")


func _harita(ad: String, zoom: float) -> void:
	hud.open_world_map()
	await get_tree().process_frame
	var m: WorldMap = hud.get("_world_map")
	if m == null:
		_de("harita acilmadi")
		return
	var kat := GozcuHarita.ekle(m)
	_de("harita katmani=%s delik=%d isaret=%d nokta=%d" % [kat != null, kat.delikler().size() if kat else 0, kat._isaret.size() if kat else 0, kat._nokta.size() if kat else 0])
	m._zoom = zoom
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await kare(ad)
	m.closed.emit()
	for i in 4:
		await get_tree().process_frame
