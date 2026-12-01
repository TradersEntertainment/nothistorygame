extends Node3D
## G26b yüzey sondası: modeli birim ölçekte (en uzun kenar 1, taban y=0, merkez 0) kurar; x ve z eksenleri boyunca aşağı
## ışınla yüzey yüksekliğini yazar (masa üstü, kızak yatağı, raf katları, kapı eşiği…).
## Kullanım: godot --headless --path . res://tests/_mekan26b/sonda.tscn -- adlar=a,b [n=21]
## Satırlar: M26BSONDA ad=… eksen=x|z i=… konum=… y=…


func _ready() -> void:
	var adlar := ""
	var n := 21
	for a in OS.get_cmdline_user_args():
		if a.begins_with("adlar="):
			adlar = a.substr(6)
		elif a.begins_with("n="):
			n = int(a.substr(2))
	for ad in adlar.split(",", false):
		var h := {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0}
		var ab := GModel.donusum(ad, h) * GModel.kutu(ad)
		print("M26BSONDA ad=%s kutu=%s" % [ad, ab])
		for eksen in ["x", "z"]:
			for i in n:
				var t := -0.5 + float(i) / float(n - 1)
				var x := ab.get_center().x + (t * ab.size.x if eksen == "x" else 0.0)
				var z := ab.get_center().z + (t * ab.size.z if eksen == "z" else 0.0)
				var y := GModel.yuzey_y(ad, h, x, z, 5.0)
				print("M26BSONDA ad=%s eksen=%s i=%d konum=%.3f y=%.3f" % [ad, eksen, i, t, y])
	get_tree().quit(0)
