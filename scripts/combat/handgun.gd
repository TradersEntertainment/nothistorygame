class_name Handgun
extends Node
## Fitilli el topu (tüfek), birinci şahıs: doldur, nişan al, ateş et. 1453'te iki taraf da kullandı (Giustiniani'nin
## Cenevizlileri, yeniçeriler). Kılıçtan farklı ritim: doldurma yavaş, atış tek ve ağır.
##   Doldur (R / pad Y): barut ve gülle kendiliğinden, harbiyle sıkıştırmada işaret ortadayken R (2 iyi vuruş).
##   Nişan (sağ tık / LT): görüş daralır, tüfek göz hizasına gelir; nefes salınımı (yürürken ve yaralıyken büyür).
##   Ateş (sol tık / RT): fitil falyaya iner (0,25 sn), patlama, duman, geri tepme.
## İsabet kameradan atılan ışınla: hedef gövdesi ışına 0,45 m'den yakınsa ve arada duvar yoksa vurulur.
## Hedefler `targets` ile verilir (düşmemiş Node3D listesi). Vurulan hedef `shot()` çağrısını alır; yoksa geriye devrilir.
## Otomatik testte bot doldurur, nişan alır, ateş eder (tohumlu küçük hata; arada bir bilerek ıskalar).

signal fired(hit: Node3D)

const Alev := preload("res://scripts/level/namlu_alevi.gd")
const AIM_SPREAD := 0.6          # derece
const HIP_SPREAD := 3.5
const RANGE := 80.0
const HIT_R := 0.45
const RAM_NEED := 2
const T_POWDER := 0.95
const T_BALL := 0.75
# Görünen tüfeğin yerelinde (namlu -Z): ağız, ellerin dinlenme yerleri, el çantası (ekranın altı), harbinin yuvası
const MUZ := Vector3(0, 0.035, -0.68)
## Model tüfekte namlunun ağzı (ölçüldü: modelin z −0,70 kesitinin ortası; prosedürel namlunun ekseninden 3,8 cm aşağıda).
## Boynuzun ucu, gülle, harbi ve ağız ateşi gerçek ağza gelir.
const KOR_MODEL := Vector3(-0.03, 0.03, -0.14)      # modelin fitil ipinin ucu (horoza göre)
const MUZ_MODEL := Vector3(0.006, -0.003, -0.69)
var _muz := MUZ
const HL_REST := Vector3(0, -0.04, -0.2)
const HR_REST := Vector3(0.02, -0.07, 0.24)
const POUCH := Vector3(-0.17, -0.24, -0.1)
const ROD_STOW := Vector3(0, -0.014, -0.33)
const ROD_LEN := 0.5

var player: Player
var hud: Hud
var targets: Callable             # () -> Array (Node3D)
var active := false
var kilit := false                 # tüfek elde durur ama ateş ve doldurma kapalı (kapanış sözü: GunRange "son_soz")
var loaded := true
var shots := 0
var hits := 0
var state := "idle"               # idle | powder | ball | ram | fire
var ram_phase := 0.0
var ram_good := 0
var _t := 0.0
var _aim := 0.0                   # 0 kalça .. 1 nişan
var _base_fov := 72.0
var nisan_fov := 0.66             # nişanda görüş açısı bu çarpanla daralır (uzak hedefli sahne küçültür: GunRange "yakin")
var _hand_back := false          # atış başında el açıktıysa bitince yeniden açılır
var _vm: Node3D                   # görünen tüfek (kamera çocuğu)
var _muzzle: Node3D
var _rod: Node3D
var _match: Node3D
var _hand_l: Node3D
var _hand_r: Node3D
var _horn: Node3D
var _ball: Node3D
var _grains: Array = []
var _arms: Node3D                 # kollar (kameranın çocuğu): dirsekten ele
var _rt := 0.0                    # doldurma adımında geçen süre
var _rod_k := 0.0                 # harbi 0 yuvasında .. 1 namlunun ağzında
var _ram_depth := 0.0
var _kick := 0.0
var _sway_t := 0.0
var _rng := RandomNumberGenerator.new()
var _bot_wait := 0.0
var _bot_target: Node3D
var _bot_prev := Vector3.INF
var _bot_shot: Node3D         # botun ateşlediği hedef (fitil yanarken yeniden nişan)


func begin(p: Player, h: Hud) -> void:
	player = p
	hud = h
	_rng.seed = 1453
	active = true
	GameState.toggle_birak(["gun_aim"])      # aç/kapa ayarında önceki sağ tıklar nişanı açık bırakmasın
	player.combat = true
	_hand_back = player._hand_shown
	player.show_remote(false)
	_base_fov = float(GameState.settings.get("fov", 72.0))
	_build()
	_hint()


func end() -> void:
	active = false
	state = "idle"
	_olcer_kaldir()
	if is_instance_valid(player):
		player.combat = false
		if is_instance_valid(player.camera):
			player.camera.fov = _base_fov
		if _hand_back:
			_hand_back = false
			player.show_remote(true)
	if is_instance_valid(_vm):
		_vm.queue_free()
	_vm = null
	if is_instance_valid(_arms):
		_arms.queue_free()
	_arms = null
	if hud:
		hud.set_qte("")


