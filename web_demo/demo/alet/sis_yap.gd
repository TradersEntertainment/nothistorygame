extends SceneTree
## Sahnenin sis yoğunluğunu iki yerde birden değiştirir (ortam_<hal>.res ve isik.json'daki is_sis.w: ikisi aynı olmazsa ışık payı kayar).
## Kullanım: -s alet/sis_yap.gd -- gunduz 0.0010
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var hal := a[0]
	var y := a[1].to_float()
	var yol := "res://pismis/ortam_%s.res" % hal
	var o: Environment = load(yol)
	var eski := o.fog_density
	o.fog_density = y
	print("SIS ", hal, " ", eski, " -> ", y, " hata=", ResourceSaver.save(o, yol, ResourceSaver.FLAG_COMPRESS))
	var t := FileAccess.get_file_as_string("res://pismis/isik.json")
	var r := RegEx.new()
	r.compile("(?s)(\"%s\"\\s*:.*?\"is_sis\"\\s*:\\s*\\[(?:[^,\\]]*,){3}\\s*)[-0-9.e]+" % hal)
	var m := r.search(t)
	if m == null:
		push_error("isik.json: is_sis bulunamadi")
	else:
		FileAccess.open("res://pismis/isik.json", FileAccess.WRITE).store_string(t.substr(0, m.get_end(1)) + str(y) + t.substr(m.get_end(0)))
	quit()
