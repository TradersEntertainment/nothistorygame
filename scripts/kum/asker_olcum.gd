extends Node3D
## KUM HAVUZU D0: asker başarım sondası (gizli "yarat" menüsü → Kum Havuzu · Asker ölçümü).
## Düz bir ovada iki ordu, 10 × 10'luk bölükler halinde karşı karşıya. Aynı ordu dört çizim yoluyla kurulur:
##   tam   : her asker gerçek karakter (Osmanlı Soldier, Bizans Person; silahlı, nefes alır, "Yürüt" ile yürür)
##   donuk : Crowd: karakterin pişmiş donmuş kopyası, MultiMesh, 150 m ötesi siluet (bugünkü kalabalıklar)
##   poz   : PoseCrew: her poz bir MultiMesh, askerler döngüyle poz değiştirir (mızrak dürter, okçu atar, kalkan)
##   kosu  : dört karelik koşu, her kare bütün askerlerin dönüşümü yeniden yazılır (birlik katmanının çizim yolu, D2)
## Sayı 250 / 500 / 1000 / 2000; kamera tepeden (RTS) ya da göz hizası; gölge ve dış hat açılıp kapanır.
## Gösterge: FPS, kare süresi (ortalama / %95), çizim çağrısı, üçgen (MultiMesh örnekleri dahil, en ayrıntılı katmanla:
## üst sınır), işlem süresi, düğüm, video belleği, kurulum süresi.
## "Hepsini ölç": her kip × sayı × kamera için 2 sn oturma + 6 sn ölçüm; tablo ekranda, user://kum_olcum.txt'de ve panoda
## (sahibi sohbete yapıştırır). --autotest: her kip 250 ve 1000 kişiyle kısa koşar, KUMOLCUM satırları + AUTOTEST.

const Zemin := preload("res://scripts/level/zemin.gd")
const KIPLER := ["tam", "donuk", "poz", "kosu"]
const SAYILAR := [250, 500, 1000, 2000]
const KAMERALAR := ["rts", "goz"]
const BOLUK := 10            # bölük 10 × 10
const ARA_SAF := 1.25        # aynı saftaki iki asker arası (m)
const ARA_SIRA := 1.5        # saflar arası
const ARA_BOLUK := 4.0       # bölükler arası boşluk
const CEPHE := 16.0          # ön saf z = ±CEPHE (iki ordu arası 32 m)
const KOSU_HIZ := 3.2        # koşan kipte (m/sn)
const KOSU_ADIM := 1.6       # dört karelik koşu döngüsünün yolu (m)
const KOSU_GENLIK := 12.0    # bölük ileri koşar, döner, geri koşar (m)
const YURU_HIZ := 1.3        # tam kipte "Yürüt"
const YURU_GENLIK := 5.0
const OTUR := 2.0            # ölçümden önce oturma (sn)
const OLC := 6.0             # ölçüm (sn)
const KOSU_POZ := ["run_a", "run_m", "run_b"]

var _otur := OTUR
var _olc_sn := OLC
var _sayilar: Array = SAYILAR
var kip := "donuk"
var sayi := 1000
var kamera := "rts"
var golge := true
var dis_hat := true
var yuru := false

var _kok: Node3D
var _cam: Camera3D
var _gunes: DirectionalLight3D
var _yerler: Array = []          # {"xf", "side", "coat", "hat", "arm", "bolük", "yon"}
var _kisiler: Array = []         # tam kip: [düğüm, taban konum, yön (+1/-1), bölük]
var _kosu: Array = []            # koşan kip: türler [{"mm": [MultiMesh ×3], "ids": [yer sırası]}]
var _poz: PoseCrew
var _mmis: Array = []            # ölçüm için kipteki MultiMeshInstance3D'ler
var _tris := {}                  # Mesh -> en ayrıntılı katmanın üçgeni
var _kurulum_ms := 0.0
var _kuruluyor := false
var _olcum := false
var _iptal := false
var _t := 0.0
var _kareler: Array = []         # [zaman, kare süresi] son 5 sn
var _sonuc: Array = []           # Hepsini ölç satırları
var _sonuc_metin := ""
var _son_ucgen := -1
var _odak := Vector3.ZERO        # RTS kamerasının baktığı yer
var _rts_uzak := 95.0
var _rts_aci := 0.0
var _eski_vsync := DisplayServer.VSYNC_ENABLED
var _eski_max_fps := 0
var _eski_dis_hat := true

# Arayüz
var _ui: CanvasLayer
var _bilgi: Label
var _durum: Label
var _tablo: Label
var _dugmeler := {}


