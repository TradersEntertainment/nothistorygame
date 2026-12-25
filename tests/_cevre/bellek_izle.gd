extends Node
## Bellek izleyici (BELLEK44). İki kullanım:
##  bassiz.sh res://tests/_cevre/bellek_izle.tscn --izle=7            : bölümü açar, oyuncu durur, 10 sn'de bir satır, iki döküm ve farkı
##  bassiz.sh res://tests/_cevre/bellek_izle.tscn --zincir=7,43o,10l  : bölümleri art arda açar, kapatır; her kapanışta kalan
##  ET=bellek kapak.sh "/../../tests/_cevre/bellek_izle" --adet=0 --bekle=9999 --izle=… : aynı iş pencerede
## --dur=<sn> bölüm başına bekleme, --ilk=<sn> ilk dökümden önceki yerleşme, --kademe=1: kapanınca önbellek dökümü
const MB := 1048576.0
const PLAN := "D:/oyun_gecici/bellek44/plan.txt"
var _a := {}
var _t0 := 0
var _iz: FileAccess
var _gor := {}
var _adlar: Array = []      # [[Script, ad, yol]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	if not _a.has("plan") and DisplayServer.get_name() != "headless" and FileAccess.file_exists(PLAN):
		_a["plan"] = PLAN
	if _a.has("plan"):      # kuyrukta beklerken karar değişebilir: "ad=değer" satırları başlarken okunur
		for s in FileAccess.get_file_as_string(_a["plan"]).split("\n", false):
			_a[s.get_slice("=", 0).strip_edges()] = s.substr(s.find("=") + 1).strip_edges()
		_yaz("BLK plan %s" % _a)
	if _a.has("supur"):
		load("res://scripts/level/bellek.gd").acik = _a["supur"] == "1"
	if get_tree().current_scene == self:
		reparent.call_deferred(get_tree().root)
		await get_tree().process_frame
		await get_tree().process_frame
	_t0 = Time.get_ticks_msec()
	_yaz("BLK pid=%d surum=%s surucu=%s" % [OS.get_process_id(), "ayikla" if OS.is_debug_build() else "yayin", DisplayServer.get_name()])
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	_satir("bos")
	if _a.has("sondaj"):
		await _sondaj()
	if _a.has("izle"):
		await _izle(_a["izle"])
	if _a.has("zincir"):
		await _zincir((_a["zincir"] as String).split(","))
	if _a.has("zincir2"):      # aynı koşuda ikinci tur, süpürge açık
		load("res://scripts/level/bellek.gd").acik = true
		_a.erase("kademe")
		await _zincir((_a["zincir2"] as String).split(","))
	_satir("son")
	get_tree().quit()


func _sahne(b: String) -> void:
	var no := int(b)      # boot.gd'deki varsayılanlar
	if no in Siege.ORDER:
		GameState.ensure_defaults_for(12)
		GameState.flags["siege_side"] = "O" if b.ends_with("o") else "B"
	elif no > 1:
		GameState.ensure_defaults_for(mini(no, GameState.LATEST_CHAPTER))
	GameState.changing = false
	GameState.change_scene("res://scenes/chapter%s.tscn" % b, false)
	for k in 3:
		await get_tree().process_frame
	for k in 2400:
		var c := get_tree().current_scene
		if c != null and c.is_node_ready() and not GameState.changing:
			return
		await get_tree().process_frame


func _izle(b: String) -> void:
	await _sahne(b)
	_satir("acildi")
	await _bekle(float(_a.get("ilk", "25")))
	_satir("yerlesti")
	var d0 := _dokum()
	var dugum0 := _dugum_say()
	_buyuk(d0, "ILK")
	var son := Time.get_ticks_msec() + int(float(_a.get("dur", "90")) * 1000.0)
	while Time.get_ticks_msec() < son:
		await _bekle(10.0)
		_satir("dur")
	_fark(d0, _dokum(), dugum0, _dugum_say())


func _zincir(bl: PackedStringArray) -> void:
	var on := {}
	for b in bl:
		await _sahne(b)
		_satir("ac " + b)
		var son := Time.get_ticks_msec() + int(float(_a.get("dur", "12")) * 1000.0)
		while Time.get_ticks_msec() < son:
			await _bekle(10.0)
			_satir("dur " + b)
		get_tree().unload_current_scene()
		for k in 20:
			await get_tree().process_frame
		await _bekle(1.5)
		_satir("BOS " + b)
		if _a.has("kademe"):
			var d := _dokum()
			_buyuk(d, "KALAN " + b) if on.is_empty() else _fark(on, d, {}, {})
			on = d
		for n in get_tree().root.get_children():
			_yaz("BLK kok: %s %s %d" % [n.name, n.get_class(), _dugum_alt(n)])


