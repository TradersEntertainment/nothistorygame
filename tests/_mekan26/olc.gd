extends Node3D
## G26 Faz 0: paket modellerinin ölçüm turu (tests/_model/gmodel24_olc.tscn kalıbı). Her model kendi ekseninde
## (dönüşsüz, birim ölçek) kurulur; kutu (en x, boy y, uzunluk z), oranlar, üçgen, kopuk temizliği yazılır ve dört
## yandan kare alınır (a: −z'den, b: +x'ten, c: +z'den, d: −x'ten; 2×2 tek görüntü: a b / c d).
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 800x800 res://tests/_mekan26/olc.tscn --
##   kat=ordugah,ortu | adlar=a,b  kareler=DIR
## Çıktı: M26OLC satırları, M26OLC BITTI.

var _kam: Camera3D


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	_kam.fov = 40.0
	_kam.far = 4000.0
	add_child(_kam)
	var adlar: Array = []
	var kats := _arg("kat", "").split(",", false)
	var kat := GModel.katalog()
	for ad: String in kat:
		if String((kat[ad] as Dictionary).get("kategori", "")) in kats:
			adlar.append(ad)
	for a in _arg("adlar", "").split(",", false):
		adlar.append(a)
	adlar.sort()
	for ad: String in adlar:
		var k: Dictionary = kat.get(ad, {})
		var h := Node3D.new()
		add_child(h)
		var t0 := Time.get_ticks_usec()
		var m := GModel.kur(h, ad, {"uyum": "olcek", "olcek": 10.0, "on": "-z", "gomme": 0.0}, 1)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if m == null:
			print("M26OLC yok ad=%s durum=%s" % [ad, k.get("durum", "?")])
			h.queue_free()
			continue
		var ab := GModel.kutu(ad)
		var en := ab.size.x
		var boy := ab.size.y
		var uz := ab.size.z
		var mx := maxf(en, maxf(boy, uz))
		print("M26OLC ad=%s kat=%s durum=%s ucgen=%d kutu=%.3fx%.3fx%.3f oran=%.2f:%.2f:%.2f taban_y=%.3f merkez=(%.3f,%.3f) ilk_ms=%.0f kopuk=%s" % [
			ad, k.get("kategori", "?"), k.get("durum", "?"), int(k.get("ucgen", 0)), en, boy, uz, en / mx, boy / mx, uz / mx,
			ab.position.y, ab.get_center().x, ab.get_center().z, ms, GModel.kopuk_rapor.get(ad, "0")])
		if dir != "":
			var c := Vector3(0, boy * 10.0 * 0.45, 0)
			var R := maxf(mx * 10.0, 2.0) * 1.9
			var parca: Array = []
			var yon := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
			for v: Vector3 in yon:
				parca.append(await _cek(c + v * R + Vector3(0, R * 0.3, 0), c))
			var tam := Image.create(800, 800, false, Image.FORMAT_RGB8)
			for i in 4:
				var p: Image = parca[i]
				p.convert(Image.FORMAT_RGB8)
				p.resize(400, 400)
				tam.blit_rect(p, Rect2i(0, 0, 400, 400), Vector2i((i % 2) * 400, (i / 2) * 400))
			tam.save_png(dir + "/%s.png" % ad)
		h.queue_free()
		await get_tree().process_frame
	print("M26OLC BITTI")
	get_tree().quit(0)


func _cek(kp: Vector3, hedef: Vector3) -> Image:
	_kam.global_position = kp
	_kam.look_at(hedef, Vector3.UP)
	for i in 4:
		await get_tree().process_frame
	return get_viewport().get_texture().get_image()
