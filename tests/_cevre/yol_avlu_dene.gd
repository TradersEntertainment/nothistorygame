extends Node
## Ordugâhta hiçbir iz sonradan konan katıdan (tavuk avlusunun çiti, izin üstündeki çadır) geçmesin (yol_kaynak.gd YENI_KATI). Yalnız mantık, sahne kurulmaz:
##   N=40 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yol_avlu_dene.tscn
const K := preload("res://scripts/acikdunya/yol_kaynak.gd")


func _iz(a: RefCounted, bas: Vector2, son: Vector2) -> int:
	var y: Dictionary = a.yol_bul(Vector2(30.0 - bas.x, 418.0 - bas.y), Vector2(30.0 - son.x, 418.0 - son.y))
	var iz: PackedVector2Array = y["nokta"]
	var kesti := 0
	for kati: Rect2 in K.YENI_KATI:
		var k := kati.grow(-0.1)
		for i in range(1, iz.size()):
			if k.has_point(iz[i]) or a._kutu_keser(k, iz[i - 1], iz[i]):
				kesti += 1
	print("YA iz %s > %s boy=%d nokta=%d katıdan=%d" % [bas, son, int(y["boy"]), iz.size(), kesti])
	if iz.size() < 2:      # yol bulunamadı: "geçmiyor" sayılmasın
		kesti += 1
	return kesti


func _ready() -> void:
	var t := Time.get_ticks_usec()
	var v := K._oku("eski")
	var t1 := Time.get_ticks_usec()
	var v2 := K._yeni_kati(v, K.YENI_KATI)
	print("YA ham kenar=%d yeni=%d nokta %d > %d, okuma %d ms, düzeltme %d ms" % [(v["e"] as PackedInt32Array).size() / 2, (v2["e"] as PackedInt32Array).size() / 2,
		(v["p"] as PackedVector2Array).size(), (v2["p"] as PackedVector2Array).size(), (t1 - t) / 1000, (Time.get_ticks_usec() - t1) / 1000])
	var my: Dictionary = v["meydan"]
	print("YA meydan ızgarası x %.0f..%.0f z %.0f..%.0f (1 m)" % [my["x0"], float(my["x0"]) + int(my["n"]), my["z0"], float(my["z0"]) + int(my["n"])])
	var hata := 0
	for d: Array in [["eski veri", v], ["düzeltilmiş", v2]]:
		var a: RefCounted = K.AG.new()
		a.kur(K.yol_kat(d[1], preload("res://scripts/acikdunya/halic_eksen.gd").EK_YOL))
		a.taraf_ayarla("osmanli")
		a.meydan_kur()
		var kesen := 0
		var cadir := Vector2(-20.043, 8.402)
		for bas: Vector2 in [Vector2(0, -45.7), Vector2(4, -30), Vector2(-11.4, -5.2), Vector2(-4, -43), Vector2(11, -3), Vector2(10.5, 12.5), Vector2(0, 11), Vector2(-30, -20)]:
			kesen += _iz(a, bas, cadir)
		for son: Vector2 in [Vector2(-40, 300.5), Vector2(-19.3, 292.9)]:
			for bas: Vector2 in [Vector2(-11.4, -5.2), Vector2(3.3, 21.2), Vector2(4.0, -30.0)]:
				kesen += _iz(a, bas, son)
		print("YA %s: katıdan geçen parça %d" % [d[0], kesen])
		hata = kesen
	print("YA SONUC %s" % ("PASS" if hata == 0 else "FAIL"))
	get_tree().quit(0 if hata == 0 else 1)
