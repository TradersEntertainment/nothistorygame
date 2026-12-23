extends RefCounted
## IST3D (P6, ATILIM_P6 md. 3 ve 4): 31o caddesinde fethin ertesi sabahı iş gören halk, bir eşek ve kapının dışındaki çadır ile ağaçların çarpışması.
## Yalnız kit açıkken (chapter31o: Ist3d.kur'dan sonra) kurulur; hazır kadro ve hazır hareketler, konuşmaz, çarpışmasız (oyuncunun x 0,8–1,0
## çizgisine ≥ 1,7 m). Yerler: `1_ana` kamerasına 12–22 m; `7_kuleler`de (30° yukarı bakar) kimsenin yalnız başı kareye girmez.
const DIS := [                        # tools/ist3d/varis.py `yerler`: [x, y, z, yarıçap, boy]
	[-2.9, -3.56, 77.0, 2.2, 3.4], [4.6, -3.33, 88.5, 4.2, 3.6], [11.0, -3.41, 80.5, 2.3, 3.6], [-7.4, -3.37, 91.0, 2.1, 3.2], [-1.6, -3.21, 99.0, 2.4, 3.6],
	[6.6, -3.44, 63.5, 0.32, 5.0], [-4.3, -3.48, 69.5, 0.3, 5.0], [-5.6, -3.52, 72.0, 0.3, 5.0]]

const TOZ := Color(0.115, 0.10, 0.08)          # ışıma rengi (sRGB): doğrusalda ≈ 0,01; 0,30 iken kişiler hayalet gibi soluyordu
const CIT := [[-11.0, -1.3], [3.1, 15.5]]          # varis.py `CIT`: çitin x aralıkları (z 104)


static func kur(sahne: Node3D) -> Node3D:
	var k := Node3D.new()
	k.name = "Ist3dHalk"
	sahne.add_child(k)
	# Moloz ayıklayan ikili: biri çömelmiş seçer, öbürü küfesiyle bekler
	var ayik := _kisi(k, "biz_isci", Vector3(-2.35, 0, -13.35), Vector3(-2.95, 0, -13.95), {"coat": Color("6a5040"), "pants": Color("3a3028"), "beard": true, "n": 5401})
	ayik.set_activity("crouch")
	var kufe := _kisi(k, "biz_isci", Vector3(-1.35, 0, -9.7), Vector3(-2.2, 0, -13.0), {"coat": Color("5a6a52"), "pants": Color("4a3a2c"), "mustache": true, "n": 5402})
	kufe.carry("earth")
	# Yanık evin gölgesinde oturan yaralı, başına eğilmiş kadın
	var yarali := _kisi(k, "biz_erkek", Vector3(3.86, 0, -18.75), Vector3(2.0, 0, -18.95), {"coat": Color("7a6a58"), "pants": Color("3a3028"), "n": 5403})
	yarali.set_activity("sit_ground")
	var kadin := _kisi(k, "biz_kadin", Vector3(3.05, 0, -18.45), Vector3(3.86, 0, -18.75), {"coat": Color("6a5a6a"), "pants": Color("3a3028"), "skirt": true, "hat": "bun", "n": 5404})
	kadin.set_activity("crouch")
	# Kapının ağzında nöbetçi; geçidin dış ağzında eşeğini çeken hamal (ışığa karşı silüet)
	var nobet := Soldier.new(Color("b3262d"), "stand", "bork")
	nobet.position = Vector3(-2.92, 0, -5.35)      # −3,72'de meşale başının tam üstündeydi: "külahı yanıyor" (tur V, iki göz)
	nobet.rotation.y = _yon(nobet.position, Vector3(-0.6, 0, -14.0))
	k.add_child(nobet)
	nobet.equip("spear")
	var yedek := _kisi(k, "biz_erkek", Vector3(-1.2, 0, 8.3), Vector3(-1.2, 0, 0), {"coat": Color("5a4a3a"), "pants": Color("4a3a2c"), "mustache": true, "n": 5406})
	# HayvanModel.GIT eşeği yürüyüş klibi yüzünden dışarıda tutar (bir bacağın kemiği yok); burada yalnız durur
	if HayvanModel.acik() and ResourceLoader.exists(HayvanModel.DIZIN % "esek"):
		var e := HayvanModel.yeni("esek", 1.12, {"poz": "dur"})
		e.position = Vector3(-2.0, 0, 9.3)
		e.rotation.y = _yon(e.position, Vector3(-1.5, 0, 2.0))
		k.add_child(e)
		_golgede(e)
	for q: Node3D in [yarali, kadin, yedek]:
		_golgede(q)
	for x: Array in [[nobet, "ayakta"], [kufe, "ayakta"], [ayik, "comel"]]:      # fethin tozu: doygun kırmızı ve sarı giysi sokağın donuk renginden kopuyordu (ara 12a)
		_golgede(x[0], Color(0.78, 0.77, 0.76), TOZ, x[1])
	for x: Array in CIT:
		var b := StaticBody3D.new()
		b.name = "Ist3dDis"
		b.position = Vector3((x[0] + x[1]) * 0.5, -2.25, 104.0 + 0.01 * (x[0] + x[1]))
		var s := CollisionShape3D.new()
		var c := BoxShape3D.new()
		c.size = Vector3(x[1] - x[0], 2.4, 0.4)
		s.shape = c
		b.add_child(s)
		b.set_meta("no_climb", true)
		k.add_child(b)
	for d: Array in DIS:
		var b := StaticBody3D.new()
		b.name = "Ist3dDis"
		b.position = Vector3(d[0], d[1] + d[4] * 0.5, d[2])
		var s := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = d[3]
		c.height = d[4]
		s.shape = c
		b.add_child(s)
		b.set_meta("no_climb", true)
		k.add_child(b)
	return k


