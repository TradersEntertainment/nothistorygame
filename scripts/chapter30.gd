extends Node3D
## Bölüm 30 (Bizans tarafı) — Blakherna (Tolga · 12 Mayıs 1453, gece yarısı, saray önündeki surun yürüyüş yolu).
##
## Osmanlılar saray önündeki tek sura gece hücumu yapar. Tolga sur yolundadır:
##   1. ovadan merdiven taşıyanlara tüfek (GunRange runners): vurulan merdiven sura varmaz
##   2. sura dayanan merdivenleri it (merdivenin başında E basılı); tırmanan tepeye varırsa sur yoluna çıkar
##   3. sur yoluna çıkanlarla kılıç (StoryDuel; en az bir kişi, kuleden)
##   4. İmparator atını bırakıp sur yoluna çıkar, meşalelerin arasında. Tespit karesi.
##   30.1 Sur yolu tutuldu (en çok bir kişi çıktı, dövüş kazanıldı) · 30.2 Sur yoluna çıkıldı, güçlükle atıldılar
##   Dallanma v3: Haliç'teki topçu (18b) burada tanınır. Gülleleri köprüye isabet ettiyse (18B.1) savunucu beş atış
##   verir, suya düştüyse (18B.2) üç.
##   --autotest[=lose|bridge_ok|bridge_bad]   (varsayılan: 30.1; bridge_ok: 18B.1, bridge_bad: 18B.2)

const LADDERS := [-12.0, -4.0, 6.0, 14.0]
const CLIMB_TIME := 11.0
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const PUSH_NEED := 0.8
const TILT := 16.0
const WALK := Blachernae.WALK_Y
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const RAMPA_DIP := Vector3(-13.6, 0.05, Blachernae.WALL_Z0 - 5.7)      # sura çıkan taş merdivenin ayağı
const MAZGAL := Vector3(1.0, WALK, Blachernae.WALL_Z1 - 1.0)

var walls: Blachernae
var player: Player
var hud: Hud
var cam: TespitCam
var emperor: Person
var phase := "intro"
var _outcome := ""
var gun_shots := 0
var gun_hits := 0
var _rifle_shots := 4         # 18b'nin izi: köprüyü vuran topçuya beş, gülleleri suya düşene üç
var _gun_giver: Soldier
var pushed := 0
var boarders := 0
var _duel_won := true
var _ladders: Array = []          # {"node": Ladder, "climber": Soldier, "t": float, "x": float, "state": "up"|"gone"}
var _focus := ""
var _hold := 0.0
var _photo := ""
var _t := 0.0


