class_name CannonCrew
extends Node3D
## Topu ELLE doldur, gerçekten nişan al, ateşle (kuşatmanın top bölümleri: 17o, 18b, 20o).
##   1) Barut fıçısından torba al (E) → namluya götür, sür (E): torba namluya kayar, toz çıkar.
##   2) Tapa (saman) ve 3) gülle (ağır: yavaş yürürsün) aynı şekilde.
##   4) Tokmağı al, namluda ritimle sıkıştır: işaret yeşildeyken E (3 iyi vuruş); tokmak içeri girip çıkar.
##   5) Topun arkasına geç, nişan al: fare / A-D yön, W-S yükseklik; namludan uzanan nişan çizgisi.
##   6) Ateş (E): fitil cızırdar, alev, duman, geri tepme, sarsıntı; gülle balistik uçar (yerçekimi), hedefe değerse
##      isabet, suya/yere düşerse sıçrama; "kısa / uzun / yandan N m" bilgisi. Sonuç GunDrill.fired(acc) ile gider.
## Otomatik testte adımlar kendiliğinden yapılır, nişan hedefe göre hesaplanır.
##
## Kurulum: pivot (muylu ekseni; namlu parçaları çocukları), muzzle (namlu ağzında, -Z dışarı bakar), yerler.

signal finished(acc: float)

const G := 9.8
const RAM_GOOD := 3
const ITEMS := ["powder", "wad", "ball"]

var player: Player
var hud: Node
var drill: GunDrill
var pivot: Node3D
var muzzle: Node3D
var recoil_node: Node3D          # geri teper (topun kökü)
var aim_spot := Vector3.ZERO      # nişan alırken oyuncunun durduğu yer (dünya)
var supplies := {}                # "powder" | "wad" | "ball" | "rammer" -> Vector3 (dünya)
var target: Callable              # () -> Vector3 hedefin şu anki yeri
var hit_radius := 6.0
var tolerance := 30.0             # bu kadar ıskada doğruluk 0
## Usta nişanı kendi alır, Tolga yalnız doldurur (28o: Edirne'de deneme güllesi kısa düştüyse Urban nişanı bırakmaz)
var master_aims := false
var ground_y := 0.0               # güllenin düştüğü düzlem (deniz / zemin)
var load_radius := 2.8
var yaw_limit := 25.0
var pitch_min := -6.0
var pitch_max := 28.0
var design_elev := 9.0            # doğru atış yaklaşık bu yükseklikte olsun: hız buna göre ayarlanır
var power := 1.0                  # barut miktarı (18b: az barut = kısa atış)
## Gülle kamerası: ateşte kamera gülleyi ağır çekimde hedefe kadar izler, düştüğü yeri gösterir, sonra oyuncuya döner
var ball_cam := false
var _bcam: Camera3D
var aim_back := 4.2               # nişan alırken göz namlu ağzının bu kadar gerisinde
var aim_side := 0.7               # ... ve namlu ekseninin bu kadar sağında (büyük topta namlu görüşü kapatmasın)
var spawn: Array = []             # sahnede görünür karşılığı olmayan malzemeler: bunlar için model konur
var hoist_prompt := ""            # boş değilse gülle elle taşınmaz: namlu ağzında E basılı tutulur, makara indirir (34o)
var hoist_time := 2.5
var ram_needed := RAM_GOOD        # tokmakta gereken iyi vuruş (34o: büyük gülle sıkışırsa 6)
var on_aim: Callable             # nişana geçilince (ör. siperlik kalkar: sur görünsün)
var before_fire: Callable         # ateşten hemen önce (ör. Urban'ın topunda ahşap siper indirilir)
var after_fire: Callable

var state := "idle"               # powder | wad | ball | ram | aim | fly | done | idle
var carrying := ""
var last_impact := Vector3.INF
var feedback := ""                # ekrandaki kısa bilgi (erken/geç, kısa/uzun)
var _feedback_t := 0.0
var ram_phase := 0.0
var ram_good := 0
var yaw := 0.0                    # derece, dinlenmeye göre
var elev := 0.0                   # derece, yatayla
var speed := 60.0
var _held: Node3D
var _two_hands := false           # G28: taşınan şey iki elde (hold_both)
var _ram_tw: Tween
var _ram_p0 := Vector3.INF        # G28: eldeki harbinin dinlenme yeri (vuruşlar üst üste binmesin)
var _rammer_prop: Node3D
var _marker: MeshInstance3D
var _sight: MeshInstance3D
var _ball: Node3D
var _vel := Vector3.ZERO          # ateşteki hız (uçuş kapalı biçimde: _ball_at)
var _p0 := Vector3.ZERO           # ateşteki konum (namlunun ağzı)
var _fly_t := 0.0
var _trail_t := 0.0
var _rest_fwd := Vector3.FORWARD
var _corr := Basis.IDENTITY
var _rest_pivot := Basis.IDENTITY
var _rest_root := Vector3.ZERO
var _aiming := false
var _cooldown := 0.0
var _hoist_t := 0.0
var _hoist_ball: Node3D
## Nişan: güllenin gerçekten düşeceği yer (uçuşla aynı fizik ve çarpışma) ve oraya giden yay
var predicted := Vector3.INF
var _land: MeshInstance3D
var _arc: MultiMeshInstance3D
var _pred_key := Vector3.INF
const ARC_DOTS := 36
var _pred_fire := Vector3.INF      # ateş anındaki öngörü (test: gerçek düşüşle karşılaştırılır)


func setup() -> void:
	_rest_pivot = pivot.global_basis
	_rest_fwd = (-muzzle.global_basis.z).normalized()
	_corr = Basis.looking_at(_rest_fwd, Vector3.UP).inverse() * _rest_pivot
	if recoil_node:
		_rest_root = recoil_node.position
	elev = rad_to_deg(asin(clampf(_rest_fwd.y, -1.0, 1.0)))
	# Ek donatı: sahnede olmayan malzemeler (barut fıçısı, gülle yığını, tapa sepeti), tokmak, hedef halkası
	for k in spawn:
		if supplies.has(k) and k != "rammer":
			_spawn_supply(k, supplies[k])
	if supplies.has("rammer"):
		# Tokmak sehpası: iki direk ve üst kiriş; tokmak kirişe yaslı
		var st := Node3D.new()
		get_parent().add_child(st)
		var rp: Vector3 = supplies["rammer"]
		st.global_position = Vector3(rp.x, _floor_y(rp) if player else rp.y, rp.z)
		for sx: float in [-0.45, 0.45]:
			Props.cyl(st, 0.05, 1.5, Vector3(sx, 0.75, 0.35), Color("5a4028"), Vector3.ZERO, 6)
		Props.cyl(st, 0.04, 1.1, Vector3(0, 1.45, 0.35), Color("5a4028"), Vector3(0, 0, 90), 6)
		_rammer_prop = _rammer_mesh()
		get_parent().add_child(_rammer_prop)
		_rammer_prop.global_position = supplies["rammer"] + Vector3(0, 1.4, 0)
		_rammer_prop.rotation = Vector3(deg_to_rad(15), 0, 0)
	_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.7
	_marker.mesh = tm
	_marker.material_override = Props.mat(Color("ffd060"), 1.2, false, "", false)
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	get_parent().add_child(_marker)
	_land = MeshInstance3D.new()
	var lt := TorusMesh.new()
	lt.inner_radius = 0.9
	lt.outer_radius = 1.0
	lt.rings = 32
	_land.mesh = lt
	var lmat := Props.mat(Color("ff7a30"), 2.5, false, "", false).duplicate() as StandardMaterial3D
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.albedo_color.a = 0.9
	lmat.no_depth_test = true            # dalga, tepe ya da namlu arkasında kalsa da görünsün
	lmat.render_priority = 10             # su yüzeyinden (saydam) sonra çizilir
	_land.material_override = lmat
	_land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land.visible = false
	get_parent().add_child(_land)
	_arc = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.12
	dot.height = 0.24
	dot.radial_segments = 6
	dot.rings = 3
	mm.mesh = dot
	mm.instance_count = ARC_DOTS
	_arc.multimesh = mm
	var amat := Props.mat(Color("ffd070"), 0.8, true, "", false).duplicate() as StandardMaterial3D
	amat.albedo_color.a = 0.55
	amat.render_priority = 10
	_arc.material_override = amat
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.visible = false
	get_parent().add_child(_arc)
	_sight = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, 40.0)
	_sight.mesh = bm
	var sm := Props.mat(Color("ffe6a0"), 1.5, true, "", false)
	sm.albedo_color.a = 0.35
	_sight.material_override = sm
	_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sight.visible = false
	get_parent().add_child(_sight)


