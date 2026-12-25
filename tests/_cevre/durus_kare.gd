extends Node3D
## Boşta duruş stüdyosu: kadrodan kişiler eli boş, oyundaki gibi durur; önden, yandan ve elden kare.
## res://tests/_cevre/durus_kare.tscn -- --out=<klasör> --kim=a,b,… [--an=4,9] [--esya=spear,torch,…] [--is=sit,…]
var out := ""
var kim: PackedStringArray = []
var esya: PackedStringArray = []
var isler: PackedStringArray = []
var an: PackedStringArray = ["5"]
var on := "d"
var dok := false      # --dok=1: çizilen ağ, ağırlıklar ve kemik pozları <klasör>/<ad>.*.bin (etek işini oyunsuz denemek için)
var goz := 1.0        # --goz=0.7: yakın karelerin baktığı yükseklik (oturanlar için)
var el := false       # --el=1: iki elin yakın karesi (<on>_e<k>R, <on>_e<k>L)
var olc := false      # --olc=1: kare yerine kemik açıları (DURUSOLC satırları): bütün kadroda kambur, bükük diz, açık kol taraması
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--kim="): kim = a.substr(6).split(",")
		elif a.begins_with("--an="): an = a.substr(5).split(",")
		elif a.begins_with("--esya="): esya = a.substr(7).split(",")
		elif a.begins_with("--is="): isler = a.substr(5).split(",")
		elif a.begins_with("--on="): on = a.substr(5)
		elif a.begins_with("--dok="): dok = true
		elif a.begins_with("--goz="): goz = a.substr(6).to_float()
		elif a.begins_with("--el="): el = true
		elif a.begins_with("--olc="): olc = true
	if olc and get_tree().current_scene != self:      # kapak.sh içinden (--kod): bölümün üstünde, yalnız ölçü
		position = Vector3(0, 400, 0)
		Props.solid(self, Vector3(90, 0.2, 20), Vector3(0, -0.1, 0), Color("a89c88"))
		_kur()
		return
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2c3238")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8d0dc")
	e.ambient_light_energy = 0.4
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 34, 0)
	g.light_energy = 1.25
	g.shadow_enabled = true
	add_child(g)
	Props.solid(self, Vector3(40, 0.2, 40), Vector3(0, -0.1, 0), Color("a89c88"))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_kur()


func _kur() -> void:
	for k in kim.size():
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "mustache": true, "seed": k * 7 + 3})
		p.set_meta("gderi_model", kim[k])
		p.name = "k%d_%s" % [k, kim[k]]
		p.position = _yer(k)
		p.set_meta("no_chat", true)
		add_child(p)
		if k < esya.size() and esya[k] != "":
			if esya[k].begins_with("t:"):
				p.give_tool(esya[k].substr(2))
			elif esya[k] in ["crate", "basket", "sack"]:
				p.carry(esya[k])
			else:
				p.equip(esya[k])
		if k < isler.size() and isler[k] != "":
			p.set_activity(isler[k])
	_cek.call_deferred()


func _yer(k: int) -> Vector3:
	return Vector3((k - (kim.size() - 1) * 0.5) * 1.15, 0, 0)


func _kaydet(ad: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, ad], 0.92)
	print("DURUSKARE ", ad)


func _cek() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var t := 0.0
	var en := kim.size() * 1.15
	for s in an:
		while t < s.to_float():
			await get_tree().process_frame
			t += get_process_delta_time()
		if olc:
			for k in kim.size():
				_olc_yaz(get_node("k%d_%s" % [k, kim[k]]), kim[k], s)
			continue
		cam.fov = 26.0
		var d := en / (2.0 * tan(deg_to_rad(13.0)) * 16.0 / 9.0) + 0.3
		cam.look_at_from_position(Vector3(0, 1.3, d), Vector3(0, 1.0, 0))
		await _kaydet("%s_%s_on" % [on, s])
		# yandan: her kişiyi ayrı, aynı karede yan yana görmek için kamera eğik
		cam.look_at_from_position(Vector3(d * 0.72, 1.4, d * 0.72), Vector3(0, 1.0, 0))
		await _kaydet("%s_%s_capraz" % [on, s])
	if olc:
		print("DURUSOLC BITTI ", kim.size())
		OS.kill(OS.get_process_id())
		return
	for k in kim.size():
		cam.fov = 30.0
		var p := get_node("k%d_%s" % [k, kim[k]]) as Node3D
		var f := p.global_basis.z.rotated(Vector3.UP, 0.3)
		cam.look_at_from_position(p.position + f * 2.7 + Vector3(0, goz + 0.4, 0), p.position + Vector3(0, goz, 0))
		await _kaydet("%s_y%d" % [on, k])
		if el and p.get_node_or_null("GDeri"):
			var sk: Skeleton3D = p.get_node("GDeri").skel
			for yn: String in ["R", "L"]:
				var hp := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(yn + "_Hand")).origin
				var dis := p.global_basis.x.normalized() * signf((hp - p.global_position).dot(p.global_basis.x))
				cam.look_at_from_position(hp + (p.global_basis.z * 0.75 + dis * 0.55 + Vector3(0, 0.35, 0)).normalized() * 0.95, hp)
				await _kaydet("%s_e%d%s" % [on, k, yn])
		if dok:
			_dok(p, kim[k])
	get_tree().quit()