func _ready() -> void:
	GameState.snapshot(30)
	if GameState.autotest and GameState.autotest_variant.begins_with("bridge_"):
		GameState.chapter_outcomes[18] = "18B.1" if GameState.autotest_variant == "bridge_ok" else "18B.2"
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	walls = Blachernae.new()
	walls.bolum = "30"
	# Yeni sette (TAŞIMA-9) merdivenlerin tepesi dişe değil korkuluğa yaslanır: o x'lerde diş kurulmaz (görünüş)
	walls.dissiz = LADDERS
	add_child(walls)
	walls.build_guards([])
	preload("res://scripts/level/savas_alani.gd").hucum.call_deferred(self, 0.0, Rect2(-40.0, 9.0, 80.0, 44.0), 30)      # surdan görünen çiğnenmiş ova
	preload("res://scripts/level/savas_alani.gd").yuruyus_izi.call_deferred(self, WALK, -18.6, 18.6, Blachernae.WALL_Z0, Blachernae.WALL_Z1 - 0.6, LADDERS)
	preload("res://scripts/level/savas_alani.gd").sur_yolu.call_deferred(self, WALK, Blachernae.WALL_Z0, Blachernae.WALL_Z1 - 0.6, 0.0)
	preload("res://scripts/level/savas_alani.gd").sur_dibi.call_deferred(self, 0.0, Blachernae.WALL_Z1, -19.0, 19.0, LADDERS)
	walls.night_assault(LADDERS + [6.0, -6.0], false)
	emperor = Person.new({"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "stemma", "face": "emperor", "beard": true,
		"mustache": true, "hair": Color("6a6a6a"), "robe": Color("5a2a6a")})
	emperor.set_meta("spk", "SPK_EMPEROR")
	emperor.position = Vector3(-6.0, WALK, Blachernae.WALL_Z0 + 1.2)
	add_child(emperor)
	preload("res://scripts/npc/imparator_takim.gd").tak(emperor)      # 30o'daki aynı adam: meşale ve belde kılıç
	emperor.visible = false
	emperor.look_target = player
	# Sur yolundaki savunucular (yüz ve meşale)
	for k in 5:
		var d := Soldier.new([Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a"), Color("8a8e96"), Color("5a2a6a")][k], "stand", "helm")
		d.set_meta("no_talk", true)
		d.set_meta("spk", "SPK_DEFENDER")       # kartta en yakın savunucu
		# Oyuncunun (x 1) ve merdivenlerin (x −12, −4, 6, 14) önünde durmasınlar
		var dx: float = [-28.0, -8.0, 10.0, 28.0, 33.0][k]       # kulelerin (x ±20, ±40) içinde değil
		d.position = Vector3(dx, WALK, Blachernae.WALL_Z1 - 1.2)
		d.rotation.y = 0.0
		add_child(d)
		d.equip(["spear", "sword_shield", "spear", "sword_shield", "spear"][k])
		if k == 2:
			_gun_giver = d                  # tüfeği bu savunucu uzatır (elde kendiliğinden beliriyordu)
		_savunucular.append(d)
	player.focus_changed.connect(_on_focus)
	_okcular_kur()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.autotest and GameState.autotest_variant in ["kare", "yuru"]:
		_tasima9()
	elif GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ akış

var _ladder_n := 2
var _savunucular: Array = []      # sur yolundaki beş savunucu
var _nisan: Array = []            # ovadaki okçular ve surdan taş atan savunucular (Nisanci)
var _merdivenciler: Array = []    # merdiven taşıyan bölükler: surdan atılan taşların hedefi


## Tehdit görünen kişilerden gelir: ovada merdivenlerin arasında üç okçu sur yoluna ok atar (oyuncu dişin ardındaysa
## vuramaz), sur yolundaki iki kılıçlı savunucu merdiven taşıyanların başına taş yuvarlar, ötekiler oktan sakınır
func _okcular_kur() -> void:
	if GameState.autotest_variant in ["kare", "yuru"]:
		return
	for d: Soldier in _savunucular:
		DostTepki.tak(d, player, {})
	for i in 3:
		var x: float = [-8.0, 1.6, 10.2][i]
		var z: float = Blachernae.WALL_Z1 + float([15.5, 17.0, 14.5][i])
		var o := Soldier.new([Color("2e4a7a"), Color("7a2a24"), Color("6a4a2a")][i], "stand", "bork")
		o.set_meta("no_talk", true)
		o.set_meta("no_rally", true)
		o.position = Vector3(x, Blachernae.zemin_y(x, z), z)
		o.rotation.y = PI
		add_child(o)
		o.equip("bow")
		_nisan.append(Nisanci.tak(o, player, {"silah": "yay", "dost": _savunucular, "pay": 0.0, "hasar": 5.0, "bekle": Vector2(2.6, 4.8),
			"menzil": 44.0, "yurur": false, "alev": 0.35}))
	for k: int in [1, 3]:
		_nisan.append(Nisanci.tak(_savunucular[k], player, {"silah": "tas", "dost": _merdivenciler, "pay": 0.0, "bekle": Vector2(2.0, 3.6), "yurur": false}))


func _nisan_dur() -> void:
	for n in _nisan:
		if is_instance_valid(n):
			(n as Node).call("dur")
	_nisan.clear()


func _run() -> void:
	hud.set_fade(1.0)
	_ova_kur()
	await hud.card([[tr("UI_CH30_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH30_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	Audio.ambience("amb_wall_night")
	Audio.intensity(2, "walls_night")
	# Şehir tarafından, taş merdivenin ayağından başlar: sura çıkarken Nihat anlatır, savunucu yukarıdan "Mazgala geç!"
	# der (otuz saniye mazgalın önünde kıpırdamadan dinleniyordu)
	player.global_position = RAMPA_DIP
	player.face(Vector3(-6.0, WALK + 1.0, Blachernae.WALL_Z0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ30_MAZGAL"), MAZGAL + Vector3(0, 1.2, 0))
	if GameState.autotest:
		player.global_position = MAZGAL + Vector3(0, 0.05, 0)
	hud.say_chain([["SPK_NIHAT", "D30_N_01"], ["SPK_DEFENDER", "D30_D_01"], ["SPK_TOLGA", "D30_T_01"]])
	while player.global_position.y < WALK - 0.5 or Vector2(player.global_position.x - MAZGAL.x, player.global_position.z - MAZGAL.z).length() > 2.2 or hud.chain_busy():
		await get_tree().process_frame
	await _gun()
	await _ladders_phase()
	await _fight()
	await _emperor()
	await _end_chapter()


var _kosan := {}          # tüfeğin hedefleri (GunRange.hazirla)
var _bekleyen := {}       # x → ovada omzunda merdivenle sırasını bekleyen bölük


## Merdivenciler baştan ovada, yedek bölüklerin hizasında bekler: koşu onların olduğu yerden başlar (ovanın ortasında
## birden beliriyor, atış bitince de oldukları yerde yok oluyorlardı)
func _ova_kur() -> void:
	for x: float in LADDERS:
		var l := _boluk_kur(x)
		_bekleyen[x] = l
		(l["node"] as Node3D).visible = true
		for c: Node3D in l["team"]:
			c.visible = true
		l["stage"] = "carry"
		_carry_step(l, 0.0)
		l["stage"] = "wait"
	var runners: Array = []
	for i in 4:
		var x: float = LADDERS[i]
		runners.append({"coat": [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8"), Color("e8e0d0")][i], "hat": ["azap", "bork", "turban", "azap"][i],
			"path": [Vector3(x + 6.0, 0, 46.0), Vector3(x + 2.0, 0, 26.0), Vector3(x, 0, Blachernae.WALL_Z1 + 3.0)], "delay": i * 1.6, "ladder": true})
	var hz: Dictionary = await GunRange.hazirla(self, player, {"runners": runners})
	for s: Soldier in hz["men"]:
		var yol: Array = s.get_meta("path")
		var p: Vector3 = yol[0]
		p.y = Blachernae.zemin_y(p.x, p.z)
		s.global_position = p
		s.face_toward(yol[-1])
		s.visible = true
	_kosan = hz


## 1. Ovadan merdiven taşıyanlar koşar; Tolga sur yolundan tüfekle (vurulan bölük merdivenini bırakır)
func _gun() -> void:
	phase = "gun"
	hud.set_objective("")
	# Haliç'teki topçu (18b): köprüyü vurduysa beş atış, gülleleri suya düştüyse üç. Tüfek baştan savunucunun elinde; "Al
	# sana beş atış" derken uzatır (18b oynanmadıysa ilk sözüyle)
	var satir: Array = [["SPK_DEFENDER", "D30_D_GUN"]]
	match Siege.outcome(18):
		"18B.1":
			_rifle_shots = 5
			satir.append(["SPK_DEFENDER", "D30_D_GUNNER_OK"])
		"18B.2":
			_rifle_shots = 3
			satir.append(["SPK_DEFENDER", "D30_D_GUNNER_BAD"])
	if is_instance_valid(_gun_giver):
		var home := _gun_giver.global_position
		var tufek := Handover.tufek_goster(_gun_giver)
		var ver := [false]
		(satir.back() as Array).append(func() -> void: ver[0] = true)
		hud.say_chain(satir)
		var bk := 0.0
		while not ver[0] and bk < 12.0:
			await get_tree().process_frame
			if not get_tree().paused:
				bk += get_process_delta_time()
		await Handover.hand_rifle(self, player, _gun_giver, tufek)
		var back := create_tween()
		back.tween_property(_gun_giver, "global_position", home, 0.05 if Stage.fast() else 1.2)
	else:
		hud.say_chain(satir)
	while _kosan.is_empty():
		await get_tree().process_frame
	var res: Dictionary = await GunRange.run(self, hud, player, {"hazir": _kosan, "kosar_biter": true, "shots": _rifle_shots,
		"limit": 26.0 + maxf(0.0, _rifle_shots - 4) * 5.5, "speed": 2.4, "objective": tr("UI_OBJ30_GUN") % _rifle_shots,
		"look": Vector3(0, 1.0, 30.0), "ground": Blachernae.zemin_y,
		"son_soz": func(isabet: int) -> void: await hud.say_chain([["SPK_TOLGA", "D20_T_GUN_GOOD" if isabet >= 2 else "D30_T_GUN_BAD"]])})      # "bu alet" derken tüfek elde
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	player.frozen = false


## 2. Merdivenler: vurulmayan bölüklerin merdivenleri sura dayanır. Başına gidip E basılı tut: merdiven devrilir.
func _ladders_phase() -> void:
	phase = "ladders"
	var n := maxi(2, 4 - gun_hits)
	_ladder_n = n
	# Merdivenler Tolga konuşurken ovadan yola çıkar; "Dayadılar!" ilk merdiven sura dayanınca bağırılır (yedi saniye
	# önce, sur boşken söyleniyordu). Oyuncu bu sürede serbest: dayanacağı yere koşar
	for n2 in _nisan:
		if is_instance_valid(n2) and (n2 as Node).get("silah") == "yay":
			(n2 as Node).set("pay", 0.3)
	var bagirdi := false
	for i in n:
		_spawn_ladder(LADDERS[(i * 3) % 4] if i < 4 else LADDERS[i % 4], i * 2.5)
	player.frozen = false
	_update_objective()
	var bot := 0.0
	while _ladders.any(func(l): return l["state"] == "up"):
		await get_tree().process_frame
		if get_tree().paused:           # duraklatmada tırmanış ilerlemez
			continue
		var dt := get_process_delta_time()
		for l: Dictionary in _ladders:
			if l["state"] != "up":
				continue
			if l["stage"] == "wait":
				l["t"] = float(l["t"]) + dt
				if float(l["t"]) >= 0.0:
					l["stage"] = "carry"
					l["st"] = 0.0
					(l["node"] as Node3D).visible = true
					for c: Node3D in l["team"]:
						c.visible = true
					# Görünür olmadan önce yerlerine: eskiden bir kare dünyanın ortasında (0, 0, 0), surun içinde duruyorlardı
					_carry_step(l, 0.0)
				continue
			if l["stage"] != "climb":
				_carry_step(l, dt)
				if l["stage"] != "climb":
					continue
			if not bagirdi:
				bagirdi = true
				hud.say_chain([["SPK_DEFENDER", "D30_D_LADDERS"]])
			l["t"] = float(l["t"]) + dt
			var lad: Ladder = l["node"]
			var k := clampf(float(l["t"]) / CLIMB_TIME, 0.0, 1.0)
			# Basamak basamak (ortak tırmanma animasyonu): gövde merdivene paralel, eller ve ayaklar basamaklarda;
			# zamanlama aynı (CLIMB_TIME), merdivenin ucunu geçmez
			var cs: Soldier = l["climber"]
			var ca: Node = CLIMB.of(cs)
			if ca == null:
				ca = CLIMB.attach(cs, lad, 0.0, "30")
				ca.blend_from(cs.global_position, 0.5)
			ca.follow(lad.height * k * 0.92)
			if k >= 1.0:
				_board(l)
		_update_objective()
		if GameState.autotest and GameState.autotest_variant != "lose":
			bot -= dt
			var up: Array = _ladders.filter(func(l): return l["state"] == "up" and l["stage"] == "climb" and float(l["t"]) >= 1.0)
			if not up.is_empty():
				var l: Dictionary = up[0]
				player.global_position = Vector3(float(l["x"]), WALK + 0.05, Blachernae.WALL_Z1 - 1.0)
				_hold += dt
				_pole_show(_hold / PUSH_NEED)
				hud.set_chase(tr("UI_CH30_PUSH"), _hold / PUSH_NEED, false, false)
				if _hold >= PUSH_NEED:
					_pole_show(-1.0)
					_push(l)
		elif not GameState.autotest:
			var near: Dictionary = {}
			for l: Dictionary in _ladders:
				# Yalnız sura dayanmış merdiven itilir (ovada yatay taşınırken boş korkuluktan devriliyordu)
				if l["state"] == "up" and l["stage"] == "climb" and Vector2(player.global_position.x - float(l["x"]), player.global_position.z - (Blachernae.WALL_Z1 - 1.0)).length() < 1.8:
					near = l
			if not near.is_empty() and Input.is_action_pressed("interact"):
				_hold += dt
				_pole_show(_hold / PUSH_NEED)
				hud.set_chase(tr("UI_CH30_PUSH"), _hold / PUSH_NEED, false, false)
				if _hold >= PUSH_NEED:
					_pole_show(-1.0)
					_push(near)
			elif _hold > 0.0:
				_hold = 0.0
				_pole_show(-1.0)
				hud.set_chase("", 0.0)
			hud.set_prompt(tr("UI_PROMPT30_PUSH") if not near.is_empty() else "")
	_pole_show(-1.0)
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_objective("")


## Merdiveni itmek için çatallı sırık: iki elde, ucu merdivenin başına dayanır; E basılı tutuldukça ileri itilir ve
## titrer (eskiden elde hiçbir şey yokken merdiven kendiliğinden devriliyordu, sağ elde kumanda duruyordu).
## p < 0: sırık bırakılır.
var _pole: Node3D
var _pole_hand_back := false


func _pole_show(p: float) -> void:
	if p < 0.0:
		if is_instance_valid(_pole) and _pole.visible:
			_pole.visible = false
			player.free_hold = Vector3.INF
			if _pole_hand_back:
				player.show_remote(true)
		return
	if not is_instance_valid(_pole):
		_pole = Node3D.new()
		_pole.visible = false          # aşağıdaki "eller sırıkta" dalı ilk itişte de çalışsın (yeni düğüm görünür doğar:
		                               # ilk merdivende kumanda sağ elde kalıyordu)
		_pole.set_meta("transient", true)
		player.camera.add_child(_pole)
		Props.cyl(_pole, 0.035, 2.4, Vector3(0, 0, -1.0), Color("7a5a3a"), Vector3(-90, 0, 0), 6)
		for sx: float in [-0.09, 0.09]:
			Props.cyl(_pole, 0.022, 0.3, Vector3(sx, 0, -2.3), Color("5a5a60"), Vector3(-90, 0, sx * 120.0), 5)
		Props.strip_outlines(_pole)
		EsyaModel.k38_el(_pole, "catal_sirik", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))      # G38: demir çatallı sırık
	if not _pole.visible:
		_pole.visible = true
		_pole_hand_back = player._hand_shown
		player.show_remote(false)                             # sırık iki elde: sağ eldeki eşya ve el görünmez
		player.free_hold = Vector3(0.08, -0.37, -0.62)        # sol el sırığın üstünde
	var k := clampf(p, 0.0, 1.0)
	_pole.position = Vector3(0.12, -0.42 + k * 0.06, -0.35 - k * 0.3) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.006 * k
	_pole.rotation_degrees = Vector3(14.0 + k * 4.0, -6.0, 0)
	if _pole.has_node("GModel"):
		player.sol_tut(_pole.transform * Vector3(0, 0, -0.32), -_pole.basis.z)      # yumruk sırığı sarar, itince sırıkla gider


## Bekleyen bölük (yoksa yenisi) sıraya girer: delay sn sonra yola çıkar
func _spawn_ladder(x: float, delay: float) -> void:
	var l: Dictionary = _bekleyen[x] if _bekleyen.has(x) else _boluk_kur(x)
	_bekleyen.erase(x)
	l["t"] = -delay
	_merdivenciler.append_array(l["team"])
	_ladders.append(l)


var _boluk_n := 0


func _boluk_kur(x: float) -> Dictionary:
	var bn := _boluk_n
	_boluk_n += 1
	var lh := WALK + 0.6
	var lad := Ladder.new(lh, TILT, Color("6a4a2c"))
	var bz := Blachernae.WALL_Z1 + lh * sin(deg_to_rad(TILT)) + 0.12
	var base := Vector3(x, Blachernae.zemin_y(x, bz), bz)
	lad.position = base
	add_child(lad)
	lad.visible = false
	# Merdiveni üç kişilik bölük taşır (yatay, omuz hizasında, dibi önde); biri tırmanır, ikisi dibini tutar
	var team: Array = []
	for k in 3:
		var c := Soldier.new([Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][(bn + k) % 3], "stand", ["azap", "bork", "azap"][k])
		c.set_meta("no_talk", true)
		c.set_meta("climber", true)
		c.set_meta("no_turn", true)
		c.rotation.y = PI
		add_child(c)
		c.visible = false
		c.set_meta("kaftan", [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][(bn + k) % 3])
		team.append(c)
	return {"node": lad, "climber": team[0], "team": team, "t": 0.0, "x": x, "state": "up",
		"stage": "wait", "st": 0.0, "base": base}


const CARRY_T := 5.5       # ovadan surun dibine taşıma (sn)
const RAISE_T := 1.3       # merdiveni kaldırıp sura dayama
const CARRY_FROM := 34.0   # surun dibinden ne kadar uzaktan gelirler (m)


## Taşıma ve dayama: merdiven yatay (dibi önde) omuz hizasında gelir, dipte kalkıp sura yaslanır.
## Taşıyanlar merdivenin iki yanında, yüzleri sura dönük yürür.
func _carry_step(l: Dictionary, dt: float) -> void:
	var lad: Ladder = l["node"]
	var team: Array = l["team"]
	var base: Vector3 = l["base"]
	l["st"] = float(l["st"]) + dt
	var flat := deg_to_rad(90.0 + TILT)            # düğümün x dönüşü: merdiven yerde, sur tarafından dışarı doğru uzanır
	if l["stage"] == "carry":
		var k := clampf(float(l["st"]) / CARRY_T, 0.0, 1.0)
		var at := base + Vector3(0, 1.35, CARRY_FROM * (1.0 - k))
		lad.position = at
		lad.rotation.x = flat
		for i in team.size():
			var c: Soldier = team[i]
			var along := 1.0 + i * 2.0                    # merdiven boyunca (dipten)
			var side := 0.55 if i % 2 == 0 else -0.55
			c.global_position = Vector3(at.x + side, Blachernae.zemin_y(at.x + side, at.z + along), at.z + along)
			if c.rig:
				c.rig.activity = ""
		if k >= 1.0:
			l["stage"] = "raise"
			l["st"] = 0.0
	elif l["stage"] == "raise":
		var k := clampf(float(l["st"]) / RAISE_T, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		lad.position = base + Vector3(0, 1.35 * (1.0 - e), 0)
		lad.rotation.x = lerpf(flat, 0.0, e)
		# İkisi dibe gelip iter, tırmanacak olan merdivenin önünde bekler
		for i in team.size():
			var c: Soldier = team[i]
			var to := base + Vector3((0.0 if i == 0 else (0.7 if i == 1 else -0.7)), 0, 0.9 if i == 0 else 1.4)
			to.y = Blachernae.zemin_y(to.x, to.z)
			c.global_position = c.global_position.lerp(to, clampf(dt * 4.0, 0.0, 1.0))
		if k >= 1.0:
			l["stage"] = "climb"
			l["t"] = 0.0
			Audio.sfx("land_thud", -4.0, 0.8)
			Vfx.dust(self, base + Vector3(0, 0.2, -0.3), 0.6)
			for i in range(1, team.size()):
				var c: Soldier = team[i]
				if c.rig:
					c.rig.activity = ""


func _push(l: Dictionary) -> void:
	_hold = 0.0
	hud.set_chase("", 0.0)
	l["state"] = "gone"
	pushed += 1
	Audio.sfx("whoosh_fly", -4.0, 0.6)
	var lad: Ladder = l["node"]
	var c: Soldier = l["climber"]
	var ca: Node = CLIMB.of(c)
	if ca:
		ca.release(true, "fall")
	c.set_meta("no_turn", true)   # +z'ye savrulurken yaw 0'a dönmesin: sırtüstü geriye düşer
	c.rotation.y = PI
	if c.rig:
		c.rig.activity = "fall"
	var dus := c.global_position + Vector3(0, 0, 6.0)
	dus.y = Blachernae.zemin_y(dus.x, dus.z)
	var tw := create_tween().set_parallel()
	tw.tween_property(c, "rotation:x", -1.4, 1.0).set_ease(Tween.EASE_IN)
	# Merdiven yere dek devrilir ve orada kalır (yarı yolda yok oluyordu): surun dibinde itilenler birikir
	tw.tween_property(lad, "rotation:x", deg_to_rad(88.0 + TILT), 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "global_position", dus, 1.0).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		Audio.sfx("land_thud", -2.0, 0.7)
		Vfx.dust(self, Vector3(float(l["x"]), 0.2, Blachernae.WALL_Z1 + 8.0), 1.0))
	# Düşen adam bir süre yatar, doğrulup topallayarak geri çekilir
	tw.chain().tween_interval(2.2)
	tw.chain().tween_property(c, "rotation:x", 0.0, 0.9)
	tw.chain().tween_callback(func():
		if c.rig:
			c.rig.activity = ""
		c.set_meta("no_turn", false))
	tw.chain().tween_callback(_ovaya_cekil.bind(c, 1.6))
	# Dipte tutan ikisi merdiven devrilince geri kaçar
	for i in range(1, (l.get("team", []) as Array).size()):
		var h: Soldier = l["team"][i]
		h.set_meta("no_turn", false)
		var run := create_tween()
		run.tween_interval(0.4 + i * 0.15)
		run.tween_callback(_ovaya_cekil.bind(h, 4.6))
	hud.bark("SPK_TOLGA", "D30_T_PUSH", 2.0)
	_update_objective()


## Merdiveni devrilen bölük yedeklerin hizasına döner, orada durup sura bakar (kaçarken ovanın ortasında yok oluyordu)
func _ovaya_cekil(c: Soldier, hiz: float) -> void:
	if not is_instance_valid(c):
		return
	var a := c.global_position
	var b := Vector3(a.x + randf_range(-1.6, 1.6), 0.0, Blachernae.WALL_Z1 + 36.0 + randf_range(0.0, 3.0))
	var tw := c.create_tween()
	tw.tween_method(func(u: float) -> void:
		var p := a.lerp(b, u)
		p.y = Blachernae.zemin_y(p.x, p.z)
		c.global_position = p, 0.0, 1.0, maxf(b.z - a.z, 1.0) / hiz)
	tw.tween_callback(func() -> void: c.face_toward(Vector3(c.global_position.x, 0.0, Blachernae.WALL_Z1)))


var _boarded: Array = []       # sur yoluna çıkıp bekleyenler (dövüşte bunların yerinde dövüşülür)


func _board(l: Dictionary) -> void:
	l["state"] = "gone"
	l["cikti"] = true
	boarders += 1
	# Mazgaldan sur yoluna atlar, kılıcını çeker, oyuncuya döner (yoktan belirmesin)
	var c: Soldier = l["climber"]
	var lad: Ladder = l["node"]
	var top := lad.top_exit()
	var walk := Vector3(float(l["x"]), WALK, Blachernae.WALL_Z1 - 1.3)
	var ca: Node = CLIMB.of(c)
	if ca:
		ca.release(true, "")
	if c.rig:
		c.rig.activity = ""
	c.equip("sword_shield" if _boarded.size() % 2 == 0 else "sword")      # dövüşe bu hâliyle girer
	var tw := create_tween()
	tw.tween_property(c, "global_position", top + Vector3(0, 0.4, 0), 0.35)
	tw.tween_property(c, "global_position", walk, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Audio.sfx("land_thud", -8.0, 1.1)
		c.set_meta("no_turn", false)
		c.look_target = player)
	_boarded.append(c)
	hud.bark("SPK_DEFENDER", "D30_D_BOARD", 2.5)
	Audio.stinger("warn", -8.0)
	_update_objective()


func _update_objective() -> void:
	if phase != "ladders":
		return
	var left := _ladders.filter(func(l): return l["state"] == "up").size()
	# Önce tepeye en yakın tırmanan; dayanan yoksa en önce gelecek merdivenin yeri
	var en: Dictionary = {}
	var dayali := false
	for l: Dictionary in _ladders:
		if l["state"] != "up":
			continue
		var d: bool = l["stage"] == "climb"
		if en.is_empty() or (d and not dayali) or (d == dayali and _ilerleme(l) > _ilerleme(en)):
			en = l
			dayali = d
	var yazi := tr("UI_OBJ30_LADDERS") % left if dayali else tr("UI_OBJ30_GELIYOR")
	var x: float = en["x"] if not en.is_empty() else INF
	if yazi == _obj_yazi and x == _obj_x:
		return
	_obj_yazi = yazi
	_obj_x = x
	hud.set_objective(yazi if left > 0 else "", Vector3(x, WALK + 1.0, Blachernae.WALL_Z1 - 0.6) if left > 0 else null)


var _obj_yazi := ""
var _obj_x := INF


## Merdivenin ne kadar yaklaştığı: bekleyen < taşınan < kaldırılan < tırmanılan
func _ilerleme(l: Dictionary) -> float:
	match String(l["stage"]):
		"wait":
			return float(l["t"])
		"carry":
			return 10.0 + float(l["st"])
		"raise":
			return 20.0 + float(l["st"])
	return 30.0 + float(l["t"])


## Dövüşe sığmayan dördüncü asker geldiği merdivenden geri iner (İmparator sahnesinin sonuna dek dikilip bakıyordu)
func _geri_in(c: Soldier) -> void:
	c.look_target = null
	c.set_meta("no_turn", true)
	var x := c.global_position.x
	var tw := create_tween()
	tw.tween_property(c, "global_position", Vector3(x, WALK + 0.9, Blachernae.WALL_Z1 - 0.1), 0.6)
	tw.tween_callback(func():
		c.rotation.y = PI
		if c.rig:
			c.rig.activity = "climb_a")
	tw.tween_property(c, "global_position", Vector3(x, 0.0, Blachernae.WALL_Z1 + (WALK + 0.6) * sin(deg_to_rad(TILT)) + 0.5), 5.0)
	tw.tween_callback(func(): c.visible = false)


func _on_focus(id: String) -> void:
	_focus = id


## 3. Sur yoluna çıkanlar (en az biri kuleden iner)
func _fight() -> void:
	phase = "duel"
	_nisan_dur()
	player.hp = Player.MAX_HP      # okla yenen çizik dövüşün dengesini değiştirmesin
	# Kimse kuleden inmediyse (varsayılan rota) "yan kuleden iniyorlar" denmez: sur yolunda kalmış biri vardır
	await hud.say("SPK_DEFENDER", "D30_D_DUEL" if boarders > 0 else "D30_D_DUEL_STAY")
	var specs := []
	var n := clampi(1 + boarders, 1, 3)
	var zc := (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5
	var used: Array = []
	for k in n:
		var z := zc + (k % 2) * 0.6 - 0.3
		var at := Vector3(INF, WALK, z)
		var burada := false
		var kaftan: Color = [Color("b3262d"), Color("6a5040"), Color("2f5fa8")][k]
		var baslik: String = ["azap", "bork", "turban"][k]
		if k < _boarded.size() and is_instance_valid(_boarded[k]):
			# Sur yoluna çıkmış olan asker: dövüşen onun yerine geçer (aynı yerde, yoktan belirmez) — ama yalnız
			# oyuncunun gördüğü ve yakın bir yerdeyse. Sahibi (27 Kasım): rakip kule sütununun arkasında kalıyor,
			# kamera karanlık duvara bakıyor, düello okları duvarın üstüne çiziliyordu.
			var cand := (_boarded[k] as Node3D).global_position
			cand.y = WALK
			if absf(cand.x - player.global_position.x) < 9.0 and _duel_spot_ok(cand, used):
				at = cand
				burada = true      # olduğu yerde, kendi kaftanıyla dövüşe girer (gizlenip altı metre geriden koşuyordu)
				kaftan = (_boarded[k] as Node3D).get_meta("kaftan", kaftan)
				baslik = "azap"
			(_boarded[k] as Node3D).visible = false
		if at.x == INF:
			at = _duel_spot(k, z, used)
		used.append(at)
		specs.append({"pos": at, "blade": "kilij",
			"shield": k % 2 == 0, "name": "SPK_SOLDIER", "look": {"coat": kaftan,
			"pants": Color("e8e0d0"), "hat": baslik, "mustache": true, "beard": k == 1}, "here": burada})
	for k in range(n, _boarded.size()):
		if is_instance_valid(_boarded[k]):
			_geri_in(_boarded[k])
	player.frozen = false
	# Rakip yan kulenin kapısından çıkıp sur yolu boyunca koşup gelir (altı metre ötede birden beliriyordu)
	var kule := -KAPI_X if player.global_position.x > 0.0 else KAPI_X
	_kule_x = kule
	var r: Dictionary = await StoryDuel.fight(self, hud, player, specs, "spathion", 0.42, 75.0, {"from": Vector3(kule, WALK, 2.3)})
	_duel_won = r["won"]
	player.frozen = false
	hud.say_chain([["SPK_TOLGA", "D30_T_DUEL" if _duel_won else "D30_T_LOST"]])


const KAPI_X := 15.5           # kulelerin sur yoluna açılan kapıları (30o'daki yer)
var _kule_x := KAPI_X


## Düello rakibinin yeri: oyuncunun iki yanında, sur yolunun zemini olan, oyuncunun gözünden göğsüne engelsiz görülen,
## öteki rakiplerden 1 m uzak ilk nokta (kule, mazgal, kapı sövesi arada kalmasın)
func _duel_spot(k: int, z: float, used: Array) -> Vector3:
	var px := player.global_position.x
	for off: float in [3.2, -3.2, 4.4, -4.4, 2.6, -2.6, 5.6, -5.6]:
		var cand := Vector3(px + off + signf(off) * k * 1.2, WALK, z)
		if _duel_spot_ok(cand, used):
			return cand
	return Vector3(px + 3.2 + k * 1.2, WALK, z)


func _duel_spot_ok(p: Vector3, used: Array) -> bool:
	for u: Vector3 in used:
		if Vector2(u.x - p.x, u.z - p.z).length() < 1.0:
			return false
	var space := get_world_3d().direct_space_state
	var down := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.8, 0), 1)
	down.exclude = [player.get_rid()]
	var fl := space.intersect_ray(down)
	if fl.is_empty() or absf((fl["position"] as Vector3).y - p.y) > 0.4:
		return false
	var eye := player.global_position + Vector3(0, player.eye_height, 0)
	var los := PhysicsRayQueryParameters3D.create(eye, p + Vector3(0, 1.3, 0), 1)
	los.exclude = [player.get_rid()]
	var hit := space.intersect_ray(los)
	return hit.is_empty() or (hit["collider"] as Node).is_in_group("persons")


## Sura dayalı kalan en yakın merdivenin yeri (yoksa INF)
func _kacis_merdiveni(p: Vector3) -> float:
	var en := INF
	for l: Dictionary in _ladders:
		if l.get("cikti", false) and absf(float(l["x"]) - p.x) < absf(en - p.x):
			en = l["x"]
	return en


## 4. İmparator sur yoluna çıkar (merdivenden), meşalelerin arasında. Tespit karesi.
func _emperor() -> void:
	phase = "emperor"
	# Sur yolunda boş bir yer: dövüşten kalanların (yenilgide ayakta kalan rakip) içinde ya da kulenin içinde değil
	var px := player.global_position.x
	# Sur yolunun batı ucundaysa (tek merdivende oyuncu orada kalabilir) İmparator doğu yanına gelir: batıda kule ve
	# rampa var, orada havada ve duvarın ardında kalıyordu (VISAUDIT float/hidden)
	var order: Array = [6.0, 7.5, 4.5, -6.0, -7.5, 9.0, -9.0] if px < -4.0 else [-6.0, -7.5, -4.5, 6.0, 7.5, -9.0, 9.0]
	var at := Vector3(px + float(order[0]), WALK, Blachernae.WALL_Z0 + 1.6)
	for dx: float in order:
		var c := Vector3(px + dx, WALK, Blachernae.WALL_Z0 + 1.6)
		if not Unclip.crowded(emperor, c, 1.6) and not Unclip.in_solid(emperor, c, 0.3):
			at = c
			break
	# Dövüşten geri çekilenler (yenilgide rakipler) geldikleri merdivenden ya da kule kapısından çıkar; İmparator taş
	# rampadan (x −14..−6) çıkıp sur yoluna yürür (eskiden sur yolunda aniden beliriyordu, rakipler birden yok oluyordu).
	var stair_lo := Vector3(-14.0, 0.0, Blachernae.WALL_Z0 - 6.0)
	var stair_hi := Vector3(-6.0, WALK, Blachernae.WALL_Z0 - 0.2)
	var retreating := false
	var n_ret := 0
	for d in find_children("*", "Duelist", false, false):
		var dn := d as Node3D
		if dn == null or not dn.visible or dn.has_meta("corpse") or not dn.find_children("*", "Person", true, false).filter(
				func(q: Node) -> bool: return q.has_meta("corpse")).is_empty():
			continue      # yerde yatan geri çekilmez (ceset sur yolu boyunca kayıp rampadan iniyordu)
		retreating = true
		# Rampadan inişi tween yürütür, zemini takip etmez: rampanın tepesinde (sur yolu 12,0, rampa 11,7) havada sayılıyordu
		# (CI'da VISAUDIT float; yalnız rakip geri çekildiğinde)
		dn.set_meta("no_ground", true)
		for pc in dn.find_children("*", "Person", true, false):
			pc.set_meta("no_ground", true)
		# Aralıklı çıkarlar: aynı noktaya aynı anda yürüyüp iç içe girmesinler (VISAUDIT overlap)
		var dw := dn.create_tween()
		dw.tween_interval(0.9 * float(n_ret))
		var kacis := _kacis_merdiveni(dn.global_position)
		if kacis != INF:
			# Geldiği merdivenden geri iner (şehrin içine koşup rampanın dibinde yok oluyordu)
			var kenar := Vector3(kacis, WALK, Blachernae.WALL_Z1 - 1.0)
			dw.tween_property(dn, "global_position", kenar, clampf(dn.global_position.distance_to(kenar) / 4.5, 0.2, 2.4))
			dw.tween_property(dn, "global_position", Vector3(kacis, WALK + 0.9, Blachernae.WALL_Z1 - 0.1), 0.5)
			dw.tween_callback(func() -> void:
				for pc in dn.find_children("*", "Person", true, false):
					(pc as Person).set_activity("climb_a"))
			dw.tween_property(dn, "global_position", Vector3(kacis, 0.0, Blachernae.WALL_Z1 + (WALK + 0.6) * sin(deg_to_rad(TILT)) + 0.5), 4.0)
		else:
			# Sura dayalı merdiven kalmadıysa çıktığı kule kapısına kaçar
			var kapi := Vector3(_kule_x, WALK, 2.3)
			dw.tween_property(dn, "global_position", kapi, clampf(dn.global_position.distance_to(kapi) / 5.0, 0.4, 3.4))
		dw.tween_callback(func(): dn.visible = false)
		n_ret += 1
	if retreating:
		await get_tree().create_timer(3.2 + 0.9 * float(n_ret - 1), false).timeout
	emperor.global_position = stair_lo
	emperor.visible = true
	var climb := create_tween()
	climb.tween_property(emperor, "global_position", stair_hi, 4.0)
	climb.tween_callback(func(): hud.say_chain([["SPK_DEFENDER", "D30_D_EMPEROR"]]))      # meşalesi merdivenin başında görününce
	climb.tween_property(emperor, "global_position", at, 2.2)
	hud.set_objective("")
	await climb.finished
	for d in _savunucular:
		if is_instance_valid(d) and (d as Node3D).global_position.distance_to(emperor.global_position) < 16.0:
			(d as Soldier).look_target = emperor
	var target := Node3D.new()
	emperor.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	while hud.chain_busy():
		await get_tree().process_frame
	hud.set_objective(tr("UI_OBJ30_PHOTO"), emperor.global_position + Vector3(0, 2.0, 0))
	cam = TespitCam.new(player, hud, target, "siege30")
	hud.add_child(cam)
	cam.max_dist = 30.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	cam.stop()
	player.frozen = true
	hud.set_objective("")
	# Kare uzaktan alındıysa İmparator Tolga'nın yanına gelir: adını on metre öteden sormaz
	player.face(emperor.global_position + Vector3(0, 1.6, 0))
	await Stage.approach(emperor, player.global_position, 2.3, 1.5)
	player.face(emperor.global_position + Vector3(0, 1.6, 0))
	# 6b, 10H ya da 12B'de (Son Akşam) görmüştü, adını hiç duymadı (12B'de "Adın ne, yabancı?" diyordu)
	var met_e: bool = GameState.has_met("emperor") or String(GameState.chapter_outcomes.get(12, "")).begins_with("12B")
	await hud.say("SPK_EMPEROR", "D30_E_01_KNOWN" if met_e else "D30_E_01")
	await hud.say("SPK_TOLGA", "D30_T_EMPEROR")
	# İmparator sözünü sur boyunca yürürken bitirir, askerlerine bakar; oyuncu yanında (donup dinliyordu)
	player.frozen = false
	var ex := emperor.global_position.x
	Stage.walk_on_ground(emperor, Vector3(ex + (3.4 if ex < player.global_position.x else -3.4), WALK, emperor.global_position.z), func(_x: float, _z: float) -> float: return WALK, 0.7)
	await hud.say_chain([["SPK_EMPEROR", "D30_E_02"], ["SPK_NIHAT", "D30_N_END"]])
	_outcome = "30.1" if boarders <= 1 and _duel_won else "30.2"
	Siege.record(30, _photo, "SIEGE_NOTE_30_%s_B" % _outcome.split(".")[1])


func _process(delta: float) -> void:
	_t += delta
	_t9_sure()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(30, _outcome)
	await Siege.show_page(hud, 30)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(30)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW30_TITLE")
	c.nodes = [
		{"id": "walk", "key": "FLOW30_WALK", "pos": Vector2(0.5, 0.12)},
		{"id": "30.1", "key": "FLOW_30_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "30.2", "key": "FLOW_30_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "emperor", "key": "FLOW30_EMPEROR", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["walk", "30.1"], ["walk", "30.2"], ["30.1", "emperor"], ["30.2", "emperor"]]
	for k in ["walk", _outcome, "emperor"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH30_STATS") % [gun_hits, gun_shots, pushed, boarders, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("30"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "30.1", "lose": "30.2"}.get(v, "30.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("30", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and gun_shots >= 3
	ok = ok and _rifle_shots == {"bridge_ok": 5, "bridge_bad": 3}.get(v, 4)
	if v == "lose":
		ok = ok and boarders >= mini(2, _ladder_n) and not _duel_won
	else:
		ok = ok and pushed >= mini(2, _ladder_n) and boarders == 0 and _duel_won
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s)" % [expected, _outcome, not page.is_empty(), cam != null and cam.done])
	print("AUTOTEST %s chapter=30 variant=%s outcome=%s gun=%d/%d pushed=%d boarders=%d duel=%s rifle=%d" % ["PASS" if ok else "FAIL", v,
		_outcome, gun_hits, gun_shots, pushed, boarders, _duel_won, _rifle_shots])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot_png(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	_spawn_ladder(6.0, 0.0)
	(_ladders[0]["node"] as Node3D).visible = true
	(_ladders[0]["climber"] as Node3D).visible = true
	var lad: Ladder = _ladders[0]["node"]
	CLIMB.attach(_ladders[0]["climber"], lad, lad.height * 0.7, "30")
	emperor.visible = true
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(-4.0, WALK + 2.6, Blachernae.WALL_Z0 + 1.0)
	cv.look_at(Vector3(6.0, WALK - 2.0, Blachernae.WALL_Z1 + 2.0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c30_cover.png")
	get_tree().quit()


# ================================================================ TAŞIMA-9 kare / yürüyüş (tests/_ist/tasima9_bot.gd)

## =kare: sabit kameralardan altı an + iki yakın mazgal (sahibinin "oyuncak gibi" ölçütü: 0,6 m); --dialogshots=<klasör>.
## =yuru: gerçek Player botu sur yolunu (orta parça x −15…15) ve iç taş rampayı iner/çıkar.
func _tasima9() -> void:
	var BOT := load("res://tests/_ist/tasima9_bot.gd")
	var set_ad := "eski" if walls.eski else "yeni"
	var Y := WALK + Player.EYE
	if GameState.autotest_variant == "kare":
		_spawn_ladder(6.0, 0.0)
		var l: Dictionary = _ladders[0]
		(l["node"] as Node3D).visible = true
		(l["climber"] as Node3D).visible = true
		CLIMB.attach(l["climber"], l["node"], (l["node"] as Ladder).height * 0.7, "30")
		emperor.visible = true
		await BOT.kare(self, player, hud, [
			["acilis", Vector3(1.0, Y, 2.2), Vector3(1.0, 2.0, 30.0), 72.0],
			["sur_yolu_yakin", Vector3(2.5, Y, 2.9), Vector3(8.5, 12.6, 4.4), 72.0],
			["kule", Vector3(11.0, Y, 2.3), Vector3(20.0, 14.5, 5.0), 72.0],
			["merdiven", Vector3(6.0, Y + 0.3, 4.2), Vector3(6.0, 4.0, 7.8), 72.0],
			["saray_onu", Vector3(-3.0, Y, 1.0), Vector3(0.0, 7.0, -18.0), 72.0],
			["gece_genel", Vector3(34.0, 26.0, 46.0), Vector3(0.0, 7.0, 0.0), 60.0],
			["mazgal_yakin", Vector3(-0.1, Y, 3.4), Vector3(-0.1, 12.9, 4.6), 72.0],
			["mazgal_ova", Vector3(0.9, Y, 3.4), Vector3(2.0, 12.4, 12.0), 72.0],
		], set_ad)
		return
	await BOT.yuru(self, player, hud, Vector3(1.0, WALK + 0.05, 2.3), [
		["sur_dogu", Vector3(15.0, WALK, 2.3), WALK],
		["sur_bati", Vector3(-15.0, WALK, 2.3), WALK],
		["merdiven_basi", Vector3(-6.0, WALK, 0.9), WALK],
		["rampa_in", Vector3(-13.6, 0.0, -5.7), NAN],
		["rampa_cik", Vector3(-6.2, WALK, -0.4), NAN],
		["sur_yoluna", Vector3(-6.0, WALK, 1.8), WALK],
	], set_ad)


## TAŞIMA-9 süre tablosu (yalnız autotest): evre değişince bir önceki evrenin oyun süresi (ölçekli delta; eski | yeni aynı
## komutla karşılaştırılır). Satır: T9SURE evre=<ad> sure=<sn>
var _t9_faz := ""
var _t9_bas := 0.0


func _t9_sure() -> void:
	if not GameState.autotest or phase == _t9_faz:
		return
	if _t9_faz != "":
		print("T9SURE evre=%s sure=%.2f set=%s" % [_t9_faz, _t - _t9_bas, "eski" if walls.eski else "yeni"])
	_t9_faz = phase
	_t9_bas = _t

