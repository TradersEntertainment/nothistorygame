class_name IstEvModel
extends RefCounted
## G29: v2 şehrinin evleri gerçekçi modellerle (Tripo `ev3` kiti; docs/_ajan/gorev/G29_ev.md).
##
## Her `ev3` modeli şehrin bir ev SINIFINDAN türetildi ve o sınıfın temsilcisi prosedürel evin (IstEvler.mesh) AABB'sine
## oturtuldu: köken taban ortası, zemin y≈0, cephe +z. Yani evin xf'iyle ölçek 1, dönüş 0, gömme yok (DÜZELTME 5).
## Çarpışma ve tırmanma değişmez (IstEvler.shapes, sehir.gd _cell_col); model ona oturur.
##
## Çizim (DÜZELTME 2): model evler birleşik ağa pişirilmez. 64 m hücre başına, model parçası başına bir MultiMesh
## (GModel.pismis_ag: dönüşüm köşelere gömülü, LOD üretilmiş), 0–MODEL_M m. Aynı hücrede aynı evlerin prosedürel
## orta katmanı (IstEvler.mesh lod 1, birleşik) MODEL_M–IstSehir.MID; uzak (lod 2) katman sehir.gd'de olduğu gibi.
## İkisi aynı düğüm konumundan ölçülür: geçişte delik ya da çift görüntü yok.
##
## Ya hep ya hiç (KARARLARIM 5): şehirde kullanılan bütün (v, tip)'lerin modeli yoksa v2 bayrağı kapalı kalır ve eksik
## liste "EV29 model_iste" satırlarıyla basılır. EVMODEL=0 kapatır, EVMODEL=1 eksik varken de açar (yalnız test/kıyas).
## GMODEL=0 hepsini kapatır (eski prosedürel kit bozulmadan).

const KATEGORI := "ev3"
const MODEL_M := 200.0          # model en çok bu uzaklıkta (KARARLARIM 3)
const HUCRE := 64.0             # model MultiMesh hücresi
const TON := 0.05               # örnek başına ton farkı (palet içinde ±%5)
const TON_KADEME := 3           # 2–3 kademeli ton (DÜZELTME 4)
const SAPMA := 0.08             # en yakın sınıf: eksen başına ±%8

static var _kat_ok := false
static var _uye := {}           # "v|tip" → [ad]
static var _sinif_ad := {}      # sınıf anahtarı → [ad]
static var _cozum := {}         # "v|tip" → [ad] ([]: prosedürel)
static var _bilgi := {}         # ad → {ab, pts}
static var etkin := false       # bu kuruluşta v2 model evleri açık mı (hazirla)
static var eksik := {}          # "v|tip" → örnek sayısı (model iste)
static var say := {}            # sayaçlar (rapor)
static var _bayrak := ""


## EVMODEL ortam/komut bayrağı: "0" kapalı, "1" zorla açık (eksik sınıf varken de), "" kural (tam kapsama)
static func bayrak() -> String:
	if _bayrak == "":
		_bayrak = "kural"
		var e := OS.get_environment("EVMODEL")
		if e == "0" or e == "1":
			_bayrak = e
		for a: String in OS.get_cmdline_user_args():
			if a == "--evmodel=0":
				_bayrak = "0"
			elif a == "--evmodel=1":
				_bayrak = "1"
	return _bayrak


## Sınıf anahtarı: (cephe L, saçak H, derinlik D, taban tip, over, cati, merdiven); çarpışma bu alanlardan
static func sinif(v: int, tip: String) -> String:
	var d := IstEvler.dims(v)
	var p := IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)
	return "%.1f|%.1f|%.1f|%s|%.1f|%s|%s" % [d.x, d.y, d.z, String(p["tip"]), float(p["over"]), String(p["cati"]), "m" if bool(p["merdiven"]) else "-"]


