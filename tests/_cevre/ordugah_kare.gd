extends Node
## ordugah_kare.tscn -- out=<dizin> : ordugâhın sekiz hüküm karesi (F1). Bir koşu bir bölümü kurar, arayüzü gizler, kareleri çeker.
## Ortam: BOLUM=6 (giris, mutfak, mutfak_yan, top, otag) | 10b (dokum, akis) | 11 (gece) | 4 (esir) | 8y (siper) · YALNIZ=mutfak,top
## Göz 1,62 m, fov 72, 1600×900. `EK` yalnız adıyla istenince çekilir (kendi denetimim). Kamera ayağı yerin üstünde: y göreli.
const KARE := {
	"6": {
		"giris": [Vector3(0, 1.62, 4), Vector3(0, 1.7, -20)],
		"mutfak": [Vector3(-13, 1.62, -5.8), Vector3(-13, 0.9, -11)],
		"mutfak_yan": [Vector3(-10.8, 1.62, -15), Vector3(-11.5, 1.2, -8)],
		"top": [Vector3(5.4, 1.62, -16), Vector3(2.6, 1.1, -21.5)],
		"otag": [Vector3(0.6, 1.62, -34), Vector3(0, 5, -62)],
	},
	"10b": {
		"dokum": [Vector3(9.8, 1.62, -22.7), Vector3(14, 0.9, -28)],
		"akis": [Vector3(9.8, 1.62, -22.7), Vector3(13, 0.9, -25.1)],
	},
	"11": {"gece": [Vector3(-3.6, 1.62, -40.8), Vector3(-4.8, 0.6, -48)]},
	"4": {"esir": [Vector3(-3.7, 1.62, -3.4), Vector3(0, 1.4, 6)]},
	"8y": {"siper": [Vector3(1.5, 1.62, 131), Vector3(0, 1.3, 146)]},
}
const EK := {
	"6": {
		"pazar": [Vector3(0, 1.62, 11.0), Vector3(0, 1.0, 17.0)],
		"pazar_yan": [Vector3(-10.5, 1.62, 13.5), Vector3(0, 1.0, 17.0)],
		"meydan_bati": [Vector3(2, 1.62, 6), Vector3(-14, 1.2, -4)],
		"meydan_dogu": [Vector3(-2, 1.62, 6), Vector3(14, 1.2, -6)],
		"tercuman": [Vector3(9.5, 1.62, -2.5), Vector3(13, 1.0, -9)],
		"dokumhane6": [Vector3(0.5, 1.62, -12.5), Vector3(-6, 1.2, -20)],
		"kus": [Vector3(0, 30, 14), Vector3(0, 0, -14)],
	},
	"10b": {
		"ocak": [Vector3(11.6, 1.62, -24.4), Vector3(13, 0.9, -27.7)],
		"dokum_yan": [Vector3(16.6, 1.62, -23.6), Vector3(12.4, 0.8, -27.0)],
		"kalip": [Vector3(12.0, 1.62, -23.6), Vector3(13.2, 0.6, -25.2)],
		"kus10b": [Vector3(9, 12, -17), Vector3(13, 0, -27)],
		"arka": [Vector3(13.4, 1.62, -31.5), Vector3(12.6, 0.9, -26)],
	},
	"11": {"gece_meydan": [Vector3(2, 1.62, 2), Vector3(-6, 1.4, -14)], "gece_otag": [Vector3(0.6, 1.62, -34), Vector3(0, 5, -62)]},
	"4": {"esir_geri": [Vector3(0, 1.62, 4.6), Vector3(-2, 1.0, -8)], "esir_pazar": [Vector3(3.5, 1.62, -1.5), Vector3(8, 1.0, -6)]},
	"8y": {"siper_yakin": [Vector3(-5, 1.62, 139), Vector3(3, 1.0, 145.5)], "siper_hat": [Vector3(0, 1.62, 112), Vector3(-6, 1.2, 130)]},
}

