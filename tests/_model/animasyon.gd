extends Node3D
## G-MODEL: iskeletli .glb'nin animasyonlarını kum ovasında, oyunun ışığı ve konturuyla karelere döker.
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_model/animasyon.tscn --
##   model=tripo/askerA_anim boy=2.0 kareler=/root/is/model/anim  (her animasyondan 4 kare: an_0..an_3.png)

const Props := preload("res://scripts/level/props.gd")


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/root/is/model/anim")
	DirAccess.make_dir_recursive_absolute(dir)
	var n := Props.model(self, _arg("model", "tripo/askerA_anim"), Vector3.ZERO)
	if n == null:
		print("ANIMKARE yok")
		get_tree().quit(1)
		return
	var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var anims := ap.get_animation_list()
	print("ANIMKARE animasyonlar=%s" % [anims])
	# ölçek: ilk karede (dinlenme) yükseklik = boy
	ap.play(anims[0])
	ap.seek(0.0, true)
	for i in 3:
		await get_tree().process_frame
	var ab := _kutu(n)
	var olc := float(_arg("boy", "2.0")) / maxf(ab.size.y, 0.01)
	n.scale = Vector3.ONE * olc
	# silah=tripo/yatagan kemik=R_Hand silah_boy=0.7 silah_rot=0,0,90 silah_ofs=0,0,0 : silahı kemiğe tak
	if _arg("silah", "") != "":
		var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var ba := BoneAttachment3D.new()
		ba.bone_name = _arg("kemik", "R_Hand")
		sk.add_child(ba)
		var w := Props.model(ba, _arg("silah", ""), Vector3.ZERO)
		await get_tree().process_frame
		var wab := _kutu(w)
		var uz := maxf(wab.size.x, maxf(wab.size.y, wab.size.z))
		var istenen := float(_arg("silah_boy", "0.7"))
		w.scale = w.scale * (istenen / maxf(uz, 0.001))
		var r := _arg("silah_rot", "0,0,0").split(",")
		w.rotation_degrees = Vector3(float(r[0]), float(r[1]), float(r[2]))
		var o := _arg("silah_ofs", "0,0,0").split(",")
		w.position = Vector3(float(o[0]), float(o[1]), float(o[2])) / maxf(ba.global_transform.basis.get_scale().x, 0.001)
		# silah_kayma=k: silahı kendi en uzun ekseni boyunca k × uzunluk kaydır (tutuş ucu ele gelsin; ±0.4 gibi)
		var lab := AABB()
		var ilk := true
		for c in w.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var bb := mi.transform * mi.get_aabb()
			lab = bb if ilk else lab.merge(bb)
			ilk = false
		var eks := Vector3.RIGHT if lab.size.x >= maxf(lab.size.y, lab.size.z) else (Vector3.UP if lab.size.y >= lab.size.z else Vector3.BACK)
		var ky := float(_arg("silah_kayma", "0"))
		w.position += w.basis * (eks * ky * lab.size.dot(eks))
		print("ANIMKARE silah=%s kemik=%s olcek=%.3f yerel_kutu=%s eksen=%s" % [_arg("silah", ""), ba.bone_name, w.scale.x, lab.size, eks])
	var kam := Camera3D.new()
	kam.fov = 40.0
	add_child(kam)
	kam.global_position = Vector3(2.6, 1.7, 3.6)
	kam.look_at(Vector3(0, 0.95, 0), Vector3.UP)
	if _arg("kam", "") == "yakin":
		kam.global_position = Vector3(1.4, 1.4, 1.9)
		kam.look_at(Vector3(0, 0.95, 0), Vector3.UP)
	elif _arg("kam", "") == "hayvan":
		# dört ayaklı: yandan-çapraz, bütün gövde kadrajda (kutunun en büyük boyutuna göre uzaklık)
		# (iskeletli ağın kutusu güvenilmez: boya göre sabit kadraj; ayak 0'da, gövde ~1.4 × boy uzun)
		var by := float(_arg("boy", "2.0"))
		var yon := _arg("kam_yon", "1,0.38,0.9").split(",")
		var y := Vector3(float(yon[0]), float(yon[1]), float(yon[2])).normalized()
		kam.global_position = Vector3(0, by * 0.5, 0) + y * by * 2.9
		kam.look_at(Vector3(0, by * 0.48, 0), Vector3.UP)
	kam.make_current()
	var secili := _arg("anim", "")
	for an: String in anims:
		if secili != "" and not (an in secili.split(",")):
			continue
		var L := ap.get_animation(an).length
		for k in 4:
			ap.play(an)
			ap.seek(L * k / 4.0, true)
			ap.speed_scale = 0.0
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if DisplayServer.get_name() != "headless":
				get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%d.png" % [an, k]))
		ap.speed_scale = 1.0
		print("ANIMKARE %s uzunluk=%.2f" % [an, L])
	print("ANIMKARE BITTI")
	get_tree().quit(0)


func _kutu(n: Node3D) -> AABB:
	var ab := AABB()
	var ilk := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab
