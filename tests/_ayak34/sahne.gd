extends Node3D
## G34 görsel kapı: tek kişi × tek durum, iki kamera yan yana (sol: ayağa yakın, alçak, yandan; sağ: oyun kamerası,
## omuz üstü uzaktan). Sol görüntüde tanı işareti: GDeri modelinin ayağı zemine temas ettiği anda tabanın altına küçük
## bir işaret konur; ayak yerde kaldıkça durur, kalkınca hemen silinir (ayak kayarsa işaretten ayrılır). Kare dizisi --g34-kare=<dizin> ile (12'li şeritler
## için tests/_ayak34/serit.py), video Godot --write-movie ile.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x600 \
##     --write-movie x.avi --fixed-fps 30 res://tests/_ayak34/sahne.tscn -- --g34=<durum>:<kisi> [--g34-kare=<dizin>]
## Durumlar: kalkis (yürü-dur-yürü), donus (yerinde 180° dönüş), yavas (0,2 m/sn yaklaşma), konus (konuşarak yürüme),
##   tasi (eşya taşıyarak yürüme), egim (15° yokuş), merdiven (basamak), engebe (taşlı toprak)
## Kişiler: nihat (Nihat2), fatih, asker (yeniçeri)

var durum := "kalkis"
var kim := "nihat"
var kare_dir := ""
var cam_y: Camera3D
var cam_o: Camera3D
var cam_k: Camera3D      # kök görüntünün kamerası (oyun kamerası gibi): GDeri seyreltmesi, ışın sınırı ve denetim bunu okur
var kisi: Node3D
var _isaret: Array = [null, null]
var _temas := [false, false]
var _kare := 0
var _t := 0.0
var _sure := 7.0
## G34b (EGIKOLC=1): her karede modelin gövde eğikliği (kalça→boyun, dünyada dikeyden ileri, derece), baş ve kalça yüksekliği
var _egik_olc := OS.get_environment("EGIKOLC") == "1"
## G34b (GOVDEKAM=1): sol kamera bütün gövdeyi yandan gösterir (Fatih'in duruşu/eğikliği için)
var _govde_kam := OS.get_environment("GOVDEKAM") == "1"
## G34c (OLCU34C=1): merdiven/dönüş ölçüsü (tests/_ayak34c/olcu.gd) her karede
var _olcu34c := OS.get_environment("OLCU34C") == "1"
var _olcu = null
## G34c (KAMSAG=1): yakın kamera kişinin sağından
var _kam_sag := OS.get_environment("KAMSAG") == "1"
## G34c HIZ (hiz durumu): --g34-hiz=<m/sn> ile düz yolda kararlı yürüyüş
var _hiz := 1.0
## G34d (TABAN34D=1): ağ tabanından temas başına kayma (tests/_ayak34d/taban_kayma.gd)
var _taban34d := OS.get_environment("TABAN34D") == "1"
var _tk = null


func _ready() -> void:
	GameState.autotest = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--g34="):
			var p := a.trim_prefix("--g34=").split(":")
			durum = p[0]
			if p.size() > 1:
				kim = p[1]
		elif a.begins_with("--g34-hiz="):
			_hiz = float(a.trim_prefix("--g34-hiz="))
		elif a.begins_with("--g34-kare="):
			kare_dir = a.trim_prefix("--g34-kare=")
	if kare_dir != "":
		DirAccess.make_dir_recursive_absolute(kare_dir)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fb8d0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.5, 0.55)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.8
	add_child(sun)
	_zemin()
	cam_k = Camera3D.new()
	add_child(cam_k)
	cam_k.current = true
	# İki görüntü yan yana (aynı dünya)
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 4)
	add_child(hb)
	for i in 2:
		var svc := SubViewportContainer.new()
		svc.stretch = true
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(svc)
		var sv := SubViewport.new()
		sv.world_3d = get_world_3d()
		sv.msaa_3d = Viewport.MSAA_4X
		svc.add_child(sv)
		var c := Camera3D.new()
		c.fov = 40.0 if i == 0 else 55.0
		sv.add_child(c)
		c.current = true
		if i == 0:
			cam_y = c
		else:
			cam_o = c
	var lb := Label.new()
	lb.text = "%s · %s   (sol: ayağa yakın, işaret = temas anı; sağ: oyun kamerası)" % [durum, kim]
	lb.position = Vector2(8, 4)
	lb.add_theme_color_override("font_color", Color.BLACK)
	add_child(lb)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_kur()
	_senaryo()


