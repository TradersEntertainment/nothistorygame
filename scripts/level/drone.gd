class_name Drone
extends Node3D
## Büro'nun keşif dronu (Model Z-DR1; Bölüm 43o). Saniye Hanım'ın demirbaş sayımında saha deposu yanlış tarihe açıldı;
## dron 25 Mayıs 1453'te Osmanlı ordugâhına düştü. Dört pervane, altında kameralı yalpa askısı (gimbal); uçarken
## görüntü, kumandanın ekranından (bu düğümün katmanı) verilir: kayıt noktası, pil, yükseklik, uzaklık, nişangâh.
##
## Kumanda: W/S ileri-geri, A/D yana, fare (ya da sağ çubuk) yön ve kamera eğimi, Boşluk yüksel, Ctrl/C alçal, Shift
## hızlı. Büro kilidi (fence): verilen alanın dışına (43o'da hendeğin ötesine) geçmez, 60 m'den yükseğe çıkmaz ("Frenk
## ayarı").
## Nihat'ın sabotajları: cover_lens (kamerayı eliyle kapatır), set_static (pili gevşetir: görüntü karlanır),
## kill (pil çıkar, dron düşer).
##
## Otomatik uçuş: fly_to(hedef) dronu hedefe götürür (Fatih'in elindeyken ve otomatik testte oyuncunun yerine).

const Ofis := preload("res://scripts/level/ofis.gd")
signal crashed(at: Vector3)

const SPEED := 8.0
const FAST := 15.0
const CLIMB := 5.5
const ACCEL := 4.5
const MAX_ALT := 60.0
## Büro kilidi (yerel x-z dikdörtgeni): kuş bunun dışına çıkmaz. Bölüm kendi alanını verir (43o: hendeğin önüne kadar).
var fence := Rect2(-88.0, -105.0, 176.0, 205.0)
const RADIUS := 0.32

var cam: Camera3D
var gimbal: Node3D
var body: Node3D
var piloted := false
## Kuşu oyuncu uçururken Boşluk yükseltir, akan sözü geçmez (tus_sahibi.gd bu grubun `enabled` değerine bakar)
var enabled: bool:
	get:
		return piloted and not dead
var powered := false
var dead := false
var battery := 100.0
## Pilin saniyedeki tükenişi (%); bölüm ders sırasında azaltabilir
var drain := 0.35
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := -0.32
var lens_covered := false
var static_amt := 0.0
## Arazinin yüksekliği: (x, z) -> y. Verilmezse 0.
var ground_fn: Callable
## Otomatik uçuş hedefi (INF: yok) ve hızı
var auto_target := Vector3.INF
var auto_speed := 7.0
var auto_face := Vector3.INF
var fenced := false                 # bu karede Büro kilidine dayandı (bölüm "kuş geçmiyor" der)
var traveled := 0.0
## Kumanda acemi bir elde (43o: Sultan'ın eli, Tolga yol gösterir): kuş yana ve yukarı-aşağı kayar (m/sn); 0: kaymaz
var sapma := 0.0
## Oyuncunun uçurduğu kuşun hız çarpanı (uzun yol: 1'den büyük; gösterilen yere bakarken: küçük)
var hiz_kat := 1.0
var kondu := false                  # düştü ve durdu (crashed yayıldı)
var _sapma_t := 0.0
var _auto_best := INF
var _auto_stall := 0.0
## Otomatik uçuşta önüne duvar çıkınca: kalan tırmanma süresi ve bu uçuşta tırmanarak geçen toplam süre
var _asma := 0.0
var _asma_top := 0.0
var _rotors: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _leds: Array[MeshInstance3D] = []
var _blink := 0.0
var _ui: CanvasLayer
var _rec: Label
var _info: Label
var _brand: Label
var _cross: Control
var _noise: ColorRect
var _parazit := -1.0
var _hand: ColorRect
var _warn: Label
var _shape: SphereShape3D


