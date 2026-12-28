extends Node
## HIZ 44 BÖLÜM EŞDEĞERLİĞİ: gerçek bir bölüm açılır, seçilen betiklerin BÜTÜN üye değişkenleri ve altlarındaki düğümlerin dünya yeri her
## karede özetlenip dosyaya yazılır (karşılaştıran: tests/_hiz44/bolum_kiyas.py). Üç koşu gerekir: GDScript, GDScript, yerel. İlk ikisinin
## ayrıştığı değişken (gerçek saate bağlı) kıyasa girmez; kalanlar yerel yolda da bit bit aynı olmalı.
## godot --headless --fixed-fps 60 --path . res://tests/_hiz44/bolum.tscn -- --chapter=26 --deneme betik=assault,wall_fight kare=600 dosya=x.bin
##   iz=1: ortak rastgele diziden iki düğüm arasında kaç sayı çekildiği yazılır (dosya.iz); iki yol nerede ayrılıyor diye bakmak için
##   isin=60: bölüm hazır olduktan sonra beklenen kare   ayrinti=f ya da a-b: o karelerde değişkenlerin metni de yazılır (dosya.txt)
##   dugum=n,m: metin yalnız o düğümlerin; iskelet (rig) ve GDeri üyeleri de yazılır
var _arg := {"betik": "", "kare": "600", "isin": "60", "dosya": "", "ayrinti": "-1", "cizim": "1", "iz": "0", "dugum": "-1"}
var _hedef: PackedStringArray = []
var _d: FileAccess
var _ayr: FileAccess
var _f := -1
var _ay := [-1, -1]
var _dug: Array = []         # [düğüm, betik adı, değişken adları]
var _bilinen := {}
var _bas := false


class Son extends Node:
	var ust: Node
	func _process(_dt: float) -> void:
		ust._kare_sonu()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100001
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	_hedef = str(_arg["betik"]).split(",")
	seed(7)
	_d = FileAccess.open(str(_arg["dosya"]), FileAccess.WRITE)
	_ay = [str(_arg["ayrinti"]).get_slice("-", 0).to_int(), str(_arg["ayrinti"]).split("-")[-1].to_int()] if str(_arg["ayrinti"]) != "-1" else [-1, -1]
	if _ay[0] >= 0:
		_ayr = FileAccess.open(str(_arg["dosya"]) + ".txt", FileAccess.WRITE)
	var son := Son.new()
	son.ust = self
	son.process_priority = 100001
	son.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(son)
	var ks = load("res://scripts/npc/kisi_sirasi.gd")
	ks.BUTCE_AZ = 1e9
	ks.BUTCE_COK = 1e9
	load("res://scripts/npc/kumas.gd")._rng.seed = 7
	if str(_arg["iz"]) == "1":
		_iz = FileAccess.open(str(_arg["dosya"]) + ".iz", FileAccess.WRITE)
		_iz_r.seed = 7
	get_tree().node_added.connect(_tohumla)
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b).call_deferred()


func _process(_dt: float) -> void:
	# Ağız açıklığı ses yolunun o anki şiddetinden ölçülür (gerçek saat): yol susturulunca ritmik yedek yürür
	var ses := AudioServer.get_bus_index("Voice")
	if ses >= 0:
		AudioServer.set_bus_mute(ses, true)
	var s := get_tree().current_scene
	if not _bas:
		seed(7)      # bölüm kaçıncı karede kurulursa kurulsun aynı rastgelelikle
		if s == null or not s.scene_file_path.contains("chapter") or not s.is_node_ready():
			return
		_bas = true
		_f = -int(_arg["isin"])
		print("BOLUM acildi %s kare=%d" % [s.scene_file_path, Engine.get_process_frames()])
	_f += 1
	seed(1000 + _f)      # sahne sırası oynasa da kare içi rastgelelik aynı yerden başlar
	if _f <= 0 or _f % 30 == 0:
		_tara()


## Tohumsuz üye üreteçleri (RandomNumberGenerator.new() her açılışta başka tohum alır) düğüm ağaca girerken, _ready'den önce tohumlanır
var _uretec := {}      # betik → üreteç üyelerinin adları
var _sayac := 0
func _tohumla(n: Node) -> void:
	if _iz != null:
		_iz_yaz(n)
	var b := n.get_script() as Script
	if b == null:
		return
	if not _uretec.has(b):
		var l: Array = []
		for p: Dictionary in n.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and n.get(p["name"]) is RandomNumberGenerator:
				l.append(p["name"])
		_uretec[b] = l
	for ad in _uretec[b]:
		_sayac += 1
		(n.get(ad) as RandomNumberGenerator).seed = hash("%s.%s.%d" % [b.resource_path, ad, _sayac])


var _iz: FileAccess
var _iz_r := RandomNumberGenerator.new()
var _iz_n := 0
func _iz_yaz(n: Node) -> void:
	var v := randi()
	var k := 0
	while k < 100000 and _iz_r.randi() != v:
		k += 1
	if k > 0:
		var b := n.get_script() as Script
		_iz.store_line("%d %d %s %s" % [_iz_n, k, n.get_class(), b.resource_path if b != null else str(n.name)])
	_iz_n += 1
	_iz_r.seed = _iz_n
	seed(_iz_n)


func _tara() -> void:
	for n: Node in get_tree().root.find_children("*", "", true, false):
		var b := n.get_script() as Script
		if b == null or _bilinen.has(n.get_instance_id()):
			continue
		_bilinen[n.get_instance_id()] = true
		var ad := b.resource_path.get_file().get_basename()
		var dg: Array = []
		for p: Dictionary in n.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p["name"]).begins_with("_yerel"):
				dg.append(String(p["name"]))
		if ad in _hedef:
			_dug.append([n, ad, dg])
			if _f > 0:
				print("BOLUM yeni #%d kare=%d %s %s" % [_dug.size() - 1, _f, ad, get_tree().current_scene.get_path_to(n)])
			_d.store_32(0x54414e49)      # tanım: sıra no, betik adı, değişkenler
			_d.store_32(_dug.size() - 1)
			_d.store_pascal_string(ad)
			_d.store_pascal_string(",".join(dg))


func _kare_sonu() -> void:
	if not _bas:
		return
	if str(_arg["cizim"]) == "1":      # aktarım pencereli oyundaki gibi kişilerin adımından sonra
		var gd := preload("res://scripts/npc/g_deri.gd")
		if get_tree().process_frame.is_connected(gd._tum):
			get_tree().process_frame.disconnect(gd._tum)
		gd._tum()
	if _f <= 0:
		return
	_d.store_32(0x4B415245)
	_d.store_32(_f)
	for i in _dug.size():
		var n = _dug[i][0]
		if not is_instance_valid(n) or not (n as Node).is_inside_tree():
			continue
		var h := PackedInt32Array()
		for ad: String in _dug[i][2]:
			h.append(_oz(n.get(ad), 0))
			if _f >= _ay[0] and _f <= _ay[1] and (str(_arg["dugum"]) == "-1" or str(i) in str(_arg["dugum"]).split(",")):
				_ayr.store_line("%d %d %s.%s = %s" % [_f, i, _dug[i][1], ad, _metin(n.get(ad))])
		if _f >= _ay[0] and _f <= _ay[1] and str(i) in str(_arg["dugum"]).split(","):
			_dok("%d %d rig" % [_f, i], n.get("rig"), 0)
			_dok("%d %d gderi" % [_f, i], (n as Node).get_node_or_null("GDeri"), 0)
		h.append(_alt(n))
		_d.store_32(i)
		_d.store_32(h.size())
		_d.store_buffer(h.to_byte_array())
	_d.store_32(0xffffffff)
	if _f >= int(_arg["kare"]):
		_d.close()
		print("BOLUM bitti dugum=%d" % _dug.size())
		set_process(false)
		_bas = false
		get_tree().quit()


## Nesnenin betik üyeleri; betikli yardımcı nesneler (baş, göz, yüz) iki düzey açılır
func _dok(on: String, o: Variant, duzey: int) -> void:
	if not is_instance_valid(o):
		return
	for p: Dictionary in (o as Object).get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v: Variant = (o as Object).get(p["name"])
			_ayr.store_line("%s.%s = %s" % [on, p["name"], _metin(v)])
			if duzey < 2 and v is RefCounted and (v as RefCounted).get_script() != null:
				_dok("%s.%s" % [on, p["name"]], v, duzey + 1)


func _metin(v: Variant) -> String:
	if v is Node3D and is_instance_valid(v) and (v as Node3D).is_inside_tree():
		return "%s %s" % [(v as Node3D).name, var_to_str((v as Node3D).transform)]
	return var_to_str(v).left(4000) if typeof(v) in [TYPE_FLOAT, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_BASIS, TYPE_TRANSFORM3D, TYPE_QUATERNION] else str(v).left(4000)


## Altındaki düğümlerin dünya yeri ve görünürlüğü (iki düzey)
func _alt(n: Node) -> int:
	var h := 5381
	for c: Node in n.get_children():
		h = _kat(h, _nesne(c))
		for e: Node in c.get_children():
			h = _kat(h, _nesne(e))
	return h


func _kat(h: int, x: int) -> int:
	return (h * 33 + x) & 0x7fffffff


func _nesne(o: Object) -> int:
	if o is Node3D:
		return _kat(hash((o as Node3D).global_transform) if (o as Node3D).is_inside_tree() else 3, int((o as Node3D).visible))
	return hash(o.get_class())


func _oz(v: Variant, d: int) -> int:
	match typeof(v):
		TYPE_OBJECT:
			return 1 if not is_instance_valid(v) else _nesne(v)
		TYPE_ARRAY:
			var h := 17
			if d < 5:
				for x in v:
					h = _kat(h, _oz(x, d + 1))
			return _kat(h, (v as Array).size())
		TYPE_DICTIONARY:
			var h := 19
			if d < 5:
				for k in v:      # anahtar nesne kimliği olabilir: yalnız değerler, sırayla
					h = _kat(h, _oz(v[k], d + 1))
			return _kat(h, (v as Dictionary).size())
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return 23
		TYPE_INT:
			return 29 if absi(v) > 1 << 31 else hash(v)      # nesne kimliği (koşudan koşuya değişir)
	return hash(v) & 0x7fffffff