func _yaz(t: String) -> void:
	print(t)
	if _a.has("iz"):      # günlük boruda bekletilirse de okunabilsin
		if _iz == null:
			_iz = FileAccess.open(_a["iz"], FileAccess.WRITE)
		_iz.store_line(t)
		_iz.flush()


## Sürücü payı: 40 adet 2048² mip'li doku (sıkıştırmasız ve sıkıştırılmış) ayrılmış bellekte ne kadar tutuyor, silinince dönüyor mu
func _sondaj() -> void:
	for f: int in [Image.FORMAT_RGBA8, Image.FORMAT_DXT5]:
		var im := Image.create(2048, 2048, true, Image.FORMAT_RGBA8)
		im.fill(Color(0.3, 0.5, 0.7))
		im.generate_mipmaps()
		if f != Image.FORMAT_RGBA8:
			im.compress(Image.COMPRESS_S3TC)
		await _bekle(4.0)
		_satir("sondaj once bicim=%d boy=%.1fMB" % [im.get_format(), im.get_data_size() / MB])
		var t: Array = []
		for i in 40:
			t.append(ImageTexture.create_from_image(im))
			await get_tree().process_frame
		await _bekle(4.0)
		_satir("sondaj 40 doku (cizilmedi)")
		var kap := Control.new()
		get_tree().root.add_child(kap)
		for x: Texture2D in t:
			var r := TextureRect.new()
			r.texture = x
			kap.add_child(r)
		await _bekle(4.0)
		_satir("sondaj 40 doku (cizildi)")
		kap.free()
		t.clear()
		await _bekle(4.0)
		_satir("sondaj silindi")


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout


func _satir(ad: String) -> void:
	_yaz("BLK %s t=%.0f unix=%.0f sabit=%.0f nesne=%d kaynak=%d dugum=%d yetim=%d | video=%.0f doku=%.0f tampon=%.0f fps=%d" % [ad, (Time.get_ticks_msec() - _t0) / 1000.0,
		Time.get_unix_time_from_system(), Performance.get_monitor(Performance.MEMORY_STATIC) / MB, Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MB, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MB, Engine.get_frames_per_second()])


func _dugum_alt(n: Node) -> int:
	var s := 1
	for c in n.get_children(true):
		s += _dugum_alt(c)
	return s


func _dugum_say() -> Dictionary:
	var r := {}
	var sira: Array = [get_tree().root]
	while not sira.is_empty():
		var n: Node = sira.pop_back()
		var sc: Script = n.get_script()
		var k := n.get_class() + (":" + sc.resource_path.get_file() if sc else "") + (" ust=" + String(n.get_parent().name).rstrip("0123456789@") if n.get_parent() and not sc else "")
		r[k] = int(r.get(k, 0)) + 1
		sira.append_array(n.get_children(true))
	return r


## {"betik|alan": [bayt, adet]}: statik önbellekler ve ağaçtaki düğümlerin betik alanları. Bir nesne ilk bulunduğu yere yazılır.
func _dokum() -> Dictionary:
	_gor = {}
	var r := {}
	if _adlar.is_empty():
		_topla("res://scripts")
	for e: Array in _adlar:
		var v: Variant = (e[0] as Script).get(e[1])
		if v == null:
			continue
		r["S %s.%s" % [e[2], e[1]]] = [_boy(v, 0), v.size() if v is Dictionary or v is Array else 1]
	var alan := {}
	var sira: Array = [get_tree().root]
	while not sira.is_empty():
		var n: Node = sira.pop_back()
		_gor[n.get_instance_id()] = true
		sira.append_array(n.get_children(true))
	sira = [get_tree().root]
	while not sira.is_empty():
		var n: Node = sira.pop_back()
		sira.append_array(n.get_children(true))
		var sc: Script = n.get_script()
		if sc != null:
			if not alan.has(sc):
				var l: Array = []
				for p in n.get_property_list():
					if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
						l.append(p["name"])
				alan[sc] = l
			for p: String in alan[sc]:
				var v: Variant = n.get(p)
				var t := typeof(v)
				if t < TYPE_OBJECT and t != TYPE_STRING:
					continue
				var b := _boy(v, 0)
				if b > 0:
					_ekle(r, "D %s.%s" % [sc.resource_path.get_file(), p], b, v.size() if t >= TYPE_DICTIONARY else 1)
		for m in n.get_meta_list():
			_ekle(r, "M meta.%s" % m, _boy(n.get_meta(m), 0), 1)
		if n is MeshInstance3D:
			_ekle(r, "N MeshInstance3D.mesh", _boy(n.mesh, 0), 1)
			_ekle(r, "N MeshInstance3D.malzeme", _boy(n.material_override, 0), 1)
			for i in n.get_surface_override_material_count():
				_ekle(r, "N MeshInstance3D.malzeme", _boy(n.get_surface_override_material(i), 0), 1)
		elif n is MultiMeshInstance3D and n.multimesh:
			_ekle(r, "N MultiMesh", _boy(n.multimesh, 0), 1)
		elif n is CollisionShape3D and n.shape:
			_ekle(r, "N CollisionShape3D", _boy(n.shape, 0), 1)
		elif n is AudioStreamPlayer or n is AudioStreamPlayer3D:
			_ekle(r, "N ses", _boy(n.stream, 0), 1)
		elif n is AnimationPlayer:
			for l in n.get_animation_library_list():
				_ekle(r, "N AnimationPlayer", _boy(n.get_animation_library(l), 0), 1)
		elif n is TextureRect:
			_ekle(r, "N TextureRect", _boy(n.texture, 0), 1)
	_gor = {}
	return r


func _ekle(r: Dictionary, k: String, b: int, n: int) -> void:
	var e: Array = r.get(k, [0, 0])
	r[k] = [int(e[0]) + b, int(e[1]) + n]


func _topla(d: String) -> void:
	for x in DirAccess.get_directories_at(d):
		if not x.begins_with("_"):
			_topla(d.path_join(x))
	var re := RegEx.create_from_string("(?m)^\\s*static var (\\w+)")
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".gd"):
			var yol := d.path_join(f)
			if not ResourceLoader.has_cached(yol):
				continue
			var sc := load(yol) as Script
			for m in re.search_all(FileAccess.get_file_as_string(yol)):
				_adlar.append([sc, m.get_string(1), yol.trim_prefix("res://scripts/")])


func _boy(v: Variant, der: int) -> int:
	if der > 9:
		return 0
	match typeof(v):
		TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH:
			return 32 + 4 * String(v).length()
		TYPE_DICTIONARY:
			return _dizi((v as Dictionary).keys(), der) + _dizi((v as Dictionary).values(), der) + 40 * (v as Dictionary).size() + 64
		TYPE_ARRAY:
			return _dizi(v, der)
		TYPE_PACKED_BYTE_ARRAY:
			return v.size()
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY:
			return v.size() * 4
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			return v.size() * 8
		TYPE_PACKED_VECTOR3_ARRAY:
			return v.size() * 12
		TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			return v.size() * 16
		TYPE_PACKED_STRING_ARRAY:
			return v.size() * 60
		TYPE_OBJECT:
			return _nesne(v, der)
	return 0


func _dizi(a: Array, der: int) -> int:
	var n := a.size()
	var s := 24 * n + 48
	if n == 0:
		return s
	if n > 3000 and typeof(a[0]) != TYPE_OBJECT:      # uzun sayı/küçük dizi listesi: örnekle
		var o := 0
		var adim := n / 300
		for i in range(0, n, adim):
			o += _boy(a[i], der + 1)
		return s + o * adim
	for x: Variant in a:
		s += _boy(x, der + 1)
	return s


func _nesne(o: Variant, der: int) -> int:
	if not is_instance_valid(o):
		return 0
	var id: int = o.get_instance_id()
	if _gor.has(id):
		return 0
	_gor[id] = true
	if o is Node:      # ağaç dışında tutulan dal
		var s := 1500
		if o.is_inside_tree():
			return 0
		if o is MeshInstance3D:
			s += _boy(o.mesh, der + 1)
		elif o is MultiMeshInstance3D:
			s += _boy(o.multimesh, der + 1)
		for c in o.get_children(true):
			s += _nesne(c, der)
		return s
	if o is ArrayMesh:
		var s := 800
		for i in o.get_surface_count():
			var f: int = o.surface_get_format(i)
			s += o.surface_get_array_len(i) * (20 + (4 if f & Mesh.ARRAY_FORMAT_COLOR else 0) + (8 if f & Mesh.ARRAY_FORMAT_TEX_UV else 0) + (16 if f & Mesh.ARRAY_FORMAT_BONES else 0)) + o.surface_get_array_index_len(i) * 3
			s += _boy(o.surface_get_material(i), der + 1)
		return s
	if o is MultiMesh:
		return o.instance_count * (48 + (16 if o.use_colors else 0) + (16 if o.use_custom_data else 0)) + _boy(o.mesh, der + 1)
	if o is Image:
		return o.get_data_size()
	if o is ImageTexture:
		return int(o.get_width() * o.get_height() * _bpp(o.get_format()) * (1.33 if o.has_mipmaps() else 1.0)) if o.has_method("get_format") else o.get_width() * o.get_height() * 4
	if o is CompressedTexture2D:
		return int(o.get_width() * o.get_height() * 1.33)
	if o is ViewportTexture:
		return 0
	if o is Texture2D:
		return o.get_width() * o.get_height() * 4
	if o is ShaderMaterial:
		var s := 1500
		if o.shader:
			s += _boy(o.shader, der + 1)
			for u in o.shader.get_shader_uniform_list():
				s += _boy(o.get_shader_parameter(u["name"]), der + 1)
		return s
	if o is BaseMaterial3D:
		var s := 2500
		for t in 18:
			s += _boy(o.get_texture(t), der + 1)
		return s
	if o is Shader:
		return 800 + 4 * o.code.length()
	if o is AudioStreamWAV:
		return o.data.size()
	if o is AudioStreamMP3:
		return o.data.size()
	if o is AnimationLibrary:
		var s := 200
		for k in o.get_animation_list():
			s += _boy(o.get_animation(k), der + 1)
		return s
	if o is Animation:
		var s := 600
		for i in o.get_track_count():
			s += 150 + o.track_get_key_count(i) * 32
		return s
	if o is ConcavePolygonShape3D:
		return o.get_faces().size() * 12 * 3
	if o is ConvexPolygonShape3D:
		return o.points.size() * 30
	if o is Skin:
		return o.get_bind_count() * 80
	if o is PackedScene:
		return _boy(o.get("_bundled"), der + 1)
	if o is Script:
		return 0
	var s := 300
	if o is RefCounted and o.get_script() != null:
		for p in o.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				s += _boy(o.get(p["name"]), der + 1)
	return s


func _bpp(f: int) -> float:
	match f:
		Image.FORMAT_L8, Image.FORMAT_R8, Image.FORMAT_DXT5, Image.FORMAT_BPTC_RGBA:
			return 1.0
		Image.FORMAT_DXT1:
			return 0.5
		Image.FORMAT_RGB8:
			return 3.0
		Image.FORMAT_RGBAF:
			return 16.0
		Image.FORMAT_RGBAH:
			return 8.0
		Image.FORMAT_LA8, Image.FORMAT_RG8, Image.FORMAT_RH:
			return 2.0
	return 4.0


func _buyuk(d: Dictionary, ad: String) -> void:
	var l: Array = []
	var top := 0
	for k: String in d:
		l.append([d[k][0], k, d[k][1]])
		top += int(d[k][0])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	_yaz("BLK DOKUM %s toplam=%.0f MB" % [ad, top / MB])
	for e: Array in l.slice(0, int(_a.get("satir", "30"))):
		_yaz("BLK   %8.2f MB  %6d  %s" % [e[0] / MB, e[2], e[1]])


func _fark(d0: Dictionary, d1: Dictionary, n0: Dictionary, n1: Dictionary) -> void:
	var l: Array = []
	for k: String in d1:
		var e: Array = d0.get(k, [0, 0])
		if absi(d1[k][0] - e[0]) > 20000 or absi(d1[k][1] - e[1]) > 20:
			l.append([d1[k][0] - e[0], k, d1[k][1] - e[1]])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	_yaz("BLK FARK (artan alanlar)")
	for e: Array in l.slice(0, int(_a.get("satir", "30"))):
		_yaz("BLK   %+8.2f MB  %+6d  %s" % [e[0] / MB, e[2], e[1]])
	var g: Array = []
	for k: String in n1:
		if absi(int(n1[k]) - int(n0.get(k, 0))) > 2:
			g.append([int(n1[k]) - int(n0.get(k, 0)), k])
	g.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for e: Array in g.slice(0, 15):
		_yaz("BLK dugum %+d %s" % [e[0], e[1]])
