extends "res://tests/_ist/gezi.gd"
## Deneme sokağı (ŞARTNAME §7 ikinci kanıt): v2 şehrinde on evin yerine P4'ün sağlam evleri, oyundaki gerçek dönüşümleriyle. Oyuna girmez.
##   python3 tools/ist3d/deneme.py <teslim> <ara>;  godot --headless -s tools/ist3d/cevir.gd -- ara=<ara> kok=res://tests/_ist/_deneme/
##   godot --path . res://tests/_ist/ist3d_deneme.tscn -- liste=tests/_ist/ist3d_deneme.txt shots=KLASÖR [kip3=gunduz]
const Ist3d := preload("res://scripts/world/ist/ist3d.gd")
const YER := "res://tests/_ist/_deneme/"
const SOKAK := Vector2(-291.68, -82.12)
const YON := Vector2(-0.6790227017898135, -0.7341172729571631)
## [ad, boyunca, yana, uzunluk, derinlik, ön yüz açısı] (ortak/deneme_sokagi.json); yana + = yürüyenin sağı. Yerler gerçek planın, ama oyunda bugün aynı
## yerlerde başka çeşit numaralı evler duruyor (liste planın eski bir çekilişinden). Bu yüzden ayak izine giren eski evler çıkar, kit evleri listedeki yere konur.
const EV := [["22_dukkan", 4.591, -8.348, 8, 10, 90.63], ["44_sira", 11.091, -8.277, 5, 10, 90.63], ["50_sira", 16.574, -6.716, 6, 7, 90.63],
	["9_sira", 21.579, -7.161, 4, 8, 90.63], ["13_sira", 26.084, -7.611, 5, 9, 90.63], ["32_dukkan", 5.411, 7.962, 6, 9, -89.37], ["56_sira", 10.922, 7.023, 5, 7, -89.37],
	["55_sira", 15.921, 7.078, 5, 7, -89.37], ["49_firin", 21.421, 7.139, 6, 7, -89.37], ["31_dukkan", 27.41, 8.204, 6, 9, -89.37]]

## Eski düz renkli sokak eşyasının yerine P5'in parçaları: [ad, boyunca, yana, dönüş]. Kapı önleri (ev ortası ±0,9 m) boş
const ESYA := [["kup_b", 9.3, -2.75, 40], ["sepet_a", 10.0, -2.85, 10], ["cuval_a", 12.9, -2.85, 85], ["cuval_b", 13.6, -2.75, 20], ["kup_a", 18.6, -2.75, 120], ["sepet_b", 22.9, -2.7, 200],
	["cuval_c", 26.9, -2.65, 60], ["sepet_a", 9.1, 3.05, 70], ["sepet_a", 9.65, 3.1, 160], ["kup_a", 12.5, 3.0, 10], ["cuval_a", 14.2, 3.1, 95], ["cuval_c", 17.6, 3.1, 80], ["kup_b", 19.4, 3.1, 0],
	["cuval_b", 23.4, 3.15, 140], ["ot_a", 8.7, -3.15, 0], ["ot_b", 14.4, -3.05, 60], ["ot_d", 19.3, -3.0, 20], ["ot_e", 24.0, -3.0, 90], ["ot_b", 8.6, 3.35, 200], ["ot_e", 13.4, 3.4, 80],
	["ot_d", 18.5, 3.45, 150], ["ot_a", 24.3, 3.5, 30], ["saman_a", 11.9, 1.9, 40], ["saman_c", 16.2, -1.6, 100], ["saman_a", 21.0, 2.2, 190]]

var takildi := false


func _bekle(sn := 20.0) -> void:
	await super(sn)
	if not takildi:
		takildi = true
		_tak()
		await super(sn)
	_eski_kalinti()                                                        # hücreler akışla geliyor: her kareden önce


## Zemin yüksekliği: arazi ya da üstündeki sokak kaplaması
func _zy(q: Vector2) -> float:
	var y := IstGeo.h(q.x, q.y)
	if IstMahalleDoku.aktif != null and is_instance_valid(IstMahalleDoku.aktif):
		y = maxf(y, IstMahalleDoku.aktif._zy(q.x, q.y))
	return y


