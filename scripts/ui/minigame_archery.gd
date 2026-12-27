class_name MiniGameArchery
extends MiniGame
## Ordugâhta okçuluk talimi, Hasan'la: 8 ok. Eskiden düz çizilmiş bir panoydu; şimdi talim alanının kendisinde, birinci
## şahıs: yay sol elde, kiriş sağ elde. Fare (ya da WASD, kolda sağ çubuk) nişan alır; sol tık ya da Boşluk: basınca yay
## gerilir, bırakınca ok çıkar (kısa basış da olur: yay gerilince kendiliğinden bırakır). Nişan nefesle sallanır, Shift
## basılıyken nefes tutulur (nişangâhın çevresindeki halka biter); uzun gerili tutulan kol yorulur.
## 1-3. oklar rüzgârsız, 4-6. oklarda rüzgâr (flama ve savrulan saman gösterir, ok sürüklenir), 7-8. oklarda hedef sallanır.
## Halkalar 10/8/6/4/2; hedefin tepesindeki elmayı vurmak 10 puan ve Hasan'ın özel repliği.
## Toplam 50 ve üstü kazanır (en fazla 80). Bitince E: devam, 1: hemen bir daha.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Vfx := preload("res://scripts/level/vfx.gd")
const Kavrama := preload("res://scripts/npc/kavrama.gd")

const ARROWS := 8
const FLIGHT := 0.42
const KAZAN := 50
const R := 0.85                  # hedefin puan alanının yarıçapı (m)
const UZAK := 8.0                # atış çizgisinden hedefe (m)
const DURUS_Z := 2.5             # oyuncunun yeri (atış çizgisinin gerisi)
const KIRIS_Y := 3.75            # hedefin asıldığı kirişin yüksekliği
const HEDEF_Y := 1.72
const SAP_Y := 1.12 * R + 0.06   # elmanın ortası (hedefin yerelinde)
const RENK := [Color("d9cdb0"), Color("33455e"), Color("d9cdb0"), Color("8f2f26"), Color("d6a63a")]      # boyalı keten: çivit, kökboya, cehri
const GERME := 0.5

var _aim := Vector2(0.0, -0.4)   # hedef düzleminde, R biriminde (sağ +, yukarı +)
var _arrow := 0                  # atılan ok sayısı
var _score := 0
var _breath := 1.0
var _wind := 0.0                 # R biriminde sürüklenme (sağa +)
var _wind_k := 0.0               # görünen rüzgâr (yumuşar)
var _over := false
var _apple_hit := false
var _puanlar: Array[int] = []
var _tam := 0
var _en_iyi := 0                 # bu oturumda (yeniden denemelerle) en iyi puan
var _eski_rekor := 0
var _bitis_t := 0.0
var _rng := RandomNumberGenerator.new()

# Yay
var _cekis := 0.0
var _geriyor := false
var _birak := false
var _tutma := 0.0                # tam gerili geçen süre
var _ara := 0.6                  # sonraki ok kirişe takılana dek
var _tekme := 0.0
var _yay: Node3D
var _yay_w: Node3D

# Uçan ok
var _flying := false
var _fly_t := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _ruz := Vector3.ZERO
var _rel := Vector2.ZERO
var _ok: MeshInstance3D
var _iz: MeshInstance3D
var _kacan: Array = []           # ıska oklar [{n, v}]

# Dünya
var _pl: Player
var _fov0 := 72.0
var _hasan: Soldier
var _seyirci: Array = []
var _mil: Node3D                 # hedefin asıldığı mil (sarkaç)
var _disk: Node3D
var _elma: Node3D
var _salla := 0.0
var _faz := 0.0
var _it := Vector2.ZERO          # darbeyle salınım (öne arkaya) ve hızı
var _titrek: Array = []          # saplanan oklar [{n, b, t}]
var _saman: CPUParticles3D
var _yaprak: CPUParticles3D
var _flama: MeshInstance3D
var _flama_y := Vector3.ZERO
var _ucan: Array = []            # [{s, c, p, t}]


func _init() -> void:
	host_speaker = "SPK_HASAN"
	sahnede = true


func setup() -> void:
	_rng.randomize()
	_eski_rekor = int(GameState.stats.get("archery_best", 0))
	_balon_kur()
	_sahne_yazi()
	heading(tr("MG_ARC_TITLE"))
	area.draw.connect(_draw_area)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sahne_kur()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_basla()


func _basla() -> void:
	_arrow = 0
	_score = 0
	_puanlar.clear()
	_tam = 0
	_breath = 1.0
	_over = false
	_apple_hit = false
	_elma.visible = true
	_ara = 0.6
	_salla = 0.0
	_aim = Vector2(0.0, -0.4)
	for t: Dictionary in _titrek:
		(t["n"] as Node3D).queue_free()
	_titrek.clear()
	keys([["WASD", "MG_ARC_K_AIM"], ["UI_KEY_SPACE", "MG_ARC_K_SHOOT"], ["Shift", "MG_ARC_K_BREATH"]])
	say("MG_ARC_H_OPEN")
	_new_round()