func alive_targets() -> Array:
	if not targets.is_valid():
		return []
	return (targets.call() as Array).filter(func(n): return is_instance_valid(n) and n.visible and not n.has_meta("gun_down") and not n.has_meta("ducked"))


# ---------------------------------------------------------------- görünüm

func _build() -> void:
	_vm = Node3D.new()
	player.camera.add_child(_vm)
	_vm.position = Vector3(0.17, -0.75, -0.40)      # aşağıdan kalkarak gelir (ilk anda dipçik gözün içinde, bütün ekranı kaplıyordu)
	var wood := Color("5a3a22")
	var iron := Color("2a2622")
	# Kundak (namlu -Z yönünde), demir namlu, ağızda kalınlaşma, arka gez
	Props.box(_vm, Vector3(0.06, 0.08, 0.5), Vector3(0, -0.02, 0.12), wood)
	Props.box(_vm, Vector3(0.05, 0.12, 0.16), Vector3(0, -0.06, 0.34), wood, Vector3(-12, 0, 0))
	Props.cyl(_vm, 0.022, 0.72, Vector3(0, 0.035, -0.3), iron, Vector3(90, 0, 0), 8)
	Props.cyl(_vm, 0.03, 0.05, Vector3(0, 0.035, -0.65), iron, Vector3(90, 0, 0), 8)
	Props.box(_vm, Vector3(0.012, 0.03, 0.012), Vector3(0, 0.068, 0.04), iron)
	Props.box(_vm, Vector3(0.008, 0.02, 0.008), Vector3(0, 0.062, -0.62), iron)
	# Falya ve S biçimli horoz; ucunda yanan fitil
	Props.box(_vm, Vector3(0.03, 0.015, 0.04), Vector3(0.035, 0.04, 0.06), iron)
	var serp := Node3D.new()
	serp.position = Vector3(0.04, 0.0, 0.14)
	_vm.add_child(serp)
	Props.box(serp, Vector3(0.012, 0.012, 0.09), Vector3(0, 0.03, -0.035), iron, Vector3(-40, 0, 0))
	Props.box(serp, Vector3(0.012, 0.07, 0.012), Vector3(0, -0.03, 0.01), iron)
	_match = Alev.kor(serp, Vector3(0, 0.065, -0.07))      # sarı bir toptu
	var smoke := CPUParticles3D.new()
	smoke.position = _match.position
	smoke.amount = 6
	smoke.lifetime = 1.4
	smoke.gravity = Vector3(0, 0.25, 0)
	smoke.initial_velocity_min = 0.02
	smoke.initial_velocity_max = 0.05
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.2
	var sm := SphereMesh.new()
	sm.radius = 0.003
	sm.height = 0.006
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.85, 0.85, 0.85, 0.22)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	smoke.mesh = sm
	smoke.local_coords = false
	serp.add_child(smoke)
	serp.set_meta("rest", serp.rotation)
	serp.name = "Serpentine"
	# G28b (KARARLARIM 5): model açıkken tüfek gerçek model (esya_fitilli_tufek; prosedürel kundak + namlunun kutusuna
	# oturur). Modelin kendi horozu var: prosedürel horozun demirleri gizlenir, yanan fitil ve dumanı kalır.
	if EsyaModel.acik() and EsyaModel.var_mi("esya_fitilli_tufek"):
		if EsyaModel.degistir(_vm, "esya_fitilli_tufek", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "keep": ["Serpentine"],
				"golge": false}) != null:
			for c in serp.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).visible = false
			_muz = MUZ_MODEL
			_match.position = KOR_MODEL
			smoke.position = KOR_MODEL
	# Eller: sol el namlunun altında, sağ el kundakta; doldururken sol el boynuzu ve gülleyi getirir, sağ el harbiyi
	# tutar. Kollar (kol yeni) dirsekten ele uzanır.
	_hand_l = Node3D.new()
	_hand_l.position = HL_REST
	_vm.add_child(_hand_l)
	Props.ball(_hand_l, 0.04, Vector3.ZERO, Color("e6ad88"), Vector3(1.1, 0.9, 1.4), 8)
	_hand_r = Node3D.new()
	_hand_r.position = HR_REST
	_vm.add_child(_hand_r)
	Props.ball(_hand_r, 0.042, Vector3.ZERO, Color("e6ad88"), Vector3(1.0, 1.2, 1.0), 8)
	# Barut boynuzu (sol elde; ucu öne), avuçtaki gülle, dökülen barut taneleri
	# (boynuz: kökü elde, sivri ucu -z yönünde 1 birim; her karede elden ağzın üstüne uzatılır)
	_horn = Node3D.new()
	_vm.add_child(_horn)
	Props.cyl(_horn, 0.04, 0.85, Vector3(0, 0, -0.45), Color("9a6a36"), Vector3(-90, 0, 0), 8, 0.012)
	Props.cyl(_horn, 0.042, 0.1, Vector3(0, 0, -0.02), Color("6a4a2a"), Vector3(-90, 0, 0), 8)
	Props.cyl(_horn, 0.012, 0.12, Vector3(0, 0, -0.92), Color("6a4a2a"), Vector3(-90, 0, 0), 5)
	EsyaModel.k38_el(_horn, "barut_boynuzu", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))      # G38
	_horn.visible = false
	_ball = Props.ball(_vm, 0.015, Vector3.ZERO, Color("8e9098"), Vector3.ONE, 10)
	_ball.visible = false
	for i in 7:
		var g := Props.ball(_vm, 0.007, Vector3.ZERO, Color("1c1a18"), Vector3.ONE, 4)
		g.visible = false
		_grains.append(g)
	# Harbi: namlunun altındaki yuvasında durur; doldururken çekilip ağızdan sokulur
	_rod = Node3D.new()
	_rod.position = ROD_STOW
	_vm.add_child(_rod)
	Props.cyl(_rod, 0.006, ROD_LEN, Vector3(0, 0, 0), Color("8a6440"), Vector3(90, 0, 0), 5)
	Props.cyl(_rod, 0.01, 0.025, Vector3(0, 0, -ROD_LEN * 0.5), Color("3a3634"), Vector3(90, 0, 0), 6)
	EsyaModel.k38_el(_rod, "tufek_harbisi", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))      # G38
	_arms = Node3D.new()
	player.camera.add_child(_arms)
	for i in 2:
		var sl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.026
		cm.bottom_radius = 0.03
		cm.height = 1.0
		cm.radial_segments = 8
		sl.mesh = cm
		sl.material_override = Props.mat(Color("3a3a40"))
		sl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arms.add_child(sl)
	_muzzle = Node3D.new()
	_muzzle.position = _muz
	_vm.add_child(_muzzle)
	_model_eller()
	Props.strip_outlines(_vm)
	Props.strip_outlines(_arms)
	_vm.scale = Vector3.ONE * 0.8
	for n in _vm.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dolgu_isik()


## Eller ve tüfek için küçük dolgu ışığı (yalnız kendi katmanlarını aydınlatır; dünyaya düşmez). Gece bölümlerinde kaftanın
## kara kolu ekranın altında biçimsiz kara leke oluyordu: dolgu ışığı kumaşın kıvrımını ve düğmelerini gösterir.
const DOLGU_KATMAN := 1 << 19
func _dolgu_isik() -> void:
	for kok: Node in [_vm, _arms]:
		for n in kok.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			gi.layers = gi.layers | DOLGU_KATMAN
	var l := OmniLight3D.new()
	l.name = "DolguIsik"
	l.light_cull_mask = DOLGU_KATMAN
	l.light_color = Color(1.0, 0.94, 0.86)
	l.light_energy = 0.35
	l.light_specular = 0.1
	l.omni_range = 1.6
	l.omni_attenuation = 0.8
	l.shadow_enabled = false
	l.position = Vector3(-0.12, 0.18, 0.05)
	_arms.add_child(l)


## Kamera uzayında [konum, açı(derece)]: kalça, nişan, doldurma pozları arasında
func _pose() -> Array:
	var hip := [Vector3(0.17, -0.21, -0.46), Vector3(2, 4, 0)]
	var aim := [Vector3(0.03, -0.11, -0.42), Vector3(0, 0, -9)]
	var pos: Vector3 = (hip[0] as Vector3).lerp(aim[0], _aim)
	var rot: Vector3 = (hip[1] as Vector3).lerp(aim[1], _aim)
	if state in ["powder", "ball", "ram"]:
		# Doldururken tüfek dik: dipçik aşağıda, namlunun ağzı göğüs hizasında, 42 cm önde (barut, gülle, harbi görünsün;
		# eskiden ağız 90 cm öndeydi, kol gerilip ekranı kara bir sopa gibi kesiyordu, boynuz da kameraya uçtan bakıyordu)
		pos = Vector3(-0.042, -0.688, -0.335)
		rot = Vector3(78, -8, 0)
	pos.z += _kick * 0.12
	rot.x += _kick * 9.0
	var sw := _sway()
	rot.x += sw.y
	rot.y += sw.x
	return [pos, rot]


## Nefes salınımı (derece): nişandayken küçük, yürürken ve yaralıyken büyük; zorlukla ölçeklenir
func _sway() -> Vector2:
	var amp := 0.35 + (1.0 - _aim) * 0.9
	if player.horizontal_speed() > 0.5:
		amp *= 2.0
	if player.hp < 25.0:
		amp *= 1.5
	amp *= GameState.diff("gun_sway")
	if GameState.autotest:
		amp = 0.0
	return Vector2(sin(_sway_t * 1.1), sin(_sway_t * 1.7) * 0.6) * amp


# ---------------------------------------------------------------- döngü

func _process(delta: float) -> void:
	if not active or not is_instance_valid(_vm):
		return
	_t += delta
	_sway_t += delta
	_kick = maxf(_kick - delta * 4.0, 0.0)
	var want_aim := 0.0
	if state == "idle" and (Input.is_action_pressed("gun_aim") or (GameState.autotest and _bot_target != null)):
		want_aim = 1.0
	if state != "fire":                       # ateşlenirken duruş korunur (fitil gecikmesinde tüfek inmesin)
		_aim = move_toward(_aim, want_aim, delta * 5.0)
	player.camera.fov = lerpf(_base_fov, _base_fov * nisan_fov, _aim)
	var p := _pose()
	var follow := minf(delta * (8.0 if state in ["powder", "ball", "ram"] or _rod_k > 0.0 else 14.0), 1.0)
	_vm.position = _vm.position.lerp(p[0], follow)
	var r: Vector3 = p[1]
	_vm.rotation = _vm.rotation.lerp(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)), follow)
	_load_anim(delta)
	if _match:
		Alev.kor_guc(_match, 1.0 + 0.35 * sin(_t * 2.3) + 0.15 * sin(_t * 7.1) + (0.9 if state == "fire" else 0.0))
	match state:
		"ram":
			ram_phase = fmod(ram_phase + delta * 0.9, 1.0)
			_olcer_goster()
		_:
			if is_instance_valid(_olcer) and _olcer._isik <= 0.0:      # son vuruşun halkası sönünce kalkar
				_olcer_kaldir()
	if kilit:
		return
	if GameState.autotest:
		_bot(delta)
		return
	if player.frozen:
		return
	if Input.is_action_just_pressed("gun_reload"):
		if state == "idle" and not loaded:
			_reload()
		elif state == "ram":
			_ram_stroke()
	elif Input.is_action_just_pressed("gun_fire") and state == "idle":
		if loaded:
			_fire()
		else:
			Audio.sfx("falya", -10.5, 1.21)
			_hint()


## Harbi ritmi göstergesi: ibre yeşildeyken bas (oyunun öbür ibreli göstergeleriyle aynı çubuk; eskiden yazıyla çiziliyordu)
var _olcer: BalanceMeter

func _olcer_goster() -> void:
	if not is_instance_valid(_olcer):
		_olcer = BalanceMeter.new()
		_olcer.vurus = true
		_olcer.win = _ram_pay * 2.0
		hud.add_child(_olcer)
		_olcer.place_bottom()
		tree_exiting.connect(_olcer.queue_free)
		hud.set_qte("")
	_olcer.label_text = GameState.tr_pad("UI_HGUN_RAM") + "  %d/%d" % [ram_good, RAM_NEED]
	_olcer.win = _ram_pay * 2.0
	_olcer.value = (ram_phase - 0.5) * 2.0


func _olcer_kaldir() -> void:
	if is_instance_valid(_olcer):
		_olcer.queue_free()
	_olcer = null


func _hint() -> void:
	if hud == null:
		return
	if state != "idle":
		return
	hud.set_qte(GameState.tr_pad("UI_HGUN_AIM") if loaded else GameState.tr_pad("UI_GUN_RELOAD"))


func _reload() -> void:
	state = "powder"
	_rt = 0.0
	hud.set_qte(tr("UI_HGUN_POWDER"))
	Audio.sfx("al", -10.5, 1.28)
	await get_tree().create_timer(T_POWDER, false).timeout
	if not active:
		return
	state = "ball"
	_rt = 0.0
	hud.set_qte(tr("UI_HGUN_BALL"))
	await get_tree().create_timer(0.3, false).timeout
	if not active:
		return
	Audio.sfx("harbi", -11.0, 0.93)        # gülle namluya düşer
	await get_tree().create_timer(T_BALL - 0.3, false).timeout
	if not active:
		return
	state = "ram"
	_rt = 0.0
	ram_phase = 0.0
	ram_good = 0
	_ram_kacan = 0
	_ram_pay = RAM_PAY


## Üst üste kaçıran takılıp kalmaz: üçüncü denemede yeşil bölge genişler, beşincide bir daha (tutan için aynı)
const RAM_PAY := 0.12
var _ram_pay := RAM_PAY
var _ram_kacan := 0

func _ram_stroke() -> void:
	var good := absf(ram_phase - 0.5) < _ram_pay
	_ram_kacan = 0 if good else _ram_kacan + 1
	if _ram_kacan >= 2:
		_ram_pay = 0.21 if _ram_kacan < 4 else 0.32
	Audio.sfx("harbi", -8.5 if good else -12.5, lerpf(1.0, 1.1 if good else 0.7, 0.35))
	if is_instance_valid(_olcer):
		_olcer.vur(good)
	if good:
		ram_good += 1
	ram_phase = 0.0                           # harbi geri çekilir; yanlış anda vuruş sayılmaz
	if ram_good >= RAM_NEED:
		loaded = true
		state = "idle"
		_hint()


## Doldurma görünümü: adım adım eller, boynuz, gülle ve harbi (oyun mantığı _reload/_ram_stroke'ta; burası yalnız gösterir)
func _load_anim(delta: float) -> void:
	_rt += delta
	var hl := HL_REST
	var hr := HR_REST
	var pour := _muz + Vector3(-0.17, 0.071, -0.1)
	var drop := _muz + Vector3(-0.02, 0.05, -0.12)
	_horn.visible = false
	_ball.visible = false
	for g: Node3D in _grains:
		g.visible = false
	match state:
		"powder":
			# Çantadan boynuzu alır, ağzın üstüne getirir, döker, geri koyar
			hl = _keys(_rt, [[0.0, HL_REST], [0.22, POUCH], [0.45, pour], [0.75, pour], [0.95, POUCH]])
			_horn.visible = _rt > 0.2 and _rt < 0.93
			# Boynuzun ucu: taşırken elin önünde, dökerken namlunun ağzının hemen üstünde
			var tilt := smoothstep(0.38, 0.5, _rt) * (1.0 - smoothstep(0.74, 0.84, _rt))
			var tip := (hl + Vector3(0.1, -0.02, -0.14)).lerp(_muz + Vector3(0, 0.012, -0.03), tilt)
			_aim_horn(hl, tip)
			if _rt > 0.48 and _rt < 0.76:
				for i in _grains.size():
					var k := fmod(_rt * 6.0 + i / float(_grains.size()), 1.0)
					var g: Node3D = _grains[i]
					g.visible = true
					g.position = tip.lerp(_muz + Vector3(0, 0, 0.02), k) + Vector3(sin(i * 2.3) * 0.004, 0, 0)
		"ball":
			# Çantadan gülleyi alır, ağzın üstünde bırakır: gülle namluya düşer
			hl = _keys(_rt, [[0.0, POUCH], [0.3, drop], [0.42, drop], [0.75, HL_REST]])
			# Gülle: model elde yumruğun serçe parmağı yanında (avuç içinde kalıp görünmüyordu), prosedürel elde parmak uçlarında
			var gofs := Vector3(0.03, 0.035, -0.08) if _rig_l == null else TUT_SOL - HL_REST + Vector3(0.0, -0.005, 0.045)
			if _rt < 0.36:
				_ball.visible = _rt > 0.05
				_ball.position = hl + gofs
			elif _rt < 0.5:
				_ball.visible = true
				_ball.position = (drop + gofs).lerp(_muz + Vector3(0, 0, 0.05), smoothstep(0.36, 0.5, _rt))
	# Harbi: sıkıştırırken namlunun ağzında, sıkıştırma evresiyle (ortada en dipte) inip çıkar; bitince yuvasına
	if state == "ram":
		_rod_k = move_toward(_rod_k, 1.0, delta / 0.35)
		var want := 0.5 - 0.5 * cos(ram_phase * TAU)
		_ram_depth = lerpf(_ram_depth, want, minf(delta * 18.0, 1.0))
	else:
		_rod_k = move_toward(_rod_k, 0.0, delta / 0.3)
		_ram_depth = lerpf(_ram_depth, 0.0, minf(delta * 10.0, 1.0))
	var at_muz := Vector3(_muz.x, _muz.y, _muz.z + 0.3 * _ram_depth - ROD_LEN * 0.5)
	var k := smoothstep(0.0, 1.0, _rod_k)
	_rod.position = ROD_STOW.lerp(at_muz, k) + Vector3(0, 0.07 * sin(PI * k), 0)
	if _rod_k > 0.0:
		hr = HR_REST.lerp(_rod.position + Vector3(0.0, 0.02, -ROD_LEN * 0.5 + 0.05), smoothstep(0.0, 0.6, _rod_k))
	var f := minf(delta * 16.0, 1.0)
	_hand_l.position = _hand_l.position.lerp(hl, f) if state != "powder" and state != "ball" else hl
	_hand_r.position = _hand_r.position.lerp(hr, f) if _rod_k <= 0.0 else hr
	_place_arms()


## Boynuzu kökü `base`ta, ucu `tip`te olacak biçimde yerleştir (tüfeğin yerelinde)
func _aim_horn(base: Vector3, tip: Vector3) -> void:
	var d := tip - base
	var ln := maxf(d.length(), 0.02)
	var zb := -d / ln
	var xb := Vector3.UP.cross(zb)
	xb = xb.normalized() if xb.length() > 0.01 else Vector3.RIGHT
	var yb := zb.cross(xb)
	_horn.transform = Transform3D(Basis(xb, yb, zb * ln * 1.08), base)


## Anahtar karelerden yumuşak geçiş: keys [[zaman, konum], ...]
static func _keys(t: float, keys: Array) -> Vector3:
	if t <= float(keys[0][0]):
		return keys[0][1]
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if t <= float(b[0]):
			var u := smoothstep(float(a[0]), float(b[0]), t)
			return (a[1] as Vector3).lerp(b[1], u)
	return keys[-1][1]


## G28b (DÜZELTME 6, KARARLARIM 5): model kol açıkken tüfeği tutan iki el oyuncunun kol modeli (HandRig, ölçekli
## _vm'nin DIŞINDA, _arms altında; ölçek 1). Top eller ve silindir kollar gizlenir. Sağ el kundağın bileğini sağdan sarar
## (avuç sola, parmaklar altından dolanır, başparmak kundak boyunca öne), sol el namlunun altında avuç yukarı. Parmaklar
## termos tutuşunda (6 cm silindire uydurulmuş). Doldururken eller eski yollarını izler (boynuz, harbi: kalan).
var _rig_l: HandRig
var _rig_r: HandRig
const P_SAG := [Vector3(0, 0, 1), Vector3(0.8, -0.6, 0), Vector3(0.6, 0.8, 0)]         # avuç çerçevesi (x, y, z), tüfek yereli
const P_SOL := [Vector3(0, 0, 1), Vector3(0.26, -0.966, 0), Vector3(-0.966, -0.26, 0)]  # sol el (aynalı: det −1)
const KOL_SAG := Vector3(0.35, -0.3, 0.9)
const P_HARBI := P_SAG      # harbiyi kundak gibi sağdan sarar: başparmak yukarıda, bilek oyuncuya dönük
const KOL_HARBI := Vector3(0.5, 0.42, 0.754)      # ön kol sağ alta, oyuncuya doğru iner (yatay gelince ekranın sağını kaplıyordu)
const KIVRIM_HARBI := -78.0      # parmaklar ince çubuğun çevresine kapanır (kundağı tutan açık el çubuğa değmiyordu)
const HARBI_TUT := 0.16      # el harbinin ucundan bu kadar aşağıda (m): en yukarıda da kadrajda kalır, dipte namlunun ağzına değer
const KOL_SOL := Vector3(-0.3, -0.5, 0.8)
const TUT_SAG := Vector3(0.007, -0.055, 0.27)   # kundağın bileği (sağ elin tuttuğu nokta; model kundağın kesit ortası)
const TUT_SOL := Vector3(0.007, -0.01, -0.22)    # ön kundak (namlu altı; model kesitinin ortası: avuç altta, parmaklar sağdan sarar)


func _model_eller() -> void:
	if player == null or not GModel.acik():
		return
	var ad := player._kol_adi()
	if ad == "":
		return
	for i in 2:
		var r := HandRig.new()
		r.kol = ad
		if i == 0:
			r.scale = Vector3(-1, 1, 1)
		_arms.add_child(r)
		if not r.model_mi():
			r.queue_free()
			return
		r.pose("thermos")
		if i == 0:
			_rig_l = r
		else:
			_rig_r = r
	for h: Node3D in [_hand_l, _hand_r]:
		for c in h.get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).visible = false
	for c in _arms.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false


func _model_eller_yerles() -> void:
	if _rig_r == null or not is_instance_valid(_rig_r):
		return
	var vb := _vm.global_transform.basis.orthonormalized()
	var ab := _arms.global_transform.basis.orthonormalized().inverse()
	var A := ab * vb
	for i in 2:
		var r: HandRig = _rig_l if i == 0 else _rig_r
		var pc: Array = P_SOL if i == 0 else P_SAG
		var P := A * Basis(pc[0], pc[1], pc[2])
		var hn: Node3D = _hand_l if i == 0 else _hand_r
		var rest: Vector3 = HL_REST if i == 0 else HR_REST
		var tut: Vector3 = TUT_SOL if i == 0 else TUT_SAG
		# el dinlenme yerindeyken tüfeğin tutma noktası; doldururken el düğümünü izler
		var yerel := hn.position + (tut - rest)
		var kol := KOL_SOL if i == 0 else KOL_SAG
		if i == 1 and _rod_k > 0.0:
			# Harbide: yumruk çubuğu üstten sarar, ön kol sağ alttan bileğe gelir. El kundağı tutar gibi çevrili kalıyordu:
			# kolun ağzı boş, el kolun yanından kopuk çıkıyordu
			var e := smoothstep(0.0, 1.0, _rod_k)
			P = A * Basis(Basis(pc[0], pc[1], pc[2]).get_rotation_quaternion().slerp(Basis(P_HARBI[0], P_HARBI[1], P_HARBI[2]).get_rotation_quaternion(), e))
			kol = kol.lerp(KOL_HARBI, e)
			yerel = yerel.lerp(_rod.position + Vector3(0, 0, -ROD_LEN * 0.5 + HARBI_TUT), e)
			r.curl(lerpf(-45.0, KIVRIM_HARBI, e))
			r.set_meta("harbi", true)
		elif i == 1 and r.has_meta("harbi"):
			r.remove_meta("harbi")
			r.pose("thermos")
		var hedef := _arms.to_local(_vm.global_transform * yerel)
		r.yerlestir(P, A * kol, hedef)


## Önkollar: elden omuza doğru (ekranın altına ve geriye) 26 cm kol yeni
func _place_arms() -> void:
	if not is_instance_valid(_arms):
		return
	if _rig_r != null and is_instance_valid(_rig_r):
		_model_eller_yerles()
		return
	var cam := player.camera
	# Önkol elden aşağı ve biraz geriye iner (kameraya doğru uzansa ekranı kütük gibi kapatıyordu)
	var down := [Vector3(-0.3, -0.88, 0.36).normalized(), Vector3(0.3, -0.88, 0.36).normalized()]
	var hands := [_hand_l, _hand_r]
	for i in 2:
		var sl := _arms.get_child(i) as MeshInstance3D
		var h: Vector3 = cam.to_local((hands[i] as Node3D).global_position)
		var e: Vector3 = h + (down[i] as Vector3) * 0.27
		var d := h - e
		var ln := maxf(d.length() - 0.025, 0.01)
		var y := d.normalized()
		var x := y.cross(Vector3.FORWARD)
		x = x.normalized() if x.length() > 0.1 else Vector3.RIGHT
		var z := x.cross(y)
		sl.transform = Transform3D(Basis(x, y * ln, z), e + y * (ln * 0.5))


func _fire() -> void:
	state = "fire"
	loaded = false
	hud.set_qte("")
	# Horoz falyaya iner: fitil barutu tutuşturur, kısa cızırtı
	var serp := _vm.get_node_or_null("Serpentine") as Node3D
	if serp:
		var tw := serp.create_tween()
		tw.tween_property(serp, "rotation:x", deg_to_rad(-35.0), 0.12)
		tw.tween_property(serp, "rotation:x", 0.0, 0.3).set_delay(0.3)
	Audio.sfx("falya", -11.5, 1.28)
	_pan_flash()
	await get_tree().create_timer(0.25, false).timeout
	if not active:
		return
	# Test botu fitil yanarken yürüyen hedefe yeniden nişan alır (her dördüncü atışın bilerek sapması korunur). Önden
	# nişan kare süresine bağlıydı: yük altındaki makinede kareler uzayınca kurşun koşanın arkasına gidiyordu (20 ve
	# 26'nın tüfek testleri yalnız paralel koşuda 0 isabet).
	if GameState.autotest and is_instance_valid(_bot_shot) and alive_targets().has(_bot_shot):
		player.face(_bot_shot.global_position + Vector3(0, 1.15, 0))
		if shots % 4 == 3:
			player.camera.rotation.x += deg_to_rad(2.5)
	_bot_shot = null
	var spread := lerpf(HIP_SPREAD, AIM_SPREAD, _aim)
	var cam := player.camera
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var sw := _sway()
	dir = dir.rotated(cam.global_transform.basis.y, deg_to_rad(sw.x)).rotated(cam.global_transform.basis.x, deg_to_rad(sw.y))
	var ang := _rng.randf() * TAU
	var off := deg_to_rad(spread) * sqrt(_rng.randf())
	var side := cam.global_transform.basis.x * cos(ang) + cam.global_transform.basis.y * sin(ang)
	dir = (dir + side * tan(off)).normalized()
	_blast()
	shots += 1
	GameState.combat_add("gun_shots")
	var hit := _trace(from, dir)
	_kick = 1.0
	cam.rotation.x = clampf(cam.rotation.x + deg_to_rad(3.5), deg_to_rad(-85), deg_to_rad(85))
	Fx.trauma(0.3)
	if hit:
		hits += 1
		GameState.combat_add("gun_hits")
		Fx.hitstop(0.05)
		Audio.stinger("kill", -6.0)
		_down(hit)
	fired.emit(hit)
	await get_tree().create_timer(0.5, false).timeout
	if active:
		state = "idle"
		_hint()


