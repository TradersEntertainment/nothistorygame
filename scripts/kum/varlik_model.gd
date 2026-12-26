extends RefCounted
## KUM VARLIKLARI — MODEL KÜTÜPHANESİ: GModel kataloğundaki her model kendiliğinden bir kayıttır (kimlik "gm_<ad>"); liste elle yazılmaz.
## Kurulum: KumKatalog.kur(host, "gm_kagni2")  ·  ölçü katalogdaki gerçek ölçüden, o yoksa veri/model_boy.json'dan; ikisi de yoksa kayda girmez.
## Ayarlar: ölçek (belgedeki "olcek"). Dönem etiketi dönem paketlerinin "modeller" deseninden gelir.

const Donem := preload("res://scripts/kum/donem.gd")
const BOYLAR := "res://scripts/kum/veri/model_boy.json"
const ESYA := "res://assets/models/g/esya/esya_katalog.json"
const SOZCUK := "res://scripts/kum/veri/sozcuk.json"      # dosya adındaki sözcük → [Türkçesi, İngilizcesi]; olmayan olduğu gibi yazılır
## Katalog kategorisi / ad deseni → palet kategorisi (ilk uyan)
const KAT := [["ortu_*", "bitki"], ["*agac*", "bitki"], ["cinar", "bitki"], ["servi", "bitki"], ["zeytin", "bitki"], ["incir", "bitki"], ["dut", "bitki"], ["nar", "bitki"],
	["erguvan", "bitki"], ["badem", "bitki"], ["kiraz", "bitki"], ["defne", "bitki"], ["gul", "bitki"], ["edirne_cinar", "bitki"], ["edirne_servi", "bitki"], ["edirne_*_tarhi", "bitki"],
	["ev*", "yapi"], ["*cadir*", "yapi"], ["*evi", "yapi"], ["otag", "yapi"], ["otag3", "yapi"], ["sundurma", "yapi"], ["ambar", "yapi"], ["han", "yapi"], ["konak", "yapi"], ["kulube", "yapi"],
	["mescit", "yapi"], ["degirmen", "yapi"], ["demirci", "yapi"], ["kopru*", "yapi"], ["tas_kopru2", "yapi"], ["firin", "yapi"], ["sur_*", "sur"], ["deniz_*", "sur"], ["blakherna_*", "sur"],
	["galata_dilim", "sur"], ["galata_kule*", "sur"], ["siper", "sur"], ["*_siper", "sur"], ["silah_*", "savas"], ["*top*", "savas"], ["*bombard*", "savas"], ["gulle_*", "savas"], ["mancinik", "savas"],
	["kusatma_kulesi", "savas"], ["barut_fici", "savas"], ["biz_kilise*", "yapi"]]
## Hayvanlar iskeletli gelir, canlı kayıtları ayrı (kume, kopek, kedi, at): kütüphaneye girmez
const DISARI := ["hayvan"]
const YAPI_SERI := ["seri", "mekan2", "istanbul2026", "edirne"]

static var _boylar := {}
static var _sozcuk := {}


static func boylar() -> Dictionary:
	if _boylar.is_empty():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(BOYLAR))
		_boylar = v if v is Dictionary else {"": 0}
	return _boylar


static func tanim() -> Array:
	var K := KumKatalog
	var out: Array = []
	var kat := GModel.katalog()
	var adlar: Array = kat.keys()
	adlar.sort()
	for ad: String in adlar:
		var v: Dictionary = kat[ad]
		if DISARI.has(String(v.get("kategori", ""))) or not (GModel.gercek_var(ad) or boylar().has(ad)):
			continue
		var pk := _kategori(ad)
		out.append(K._r("gm_" + ad, _insan(ad, 0), _insan(ad, 1), pk, "", _iz(ad, v), "dışbükey gövde (GModel)",
			{"modul": "varlik_model", "model": ad, "sinif": "serpme" if pk == "bitki" else "tekil", "olcek_aralik": [0.4, 2.5], "lod": [0, 1], "kutuphane": true,
			"yerlesme": {"zemine_otur": pk != "bitki", "egim_sinir": 30.0 if pk == "bitki" else 12.0}, "yaslan": pk == "esya" or pk == "savas"}))
	# Dönem eşyası (donem… üretim hattı): gerçek ölçüsünde yapılmış, ölçek tablosu istemez
	var es: Variant = JSON.parse_string(FileAccess.get_file_as_string(ESYA)) if FileAccess.file_exists(ESYA) else null
	if es is Dictionary:
		for ad: String in es:
			var v: Dictionary = es[ad]
			if not String(v.get("istem", "")).begins_with("donem") or not EsyaModel.var_mi(ad):
				continue
			var kisa := ad.trim_prefix("esya_")
			out.append(K._r("es_" + kisa, _insan(kisa, 0), _insan(kisa, 1), "savas" if kisa.contains("top_") else "esya", "", _iz(ad, v), "model kutusu",
				{"modul": "varlik_model", "model": ad, "olcek_kilit": true, "lod": [0], "kutuphane": true, "yaslan": true}))
	return out