func _process(delta: float) -> void:
	_t += delta
	if kisi == null or not is_instance_valid(kisi):
		return
	var p := kisi.global_position
	var fw := kisi.global_basis.z.normalized()
	var yan := kisi.global_basis.x.normalized()
	if durum == "donus" or durum == "yurudon":
		yan = Vector3.RIGHT
		fw = Vector3.BACK
	if _kam_sag:
		yan = -yan
	# Sol: yandan, alçak, ayaklara (kişiyi izler)
	var hedef_y := p + Vector3(0, 0.35, 0)
	var kp := p + yan * 2.3 + Vector3(0, 0.55, 0) + fw * 0.3
	if durum == "merdiven" or durum == "inis":
		# G34b: merdivende yan kamera basamakların yan yüzünün üstünden (alçak kamerada basamağın yan duvarı ayağı
		# örtüyordu; inceleyiciler kenarı göremiyordu)
		kp = p + yan * 2.5 + Vector3(0, 1.0, 0) - fw * 0.1
		hedef_y = p + Vector3(0, 0.3, 0) + fw * 0.15
	if _govde_kam:
		hedef_y = p + Vector3(0, 0.85, 0)
		kp = p + yan * 3.6 + Vector3(0, 0.9, 0)
	if OS.get_environment("KAMON") == "1":
		# G34c: önden (dizlerin yönü)
		hedef_y = p + Vector3(0, 0.45, 0)
		kp = p + Vector3(0, 0.6, 2.4)
	cam_y.global_position = cam_y.global_position.lerp(kp, 1.0 if _t < 0.2 else clampf(delta * 3.0, 0.0, 1.0))
	cam_y.look_at(hedef_y)
	# Sağ: oyun kamerası gibi (arkadan-yandan, yukarıdan, 6 m)
	cam_o.global_position = cam_o.global_position.lerp(p - fw * 3.5 + yan * 3.5 + Vector3(0, 3.2, 0), 1.0 if _t < 0.2 else clampf(delta * 2.0, 0.0, 1.0))
	cam_o.look_at(p + Vector3(0, 0.8, 0))
	cam_k.global_transform = cam_o.global_transform
	_tani()
	if _olcu34c and _t > 0.3:
		if _olcu == null:
			var g := kisi.get_node_or_null("GDeri")
			if g != null and g.get("model") != null:
				_olcu = preload("res://tests/_ayak34c/olcu.gd").new(g)
		if _olcu != null:
			_olcu.kare(_t, kisi)
	if _egik_olc:
		_egik()
	if _taban34d and _t > 0.3 and _olcu_t != null:
		if _tk == null:
			_tk = preload("res://tests/_ayak34d/taban_kayma.gd").new(_olcu_t)
		_tk.kare(_t, kisi)
	if kare_dir != "" and _t > 0.6:
		_kare += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(kare_dir.path_join("k%04d.jpg" % _kare), 0.85)
	if _t > _sure:
		if _tk != null:
			_tk.son(_t)
		get_tree().quit()


## Tanı: GDeri ayağı zemine değdiği anda tabanın altına işaret (yerde kaldıkça; kalkınca o karede silinir).
## G34c: işaret TABANIN ORTASINDA (bilek izdüşümü değil: merdivende/eğimde bilek topuğa yakın, işaret ayağın gerisinde
## görünüyordu) ve yalnız BASILI ayakta: tabanın en alçak noktası (tests/_ayak34c/olcu.gd temas_y) zeminin 2,5 cm
## içinde ve ayak yatayda durgun (< 0,3 m/sn: salınımda yere yakın geçen ayağa işaret konmaz)
var _olcu_t = null
var _son_orta := [Vector3.INF, Vector3.INF]

func _tani() -> void:
	var g := kisi.get_node_or_null("GDeri")
	if g == null or g.get("model") == null:
		return
	if _olcu_t == null:
		_olcu_t = preload("res://tests/_ayak34c/olcu.gd").new(g)
	var dt := get_process_delta_time()
	for s in 2:
		var orta: Vector3 = _olcu_t.taban_orta(s)
		if orta == Vector3.INF:
			continue
		var zy := Unclip.floor_y(kisi, orta, 0.6, 1.2)
		var en: float = float(_olcu_t.temas_y(s)) - zy if not is_nan(zy) else INF
		var hz := 0.0
		if _son_orta[s] != Vector3.INF and dt > 0.0:
			hz = Vector2(orta.x - _son_orta[s].x, orta.z - _son_orta[s].z).length() / dt
		_son_orta[s] = orta
		var t: bool = en <= 0.025 and not is_nan(zy) and (hz < 0.3 or _temas[s])
		if t and not _temas[s]:
			var m := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.035
			cm.bottom_radius = 0.035
			cm.height = 0.006
			m.mesh = cm
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color(1, 0.1, 0.1) if s == 0 else Color(0.1, 0.3, 1)
			mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mt.no_depth_test = true
			m.material_override = mt
			add_child(m)
			m.global_position = Vector3(orta.x, zy + 0.004, orta.z)
			_isaret[s] = m
		elif not t and _temas[s] and is_instance_valid(_isaret[s]):
			(_isaret[s] as Node3D).visible = false
			(_isaret[s] as Node).queue_free()
		_temas[s] = t


