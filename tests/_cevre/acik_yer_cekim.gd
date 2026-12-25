extends Node
## YER KURALI gerçek sahnede: bölümün kurulu dünyasındaki yasak bölgelere oyuncuyu sokar, "Dur!" → sonuç sırasını yazar, kare alır.
## bash arac/kapak.sh 43o --kod='var n = load("res://tests/_cevre/acik_yer_cekim.gd").new()|n.ch = ch|n.pl = pl|n.turler = ["otag"]|n.taraf = "B"|ch.get_tree().root.add_child(n)' --kodbekle=400
## Yazdığı: YERCEK … (kademe geçişleri, süreler, salınan yerin izni). Kareler: C:/oyun/kare/ajan/acikdunya/yer<bölüm>_<tür>_<n>.jpg

const YK := preload("res://scripts/acikdunya/yer_kurali.gd")
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const YERI := "C:/oyun/kare/ajan/acikdunya/"

var ch: Node3D
var pl: Player
var turler: Array = []          # boş: bölümde bulunan bütün yasak türler
var taraf := "O"
var saat := 12.0
var _yk: Node
var _t0 := 0
var _dur := -1.0                # "Dur!" anı
var _kov := -1.0                # kovalama anı
var _hud: Hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(380.0).timeout.connect(get_tree().quit)
	get_tree().current_scene = ch
	GameState.shots_dir = ""
	GameState.autotest = false
	_hud = ch.get("hud")
	_t0 = Time.get_ticks_msec()
	while _hud._fade.color.a > 0.02 and _sn() < 40.0:
		await get_tree().process_frame
	GameState.flags["siege_side"] = taraf
	_yk = YK.kur(ch, pl, _hud, {"saat": func() -> float: return saat})
	_yk.kademe_degisti.connect(func(a: int, b: int, bo: String) -> void:
		if b == 2 and _dur < 0.0:
			_dur = _sn()
		if b == 4 and _kov < 0.0:
			_kov = _sn()
		say("kademe %d>%d %s" % [a, b, bo]))
	_yk.yakalandi.connect(func(bo: String) -> void: say("yakalandi " + bo))
	await get_tree().create_timer(1.0).timeout
	var gorulen := {}
	for b: Dictionary in _yk.bolgeler:
		gorulen[String(b["tur"])] = int(gorulen.get(String(b["tur"]), 0)) + 1
	say("bölüm %s taraf=%s saat=%.0f bölge=%s oyuncunun yeri izin=%d" % [IstBaglama.sahne_bolumu(), taraf, saat, str(gorulen), _yk.nokta_izni(pl.global_position)])
	if turler.is_empty():
		turler = gorulen.keys()
	for t: String in turler:
		await _dene(t)
	say("bitti")
	get_tree().quit()


func _sn() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


func say(s: String) -> void:
	print("YERCEK %5.1f %s" % [_sn(), s])


func _process(_d: float) -> void:      # bölümün soruları denemeyi durdurmasın
	if _hud == null or Engine.get_process_frames() % 20 != 0:
		return
	if _hud.is_choosing():
		_tus(KEY_2)
	elif _hud.line_open:
		_tus(KEY_E)


func _tus(k: Key) -> void:
	for b: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		Input.parse_input_event(e)


func kare(k: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(YERI + "yer%s_%s.jpg" % [IstBaglama.sahne_bolumu(), k], 0.9)


## Bölgenin içinde, üstü açık, basılır bir yer (oyuncuya en yakın); yoksa INF
func _yer_bul(tur: String) -> Vector3:
	var c: Transform3D = _yk._cerceve
	var ters := c.affine_inverse()
	var ds := pl.get_world_3d().direct_space_state
	var en := Vector3.INF
	var eu := 900.0
	for b: Dictionary in _yk.bolgeler:
		if String(b["tur"]) != tur or not b.has("kutu"):
			continue
		var k: Rect2 = b["kutu"]
		for i in 12:
			for j in 12:
				var q := k.position + k.size * Vector2((i + 0.5) / 12.0, (j + 0.5) / 12.0)
				var s := ters * Vector3(q.x, 0.0, q.y)
				var u := Vector2(s.x - pl.global_position.x, s.z - pl.global_position.z).length()
				if u >= eu:
					continue
				var r := PhysicsRayQueryParameters3D.create(s + Vector3(0, 60, 0), s - Vector3(0, 30, 0), 1)
				var h := ds.intersect_ray(r)
				if h.is_empty() or (h["normal"] as Vector3).y < 0.85:
					continue
				var p: Vector3 = h["position"]
				if String(Yer.bul(_yk.bolgeler, c * p).get("tur", "")) != tur or _yk.nokta_izni(p) < Yer.IZIN:
					continue
				if Unclip.in_solid(pl, p + Vector3(0, 0.9, 0), 0.35):
					continue
				en = p
				eu = u
	return en


func _dene(tur: String) -> void:
	var p := _yer_bul(tur)
	if p == Vector3.INF:
		say("%s: yasak ya da izinli, basılır yer yok" % tur)
		return
	_yk.sustur()
	_yk._af = 0.0
	_dur = -1.0
	_kov = -1.0
	var hp := pl.hp
	var once: int = _yk.caught
	pl.frozen = false
	pl.velocity = Vector3.ZERO
	pl.global_position = p + Vector3(0, 0.05, 0)
	say("%s: %s izin=%d" % [tur, str(p.snappedf(0.1)), _yk.nokta_izni(p)])
	var t := _sn()
	var cekti := [false, false]
	while _sn() - t < 75.0:
		await get_tree().process_frame
		var g := _nobetci()
		if g != null and not _yk._busy:
			pl.face(g.global_position + Vector3(0, 1.5, 0))
		if _dur > 0.0 and not cekti[0] and _sn() - _dur > 1.0:
			cekti[0] = true
			await kare(tur + "_1_dur")
		if _kov > 0.0 and not cekti[1] and _sn() - _kov > 1.0:
			cekti[1] = true
			await kare(tur + "_2_kovalama")
		if _yk.caught > once and not _yk._busy:
			break
		if _yk.nokta_izni(pl.global_position) < Yer.IZIN and _dur > 0.0 and not _yk._busy:
			break                    # eşlik edip dışarı çıkardı
	await get_tree().create_timer(1.0).timeout
	await kare(tur + "_3_sonra")
	say("%s SONUC dur=%.1f sn, durdan kovalamaya=%.1f sn, yakalanma=%d, can %.0f>%.0f, son yer %s izin=%d" % [tur, _dur - t if _dur > 0.0 else -1.0,
		_kov - _dur if _kov > 0.0 else -1.0, _yk.caught - once, hp, pl.hp, str(pl.global_position.snappedf(0.1)), _yk.nokta_izni(pl.global_position)])


func _nobetci() -> Node3D:
	for l: Array in _yk._kadro.values():
		for n: Dictionary in l:
			if String(n["gorev"]) != "yok" and is_instance_valid(n["n"]) and (n["n"] as Node3D).visible:
				return n["n"]
	return null