func _ready() -> void:
	_eski_dis_hat = Props.outlines
	_eski_vsync = DisplayServer.window_get_vsync_mode()
	_eski_max_fps = Engine.max_fps
	# Ölçümde kare sınırı yok (dikey eşitleme açıkken FPS ekranın tazeleme hızına takılırdı)
	if not GameState.autotest:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	tree_exiting.connect(_birak)
	_dunya()
	_arayuz()
	if _arg("arayuz") == "yok":
		_ui.visible = false      # kapak ve rapor kareleri
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if GameState.autotest:
		_otomatik.call_deferred()
	elif _arg("hepsi") == "hizli":
		# Doğrulama: "Hepsini ölç" yolu kısa sürelerle ve yalnız 250 kişiyle; bitince çıkar
		_otur = 1.5
		_olc_sn = 0.7
		_sayilar = [250]
		_hizli.call_deferred()
	else:
		_kur.call_deferred()


func _birak() -> void:
	Props.outlines = _eski_dis_hat
	if not GameState.autotest:
		DisplayServer.window_set_vsync_mode(_eski_vsync)
		Engine.max_fps = _eski_max_fps


# --- Dünya ----------------------------------------------------------------------------------------------------------

func _dunya() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4f86c6")
	sm.sky_horizon_color = Color("cfd6d8")
	sm.ground_horizon_color = Color("a99f80")
	sm.ground_bottom_color = Color("6e6650")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_gunes = DirectionalLight3D.new()
	_gunes.light_color = Color("ffe6bd")
	_gunes.light_energy = 1.2
	_gunes.rotation_degrees = Vector3(-46, -38, 0)
	_gunes.shadow_enabled = true
	_gunes.directional_shadow_max_distance = 160.0
	add_child(_gunes)
	# Ova: oyunun ortak zemin malzemesi (ordugâh yöresi); çarpışmalı (Unclip ve yere oturma buradan okur)
	Zemin.yore("ordugah", self)
	var g := StaticBody3D.new()
	g.name = "Ova"
	var gm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	gm.mesh = pm
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(gm)
	# Köşe rengi olmayan levhada gölgelendirici ipucu rengiyle çalışır (yoksa beyaz: kum/çakıl tonuna kaçıyordu)
	Zemin.kutu_zemin(gm, Color("5f6e36"), "ordugah", {"cignenme": 0.25})
	var cs := CollisionShape3D.new()
	var ws := WorldBoundaryShape3D.new()
	cs.shape = ws
	g.add_child(cs)
	add_child(g)
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.far = 1200.0
	add_child(_cam)
	_cam.current = true
	_kok = Node3D.new()
	_kok.name = "Ordu"
	add_child(_kok)


## Dizilış: Osmanlı +z'de (ön saf z = CEPHE, yüzü -z), Bizans -z'de. Her taraf n/2 kişi, 100'lük bölükler yan yana.
func _dizilis(n: int) -> void:
	_yerler.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	for side: String in ["O", "B"]:
		var m := (n + 1) / 2 if side == "O" else n / 2
		var nb := ceili(float(m) / float(BOLUK * BOLUK))
		var gen := float(BOLUK - 1) * ARA_SAF + ARA_BOLUK
		var yon := -1.0 if side == "O" else 1.0
		for i in m:
			var c := i / (BOLUK * BOLUK)
			var j := i % (BOLUK * BOLUK)
			var r := j / BOLUK
			var f := j % BOLUK
			var x := (float(c) - float(nb - 1) * 0.5) * gen + (float(f) - float(BOLUK - 1) * 0.5) * ARA_SAF
			var z := -yon * (CEPHE + float(r) * ARA_SIRA)
			x += rng.randf_range(-0.08, 0.08)
			z += rng.randf_range(-0.08, 0.08)
			var yaw := (PI if side == "O" else 0.0) + deg_to_rad(rng.randf_range(-6.0, 6.0))
			var kind := c % 3
			var arm: String
			if side == "O":
				arm = ["spear", "bow", "sword_shield"][kind]
			else:
				arm = ["spear", "bow", "spear_shield"][kind]
			var coat: Color = (Crowd.OTT_COATS if side == "O" else Crowd.BYZ_COATS)[c % 6]
			var hat := ("turban" if c % 4 == 3 else "bork") if side == "O" else "helm"
			_yerler.append({"xf": Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z)), "side": side, "coat": coat, "hat": hat,
				"arm": arm, "bolük": c + (0 if side == "O" else 1000), "yon": yon})


func _spec(y: Dictionary) -> Dictionary:
	if y["side"] == "O":
		return {"side": "O", "coat": y["coat"], "hat": y["hat"], "arm": y["arm"]}
	return {"side": "B", "coat": y["coat"], "arm": y["arm"]}