func _kur() -> void:
	var bas := Vector3(0, 0, 0)
	match durum:
		"egim":
			bas = Vector3(10, 0, -0.5)
		"merdiven":
			bas = Vector3(20, 0, -0.5)
		"inis":
			bas = Vector3(20, 0, 4.4)
		"hiz":
			bas = Vector3(-20, 0, -15)
		"engebe":
			bas = Vector3(30, 0, -0.8)
	if kim == "asker":
		var s := Soldier.new(Color("b3262d"), "stand", "bork")
		kisi = s
	else:
		# G34d: cocuk (biz_cocuk, Person child) hız ölçüsü için
		var pr := Person.new({"coat": Color("2f5fa8"), "child": kim == "cocuk"})
		# G34c: theodoros (Bizans arşivcisi, etekli), kadin (biz_kadin2) hız ölçüsü için
		if kim == "cocuk":
			pr.set_meta("gderi_model", "biz_cocuk")
		elif kim == "kadin":
			pr.set_meta("gderi_model", "biz_kadin2")
		else:
			pr.set_meta("spk", {"nihat": "SPK_NIHAT", "fatih": "SPK_FATIH", "theodoros": "SPK_THEODOROS"}.get(kim, "SPK_NIHAT"))
		kisi = pr
	add_child(kisi)
	kisi.position = _ust(bas)
	if durum == "inis":
		kisi.rotation.y = PI


func _senaryo() -> void:
	var p0 := kisi.position
	match durum:
		"kalkis":
			_sure = 8.0
			await _bekle(1.2)
			await _git(p0 + Vector3(0, 0, 2.6), 1.3)
			await _bekle(1.6)
			await _git(p0 + Vector3(0, 0, 5.2), 1.3)
		"donus":
			_sure = 7.0
			await _bekle(1.2)
			var tw := create_tween()
			tw.tween_property(kisi, "rotation:y", kisi.rotation.y + PI, 1.4)
			tw.tween_interval(1.2)
			tw.tween_property(kisi, "rotation:y", kisi.rotation.y + PI * 0.5, 0.8)
			await tw.finished
		"yavas":
			_sure = 8.0
			await _bekle(0.8)
			await _git(p0 + Vector3(0, 0, 1.3), 0.2)
		"konus":
			_sure = 7.5
			kisi.set("talking", true)
			await _bekle(1.0)
			await _git(p0 + Vector3(0, 0, 2.4), 1.0)
			await _bekle(1.0)
			await _git(p0 + Vector3(0, 0, 3.4), 0.6)
		"tasi":
			_sure = 7.5
			if kisi is Person:
				(kisi as Person).carry("crate")
			else:
				kisi.call("equip", "spear")
			await _bekle(1.0)
			await _git(p0 + Vector3(0, 0, 2.6), 1.0)
			await _bekle(1.0)
			await _git(p0 + Vector3(0, 0, 3.6), 0.8)
		"yurudon":
			# G34c: yürürken 90° dönüş (L yol) ve geri
			_sure = 8.0
			await _bekle(1.0)
			await _git(p0 + Vector3(0, 0, 1.6), 1.0)
			var tw2 := create_tween()
			tw2.tween_property(kisi, "rotation:y", kisi.rotation.y + PI * 0.5, 0.5)
			await _git(p0 + Vector3(1.6, 0, 1.6), 1.0)
			var tw3 := create_tween()
			tw3.tween_property(kisi, "rotation:y", kisi.rotation.y - PI * 0.5, 0.5)
			await _git(p0 + Vector3(1.6, 0, 3.2), 1.0)
		"inis":
			# G34c: merdivenden iniş (üst sahanlıktan -z'ye)
			_sure = 8.5
			await _bekle(1.0)
			await _git(p0 + Vector3(0, 0, -3.4), 1.0)
			await _bekle(1.2)
			await _git(p0 + Vector3(0, 0, -4.6), 0.7)
		"hiz":
			# G34c: düz yolda kararlı yürüyüş (--g34-hiz); 1 sn ısınma, sonra ölçüm
			_sure = 1.0 + 14.0 / maxf(_hiz, 0.5) + 0.5
			_sure = minf(_sure, 12.0)
			await _bekle(0.5)
			await _git(p0 + Vector3(0, 0, _hiz * (_sure - 0.5)), _hiz)
		"egim", "merdiven", "engebe":
			_sure = 8.5
			await _bekle(1.0)
			await _git(p0 + Vector3(0, 0, 3.0), 1.0)
			await _bekle(1.2)
			await _git(p0 + Vector3(0, 0, 4.2), 0.7)


