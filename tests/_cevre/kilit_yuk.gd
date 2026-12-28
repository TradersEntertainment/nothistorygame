extends Node
## Hangi dosya türü iş parçacığında okunurken ana işten çizim sunucusunu boşaltmasını bekliyor (28 Aralık kilitlenme avı)? Önden okunan bütün
## dosyalar (veri/onden_dosya.json) tek tek istenir; ana iş 1,2 sn hiç boşaltmadan yoklar. "BEKLER": düz load() ya da düz görev beklemesi kilitler.
##   bassiz.sh res://tests/_cevre/kilit_yuk.tscn [-- süzgeç]
func _ready() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/veri/onden_dosya.json"))
	var l := {}
	_topla(d, l)
	var y: Array = l.keys()
	y.sort()
	var suz := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 and not OS.get_cmdline_user_args()[0].begins_with("--") else ""
	var say := {}
	var bekler := 0
	for p: String in y:
		if (suz != "" and not p.contains(suz)) or not ResourceLoader.exists(p) or ResourceLoader.has_cached(p):
			continue
		RenderingServer.force_sync()
		if ResourceLoader.load_threaded_request(p) != OK:
			continue
		# durum sorusu ana işte kuyruğu boşaltır (yalnız istenen dosya için): onun yerine önbelleğe düşmesine bakılır
		var son := Time.get_ticks_msec() + 1200
		while Time.get_ticks_msec() < son and not ResourceLoader.has_cached(p):
			OS.delay_usec(200)
		var tur := p.get_extension()
		if not say.has(tur):
			say[tur] = [0, 0]
		say[tur][0] += 1
		if not ResourceLoader.has_cached(p):
			var t := Time.get_ticks_msec()
			ResourceLoader.load_threaded_get(p)
			bekler += 1
			say[tur][1] += 1
			print("BEKLER ", p, " bosaltinca ", Time.get_ticks_msec() - t, " ms")
		else:
			ResourceLoader.load_threaded_get(p)
	print("KILITYUK toplam=", y.size(), " bekleyen=", bekler, " tur=", say)
	get_tree().quit()


func _topla(v: Variant, l: Dictionary) -> void:
	if v is String and (v as String).begins_with("res://"):
		l[v] = true
	elif v is Array:
		for a: Variant in v:
			_topla(a, l)
	elif v is Dictionary:
		for k: Variant in v:
			_topla(k, l)
			_topla(v[k], l)