# --- Kurulum --------------------------------------------------------------------------------------------------------

func _temizle() -> void:
	_kisiler.clear()
	_kosu.clear()
	_mmis.clear()
	_poz = null
	for c in _kok.get_children():
		_kok.remove_child(c)
		c.queue_free()


func _kur() -> void:
	if _kuruluyor:
		return
	_kuruluyor = true
	_temizle()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	Props.outlines = dis_hat
	_dizilis(sayi)
	_kurulum_ms = 0.0
	var t0 := Time.get_ticks_usec()
	match kip:
		"tam":
			var parti := 25
			for i in _yerler.size():
				var y: Dictionary = _yerler[i]
				var tb := Time.get_ticks_usec()
				var n: Node3D
				if y["side"] == "O":
					var s := Soldier.new(y["coat"], "stand", y["hat"])
					n = s
				else:
					var k := Crowd.BYZ_COATS.find(y["coat"])
					var p := Person.new({"coat": y["coat"], "pants": [Color("3a2a22"), Color("2a2a30"), Color("4a3a2a")][maxi(k, 0) % 3],
						"hat": "helm", "beard": k % 3 != 1, "mustache": k % 2 == 0, "n": 900 + k})
					p.set_meta("no_talk", true)
					n = p
				n.transform = y["xf"]
				_kok.add_child(n)
				if y["side"] == "O":
					(n as Soldier).equip(y["arm"])
				else:
					(n as Person).equip(y["arm"], Crowd.BYZ_COATS[(maxi(Crowd.BYZ_COATS.find(y["coat"]), 0) + 2) % Crowd.BYZ_COATS.size()])
				if not dis_hat:
					Props.strip_outlines(n)
				_kisiler.append([n, (y["xf"] as Transform3D).origin, float(y["yon"]), int(y["bolük"])])
				_kurulum_ms += float(Time.get_ticks_usec() - tb) / 1000.0
				if i % parti == parti - 1:
					_durum_yaz(tr("UI_KUM_KURULUYOR") % [i + 1, _yerler.size()])
					await get_tree().process_frame
					if not is_inside_tree():
						return
		"donuk":
			var items: Array = []
			for y: Dictionary in _yerler:
				items.append([y["xf"], _spec(y)])
			for mi in Crowd.place(_kok, items):
				_mmis.append(mi)
			if not dis_hat:
				_hat_kaldir()
			_kurulum_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		"poz":
			_poz = PoseCrew.new(1453)
			_kok.add_child(_poz)
			for y: Dictionary in _yerler:
				var cyc := "thrust" if y["arm"] == "spear" else ("archer" if y["arm"] == "bow" else "cover")
				_poz.add(y["xf"], _spec(y), cyc, int(y["bolük"]) if cyc == "cover" else -1)
			_poz.build()
			for mi in _poz.find_children("*", "MultiMeshInstance3D", true, false):
				_mmis.append(mi)
			if not dis_hat:
				_hat_kaldir()
			_kurulum_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		"kosu":
			_kosu_kur()
			_kurulum_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	_golge_uygula()
	_kamera_yerlestir()
	_secim_goster()
	_lod_hazirla()
	_kareler.clear()
	_son_ucgen = -1
	_kuruluyor = false
	_durum_yaz("")
	print("KUMKUR kip=%s n=%d kurulum_ms=%.0f" % [kip, _yerler.size(), _kurulum_ms])


## Koşan kip: tür başına üç poz ağı (run_a, run_m, run_b); kişi o an yalnız kendi karesinin ağında (sıkı yuva)
func _kosu_kur() -> void:
	var turler := {}
	for i in _yerler.size():
		var y: Dictionary = _yerler[i]
		var key := "%s|%s|%s|%s" % [y["side"], (y["coat"] as Color).to_html(), y["hat"], y["arm"]]
		if not turler.has(key):
			turler[key] = []
		(turler[key] as Array).append(i)
	var mat := CharKit.vc_mat(dis_hat)
	for key: String in turler:
		var ids: Array = turler[key]
		var y0: Dictionary = _yerler[ids[0]]
		var mms: Array = []
		for pz: String in KOSU_POZ:
			var mesh: ArrayMesh
			if y0["side"] == "O":
				mesh = Crowd.ottoman(y0["coat"], y0["hat"], y0["arm"], pz)
			else:
				mesh = Crowd.byzantine(y0["coat"], y0["arm"], pz)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = ids.size()
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			_kok.add_child(mi)
			_mmis.append(mi)
			mms.append(mm)
		_kosu.append({"mm": mms, "ids": ids})
	_kosu_adim(0.0)
	# Görünürlük kutusu bütün koşu alanı (ilk dönüşümler boşken kutu küçük kalıp kırpılmasın)
	var box := _ordu_kutusu().grow(KOSU_GENLIK + 2.0)
	for mi: MultiMeshInstance3D in _mmis:
		mi.custom_aabb = box


