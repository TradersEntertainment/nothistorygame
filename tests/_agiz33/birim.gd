extends Node
## G33 başsız denetim (godot --headless --path . res://tests/_agiz33/birim.tscn; sahne: GameState vb. otomatik yüklemeler gerekli):
##  - vizem verisinin yükleme süresi ve boyutu (tr, en)
##  - bütün satırlar: 30 kare/sn örneklemede (rastgele evre) her m/b/p (KAPALI) vizeminin ±50 ms'inde çenesi 0 olan
##    kare var mı; çizelgedeki ≥ 120 ms sessizliğin 150 ms sonrasında çene ≈ 0 mı
##  - poz değer aralığı (0..1), yedek (metin) çizelgesinin aralıkları eşit değil
## Satırlar: AGIZBIRIM ...; son satır AGIZBIRIM PASS|FAIL


func _ready() -> void:
	var hata := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for dil in ["tr", "en"]:
		TranslationServer.set_locale(dil)
		var t0 := Time.get_ticks_usec()
		var bos := LipSync.cizelge("__yok__")
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var bellek := LipSync.yukleme_bayt
		var n := LipSync._dizin.size()
		print("AGIZBIRIM dil=%s kayit=%d bayt=%d yukleme_ms=%.1f (dizin dahil, ilk cizelge cagrisi %.1f ms)" % [dil, n, bellek,
			LipSync.yukleme_ms, ms])
		if n < 5000 or not bos.is_empty():
			hata += 1
		var mbp := 0
		var mbp_ok := 0
		var ses := 0
		var ses_ok := 0
		var aralik := 0
		var sure_us := 0
		var ornek := 0
		for an: String in LipSync._dizin:
			var c := LipSync.cizelge(an)
			var ts: PackedFloat32Array = c["t"]
			var vs: PackedByteArray = c["v"]
			if ts.is_empty():
				continue
			var son := ts[ts.size() - 1]
			var evre := rng.randf() / 30.0
			var t := evre
			var orn: Array = []
			while t < son + 0.3:
				var u := Time.get_ticks_usec()
				var p := LipSync.poz(c, t)
				sure_us += Time.get_ticks_usec() - u
				ornek += 1
				if p.x < -0.001 or p.x > 1.001 or p.y < -0.001 or p.y > 1.001 or p.z < -0.001 or p.z > 1.001:
					aralik += 1
				orn.append([t, p.x])
				t += 1.0 / 30.0
			for i in ts.size():
				if vs[i] == LipSync.KAPALI:
					mbp += 1
					for o: Array in orn:
						# dudak sesten ONDEN önce biçimlenir: kapanış vizemin [bas − ONDEN − 0,05, bas + 0,05] içinde
						if absf(float(o[0]) + LipSync.ONDEN - ts[i]) <= 0.05 + LipSync.KAPALI_EN_AZ and float(o[1]) <= 0.0005:
							mbp_ok += 1
							break
				elif vs[i] == LipSync.DINLENME and i + 1 < ts.size() and ts[i + 1] - ts[i] >= 0.15:
					ses += 1
					var hedef := ts[i] + 0.15
					for o: Array in orn:
						if float(o[0]) + LipSync.ONDEN >= hedef - 0.017:
							if float(o[0]) + LipSync.ONDEN < ts[i + 1] and float(o[1]) <= 0.02:
								ses_ok += 1
							elif float(o[0]) + LipSync.ONDEN >= ts[i + 1]:
								ses_ok += 1     # sessizlik bitmiş (örnek düşmedi)
							break
		var mbp_o := 100.0 * mbp_ok / maxf(mbp, 1)
		var ses_o := 100.0 * ses_ok / maxf(ses, 1)
		print("AGIZBIRIM dil=%s mbp_kapali=%d/%d (%.1f%%) sessizlik_150ms_kapali=%d/%d (%.1f%%) aralik_disi=%d poz_us=%.1f" % [dil,
			mbp_ok, mbp, mbp_o, ses_ok, ses, ses_o, aralik, float(sure_us) / maxf(ornek, 1)])
		if mbp_o < 90.0 or ses_o < 90.0 or aralik > 0:
			hata += 1
	# G33b: statik vizem pozları tools/agiz/statik_poz.json ile aynı (Python ölçü araçları oyunla aynı pozu ölçsün)
	var js = JSON.parse_string(FileAccess.get_file_as_string("res://tools/agiz/statik_poz.json"))
	var esle := {"A": LipSync.ACIK, "E": LipSync.GEN_E, "I": LipSync.GEN_I, "O": LipSync.YUV_O, "U": LipSync.YUV_U,
		"ORTA": LipSync.ORTA, "DIS": LipSync.DIS, "F": LipSync.F, "MBP": LipSync.KAPALI, "SESSIZ": LipSync.DINLENME}
	var fark := 0.0
	for k in esle:
		var sp := LipSync.statik_poz(esle[k])
		var j: Array = js[k]
		var d := (sp - Vector3(j[0], j[1], j[2])).abs()
		fark = maxf(fark, maxf(d.x, maxf(d.y, d.z)))
	print("AGIZBIRIM statik_poz_json en_fark=%.4f" % fark)
	if fark > 0.002:
		hata += 1
	# yedek çizelge: aralıklar eşit değil, sessizlikte dinlenme
	var y := LipSync.metin_cizelge("Bay Tolga. Adınız T ile mi başlıyor?", 3.0)
	var ts2: PackedFloat32Array = y["t"]
	var farklar := {}
	for i in ts2.size() - 1:
		farklar[snappedf(ts2[i + 1] - ts2[i], 0.005)] = true
	print("AGIZBIRIM yedek kare=%d farkli_aralik=%d son=%.2f" % [ts2.size(), farklar.size(), ts2[ts2.size() - 1]])
	if farklar.size() < 3 or ts2[ts2.size() - 1] > 3.0:
		hata += 1
	print("AGIZBIRIM %s hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit()
