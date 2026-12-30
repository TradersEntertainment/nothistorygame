extends Node
## Bellek izleyici (BELLEK44). İki kullanım:
##  bassiz.sh res://tests/_cevre/bellek_izle.tscn --izle=7            : bölümü açar, oyuncu durur, 10 sn'de bir satır, iki döküm ve farkı
##  bassiz.sh res://tests/_cevre/bellek_izle.tscn --zincir=7,43o,10l  : bölümleri art arda açar, kapatır; her kapanışta kalan
##  ET=bellek kapak.sh "/../../tests/_cevre/bellek_izle" --adet=0 --bekle=9999 --izle=… : aynı iş pencerede
##  bassiz.sh res://tests/_cevre/bellek_izle.tscn --gec=4,31o --tur=5 : bölümler arasında OYUNUN KENDİ YOLUYLA gidip gelir
##    (change_scene; sahne boşaltılmaz), her geçişten sonra bir satır; aynı bölümün son iki gelişi arasında artış varsa FAIL
## --dur=<sn> bölüm başına bekleme, --ilk=<sn> ilk dökümden önceki yerleşme, --kademe=1: kapanınca önbellek dökümü
const MB := 1048576.0
var _a := {}
var _t0 := 0
var _iz: FileAccess
var _gor := {}
var _kn := 0
var _adlar: Array = []      # [[Script, ad, yol]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	if _a.has("plan"):      # kuyrukta beklerken karar değişebilir: "ad=değer" satırları başlarken okunur
		for s in FileAccess.get_file_as_string(_a["plan"]).split("\n", false):
			_a[s.get_slice("=", 0).strip_edges()] = s.substr(s.find("=") + 1).strip_edges()
		_yaz("BLK plan %s" % _a)
	if _a.has("supur"):
		load("res://scripts/level/bellek.gd").acik = _a["supur"] == "1"
	if get_tree().current_scene == self:      # açık sahne sayılırsa ilk bölüm geçişi aracı da siler (ekransız koşular ilk satırda kalıyordu)
		get_tree().current_scene = null
	_t0 = Time.get_ticks_msec()
	_yaz("BLK pid=%d surum=%s surucu=%s supurge=%s" % [OS.get_process_id(), "ayikla" if OS.is_debug_build() else "yayin", DisplayServer.get_name(),
		load("res://scripts/level/bellek.gd").acik])
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	_satir("bos")
	if _a.has("sondaj"):
		await _sondaj()
	if _a.has("sondaj2"):
		await _sondaj2()
	if _a.has("sondaj3"):
		await _sondaj3()
	if _a.has("izle"):
		await _izle(_a["izle"])
	if _a.has("gec"):
		await _gecis((_a["gec"] as String).split(","), int(_a.get("tur", "5")))
	if _a.has("zincir"):
		await _zincir((_a["zincir"] as String).split(","))
	if _a.has("zincir2"):      # aynı koşuda ikinci tur, süpürge açık
		load("res://scripts/level/bellek.gd").acik = true
		_a.erase("kademe")
		await _zincir((_a["zincir2"] as String).split(","))
	_satir("son")
	if _a.has("soy"):
		await _soy()
		_satir("soyuldu")
	get_tree().quit()


func _sahne(b: String) -> void:
	var no := int(b)      # boot.gd'deki varsayılanlar
	if no in Siege.ORDER:
		GameState.ensure_defaults_for(12)
		GameState.flags["siege_side"] = "O" if b.ends_with("o") else "B"
	elif no > 1:
		GameState.ensure_defaults_for(mini(no, GameState.LATEST_CHAPTER))
	GameState.skip_title = true      # 1. bölüm başlık ekranıyla değil evle açılsın
	GameState.changing = false
	GameState.change_scene("res://scenes/chapter%s.tscn" % b, false)
	for k in 3:
		await get_tree().process_frame
	var hazir := 0
	for k in 2400:
		var c := get_tree().current_scene
		if c != null and c.is_node_ready():
			if hazir == 0:
				hazir = Time.get_ticks_msec()
				_satir("hazir %s (degisiyor=%s)" % [b, GameState.changing])
			if not GameState.changing or Time.get_ticks_msec() - hazir > 40000:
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


## Bölümden bölüme gidip gelme. İlk iki tur önbellekleri doldurur; ondan sonra aynı bölüme her gelişte ölçülen değer durmalı
const GEC_PAY := {"sabit": 12.0, "video": 12.0, "kaynak": 40.0, "nesne": 400.0, "yetim": 5.0}      # tur başına izin verilen artış


func _gecis(bl: PackedStringArray, tur: int) -> void:
	var olc := {}      # bölüm → [tur başına ölçüm]
	var d0 := {}
	var n0 := {}
	var once := {}      # bölüm → önceki gelişte sahnenin tuttuğu nesneler
	for i in tur:
		for b in bl:
			var t_gec := Time.get_ticks_msec()
			await _sahne(b)
			while GameState._loader != null and Time.get_ticks_msec() - t_gec < 400000:      # oyuncunun beklediği: perde kalkana dek
				get_tree().paused = false
				await get_tree().process_frame
			_yaz("PERDE %d %s sn=%.1f" % [i + 1, b, (Time.get_ticks_msec() - t_gec) / 1000.0])
			await _bekle(float(_a.get("dur", "8")))
			_satir("GEC %d %s" % [i + 1, b])
			if _a.has("kare"):
				get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/gecis_%s_%d_%s.jpg" % [_a["kare"], i + 1, b])
			if b == _a.get("yetim", ""):      # --yetim=<bölüm>: oraya her gelişte sahipsiz kalan düğümlerin adları
				_yetimler(i + 1)
			if not olc.has(b):
				olc[b] = []
			olc[b].append(_olcu())
			if _a.has("fark"):
				var simdi := _tara_sahne()
				if once.has(b):
					_sizinti(once[b], simdi, "%d %s" % [i + 1, b])
				once[b] = simdi
			if b == bl[0] and _a.has("fark"):      # aynı bölümün ikinci ve son gelişi arasında ne arttı
				if i == 1:
					d0 = _dokum()
					n0 = _dugum_say()
					_yetimler(1)
				elif i == tur - 1:
					_fark(d0, _dokum(), n0, _dugum_say())
					_yetimler(2)
	var artan: Array = []
	for b: String in olc:
		var l: Array = olc[b]
		if l.size() < 3:
			continue
		for k: String in GEC_PAY:
			var egim: float = (l[-1][k] - l[1][k]) / (l.size() - 2)
			var s := "%s %s: %s | tur basina %+.1f (pay %.0f)" % [b, k, " ".join(l.map(func(o: Dictionary) -> String: return "%.0f" % o[k])), egim, GEC_PAY[k]]
			_yaz("BLK EGIM " + s)
			if egim > GEC_PAY[k]:
				artan.append(s)
	_yaz("BELLEKGECIS %s bolum=%s tur=%d artan=%d" % ["PASS" if artan.is_empty() and tur >= 3 else "FAIL", ",".join(bl), tur, artan.size()])


## Sahnenin (düğümler, betik alanları, içlerindeki listeler) tuttuğu her nesnenin kimliği → nerede durduğu. Aynı bölüme bir sonraki
## gelişte hâlâ yaşayan ama yeni sahnenin tutmadığı nesne sızıntıdır: ortak önbellektekiler yeni sahnede de olduğundan elenir.
var _tar := {}
var _tar_son := 0
var _tar_alan := {}      # betik → taranacak alanlar

func _tara_sahne() -> Dictionary:
	_tar = {}
	var t0 := Time.get_ticks_msec()
	_tar_son = t0 + 40000
	for k in get_tree().root.get_children():
		if k != self:
			_tara_dugum(k)
	_yaz("BLK tarandi nesne=%d ms=%d%s" % [_tar.size(), Time.get_ticks_msec() - t0, "" if Time.get_ticks_msec() < _tar_son else " (yarim: sure doldu)"])
	var r := _tar
	_tar = {}
	return r


func _tara_dugum(kok: Node) -> void:
	var l: Array[Node] = [kok]
	while not l.is_empty():
		var n: Node = l.pop_back()
		if _tar.has(n.get_instance_id()):
			continue
		var pr := n.get_parent()
		_tar[n.get_instance_id()] = "dugum %s/%s" % [_sade(pr.name) if pr != null else "-", _sade(n.name)]
		if n is MeshInstance3D:
			_tara_deger((n as MeshInstance3D).mesh, "ag " + _sade(n.name), 0)
			_tara_deger((n as MeshInstance3D).material_override, "ag " + _sade(n.name), 0)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			_tara_deger((n as MultiMeshInstance3D).multimesh, "coklu " + _sade(n.name), 0)
			_tara_deger((n as MultiMeshInstance3D).multimesh.mesh, "coklu " + _sade(n.name), 0)
		elif n is CollisionShape3D:
			_tara_deger((n as CollisionShape3D).shape, "bicim " + _sade(n.name), 0)
		_tara_alan(n)
		l.append_array(n.get_children(true))