## ev3 katalog satırları: `uyeler` ([[v, tip], …]) ve kaynak örneğin sınıfı
static func _katalog() -> void:
	if _kat_ok:
		return
	_kat_ok = true
	var kat := GModel.katalog()
	for ad: String in kat:
		var k: Dictionary = kat[ad]
		if String(k.get("kategori", "")) != KATEGORI or not GModel.var_mi(ad):
			continue
		var uy = k.get("uyeler", [])
		if uy is Array:
			for u in uy:
				if u is Array and (u as Array).size() >= 2:
					var key := "%d|%s" % [int(u[0]), String(u[1])]
					if not _uye.has(key):
						_uye[key] = []
					(_uye[key] as Array).append(ad)
		if k.has("kaynak_v") and k.has("kaynak_tip"):
			var s := sinif(int(k["kaynak_v"]), String(k["kaynak_tip"]))
			if not _sinif_ad.has(s):
				_sinif_ad[s] = []
			(_sinif_ad[s] as Array).append(ad)
	for key in _uye:
		(_uye[key] as Array).sort()
	for s in _sinif_ad:
		(_sinif_ad[s] as Array).sort()


static func model_sayisi() -> int:
	_katalog()
	var hepsi := {}
	for key in _uye:
		for ad in _uye[key]:
			hepsi[ad] = true
	for s in _sinif_ad:
		for ad in _sinif_ad[s]:
			hepsi[ad] = true
	return hepsi.size()


## (v, tip) → aday modeller (Hedef 1): uyeler → aynı sınıf → en yakın sınıf (over/cati/merdiven/tip aynı, eksen ±%8)
static func adaylar(v: int, tip: String) -> Array:
	var key := "%d|%s" % [v, tip]
	if _cozum.has(key):
		return _cozum[key]
	_katalog()
	var out: Array = []
	if _uye.has(key):
		out = _uye[key]
	else:
		var s := sinif(v, tip)
		if _sinif_ad.has(s):
			out = _sinif_ad[s]
		else:
			var a := s.split("|")
			var en := INF
			for s2: String in _sinif_ad:
				var b := s2.split("|")
				if a[3] != b[3] or a[4] != b[4] or a[5] != b[5] or a[6] != b[6]:
					continue
				var fark := 0.0
				var tut := true
				for i in 3:
					var f := absf(float(b[i]) / maxf(float(a[i]), 0.01) - 1.0)
					fark = maxf(fark, f)
					tut = tut and f <= SAPMA
				if tut and fark < en:
					en = fark
					out = _sinif_ad[s2]
	_cozum[key] = out
	return out


## Bir anahtar ("ev|v|tip") bu kuruluşta modelle mi çiziliyor
static func model_mi(key: String) -> bool:
	if not etkin or not key.begins_with("ev|"):
		return false
	var p := key.split("|")
	if p.size() < 3 or p[2].begins_with("c_"):
		return false            # çatı rotası parçaları kapsam dışı (DÜZELTME 8): prosedürel kalır
	return not adaylar(int(p[1]), p[2]).is_empty()


## Kuruluş başında (sehir.gd _layers2): kullanılan bütün (v, tip)'lerin modeli var mı; yoksa kapalı + eksik listesi
static func hazirla(g1: Dictionary, isik := {}) -> void:
	etkin = false
	eksik.clear()
	say.clear()
	if not IstSehir.v2 or not GModel.acik() or bayrak() == "0":
		print("EV29 v2 kapali (bayrak=%s gmodel=%s)" % [bayrak(), GModel.acik()])
		_isik_kayit.clear()
		return
	var sayi := {}
	for ck in g1:
		for key: String in g1[ck]:
			if key.begins_with("ev|") and not key.split("|")[2].begins_with("c_"):
				sayi[key] = int(sayi.get(key, 0)) + (g1[ck][key] as Array).size()
	var var_n := 0
	var ev_n := 0
	for key: String in sayi:
		var p := key.split("|")
		ev_n += int(sayi[key])
		if adaylar(int(p[1]), p[2]).is_empty():
			eksik[key] = sayi[key]
		else:
			var_n += int(sayi[key])
	etkin = eksik.is_empty() or bayrak() == "1"
	if model_sayisi() == 0:
		etkin = false
	say["ev"] = ev_n
	say["modelli"] = var_n
	say["anahtar"] = sayi.size()
	say["eksik_anahtar"] = eksik.size()
	print("EV29 v2 etkin=%s bayrak=%s model=%d anahtar=%d eksik_anahtar=%d ev=%d modelli=%d" % [etkin, bayrak(), model_sayisi(), sayi.size(), eksik.size(), ev_n, var_n])
	var ks := eksik.keys()
	ks.sort()
	for key: String in ks:
		var p := key.split("|")
		print("EV29 model_iste v=%s tip=%s sinif=%s sayi=%d" % [p[1], p[2], sinif(int(p[1]), p[2]), int(eksik[key])])
	if etkin:
		var adlar := {}
		for key: String in sayi:
			var p := key.split("|")
			for ad in adaylar(int(p[1]), p[2]):
				adlar[ad] = true
		GModel.on_yukle(adlar.keys())
	isik_duzelt(isik)


