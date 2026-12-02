extends Node
## G29 Hedef 2 sondası (başsız): her ev3 modeli × katalog `uyeler`deki her (v, tip) için çarpışma (IstEvler.shapes/plan)
## ile modelin görünen yüzeyi arasındaki farklar (ev_kare.gd sonda_olc: dam/teras ≤ 8 cm, saçak ±15, sırt ±30, cephe ≤ 15).
## Ayrıca gece pencere levhasının (sehir.gd: x ∈ {−L/3, 0, L/3}, y = pencere_y) model cephesine uzaklığı (KARARLARIM 4:
## ≤ 10 cm ise levhalar bugünkü yerinde, z model yüzüne çekilir).
## Satır: EV29SONDA {json} · EV29SONDA_OZET … 
## Kullanım: godot --headless --path . res://tests/_ev29/sonda.tscn

const Kare := preload("res://tests/_ev29/ev_kare.gd")


const TABLO := "res://scripts/world/ist/ev29_sonda.json"


func _ready() -> void:
	IstSehir.v2 = true
	IstEvModel.sonda_suz = false
	var kat := GModel.katalog()
	# denenecek (model, v, tip): katalog `uyeler` + bütün v2 (v, tip)'lerinin eşleme adayları (aynı / en yakın sınıf)
	var is_: Dictionary = {}
	for ad: String in kat:
		var k: Dictionary = kat[ad]
		if String(k.get("kategori", "")) != "ev3" or not GModel.var_mi(ad):
			continue
		for u in k.get("uyeler", []):
			is_["%s|%d|%s" % [ad, int(u[0]), String(u[1])]] = true
	var n0 := IstEvler.eski_sayi()
	for v in range(0, n0 + IstEvler.YENI.size() * IstEvler.BICIM):
		for tip: String in ["sira", "dukkan", "kule", "kulube", "konak", "han", "firin", "demirci", "ambar", "latin", "harap", "teras", "sira~dam", "dukkan~dam"]:
			for ad: String in IstEvModel.adaylar(v, tip):
				is_["%s|%d|%s" % [ad, v, tip]] = true
	var tablo := {}
	var n := 0
	var gecen := 0
	var model_ok := {}
	var anahtarlar: Array = is_.keys()
	anahtarlar.sort()
	for key: String in anahtarlar:
		var pa := key.split("|")
		var ad := pa[0]
		var v := int(pa[1])
		var tip := pa[2]
		var pm := IstEvler.mesh(v, tip, 0)
		var pf := pm.get_faces() if pm != null else PackedVector3Array()
		var r: Dictionary = Kare.sonda_olc(v, tip, ad, PackedVector3Array(), pf)
		var ok := true
		for k2: String in r:
			if k2.ends_with("_ok") and not bool(r[k2]):
				ok = false
		r["gecti"] = ok
		if pm != null:
			var pr: Dictionary = Kare.sonda_olc(v, tip, "prosedurel", pf)
			var pk := {}
			for k2: String in pr:
				if k2.ends_with("_fark"):
					pk[k2] = pr[k2]
			r["prosedurel"] = pk
		var d := IstEvler.dims(v)
		var wy := IstEvler.pencere_y(IstEvler.GF, d.y, 0)
		if wy > 0.0:
			var fs: Array = []
			for wx: float in [-d.x / 3.0, 0.0, d.x / 3.0]:
				var cz := IstEvModel.cephe_z(ad, wx, wy)
				fs.append(snappedf(d.z * 0.5 + IstEvler.OVER + 0.06 - cz, 0.01) if not is_nan(cz) else null)
			r["levha_z_fark"] = fs
		print("EV29SONDA ", JSON.stringify(r))
		tablo[key] = ok
		n += 1
		if ok:
			gecen += 1
		model_ok[ad] = bool(model_ok.get(ad, true)) and ok
	var f := FileAccess.open(TABLO, FileAccess.WRITE)
	f.store_string(JSON.stringify({"not": "G29 sonda (tests/_ev29/sonda.tscn): model|v|tip -> gecti; IstEvModel geçmeyeni eşlemez", "sonuc": tablo}, "\t", true))
	f.close()
	var mg := 0
	for ad in model_ok:
		if model_ok[ad]:
			mg += 1
	print("EV29SONDA_OZET ornek=%d gecen=%d model=%d tumu_gecen_model=%d tablo=%s" % [n, gecen, model_ok.size(), mg, TABLO])
	get_tree().quit(0)
