class_name IstSokak
extends RefCounted
## İstanbul v2 sokak ağı ve mahalle dokusu (VERİ; düğümleri IstSehir.attach_v2 ve IstMahalleDoku kurar).
##
## Dünya koordinatı IstGeo'dan (x = doğu × S, z = −kuzey × S). Evler ve sokaklar gerçek boyda (1:1).
## 1. Doluluk ızgarası (2 m): 0 boş, 1 yol, 2 ev, 3 anıt/sur bandı, 4 şehir dışı/deniz, 5 doku (bostan, harabe, kilise,
##    meydan), 6 avlu (ev sırasının arkasındaki duvarlı iç bahçe).
## 2. Sokaklar: Mese ve iki kolu (15 m; taş döşeme), kapılardan Mese'ye inen yollar (6 m; kaldırım taşı), Haliç/Marmara
##    deniz kapılarından yokuşlar, surların iç yüzü boyunca savunma yolu (4 m; sur ile ev sırası arası ~5–6 m), mahalle
##    içi organik sokaklar (rastgele yürüyüş, ızgara değil; 4–5 m; sıkıştırılmış toprak), yamaçta basamaklı sokak.
## 3. Evler: sokak kenarında bitişik sıra (ortak duvar, aralık 0); sıralar arası ya 0 (bitişik) ya ≥ 1,4 m geçit
##    (taban dikdörtgenleri arasındaki en kısa uzaklıkla, kesin); cephe (+z) sokağa. Tip ve kat mahalleye göre
##    (IstEvler.ornekler): çoğu 1–2 katlı; 3 katlı yalnız çarşıda ve Latin mahallelerinde; yoksul kulübe, avlulu konak,
##    han, fırın, demirci, ambar, harap ev. Sıranın arkasında avlu (duvar + kapı ağzı + ağaç/kuyu: IstMahalleDoku).
## 4. Doku: boş kalan 40 m'lik karelere bostan, bağ, tarla, bahçe, harabe, mahalle kilisesi/şapel, meydan/kuyu; evsiz
##    her kareye en az bir öğe (oge: kuyu, ağıl ve sürü, çiftlik evi, mezarlık, ayrıntı köşeleri…).
## Oynanış: her sıranın ilk evi sokaktan çatıya yol taşır (dükkân: sandık → tente; teras/kule: dış merdiven;
## sundurmalı ev: sıra → sundurma). Avlunun kapı ağzı var (çukur değil).

const Bekle := preload("res://scripts/veri/bekle.gd")

const G := 2.0
const SurHub := preload("res://scripts/world/ist/sur_set_hub.gd")
const MESE_W := 15.0
const YOL_W := 6.0
const SOKAK_W := 4.0
const SAVUNMA_W := 4.0
const GECIT := 1.4

var x0 := 0.0
var z0 := 0.0
var nx := 0
var nz := 0
var occ := PackedByteArray()
var rid := PackedInt32Array()         # hücredeki yolun kimliği (−1 yok)
var streets: Array = []               # {pts: PackedVector2Array, w, tur, ad}
var houses: Array = []                # {c: Vector2, yaw, v, tip, sira: int, on: Vector2}
var doku: Array = []                  # {tur, c: Vector2, alan: Vector2, yaw, tohum, mt}
var meydan: Array = []                # {c: Vector2, yaw, tohum}
var avlu: Array = []                  # {c, u, v, hx, hz, kapi: int (0 sol, 1 sağ, 2 arka), tohum, h: duvar yüksekliği, mt}
var oge: Array = []                   # {tur, c: Vector2, yaw, tohum} (IstMahalleDoku kurar)
var eser_meydan: Array = []           # [{id, c, r0 (taban), R (meydan dış), unlu}] (DOKU-3)
var zemin_ek: Array = []              # [{c, r, tur}] döşeli meydan diskleri (Augustaion, forumlar, kapı/iskele önleri)
var rows := 0
var _mcache := {}
var _rects := {}                      # Vector2i(16 m) → [[PackedVector2Array, sıra]]
var _halic := PackedVector2Array()
var stats := {}
var _son_red := ""
var ob_imza := ""                     # DOKU-4: bu verinin önbellek imzası (bağlı katmanlar kendi imzalarına katar)
var _sira_bilgi: Array = []           # avlu için: [merkez, d, nrm, boy, derinlik, tür, sıra]
## ÇATI ROTASI (IstCati.uygula; önbellekten sonra eklenir): Ayasofya–Yerebatan–Hipodrom çatı mahallesinin parçaları
var cati_parca: Array = []
## G22b: sur ardı dolgusunun özeti (sonda ve rapor: taban uzunlukları, yol noktaları, sayılar; önbellekte)
var dolgu: Dictionary = {}


# ---------------------------------------------------------------- ızgara

func _ix(x: float, z: float) -> int:
	var i := int(floor((x - x0) / G))
	var j := int(floor((z - z0) / G))
	if i < 0 or j < 0 or i >= nx or j >= nz:
		return -1
	return j * nx + i


func cell(x: float, z: float) -> int:
	var k := _ix(x, z)
	return 4 if k < 0 else occ[k]


## Eşya konabilir zemin: boş hücre, doku yaması ya da yolu olmayan sıkışık toprak (_toprak_disc)
func bos_toprak(x: float, z: float) -> bool:
	var k := _ix(x, z)
	return k >= 0 and (occ[k] in [0, 5] or (occ[k] == 1 and rid[k] < 0))


## G22b: dolgudan önceki hücre değeri (eski kayıtların çizim anı denetimleri için; dolgu yoksa cell ile aynı)
var _taban_deg := {}
func cell_taban(x: float, z: float) -> int:
	var k := _ix(x, z)
	if k < 0:
		return 4
	if _taban_deg.is_empty() and dolgu.has("degisen"):
		var dg: PackedInt32Array = dolgu["degisen"]
		var de: PackedByteArray = dolgu["degisen_eski"]
		for i in dg.size():
			_taban_deg[dg[i]] = de[i]
		if _taban_deg.is_empty():
			_taban_deg[-1] = 0
	return int(_taban_deg.get(k, occ[k]))


func cell_c(i: int, j: int) -> Vector2:
	return Vector2(x0 + (i + 0.5) * G, z0 + (j + 0.5) * G)


## Çokgeni tarama çizgisiyle doldur (val), yalnız 'from' değerli hücreleri değiştirir
func _fill_poly(poly: PackedVector2Array, val: int, from: int) -> void:
	for j in nz:
		var z := z0 + (j + 0.5) * G
		var xs: Array = []
		for a in poly.size():
			var p := poly[a]
			var q := poly[(a + 1) % poly.size()]
			if (p.y <= z and q.y > z) or (q.y <= z and p.y > z):
				xs.append(p.x + (z - p.y) / (q.y - p.y) * (q.x - p.x))
		xs.sort()
		for b in range(0, xs.size() - 1, 2):
			var i0 := maxi(0, int(ceil((float(xs[b]) - x0) / G - 0.5)))
			var i1 := mini(nx - 1, int(floor((float(xs[b + 1]) - x0) / G - 0.5)))
			for i in range(i0, i1 + 1):
				if occ[j * nx + i] == from:
					occ[j * nx + i] = val


## Kalın çizgi (genişlik w) hücrelerine val yaz; yol ise kimliğini de
func _stamp_seg(a: Vector2, b: Vector2, w: float, val: int, id := -1, only_free := false) -> void:
	var r := w * 0.5
	var lo := Vector2(minf(a.x, b.x) - r, minf(a.y, b.y) - r)
	var hi := Vector2(maxf(a.x, b.x) + r, maxf(a.y, b.y) + r)
	var i0 := maxi(0, int((lo.x - x0) / G))
	var i1 := mini(nx - 1, int((hi.x - x0) / G))
	var j0 := maxi(0, int((lo.y - z0) / G))
	var j1 := mini(nz - 1, int((hi.y - z0) / G))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var c := Vector2(x0 + (i + 0.5) * G, z0 + (j + 0.5) * G)
			if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) <= r:
				var k := j * nx + i
				if only_free and occ[k] != 0:
					continue
				if occ[k] == 4 and val != 3:
					continue
				occ[k] = val
				if id >= 0:
					rid[k] = id


func _stamp_disc(c: Vector2, r: float, val: int) -> void:
	_stamp_seg(c, c + Vector2(0.01, 0), r * 2.0, val)


## Döndürülmüş dikdörtgen (merkez c, eksenler u (en), v (derinlik), yarı boylar hx, hz) içindeki hücreler
func _rect_cells(c: Vector2, u: Vector2, v: Vector2, hx: float, hz: float, pay := 0.0) -> PackedInt32Array:
	var out := PackedInt32Array()
	var ext := absf(u.x) * hx + absf(v.x) * hz
	var ezt := absf(u.y) * hx + absf(v.y) * hz
	var i0 := maxi(0, int((c.x - ext - x0) / G))
	var i1 := mini(nx - 1, int((c.x + ext - x0) / G))
	var j0 := maxi(0, int((c.y - ezt - z0) / G))
	var j1 := mini(nz - 1, int((c.y + ezt - z0) / G))
	if c.x - ext < x0 or c.y - ezt < z0 or c.x + ext > x0 + nx * G or c.y + ezt > z0 + nz * G:
		out.append(-1)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var d := Vector2(x0 + (i + 0.5) * G, z0 + (j + 0.5) * G) - c
			if absf(d.dot(u)) <= hx + pay and absf(d.dot(v)) <= hz + pay:
				out.append(j * nx + i)
	return out


static func _poly(c: Vector2, u: Vector2, v: Vector2, hx: float, hz: float) -> PackedVector2Array:
	return PackedVector2Array([c - u * hx - v * hz, c + u * hx - v * hz, c + u * hx + v * hz, c - u * hx + v * hz])


## Kesin aralık kuralı: yeni dikdörtgen başka sıraların/avluların dikdörtgenleriyle ya bitişik (≤ 5 cm, iç içe değil)
## ya da ≥ 1,4 m uzak. own: aynı sıra (bitişik sayılır)
func _gap_ok(pg: PackedVector2Array, own: int) -> bool:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pg:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for j in range(floori((lo.y - 2.0) / 16.0), floori((hi.y + 2.0) / 16.0) + 1):
		for i in range(floori((lo.x - 2.0) / 16.0), floori((hi.x + 2.0) / 16.0) + 1):
			for r: Array in _rects.get(Vector2i(i, j), []):
				if int(r[1]) == own:
					continue
				var qlo: Vector2 = r[2]
				var qhi: Vector2 = r[3]
				if qlo.x > hi.x + GECIT or qlo.y > hi.y + GECIT or qhi.x < lo.x - GECIT or qhi.y < lo.y - GECIT:
					continue
				var q: PackedVector2Array = r[0]
				var ov := Geometry2D.intersect_polygons(pg, q)
				var alan := 0.0
				for o: PackedVector2Array in ov:
					alan += absf(_area(o))
				if alan > 0.02:
					_son_red = "ortusme_%s" % ("ayni_sokak" if int(r[1]) >= 0 else "x")
					stats["red_" + _son_red] = int(stats.get("red_" + _son_red, 0)) + (1 if own >= 0 else 0)
					return false
				var d := poly_gap(pg, q) if alan <= 0.02 else 0.0
				if d > 0.05 and d < GECIT:
					if own >= 0:
						stats["red_dar_%d" % int(d * 10.0)] = int(stats.get("red_dar_%d" % int(d * 10.0), 0)) + 1
					return false
	return true


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return a * 0.5


func _rect_add(pg: PackedVector2Array, own: int) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pg:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for j in range(floori(lo.y / 16.0), floori(hi.y / 16.0) + 1):
		for i in range(floori(lo.x / 16.0), floori(hi.x / 16.0) + 1):
			var k := Vector2i(i, j)
			if not _rects.has(k):
				_rects[k] = []
			_rects[k].append([pg, own, lo, hi])


# ---------------------------------------------------------------- kurulum

## Surların iç yüzünün hattan uzaklığı (sur kesiti 1:1: iç sur yarı kalınlığı + iç merdiven payı)
const SUR_IC := {"kara_suru": 2.6, "blakherna_suru": 2.4, "marmara_suru": 1.8, "halic_suru": 1.6, "galata_suru": 1.8}

## foot: [Vector3(x, r, z)] anıt tabanları; bands: [[PackedVector2Array, yarı genişlik]] surlar (iç yanında boş şerit)
func build(foot: Array, bands: Array, gates: Array, tohum := 1453) -> void:
	var t0 := Time.get_ticks_msec()
	# DOKU-4 (yükleme): aynı girdi + aynı arazi + aynı kod için sonuç diskte (user://ist_onbellek); ilk açılışta yazılır
	var imza := _build_imza(foot, bands, gates, tohum)
	ob_imza = imza
	var ob = onbellek_oku("sokak", imza)
	if ob is Dictionary and _onbellekten(ob):
		stats["onbellek"] = "okundu"
		stats["ms"] = Time.get_ticks_msec() - t0
		LoadingScreen.nabiz("sokak_ob")
		cati_parca = IstCati.uygula(self)
		LoadingScreen.nabiz("sokak_cati")
		katman_bagla()
		return
	_build_hesapla(foot, bands, gates, tohum)
	LoadingScreen.nabiz("sokak_hesap")
	onbellek_yaz("sokak", imza, _onbellege())
	LoadingScreen.nabiz("sokak_yaz")
	stats["onbellek"] = "yazildi" if onbellek_kip == "" else onbellek_kip
	stats["ms"] = Time.get_ticks_msec() - t0
	cati_parca = IstCati.uygula(self)
	LoadingScreen.nabiz("sokak_cati")
	katman_bagla()


# ================================================================ DOKU-4: disk önbelleği (ortak yardımcılar)
## Önbellek user://ist_onbellek/<ad>_<imza>.bin (zstd). İmza: sürüm + oyun sürümü + ilgili betiklerin md5'i + girdiler +
## arazi örnekleri (IstGeo.h/su/mahalle): kod, arazi, öteleme ya da bölge yaması değişirse yeni imza (eski dosya silinir).
## Kapatma: komut satırı `--onbellek=yok` (okumaz, yazmaz) ya da `--onbellek=yaz` (okumaz, yazar: soğuk ölçüm).
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const ONBELLEK_DIR := "user://ist_onbellek/"
const ONBELLEK_SURUM := 1
static var onbellek_kip := "?"
static var _md5 := {}


static func _ob_kip() -> String:
	if onbellek_kip == "?":
		onbellek_kip = ""
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--onbellek=") or a.begins_with("onbellek="):
				onbellek_kip = a.get_slice("=", 1)
		if OS.has_environment("IST_ONBELLEK"):
			onbellek_kip = OS.get_environment("IST_ONBELLEK")
	return onbellek_kip


static func dosya_md5(yol: String) -> String:
	if not _md5.has(yol):
		_md5[yol] = FileAccess.get_md5(yol) if FileAccess.file_exists(yol) else ""
	return _md5[yol]


## parcalar: düz veri (dizi, sözlük, sayı, vektör) ya da "res://…" betik yolu (md5'i girer)
## G19: betiğin md5'i okunamıyorsa (paketli oyun: script_export_mode=2, .gd dosyası yok) kodu geçersiz kılan tek şey
## oyunun sürümüdür (res://VERSION): o zaman imzaya girer. Eskiden yalnız application/config/version girerdi; o ayar
## project.godot'ta yok (""), yani paketli oyunda güncellemeden sonra eski önbellek okunabilirdi.
static func onbellek_imza(parcalar: Array) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(var_to_bytes([ONBELLEK_SURUM, str(ProjectSettings.get_setting("application/config/version", "")), Engine.get_version_info().get("hex", 0)]))
	var md5_yok := false
	for p in parcalar:
		if p is String and (p as String).begins_with("res://"):
			var m := dosya_md5(p)
			if m == "":
				md5_yok = true
			ctx.update(("%s:%s" % [p, m]).to_utf8_buffer())
		else:
			ctx.update(var_to_bytes(p))
	if md5_yok:
		ctx.update(("surum:" + _oyun_surumu()).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 20)


static var _surum := "?"


static func _oyun_surumu() -> String:
	if _surum == "?":
		_surum = FileAccess.get_file_as_string("res://VERSION").strip_edges() if FileAccess.file_exists("res://VERSION") else ""
	return _surum


## G19 — Önbellek saklama: her ad (sokak, zemin, avlu, hayat, sokak_esya, dosek, ev) için en son kullanılan ONBELLEK_SAKLA
## imza saklanır (eskiden aynı adın öteki dosyası silinirdi: bölgeye bağlı imzalı önbellekler bölümden bölüme geçince
## silindi, her bölge değişimi soğuk yüklemeydi). "En son" dosya zamanına göre değil: dizin.cfg'de kullanım sırası
## tutulur (okuma ve yazma işaretler). Paralel test parçaları aynı user://'ı paylaşır: dizin kaybı ve eksik dosya zararsız.
const ONBELLEK_SAKLA := 4
const ONBELLEK_DIZIN := ONBELLEK_DIR + "dizin.cfg"


static func onbellek_dokun(ad: String, imza: String) -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	DirAccess.make_dir_recursive_absolute(ONBELLEK_DIR)
	var c := ConfigFile.new()
	c.load(ONBELLEK_DIZIN)
	var n := int(c.get_value("meta", "sayac", 0)) + 1
	c.set_value("meta", "sayac", n)
	c.set_value("kullanim", ad + ":" + imza, n)
	c.save(ONBELLEK_DIZIN)


## dizin: ONBELLEK_DIR'e göre alt klasör ("" ya da "ev/"); imza_of: dosya adından imzayı çıkarır ("" = bu ada ait değil)
static func onbellek_buda(ad: String, simdiki: String, dizin: String, imza_of: Callable) -> void:
	var d := DirAccess.open(ONBELLEK_DIR + dizin)
	if d == null:
		return
	var c := ConfigFile.new()
	c.load(ONBELLEK_DIZIN)
	var dosyalar := {}            # imza → [dosya adları]
	for fn: String in d.get_files():
		var im := String(imza_of.call(fn))
		if im == "":
			continue
		if not dosyalar.has(im):
			dosyalar[im] = []
		(dosyalar[im] as Array).append(fn)
	var sira: Array = []
	for im: String in dosyalar:
		if im != simdiki:
			sira.append([int(c.get_value("kullanim", ad + ":" + im, 0)), im])
	sira.sort()
	sira.reverse()
	for k in sira.size():
		if k < ONBELLEK_SAKLA - 1:
			continue
		var im: String = sira[k][1]
		for fn: String in dosyalar[im]:
			d.remove(fn)          # başka süreç silmişse hata zararsız
		if c.has_section_key("kullanim", ad + ":" + im):
			c.erase_section_key("kullanim", ad + ":" + im)
	c.save(ONBELLEK_DIZIN)