## Sondaki sayılar atılır (@Node3D@1234, Ev_17): aynı türden olanlar bir satırda toplansın
func _sade(ad: String) -> String:
	return ad.rstrip("0123456789_@").left(32)


func _tara_alan(o: Object) -> void:
	var b: Script = o.get_script()
	if b == null or Time.get_ticks_msec() > _tar_son:
		return
	if not _tar_alan.has(b):
		var ad := PackedStringArray()
		for q: Dictionary in b.get_script_property_list():
			if q["type"] in [TYPE_NIL, TYPE_OBJECT, TYPE_DICTIONARY, TYPE_ARRAY, TYPE_CALLABLE] and not q["usage"] & (PROPERTY_USAGE_CATEGORY | PROPERTY_USAGE_GROUP):
				ad.append(q["name"])
		_tar_alan[b] = [b.resource_path.get_file() if b.resource_path != "" else "ic", ad]
	for a: String in _tar_alan[b][1]:
		_tara_deger(o.get(a), "%s.%s" % [_tar_alan[b][0], a], 0)


func _tara_deger(v: Variant, yer: String, derin: int) -> void:
	if derin > 9:
		return
	match typeof(v):
		TYPE_OBJECT:
			if not is_instance_valid(v) or _tar.has(v.get_instance_id()):
				return
			if v is Node:
				if not (v as Node).is_inside_tree():
					_tar_yetim(v as Node, yer)
				return
			_tar[v.get_instance_id()] = "%s %s" % [yer, v.get_class()]
			_tara_alan(v)
		TYPE_ARRAY:
			for x: Variant in v:
				if typeof(x) in [TYPE_OBJECT, TYPE_DICTIONARY, TYPE_ARRAY, TYPE_CALLABLE]:
					_tara_deger(x, yer, derin + 1)
				elif (v as Array).is_typed():
					break
		TYPE_DICTIONARY:
			for k: Variant in v:
				if typeof(k) == TYPE_OBJECT:
					_tara_deger(k, yer, derin + 1)
				var x: Variant = v[k]
				if typeof(x) in [TYPE_OBJECT, TYPE_DICTIONARY, TYPE_ARRAY, TYPE_CALLABLE]:
					_tara_deger(x, "%s.%s" % [yer, k] if derin < 2 and typeof(k) == TYPE_STRING and not (k as String).is_valid_int() and k.length() < 14 else yer, derin + 1)
		TYPE_CALLABLE:
			if (v as Callable).is_valid():
				for x: Variant in (v as Callable).get_bound_arguments():
					_tara_deger(x, yer + "()", derin + 1)


func _tar_yetim(n: Node, yer: String) -> void:
	while n.get_parent() != null:
		n = n.get_parent()
	if not _tar.has(n.get_instance_id()):
		var once := _tar.size()
		_tara_dugum(n)
		_tar[n.get_instance_id()] = "yetim(%s) %s +%d" % [yer, _sade(n.name), _tar.size() - once]


func _sizinti(once: Dictionary, simdi: Dictionary, ad: String) -> void:
	var g := {}
	var n := 0
	var kose := 0
	for id: int in once:
		if simdi.has(id) or not is_instance_id_valid(id):
			continue
		var o := instance_from_id(id)
		var y: String = once[id]
		if not g.has(y):
			g[y] = [0, 0, 0]
		g[y][0] += 1
		n += 1
		if o is RefCounted:
			g[y][2] = maxi(g[y][2], (o as RefCounted).get_reference_count())
		if o is ArrayMesh:
			for i in (o as ArrayMesh).get_surface_count():
				g[y][1] += (o as ArrayMesh).surface_get_array_len(i)
				kose += (o as ArrayMesh).surface_get_array_len(i)
	var s: Array = g.keys()
	s.sort_custom(func(p: String, q: String) -> bool: return g[p][0] + g[p][1] / 20 > g[q][0] + g[q][1] / 20)
	_yaz("BLK SIZINTI %s: onceki gelisten kalan=%d kose=%d tur=%d" % [ad, n, kose, s.size()])
	for y: String in s.slice(0, 40):
		_yaz("BLK SZ %5d kose=%-8d tutan<=%d  %s" % [g[y][0], g[y][1], g[y][2], y])


