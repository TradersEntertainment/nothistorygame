extends Node
## AÇIK DÜNYA P7 — gerçek geçiş: 23 → 24, oyunun kendi yükleme perdesiyle (GameState.change_scene). Şehir ayakta mı kalıyor,
## ne kadar sürüyor, 24'te oyuncunun gördüğü yer sıfırdan kurulanla aynı mı (aynı yerlerden kareler).
## v2/basla.gd ile koşar: --yeni=1 (şehri ayakta tutma: karşılaştırma) --ek=ad (kare adı)
const YER := "C:/oyun/kare/ajan/acikdunya/"
const NOKTA := [["cadde_sehir", Vector3(0, 1.65, 6), Vector3(0, 2.6, -30)], ["cadde_sur", Vector3(0, 1.65, -14), Vector3(0, 4.0, 30)],
	["dogu", Vector3(0, 1.65, -4), Vector3(30, 3.0, -8)], ["bati", Vector3(0, 1.65, -4), Vector3(-30, 3.0, -8)]]
var a := {}


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0).trim_prefix("--")] = s.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(YER)
	_kos.call_deferred()


func _gec(b: String) -> void:
	var yol := "res://scenes/chapter%s.tscn" % b
	var t := Time.get_ticks_msec()
	GameState.change_scene(yol)
	while GameState.changing or get_tree().current_scene == null or get_tree().current_scene.scene_file_path != yol:
		await get_tree().process_frame
	print("V2GERCEK gecis %s sure_ms=%d v2_kurulum_ms=%d emanet=%s aktif=%s bolum=%s" % [b, Time.get_ticks_msec() - t, IstBaglama.kurulum_ms,
		load("res://scripts/acikdunya/emanet.gd").olcum, IstBaglama.aktif_bolge, IstBaglama.sahne_bolumu()])


func _bak(b: String) -> void:
	await get_tree().create_timer(9.0, true, false, true).timeout
	var ch := get_tree().current_scene
	for n in ch.find_children("*", "CanvasLayer", true, false) + get_tree().root.get_children():
		if n is CanvasLayer:
			(n as CanvasLayer).visible = false
	var pl := ch.get("player") as Player
	print("V2GERCEK %s oyuncu=%s zemin=%s dugum=%d bellek_mb=%.0f" % [b, pl.global_position.snapped(Vector3.ONE * 0.01), pl.is_on_floor(),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	var c := Camera3D.new()
	c.far = 3000.0
	c.fov = 66.0
	c.cull_mask = pl.camera.cull_mask
	c.attributes = pl.camera.attributes
	ch.add_child(c)
	for n: Array in NOKTA:
		c.global_position = n[1]
		c.look_at(n[2])
		c.make_current()
		for i in 25:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(YER + "p7_%s_%s%s.jpg" % [b, n[0], a.get("ek", "")], 0.9)
	c.queue_free()
	pl.camera.make_current()


func _kos() -> void:
	await get_tree().create_timer(1.0).timeout
	await _gec("23")
	await _bak("23")
	if not a.has("yeni"):
		IstBaglama.ayakta_kal("res://scenes/chapter24.tscn")
	await _gec("24")
	await _bak("24")
	print("V2GERCEK BITTI")
	get_tree().quit()