func _ready() -> void:
	add_to_group("ritim_olcer")
	body = Node3D.new()
	add_child(body)
	# Tek ağda gövde: kabuk, kollar, motorlar, kızak (yirmi ayrı köşeli kutuydu, üstüne pahalı çiziyordu)
	var koyu := Color("2a2c30")
	var gri := Color("7c8086")
	var o := Ofis.new()
	o.kutu(_yer(Vector3(0, 0.0, 0.0)), Vector3(0.17, 0.075, 0.30), 0.034, koyu, "parlak")
	o.kutu(_yer(Vector3(0, 0.040, -0.015), Vector3(-3, 0, 0)), Vector3(0.135, 0.050, 0.235), 0.024, gri, "parlak")
	o.kutu(_yer(Vector3(0, 0.052, 0.085), Vector3(-6, 0, 0)), Vector3(0.095, 0.034, 0.10), 0.010, koyu.lightened(0.08), "parlak")      # pil
	o.kutu(_yer(Vector3(0, 0.0655, -0.060), Vector3(-3, 0, 0)), Vector3(0.118, 0.003, 0.018), 0.001, Color("c8a030"), "parlak")      # Büro şeridi
	for sx: float in [-1.0, 1.0]:
		o.kutu(_yer(Vector3(sx * 0.038, 0.006, -0.149)), Vector3(0.026, 0.017, 0.008), 0.004, Color("0c0e12"), "parlak")      # ön algılayıcılar
		o.boru(Vector3(sx * 0.105, -0.122, -0.115), Vector3(sx * 0.105, -0.122, 0.125), 0.0055, koyu, "mat", 8)      # kızak
		for sz: float in [-0.075, 0.085]:
			o.boru(Vector3(sx * 0.062, -0.026, sz), Vector3(sx * 0.105, -0.120, sz * 1.12), 0.0055, gri, "mat", 8)
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sz := -1.0 if i < 2 else 1.0
		var uc := Vector3(sx * 0.27, 0.02, sz * 0.27)
		var kok := Vector3(sx * 0.055, 0.004, sz * 0.085)
		var y := (uc - kok).normalized()
		var x := y.cross(Vector3.UP).normalized()
		o.torna(Transform3D(Basis(x, y, x.cross(y)), kok), [[0.021, 0.0], [0.013, 0.10], [0.012, kok.distance_to(uc)]], koyu, 12, "parlak")
		o.torna(_yer(uc - Vector3(0, 0.020, 0)), [[0.0, 0.0], [0.019, 0.002], [0.024, 0.010], [0.024, 0.030], [0.021, 0.034]], koyu, 16, "parlak")
		o.torna(_yer(uc + Vector3(0, 0.014, 0)), [[0.021, 0.0], [0.021, 0.024], [0.015, 0.031], [0.0, 0.032]], gri.lightened(0.1), 16, "parlak")
		var rotor := Node3D.new()
		rotor.position = uc + Vector3(0, 0.050, 0)
		body.add_child(rotor)
		var pal := MeshInstance3D.new()
		pal.mesh = _pal()
		pal.material_override = Ofis.malzeme("parlak")
		pal.rotation.y = 0.35 + 0.8 * i
		pal.scale.x = 1.0 if i in [0, 3] else -1.0      # karşılıklı pervaneler ters burulur
		rotor.add_child(pal)
		var disc := Props.cyl(rotor, 0.15, 0.004, Vector3.ZERO, Color(0.8, 0.8, 0.85, 0.12), Vector3.ZERO, 16)
		disc.material_override = Props.mat(Color(0.8, 0.8, 0.85, 0.12), 0.0, true)
		disc.set_meta("disc", true)
		disc.visible = false
		_rotors.append(rotor)
	o.kur(body)
	for c in [Color("ff2a1a"), Color("2aff5a")]:
		var led := Props.ball(body, 0.009, Vector3(-0.27 if c.r > 0.5 else 0.27, -0.004, -0.27), c, Vector3.ONE, 8, 2.0)
		_leds.append(led)
	gimbal = Node3D.new()
	gimbal.position = Vector3(0, -0.07, -0.12)
	body.add_child(gimbal)
	var g := Ofis.new()
	g.kutu(_yer(Vector3(0, 0, 0.002)), Vector3(0.044, 0.040, 0.048), 0.012, koyu, "parlak")
	g.torna(_yer(Vector3(0, 0, -0.020), Vector3(-90, 0, 0)), [[0.017, 0.0], [0.017, 0.012], [0.014, 0.014], [0.012, 0.010], [0.0, 0.009]], Color("14181e"), 18, "parlak")
	g.boru(Vector3(0, 0.018, 0.012), Vector3(0, 0.045, 0.020), 0.008, gri, "parlak", 10)
	g.kur(gimbal)
	cam = Camera3D.new()
	cam.position = Vector3(0, 0, -0.06)
	cam.fov = 78.0
	cam.near = 0.05
	cam.far = 4000.0
	gimbal.add_child(cam)
	_clear_air.call_deferred()
	_shape = SphereShape3D.new()
	_shape.radius = RADIUS
	_hum = AudioStreamPlayer3D.new()
	var st = load("res://assets/audio/sfx/drone_hum.ogg")
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	_hum.stream = st
	_hum.unit_size = 3.0
	_hum.max_distance = 60.0
	_hum.volume_db = -8.0
	_hum.bus = "SFX"
	add_child(_hum)
	_build_ui()