## Kalkan evlerin geride kalan çizimi (damdaki tırmanma basamakları, bacalar, duvar dibi eşyası): deneme alanında zeminden 6 cm yukarıdaki eski üçgenler susar.
## Kişiler, zemin ve kit dokunulmaz. Çarpışma bu sahnede ölçülmez.
func _eski_kalinti() -> void:
	var yan := Vector2(-YON.y, YON.x)
	var orta := SOKAK + YON * 15.0
	var n_u := 0
	for n in dunya.find_children("*", "MeshInstance3D", true, false):
		var yol := String(n.get_path())
		if not yol.contains("/IstSehir/") or String(n.name).begins_with("Zemin") or n.mesh == null or (n.has_meta("deneme_kes") and n.get_meta("deneme_kes") == n.mesh):
			continue
		var x: Transform3D = n.global_transform
		var k: AABB = x * (n.mesh as Mesh).get_aabb()
		if orta.x < k.position.x - 20.0 or orta.x > k.end.x + 20.0 or orta.y < k.position.z - 20.0 or orta.y > k.end.z + 20.0 or n.visibility_range_begin > 60.0:
			continue
		var y := ArrayMesh.new()
		var kesilen := 0
		for s in n.mesh.get_surface_count():
			var d: Array = n.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = x * (d[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var kal := PackedInt32Array()
			for i in range(0, ix.size(), 3):
				var c := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0
				var r := Vector2(c.x, c.z) - SOKAK
				var b := r.dot(YON)
				var sy := r.dot(yan)
				# sokağın kendisi (duvar dibi eşyası, üstten geçen ipler) ile iki yandaki on evin ayak izi; sıranın sonundaki eski komşu ev bütün kalır
				var icte := b > -2.5 and b < 30.4 if absf(sy) < 3.0 else (b > 0.4 and b < (28.3 if sy < 0.0 else 30.5) and absf(sy) < 13.0)
				if icte and c.y > IstGeo.h(c.x, c.z) + 0.06:
					kesilen += 1
				else:
					kal.append(ix[i]); kal.append(ix[i + 1]); kal.append(ix[i + 2])
			if kal.is_empty():
				continue
			d[Mesh.ARRAY_INDEX] = kal
			y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
			var om: Material = n.get_surface_override_material(s)
			y.surface_set_material(y.get_surface_count() - 1, om if om != null else n.mesh.surface_get_material(s))
		if kesilen > 0:
			for s in n.get_surface_override_material_count():
				n.set_surface_override_material(s, null)
			n.mesh = y
			n_u += kesilen
		n.set_meta("deneme_kes", n.mesh)
	# yaşam katmanı: kalkan evlerin arasına gerili çamaşır ipi ve bezi (örnekli çizim)
	var ip := 0
	for n: MultiMeshInstance3D in dunya.find_children("Hayat_*", "MultiMeshInstance3D", true, false):
		if not (n.name.begins_with("Hayat_bez") or n.name.begins_with("Hayat_kutu")):
			continue
		var mm := n.multimesh
		for i in mm.visible_instance_count:
			var t := mm.get_instance_transform(i)
			var r := Vector2(t.origin.x, t.origin.z) - SOKAK
			if absf(r.dot(YON) - 14.0) < 17.0 and absf(r.dot(yan)) < 4.0 and t.origin.y > IstGeo.h(t.origin.x, t.origin.z) + 2.0 and t.basis.determinant() != 0.0:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
				ip += 1
	print("IST3DDENEME ip ve bez=", ip)
	print("IST3DDENEME eski kalıntı üçgen=", n_u)


func _tak() -> void:
	var se: Node = null
	for n in dunya.find_children("*", "Node3D", true, false):
		if n is IstSehir:
			se = n
	assert(se != null)
	var kok := Node3D.new()
	kok.name = "Ist3dDeneme"
	add_child(kok)
	var yan := Vector2(-YON.y, YON.x)                                      # v2'de z güneye baktığı için +yana, sokakta yürüyenin SAĞIDIR
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(YER + "liste.json"))["bolge"]["deneme"]
	var kay := {}
	for d: Dictionary in l["dugum"]:
		kay[d["ad"]] = d
	var y0 := 0.0
	var bulunan := 0
	print("IST3DDENEME eski ev çıkan=%d" % _eskiyi_kaldir(se, yan))
	for e: Array in EV:
		var c: Vector2 = SOKAK + YON * float(e[1]) + yan * float(e[2])
		var on := (yan if absf(float(e[5]) - 90.0) < 45.0 else -yan)              # +z yüzü sokağa bakar
		var y := INF                                                             # taban: cephenin ve yan duvarların en alçak arazisi (altından boşluk görünmesin)
		for i in [-0.5, 0.0, 0.5]:
			for j in [0.5, 0.0]:
				var q: Vector2 = c + YON * float(e[3]) * i + on * float(e[4]) * j
				y = minf(y, _zy(q))
		bulunan += 1
		y0 += y
		var ev := Node3D.new()
		ev.name = "ev_" + String(e[0])
		kok.add_child(ev)
		ev.global_transform = Transform3D(Basis(Vector3.UP, atan2(on.x, on.y)), Vector3(c.x, y, c.y))
		var dug := {}
		for k in ["k0", "k1", "k2", "g"]:
			var d: Dictionary = kay["%s_%s" % [ev.name, k]]
			var n := Ist3d._dugum(d, load("%sdeneme/%s.res" % [YER, d["ad"]]))
			ev.add_child(n)
			dug[k] = n
		dug["k0"].visibility_parent = dug["k0"].get_path_to(dug["k1"])
		dug["k1"].visibility_parent = dug["k1"].get_path_to(dug["k2"])
	y0 /= maxf(bulunan, 1.0)
	for e: Array in ESYA:
		var q: Vector2 = SOKAK + YON * float(e[1]) + yan * float(e[2])
		var nx := Vector3(1.0, _zy(q + Vector2(0.5, 0)) - _zy(q - Vector2(0.5, 0)), 0.0)
		var nz := Vector3(0.0, _zy(q + Vector2(0, 0.5)) - _zy(q - Vector2(0, 0.5)), 1.0)
		var up := nz.cross(nx).normalized()
		var fz := Vector3(sin(deg_to_rad(float(e[3]))), 0, cos(deg_to_rad(float(e[3])))).slide(up).normalized()
		for a in ["esya_" + String(e[0]), "esya_temas_" + String(e[0])]:
			var n := Ist3d._dugum(kay[a], load("%sdeneme/%s.res" % [YER, a]))
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not a.contains("temas") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(n)
			n.global_transform = Transform3D(Basis(up.cross(fz), up, fz), Vector3(q.x, _zy(q) + (0.004 if a.contains("temas") else 0.0), q.y))
	# kapanma haritası sokak çerçevesinde: −z boyunca, +x sokağın sağı
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(YER + "dunya_deneme.json"))
	var host := Transform3D(Basis(Vector3(yan.x, 0, yan.y), Vector3.UP, Vector3(-YON.x, 0, -YON.y)), Vector3(SOKAK.x, y0, SOKAK.y))
	var kx := 1.0 / (float(b["x"][1]) - float(b["x"][0]))
	var kz := 1.0 / (float(b["z"][1]) - float(b["z"][0]))
	var yerel := Transform3D(Basis(Vector3(kx, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, kz)), Vector3(-float(b["x"][0]) * kx, 0.0, -float(b["z"][0]) * kz))
	var im := Image.new()
	im.load(ProjectSettings.globalize_path(YER + "dunya_deneme.png"))
	var tx := ImageTexture.create_from_image(im)
	for ad in Ist3d.GOLGELENDIRICI:
		var m := Ist3d.malzeme(ad) as ShaderMaterial
		m.set_shader_parameter("ist_dunya", tx)
		m.set_shader_parameter("ist_dunya_xf", Projection(yerel * host.affine_inverse()))
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	Ist3d.saat("gunduz", dunya.get_node("Gok") as WorldEnvironment, dunya.get_node("Gunes") as DirectionalLight3D, true)
	print("IST3DDENEME takilan=%d y0=%.2f" % [bulunan, y0])


