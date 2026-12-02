extends Node3D
## Ev stüdyosu (G29 ev3 üretimi): şehrin prosedürel evini (IstEvler.mesh v, tip, lod 0) 3/4 önden çeker; Tripo'ya
## "aynı biçim, gerçekçi" girdi resmi olur. Ayrıca sınıf bilgisini (ölçü, plan alanları, AABB) basar.
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 1024x1024 res://tests/_model/ev_kare.tscn --
##   liste=<dosya: v<TAB>tip satırları> kareler=<dizin>


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _ready() -> void:
	GameState.autotest = true
	IstSehir.v2 = _arg("v2", "1") == "1"      # şehirdeki gibi (v2'de saçak üstüne pencere kurulmaz)
	var dir := _arg("kareler", "/root/is/ev3/kare")
	DirAccess.make_dir_recursive_absolute(dir)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.86, 0.87, 0.88)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.86, 0.9)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	await get_tree().process_frame
	e.glow_enabled = false
	e.fog_enabled = false
	e.adjustment_enabled = false
	e.ssil_enabled = false
	e.tonemap_exposure = 1.0
	var gunes := DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-42, -30, 0)
	gunes.light_energy = 1.15
	gunes.shadow_enabled = true
	add_child(gunes)
	var dolgu := DirectionalLight3D.new()
	dolgu.rotation_degrees = Vector3(-25, 150, 0)
	dolgu.light_energy = 0.4
	add_child(dolgu)
	var kam := Camera3D.new()
	kam.fov = 30.0
	add_child(kam)
	kam.current = true
	var satirlar := FileAccess.get_file_as_string(_arg("liste")).split("\n", false)
	if _arg("yalniz_sinif") == "1":
		for s in satirlar:
			var q := s.split("\t")
			if q.size() < 2:
				continue
			var vv := int(q[0])
			var dd := IstEvler.dims(vv)
			var pp := IstEvler.plan(dd.x, dd.z, dd.y, IstEvler._tohum(vv, q[1]), q[1])
			print("EVSINIF %d\t%s\t%.1f\t%.2f\t%.1f\t%.2f\t%s\t%s\t%s\t%s\t%d" % [vv, q[1], dd.x, dd.y, dd.z, float(pp["over"]), pp["cati"],
				pp["merdiven"], pp["sundurma"], pp["baca"], int(pp["bicim"])])
		get_tree().quit()
		return
	for s in satirlar:
		var p := s.split("\t")
		if p.size() < 2:
			continue
		var v := int(p[0])
		var tip := p[1]
		var mi := MeshInstance3D.new()
		mi.mesh = IstEvler.mesh(v, tip, 0)
		add_child(mi)
		var ab: AABB = mi.get_aabb()
		var d := IstEvler.dims(v)
		var pl := IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)
		var merkez := ab.get_center()
		var r := ab.size.length() * 0.5
		var uzak := r / tan(deg_to_rad(kam.fov * 0.5)) * 1.12
		var i := 0
		for yon in [Vector3(-0.62, 0.42, 1.0), Vector3(0.62, 0.42, 1.0)]:
			kam.look_at_from_position(merkez + yon.normalized() * uzak, merkez, Vector3.UP)
			for k in 3:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/ev_%d_%s_%d.png" % [dir, v, tip.replace("~", "-"), i])
			i += 1
		if p.size() >= 3 and p[2] != "":
			# Kıyas: oturtulmuş model aynı yerde (ölçek 1), aynı açılardan; prosedürel gizli
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(p[2], st) == OK:
				var mn: Node3D = doc.generate_scene(st)
				add_child(mn)
				mi.visible = false
				var j := 0
				for yon in [Vector3(-0.62, 0.42, 1.0), Vector3(0.62, 0.42, 1.0), Vector3(0.0, 0.12, 1.0), Vector3(0.9, 0.5, -1.0)]:
					kam.look_at_from_position(merkez + yon.normalized() * uzak, merkez, Vector3.UP)
					for k in 3:
						await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png("%s/ev_%d_%s_m%d.png" % [dir, v, tip.replace("~", "-"), j])
					mi.visible = true
					mn.visible = false
					for k in 3:
						await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png("%s/ev_%d_%s_p%d.png" % [dir, v, tip.replace("~", "-"), j])
					mi.visible = false
					mn.visible = true
					j += 1
				mn.queue_free()
		print("EVKARE v=%d tip=%s L=%.2f H=%.2f D=%.2f over=%.2f cati=%s sundurma=%s merdiven=%s baca=%s bicim=%d aabb=%s" % [
			v, tip, d.x, d.y, d.z, float(pl["over"]), pl["cati"], pl["sundurma"], pl["merdiven"], pl["baca"], int(pl["bicim"]), ab])
		mi.queue_free()
		await get_tree().process_frame
	print("EVKARE BITTI")
	get_tree().quit()
