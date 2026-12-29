class_name Gezgin
extends RefCounted
## GEZGİN (?gor=…): oyunu koşmadan istenen bakışların karesini alır; görüntü işinde hızlı bakmak için.
##   ?gor=urban:3,1.7,9,4.9,1.4,6.6;sur:0,2,-90,0,6,-118[&asama=3][&kor=1][&catlak=1][&bant=3]
##   ad!ates: top ateşlenir, çeyrek saniye sonrası çekilir · ad!duman: atıştan sonraki asılı duman · ad!vurus: sura vuruş (&asama=…)
##   ad: göz x,y,z, bakılan x,y,z[, görüş açısı]; topun yerinden ölçülür. ad@testi: elinde o eşya; ad@testi+: eğik

static func kos(d: Demo, liste: String) -> void:
	d.oyuncu.set_process(false)
	d.gos.visible = false
	d.yikim.kur_asama(int(d.kopru.param("asama", "0")))
	d.top.kor(float(d.kopru.param("kor", "0")))
	d.top.catlak(float(d.kopru.param("catlak", "0")))
	d.top.bant_sar(int(d.kopru.param("bant", "0")))
	for b in liste.split(";", false):
		var ad := b.get_slice(":", 0)
		var olay := ad.get_slice("!", 1) if ad.contains("!") else ""
		ad = ad.get_slice("!", 0)
		if ad.contains("@"):      # ad@testi: elinde testi · ad@testi+: testi eğik
			var e := ad.get_slice("@", 1)
			d.oyuncu.el.al(e.trim_suffix("+"))
			d.oyuncu.el.egim = 1.0 if e.ends_with("+") else 0.0
			for i in 30:
				d.oyuncu.el.yuruyus(0.0, 0.03)
		else:
			d.el_birak()
		var p := b.get_slice(":", 1).split_floats(",")
		var k := d.oyuncu.kam
		k.global_transform = Transform3D(Basis.IDENTITY, d.top.position + Vector3(p[0], p[1], p[2])).looking_at(d.top.position + Vector3(p[3], p[4], p[5]), Vector3.UP)
		k.fov = p[6] if p.size() > 6 else 60.0
		match olay:
			"ates":
				d.top.siperlik(true, 0.01)
				await d.bekle_gercek(0.4)
				d.efekt.top_ates(d.top.agiz(), 1.0)
				await d.bekle_gercek(0.22)
			"duman":
				d.efekt.duman_kalinti(d.top.agiz())
				await d.bekle_gercek(1.6)
			"vurus":
				d.efekt.sur_vur(d.saha.hedef + Vector3(0, 0, 1.3), 1.0)
				d.yikim.vur(int(d.kopru.param("asama", "0")) + 1, d.saha.hedef)
				d.efekt.cokme_tozu(Vector3(d.yikim.position.x, d.saha.ova_y, 17.0), 7.0, 1.0)
				await d.bekle_gercek(1.3)
			_:
				await d.bekle_gercek(0.6)
		print("OLC GOR %s cizim=%d ucgen=%d" % [b.get_slice(":", 0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
		await KareGonder.cek(d, ad.replace("@", "_").replace("+", "2"))
	print("OLC BITTI")