## Örneğin modeli: birden çok aday varsa konumdan tohumla (Hedef 1). Ardışık özdeşlik (Hedef 4) sokak dizicisinin
## (v, tip) çeşidinden gelir; tests/_ev29 sayar (EV29 ardisik).
static func sec(v: int, tip: String, pos: Vector3) -> String:
	var a := adaylar(v, tip)
	if a.is_empty():
		return ""
	if a.size() == 1:
		return a[0]
	var h := absi(hash(Vector2i(floori(pos.x * 2.0), floori(pos.z * 2.0))))
	return a[h % a.size()]


## Model yerel kutusu ve noktaları (GModel şablonundan; ölçek 1, model ekseni = ev yereli)
static func bilgi(ad: String) -> Dictionary:
	if _bilgi.has(ad):
		return _bilgi[ad]
	var ab := GModel.kutu(ad)
	var pts: PackedVector3Array = (GModel._bilgi.get(ad, {}) as Dictionary).get("noktalar", PackedVector3Array())
	_bilgi[ad] = {"ab": ab, "pts": pts}
	return _bilgi[ad]


## Oturtulmuş modelin hedefi: GModel.donusum yatay ortalar ve tabanı −GOMME'ye indirir; ofs bunu geri alır (kimlik)
static func hedef(ad: String) -> Dictionary:
	var ab: AABB = bilgi(ad)["ab"]
	var c := ab.get_center()
	return {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0, "ofs": Vector3(c.x, ab.position.y, c.z)}


## Modelin üçgenleri (ev yereli; ölçek 1): ışın sorguları için
static var _yuz := {}

static func _yuzler(ad: String) -> PackedVector3Array:
	if _yuz.has(ad):
		return _yuz[ad]
	var out := PackedVector3Array()
	for e: Dictionary in GModel._sablon_of(ad):
		var m: Mesh = e["mesh"]
		var xf: Transform3D = e["xf"]
		for q: Vector3 in m.get_faces():
			out.append(xf * q)
	_yuz[ad] = out
	return out


## Işın ile üçgenler (Möller–Trumbore): en yakın t (yok: INF)
static func _isin(f: PackedVector3Array, o: Vector3, d: Vector3) -> float:
	var en := INF
	var i := 0
	while i + 2 < f.size():
		var a := f[i]
		var e1 := f[i + 1] - a
		var e2 := f[i + 2] - a
		i += 3
		var pv := d.cross(e2)
		var det := e1.dot(pv)
		if absf(det) < 1e-9:
			continue
		var inv := 1.0 / det
		var tv := o - a
		var u := tv.dot(pv) * inv
		if u < 0.0 or u > 1.0:
			continue
		var qv := tv.cross(e1)
		var w := d.dot(qv) * inv
		if w < 0.0 or u + w > 1.0:
			continue
		var t := e2.dot(qv) * inv
		if t > 0.0 and t < en:
			en = t
	return en


static var _cz := {}

## Cephe yüzünün z'si (ev yereli) (x, y)'de: önden (+z) geriye ışın. Gece pencere levhası ve kandil modele yaslanır.
## Ölçülemezse (ışın modele değmez) NAN.
static func cephe_z(ad: String, x: float, y: float) -> float:
	var key := "%s|%.1f|%.1f" % [ad, x, y]
	if _cz.has(key):
		return _cz[key]
	var t := _isin(_yuzler(ad), Vector3(x, y, 60.0), Vector3(0, 0, -1))
	var z := 60.0 - t if t < INF else NAN
	_cz[key] = z
	return z


## Modelin (x, z)'deki üst yüzeyi (ev yereli y; yukarıdan aşağı ışın). Yoksa NAN.
static func ust_y(ad: String, x: float, z: float) -> float:
	var key := "u%s|%.1f|%.1f" % [ad, x, z]
	if _cz.has(key):
		return _cz[key]
	var t := _isin(_yuzler(ad), Vector3(x, 80.0, z), Vector3(0, -1, 0))
	var y := 80.0 - t if t < INF else NAN
	_cz[key] = y
	return y