func _new_round() -> void:
	_wind = 0.0
	if _arrow >= 3:
		_wind = _rng.randf_range(0.32, 0.73) * (1.0 if _rng.randf() < 0.5 else -1.0)
	_refresh()


func _refresh() -> void:
	status(tr("MG_ARC_STATUS") % [mini(_arrow + 1, ARROWS), ARROWS, _score])


# ---------------------------------------------------------------- dünya

func _sahne_kur() -> void:
	_pl = get_tree().get_first_node_in_group("player") as Player
	var ev: Node = _pl.get_parent()
	var alan: Node3D = null
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if str(b.get_meta("interact_id", "")) == "mg:archery" and (b as Node3D).is_visible_in_tree():
			alan = b as Node3D
	_kok = Node3D.new()
	_kok.name = "OkOyunu"
	_on_yayasiz = false
	ev.add_child(_kok)
	if alan:
		var xf := (alan.get_parent() as Node3D).global_transform.orthonormalized()
		xf.origin = alan.global_position - xf.basis * Vector3(2.6, 1.0, 2.6)
		_kok.global_transform = xf
	else:
		_kok.global_transform = Transform3D(Basis(Vector3.UP, _pl.global_rotation.y), _pl.global_position + _pl.global_basis * Vector3(0, 0, -DURUS_Z))
	# Alandaki öbür hedefler ve çizgideki okçu bu atışta yer açar
	if alan:
		for n in alan.get_parent().get_children():
			if n is Node3D and (String(n.get_meta("gm_ad", "")).begins_with("esya_nisan_hedefi") or (n is Person or n is Soldier) and (n as Node3D).global_position.distance_to(_d(0, 0, DURUS_Z)) < 2.4):
				_gizle(n)
	_hud_sus(get_tree().get_first_node_in_group("hud"))
	_pl.global_position = _yere(0.0, DURUS_Z)
	_pl.velocity = Vector3.ZERO
	_fov0 = float(GameState.settings.get("fov", 72.0))
	# Asma çatkı: iki direk, kiriş, payandalar, hedefin ipleri mille birlikte döner
	var hz := DURUS_Z - UZAK
	var y0 := _yere_y(0.0, hz)
	Mutfak.direkler(_kok, [
		[Vector3(-2.15, y0 - 0.4, hz), Vector3(-2.05, y0 + KIRIS_Y + 0.12, hz), 0.085], [Vector3(2.15, y0 - 0.4, hz), Vector3(2.05, y0 + KIRIS_Y + 0.12, hz), 0.085],
		[Vector3(-2.45, y0 + KIRIS_Y, hz), Vector3(2.45, y0 + KIRIS_Y, hz), 0.075],
		[Vector3(-2.08, y0 + KIRIS_Y - 0.8, hz), Vector3(-1.35, y0 + KIRIS_Y - 0.04, hz), 0.045], [Vector3(2.08, y0 + KIRIS_Y - 0.8, hz), Vector3(1.35, y0 + KIRIS_Y - 0.04, hz), 0.045],
		[Vector3(-2.1, y0 + 1.5, hz), Vector3(-2.2, y0 - 0.2, hz - 1.3), 0.05], [Vector3(2.1, y0 + 1.5, hz), Vector3(2.2, y0 - 0.2, hz - 1.3), 0.05],
	], Color("7a5c3c"), 17)
	_mil = Node3D.new()
	_mil.position = Vector3(0, y0 + KIRIS_Y - 0.08, hz)
	_kok.add_child(_mil)
	_disk = Node3D.new()
	_disk.position.y = HEDEF_Y - KIRIS_Y + 0.08
	_mil.add_child(_disk)
	_hedef_ag(_disk)
	var ty := -_disk.position.y
	for sx: float in [-0.52, 0.52]:
		Stage.rope(_disk, Vector3(sx, 0.78 * R, -0.02), Vector3(sx * 0.92, ty, 0), 0.0, 0.016, Color("a08a60"))
	_elma = Node3D.new()
	_disk.add_child(_elma)
	var eb := Mutfak.Boya.new()
	Mutfak.elma(eb, Vector3(0, SAP_Y - 0.065, 0.0), 0.6, 1.75)
	eb.kur(_elma, "Elma")
	# Hasan sağ önde durur, atışları izler; iki yeniçeri soldan seyreder
	_hasan = Soldier.new(Color("b3262d"), "stand", "bork")
	_koy(_hasan, 1.85, 0.7, _d(0, 1.0, hz))
	for i in 3:
		var s := Soldier.new([Color("2f5fa8"), Color("8a6a4a"), Color("3a6b3a")][i], "stand", ["azap", "bork", "turban"][i])
		_koy(s, [-3.5, -4.0, 3.9][i], [-0.9, -2.2, -2.0][i], _d(0, 1.0, [hz + 2.0, hz, hz + 1.0][i]))
		if s.get("rig") != null:
			s.rig.activity = ["sohbet_dinle", "sohbet_el", "sohbet_iki_el"][i]
		_seyirci.append(s)
	# Flama direği ve rüzgârda savrulan saman
	var fx := 2.75
	var fy := _yere_y(fx, hz + 0.6)
	Mutfak.direkler(_kok, [[Vector3(fx, fy - 0.3, hz + 0.6), Vector3(fx, fy + 3.5, hz + 0.6), 0.04]], Color("6a4e34"), 5)
	_flama_y = Vector3(fx, fy + 3.35, hz + 0.6)
	_flama = MeshInstance3D.new()
	_flama.mesh = ImmediateMesh.new()
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("9a2a26")
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.roughness = 1.0
	fm.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_flama.material_override = fm
	_flama.set_meta("no_bake", true)
	_kok.add_child(_flama)
	_yaprak = _tanecik(26, 2.6, Vector3(0.05, 0.004, 0.012), Color("cdb06a"))
	_yaprak.one_shot = false
	_yaprak.explosiveness = 0.0
	_yaprak.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_yaprak.emission_box_extents = Vector3(3.2, 0.8, 2.6)
	_yaprak.gravity = Vector3(0, -0.12, 0)
	_yaprak.position = Vector3(0, y0 + 1.3, hz * 0.45)
	_saman = _tanecik(34, 0.8, Vector3(0.006, 0.05, 0.006), Color("d2b56e"))
	_saman.explosiveness = 0.95
	_saman.direction = Vector3(0, 0.3, 1)
	_saman.spread = 48.0
	_saman.initial_velocity_min = 0.8
	_saman.initial_velocity_max = 2.8
	_saman.gravity = Vector3(0, -6.5, 0)
	# Ok ve izi
	_ok = MeshInstance3D.new()
	_ok.mesh = Assault.arrow_mesh()
	_ok.material_override = CharKit.vc_mat(false)
	_ok.visible = false
	_kok.add_child(_ok)
	_iz = MeshInstance3D.new()
	var im := CylinderMesh.new()
	im.top_radius = 0.012
	im.bottom_radius = 0.001
	im.height = 1.0
	im.radial_segments = 6
	im.rings = 1
	_iz.mesh = im
	var iz_m := StandardMaterial3D.new()
	iz_m.albedo_color = Color(1, 0.97, 0.88, 0.32)
	iz_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	iz_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_iz.material_override = iz_m
	_iz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_iz.visible = false
	_kok.add_child(_iz)
	# Yay: kabzası sol yumrukta, oyuncunun kendi kamerasında
	_yay = Node3D.new()
	_yay.name = "Yay"
	_pl.camera.add_child(_yay)
	Blades.bow_parts(_yay)
	_yay_w = Kavrama.model_tak(_yay, "bow")
	_yay.position = Vector3(-0.1, -0.5, -0.6)
	_nisan_uygula()


