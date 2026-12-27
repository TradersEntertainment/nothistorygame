extends RefCounted
## YER BÖLGELERİ: açık dünyada kim nereye girebilir (yalnız veri ve saf hesap; düğüm yok, sahne istemez).
## Kullanan: yer_kurali.gd. Arayüz (hepsi static):
##   v1() / v2() -> Array[Dictionary]      eski dünya (World1453) ve İstanbul v2 (IstGeo) çerçevesinde hazır bölgeler
##   yap(id, tur, ic, onc, ek := {})       yeni bölge: ic func(p: Vector3) -> bool (dünya çerçevesinde); ek: kutu, cikis, cadir, kural
##   bul(liste, p) -> Dictionary           noktayı içeren en öncelikli bölge ({} = kuralsız yer)
##   izin(bolge, kisi, gosterildi) -> {"kademe", "neden", "kagit"}
##     kisi: {"taraf": "O"|"B"|"", "kilik": "osmanli"|"fesli"|"bizans"|"sade", "kagit": [..], "gece": bool, "donem": "once"|"kusatma"|"fetih"}

const EskiKapi := preload("res://scripts/world/ist/eski_kapi.gd")

const SERBEST := 0     # dolaşır, kimse bakmaz (yalnız kötü davranış sayılır)
const GOZ := 1         # girebilir ama göz üstünde
const IZIN := 2        # kâğıt ister: durdurur, kâğıdı yoksa dışarı kadar eşlik eder
const YASAK := 3       # düşman yeri: görünce kovalar