func _ordu_kutusu() -> AABB:
	var b := AABB((_yerler[0]["xf"] as Transform3D).origin, Vector3.ZERO)
	for y: Dictionary in _yerler:
		b = b.expand((y["xf"] as Transform3D).origin)
	b.size.y = 2.4
	return b


## Bölük ileri koşar, döner, geri koşar (üçgen dalga); kare yürünen yoldan, hafif sekme
func _kosu_adim(t: float) -> void:
	var yol := 2.0 * KOSU_GENLIK
	for tur: Dictionary in _kosu:
		var mms: Array = tur["mm"]
		var ids: Array = tur["ids"]
		var dolu := [0, 0, 0]
		for i: int in ids:
			var y: Dictionary = _yerler[i]
			var b := int(y["bolük"])
			var s := fmod(t * KOSU_HIZ + float(b % 1000) * 3.7, yol)
			var ileri := s < KOSU_GENLIK
			var d := s if ileri else yol - s
			var yon := float(y["yon"])
			var o: Vector3 = (y["xf"] as Transform3D).origin
			var p := o + Vector3(0, 0, yon * d)
			var cyc := fmod(t * KOSU_HIZ / KOSU_ADIM + float(i) * 0.37, 1.0)
			var kare: int = [0, 1, 2, 1][int(cyc * 4.0) % 4]
			p.y = 0.05 * absf(sin(cyc * TAU))
			var bak := yon if ileri else -yon
			var xf := Transform3D(Basis(Vector3.UP, atan2(0.0, bak)), p)
			(mms[kare] as MultiMesh).set_instance_transform(dolu[kare], xf)
			dolu[kare] += 1
		for k in 3:
			(mms[k] as MultiMesh).visible_instance_count = dolu[k]


func _hat_kaldir() -> void:
	var m := CharKit.vc_mat(false)
	for mi: MultiMeshInstance3D in _mmis:
		if mi.material_override == CharKit.vc_mat(true):
			mi.material_override = m


func _golge_uygula() -> void:
	_gunes.shadow_enabled = golge


# --- Kamera ---------------------------------------------------------------------------------------------------------

func _kamera_yerlestir() -> void:
	if _yerler.is_empty():
		return
	var box := _ordu_kutusu()
	if kamera == "rts":
		_odak = Vector3(box.get_center().x, 0, 0)
		_rts_uzak = clampf(maxf(box.size.x, box.size.z) * 0.55 + 22.0, 50.0, 200.0)
		_rts_aci = 0.0
		_rts_guncelle()
	else:
		# Göz hizası: saflarda, Osmanlı ortadaki iki bölüğünün arasındaki boşlukta, ikinci safın hizasında; iki yanda
		# kendi bölükleri, önde karşı ordu (en yakın askerler en ayrıntılı katmanda)
		var m := (sayi + 1) / 2
		var nb := ceili(float(m) / float(BOLUK * BOLUK))
		var gen := float(BOLUK - 1) * ARA_SAF + ARA_BOLUK
		var gx := (float((nb - 1) / 2) - float(nb - 1) * 0.5 + 0.5) * gen
		_cam.global_position = Vector3(gx, 1.7, CEPHE + ARA_SIRA * 1.5)
		_cam.look_at(Vector3(gx - 5.0, 1.3, -CEPHE - 8.0), Vector3.UP)
	_secim_goster()


func _rts_guncelle() -> void:
	var yon := Vector3(sin(_rts_aci), 0, cos(_rts_aci))
	_cam.global_position = _odak + yon * _rts_uzak * 0.62 + Vector3(0, _rts_uzak * 0.62, 0)
	_cam.look_at(_odak, Vector3.UP)


# --- Döngü ----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	var now := float(Time.get_ticks_msec()) / 1000.0
	_kareler.append([now, delta * 1000.0])
	while not _kareler.is_empty() and now - float(_kareler[0][0]) > 5.0:
		_kareler.pop_front()
	if not _kuruluyor:
		if kip == "kosu" and not _kosu.is_empty():
			_kosu_adim(_t)
		elif kip == "tam" and yuru:
			_yurut()
	if kamera == "rts" and not _olcum and not GameState.autotest:
		var v := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back"))
		if v != Vector2.ZERO:
			var b := Basis(Vector3.UP, _rts_aci)
			_odak += b * Vector3(v.x, 0, v.y) * delta * _rts_uzak * 0.6
			_rts_guncelle()
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_bilgi_yaz()