## Kit evlerinin ayak izine giren eski evleri hücre listesinden ve model çoklu ağlarından çıkarır; dönen: kaç ev
func _eskiyi_kaldir(se: Node, yan: Vector2) -> int:
	var cikan := 0
	var girer := func(o: Vector3, v: int) -> bool:
		var r := Vector2(o.x, o.z) - SOKAK
		var b := r.dot(YON)
		var s := r.dot(yan)
		var dm := IstEvler.dims(v) if v >= 0 else Vector3(5, 5, 8)
		for e: Array in EV:
			if absf(b - float(e[1])) < (dm.x + float(e[3])) * 0.5 - 0.3 and absf(s - float(e[2])) < (dm.z + float(e[4])) * 0.5 - 0.3:
				return true
		return false
	for h: Dictionary in se._cells0:
		var degisti := false
		for key: String in h["groups"]:
			if not key.begins_with("ev|"):
				continue
			var kal: Array = []
			for xf: Transform3D in h["groups"][key]:
				if girer.call(xf.origin, int(key.split("|")[1])):
					cikan += 1
					degisti = true
				else:
					kal.append(xf)
			h["groups"][key] = kal
		if degisti and h["up"]:
			se._cell_down(h)
			se._cell_up(h)
	for n: MultiMeshInstance3D in se.find_children("*", "MultiMeshInstance3D", true, false):       # model evler (ev_model.gd)
		var mm := n.multimesh
		if mm == null or mm.mesh == null or mm.mesh.get_aabb().size.y < 2.0:
			continue
		for i in mm.instance_count:
			if girer.call((n.global_transform * mm.get_instance_transform(i)).origin, -1):
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -500, 0)))
	return cikan