static func _bin_imza(fn: String, ad: String) -> String:
	# ad_<20 onaltılık>.bin (eskiden "sokak_" öneki "sokak_esya_" dosyalarını da siliyordu)
	if fn.length() == ad.length() + 25 and fn.begins_with(ad + "_") and fn.ends_with(".bin"):
		return fn.substr(ad.length() + 1, 20)
	return ""


## Arazinin özeti (dikdörtgen içinde n × n örnek): yükseklik, deniz, mahalle türü; öteleme ve yama dahil
static func arazi_ozeti(r: Rect2, n := 48) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n * n * 2)
	for j in n:
		for i in n:
			var x := r.position.x + r.size.x * (i + 0.5) / n
			var z := r.position.y + r.size.y * (j + 0.5) / n
			out[(j * n + i) * 2] = snappedf(IstGeo.h(x, z), 0.01)
			out[(j * n + i) * 2 + 1] = (1.0 if IstGeo.su(x, z) else 0.0) + 2.0 * float(IstGeo.sehir_ici(x, z))
	return out


static func onbellek_var(ad: String, imza: String) -> bool:
	var var_mi := _ob_kip() not in ["yok", "yaz"] and FileAccess.file_exists(KodImza.oku_yolu(ONBELLEK_DIR + ad + "_" + imza + ".bin"))
	if var_mi:
		onbellek_dokun(ad, imza)
	return var_mi


static func onbellek_oku(ad: String, imza: String) -> Variant:
	if _ob_kip() in ["yok", "yaz"]:
		return null
	var yol := KodImza.oku_yolu(ONBELLEK_DIR + ad + "_" + imza + ".bin")
	if not FileAccess.file_exists(yol):
		return null
	# G19: ana iş parçacığında (kurulum kapsamı/perde/ölçüm açıkken) büyük dosya iş parçacığında açılır; beklerken nabız
	if LoadingScreen.nabiz_acik() and OS.get_thread_caller_id() == OS.get_main_thread_id():
		var kutu := []
		var id := WorkerThreadPool.add_task(func() -> void: kutu.append(_dosya_oku(yol)), false, "ist_onbellek_oku_" + ad)
		var tb := Time.get_ticks_msec()
		while not WorkerThreadPool.is_task_completed(id):
			LoadingScreen.nabiz("onbellek_oku_bekle")
			Bekle.bosalt()
			OS.delay_msec(2)
		Bekle.gorev(id)
		var bekle := Time.get_ticks_msec() - tb
		if bekle > 50:
			print("ISTONBELLEK oku_bekle ad=%s ms=%d" % [ad, bekle])
		var v0 = kutu[0] if not kutu.is_empty() else null
		if v0 != null:
			onbellek_dokun(ad, imza)
		return v0
	var v = _dosya_oku(yol)
	if v != null:
		onbellek_dokun(ad, imza)
	return v