## Doğru yüksekliği design_elev civarına oturtan namlu hızı (hedef uzaklığına göre).
func _tune_speed() -> void:
	var t: Vector3 = target.call()
	var m := muzzle.global_position
	var d := maxf(Vector2(t.x - m.x, t.z - m.z).length(), 5.0)
	var dy := t.y - m.y
	var th := deg_to_rad(design_elev)
	var den := 2.0 * cos(th) * cos(th) * (d * tan(th) - dy)
	speed = sqrt(G * d * d / den) if den > 0.1 else sqrt(G * d / sin(deg_to_rad(2.0 * maxf(design_elev, 5.0))))


## Top başındayken eldeki çanta eşyası cebe girer (sahibi: "topu doldururken elimizde bant çok saçma"); iş bitince çıkar
var _stowed := false


func _stow_hands(on: bool) -> void:
	if player == null or not is_instance_valid(player) or on == _stowed:
		return
	_stowed = on
	player.stow_hands(on)
	player.hand_tuck = on        # boş el kadrajdan iner (gülle ve tokmakta hold_both eli yine nesneye götürür)


func _exit_tree() -> void:
	_stow_hands(false)


func begin(p_power := 1.0) -> void:
	_stow_hands(true)
	power = p_power
	state = "powder"
	carrying = ""
	ram_good = 0
	yaw = 0.0
	_aiming = false
	last_impact = Vector3.INF
	_tune_speed()
	player.frozen = false
	player.speed_mult = 1.0
	_update_marker()
	if GameState.autotest:
		_auto.call_deferred()


func end() -> void:
	_stow_hands(false)
	state = "idle"
	_aiming = false
	if _held and is_instance_valid(_held):
		_held.queue_free()
	_held = null
	if player:
		_release_two()
		player.free_hold = Vector3.INF
	if _hoist_ball and is_instance_valid(_hoist_ball):
		_hoist_ball.queue_free()
	_hoist_ball = null
	_hoist_t = 0.0
	carrying = ""
	if _marker:
		_marker.visible = false
	if _land:
		_land.visible = false
		_arc.visible = false
	if _sight:
		_sight.visible = false
	if hud:
		hud.set_prompt("")
	if player:
		player.speed_mult = 1.0
	if _rammer_prop and supplies.has("rammer"):
		_rammer_prop.global_position = supplies["rammer"] + Vector3(0, 1.4, 0)
		_rammer_prop.rotation = Vector3(deg_to_rad(15), 0, 0)
		_rammer_prop.visible = true


func step_index() -> int:
	return ["powder", "wad", "ball", "ram", "aim"].find(state) if state in ["powder", "wad", "ball", "ram", "aim"] else 5


## Şu anki adımın açıklaması (GunDrill ekranda gösterir).
func hint() -> String:
	match state:
		"powder", "wad", "ball":
			if state == "ball" and hoist_prompt != "":
				return tr(hoist_prompt)
			if carrying == "":
				return tr("UI_CREW_TAKE_" + state.to_upper())
			return tr("UI_CREW_LOAD")
		"ram":
			if carrying != "rammer":
				return tr("UI_CREW_TAKE_RAMMER")
			return tr("UI_CREW_RAM") + "  %d/%d" % [ram_good, ram_needed]
		"aim":
			if _aiming:
				return tr("UI_CREW_AIM_KEYS")
			return tr("UI_CREW_GO_AIM")
	return ""


func _spot() -> Vector3:
	match state:
		"powder", "wad", "ball":
			if state == "ball" and hoist_prompt != "":
				return muzzle.global_position
			return muzzle.global_position if carrying != "" else supplies.get(state, muzzle.global_position)
		"ram":
			return muzzle.global_position if carrying == "rammer" else supplies.get("rammer", muzzle.global_position)
		"aim":
			return aim_spot
	return muzzle.global_position


func _update_marker() -> void:
	if _marker == null:
		return
	var on := state in ["powder", "wad", "ball", "ram", "aim"] and not _aiming
	_marker.visible = on
	if on:
		var sp := _spot()
		if sp.is_equal_approx(muzzle.global_position):
			# Namlu ağzının çevresinde halka (namlu eksenine dik)
			var fwd := -muzzle.global_basis.z
			_marker.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.42), muzzle.global_position + fwd * 0.05)
		else:
			_marker.global_transform = Transform3D(Basis.IDENTITY, Vector3(sp.x, _floor_y(sp) + 0.06, sp.z))
		if hud:
			hud.set_objective(hint(), sp + Vector3(0, 1.0, 0))


func _floor_y(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -6.0, 0))
	q.exclude = [player.get_rid()]
	var h := space.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else p.y


func _near(p: Vector3, r: float) -> bool:
	var e := player.global_position + Vector3(0, 1.0, 0)
	return Vector2(e.x - p.x, e.z - p.z).length() < r and absf(e.y - p.y) < 3.0


func _process(delta: float) -> void:
	if not crew.is_empty():
		_crew_tick()
	if _feedback_t > 0.0:
		_feedback_t -= delta
		if _feedback_t <= 0.0:
			feedback = ""
	_cooldown = maxf(0.0, _cooldown - delta)
	if state == "idle" or state == "done" or GameState.autotest:
		if state == "fly":
			_fly(delta)
		return
	if state == "fly":
		_fly(delta)
		return
	if _marker and _marker.visible and not _spot().is_equal_approx(muzzle.global_position):
		_marker.rotate_y(delta * 1.5)
	var pressed := Input.is_action_just_pressed("interact") and _cooldown <= 0.0
	if state == "ball" and hoist_prompt != "":
		var near_h := _near(muzzle.global_position, load_radius + 1.0)
		hud.set_prompt(("[E] " + tr(hoist_prompt)) if near_h else "")
		if near_h and Input.is_action_pressed("interact"):
			_hoist(delta)
		if drill:
			drill.queue_redraw()
		return
	match state:
		"powder", "wad", "ball":
			if carrying == "":
				var sp: Vector3 = supplies.get(state, muzzle.global_position)
				var near := _near(sp, 2.0)
				hud.set_prompt(("[E] " + tr("UI_CREW_TAKE_" + state.to_upper())) if near else "")
				if near and pressed:
					_take(state)
			else:
				var near := _near(muzzle.global_position, load_radius)
				hud.set_prompt(("[E] " + tr("UI_CREW_LOAD")) if near else "")
				if near and pressed:
					_load()
		"ram":
			if carrying != "rammer":
				var sp: Vector3 = supplies.get("rammer", muzzle.global_position)
				var near := _near(sp, 2.0)
				hud.set_prompt(("[E] " + tr("UI_CREW_TAKE_RAMMER")) if near else "")
				if near and pressed:
					_take("rammer")
			else:
				var near := _near(muzzle.global_position, load_radius)
				ram_phase = fmod(ram_phase + delta * 0.9, 1.0) if near else 0.0
				hud.set_prompt("" if near else "[E] " + tr("UI_CREW_LOAD"))
				if near and pressed:
					_ram_stroke()
		"aim":
			if master_aims:
				pass                       # usta nişan alıyor (_master_shot)
			elif not _aiming:
				var near := _near(aim_spot, 1.8)
				hud.set_prompt(("[E] " + tr("UI_CREW_GO_AIM")) if near else "")
				if near and pressed:
					_start_aim()
			else:
				var yi := Input.get_axis("move_left", "move_right")
				var pi := Input.get_axis("move_back", "move_forward")
				yaw = clampf(yaw - yi * 14.0 * delta, -yaw_limit, yaw_limit)
				elev = clampf(elev + pi * 7.0 * delta, pitch_min, pitch_max)
				_apply_aim()
				if pressed or Input.is_action_just_pressed("sword_attack"):
					_fire()
	if drill:
		drill.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if state == "aim" and _aiming and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		yaw = clampf(yaw - m.relative.x * 0.06, -yaw_limit, yaw_limit)
		elev = clampf(elev - m.relative.y * 0.04, pitch_min, pitch_max)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- taşıma ve doldurma

func _take(item: String) -> void:
	carrying = item
	_cooldown = 0.2
	Audio.sfx("land_pot", -12.0, 1.2)
	if item == "rammer":
		if _rammer_prop:
			_rammer_prop.visible = false
		_held = _rammer_mesh()
		player.camera.add_child(_held)
		_held.position = Vector3(0.1, -0.45, -0.9)
		_held.rotation = Vector3(deg_to_rad(-70), deg_to_rad(10), 0)
		player.free_hold = Vector3(-0.02, -0.36, -0.62)        # sol el tokmağın sapında (kameraya asılı duruyordu)
	else:
		_held = _item_mesh(item)
		player.camera.add_child(_held)
		_held.position = Vector3(-0.06, -0.42, -0.8)
		player.free_hold = _held.position + Vector3(-0.07, 0.03, 0.06)   # sol el taşıdığını tutar
	player.speed_mult = 0.6 if item == "ball" else 1.0
	# G28 (DÜZELTME 25): model açıkken gülle ve harbi iki elle (Player.hold_both: sağ el de tutar, eller eşyanın
	# yerelindeki noktalarda ve onunla gider). Gülle göğüs önünde, harbi sapından iki yerden.
	if EsyaModel.acik() and item in ["ball", "rammer"]:
		_two_hands = true
		if item == "ball":
			_held.position = Vector3(0.0, -0.32, -0.64)
			player.hold_both(Vector3(-0.15, -0.02, 0.03), Vector3(0.15, -0.02, 0.03), _held)
		else:
			_held.position = Vector3(0.05, -0.22, -0.8)
			player.hold_both(Vector3(0, -0.12, 0), Vector3(0, -0.47, 0), _held)
	_update_marker()


## G28: iki el tutuşunu bırakır (yalnız biz başlattıysak).
func _release_two() -> void:
	if _two_hands and player and is_instance_valid(player):
		player.release_both()
	_two_hands = false


func _load() -> void:
	_release_two()
	var item := carrying
	carrying = ""
	_cooldown = 0.3
	player.speed_mult = 1.0
	var n := _held
	_held = null
	player.free_hold = Vector3.INF
	# Eldeki nesne dünyaya geçer ve namluya kayar
	var gp := n.global_position
	n.get_parent().remove_child(n)
	get_parent().add_child(n)
	n.global_position = gp
	var fwd := -muzzle.global_basis.z
	var tw := create_tween()
	tw.tween_property(n, "global_position", muzzle.global_position + fwd * 0.15, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "global_position", muzzle.global_position - fwd * 0.9, 0.3)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.6, 0.3)
	tw.tween_callback(n.queue_free)
	Audio.sfx("land_pot" if item != "ball" else "land_thud", -8.0, [0.8, 1.1, 0.7][ITEMS.find(item)])
	if item == "powder":
		Vfx.dust(get_parent(), muzzle.global_position + fwd * 0.3, 0.25)
	_advance()


func _ram_stroke() -> void:
	_cooldown = 0.15
	var good := ram_phase > 0.38 and ram_phase < 0.62
	var fwd := -muzzle.global_basis.z
	if not good:
		_say(tr("UI_CREW_EARLY") if ram_phase <= 0.38 else tr("UI_CREW_LATE"))
		Audio.sfx("kick_metal", -14.0, 1.4)
		return
	ram_good += 1
	_say(tr("UI_CREW_GOOD"))
	_update_marker()
	Audio.sfx("land_thud", -6.0, 0.9 + ram_good * 0.1)
	player.shake(0.12)
	# G28: model açıkken eldeki harbi kamera uzayında ileri sürülür ve geri çekilir (kopya yok; eller sapta onunla gider)
	# (son vuruşta eskisi gibi hemen biter)
	if _two_hands and _held:
		if ram_good >= ram_needed:
			_ram_done()
			return
		if _ram_p0 == Vector3.INF:
			_ram_p0 = _held.position
		var ax := (_held.basis * Vector3.UP).normalized()
		if _ram_tw and _ram_tw.is_valid():
			_ram_tw.kill()
		_ram_tw = create_tween()
		_ram_tw.tween_property(_held, "position", _ram_p0 + ax * 0.4, 0.15)
		_ram_tw.tween_property(_held, "position", _ram_p0, 0.25)
		return
	# Tokmak namluya girer, çıkar: eldeki tokmak o sırada namluda (elde ikinci bir tokmak duruyordu)
	if _held:
		_held.visible = false
		get_tree().create_timer(0.4, false).timeout.connect(func():
			if is_instance_valid(_held):
				_held.visible = true)
	var r := _rammer_mesh()
	get_parent().add_child(r)
	r.global_position = muzzle.global_position + fwd * 1.2
	r.look_at(muzzle.global_position - fwd * 2.0, Vector3.UP)
	r.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	var tw := create_tween()
	tw.tween_property(r, "global_position", muzzle.global_position - fwd * 0.4, 0.15)
	tw.tween_property(r, "global_position", muzzle.global_position + fwd * 1.2, 0.25)
	tw.tween_callback(r.queue_free)
	if ram_good >= ram_needed:
		_ram_done()


func _ram_done() -> void:
	if _ram_tw and _ram_tw.is_valid():
		_ram_tw.kill()
	_release_two()
	_ram_p0 = Vector3.INF
	if _held:
		_held.queue_free()
		_held = null
	player.free_hold = Vector3.INF
	carrying = ""
	if _rammer_prop:
		_rammer_prop.visible = true
	_advance()


## Makara: gülle namlu ağzının üstünden iner, ağza girer ve içeri kayar (E basılı tuttukça)
func _hoist(delta: float) -> void:
	var fwd := -muzzle.global_basis.z
	if _hoist_ball == null:
		_hoist_ball = _item_mesh("ball")
		get_parent().add_child(_hoist_ball)
		_hoist_ball.scale = Vector3.ONE * 2.2
		Audio.sfx("ship_haul", -8.0, 0.8)
	_hoist_t += delta
	var k := clampf(_hoist_t / hoist_time, 0.0, 1.0)
	var above := muzzle.global_position + fwd * 0.9 + Vector3(0, 2.6, 0)
	var mouth := muzzle.global_position + fwd * 0.6
	_hoist_ball.global_position = above.lerp(mouth, minf(k / 0.75, 1.0)).lerp(muzzle.global_position - fwd * 1.0, maxf((k - 0.75) / 0.25, 0.0))
	_hoist_ball.rotate_x(delta * 2.0)
	if k >= 1.0:
		_hoist_ball.queue_free()
		_hoist_ball = null
		_hoist_t = 0.0
		Audio.sfx("land_thud", -6.0, 0.7)
		_advance()


func _advance() -> void:
	match state:
		"powder": state = "wad"
		"wad": state = "ball"
		"ball": state = "ram"
		"ram": state = "aim"
	if drill:
		drill.step = step_index()
		drill.step_done.emit(state)
	_update_marker()
	if state == "aim" and master_aims and not GameState.autotest:
		_master_shot.call_deferred()


## Usta nişanı alır ve ateşler: namlu hedefe döner (oyuncu topun yanında kalır), kısa bir bekleyişten sonra ateş.
func _master_shot() -> void:
	hud.set_prompt("")
	if _marker:
		_marker.visible = false
	await get_tree().create_timer(0.05 if GameState.autotest else 0.9, false).timeout
	if state != "aim":
		return
	_solve_aim()
	_apply_aim()
	await get_tree().create_timer(0.05 if GameState.autotest else 1.1, false).timeout
	if state == "aim":
		_fire()


# ---------------------------------------------------------------- nişan ve atış

func _start_aim() -> void:
	if on_aim.is_valid():
		on_aim.call()
	_aiming = true
	player.frozen = true
	hud.set_prompt("")
	_marker.visible = false
	_sight.visible = true
	_apply_aim()


func _dir() -> Vector3:
	var flat := Vector3(_rest_fwd.x, 0, _rest_fwd.z).normalized().rotated(Vector3.UP, deg_to_rad(yaw))
	var e := deg_to_rad(elev)
	return (flat * cos(e) + Vector3.UP * sin(e)).normalized()


func _apply_aim() -> void:
	var d := _dir()
	pivot.global_basis = Basis.looking_at(d, Vector3.UP) * _corr
	if _sight:
		_sight.visible = false     # düz nişan çizgisi yanıltır (gülle düşer): yerine gerçek yay ve düşüş halkası
	_show_prediction()
	if _aiming:
		# Oyuncu topun arkasında; bakışı güllenin düşeceği yerde (namlu çizgisi değil: gülle o çizginin altına düşer)
		var flat := Vector3(d.x, 0, d.z).normalized()
		var eye := muzzle.global_position - flat * aim_back - flat.cross(Vector3.UP) * aim_side   # namlunun sağında: düşüş yeri namlunun ardında kalmaz
		player.global_position = Vector3(eye.x, _floor_y(eye) + 0.05, eye.z)
		player.face(predicted if predicted != Vector3.INF else muzzle.global_position + d * 60.0)


## Güllenin t anındaki yeri, kapalı biçimde (p0 + v0·t − ½·G·t²). Uçuş da öngörü de bunu izler: kare hızı ne olursa
## olsun gülle nişan halkasına düşer. Eskiden ikisi de hızı adım adım topluyordu (öngörü 1/30 sn'lik, uçuş karenin
## dörtte biri kadar adımla); 20 FPS'te 33o'da gülle halkanın 2,8 m ötesine düştü (WARN_CREW_PREDICT).
func _ball_at(p0: Vector3, v0: Vector3, t: float) -> Vector3:
	return p0 + v0 * t + Vector3(0, -0.5 * G * t * t, 0)


## Güllenin yolu, uçuştaki gibi (_fly): aynı yay, aynı çarpışma. Dönüş: [yay noktaları, düşüş noktası].
func _predict() -> Array:
	var d := _dir()
	var p0 := muzzle.global_position + d * 0.7
	var v0 := d * speed * power
	var pos := p0
	var pts: Array = [pos]
	var space := get_world_3d().direct_space_state
	var dt := 1.0 / 30.0
	var t := 0.0
	while t < 12.0:
		var nxt := _ball_at(p0, v0, t + dt)
		var q := PhysicsRayQueryParameters3D.create(pos, nxt)
		q.exclude = [player.get_rid()]
		var h := space.intersect_ray(q)
		var guard := 0
		while not h.is_empty() and h["collider"] is Node and (h["collider"] as Node).has_meta("ball_through") and guard < 4:
			q.exclude = q.exclude + [(h["collider"] as CollisionObject3D).get_rid()]
			h = space.intersect_ray(q)
			guard += 1
		if not h.is_empty():
			pts.append(h["position"])
			return [pts, h["position"]]
		if nxt.y <= ground_y:
			var k := (pos.y - ground_y) / maxf(pos.y - nxt.y, 0.001)
			var g := pos.lerp(nxt, clampf(k, 0.0, 1.0))
			pts.append(g)
			return [pts, g]
		pos = nxt
		pts.append(pos)
		t += dt
	return [pts, pos]


func _show_prediction() -> void:
	if _land == null:
		return
	var on := _aiming and state == "aim"
	_land.visible = on
	_arc.visible = on
	if not on:
		predicted = Vector3.INF
		return
	var key := Vector3(yaw, elev, power)
	if key == _pred_key and predicted != Vector3.INF:
		return
	_pred_key = key
	var r: Array = _predict()
	var pts: Array = r[0]
	predicted = r[1]
	_land.global_transform = Transform3D(Basis.from_scale(Vector3(hit_radius, 1.0, hit_radius)), predicted + Vector3(0, 0.25, 0))
	# Yay: noktalar eşit aralıkla seçilir; namlunun hemen önü boş (göz önünde kalabalık etmesin)
	var n := pts.size()
	for i in ARC_DOTS:
		var k := lerpf(0.12, 1.0, float(i) / (ARC_DOTS - 1))
		var p: Vector3 = pts[mini(int(k * (n - 1)), n - 1)]
		_arc.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.6, 2.2, k)), p))


func _fire() -> void:
	state = "fly"
	_aiming = false
	_sight.visible = false
	_show_prediction()
	hud.set_prompt("")
	if drill:
		drill.step = 5
		drill.queue_redraw()
	if before_fire.is_valid():
		await before_fire.call()
	var fuse := Props.ball(get_parent(), 0.08, Vector3.ZERO, Color("ffd060"), Vector3.ONE, 6, 4.0)
	fuse.global_position = pivot.global_position + Vector3(0, 0.5, 0) - _dir() * 0.8
	Audio.sfx("fuse_burn", -6.0)
	await get_tree().create_timer(0.55, false).timeout
	fuse.queue_free()
	var d := _dir()
	# Az barut: daha kısık, daha tiz patlama (18B'de iki barut miktarı aynı duyuluyordu)
	Audio.sfx("cannon", lerpf(-7.0, 0.0, clampf(power, 0.0, 1.0)), lerpf(1.3, 1.0, clampf(power, 0.0, 1.0)))
	Vfx.explosion(get_parent(), muzzle.global_position + d * 2.2 + Vector3(0, 0.6, 0), 0.55)
	Vfx.dust(get_parent(), muzzle.global_position + d * 4.0 + Vector3(0, 1.5, 0), 0.5)
	player.shake(0.9)
	Fx.fov_punch(5.0, 0.35)
	Fx.edge(Color("fff0c8"), 0.35, 0.3)
	Audio.stinger("cannon", -5.0)
	if recoil_node:
		var back := -Vector3(d.x, 0, d.z).normalized() * 0.7
		var tw := create_tween()
		tw.tween_property(recoil_node, "position", _rest_root + recoil_node.get_parent().global_basis.inverse() * back, 0.08)
		tw.tween_property(recoil_node, "position", _rest_root, 1.4).set_trans(Tween.TRANS_SINE)
	_pred_fire = _predict()[1]
	_ball = _ball_node(get_parent(), 0.2, Color("2a2624"))
	_trail_t = 0.0
	_ball.global_position = muzzle.global_position + d * 0.7
	_vel = d * speed * power
	_p0 = _ball.global_position
	_fly_t = 0.0
	if ball_cam:
		_bcam = Camera3D.new()
		_bcam.fov = 58.0
		get_parent().add_child(_bcam)
		# Ağzın parlamasının dışında: yandan ve yukarıdan başlar
		_bcam.global_position = _ball.global_position - d * 3.0 + Vector3(0, 3.0, 0) - d.cross(Vector3.UP).normalized() * 3.0
		_bcam.look_at(_ball.global_position)
		_bcam.current = true
		# Uçuş ağır çekimde (test hızında kısa: botun akışı bozulmasın)
		if not GameState.autotest or GameState.flags.get("trailer", false):
			Fx.slowmo(0.5, 1.8, 0.4)


func _fly(delta: float) -> void:
	if _ball == null:
		return
	# Alt adımlarla ilerle (hızlı gülle hedefin içinden geçmesin)
	var n := 4
	for i in n:
		var dt := delta / n
		var from := _ball.global_position
		_fly_t += dt
		_ball.global_position = _ball_at(_p0, _vel, _fly_t)
		var t: Vector3 = target.call()
		# Duvar, zemin, gemi gövdesi: katı bir şeye çarptıysa orada durur
		var q := PhysicsRayQueryParameters3D.create(from, _ball.global_position)
		q.exclude = [player.get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		# Oyuncuyu alanda tutan görünmez duvarlar gülleyi durdurmaz
		while not h.is_empty() and h["collider"] is Node and (h["collider"] as Node).has_meta("ball_through"):
			q.exclude = q.exclude + [(h["collider"] as CollisionObject3D).get_rid()]
			h = get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty():
			_ball.global_position = h["position"]
			_impact(_ball.global_position.distance_to(t) < hit_radius * 1.5)
			return
		# Adım boyunca en yakın nokta: düşük kare hızında bir alt adım 4 m'yi buluyor, gülle hedefin içinden geçip
		# ötesine düşüyordu (8 FPS'te 34O isabetli atış ıska sayılıyordu)
		var near := Geometry3D.get_closest_point_to_segment(t, from, _ball.global_position)
		if near.distance_to(t) < hit_radius:
			_ball.global_position = near
			_impact(true)
			return
		if _ball.global_position.y <= ground_y or _fly_t > 12.0:
			# Zemine düştüğü yer: bu adımın zemini kestiği nokta (öngörü de öyle hesaplar; adımın sonu zeminin altındaydı)
			if _ball.global_position.y < ground_y and from.y > ground_y:
				_ball.global_position = from.lerp(_ball.global_position, (from.y - ground_y) / (from.y - _ball.global_position.y))
			_impact(false)
			return
	if _bcam and _ball:
		# Güllenin arkasından, biraz yukarıdan: hedef sur kadrajın ortasında büyür
		var vdir := _vel.normalized()
		var want := _ball.global_position - Vector3(vdir.x, 0, vdir.z).normalized() * 6.5 + Vector3(0, 1.8, 0)
		_bcam.global_position = _bcam.global_position.lerp(want, clampf(delta * 12.0, 0.0, 1.0))
		_bcam.look_at(_ball.global_position + Vector3(vdir.x, 0, vdir.z) * 4.0)
	# İz: gülle arkasında sönen duman benekleri (uzakta da görünsün)
	_trail_t -= delta
	if _trail_t <= 0.0 and _ball:
		_trail_t = 0.04
		var puff := Props.ball(get_parent(), 0.22, Vector3.ZERO, Color("d8d4cc"), Vector3.ONE, 5)
		puff.global_position = _ball.global_position
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := puff.create_tween()
		tw.tween_property(puff, "scale", Vector3.ONE * 2.2, 0.9)
		tw.parallel().tween_property(puff, "position:y", puff.position.y + 0.8, 0.9)
		tw.tween_callback(puff.queue_free)


func _impact(hit: bool) -> void:
	var p := _ball.global_position
	_ball.queue_free()
	_ball = null
	last_impact = p
	var t: Vector3 = target.call()
	var miss := Vector2(p.x - t.x, p.z - t.z).length()
	if GameState.autotest or GameState.shots_dir != "":
		print("CREW impact hit=%s at=%s target=%s t=%.2f speed=%.1f elev=%.1f yaw=%.1f" % [hit, p.snapped(Vector3.ONE * 0.1), t.snapped(Vector3.ONE * 0.1), _fly_t, speed, elev, yaw])
	# Nişandaki düşüş halkası güllenin gerçek düşüşünü göstermeli (hedefe isabet yolu kesmediyse)
	if (GameState.autotest or GameState.shots_dir != "") and _pred_fire != Vector3.INF and not hit and p.distance_to(_pred_fire) > 2.0:
		print("WARN_CREW_PREDICT at=%s predicted=%s" % [p.snapped(Vector3.ONE * 0.1), _pred_fire.snapped(Vector3.ONE * 0.1)])
	var acc := 1.0 if hit else clampf(1.0 - (miss - hit_radius) / tolerance, 0.0, 0.8)
	if hit:
		_say(tr("UI_CREW_HIT"))
		# İsabet: kıymık ve toz patlaması, küçük alev
		Vfx.explosion(get_parent(), p, 0.7)
		Vfx.dust(get_parent(), p + Vector3(0, 0.5, 0), 1.0)
		Audio.sfx("explosion_small", -3.0)
		# İsabet anı ağır çekimde: güllenin vurduğu yer görülsün
		Fx.slowmo(0.35, 0.7, 0.4)
		Audio.stinger("kill", -4.0)
	else:
		# Kısa mı uzun mu yandan mı: namlu hattına göre
		var m := muzzle.global_position
		var to_t := Vector2(t.x - m.x, t.z - m.z)
		var to_p := Vector2(p.x - m.x, p.z - m.z)
		var along := to_p.dot(to_t.normalized()) - to_t.length()
		var side := absf(to_t.normalized().cross(to_p))
		if side > absf(along):
			_say(tr("UI_CREW_WIDE") % int(side))
		elif along < 0.0:
			_say(tr("UI_CREW_SHORT") % int(-along))
		else:
			_say(tr("UI_CREW_LONG") % int(along))
		if p.y <= ground_y + 0.5:
			_splash(Vector3(p.x, ground_y, p.z))
			Audio.sfx("splash", -2.0)
		else:
			Vfx.dust(get_parent(), p, 1.2)
			Audio.sfx("explosion_small", -6.0, 0.8)
	state = "done"
	if _bcam:
		_release_cam(p)
	await get_tree().create_timer(0.6 if not GameState.autotest else 0.05, false).timeout
	if after_fire.is_valid():
		after_fire.call()
	_stow_hands(false)
	finished.emit(acc)


## Gülle kamerası düştüğü yere bakarak biraz bekler (gerçek zamanla: ağır çekimden bağımsız), sonra oyuncunun gözüne döner.
func _release_cam(at: Vector3) -> void:
	var c := _bcam
	_bcam = null
	c.look_at(at)
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", c.global_position + (c.global_position - at).normalized() * 3.0 + Vector3(0, 1.2, 0), 1.3)
	await get_tree().create_timer(1.4 if not GameState.autotest or GameState.flags.get("trailer", false) else 0.05, true, false, true).timeout
	if is_instance_valid(player) and player.camera:
		player.camera.current = true
	if is_instance_valid(c):
		c.queue_free()


## Su sütunu: güllenin düştüğü yerde yükselip çöken beyaz su (uzaktan görünür).
func _splash(p: Vector3) -> void:
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.4
	cm.bottom_radius = 1.4
	cm.height = 1.0
	cm.radial_segments = 10
	col.mesh = cm
	col.material_override = Props.mat(Color("e8f2f8"), 0.6, false, "", false)
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(col)
	col.global_position = p
	col.scale = Vector3(1, 0.1, 1)
	var tw := col.create_tween()
	tw.tween_property(col, "scale", Vector3(1.2, 7.0, 1.2), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(col, "position:y", p.y + 3.5, 0.35)
	tw.tween_property(col, "scale", Vector3(2.2, 0.2, 2.2), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(col, "position:y", p.y, 0.9)
	tw.tween_callback(col.queue_free)
	Vfx.dust(get_parent(), p + Vector3(0, 0.5, 0), 1.2)


func _say(text: String) -> void:
	feedback = text
	_feedback_t = 1.6
	if drill:
		drill.queue_redraw()


# ---------------------------------------------------------------- otomatik test

func _auto() -> void:
	if GameState.flags.get("trailer", false):
		await _auto_paced()
		return
	for item in ITEMS:
		await get_tree().process_frame
		if item == "ball" and hoist_prompt != "":
			for i in 40:
				_hoist(hoist_time / 40.0)
				await get_tree().process_frame
			continue
		_take(item)
		_load()
	_take("rammer")
	for i in ram_needed:
		ram_phase = 0.5
		_ram_stroke()
	await get_tree().process_frame
	if master_aims:
		await _master_shot()
		return
	_start_aim()
	_solve_aim()
	_apply_aim()
	await get_tree().process_frame
	_fire()


## Fragman: bot adımları görünür hızda yapar (malzemeye yürür, alır, namluya taşır, sürer, tokmaklar, nişanı yavaşça
## alır, ateşler). Oyuncunun yürüyüşü kayarak (bot): yalnız fragman kaydında.
func _auto_paced() -> void:
	# Namlu ağzının yan önü (ağzın tam önünde kadrajı tunç kaplıyordu)
	var g := pivot.get_parent() as Node3D
	var mz := g.to_local(muzzle.global_position)
	var front := g.to_global(Vector3(2.7, 0.0, mz.z + 0.9))     # ağzın yanında (önündeki siperliğe bakmasın)
	for item in ITEMS + ["rammer"]:
		if item == "ball" and hoist_prompt != "":
			for i in 40:
				_hoist(hoist_time / 40.0)
				await get_tree().process_frame
			continue
		await _walk_to(supplies.get(item, front), 1.2)
		await _snap("%s_yigin" % item)
		_take(item)
		await _pause(0.12)
		await _snap("%s_tasi" % item)
		await _walk_to(front, 0.0, false)
		player.face(muzzle.global_position + Vector3(0, -0.3, 0))
		if item == "rammer":
			for i in ram_needed:
				ram_phase = 0.5
				_ram_stroke()
				if i == 0:
					await _pause(0.1)
					await _snap("rammer_vurus")
				await _pause(0.32)
		else:
			await _snap("%s_namlu" % item)
			_load()
			await _pause(0.4)
	if master_aims:
		await _master_shot()
		return
	await _walk_to(aim_spot, 0.0, false)
	_start_aim()
	var y0 := yaw
	var e0 := elev
	_solve_aim()
	var y1 := yaw
	var e1 := elev
	var t := 0.0
	while t < 0.9:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, t / 0.9)
		yaw = lerpf(y0, y1, k)
		elev = lerpf(e0, e1, k)
		_apply_aim()
	await _pause(0.3)
	await _snap("nisan")
	_fire()
	await _pause(0.7)
	await _snap("ates")


## G28 kanıt karesi (--flag=topsnap:KLASÖR, yalnız fragman botuyla): doldurmanın her adımında oyuncunun gözünden kare.
## Oyunda hiçbir şey yapmaz.
func _snap(name: String) -> void:
	var d := str(GameState.flags.get("topsnap", ""))
	if d == "":
		return
	DirAccess.make_dir_recursive_absolute(d)
	await RenderingServer.frame_post_draw
	var sc := get_tree().current_scene
	get_viewport().get_texture().get_image().save_png(d.path_join("%s_%s_%s.png" % [sc.name if sc else "top",
		"yeni" if EsyaModel.acik() else "eski", name]))


func _pause(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


## Oyuncuyu hedefin `stop` metre önüne yürütür ve hedefe döndürür (fragman botu). Topun ve kızağın içinden geçmez:
## yol topun yanındaki koridordan (topun yerelinde |x| 3,4) dolaşır; yürürken gittiği yöne, varınca hedefe bakar.
func _walk_to(at: Vector3, stop: float, face := true, look_y := NAN) -> void:
	var from := player.global_position
	var g := pivot.get_parent() as Node3D
	var a := g.to_local(from)
	var b := g.to_local(at)
	var flat := Vector3(at.x - from.x, 0, at.z - from.z)
	var dest := from + flat - flat.normalized() * stop if flat.length() > stop else from
	var d := g.to_local(dest)
	var pts: Array = []
	if absf(a.x) < 3.2 or absf(d.x) < 3.2 or signf(a.x) != signf(d.x):
		var side := signf(d.x if absf(d.x) > 0.3 else (a.x if absf(a.x) > 0.3 else 1.0))
		pts.append(g.to_global(Vector3(side * 3.4, a.y, a.z)))
		pts.append(g.to_global(Vector3(side * 3.4, a.y, d.z)))
	pts.append(dest)
	var ly := from.y + 1.15 if is_nan(look_y) else look_y
	var cur := from
	for p: Vector3 in pts:
		p.y = from.y
		var seg := Vector3(p.x - cur.x, 0, p.z - cur.z)
		if seg.length() < 0.05:
			continue
		if face:
			player.face(Vector3(p.x, ly, p.z) + seg.normalized() * 3.0)
		var tw := create_tween()
		tw.tween_property(player, "global_position", p, clampf(seg.length() / 7.0, 0.12, 1.0))
		await tw.finished
		cur = p
	# Bakış göz hizasına yakın (yerdeki malzemeye dik bakınca kadraj yalnız kaldırım oluyordu)
	if face:
		player.face(Vector3(at.x, ly, at.z))


## Hedefe düşecek yükseklik ve yönü sayısal olarak bul (otomatik test ve ipucu için).
func _solve_aim() -> void:
	var t: Vector3 = target.call()
	var m := muzzle.global_position
	var flat_t := Vector3(t.x - m.x, 0, t.z - m.z)
	var rest_flat := Vector3(_rest_fwd.x, 0, _rest_fwd.z).normalized()
	yaw = clampf(rad_to_deg(rest_flat.signed_angle_to(flat_t.normalized(), Vector3.UP)), -yaw_limit, yaw_limit)
	var best := elev
	var best_err := INF
	var e := pitch_min
	while e <= pitch_max:
		var v := speed * power
		var th := deg_to_rad(e)
		var d := flat_t.length()
		var vx := v * cos(th)
		var tt := d / maxf(vx, 0.1)
		var y := m.y + v * sin(th) * tt - 0.5 * G * tt * tt
		var err := absf(y - t.y)
		if err < best_err:
			best_err = err
			best = e
		e += 0.1
	elev = best


# ---------------------------------------------------------------- modeller

func _item_mesh(item: String) -> Node3D:
	var n := Node3D.new()
	match item:
		"powder":
			Props.cyl(n, 0.14, 0.32, Vector3.ZERO, Color("d8c8a0"), Vector3(90, 0, 0), 8)
			Props.cyl(n, 0.05, 0.08, Vector3(0, 0, 0.2), Color("8a6a40"), Vector3(90, 0, 0), 6)
		"wad":
			Props.cyl(n, 0.16, 0.12, Vector3.ZERO, Color("c8b060"), Vector3(90, 0, 0), 8)
		"ball":
			Props.ball(n, 0.13, Vector3.ZERO, Color("4a4846"), Vector3.ONE, 10)
	# G28: yeni modeller açıkken barut torbası, saman tapa ve taş gülle Tripo modeli (aynı kutu, köken ortada)
	if EsyaModel.acik():
		EsyaModel.degistir(n, ITEM_MODEL[item][0], ITEM_MODEL[item][1])
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## G28 model eşlemesi: [model, oturtma] (EsyaModel.degistir). Torba ağzı +Z'de (eski torbanın boynu), tapa ekseni Z.
const ITEM_MODEL := {
	"powder": ["esya_barut_torbasi", {"e": [Vector3(1, 0, 0), Vector3(0, 0, -1)], "k": Vector3(0, 0, 1), "y": "merkez"}],
	"wad": ["esya_tapa", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez",
		"kutu": AABB(Vector3(-0.16, -0.16, -0.14), Vector3(0.32, 0.32, 0.28))}],
	"ball": ["esya_gulle", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0), "y": "merkez"}],
}


func _rammer_mesh() -> Node3D:
	var n := Node3D.new()
	Props.cyl(n, 0.035, 2.6, Vector3(0, 0, 0), Color("7a5a38"), Vector3.ZERO, 6)
	Props.cyl(n, 0.13, 0.22, Vector3(0, 1.3, 0), Color("5a4028"), Vector3.ZERO, 10)
	# G28: harbi modeli (ana ekseni Y, tokmak başı +Y'de; boyu eski harbiyle aynı 2,71 m), sap ve baş iki ağ
	if EsyaModel.acik():
		# Kesit eski harbiyle aynı sınıfta: baş 18 cm, sap ≤ 9 cm (tekdüze ölçekte sap 16 cm kütük oluyordu; istem 4 cm)
		EsyaModel.degistir(n, "esya_harbi", {"ana": "y", "k": Vector3(1, 1, 1), "y": "merkez", "bol": 0.12,
			"kutu": AABB(Vector3(-0.09, -1.3, -0.09), Vector3(0.18, 2.71, 0.18))})
	return n


func _spawn_supply(kind: String, p: Vector3) -> void:
	var b := Node3D.new()
	get_parent().add_child(b)
	b.global_position = Vector3(p.x, _floor_y(p) if is_inside_tree() and player else p.y, p.z)
	match kind:
		"wad":
			Props.cyl(b, 0.35, 0.45, Vector3(0, 0.22, 0), Color("a8844a"), Vector3.ZERO, 10, 0.42)
			for k in 5:
				Props.cyl(b, 0.14, 0.1, Vector3(-0.15 + (k % 3) * 0.15, 0.48, -0.1 + (k / 3) * 0.2), Color("c8b060"), Vector3(90, 0, 0), 8)
		"powder":
			for k in 2:
				Props.cyl(b, 0.3, 0.7, Vector3(-0.35 + k * 0.7, 0.35, 0), Color("3a3028"), Vector3.ZERO, 10)
				Props.cyl(b, 0.31, 0.05, Vector3(-0.35 + k * 0.7, 0.55, 0), Color("6a6460"), Vector3.ZERO, 10)
			for k in 3:
				Props.cyl(b, 0.14, 0.3, Vector3(-0.3 + k * 0.3, 0.1, 0.5), Color("d8c8a0"), Vector3(90, k * 30, 0), 8)
		"ball":
			for k in 6:
				Props.ball(b, 0.2, Vector3(-0.22 + (k % 3) * 0.22, 0.2 + (k / 3) * 0.3, (k / 3) * 0.1), Color("4e4c4a"), Vector3.ONE, 8)
	if EsyaModel.acik():
		_supply_model(b, kind)


## G28: malzeme yığını modelle (yere oturur, eski yığının yerinde ve boyunda). Gülle: taş gülle yığını (G26b'nin
## ordugâhtaki yığını); barut: ağzı bağlı barut torbaları; tapa: hasır sepet ve içinde saman tapalar (tapa sepeti modeli yok).
func _supply_model(b: Node3D, kind: String) -> void:
	match kind:
		"ball":
			EsyaModel.degistir(b, "mekan2/gulle_yigini2", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0)})
		"powder":
			if EsyaModel.degistir(b, "esya_barut_torbasi", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0),
					"kutu": AABB(Vector3(-0.62, 0, -0.3), Vector3(0.55, 0.62, 0.55))}) == null:
				return
			# Yanına iki torba daha (yerde, biri yatık)
			for spec: Array in [[Vector3(0.25, 0, -0.05), 0.0, 0.5], [Vector3(0.05, 0, 0.5), 80.0, 0.42]]:
				var t := EsyaModel.kur("esya_barut_torbasi", AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.5, 0.5)),
					{"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0)})
				b.add_child(t)
				t.position = spec[0]
				t.rotation_degrees = Vector3(0, spec[1], 0)
				t.scale = Vector3.ONE * float(spec[2]) / 0.5
				if float(spec[1]) > 45.0:
					t.rotation_degrees = Vector3(0, spec[1], 90)
					t.position.y = 0.18 * float(spec[2]) / 0.5
		"wad":
			# Sepet eski yığının boyunda (0,58 m; kulpu dahil): uzaktan bakışı kapatmasın
			if EsyaModel.degistir(b, "esya_sepet", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0),
					"kutu": AABB(Vector3(-0.35, 0, -0.35), Vector3(0.7, 0.58, 0.7))}) == null:
				return
			# Sepetin içinde tapalar (ağızdan biraz taşar)
			for k in 3:
				var t := EsyaModel.kur("esya_tapa", AABB(Vector3(-0.09, -0.09, -0.08), Vector3(0.18, 0.18, 0.16)),
					{"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"})
				b.add_child(t)
				t.position = Vector3(-0.08 + k * 0.08, 0.2 + (k % 2) * 0.05, -0.04 + (k % 2) * 0.08)
				t.rotation_degrees = Vector3(90 if k % 2 == 0 else 0, k * 37, 0)


## Taş gülle (uçan, makaradaki): model açıkken esya_gulle, değilse bugünkü top.
func _ball_node(parent: Node3D, r: float, c: Color) -> Node3D:
	if EsyaModel.acik() and EsyaModel.var_mi("esya_gulle"):
		var n := EsyaModel.kur("esya_gulle", AABB(Vector3(-r, -r, -r), Vector3.ONE * r * 2.0),
			{"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0), "y": "merkez", "golge": true})
		parent.add_child(n)
		return n
	return Props.ball(parent, r, Vector3.ZERO, c, Vector3.ONE, 8)


# ---------------------------------------------------------------- yardımcı tayfa (yayma P0)
var crew: Array = []          # [{"who": Node3D, "role": String, "ball": Node3D}]
var _crew_ground: Callable
var _crew_state := "-"


## Yardımcı tayfa: NPC topçular oyuncu topu doldururken boş dikilmez. Roller sırayla dağıtılır:
##   "kepçe" (men[0]): namlunun yanında barut kepçesi; barut ve tapa adımında kepçe namluya uzanır, sonra dik tutulur.
##   "gülle" (men[1]): gülle yığınından bir sonraki gülleyi iki elle getirir, namlunun yanında bekler, nişanda yere koyar.
##   "manivela" (men[2]): topun kuyruğunda; nişanda manivelayla kuyruğu çevirir (iki el sırıkta, sırık topa dayalı).
##   men[3..] rollerin tekrarı. Ateşte herkes geri çekilir, sevinir.
## men: sahnede kurulu Person/Soldier'lar. ground: Callable(x, z) -> y (verilmezse topun zemin ışını).
## Örnek: top.add_crew([topcu1, topcu2, topcu3]) — setup()'tan sonra (muzzle, pivot kurulu olmalı).
func add_crew(men: Array, ground := Callable()) -> void:
	_crew_ground = ground if ground.is_valid() else func(x: float, z: float) -> float:
		return _floor_y(Vector3(x, muzzle.global_position.y + 1.0, z))
	var roles := ["kepçe", "gülle", "manivela"]
	for i in men.size():
		var w: Node3D = men[i]
		if w == null or not is_instance_valid(w):
			continue
		crew.append({"who": w, "role": roles[i % 3], "ball": null, "i": i})
	_crew_state = "-"
	_crew_tick()


## Tayfanın topa göre yerleri (dünya): [kepçe, gülle bekleme, manivela, gülle yığını].
func _crew_spots() -> Dictionary:
	var fwd := -muzzle.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP).normalized()
	var m := muzzle.global_position
	var bp := pivot.global_position if pivot else m - fwd * 1.5
	# Kepçeci namlu ağzının yanında, kepçe boyu (2 m) kadar ötede: kepçenin ucu ağızda, sapı elinde (gövdesine girmez)
	return {"kepçe": m - fwd * 0.3 + side * 1.85, "gülle": m - fwd * 1.0 - side * 1.15, "manivela": bp - fwd * 2.1 + side * 0.25,
		"pile": supplies.get("ball", bp - side * 2.2), "fwd": fwd, "side": side, "m": m, "bp": bp}


func _crew_tick() -> void:
	if state == _crew_state:
		return
	var prev := _crew_state
	_crew_state = state
	var sp := _crew_spots()
	var k := 0
	for c: Dictionary in crew:
		var w: Node3D = c["who"]
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var role: String = c["role"]
		var extra: Vector3 = (sp["side"] as Vector3) * 0.9 * int(int(c["i"]) / 3)      # tekrar eden roller yan yana
		k += 1
		match state:
			"powder", "wad", "ball":
				if role == "kepçe":
					_crew_go(w, (sp["kepçe"] as Vector3) + extra, sp["m"])
					var aim: Vector3 = (sp["m"] as Vector3) + (sp["fwd"] as Vector3) * 0.05 if state != "ball" else Vector3(0.25, 3.0, 0.6)
					_crew_tool(w, "powder_ladle", aim, state != "ball")
				elif role == "gülle":
					if prev in ["-", "idle", "done", "fly"]:
						_crew_fetch_ball(c, sp, extra)
				else:
					_crew_go(w, (sp["manivela"] as Vector3) + extra, sp["bp"])
					_crew_tool(w, "handspike", Vector3(0.0, 2.6, 0.8), false)
			"ram":
				if role == "kepçe":
					_crew_tool(w, "powder_ladle", Vector3(0.25, 3.0, 0.6), false)
			"aim":
				if role == "gülle" and c["ball"] != null:
					_crew_put_ball(c)
				elif role == "manivela":
					var tip: Vector3 = (sp["bp"] as Vector3) - (sp["fwd"] as Vector3) * 1.0 + Vector3(0, 0.25, 0)
					_crew_tool(w, "handspike", tip, true)
			"fly", "done":
				if role == "kepçe":
					_crew_tool(w, "powder_ladle", Vector3(0.25, 3.0, 0.6), false)
				if state == "fly":
					var em := "surprise" if k % 2 == 0 else "cheer"
					w.get_tree().create_timer(0.6 + 0.15 * k, false).timeout.connect(func():
						if is_instance_valid(w) and w.has_method("emote"):
							w.call("emote", em))


## Yürüyerek yerine gider, bakacağı yere döner.
func _crew_go(w: Node3D, to: Vector3, look: Vector3) -> void:
	if Vector2(w.global_position.x - to.x, w.global_position.z - to.z).length() > 0.3:
		Stage.walk_on_ground(w, to, _crew_ground, 1.6, look)
	else:
		Stage.face(w, look)


## Aleti ver (yoksa) ve iş noktasını ayarla: world true ise aim dünya noktası, değilse kişinin yerelinde (dik tutuş).
func _crew_tool(w: Node3D, kind: String, aim: Vector3, world: bool) -> void:
	var t: Node3D = null
	for c in w.find_children("Tool_" + kind, "Node3D", true, false):
		t = c
	if t == null and w.has_method("give_tool"):
		t = w.call("give_tool", kind, {"activity": "", "aim": aim, "aim_world": world})
	if t == null:
		return
	t.set_meta("tool_aim", aim)
	if world:
		t.set_meta("tool_aim_world", true)
	elif t.has_meta("tool_aim_world"):
		t.remove_meta("tool_aim_world")


## Gülle yığınına yürür, bir gülleyi iki elle göğsünün önüne alır (Stage.grip_hold), topun yanına gelip bekler.
func _crew_fetch_ball(c: Dictionary, sp: Dictionary, extra: Vector3) -> void:
	var w: Node3D = c["who"]
	var pile: Vector3 = sp["pile"]
	await Stage.walk_on_ground(w, pile + (sp["side"] as Vector3) * 0.7, _crew_ground, 1.5, pile)
	if not is_instance_valid(w) or not w.is_inside_tree():
		return
	var b := Node3D.new()
	b.name = "CrewBall"
	w.add_child(b)
	b.position = Vector3(0, 1.0, 0.36)
	Props.ball(b, 0.13, Vector3.ZERO, Color("3a3a3e"), Vector3.ONE, 10)
	if EsyaModel.acik():
		EsyaModel.degistir(b, "esya_gulle", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0), "y": "merkez"})
	c["ball"] = b
	Stage.grip_hold(w, b, [Vector3(-0.13, 0.0, 0.0), Vector3(0.13, 0.0, 0.0)], -1.0, 0.05, {"top": true})
	if state in ["powder", "wad", "ball", "ram"]:
		await Stage.walk_on_ground(w, (sp["gülle"] as Vector3) + extra, _crew_ground, 1.2, sp["m"])


## Getirdiği gülleyi topun yanına, yere bırakır (sonraki atış için).
func _crew_put_ball(c: Dictionary) -> void:
	var w: Node3D = c["who"]
	var b: Node3D = c["ball"]
	c["ball"] = null
	if not is_instance_valid(b):
		return
	Stage.grip_release(w)
	var gp := b.global_position
	b.reparent(get_parent())
	b.global_position = Vector3(gp.x, float(_crew_ground.call(gp.x, gp.z)) + 0.13, gp.z)
