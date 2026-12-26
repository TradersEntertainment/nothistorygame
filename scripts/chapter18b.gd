extends Node3D
## Bölüm 18 (Bizans tarafı) — Fıçı Köprü, surdan (Tolga · Mayıs başı 1453, Haliç surları).
##
## Osmanlıların Haliç'in iç ucunda kurduğu fıçı köprünün öbür yüzü. Tolga Haliç surunun üstünde küçük bir Bizans topunun
## ekibindedir. Kaynaklar savunucuların büyük toplarını pek kullanamadığını yazar: geri tepme kendi surlarını sarsıyordu.
## Her atıştan önce barut miktarı seçilir (az: sur güvende, menzil kısa · çok: menzil tam, sur çatlar), sonra GunDrill.
## Köprünün ucundaki top karşılık verir. Tespit: köprü ve üstündeki top.
##   18B.1 Köprüye isabet (en az bir) · 18B.2 Gülleler suya düştü
##   --autotest[=miss]   (varsayılan: 18B.1)

const DON := preload("res://scripts/level/donanma.gd")
const SHOTS := 3
const WALL_Z := 62.0
const WALK_Y := 9.6
const BRIDGE_Z0 := 2.0
const SEC_LEN := 3.0
const SECTIONS := 11
const DECK_Y := 0.7

var player: Player
var hud: Hud
var gunner: Person
var gun: Node3D
var bridge_gun: Node3D
var sections: Array[Node3D] = []
var drill: GunDrill
var gun_crew: CannonCrew
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var hits := 0
var cracks := 0
var _acc := 0.0
var _photo := ""
var _t := 0.0
var bridge_men: Array[Soldier] = []
var _konan: MultiMeshInstance3D        # korkulukta ve istifte duran martılar
## Surdaki mızraklıların ortak işareti (reserve_loop): kendi kendine ilerlemez, karşı ateşte hep birlikte çökerler
var _siper := {"phase": "idle", "t": 0.0, "dur": 1.0e9, "at": -100.0}
var _dedi := {}                        # bu bölümde söylenmiş replikler
var _dosemede := false                 # son gülle köprünün döşemesine düştü
var _yatik := {}                       # köprü bölümü → isabetten sonra döşemesine düşen gülle sayısı
var _catlaklar: Array[MeshInstance3D] = []
var _catlak_yer: Node3D                # topçunun eğilip baktığı yer
var _sepet: Node3D
var _usta_t := 0.0
var _dusus := 0.0


