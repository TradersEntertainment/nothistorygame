extends Node3D
## Sonsuz Kuşatma (tekrar oynanır mod): Mesoteichion gediği, dalga dalga kılıç dövüşü.
##   Bizans tarafı ("B"): Sur Savunması — gediği tut; Osmanlılar moloz yamacından iner.
##   Osmanlı tarafı ("O"): Hücum — yamacın tepesindesin; savunucular içeriden gelir.
## Her dalgada rakip sayısı ve ustalığı artar; dalga arasında can biraz dolar. Rekor kalıcıdır (GameState.stats).
##   --autotest[=osm]   (bot üç dalga oynar)

const WAVE_BREAK := 3.0

var walls: LandWalls
var player: Player
var hud: Hud
var duel: Duel
var side := "B"
var wave := 0
var kills := 0
var best := 0
var over := false
var _spawn_line: Array[Vector3] = []
var _start: Vector3
var _face: Vector3
## Her üç dalgada bir değiştirici: "fatigue" (dayanıklılık yavaş dolar), "veterans" (rakip usta, darben ağır),
## "shahi" (dalga boyunca Şahi topu gediğe atar: düştüğü yerde durma), "gunner" (gedikte tüfekçi: nişan alınca kaç)
const MODS := ["fatigue", "veterans", "shahi", "gunner"]
var mod := ""
## Top dalgası (her 5. dalga): gediğin molozundaki küçük topla yaklaşan bölüğü vur; ıskalanan her atış bir sonraki
## dövüşü zorlaştırır (rakip canı +%12, ilk dalgalarda bir rakip fazla)
var _bounds: Array[StaticBody3D] = []
var _gun: Node3D
var _crew: CannonCrew
var _drill: GunDrill             # adım listesi, tokmak ritmi, nişangâh ve ölçü (arenada hiç çizilmiyordu: tokmağın yeşili görünmüyordu)
var cannon_hits := 0
var _missed := 0
## Tüfek dalgası (top dalgasıyla dönüşümlü: 10, 20, …): gediğe koşan bölüğü tüfekle vur (4 atış)
var gun_hits := 0
var gunner_shots := 0
var gunner_dodged := 0
var melee: Melee


