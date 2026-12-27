extends Node
## Telsizle konuşan herkesin kartında arkasında yeri görünür mü (ekransız):  bassiz.sh res://tests/_cevre/telsiz_yeri_dene.tscn
## Her uzak ses (Hud.REMOTE_VOICES) ve Tolga'nın her bölüm sonucu için: resim var, açılıyor, kart düz fona düşmüyor; yeri bilinmeyen
## konuşmacıda kart eskisi gibi düz fonlu kalıyor.
const Yer := preload("res://scripts/veri/telsiz_yeri.gd")

var hata := 0


func _ready() -> void:
	var st := PortraitStudio.new()
	add_child(st)
	await get_tree().process_frame
	for k: String in Hud.REMOTE_VOICES:
		_bak(st, k, Yer.yer(k))
	GameState.chapter_outcomes[8] = "8.4"
	_bak(st, "SPK_HIKMET", "dokumhane")
	_de("8.4 sonrası Hikmet dökümhanede", Yer.yer("SPK_HIKMET") == "dokumhane")
	# Tolga'nın yeri bölüm sahnesinden okunur: sahne adı taşıyan boş düğümle
	for z: Array in [["chapter3", 2, "2.1", "kiyi_gunduz"], ["chapter3", 2, "2.2", "pazar_gunduz"], ["chapter3", 2, "2.3", "halic_gunduz"],
			["chapter5", 4, "4a.1", "ordugah_gece"], ["chapter5", 4, "4b.1", "sehir_gece"], ["chapter5", 4, "4b.3", "hucre_gece"], ["chapter8", 6, "6a.1", "ordugah_gunduz"], ["chapter8", 6, "6b.2", "sehir_gunduz"]]:
		GameState.chapter_outcomes[z[1]] = z[2]
		var s := Node.new()
		s.scene_file_path = "res://scenes/%s.tscn" % z[0]
		get_tree().root.add_child(s)
		var eski := get_tree().current_scene
		get_tree().current_scene = s
		_de("%s %s Tolga %s" % [z[0], z[2], z[3]], Yer.yer("SPK_TOLGA") == z[3])
		_bak(st, "SPK_TOLGA", z[3])
		get_tree().current_scene = eski
		s.queue_free()
	st.show_for("SPK_NIHAT", Color.WHITE, false, null, null, "")
	_de("yeri verilmeyende düz fon", st._backdrop.visible and not st._arka.visible)
	print("TELSIZYERI AUTOTEST %s hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit()


func _bak(st: PortraitStudio, k: String, yer: String) -> void:
	var yol := Yer.DIZIN % yer
	_de("%s resmi var (%s)" % [k, yer], yer != "" and ResourceLoader.exists(yol) and load(yol) is Texture2D)
	var oldu := st.show_for(k, Color.WHITE, false, null, null, yol)
	_de("%s kartı yerini gösterir" % k, oldu and st._arka.visible and not st._backdrop.visible)


func _de(ad: String, tamam: bool) -> void:
	print("  %s %s" % ["tamam" if tamam else "HATA ", ad])
	hata += 0 if tamam else 1
