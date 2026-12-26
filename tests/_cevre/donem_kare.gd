extends Node3D
## DÖNEM STÜDYOSU: yeni kadro kişileri ve eşyalar yan yana, ayakları yerde, oyuncunun göz hizasından. Hangi dönem olursa olsun yalnız ad verilir.
##   SURE=300 bash C:/oyun/arac/kum_kare.sh donem res://tests/_cevre/donem_kare.tscn --et=<ad> --kim=fr_piyade,azap3a --esya=esya_fr_top_12lik --silah=fr_tufek
##   --kim: kadro adları · --esya: assets/models/g/esya adları · --silah: birlik_veri'deki silah (ilk kişinin elinde, talim duruşlarıyla) → kare/kapak/<et>_*.jpg
var _a := {}
var _cam: Camera3D
var _o := "C:/oyun/kare/kapak/donem"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	_o = "C:/oyun/kare/kapak/" + str(_a.get("et", "donem"))
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	_dunya()
	var kim := str(_a.get("kim", "")).split(",", false)
	var kisiler: Array[Node3D] = []
	for i in kim.size():
		var p := Person.new({})
		p.set_meta("gderi_model", kim[i])
		add_child(p)
		p.global_position = Vector3(i * -4.0, 0, 0)      # aralarında kamera dönebilsin
		kisiler.append(p)
	var esya := str(_a.get("esya", "")).split(",", false)
	var x := 5.0
	var yer: Array[Vector3] = []
	var boy: Array[float] = []
	for ad in esya:
		var yol := "res://assets/models/g/esya/%s.glb" % ad
		var n := (load(yol) as PackedScene).instantiate() as Node3D
		add_child(n)
		var k := _kutu(n)
		n.position = Vector3(x + k.size.x * 0.5 - k.get_center().x, -k.position.y, 0)      # en alt noktası yerde: tüfek, tokmak toprağa gömülmesin
		yer.append(Vector3(x + k.size.x * 0.5, 0, 0))
		boy.append(clampf(k.size.length() * 1.25, 0.9, 3.4))
		x += k.size.x + 1.6
	await get_tree().create_timer(6.0).timeout
	for i in kisiler.size():
		var g := kisiler[i].get_node_or_null("GDeri")
		print("DONEM kisi %s gderi=%s boy=%.2f" % [kim[i], str(g.ad) if g else "YOK", _boy(kisiler[i])])
	var orta := Vector3(0, 1.0, 0)
	if not kisiler.is_empty():
		await _cek("dizi", orta + Vector3(2.6, 0.62, 3.6), orta + Vector3(-1.2, 0, 0), 60)
		var k := kisiler[0].global_position
		for q in [["on", 0.0], ["capraz", 40.0], ["yan", 90.0], ["arkacapraz", 145.0], ["arka", 180.0]]:
			var y := Basis(Vector3.UP, deg_to_rad(q[1])) * Vector3(0, 0, 2.3)
			await _cek("er_" + q[0], k + y + Vector3(0, 1.62, 0), k + Vector3(0, 1.02, 0), 48)
		await _cek("er_yuz", k + Vector3(0.35, 1.66, 0.95), k + Vector3(0, 1.62, 0), 38)
		var rg = kisiler[0].get("rig")
		if rg:
			rg.set("activity", "crouch")
			await get_tree().create_timer(1.5).timeout
			await _cek("er_egil", k + Vector3(1.9, 1.62, 1.6), k + Vector3(0, 0.75, 0), 48)
			rg.set("activity", "")
			await get_tree().create_timer(1.0).timeout
		if _a.has("silah"):
			var t: Node = load("res://scripts/kum/birlik_talim.gd").tak(kisiler[0], str(_a["silah"]), {"tohum": 3})
			for poz in ["capraz", "hazir", "nisan"]:
				t.yap(poz)
				await get_tree().create_timer(2.0).timeout
				await _cek("silah_" + poz, k + Vector3(1.5, 1.62, 1.9), k + Vector3(0, 1.12, 0), 50)
				await _cek("silah_%s_sag" % poz, k + Vector3(-1.6, 1.62, 1.6), k + Vector3(0, 1.12, 0), 50)
	for i in yer.size():
		for q in [["a", 35.0], ["b", 145.0], ["c", -60.0]]:
			var y := Basis(Vector3.UP, deg_to_rad(q[1])) * Vector3(0, 0, boy[i])
			await _cek("%s_%s" % [esya[i], q[0]], yer[i] + y + Vector3(0, 1.62, 0), yer[i] + Vector3(0, 0.22 * boy[i], 0), 55)
	print("DONEM bitti")
	OS.kill(OS.get_process_id())


func _boy(p: Node3D) -> float:
	var u := 0.0
	for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			u = maxf(u, (m.global_transform * m.get_aabb()).end.y - p.global_position.y)
	return u


## Ağların ortak kutusu (kökün yerelinde)
func _kutu(n: Node3D) -> AABB:
	var k := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := (n.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
		k = b if k.size == Vector3.ZERO else k.merge(b)
	return k


func _cek(ad: String, goz: Vector3, bak: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(goz, bak)
	_cam.make_current()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg("%s_%s.jpg" % [_o, ad], 0.92)
	print("KAPAK ", ad)


## Gök ve güneş Kum Havuzu'nun hava parçasından (--saat=9.5 --hava=bulutlu), zemin düz toprak
func _dunya() -> void:
	preload("res://scripts/kum/hava.gd").kur(self, {"saat": float(_a.get("saat", "9.5")), "hava": str(_a.get("hava", "bulutlu")), "sis": 0.05})
	var z := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	z.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6d5f49")
	m.roughness = 1.0
	z.material_override = m
	add_child(z)
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	b.add_child(c)
	add_child(b)
	_cam = Camera3D.new()
	_cam.near = 0.05
	add_child(_cam)
