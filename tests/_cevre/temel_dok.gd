extends Node
## Temel tabloların dökümü (TEMEL ekibi, kalıcı araç): bölüm bilgisi, bölüm sırası, konuşmacılar, kadro, zemin, silah, takvim,
## harita, güncelleme bildirimi. Bir tabloyu ayırmadan önce ve sonra koş, iki dosyayı karşılaştır: davranış değişmediyse aynıdır.
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/temel_dok.tscn --dok=D:/oyun_gecici/temel/once.txt [--bolum=zemin,silah]

const HUD := "res://scripts/ui/hud.gd"
const TARAF := ["B", "O"]
var _f: FileAccess


func _ready() -> void:
	var yol := ""
	var bolum := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dok="):
			yol = a.trim_prefix("--dok=")
		if a.begins_with("--bolum="):
			bolum = a.trim_prefix("--bolum=")
	_f = FileAccess.open(yol, FileAccess.WRITE)
	if _f == null:
		print("TEMELDOK dosya yok: ", yol)
		get_tree().quit(1)
		return
	for ad in ["bolum", "sira", "konusmaci", "kadro", "zemin", "silah", "takvim", "harita", "guncelleme"]:
		if bolum == "" or ad in bolum.split(","):
			call("_" + ad)
			_f.flush()
	_f.close()
	preload("res://tests/_cevre/temel_dene.gd").kos(self)
	print("TEMELDOK BITTI satir=", FileAccess.get_file_as_string(yol).count("\n"))
	get_tree().quit()


func _y(b: String, ad: String, v: Variant) -> void:
	_f.store_line("%s | %s = %s" % [b, ad, _duz(v)])


## Sözlük anahtarları sıralı: yalnız içerik karşılaştırılır
func _duz(v: Variant) -> String:
	if v is Dictionary:
		var k := (v as Dictionary).keys()
		k.sort_custom(func(a, b): return str(a) < str(b))
		var p := PackedStringArray()
		for a in k:
			p.append("%s: %s" % [_duz(a), _duz(v[a])])
		return "{" + ", ".join(p) + "}"
	if v is Array:
		var p := PackedStringArray()
		for a in v:
			p.append(_duz(a))
		return "[" + ", ".join(p) + "]"
	if v is Object:
		return "<%s>" % (v as Object).get_class()
	return var_to_str(v)


func _sozluk(b: String, ad: String, v: Variant) -> void:
	if not v is Dictionary:
		_y(b, ad, v)
		return
	var k := (v as Dictionary).keys()
	k.sort_custom(func(a, c): return str(a) < str(c))
	for a in k:
		_y(b, "%s.%s" % [ad, a], v[a])


func _sahneler() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("res://scenes"):
		if f.begins_with("chapter") and f.trim_suffix(".remap").ends_with(".tscn"):
			out.append(f.trim_suffix(".remap").get_basename())
	out.sort()
	return out


func _bolum() -> void:
	var hud := load(HUD) as GDScript
	var menu := load("res://scripts/ui/game_menu.gd") as GDScript
	var items := load("res://scripts/level/items.gd") as GDScript
	var yuz := load("res://scripts/npc/yuz_duygu.gd") as GDScript
	var gok := load("res://scripts/acikdunya/gok_takvimi.gd") as GDScript
	_sozluk("bolum", "MENU", menu.get("COVERS"))
	for s in _sahneler():
		var yol := "res://scenes/%s.tscn" % s
		_y("bolum", s + ".kapak", hud.call("kapak_adi", yol) if hud.has_method("kapak_adi") else (hud.get("COVERS") as Dictionary).get(s, ""))
		_y("bolum", s + ".el", items.call("bolum_eli", s) if items.has_method("bolum_eli") else (items.get("CHAPTER_HOLD") as Dictionary).get(s, []))
		_y("bolum", s + ".el_bos", items.call("el_bos", s) if items.has_method("el_bos") else s in (items.get("EMPTY_HAND") as Array))
		_y("bolum", s + ".kip", yuz.call("bolum_kipi", null, s + ".gd") if yuz.has_method("bolum_kipi") else (yuz.get("BOLUM") as Dictionary).get(s + ".gd", ""))
		var b := s.trim_prefix("chapter")
		_y("bolum", s + ".gun", gok.call("bolum_vakti", b))
		_y("bolum", s + ".gun_son", gok.call("bolum_vakti", b, true))
		_y("bolum", s + ".gun_ham", gok.call("satir", b) if gok.has_method("satir") else (gok.get("BOLUM") as Dictionary).get(b, []))
	_y("bolum", "arena.el_bos", items.call("el_bos", "arena") if items.has_method("el_bos") else "arena" in (items.get("EMPTY_HAND") as Array))


## Bölüm sırası: iki taraf × birkaç bayrak hâli. Ayrılmışsa arayüzden, yoksa Siege'den okunur.
func _sira() -> void:
	var p := "res://scripts/bolum_sirasi.gd"
	var s := load(p if ResourceLoader.exists(p) else "res://scripts/siege.gd") as GDScript
	for c in ["ORDER", "AFTER", "FIRST", "NUMBER_BASE", "PROLOGUE", "BUREAU"]:
		_y("sira", c, s.get(c))
	var eski: Dictionary = GameState.flags.duplicate(true)
	for hal: Dictionary in [{}, {"siege_side": "B"}, {"siege_side": "O"}, {"siege_side": "O", "siege_done": true, "siege_return": "res://scenes/chapter13.tscn"},
			{"siege_side": "B", "siege_held": true}, {"siege_side": "O", "siege_detour": {"ch": 21, "from": "B", "after": 17}},
			{"siege_side": "B", "siege_done": true, "bureau_from": "arrest"}]:
		var h := _duz(hal)
		for n in _sahneler():
			GameState.flags = hal.duplicate(true)
			var yol := "res://scenes/%s.tscn" % n
			var no := n.trim_prefix("chapter").to_int()
			_y("sira", "%s %s" % [h, n], [s.call("number_of", no), s.call("number_of", no, "B"), s.call("number_of", no, "O"), s.call("scene_path", no),
				s.call("jump_label", yol), s.call("recap", yol, "NEXT"), s.call("recap", yol, "PREV"), s.call("fill_number", "a {N} {N13}", yol),
				s.call("next_peek", no), s.call("next_path", no), s.call("sayfa_yazi", "SIEGE_DATE", no)])
		GameState.flags = hal.duplicate(true)
		_y("sira", h + " toplam", [s.call("side"), s.call("page_total"), s.call("page_count"), s.call("chapters"), s.call("chapters", "B"), s.call("chapters", "O"),
			s.call("first_path"), s.call("return_path"), s.call("jump_from_label"), s.call("tutuklu"), s.call("kadri_ally"), s.call("outcome", 36), s.call("lower", "IĞDIR İL")])
	GameState.flags = eski


func _konusmaci() -> void:
	var hud := load(HUD) as GDScript
	_sozluk("konusmaci", "RENK", hud.get("SPEAKER_COLORS"))
	_sozluk("konusmaci", "MIRILTI", hud.get("VOICE"))
	_sozluk("konusmaci", "TEPKI", hud.get("REACT_CHARS"))
	_sozluk("konusmaci", "YUZ", hud.get("SPEAKER_FACE"))
	_y("konusmaci", "UZAK", hud.get("REMOTE_VOICES"))
	_sozluk("konusmaci", "GORUNUS", (load("res://scripts/ui/portrait_looks.gd") as GDScript).get("LOOKS"))


