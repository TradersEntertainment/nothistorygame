extends Node3D
## W20 FX-E (3. tur) TAŞIYARAK YÜRÜYEN KİŞİ: oyundaki gibi yürürken 12 ardışık kare (15 fps), her karede bütün açılar ve ölçü.
## Kişi, oyunun yolundan taşır (Person.carry ya da Rig.hold_item + Chapter3.tepsi_model). TASI satırları: yükün arkası ile
## gövde derisinin önü arası (aralik; + boşluk), iki kolun dirsek bükülmesi ve üst kol açısı, elin yüke göre yeri, gövde
## eğimi; tepside el/yen köşelerinin tepsi yüzeyinin üstüne çıkışı (ust_n, ust_cm).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x480 --fixed-fps 60 res://tests/_fxe/tasi_kare.tscn --
##   kareler=<dizin> kim=biz_erkek yuk=barrel [hiz=1.4] [acilar=yan,on34,tam34] [ek=sonra] [n=12] [isin=90]

const Deri := preload("res://tests/_fxe/deri.gd")
const Ch3 := preload("res://scripts/chapter3.gd")

var _kam: Camera3D
var _s: Node3D
var _hiz := 1.4
var _tray: Node3D
var _yuru := false
var _aday: Resource


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _process(dt: float) -> void:
	if _yuru and _s:
		_s.position += _s.global_basis.z * _hiz * dt


func _ready() -> void:
	# MODEL_ADAY=<ad>=<sahne.scn>: bolum_kare.gd ile aynı (kadro modelinin adayı, assets'e dokunmadan)
	if OS.has_environment("MODEL_ADAY"):
		var md := OS.get_environment("MODEL_ADAY").split("=")
		_aday = ResourceLoader.load(md[1], "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
		_aday.take_over_path("res://assets/models/g/kadro/%s.glb" % md[0])
		load("res://scripts/npc/g_deri.gd")._glb_md5[md[0]] = "aday-" + md[1].get_file() + FileAccess.get_md5(md[1])
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/tasi_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	var ek := _arg("ek", "sonra")
	var acilar := _arg("acilar", "yan,on34,tam34").split(",", false)
	var yuk := _arg("yuk", "barrel")
	_hiz = float(_arg("hiz", "1.4"))
	for kim in _arg("kim", "biz_erkek").split(",", false):
		await _kisi(kim, yuk, dir, ek, acilar)
	get_tree().quit()


func _kisi(kim: String, yuk: String, dir: String, ek: String, acilar: PackedStringArray) -> void:
	if kim == "hikmet":
		_s = Hikmet.new()
	else:
		_s = Person.new({"coat": Color("3a4a3a"), "robe": Color("3a4a3a"), "hat": "turban", "beard": true, "skin": Color("d9a07a")})
		_s.set_meta("spk" if kim.begins_with("SPK_") else ("gderi_model" if ResourceLoader.exists("res://assets/models/g/kadro/%s.glb" % kim) else "gderi_tip"), kim)
		_s.set_meta("no_chat", true)
	add_child(_s)
	if _kam == null:
		_kam = Camera3D.new()
		_kam.fov = 34.0
		add_child(_kam)
		_kam.current = true
	_kamera("yan")
	for i in 8:
		await get_tree().process_frame
	if yuk == "tepsi":
		_tray = Node3D.new()
		add_child(_tray)
		_tray.add_child(Ch3.tepsi_model())
		for i in 2:
			var b: Node3D = preload("res://tests/_fxe/tepsi_kare.gd").bardak()
			_tray.add_child(b)
			b.position = Vector3(-0.07 + i * 0.14, 0.003, 0)
		if Ch3.FX3E_TEPSI:
			_tray.set_meta("iki_el_tepsi", Ch3.TEPSI_R * 1.05)
		_s.rig.hold_item(_tray, false, false)
	elif yuk != "bos":
		_s.carry(yuk)
	_yuru = _hiz > 0.0
	get_viewport().disable_3d = true      # çekim dışı karelerde 3B çizilmez (iskelet işleri frame_pre_draw'da sürer)
	for i in int(_arg("isin", "90")):
		await get_tree().process_frame
	var n := int(_arg("n", "12"))
	for k in n:
		for i in (0 if _arg("tek", "") != "" and k > 0 else 4):
			await get_tree().process_frame
		_olc(kim, yuk, k)
		if _arg("tek", "") != "" and DisplayServer.get_name() != "headless":
			# tek=<açı>: duraklatmadan, o karede ÇİZİLEN hâl (duraklatılan çekim bir kare geç gönderilen dönüşümleri gizler)
			get_viewport().disable_3d = false
			_kamera(_arg("tek"))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dir.path_join("%s_%s_%s_tek_%02d.jpg" % [ek, kim.to_lower(), yuk, k]), 0.9)
		elif DisplayServer.get_name() != "headless":
			get_tree().paused = true
			get_viewport().disable_3d = false
			for aci in acilar:
				_kamera(aci)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(dir.path_join("%s_%s_%s_%s_%02d.jpg" % [ek, kim.to_lower(), yuk, aci, k]), 0.9)
			get_viewport().disable_3d = true
			get_tree().paused = false
	get_viewport().disable_3d = false
	_yuru = false
	_s.queue_free()
	await get_tree().process_frame


