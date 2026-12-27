extends Node
## 17o→18 kıyı yolu yol ağında var mı: ordugâhtan köprü başına at ve yaya yolu, boyu ve yolun eksenine uzaklığı.
##   SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_halic_ag.tscn
const AG := preload("res://scripts/acikdunya/yol_agi.gd")
const Yol := preload("res://scripts/acikdunya/halic_yolu.gd")


func _ready() -> void:
	var a := AG.new()
	a.kur(load("res://scripts/acikdunya/yol_kaynak.gd").kiyi_yolu((load("res://scripts/acikdunya/yol_veri_eski.res") as Resource).get_meta("ag")))
	a.taraf_ayarla("osmanli")
	# 17o'da son 200 m koydur (kapı kapalı): tarif içeriden dolaşır, yine de yol bulur
	var ic: Dictionary = a.yol_bul(Vector2(Yol.eksen_x(-620.0), -620.0), a.yer("kopru"), "at")
	print("AGYOL 18 kapali konak>kopru tam=%s boy=%.0f" % [ic.get("tam"), ic.get("boy", 0.0)])
	a.kapi_ayarla("kopru", true)
	for kip: String in ["at", "yaya"]:
		for uc: Array in [[-1106.0, -140.0], [-1106.0, -620.0], [-620.0, -140.0]]:
			var r: Dictionary = a.yol_bul(Vector2(Yol.eksen_x(uc[0]), uc[0]), Vector2(Yol.eksen_x(uc[1]), uc[1]), kip)
			var pl: PackedVector2Array = r.get("nokta", PackedVector2Array())
			var enb := 0.0
			var yer := 0.0
			for i in pl.size() - 1:
				for k in 10:
					var q := pl[i].lerp(pl[i + 1], k / 10.0)
					var u := absf(q.x - Yol.eksen_x(q.y))
					if u > enb:
						enb = u
						yer = q.y
			print("AGYOL %s %s>%s tam=%s boy=%.0f sure=%.0f nokta=%d sapma=%.1f (z %.0f) kapali=%s" % [kip, uc[0], uc[1], r.get("tam"), r.get("boy", 0.0), r.get("sure", 0.0), pl.size(), enb, yer, r.get("kapali")])
	# Yolun dışından da girilip çıkılıyor: vadi ordugâhı, kızağın tepesi, otağ, köprü
	for uc: Array in [["pinarlar", "kopru"], ["kizak_tepe", "kopru"], ["otag", "pinarlar"], ["kopru", "otag"]]:
		var r: Dictionary = a.yol_bul(a.yer(uc[0]), a.yer(uc[1]), "at")
		print("AGYOL %s>%s tam=%s boy=%.0f sure=%.0f kapali=%s" % [uc[0], uc[1], r.get("tam"), r.get("boy", 0.0), r.get("sure", 0.0), r.get("kapali")])
	print("AGYOL bitti")
	get_tree().quit()
