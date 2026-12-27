extends RefCounted
## DÖNEM PAKETİ (Kum Havuzu): bir dönemin adı, tarafları, renkleri, kadrosu, eşyası, askerlerinin işi kodda değil VERİDE durur.
## Kurulum:  const Donem := preload("res://scripts/kum/donem.gd")  ·  Donem.oku("1453")["taraflar"]  ·  Donem.kadro("1815")
## Yeni dönem: scripts/kum/donem/<ad>.json yaz (1453.json örnek); kod değişmez. Alanlar: ad {tr,en}, yil, zemin, hava, kadro [desen],
##   modeller [desen], birlikler [desen], taraflar {kimlik: {ad, renkler, dusman}}, roller {kimlik: {ad, taraf, model[], silah, is, dongu}}, hazir [palet girdisi],
##   oyuncu {"bas": "fes" | "", "kol": "tolga" | "nihat" | "hikmet"} (o dönemde oynayan kişinin başı ve kolu)
## Desen: "biz_*" gibi; "-" ile başlayan çıkarır. "genel" her döneme uyar.

const DIZIN := "res://scripts/kum/donem/"
const GENEL := "genel"

static var _bellek := {}
static var _liste: Array = []


## Paketli dönemler (dosya adları, sıralı)
static func liste() -> Array:
	if _liste.is_empty():
		var da := DirAccess.open(DIZIN)
		if da:
			for f: String in da.get_files():
				if f.ends_with(".json"):
					_liste.append(f.get_basename())
		_liste.sort()
	return _liste


static func var_mi(donem: String) -> bool:
	return liste().has(donem)


static func oku(donem: String) -> Dictionary:
	if _bellek.has(donem):
		return _bellek[donem]
	var d := {}
	var yol := DIZIN + donem + ".json"
	if FileAccess.file_exists(yol):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol))
		if v is Dictionary:
			d = v
		else:
			push_error("KUMREF donem=%s okunamadı" % donem)
			print("KUMREF donem=%s okunamadi" % donem)
	_bellek[donem] = d
	return d


## {tr, en} sözlüğünden oyunun dilindeki ad
static func ad_sec(a: Variant, yedek := "") -> String:
	if a is Dictionary:
		var dil := TranslationServer.get_locale().substr(0, 2)
		return String((a as Dictionary).get(dil, (a as Dictionary).get("tr", yedek)))
	return String(a) if a != null else yedek


static func ad(donem: String) -> String:
	return ad_sec(oku(donem).get("ad"), donem)


## Ad desen listesine uyuyor mu ("biz_*", "-biz_cocuk")
static func uyar(s: String, desenler: Array) -> bool:
	var ok := false
	for d: Variant in desenler:
		var ds := String(d)
		if ds.begins_with("-"):
			if s.match(ds.substr(1)):
				return false
		elif s.match(ds):
			ok = true
	return ok


## Adlardan bu döneme uyanlar (donem boşsa hepsi)
static func suz(adlar: Array, donem: String, alan: String) -> Array:
	if donem == "" or not var_mi(donem):
		return adlar
	var h: Variant = oku(donem).get(alan, [])
	var ds: Array = (h as Dictionary).keys() if h is Dictionary else h
	return adlar.filter(func(x: Variant) -> bool: return uyar(String(x), ds))


## Bir adın uyduğu dönemler; hiçbirine uymuyorsa [] (yalnız "tümü"nde görünür)
static func donemleri(ad_: String, alan: String) -> Array:
	return liste().filter(func(d: Variant) -> bool: return uyar(ad_, oku(String(d)).get(alan, [])))


## Bütün paketlerin tarafları / rolleri: {kimlik: veri (+"donem")}. Kimlikler paketler arasında tek olmalı
static func hepsi(alan: String) -> Dictionary:
	var out := {}
	for d: String in liste():
		var a: Dictionary = oku(d).get(alan, {})
		for k: String in a:
			var v: Dictionary = (a[k] as Dictionary).duplicate()
			v["donem"] = d
			out[k] = v
	return out


static func taraf(kimlik: String) -> Dictionary:
	return hepsi("taraflar").get(kimlik, {})


## Dönemin adlı konuşanları ("konusanlar": {"SPK_…": [aday modeller]}): kart yüzü ve gövde bu modelden gelir. Var olan ilk aday
## seçilir. Sahne ağaçtan çıkınca kendiliğinden boşalır:  Donem.konusanlar_ver(self, "1815")
static func konusanlar_ver(sahip: Node, donem: String) -> void:
	var e := load("res://scripts/npc/g_deri_esleme.gd") as GDScript
	var ek := {}
	var t: Dictionary = oku(donem).get("konusanlar", {})
	for spk: String in t:
		for m: Variant in t[spk]:
			if e.call("var_mi", String(m)):
				ek[spk] = String(m)
				break
	e.set("donem_ek", ek)
	sahip.tree_exiting.connect(func() -> void: e.set("donem_ek", {}), CONNECT_ONE_SHOT)
