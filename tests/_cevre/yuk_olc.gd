extends Node
## KARE YÜKÜ DÖKÜMÜ (yayın motorunda, hata ayıklayıcısız): bölüm oturunca bütün düğümlerin _process / _physics_process çağrısını kendisi yapar ve
## betik betik süresini toplar. Kare başına ms, kare başına çağrı ve en uzun tek çağrı. Kişilerin çizimden önceki toplu hesabı (GDeri._tum) son_us'tan.
## Bağımsız değişkenler: --sirasn=<bekleme sn>  --yuksn=<ölçüm sn>
const Sira := preload("res://scripts/npc/kisi_sirasi.gd")
const GD := preload("res://scripts/npc/g_deri.gd")
const Ara := preload("res://scripts/npc/ara_poz.gd")
var _bekle := 25.0
var _sn := 6.0
var _pl: Array = []      # [düğüm, betik, öncelik]
var _fl: Array = []
var _on := false
var _s := {}             # "p betik" -> [us, çağrı, en uzun]
var _kare := 0
var _fiz := 0
var _fiz_us := 0
var _prc_us := 0
var _var := {}
# Karenin evreleri: iki işaret arasındaki süre sonraki işaretin adına yazılır
var _e := {}             # ad -> [us, en uzun]
var _et := 0
var _kur_ms := 0.0
var _tw_son: Tween


class Isaret extends Node:
	var sahip: Node
	var ad := ""

	func _process(_d: float) -> void:
		sahip._evre(ad)


func _isaret(oncelik: int, ad: String) -> void:
	var n := Isaret.new()
	n.sahip = self
	n.ad = ad
	n.process_priority = oncelik
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(n)


func _evre(ad: String) -> void:
	var t := Time.get_ticks_usec()
	if _et > 0:
		var k: Array = _e.get_or_add(ad, [0, 0])
		k[0] += t - _et
		k[1] = maxi(k[1], t - _et)
		if _tak:
			_bu["evre " + ad] = t - _et
	_et = t


func _i_kare() -> void:
	_evre("fizik + motor")
	if _tak:
		var t := Time.get_ticks_usec()
		if _bu_t > 0 and t - _bu_t > 34000:
			var l := _bu.keys()
			l.sort_custom(func(a: String, b: String) -> bool: return _bu[a] > _bu[b])
			var y := ""
			for a: String in l.slice(0, 7):
				y += "  %s=%.0f" % [a, _bu[a] / 1000.0]
			var perde: bool = GameState._loader != null
			print("YUK takilma%s %6.2f sn  %4.0f ms %s" % [" [perde]" if perde else "", (t - _tak_t0) / 1e6, (t - _bu_t) / 1000.0, y])
			var GD: GDScript = load("res://scripts/npc/g_deri.gd")
			if not GD.adimlar.is_empty():      # GDERI_ADIM=1: bu karede giydirilenlerin adımları
				var ga: Dictionary = GD.adimlar
				var gk := ga.keys()
				gk.sort_custom(func(a, b) -> bool: return ga[a][0] > ga[b][0])
				print("YUK      giydirme: ", ", ".join(gk.slice(0, 7).map(func(a) -> String: return "%s %.1f" % [a, ga[a][0] / 1000.0])))
			if t - _bu_t > 60000 and not _eklenen.is_empty():
				var ok := _eklenen.keys()
				ok.sort_custom(func(a: String, b: String) -> bool: return _eklenen[a] > _eklenen[b])
				print("YUK      eklenen: ", ", ".join(ok.slice(0, 6).map(func(a: String) -> String: return "%d x %s" % [_eklenen[a], a])))
			if not perde:
				_tak_ms += t - _bu_t
				_tak_n += 1
				_tak_100 += int(t - _bu_t > 100000)
				_tak_en = maxi(_tak_en, t - _bu_t)
		if GameState._loader != null:
			_perde_t = t
			_perde_ms = Time.get_ticks_msec() - _ac_t
		elif _bu_t > 0:
			_acik_n += 1
		_bu_t = t
		_bu.clear()
		_eklenen.clear()
		_adim_ekle()


# YUK_TAKILMA=<sn>: bölüm açılır açılmaz ölçülür, 34 ms'yi geçen her karenin sorumluları yazılır
var _tak := false
var _ac_t := 0
var _tak_t0 := 0
var _tak_ms := 0
var _tak_n := 0
var _tak_100 := 0        # perde kalktıktan sonra 100 ms'yi geçen kare
var _tak_en := 0
var _perde_t := 0        # perdenin son görüldüğü an
var _acik_n := 0
var _perde_ms := 0
var _bu := {}
var _bu_t := 0


var _cizon: Array = []
var _eklenen := {}       # bu karede ağaca giren betikli düğümler: "betik < ana betik" -> kaç

func _eklendi(n: Node) -> void:
	var sc := n.get_script() as Script
	if sc == null:
		return
	var p := n.get_parent()
	while p != null and p.get_script() == null:
		p = p.get_parent()
	var ad := sc.resource_path.get_file() + " < " + ((p.get_script() as Script).resource_path.get_file() if p != null else "-")
	_eklenen[ad] = int(_eklenen.get(ad, 0)) + 1


func _i_cizim_bas() -> void:
	if _on:
		for e: Array in _cizon:
			if (e[0] as Callable).is_valid():
				var t := Time.get_ticks_usec()
				if _tak and (e[1] as String) == "c g_deri.gd _tum":
					_tum_tek()
				else:
					(e[0] as Callable).call()
				t = Time.get_ticks_usec() - t
				var k: Array = _s.get_or_add(e[1], [0, 0, 0])
				k[0] += t
				k[1] += 1
				k[2] = maxi(k[2], t)
				if _tak:
					_bu[e[1]] = int(_bu.get(e[1], 0)) + t
	_evre("donusum + es")


