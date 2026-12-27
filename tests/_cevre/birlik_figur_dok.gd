extends Node
## Birlik figürünü pişirir ve dosyaya döker: C:/oyun/arac/figur_ciz.py bunlardan ekran kartı ve kare bileti olmadan resim çizer.
## SURE=300 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/birlik_figur_dok.tscn dok=D:/oyun_gecici/kum/fig [figur=0,1,4] [klip=D:/…/klip.json]
## klip.json: {"ad": tarif} (birlik_figur.gd TEMEL biçiminde): duruş denemeleri tek koşuda; yalnız "dur" ve bunlar pişer ("hepsi" yazılırsa bütün klipler de)
## Döker: <n>.json (klipler, dizi boyları), <n>.bin (ağlar ve kemik satırları), <n>.png (gövdenin dokusu)
const Figur := preload("res://scripts/kum/birlik_figur.gd")
const GDeriPisir := preload("res://scripts/npc/g_deri_pisir.gd")
const TANIM := [{"model": "asker_yeniceri_mavi", "silah": "yay"}, {"model": "asker_yeniceri_mavi", "silah": "kilic_kalkan"}, {"model": "asker_yeniceri_mavi", "silah": "mizrak"},
	{"model": "fr_piyade", "silah": "tufek:fr_tufek+sungu"}, {"model": "sipahi", "silah": "kilic"}, {"model": "asker_yeniceri", "silah": "tufek:fitilli_tufek"},
	{"model": "fr_piyade3", "silah": "tufek:fr_tufek+sungu"}, {"model": "fr_subay", "silah": "kilic"}]


func _ready() -> void:
	var yer := ""
	var klip := {}
	var sec := range(TANIM.size())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dok="):
			yer = a.substr(4)
		elif a.begins_with("figur="):
			sec = Array(a.substr(6).split(",")).map(func(x: String) -> int: return int(x))
		elif a.begins_with("klip="):
			klip = JSON.parse_string(FileAccess.get_file_as_string(a.substr(5)))
	Props.outlines = false
	DirAccess.make_dir_recursive_absolute(yer)
	await get_tree().process_frame
	await get_tree().process_frame
	for no: int in sec:
		var t0 := Time.get_ticks_msec()
		var tn: Dictionary = (TANIM[no] as Dictionary).merged(({"klip": klip} if "hepsi" in OS.get_cmdline_user_args() else {"klip": klip, "yalniz": klip.keys()}) if not klip.is_empty() else {})
		var ham: Dictionary = await Figur._pisir(tn, false)
		if ham.is_empty():
			print("FIGURDOK FAIL %s" % TANIM[no])
			continue
		var f := FileAccess.open("%s/%d.bin" % [yer, no], FileAccess.WRITE)
		var bas := {"tanim": TANIM[no], "gen": ham["gen"], "boy": ham["boy"], "klip": ham["klip"], "govde": ham["govde"], "aglar": []}
		for a: Array in ham["aglar"]:
			(bas["aglar"] as Array).append([(a[0] as PackedVector3Array).size(), (a[6] as PackedInt32Array).size()])
			f.store_buffer((a[0] as PackedVector3Array).to_byte_array())
			f.store_buffer((a[1] as PackedVector3Array).to_byte_array())
			f.store_buffer((a[2] as PackedColorArray).to_byte_array())
			f.store_buffer((a[3] as PackedVector2Array).to_byte_array())
			f.store_buffer((a[4] as PackedFloat32Array).to_byte_array())
			f.store_buffer((a[5] as PackedFloat32Array).to_byte_array())
			f.store_buffer((a[6] as PackedInt32Array).to_byte_array())
		f.store_buffer(ham["piksel"])
		f.close()
		var j := FileAccess.open("%s/%d.json" % [yer, no], FileAccess.WRITE)
		j.store_string(JSON.stringify(bas))
		j.close()
		var m := GDeriPisir.malzeme(Figur._model(TANIM[no])) as BaseMaterial3D
		var im: Image = m.albedo_texture.get_image() if m != null and m.albedo_texture != null else null
		if im != null:
			im = im.duplicate()
			if im.is_compressed():
				im.decompress()
			im.save_png("%s/%d.png" % [yer, no])
		print("FIGURDOK %d %s ms=%d ucgen=%s satir=%d klip=%d doku=%s" % [no, TANIM[no], Time.get_ticks_msec() - t0, (bas["aglar"] as Array).map(func(x: Array) -> int: return int(x[1]) / 3), ham["boy"], (ham["klip"] as Dictionary).size(), im != null])
	print("FIGURDOK BITTI")
	get_tree().quit()
