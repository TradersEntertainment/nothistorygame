class_name MiniGameCauldron
extends MiniGame
## Kadri'nin kazanı (Asci 44: baştan). Eski oyun düz çizilmiş dört oluktu; şimdi ordugâhtaki GERÇEK kazanın başında geçer: kamera
## kazanın üstüne süzülür, Kadri karşıda kepçeyle durur, iki çırak malzemeleri havadan atar. Malzeme çorbaya değdiği anda
## doğru tuşa (1-4) basarsan kürekle içeri alırsın; kaçan malzeme kazanın kenarından seker, yere düşer. Ritim mutfağın
## kendi sesidir (satır, kazan, davul); ölçü sonlarında BOŞLUK basılı tutulup kazan karıştırılır. Seri uzadıkça ocak coşar.
## Puan yine başarı yüzdesi (0-100): tam zamanında 100, yakın 60, kaçan 0. 80 ve üstü kazanır.
## Önce tarif seçilir: üç tarif (Çırak, Kalfa, Aşçıbaşı) ya da Kadri'yle düello (onun puanını geçmek gerekir).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Vfx := preload("res://scripts/level/vfx.gd")
const SU := preload("res://scripts/ui/kazan_su.gdshader")

## Tarifler: oluklardaki malzemeler (MiniGame.ingredient türleri), vuruş/dk, malzeme sayısı, uçuş süresi, yarım vuruş ve çift olasılığı
const RECIPES := [
	{"name": "MG_CAUL_R0", "desc": "MG_CAUL_R0_D", "lanes": [0, 1, 4, 3], "bpm": 92.0, "count": 24, "ucus": 1.45, "yarim": 0.0, "double": 0.0, "stars": 1, "su": Color("c8903a")},
	{"name": "MG_CAUL_R1", "desc": "MG_CAUL_R1_D", "lanes": [4, 1, 2, 3], "bpm": 108.0, "count": 34, "ucus": 1.25, "yarim": 0.14, "double": 0.08, "stars": 2, "su": Color("d6b878")},
	{"name": "MG_CAUL_R2", "desc": "MG_CAUL_R2_D", "lanes": [2, 1, 5, 3], "bpm": 126.0, "count": 44, "ucus": 1.05, "yarim": 0.24, "double": 0.16, "stars": 3, "su": Color("a8542a")},
	{"name": "MG_CAUL_R3", "desc": "MG_CAUL_R3_D", "lanes": [0, 2, 5, 3], "bpm": 116.0, "count": 36, "ucus": 1.15, "yarim": 0.18, "double": 0.12, "stars": 2, "su": Color("b87434")},
]
const ING_NAMES := ["MG_CAUL_L0", "MG_CAUL_L1", "MG_CAUL_L2", "MG_CAUL_L3", "MG_CAUL_L4", "MG_CAUL_L5"]
const ING_COLORS := [Color("e8c078"), Color("c878b8"), Color("d86a50"), Color("d8902a"), Color("f4f0e4"), Color("8a7a68")]
const PERFECT := 0.09
const GOOD := 0.18
const KARIS := 4                 # karıştırma notasının oluğu (BOŞLUK)
const AGIZ := 1.45               # kazan ağzının yerden yüksekliği (Mutfak.kazan: çap 1,42, ayak 0,4)
const SU_Y := 1.315
const YER := [Vector2(-0.4, 0.02), Vector2(-0.135, 0.2), Vector2(0.135, 0.2), Vector2(0.4, 0.02)]      # düşme noktaları (sağ, kameraya)

var duel := false
var kadri_score := 0
var _recipe: Dictionary = RECIPES[0]
var _state := "pick"     # pick, count, play, tadim, result
var _notes: Array = []   # [{lane, t, sure, hit, score, n: Node3D, a, b}]
var _now := -3.0
var _vurus := 0.6        # bir vuruşun süresi
var _son_vurus := -99
var _points := 0.0
var _judged := 0
var _combo := 0
var _best_combo := 0
var _tam := 0
var _miss_run := 0
var _flash: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _renk: Array[Color] = [C_GOLD, C_GOLD, C_GOLD, C_GOLD, C_GOLD]
var _result_t := 0.0
var _k_hits := 0.0       # düelloda Kadri'nin biriken puanı
var _cards: Array[Rect2] = []
var _hover := -1
var _rng := RandomNumberGenerator.new()
var _eski_rekor := 0
var _karisan: Dictionary = {}      # basılı tutulan karıştırma notası

# Dünya
var merkez := Vector3.INF         # kazanın yerdeki ortası (boşsa "mg:cauldron" etkileşim noktasından)
var _kok: Node3D
var _cam: Camera3D
var _cam0 := Transform3D.IDENTITY
var _cam1 := Transform3D.IDENTITY
var _cam_fov0 := 70.0
var _cam_t := 0.0
var _eski_cam: Camera3D
var _gizli: Array = []
var _hud_gizli: Array = []
var _kadri: Person
var _cirak: Array[Person] = []
var _askerler: Array = []         # aşı bekleyenler
var _kurek: Node3D
var _kurek_h := Vector3.ZERO
var _kurek_sure := 0.0
var _su: ShaderMaterial
var _buhar: CPUParticles3D
var _ates: Node3D
var _ates_isik: OmniLight3D
var _damla: Array[CPUParticles3D] = []
var _halka: Array = []            # [{n, t}]
var _ag: Dictionary = {}          # malzeme türü → Mesh
var _dusen: Array = []            # yere sekenler [{n, v, t}]
var _isi := 0.0
var _don := 0.0
var _zaman := 0.0
var _tekme := 0.0
var _ucan: Array = []             # oluğun üstünde yükselen kısa yazılar [{s, c, i, t}]
var _konusma_t := 0.0
var _balon: PanelContainer
var _balon_y: Label


func _init() -> void:
	host_speaker = "SPK_KADRI"
	sahnede = true


func setup() -> void:
	_rng.randomize()
	area.draw.connect(_draw_area)
	area.gui_input.connect(_on_input)
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	_eski_rekor = int(GameState.stats.get("cauldron_best", 0))
	_balon_kur()
	_sahne_kur()
	for l: Label in [_status]:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 6)
	say("MG_CAUL_K_PICK")
	keys([["1", "MG_CAUL_R0"], ["2", "MG_CAUL_R1"], ["3", "MG_CAUL_R2"], ["4", "MG_CAUL_R3"]])
	status("")


# ---------------------------------------------------------------- dünya

## Yerel (sağ, yukarı, kameraya) → dünya
func _d(x: float, y: float, z: float) -> Vector3:
	return _kok.global_transform * Vector3(x, y, z)


func _sahne_kur() -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var ev: Node = pl.get_parent() if pl else get_tree().current_scene
	if merkez == Vector3.INF:
		for b in get_tree().get_nodes_in_group("interact_govde"):
			if str(b.get_meta("interact_id", "")) == "mg:cauldron" and (b as Node3D).is_visible_in_tree():
				merkez = (b as Node3D).global_position
		if merkez == Vector3.INF:
			merkez = pl.global_position + pl.global_basis * Vector3(0, 0, -1.6) if pl else Vector3.ZERO
		merkez.y = floorf(merkez.y * 2.0) * 0.5 if merkez.y > 1.0 else 0.0
	_kok = Node3D.new()
	_kok.name = "KazanOyunu"
	ev.add_child(_kok)
	_kok.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(16.0)), merkez)
	_eski_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = _eski_cam.far if _eski_cam else 400.0
	_kok.add_child(_cam)
	_cam1 = Transform3D(Basis.IDENTITY, _d(0, 2.74, 2.62)).looking_at(_d(0, 1.33, -0.42), Vector3.UP)
	_cam0 = _eski_cam.global_transform if _eski_cam else _cam1
	_cam_fov0 = _eski_cam.fov if _eski_cam else 50.0
	_cam.global_transform = _cam0
	_cam.fov = _cam_fov0
	_cam.current = true
	if pl:
		_gizle(pl)
	var hud := get_tree().get_first_node_in_group("hud") as Node
	_hud_sus(hud)
	# Kadri: sahnedeki asıl Kadri işini bırakıp kazanın arkasına geçer (kopyası; asıl kişinin durumu bozulmasın)
	for k in ev.find_children("*", "Node3D", true, false):
		if k is Person and str((k as Person).face_id) == "kadri" and (k as Node3D).is_visible_in_tree():
			_gizle(k)
	_kadri = Person.new({"face": "kadri", "coat": Color("f3efe4"), "pants": Color("6a5a48"), "hat": "cook", "mustache": true, "hair": Color("2a1e14"),
		"apron": Color("e8e2d4"), "skin": Color("d9a07a")})
	_kadri.position = Vector3(0.1, 0.62, -1.1)
	_kadri.scale = Vector3(1.12, 1.0, 1.12)
	_kok.add_child(_kadri)
	_kadri.give_tool("ladle")
	# Ayağının altında kalas basamak (kazanın ağzı göğsüne geliyordu)
	var bas: Array = []
	for i in 4:
		bas.append([Vector3(1.1, 0.06, 0.2), Vector3(0.1, 0.59, -1.42 + i * 0.215), Color("8a6844"), Vector3(0, (i % 2) * 1.6 - 0.8, 0)])
	for x: float in [-0.34, 0.54]:
		for z: float in [-1.42, -0.82]:
			bas.append([Vector3(0.12, 0.56, 0.12), Vector3(x, 0.28, z), Color("6f5236"), Vector3.ZERO])
		bas.append([Vector3(0.05, 0.1, 0.62), Vector3(x, 0.26, -1.12), Color("7a5c3c"), Vector3.ZERO])
	Mutfak.kalaslar(_kok, bas)
	# Çıraklar: iki yanda, önlerinde sepetleri
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var c := Person.new({"coat": Color("9a8a6a") if i == 0 else Color("6a7a8a"), "pants": Color("5a4a38"), "hat": "none", "mustache": i == 1, "n": 40 + i})
		c.set_meta("gderi_tip", "osm_isci" if i == 0 else "osm_esnaf")
		c.position = Vector3(s * 1.62, 0, -0.42)
		_kok.add_child(c)
		c.rotation.y = -s * PI * 0.5 + s * 0.35
		_cirak.append(c)
	# Bekleyen aç askerler (Kadri: "Bin yeniçeri bekliyor")
	for i in 4:
		var a := Soldier.new([Color("b3262d"), Color("2f5fa8"), Color("8a6a4a"), Color("3a6b3a")][i], "stand", ["bork", "bork", "azap", "turban"][i])
		a.position = Vector3([-1.9, -0.85, 1.15, 2.15][i], 0, [-3.3, -3.75, -3.6, -3.1][i])
		_kok.add_child(a)
		a.rotation.y = [0.45, 0.2, -0.25, -0.5][i]
		if a.get("rig") != null:
			a.rig.activity = ["sohbet_dinle", "sohbet_el", "sohbet_dinle", "sohbet_iki_el"][i]
		_askerler.append(a)
	# Çorba yüzeyi, buhar, ocak
	var dm := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.57
	pm.bottom_radius = 0.57
	pm.height = 0.004
	pm.radial_segments = 40
	pm.rings = 1
	dm.mesh = pm
	_su = ShaderMaterial.new()
	_su.shader = SU
	_su.set_shader_parameter("renk", Color("c8903a"))
	dm.material_override = _su
	dm.position.y = SU_Y
	_kok.add_child(dm)
	_buhar = Vfx.steam(_kok, Vector3(0, SU_Y + 0.1, -0.1))
	_buhar.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_buhar.emission_sphere_radius = 0.34
	_buhar.color_ramp = null
	_buhar.color = Color(1, 1, 1, 0.16)
	_ates = Node3D.new()
	_kok.add_child(_ates)
	for i in 7:
		var a := TAU * i / 7.0
		Flame.tongue(_ates, Vector3(cos(a) * 0.72, 0.03, sin(a) * 0.72), 0.34, 0.62, 1.3)
	_ates.scale = Vector3(1, 0.05, 1)
	_ates_isik = OmniLight3D.new()
	_ates_isik.light_color = Color("ff9a48")
	_ates_isik.omni_range = 4.5
	_ates_isik.light_energy = 0.0
	_ates_isik.position = Vector3(0, 0.5, 0.9)
	_kok.add_child(_ates_isik)
	for i in 5:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 16
		p.lifetime = 0.55
		var dms := SphereMesh.new()
		dms.radius = 0.016
		dms.height = 0.04
		dms.radial_segments = 6
		dms.rings = 3
		p.mesh = dms
		p.direction = Vector3.UP
		p.spread = 38.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 2.3
		p.gravity = Vector3(0, -7.5, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.5
		var y: Vector2 = YER[i] if i < 4 else Vector2.ZERO
		p.position = Vector3(y.x, SU_Y + 0.02, y.y)
		_kok.add_child(p)
		_damla.append(p)
	# Kürek: sapı oyuncunun elinde (kadrajın altından çıkar), ağzı çorbanın üstünde
	_kurek = Node3D.new()
	_kok.add_child(_kurek)
	if Mutfak.esya(_kurek, "esya/el/esya_karistirma_kuregi", Vector3.ZERO, Vector3(0.12, 3.3, 0.034), 90.0, {"ana": "-y"}) == null:
		Props.cyl(_kurek, 0.022, 2.3, Vector3(0, 1.15, 0), Color("8a6440"))
	_kurek_h = Vector3(0.05, SU_Y + 0.28, 0.36)
	_kurek_yer(_kurek_h)


## Bölümün göstergeleri (hedef, küçük harita, çanta) oyun bitene dek görünmez; seçim ve altyazı kutusuna dokunulmaz
func _hud_sus(hud: Node) -> void:
	if hud == null:
		return
	for c in hud.get_children():
		if c is CanvasItem and c != self and (c as CanvasItem).visible and not c in [hud.get("_choice_box"), hud.get("_sub_box")]:
			(c as CanvasItem).visible = false
			if not c in _hud_gizli:
				_hud_gizli.append(c)


func _gizle(n: Node3D) -> void:
	if n.visible:
		n.visible = false
		_gizli.append(n)


func _kurek_yer(uc: Vector3) -> void:
	var sap := Vector3(0.02 - uc.x * 0.4, 0.45, 0.93).normalized()
	var x := sap.cross(Vector3.UP).normalized()
	_kurek.transform = Transform3D(Basis(x, sap, x.cross(sap)), uc)


func _sahne_topla() -> void:
	if _cam and is_instance_valid(_eski_cam):
		_eski_cam.current = true
	for n in _gizli:
		if is_instance_valid(n):
			n.visible = true
	for n in _hud_gizli:
		if is_instance_valid(n):
			n.visible = true
	_gizli.clear()
	_hud_gizli.clear()
	if is_instance_valid(_kok):
		_kok.queue_free()
	_kok = null


func _exit_tree() -> void:
	_sahne_topla()


## Malzemenin havada uçan ağı (elde avuç avuç, iri okunur; kazanın içine düşer)
func _malzeme_ag(kind: int) -> Mesh:
	if _ag.has(kind):
		return _ag[kind]
	var b := Mutfak.Boya.new()
	var tasiyici := Node3D.new()
	var r := RandomNumberGenerator.new()
	r.seed = 90 + kind
	match kind:
		1:
			Mutfak.sogan(b, Vector3(0, -0.09, 0), 0.3, 1.9)
		2:      # kemikli et
			b.torna(Transform3D(Basis.from_euler(Vector3(0, 0, 1.2)), Vector3(0.0, -0.04, 0)), [Vector2(0.0, -0.12), Vector2(0.05, -0.1), Vector2(0.085, -0.04), Vector2(0.09, 0.02), Vector2(0.07, 0.08), Vector2(0.035, 0.11), Vector2(0.018, 0.12)],
				func(t: float, a: float, g: float) -> Color: return Color("7a3024").lerp(Color("cfae94"), clampf(smoothstep(0.62, 0.72, sin(a * 3.0 + t * 5.0) * 0.5 + 0.5 + g * 0.3) * 0.8, 0.0, 1.0)), 18, 0.12)
			b.torna(Transform3D(Basis.from_euler(Vector3(0, 0, 1.2)), Vector3(0.0, -0.04, 0)), [Vector2(0.016, 0.1), Vector2(0.015, 0.17), Vector2(0.028, 0.19), Vector2(0.024, 0.215), Vector2(0.0, 0.22)],
				func(_t: float, _a: float, g: float) -> Color: return Color("e6dcc4").darkened(0.12 + g * 0.1), 10, 0.05)
		_:
			# Avuç dolusu tane: nohut, pirinç, karabiber; baharat kırmızımsı kahve toz topağı
			var adet: int = {0: 20, 4: 46, 5: 38, 3: 26}[kind]
			var bb: float = {0: 0.03, 4: 0.016, 5: 0.018, 3: 0.026}[kind]
			for i in adet:
				var u := Vector3(r.randfn(0, 1), r.randfn(0, 0.8), r.randfn(0, 1)).limit_length(1.7) * 0.056
				var ck: Color = {0: Color("d9ae62"), 4: Color("efe9d8"), 5: Color("3a3028"), 3: Color("a85a22")}[kind]
				ck = ck.darkened(r.randf() * 0.22)
				var uz := 2.0 if kind == 4 else 1.0
				b.torna(Transform3D(Basis.from_euler(Vector3(r.randf() * 3.0, r.randf() * 3.0, r.randf() * 3.0)), u), [Vector2(0, -bb * uz), Vector2(bb * 0.8, -bb * 0.5 * uz), Vector2(bb * 0.8, bb * 0.5 * uz), Vector2(0, bb * uz)],
					func(_t: float, _a: float, g: float) -> Color: return ck.lightened(maxf(g, 0.0) * 0.2), 6)
	var mi := b.kur(tasiyici, "Malzeme")
	_ag[kind] = mi.mesh
	tasiyici.free()
	return _ag[kind]


func _at(n: Dictionary) -> void:
	var lane: int = n["lane"]
	var kind: int = _recipe["lanes"][lane]
	var mi := MeshInstance3D.new()
	mi.mesh = _malzeme_ag(kind)
	mi.material_override = Mutfak.Boya.erzak_mat()
	mi.set_meta("no_bake", true)
	_kok.add_child(mi)
	n["n"] = mi
	var s := -1.0 if lane < 2 else 1.0
	n["a"] = Vector3(s * 1.28, 1.42, -0.2)
	n["b"] = Vector3(YER[lane].x, SU_Y, YER[lane].y)
	n["ek"] = Vector3(_rng.randf_range(-5, 5), _rng.randf_range(-4, 4), s * _rng.randf_range(3, 7))
	mi.position = n["a"]


# ---------------------------------------------------------------- beste ve kurallar

## Malzemeler vuruş ızgarasına oturur; dört ölçüde bir kazan karıştırılır
func _beste() -> void:
	_vurus = 60.0 / float(_recipe["bpm"])
	var hedef := int(_recipe["count"])
	var b := 0
	var son := _rng.randi() % 4
	while _notes.size() < hedef:
		if b % 16 == 12:
			_notes.append({"lane": KARIS, "t": b * _vurus, "sure": _vurus * 2.6, "hit": false})
			b += 4
			continue
		if _rng.randf() < [1.0, 0.74, 0.96, 0.74][b % 4]:
			son = _oluk(son)
			_notes.append({"lane": son, "t": b * _vurus, "sure": 0.0, "hit": false})
			if _rng.randf() < float(_recipe["double"]) and _notes.size() < hedef:
				_notes.append({"lane": (son + 1 + _rng.randi() % 3) % 4, "t": b * _vurus, "sure": 0.0, "hit": false})
		if b % 16 < 11 and _rng.randf() < float(_recipe["yarim"]) and _notes.size() < hedef:
			son = _oluk(son)
			_notes.append({"lane": son, "t": (b + 0.5) * _vurus, "sure": 0.0, "hit": false})
		b += 1


## Yan yana yürüyen, arada sıçrayan ezgi (aynı oluk üst üste en çok iki kez gelir)
func _oluk(son: int) -> int:
	if _rng.randf() < 0.55:
		var y := son + (1 if _rng.randf() < 0.5 else -1)
		return y if y >= 0 and y < 4 else son + signi(son - y)
	return _rng.randi() % 4


func _on_input(e: InputEvent) -> void:
	if _state != "pick":
		return
	if e is InputEventMouseMotion:
		_hover = -1
		for i in _cards.size():
			if _cards[i].has_point(e.position):
				_hover = i
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _cards.size():
			if _cards[i].has_point(e.position):
				_start(i)
				return


func _start(i: int) -> void:
	_recipe = RECIPES[i]
	duel = i == 3
	_beste()
	for n in 4:
		_renk[n] = ING_COLORS[int(_recipe["lanes"][n])]
	_su.set_shader_parameter("renk", _recipe["su"])
	for p in _damla:
		(p.mesh as SphereMesh).material = Props.mat((_recipe["su"] as Color).lightened(0.15), 0.0, false, "", false)
	_now = -4.0 * _vurus - 0.6
	_son_vurus = -5
	_state = "count"
	say("MG_CAUL_K_START_%d" % i)
	var kl: Array = []
	for n in 4:
		kl.append([str(n + 1), ING_NAMES[int(_recipe["lanes"][n])]])
	kl.append(["Space", "MG_CAUL_STIR"])
	keys(kl)
	Audio.sfx("ui_confirm", -6.0)


func _process(delta: float) -> void:
	if _kok == null:
		return
	area.queue_redraw()
	_dunya(delta)
	_hud_sus(get_tree().get_first_node_in_group("hud"))
	if _state == "pick":
		for i in 4:
			if Input.is_action_just_pressed("choice_%d" % (i + 1)):
				_start(i)
				return
		return
	if _state == "tadim":
		_result_t += delta
		if _result_t > 1.5:
			_sonuc()
		return
	if _state == "result":
		_result_t += delta
		if _result_t > 12.0 or (_result_t > 0.7 and Input.is_action_just_pressed("advance")):
			_state = "bitti"
			var score := int(round(_points))
			_sahne_topla()
			finish(score, score > kadri_score if duel else score >= 80)
		return
	if _state == "bitti":
		return
	_now += delta
	_tempo()
	for i in 5:
		_flash[i] = maxf(0.0, _flash[i] - delta * 3.5)
	if _state == "count" and _now >= -0.2:
		_state = "play"
		big("MG_CAUL_GO", C_ACCENT)
	for i in 4:
		if Input.is_action_just_pressed("choice_%d" % (i + 1)):
			_press(i)
	if Input.is_action_just_pressed("jump"):
		_karistir_bas()
	_karistir(delta)
	for n in _notes:
		if n["hit"]:
			continue
		var t := float(n["t"])
		if n["lane"] != KARIS and not n.has("n") and _now >= t - float(_recipe["ucus"]):
			_at(n)
		if _now - t > GOOD:
			n["hit"] = true
			n["score"] = 0.0
			_judge(false)
			if n.has("n"):
				_sek(n)
	if _judged >= _notes.size():
		_state = "tadim"
		_result_t = 0.0
		keys([])
		if _kadri:
			_kadri.emote("sniff")


## Mutfağın davulu: satır, kazan kenarı, davul (var olan sesler)
func _tempo() -> void:
	var v := int(floor(_now / _vurus))
	if v == _son_vurus:
		return
	_son_vurus = v
	if v < 0:
		if v >= -4:
			Audio.sfx("pick_tap", -8.0, 1.25 if v == -4 else 1.0)
		return
	if v % 4 == 0:
		Audio.sfx("drum_boom", -19.0, 1.5)
	else:
		Audio.sfx("chop", -17.0, 1.0 + 0.06 * (v % 2))
	if _combo >= 8 and v % 2 == 1:
		Audio.sfx("pick_tap", -17.0, 1.5)
	_tekme = maxf(_tekme, 0.25)


func _status_line() -> void:
	pass


func _current() -> int:
	var s := 0.0
	for n in _notes:
		s += float(n.get("score", 0.0))
	return int(round(s / maxf(1.0, float(_notes.size()))))


func _kadri_now() -> int:
	return int(round(_k_hits / maxf(1.0, float(_notes.size()))))


func _judge(hit: bool) -> void:
	_judged += 1
	if duel:
		# Kadri de aynı malzemeyi pişirir: çoğunlukla tam, bazen yakın, nadiren kaçırır
		var r := _rng.randf()
		_k_hits += 100.0 if r < 0.66 else (60.0 if r < 0.9 else 0.0)
	if hit:
		_combo += 1
		_miss_run = 0
		_best_combo = maxi(_best_combo, _combo)
		if _combo in [8, 16, 24, 32]:
			say("MG_CAUL_K_COMBO_%d" % (1 + _rng.randi() % 3))
			big(tr("MG_CAUL_COMBO") % _combo, C_ACCENT)
			Audio.sfx("heave_shout", -14.0, 1.1)
			_tekme = 1.0
			if _kadri:
				_kadri.emote("nod")
			for a in _askerler:
				if a.has_method("emote"):
					a.emote("cheer")
	else:
		_combo = 0
		_miss_run += 1
		if _miss_run == 3:
			say("MG_CAUL_K_MISS_%d" % (1 + _rng.randi() % 3))
			big("MG_CAUL_MISS", C_RED)
			if _kadri:
				_kadri.emote("facepalm")


func _press(lane: int) -> void:
	_flash[lane] = 1.0
	_kurek_h = Vector3(YER[lane].x, SU_Y - 0.03, YER[lane].y)
	_kurek_sure = 0.16
	var best: Dictionary = {}
	var bd := 99.0
	for n in _notes:
		if n["hit"] or int(n["lane"]) != lane:
			continue
		var d := absf(float(n["t"]) - _now)
		if d < bd:
			bd = d
			best = n
	if best.is_empty() or bd > GOOD:
		# Boşa sallanan kürek seriyi bozar (bütün tuşlara birden basmak kazandırmasın)
		if _state == "play":
			_ucan.append({"s": tr("MG_CAUL_WRONG"), "c": Color("ff7a5a"), "i": lane, "t": 0.0})
			_combo = 0
			Audio.sfx("land_pot", -20.0, 1.4)
		return
	best["hit"] = true
	best["score"] = 100.0 if bd <= PERFECT else 60.0
	if bd <= PERFECT:
		_tam += 1
	_judge(true)
	if best.has("n"):
		(best["n"] as Node3D).queue_free()
	_vurdu(lane, bd <= PERFECT)


func _vurdu(lane: int, tam: bool) -> void:
	_damla[lane].amount = 22 if tam else 12
	_damla[lane].restart()
	_damla[lane].emitting = true
	_halkala(YER[lane] if lane < 4 else Vector2.ZERO)
	_ucan.append({"s": tr("MG_CAUL_PERFECT" if tam else "MG_CAUL_GOOD"), "c": C_GOLD if tam else C_CREAM, "i": lane, "t": 0.0})
	Audio.sfx("splash", -17.0 if tam else -21.0, 1.5 + lane * 0.12)
	Audio.sfx("ui_select", -13.0, 1.0 + lane * 0.12)
	_tekme = maxf(_tekme, 0.7 if tam else 0.4)


func _halkala(y: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.075
	tm.outer_radius = 0.09
	tm.rings = 20
	tm.ring_segments = 5
	mi.mesh = tm
	mi.material_override = Props.mat((_recipe["su"] as Color).lightened(0.45), 0.0, false, "", false)
	mi.position = Vector3(y.x, SU_Y + 0.004, y.y)
	_kok.add_child(mi)
	_halka.append({"n": mi, "t": 0.0})


## Kaçan malzeme kazanın kenarından seker, yere düşer
func _sek(n: Dictionary) -> void:
	var s := signf(YER[int(n["lane"])].x)
	_dusen.append({"n": n["n"], "v": Vector3(s * 0.7 + _rng.randf_range(-0.3, 0.3), 2.3, 1.7), "t": 0.0, "e": n["ek"]})
	Audio.sfx("land_pot", -13.0, 1.25)
	_ucan.append({"s": tr("MG_CAUL_MISS"), "c": Color("ff7a5a"), "i": n["lane"], "t": 0.0})


# ---------------------------------------------------------------- karıştırma

func _karistir_bas() -> void:
	for n in _notes:
		if not n["hit"] and int(n["lane"]) == KARIS and absf(float(n["t"]) - _now) <= GOOD:
			n["hit"] = true
			n["bas"] = 100.0 if absf(float(n["t"]) - _now) <= PERFECT else 80.0
			_karisan = n
			_flash[KARIS] = 1.0
			Audio.sfx("tea_stir", -10.0, 0.7)
			return


func _karistir(delta: float) -> void:
	if _karisan.is_empty():
		return
	var gecen := _now - float(_karisan["t"])
	var sure: float = _karisan["sure"]
	_don += delta * 3.4
	var a := gecen * TAU / (_vurus * 2.0)
	_kurek_h = Vector3(sin(a) * 0.3, SU_Y - 0.05, cos(a) * 0.24 + 0.05)
	_kurek_sure = 0.12
	if Input.is_action_pressed("jump") and gecen < sure:
		return
	var pay := clampf(gecen / sure, 0.0, 1.0)
	_karisan["score"] = float(_karisan["bas"]) * (1.0 if pay > 0.88 else pay)
	_karisan = {}
	if pay > 0.88:
		_tam += 1
	_judge(pay > 0.5)
	if pay > 0.5:
		_vurdu(KARIS, pay > 0.88)


# ---------------------------------------------------------------- sonuç

func _sonuc() -> void:
	_state = "result"
	_result_t = 0.0
	_points = float(_current())
	kadri_score = _kadri_now()
	var score := int(round(_points))
	if duel:
		say("MG_CAUL_K_DUEL_WIN" if score > kadri_score else "MG_CAUL_K_DUEL_LOSE")
	else:
		say("MG_CAUL_K_GREAT" if score >= 80 else ("MG_CAUL_K_OK" if score >= 45 else "MG_CAUL_K_BAD"))
	var iyi := score > kadri_score if duel else score >= 80
	if _kadri:
		_kadri.emote("cheer" if iyi and not duel else ("shrug" if score >= 45 else "facepalm"))
	if iyi:
		for a in _askerler:
			if a.has_method("emote"):
				a.emote("cheer")
		Audio.sfx("heave_shout", -8.0)
	keys([["E", "MG_CONTINUE"]])
	Audio.sfx("stamp", -6.0)


# ---------------------------------------------------------------- dünyanın akışı

func _dunya(delta: float) -> void:
	_zaman += delta * (0.6 + _isi * 1.3)
	_isi = lerpf(_isi, clampf(_combo / 14.0, 0.0, 1.0) if _state in ["play", "count"] else 0.35, 1.0 - exp(-delta * 1.8))
	_don += delta * 0.12
	_tekme = maxf(0.0, _tekme - delta * 4.0)
	_cam_t = minf(1.0, _cam_t + delta / 0.9)
	var k := smoothstep(0.0, 1.0, _cam_t)
	var tr3 := _cam0.interpolate_with(_cam1, k)
	tr3.origin += Vector3(sin(_time * 0.5) * 0.012, sin(_time * 0.73) * 0.01, 0) * k
	_cam.global_transform = tr3
	_cam.fov = lerpf(_cam_fov0, 47.0, k) - _tekme * 0.55
	_su.set_shader_parameter("isi", _isi)
	_su.set_shader_parameter("zaman", _zaman)
	_su.set_shader_parameter("don", _don)
	_buhar.speed_scale = 0.6 + _isi * 0.8
	_ates.scale = Vector3(1, 0.05 + _isi * (1.0 + 0.12 * sin(_time * 9.0)), 1)
	_ates.visible = _isi > 0.06
	_ates_isik.light_energy = _isi * (1.5 + 0.25 * sin(_time * 11.0))
	# Kürek
	_kurek_sure -= delta
	var hedef := _kurek_h if _kurek_sure > 0.0 else Vector3(0.05, SU_Y + 0.24 + sin(_time * 1.6) * 0.015, 0.36)
	_kurek_yer(_kurek.position.lerp(hedef, 1.0 - exp(-delta * (34.0 if _kurek_sure > 0.0 else 9.0))))
	# Uçan malzemeler
	var atan := [false, false]
	for n in _notes:
		if int(n["lane"]) == KARIS or n["hit"]:
			continue
		var kalan := float(n["t"]) - _now
		var ucus := float(_recipe["ucus"])
		if kalan < ucus + 0.28 and kalan > ucus - 0.3:
			atan[0 if int(n["lane"]) < 2 else 1] = true
			_cirak_poz(0 if int(n["lane"]) < 2 else 1, "throw_up" if kalan > ucus else "throw_down")
		if n.has("n"):
			var u := 1.0 - kalan / ucus
			var a: Vector3 = n["a"]
			var b: Vector3 = n["b"]
			var p := a.lerp(b, u)
			p.y += 4.0 * 0.72 * u * (1.0 - u) if u < 1.0 else -(u - 1.0) * 0.6
			(n["n"] as Node3D).position = p
			(n["n"] as Node3D).rotation = (n["ek"] as Vector3) * u
	for i in 2:
		if not atan[i]:
			_cirak_poz(i, "sohbet_dinle")
	for d in _dusen:
		d["t"] += delta
		var nd := d["n"] as Node3D
		if not is_instance_valid(nd):
			continue
		var v: Vector3 = d["v"]
		v.y -= 9.0 * delta
		nd.position += v * delta
		nd.rotation += (d["e"] as Vector3) * delta
		if nd.position.y < 0.09 and v.y < 0.0:
			nd.position.y = 0.09
			v = Vector3(v.x * 0.45, -v.y * 0.3, v.z * 0.45)
		d["v"] = v
		if d["t"] > 1.8:
			nd.queue_free()
	_dusen = _dusen.filter(func(d): return d["t"] <= 1.8)
	for h in _halka:
		h["t"] += delta * 2.2
		var hn := h["n"] as Node3D
		hn.scale = Vector3(1.0 + h["t"] * 2.0, maxf(0.05, 1.0 - h["t"]), 1.0 + h["t"] * 2.0)
		if h["t"] >= 1.0:
			hn.queue_free()
	_halka = _halka.filter(func(h): return h["t"] < 1.0)
	for y in _ucan:
		y["t"] += delta * 1.5
	_ucan = _ucan.filter(func(y): return y["t"] < 1.0)
	# Kadri'nin ağzı ve balonu
	_konusma_t -= delta
	if _kadri:
		_kadri.talking = _voice != null and _voice.playing
	_balon.visible = _konusma_t > 0.0 or (_voice != null and _voice.playing) or _state == "result"
	if _balon.visible and _kadri:
		var ek := _cam.unproject_position(_kadri.global_position + Vector3(0, 1.62, 0))
		_balon.position = Vector2(clampf(ek.x + 74.0, 10.0, area.size.x - _balon.size.x - 14.0), clampf(ek.y - _balon.size.y * 0.5, 60.0, area.size.y * 0.5))


func _cirak_poz(i: int, a: String) -> void:
	if i < _cirak.size() and _cirak[i].rig and _cirak[i].rig.activity != a:
		_cirak[i].rig.activity = a


# ---------------------------------------------------------------- yazılar ve çizim

func _balon_kur() -> void:
	_balon = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f4ead2")
	sb.set_corner_radius_all(12)
	sb.border_color = C_FRAME.darkened(0.25)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(11)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 6
	_balon.add_theme_stylebox_override("panel", sb)
	_balon_y = Label.new()
	_balon_y.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balon_y.add_theme_font_size_override("font_size", 18)
	_balon_y.add_theme_color_override("font_color", C_INK)
	_balon_y.custom_minimum_size = Vector2(clampf(area.size.x * 0.21, 200.0, 330.0), 0)
	_balon.add_child(_balon_y)
	_balon.visible = false
	area.add_child(_balon)


func say(text: String) -> void:
	_balon_y.text = tr(text)
	_balon.reset_size()
	_konusma_t = 1.6 + _balon_y.text.length() * 0.055
	Hud._audit(host_speaker, text)
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var vs := hud.voice_stream(text) if hud else null
	if vs:
		if _voice == null:
			_voice = AudioStreamPlayer.new()
			_voice.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
			add_child(_voice)
		_voice.stream = vs
		_voice.pitch_scale = GameState.voice_speed()
		_voice.play()


func _ekran(x: float, y: float, z: float) -> Vector2:
	return _cam.unproject_position(_d(x, y, z))


func _yazi(f: Font, p: Vector2, t: String, boy: int, c: Color, en := -1.0, hiza := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	area.draw_string_outline(f, p, t, hiza, en, boy, maxi(5, boy / 4), Color(0.05, 0.03, 0.02, 0.85 * c.a))
	area.draw_string(f, p, t, hiza, en, boy, c)


## Basık halka (çorbanın yüzeyinde yatar)
func _yatik(c: Vector2, r: float, col: Color, w: float, bas := 0.0, son := TAU) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var a := lerpf(bas, son, i / 40.0) - PI * 0.5
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.52))
	area.draw_polyline(pts, Color(0, 0, 0, col.a * 0.5), w + 3.0, true)
	area.draw_polyline(pts, col, w, true)


func _rozet(c: Vector2, t: String, col: Color, parla := 0.0, en := 38.0) -> void:
	var r := Rect2(c - Vector2(en, 36) * 0.5, Vector2(en, 36))
	area.draw_style_box(_kutu(Color(0.09, 0.06, 0.04, 0.9).lerp(col, parla * 0.7), col, 8), r)
	area.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 26), t, HORIZONTAL_ALIGNMENT_CENTER, en, 21, C_CREAM)


