extends Node
## Görüntüsüz prova, ağır dekor kurulmadan: bölümün kaynağında SADE tablosundaki satırlar boşaltılır, senaryo gerçek tuşlarla oynanır
## (fetih_sessiz.gd). Büyük savaş bölümleri görüntüsüz açılışta sınırı dolduruyordu.
##   UZUN=1 SURE=600 bassiz.sh res://tests/_cevre/fetih_hafif.tscn --bolum=30 --senaryo=C:/…/s30_tam.gd

const SADE := {      # bölüm → boşaltılacak satırlarda geçen söz
	"30": ["savas_alani.gd\").", "walls.night_assault("],
	"30o": ["savas_alani.gd\").", ".night_assault("],
}


func _ready() -> void:
	_dene.call_deferred()


func _arg(ad: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % ad):
			return a.trim_prefix("--%s=" % ad)
	return ""


func _dene() -> void:
	var b := _arg("bolum")
	var out := PackedStringArray()
	var bos := 0
	for s in FileAccess.get_file_as_string("res://scripts/chapter%s.gd" % b).split("\n"):
		for a: String in SADE.get(b, []):
			if s.contains(a) and not s.strip_edges().begins_with("#") and not s.contains("const "):
				s = s.left(s.length() - s.strip_edges(true, false).length()) + "pass"
				bos += 1
				break
		out.append(s)
	var g := GDScript.new()
	g.source_code = "\n".join(out)
	if g.reload() != OK:
		print("HAFIF derlenmedi")
		get_tree().quit()
		return
	print("HAFIF bolum=%s bos_satir=%d" % [b, bos])
	var ch: Node = load("res://scenes/chapter%s.tscn" % b).instantiate()
	ch.set_script(g)
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	while not is_instance_valid(ch.get("player")) or not is_instance_valid(ch.get("hud")):
		await get_tree().process_frame
	print("HAFIF acildi gercek=%.0f" % (Time.get_ticks_msec() / 1000.0))
	var y: Node = load("res://tests/_cevre/fetih_sessiz.gd").new()
	y.call("basla", ch, ch.get("player"), _arg("senaryo"), "C:/oyun/log/ekip/fetih/_hafif")
