class_name Tanim
extends RefCounted
## TANIM ve METİN: demo bir JSON dosyasıdır (tanim/<demo>.json). Metin: tanim/metin_oyun.json (oyunun strings.csv'sinden kopya) ve
## tanim/metin_demo.json (yalnız demoya özel kısa yazılar). Kodda oyuncuya görünen yazı bulunmaz.

static var dil := "tr"
static var _metin := {}


static func oku(yol: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol))
	if not v is Dictionary:
		push_error("tanım okunamadı: " + yol)
		return {}
	return v


static func metin_yukle(yollar: Array) -> void:
	for y: String in yollar:
		_metin.merge(oku(y), true)


## Anahtarın seçili dildeki yazısı; yoksa anahtarın kendisi (eksik hemen görünsün)
static func s(anahtar: String) -> String:
	var d: Variant = _metin.get(anahtar)
	return String((d as Dictionary).get(dil, anahtar)) if d is Dictionary else anahtar


static func v3(a: Variant) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func v2(a: Variant) -> Vector2:
	return Vector2(a[0], a[1])
