extends Node
## Bölüm adlarının menüdeki yazılışı, iki dilde: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/baslik_dene.tscn

func _ready() -> void:
	for d: String in ["tr", "en"]:
		TranslationServer.set_locale(d)
		var l: PackedStringArray = []
		for n in range(1, 45):
			for ek: String in ["", "a", "b", "e", "g", "h", "l", "o", "y", "z"]:
				var k := "UI_CH%d%s_TITLE" % [n, ek.to_upper()]
				if String(TranslationServer.translate(k)) != k:
					l.append(GameMenu.chapter_title(n, "res://scenes/chapter%d%s.tscn" % [n, ek]))
		print("BASLIK %s %s" % [d, " | ".join(l)])
	get_tree().quit()
