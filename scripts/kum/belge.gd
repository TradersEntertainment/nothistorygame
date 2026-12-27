class_name KumBelge
extends RefCounted
## KUM HAVUZU D1: ".kum" v1 belgesi (okuma, yazma, doğrulama). Biçim yalnız JSON türleri; str_to_var/var_to_str YOK.
##
##   {"surum": 1, "set": "ova",
##    "varliklar": [{"kimlik": "v0001", "kayit": "cadir", "konum": [x, y, z], "yaw": 0.000, "olcek": 1.000, "tohum": 123,
##                   "ayar": {}}],
##    "noktalar": [{"ad": "baslangic", "tur": "baslangic", "konum": [x, y, z], "yaw": 0.000}],
##    "tetikler": [{"ad": "kapi_onu", "konum": [x, y, z], "boyut": [x, y, z], "yaw": 0.000}],
##    "goc": {"eski_kayit": "yeni_kayit"}}
##
## İsteğe bağlı alanlar (yalnız doluysa yazılır; eski belgeler bayt bayt aynı kalır):
##   belge: "donem": "1453" (scripts/kum/donem), "zemin": {tur, yukseklik, tohum, siklik, yore} (KumArazi), "hava": {saat, hava, sis} (KumHava)
##   varlık: "ad": senaryonun ve öteki varlıkların andığı ad; "uc": [x, y, z] çizgi varlığın öteki ucu (sur, siper, hendek)
## konum.y ZEMİNİN ÜSTÜNDEKİ yüksekliktir (0 = yere basar): arazi değişince hiçbir şey havada ya da gömük kalmaz.
##     "zemin" adlı da olur: "zemin": "camur_1815" · "ufuk": "waterloo" (adlar: scripts/kum/veri/zeminler.json, kuran: zemin_parca.gd)
## "set": sahnenin temeli (scripts/kum/veri/setler.json: ova, tepe, kiyi, vadi, bos…); "zemin" ve "hava" onu ezer.
##
## Bayt kararlılığı: metin elle yazılır (JSON.stringify'a güvenilmez). Anahtar sırası yukarıdaki gibi sabit; "ayar" ve
## "goc" anahtarları alfabetik. Sayılar mm'ye yuvarlanır ("%.3f", -0.000 → 0.000); surum ve tohum tamsayı. yaw DERECE.
## Belge okunurken de yuvarlanır: bellekteki değer = yazılacak değer (editör yuvarlanmış değeri tutar).
## Bilinmeyen kayıt sessizce atlanmaz: "KUMBELGE hata ..." satırı basılır, hatalar'a yazılır, varlık belgede KALIR
## (yazınca kaybolmaz); KumSahne onu kurmaz ve raporlar. goc (belgenin) ve KumKatalog.GOC okurken uygulanır.
##
## Arayüz: KumBelge.new(); KumBelge.oku(yol) / KumBelge.coz(metin) -> KumBelge (hata: hatalar dolu);
##         belge.metin() -> String; belge.yaz(yol) -> Error; belge.dogrula() -> Array (hata satırları);
##         belge.varlik_ekle(kayit, konum, yaw, olcek, tohum, ayar) -> String (yeni kimlik); belge.yeni_kimlik().

const SURUM := 1

var surum := SURUM
var set_ad := "ova"
var varliklar: Array = []      # [{kimlik, kayit, konum: Vector3, yaw, olcek, tohum, ayar}]
var noktalar: Array = []       # [{ad, tur, konum: Vector3, yaw}]
var tetikler: Array = []       # [{ad, konum: Vector3, boyut: Vector3, yaw}]
var goc := {}
var donem := ""
var zemin := {}
var hava := {}
var ufuk := ""                 # zeminler.json "ufuk" adı ("waterloo"); boşsa ufukta bir şey yok
var hatalar: Array = []

const NOKTA_TURLERI := ["baslangic", "konusmaci", "bakis", "dogma"]


# --- Okuma ------------------------------------------------------------------------------------------------------------

static func oku(yol: String) -> KumBelge:
	var f := FileAccess.open(yol, FileAccess.READ)
	if f == null:
		var b := KumBelge.new()
		b._hata("dosya açılamadı: %s" % yol)
		return b
	return coz(f.get_as_text())


static func coz(metin: String) -> KumBelge:
	var b := KumBelge.new()
	var j := JSON.new()
	if j.parse(metin) != OK:
		b._hata("JSON ayrıştırılamadı (satır %d): %s" % [j.get_error_line(), j.get_error_message()])
		return b
	var d: Variant = j.data
	if not (d is Dictionary):
		b._hata("kök nesne değil")
		return b
	var kd := d as Dictionary
	b.surum = int(kd.get("surum", 0))
	if b.surum != SURUM:
		b._hata("desteklenmeyen sürüm %d" % b.surum)
	b.set_ad = String(kd.get("set", "ova"))
	b.donem = String(kd.get("donem", ""))
	for alan: String in ["zemin", "hava"]:
		var z: Variant = kd.get(alan, {})
		if z is String and alan == "zemin":        # yalnız adı: "zemin": "camur_1815"
			z = {"tur": z}
		if z is Dictionary:
			b.set(alan, _ayar_yuv(z))
		else:
			b._hata("%s nesne değil" % alan)
	b.ufuk = String(kd.get("ufuk", ""))
	var g: Variant = kd.get("goc", {})
	if g is Dictionary:
		for k: Variant in (g as Dictionary).keys():
			b.goc[String(k)] = String((g as Dictionary)[k])
	else:
		b._hata("goc nesne değil")
	for v: Variant in _dizi(kd, "varliklar", b):
		if not (v is Dictionary):
			b._hata("varlık nesne değil")
			continue
		var vd := v as Dictionary
		var kayit := b._goc_uygula(String(vd.get("kayit", "")))
		var ayar: Variant = vd.get("ayar", {})
		b.varliklar.append({"kimlik": String(vd.get("kimlik", "")), "kayit": kayit, "konum": _v3(vd.get("konum"), b, "konum"),
			"yaw": _yuv(float(vd.get("yaw", 0.0))), "olcek": _yuv(float(vd.get("olcek", 1.0))), "tohum": int(vd.get("tohum", 0)),
			"ayar": _ayar_yuv(ayar if ayar is Dictionary else {})})
		if String(vd.get("ad", "")) != "":
			(b.varliklar.back() as Dictionary)["ad"] = String(vd["ad"])
		if vd.has("uc"):
			(b.varliklar.back() as Dictionary)["uc"] = _v3(vd.get("uc"), b, "uc")
	for v: Variant in _dizi(kd, "noktalar", b):
		if v is Dictionary:
			var vd := v as Dictionary
			b.noktalar.append({"ad": String(vd.get("ad", "")), "tur": String(vd.get("tur", "baslangic")),
				"konum": _v3(vd.get("konum"), b, "konum"), "yaw": _yuv(float(vd.get("yaw", 0.0)))})
	for v: Variant in _dizi(kd, "tetikler", b):
		if v is Dictionary:
			var vd := v as Dictionary
			b.tetikler.append({"ad": String(vd.get("ad", "")), "konum": _v3(vd.get("konum"), b, "konum"),
				"boyut": _v3(vd.get("boyut"), b, "boyut"), "yaw": _yuv(float(vd.get("yaw", 0.0)))})
	for h: String in b.dogrula():
		b._hata(h)
	return b


static func _dizi(kd: Dictionary, ad: String, b: KumBelge) -> Array:
	var v: Variant = kd.get(ad, [])
	if v is Array:
		return v
	b._hata("%s dizi değil" % ad)
	return []


static func _v3(v: Variant, b: KumBelge, ad: String) -> Vector3:
	if v is Array and (v as Array).size() == 3:
		var a := v as Array
		return Vector3(_yuv(float(a[0])), _yuv(float(a[1])), _yuv(float(a[2])))
	b._hata("%s üç sayı değil" % ad)
	return Vector3.ZERO


func _goc_uygula(k: String) -> String:
	for i in 8:
		if goc.has(k):
			k = String(goc[k])
		elif KumKatalog.GOC.has(k):
			k = String(KumKatalog.GOC[k])
		else:
			break
	return k


func _hata(s: String) -> void:
	hatalar.append(s)
	push_error("KumBelge: " + s)
	print("KUMBELGE hata ", s)