func _d(x: float, y: float, z: float) -> Vector3:
	return _kok.global_transform * Vector3(x, y, z)


## Verilen yerdeki zemin (dünya noktası); ışın bir şeye çarpmazsa alanın düzlüğü
func _yere(x: float, z: float) -> Vector3:
	var p := _d(x, 0, z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.4, 0), p + Vector3(0, -3.0, 0), 1, [_pl.get_rid()])
	var h := _kok.get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"] if not h.is_empty() else p


func _yere_y(x: float, z: float) -> float:
	return (_kok.global_transform.affine_inverse() * _yere(x, z)).y


func _koy(s: Soldier, x: float, z: float, bak: Vector3) -> void:
	s.set_meta("no_talk", true)
	_kok.add_child(s)
	s.global_position = _yere(x, z)
	s.face_toward(bak)


func _tanecik(adet: int, omur: float, boy: Vector3, renk: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = adet
	p.lifetime = omur
	var bm := BoxMesh.new()
	bm.size = boy
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = 1.0
	bm.material = m
	p.mesh = bm
	p.angle_max = 360.0
	p.angular_velocity_max = 420.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.local_coords = false
	_kok.add_child(p)
	return p


## Örgü saman tekerlek, önünde boyalı keten halkalar (tek ağ)
func _hedef_ag(kok: Node3D) -> void:
	var b := Mutfak.Boya.new()
	var arka := -0.13
	var on := 0.06
	var pr: Array = [Vector2(0.0, arka), Vector2(R * 1.04, arka)]
	var bol: Array = [-1, -1]
	for i in 7:      # kenar: sarılmış saman halkası
		var a := -PI * 0.42 + PI * 0.84 * i / 6.0
		pr.append(Vector2(R * 1.04 + cos(a) * 0.085, (arka + on) * 0.5 + sin(a) * 0.1))
		bol.append(-1)
	pr.append(Vector2(R + 0.004, on))
	bol.append(-1)
	for k in 5:
		pr.append(Vector2(R * (1.0 - k * 0.2) - 0.002, on + 0.004))
		pr.append(Vector2(R * (1.0 - (k + 1) * 0.2) + 0.002, on + 0.004))
		bol.append_array([k, k])
	var son := pr.size() - 1
	b.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), pr, func(t: float, a: float, g: float) -> Color:
		var k: int = bol[clampi(roundi(t * son), 0, son)]
		if k < 0:      # saman demetleri: sargı araları koyu
			return Color("b8974f").lightened(0.12 * g).darkened(0.32 * smoothstep(0.72, 1.0, absf(sin(a * 22.0))) + 0.1 * maxf(-g, 0.0))
		return (RENK[k] as Color).darkened(0.1 * absf(g) + 0.05 * absf(sin(a * 40.0))), 72, 0.006)
	b.kur(kok, "Hedef")