static func ust_y_v(ad: String, x: float, z: float, vars: float) -> float:
	var y := ust_y(ad, x, z)
	return vars if is_nan(y) else y


## hayat_veri ve öteki yerleştiriciler için: örneğin modeli (etkin değilse ya da modelsizse "")
static func ad_ev(v: int, tip: String, pos: Vector3) -> String:
	return sec(v, tip, pos) if etkin else ""


## Gece pencere levhasının z'si (sehir.gd _isik): model evde modelin cephe yüzü + 0,03; değilse prosedürel değer
static func pencere_z(v: int, tip: String, pos: Vector3, x: float, y: float, z_eski: float) -> float:
	if not etkin:
		return z_eski
	var ad := sec(v, tip, pos)
	if ad == "":
		return z_eski
	var z := cephe_z(ad, x, y)
	return z_eski if is_nan(z) else z + 0.03


## Gece pencere levhaları (sehir.gd _isik; KARARLARIM 4): kurulurken kaydedilir, hazirla'da model evlerinkinin z'si
## modelin cephe yüzüne çekilir (prosedürel formül çıkma olmayan evde de +OVER koyuyordu: levha havada)
static var _isik_kayit: Array = []

static func isik_kaydet(ck: Vector2i, i: int, v: int, tip: String, xf: Transform3D, wx: float, wy: float) -> void:
	_isik_kayit.append([ck, i, v, tip, xf, wx, wy])


static func isik_duzelt(isik: Dictionary) -> void:
	var n := 0
	if etkin:
		for r: Array in _isik_kayit:
			var ck: Vector2i = r[0]
			if not isik.has(ck) or int(r[1]) >= (isik[ck] as Array).size():
				continue
			var xf: Transform3D = r[4]
			var ad := sec(int(r[2]), String(r[3]), xf.origin)
			if ad == "":
				continue
			var z := cephe_z(ad, float(r[5]), float(r[6]))
			if is_nan(z):
				continue
			var t: Transform3D = isik[ck][int(r[1])]
			isik[ck][int(r[1])] = Transform3D(t.basis, xf * Vector3(float(r[5]), float(r[6]), z + 0.03))
			n += 1
	say["isik_model"] = n
	_isik_kayit.clear()


## Örnek tonu (2–3 kademe, palet içinde ±%5): MultiMesh örnek rengi (malzemede vertex_color_use_as_albedo)
static func ton(pos: Vector3) -> Color:
	var k := absi(hash(Vector2i(floori(pos.x), floori(pos.z)))) % TON_KADEME
	var f := 1.0 + TON * (float(k) / float(TON_KADEME - 1) * 2.0 - 1.0)
	return Color(f, f, f * (1.0 - 0.01 * float(k)), 1.0)


static var _mat_ton := {}

static func _ton_mat(m: Material) -> Material:
	if not (m is BaseMaterial3D):
		return m
	if _mat_ton.has(m):
		return _mat_ton[m]
	var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
	d.vertex_color_use_as_albedo = true
	_mat_ton[m] = d
	return d


## Model evlerin katmanları (sehir.gd _layers2'den tek satır): g1'deki (144 m) model örnekleri 64 m hücrelere yeniden
## bölünür; her hücrede model MultiMesh'leri (0–MODEL_M) ve aynı evlerin prosedürel orta katmanı (MODEL_M–mid).
static func katmanlar(host: Node3D, g1: Dictionary, mid: float) -> void:
	if not etkin:
		return
	var t0 := Time.get_ticks_usec()
	var hucreler := {}          # Vector2i → {"ad": {ad: [xf]}, "ev": {key: [xf]}}
	for ck in g1:
		for key: String in g1[ck]:
			if not model_mi(key):
				continue
			var p := key.split("|")
			for xf: Transform3D in g1[ck][key]:
				var hk := Vector2i(floori(xf.origin.x / HUCRE), floori(xf.origin.z / HUCRE))
				if not hucreler.has(hk):
					hucreler[hk] = {"ad": {}, "ev": {}}
				var hc: Dictionary = hucreler[hk]
				var ad := sec(int(p[1]), p[2], xf.origin)
				if not hc["ad"].has(ad):
					hc["ad"][ad] = []
				(hc["ad"][ad] as Array).append(xf)
				if not hc["ev"].has(key):
					hc["ev"][key] = []
				(hc["ev"][key] as Array).append(xf)
	var mm_n := 0
	var ornek := 0
	for hk: Vector2i in hucreler:
		LoadingScreen.nabiz("ev29_hucre")
		var hc: Dictionary = hucreler[hk]
		var cen := Vector3((hk.x + 0.5) * HUCRE, 0.0, (hk.y + 0.5) * HUCRE)
		var yy := 0.0
		var nn := 0
		for ad: String in hc["ad"]:
			for xf: Transform3D in hc["ad"][ad]:
				yy += xf.origin.y
				nn += 1
		cen.y = yy / maxf(nn, 1)
		var kok := Node3D.new()
		kok.name = "EvModel_%d_%d" % [hk.x, hk.y]
		kok.position = cen
		host.add_child(kok)
		for ad: String in hc["ad"]:
			var xs: Array = hc["ad"][ad]
			var ags := GModel.pismis_ag(ad, hedef(ad), true)
			for mesh: Mesh in ags:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = mesh
				mm.instance_count = xs.size()
				var local: Array = []
				for i in xs.size():
					var xf: Transform3D = xs[i]
					var lx := Transform3D(xf.basis, xf.origin - cen)
					local.append(lx)
					mm.set_instance_transform(i, lx)
					mm.set_instance_color(i, ton(xf.origin))
				var mi := MultiMeshInstance3D.new()
				mi.name = "EvMM_" + ad
				mi.multimesh = mm
				for si in mesh.get_surface_count():
					mi.set_surface_override_material(si, _ton_mat(mesh.surface_get_material(si)))
				mi.set_meta("gmodel", ad)
				mi.set_meta("no_bake", true)
				mi.set_meta("no_walk", true)
				mi.set_meta("xforms", local)
				mi.visibility_range_end = MODEL_M
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				kok.add_child(mi)
				mm_n += 1
			ornek += xs.size()
		# aynı evlerin prosedürel orta katmanı (MODEL_M–mid): birleşik tek ağ (malzeme başına yüzey)
		var orta := _birlesik(hc["ev"], cen)
		if orta:
			orta.visibility_range_begin = MODEL_M
			orta.visibility_range_end = mid
			orta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(orta)
	say["hucre"] = hucreler.size()
	say["mm"] = mm_n
	say["ornek"] = ornek
	say["kur_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	print("EV29 katman hucre=%d mm=%d ornek=%d kur_ms=%.1f" % [hucreler.size(), mm_n, ornek, say["kur_ms"]])


## Prosedürel orta ağların (IstEvler.mesh lod 1) tek ağa toplanışı; konum düğüm yereli (kok konumu cen)
static func _birlesik(gruplar: Dictionary, cen: Vector3) -> MeshInstance3D:
	var by_mat := {}
	for key: String in gruplar:
		var p := key.split("|")
		var m := IstEvler.mesh(int(p[1]), p[2], 1)
		if m == null:
			continue
		for si in m.get_surface_count():
			var sm: Material = m.surface_get_material(si)
			var mk := IstSehir._mat_key(sm)
			if not by_mat.has(mk):
				var nst := SurfaceTool.new()
				nst.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_mat[mk] = [nst, sm]
			for xf: Transform3D in gruplar[key]:
				(by_mat[mk][0] as SurfaceTool).append_from(m, si, Transform3D(xf.basis, xf.origin - cen))
	if by_mat.is_empty():
		return null
	var am := ArrayMesh.new()
	for mk in by_mat:
		(by_mat[mk][0] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, by_mat[mk][1])
	var mi := MeshInstance3D.new()
	mi.name = "EvOrta"
	mi.mesh = am
	mi.set_meta("no_walk", true)
	return mi


## Disk önbelleği imzasına girecek parçalar (DÜZELTME 3): eşleme dosyası, katalog ve bayraklar
static func imza_parcalari() -> Array:
	return ["res://scripts/world/ist/ev_model.gd", GModel.KATALOG, "gm=%s|ev=%s" % [GModel.acik(), bayrak()]]