func _yurut() -> void:
	for k: Array in _kisiler:
		var n: Node3D = k[0]
		if not is_instance_valid(n):
			continue
		var o: Vector3 = k[1]
		var yon: float = k[2]
		var yol := 2.0 * YURU_GENLIK
		var s := fmod(_t * YURU_HIZ + float(int(k[3]) % 1000) * 2.3, yol)
		var ileri := s < YURU_GENLIK
		var d := s if ileri else yol - s
		n.position = Vector3(o.x, n.position.y, o.z + yon * d)
		var bak := yon if ileri else -yon
		n.rotation.y = atan2(0.0, bak)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if _olcum:
			_iptal = true
		else:
			GameState.change_scene("res://scenes/main.tscn")
		get_viewport().set_input_as_handled()
		return
	if kamera != "rts" or _olcum:
		return
	if e is InputEventMouseButton and e.pressed:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_rts_uzak = maxf(_rts_uzak * 0.9, 20.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_rts_uzak = minf(_rts_uzak * 1.1, 320.0)
		_rts_guncelle()
	elif e is InputEventKey and e.pressed:
		var kc := (e as InputEventKey).keycode
		if kc == KEY_Q:
			_rts_aci += 0.15
			_rts_guncelle()
		elif kc == KEY_E:
			_rts_aci -= 0.15
			_rts_guncelle()


# --- Ölçüm ----------------------------------------------------------------------------------------------------------

## Anlık değerler: FPS, kare ms (son 5 sn ortalama ve %95), çizim, üçgen, işlem ms, düğüm, video belleği
func _olc(ucgen := true) -> Dictionary:
	var ms: Array = []
	for k: Array in _kareler:
		ms.append(float(k[1]))
	ms.sort()
	var ort := 0.0
	for v: float in ms:
		ort += v
	ort = ort / maxf(float(ms.size()), 1.0)
	var p95: float = ms[mini(int(float(ms.size()) * 0.95), ms.size() - 1)] if not ms.is_empty() else 0.0
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	return {
		"fps": Engine.get_frames_per_second(), "ms": ort, "p95": p95,
		"cizim": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"ucgen": prims + (_ornek_ucgen() if ucgen else 0),
		"islem": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"fizik": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"dugum": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"vram": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576,
	}


## Çizim sayacı MultiMesh'i çizim başına bir figür sayar; görünen her örnek ayrıca, kameraya uzaklığına göre Godot'nun
## seçeceği ayrıntı katmanının üçgeniyle eklenir (perf_run.sh RTRI yöntemi, ama ağ kutusu yerine örnek başına uzaklık).
## Görüş dışındaki örnekler ve uzaklık aralığı dışındaki ağlar sayılmaz; dış hat ikinci geçiştir (×2).
func _ornek_ucgen() -> int:
	var planes := _cam.get_frustum()
	var cpos := _cam.global_position
	var vs := get_viewport().get_visible_rect().size
	var vfov := deg_to_rad(_cam.fov)
	var hfov := 2.0 * atan(tan(vfov * 0.5) * vs.x / maxf(vs.y, 1.0)) if _cam.keep_aspect == Camera3D.KEEP_HEIGHT else vfov
	var mult := 2.0 * tan(hfov * 0.5)
	var thr := get_viewport().mesh_lod_threshold / maxf(vs.x, 1.0)
	var top := 0
	for n in _mmis:
		if not is_instance_valid(n):
			continue
		var mi := n as MultiMeshInstance3D
		if not mi.is_visible_in_tree() or mi.multimesh == null or mi.multimesh.mesh == null:
			continue
		var mm := mi.multimesh
		var cnt := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		if cnt <= 1:
			continue
		var passes := 2 if (mi.material_override and mi.material_override.next_pass) else 1
		var ilk := true
		for i in cnt:
			var p: Vector3 = mi.global_transform * (mm.get_instance_transform(i).origin + Vector3(0, 0.9, 0))
			var dc := cpos.distance_to(p)
			if (mi.visibility_range_end > 0.0 and dc > mi.visibility_range_end) or dc < mi.visibility_range_begin:
				continue
			var gorunur := true
			for pl: Plane in planes:
				if pl.distance_to(p) > 1.2:
					gorunur = false
					break
			if not gorunur:
				continue
			if ilk:
				ilk = false      # ilkini çizim sayacı saydı
				continue
			top += _lod_ucgen(mm.mesh, dc * mult, thr) * passes
	return top


## Ağın seçilecek katmandaki üçgeni (Godot: kenar uzunluğu / (uzaklık × çarpan) <= eşik olan en kaba katman)
func _lod_ucgen(m: Mesh, dmult: float, thr: float) -> int:
	if not _tris.has(m):
		var tab: Array = []
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var ix = a[Mesh.ARRAY_INDEX]
			var base: int = (ix.size() if ix != null and ix.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			var lv: Array = []
			if m is ArrayMesh and (RenderingServer.mesh_get_surface(m.get_rid(), s).get("lods", []) as Array).size() > 0:
				var im := ImporterMesh.new()
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
				im.generate_lods(25.0, 60.0, [])
				for l in im.get_surface_lod_count(0):
					lv.append([im.get_surface_lod_size(0, l), im.get_surface_lod_indices(0, l).size() / 3])
			tab.append([base, lv])
		_tris[m] = tab
	var t := 0
	for sf: Array in _tris[m]:
		var cur: int = sf[0]
		for l: Array in sf[1]:
			if dmult <= 0.0 or float(l[0]) / dmult > thr:
				break
			cur = l[1]
		t += cur
	return t


## Ölçüm sırasında katman tablosu kurulmasın diye kurulumdan hemen sonra (kurulum süresine sayılmaz)
func _lod_hazirla() -> void:
	for n in _mmis:
		if is_instance_valid(n) and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			_lod_ucgen((n as MultiMeshInstance3D).multimesh.mesh, 1.0, 1.0)


func _bilgi_yaz() -> void:
	if _bilgi == null:
		return
	# Üçgen sayımı (örnek başına uzaklık) ölçülen kareye yük bindirmesin: ölçümde hiç, değilse iki saniyede bir
	var say_ucgen := not _olcum and (_son_ucgen < 0 or int(_t) % 2 == 0)
	var o := _olc(say_ucgen)
	if say_ucgen:
		_son_ucgen = int(o["ucgen"])
	else:
		o["ucgen"] = maxi(_son_ucgen, 0)
	_bilgi.text = tr("UI_KUM_BILGI1") % [o["fps"], o["ms"], o["p95"], o["cizim"], float(o["ucgen"]) / 1000.0] + "\n" + \
		tr("UI_KUM_BILGI2") % [o["islem"], o["fizik"], o["dugum"], o["vram"], _kurulum_ms]


func _makine() -> String:
	var vs := DisplayServer.window_get_size()
	return "KUM OLCUM %s | %s | %s | %s | %dx%d | kalite %d | %s" % [GameState.version_text(), OS.get_name(), RenderingServer.get_video_adapter_name(), OS.get_processor_name(), vs.x, vs.y,
		int(GameState.settings.get("quality", 2)), RenderingServer.get_current_rendering_method()]


func _hepsini_olc() -> void:
	if _olcum or _kuruluyor:
		return
	_olcum = true
	_iptal = false
	_sonuc.clear()
	var eski := [kip, sayi, kamera]
	var adim := 0
	var toplam := KIPLER.size() * _sayilar.size() * KAMERALAR.size()
	for k: String in KIPLER:
		for n: int in _sayilar:
			kip = k
			sayi = n
			_secim_goster()
			await _kur()
			if not is_inside_tree():
				return
			var kur_ms := _kurulum_ms
			for c: String in KAMERALAR:
				adim += 1
				kamera = c
				_kamera_yerlestir()
				_durum_yaz(tr("UI_KUM_OLCULUYOR") % [adim, toplam, "%s %d %s" % [k, n, c]])
				await _bekle(_otur)
				_kareler.clear()
				var ciz := 0
				var ucg := 0
				var isl := 0.0
				var orn := 0
				var t0 := float(Time.get_ticks_msec()) / 1000.0
				while float(Time.get_ticks_msec()) / 1000.0 - t0 < _olc_sn:
					await get_tree().process_frame
					if not is_inside_tree():
						return
					if _iptal:
						break
					ciz += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
					isl += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
					orn += 1
				var son := _olc()
				ucg = int(son["ucgen"])
				orn = maxi(orn, 1)
				_sonuc.append({"kip": k, "n": n, "kamera": c, "fps": float(_kareler.size()) / maxf(_kareler_suresi(), 0.001),
					"ms": son["ms"], "p95": son["p95"], "cizim": ciz / orn, "ucgen": ucg, "islem": isl / orn,
					"kurulum": kur_ms, "dugum": son["dugum"]})
				_tablo_yaz()
				if _iptal:
					break
			if _iptal:
				break
		if _iptal:
			break
	kip = eski[0]
	sayi = eski[1]
	kamera = eski[2]
	_olcum = false
	_secim_goster()
	_sonuc_metin = _metin()
	_kaydet()
	DisplayServer.clipboard_set(_sonuc_metin)
	_durum_yaz(tr("UI_KUM_BITTI"))
	await _kur()


func _kareler_suresi() -> float:
	var s := 0.0
	for k: Array in _kareler:
		s += float(k[1]) / 1000.0
	return s


func _bekle(sn: float) -> void:
	var t0 := float(Time.get_ticks_msec()) / 1000.0
	while float(Time.get_ticks_msec()) / 1000.0 - t0 < sn:
		await get_tree().process_frame
		if not is_inside_tree() or _iptal:
			return


func _metin() -> String:
	var s := _makine() + " | golge %s | dis hat %s\n" % ["acik" if golge else "kapali", "acik" if dis_hat else "kapali"]
	s += "kip    sayi  kamera   fps   ms_ort  ms_95  cizim  ucgen_bin  islem_ms  kurulum_ms  dugum\n"
	for r: Dictionary in _sonuc:
		s += "%-6s %5d  %-6s %6.1f  %6.1f %6.1f  %5d  %9.0f  %8.2f  %10.0f  %6d\n" % [r["kip"], r["n"], r["kamera"], r["fps"],
			r["ms"], r["p95"], r["cizim"], float(r["ucgen"]) / 1000.0, r["islem"], r["kurulum"], r["dugum"]]
	return s


func _kaydet() -> void:
	var f := FileAccess.open("user://kum_olcum.txt", FileAccess.WRITE)
	if f:
		f.store_string(_sonuc_metin)
		f.close()
	print(_sonuc_metin)


# --- Arayüz ---------------------------------------------------------------------------------------------------------

func _arayuz() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)
	var pc := PanelContainer.new()
	pc.position = Vector2(16, 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.075, 0.055, 0.86)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	pc.add_theme_stylebox_override("panel", sb)
	_ui.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	var bas := Label.new()
	bas.text = tr("UI_KUM_OLCUM")
	bas.add_theme_font_size_override("font_size", 22)
	bas.add_theme_color_override("font_color", Color("ffd24a"))
	v.add_child(bas)
	v.add_child(_satir("kip", [["tam", "UI_KUM_KIP_TAM"], ["donuk", "UI_KUM_KIP_DONUK"], ["poz", "UI_KUM_KIP_POZ"],
		["kosu", "UI_KUM_KIP_KOSU"]]))
	v.add_child(_satir("sayi", [[250, "250"], [500, "500"], [1000, "1000"], [2000, "2000"]]))
	v.add_child(_satir("kamera", [["rts", "UI_KUM_KAMERA_RTS"], ["goz", "UI_KUM_KAMERA_GOZ"]]))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for a: Array in [["golge", "UI_KUM_GOLGE"], ["dis_hat", "UI_KUM_DISHAT"], ["yuru", "UI_KUM_YURU"]]:
		var b := CheckButton.new()
		b.text = tr(a[1])
		b.button_pressed = bool(get(a[0]))
		b.focus_mode = Control.FOCUS_NONE
		var ad: String = a[0]
		b.toggled.connect(func(on: bool): _ayar(ad, on))
		h.add_child(b)
		_dugmeler[ad] = b
	v.add_child(h)
	_bilgi = Label.new()
	_bilgi.add_theme_font_size_override("font_size", 16)
	v.add_child(_bilgi)
	_durum = Label.new()
	_durum.add_theme_font_size_override("font_size", 16)
	_durum.add_theme_color_override("font_color", Color("ffd24a"))
	v.add_child(_durum)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	for a: Array in [["UI_KUM_HEPSI", _hepsini_olc], ["UI_KUM_KOPYALA", _kopyala], ["UI_KUM_CIK", _cik]]:
		var b := Button.new()
		b.text = tr(a[0])
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(a[1])
		h2.add_child(b)
	v.add_child(h2)
	var ip := Label.new()
	ip.text = tr("UI_KUM_IPUCU")
	ip.add_theme_font_size_override("font_size", 13)
	ip.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	v.add_child(ip)
	_tablo = Label.new()
	_tablo.add_theme_font_size_override("font_size", 13)
	_tablo.add_theme_font_override("font", _es_aralik())
	v.add_child(_tablo)
	_secim_goster()


func _es_aralik() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "Menlo", "monospace"])
	return f


