extends Node
## GMODEL KAYDI sınaması: katalogdaki her modelin şablonu ve pişmiş ağı önce hesaplanır, sonra kayıttan okunur; süreler ve eşitlik.
## Koşma: res://tests/_cevre/gmodel_sure.tscn   GMODEL_KAYIT_SINA=1: okunan her veri hesapla karşılaştırılır (TUTMADI sayısı 0 olmalı)
const MK := preload("res://scripts/world/gmodel_kayit.gd")

func _ready() -> void:
	var adlar: Array = GModel.katalog().keys().filter(func(a: String) -> bool: return GModel.var_mi(a) and GModel.yol(a).ends_with(".glb"))
	var tut: Array = []
	for tur in 2:
		GModel._sablon.clear()
		GModel._bilgi.clear()
		GModel._mm_ag.clear()
		GModel._mat.clear()
		MK.say = {"okunan": 0, "hesap": 0, "tutmayan": 0, "oku_us": 0, "hesap_us": 0}
		var yuk := 0
		var agt := 0
		var pahali: Array = []
		for ad: String in adlar:
			tut.append(load(GModel.yol(ad)))      # dosya okuması ölçüye girmesin
			var t0 := Time.get_ticks_usec()
			GModel._sablon_of(ad)
			var t1 := Time.get_ticks_usec()
			GModel.pismis_ag(ad, {"uyum": "olcek", "olcek": 1.37}, false)
			var t2 := Time.get_ticks_usec()
			yuk += t1 - t0
			agt += t2 - t1
			pahali.append([(t2 - t0) / 1000, ad, (t1 - t0) / 1000, (t2 - t1) / 1000])
			if pahali.size() % 20 == 0:
				await get_tree().process_frame
		pahali.sort()
		pahali.reverse()
		print("GMODELSURE tur=%d model=%d sablon_ms=%d ag_ms=%d ort=%.1f say=%s pahali(ad sablon ag)=%s" % [tur, adlar.size(), yuk / 1000, agt / 1000, (yuk + agt) / 1000.0 / adlar.size(), MK.say,
			pahali.slice(0, 12).map(func(p: Array) -> String: return "%s:%d/%d" % [p[1], p[2], p[3]])])
		MK.bekle()
		await get_tree().process_frame
	print("GMODELSURE BITTI")
	get_tree().quit()
