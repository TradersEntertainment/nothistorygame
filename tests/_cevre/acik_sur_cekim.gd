extends Node
## Kara kapısı ve sur önü kuralı gerçek bölümde, oyuncunun gözünden (kapak.sh --kod ile köke eklenir, karelerini çeker, çıkar):
## bash arac/kapak.sh 9 --kod='var n = load("res://tests/_cevre/acik_sur_cekim.gd").new()|n.ch = ch|n.pl = pl|ch.get_tree().root.add_child(n)' --kodbekle=600
const YK := preload("res://scripts/acikdunya/yer_kurali.gd")
const Kapi := preload("res://scripts/world/ist/eski_kapi.gd")
const YER := "C:/oyun/kare/ajan/acikdunya/"
var ch: Node
var pl: Player
var ad := "kapi9"
var kapi := "romanos"
var isler := ["it", "dinle", "dinleme", "ic", "ac"]
var _f: Node3D
var _gx := 37.0
var _yk: Node
var _t0 := 0
var _n := 0


func kare(k: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(YER + "%s_%s.jpg" % [ad, k], 0.9)
	_n += 1


func bekle(t: float) -> void:
	await get_tree().create_timer(t).timeout


func w(x: float, y: float, z: float) -> Vector3:      # dünya → sahne
	return _f.global_transform * Vector3(x, y, z)


func dz() -> Vector3:
	return _f.global_transform.affine_inverse() * pl.global_position


func koy(x: float, z: float, bak: Vector3) -> void:
	var p := w(x, 3.0, z)
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 14.0, 1)
	q.exclude = [pl.get_rid()]
	var r := pl.get_world_3d().direct_space_state.intersect_ray(q)
	pl.velocity = Vector3.ZERO
	pl.global_position = (w(x, 0.0, z) if r.is_empty() else r["position"]) + Vector3(0, 0.05, 0)
	pl.face(bak)
	pl.frozen = false


## İleri tuşu basılı yürür; bitince ya da sn dolunca bırakır
func yuru(sn: float, bitince := Callable()) -> void:
	var t := Time.get_ticks_msec()
	Input.action_press("move_forward")
	while Time.get_ticks_msec() - t < sn * 1000.0 and not (bitince.is_valid() and bitince.call()):
		await get_tree().process_frame
	Input.action_release("move_forward")


## Bölümün telsiz soruları denemeyi durdurmasın: satırı geçer, "Şimdi olmaz" der
func _process(_d: float) -> void:
	var hud: Hud = ch.get("hud") if ch != null else null
	if hud == null or Engine.get_process_frames() % 20 != 0:
		return
	if hud.is_choosing():
		_tus(KEY_2)
	elif hud.line_open:
		_tus(KEY_E)


func _tus(k: Key) -> void:
	for b: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		Input.parse_input_event(e)