## Ağaçta olmayan düğümlerin adları: iki dökümün farkı neyin bırakılmadığını gösterir ("Stray Node" satırları)
func _yetimler(no: int) -> void:
	_yaz("YETIM_BAS %d" % no)
	Node.print_orphan_nodes()
	_yaz("YETIM_SON %d" % no)


func _olcu() -> Dictionary:
	return {"sabit": Performance.get_monitor(Performance.MEMORY_STATIC) / MB, "video": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB,
		"kaynak": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), "nesne": Performance.get_monitor(Performance.OBJECT_COUNT),
		"yetim": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}


func _zincir(bl: PackedStringArray) -> void:
	var on := {}
	for b in bl:
		await _sahne(b)
		_satir("ac " + b)
		var son := Time.get_ticks_msec() + int(float(_a.get("dur", "12")) * 1000.0)
		while Time.get_ticks_msec() < son:
			await _bekle(10.0)
			_satir("dur " + b)
		_golge_say(b)
		_cesit_say(b)
		if _a.has("kare") and DisplayServer.get_name() != "headless":      # aynı bölüm zincirde ikinci kez gelince görüntü aynı mı
			_kn += 1
			DirAccess.make_dir_recursive_absolute(_a["kare"])
			get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [_a["kare"], _kn, b], 0.9)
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


## Sürücü payı 2: köşe tamponu, geri okuma, gölgelendirici, gölge haritası; her adımda bolge.py adres haritasını alır
func _sondaj2() -> void:
	var kap := Node3D.new()
	get_tree().root.add_child(kap)
	var kam := Camera3D.new()
	kap.add_child(kam)
	kam.position = Vector3(0, 0, 12)
	kam.current = true
	await _bekle(6.0)
	_satir("s2 bos")
	var sm := SphereMesh.new()
	sm.radial_segments = 200
	sm.rings = 200
	var arr := sm.get_mesh_arrays()
	var aglar: Array = []
	for i in 100:
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		aglar.append(am)
	await _bekle(6.0)
	_satir("s2 100 ag (cizilmedi) kose=%d" % (arr[0] as PackedVector3Array).size())
	for i in 100:
		var mi := MeshInstance3D.new()
		mi.mesh = aglar[i]
		mi.position = Vector3(i % 10 - 5, i / 10 - 5, 0)
		kap.add_child(mi)
	await _bekle(6.0)
	_satir("s2 100 ag (cizildi)")
	for am: ArrayMesh in aglar:
		am.surface_get_arrays(0)
	await _bekle(6.0)
	_satir("s2 100 ag geri okundu")
	var ml: Array = []
	for i in 100:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nuniform float a = %d.0;\nvoid fragment() { ALBEDO = vec3(sin(a * UV.x * %d.0), UV.y, a * 0.01); ROUGHNESS = 0.%d; }" % [i, i + 1, i + 1]
		var m := ShaderMaterial.new()
		m.shader = sh
		ml.append(m)
		(kap.get_child(i + 1) as MeshInstance3D).material_override = m
		await get_tree().process_frame
	await _bekle(6.0)
	_satir("s2 100 golgelendirici (isiksiz)")
	for i in 6:
		var o := OmniLight3D.new()
		o.position = Vector3(i - 3, 0, 3)
		o.omni_range = 30.0
		o.shadow_enabled = i < 3
		kap.add_child(o)
	var g := DirectionalLight3D.new()
	g.shadow_enabled = true
	kap.add_child(g)
	await _bekle(6.0)
	_satir("s2 100 golgelendirici (isikli ve golgeli cesit)")
	kap.free()
	ml.clear()
	aglar.clear()
	await _bekle(6.0)
	_satir("s2 silindi")


## Silinen gölgelendiricinin sürücüdeki yeri yeniden kullanılıyor mu: her turda 40 yeni kod çizilir, silinir; son iki tur ilk
## turun kodları (disk önbelleğinden), son tur aynı kodu 40 ayrı Shader'la kurar
func _sondaj3() -> void:
	var tuz := Time.get_ticks_usec() + int(Time.get_unix_time_from_system())
	await _bekle(6.0)
	_satir("s3 bos")
	var sakli: Array = []      # hiç çizilmeyen gölgelendirici (Isik'in yerine eşini koyduğu özgünler gibi) yer tutuyor mu
	for i in 40:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nuniform float a = 1.0;\nvoid fragment() { ALBEDO = vec3(cos(a * UV.x * %d.0), UV.y, a * 0.01); EMISSION = vec3(%d.0) * 0.0000002; }" % [i + 1, tuz % 1000000]
		var m := ShaderMaterial.new()
		m.shader = sh
		sakli.append(m)
		await get_tree().process_frame
	await _bekle(7.0)
	_satir("s3 40 cizilmeyen")
	sakli.clear()
	for tur in 7:
		var kap := Node3D.new()
		get_tree().root.add_child(kap)
		var kam := Camera3D.new()
		kap.add_child(kam)
		kam.position = Vector3(0, 0, 12)
		kam.current = true
		var bm := BoxMesh.new()
		for i in 40:
			var no: int = tur * 40 + i if tur < 4 else (i if tur < 6 else 0)
			var sh := Shader.new()
			sh.code = "shader_type spatial;\nuniform float a = 1.0;\nvoid fragment() { ALBEDO = vec3(sin(a * UV.x * %d.0), UV.y, a * 0.01); ROUGHNESS = %d.0 * 0.001; EMISSION = vec3(%d.0) * 0.0000001; }" % [no + 1, no, tuz % 1000000]
			var m := ShaderMaterial.new()
			m.shader = sh
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			mi.material_override = m
			mi.position = Vector3(i % 10 - 5, i / 10 - 5, 0)
			kap.add_child(mi)
			await get_tree().process_frame
		await _bekle(7.0)
		_satir("s3 tur%d dolu" % tur)
		kap.free()
		await _bekle(7.0)
		_satir("s3 tur%d silindi" % tur)


## Ağaçtaki malzemelerin gölgelendirici çeşitleri (görüntüsüz de çalışır): hazır malzeme anahtarları, her basamağın kaç değeri var
func _cesit_say(b: String) -> void:
	var ik: Object = load("res://scripts/level/isik.gd").new()
	var gor := {}
	var std := {}      # anahtar → [malzeme sayısı, örnek yol]
	var kod := {}
	var sira: Array = [get_tree().current_scene]
	while not sira.is_empty():
		var n: Node = sira.pop_back()
		sira.append_array(n.get_children(true))
		if not n is GeometryInstance3D:
			continue
		var l: Array = [n.material_override, n.material_overlay]
		var ag: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if ag != null and n.material_override == null:
			for i in ag.get_surface_count():
				l.append(n.get_active_material(i) if n is MeshInstance3D else ag.surface_get_material(i))
		for m: Material in l:
			while m != null and not gor.has(m):
				gor[m] = true
				if m is BaseMaterial3D:
					var k := str(ik.anahtar(m))
					if not std.has(k):
						std[k] = [0, "%s %s" % [m.resource_path.get_file() if m.resource_path != "" else m.resource_name, str(get_tree().current_scene.get_path_to(n)).right(70)]]
					std[k][0] += 1
				elif m is ShaderMaterial and m.shader != null:
					var h: int = m.shader.code.hash()
					if not kod.has(h):
						kod[h] = [0, {}, m.shader.resource_path + " " + m.shader.code.replace("shader_type spatial;", "").replace("\n", " ").strip_edges().left(110)]
					kod[h][0] += 1
					kod[h][1][m.shader] = true
				m = m.next_pass
	ik.free()
	var basamak := {}      # sıra no → {değer: anahtar sayısı}
	for k: String in std:
		for i in k.length():
			if not basamak.has(i):
				basamak[i] = {}
			basamak[i][k[i]] = int(basamak[i].get(k[i], 0)) + 1
	_yaz("BLK CESIT %s malzeme=%d std_anahtar=%d kod=%d shader_nesnesi=%d" % [b, gor.size(), std.size(), kod.size(), kod.values().reduce(func(t: int, e: Array) -> int: return t + e[1].size(), 0)])
	var bs := ""
	for i in basamak:
		if basamak[i].size() > 1:
			bs += " [%d]%s" % [i, str(basamak[i]).replace(" ", "")]
	_yaz("BLK   basamak" + bs)
	for k: String in std:
		_yaz("BLK   std %s x%d %s" % [k, std[k][0], std[k][1]])
	for h in kod:
		_yaz("BLK   kod x%d nesne=%d %s" % [kod[h][0], kod[h][1].size(), kod[h][2]])