var _b: Node3D


func _ready() -> void:
	var out := "user://ordugah_kare"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	seed(1453)
	var bolum := OS.get_environment("BOLUM") if OS.has_environment("BOLUM") else "6"
	var yalniz := OS.get_environment("YALNIZ")
	var liste: Array = Array(yalniz.split(",")) if yalniz != "" else (KARE[bolum] as Dictionary).keys()
	var t0 := Time.get_ticks_msec()
	_b = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate()
	add_child(_b)
	print("KUR ", bolum, " ", (Time.get_ticks_msec() - t0) / 1000.0, " sn")
	get_viewport().disable_3d = true          # ısınma kareleri çizilmez (yazılım çizicisi)
	for i in int(OS.get_environment("ISIN")) if OS.has_environment("ISIN") else 40:
		await get_tree().process_frame
	if OS.get_environment("GOLGE0") == "1":      # gölge geçişinin payı
		for l in _b.find_children("*", "Light3D", true, false):
			(l as Light3D).shadow_enabled = false
	else:
		for l in _b.find_children("*", "Light3D", true, false):
			if (l as Light3D).shadow_enabled:
				print("GOLGELI ", _b.get_path_to(l), " ", l.get("directional_shadow_mode"), " ", l.get("directional_shadow_max_distance"), " ", l.get("omni_range"))
	if OS.has_environment("NOKTA"):      # NOKTA="x,z,r;…": o noktadaki küçük düğümler (kusurun sahibi)
		for q in OS.get_environment("NOKTA").split(";"):
			_nokta(q.split_floats(","))
		get_tree().quit()
		return
	if _b.player != null:
		_b.player.visible = false
		_b.player.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 72.0
	cam.far = 4000.0
	add_child(cam)
	for k: String in liste:
		var v: Array = (KARE[bolum] as Dictionary).get(k, (EK[bolum] as Dictionary).get(k, []))
		if v.is_empty():
			continue
		if k in ["akis", "kalip"]:
			_akis_kur()
		get_viewport().disable_3d = false
		var ty := Vector3(0, _b._gy(v[0].x, v[0].z), 0) if _b.has_method("_gy") else Vector3.ZERO      # 8y: arazi eğimli
		cam.global_position = v[0] + ty
		cam.look_at(v[1] + ty)
		for i in int(OS.get_environment("BEKLE")) if OS.has_environment("BEKLE") else 8:
			for c in _b.find_children("*", "CanvasLayer", true, false) + get_tree().root.find_children("*", "CanvasLayer", false, false):
				(c as CanvasLayer).visible = false
			cam.make_current()
			await get_tree().process_frame
		if OS.has_environment("DOKUM"):
			_dokum(cam, k)
		if DisplayServer.get_name() == "headless":      # yalnız döküm: resim yok
			continue
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.93)
		if OS.has_environment("BAK"):
			for r in OS.get_environment("BAK").split(";"):
				print("BAK ", k, " ", r)
				_bak(cam, r.split_floats(","))
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " ", (Time.get_ticks_msec() - t0) / 1000.0, " sn")
	get_tree().quit()


## 10b: Urban potayı orta kalıba döküyor (chapter10b._run_shots'un kurduğu an)
func _akis_kur() -> void:
	if _b.has_meta("akis"):
		return
	_b.set_meta("akis", true)
	if _b.has_method("kare_akis"):
		_b.kare_akis()
		return
	_b._molds[0].visible = true
	_b._molds[1].visible = true
	_b._molds[0].position.y = 0.868
	_b._molds[1].position.y = 0.75
	_b._pota_x = _b._molds[1].global_position.x - _b.FOUNDRY.x + _b.POTA_DUDAK.rotated(Vector3.BACK, -_b.POTA_EGIM).x
	_b.urban.look_target = null
	_b.urban.set_meta("geri_yuru", true)
	_b._pota_yol(1.0)
	_b._pota_egim(_b.POTA_EGIM)
	_b._pota_koy(_b.FOUNDRY.y + _b.POTA_Y + 0.03)
	load("res://scripts/level/stage.gd").grip_hold(_b.urban, _b._crucible, [Vector3(-0.2, 0, _b.POTA_KOL), Vector3(0.2, 0, _b.POTA_KOL)], 60.0, 0.1, {"eksen": Vector3.RIGHT, "r": 0.018})
	_b._akis(_b._molds[1].global_position)
	if _b._molds[0].material_override is ShaderMaterial:
		_b._molds[0].material_override.set_shader_parameter("soguk", 0.8)      # ilk kalıp az önce döküldü