func _i_cizim_on() -> void:
	if _tak and YENI:
		_gorunen_yeni()
	_evre("cizimden once (_tum, parcacik aktarimi)")


func _i_cizim_son() -> void:
	_evre("cizim")
	if _tak and YENI and int(_bu.get("evre cizim", 0)) > 40000 and GameState._loader == null:
		_yeni_yaz()


# YUK_YENI=1: çizimi 40 ms'yi geçen karede ilk kez görüş alanına giren parçalar yazılır (ilk çizim: ağ, doku ve gölgelendirici ekran kartına gider)
static var YENI := OS.has_environment("YUK_YENI")
var _gorulen := {}
var _ilkler: Array = []

func _gorunen_yeni() -> void:
	_ilkler.clear()
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	for id in RenderingServer.instances_cull_convex(kam.get_frustum(), get_viewport().find_world_3d().scenario):
		if _gorulen.has(id):
			continue
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree() or (g.visibility_range_end > 0.0 and g.global_position.distance_to(kam.global_position) > g.visibility_range_end + g.visibility_range_end_margin):
			continue
		_gorulen[id] = true
		_ilkler.append(g)


func _yeni_yaz() -> void:
	var ok := {}
	var ucgen := 0
	for g: GeometryInstance3D in _ilkler:
		if not is_instance_valid(g):
			continue
		var yol := str(get_tree().current_scene.get_path_to(g))
		var a := ""
		for p in yol.split("/"):
			if not p.begins_with("@"):
				a += "/" + p.rstrip("0123456789")
		var mal := []
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				var mt := (g as MeshInstance3D).get_active_material(i)
				mal.append("yok" if mt == null else ("%s%s" % [mt.get_class().left(6), ":" + (mt as ShaderMaterial).shader.resource_path.get_file() if mt is ShaderMaterial and (mt as ShaderMaterial).shader else ""]))
		var k := g.get_class().left(9) + " " + a.left(70) + " " + str(mal).left(60)
		ok[k] = int(ok.get(k, 0)) + 1
	var l := ok.keys()
	l.sort_custom(func(x: String, y: String) -> bool: return ok[x] > ok[y])
	print("YUK ilk gorunen %d parca, %d tur (cizim %d ms):" % [_ilkler.size(), l.size(), int(_bu.get("evre cizim", 0)) / 1000])
	for k: String in l.slice(0, 14):
		print("YUK      %d x %s" % [ok[k], k])


func _i_tw0(_x: float) -> void:
	_evre("ertelenen + donusum")


func _i_tw1(_x: float) -> void:
	_evre("tween")


## Parçacıklar ve iskeletler kendi öncelik sırasına alınır: motorun içindeki işleri tek tek ölçülür
func _sinifla() -> void:
	for x: Node in get_tree().root.find_children("*", "CPUParticles3D", true, false):
		if x.process_priority == 0:
			x.process_priority = 5000
	for x: Node in get_tree().root.find_children("*", "Skeleton3D", true, false):
		if x.process_priority == 0:
			x.process_priority = 6000


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100000
	process_physics_priority = -100000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sirasn="):
			_bekle = float(a.get_slice("=", 1))
		elif a.begins_with("--yuksn="):
			_sn = float(a.get_slice("=", 1))
	get_tree().process_frame.connect(_i_kare)
	RenderingServer.frame_pre_draw.connect(_i_cizim_bas)
	RenderingServer.frame_post_draw.connect(_i_cizim_son)
	_isaret(4999, "betik _process")
	_isaret(5001, "CPU parcaciklari")
	_isaret(6001, "iskeletler")
	_isaret(100000, "son _process")
	var t0 := get_tree().create_tween().set_loops()
	t0.set_process_mode(Tween.TWEEN_PROCESS_IDLE).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t0.tween_method(_i_tw0, 0.0, 1.0, 1000.0)
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		if OS.has_environment("YUK_PERDE"):
			_perdeyle_ac()
		else:
			var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
			kok.add_child(b)
			get_tree().current_scene = b
		_kos()).call_deferred()


