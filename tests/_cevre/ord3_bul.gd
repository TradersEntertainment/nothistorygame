extends Node
## Bir kutunun içindeki görünen ağları yazar (başsız): bölüm x y z yarı-boy
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.chapter_outcomes[9] = "9.6"
	var ch: Node = (load("res://scenes/chapter%s.tscn" % a[0]) as PackedScene).instantiate()
	if a.size() > 1 and a[1] == "oyna":      # <bölüm> oyna <senaryo.gd> <hız>: senaryo başsız koşar, kareler yalnız günlüğe yazılır
		GameState.chapter_outcomes[9] = "9.7" if a[0] == "10l" else "9.6"
		get_tree().root.add_child.call_deferred(ch)
		await get_tree().process_frame
		while ch.get("player") == null or ch.get("hud") == null:
			await get_tree().process_frame
		Engine.time_scale = float(a[3]) if a.size() > 3 else 1.0
		load("res://tests/_cevre/ord3_oyna.gd").new().basla(ch, ch.get("player"), "C:/oyun/ot/tests/_cevre/%s" % a[2], "D:/oyun_gecici/ord3/kuru")
		return
	print("BUL basla ", Time.get_ticks_msec())
	add_child(ch)
	print("BUL kuruldu ", Time.get_ticks_msec())
	for i in 3:
		await get_tree().process_frame
	for k in range(1, a.size(), 4):
		var m := Vector3(float(a[k]), float(a[k + 1]), float(a[k + 2]))
		var r := float(a[k + 3])
		print("BUL ", m, " r=", r)
		for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			if n is MultiMeshInstance3D and n.multimesh != null:
				for i in n.multimesh.instance_count:
					var p: Vector3 = (n.global_transform * n.multimesh.get_instance_transform(i)).origin
					if p.distance_to(m) < r:
						print("BUL ÇOKLU ", n.get_path(), " #", i, " ", p, " ", n.multimesh.mesh.resource_path)
						break
			elif n is MeshInstance3D and n.mesh != null:
				var b: AABB = n.global_transform * n.get_aabb()
				if b.get_center().distance_to(m) < r and b.size.length() < 4.0:
					print("BUL AĞ ", n.get_path(), " ", b.position.snappedf(0.01), " ", b.size.snappedf(0.01), " ", n.mesh.resource_path)
	get_tree().quit()