func _bekle(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Kökü sahne betikleri gibi tween'le götürür; her karede altındaki zemine oturur
func _git(b: Vector3, v: float) -> void:
	var a := kisi.position
	var t := Vector2(b.x - a.x, b.z - a.z).length() / v
	var tw := create_tween()
	tw.tween_method(func(u: float):
		var q := a.lerp(b, u)
		kisi.position = _ust(q), 0.0, 1.0, t)
	await tw.finished


func _ust(p: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 10, p.z), Vector3(p.x, -5, p.z)))
	return h["position"] if not h.is_empty() else p


func _zemin() -> void:
	_kutu(Vector3(0, -0.25, 0), Vector3(80, 0.5, 40), Vector3.ZERO, Color("7c8a5a"), true)
	# 15° yokuş (x 9..11), +z'ye doğru yükselir, z 0..6, sonra düzlük
	var a := deg_to_rad(15.0)
	var L := 6.0 / cos(a)
	_kutu(Vector3(10, 3.0 * tan(a) - 0.15 / cos(a), 3.0), Vector3(2.4, 0.3, L), Vector3(-15, 0, 0), Color("b8a888"))
	_kutu(Vector3(10, 6.0 * tan(a) * 0.5 - 0.0, 8.0), Vector3(2.4, 6.0 * tan(a), 4.0), Vector3.ZERO, Color("b8a888"))
	# Merdiven (x 19..21): 8 basamak 0,17 × 0,34, z 0'dan
	for i in 8:
		_kutu(Vector3(20, (i + 1) * 0.17 * 0.5, i * 0.34 + 0.17), Vector3(2.4, (i + 1) * 0.17, 0.34), Vector3.ZERO, Color("a09a8a"))
	_kutu(Vector3(20, 8 * 0.17 * 0.5, 2.72 + 2.0), Vector3(2.4, 8 * 0.17, 4.0), Vector3.ZERO, Color("a09a8a"))
	# Engebeli toprak (x 29..31): gömülü yassı taşlar, 3–10 cm çıkıntı, eğik
	var rng := RandomNumberGenerator.new()
	rng.seed = 34
	for i in 90:
		var p := Vector3(30 + rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.6, 4.5))
		var sz := Vector3(rng.randf_range(0.25, 0.55), 0.2, rng.randf_range(0.25, 0.55))
		p.y = rng.randf_range(0.03, 0.1) - 0.1
		_kutu(p, sz, Vector3(rng.randf_range(-8, 8), rng.randf_range(0, 90), rng.randf_range(-8, 8)), Color("8a8072").lerp(Color("6a6258"), rng.randf()))
	# Yol çizgileri (ölçek için)
	for z in range(-2, 9):
		for x in [0, 10, 20, 30]:
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.6, 0.002, 0.02)
			m.mesh = bm
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color(0.3, 0.33, 0.25)
			m.material_override = mt
			add_child(m)
			m.position = Vector3(x, 0.001, z)


func _kutu(p: Vector3, size: Vector3, rot_deg: Vector3, c: Color, zemin := false) -> void:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = p
	b.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	if zemin:
		mt.uv1_triplanar = true
	mi.material_override = mt
	b.add_child(mi)


func _egik() -> void:
	var g := kisi.get_node_or_null("GDeri")
	if g == null or g.get("model") == null:
		return
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var h: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
	var n: Vector3 = gx * sk.get_bone_global_pose(g._boyun_i).origin
	var b: Vector3 = gx * sk.get_bone_global_pose(g._bas_i).origin
	var fw := kisi.global_basis.z.normalized()
	var o := n - h
	print("EGIK t=%.2f an=%s kat=%d egik=%+.1f bas_y=%.3f kalca_y=%.3f" % [_t, g._anim, g.katman(), rad_to_deg(atan2(o.dot(fw), o.y)), b.y - kisi.global_position.y, h.y - kisi.global_position.y])
