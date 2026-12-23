extends RefCounted
## SEMT profili okuyucusu (kanca-1a, yazan S1). Satırları profil_s1 / s2a / s2b / s3.gd taşır; her kol kendi dosyasını yazar.
##   const SemtProfil := preload("res://scripts/world/ist/semt/semt_profil.gd")
##   var p := SemtProfil.al(ad, tur)      # {} = satır yok ya da semt kapalı: bugünkü görünüş kalır
##
## Satır alanları (hepsi isteğe bağlı): duvar {tas_tugla, badana, siva, ahsap, moloz} · ton [renk] · cati_ton [renk] ·
## zemin {plak, kirik_plak, doseme, toprak, camur, basamak} · agac [ad] · esya {ad: ağırlık} · meydan [küme] ·
## kilise {hac, tek, yikik, sapel} · kir 0–1 · is 0–1 · kandil 0–1 · kisi {tip: ağırlık}
## Yalnız --semt-yer ile okunan: yogunluk, kat, tip, yama (bayrak kapalıyken al() bunları düşürür).
## Üst üste binen iki alan: "tur": {"liman": {…}} (mahalle türüne göre) ve "alt": {"bostan": {…}} (türemiş ada göre;
## anahtarlar semt_bayrak.gd EKLER ve ONEKLER). Sıra: satır ← tur ← (deniz suru dibinde ortak satır) ← alt; sonraki
## öncekinin alanını bütünüyle değiştirir.

const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const DOSYALAR := [
	preload("res://scripts/world/ist/semt/profil_s1.gd"),
	preload("res://scripts/world/ist/semt/profil_s1a.gd"), preload("res://scripts/world/ist/semt/profil_s1b.gd"),
	preload("res://scripts/world/ist/semt/profil_s1c.gd"), preload("res://scripts/world/ist/semt/profil_s1d.gd"),
	preload("res://scripts/world/ist/semt/profil_s2a.gd"),
	preload("res://scripts/world/ist/semt/profil_s2b.gd"), preload("res://scripts/world/ist/semt/profil_s3.gd")]
## Kendi satırı yazılana dek komşusunun satırını alan adlar
const ES_AD := {"Milion ve Khalke": "Augustaion", "Hodegon ve Ahırkapı": "Arkadianai", "Sophianai": "Hormisdas", "Myrelaion": "Vlanga",
	"Arkadius Forumu": "Xerolophos", "Peribleptos": "Psamathia", "Aspar çevresi": "Aspar sarnıcı (bostan)"}
## Deniz suru dibinde her semtin üstüne gelen ortak satır (kara surunun gülle ve gabyonu denizde durmaz)
const DENIZ_DIBI := "deniz suru dibi"
const DENIZ_ALANLARI := ["esya", "zemin", "kisi", "meydan"]
const YER_ALANLARI := ["yogunluk", "kat", "tip", "yama"]

static var _satir := {}              # ad → satır
static var _hazir := false
static var _onbellek := {}           # "ad|tur" → sonuç
static var _adsiz := {}
static var _kilit := Mutex.new()     # yaşam ve zemin üreticileri iş parçacığından okur


static func satirlar() -> Dictionary:
	if not _hazir:
		var d := {}
		for s in DOSYALAR:
			for ad: String in s.P:
				if d.has(ad):
					push_error("SEMT CIFT SATIR " + ad)
				d[ad] = s.P[ad]
		_satir = d
		_hazir = true
	return _satir


## Adın satırı, bayrağa bakmadan: {"kok": semt adı, "alt": türeme anahtarı, "satir": Dictionary} ya da {}
static func ham(ad: String) -> Dictionary:
	var s := satirlar()
	if s.has(ad):
		return {"kok": ad, "alt": "", "satir": s[ad]}
	var k := Bayrak.kok(ad)
	for b: String in [k[0], ES_AD.get(k[0], "")]:
		if b != "" and s.has(b):
			return {"kok": b, "alt": k[1], "satir": s[b]}
	return {}


