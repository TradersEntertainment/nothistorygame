extends Node
## Tezgâh modelinin üst yüzü kaç metrede? Üstüne konan eşya havada mı durur, gömülür mü (P2, 28 Aralık)

func _ready() -> void:
	const G := preload("res://scripts/world/gmodel.gd")
	for c: float in [0.9, 1.0, 1.1, 1.2]:
		var h: Dictionary = G.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": c})
		var s := ""
		for z: float in [-0.3, -0.14, 0.0, 0.12, 0.3]:
			for x: float in [-0.6, -0.2, 0.2, 0.6]:
				# 90 derece çevrilmiş konuyor: dünya (x, z) = yerel (-z, x)
				s += " %.3f" % G.yuzey_y("ordugah_tezgah", h, -z, x, 3.0)
			s += " |"
		print("TEZGAH carpan=", c, " kutu=", G.donusum("ordugah_tezgah", h) * G.kutu("ordugah_tezgah"), s)
	get_tree().quit()
