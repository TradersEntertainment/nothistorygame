extends Node3D
## Ekransız deneme: (1) söz, uzaklaşan oyuncuyu bekler ve hedef konuşanı gösterir; (2) yatan kişinin kart kamerası yüzünün önünde mi
class Oyuncu extends Node3D:
	var frozen := false
	var combat = null
	var camera: Camera3D
	var items: Array = []

func _ready() -> void:
	GameState.autotest = false
	var pl := Oyuncu.new()
	pl.add_to_group("player")
	add_child(pl)
	var cam := Camera3D.new()
	pl.add_child(cam)
	cam.make_current()
	pl.camera = cam
	var hud := Hud.new()
	add_child(hud)
	var y := Soldier.new(Color("b3262d"), "stand", "azap")
	y.set_meta("spk", "SPK_SOLDIER")
	y.position = Vector3(0, 0.1, -3)
	y.rotation = Vector3(deg_to_rad(-80), 0.6, 0)
	add_child(y)
	await get_tree().create_timer(2.0).timeout
	var p := LivePortrait.pose(y)
	print("DENEME yatan kok=", y.global_position, " bas=", LivePortrait.head_of(y), " yuz=", LivePortrait.yuz_yonu(y), " b.y=", y.global_basis.y, " b.z=", y.global_basis.z)
	print("DENEME kamera=", p[0], " bakis=", p[1], " yukari=", p[2], " salinim=", LivePortrait.swing(y, p))
	var g = y.get_node_or_null("GDeri")
	print("DENEME gderi=", g)
	if g and g.get("skel") is Skeleton3D:
		var sk := g.skel as Skeleton3D
		for ad: String in ["Hip", "Waist", "Spine02", "Head", "Neck", "L_Hand", "R_Hand", "L_Foot"]:
			var i := sk.find_bone(ad)
			if i >= 0:
				print("DENEME kemik ", ad, " ", (sk.global_transform * sk.get_bone_global_pose(i)).origin)
	y.queue_free()
	var k := Soldier.new(Color("b3262d"), "stand", "azap")
	k.set_meta("spk", "SPK_KADRI")
	k.position = Vector3(12, 0, 0)
	add_child(k)
	hud.set_objective("")
	var son := [false]
	var f := func() -> void:
		await hud.soz_akisi([["SPK_KADRI", "D9_K_OFFER"], ["SPK_TOLGA", "D35O_T_END"]], {"konusan": k})
		son[0] = true
	f.call()
	var gordu := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not son[0]:
		await get_tree().process_frame
		if not gordu and hud._hedef_ham != "":
			gordu = true
			print("DENEME hedef cikti sn=", (Time.get_ticks_msec() - t0) / 1000.0, " '", hud._hedef_ham, "' satir=", hud.line_open)
			await get_tree().create_timer(1.0).timeout
			pl.global_position = k.global_position + Vector3(2, 0, 0)
			await get_tree().create_timer(1.0).timeout
			print("DENEME donunce hedef='", hud._hedef_ham, "' satir=", hud.line_open)
	print("DENEME bitti soz=", son[0], " hedef=", gordu)
	get_tree().quit()