## Açık bölümde kaç gölgelendirici var, kaçı aynı kodun ayrı kopyası
func _golge_say(b: String) -> void:
	var ik: Node = load("res://scripts/level/isik.gd").ornek
	if ik == null:
		return
	var kodlar := {}      # kod özeti → [adet, ilk satırları]
	var n := 0
	for sid: int in ik._yamali:
		var sh := instance_from_id(sid) as Shader if is_instance_id_valid(sid) else null
		if sh == null:
			continue
		n += 1
		var h := sh.code.hash()
		if not kodlar.has(h):
			kodlar[h] = [0, sh.resource_path + " " + sh.code.replace("shader_type spatial;", "").strip_edges().left(150).replace("\n", "|")]
		kodlar[h][0] += 1
	var std := {}
	var stdn := 0
	var olu := 0
	for id: int in ik._bitti:
		if not is_instance_id_valid(id):
			olu += 1
			continue
		var m := instance_from_id(id) as BaseMaterial3D
		if m == null:
			continue
		stdn += 1
		var k := ""
		for p in m.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and p["type"] in [TYPE_BOOL, TYPE_INT] and not p["name"] in ["render_priority", "resource_local_to_scene", "metallic_texture_channel", "uv1_offset"]:
				k += str(int(m.get(p["name"]))) + "."
		std[k] = int(std.get(k, 0)) + 1
	_yaz("BLK GOLGE %s ozgun_shader=%d ayri_kod=%d | std_malzeme=%d std_cesit=%d | esler: kod=%d es=%d cikan=%d yamali=%d bitti=%d olu=%d %s" % [b, n, kodlar.size(), stdn, std.size(),
		ik._kod.size(), ik._es.size(), ik._cikan.size(), ik._yamali.size(), ik._bitti.size(), olu, ik.sayac])
	var l: Array = kodlar.values()
	l.sort_custom(func(x: Array, z: Array) -> bool: return x[0] > z[0])
	for i in mini(25, l.size()):
		_yaz("BLK   x%d %s" % l[i])


func _bekle(sn: float) -> void:
	# Gerçek saatle beklenir ve oyun duraklatılmaz: açılıştaki uzun kare zamanlayıcıyı bir anda bitiriyor, odaksız pencere oyunu durduruyordu
	var son := Time.get_ticks_msec() + int(sn * 1000.0)
	while Time.get_ticks_msec() < son:
		get_tree().paused = false
		await get_tree().process_frame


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


## Koşunun SONUNDA: statik kapları tek tek boşaltıp gerçek bellek farkını ölçer (tahmin değil). Oyun bundan sonra kullanılmaz.
func _soy() -> void:
	_gor = {}
	if _adlar.is_empty():
		_topla("res://scripts")
	var l: Array = []
	for e: Array in _adlar:
		var v: Variant = (e[0] as Script).get(e[1])
		if (v is Dictionary or v is Array) and v.size() > 0 and not v.is_read_only():
			_gor = {}
			l.append([_boy(v, 0), e[2] + "." + e[1], v, v.size()])
	var ik: Node = load("res://scripts/level/isik.gd").ornek
	if ik != null:
		ik.set_process(false)
		for ad in ["_yamali", "_es", "_cikan", "_kod", "_bitti", "_hepsi", "_tara", "_bakilan"]:
			l.append([1 << 40, "Isik." + ad, ik.get(ad), ik.get(ad).size()])
	_gor = {}
	l.sort_custom(func(x: Array, z: Array) -> bool: return x[0] > z[0])
	var r: Array = []
	for i in mini(l.size(), 220):
		var s0 := Performance.get_monitor(Performance.MEMORY_STATIC)
		var v0 := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
		l[i][2].clear()
		await get_tree().process_frame
		await get_tree().process_frame
		r.append([(s0 - Performance.get_monitor(Performance.MEMORY_STATIC)) / MB, (v0 - Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / MB, l[i][1], l[i][3]])
	r.sort_custom(func(x: Array, z: Array) -> bool: return x[0] + x[1] > z[0] + z[1])
	for i in mini(40, r.size()):
		_yaz("BLK SOY sabit %.1f video %.1f  %s (%d)" % r[i])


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
		return int(o.get_width() * o.get_height() * _bpp(o.get_format()) * 1.33) if o.has_method("get_format") else o.get_width() * o.get_height() * 4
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
