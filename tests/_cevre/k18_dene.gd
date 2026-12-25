extends Node
## Bölüm 18: gerçek oyuncunun hatalı davranışları (söz sürerken E, fıçı düşmeden halat, köprünün ucundan sığ suya iniş),
## karşı atış, bitiş sahnesi. Oyuncunun kendi kamerası, gerçek tuş olayları.
##   ET=k18 SURE=700 bash C:/oyun/arac/kapak.sh 18 --bekle=3 --adet=0 --bayrak=guards_like_tolga:1 --kodbekle=690 --kod='var n = load("res://tests/_cevre/k18_dene.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
var ch: Node3D
var pl: Player
var hud: Hud
var OUT := "C:/oyun/kare/ajan/kod18/"


func bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	im.save_jpg(OUT + ad + ".jpg", 0.88)
	print("K18 KARE %s fps=%d" % [ad, Engine.get_frames_per_second()])


func tus(k: Key) -> void:
	for b: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = b
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func dur(yer: Vector3, bak: Vector3) -> void:
	pl.velocity = Vector3.ZERO
	pl.global_position = yer
	pl.face(bak)
	for i in 6:
		await get_tree().physics_frame
	await get_tree().process_frame


func yaz(ad: String) -> void:
	print("K18 %s adim=%s built=%d bag=%d g=%.2f istem='%s' odak='%s' soz=%s hedef='%s' yer=%s" % [ad, ch.step, ch.built, ch.lashes, ch._g, hud._prompt.text,
		pl.focus_id, str(hud.simdiki.get("anahtar", "")) if hud.line_open else "-", hud._objective.text.replace("\n", " "), pl.global_position.snapped(Vector3.ONE * 0.01)])


func yuru(hedef: Vector3, en_cok: float) -> float:
	var t := 0.0
	Input.action_press("move_forward")
	while t < en_cok:
		pl.rotation.y = atan2(-(hedef.x - pl.global_position.x), -(hedef.z - pl.global_position.z))
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if Vector2(hedef.x - pl.global_position.x, hedef.z - pl.global_position.z).length() < 0.35:
			break
	Input.action_release("move_forward")
	return t


