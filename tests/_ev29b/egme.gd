extends Node
## G29b eğme tablosu aracı (başsız): her v2 sınıfı (Bölüm 24 dünyasının (v, tip)'leri: tests/_ev29b/vtip.json) için
## aynı taban tip ve çatıdaki ev3 modelleri ölçüye yakınlıkla sıralanır; her biri sınıfın çarpışmasına eğilir
## (olc.gd egme_kur), eğme sınırı (KARARLARIM 2) ve sıkılaştırılmış sonda (sonda2, bileşik yüz: model + prosedürel ek)
## bütün üyelerde tutarsa aday olur. Çıktı: scripts/world/ist/ev29b_egme.json ("egme", "aday"), satırlar EGME …
##   godot --headless --path . res://tests/_ev29b/egme.tscn [-- --sinif=SUZGEC] [--en=3] [--dene=8]

const Olc := preload("res://tests/_ev29b/olc.gd")
const CIKTI := "res://scripts/world/ist/ev29b_egme.json"


func _ready() -> void:
	IstSehir.v2 = true
	IstEvModel.sonda_suz = false
	var suz := ""
	var en_n := 3
	var dene := 8
	var yaz := true
	var parca := 0
	var parca_n := 1
	var cikti := CIKTI
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--sinif="):
			suz = a.substr(8)
		elif a.begins_with("--en="):
			en_n = int(a.substr(5))
		elif a.begins_with("--dene="):
			dene = int(a.substr(7))
		elif a == "--yazma":
			yaz = false
		elif a.begins_with("--parca="):
			parca = int(a.substr(8).get_slice("/", 0))
			parca_n = int(a.substr(8).get_slice("/", 1))
		elif a.begins_with("--cikti="):
			cikti = a.substr(8)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--olc="):
			var q := a.substr(6).split(",")
			print("OLC ", JSON.stringify(Olc._yuvarla(Olc.model_olc(q[0]))))
			if q.size() >= 3:
				print("HEDEF ", JSON.stringify(Olc.hedef(int(q[1]), q[2])))
				var res := Olc.egme_kur(q[0], int(q[1]), q[2])
				print("EGMEKUR ", JSON.stringify(res))
				if res.has("e"):
					var ekm := IstEvModel.ek_ag(int(q[1]), q[2])
					print("SONDA2 ", JSON.stringify(Olc.sonda2(int(q[1]), q[2], IstEvEgme.yuzler(IstEvModel._yuzler(q[0]), res["e"]), ekm.get_faces() if ekm else PackedVector3Array())))
				print("SONDA2_HAM ", JSON.stringify(Olc.sonda2(int(q[1]), q[2], IstEvModel._yuzler(q[0]), PackedVector3Array())))
			get_tree().quit(0)
			return
	var t0 := Time.get_ticks_msec()
	var rows = JSON.parse_string(FileAccess.get_file_as_string("res://tests/_ev29b/vtip.json"))
	var kat := GModel.katalog()
	var modeller: Array = []
	for ad: String in kat:
		if String((kat[ad] as Dictionary).get("kategori", "")) == "ev3" and GModel.var_mi(ad):
			modeller.append(ad)
	modeller.sort()
	var mt := {}
	for ad: String in modeller:
		var k: Dictionary = kat[ad]
		var h := Olc.hedef(int(k["kaynak_v"]), String(k["kaynak_tip"]))
		mt[ad] = {"tip": h["tip"], "cati": h["cati"], "L": h["L"], "D": h["D"], "H": h["H"], "over": h["over"],
			"S": IstEvModel.sinif(int(k["kaynak_v"]), String(k["kaynak_tip"]))}
	var siniflar := {}
	for r: Array in rows:
		var S := IstEvModel.sinif(int(r[0]), String(r[1]))
		if suz != "" and not S.contains(suz):
			continue
		if not siniflar.has(S):
			siniflar[S] = []
		(siniflar[S] as Array).append([int(r[0]), String(r[1]), float(r[3])])
	# mahalle dokusu evleri (DÜZELTME 10): çiftlik 7×6×3,4 teras / kulübe (düz, kiremit), bağ kulübesi 4×4×2,2 (düz, kiremit)
	for dt: String in ["doku:7.0:6.0:3.4:0:teras", "doku:7.0:6.0:3.4:1:kulube", "doku:7.0:6.0:3.4:3:kulube", "doku:4.0:4.0:2.2:1:kulube", "doku:4.0:4.0:2.2:0:kulube"]:
		var S := Olc.doku_anahtar(dt)
		if suz != "" and not S.contains(suz):
			continue
		siniflar[S] = [[-1, dt, 0.0]]
	var egme := {}
	var aday := {}
	var red_say := {}
	var sinif_sonuc := {}
	var ks := siniflar.keys()
	ks.sort()
	var cift := 0
	var si := -1
	for S: String in ks:
		si += 1
		if si % parca_n != parca:
			continue
		var uy: Array = siniflar[S]
		var v0 := int(uy[0][0])
		var tip0 := String(uy[0][1])
		var T := Olc.hedef(v0, tip0)
		var adaylar: Array = []
		for ad: String in modeller:
			var m: Dictionary = mt[ad]
			if m["cati"] != T["cati"]:
				continue
			if m["tip"] != T["tip"]:
				# doku kulübesi: çarpışması aynı (çıkmasız gövde + çatı) taşra/sıra evleri de aday
				if not (v0 < 0 and T["tip"] == "kulube" and m["tip"] in ["kulube", "sira", "latin", "ambar", "harap"] and float(m["over"]) == 0.0):
					continue
			var sk := 0.0
			for ax in ["L", "D", "H"]:
				sk = maxf(sk, absf(float(T[ax]) / maxf(float(m[ax]), 0.01) - 1.0))
			sk += absf(float(T["over"]) - float(m["over"])) * 0.3
			if String(m["S"]) == S:
				sk -= 1.0
			adaylar.append([sk, ad])
		adaylar.sort()
		var gecen: Array = []
		var notlar: Array = []
		for i in mini(dene, adaylar.size()):
			if gecen.size() >= en_n:
				break
			var ad := String(adaylar[i][1])
			cift += 1
			var res := Olc.egme_kur(ad, v0, tip0)
			if String(res["red"]) != "":
				notlar.append("%s: %s" % [ad, res["red"]])
				var rk := String(res["red"]).split(" ")[0]
				red_say[rk] = int(red_say.get(rk, 0)) + 1
				print("EGME red sinif=%s ad=%s %s" % [S, ad, res["red"]])
				continue
			var e: Dictionary = res["e"]
			var yw := IstEvEgme.yuzler(IstEvModel._yuzler(ad), e)
			var hepsi := true
			var son: Array = []
			for u: Array in uy:
				var ef := Olc.ek_yuz(int(u[0]), String(u[1]))
				var r := Olc.sonda2(int(u[0]), String(u[1]), yw, ef)
				son.append(r)
				if not bool(r["gecti"]):
					hepsi = false
			var ozet := []
			for r: Dictionary in son:
				for k2: String in r:
					if k2.ends_with("_ok") and not bool(r[k2]):
						ozet.append("%s=%s" % [k2.trim_suffix("_ok"), str(r.get(k2.trim_suffix("_ok") + "_fark"))])
			print("EGME %s sinif=%s ad=%s en=%.3f duz=%s %s" % ["GECTI" if hepsi else "SONDA", S, ad, float(res["en"]), JSON.stringify(res["duz"]), " ".join(ozet)])
			if hepsi:
				var an := ad + "!" + S
				egme[an] = e.merged({"duz": res["duz"], "en": res["en"]})
				gecen.append([float(res["en"]), an])
			else:
				notlar.append("%s: sonda %s" % [ad, " ".join(ozet)])
				red_say["sonda"] = int(red_say.get("sonda", 0)) + 1
		gecen.sort()
		var al: Array = []
		for g: Array in gecen:
			al.append(g[1])
		for u: Array in uy:
			aday["%d|%s" % [int(u[0]), String(u[1])] if int(u[0]) >= 0 else S] = al
		var n_ev := 0.0
		for u: Array in uy:
			n_ev += float(u[2])
		sinif_sonuc[S] = {"uye": uy.map(func(u: Array) -> String: return "%d/%s" % [u[0], u[1]]), "ev": roundi(n_ev), "aday": al, "not": notlar, "model_var": adaylar.size()}
		print("EGME_SINIF %s ev=%d aday=%d denenen=%d %s" % [S, roundi(n_ev), al.size(), mini(dene, adaylar.size()), "" if not al.is_empty() else "MODEL_ISTE"])
	var kapsa := 0.0
	var top := 0.0
	for S: String in sinif_sonuc:
		top += float(sinif_sonuc[S]["ev"])
		if not (sinif_sonuc[S]["aday"] as Array).is_empty():
			kapsa += float(sinif_sonuc[S]["ev"])
	if yaz:
		var f := FileAccess.open(cikti, FileAccess.WRITE)
		f.store_string(JSON.stringify({"not": "G29b eğme tablosu (tests/_ev29b/egme.tscn): egme 'ad!sınıf' → denetim noktaları; aday 'v|tip' → ['ad!sınıf']", "egme": egme, "aday": aday}, "\t", true))
		f.close()
		var f2 := FileAccess.open(cikti.get_basename() + "_sinif.json", FileAccess.WRITE)
		f2.store_string(JSON.stringify(sinif_sonuc, "\t", true))
		f2.close()
	print("EGME_OZET sinif=%d kapsanan_sinif=%d ev=%d kapsanan_ev=%d oran=%.3f egme=%d cift=%d red=%s sure_s=%d" % [sinif_sonuc.size(), sinif_sonuc.values().filter(func(x: Dictionary) -> bool: return not (x["aday"] as Array).is_empty()).size(), roundi(top), roundi(kapsa), kapsa / maxf(top, 1.0), egme.size(), cift, JSON.stringify(red_say), (Time.get_ticks_msec() - t0) / 1000])
	get_tree().quit(0)
