extends Node3D
## Parmak nakli denetimi: dizindeki her kadro GLB'si çalışma anında yüklenir; kemik sayısı ve 40 parmak kemiği denetlenir,
## iki el yumruk yapılır (otomatik kıvırma ekseni), T-pozda iki elin üstten ve alttan yakın planı tek kareye çekilir.
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 960x540 res://tests/_model/parmak_denetim.tscn --
##   dizin=/root/is/kadro_paket/assets/models/g/kadro kareler=/root/is/parmak_denetim [adlar=a,b,c]
## Satır: PARMAKDENETIM ad=.. kemik=.. parmak=40 anim=.. sonuc=PASS|FAIL

const PARMAK := ["Thumb", "Index", "Middle", "Ring", "Pinky"]


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dizin := _arg("dizin")
	var cik := _arg("kareler", "/root/is/parmak_denetim")
	DirAccess.make_dir_recursive_absolute(cik)
	var adlar := []
	if _arg("adlar") != "":
		adlar = Array(_arg("adlar").split(","))
	else:
		for f in DirAccess.get_files_at(dizin):
			if f.ends_with(".glb"):
				adlar.append(f.get_basename())
	adlar.sort()
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 26.0
	var gecen := 0
	for ad in adlar:
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file("%s/%s.glb" % [dizin, ad], st) != OK:
			print("PARMAKDENETIM ad=%s sonuc=FAIL neden=okunamadi" % ad)
			continue
		var n: Node3D = doc.generate_scene(st)
		add_child(n)
		n.rotation.y = -PI * 0.5
		var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var aps := n.find_children("*", "AnimationPlayer", true, false)
		var anim := (aps[0] as AnimationPlayer).get_animation_list().size() if aps.size() > 0 else 0
		var parmak := 0
		for y in ["L_", "R_"]:
			for p in PARMAK:
				for j in [1, 2, 3, 4]:
					if sk.find_bone("%s%s%d" % [y, p, j]) >= 0:
						parmak += 1
		n.scale = Vector3.ONE * 1.8
		for i in 2:
			await get_tree().process_frame
		for y in ["L_", "R_"]:
			_yumruk(sk, y)
		for i in 2:
			await get_tree().process_frame
		var parcalar := []
		for y in ["R_", "L_"]:
			var el := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y + "Hand")).origin
			var orta := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y + "Middle1")).origin
			var avuc := el.lerp(orta, 0.7)
			for yon in [Vector3(0.0, 0.45, 0.08), Vector3(0.0, -0.45, 0.08), Vector3(0.0, 0.08, 0.45)]:
				kam.look_at_from_position(avuc + yon, avuc, Vector3.UP if absf(yon.normalized().y) < 0.9 else Vector3.BACK)
				for i in 2:
					await get_tree().process_frame
				parcalar.append(get_viewport().get_texture().get_image())
		# 3 × 2 ızgara
		var w: int = parcalar[0].get_width() / 2
		var h: int = parcalar[0].get_height() / 2
		var sayfa := Image.create(w * 3, h * 2, false, parcalar[0].get_format())
		for i in parcalar.size():
			var im: Image = parcalar[i]
			im.resize(w, h)
			sayfa.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
		sayfa.save_jpg("%s/%s.jpg" % [cik, ad], 0.85)
		var tamam := sk.get_bone_count() >= 81 and parmak == 40
		gecen += 1 if tamam else 0
		print("PARMAKDENETIM ad=%s kemik=%d parmak=%d anim=%d sonuc=%s" % [ad, sk.get_bone_count(), parmak, anim, "PASS" if tamam else "FAIL"])
		n.queue_free()
		await get_tree().process_frame
	print("PARMAKDENETIM BITTI gecen=%d/%d" % [gecen, adlar.size()])
	get_tree().quit()


## Yumruk: her eklem dünya ekseni = parmak yönü × avuç normali (T-pozda avuç aşağı), dinlenme uzayına çevrilir.
func _yumruk(sk: Skeleton3D, y: String) -> void:
	var g := func(i: int) -> Transform3D: return sk.get_bone_global_rest(i)
	var el := sk.find_bone(y + "Hand")
	var parmak_yon: Vector3 = ((g.call(sk.find_bone(y + "Middle4")) as Transform3D).origin - (g.call(sk.find_bone(y + "Middle1")) as Transform3D).origin).normalized()   # parmak zincirinden: v1 bileği yen içinde kalabilir
	var bogum: Vector3 = ((g.call(sk.find_bone(y + "Pinky1")) as Transform3D).origin - (g.call(sk.find_bone(y + "Index1")) as Transform3D).origin).normalized()
	var nn := parmak_yon.cross(bogum).normalized()
	if nn.y > 0.0:
		nn = -nn
	for p in PARMAK:
		for j in [1, 2, 3]:
			var i := sk.find_bone("%s%s%d" % [y, p, j])
			var c := sk.find_bone("%s%s%d" % [y, p, j + 1])
			if i < 0 or c < 0:
				continue
			var gi: Transform3D = g.call(i)
			var d: Vector3 = ((g.call(c) as Transform3D).origin - gi.origin).normalized()
			var eksen := (gi.basis.orthonormalized().inverse() * d.cross(nn)).normalized()
			var aci: float = ([35.0, 25.0, 20.0] if p == "Thumb" else [70.0, 90.0, 50.0])[j - 1]
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(eksen, deg_to_rad(aci)))
