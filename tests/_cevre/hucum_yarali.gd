extends Node3D
## HUCUM: kalkanın üstünde yatan yaralının başı ve ayağı kızağa göre nerede (görüntüsüz ölçüm)

func _ready() -> void:
	var zem := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(40, 1, 40)
	cs.shape = bx
	zem.add_child(cs)
	zem.position.y = -0.5
	add_child(zem)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 4)
	cam.current = true
	var w := Soldier.new(Color("b3262d"), "stand", "azap")
	w.set_meta("spk", "SPK_AZAP")
	w.visible = false
	add_child(w)
	await get_tree().create_timer(0.6).timeout
	var kizak := Node3D.new()
	add_child(kizak)
	kizak.position = Vector3(2, 0, -3)
	w.visible = true
	w.position = Vector3.ZERO
	remove_child(w)
	kizak.add_child(w)
	w.position = Vector3(0, 0.14, -1.05)
	w.rotation = Vector3(-PI * 0.5, PI, 0)
	for k in 4:
		await get_tree().create_timer(0.5).timeout
		_yaz(kizak, w, k)
	get_tree().quit()


func _yaz(kizak: Node3D, w: Node3D, k: int) -> void:
	print("YR %d kok=%s don=%s" % [k, kizak.to_local(w.global_position).snapped(Vector3.ONE * 0.01), w.rotation_degrees.round()])
	for s: Skeleton3D in w.find_children("*", "Skeleton3D", true, false):
		if not s.is_visible_in_tree():
			continue
		for ad: String in ["Head", "head", "Hips", "hips", "Pelvis", "LeftFoot", "foot_l", "L_Foot"]:
			var b := s.find_bone(ad)
			if b >= 0:
				print("YR   %s %s = %s" % [s.name, ad, kizak.to_local(s.global_transform * s.get_bone_global_pose(b).origin).snapped(Vector3.ONE * 0.01)])
		if k == 0:
			print("YR   kemik: ", range(mini(s.get_bone_count(), 40)).map(func(i: int) -> String: return s.get_bone_name(i)))