func _kamera(aci: String) -> void:
	var p := _s.global_position
	var ileri := _s.global_basis.z
	var sag := -_s.global_basis.x
	var goz := p + sag * 1.9 + ileri * 0.35 + Vector3(0, 1.35, 0)
	var bak := p + ileri * 0.25 + Vector3(0, 1.15, 0)
	match aci:
		"sol":
			goz = p - sag * 1.9 + ileri * 0.35 + Vector3(0, 1.35, 0)
		"on34":
			goz = p + ileri * 1.7 + sag * 0.95 + Vector3(0, 1.5, 0)
		"on":
			goz = p + ileri * 2.1 + Vector3(0, 1.45, 0)
		"ust":
			goz = p + ileri * 1.1 + sag * 0.5 + Vector3(0, 2.2, 0)
			bak = p + ileri * 0.35 + Vector3(0, 1.0, 0)
		"tam34":
			goz = p + ileri * 2.6 + sag * 1.7 + Vector3(0, 1.2, 0)
			bak = p + ileri * 0.15 + Vector3(0, 0.85, 0)
		"arka":
			goz = p + sag * 1.7 - ileri * 1.5 + Vector3(0, 1.4, 0)
			bak = p + Vector3(0, 1.05, 0)
		"tamyan":
			goz = p + sag * 3.3 + ileri * 0.2 + Vector3(0, 1.0, 0)
			bak = p + ileri * 0.15 + Vector3(0, 0.85, 0)
	_kam.global_position = goz
	_kam.look_at(bak, Vector3.UP)


