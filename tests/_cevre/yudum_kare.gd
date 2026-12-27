extends Node3D
## YEME VE İÇME KARELERİ: lokma, çay, su; ayakta, yerde oturan, eli dolu, bir eli tutunan. Ölçü: lokma-dudak, parmak-ağız uzaklığı, elin en hızlı karesi
## godot res://tests/_cevre/yudum_kare.tscn -- --gderi=1 --out=<dizin> [--kim=0,4,10] (TUR sırası)
## Yalnız ölçer ve kare çeker; oyunda kullanılmaz
var DIZ := "C:/oyun/kare/yudum"
var secili: Array = []
const TUR := [["osm_okcu", "", ""], ["osm_sarikli_er", "sit_ground", ""], ["osmanli_isci", "sit_ground", ""], ["asker_yeniceri_mavi", "sit_ground", ""],
	["azap3c", "", ""], ["azap3a", "", "basket"], ["azap3b", "", "sol"], ["osmanli_isci", "", ""], ["biz_asker", "", ""], ["nihat", "", ""], ["azap3a", "", ""]]
var kam: Camera3D

func _ready() -> void:
	GameState.autotest = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0.55, 0.62, 0.7)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.8, 0.85, 0.95)
	en.ambient_light_energy = 0.6
	we.environment = en
	add_child(we)
	var gu := DirectionalLight3D.new()
	gu.rotation_degrees = Vector3(-45, 30, 0)
	add_child(gu)
	kam = Camera3D.new()
	kam.fov = 34.0
	add_child(kam)
	kam.current = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): DIZ = a.substr(6)
		elif a.begins_with("--kim="): secili = Array(a.substr(6).split(",")).map(func(x): return int(x))
	DirAccess.make_dir_recursive_absolute(DIZ)
	get_viewport().disable_3d = true
	for i in (secili if not secili.is_empty() else range(TUR.size())):
		await _kisi(i, TUR[i])
	print("YUDUM BITTI")
	OS.kill(OS.get_process_id())

func _kisi(i: int, t: Array) -> void:
	var k := Person.new({"coat": Color("8a3a2e"), "pants": Color("5a4630"), "hat": "turban", "mustache": true})
	k.set_meta("gderi_tip", t[0])
	k.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(k)
	if t[1] != "":
		k.activity = t[1]
	if t[2] == "basket":
		k.carry("basket")
	elif t[2] == "sol":      # sağ eli bir direğe tutunuyor: sol eliyle yemeli
		k.set_meta("sv_sol", true)
	var g = null
	for f in 900:
		await get_tree().process_frame
		g = k.get_node_or_null("GDeri")
		if g != null and g.giyili() and f > 40:
			break
	if g == null or not g.giyili():
		print("YUDUM %d %s MODELSIZ" % [i, t[0]])
		k.queue_free()
		return
	for em: String in ["eat", "sip", "sip_su"]:
		var hiz := 0.0
		k.rig.emote(em)
		var son := [Vector3.INF, Vector3.INF]
		var sic := 0.0
		var sic_f := ""
		for y in 2:
			son[y] = k.to_local(g.avuc("lr"[y])[1])
		for f in (17 if em == "eat" else 27):
			if t[2] == "sol":
				k.rig.temas[1] = [null, k.global_position + k.global_basis * Vector3(-0.35, 1.2, 0.35), Vector3.UP, 0.02, Vector3.ZERO, Engine.get_process_frames(), false]
				k.rig.temas[0] = []
			await get_tree().process_frame
			for y in 2:
				var a: Vector3 = k.to_local(g.avuc("lr"[y])[1])
				var h := a.distance_to(son[y]) * 30.0
				if h > sic:
					sic = h
					sic_f = "%s kare %d" % ["LR"[y], f]
				son[y] = a
			if f in ([2, 6, 9] if em == "eat" else [2, 7, 11]) and em != "sip_su":
				await _cek("%02d_%s_%s_y%d" % [i, t[0], em, f], k, g)
		_olc(i, t, em + "[" + sic_f + "]", k, g, sic)
		await _cek("%02d_%s%s_%s" % [i, t[0], ("_" + t[1] + t[2]) if t[1] + t[2] != "" else "", em], k, g)
		var don := 0.0
		var don_f := 0
		for f in 75:
			await get_tree().process_frame
			for y in 2:
				var a: Vector3 = k.to_local(g.avuc("lr"[y])[1])
				if a.distance_to(son[y]) * 30.0 > don:
					don = a.distance_to(son[y]) * 30.0
					don_f = f
				son[y] = a
		print("YUDUMDON %d %s %s donus hizi=%.1f m/s kare %d" % [i, t[0], em, don, don_f])
	k.queue_free()
	await get_tree().process_frame

func _olc(i: int, t: Array, em: String, k: Person, g, sic: float) -> void:
	var sk: Skeleton3D = g.skel
	var ag: Vector3 = k.rig._agiz_yeri()[0]
	var s := ""
	for y in ["L", "R"]:
		var o: Array[String] = []
		for ad: String in ["Index4", "Thumb4", "Hand", "Forearm"]:
			var b := sk.find_bone(y + "_" + ad)
			if b >= 0:
				var p: Vector3 = k.global_basis.inverse() * ((sk.global_transform * sk.get_bone_global_pose(b)).origin - ag)
				o.append("%s(%.0f %.0f %.0f)" % [ad, p.x * 100, p.y * 100, p.z * 100])
		s += " %s: %s" % [y, " ".join(o)]
	var lk := "-"
	for n in k.find_children("*", "Node3D", true, false):
		if str(n.get_meta("esya_tur", "")) == "lokma" and not n.is_queued_for_deletion():
			lk = "%.1f cm" % ((n as Node3D).global_position.distance_to(ag) * 100.0)
	print("YUDUM %d %s %s%s %s lokma-dudak=%s hiz=%.1f m/s | agza gore cm (x,y,on):%s" % [i, t[0], t[1], t[2], em, lk, sic, s])

func _cek(ad: String, k: Person, g) -> void:
	get_viewport().disable_3d = false
	get_tree().paused = true
	var im := Image.create(1440, 720, false, Image.FORMAT_RGB8)
	var ag: Vector3 = k.rig._agiz_yeri()[0]
	var i := 0
	for bk: Vector3 in [Vector3(0.55, 0.1, 1.25), Vector3(-1.35, 0.05, 0.35)]:
		kam.global_position = ag + k.global_basis * bk
		kam.look_at(ag + Vector3(0, -0.14, 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var r := get_viewport().get_texture().get_image()
		r.convert(Image.FORMAT_RGB8)
		im.blit_rect(r, Rect2i(0, 0, 720, 720), Vector2i(i * 720, 0))
		i += 1
	get_tree().paused = false
	im.save_jpg("%s/%s.jpg" % [DIZ, ad], 0.9)
	get_viewport().disable_3d = true
