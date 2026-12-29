extends Node
## MAZGAL SINAMASI: SurOyun.mazgallar("dis") gerçekten iki dişin arasında mı? Her açıklığa kırmızı çubuk dikilir, surun önünden
## (ovadan) çekilir: çubuk dişin ardında kalmayıp boşlukta görünmeli.
##   ET=mazgal_26 bash C:/oyun/arac/kapak.sh 26 --adet=0 --bekle=2 --kodbekle=9999 '--kod=load("res://tests/_cevre/mazgal_bak.gd").new().basla(ch, pl, "26", ch.sur)'
func basla(ch: Node, pl: Node3D, ad: String, sur: Object) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch.get_tree().root.add_child(self)
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/mazgal")
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.RED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var xs: Array = []
	for mz: Dictionary in sur.a.mazgallar("dis"):
		var p: Vector3 = (mz["ayak"]["yerel"] as Vector3) + sur.ofs
		xs.append(p.x)
		var q := BoxMesh.new()
		q.size = Vector3(0.12, 2.6, 0.12)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		ch.add_child(mi)
		mi.global_position = Vector3(p.x, sur.dis_yol_y() + 1.3, p.z)
	print("MAZGAL %d yer: %s" % [xs.size(), xs.map(func(x): return snappedf(x, 0.1))])
	var k := Camera3D.new()
	ch.add_child(k)
	k.fov = 60.0
	if ch.get("hud"):
		ch.hud.visible = false
	for i in 4:
		var x: float = xs[clampi(int(xs.size() * [0.12, 0.38, 0.62, 0.88][i]), 0, xs.size() - 1)]
		k.global_position = Vector3(x, sur.dis_yol_y() + 1.4, sur.dis_sur_z1() + 9.0)
		k.look_at(Vector3(x, sur.dis_yol_y() + 1.0, sur.dis_sur_z1()))
		k.make_current()
		await get_tree().create_timer(1.2).timeout
		k.make_current()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/mazgal/%s_%d.jpg" % [ad, i], 0.9)
	print("MAZGAL bitti")
	get_tree().quit()
