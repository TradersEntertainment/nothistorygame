extends Node3D
## Bitiricideki oyuncu ikizi (duel.gd _make_double): kılıç klipleri tek başına, dört açıdan pafta.
## ikiz_dene.tscn -- --out=<jpg> [--kim=tolga_fessiz,nihat] [--klip=Sword_Attack:0.3,Sword_Regular_A:0.28]
var kim: Array = ["tolga_fessiz", "nihat"]
var klip: Array = ["Sword_Attack:0.3", "Sword_Regular_A:0.28", "Sword_Regular_B:0.28"]
var out := "C:/oyun/kare/ikiz.jpg"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kim="): kim = Array(a.substr(6).split(","))
		elif a.begins_with("--klip="): klip = Array(a.substr(7).split(","))
		elif a.begins_with("--out="): out = a.substr(6)
	GameState.autotest = true
	KumOva.kur(self)
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	cam.current = true
	var satir: Array = []
	for ad: String in kim:
		var me := Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "skin": Color("e6ad88"), "hat": "none", "hair": Color("2a1e14")})
		me.set_meta("gderi_model", ad)
		for k in ["no_talk", "no_chat", "no_yield", "no_block", "no_audit"]:
			me.set_meta(k, true)
		add_child(me)
		me.rig.lock = 1
		var mount := Node3D.new()
		mount.position = Vector3(0, -0.26, 0.02)
		mount.rotation_degrees = Vector3(90, 0, 0)
		me.rig.elbow_r.add_child(mount)
		Blades.kilic(mount, "kilij").scale = Vector3.ONE * 1.25
		var sm := Node3D.new()
		me.rig.elbow_l.add_child(sm)
		me.rig.arm_shield = sm
		Blades.shield(sm, Blades.bilgi("kilij")["kalkan_renk"])
		var an := LimbAnim.new()
		me.add_child(an)
		an.bind(me.rig)
		an.ground_mode = 1
		if not OS.has_environment("IKIZ_ONCE"):
			an.kilic = mount
		an.play("Sword_Idle")
		await _bekle(25)
		for ks: String in klip:
			var kv := ks.split(":")
			an.play(kv[0], 0.0, false, LimbAnim.hit_time(kv[0]) + float(kv[1]))
			await _bekle(20)
			for aci: float in [90.0, 150.0, 215.0, 0.0]:
				var y := Basis(Vector3.UP, deg_to_rad(aci)) * Vector3(0, 0, 3.6)
				cam.look_at_from_position(me.global_position + y + Vector3(0, 1.35, 0), me.global_position + Vector3(0, 0.95, 0))
				await _bekle(3)
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im = im.get_region(Rect2i(im.get_width() / 2 - im.get_height() / 2, 0, im.get_height(), im.get_height()))
				im.resize(480, 480)
				im.convert(Image.FORMAT_RGB8)
				satir.append(im)
		me.queue_free()
		await _bekle(2)
	var p := Image.create(480 * 4, 480 * (satir.size() / 4), false, Image.FORMAT_RGB8)
	for i in satir.size():
		p.blit_rect(satir[i], Rect2i(0, 0, 480, 480), Vector2i(i % 4, i / 4) * 480)
	p.save_jpg(out, 0.9)
	print("IKIZ tamam ", out)
	OS.kill(OS.get_process_id())


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame
