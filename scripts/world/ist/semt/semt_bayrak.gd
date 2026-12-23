extends RefCounted
## SEMT bayrakları (kanca-1a, yazan S1). class_name YOK:
##   const SemtBayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
##
## Üç ayrı bayrak, varsayılanların HEPSİ kapalı:
##   --semt=ad,ad | --semt=hepsi | --semt=0    yalnız GÖRÜNÜŞ (çarpışma, ev yeri, rastgele sıra değişmez)
##   --semt-arsa=1                             bugün boş duran yere yeni yapı (silinen=0 degisen=0)
##   --semt-yer=1                              var olan yerleşimi oynatan her şey (ana oturum onaylayana dek kapalı)
## Ad iki biçimde yazılır: semtin tam adı ("Mese çarşısı") ya da kısa adı (mese_carsisi). Türemiş ad ("Vlanga bostanı",
## "sur dibi (Deuteron)") kökünün bayrağına bakar. Deneme bayrakları da buradan okunur (ayasofya_v2): "hepsi" onları AÇMAZ.
##
## Adın kökü ve kısa adı bu dosyadadır, çünkü bayrak da profil de aynı çözümü kullanır.

const KLASOR := "res://scripts/world/ist/semt/"
const SURUM := "res://assets/ist3d/ortak/surum.json"

## Oyunda açık semtler (kısa ad → true). Ana oturum açar.
const ACIK := {}
const ARSA := false
const YER := false
## "hepsi"nin açmadığı deneme bayrakları (yalnız adıyla açılır)
const DENEME := ["ayasofya_v2"]

## Kökün arkasından gelen türeme ekleri → profildeki "alt" anahtarı
const EKLER := {" bostanları": "bostan", " bostanı": "bostan", " bağları": "bag", " bağı": "bag", " meyve bahçesi": "meyve",
	" harabeleri": "harabe", " manastırı": "manastir", " köy mahallesi": "koy", " mezarlığı": "mezarlik"}
## "önek (X)" biçimi → "alt" anahtarı
const ONEKLER := {"sur dibi (": "sur_dibi", "deniz suru dibi (": "deniz_dibi"}

static var _komut: Variant = null        # {"hepsi": bool, "hic": bool, "ad": {kısa: true}, "arsa": bool, "yer": bool}
static var _acik := {}                   # ad → bool
static var _imza: Variant = null


static func _oku() -> Dictionary:
	if _komut == null:
		var k := {"hepsi": false, "hic": false, "ad": {}, "arsa": ARSA, "yer": YER}
		for a: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
			if a.begins_with("--semt="):
				for b in a.trim_prefix("--semt=").split(",", false):
					match b:
						"0": k["hic"] = true
						"hepsi": k["hepsi"] = true
						_: k["ad"][kisa(b)] = true
			elif a.begins_with("--semt-arsa="):
				k["arsa"] = a.get_slice("=", 1) == "1"
			elif a.begins_with("--semt-yer="):
				k["yer"] = a.get_slice("=", 1) == "1"
		_komut = k
	return _komut


## Semtin görünüş bayrağı. Ad tam, kısa ya da türemiş olabilir.
static func acik(semt: String) -> bool:
	if _acik.has(semt):
		return _acik[semt]
	var k := _oku()
	var ks := kisa(kok(semt)[0])
	var v := false
	if not k["hic"]:
		v = (k["ad"] as Dictionary).has(ks) or bool(ACIK.get(ks, false)) or (k["hepsi"] and not ks in DENEME)
	_acik[semt] = v
	return v


static func arsa_acik() -> bool:
	return not _oku()["hic"] and bool(_oku()["arsa"])


static func yer_acik() -> bool:
	return not _oku()["hic"] and bool(_oku()["yer"])


## Herhangi bir semt bayrağı açık mı (kapalı oyunda bütün okuyucular buradan erken döner)
static func var_mi() -> bool:
	return not imza().is_empty()