func _ready() -> void:
	side = String(GameState.flags.get("arena_side", "B"))
	if GameState.autotest and GameState.autotest_variant.begins_with("osm"):
		side = "O"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--arena="):
			side = a.trim_prefix("--arena=")
	# Tarafın savaş müziği ve uğultusu (Audio._process sahneden okur); yoksa ana menünün garaj parçası sürüyordu
	set_meta("music", "battle_byzantine" if side == "B" else "battle_ottoman")
	set_meta("ambience", "amb_battle_b" if side == "B" else "amb_battle_o")
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(side == "O")
	hud.set_signal(0)
	walls = LandWalls.new()
	add_child(walls)
	walls.set_repair(3)
	walls.make_dawn(0.01)
	# Oyun alanı: gedik önü ve peribolos; sınırlar görünmez duvar
	var zc := LandWalls.BREACH.z
	# (hendeğin dibinden başlar: y 0'dan başlayınca altından geçiliyordu)
	for spec in [[Vector3(0.4, 9.5, 30), Vector3(-9.0, 1.5, zc - 4.0)], [Vector3(0.4, 9.5, 30), Vector3(9.0, 1.5, zc - 4.0)],
			[Vector3(18, 9.5, 0.4), Vector3(0, 1.5, zc - 16.0)], [Vector3(18, 9.5, 0.4), Vector3(0, 1.5, zc + 6.5)]]:
		var b := Props.solid(self, spec[0], spec[1], Color.WHITE)
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
		b.add_to_group("player_only")      # yalnız oyuncuyu tutar: rakipler sınırın dışından koşarak gelir
		_bounds.append(b)
	if side == "B":
		_start = Vector3(0, 0.05, zc - 6.0)
		_face = LandWalls.BREACH + Vector3(0, 2.0, 0)
		_spawn_line = [Vector3(-2.5, 0, zc + 3.5), Vector3(0, 0, zc + 4.0), Vector3(2.5, 0, zc + 3.5)]
	else:
		_start = Vector3(0, 0.05, zc - 5.5)
		_face = Vector3(0, 1.5, zc - 14.0)
		_spawn_line = [Vector3(-3.0, 0, zc - 12.0), Vector3(0, 0, zc - 13.0), Vector3(3.0, 0, zc - 12.0)]
	duel = Duel.new()
	hud.add_child(duel)
	duel.finished.connect(_on_finished)
	best = int(GameState.stats.get("arena_best_" + side, 0))
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
		return
	_run()


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_ARENA_TITLE_" + side), 44, Color("f2e6c9")], [tr("UI_ARENA_SUB") % best, 20, Color(1, 1, 1, 0.7)]], 2.4)
	hud.clear_card()
	player.global_position = _start
	player.face(_face)
	if not GameState.autotest:
		preload("res://scripts/autoload/fare.gd").kilitle()
	await hud.fade_to(0.0, 0.8)
	hud.bark("SPK_NIHAT", "D_ARENA_N_" + side, 4.0)
	player.frozen = false
	while not over:
		wave += 1
		var v := GameState.autotest_variant if GameState.autotest else ""
		if (wave % 10 == 0 or (v.ends_with("gun") and wave == 1)) and not v.ends_with("cannon"):
			await _gun_wave()
			if GameState.autotest and wave >= 3:
				_report(true)
				return
			continue
		if wave % 5 == 0 or (v.ends_with("cannon") and wave == 1):
			await _cannon_wave()
			if GameState.autotest and wave >= 3:
				_report(true)
				return
			continue
		await _wave()
		if over:
			break
		if GameState.autotest and wave >= 3:
			_report(true)
			return
		duel.hp = minf(100.0, duel.hp + 30.0)
		await hud.card([[tr("UI_ARENA_WAVE_DONE") % wave, 28, Color("ffd070")]], WAVE_BREAK)
		hud.clear_card()
	await _game_over()


func _wave() -> void:
	var n := mini(1 + wave / 2 + (1 if _missed > 0 else 0), 3)
	var skill := minf(0.25 + wave * 0.07, 0.92)
	mod = MODS[(wave / 3 - 1) % MODS.size()] if wave % 3 == 0 else ""
	if GameState.autotest and GameState.autotest_variant == "mods":
		mod = MODS[(wave - 1) % MODS.size()]      # test: üç dalgada üç değiştirici
	if GameState.autotest and GameState.autotest_variant.ends_with("gunner"):
		mod = "gunner"
	duel.stamina_regen = 0.55 if mod == "fatigue" else 1.0
	duel.dmg_mult = 1.3 if mod == "veterans" else 1.0
	if mod == "veterans":
		skill = minf(skill + 0.12, 0.95)
	if mod != "":
		await hud.card([[tr("UI_ARENA_MOD_" + mod.to_upper()), 26, Color("ff9a6a")]], 1.6)
		hud.clear_card()
	hud.set_objective(tr("UI_ARENA_WAVE") % [wave, n])
	Audio.sfx("crowd_camp", -2.0, 0.9 + wave * 0.02)
	# Bölük hâlinde koşarak gelirler (yoktan belirmezler): Bizans'ta moloz dilinden gediğe tırmanarak, Osmanlı'da
	# peribolosun iki yanından. Aynı anda oyuncuya en çok iki (sonra üç) kişi saldırır, ötekiler sırasını bekler.
	if melee == null:
		melee = Melee.of(self, duel, player, "spathion" if side == "B" else "kilij")
		melee.hud = hud
		melee.cekilir = false      # arenada düşürülen sayılır: son rakip kaçmaz
	melee.max_on_player = 2 if wave < 5 else 3
	var list: Array[Duelist] = []
	for i in n:
		var d := _make_enemy(skill)
		var dest: Vector3 = _spawn_line[i % _spawn_line.size()]
		var from := dest + (Vector3(randf_range(-1.5, 1.5), 0, 5.0) if side == "B" else Vector3(-7.0 if i % 2 == 0 else 7.0, 0, -1.0))
		if side == "B":
			from.y = LandWalls.outside_y(from.x, from.z)       # moloz dilinin üstü (hendeğin dibi değil)
		melee.arrive(d, from, dest, [], i * 0.45)
		melee.add_foe(d)
		list.append(d)
	Audio.sfx("war_cry", -3.0, randf_range(0.95, 1.05))
	duel.start(player, list, "spathion" if side == "B" else "kilij")
	if mod == "shahi":
		_shahi_loop(wave)
	var gn: Gunner = null
	if mod == "gunner":
		var zc := LandWalls.BREACH.z
		var at := LandWalls.on_rubble(LandWalls.BREACH + Vector3(2.4, 0, 1.2)) if side == "B" else Vector3(2.4, 0, zc - 14.0)
		gn = Gunner.spawn(self, at, player, hud, 4.0)
	var won: bool = await duel.finished
	if gn:
		await gn.settle_test()
		gunner_shots += gn.shots
		gunner_dodged += gn.dodged
		gn.stop()
	for d in list:
		if d.state == Duelist.St.DEAD:
			continue          # ceset yerde kalır (Duelist.CORPSE_CAP aşılınca en eskisi görüş dışında silinir)
		var tw := create_tween()
		tw.tween_interval(1.5)
		tw.tween_callback(d.queue_free)
	kills += duel.kills
	duel.kills = 0
	hud.set_objective("")
	if not won:
		over = true