func _clear_air() -> void:
	if not is_inside_tree():
		return
	var env: Environment = null
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if (n as WorldEnvironment).environment != null:
			env = (n as WorldEnvironment).environment
	if env == null:
		env = get_world_3d().environment
	if env == null:
		return
	var e := env.duplicate() as Environment
	e.fog_density *= 0.25
	e.fog_aerial_perspective *= 0.5
	e.volumetric_fog_enabled = false
	cam.environment = e


func _ground(x: float, z: float) -> float:
	return float(ground_fn.call(x, z)) if ground_fn.is_valid() else 0.0


## Yerden yüksekliği (m)
func altitude() -> float:
	return global_position.y - _ground(global_position.x, global_position.z)


func airborne() -> bool:
	return altitude() > 0.25


var _kalkis := Vector2.INF        # kalkış yeri: ekrandaki "UZ" buna göre (sahnenin sıfır noktasına göre yazılıyordu)


## Motorlar: çalışınca pervaneler döner, vızıltı başlar.
func power(on: bool) -> void:
	powered = on and not dead
	if powered and _kalkis == Vector2.INF:
		_kalkis = Vector2(global_position.x, global_position.z)
	if powered and not _hum.playing:
		_hum.play()
	elif not powered:
		_hum.stop()
	for r in _rotors:
		for c in r.get_children():
			if c.has_meta("disc"):
				(c as Node3D).visible = powered


## Oyuncu kumandayı alır (görüntü kumandanın ekranına geçer) ya da bırakır.
func pilot(on: bool) -> void:
	piloted = on
	if on:
		yaw = global_rotation.y
		cam.make_current()
	_ui.visible = on


## Görüntüyü kumandanın ekranında göster ama kumandayı verme (Fatih uçururken Tolga omzunun üstünden bakar).
func feed(on: bool) -> void:
	if on:
		cam.make_current()
	_ui.visible = on


func fly_to(target: Vector3, speed := 7.0, face := Vector3.INF) -> void:
	auto_target = target
	auto_speed = speed
	auto_face = face
	_auto_best = INF
	_auto_stall = 0.0
	_asma = 0.0
	_asma_top = 0.0
	while is_inside_tree() and auto_target != Vector3.INF and not dead:
		await get_tree().process_frame


func cover_lens(on: bool) -> void:
	lens_covered = on
	_hand.visible = on


func set_static(amount: float) -> void:
	static_amt = amount


## Pil çıktı (Nihat çekti ya da bitti): motor durur, dron düşer.
func kill() -> void:
	if dead:
		return
	dead = true
	power(false)
	auto_target = Vector3.INF
	_warn.text = tr("UI_DRONE_SIGNAL_LOST")
	_warn.visible = true


## Görsel ara değerleme (Player._interpolate_camera gibi): dron fizik adımında (60 Hz) uçar; gövde ve kamerası her
## karede son iki adımın arasına konur, 144 Hz ekranda kademeli ilerlemesin. Işınlanmada (> 3 m) dokunulmaz.
var _ip: Array = [Vector3.INF, Vector3.INF]
var _body_base := Vector3.INF


func _visual_interp() -> void:
	if body == null or _body_base == Vector3.INF:
		return
	var p0: Vector3 = _ip[0]
	var p1: Vector3 = _ip[1]
	if p0 == Vector3.INF or p0.distance_to(p1) > 3.0 or global_position.distance_to(p1) > 0.001:
		body.position = _body_base
		return
	var f := Engine.get_physics_interpolation_fraction()
	body.position = _body_base + global_transform.basis.inverse() * (p0.lerp(p1, f) - global_position)


func _process(delta: float) -> void:
	_visual_interp()
	_blink += delta
	for i in _leds.size():
		_leds[i].visible = powered and fmod(_blink + i * 0.5, 1.0) < 0.5
	if powered:
		for i in _rotors.size():
			_rotors[i].rotate_y((40.0 if i % 2 == 0 else -40.0) * delta)
		_hum.pitch_scale = lerpf(_hum.pitch_scale, 1.0 + clampf(vel.length() / FAST, 0.0, 1.0) * 0.25 + (0.1 if vel.y > 0.5 else 0.0), delta * 4.0)
		battery = maxf(0.0, battery - drain * delta * (1.4 if Input.is_action_pressed("sprint") and piloted else 1.0))
	_update_ui()