## Gölgede duran kişi: eski malzemenin ortam ışığı kitin gölgesinden 2–3 kat açık, beyaz başörtüsü gölgede parlıyordu. Modele dokunulmaz; bu
## örneğin malzemesi kopyalanır, rengi çarpanla koyulur (kişi kareler boyunca kurulduğundan birkaç kare sonra). Saydam örtü, kontur geçişi ve
## gövdenin gölgesi her kişiyi 4–5 kez çizdiriyordu (yedi örnekle +205…294 bin üçgen; sınır +60 bin): üçü de kalktı, gölgeyi _siluet atar.
static func _golgede(q: Node3D, renk := Color(0.62, 0.61, 0.62), toz := Color.BLACK, siluet := "") -> void:
	for i in 12:
		await q.get_tree().process_frame
		if not is_instance_valid(q):
			return
	for g: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		if g.mesh == null:
			continue
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.material_override != null:
			g.material_override = _boya(g.material_override, renk, toz)
			continue
		for i in g.mesh.get_surface_count():
			var x := g.get_active_material(i)
			if x != null:
				g.set_surface_override_material(i, _boya(x, renk, toz))
	if siluet != "":
		_siluet(q, siluet)


static func _boya(x: Material, renk: Color, toz: Color) -> Material:
	var d := x.duplicate() as Material
	d.next_pass = null
	if d is ShaderMaterial:
		for ad: String in ["albedo", "carpan"]:                              # g_deri ve hayvan_boya gölgelendiricisinin renk çarpanı
			var c: Variant = d.get_shader_parameter(ad)
			if c is Color or ad in (d.shader as Shader).get_shader_uniform_list().map(func(u): return u.name):
				d.set_shader_parameter(ad, (c if c is Color else Color.WHITE) * renk)
		if toz != Color.BLACK:                                                # giysinin üstünde açık, donuk toz payı
			var im := Image.create_empty(1, 1, false, Image.FORMAT_RGB8)
			im.fill(Color.WHITE)
			d.set_shader_parameter("texture_emission", ImageTexture.create_from_image(im))
			d.set_shader_parameter("emission", toz)
			d.set_shader_parameter("emission_energy", 1.0)
	elif d is BaseMaterial3D:
		d.albedo_color *= renk
	return d


## Yalnız gölge: ayakta altı, çömelmişte üç kutu (72 / 36 üçgen). Gövdenin 8 bin üçgeni her gölge diliminde yeniden çiziliyordu
static func _siluet(q: Node3D, tur: String) -> void:
	var K: Array = [[Vector3(-0.10, 0.42, 0), Vector3(0.15, 0.84, 0.17)], [Vector3(0.10, 0.42, 0.03), Vector3(0.15, 0.84, 0.17)], [Vector3(0, 1.10, 0), Vector3(0.40, 0.66, 0.24)],
		[Vector3(-0.26, 1.06, 0.03), Vector3(0.11, 0.62, 0.13)], [Vector3(0.26, 1.06, 0.03), Vector3(0.11, 0.62, 0.13)], [Vector3(0, 1.60, 0.02), Vector3(0.20, 0.30, 0.22)]]
	if tur == "comel":
		K = [[Vector3(0, 0.24, 0.04), Vector3(0.40, 0.48, 0.50)], [Vector3(0, 0.66, 0), Vector3(0.42, 0.50, 0.34)], [Vector3(0, 1.0, 0.10), Vector3(0.20, 0.28, 0.22)]]
	var st := SurfaceTool.new()
	for k: Array in K:
		var b := BoxMesh.new()
		b.size = k[1]
		st.append_from(b, 0, Transform3D(Basis(), k[0]))
	var m := MeshInstance3D.new()
	m.name = "Ist3dSiluet"
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	m.set_meta("no_bake", true)
	q.add_child(m)


static func _yon(a: Vector3, b: Vector3) -> float:
	return atan2(b.x - a.x, b.z - a.z)


static func _kisi(k: Node3D, tip: String, yer: Vector3, hedef: Vector3, p: Dictionary) -> Person:
	var q := Person.new(p)
	q.set_meta("gderi_tip", tip)
	q.set_meta("no_talk", true)
	q.position = yer
	q.rotation.y = _yon(yer, hedef)
	k.add_child(q)
	return q