## Şahi dalgası: her 9-13 sn'de uyarı, ağır çekim, gülle oyuncunun 3 m yakınına iner; dibindeysen can gider.
func _shahi_loop(w: int) -> void:
	while is_inside_tree() and duel.active and wave == w:
		await get_tree().create_timer(randf_range(9.0, 13.0), false).timeout      # menüde sayılmaz (uyarı ve gülle menü açıkken geliyordu)
		if not duel.active or wave != w:
			return
		hud.bark("SPK_LOOKOUT", "D20_L_WARN_1", 2.0)
		Audio.stinger("warn", -6.0)
		Fx.slowmo(0.5, 1.4, 0.4)
		var at := player.global_position + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
		Vfx.dust(self, at + Vector3(0, 0.1, 0), 0.4)
		await get_tree().create_timer(1.6, false).timeout
		if not duel.active:
			return
		walls.fire_flash()
		walls.impact(at + Vector3(0, 0.6, 0))
		Audio.sfx("explosion_big", -3.0)
		if player.global_position.distance_to(at) < 2.2:
			duel.hp = maxf(0.0, duel.hp - 25.0)
			Fx.edge(Color("ff2a1a"), 0.8, 0.6)
			player.stagger(0.8)
			if duel.hp <= 0.0:
				duel.stop()
				duel.finished.emit(false)