## Kâğıtlar cepteki adlarıyla: "tezkire" Sultan'ın tuğralı kâğıdı (Bölüm 12), "guest_pass" Bizans misafir izni (Bölüm 6b).
## Satır: taraf -> [gündüz, gece]. "O" Osmanlı kayıtlarındaki Tolga, "B" Bizans tarafındaki, "" tarafsız (kuşatma sayfaları öncesi).
## kilik: sahibinin giysisi yasağı bir basamak yumuşatır (görünce kovalamazlar, yaklaşınca sorarlar). Otağda, sarayda ve
## kuşatılmış şehrin kapısında, surunda giysi yetmez.
const KURAL := {
	"kusatma": {
		"ordugah": {"sahip": "O", "O": [SERBEST, GOZ], "B": [YASAK, YASAK], "": [GOZ, IZIN], "kagit": ["tezkire"], "kilik": true},
		"otag": {"sahip": "O", "O": [IZIN, IZIN], "B": [YASAK, YASAK], "": [IZIN, IZIN], "kagit": ["tezkire"], "kilik": false},
		"sehir": {"sahip": "B", "O": [YASAK, YASAK], "B": [SERBEST, GOZ], "": [GOZ, IZIN], "kagit": ["guest_pass"], "kilik": true},
		"kapi": {"sahip": "B", "O": [YASAK, YASAK], "B": [GOZ, IZIN], "": [IZIN, IZIN], "kagit": ["guest_pass"], "kilik": false},
		"sur_onu": {"sahip": "B", "O": [YASAK, YASAK], "B": [GOZ, IZIN], "": [IZIN, YASAK], "kagit": [], "kilik": false},
		"saray": {"sahip": "B", "O": [YASAK, YASAK], "B": [IZIN, IZIN], "": [IZIN, IZIN], "kagit": ["guest_pass"], "kilik": false},
		"sur_ustu": {"sahip": "B", "O": [YASAK, YASAK], "B": [GOZ, IZIN], "": [IZIN, YASAK], "kagit": ["guest_pass"], "kilik": false},
		"galata": {"sahip": "G", "O": [GOZ, IZIN], "B": [GOZ, IZIN], "": [SERBEST, IZIN], "kagit": ["tezkire", "guest_pass"], "kilik": false},
		"halic_sehir": {"sahip": "B", "O": [YASAK, YASAK], "B": [GOZ, IZIN], "": [GOZ, IZIN], "kagit": ["guest_pass"], "kilik": true},
		"halic_osmanli": {"sahip": "O", "O": [SERBEST, GOZ], "B": [YASAK, YASAK], "": [GOZ, IZIN], "kagit": ["tezkire"], "kilik": true}},
	# Kuşatmadan önce (5 Nisan 1453'e dek): kapılar gündüz açık, gece kapalı; ordugâh henüz kurulmadı
	"once": {
		"sehir": {"sahip": "B", "O": [GOZ, IZIN], "B": [SERBEST, SERBEST], "": [SERBEST, GOZ], "kagit": ["guest_pass"], "kilik": true},
		"kapi": {"sahip": "B", "O": [IZIN, YASAK], "B": [SERBEST, IZIN], "": [GOZ, IZIN], "kagit": ["guest_pass"], "kilik": false},
		"saray": {"sahip": "B", "O": [IZIN, YASAK], "B": [IZIN, IZIN], "": [IZIN, IZIN], "kagit": ["guest_pass"], "kilik": false},
		"sur_ustu": {"sahip": "B", "O": [YASAK, YASAK], "B": [GOZ, IZIN], "": [IZIN, IZIN], "kagit": ["guest_pass"], "kilik": false},
		"galata": {"sahip": "G", "O": [SERBEST, IZIN], "B": [SERBEST, IZIN], "": [SERBEST, IZIN], "kagit": ["guest_pass"], "kilik": false},
		"halic_sehir": {"sahip": "B", "O": [GOZ, IZIN], "B": [SERBEST, GOZ], "": [SERBEST, GOZ], "kagit": ["guest_pass"], "kilik": true}},
	# Fetihten sonra (29 Mayıs 1453'ten): şehir Osmanlı'nın; sur, kapı ve saray yeniçeri nöbetinde
	"fetih": {
		"ordugah": {"sahip": "O", "O": [SERBEST, SERBEST], "B": [IZIN, IZIN], "": [GOZ, IZIN], "kagit": ["tezkire"], "kilik": true},
		"otag": {"sahip": "O", "O": [IZIN, IZIN], "B": [IZIN, IZIN], "": [IZIN, IZIN], "kagit": ["tezkire"], "kilik": false},
		"sehir": {"sahip": "O", "O": [SERBEST, GOZ], "B": [GOZ, IZIN], "": [SERBEST, GOZ], "kagit": ["tezkire"], "kilik": true},
		"kapi": {"sahip": "O", "O": [GOZ, GOZ], "B": [IZIN, IZIN], "": [GOZ, IZIN], "kagit": ["tezkire"], "kilik": true},
		"saray": {"sahip": "O", "O": [IZIN, IZIN], "B": [IZIN, IZIN], "": [IZIN, IZIN], "kagit": ["tezkire"], "kilik": false},
		"sur_ustu": {"sahip": "O", "O": [GOZ, IZIN], "B": [IZIN, IZIN], "": [IZIN, IZIN], "kagit": ["tezkire"], "kilik": false},
		"galata": {"sahip": "G", "O": [GOZ, IZIN], "B": [GOZ, IZIN], "": [SERBEST, IZIN], "kagit": ["tezkire"], "kilik": false},
		"halic_sehir": {"sahip": "O", "O": [SERBEST, GOZ], "B": [GOZ, IZIN], "": [SERBEST, GOZ], "kagit": ["tezkire"], "kilik": true},
		"halic_osmanli": {"sahip": "O", "O": [SERBEST, SERBEST], "B": [GOZ, IZIN], "": [SERBEST, GOZ], "kagit": ["tezkire"], "kilik": true}}}

const ONCELIK := {"otag": 90, "saray": 80, "kapi": 70, "sur_onu": 65, "sur_ustu": 60, "halic_sehir": 40, "halic_osmanli": 40, "galata": 30,
	"ordugah": 20, "sehir": 10}


static func yap(id: String, tur: String, ic: Callable, onc := -1, ek := {}) -> Dictionary:
	var b := {"id": id, "tur": tur, "ic": ic, "onc": onc if onc >= 0 else int(ONCELIK.get(tur, 50))}
	b.merge(ek, true)
	return b


static func daire(m: Vector2, r: float) -> Callable:
	return func(p: Vector3) -> bool: return Vector2(p.x, p.z).distance_squared_to(m) < r * r


static func daire_kutu(m: Vector2, r: float) -> Rect2:
	return Rect2(m.x - r, m.y - r, r * 2.0, r * 2.0)