func _ready() -> void:
	GameState.snapshot(18)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", false))
	hud.set_signal(0)
	drill = GunDrill.new()
	hud.add_child(drill)
	drill.fired.connect(func(a: float): _acc = a)
	_build()
	_setup_gun_crew()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4a86c8")
	sm.sky_horizon_color = Color("bcd8ec")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color("c8d8e8")
	e.fog_density = 0.0022
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)      # öğle: güneş güneyde, şehrin üstünde (18. bölümdeki gibi; kuzeyde, Osmanlı kıyısının üstündeydi)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	SkyBody.attach(self, sun)
	# Haliç: su, karşıda Osmanlı kıyısı (tepeler, ordugâh, köprü malzemesi, kadırgalar); bu yanda Haliç surları ve şehir
	# Su çizgisi dört yüz metre cetvelle çekilmiş gibiydi: köprü başının iki yanında koylar ve burunlar
	var koy := func(x: float) -> float: return smoothstep(26.0, 52.0, absf(x)) * (2.6 * sin(x * 0.062 + 0.7) + 1.5 * sin(x * 0.151 + 2.0) - 2.6)
	Horn.kiyi_egri = koy
	Horn.build(self, WALL_Z, Rect2(), Vector2(-20.0, 20.0), 1811, true, false, true, "", "horn_bridge")
	Horn.kiyi_egri = Callable()
	World1453.build(self, "horn_bridge", [Rect2(-Horn.WORLD_E, -Horn.WORLD_E, Horn.WORLD_E * 2.0, Horn.WORLD_E + WALL_Z + 3.0)], false)
	# Köprünün kıyı başı: Haliç'in kumsalı burada bir dil gibi suya uzanır (su çizgisi 5 m gerideydi: köprü suda başlıyor, fıçı
	# istifi ve başındaki adam suyun içinde duruyordu); üstünde kısa iskele ve kalas rampa (18. bölümdeki köprü başı)
	var kum := Node3D.new()
	kum.position.y = 0.33
	add_child(kum)
	_kum_h = DON.kumsal(kum, -34.0, 34.0, -9.5, 2.4, 0.03 - 0.33, Color("6e5e42"), 18, Color("3b3226"), func(x: float) -> float: return -7.0 * smoothstep(10.0, 30.0, absf(x)), 0.16)
	for s: float in [-1.0, 1.0]:      # iki yanda kumsalın devamı (koyları izler), kıyısında köpük
		DON.kumsal(kum, minf(s * 33.0, s * 170.0), maxf(s * 33.0, s * 170.0), -15.5, -4.6, 0.03 - 0.33, Color("6e5e42"), 18, Color("3b3226"), koy, 0.16)
	DON.iskele(self, Vector3(0, DECK_Y, 0.5), 5.0, 3.0, [1.3], 18, Color("8a6440"))
	Props.set_pattern(Props.ramp(self, Vector3(0, kum_y(0.0, -3.4), -3.4), Vector3(0, DECK_Y, -1.0), 4.6, Color.WHITE), Color("8a6440"), "wood")
	# Çalışan ve bekleyen askerler, fıçı yığını
	var dd := Dressing.new(1812)
	for row in 3:
		for k in 5 - row:
			DON.fici_yatik(self, Vector3(-7.5 + k * 0.82 + row * 0.41, kum_y(-6.0, -5.0) + 0.4 + row * 0.7, -5.0), 0.41, 1.2)
	var ky: Array = []
	for i in 7:
		for m in 2:
			ky.append([Vector3(3.6 - 0.15 * ((i + m) % 3), 0.08, 0.26), Vector3(5.86 + m * 0.28, kum_y(6.0, -5.5) + 0.05 + i * 0.11, -5.5 + 0.06 * sin(i * 2.0 + m)), Color("9a7248").darkened(0.07 * ((i + m) % 4)), Vector3(0, 90.0 + 1.5 * sin(i * 1.7), 0)])
	preload("res://scripts/level/mutfak.gd").kalaslar(self, ky)
	dd.build(self)
	var men: Array = []
	if not Scenery.HALK0:      # ASCI 44: 2,6 m arayla dizili sekiz kişi yerine üç küme (konuşan, oturan, köprüyü gösteren)
		var halk: Array = []
		for i in 3:
			halk.append_array(Scenery._halk_kumesi(Vector3(-9.5 + i * 8.6, 0.3, -7.6 - (i % 2) * 1.6), [3, 2, 3][i], func(x: float, z: float) -> float: return kum_y(x, z), 1816 + i, 0.0))
		Crowd.idle_vary(Crowd.place(self, halk, true, false), {"max_mm": 3, "turn": 0.25})
		Crowd.yumusak(self, halk)
	for i in (8 if Scenery.HALK0 else 0):
		men.append([Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(-10.0 + i * 2.6, 0.3, -6.0 - (i % 3) * 1.5)), Horn.COATS[i % 6]])
	Horn.figures(self, men)
	# Köprü: tamamlanmış yedi bölüm, ucunda top
	for i in SECTIONS:
		var s := Node3D.new()
		s.position = Vector3(0, 0, BRIDGE_Z0 + SEC_LEN * (i + 0.5))
		add_child(s)
		for sx: float in [-1.3, 1.3]:
			DON.fici_yatik(s, Vector3(sx, 0.15, 0), 0.57, 2.2)
		DON.kopru_doseme(s, DECK_Y + 0.005, SEC_LEN, i)
		for zz: float in [-0.6, 0.6]:
			var bg := Node3D.new()
			bg.position = Vector3(0, -0.085, zz)      # döşemenin altında: halat kalasların üstünden çıkmasın
			s.add_child(bg)
			DON.kopru_bagi(bg)
		for sx: float in [-2.15, 2.15]:
			DON.korkuluk(s, Vector3(sx, DECK_Y, 0), SEC_LEN, 0.9, i * 2 + int(sx > 0.0))
		sections.append(s)
	# Martılar: korkuluk dikmelerine ve fıçı istifine konmuş, su üstünde dönen
	load("res://scripts/level/gulls.gd").make(self, Vector3(-16.0, 0, 34.0), 8, 20.0, 15.0, 181)
	_konan = load("res://scripts/level/gulls.gd").konan(self, [[Vector3(-2.15, DECK_Y + 0.955, BRIDGE_Z0 + SEC_LEN * 5 + 0.06), -1.2], [Vector3(2.15, DECK_Y + 0.955, BRIDGE_Z0 + SEC_LEN * 3 + 0.06), 0.9],
		[Vector3(-5.86, kum_y(-6.0, -5.0) + 2.2, -5.0), 0.3]], 181)
	bridge_gun = Node3D.new()
	bridge_gun.position = Vector3(0, DECK_Y, BRIDGE_Z0 + SEC_LEN * (SECTIONS - 1))
	add_child(bridge_gun)
	EsyaModel.bombard(bridge_gun, Vector3(0, 0, 0.15), 0.0, 1.08)
	for i in 3:
		var s := Soldier.new([Color("8a6a4a"), Color("6a4a3a"), Color("b3262d")][i], "stand", "turban")
		s.position = bridge_gun.position + Vector3(-1.6 + i * 1.6, 0, -2.0)
		add_child(s)
		bridge_men.append(s)
	# Haliç surunun bu kesimi: gövde, yürüyüş yolu, mazgallar, yan kuleler
	# TAŞIMA 11: çarpışma kutuları aynı; yeni kipte görünüş deniz suru kalemiyle (_yeni_sur), `--eskisur` eskisi
	var eski := SurSet.eski_istendi("18b")
	print("DENIZSET bolum=18b set=%s" % ("eski" if eski else "yeni"))
	var govde := Props.solid(self, Vector3(40, WALK_Y, 3.0), Vector3(0, WALK_Y * 0.5, WALL_Z + 1.5), Color.WHITE)
	Props.set_pattern(govde, Color("cdbd9e"), "ashlar")
	# Yol döşemesi sur gövdesinin üstünden 2 cm yukarıda: aynı yüzeyde iki doku üst üste titreşmesin
	var yol := Props.solid(self, Vector3(40, 0.3, 4.0), Vector3(0, WALK_Y - 0.13, WALL_Z - 0.5), Color.WHITE)
	Props.set_pattern(yol, Color("b8a888"), "cobble")
	if eski:
		for i in 16:
			Props.set_pattern(Props.box(self, Vector3(1.2, 1.1, 0.5), Vector3(-19.0 + i * 2.5, WALK_Y + 0.55, WALL_Z - 2.3), Color.WHITE), Color("a89878"), "ashlar")
	var rail := Props.solid(self, Vector3(40, 1.1, 0.3), Vector3(0, WALK_Y + 0.55, WALL_Z - 2.4), Color.WHITE)
	rail.get_child(0).visible = false
	rail.set_meta("no_climb", true)
	var kule_kutu: Array = []
	for sx: float in [-1.0, 1.0]:
		var kb := Props.solid(self, Vector3(6.2, WALK_Y + 5.0, 6.2), Vector3(sx * 17.0, (WALK_Y + 5.0) * 0.5, WALL_Z), Color.WHITE)
		Props.set_pattern(kb, Color("c8b898"), "ashlar")
		kule_kutu.append(kb)
	if not eski:
		_yeni_sur(govde, yol, kule_kutu)
	# İç kenar açık: yürüyüş yolundan şehir tarafına atlanır (ötesi dünyanın şehri, yürünür)
	# Küçük Bizans topu (mazgal aralığında)
	gun = Node3D.new()
	gun.position = Vector3(-0.25, WALK_Y, WALL_Z - 1.4)
	add_child(gun)
	Props.box(gun, Vector3(0.9, 0.35, 1.8), Vector3(0, 0.3, 0.2), Color("5a3e26"))
	for sx: float in [-0.5, 0.5]:
		Props.cyl(gun, 0.3, 0.1, Vector3(sx, 0.3, 0.6), Color("3a2a1c"), Vector3(0, 0, 90), 10)
	# Namlu muylu ekseninde (elle nişan): Pivot, ağzında Muzzle (-Z dışarı, köprüye doğru)
	var pv := Node3D.new()
	pv.name = "Pivot"
	pv.position = Vector3(0, 0.7, 0.2)
	gun.add_child(pv)
	Props.cyl(pv, 0.2, 1.8, Vector3(0, 0, -0.4), Color("7a5020"), Vector3(90, 0, 0), 10)
	Props.cyl(pv, 0.25, 0.18, Vector3(0, 0, -1.25), Color("6a4418"), Vector3(90, 0, 0), 10)
	var mz := Node3D.new()
	mz.name = "Muzzle"
	mz.position = Vector3(0, 0, -1.36)
	pv.add_child(mz)
	EsyaModel.top_kucuk(gun, pv)      # G28: yeni modeller açıkken kundak ve namlu modelle (nişan, ateş noktası aynı)
	for k in 3:
		EsyaModel.gulle(Props.ball(gun, 0.12, Vector3(0.8, 0.12, 0.8 + k * 0.26), Color("8a8480"), Vector3.ONE, 8))
	gunner = Person.new({"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": true, "mustache": true, "skin": Color("e0b08a")})
	gunner.set_meta("spk", "SPK_DEFENDER")
	gunner.position = Vector3(-2.6, WALK_Y, WALL_Z - 0.4)
	gunner.rotation.y = PI * 0.8
	add_child(gunner)
	gunner.look_target = player
	_catlak_yer = Node3D.new()
	_catlak_yer.position = Vector3(-1.35, WALK_Y, WALL_Z - 1.6)
	add_child(_catlak_yer)
	# Korkuluğun dibinde boş sepet: ilk karşı ateşte sarsıntıdan devrilir
	_sepet = Node3D.new()
	_sepet.position = Vector3(2.15, WALK_Y + 0.02, WALL_Z - 1.6)
	add_child(_sepet)
	var sp := MeshInstance3D.new()
	sp.mesh = DON.sepet_ag()
	sp.material_override = DON.Gemi._iki_yuz()
	sp.scale = Vector3.ONE * 1.25
	_sepet.add_child(sp)
	# Surda savunanlar: topun iki yanında okçular ve mızraklılar (köprüye bakar), kule tepelerinde gözcüler;
	# iki yanda Haliç surunun devamı boyunca sık nöbetçi sırası (uzak)
	var k := 0
	for x: float in [-11.5, -8.6, -5.8, 5.6, 8.4, 11.3]:
		_nobetci(Vector3(x, WALK_Y, WALL_Z - 1.2 + (k % 2) * 0.3), PI + (0.12 if x < 0.0 else -0.12), 180 + k,
			["bow", "spear_shield", "bow"][k % 3])
		k += 1
	for sx: float in [-1.0, 1.0]:
		for j in 2:
			_nobetci(Vector3(sx * 17.0 - 1.2 + j * 2.4, WALK_Y + 5.0, WALL_Z - 0.8), PI, 190 + k, ["bow", "spear"][j])
			k += 1
	var far: Array = []
	var cols: Array = []
	for sx: float in [-1.0, 1.0]:
		var x := 22.0
		while x < 160.0:
			far.append(Transform3D(Basis(Vector3.UP, PI + randf_range(-0.3, 0.3)), Vector3(sx * x, 9.6, WALL_Z + 1.0)))
			cols.append(Garrison.COATS[far.size() % Garrison.COATS.size()])
			x += randf_range(3.0, 6.5)
	Garrison.far_men(self, far, cols)


