extends "res://scripts/chapter31o.gd"
## 31o'nun iskele ve nef evreleri tek başına (yıkık cadde ve Eyüp kurulmaz): düzeni hızlı sınamak için. Başsız:
##   bassiz.sh res://tests/_cevre/fetih2_nef.tscn --senaryo=<senaryo.gd> [--yalniz=nef]
## Senaryo fetih_oyna.gd'nin arayüzünü kullanır (func k(o, ch, pl)).

func _sur_kur() -> void:
	pass


func _arg(ad: String) -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--%s=" % ad):
			return x.trim_prefix("--%s=" % ad)
	return ""


func _run() -> void:
	await get_tree().process_frame
	house_ok = true
	sun_ok = true
	load("res://tests/_cevre/fetih_oyna.gd").new().basla(self, player, _arg("senaryo"), "user://f2")
	await _scaffold_phase()
	await _mats_phase()
	print("M SONUC %s sayfa=%s" % [_outcome, not _photo.is_empty()])