## Önbellek imzasına girecek parçalar. Her şey kapalıyken BOŞ dizi (bugünkü önbellek geçerli kalır). Betik yolları düz
## "res://…" metnidir: IstSokak.onbellek_imza md5'ini, paketli oyunda oyunun sürümünü katar.
static func imza() -> Array:
	if _imza != null:
		return _imza
	var k := _oku()
	var acilan: Array = []
	if not k["hic"]:
		for a: String in k["ad"]:
			acilan.append(a)
		for a: String in ACIK:
			if ACIK[a] and not a in acilan:
				acilan.append(a)
		if k["hepsi"]:
			acilan.append("hepsi")
	acilan.sort()
	var o: Array = []
	if not acilan.is_empty() or arsa_acik() or yer_acik():
		o = ["semt=" + ",".join(PackedStringArray(acilan)), "arsa=%s yer=%s" % [arsa_acik(), yer_acik()], "kit=" + kit_surumu()]
		o.append(KLASOR + "semt_bayrak.gd")
		o.append(KLASOR + "semt_profil.gd")
		for d: String in dosyalar(["profil_", "yer_"]):
			o.append(KLASOR + d + ".gd")
	_imza = o
	return o


## Kitin sürümü: ortak_al'ın yazdığı surum.json'ın özeti ("" = kit yok). JSON pakete kaynak olarak girer (export_filter: all_resources).
static func kit_surumu() -> String:
	return FileAccess.get_file_as_string(SURUM).md5_text() if FileAccess.file_exists(SURUM) else ""


## Klasördeki betiklerin uzantısız adları, sıralı (paketli oyunda dosya adı .gd.remap ya da .gdc olur)
static func dosyalar(onekler: Array) -> Array:
	var o: Array = []
	for f in DirAccess.get_files_at(KLASOR):
		var ad := f.trim_suffix(".remap")
		if not (ad.ends_with(".gd") or ad.ends_with(".gdc")):
			continue
		ad = ad.get_basename()
		for p: String in onekler:
			if ad.begins_with(p) and not ad in o:
				o.append(ad)
	o.sort()
	return o


## "Mese çarşısı" → "mese_carsisi": küçük harf, Türkçe harfsiz, boşluk ve ayraç yerine tek alt çizgi
static func kisa(ad: String) -> String:
	var s := ad.replace("İ", "i").replace("I", "i").to_lower()
	for c: Array in [["ı", "i"], ["ğ", "g"], ["ü", "u"], ["ş", "s"], ["ö", "o"], ["ç", "c"], ["â", "a"], ["î", "i"], ["û", "u"]]:
		s = s.replace(c[0], c[1])
	var o := ""
	for i in s.length():
		var u := s.unicode_at(i)
		if (u >= 97 and u <= 122) or (u >= 48 and u <= 57):
			o += s[i]
		elif o != "" and not o.ends_with("_"):
			o += "_"
	return o.trim_suffix("_")


## Türemiş adın kökü: [kök ad, "alt" anahtarı]. "Vlanga bostanı" → ["Vlanga", "bostan"], "sur dibi (Aksaray (Bous))" →
## ["Aksaray (Bous)", "sur_dibi"]. Türememiş ad kendisi ve "" döner. Kendi satırı olan ad (Büyük Saray harabeleri) için
## semt_profil önce tam ada bakar; buradaki kök yalnız satır bulunmazsa kullanılır.
static func kok(ad: String) -> Array:
	if TAM.has(ad):
		return [ad, ""]
	for p: String in ONEKLER:
		if ad.begins_with(p) and ad.ends_with(")"):
			return [ad.substr(p.length(), ad.length() - p.length() - 1), ONEKLER[p]]
	for e: String in EKLER:
		if ad.ends_with(e) and ad.length() > e.length():
			return [ad.substr(0, ad.length() - e.length()), EKLER[e]]
	return [ad, ""]


## Türeme ekiyle biten ama kendisi semt olan adlar (kökü aranmaz)
const TAM := {"Büyük Saray harabeleri": true, "Altın Kapı bostanları": true, "Üsküdar bağları": true, "Kadıköy bağları": true, "Eyüp bağları": true, "Pera bağları": true}