## Işın: en yakın hedef (gövde ya da baş), arada duvar yoksa
func _trace(from: Vector3, dir: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := RANGE
	for n in alive_targets():
		for part: Array in [[1.15, HIT_R], [1.6, 0.25]]:
			var c := (n as Node3D).global_position + Vector3(0, part[0], 0)
			var along := (c - from).dot(dir)
			if along < 0.5 or along > best_d:
				continue
			if (from + dir * along).distance_to(c) <= float(part[1]):
				best = n
				best_d = along
	var space := player.get_world_3d().direct_space_state
	# Namlu kameranın 1,3 m önünde (siperden sarkarak). Görünmez sınır duvarları mermiyi durdurmaz.
	var ex: Array[RID] = [player.get_rid()]
	for _i in 6:
		var q := PhysicsRayQueryParameters3D.create(from + dir * 1.3, from + dir * (best_d if best else RANGE))
		q.exclude = ex
		q.collision_mask = 1
		var r := space.intersect_ray(q)
		if r.is_empty():
			break
		var col := r["collider"] as Node
		if col is CollisionObject3D and _invisible(col):
			ex.append((col as CollisionObject3D).get_rid())
			continue
		var mine := best != null and col != null and (best.is_ancestor_of(col) or col == best)
		if not mine:
			Vfx.dust(player.get_parent(), r["position"], 0.25)
			return null
		break
	if best == null:
		# Iska: hedefin arkasındaki yere toz
		var g := from + dir * 40.0
		if dir.y < -0.01:
			g = from + dir * minf(40.0, -from.y / dir.y)
		Vfx.dust(player.get_parent(), g, 0.25)
	return best


## Görünmez gövde (sınır duvarı, korkuluk): görünen bir ağı yok
func _invisible(col: Node) -> bool:
	for c in col.get_children():
		if c is VisualInstance3D and (c as VisualInstance3D).visible:
			return false
	return true


## Vurulan hedef: kendi tepkisi varsa o; yoksa atıcıdan uzağa geriye devrilir, bir süre yatar, kaybolur
func _down(n: Node3D) -> void:
	if n.has_meta("vuruldu"):      # Callable(atıcının yeri): düşmesini de kalkmasını da sahibi yönetir (SurCanli.hedefler)
		(n.get_meta("vuruldu") as Callable).call(player.global_position)
		return
	n.set_meta("gun_down", true)
	if n.has_method("shot"):
		n.call("shot", player.global_position)
		return
	if "rig" in n and n.get("rig") != null:
		n.get("rig").set("activity", "fall")
	var away := n.global_position - player.global_position
	away.y = 0.0
	var head := n.global_position + Vector3(0, 1.6, 0)
	var axis := n.global_transform.basis.x
	var sgn := 1.0
	var a := Basis(axis, deg_to_rad(85.0)) * (head - n.global_position)
	var b := Basis(axis, deg_to_rad(-85.0)) * (head - n.global_position)
	if a.dot(away) < b.dot(away):
		sgn = -1.0
	var tw := n.create_tween()
	tw.tween_property(n, "rotation", (Basis(axis, deg_to_rad(85.0) * sgn) * n.global_transform.basis).get_euler(), 0.45).set_ease(Tween.EASE_IN)
	tw.tween_interval(2.0)
	tw.tween_property(n, "visible", false, 0.0)


func _pan_flash() -> void:
	Alev.tava(_vm, Vector3(0.035, 0.05, 0.06))


## Namlu ağzı: kısa alev, ışık, yoğun beyaz barut dumanı (dünyada kalır, oyuncu içinden geçer)
func _blast() -> void:
	var world := player.get_parent() as Node3D
	var at := _muzzle.global_position
	var fwd := -player.camera.global_transform.basis.z
	Audio.sfx_at("tufek", at, 1.5, 1.05)
	blast_fx(world, at, fwd, 99.0, 0.55)


## Namlu ağzı (oyuncu ve düşman tüfekçisi): kısa ışık, yoğun beyaz barut dumanı. sound_db 99: ses yok.
static func blast_fx(world: Node3D, at: Vector3, fwd: Vector3, sound_db := -6.0, alev_boy := 0.75, bulut := 0.0) -> void:
	if sound_db < 50.0:
		Audio.sfx_at("tufek", at, sound_db + 7.0)
	var l := OmniLight3D.new()
	l.light_color = Color("ffb050")
	l.light_energy = 4.0
	l.omni_range = 8.0
	world.add_child(l)
	l.global_position = at
	var lt := l.create_tween()
	lt.tween_property(l, "light_energy", 0.0, 0.15)
	lt.tween_callback(l.queue_free)
	Alev.namlu(world, at, fwd, alev_boy)
	# Duman namlunun önünde açılır, yükselip yana dağılır (gözün önünü bir an örter ama kapatmaz)
	# Başkasının tüfeğinde duman ince: yakından ateş edince ekranın yarısını 1,5 sn örtüyor, dövüş görünmüyordu
	if bulut > 0.0:
		Vfx._burst(world, at + fwd * 0.5, 14, Vfx.puf(0.07), Vfx._grad([Color(0.92, 0.9, 0.86, 0.26), Color(0.8, 0.78, 0.74, 0.12), Color(0.8, 0.8, 0.78, 0.0)]),
			1.3, Vector2(1.2, 4.0), 14.0, Vector3(0.5, 0.6, 0), Vector2(0.7, 1.9), fwd)
		Vfx._burst(world, at + fwd * 0.25, 9, Vfx.puf(0.11 * bulut), Vfx._grad([Color(0.93, 0.91, 0.87, 0.34), Color(0.82, 0.8, 0.76, 0.18), Color(0.8, 0.8, 0.78, 0.0)]),
			2.2, Vector2(0.25, 0.9), 40.0, Vector3(0.35, 0.3, 0), Vector2(0.8, 2.0), fwd)
		return
	var puff := Vfx.puf(0.08)
	Vfx._burst(world, at + fwd * 1.2, 30, puff, Vfx._grad([Color(0.92, 0.9, 0.86, 0.32), Color(0.8, 0.78, 0.74, 0.2), Color(0.8, 0.8, 0.78, 0.0)]),
		2.2, Vector2(1.5, 5.0), 16.0, Vector3(0.4, 0.5, 0), Vector2(0.8, 2.4), fwd)


# ---------------------------------------------------------------- bot

func _bot(delta: float) -> void:
	if player.frozen and state == "idle":
		return
	match state:
		"idle":
			if not loaded:
				_reload()
				return
			# Mazgaldakilerden yalnız yeni belireni (siperin ardına çökmeden vurulabilecek olanı) seç
			var list := alive_targets().filter(func(n): return float(n.get_meta("up_t", 0.0)) < 0.9)
			if list.is_empty():
				_bot_target = null
				return
			if _bot_target == null or not list.has(_bot_target):
				_bot_target = list[0]
				for n in list:
					if (n as Node3D).global_position.distance_to(player.global_position) < _bot_target.global_position.distance_to(player.global_position):
						_bot_target = n
				_bot_wait = 0.7
				_bot_prev = Vector3.INF
			# Nişan: gövdeye; her dördüncü atışta bilerek 2,5° sapma (ıska yolu da denensin)
			# Koşan hedefe fitil gecikmesi kadar önden nişan
			var c := _bot_target.global_position + Vector3(0, 1.15, 0)
			var vel := Vector3.ZERO
			if _bot_prev != Vector3.INF and delta > 0.0:
				vel = (_bot_target.global_position - _bot_prev) / delta
			_bot_prev = _bot_target.global_position
			player.face(c + vel * 0.27)
			_bot_wait -= delta
			if _bot_wait <= 0.0 and _aim > 0.95:
				if shots % 4 == 3:
					player.camera.rotation.x += deg_to_rad(2.5)
				_bot_shot = _bot_target
				_fire()
				_bot_target = null
				_bot_prev = Vector3.INF
		"ram":
			# İyi bölmenin (0,38-0,62) içinde vurur. Eskiden yalnız 0,45-0,55'te vuruyordu: yük altındaki makinede kare
			# başına 0,1'den fazla ilerleyen işaret bu dar aralığı atlıyor, doldurma uzayıp koşanlar kaçıyordu
			# (26 ve 20'nin tüfek testleri yalnız paralel koşuda düşüyordu)
			if ram_phase > 0.4 and ram_phase < 0.62:
				_ram_stroke()

