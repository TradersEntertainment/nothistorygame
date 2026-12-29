extends Node
## BOZGUNU İZLER (level/rout.gd): 30o'da geri çekilenleri oyuncunun gözünden sıralı kareyle çeker; okla vurulan varsa onu izler.
##   --kod=load("res://tests/_cevre/bozgun_izle.gd").new().basla(ch, pl, "C:/oyun/kare/x/30o_bozgun", {"kare": 16})      (motor --fixed-fps 30)


func basla(ch: Node, pl: Node3D, onek: String, o := {}) -> void:
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	preload("res://tests/_cevre/kosu_say.gd").surdur(ch)
	await get_tree().create_timer(float(o.get("bekle", 10.0))).timeout
	var k := Camera3D.new()
	k.far = 3000.0
	k.cull_mask = pl.camera.cull_mask
	k.attributes = pl.camera.attributes
	add_child(k)
	k.global_transform = pl.camera.global_transform
	k.current = true
	ch._start_rout()
	var m: Dictionary = {}
	var kim_rt: Node3D = ch._routs[0]
	for i in 240:      # vurulacak olan belli olunca (oku yolda) onu, 8 sn'de çıkmazsa en yakın koşanı izle
		await get_tree().process_frame
		for rt in ch._routs:
			for x: Dictionary in rt._men:
				if x.has("vade") and not x.has("settled"):
					m = x
					kim_rt = rt
		if not m.is_empty():
			break
	print("BOZGUN vurulan ", "var" if not m.is_empty() else "yok")
	if m.is_empty():
		m = ch._routs[0]._men[int(o.get("no", 2))]
	# Oyuncunun önünde biri duruyorsa göz yana kayar (göz boyunda)
	var goz: Vector3 = pl.camera.global_position
	if o.has("yandan"):
		goz = (kim_rt._yeri(m) as Vector3) + Vector3(float(o["yandan"]), 1.65, 5.0)
	for i in int(o.get("kare", 16)):
		var yer: Vector3 = kim_rt._yeri(m)
		k.global_position = goz
		k.look_at(yer + Vector3(0, 0.9, 0))
		k.fov = clampf(rad_to_deg(2.0 * atan(float(o.get("boy", 2.0)) / k.global_position.distance_to(yer))), 5.0, 75.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [onek, i], 0.88)
		if o.has("kim") and i == int(o["kim"][0]):
			_kim(k, o["kim"][1])
		print("BOZGUN %02d yer %s vade %s yerde %s" % [i, yer, m.get("vade", "-"), m.get("settled", false)])
		for q in int(o.get("ara", 4)):
			await get_tree().process_frame
	for n in get_tree().root.find_children("*", "Node3D", true, false):      # çevrede yatanlar kimin
		if (n is Person or n is Soldier) and n.is_visible_in_tree() and goz.distance_to(n.global_position) < 14.0:
			var rg = n.get("rig")
			var ac: String = str(rg.activity) if rg != null else "?"
			if ac in ["dead", "fall", "lean_down", "prone"] or n.has_meta("corpse"):
				print("BOZGUN yatan %s sahibi %s yer %s eylem %s ceset %s ölçü %s" % [n.name, n.get_parent().name, n.global_position, ac, n.has_meta("corpse"), n.global_rotation_degrees])
	print("BOZGUN bitti")
	get_tree().quit()


## Karedeki bir noktada (piksel) yatan kimin: ışının yere değdiği yerin çevresindeki kişiler, koşanlar ve kalabalık kopyaları
func _kim(k: Camera3D, px: Vector2) -> void:
	var a := k.project_ray_origin(px)
	var d := k.project_ray_normal(px)
	var yer := a + d * ((a.y - 0.3) / -d.y)
	print("KIM yer ", yer)
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n.get_script() == preload("res://scripts/npc/kosu_agi.gd"):
			for i in n.sayi():
				if (n.yer(i) as Vector3).distance_to(yer) < 1.6:
					print("KIM koşan ", i, " ", n.yer(i), " yatti ", n.yatti(i), " ", n._tanim[n._kisi[i].tur])
		elif (n is Person or n is Soldier) and n.global_position.distance_to(yer) < 1.6:
			print("KIM kişi ", n.get_path(), " ", n.global_position, " ", n.rotation_degrees, " ", n.get("rig").activity if n.get("rig") else "", " ", n.get_script().resource_path, " görünür ", n.is_visible_in_tree())
		elif n is MultiMeshInstance3D and n.multimesh != null and n.is_visible_in_tree():
			for i in mini(n.multimesh.instance_count, 4000):
				var t: Transform3D = n.global_transform * n.multimesh.get_instance_transform(i)
				if t.origin.distance_to(yer) < 1.3:
					print("KIM kopya ", n.get_path(), " ", i, " ", t.origin)
					break
