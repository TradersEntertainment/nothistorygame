extends Node
## Adım sesi taraması (EFEKT): bölümü kurar, oynatmaz; oyuncunun, kişilerin ve E'yle kullanılan her şeyin çevresine ışın atıp basılan
## katıyı, çıkan adım sesini (ZeminSes), malzemesini ve örnek yerini sayar. Yanlış zemin buradan okunur.
##   SURE=235 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/adim_tara.tscn --bolum=28o   → C:/oyun/log/zemin/<bolum>_tara.txt

const Zemin := preload("res://scripts/ses/zemin_ses.gd")

var bolum := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if bolum != "":
		return
	var r: Node = (get_script() as GDScript).new()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bolum="):
			r.bolum = a.get_slice("=", 1)
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()


func kos() -> void:
	GameState.autotest = true
	var yol := "res://scenes/%s.tscn" % (bolum if bolum.begins_with("interlude") else "chapter" + bolum)
	GameState.change_scene(yol, false)
	while Time.get_ticks_msec() < 205000:
		await get_tree().create_timer(0.5, true, false, true).timeout
		var s := get_tree().current_scene
		if s != null and s.scene_file_path == yol and s.get("player") != null and is_instance_valid(s.get("player")) and get_viewport().get_camera_3d() != null:
			break
	await get_tree().create_timer(3.0, true, false, true).timeout
	_tara()
	get_tree().quit()


func _tara() -> void:
	var sc := get_tree().current_scene
	var pl: Node3D = sc.get("player")
	var sp := pl.get_world_3d().direct_space_state
	var yer: Array[Vector3] = [pl.global_position, pl.global_position]
	for g in ["persons", "soldiers", "interactables", "interactable"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			if n is Node3D and yer.size() < 160:
				yer.append((n as Node3D).global_position)
	for n: Node in sc.find_children("*", "StaticBody3D", true, false):
		if n.has_meta("interact_id") or n.has_meta("id"):
			yer.append((n as Node3D).global_position)
	var say := {}
	var rn := RandomNumberGenerator.new()
	rn.seed = 7
	for p: Vector3 in yer:
		for i in 9:
			var q := p + (Vector3.ZERO if i == 0 else Vector3(rn.randf_range(-6, 6), 0, rn.randf_range(-6, 6)))
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.0, q + Vector3.DOWN * 2.5, 1))
			if r.is_empty() or (r["normal"] as Vector3).y < 0.6 or r["collider"] is CharacterBody3D or r["collider"] is AnimatableBody3D and (r["collider"] as Node).is_in_group("persons"):
				continue
			var b: Node = r["collider"]
			var z := Zemin.bul(pl, (r["position"] as Vector3) + Vector3.UP * 0.05)
			var ad := "%s\t%s" % [z, _ad(b)]
			if not say.has(ad):
				say[ad] = [0, r["position"]]
			say[ad][0] += 1
	var K := say.keys()
	K.sort_custom(func(x: String, y: String) -> bool: return say[x][0] > say[y][0])
	var f := FileAccess.open("C:/oyun/log/zemin/%s_tara.txt" % bolum, FileAccess.WRITE)
	f.store_line("%s varsayilan=%s yer=%d sn=%d" % [bolum, Audio.step_surface, yer.size(), Time.get_ticks_msec() / 1000])
	for k: String in K.slice(0, 45):
		f.store_line("%d\t%s\t(%.1f, %.1f, %.1f)" % [say[k][0], k, say[k][1].x, say[k][1].y, say[k][1].z])
	f.close()
	print("ADIM_TARA bitti ", bolum, " ", say.size())


func _ad(n: Node) -> String:
	var P: PackedStringArray = []
	var k := n
	var bt := ""
	for i in 5:
		if k == null or k == get_tree().current_scene:
			break
		P.append(String(k.name).lstrip("@").rstrip("0123456789@"))
		if bt == "" and k.get_script() != null:
			bt = (k.get_script() as Script).resource_path.get_file()
		k = k.get_parent()
	var mi: MeshInstance3D = null
	for c in n.get_children():
		if c is MeshInstance3D:
			mi = c
			break
	if mi == null and n.get_parent() is MeshInstance3D:
		mi = n.get_parent()
	if mi == null and n.has_meta("esya"):
		mi = instance_from_id(n.get_meta("esya")) as MeshInstance3D
	var m := "agsiz"
	if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
		var a := mi.get_active_material(0)
		m = "malzemesiz" if a == null else "yore=" + str(a.get_meta("yore")) if a.has_meta("yore") else "desen=" + str(a.get_meta("desen")) if a.has_meta("desen") else ""
		if m == "" and a is BaseMaterial3D:
			var t := (a as BaseMaterial3D).albedo_texture
			m = "renk=" + (a as BaseMaterial3D).albedo_color.to_html(false) + (" doku=" + t.resource_path.get_file() if t else "")
		elif m == "" and a is ShaderMaterial and (a as ShaderMaterial).shader:
			m = "shader=" + (a as ShaderMaterial).shader.resource_path.get_file()
	return "%s\t%s\t%s" % ["<".join(P), bt, m]