func _kutu(zemin: Color, kenar: Color, yari: int, kal := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = zemin
	sb.border_color = kenar
	sb.set_border_width_all(kal)
	sb.set_corner_radius_all(yari)
	return sb


func _draw_area() -> void:
	if _kok == null or _cam == null:
		return
	var s := area.size
	var f := ThemeDB.fallback_font
	var tf := title_font if title_font else f
	# Üst ve alt kenar karartması: yazılar gökyüzünde de okunsun
	for k: Array in [[0.0, 120.0, 0.6], [s.y, s.y - 130.0, 0.85]]:
		var c0 := Color(0.04, 0.025, 0.015, k[2])
		var c1 := Color(c0, 0.0)
		area.draw_polygon(PackedVector2Array([Vector2(0, k[0]), Vector2(s.x, k[0]), Vector2(s.x, k[1]), Vector2(0, k[1])]), PackedColorArray([c0, c0, c1, c1]))
	if _state == "pick":
		_draw_pick()
		return
	if _state in ["count", "play"]:
		_draw_oluklar(f)
		_draw_puan(f, tf)
	if _state == "count" and _now < 0.0:
		var v := int(ceil(-_now / _vurus))
		if v <= 4:
			var e := fposmod(-_now / _vurus, 1.0)
			_yazi(tf, Vector2(0, s.y * 0.36), str(maxi(v, 1)), int(70 + 44 * e), C_CREAM, s.x)
	if _state == "result":
		_draw_sonuc(f, tf)


func _draw_oluklar(f: Font) -> void:
	var ucus := float(_recipe["ucus"])
	for i in 4:
		var c := _ekran(YER[i].x, SU_Y, YER[i].y)
		var r := absf(_ekran(YER[i].x + 0.105, SU_Y, YER[i].y).x - c.x)
		var col := _renk[i]
		_yatik(c, r, Color(col.lightened(0.25), 0.85 + _flash[i] * 0.15), 3.5 + _flash[i] * 3.0)
		for n in _notes:
			if n["hit"] or int(n["lane"]) != i:
				continue
			var kalan := float(n["t"]) - _now
			if kalan > ucus or kalan < -GOOD:
				continue
			var u := clampf(1.0 - kalan / ucus, 0.0, 1.0)
			var tam := absf(kalan) <= PERFECT
			_yatik(c, r * (1.0 + maxf(kalan, 0.0) / ucus * 2.3), Color(C_GOLD if tam else col, 0.15 + 0.85 * u * u), 2.5 + 2.5 * u)
	# Tuş rozetleri kazanın ağzının önünde
	for i in 4:
		var e := _ekran([-0.52, -0.18, 0.18, 0.52][i], AGIZ - 0.02, [0.62, 0.78, 0.78, 0.62][i])
		area.draw_style_box(_kutu(Color(0.09, 0.06, 0.04, 0.88).lerp(_renk[i], _flash[i] * 0.6), _renk[i], 9), Rect2(e - Vector2(37, 19), Vector2(74, 38)))
		area.draw_string(f, e + Vector2(-34, 8), GameState.key_hint(str(i + 1)), HORIZONTAL_ALIGNMENT_CENTER, 32, 22, C_CREAM)
		ingredient(area, int(_recipe["lanes"][i]), e + Vector2(16, 0), 13.0)
	var karisacak := _notes.any(func(n): return int(n["lane"]) == KARIS and (not n["hit"] or n == _karisan) and float(n["t"]) - _now < _vurus * 3.0)
	for y in _ucan:
		if karisacak:
			break
		var u: float = y["t"]
		var li: int = y["i"]
		var yp := _ekran(YER[li].x if li < 4 else 0.0, SU_Y, YER[li].y if li < 4 else 0.0) + Vector2(-150, -26 - 46.0 * (1.0 - pow(1.0 - u, 2.0)))
		_yazi(title_font if title_font else f, yp, y["s"], 23, Color(y["c"], 1.0 - u * u * u), 300.0)
	# Karıştırma
	for n in _notes:
		if int(n["lane"]) != KARIS:
			continue
		var kalan := float(n["t"]) - _now
		var suren: bool = not _karisan.is_empty() and _karisan["t"] == n["t"]
		if (n["hit"] and not suren) or kalan > _vurus * 3.0:
			continue
		var c := _ekran(0, SU_Y, 0)
		var r := absf(_ekran(0.5, SU_Y, 0).x - c.x)
		if suren:
			_yatik(c, r, Color(C_ACCENT, 0.3), 5.0)
			_yatik(c, r, C_ACCENT, 8.0, 0.0, TAU * clampf(-kalan / float(n["sure"]), 0.02, 1.0))
		else:
			_yatik(c, r, Color(C_ACCENT, 0.6), 4.0)
			_yatik(c, r * (1.0 + maxf(kalan, 0.0) / (_vurus * 3.0) * 0.8), C_ACCENT, 5.0)
		var y := c + Vector2(0, 14)
		_rozet(y, GameState.key_hint("Space") if GameState.key_hint("Space") != "Space" else tr("MG_CAUL_SPACE"), C_ACCENT, 0.7 if suren else 0.25 + 0.25 * sin(_time * 12.0), 104.0)
		_yazi(f, y + Vector2(-150, -28), tr("MG_CAUL_STIR_BIG"), 21, C_CREAM, 300.0)
		break


func _draw_puan(f: Font, tf: Font) -> void:
	var s := area.size
	var en := minf(s.x * 0.34, 460.0)
	var x := (s.x - en) * 0.5
	var puan := _current()
	area.draw_style_box(_kutu(Color(0.06, 0.04, 0.03, 0.72), C_FRAME.darkened(0.2), 10), Rect2(x, 14, en, 24))
	var ilk := clampf(puan / 100.0, 0.0, 1.0)
	if ilk > 0.02:
		area.draw_style_box(_kutu(Color("e07a2a").lerp(C_GOLD, ilk), Color(0, 0, 0, 0), 8, 0), Rect2(x + 3, 17, (en - 6) * ilk, 18))
	var es := x + 3 + (en - 6) * (0.8 if not duel else clampf(_kadri_now() / 100.0, 0.0, 1.0))
	area.draw_line(Vector2(es, 11), Vector2(es, 41), C_CREAM if not duel else C_RED, 3.0)
	_yazi(f, Vector2(es - 40, 58), "80" if not duel else "Kadri %d" % _kadri_now(), 15, C_CREAM if not duel else Color("ffc9b0"), 80.0)
	_yazi(tf, Vector2(x - 96, 38), str(puan), 32, C_GOLD, 86.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var kalan := 0
	for n in _notes:
		kalan += 0 if n["hit"] else 1
	_yazi(f, Vector2(x + en + 14, 33), "%d / %d" % [_notes.size() - kalan, _notes.size()], 17, C_CREAM, 100.0, HORIZONTAL_ALIGNMENT_LEFT)
	if _combo >= 3:
		var b := 34 + mini(_combo, 24)
		_yazi(tf, Vector2(34, s.y * 0.5), "×%d" % _combo, b, C_CREAM.lerp(Color("ff9a30"), _isi), 200.0, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_sonuc(f: Font, tf: Font) -> void:
	var s := area.size
	var k := clampf(_result_t / 0.3, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var en := 420.0
	var boy := 250.0
	var r := Rect2(Vector2(s.x * 0.5 - en * 0.5, s.y - 92.0 - boy * k), Vector2(en, boy))
	var kg := _kutu(Color("efe2c2"), Color("b8904a"), 10, 3)
	kg.shadow_color = Color(0, 0, 0, 0.45)
	kg.shadow_size = 14
	area.draw_style_box(kg, r)
	area.draw_rect(r.grow(-9), Color("b8904a"), false, 1.5)
	var puan := int(round(_points * clampf((_result_t - 0.15) / 0.7, 0.0, 1.0)))
	var iyi := _points > kadri_score if duel else _points >= 80.0
	area.draw_string(tf, r.position + Vector2(0, 44), tr(_recipe["name"]), HORIZONTAL_ALIGNMENT_CENTER, en, 24, C_INK)
	area.draw_string(tf, r.position + Vector2(0, 118), str(puan) if not duel else "%d : %d" % [puan, kadri_score], HORIZONTAL_ALIGNMENT_CENTER, en, 66, Color("a86a12") if iyi else Color("9a3a28"))
	var dolu := 0
	for e: float in [45.0, 80.0, 93.0]:
		dolu += 1 if _points >= e else 0
	for i in 3:
		var a := clampf((_result_t - 0.75 - i * 0.18) / 0.2, 0.0, 1.0)
		var c := r.position + Vector2(en * 0.5 + (i - 1) * 46.0, 152)
		_star(area, c, 15.0, Color("cdb98c"))
		if i < dolu and a > 0.0:
			_star(area, c, 15.0 + 9.0 * (1.0 - a), Color("d8902a"))
	area.draw_string(f, r.position + Vector2(0, 198), tr("MG_CAUL_OZET") % [_tam, _best_combo], HORIZONTAL_ALIGNMENT_CENTER, en, 17, Color("5a3a22"))
	if _points > _eski_rekor and _result_t > 1.2:
		area.draw_string(f, r.position + Vector2(0, 226), tr("MG_CAUL_YENI"), HORIZONTAL_ALIGNMENT_CENTER, en, 18, Color("b8402e"))
	else:
		area.draw_string(f, r.position + Vector2(0, 226), tr("MG_CAUL_BEST") % _eski_rekor, HORIZONTAL_ALIGNMENT_CENTER, en, 15, Color("7a5a3a"))


func _draw_pick() -> void:
	var s := area.size
	var f := ThemeDB.fallback_font
	var tf := title_font if title_font else f
	var gap := 18.0
	var cw := clampf((s.x * 0.86 - gap * 3) / 4.0, 170.0, 300.0)
	var ch := minf(s.y * 0.36, 268.0)
	var x0 := (s.x - cw * 4 - gap * 3) * 0.5
	var ust := s.y - ch - 86.0
	_cards.resize(4)
	_yazi(tf, Vector2(0, ust - 22), tr("MG_CAUL_PICK"), 28, C_CREAM, s.x)
	for i in 4:
		var rc: Dictionary = RECIPES[i]
		var rect := Rect2(Vector2(x0 + i * (cw + gap), ust), Vector2(cw, ch))
		_cards[i] = rect
		if _hover == i:
			rect.position.y -= 8.0
		var kg := _kutu(Color("efe2c2") if i < 3 else Color("f0cfa2"), Color("b8904a") if i < 3 else Color("b8402e"), 8, 3)
		kg.shadow_color = Color(0, 0, 0, 0.4)
		kg.shadow_size = 12 if _hover == i else 7
		area.draw_style_box(kg, rect)
		_rozet(rect.position + Vector2(28, 28), GameState.key_hint(str(i + 1)), C_FRAME, 0.0, 34.0)
		for k in 3:
			_star(area, rect.position + Vector2(cw - 66 + k * 22, 28), 9.0, Color("b8402e") if k < int(rc["stars"]) else Color("d6c39a"))
		var boy := 21
		while boy > 12 and tf.get_string_size(tr(rc["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > cw - 20:
			boy -= 1
		area.draw_string(tf, rect.position + Vector2(10, 78), tr(rc["name"]), HORIZONTAL_ALIGNMENT_CENTER, cw - 20, boy, C_INK)
		for k in 4:
			ingredient(area, int(rc["lanes"][k]), rect.position + Vector2(cw * (0.5 + (k - 1.5) * 0.21), 110), minf(16.0, cw * 0.065))
		area.draw_line(rect.position + Vector2(20, 138), rect.position + Vector2(cw - 20, 138), Color("b8904a"), 1.0)
		var lines := wrap_text(tr(rc["desc"]), f, 15, cw - 28)
		for li in mini(lines.size(), int((ch - 176) / 20.0) + 1):
			area.draw_string(f, rect.position + Vector2(14, 162 + li * 20), lines[li], HORIZONTAL_ALIGNMENT_LEFT, cw - 28, 15, Color("5a3a22"))
		var secs := int(float(rc["count"]) * 60.0 / float(rc["bpm"]) * 1.15)
		area.draw_string(f, Vector2(rect.position.x, rect.end.y - 14), tr("MG_CAUL_CARD_INFO") % [int(rc["count"]), secs], HORIZONTAL_ALIGNMENT_CENTER, cw, 13, Color("7a5a3a"))
