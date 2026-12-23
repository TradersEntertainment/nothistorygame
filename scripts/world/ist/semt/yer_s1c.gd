extends RefCounted
## SEMT yer kayıtları. Yazan: S1 kol B-c (Ayasofya, Augustaion, Akropolis, Mangana, Arkadianai, Chalkoprateia). Alanlar: docs/_kanit_semt/s1/kanca.md
##
## v2 dizimi özel kuruculardadır (ozel_ayasofya.gd …). Burada yalnız ESKİ dünyanın Ayasofya bölümleri vardır (24, 25, 26, 31o, 44b;
## bölge "byz_aya"): narteksin önündeki alan v2 meydanıyla aynı plakla döşenir, sökülmüş yerde ot ve taş kırığı. Hepsi yere yatık,
## çarpışmasız (en çok 3 cm; ot ve çakıl diz altı): yürünen yer değişmez.

static var YER := _aya()


static func _aya() -> Array:
	var o: Array = []
	var j := 0
	var z := -65.0
	while z < -44.0:
		var x := -40.5 + (2.5 if j % 2 == 1 else 0.0)
		while x < 14.0:
			var h := _hs(x, z)
			# sökülmüş öbek: iki dalganın çukuru
			var ob := sin(x * 0.23 + z * 0.11 + 0.6) + sin(z * 0.37 - x * 0.09 + 2.1)
			if _bos(x, z) and ob > -0.75:
				var kirik := ob < -0.2 or h < 0.14
				o.append(_k(("yol_mese25_kr%d" % (1 + int(h * 97.0) % 2)) if kirik else "yol_mese25_" + ["a", "b", "c", "d"][int(h * 991.0) % 4],
					x - 2.5 if h < 0.5 else x + 2.5, 0.022, z, 0.0 if h < 0.5 else 180.0, 0.42 + h * 0.18))
			elif _bos(x, z):
				for q in 5:
					var u := _hs(x + q * 1.7, z - q * 2.3)
					var v := _hs(z + q * 3.1, x + q)
					var tas := q == 4
					o.append(_k(["esya_tas_d", "esya_tas_e", "esya_tas_f"][int(u * 77.0) % 3] if tas else ["ot_c_a", "ot_kuru_a", "ot_a_a"][int(v * 55.0) % 3],
						x + (u - 0.5) * 4.6, 0.0, z + (v - 0.5) * 2.2, u * 360.0, 0.5, 1.0 if tas else 0.45 + 0.5 * v))
			x += 5.0
		z += 2.5
		j += 1
	return o


static func _k(parca: String, x: float, y: float, z: float, don: float, ton: float, olcek := 1.0) -> Dictionary:
	return {"id": "aya_%s_%d_%d" % [parca, roundi(x * 10.0), roundi(z * 10.0)], "semt": "Ayasofya meydanı", "parca": parca, "bolge": "byz_aya", "yerel": [x, y, z, don],
		"bolum": ["24", "25", "26", "31o", "44b"], "ic_ice": true, "ton": ton, "olcek": olcek}


## Narteks (x −22,6…2,6; z < −60,2), gövde ve payandalar dışarıda
static func _bos(x: float, z: float) -> bool:
	if x > -25.4 and x < 5.4 and z < -58.8:
		return false
	return not (x > -38.2 and x < 10.2 and z < -63.0)


static func _hs(a: float, b: float) -> float:
	var v := sin(a * 12.9898 + b * 78.233) * 43758.5453
	return v - floorf(v)
