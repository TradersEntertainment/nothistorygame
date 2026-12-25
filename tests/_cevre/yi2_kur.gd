extends RefCounted
## Geçici (yeni İstanbul 2): düzeltilen küçük yapıları tek karede görmek için v2 dünyasına dizer; yerlerini ve gerçek harabelerin yerini yazar

static func kur(ch: Node) -> void:
	var d := ch.find_child("IstDunya", true, false) as Node3D
	if d == null:
		print("YI2KUR dunya yok")
		return
	var kok := Node3D.new()
	kok.name = "Yi2Kur"
	d.add_child(kok)
	var i := 0
	for id: String in ["harabe_tonoz", "harabe_kemer", "harabe_sarmasik", "nymphaion", "harap_kilise"]:
		var n := Node3D.new()
		var x := -2330.0 - i * 17.0
		n.position = Vector3(x, IstGeo.h(x, -300.0), -300.0)
		kok.add_child(n)
		IstKiliseler._run(id, n, 1.0, 0)
		print("YI2KUR %s %s" % [id, n.position])
		i += 1
	i = 0
	for t: Array in [["sandal", "balik"], ["balikci", "balik"], ["kadirga", "venedik"], ["karaka", "ceneviz"]]:
		var n := Node3D.new()
		n.position = [Vector3(-140, 0, -480), Vector3(-134, 0, -480), Vector3(-116, 0, -470), Vector3(-90, 0, -470)][i]
		kok.add_child(n)
		IstGemiler.build_gemi(n, t[0], t[1], 1.0, 0)
		i += 1
	var s = IstSehir.active
	if s == null:
		return
	for c in s.find_children("*", "", true, false):
		if c.get("sk") != null and c.get("sk").get("oge") != null:
			for o: Dictionary in c.get("sk").oge:
				if String(o["tur"]).begins_with("harab") or String(o["tur"]) in ["harap_kilise", "nymphaion"]:
					var q: Vector2 = o["c"]
					print("YI2OGE %s %.1f,%.1f h=%.2f" % [o["tur"], q.x, q.y, IstGeo.h(q.x, q.y)])
			break
