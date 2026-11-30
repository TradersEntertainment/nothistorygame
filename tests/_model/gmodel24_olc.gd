extends Node3D
## G24: v2 anıtının bugünkü kurucusu (lod 0, v2 ölçeği k) ile G-modeli yan yana. Kurucunun GÖVDE ayak izini ölçer
## (yüksekliği < 0,6 m olan zemin parçaları — döşeme, kaldırım, avlu tabanı — hariç) ve modeli o ize oturtur.
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_model/gmodel24_olc.tscn --
##   ids=aya_irini,sergios kareler=DIR [on=+z] [yalniz_olc=1]
## Çıktı: GMOLC satırları (kimlik, k, gövde ayak izi x/z, yükseklik, model kutusu) ve kareler (önden = yerel −z yanı,
## yandan, tepeden; solda bugünkü, sağda model).

var _kam: Camera3D


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var ids := _arg("ids", "").split(",", false)
	var dir := _arg("kareler", "")
	var yalniz := _arg("yalniz_olc", "0") == "1"
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	_kam.fov = 50.0
	_kam.far = 4000.0
	add_child(_kam)
	var by := {}
	for e: Dictionary in IstSehir.catalog_all():
		by[String(e["id"])] = e
	if _arg("dort", "0") == "1":
		# yalnız model, kendi ekseninde (dönüşsüz), dört yandan: _a (−z'den), _b (+x'ten), _c (+z'den), _d (−x'ten)
		for id: String in ids:
			var es0: Dictionary = GModelEsleme.kayit(id)
			var hn0 := Node3D.new()
			add_child(hn0)
			var m0 := GModel.kur(hn0, String(es0.get("ad", id)), {"uyum": "boy", "boy": 10.0, "on": "-z"}, 0)
			if m0 == null:
				continue
			var mb0 := _kutu(hn0, 0.0)
			var c0 := Vector3(0, mb0.size.y * 0.45, 0)
			var R0 := maxf(mb0.size.x, mb0.size.z) * 1.1 + 4.0
			var yon := {"a": Vector3(0, 0, -1), "b": Vector3(1, 0, 0), "c": Vector3(0, 0, 1), "d": Vector3(-1, 0, 0)}
			for kk: String in yon:
				await _cek(dir + "/%s_y%s.png" % [id, kk], c0 + (yon[kk] as Vector3) * R0 + Vector3(0, R0 * 0.35, 0), c0)
			hn0.queue_free()
			await get_tree().process_frame
		get_tree().quit(0)
		return
	for id: String in ids:
		var es: Dictionary = GModelEsleme.kayit(id)
		var e: Dictionary = by.get(id, {})
		if id == "ayasofya":
			e = {"id": id, "mod": "v2", "data": {"gercek_olcu": Vector3(54, 40, 54)}}
		if e.is_empty():
			print("GMOLC yok id=%s" % id)
			continue
		var data: Dictionary = e["data"]
		var k := IstSehir._k2(id, data)
		var h := Node3D.new()
		h.name = "Eski_" + id
		add_child(h)
		if id == "ayasofya":
			k = IstSehir.AYA_K
			var sc := Node3D.new()
			sc.scale = Vector3.ONE * k
			h.add_child(sc)
			var off := Node3D.new()
			off.position = -ByzCity.AYA
			sc.add_child(off)
			ByzCity.aya_exterior(off)
			var inner := Node3D.new()
			inner.position = ByzCity.AYA
			off.add_child(inner)
			Ayasofya._shell_walls(inner)
			Ayasofya._narthex(inner)
			Ayasofya._apse(inner)
			Ayasofya._domes(inner)
		else:
			(e["script"] as GDScript).call("build_" + id, h, k, 0)
		var ab := _govde(h)
		var tum := _kutu(h, 0.0)
		var go: Vector3 = data.get("gercek_olcu", Vector3.ZERO)
		print("GMOLC id=%s mod=%s k=%.2f govde=%.1fx%.1f boy=%.1f merkez=(%.1f,%.1f) tum=%.1fx%.1f gercekxk=%.1fx%.1f" % [
			id, e["mod"], k, ab.size.x, ab.size.z, ab.end.y, ab.get_center().x, ab.get_center().z, tum.size.x, tum.size.z,
			go.x * k, go.z * k])
		if yalniz:
			h.queue_free()
			continue
		var ad := String(es.get("ad", id))
		var hedef := GModelEsleme.hedef(id, Vector2(ab.size.x, ab.size.z), ab.end.y)
		if _arg("on", "") != "":
			hedef["on"] = _arg("on", "")
		var gap := maxf(ab.size.x, 10.0) * 1.3 + 6.0
		var hn := Node3D.new()
		hn.position = Vector3(gap, 0, 0)
		add_child(hn)
		var m := GModel.kur(hn, ad, hedef, 0)
		if m == null:
			print("GMOLC model_yok id=%s ad=%s" % [id, ad])
			continue
		var mb := _kutu(hn, 0.0)
		print("GMOLC model id=%s ad=%s on=%s olcek=%.2f kutu=%.1fx%.1fx%.1f" % [id, ad, hedef.get("on", "-z"),
			GModel.olcek_of(m.transform), mb.size.x, mb.size.y, mb.size.z])
		var c := Vector3(gap * 0.5, maxf(ab.end.y, mb.size.y) * 0.4, 0)
		var R := gap * 0.5 + maxf(ab.size.z, mb.size.z) * 0.5 + 6.0
		if dir != "":
			await _cek(dir + "/%s_1_on.png" % id, c + Vector3(0, R * 0.35, -R * 1.25), c)
			await _cek(dir + "/%s_2_yan.png" % id, c + Vector3(R * 0.9, R * 0.45, R * 0.9), c)
			if _arg("ust", "0") == "1":
				await _cek(dir + "/%s_3_ust.png" % id, c + Vector3(0, R * 1.6, -0.01), c)
		h.queue_free()
		hn.queue_free()
		await get_tree().process_frame
	print("GMOLC BITTI")
	get_tree().quit(0)


func _cek(yol: String, kp: Vector3, hedef: Vector3) -> void:
	_kam.global_position = kp
	_kam.look_at(hedef, Vector3.UP if absf((hedef - kp).normalized().y) < 0.99 else Vector3.FORWARD)
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(yol)


## Gövde: yüksekliği 0,6 m'den büyük ağlar (döşeme, kaldırım, avlu tabanı hariç)
func _govde(n: Node3D) -> AABB:
	return _kutu(n, 0.6)


func _kutu(n: Node3D, min_h: float) -> AABB:
	var ab := AABB()
	var ilk := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.get_aabb()
		b.position -= n.global_position
		if b.size.y < min_h:
			continue
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab
