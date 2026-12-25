extends Node3D
## Bölüm 24 (Osmanlı tarafı) — Alametler (Tolga · 22 ve 24 Mayıs 1453, ordugâh).
##
## 22 Mayıs gecesi ay tutulur (kanlı ay). Şehirde bu, "ay küçülünce şehir düşer" kehaneti diye okunur; ordugâhta
## da askerler tedirgindir. Tolga Aşçıbaşı Kadri'nin çorbasını ateş başlarına taşırken üç ateşteki askerlerle konuşur
## (ay bitmeden). Tespit: kanlı ay. 24 Mayıs: fırtına ve dolu ordugâhı döver; Tolga mutfak çadırlarının iplerini
## tutar (E basılı), rüzgâr sertleştikçe ip kayar.
##   24O.1 Üç ateş de sakinleşti · 24O.2 Ay geri geldi; kalan ateşleri derviş sakinleştirdi
## 10Z'de ziyafet menüsü kurulduysa (ch10z_menu) kazandaki çorba Tolga'nın seçtiğidir; 4b.3'te tutulmayı bir ay erken
## gören Tolga (eclipse_seen) onu ikinci kez görür.
##   --autotest[=late|thermos|tea|menu|eclipse]   (varsayılan: 24O.1)

const YOL := preload("res://scripts/acikdunya/yol.gd")
const FIRES := [Vector3(-12.0, 0.0, -2.0), Vector3(11.0, 0.0, -3.0), Vector3(-4.0, 0.0, 9.0)]
const ECLIPSE_TIME := 75.0
const TENTS := [Vector3(-33.0, 0.0, -13.0), Vector3(-33.5, 0.0, -5.5), Vector3(-33.0, 0.0, 2.0)]   # ordugâhın batı kenarı, mutfak ambarları
const HOLD_TIME := 2.2
const STORM_TIME := 40.0

var day: CampDay
var player: Player
var hud: Hud
var dervish: Person
var groups: Array = []          # [[Person, Person], ...]
var calmed: Array[bool] = [false, false, false]
var moon: SkyBody
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var _eclipse_t := 0.0
var tents: Array[Node3D] = []
var _tent_hold: Array[float] = [0.0, 0.0, 0.0]
var tent_state: Array[int] = [0, 0, 0]     # 0 bekliyor · 1 bağlandı · -1 uçtu
var _stakes: Array[Node3D] = []
var _rope_top: Array[Vector3] = []
var _rope_peg: Array[Vector3] = []
var _rope_loose: Array[Node3D] = []
var _rope_taut: Array[Node3D] = []
var _rope_knot: Array[Node3D] = []

var _gust: Array[float] = [0.0, 0.0, 0.0]
var _storm_t := 0.0
var rain: CPUParticles3D
var hail: CPUParticles3D
var _photo := ""
var _t := 0.0
## Kadri'deki termos (6a takası, docs/BRANCHING_V2.md §4): çorbayı sıcak tutar; mutfağa en yakın ateşe Kadri kendisi
## götürür, o ateş ay dönmeden sakinleşir
var kadri_fire := false
## Çantadaki termostan ateş başlarına dağıtılan bardaklar
var tea_cups := 0
var _menu_line := false        # 10Z'deki ziyafet çorbası kazanda (Kadri anar)
var _eclipse_again := false    # 4b.3'te bir ay erken görülen tutulma: Tolga ikinci kez görür
## Kadri'nin kazanından kâse tepsisi: Tolga'nın elinde (kameraya bağlı, 25'teki tepsi gibi); her ateşte bir kâse askere uzanır
var tray: Node3D
var _in_talk := false           # ateş başında konuşma ve seçim sürüyor (ay sayacı durur)
var _storm_snd: Node
var _bowls: Array[Node3D] = []


func _ready() -> void:
	GameState.snapshot(24)
	if GameState.autotest:
		match GameState.autotest_variant:
			"thermos":
				GameState.flags["given"] = {"thermos": "kadri"}      # 6a'da kaftanla takas
				GameState.bag.erase("thermos")
			"tea":
				if not "thermos" in GameState.bag:
					if GameState.bag.size() >= GameState.BAG_MAX:
						GameState.bag.pop_back()
					GameState.bag.append("thermos")
			"menu":
				GameState.flags["ch10z_menu"] = [2, 1, 1]        # 10Z: mercimek, yahni, zerde
				GameState.chapter_outcomes[10] = "10Z.1"
			"eclipse":
				GameState.flags["eclipse_seen"] = true           # 4b.3: tutulma Nisan'da görüldü
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	# Fırtına çadırları, kazıkları ve oyuncunun fırtınada başladığı yer: ordugâhın manzara çadırları buraya konmaz
	# (eskiden oyuncu bir çadırın kenarının içinde başlıyordu, kazıkların önü çadırlarla kapanıyordu)
	day = CampDay.al(self, {"avoid": [Rect2(-40.0, -18.0, 16.0, 25.0)], "gece": true})
	_build()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Stage.approach için zemin yüksekliği (ordugâh yamacı).
func _ground_y(x: float, z: float) -> float:
	return CampDay.height(x, z)


func _gy(p: Vector3) -> Vector3:
	return Vector3(p.x, CampDay.height(p.x, p.z), p.z)


func _build() -> void:
	for c in day.get_children():
		if c is SkyBody and (c as SkyBody).is_moon:
			moon = c
	# Ateş başlarında ikişer asker
	for i in FIRES.size():
		var g: Array = []
		for k in 2:
			# Ateşin iki yanındaki kütüğün önü (Mutfak.ates_basi): ordugâhın kendi oturanlarının içine oturmasınlar
			var a: float = [PI * 0.5, 0.0, PI * 0.75][i] + (1.32 if k == 1 else -1.32)
			var s := Person.new({"coat": [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][(i + k) % 3], "pants": Color("e8e0d0"),
				"hat": "bork" if k == 0 else "turban", "mustache": true, "beard": k == 1, "skin": Color("d9a07a")})
			s.set_meta("no_talk", true)
			s.set_meta("gderi_tip", "osm_asker")      # 0.99.137: kadro modeli tipi (sarıklı ateş başı askeri tipsizdi)
			if k == 0:
				s.set_meta("spk", "SPK_SOLDIER")    # ateş başında konuşan (oyuncu ona döner)
			s.position = _gy((FIRES[i] as Vector3) + Vector3(cos(a), 0, sin(a)) * 1.3)
			_turn(s, FIRES[i])
			add_child(s)
			s.set_activity("sit_ground")
			g.append(s)
		groups.append(g)
		Props.interactable(self, "fire_%d" % i, Vector3(3.2, 1.6, 3.2), _gy(FIRES[i]) + Vector3(0, 0.8, 0))
		var snd := Node3D.new()
		add_child(snd)
		snd.position = _gy(FIRES[i]) + Vector3(0, 0.4, 0)
		Audio.loop_at.call_deferred("fire_crackle", snd, -12.0)     # ateş başları çıtırdar (sessizdi)
	dervish = Person.new({"coat": Color("6a5a48"), "pants": Color("4a4038"), "hat": "turban", "beard": true, "robe": Color("7a6a50"),
		"hair": Color("8a8a88"), "skin": Color("c89070")})
	dervish.set_meta("spk", "SPK_DERVISH")
	dervish.position = _gy(Vector3(2.0, 0, 3.0))
	add_child(dervish)
	dervish.look_target = player
	# Fırtınada tutulacak çadırlar (mutfak tarafı): ipler ve kazıklar
	for i in TENTS.size():
		var t := Night.tent(self, _gy(TENTS[i]), 1.7, Color("d8cbb0"), Color("8a2b22"))
		tents.append(t)
		# Gergi ipi: çatının kenarından (bant hizası) dışarıdaki kazığa
		var dir := Vector3(1.9, 0, 1.2).normalized()
		var peg := _gy((TENTS[i] as Vector3) + dir * 3.4)
		var stake := Props.cyl(self, 0.06, 0.6, peg + Vector3(0, 0.3, 0), Color("5a3e26"), Vector3(0, 0, -15), 5)
		_stakes.append(stake)
		# Kazığın dibi: dövülmüş çamur (yağmurda ıslak)
		Props.cyl(self, 0.2, 0.012, peg + Vector3(0, 0.006, 0), Color("3a2c1e"), Vector3.ZERO, 8)
		# İp: bağlanmadan önce kazığın dibinde gevşek (rüzgârda savrulur); bağlarken çadırın tepesinden kazığa uzar ve
		# gerilir; bağlanınca kazıkta düğüm. (Eskiden dikey duran 1 cm'lik bir çizgiydi, görünmüyordu.)
		var top := _gy(TENTS[i]) + dir * 1.8 + Vector3(0, 1.5, 0)
		_rope_top.append(top)
		_rope_peg.append(peg + Vector3(0, 0.5, 0))
		# Gevşek ip: çadırın tepesinden (bağlı ucu) yere sarkar, yerde kazığa doğru kıvrılarak uzanır; rüzgârda savrulur
		# (eskiden kazığın dibinde yatan üç düz çubuktu, çadıra bağlı değildi)
		var loose := Node3D.new()
		add_child(loose)
		loose.global_position = top
		loose.set_meta("base", 0.0)
		var lr := Stage.rope(loose, Vector3.ZERO, Vector3(0, -0.3, 0), 0.0, 0.036, Color("c09a68"))      # tur 2: kalın, açık kenevir
		lr.name = "Rope"
		_rope_loose.append(loose)
		_loose_rope_pts(i, 0.0)
		# Gergin ip: çadırın tepesinden elde/kazıkta (sarkan, burgulu Stage halatı)
		var taut := Stage.rope(self, to_local(top), to_local(peg + Vector3(0, 0.5, 0)), 0.1, 0.036, Color("c09a68"))
		taut.visible = false
		_rope_taut.append(taut)
		# Bağlanınca: kazığa sarılmış üç tur ip ve düğüm (kazıkla birlikte çakılır: kazığın çocuğu)
		var knot := Node3D.new()
		stake.add_child(knot)
		var wrap := Stage.rope_wrap(knot, Vector3(0, 0.08, 0), 0.085, 0.0, 0.2, 3.0, 0.04, Color("c09a68"))
		Props.ball(knot, 0.045, (wrap.get_meta("end") as Vector3) + Vector3(0.02, 0.0, 0.0), Color("7a5a34"), Vector3(1.3, 1.0, 1.0), 6)
		knot.set_meta("end", wrap.get_meta("end"))
		knot.visible = false
		_rope_knot.append(knot)
		Props.interactable(self, "rope_%d" % i, Vector3(1.4, 1.6, 1.4), peg + Vector3(0, 0.6, 0))
	rain = _particles(900, Vector3(0.01, 0.5, 0.01), Color(0.75, 0.82, 0.95, 0.55), -40.0, 1.0)
	hail = _particles(160, Vector3(0.06, 0.06, 0.06), Color("f4f6fa"), -30.0, 1.4)


## Person +Z'ye bakar: hedefe döndür.
func _turn(n: Node3D, to: Vector3) -> void:
	var d := to - n.position
	n.rotation.y = atan2(d.x, d.z)


func _particles(n: int, size: Vector3, col: Color, grav: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14, 1, 14)
	p.position = Vector3(0, 9, 0)
	p.direction = Vector3(0.3, -1, 0)
	p.spread = 6.0
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 18.0
	p.gravity = Vector3(0, grav, 0)
	var m := BoxMesh.new()
	m.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.emitting = false
	player.add_child(p)
	return p


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH24O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH24O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.global_position = _gy(CampDay.KADRI_FRONT + Vector3(0.8, 0, 2.0)) + Vector3(0, 0.05, 0)
	player.face(day.kadri.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	player.item_handler = _on_item
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# İlk sözler oyuncu serbestken söylenir; tutulma sahnesi (kamera dönüşü, ışınlanma) donuk kalır
	var lines: Array = [["SPK_NIHAT", "D24O_N_01"], ["SPK_KADRI", "D24O_K_01"]]
	# Bölüm 10Z: Sultan'ın ziyafetine Tolga'nın seçtiği çorba (ch10z_menu[0]: 1 tarhana, 2 mercimek) bu kazanda
	var menu: Array = GameState.flags.get("ch10z_menu", [])
	if not menu.is_empty():
		_menu_line = true
		if str(GameState.chapter_outcomes.get(10, "")) == "10Z.2":
			lines.append(["SPK_KADRI", "D24O_K_MENU_BURNED"])
		else:
			lines.append(["SPK_KADRI", "D24O_K_MENU_%d" % clampi(int(menu[0]), 1, 2)])
	lines.append(["SPK_TOLGA", "D24O_T_01"])
	var thermos_kadri := GameState.given_to("thermos") == "kadri"
	if thermos_kadri:
		lines.append(["SPK_KADRI", "D24O_K_THERMOS"])
	player.frozen = false
	hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_KADRI"), day.kadri, 1.9)
	hud.say_chain(lines)
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true
	hud.set_objective("")
	# Tutulma başlar
	if moon:
		# Tolga tentenin altından çıkar: ayı görebileceği ilk açık yere (tentenin iç yüzüne bakmasın)
		_clear_moon_view()
		player.face(moon.global_position)
		moon.eclipse(true, 6.0)
		_goge_bakanlar(true)
	if thermos_kadri:
		_kadri_to_fire(0)            # Tolga aya bakarken Kadri termosla mutfağa en yakın ateşe geçer
	Audio.sfx("crowd_gasp", -6.0, 0.8)
	await get_tree().create_timer(1.5, false).timeout
	await hud.say("SPK_KADRI", "D24O_K_02")
	# Bölüm 4b.3: Tolga bu tutulmayı bir ay erken, Nisan'da surların hücresinden görmüştü (eclipse_seen)
	if GameState.flags.get("eclipse_seen", false):
		_eclipse_again = true
		await hud.say("SPK_TOLGA", "D24O_T_ECLIPSE_AGAIN")
	# Derviş öğüdünü Tolga'nın yanına gelip verir (13 m öteden "evlât" diyordu; sahneleme raporu SAYDIST)
	await Stage.approach(dervish, player.global_position, 1.8, 1.3, Vector3.ZERO, _ground_y)
	await hud.say("SPK_DERVISH", "D24O_D_01")
	# Tespit: kanlı ay
	Lore.scatter(self, "24o")
	player.frozen = false
	await _moon_photo()
	_goge_bakanlar(false)
	# Kazandan kâseler Tolga'nın tepsisine: üç ateşe bir kâse
	_give_bowls()
	# Üç ateş: ay geri gelmeden
	phase = "calm"
	_eclipse_t = ECLIPSE_TIME
	if kadri_fire:
		calmed[0] = true
		GameState.note_use("thermos", "kadri_soup_24o")
		hud.bark("SPK_SOLDIER", "D24O_S_1_THERMOS", 4.5)
		for s in groups[0]:
			_turn(s, day.kadri.position)
	_update_objective()
	if GameState.autotest:
		_auto_calm()
	while phase == "calm" and _eclipse_t > 0.0 and calmed.count(true) < 3:
		await get_tree().process_frame
		# Konuşma, seçim kutusu ya da duraklatma sürerken ay beklemez (seçim açıkken ay dönüyordu)
		if not hud.is_talking() and not hud.is_choosing() and not _in_talk and not get_tree().paused:
			_eclipse_t -= get_process_delta_time()
		hud.set_chase(tr("UI_CH24O_MOON") % maxi(0, int(ceil(_eclipse_t))), 1.0 - _eclipse_t / ECLIPSE_TIME)
	while hud.is_talking() or _in_talk:
		await get_tree().process_frame
	phase = "moon_back"
	hud.set_chase("", 0.0)
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	if tray:
		tray.queue_free()
		tray = null
		player.free_hold = Vector3.INF
	_bowls.clear()
	if moon:
		moon.eclipse(false, 6.0)
	await Stage.approach(dervish, player.global_position, 1.8, 1.3, Vector3.ZERO, _ground_y)
	player.face(dervish.global_position + Vector3(0, 1.5, 0))
	if calmed.count(true) < 3:
		await hud.say("SPK_DERVISH", "D24O_D_REST")
	else:
		await hud.say("SPK_DERVISH", "D24O_D_ALL")
	await hud.say("SPK_TOLGA", "D24O_T_MOON")
	await _storm()
	await _ending()
	await _end_chapter()


func _moon_photo() -> void:
	var target := Node3D.new()
	add_child(target)
	if moon:
		target.global_position = player.global_position + (moon.global_position - player.global_position).normalized() * 300.0
	else:
		target.global_position = player.global_position + Vector3(0, 150, -300)
	hud.set_objective(tr("UI_OBJ24O_PHOTO"), target.global_position)
	cam = TespitCam.new(player, hud, target, "siege24o")
	hud.add_child(cam)
	cam.max_dist = 1000.0
	cam.cone_deg = 10.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else 30.0):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")


func _update_objective() -> void:
	if phase == "calm":
		for i in 3:
			if not calmed[i]:
				hud.set_objective(tr("UI_OBJ24O_CALM") % [calmed.count(true), 3], _gy(FIRES[i]) + Vector3(0, 1.2, 0))
				return
	elif phase == "storm":
		for i in 3:
			if tent_state[i] == 0:
				hud.set_objective(tr("UI_OBJ24O_ROPE") % [tent_state.count(1), 3], _rope_peg[i] + Vector3(0, 0.3, 0))
				return
	hud.set_objective("")


func _auto_calm() -> void:
	var late := GameState.autotest_variant == "late"
	for i in 3:
		await get_tree().create_timer(0.3, false).timeout
		if late and i == 2:
			_eclipse_t = 0.0
			return
		# Oyuncu gibi ateşin başına gelinir (uzaktan konuşulmaz; kartta da ateştekinin yüzü)
		player.global_position = _gy(FIRES[i]) + Vector3(0, 0.05, 2.6)
		await _talk(i)


func _talk(i: int) -> void:
	if calmed[i] or phase != "calm":
		return
	player.frozen = true
	_in_talk = true
	hud.set_prompt("")
	var g: Array = groups[i]
	player.face((g[0] as Node3D).global_position + Vector3(0, 1.0, 0))
	_turn(g[0], player.global_position)      # ateşe bakarken sırtı dönük konuşuyordu: önce Tolga'ya döner
	Audio.sfx("land_pot", -10.0, 1.1)
	await hud.say("SPK_SOLDIER", "D24O_S_%d" % (i + 1))
	# Çantada termos varsa dördüncü yol: bir bardak çay (bardak harcanır; biterse seçenek de kalkar)
	var opts := ["UI_C24O_SCIENCE", "UI_C24O_SOUP", "UI_C24O_JOKE"]
	if GameState.has_item("thermos"):
		opts.append("UI_C24O_TEA")
	var pick := 3 if GameState.autotest_variant == "tea" and opts.size() == 4 else i % 3
	var c := await hud.choose(opts, 0.0, pick)
	if c == 3:
		GameState.spend("thermos", "tea_24o")
		tea_cups += 1
		player.show_prop("thermos", 2.2)
		await hud.say("SPK_TOLGA", "D24O_T_TEA")
		# "Bardağı iki eliyle tutar": bardak askerin eline geçer (ekranda tutulan bir bardak yoktu)
		await _step_to(g[0])
		var cup := Node3D.new()
		Props.cyl(cup, 0.04, 0.08, Vector3.ZERO, Color("e8e0d0"), Vector3.ZERO, 10)
		Props.cyl(cup, 0.034, 0.01, Vector3(0, 0.035, 0), Color("a0582a"), Vector3.ZERO, 10)
		EsyaModel.k38_el(cup, "kil_bardak")
		player.hand_gesture("show")
		await (g[0] as Person).receive_item(cup, player.camera.global_transform * Vector3(0.05, -0.2, -0.6))
		await hud.say("SPK_SOLDIER", "D24O_S_TEA")
		(g[0] as Person).release_item()
	else:
		await _serve(g[0])     # "Çorba ver, konuş": Tolga tepsiden bir kâse alıp askere uzatır
		await hud.say("SPK_TOLGA", ["D24O_T_SCIENCE", "D24O_T_SOUP", "D24O_T_JOKE"][c])
		await hud.say("SPK_SOLDIER", "D24O_S_%d_%s" % [i + 1, ["SCIENCE", "SOUP", "JOKE"][c]])
		(g[0] as Person).release_item()      # kâse ateşin başında bırakılır
	calmed[i] = true
	_in_talk = false
	for s in g:
		_turn(s, player.global_position)
	Lore.scatter(self, "24o")
	player.frozen = false
	_update_objective()


## Kazandan kâse tepsisi: Tolga'nın elinde, kameraya bağlı (bölüm 25'teki tepsi gibi); üç ateşe üç kâse.
func _give_bowls() -> void:
	tray = Node3D.new()
	tray.position = Vector3(0.0, -0.5, -0.75)
	player.camera.add_child(tray)
	player.free_hold = Vector3(-0.28, -0.5, -0.72)       # sol el tepsinin kenarında (tepsi havada duruyordu)
	Carry.attach(player, tray, {"weight": 0.35, "balance": true})      # çorba kâseleri: koşan döker
	Props.cyl(tray, 0.32, 0.03, Vector3.ZERO, Color("c8a040"), Vector3.ZERO, 16)
	for k in 3:
		_bowls.append(Props.cyl(tray, 0.07, 0.07, Vector3(-0.18 + k * 0.18, 0.05, 0.0), Color("e8e0d0"), Vector3.ZERO, 10))
	var km := EsyaModel.kase_tepsisi(tray, 0.3, ["corba_kasesi", "corba_kasesi", "corba_kasesi"])
	if not km.is_empty():
		_bowls.assign(km)
	Props.strip_outlines(tray)


## Tepsideki bir kâse askerin eline uçar (receive_item). Tepsi boşsa ya da yoksa hiçbir şey olmaz.
func _serve(s: Person) -> void:
	if _bowls.is_empty() or not is_instance_valid(tray):
		return
	await _step_to(s)        # kâse 2,6 m uçuyordu: Tolga ateşin başındakine yaklaşır
	var src: Node3D = _bowls.pop_back()
	var from := src.global_position
	Handover.audit_distance(s, from, s.global_position + Vector3(0, 1.0, 0))
	src.queue_free()
	var bowl := Node3D.new()
	Props.cyl(bowl, 0.08, 0.07, Vector3.ZERO, Color("e8e0d0"), Vector3.ZERO, 10)
	Props.cyl(bowl, 0.065, 0.02, Vector3(0, 0.03, 0), Color("9a6a3a"), Vector3.ZERO, 10)
	EsyaModel.k38_el(bowl, "corba_kasesi")
	await s.receive_item(bowl, from)


## Kadri termosla ateşin başına geçer (oyuncu aya bakarken): ateşin çevresinde boş, düz bir yer; elinde kırmızı termos.
func _kadri_to_fire(i: int) -> void:
	var k := day.kadri
	if not is_instance_valid(k):
		return
	var f: Vector3 = FIRES[i]
	for a: float in [2.4, 2.0, 2.9, 1.5, 3.4, 1.0, 4.0, 0.4]:
		var to := _gy(f + Vector3(cos(a), 0, sin(a)) * 1.7)
		if Unclip.in_solid(k, to, 0.25) or Unclip.crowded(k, to, 0.6):
			continue
		k.look_target = null
		k.face_toward(to)
		var tw := create_tween()          # ateşe yürür (yerinde beliriyordu)
		tw.tween_property(k, "global_position", to, 0.05 if Handover.instant() else clampf(k.global_position.distance_to(to) / 1.6, 0.6, 4.0))
		tw.tween_callback(k.face_toward.bind(_gy(f)))
		k.hold_item(Handover.item_model("thermos"), false, false)      # öbür bölümlerdeki boy (48 cm'lik dev termostu)
		kadri_fire = true
		return