## Doğrulama: bilinmeyen kayıt, yinelenen kimlik/ad, sayı dışı değer, boş ad, geçersiz nokta türü
func dogrula() -> Array:
	var out: Array = []
	var kim := {}
	for v: Dictionary in varliklar:
		var k := String(v["kimlik"])
		if k == "" or kim.has(k):
			out.append("varlık kimliği boş ya da yinelenmiş: '%s'" % k)
		kim[k] = true
		if not KumKatalog.var_mi(String(v["kayit"])):
			out.append("bilinmeyen kayit=%s kimlik=%s" % [v["kayit"], k])
		if not (v["konum"] as Vector3).is_finite() or float(v["olcek"]) <= 0.0:
			out.append("varlık %s: konum/ölçek geçersiz" % k)
		if bool(KumKatalog.kayit(String(v["kayit"])).get("cizgi", false)) and not v.has("uc"):
			out.append("varlık %s: çizgi kaydının öteki ucu (uc) yok" % k)
	var adlar := {}
	for v: Dictionary in varliklar:
		if v.has("ad"):
			if adlar.has(v["ad"]):
				out.append("ad yinelenmiş: '%s'" % v["ad"])
			adlar[v["ad"]] = true
	for n: Dictionary in noktalar + tetikler:
		var a := String(n["ad"])
		if a == "" or adlar.has(a):
			out.append("ad boş ya da yinelenmiş: '%s'" % a)
		adlar[a] = true
	for n: Dictionary in noktalar:
		if not String(n["tur"]) in NOKTA_TURLERI:
			out.append("nokta %s: tür '%s' geçersiz" % [n["ad"], n["tur"]])
	return out


# --- Yazma ------------------------------------------------------------------------------------------------------------

func metin() -> String:
	var s := PackedStringArray()
	s.append("{")
	s.append("  \"surum\": %d," % SURUM)
	s.append("  \"set\": %s," % JSON.stringify(set_ad))
	if donem != "":
		s.append("  \"donem\": %s," % JSON.stringify(donem))
	if not zemin.is_empty():
		s.append("  \"zemin\": %s," % _deger_s(zemin["tur"] if zemin.size() == 1 and zemin.has("tur") and adli_zemin(String(zemin["tur"])) else zemin))
	if ufuk != "":
		s.append("  \"ufuk\": %s," % JSON.stringify(ufuk))
	if not hava.is_empty():
		s.append("  \"hava\": %s," % _deger_s(hava))
	s.append("  \"varliklar\": [")
	var satirlar := PackedStringArray()
	for v: Dictionary in varliklar:
		satirlar.append("    " + varlik_satir(v))
	_liste(s, satirlar)
	s.append("  \"noktalar\": [")
	satirlar = PackedStringArray()
	for n: Dictionary in noktalar:
		satirlar.append("    {\"ad\": %s, \"tur\": %s, \"konum\": %s, \"yaw\": %s}" % [JSON.stringify(String(n["ad"])),
			JSON.stringify(String(n["tur"])), _v3_s(n["konum"]), _f(n["yaw"])])
	_liste(s, satirlar)
	s.append("  \"tetikler\": [")
	satirlar = PackedStringArray()
	for t: Dictionary in tetikler:
		satirlar.append("    {\"ad\": %s, \"konum\": %s, \"boyut\": %s, \"yaw\": %s}" % [JSON.stringify(String(t["ad"])),
			_v3_s(t["konum"]), _v3_s(t["boyut"]), _f(t["yaw"])])
	_liste(s, satirlar)
	s.append("  \"goc\": %s" % _deger_s(goc))
	s.append("}")
	return "\n".join(s) + "\n"


## Zemin zeminler.json'daki bir ad mı (belgede yalnız adıyla yazılır)
static func adli_zemin(ad: String) -> bool:
	return bool(load("res://scripts/kum/zemin_parca.gd").call("var_mi", "zemin", ad))


## Tek varlığın kararlı metni (belgedeki satırı; editör değişiklik karşılaştırmasında kullanır)
static func varlik_satir(v: Dictionary) -> String:
	var ek := ""
	if String(v.get("ad", "")) != "":
		ek += ", \"ad\": %s" % JSON.stringify(String(v["ad"]))
	if v.has("uc"):
		ek += ", \"uc\": %s" % _v3_s(v["uc"])
	return "{\"kimlik\": %s, \"kayit\": %s, \"konum\": %s, \"yaw\": %s, \"olcek\": %s, \"tohum\": %d, \"ayar\": %s%s}" % [
		JSON.stringify(String(v["kimlik"])), JSON.stringify(String(v["kayit"])), _v3_s(v["konum"]), _f(v["yaw"]),
		_f(v["olcek"]), int(v["tohum"]), _deger_s(v["ayar"]), ek]