## Haliç surundaki nöbetçi: önü su, merdiven dayayan yok (oklar suya batar, kimse boşluğa mızrak dürtmez)
func _nobetci(at: Vector3, yaw: float, i: int, arm: String) -> void:
	for c in Garrison.man(self, at, yaw, i, arm, "", "", true).get_children():
		if c.get("wall") == true:
			c.set("group", _siper)


var _kum_h: Callable

## Kıyı başının zemini: kumsalın yüzeyi ile Haliç kıyısının (Horn, 0,35) yükseği
func kum_y(x: float, z: float) -> float:
	var h := lerpf(0.35, -1.2, clampf((z + 6.0) / 6.0, 0.0, 1.0))
	return maxf(h, float(_kum_h.call(x, z)) + 0.33) if z > -9.5 else 0.36


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH18B_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH18B_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	# Sur yolunda, topun on adım ötesinde başlar: Nihat yolda anlatır, köprüye mazgaldan kendisi bakar, barutu fıçının
	# başında seçer (yarım dakika kıpırdamadan dört söz dinliyordu)
	player.global_position = Vector3(10.0, WALK_Y + 0.05, WALL_Z + 0.4)
	player.face(gunner.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await _acilis()
	for shot in SHOTS:
		phase = "drill"
		if shot > 0 or GameState.autotest:      # ilk atışta barut fıçısının başındadır
			player.global_position = gun.position + Vector3(0.0, 0.05, 1.7)
			player.face(bridge_gun.global_position + Vector3(0, 1.0, 0))
		var big := await hud.choose(["UI_C18B_SMALL", "UI_C18B_BIG"], 0.0, 0 if GameState.autotest_variant == "miss" else 1)
		gun_crew.objective_head = tr("UI_OBJ18B_LOAD") % [shot + 1, SHOTS]      # adım ipucunun üstünde ve nişanda durur
		_dosemede = false
		drill.start(0.3 + shot * 0.1, 0.18, 1.0 if big == 1 else 0.72)
		while drill.active:
			await get_tree().process_frame
			await _surdan_dustu(get_process_delta_time())
		if GameState.autotest and GameState.autotest_variant == "miss":
			_acc = 0.2      # test: ıskalayan atış (bot kusursuz nişan alır)
		hud.set_objective("")
		await _fire(big == 1)
		if shot < SHOTS - 1:
			await _reply(shot)
	await _photo_step()
	await _end_chapter()


func _acilis() -> void:
	phase = "acilis"
	player.frozen = false
	hud.set_objective(tr("UI_OBJ18B_USTA"), gunner, 2.0)
	hud.say_chain([["SPK_NIHAT", "D18B_N_01"]])
	var hiz := GameState.autotest
	while hud.chain_busy() or (not hiz and Vector2(player.global_position.x - gunner.global_position.x, player.global_position.z - gunner.global_position.z).length() > 4.6):
		await get_tree().process_frame
		await _surdan_dustu(get_process_delta_time())
	# "Bak: fıçıların üstüne kalas, kalasın üstüne top": savunucu eliyle gösterir, oyuncu mazgaldan bakar
	hud.say_chain([["SPK_DEFENDER", "D18B_G_01"], ["SPK_TOLGA", "D18B_T_01"], ["SPK_DEFENDER", "D18B_G_02"]])
	hud.set_objective(tr("UI_OBJ18B_BAK"), bridge_gun.global_position + Vector3(0, 1.2, 0))
	gunner.look_target = bridge_gun
	var bakti := 0.0
	while bakti < 1.2 and not hiz:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		await _surdan_dustu(get_process_delta_time())
		if not hud.chain_busy():      # sözler bitti: iş beklemez
			break
		var yon := (bridge_gun.global_position + Vector3(0, 1.0, 0) - player.camera.global_position).normalized()
		if player.global_position.z < WALL_Z - 0.6 and (-player.camera.global_basis.z).dot(yon) > 0.97:
			bakti += get_process_delta_time()
	gunner.look_target = player
	var fici: Vector3 = gun_crew.supplies["powder"]
	hud.set_objective(tr("UI_OBJ18B_BARUT"), fici + Vector3(0, 0.9, 0))
	while hud.chain_busy() or (not hiz and Vector2(player.global_position.x - fici.x, player.global_position.z - fici.z).length() > 2.2):
		await get_tree().process_frame
		await _surdan_dustu(get_process_delta_time())
	hud.set_objective("")
	player.frozen = true


## Yolun şehir yanı açık (oradan atlanır), ama aşağıdan yukarı çıkış yok: topu doldururken düşen oyuncu kısa bir kararmayla
## topun başına döner, elindeki torba ya da gülle durur. Eskiden doldurma sonsuza dek bekliyordu
func _surdan_dustu(delta: float) -> void:
	if get_tree().paused:
		return
	if player.frozen or player.global_position.y > WALK_Y - 3.0:
		_dusus = 0.0
		return
	_dusus += delta
	if _dusus < 0.15 or (not player.is_on_floor() and _dusus < 1.6):
		return
	_dusus = 0.0
	player.frozen = true
	await hud.fade_to(1.0, 0.35)
	player.velocity = Vector3.ZERO
	player.global_position = gun.position + Vector3(0, 0.05, 1.7)
	player.face(bridge_gun.global_position + Vector3(0, 1.0, 0))
	await hud.fade_to(0.0, 0.5)
	# Kararma açılırken E ile nişana geçtiyse kilit topun: burada çözülürse nişan ve uçuş boyunca W/A/S/D onu da yürütürdü
	if not gun_crew._aiming and not gun_crew.state in ["fly", "done"]:
		player.frozen = false


## Küçük Bizans topu: elle doldurma ve nişan (CannonCrew). Barut, tapa, tokmak yürüyüş yolunda.
func _setup_gun_crew() -> void:
	gun_crew = CannonCrew.new()
	add_child(gun_crew)
	gun_crew.player = player
	gun_crew.hud = hud
	gun_crew.pivot = gun.get_node("Pivot")
	gun_crew.muzzle = gun.get_node("Pivot/Muzzle")
	gun_crew.recoil_node = gun
	gun_crew.aim_spot = gun.to_global(Vector3(0, 0, 2.3))
	gun_crew.aim_back = 2.6
	gun_crew.supplies = {"powder": gun.to_global(Vector3(-4.0, 0, 1.8)), "ball": gun.to_global(Vector3(1.3, 0, 1.2)),
		"wad": gun.to_global(Vector3(2.6, 0, 1.8)), "rammer": gun.to_global(Vector3(4.2, 0, 1.6))}
	gun_crew.spawn = ["powder", "wad"]
	gun_crew.target = func() -> Vector3: return bridge_gun.global_position + Vector3(0, 0.8, 0)
	gun_crew.hit_radius = 2.6
	gun_crew.tolerance = 10.0
	gun_crew.ground_y = 0.0
	gun_crew.load_radius = 2.4
	gun_crew.design_elev = 3.0
	gun_crew.pitch_min = -20.0
	gun_crew.pitch_max = 20.0
	gun_crew.yaw_limit = 20.0
	gun_crew.on_ground = _dosemeye_dustu
	gun_crew.before_fire = func() -> void:      # fitil yanarken köprüye bakar, top patlayınca irkilir
		gunner.look_target = bridge_gun
		get_tree().create_timer(0.55, false).timeout.connect(func() -> void: gunner.emote("surprise"))
	gun_crew.setup()
	drill.bind(gun_crew)


## TAŞIMA 11: Haliç suru kesiminin yeni görünüşü (deniz suru kalemi, scripts/world/ist/deniz_set.gd). Ölçüler eski kutuların:
## gövde x −20…20, z 62–65 (dış yüz 62,00), tepe 9,6; yol taşı z 59,5–63,5, y 9,32–9,62 (gövdenin 2,5 m önüne taşan konsol:
## altı kademeli taş bingilerle dolu); korkuluk + dişler yolun dış kenarında (eski diş dizisi −19 + 2,5 k, görünmez korkuluğun
## hizası; dişler çarpışmasız); topun mazgalında (x −0,9…0,4) korkuluk açık; kuleler x ±17 (6,2 × 6,2, tepe 14,6).
## Bingiler diş hizasında (−1,5 ve 1,0'da).
func _yeni_sur(govde: StaticBody3D, yol: StaticBody3D, kule_kutu: Array) -> void:
	var D := load("res://scripts/world/ist/deniz_set.gd")
	D.gizle(govde)
	D.gizle(yol, true)
	for kb: StaticBody3D in kule_kutu:
		D.gizle(kb)
	var gor := Node3D.new()
	gor.name = "DenizSetGorunus"
	add_child(gor)
	var yt := WALK_Y + 0.02
	var g := {"zf": WALL_Z, "s": -1.0, "T": 3.0, "H": WALK_Y, "dip": -3.0, "su": 0.0, "lod": 0, "tohum": 1813, "ust": false,
		"kz": WALL_Z - 2.5, "PT": 0.5, "PH": 0.5, "yol": yt}
	D.govde(gor, -20.0, 20.0, g)
	var bos: Array = [Vector2(-20.2, -13.9), Vector2(13.9, 20.2)]
	var xs: Array = D.dis_dizisi(-19.0, 2.5, 18.6, 1.2, bos)
	var bingi: Array = []
	for x: float in xs:
		if absf(x) < 13.0:
			bingi.append(x)
	D.konsol(gor, -13.9, 13.9, {"s": -1.0, "zf": WALL_Z, "zk": WALL_Z - 2.5, "zy": WALL_Z + 3.0, "yk": WALK_Y - 0.28, "yt": yt}, bingi)
	var mazgal := Vector2(-0.9, 0.4)
	D.korkuluk(gor, -13.9, 13.9, g, [mazgal])
	D.disler(gor, xs, 1.2, 0.6, g, 1814)
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		D.kule(gor, {"cx": sx * 17.0, "w": 6.2, "zi": WALL_Z + 3.1, "zo": WALL_Z - 3.1, "HT": WALK_Y + 5.0, "yb": yt, "pah": 0.45,
			"bat": 0.2, "tohum": 1815 + i * 11}, g)
	var nb: int = D.bitir(gor, "DenizBirlesik")
	print("DENIZSET birlestir=%d" % nb)


## Büyük barutun geri tepmesi mazgalın dibini çatlatır: topun iki yanında döşemeye, mazgalın iki yanındaki dişin iç yüzüne
## yürüyen dört çatlak; her çok barutlu atışta uzar ve açılır (eskiden yolun altında çiziliyordu, oyuncu hiçbirini göremiyordu)
func _crack_mark(n: int) -> void:
	var y0 := WALK_Y + 0.03
	var zi := WALL_Z - 1.99      # korkuluğun iç yüzü z 60,00
	var yer: Array = [      # başlangıç, gidiş yönü, yüzeyin yönü, üçüncü atıştaki boyu, dalların yanı (dişte mazgal boşluğuna taşmasın; 0: iki yan)
		[Vector3(-1.1, y0, zi + 0.01), Vector3(-0.25, 0, 1.0), Vector3.UP, 2.3, 0.0],
		[Vector3(0.6, y0, zi + 0.01), Vector3(0.4, 0, 1.0), Vector3.UP, 1.5, 0.0],
		[Vector3(-1.1, y0 - 0.01, zi), Vector3(-0.36, 1.0, 0), Vector3.BACK, 1.1, 1.0],
		[Vector3(0.6, y0 - 0.01, zi), Vector3(0.42, 1.0, 0), Vector3.BACK, 1.0, -1.0]]
	var k1 := minf(n, SHOTS) / SHOTS
	var k0 := minf(n - 1, SHOTS) / SHOTS
	for i in yer.size():
		if _catlaklar.size() <= i:
			var mi := MeshInstance3D.new()
			mi.name = "SurCatlak"
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_catlaklar.append(mi)
		var c := _catlaklar[i]
		var y: Array = yer[i]
		var tw := c.create_tween()
		tw.tween_method(func(k: float) -> void: c.mesh = _catlak_ag(y[0], y[1], y[2], float(y[3]) * k, 0.022 + 0.036 * k, 180 + i, float(y[4])), maxf(k0, 0.04), k1, 0.45)
	for sx: float in [-1.1, 0.6]:
		Vfx.dust(self, Vector3(sx, WALK_Y + 0.12, zi + 0.15), 0.35)


## İncelen, kırık hatlı çatlak ve dalları tek ağda; yüzeye yatık. Aynı tohum hep aynı yolu çizer: boyu artınca olduğu yerden uzar
static func _catlak_ag(o: Vector3, yon: Vector3, n: Vector3, boy: float, en: float, tohum: int, dal_yan := 0.0) -> ArrayMesh:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var xf := Transform3D(Basis(yon.normalized(), n.cross(yon.normalized()), n), o)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ana: Array = [[Vector2.ZERO, en, rn.randf(), rn.randf()]]      # [yer, en, iki kenarın kırıklığı]
	var dallar: Array = []
	var p := Vector2.ZERO
	var yol := 0.0
	var taraf := 1.0
	for j in 30:      # ana hat: kısa, sağa sola kırılan parçalar; dallar buradan ayrılır
		var a := taraf * rn.randf_range(0.15, 0.7)
		var d := rn.randf_range(0.06, 0.15)
		var dal := rn.randf()
		var dal_a := rn.randf_range(0.6, 1.1)
		var k0 := rn.randf()
		var k1 := rn.randf()
		taraf = -taraf if rn.randf() < 0.75 else taraf
		if yol >= boy:
			continue
		d = minf(d, boy - yol)
		if dal < 0.3 and j > 0:
			var kb := minf((boy - yol) * 0.5, 0.42)
			var kn := en * 0.5 * (1.0 - yol / boy)
			var kol: Array = [[p, kn, 0.5, 0.5]]
			var q := p
			for i in 4:
				q += Vector2.from_angle((dal_yan if dal_yan != 0.0 else -signf(a)) * dal_a + (0.35 if i % 2 == 0 else -0.35)) * kb * 0.25
				kol.append([q, kn * (0.75 - i * 0.25), k0, k1])
			dallar.append(kol)
		p += Vector2(cos(a), sin(a)) * d
		yol += d
		ana.append([p, en * pow(1.0 - yol / boy, 0.8), k0, k1])
	for kol: Array in dallar:
		_catlak_serit(st, xf, kol)
	_catlak_serit(st, xf, ana)
	return st.commit()


## Çatlağın bir kolu: birbirine eklenen parçalar; koyu yarık, bir yanında kopmuş taşın açık yüzü, öbür yanında ince gölge
static func _catlak_serit(st: SurfaceTool, xf: Transform3D, l: Array) -> void:
	var kes: Array = []
	for i in l.size():
		var y := ((l[mini(i + 1, l.size() - 1)][0] as Vector2) - (l[maxi(i - 1, 0)][0] as Vector2)).orthogonal().normalized()
		var w: float = l[i][1]
		var a: float = l[i][2]
		var b: float = l[i][3]
		var c: Vector2 = l[i][0]
		var s0 := c - y * w * lerpf(0.25, 0.65, a)
		var s1 := c + y * w * lerpf(0.25, 0.65, b)
		kes.append([s0 - y * w * lerpf(0.05, 0.75, b), s0, s1, s1 + y * w * 0.22])
	for i in kes.size() - 1:
		for k: Array in [[0, 1, Color("85796a"), 0.0], [2, 3, Color("4c443a"), 0.0], [1, 2, Color("17130f"), 0.002]]:
			for q: Array in [[i, k[0]], [i, k[1]], [i + 1, k[1]], [i, k[0]], [i + 1, k[1]], [i + 1, k[0]]]:
				var v: Vector2 = kes[q[0]][q[1]]
				st.set_normal(xf.basis.z)
				st.set_color(k[2])
				st.add_vertex(xf * Vector3(v.x, v.y, float(k[3])))


## Gülle köprünün döşemesine indi (hedef uçtaki top: ıska sayılır). Suya düşmüş gibi köpük fışkırmaz: kıymık savrulur, gülle
## sekip köprünün yanında suya iner. Hiç isabet yokken o bölüm batıp çıkar ve doğrulur: sonunda usta "Bugün köprüye bir şey
## olmadı" der, köprü fotoğrafta sağlam durur. İsabetten sonra yatık kalır. Suya inmiş bölümde altı zaten su; askerlerin ve
## topun durduğu son iki bölüm yatmaz.
func _dosemeye_dustu(p: Vector3) -> bool:
	_dosemede = absf(p.x) < 2.3 and p.z > BRIDGE_Z0 and p.z < BRIDGE_Z0 + SEC_LEN * SECTIONS
	if not _dosemede:
		return false
	var i := clampi(int((p.z - BRIDGE_Z0) / SEC_LEN), 0, SECTIONS - 1)
	var s := sections[i]
	if s.position.y < -0.5:
		return false
	var yer := Vector3(p.x, DECK_Y + 0.1, p.z)
	Vfx._burst(self, yer, 46, _kiymik(), Vfx._grad([Color("8a6440"), Color("6a4a2e"), Color("3e2c1c")]), 2.1, Vector2(5.0, 13.0), 62.0,
		Vector3(0, -11.0, 0), Vector2(0.5, 1.7))      # 40 m öteden seçilsin: kopan tahta boyunda
	Vfx.dust(self, yer, 1.8)
	Vfx.water_ring(self, p, 0.03, 0.8, 3.6, 1.6, 0.5)
	Audio.sfx("explosion_small", -8.0, 1.2)
	Audio.sfx("wood_creak", -4.0, 0.85)
	var yan := 1.0 if p.x > -1.0 else -1.0      # ortaya düşen sağa: solunda suyu mazgalın dişi kapatıyor
	_gulle_seker(yer, yan, 0.0 if i >= SECTIONS - 2 else 4.0)
	if i >= SECTIONS - 2:
		_askerler_irkil()
		return true
	if hits == 0:
		var sal := create_tween()
		sal.tween_property(s, "position:y", -0.2, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sal.parallel().tween_property(s, "rotation:z", -0.1 * yan, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sal.tween_property(s, "position:y", 0.0, 2.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		sal.parallel().tween_property(s, "rotation:z", 0.0, 2.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	else:
		_yatik[i] = int(_yatik.get(i, 0)) + 1
		var tw := create_tween().set_parallel()
		tw.tween_property(s, "position:y", -0.09 * _yatik[i], 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "rotation:z", -0.075 * _yatik[i] * yan, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if i in [5, 3]:      # korkuluğuna konmuş martı kaçtı (yatan bölümün üstünde havada kalmasın)
		_konan.multimesh.set_instance_transform(0 if i == 5 else 1, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5.0, 0)))
	return true


## Döşemeden seken gülle korkuluğun üstünden aşar, köprünün yanında suya iner (dosya notu: "gülleleri suya düştü")
func _gulle_seker(o: Vector3, yan: float, ileri: float) -> void:
	var v := Vector3(yan * 3.4, 6.2, -ileri)
	var sure := (v.y + sqrt(v.y * v.y + 2.0 * CannonCrew.G * o.y)) / CannonCrew.G
	var g: Node3D = gun_crew._ball_node(self, 0.2, Color("2a2624"))
	g.position = o
	var tw := g.create_tween()
	tw.tween_method(func(t: float) -> void: g.position = gun_crew._ball_at(o, v, t), 0.0, sure, sure)
	tw.tween_callback(func() -> void:
		DON.su_sutunu(self, Vector3(g.position.x, 0.03, g.position.z), 3.5)
		Audio.sfx("splash", -9.0, 1.15)
		g.queue_free())


static var _kiymik_ag: ArrayMesh

## Kırık kalastan kopan kıymık: iki ucu sivrilen, üç yüzlü ince dil (birim boy)
static func _kiymik() -> ArrayMesh:
	if _kiymik_ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var o := [Vector3(0.075, 0.0, -0.12), Vector3(-0.06, 0.03, -0.05), Vector3(-0.01, -0.045, 0.1)]
		for uc: Vector3 in [Vector3(0.02, 0.0, -0.5), Vector3(-0.03, 0.01, 0.5)]:
			for j in 3:
				var a: Vector3 = o[j]
				var b: Vector3 = o[(j + 1) % 3]
				var nn := (b - a).cross(uc - a).normalized()
				nn = nn if nn.dot(a + b) > 0.0 else -nn
				for q: Vector3 in [a, b, uc]:
					st.set_normal(nn)
					st.set_color(Color.WHITE)
					st.add_vertex(q)
		_kiymik_ag = st.commit()
		var m := Vfx._mat(Color.WHITE).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_kiymik_ag.surface_set_material(0, m)
	return _kiymik_ag


## Köprüdeki üç asker: duraklar topun yerine göredir (z −: kıyı yanı); herkes kendi yanında koşar, sonunda sura döner
func _askerler_kos(yollar: Array, hiz := 2.7) -> void:
	for i in bridge_men.size():
		var s := bridge_men[i]
		if s.has_meta("kosu") and (s.get_meta("kosu") as Tween).is_valid():
			(s.get_meta("kosu") as Tween).kill()
		var tw := s.create_tween()
		s.set_meta("kosu", tw)
		var son := s.position
		for y: Vector3 in yollar[i]:
			var h := bridge_gun.position + y
			tw.tween_property(s, "position", h, maxf(son.distance_to(h) / hiz, 0.05))
			son = h
		tw.tween_callback(func() -> void:
			var r0 := s.rotation.y
			s.create_tween().tween_method(func(k: float) -> void: s.rotation.y = lerp_angle(r0, 0.0, k), 0.0, 1.0, 0.35))


## Yanlarına gülle düştü: irkilir, topun iki yanına ve arkasına sığınırlar
func _askerler_irkil() -> void:
	for s in bridge_men:
		s.emote("surprise")
	await get_tree().create_timer(0.8, false).timeout
	_askerler_kos([[Vector3(-1.5, 0, -0.5)], [Vector3(0.1, 0, -1.9)], [Vector3(1.5, 0, -0.3)]])


## Topçunun repliği bu bölümde bir kez söylenir; aynısı gerekirse yerine yalnız tepkisi görünür (üç atışta aynı söz iki üç kez
## baştan çalıyordu)
func _usta_der(anahtar: String, tepki := "nod") -> void:
	gunner.look_target = player
	if _dedi.has(anahtar):
		gunner.emote(tepki)
		await get_tree().create_timer(1.5 if not GameState.autotest else 0.05, false).timeout
		return
	_dedi[anahtar] = true
	await hud.say("SPK_DEFENDER", anahtar)


## Topçu çatlağa döner, eğilip bakar; sonra doğrulup konuşur
func _usta_catlaga() -> void:
	gunner.look_target = _catlak_yer
	await get_tree().create_timer(0.5 if not GameState.autotest else 0.05, false).timeout
	gunner.set_activity("lean_down")
	await get_tree().create_timer(1.3 if not GameState.autotest else 0.05, false).timeout
	gunner.set_activity("")
	gunner.look_target = player
	await get_tree().create_timer(0.35 if not GameState.autotest else 0.05, false).timeout


func _fire(big: bool) -> void:
	if not drill.physical:
		Audio.sfx("cannon", -2.0, 1.25)
		Vfx.explosion(self, gun.global_position + Vector3(0, 0.7, -1.4), 0.5)
		player.shake(0.6 if big else 0.3)
		await get_tree().create_timer(1.2, false).timeout
	# Elle nişanda isabet güllenin gerçek çarpmasıdır (doğruluk 1.0); barut miktarı yalnız menzili değiştirir
	var hit := (_acc >= 0.99) if drill.physical else (big and _acc >= 0.5)
	var at := bridge_gun.global_position + (Vector3(randf_range(-1.0, 1.0), 0.6, randf_range(-3.0, 1.0)) if hit else Vector3(randf_range(-6, 6), 0.0, randf_range(8.0, 16.0)))
	if drill.physical and drill.last_impact != Vector3.INF:
		at = drill.last_impact
	if hit:
		hits += 1
		Vfx.explosion(self, at, 0.8)
		if not drill.physical:
			Audio.sfx("explosion_small", -4.0)     # elle nişanda isabet sesini top ekibi zaten çalar (iki kez patlıyordu)
		Audio.sfx_at("wood_creak", bridge_gun, -2.0)
		# Topun ve askerlerin durduğu son iki bölüm sağlam kalır, gerisindekiler sırayla suya iner (üstlerindekiler havada kalıyordu)
		var s := sections[SECTIONS - 2 - mini(hits, 3)]
		var tw := create_tween()
		tw.tween_property(s, "position:y", -0.8, 1.0)          # 27 m'den okunsun: daha çok çöker ve yatar
		tw.parallel().tween_property(s, "rotation:z", 0.28 * (1 if hits % 2 == 0 else -1), 1.0)
		Vfx.dust(self, s.global_position + Vector3(0, 0.5, 0), 1.2)
		Audio.sfx("splash", -6.0, 0.8)
		_askerler_irkil()
		await _usta_der("D18B_G_HIT_%d" % mini(hits, 2), "cheer")
	else:
		if not drill.physical:
			Vfx.dust(self, at, 0.8)
			Audio.sfx("splash", -2.0, 0.7)
		# Kısa kaldıysa (köprüye varmadan suya) "az yol", yoksa "yanından geçti"
		var short := not big
		if drill.physical and drill.last_impact != Vector3.INF:
			var gz: float = gun.global_position.z
			short = absf(drill.last_impact.z - gz) < absf(bridge_gun.global_position.z - gz) - 3.0
		if _dosemede:      # döşemeye indi: "köprünün yanından geçti" denmez
			gunner.emote("shrug")
			await get_tree().create_timer(1.6 if not GameState.autotest else 0.05, false).timeout
		else:
			await _usta_der(("D18B_G_SHORT_BIG" if big else "D18B_G_SHORT") if short else "D18B_G_MISS", "facepalm")
	if big:
		# Büyük barut: geri tepme surun taşlarını oynatır
		cracks += 1
		_crack_mark(cracks)
		if cracks == 1:
			preload("res://scripts/ui/tutanak.gd").yaz("sur1", 0.5)
		elif cracks >= 3:
			preload("res://scripts/ui/tutanak.gd").yaz("sur3", 0.5)
		Audio.sfx("land_thud", -2.0, 0.6)
		Audio.sfx("cave_in", -10.0, 1.3)        # sur taşları oynar
		await _usta_catlaga()
		await _usta_der("D18B_G_CRACK_%d" % mini(cracks, 2), "facepalm")


## Köprüdeki top karşılık verir: gülle surun dibinde suya iner, sütunu korkuluğun üstünden görünür. İlkinde sarsıntı boş sepeti
## devirir, ikincisinden sonra köprüdekiler topu yeniden doldurmak için koşuşur.
func _reply(n: int) -> void:
	gunner.look_target = bridge_gun
	await get_tree().create_timer(0.6, false).timeout
	Vfx.explosion(self, bridge_gun.global_position + Vector3(0, 1.0, 2.0), 0.6)
	Audio.sfx("cannon", -8.0, 0.9)
	await get_tree().create_timer(1.0, false).timeout
	var sx := randf_range(-3.5, 3.5)
	DON.su_sutunu(self, Vector3(sx, 0.03, WALL_Z - 9.0), 13.0)
	Vfx.dust(self, Vector3(sx, WALK_Y + 0.6, WALL_Z - 1.9), 0.45)      # korkuluktan harç dökülür
	Audio.sfx("explosion_big", -6.0)
	Audio.sfx("splash", -5.0, 0.75)
	player.shake(0.5)
	_siper_al("cover")
	if n == 0:
		_sepeti_devir()
	else:
		_askerler_kos([[Vector3(-1.5, 0, -2.6), Vector3(-1.5, 0, 0.6), Vector3(-1.5, 0, -0.5)], [Vector3(0.5, 0, -2.3), Vector3(-0.6, 0, -2.4), Vector3(0.1, 0, -1.9)],
			[Vector3(1.5, 0, -2.0), Vector3(1.5, 0, 0.9), Vector3(1.5, 0, -0.3)]])
	if not _dedi.has("D18B_T_REPLY"):
		_dedi["D18B_T_REPLY"] = true
		hud.bark("SPK_TOLGA", "D18B_T_REPLY", 2.5)
	await get_tree().create_timer(1.0 if n == 0 else 1.8, false).timeout
	_siper_al("idle")
	gunner.look_target = player


## Surdaki mızraklılar: "cover" hep birlikte kalkanın altına çöker, "idle" doğrulur
func _siper_al(evre: String) -> void:
	_siper["phase"] = evre
	_siper["at"] = GameState.play_time


## Sepet ağzı oyuncuya dönük yana yatar (yan yüzü döşemeye oturur)
func _sepeti_devir() -> void:
	var tw := _sepet.create_tween().set_parallel()
	tw.tween_property(_sepet, "rotation:x", deg_to_rad(73.0), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sepet, "position", _sepet.position + Vector3(0, 0.257, 0.3), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Audio.sfx("land_pot", -8.0, 0.7)


func _photo_step() -> void:
	var target := Node3D.new()
	bridge_gun.add_child(target)
	target.position = Vector3(0, 1.0, 0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ18B_PHOTO"), bridge_gun.global_position + Vector3(0, 1.2, 0))
	cam = TespitCam.new(player, hud, target, "siege18b")
	hud.add_child(cam)
	cam.max_dist = 90.0
	cam.cone_deg = 10.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	gunner.look_target = bridge_gun
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		await _surdan_dustu(get_process_delta_time())
	cam.stop()
	player.frozen = true
	gunner.look_target = player
	hud.set_objective("")
	await hud.say("SPK_DEFENDER", "D18B_G_END_HIT" if hits > 0 else "D18B_G_END_MISS")
	player.frozen = false      # topçunun sözü bitti: gerisi surun üstünde yürürken
	await hud.say_chain([["SPK_TOLGA", "D18B_T_END"], ["SPK_NIHAT", "D18B_N_END"]])
	player.frozen = true
	_outcome = "18B.1" if hits > 0 else "18B.2"
	Siege.record(18, _photo, "SIEGE_NOTE_18B_%s" % _outcome.split(".")[1])


func _process(delta: float) -> void:
	_t += delta
	# Tolga topu doldururken topçu köprüyü gözler, arada dönüp ona bakar (üç atış boyunca kımıldamadan onu seyrediyordu)
	if drill and drill.active and gun_crew.state != "fly":
		_usta_t -= delta
		if _usta_t <= 0.0:
			var kopruye := gunner.look_target == player
			gunner.look_target = bridge_gun if kopruye else player
			_usta_t = randf_range(4.0, 7.0) if kopruye else randf_range(1.2, 2.2)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(18, _outcome)
	await Siege.show_page(hud, 18)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(18)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW18B_TITLE")
	c.nodes = [
		{"id": "gun", "key": "FLOW18B_GUN", "pos": Vector2(0.5, 0.14)},
		{"id": "18B.1", "key": "FLOW_18B_1", "pos": Vector2(0.3, 0.38), "outcome": true},
		{"id": "18B.2", "key": "FLOW_18B_2", "pos": Vector2(0.7, 0.38), "outcome": true},
	]
	c.edges = [["gun", "18B.1"], ["gun", "18B.2"]]
	c.taken["gun"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH18B_STATS") % [hits, SHOTS, cracks, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "18B.1", "miss": "18B.2"}.get(v, "18B.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("18", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=18b variant=%s outcome=%s hits=%d cracks=%d" % ["PASS" if ok else "FAIL", v, _outcome, hits, cracks])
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
	player.show_remote(false)
	player.global_position = gun.position + Vector3(0.0, 0.05, 1.7)
	await get_tree().create_timer(0.8, false).timeout
	player.face(bridge_gun.global_position + Vector3(0, 1.0, 0))
	drill.start(0.0, 0.18)
	drill.step = 4
	await _shot_png("c18b_01_aim.png")
	drill.stop()
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = gun.global_position + Vector3(3.0, 1.6, 2.5)
	cv.look_at(bridge_gun.global_position + Vector3(0, 1.0, 6.0), Vector3.UP)
	cv.fov = 50.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c18b_cover.png")
	get_tree().quit()
