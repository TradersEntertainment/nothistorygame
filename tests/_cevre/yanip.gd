extends Node
## YANIP SÖNEN YER ARAYICI: oyuncunun kendi kamerasıyla yürür, döner, durduğu yerde 1 cm ileri geri oynar; her kareyi diske, o karede değişen
## düğümleri (görünürlük, sayı, ağ, malzeme, ağaca giriş çıkış, ışık, sis) deftere yazar. Hesabı arac/yanip.py yapar.
##   bash C:/oyun/arac/yanip.sh <ad> <tur.json>
## tur.json: [{"bolum": "6", "bekle": 10, "kod": "", "hiz": 3.0, "yol": [[x,z],[x,z],…], "dur": [1,3]}]   x, z: oyuncunun dünya konumu;
## "gor": true ise [yan, ileri], doğduğu yere ve yöne göre. "yol" boşsa doğduğu yerin çevresinde 12 m'lik kare. "dur": bu duraklarda tam tur ve 1 cm oynama.

var surucu := false
var out := "D:/oyun_gecici/yanip"
var tur: Array = []
var _izle := {}              # örnek kimliği → [sayı, ağ, malzeme]
var _olay: Array = []        # bu karenin olayları
var _f: FileAccess           # kareler: [boy 4 bayt][jpg]
var _d: FileAccess           # defter: kare başına bir JSON satırı
var _n := 0
var _evre := ""
var _bagli := {}
var _isik := {}


func _ready() -> void:
	if not surucu:
		var r: Node = (load("res://tests/_cevre/yanip.gd") as GDScript).new()
		r.surucu = true
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--tur="):
			tur = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--tur=")))
	_kos.call_deferred()


func _kos() -> void:
	for s: Dictionary in tur:
		await _bolum(s)
	print("YANIP bitti")
	get_tree().quit()


func _bolum(s: Dictionary) -> void:
	var b := str(s["bolum"])
	GameState.reset_run()
	GameState.skip_title = true
	GameState.ensure_defaults_for(b.to_int())
	GameState.change_scene("res://scenes/chapter%s.tscn" % b)
	await _sn(1.0)
	while GameState.changing or get_tree().current_scene == null or LoadingScreen.current != null:
		await get_tree().process_frame
	await _sn(float(s.get("bekle", 10.0)))
	var sc := get_tree().current_scene
	var o: Node3D = sc.get("player")
	if s.get("kod", "") != "":
		var g := GDScript.new()
		g.source_code = "extends RefCounted\nstatic func k(ch, pl):\n\t" + String(s["kod"]).replace("|", "\n\t") + "\n"
		if g.reload() == OK:
			g.k(sc, o)
		await _sn(float(s.get("kodbekle", 3.0)))
	for h in get_tree().get_nodes_in_group("hud"):
		h.visible = false
	var ad := "%s_%s" % [b, s["ad"]] if s.has("ad") else b
	_f = FileAccess.open("%s/%s.kare" % [out, ad], FileAccess.WRITE)
	_d = FileAccess.open("%s/%s.jsonl" % [out, ad], FileAccess.WRITE)
	_n = 0
	_izle.clear()
	_bagla(get_tree().root)
	if not get_tree().node_added.is_connected(_girdi):
		get_tree().node_added.connect(_girdi)
		get_tree().node_removed.connect(_cikti)
	_menzil(ad, sc, o)
	_lamba_say(ad, o)
	_sure_say(o)
	if s.get("portre", false):
		_portre()
	if s.has("dene2"):
		await _dene2(o, s["dene2"])
	if s.has("dene"):
		await _dene(sc, o, s["dene"])
	if s.has("tara"):
		var ty: Array = s["tara"]
		if s.get("gor", false):
			var tb := Basis(Vector3.UP, o.rotation.y)
			var t0 := o.global_position
			ty = ty.map(func(q: Array) -> Array:
				var w := t0 + tb * Vector3(q[0], 0, -float(q[1]))
				return [w.x, w.z])
		_y0 = o.global_position.y
		if s.get("ters", false):      # sıra etkisi ayrılsın: düzeltmeli tur önce koşar
			await _tara(o, ty, int(s.get("taron", 8)), int(s.get("tarkare", 12)))
		if s.get("once", false):      # aynı koşuda önce/sonra: ek_kamera_lamba kapalı, sonra açık
			_ek = "K"
			EKLAMBA.ACIK = false
			await _tara(o, ty, int(s.get("taron", 8)), int(s.get("tarkare", 12)))
			_ek = ""
			EKLAMBA.ACIK = true
		if not s.get("ters", false):
			await _tara(o, ty, int(s.get("taron", 8)), int(s.get("tarkare", 12)))
	if s.get("yolsuz", false):
		_f.close()
		_d.close()
		print("YANIP bolum=%s kare=%d" % [ad, _n])
		return
	var yol: Array = s.get("yol", [])
	if yol.is_empty():
		var p := o.global_position
		yol = [[p.x, p.z], [p.x + 12, p.z], [p.x + 12, p.z - 12], [p.x, p.z - 12], [p.x, p.z]]
	if s.get("gor", false):      # [yan, ileri]: doğduğu yere ve baktığı yöne göre
		var bz := Basis(Vector3.UP, o.rotation.y)
		var p0 := o.global_position
		yol = yol.map(func(q: Array) -> Array:
			var w := p0 + bz * Vector3(q[0], 0, -float(q[1]))
			return [w.x, w.z])
	var hiz := float(s.get("hiz", 3.0))
	var dur: Array = s.get("dur", [0])
	var y := o.global_position.y
	for i in yol.size():
		var a := Vector3(yol[i][0], y, yol[i][1])
		if i == 0:
			y = _yer(a, y, o)
			a.y = y
			o.global_position = a
			for k in 90:      # yeni yere alışma: akış kurulsun
				_tut(o, a, 0.0, -0.25)
				await get_tree().process_frame
			_olay.clear()
		if dur.any(func(q: float) -> bool: return int(q) == i):
			_evre = "oyna%d" % i
			for k in 60:      # 1 cm ileri geri: eşikte gidip gelen burada çıkar
				_tut(o, a + Vector3(sin(k * 0.8) * 0.01, 0, cos(k * 0.8) * 0.01), _bas(yol, i), -0.3)
				await _al(o)
			_evre = "don%d" % i
			for k in 180:
				_tut(o, a, _bas(yol, i) + TAU * k / 180.0, -0.32 + 0.12 * sin(k * 0.1))
				await _al(o)
		if i + 1 >= yol.size():
			break
		var c := Vector3(yol[i + 1][0], y, yol[i + 1][1])
		_evre = "yuru%d" % i
		var n := maxi(2, int(Vector2(a.x - c.x, a.z - c.z).length() / (hiz / 60.0)))
		for k in n:
			var p := a.lerp(c, float(k) / n)
			y = _yer(p, y, o)
			p.y = y + absf(sin(k * 0.17)) * 0.03
			_tut(o, p, _bas(yol, i) + sin(k * 0.021) * 0.35, -0.28 + 0.1 * sin(k * 0.013))
			await _al(o)
	_f.close()
	_d.close()
	print("YANIP bolum=%s kare=%d" % [ad, _n])


## Duran kamerayla: her noktada sekiz yöne on ikişer kare. Kamera durduğu için karede kalan her gidip gelme gerçek yanıp sönmedir.
func _tara(o: Node3D, yer: Array, yon: int, kare: int) -> void:
	var y := _y0      # iki tur aynı yükseklikten başlasın (20: ikinci tur hendeğe düşüyordu)
	for i in yer.size():
		var p := Vector3(yer[i][0], y, yer[i][1])
		y = _yer(p, y, o)
		p.y = y
		for j in yon:
			_evre = "dur%s%d_%d" % [_ek, i, j]
			for k in kare + 6:
				_tut(o, p, TAU * j / yon + k * 0.012, -0.32)      # bakış azıcık oynar: kartın arkası sık çekilsin
				if k < 6:
					await get_tree().process_frame
				else:
					await _al(o)


const EKLAMBA := preload("res://scripts/level/ek_kamera_lamba.gd")
var _ek := ""
var _y0 := 0.0


## Örtünün ve lamba bekçisinin süresi (µs) ile örtü sayıları
func _sure_say(o: Node3D) -> void:
	for z: Node in get_tree().root.find_children("ZeminOrtu", "", true, false):
		var top := 0
		var en := 0
		var say := {}
		for t: String in (z.get("_mm") as Dictionary).keys() + (z.get("_mmm") as Dictionary).keys():
			(z.get("_son_imza") as Dictionary).clear()
			var t0 := Time.get_ticks_usec()
			z.call("_doldur", t)
			var us := Time.get_ticks_usec() - t0
			top += us
			en = maxi(en, us)
			var mm: MultiMesh = z.get("_mm").get(t) if z.get("_mm").has(t) else z.get("_mmm")[t][0]
			if mm.instance_count > 0:
				say[t] = mm.instance_count
		print("YANIP ortu toplam=%d us, tek tur en cok=%d us %s" % [top, en, say])
	var e := get_tree().root.find_child("EkKameraLamba", true, false)
	if e != null:
		var k := get_viewport().get_camera_3d()
		var t1 := Time.get_ticks_usec()
		for i in 20:
			e.call("_isle", k, [k], o.get_world_3d())
		print("YANIP eklamba isle=%.0f us lamba=%d" % [(Time.get_ticks_usec() - t1) / 20.0, (e.get("isik").lambalar as Array).size()])
		e.call("_birak")


## Konuşma kartı açık kalsın (oyuncu konuşuyormuş gibi)
func _portre() -> Node:
	for v: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		var b := v.get_script() as Script
		if b != null and b.resource_path.ends_with("portrait_studio.gd"):
			v.set("box", null)
			print("YANIP portre=", v.call("show_for", "tolga", Color("8ecbff"), false, get_viewport()))
			return v
	print("YANIP portre yok")
	return null


## Yanan lambalar ve çok lambaya değen büyük ağlar (ağ başına en çok 8 lamba çizilir: fazlası seçime kalır, seçim değişince yer atlar)
func _lamba_say(ad: String, o: Node3D) -> void:
	var w := o.get_world_3d()
	var l: Array = []
	for n: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if not n is DirectionalLight3D and n.is_visible_in_tree() and n.get_world_3d() == w:
			var r: float = n.get("omni_range") if n is OmniLight3D else n.get("spot_range")
			l.append(AABB(n.global_position - Vector3.ONE * r, Vector3.ONE * r * 2.0))
	var cok: Array = []
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if n.is_visible_in_tree() and n.get_world_3d() == w:
			var ab := n.global_transform * n.get_aabb()
			var k := 0
			for q: AABB in l:
				if q.intersects(ab):
					k += 1
			if k > 8:
				cok.append([k, snappedf(ab.size.length(), 0.1), _ad(n)])
	cok.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("YANIP lambasay %s yanan=%d, 8'den cok lambaya degen ag=%d" % [ad, l.size(), cok.size()])
	for c in cok.slice(0, 12):
		print("YANIP   cok ", c)


func _dene2(o: Node3D, q: Dictionary) -> void:
	var y := o.global_position.y
	var p := Vector3(q["yer"][0], y, q["yer"][1])
	p.y = _yer(p, y, o)
	var sayac := [0]
	var tut := func() -> void:
		sayac[0] += 1
		_tut(o, p, float(q["yon"]) + sin(sayac[0] * 0.9) * 0.012, float(q.get("egim", -0.3)))
	for k in 60:
		tut.call()
		await get_tree().process_frame
	var st := _portre()
	if st == null:
		return
	var sl := st.find_children("*", "OmniLight3D", true, false)
	var w := o.get_world_3d()
	var ana: Array = []
	for n: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if not n is DirectionalLight3D and n.is_visible_in_tree() and n.get_world_3d() == w:
			ana.append(n)
	EKLAMBA.ACIK = false
	await _olc("ONCE: duzeltme kapali, kart acik", tut, [], 30)
	for l in sl:
		l.visible = false
	await _olc("studyonun lambalari kapali", tut, [], 30)
	for l in sl:
		l.visible = true
	for l in ana:
		RenderingServer.instance_set_layer_mask(l.get_instance(), 1 << 18)
	await _olc("ana lambalar kart kamerasina gorunmez", tut, [], 30)
	for l in ana:
		RenderingServer.instance_set_layer_mask(l.get_instance(), l.layers)
	await _olc("ONCE yine", tut, [], 30)
	EKLAMBA.ACIK = true
	await _olc("SONRA: duzeltme acik, kart acik", tut, [], 30)
	EKLAMBA.ACIK = false
	await _olc("ONCE ucuncu", tut, [], 30)
	EKLAMBA.ACIK = true
	await _olc("SONRA ikinci", tut, [], 30)
	st.call("stop")
	await _olc("kart kapali", tut, [], 30)


## Yanıp sönen bir bakışta parçalar sırayla kapatılır; her denemenin gidip gelme ölçüsü yazılır (d1: ardışık kare farkı, d2: bir aşırı kare farkı)
func _dene(sc: Node, o: Node3D, q: Dictionary) -> void:
	var y := o.global_position.y
	var p := Vector3(q["yer"][0], y, q["yer"][1])
	p.y = _yer(p, y, o)
	var tut := func() -> void: _tut(o, p, float(q["yon"]), float(q.get("egim", -0.3)))
	for k in 60:
		tut.call()
		await get_tree().process_frame
	var lamba: Array = []
	for n: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if n.is_visible_in_tree() and not n is DirectionalLight3D:
			lamba.append(n)
	lamba.sort_custom(func(a: Light3D, b: Light3D) -> bool: return a.global_position.distance_to(p) < b.global_position.distance_to(p))
	await _olc("hepsi acik", tut, lamba.slice(0, 12))
	for l: Light3D in lamba:
		print("YANIP lamba %s yer=%s uzak=%.1f menzil=%.1f guc=%.2f golge=%s" % [_ad(l), l.global_position, l.global_position.distance_to(p), l.get("omni_range") if l is OmniLight3D else l.get("spot_range"), l.light_energy, l.shadow_enabled])
	for l: Light3D in lamba.slice(0, int(q.get("lamba", 12))):
		l.visible = false
		await _olc("kapali: " + _ad(l), tut, [])
		l.visible = true
	for l: Light3D in lamba:
		l.visible = false
	await _olc("butun lambalar kapali", tut, [])
	for l: Light3D in lamba:
		l.visible = true
	var vp: Array = get_tree().root.find_children("*", "SubViewport", true, false)
	var vk := vp.map(func(v: SubViewport) -> int: return v.render_target_update_mode)
	for v: SubViewport in vp:
		print("YANIP pencere %s kip=%d kendi=%s ayni_dunya=%s" % [_ad(v), v.render_target_update_mode, v.own_world_3d, v.find_world_3d() == o.get_world_3d()])
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _olc("alt pencereler kapali", tut, [])
	for i in vp.size():
		vp[i].render_target_update_mode = vk[i]
	for ad: String in ["/root/GameState/Isik", "/root/GameState/Isik/Temas"]:
		var n := get_node_or_null(ad)
		if n == null:
			n = get_tree().root.find_child(ad.get_file(), true, false)
		if n != null:
			n.set_process(false)
			if n is Node3D:
				n.visible = false
			await _olc("durdu: " + ad.get_file(), tut, [])
			n.set_process(true)
			if n is Node3D:
				n.visible = true
	for c in sc.get_children():
		if c is Node3D and c != o and not c is Light3D and (c as Node3D).visible and c.process_mode != PROCESS_MODE_DISABLED:
			var km := c.process_mode
			c.process_mode = PROCESS_MODE_DISABLED
			await _olc("islemesi durdu: " + _ad(c), tut, [], 8)
			c.process_mode = km
	await _olc("hepsi acik (son)", tut, [])


func _olc(ne: String, tut: Callable, lamba: Array, kare := 16) -> void:
	_evre = "dene " + ne
	var im: Array = []
	var guc := {}
	for k in kare + 4:
		tut.call()
		await RenderingServer.frame_post_draw
		if k < 4:
			continue
		var t := get_viewport().get_texture().get_image()
		t.convert(Image.FORMAT_L8)
		t.resize(64, 36, Image.INTERPOLATE_BILINEAR)
		im.append(t.get_data())
		for l: Light3D in lamba:
			if not guc.has(l):
				guc[l] = []
			guc[l].append("%.2f%s" % [l.light_energy, "" if l.is_visible_in_tree() else "k"])
	var d1 := 0.0
	var d2 := 0.0
	var en := 0
	for k in im.size() - 2:
		for i in 64 * 36:
			var f: int = absi(im[k][i] - im[k + 1][i])
			d1 += f
			d2 += absi(im[k][i] - im[k + 2][i])
			en = maxi(en, f)
	var b := float(64 * 36 * (im.size() - 2))
	var gid := 0      # bir karede değişip sonrakinde geri dönen noktalar
	for k in range(1, im.size() - 1):
		for i in 64 * 36:
			var t: float = absf(im[k][i] - (im[k - 1][i] + im[k + 1][i]) * 0.5)
			if t > 5.0 and absi(im[k - 1][i] - im[k + 1][i]) < t * 0.35:
				gid += 1
	print("YANIP dene gidipgelen=%.1f nokta/kare d1=%.2f d2=%.2f en=%d | %s" % [float(gid) / (im.size() - 2), d1 / b, d2 / b, en, ne])
	for l: Light3D in guc:
		print("YANIP   guc %s: %s" % [_ad(l), " ".join(guc[l])])


func _bas(yol: Array, i: int) -> float:
	var j := mini(i, yol.size() - 2)
	return atan2(-(float(yol[j + 1][0]) - float(yol[j][0])), -(float(yol[j + 1][1]) - float(yol[j][1])))


func _yer(p: Vector3, y: float, o: Node3D) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 1.2, p.z), Vector3(p.x, y - 6.0, p.z), 1)
	if o is CollisionObject3D:
		q.exclude = [(o as CollisionObject3D).get_rid()]
	var h := o.get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"].y + 0.01 if not h.is_empty() else y


func _tut(o: Node3D, p: Vector3, yon: float, egim: float) -> void:
	get_tree().paused = false
	o.global_position = p
	o.rotation.y = yon
	var c := o.get("camera") as Camera3D
	c.rotation.x = egim
	c.current = true


func _al(o: Node3D) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.shrink_x2()
	var j := im.save_jpg_to_buffer(0.92)
	_f.store_32(j.size())
	_f.store_buffer(j)
	_yokla()
	var c := (o.get("camera") as Camera3D)
	var t := c.global_transform
	_d.store_line(JSON.stringify({"n": _n, "e": _evre, "p": [t.origin.x, t.origin.y, t.origin.z], "b": [-t.basis.z.x, -t.basis.z.y, -t.basis.z.z], "cur": c.current, "o": _olay}))
	_olay = []
	_n += 1


# ------------------------------------------------------------------ durum defteri

func _bagla(k: Node) -> void:
	var st: Array = [k]
	while not st.is_empty():
		var n: Node = st.pop_back()
		st.append_array(n.get_children())
		_girdi(n, false)


func _ad(n: Node) -> String:
	var s := String(n.name)
	var q := n.get_parent()
	for i in 5:
		if q == null or q is Window:
			break
		var sc := q.get_script() as Script
		s = String(q.name) + ("[%s]" % sc.resource_path.get_file() if sc and sc.resource_path != "" else "") + "/" + s
		q = q.get_parent()
	return s


func _yeri(n: Node) -> Array:
	if n is VisualInstance3D and n.is_inside_tree():
		var ab := (n as VisualInstance3D).global_transform * (n as VisualInstance3D).get_aabb()
		var c := ab.get_center()
		return [snappedf(c.x, 0.1), snappedf(c.y, 0.1), snappedf(c.z, 0.1), snappedf(ab.size.length(), 0.1)]
	if n is Node3D and n.is_inside_tree():
		var c := (n as Node3D).global_position
		return [snappedf(c.x, 0.1), snappedf(c.y, 0.1), snappedf(c.z, 0.1), 0]
	return []


