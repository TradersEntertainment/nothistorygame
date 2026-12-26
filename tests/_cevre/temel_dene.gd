extends Node
## Temel parçaların sınaması (TEMEL ekibi, kalıcı): "önce sahnenin kendi bilgisi, yoksa eski tablo" kuralı ve ayrılan tablolar.
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/temel_dene.tscn        → "TEMELDENE PASS n sınama" ya da HATA satırları
## Tek açılışta başka denemeyle birlikte: preload("res://tests/_cevre/temel_dene.gd").kos(self)

const Bolum := preload("res://scripts/veri/bolum_bilgisi.gd")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const Yuz := preload("res://scripts/npc/yuz_duygu.gd")
static var _n := 0
static var _hata := 0


func _ready() -> void:
	kos(self)
	get_tree().quit(1 if _hata > 0 else 0)


static func kos(ev: Node) -> int:
	_n = 0
	_hata = 0
	_bolum(ev)
	print("TEMELDENE %s %d sinama, %d hata" % ["PASS" if _hata == 0 else "FAIL", _n, _hata])
	return _hata


static func _ayni(ad: String, a: Variant, b: Variant) -> void:
	_n += 1
	if var_to_str(a) != var_to_str(b):
		_hata += 1
		print("TEMELDENE HATA %s: %s, beklenen %s" % [ad, var_to_str(a), var_to_str(b)])


static func _bolum(ev: Node) -> void:
	# 1) meta > KART > eski tablo
	var s := Node3D.new()
	s.scene_file_path = "res://scenes/chapter7.tscn"
	ev.add_child(s)
	_ayni("kapak tablo", Hud.kapak_adi(s.scene_file_path, s), "ch7")
	_ayni("el tablo", Items.bolum_eli("chapter7", s), Items.CHAPTER_HOLD["chapter7"])
	_ayni("el bos degil", Items.el_bos("chapter7", s), false)
	_ayni("kip tablo", Yuz.bolum_kipi(s, "chapter7.gd"), "rahat")
	s.set_meta("cover", "ch99")
	s.set_meta("hold", ["tape"])
	s.set_meta("el_bos", true)
	s.set_meta("kip", "savas")
	_ayni("kapak meta", Hud.kapak_adi(s.scene_file_path, s), "ch99")
	_ayni("el meta", Items.bolum_eli("chapter7", s), ["tape"])
	_ayni("el bos meta", Items.el_bos("chapter7", s), true)
	_ayni("kip meta", Yuz.bolum_kipi(s, "chapter7.gd"), "savas")
	_ayni("kapak yoldan (meta okunmaz)", Hud.kapak_adi(s.scene_file_path), "ch7")
	s.free()
	_ayni("43o kapak KART", Hud.kapak_adi("res://scenes/chapter43o.tscn"), "ch43o")
	_ayni("bilinmeyen kapak", Hud.kapak_adi("res://scenes/yok.tscn"), "")
	_ayni("bilinmeyen gun", Takvim.bolum_vakti("yok"), [])
	# 2) KART'taki kapaklar gerçekten var; sahnesiz sorulan alan yalnız metaya yazılmamış
	for ad: String in Bolum.KART:
		var k: Dictionary = Bolum.KART[ad]
		_ayni(ad + " sahnesi var", ResourceLoader.exists("res://scenes/%s.tscn" % ad), true)
		if k.has("cover"):
			_ayni(ad + " kapak resmi var", ResourceLoader.exists("res://assets/art/covers/%s.jpg" % k["cover"]), true)
	for f in DirAccess.get_files_at("res://scenes"):
		if not f.begins_with("chapter") or not f.ends_with(".tscn"):
			continue
		var t := FileAccess.get_file_as_string("res://scenes/" + f)
		for alan: String in Bolum.SAHNESIZ:
			if ("metadata/%s = " % alan) in t:
				_ayni("%s: metadata/%s KART'ta da olmali" % [f, alan], (Bolum.KART.get(f.get_basename(), {}) as Dictionary).has(alan), true)