func _satir(ad: String, secenekler: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var grup := ButtonGroup.new()
	for s: Array in secenekler:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grup
		b.text = tr(s[1]) if String(s[1]).begins_with("UI_") else String(s[1])
		b.focus_mode = Control.FOCUS_NONE
		var deger = s[0]
		b.pressed.connect(func(): _ayar(ad, deger))
		b.set_meta("deger", deger)
		h.add_child(b)
	_dugmeler[ad] = h
	return h


func _secim_goster() -> void:
	for ad: String in ["kip", "sayi", "kamera"]:
		var h: HBoxContainer = _dugmeler.get(ad)
		if h == null:
			continue
		for b in h.get_children():
			(b as Button).set_pressed_no_signal(b.get_meta("deger") == get(ad))


func _ayar(ad: String, deger) -> void:
	if _olcum or _kuruluyor:
		_secim_goster()
		return
	set(ad, deger)
	match ad:
		"kip", "sayi", "dis_hat":
			_kur()
		"kamera":
			_kamera_yerlestir()
		"golge":
			_golge_uygula()
		"yuru":
			if not yuru:
				for k: Array in _kisiler:
					if is_instance_valid(k[0]):
						(k[0] as Node3D).position = k[1]
	_kareler.clear()


func _durum_yaz(s: String) -> void:
	if _durum:
		_durum.text = s


func _tablo_yaz() -> void:
	if _tablo:
		_tablo.text = _metin()


func _kopyala() -> void:
	var s := _sonuc_metin if _sonuc_metin != "" else (_makine() + "\n" + (_bilgi.text if _bilgi else ""))
	DisplayServer.clipboard_set(s)
	_durum_yaz(tr("UI_KUM_KOPYALANDI"))


func _cik() -> void:
	if _olcum:
		_iptal = true
		return
	GameState.change_scene("res://scenes/main.tscn")


# --- Otomatik test --------------------------------------------------------------------------------------------------

func _otomatik() -> void:
	var ok := true
	var notlar: Array = []
	for k: String in KIPLER:
		for n: int in [250, 1000]:
			kip = k
			sayi = n
			kamera = "rts"
			await _kur()
			if not is_inside_tree():
				return
			await _bekle(0.6)
			var say := _sayi_denetle()
			var nan := _nan_var()
			var o := _olc()
			print("KUMOLCUM kip=%s n=%d sayilan=%d cizim=%d ucgen=%d kurulum_ms=%.0f islem_ms=%.2f dugum=%d nan=%s" % [k, n, say,
				o["cizim"], o["ucgen"], _kurulum_ms, o["islem"], o["dugum"], nan])
			if say != n or nan:
				ok = false
				notlar.append("%s/%d sayi=%d nan=%s" % [k, n, say, nan])
			# Kare ve kamera başına ölçüm (xvfb'de çizim sayaçları dolu): kare=KLASÖR verilirse
			if n == 1000 and _arg("kare") != "":
				for c: String in KAMERALAR:
					kamera = c
					_kamera_yerlestir()
					await _bekle(0.8)
					var oc := _olc()
					print("KUMKAMERA kip=%s n=%d kamera=%s cizim=%d ucgen=%d dugum=%d" % [k, n, c, oc["cizim"], oc["ucgen"], oc["dugum"]])
					await _kare("%s_%d_%s" % [k, n, c])
	kamera = "goz"
	_kamera_yerlestir()
	await _bekle(0.3)
	print("AUTOTEST %s chapter=kum_olcum %s" % ["PASS" if ok else "FAIL", " ".join(notlar)])
	get_tree().quit(0 if ok else 1)


func _sayi_denetle() -> int:
	match kip:
		"tam":
			var c := 0
			for k: Array in _kisiler:
				if is_instance_valid(k[0]) and (k[0] as Node3D).is_inside_tree():
					c += 1
			return c
		"donuk":
			var c := 0
			for mi: MultiMeshInstance3D in _mmis:
				if mi.has_meta("crowd_spec"):
					c += mi.multimesh.instance_count
			return c
		"poz":
			return _poz.size() if _poz else 0
		"kosu":
			var c := 0
			for tur: Dictionary in _kosu:
				for mm: MultiMesh in tur["mm"]:
					c += mm.visible_instance_count
			return c
	return -1


func _nan_var() -> bool:
	for k: Array in _kisiler:
		var n: Node3D = k[0]
		if is_instance_valid(n) and not n.global_transform.origin.is_finite():
			return true
	for tur: Dictionary in _kosu:
		for mm: MultiMesh in tur["mm"]:
			for i in mini(mm.visible_instance_count, 8):
				if not mm.get_instance_transform(i).origin.is_finite():
					return true
	return false


func _arg(ad: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return ""


func _kare(ad: String) -> void:
	var dir := _arg("kare")
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))


func _hizli() -> void:
	await _kur()
	await _hepsini_olc()
	var f := FileAccess.open("user://kum_olcum.txt", FileAccess.READ)
	var satir := f.get_as_text().split("\n").size() if f else 0
	print("KUMHEPSI satir=%d sonuc=%d" % [satir, _sonuc.size()])
	get_tree().quit(0 if _sonuc.size() == KIPLER.size() * KAMERALAR.size() else 1)
