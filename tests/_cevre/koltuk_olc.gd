extends Node
## Koltuk altındaki kitap elde mi: şehzade, kitabıyla dururken, konuşurken, düşünürken (17e). El kemiği ve avucun kitap yüzüne uzaklığı.
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/koltuk_olc.tscn        ekranlı: sahne_kare.sh koltuk koltuk_olc.tscn kareler=C:/oyun/kare/koltuk
class Goz extends Node:
	var t := 0.0
	var ok := false
	var yer := ""
	var no := 0
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _sn(s: float) -> void:
		await get_tree().create_timer(s, true).timeout
	func _olc(p: Node3D, ad: String) -> void:
		var g: Node = null
		for c in p.find_children("*", "", true, false):
			if c.get("skel") is Skeleton3D and c.get("rig") != null:
				g = c
		if g == null:
			print("KOLTUK gderi yok")
			return
		var k: Node3D = g._koltuk_esya()
		if k == null:
			print("KOLTUK esya yok ", ad)
			return
		var kutu: Array = g._esya_kutu(k)
		var ab := AABB((kutu[0] as Vector3) - (kutu[1] as Vector3) * 0.5, kutu[1])
		var s := "KOLTUK %s w=%.2f katman1=%s kilit=%d" % [ad, float(g.get("_w") if g.get("_w") != null else -1.0), g.rig.katman1, g.rig.lock]
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol":
				continue
			var kem: Array = z["kem"]
			var h: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(kem[2]).origin
			var om: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(kem[0]).origin
			var l := k.to_local(h)
			var en := l.clamp(ab.position, ab.end)
			s += " | %s(%s) el-kitap=%.3f omuz-kitap=%.3f erim=%.3f ik=%s kv=%s" % [z["yan"], g.skel.get_bone_name(kem[2]), h.distance_to(k.to_global(en)),
				om.distance_to(k.global_transform * ab.get_center()), (float(z["a"]) + float(z["b"])) * g.skel.global_basis.get_scale().x, z.get("ik_bu"), z.get("kv_tur", "")]
		print(s)
		if yer != "":
			no += 1
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/t_%02d_%s.jpg" % [yer, no, ad])
	func _cek(ad: String) -> void:
		if yer == "":
			return
		no += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/t_%02d_%s.jpg" % [yer, no, ad])
	func _process(d: float) -> void:
		var b := get_tree().current_scene
		if ok or b == null or b.get("nihat") == null or b.get("wiki_board") == null or b.get("bureau") == null:
			return
		t += minf(d, 0.1)
		if t < 4.0:
			return
		ok = true
		var e = load("res://scripts/interlude_edirne.gd").new()
		e.host = b
		e.hud = b.hud
		e.player = b.player
		e.bureau = b.bureau
		e.nihat = b.nihat
		e.board = b.wiki_board
		b.add_child(e)
		e._enter_palace()
		b.player.frozen = true
		await _sn(2.0)
		var cam := Camera3D.new()
		b.add_child(cam)
		cam.fov = 50.0
		cam.current = true
		b.hud.set_fade(0.0)
		# Avluda rahle başındaki iki kişi (oyuncunun ayakta baktığı yer)
		var r: Vector3 = e._p(Vector3(-5.2, 0.4, 4.45))
		for k in 2:
			cam.global_position = e._p(Vector3(-5.2 + (2.1 if k == 0 else -2.1), 1.7, 4.45 + 1.3))
			cam.look_at(r)
			await _sn(0.8)
			await _cek("rahle%d" % k)
		var p = e.mehmed
		p.set_activity("")
		p.tuck(e._closed_book())
		p.look_target = null
		var on: Vector3 = p.global_basis.z
		cam.global_position = p.global_position + on * 1.9 + Vector3(0, 1.25, 0)
		cam.look_at(p.global_position + Vector3(0, 0.95, 0))
		await _sn(2.0)
		await _olc(p, "durur")
		p.talking = true
		for i in 3:
			await _sn(0.8)
			await _olc(p, "konusur%d" % i)
		p.emote("think")
		for i in 4:
			await _sn(0.5)
			await _olc(p, "dusunur%d" % i)
		p.talking = false
		var D: GDScript = load("res://scripts/npc/dirsek_disi.gd")
		for ad: String in D.olcum:
			var a: Array = D.olcum[ad]
			if a[1] > 0:
				print("DIRSEKOLC %s kare=%d iceride=%d->%d en=%.3f->%.3f" % [ad, a[0], a[1], a[2], a[3], a[4]])
		get_tree().quit()

func _ready() -> void:
	var g := Goz.new()
	for s in OS.get_cmdline_user_args():
		if s.begins_with("kareler="):
			g.yer = s.substr(8)
			DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter17.tscn")
