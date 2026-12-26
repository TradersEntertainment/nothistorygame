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
	if not GameState.autotest or GameState.pace:      # Nihat başlık kartında başlar: tellal ve Kadri oyuncu yanlarından geçerken konuşur
		_acilis_soz = true
		hud.say_chain([["SPK_NIHAT", "D31O_N_01"], ["SPK_TOLGA", "D31O_T_01"]])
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
var _acilis_soz := false              # ilk iki söz başlık kartında başladı
var _tellal: Person
var _nobetciler: Array[Person] = []    # caddenin ucundaki iki mızraklı: çığlıkta kapının molozuna koşar
var _kadri_yolda := false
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
	_ev_onu()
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
	var tw_h := _tellal.create_tween()      # yürüyüşü oyuncuyla başlar (kurulum sürerken yola çıkıyordu)
	tw_h.tween_property(_tellal, "position:z", -34.0, 20.0)
	var acilis := {"bitti": false}
	(func() -> void:
		if not _acilis_soz:
			await hud.say_chain([["SPK_NIHAT", "D31O_N_01"], ["SPK_TOLGA", "D31O_T_01"]])
		await hud.soz_bitsin()
		# Tellal gür sesle bağırır: otuz metreden duyulur. Daha uzakta, karşıdan geliyorsa yaklaşması beklenir (ilk sözleri
		# geçen oyuncuda ferman hiç söylenmiyordu); çoktan geride kaldıysa seslenmez
		while is_instance_valid(player) and is_instance_valid(_tellal) and player.global_position.z > _tellal.global_position.z \
				and _flat_d(player.global_position, _tellal.global_position) >= 34.0:
			await get_tree().process_frame
		if is_instance_valid(player) and is_instance_valid(_tellal) and _flat_d(player.global_position, _tellal.global_position) < 34.0:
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
			hud.say_chain([["SPK_KADRI", "D31O_K_LADLE", func() -> void:
				kadri.look_target = player
				kadri.emote("wave")]])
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
		_moloza_kos()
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
	player.eye_height = Player.EYE
	player.release_both()
	player.free_hold = Vector3.INF
	player.disable_climb()
	balance.visible = false
	balance.place_bottom()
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
		Stage.grip_release(kadri)      # süre, çocuk ipten alınırken bittiyse kolları ona kilitli kalmasın
		kadri.global_position = Vector3(3.1, 0.0, -77.6)
		kadri.look_target = player
		kadri.face_toward(player.global_position)
		player.face(Vector3(2.7, 1.2, -78.0))
		await hud.fade_to(0.0, 0.5)
		await hud.say("SPK_KADRI", "D31O_K_CAVEIN")
	else:
		if not Stage.fast():      # çocuk aşağıda; azap duvara tutunup kirişe yönelir, Tolga onu görür (karanlıkta caddeye geçiyordu)
			await hud.soz_bitsin()
			player.global_position = WINDOW + Vector3(0.95, 0.05, 0.0)
			azap.set_activity("")
			Stage.oyuncu_don(player, azap.global_position + Vector3(0, 1.1, 0), 0.6)
			await get_tree().create_timer(0.5, false).timeout
			Stage.walk_on_ground(azap, Vector3(6.7, ROOM_Y, -75.3), func(_x: float, _z: float) -> float: return ROOM_Y, 0.8)
			await get_tree().create_timer(2.3, false).timeout
		await hud.fade_to(1.0, 0.5)
		_ip_kaldir()
		while azap.has_meta("stage_walk"):
			await get_tree().process_frame
		# Azap topallayarak kirişten geçti (Tolga önden, onu bekleyerek)
		player.global_position = Vector3(1.6, 0.05, -74.9)
		azap.set_activity("sit_ground")
		azap.global_position = Vector3(1.3, 0.0, -77.7)
		azap.rotation = Vector3.ZERO
		azap.face_toward(player.global_position)
		player.face(Vector3(2.7, 1.1, -77.4))      # "Tuttum!": Kadri ile çocuk karşısında (boş caddeye bakıyordu, azap sırtı dönük konuşuyordu)
		await hud.fade_to(0.0, 0.5)
		if not _tuttum:      # "Tuttum!" çocuk ellerine geçerken söylendi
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


var _tuttum := false

## Yanık evin birkaç metre ötesinde beş yeniçeri oturup sohbet ediyor, çığlığa kimse dönmüyordu: öbek kalkar. İki mızraklı
## yürüyebilen kişi olur; çığlıkta mızrağı bırakıp çöken kapının molozunu açmaya koşar (Kadri: "molozu sökün")
func _ev_onu() -> void:
	var z1 := FallenCity.Z1
	for c in city.get_children():
		if c is Soldier and absf((c as Node3D).position.z - z1 - 2.35) < 0.4:
			c.queue_free()
		elif c is MultiMeshInstance3D and c.has_meta("crowd_spec") and (c as MultiMeshInstance3D).multimesh != null:
			var mm := (c as MultiMeshInstance3D).multimesh
			var hepsi := mm.instance_count > 0
			for k in mm.instance_count:
				var o: Vector3 = ((c as Node3D).transform * mm.get_instance_transform(k)).origin
				hepsi = hepsi and o.z > z1 + 3.0 and o.z < z1 + 6.8 and absf(o.x) < 4.5
			if hepsi:
				c.queue_free()
	_nobetciler.clear()
	for k in 2:
		var p := Person.new({"coat": [Color("b3262d"), Color("2f5fa8")][k], "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("d9a07a")})
		p.set_meta("gderi_tip", "osm_yeniceri")
		p.set_meta("no_talk", true)
		p.position = Vector3([-2.5, 2.5][k], 0, z1 + 2.35)
		p.rotation.y = deg_to_rad([10.0, -12.0][k])
		_stage.add_child(p)
		p.equip("spear")
		_nobetciler.append(p)


func _moloza_kos() -> void:
	var zc := (HZ0 + HZ1) * 0.5
	for k in _nobetciler.size():
		(func(p: Person, yer: Vector3, is_: Vector3, gec: float) -> void:
			await get_tree().create_timer(gec, false).timeout
			if not is_instance_valid(p):
				return
			await Stage.walk_on_ground(p, yer, func(_x: float, _z: float) -> float: return 0.0, 3.2, is_)
			if is_instance_valid(p):
				p.unequip("Spear")
				p.set_activity("dig")
				p.give_tool("shovel")).call(_nobetciler[k], Vector3([2.75, 3.0][k], 0, [zc + 0.5, zc + 1.7][k]), Vector3([3.9, 4.1][k], 0, [zc + 0.1, zc + 0.8][k]), 0.8 + 0.5 * k)


## Kadri kazanın başından pencerenin altına koşar (34 m öteden ışınlanıyordu); çocuk kucağa alınınca yola çıkar
func _kadri_kos() -> void:
	if _kadri_yolda or _flat_d(kadri.global_position, KADRI_ALTTA) < 1.0:
		return
	_kadri_yolda = true
	kadri.look_target = null
	kadri.set_activity("")
	await Stage.walk_on_ground(kadri, KADRI_ALTTA, func(_x: float, _z: float) -> float: return 0.0, 6.5, KADRI_ALTTA + Vector3(3, 0, 0))
	if is_instance_valid(kadri):
		if _flat_d(kadri.global_position, KADRI_ALTTA) > 1.0:
			kadri.global_position = KADRI_ALTTA
		kadri.rotation.y = PI * 0.5
		kadri.look_target = child
	_kadri_yolda = false


const KADRI_ALTTA := Vector3(2.85, 0.0, -77.6)      # pencereden eğilince görünen yer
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
# ---------------------------------------------------------------- çocuğu iple indirme

## İlmek koltuk altından dolanır: göğsün çevresi, Spine02 kemiğinin ekseninde (modelden ölçüldü; önden başlar, 15°'de bir).
## Eskiden çocuğun boynu hizasında havada duran katı bir halkaydı.
const ILMEK: Array[Vector3] = [Vector3(0.005, 0.037, -0.117), Vector3(-0.035, 0.038, -0.112), Vector3(-0.063, 0.038, -0.102),
	Vector3(-0.088, 0.037, -0.091), Vector3(-0.112, 0.034, -0.069), Vector3(-0.130, 0.031, -0.043), Vector3(-0.145, 0.026, -0.005),
	Vector3(-0.152, 0.024, 0.031), Vector3(-0.145, 0.024, 0.062), Vector3(-0.124, 0.024, 0.086), Vector3(-0.093, 0.023, 0.106),
	Vector3(-0.050, 0.021, 0.119), Vector3(0.000, 0.019, 0.125), Vector3(0.042, 0.017, 0.122), Vector3(0.082, 0.014, 0.112),
	Vector3(0.121, 0.011, 0.098), Vector3(0.147, 0.010, 0.080), Vector3(0.159, 0.008, 0.046), Vector3(0.155, 0.010, 0.004),
	Vector3(0.140, 0.016, -0.041), Vector3(0.113, 0.024, -0.078), Vector3(0.076, 0.031, -0.105), Vector3(0.042, 0.034, -0.114)]
const ILMEK_DUGUM := Vector3(-0.03, 0.045, -0.142)      # düğüm göğsün önünde
const ILMEK_KEMIK := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(0.005, 0.985, 0.005))      # iskelet yoksa
const PERVAZ_Y := ROOM_Y + 0.5

var _ip: MeshInstance3D          # düğümden Tolga'nın ellerine çıkan ip
var _ilmek: Node3D
var _ip_r := 0.012
var _sal := 0.0
var _el_faz := 0.0
var _cocuk_el: Array = [Vector3(0.03, 1.1, 0.19), Vector3(0.03, 1.24, 0.2)]      # çocuğun ipi tuttuğu yerler (kendi yerelinde)
var _bacak_tw: Tween


func _ip_bagla() -> void:
	var renk := Color("a08a5a") if _ip_ile else Color("93402c")
	_ip_r = 0.012 if _ip_ile else 0.018      # 39O.1: kuyunun ipi; 39O.2: burulmuş kuşak
	_ip = Stage.rope(_stage, Vector3.ZERO, Vector3.UP, 0.0, _ip_r, renk)
	_ilmek = Node3D.new()
	child.add_child(_ilmek)
	_ilmek.transform = _gogus()
	var cev: Array = []
	for n: Vector3 in ILMEK:
		cev.append(n + Vector3(n.x, 0, n.z).normalized() * _ip_r)
	# Düğümden çıkar, göğsü dolanır, düğüme döner; üstünde iki dar sarım
	var tur: Array = [ILMEK_DUGUM]
	tur.append_array(cev.slice(2))
	tur.append(cev[0])
	tur.append(ILMEK_DUGUM + Vector3(0.004, -0.004, 0.0))
	Stage.rope_to(Stage.rope(_ilmek, Vector3.ZERO, Vector3.UP, 0.0, _ip_r, renk), tur)
	var sarim: Array = []
	for i in 25:
		var a := i / 24.0 * TAU * 2.0
		sarim.append(ILMEK_DUGUM + Vector3(cos(a) * _ip_r * 1.7, -_ip_r * 1.4 + _ip_r * 2.6 * i / 24.0, sin(a) * _ip_r * 1.7))
	Stage.rope_to(Stage.rope(_ilmek, Vector3.ZERO, Vector3.UP, 0.0, _ip_r * 0.85, renk), sarim)
	child.set_meta("no_ground", true)      # ayağı boşlukta: bacağı aşağıdaki salınımdan
	Stage.grip_hold(child, child, _cocuk_el, -1.0, 0.0, {"r": _ip_r})
	var rg := child.rig
	if rg == null or Stage.fast():
		return
	_bacak_tw = child.create_tween().set_loops()
	_bacak_tw.tween_method(func(t: float) -> void:
		for b: Array in [[rg.leg_l, rg.knee_l, -0.34, 0.62, 0.0], [rg.leg_r, rg.knee_r, -0.14, 0.42, 2.1]]:
			if is_instance_valid(b[0]):
				(b[0] as Node3D).rotation.x = float(b[2]) + 0.09 * sin(t + float(b[4]))
			if is_instance_valid(b[1]):
				(b[1] as Node3D).rotation.x = float(b[3]) + 0.12 * sin(t + float(b[4]) - 0.8), 0.0, TAU, 3.1)


## Göğüs kemiğinin çocuğun yerelindeki yeri (ilmek gövdeyle birlikte oynar)
func _gogus() -> Transform3D:
	var sk: Skeleton3D = child.get_meta("ilmek_sk") if child.has_meta("ilmek_sk") and is_instance_valid(child.get_meta("ilmek_sk")) else null
	if sk == null:
		for s: Skeleton3D in child.find_children("*", "Skeleton3D", true, false):
			if s.find_bone("Spine02") >= 0:
				sk = s
				child.set_meta("ilmek_sk", s)
	if sk == null:
		return ILMEK_KEMIK
	var t := child.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Spine02"))
	t.basis = t.basis.orthonormalized()
	return t


## Her kare: ip düğümden pervazın kenarına, oradan Tolga'nın iki yumruğuna gergin; eller sırayla ileri verip geri alır
func _ip_tik(dt: float, salar: bool) -> void:
	if not is_instance_valid(_ip):
		return
	var g := _gogus()
	_ilmek.transform = g
	var dugum := child.to_global(g * ILMEK_DUGUM)
	if salar:
		_el_faz += dt * 7.0
	var kay := sin(_el_faz) * 0.045
	var sol := Vector3(-0.03, -0.2, -0.62 - kay)
	var sag := Vector3(0.06, -0.255, -0.42 + kay)
	player.iki_tut(sol, sol - sag, sag, sol - sag)
	var a := _yumruk(player.free_hand, sol)
	var b := _yumruk(player.hand, sag)
	var pts: Array = [dugum]
	var ex := HX0 - 0.005 - _ip_r
	if a.x > ex and dugum.x < ex:
		var t := (a.x - ex) / (a.x - dugum.x)
		if lerpf(a.y, dugum.y, t) < PERVAZ_Y + _ip_r:
			pts.append(Vector3(ex, PERVAZ_Y + _ip_r, lerpf(a.z, dugum.z, t)))
	pts.append_array([a, b, player.camera.to_global(sag + Vector3(0.1, -0.3, 0.16))])
	var yon: Vector3 = child.global_transform.basis.inverse() * ((pts[1] as Vector3) - dugum).normalized()
	var dl := child.to_local(dugum)
	_cocuk_el[0] = dl + yon * 0.08
	_cocuk_el[1] = dl + yon * 0.2
	for i in pts.size():
		pts[i] = _stage.to_local(pts[i])
	Stage.rope_to(_ip, pts)


## Yumruğun içi: el henüz görünmüyorsa gideceği yer
func _yumruk(n: Node3D, p: Vector3) -> Vector3:
	return n.global_transform * Player.YUMRUK if is_instance_valid(n) and n.is_visible_in_tree() else player.camera.to_global(p)


## Çocuk Kadri'nin elinde: Tolga ipi bırakır, ip pencereden aşağı düşüp çocuğun ayakucuna yığılır (birden siliniyordu)
func _ip_birak() -> void:
	player.release_both()
	Stage.grip_release(child)
	if _bacak_tw:
		_bacak_tw.kill()
	if child.has_meta("no_ground"):
		child.remove_meta("no_ground")
	if not is_instance_valid(_ip) or Stage.fast():
		return
	var ilk: Array = Stage.sag_points(_stage.to_global((_ip.get_meta("rope_pts") as Array)[0]), Vector3(HX0 + 0.05, PERVAZ_Y + 0.12, WINDOW.z), 0.0, 14)
	var tw := _ip.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(_ip) or not is_instance_valid(_ilmek):
			return
		var d := child.to_global(_ilmek.transform * ILMEK_DUGUM)
		_ilmek.transform = _gogus()
		var ps: Array = []
		for i in ilk.size():
			var u := float(i) / (ilk.size() - 1)
			var p: Vector3 = ilk[i]
			p.y -= 4.9 * t * t
			p.x -= u * minf(t, 0.8) * 0.9
			# Yerdeki yığın: düğümden sarkan uç, sonra ayakucunda iki halka
			var yer := child.global_position + Vector3(0.42 + cos(u * 11.0) * 0.17, _ip_r, sin(u * 11.0) * 0.17)
			var sark_y := lerpf(d.y, yer.y, minf(u * 3.0, 1.0))
			if p.y <= sark_y:
				p = Vector3(lerpf(d.x, yer.x, minf(u * 3.0, 1.0)), sark_y, lerpf(d.z, yer.z, minf(u * 3.0, 1.0)))
			ps.append(_stage.to_local(p if i > 0 else d))
		Stage.rope_to(_ip, ps), 0.0, 1.9, 1.9)


func _ip_kaldir() -> void:
	for n: Variant in [_ip, _ilmek]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_ip = null
	_ilmek = null
	if _bacak_tw:
		_bacak_tw.kill()
	if is_instance_valid(child):
		Stage.grip_release(child)
		if child.has_meta("no_ground"):
			child.remove_meta("no_ground")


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
	# "Kapı çöktü": üst katın döşemesi kapının içine inmiş, boşluk kemere yakın yere dek moloz ve kırık merteklerle dolu; yalnız
	# tepede dar, tüten bir aralık kalır (kemeri sağlam, içi karanlık açık bir geçit gibi duruyordu)
	Moloz.dolgu(_stage, Vector3(HX0 - 0.02, -0.02, zc), 0.89, 1.62, Color("6e6252"), 0, 31)
	var ym: Array = []
	for k in 150:
		var a := lerpf(PI * 0.5, PI * 1.5, kr.randf())
		var u := sqrt(kr.randf()) * 1.04
		ym.append([Vector3(HX0 - 0.02 + cos(a) * u * 0.89, 1.62 * Moloz._kabarti(minf(u, 1.0), 0.89) - 0.02, zc + sin(a) * u * 0.89), kr.randf_range(0.1, 0.24) * (1.25 if k % 7 == 0 else 1.0), k % 3 == 0])
	Moloz.serp(_stage, ym, kr, "Kapi_Dolgusu")
	Mutfak.kalaslar(_stage, [dayali.call(Vector3(HX0 - 0.5, 0.7, zc - 0.62), Vector3(HX0 + 0.05, 2.12, zc + 0.5), 0.17, KOMUR), dayali.call(Vector3(HX0 - 0.42, 0.85, zc + 0.6), Vector3(HX0 + 0.05, 2.02, zc - 0.42), 0.14, KOMUR.lightened(0.05)),
		dayali.call(Vector3(HX0 - 0.72, 0.55, zc + 0.1), Vector3(HX0 + 0.02, 1.86, zc + 0.02), 0.15, KOMUR.darkened(0.15)),
		[Vector3(1.3, 0.04, 0.26), Vector3(HX0 - 0.28, 1.5, zc - 0.1), Color("4a3a2c"), Vector3(24, 82, 14)], [Vector3(1.05, 0.04, 0.24), Vector3(HX0 - 0.46, 1.16, zc + 0.28), KOMUR.lightened(0.1), Vector3(-18, 64, 30)]])
	Mutfak.kati(_stage, Vector3(0.8, 1.3, 1.5), Vector3(HX0 - 0.35, 0.65, zc))
	_embers.append(Vfx.smolder(_stage, Vector3(HX0 - 0.12, 1.75, zc + 0.1), 0.7))
	var kor := OmniLight3D.new()
	kor.light_color = Color("ff7a30")
	kor.light_energy = 1.1
	kor.omni_range = 2.2
	kor.position = Vector3(HX0 - 0.1, 2.0, zc)
	_stage.add_child(kor)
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
	_dam_parcasi(top)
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


## Damdan kalan: odanın arka yarısının üstünde kömürleşmiş kaplama tahtaları, kenarı kırılıp sarkmış, aralarında köz ("Tavan
## dökülüyor!" deniyordu, oda çatısızdı; yanan tahtalar boş gökten düşüyordu). Köz buradan ve dört kirişten kopar (_koz_yeri)
func _dam_parcasi(top: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3115
	var y := top - 0.16
	var kl: Array = []
	for k in 19:
		var x := HX1 - 0.45 - k * 0.27
		var z0 := HZ0 + 0.3 + r.randf_range(0.0, 0.3)
		var z1 := lerpf(HZ1 - 1.0, HZ0 + 3.4, float(k) / 18.0) + r.randf_range(-0.7, 0.4)
		if k % 6 == 4:
			continue
		kl.append([Vector3(0.25, 0.045, z1 - z0), Vector3(x, y + r.randf_range(-0.01, 0.02), (z0 + z1) * 0.5), KOMUR.lerp(Color("5a4636"), r.randf() * 0.35), Vector3(r.randf_range(-1.2, 1.2), r.randf_range(-1.5, 1.5), r.randf_range(-3, 3))])
	# kırılıp sarkan uçlar
	for q: Array in [[6.6, -77.0, 1.3, 62.0, 8.0], [7.5, -76.1, 1.0, 48.0, -12.0], [8.7, -75.0, 1.5, 55.0, 5.0], [10.1, -74.3, 1.1, 38.0, -6.0]]:
		kl.append([Vector3(0.24, 0.045, q[2]), Vector3(q[0], y - sin(deg_to_rad(float(q[3]))) * float(q[2]) * 0.5, float(q[1]) + cos(deg_to_rad(float(q[3]))) * float(q[2]) * 0.5), KOMUR.darkened(0.1), Vector3(q[3], q[4], 0)])
	Mutfak.kalaslar(_stage, kl)
	for q: Array in [[7.9, -77.4], [9.3, -78.4], [10.4, -76.2], [8.6, -76.0]]:
		Flame.glow(_stage, Vector3(q[0], y - 0.06, q[1]), 0.55, 0.55)


## Közün kopacağı yer: oyuncunun üstündeki dam parçası, yoksa en yakın kiriş
func _koz_yeri(p: Vector3) -> Vector3:
	if p.x > 6.4 and p.z < lerpf(HZ0 + 3.4, HZ1 - 1.0, clampf((p.x - 6.4) / 4.6, 0.0, 1.0)):
		return p + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	var k := clampi(roundi((p.z - HZ0 - 1.5) / 2.0), 0, 3)
	return Vector3(clampf(p.x + randf_range(-0.6, 0.6), HX0 + 0.4, HX1 - 0.4), p.y, HZ0 + 1.5 + k * 2.0 + randf_range(-0.12, 0.12))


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
	herald.position = Vector3(1.0, 0, -61.0)
	_tellal = herald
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
	var sark := 0.0                # pencereden sarkma (0..1), başladığı yer, bakılan nokta
	var sark_p := Vector3.ZERO
	var bak_n := Vector3.ZERO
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
					child.set_activity("")
					_kadri_kos()
					# Pencereye yanaşıp eşikten sarkar: çocuk inerken gözden kaybolmaz, aşağıda Kadri görünür (bakış karşı
					# duvara kilitliydi: çocuk yarı yolda eşiğin altında yitiyordu)
					sark = 0.0
					sark_p = player.global_position
					bak_n = child.global_position + Vector3(0, 0.9, 0) if child.get_parent() == _stage and child.visible else WINDOW + Vector3(-0.6, 1.2, 0)
				if GameState.autotest:
					player.global_position = player.global_position.move_toward(WINDOW + Vector3(0.9, 0.05, 0), dt * 4.0)
					_child_taken = true
				if _child_taken and child.get_parent() == _stage:
					_kadri_kos()
					child.set_meta("no_audit", true)      # kucakta taşınıyor, sonra ipte sarkıtılır: havada olması kasıtlı
					child.visible = false                 # kucak ilk kişi görüşünde: gövde kamerayı kaplamasın (pencerede yeniden görünür)
					_arms_child(true)                     # kucakta: başı ve omzu alt kenarda, sol el altından tutar
					child.global_position = player.global_position + (-player.global_transform.basis.z) * 0.5 + Vector3(0, 0.2, 0)
			"lower":
				if not balance.visible:
					balance.visible = true
					balance.label_text = ""            # ne yapılacağı hedefte yazılı: ikinci kez çocuğun yüzünün üstüne yazılıyordu
					balance.place_bottom(516.0)        # çubuk da yüzünü örtüyordu: hedefin altına çıkar
				_arms_child(false)
				hud.set_objective(_lower_obj(), kadri.global_position + Vector3(0, 1.6, 0))
				child.visible = true
				if _ip == null:
					_ip_ile = _petrion_bonus > 0.0
					_ip_bagla()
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
				if hold and not (_kadri_yolda and lower > 0.6):      # Kadri altına varmadan yere inmez
					lower = minf(lower + dt / 6.0, 1.0)
				_sal = lerpf(_sal, bal, 1.0 - exp(-6.0 * dt))
				# Pervazdan dışarı kayar, duvarın yanından iner; sona doğru Kadri molozdan öteye, kendine çeker
				child.global_position = Vector3(HX0 - lerpf(0.26, 0.42, smoothstep(0.0, 0.25, lower)) - 0.73 * smoothstep(0.72, 1.0, lower), lerpf(ROOM_Y + 0.1, 0.6, lower), WINDOW.z + _sal * 0.2)
				child.rotation = Vector3(0.03 * sin(house_left * 1.7) * (1.0 - lower), PI * 0.5, -_sal * 0.16)
				sark = minf(sark + dt / 1.1, 1.0)
				var sk := smoothstep(0.0, 1.0, sark)
				player.global_position = sark_p.lerp(Vector3(HX0 + 0.24, ROOM_Y + 0.05, WINDOW.z), sk)
				player.eye_height = lerpf(Player.EYE, 1.32, sk)
				bak_n = bak_n.lerp(child.global_position + Vector3(0, lerpf(1.0, 1.25, lower), 0), 1.0 - exp(-7.0 * dt))
				player.face(bak_n)
				_ip_tik(dt, hold and lower < 1.0 and not (_kadri_yolda and lower > 0.6))
				if lower > 0.6 and not _tuttum and not GameState.autotest:
					_tuttum = true
					hud.say_chain([["SPK_KADRI", "D31O_K_CATCH"]])
				if lower > 0.82 and not kadri.has_meta("grip_tw") and not Stage.fast():
					Stage.grip_hold(kadri, child, [Vector3(-0.17, 0.86, 0), Vector3(0.17, 0.86, 0)])
				if lower >= 1.0:
					_ip_birak()
					balance.visible = false
					child.rotation = Vector3(0, PI * 0.5, 0)
					# Kadri çocuğu ipten alır, yanına indirir; oyuncu pencereden görür
					var cto := kadri.global_position + Vector3(-0.6, 0, 0.35)      # G43: cadde yanına (ev yanında bacağı moloz taşının içindeydi)
					cto.y = kadri.global_position.y
					child.set_activity("")
					if Stage.fast():
						child.global_position = cto
						child.remove_meta("no_audit")
						_ip_kaldir()
					else:
						# İnerken havada: denetim muafiyeti yere değince kalkar (CI VISAUDIT float)
						var ctw := create_tween()
						ctw.tween_property(child, "global_position", cto, 0.8).set_trans(Tween.TRANS_SINE)
						# Eğilmiş bakmayı sürdürür (oyuncu pervazdan geri itiliyor, Kadri ile çocuk eşiğin altında kalıyordu)
						var son := 0.0
						while son < 1.9:
							await get_tree().process_frame
							if get_tree().paused:
								continue
							var sd := get_process_delta_time()
							son += sd
							player.global_position = Vector3(HX0 + 0.24, ROOM_Y + 0.05, WINDOW.z)
							player.eye_height = 1.32
							bak_n = bak_n.lerp(child.global_position + Vector3(0, 1.2, 0), 1.0 - exp(-5.0 * sd))
							player.face(bak_n)
							if son >= 0.8 and child.has_meta("no_audit"):
								child.remove_meta("no_audit")
								Stage.grip_release(kadri)
								kadri.look_target = player
								child.look_target = player
					return true
		# Köz yağmuru: odada ve kirişte, önce kızıl gölge
		# Kiriş kaldırılırken oyuncu donuk: o sırada köz düşmez (kaçamayacağı közden can gidiyordu). İki yapı arasındaki
		# kirişte de düşmez: üstü açık gök, oyuncu yalnız ileri gidebiliyor
		if stage in ["room", "child"]:
			ember_t -= dt
			if ember_t <= 0.0:
				ember_t = randf_range(3.0, 5.0)
				# Oyuncunun çevresine (gölgeyi görüp kaçabilir); otomatik testte bot kaçmaz, közler yanına düşer
				if GameState.autotest:
					_ember_drop(player.global_position + Vector3(1.4, 0, 0).rotated(Vector3.UP, randf() * TAU))
				else:
					_ember_drop(_koz_yeri(player.global_position))
	# Yarıda kalan işin izi kalmasın: pencerede asılı ip, kirişi iten azabın havada kilitli kolu
	if is_instance_valid(_ip):
		_ip.create_tween().tween_callback(_ip_kaldir).set_delay(0.5)      # kararınca: çocuk hâlâ ucunda asılı
	if stage == "lift" and azap.rig:
		azap.rig.lock = maxi(azap.rig.lock - 1, 0)
	return false


var _lift_req := false
var _child_taken := false
var _ev_asama := ""             # yanık evin aşaması: çocuk yalnız kiriş kalkınca kucağa alınır


func _ember_drop(at: Vector3) -> void:
	var y0 := ROOM_Y + 2.62      # damın ve kirişlerin altı
	# Önce tepede çatırtı ve toz
	Audio.sfx("wood_creak", -7.0, 1.25)
	Vfx.dust(self, Vector3(at.x, y0, at.z), 0.25)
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
	# Nihat kararmada başlar; derviş "Gel" derken yürüyorlar (çağrı, şeyhin önüne varınca duyuluyordu)
	hud.say_chain([["SPK_NIHAT", "D31O_N_03"], ["SPK_DERVISH", "D31O_DV_01", func() -> void: dervish.emote("wave")]])
	await get_tree().create_timer(1.6, false).timeout
	await hud.fade_to(0.0, 1.0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ31O_DERVIS"), dervish, 1.9)
	while _flat_d(player.global_position, dervish.global_position) > 4.0:
		await get_tree().process_frame
	dervish.emote("nod")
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
				w = Walker.go(dervish, son, 1.7)
		elif dervish.look_target == null:
			dervish.look_target = player
		await get_tree().process_frame
	hud.set_objective("")
	player.face(aksem.global_position + Vector3(0, 1.5, 0))


## İlk doğru işaret bulununca şeyh ve dervişler üç işaretin arasına, kazı yerine yürür
var _seyh_w: Walker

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
		if i == 0:
			_seyh_w = w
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
	player.global_position = Vector3(-35.0, 0.35, -4.5)
	player.face(dervish.global_position + Vector3(0, 1.5, 0))
	await GameState.kurulum_perdesi_kapat()
	if GameState.autotest:
		await hud.fade_to(0.0, 1.0)
	await _seyhe_yuru()
	if GameState.autotest:
		player.frozen = true
		await hud.say("SPK_AKSEMSEDDIN", "D31O_AK_01")
	else:      # şeyhi serbestken dinler; işaretler ve güneş sayacı söz bitince açılır
		await hud.soz_akisi([["SPK_AKSEMSEDDIN", "D31O_AK_01"]], {"konusan": aksem, "menzil": 9.0})
	player.frozen = false
	_isaret_acik = true
	player.odak_yenile()      # söz biterken bir işarete bakıyorsa istemi hemen çıksın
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
		# Yolu kesilen şeyh (oyuncu önünde durdu, taşa takıldı) olduğu yerde kalıyor, bölüm ilerlemiyordu: yeniden yürür;
		# oyuncu işaretin üstünde yirmi saniye beklediyse şeyh nerede olursa olsun kazı başlar
		var bekledi := 0.0
		while _flat_d(player.global_position, DIG) > 2.8 or (_flat_d(aksem.global_position, DIG) > 3.0 and bekledi < 20.0):
			await get_tree().process_frame
			if get_tree().paused:
				continue
			if _flat_d(player.global_position, DIG) <= 2.8:
				bekledi += get_process_delta_time()
			if not is_instance_valid(_seyh_w) and _flat_d(aksem.global_position, DIG) > 3.0:
				_seyh_w = Walker.go(aksem, DIG + Vector3(-1.2, 0, 1.0), 1.35)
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
	dervish.position = Vector3(-21.0, 0.29, -7.6)      # kıyıda kâtibi karşılar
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
	# Döşeme çatı korkuluğunun üstünde, yarısı boşlukta (korkuluğun içine gömülü duruyor, bağlanan direkler duvarın öbür
	# yanında kalıyordu); çatıdan üç basamakla çıkılır
	var kl: Array = []
	for k in 13:
		kl.append([Vector3(0.222, 0.06, 2.6 + r.randf_range(-0.03, 0.12)), pc + Vector3(-1.39 + k * 0.232, -0.032, 0.6), Color("93704a").darkened(r.randf() * 0.25)])
	for k in 4:      # taşıyıcı mertekler: korkuluğa oturur, ucu boşlukta
		kl.append([Vector3(0.12, 0.13, 2.55), pc + Vector3(-1.35 + k * 0.9, -0.125, 0.66), Color("6e5033").darkened(r.randf() * 0.12)])
	kl.append([Vector3(3.0, 0.1, 0.1), pc + Vector3(0, -0.24, 1.6), Color("6e5033")])
	for k in 2:
		var by := lerpf(CATI_Y, pc.y, (k + 1) / 3.0)
		var bz := pc.z - 1.42 + k * 0.34
		kl.append([Vector3(1.1, 0.06, 0.34), Vector3(pc.x + SEREFE_BASAMAK, by - 0.03, bz), Color("8a6844").darkened(r.randf() * 0.15)])
		for sx: float in [-1.0, 1.0]:
			kl.append([Vector3(0.09, by - CATI_Y - 0.06, 0.28), Vector3(pc.x + SEREFE_BASAMAK + sx * 0.46, (by - 0.06 + CATI_Y) * 0.5, bz), Color("6e5033")])
	kl.append([Vector3(3.2, 0.09, 0.1), pc + Vector3(0, 1.2, 1.75), Color("7a5a3a")])
	kl.append([Vector3(3.1, 0.07, 0.08), pc + Vector3(0, 0.62, 1.75), Color("7a5a3a").darkened(0.1)])
	Mutfak.kalaslar(_stage, kl)
	var dk: Array = []
	for k in 3:
		dk.append([pc + Vector3(-1.2 + k * 1.2, -0.05, 1.75), pc + Vector3(-1.2 + k * 1.2, 1.36, 1.75), 0.062])
	for sx: float in [-1.0, 0.0, 1.0]:      # boşluktaki ucu duvara payandalı
		dk.append([pc + Vector3(sx * 1.2, -0.2, 1.66), pc + Vector3(sx * 1.2, -1.75, 0.12), 0.06])
	for sx: float in [-1.0, 1.0]:
		dk.append([pc + Vector3(sx * 1.42, 0.0, 1.75), pc + Vector3(sx * 1.42, 1.25, 1.75), 0.05])
	Mutfak.direkler(_stage, dk, Color("7a5c3e"), 32)


# ================================================================ 3. şerefe iskelesi (1 Haziran sabahı)

var bcity: ByzCity
var _coil: Node3D
var _lash_points: Array = []
var _platform_y := 0.0
const SEREFE_X := 10.4         # Ayasofya'nın ortasından; tırmanılan hattın (merdiven, x 13,3) yanında: çıkan oyuncu döşemenin altına sıkışmaz; küçük kubbenin (x 10,3'e dek) dışında
const CATI_Y := 16.45
const SEREFE_BASAMAK := 0.75   # çatıdan döşemeye çıkan basamakların yeri (döşemenin ortasından)
var _muezzin: Person
var _avlu: Array[Person] = []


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
	_kubbe_katisi()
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
	# Şerefe tahtası: çatı korkuluğunun (üstü 17,05) üstünden dışa taşan 3x2,6 m platform, üç bağ noktası (dikme + kiriş)
	_platform_y = 17.24
	var px := a.x + SEREFE_X
	var pc := Vector3(px, _platform_y, a.z + 16.55)
	Props.solid(_stage, Vector3(3.0, 0.16, 2.6), pc + Vector3(0, -0.08, 0.6), Color.WHITE).get_child(0).visible = false
	for k in 2:
		var by := lerpf(CATI_Y, _platform_y, (k + 1) / 3.0)
		Props.solid(_stage, Vector3(1.1, by - CATI_Y, 0.34), Vector3(px + SEREFE_BASAMAK, (by + CATI_Y) * 0.5, pc.z - 1.42 + k * 0.34), Color.WHITE).get_child(0).visible = false
	# Döşemenin altındaki duvar parçasına tutunulmaz (başı döşemeye dayanıp kalırdı); yanlardan çıkılır
	var perde := Props.solid(_stage, Vector3(3.8, 5.6, 0.06), Vector3(px, 14.1, a.z + 17.09), Color.WHITE)
	perde.get_child(0).visible = false
	perde.set_meta("no_climb", true)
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
	# Müezzin çatıda bekler; avlunun önündeki birkaç kişi o şerefeye çıkınca başını kaldırır, kapılara yürür
	_muezzin = Person.new({"coat": Color("e8e0d0"), "pants": Color("d8d0c0"), "robe": Color("3f5f52"), "hat": "turban", "beard": true, "hair": Color("5a4a3a"), "skin": Color("d8b090")})
	_muezzin.set_meta("gderi_tip", "osm_ulema")
	_muezzin.set_meta("no_talk", true)
	_stage.add_child(_muezzin)
	_muezzin.position = Vector3(a.x + 14.6, CATI_Y, a.z + 13.4)      # açık çatıda (küçük kubbenin içinde duruyordu)
	_muezzin.rotation.y = 0.5
	_muezzin.set_activity("hands_behind")
	_avlu.clear()
	for k in 6:
		var kc := Person.new({"coat": [Color("6a5040"), Color("2e4a7a"), Color("e8e0d0"), Color("7a2a24"), Color("4a5a3a"), Color("5a4a6a")][k], "pants": Color("e8e0d0"),
			"hat": "turban" if k % 3 != 1 else "bork", "beard": k % 2 == 0, "mustache": true, "skin": Color("d0a078")})
		kc.set_meta("gderi_tip", ["osm_sarikli_er", "osm_yeniceri", "osm_isci"][k % 3])
		kc.set_meta("no_talk", true)
		_stage.add_child(kc)
		kc.position = Vector3(a.x + 3.4 + (k % 3) * 2.3 + 0.4 * (k / 3), 0, fz + 4.4 + (k / 3) * 1.5 + 0.35 * (k % 2))
		kc.rotation.y = PI + [0.4, -0.3, -0.5, 0.2, 0.5, -0.2][k]
		kc.set_activity(["sohbet_dinle", "sohbet_el", "hands_behind", "goge_siper", "sohbet_dinle", "arms_folded"][k])
		_avlu.append(kc)
	# Avluda bekleyen cemaat
	var items: Array = []
	# ASCI 44: cemaat dört sıra ızgarada, hepsi aynı duruşta dikiliyordu: konuşan, oturan, kubbeyi gösteren kümeler
	var yz := RandomNumberGenerator.new()
	yz.seed = 3110
	for i in (0 if Scenery.HALK0 else 14):
		var kp := Vector3(a.x - 9.2 + (i % 5) * 4.6 + (1.6 if i / 5 == 1 else 0.0) + yz.randf_range(-0.6, 0.6), 0, fz + 9.4 + (i / 5) * 2.2 + yz.randf_range(-0.25, 0.25))
		if i == 9:      # oyuncunun marangoza yürüdüğü yolun tam ortasında duruyorlardı
			kp.x -= 2.2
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
	var ust_dedi := false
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
			carpenter.global_position = Vector3(px - 0.8, CATI_Y, pc.z - 1.35)      # döşemenin çatı yanındaki kenarını çakar
			carpenter.face_toward(Vector3(px - 0.8, CATI_Y, pc.z))
			carpenter.set_activity("hammer")
			carpenter.give_tool("hammer")
			carpenter.is_hedefi(Vector3(px - 0.8, _platform_y - 0.02, pc.z - 0.66))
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
				# İşaret önce merdivenin üstündeki çatı kenarını, çatıya çıkınca şerefenin basamağını gösterir
				hud.set_objective(tr("UI_OBJ31O_SCAFF") % ceili(left), pc + Vector3(SEREFE_BASAMAK, 1.0, 0.2) if p.y > CATI_Y - 0.4 else Vector3(sx + 0.8, 17.6, a.z + 16.5))
				if p.y > _platform_y - 0.12 and Vector2(p.x - pc.x, p.z - (pc.z + 0.6)).length() < 2.0:
					stage = "lash"
					if not ust_dedi:
						ust_dedi = true
						hud.bark("SPK_TOLGA", "D31O_T_TOP", 4.0)
				if GameState.autotest:
					bot_t += dt
					# Basamak basamak: merdiven 1, iskele, merdiven 2, narteks çatısı, ana çatı (her durak 1 sn)
					var stops := [Vector3(sx - 0.8, 2.0, fz + 2.6), Vector3(sx, 5.35, fz + 1.0), Vector3(sx + 0.8, 8.0, fz + 1.4),
						Vector3(sx, 10.8, fz - 2.0), Vector3(sx, CATI_Y + 0.05, a.z + 15.0), pc + Vector3(0, 0.1, 0.4)]
					var k := mini(int(bot_t / 1.0), stops.size() - 1)
					player.global_position = stops[k]
			"lash":
				# Şerefeden inen oyuncu dengede değil (narteks çatısında yürürken "düşüp" can kaybediyordu)
				# Çatının üstünde de denge yok: önünde korkuluk var
				if not GameState.autotest and (p.y < _platform_y - 0.3 or Vector2(p.x - pc.x, p.z - (pc.z + 0.6)).length() > 2.6):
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
					player.global_position = Vector3(px, 10.8, fz - 2.0)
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
	if not GameState.autotest:
		await _muezzin_cikar(pc)
	await hud.fade_to(1.0, 0.6)


## Çatıdaki yarım kubbelerin katısı görünen kurşun kubbelere uyar. Tek büyük görünmez kutu (x 10,5'e, z 16,4'e dek) boş çatıyı
## ve şerefenin basamağını kapatıyordu: basamağa yürünemiyor, oyuncu korkuluğun üstünden dolanıyordu
func _kubbe_katisi() -> void:
	var orta := _aya() + Vector3(1.25, 18.5, 12.6)
	for b: StaticBody3D in bcity.find_children("*", "StaticBody3D", true, false):
		if b.global_position.distance_to(orta) > 0.1:
			continue
		for c in b.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = true
		for k: Array in [[Vector3(0, 0, 9.0), 8.2, 7.38], [Vector3(6.5, 0, 12.9), 3.8, 3.23], [Vector3(-6.5, 0, 12.9), 3.8, 3.23]]:
			var pts := PackedVector3Array()
			for i in 24:
				var o := TAU * i / 24.0
				var p: Vector3 = k[0] + Vector3(cos(o) * float(k[1]), 0, sin(o) * float(k[2]))
				p.x = maxf(p.x, -8.0)      # güneybatı köşesindeki rampa kulesine taşmaz
				for y: float in [16.0, 21.0]:
					pts.append(_aya() + Vector3(p.x, y, p.z) - b.global_position)
			var kab := ConvexPolygonShape3D.new()
			kab.points = pts
			var cs := CollisionShape3D.new()
			cs.shape = kab
			b.add_child(cs)
		b.set_meta("no_climb", true)
		return


## İşin sonucu: müezzin çatıdan şerefeye çıkar, ellerini kulaklarına götürür; aşağıdakiler başını kaldırır, kapılara yürür.
## Oyuncu serbesttir (üçüncü düğümde ekran hemen kararıyordu, şerefenin işe yaradığı hiç görünmüyordu)
func _muezzin_cikar(pc: Vector3) -> void:
	player.frozen = false
	var yer := func(_x: float, z: float) -> float:
		if z > pc.z - 0.72:
			return _platform_y
		return CATI_Y + (_platform_y - CATI_Y) * clampf((z - (pc.z - 1.62)) / 0.9, 0.0, 1.0)
	_muezzin.set_activity("")
	if player.global_position.y > CATI_Y - 0.5:
		Stage.oyuncu_don(player, _muezzin.global_position + Vector3(0, 1.4, 0), 0.8)
	var dur := pc + Vector3(0.25 if player.global_position.x < pc.x + 0.2 and player.global_position.y > CATI_Y else -0.75, 0, 1.05)
	await Stage.walk_on_ground(_muezzin, Vector3(pc.x + SEREFE_BASAMAK, 0, pc.z - 1.9), yer, 1.7)
	if not is_instance_valid(_muezzin):
		return
	await Stage.walk_on_ground(_muezzin, Vector3(pc.x + SEREFE_BASAMAK, 0, pc.z - 0.4), yer, 1.3)
	await Stage.walk_on_ground(_muezzin, dur, yer, 1.3, dur + Vector3(0, 0, 4.0))
	if not is_instance_valid(_muezzin) or not is_instance_valid(player):
		return
	Crowd.look_at_event(_avlu, _muezzin, 0.0, 0.5)
	var kulak := func(sag: float) -> Vector3: return _muezzin.global_position + Vector3(0, 1.62, 0) + _muezzin.global_basis.x * 0.15 * sag + _muezzin.global_basis.z * 0.05
	Stage.reach(_muezzin, kulak.call(1.0), 6.0)
	Stage.reach(_muezzin, kulak.call(-1.0), 6.0, true)
	await get_tree().create_timer(1.8, false).timeout
	var a := _aya()
	for k in _avlu.size():      # iki dış kapıdan içeri
		var kc := _avlu[k]
		kc.look_target = null
		kc.set_activity("")
		var kapi := Vector3(a.x + (5.0 if k % 3 < 2 else 10.0) + 0.4 * (k % 2), 0, a.z + 23.0)
		(func() -> void:
			await get_tree().create_timer(0.25 * k, false).timeout
			if is_instance_valid(kc):
				await Walker.go(kc, kapi, 1.4).arrived
			if is_instance_valid(kc):
				Walker.go(kc, kapi + Vector3(0, 0, -4.2), 1.3)).call()
	await get_tree().create_timer(3.6, false).timeout
	player.frozen = true


var _coil_taken := false
var wrap_t := 0.0
var _rings: Array = []


func _wrap_ring(lp: Vector3, n: int) -> void:
	var r := Props.ring(_stage, 0.07, 0.1, lp + Vector3(0, 0.55 + n * 0.12, 0), Color("b89a6a"))
	_rings.append(r)


# ================================================================ 4. hasır ve saf (1 Haziran öğle)

var _mat_slots: Array = []         # [konum, Node3D (hayalet), serildi mi, biri mi seriyor, serili hasır]
var _rulo_kalan := 0
var _yardimcilar: Array[Person] = []   # hasır seren iki derviş: işin yarısı onların
var _alay: Array[Person] = []          # Sultan, imam, vezir: avluda bekler, kare çekilince kapıdan yürüyüp yerlerine geçer
var _nef_ip := Vector3.ZERO            # kıble ipinin ortası


## Nef: ipin gösterdiği yöne göre nokta. enine: saf boyunca (sağa +), geri: kıblenin tersine (arkaya +)
func _saf_yeri(enine: float, geri: float) -> Vector3:
	var q := deg_to_rad(QIBLA_DEG)
	return Vector3(_nef_ip.x, 0, _nef_ip.z) + Vector3(cos(q), 0, sin(q)) * enine + Vector3(-sin(q), 0, cos(q)) * geri


## Safa giden yol: ortadaki geçitten girilir, iki sıranın arasındaki boşluktan yürünür, yerine arkadan basılır (oturanların
## içinden düz gidenler araya sıkışıp geçidin ortasına oturuyordu)
func _sira_yolu(hedef: Vector3) -> Array:
	var q := deg_to_rad(QIBLA_DEG)
	var d := hedef - _nef_ip
	var en := d.dot(Vector3(cos(q), 0, sin(q)))
	var geri := d.dot(Vector3(-sin(q), 0, cos(q)))
	if geri > 3.4:      # hasırların gerisindeki cemaat: yeri kapıdan düz görülerek seçildi
		return [hedef]
	var yol := [_saf_yeri(0, 7.2), _saf_yeri(0, geri + 1.12)]
	if absf(en) > 0.5:
		yol.append(_saf_yeri(en, geri + 1.12))
	return yol + [hedef]


## Kapı dibinde çıkarılmış pabuçlar: sivri burunlu deri yemeni, çiftler hafif dağınık (tek çoklu ağ)
func _pabuclar(yer: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H := 14
	var S := 12
	# kesitler topuktan (-z) buruna (+z): [z, yarım en, boy]
	var kes := func(t: float) -> Array:
		var z := lerpf(-0.13, 0.15, t)
		var en := 0.034 + 0.014 * sin(clampf(t * 1.25, 0.0, 1.0) * PI) if t < 0.8 else lerpf(0.0425, 0.004, pow((t - 0.8) / 0.2, 1.4))
		var h := lerpf(0.062, 0.05, clampf(t / 0.45, 0.0, 1.0)) if t < 0.45 else lerpf(0.05, 0.016, (t - 0.45) / 0.55)
		return [z, en, h, 0.03 * pow(maxf(0.0, (t - 0.82) / 0.18), 2.0)]
	for i in H + 1:
		var c: Array = kes.call(float(i) / H)
		for k in S + 1:
			var a := TAU * k / S
			var x := cos(a) * float(c[1])
			var y := float(c[3]) + maxf(0.0, 0.5 + 0.5 * sin(a) * 1.15) * float(c[2])
			var ic := i > 1 and i < 7 and sin(a) > 0.55      # ayağın girdiği ağız: içeri çökük, koyu
			if ic:
				y -= 0.034 * smoothstep(0.55, 0.85, sin(a))
			st.set_color(Color(0.16, 0.12, 0.1) if ic else (Color(0.45, 0.4, 0.36) if sin(a) < -0.6 else Color.WHITE))
			st.add_vertex(Vector3(x, y, float(c[0])))
	for i in H:
		for k in S:
			var a := i * (S + 1) + k
			for q: int in [a, a + S + 1, a + 1, a + 1, a + S + 1, a + S + 2]:
				st.add_index(q)
	st.generate_normals()
	var r := RandomNumberGenerator.new()
	r.seed = 3121
	var xf: Array = []
	var rk: Array = []
	for p: Vector3 in yer:
		var yon := PI * 0.5 * signf(p.x - _aya().x) + r.randf_range(-0.3, 0.3)      # burunları duvara
		var renk: Color = [Color("8a5a32"), Color("a8402e"), Color("c89a4a"), Color("5a4030")][r.randi() % 4]
		for sx: float in [-1.0, 1.0]:
			var b := Basis(Vector3.UP, yon + r.randf_range(-0.12, 0.12))
			xf.append(Transform3D(b, p + b * Vector3(sx * 0.055, 0, r.randf_range(-0.03, 0.03))))
			rk.append(renk.darkened(r.randf() * 0.12))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.75
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := Scenery.scatter(_stage, st.commit(), xf, rk, m)
	mi.name = "Pabuclar"
	mi.set_meta("no_walk", true)


## Oyuncunun görmediği bir doğuş yeri: avluda, narteksin dış ayaklarının ardı (gelenler kapının iç yanında yoktan beliriyordu)
func _gizli_dogus() -> Vector3:
	var a := _aya()
	var kam := player.camera
	var uzay := get_world_3d().direct_space_state
	var ilk := randi() % 4
	for k in 4:
		var p := a + Vector3([-2.6, 13.2, -7.6, 7.5][(ilk + k) % 4], 0.0, 23.2)
		var gorur := false
		for hy: float in [0.3, 1.1, 1.75]:
			var n := p + Vector3(0, hy, 0)
			if kam.is_position_in_frustum(n) and uzay.intersect_ray(PhysicsRayQueryParameters3D.create(kam.global_position, n, 1, [player.get_rid()])).is_empty():
				gorur = true
		if not gorur:
			return p
	return Vector3.INF


## Avludan nefteki yerine: dış kapı, narteks, iç kapı (hasır yığını x 4'te: sağ kapıya yanından gelinir)
func _nef_yolu(p: Vector3, hedef: Vector3) -> Array:
	var a := _aya()
	var x := p.x - a.x
	if x > 5.0:
		return [a + Vector3(10.0, 0, 22.6), a + Vector3(9.6, 0, 18.7), a + Vector3(5.6, 0, 17.8), a + Vector3(4.7, 0, 15.6)]
	if x < -4.0:
		return [a + Vector3(-5.0, 0, 22.6), a + Vector3(-4.6, 0, 18.4), a + Vector3(-4.4, 0, 15.6)]
	var y := clampf(hedef.x - a.x, -0.8, 0.8)
	return [a + Vector3(-0.6, 0, 22.6), a + Vector3(y * 0.6, 0, 18.4), a + Vector3(y, 0, 15.4)]


func _yuru_yol(p: Person, yol: Array, hiz: float) -> void:
	for d: Vector3 in yol:
		if not is_instance_valid(p):
			return
		await Walker.go(p, d, hiz).arrived
		if _kamet:      # olduğu yerde saf tuttu
			return


## Kamette hâlâ yürüyen, olduğu yerde kıbleye döner ve saf tutar (karışık yönlere bakıp dikiliyorlardı)
func _oldugun_yerde(p: Person) -> void:
	for w in _stage.get_children():
		if w is Walker and (w as Walker).person == p:
			(w as Walker)._goal_t = 0.0
	p.look_target = null
	p.set_meta("no_chat", true)
	p.set_meta("safta", true)
	var y0 := p.rotation.y
	p.create_tween().tween_method(func(u: float) -> void: p.rotation.y = lerp_angle(y0, PI - deg_to_rad(QIBLA_DEG), u), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)


## Cemaatten biri: görünmeyen yerde doğar, kapıdan girip yerine yürür, oturur
func _gelen(p: Person, hedef: Vector3, hiz: float) -> void:
	_rows.append(p)
	p.visible = false
	var yer := _gizli_dogus()
	while yer == Vector3.INF or Unclip.crowded(p, yer, 0.7):
		await get_tree().create_timer(0.4, false).timeout
		if not is_instance_valid(p):
			return
		if _kamet:      # saflar durdu: artık girmez
			_rows.erase(p)
			p.queue_free()
			return
		yer = _gizli_dogus()
	p.global_position = yer
	p.visible = true
	await _yuru_yol(p, _nef_yolu(yer, hedef) + _sira_yolu(hedef), hiz)
	if is_instance_valid(p) and not p.has_meta("safta"):
		_safa_otur(p, hedef)


func _safa_otur(p: Person, hedef: Vector3) -> void:
	var at := Vector3(hedef.x, p.global_position.y, hedef.z)
	if not Unclip.in_solid(p, at) and not Unclip.crowded(p, at, 0.45):
		p.global_position = at
	p.look_target = null
	p.set_meta("no_chat", true)      # safta yanındakiyle sohbete dönmez
	p.rotation.y = PI - deg_to_rad(QIBLA_DEG)      # yüzü ipin gösterdiği yöne; kamette saflarla kalkar
	if _kamet:      # sonradan varan ayakta, yüzü kıbleye (son adımın yönü gövdeyi geri çeviriyordu)
		_oldugun_yerde(p)
	else:
		p.set_meta("safta", true)
		p.set_activity("sit_ground")


## Hasır yerine serildi: hayalet kalkar, üstüne bir saf yürüyerek gelir, oturur
func _serildi(i: int, say := true) -> void:
	_mat_slots[i][2] = true
	(_mat_slots[i][1] as Node3D).visible = false
	if say:
		mats_done += 1
	for k in 3:
		_saf_kisi(k, _mat_slots[i][0], not say)


## Sekiz hasırın yarısı dervişlerin: yığından alır, taşır, ipe göre serer (aynı taşıma sekiz kez oyuncunundu)
func _yardimci(p: Person, gec: float) -> void:
	await get_tree().create_timer(gec, false).timeout
	var yigin := _aya() + Vector3(5.5, 0, 18.7)
	for _tur in 2:
		if not is_instance_valid(p) or phase != "mats" or _rulo_kalan <= 0:
			break
		await _yuru_yol(p, [_aya() + Vector3(4.9, 0, 15.6), yigin] if p.global_position.z < _aya().z + 15.0 else [yigin], 1.5)
		if not is_instance_valid(p) or phase != "mats" or _rulo_kalan <= 0:
			break
		_rulo_kalan -= 1
		if not _rulolar.is_empty():
			(_rulolar.pop_back() as Node3D).visible = false
		p.set_activity("lean_down")
		await get_tree().create_timer(0.7, false).timeout
		p.set_activity("")
		var ru := Hasir.rulo(1.2, 0.17, 31 + _tur)
		p.add_child(ru)
		ru.position = Vector3(0, 1.02, 0.36)
		Stage.grip_hold(p, ru, [Vector3(-0.3, -0.1, 0.02), Vector3(0.3, -0.1, 0.02)])
		var i := -1
		var onun := _next_slot() if is_instance_valid(_carry_mat) else -1      # oyuncunun hasırla yürüdüğü yer onun
		for k in MATS:
			if not bool(_mat_slots[k][2]) and not bool(_mat_slots[k][3]) and k != _active_slot and k != onun:
				i = k
				break
		if i >= 0:
			_mat_slots[i][3] = true
			var c: Vector3 = _mat_slots[i][0]
			var sy := _sira_yolu(Vector3(c.x, 0, c.z))
			await _yuru_yol(p, [_aya() + Vector3(4.6, 0, 15.4)] + sy.slice(0, sy.size() - 1), 1.45)
			if not is_instance_valid(p):
				return
		Stage.grip_release(p)
		ru.queue_free()
		if i < 0 or phase != "mats":
			break
		p.rotation.y = PI - deg_to_rad(QIBLA_DEG)
		p.set_activity("lean_down")
		var m: MeshInstance3D = Hasir.serili(2.6, 1.2, i + 1)
		_stage.add_child(m)
		m.global_position = (_mat_slots[i][0] as Vector3) + Vector3(0, 0.005, 0)
		m.rotation.y = -deg_to_rad(QIBLA_DEG)
		m.scale = Vector3(0.1, 1.0, 1.0)
		_mat_slots[i][4] = m
		(_mat_slots[i][1] as Node3D).visible = false
		var tw := m.create_tween()
		tw.tween_property(m, "scale", Vector3.ONE, 1.0)
		await tw.finished
		if not is_instance_valid(p):
			return
		p.set_activity("")
		if phase == "mats" and not bool(_mat_slots[i][2]):
			_serildi(i)
	if is_instance_valid(p):      # işi biten ön safın ucuna geçer
		p.set_activity("")
		var yer := _saf_yeri([6.4, 7.2][_yardimcilar.find(p) % 2], -0.2)
		_rows.append(p)
		await _yuru_yol(p, [_saf_yeri(6.8, 0.95), yer], 1.4)
		if is_instance_valid(p):
			_safa_otur(p, yer)


## Eğri sabitlenen hasır: derviş gelip ipe göre düzeltir, ondan sonra sayılır (süre bu arada işler)
func _duzelt(m: Node3D, i: int) -> void:
	_mat_slots[i][3] = true
	var c: Vector3 = _mat_slots[i][0]
	while _derv_mesgul:      # bir önceki eğri hasır bitsin: iki yürüyüş dervişi ters yönlere çekiyordu
		await get_tree().process_frame
		if not is_instance_valid(m) or phase != "mats":
			return
	_derv_mesgul = true
	dervish.look_target = null
	if not await _derv_yuru([Vector3(c.x, 0, c.z) + (_saf_yeri(0, -1.1) - _saf_yeri(0, 0))], 1.8) or not is_instance_valid(m) or phase != "mats":
		_derv_mesgul = false
		return
	dervish.face_toward(c)
	dervish.set_activity("lean_down")
	var tw := m.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(m, "rotation:y", deg_to_rad(-QIBLA_DEG), 0.8).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_derv_mesgul = false
	if not is_instance_valid(dervish):
		return
	dervish.set_activity("")
	if phase == "mats" and not bool(_mat_slots[i][2]):
		_serildi(i)
		if await _derv_yuru([_saf_yeri(-1.6, -3.4)], 1.5) and phase == "mats":
			dervish.look_target = player


var _derv_is := 0
var _derv_w: Walker
var _derv_mesgul := false

## Dervişin yürüyüşü: yenisi başlayınca eskisi bırakılır. Yolu kendisi bitirdiyse true
func _derv_yuru(yol: Array, hiz: float) -> bool:
	_derv_is += 1
	var no := _derv_is
	if is_instance_valid(_derv_w):
		_derv_w.queue_free()
	for d: Vector3 in yol:
		if not is_instance_valid(dervish):
			return false
		var w := Walker.go(dervish, d, hiz)
		_derv_w = w
		while is_instance_valid(w) and not w.is_queued_for_deletion():
			await get_tree().process_frame
		if no != _derv_is:
			return false
	return is_instance_valid(dervish)


## Sultan ile yanındakiler: ön safın ortasında ayrılmış seccade, imam safın önünde, vezir Sultan'ın ardında. İmamın kim
## olduğu söylenmez (Nihat: "kimin okuduğu kesin değil")
func _alay_kur() -> void:
	_alay.clear()
	var s := Person.new(PortraitLooks.LOOKS["SPK_FATIH"])
	s.set_meta("spk", "SPK_FATIH")
	var im := Person.new({"coat": Color("ece6d6"), "pants": Color("d8d0c0"), "robe": Color("3a5a4a"), "hat": "turban", "beard": true, "hair": Color("8a8a84"), "skin": Color("d0a880")})
	im.set_meta("gderi_tip", "osm_ulema")
	var v := Person.new({"coat": Color("4a3a6a"), "pants": Color("e8e0d0"), "robe": Color("5a4a7a"), "hat": "vizier", "beard": true, "mustache": true, "skin": Color("d0a078")})
	v.set_meta("gderi_tip", "osm_vezir")
	for p: Person in [s, im, v]:
		p.set_meta("no_talk", true)
		p.set_meta("no_chat", true)
		_stage.add_child(p)
		p.global_position = _aya() + Vector3([-2.6, -3.3, -2.0][_alay.size()], 0, [23.6, 24.4, 24.6][_alay.size()])      # kapıların arasındaki duvarın ardı
		p.visible = false
		_alay.append(p)
	# Ayrılmış yer: tek kişilik seccade
	Kir.yer_bezleri(_stage, [[_saf_yeri(0, -0.2) + Vector3(0, 0.045, 0), PI - deg_to_rad(QIBLA_DEG), Vector2(0.72, 1.15), Color("7a2430")]], 3122)


func _alay_gelsin() -> void:
	var yer: Array = [_saf_yeri(0, -0.2), _saf_yeri(0, -2.5), _saf_yeri(0, 1.55)]
	for k in 3:
		(func(p: Person, hedef: Vector3) -> void:
			await get_tree().create_timer([1.0, 0.0, 2.6][k], false).timeout
			if not is_instance_valid(p):
				return
			p.visible = true
			var ofs := Vector3([0.0, -0.75, 0.55][k], 0, 0)
			var yol := [_aya() + Vector3(0, 0, 22.2) + ofs, _aya() + Vector3(0, 0, 15.0) + ofs, _saf_yeri(0, 7.0) + ofs * 0.3, _saf_yeri(0, 4.0)]
			if k < 2:      # imam ile Sultan safların sağ yanından öne geçer: orta geçit yerine giden cemaatin
				yol = [yol[0], yol[1], _aya() + Vector3(5.5, 0, 8.6), _aya() + Vector3(7.4, 0, 3.6), _saf_yeri(6.8, -1.55), _saf_yeri(0.4, -1.55)]
				if k == 1:
					yol.pop_back()
			await _yuru_yol(p, yol + [hedef], [1.6, 1.8, 1.6][k])
			for _d in 6:      # yerinin önünden biri geçiyordu: bekler, yerine öyle geçer
				if _kamet or not is_instance_valid(p) or _flat_d(p.global_position, hedef) < 0.3:
					break
				await get_tree().create_timer(0.6, false).timeout
				await _yuru_yol(p, [hedef], 1.2)
			if not is_instance_valid(p):
				return
			if k == 1:      # hatip cemaate döner
				p.rotation.y = -deg_to_rad(QIBLA_DEG)
				p.set_meta("yerinde", true)
			else:
				_rows.append(p)
				_safa_otur(p, hedef)).call(_alay[k], yer[k])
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
	_nef_ip = rope_c
	var rope := Props.cyl(_stage, 0.012, 14.0, rope_c + Vector3(0, 0.10, 0), Color("c8262f"), Vector3(90, -QIBLA_DEG, 0), 6)      # iki çivi arasında gergin ip
	rope.material_override = Props.mat(Color("c8262f"), 0.4, false, "", false)
	var civiler: Array[Node3D] = []
	for sgn: float in [-1.0, 1.0]:
		civiler.append(Props.cyl(_stage, 0.03, 0.2, rope_c + Vector3(sin(-q) * 7.0 * sgn, 0.06, cos(q) * 7.0 * sgn), Color("6a6a6a"), Vector3.ZERO, 6))
	# Hasır yerleri: ipe dik sıralar (iki sıra x dört), hayalet dikdörtgen. Önce ön saf serilir ve dolar (arka sıra önce
	# dolunca öne gidenler ortadaki geçitte tıkanıyor, kamette dokuz kişi ortada karışık duruyordu)
	var across := Vector3(cos(q), 0, sin(q))          # ipe dik (saf yönü)
	var along := Vector3(-sin(q), 0, cos(q))
	for i in MATS:
		var row := i / 4
		var col := i % 4
		var c := rope_c + across * (-4.5 + col * 3.0) + along * (-0.2 + row * 2.2)
		var ghost := Props.box(_stage, Vector3(2.6, 0.02, 1.2), c + Vector3(0, 0.02, 0), Color(1, 1, 1, 0.25), Vector3(0, -QIBLA_DEG, 0))
		ghost.material_override = Props.mat(Color(1, 1, 1, 0.22), 0.2, true, "", false)
		_mat_slots.append([c, ghost, false, false, null])
		Props.interactable(_stage, "slot_%d" % i, Vector3(2.4, 1.0, 1.6), c + Vector3(0, 0.4, 0))
	# Narteks'te rulolar
	var pile := a + Vector3(4.0, 0.0, 19.2)
	_rulolar.clear()
	_rulo_kalan = MATS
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
	_alay_kur()
	var pb: Array = []
	for k in 15:      # iç kapıların iki yanında, duvar dibinde
		pb.append(a + Vector3([-6.6, -2.9, 2.4, 6.9][k % 4] + 0.0, 0.05, 15.45 - 0.34 * (k / 4)) + Vector3(0.26 * (k % 3) - 0.2, 0, 0.05 * (k % 2)))
	_pabuclar(pb)
	_yardimcilar.clear()
	for k in (0 if GameState.autotest else 2):
		var yd := Person.new({"coat": Color("7a6a50"), "pants": Color("4a4038"), "robe": [Color("7a6a50"), Color("5e5a4a")][k], "hat": "turban", "beard": k == 0, "skin": Color("d8b090")})
		yd.set_meta("gderi_tip", "osm_dervis")
		yd.set_meta("no_talk", true)
		_stage.add_child(yd)
		yd.global_position = a + Vector3(5.6 + k * 0.9, 0, 14.4 - k * 0.7)
		yd.face_toward(a + Vector3(4.6, 0, 16.0))
		_yardimcilar.append(yd)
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
		# Hasırı taşırken dinlenir. Derviş sözünü bitirince ipin ucuna, safların önüne yürür; oradan bakıp düzeltir
		hud.soz_akisi([["SPK_DERVISH", "D31O_DV_02"], ["SPK_TOLGA", "D31O_T_05", func() -> void:
			dervish.look_target = null
			if _derv_mesgul:      # oyuncu ilk hasırı eğri serdi bile: derviş onun başında
				return
			if await _derv_yuru([_saf_yeri(-2.9, 4.0), _saf_yeri(-3.0, -1.5), _saf_yeri(-1.6, -3.4)], 1.6) and phase == "mats":
				dervish.look_target = player]])
		for k in _yardimcilar.size():
			_yardimci(_yardimcilar[k], 3.5 + k * 9.0)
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
	mats_ok = mats_done >= MATS
	if is_instance_valid(_carry_mat):
		_carry_mat.queue_free()
	player.free_hold = Vector3.INF
	player.frozen = true
	if not mats_ok:      # "Kalanları biz serdik": kısa kararmada boş yerlere hasır serilir (saydam dikdörtgenler kalıyordu)
		await hud.fade_to(1.0, 0.5)
		for i in MATS:
			if bool(_mat_slots[i][2]):
				continue
			var m: Node3D = _mat_slots[i][4] if is_instance_valid(_mat_slots[i][4]) else null
			if m == null and i == _active_slot:
				m = _active_mat
			if m == null:
				m = Hasir.serili(2.6, 1.2, i + 1)
				_stage.add_child(m)
				m.global_position = (_mat_slots[i][0] as Vector3) + Vector3(0, 0.005, 0)
			m.scale = Vector3.ONE
			m.rotation.y = deg_to_rad(-QIBLA_DEG)
			_serildi(i, false)
		for ru: Node3D in _rulolar:
			ru.visible = false
		if not GameState.autotest:
			_derv_is += 1      # hasır düzeltmeye gidiyorsa yürüyüşü kesilir
			if is_instance_valid(_derv_w):
				_derv_w.queue_free()
			dervish.set_activity("")
			var on := -player.global_transform.basis.z
			dervish.global_position = Person.clear_spot(get_tree(), player.global_position - Vector3(0, 0.05, 0) + Vector3(on.x, 0, on.z).normalized() * 2.2, dervish, 0.5, player.camera.global_position)
			dervish.face_toward(player.global_position)
		await get_tree().create_timer(0.6 if not GameState.autotest else 0.05, false).timeout
		await hud.fade_to(0.0, 0.6)
		await hud.say("SPK_DERVISH", "D31O_DV_FIXED")
	_active_mat = null
	_active_slot = -1
	rope.material_override = Props.mat(Color("c8262f"), 0.4, false, "", false)
	# Kıbleyi öğreten derviş de safa girer: ön safın ucu (namazda oturan Tolga'nın önünde, ona dönük ayakta duruyordu)
	var dyer := _saf_yeri(-6.4, -0.2)
	_rows.append(dervish)
	(func() -> void:
		dervish.look_target = null
		if GameState.autotest:
			dervish.global_position = dyer
		else:
			await _derv_yuru([_saf_yeri(-6.6, 3.0), dyer] if dervish.global_position.distance_to(dyer) > 5.5 and dervish.global_position.z > a.z + 1.0 else [dyer], 1.6)
		if is_instance_valid(dervish):
			_safa_otur(dervish, dyer)).call()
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
	# Saflar doldu: ip toplanır, Sultan kapıdan girip ayrılmış yerine yürür
	rope.create_tween().tween_property(rope, "scale:y", 0.01, 0.8)
	for cv: Node3D in civiler:
		cv.create_tween().tween_property(cv, "scale", Vector3.ONE * 0.01, 0.8)
	if GameState.autotest:
		for k in 3:
			_alay[k].visible = true
			_alay[k].global_position = _saf_yeri(0, [-0.2, -2.5, 1.55][k])
			if k != 1:
				_rows.append(_alay[k])
				_safa_otur(_alay[k], _alay[k].global_position)
			else:
				_alay[k].rotation.y = -q
	else:
		_alay_gelsin()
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
	# Hutbe, Sultan ve hatip yerlerine varınca (üç kişi yürürken okunmaz)
	var bk := 0.0
	while not GameState.autotest and bk < 45.0 and not (_alay[0].has_meta("safta") and _alay[1].has_meta("yerinde")):
		await get_tree().process_frame
		bk += get_process_delta_time()
	_alay[1].set_activity("sohbet_el")
	await hud.say("SPK_NIHAT", "D31O_N_KHUTBE")
	# Yolda olan cemaat yerini alsın (en çok sekiz saniye)
	bk = 0.0
	while not GameState.autotest and bk < 8.0 and _rows.any(func(r): return is_instance_valid(r) and (r as Person).visible and not (r as Person).has_meta("safta")):
		await get_tree().process_frame
		bk += get_process_delta_time()
	# Hatip kıbleye döner: artık safların önündeki imam
	_alay[1].set_activity("")
	var im_y := _alay[1].rotation.y
	_alay[1].create_tween().tween_method(func(u: float) -> void: _alay[1].rotation.y = lerp_angle(im_y, PI - q, u), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	# G37: yalnız yerine varıp oturmuş olanlar kalkar ve rükûya eğilir. Hâlâ yürüyene de gövde eğimi verilince bacakları
	# bebeğe geçiyor, ayakları yerde süzülüyordu; varan ayakta kalır (_kamet)
	_kamet = true
	for r in _rows:
		if is_instance_valid(r) and (r as Person).has_meta("safta"):
			(r as Person).set_activity("")
			(r as Person).rotation.y = PI - q
		elif is_instance_valid(r) and (r as Person).visible and _flat_d((r as Person).global_position, _nef_ip) < 9.0:
			_oldugun_yerde(r)
	if az.rig:      # yanındaki azap da saflarla kalkar
		az.set_activity("")
		az.rotation.y = PI - q
		az.set_meta("safta", true)
		_rows.append(az)
	await get_tree().create_timer(1.6, false).timeout
	# Önce imam eğilir, saflar ardından birlikte
	var irig := _alay[1].rig
	if irig:
		irig.lock += 1
		var iw := _alay[1].create_tween()
		iw.tween_property(irig, "bel_egim", 1.35, 0.9).set_trans(Tween.TRANS_SINE)
		iw.tween_interval(2.0)
		iw.tween_property(irig, "bel_egim", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.5, false).timeout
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
		if not bool(_mat_slots[i][2]) and not bool(_mat_slots[i][3]):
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
	w.global_position = a + Vector3(0, 0, 15.4)      # yer seçerken kapının içinden bakılır; doğuş _gelen'de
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
	w.global_position = a + Vector3(0, 0, 40.0)
	_gelen(w, to, 1.4)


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
	var m := _active_mat
	var egri := absf(_mat_yaw) > 4.0
	(_mat_slots[i][1] as Node3D).visible = false
	_mat_slots[i][4] = m
	mat_err_sum += absf(_mat_yaw)
	_active_mat = null
	_active_slot = -1
	_mat_yaw = 0.0
	player.frozen = false
	if egri and not GameState.autotest:
		_duzelt(m, i)
		return
	if not egri:
		hud.bark("SPK_DERVISH", "D31O_DV_OK", 2.0)
	_serildi(i)


## Safın k. kişisi. HIZ: üçü aynı karede kurulup giydirilince oyun her hasırda takılıyordu; ilki hemen, öbür ikisi sonraki
## iki karede doğar (sıra ve yerler aynı).
func _saf_kisi(k: int, c: Vector3, hazir := false) -> void:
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
	var dst := Vector3(c.x, 0, c.z) + across * (-0.8 + k * 0.8)
	var ic := (c - _nef_ip).dot(across)
	if absf(ic) < 2.0:      # ortadaki geçide komşu hasır: Sultan ile imam geçsin diye içten yer bırakılır
		dst = Vector3(c.x, 0, c.z) + across * signf(ic) * (-0.4 + k * 0.7)
	if hazir:      # kararmada: yerinde oturuyor
		pr.global_position = dst
		_rows.append(pr)
		_safa_otur(pr, dst)
		return
	pr.global_position = _aya() + Vector3(k, 0, 40.0)
	_gelen(pr, dst, 1.65)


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
			if id == "mats" and not _carry_mat and _rulo_kalan > 0:
				k = "UI_PROMPT31O_MAT"
			elif id.begins_with("slot_") and _carry_mat and not bool(_mat_slots[int(id.trim_prefix("slot_"))][2]) and not bool(_mat_slots[int(id.trim_prefix("slot_"))][3]):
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
				if _rulo_kalan <= 0:
					return
				_rulo_kalan -= 1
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
				if bool(_mat_slots[i][2]) or bool(_mat_slots[i][3]):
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