## DOKUM=<n> : kareye giren düğümlerin üçgen dökümü (ekransız da çalışır; gölge geçişi ayrıca eklenir)
func _dokum(cam: Camera3D, k: String) -> void:
	var pl := cam.get_frustum()
	var l: Array = []
	var top := 0
	var say := 0
	for n in _b.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g is Label3D:
			continue
		var kt := g.global_transform * (g.custom_aabb if g.custom_aabb.has_volume() else g.get_aabb())
		var xs: Array = g.get_meta("xforms", g.get_meta("olc_xf", []))      # başsız sunucu çoklu ağın kutusunu vermez
		if g is MultiMeshInstance3D and not xs.is_empty() and (g as MultiMeshInstance3D).multimesh.mesh != null:
			var mk := (g as MultiMeshInstance3D).multimesh.mesh.get_aabb()
			kt = g.global_transform * ((xs[0] as Transform3D) * mk)
			for x: Transform3D in xs:
				kt = kt.merge(g.global_transform * (x * mk))
		var uz := cam.global_position.distance_to(kt.get_center())
		if (g.visibility_range_end > 0.0 and uz > g.visibility_range_end) or uz < g.visibility_range_begin:
			continue
		var ic := true
		for p: Plane in pl:
			var enc := INF
			for i in 8:
				enc = minf(enc, p.distance_to(kt.get_endpoint(i)))
			if enc > 0.0:
				ic = false
				break
		if not ic:
			continue
		var m: Mesh = null
		var kac := 1
		if g is MeshInstance3D:
			m = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			var mm := (g as MultiMeshInstance3D).multimesh
			m = mm.mesh
			kac = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		if m == null or kac == 0:
			continue
		var u := 0
		var gecis := 1
		for i in m.get_surface_count():
			var ix: int = (m as ArrayMesh).surface_get_array_index_len(i) if m is ArrayMesh else 0
			var gec := 0      # malzeme zinciri: dış hat gibi ek geçişler de çizilir
			var mt: Material = g.material_override
			if mt == null and g is MeshInstance3D and (g as MeshInstance3D).get_surface_override_material_count() > i:
				mt = (g as MeshInstance3D).get_surface_override_material(i)
			if mt == null:
				mt = m.surface_get_material(i)
			while mt != null and gec < 5:
				gec += 1
				mt = mt.next_pass
			gecis = maxi(gecis, gec)
			u += (ix if ix > 0 else ((m as ArrayMesh).surface_get_array_len(i) if m is ArrayMesh else (m.get_faces().size()))) / 3 * maxi(1, gec)
		top += u * kac
		say += 1
		l.append([u * kac, u, kac, "G" if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and uz < 80.0 else "-", snappedf(uz, 0.1), String(_b.get_path_to(g)).right(70),
			"%s u%d gecis%d %s" % [str(g.get_meta("gmodel", m.get_meta("gderi", m.resource_name if m.resource_name != "" else String(g.name) if not String(g.name).begins_with("@") else "?"))).left(34), u, gecis, m.get_aabb().size.snappedf(0.1)]])
	var tur := {}      # ağ türüne göre toplam: [üçgen, örnek, düğüm, en yakın, en uzak]
	for q: Array in l:
		var ad: String = q[6]
		if not tur.has(ad):
			tur[ad] = [0, 0, 0, 1e9, 0.0]
		var w: Array = tur[ad]
		w[0] += q[0]
		w[1] += q[2]
		w[2] += 1
		w[3] = minf(w[3], q[4])
		w[4] = maxf(w[4], q[4])
	var ta: Array = tur.keys()
	ta.sort_custom(func(a: String, b: String) -> bool: return tur[a][0] > tur[b][0])
	print("TUR ucgen, ornek, dugum, yakin, uzak")
	for i in mini(45, ta.size()):
		print("  [T ", ta[i], " ", tur[ta[i]], "]")
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("DOKUM ", k, " dugum=", say, " ucgen=", top)
	for i in mini(int(OS.get_environment("DOKUM")), l.size()):
		print("  ", l[i])


