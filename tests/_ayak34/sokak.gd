extends Node
## G34 oyun içi sokak figüranı videosu: bölüm sahnesini gerçek akışında açar, şehir/ordugâh canlandıktan sonra
## yürüyen (ve durup yeniden yürüyen) GDeri'li figüranları sırayla izler. İki görüntü yan yana: sol ayağa yakın
## (alçak, yandan; temas işaretleriyle: tests/_ayak34/sahne.gd'deki tanı), sağ oyun kamerası gibi (arkadan, yukarıdan).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x600 \
##     --write-movie x.avi --fixed-fps 30 res://tests/_ayak34/sokak.tscn -- --sokak=<bölüm> [--sokak-n=3] [--sokak-t=5]
## Satırlar: SOKAK34 izle=<kişi> v=… · SOKAK34_BITTI

var bolum := "8y"
var adet := 3
var sure := 5.0
var ch: Node3D
var cam_y: Camera3D
var cam_o: Camera3D
var cam_k: Camera3D
var kisi: Node3D
var _isaret: Array = [null, null]
var _temas := [false, false]
var _izlenen: Array = []
var kare_dizin := ""
var _kare_no := 0
var bekle := 25.0
var ad_on := ""
var merdiven_sec := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sokak="):
			bolum = a.trim_prefix("--sokak=")
		elif a.begins_with("--sokak-n="):
			adet = int(a.trim_prefix("--sokak-n="))
		elif a.begins_with("--sokak-t="):
			sure = float(a.trim_prefix("--sokak-t="))
		elif a == "--sokak-oto":
			GameState.autotest = true      # akış ilerlesin (otomatik oyuncu), figüranlar yürüsün
		elif a.begins_with("--sokak-kare="):
			# Kareleri betik yazar (--fixed-fps ile, --write-movie'siz): ısınma ve kişi arama çizimsiz geçer,
			# yalnız izleme kareleri çizilip kaydedilir (yazılımsal GL'de film kipi saatlerce sürüyordu)
			kare_dizin = a.trim_prefix("--sokak-kare=")
		elif a.begins_with("--sokak-ad="):
			ad_on = a.trim_prefix("--sokak-ad=")      # G34c: yalnız modeli bu adla başlayan kişi (nihat, asker_yeniceri)
		elif a == "--sokak-merdiven":
			merdiven_sec = true      # G34c: yalnız basamak çıkan/inen kişi (GAyak.merdiven)
		elif a.begins_with("--sokak-bekle="):
			bekle = float(a.trim_prefix("--sokak-bekle="))   # otomatik oyuncu bölümü bitirmeden izlemeye geçmek için
	if bolum == "13":
		GameState.chapter_outcomes[8] = "8.1"
		GameState.flags["cur_scene"] = "chapter12b"
		GameState.autotest = true
		GameState.autotest_variant = "city"
	elif bolum in ["23", "24"]:
		GameState.chapter_outcomes[8] = "8.1"
	_surus.call_deferred()


