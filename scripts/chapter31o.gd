extends Node3D
## Bölüm 31 (yalnız Osmanlı tarafı) — Cuma (Tolga · 30 Mayıs – 1 Haziran 1453). docs/OTTOMAN_NEW_B.md §4.
##
## Fethin ertesi üç gün, üç yer (biri kurulurken öbürü silinir):
##   1. 30 Mayıs, cadde (FallenCity, gündüz): yanık evde mahsur kalan azap ve çocuk. Harap saray cephesine tırman,
##      kömürleşmiş kirişte yürü (denge), kirişi kaldır (Space ritmi, köz yağmuru), çocuğu iple indir (Kadri tutar).
##   2. 31 Mayıs, Eyüp (Horn kıyısı, rivayet): Akşemseddin'in üç işareti (yarık çınar, taştan akan su, el izli taş),
##      kazı (E basılı, üç katman, kökler Space ile). Güneş batar (gerçek sayaç: ışık turuncuya döner).
##   3. 1 Haziran, Ayasofya: geçici şerefe iskelesi (iki merdiven + duvara serbest tırmanma), üç bağ (sar + düğüm),
##      esinti (denge, C çömel).
##   4. Nef: hasır rulolarını ser, kıble ipine paralel çevir (A/D), sabitle; saflar oturur. Tespit: kubbenin altında
##      çapraz saflar. Kamette telefon cebe; Tolga kapının yanına oturur.
##   31O.1 dört fazın en az üçü sayaç bitmeden · 31O.2 başkaları yetişti
##   Dallanma v3: Petrion'un (39o) izi. Sancakları zamanında dikilen mahallenin adamı yanık evin önüne kuyu ipiyle gelir
##   (39O.1: sayaca +40 sn); geç kalınan sokağın adamı gelir ama ip vermez (39O.2: yalnız anar).
##   --autotest[=late|petrion_ok|petrion_bad]   (varsayılan: 31O.1; petrion_ok: 39O.1, petrion_bad: 39O.2)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Kir := preload("res://scripts/level/kir_esya.gd")
const Talim := preload("res://scripts/level/talim_model.gd")
const KOMUR := Color("3a2f29")
const CEPHE := preload("res://scripts/level/cephe.gd")
const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const HOUSE_TIME := 180.0
const PETRION_ROPE := 40.0
const SUN_TIME := 180.0
const SCAFF_TIME := 210.0
const MAT_TIME := 150.0
const MATS := 8
const Hasir := preload("res://scripts/level/hasir_model.gd")
var _rulolar: Array = []      # narteksteki dürülü hasırlar (alındıkça eksilir)
const QIBLA_DEG := 30.0

# Yanık ev (FallenCity koordinatları; saray cephesinin güneyinde, sağ sıra)
const HX0 := 4.5
const HX1 := 11.5
const HZ0 := -80.6
const HZ1 := -72.2
const ROOM_Y := 3.4
const LEDGE_Y := 4.38
const BEAM_A := Vector3(3.2, 4.42, -69.6)
const BEAM_B := Vector3(5.6, 3.48, -74.6)
const WINDOW := Vector3(4.5, ROOM_Y, -77.6)
## Caddede eşyasız kalan yerler: Kadri'nin kazanı ve kuyruk, çocuğu kucakladığı pencere dibi (ayağı enkazın içindeydi)
const CADDE_BOS := [[Vector3(-2.9, 0, -44.0), 2.4], [Vector3(0.6, 0, -42.6), 2.2], [Vector3(3.1, 0, -77.6), 1.9],
	[Vector3(3.3, 0, -20.4), 2.3], [Vector3(3.3, 0, -25.4), 1.7], [Vector3(3.1, 0, -41.8), 2.2], [Vector3(-2.7, 0, -34.6), 1.8], [Vector3(3.2, 0, -36.8), 2.4]]

var player: Player
var hud: Hud
var meter: RowMeter
var balance: BalanceMeter
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var _photo := ""
var _strokes: Array = []
var _stage: Node3D
var _lore: Lore
var _env: WorldEnvironment
var _sun: DirectionalLight3D

var kadri: Person
var azap: Person
var child: Person
var aksem: Person
var dervish: Person
var carpenter: Person

# skor
var house_left := 0.0
var house_ok := false
var beam_falls := 0
var signs_found := 0
var wrong_signs := 0
var sun_ok := false
var lashes := 0
var lash_misses := 0
var scaff_ok := false
var mats_done := 0
var mats_ok := false
var mat_err_sum := 0.0


func _ready() -> void:
	GameState.snapshot(31)
	if GameState.autotest and GameState.autotest_variant.begins_with("petrion"):
		GameState.chapter_outcomes[39] = "39O.2" if GameState.autotest_variant == "petrion_bad" else "39O.1"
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
	meter = RowMeter.new()
	meter.sound = ""      # karada (kalas, kök, halat sarma): kürek şapırtısı değil, işin kendi sesi
	hud.add_child(meter)
	meter.stroke.connect(func(good: bool): _strokes.append(good))
	balance = BalanceMeter.new()
	balance.show_keys = true
	balance.visible = false
	hud.add_child(balance)
	balance.place_bottom()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		# 0.99.126: ev evresinin seti (yeni sur + v2 şehri, 30–50 sn) bölüm açılışında, yükleme perdesinin altında kurulur
		# (24/8y gibi). Eskiden başlık kartından sonra kararmış ekranda, perdesiz kuruluyordu: pencere o sürede donuktu.
		_olc("once")
		_stage = Node3D.new()
		add_child(_stage)
		_t_kur = Time.get_ticks_usec()
		_sur_kur()
		player.global_position = Vector3(0.8, 0.05, -10.0)
		_run()


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH31O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH31O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	await _house_phase()
	await _eyup_phase()
	await _scaffold_phase()
	await _mats_phase()
	await _end_chapter()


func _late() -> bool:
	return GameState.autotest_variant == "late"


## Bir aşamanın kökünü siler (sahnenin kendisi değil: oyuncu, hud ve sayaçlar kalır)
func _clear_stage() -> void:
	# Sahne (zemini ile) kaldırılırken oyuncu yerinde tutulur: bir sonraki evre onu yeni zemine koyar. Eskiden kararmış
	# ekranda zeminsiz kalıp boşlukta tutuluyordu (WARN_VOID_TELEPORT)
	if not player.pinned:
		player.pinned = true
		get_tree().create_timer(1.0, false).timeout.connect(func():
			if is_instance_valid(player):
				player.pinned = false)
	if is_instance_valid(_lore):
		_lore.queue_free()
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	_env = null
	_sun = null
	await get_tree().process_frame
	await get_tree().process_frame
	# TAŞIMA-13: v2 dünyası kökle birlikte gitti; bağlama durumu (bölge, harita kipi, arazi yaması, dışlanan/denizsiz alanlar)
	# eyüp evresinin World1453'ünden önce boşalır (IstBaglama._exit_tree'nin ertelenmiş birak'ı da aynısını yapar)
	if IstBaglama.aktif_bolge == IstBaglama.B31O:
		IstBaglama.birak()
	if sur_v2:
		IstGeo.dislanan.clear()
		IstGeo.deniz_yok.clear()
	v2_kok = null


# ================================================================ 1. yanık ev (30 Mayıs)

var walls: LandWalls
## TAŞIMA-12: sur seti (yeni: Mesoteikhion kesimi, iç kapı Romanos'ta; `--eskisur=31o` eski LandWalls)
var sur: SurSet
## TAŞIMA-13: yeni sette caddenin ardı İstanbul v2 (8y kalıbı: SurHub "romanos" kesimi + IstBaglama "fallen31o"); walls null.
## v2 kapalıysa (`--eski-dunya`) Taşıma 12'nin seti (SurSetSahne) kurulur.
const SurHub := preload("res://scripts/world/ist/sur_set_hub.gd")
var sur_v2 := false
var sur_hub: Dictionary = {}
var v2_kok: SiegeField
var city: FallenCity
var _beam: Node3D
var _fallen_beam: Node3D
var _embers: Array = []


## TAŞIMA-12: sur seti (ev evresi ve kare kipi aynı işlevden). Yeni sette 26'nın kalıbı (SurSetSahne, romanos_kanat,
## open_inner_gate); caddenin (FallenCity) ve bölümün kendi yapılarının (yanık ev, saçak, tellal, Kadri, Lore, kamera) sayıları
## eski çerçevededir (iç kapı x 0, iç surun şehir yüzü LandWalls.INNER_Z0): set, Romanos iç kapısının şehir yanı bu noktaya
## gelecek kadar KAYAR (26'nın `city.yer = sur.sehir_ofs(romanos x)` kaydırmasının tersi; geometri aynı, sayılar tek yerde).
func _sur_kur() -> void:
	sur = SurSet.sec("31o")
	sur_v2 = not sur.eski_mi and IstBaglama.etkin()
	if sur_v2:
		_sur_kur_v2()
		return
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.romanos_kanat = true         # iç kapı (Sultan'ın girişi, 26 ile aynı) Romanos'ta
		ss.position = -sur.sehir_ofs(float(sur.romanos()["x"]))
		walls = ss
	walls.near_works = false
	_stage.add_child(walls)
	walls.make_day()
	walls.open_inner_gate()
	_env = walls.env
	_sun = walls.moon
	if GameState.autotest:
		print("T12_31O sur=%s kayma=%s etkin=%s" % ["eski" if sur.eski_mi else "yeni", walls.position, SurSet.etkin == sur])


## TAŞIMA-13: yeni sur + v2 şehri (Bölüm 8y'nin kurulumu: chapter8y.gd _yeni_yerler, World1453.build → IstBaglama).
## Kesim bölümün çerçevesine T · M8 ile oturur (iç kapı x 0, iç surun şehir yüzü LandWalls.INNER_Z0; caddenin ve bölümün
## sayıları değişmez); v2 dünyası aynı çerçevede (IstBaglama.donusum "fallen31o" = gate8y_v2 · T⁻¹). Gök ve ışık eski setin
## gündüzü (Night.environment + LandWalls.make_day'in değerleri); v2'nin göğü kurulmaz (IstBaglama.build: gok_kur false).
func _sur_kur_v2() -> void:
	var t0 := Time.get_ticks_usec()
	sur_hub = SurHub.kur(_stage, {"cerceve": IstBaglama.t31o() * SurHub.M8(), "kapi_acik": true})
	_sun = Night.environment(_stage, 0.006)
	for c in _stage.get_children():
		if c is WorldEnvironment:
			_env = c
		elif c is SkyBody:
			(c as SkyBody).gunduz_cevir = true
	# LandWalls.make_day'in gündüzü (aynı değerler)
	var e := _env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color("4a86c8")
	sm.sky_horizon_color = Color("c8dcec")
	sm.ground_horizon_color = Color("a89878")
	Look.refresh(_env)
	e.tonemap_exposure = 0.92
	e.ambient_light_color = Color("c8ccd4")
	e.ambient_light_energy = 0.8
	e.fog_light_color = Color("c8d4e0")
	e.fog_density = 0.003
	_sun.light_color = Color("fff4e0")
	_sun.light_energy = 1.2
	_sun.rotation_degrees = Vector3(-48, 150, 0)
	IstBaglama.gece = false
	v2_kok = IstBaglama.build(_stage, IstBaglama.B31O, [IstBaglama.OYUN_31O], false)
	_sokak_ucu_ac(Rect2(-29.0, -154.0, 60.0, 56.0))
	# görünmez döşeme: v2 arazisi akışla katılaşır; oyuncu ondan önce de bassın (8y _build_ground_yeni). Cadde döşemesi
	# (FallenCity) z −4,2'den başlar; kapı eşiğiyle arası ve caddenin başı
	var b := Props.solid(_stage, Vector3(24, 0.6, 44.0), Vector3(0, -0.03 - 0.3, -26.0), Color.WHITE)
	b.get_child(0).visible = false
	if GameState.autotest:
		print("T13_31O sur=yeni_v2 bolge=%s kur_ms=%.0f v2_ms=%.0f hub_ms=%.0f" % [IstBaglama.aktif_bolge, (Time.get_ticks_usec() - t0) / 1000.0,
			IstBaglama.kurulum_ms, float(sur_hub["ms"].get("hub_ms", 0.0))])


## Caddenin ucundaki bostan ve bahçelerin yeri (FallenCity._sokak_sonu): şehrin oraya düşen tekil ev ve süsleri kalkar
## (IstBaglama._temizle'nin yolu; büyük parçalar, sur ve arazi kalır)
func _sokak_ucu_ac(alan: Rect2) -> void:
	var s := IstSehir.active
	if s == null:
		return
	var ad: Array = []
	var kalkan: Array = []      # [öğe, tutucu, tutucunun ebeveyni, eski "tek"]
	for i in range(s.items.size() - 1, -1, -1):
		var it: Dictionary = s.items[i]
		var r := float(it.get("r", 0.0))
		var p: Vector3 = it["pos"]
		if r > 26.0 or String(it.get("hat", "")) == "kara_suru" or not IstBaglama.yerel_icinde(alan.grow(r * 0.4), p.x, p.z):
			continue
		# Silinmez: şehrin akışı atlar ("tek"), tutucusu ağaçtan çıkar; cadde kalkınca (açık dünya) geri takılır
		var h: Node = it.get("holder") if is_instance_valid(it.get("holder")) else null
		kalkan.append([it, h, h.get_parent() if h != null else null, it.get("tek", false)])
		it["want"] = 99
		it["tek"] = true
		if h != null and h.get_parent() != null:
			h.get_parent().remove_child(h)
		ad.append("%s/%.0f" % [it.get("id", ""), r])
	_stage.tree_exiting.connect(func() -> void:
		var yasar := is_instance_valid(s) and s.is_inside_tree()
		for q: Array in kalkan:
			if yasar:
				q[0]["tek"] = q[3]
				q[0]["want"] = 2
			if is_instance_valid(q[1]):
				if yasar and is_instance_valid(q[2]):
					(q[2] as Node).add_child.call_deferred(q[1])
				else:
					(q[1] as Node).free(), CONNECT_ONE_SHOT)
	print("SOKAK_UCU kalkan=%d %s" % [ad.size(), ad.slice(0, 24)])


## TAŞIMA-13 ölçümü (otomatik oyun): düğüm sayısı ve bellek (evre geçişinde v2 temiz kalkıyor mu)
func _olc(ad: String) -> void:
	if GameState.autotest or OS.has_environment("T13_OLC"):
		print("T13_31O olc=%s dugum=%d bellek_mb=%.1f aktif_bolge=%s yakin_gecerli=%s" % [ad, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, IstBaglama.aktif_bolge, is_instance_valid(IstHayatYakin.aktif)])


var _t_kur := 0


func _house_phase() -> void:
	await GameState.kurulum_perdesi_bekle(scene_file_path, "ev")      # sur açılışta kuruldu, yıkık cadde ve ev burada
	phase = "house"
	if _stage == null:
		_olc("once")
		_stage = Node3D.new()
		add_child(_stage)
		_t_kur = Time.get_ticks_usec()
		_sur_kur()
	var t_kur := _t_kur
	city = FallenCity.new()
	city.field = walls.field if walls != null else null
	city.v2 = sur_v2
	city.quiet = true
	city.reserve_right = Vector2(HZ1 + 0.4, HZ0 - 0.2)
	city.bos_yer = CADDE_BOS
	_stage.add_child(city)
	if GameState.autotest or OS.has_environment("T13_OLC"):
		print("T13_31O kurulum sur=%s ms=%.0f" % ["eski" if sur.eski_mi else ("yeni_v2" if sur_v2 else "yeni_set"), (Time.get_ticks_usec() - t_kur) / 1000.0])
	FallenCity.mood(_env.environment, _sun)
	# Fethin ertesi sabah: duman inceldi, ışık daha açık
	_env.environment.fog_density = 0.006
	_sun.light_energy = 1.15
	_build_burnt_house()
	_build_street_people()
	_olc("ev")
	_lore = Lore.scatter(self, "31o", [Vector3(-3.2, 0.3, -30.0), Vector3(3.0, 0.3, -52.0), Vector3(-2.6, 0.3, -82.0)])
	player.global_position = Vector3(0.8, 0.05, -10.0)
	player.face(Vector3(0, 1.6, -40.0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.0)
	Audio.ambience("amb_city_day")
	# Caddeden aşağı yürü: sözler yürürken sürer (yirmi saniye kıpırdamadan dinleniyordu). Tellal karşıdan gelirken,
	# Kadri kazanının önünden geçilirken seslenir; azabın bağırışı onlar bitince duyulur
	player.frozen = false
	hud.set_objective(tr("UI_OBJ31O_WALK"), PALACE_FRONT + Vector3(0, 1.6, 0))
	var acilis := {"bitti": false}
	(func() -> void:
		await hud.say_chain([["SPK_NIHAT", "D31O_N_01"], ["SPK_TOLGA", "D31O_T_01"]])
		if is_instance_valid(player) and player.global_position.z > -40.0:
			await hud.say_chain([["SPK_HERALD", "D31O_HR_01"]])
		acilis["bitti"] = true).call()
	var t := 0.0
	var said_k := false
	while player.global_position.z > -56.0 or (not said_k and t < 45.0) or hud.chain_busy():
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		if not said_k and bool(acilis["bitti"]) and player.global_position.z < -40.0:
			said_k = true
			hud.bark("SPK_KADRI", "D31O_K_LADLE", 3.5)
		if GameState.autotest:
			player.global_position = player.global_position.move_toward(Vector3(1.0, 0.05, -57.0), dt * 6.0)
	hud.set_objective("")
	Audio.sfx("crowd_gasp", -6.0, 1.0)
	# Bağırış duyulur duyulmaz koşulur (ev çökerken donup yirmi sekiz saniye dinleniyordu); sayaç söz bitince işler, süre aynı
	house_left = HOUSE_TIME
	if GameState.autotest and not GameState.pace:
		await hud.say("SPK_AZAP", "D31O_AZ_TRAPPED")
		player.face(Vector3(HX0, 4.0, (HZ0 + HZ1) * 0.5))
		await hud.say("SPK_TOLGA", "D31O_T_02")
		house_left += await _petrion_memory()
	else:
		_ev_soz = true
		(func() -> void:
			hud.say_chain([["SPK_AZAP", "D31O_AZ_TRAPPED"], ["SPK_TOLGA", "D31O_T_02"]])
			var ek: float = await _petrion_memory()      # bu sözler sürerken ardından yetişir, sırası gelince konuşur
			while hud.chain_busy():
				await get_tree().process_frame
			house_left += ek
			_ev_soz = false).call()
	# Köz sayacı: tırman, kirişten geç, kirişi kaldır, çocuğu indir
	player.enable_climb([Rect2(2.0, -72.5, 3.8, 17.0)])
	player.frozen = false
	var ok := await _house_loop()
	player.disable_climb()
	balance.visible = false
	meter.enabled = false
	hud.set_qte("")
	hud.set_objective("")
	player.frozen = true
	player.camera.rotation.z = 0.0
	house_ok = ok
	if not ok:
		Audio.sfx("cave_in", 0.0, 0.8)
		Fx.trauma(0.8)
		Vfx.dust(self, Vector3((HX0 + HX1) * 0.5, ROOM_Y + 1.0, (HZ0 + HZ1) * 0.5), 3.0)
		await hud.fade_to(1.0, 0.5)
		# Süre ya da can, çocuk kucaktayken bittiyse: kucak boşalır, çocuk yerde görünür (bölüm sonuna dek kamerada kalıyordu)
		_arms_child(false)
		child.visible = true
		if child.has_meta("no_audit"):
			child.remove_meta("no_audit")
		player.global_position = Vector3(2.0, 0.05, -76.0)
		child.global_position = Vector3(2.6, 0.0, -78.4)
		azap.global_position = Vector3(1.6, 0.0, -79.0)
		azap.rotation = Vector3.ZERO
		azap.face_toward(player.global_position)
		# Molozu söken Kadri yanlarında (sözü otuz metre ötedeki kazanın başından geliyordu)
		kadri.set_activity("")
		kadri.global_position = Vector3(3.1, 0.0, -77.6)
		kadri.look_target = player
		kadri.face_toward(player.global_position)
		player.face(Vector3(2.7, 1.2, -78.0))
		await hud.fade_to(0.0, 0.5)
		await hud.say("SPK_KADRI", "D31O_K_CAVEIN")
	else:
		await hud.fade_to(1.0, 0.5)
		# Azap topallayarak kirişten geçti (Tolga önden, onu bekleyerek)
		player.global_position = Vector3(2.0, 0.05, -75.0)
		azap.set_activity("sit_ground")
		azap.global_position = Vector3(0.5, 0.0, -77.2)
		azap.rotation = Vector3.ZERO
		azap.face_toward(player.global_position)
		player.face(Vector3(2.7, 1.1, -77.4))      # "Tuttum!": Kadri ile çocuk karşısında (boş caddeye bakıyordu, azap sırtı dönük konuşuyordu)
		await hud.fade_to(0.0, 0.5)
		await hud.say("SPK_KADRI", "D31O_K_CATCH")
	await Stage.oyuncu_don(player, azap.global_position + Vector3(0, 0.9, 0), 0.6)
	await hud.say("SPK_AZAP", _az_thanks_key())
	player.frozen = false      # gerisini caddede serbestken dinler
	var gerisi := [["SPK_TOLGA", "D31O_T_AZ"], ["SPK_AZAP", "D31O_AZ_02"]]
	if GameState.flags.has("emperor_answer"):
		gerisi.append(["SPK_AZAP", "D31O_AZ_EMP"])
	gerisi.append(["SPK_KADRI", "D31O_K_01"])
	await hud.say_chain(gerisi)
	player.frozen = true
	await hud.fade_to(1.0, 0.8)
	await _clear_stage()


const PALACE_FRONT := Vector3(1.0, 0.0, -62.0)      # caddenin ortası, revakın önü (eskiden işaret bir sütunun içindeydi)

## Dallanma v3: 39o'nun izi. Petrion'dan bir adam kalabalığın içinden çıkar. Kapısına sancak zamanında dikildiyse (39O.1)
## kuyunun ipini getirir: çocuğu indirmek için ip aranmaz (sayaca eklenen süre). Geç kalındıysa (39O.2) ip vermez.
var petrion_man: Person
var _petrion_bonus := 0.0
var _ev_soz := false             # bağırış ve ip sözü sürerken köz sayacı beklemede
var _petrion_said := false       # sahne silinince petrion_man da gider: test bunu sayar

## Kurtarılan azabın teşekkürü: Blakherna'da kimin kimi taşıdığı (30O sonucu) ve hendekte azabın kâtibi sırtında taşıyıp
## taşımadığı (32o bayrağı) belirler. Yalnız 30O.1 ise "sen taşıdın" denir; 30O.2'de kâtip sur dibinde esir düşmüştü.
func _az_thanks_key() -> String:
	if not house_ok:
		return "D31O_AZ_01_FAIL"        # kiriş kalkmadı: "beni sen çıkardın" denmez
	var o30 := Siege.outcome(30)
	var carried32 := bool(GameState.flags.get("azap_carried_32o", false))
	if o30 == "30O.1":
		return "D31O_AZ_01_BOTH" if carried32 else "D31O_AZ_01_BLAK"
	if o30 == "30O.2":
		return "D31O_AZ_01_LOST"
	return "D31O_AZ_01"


## Çocuğu indirme hedefi: ip (39O.1, kuyunun ipi) ya da kuşak (39O.2'de ip verilmedi)
func _lower_obj() -> String:
	return tr("UI_OBJ31O_LOWER" if (_ip_ile if _ev_asama == "lower" else _petrion_bonus > 0.0) else "UI_OBJ31O_LOWER_SASH")


var _ip_ile := false      # indirme başladığında elde ip var mıydı (yarıda kuşak ipe dönüşmesin)


## İp çizgisi: ince silindiri iki nokta arasına her karede yerleştirir (y ekseni a→b doğrultusunda)
## Sarkıtma ipinin üç parçası: eşikten çocuğa, eşikten Tolga'nın eline, koltuk altındaki halka
func _ip_kaldir(ip: MeshInstance3D) -> void:
	if not is_instance_valid(ip):
		return
	for ad: String in ["ust", "bel"]:
		var n: Variant = ip.get_meta(ad, null)
		if is_instance_valid(n):
			(n as Node).queue_free()
	ip.queue_free()


func _rope_between(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.05 or not is_instance_valid(m):
		return
	var dir := d / len
	var up := Vector3.FORWARD if absf(dir.y) > 0.95 else Vector3.UP
	var rot := Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, -PI * 0.5)
	m.transform = Transform3D(rot * Basis.from_scale(Vector3(1.0, len, 1.0)), (a + b) * 0.5)


func _petrion_memory() -> float:
	var o := String(GameState.chapter_outcomes.get(39, ""))
	if o == "":
		return 0.0
	petrion_man = Person.new({"coat": Color("4a5a6a"), "pants": Color("2a2a30"), "beard": true, "hair": Color("6a5a4a"), "skin": Color("d8b090")})
	petrion_man.set_meta("spk", "SPK_TOWNSMAN")
	_stage.add_child(petrion_man)
	var spot := Person.clear_spot(get_tree(), player.global_position + Vector3(-1.4, -0.05, -1.2), petrion_man, 0.5,
		player.camera.global_position)
	# Kalabalığın içinden yürüyüp gelir (yanında beliriyordu)
	petrion_man.global_position = spot + Vector3(-3.0, 0, -3.0)
	petrion_man.look_target = player
	if _ev_soz:
		# Oyuncu eve koşarken adam caddeden, arkasından yetişir. Tırmandıysa pencerenin altında durup yukarı seslenir (yer
		# oyuncunun yüksekliğinden alınıyordu: yanan odanın içinde, karşısında beliriyordu)
		var ark := player.global_transform.basis.z
		var bas := player.global_position + Vector3(ark.x, 0, ark.z).normalized() * 7.0
		petrion_man.global_position = Vector3(clampf(bas.x, -3.6, 1.4), 0.0, bas.z)
		var u := 0.0
		while (u < 9.0 or hud.chain_busy()) and is_instance_valid(petrion_man) and is_instance_valid(player):
			var ust := player.global_position.y > 1.5
			var d := (PENCERE_ALTI if ust else player.global_position) - petrion_man.global_position
			d.y = 0.0
			if d.length() < (0.3 if ust else 1.9):
				if hud.chain_busy():
					await get_tree().process_frame
					continue
				break
			await Stage.approach(petrion_man, petrion_man.global_position + d.normalized() * minf(d.length() - (0.0 if ust else 1.5), 2.2), 0.0, 3.0)
			u += 0.75
		if not is_instance_valid(petrion_man) or not is_instance_valid(player):
			return 0.0
	else:
		player.face(spot + Vector3(0, 1.5, 0))
		await Stage.approach(petrion_man, spot, 0.0, 1.8)
		player.face(petrion_man.global_position + Vector3(0, 1.5, 0))
	_petrion_said = true
	if o == "39O.1":
		var ipk := Node3D.new()                          # sarılı ip (eskisi 1 m ağızlı huniydi)
		ipk.position = Vector3(0.28, 0.9, 0.12)
		petrion_man.add_child(ipk)
		if EsyaModel.k38_el(ipk, "halat_kangali") == null:
			for k in 3:
				Props.ring(ipk, 0.12, 0.155, Vector3(0, 0, -0.03 + k * 0.03), Color("a08a5a"), Vector3(90, 0, 0))
		var asagida := player.global_position.y < 1.5
		if asagida:
			Stage.reach(petrion_man, Stage.player_arm(player), 0.8)      # ipi uzatır
		await hud.say("SPK_TOWNSMAN", "D31O_TW_39_OK")
		if is_instance_valid(ipk) and not Stage.fast():
			if asagida and player.global_position.y < 1.5:
				ipk.queue_free()                         # Tolga kangalı omzuna takar
			else:
				_ip_firlat(ipk)                          # yukarıdaysa pencereden içeri atar
		_petrion_bonus = PETRION_ROPE
		await hud.say("SPK_TOLGA", "D31O_T_39_OK")
	else:
		await hud.say("SPK_TOWNSMAN", "D31O_TW_39_BAD")
		await hud.say("SPK_TOLGA", "D31O_T_39_BAD")
	if not _ev_soz:
		player.face(Vector3(HX0, 4.0, (HZ0 + HZ1) * 0.5))
	return _petrion_bonus


const PENCERE_ALTI := Vector3(0.9, 0.0, -75.9)      # caddede, indirme penceresinin karşısı


## Kangal caddeden pencerenin eşiğine uçar, içeride yerde kalır
func _ip_firlat(ipk: Node3D) -> void:
	var a := ipk.global_position
	ipk.reparent(_stage)
	var b := WINDOW + Vector3(0.75, 0.06, 0.75)
	Audio.sfx("whoosh_fly", -14.0, 1.3)
	var tw := ipk.create_tween()
	tw.tween_method(func(u: float) -> void:
		ipk.global_position = a.lerp(b, u) + Vector3(0, sin(u * PI) * 1.5, 0)
		ipk.rotation.z = u * 5.0, 0.0, 1.0, 0.9)
	tw.tween_callback(func() -> void:
		ipk.rotation = Vector3(-PI * 0.5, 0, 0)
		Audio.sfx_at("cloth", ipk, -8.0))


## Yanık ev: zemin kat dolu (kapısı çökük), üst katta yarı çökük oda (çatı yok, közler); öne bakan duvarda
## sarayın yanında yanık bir delik (kiriş oradan girer) ve indirme penceresi. Sarayın revak üstü katı bir çıkıntı.
func _build_burnt_house() -> void:
	var c := Color("8a7a66")
	var soot := Color("2a2420")
	var w := HX1 - HX0
	var d := HZ1 - HZ0
	var zc := (HZ0 + HZ1) * 0.5
	Props.set_pattern(Props.solid(_stage, Vector3(w, ROOM_Y, d), Vector3(HX0 + w * 0.5, ROOM_Y * 0.5, zc), Color.WHITE), c, "plaster")
	# Kapının ardı: is içinde oda; yanık kanattan kalan, tepesi kömürleşmiş tahtalar sövede asılı (düz kahverengi levhaydı)
	var yf := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(HX0, 0, zc))
	Kir.ic_derinlik(_stage, [[yf * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.045)), 1.4, 2.2, 0.4, 0, 23]], 1.6)
	var kt: Array = []
	for q in 4:
		var kb: float = [2.02, 1.74, 1.22, 0.7][q]
		kt.append([yf * Mutfak.kalas_xf(Vector3(0.185, kb, 0.045), Vector3(-0.6 + q * 0.19, kb * 0.5, 0.1 + 0.012 * (q % 2)), Vector3(0, 0, [0.0, -1.0, 1.5, -2.5][q])), Color("4a3526").lerp(KOMUR, 0.25 * q)])
	for y: float in [0.42, 1.5]:
		kt.append([yf * Mutfak.kalas_xf(Vector3(0.62 if y < 1.0 else 0.4, 0.1, 0.035), Vector3(-0.4 if y < 1.0 else -0.5, y, 0.145), Vector3(0, 0, 1.5)), Color("3c2c21")])
	# Kat döşemesinin duvardan çıkan kiriş uçları: kapının ve deliğin çevresi kömür
	for q in 9:
		var bx := -3.75 + q * 0.94
		kt.append([yf * Mutfak.kalas_xf(Vector3(0.14, 0.15, 0.5 + 0.12 * ((q * 3) % 4)), Vector3(bx, ROOM_Y - 0.14, 0.1), Vector3(3.0 * ((q % 3) - 1), 2.0 * ((q % 2) * 2 - 1), 0)), KOMUR.lerp(Color("5a4332"), clampf(absf(bx) / 4.0 - 0.15, 0.0, 0.8))])
	kt.append([yf * Mutfak.kalas_xf(Vector3(d - 0.1, 0.17, 0.1), Vector3(0, ROOM_Y + 0.03, 0.03), Vector3.ZERO), Color("46352a")])
	Mutfak.kalaslar(_stage, kt)
	# Kapının dibinde çöken molozlar ve kömür kirişler (altı iri düz kutuydu; Kadri'nin durduğu pencere dibi açık)
	var kr := RandomNumberGenerator.new()
	kr.seed = 3102
	var dm: Array = []
	for k in 54:
		var u := kr.randf()
		var mp := Vector3(HX0 - 0.1 - u * 1.25, (1.0 - u) * 0.38 * kr.randf(), zc + 0.45 + kr.randf_range(-0.85, 1.35) * (0.75 + 0.35 * u))
		if Vector2(mp.x - 3.1, mp.z - WINDOW.z).length() > 0.85:
			dm.append([mp, lerpf(0.36, 0.13, u) * kr.randf_range(0.7, 1.2), k % 3 == 0])
	Moloz.serp(_stage, dm, kr, "Kapi_Molozu")
	# İki büyük mertek dibi molozda, üst ucu kapının yanındaki duvara dayalı (biri ortasından, havada çapraz duruyordu)
	var dayali := func(a: Vector3, b: Vector3, en: float, renk: Color) -> Array:
		return [Mutfak.kalas_xf(Vector3(en, en * 1.1, a.distance_to(b)), (a + b) * 0.5, Basis.looking_at((b - a).normalized(), Vector3.UP)), renk]
	Mutfak.kalaslar(_stage, [dayali.call(Vector3(HX0 - 1.22, 0.06, zc + 1.0), Vector3(HX0 - 0.1, 1.72, zc + 1.32), 0.17, KOMUR), dayali.call(Vector3(HX0 - 0.95, 0.1, zc + 1.55), Vector3(HX0 - 0.09, 1.02, zc + 1.16), 0.13, KOMUR.darkened(0.2)),
		[Vector3(0.16, 0.05, 1.7), Vector3(HX0 - 0.95, 0.16, zc + 1.35), KOMUR.lightened(0.08), Vector3(6, 40, 5)]])
	var up := 3.0
	var top := ROOM_Y + up
	# Arka ve yan duvarlar (üst kat)
	Props.set_pattern(Props.solid(_stage, Vector3(0.25, up, d), Vector3(HX1 - 0.12, ROOM_Y + up * 0.5, zc), Color.WHITE), c.darkened(0.2), "plaster")
	for z: float in [HZ0 + 0.12, HZ1 - 0.12]:
		Props.set_pattern(Props.solid(_stage, Vector3(w, up, 0.25), Vector3(HX0 + w * 0.5, ROOM_Y + up * 0.5, z), Color.WHITE), c.darkened(0.2), "plaster")
	# Ön duvar: delik (z HZ1-2.2..HZ1-0.25, tam boy), pencere (z WINDOW.z ±0.55, y +0.5..+1.7)
	var fx := HX0 + 0.12
	for seg: Array in [[HZ0 + 0.25, WINDOW.z - 0.55, ROOM_Y, top], [WINDOW.z + 0.55, HZ1 - 2.2, ROOM_Y, top],
			[WINDOW.z - 0.55, WINDOW.z + 0.55, ROOM_Y, ROOM_Y + 0.5], [WINDOW.z - 0.55, WINDOW.z + 0.55, ROOM_Y + 1.7, top]]:
		var zz: float = (seg[0] + seg[1]) * 0.5
		var hh: float = seg[3] - seg[2]
		Props.set_pattern(Props.solid(_stage, Vector3(0.25, hh, seg[1] - seg[0]), Vector3(fx, seg[2] + hh * 0.5, zz), Color.WHITE), c.darkened(0.25), "plaster")
	# Kömür lekeleri ve yanık üst kenar
	# ASCI 44: üstü baştan başa kara levhaydı (çatısız denen odanın tavanı gibi duruyordu): kırık duvar dişleri, yumuşak kurum
	var yr := RandomNumberGenerator.new()
	yr.seed = 3103
	var yd := Dressing.new(3103)
	for yz: Array in [[Vector3(HX0, 0, zc), -PI * 0.5, d], [Vector3(HX1, 0, zc), PI * 0.5, d], [Vector3(HX0 + w * 0.5, 0, HZ0), PI, w], [Vector3(HX0 + w * 0.5, 0, HZ1), 0.0, w]]:
		yd.at(yz[0], yz[1])
		CEPHE.dis(yd, yr, -float(yz[2]) * 0.5, float(yz[2]) * 0.5, top, 0.8, 0.26, Color("93836e"), soot, -0.13)
	yd.at(Vector3(HX0, 0, zc), -PI * 0.5)
	CEPHE.subasman(yd, yr, -d * 0.5 + 0.05, d * 0.5 - 0.05, 0.5, CEPHE.TAS, Vector2(-0.8, 0.8))
	CEPHE.kapi(yd, yr, 0.0, 1.4, 2.2, soot, true)
	# Kocaman boş sıva yüzeyi: köşe taşı, tuğla hatıl, yanmış pencereler, dökük sıva, çatlak (kendi üreteci: yr'nin sırası aynı)
	var dr := RandomNumberGenerator.new()
	dr.seed = 3106
	CEPHE.koseler(yd, dr, d * 0.5, 0.52, ROOM_Y - 0.1)
	for k in 7:
		yd.box(Vector3(0.44 if k % 2 == 0 else 0.27, 0.335, 0.07), Vector3(-d * 0.5 + (0.22 if k % 2 == 0 else 0.135), ROOM_Y + 0.35 + k * 0.36, 0.012), CEPHE.TAS.darkened(0.08 * (k % 3) + 0.05 * k))
	for sx: float in [-1.0, 1.0]:
		CEPHE.kusak(yd, dr, 1.05 if sx > 0.0 else -d * 0.5 + 0.46, d * 0.5 - 0.46 if sx > 0.0 else -1.05, 1.32, 3)
		CEPHE.pencere(yd, dr, sx * 2.72, 2.25, 0.66, 0.84, Color("33261d"), Color("4a3527"), 38.0 if sx > 0.0 else -1.0)
	for q: Array in [[1.75, 2.35, 0.42, 0.34], [3.35, 0.95, 0.62, 0.26], [-1.75, 2.62, 0.4, 0.3], [-3.3, 0.98, 0.7, 0.28], [-2.75, 4.75, 0.78, 0.5], [0.85, 5.25, 0.62, 0.42], [-3.45, 5.75, 0.4, 0.3]]:
		CEPHE.dokuk(yd, dr, q[0], q[1], q[2], q[3])
	for q: Array in [[1.35, 3.1, 0.9], [3.55, 2.9, 1.1], [-3.7, 3.0, 1.2], [-2.0, 2.0, 0.6], [-2.1, 5.9, 1.2], [1.6, 6.0, 0.8], [0.2, 4.7, 0.7]]:
		CEPHE.catlak(yd, dr, q[0], q[1], q[2])
	# Yan duvarlar (aralıktan görünen çıplak sıva)
	for s: float in [-1.0, 1.0]:
		yd.at(Vector3(HX0 + w * 0.5, 0, HZ1 if s > 0.0 else HZ0), 0.0 if s > 0.0 else PI)
		CEPHE.subasman(yd, dr, -w * 0.5 + 0.05, w * 0.5 - 0.05, 0.5)
		CEPHE.koseler(yd, dr, w * 0.5, 0.52, top - 0.4)
		CEPHE.kusak(yd, dr, -w * 0.5 + 0.46, w * 0.5 - 0.46, 1.32, 3)
		CEPHE.kusak(yd, dr, -w * 0.5 + 0.46, w * 0.5 - 0.46, ROOM_Y - 0.12, 2)
		for q: Array in [[-2.1, 2.3, 0.62, 0.42], [1.2, 0.98, 0.7, 0.28], [-1.2, 4.7, 0.7, 0.45], [2.0, 5.2, 0.55, 0.4], [-2.5, 5.6, 0.4, 0.3]]:
			CEPHE.dokuk(yd, dr, float(q[0]) * s, q[1], q[2], q[3])
		for q: Array in [[-1.3, 3.1, 1.0], [-2.7, 3.0, 0.8], [0.6, 3.0, 1.2], [-1.9, 6.0, 0.9]]:
			CEPHE.catlak(yd, dr, float(q[0]) * s, q[1], q[2])
	yd.at(Vector3.ZERO)
	yd.build(_stage)
	var cb := Basis(Vector3.UP, -PI * 0.5)
	CEPHE.is_lekeleri(_stage, "is_ust", range(4).map(func(k: int) -> Transform3D:
		return Transform3D(cb * Basis.from_scale(Vector3(d * 0.25, 1.8, 1)), Vector3(HX0 - 0.03, top - 0.9, HZ0 + (k + 0.5) * d * 0.25))), 0.9)
	CEPHE.is_lekeleri(_stage, "is_dil", [Transform3D(cb * Basis.from_scale(Vector3(2.4, 2.6, 1)), Vector3(HX0 - 0.035, 3.7, zc)),
		Transform3D(cb * Basis.from_scale(Vector3(1.9, 1.5, 1)), Vector3(HX0 - 0.04, ROOM_Y + 2.4, WINDOW.z)),
		Transform3D(cb * Basis.from_scale(Vector3(1.3, 1.7, 1)), Vector3(HX0 - 0.036, 3.3, zc + 2.72)), Transform3D(cb * Basis.from_scale(Vector3(1.2, 1.5, 1)), Vector3(HX0 - 0.036, 3.2, zc - 2.72))], 0.9)
	CEPHE.is_lekeleri(_stage, "is_ust", [-1.0, 1.0].map(func(s: float) -> Transform3D:      # dipten yükselen nem ve kir
		return Transform3D(cb * Basis(Vector3.BACK, PI) * Basis.from_scale(Vector3(3.1, 1.2, 1)), Vector3(HX0 - 0.032, 1.1, zc + s * 2.6))), 0.45)
	var ck: Array = []
	for k in 4:
		ck.append([Vector3(w, 0.2, 0.22), Vector3(HX0 + w * 0.5, top - 0.3, HZ0 + 1.5 + k * 2.0), KOMUR.darkened(0.1), Vector3(randf_range(-10, 10), 0, randf_range(-14, 14))])
	Mutfak.kalaslar(_stage, ck)
	_embers.append(Vfx.smolder(_stage, Vector3(HX0 + w * 0.6, ROOM_Y + 0.4, zc - 1.0), 1.4))
	_embers.append(Vfx.smolder(_stage, Vector3(HX1 - 1.2, ROOM_Y + 0.2, HZ0 + 1.6), 0.9))
	Scenery.smoke_column(_stage, Vector3(HX0 + w * 0.5, top, zc), false)
	# Sarayın revak üstü: katı çıkıntı (cephe tırmanışının ilk durağı)
	var ledge := Props.solid(_stage, Vector3(2.2, 0.35, 12.4), Vector3(FallenCity.PALACE.x - 1.1, LEDGE_Y - 0.175, FallenCity.PALACE.z - 0.1), Color.WHITE)
	ledge.get_child(0).visible = false
	# Kömürleşmiş kiriş: çıkıntının ucundan evin deliğine (iki kiriş yan yana, biri kırık)
	_beam = Node3D.new()
	_stage.add_child(_beam)
	_beam.position = BEAM_A
	var len := BEAM_A.distance_to(BEAM_B)
	_beam.look_at_from_position(BEAM_A, BEAM_B, Vector3.UP)
	# Kömürleşmiş gerçek kalaslar (düz siyah kutulardı)
	Mutfak.kalaslar(_beam, [[Vector3(0.26, 0.24, len), Vector3(0, -0.12, -len * 0.5), KOMUR],
		[Vector3(0.2, 0.2, len * 0.6), Vector3(0.45, -0.3, -len * 0.3), KOMUR.darkened(0.2), Vector3(0, 0, 18)]])
	# İçeride: devrik kirişin altında azap, köşede çocuk
	azap = Person.new({"coat": Color("8a3a2e"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("c89070")})
	azap.set_meta("spk", "SPK_AZAP")
	azap.set_meta("no_talk", true)
	_stage.add_child(azap)
	azap.position = Vector3(8.0, ROOM_Y + 0.12, -77.2)
	azap.rotation = Vector3(-PI * 0.5, PI * 0.5, 0)
	child = Person.new({"coat": Color("6a5a7a"), "pants": Color("3a3028"), "child": true, "hair": Color("3a2a1e")})
	child.set_meta("gderi_tip", "osm_cocuk")      # G27: kadro modeli tipi (osm_cocuk pakete gelene dek eski bebek)
	child.set_meta("no_talk", true)
	_stage.add_child(child)
	child.position = Vector3(6.4, ROOM_Y, -79.4)
	child.rotation.y = PI * 0.25
	child.set_activity("sit_ground")
	_fallen_beam = Node3D.new()
	_stage.add_child(_fallen_beam)
	_fallen_beam.position = Vector3(7.4, ROOM_Y + 0.2, -76.0)
	# Kiriş azabın baldırlarının üstünden geçer, bir ucu yıkıntıya dayalı (bacağın içinden geçen düz siyah kutuydu)
	Mutfak.kalaslar(_fallen_beam, [[Vector3(0.24, 0.26, 4.6), Vector3(0, 0.12, -1.2), KOMUR, Vector3(4, 30, 0)]])
	var yk: Array = []
	for k in 9:
		var ka := yr.randf() * TAU
		yk.append([Vector3(0.1 + yr.randf() * 0.08, 0.07, 0.7 + yr.randf() * 1.1), Vector3(HX1 - 1.0 - yr.randf() * 1.3, ROOM_Y + 0.06 + yr.randf() * 0.2, HZ1 - 1.0 - yr.randf() * 1.6),
			KOMUR.lightened(yr.randf() * 0.12), Vector3(yr.randf_range(-14, 14), rad_to_deg(ka), yr.randf_range(-20, 20))])
	Mutfak.kalaslar(_stage, yk)
	_yanik_oda(yr)
	var mz: Array = []
	for k in 46:
		mz.append([Vector3(yr.randf_range(HX0 + 0.5, HX1 - 0.5), ROOM_Y + 0.02, yr.randf_range(HZ0 + 0.5, HZ1 - 0.5)), 0.05 + yr.randf() * 0.09, k % 3 == 0])
	Moloz.serp(_stage, mz, yr)
	Props.interactable(azap, "azap", Vector3(1.6, 1.4, 1.6), Vector3(0, 0, 0))
	Props.interactable(child, "child", Vector3(1.2, 1.2, 1.2), Vector3(0, 0.6, 0))


## Yanık odanın içi (açık renkli düz zemin, çıplak duvardı): yer yer kömürleşmiş döşeme tahtaları, duvarlarda kurum, köşelere
## yıkılmış dam (kiremit, mertek), devrik iskemle, yanık sandık, kırık küp, savrulmuş örtü. Yürünen yer ve kişilerin çevresi boş
func _yanik_oda(yr: RandomNumberGenerator) -> void:
	var w := HX1 - HX0
	var y := ROOM_Y
	var kl: Array = []
	var n := int((HZ1 - HZ0 - 0.5) / 0.29)
	for k in n:
		var z := HZ0 + 0.4 + k * 0.29
		var x := HX0 + 0.25
		while x < HX1 - 0.4:
			var l := minf(yr.randf_range(1.5, 3.2), HX1 - 0.25 - x)
			var yanik := clampf(1.25 - Vector2(x + l * 0.5 - (HX1 - 1.6), (z - (HZ0 + 1.8)) * 0.7).length() * 0.24 + yr.randf_range(-0.22, 0.22), 0.0, 1.0)
			kl.append([Vector3(l - 0.012, 0.04, 0.278), Vector3(x + l * 0.5, y + 0.002 + yr.randf() * 0.006, z), Color("8a6a48").lerp(Color("231d19"), yanik).darkened(yr.randf() * 0.14), Vector3(0, yr.randf_range(-0.25, 0.25), 0)])
			x += l
	# köşedeki yıkıntıdan çıkan mertekler, devrik iskemle
	for k: Array in [[2.6, 10.2, -79.2, 0.75, 24.0, 28.0], [2.1, 9.7, -78.6, 0.5, -38.0, 14.0], [1.9, 10.6, -73.6, 0.6, 62.0, 24.0], [1.5, 10.0, -73.2, 0.4, 8.0, 10.0]]:
		kl.append([Vector3(0.13, 0.13, k[0]), Vector3(k[1], y + k[3], k[2]), KOMUR.darkened(yr.randf() * 0.2), Vector3(k[5], k[4], 0)])
	var isk := Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(8.9, y + 0.2, -79.7))
	kl.append([isk * Mutfak.kalas_xf(Vector3(0.36, 0.035, 0.36), Vector3(0, 0.2, 0)), Color("5e432c")])
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kl.append([isk * Mutfak.kalas_xf(Vector3(0.04, 0.4, 0.04), Vector3(sx * 0.14, 0.0, sz * 0.14)), Color("4a3524")])
	Mutfak.kalaslar(_stage, kl)
	var ts: Array = [[Vector3(HX1 - 0.9, y, HZ0 + 0.95), Vector2(1.9, 1.6), 0.75, 0.3, Color("57483d")], [Vector3(HX1 - 0.8, y, HZ1 - 0.9), Vector2(1.7, 1.5), 0.6, 0.9, Color("5d4f44")]]
	Kir.tumsekler(_stage, ts, 3105)
	var tg: Array = []
	for t: Array in ts:
		var yc: Vector2 = t[1]
		for k in 44:
			var a := yr.randf() * TAU
			var u := sqrt(yr.randf()) * 1.12
			var q := Basis(Vector3.UP, float(t[3])) * Vector3(cos(a) * u * yc.x, 0, sin(a) * u * yc.y)
			var p := (t[0] as Vector3) + q
			if p.x < HX1 - 0.3 and p.z > HZ0 + 0.3 and p.z < HZ1 - 0.3:
				tg.append([p + Vector3(0, Kir.tumsek_h(u) * float(t[2]) + 0.02, 0), yr.randf_range(0.12, 0.24), k % 5 != 0])
	Moloz.serp(_stage, tg, yr, "Dam_Yikinti")
	Mutfak.sandik(_stage, Vector3(9.4, y + 0.02, -80.15), Vector3(0.95, 0.5, 0.5), 6.0, Color(0.34, 0.28, 0.24))
	Kir.kupler(_stage, [[Vector3(5.5, y + 0.02, -80.0), 0.6, 0.95], [Vector3(10.7, y + 0.02, -76.0), -1.2, 1.0]], 3106)
	Kir.yer_bezleri(_stage, [[Vector3(9.6, y + 0.02, -75.3), 0.5, Vector2(1.5, 1.0), Color("6a3a30")]], 3107)
	# Duvarlarda kurum: üstten aşağı kararma, köz köşesinde yukarı diller (iç yüzler)
	var ust: Array = []
	var dil: Array = []
	for q: Array in [[Vector3(HX1 - 0.26, 0, (HZ0 + HZ1) * 0.5), -PI * 0.5, HZ1 - HZ0], [Vector3(HX0 + w * 0.5, 0, HZ0 + 0.26), 0.0, w], [Vector3(HX0 + w * 0.5, 0, HZ1 - 0.26), PI, w], [Vector3(HX0 + 0.26, 0, (HZ0 + HZ1) * 0.5), PI * 0.5, HZ1 - HZ0]]:
		var b := Basis(Vector3.UP, float(q[1]))
		for k in 4:
			var x := (k + 0.5) * float(q[2]) * 0.25 - float(q[2]) * 0.5
			ust.append(Transform3D(b * Basis.from_scale(Vector3(float(q[2]) * 0.25, 1.7, 1)), (q[0] as Vector3) + b * Vector3(x, 0, 0) + Vector3(0, y + 2.15, 0)))
	for p: Array in [[Vector3(HX1 - 0.27, y + 1.5, HZ0 + 1.6), -PI * 0.5, 2.4], [Vector3(HX1 - 1.7, y + 1.5, HZ0 + 0.27), 0.0, 2.6], [Vector3(HX1 - 0.27, y + 1.3, HZ1 - 1.7), -PI * 0.5, 2.0], [Vector3(7.0, y + 1.3, HZ0 + 0.27), 0.0, 1.7]]:
		dil.append(Transform3D(Basis(Vector3.UP, float(p[1])) * Basis.from_scale(Vector3(p[2], 2.9, 1)), p[0]))
	CEPHE.is_lekeleri(_stage, "is_ust", ust, 0.9)
	CEPHE.is_lekeleri(_stage, "is_dil", dil, 0.9)


