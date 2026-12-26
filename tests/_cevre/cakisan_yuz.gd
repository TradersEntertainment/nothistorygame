extends Node
## ÇAKIŞAN YÜZ TARAYICISI, 1. adım (sahibi, 26 Aralık: "sütunların bağlandığı tahtalar kaybolup kaybolup duruyor").
## Bölümü açar, sahnedeki bütün ağların dünya köşelerini diske döker; hesabı arac/cakisan_yuz.py yapar (aynı yöne bakan,
## araları 2 mm'den az, üst üste binen yüzler).   bash C:/oyun/arac/cakisan_yuz.sh <bölüm> [<bölüm> …]
## Oyun içinden (kapak.sh, ekranlı): --kod='load("res://tests/_cevre/cakisan_yuz.gd").dok("D:/oyun_gecici/cakisan", "3")'
## --bolum=3 --out=D:/oyun_gecici/cakisan [--bekle=20] [--kod='ch._islev()'] [--kodbekle=4]
const EN_COK := 400000      # bundan çok köşeli tek ağ (arazi, kalabalık) atlanır


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	GameState.settings["quality"] = 3
	seed(1453)
	var ch: Node = (load("res://scenes/chapter%s.tscn" % a.get("bolum", "3")) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(float(a.get("bekle", "12"))).timeout
	if a.has("kod"):
		var g := GDScript.new()
		g.source_code = "extends RefCounted\nstatic func k(ch, pl):\n\t" + String(a["kod"]).replace("|", "\n\t") + "\n"
		if g.reload() == OK:
			g.k(ch, ch.get("player"))
		await get_tree().create_timer(float(a.get("kodbekle", "4"))).timeout
	# Dünya hâlâ kuruluyorsa bekle: ağ sayısı 3 sn değişmesin (en çok 60 sn)
	var once := -1
	for k in 20:
		var n := get_tree().root.find_children("*", "MeshInstance3D", true, false).size()
		if n == once and n > 40:
			break
		once = n
		await get_tree().create_timer(3.0).timeout
	dok(String(a.get("out", "D:/oyun_gecici/cakisan")), String(a.get("bolum", "3")))
	get_tree().quit()


static func _kisi_mi(n: Node) -> bool:
	return n is Person or n is Soldier or n is Player or n is Skeleton3D


static func dok(yol: String, ad: String) -> void:
	DirAccess.make_dir_recursive_absolute(yol)
	var f := FileAccess.open(yol.path_join("cy_%s.bin" % ad), FileAccess.WRITE)
	var kayit: Array = []
	var atlanan := 0
	var st: Array = [(Engine.get_main_loop() as SceneTree).root]
	while st.size() > 0:
		var n: Node = st.pop_back()
		if _kisi_mi(n) or n is CanvasItem or n is CanvasLayer:
			continue
		if n is Node3D and not (n as Node3D).visible:
			continue
		st.append_array(n.get_children())
		if not n is MeshInstance3D or n is GPUParticles3D:
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var ar := mi.mesh.surface_get_arrays(s)
			if ar.size() == 0 or ar[Mesh.ARRAY_VERTEX] == null:
				continue
			var v: PackedVector3Array = xf * (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			if v.size() == 0 or v.size() > EN_COK:
				atlanan += 1
				continue
			var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var c: PackedColorArray = ar[Mesh.ARRAY_COLOR] if ar[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var m := mi.get_active_material(s)
			var k := {"yol": _yol(mi), "nv": v.size(), "ni": ix.size(), "nc": c.size(), "ters": xf.basis.determinant() < 0.0, "vb": mi.visibility_range_begin, "ve": mi.visibility_range_end,
				"mat": 0, "renk": [1, 1, 1], "cift": false, "saydam": false, "golge": "", "once": 0}
			if m:
				k["mat"] = m.get_instance_id()
				k["once"] = m.render_priority
			if m is BaseMaterial3D:
				var b := m as BaseMaterial3D
				k["renk"] = [b.albedo_color.r, b.albedo_color.g, b.albedo_color.b]
				k["cift"] = b.cull_mode == BaseMaterial3D.CULL_DISABLED
				k["saydam"] = b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
				if b.no_depth_test:
					continue
			elif m is ShaderMaterial and (m as ShaderMaterial).shader:
				var kod := (m as ShaderMaterial).shader.code
				k["golge"] = (m as ShaderMaterial).shader.resource_path.get_file()
				k["cift"] = kod.contains("cull_disabled")
				k["saydam"] = kod.contains("ALPHA =") or kod.contains("blend_")
			f.store_buffer(v.to_byte_array())
			f.store_buffer(ix.to_byte_array())
			f.store_buffer(c.to_byte_array())
			kayit.append(k)
	f.close()
	var j := FileAccess.open(yol.path_join("cy_%s.json" % ad), FileAccess.WRITE)
	var pl: Node = (Engine.get_main_loop() as SceneTree).root.find_children("*", "Player", true, false).pop_front()
	var oy: Vector3 = (pl as Node3D).global_position if pl else Vector3.ZERO
	j.store_string(JSON.stringify({"oyuncu": [oy.x, oy.y, oy.z], "kayit": kayit}))
	j.close()
	print("CAKISAN %s yuzey=%d atlanan=%d" % [ad, kayit.size(), atlanan])


static func _yol(n: Node) -> String:
	var s := ""
	var q: Node = n
	for k in 6:
		if q == null or q is Window:
			break
		var sc: Script = q.get_script()
		s += (" < " if k else "") + String(q.name) + ("[" + sc.resource_path.get_file() + "]" if sc else "")
		q = q.get_parent()
	return s
