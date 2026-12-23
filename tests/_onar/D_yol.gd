extends Node
## Ağız yolu süreklilik denetimi (başsız, < 60 sn): g_deri_yuz_yol.gd _ham ve agirlik 1 ms adımla örneklenir; tek adımda hız
## tavanının izin verdiğinden büyük değişim basamaktır. Ayrıca satır sonu ve kısa durak kapanma süreleri.
##   godot --headless --path . res://tests/_onar/D_yol.tscn -- [--say=24] [--yol=<karşılaştırılacak betik>] [--dok]
const L := preload("res://scripts/npc/lip_sync.gd")
const ADIM := 0.001
## en hızlı kenar: HIZ_AC 10 × KISA_KAT 1,6 × uzak 1,26 = 20/sn; aralanmanın eğimi (≤ 7/sn) üstüne binebilir
const SINIR := 0.028


func _ready() -> void:
	TranslationServer.set_locale("tr")
	var say := 24
	var yol := "res://scripts/npc/g_deri_yuz_yol.gd"
	var dok := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--say="):
			say = int(a.get_slice("=", 1))
		elif a.begins_with("--yol="):
			yol = a.get_slice("=", 1)
		elif a == "--dok":
			dok = true
	var Y: GDScript = load(yol)
	var hata := 0
	# 1) yapay çizelge: a + 160 ms s + a, sonra uzun sessizlik; p'de basamak
	for uz: float in [0.0, 1.0]:
		for ms: int in [90, 130, 160, 200]:
			var c := _yap([[L.DINLENME, 200], [L.ACIK, 120], [L.DIS, ms], [L.ACIK, 120], [L.DINLENME, 100]])
			var y: Dictionary = Y.hazirla(c, Y.Veri.ARALIK["hikmet"])
			var en := 0.0
			var on := -1.0
			var z := PackedFloat32Array()
			for q in range(0, 700):
				var x: float = Y._ham(c, y, q * ADIM, uz).x
				if on >= 0.0:
					en = maxf(en, absf(x - on))
				on = x
			for q in range(38, 38 + int(ms * 0.12) + 3):
				z.append(snappedf(Y.aralik(c, y, q / 120.0, uz), 0.01))
			print("DYOL s=%dms uz=%.0f en_buyuk_adim=%.3f 120Hz=%s" % [ms, uz, en, str(Array(z))])
			hata += int(en > SINIR)
	# 2) kapanma süresi: satır sonu (HIZ_SUS) ve cümle içi kısa durak (SUS_KISA kat)
	for t: Array in [["satir_sonu", [[L.DINLENME, 200], [L.ACIK, 150], [L.DINLENME, 100]]],
			["kisa_durak", [[L.DINLENME, 200], [L.ACIK, 150], [L.DINLENME, 140], [L.ACIK, 150], [L.DINLENME, 100]]],
			["uzun_durak", [[L.DINLENME, 200], [L.ACIK, 150], [L.DINLENME, 600], [L.ACIK, 150], [L.DINLENME, 100]]]]:
		var c := _yap(t[1])
		var y: Dictionary = Y.hazirla(c, Y.Veri.ARALIK["hikmet"])
		var b := -1.0
		var bas := 0.0
		for q in range(250, 700):
			var x: float = Y._ham(c, y, q * ADIM, 0.0).x
			if b < 0.0 and x < 0.60:
				b = q * ADIM
				bas = x
			elif b >= 0.0 and x < 0.02:
				print("DYOL %s hiz=%.1f/sn (HIZ_SUS=%.1f)" % [t[0], (bas - x) / (q * ADIM - b), Y.HIZ_SUS])
				break
	# 3) oyunun çizelgeleri
	L.cizelge("x")
	var hep: Array = L._dizin.keys().filter(func(k: String) -> bool: return k.begins_with("D"))
	hep.sort()
	var son_dinlenme := 0
	var tarih := {}
	var agr := {}
	var agr_en := 0.0
	for i in say:
		var an: String = hep[int(float(i) * hep.size() / say)]
		var c: Dictionary = L.cizelge(an)
		var ts: PackedFloat32Array = c["t"]
		var vs: PackedByteArray = c["v"]
		L.harf_ayir(c, tr(an))
		son_dinlenme += int(vs[-1] == L.DINLENME)
		var ar: Array = Y.Veri.ARALIK["hikmet"]
		var y: Dictionary = Y.hazirla(c, ar)
		for uz: float in [0.0, 1.0]:
			var on := -1.0
			var t := 0.0
			while t < ts[-1] + 0.3:
				var x: float = Y._ham(c, y, t, uz).x
				if on >= 0.0 and absf(x - on) > SINIR:
					var j: int = L._bul(c, t)
					var s: float = ts[j + 1] if j + 1 < ts.size() else ts[j] + 0.1
					var k := "%s uz%.0f" % [L.AD[vs[j]] if j >= 0 else "-", uz]
					tarih[k] = int(tarih.get(k, 0)) + 1
					if dok:
						print("BASAMAK %s t=%.3f %s ses %.3f-%.3f p=%.3f q=%.3f uz=%.0f %.3f -> %.3f" % [an, t, k, ts[j], s, y["p"][j], y["q"][j], uz, on, x])
				on = x
				t += ADIM
			# bütün şekil ağırlıkları, 0,5 ms adım: bu adımda en hızlı rampa (g 16/sn ÷ T'nin 0,19 aralığı) 0,05'i aşmaz
			if i % 8 == 0:
				var w0 := PackedFloat32Array()
				t = 0.0
				while t < ts[-1] + 0.3:
					var w: PackedFloat32Array = Y.agirlik(c, ar, t, uz)
					if not w0.is_empty():
						for k in w.size():
							var f := absf(w[k] - w0[k])
							agr_en = maxf(agr_en, f)
							if f > (0.12 if k == 0 else 0.07):      # M: g 0,12'den 0'a inerken 0 → 1 (20/sn ÷ 0,12)
								var kk := "%s uz%.0f" % [Y.Veri.SIRA[k], uz]
								agr[kk] = int(agr.get(kk, 0)) + 1
								if dok:
									print("AGIRLIK %s t=%.3f %s %.3f -> %.3f" % [an, t, kk, w0[k], w[k]])
					w0 = w
					t += 0.0005
	var top := 0
	for k in tarih:
		top += tarih[k]
	hata += top
	for k in agr:
		hata += agr[k]
	print("DYOL satir=%d son_dinlenme=%d basamak=%d %s | agirlik en=%.3f %s" % [say, son_dinlenme, top, str(tarih), agr_en, str(agr)])
	print("DYOL %s" % ("PASS" if hata == 0 else "FAIL hata=%d" % hata))
	get_tree().quit(0 if hata == 0 else 1)


func _yap(d: Array) -> Dictionary:
	var t := PackedFloat32Array()
	var v := PackedByteArray()
	var an := 0.0
	for s: Array in d:
		t.append(an)
		v.append(s[0])
		an += float(s[1]) / 1000.0
	return {"t": t, "v": v, "z": PackedByteArray(), "zms": 20}
