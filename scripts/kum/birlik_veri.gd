extends RefCounted
## BİRLİK VERİSİ: tür ve silah tanımları (birlik_veri/*.json; "_" ile başlayanlar tür değildir).
##   const Veri := preload("res://scripts/kum/birlik_veri.gd")
##   Veri.tur("yeniceri") -> Dictionary  ·  Veri.turler() -> Array[String]  ·  Veri.silah("fr_tufek") -> Dictionary
## Yeni ordu eklemek: klasöre bir .json koymak yeter; kodda taraf, yıl ya da ordu adına göre koşul yoktur.

const KLASOR := "res://scripts/kum/birlik_veri/"

static var _tur := {}
static var _silah := {}
static var _adlar: Array[String] = []
static var _uyari := {}


static func _oku(yol: String) -> Dictionary:
	if not FileAccess.file_exists(yol):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol))
	if not v is Dictionary:
		push_error("BIRLIK veri okunamadi: " + yol)
		return {}
	return v


static func turler() -> Array[String]:
	if _adlar.is_empty():
		for f in DirAccess.get_files_at(KLASOR):
			if f.ends_with(".json") and not f.begins_with("_"):
				_adlar.append(f.get_basename())
		_adlar.sort()
	return _adlar


static func tur(ad: String) -> Dictionary:
	if not _tur.has(ad):
		var v := _oku(KLASOR + ad + ".json")
		if v.is_empty():
			uyar("BIRLIK tur yok: " + ad)
			return {}
		v["kimlik"] = ad
		_tur[ad] = v
	return _tur[ad]


static func silah(ad: String) -> Dictionary:
	if _silah.is_empty():
		_silah = _oku(KLASOR + "_silahlar.json")
	return _silah.get(ad, {})


## Aynı uyarı bir kez yazılır (model bekleyen tür her askerde satır basmasın)
static func uyar(ne: String) -> void:
	if not _uyari.has(ne):
		_uyari[ne] = true
		push_warning(ne)
		print("BIRLIK UYARI ", ne)


## Türün kadro modelleri: önce "model" listesindekiler; hiçbiri yoksa "yedek" listesi (uyarıyla)
static func modeller(t: Dictionary, uyarsin := true) -> Array:
	var Esleme: GDScript = load("res://scripts/npc/g_deri_esleme.gd")
	var g: Dictionary = t.get("gorunus", {})
	var var_olan := func(l: Array) -> Array: return l.filter(func(m: Variant) -> bool: return Esleme.var_mi(str(m)))
	var asil: Array = var_olan.call(g.get("model", []))
	if not asil.is_empty():
		return asil
	var y: Array = var_olan.call(g.get("yedek", []))
	if uyarsin:
		uyar("model bekleniyor: %s (%s) yerine %s" % [t.get("kimlik", ""), ", ".join(PackedStringArray(g.get("model", []))), ", ".join(PackedStringArray(y))])
	return y