func _kadro() -> void:
	var e := load("res://scripts/npc/g_deri_esleme.gd") as GDScript
	for c in ["SPK_AD", "SPK_NEDEN", "SPK_TIPI", "SPK_GENEL", "TIP", "YUZ", "SOLDIER_SAPKA", "PERSON_SAPKA", "COCUK_MODEL", "COCUK_AD", "YENISI", "YUZSUZ", "OKCU", "TONLAR"]:
		_sozluk("kadro", c, e.get(c))
	var spk: Array = (e.get("SPK_AD") as Dictionary).keys() + (e.get("SPK_TIPI") as Dictionary).keys() + (e.get("SPK_GENEL") as Array) + ["SPK_YOK"]
	var bolum := GameState.current_chapter
	for no in [3, 26]:
		GameState.current_chapter = no
		for a in spk:
			_kisi(e, "%d %s" % [no, a], {}, {"spk": a})
		for t in (e.get("TIP") as Dictionary).keys() + ["biz_sivil", "osm_asker", "latin_sivil"]:
			for h in ["none", "helm", "turban", "hood"]:
				_kisi(e, "%d tip=%s %s" % [no, t, h], {"hat": h}, {"gderi_tip": t})
		for h in ["none", "bork", "azap", "helmet", "cicak", "kalpak", "helm", "priest", "turban", "hood", "plume", "berretta", "scarf", "bun", "fez", "fedora", "kamelaukion"]:
			for ek: Dictionary in [{}, {"skirt": true}, {"child": true}, {"robe": Color("20202a")}]:
				var d := ek.duplicate()
				d["hat"] = h
				_kisi(e, "%d %s %s" % [no, h, _duz(ek)], d, {})
		for f in (e.get("YUZ") as Dictionary).keys():
			_kisi(e, "%d yuz=%s" % [no, f], {"face": f}, {})
	GameState.current_chapter = bolum


func _kisi(e: GDScript, ad: String, p: Dictionary, metalar: Dictionary) -> void:
	var n := Person.new(p)
	n.set_meta("gderi_tohum", 7)
	for m in metalar:
		n.set_meta(m, metalar[m])
	_y("kadro", "coz " + ad, e.call("coz", n))
	n.free()


func _zemin() -> void:
	for x in range(-60, 61, 6):
		for z in range(-10, 60, 2):
			_y("zemin", "%d,%d" % [x, z], Assault.ground_y(x + 0.3, z + 0.7))


func _silah() -> void:
	var yer := Node3D.new()
	add_child(yer)
	for b in ["spathion", "kilij"]:
		var m := Melee.new(null, null, null, b)
		_y("silah", b + ".taraf", m.side)
		m.free()
		var n: Node3D = load("res://scripts/combat/blades.gd").call(b, yer)
		_y("silah", b + ".parca", n.get_children().map(func(c): return [c.get_class(), (c as Node3D).transform]))
		n.queue_free()


func _takvim() -> void:
	var g := load("res://scripts/acikdunya/gok_takvimi.gd") as GDScript
	for q in [[6, 4], [22, 5], [29, 5], [1, 6]]:
		var j: int = g.call("gun", q[0], q[1])
		_y("takvim", _duz(q), [j, g.call("tarih", j), g.call("tarih_yazi", j), g.call("dogus_batis", j), g.call("gok", j, 9.5), g.call("gok", j, 22.0), g.call("dondur", j, 1.0)])
	_y("takvim", "1444", g.call("gun", 10, 11, 1444))


func _harita() -> void:
	var m := load("res://scripts/ui/map_view.gd") as GDScript
	var eski: bool = m.get("v2")
	for v in [false, true]:
		m.set("v2", v)
		_y("harita", "%s adlar" % v, m.call("region_labels"))
		_y("harita", "%s doku" % v, [m.call("texture") != null, (m.call("texture") as Texture2D).get_size() if m.call("texture") else Vector2.ZERO])
		for p in [Vector2(0, 0), Vector2(-812, -820), Vector2(560, -1350), Vector2(5000, 5000)]:
			_y("harita", "%s %s" % [v, p], [m.call("world_pixel", p), m.call("pixel_world", p), m.call("inside", p)])
	m.set("v2", eski)
	for c in ["W", "H", "MPP", "GROUP", "X0", "X1", "Z0", "Z1"]:
		_y("harita", c, m.get(c))


func _guncelleme() -> void:
	var g := load("res://scripts/ui/guncelleyici.gd") as GDScript
	for c in ["DEPO", "MANIFEST_URL", "SAYFA_URL", "INDIRME_ONEK", "DEGISIKLIK_URL"]:
		_y("guncelleme", c, g.get(c))
	var w := '{"ad":"a.exe","boyut":5,"sha256":"%s"}' % "a".repeat(64)
	for t in ['{"surum":"9.9.9","motor":"4.4.1","windows":%s,"linux":%s}' % [w, w], '{"surum":"v9.9","windows":%s}' % w, '{"surum":"x"}', "bozuk", "{}", '{"surum":"1.0","windows":{"ad":"../a","boyut":5}}']:
		_y("guncelleme", t, g.call("manifest_coz", t))