func _physics_process(delta: float) -> void:
	var want := Vector3.ZERO
	if dead:
		want = Vector3(vel.x * 0.98, vel.y - 9.8 * delta * 1.6, vel.z * 0.98)
		vel = want
	elif powered:
		if auto_target != Vector3.INF:
			var to := auto_target - global_position
			# Hedefe yaklaşamıyorsa (Büro kilidi, bir engel) bir saniye sonra bırakır: fly_to sonsuza dek beklemesin
			if to.length() < _auto_best - 0.05:
				_auto_best = to.length()
				_auto_stall = 0.0
			else:
				_auto_stall += delta
			if _asma > 0.0:
				_asma -= delta
				_asma_top += delta
				_auto_stall = 0.0
			if to.length() < 0.6 or _auto_stall > 1.0:
				auto_target = Vector3.INF
			else:
				want = to.limit_length(auto_speed)
				if _asma > 0.0:      # önünde duvar ya da kule: ilerlemeyi kısıp üstünden aşar
					want = Vector3(want.x * 0.35, CLIMB, want.z * 0.35)
				if Vector2(to.x, to.z).length() > 1.0:
					var face_to := (auto_face - global_position) if auto_face != Vector3.INF else to
					yaw = lerp_angle(yaw, atan2(-face_to.x, -face_to.z), clampf(delta * 2.0, 0.0, 1.0))
		elif piloted:
			var mv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			var spd := FAST if Input.is_action_pressed("sprint") else SPEED
			spd *= hiz_kat
			want = Basis(Vector3.UP, yaw) * Vector3(mv.x, 0.0, mv.y) * spd
			var up := (1.0 if Input.is_action_pressed("jump") else 0.0) - (1.0 if Input.is_action_pressed("dive") else 0.0)
			want.y = up * CLIMB
			if sapma > 0.0 and airborne():
				_sapma_t += delta
				want += Basis(Vector3.UP, yaw) * Vector3(sin(_sapma_t * 0.9), 0.35 * sin(_sapma_t * 1.7), 0.0) * sapma
				yaw += sin(_sapma_t * 0.6) * sapma * 0.03 * delta
			var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
			yaw -= look.x * 2.2 * delta
			pitch = clampf(pitch - look.y * 1.5 * delta, deg_to_rad(-80), deg_to_rad(15))
		vel = vel.lerp(want, clampf(delta * ACCEL, 0.0, 1.0))
		if not airborne() and vel.y < 0.0:
			vel.y = 0.0
	rotation.y = yaw
	gimbal.rotation.x = pitch
	# Gövde hıza göre yatar (dron gibi)
	var local := Basis(Vector3.UP, -yaw) * vel
	body.rotation.x = lerpf(body.rotation.x, clampf(local.z * 0.035, -0.35, 0.35), clampf(delta * 6.0, 0.0, 1.0))
	body.rotation.z = lerpf(body.rotation.z, clampf(-local.x * 0.035, -0.35, 0.35), clampf(delta * 6.0, 0.0, 1.0))
	gimbal.rotation.z = -body.rotation.z
	_move(vel * delta)
	if _body_base == Vector3.INF:
		_body_base = body.position
	_ip = [_ip[1], global_position]