## Hedefin t anındaki dönüşümü (dünya); darbe salınımı hariç: nişan ve isabet buna göre
func _disk_xf(ileri := 0.0) -> Transform3D:
	var a := _salla * 0.49 * sin(_faz + ileri * 1.5)
	return _kok.global_transform * Transform3D(Basis(Vector3.BACK, a), _mil.position) * Transform3D(Basis.IDENTITY, _disk.position)


func _nisan_uygula() -> void:
	var p := _aim + sway()
	# Nişan noktası hedefin duruş yerindeki düzlemde (hedef sallanırken bakış kendiliğinden kaymaz)
	_pl.face(_kok.global_transform * (_mil.position + Vector3(0, _disk.position.y, 0) + Vector3(p.x * R, p.y * R, 0)))


# ---------------------------------------------------------------- girdi ve kurallar

func _input(e: InputEvent) -> void:
	super(e)      # Q: vazgeç
	if _kok == null or e.is_action("quit"):
		return
	if e is InputEventMouseMotion:
		var k := 0.0022 * float(GameState.settings.get("mouse", 1.0)) * UZAK / R * lerpf(1.0, 0.62, _cekis)
		var ters := -1.0 if GameState.settings.get("invert_y", false) else 1.0
		_aim += Vector2(e.relative.x, -e.relative.y * ters) * k
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if _over:
			if e.pressed and _bitis_t > 0.9:
				_kapat()
		elif e.pressed:
			ger()
		else:
			birak()
		get_viewport().set_input_as_handled()


func ger() -> void:
	if not _over and not _geriyor:
		_geriyor = true
		_birak = false


func birak() -> void:
	if _geriyor:
		_birak = true


func _nefes() -> bool:
	return (Input.is_action_pressed("sprint") or Input.is_action_pressed("dive")) and _breath > 0.0


## Nişangâhın salınımı (R biriminde): nefes tutulurken çok azalır, uzun gerili tutulunca kol yorulur
func sway() -> Vector2:
	var amp := 0.027 if _nefes() else 0.145 * (1.0 + clampf((_tutma - 2.0) * 0.5, 0.0, 1.2))
	return Vector2(sin(_time * 1.7) + sin(_time * 2.9) * 0.5, cos(_time * 1.3) + sin(_time * 3.7) * 0.4) * amp


func _process(delta: float) -> void:
	if _kok == null:
		return
	area.queue_redraw()
	_hud_sus(get_tree().get_first_node_in_group("hud"))
	_dunya(delta)
	if _over:
		_bitis_t += delta
		if _bitis_t > 0.7:
			if Input.is_action_just_pressed("choice_1"):
				_basla()
			elif Input.is_action_just_pressed("advance"):
				_kapat()
		return
	var mv := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	var lk := Input.get_vector("look_left", "look_right", "look_down", "look_up")
	_aim += (mv + lk * 1.4) * delta * 2.4 * lerpf(1.0, 0.7, _cekis)
	_aim = _aim.clamp(Vector2(-5.0, -2.0), Vector2(5.0, 4.0))
	if _nefes():
		_breath = maxf(0.0, _breath - delta * 0.45)
	else:
		_breath = minf(1.0, _breath + delta * 0.25)
	if Input.is_action_just_pressed("jump"):
		ger()
	elif Input.is_action_just_released("jump"):
		birak()
	_ara = maxf(0.0, _ara - delta)
	if _geriyor and _ara <= 0.0 and not _flying:
		if _cekis == 0.0:
			Audio.sfx("yay_ger", -8.0, 1.18)
		_cekis = minf(1.0, _cekis + delta / GERME)
		if _cekis >= 1.0:
			_tutma += delta
			if _birak:
				shoot()
	_nisan_uygula()