func _nokta(r: PackedFloat64Array) -> void:
	print("NOKTA ", r)
	for n in _b.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var m: Mesh = null
		var xs: Array = [Transform3D()]
		if g is MeshInstance3D:
			m = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			m = (g as MultiMeshInstance3D).multimesh.mesh
			xs = g.get_meta("xforms", g.get_meta("olc_xf", []))
		if m == null:
			continue
		var k := m.get_aabb()
		for x: Transform3D in xs:
			var t := g.global_transform * x
			if g is MeshInstance3D and k.size.length() * t.basis.x.length() >= 6.0 and k.size.length() < 200.0:      # birleşik ağ: köşesi oraya düşüyor mu
				var say := 0
				var ust := -9.0
				for v in m.get_faces():
					var w: Vector3 = t * v
					if Vector2(w.x - r[0], w.z - r[1]).length() < r[2] and w.y < 1.5:
						say += 1
						ust = maxf(ust, w.y)
				if say > 0:
					print("  [", _b.get_path_to(g), " BIRLESIK kose=", say, " ust=", snappedf(ust, 0.01), " boy ", k.size.snappedf(0.1), " gor=", g.is_visible_in_tree(), "]")
			var c := t * k.get_center()
			if Vector2(c.x - r[0], c.z - r[1]).length() < r[2] and k.size.length() * t.basis.x.length() < 6.0:
				print("  [", _b.get_path_to(g), " ", c.snappedf(0.01), " boy ", (k.size * t.basis.get_scale()).snappedf(0.01), " gor=", g.is_visible_in_tree(), " ", m.resource_path.get_file(), " ", m.resource_name, "]")


## BAK=x0,y0,x1,y1[,en çok uzaklık] : kare içindeki bölgeye düşen düğümler (kusurun sahibi kim?)
func _bak(cam: Camera3D, r: PackedFloat64Array) -> void:
	var kutu := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
	var uz := r[4] if r.size() > 4 else 200.0
	for n in _b.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var yer: Array = []
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			var mm := (g as MultiMeshInstance3D).multimesh
			var c := mm.mesh.get_aabb().get_center() if mm.mesh != null else Vector3.ZERO
			for i in mm.instance_count:
				yer.append(g.global_transform * (mm.get_instance_transform(i) * c))
		else:
			yer.append(g.global_transform * g.get_aabb().get_center())
		var say := 0
		var en := 1e9
		for p: Vector3 in yer:
			if not cam.is_position_behind(p) and kutu.has_point(cam.unproject_position(p)) and cam.global_position.distance_to(p) < uz:
				say += 1
				en = minf(en, cam.global_position.distance_to(p))
		if say > 0:
			var m: Mesh = null
			if g is MeshInstance3D:
				m = (g as MeshInstance3D).mesh
			elif g is MultiMeshInstance3D:
				m = (g as MultiMeshInstance3D).multimesh.mesh
			print("BAK %6.1f m x%d %s %s %s" % [en, say, g.get_class(), _b.get_path_to(g), m.get_aabb().size if m != null else Vector3.ZERO])