func _dok(p: Node3D, ad: String) -> void:
	for c in p.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.skin == null or mi.mesh == null or not mi.visible or mi.has_meta("pabuc"):
			continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if sk == null:
			continue
		var ar := mi.mesh.surface_get_arrays(0)
		var y := "%s/%s." % [out, ad]
		for e: Array in [["v", Mesh.ARRAY_VERTEX], ["n", Mesh.ARRAY_NORMAL], ["uv", Mesh.ARRAY_TEX_UV], ["bo", Mesh.ARRAY_BONES], ["we", Mesh.ARRAY_WEIGHTS], ["ix", Mesh.ARRAY_INDEX], ["cl", Mesh.ARRAY_COLOR]]:
			if ar[e[1]] != null:
				var f := FileAccess.open(y + e[0] + ".bin", FileAccess.WRITE)
				f.store_buffer((ar[e[1]] as Variant).to_byte_array())
		var f := FileAccess.open(y + "kemik.json", FileAccess.WRITE)
		var l: Array = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			var t := p.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b)
			var r := sk.get_bone_global_rest(bi) * mi.skin.get_bind_pose(b)
			var o := sk.get_bone_global_rest(bi).origin
			l.append([sk.get_bone_name(bi), [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z], [o.x, o.y, o.z], [r.basis.x.x, r.basis.y.y, r.basis.z.z, r.origin.x, r.origin.y, r.origin.z]])
		f.store_string(JSON.stringify(l))
		print("DURUSDOK ", ad, " kose=", (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		return


## Açılar (derece): kol dışa (omuz-dirsek, önden düşeyden), kol öne, dirsek bükülmesi, diz bükülmesi, gövde öne (+) / geriye (-), boyun öne
func _olc_yaz(p: Node3D, ad: String, t: String) -> void:
	var g := p.get_node_or_null("GDeri")
	if g == null or g.get("skel") == null:
		print("DURUSOLC %s %s modelsiz" % [ad, t])
		return
	var sk: Skeleton3D = g.skel
	var inv := p.global_transform.affine_inverse()
	var k := func(b: String) -> Vector3:
		var i := sk.find_bone(b)
		return inv * (sk.global_transform * sk.get_bone_global_pose(i)).origin if i >= 0 else Vector3.INF
	var r := PackedStringArray()
	for y: String in ["L_", "R_"]:
		var o: Vector3 = k.call(y + "Upperarm")
		var e: Vector3 = k.call(y + "Forearm")
		var h: Vector3 = k.call(y + "Hand")
		var u := e - o
		var f := h - e
		r.append("kol%s=%.0f/%.0f dirsek=%.0f" % [y[0], rad_to_deg(atan2(u.x * signf(o.x), -u.y)), rad_to_deg(atan2(u.z, -u.y)), rad_to_deg(u.angle_to(f))])
		var a: Vector3 = k.call(y + "Thigh")
		var c: Vector3 = k.call(y + "Calf")
		var ay: Vector3 = k.call(y + "Foot")
		r.append("diz%s=%.0f" % [y[0], rad_to_deg((c - a).angle_to(ay - c))])
	var pl: Vector3 = k.call("Pelvis")
	var nk: Vector3 = k.call("NeckTwist01")
	if nk == Vector3.INF:
		nk = k.call("Neck")
	var hd: Vector3 = k.call("Head")
	var gv := nk - pl
	var by := hd - nk
	print("DURUSOLC %s %s %s govde=%.0f yana=%.0f boyun=%.0f" % [ad, t, " ".join(r), rad_to_deg(atan2(gv.z, gv.y)), rad_to_deg(atan2(gv.x, gv.y)), rad_to_deg(atan2(by.z, by.y))])