func shoot() -> void:
	if _flying or _over:
		return
	_geriyor = false
	_birak = false
	_cekis = 0.0
	_tutma = 0.0
	_ara = 0.45
	# Bakış ışınının hedef düzlemini deldiği nokta (hedefin yerelinde), rüzgâr ve küçük şans payı
	var cam := _pl.camera
	var ters := _disk_xf().affine_inverse()
	var o := ters * cam.global_position
	var d := ters.basis * -cam.global_basis.z
	var n := o + d * (-o.z / d.z) if absf(d.z) > 0.01 else Vector3(9, 0, 0)
	var ruz := _wind
	_rel = Vector2(n.x, n.y) / R + Vector2(_rng.randf_range(-0.036, 0.036), _rng.randf_range(-0.036, 0.036))
	var son := _disk_xf(FLIGHT)
	_to = son * Vector3(_rel.x * R, _rel.y * R, 0.06)
	_ruz = son.basis.x * ruz * R
	_rel.x += ruz
	_from = _yay.global_position + _yay.global_basis.z * 0.35
	_flying = true
	_fly_t = 0.0
	_ok.visible = true
	_iz.visible = true
	_tekme = 1.0
	Audio.sfx("yay", -1.5, 1.21)
	Audio.sfx("yay", -14.5, 0.90)
	Fx.trauma(0.12)
	_ok_yer(0.0)


func _yol(t: float) -> Vector3:
	return _from.lerp(_to, t) + _ruz * t * t + Vector3(0, sin(t * PI) * 0.22, 0)


func _ok_yer(t: float) -> void:
	var p := _yol(t)
	var yon := (_yol(t + 0.02) - _yol(t - 0.02)).normalized()
	_ok.global_transform = _yonelt(yon, p - yon * 0.5)
	var boy := minf(1.8, p.distance_to(_from)) + 0.01
	var y := yon
	var x := y.cross(Vector3.UP).normalized()
	_iz.global_transform = Transform3D(Basis(x, y * boy, x.cross(y)), p - yon * (0.6 + boy * 0.5))


func _yonelt(yon: Vector3, p: Vector3) -> Transform3D:
	var x := Vector3.UP.cross(yon).normalized()
	return Transform3D(Basis(x, yon.cross(x), yon), p)


func _land() -> void:
	_flying = false
	_iz.visible = false
	_arrow += 1
	var elma := not _apple_hit and _rel.distance_to(Vector2(0, SAP_Y / R)) < 0.145
	var pts := 0
	var yer := _yol(1.0)
	var yon := (_yol(1.0) - _yol(0.94)).normalized()
	if elma:
		pts = 10
		_apple_hit = true
		_elma.visible = false
		Vfx._burst(_kok, _kok.to_local(yer), 26, Vfx._kirik(1), Vfx._grad([Color("b8342a"), Color("e8d9a8"), Color("8a2a20")]), 0.9, Vector2(1.2, 3.6), 70.0,
			Vector3(0, -8.0, 0), Vector2(0.03, 0.07), (yon + Vector3(0, 0.6, 0)).normalized())
		say("MG_ARC_H_APPLE")
		big("MG_ARC_BIG_APPLE", C_RED)
		Audio.sfx("splash", -14.0, 1.9)
		Audio.sfx("darbe", -12.0, 1.21)
		Fx.hitstop(0.08)
		Fx.slowmo(0.35, 0.35, 0.25)
		_hasan.emote("facepalm")
		_alkis()
		_kac(yon)
	else:
		var u := _rel.length()
		if u <= 1.0:
			pts = [10, 8, 6, 4, 2][mini(int(u * 5.0), 4)]
		if pts > 0:
			_sapla(yer, yon, pts)
		else:
			_kac(yon)
			say("MG_ARC_H_MISS_%d" % (1 + _rng.randi() % 3))
			big("MG_ARC_BIG_MISS", C_RED)
			Audio.sfx("ui_confirm", -16.0, 0.6)
			_hasan.emote(["facepalm", "shrug"][_rng.randi() % 2])
	_puanlar.append(pts)
	_score += pts
	if pts > 0:
		_ucan.append({"s": tr("MG_ARC_PTS") % pts, "c": C_GOLD if pts == 10 else (C_CREAM if pts >= 6 else Color("d8c8a8")), "p": yer, "t": 0.0, "b": 30 + pts * 2})
	if _arrow == 3:
		say("MG_ARC_H_WIND")
	elif _arrow == 6:
		say("MG_ARC_H_MOVE")
		Audio.sfx("wood_creak", -8.0, 0.8)
	if _arrow >= ARROWS:
		_bitir()
	else:
		_new_round()
	_refresh()


