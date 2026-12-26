extends RefCounted
## BİRLİK EFEKTLERİ: tüfek ve top atışının parlaması, dumanı, sesi; ıslak barut, namludan dökülen su, yere düşen kurşun.
##   const Efekt := preload("res://scripts/kum/birlik_efekt.gd")
##   Efekt.namlu(dunya, agiz, yon, {"duman": 1.0, "ruzgar": Vector3(0.4, 0.1, 0)})  ·  Efekt.ciliz(…)  ·  Efekt.cit(…)  ·  Efekt.su(…)
## Konumlar dünya uzayındadır; efektler `dunya` düğümüne eklenir ve kendini siler. Yaylımda duman öbekleri sınırlıdır (DUMAN_EN_COK).

const DUMAN_EN_COK := 40          # aynı anda havada duran duman öbeği
const ISIK_EN_COK := 6
const SES_EN_COK := 14

static var _duman_n := 0
static var _isik_n := 0
static var _ses_n := 0
static var _ses_kay := {}


## Uzaktan da duyulan tek ses. uzak: duyulduğu en uzak mesafe (m)
static func ses(dunya: Node3D, ad: String, yer: Vector3, db := -4.0, perde := 1.0, uzak := 90.0) -> void:
	if _ses_n >= SES_EN_COK or not dunya.is_inside_tree():
		return
	if not _ses_kay.has(ad):
		var y := Audio.SFX_DIR + ad + ".ogg"
		_ses_kay[ad] = load(y) if ResourceLoader.exists(y) else null
	if _ses_kay[ad] == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _ses_kay[ad]
	p.volume_db = db
	p.pitch_scale = perde
	p.unit_size = maxf(3.0, uzak * 0.12)
	p.max_distance = uzak
	p.bus = "SFX"
	_koy(dunya, p, yer)
	_ses_n += 1
	p.tree_exited.connect(func() -> void: _ses_n -= 1)
	p.finished.connect(p.queue_free)
	p.play()


## Düğüm ağaca yeri belli olarak girer: CPUParticles3D ağaca girdiği anda ilk patlamayı salar; yer sonradan verilince duman (0,0,0)'dan, yerden çıkıyordu
static func _koy(dunya: Node3D, n: Node3D, yer: Vector3) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.position = dunya.to_local(yer)
	dunya.add_child(n)


static func _parcacik(dunya: Node3D, yer: Vector3, ag: Mesh, sayi: int, omur: float, yon: Vector3, hiz: Vector2, yayil: float, cekim: Vector3,
		boy: Vector2, renkler: Array, buyume: Array, patla := 0.92) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = sayi
	p.one_shot = true
	p.explosiveness = patla
	p.lifetime = omur
	p.mesh = ag
	p.direction = yon
	p.spread = yayil
	p.initial_velocity_min = hiz.x
	p.initial_velocity_max = hiz.y
	p.gravity = cekim
	p.scale_amount_min = boy.x
	p.scale_amount_max = boy.y
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -14.0
	p.angular_velocity_max = 14.0
	p.color_ramp = Vfx._grad(renkler)
	var c := Curve.new()
	c.max_value = 4.0
	for k: Vector2 in buyume:
		c.add_point(k)
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_koy(dunya, p, yer)
	p.emitting = true
	dunya.get_tree().create_timer(omur * (2.0 - patla) + 0.4, false).timeout.connect(p.queue_free)
	return p


