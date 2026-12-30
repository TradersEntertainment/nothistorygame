extends Node
## Bölüm 4'ün iki anı: ikizlerin koli bandıyla bağlanması (an=bant) ve perde kapanışında tepede yazan Nihat (an=nihat). Oyuncunun gözünden ve çevreden kare.
##   sahne_kare.sh b4_bant b4_kare.tscn an=bant kareler=C:/oyun/kare/b4_bant
class Gozcu extends Node:
	var yer := ""
	var an := "bant"
	var kare := 0
	var cam: Camera3D
	var t := 0.0
	var basladi := false
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _cek() -> void:
		kare += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/t_%02d.jpg" % [yer, kare])
	func _bekle(sn: float) -> void:
		await get_tree().create_timer(sn, true).timeout
	func _cevre(b: Node, m: Vector3, r: float, y: float, acilar: Array) -> void:
		if cam == null:
			cam = Camera3D.new()
			b.add_child(cam)
		cam.fov = 45.0
		var eski: Camera3D = b.player.camera
		cam.current = true
		for a: float in acilar:
			cam.global_position = m + Vector3(sin(deg_to_rad(a)) * r, y, cos(deg_to_rad(a)) * r)
			cam.look_at(m)
			await _bekle(0.25)
			await _cek()
		eski.current = true
	func _process(d: float) -> void:
		var b := get_tree().current_scene
		if basladi or b == null or not "camp" in b or not "_outcome" in b:
			return
		t += minf(d, 0.1)
		if t < 6.0:
			return
		basladi = true
		if an == "nihat":
			b.branch = "4a"
			b._act_end()
			var n: Node3D = null
			while n == null or not n.visible:
				await _bekle(0.2)
				for k: Node in b.find_children("*", "Node3D", true, false):
					if k.has_meta("no_ground") and k is Person:
						n = k
			await _bekle(1.6)
			await _cek()
			await _bekle(1.8)
			await _cek()
			var y := rad_to_deg(n.rotation.y)
			await _cevre(b, n.global_position + Vector3(0, 1.0, 0), 2.6, 0.35, [y + 180.0, y + 215.0, y + 145.0, y + 90.0, y + 30.0, y - 60.0])
			get_tree().quit()
			return
		b._busy = true
		b.player.frozen = true
		b._outcome = "4a.2"
		b._set_arguing(false)
		b.camp.nobet_durusu(false)
		b._donen.clear()
		b.player.global_position = (b.camp.hasan.global_position + b.camp.huseyin.global_position) / 2.0 - Vector3(0, 0, 2.0)
		await b._close_in()
		var bit := [false]
		var is_ := func() -> void:
			await b._guards_defeated("tape")
			bit[0] = true
		is_.call()
		for k in 7:
			await _bekle(0.7)
			await _cek()
		var m: Vector3 = (b.camp.hasan.global_position + b.camp.huseyin.global_position) / 2.0 + Vector3(0, 1.0, 0)
		print("B4 hasan=%s huseyin=%s donus=%.2f %.2f" % [b.camp.hasan.global_position, b.camp.huseyin.global_position, b.camp.hasan.rotation.y, b.camp.huseyin.rotation.y])
		await _cevre(b, m, 3.0, 0.5, [180.0, 240.0, 0.0])
		await _bekle(2.5)
		print("B4 sonra hasan=%s huseyin=%s" % [b.camp.hasan.global_position, b.camp.huseyin.global_position])
		await _cek()
		await _cevre(b, (b.camp.hasan.global_position + b.camp.huseyin.global_position) / 2.0 + Vector3(0, 1.0, 0), 3.2, 0.5, [200.0, 90.0])
		get_tree().quit()

func _ready() -> void:
	var g := Gozcu.new()
	for s in OS.get_cmdline_user_args():
		if s.begins_with("kareler="):
			g.yer = s.substr(8)
		elif s.begins_with("an="):
			g.an = s.substr(3)
	DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter4.tscn")