func _sapla(yer: Vector3, yon: Vector3, pts: int) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _ok.mesh
	n.material_override = _ok.material_override
	_disk.add_child(n)
	var xf := _yonelt(yon, yer - yon * 0.37)
	n.transform = _disk_xf().affine_inverse() * xf
	_titrek.append({"n": n, "b": n.transform, "t": 0.0})
	_ok.visible = false
	_saman.global_position = yer
	_saman.amount = 14 + pts * 3
	_saman.restart()
	_saman.emitting = true
	_it.y -= 0.9 + pts * 0.05
	Audio.sfx("ok_tahta", -9.5, 1.12)
	Audio.sfx("ok_tahta", -12.5, 0.93)
	Fx.trauma(0.1 + pts * 0.014)
	if pts == 10:
		_tam += 1
		say("MG_ARC_H_BULL_%d" % (1 + _rng.randi() % 3))
		big("MG_ARC_BIG_BULL", C_GOLD)
		Fx.hitstop(0.06)
		Audio.sfx("ui_select", -9.0, 1.5)
		_hasan.emote("cheer")
		_alkis()
	elif pts >= 6:
		Audio.sfx("ui_select", -13.0, 1.1)
		_hasan.emote("nod")


func _alkis() -> void:
	Audio.sfx("sevinc", -8.5, 1.05)
	for s: Soldier in _seyirci:
		s.emote("cheer")


## Iska: ok hedefin yanından geçip arkada toprağa saplanır
func _kac(yon: Vector3) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _ok.mesh
	n.material_override = _ok.material_override
	_kok.add_child(n)
	n.global_transform = _ok.global_transform
	_ok.visible = false
	_kacan.append({"n": n, "v": yon * (_from.distance_to(_to) / FLIGHT)})


func _bitir() -> void:
	_over = true
	_bitis_t = 0.0
	_en_iyi = maxi(_en_iyi, _score)
	GameState.bump_stat("archery_best", _score, true)
	var iyi := _score >= KAZAN
	say("MG_ARC_H_WIN" if iyi else "MG_ARC_H_LOSE")
	keys([["E", "MG_CONTINUE"], ["1", "UI_TUT_ILKATIS_D"]])
	Audio.sfx("stamp", -6.0)
	if iyi:
		_alkis()
		_hasan.emote("cheer")


func _simdiye_dek() -> Array:
	return [_en_iyi, _en_iyi >= KAZAN]


func _kapat() -> void:
	_sahne_topla()
	finish(_en_iyi, _en_iyi >= KAZAN)


func _sahne_topla() -> void:
	if _kok and is_instance_valid(_pl):
		_pl.release_both()
		if is_instance_valid(_yay):
			_yay.queue_free()
		_pl.camera.fov = _fov0
	super()


# ---------------------------------------------------------------- dünyanın akışı

func _dunya(delta: float) -> void:
	_tekme = maxf(0.0, _tekme - delta * 4.5)
	_wind_k = lerpf(_wind_k, _wind, 1.0 - exp(-delta * 2.0))
	_salla = move_toward(_salla, 1.0 if _arrow >= 6 and not _over else 0.0, delta * 0.8)
	_faz += delta * 1.5
	# Hedef: sarkaç ve darbe yayı
	_it.y += (-_it.x * 60.0 - _it.y * 5.0) * delta
	_it.x += _it.y * delta
	_mil.rotation = Vector3(_it.x, 0, _salla * 0.49 * sin(_faz))
	for t: Dictionary in _titrek:
		if t["t"] < 0.6:
			t["t"] += delta
			var a := sin(t["t"] * 70.0) * 0.05 * exp(-t["t"] * 8.0)
			var b: Transform3D = t["b"]
			# Uç saplı kalır, kuyruk titrer
			var uc := b * Vector3(0, 0, 0.4)
			var bb := Basis(b.basis.x.normalized(), a) * b.basis
			(t["n"] as Node3D).transform = Transform3D(bb, uc - bb * Vector3(0, 0, 0.4))
	if _flying:
		_fly_t += delta
		if _fly_t >= FLIGHT:
			_ok_yer(1.0)
			_land()
		else:
			_ok_yer(_fly_t / FLIGHT)
	for k: Dictionary in _kacan:
		var n := k["n"] as Node3D
		var v: Vector3 = k["v"]
		if v == Vector3.ZERO:
			continue
		v.y -= 9.8 * delta
		n.global_position += v * delta
		n.global_transform = _yonelt(v.normalized(), n.global_position)
		k["v"] = v
		var loc := _kok.to_local(n.global_position + v.normalized() * 0.45)
		if loc.y < _yere_y(loc.x, loc.z) or loc.y < -3.0:
			k["v"] = Vector3.ZERO
			Vfx.dust_puff(_kok, n.global_position + v.normalized() * 0.45, 1.0)
			Audio.sfx("tas_kucuk", -24.0, 1.18)
	_flama_ciz()
	_yaprak.emitting = absf(_wind_k) > 0.12
	_yaprak.direction = Vector3(signf(_wind_k), 0.05, 0.1)
	_yaprak.spread = 14.0
	_yaprak.initial_velocity_min = 2.2 * absf(_wind_k) + 0.3
	_yaprak.initial_velocity_max = 5.5 * absf(_wind_k) + 0.4
	_yay_tut(delta)
	_pl.camera.fov = lerpf(_fov0, 46.0, smoothstep(0.0, 1.0, _cekis if not _flying else maxf(0.0, 1.0 - _fly_t * 1.2))) - _tekme * 1.5 * float(GameState.settings.get("fx", 1.0))
	for y: Dictionary in _ucan:
		y["t"] += delta * 0.9
	_ucan = _ucan.filter(func(y): return y["t"] < 1.0)
	_konusma_t -= delta
	_balon_yer(_hasan, _over)


