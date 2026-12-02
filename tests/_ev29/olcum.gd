extends Node
## G29 Faz 0: ev modellerinin ölçüsü (docs/_kanit_ev29/olcum.md; tests/_ev29/olcum_tablo.py işler).
## ev2: katalog `gercek` ölçeğiyle (GModel.gercek_hedef); ev3: ölçek 1 (oturtulmuş, ev yereli).
## Satır: EV29OLC {json}: ad, kat, olcek, boyut (x,y,z m), merkez, saçak (çatı ızgarasının kenar yüksekliği),
## sirt (en yüksek), duz (dam/teras mı), on (cephe yüzü z: +z'den ışın, yarı yükseklikte orta), ucgen.
## Ayrıca EV29SINIF {json}: v2 varyantlarının (v, tip) → sınıf anahtarı ve prosedürel AABB'si.
## Kullanım: godot --headless --path . res://tests/_ev29/olcum.tscn [-- sinif=1]


func _ready() -> void:
	var kat := GModel.katalog()
	var adlar: Array = kat.keys()
	adlar.sort()
	for ad: String in adlar:
		var k: Dictionary = kat[ad]
		var kt := String(k.get("kategori", ""))
		if kt != "ev2" and kt != "ev3":
			continue
		if not GModel.var_mi(ad):
			print("EV29OLC ", JSON.stringify({"ad": ad, "kat": kt, "hata": "yok/onaysiz"}))
			continue
		var s := 1.0
		if kt == "ev2":
			s = float(GModel.gercek_hedef(ad)["olcek"])
		var ab := GModel.kutu(ad)
		var f := IstEvModel._yuzler(ad)
		var fs := PackedVector3Array()
		fs.resize(f.size())
		for i in f.size():
			fs[i] = f[i] * s
		var sab := AABB(ab.position * s, ab.size * s)
		# çatı ızgarası: 9×9 aşağı ışın (kenardan %8 içeride)
		var tops: Array = []
		var kenar: Array = []
		for ix in 9:
			for iz in 9:
				var x := sab.position.x + sab.size.x * (0.08 + 0.84 * ix / 8.0)
				var z := sab.position.z + sab.size.z * (0.08 + 0.84 * iz / 8.0)
				var t := IstEvModel._isin(fs, Vector3(x, sab.end.y + 5.0, z), Vector3(0, -1, 0))
				if t < INF:
					var y := sab.end.y + 5.0 - t
					tops.append(y)
					if ix == 0 or ix == 8 or iz == 0 or iz == 8:
						kenar.append(y)
		tops.sort()
		kenar.sort()
		var sirt: float = tops[-1] if tops.size() > 0 else NAN
		var sacak: float = kenar[kenar.size() / 2] if kenar.size() > 0 else NAN
		var med: float = tops[tops.size() / 2] if tops.size() > 0 else NAN
		var duz := tops.size() > 0 and (float(tops[int(tops.size() * 0.8)]) - float(tops[int(tops.size() * 0.2)])) < 0.5
		# cephe yüzleri: dört yönden yarı yükseklikte ortadan ışın (ön yüzün hangi eksende olduğu ev2'de bilinmiyor)
		var yy := sab.position.y + minf(1.5, sab.size.y * 0.3)
		var yuz := {}
		for d: Array in [["+z", Vector3(0, 0, -1)], ["-z", Vector3(0, 0, 1)], ["+x", Vector3(-1, 0, 0)], ["-x", Vector3(1, 0, 0)]]:
			var dir: Vector3 = d[1]
			var o := sab.get_center() - dir * 60.0
			o.y = yy
			var t := IstEvModel._isin(fs, o, dir)
			var hit := o + dir * t
			yuz[d[0]] = (snappedf(hit.z if String(d[0]).ends_with("z") else hit.x, 0.01)) if t < INF else null
		var r := {"ad": ad, "kat": kt, "olcek": snappedf(s, 0.0001), "boyut": [snappedf(sab.size.x, 0.01), snappedf(sab.size.y, 0.01), snappedf(sab.size.z, 0.01)],
			"min": [snappedf(sab.position.x, 0.01), snappedf(sab.position.y, 0.01), snappedf(sab.position.z, 0.01)],
			"sacak": snappedf(sacak, 0.01), "sirt": snappedf(sirt, 0.01), "orta_ust": snappedf(med, 0.01), "duz": duz, "yuz": yuz,
			"ucgen": f.size() / 3, "gercek": k.get("gercek", {}), "tur": k.get("tur", ""), "kat_sayi": k.get("kat", ""),
			"uyeler": k.get("uyeler", []), "kaynak_v": k.get("kaynak_v", -1), "kaynak_tip": k.get("kaynak_tip", ""), "oran": k.get("oran", null)}
		print("EV29OLC ", JSON.stringify(r))
	var sinif := false
	for a in OS.get_cmdline_user_args():
		if a == "sinif=1":
			sinif = true
	if sinif:
		IstSehir.v2 = true
		var n0 := IstEvler.eski_sayi()
		for v in range(n0, n0 + IstEvler.YENI.size() * IstEvler.BICIM):
			for tip: String in ["sira", "dukkan", "kule", "kulube", "konak", "han", "firin", "demirci", "ambar", "latin", "harap", "teras", "sira~dam", "dukkan~dam"]:
				var d := IstEvler.dims(v)
				var p := IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)
				print("EV29SINIF ", JSON.stringify({"v": v, "tip": tip, "sinif": IstEvModel.sinif(v, tip), "L": d.x, "H": d.y, "D": d.z,
					"over": p["over"], "cati": p["cati"], "merdiven": p["merdiven"], "sundurma": p["sundurma"], "bicim": p["bicim"]}))
	get_tree().quit(0)