func bolum_hizli() -> void:      # sıradaki bölümü çağrıyla kurar
	var z: float = 2.0 + 3.0 * ch.built
	await dur(Vector3(0.0, 0.76, z - 2.6), Vector3(0, 1.0, z + 8.0))
	ch._on_interact("barrels")
	while not ch._yuzuyor():
		await get_tree().process_frame
	for k in 2:
		ch._on_interact("lash")
		ch._g = ch._g_center
		await ch._tie()
		await bekle(0.15)
	ch._on_interact("planks")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pl = ch.get("player")
	hud = ch.get("hud")
	DirAccess.make_dir_recursive_absolute(OUT)
	for l: String in ["tr", "en"]:
		var eski := TranslationServer.get_locale()
		TranslationServer.set_locale(l)
		var alt := tr("UI_CH18_SUB")
		print("K18 esir karti %s: %s" % [l, alt.get_slice(" · ", 1) + " · " + alt.get_slice(" · ", 2) if alt.get_slice_count(" · ") == 3 else "BOZUK"])
		TranslationServer.set_locale(eski)
	while ch.phase != "build":
		await get_tree().process_frame
	await bekle(2.0)
	# --- 1. söz sürerken iş: E söz kesmesin, fıçı düşmeden halat bağlanmasın
	await dur(Vector3(0.2, 0.76, -0.6), ch._pile_barrel.global_position + Vector3(0, 0.6, 0))
	yaz("fici_once")
	await tus(KEY_E)
	yaz("fici_sonra")
	await bekle(0.5)
	await dur(Vector3(0.0, 0.76, 1.3), Vector3(0, 0.4, 3.4))
	yaz("halat_erken")
	await tus(KEY_E)
	yaz("halat_erken_E")
	while not ch._yuzuyor():
		await get_tree().process_frame
	await bekle(0.4)
	pl.face(Vector3(0, 0.4, 3.4))
	await bekle(0.3)
	yaz("halat_hazir")
	for k in 2:
		await tus(KEY_E)
		yaz("gosterge_%d" % k)
		if k == 0:
			await kare("1_gosterge")
		var t := 0.0
		while absf(ch._g - ch._g_center) > 0.1 and t < 6.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		await tus(KEY_E)
		yaz("dugum_%d" % k)
		await bekle(0.5)
		if k == 0:
			await kare("1_bir_bag")
	await dur(Vector3(0.1, 0.76, 0.2), ch._pile_plank.global_position + Vector3(0, 0.4, 0))
	yaz("kalas_once")
	await tus(KEY_E)
	yaz("kalas_sonra")
	await bekle(1.6)
	yaz("yeni_bolum")
	# --- 2. köprünün ucundan sığ suya: kendi ayağıyla kıyıya dönebiliyor mu
	await dur(Vector3(0.6, 0.76, 4.2), Vector3(0.6, 1.2, 12.0))
	await yuru(Vector3(0.6, 0, 5.8), 2.0)
	print("K18 suda sigda=%s duvar=%d yer=%s" % [ch._sigda, ch._kiyi_duvar[0].collision_layer, pl.global_position.snapped(Vector3.ONE * 0.01)])
	pl.face(Vector3(4.0, 0.6, -3.0))
	await bekle(0.3)
	await kare("2_suda")
	var a := await yuru(Vector3(3.6, 0, 5.4), 4.0)
	var b := await yuru(Vector3(3.8, 0, -1.2), 6.0)
	print("K18 kiyida sure=%.1f sigda=%s duvar=%d yer=%s" % [a + b, ch._sigda, ch._kiyi_duvar[0].collision_layer, pl.global_position.snapped(Vector3.ONE * 0.01)])
	pl.face(Vector3(2.0, 0.6, 6.0))
	await bekle(0.3)
	await kare("2_kiyida")
	# --- 3. açılış sözleri geçilsin, üçüncü bölüme kadar kur
	while hud.chain_busy():
		await tus(KEY_ENTER)
		await bekle(0.15)
	await bolum_hizli()
	await bekle(1.5)
	await bolum_hizli()
	pl.face(Vector3(-1.0, 3.0, 40.0))
	var g0 := Time.get_ticks_msec()
	for k: Array in [[1.15, "3_top"], [1.9, "3_gulle"], [2.55, "3_sutun"], [3.1, "3_sutun2"]]:
		while (Time.get_ticks_msec() - g0) / 1000.0 < float(k[0]):
			await get_tree().process_frame
		await kare(k[1])
	print("K18 calkanti=%.2f" % ch._calkanti)
	for i in 2:
		await bekle(1.4)
		await bolum_hizli()
	await bekle(4.0)
	await bolum_hizli()
	await kare("4_son_kalas")
	# --- 4. bitiş
	while not ch._tam:
		await get_tree().process_frame
	await bekle(2.2)
	yaz("bitti")
	await kare("4_bitti")
	print("K18 usta=%s hasan=%s huseyin=%s" % [ch.usta.global_position.snapped(Vector3.ONE * 0.1), ch.hasan.global_position.snapped(Vector3.ONE * 0.1), ch.huseyin.global_position.snapped(Vector3.ONE * 0.1)])
	while hud.line_open and str(hud.simdiki.get("anahtar", "")).begins_with("D18_U_"):
		await get_tree().process_frame
	var c0 := Time.get_ticks_msec()
	await bekle(4.0)
	await kare("5_top_gecis")
	while pl.frozen:
		await get_tree().process_frame
	print("K18 serbest %.1f sn, top=%s" % [(Time.get_ticks_msec() - c0) / 1000.0, ch.cannon.global_position.snapped(Vector3.ONE * 0.1)])
	pl.face(ch.cannon.global_position + Vector3(0, 1.0, 0))
	await bekle(0.4)
	await kare("5_top_kopruda")
	while ch.cam == null:
		await get_tree().process_frame
	print("K18 top durdu %.1f sn, top=%s" % [(Time.get_ticks_msec() - c0) / 1000.0, ch.cannon.global_position.snapped(Vector3.ONE * 0.1)])
	await bekle(1.2)
	for w in ch._pushers:
		print("K18 itici %s hasan=%.2f huseyin=%.2f" % [w.global_position.snapped(Vector3.ONE * 0.1), w.global_position.distance_to(ch.hasan.global_position), w.global_position.distance_to(ch.huseyin.global_position)])
	pl.face(ch.cannon.global_position + Vector3(0, 1.0, 0))
	await bekle(0.6)
	yaz("vizor")
	await kare("6_vizor_kiyidan")
	await dur(Vector3(-0.9, 0.76, 22.0), ch.cannon.global_position + Vector3(0, 1.0, 0))
	await bekle(0.5)
	await kare("6_vizor_yakin")
	await dur(Vector3(-3.0, 0.36, -2.0), ch.cannon.global_position + Vector3(0, 1.0, 0))
	await bekle(0.3)
	await tus(KEY_E)
	while not (hud.line_open and str(hud.simdiki.get("anahtar", "")) == "D18_U_END"):
		await get_tree().process_frame
	await bekle(0.5)
	print("K18 son soz: oyuncu=%s usta uzak=%.1f" % [pl.global_position.snapped(Vector3.ONE * 0.1), pl.global_position.distance_to(ch.usta.global_position)])
	await kare("7_son_soz")
	# --- 5. aynı dönüş uzaktan ve sağ yandan
	for y: Vector3 in [Vector3(0, 0.76, 28.0), Vector3(5.0, 0.36, -1.0), Vector3(-8.0, 0.36, -0.6), Vector3(0.6, 0.76, 7.5)]:
		pl.velocity = Vector3.ZERO
		pl.global_position = y
		await get_tree().physics_frame
		var t0 := Time.get_ticks_msec()
		await ch._ustaya_gel()
		print("K18 donus %s -> %s usta uzak=%.1f sure=%.1f" % [y, pl.global_position.snapped(Vector3.ONE * 0.1), pl.global_position.distance_to(ch.usta.global_position), (Time.get_ticks_msec() - t0) / 1000.0])
	print("K18 BITTI")
	get_tree().quit()
