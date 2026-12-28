extends Node3D
## KOD İMZASI KIYASI (arac/imza_kiyas.sh): eski bir kaydın betikleriyle verilen kişileri ve figürleri üretir; araç aynı imzayı taşıyan iki kaydın
## diske yazdıklarını bayt bayt karşılaştırır. Eski kayıtlarda olmayan betik ve işlevler atlanır (preload yok).
##   --birlik=1    dört birlik figürü      --kar=<sayı>   KARIŞTIR: sıra ters, rastgele tohum başka, önce bir sürü düğüm açılır (pişen ağ yine aynı mı)
##   --model=a,b   kişiler, figüran boylarının hepsinde      --figur=<liste.json>   kalabalık anahtarları (isit.gd _figur ile aynı biçim)
var _t0 := Time.get_ticks_msec()


func _arg(ad: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % ad):
			return a.get_slice("=", 1)
	return ""


func _var(yol: String) -> Variant:
	return load(yol) if ResourceLoader.exists(yol) else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := Camera3D.new()
	c.position = Vector3(0, 1.6, 7)
	add_child(c)
	c.current = true
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 30, 0)
	add_child(l)
	Engine.max_fps = 0
	for i in 20:
		await get_tree().process_frame
	var GD: Variant = _var("res://scripts/npc/g_deri.gd")
	var bellek: Variant = _var("res://scripts/npc/model_bellek.gd")
	var n := 0
	for ad in _arg("model").split(",", false):
		var kisiler: Array[Node3D] = []
		seed(7)
		for b in 5:
			var p := Person.new({"coat": Color("6a4a3a"), "hat": "", "n": 40 + b, "child": false})
			p.set_meta("no_talk", true)
			p.set_meta("gderi_model", ad)
			p.set_meta("gderi_sabit", true)
			p.position = Vector3(b * 40.0, 0, 0)
			add_child(p)
			GD.hemen(p)
			var g = p.get_node_or_null("GDeri")
			if g == null or g.model == null:
				print("KIYAS giyilemedi ", ad)
				p.queue_free()
				break
			p.scale = Vector3.ONE * [0.94, 0.97, 1.0, 1.03, 1.06][b]
			p.position = Vector3(b * 1.1 - 2.2, 0, 0)
			kisiler.append(p)
			if g.has_method("_sark_profil"):      # hiç kare geçmeden: poz her koşuda aynı
				seed(7)
				g._sark_profil()
		for i in 6:
			await get_tree().process_frame
		if bellek != null and kisiler.size() == 5:
			bellek._topla(ad)
		for p in kisiler:
			p.queue_free()
		n += 1
		await get_tree().process_frame
	if _arg("figur") != "":
		n += _figur(_arg("figur"))
	if _arg("birlik") != "":
		n += await _birlik()
	for i in 20:
		await get_tree().process_frame
	print("KIYAS bitti %d %.1f sn" % [n, (Time.get_ticks_msec() - _t0) / 1000.0])
	get_tree().quit()


## Birlik figürü bellekte pişer, içeriği olduğu gibi yazılır
func _birlik() -> int:
	var B: Variant = _var("res://scripts/kum/birlik_figur.gd")
	if B == null:
		return 0
	DirAccess.make_dir_recursive_absolute("user://birlik_onbellek")
	var no := 0
	for t: Array in [["asker_yeniceri_mavi", "yay"], ["azap3a", "mizrak"], ["osm_sarikli_er", "kilic_kalkan"], ["biz_muhafiz", "kilic"]]:
		seed(7)
		var ham: Dictionary = await B._pisir({"model": t[0], "silah": t[1]}, false)
		var f := FileAccess.open("user://birlik_onbellek/kiyas_%d.bin" % no, FileAccess.WRITE)
		f.store_var(ham)
		f.close()
		no += 1
	return no


func _figur(yol: String) -> int:
	var liste: Array = JSON.parse_string(FileAccess.get_file_as_string(yol))
	var kar := int(_arg("kar"))
	if kar > 0:
		liste.reverse()
		for i in kar * 1000:      # düğüm kimlikleri ve adları kayar
			var x := Node3D.new()
			add_child(x, false)
			if i % 3 == 0:
				x.free()
		OS.delay_msec(kar * 137)
	for k: String in liste:
		seed(7 + kar * 1013)
		var a := k.split("|")
		var r := Color(a[1])
		match a[0]:
			"O":
				if a[3].begins_with("tool:"):
					a.remove_at(a.size() - 1)
				Crowd.ottoman(r, a[2], a[3], a[4], a[5] if a.size() > 5 else "")
			"B":
				Crowd.byzantine(r, a[2], a[3])
			"C":
				Crowd.civilian(r, a[2], a[3], a[4] if a.size() > 4 else "")
	for k: String in Crowd._meshes:      # dosya adından hangi figür olduğu bulunsun
		print("KIYASAD ", String(Crowd._cache_path(k)).get_file().get_basename(), " ", k)
	return liste.size()