## YUK_ENGEL=1: konuşma kartının üçgenleriyle sınadığı büyük ağlar (ui/live_portrait.gd _buyuk_engel) kaç tane, hazırlanmaları ne sürüyor
func _engel_olc() -> void:
	var gor := {}
	var ornek := 0
	for mi: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var gs := (mi.global_transform.basis.get_scale() * mi.get_aabb().size).abs()
		var en := maxf(gs.x, maxf(gs.y, gs.z))
		if en > 25.0 or (en > 5.0 and mi.has_meta("birlik_yok")):
			ornek += 1
			gor[mi.mesh] = int(gor.get(mi.mesh, 0)) + 1
	var t := [0, 0, 0, 0]
	var uz := [0, 0, 0, 0]
	var uc := 0
	var n := 0
	for m: Mesh in gor:
		if not m is ArrayMesh:
			continue
		var k := 0
		for si in m.get_surface_count():
			var am := m as ArrayMesh
			k += maxi(am.surface_get_array_index_len(si), am.surface_get_array_len(si) if am.surface_get_array_index_len(si) <= 0 else 0) / 3
		if k < 1 or k > 60000:
			continue
		n += 1
		uc += k
		await get_tree().process_frame
		var z := [Time.get_ticks_usec()]
		var y := m.get_faces()
		z.append(Time.get_ticks_usec())
		var tm := TriangleMesh.new()
		tm.create_from_faces(y)
		z.append(Time.get_ticks_usec())
		m.get_faces()
		z.append(Time.get_ticks_usec())
		m.create_trimesh_shape()
		z.append(Time.get_ticks_usec())
		for i in 4:
			t[i] += z[i + 1] - z[i]
			uz[i] = maxi(uz[i], z[i + 1] - z[i])
	print("ENGEL ornek=%d ag=%d denenen=%d ucgen=%d  ms toplam/en uzun: yuzler %.1f/%.1f  ucgen_agaci %.1f/%.1f  yuzler2 %.1f/%.1f  bicim %.1f/%.1f" % [ornek, gor.size(), n, uc,
		t[0] / 1000.0, uz[0] / 1000.0, t[1] / 1000.0, uz[1] / 1000.0, t[2] / 1000.0, uz[2] / 1000.0, t[3] / 1000.0, uz[3] / 1000.0])
	# Üçgen ağacıyla fizik gövdesi (28 Aralık'tan önceki yol) aynı cevabı veriyor mu: ağ başına köşelerin çevresinde 40 kısa çizgi
	var rn := RandomNumberGenerator.new()
	rn.seed = 7
	var uzay := PhysicsServer3D.space_create()
	var ayni := 0
	var farkli := 0
	var kesisen := 0
	var bakilan := 0
	for mi: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if bakilan >= 60:
			break
		if LivePortrait._engel_turu(mi) != 2 or not mi.mesh is ArrayMesh or not gor.has(mi.mesh):
			continue
		gor.erase(mi.mesh)
		var f := mi.mesh.get_faces()
		if f.is_empty() or f.size() / 3 > 60000:
			continue
		bakilan += 1
		var sh := mi.mesh.create_trimesh_shape()
		sh.backface_collision = true
		var g := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(g, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(g, sh.get_rid())
		PhysicsServer3D.body_set_space(g, uzay)
		PhysicsServer3D.body_set_state(g, PhysicsServer3D.BODY_STATE_TRANSFORM, mi.global_transform)
		await get_tree().physics_frame
		for i in 40:
			var a := mi.global_transform * f[rn.randi() % f.size()] + Vector3(rn.randf_range(-0.6, 0.6), rn.randf_range(-0.6, 0.6), rn.randf_range(-0.6, 0.6))
			var b := a + Vector3(rn.randf_range(-1.0, 1.0), rn.randf_range(-0.4, 0.4), rn.randf_range(-1.0, 1.0)).normalized() * 1.3
			var q := PhysicsRayQueryParameters3D.create(a, b)
			q.hit_back_faces = true
			var eski := not PhysicsServer3D.space_get_direct_state(uzay).intersect_ray(q).is_empty()
			kesisen += int(eski)
			if eski == LivePortrait._buyuk_engel(mi, mi.get_world_3d(), a, b):
				ayni += 1
			else:
				farkli += 1
		PhysicsServer3D.free_rid(g)
	print("ENGEL sinama: ag=%d ayni=%d farkli=%d (kesisen %d)" % [bakilan, ayni, farkli, kesisen])


## YUK_KARE=<dosya başı>: ölçüm yok; perde kalkar kalkmaz ve sonra oyuncunun gözünden, çevreyi 45 derece adımlarla dönerek kare alır.
## Eski ve yeni hâl iki koşuyla yan yana karşılaştırılır (hız işinin görüntüyü değiştirmediğinin denetimi)
func _kare_al(on: String) -> void:
	while GameState._loader != null:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	for i in 10:
		while Time.get_ticks_msec() - t0 < (300 if i == 0 else 1500 + i * 2500):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("%s_%02d.jpg" % [on, i], 0.9)
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl != null and i > 0:
			pl.rotate_y(PI / 4.0)


## YUK_PERDE=1: bölüm oyuncununki gibi açılır (GameState.change_scene: perde, sahnenin arkada yüklenmesi, ilk çizimin perde arkasında
## ısıtılması). Olağan ölçüm bölümü perdesiz açar, ısıtma çalışmaz: ilk çizim takılmaları oyuncunun gördüğünden çoktur
## YUK_SAF=<sn>: OYUNCUNUN GÖRDÜĞÜ kare süresi. Hiçbir betik sarılmaz, evre işareti yok (takılma kipi her düğümü kendisi çağırır, kareyi
## uzatır); perde kalkınca eşitleme kapanır, oyuncu saniyede 20 derece döner, yalnız iki kare arası ölçülür.
func _saf(sn: float) -> void:
	while GameState._loader != null:
		await get_tree().process_frame
	if OS.has_environment("GDERI_ADIM"):      # kişi kurmanın (GDeri._kur) adımları: toplam ms, en uzun, kaç kez
		var gd: GDScript = load("res://scripts/npc/g_deri.gd")
		var ko := {}
		for n in get_tree().root.find_children("*", "Node", true, false):
			var sc := n.get_script() as GDScript
			if sc != null and sc.resource_path.ends_with("g_deri.gd"):
				ko[sc.get_instance_id()] = int(ko.get(sc.get_instance_id(), 0)) + 1
		print("YUK gderi betik kopyalari=%s load=%d kurulan=%d kurulum_ms=%d" % [ko, gd.get_instance_id(), gd.kurulan, gd.kurulum_us / 1000])
		var ad: Dictionary = gd.adimlar
		var l := ad.keys()
		l.sort_custom(func(x: String, y: String) -> bool: return ad[x][0] > ad[y][0])
		for x: String in l:
			print("YUK gderi adim %-22s %8.1f ms  en uzun %6.1f  %d kez" % [x, ad[x][0] / 1000.0, ad[x][1] / 1000.0, ad[x][2]])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var t0 := Time.get_ticks_usec()
	var son := t0
	var ilk: PackedInt32Array = []
	var gerisi: PackedInt32Array = []
	var uzun: Array = []      # [sn, ms]: 60 ms'yi aşan kareler ve zamanları
	while son - t0 < sn * 1e6:
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		(ilk if t - t0 < 5000000 else gerisi).append(t - son)
		if t - son > 60000:
			uzun.append([(t - t0) / 1e6, (t - son) / 1000.0])
		if pl != null and is_instance_valid(pl):
			pl.rotate_y(deg_to_rad(20.0) * (t - son) / 1e6)
		son = t
	for l: Array in [["ilk 5 sn", ilk], ["sonrasi", gerisi]]:
		var k: PackedInt32Array = l[1]
		k.sort()
		var n := k.size()
		if n == 0:
			continue
		var top := 0
		var u50 := 0
		var u100 := 0
		for x in k:
			top += x
			u50 += int(x > 50000)
			u100 += int(x > 100000)
		print("YUK saf %s: %d kare, ortalama %.1f ms (%.0f kare/sn), ortanca %.1f, yuzde 95 %.1f, yuzde 99 %.1f, en uzun %.0f ms, 50 ms ustu %d, 100 ms ustu %d" % [
			l[0], n, top / 1000.0 / n, n * 1e6 / top, k[n / 2] / 1000.0, k[n * 95 / 100] / 1000.0, k[n * 99 / 100] / 1000.0, k[-1] / 1000.0, u50, u100])
	uzun.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	print("YUK saf uzun kareler (sn: ms): ", ", ".join(uzun.slice(0, 25).map(func(a: Array) -> String: return "%.1f: %.0f" % a)))


func _perdeyle_ac() -> void:
	var bos := Node.new()
	bos.name = "Bos"
	get_tree().root.add_child(bos)
	get_tree().current_scene = bos
	var ch := maxi(GameState.start_chapter, 1)
	var path := GameState.start_scene if GameState.start_scene != "" else "res://scenes/chapter%d.tscn" % ch
	if ch in preload("res://scripts/bolum_sirasi.gd").ORDER:
		GameState.ensure_defaults_for(12)
		if path.ends_with("o.tscn"):
			GameState.flags["siege_side"] = "O"
	elif ch > 1:
		GameState.ensure_defaults_for(mini(ch, GameState.LATEST_CHAPTER))
	# Menüden gelen oyuncuda ortak betik kümesi çoktan derlenmiştir (Hazirlik): süre ondan sonra başlar
	var hz: GDScript = load("res://scripts/veri/hazirlik.gd")
	var h0 := Time.get_ticks_msec()
	hz.basla()
	while not hz.hepsi():
		await get_tree().process_frame
	print("YUK evre saati: menude ortak betikler %d ms" % (Time.get_ticks_msec() - h0))
	_ac_t = Time.get_ticks_msec()
	if OS.has_environment("YUK_ILKIZ"):
		_ilkiz_kur()
	get_tree().root.child_entered_tree.connect(func(n: Node) -> void:
		if n.scene_file_path == path:
			print("YUK evre saati: +%d ms bolum dosyalari okundu, agaca girdi" % (Time.get_ticks_msec() - _ac_t))
			n.ready.connect(func() -> void:
				print("YUK evre saati: +%d ms kurulum (_ready) bitti" % (Time.get_ticks_msec() - _ac_t))
				_kz("kurulum")
				await get_tree().process_frame
				await get_tree().process_frame
				print("YUK evre saati: +%d ms ilk iki kare gecti (giydirme)" % (Time.get_ticks_msec() - _ac_t))
				_kz("ilkkare")
				_adim_yaz("ilk iki kare")
				while GameState._loader != null:
					await get_tree().process_frame
				print("YUK evre saati: +%d ms perde kalkti" % (Time.get_ticks_msec() - _ac_t))))
	GameState.change_scene(path, false)


## YUK_ILKIZ=1: açılışın 150 ms'yi aşan karelerinde sürenin nerede geçtiği (fizik betikleri, fizik motoru, betikler, çizim)
class IzDugum extends Node:
	var ad := ""
	var iz: Callable
	func _process(_d: float) -> void:
		iz.call("process " + ad)
	func _physics_process(_d: float) -> void:
		iz.call("fizik " + ad)

var _iz_l: Array = []

func _ilkiz(ne: String) -> void:
	_iz_l.append([Time.get_ticks_usec(), ne])


func _ilkiz_kur() -> void:
	for x: Array in [["bas", -1000000], ["son", 1000000]]:
		var n := IzDugum.new()
		n.ad = x[0]
		n.iz = _ilkiz
		n.process_priority = x[1]
		n.process_physics_priority = x[1]
		n.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child(n)
	get_tree().physics_frame.connect(_ilkiz.bind("fizik sinyali"))
	RenderingServer.frame_pre_draw.connect(_ilkiz.bind("cizim oncesi"))
	RenderingServer.frame_post_draw.connect(_ilkiz.bind("cizim sonrasi"))
	get_tree().process_frame.connect(func() -> void:
		var t := Time.get_ticks_usec()
		if not _iz_l.is_empty() and t - int(_iz_l[0][0]) > 150000:
			var s := "ILKIZ +%d ms, kare %d ms: " % [Time.get_ticks_msec() - _ac_t, (t - int(_iz_l[0][0])) / 1000]
			for i in range(1, _iz_l.size()):
				var f: int = int(_iz_l[i][0]) - int(_iz_l[i - 1][0])
				if f > 8000:
					s += "[%s > %s %d] " % [_iz_l[i - 1][1], _iz_l[i][1], f / 1000]
			if t - int(_iz_l[-1][0]) > 8000:
				s += "[%s > kare basi %d]" % [_iz_l[-1][1], (t - int(_iz_l[-1][0])) / 1000]
			print(s)
		_iz_l = [[t, "kare basi"]])


func _topla() -> void:
	var y: Array[Node] = [get_tree().root]
	while not y.is_empty():
		var n: Node = y.pop_back()
		y.append_array(n.get_children())
		_dugum_al(n)
	_sirala()


func _sirala() -> void:
	_pl.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	_fl.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])


