extends Node3D
## G-MODEL: önce/sonra karşılaştırma. Kum ovasında (oyunun zemini, güneşi, ortak görünümü) bugünkü varlık ile yeni
## .glb modeller yan yana; Props.model malzemeleri oyunun toon + kontur üslubuna çevirir. Her model en uzun yatay
## boyu "boy" metre olacak biçimde ölçeklenir ve tabanı zemine oturur.
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 1920x1080 res://tests/_model/karsilastir.tscn --
##   eski=top modeller=tripo/top1,tripo/top2a boy=2.6 kareler=/root/is/model/top  (eksen=y: boy yükseklik olur)
## Çıktı: MODELKARE satırları (üçgen, kutu) ve kareler (göz hizası, yakın 3/4, tepeden).

const Props := preload("res://scripts/level/props.gd")

var _kam: Camera3D


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var eski := _arg("eski", "top")
	var modeller := _arg("modeller", "").split(",", false)
	var boy := float(_arg("boy", "2.6")) if _arg("boy", "") != "oto" else 2.6
	var dir := _arg("kareler", "/root/is/model/kare")
	DirAccess.make_dir_recursive_absolute(dir)
	var ara := boy * 1.6
	var x := 0.0
	var dugumler: Array = []
	if eski != "" and KumKatalog.var_mi(eski):
		var k := KumKatalog.kur(self, eski)
		k.position = Vector3(x, 0, 0)
		dugumler.append(["eski_" + eski, k])
		x += ara
	elif eski != "":
		# v2 kataloğu (IstSehir.catalog_all): kurucu kendi varsayılanlarıyla, tabanı zemine, ortası x'e
		for e: Dictionary in IstSehir.catalog_all():
			if String(e["id"]) != eski:
				continue
			var h := Node3D.new()
			add_child(h)
			(e["script"] as GDScript).callv("build_" + eski, [h])
			var ab0 := _kutu(h)
			h.position = Vector3(x - (ab0.position.x + ab0.size.x * 0.5), -ab0.position.y, -(ab0.position.z + ab0.size.z * 0.5))
			dugumler.append(["eski_" + eski, h])
			ara = maxf(ara, maxf(ab0.size.x, ab0.size.z) * 1.2)
			x += ara
			break
	# boy=oto: yeni modeller eskisinin boyuna (yatay en uzun, eksen=y ise yükseklik) ölçeklenir
	if _arg("boy", "") == "oto" and not dugumler.is_empty():
		var ab_e := _kutu(dugumler[0][1])
		boy = ab_e.size.y if _arg("eksen", "") == "y" else maxf(ab_e.size.x, ab_e.size.z)
		ara = maxf(ara, boy * 1.3)
	for ad: String in modeller:
		var n := Props.model(self, ad, Vector3.ZERO)
		if n == null:
			print("MODELKARE yok ad=%s" % ad)
			continue
		var ab := _kutu(n)
		var olc := boy / (ab.size.y if _arg("eksen", "") == "y" else maxf(ab.size.x, ab.size.z))
		n.scale = Vector3.ONE * olc
		_kontur_olcek(n, olc)
		ab = _kutu(n)
		n.position = Vector3(x - (ab.position.x + ab.size.x * 0.5), -ab.position.y, -(ab.position.z + ab.size.z * 0.5))
		dugumler.append([ad.get_file(), n])
		x += ara
	for d: Array in dugumler:
		var n: Node3D = d[1]
		var ab := _kutu(n)
		print("MODELKARE ad=%s ucgen=%d kutu=%.2fx%.2fx%.2f taban_y=%.3f" % [d[0], _ucgen(n), ab.size.x, ab.size.y, ab.size.z, ab.position.y])
	_kam = Camera3D.new()
	_kam.fov = 50.0
	add_child(_kam)
	var orta := Vector3((x - ara) * 0.5, 0.8, 0)
	var genis := maxf(x, 4.0)
	await _cek(dir, "1_goz_hizasi", orta + Vector3(-genis * 0.25, 0.9, genis * 0.9 + 3.0), orta + Vector3(0, 0.1, 0))
	await _cek(dir, "2_tepeden", orta + Vector3(-genis * 0.3, genis * 0.8 + 4.0, genis * 0.7 + 3.0), orta)
	for d: Array in dugumler:
		var n: Node3D = d[1]
		var ab := _kutu(n)
		var c := ab.get_center()
		var r := maxf(ab.size.length() * 0.75, 1.5)
		await _cek(dir, "3_yakin_%s" % String(d[0]).replace("/", "_"), c + Vector3(r * 0.8, r * 0.35 + 0.3, r * 0.9), c)
	print("MODELKARE BITTI")
	get_tree().quit(0)


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef, Vector3.UP)
	_kam.make_current()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() == "headless":
		return
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))


## Kontur (next_pass, grow) nesne uzayında büyür: ölçeklenen modelde kalınlık ölçekle büyümesin
func _kontur_olcek(n: Node3D, olc: float) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as BaseMaterial3D
			if m == null or m.next_pass == null:
				continue
			var k := (m.next_pass as BaseMaterial3D).duplicate() as BaseMaterial3D
			k.grow_amount = k.grow_amount / olc
			m.next_pass = k


func _kutu(n: Node3D) -> AABB:
	var ab := AABB()
	var ilk := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.visible or mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab


func _ucgen(n: Node3D) -> int:
	var t := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := (c as MeshInstance3D).mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var ix = a[Mesh.ARRAY_INDEX]
			t += (ix.size() if ix != null and ix.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t