func _olc(kim: String, yuk: String, k: int) -> void:
	var g = _s.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("TASI kim=%s k=%d model yok" % [kim, k])
		return
	var ileri := _s.global_basis.z.normalized()
	var yan := _s.global_basis.x.normalized()
	var hip := Deri.kemik(g, "Hip")
	var boyun := Deri.kemik(g, "Head")
	var egim := rad_to_deg(atan2((boyun - hip).dot(ileri), (boyun - hip).y))
	var kl: Array = Deri.kol_aci(g, "l")
	var kr: Array = Deri.kol_aci(g, "r")
	var s := "TASI kim=%s yuk=%s k=%d govde=%.0f dirsek_l=%.0f dirsek_r=%.0f ust_l=%.0f ust_r=%.0f on_l=%.0f on_r=%.0f" % [kim, yuk, k, egim, kl[0], kr[0], kl[1], kr[1], kl[2], kr[2]]
	var c: Node3D = _tray if yuk == "tepsi" else (_s.get("_carried") as Node3D)
	if c != null and is_instance_valid(c):
		var ab := AABB()
		var ilk := true
		for m in c.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			for i in 8:
				var q: Vector3 = _s.global_transform.affine_inverse() * (mi.global_transform * mi.get_aabb().get_endpoint(i))
				ab = AABB(q, Vector3.ZERO) if ilk else ab.expand(q)
				ilk = false
		if yuk != "tepsi":
			var gv: Array = Deri.koseler(g, func(ad: String) -> bool: return ad.contains("Spine") or ad.contains("Waist") or ad.contains("Clavicle") or ad.contains("Hip") or ad.contains("Pelvis"))
			var on := -INF
			for q: Vector3 in gv[0]:
				var l: Vector3 = _s.global_transform.affine_inverse() * q
				if absf(l.x) < 0.1 and l.y > ab.position.y + 0.03 and l.y < ab.end.y - 0.03:
					on = maxf(on, l.z)
			s += " aralik=%.3f yuk_z=%.3f..%.3f y=%.2f..%.2f x=%.2f..%.2f" % [ab.position.z - on, ab.position.z, ab.end.z, ab.position.y, ab.end.y, ab.position.x, ab.end.x]
			# Bant bant (4 cm) boşluk: yükün kendi ağının arkası ile gövdenin önü (|x| < 0,1)
			var ya := {}
			var gz := {}
			for m in c.find_children("*", "MeshInstance3D", true, false):
				for si in (m as MeshInstance3D).mesh.get_surface_count():
					for v: Vector3 in (m as MeshInstance3D).mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
						var l: Vector3 = _s.global_transform.affine_inverse() * ((m as MeshInstance3D).global_transform * v)
						if absf(l.x) < 0.1:
							ya[int(l.y / 0.04)] = minf(ya.get(int(l.y / 0.04), INF), l.z)
			for q: Vector3 in Deri.koseler(g, func(ad: String) -> bool: return not (ad.contains("arm") or ad.contains("Hand") or ad.contains("Finger") or ad.contains("Thumb") or ad.contains("Index") or ad.contains("Middle") or ad.contains("Ring") or ad.contains("Pinky")))[0]:
				var l: Vector3 = _s.global_transform.affine_inverse() * q
				if absf(l.x) < 0.1:
					gz[int(l.y / 0.04)] = maxf(gz.get(int(l.y / 0.04), -INF), l.z)
			var bl := ya.keys()
			bl.sort()
			s += " bant=["
			for b: int in bl:
				s += "%.2f:%s " % [b * 0.04, "%.3f" % (float(ya[b]) - float(gz[b])) if gz.has(b) else "-"]
			s += "]"
			for y in ["l", "r"]:
				var av: Array = g.avuc(y)
				var pl: Vector3 = _s.global_transform.affine_inverse() * (((av[0] as Vector3) + (av[1] as Vector3)) * 0.5)
				s += " avuc_%s=(%.2f,%.2f,%.2f)" % [y, pl.x, pl.y, pl.z]
		else:
			s += _tepsi_olc(g)
	print(s)


## El ve yen (ön kol, el, parmak) derisinin tepsi yüzeyinin (tabanın üstünün) üstüne, tepsinin kenarı içinde çıkışı
func _tepsi_olc(g) -> String:
	return Ch3TepsiOlc.olc(g, _tray, Ch3.TEPSI_R * 1.05)


class Ch3TepsiOlc:
	static func olc(g, tray: Node3D, R: float) -> String:
		var inv := tray.global_transform.affine_inverse()
		var s := " tepsi_egim=%.1f" % rad_to_deg(tray.global_basis.y.normalized().angle_to(Vector3.UP))
		for y in ["l", "r"]:
			var d: Array = Deri.koseler(g, func(ad: String) -> bool: return Deri.onkol(ad, y))
			var n := 0
			var en := -1.0
			var el_en := -1.0
			var alt := 1.0
			for i in (d[0] as PackedVector3Array).size():
				var l: Vector3 = inv * (d[0][i] as Vector3)
				var r := Vector2(l.x, l.z).length()
				if r > R - 0.012:
					continue
				alt = minf(alt, l.y)
				if l.y > 0.002 and l.y < 0.25:
					n += 1
					en = maxf(en, l.y)
			s += " ust_n_%s=%d ust_cm_%s=%.1f" % [y, n, y, en * 100.0 if n > 0 else 0.0]
		return s