## İşlev süreleri (yalnız arac/yayin_prof.py'nin ölçüm kopyasında var)
func _kz(ne: String) -> void:
	if ResourceLoader.exists("res://scripts/veri/kz.gd"):
		load("res://scripts/veri/kz.gd").yaz(ne)


## GDERI_ADIM=1: giydirme adımlarının bütün yüklemedeki toplamı
var _adim_top := {}

func _adim_ekle() -> void:
	for k: String in GD.adimlar:
		var e: Array = _adim_top.get_or_add(k, [0, 0, 0])
		e[0] += GD.adimlar[k][0]
		e[1] = maxi(e[1], GD.adimlar[k][1])
		e[2] += GD.adimlar[k][2]
	GD.adimlar.clear()


func _adim_yaz(ne: String) -> void:
	_adim_ekle()
	var k := _adim_top.keys()
	k.sort_custom(func(a: String, b: String) -> bool: return _adim_top[a][0] > _adim_top[b][0])
	print("YUK giydirme toplami (%s, %d kisi, %d ms): " % [ne, GD.kurulan, GD.kurulum_us / 1000], ", ".join(k.slice(0, 16).map(func(a: String) -> String:
		return "%s %d (en %d, %dx)" % [a, _adim_top[a][0] / 1000, _adim_top[a][1] / 1000, _adim_top[a][2]])))


