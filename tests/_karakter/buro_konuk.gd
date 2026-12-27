extends Node3D
## G25b Büro konukları vitrini: bureau.gd _FG tablosundaki tarihî konuklar (aynı görünüş, konuşan, kostüm, duruş, eldeki
## bayrak/fırça) yan yana; önce (--gderi=0) / sonra (--gderi=1).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_karakter/buro_konuk.tscn -- kareler=<dizin> [otur=1]

const GDeri := preload("res://scripts/npc/g_deri.gd")
const Buro := preload("res://scripts/level/bureau.gd")

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "docs/_kanit_karakter25b/kare/buro")
	DirAccess.make_dir_recursive_absolute(dir)
	var on := "sonra" if GDeri.acik() else "once"
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	var kisiler: Array = []
	var i := 0
	for f in Buro._FG:
		var id: String = f[0]
		var p := Person.new(f[4])
		p.set_meta("spk", f[1])
		p.set_meta("no_talk", true)
		add_child(p)
		p.position = Vector3((i % 9) * 1.6, 0, (i / 9) * 3.0)
		match id:
			"gui" when not FigCostume.elde("gui"):
				Props.cyl(p, 0.012, 1.5, Vector3(0.3, 1.25, 0.12), Color("8c949c"), Vector3.ZERO, 6)
				Props.box(p, Vector3(0.02, 0.24, 0.36), Vector3(0.3, 1.88, 0.3), Color("ff6a2a"), Vector3.ZERO, 0.6)
			"arc" when not FigCostume.elde("arc"):
				Props.cyl(p, 0.012, 0.22, Vector3(0.3, 0.86, 0.16), Color("7a5634"), Vector3(40, 0, 0), 6)
				Props.box(p, Vector3(0.05, 0.06, 0.03), Vector3(0.3, 0.95, 0.25), Color("e8d8b0"), Vector3(40, 0, 0))
		FigCostume.dress(id, p)
		if Buro._FG_POSE.has(id) and not id in Buro._FG_SIT:
			p.set_activity(Buro._FG_POSE[id])
		elif id in Buro._FG_SIT and _arg("otur") == "1":
			p.set_activity(Buro._FG_POSE.get(id, "sit"))      # 0.99.138: oyundaki gibi oturur (Galileo'nun dürbünü)
		kisiler.append(p)
		i += 1
	for k in 40:
		await get_tree().process_frame
	for r in 3:
		await _cek(dir, "buro_dizi%d_%s" % [r, on], Vector3(6.4, 1.3, r * 3.0 + 2.6), Vector3(6.4, 1.0, r * 3.0))
	for k in kisiler.size():
		var n: Node3D = kisiler[k]
		var oturan: bool = str(Buro._FG[k][0]) in Buro._FG_SIT and _arg("otur") == "1"
		var c := n.global_position + Vector3(0, 0.75 if oturan else 1.2, 0)
		await _cek(dir, "buro_%02d_%s_%s" % [k, str(Buro._FG[k][0]), on], c + Vector3(0.3, 0.1, 2.4), c)
	get_tree().quit()


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 3:
		await get_tree().process_frame
	# GDeri kameraya uzaklığı yarım saniyede bir ölçer (uzaktaki kişide kol yazmaz): kamera taşındıktan sonra bekle
	await get_tree().create_timer(0.6).timeout
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))
