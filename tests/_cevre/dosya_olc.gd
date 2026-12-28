extends Node
## ÖLÇÜM: bölümün açılışta diskten okuduğu dosyalar ve süreleri.
##   --yaz=<dosya> --bolum=5   bölümü açar, açılınca bellekteki kaynakların yolunu dosyaya yazar (menüde zaten bellekte olanlar hariç)
##   --oku=<dosya> [--kosut]   listedekileri sırayla (ya da iş parçacıklarında birlikte) yükler, süreyi yazar. Yayın motoruyla, pencereli koş
const KOK := "res://assets/"
const UZ := ["glb", "scn", "res", "tres", "jpg", "png", "exr", "ogg", "mp3", "wav", "webp", "gltf", "obj"]


func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--"):
			a[s.get_slice("=", 0)] = s.get_slice("=", 1) if s.contains("=") else ""
	get_tree().set_deferred("current_scene", null)      # bölüm değişince bu düğüm silinmesin
	await get_tree().process_frame
	await get_tree().process_frame
	if a.has("--yaz"):
		await _yaz(String(a["--yaz"]), String(a["--bolum"]))
	else:
		await _oku(String(a["--oku"]), a.has("--kosut"))
	get_tree().quit()


func _tara(d: String, o: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(d):
		var ad := f.trim_suffix(".import").trim_suffix(".remap")
		if ad.get_extension().to_lower() in UZ and not o.has(d + ad) and ResourceLoader.has_cached(d + ad):
			o.append(d + ad)
	for k in DirAccess.get_directories_at(d):
		_tara(d + k + "/", o)


func _yaz(yol: String, b: String) -> void:
	var gs := get_node("/root/GameState")
	var H := load("res://scripts/veri/hazirlik.gd")
	while not H.hazir():
		await get_tree().process_frame
	var once := PackedStringArray()
	_tara(KOK, once)
	gs.deneme_kosusu = true
	gs.skip_title = true      # yoksa bölüm 1 yerine ana menü açılır
	gs.ensure_defaults_for(int(b))
	gs.change_scene("res://scenes/chapter%s.tscn" % b)
	var s: Node = null
	while s == null or not s.scene_file_path.ends_with("chapter%s.tscn" % b) or not s.is_node_ready() or gs.changing:
		await get_tree().process_frame
		s = get_tree().current_scene
	for i in 20:
		await get_tree().process_frame
	var l := PackedStringArray()
	_tara(KOK, l)
	var f := FileAccess.open(yol, FileAccess.WRITE)
	var n := 0
	for p in l:
		if not once.has(p):
			f.store_line(p)
			n += 1
	f.close()
	print("DOSYAOLC yazildi=%d menude=%d" % [n, once.size()])


func _oku(yol: String, kosut: bool) -> void:
	var l := FileAccess.get_file_as_string(yol).split("\n", false)
	var tut := []
	var sure := []
	var t0 := Time.get_ticks_usec()
	if kosut:
		for p in l:
			ResourceLoader.load_threaded_request(p, "", true)
		print("DOSYAOLC istek_ms=%d" % ((Time.get_ticks_usec() - t0) / 1000))
		for p in l:
			while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await get_tree().process_frame
			tut.append(ResourceLoader.load_threaded_get(p))
	else:
		for p in l:
			var t := Time.get_ticks_usec()
			tut.append(load(p))
			sure.append([Time.get_ticks_usec() - t, p])
	print("DOSYAOLC %s dosya=%d toplam_ms=%d" % ["kosut" if kosut else "sirayla", l.size(), (Time.get_ticks_usec() - t0) / 1000])
	sure.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for x in sure.slice(0, 25):
		print("DOSYAOLC   %6.1f ms %s" % [x[0] / 1000.0, x[1]])
	await get_tree().process_frame
