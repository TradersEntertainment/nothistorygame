extends Node
## HIZ (yükleme/şehir listeleri) eşdeğerlik sınaması: bassiz.sh res://tests/_cevre/hizyuk_bassiz.tscn
var ch: Node = self
var hud: Hud
var pl: Player


func _ready() -> void:
	_kabza()
	_arazi()
	_yarasa()
	await _hud()
	_onden()
	_kuslar()
	print("SINAV BITTI ", Time.get_ticks_msec())
	get_tree().quit()


func _arazi() -> void:
	var d = load("res://scripts/world/ist/dunya.gd").new()
	d._col_shape = CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = d.COL_N + 1
	hm.map_depth = d.COL_N + 1
	d._col_shape.shape = hm
	IstGeo.duzle(Vector2(60, -30), 14.0, 9.5)
	var p := Vector3(0, 0, 0)
	d.carpisma_yenile(p)
	var k := 0
	for kay: Vector3 in [Vector3(71, 0, 40), Vector3(-131, 0, 9), Vector3(3, 0, -201), Vector3(0, 0, 900)]:
		p += kay
		k += 1
		if k == 2:
			IstGeo.duzle(Vector2(p.x, p.z), 20.0, 21.0)      # araya kayıt girerse bütünüyle hesaplanmalı
		var u0 := Time.get_ticks_usec()
		d.carpisma_yenile(p)
		var u1 := Time.get_ticks_usec()
		var hizli: PackedFloat32Array = d._col_veri.duplicate()
		d._col_surum = -7
		d.carpisma_yenile(p)
		var tam: PackedFloat32Array = d._col_veri.duplicate()
		var ortak: int = maxi(0, 161 - absi(roundi(kay.x / 2.0))) * maxi(0, 161 - absi(roundi(kay.z / 2.0)))
		print("SINAV arazi kay=%s ayni=%s hm=%s farkli_yukseklik=%s ortak_nokta~%d/25921" % [kay, hizli.to_byte_array() == tam.to_byte_array(), hm.map_data == tam, tam[0] != tam[25920], ortak])
	d._col_shape.free()
	d.free()


func _eski_olc(w: Node3D, zc: float, K: float) -> Array:
	var ps := PackedVector2Array()
	for c in w.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := mi.transform
		var pp: Node = mi.get_parent()
		while pp != w and pp is Node3D:
			xf = (pp as Node3D).transform * xf
			pp = pp.get_parent()
		xf = w.transform * xf
		var f := mi.mesh.get_faces()
		for i in f.size():
			f[i] = xf * f[i]
		for i in range(0, f.size(), 3):
			for d in 5:
				var z0 := zc + K * (d - 2) * 0.5
				for j in 3:
					var a := f[i + j]
					var b := f[i + (j + 1) % 3]
					if (a.z - z0) * (b.z - z0) < 0.0:
						var q := a.lerp(b, (z0 - a.z) / (b.z - a.z))
						ps.append(Vector2(q.x, q.y))
	if ps.size() < 12:
		return []
	var lo := ps[0]
	var hi := ps[0]
	for q in ps:
		lo = lo.min(q)
		hi = hi.max(q)
	var m := (lo + hi) * 0.5
	var r := PackedFloat32Array()
	for q in ps:
		r.append(q.distance_to(m))
	r.sort()
	return [Vector3(m.x, m.y, zc), r[int(r.size() * 0.75)]]

