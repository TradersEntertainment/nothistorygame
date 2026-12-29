extends SceneTree
## Arayüz süslerini (assets/ui/tema/<tema>/*.png + tema.json) oyunun okuduğu tek dosyaya koyar: assets/ui/tema/<tema>.res. İçe aktarma gerekmez,
## bölüm açılışında tek dosya okunur. Açan: C:/oyun/arac/arayuz_paket.sh   Okuyan: scripts/ui/tema.gd
func _init() -> void:
	var kok := "C:/oyun/otr/assets/ui/tema"
	for tema: String in DirAccess.get_directories_at(kok):
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/tema.json" % [kok, tema]))
		var parca := {}
		for ad: String in j.parca:
			var p: Dictionary = j.parca[ad]
			var g := Image.load_from_file("%s/%s/%s" % [kok, tema, p.dosya])
			if g == null:
				print("PAKET eksik ", tema, "/", ad)
				continue
			g.convert(Image.FORMAT_RGBA8)
			if p.get("mipmap", false):
				g.generate_mipmaps()
			parca[ad] = {"resim": g, "olcek": float(p.olcek), "pay": p.get("pay", []), "tasma": p.get("tasma", [0, 0, 0, 0]), "yazi": p.get("yazi_payi", []),
				"uzatma": p.get("uzatma", []), "en_az": p.get("en_az", []), "otur": p.get("otur", []), "murekkep": p.get("murekkep", ""), "baslik": p.get("baslik_murekkebi", "")}
		var r := Resource.new()
		r.set_meta("parca", parca)
		var e := ResourceSaver.save(r, "%s/%s.res" % [kok, tema], ResourceSaver.FLAG_COMPRESS)
		print("PAKET %s parca=%d hata=%d KB=%d" % [tema, parca.size(), e, FileAccess.get_file_as_bytes("%s/%s.res" % [kok, tema]).size() / 1024])
	quit()