## Yay ve eller: sol yumruk kabzada; sağ yumruk kirişi geriye çeker, atıştan sonra yeni ok almaya iner
func _yay_tut(_delta: float) -> void:
	var c := smoothstep(0.0, 1.0, _cekis)
	# Yay hedefin solunda, tepesi hafif sağa yatık: nişan noktası ve hedef her an açıkta (eskiden yayın kolu tam üstündeydi)
	var egim := Vector3(0.1, 1.0, 0.0).normalized()
	var sol := Vector3(-0.21, -0.16, -0.64).lerp(Vector3(-0.15, -0.12, -0.69), c)
	sol.z += _tekme * 0.03
	var sag := Vector3(-0.12, -0.2, -0.42).lerp(Vector3(-0.055, -0.115, -0.35), c)      # ok hedefe baksın: çeken el yayın tam arkasında
	if _ara > 0.0:
		sag = Vector3(0.3, -0.46, -0.42) if _ara > 0.2 else Vector3(0.12, -0.3, -0.45)
	_pl.iki_tut(sol, egim, sag, egim)
	if _pl.free_hand == null or _yay_w == null:
		return
	var y := egim
	var z := (Vector3(0, 0, -1) - y * y.dot(Vector3(0, 0, -1))).normalized()
	var fh := _pl.free_hand
	_yay.transform = Transform3D(Basis(y.cross(z), y, z), fh.position + fh.quaternion * Player.YUMRUK)
	if _ara > 0.12 or _over or _pl.hand == null:
		Kavrama.kiris_cek(_yay_w, null)
	else:
		var h := _pl.hand
		Kavrama.kiris_cek(_yay_w, _pl.camera.global_transform * (h.position + h.quaternion * Player.YUMRUK))


func _flama_ciz() -> void:
	var im := _flama.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := absf(_wind_k) / 0.73
	var sg := signf(_wind_k) if _wind_k != 0.0 else 1.0
	var ust: Array = []
	var alt: Array = []
	var p := _flama_y
	for i in 13:
		var t := i / 12.0
		var aci := lerpf(1.45, 0.06, clampf(g * 1.5, 0.0, 1.0)) + sin(_time * (3.0 + g * 9.0) - t * 5.0) * (0.05 + 0.2 * g) * t
		var en := lerpf(0.34, 0.03, t)
		var yan := Vector3(sg * cos(aci), -sin(aci), sin(_time * (2.0 + g * 7.0) - t * 6.0) * (0.12 + 0.35 * g) * t)
		if i > 0:
			p += yan.normalized() * 0.115
		var dik := Vector3(sg * sin(aci), cos(aci), 0) * en * 0.5
		ust.append(p + dik)
		alt.append(p - dik)
	for i in 12:
		var n := ((alt[i] - ust[i]) as Vector3).cross(ust[i + 1] - ust[i]).normalized()
		for v: Vector3 in [ust[i], ust[i + 1], alt[i], ust[i + 1], alt[i + 1], alt[i]]:
			im.surface_set_normal(n)
			im.surface_add_vertex(v)
	im.surface_end()


# ---------------------------------------------------------------- çizim

