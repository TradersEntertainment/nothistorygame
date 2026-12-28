extends RefCounted
## BÖLÜMÜN DOSYALARINI ÖNDEN OKU (ortak parça): bir bölüm açılırken 400'e yakın model, doku ve ses tek tek, sırayla okunuyordu (~2 sn).
## Perde iner inmez hepsi iş parçacıklarında birlikte istenir; kurucu aynı dosyayı `load` ile isteyince hazır bulur (~0,7 sn, arkada).
##   OndenDosya.iste("res://scenes/chapter5.tscn")  →  bölüm kurulur  →  OndenDosya.birak()          (GameState._change_with_loader)
## Ne okunacağını tablo söyler: onden_dosya.json (C:/oyun/arac/onden_dosya.sh <bölüm…> oyunu açıp yazar). Tabloda olmayan bölüm ya da
## artık bulunmayan dosya sorun değil: tabloda "varsayilan" listesi (her bölümde geçenler: çanta, harita, ana kişiler) okunur, gerisi eskisi
## gibi sırası gelince. ONDEN0=1: kapalı. Ekransız koşuda çalışmaz (GModel.on_yukle notu).

const TABLO := "res://scripts/veri/onden_dosya.json"      # {"dosya": [yol, …], "bolum": {"chapter5": [dosyadaki sıra, …]}}
const DosyaVar := preload("res://scripts/veri/dosya_var.gd")

static var _tablo := {}
static var _istenen := PackedStringArray()


static func iste(sahne: String) -> void:
	birak()
	if DisplayServer.get_name() == "headless" or OS.get_environment("ONDEN0") == "1":
		return
	if _tablo.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLO)) if FileAccess.file_exists(TABLO) else null
		_tablo = d if d is Dictionary else {"dosya": [], "bolum": {}}
	var dosya: Array = _tablo["dosya"]
	var ad := sahne.get_file().get_basename()
	var bolum: Dictionary = _tablo["bolum"]
	for i: float in bolum.get(ad, bolum.get("varsayilan", []) if ad.begins_with("chapter") else []):
		var y := String(dosya[int(i)])
		if DosyaVar.var_mi(y) and not ResourceLoader.has_cached(y) and ResourceLoader.load_threaded_request(y, "", true) == OK:
			_istenen.append(y)


## Bölüm kuruldu: istek kapatılır; bölümün kullandıkları onda kalır, kullanmadıkları bellekten çıkar
static func birak() -> void:
	for y in _istenen:
		ResourceLoader.load_threaded_get(y)
	_istenen.clear()
