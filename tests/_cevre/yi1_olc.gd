extends Node
## yeni İstanbul 1: deniz surları, kapılar ve kıyı parçalarının yer ölçüsü (kurmadan)
func _ready() -> void:
	var S := IstSehir
	S.v2 = true
	for ad in ["marmara_suru", "halic_suru", "galata_suru"]:
		var ham := IstGeo.yol(ad)
		var pl := S._sade(ham)
		var ls := []
		var tot := 0.0
		for i in pl.size() - 1:
			var L := pl[i].distance_to(pl[i + 1])
			ls.append("%.0f" % L)
			tot += L
		print("HAT %s ham=%d sade=%d boy=%.0f : %s" % [ad, ham.size(), pl.size(), tot, " ".join(ls)])
	for y: Dictionary in IstGeo.yerler():
		if String(y["tur"]) != "kapi":
			continue
		var hp := Vector2(y["w"].x, y["w"].z)
		var en := INF
		var ead := ""
		for ad: String in ["kara_suru", "blakherna_suru", "halic_suru", "marmara_suru", "galata_suru"]:
			var d := IstGeo.cizgi_uzak(hp, IstGeo.yol(ad))
			if d < en:
				en = d
				ead = ad
		var pl := S._sade(IstGeo.yol(ead))
		var sn := S._snap(pl, hp)
		var o := S._out(sn["d"], sn["p"], ead)
		var hs := []
		for t in [-30, -20, -15, -10, -5, 0, 5, 8, 10, 12, 15, 20, 25, 30, 40]:
			var q: Vector2 = sn["p"] + o * float(t)
			hs.append("%s%.1f" % ["~" if IstGeo.su(q.x, q.y) else "", IstGeo.h(q.x, q.y)])
		var i := int(sn["i"])
		print("KAPI %s %s uz=%.1f s=%.0f seg=%d L=%.0f p=(%.1f,%.1f) dis=(%.2f,%.2f) h[-30..40]= %s" % [y["ad"], ead, en, sn["s"], i, pl[i].distance_to(pl[i + 1]), sn["p"].x, sn["p"].y, o.x, o.y, " ".join(hs)])
	for e: Dictionary in S.catalog_all():
		var id := String(e["id"])
		var fix: Dictionary = S.YER2.get(id, {})
		if not (fix.has("kiyi") or (fix.has("hat") and String(fix["hat"]) in ["halic_suru", "marmara_suru", "galata_suru"])):
			continue
		var ad := String(fix.get("kiyi", fix.get("hat", "")))
		var data: Dictionary = e["data"]
		var real := Vector2(float(data.get("dogu_m", 0.0)), float(data.get("kuzey_m", 0.0)))
		if fix.has("e"):
			real = Vector2(float(fix["e"]), float(fix["n"]))
		var w := IstGeo.w2(real.x, real.y)
		var pl := S._sade(IstGeo.yol(ad))
		var sn := S._snap(pl, w)
		var o := S._out(sn["d"], sn["p"], ad)
		var hs := []
		for t in [-60, -45, -30, -20, -10, 0, 5, 10, 15, 20, 25, 30, 40]:
			var q: Vector2 = sn["p"] + o * float(t)
			hs.append("%s%.1f" % ["~" if IstGeo.su(q.x, q.y) else "", IstGeo.h(q.x, q.y)])
		var k := S._k2(id, data)
		print("PARCA %s tur=%s k=%.2f olcu=%s s=%.0f p=%s h= %s" % [id, data.get("tur", ""), k, data.get("gercek_olcu", 0), sn["s"], sn["p"], " ".join(hs)])
	get_tree().quit()