func _move(d: Vector3) -> void:
	if d.length() < 0.0001:
		return
	var from := global_position
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.collision_mask = 1
	# cast_motion başta içinde olduğu cismi saymaz: duvara değen küre önce dışarı itilir, yere yakınken (gövde yerden
	# 0,1 m, küre 0,32 m) sorgu yerin üstünden yapılır, yoksa duvarla aynı ağdaki zemin duvarı da yok sayardı
	var to := _disari(space, q, from)
	var kalan := d
	var pay := clampf(_ground(from.x, from.z) + RADIUS + 0.02 - to.y, 0.0, RADIUS)
	if pay > 0.0 and d.y < 0.0:
		to.y += d.y
		pay = clampf(pay - d.y, 0.0, RADIUS)
		kalan.y = 0.0
	for k in 3:
		if kalan.length() < 0.0001:
			break
		q.transform = Transform3D(Basis(), to + Vector3(0, pay, 0))
		q.motion = kalan
		var r := space.cast_motion(q)
		if r.is_empty() or r[0] >= 1.0:
			to += kalan
			break
		to += kalan * r[0]
		# Çarptı: yüzeye paralel kalan kısımla kayar (yeniden sorgulanarak), yüzeye doğru olan hız söner
		q.transform.origin = to + Vector3(0, pay, 0) + kalan * (r[1] - r[0]) + kalan.normalized() * 0.01
		q.motion = Vector3.ZERO
		var ri := space.get_rest_info(q)
		var n: Vector3 = ri["normal"] if not ri.is_empty() else -kalan.normalized()
		if n.dot(kalan) > 0.0:
			n = -n
		if dead and n.y > 0.5:
			_land(to)
			return
		kalan = (kalan * (1.0 - r[0])).slide(n)
		to += n * 0.004
		vel = vel.slide(n) * 0.85
		if auto_target != Vector3.INF and absf(n.y) < 0.5 and _asma_top < 8.0:
			_asma = 0.35
	fenced = false
	if to.x < fence.position.x or to.x > fence.end.x or to.z < fence.position.y or to.z > fence.end.y:
		fenced = true
		to.x = clampf(to.x, fence.position.x, fence.end.x)
		to.z = clampf(to.z, fence.position.y, fence.end.y)
		vel.x *= 0.2
		vel.z *= 0.2
	var gy := _ground(to.x, to.z) + 0.1
	if to.y > gy + MAX_ALT:
		to.y = gy + MAX_ALT
		fenced = true
	if to.y < gy:
		to.y = gy
		if dead:
			_land(to)
			return
	traveled += Vector2(to.x - from.x, to.z - from.z).length()
	global_position = to


## Küre bir duvarın ya da tavanın içindeyse yüzeyin yönünde dışarı iter (zemin ve dam üstü sayılmaz: orada arazi
## yüksekliği karar verir)
func _disari(space: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, p: Vector3) -> Vector3:
	var haric: Array[RID] = []
	q.motion = Vector3.ZERO
	for k in 6:
		q.transform = Transform3D(Basis(), p)
		q.exclude = haric
		var ri := space.get_rest_info(q)
		if ri.is_empty():
			break
		var n: Vector3 = ri["normal"]
		if n.y > 0.5:
			haric.append(ri["rid"])
			continue
		p += n * 0.06
	q.exclude = [] as Array[RID]
	return p


func _land(at: Vector3) -> void:
	global_position = at
	vel = Vector3.ZERO
	kondu = true
	set_physics_process(false)
	Audio.sfx_at("drone_crash", self, 2.0)
	crashed.emit(at)


func _unhandled_input(event: InputEvent) -> void:
	if not piloted or dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := 0.0022 * float(GameState.settings.get("mouse", 1.0))
		var inv := -1.0 if GameState.settings.get("invert_y", false) else 1.0
		yaw -= mm.relative.x * sens
		pitch = clampf(pitch - inv * mm.relative.y * sens, deg_to_rad(-80), deg_to_rad(15))


