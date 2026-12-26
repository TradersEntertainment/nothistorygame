extends Node
## Temel parçaların sınaması (TEMEL ekibi, kalıcı): "önce sahnenin kendi bilgisi, yoksa eski tablo" kuralı ve ayrılan tablolar.
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/temel_dene.tscn        → "TEMELDENE PASS n sınama" ya da HATA satırları
## Tek açılışta başka denemeyle birlikte: preload("res://tests/_cevre/temel_dene.gd").kos(self)

const Bolum := preload("res://scripts/veri/bolum_bilgisi.gd")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const Yuz := preload("res://scripts/npc/yuz_duygu.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const Oyun := preload("res://scripts/veri/oyun.gd")
const Konusmacilar := preload("res://scripts/veri/konusmacilar.gd")
static var _n := 0
static var _hata := 0


func _ready() -> void:
	kos(self)
	get_tree().quit(1 if _hata > 0 else 0)


static func kos(ev: Node) -> int:
	_n = 0
	_hata = 0
	_bolum(ev)
	_yer(ev)
	_silah(ev)
	_takvim(ev)
	_harita(ev)
	_kimlik()
	_hiz(ev)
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


## Sınama "başka oyunun bölümü" gibi kurar, düğüm gidince 1453'ün değerleri geri gelmeli
static func _yer(ev: Node) -> void:
	var once := Assault.ground_y(3.0, 12.0)
	var a := Node3D.new()
	var b := Node3D.new()
	ev.add_child(a)
	ev.add_child(b)
	YerSor.kur(a, func(x: float, z: float) -> float: return x + z * 0.5, func(p: Vector3) -> bool: return p.y < 0.3)
	_ayni("zemin verilen", Assault.ground_y(3.0, 12.0), 9.0)
	_ayni("nisanci zemini verilen", Nisanci.zemin_y(a, Vector3(3.0, 50.0, 12.0), 0.0), 9.0)
	_ayni("su verilen", [YerSor.su.call(Vector3.ZERO), YerSor.su.call(Vector3.UP)], [true, false])
	YerSor.kur(b, func(_x: float, _z: float) -> float: return 7.0)
	a.free()
	_ayni("eski bölüm gidince yeninin zemini durur", Assault.ground_y(3.0, 12.0), 7.0)
	b.free()
	_ayni("zemin eskiye döner", [Assault.ground_y(3.0, 12.0), YerSor.zemin.is_valid(), YerSor.su.is_valid()], [once, false, false])


static func _silah(ev: Node) -> void:
	var tablo: Dictionary = (Blades as GDScript).get_script_constant_map().get("SILAH", {})
	var alan: Array = (tablo.get("spathion", {}) as Dictionary).keys()
	for ad: String in tablo:
		_ayni(ad + " alanları tam", tablo[ad].keys(), alan)
		var yer := Node3D.new()
		ev.add_child(yer)
		_ayni(ad + " çiziliyor", ((Blades as GDScript).call("kilic", yer, ad) as Node3D).get_child_count() > 0, true)
		yer.free()


static func _takvim(ev: Node) -> void:
	var j := Takvim.gun(29, 5)
	var once := [Takvim.dogus_batis(j), Takvim.gok(j, 9.5), Takvim.bolum_vakti("26"), Takvim.tarih_yazi(j)]
	var n := Node.new()
	ev.add_child(n)
	Takvim.yer_ayarla(n, 50.68, 4.41, {"yil": 1815, "gregoryen": true, "dt_sn": 12.0})
	var w := Takvim.satir_gunu([18, 6, 11.5])
	_ayni("18 Haziran 1815 günü", [w, Takvim.tarih_yazi(w)], [2384143, "18 Haziran 1815"])
	var db := Takvim.dogus_batis(w)
	_ayni("Waterloo'da gün 3.45-20.15 (yer saati, ±10 dk)", absf(db[0] - 3.75) < 0.17 and absf(db[1] - 20.25) < 0.17, true)
	_ayni("satırda yıl", Takvim.satir_gunu([10, 6, 8.0, 1814]), Takvim.gun_gregoryen(10, 6, 1814))
	n.free()
	_ayni("takvim eskiye döner", [Takvim.dogus_batis(j), Takvim.gok(j, 9.5), Takvim.bolum_vakti("26"), Takvim.tarih_yazi(j)], once)


static func _harita(ev: Node) -> void:
	var v2 := MapView.v2
	MapView.v2 = false
	var once := [MapView.W, MapView.H, MapView.MPP, MapView.world_pixel(Vector2(10, 20)), MapView.region_labels(), MapView.landmarks().size()]
	var n := Node.new()
	ev.add_child(n)
	MapView.tanim_ver(n, {"doku": "", "x0": -900.0, "z0": -700.0, "w": 1800, "h": 1400, "mpp": 1.0, "adlar": [["UI_MAP_CITY", Vector2(5, 6), 20, 0.0]],
		"yerler": [{"key": "tepe", "name_key": "UI_MAP_CITY", "pos": Vector3(100, 0, 200)}]})
	_ayni("harita köşesi", [MapView.world_pixel(Vector2(-900, -700)), MapView.pixel_world(Vector2(1800, 1400)), MapView.inside(Vector2(901, 0)), MapView.inside(Vector2(899, 0))],
		[Vector2.ZERO, Vector2(900, 700), false, true])
	_ayni("harita yeri", MapView.landmarks()[0]["px"], Vector2(1000, 900))
	_ayni("harita adı", MapView.region_labels().size(), 1)
	n.free()
	_ayni("harita eskiye döner", [MapView.W, MapView.H, MapView.MPP, MapView.world_pixel(Vector2(10, 20)), MapView.region_labels(), MapView.landmarks().size()], once)
	MapView.v2 = v2


static func _kimlik() -> void:
	var sha := "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
	var d := {"surum": "9.9.9", "motor": "4.4.1", "windows": {"ad": "a.exe", "boyut": 1190000000, "sha256": sha}}
	var duz := Guncelleyici.manifest_coz(JSON.stringify(d))
	_ayni("kimliksiz bildirim (yayındaki) geçerli", duz.get("surum"), "9.9.9")
	d["oyun"] = Oyun.KIMLIK
	_ayni("kendi kimliği aynı sonuç", Guncelleyici.manifest_coz(JSON.stringify(d)), duz)
	for baska: Variant in ["baska-oyun", "", 1453]:
		d["oyun"] = baska
		_ayni("başka oyunun bildirimi", Guncelleyici.manifest_coz(JSON.stringify(d)), {})
	_ayni("yayındaki adres", Guncelleyici.MANIFEST_URL, "https://github.com/TradersEntertainment/nothistorygamedemo/releases/latest/download/guncelleme.json")
	# konuşmacı bilgisi: arayüzün okuduğu üç tablo ortak dosyadan
	_ayni("konuşmacı rengi", Hud.SPEAKER_COLORS["SPK_TOLGA"], Konusmacilar.KISI["SPK_TOLGA"]["renk"])


## Adlı hız çarpanı: iki iş üst üste; biri bitince öbürünün yavaşlığı durur
static func _hiz(_ev: Node) -> void:
	var p := Player.new()
	_ayni("hız başta", p.hiz(), 1.0)
	p.hiz_ver("yuk", 0.5)
	p.hiz_ver("camur", 0.5)
	p.hiz_ver("yuk", 0.75)
	_ayni("hız çarpım", p.hiz(), 0.375)
	p.hiz_al("yuk")
	p.hiz_al("yok")
	_ayni("öbür iş durur", p.hiz(), 0.5)
	p.speed_mult = 0.5
	_ayni("bölümün hızıyla", p.hiz(), 0.25)
	p.hiz_al("camur")
	_ayni("hepsi bitti", p.hiz(), 0.5)
	p.free()