## Noktayı içeren en öncelikli bölge. Kutusu olanın önce kutusuna bakılır (ucuz eleme).
static func bul(liste: Array, p: Vector3) -> Dictionary:
	var en := {}
	var o := -1
	var q := Vector2(p.x, p.z)
	for b: Dictionary in liste:
		if int(b["onc"]) <= o or (b.has("kutu") and not (b["kutu"] as Rect2).has_point(q)):
			continue
		if (b["ic"] as Callable).call(p):
			en = b
			o = int(b["onc"])
	return en


## Bölgenin o dönemdeki kural satırı. Bölgenin kendi "kural"ı varsa (bölümün özel yeri) o geçer; {} = kural yok.
static func satir(bolge: Dictionary, donem := "kusatma") -> Dictionary:
	if bolge.is_empty():
		return {}
	if bolge.has("kural"):
		return bolge["kural"]
	return (KURAL.get(donem, KURAL["kusatma"]) as Dictionary).get(String(bolge["tur"]), {})


static func izin(bolge: Dictionary, kisi: Dictionary, gosterildi := false) -> Dictionary:
	var s := satir(bolge, String(kisi.get("donem", "kusatma")))
	if s.is_empty():
		return {"kademe": SERBEST, "neden": "", "kagit": ""}
	var gece := bool(kisi.get("gece", false))
	var ts: Array = s.get(String(kisi.get("taraf", "")), s.get("", [GOZ, IZIN]))
	var k: int = ts[1 if gece else 0]
	var neden := "gece" if gece and int(ts[1]) > int(ts[0]) else ("yasak" if k == YASAK else ("izin" if k == IZIN else ""))
	var kagit := ""
	for x: String in s.get("kagit", []):
		if x in (kisi.get("kagit", []) as Array):
			kagit = x
			break
	# Giysi: sahibinin giysisi yasağı yumuşatır; düşmanınki (şehirde kaftan, külah) serbest yerde bile göz çeker
	var sahip := String(s.get("sahip", ""))
	var kilik := String(kisi.get("kilik", "sade"))
	var uyan := (sahip == "O" and kilik in ["osmanli", "fesli"]) or (sahip == "B" and kilik == "bizans")
	if k == YASAK and uyan and bool(s.get("kilik", false)):
		k = IZIN
		neden = "kilik"
	elif k == SERBEST and String(kisi.get("donem", "")) == "kusatma" and ((sahip == "B" and kilik in ["osmanli", "fesli"]) or (sahip == "O" and kilik == "bizans")):
		k = GOZ
		neden = "kilik"
	# Kâğıt: gösterilince o ziyarette serbesttir; gösterilmeden önce de düşman sayılmaz (önce sorulur)
	if kagit != "":
		if gosterildi:
			k = SERBEST
			neden = ""
		elif k == YASAK:
			k = IZIN
			neden = "izin"
	return {"kademe": k, "neden": neden, "kagit": kagit}


# ---------------------------------------------------------------- eski dünya (World1453 koordinatları)