## Caddede: Kadri kazanının başında (kepçeyle karıştırır, kuyruk), tellal caddenin öbür ucundan yürür, halk
func _build_street_people() -> void:
	var pot := Vector3(-2.6, 0.0, -44.0)
	# Kadri kazanın içinde duruyor, alevler çorbanın üstünde yanıyordu: aşçı sahnesinin kazanı (ateş altında)
	Mutfak.kazan(_stage, pot, 1.04, 20.0, {"icerik": Color("c89a50")})
	Mutfak.kati(_stage, Vector3(0.9, 1.0, 0.9), pot + Vector3(0, 0.5, 0))
	var od_isik := OmniLight3D.new()
	od_isik.light_color = Color("ff9a4a")
	od_isik.light_energy = 1.2
	od_isik.omni_range = 4.0
	od_isik.position = pot + Vector3(0, 0.35, 0.7)
	_stage.add_child(od_isik)
	Scenery.smoke_column(_stage, pot + Vector3(0, 1.2, 0), false)
	kadri = Person.new({"coat": Color("e8e0d0"), "pants": Color("6a4a3a"), "hat": "cook", "mustache": true, "beard": true, "skin": Color("c89070")})
	kadri.set_meta("spk", "SPK_KADRI")
	_stage.add_child(kadri)
	kadri.position = pot + Vector3(-0.98, 0, 0.1)
	kadri.rotation.y = PI * 0.5
	kadri.set_activity("stir")
	for i in 5:
		var q := Person.new({"coat": [Color("6a5040"), Color("4a5a6a"), Color("7a4a3a"), Color("5a5040"), Color("3a5a3a")][i], "pants": Color("2a2a30"),
			"beard": i % 2 == 0, "skin": Color("d8b090"), "skirt": i == 3, "hat": "bun" if i == 3 else "none"})
		q.set_meta("no_talk", true)
		q.set_meta("gderi_tip", "biz_sivil")      # 0.99.137: kazan kuyruğu Bizans halkı (kadro8 çeşitleri)
		_stage.add_child(q)
		# Kuyruk caddenin boyunca uzar, herkes önündekine bakar (baştaki kilise nöbetçisinin içinde duruyordu, kuyruk yolu kesiyordu)
		q.position = pot + (Vector3(1.05, 0, -0.1) if i == 0 else Vector3(1.15 + (i % 2) * 0.12, 0, -0.15 - i * 0.82))
		q.rotation.y = -PI * 0.5 if i == 0 else 0.12 * (1 if i % 2 == 0 else -1)
	var herald := Person.new({"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("c89070")})
	herald.set_meta("spk", "SPK_HERALD")
	herald.set_meta("no_talk", true)
	_stage.add_child(herald)
	herald.position = Vector3(1.0, 0, FallenCity.Z1 + 4.0)
	var tw := herald.create_tween()
	tw.tween_property(herald, "position:z", -50.0, 26.0)
	_cadde_hayati()


## Kazana dek uzanan boş yürüyüşte fethin ertesi sabahı (konuşma yok): kapısını onaran marangoz, eşiğini süpüren kadın, kaçışan
## tavuklar, esnafla konuşan yeniçeri, saman yiyen at ve seyisi, caddede yük taşıyan iki kişi
func _cadde_hayati() -> void:
	var yeni := func(tip: String, renk: Color, yer: Vector3, bak: Vector3, ek := {}) -> Person:
		var a := {"coat": renk, "pants": Color("2a2a30") if tip == "biz_sivil" else Color("e8e0d0"), "skin": Color("d8b090")}
		a.merge(ek, true)
		var p := Person.new(a)
		p.set_meta("no_talk", true)
		p.set_meta("gderi_tip", tip)
		p.position = yer
		p.rotation.y = atan2(bak.x - yer.x, bak.z - yer.z)
		_stage.add_child(p)
		return p
	# Marangoz: iki ayaklı tezgâhta sökülmüş kapı kanadı
	var tz := Vector3(3.3, 0, -20.0)      # sokaktaki ateşlerden uzakta
	var ayak: Array = []
	for sz: float in [-0.62, 0.62]:
		ayak.append([tz + Vector3(-0.48, 0.7, sz), tz + Vector3(0.48, 0.7, sz), 0.05])
		for sx: float in [-1.0, 1.0]:
			for u: float in [-1.0, 1.0]:
				ayak.append([tz + Vector3(sx * 0.42, -0.02, sz + u * 0.2), tz + Vector3(sx * 0.36, 0.7, sz), 0.032])
	Mutfak.direkler(_stage, ayak, Color("6e5238"), 311)
	var kn: Array = []
	for k in 3:
		kn.append([Vector3(0.27, 0.05, 1.9), tz + Vector3(-0.29 + k * 0.29, 0.775, 0.02 * (k - 1)), Color("7a5a3a").lightened(0.05 * k)])
	for sz: float in [-0.55, 0.55]:
		kn.append([Vector3(0.84, 0.035, 0.13), tz + Vector3(0, 0.817, sz), Color("63472c")])
	Mutfak.kalaslar(_stage, kn)
	Mutfak.kati(_stage, Vector3(0.95, 0.85, 1.95), tz + Vector3(0, 0.42, 0))
	var usta: Person = yeni.call("hamal", Color("7a4a3a"), tz + Vector3(0.05, 0, -1.45), tz, {"beard": true, "pants": Color("2a2a30")})      # iş başında pelerin giyilmez
	usta.set_activity("hammer")
	usta.give_tool("hammer")
	usta.is_hedefi(tz + Vector3(0.0, 0.84, -0.62))
	# Eşiğini süpüren kadın
	var kadin: Person = yeni.call("biz_sivil", Color("5a6a7a"), Vector3(3.35, 0, -25.6), Vector3(2.3, 0, -24.4), {"skirt": true, "hat": "bun", "hair": Color("3a2a1e")})
	kadin.set_activity("sweep")
	kadin.give_tool("broom")
	# Sahipsiz kalan tavuklar yaklaşınca kaçışır (yakalanmaz: ordugâhtaki sayaca karışmasın)
	for k in 3:
		var hen := Chicken.new()
		hen.yard = Rect2(1.9, -43.6, 2.3, 3.6)
		hen._catch_cd = 1.0e9
		hen.position = Vector3(2.7 + (k % 2) * 0.7, 0, -40.8 - k * 0.9)
		_stage.add_child(hen)
	# Esnafla konuşan yeniçeri
	var ye := Vector3(-3.0, 0, -34.1)
	var es := Vector3(-2.25, 0, -34.95)
	(yeni.call("osm_asker", Color("b3262d"), ye, es, {"hat": "bork", "mustache": true, "skin": Color("d9a07a")}) as Person).set_activity("sohbet_el")
	(yeni.call("biz_sivil", Color("4a5a6a"), es, ye, {"beard": true}) as Person).set_activity("sohbet_dinle")
	# Bağlı at ve seyisi
	Kit.horse(_stage, Vector3(3.3, 0, -37.0), 0.0, "Idle", Color("6a4a30"))
	Talim.yigin(_stage, Vector3(3.35, 0, -35.45), 0.42, 0.36, 0.24, 9)
	(yeni.call("osm_asker", Color("2f5fa8"), Vector3(2.25, 0, -36.4), Vector3(3.3, 0, -36.7), {"hat": "turban", "mustache": true}) as Person).set_activity("hands_behind")
	# Yük taşıyan iki kişi (kazanın berisinde gidip gelir)
	var yol: Array[Vector3] = []
	for k in 8:
		yol.append(Vector3(-1.7 if k % 2 == 0 else 1.5, 0, -13.0 - k * 3.6))
	for k in 2:
		var p: Person = yeni.call("biz_sivil", [Color("6a5040"), Color("3a5a3a")][k], yol[1 + k * 4], yol[2 + k * 3], {"beard": k == 0})
		p.set_meta("walker", true)
		p.carry(["earth", "basket"][k])
		var w := Walker.new()
		w.nodes = yol
		w.seed_value = 3150 + k
		w.space_owner = _stage
		w.person = p
		_stage.add_child(w)


## Yanık ev döngüsü: tırmanış → kiriş → kirişi kaldır → çocuğu indir. Sayaç biterse ya da can sıfırlanırsa false.
func _house_loop() -> bool:
	var stage := "climb"
	var s := 0.0                   # kiriş üstünde ilerleme (0..1)
	var bal := 0.0
	var lift := 0
	var lower := 0.0
	var ember_t := 3.0
	var creaks := 0
	var fell := false
	var bot_t := 0.0
	var rope_mi: MeshInstance3D = null      # pencereden çocuğa uzanan ip (39O.1: kuyu ipi; 39O.2: kuşak)
	while house_left > 0.0 and player.hp > 0.0:
		_ev_asama = stage
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if not _ev_soz:
			house_left -= dt
		var p := player.global_position
		match stage:
			"climb":
				hud.set_objective(tr("UI_OBJ31O_HOUSE") % ceili(house_left), BEAM_A + Vector3(0, 1.2, 0))
				if p.y > LEDGE_Y - 0.3 and p.distance_to(BEAM_A) < 1.6:
					stage = "beam"
					s = 0.0
					bal = 0.0
					player.disable_climb()          # tırmanış kirişte ve odada oyuncuyu duvara yapıştırmasın
					player.frozen = true
					hud.bark("SPK_TOLGA", "D31O_T_BEAM_CREAK", 3.0)
				if GameState.autotest:
					bot_t += dt
					if bot_t > 1.0:
						player.global_position = BEAM_A + Vector3(0, 0.05, 0.6)
			"beam":
				hud.set_objective(tr("UI_OBJ31O_BEAM"), BEAM_B + Vector3(0, 1.2, 0))
				balance.visible = true
				balance.label_text = tr("UI_OBJ31O_BEAM")
				var input := Input.get_axis("move_left", "move_right")
				var fwd := Input.get_axis("move_back", "move_forward")
				if GameState.autotest:
					input = -signf(bal) * 0.9 if absf(bal) > 0.12 else 0.0
					if _late() and beam_falls == 0:
						input = 1.0
					fwd = 1.0
				var wob := sin(GameState.play_time * 2.1) * 0.35 + sin(GameState.play_time * 5.7) * 0.2      # duraklatmada akmaz
				bal += (wob * 0.6 + input * 1.5) * dt * (1.0 + s * 0.6)
				s = clampf(s + maxf(fwd, 0.0) * dt / 5.0, 0.0, 1.0)
				# İki çatırdama: kiriş 10 cm çöker, ibre sıçrar, kıvılcım
				if creaks < 2 and s > 0.3 + creaks * 0.35:
					creaks += 1
					bal += randf_range(-0.45, 0.45)
					_beam.position.y -= 0.1
					Audio.sfx("wood_creak", -2.0, 0.7)
					Vfx.dust(self, BEAM_A.lerp(BEAM_B, s), 0.4)
					Fx.trauma(0.25)
				balance.value = bal
				var on := BEAM_A.lerp(BEAM_B, s) + Vector3(0, 0.05 - 0.1 * creaks, 0)
				var side := (BEAM_B - BEAM_A).cross(Vector3.UP).normalized()
				player.global_position = on + side * bal * 0.25
				player.face(BEAM_B + (BEAM_B - BEAM_A).normalized() * 3.0 + Vector3(0, 1.3, 0))
				player.camera.rotation.z = -bal * 0.12
				if absf(bal) >= 1.0:
					# Düşüş: moloza, −25 can; yeniden tırman
					beam_falls += 1
					balance.visible = false
					player.camera.rotation.z = 0.0
					# Hep cadde yanına düşer (sağa düşen sarayın ya da evin dolu gövdesine konuyordu)
					player.global_position = Vector3(minf(on.x - 1.3, 3.9), on.y - 1.0, on.z)
					player.frozen = false
					Audio.sfx("land_thud", -2.0, 0.7)
					await get_tree().create_timer(0.7, false).timeout
					player.hurt(25.0, Vector3.INF, true)
					player.enable_climb([Rect2(2.0, -72.5, 3.8, 17.0)])
					stage = "climb"
					bot_t = 0.0
				elif s >= 1.0:
					balance.visible = false
					player.camera.rotation.z = 0.0
					player.global_position = BEAM_B + Vector3(1.0, 0.1, -0.6)
					player.frozen = false
					stage = "room"
					hud.bark("SPK_AZAP", "D31O_S_EMBER", 2.5)
			"room":
				hud.set_objective(GameState.tr_pad("UI_OBJ31O_ROOM"), azap.global_position + Vector3(0, 1.0, 0))      # gösterge daha yok
				if _lift_req or (GameState.autotest and p.distance_to(azap.global_position) < 6.0):
					_lift_req = false
					stage = "lift"
					player.frozen = true
					player.face(_fallen_beam.global_position + Vector3(0, 0.5, 0))
					_strokes.clear()
					meter.enabled = true
					hud.set_qte(tr("UI_QTE31O_LIFT"))       # tuş Boşluk (gösterge); istem "E basılı" diyordu
					if azap.rig:
						azap.rig.lock += 1
						azap.rig.arm_r.rotation = Vector3(-2.2, 0, 0.2)
				if GameState.autotest:
					player.global_position = azap.global_position + Vector3(-1.2, 0.05, 0.8)
			"lift":
				hud.set_objective(tr("UI_OBJ31O_LIFT") % lift, _fallen_beam.global_position + Vector3(0, 1.0, 0))
				if Input.is_action_just_pressed("jump"):
					meter.press()
				while _strokes.size() > 0:
					var good: bool = _strokes.pop_front() or (GameState.autotest and not _late())   # yavaş karede bot ıskalamasın
					if good and not (_late() and lift == 1 and not fell):
						lift += 1
						var tw := _fallen_beam.create_tween()
						tw.tween_property(_fallen_beam, "rotation:z", deg_to_rad(12.0 * lift), 0.3)
						tw.parallel().tween_property(_fallen_beam, "position:y", ROOM_Y + 0.2 + 0.3 * lift, 0.3)
						Fx.trauma(0.2)
						Audio.sfx("wood_creak", -4.0, 0.9)
					else:
						fell = true
						var tw2 := _fallen_beam.create_tween()
						tw2.tween_property(_fallen_beam, "position:y", ROOM_Y + 0.2, 0.15)
						tw2.parallel().tween_property(_fallen_beam, "rotation:z", 0.0, 0.15)
						lift = 0
						Vfx.dust(self, _fallen_beam.global_position, 0.6)
						Audio.sfx("land_thud", -6.0, 0.9)
				if lift >= 3:
					meter.enabled = false
					hud.set_qte("")
					var tw3 := _fallen_beam.create_tween()
					tw3.tween_property(_fallen_beam, "position", _fallen_beam.position + Vector3(1.6, -0.1, 0), 0.5)
					tw3.parallel().tween_property(_fallen_beam, "rotation:z", deg_to_rad(80.0), 0.5)
					if azap.rig:
						azap.rig.lock = maxi(azap.rig.lock - 1, 0)
					azap.rotation = Vector3.ZERO
					azap.position = Vector3(8.6, ROOM_Y, -76.4)
					azap.set_activity("sit_ground")
					stage = "child"
					player.frozen = false
			"child":
				# Önce çocuk kucağa alınır: hedef onu söyler ve gösterir (ipi anlatıp pencereyi gösteriyordu)
				if not _child_taken and is_instance_valid(child):
					hud.set_objective(GameState.tr_pad("UI_OBJ31O_TAKE"), child, 0.9)
				else:
					hud.set_objective(_lower_obj(), WINDOW + Vector3(0, 1.0, 0))
				if p.distance_to(WINDOW + Vector3(0.9, 0, 0)) < 1.8 and (_child_taken or GameState.autotest):
					stage = "lower"
					lower = 0.0
					bal = 0.0
					player.frozen = true
					player.face(WINDOW + Vector3(-3.0, -1.0, 0))
					child.set_activity("")
					# Kadri kazanın başından pencerenin altına koşar (34 m öteden ışınlanıyordu)
					kadri.set_activity("")
					var kto := Vector3(WINDOW.x - 1.4, 0.0, WINDOW.z)
					Stage.face(kadri, kto)
					var ktw := create_tween()
					ktw.tween_property(kadri, "position", kto, 0.05 if Stage.fast() else clampf(kadri.position.distance_to(kto) / 6.0, 0.3, 4.0))
					ktw.tween_callback(func(): kadri.rotation.y = PI * 0.5)
					kadri.look_target = child
				if GameState.autotest:
					player.global_position = player.global_position.move_toward(WINDOW + Vector3(0.9, 0.05, 0), dt * 4.0)
					_child_taken = true
				if _child_taken and child.get_parent() == _stage:
					child.set_meta("no_audit", true)      # kucakta taşınıyor, sonra ipte sarkıtılır: havada olması kasıtlı
					child.visible = false                 # kucak ilk kişi görüşünde: gövde kamerayı kaplamasın (pencerede yeniden görünür)
					_arms_child(true)                     # kucakta: başı ve omzu alt kenarda, sol el altından tutar
					child.global_position = player.global_position + (-player.global_transform.basis.z) * 0.5 + Vector3(0, 0.2, 0)
			"lower":
				balance.visible = true
				_arms_child(false)
				balance.label_text = _lower_obj()
				hud.set_objective(_lower_obj(), kadri.global_position + Vector3(0, 1.6, 0))
				child.visible = true
				if rope_mi == null:
					_ip_ile = _petrion_bonus > 0.0
					var ipr := Color("a08a5a") if _ip_ile else Color("a8402a")
					rope_mi = Props.cyl(_stage, 0.02, 1.0, Vector3.ZERO, ipr)
					rope_mi.set_meta("ust", Props.cyl(_stage, 0.02, 1.0, Vector3.ZERO, ipr))
					rope_mi.set_meta("bel", Props.ring(child, 0.135, 0.17, Vector3(0, 1.14, 0.0), ipr))
				var hold := Input.is_action_pressed("interact") or GameState.autotest
				var input2 := Input.get_axis("move_left", "move_right")
				if GameState.autotest:
					input2 = -signf(bal) * 0.9 if absf(bal) > 0.1 else 0.0
				# İbre kaçtıkça hızlanır (39o'daki gibi): eski hâlinde tuşa hiç basmayan oyuncuda da ortada kalıyordu
				bal += (sin(house_left * 2.1) * 0.5 + bal * 0.4 + input2 * 1.4) * dt
				balance.value = bal
				if absf(bal) >= 1.0:
					bal = 0.0
					house_left -= 4.0
					Audio.sfx("cloth", -4.0, 0.8)
				if hold:
					lower = minf(lower + dt / 6.0, 1.0)
				child.global_position = Vector3(WINDOW.x - 0.5, lerpf(ROOM_Y + 0.6, 0.6, lower), WINDOW.z) + Vector3(0, 0, bal * 0.2)
				# İp koltuk altından dolanır, yüzünün önünden pencere eşiğine çıkar (tepesinden girip göğsünde bitiyordu)
				child.rotation.y = PI * 0.5
				var dugum := child.global_position + Vector3(0.17, 1.14, 0)
				var esik := Vector3(HX0 - 0.06, ROOM_Y + 0.56, WINDOW.z)
				if dugum.y > esik.y - 0.1:
					esik = dugum
				rope_mi.visible = esik.distance_to(dugum) > 0.06
				_rope_between(rope_mi, esik, dugum)
				_rope_between(rope_mi.get_meta("ust"), Vector3(HX0 + 0.55, ROOM_Y + 1.15, WINDOW.z), esik)
				if lower >= 1.0:
					_ip_kaldir(rope_mi)
					rope_mi = null
					balance.visible = false
					# Kadri uzanıp çocuğu ipten alır, yanına indirir (çocuk Kadri'nin yanına ışınlanıyordu)
					Stage.reach(kadri, child.global_position + Vector3(0, 0.9, 0), 0.4)
					var cto := kadri.global_position + Vector3(-0.6, 0, 0.35)      # G43: cadde yanına (ev yanında bacağı moloz taşının içindeydi)
					cto.y = kadri.global_position.y
					child.set_activity("")
					if Stage.fast():
						child.global_position = cto
						child.remove_meta("no_audit")
					else:
						# İnerken havada: denetim muafiyeti yere değince kalkar (CI VISAUDIT float)
						var ctw := create_tween()
						ctw.tween_property(child, "global_position", cto, 0.5).set_trans(Tween.TRANS_SINE)
						ctw.tween_callback(func(): if is_instance_valid(child): child.remove_meta("no_audit"))
					return true
		# Köz yağmuru: odada ve kirişte, önce kızıl gölge
		# Kiriş kaldırılırken oyuncu donuk: o sırada köz düşmez (kaçamayacağı közden can gidiyordu)
		if stage in ["room", "child", "beam"]:
			ember_t -= dt
			if ember_t <= 0.0:
				ember_t = randf_range(3.0, 5.0)
				# Oyuncunun çevresine (gölgeyi görüp kaçabilir); otomatik testte bot kaçmaz, közler yanına düşer
				var off := Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
				if GameState.autotest:
					off = Vector3(1.4, 0, 0).rotated(Vector3.UP, randf() * TAU)
				_ember_drop(player.global_position + off)
	# Yarıda kalan işin izi kalmasın: pencerede asılı ip, kirişi iten azabın havada kilitli kolu
	if is_instance_valid(rope_mi):
		rope_mi.create_tween().tween_callback(_ip_kaldir.bind(rope_mi)).set_delay(0.5)      # kararınca: çocuk hâlâ ucunda asılı
	if stage == "lift" and azap.rig:
		azap.rig.lock = maxi(azap.rig.lock - 1, 0)
	return false


var _lift_req := false
var _child_taken := false
var _ev_asama := ""             # yanık evin aşaması: çocuk yalnız kiriş kalkınca kucağa alınır


func _ember_drop(at: Vector3) -> void:
	var y0 := at.y + 4.0
	# Düşeceği yerde közün kızıllığı (düz kırmızı diskti); düşen de yanan kiriş parçası (turuncu küreydi)
	var g := MeshInstance3D.new()
	g.mesh = Nature.detail_mesh("ash")
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.vertex_color_use_as_albedo = true
	gm.albedo_color = Color(1.0, 0.34, 0.08, 0.9)
	g.material_override = gm
	g.position = at + Vector3(0, 0.035, 0)
	g.scale = Vector3(1.5, 1.0, 1.5)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	var e := Node3D.new()
	e.position = Vector3(at.x, y0, at.z)
	add_child(e)
	Mutfak.kalaslar(e, [[Vector3(0.62, 0.13, 0.12), Vector3.ZERO, KOMUR, Vector3(0, 25, 18)], [Vector3(0.34, 0.08, 0.09), Vector3(0.05, 0.08, 0.06), KOMUR, Vector3(0, -40, -12)]])
	Mutfak.ates_kume(e, 0.02, 0.16, 0.42, 1.4)
	Flame.glow(e, Vector3.ZERO, 0.9, 0.7)
	var tw := e.create_tween()
	tw.tween_property(e, "position:y", at.y + 0.1, 0.9).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(e, "rotation:x", 1.9, 0.9)
	await tw.finished
	if is_instance_valid(g):
		g.queue_free()
	Vfx.dust(self, at, 0.3)
	if is_instance_valid(e):
		e.queue_free()
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 0.6 and phase == "house":
		player.hurt(15.0, at + Vector3(0, 3, 0), true)
		hud.bark("SPK_AZAP", "D31O_S_EMBER", 1.5)


# ================================================================ 2. Eyüp (31 Mayıs, rivayet)

const DIG := Vector3(6.0, 0.29, -32.0)
var _signs: Dictionary = {}           # id → [konum, doğru mu, tür]
var _found: Dictionary = {}
var _dig_req := false
var _root_missed := false
var _pit: MeshInstance3D
var _mound: Node3D
var _kazma: Node3D
var _kok_n: Node3D


## Tolga'nın kazması: sol elde (kazıda el boştu, toprak kendiliğinden açılıyordu)
func _kazma_ver() -> void:
	_kazma = Node3D.new()
	_kazma.position = Vector3(-0.24, -0.34, -0.55)
	_kazma.rotation_degrees.x = -20.0
	player.camera.add_child(_kazma)
	Props.cyl(_kazma, 0.018, 0.5, Vector3(0, 0.16, 0), Color("6a4a2a"), Vector3.ZERO, 6)
	Props.box(_kazma, Vector3(0.32, 0.04, 0.04), Vector3(0, 0.4, 0), Color("6a6e74"))
	Props.strip_outlines(_kazma)
	EsyaModel.alet(_kazma, "esya_kazma", -50.0)
	_kazma_tut()


func _kazma_tut() -> void:
	if _kazma.has_node("GModel"):
		player.sol_tut(_kazma.position, _kazma.basis.y)
	else:
		player.free_hold = _kazma.position


func _kazma_birak() -> void:
	if is_instance_valid(_kazma):
		_kazma.queue_free()
	_kazma = null
	player.free_hold = Vector3.INF


var _isaret_acik := false             # şeyh üç işareti anlatmadan incelenen yer sayılmaz
var _dervisler: Array[Person] = []
var _seyh_yolda := false


func _flat_d(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Kıyı yolundan şeyhin yanına: Nihat'ın sözü yolda sürer, derviş kıyıda karşılar, birlikte yürürler (altmış dört saniye
## yürünemeyen bir konuşma dizisiydi)
func _seyhe_yuru() -> void:
	if GameState.autotest:
		await hud.say("SPK_NIHAT", "D31O_N_03")
		dervish.global_position = SEYH_YERI + Vector3(-1.6, 0, 1.4)
		player.global_position = SEYH_YERI + Vector3(-2.0, 0.06, 3.4)
		player.face(aksem.global_position + Vector3(0, 1.5, 0))
		await hud.say("SPK_DERVISH", "D31O_DV_01")
		return
	player.frozen = false
	hud.set_objective(tr("UI_OBJ31O_DERVIS"), dervish, 1.9)
	hud.say_chain([["SPK_NIHAT", "D31O_N_03"], ["SPK_DERVISH", "D31O_DV_01"]])
	while _flat_d(player.global_position, dervish.global_position) > 4.0:
		await get_tree().process_frame
	hud.set_objective(tr("UI_OBJ31O_SEYH"), aksem, 1.9)
	# Derviş önden yürür; oyuncu geride kalırsa durup bekler
	dervish.look_target = null
	var son := SEYH_YERI + Vector3(0.1, 0, -2.2)      # şeyhin öbür yanı (geliş yolunun üstünde durup yüzüyle ekranı kapatıyordu)
	var w: Walker = null
	while _flat_d(player.global_position, aksem.global_position) > 3.6 or hud.chain_busy():
		var geride := _flat_d(player.global_position, dervish.global_position) > 7.0 \
			and _flat_d(player.global_position, son) > _flat_d(dervish.global_position, son)
		if w != null and not is_instance_valid(w):
			w = null
		if _flat_d(dervish.global_position, son) > 0.6:
			if geride and w != null:
				w.queue_free()
				w = null
				dervish.face_toward(player.global_position)
			elif not geride and w == null:
				w = Walker.go(dervish, son, 1.9)
		elif dervish.look_target == null:
			dervish.look_target = player
		await get_tree().process_frame
	hud.set_objective("")
	player.face(aksem.global_position + Vector3(0, 1.5, 0))


## İlk doğru işaret bulununca şeyh ve dervişler üç işaretin arasına, kazı yerine yürür
func _seyh_yuru() -> void:
	if _seyh_yolda:
		return
	_seyh_yolda = true
	var kisi: Array = [aksem, dervish] + _dervisler
	var yer: Array = [Vector3(-1.2, 0, 1.0), Vector3(-2.4, 0, 0.1), Vector3(-2.7, 0, 2.3), Vector3(2.9, 0, 2.5)]
	for i in kisi.size():
		var p: Person = kisi[i]
		var to: Vector3 = DIG + yer[i]
		p.look_target = null
		if Stage.fast():
			p.global_position = to
			p.face_toward(DIG)
			continue
		var w := Walker.go(p, to, 1.35 if i == 0 else 1.45)
		w.arrived.connect(func() -> void:
			if is_instance_valid(p):
				p.face_toward(DIG))


const SEYH_YERI := Vector3(2.0, 0.29, -17.5)


func _eyup_phase() -> void:
	await GameState.kurulum_perdesi_bekle(scene_file_path, "eyup", player)      # G19: siyah kararma altında perde
	phase = "eyup"
	if GameState.autotest:
		print("T12_31O asama=eyup surset_etkin_temiz=%s" % (SurSet.etkin == null))
	_olc("eyup")
	_stage = Node3D.new()
	add_child(_stage)
	_day_env(_stage, Vector3(-30, 90, 0))      # ikindi güneşi batıda, batı-kuzeybatıya iner (yerel +x batı; güneydoğuda batıyordu)
	# Tek harita: surların dışında güney kıyı; karşıda Haliç'in iç kolu ve kuzey kıyı (şehir suru yok)
	Horn.is_yeri = Color("6c7340")      # Eyüp yamacı mayıs sonu çayır (çiğnenmiş ordugâh toprağı değil)
	Horn.yamac_yumusak = 0.88
	Horn.build(_stage, 150.0, Rect2(-40, -60, 80, 60), Vector2.ZERO, 3101, true, true, true, "", "eyup")
	Horn.is_yeri = Horn.IS_YERI
	Horn.yamac_yumusak = 0.0
	World1453.build(_stage, "eyup", [Rect2(-Horn.WORLD_E, -Horn.WORLD_E, Horn.WORLD_E * 2.0, Horn.WORLD_E + 140.0)], false)
	_build_eyup()
	player.global_position = Vector3(-31.0, 0.35, -5.0)
	player.face(dervish.global_position + Vector3(0, 1.5, 0))
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.0)
	await _seyhe_yuru()
	player.frozen = true
	await hud.say("SPK_AKSEMSEDDIN", "D31O_AK_01")
	player.frozen = false
	_isaret_acik = true
	hud.say_chain([["SPK_TOLGA", "D31O_T_03"]])
	var left := SUN_TIME
	var bot_t := 0.0
	var order: Array = []
	for id: String in _signs:
		order.append(id)
	# Güneş: ikindiden gün batımına (gerçek sayaç)
	var sun_tw := create_tween()
	sun_tw.tween_property(_sun, "rotation_degrees", Vector3(-4, 60, 0), SUN_TIME / maxf(Engine.time_scale, 1.0))
	sun_tw.parallel().tween_property(_sun, "light_color", Color("ff9a50"), SUN_TIME / maxf(Engine.time_scale, 1.0))
	while signs_found < 3 and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		left -= dt
		hud.set_objective(tr("UI_OBJ31O_SIGNS") % [signs_found, ceili(left)])
		if GameState.autotest:
			bot_t += dt
			if bot_t > 1.2:
				bot_t = 0.0
				# =late: önce iki yanlış işarete bakar, son işareti güneş batarken bulur (dalgın)
				var want_wrong := _late() and wrong_signs < 2
				if _late() and signs_found >= 2 and left > 2.0:
					continue
				for id: String in order:
					var sg: Array = _signs[id]
					if _found.has(id) or bool(sg[1]) == want_wrong:
						continue
					player.global_position = (sg[0] as Vector3) + Vector3(1.2, 0.1, 1.2)
					_on_interact(id)
					break
	# Şeyh ve dervişler ilk işaretten beri üç işaretin arasına yürüyor; oyuncu da oraya kendisi gelir (yaşlı şeyh iki
	# saniyede yirmi metre kayıyordu). Güneş işaretler bulunmadan battıysa kazma verilmez, "Kaz" denmez
	var vakit := left > 0.0
	_seyh_yuru()
	if GameState.autotest:
		player.frozen = true
		await Stage.walk_player(player, DIG + Vector3(1.6, 0, 0.8), 0.0, DIG + Vector3(0, 0.3, 0), 3.0)
	else:
		hud.set_objective(tr("UI_OBJ31O_YER"), DIG + Vector3(0, 1.0, 0))
		while _flat_d(player.global_position, DIG) > 2.8 or _flat_d(aksem.global_position, DIG) > 3.0:
			await get_tree().process_frame
	hud.set_objective("")
	aksem.look_target = player
	# Kazı: üç katman, her katmanda bir kök (Space ile kes)
	_pit = Kir.cukur(_stage, DIG, 9)
	_pit.scale = Vector3(0.5, 0.12, 0.5)
	_mound = Moloz.topak(_stage, DIG + Vector3(-1.15, -0.06, -1.35), 0.62, Color("6a5034"), 5)
	_mound.scale = Vector3.ONE * 0.3
	if not vakit:
		_pit.visible = false
		_mound.visible = false
	else:
		# "Kaz, ama yavaş": kazma o anda elde, kazarken dinlenir
		if GameState.autotest:
			await hud.say("SPK_AKSEMSEDDIN", "D31O_AK_03")
		else:
			hud.say_chain([["SPK_AKSEMSEDDIN", "D31O_AK_03"]])
		_kazma_ver()
		Props.interactable(_stage, "dig", Vector3(2.0, 1.4, 2.0), DIG + Vector3(0, 0.6, 0))
	player.frozen = false
	var layer := 0
	var prog := 0.0
	var root_on := false
	var root_done := false
	while layer < 3 and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if not hud.chain_busy():      # şeyh konuşurken güneş beklerdi: şimdi söz sürerken kazılıyor, süre aynı kalsın
			left -= dt
		hud.set_objective((tr("UI_OBJ31O_DIG") % [layer + 1]) if not root_on else tr("UI_OBJ31O_ROOTS"), DIG + Vector3(0, 1.0, 0))
		var near := player.global_position.distance_to(DIG) < 2.6
		var hold := (Input.is_action_pressed("interact") and near) or GameState.autotest
		if GameState.autotest and not near:
			player.global_position = DIG + Vector3(1.3, 0.1, 1.3)
		if root_on:
			if Input.is_action_just_pressed("jump"):
				meter.press()
			while _strokes.size() > 0:
				var good: bool = _strokes.pop_front() or GameState.autotest
				if good and not (_late() and layer == 1 and not _root_missed):
					root_on = false
					root_done = true
					meter.enabled = false
					hud.set_qte("")
					Audio.sfx("chop", -4.0, 1.1)
					if is_instance_valid(_kok_n):
						Kir.kok_kes(_kok_n)
				else:
					_root_missed = true
					prog = maxf(prog - 0.3, 0.0)          # yan toprak çöker; kök yerinde
					Vfx.dust(self, DIG + Vector3(0, 0.3, 0), 0.6)
					Audio.sfx("land_thud", -8.0, 0.8)
			continue
		if hold:
			prog += dt / 7.0
			if fmod(prog * 10.0, 1.0) < dt * 1.5:
				Audio.sfx("pick_tap", -8.0, 0.8)
				Vfx.dust(self, DIG + Vector3(0, 0.3, 0), 0.25)
			var kz := smoothstep(0.0, 3.0, layer + prog)
			_pit.scale = Vector3(lerpf(0.5, 1.0, kz), lerpf(0.12, 1.0, kz), lerpf(0.5, 1.0, kz))
			_mound.scale = Vector3.ONE * lerpf(0.3, 1.25, kz)
			_kazma.rotation_degrees.x = -20.0 + 45.0 * absf(sin(prog * 10.0 * PI))      # her vuruşta iner (ses de aynı vuruşta)
			_kazma_tut()
			if prog > 0.55 and not root_on and not root_done:
				root_on = true
				_strokes.clear()
				meter.enabled = true
				hud.set_qte(tr("UI_OBJ31O_ROOTS"))
				if is_instance_valid(_kok_n):
					_kok_n.queue_free()
				_kok_n = Kir.kok(_stage, DIG + Vector3(0, -0.02, 0), [0.4, 2.1, 1.2][layer % 3])
			if prog >= 1.0:
				prog = 0.0
				layer += 1
				root_done = false
	meter.enabled = false
	hud.set_qte("")
	hud.set_objective("")
	player.frozen = true
	sun_ok = layer >= 3
	# Güneş battı: kazmayı dervişler alır; kısa kararmada kazı tamamlanır (çukur bir karede tam boya iniyordu)
	if not sun_ok:
		aksem.look_target = player
		player.face(aksem.global_position + Vector3(0, 1.5, 0))
		await hud.say("SPK_AKSEMSEDDIN", "D31O_AK_SUNSET")
		await hud.fade_to(1.0, 0.6)
		for i in (0 if GameState.autotest else 4):
			Audio.sfx("pick_tap", -8.0, 0.75 + 0.05 * (i % 2))
			await get_tree().create_timer(0.4, false).timeout
		_pit.visible = true
		_mound.visible = true
		_mound.scale = Vector3.ONE * 1.25
		player.global_position = DIG + Vector3(1.6, 0.05, 0.8)
	# Levha: üstündeki toprak silinir, yazı belirir
	_kazma_birak()
	hud.set_prompt("")
	if is_instance_valid(_kok_n):
		_kok_n.queue_free()
	_pit.scale = Vector3.ONE
	var yon := player.global_position - DIG
	var levha: Node3D = Kir.kitabe(_stage, DIG + Vector3(0, -0.10, 0), atan2(yon.x, yon.z))
	var ort: Node3D = Moloz.topak(_stage, DIG + Vector3(0, 0.02, 0), 0.6, Color("4a3826"), 11)
	var stw := ort.create_tween()
	stw.tween_property(ort, "scale", Vector3(1.5, 0.05, 1.5), 1.4).set_trans(Tween.TRANS_SINE)
	stw.parallel().tween_property(levha, "position:y", DIG.y - 0.02, 1.4)
	stw.tween_callback(ort.hide)
	Vfx.dust(self, DIG + Vector3(0, 0.2, 0), 0.5)
	player.face(DIG + Vector3(0, 0.2, 0))
	if sun_ok:
		await hud.say("SPK_TOLGA", "D31O_T_STONE")
		player.frozen = false      # taşın çevresinde dolanırken
		await hud.say_chain([["SPK_AKSEMSEDDIN", "D31O_AK_04"]])
	else:
		await hud.fade_to(0.0, 0.6)
		await get_tree().create_timer(1.2, false).timeout
	dervish.set_activity("sit_ground")
	player.frozen = false
	await hud.say_chain([["SPK_NIHAT", "D31O_N_04"]])
	player.frozen = true
	await hud.fade_to(1.0, 0.8)
	sun_tw.kill()
	await _clear_stage()


## Gün ışığı: Night.environment'ı alır, gündüz renklerine çevirir. sun_rot: güneşin başlangıç açısı.
func _day_env(parent: Node3D, sun_rot: Vector3) -> void:
	_sun = Night.environment(parent, 0.0)
	_sun.rotation_degrees = sun_rot
	_sun.light_color = Color("fff0d8")
	_sun.light_energy = 1.2
	for c in parent.get_children():
		if c is WorldEnvironment:
			_env = c
		elif c is SkyBody:
			(c as SkyBody).gunduz_cevir = true      # gündüz göğünde lekeli ay asılı kalmasın: güneş diski
	if _env:
		var e := _env.environment
		var sm := e.sky.sky_material as ProceduralSkyMaterial
		if sm:
			sm.sky_top_color = Color("4a86c8")
			sm.sky_horizon_color = Color("e8d0b0")
			sm.ground_horizon_color = Color("a89878")
		e.ambient_light_color = Color("c8ccd4")
		e.ambient_light_energy = 0.8
		e.tonemap_exposure = 0.92      # gündüz bölümlerinin pozlaması (gece ortamınınki 1.1)
		e.fog_density = 0.002


## Eyüp yamacı: çınarlar (biri yıldırımla yarık), pınarlar (biri taştan su akıtır), eski taşlar (biri el izli);
## mezar taşları, devrik sütun; Akşemseddin (bastonlu), iki derviş.
func _build_eyup() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3105
	# Doğru işaretler kazı yerinin çevresinde; yanlışlar yamaca dağılır
	var specs := [
		["tree_1", DIG + Vector3(-5.0, 0, -4.0), true, "tree"], ["tree_2", Vector3(-22.0, 0.29, -18.0), false, "tree"], ["tree_3", Vector3(24.0, 0.29, -44.0), false, "tree"],
		["spring_1", DIG + Vector3(5.0, 0, -3.0), true, "spring"], ["spring_2", Vector3(-14.0, 0.29, -46.0), false, "spring"], ["spring_3", Vector3(28.0, 0.29, -14.0), false, "spring"],
		["stone_1", DIG + Vector3(0.0, 0, 5.0), true, "stone"], ["stone_2", Vector3(-28.0, 0.29, -34.0), false, "stone"], ["stone_3", Vector3(16.0, 0.29, -54.0), false, "stone"],
	]
	for sp: Array in specs:
		var at: Vector3 = sp[1]
		var right: bool = sp[2]
		match String(sp[3]):
			"tree":
				_plane_tree(at, right, rng)
			"spring":
				Kir.pinar(_stage, at, _yuz(at), right, 41 + _signs.size() * 7)
			"stone":
				Kir.isaret_tasi(_stage, at, _yuz(at), right, 23 + _signs.size() * 5)
		_signs[sp[0]] = [at, right, sp[3]]
		Props.interactable(_stage, sp[0], Vector3(2.2, 2.4, 2.2), at + Vector3(0, 1.0, 0))
	# Sur dışındaki eski Bizans mezarlığı: dört öbek, aşınmış yosunlu taşlar (rastgele serpilmiş kutulardı)
	var mezar: Array = []
	for ob: Array in [[Vector2(-15.5, -30.0), 6, 18.0], [Vector2(17.5, -27.0), 5, -24.0], [Vector2(-6.0, -53.0), 5, 8.0], [Vector2(29.0, -33.0), 4, -40.0], [Vector2(-31.0, -12.0), 4, 30.0]]:
		for i in int(ob[1]):
			var c: Vector2 = ob[0]
			mezar.append([Vector3(c.x + (i % 3) * 1.9 - 1.9 + rng.randf_range(-0.35, 0.35), 0.29, c.y + (i / 3) * 2.4 + rng.randf_range(-0.4, 0.4)), float(ob[2]) + rng.randf_range(-9.0, 9.0),
				rng.randf_range(0.62, 1.12), [0, 1, 0, 2, 3, 0][(i + mezar.size()) % 6]])
	Kir.mezarlar(_stage, mezar, 3110)
	# Kosmidion manastırının kalıntısı (Eyüp'teki Aya Kosmas ve Damianos; 15. yüzyılda yıkık)
	if GModel.koy(_stage, "harabe_sutun", Vector3(-10.5, 0.29, -27.0), 62.0, {"uyum": "olcek", "olcek": 8.2}) != null:
		Mutfak.kati(_stage, Vector3(4.2, 3.0, 7.6), Vector3(-10.5, 1.79, -27.0), 62.0)
	GModel.koy(_stage, "harabe_kemer", Vector3(21.5, 0.29, -57.5), 74.0, {"uyum": "olcek", "olcek": 6.4})
	# Mayıs sonu çayırı: ot, papatya, gelincik; işaretlerin ve kazı yerinin önü açık
	var bos := func(x: float, z: float) -> bool:
		if Vector2(x - DIG.x, z - DIG.z).length() < 2.6 or Vector2(x - SEYH_YERI.x, z - SEYH_YERI.z).length() < 2.8:
			return false
		for sg: Array in _signs.values():
			if Vector2(x - (sg[0] as Vector3).x, z - (sg[0] as Vector3).z).length() < 1.7:
				return false
		return true
	Kir.ortu(_stage, Rect2(-38.0, -59.0, 76.0, 56.0), 0.29, 3111, bos, 2.4)
	Nature.ground_detail(_stage, Rect2(-38.0, -59.0, 76.0, 56.0), "grass", 0.9, 3112, func(_x: float, _z: float) -> float: return 0.29, bos)
	aksem = Person.new({"coat": Color("e8e0d0"), "pants": Color("d8d0c0"), "robe": Color("6a7a5a"), "hat": "turban", "beard": true, "hair": Color("e0e0d8"),
		"skin": Color("d8b090")})
	aksem.set_meta("spk", "SPK_AKSEMSEDDIN")
	_stage.add_child(aksem)
	aksem.position = SEYH_YERI
	aksem.rotation.y = -0.9
	aksem.look_target = player
	aksem.equip("staff")
	dervish = Person.new({"coat": Color("6a5a48"), "pants": Color("4a4038"), "robe": Color("6a5a48"), "hat": "turban", "beard": true, "skin": Color("c89070")})
	dervish.set_meta("spk", "SPK_DERVISH")
	_stage.add_child(dervish)
	dervish.position = Vector3(-14.0, 0.29, -8.5)      # kıyıda kâtibi karşılar
	dervish.look_target = player
	_dervisler.clear()
	for k in 2:
		var dv := Person.new({"coat": Color("7a6a50"), "pants": Color("4a4038"), "robe": Color("7a6a50"), "hat": "turban", "beard": k == 0, "skin": Color("d8b090")})
		dv.set_meta("gderi_tip", "osm_dervis")      # G25b: kadro modeli tipi
		dv.set_meta("no_talk", true)
		_stage.add_child(dv)
		# Başta şeyhin yanında: kazı yerinin iki yanında dikilip aranan yeri baştan ele veriyorlardı
		dv.position = SEYH_YERI + Vector3(1.3 + k * 0.7, 0, -0.5 + k * 1.3)
		dv.face_toward(_stage.to_global(SEYH_YERI + Vector3(-3.0, 0, 2.0)))
		_dervisler.append(dv)


func _plane_tree(at: Vector3, split: bool, rng: RandomNumberGenerator) -> void:
	# BİTKİ (4. tur): ortak kit çınarı; gövde katı, taç çarpışmasız
	if split:
		Kir.yarik_cinar(_stage, at, 17)
	else:
		BitkiKit.govde(_stage, at, 0.5, 5.0)
		BitkiKit.ornek(_stage, "cinar", at, 9.5, 0, rng.randf() * TAU)


## İşaretin yüzü oyuncunun geldiği kıyı yoluna (0, -14) döner
func _yuz(at: Vector3) -> float:
	return atan2(0.0 - at.x, -14.0 - at.z)


## Cephe iskelesi: yontma dikmeler (dipleri taşta), çapraz bağlar, kirişler, aralıklı döşeme kalasları, düğümlerde kendir sargı
## (dört ince silindirin üstünde tek parça düz levhaydı). Yürünen yüz ve gövde aynı: y 5,3
func _iskele(sx: float, fz: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3131
	var dk: Array = []
	var sr: Array = []
	for dx: float in [-1.6, 1.6]:
		for dz: float in [0.2, 1.8]:
			dk.append([Vector3(sx + dx, -0.1, fz + dz), Vector3(sx + dx + r.randf_range(-0.04, 0.04), 5.75 + r.randf() * 0.25, fz + dz), 0.085])
			sr.append(Vector3(sx + dx, 5.02, fz + dz))
		dk.append([Vector3(sx + dx, 5.02, fz - 0.05), Vector3(sx + dx, 5.02, fz + 2.15), 0.065])
		dk.append([Vector3(sx + dx, 2.55, fz + 0.05), Vector3(sx + dx, 2.55, fz + 2.05), 0.05])
		dk.append([Vector3(sx + dx, 0.45, fz + 1.85), Vector3(sx + dx, 4.7, fz + 0.22), 0.045])
	for dz: float in [0.2, 1.8]:
		dk.append([Vector3(sx - 1.95, 4.93, fz + dz + 0.1), Vector3(sx + 1.95, 4.93, fz + dz + 0.1), 0.06])
	dk.append([Vector3(sx - 1.7, 0.5, fz + 0.12), Vector3(sx + 1.7, 4.6, fz + 0.12), 0.045])
	dk.append([Vector3(sx - 1.75, 2.62, fz + 0.28), Vector3(sx + 1.75, 2.62, fz + 0.28), 0.05])
	Mutfak.direkler(_stage, dk, Color("7a5c3e"), 31)
	var kl: Array = []
	for k in 8:
		kl.append([Vector3(3.72 + r.randf_range(-0.1, 0.16), 0.065, 0.225), Vector3(sx + r.randf_range(-0.05, 0.05), 5.265, fz + 0.13 + k * 0.248), Color("8f6d49").darkened(r.randf() * 0.25), Vector3(0, r.randf_range(-0.8, 0.8), 0)])
	Mutfak.kalaslar(_stage, kl)
	_sargi(sr, 0.1)


## Düğüm yerlerinde kendir sargı: üç sarım halka (tek çoklu ağ)
func _sargi(yer: Array, r: float) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r - 0.012
	t.outer_radius = r + 0.022
	t.rings = 18
	t.ring_segments = 6
	var xf: Array = []
	var c: Array = []
	for p: Vector3 in yer:
		for k in 4:
			xf.append(Transform3D(Basis.from_euler(Vector3(0.12 * sin(k * 2.0), k, 0.1 * cos(k * 3.0))), p + Vector3(0, -0.06 + k * 0.036, 0)))
			c.append(Color("b0946a").darkened(0.08 * (k % 2)))
	Scenery.scatter(_stage, t, xf, c, Dressing._material())


## Şerefe: çatının kenarından taşan kalas döşeme, altında kirişler, önünde korkuluk (üç dikme bağ noktaları); gövde aynı
func _serefe(pc: Vector3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3132
	var kl: Array = []
	for k in 13:
		kl.append([Vector3(0.222, 0.06, 2.6 + r.randf_range(-0.03, 0.12)), pc + Vector3(-1.39 + k * 0.232, -0.032, 0.6), Color("93704a").darkened(r.randf() * 0.25)])
	for k in 4:
		kl.append([Vector3(3.1, 0.13, 0.12), pc + Vector3(0, -0.125, -0.5 + k * 0.72), Color("6e5033")])
	kl.append([Vector3(3.2, 0.09, 0.1), pc + Vector3(0, 1.2, 1.75), Color("7a5a3a")])
	kl.append([Vector3(3.1, 0.07, 0.08), pc + Vector3(0, 0.62, 1.75), Color("7a5a3a").darkened(0.1)])
	Mutfak.kalaslar(_stage, kl)
	var dk: Array = []
	for k in 3:
		dk.append([pc + Vector3(-1.2 + k * 1.2, -0.05, 1.75), pc + Vector3(-1.2 + k * 1.2, 1.36, 1.75), 0.062])
	for sx: float in [-1.0, 1.0]:      # dışa taşan ucu çatı kenarına payandalı
		dk.append([pc + Vector3(sx * 1.25, -0.2, 1.7), pc + Vector3(sx * 1.25, -1.5, 0.45), 0.055])
		dk.append([pc + Vector3(sx * 1.42, 0.0, 1.75), pc + Vector3(sx * 1.42, 1.25, 1.75), 0.05])
	Mutfak.direkler(_stage, dk, Color("7a5c3e"), 32)


# ================================================================ 3. şerefe iskelesi (1 Haziran sabahı)

var bcity: ByzCity
var _coil: Node3D
var _lash_points: Array = []
var _platform_y := 0.0


func _aya() -> Vector3:
	return ByzCity.AYA


func _scaffold_phase() -> void:
	await GameState.kurulum_perdesi_bekle(scene_file_path, "aya", player)      # G19: siyah kararma altında perde
	phase = "scaff"
	if GameState.autotest:
		print("T12_31O asama=aya surset_etkin_temiz=%s" % (SurSet.etkin == null))
	_olc("aya")
	_stage = Node3D.new()
	add_child(_stage)
	bcity = ByzCity.new()
	bcity.part = "aya"            # tek harita: Ayasofya'nın gerçek yeri (iç mekân _ready'de kurulur)
	_stage.add_child(bcity)
	var a := _aya()
	# Narteksin dış yüzü (yerel z 21.4): iki kat iskele, merdivenler; ana duvar (z 17) tırmanılır; çatıda şerefe tahtası
	var fz := a.z + 21.4
	var sx := a.x + 12.5
	Props.solid(_stage, Vector3(3.6, 0.2, 2.0), Vector3(sx, 5.2, fz + 1.0), Color.WHITE).get_child(0).visible = false
	_iskele(sx, fz)
	var l1 := Ladder.new(5.6, 12.0, Color("6a4a2c"))
	l1.position = Vector3(sx - 0.8, 0.0, fz + 2.0 + 5.6 * sin(deg_to_rad(12.0)) + 0.1)
	l1.inilir = true
	_stage.add_child(l1)
	var l2 := Ladder.new(5.6, 10.0, Color("6a4a2c"))
	l2.inilir = true
	l2.position = Vector3(sx + 0.8, 5.3, fz + 5.6 * sin(deg_to_rad(10.0)) + 0.12)
	_stage.add_child(l2)
	# Şerefe tahtası: ana çatının kenarında (y 16.45), dışa taşan 2x3 m platform, üç bağ noktası (dikme + kiriş)
	_platform_y = 16.55
	var pc := Vector3(sx, _platform_y, a.z + 15.4)
	Props.solid(_stage, Vector3(3.0, 0.16, 2.6), pc + Vector3(0, -0.08, 0.6), Color.WHITE).get_child(0).visible = false
	_serefe(pc)
	for k in 3:
		var lp := pc + Vector3(-1.2 + k * 1.2, 0, 1.75)
		_lash_points.append(lp)
		Props.interactable(_stage, "lash_%d" % k, Vector3(0.9, 1.4, 0.9), lp + Vector3(0, 0.7, 0))
	# İp kangalı (iskelenin dibinde), marangoz platformda çekiç vuruyor
	_coil = Node3D.new()
	_stage.add_child(_coil)
	_coil.position = Vector3(sx - 2.6, 0.2, fz + 3.2)
	for k in 4:
		Props.ring(_coil, 0.18, 0.24, Vector3(0, k * 0.06, 0), Color("b89a6a"))
	EsyaModel.k38(_coil, "esya_halat", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 1)})      # G38: kendir kangal
	Props.interactable(_coil, "coil", Vector3(1.0, 1.0, 1.0), Vector3(0, 0.3, 0))
	carpenter = Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": true, "skin": Color("c89070")})
	carpenter.set_meta("gderi_tip", "osm_isci")      # dülger yeniçeri börkü giymez
	carpenter.set_meta("spk", "SPK_SOLDIER")
	_stage.add_child(carpenter)
	carpenter.position = Vector3(sx - 2.0, 0.0, fz + 3.0)
	carpenter.look_target = player
	# Avluda bekleyen cemaat
	var items: Array = []
	# ASCI 44: cemaat dört sıra ızgarada, hepsi aynı duruşta dikiliyordu: konuşan, oturan, kubbeyi gösteren kümeler
	var yz := RandomNumberGenerator.new()
	yz.seed = 3110
	for i in (0 if Scenery.HALK0 else 14):
		var kp := Vector3(a.x - 9.2 + (i % 5) * 4.6 + (1.6 if i / 5 == 1 else 0.0) + yz.randf_range(-0.6, 0.6), 0, fz + 9.4 + (i / 5) * 2.2 + yz.randf_range(-0.25, 0.25))
		items.append_array(Scenery._halk_kumesi(kp, 3 if i < 12 else 2, func(_x: float, _z: float) -> float: return 0.0, 3110 + i, PI))
	for i in (40 if Scenery.HALK0 else 0):
		items.append([Transform3D(Basis(Vector3.UP, PI + randf_range(-0.4, 0.4)), Vector3(a.x - 10.0 + (i % 10) * 2.2, 0, fz + 9.0 + (i / 10) * 1.6)),
			{"side": "C" if i % 3 == 0 else "O", "coat": [Color("6a5040"), Color("2e4a7a"), Color("e8e0d0"), Color("7a2a24")][i % 4], "hat": "turban" if i % 2 == 0 else "bork", "arm": ""}])
	Crowd.idle_vary(Crowd.place(_stage, items), {"max_mm": 3, "turn": 0.25})
	Crowd.yumusak(_stage, items)
	player.global_position = Vector3(sx - 1.0, 0.05, fz + 15.0) if not GameState.autotest else Vector3(sx - 4.0, 0.05, fz + 6.0)
	player.face(carpenter.global_position + Vector3(0, 1.5, 0))
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.0)
	# Avludan marangoza yürünür, Nihat'ın sözü yolda sürer
	player.frozen = false
	hud.set_objective(tr("UI_OBJ31O_USTA"), carpenter, 1.9)
	hud.say_chain([["SPK_NIHAT", "D31O_N_05"]])
	while (not GameState.autotest and _flat_d(player.global_position, carpenter.global_position) > 3.4) or hud.chain_busy():
		await get_tree().process_frame
	hud.set_objective("")
	player.frozen = true
	await hud.say("SPK_SOLDIER", "D31O_CARP_01")
	if GameState.autotest:
		await hud.say("SPK_TOLGA", "D31O_T_04")
	else:
		hud.say_chain([["SPK_TOLGA", "D31O_T_04"]])
	player.enable_climb([Rect2(a.x - 17.0, a.z + 13.0, 34.0, 12.0)])
	player.frozen = false
	var left := SCAFF_TIME
	var have_coil := false
	var stage := "coil"
	var wrap := 0
	var gust_t := 8.0
	var gust := 0.0
	var bal := 0.0
	var bot_t := 0.0
	var usta_yukarida := false
	while lashes < 3 and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		left -= dt
		var p := player.global_position
		# Oyuncu narteks çatısına çıkınca (yer görünmez) marangoz ana çatıda, şerefenin yanında çalışır: düğümlere oradan
		# seslenir (on altı metre aşağıdan "Sıkı" diyordu)
		if not usta_yukarida and p.y > 10.2 and p.z < fz:
			usta_yukarida = true
			carpenter.look_target = null
			carpenter.global_position = pc + Vector3(-2.3, -0.1, -0.7)
			carpenter.face_toward(pc + Vector3(-1.2, 0, 0.4))
			carpenter.set_activity("hammer")
			carpenter.give_tool("hammer")
		match stage:
			"coil":
				hud.set_objective(tr("UI_OBJ31O_SCAFF") % ceili(left), _coil.global_position + Vector3(0, 0.8, 0))
				if _coil_taken or GameState.autotest:
					have_coil = true
					for c in _coil.get_children():      # etkileşim kutusu kamerayla gelmez (bakış ışınını kesiyordu)
						if c.has_meta("interact_id"):
							c.queue_free()
					_coil.reparent(player.camera, false)      # dünyadaki yönü korunmaz: yere bakarken alınan kangal elde yan yatıyordu
					_coil.position = Vector3(-0.3, -0.58, -0.62)     # sol elde (kameranın arkasında asılıydı)
					player.free_hold = Vector3(-0.3, -0.46, -0.58)
					stage = "climb"
			"climb":
				hud.set_objective(tr("UI_OBJ31O_SCAFF") % ceili(left), pc + Vector3(0, 1.4, 0.6))
				if p.y > _platform_y - 0.3 and Vector2(p.x - pc.x, p.z - (pc.z + 0.6)).length() < 2.2:
					stage = "lash"
					hud.bark("SPK_TOLGA", "D31O_T_TOP", 4.0)
				if GameState.autotest:
					bot_t += dt
					# Basamak basamak: merdiven 1, iskele, merdiven 2, narteks çatısı, ana çatı (her durak 1 sn)
					var stops := [Vector3(sx - 0.8, 2.0, fz + 2.6), Vector3(sx, 5.35, fz + 1.0), Vector3(sx + 0.8, 8.0, fz + 1.4),
						Vector3(sx, 10.8, fz - 2.0), pc + Vector3(0, 0.1, 0.4)]
					var k := mini(int(bot_t / 1.0), stops.size() - 1)
					player.global_position = stops[k]
			"lash":
				# Şerefeden inen oyuncu dengede değil (narteks çatısında yürürken "düşüp" can kaybediyordu)
				if not GameState.autotest and (p.y < _platform_y - 1.0 or Vector2(p.x - pc.x, p.z - (pc.z + 0.6)).length() > 3.2):
					stage = "climb"
					bal = 0.0
					balance.visible = false
					player.camera.rotation.z = 0.0
					meter.enabled = false
					hud.set_qte("")
					continue
				var i := lashes
				var lp: Vector3 = _lash_points[i]
				hud.set_objective(tr("UI_OBJ31O_LASH") % lashes, lp + Vector3(0, 1.0, 0))
				# Esinti: platformda denge
				gust_t -= dt
				if gust_t <= 0.0:
					gust_t = randf_range(7.0, 9.0)
					gust = 1.0
					hud.bark("SPK_SOLDIER", "D31O_CARP_GUST", 2.0)
					Audio.sfx("cloth", -2.0, 0.7)
				gust = maxf(0.0, gust - dt * 0.4)
				var crouch := Input.is_action_pressed("dive") or (GameState.autotest and gust > 0.0)
				var input := Input.get_axis("move_left", "move_right")
				if GameState.autotest:
					input = -signf(bal) * 0.9 if absf(bal) > 0.1 else 0.0
				# A/D yalnız esinti sürerken dengedir; esinti yokken yürüme tuşudur (yan adım atan düşüyordu)
				var esinti := gust > 0.05
				bal += (gust * sin(left * 3.0) * (0.4 if crouch else 1.2) + (input * 1.4 if esinti else 0.0)) * dt
				bal = move_toward(bal, 0.0, dt * (0.1 if esinti else 1.6))
				balance.visible = gust > 0.05 or absf(bal) > 0.15
				balance.label_text = tr("UI_OBJ31O_WIND")
				balance.value = bal
				player.camera.rotation.z = -bal * 0.1
				if absf(bal) >= 1.0:
					# Düşüş: narteks çatısına, −25 can; oradan yeniden tırman
					bal = 0.0
					balance.visible = false
					player.camera.rotation.z = 0.0
					player.global_position = Vector3(sx, 10.8, fz - 2.0)
					player.hurt(25.0, Vector3.INF, true)
					Audio.sfx("land_thud", -2.0, 0.8)
					stage = "climb"
					bot_t = 3.0
					continue
				if crouch:
					continue
				var near := p.distance_to(lp) < 1.8
				if GameState.autotest and not near:
					player.global_position = lp + Vector3(0, 0.1, -0.9)
					near = true
				var hold := (Input.is_action_pressed("interact") and near) or GameState.autotest
				if hold and not meter.enabled:
					wrap_t += dt
					if wrap_t > 0.7:
						wrap_t = 0.0
						wrap += 1
						_wrap_ring(lp, wrap)
						Audio.sfx("cloth", -8.0, 1.2)
						if wrap >= 3:
							_strokes.clear()
							meter.enabled = true
							hud.set_qte(tr("UI_OBJ31O_LASH") % lashes)
				if meter.enabled:
					if Input.is_action_just_pressed("jump"):
						meter.press()
					while _strokes.size() > 0:
						var good: bool = _strokes.pop_front() or GameState.autotest
						meter.enabled = false
						hud.set_qte("")
						if good and not (_late() and lashes == 1 and lash_misses == 0):
							lashes += 1
							Audio.sfx("cloth", -6.0, 0.85)      # düğüm sıkılır
							hud.bark("SPK_SOLDIER", "D31O_CARP_KNOT_OK", 2.0)
							Props.ball(_stage, 0.08, lp + Vector3(0, 0.9, 0.05), Color("b89a6a"), Vector3.ONE, 6)
						else:
							lash_misses += 1
							Audio.sfx("cloth", -8.0, 1.45)      # halat kayar
							hud.bark("SPK_SOLDIER", "D31O_CARP_KNOT_BAD", 2.0)
							for r in _rings:
								if is_instance_valid(r):
									r.queue_free()
							_rings.clear()
						wrap = 0
						break
	balance.visible = false
	meter.enabled = false
	hud.set_qte("")
	hud.set_objective("")
	player.camera.rotation.z = 0.0
	player.disable_climb()
	player.frozen = true
	scaff_ok = lashes >= 3
	if is_instance_valid(_coil):
		_coil.queue_free()
	player.free_hold = Vector3.INF
	if not scaff_ok:
		await hud.say("SPK_SOLDIER", "D31O_CARP_LATE")
	await hud.fade_to(1.0, 0.6)


var _coil_taken := false
var wrap_t := 0.0
var _rings: Array = []


func _wrap_ring(lp: Vector3, n: int) -> void:
	var r := Props.ring(_stage, 0.07, 0.1, lp + Vector3(0, 0.55 + n * 0.12, 0), Color("b89a6a"))
	_rings.append(r)


# ================================================================ 4. hasır ve saf (1 Haziran öğle)

var _mat_slots: Array = []         # [konum, Node3D (hayalet), serildi mi]
var _carry_mat: Node3D
var _active_mat: Node3D
var _active_slot := -1
var _mat_yaw := 0.0
var _rows: Array = []
var _walkers_n := 0


func _mats_phase() -> void:
	phase = "mats"
	var a := _aya()
	var q := deg_to_rad(QIBLA_DEG)
	# Kıble ipi: iki çivi arasında kırmızı ip, nef eksenine 30° sağa
	var rope_c := a + Vector3(0, 0.04, -2.0)
	var rope := Props.cyl(_stage, 0.012, 14.0, rope_c + Vector3(0, 0.10, 0), Color("c8262f"), Vector3(90, -QIBLA_DEG, 0), 6)      # iki çivi arasında gergin ip
	rope.material_override = Props.mat(Color("c8262f"), 0.4, false, "", false)
	for sgn: float in [-1.0, 1.0]:
		Props.cyl(_stage, 0.03, 0.2, rope_c + Vector3(sin(-q) * 7.0 * sgn, 0.06, cos(q) * 7.0 * sgn), Color("6a6a6a"), Vector3.ZERO, 6)
	# Hasır yerleri: ipe dik sıralar (iki sıra x dört), hayalet dikdörtgen
	var across := Vector3(cos(q), 0, sin(q))          # ipe dik (saf yönü)
	var along := Vector3(-sin(q), 0, cos(q))
	for i in MATS:
		var row := i / 4
		var col := i % 4
		var c := rope_c + across * (-4.5 + col * 3.0) + along * (2.0 - row * 2.2)
		var ghost := Props.box(_stage, Vector3(2.6, 0.02, 1.2), c + Vector3(0, 0.02, 0), Color(1, 1, 1, 0.25), Vector3(0, -QIBLA_DEG, 0))
		ghost.material_override = Props.mat(Color(1, 1, 1, 0.22), 0.2, true, "", false)
		_mat_slots.append([c, ghost, false])
		Props.interactable(_stage, "slot_%d" % i, Vector3(2.4, 1.0, 1.6), c + Vector3(0, 0.4, 0))
	# Narteks'te rulolar
	var pile := a + Vector3(4.0, 0.0, 19.2)
	_rulolar.clear()
	for k in MATS:
		if Ayasofya.Model.acik():
			# Alt sıra dört, üstte üç, en üstte bir: alttakilerin arasına oturur; alınan rulo yığından eksilir
			var kat := 0 if k < 4 else (1 if k < 7 else 2)
			var ru: MeshInstance3D = Hasir.rulo(1.2, 0.17, k + 1)
			_stage.add_child(ru)
			var sira: float = float(k) if kat == 0 else (k - 4 + 0.5 if kat == 1 else 1.5)
			ru.position = pile + Vector3(sin(k * 2.4) * 0.05, 0.165 + kat * 0.295, -0.51 + sira * 0.345)
			ru.rotation = Vector3(k * 1.1, sin(k * 1.9) * 0.05, 0)
			_rulolar.append(ru)
		else:
			Props.cyl(_stage, 0.18, 1.2, pile + Vector3(0, 0.2 + (k / 4) * 0.36, -0.6 + (k % 4) * 0.4), Color("b8a060"), Vector3(0, 0, 90), 8)
	Props.interactable(_stage, "mats", Vector3(1.6, 1.4, 2.0), pile + Vector3(0, 0.6, 0))
	dervish = Person.new({"coat": Color("6a5a48"), "pants": Color("4a4038"), "robe": Color("6a5a48"), "hat": "turban", "beard": true, "skin": Color("c89070")})
	dervish.set_meta("spk", "SPK_DERVISH")
	_stage.add_child(dervish)
	dervish.position = rope_c + Vector3(-2.0, 0, 4.0)
	dervish.look_target = player
	player.global_position = a + Vector3(2.0, 0.05, 13.0)
	player.face(rope_c + Vector3(0, 1.0, 0))
	# Derviş karanlıkta Tolga'nın 2 m yanına gelmiş: 11.7 m öteden konuşuyordu (sahneleme raporu SAYDIST)
	var dv := dervish.global_position - player.global_position
	dv.y = 0.0
	if dv.length() > 2.5:
		dervish.global_position = player.global_position + dv.normalized() * 2.0 - Vector3(0, 0.05, 0)
	dervish.face_toward(player.global_position)
	await hud.fade_to(0.0, 0.8)
	Audio.ambience("amb_church")
	# Yangından çıkan azap da cemaatte, kapının yanında (kareden sonra yoktan beliriyordu); Tolga'ya orada yer ayırır
	var az := Person.new({"coat": Color("8a3a2e"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("c89070")})
	az.set_meta("spk", "SPK_AZAP")
	_stage.add_child(az)
	az.global_position = a + Vector3(3.4, 0.0, 14.2)
	az.face_toward(rope_c)
	if GameState.autotest:
		await hud.say("SPK_DERVISH", "D31O_DV_02")
		await hud.say("SPK_TOLGA", "D31O_T_05")
	else:
		hud.say_chain([["SPK_DERVISH", "D31O_DV_02"], ["SPK_TOLGA", "D31O_T_05"]])      # hasırı taşırken dinlenir
	player.frozen = false
	var left := MAT_TIME
	var sag_t := 0.0
	var bot_t := 0.0
	var walkers_t := 2.0
	var _mat_qte := false
	while mats_done < MATS and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if not hud.chain_busy() or mats_done > 0:      # dervişin sözü sürerken süre işlemez (eskiden söz bitince başlıyordu)
			left -= dt
		hud.set_objective(tr("UI_OBJ31O_MAT") % [mats_done, MATS] + ("\n" + tr("UI_OBJ31O_TURN") if _active_mat else ""),
			(_mat_slots[_next_slot()][0] as Vector3) + Vector3(0, 1.0, 0) if _carry_mat else pile + Vector3(0, 1.2, 0))
		# İçeri akan cemaat (yolu keser)
		walkers_t -= dt
		if walkers_t <= 0.0 and _walkers_n < 14:
			_walkers_n += 1
			walkers_t = 3.0
			_walker(a)
		if _active_mat:
			# Döndür: A/D; ipe paralel (±4°) olunca ip yeşil
			var input := Input.get_axis("move_left", "move_right")
			_mat_yaw = clampf(_mat_yaw - input * 30.0 * dt, -40.0, 40.0)      # D sağa çevirir (yukarıdan saat yönü)
			# "Biraz daha sağa": yalnız çevirirken ve gerçekten sağa dönmesi gerekiyorsa
			sag_t = sag_t + dt if _mat_yaw > 4.0 else 0.0
			if sag_t > 2.0:
				sag_t = -8.0
				hud.bark("SPK_DERVISH", "D31O_DV_TURN", 2.6)
			if GameState.autotest:
				_mat_yaw = move_toward(_mat_yaw, 10.0 if _late() else 0.0, 30.0 * dt)      # yavaş karede de aşmaz
			_active_mat.rotation.y = deg_to_rad(-QIBLA_DEG + _mat_yaw)
			var ok := absf(_mat_yaw) <= 4.0
			rope.material_override = Props.mat(Color("3ac85a") if ok else Color("c8262f"), 0.5, false, "", false)
			if GameState.autotest and absf(_mat_yaw - (10.0 if _late() else 0.0)) < 1.0:
				_fix_mat()
			# Hasır serilince oyuncu donuk: donuk oyuncunun E'si etkileşime gitmez (Player._unhandled_input), tuş burada
			# okunur. Eskiden hasır gerçek oyuncuda hiç sabitlenemiyor, aşama 150 sn'de 0 hasırla bitiyordu (test botu
			# _fix_mat'i doğrudan çağırdığı için görünmüyordu).
			elif _active_mat and player.e_taze():      # hasırı seren basış aynı karede sabitlemesin (A/D ile çevirme hiç yaşanmıyordu)
				_fix_mat()
			_mat_qte = _active_mat != null
			hud.set_qte(GameState.tr_pad("UI_PROMPT31O_FIX") if _mat_qte else "")
			continue
		if _mat_qte:
			_mat_qte = false
			hud.set_qte("")
		if GameState.autotest and not (_late() and mats_done >= 5):
			bot_t += dt
			if bot_t > 0.8:
				bot_t = 0.0
				if not _carry_mat:
					player.global_position = pile + Vector3(-1.4, 0.05, 0)
					_on_interact("mats")
				else:
					var sl := _next_slot()
					player.global_position = (_mat_slots[sl][0] as Vector3) + Vector3(0, 0.05, 1.6)
					_on_interact("slot_%d" % sl)
	hud.set_objective("")
	hud.set_qte("")
	# Hasır işi bitti: yığından yeni hasır alınmaz, boş yere serilmez (kare aşamasında alınan hasır namazda elde kalıyordu)
	phase = "photo"
	for b in _stage.get_children():
		if b.is_in_group("interact_govde") and (String(b.get_meta("interact_id", "")) == "mats" or String(b.get_meta("interact_id", "")).begins_with("slot_")):
			b.queue_free()
	hud.set_prompt("")
	_active_mat = null
	_active_slot = -1
	mats_ok = mats_done >= MATS
	if is_instance_valid(_carry_mat):
		_carry_mat.queue_free()
	player.free_hold = Vector3.INF
	player.frozen = true
	if not mats_ok:
		await hud.say("SPK_DERVISH", "D31O_DV_FIXED")
	# Saflar dolar; Tespit (kamet öncesi)
	player.frozen = false
	await hud.say_chain([["SPK_NIHAT", "D31O_N_PHOTO"]])      # dinlerken yürür
	var target := Node3D.new()
	_stage.add_child(target)
	target.global_position = rope_c + Vector3(0, 1.0, 0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ31O_PHOTO"), target.global_position + Vector3(0, 1.0, 0))
	cam = TespitCam.new(player, hud, target, "siege31o")
	hud.add_child(cam)
	cam.max_dist = 30.0
	cam.cone_deg = 16.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest:
			player.global_position = a + Vector3(2.0, 0.05, 11.0)
			player.face(target.global_position)
	cam.stop()
	# Kare alındı: oyuncu kapının yanındaki azabın yanına yürür, oturur (yirmi beş metre öteden bir anda kapıda oturuyordu)
	hud.set_objective("")
	var otur := a + Vector3(1.6, 0.0, 15.4)
	az.look_target = player
	if GameState.autotest:
		player.frozen = true
		if not _photo.is_empty():
			await hud.say("SPK_NIHAT", "D31O_N_PHOTO_OK")
		player.face(az.global_position + Vector3(0, 1.5, 0))
	else:
		if not _photo.is_empty():
			hud.say_chain([["SPK_NIHAT", "D31O_N_PHOTO_OK"]])
		hud.set_objective(tr("UI_OBJ31O_SIT"), otur + Vector3(0, 0.6, 0))
		while _flat_d(player.global_position, az.global_position) > 4.5 or hud.chain_busy():
			await get_tree().process_frame
	# 0.99.127 (tam paket, =petrion_bad, yük altında): oyuncunun 0,45 m yanındaki konuşmacı azabı kapatıyordu (VISAUDIT
	# personhidden D31O_AZ_03). Azap konuşmadan önce aradaki yana çekilir.
	Unclip.clear_line(self, player.global_position, [az], [player])
	if GameState.autotest:
		await hud.say("SPK_AZAP", "D31O_AZ_03")
		az.global_position = a + Vector3(2.7, 0.0, 15.6)
	else:
		Props.interactable(_stage, "otur", Vector3(1.6, 1.2, 1.6), otur + Vector3(0, 0.5, 0))
		phase = "otur"
		hud.say_chain([["SPK_AZAP", "D31O_AZ_03"]])
		while not _otur_req:
			await get_tree().process_frame
		while hud.chain_busy():
			await get_tree().process_frame
		phase = "friday"
		hud.set_prompt("")
		hud.set_objective("")
		Stage.approach(az, a + Vector3(2.8, 0.0, 15.6), 0.0, 1.3)
	az.look_target = null
	# Kapının yanına otur; kamet: saflar kalkar, rükû
	player.frozen = true
	if GameState.autotest:
		player.global_position = otur + Vector3(0, 0.05, 0)
		player.eye_height = 0.95
		player.face(rope_c + Vector3(0, 1.0, 0))
	else:
		# Bir adımda yere çöker, yüzünü saflara döner
		var y0 := player.rotation.y
		var p0 := player.global_position
		player.face(rope_c + Vector3(0, 1.0, 0))
		var y1 := player.rotation.y
		player.rotation.y = y0
		var ot := player.create_tween()
		ot.tween_method(func(u: float) -> void:
			player.global_position = p0.lerp(Vector3(otur.x, p0.y, otur.z), u)
			player.rotation.y = lerp_angle(y0, y1, u)
			player.camera.rotation.x = lerpf(player.camera.rotation.x, 0.02, u)
			player.eye_height = lerpf(Player.EYE, 0.95, smoothstep(0.35, 1.0, u)), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE)
		await ot.finished
		await Stage.settle(az)
	az.set_activity("sit_ground")
	az.face_toward(rope_c)
	await hud.say("SPK_NIHAT", "D31O_N_KHUTBE")
	# G37: yalnız yerine varıp oturmuş olanlar kalkar ve rükûya eğilir. Hâlâ yürüyene de gövde eğimi verilince bacakları
	# bebeğe geçiyor, ayakları yerde süzülüyordu; varan ayakta kalır (_kamet)
	_kamet = true
	for r in _rows:
		if is_instance_valid(r) and (r as Person).has_meta("safta"):
			(r as Person).set_activity("")
	await get_tree().create_timer(1.2, false).timeout
	for r in _rows:
		if is_instance_valid(r) and (r as Person).rig and (r as Person).has_meta("safta"):
			var pr := r as Person
			pr.rig.lock += 1
			var tw := pr.create_tween()
			# G37: rükû belden (Rig.bel_egim); gövdenin tümü çevrilince cemaat bileklerden kalas gibi (üstelik geriye) devriliyordu
			tw.tween_property(pr.rig, "bel_egim", 1.35, 0.8 + randf() * 0.3).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(1.6)
			tw.tween_property(pr.rig, "bel_egim", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	await hud.say("SPK_TOLGA", "D31O_T_06")
	await get_tree().create_timer(2.0, false).timeout
	player.eye_height = Player.EYE
	await hud.say("SPK_TOLGA", "D31O_T_END")
	await hud.say("SPK_NIHAT", "D31O_N_END")
	var on_time := int(house_ok) + int(sun_ok) + int(scaff_ok) + int(mats_ok)
	_outcome = "31O.1" if on_time >= 3 else "31O.2"
	# Dört işten biri kaçtıysa not dördünü birden ben yaptım demez
	Siege.record(31, _photo, "SIEGE_NOTE_31O_1_B" if on_time == 3 else "SIEGE_NOTE_31O_%s" % _outcome.split(".")[1])


func _next_slot() -> int:
	for i in _mat_slots.size():
		if not bool(_mat_slots[i][2]):
			return i
	return 0


var _otur_req := false   # kapının yanına oturdu (E)
var _kamet := false      # kamet getirildi: saflar ayakta (sonradan varan oturmaz)
var _seats: Array[Vector3] = []     # içeri akan cemaatin seçtiği oturma yerleri (iki kişi aynı yere gitmesin)

func _walker(a: Vector3) -> void:
	var w := Person.new({"coat": [Color("6a5040"), Color("2e4a7a"), Color("e8e0d0")][randi() % 3], "pants": Color("e8e0d0"), "hat": "turban", "beard": randf() < 0.5})
	w.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
	w.set_meta("no_talk", true)
	_stage.add_child(w)
	# Kapının içinde, payelerin ve önceki gelenlerin dışında bir yerde belirir (eskiden kapının yanındaki payenin içinde doğabiliyordu)
	w.global_position = a + Vector3(0, 0, 16.0)
	for k in 12:
		var s := a + Vector3(randf_range(-3.0, 3.0), 0, 16.0)
		if not Unclip.in_solid(w, s, 0.25) and not Unclip.crowded(w, s, 0.8):
			w.global_position = s
			break
	# Oturacağı yer: payelerin, kürsünün, başkasının (oturmuş ya da oraya yürüyen) olmadığı, kapıdan düz yürünen bir nokta.
	# Eskiden rastgele bir noktaya düz tween'le kayıyordu: payenin içinden, birbirinin içinden geçip oturuyorlardı.
	# Yerler hasırların GERİSİNDE, ipe dik iki sıra; ortada hasır taşıyana yol kalır (ön safın önündeki çıplak mermere,
	# saflara sırt verip oturuyorlardı)
	var kq := deg_to_rad(QIBLA_DEG)
	var enine := Vector3(cos(kq), 0, sin(kq))
	var geri := Vector3(-sin(kq), 0, cos(kq))
	var yerler: Array[Vector3] = []
	for sira in 2:
		for x: float in [1.9, -1.9, 3.0, -3.0, 4.1, -4.1, 5.2]:
			yerler.append(a + Vector3(0, 0, -2.0) + enine * (x + 0.3 * sira) + geri * (4.3 + 1.35 * sira))
	var to: Vector3 = yerler[_seats.size() % yerler.size()]
	for c: Vector3 in yerler:
		var taken := false
		for st in _seats:
			if st.distance_to(c) < 1.1:
				taken = true
				break
		if not taken and not Unclip.in_solid(w, c, 0.3) and not Unclip.crowded(w, c, 1.0) and _clear_line(w.global_position, c):
			to = c
			break
	_seats.append(to)
	var wk := Walker.go(w, to, 1.3)
	_rows.append(w)
	wk.arrived.connect(func():
		if is_instance_valid(w):
			w.rotation.y = PI - kq      # yüzü ipin gösterdiği yöne; kamette saflarla kalkar
			if not _kamet:
				w.set_meta("safta", true)
				w.set_activity("sit_ground"))


## İki nokta arası yürünür mü: diz, bel ve omuz hizasında, ortada ve iki yanda düz çizgi açık.
func _clear_line(from: Vector3, to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var side := (to - from).normalized().cross(Vector3.UP) * 0.3
	for off: Vector3 in [Vector3.ZERO, side, -side]:
		for hy: float in [0.4, 0.9, 1.4]:
			var q := PhysicsRayQueryParameters3D.create(from + off + Vector3(0, hy, 0), to + off + Vector3(0, hy, 0), 1, [player.get_rid()])
			if not space.intersect_ray(q).is_empty():
				return false
	return true


func _fix_mat() -> void:
	if not _active_mat:
		return
	var i := _active_slot
	_mat_slots[i][2] = true
	(_mat_slots[i][1] as Node3D).visible = false
	mat_err_sum += absf(_mat_yaw)
	mats_done += 1
	if absf(_mat_yaw) <= 4.0:
		hud.bark("SPK_DERVISH", "D31O_DV_OK", 2.0)
	# Hasırın üstüne bir saf yürüyerek gelir, oturur
	for k in 3:
		_saf_kisi(k, _mat_slots[i][0])
	_active_mat = null
	_active_slot = -1
	_mat_yaw = 0.0
	player.frozen = false


## Safın k. kişisi. HIZ: üçü aynı karede kurulup giydirilince oyun her hasırda takılıyordu; ilki hemen, öbür ikisi sonraki
## iki karede doğar (sıra ve yerler aynı).
func _saf_kisi(k: int, c: Vector3) -> void:
	var st := _stage
	for _i in k:
		await get_tree().process_frame
		if not is_instance_valid(st) or st != _stage:
			return
	var q := deg_to_rad(QIBLA_DEG)
	var across := Vector3(cos(q), 0, sin(q))
	var pr := Person.new({"coat": [Color("e8e0d0"), Color("6a5040"), Color("2e4a7a")][k], "pants": Color("e8e0d0"), "hat": "turban" if k != 1 else "bork",
		"beard": k == 0, "mustache": true})
	pr.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
	pr.set_meta("no_talk", true)
	_stage.add_child(pr)
	# Kapıdan sırayla (aynı noktada doğup iç içe başlamasınlar), saf yerine yürüyerek (yoldakilerin içinden geçmez)
	# Önceki saf kapıda bekliyorsa (yolu oyuncu kesmiş) onun üstünde doğmaz, bir adım içeride doğar (kaos koşusu;
	# geri, kapı ayağına doğru değil)
	var spawn := _aya() + Vector3(-1.6 + k * 1.6, 0, 15.0)
	for step in 6:
		if not Unclip.crowded(pr, spawn, 0.45):
			break
		spawn.z -= 0.9
	pr.global_position = spawn
	var dst := c + across * (-0.8 + k * 0.8)
	var wk := Walker.go(pr, dst, 1.6)
	wk.arrived.connect(func():
		if is_instance_valid(pr):
			var at := Vector3(dst.x, pr.global_position.y, dst.z)
			if not Unclip.in_solid(pr, at) and not Unclip.crowded(pr, at, 0.45):
				pr.global_position = at       # yürüyüş kısa kaldıysa yerine oturur (kürsünün, başkasının içine değil)
			pr.rotation.y = PI - q
			if not _kamet:
				pr.set_meta("safta", true)
				pr.set_activity("sit_ground"))
	_rows.append(pr)


func _on_focus(id: String) -> void:
	var k := ""
	match phase:
		"house":
			if id == "azap" and _ev_asama == "room":
				k = "UI_PROMPT31O_LIFT"
			elif id == "child" and _ev_asama == "child":
				k = "UI_PROMPT31O_CHILD" if not _child_taken else "UI_PROMPT31O_ROPE"    # önce kucağa alınır (ip henüz yoktu)
		"eyup":
			if id in _signs and _isaret_acik and signs_found < 3 and not _found.has(id):
				k = "UI_PROMPT31O_LOOK"
			elif id == "dig" and _kazma != null:
				k = "UI_PROMPT31O_DIG"
		"scaff":
			if id == "coil":
				k = "UI_PROMPT31O_COIL"
			elif id.begins_with("lash_"):
				k = "UI_PROMPT31O_WRAP"
		"otur":
			if id == "otur":
				k = "UI_PROMPT31O_SIT"
		"mats":
			if id == "mats" and not _carry_mat:
				k = "UI_PROMPT31O_MAT"
			elif id.begins_with("slot_") and _carry_mat:
				k = "UI_PROMPT31O_LAY"
	hud.set_prompt(GameState.tr_pad(k) if k != "" else "")     # kolda doğru tuş


func _on_interact(id: String) -> void:
	match phase:
		"house":
			if id == "azap":
				_lift_req = true
			elif id == "child" and _ev_asama == "child":
				_child_taken = true
		"eyup":
			if id in _signs and _isaret_acik and not _found.has(id):
				var sg: Array = _signs[id]
				if bool(sg[1]):
					_found[id] = true
					signs_found += 1
					hud.set_prompt("")
					_seyh_yuru()
					Audio.sfx("ui_confirm", -8.0, 1.0)
					# Bulunan işaretin yanına yeşil bezli kazık çakılır (havada sarı top duruyordu)
					var ky := _yuz(sg[0])
					var mk: Node3D = Kir.bezli_kazik(_stage, (sg[0] as Vector3) + Vector3(sin(ky), 0, cos(ky)) * 0.8 + Vector3(cos(ky), 0, -sin(ky)) * 1.25)
					mk.name = "mark"
				else:
					wrong_signs += 1
					hud.bark("SPK_AKSEMSEDDIN", "D31O_AK_NO", 2.5)
		"scaff":
			if id == "coil":
				_coil_taken = true
		"otur":
			if id == "otur":
				_otur_req = true
		"mats":
			if id == "mats" and not _carry_mat:
				if not _rulolar.is_empty():
					(_rulolar.pop_back() as Node3D).visible = false
				_carry_mat = Node3D.new()
				player.camera.add_child(_carry_mat)
				_carry_mat.position = Vector3(-0.1, -0.55, -0.6)
				player.free_hold = Vector3(-0.42, -0.5, -0.6)      # hasırın sol ucu sol elde (havada asılıydı)
				Props.cyl(_carry_mat, 0.16, 1.1, Vector3.ZERO, Color("b8a060"), Vector3(0, 90, 90), 8)
				Props.strip_outlines(_carry_mat)
				# G38: dürülmüş hasır, ilkelle aynı eksende
				if EsyaModel.k38_el(_carry_mat, "hasir_rulo", Transform3D(Basis.from_euler(Vector3(0, 90, 90) * PI / 180.0), Vector3.ZERO)) != null:
					player.free_hold = Vector3(-0.2, -0.38, -0.6)      # el rulonun üstünde (30 cm yanında, boşluktaydı)
				Carry.attach(player, _carry_mat, {"weight": 0.4})
			elif id.begins_with("slot_") and _carry_mat and not _active_mat:
				var i := int(id.trim_prefix("slot_"))
				if bool(_mat_slots[i][2]):
					return
				_carry_mat.queue_free()
				_carry_mat = null
				player.free_hold = Vector3.INF
				_active_slot = i
				var c: Vector3 = _mat_slots[i][0]
				_active_mat = Node3D.new()
				_stage.add_child(_active_mat)
				_active_mat.global_position = c + Vector3(0, 0.03, 0)
				_mat_yaw = randf_range(-25.0, 25.0)
				_active_mat.rotation.y = deg_to_rad(-QIBLA_DEG + _mat_yaw)
				var yeni_hasir: bool = Ayasofya.Model.acik()
				var m: MeshInstance3D
				if yeni_hasir:
					m = Hasir.serili(2.6, 1.2, i + 1)
					_active_mat.add_child(m)
					m.position.y = -0.025
				else:
					m = Props.box(_active_mat, Vector3(2.6, 0.03, 1.2), Vector3.ZERO, Color("c8b070"))
				m.scale = Vector3(0.1, 1.0, 1.0)
				m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.6)      # açılarak yayılır
				for k in (0 if yeni_hasir else 5):
					Props.box(_active_mat, Vector3(2.6, 0.035, 0.03), Vector3(0, 0, -0.5 + k * 0.25), Color("a89050"))
				player.frozen = true
			elif _active_mat and id.begins_with("slot_"):
				_fix_mat()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(31, _outcome)
	await Siege.show_page(hud, 31)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(31)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW31O_TITLE")
	c.nodes = [
		{"id": "house", "key": "FLOW31O_HOUSE", "pos": Vector2(0.5, 0.1)},
		{"id": "eyup", "key": "FLOW31O_EYUP", "pos": Vector2(0.5, 0.22)},
		{"id": "scaff", "key": "FLOW31O_SCAFF", "pos": Vector2(0.5, 0.34)},
		{"id": "mats", "key": "FLOW31O_MATS", "pos": Vector2(0.5, 0.46)},
		{"id": "friday", "key": "FLOW31O_FRIDAY", "pos": Vector2(0.5, 0.58)},
		{"id": "31O.1", "key": "FLOW_31O_1", "pos": Vector2(0.3, 0.72), "outcome": true},
		{"id": "31O.2", "key": "FLOW_31O_2", "pos": Vector2(0.7, 0.72), "outcome": true},
	]
	c.edges = [["house", "eyup"], ["eyup", "scaff"], ["scaff", "mats"], ["mats", "friday"], ["friday", "31O.1"], ["friday", "31O.2"]]
	for k in ["house", "eyup", "scaff", "mats", "friday"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("31o"),
		tr("UI_CH31O_STATS") % [int(maxf(house_left, 0.0)), signs_found, lashes, mats_done, MATS, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


## Kucaktaki çocuk (birinci şahıs): başı ve omzu ekranın alt kenarında, sol el altından tutar (Tolga hiçbir şey
## taşımıyor görünüyordu).
var _arms: Node3D


func _arms_child(on: bool) -> void:
	if on and _arms == null:
		_arms = Node3D.new()
		player.camera.add_child(_arms)
		_arms.position = Vector3(0.05, -0.5, -0.5)
		Props.box(_arms, Vector3(0.24, 0.2, 0.16), Vector3(0, -0.08, 0), Color("6a5a7a"))
		Props.ball(_arms, 0.085, Vector3(0.02, 0.1, 0.02), Color("f0c8a0"))
		Props.ball(_arms, 0.088, Vector3(0.02, 0.135, 0.04), Color("3a2a1e"), Vector3(1, 0.6, 1))
		Props.strip_outlines(_arms)
		player.free_hold = Vector3(-0.12, -0.62, -0.48)
		_kucak_cocuk()
		Carry.attach(player, _arms, {"weight": 0.5})
	elif not on and _arms != null:
		_arms.queue_free()
		_arms = null
		player.free_hold = Vector3.INF


## G38: kucaktaki, odadaki çocuğun kendisi (aynı görünüş): başı ve omuzları alt kenarda, gövdesi kadrajın altında
func _kucak_cocuk() -> void:
	if not EsyaModel.K38 or not GModel.acik():
		return
	for c in _arms.get_children():
		_arms.remove_child(c)
		c.queue_free()
	var k := Person.new({"coat": Color("6a5a7a"), "pants": Color("3a3028"), "child": true, "hair": Color("3a2a1e")})
	k.set_meta("gderi_tip", "osm_cocuk")
	k.set_meta("no_talk", true)
	k.set_meta("no_audit", true)
	k.set_meta("no_turn", true)
	k.set_meta("no_chat", true)      # yakındaki azapla sohbete dönüp kucakta yan dönmesin
	k.transform = KUCAK
	_arms.add_child(k)
	# El omzunda; eksen verilmez: kolun doğrultusunda, _sol_q'nun 0,2 eşiği yük salındıkça geçilip el ~155° dönüyordu
	player.sol_tut(Vector3(-0.05, -0.42, -0.68))


const KUCAK := Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.05, -0.9, -0.15))


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "31O.1", "late": "31O.2", "petrion_ok": "31O.1", "petrion_bad": "31O.1"}.get(v, "31O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("31", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null
	# 39o'nun izi: ip getiren komşu sayaca süre ekler; geç kalınan komşu eklemez
	if v == "petrion_ok":
		ok = ok and house_ok and _petrion_bonus > 0.0 and _petrion_said
	elif v == "petrion_bad":
		ok = ok and house_ok and _petrion_bonus == 0.0 and _petrion_said
	elif v == "":
		ok = ok and house_ok and sun_ok and scaff_ok and mats_ok and beam_falls == 0 and wrong_signs == 0 and cam.done
	else:
		ok = ok and beam_falls >= 1 and wrong_signs >= 2 and lash_misses >= 1
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s ev=%s güneş=%s iskele=%s hasır=%s düşüş=%d yanlış=%d ıska=%d foto=%s)" % [expected, _outcome,
			not page.is_empty(), house_ok, sun_ok, scaff_ok, mats_ok, beam_falls, wrong_signs, lash_misses, cam != null and cam.done])
	print("AUTOTEST %s chapter=31o variant=%s outcome=%s house=%s(%.0f) falls=%d signs=%d wrong=%d sun=%s lashes=%d miss=%d scaff=%s mats=%d/%d err=%.0f" % [
		"PASS" if ok else "FAIL", v, _outcome, house_ok, house_left, beam_falls, signs_found, wrong_signs, sun_ok, lashes, lash_misses, scaff_ok, mats_done, MATS, mat_err_sum])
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
	hud.visible = false
	_stage = Node3D.new()
	add_child(_stage)
	_sur_kur()
	city = FallenCity.new()
	city.field = walls.field if walls != null else null
	city.v2 = sur_v2
	city.quiet = true
	city.reserve_right = Vector2(HZ1 + 0.4, HZ0 - 0.2)
	city.bos_yer = CADDE_BOS
	_stage.add_child(city)
	FallenCity.mood(_env.environment, _sun)
	_env.environment.fog_density = 0.006
	_build_burnt_house()
	_build_street_people()
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(-2.4, 5.2, -82.0)
	cv.look_at(Vector3(5.0, 4.2, -74.0), Vector3.UP)
	cv.fov = 62.0
	cv.make_current()
	await get_tree().create_timer(0.8, false).timeout
	await _shot_png("c31o_cover.png")
	cv.global_position = Vector3(-1.2, 1.8, -30.0)
	cv.look_at(Vector3(1.0, 2.6, -60.0), Vector3.UP)
	await get_tree().create_timer(0.4, false).timeout
	await _shot_png("c31o_01_street.png")
	get_tree().quit()