static func al(ad: String, tur := "") -> Dictionary:
	if ad == "" or not Bayrak.var_mi():
		return {}
	_kilit.lock()
	var o := _al(ad, tur)
	_kilit.unlock()
	return o


## Dünya noktasının profili (8 m'lik karede bir kez sorulur: zemin 300 bin hücre okur). Her şey kapalıyken {} ve bedava.
const YER_KARE := 8.0
static var _yer := {}

static func yerde(x: float, z: float) -> Dictionary:
	if not Bayrak.var_mi():
		return {}
	var k := Vector2i(floori(x / YER_KARE), floori(z / YER_KARE))
	_kilit.lock()
	if not _yer.has(k):
		var m := IstGeo.mahalle((k.x + 0.5) * YER_KARE, (k.y + 0.5) * YER_KARE)
		_yer[k] = _al(String(m["ad"]), String(m["tur"]))
	var o: Dictionary = _yer[k]
	_kilit.unlock()
	return o


## Alanın ağırlıklı çekilişi, yere bağlı (RNG'ye dokunmaz): "" = satırda bu alan yok, eski seçim kalır.
## gecerli verilirse tablodaki tanınmayan adlar düşer (henüz gelmemiş parça sessizce atlanır).
static func yerden_sec(alan: String, x: float, z: float, tuz := 0, gecerli := Callable()) -> String:
	var t: Variant = yerde(x, z).get(alan)
	if t is Array:                                   # düz ad listesi: her ad bir ağırlık (yinelenen ad ağır basar)
		var d := {}
		for a in t:
			d[a] = float(d.get(a, 0.0)) + 1.0
		t = d
	if not t is Dictionary or (t as Dictionary).is_empty():
		return ""
	if gecerli.is_valid():
		var d := {}
		for a in t:
			if gecerli.call(String(a)):
				d[a] = t[a]
		t = d
	return cek(t, yer_tohum(x, z, tuz))


static func _al(ad: String, tur: String) -> Dictionary:
	var a := ad + "|" + tur
	if _onbellek.has(a):
		return _onbellek[a]
	var o := {}
	var h := ham(ad)
	if h.is_empty():
		if not _adsiz.has(ad) and ad != "deniz":
			_adsiz[ad] = true
			print("SEMT ADSIZ ", ad)
	elif Bayrak.acik(h["kok"]):
		o = (h["satir"] as Dictionary).duplicate()
		for kat: Array in [["tur", tur], ["alt", h["alt"]]]:
			if kat[0] == "alt" and kat[1] == "deniz_dibi":
				var od: Dictionary = satirlar().get(DENIZ_DIBI, {})
				for f: String in DENIZ_ALANLARI:
					if od.has(f):
						o[f] = od[f]
			var ust: Dictionary = (h["satir"].get(kat[0], {}) as Dictionary).get(kat[1], {})
			o.erase(kat[0])
			o.merge(ust, true)
		if not Bayrak.yer_acik():
			for y: String in YER_ALANLARI:
				o.erase(y)
	o.make_read_only()
	_onbellek[a] = o
	return o


## Ağırlıklı çekiliş: tablo {ad: ağırlık}, r 0–1. Boş tabloda "" döner. Çağıran KENDİ tohumunu verir (ortak RNG'ye dokunulmaz).
static func cek(tablo: Dictionary, r: float) -> String:
	var t := 0.0
	for k in tablo:
		t += maxf(0.0, float(tablo[k]))
	if t <= 0.0:
		return ""
	var x := clampf(r, 0.0, 0.999999) * t
	for k in tablo:
		x -= maxf(0.0, float(tablo[k]))
		if x < 0.0:
			return String(k)
	return String(tablo.keys()[-1])


## Yerden kararlı 0–1 (cm'ye yuvarlanmış konum + tuz): aynı ev her açılışta aynı tonu alır, hiçbir RNG sırası değişmez
static func yer_tohum(x: float, z: float, tuz := 0) -> float:
	return float(hash(Vector3i(roundi(x * 100.0), roundi(z * 100.0), tuz)) & 0xffffff) / 16777216.0