func _uyutur(b: VisibleOnScreenNotifier3D, n: Node) -> bool:
	return b.screen_exited.get_connections().any(func(c: Dictionary) -> bool: return (c["callable"] as Callable).get_object() == n)


func _kostur(l: Array, ad: StringName, dt: float) -> int:
	var t0 := Time.get_ticks_usec()
	for e: Array in l:
		if not is_instance_valid(e[0]):
			continue
		var n: Node = e[0]
		if not n.is_inside_tree() or not n.can_process():
			continue
		# Kendini durduran (set_process(false)) ya da kadraj dışında uyutulan düğüm burada da çalışmaz: 28 Aralık'a dek hepsi çalıştırılıyor,
		# 30o'nun süresi olduğundan yüksek çıkıyordu
		var pr := ad == &"_process"
		if n.is_processing() if pr else n.is_physics_processing():
			e[3] = false
		elif e[3]:
			continue
		if pr and e[4] != null and is_instance_valid(e[4]) and not (e[4] as VisibleOnScreenNotifier3D).is_on_screen() and _uyutur(e[4], n):
			n.set_process(false)
			continue
		if pr:
			n.set_process(true)
		else:
			n.set_physics_process(true)
		var t := Time.get_ticks_usec()
		n.call(ad, dt)
		t = Time.get_ticks_usec() - t
		if not is_instance_valid(n):
			continue
		if n.is_processing() if pr else n.is_physics_processing():
			if pr:
				n.set_process(false)
			else:
				n.set_physics_process(false)
		else:
			e[3] = true
		var k: Array = _s.get_or_add(e[1], [0, 0, 0])
		k[0] += t
		k[1] += 1
		k[2] = maxi(k[2], t)
		if _tak:
			_bu[e[1]] = int(_bu.get(e[1], 0)) + t
	return Time.get_ticks_usec() - t0


## GDeri._tum'un aynısı, kişi başına ölçülür: 6 ms'yi geçen kişi takılma satırında adıyla çıkar
func _tum_tek() -> void:
	for g in GD._hepsi:
		if is_instance_valid(g):
			if GD._devam37 and GD._duraklat and not g._isledi and not g._ilk_yazim:
				continue
			g._isledi = false
			var ilk: bool = g._ilk_yazim
			var t := Time.get_ticks_usec()
			g._son()
			t = Time.get_ticks_usec() - t
			if t > 6000:
				_bu["  kisi %s%s %s" % [g.ad, " ILK" if ilk else "", (g.kisi as Node).name if is_instance_valid(g.kisi) else ""]] = t


var _yeni: Array[Node] = []


func _yeni_al() -> void:
	var l := _yeni
	_yeni = []
	for n in l:
		if is_instance_valid(n) and n.is_inside_tree():
			_dugum_al(n)
	if not l.is_empty():
		_sirala()


func _process(d: float) -> void:
	_evre("await")
	if _on:
		_kare += 1
		if _tak:
			_yeni_al()
		elif _kare % 20 == 0:
			_topla()
		_prc_us += _kostur(_pl, &"_process", d)


func _physics_process(d: float) -> void:
	if _on:
		_fiz += 1
		_fiz_us += _kostur(_fl, &"_physics_process", d)