## 24 Mayıs: fırtına ve dolu. Üç çadırın ipleri: her çadır ara ara sert bir esintiyle zorlanır; ipin başında E basılı
## tutulunca bağlanır. Esinti dolduğunda bağlanmamış çadır uçar.
func _storm() -> void:
	await hud.fade_to(1.0, 0.8)
	_storm_sky()
	_wet_ground()
	await hud.card([[tr("UI_CH24O_STORM"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	rain.emitting = true
	hail.emitting = true
	Audio.sfx("explosion_big", -16.0, 0.45)
	player.global_position = _gy(Vector3(-27.5, 0, -5.5)) + Vector3(0, 0.05, 0)
	player.face(_gy(TENTS[0]) + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	await hud.say("SPK_KADRI", "D24O_K_STORM")
	phase = "storm"
	Lore.scatter(self, "24o")
	player.frozen = false
	_storm_t = STORM_TIME
	for i in 3:
		_gust[i] = -i * 0.5            # 9, 13,5 ve 18. saniyede uçar (-4 ile ikinci ve üçüncü çadır hiç uçamıyordu)
	_storm_snd = Audio.loop_at("amb_rain", player, -8.0)
	_update_objective()
	if GameState.autotest:
		_auto_ropes()
	while phase == "storm" and _storm_t > 0.0 and tent_state.count(0) > 0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		_storm_t -= get_process_delta_time()
	phase = "after_storm"
	for i in 3:
		if tent_state[i] == 0:
			tent_state[i] = 1   # süre dolarken kalanlar dayanır
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	rain.emitting = false
	hail.emitting = false
	if is_instance_valid(_storm_snd):
		create_tween().tween_property(_storm_snd, "volume_db", -60.0, 1.5).finished.connect(_storm_snd.queue_free)
	var lost := tent_state.count(-1)
	await hud.say("SPK_KADRI", "D24O_K_LOST_%d" % mini(lost, 2))


func _auto_ropes() -> void:
	for i in 3:
		await get_tree().create_timer(0.3, false).timeout
		_tie(i)


func _world_env() -> WorldEnvironment:
	for c in day.get_children():
		if c is WorldEnvironment:
			return c as WorldEnvironment
	return null


func _sky_mat() -> ProceduralSkyMaterial:
	var we := _world_env()
	if we and we.environment and we.environment.sky and we.environment.sky.sky_material is ProceduralSkyMaterial:
		return we.environment.sky.sky_material as ProceduralSkyMaterial
	return null


## Ay ve yıldızlar kapanır (fırtınada bulut, sabahleyin güneş var)
func _night_sky_off() -> void:
	if moon:
		moon.visible = false
	for c in day.get_children():
		if c is MultiMeshInstance3D and c.get_script() != null:
			(c as Node3D).visible = false


## 24 Mayıs fırtınası: kapalı, gri gök ve sis; gece ışıkları (ateş, meşale) kalır
func _storm_sky() -> void:
	_night_sky_off()
	var sm := _sky_mat()
	if sm:
		sm.sky_top_color = Color("4a4f58")
		sm.sky_horizon_color = Color("6a6e76")
		sm.ground_horizon_color = Color("4a4a48")
	var we := _world_env()
	if we:
		we.environment.fog_light_color = Color("5a5e66")
		we.environment.fog_density = 0.02


## 25 Mayıs sabahı: gündüz ortamı (CampDay.make_day benzeri; güneş ayın lambasından alınır, sabah ayı yok)
func _morning_sky() -> void:
	_night_sky_off()
	var sm := _sky_mat()
	if sm:
		sm.sky_top_color = Color("6a94c4")
		sm.sky_horizon_color = Color("d8dee4")
		sm.ground_horizon_color = Color("8a9a7a")
	var we := _world_env()
	if we:
		Look.refresh(we)                         # gece görünümü (lacivert pus, gece ton eğrisi) kalmasın
		we.environment.tonemap_exposure = 0.92
		we.environment.ambient_light_color = Color("c4c8cc")
		we.environment.ambient_light_energy = 0.8
		we.environment.fog_light_color = Color("c8d0d8")
		we.environment.fog_density = 0.002
	if moon:
		var l := moon.light
		l.rotation_degrees = Vector3(-34, 150, 0)
		l.light_color = Color("fff2e0")
		l.light_energy = 1.05
		SkyBody.attach(day, l, false)            # güneş diski (aynı ışığa bağlı)


## İpi çekmek: k (0…1). Çekerken ip çadırın tepesinden Tolga'nın eline gider (k arttıkça gerilir, sarkma azalır);
## bağlanınca (k = 1) kazığa sarılı düğüme. (Eskiden ucu havada, kazığa doğru uzayan düz bir çubuktu.)
func _rope(i: int, k: float) -> void:
	var a: Vector3 = _rope_top[i]
	var r := _rope_taut[i] as MeshInstance3D
	r.visible = k > 0.0
	var b: Vector3
	if tent_state[i] == 1 or k >= 1.0:
		b = _rope_knot[i].to_global(_rope_knot[i].get_meta("end", Vector3.ZERO))
	else:
		b = _hand_point()
	var sag := lerpf(0.35, 0.04, clampf(k, 0.0, 1.0))
	var pts: Array = []
	for p: Vector3 in Stage.sag_points(a, b, sag, 8):
		pts.append(to_local(p))
	Stage.rope_to(r, pts)
	_rope_loose[i].visible = k <= 0.0


## Tolga'nın ipi tutan eli (görünen el; yoksa kameranın sağ altı)
func _hand_point() -> Vector3:
	# Görünen sağ elin avucu (kameranın sağ altı; tur 2: player.hand düğümü görünen elden ayrı yerdeydi, ip ekranın sol
	# altından çıkıyordu)
	return player.camera.global_transform * Vector3(0.1, -0.1, -0.5)


## Gevşek ipin noktaları (loose düğümünün yerelinde): tepeden yere iner, yerde kazığa doğru kıvrılır; w rüzgâr salınımı
func _loose_rope_pts(i: int, w: float) -> void:
	var loose := _rope_loose[i]
	var top: Vector3 = _rope_top[i]
	var peg: Vector3 = _rope_peg[i] - Vector3(0, 0.5, 0)
	var d := Vector3(peg.x - top.x, 0, peg.z - top.z)
	var side := Vector3(-d.z, 0, d.x).normalized()
	var pts: Array = []
	for k in 9:
		var t := float(k) / 8.0
		var g := top.lerp(peg, t * 0.8)
		var gy := _gy(g).y + 0.03
		var y := lerpf(top.y, gy, smoothstep(0.0, 0.45, t))
		var swing := sin(t * 7.0 + w) * 0.18 * t + w * 0.0
		pts.append(loose.to_local(Vector3(g.x, y, g.z) + side * swing))
	Stage.rope_to(loose.get_node("Rope") as MeshInstance3D, pts)


func _tie(i: int) -> void:
	if tent_state[i] != 0:
		return
	tent_state[i] = 1
	_gust[i] = 0.0
	_rope(i, 1.0)
	_rope_knot[i].visible = true
	# Kazık yere çakılır
	var tw := create_tween()
	tw.tween_property(_stakes[i], "position:y", _stakes[i].position.y - 0.18, 0.25).set_trans(Tween.TRANS_BACK)
	Audio.sfx("pick_tap", -6.0, 0.9)
	Audio.sfx("land_thud", -10.0, 1.4)
	hud.bark("SPK_TOLGA", "D24O_T_TIED_%d" % (tent_state.count(1)), 2.0)
	_update_objective()


func _fly(i: int) -> void:
	tent_state[i] = -1
	var t := tents[i]
	var tw := create_tween().set_parallel()
	tw.tween_property(t, "position", t.position + Vector3(8.0, 6.0, -4.0), 1.4).set_ease(Tween.EASE_IN)
	tw.tween_property(t, "rotation", Vector3(1.2, 2.0, 0.6), 1.4)
	tw.chain().tween_callback(t.hide)
	_rope_taut[i].visible = false
	_rope_loose[i].visible = false
	Audio.sfx("whoosh_fly", -4.0, 0.7)
	hud.bark("SPK_KADRI", "D24O_K_FLY", 2.5)
	_update_objective()


## Açık dünya yolu bu sonuçla oyuncuyu bu sabahta serbest bırakacaksa sabah boyanmış gece olmaz: meşaleler söner, dünya gündüze
## döner, ateş başları yanar, güneş surların üstündedir. Yol kapalıyken bugünkü sabah.
func _yol_sabahi() -> bool:
	if not YOL.satir_var(scene_file_path, "24O.1" if calmed.count(true) == 3 else "24O.2"):
		return false
	moon = null
	day.gunduz(true)
	day.sabah()
	return true


## Görev bitti, oyuncu serbest: ordugâhın yan işleri açılır
func _yolda_serbest(_m: Node) -> void:
	if not (YOL.satir().get("icerik", []) as Array).is_empty():
		day.serbest_ac(self)


func _ending() -> void:
	await hud.fade_to(1.0, 0.8)
	if not _yol_sabahi():
		_morning_sky()
	await hud.card([[tr("UI_CH24O_AFTER"), 26, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	player.global_position = _gy(CampDay.KADRI_FRONT + Vector3(0.8, 0, 2.0)) + Vector3(0, 0.05, 0)
	player.face(day.kadri.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	await hud.say("SPK_KADRI", "D24O_K_END")
	await hud.say("SPK_TOLGA", "D24O_T_END")
	await hud.say("SPK_NIHAT", "D24O_N_END")
	_outcome = "24O.1" if calmed.count(true) == 3 else "24O.2"
	Siege.record(24, _photo, "SIEGE_NOTE_24O_%s" % _outcome.split(".")[1])


func _process(delta: float) -> void:
	_t += delta
	if phase == "storm":
		var worst := 0.0
		for i in 3:
			var t := tents[i]
			if tent_state[i] == 0:
				_loose_rope_pts(i, sin(_t * 3.5 + i * 2.0) * 1.6)
				_gust[i] += delta / 9.0
				t.rotation.z = sin(_t * 6.0 + i) * 0.06 * (1.0 + clampf(_gust[i], 0.0, 1.0) * 2.0)
				worst = maxf(worst, _gust[i])
				if _gust[i] >= 1.0:
					_fly(i)
			elif tent_state[i] == 1:
				t.rotation.z = sin(_t * 6.0 + i) * 0.02
				_rope(i, 1.0)
		hud.set_chase(tr("UI_CH24O_WIND"), clampf(worst, 0.0, 1.0))
		var id := player.focus_id
		if id.begins_with("rope_") and Input.is_action_pressed("interact"):
			var k := int(id.trim_prefix("rope_"))
			if tent_state[k] == 0:
				if _tent_hold[k] == 0.0 or fmod(_tent_hold[k], 0.7) < delta:
					player.hand_gesture("reach", 0.5)       # ipi çeken el
					Audio.sfx("wood_creak", -14.0, randf_range(1.2, 1.5))    # ip gerilir
				_tent_hold[k] += delta
				_gust[k] = maxf(0.0, _gust[k] - delta * 0.3)
				_rope(k, _tent_hold[k] / HOLD_TIME)
				hud.set_prompt(tr("UI_CH24O_TYING") + "  %d%%" % int(100.0 * _tent_hold[k] / HOLD_TIME))
				if _tent_hold[k] >= HOLD_TIME:
					_tie(k)
					hud.set_prompt("")


## Fırtınada çantadaki bant: çadırın ipini sarar, E basılı tutmaya gerek kalmaz (bandın üç şarjı üç çadıra yeter).
func _on_item(target: String, item: String) -> bool:
	if phase == "storm" and target.begins_with("rope_") and item == "tape":
		var k := int(target.trim_prefix("rope_"))
		if tent_state[k] == 0 and GameState.spend("tape", "tent_24o"):
			Audio.sfx("paper_tear", -8.0, 0.7)
			_tie(k)
			return true
	return false


## Fırtınada zemin ıslanır: çadırların çevresinde koyu çamur yamaları ve parlak su birikintileri (eskiden
## dolu yağarken zemin kupkuruydu). Fırtına sonrası sabah da ıslak kalır.
func _wet_ground() -> void:
	var area := Rect2(-41.0, -19.0, 18.0, 27.0)
	Nature.ground_detail(self, area, "camp_mud", 0.22, 2431, _ground_y)
	Nature.ground_detail(self, area, "grease", 0.05, 2432, _ground_y)
	Nature.ground_detail(self, area, "footprint", 0.12, 2433, _ground_y)
	# Parlak ince su birikintileri (Tolga'nın baktığı yerde, çadırla arası)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2434
	for k in 9:
		var p := _gy(Vector3(rng.randf_range(-32.5, -27.0), 0, rng.randf_range(-12.0, -6.5)))
		if Vector2(p.x - TENTS[0].x, p.z - TENTS[0].z).length() < 2.2:
			continue
		Vfx.wet_mark(self, p + Vector3(0, 0.02, 0), rng.randf() * TAU, false, 9999.0, rng.randf_range(1.6, 2.8), true)


## Tolga konuşacağı kişinin dibine yürür (eşya elden ele geçsin; 1 m'ye).
func _step_to(s: Node3D) -> void:
	var to := s.global_position + (player.global_position - s.global_position) * Vector3(1, 0, 1)
	to = s.global_position + (to - s.global_position).normalized() * 1.0
	to.y = player.global_position.y
	if player.global_position.distance_to(to) < 0.3:
		return
	var tw := create_tween()
	tw.tween_property(player, "global_position", to, 0.05 if Handover.instant() else 0.6).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.face(s.global_position + Vector3(0, 0.8, 0))


func _on_focus(id: String) -> void:
	if phase == "calm" and id.begins_with("fire_") and not calmed[int(id.trim_prefix("fire_"))]:
		hud.set_prompt(tr("UI_PROMPT24O_TALK"))
	elif phase == "storm" and id.begins_with("rope_") and tent_state[int(id.trim_prefix("rope_"))] == 0:
		hud.set_prompt(tr("UI_PROMPT24O_ROPE"))
	else:
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if phase == "calm" and id.begins_with("fire_") and not player.frozen:
		_talk(int(id.trim_prefix("fire_")))


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(24, _outcome)
	await Siege.show_page(hud, 24)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	if YOL.dugum():
		YOL.dugum().serbest.connect(_yolda_serbest, CONNECT_ONE_SHOT)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(24)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW24O_TITLE")
	c.nodes = [
		{"id": "moon", "key": "FLOW24O_MOON", "pos": Vector2(0.5, 0.12)},
		{"id": "24O.1", "key": "FLOW_24O_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "24O.2", "key": "FLOW_24O_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "storm", "key": "FLOW24O_STORM", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["moon", "24O.1"], ["moon", "24O.2"], ["24O.1", "storm"], ["24O.2", "storm"]]
	for k in ["moon", _outcome, "storm"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH24O_STATS") % [calmed.count(true), tent_state.count(1), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "24O.1", "late": "24O.2", "thermos": "24O.1", "tea": "24O.1"}.get(v, "24O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("24", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and tent_state.count(1) == 3
	# Kadri'deki termos bir ateşi kendisi sakinleştirir; çantadaki termos her ateşte bir bardak verir (üç bardak, biter)
	if kadri_fire != (v == "thermos") or (v == "tea" and (tea_cups != 3 or GameState.has_item("thermos"))):
		printerr("AUTOTEST: Kadri'nin ateşi=%s çay=%d" % [kadri_fire, tea_cups])
		ok = false
	if _menu_line != (v == "menu") or _eclipse_again != (v == "eclipse"):
		printerr("AUTOTEST: ziyafet çorbası=%s ikinci tutulma=%s" % [_menu_line, _eclipse_again])
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=24o variant=%s outcome=%s calmed=%d kadri=%s tea=%d menu=%s eclipse=%s" % ["PASS" if ok else "FAIL", v, _outcome,
		calmed.count(true), kadri_fire, tea_cups, _menu_line, _eclipse_again])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot_png(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


## ASCI 44: ay kararırken ateş başındakiler oturup ateşe bakmayı sürdürüyordu; ayağa kalkar, göğe bakar, biri parmağıyla
## gösterir. Fotoğraftan sonra yerlerine otururlar (kâse dağıtımı eskisi gibi oturanlarla).
func _goge_bakanlar(ac: bool) -> void:
	if Scenery.HALK0 or moon == null:
		return
	for i in groups.size():
		for k in (groups[i] as Array).size():
			var s: Person = groups[i][k]
			# Ayağa kalkan, kütükle alevin arasında kalıp ateşi örtüyordu (kör oylama 3): ateşin yanına, kütüğün dışına çıkar
			var arka: float = [PI * 0.5, 0.0, PI * 0.75][i]
			var a: float = arka + ([-0.72, 2.4][k] if ac else (1.32 if k == 1 else -1.32))
			s.position = _gy((FIRES[i] as Vector3) + Vector3(cos(a), 0, sin(a)) * ([2.35, 2.05][k] if ac else 1.3))
			if ac:
				var d := (moon.global_position - s.global_position) * Vector3(1, 0, 1)
				_turn(s, s.position + d.normalized() * 5.0)
				s.set_activity(["goge_bak", "goge_isaret", "goge_siper"][(i * 2 + k) % 3])
			else:
				_turn(s, FIRES[i])
				s.set_activity("sit_ground")


func _clear_moon_view() -> void:
	var space := player.get_world_3d().direct_space_state
	for off: Vector3 in [Vector3(0.8, 0, 2.0), Vector3(0.8, 0, 4.5), Vector3(2.5, 0, 5.5), Vector3(-1.5, 0, 5.5), Vector3(0.5, 0, 7.5), Vector3(3.5, 0, 8.5)]:
		var p := _gy(CampDay.KADRI_FRONT + off) + Vector3(0, 0.05, 0)
		var eye := p + Vector3(0, 1.6, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, eye + (moon.global_position - eye).normalized() * 60.0)
		q.exclude = [player.get_rid()]
		if space.intersect_ray(q).is_empty() and not _roof_between(eye):
			player.global_position = p
			return


## Tente, çadır gibi çarpışmasız örtüler de görüşü kapatır: göz ile ay arasında görünür mesh var mı (kaba AABB denetimi)
func _roof_between(eye: Vector3) -> bool:
	var dir := (moon.global_position - eye).normalized()
	for n in day.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if not m.is_visible_in_tree():
			continue
		var bb := m.global_transform * m.get_aabb()
		# Birleşik (baked) dolgu meshleri bütün ordugâhı kapsar: yalnız tek parça, yakın örtüler sayılır
		if bb.size.length() < 1.5 or bb.size.length() > 16.0 or bb.get_center().distance_to(eye) > 12.0:
			continue
		if bb.grow(0.05).intersects_segment(eye, eye + dir * 12.0):
			return true
	return false


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	if moon:
		moon.eclipse(true, 0.1)
	player.global_position = _gy(FIRES[0] as Vector3 + Vector3(2.6, 0, 2.4)) + Vector3(0, 0.05, 0)
	await get_tree().create_timer(0.8, false).timeout
	player.face(_gy(FIRES[0]) + Vector3(0, 0.8, 0))
	phase = "calm"
	_update_objective()
	await _shot_png("c24o_01_fire.png")
	player.global_position = _gy(Vector3(-27.5, 0, -5.5)) + Vector3(0, 0.05, 0)
	player.face(_gy(TENTS[0]) + Vector3(0, 1.5, 0))
	phase = "storm"
	rain.emitting = true
	hail.emitting = true
	_tie(1)
	_rope(0, 0.6)
	_update_objective()
	await get_tree().create_timer(1.0, false).timeout
	await _shot_png("c24o_02_storm.png")
	phase = "shots"
	rain.emitting = false
	hail.emitting = false
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = _gy(FIRES[0] as Vector3 + Vector3(4.0, 0, 4.0)) + Vector3(0, 1.2, 0)
	cv.look_at(_gy(FIRES[0]) + Vector3(0, 3.5, 0), Vector3.UP)
	cv.fov = 70.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c24o_cover.png")
	get_tree().quit()