func _make_enemy(skill: float) -> Duelist:
	var d: Duelist
	if side == "B":
		# Osmanlı: azap (sarık), Anadolu askeri, yeniçeri (börk); yüksek dalgalarda daha çok yeniçeri
		var jan := randf() < clampf((wave - 2) * 0.2, 0.0, 0.8)
		var coat: Color = Color("2f5fa8") if jan else [Color("8a6a4a"), Color("6a4a3a"), Color("b3262d")][randi() % 3]
		d = Duelist.new({"coat": coat, "pants": Color("e8e0d0"), "hat": "bork" if jan else "turban", "mustache": true, "beard": randf() < 0.4},
			"kilij", skill, false)
		d.name_key = "SPK_JANISSARY" if jan else "SPK_AZAP"
	else:
		var genoese := randf() < 0.35
		d = Duelist.new({"coat": Color("8a8e96") if genoese else [Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a")][randi() % 3],
			"pants": Color("3a2a22"), "hat": "helm", "beard": randf() < 0.6, "mustache": true}, "spathion", skill, true)
		d.name_key = "SPK_GENOESE" if genoese else "SPK_DEFENDER"
	d.damage = (14.0 + wave * 1.5) * GameState.diff("foe_dmg")
	d.max_hp = (70.0 + wave * 6.0) * GameState.diff("foe_hp") * (1.0 + 0.12 * _missed)
	d.skill = clampf(d.skill + GameState.diff("foe_skill"), 0.1, 0.95)
	d.hp = d.max_hp
	return d


## Top dalgası: üç atış hakkı. Bizans: gediğin molozunda top, ovadan yürüyen bölük. Osmanlı: top molozda, surların
## arasından (peribolos) gelen savunucular.
func _cannon_wave() -> void:
	_missed = 0
	var zc := LandWalls.BREACH.z
	var out := 1.0 if side == "B" else -1.0
	if _gun == null:
		_build_gun(out)
	# Bizans: ovadaki bölük sınır duvarının ötesinde; atış süresince o duvar uzağa çekilir
	var far_wall: StaticBody3D = _bounds[3] if side == "B" else null
	var far_z := 0.0
	if far_wall:
		far_z = far_wall.position.z
		far_wall.position.z = zc + 48.0
	var company: Array[Node3D] = []
	var c0 := Vector3(randf_range(-3.0, 3.0), 0, zc + 30.0) if side == "B" else Vector3(randf_range(-3.0, 3.0), 0, zc - 11.0)
	for i in 4:
		var s := Soldier.new(Color("2f5fa8") if side == "B" else Color("7a2a24"), "stand", "bork" if side == "B" else "helm")
		add_child(s)
		s.position = c0 + Vector3((i % 2 - 0.5) * 1.6, 0, (i / 2) * 1.5 * out)
		s.rotation.y = PI if side == "B" else 0.0
		company.append(s)
	_crew.objective_head = tr("UI_ARENA_CANNON") % 3
	hud.set_objective(_crew.objective_head)
	await hud.card([[tr("UI_ARENA_CANNON_TITLE"), 28, Color("ffd070")]], 1.6)
	hud.clear_card()
	_crew.target = func() -> Vector3:
		var sum := Vector3.ZERO
		var k := 0
		for s in company:
			if is_instance_valid(s) and s.visible:
				sum += s.global_position
				k += 1
		return (sum / k if k > 0 else c0) + Vector3(0, 0.9, 0)
	var hits := 0
	for shot in 3:
		if company.filter(func(s): return is_instance_valid(s) and s.visible).is_empty():
			break
		_drill.start()
		var acc: float = await _drill.fired
		if acc >= 0.99:
			hits += 1
			# İsabet: en yakın asker yere serilir
			var t: Vector3 = _crew.last_impact
			var best: Node3D = null
			for s in company:
				if is_instance_valid(s) and s.visible and (best == null or s.global_position.distance_to(t) < best.global_position.distance_to(t)):
					best = s
			if best:
				var tw := best.create_tween()      # asker silinince tween de biter
				tw.tween_property(best, "rotation:x", deg_to_rad(-85.0) * out, 0.5)
				# Ayak tabanından devrildiği için gövde yarı yarıya yere girmesin: gövde kalınlığı kadar yukarı
				tw.parallel().tween_property(best, "position:y", best.position.y + 0.24, 0.5)
				tw.tween_property(best, "visible", false, 0.0).set_delay(1.2)
		await get_tree().create_timer(0.8, false).timeout
	_missed = 3 - hits
	cannon_hits += hits
	hud.set_objective("")
	for s in company:
		if is_instance_valid(s):
			s.queue_free()
	if far_wall:
		far_wall.position.z = far_z
	player.frozen = false
	player.global_position = _start
	player.face(_face)
	await hud.card([[tr("UI_ARENA_CANNON_DONE") % hits, 26, Color("ffd070")]], WAVE_BREAK)
	hud.clear_card()


## Tüfek dalgası: gediğin molozunun tepesinden, koşarak gelen 4 kişilik bölüğe 4 atış. Bizans: ovadan hendeğe inip
## dil boyunca gediğe; Osmanlı: peribolostan yamaca. Vurulmayanlar bir sonraki dövüşü zorlaştırır (_missed).
func _gun_wave() -> void:
	_missed = 0
	var zc := LandWalls.BREACH.z
	var out := 1.0 if side == "B" else -1.0
	# Koşanların yolundaki görünmez sınır duvarı atış süresince uzağa çekilir
	var far_wall: StaticBody3D = _bounds[3] if side == "B" else _bounds[2]
	var far_z := far_wall.position.z
	far_wall.position.z = zc + 48.0 * out
	var runners: Array = []
	for i in 4:
		var x0 := -4.0 + i * 2.6
		var path: Array
		if side == "B":
			path = [Vector3(x0, 0, zc + 26.0), Vector3(x0 * 0.4, 0, zc + 10.0), Vector3(x0 * 0.15, 0, zc + 2.6)]
		else:
			path = [Vector3(x0 * 1.6, 0, zc - 14.5), Vector3(x0 * 0.6, 0, zc - 9.0), Vector3(x0 * 0.2, 0, zc - 4.6)]
		runners.append({"coat": Color("8a6a4a") if side == "B" else Color("7a2a24"), "hat": "turban" if side == "B" else "helm",
			"path": path, "delay": i * 1.8})
	player.frozen = true
	player.global_position = LandWalls.on_rubble(LandWalls.BREACH + Vector3(0, 0, 0.4 * out)) + Vector3(0, 0.05, 0)
	player.face(Vector3(0, -1.0, zc + 18.0 * out))
	await hud.card([[tr("UI_ARENA_GUN_TITLE"), 28, Color("ffd070")]], 1.6)
	hud.clear_card()
	player.frozen = false
	var ground := LandWalls.outside_y if side == "B" else LandWalls.rubble_y
	var res: Dictionary = await GunRange.run(self, hud, player, {"runners": runners, "ground": ground,
		"objective": tr("UI_ARENA_GUN") % 4})
	var hits: int = res["hits"]
	gun_hits += hits
	_missed = mini(res["missed"], 3)
	far_wall.position.z = far_z
	player.frozen = false
	player.global_position = _start
	player.face(_face)
	await hud.card([[tr("UI_GUN_DONE") % hits, 26, Color("ffd070")]], WAVE_BREAK)
	hud.clear_card()


func _build_gun(out: float) -> void:
	var at := LandWalls.on_rubble(LandWalls.BREACH + Vector3(-2.5, 0, 0))
	_gun = Node3D.new()
	add_child(_gun)
	_gun.global_position = at
	_gun.rotation.y = PI if out > 0.0 else 0.0           # namlu -Z: Bizans'ta ovaya (+z), Osmanlı'da şehre (-z)
	Props.box(_gun, Vector3(0.9, 0.35, 1.8), Vector3(0, 0.3, 0.2), Color("5a3e26"))
	for sx: float in [-0.5, 0.5]:
		Props.cyl(_gun, 0.3, 0.1, Vector3(sx, 0.3, 0.6), Color("3a2a1c"), Vector3(0, 0, 90), 10)
	var pv := Node3D.new()
	pv.name = "Pivot"
	pv.position = Vector3(0, 0.7, 0.2)
	_gun.add_child(pv)
	Props.cyl(pv, 0.2, 1.8, Vector3(0, 0, -0.4), Color("7a5020"), Vector3(90, 0, 0), 10)
	Props.cyl(pv, 0.25, 0.18, Vector3(0, 0, -1.25), Color("6a4418"), Vector3(90, 0, 0), 10)
	var mz := Node3D.new()
	mz.name = "Muzzle"
	mz.position = Vector3(0, 0, -1.36)
	pv.add_child(mz)
	EsyaModel.top_kucuk(_gun, pv)      # G28: yeni modeller açıkken kundak ve namlu modelle
	_crew = CannonCrew.new()
	add_child(_crew)
	_crew.player = player
	_crew.hud = hud
	_crew.pivot = pv
	_crew.muzzle = mz
	_crew.recoil_node = _gun
	_crew.aim_spot = _gun.to_global(Vector3(0, 0, 2.3))
	_crew.aim_back = 2.6
	_crew.supplies = {"powder": _gun.to_global(Vector3(-2.2, 0, 1.8)), "ball": _gun.to_global(Vector3(1.3, 0, 1.2)),
		"wad": _gun.to_global(Vector3(2.4, 0, 1.8)), "rammer": _gun.to_global(Vector3(3.6, 0, 1.6))}
	_crew.spawn = ["powder", "wad", "ball"]
	_crew.target = func() -> Vector3: return LandWalls.BREACH
	_crew.hit_radius = 3.0
	_crew.tolerance = 12.0
	_crew.ground_y = 0.0
	_crew.zemin = LandWalls.outside_y if out > 0.0 else LandWalls.rubble_y      # kara: düşen gülle toprak savurur
	_crew.load_radius = 2.4
	_crew.design_elev = 6.0
	_crew.pitch_min = -15.0
	_crew.pitch_max = 25.0
	_crew.yaw_limit = 30.0
	_crew.setup()
	_drill = GunDrill.new()
	hud.add_child(_drill)
	_drill.bind(_crew)


func _on_finished(_won: bool) -> void:
	pass


func _game_over() -> void:
	player.frozen = true
	hud.menu_kapali = true        # bu kartta Esc/Start ana menüye döner: duraklatma menüsü (tuşla ya da odak kaybında) açılmaz
	var survived := wave - 1
	if survived > best:
		best = survived
		GameState.bump_stat("arena_best_" + side, survived, true)
	var rank := record_run(survived)
	await hud.fade_to(0.6, 0.8)
	var lines := [[tr("UI_ARENA_OVER"), 40, Color("ff7a5a")],
		[tr("UI_ARENA_RESULT") % [survived, kills, duel.parries, best], 22, Color("f2e6c9")]]
	lines.append_array(_table_lines(rank))
	lines.append([GameState.pad_text(tr("UI_ARENA_AGAIN")), 18, Color(1, 1, 1, 0.7)])
	await hud.card(lines, 0.0)
	if GameState.autotest:
		# Sonsuz kipte her koşu ölümle biter; test üçüncü dalgada keser. Bot üçüncü dalgaya ulaşıp orada düştüyse
		# dalgalar, kayıt ve kip (top, tüfek, tüfekçi) denenmiş olur: düşmek botun şansıdır (CI'da =osm_gun bir koşuda
		# üçüncü dalgada düştü, öbüründe 82 canla bitirdi). Öldürme ve kip sayıları _report'ta yine aranır.
		_report(wave >= 3)
		return
	# Dövüşün son basışları sonucu okutmadan geçmesin: ilk 1 sn sayılmaz, sol tık / E / Space de yeniden başlatmaz (kart
	# "Enter" diyor). Kolda Start hem "pause" hem "continue": önce ana menü sorulur.
	await get_tree().create_timer(1.0, false).timeout
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed("pause"):
			GameState.skip_title = false
			GameState.change_scene("res://scenes/chapter1.tscn")
			return
		if Input.is_action_just_pressed("continue"):
			GameState.replay_scene()
			return


## Rekor tablosu: her tarafın en iyi beş koşusu (dalga, öldürme, karşılama, tarih). Döner: bu koşunun sırası (0..4, -1 giremedi)
func record_run(survived: int) -> int:
	var key := "arena_runs_" + side
	var runs: Array = (GameState.stats.get(key, []) as Array).duplicate(true)
	var me := {"w": survived, "k": kills, "p": duel.parries, "d": Time.get_date_string_from_system()}
	runs.append(me)
	runs.sort_custom(func(a, b): return a["w"] > b["w"] or (a["w"] == b["w"] and a["k"] > b["k"]))
	runs = runs.slice(0, 5)
	GameState.stats[key] = runs
	GameState.bump_stat("arena_runs_total")      # meta'yı da yazar
	return runs.find(me)


func _table_lines(rank: int) -> Array:
	var out := [[tr("UI_ARENA_TABLE"), 20, Color("ffd070")]]
	var runs: Array = GameState.stats.get("arena_runs_" + side, [])
	for i in runs.size():
		var r: Dictionary = runs[i]
		var col := Color("ffe08a") if i == rank else Color(1, 1, 1, 0.75)
		out.append([tr("UI_ARENA_TABLE_ROW") % [i + 1, int(r["w"]), int(r["k"]), int(r["p"]), String(r["d"])], 16, col])
	return out


func _report(ok: bool) -> void:
	Engine.time_scale = 1.0
	var rank := record_run(wave)
	if rank < 0 or (GameState.stats.get("arena_runs_" + side, []) as Array).is_empty():
		printerr("AUTOTEST: rekor tablosuna yazılmadı")
		ok = false
	var v := GameState.autotest_variant
	var special := v.ends_with("cannon") or v.ends_with("gun")
	var pass_ := ok and wave >= 3 and kills >= (2 if special else 4)
	if v.ends_with("cannon"):
		pass_ = pass_ and cannon_hits >= 1
	if v.ends_with("gun"):
		pass_ = pass_ and gun_hits >= 1
	if v.ends_with("gunner"):
		pass_ = pass_ and gunner_shots >= 1 and gunner_dodged >= 1
	# Osmanlı arenasında rakipler kalkanlı: bot tekmeyle kalkan açmayı denemiş olmalı
	if side == "O" and not special:
		pass_ = pass_ and duel.kicks >= 1
	if not pass_:
		printerr("AUTOTEST: dalga=%d öldürülen=%d can=%.0f" % [wave, kills, duel.hp])
	print("AUTOTEST %s arena side=%s waves=%d kills=%d parries=%d kicks=%d finishers=%d cannon_hits=%d gun_hits=%d gunner=%d/%d hp=%.0f" % ["PASS" if pass_ else "FAIL",
		side, wave, kills, duel.parries, duel.kicks, duel.finishers, cannon_hits, gun_hits, gunner_dodged, gunner_shots, duel.hp])
	get_tree().quit(0 if pass_ else 1)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.global_position = _start
	player.face(_face)
	var list: Array[Duelist] = []
	for i in 2:
		var d := _make_enemy(0.5)
		add_child(d)
		d.position = _spawn_line[i] + (Vector3(0, 0, -2.5) if side == "B" else Vector3(0, 0, 7.0))
		list.append(d)
	duel.start(player, list, "spathion" if side == "B" else "kilij")
	player.frozen = false
	await get_tree().create_timer(1.2).timeout
	list[0].state = Duelist.St.WINDUP
	list[0].dir = Duelist.DIR_RIGHT
	list[0]._t = 0.0
	list[0].windup_time = 3.0
	duel.aim = Duelist.DIR_LEFT
	player.face(list[0].global_position + Vector3(0, 1.4, 0))
	duel.blocking = true
	await get_tree().create_timer(1.6).timeout
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join("arena_%s_01.png" % side))
	print("shot: arena_%s_01.png" % side)
	duel.attack(Duelist.DIR_TOP)
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join("arena_%s_02.png" % side))
	print("shot: arena_%s_02.png" % side)
	if "--poses" in OS.get_cmdline_user_args():
		var e := list[0]
		e.global_position = player.global_position + (-player.global_transform.basis.z) * 2.4
		e.global_position.y = 0.0
		list[1].visible = false
		for st in ["guard", "windup"]:
			for dd in 3:
				if st == "guard":
					e.state = Duelist.St.IDLE
					e.guard = dd
					e._guard_want = dd
					duel.aim = dd
					e._think = 99.0
				else:
					e.state = Duelist.St.WINDUP
					e.dir = dd
					e._t = 0.0
					e.windup_time = 99.0
					e._feint = false
				await get_tree().create_timer(0.6).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join("pose_%s_%d.png" % [st, dd]))
	get_tree().quit()