## Tam atış: ağızda kısa alev, öne fışkıran duman, sonra asılı kalıp rüzgârla dağılan bulut.
## ayar: duman 0..2, ruzgar (m/sn²), ses (dB; 99: ses yok), tava: falya parlamasının yeri
static func namlu(dunya: Node3D, agiz: Vector3, yon: Vector3, ayar := {}) -> void:
	var guc := float(ayar.get("duman", 1.0))
	var rz: Vector3 = ayar.get("ruzgar", Vector3(0.35, 0.12, 0.1))
	var db := float(ayar.get("ses", -5.0))
	if db < 50.0:
		ses(dunya, "cannon", agiz, db, randf_range(1.85, 2.25), 140.0)
	if ayar.has("tava"):
		tava(dunya, ayar["tava"], 1.0)
	_isik(dunya, agiz + yon * 0.25, 3.6, 7.0, 0.12)
	# Alev dili: çok kısa, namlu yönünde
	_parcacik(dunya, agiz + yon * 0.06, Vfx.koz(0.05, Color.WHITE, 2.2), 14, 0.11, yon, Vector2(3.0, 9.0), 9.0, Vector3.ZERO, Vector2(0.9, 2.2),
		[Color("fff6cf"), Color("ffc457"), Color(1.0, 0.45, 0.12, 0.0)], [Vector2(0, 1.2), Vector2(1, 0.5)])
	_parcacik(dunya, agiz, Vfx.koz(0.008), 10, 0.5, yon, Vector2(4.0, 11.0), 13.0, Vector3(0, -6, 0), Vector2(0.7, 1.3),
		[Color("ffe9a0"), Color("ff9a3a"), Color(1, 0.35, 0.1, 0.0)], [Vector2(0, 1), Vector2(1, 0.6)])
	if guc <= 0.0:
		return
	var puf := Vfx.puf(0.11)
	# Öne fışkıran huzme
	var h := _parcacik(dunya, agiz + yon * 0.12, puf, 22, 1.5, yon, Vector2(2.5, 9.5), 8.0, Vector3(0, 0.35, 0) + rz, Vector2(0.7, 1.3),
		[Color(0.95, 0.94, 0.91, 0.62), Color(0.88, 0.87, 0.84, 0.34), Color(0.85, 0.85, 0.83, 0.0)], [Vector2(0, 0.5), Vector2(0.3, 1.7), Vector2(1, 3.2)])
	h.damping_min = 5.0
	h.damping_max = 8.0
	if _duman_n >= DUMAN_EN_COK:
		return
	_duman_n += 1
	# Asılı kalan bulut
	var b := _parcacik(dunya, agiz + yon * 0.9, puf, maxi(5, int(11.0 * guc)), 6.5, yon, Vector2(0.5, 3.2), 26.0, Vector3(0, 0.07, 0) + rz * 0.35, Vector2(1.6, 3.0),
		[Color(0.93, 0.92, 0.89, 0.0), Color(0.92, 0.91, 0.88, 0.36), Color(0.87, 0.87, 0.85, 0.2), Color(0.85, 0.85, 0.84, 0.0)],
		[Vector2(0, 0.6), Vector2(0.15, 1.6), Vector2(1, 3.8)], 0.85)
	b.damping_min = 1.6
	b.damping_max = 2.6
	b.tree_exited.connect(func() -> void: _duman_n -= 1)


static func _isik(dunya: Node3D, yer: Vector3, guc: float, menzil: float, sn: float) -> void:
	if _isik_n >= ISIK_EN_COK:
		return
	_isik_n += 1
	var l := OmniLight3D.new()
	l.light_color = Color("ffb558")
	l.light_energy = guc
	l.omni_range = menzil
	l.shadow_enabled = false
	_koy(dunya, l, yer)
	l.tree_exited.connect(func() -> void: _isik_n -= 1)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, sn)
	tw.tween_callback(l.queue_free)


## Falya / tava parlaması: küçük kıvılcım ve tutam duman
static func tava(dunya: Node3D, yer: Vector3, guc := 1.0) -> void:
	_parcacik(dunya, yer, Vfx.koz(0.007), maxi(3, int(9.0 * guc)), 0.28, Vector3.UP, Vector2(0.8, 2.6), 40.0, Vector3(0, -5, 0), Vector2(0.7, 1.4),
		[Color("fff3c0"), Color("ffab45"), Color(1, 0.4, 0.1, 0.0)], [Vector2(0, 1), Vector2(1, 0.5)])
	var d := _parcacik(dunya, yer, Vfx.puf(0.035), maxi(2, int(5.0 * guc)), 0.9, Vector3.UP, Vector2(0.3, 0.9), 22.0, Vector3(0.2, 0.4, 0), Vector2(0.8, 1.4),
		[Color(0.92, 0.91, 0.88, 0.5), Color(0.86, 0.86, 0.84, 0.0)], [Vector2(0, 0.6), Vector2(1, 2.4)])
	d.damping_min = 0.6
	d.damping_max = 1.2