static func v1() -> Array:
	var o: Array = []
	var ot := World1453.to_world("camp", CampDay.OTAG_POS)
	var om := Vector2(ot.x, ot.z)
	o.append(yap("otag", "otag", daire(om, 30.0), -1, {"kutu": daire_kutu(om, 30.0)}))
	# Ordugâh: hendeğin 28 m önünden ovanın içine (iki ordu arasındaki şerit kuralsızdır: orası savaş alanı)
	o.append(yap("ordugah", "ordugah", func(p: Vector3) -> bool: return p.z > 44.0 and not World1453.is_water(p.x, p.z), -1,
		{"kutu": Rect2(-600.0, 44.0, 1300.0, 620.0)}))
	# Kara kapısı: açıkken iki yanı da kapının yeridir; kuşatmada kapalı ve örülüyken dışı sur önüdür (bekçi dışarıda durmaz)
	for i in World1453.LAND_GATES.size():
		var gx: float = World1453.LAND_GATES[i]
		var kad: String = EskiKapi.AD[i]
		o.append(yap("kapi_kara_%d" % i, "kapi", func(p: Vector3) -> bool:
			return absf(p.x - gx) < 9.0 and p.z > -14.0 and p.z < (34.0 if EskiKapi.acik_kurulsun(kad) else 16.7), -1,
			{"kutu": Rect2(gx - 9.0, -14.0, 18.0, 48.0)}))
	# Sur önü (yalnız kuşatmada): dış surun dibinden hendeğin birkaç adım ötesine. Uyarı da ok da surun üstünden gelir (sur_onu.gd);
	# hendeğe inene yandaki kuleden atılır (önündeki korkuluk dibi kapatır)
	o.append(yap("sur_onu", "sur_onu", func(p: Vector3) -> bool: return EskiKapi.kusatma and p.y < 6.0 and p.z > 16.7 and p.z < 43.0, -1,
		{"kutu": Rect2(World1453.WALL_N_X, 16.7, 700.0 - World1453.WALL_N_X, 26.3), "uzaktan": true,
			"gozcu": func(p: Vector3) -> Vector3: return Vector3(p.x, 10.0, 19.0) if p.y > -1.5 else Vector3(p.x + 14.0, 12.5, 21.0)}))
	# İki sur arası (peribolos) savunanın yeridir: kuşatmada şehrin kuralı geçer
	o.append(yap("peribolos", "sehir", func(p: Vector3) -> bool: return p.y > -1.5 and p.y < 6.0, -1,
		{"kutu": Rect2(World1453.WALL_N_X, -6.0, 700.0 - World1453.WALL_N_X, 22.7)}))
	for i in World1453.HORN_GATE_Z.size():
		var hm := Vector2(World1453.HORN_S_X, float(World1453.HORN_GATE_Z[i]))
		o.append(yap("kapi_halic_%d" % i, "kapi", daire(hm, 11.0), -1, {"kutu": daire_kutu(hm, 11.0)}))
	# Sur üstü: kara surunun yürüyüş yolları (dış sur 8 m, iç sur 12 m) ve Haliç suru
	o.append(yap("sur_kara", "sur_ustu", func(p: Vector3) -> bool: return p.y > 6.0 and p.z > -6.0 and p.z < 18.0, -1,
		{"kutu": Rect2(World1453.WALL_N_X, -6.0, 1290.0, 24.0)}))
	o.append(yap("sur_halic", "sur_ustu", func(p: Vector3) -> bool: return p.y > 5.0 + maxf(0.0, World1453.surface_h(p.x, p.z)), -1,
		{"kutu": Rect2(World1453.HORN_S_X - 6.0, World1453.SHORE_END_Z, 12.0, World1453.HORN_IN_Z - World1453.SHORE_END_Z)}))
	var sp: Vector3 = World1453.LANDMARKS["blachernae_palace"]
	o.append(yap("saray", "saray", daire(Vector2(sp.x, sp.z), 40.0), -1, {"kutu": daire_kutu(Vector2(sp.x, sp.z), 40.0)}))
	o.append(yap("halic_sehir", "halic_sehir", func(p: Vector3) -> bool: return p.y < 5.0, -1,
		{"kutu": Rect2(World1453.HORN_S_X - 16.0, World1453.SHORE_END_Z, 24.0, World1453.HORN_IN_Z - World1453.SHORE_END_Z)}))
	o.append(yap("halic_osmanli", "halic_osmanli", func(p: Vector3) -> bool:
		var kx := World1453.horn_n_x(p.z)
		return p.x > kx - 46.0 and p.x < kx + 6.0, -1, {"kutu": Rect2(-1000.0, -1180.0, 260.0, 1240.0)}))
	# Galata surlarının içi (kaba dikdörtgen: rıhtımdan kulenin arkasına)
	o.append(yap("galata", "galata", func(_p: Vector3) -> bool: return true, -1, {"kutu": Rect2(-1185.0, -1470.0, 275.0, 285.0)}))
	o.append(yap("sehir", "sehir", func(p: Vector3) -> bool: return p.y > -1.5 and World1453.in_city(p.x, p.z), -1,
		{"kutu": Rect2(World1453.HORN_S_X, World1453.TIP.z, 1400.0, -World1453.TIP.z)}))
	return o


# ---------------------------------------------------------------- İstanbul v2 (IstGeo koordinatları)