## Model dosya adından okunur ad: "deniz_kapi" → "Deniz kapı" / "Sea gate"
static func _insan(ad: String, dil: int) -> String:
	if _sozcuk.is_empty():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOZCUK))
		_sozcuk = v if v is Dictionary else {"": ["", ""]}
	var out := PackedStringArray()
	for s: String in ad.split("_", false):
		out.append(String((_sozcuk[s] as Array)[dil]) if _sozcuk.has(s) else s)
	var y := " ".join(out)
	return ("İ" if dil == 0 and y.begins_with("i") else y.left(1).to_upper()) + y.substr(1)


static func _kategori(ad: String) -> String:
	for e: Array in KAT:
		if ad.match(String(e[0])):
			return String(e[1])
	return "esya"


## Ayak izi modeli yüklemeden katalog kutusundan kestirilir
static func _iz(ad: String, v: Dictionary) -> Vector2:
	var a: Array = v.get("kutu_min", [])
	var b: Array = v.get("kutu_max", [])
	if a.size() != 3 or b.size() != 3:
		return Vector2(6, 6)
	var s := Vector3(float(b[0]) - float(a[0]), float(b[1]) - float(a[1]), float(b[2]) - float(a[2]))
	return Vector2(s.x, s.z) * _olcek(ad, s)


static func _olcek(ad: String, s: Vector3) -> float:
	var gv: Variant = (GModel.katalog().get(ad, {}) as Dictionary).get("gercek")
	var g: Dictionary = gv if gv is Dictionary else {}
	var uz := maxf(s.x, s.z)
	if g.has("boy"):
		return float(g["boy"]) / maxf(s.y, 0.001)
	if g.has("uzun"):
		return float(g["uzun"]) / maxf(uz, 0.001)
	var t: Variant = boylar().get(ad)
	if t is Dictionary:
		return float((t as Dictionary).get("uzun", 1.0)) / maxf(uz, 0.001)
	return float(t) / maxf(s.y, 0.001) if t != null else 1.0


static func arazi(kimlik: String, _a: Dictionary, _boy: float) -> Dictionary:
	var k := KumKatalog.kayit(kimlik)
	if String(k.get("kategori", "")) in ["yapi", "sur"]:
		return {"duz": [{"c": Vector2.ZERO, "yari": (k["ayak_izi"] as Vector2) * 0.5 + Vector2.ONE * 0.6, "pay": 5.0}]}
	return {}


static func kur(g: Node3D, kimlik: String, _a: Dictionary, _tohum: int, lod: int) -> void:
	var k := KumKatalog.kayit(kimlik)
	var ad := String(k["model"])
	if ad.begins_with("esya_"):
		var m := EsyaModel._sahne(ad).instantiate() as Node3D
		m.name = "GModel"
		g.add_child(m)
		EsyaModel._malzeme(m, ad)
		var kb := EsyaModel.kutu(g)
		if maxf(kb.size.x, maxf(kb.size.y, kb.size.z)) > 0.35 and kb.size.y > 0.2:
			KumKatalog._kutu(g, kb.size, kb.get_center())
		return
	var h := {}
	if GModel.gercek_var(ad):
		h = GModel.gercek_hedef(ad)
	else:
		h = {"uyum": "olcek", "olcek": _olcek(ad, GModel.kutu(ad).size)}
	var bitki := String(k["kategori"]) == "bitki"
	h["gomme"] = 0.04 if bitki else 0.0
	h["kabuk"] = bitki          # çalı ve ot engel değil; ağaç gövdesi silindir
	if bitki:
		h["kat"] = "bitki"
	GModel.koy(g, ad, Vector3.ZERO, 0.0, h, lod)
	var ab := GModel.kutu(ad)
	var boy := ab.size.y * float(h["olcek"])
	if bitki and boy > 2.5:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = clampf(boy * 0.028, 0.12, 0.5)
		cy.height = boy * 0.5
		cs.shape = cy
		cs.position.y = boy * 0.25
		var body := StaticBody3D.new()
		body.name = "Carpisma"
		body.add_child(cs)
		g.add_child(body)
