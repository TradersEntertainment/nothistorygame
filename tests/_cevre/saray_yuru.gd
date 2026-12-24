extends Node
## KARAR 12 kanıt 4: oyuncu sokaktan taht salonuna girer, tahtın önüne ve iki yan sahına yürür, geri çıkar (gerçek girişle,
## gerçek çarpışmayla). --bolum=23. Satır: SARAYYURU <ayak> sn= kalan= ; sonda SARAYYURU PASS/KALDI.
const YOL := [["sokak", Vector3(-8.8, 0, -15.2)], ["kapi", Vector3(-15.2, 0, -14)], ["orta", Vector3(-20.5, 0, -14)], ["taht onu", Vector3(-24.4, 0, -14)],
	["orta", Vector3(-20.0, 0, -14)], ["guney sahin", Vector3(-19.6, 0, -8.3)], ["orta", Vector3(-19.0, 0, -13.6)], ["kuzey sahin", Vector3(-19.0, 0, -19.9)],
	["orta", Vector3(-18.0, 0, -14)], ["kapi", Vector3(-14.6, 0, -14)], ["sokak", Vector3(-8.8, 0, -15.2)]]


func _ready() -> void:
	_calis.call_deferred()


func _calis() -> void:
	var bolum := "23"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--bolum="):
			bolum = a.trim_prefix("--bolum=")
	var s: Node = load("res://scenes/chapter%s.tscn" % bolum).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	for i in 200:
		await get_tree().physics_frame
	var p: Node3D = s.get("player")
	var ofs := Vector3.ZERO
	if s.get("city") != null and s.city.has_method("ic_global") and absf((s.city.ic_global(Vector3.ZERO) as Vector3).length()) > 0.5:
		ofs = s.city.ic_global(Vector3.ZERO)
	p.global_position = ofs + (YOL[0][1] as Vector3) + Vector3(0, 0.15, 0)
	var kaldi := 0
	for i in range(1, YOL.size()):
		var h: Vector3 = ofs + YOL[i][1]
		var t := 0.0
		var en_y := -INF
		var az_y := INF
		while t < 14.0:
			p.set("frozen", false)
			if p.get("in_dialog") != null:
				p.set("in_dialog", false)
			var d := h - p.global_position
			d.y = 0
			if d.length() < 0.45:
				break
			p.global_rotation.y = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			en_y = maxf(en_y, p.global_position.y)
			az_y = minf(az_y, p.global_position.y)
		var son := h - p.global_position
		son.y = 0
		var ok := son.length() < 0.45
		kaldi += 0 if ok else 1
		if not ok and p is CharacterBody3D:
			var c := p as CharacterBody3D
			for k in c.get_slide_collision_count():
				var o := c.get_slide_collision(k).get_collider() as Node
				print("SARAYYURU   carptigi ", o.get_path() if o else "?", " ", c.get_slide_collision(k).get_position().snappedf(0.01) - ofs, " normal ", c.get_slide_collision(k).get_normal().snappedf(0.1))
			print("SARAYYURU   donuk=", p.get("frozen"), " hiz=", c.velocity.snappedf(0.01), " islem=", p.is_physics_processing(), " duraklat=", get_tree().paused)
		print("SARAYYURU %s %s sn=%.1f kalan=%.2f y=%.2f..%.2f yer=%s" % [YOL[i][0], "tamam" if ok else "TAKILDI", t, son.length(), az_y, en_y, str((p.global_position - ofs).snappedf(0.01))])
	Input.action_release("move_forward")
	print("SARAYYURU ", "PASS" if kaldi == 0 else "KALDI %d" % kaldi)
	get_tree().quit()