static func _kutu_of(c: PackedVector2Array, pay := 0.0) -> Rect2:
	var r := Rect2(c[0], Vector2.ZERO)
	for q in c:
		r = r.expand(q)
	return r.grow(pay)


static var _v2: Array = []


static func v2() -> Array:
	if not _v2.is_empty():
		return _v2
	var o: Array = []
	var kara := IstGeo.yol("kara_suru")
	var halic := IstGeo.yol("halic_suru")
	var cadir: Variant = null
	var otag := Vector2(INF, INF)
	var kizak: Array[Vector2] = []
	var ord: GDScript = load("res://scripts/world/ist/ordugah.gd")
	for it: Dictionary in ord.call("plan"):
		var q: Vector2 = it["pos"]
		match String(it["kind"]):
			"otag":
				otag = q
			"esir":
				cadir = Vector3(q.x, IstGeo.h(q.x, q.y), q.y)
			"kizak", "diplokionion":
				kizak.append(q)
	if otag.x != INF:
		o.append(yap("otag", "otag", daire(otag, 34.0), -1, {"kutu": daire_kutu(otag, 34.0), "cadir": cadir}))
	# Ordugâh: sur dışında, hendekten 45–460 m
	var ok := _kutu_of(kara, 460.0)
	o.append(yap("ordugah", "ordugah", func(p: Vector3) -> bool:
		if IstGeo.sehir_ici(p.x, p.z) or IstGeo.su(p.x, p.z):
			return false
		var u := IstGeo.cizgi_uzak(Vector2(p.x, p.z), kara)
		return u > 45.0 and u < 460.0, -1, {"kutu": ok, "cadir": cadir}))
	for y: Dictionary in IstGeo.yerler():
		var w: Vector3 = y["w"]
		var m := Vector2(w.x, w.z)
		match String(y["tur"]):
			"kapi":
				o.append(yap("kapi_%d" % int(y["satir"]), "kapi", daire(m, 13.0), -1, {"kutu": daire_kutu(m, 13.0), "ad": y["ad"]}))
			"saray":
				# 1453'te İmparator Blakherna'da oturur; Büyük Saray ve Bukoleon harabedir (kuralsız)
				if String(y["ad"]).begins_with("Blakhernai") or String(y["ad"]).begins_with("Tekfur"):
					var r := 52.0 if String(y["ad"]).begins_with("Blakhernai") else 22.0
					o.append(yap("saray_%d" % int(y["satir"]), "saray", daire(m, r), -1, {"kutu": daire_kutu(m, r), "ad": y["ad"]}))
	for s: Array in [["sur_kara", kara], ["sur_halic", halic], ["sur_blakherna", IstGeo.yol("blakherna_suru")]]:
		var c: PackedVector2Array = s[1]
		o.append(yap(s[0], "sur_ustu", func(p: Vector3) -> bool:
			return p.y > IstGeo.h(p.x, p.z) + 4.5 and IstGeo.cizgi_uzak(Vector2(p.x, p.z), c) < 13.0, -1, {"kutu": _kutu_of(c, 13.0)}))
	o.append(yap("halic_sehir", "halic_sehir", func(p: Vector3) -> bool:
		return not IstGeo.sehir_ici(p.x, p.z) and IstGeo.cizgi_uzak(Vector2(p.x, p.z), halic) < 22.0, -1, {"kutu": _kutu_of(halic, 22.0)}))
	if not kizak.is_empty():
		var kk := Rect2(kizak[0], Vector2.ZERO)
		for q in kizak:
			kk = kk.expand(q)
		o.append(yap("halic_osmanli", "halic_osmanli", func(p: Vector3) -> bool:
			for q in kizak:
				if Vector2(p.x, p.z).distance_squared_to(q) < 2500.0:
					return true
			return false, -1, {"kutu": kk.grow(50.0)}))
	o.append(yap("galata", "galata", func(p: Vector3) -> bool: return IstGeo.galata_ici(p.x, p.z), -1, {"kutu": _kutu_of(IstGeo.kiyi("galata"))}))
	o.append(yap("sehir", "sehir", func(p: Vector3) -> bool: return IstGeo.sehir_ici(p.x, p.z), -1, {"kutu": _kutu_of(IstGeo.kiyi("yarimada"))}))
	_v2 = o
	return o