# ---------------------------------------------------------------- kumandanın ekranı

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	_ui.visible = false
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	# Köşe çerçeveleri
	for corner in 4:
		for horiz in [true, false]:
			var r := ColorRect.new()
			r.color = Color(1, 1, 1, 0.75)
			r.size = Vector2(56, 3) if horiz else Vector2(3, 56)
			var ax := 0.0 if corner % 2 == 0 else 1.0
			var ay := 0.0 if corner < 2 else 1.0
			r.anchor_left = ax
			r.anchor_right = ax
			r.anchor_top = ay
			r.anchor_bottom = ay
			r.position = Vector2(-r.size.x - 40 if ax > 0.5 else 40, -r.size.y - 40 if ay > 0.5 else 40)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(r)
	_rec = _label(root, "● REC", Vector2(64, 36), Color("ff3a2a"), 22)
	_brand = _label(root, tr("UI_DRONE_BRAND"), Vector2(170, 38), Color(1, 1, 1, 0.8), 18)
	# Sol altta, alt alta: üst solda HEDEF kutusu, alt ortada konuşma kutusu var. Ekrana eklenmiş yazının çapası değişip sonra
	# "position" verilince yer ekranın üstüne (y −96) düşüyordu: pil, yükseklik ve uzaklık hiç görünmüyordu
	_info = _label(root, "", Vector2.ZERO, Color(1, 1, 1, 0.9), 20)
	_info.anchor_top = 1.0
	_info.anchor_bottom = 1.0
	_info.offset_left = 58.0
	_info.offset_right = 190.0
	_info.offset_top = -148.0
	_info.offset_bottom = -52.0
	_info.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_warn = _label(root, "", Vector2(0, 0), Color("ffcc33"), 30)
	_warn.anchor_left = 0.5
	_warn.anchor_right = 0.5
	_warn.anchor_top = 0.3
	_warn.anchor_bottom = 0.3
	_warn.offset_left = -260.0       # "position" değil: çapalı yazıda ekranın sol kenarından taşıyordu
	_warn.offset_right = 260.0
	_warn.offset_top = 0.0
	_warn.offset_bottom = 40.0
	_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn.visible = false
	_cross = Control.new()
	_cross.anchor_left = 0.5
	_cross.anchor_right = 0.5
	_cross.anchor_top = 0.5
	_cross.anchor_bottom = 0.5
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_cross)
	for spec in [[Vector2(-26, -1), Vector2(18, 2)], [Vector2(8, -1), Vector2(18, 2)], [Vector2(-1, -26), Vector2(2, 18)], [Vector2(-1, 8), Vector2(2, 18)]]:
		var c := ColorRect.new()
		c.color = Color(1, 1, 1, 0.8)
		c.position = spec[0]
		c.size = spec[1]
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(c)
	# Nihat'ın eli: kameranın önünde kapkara, kenarları ten rengi bulanık bir avuç
	_hand = ColorRect.new()
	_hand.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hs := ShaderMaterial.new()
	var hsh := Shader.new()
	hsh.code = """shader_type canvas_item;
uniform float t = 0.0;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.55);
	float d = length(p * vec2(1.0, 1.25));
	float palm = smoothstep(0.62, 0.25, d);
	float lines = 0.06 * sin(UV.y * 40.0 + UV.x * 6.0);
	vec3 skin = vec3(0.55, 0.36, 0.26) * (0.35 + 0.4 * (1.0 - palm)) + lines;
	COLOR = vec4(mix(skin, vec3(0.06, 0.04, 0.03), palm), 0.97);
}"""
	hs.shader = hsh
	_hand.material = hs
	_hand.visible = false
	root.add_child(_hand)
	_noise = ColorRect.new()
	_noise.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ns := ShaderMaterial.new()
	var nsh := Shader.new()
	nsh.code = """shader_type canvas_item;
uniform float amount = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 g = floor(UV * vec2(320.0, 180.0));
	float n = h(g + floor(TIME * 30.0));
	float band = step(0.92, fract(UV.y * 3.0 + TIME * 0.7));
	COLOR = vec4(vec3(n), amount * (0.75 + 0.25 * band));
}"""
	ns.shader = nsh
	_noise.material = ns
	root.add_child(_noise)