static func _dosya_oku(yol: String) -> Variant:
	var f := FileAccess.open_compressed(yol, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var v = f.get_var(false)
	f.close()
	return v


## arka: büyük önbellekler (avlu, zemin; soğuk açılışta 0,5–1,4 sn sıkıştırma) arka iş parçacığında yazılır: veri ana iş
## parçacığında derin kopyalanır, geçici dosyaya yazılıp adı değiştirilir (yarım dosya okunmaz; okuyan imzalı adı arar).
static func onbellek_yaz(ad: String, imza: String, veri: Variant, arka := false) -> void:
	if _ob_kip() == "yok" or veri == null:
		return
	DirAccess.make_dir_recursive_absolute(ONBELLEK_DIR)
	var t0 := Time.get_ticks_msec()
	var yol := ONBELLEK_DIR + ad + "_" + imza + ".bin"
	if arka:
		var kopya: Variant = (veri as Dictionary).duplicate(true) if veri is Dictionary else veri
		_arka_isler.append(WorkerThreadPool.add_task(_dosya_yaz.bind(yol, kopya), false, "ist_onbellek_" + ad))
	else:
		_dosya_yaz(yol, veri)
	onbellek_dokun(ad, imza)
	onbellek_buda(ad, imza, "", _bin_imza.bind(ad))
	print("ISTONBELLEK yaz ad=%s arka=%s ms=%d" % [ad, arka, Time.get_ticks_msec() - t0])


static var _arka_isler: Array = []


## Biten yazımların kaydını bırakır: görev havuzu bir görevi (ve ona bağlı veri kopyasını) wait_for_task_completion'a dek tutar.
## İlk oynayışta yazılan ordugâh ve zemin verisi oyun kapanana dek bellekte kalıyordu. Süren yazımı beklemez.
static func arka_topla() -> void:
	for i in range(_arka_isler.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_arka_isler[i]):
			Bekle.gorev(_arka_isler[i])
			_arka_isler.remove_at(i)


## Tek dosya, arka iş parçacığında (veri düz: nesne taşımaz, çağıran bir daha değiştirmez)
static func arka_yaz(yol: String, veri: Variant) -> void:
	arka_topla()
	_arka_isler.append(WorkerThreadPool.add_task(_dosya_yaz.bind(yol, veri), false, "ist_onbellek_dosya"))


static func _dosya_yaz(yol: String, veri: Variant) -> void:
	var gecici := yol + ".yaz"
	var f := FileAccess.open_compressed(gecici, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_var(veri, false)
	f.close()
	DirAccess.rename_absolute(gecici, yol)


## Bekleyen arka yazımlar (çıkışta ve testlerde: yarım kalmasın)
static func onbellek_bekle() -> void:
	for id: int in _arka_isler:
		Bekle.gorev(id)
	_arka_isler.clear()


func _build_imza(foot: Array, bands: Array, gates: Array, tohum: int) -> String:
	var tab: Array = []
	var s: Node = IstSehir.active
	if s != null and is_instance_valid(s) and IstSehir.v2:
		for it: Dictionary in s.items:
			if it.has("hat"):
				continue
			var dt: Dictionary = it.get("data", {})
			tab.append([String(it["id"]), it["pos"], float(it["r"]), float(it.get("k", 1.0)), float(it.get("yaw", 0.0)), dt.get("gercek_olcu", Vector3.ZERO), String(dt.get("tur", "")), it.get("damga", []), it.get("yan_damga", [])])
		if s.has_method("oyun_alanlari"):
			tab.append(s.oyun_alanlari())
	var poly := IstGeo.kiyi("yarimada")
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	for p in IstGeo.yol("galata_suru"):
		r = r.expand(p)
	var yollar: Array = []
	for ad: String in ["mese", "mese_kuzey", "mese_guney", "halic_suru", "galata_suru", "kara_suru", "marmara_suru", "blakherna_suru"]:
		yollar.append(IstGeo.yol(ad))
	return onbellek_imza(["res://scripts/world/ist/sokak.gd", "res://scripts/world/ist/evler.gd", "res://scripts/world/ist/geo.gd",
		foot, bands, gates, tohum, tab, poly, yollar, IstGeo.yerler().size(), arazi_ozeti(r, 64),
		"res://scripts/world/ist/sur_set_hub.gd", SurHub.saray_v2()])


const _OB_ALANLAR := ["x0", "z0", "nx", "nz", "occ", "rid", "streets", "houses", "doku", "meydan", "avlu", "oge", "eser_meydan",
	"zemin_ek", "rows", "stats", "_sira_bilgi", "dolgu"]

func _onbellege() -> Dictionary:
	var d := {}
	for a: String in _OB_ALANLAR:
		d[a] = get(a)
	return d


func _onbellekten(d: Dictionary) -> bool:
	for a: String in _OB_ALANLAR:
		if not d.has(a):
			return false
	for a: String in _OB_ALANLAR:
		set(a, d[a])
	return true


func _build_hesapla(foot: Array, bands: Array, gates: Array, tohum: int) -> void:
	var t0 := Time.get_ticks_msec()
	var poly := IstGeo.kiyi("yarimada")
	var gal := IstGeo.yol("galata_suru")
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		LoadingScreen.nabiz("sokak_hesap")
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for p in gal:
		LoadingScreen.nabiz("sokak_hesap")
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	x0 = lo.x - 20.0
	z0 = lo.y - 20.0
	nx = int((hi.x - lo.x + 40.0) / G) + 1
	nz = int((hi.y - lo.y + 40.0) / G) + 1
	occ.resize(nx * nz)
	occ.fill(4)
	rid.resize(nx * nz)
	rid.fill(-1)
	_halic = IstGeo.yol("halic_suru")
	_fill_poly(poly, 0, 4)
	LoadingScreen.nabiz("sokak_hesap")
	if gal.size() >= 3:
		_fill_poly(gal, 0, 4)
	# Deniz (kıyı çokgeni ile arazinin uyuşmadığı yerler) kapalı
	for j in range(0, nz, 3):
		LoadingScreen.nabiz("sokak_hesap")
		for i in range(0, nx, 3):
			var k := j * nx + i
			if occ[k] != 0:
				continue
			var c := cell_c(i + 1, j + 1)
			if IstGeo.su(c.x, c.y) or IstGeo.h(c.x, c.y) < 0.4:
				for b in 3:
					for a in 3:
						if j + b < nz and i + a < nx:
							occ[(j + b) * nx + i + a] = 4
	# Sur bantları; iç yanda iç yüzden 1 m ötesi yeniden açılır (sur dibi evleri yaslanacak), köşe kuleleri kapalı
	for b: Array in bands:
		LoadingScreen.nabiz("sokak_hesap")
		var pl: PackedVector2Array = b[0]
		for i in pl.size() - 1:
			_stamp_seg(pl[i], pl[i + 1], float(b[1]) * 2.0, 3)
	_sur_ic_ac(bands)
	LoadingScreen.nabiz("sokak_hesap")
	if not _taban_kayitlardan():
		for f: Vector3 in foot:
			_stamp_disc(Vector2(f.x, f.z), f.y, 3)
	stats["izgara_ms"] = Time.get_ticks_msec() - t0
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	# 1) Mese ve kolları
	for ad: String in ["mese", "mese_kuzey", "mese_guney"]:
		LoadingScreen.nabiz("sokak_hesap")
		var pl := IstGeo.yol(ad)
		if pl.size() >= 2:
			_add_street(_densify(pl, 14.0), MESE_W, "mese", ad, true)
	# 1b) Galata: rıhtımdan (zincirin ucu) kuleye çıkan ana yokuş ve onu kesen kıyı caddesi
	_galata_yollari()
	LoadingScreen.nabiz("sokak_hesap")
	# 1c) Surların iç yüzü boyunca savunma yolu
	for ad: String in SUR_IC:
		LoadingScreen.nabiz("sokak_hesap")
		_savunma_yolu(ad)
	# 2) Kapılardan Mese'ye inen yollar ve deniz kapılarından yokuşlar
	for g: Array in gates:
		LoadingScreen.nabiz("sokak_hesap")
		_gate_road(g[0] as Vector2, String(g[1]), rng)
	# 2b) DOKU-4 madde 4: bölümlerin oyun alanlarının (hub, Ayasofya meydanı) çevresinde çevre yolu + dört yana bağlantı
	_oyun_alani_yollari()
	LoadingScreen.nabiz("sokak_hesap")
	# 2c) G21: hub kapısından saray avlusunun yeni yerine (SurHub.SARAY_OFS) açık yol; alan evsiz tutulur
	_saray_yolu()
	LoadingScreen.nabiz("sokak_hesap")
	# 3) Mahalle içi organik sokaklar (üç kuşak) ve boş kalan yerleri dolduran ek sokaklar
	var n0 := streets.size()
	for s in range(0, n0):
		LoadingScreen.nabiz("sokak_hesap")
		_lanes_from(s, rng, 0)
	var n1 := streets.size()
	for s in range(n0, n1):
		LoadingScreen.nabiz("sokak_hesap")
		_lanes_from(s, rng, 1)
	for pass_i in 3:
		LoadingScreen.nabiz("sokak_hesap")
		_dolgu_sokaklari(rng, pass_i)
	stats["sokak"] = streets.size()
	stats["sokak_ms"] = Time.get_ticks_msec() - t0
	# 3b) Mahalle kiliseleri ve meydanları için yer (evlerden önce: sık dokuda da kalsın)
	_kilise_yerleri(rng)
	LoadingScreen.nabiz("sokak_hesap")
	# 3c) Eser çevresi meydanları (DOKU-3, kalite notu 13): ünlü eserlerin çevresi evden önce ayrılır (döşeli meydan/avlu)
	_eser_meydanlari()
	LoadingScreen.nabiz("sokak_hesap")
	# 4) Evler: önce savunma yolu ve büyük yollar (sıralar sura ve caddeye yaslansın), sonra sokaklar
	var order: Array = []
	for s in streets.size():
		LoadingScreen.nabiz("sokak_hesap")
		order.append(s)
	var pri := {"savunma": 0, "mese": 1, "yol": 2, "sokak": 3, "basamak": 3}
	order.sort_custom(func(a: int, b: int) -> bool: return int(pri.get(String(streets[a]["tur"]), 3)) < int(pri.get(String(streets[b]["tur"]), 3)))
	for s: int in order:
		LoadingScreen.nabiz("sokak_hesap")
		_houses_along(s, rng)
	# ikinci geçiş: kısa kalan yerlere (sokak sonlarında) tek ev / kısa sıra
	for s: int in order:
		LoadingScreen.nabiz("sokak_hesap")
		_houses_along(s, rng, true)
	# avlular bütün sıralardan sonra (karşı sıranın derinliğini çalmasın)
	for sb: Array in _sira_bilgi:
		LoadingScreen.nabiz("sokak_hesap")
		_avlu_ekle(sb[0], sb[1], sb[2], sb[3], sb[4], sb[5], sb[6], rng)
	_avlu_kapilari()
	stats["ev"] = houses.size()
	stats["sira"] = rows
	stats["avlu"] = avlu.size()
	# 5) Doku ve meydanlar
	_meydanlar(foot)
	LoadingScreen.nabiz("sokak_hesap")
	_eser_meydan_doldur()
	LoadingScreen.nabiz("sokak_hesap")
	_doku(rng)
	LoadingScreen.nabiz("sokak_hesap")
	_ogeler(rng)
	LoadingScreen.nabiz("sokak_hesap")
	# 6) G22b: eski hub dairesinin (sur ardı) ve iç mahalle köşelerinin dolgusu: AYRI rng, yalnız listelerin SONUNA ekler
	_hub_dolgu()
	LoadingScreen.nabiz("sokak_hesap")
	_kuyu_duzeni()
	stats["doku"] = doku.size()
	stats["oge"] = oge.size()
	stats["hesap_ms"] = Time.get_ticks_msec() - t0


## Oyun alanının (dikdörtgen) 4,5 m dışında 5 m'lik kaldırım çevre yolu ve her kenarın ortasından dışarı 70 m bağlantı:
## alanın kenarındaki yeşil şerit kalkar, sokak dokusu (sıra evler, ara sokaklar) çevre yoluna yaslanır.
func _oyun_alani_yollari() -> void:
	var s: Node = IstSehir.active
	if s == null or not is_instance_valid(s) or not s.has_method("oyun_alanlari"):
		return
	var n := 0
	for a: Rect2 in s.oyun_alanlari():
		var r := a.grow(4.5)
		var k := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			var p: Vector2 = k[i]
			var q: Vector2 = k[(i + 1) % 4]
			n += _add_parcali(_densify(PackedVector2Array([p, q]), 4.0), 5.0, "oyun_cevre")
			var m := (p + q) * 0.5
			var dis := (m - a.get_center()).normalized()
			dis = Vector2(signf(dis.x), 0.0) if absf(dis.x) > absf(dis.y) else Vector2(0.0, signf(dis.y))
			var uc := m + dis * 70.0
			if not IstGeo.sehir_ici(uc.x, uc.y):
				uc = m + dis * 30.0
			n += _add_parcali(_densify(PackedVector2Array([m + dis * 2.5, uc]), 4.0), 5.0, "oyun_bag")
	stats["oyun_yol"] = n


## G21: saray avlusu + kançılaryanın (G22) yeni yeri: hub yerelinde SurHub.SARAY_OFS, 84 × 70 m (hub x × hub z)
const SARAY_ALAN := Vector2(84.0, 70.0)

## Hub oyun alanının şehre bakan bağlantı ucundan (oyun_bag) saray mahallesine 6 m'lik açık yol (Lykos şeridinin içinden
## geçer). G22: mahalle artık oyun alanı (IstSehir.oyun_alanlari, sonda): çevre yolu, dört bağlantı ve evsiz alan oradan
## gelir; yol alanın merkezine değil, iç mahallenin doğu-batı caddesinin sokak ağzına (ByzCity yereli x BOLME_X, z −14,25;
## surlara bakan uç) varır. Hub dizinle alınır (ar[0]; saray da oyun alanı olunca "en yakın alan" kendini seçerdi).
## G21'in alanın içine koyduğu meydan, zemin_ek, ağaç kümeleri ve kuyu kaldırıldı (G22'nin yapılarının içinden çıkıyordu).
func _saray_yolu() -> void:
	var s: Node = IstSehir.active
	if s == null or not is_instance_valid(s) or not s.has_method("oyun_alanlari"):
		return
	var ar: Array = s.oyun_alanlari()
	if ar.size() < 3:
		return
	var xf: Transform3D = SurHub.hub_v2()
	var so := Vector3(SurHub.SARAY_OFS.x, 0.0, SurHub.SARAY_OFS.z)
	var ag := xf * (so + Vector3(ByzCity.BOLME_X + 9.0, 0.0, -14.25))
	var T := Vector2(ag.x + IstGeo.OX, ag.z + IstGeo.OZ)
	if not IstGeo.sehir_ici(T.x, T.y):
		return
	var hub: Rect2 = ar[0]
	var hc := hub.get_center()
	var dis := (T - hc).normalized()
	dis = Vector2(signf(dis.x), 0.0) if absf(dis.x) > absf(dis.y) else Vector2(0.0, signf(dis.y))
	var m := hc + dis * ((hub.size.x if dis.x != 0.0 else hub.size.y) * 0.5 + 4.5)
	var uc := m + dis * 70.0
	if not IstGeo.sehir_ici(uc.x, uc.y):
		uc = m + dis * 30.0
	# yol: bağlantı ucundan sokak ağzına, hafif kavisli (düz cetvel çizgisi okunmasın)
	var L := uc.distance_to(T)
	var yan := (T - uc).normalized().orthogonal()
	var pts := PackedVector2Array()
	var n := maxi(4, int(L / 8.0))
	for k in n + 1:
		var t := float(k) / n
		pts.append(uc.lerp(T, t) + yan * sin(t * PI) * 14.0)
	# son parça: sokak ağzından caddenin içine (alanın kenarına kadar; hücreler oyun alanıysa _add_parcali keser)
	var ic := xf * (so + Vector3(ByzCity.BOLME_X + 1.0, 0.0, -14.25))
	pts.append(Vector2(ic.x + IstGeo.OX, ic.z + IstGeo.OZ))
	var ns := _add_parcali(pts, YOL_W, "saray_yolu")
	stats["saray"] = {"c": T, "yol_parca": ns}


## Yalnız boş/yol hücrelerinden geçen parçaları ekler (sur bandı, anıt, deniz atlanır); eklenen parça sayısı
func _add_parcali(pts: PackedVector2Array, w: float, ad: String) -> int:
	var n := 0
	var cur := PackedVector2Array()
	for i in pts.size() + 1:
		var ok := i < pts.size() and cell(pts[i].x, pts[i].y) in [0, 1] and IstGeo.sehir_ici(pts[i].x, pts[i].y)
		if ok:
			cur.append(pts[i])
		elif cur.size() >= 3:
			_add_street(cur, w, "yol", ad)
			n += 1
			cur = PackedVector2Array()
		else:
			cur = PackedVector2Array()
	return n


## Anıt tabanları: IstSehir v2 kayıtlarından (salt okunur) döndürülmüş dikdörtgen = gerçek ölçü × k + 6 m pay. Sınır
## çemberi (r) uzun/ince yapılarda (Bozdoğan kemeri r 158 m, zincir r 129 m) koca mahalleleri boşaltıyordu.
## Kayıt yoksa (eski çağrı) false: çağıran çemberleri damgalar.
func _taban_kayitlardan() -> bool:
	var s: Node = IstSehir.active
	if s == null or not is_instance_valid(s) or not IstSehir.v2:
		return false
	var n := 0
	for it: Dictionary in s.items:
		if it.has("hat"):
			continue
		var id := String(it["id"])
		var p: Vector3 = it["pos"]
		var c := Vector2(p.x, p.z)
		var r := float(it["r"])
		if id == "zincir" or id.begins_with("doku_") or id.begins_with("meydan_"):
			continue
		if id == "bozdogan":
			var pl := IstGeo.yol("bozdogan")
			for i in pl.size() - 1:
				_stamp_seg(pl[i], pl[i + 1], 16.0, 3)
			n += 1
			continue
		if id.begins_with("mese_"):
			# iki revak ve dükkân sırası (cadde açık kalır): yalnız ortadaki 12 m damgalanıyor, evler dükkânların içine giriyordu
			for yd: Array in it.get("yan_damga", []):
				var my := float(it.get("yaw", 0.0))
				for kk in _rect_cells(yd[0], Vector2(cos(my), -sin(my)), Vector2(sin(my), cos(my)), yd[1], yd[2], 1.0):
					if kk >= 0 and occ[kk] != 4:
						occ[kk] = 3
			n += 1
			continue
		var dt: Dictionary = it.get("data", {})
		var go: Vector3 = dt.get("gercek_olcu", Vector3.ZERO)
		var k := float(it.get("k", 1.0))
		if go.x <= 0.0 or go.z <= 0.0 or id == "ayasofya":
			_stamp_disc(c, r + 4.0, 3)
			n += 1
			continue
		var yaw := float(it.get("yaw", 0.0))
		var u := Vector2(cos(yaw), -sin(yaw))
		var v := Vector2(sin(yaw), cos(yaw))
		var hx := minf(go.x * k * 0.5 + 6.0, r + 4.0)
		var hz := minf(go.z * k * 0.5 + 6.0, r + 4.0)
		var dg: Array = it.get("damga", [])           # yapıları merkezinden kaçık duran mahalle: gerçek dikdörtgeni [merkez, yarı en, yarı boy]
		if not dg.is_empty():
			c = dg[0]
			hx = dg[1]
			hz = dg[2]
		for kk in _rect_cells(c, u, v, hx, hz, 1.0):
			if kk >= 0 and occ[kk] != 4:
				occ[kk] = 3
		n += 1
	# Bölümlerin oynanış alanları (boş kalır)
	if s.has_method("oyun_alanlari"):
		for a: Rect2 in s.oyun_alanlari():
			var cc := a.get_center()
			for kk in _rect_cells(cc, Vector2.RIGHT, Vector2.DOWN, a.size.x * 0.5 + 2.0, a.size.y * 0.5 + 2.0):
				if kk >= 0 and occ[kk] != 4:
					occ[kk] = 3
	stats["taban"] = n
	return n > 0


func _sur_ic_ac(bands: Array) -> void:
	for ad: String in SUR_IC:
		var pl := IstGeo.yol(ad)
		if pl.size() < 2:
			continue
		var hw := 0.0
		for b: Array in bands:
			var bp: PackedVector2Array = b[0]
			if bp.size() == pl.size() and bp[0].is_equal_approx(pl[0]):
				hw = float(b[1])
		if hw <= 0.0:
			continue
		var face: float = SUR_IC[ad] + 1.0
		var gal := ad == "galata_suru"
		for i in pl.size() - 1:
			var a := pl[i]
			var b := pl[i + 1]
			var r := hw + 2.0
			var i0 := maxi(0, int((minf(a.x, b.x) - r - x0) / G))
			var i1 := mini(nx - 1, int((maxf(a.x, b.x) + r - x0) / G))
			var j0 := maxi(0, int((minf(a.y, b.y) - r - z0) / G))
			var j1 := mini(nz - 1, int((maxf(a.y, b.y) + r - z0) / G))
			for j in range(j0, j1 + 1):
				for ii in range(i0, i1 + 1):
					var k := j * nx + ii
					if occ[k] != 3:
						continue
					var c := cell_c(ii, j)
					var q := Geometry2D.get_closest_point_to_segment(c, a, b)
					var d := c.distance_to(q)
					if d <= face or d > hw + 1.0:
						continue
					if _sur_mesafe(c, ad, pl) <= face:
						continue
					var ic := IstGeo.galata_ici(c.x, c.y) if gal else IstGeo.sehir_ici(c.x, c.y)
					if ic and not IstGeo.su(c.x, c.y):
						occ[k] = 0
		# köşe kuleleri (IstSehir._sade köşeleri) kapalı kalsın
		var sade := _sade(pl)
		for p in sade:
			_stamp_disc(p, 9.5, 3)


func _sur_mesafe(c: Vector2, ad: String, pl: PackedVector2Array) -> float:
	return IstGeo.cizgi_uzak(c, pl)


static func _sade(pl: PackedVector2Array) -> PackedVector2Array:
	if pl.size() < 3:
		return pl
	var out := PackedVector2Array([pl[0]])
	var last := pl[0]
	for i in range(1, pl.size() - 1):
		var a := (pl[i] - last).normalized()
		var b := (pl[i + 1] - pl[i]).normalized()
		if absf(a.angle_to(b)) > deg_to_rad(7.0) or last.distance_to(pl[i]) > 260.0:
			out.append(pl[i])
			last = pl[i]
	out.append(pl[pl.size() - 1])
	return out


## Surun iç yüzüne paralel savunma yolu: yolun ekseni iç yüzden 3 m içeride (sur ile ev sırası arası ~5–6 m)
func _savunma_yolu(ad: String) -> void:
	var pl := IstGeo.yol(ad)
	if pl.size() < 2:
		return
	var gal := ad == "galata_suru"
	var dense := _densify(pl, 8.0)
	var off: float = SUR_IC[ad] + 3.0
	var run := PackedVector2Array()
	for i in dense.size():
		var a := dense[maxi(i - 1, 0)]
		var b := dense[mini(i + 1, dense.size() - 1)]
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var t := dense[i] + n * 25.0
		var ic := IstGeo.galata_ici(t.x, t.y) if gal else IstGeo.sehir_ici(t.x, t.y)
		if not ic:
			n = -n
		var q := dense[i] + n * off
		var ok := cell(q.x, q.y) == 0 and IstGeo.cizgi_uzak(q, pl) > off - 1.5
		if ok:
			run.append(q)
		if (not ok or i == dense.size() - 1) and run.size() > 0:
			if run.size() >= 3:
				_add_street(run, SAVUNMA_W, "savunma", ad)
			run = PackedVector2Array()


func _galata_yollari() -> void:
	var zc := IstGeo.yol("zincir")
	var kule := IstGeo.w2(-487.0, 1890.0)
	if zc.size() < 2:
		return
	var rh := zc[zc.size() - 1]
	var gpts := PackedVector2Array()
	for k in 13:
		var t := k / 12.0
		var q := rh.lerp(kule, t) + Vector2(-(kule - rh).y, (kule - rh).x).normalized() * sin(t * PI * 2.0) * 12.0
		if cell(q.x, q.y) == 0:
			gpts.append(q)
	if gpts.size() < 3:
		return
	_add_street(gpts, YOL_W, "yol", "galata")
	var mid := gpts[gpts.size() / 2]
	var dd := (kule - rh).normalized()
	var cr := PackedVector2Array()
	for k in range(-10, 11):
		var q := mid + Vector2(-dd.y, dd.x) * k * 24.0 + dd * sin(k * 0.6) * 6.0
		if cell(q.x, q.y) == 0:
			cr.append(q)
		elif cr.size() >= 3:
			break
		else:
			cr.clear()
	if cr.size() >= 3:
		_add_street(cr, YOL_W, "yol", "galata")


func _mah(p: Vector2) -> Dictionary:
	var key := Vector2i(floori(p.x / 24.0), floori(p.y / 24.0))
	if not _mcache.has(key):
		_mcache[key] = IstGeo.mahalle(key.x * 24.0 + 12.0, key.y * 24.0 + 12.0)
	return _mcache[key]


## Mahalle türü (dünya dalının türlerine ek: yoğunluğa göre "orta"): carsi, sik, liman, orta, seyrek, bostan, harabe,
## sur_dibi, kir
func _tur(p: Vector2) -> String:
	var m := _mah(p)
	var t := String(m["tur"])
	var y := float(m["yogunluk"])
	match t:
		"seyrek":
			return "orta" if y >= 0.4 else "seyrek"
		"sik":
			return "orta" if y < 0.75 else "sik"
		"sarnic":
			return "bostan"
		"saray", "hipodrom":
			return "harabe"
		"ordugah", "koy", "bag", "orman":
			return "kir"
	return t


## Adanın alt türü (dünya dalı: "bag|meyve|bostan|manastir|harabe|mezarlik|cayir|tarla|…"; yoksa "")
func _alt(p: Vector2) -> String:
	return String(_mah(p).get("alt", ""))


## G21: Lykos şeridinde mi (mahalle sözlüğünün "serit" bayrağı)
func _serit(p: Vector2) -> bool:
	return bool(_mah(p).get("serit", false))


func _yog(p: Vector2) -> float:
	var m := _mah(p)
	var t := String(m["tur"])
	var y := float(m["yogunluk"])
	# Sur içi sura kadar dolu (kalite notu 0b): yerleşik türlerde en az orta yoğunluk
	match t:
		"carsi": return maxf(y, 0.9)
		"sik", "liman": return maxf(y, 0.6)
		"seyrek": return maxf(y, 0.35)
		"sur_dibi": return maxf(y, 0.7)
		"harabe", "saray": return clampf(y, 0.12, 0.25)
		"bostan", "sarnic": return clampf(y, 0.05, 0.15)
		"hipodrom": return 0.0
	return y


func _latin(p: Vector2) -> bool:
	if IstGeo.galata_ici(p.x, p.y):
		return true
	var r := IstGeo.real(p.x, p.y)
	return r.x > -1250.0 and r.x < -200.0 and _halic.size() >= 2 and IstGeo.cizgi_uzak(p, _halic) < 520.0 * IstGeo.S


func _densify(pl: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pl.size() - 1:
		var a := pl[i]
		var b := pl[i + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	out.append(pl[pl.size() - 1])
	return out


func _add_street(pts: PackedVector2Array, w: float, tur: String, ad: String, force := false) -> int:
	var id := streets.size()
	var steep := false
	if tur == "sokak":
		for i in pts.size() - 1:
			var dh := absf(IstGeo.h(pts[i].x, pts[i].y) - IstGeo.h(pts[i + 1].x, pts[i + 1].y))
			if dh / maxf(pts[i].distance_to(pts[i + 1]), 0.1) > 0.14:
				steep = true
	streets.append({"pts": pts, "w": w, "tur": "basamak" if steep else tur, "ad": ad})
	for i in pts.size() - 1:
		_stamp_seg(pts[i], pts[i + 1], w + 0.4, 1, id, not force)
	return id


## Yolun hücresine yakın (r içinde) başka bir yol var mı: kimliğini döndür (yoksa −1)
func _road_near(p: Vector2, r: float, except: int) -> int:
	var i0 := int((p.x - r - x0) / G)
	var i1 := int((p.x + r - x0) / G)
	var j0 := int((p.y - r - z0) / G)
	var j1 := int((p.y + r - z0) / G)
	for j in range(maxi(j0, 0), mini(j1, nz - 1) + 1):
		for i in range(maxi(i0, 0), mini(i1, nx - 1) + 1):
			var k := j * nx + i
			if occ[k] == 1 and rid[k] != except and rid[k] >= 0:
				return rid[k]
	return -1


func _nearest_mese(p: Vector2) -> Vector2:
	var best := Vector2.INF
	var bd := INF
	for s: Dictionary in streets:
		if String(s["tur"]) != "mese":
			continue
		var pl: PackedVector2Array = s["pts"]
		for i in pl.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pl[i], pl[i + 1])
			if q.distance_to(p) < bd:
				bd = q.distance_to(p)
				best = q
	return best


## Kapıdan şehre: kapı yerinden içeri doğru, Mese'ye (ya da yakın bir yola) organik bir yol
func _gate_road(g: Vector2, tur: String, rng: RandomNumberGenerator) -> void:
	var target := _nearest_mese(g)
	if target == Vector2.INF:
		return
	var dir := (target - g).normalized()
	var p := g
	var ok := false
	for k in 30:
		p = g + dir * (4.0 + k * 4.0)
		var c := cell(p.x, p.y)
		if c == 0 or c == 1:
			ok = true
			break
	if not ok:
		return
	var maxlen := 2600.0 if tur == "kara" else (700.0 if tur == "halic" else 900.0)
	var pts := PackedVector2Array([p])
	var head := (target - p).angle()
	var ph := rng.randf() * TAU
	var total := 0.0
	var w := YOL_W if tur != "halic" else 5.0
	while total < maxlen:
		var want := (target - p).angle()
		var diff := wrapf(want - head, -PI, PI)
		head += clampf(diff, -0.35, 0.35) + sin(total * 0.013 + ph) * 0.12
		var q := p + Vector2.from_angle(head) * 10.0
		var c := cell(q.x, q.y)
		if c == 4 or c == 3:
			head = want + (0.6 if rng.randf() < 0.5 else -0.6)
			q = p + Vector2.from_angle(head) * 10.0
			c = cell(q.x, q.y)
			if c == 4 or c == 3:
				break
		pts.append(q)
		total += 10.0
		p = q
		var near := _road_near(q, w + 4.0, -1)
		if near >= 0 and total > 30.0 and String(streets[near]["tur"]) != "savunma":
			break
		if q.distance_to(target) < 8.0:
			pts.append(target)
			break
		if tur == "halic" and total > 160.0 and _road_near(q, 14.0, -1) >= 0:
			break
	if pts.size() >= 3:
		_add_street(pts, w, "yol", "kapi_" + tur)
		# kapı önü: döşeli meydan ve ayrıntı köşesi
		zemin_ek.append({"c": pts[0], "r": 9.0, "tur": "yol"})
		var tohum := rng.randi() % 9973
		if tur in ["halic", "marmara"]:
			# Balıkçı iskelesi kapının DENİZ yanında, suyun kıyısında (surun içinde, kuru yolun başındaydı); kıyı yakın değilse kurulmaz
			var disa := _deniz_yonu(g, tur)
			var q := g
			var kuru := 0.0
			while kuru < 45.0 and not IstGeo.su(q.x, q.y):
				kuru += 1.0
				q = g + disa * kuru
			if disa != Vector2.ZERO and kuru > 6.0 and kuru < 45.0:
				q = g + disa * (kuru - 1.5)
				# setin iskelesi yerel +z'ye uzanır: +z denize; tahtalar kıyı düzeyinde, parçalar tek düzlemde
				oge.append({"tur": "set_balikci_iskelesi", "c": q, "yaw": atan2(disa.x, disa.y), "tohum": tohum, "yer": "kapi", "dis": true})
		else:
			oge.append({"tur": "set_sur_onarim_santiyesi" if tur == "kara" else "set_pazar_kosesi",
				"c": pts[0], "yaw": -(pts[1] - pts[0]).angle(), "tohum": tohum, "yer": "kapi"})


## Kapının önündeki deniz yönü: kapıya en yakın deniz suru parçasının dışarı bakan dikmesi
func _deniz_yonu(g: Vector2, tur: String) -> Vector2:
	var pl := IstGeo.yol("halic_suru" if tur == "halic" else "marmara_suru")
	var bd := INF
	var o := Vector2.ZERO
	for i in pl.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(g, pl[i], pl[i + 1])
		if q.distance_to(g) < bd and pl[i].distance_to(pl[i + 1]) > 0.5:
			bd = q.distance_to(g)
			var d := (pl[i + 1] - pl[i]).normalized()
			o = Vector2(-d.y, d.x)
			if IstGeo.sehir_ici(q.x + o.x * 20.0, q.y + o.y * 20.0):
				o = -o
	return o


## Sokak aralığı (m): yoğunluğa göre (ada derinliği ≈ aralık: iki sıra + avlu)
func _aralik(tur: String, yog: float) -> float:
	match tur:
		"carsi": return 30.0
		"sik", "liman": return 36.0
		"orta", "sur_dibi": return 44.0
		"seyrek": return 46.0 if yog >= 0.3 else 60.0
		"harabe": return 70.0
		"bostan": return 110.0
	return 9999.0


## Bir sokağın kenarından organik dallar
func _lanes_from(s: int, rng: RandomNumberGenerator, kusak: int) -> void:
	var st: Dictionary = streets[s]
	var pl: PackedVector2Array = st["pts"]
	var w := float(st["w"])
	var acc := rng.randf_range(5.0, 25.0)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var savunma := String(st["tur"]) == "savunma"
	for i in pl.size() - 1:
		var a := pl[i]
		var b := pl[i + 1]
		var L := a.distance_to(b)
		if L < 0.5:
			continue
		var d := (b - a) / L
		var t := 0.0
		while t < L:
			var p := a + d * t
			var yog := _yog(p)
			var tur := _tur(p)
			var spacing := _aralik(tur, yog) * (1.0 + 0.15 * kusak)
			if tur in ["bostan", "harabe"] and _serit(p):
				spacing = 64.0 * (1.0 + 0.15 * kusak)      # G21: şeritte bostanlar arası patika (yürüyen halk orada)
			if tur == "kir" or yog < 0.05:
				t += 20.0
				continue
			acc -= minf(L - t, 6.0)
			t += 6.0
			if acc > 0.0:
				continue
			acc = spacing * rng.randf_range(0.8, 1.2)
			side = -side
			var nrm := Vector2(-d.y, d.x) * side
			if savunma:
				# savunma yolundan yalnız şehrin içine
				var q := p + nrm * 20.0
				if cell(q.x, q.y) != 0:
					nrm = -nrm
			var head := (nrm.rotated(rng.randf_range(-0.35, 0.35))).angle()
			var start := p + nrm * (w * 0.5 + 1.0)
			var maxlen := (80.0 + yog * 220.0) * rng.randf_range(0.6, 1.2)
			_walk_lane(start, head, maxlen, s, rng, yog)


func _walk_lane(start: Vector2, head: float, maxlen: float, parent: int, rng: RandomNumberGenerator, yog: float) -> bool:
	var pts := PackedVector2Array([start])
	var p := start
	var total := 0.0
	var ph := rng.randf() * TAU
	var wl := SOKAK_W + (1.0 if yog > 0.8 else 0.0)
	var joined := false
	while total < maxlen:
		head += rng.randf_range(-0.07, 0.07) + sin(total * 0.035 + ph) * 0.045
		var q := p + Vector2.from_angle(head) * 7.0
		var c := cell(q.x, q.y)
		if c == 4 or c == 3 or c == 2 or c == 5 or c == 6:
			break
		var near := _road_near(q, wl * 0.5 + 3.0, parent)
		if near >= 0 and total > 10.0:
			pts.append(q)
			joined = true
			break
		if near >= 0 and total <= 10.0:
			break
		# 12 m içinde başka yol: ona doğru gidiyorsa sürsün (birleşir), paralel koşuyorsa dur
		if total > 14.0:
			var yk := _road_near(q + Vector2.from_angle(head) * 9.0, 4.0, parent)
			var yan := _road_near(q, 11.0, parent)
			if yan >= 0 and yk < 0:
				break
		pts.append(q)
		p = q
		total += 7.0
	if (pts.size() >= 3 and total >= 18.0) or (joined and pts.size() >= 3):
		_add_street(pts, wl, "sokak", "sokak")
		return true
	return false


## Boş kalan geniş yerlere ek sokak: yerleşik türlerde 30 × 30 m'den büyük boşluklar en yakın yola bağlanır
func _dolgu_sokaklari(rng: RandomNumberGenerator, pass_i: int) -> void:
	var step := 22.0
	var n := 0
	var j := 0.0
	while z0 + j < z0 + nz * G:
		var i := 0.0
		while x0 + i < x0 + nx * G:
			var p := Vector2(x0 + i + step * 0.5 + rng.randf_range(-5, 5), z0 + j + step * 0.5 + rng.randf_range(-5, 5))
			i += step
			if cell(p.x, p.y) != 0:
				continue
			var tur := _tur(p)
			var yog := _yog(p)
			if tur in ["kir", "bostan"] or yog < 0.18 or _serit(p):
				continue                                # G21: şeritte dolgu sokağı yok (arası bostan/bağ yaması)
			var hal := _aralik(tur, yog) * 0.62
			# karenin büyük kısmı boş mu
			var cells := _rect_cells(p, Vector2.RIGHT, Vector2.DOWN, hal, hal)
			if cells.has(-1):
				continue
			var free := 0
			for k in cells:
				if occ[k] == 0:
					free += 1
			if float(free) / maxf(cells.size(), 1) < 0.85:
				continue
			# en yakın yol (8 yön, 90 m)
			var best := Vector2.INF
			var bdir := Vector2.ZERO
			for a in 8:
				var dv := Vector2.from_angle(a * TAU / 8.0 + rng.randf() * 0.3)
				for s in range(2, 46):
					var q := p + dv * s * 2.0
					var c := cell(q.x, q.y)
					if c == 1:
						if best == Vector2.INF or q.distance_to(p) < best.distance_to(p):
							best = q
							bdir = dv
						break
					if c != 0:
						break
			var start := p
			var head := rng.randf() * TAU
			if best != Vector2.INF:
				start = best - bdir * (SOKAK_W * 0.5 + 2.5)
				head = (-bdir).angle()
			if _walk_lane(start, head, 70.0 + yog * 160.0, _road_near(best, 3.0, -1) if best != Vector2.INF else -1, rng, yog):
				n += 1
		j += step
	stats["dolgu_%d" % pass_i] = n


# ---------------------------------------------------------------- evler

## Mahalleye göre ev seçimi: [v, tip]. idx: sıradaki yeri (0 ilk ev: sokaktan çatıya yolu taşır), onceki: önceki evin
## katı (sıra boyunca kat farkı ≤ 1)
func _sec(tur: String, latin: bool, idx: int, onceki: int, kalan: float, rng: RandomNumberGenerator, maxd := 99.0) -> Array:
	var r := rng.randf()
	var kat := 1
	var tip := "sira"
	match tur:
		"carsi":
			kat = 3 if r < 0.3 else (2 if r < 0.92 else 1)
		"liman":
			kat = (3 if r < 0.45 else 2) if latin else (2 if r < 0.7 else 1)
		"sik":
			kat = 3 if latin and r < 0.35 else (2 if r < 0.6 else 1)
		"orta", "sur_dibi":
			kat = 2 if r < 0.4 else 1
		"seyrek":
			kat = 2 if r < 0.2 else (1 if r < 0.8 else 0)
		"harabe", "bostan":
			kat = 1 if r < 0.55 else 0
		_:
			kat = 1
	if onceki >= 0 and absi(kat - onceki) > 1:
		kat = onceki + signi(kat - onceki)
	var r2 := rng.randf()
	var minw := 0.0
	if idx == 0:
		# sıranın ilk evi: sokaktan çatıya yol
		if tur in ["carsi", "liman", "sik"] or (tur == "orta" and r2 < 0.4):
			tip = "dukkan"
			kat = maxi(kat, 1)
			minw = 6.0
		elif tur == "sur_dibi" and r2 < 0.35:
			tip = "kule"
			kat = 3
			minw = 6.0
		else:
			tip = "teras"
			kat = 1
			minw = 5.0
	elif rng.randf() < (0.3 if tur == "harabe" else 0.045):
		# 1453: terk edilmiş / harap ev
		tip = "harap"
		kat = clampi(kat, 1, 2)
	elif latin and kat >= 2 and rng.randf() < 0.55:
		tip = "latin"
	else:
		if tur == "carsi" and r2 < 0.45 and kat >= 1:
			tip = "dukkan"; minw = 6.0
		elif tur in ["carsi", "liman"] and r2 < 0.5 and kat == 2 and rng.randf() < 0.08:
			tip = "han"; minw = 10.0
		elif tur == "liman" and r2 < 0.18:
			tip = "ambar"; kat = maxi(kat, 1); minw = 7.0
		elif latin and kat >= 2 and r2 < 0.5:
			tip = "latin"
		elif tur in ["sik", "orta"] and r2 < 0.04 and kat >= 1:
			tip = "konak"; kat = 2; minw = 10.0
		elif tur in ["sik", "orta", "carsi"] and r2 < 0.09:
			tip = "firin"; kat = 1; minw = 6.0
		elif tur in ["sik", "orta", "sur_dibi"] and r2 < 0.13:
			tip = "demirci"; kat = 1; minw = 6.0
		elif tur in ["sik", "liman"] and r2 < 0.22 and kat >= 1:
			tip = "dukkan"; minw = 6.0
		elif r2 < (0.35 if tur == "harabe" else 0.06):
			tip = "harap"; kat = clampi(kat, 1, 2)
		elif kat == 0:
			tip = "kulube"
		elif kat == 1 and r2 < 0.2:
			tip = "teras"
	var maxw := 10.0 if tip in ["han", "konak"] else 9.0
	if tip in ["han", "konak"]:
		maxw = 12.0
	var cand := IstEvler.ornekler(kat, minw, minf(maxw, kalan), maxd)
	if cand.is_empty() and tip in ["han", "konak"]:
		tip = "sira"
		cand = IstEvler.ornekler(kat, 0.0, minf(9.0, kalan), maxd)
	if cand.is_empty() and kat >= 2:
		kat = 1
		if tip in ["latin", "ambar"]:
			tip = "sira"
		cand = IstEvler.ornekler(kat, minw, kalan, maxd)
	if cand.is_empty():
		cand = IstEvler.ornekler(kat, 0.0, kalan, maxd)
	if cand.is_empty() and kat == 1 and maxd >= 5.0:
		tip = "kulube"
		cand = IstEvler.ornekler(0, 0.0, kalan, maxd)
	if cand.is_empty():
		return []
	return [cand[rng.randi() % cand.size()], tip]


func _houses_along(s: int, rng: RandomNumberGenerator, ikinci := false) -> void:
	var st: Dictionary = streets[s]
	var pl: PackedVector2Array = st["pts"]
	var w := float(st["w"])
	var stur := String(st["tur"])
	for side: float in [1.0, -1.0]:
		var runs := _straight_runs(pl, 0.2)
		for r: Array in runs:
			var a: Vector2 = r[0]
			var b: Vector2 = r[1]
			var L := a.distance_to(b)
			if L < 4.0:
				continue
			var d := (b - a) / L
			var nrm := Vector2(-d.y, d.x) * side          # sokaktan uzağa
			var t := 0.5
			while t < L - 3.0:
				var p := a + d * t
				var q := p + nrm * 10.0
				var yog := _yog(q)
				var tur := _tur(q)
				var serit := _serit(q)
				if stur == "savunma" and serit:
					# G21: Lykos şeridinde sur dibine yaslı sıra ev yok (savunma yolu kalır; arkası bostan, harabe, dağınık ev)
					t += 6.0
					continue
				if stur == "savunma":
					tur = "sur_dibi" if tur in ["bostan", "harabe", "kir", "seyrek"] else tur
					yog = maxf(yog, 0.9)
				var dolu := clampf(yog * 1.5, 0.0, 1.0)
				if ikinci:
					dolu = clampf(yog, 0.0, 0.9)
				if serit:
					dolu *= 0.4 if ikinci else 0.55        # G21: şeritte dağınık ev (kopuk köy öbekleri), sıra değil
				if rng.randf() > dolu:
					t += rng.randf_range(3.0, 8.0) / maxf(yog, 0.2)
					continue
				var maxrow := 60.0 if tur == "carsi" else (48.0 if tur in ["sik", "liman", "sur_dibi"] else (36.0 if tur == "orta" else (16.0 if tur == "seyrek" else 10.0)))
				if stur == "savunma" and not serit:
					maxrow = 54.0
				if serit:
					maxrow = minf(maxrow, 11.0)
				var rowlen := minf(L - t - 0.5, maxrow * rng.randf_range(0.6, 1.0))
				var used := _row(a + d * t, d, nrm, w, rowlen, tur, _latin(q), rng)
				if used <= 0.0:
					t += 2.0
					continue
				var dense := tur in ["carsi", "sik", "liman", "sur_dibi", "orta"]
				if dense and rng.randf() < 0.7:
					t += used                           # sıra bitişik sürer (aralık 0)
				elif dense:
					t += used + rng.randf_range(GECIT + 0.2, 3.6)
				else:
					t += used + rng.randf_range(5.0, 16.0)


func _straight_runs(pl: PackedVector2Array, tol: float) -> Array:
	var out: Array = []
	var i := 0
	while i < pl.size() - 1:
		var a := pl[i]
		var j := i + 1
		var d0 := (pl[j] - a).normalized()
		while j + 1 < pl.size() and absf((pl[j + 1] - pl[j]).normalized().angle_to(d0)) < tol and a.distance_to(pl[j + 1]) < 80.0:
			j += 1
		out.append([a, pl[j]])
		i = j
	return out


## Sokak kenarında bitişik sıra: p0 sıranın sokak cephesindeki başlangıcı, d sokak yönü, nrm sokaktan uzağa.
## Dönen: kullanılan cephe boyu (0: konmadı)
func _row(p0: Vector2, d: Vector2, nrm: Vector2, w: float, rowlen: float, tur: String, latin: bool, rng: RandomNumberGenerator) -> float:
	var vs: Array = []                     # [v, tip]
	var total := 0.0
	var onceki := -1
	var front0 := w * 0.5 + 0.9
	# arkadaki boş derinlik (sıra boyunca üç örnek): ev derinliği buna göre; arkada ≥ 1,4 m geçit kalır
	var maxd := 12.0
	for tt: float in [0.5, rowlen * 0.5, maxf(rowlen - 0.5, 0.5)]:
		var q0 := p0 + d * tt + nrm * front0
		var dd := 0.0
		while dd < 13.5:
			var qq := q0 + nrm * (dd + 0.5)
			var cv := cell(qq.x, qq.y)
			if cv != 0 and not (cv == 1 and dd < 2.0):
				break
			dd += 1.0
		maxd = minf(maxd, dd - (0.0 if dd >= 13.5 else 1.8))
	if maxd < 4.9:
		return 0.0
	while total < rowlen:
		var sec := _sec(tur, latin, vs.size(), onceki, rowlen - total, rng, maxd)
		if sec.is_empty():
			break
		var dm := IstEvler.dims(int(sec[0]))
		if total + dm.x > rowlen + 0.01:
			break
		vs.append(sec)
		total += dm.x
		onceki = 0 if dm.y < 3.0 else (1 if dm.y < 4.6 else (2 if dm.y < 7.0 else 3))
	if vs.is_empty():
		return 0.0
	var front := w * 0.5 + 0.9                     # cephe sokak kenarından 0,4 m geride; çıkma 0,7 taşar
	var yaw := atan2(-nrm.x, -nrm.y)
	# Dış taş merdivenli ev (teras/kule): merdiven evin yerel +x yanında; sıranın DIŞ ucuna gelsin, sıra içinde 1,0 m pay
	var lx := Vector2(cos(yaw), -sin(yaw))
	var merd := String((vs[0] as Array)[1]) in ["teras", "kule"]
	var merd_son := merd and lx.dot(d) > 0.0
	if merd_son:
		vs.append(vs.pop_front())
	var bas_pay := 1.0 if merd and not merd_son else 0.0
	var son_pay := 1.0 if merd_son else 0.0
	while not vs.is_empty():
		if merd_son and String((vs[vs.size() - 1] as Array)[1]) not in ["teras", "kule"]:
			son_pay = 0.0
		if merd and not merd_son and String((vs[0] as Array)[1]) not in ["teras", "kule"]:
			bas_pay = 0.0
		var dep := 0.0
		for sv: Array in vs:
			dep = maxf(dep, IstEvler.dims(int(sv[0])).z)
		var tl := total + bas_pay + son_pay
		var c := p0 + d * (tl * 0.5) + nrm * (front + dep * 0.5)
		var cells := _rect_cells(c, d, nrm, tl * 0.5, dep * 0.5, -0.45)
		var ok := not cells.has(-1)
		if ok:
			for k in cells:
				if occ[k] != 0:
					ok = false
					break
		var pgs: Array = []
		if ok:
			var x0_ := bas_pay
			for sv: Array in vs:
				var dm0 := IstEvler.dims(int(sv[0]))
				var hc0 := p0 + d * (x0_ + dm0.x * 0.5) + nrm * (front + dm0.z * 0.5)
				var pg0 := _poly(hc0, d, nrm, dm0.x * 0.5, dm0.z * 0.5)
				pgs.append(pg0)
				x0_ += dm0.x
				if not _gap_ok(pg0, -2):
					ok = false
					break
			# merdiven payı (1,0 m × ev derinliği): sıranın ucunda, komşuya ya bitişik ya ≥ 1,4 m
			if ok and (bas_pay > 0.0 or son_pay > 0.0):
				var mx := 0.5 if bas_pay > 0.0 else tl - 0.5
				var mdep := IstEvler.dims(int((vs[0] if bas_pay > 0.0 else vs[vs.size() - 1])[0])).z
				var pgm := _poly(p0 + d * mx + nrm * (front + mdep * 0.5), d, nrm, 0.5, mdep * 0.5)
				pgs.append(pgm)
				if not _gap_ok(pgm, -2):
					ok = false
		if ok:
			# Eğim sınırı: sıra boyunca 2,4 m'den fazla düşü yok; arka köşeler cephe tabanından en çok 1,0 m yüksek
			var ha := IstGeo.h(p0.x + nrm.x * front, p0.y + nrm.y * front)
			var hb := IstGeo.h(p0.x + d.x * tl + nrm.x * front, p0.y + d.y * tl + nrm.y * front)
			if absf(ha - hb) > 2.4:
				ok = false
			var back := front + dep
			for tt in [0.0, tl]:
				var hq := IstGeo.h(p0.x + d.x * tt + nrm.x * back, p0.y + d.y * tt + nrm.y * back)
				if hq - minf(ha, hb) > 1.0:
					ok = false
		if ok:
			for k in _rect_cells(c, d, nrm, tl * 0.5, dep * 0.5, -0.2):
				occ[k] = 2
			for pg0: PackedVector2Array in pgs:
				_rect_add(pg0, rows)
			var x := bas_pay
			for sv: Array in vs:
				var v: int = sv[0]
				var dm := IstEvler.dims(v)
				var hc := p0 + d * (x + dm.x * 0.5) + nrm * (front + dm.z * 0.5)
				var fr := p0 + d * (x + dm.x * 0.5) + nrm * front
				houses.append({"c": hc, "yaw": yaw, "v": v, "tip": String(sv[1]), "sira": rows, "on": fr})
				x += dm.x
			_sira_bilgi.append([c, d, nrm, tl, dep, tur, rows])
			rows += 1
			return tl
		# küçült: merdivenli ev (sokaktan çatıya yol) sırada kalsın
		var ci := vs.size() - 1
		if merd_son and vs.size() > 1:
			ci = vs.size() - 2
		total -= IstEvler.dims(int((vs[ci] as Array)[0])).x
		vs.remove_at(ci)
	return 0.0


## Sıranın arkasında avlu: duvar (sık dokuda 2,4 m, seyrekte 1,0 m) + kapı ağzı (1,6 m) + içte ağaç/kuyu/ayrıntı
func _avlu_ekle(c: Vector2, d: Vector2, nrm: Vector2, total: float, dep: float, tur: String, row: int, rng: RandomNumberGenerator) -> void:
	if tur in ["kir"] or total < 5.0:
		return
	var dense := tur in ["carsi", "sik", "liman", "sur_dibi", "orta"]
	# arkadaki boş derinlik (iki örnek): avlu bloğun içini doldursun, karşıdaki yapıyla arada ≥ 1,4 m kalsın
	var bos := 16.0
	for tt: float in [-0.35, 0.35]:
		var q0 := c + d * (total * tt) + nrm * (dep * 0.5)
		var dd := 0.0
		while dd < 16.0:
			var qq := q0 + nrm * (dd + 0.5)
			if cell(qq.x, qq.y) != 0:
				break
			dd += 1.0
		bos = minf(bos, dd - (0.0 if dd >= 16.0 else 1.7))
	var hz_list: Array = []
	var az0 := minf(bos, 14.0 if dense else 16.0)
	while az0 >= 2.5:
		hz_list.append(az0)
		az0 -= 1.25
	var denemeler: Array = []
	for az: float in hz_list:
		for ic: float in [0.0, 2.0]:
			denemeler.append([az, ic])
	for dn: Array in denemeler:
		var az: float = dn[0]
		var ic: float = dn[1]
		if az < 2.5 or az > bos + 0.01 or total * 0.5 - ic < 3.0:
			continue
		var ac := c + nrm * (dep * 0.5 + az * 0.5)
		var cells := _rect_cells(ac, d, nrm, total * 0.5 - ic, az * 0.5, -0.45)
		if cells.has(-1):
			continue
		var ok := true
		for k in cells:
			if occ[k] != 0:
				ok = false
				break
		if not ok:
			stats["avlu_red_hucre"] = int(stats.get("avlu_red_hucre", 0)) + 1
			continue
		var pg := _poly(ac, d, nrm, total * 0.5 - ic, az * 0.5)
		if not _gap_ok(pg, row):
			stats["avlu_red_aralik"] = int(stats.get("avlu_red_aralik", 0)) + 1
			continue
		# yamaç: avlunun arka kenarı en çok 1,6 m yüksekte (duvar ve kapı ağzı oturur)
		var hf := IstGeo.h(ac.x - nrm.x * az * 0.5, ac.y - nrm.y * az * 0.5)
		var hb := IstGeo.h(ac.x + nrm.x * az * 0.5, ac.y + nrm.y * az * 0.5)
		if absf(hb - hf) > 1.6:
			stats["avlu_red_egim"] = int(stats.get("avlu_red_egim", 0)) + 1
			continue
		for k in cells:
			occ[k] = 6
		_rect_add(pg, row)
		avlu.append({"c": ac, "u": d, "v": nrm, "hx": total * 0.5 - ic, "hz": az * 0.5, "kapi": rng.randi() % 3,
			"tohum": rng.randi() % 9973, "h": 2.4 if dense else 1.0, "mt": tur})
		return


## Avlunun tek kapısı komşunun duvarına açılmasın (rng kullanmaz): ağzın 1,5 m önü doluysa öbür iki yönden açık olanı seçilir;
## hiçbiri açık değilse duvar bel boyuna iner (damdan inen oyuncu içeride kalmaz)
func _avlu_kapilari() -> void:
	var n := 0
	for a: Dictionary in avlu:
		var c: Vector2 = a["c"]
		var u: Vector2 = a["u"]
		var v: Vector2 = a["v"]
		var hx := float(a["hx"])
		var hz := float(a["hz"])
		var agiz := [[c - u * hx + v * hz * 0.2, -u], [c + u * hx + v * hz * 0.2, u], [c + v * hz, v]]      # IstMahalleDoku._avlular_hesapla ile aynı
		var ilk := int(a["kapi"])
		var sec := -1
		for k in 3:
			var e: Array = agiz[(ilk + k) % 3]
			var yan := Vector2(-(e[1] as Vector2).y, (e[1] as Vector2).x)
			var acik := true
			for t: float in [0.5, 1.5]:
				for s: float in [-0.5, 0.0, 0.5]:
					if _yapi_var((e[0] as Vector2) + (e[1] as Vector2) * t + yan * s):
						acik = false
			if acik:
				sec = (ilk + k) % 3
				break
		if sec == ilk:
			continue
		n += 1
		if sec >= 0:
			a["kapi"] = sec
		else:
			a["h"] = minf(float(a["h"]), 1.0)
	stats["avlu_kapi"] = n


## Nokta bir ev sırasının ya da avlunun dikdörtgeninde mi
func _yapi_var(p: Vector2) -> bool:
	for r: Array in _rects.get(Vector2i(floori(p.x / 16.0), floori(p.y / 16.0)), []):
		var lo: Vector2 = r[2]
		var hi: Vector2 = r[3]
		if p.x >= lo.x and p.x <= hi.x and p.y >= lo.y and p.y <= hi.y and Geometry2D.is_point_in_polygon(p, r[0]):
			return true
	return false


# ---------------------------------------------------------------- meydanlar, doku, öğeler

## Anıt çevresi döşeme ve ayrıntı (kalite notu 6, 7): Ayasofya (Augustaion, patrikhane ek yapıları, mumcular), forumlar
func _meydanlar(foot: Array) -> void:
	var anit := {"ayasofya": Vector2(0, 0), "augustaion": Vector2(-40.0, -150.0), "konstantin": Vector2(-756.0, -11.0),
		"tauri": Vector2(-1554.0, 211.0), "arkadius": Vector2(-3419.0, -678.0), "bovis": Vector2(-2705.0, -11.0),
		"amastrianon": Vector2(-2370.0, 100.0), "philadelphion": Vector2(-1739.0, 545.0)}
	var n := 0
	for ad: String in anit:
		var r: Vector2 = anit[ad]
		var w := IstGeo.w2(r.x, r.y)
		var fr := 0.0
		for f: Vector3 in foot:
			if Vector2(f.x, f.z).distance_to(w) < 30.0:
				fr = maxf(fr, f.y)
		var rad := fr + (26.0 if ad == "ayasofya" else 16.0)
		zemin_ek.append({"c": w, "r": rad, "tur": "mese"})
		# çevrede ayrıntı köşeleri (boş hücrelere)
		if ad == "ayasofya":
			_patrikhane(w, rad)
		if ad != "ayasofya":
			_kare_doldur(w, maxf(fr - 2.0, 0.0), rad, ad, n * 101)
		var sets := ["set_pazar_kosesi", "set_ayin_alayi", "set_meyhane_onu"] if ad != "ayasofya" else ["set_ayin_alayi", "set_pazar_kosesi", "mumcu", "set_manastir_avlusu", "mumcu"]
		for k in sets.size():
			var p := Vector2.INF
			for da: float in [0.0, 0.2, -0.2, 0.4, -0.4]:          # dik yamaca set kurulmaz: yakında düz yer yoksa vazgeçilir
				var q := w + Vector2.from_angle(k * TAU / sets.size() + 0.4 + da) * (fr + 10.0)
				if cell(q.x, q.y) in [0, 1] and _set_yeri(String(sets[k]), q):
					p = q
					break
			if p != Vector2.INF:
				oge.append({"tur": String(sets[k]), "c": p, "yaw": _bak(p, w), "tohum": n * 37 + k, "yer": ad})
				_stamp_disc(p, 5.0, 5)
		n += 1


## Hazır köşe (set_*) buraya kurulur mu: 4,5 m çevresinde zemin en çok 1,2 m oynuyorsa (parçaları kendi zeminine oturur; daha
## dikte tezgâhın bir ayağı yamaçta, sıra basamak basamak kalıyordu). Küçük öğeler (mumcu, kuyu, ağaç) her yere.
static func _set_yeri(tur: String, p: Vector2) -> bool:
	if not tur.begins_with("set_"):
		return true
	var a := IstGeo.h(p.x, p.y)
	var b := a
	for i in 8:
		var q := p + Vector2.from_angle(i * TAU / 8.0) * 4.5
		var y := IstGeo.h(q.x, q.y)
		a = minf(a, y)
		b = maxf(b, y)
	return b - a <= 1.2


## DOKU-3: ünlü eserlerin (yan görev eserleri, UNLU listesi, k ≥ 0,6 kiliseler/anıtlar) çevresinde evden ÖNCE meydan halkası
## ayrılır (boş hücre → 5): taş döşeme (zemin_ek), sonra (_meydanlar) köşe grupları, ağaç kümesi, kuyu/çeşme (meydan kaydı:
## ŞEHİR kurar; IstHayatYakin gezinenleri buraya da doğar). Ayasofya: 30 m'lik meydan (Augustaion + atrium + kuzey avlu).
const ESER_ATLA := ["zincir", "bozdogan", "hipodrom", "buyuk_saray", "bukoleon", "zeuksippos", "kontoskalion", "langa", "sophia",
	"aetios", "aspar", "mokios", "halic_neorion", "halic_iskele", "augustaion"]
func _eser_meydanlari() -> void:
	var s: Node = IstSehir.active
	if s == null or not is_instance_valid(s) or not IstSehir.v2:
		return
	for it: Dictionary in s.items:
		if it.has("hat"):
			continue
		var id := String(it["id"])
		if id in ESER_ATLA or id.begins_with("doku_") or id.begins_with("meydan_") or id.begins_with("mese_"):
			continue
		var dt: Dictionary = it.get("data", {})
		var tur := String(dt.get("tur", ""))
		if tur in ["kapi", "sur", "liman", "ev", "ayrinti", "bitki", "su", "gemi"]:
			continue
		var unlu: bool = id == "ayasofya" or id in IstSehir.UNLU or bool(dt.get("gorev", false))
		if not unlu and float(it.get("k", 0.0)) < 0.6:
			continue
		var r := float(it["r"])
		if r > 95.0 and id != "ayasofya":
			continue
		var p: Vector3 = it["pos"]
		var c := Vector2(p.x, p.z)
		if not (IstGeo.sehir_ici(c.x, c.y) or IstGeo.galata_ici(c.x, c.y)):
			continue
		var pay := 30.0 if id == "ayasofya" else (14.0 if unlu else 9.0)
		var R := r + 4.0 + pay
		var n := 0
		# Ayasofya: taban dairesi (r + 4 = 64 m) binadan çok geniş; gövde karesinin (yarı 31 m, yönüyle) dışı meydan olur
		# (oyun alanları ve öbür anıtların çekirdeği hariç)
		var aya_yaw := float(it.get("yaw", 0.0))
		var au := Vector2(cos(aya_yaw), -sin(aya_yaw))
		var av := Vector2(sin(aya_yaw), cos(aya_yaw))
		var alanlar: Array = s.oyun_alanlari() if s.has_method("oyun_alanlari") else []
		var komsu: Array = []
		if id == "ayasofya":
			for o: Dictionary in s.items:
				if o == it or o.has("hat"):
					continue
				var op: Vector3 = o["pos"]
				if Vector2(op.x, op.z).distance_to(c) < R + float(o["r"]):
					komsu.append([Vector2(op.x, op.z), float(o["r"]) * 0.7 + 3.0])
		for j in range(maxi(0, int((c.y - R - z0) / G)), mini(nz, int((c.y + R - z0) / G) + 1)):
			for i in range(maxi(0, int((c.x - R - x0) / G)), mini(nx, int((c.x + R - x0) / G) + 1)):
				var k := j * nx + i
				var q := cell_c(i, j)
				if q.distance_to(c) > R:
					continue
				if occ[k] == 0:
					occ[k] = 5
					n += 1
				elif occ[k] == 3 and id == "ayasofya":
					var dq := q - c
					if absf(dq.dot(au)) < 31.0 and absf(dq.dot(av)) < 31.0:
						continue
					var serbest := true
					for a: Rect2 in alanlar:
						if a.grow(2.0).has_point(q):
							serbest = false
					for o: Array in komsu:
						if (o[0] as Vector2).distance_to(q) < float(o[1]):
							serbest = false
							break
					if serbest:
						occ[k] = 5
						n += 1
		if n == 0:
			continue
		zemin_ek.append({"c": c, "r": R, "tur": "mese"})
		eser_meydan.append({"id": id, "c": c, "r0": r + 4.0, "R": R, "unlu": unlu})
	stats["eser_meydan"] = eser_meydan.size()


## Eser meydanlarının içini doldurur (evlerden sonra): köşe grupları, ağaç kümesi, kuyu/çeşme + gezinme noktaları
## DOKU-4 madde 6: forum meydanlarının içi (yapı ÇEVRE'nin; doku ve kişi DOKU'nun): pazar köşeleri, mumcu, kuyu, ayin
const FORUM_IDS := ["konstantin", "tauri", "bovis", "amastrianon", "arkadius", "philadelphion", "augustaion"]
const FORUM_SET := ["set_pazar_kosesi", "mumcu", "set_pazar_kosesi", "kuyu", "set_ayin_alayi", "set_pazar_kosesi", "agac_kumesi", "set_pazar_kosesi"]

func _eser_meydan_doldur() -> void:
	var nset := 0
	for e: Dictionary in eser_meydan:
		var c: Vector2 = e["c"]
		var r0 := float(e["r0"])
		var R := float(e["R"])
		var aya := String(e["id"]) == "ayasofya"
		var forum := String(e["id"]) in FORUM_IDS
		var sets: Array = FORUM_SET if forum else ["mumcu", "set_ayin_alayi", "set_pazar_kosesi", "agac_kumesi", "mumcu", "set_manastir_avlusu", "agac_kumesi",
			"set_pazar_kosesi", "kuyu", "agac_kumesi", "set_meyhane_onu", "mumcu"] if aya else (
			["mumcu", "set_pazar_kosesi", "agac_kumesi", "set_ayin_alayi"] if bool(e["unlu"]) else ["agac_kumesi", "mumcu"])
		var rr := (r0 + R) * 0.5
		var h0 := absi(hash(String(e["id"]))) % 997
		for k in sets.size():
			var ang := k * TAU / sets.size() + 0.3 + (h0 % 7) * 0.1
			for dr: float in [0.0, 4.0, -4.0]:
				var q := c + Vector2.from_angle(ang) * (rr + dr)
				var ok := true
				for a in 5:
					var qq := q + Vector2.from_angle(a * 1.2566) * (3.5 if a > 0 else 0.0)
					if not cell(qq.x, qq.y) in [0, 1, 5]:
						ok = false
						break
				if not ok or not _set_yeri(String(sets[k]), q):
					continue
				oge.append({"tur": String(sets[k]), "c": q, "yaw": _bak(q, c), "tohum": h0 * 13 + k, "yer": String(e["id"])})
				_stamp_disc(q, 4.0, 5)
				nset += 1
				break
		nset += _kare_doldur(c, r0, R, String(e["id"]), h0)
		# gezinme ve kuyu/çeşme noktaları (meydan kaydı)
		var nm := 4 if aya else 2
		for k in nm:
			var ang := (k + 0.5) * TAU / nm + 0.3
			var q := c + Vector2.from_angle(ang) * (r0 + 5.0)
			if cell(q.x, q.y) in [0, 1, 5]:
				meydan.append({"c": q, "yaw": _bak(q, c), "tohum": h0 * 7 + k})
	stats["eser_oge"] = nset


## Halkada (r0 < d < R) öğesiz kalan 40 m'lik kareler (büyük meydanlar, forumlar): ağaç kümesi / mumcu / kuyu
func _kare_doldur(c: Vector2, r0: float, R: float, yer: String, h0: int) -> int:
	var nset := 0
	var dolu := {}
	for o: Dictionary in oge:
		var oc: Vector2 = o["c"]
		if oc.distance_to(c) < R + 60.0:
			dolu[Vector2i(floori(oc.x / DT), floori(oc.y / DT))] = true
	for h: Dictionary in houses:
		var hc: Vector2 = h["c"]
		if hc.distance_to(c) < R + 60.0:
			dolu[Vector2i(floori(hc.x / DT), floori(hc.y / DT))] = true
	for j in range(floori((c.y - R) / DT), floori((c.y + R) / DT) + 1):
		for i in range(floori((c.x - R) / DT), floori((c.x + R) / DT) + 1):
			if dolu.has(Vector2i(i, j)):
				continue
			var sc := Vector2((i + 0.5) * DT, (j + 0.5) * DT)
			var best := Vector2.INF
			for dd: float in [0.0, 8.0, 14.0]:
				for a in 6:
					var q := sc + Vector2.from_angle(a * 1.047) * dd
					var dq := q.distance_to(c)
					if dq < r0 + 3.0 or dq > R - 2.0:
						continue
					var ok := true
					for b in 5:
						var qq := q + Vector2.from_angle(b * 1.2566) * (3.0 if b > 0 else 0.0)
						if not cell(qq.x, qq.y) in [0, 1, 5]:
							ok = false
							break
					if ok:
						best = q
						break
					if dd == 0.0:
						break
				if best != Vector2.INF:
					break
			if best == Vector2.INF:
				continue
			var dl: Array = ["set_pazar_kosesi", "mumcu", "kuyu", "set_pazar_kosesi"] if yer in FORUM_IDS else ["agac_kumesi", "mumcu", "kuyu", "agac_kumesi"]
			if not _set_yeri(dl[(i + j * 3) & 3], best):
				dl = ["agac_kumesi", "mumcu", "kuyu", "agac_kumesi"]
			oge.append({"tur": dl[(i + j * 3) & 3], "c": best, "yaw": float(i * 1.7 + j), "tohum": h0 * 11 + i * 31 + j, "yer": yer})
			_stamp_disc(best, 3.5, 5)
			dolu[Vector2i(i, j)] = true
			nset += 1
	return nset


## Patrikhane ek yapıları: Ayasofya'nın güney ve güneybatısında, ona bakan avlulu konak/han yapıları (kestirim)
func _patrikhane(w: Vector2, rad: float) -> void:
	var n := 0
	for ang_d: float in [100.0, 125.0, 150.0, 75.0, 175.0]:
		if n >= 3:
			break
		var ang := deg_to_rad(ang_d)
		var dir := Vector2(cos(ang), sin(ang))            # +z güney
		var cand := IstEvler.ornekler(2, 10.0, 12.0)
		if cand.is_empty():
			return
		var v: int = cand[n % cand.size()]
		var dm := IstEvler.dims(v)
		for rr: float in [rad + 4.0, rad + 10.0, rad + 18.0]:
			var c := w + dir * (rr + dm.z * 0.5)
			var nrm := dir                                   # cephe (-nrm) Ayasofya'ya
			var d := Vector2(-nrm.y, nrm.x)
			var cells := _rect_cells(c, d, nrm, dm.x * 0.5, dm.z * 0.5, -0.45)
			if cells.has(-1):
				continue
			var ok := true
			for k in cells:
				if not occ[k] in [0, 1, 5]:
					ok = false
			var pg := _poly(c, d, nrm, dm.x * 0.5, dm.z * 0.5)
			if not ok or not _gap_ok(pg, -2):
				continue
			for k in _rect_cells(c, d, nrm, dm.x * 0.5, dm.z * 0.5, -0.2):
				occ[k] = 2
			_rect_add(pg, rows)
			var fr := c - nrm * dm.z * 0.5
			houses.append({"c": c, "yaw": atan2(-nrm.x, -nrm.y), "v": v, "tip": "konak" if n != 1 else "han", "sira": rows, "on": fr})
			rows += 1
			n += 1
			break
	stats["patrikhane"] = n


const DT := 40.0
const KILISE_ARA := 150.0

## Her ~150 m'lik karede (yerleşik türlerde) sokağa bakan 24 × 24 m'lik bir yer: mahalle kilisesi/şapel + önünde meydan
func _kilise_yerleri(rng: RandomNumberGenerator) -> void:
	var n := 0
	for j in range(floori(z0 / KILISE_ARA), floori((z0 + nz * G) / KILISE_ARA) + 1):
		for i in range(floori(x0 / KILISE_ARA), floori((x0 + nx * G) / KILISE_ARA) + 1):
			var c0 := Vector2((i + 0.5) * KILISE_ARA, (j + 0.5) * KILISE_ARA)
			var tur := _tur(c0)
			if not tur in ["carsi", "sik", "liman", "orta", "sur_dibi", "seyrek"]:
				continue
			for deneme in 8:
				var p := c0 + Vector2(rng.randf_range(-55, 55), rng.randf_range(-55, 55))
				var cells := _rect_cells(p, Vector2.RIGHT, Vector2.DOWN, 9.0, 9.0)
				if cells.has(-1):
					continue
				var ok := true
				for k in cells:
					if occ[k] != 0:
						ok = false
						break
				if not ok or _road_near(p, 14.0, -1) < 0:
					continue
				for k in cells:
					occ[k] = 5
				var pick: String = ["kilise_kucuk", "sapel", "kilise_kucuk"][rng.randi() % 3]
				doku.append({"tur": pick, "c": p, "alan": Vector2(16.0, 16.0), "yaw": rng.randf_range(-0.2, 0.2), "tohum": rng.randi() % 9973, "mt": tur})
				zemin_ek.append({"c": p, "r": 11.0, "tur": "mese"})
				n += 1
				break
	stats["kilise_yeri"] = n


func _doku(rng: RandomNumberGenerator) -> void:
	var nkil := 0
	var nmey := 0
	for j in range(0, int(nz * G / DT)):
		for i in range(0, int(nx * G / DT)):
			var c := Vector2(x0 + (i + 0.5) * DT, z0 + (j + 0.5) * DT)
			var tur := _tur(c)
			var cells := _rect_cells(c, Vector2.RIGHT, Vector2.DOWN, DT * 0.5 - 2.0, DT * 0.5 - 2.0)
			if cells.has(-1):
				continue
			var free := 0
			var road := 0
			for k in cells:
				if occ[k] == 0:
					free += 1
				elif occ[k] == 1:
					road += 1
			var fr := float(free) / maxf(cells.size(), 1)
			if fr < 0.5:
				# Sık dokunun içindeki küçük boşluk: meydan/kuyu ya da ağaçlı bahçe
				if fr > 0.15:
					var mc := _free_spot(c, 6.0)
					if mc != Vector2.INF:
						if road > 0 and tur in ["carsi", "sik", "liman", "orta"] and rng.randf() < 0.45:
							_stamp_disc(mc, 6.0, 5)
							meydan.append({"c": mc, "yaw": rng.randf() * TAU, "tohum": rng.randi() % 9973})
							zemin_ek.append({"c": mc, "r": 7.0, "tur": "mese"})
							nmey += 1
						else:
							_stamp_disc(mc, 5.0, 5)
							doku.append({"tur": "bahce", "c": mc, "alan": Vector2(10.0, 10.0), "yaw": 0.0, "tohum": rng.randi() % 9973, "mt": tur})
				continue
			var roll := rng.randf()
			var serit := _serit(c)
			# G21: Lykos şeridinde boş meydan (döşeli; kuyu ya da çeşme; çevresinde 1–3 dağınık ev / harap duvar)
			if serit and road > 0 and roll < 0.2 and _serit_meydan(c, rng):
				nmey += 1
				continue
			var alan := Vector2(DT - 6.0 - rng.randf() * 8.0, DT - 6.0 - rng.randf() * 8.0)
			var yaw := rng.randf_range(-0.3, 0.3)
			var u := Vector2.from_angle(-yaw)
			var v := Vector2(-u.y, u.x)
			# G21: şeritte harap kilise (harabe adalarında ve arada bir başka yerde; 100 m'de bir): 19 × 25 m'lik yer aranır
			if serit and (_alt(c) == "harabe" or roll < 0.3) and _harap_kilise_yok(c):
				var hal := Vector2(9.5, 12.5)
				var hc := _yer_ara(c, u, v, hal.x, hal.y)
				if hc == Vector2.INF:
					hal = Vector2(7.5, 9.5)                  # küçük ölçek (k 0,75)
					hc = _yer_ara(c, u, v, hal.x, hal.y)
				if hc != Vector2.INF:
					for k in _rect_cells(hc, u, v, hal.x, hal.y):
						occ[k] = 5
					doku.append({"tur": "harap_kilise", "c": hc, "alan": hal * 2.0, "yaw": yaw, "tohum": rng.randi() % 9973, "mt": tur})
					continue
			var pc := PackedInt32Array()
			var ok := false
			for sc: float in [1.0, 0.7, 0.45]:
				pc = _rect_cells(c, u, v, alan.x * 0.5 * sc, alan.y * 0.5 * sc)
				ok = true
				for k in pc:
					if occ[k] != 0:
						ok = false
						break
				if ok:
					alan *= sc
					break
			if not ok:
				# yama sığmıyor: boş bir köşeye tek öğe
				var mc := _free_spot(c, 4.0)
				if mc != Vector2.INF:
					_stamp_disc(mc, 4.0, 5)
					oge.append({"tur": ["kuyu", "agil", "agac_kumesi", "sapel_kucuk"][rng.randi() % 4], "c": mc, "yaw": rng.randf() * TAU, "tohum": rng.randi() % 9973})
				continue
			var hs := [IstGeo.h(c.x - alan.x * 0.5, c.y - alan.y * 0.5), IstGeo.h(c.x + alan.x * 0.5, c.y - alan.y * 0.5),
				IstGeo.h(c.x - alan.x * 0.5, c.y + alan.y * 0.5), IstGeo.h(c.x + alan.x * 0.5, c.y + alan.y * 0.5)]
			var slope: float = hs.max() - hs.min()
			var pick := ""
			if tur in ["carsi", "sik", "liman", "orta"]:
				if nkil < 420 and roll < 0.3 and alan.x > 18.0:
					pick = ["kilise_kucuk", "sapel", "kilise_orta"][rng.randi() % 3]
				elif roll < 0.6:
					pick = "bahce"
				elif roll < 0.78:
					pick = "harabe"
				else:
					pick = ["bag", "agaclik", "bostan"][rng.randi() % 3]
			elif tur == "seyrek":
				pick = ["bostan", "bag", "bahce", "agaclik", "harabe", "sapel", "bugday", "bag"][rng.randi() % 8]
			elif tur == "harabe":
				pick = ["harabe", "harabe_tonoz", "harabe_kemer", "harabe_sutun", "harabe_sarmasik", "bag", "agaclik"][rng.randi() % 7]
			elif tur == "bostan" or tur == "sur_dibi":
				pick = ["bostan", "bostan", "bag", "bugday", "bahce", "agaclik", "harabe", "bag"][rng.randi() % 8]
				if roll < 0.05:
					pick = "sapel"
			else:
				pick = ["bag", "agaclik", "bugday", "bostan"][rng.randi() % 4]
			match _alt(c):
				"bag": pick = "bag" if roll < 0.8 else "agaclik"
				"meyve": pick = "bahce" if roll < 0.8 else "agaclik"
				"bostan": pick = "bostan" if roll < 0.75 else ("bugday" if roll < 0.9 else "bag")
				"harabe": pick = ["harabe", "harabe_tonoz", "harabe_kemer", "harabe_sutun", "harabe_sarmasik"][rng.randi() % 5]
				"tarla": pick = "bugday"
				"manastir", "mezarlik":
					if alan.x > 24.0 and not _manastir_var(c):
						for k in pc:
							occ[k] = 5
						oge.append({"tur": "manastir" if _alt(c) == "manastir" else "mezarlik", "c": c, "yaw": yaw, "tohum": rng.randi() % 9973})
						continue
					pick = "bahce"
			# G21: şeritte harap kilise (yarım duvarlar, çökmüş kubbe kasnağı, devrik sütunlar; 100 m'de bir tane)
			if serit and alan.x > 17.0 and alan.y > 17.0 and (pick.begins_with("harabe") or _alt(c) == "harabe" or roll < 0.12) and _harap_kilise_yok(c):
				pick = "harap_kilise"
			if slope > 2.5 and pick in ["bostan", "bag", "bugday", "bahce", "cayir"]:
				pick = "agaclik"
			if pick in ["kilise_kucuk", "sapel", "kilise_orta"]:
				nkil += 1
			for k in pc:
				occ[k] = 5
			var dk := {"tur": pick, "c": c, "alan": alan, "yaw": yaw, "tohum": rng.randi() % 9973, "mt": tur}
			doku.append(dk)
			# yamanın kenarı: bahçe duvarı/çit (kapı ağzıyla) ve yanında bir öğe (kuyu, ağıl, kulübe…)
			if pick in ["bostan", "bag", "bugday", "bahce", "cayir"]:
				oge.append({"tur": "yama_duvar", "c": c, "yaw": yaw, "tohum": int(dk["tohum"]), "alan": alan, "yama": pick})
				var ek: String = {"bostan": "kuyu", "bag": "kulube_bag", "bugday": "agil", "bahce": "kuyu", "cayir": "agil"}[pick]
				if serit and int(dk["tohum"]) % 2 == 0:
					ek = "ciftlik"                      # G21: şeritte dağınık ev (ev + ağıl), bostanın köşesinde
				oge.append({"tur": ek, "c": c + u * (alan.x * 0.5 - 4.0) + v * (alan.y * 0.5 - 4.0), "yaw": yaw, "tohum": int(dk["tohum"]) + 1})
	stats["kilise"] = nkil
	stats["meydan"] = nmey


## Hâlâ hiçbir şey olmayan 40 m'lik kareler (şehir içi): en az bir öğe (kalite notu 0: ISTBOS şehir içinde 0)
func _ogeler(rng: RandomNumberGenerator) -> void:
	var dolu := {}
	for h: Dictionary in houses:
		var c: Vector2 = h["c"]
		dolu[Vector2i(floori(c.x / DT), floori(c.y / DT))] = true
	for dk: Dictionary in doku:
		var c: Vector2 = dk["c"]
		var al: Vector2 = dk["alan"]
		for oy in [-0.4, 0.0, 0.4]:
			for ox in [-0.4, 0.0, 0.4]:
				dolu[Vector2i(floori((c.x + al.x * ox) / DT), floori((c.y + al.y * oy) / DT))] = true
	for o: Dictionary in oge:
		var c: Vector2 = o["c"]
		dolu[Vector2i(floori(c.x / DT), floori(c.y / DT))] = true
	for a: Dictionary in avlu:
		var c: Vector2 = a["c"]
		dolu[Vector2i(floori(c.x / DT), floori(c.y / DT))] = true
	var n := 0
	for j in range(floori(z0 / DT), floori((z0 + nz * G) / DT) + 1):
		for i in range(floori(x0 / DT), floori((x0 + nx * G) / DT) + 1):
			if dolu.has(Vector2i(i, j)):
				continue
			var c := Vector2((i + 0.5) * DT, (j + 0.5) * DT)
			var ic := IstGeo.sehir_ici(c.x, c.y) or IstGeo.galata_ici(c.x, c.y)
			if not ic or IstGeo.su(c.x, c.y):
				continue
			var mc := _free_spot(c, 3.0)
			if mc == Vector2.INF:
				continue                # anıt ya da sur bandı: dolu sayılır
			var tur := _tur(c)
			var pick := "kuyu"
			match tur:
				"carsi", "sik", "liman", "orta":
					pick = ["kuyu", "set_firin_onu", "set_demirci", "agac_kumesi", "set_dokumaci_boyaci"][rng.randi() % 5]
				"sur_dibi":
					pick = ["set_sur_onarim_santiyesi", "set_multeci_cadirlari", "agil", "kuyu"][rng.randi() % 4]
				_:
					pick = ["agil", "kuyu", "ciftlik", "mezarlik", "agac_kumesi", "set_bostan_kosesi"][rng.randi() % 6]
			_stamp_disc(mc, 4.0, 5)
			oge.append({"tur": pick, "c": mc, "yaw": rng.randf() * TAU, "tohum": rng.randi() % 9973})
			n += 1
	stats["oge_dolgu"] = n


## G21: c çevresinde (en çok 8 m kaydırarak) bütün hücreleri boş döndürülmüş dikdörtgen; yoksa INF
func _yer_ara(c: Vector2, u: Vector2, v: Vector2, hx: float, hz: float) -> Vector2:
	for o: Vector2 in [Vector2.ZERO, Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6), Vector2(8, 8), Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8)]:
		var q := c + u * o.x + v * o.y
		var cells := _rect_cells(q, u, v, hx, hz)
		if cells.has(-1):
			continue
		var ok := true
		for k in cells:
			if occ[k] != 0:
				ok = false
				break
		if ok:
			return q
	return Vector2.INF


## G21: şeritte harap kilise 100 m'de bir
func _harap_kilise_yok(c: Vector2) -> bool:
	for dk: Dictionary in doku:
		if String(dk["tur"]) == "harap_kilise" and (dk["c"] as Vector2).distance_to(c) < 100.0:
			return false
	return true


## G21: şeritte boş meydan (110 m'de bir): 9 m'lik döşeli disk (kuyu/çeşme: meydan kaydı), çevresinde 1–3 dağınık ev
## (çiftlik: ev + ağıl), kulübe ya da harap duvar (sarmaşıklı duvar). Kuramazsa false (rng yine de ilerler).
func _serit_meydan(c: Vector2, rng: RandomNumberGenerator) -> bool:
	for m: Dictionary in meydan:
		if (m["c"] as Vector2).distance_to(c) < 110.0:
			return false
	var mc := _free_spot(c, 8.0)
	if mc == Vector2.INF:
		return false
	_stamp_disc(mc, 9.0, 5)
	meydan.append({"c": mc, "yaw": rng.randf() * TAU, "tohum": rng.randi() % 9973})
	zemin_ek.append({"c": mc, "r": 9.5, "tur": "mese"})
	var a0 := rng.randf() * TAU
	for k in rng.randi_range(1, 3):
		var a := a0 + k * TAU / 3.0 + rng.randf_range(-0.4, 0.4)
		var q := _free_spot(mc + Vector2.from_angle(a) * rng.randf_range(15.0, 19.0), 5.0)
		if q == Vector2.INF:
			continue
		var r := rng.randf()
		var tohum := rng.randi() % 9973
		if r < 0.4:
			_stamp_disc(q, 6.0, 5)
			oge.append({"tur": "ciftlik", "c": q, "yaw": _bak(q, mc), "tohum": tohum, "yer": "serit_meydan"})
		elif r < 0.65:
			_stamp_disc(q, 4.0, 5)
			oge.append({"tur": "kulube_bag", "c": q, "yaw": _bak(q, mc), "tohum": tohum, "yer": "serit_meydan"})
		else:
			_stamp_disc(q, 6.0, 5)
			doku.append({"tur": "harabe_sarmasik", "c": q, "alan": Vector2(12.0, 6.0), "yaw": -(a + PI * 0.5), "tohum": tohum, "mt": "harabe"})
	return true


## Yerel +z'si (cephe) hedefe bakan dönüş: rotation.y = θ iken +z yönü (sin θ, cos θ)
static func _bak(yer: Vector2, hedef: Vector2) -> float:
	return atan2(hedef.x - yer.x, hedef.y - yer.y)


func _manastir_var(c: Vector2) -> bool:
	for o: Dictionary in oge:
		if String(o["tur"]) == "manastir" and (o["c"] as Vector2).distance_to(c) < 90.0:
			return true
	return false


func _free_spot(c: Vector2, r: float) -> Vector2:
	for k in 30:
		var p := c + Vector2.from_angle(k * 2.4) * (k * 0.6)
		var cells := _rect_cells(p, Vector2.RIGHT, Vector2.DOWN, r, r)
		var ok := not cells.has(-1)
		for q in cells:
			if ok and occ[q] != 0:
				ok = false
		if ok:
			return p
	return Vector2.INF


# ================================================================ G22b: sur ardı dolgusu
## Sahibin kararı: "Lykos şeridi bostan: surun ardında ~150–250 m bostan, bağ, harap kilise, dağınık ev, boş meydan. BOŞ
## ÇAYIR YOK." Kök neden: uzak hub öğesi (IstSehir "hub_sehir", r 50, gercek_olcu yok) _taban_kayitlardan'da 54 m'lik
## occ=3 dairesi basar; G22'de sur parçası küçülünce dairenin şehir yanı boş çayır kaldı. Daire KÜÇÜLTÜLMEZ (tek rng
## Mese'den _ogeler'e kadar kayar, bütün şehir değişirdi; öğenin r'si önbellek imzasında): bu geçiş _ogeler'den SONRA,
## kendi rng'siyle (DOLGU_TOHUM), yalnız dairenin ve iç mahallenin taban dikdörtgeninin (köşe üçgenleri) occ=3 hücrelerine
## yazar; kayıtlar listelerin SONUNA eklenir (öneki aynı kalır).
## Hub yereli (SurHub.hub_v2; +x sura): dolgu x < 14 (bölümde TEMIZ_BOL x 14…48 bölümün alanı; sokak kayıtları bölümde
## silinmez), x 2…14 nöbet/ikmal açıklığı (toprak; şantiye, çadırlar, ağıl), x 14…17 döşemenin önü toprak (yalnız zemin).
## Yol: sur parçasının sokak ağzından (x 17,6; z −14,25: 6b/10h'nin yerleştirme noktası ve doğu-batı caddesi) batıya düz
## (kare 01'in bakışı yolun üstünde), sonra kavisle G21'in bağlantı yoluna (oyun_bag, _saray_yolu'nun başı); iç mahalle
## ucunda _saray_yolu'nun son parçası sokak ağzına kadar uzatılır (_add_parcali oyun alanından geçemiyordu).
## Yalnız bölünmüş hub (SurHub.uzak_yeni(), `--saray-eski` yok) ve hub oyun alanı sur parçasıysa (31o'da ar[0] caddenin
## şeridi: hub dairesi orada FallenCity'nin caddesi).
const DOLGU_TOHUM := 1453022
const DOLGU_R := 54.0
const DOLGU_X1 := 14.0
const NOBET_X0 := 2.0
const KENAR_X1 := 17.0
const HUB_YOL_W := 7.0
const DOLGU_EV_EN_COK := 6
const DOLGU_YAMA := ["bostan", "bag", "bahce", "bostan", "bag", "bahce", "bugday", "bag", "bostan", "bahce"]
## Dolgunun yazabileceği hücreler (geçiş sürerken; dışındaki boş hücrelere yama/öğe konmaz)
var _izin := {}


func _hl(xf: Transform3D, l: Vector2) -> Vector2:
	var w := xf * Vector3(l.x, 0.0, l.y)
	return Vector2(w.x + IstGeo.OX, w.z + IstGeo.OZ)


func _lh(xi: Transform3D, w: Vector2) -> Vector2:
	var l := xi * Vector3(w.x - IstGeo.OX, 0.0, w.y - IstGeo.OZ)
	return Vector2(l.x, l.z)


func _hub_dolgu() -> void:
	var s: Node = IstSehir.active
	if s == null or not is_instance_valid(s) or not IstSehir.v2 or not s.has_method("oyun_alanlari"):
		return
	# Eski yollarda (eski kutu sur / eski dünya: uzak_yeni() yanlış; `--saray-eski`) hub bölünmemiş: dolgu KURULMAZ
	if not SurHub.uzak_yeni() or "--saray-eski" in OS.get_cmdline_user_args():
		return
	var ar: Array = s.oyun_alanlari()
	if ar.size() < 3:
		return
	var xf: Transform3D = SurHub.hub_v2()
	if not (ar[0] as Rect2).is_equal_approx(IstBaglama._rect_xf(xf, ByzCity.SUR_RECT.grow(2.0))):
		return
	dolgu = {"taban": {"streets": streets.size(), "houses": houses.size(), "doku": doku.size(), "oge": oge.size(),
		"avlu": avlu.size(), "meydan": meydan.size(), "sira": _sira_bilgi.size(), "zemin_ek": zemin_ek.size()}}
	var rng := RandomNumberGenerator.new()
	rng.seed = DOLGU_TOHUM
	var occ0 := occ.duplicate()
	var xi := xf.affine_inverse()
	var ux := Vector2(xf.basis.x.x, xf.basis.x.z).normalized()
	var uz := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
	var hc := _hl(xf, Vector2.ZERO)
	# 1) dairenin taban hücreleri (occ 3, hub yereli x < 17) geçici olarak boş; sur bandı ve sur parçası (x ≥ 17) aynen
	var hucre := PackedInt32Array()
	for j in range(maxi(0, int((hc.y - DOLGU_R - z0) / G)), mini(nz, int((hc.y + DOLGU_R - z0) / G) + 1)):
		for i in range(maxi(0, int((hc.x - DOLGU_R - x0) / G)), mini(nx, int((hc.x + DOLGU_R - x0) / G) + 1)):
			var k := j * nx + i
			var q := cell_c(i, j)
			if occ[k] != 3 or q.distance_to(hc) > DOLGU_R or _lh(xi, q).x >= KENAR_X1:
				continue
			occ[k] = 0
			hucre.append(k)
			_izin[k] = true
	dolgu["hucre"] = hucre.size()
	# eski kayıtların döşeli meydan diskleri (hub_sehir'in eser meydanı r 63: _eser_meydanlari) bu hücreleri boyamaz
	# (IstMahalleDoku): toprak açıklık, yol ve yamalar döşeme altında kalmasın
	dolgu["ek_yok"] = hucre.duplicate()
	# 2) kapıdan gelen yol
	var yol := _hub_yolu(ar, xf, hc)
	# 3) nöbet ve ikmal açıklığı (x 2…14): şantiye (sur onarımı), sığınmacı çadırları (ocak, kazan, sandık), ağıl;
	# kalan hücreler toprak (yol hücresi, kimliksiz: zeminde toprak). Setin derinliği hub x boyunca, şehre dönük.
	var yaw_nb := atan2(-ux.x, -ux.y)
	for e: Array in [["set_sur_onarim_santiyesi", Vector2(7.0, -36.0), Vector2(6.0, -36.0), 9.0, 7.6],
			["set_multeci_cadirlari", Vector2(9.0, 10.0), Vector2(8.0, 11.0), 9.6, 5.6],
			["agil", Vector2(8.0, 32.0), Vector2(7.5, 32.0), 7.0, 5.5]]:
		var c := _hl(xf, e[1])
		var rc := _hl(xf, e[2])
		var cells := _rect_cells(rc, uz, ux, float(e[3]), float(e[4]))
		var ok := not cells.has(-1)
		for k in cells:
			if ok and occ[k] != 0:
				ok = false
		if not ok:
			continue
		for k in cells:
			occ[k] = 1
		oge.append({"tur": String(e[0]), "c": c, "yaw": yaw_nb, "tohum": rng.randi() % 9973, "yer": "nobet"})
	# açıklığın boş uzayan yerlerinde asker bostanı (şerit boydan boya çıplak topraktı); kendi sayı dizisiyle, kalanı değişmez
	var rb := RandomNumberGenerator.new()
	rb.seed = DOLGU_TOHUM + 7
	dolgu["serit_bostan"] = _dolgu_bostan(xf, hc, Rect2(NOBET_X0 - 1.0, -46.0, KENAR_X1 - NOBET_X0, 92.0), DOLGU_R, 7, rb)
	var n_toprak := 0
	for k in hucre:
		if occ[k] == 0 and _lh(xi, cell_c(k % nx, k / nx)).x >= NOBET_X0:
			occ[k] = 1
			n_toprak += 1
	dolgu["toprak"] = n_toprak
	# 4a) kuyulu küçük meydan (döşeli; yoldan kısa patika), çevresinde ağaç
	for lc: Vector2 in [Vector2(-12.0, -1.5), Vector2(-12.0, -27.0), Vector2(-20.0, -1.5), Vector2(-20.0, -27.0), Vector2(-6.0, -1.5), Vector2(-6.0, -27.0)]:
		var c := _hl(xf, lc)
		if not _bos_mu(c, 7.5):
			continue
		var yp := _hl(xf, Vector2(lc.x, -14.25))
		_add_street(_densify(PackedVector2Array([yp, c]), 3.0), 4.0, "sokak", "hub_meydan")
		_stamp_disc(c, 6.0, 5)
		meydan.append({"c": c, "yaw": rng.randf() * TAU, "tohum": 2 * (rng.randi() % 4986)})
		zemin_ek.append({"c": c, "r": 7.0, "tur": "mese"})
		dolgu["meydan"] = lc
		break
	# 4) dağınık köy evleri: yolun iki yanında kısa sıralar (1–2 ev, arada bahçe), arkalarında avlu
	var nev0 := houses.size()
	var row0 := _sira_bilgi.size()
	var dp := _densify(yol, 3.0)
	for side: float in [1.0, -1.0]:
		for r: Array in _straight_runs(dp, 0.2):
			var a: Vector2 = r[0]
			var b: Vector2 = r[1]
			var L := a.distance_to(b)
			if L < 6.0:
				continue
			var d := (b - a) / L
			var nrm := Vector2(-d.y, d.x) * side
			var t := rng.randf_range(1.0, 5.0)
			while t < L - 5.0 and houses.size() - nev0 < DOLGU_EV_EN_COK:
				var p := a + d * t
				var rowlen := minf(L - t - 0.5, rng.randf_range(7.0, 11.0))
				var ic := _lh(xi, p).x < NOBET_X0 - 2.0
				for q: Vector2 in [p + nrm * 18.0, p + d * rowlen + nrm * 18.0]:
					if q.distance_to(hc) > DOLGU_R - 1.0:
						ic = false
				if not ic:
					t += 3.0
					continue
				var used := _row(p, d, nrm, HUB_YOL_W, rowlen, "seyrek", false, rng)
				t += (used if used > 0.0 else 2.0) + rng.randf_range(7.0, 15.0)
	for ri in range(row0, _sira_bilgi.size()):
		var sb: Array = _sira_bilgi[ri]
		if ((sb[0] as Vector2) + (sb[2] as Vector2) * (float(sb[4]) * 0.5 + 16.0)).distance_to(hc) < DOLGU_R:
			_avlu_ekle(sb[0], sb[1], sb[2], sb[3], sb[4], sb[5], sb[6], rng)
	dolgu["ev"] = houses.size() - nev0
	# 6) harap kilise (19 × 25 m; 100 m'de bir); yoksa küçük ölçek; o da yoksa harabe adası
	var yaw_h := -atan2(ux.y, ux.x)
	var kil := false
	for hal: Vector2 in [Vector2(9.5, 12.5), Vector2(7.5, 9.5)]:
		if kil:
			break
		for lc: Vector2 in [Vector2(-28.0, 24.0), Vector2(-38.0, 14.0), Vector2(-22.0, 33.0), Vector2(-30.0, -40.0), Vector2(-16.0, -40.0)]:
			var c := _hl(xf, lc)
			if not _harap_kilise_yok(c):
				break
			if not _hepsi_bos(_rect_cells(c, ux, uz, hal.x + 1.2, hal.y + 1.2)):
				continue
			for k in _rect_cells(c, ux, uz, hal.x, hal.y):
				occ[k] = 5
			doku.append({"tur": "harap_kilise", "c": c, "alan": hal * 2.0, "yaw": yaw_h, "tohum": rng.randi() % 9973, "mt": "bostan"})
			dolgu["harap"] = ["harap_kilise", lc]
			kil = true
			break
	if not kil:
		for lc: Vector2 in [Vector2(-28.0, 24.0), Vector2(-38.0, 14.0), Vector2(-30.0, -40.0)]:
			var c := _hl(xf, lc)
			if _hepsi_bos(_rect_cells(c, ux, uz, 8.0, 5.0)):
				for k in _rect_cells(c, ux, uz, 7.0, 4.0):
					occ[k] = 5
				doku.append({"tur": "harabe_kemer", "c": c, "alan": Vector2(14.0, 8.0), "yaw": yaw_h, "tohum": rng.randi() % 9973, "mt": "harabe"})
				dolgu["harap"] = ["harabe_kemer", lc]
				break
	# 7) bostan, bağ, meyve bahçesi yamaları (duvarlı/çitli; kenarında kuyu, bağ kulübesi)
	var nyama := _dolgu_yamalari(xf, hc, Rect2(-DOLGU_R, -DOLGU_R, DOLGU_R + NOBET_X0, DOLGU_R * 2.0), 16.0, DOLGU_R, rng)
	dolgu["yama"] = nyama
	dolgu["bostan"] = _dolgu_bostan(xf, hc, Rect2(-DOLGU_R, -DOLGU_R, DOLGU_R + NOBET_X0, DOLGU_R * 2.0), DOLGU_R, 20, rng)
	# 8) hâlâ boş 10 m'lik karelere ağaç kümesi / kuyu / çiftlik
	dolgu["kume"] = _dolgu_kumeler(xf, hucre, rng)
	# kalan boş hücreler eski değerine (taban)
	for k in hucre:
		if occ[k] == 0:
			occ[k] = 3
	_izin.clear()
	# 9) iç mahallenin köşe üçgenleri
	_saray_dolgu(ar, xf, rng)
	# değişen hücreler ve eski değerleri: eski kayıtların çizim anı denetimleri (sokak eşyası, yama kenarı ağaçları) dolgudan
	# önceki ızgarayı görsün (cell_taban), sayı dizileri kaymasın
	var dg := PackedInt32Array()
	var de := PackedByteArray()
	for k in occ.size():
		if occ[k] != occ0[k]:
			dg.append(k)
			de.append(occ0[k])
	dolgu["degisen"] = dg
	dolgu["degisen_eski"] = de
	stats["hub_dolgu"] = dolgu.duplicate()
	for ad: String in ["yol", "ek_yok", "degisen", "degisen_eski"]:
		(stats["hub_dolgu"] as Dictionary).erase(ad)
	stats["hub_dolgu"]["degisen"] = dg.size()


## Bütün hücreler boş (0) ve ızgaranın içinde
func _hepsi_bos(cells: PackedInt32Array) -> bool:
	if cells.has(-1) or cells.is_empty():
		return false
	for k in cells:
		if occ[k] != 0 or (not _izin.is_empty() and not _izin.has(k)):
			return false
	return true


## Dolgu hücrelerinden (_izin) boş olanları r içinde toprak yap (kimliksiz yol hücresi)
func _toprak_disc(c: Vector2, r: float) -> void:
	for j in range(maxi(0, int((c.y - r - z0) / G)), mini(nz, int((c.y + r - z0) / G) + 1)):
		for i in range(maxi(0, int((c.x - r - x0) / G)), mini(nx, int((c.x + r - x0) / G) + 1)):
			var k := j * nx + i
			if occ[k] == 0 and _izin.has(k) and cell_c(i, j).distance_to(c) <= r:
				occ[k] = 1


func _bos_mu(c: Vector2, r: float) -> bool:
	return _hepsi_bos(_rect_cells(c, Vector2.RIGHT, Vector2.DOWN, r, r))


## Sur parçasının sokak ağzından batıya, sonra kavisle G21'in bağlantı yoluna (daireden çıktığı ilk yol hücresi)
func _hub_yolu(ar: Array, xf: Transform3D, hc: Vector2) -> PackedVector2Array:
	# _saray_yolu'nun bağlantı ucu (aynı hesap): hub alanının iç mahalleye bakan kenarından 70 m
	var so := Vector3(SurHub.SARAY_OFS.x, 0.0, SurHub.SARAY_OFS.z)
	var ag := xf * (so + Vector3(ByzCity.BOLME_X + 9.0, 0.0, -14.25))
	var T := Vector2(ag.x + IstGeo.OX, ag.z + IstGeo.OZ)
	var hub: Rect2 = ar[0]
	var hcc := hub.get_center()
	var dis := (T - hcc).normalized()
	dis = Vector2(signf(dis.x), 0.0) if absf(dis.x) > absf(dis.y) else Vector2(0.0, signf(dis.y))
	var m := hcc + dis * ((hub.size.x if dis.x != 0.0 else hub.size.y) * 0.5 + 4.5)
	var uc := m + dis * 70.0
	if not IstGeo.sehir_ici(uc.x, uc.y):
		uc = m + dis * 30.0
	var J := uc
	for t in range(0, int(m.distance_to(uc)) + 1):
		var p := m + dis * float(t)
		if p.distance_to(hc) > DOLGU_R + 2.0 and cell(p.x, p.y) == 1:
			J = p
			break
	var pts := PackedVector2Array()
	for lx: float in [KENAR_X1 + 0.6, 8.0, 0.0, -8.0, -16.0, -24.0]:
		pts.append(_hl(xf, Vector2(lx, -14.25)))
	var A := pts[pts.size() - 1]
	var west := -Vector2(xf.basis.x.x, xf.basis.x.z).normalized()
	var B := A + west * A.distance_to(J) * 0.45
	var n := maxi(3, int(A.distance_to(J) / 5.0))
	for k in range(1, n + 1):
		var t := float(k) / n
		pts.append(A.lerp(B, t).lerp(B.lerp(J, t), t))
	_add_street(_densify(pts, 3.0), HUB_YOL_W, "yol", "hub_yolu")
	dolgu["yol"] = pts
	dolgu["uc"] = uc
	dolgu["J"] = J
	return pts


## Hub yerelinde (ya da iç mahalle yerelinde: ofs) ızgara üstünde duvarlı yamalar; dikdörtgen lr (yerel), adım
func _dolgu_yamalari(xf: Transform3D, merkez: Vector2, lr: Rect2, adim: float, r_en_cok: float, rng: RandomNumberGenerator,
		ofs := Vector2.ZERO, ic_rect := Rect2()) -> int:
	var ux := Vector2(xf.basis.x.x, xf.basis.x.z).normalized()
	var uz := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
	var yaw := -atan2(ux.y, ux.x)
	var n := 0
	var z := lr.position.y + adim * 0.5
	while z < lr.end.y:
		var x := lr.position.x + adim * 0.5
		while x < lr.end.x:
			var lc := Vector2(x + rng.randf_range(-2.0, 2.0), z + rng.randf_range(-2.0, 2.0))
			x += adim
			var c := _hl(xf, lc + ofs)
			if c.distance_to(merkez) > r_en_cok - 5.0:
				continue
			var alan := Vector2(rng.randf_range(adim - 4.0, adim - 1.0), rng.randf_range(adim - 6.0, adim - 2.0))
			var pick: String = DOLGU_YAMA[rng.randi() % DOLGU_YAMA.size()]
			var tohum := rng.randi() % 9973
			var ok := false
			for sc: float in [1.0, 0.75, 0.55]:
				var al := alan * sc
				if _hepsi_bos(_rect_cells(c, ux, uz, al.x * 0.5 + 1.2, al.y * 0.5 + 1.2)):
					alan = al
					ok = true
					break
			if not ok or alan.x < 6.0:
				continue
			# bölümde (iç mahalle) _temizle'nin sildiği yarıçapta yama değil öğe (duvarsız boş yama kalmasın)
			if ic_rect.size != Vector2.ZERO and ic_rect.grow(8.0 + alan.length() * 0.25).has_point(lc):
				continue
			var hs := [IstGeo.h(c.x - alan.x * 0.5, c.y - alan.y * 0.5), IstGeo.h(c.x + alan.x * 0.5, c.y - alan.y * 0.5),
				IstGeo.h(c.x - alan.x * 0.5, c.y + alan.y * 0.5), IstGeo.h(c.x + alan.x * 0.5, c.y + alan.y * 0.5)]
			if float(hs.max()) - float(hs.min()) > 2.5:
				pick = "agaclik"
			for k in _rect_cells(c, ux, uz, alan.x * 0.5, alan.y * 0.5):
				occ[k] = 5
			doku.append({"tur": pick, "c": c, "alan": alan, "yaw": yaw, "tohum": tohum, "mt": "bostan"})
			if pick != "agaclik":
				oge.append({"tur": "yama_duvar", "c": c, "yaw": yaw, "tohum": tohum, "alan": alan, "yama": pick})
				if alan.x > 9.0 and alan.y > 9.0:
					var ek: String = {"bostan": "kuyu", "bag": "kulube_bag", "bugday": "agil", "bahce": "kuyu"}[pick]
					oge.append({"tur": ek, "c": c + ux * (alan.x * 0.5 - 4.0) + uz * (alan.y * 0.5 - 4.0), "yaw": yaw, "tohum": tohum + 1})
			n += 1
		z += adim
	return n


## Yamalardan artan yerlere sıra sıra küçük bostan, meyvelik ve bağ (6–10 m), aralarında 2–3 m patika: 1453'te sur içinin
## çoğu ekiliydi. Eskiden buraya yığın ve kuyu serpiliyor, düzlük çıplak toprak kalıyordu.
const BOSTAN_BOY := [Vector2(10.0, 8.0), Vector2(8.0, 10.0), Vector2(8.0, 6.5), Vector2(6.5, 8.0), Vector2(6.2, 6.0)]
const BOSTAN_TUR := ["bostan", "bahce", "bostan", "bag", "bostan", "bahce", "bag"]

func _dolgu_bostan(xf: Transform3D, merkez: Vector2, lr: Rect2, r_en_cok: float, en_cok: int, rng: RandomNumberGenerator,
		ofs := Vector2.ZERO, ic_rect := Rect2()) -> int:
	var ux := Vector2(xf.basis.x.x, xf.basis.x.z).normalized()
	var uz := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
	var yaw := -atan2(ux.y, ux.x)
	var n := 0
	var z := lr.position.y + 4.0
	while z < lr.end.y and n < en_cok:
		var x := lr.position.x + 4.0
		while x < lr.end.x and n < en_cok:
			var lc := Vector2(x, z)
			x += 2.5
			var c := _hl(xf, lc + ofs)
			if c.distance_to(merkez) > r_en_cok - 5.0 or cell(c.x, c.y) != 0:
				continue
			if ic_rect.size != Vector2.ZERO and ic_rect.grow(11.0).has_point(lc):
				continue
			for b in BOSTAN_BOY.size():
				var alan: Vector2 = BOSTAN_BOY[(b + n % 2) % 4 if b < 4 else 4]
				if not _hepsi_bos(_rect_cells(c, ux, uz, alan.x * 0.5 + 1.5, alan.y * 0.5 + 1.5)):
					continue
				var yk := [IstGeo.h(c.x, c.y)]
				for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var q := c + ux * alan.x * 0.5 * k.x + uz * alan.y * 0.5 * k.y
					yk.append(IstGeo.h(q.x, q.y))
				if float(yk.max()) - float(yk.min()) > 1.8:
					break
				alan -= Vector2(rng.randf_range(0.0, 0.8), rng.randf_range(0.0, 0.8))
				var tohum := rng.randi() % 9973
				var pick: String = BOSTAN_TUR[tohum % BOSTAN_TUR.size()]
				for k in _rect_cells(c, ux, uz, alan.x * 0.5, alan.y * 0.5):
					occ[k] = 5
				doku.append({"tur": pick, "c": c, "alan": alan, "yaw": yaw + (PI if tohum % 2 == 0 else 0.0), "tohum": tohum, "mt": "bostan"})
				oge.append({"tur": "yama_duvar", "c": c, "yaw": yaw + (PI if tohum % 2 == 0 else 0.0), "tohum": tohum, "alan": alan, "yama": pick})
				n += 1
				break
		z += 2.5
	return n


## Kuyu düzeni (bütün kayıtlar kurulduktan sonra): her kuyu bir meydanın, bostanın ya da açık bir kuyu başının parçasıdır ve
## yakınında ikinci kuyu yoktur. Meydandaki fazlası çeşme, bahçedeki fazlası bağ kulübesi ya da meyve ağacı, yoldaki fazlası
## ağaç kümesi olur; kalan kuyu yalağı, taş döşemesi ve testisiyle "set_kuyu_basi". Sayı dizisi kullanmaz, liste uzamaz.
const KUYU_ARA_MEYDAN := 70.0
const KUYU_ARA_BAHCE := 40.0
const KUYU_ARA_YOL := 60.0

func _kuyu_duzeni() -> void:
	var yer := PackedVector2Array()
	var yakin := func(c: Vector2, d: float) -> bool:
		for q in yer:
			if q.distance_to(c) < d:
				return true
		return false
	# dolgunun döşeli meydanı (kuyulu kurulur) önce: çevresindekiler ona göre çekilir
	for i in range(meydan.size() - 1, -1, -1):
		var m: Dictionary = meydan[i]
		if int(m["tohum"]) % 2 != 0:
			continue
		if yakin.call(m["c"], KUYU_ARA_MEYDAN):
			m["tohum"] = int(m["tohum"]) + 1
		else:
			yer.append(m["c"])
	for o: Dictionary in oge:
		if String(o["tur"]) == "set_bostan_kosesi":
			yer.append(o["c"])
	var n := 0
	var n_eksi := 0
	for tur_i in 2:                              # önce bahçeninkiler, sonra açıktakiler
		for i in oge.size():
			var o: Dictionary = oge[i]
			if String(o["tur"]) != "kuyu":
				continue
			var bahce := i > 0 and String(oge[i - 1]["tur"]) == "yama_duvar" and int(o["tohum"]) == int(oge[i - 1]["tohum"]) + 1
			if bahce != (tur_i == 0):
				continue
			var c: Vector2 = o["c"]
			var t := int(o["tohum"])
			if yakin.call(c, KUYU_ARA_BAHCE if bahce else KUYU_ARA_YOL) or not _set_yeri("set_kuyu_basi", c):
				o["tur"] = (["kulube_bag", "meyve_agaci"][t % 2]) if bahce else "agac_kumesi"
				n_eksi += 1
				continue
			o["tur"] = "set_kuyu_basi"
			yer.append(c)
			n += 1
	stats["kuyu_basi"] = n
	stats["kuyu_eksi"] = n_eksi


## Dolgu hücrelerinde hâlâ boş kalan 10 m'lik (hub yereli) karelere tek öğe: ilk büyük boşluğa çiftlik (ev + ağıl),
## sonra ağaç kümesi, kuyu, bağ kulübesi
func _dolgu_kumeler(xf: Transform3D, hucre: PackedInt32Array, rng: RandomNumberGenerator, ofs := Vector2.ZERO) -> int:
	var xi := xf.affine_inverse()
	var kare := {}
	for k in hucre:
		if occ[k] != 0:
			continue
		var l := _lh(xi, cell_c(k % nx, k / nx)) - ofs
		var key := Vector2i(floori(l.x / 10.0), floori(l.y / 10.0))
		kare[key] = int(kare.get(key, 0)) + 1
	var anahtar: Array = kare.keys()
	anahtar.sort()
	var n := 0
	var ciftlik := false
	for key: Vector2i in anahtar:
		if int(kare[key]) < 6:
			continue
		var c := _hl(xf, Vector2((key.x + 0.5) * 10.0, (key.y + 0.5) * 10.0) + ofs)
		var tur := ""
		var r := 0.0
		if not ciftlik and _bos_mu(c, 13.0):
			tur = "ciftlik"                 # ev + ağıl (ağıl evin 9 m yanında): 13 m'lik boşluk
			r = 12.0
			ciftlik = true
		else:
			# bostan köşesi (sıralar, çit, kuyu, meyve ağacı; 15 × 13 m) ya da ağaç kümesi (ağaçlar 9 m'ye yayılır) yalnız
			# geniş boşlukta; dar yerde kuyu ya da bağ kulübesi
			var bul := Vector2.INF
			var genis := false
			for a in 14:
				var q := c + Vector2.from_angle(a * 2.4) * (a * 0.45)
				if _bos_mu(q, 8.6):
					bul = q
					genis = true
					break
			if bul == Vector2.INF:
				for a in 14:
					var q := c + Vector2.from_angle(a * 2.4) * (a * 0.45)
					if _bos_mu(q, 3.2):
						bul = q
						break
			if bul == Vector2.INF:
				continue
			c = bul
			var sec: Array = ["set_bostan_kosesi", "agac_kumesi", "set_bostan_kosesi"] if genis else ["meyve_agaci", "odun_yigini", "zeytin_agaci", "kulube_bag", "saman_yigini", "meyve_agaci", "el_arabasi", "zeytin_agaci"]
			tur = sec[rng.randi() % sec.size()]
			if not genis:
				tur = _yan_yana_yok(tur, c, sec)
			if tur == "agac_kumesi" and not _bos_mu(c, 9.0):
				tur = "set_bostan_kosesi"
			r = 9.0 if tur == "agac_kumesi" else (8.6 if tur == "set_bostan_kosesi" else 3.2)
		# damga toprak (kimliksiz yol hücresi: zeminde sıkışık toprak; çimen tarlası değil, "kullanılan alan")
		_toprak_disc(c, r)
		var yw := rng.randf() * TAU
		if tur.begins_with("set_"):
			yw = float(int(yw / (PI * 0.5))) * PI * 0.5      # dünya eksenine hizalı: ayak izi denetlenen karede kalsın
		oge.append({"tur": tur, "c": c, "yaw": yw, "tohum": rng.randi() % 9973, "yer": "hub_dolgu"})
		n += 1
	return n


## Dar yerin eşyası: 24 m içinde aynı yığın, 7 m içinde aynı ağaç konmaz (kuyular 6 m arayla dip dibeydi); hepsi varsa
## en uzakta kalanı
func _yan_yana_yok(tur: String, c: Vector2, sec: Array) -> String:
	var bas := sec.find(tur)
	var en := tur
	var en_d := -1.0
	for k in sec.size():
		var t := String(sec[(bas + k) % sec.size()])
		var d := INF
		for o: Dictionary in oge:
			if String(o["tur"]) == t:
				d = minf(d, (o["c"] as Vector2).distance_to(c))
		if d >= (7.0 if t.ends_with("_agaci") else 24.0):
			return t
		if d > en_d:
			en_d = d
			en = t
	return en


## G22b madde 3: iç mahallenin oyun alanı eksen hizalı (IstBaglama._rect_xf) ve hub_saray'ın taban dairesi: dönük
## dikdörtgenin (IC_RECT) çevresinde boş toprak üçgenleri. Alan tanımı DEĞİŞMEZ; IC_RECT'in 3 m dışındaki occ=3 hücreler
## dolar (yama, ağaç kümesi, kuyu); _saray_yolu'nun son parçası sokak ağzına uzatılır.
func _saray_dolgu(ar: Array, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var xi := xf.affine_inverse()
	var so := Vector2(SurHub.SARAY_OFS.x, SurHub.SARAY_OFS.z)
	var sc := _hl(xf, so)
	var kutu: Rect2 = (ar[2] as Rect2).grow(4.0)
	var ic := ByzCity.IC_RECT.grow(3.0)
	var T := _hl(xf, so + Vector2(ByzCity.BOLME_X + 9.0, -14.25))
	var agiz := _hl(xf, so + Vector2(ByzCity.BOLME_X + 1.5, -14.25))
	# _saray_yolu'nun T'ye en yakın noktası → T → sokak ağzı (oyun alanının taban hücrelerinden geçer: zorla)
	var P := Vector2.INF
	for st: Dictionary in streets:
		if String(st["ad"]) != "saray_yolu":
			continue
		for q: Vector2 in (st["pts"] as PackedVector2Array):
			if P == Vector2.INF or q.distance_to(T) < P.distance_to(T):
				P = q
	if P != Vector2.INF:
		_add_street(_densify(PackedVector2Array([P, T, agiz]), 3.0), YOL_W, "yol", "saray_agzi", true)
		dolgu["saray_agiz"] = [P, T, agiz]
	var lo := Vector2(minf(kutu.position.x, sc.x - DOLGU_R), minf(kutu.position.y, sc.y - DOLGU_R))
	var hi := Vector2(maxf(kutu.end.x, sc.x + DOLGU_R), maxf(kutu.end.y, sc.y + DOLGU_R))
	var hucre := PackedInt32Array()
	for j in range(maxi(0, int((lo.y - z0) / G)), mini(nz, int((hi.y - z0) / G) + 1)):
		for i in range(maxi(0, int((lo.x - x0) / G)), mini(nx, int((hi.x - x0) / G) + 1)):
			var k := j * nx + i
			if occ[k] != 3:
				continue
			var q := cell_c(i, j)
			if not (kutu.has_point(q) or q.distance_to(sc) <= DOLGU_R):
				continue
			if ic.has_point(_lh(xi, q) - so):
				continue
			occ[k] = 0
			hucre.append(k)
			_izin[k] = true
	dolgu["saray_hucre"] = hucre.size()
	var ey: PackedInt32Array = dolgu["ek_yok"]      # `as` kopya döndürür: ekleme asıl diziye ulaşmıyordu
	ey.append_array(hucre)
	dolgu["ek_yok"] = ey
	var lr := Rect2(-80.0, -86.0, 140.0, 146.0)
	dolgu["saray_yama"] = _dolgu_yamalari(xf, sc, lr, 14.0, 80.0, rng, so, ByzCity.IC_RECT)
	dolgu["saray_bostan"] = _dolgu_bostan(xf, sc, lr, 80.0, 26, rng, so, ByzCity.IC_RECT)
	dolgu["saray_kume"] = _dolgu_kumeler(xf, hucre, rng, so)
	for k in hucre:
		if occ[k] == 0:
			occ[k] = 3
	_izin.clear()


## Denetim için: iki dışbükey çokgen arasındaki en kısa uzaklık (iç içe ya da değiyorsa 0)
static func poly_gap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var ov := Geometry2D.intersect_polygons(a, b)
	for o: PackedVector2Array in ov:
		if absf(_area(o)) > 0.02:
			return 0.0
	var best := INF
	for i in a.size():
		for j in b.size():
			best = minf(best, a[i].distance_to(Geometry2D.get_closest_point_to_segment(a[i], b[j], b[(j + 1) % b.size()])))
			best = minf(best, b[j].distance_to(Geometry2D.get_closest_point_to_segment(b[j], a[i], a[(i + 1) % a.size()])))
	return best


## Denetim için: doku katmanının (IstMahalleDoku) tekil öğelerinin konumları (ISTBOS sayımı)
func oge_noktalari() -> Array:
	var out: Array = []
	for o: Dictionary in oge:
		out.append(o["c"])
	for a: Dictionary in avlu:
		out.append(a["c"])
	return out


## Denetim için: sokak orta çizgisinin üstündeki noktalar (yürüyüş sınaması)
func street_points(step := 6.0) -> Array:
	var out: Array = []
	for s: Dictionary in streets:
		var pl: PackedVector2Array = s["pts"]
		for i in pl.size() - 1:
			var n := maxi(1, int(pl[i].distance_to(pl[i + 1]) / step))
			for k in n:
				out.append(pl[i].lerp(pl[i + 1], float(k) / n))
	return out


## IstSehir v2 kurulurken (IstSehir.active) mahalle dokusunun ikinci katmanını bağla (sokak zemini, avlular, öğeler)
func katman_bagla() -> void:
	if IstSehir.v2 and IstSehir.active != null and is_instance_valid(IstSehir.active) and IstSehir.active.is_inside_tree():
		IstMahalleDoku.attach(IstSehir.active, self, IstSehir.active.gece)