static func _liste(s: PackedStringArray, satirlar: PackedStringArray) -> void:
	if satirlar.is_empty():
		s[s.size() - 1] = s[s.size() - 1] + "],"
		return
	s.append(",\n".join(satirlar))
	s.append("  ],")


func yaz(yol: String) -> Error:
	DirAccess.make_dir_recursive_absolute(yol.get_base_dir())
	var f := FileAccess.open(yol, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(metin())
	f.close()
	return OK


# --- Düzenleme yardımcıları -------------------------------------------------------------------------------------------

func yeni_kimlik() -> String:
	var en := 0
	for v: Dictionary in varliklar:
		var k := String(v["kimlik"])
		if k.begins_with("v") and k.substr(1).is_valid_int():
			en = maxi(en, int(k.substr(1)))
	return "v%04d" % (en + 1)


func varlik_ekle(kayit: String, konum: Vector3, yaw := 0.0, olcek := 1.0, tohum := 0, ayar := {}) -> String:
	var k := yeni_kimlik()
	varliklar.append({"kimlik": k, "kayit": kayit, "konum": yuv_v3(konum), "yaw": yuv_aci(yaw), "olcek": _yuv(olcek),
		"tohum": tohum, "ayar": _ayar_yuv(ayar)})
	return k


func varlik_adli(ad: String) -> Dictionary:
	for v: Dictionary in varliklar:
		if String(v.get("ad", "")) == ad:
			return v
	return {}


func varlik(kimlik: String) -> Dictionary:
	for v: Dictionary in varliklar:
		if String(v["kimlik"]) == kimlik:
			return v
	return {}


func kopya() -> KumBelge:
	return KumBelge.coz(metin())


# --- Sayı biçimi ------------------------------------------------------------------------------------------------------

static func _yuv(x: float) -> float:
	if not is_finite(x):
		return 0.0
	var r := snappedf(x, 0.001)
	return 0.0 if is_zero_approx(r) else r


static func yuv_v3(v: Vector3) -> Vector3:
	return Vector3(_yuv(v.x), _yuv(v.y), _yuv(v.z))


## Derece, [0, 360) aralığına, mm (0,001°) yuvarlak
static func yuv_aci(d: float) -> float:
	var r := _yuv(fposmod(d, 360.0))
	return 0.0 if r >= 360.0 else r


static func _f(x: Variant) -> String:
	var r := _yuv(float(x))
	var s := "%.3f" % r
	return "0.000" if s == "-0.000" else s


static func _v3_s(v: Vector3) -> String:
	return "[%s, %s, %s]" % [_f(v.x), _f(v.y), _f(v.z)]


static func _ayar_yuv(a: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in a.keys():
		out[String(k)] = _deger_yuv(a[k])
	return out


static func _deger_yuv(v: Variant) -> Variant:
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			return _yuv(float(v))
		TYPE_BOOL, TYPE_STRING:
			return v
		TYPE_STRING_NAME:
			return String(v)
		TYPE_ARRAY:
			var o: Array = []
			for x: Variant in v:
				o.append(_deger_yuv(x))
			return o
		TYPE_DICTIONARY:
			return _ayar_yuv(v)
		TYPE_NIL:
			return null
	return str(v)


## JSON değeri (ayar ve goc): anahtarlar alfabetik, sayılar "%.3f"
static func _deger_s(v: Variant) -> String:
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			return _f(v)
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_NIL:
			return "null"
		TYPE_STRING, TYPE_STRING_NAME:
			return JSON.stringify(String(v))
		TYPE_ARRAY:
			var p := PackedStringArray()
			for x: Variant in v:
				p.append(_deger_s(x))
			return "[" + ", ".join(p) + "]"
		TYPE_DICTIONARY:
			var d := v as Dictionary
			var ks: Array = []
			for k: Variant in d.keys():
				ks.append(String(k))
			ks.sort()
			var p := PackedStringArray()
			for k: String in ks:
				p.append("%s: %s" % [JSON.stringify(k), _deger_s(d[k])])
			return "{" + ", ".join(p) + "}"
	return JSON.stringify(str(v))