func say(s: String) -> void:
	print("SURCEK %5.1f %s · dünya %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, s, str(dz().snappedf(0.1))])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(YER)
	get_tree().create_timer(540.0).timeout.connect(get_tree().quit)
	get_tree().current_scene = ch
	GameState.shots_dir = ""
	GameState.autotest = false
	var hud: Hud = ch.get("hud")
	_t0 = Time.get_ticks_msec()
	while hud._fade.color.a > 0.02 and Time.get_ticks_msec() - _t0 < 40000:
		await get_tree().process_frame
	_f = load("res://scripts/ui/map_view.gd").field(get_tree())
	_gx = World1453.LAND_GATES[Kapi.AD.find(kapi)]
	var ww := _f.get_node_or_null("WorldWalk")
	while ww != null and not ww.done and Time.get_ticks_msec() - _t0 < 90000:
		await get_tree().process_frame
	var k: Node3D = Kapi.bul(get_tree(), kapi)
	var hal := ""
	for a: String in Kapi.AD:
		var n: Node = Kapi.bul(get_tree(), a)
		hal += "%s=%s " % [a, "yok" if n == null else ("acik" if n.acik else "kapali")]
	say("bölüm %s kuşatma=%s %s" % [IstBaglama.sahne_bolumu(), Kapi.kusatma, hal])
	GameState.flags["siege_side"] = "O"
	var kb := w(_gx, 2.4, 16.8)
	if "it" in isler:      # kapıyı omuzlar
		koy(_gx + 0.4, 22.0, kb)
		await bekle(0.6)
		await yuru(10.0)
		say("kapıya yürüdü: z %.1f (kanat 16,9)" % dz().z)
		await kare("1_kapiya_dayandi")
	_yk = YK.kur(ch, pl, hud, {"saat": func() -> float: return 12.0})
	_yk.kademe_degisti.connect(func(a: int, b: int, bo: String) -> void: say("kademe %d>%d %s" % [a, b, bo]))
	_yk.yakalandi.connect(func(bo: String) -> void: say("yakalandi " + bo))
	_yk.serbest.connect(func(bo: String, _y: Vector3, _c: bool) -> void: say("serbest " + bo))
	if "dinle" in isler:
		koy(_gx + 1.5, 50.0, kb)
		await bekle(1.5)
		await kare("2_ovadan")
		await yuru(25.0, func() -> bool: return _yk.kademe == 2 or _yk.caught > 0)
		await bekle(1.5)
		await kare("3_uyari")
		pl.face(w(_gx, 1.6, 80.0))
		await yuru(8.0, func() -> bool: return dz().z > 46.0)
		await bekle(3.0)
		say("dinleyip döndü, yakalanma=%d" % _yk.caught)
	if "dinleme" in isler:
		var hp := pl.hp
		koy(_gx + 1.5, 47.0, kb)
		_yk.sustur()
		_yk._af = 0.0
		await bekle(0.6)
		await yuru(30.0, func() -> bool: return _yk._busy)
		pl.face(kb)
		await bekle(1.0)
		await kare("4_yaylim")
		while _yk._busy:
			await get_tree().process_frame
		await bekle(0.6)
		say("dinlemedi, can %.0f→%.0f yakalanma=%d · %s" % [hp, pl.hp, _yk.caught, "ovada" if dz().y > -1.0 and dz().z > 43.0 else "YANLIŞ YER"])
		await kare("5_geri_cekildi")
	if "ic" in isler:      # surun içi: nöbetçi aynı yandan gelir
		_yk.sustur()
		_yk._af = 0.0
		koy(_gx + 5.0, 8.0, kb)
		await bekle(0.8)
		await kare("6_kapinin_ardi")
		pl.face(w(_gx + 60.0, 1.6, 8.0))
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 45000 and _yk.kademe < 2:
			await yuru(0.25)
			await bekle(0.6)
			if absf(dz().x - _gx) > 8.0:
				koy(_gx - 5.0, 8.0, w(_gx + 60.0, 1.6, 8.0))
		for l: Array in _yk._kadro.values():
			for n: Dictionary in l:
				if String(n["gorev"]) != "yok":
					pl.face((n["n"] as Node3D).global_position + Vector3(0, 1.4, 0))
					say("nöbetçi %s %s" % [n["gorev"], str((_f.global_transform.affine_inverse() * (n["n"] as Node3D).global_position).snappedf(0.1))])
		await bekle(0.8)
		await kare("7_icerde_dur")
		t = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 40000 and not _yk._busy:
			await get_tree().process_frame
		while _yk._busy and Time.get_ticks_msec() - t < 60000:
			await get_tree().process_frame
		await bekle(0.6)
		say("içeride sonuç: yakalanma=%d" % _yk.caught)
		await kare("8_icerden_sonra")
	if "ac" in isler and k != null:
		_yk.enabled = false
		koy(_gx + 2.0, 42.0, kb)
		await bekle(0.5)
		k.ac(true)
		await bekle(1.3)
		await kare("9_aciliyor")
		await bekle(2.0)
		await kare("10_acildi")
		koy(_gx + 0.2, 41.0, w(_gx, 1.6, 0.0))
		await yuru(22.0, func() -> bool: return dz().z < -9.0)
		say("açık kapıdan geçti: z %.1f" % dz().z)
		pl.face(w(_gx, 2.0, 16.0))
		await bekle(0.4)
		await kare("11_icerden_acik")
	print("SURCEK bitti kare=%d" % _n)
	get_tree().quit()
