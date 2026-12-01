extends Node
## G26b: şehir anıtlarının eski ve yeni modellerinin oyunda çıkan ölçüsü (GModelEsleme hedefiyle GModel.donusum × kutu).
## Kullanım: godot --headless --path . res://tests/_mekan26b/anit_olc.tscn -- ids=ayasofya,tekfur [ad=model]
## Satır: M26BANIT id=… ad=… hedef=… cikan=en×boy×uzunluk olcek=…


func _ready() -> void:
	var ids := ""
	var yeni := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ids="):
			ids = a.substr(4)
		elif a.begins_with("yeni="):
			for p in a.substr(5).split(",", false):
				var kv := p.split(":")
				yeni[kv[0]] = kv[1]
	for id in ids.split(",", false):
		var e: Dictionary = GModelEsleme.kayit(id)
		var ad := String(yeni.get(id, e.get("ad", "")))
		var h := GModelEsleme.hedef(id)
		var xf := GModel.donusum(ad, h)
		var ab := xf * GModel.kutu(ad)
		print("M26BANIT id=%s ad=%s hedef=%s cikan=%.1fx%.1fx%.1f olcek=%.2f" % [id, ad, h, ab.size.x, ab.size.y, ab.size.z, GModel.olcek_of(xf)])
	get_tree().quit(0)
