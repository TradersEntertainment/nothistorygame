extends Node
## G36 kanıt kareleri: oyunun kendi akışı (test botu) istenen repliğe gelince durur; AYNI anda, AYNI kamerayla iki kare
## alınır: <ad>_sonra.png (yeni ışık) ve <ad>_once.png (yayındaki görünüş: motorun kendi gölgelendiricileri).
## Kullanım: godot --path . --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 res://tests/_isik36/kare.tscn --
##   --chapter=10a --autotest --an=D10A_N_FORM_3,D10A_F_2 --cikti=/dizin [--otur=45] [--yakin] [--tek]
## --otur: replik görününce poz/kamera otursun diye beklenen kare; --yakin: konuşanın önünden ek kare; --tek: yalnız sonra
## GDERI_ISIK0=1 ile koşulunca yalnız <ad>_eski.png yazılır (once karesinin sağlaması).

const Isik := preload("res://scripts/level/isik.gd")
var anlar: PackedStringArray = []
var cikti := ""
var otur := 45
var yakin := false
var tek := false
var _hud: Hud = null
var _is := ""
var _n := 0
var _mesgul := false


func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		var h: Node = (get_script() as GDScript).new()
		for a in OS.get_cmdline_user_args():
			var kv := a.trim_prefix("--").split("=", true, 1)
			match kv[0]:
				"an": h.anlar = kv[1].split(",", false)
				"cikti": h.cikti = kv[1]
				"otur": h.otur = int(kv[1])
				"yakin": h.yakin = true
				"tek": h.tek = true
		h.name = "Isik36Kare"
		h.process_mode = Node.PROCESS_MODE_ALWAYS
		h.process_priority = -1000
		get_tree().root.add_child.call_deferred(h)
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
		return
	DirAccess.make_dir_recursive_absolute(cikti)
	get_tree().root.disable_3d = true


func _process(_d: float) -> void:
	var h := get_tree().get_first_node_in_group("hud") as Hud
	if h != _hud:
		_hud = h
		if h:
			h.line_shown.connect(_satir)


func _satir(k: String) -> void:
	print("KARE satir %s" % k)
	if _mesgul or not k in anlar:
		return
	_mesgul = true
	GameState.autotest = false          # replik normal yolda: ilerleme tuşuna dek açık kalır
	GameState.settings["auto_advance"] = false
	_cek.call_deferred(k)


func _cek(k: String) -> void:
	var kok := get_tree().root
	kok.scaling_3d_scale = 0.25
	kok.disable_3d = false
	for i in otur:
		await get_tree().process_frame
	kok.scaling_3d_scale = 1.0
	get_tree().paused = true
	_hud.visible = false
	var fd: Color = _hud._fade.color
	await _cift(k)
	if yakin:
		var kisi := _hud.find_speaker(str(_hud.simdiki.get("spk", "")))
		if kisi and is_instance_valid(kisi):
			var eski := get_viewport().get_camera_3d()
			var kam := Camera3D.new()
			kok.add_child(kam)
			var rig := kisi.get("rig") as Rig
			var bas: Vector3 = rig.head.global_position if rig else kisi.global_position + Vector3(0, 1.6, 0)
			var ileri := kisi.global_basis.z
			ileri.y = 0.0
			kam.fov = 32.0
			kam.near = 0.05
			kam.global_position = bas + ileri.normalized().rotated(Vector3.UP, 0.35) * 1.7 + Vector3(0, 0.05, 0)
			kam.look_at(bas + Vector3(0, -0.12, 0), Vector3.UP)
			kam.current = true
			await _cift(k + "_yakin")
			kam.queue_free()
			if eski and is_instance_valid(eski):
				eski.current = true
	_hud.visible = true
	print("KARE bitti %s fade=%.2f" % [k, fd.a])
	_n += 1
	if _n >= anlar.size():
		get_tree().quit()
		return
	get_tree().paused = false
	kok.disable_3d = true
	GameState.autotest = true
	_mesgul = false
	var ev := InputEventAction.new()
	ev.action = "advance"
	for i in 40:
		if not _hud.line_open:
			break
		ev.pressed = i % 2 == 0
		Input.parse_input_event(ev)
		await get_tree().process_frame


func _cift(ad: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var o: Node = Isik.ornek
	_yaz(ad + ("_sonra" if o else "_eski"))
	if o:
		print("KARE sayac %s %s" % [ad, o.sayac])
	if o and not tek:
		await o.onceye_don()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_yaz(ad + "_once")
		o.geri_al()
		for i in 2:
			await get_tree().process_frame


func _yaz(ad: String) -> void:
	get_viewport().get_texture().get_image().save_png(cikti.path_join(ad + ".png"))
	print("KARE yaz %s" % ad)
