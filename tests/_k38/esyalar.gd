extends Node3D
## G38 B: elde görünen eşyaların kurucuları tek sayfada (eşya uzayı). GDERI_ESYA380=1 ile eski ilkeller.
## kume=alet|el|kart  cik=/yol.jpg  Alet: +Z sağda, ağız aşağıda. El: +Z oyuncuya bakar. Kırmızı nokta: kök (tutuş noktası)
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _yap(kod: String) -> Node3D:
	var p := kod.split(":")
	match p[0]:
		"alet": return Items.tool_model(p[1])
		"hand": return Callable(Handover, p[1]).call() if p.size() < 3 else Handover.card_model(p[2])
		"giy":
			var b: Node = (Person if p[1] == "p" else Soldier).new()
			b.set_meta("gderi_yok", true)
			add_child(b)
			b.equip(p[2])
			for c in b.find_children("*", "Node3D", true, false):
				if c.has_meta("esya_tur") or c.name == "Handgun":
					c.get_parent().remove_child(c)
					b.queue_free()
					return c
			return Node3D.new()
		"bolum":
			var s: Object = load("res://scripts/%s.gd" % p[1]).new()
			var n: Node3D = s.call(p[2]) if p.size() < 4 else s.call(p[2], p[3] == "1")
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			return n
		"items": return Callable(Items, p[1]).call()
		"kilic": return Blades.shotgun(self)
		"m":
			var q := Node3D.new()
			EsyaModel.k38_el(q, p[1])
			return q
		"havlu": return load("res://scripts/chapter8y_towel.gd").call(p[1])
	return Node3D.new()

func _ready() -> void:
	var K := {"alet": ["alet:hammer", "alet:mallet", "alet:axe", "alet:cleaver", "alet:knife", "alet:pickaxe", "alet:shovel", "alet:broom", "alet:ladle",
		"alet:paddle", "alet:brush", "alet:saw", "alet:bucket", "alet:rammer", "alet:powder_ladle", "alet:handspike", "alet:chisel"],
		"giy": ["giy:p:lamp", "giy:p:flashlight", "giy:p:cross", "giy:p:censer", "giy:p:fanari", "giy:p:rod", "giy:p:spear", "giy:s:handgun", "havlu:pole_model", "havlu:letter_model"],
		"el": ["hand:letter_model", "hand:kaftan_model", "hand:apron_model", "hand:card_model:sigorta", "hand:card_model:buro", "hand:tea_glass", "hand:rifle_model", "hand:form_model",
		"bolum:chapter10z:_plate_model", "bolum:chapter10z:_spoon_model", "bolum:chapter10a:_pen_model", "bolum:chapter10a:_nusha_model", "bolum:chapter43o:_remote_model",
		"bolum:chapter1:_slipper_model", "items:camera_print", "items:open_book", "bolum:interlude_edirne:_cube:1", "m:uvendire", "m:olta_kamisi", "m:not_yapragi", "m:davul_tokmagi", "m:davul_cubugu", "m:testi", "m:yontma_sopasi", "m:sopa_ucu", "m:lokma", "m:kamis_kalem", "m:kova", "m:yag_kovasi", "m:acik_defter", "m:buro_kimligi", "m:dosya", "m:kazik", "m:harita_rulosu", "m:police", "m:banknot", "m:not_kagidi", "m:kil_bardak", "m:corba_kasesi", "m:leblebi_kasesi", "m:et_sisi", "m:beyaz_bayrak", "m:davul", "m:tur_bayragi", "m:arkeolog_fircasi"],
		"tasi": ["m:zil", "m:hasir_rulo", "m:kutuk", "m:direk", "m:catal_sirik", "m:mum_tabagi", "m:pranga", "m:cali_demeti", "m:kum_kovasi", "m:bos_kova", "m:tahta_kilic_egri", "m:tahta_kilic_duz",
		"m:halat_duz", "m:balyoz_sap", "m:balyoz_bas", "m:sancak_sarili", "m:barut_boynuzu", "m:tufek_harbisi"]}
	var liste: Array = K[_arg("kume", "alet")]
	var sut := int(_arg("sut", "6"))
	var sat := (liste.size() + sut - 1) / sut
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.msaa_3d = Viewport.MSAA_4X
	sv.size = Vector2i(1500, 1500 * sat * 1.15 / sut)
	add_child(sv)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.6, 0.66)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	var li := DirectionalLight3D.new()
	li.rotation_degrees = Vector3(-45, 35, 0)
	sv.add_child(li)
	var kam := Camera3D.new()
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	kam.environment = env
	kam.size = sat * 1.15
	sv.add_child(kam)
	kam.position = Vector3(sut * 0.5 - 0.5, -sat * 1.15 * 0.5 + 0.575, 6)
	for i in liste.size():
		var n := _yap(liste[i])
		var kok := Node3D.new()
		sv.add_child(kok)
		kok.position = Vector3(i % sut, -(i / sut) * 1.15, 0)
		var d := Node3D.new()
		kok.add_child(d)
		d.rotation_degrees = Vector3(0, -90, 0) if _arg("kume", "alet") == "alet" else Vector3(22, -28, 0)
		n.transform = Transform3D(Basis.IDENTITY.scaled(n.scale), Vector3.ZERO)
		d.add_child(n)
		var ab := AABB()
		var ilk := true
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree():
				continue
			var b := kok.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			ab = b if ilk else ab.merge(b)
			ilk = false
		var s := 0.86 / maxf(maxf(ab.size.x, ab.size.y), 0.001)
		d.scale *= s
		d.position = -ab.get_center() * s
		var nk := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.014
		sm.height = 0.028
		nk.mesh = sm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color.RED
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.no_depth_test = true
		nk.material_override = mt
		kok.add_child(nk)
		nk.position = d.position
		var l := Label3D.new()
		l.text = "%s\n%.2f x %.2f m" % [liste[i].get_slice(":", liste[i].get_slice_count(":") - 1) if liste[i].count(":") < 3 else liste[i].get_slice(":", 2), ab.size.x, ab.size.y]
		l.font_size = 40
		l.pixel_size = 0.0011
		l.position = Vector3(0, -0.5, 2)
		l.modulate = Color.BLACK
		l.outline_modulate = Color.WHITE
		kok.add_child(l)
	for i in 6:
		await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_jpg(_arg("cik", "/tmp/kat.jpg"), 0.9)
	get_tree().quit()
