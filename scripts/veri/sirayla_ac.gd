extends RefCounted
## SIRAYLA AÇ (ortak parça): önceden gizli kurulmuş bir öbek kişi (dalga askerleri, alay) tek karede değil, art arda karelerde görünür. Her yeni
## görünenin o karede ilk pozu hesaplanır, ilk çizimi yapılır: yirmisi birden açılınca oyun 80-160 ms takılıyordu. Önce kadrajdakiler, yakından uzağa.
##   const SiraylaAc := preload("res://scripts/veri/sirayla_ac.gd")
##   SiraylaAc.ac(askerler)          karede 2 kişi; beklenmez
## Açılmayı bekleyen gizli ve durmuş kalır; SiraylaAc.var_mi(kisi) boş yer arayana onun da orada olduğunu söyler (görünür ya da görünecek).


static func ac(kisiler: Array, karede := 2) -> void:
	var agac := Engine.get_main_loop() as SceneTree
	var kam := agac.root.get_camera_3d()
	var uz := {}
	for k: Node3D in kisiler:
		k.set_meta("aciliyor", true)
		var d := kam.global_position.distance_to(k.global_position) if kam != null else 0.0
		uz[k] = d if kam == null or kam.is_position_in_frustum(k.global_position + Vector3(0, 1.0, 0)) else d + 100000.0
	var l := kisiler.duplicate()
	l.sort_custom(func(a: Node3D, b: Node3D) -> bool: return uz[a] < uz[b])
	uz.clear()
	for i in l.size():
		if i > 0 and i % karede == 0:
			await agac.process_frame
		if not is_instance_valid(l[i]) or l[i].is_queued_for_deletion() or not l[i].has_meta("aciliyor"):
			continue
		l[i].remove_meta("aciliyor")
		l[i].visible = true
		l[i].process_mode = Node.PROCESS_MODE_INHERIT


static func var_mi(k: Node3D) -> bool:
	return k.visible or k.has_meta("aciliyor")