func _label(parent: Control, text: String, pos: Vector2, color: Color, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _update_ui() -> void:
	if not _ui.visible:
		return
	_rec.visible = fmod(_blink, 1.2) < 0.8
	var home := Vector2(global_position.x, global_position.z) - (_kalkis if _kalkis != Vector2.INF else Vector2.ZERO)
	_info.text = (tr("UI_DRONE_INFO") % [int(round(battery)), altitude(), home.length()]).replace("    ", "\n")
	# Parazit yokken tam ekran saydam katman çizilmez; ölçü yalnız değişince yazılır
	var parazit := clampf(static_amt + (0.25 if battery < 15.0 else 0.0), 0.0, 1.0)
	_noise.visible = parazit > 0.0
	if parazit != _parazit:
		_parazit = parazit
		(_noise.material as ShaderMaterial).set_shader_parameter("amount", parazit)
	if not dead:
		if fenced:
			_warn.text = tr("UI_DRONE_FENCE")
			_warn.visible = true
		elif battery < 15.0:
			_warn.text = tr("UI_DRONE_LOWBAT")
			_warn.visible = true
		else:
			_warn.visible = false


static func _yer(p: Vector3, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(egim * PI / 180.0), p)


static var _pal_ag: ArrayMesh
## İki kanatlı pervane: kök geniş, uç ince; kanat yukarı bükülü ve burulu (düz çubuktu)
static func _pal() -> ArrayMesh:
	if _pal_ag:
		return _pal_ag
	var o := Ofis.new()
	o.torna(_yer(Vector3(0, -0.004, 0)), [[0.0, 0.0], [0.010, 0.0], [0.010, 0.008], [0.006, 0.013], [0.0, 0.014]], Color("c8a030"), 12, "parlak")
	const EN := [0.014, 0.026, 0.024, 0.019, 0.010]
	for e: float in [0.0, PI]:
		var kesit: Array = []
		for i in EN.size():
			var t := float(i) / (EN.size() - 1)
			var b := Basis(Vector3.UP, e) * Basis(Vector3.RIGHT, lerpf(0.42, 0.14, t))
			var m: Vector3 = Basis(Vector3.UP, e) * Vector3(lerpf(0.008, 0.150, t), 0.004 + 0.006 * t * t, 0.004 * sin(t * PI))
			kesit.append([m - b * Vector3(0, 0, EN[i] * 0.5), m + b * Vector3(0, 0, EN[i] * 0.5), b * Vector3.UP])
		var s: SurfaceTool = o._al("parlak")
		for i in kesit.size() - 1:
			var p: Array = kesit[i]
			var q: Array = kesit[i + 1]
			for yz: float in [1.0, -1.0]:
				var d: Vector3 = Vector3.UP * 0.0009 * yz
				var c := Color("c8a030") if i == EN.size() - 2 else Color("1e2024")
				o._ucgen(s, [p[0] + d, p[1] + d, q[1] + d], [p[2] * yz, p[2] * yz, q[2] * yz], c)
				o._ucgen(s, [p[0] + d, q[1] + d, q[0] + d], [p[2] * yz, q[2] * yz, q[2] * yz], c)
	_pal_ag = (o._st["parlak"] as SurfaceTool).commit()
	return _pal_ag


## Büro'nun dron çantası: kapağı açık sert plastik kutu, içi oyulmuş sünger, mandallar, kulp, önünde etiket
static func canta(parent: Node3D, xf: Transform3D, yazi: String) -> Node3D:
	var k := Node3D.new()
	parent.add_child(k)
	k.transform = xf
	const B := Vector3(0.66, 0.17, 0.62)
	var renk := Color("c9c6ba")
	var sunger := Color("26272b")
	var o := Ofis.new()
	o.kutu(_yer(Vector3(0, 0.010, 0)), Vector3(B.x - 0.01, 0.020, B.z - 0.01), 0.008, renk.darkened(0.1), "parlak")
	for e: float in [-1.0, 1.0]:
		o.kutu(_yer(Vector3(0, B.y * 0.5, e * (B.z * 0.5 - 0.010))), Vector3(B.x, B.y, 0.020), 0.008, renk, "parlak")
		o.kutu(_yer(Vector3(e * (B.x * 0.5 - 0.010), B.y * 0.5, 0)), Vector3(0.020, B.y, B.z), 0.008, renk, "parlak")
		for z: float in [-0.17, 0.17]:      # yan dikme nervürleri
			o.kutu(_yer(Vector3(e * (B.x * 0.5 + 0.002), B.y * 0.5, z)), Vector3(0.010, B.y - 0.03, 0.030), 0.004, renk.darkened(0.06), "parlak")
		o.kutu(_yer(Vector3(e * 0.21, B.y - 0.022, B.z * 0.5 + 0.004)), Vector3(0.045, 0.050, 0.012), 0.004, Color("3a3c42"), "parlak")      # mandallar
		o.boru(Vector3(e * 0.20 - 0.03, B.y + 0.004, -B.z * 0.5), Vector3(e * 0.20 + 0.03, B.y + 0.004, -B.z * 0.5), 0.008, Color("3a3c42"), "parlak", 10)      # menteşe
	o.kutu(_yer(Vector3(0, 0.075, 0)), Vector3(B.x - 0.036, 0.13, B.z - 0.036), 0.004, sunger)
	# süngerin oyuğu: kuşun gövdesi ve dört kolu, köşede kumanda yuvası
	var oy := Color("0d0d0f")
	o.kutu(_yer(Vector3(-0.03, 0.1402, 0)), Vector3(0.19, 0.002, 0.33), 0.0009, oy)
	for e: float in [-1.0, 1.0]:
		o.kutu(_yer(Vector3(-0.03, 0.1404, 0), Vector3(0, e * 45.0, 0)), Vector3(0.70 * 0.74, 0.002, 0.050), 0.0009, oy)
		for z: float in [-1.0, 1.0]:
			o.torna(_yer(Vector3(-0.03 + e * 0.185, 0.1396, z * 0.185)), [[0.052, 0.0], [0.052, 0.0022], [0.0, 0.0022]], oy, 18)
	o.boru(Vector3(-0.075, B.y * 0.62, B.z * 0.5 + 0.030), Vector3(0.075, B.y * 0.62, B.z * 0.5 + 0.030), 0.009, Color("3a3c42"), "parlak", 10)      # kulp
	for e: float in [-1.0, 1.0]:
		o.boru(Vector3(e * 0.072, B.y * 0.62, B.z * 0.5 - 0.002), Vector3(e * 0.072, B.y * 0.62, B.z * 0.5 + 0.032), 0.007, Color("3a3c42"), "parlak", 8)
	# kapak: arkadan menteşeli, geriye yaslı; iç yüzü yumurta karton biçimli sünger
	var kp := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-14.0)), Vector3(0, B.y + 0.006, -B.z * 0.5 - 0.006))
	o.kutu(kp * _yer(Vector3(0, B.z * 0.5, -0.022)), Vector3(B.x, B.z, 0.044), 0.012, renk, "parlak")
	o.kutu(kp * _yer(Vector3(0, B.z * 0.5, 0.004)), Vector3(B.x - 0.05, B.z - 0.05, 0.016), 0.003, sunger)
	for i in 9:
		for j in 8:
			o.torna(kp * _yer(Vector3((i - 4) * 0.066, B.z * 0.5 + (j - 3.5) * 0.068, 0.011), Vector3(90, 0, 0)), [[0.031, 0.0], [0.020, 0.012], [0.0, 0.017]], sunger.lightened(0.05), 8)
	var alt := yazi.get_slice_count("\n") > 2      # üçüncü satır: iki satıra bölünmüş uyarı yazısı
	var lv := Vector2(0.46, 0.27) if alt else Vector2(0.40, 0.15)
	o.kutu(kp * _yer(Vector3(0, B.z * 0.5, 0.030)), Vector3(lv.x, lv.y, 0.004), 0.0015, Color("e9e6da"))
	o.kutu(kp * _yer(Vector3(0, B.z * 0.5 + lv.y * 0.5 - 0.013, 0.0325)), Vector3(lv.x, 0.018, 0.002), 0.0008, Color("c8a030"))
	o.kur(k)
	var t := Label3D.new()
	t.text = yazi.get_slice("\n", 0) + "\n" + yazi.get_slice("\n", 1) if alt else yazi
	t.font_size = 44
	t.pixel_size = 0.00098
	t.modulate = Color("2a2a30")
	t.outline_size = 0
	t.transform = kp * _yer(Vector3(0, B.z * 0.5 + (0.046 if alt else -0.010), 0.0335))
	k.add_child(t)
	if alt:
		var u := t.duplicate() as Label3D
		var uy := yazi.get_slice("\n", 2)
		var ar := uy.find(" ", uy.length() / 2)
		u.text = uy if ar < 0 else uy.substr(0, ar) + "\n" + uy.substr(ar + 1)
		u.font_size = 40
		u.pixel_size = 0.00084
		u.modulate = Color("7a1e16")
		u.transform = kp * _yer(Vector3(0, B.z * 0.5 - 0.079, 0.0335))
		k.add_child(u)
	Props.strip_outlines(k)
	return k