func _draw_area() -> void:
	if _kok == null:
		return
	var s := area.size
	var f := ThemeDB.fallback_font
	var tf := title_font if title_font else f
	_kenar_golge()
	if _over:
		var dolu := 0
		for e: int in [30, KAZAN, 70]:
			dolu += 1 if _score >= e else 0
		var yeni := _score > _eski_rekor
		sonuc_karti(f, tf, _bitis_t, tr("MG_ARC_TITLE").get_slice(" · ", 0), str(int(_score * clampf((_bitis_t - 0.15) / 0.6, 0.0, 1.0))), _score >= KAZAN, dolu,
			"  ".join(_puanlar.map(func(p: int) -> String: return str(p) if p > 0 else "–")), tr("MG_CAUL_YENI") if yeni else tr("MG_CAUL_BEST") % maxi(_eski_rekor, _en_iyi), yeni)
		return
	puan_seridi(f, tf, _score / 80.0, KAZAN / 80.0, str(_score), str(KAZAN))
	_draw_nisan(s * 0.5, f)
	# Rüzgâr: flamanın üstünde yönü ve gücü
	if absf(_wind_k) > 0.05 and absf(_wind) * 13.7 >= 1.0:
		var cam := _pl.camera
		var w := _kok.global_transform * (_flama_y + Vector3(0, 0.42, 0))
		if not cam.is_position_behind(w):
			var e := cam.unproject_position(w)
			e = e.clamp(Vector2(120, 100), s - Vector2(120, 160))
			_yazi(f, e + Vector2(-110, 0), tr("MG_ARC_WIND") % ["→ " if _wind > 0.0 else "← ", int(absf(_wind) * 13.7)], 20, C_CREAM, 220.0)
	# Puan yazıları vurulan yerde yükselir
	for y: Dictionary in _ucan:
		var cam := _pl.camera
		if cam.is_position_behind(y["p"]):
			continue
		var u: float = y["t"]
		var e := cam.unproject_position(y["p"]) + Vector2(-150, -40 - 60.0 * (1.0 - pow(1.0 - u, 2.0)))
		_yazi(tf, e, y["s"], y["b"], Color(y["c"], 1.0 - u * u * u), 300.0)
	# Sadak: kalan oklar ve atılanların puanı
	for i in ARROWS:
		var x := s.x - 40.0 - (ARROWS - 1 - i) * 34.0
		var y := s.y - 104.0
		if i < _puanlar.size():
			var p := _puanlar[i]
			_yazi(tf, Vector2(x - 20, y + 10), str(p) if p > 0 else "–", 22, C_GOLD if p == 10 else (C_CREAM if p > 0 else Color("ff7a5a")), 40.0)
		else:
			var ko := i == _puanlar.size()
			var c := C_CREAM if ko else Color(0.95, 0.9, 0.78, 0.5)
			for w: Array in [[Color(0, 0, 0, 0.55 * c.a), 6.0], [c, 2.5]]:
				area.draw_line(Vector2(x, y - 18), Vector2(x, y + 16), w[0], w[1], true)
				area.draw_polyline(PackedVector2Array([Vector2(x - 5, y - 11), Vector2(x, y - 19), Vector2(x + 5, y - 11)]), w[0], w[1], true)
				for t: float in [8.0, 14.0]:
					area.draw_polyline(PackedVector2Array([Vector2(x - 5, y + t + 4), Vector2(x, y + t), Vector2(x + 5, y + t + 4)]), w[0], w[1] * 0.8, true)


## Nişangâh: gerildikçe daralan halka, dışında nefes yayı
func _draw_nisan(c: Vector2, f: Font) -> void:
	if _flying:
		area.draw_circle(c, 2.5, Color(1, 1, 1, 0.5))
		return
	var tut := _nefes()
	var col := C_ACCENT if tut else Color(1, 1, 1, 0.92)
	var r := lerpf(26.0, 9.0, smoothstep(0.0, 1.0, _cekis))
	area.draw_arc(c, r, 0, TAU, 40, Color(0, 0, 0, 0.45), 5.0, true)
	area.draw_arc(c, r, 0, TAU, 40, col, 2.2, true)
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		var d := Vector2(cos(a), sin(a))
		area.draw_line(c + d * (r + 3.0), c + d * (r + 10.0), Color(0, 0, 0, 0.45), 4.5, true)
		area.draw_line(c + d * (r + 3.0), c + d * (r + 10.0), col, 2.0, true)
	area.draw_circle(c, 2.6, Color(0, 0, 0, 0.5))
	area.draw_circle(c, 1.8, C_GOLD if _cekis >= 1.0 else col)
	if tut or _breath < 0.98:
		var nr := 44.0
		area.draw_arc(c, nr, PI * 0.75, PI * 1.25, 24, Color(0, 0, 0, 0.5), 8.0, true)
		area.draw_arc(c, nr, lerpf(PI * 1.25, PI * 0.75, _breath), PI * 1.25, 24, C_ACCENT if _breath > 0.25 else Color("ff7a5a"), 4.5, true)
	# İlk okta ne yapılacağı nişangâhın altında
	if _arrow == 0 and _time > 0.8:
		var a := clampf((_time - 0.8) * 2.0, 0.0, 1.0)
		_yazi(f, c + Vector2(-200, 92), "A · " + tr("MG_ARC_K_SHOOT").get_slice(" (", 0) if GameState.pad else tr("MG_ARC_K_SHOOT"), 21, Color(C_CREAM, a * (0.75 + 0.25 * sin(_time * 5.0))), 400.0)
