extends Node
## 15'in "fates" botundaki eşya izi denetimlerini tek tek yazar (bölüm açılmaz): hangisi tutmuyorsa adı görünür.
## bassiz.sh res://tests/_cevre/fates_dene.tscn

func _ready() -> void:
	GameState.bag.assign(["phone", "tape", "chickpeas", "cube", "cologne"])
	GameState.autotest = true
	GameState.autotest_variant = "fates"
	var c: Node = (load("res://scripts/chapter15.gd") as GDScript).new()
	c.call("_apply_autotest_setup")
	for id: String in ItemFates.items():
		var j := ItemFates.journey(id)
		print("IZ ", id, " son=", j["last"], " akibet=", j["end"], " | tolga var: ", ItemFates.trace(id).left(60), " | tolga yok: ", ItemFates.trace(id, false).left(60), " | ikisi yok: ", ItemFates.trace(id, false, false).left(60))
	print("IZ masada: ", ItemFates.trace("lighter", true, true, "lighter"), " = ", tr("UI_CH15_HATIRA_KART") % tr(Items.name_key("lighter")))
	print("IZ sorulmadi: ", ItemFates.trace("lighter", true, true, "").left(60), " = ", tr("FATE26_LIGHTER_GIUST_BACK_26").left(60))
	# Kolonya: sıkıldıysa iz sözlüktedir (Tolga dönmese de); hiç kullanılmadıysa Tolga'nın çantasındadır, o dönmeden yazılmaz
	var tamam: bool = ItemFates.trace("cologne", false) == tr("FATE26_COLOGNE_LUTFI_COLOGNE_6A")
	GameState.flags["item_log"] = []
	tamam = tamam and "COLOGNE_KEPT" in ItemFates.IZ_TOLGA and ItemFates.journey("cologne")["end"] == "kept" \
		and ItemFates.trace("cologne", true) == tr("FATE26_COLOGNE_KEPT") and ItemFates.trace("cologne", false) == ""
	print("IZ kolonya cantada: tolga var=", ItemFates.trace("cologne", true).left(40), " | tolga yok='", ItemFates.trace("cologne", false), "'")
	print("IZ ", "GECTI" if tamam else "KALDI")
	c.free()
	get_tree().quit()
