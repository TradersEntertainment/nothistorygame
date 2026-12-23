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
## anahtarlar semt_bayrak.gd EKLER ve ONEKLER). Sıra: satır ← tur ← alt; sonraki öncekinin alanını bütünüyle değiştirir.

const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const DOSYALAR := [
	preload("res://scripts/world/ist/semt/profil_s1.gd"), preload("res://scripts/world/ist/semt/profil_s2a.gd"),
	preload("res://scripts/world/ist/semt/profil_s2b.gd"), preload("res://scripts/world/ist/semt/profil_s3.gd")]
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
	if k[1] != "" and s.has(k[0]):
		return {"kok": k[0], "alt": k[1], "satir": s[k[0]]}
	return {}


static func al(ad: String, tur := "") -> Dictionary:
	if ad == "" or not Bayrak.var_mi():
		return {}
	_kilit.lock()
	var o := _al(ad, tur)
	_kilit.unlock()
	return o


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
