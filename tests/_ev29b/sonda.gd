extends Node
## G29b sonda (başsız; DÜZELTME 14: res://scripts/world/ist/ev29_sonda.json YALNIZ bu araçla yazılır).
## Çalışma zamanının kendi yolu: IstEvModel.adaylar (eğme tablosu) → ags (eğilmiş ağ) + ek_ag (prosedürel ek);
## her (anahtar, v, tip) için iki tanım:
##   yeni (sonda2, KARARLARIM 1 + DÜZELTME 4 sıkılaştırmaları) — geçme ölçütü
##   eski (G29 tests/_ev29/ev_kare.gd sonda_olc, bileşik yüz) — yalnız rapor
## Satırlar: EV29BSONDA {json} · EV29BSONDA_OZET …
##   godot --headless --path . res://tests/_ev29b/sonda.tscn [-- --eskisiz]

const Olc := preload("res://tests/_ev29b/olc.gd")
const Kare := preload("res://tests/_ev29/ev_kare.gd")


func _ready() -> void:
	IstSehir.v2 = true
	IstEvModel.sonda_suz = false
	var eski := not OS.get_cmdline_user_args().has("--eskisiz")
	var rows = JSON.parse_string(FileAccess.get_file_as_string("res://tests/_ev29b/vtip.json"))
	var tablo := {}
	var n := 0
	var gecen := 0
	var eski_gecen := 0
	var ev_top := 0.0
	var ev_gecen := 0.0
	var tut := {}
	for dt: String in ["doku:7.0:6.0:3.4:0:teras", "doku:7.0:6.0:3.4:1:kulube", "doku:7.0:6.0:3.4:3:kulube", "doku:4.0:4.0:2.2:1:kulube", "doku:4.0:4.0:2.2:0:kulube"]:
		rows.append([-1, dt, "", 0.0])
	for r: Array in rows:
		var v := int(r[0])
		var tip := String(r[1])
		var adl := IstEvModel.adaylar(v, tip) if v >= 0 else IstEvEgme.aday_k(Olc.doku_anahtar(tip))
		var vt_ok := false
		for an: String in adl:
			var yw := IstEvModel._yuzler(an)
			var ef := Olc.ek_yuz(v, tip) if v < 0 else PackedVector3Array()
			if v >= 0:
				var ekm := IstEvModel.ek_ag(v, tip, an)
				ef = ekm.get_faces() if ekm != null else PackedVector3Array()
			var s2 := Olc.sonda2(v, tip, yw, ef)
			var satir := {"anahtar": an, "v": v, "tip": tip, "yeni": s2}
			if eski and v >= 0:
				var bil := yw.duplicate()
				bil.append_array(ef)
				var pm := IstEvler.mesh(v, tip, 0)
				var so: Dictionary = Kare.sonda_olc(v, tip, an, bil, pm.get_faces() if pm != null else PackedVector3Array())
				var og := true
				for k: String in so:
					if k.ends_with("_ok") and not bool(so[k]):
						og = false
				so["gecti"] = og
				satir["eski"] = so
				if og:
					eski_gecen += 1
			print("EV29BSONDA ", JSON.stringify(satir))
			tablo[("%s|%d|%s" % [an, v, tip]) if v >= 0 else ("%s|%s" % [an, Olc.doku_anahtar(tip)])] = bool(s2["gecti"])
			n += 1
			if bool(s2["gecti"]):
				gecen += 1
				vt_ok = true
			else:
				for k: String in s2:
					if k.ends_with("_ok") and not bool(s2[k]):
						tut[k] = int(tut.get(k, 0)) + 1
		ev_top += float(r[3])
		if vt_ok:
			ev_gecen += float(r[3])
	var f := FileAccess.open(IstEvModel.SONDA_TABLO, FileAccess.WRITE)
	f.store_string(JSON.stringify({"not": "G29b sonda (tests/_ev29b/sonda.tscn): 'ad!sınıf|v|tip' -> geçti (yeni tanım); IstEvModel geçmeyeni eşlemez", "sonuc": tablo}, "\t", true))
	f.close()
	print("EV29BSONDA_OZET ornek=%d gecen=%d oran=%.3f eski_tanim_gecen=%s vtip=%d ev=%d ev_gecen=%d tutmayan=%s" % [n, gecen, float(gecen) / maxf(n, 1), str(eski_gecen) if eski else "-", rows.size(), roundi(ev_top), roundi(ev_gecen), JSON.stringify(tut)])
	get_tree().quit(0)