## Ateş almadı: çakmak düşer, yalnız "çıt" ve birkaç kıvılcım
static func cit(dunya: Node3D, yer: Vector3, db := -7.0) -> void:
	ses(dunya, "pick_tap", yer, db, randf_range(2.3, 2.9), 30.0)
	_parcacik(dunya, yer, Vfx.koz(0.005), 5, 0.22, Vector3.UP, Vector2(0.6, 1.8), 45.0, Vector3(0, -6, 0), Vector2(0.7, 1.2),
		[Color("ffe9a8"), Color(1, 0.5, 0.15, 0.0)], [Vector2(0, 1), Vector2(1, 0.4)])


## Islak barut: "pıfff"; ağızdan tembel, gri bir duman sızar, kurşun birkaç adım öteye düşer (yere değince suya ya da toza)
static func ciliz(dunya: Node3D, agiz: Vector3, yon: Vector3, tava_yeri: Vector3, zemin_y: float, islak := 1.0) -> void:
	tava(dunya, tava_yeri, 0.7)
	ses(dunya, "fuse_burn", agiz, -5.0, 1.7, 35.0)
	ses(dunya, "whoosh_fly", agiz, -14.0, 0.62, 30.0)
	var d := _parcacik(dunya, agiz, Vfx.puf(0.06), 13, 2.4, (yon + Vector3(0, -0.12, 0)).normalized(), Vector2(0.25, 0.95), 14.0, Vector3(0.1, 0.22, 0), Vector2(0.7, 1.3),
		[Color(0.8, 0.8, 0.79, 0.0), Color(0.78, 0.78, 0.77, 0.5), Color(0.8, 0.8, 0.8, 0.0)], [Vector2(0, 0.4), Vector2(0.4, 1.6), Vector2(1, 3.0)], 0.35)
	d.damping_min = 0.2
	d.damping_max = 0.5
	# Kurşun: namludan çıkar çıkmaz düşer (≈ üç adım)
	var k := Node3D.new()
	_koy(dunya, k, agiz + yon * 0.03)
	Props.ball(k, 0.011, Vector3.ZERO, Color("55565c"), Vector3.ONE, 8)
	var y := Vector3(yon.x, 0, yon.z).normalized()
	var dus := sqrt(2.0 * maxf(agiz.y - zemin_y, 0.1) / 9.8)
	var p0 := k.global_position
	var tw := k.create_tween()
	tw.tween_method(func(t: float) -> void: k.global_position = Vector3(p0.x, p0.y - 4.9 * t * t, p0.z) + y * 3.6 * t, 0.0, dus, dus)
	tw.tween_callback(func() -> void:
		k.global_position.y = zemin_y + 0.008
		if islak > 0.3:
			Vfx.splash(dunya, dunya.to_local(k.global_position), 0.22)
			ses(dunya, "splash", k.global_position, -16.0, 1.9, 25.0)
		else:
			Vfx.dust(dunya, dunya.to_local(k.global_position), 0.12)
			ses(dunya, "pick_tap", k.global_position, -14.0, 1.6, 25.0))
	tw.tween_interval(14.0)
	tw.tween_callback(k.queue_free)


## Namludan dökülen su: `agiz` her karede sorulur (tüfek sallanır). sn: süre
static func su(dunya: Node3D, agiz: Callable, yon: Callable, sn := 2.0) -> void:
	var m := Vfx._mat(Color(0.72, 0.8, 0.86, 0.7))
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 0.45
	p.local_coords = false
	p.mesh = Vfx._sphere(0.0065, m, 8)
	p.spread = 5.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_koy(dunya, p, agiz.call())
	p.emitting = true
	ses(dunya, "tea_stir", p.global_position, -13.0, 0.8, 18.0)
	var tw := p.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not agiz.is_valid():
			return
		p.global_position = agiz.call()
		p.direction = yon.call()
		p.scale_amount_max = lerpf(1.6, 0.7, t), 0.0, 1.0, sn)      # sonlara doğru incelir, damlar
	tw.tween_callback(func() -> void: p.emitting = false)
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)