func _kos() -> void:
	while get_tree().current_scene == null or not get_tree().current_scene.scene_file_path.contains("chapter"):
		await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Sira.acik = not OS.has_environment("SIRA_KAPALI")
	print("YUK sahne=%s yukleme_ms=%d sira=%s" % [get_tree().current_scene.scene_file_path.get_file(), Time.get_ticks_msec() - _ac_t, str(Sira.acik)])
	if OS.has_environment("YUK_SAF"):
		await _saf(OS.get_environment("YUK_SAF").to_float())
		print("YUK bitti")
		get_tree().quit()
		return
	if OS.has_environment("YUK_ENGEL"):
		await _engel_olc()
		print("YUK bitti")
		get_tree().quit()
		return
	if OS.has_environment("YUK_KARE"):
		await _kare_al(OS.get_environment("YUK_KARE"))
		print("YUK bitti")
		get_tree().quit()
		return
	if OS.has_environment("YUK_TAKILMA"):
		RenderingServer.frame_pre_draw.connect(_i_cizim_on)
		_sinifla()
		_tak_t0 = Time.get_ticks_usec()
		_cizon_al()
		_topla()
		_tak = true
		get_tree().node_added.connect(_eklendi)
		_on = true
		get_tree().node_added.connect(func(n: Node) -> void:
			if n.get_script() != null:
				_yeni.append(n))
		var kn := 0
		while Time.get_ticks_usec() - _tak_t0 < float(OS.get_environment("YUK_TAKILMA")) * 1e6:
			await get_tree().process_frame
			kn += 1
			if kn % 60 == 0:
				_cizon_al()
		var bit := Time.get_ticks_usec()
		print("YUK perdenin kalkmasi: bolum istendikten %.1f sn sonra" % (_perde_ms / 1000.0))
		print("YUK perde %.1f sn'de kalkti; sonra %d kare, ortalama %.1f ms, 34 ms ustu %d, 100 ms ustu %d, en uzun %.0f ms (%d karenin tamami %.1f ms)" % [maxi(_perde_t - _tak_t0, 0) / 1e6, _acik_n,
			(bit - maxi(_perde_t, _tak_t0)) / 1000.0 / maxi(_acik_n, 1), _tak_n, _tak_100, _tak_en / 1000.0, kn, (bit - _tak_t0) / 1000.0 / kn])
		print("YUK bitti")
		get_tree().quit()
		return
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < _bekle * 1000.0:
		await get_tree().process_frame
	RenderingServer.frame_pre_draw.connect(_i_cizim_on)
	_sinifla()
	_tw_son = get_tree().create_tween().set_loops()
	_tw_son.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tw_son.tween_method(_i_tw1, 0.0, 1.0, 1000.0)
	for i in 3:
		await get_tree().process_frame
	var vp := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var tum1 := 0
	var gorunt := {}
	for x: Viewport in get_tree().root.find_children("*", "SubViewport", true, false) + [get_tree().root]:
		gorunt[x] = [0.0, 0.0]
		RenderingServer.viewport_set_measure_render_time(x.get_viewport_rid(), true)
	# önce dokunmadan: motorun kendi sayaçları
	var u0 := Time.get_ticks_usec()
	var n := 0
	var tp := 0.0
	var tf := 0.0
	var fz0 := Engine.get_physics_frames()
	_e.clear()
	while Time.get_ticks_usec() - u0 < 3000000:
		await get_tree().process_frame
		n += 1
		tp += Performance.get_monitor(Performance.TIME_PROCESS)
		tf += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		_kur_ms += RenderingServer.get_frame_setup_time_cpu()
		tum1 += int(GD.son_us)
		for x: Viewport in gorunt:
			if is_instance_valid(x):
				var r := x.get_viewport_rid()
				gorunt[x][0] += RenderingServer.viewport_get_measured_render_time_cpu(r)
				gorunt[x][1] += RenderingServer.viewport_get_measured_render_time_gpu(r)
	print("YUK oncesi: kare %.1f ms, TIME_PROCESS %.1f ms, TIME_PHYSICS %.1f ms/adim, fizik adimi %.2f/kare, cizim_cpu %.1f gpu %.1f, cizim %d, dugum %d" % [
		(Time.get_ticks_usec() - u0) / 1000.0 / n, tp * 1000.0 / n, tf * 1000.0 / n, float(Engine.get_physics_frames() - fz0) / n,
		RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	for ad: String in _e:
		print("YUK evre %6.2f ms/kare (en %.0f)  %s" % [_e[ad][0] / 1000.0 / n, _e[ad][1] / 1000.0, ad])
	print("YUK cizim hazirligi %.1f ms, _tum ('donusum + es' icinde) %.1f ms" % [_kur_ms / n, tum1 / 1000.0 / n])
	for x: Viewport in gorunt:
		if is_instance_valid(x) and gorunt[x][0] + gorunt[x][1] > 0.02 * n:
			var bil := []
			for tur in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
				for ne in 3:
					bil.append(RenderingServer.viewport_get_render_info(x.get_viewport_rid(), tur, ne))
			print("YUK    nesne/ucgen/cizim gorunen %d/%d/%d golge %d/%d/%d" % bil)
			print("YUK goruntu cpu %.1f gpu %.1f ms  %s %s" % [gorunt[x][0] / n, gorunt[x][1] / n, x.name, str((x as SubViewport).size) if x is SubViewport else "asil"])
	var tl := get_tree().get_processed_tweens()
	var ts: Array = []
	for t: Tween in tl:
		if t.is_running():
			t.pause()
			var u := Time.get_ticks_usec()
			t.custom_step(0.016)
			ts.append(Time.get_ticks_usec() - u)
			t.play()
	ts.sort()
	ts.reverse()
	print("YUK tween us: toplam ", ts.reduce(func(x: int, y: int) -> int: return x + y, 0), " en pahali ", ts.slice(0, 14))
	var bag := {}
	for c: Dictionary in get_tree().process_frame.get_connections():
		var o = (c["callable"] as Callable).get_object()
		var ad2 := str(c["callable"]) if o == null or o.get_script() == null else (o.get_script() as Script).resource_path.get_file() + " " + str((c["callable"] as Callable).get_method())
		bag[ad2] = int(bag.get(ad2, 0)) + 1
	print("YUK await sayisi: ", bag)
	var tw := {}
	for t: Tween in get_tree().get_processed_tweens():
		tw[t.is_running()] = int(tw.get(t.is_running(), 0)) + 1
	print("YUK tween: ", tw)
	var sinif := {}
	for x: Node in get_tree().root.find_children("*", "", true, false):
		if x.is_processing_internal() or x.is_physics_processing_internal():
			sinif[x.get_class()] = int(sinif.get(x.get_class(), 0)) + 1
	print("YUK motorun kendi islettigi dugumler: ", sinif)
	_ag_dokumu()
	if not OS.has_environment("YUK_KISMA0"):
		await _kisma()
	_cizon_al()
	_topla()
	_on = true
	u0 = Time.get_ticks_usec()
	_kare = 0
	var tum := 0
	var a0 := Ara.say[2]
	while Time.get_ticks_usec() - u0 < _sn * 1000000.0:
		await get_tree().process_frame
		tum += int(GD.son_us)
	_on = false
	var top := (Time.get_ticks_usec() - u0) / 1000.0 / _kare
	print("YUK kare %.1f ms (%d kare) | _process %.1f ms | _physics %.1f ms (%.2f adim) | GDeri._tum %.1f ms (ara %.1f) | cizim_cpu %.1f | geri kalan %.1f ms" % [top, _kare,
		_prc_us / 1000.0 / _kare, _fiz_us / 1000.0 / _kare, float(_fiz) / _kare, tum / 1000.0 / _kare, (Ara.say[2] - a0) / 1000.0 / _kare, RenderingServer.viewport_get_measured_render_time_cpu(vp),
		top - (_prc_us + _fiz_us + tum) / 1000.0 / _kare - RenderingServer.viewport_get_measured_render_time_cpu(vp)])
	var ad := _s.keys()
	ad.sort_custom(func(a: String, b: String) -> bool: return _s[a][0] > _s[b][0])
	for a: String in ad.slice(0, 40):
		print("YUK %7.2f ms/kare  %7.1f cagri/kare  en uzun %6.1f ms  %s" % [_s[a][0] / 1000.0 / _kare, float(_s[a][1]) / _kare, _s[a][2] / 1000.0, a])
	print("YUK bitti")
	get_tree().quit()


## Kısma deneyi: bir yükü kapatıp açarak karenin ne kadar kısaldığı (art arda çiftler, 1 sn)
func _kisma() -> void:
	var kok := get_tree().root
	var parca := kok.find_children("*", "CPUParticles3D", true, false).filter(func(x: Node) -> bool: return x.is_processing_internal())
	var gparca := kok.find_children("*", "GPUParticles3D", true, false).filter(func(x: Node) -> bool: return (x as GPUParticles3D).emitting)
	var ses := kok.find_children("*", "AudioStreamPlayer3D", true, false)
	var isik := kok.find_children("*", "Light3D", true, false).filter(func(x: Node) -> bool: return (x as Light3D).shadow_enabled)
	var kisi: Array = []
	for gr in ["persons", "soldiers"]:
		for x in get_tree().get_nodes_in_group(gr):
			if (x as Node3D).visible:
				kisi.append(x)
	var cok := kok.find_children("*", "MultiMeshInstance3D", true, false).filter(func(x: Node) -> bool: return (x as Node3D).visible)
	var deney := {
		"CPU parcaciklari (%d)" % parca.size(): func(ac: bool) -> void:
			for x in parca:
				if is_instance_valid(x):
					x.set_process_internal(ac),
		"GPU parcaciklari (%d)" % gparca.size(): func(ac: bool) -> void:
			for x in gparca:
				if is_instance_valid(x):
					x.visible = ac,
		"golgeler (%d isik)" % isik.size(): func(ac: bool) -> void:
			for x in isik:
				if is_instance_valid(x):
					x.shadow_enabled = ac,
		"fizik 60 -> 15": func(ac: bool) -> void: Engine.physics_ticks_per_second = 60 if ac else 15,
		"cogul aglar (%d)" % cok.size(): func(ac: bool) -> void:
			for x in cok:
				if is_instance_valid(x):
					x.visible = ac,
		"3B cizim": func(ac: bool) -> void: kok.disable_3d = not ac,
		"kisiler gizli (%d)" % kisi.size(): func(ac: bool) -> void:
			for x in kisi:
				if is_instance_valid(x):
					x.visible = ac,
		"portre": func(ac: bool) -> void:
			for x in kok.find_children("*", "SubViewport", true, false):
				if not ac and x.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
					x.render_target_update_mode = SubViewport.UPDATE_DISABLED
					x.set_meta("yuk_gizli", true)
				elif ac and x.has_meta("yuk_gizli"):
					x.render_target_update_mode = SubViewport.UPDATE_ALWAYS
					x.remove_meta("yuk_gizli"),
		"arayuz": func(ac: bool) -> void:
			for x in kok.find_children("*", "CanvasLayer", true, false):
				if not ac and x.visible:
					x.visible = false
					x.set_meta("yuk_gizli", true)
				elif ac and x.has_meta("yuk_gizli"):
					x.visible = true
					x.remove_meta("yuk_gizli"),
	}
	print("YUK sesler ", ses.filter(func(x: Node) -> bool: return x.playing).size(), " / ", ses.size())
	var sec := OS.get_environment("YUK_KISMA").split(",", false)      # boşsa hepsi; "portre,golge" gibi adın başı
	for ad: String in deney:
		if not sec.is_empty() and not Array(sec).any(func(q: String) -> bool: return ad.begins_with(q)):
			continue
		var top := [0.0, 0.0]
		for i in 4:
			var ac := i % 2 == 1
			(deney[ad] as Callable).call(ac)
			for j in 4:
				await get_tree().process_frame
			var u := Time.get_ticks_usec()
			var n := 0
			while Time.get_ticks_usec() - u < 1000000:
				await get_tree().process_frame
				n += 1
			top[int(ac)] += (Time.get_ticks_usec() - u) / 2000.0 / n
		print("YUK kisma %-28s acik %.1f kapali %.1f fark %.1f ms" % [ad, top[1], top[0], top[1] - top[0]])


## Görünen çizim nesneleri kimin: en yakın betikli ata (ya da sahnenin üst düğümü) başına sayı
func _ag_dokumu() -> void:
	var kam := get_viewport().get_camera_3d()
	var yz := kam.get_frustum()
	var say := {}
	var tur := {}
	for x: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var k := g.global_transform * g.get_aabb()
		var ic := true
		for p: Plane in yz:
			if p.distance_to(k.get_support(-p.normal)) > 0.0:
				ic = false
				break
		if ic and g.visibility_range_end > 0.0 and kam.global_position.distance_to(k.get_center()) > g.visibility_range_end:
			ic = false
		var a: Node = g
		var ad := ""
		var der := 0
		while a != null and der < 12:
			var sc := a.get_script() as Script
			if sc != null and ad == "":
				ad = sc.resource_path.get_file()
			a = a.get_parent()
			der += 1
		var ust := g.get_parent()
		var anahtar := "%s | %s | %s" % [ad, String(ust.name).rstrip("0123456789").replace("@", "") if ust else "", g.get_class()]
		var e: Array = say.get_or_add(anahtar, [0, 0, 0])
		e[0] += 1
		e[1] += int(ic)
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			var mm := (g as MultiMeshInstance3D).multimesh
			e[2] += mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		var t: Array = tur.get_or_add(g.get_class(), [0, 0])
		t[0] += 1
		t[1] += int(ic)
	print("YUK ag turleri (gorunur, kadrajda) ", tur)
	_birlesir(kam.global_position, yz)
	var l := say.keys()
	l.sort_custom(func(a, b): return say[a][1] > say[b][1])
	for a: String in l.slice(0, 28):
		print("YUK ag kadrajda %5d gorunur %5d ornek %7d  %s" % [say[a][1], say[a][0], say[a][2], a])


## Çizimden hemen önceki işler: bağlantıları alınır, _i_cizim_bas sırayla çağırıp ölçer
func _cizon_al() -> void:
	for c: Dictionary in RenderingServer.frame_pre_draw.get_connections():
		var cb: Callable = c["callable"]
		if cb.get_object() != self and not (int(c["flags"]) & CONNECT_ONE_SHOT):
			var o := cb.get_object()
			var sc := (o if o is Script else (o.get_script() if o != null else null)) as Script
			_cizon.append([cb, "c " + (sc.resource_path.get_file() if sc != null else (o.get_class() if o != null else "?")) + " " + str(cb.get_method())])
			RenderingServer.frame_pre_draw.disconnect(cb)


## Aynı ağ + aynı malzemeli çoklu ağlar kamera UZAK'tan ötedeyse büyük hücrede birleşebilir: kadrajda kaç çizim kaç çizime iner
func _birlesir(kp: Vector3, yz: Array[Plane]) -> void:
	for h: float in [192.0, 256.0, 384.0]:
		var gr := {}
		var n := 0
		var ad := {}
		for x: Node in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
			var m := x as MultiMeshInstance3D
			if not m.is_visible_in_tree() or m.multimesh == null or m.multimesh.mesh == null:
				continue
			var k := m.global_transform * m.get_aabb()
			var c := k.get_center()
			var cn := Vector3((floorf(c.x / h) + 0.5) * h, c.y, (floorf(c.z / h) + 0.5) * h)
			if kp.distance_to(cn) < h * 0.71 + 32.0 or k.size.x > 100.0 or k.size.z > 100.0:
				continue
			var ic := true
			for p: Plane in yz:
				if p.distance_to(k.get_support(-p.normal)) > 0.0:
					ic = false
					break
			if not ic:
				continue
			n += m.multimesh.mesh.get_surface_count()
			var an := "%d|%s|%s|%d|%d|%s" % [m.multimesh.mesh.get_instance_id(), m.material_override, m.material_overlay, m.cast_shadow, m.layers, Vector2i(floori(c.x / h), floori(c.z / h))]
			gr[an] = m.multimesh.mesh.get_surface_count()
			var a := String(m.name).lstrip("@").get_slice("@", 0).rstrip("0123456789")
			ad[a] = int(ad.get(a, 0)) + 1
		var son := 0
		for g in gr:
			son += gr[g]
		var l := ad.keys()
		l.sort_custom(func(a, b): return ad[a] > ad[b])
		var y := ""
		for a in l.slice(0, 14):
			y += " %s=%d" % [a, ad[a]]
		print("YUK birlesir %d m: %d yuzey -> %d  |%s" % [int(h), n, son, y])


func _dugum_al(n: Node) -> void:
	if n == self or n.get_script() == null or _var.has(n.get_instance_id()):
		return
	var p := n.is_processing() and n.has_method("_process")
	var f := n.is_physics_processing() and n.has_method("_physics_process")
	if not p and not f:
		return
	_var[n.get_instance_id()] = true
	var ad: String = (n.get_script() as Script).resource_path.get_file()
	if ad == "":
		ad = "(gömülü) " + str(n.name)
	if p:
		n.set_process(false)
		var bk: Array = n.get_children().filter(func(c: Node) -> bool: return c is VisibleOnScreenNotifier3D)
		_pl.append([n, "p " + ad, n.process_priority, false, bk[0] if not bk.is_empty() else null])
	if f:
		n.set_physics_process(false)
		_fl.append([n, "f " + ad, n.process_physics_priority, false, null])