## Çantanın kapalı hâli (elde taşınır): kök kutunun ortası, kulp önde (+z)
static func canta_kapali(parent: Node3D) -> Node3D:
	var k := Node3D.new()
	parent.add_child(k)
	const B := Vector3(0.66, 0.21, 0.62)
	var renk := Color("c9c6ba")
	var koyu := Color("3a3c42")
	var o := Ofis.new()
	o.kutu(_yer(Vector3(0, -0.022, 0)), Vector3(B.x, 0.166, B.z), 0.014, renk, "parlak")
	o.kutu(_yer(Vector3(0, 0.083, 0)), Vector3(B.x, 0.044, B.z), 0.012, renk, "parlak")
	o.kutu(_yer(Vector3(0, 0.061, 0)), Vector3(B.x - 0.006, 0.006, B.z - 0.006), 0.002, koyu)      # kapağın contası
	for e: float in [-1.0, 1.0]:
		o.kutu(_yer(Vector3(e * 0.21, 0.050, B.z * 0.5 + 0.004)), Vector3(0.045, 0.060, 0.012), 0.004, koyu, "parlak")
		o.boru(Vector3(e * 0.072, 0.0, B.z * 0.5 - 0.002), Vector3(e * 0.072, 0.0, B.z * 0.5 + 0.032), 0.007, koyu, "parlak", 8)
		for z: float in [-0.17, 0.17]:
			o.kutu(_yer(Vector3(e * (B.x * 0.5 + 0.002), -0.02, z)), Vector3(0.010, 0.13, 0.030), 0.004, renk.darkened(0.06), "parlak")
	o.boru(Vector3(-0.075, 0.0, B.z * 0.5 + 0.030), Vector3(0.075, 0.0, B.z * 0.5 + 0.030), 0.009, koyu, "parlak", 10)
	o.kur(k)
	Props.strip_outlines(k)
	return k