func _kabza() -> void:
	var K = load("res://scripts/npc/kavrama.gd")
	for ad: String in ["kurek", "supurge", "kazma"]:
		var g := str(K.arac_model({"kurek": "shovel", "supurge": "broom", "kazma": "pick"}[ad])[0])
		if g == "":
			print("SINAV kabza %s modelsiz" % ad); continue
		var w := Node3D.new()
		w.transform = Transform3D(Basis.from_euler(Vector3(1.1, 0.4, -0.2)).scaled(Vector3.ONE * 0.93), Vector3(0.01, 0.2, -0.05))
		add_child(w)
		w.add_child((load("res://assets/models/g/esya/%s.glb" % g) as PackedScene).instantiate())
		var ayri := 0
		var dolu := 0
		for i in range(-12, 13):
			var e := _eski_olc(w, i * 0.06, K.KABZA_YARI)
			var y: Array = K._kabza_olc(w, i * 0.06)
			dolu += int(not e.is_empty())
			ayri += int(e != y)
		w.rotation.y += 0.3
		ayri += int(_eski_olc(w, 0.02, K.KABZA_YARI) != K._kabza_olc(w, 0.02))
		print("SINAV kabza %s (%s) ayri=%d dolu=%d/25" % [ad, g, ayri, dolu])
		w.queue_free()


func _hud() -> void:
	hud = Hud.new()
	add_child(hud)
	pl = Player.new()
	add_child(pl)
	await get_tree().process_frame
	var h := hud
	var ayri := 0
	for t: String in ["[E] Hasırı ser (0/8)", "Uzun bir hedef yazısı: caddenin sonundaki yanık eve git, içeridekini bul ve kapıya kadar sırtında taşı, sonra geri dön\n· bir\n· iki", "Kısa"]:
		h.set_objective(t)
		for k in 4:
			await get_tree().process_frame
			h.set_objective(t)
		var a := [h._objective.text, h._objective_box.size, h._objective_box.position, h._chase_box.position]
		h._hedef_son = "\u0001"
		h.set_objective(t)
		ayri += int(a != [h._objective.text, h._objective_box.size, h._objective_box.position, h._chase_box.position])
		h.set_qte(t)
		for k in 6:
			await get_tree().process_frame
			h.set_qte(t)
		var b := [h._qte.size, h._qte.position, h._qte.custom_minimum_size, h._qte_ayni]
		for k in 3:
			h._qte_girdi = []
			await get_tree().process_frame
			h.set_qte(t)
		var c := [h._qte.size, h._qte.position, h._qte.custom_minimum_size]
		ayri += int(b.slice(0, 3) != c)
		print("SINAV hud ayri=%d qte=%s atlandi=%d" % [ayri, b.slice(0, 2), b[3]])
	h.set_qte("")
	h.set_objective("")


func _onden() -> void:
	var G = load("res://scripts/npc/g_deri.gd")
	var L = load("res://scripts/npc/onden_liste.gd")
	var once: Array = G._sahne.keys()
	var eksik: Array = []
	for b: String in L.KISI:
		G.on_yukle(L.KISI[b], [], false)
		for a: String in L.KISI[b]:
			if not G._onden.has(a) and not G._sahne.has(a):
				eksik.append(a)
	print("SINAV onden tutulan=%d eksik=%s cesit_ayni=%s" % [G._onden.size(), eksik, once == G._sahne.keys()])
	var sahte := Node.new()
	sahte.scene_file_path = "res://scenes/chapter1.tscn"
	L.yukle(sahte)
	sahte.free()
	print("SINAV onden bosaldi=%s" % G._onden.is_empty())
	print("SINAV ikiz %s %s" % [G.Esleme.guncel(pl._me_model(0)), G.Esleme.guncel(pl._me_model(1))])


func _yarasa() -> void:
	EdirneInterlude._bat_hazirla()
	var d: ImageTexture = EdirneInterlude._bat_doku()
	print("SINAV yarasa ayni=%s is=%d kutu=%d" % [d.get_image().get_data() == EdirneInterlude._bat_resmi().get_data(), EdirneInterlude._bat_is, EdirneInterlude._bat_kutu.size()])


func _kuslar() -> void:
	print("SINAV dudak dil=%s dizin=%d" % [LipSync._dil, LipSync._dizin.size()])
	Audio.sfx("cloth")
	Audio.sfx("sword_hit")
	print("SINAV sfx ", Audio._sfx_tek)