func _bekle(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _surus() -> void:
	var sc := load("res://scenes/chapter%s.tscn" % bolum) as PackedScene
	ch = sc.instantiate() as Node3D
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	if kare_dizin != "":
		RenderingServer.render_loop_enabled = false
	await _bekle(bekle)
	if kare_dizin != "" and OS.get_environment("SOKAK_OTO_KAL") != "1":
		GameState.autotest = false   # çizimsiz ısınmada otomatik oyuncu bölümü bitirip oyunu kapatıyordu (13)
	_kameralar()
	var t0 := Time.get_ticks_msec()
	var oyun_t := 0.0      # oyun zamanı (çizimsiz kipte duvar saati çok hızlı ilerlemez, oyun zamanı çok hızlı ilerler)
	while _izlenen.size() < adet and Time.get_ticks_msec() - t0 < 240000 and oyun_t < 240.0:
		_dur_kabul = Time.get_ticks_msec() - t0 > 60000 or (kare_dizin != "" and oyun_t > 10.0)
		oyun_t += 0.5
		_konum_al()
		await _bekle(0.5)
		kisi = _sec()
		if kisi == null and OS.get_environment("SOKAKDBG") == "1":
			var say := [0, 0, 0]
			for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
				say[0] += 1
				var gg = (n as Node).get_node_or_null("GDeri")
				if gg != null and gg.get("model") != null:
					say[1] += 1
					if _konumlar.has(n.get_instance_id()) and (n as Node3D).global_position.distance_to(_konumlar[n.get_instance_id()]) > 0.2:
						say[2] += 1
			print("SOKAKDBG kisi=%d gderi=%d yuruyen=%d" % say)
		if kisi == null:
			continue
		_izlenen.append(kisi)
		var g := kisi.get_node_or_null("GDeri")
		print("SOKAK34 izle=%s@%s" % [str(g.get("ad")) if g else "?", kisi.name])
		var t := 0.0
		_konum_ilk = true
		if kare_dizin != "":
			RenderingServer.render_loop_enabled = true
		while t < sure and is_instance_valid(kisi):
			await get_tree().process_frame
			t += get_process_delta_time()
			if kare_dizin != "":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/k%05d.jpg" % [kare_dizin, _kare_no], 0.9)
				_kare_no += 1
		if kare_dizin != "":
			RenderingServer.render_loop_enabled = false
	print("SOKAK34_BITTI")
	get_tree().quit()


func _kameralar() -> void:
	cam_k = Camera3D.new()
	ch.add_child(cam_k)
	cam_k.make_current()
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	var cl := CanvasLayer.new()
	cl.layer = 50
	add_child(cl)
	cl.add_child(hb)
	for i in 2:
		var svc := SubViewportContainer.new()
		svc.stretch = true
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(svc)
		var sv := SubViewport.new()
		sv.world_3d = ch.get_world_3d()
		sv.msaa_3d = Viewport.MSAA_4X
		svc.add_child(sv)
		var c := Camera3D.new()
		c.fov = 40.0 if i == 0 else 55.0
		c.far = 600.0
		sv.add_child(c)
		c.current = true
		if i == 0:
			cam_y = c
		else:
			cam_o = c


var _konumlar := {}
var _dur_kabul := false      # bir dakikada yürüyen bulunmazsa duran figüran da (duruşta ayak kilidi, dönüş)

## Yarım saniye önceki konumlar (yürüyeni kendi ölçer: uzaktakinin Rig.speed'i güncellenmiyor)
func _konum_al() -> void:
	_konumlar.clear()
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		_konumlar[n.get_instance_id()] = (n as Node3D).global_position


## Oyuncuya yakın (250 m), son yarım saniyede yürümüş GDeri'li kişi (daha önce izlenmemiş)
func _sec() -> Node3D:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var mer := pl.global_position if pl else (get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else Vector3.ZERO)
	var en: Node3D = null
	var en_d := 1e9
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var p := n as Node3D
		if p == null or p in _izlenen or not p.is_visible_in_tree():
			continue
		var g := p.get_node_or_null("GDeri")
		if g == null or g.get("model") == null:
			continue
		if ad_on != "" and not str(g.get("ad")).begins_with(ad_on):
			continue
		var onceki: Vector3 = _konumlar.get(p.get_instance_id(), Vector3.INF)
		if merdiven_sec:
			# Basamak/kenar: yürüdüğü doğrultuda 35 cm önündeki zemin altındakinden 5 cm'den çok farklı (GAyak.merdiven yalnız
			# kameraya yakın kişide hesaplanıyor: izlemeden önce kamera uzakta)
			if onceki == Vector3.INF:
				continue
			var yon := Vector3(p.global_position.x - onceki.x, 0.0, p.global_position.z - onceki.z)
			if yon.length() < 0.2:
				continue
			var z0 := Unclip.floor_y(p, p.global_position, 0.6, 1.2)
			var z1 := Unclip.floor_y(p, p.global_position + yon.normalized() * 0.35, 0.6, 1.2)
			if is_nan(z0) or is_nan(z1) or absf(z1 - z0) < 0.05:
				continue
		var yuruyen := onceki != Vector3.INF and Vector2(p.global_position.x - onceki.x, p.global_position.z - onceki.z).length() >= 0.2
		var d := p.global_position.distance_to(mer)
		if d < en_d and d < 250.0 and (yuruyen or _dur_kabul):
			en_d = d
			en = p
	return en


var _konum_ilk := true

func _process(delta: float) -> void:
	if kisi == null or not is_instance_valid(kisi) or cam_y == null:
		return
	var p := kisi.global_position
	var fw := kisi.global_basis.z
	fw.y = 0.0
	fw = fw.normalized() if fw.length() > 0.01 else Vector3.BACK
	var yan := Vector3.UP.cross(fw).normalized()
	var k := 1.0 if _konum_ilk else clampf(delta * 3.0, 0.0, 1.0)
	_konum_ilk = false
	cam_y.global_position = cam_y.global_position.lerp(p + yan * 2.3 + Vector3(0, 0.55, 0) + fw * 0.3, k)
	cam_y.look_at(p + Vector3(0, 0.35, 0))
	cam_o.global_position = cam_o.global_position.lerp(p - fw * 3.5 + yan * 3.5 + Vector3(0, 3.2, 0), k)
	cam_o.look_at(p + Vector3(0, 0.8, 0))
	cam_k.global_transform = cam_o.global_transform
	_tani()


## G34c: işaret aracı deney sahnesiyle aynı (tests/_ayak34/sahne.gd): taban ortasında, yalnız basılı ayakta
var _olcu_t = null
var _olcu_k: Node3D = null
var _son_orta := [Vector3.INF, Vector3.INF]

func _tani() -> void:
	var g := kisi.get_node_or_null("GDeri")
	if g == null or g.get("model") == null:
		return
	if _olcu_t == null or _olcu_k != kisi:
		_olcu_t = preload("res://tests/_ayak34c/olcu.gd").new(g)
		_olcu_k = kisi
		_son_orta = [Vector3.INF, Vector3.INF]
		for s in 2:
			if is_instance_valid(_isaret[s]):
				(_isaret[s] as Node).queue_free()
			_temas[s] = false
	var dt := get_process_delta_time()
	for s in 2:
		var orta: Vector3 = _olcu_t.taban_orta(s)
		if orta == Vector3.INF:
			continue
		var zy := Unclip.floor_y(kisi, orta, 0.6, 1.2)
		var en: float = float(_olcu_t.temas_y(s)) - zy if not is_nan(zy) else INF
		var hz := 0.0
		if _son_orta[s] != Vector3.INF and dt > 0.0:
			hz = Vector2(orta.x - _son_orta[s].x, orta.z - _son_orta[s].z).length() / dt
		_son_orta[s] = orta
		var t: bool = en <= 0.025 and not is_nan(zy) and (hz < 0.3 or _temas[s])
		if t and not _temas[s]:
			var m := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.035
			cm.bottom_radius = 0.035
			cm.height = 0.006
			m.mesh = cm
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color(1, 0.1, 0.1) if s == 0 else Color(0.1, 0.3, 1)
			mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mt.no_depth_test = true
			m.material_override = mt
			ch.add_child(m)
			m.global_position = Vector3(orta.x, zy + 0.004, orta.z)
			_isaret[s] = m
		elif not t and _temas[s] and is_instance_valid(_isaret[s]):
			(_isaret[s] as Node3D).visible = false
			(_isaret[s] as Node).queue_free()
		_temas[s] = t