func _girdi(n: Node, yeni := true) -> void:
	if not n is Node3D or _bagli.has(n.get_instance_id()):
		if yeni and n is GeometryInstance3D:
			_olay.append(["girdi", _ad(n), _yeri(n)])
		return
	_bagli[n.get_instance_id()] = true
	(n as Node3D).visibility_changed.connect(_gorunur.bind(n))
	if n is GeometryInstance3D or n is Light3D:
		_izle[n.get_instance_id()] = null
		if yeni:
			_olay.append(["girdi", _ad(n), _yeri(n)])


func _cikti(n: Node) -> void:
	if n is GeometryInstance3D:
		_olay.append(["cikti", _ad(n), _yeri(n)])


func _gorunur(n: Node3D) -> void:
	# yalnız kendi görünürlüğü değişen: üstü değişince altındaki binlerce düğüm de sinyal verir
	if n.is_inside_tree() and (n.get_parent() == null or not n.get_parent() is Node3D or (n.get_parent() as Node3D).is_visible_in_tree()):
		_olay.append(["gorunur" if n.visible else "gizli", _ad(n), _yeri(n)])


func _yokla() -> void:
	for id: int in _izle.keys():
		var n := instance_from_id(id) as Node3D
		if n == null or not n.is_inside_tree():
			if n == null:
				_izle.erase(id)
			continue
		var v: Array
		if n is MultiMeshInstance3D:
			var mm := (n as MultiMeshInstance3D).multimesh
			v = [mm.instance_count if mm else 0, mm.visible_instance_count if mm else 0, mm.mesh.get_instance_id() if mm and mm.mesh else 0, (n as GeometryInstance3D).material_override]
		elif n is MeshInstance3D:
			v = [0, 0, (n as MeshInstance3D).mesh.get_instance_id() if (n as MeshInstance3D).mesh else 0, (n as GeometryInstance3D).material_override]
		elif n is DirectionalLight3D:
			var l := n as DirectionalLight3D
			v = [l.directional_shadow_max_distance, l.shadow_enabled, l.directional_shadow_mode, snappedf(l.light_energy, 0.05)]
		elif n is Light3D:
			v = [n.is_visible_in_tree(), (n as Light3D).shadow_enabled, 0, 0]
		elif n is GeometryInstance3D:
			v = [0, 0, 0, (n as GeometryInstance3D).material_override]
		var e: Variant = _izle[id]
		if e != null and e != v:
			_olay.append(["degisti", _ad(n), _yeri(n), str([e[0], e[1], e[2]]) + "→" + str([v[0], v[1], v[2]]) + ("" if e[3] == v[3] else " malzeme/guc")])
		_izle[id] = v


## Uzaklık eşiği olan bütün parçalar: kutu ortası, eşikler (hesap kameranın yolundan gidip geleni bulur)
func _menzil(ad: String, sc: Node, _o: Node3D) -> void:
	var l: Array = []
	var say := {}
	for n: GeometryInstance3D in sc.find_children("*", "GeometryInstance3D", true, false):
		var k := n.get_class()
		say[k] = int(say.get(k, 0)) + 1
		if (n.visibility_range_begin > 0.0 or n.visibility_range_end > 0.0) and n.is_visible_in_tree():
			l.append([_ad(n), _yeri(n), n.visibility_range_begin, n.visibility_range_begin_margin, n.visibility_range_end, n.visibility_range_end_margin, n.visibility_range_fade_mode])
	var f := FileAccess.open("%s/%s.menzil" % [out, ad], FileAccess.WRITE)
	f.store_string(JSON.stringify(l))
	f.close()
	var is_ := 0
	for n in sc.find_children("*", "Light3D", true, false):
		if (n as Light3D).is_visible_in_tree():
			is_ += 1
	print("YANIP %s dugum=%s menzilli=%d isik=%d" % [ad, say, l.size(), is_])


func _sn(s: float) -> void:
	var son := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < son:
		get_tree().paused = false
		await get_tree().process_frame
