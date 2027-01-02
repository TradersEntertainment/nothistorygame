extends Node3D
## Bölüm 4 — İlk Gece (Tolga · 22 Nisan 1453, gece). CHAPTERS Bölüm 4, GDD §9.3–9.4.
##
## Bölüm 2'nin sonucuna göre iki yol:
##   4a · Ordugâh (2.1, 2.4: esir çadırından; 2.2: pazar tezgâhının altından başlar).
##        Çıkıştaki Hasan ile Hüseyin arada bir "kim kim" tartışmasına dalar. Tartışırken
##        siperden sipere geçip çık (4a.1), yakalanınca bir eşyayla atlat (☕ 🧊 📦 → 4a.2),
##        iki kez yakalanırsan bulaşığa verilirsin (4a.3).
##   4b · Deniz surları (2.3: zincirden). Kütüklerde denge, surdan Niko'nun fırlattığı
##        tavuk/çuval/kalkanlardan kaç, dördüncü tavuk peşine takılır (Sinerji). Kapıda fes
##        kararı: fesli "Türk casusu" (4b.1), fessiz "Frenk tüccarı" (4b.2); denizde
##        düşersen sabahı hücrede beklersin (4b.3).
## Sonunda Perde I kapanışı: tepede Nihat belirir, daktilosuna "Anomali tespit edildi." yazar.
## Bölüm 2.4'te zincirde kayıp Haliç'e düşen Tolga (wet) çadırda hâlâ ıslaktır; nöbetçiler fark eder.
##   --autotest[=item|caught|market|chain|nofez|fall|fez|wet]

const Mutfak := preload("res://scripts/level/mutfak.gd")
const DON := preload("res://scripts/level/donanma.gd")
const Kapanis := preload("res://scripts/level/kapi_kapanis.gd")
const KolaTunek := preload("res://scripts/npc/kola_tunek.gd")
const Yakalanma := preload("res://scripts/level/yakalanma.gd")
const AcikYer := preload("res://scripts/level/acik_yer.gd")
const IlkKullanim := preload("res://scripts/level/ilk_kullanim.gd")
const WATCH_TIME := 5.5
const ARGUE_TIME := 4.2
const VIEW_RANGE := 8.5
const VIEW_ANGLE := 50.0
const WORKING_ITEMS := ["thermos", "cube", "tape"]
const CALMING_ITEMS := ["chickpeas", "cologne"]
## Nöbetçilerin eşya tepkileri (ITEM_REACTIONS §2).
const GUARD_REACTIONS := {
	"phone": [["SPK_HASAN", "D4A_ITEM_PHONE_1"], ["SPK_HUSEYIN", "D4A_ITEM_PHONE_2"], ["SPK_HASAN", "D4A_ITEM_PHONE_3"]],
	"lighter": [["SPK_HASAN", "D4A_ITEM_LIGHTER_1"], ["SPK_HUSEYIN", "D4A_ITEM_LIGHTER_2"]],
	"book": [["SPK_HASAN", "D4A_ITEM_BOOK_1"], ["SPK_HUSEYIN", "D4A_ITEM_BOOK_2"], ["SPK_HASAN", "D4A_ITEM_BOOK_3"], ["SPK_HUSEYIN", "D4A_ITEM_BOOK_4"]],
	"chickpeas": [["SPK_HASAN", "D4A_ITEM_CHICKPEAS_1"], ["SPK_HUSEYIN", "D4A_ITEM_CHICKPEAS_2"]],
	"powerbank": [["SPK_HASAN", "D4A_ITEM_POWERBANK_1"], ["SPK_HUSEYIN", "D4A_ITEM_POWERBANK_2"], ["SPK_HASAN", "D4A_ITEM_POWERBANK_3"]],
	"tape": [["SPK_HUSEYIN", "D4A_ITEM_TAPE_1"], ["SPK_TOLGA", "D4A_ITEM_TAPE_2"], ["SPK_HASAN", "D4A_ITEM_TAPE_3"]],
	"thermos": [["SPK_GUARDS", "D4A_ITEM_THERMOS_1"], ["SPK_GUARDS", "D4A_ITEM_THERMOS_2"]],
	"selfie": [["SPK_HASAN", "D4A_ITEM_SELFIE_1"], ["SPK_HUSEYIN", "D4A_ITEM_SELFIE_2"], ["SPK_HASAN", "D4A_ITEM_SELFIE_3"]],
	"cologne": [["SPK_HASAN", "D4A_ITEM_COLOGNE_1"], ["SPK_HUSEYIN", "D4A_ITEM_COLOGNE_2"]],
	"cube": [["SPK_HASAN", "D4A_ITEM_CUBE_1"], ["SPK_HUSEYIN", "D4A_ITEM_CUBE_2"], ["SPK_HASAN", "D4A_ITEM_CUBE_3"]],
}
const ITEM_EMOJI_KEY := {"phone": "PHONE", "lighter": "LIGHTER", "book": "BOOK", "chickpeas": "CHICKPEAS",
	"powerbank": "POWERBANK", "tape": "TAPE", "thermos": "THERMOS", "selfie": "SELFIE", "cologne": "COLOGNE", "cube": "CUBE",
	"fez": "FEZ"}

var camp: Camp
var walls: SeaWalls
var player: Player
var hud: Hud
var branch := "4a"
var start := "tent"         # tent, market, chain
var _wet_noted := false     # Bölüm 2.4'te Haliç'e düşen Tolga'nın ıslaklığı nöbetçilerin gözüne çarptı
var phase := "intro"
var _outcome := ""
var catches := 0
var hits := 0
var _guard_t := 0.0
var _arguing := false
var _argue_idx := 0
var _busy := false
var _tilt := 0.0
var _isinma := false              # 4b: açılış sözü sürüyor; Tolga zincirin başında durur, ibre çalışır, düşülmez
var _tilt_v := 0.0
var _chain_s := 0.0
var _throw_t := 0.0
var _throws := 0
var _chickens := 0
const SON_ATIS_X := 10.0          # 4b: rıhtımda buraya varana "Son atış" hemen gelir (Sinerji her oyuncunun peşine takılır)
var _son_ucuyor := false          # o tavuk havada: kapı sahnesi yere inmesini bekler
var _ucan := 0                    # havadaki eşya sayısı
var _sinerji_soz := false         # Tolga tavuğa henüz ad koymadı (Niko'nun sözü bitsin)
var _tavuk_soz := 0               # söylenen tavuk sözü sayısı
var _kapi_hedef := false          # rıhtım: hedef yazısı kapıda "Dinle: Niko" oldu
var _geciliyor := false           # süren söz tuşla geçiliyor (sesi sönüyor)
var _telsiz_sus := false          # 4a: yakalanınca telsiz konuşmasının kalanı söylenmez
var sinerji: Chicken
var _vista_lights: Array = []
var _sokak_isik: Array = []       # 4b: kapının ardındaki sokağın fenerleri
var _kapici: Person               # 4b: kapının içinde bekleyen, ardımızdan sürgüleyen nöbetçi


func _ready() -> void:
	GameState.snapshot(4)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	var ch2: String = GameState.chapter_outcomes.get(2, "2.1")
	var v := GameState.autotest_variant
	if GameState.autotest and v == "fez":
		GameState.pocket_add("spare_fez", "fez_halic_2")     # Bölüm 2'de yüzerken bulunan yedek fes
	if GameState.autotest and v == "wet":
		ch2 = "2.4"                                            # Bölüm 2: zincirde kaydı, Haliç'e düştü
		GameState.flags["wet"] = true
	if v in ["chain", "nofez", "fall"]:
		ch2 = "2.3"
	elif v == "market":
		ch2 = "2.2"
	branch = "4b" if ch2 == "2.3" else "4a"
	set_meta("music", "walls_night" if branch == "4b" else "stealth")
	if branch == "4b":
		set_meta("ambience", "amb_sea_night")       # deniz surları: dalga ve rüzgâr (ordugâh gecesi çalıyordu)
	start = "chain" if branch == "4b" else ("market" if ch2 == "2.2" else "tent")
	if branch == "4a":
		camp = Camp.new()
		add_child(camp)
	else:
		walls = SeaWalls.new()
		walls.bolum = "4"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
		add_child(walls)
		_sokak_kur()
		_halic_donanmasi()
		_rihtim_engelleri()
		walls.niko.equip("bow")       # "Ok atacaktım, ok bitti": elinde oksuz yay
	IlkKullanim.yer(self, "kapanis", _vista_kur)
	IlkKullanim.gecici(self, "nihat", _nihat_yap)
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _process(delta: float) -> void:
	if hud == null:
		return
	hud.fez.motion = player.horizontal_speed() * 0.6
	if phase not in ["done", "gate", "vista"] and Input.is_action_just_pressed("fez"):
		var on: bool = not GameState.flags.get("fez", true)
		GameState.flags["fez"] = on
		hud.set_fez(on)
	if phase not in ["done", "vista", "intro"] and hud._pressed("red_button"):      # haritayı kapatan B sayılmaz
		_red_after_warranty()
	match phase:
		"sneak":
			_sneak_step(delta)
		"balance":
			_balance_step(delta)
		"quay":
			_quay_step(delta)
		"gate":
			if _tutulma:
				player.global_position.z = clampf(player.global_position.z, SeaWalls.WALL_Z + 0.35, SeaWalls.QUAY_Z - 0.35)
				player.global_position.x = clampf(player.global_position.x, SeaWalls.GATE_X - 12.0, SeaWalls.GATE_X + 2.4)
			elif _iceri and player.global_position.z > SeaWalls.WALL_Z:
				# Rıhtımın kenarı; surun ardında sokağı evler ve bahçe duvarı kapatır
				player.global_position.z = minf(player.global_position.z, SeaWalls.QUAY_Z - 0.35)
				player.global_position.x = clampf(player.global_position.x, SeaWalls.GATE_X - 12.0, SeaWalls.GATE_X + 2.4)
	if phase == "vista":
		Night.flicker(_vista_lights, Time.get_ticks_msec() / 1000.0)
	elif not _sokak_isik.is_empty():
		Night.flicker(_sokak_isik, Time.get_ticks_msec() / 1000.0)


## Garanti bittikten sonra kırmızı düğme: sadece cızırdar, ama Hikmet'e sinyal gider (bir kez).
func _red_after_warranty() -> void:
	player.press_red(1.0)
	get_tree().create_timer(0.3, false).timeout.connect(func(): player.press_red(0.0))
	if GameState.flags.get("red_after_warranty", false):
		hud.bark("SPK_HIKMET", "D4_H_RED_AGAIN", 3.0)
		return
	GameState.flags["red_after_warranty"] = true
	GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
	hud.set_signal(GameState.telsiz_bag)
	hud.bark("SPK_HIKMET", "D4_H_RED", 3.5)


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	var sub := "UI_CH4_SUB_4B" if branch == "4b" else "UI_CH4_SUB_4A"
	hud.cover_override = "ch4b" if branch == "4b" else "ch4a"
	await hud.card([[tr("UI_CH4_TITLE"), 44, Color("f2e6c9")], [tr(sub), 20, Color(1, 1, 1, 0.7)]], 1.8)
	hud.clear_card()
	if branch == "4a":
		await _run_4a()
	else:
		await _run_4b()
	await _act_end()
	await _end_chapter()


# ---------------------------------------------------------------- 4a · ordugâh

func _spawn_4a() -> void:
	var p := Camp.TENT_SPAWN if start == "tent" else Camp.MARKET_SPAWN
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.face(Vector3(0, 1.4, Camp.GATE_Z))


func _run_4a() -> void:
	_spawn_4a()
	_capture_mouse()
	await hud.fade_to(0.0, 0.6)
	if start == "tent":
		# Bölüm 2.4: zincirde kayıp Haliç'e düşen Tolga hâlâ ıslak. Önce çadırın üstündeki "Frenk casusu" tahtasına bakar
		# Çadırın önüne çıkmış, tahtayı okuyacak kadar geride (35 cm'den bakıyordu)
		player.global_position = Camp.TENT_SPAWN + Vector3(0.3, 0.0, 2.2)
		player.face(Camp.TENT_SPAWN + Vector3(0.45, 1.72, -0.35))      # tahta ortanın solunda: eldeki eşya yazının üstüne biniyordu
		if GameState.flags.get("wet", false):
			hud.wet(4.0)
		await _ilk_soz("D4A_T_01_WET" if GameState.flags.get("wet", false) else "D4A_T_01")
		if not hud.chain_busy():      # sözü dinleyen kapıya döndürülür; yürümeye başlayanın bakışına dokunulmaz
			await Stage.oyuncu_don(player, Vector3(0, 1.4, Camp.GATE_Z), 0.5)
	else:
		# Pazar tezgâhının altında çömelmiş: göz hizası alçak, replikten sonra (ya da oyuncu kıpırdayınca) doğrulur
		player.sit_view(true)
		await _ilk_soz("D4A_T_01M")
		player.sit_view(false)
	# Kaçış hemen başlar: Hikmet'le konuşma telsizden, oyuncu sinsice ilerlerken akar (eskiden üç replik donuk)
	_guard_t = WATCH_TIME - 1.0
	hud.set_objective(tr("UI_OBJ4A_ESCAPE"), Vector3(0, 1.2, Camp.ESCAPE_Z))
	# Sayfalar ağılın içinde: yürünebilir yer taraması kapıdan ordugâha taşıyor, üçü de kaçış çizgisinin ötesine düşüyordu
	Lore.scatter(self, "4", [Vector3(8.8, 0.01, 4.5), Vector3(-8.8, 0.01, -4.0), Vector3(5.5, 0.01, -10.5)])
	player.frozen = false
	phase = "sneak"
	_hint_4a()
	_telsiz([["SPK_HIKMET", "D4A_H_02"], ["SPK_TOLGA", "D4A_T_03"], ["SPK_TOLGA", "D4A_T_04"]])
	if GameState.autotest and GameState.autotest_variant in ["item", "caught", "fez", "wet"]:
		_confront()
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame


## İlk söz oyuncuyu tutmaz: dinlemek isteyen durup dinler, yürümek isteyen yürür, söz arkadan sürer (kapıya varmadan önce 7-9 sn donuktu)
func _ilk_soz(anahtar: String) -> void:
	if GameState.autotest:
		await _t(anahtar)
		return
	hud.soz_akisi([["SPK_TOLGA", anahtar]], {"is": true})
	while hud.chain_busy():
		await get_tree().process_frame
		if not get_tree().paused and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3:
			return


## Yürürken telsiz konuşması. Yakalanınca çalan satır biter, kalanı söylenmez: ikizler Tolga'nın önünde 10 sn'den uzun
## susuyor, bu sırada Tolga "Birbirlerine bir şey soruyorlar" diyordu.
func _telsiz(lines: Array) -> void:
	for l: Array in lines:
		if _telsiz_sus:
			return
		# "Birbirlerine bir şey soruyorlar...": o söz söylenirken ikizler gerçekten birbirine dönmüş, elle kolla tartışıyor
		# (susup ağıla bakıyorlardı); sesli tartışma söz bitince gelir
		if l[1] == "D4A_T_04" and phase == "sneak" and not _busy and not _arguing and _suphe < 0.35:
			_sessiz = true
			_guard_t = 0.0
			_set_arguing(true)
		await hud.say_chain([l])
	if _sessiz:
		_sessiz = false
		if _arguing and not _busy and _outcome == "":
			_guard_t = 0.0
			_set_arguing(true)


var _sessiz := false      # tartışma telsiz sözünün altında: yalnız hareket, ses yok


## Nasıl geçileceği ipucu ilk tartışma başlayana dek ekranda kalır: telsiz konuşması sürerken (~17 sn) nöbetçiler
## tartışmaz, hep bakar; 7 saniyede silinen ipucu tam o sırada gerekiyordu.
## Öğretim işle biter, süreyle değil: önce eğilme (oyuncu eğilince söner), sonra "tartışırken geç" (ilk tartışma bitince söner).
## Yakalanana ("yine") ikinci ipucu eğilmesi beklenmeden yeniden gösterilir: telsizdeki "Birbirlerine bir şey soruyorlar" sözü ilk
## yakalanışta kesiliyor, yakalanan oyuncu ne zaman geçeceğini hiç öğrenmiyordu.
var _ipucu_no := 0

func _hint_4a(yine := false) -> void:
	if GameState.autotest:
		return
	_ipucu_no += 1
	var no := _ipucu_no
	var bas := _argue_idx
	if not yine:
		await _ipucu_4a("UI_HINT4A_CROUCH", func() -> bool: return _egik_sure > 0.6 or no != _ipucu_no)
	await _ipucu_4a("UI_HINT4A_ARGUE", func() -> bool: return no != _ipucu_no or _argue_idx > bas + 1 or (_argue_idx == bas + 1 and not _arguing))
	if yine:
		await _ipucu_4a("UI_HINT4A_CROUCH", func() -> bool: return _egik_sure > 0.6 or no != _ipucu_no)


func _ipucu_4a(anahtar: String, oldu: Callable) -> void:
	var ham := GameState.tr_pad(anahtar)
	while phase == "sneak" and _outcome == "" and not oldu.call():
		var uygun := not _busy and not player.frozen and player.focus_id == ""
		if uygun and hud._istem_ham != ham:
			hud.set_prompt(ham)
		elif not uygun and hud._istem_ham == ham:      # nöbetçinin karşısında, söz sürerken ipucu yüzlerini örtmesin
			hud.set_prompt("")
		await get_tree().process_frame
	if hud and hud._istem_ham == ham:      # ekrandaki yazı tuş ya da aygıt değişince yenilenir: çevrilmemişiyle karşılaştır
		hud.set_prompt("")


## Sezme: görülmek bir karelik evet/hayır değil. Nöbetçi önce başını çevirir, sonra gövdesiyle döner; oyuncu saklanırsa unutur.
var _suphe := 0.0
var _egik := false
var _egik_sure := 0.0
var _bakan: Soldier


## 4a eğilme (Ctrl): göz iner, adım yavaşlar, nöbetçi daha yakından ve daha geç sezer
func _egil(delta: float) -> void:
	_egik = Input.is_action_pressed("dive") and not player.frozen
	if _egik:
		_egik_sure += delta
	player.eye_height = lerpf(player.eye_height, 0.92 if _egik else player.eye_rest, minf(1.0, delta * 9.0))
	player.speed_mult = 0.55 if _egik else 1.0


func _dogrul() -> void:
	_egik = false
	player.speed_mult = 1.0
	player.eye_height = player.eye_rest
	_suphe = 0.0
	_bakan = null
	hud.set_chase("", 0.0)


func _suphe_adim(delta: float) -> bool:
	var en := 0.0
	var kim: Soldier = null
	for g: Soldier in [camp.hasan, camp.huseyin]:
		if g in _donen:      # yerine dönen: sırtı dönük
			continue
		var h := _sezme(g)
		if h > en:
			en = h
			kim = g
	var once := _suphe
	_suphe = clampf(_suphe + (en if kim else -0.45) * delta, 0.0, 1.0)
	if kim and _suphe > 0.2:
		_bakan = kim
	if not _arguing:
		for g: Soldier in [camp.hasan, camp.huseyin]:
			if g in _donen:
				continue
			var duz := PI if g == camp.hasan else Camp.HUSEYIN_YAW
			if g == _bakan and _suphe > 0.2:
				g.look_target = player
				if _suphe > 0.5:      # gövdesiyle döner
					var to := player.global_position - g.global_position
					duz = atan2(to.x, to.z)
			else:
				g.look_target = null
			g.rotation.y = lerp_angle(g.rotation.y, duz, minf(1.0, delta * 3.0))
	if once < 0.5 and _suphe >= 0.5 and _bakan:
		_bakan.emote("surprise")
		Audio.sfx("cloth", -10.0, 0.8)
	if _suphe <= 0.0:
		_bakan = null
	hud.set_chase(tr("UI_CH4_SUPHE") if _suphe > 0.04 else "", _suphe, true, false)
	return _suphe >= 1.0


func _sneak_step(delta: float) -> void:
	if _busy or _outcome != "":
		return
	_egil(delta)
	_guard_t += delta * (0.0 if _suphe > 0.35 and not _arguing or not _donen.is_empty() else 1.0)      # bir şey sezen nöbetçi tartışmaya dalmaz
	# Telsiz konuşması sürerken ikizler tartışmaya başlamaz (sözleri telsizin arkasında kalıyordu)
	if _sessiz:
		_guard_t = 0.0
	elif not _arguing and hud.chain_busy():
		_guard_t = minf(_guard_t, WATCH_TIME)
	if not _arguing and _guard_t > WATCH_TIME:
		_guard_t = 0.0
		_set_arguing(true)
	elif _arguing and _guard_t > ARGUE_TIME:
		_guard_t = 0.0
		_set_arguing(false)
	if GameState.autotest and _arguing and GameState.autotest_variant in ["", "market", "next"]:
		_bot_kapidan_yuru()
	# Kaçış
	if player.global_position.z > Camp.ESCAPE_Z:
		_dogrul()
		_escaped_4a()
		return
	# Görüldü mü? (test yürüyüşü çizgide: orada eski anlık bakış sürer)
	if GameState.autotest:
		for g in [camp.hasan, camp.huseyin]:
			if _sezme(g) > 0.0:
				_confront()
				return
	elif _suphe_adim(delta):
		_confront()


## Test kapıdan yürüyerek geçer (çizginin ötesine ışınlanıyordu: kapının geçilemez olduğu görülmüyordu)
var _bot_i := -1
func _bot_kapidan_yuru() -> void:
	if _bot_i < 0:
		_bot_i = 0
		player.global_position = Vector3(0, 0.05, Camp.GATE_Z - 1.6)
		player.move_mode = "script"
	var yol := [Vector3(0, 0, Camp.GATE_Z + 1.3), Vector3(1.3, 0, Camp.GATE_Z + 2.4), Vector3(1.3, 0, Camp.ESCAPE_Z + 2.0)]
	var d: Vector3 = yol[_bot_i] - player.global_position
	d.y = 0.0
	if d.length() < 0.3 and _bot_i < yol.size() - 1:
		_bot_i += 1
	player.script_velocity = d.normalized() * Player.WALK


func _set_arguing(on: bool) -> void:
	_arguing = on
	camp.nobet_durusu(not on)
	var tw := create_tween().set_parallel()
	if on:
		tw.tween_property(camp.hasan, "rotation:y", PI / 2.0, 0.35)
		tw.tween_property(camp.huseyin, "rotation:y", -PI / 2.0, 0.35)
		camp.hasan.pose = "point"
		camp.hasan.look_target = camp.huseyin
		camp.huseyin.look_target = camp.hasan
		if camp.huseyin.rig:
			camp.huseyin.rig.emote("shrug")
		if _sessiz:
			return
		# Soru ve cevap art arda (eskiden cevap bir sonraki tartışmada, 10 sn sonra geliyordu)
		var pairs := [["D4A_HA_ARGUE_1", "D4A_HU_ARGUE_2"], ["D4A_HA_ARGUE_3", "D4A_HU_ARGUE_4"], ["D4A_HA_ARGUE_5", "D4A_HU_ARGUE_6"]]
		var pr: Array = pairs[_argue_idx % pairs.size()]
		_argue_idx += 1
		hud.bark("SPK_HASAN", pr[0], 2.2)
		hud.bark("SPK_HUSEYIN", pr[1], 2.2)
	else:
		tw.tween_property(camp.hasan, "rotation:y", PI, 0.35)
		tw.tween_property(camp.huseyin, "rotation:y", Camp.HUSEYIN_YAW, 0.35)
		camp.hasan.pose = "stand"
		camp.hasan.look_target = null
		camp.huseyin.look_target = null


## Nöbetçi oyuncuyu ne hızla seziyor (saniyede; 0: görmüyor). Menzil, bakış açısı, görüş hattı (sandıklar keser), eğilme, koşma.
func _sezme(g: Soldier) -> float:
	var to := player.global_position - g.global_position
	to.y = 0.0
	var d := to.length()
	# Tartışırken yalnız sürtüneni fark ederler: kapının ortası ikisine 1,0 m, 1,4 m'de aralarından kimse geçemiyordu
	if d < (0.7 if _arguing else 1.4):
		return 4.0
	var menzil := VIEW_RANGE * (0.72 if _egik else 1.0)
	if _arguing or d > menzil:
		return 0.0
	var fwd := Vector3(0, 0, -1)      # ikisi de ağıla bakar (Hüseyin'in gövdesi yarı dönük, gözü içeride)
	if rad_to_deg(fwd.normalized().angle_to(to.normalized())) > VIEW_ANGLE:
		return 0.0
	var q := PhysicsRayQueryParameters3D.create(g.global_position + Vector3(0, 1.6, 0), player.global_position + Vector3(0, 0.75 if _egik else 1.3, 0), 1)
	q.exclude = [player.get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return 0.0
	# Uzakta 1,4 sn, dibinde 0,45 sn'de fark eder; koşan daha çabuk, eğilen daha geç yakalanır
	var hiz := lerpf(2.2, 0.72, clampf((d - 1.4) / (VIEW_RANGE - 1.4), 0.0, 1.0))
	return hiz * (0.6 if _egik else (1.4 if player.horizontal_speed() > Player.WALK * 1.2 else 1.0))


## Nöbetçilerle yüzleşme: yakalandın ya da kendin yanlarına gittin. Çantadan bir eşya göster.
## Yakalayan ikizler Tolga'nın önüne yürür, konuşma yüz yüze olur (eskiden 8 m öteden, kapıdan bağırıyorlardı).
## Yakalanıp başa dönülünce yerlerine geri konur (_back_to_start).
func _close_in() -> void:
	var pp := player.global_position
	pp.y = 0.0
	var mid := (camp.hasan.global_position + camp.huseyin.global_position) / 2.0
	if camp.hasan.global_position.distance_to(camp.huseyin.global_position) > 4.0:      # biri yerine dönerken yakalandı: ona yakın olan yandan gelirler
		mid = camp.hasan.global_position if camp.hasan.global_position.distance_to(pp) < camp.huseyin.global_position.distance_to(pp) else camp.huseyin.global_position
		mid += (mid - pp).normalized() * 2.4
	mid.y = 0.0
	if mid.distance_to(pp) < 2.3:
		_bakis(player)
		return
	# Karşısında yan yana, açık yerde (kapının açık kanadının, direğin içinde duruyorlardı)
	var yerler := AcikYer.karsi(player, mid - pp, {"kisi": 2})
	var hp := camp.hasan.global_position
	var up := camp.huseyin.global_position
	if hp.distance_to(yerler[1]) + up.distance_to(yerler[0]) < hp.distance_to(yerler[0]) + up.distance_to(yerler[1]):      # yolları kesişmesin
		yerler.reverse()
	await _ikizler_git(yerler[0], yerler[1], 2.1, pp)
	_bakis(player)


## İkizler birlikte yürür; aradaki sandığı, fıçıyı, mangalı dolaşırlar (düz çizgide içinden geçiyorlardı)
func _ikizler_git(h: Vector3, u: Vector3, hiz: float, bak := Vector3.INF) -> void:
	var yolda := [2]
	for pair: Array in [[camp.hasan, h], [camp.huseyin, u]]:
		var g: Soldier = pair[0]
		var y := g.global_position.y
		(func() -> void:
			await Stage.walk_on_ground(g, pair[1], func(_x: float, _z: float) -> float: return y, hiz, bak)
			yolda[0] -= 1).call()
	while yolda[0] > 0 and is_inside_tree():
		await get_tree().process_frame


## İkizlerin olağan bakışı: karşılarındaki oyuncu (gövde ona dönük kalır, söz birbirlerine geçince yalnız başları döner; yoksa biri
## ötekine dönüyor, elini uzatınca kolu arkasına bükülüyordu). null: serbest
func _bakis(kime: Node3D) -> void:
	for g: Soldier in [camp.hasan, camp.huseyin]:
		g.look_target = kime


## Bantlama: ikizler sırt sırta durur, Tolga elinde ruloyla çevrelerinde iki kez dolaşır; bant rulodan gergin çıkıp gövdelerine
## sarılır (BantSargi: gövdeye ölçülü). Eskiden 33 cm'lik düz bir halka gövdelerin içinde kalıyor, ikizler bağsız görünüyordu
const BantSargi := preload("res://scripts/level/bant_sargi.gd")
var _bant: Node3D

func _tape_guards() -> void:
	# Çevrelerinde iki tur atılır: kapının kanadına, çite, sandığa değmeyen en yakın açıklıkta bağlanırlar
	var c := AcikYer.orta(camp, (camp.hasan.global_position + camp.huseyin.global_position) / 2.0, 1.75, player.global_position)
	var yer := {}
	for g: Soldier in [camp.hasan, camp.huseyin]:
		yer[g] = g.global_position.y
		g.look_target = null
	c.y = 0.0
	var hizli := Stage.fast()
	if not hizli and Vector2(c.x - camp.hasan.global_position.x, c.z - camp.hasan.global_position.z).length() > 1.2:
		await _ikizler_git(c + Vector3(-0.5, 0, 0), c + Vector3(0.5, 0, 0), 1.6)
	# Kısa adımla sırt sırta gelirler; dönüş en kısa yandan (düz açı ara değeri biri için tam tur dönüyordu)
	var tw := create_tween().set_parallel()
	var sn := 0.05 if hizli else clampf(Vector2(c.x - camp.hasan.global_position.x, c.z - camp.hasan.global_position.z).length() / 1.5, 0.9, 3.0)
	for k: Array in [[camp.hasan, -0.17, -PI / 2.0], [camp.huseyin, 0.17, PI / 2.0]]:
		var g: Soldier = k[0]
		tw.tween_property(g, "global_position", Vector3(c.x + k[1], yer[g], c.z), sn)
		tw.tween_property(g, "rotation:y", g.rotation.y + wrapf(float(k[2]) - g.rotation.y, -PI, PI), sn)
	await tw.finished
	_bant = BantSargi.kur(camp, Vector3(c.x, (float(yer[camp.hasan]) + float(yer[camp.huseyin])) / 2.0, c.z), [camp.hasan, camp.huseyin])
	player.show_prop("tape", 0.5 if hizli else 7.7)
	if not hizli and Vector2(c.x - player.global_position.x, c.z - player.global_position.z).length() > 2.2:      # uzağa çekildilerse yanlarına yürür
		await Stage.walk_player(player, c, 1.5, c + Vector3(0, 1.15, 0), 5.0)
		player.frozen = true
		player.show_prop("tape", 7.7)
	if not hizli:
		Stage.oyuncu_don(player, c + Vector3(0, 1.15, 0), 0.5)
		await _wait(0.7)      # kollar iner, sonra gövde ölçülür (0,25 sn'de kol hâlâ beldeydi: bant kaftanın içinde kalıyordu)
	var a0 := atan2(player.global_position.x - c.x, player.global_position.z - c.z)
	var r0 := Vector2(player.global_position.x - c.x, player.global_position.z - c.z).length()
	_bant.basla(a0)
	if hizli:
		_bant.bitir()
		Audio.sfx("bant", -2.0)
		return
	const TUR := 3.0
	const SURE := 7.2
	var t := 0.0
	var ses := 0
	while t < SURE and is_inside_tree():
		t += get_process_delta_time()
		var f := clampf(t / SURE, 0.0, 1.0)
		f = f * f * (3.0 - 2.0 * f) * 0.35 + f * 0.65      # yumuşak kalkış ve duruş
		if ses < int(f * TUR * 0.999) + 1:
			ses += 1
			Audio.sfx("bant", -2.0, lerpf(1.0, 0.8 + ses * 0.15, 0.35))
		# Oyuncu iki tur dolaşır, bant üç kat sarılır: ucu hep oyuncunun önündeki yüzde
		var ac := a0 + TAU * 2.0 * f
		var r := lerpf(r0, 1.35, smoothstep(0.0, 0.12, f))
		player.global_position = Vector3(c.x + sin(ac) * r, player.global_position.y, c.z + cos(ac) * r)
		player.face(c + Vector3(0, 1.15, 0))
		var kam := player.camera.global_transform
		_bant.sar(f * TUR, kam * Vector3(0.16, -0.17, -0.42))
		await get_tree().process_frame
	_bant.bitir()


func _confront() -> void:
	if _busy or _outcome != "":
		return
	_busy = true
	_telsiz_sus = true
	_sessiz = false
	_dogrul()
	player.frozen = true
	if _bot_i >= 0:
		player.script_velocity = Vector3.ZERO
		player.move_mode = "walk"
	_set_arguing(false)
	camp.nobet_durusu(false)
	_donen.clear()
	var fez_on: bool = GameState.flags.get("fez", true)
	if Stage.fast():
		await _close_in()
		player.face((camp.hasan.global_position + camp.huseyin.global_position) / 2.0 + Vector3(0, 1.4, 0))
		await _say("SPK_HASAN", "D4A_HA_STOP" if fez_on else "D4A_HA_STOP_NOFEZ")
	else:
		# "Dur!" yanına yürürken söylenir: önce sessizce yürüyüp sonra "Dur" diyorlardı (donuk bekleyiş 4 sn uzuyordu)
		var geldi := [false]
		var gel := func() -> void:
			await _close_in()
			geldi[0] = true
		gel.call()
		Stage.oyuncu_don(player, camp.hasan.global_position + Vector3(0, 1.4, 0), 0.4)      # bağırana döner: ikisi ayrı yandayken ortaları boş yerdi
		await _say("SPK_HASAN", "D4A_HA_STOP" if fez_on else "D4A_HA_STOP_NOFEZ")
		while not geldi[0]:
			await get_tree().process_frame
		# Ortalarının biraz soluna bakılır: eldeki eşya sağdakinin yüzünü kapatıyordu
		var orta := (camp.hasan.global_position + camp.huseyin.global_position) / 2.0
		Stage.oyuncu_don(player, orta + Vector3.UP.cross(orta - player.global_position).normalized() * 0.28 + Vector3(0, 1.4, 0), 0.3)
	await _say("SPK_HUSEYIN", "D4A_HU_STOP")
	if GameState.flags.get("wet", false) and not _wet_noted:      # bir kez şaşırırlar
		_wet_noted = true
		await _say("SPK_HUSEYIN", "D4A_HU_WET")
		await _say("SPK_HASAN", "D4A_HA_WET")
	var keys: Array = []
	for id in GameState.bag:
		keys.append(Items.name_key(id))
	# Cepteki yedek fes (Bölüm 2'de Haliç'te bulundu): ikizlerden biri takarsa artık kimse onları karıştırmaz
	var fez_i := -1
	if GameState.in_pocket("spare_fez"):
		fez_i = keys.size()
		keys.append("ITEM_SPARE_FEZ")
	keys.append("UI_CH4A_BLUFF")
	var pick := keys.size() - 1
	if GameState.autotest and GameState.autotest_variant in ["item", "wet"]:
		for i in GameState.bag.size():
			if GameState.bag[i] in WORKING_ITEMS:
				pick = i
				break
	if GameState.autotest and GameState.autotest_variant == "fez" and fez_i >= 0:
		pick = fez_i
	var c := await hud.choose(keys, 0.0, pick)
	if fez_i >= 0 and c == fez_i:
		await _spare_fez()
		_busy = false
		return
	var item := GameState.bag[c] if c >= 0 and c < GameState.bag.size() else ""
	if item != "":
		# Eşya ele alınır ve nöbetçilere uzatılır (eskiden elde kumanda kalıyordu)
		player.select_item(c + 1)
		await _wait(0.35)
		player.hand_gesture("show")
		# Yenen, içilen, koklanan, çevrilen eşya önce onların eline geçer; söz elindeyken söylenir (Hasan "Nohut ama kuru"
		# dedikten sonra leblebi avucuna dökülüyor, "bir yudum" derken termos Tolga'da duruyordu)
		var once := item in ["chickpeas", "cologne", "thermos", "cube"]
		if once:
			await _hand_over(item)
			_item_cost(item)
			if item in ["thermos", "cube"] and not player.hands_free:      # el sıradaki eşyayı (leblebi) kaldırıp Hüseyin'i kapatıyordu
				player.toggle_hands_free()
		else:
			await _wait(0.9)      # eşyaya bir bakarlar: söz, gösteren el Hüseyin'in yüzünün önünden çekilirken başlar
		await _guard_reaction(item)
		if once:
			player.select_item(0, false)
		else:
			_item_cost(item)
			_hand_over(item)
		Quests.menuden(hud, "guards", item)
	if item in WORKING_ITEMS:
		GameState.flags["guards_" + {"thermos": "break", "cube": "distracted", "tape": "taped"}[item]] = true
		_outcome = "4a.2"
		GameState.flags["guards_like_tolga"] = true
		await _guards_defeated(item)
		_busy = false
		return
	if item in CALMING_ITEMS:
		await _back_to_start("D4A_HU_GO_BACK_PEAS" if item == "chickpeas" else "D4A_HU_GO_BACK", false)   # "güzel kokuyorsun" kolonya için
		_busy = false
		_hint_4a(true)
		return
	if item == "":
		await _t("D4A_T_BLUFF")
		await _say("SPK_HASAN", "D4A_HA_BLUFF")
	catches += 1
	if catches >= 2:
		_outcome = "4a.3"
		await _say("SPK_HUSEYIN", "D4A_HU_TO_KITCHEN_M" if start == "market" else "D4A_HU_TO_KITCHEN")
		hud.set_objective("")
		_bakis(null)
		var vardi := [true]
		if not Stage.fast():      # "Mutfağa!": Hüseyin önde, kapıdan çıkarken itiraz eder (yerinde durup dinliyordu)
			vardi[0] = false
			Stage.walk_on_ground(camp.huseyin, Vector3(2.0, 0, Camp.ESCAPE_Z + 1.6), func(_x: float, _z: float) -> float: return camp.huseyin.global_position.y, 2.8)
			(func() -> void:
				await _wait(0.6)
				await Stage.walk_player(player, Vector3(0.6, 0.05, Camp.ESCAPE_Z - 0.6), 0.0, Vector3.INF, 5.0)
				player.frozen = true
				vardi[0] = true).call()
		await _t("D4A_T_TO_KITCHEN")
		while not vardi[0]:
			await get_tree().process_frame
		await _dishes()
		_busy = false
		return
	await _back_to_start("D4A_HU_CAUGHT_M" if start == "market" else "D4A_HU_CAUGHT", true)
	# İkinci yakalanış bölümü başka sona götürür: sınır oyuncuya söylenir (gizliydi)
	hud.set_objective(tr("UI_OBJ4A_ESCAPE2"), Vector3(0, 1.2, Camp.ESCAPE_Z))
	_busy = false
	_hint_4a(true)
	if GameState.autotest and GameState.autotest_variant == "caught":
		_confront.call_deferred()


## Nöbetçilere ne gitti (docs/BRANCHING_V2.md): bandın bir şeridi, bir avuç leblebi, kolonyadan bir fıs harcanır; küp
## Hüseyin'de, termos ikisinde kalır (7'de "Bize termos vermedi" derken arkalarında parlar; 9'da kapıda geri verirler).
## Termosu burada veren 6a'da onu Kadri'ye kaftan karşılığı veremez.
func _item_cost(item: String) -> void:
	match item:
		"tape": GameState.spend("tape", "guards_tape_4a")
		"thermos": GameState.give("thermos", "guards", "thermos_guards_4a")    # "Beş dakika mola": termos onlarda kalır
		"chickpeas":
			GameState.spend("chickpeas", "guards_leb_4a")
			GameState.flags["guards_got_leb"] = true      # 7: "Bize de leblebi getirdi" yalnız bu yolda
		"cologne": GameState.spend("cologne", "guards_cologne_4a")
		"cube":
			GameState.flags["cube_one_face"] = false      # "...Daha kötü oldu": küp karışık kalır, yüzü Hüseyin sonra çözer
			GameState.give("cube", "guards", "cube_huseyin_4a")


## Verilen eşya nöbetçinin elinde görünür (termos ikisinde, küp Hüseyin'de); Tolga'nın eli kumandaya döner.
func _hand_over(item: String) -> void:
	if item in ["thermos", "cube"]:
		player.select_item(0, false)
		if camp.hasan.rig == null:
			return
		var m := Handover.item_model(item)
		if Stage.fast():
			(camp.huseyin if item == "cube" else camp.hasan).rig.hold_item(m, item == "cube", false)
			return
		await Handover.pass_to(self, player, camp.hasan, m, item == "cube")
	elif item in ["chickpeas", "cologne"]:
		for g: Soldier in ([camp.hasan] if item == "chickpeas" else [camp.hasan, camp.huseyin]):
			player.hand_gesture("pour" if item == "chickpeas" else "give")
			await _wait(0.3)
			await _uzanir(g)
			if item == "chickpeas":
				g.emote("eat")
				await _wait(0.8)
			else:
				g.emote("sniff")
			await _wait(0.5)
	else:
		player.select_item(0, false)


## Nöbetçi elini Tolga'nın uzattığına götürür (Stage.reach varışta döner)
func _uzanir(g: Soldier) -> void:
	if g and g.rig:
		var elde: bool = player.hand != null and player.hand.is_visible_in_tree()
		await Stage.reach(g, player.hand.global_position if elde else Stage.player_arm(player), 0.5)


## Küp ikizlerin arasında gidip gelir ("Sen çevir." "Hayır, sen." "Ver bana."), sonunda Hüseyin'de kalır
func _kup_gecer(kimden: Soldier, kime: Soldier) -> void:
	if Stage.fast() or kimden.rig == null or kime.rig == null or not is_instance_valid(kimden.rig._held):
		return
	var m := kimden.rig._held.get_child(0) as Node3D if kimden.rig._held.get_child_count() > 0 else null
	if m == null:
		return
	await Stage.reach(kime, m.global_position, 0.25)
	if not is_instance_valid(m) or not is_instance_valid(kime):
		return
	Audio.sfx("esya_koy", -9.5, 1.18)
	kime.rig.hold_item(m, true, false)
	kimden.rig.release_item()


## Yedek fes (cepten, Bölüm 2): Hüseyin takar; ikizler ilk kez kim kim olduğunu bilir, sevinçten Tolga'yı geçirirler
## (4a.2). Fes Hüseyin'de kalır: 7, 9, 10O, 10B ve 16'da başında görülür, ikizler kendilerini artık karıştırmaz
## (GameState._HUFEZ replikleri), 10O'da Hüseyin Tolga'ya kefil olur ve Sorucu Ağa'nın ilk sorusu atlanır.
func _spare_fez() -> void:
	# Fes cepten çıkar, Hüseyin'e uzatılır
	player.show_prop("fez", 2.4)
	await _t("D4A_T_FEZ")
	# Hüseyin fesi elinden alır, börkünü çıkarıp takar (fes elden ele geçmeden başı değişiyordu)
	if camp.huseyin and camp.huseyin.rig:
		Stage.reach(camp.huseyin, Stage.player_arm(player), 0.6)
	await _say("SPK_HUSEYIN", "D4A_HU_FEZ_1")
	await _say("SPK_HASAN", "D4A_HA_FEZ_2")
	GameState.pocket_give("spare_fez", "huseyin", "fez_huseyin_4a")
	# W19M onarım 2: fes tepkinin tepesinde TAKILMAZ. Fes takmak Hüseyin'in düğümünü yenisiyle değiştiriyor (börk kafaya
	# pişik, GDeri modeli başlığa göre); tepede değişince tepkinin tween'i eski düğümle ölüyor, await dönmüyordu: --chapter=4
	# --autotest=fez 300 sn'de takıldı (günlük "ITEM give spare_fez"de durdu). Taban sırası: börkü çıkarıp göğsüne bastırır, sonra fes
	if camp.huseyin:
		await camp.huseyin.emote("hat")
	_put_fez_on_huseyin()
	await _wait(0.4)
	await _say("SPK_HUSEYIN", "D4A_HU_FEZ_3")
	GameState.flags["guards_fez"] = true
	GameState.flags["guards_like_tolga"] = true
	_outcome = "4a.2"
	await _guards_defeated("fez")


## Hüseyin'in börkü fesle değişir (asker modeli başlığıyla birlikte kurulur: yerine fesli olanı konur).
var _huseyin_fez := false     # testin raporu için: bölüm sonunda ordugâh silinmiş olur

func _put_fez_on_huseyin() -> void:
	var old: Soldier = camp.huseyin
	var nh := Soldier.new(Color("2f5fa8"), "stand", "fez")
	nh.set_meta("spk", "SPK_HUSEYIN")
	nh.transform = old.transform
	camp.add_child(nh)
	nh.look_target = old.look_target
	camp.huseyin = nh
	old.queue_free()
	_huseyin_fez = nh.hat == "fez"
	Vfx.dust(camp, nh.global_position + Vector3(0, 1.9, 0), 0.25)
	Audio.sfx("ui_confirm", -8.0)


func _guard_reaction(item: String) -> void:
	var i := 0
	for line in GUARD_REACTIONS[item]:
		if item == "chickpeas" and i == 1:      # "Bana da uzat"
			_huseyin_de_yer()
		await _say(line[0], line[1])
		if item == "cube":
			await _kup_gecer(camp.hasan if i % 2 == 0 else camp.huseyin, camp.huseyin if i % 2 == 0 else camp.hasan)
		i += 1


func _huseyin_de_yer() -> void:
	if Stage.fast():
		return
	await _wait(0.9)
	player.hand_gesture("pour")
	await _uzanir(camp.huseyin)
	if is_instance_valid(camp) and is_instance_valid(camp.huseyin):
		camp.huseyin.emote("eat")


func _guards_defeated(item: String) -> void:
	_bakis(null)
	hud.set_objective(tr("UI_OBJ4A_OTAG"), Vector3(3.2, 1.6, Camp.GATE_Z + 7.0))      # iş bitti: "Nöbetçileri atlat" ekranda kalıyordu
	var tw := create_tween().set_parallel()
	if item == "thermos":
		# Mangalın başına oturup mola verirler (varınca otururlar)
		tw.kill()
		await _ikizler_git(Vector3(-0.8, 0, Camp.GATE_Z + 2.9), Vector3(0.8, 0, Camp.GATE_Z + 2.9), 1.7, Vector3(0, 0, Camp.GATE_Z + 2.2))
		# Hasan termosu dizinin dibine bırakırken oturur (elinde tutarken kolları kilitliydi: Hüseyin otururken o ayakta kalıyordu)
		Handover.yere_koy(camp.hasan, camp.hasan.global_transform * Vector3(-0.42, 0.0, 0.3))
		for g: Soldier in [camp.hasan, camp.huseyin]:
			if g.rig:
				g.rig.activity = "sit_ground"
		tw = create_tween()
		tw.tween_interval(0.3)
	elif item == "tape":
		tw.kill()
		await _tape_guards()
		tw = create_tween()
		tw.tween_interval(0.01)
	else:
		tw.tween_property(camp.hasan, "rotation:y", PI / 2.0, 0.5)
		tw.tween_property(camp.huseyin, "rotation:y", -PI / 2.0, 0.5)
	await tw.finished
	await _t("D4A_T_WIN_" + ITEM_EMOJI_KEY[item])
	# Kapıdan yürüyerek geçer (gerçek yürüyüş: adım, kafa ve el salınımı; tween'le kayıyordu)
	await _walk_to(Vector3(1.6, 0.05, Camp.ESCAPE_Z + 1.5))
	await _escape_lines()


func _walk_to(to: Vector3) -> void:
	# Yol sandıkları, çiti ve ikizleri dolaşıp kapıdan geçer (düz çizgide yürüyordu: ağılın sağ yarısında çite dayanıp
	# 12 sn yerinde sayıyor, "Otağ" sözünü çitin içinde söylüyordu)
	var bak := Vector3(to.x, 1.5, to.z + 4.0)
	var engel: Array[Node] = []
	if not Stage.fast():
		for g: Soldier in [camp.hasan, camp.huseyin]:
			engel.append(Mutfak.kati(camp, Vector3(0.55, 1.8, 0.55), camp.to_local(g.global_position) + Vector3(0, 0.9, 0)))
		await get_tree().physics_frame
		await get_tree().physics_frame
	await Stage.walk_player(player, to, 0.0, bak)
	for e in engel:
		e.queue_free()
	player.frozen = true
	if Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() > 1.2:
		# Yine de takıldıysa söz yanlış yerde söylenmesin: kısa kararmada varır
		await hud.fade_to(1.0, 0.3)
		player.global_position = to
		player.face(bak)
		await hud.fade_to(0.0, 0.3)


## Ağıl küçük: kararıp başa ışınlanmaz. Hüseyin kolundan tutup yatağına kadar götürür, sözünü yolda söyler; Hasan o sırada kapıya
## döner. Bırakılan oyuncu hemen serbesttir, "Tamam, bir daha" arkadan gelir (yakalanış başına 24-28 sn donuk + kararma vardı).
var _donen: Array = []         # yerine dönen nöbetçiler: sırtları dönük, sezmezler; ikisi de yerindeyken tartışma yeniden başlar

func _back_to_start(soz: String, caught: bool) -> void:
	_bakis(null)
	_guard_t = 0.0
	_arguing = false
	if Stage.fast():
		await _say("SPK_HUSEYIN", soz)
		_spawn_4a()
		_yerinde(camp.hasan)
		_yerinde(camp.huseyin)
		camp.nobet_durusu(true)
		if caught:
			await _t("D4A_T_AGAIN")
	else:
		hud.soz_akisi([["SPK_HUSEYIN", soz], ["SPK_TOLGA", "D4A_T_AGAIN"]] if caught else [["SPK_HUSEYIN", soz]], {"is": true})
		_donen = [camp.hasan, camp.huseyin]
		_yerine_don(camp.hasan)
		await Yakalanma.geri(self, Camp.TENT_SPAWN if start == "tent" else Camp.MARKET_SPAWN, {"tutan": camp.huseyin, "doner": false, "kisa": 30.0, "bak": Vector3(0, 1.4, Camp.GATE_Z)})
		_yerine_don(camp.huseyin)
	Lore.scatter(self, "4")
	player.frozen = false


func _yerinde(g: Soldier) -> void:
	g.position = Camp.HASAN_POS if g == camp.hasan else Camp.HUSEYIN_POS
	g.rotation.y = PI if g == camp.hasan else Camp.HUSEYIN_YAW


func _yerine_don(g: Soldier) -> void:
	var yer := camp.to_global(Camp.HASAN_POS if g == camp.hasan else Camp.HUSEYIN_POS)
	g.look_target = null
	for p: Vector3 in Stage._dolas(g, g.global_position, yer, Callable()):      # Stage'in yürüyüşü yarıda bırakılamıyor; dönerken yeniden yakalanabilir
		while true:
			if not is_instance_valid(g) or not g in _donen:
				return
			var d := (p - g.global_position) * Vector3(1, 0, 1)
			if d.length() < 0.08:
				break
			var dt := get_process_delta_time()
			g.global_position += d.normalized() * minf(d.length(), 2.4 * dt)
			g.rotation.y = lerp_angle(g.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 7.0))
			await get_tree().process_frame
			while get_tree().paused:
				await get_tree().process_frame
	_yerinde(g)
	_donen.erase(g)
	if _donen.is_empty():
		_guard_t = 0.0
		camp.nobet_durusu(true)


func _escaped_4a() -> void:
	if _busy:
		return
	_busy = true
	_telsiz_sus = true
	_sessiz = false
	_outcome = "4a.1"
	player.frozen = true
	if _bot_i >= 0:
		player.script_velocity = Vector3.ZERO
		player.move_mode = "walk"
	if Stage.fast():
		player.face(Vector3(0, 1.5, Camp.GATE_Z))
		await _say("SPK_HASAN", "D4A_HA_END")
		await _say("SPK_HUSEYIN", "D4A_HU_END")
		await _t("D4A_T_END1")
	else:      # kaçtı: durup dinlemez, ikizler arkasında tartışırken yola devam eder
		_sessiz = true
		if not _arguing:
			_set_arguing(true)
		hud.set_objective(tr("UI_OBJ4A_OTAG"), Vector3(3.2, 1.6, Camp.GATE_Z + 7.0))
		player.frozen = false
		await hud.soz_akisi([["SPK_HASAN", "D4A_HA_END"], ["SPK_HUSEYIN", "D4A_HU_END"], ["SPK_TOLGA", "D4A_T_END1"]], {"is": true})
		player.frozen = true
	await _escape_lines()
	_busy = false


func _escape_lines() -> void:
	hud.set_objective("")
	player.face(Vector3(3.2, 2.0, Camp.GATE_Z + 7.0))
	await _t("D4A_T_OTAG")
	# "Gidiyoruz": tabelaya doğru birkaç adım (replik bitince doğrudan kesiliyordu)
	await _walk_to(Vector3(2.4, 0.05, Camp.GATE_Z + 5.0))


## 4a.3: Aşçıbaşı Kadri'nin bulaşık dağı.
func _dishes() -> void:
	await hud.fade_to(1.0, 0.8)
	hud.set_objective("")
	await hud.card([[tr("UI_CH4A_DISHES"), 30, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	# Bulaşık dağı: kazanlar ve tencereler. Ağılın dışında, batı çitinin arkasında, Kadri'nin tentesinin önünde: nöbetçi
	# "Bu sefer çadır yok. Mutfağa" diyor, sahne aynı ağılda, esir çadırının dibinde açılıyordu. Oyuncunun sırtı çite dönük
	var pile := Node3D.new()
	pile.position = Vector3(-14.4, 0, 0.4)
	pile.rotation.y = PI * 0.5
	camp.add_child(pile)
	_kadri_tentesi(pile)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var yeni := Mutfak.acik() and GModel.var_mi("kazan")
	if yeni:
		_bulasik_dagi(pile)
	for i in (0 if yeni else 26):
		var y := float(i / 6) * 0.35
		var p := Vector3(rng.randf_range(-0.9, 0.9) * (1.0 - y * 0.25), 0.2 + y, rng.randf_range(-0.6, 0.6))
		Props.cyl(pile, rng.randf_range(0.18, 0.34), rng.randf_range(0.16, 0.3), p, [Color("8a8a8e"), Color("b87a3a"), Color("6a6a70")][i % 3], Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)), 8)
	# Konuşan Aşçıbaşı Kadri: önlüklü, bulaşık dağının yanında (kendi cümlelerini söylemesi için sahnede olmalı)
	var kadri := Person.new({"face": "kadri", "coat": Color("f3efe4"), "pants": Color("6a5a48"), "hat": "cook", "mustache": true,
		"hair": Color("2a1e14"), "apron": Color("e8e2d4"), "skin": Color("d9a07a")})
	kadri.position = pile.transform * Vector3(-1.2, 0, 0.5)
	camp.add_child(kadri)
	player.global_position = pile.global_transform * Vector3(-0.5, 0.05, 2.8)
	# Kadri bulaşık dağının solunda, ikisi birlikte kadrajda
	player.face(pile.global_transform * Vector3(-0.8, 1.2, 0.2))
	kadri.face_toward(player.global_position)
	if not Scenery.HALK0:
		kadri.give_tool("ladle")      # elinde kepçe, ocağın başında (kolları sarkık dimdik duruyordu)
	await hud.fade_to(0.0, 0.6)
	await _say("SPK_KADRI", "D4A_K_DISHES")
	if Stage.fast() or _sahanlar.size() < 3 or GameState.shots_dir != "":
		await _t("D4A_T_DISHES")
		await _say("SPK_KADRI", "D4A_K_DISHES2")
	else:
		await _yika(pile, kadri)
	GameState.meet("kadri")         # bulaşıkta tanışıldı (12B'de "Kadri'yi tanımıyor" sayılıyordu)


## "Önce bulaşık": Tolga kovanın başına çöker, üç isli sahanı ovar (A / D); sözler iş sürerken akar. Oyuncu bulaşığın
## önünde üç söz dinleyip bölümü bitiriyordu, tek kap yıkanmıyordu.
var _sahanlar: Array[Node3D] = []


func _yika(pile: Node3D, kadri: Person) -> void:
	var bitti := [false]
	var soz := func() -> void:
		await _t("D4A_T_DISHES")
		await _say("SPK_KADRI", "D4A_K_DISHES2")
		bitti[0] = true
	player.select_item(0, false)
	player.sit_view(true)
	player.global_position = pile.global_transform * Vector3(0.25, 0.05, 2.2)
	hud.set_objective(tr("UI_OBJ4A_DISHES"))
	hud.set_prompt(GameState.tr_pad("UI_HINT4A_WASH"))
	player.set_meta("bakis_tut", true)      # Kadri konuşurken eller işin başında kalır
	const UST := Vector3(0.25, 0.62, 1.52)
	var bak := pile.global_transform * Vector3(0.18, 0.62, 1.4)
	player.face(bak)
	soz.call()
	for k in 3:
		var sh := _sahanlar[k]
		var r := 0.17 * (1.0 - 0.12 * k)
		var tw := create_tween().set_parallel()
		tw.tween_property(sh, "position", UST, 0.55).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sh, "rotation:x", 0.85, 0.55)
		await tw.finished
		var x := 0.0
		var son := 0
		var sayi := 0
		var t := 0.0
		var hatirlat := hud.hatirlatici()      # sahan kendi kendine temizlenmez: boş duranın istemi yeniden parlar
		while sayi < 6 and (t < 8.0 or not GameState.autotest):
			await get_tree().process_frame
			if get_tree().paused:
				continue
			hatirlat.call()
			var dt := get_process_delta_time()
			t += dt
			x = move_toward(x, Input.get_axis("move_left", "move_right") * r * 0.7, dt * 0.95)
			sh.position = UST + Vector3(-x * 0.15, -absf(x) * 0.12, 0)
			sh.rotation.z = -x * 0.7
			# Sol el kenarda, sağ el içini ovar
			var kam := player.camera
			var sol := kam.to_local(sh.to_global(Vector3(-r, 0.22 * (1.0 - 0.12 * k), 0.0)))
			var sag := kam.to_local(sh.to_global(Vector3(x, 0.17, 0.04)))
			var ek := kam.global_basis.inverse() * (sh.global_basis * Vector3(0, 0, -1)).normalized()
			player.iki_tut(sol, ek, sag, kam.global_basis.inverse() * (sh.global_basis * Vector3(1, 0, -0.4)).normalized())
			if absf(x) > r * 0.45 and int(signf(x)) != son:
				son = int(signf(x))
				sayi += 1
				Audio.sfx("dok" if sayi % 3 == 0 else "bez", -9.0 if sayi % 3 == 0 else -2.5, 1.1 + 0.02 * sayi)
		if sh.get_child_count() > 1:
			(sh.get_child(0) as Node3D).visible = false
			(sh.get_child(1) as Node3D).visible = true
		Audio.sfx("dok", -5.0, 1.07)
		player.release_both()
		var tw2 := create_tween().set_parallel()
		tw2.tween_property(sh, "position", Vector3(-0.74, 0.3 + 0.075 * k, 1.5), 0.6).set_trans(Tween.TRANS_SINE)      # ters kapanır
		tw2.tween_property(sh, "rotation", Vector3(PI, 0, 0), 0.6)
		await tw2.finished
		Audio.sfx("kap", -18.5, 1.21)
	hud.set_prompt("")
	while not bitti[0]:
		await get_tree().process_frame
	player.remove_meta("bakis_tut")
	player.sit_view(false)
	hud.set_objective("")
	player.face(kadri.global_position + Vector3(0, 1.5, 0))
	kadri.emote("nod")
	await _wait(1.2)


## Bulaşığın ardında Kadri'nin tentesi: tezgâhta ekmek ve sebze, altında çuval, fıçı ve odun; direkte fener.
func _kadri_tentesi(k: Node3D) -> void:
	if not Mutfak.acik():
		Night.tent(k, Vector3(1.6, 0, -4.2), 2.0)
		return
	Mutfak.tente(k, Vector3(0.3, 0, -3.7), Vector2(4.4, 2.6))
	var o := Vector3(0.5, 0, -3.5)
	GModel.koy(k, "ordugah_tezgah", o, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.2}))
	var b := Mutfak.Boya.new()
	for q: Array in [[-0.9, 0.0, 0.0, 0.3], [-0.62, 0.0, -0.08, 1.2], [-0.76, 0.085, -0.03, 2.1]]:
		Mutfak.somun(b, o + Vector3(q[0], 0.9 + float(q[1]), q[2]), q[3])
	Mutfak.lahana(b, o + Vector3(0.8, 0.9, 0.0), 0.4)
	Mutfak.lahana(b, o + Vector3(0.55, 0.9, -0.12), 1.9, 0.88)
	for i in 4:
		Mutfak.sogan(b, o + Vector3(0.2 + 0.09 * (i % 3), 0.9, 0.12 + 0.05 * (i % 2)), i * 1.7)
	for i in 2:
		Mutfak.heveng(b, k, Vector3(-1.5 + i * 0.35, 3.0, -2.4), 0.7 - 0.12 * i)
	for q: Array in [[Vector3(1.95, -0.03, -2.75), 15.0, 1.1, "a8824a", "7a5626"], [Vector3(2.0, -0.03, -3.4), 130.0, 1.0, "c4b494", "a8987a"]]:
		Mutfak.esya(k, "esya_barut_torbasi", q[0], Vector3(0.54, 0.66, 0.5) * float(q[2]), q[1], {"ton": Color(0.86, 0.74, 0.56)})
		Mutfak.tane(b, (q[0] as Vector3) + Vector3(0, 0.62 * float(q[2]), 0), 0.165 * float(q[2]), 0.07, Color(q[3]), Color(q[4]))
	b.kur(k, "TenteErzak")
	Mutfak.fici(k, Vector3(-1.35, 0, -4.4), 40.0)
	Mutfak.fici(k, Vector3(-0.6, 0, -4.55), 200.0, 0.92)
	Mutfak.esya(k, "esya_fener", Vector3(1.0, 2.36, -2.4), Vector3(0.22, 0.36, 0.22), 20.0)
	Stage.rope(k, Vector3(1.0, 3.02, -2.4), Vector3(1.0, 2.7, -2.4), 0.0, 0.008, Color("8a7048"))
	Flame.glow(k, Vector3(1.0, 2.52, -2.4), 0.7, 0.45, Color("ffe0a0"), Color("ff9a3a"))
	var l := OmniLight3D.new()
	l.position = Vector3(1.0, 2.3, -2.6)
	l.light_color = Color("ffb060")
	l.light_energy = 1.1
	l.omni_range = 4.5
	k.add_child(l)


## ASCI 44: bulaşık dağı 26 düz silindirdi (gri ve turuncu kütük yığını gibi). Şimdi yan yatmış isli kazanlar, üst üste kâseler,
## çömlekler, kepçeler, su dolu kova ve yıkanmışların tahtası. Yeri ve boyu aynı.
func _bulasik_dagi(pile: Node3D) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 7
	# [yer, çap, eğim]: dik duranlar yerde; yan yatanlar kendi karnının üstünde (y = yarıçap); küçüğü büyüğünün ağzında
	for q: Array in [[Vector3(-0.35, 0.0, -0.55), 0.84, Vector3(0, 30, 0)], [Vector3(0.32, 0.31, -0.62), 0.64, Vector3(88, 62, 0)], [Vector3(0.2, 0.27, 0.12), 0.55, Vector3(87, -28, 0)],
			[Vector3(1.25, 0.0, -0.35), 0.6, Vector3(0, 100, 0)], [Vector3(-0.35, 0.5, -0.55), 0.46, Vector3(14, 20, 9)]]:
		var tut := Node3D.new()
		tut.position = q[0]
		tut.rotation_degrees = q[2]
		pile.add_child(tut)
		# "kazan" modeli ocağıyla (odun, köz, alev) gelir: devrik kazanın altında ateş yanıyordu. Bulaşıkta sade kazan
		if Mutfak.esya(tut, "esya_kazan", Vector3.ZERO, Vector3(q[1], float(q[1]) * 0.8, q[1])) == null:
			GModel.koy(tut, "kazan", Vector3.ZERO, 0.0, {"boy": q[1], "kat": "metal"})
	# Yıkanan kâseler sandığın üstünde, ters kapatılmış kuleler (oylama 1: dolu kâseler çıplak toprakta üst üsteydi)
	# Alçak tahta sıra (sandığın üstü dardı, kenardaki kule boşlukta duruyordu)
	Mutfak.kalaslar(pile, [[Vector3(1.3, 0.045, 0.3), Vector3(1.0, 0.445, 0.6), Color("7a5c3e")], [Vector3(1.3, 0.045, 0.3), Vector3(1.01, 0.445, 0.91), Color("6e5238")]])
	Mutfak.direkler(pile, [[Vector3(0.48, -0.05, 0.56), Vector3(0.52, 0.42, 0.6), 0.04], [Vector3(1.52, -0.05, 0.56), Vector3(1.48, 0.42, 0.6), 0.04], [Vector3(0.48, -0.05, 0.96), Vector3(0.52, 0.42, 0.91), 0.04],
		[Vector3(1.52, -0.05, 0.96), Vector3(1.48, 0.42, 0.91), 0.04], [Vector3(0.52, 0.4, 0.5), Vector3(0.52, 0.4, 1.02), 0.03], [Vector3(1.48, 0.4, 0.5), Vector3(1.48, 0.4, 1.02), 0.03]], Color("6e5238"), 8)
	var kb := Mutfak.Boya.new()
	for t in 6:
		var kp := Vector3([0.55, 0.8, 1.06, 1.33, 0.7, 1.2][t], 0.468, [0.62, 0.6, 0.63, 0.61, 0.88, 0.89][t])
		Mutfak.kase_kule(kb, kp, [5, 3, 4, 2, 2, 3][t], rn, 1.05, true)
	# Dizilmiş bakır sahanlar ve ıslak bez: yıkananlar kuruyor
	_sahanlar.clear()
	for i in 3:
		var sh := Node3D.new()
		sh.position = Vector3(0.05 - i * 0.02, 0.0, 0.52 - i * 0.32)
		pile.add_child(sh)
		var olcu := Vector3(0.36, 0.26, 0.36) * (1.0 - 0.12 * i)
		Mutfak.esya(sh, "esya_kazan", Vector3.ZERO, olcu, i * 80.0, {"doygunluk": 0.3, "ton": Color(0.4, 0.37, 0.35)})      # isli
		var tm := Mutfak.esya(sh, "esya_kazan", Vector3.ZERO, olcu, i * 80.0) as Node3D
		if tm:
			tm.visible = false
		_sahanlar.append(sh)
	Mutfak.kalaslar(pile, [[Vector3(0.62, 0.035, 0.46), Vector3(-0.74, 0.02, 1.5), Color("7a5c3e")]])      # yıkananın konduğu tahta
	kb.kur(pile, "Kaseler")
	for q: Array in [[Vector3(-0.95, 0, -0.75), 0.36, Vector3.ZERO], [Vector3(0.85, 0.16, 0.1), 0.32, Vector3(88, 0, 0)], [Vector3(1.75, 0, -0.55), 0.4, Vector3.ZERO]]:
		Mutfak.esya(pile, "esya_toprak_comlek", q[0], Vector3.ONE * float(q[1]), rn.randf() * 360.0, {"egim": q[2]})
	for i in 6:
		Mutfak.esya(pile, "esya/el/esya_tahta_kasik", Vector3(-0.35 + i * 0.13, 0.012, 0.95 + 0.06 * (i % 2)), Vector3(0.3, 0.035, 0.06), rn.randf_range(40, 130), {"ana": ""})
	Mutfak.esya(pile, "esya_kova", Vector3(-0.2, 0, 1.15), Vector3(0.38, 0.44, 0.38), 40.0)
	Mutfak.esya(pile, "esya_kova", Vector3(0.28, 0, 1.45), Vector3(0.36, 0.42, 0.36), 200.0)
	# Gece bulaşığı karanlıkta yıkanmaz: su ısıtılan küçük ocak, Kadri'nin öbür yanında (yüzünü de o aydınlatır)
	Mutfak.ocak(pile, Transform3D(Basis(Vector3.UP, 0.6), Vector3(-2.35, 0, 0.75)))
	var isik := OmniLight3D.new()
	isik.position = Vector3(-2.1, 0.95, 1.05)
	isik.light_color = Color("ff9a4a")
	isik.light_energy = 1.7
	isik.omni_range = 5.5
	isik.omni_attenuation = 1.3
	pile.add_child(isik)


# ---------------------------------------------------------------- 4b · deniz surları

func _run_4b() -> void:
	player.move_mode = "script"
	player.gravity_on = false
	player.global_position = SeaWalls.CHAIN_START + Vector3(0, 0.25, 0)
	player.face(SeaWalls.CHAIN_END + Vector3(0, 1.6, 0))
	walls.niko.look_target = player
	_capture_mouse()
	await hud.fade_to(0.0, 0.6)
	hud.set_objective(tr("UI_OBJ4B_CHAIN"))
	_denge_ipucu()
	var meter := BalanceMeter.new()
	meter.label_text = tr("UI_BALANCE")
	meter.show_keys = true
	meter.name = "Balance"
	hud.add_child(meter)
	var vp := get_viewport().get_visible_rect().size
	meter.position = Vector2((vp.x - meter.size.x) / 2.0, vp.y * 0.24)   # hedef kutusunun altında (üstüne biniyordu)
	phase = "balance"
	# Açılış sözlerinin hepsi denge kurulurken söylenir (_isinma): Tolga ağır ağır ilerler ama düşmez (söz çığlıkla
	# kesilmesin); yürüyüşün hızı ve düşme söz bitince başlar. 30 sn donuk dinleniyordu.
	_isinma = true
	await _t("D4B_T_01")
	await _t("D4B_T_01_DAY")          # 2.3 sabah zincirde bitiyordu, 4b gece başlıyor: aradaki gün
	await _h("D4B_H_02")
	if "selfie" in GameState.bag:
		# Selfie çubuğu denge sırığı olur: elde tutulur
		player.show_prop("pole", 600.0)
		hud.bark("SPK_TOLGA", "D4B_T_SELFIE", 4.0)
		while hud.is_talking():
			await get_tree().process_frame
			_soz_gec()
	_isinma = false
	while phase == "balance":
		await get_tree().process_frame
	player.balance_arms(INF)
	player.drop_prop()
	meter.queue_free()
	if _outcome == "4b.3":
		# Zincirden suya: gövde düşer, sonra karartma (eskiden yerinde kalıp kararıyordu)
		var drop := create_tween()
		drop.tween_property(player, "global_position", player.global_position + Vector3(signf(_tilt) * 0.6, -1.4, 0), 0.05 if GameState.autotest else 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await drop.finished
		await _fell()
		return
	# Rıhtım: Niko'nun fırlattıklarından kaç. Zincirin ucundan rıhtıma tırmanış karartmada (ışınlanıyordu)
	await hud.fade_to(1.0, 0.35)
	player.move_mode = "walk"
	player.gravity_on = true
	player.global_position = Vector3(0.6, SeaWalls.QUAY_Y + 0.05, -0.9)
	player.camera.rotation.z = 0.0
	player.face(Vector3(SeaWalls.GATE_X, 1.8, -1.5))
	Audio.step_surface = "stone"
	_kapi_hedefi()
	# Niko surun tepesinden seslenir: ona bakılır, sonra kapıya
	player.face(walls.niko.global_position + Vector3(0, 1.4, 0))
	await hud.fade_to(0.0, 0.4)
	walls.niko.set_meta("afar", true)
	await _say("SPK_NIKO", "D4B_N_03" if GameState.flags.get("fez", true) else "D4B_N_03_NOFEZ")
	walls.niko.remove_meta("afar")
	player.face(Vector3(SeaWalls.GATE_X, 1.8, -1.5))
	# Sayfalar rıhtımda, kapı sahnesini başlatan çizgiden önce
	var sayfa := Lore.scatter(self, "4", [Vector3(-2.0, SeaWalls.QUAY_Y + 0.01, -1.0), Vector3(6.0, SeaWalls.QUAY_Y + 0.01, -1.0), Vector3(13.5, SeaWalls.QUAY_Y + 0.01, -1.0)])
	if sayfa:
		sayfa.sozde_al = true         # rıhtımda söz hiç susmuyor: üstünden geçilen sayfa alınmıyordu
	player.frozen = false
	_throw_t = 0.0            # ilk atış hemen gelir
	player.speed_mult = RIHTIM_HIZ
	phase = "quay"
	while phase == "quay":
		await get_tree().process_frame
	player.speed_mult = 1.0
	if _outcome == "4b.3":
		await _fell()
		return
	await _gate()


func _balance_step(delta: float) -> void:
	if _busy:
		return
	var total := SeaWalls.CHAIN_START.distance_to(SeaWalls.CHAIN_END)
	# Baştan sona aynı yürüyüş: W ile adım atar, basmayan ağır ağır ilerler, S durur (söz boyunca yolun beşte birinde
	# duruyor, sonra W'ye bakmadan koşturuyordu). Bu hızla açılış sözleri de Niko'nunkiler de zincirin üstünde biter
	if GameState.autotest:
		_chain_s += delta * (0.82 if _isinma else 1.8)
	else:
		_zincir_hiz = move_toward(_zincir_hiz, lerpf(0.45, 0.82, maxf(Input.get_axis("move_back", "move_forward"), 0.0)) if not Input.is_action_pressed("move_back") else 0.0, delta * 1.2)
		# Sözler sırasını beklerken adım yumuşakça kısalır (W'ye basan, zincirin ucunda 11 sn yerinde sayıyordu)
		var tavan := total * (0.6 if _isinma else (1.0 if GameState.flags.has("_n2") else 0.8))
		_chain_s += delta * _zincir_hiz * (1.0 if GameState.flags.has("_n2") else clampf((tavan - _chain_s) / 5.0, 0.3, 1.0))
	# Niko'nun iki sözü gelmeden, tavuğu burnunun dibinden geçmeden zincir bitmez
	if _outcome == "" and (not _zincir_tavuk or (GameState.play_time - _tavuk_t < 2.2 and not Stage.fast())):
		_chain_s = minf(_chain_s, total - 0.25)
	var t := GameState.play_time      # duraklatmada akmaz
	var noise := sin(t * 1.3) * 0.9 + sin(t * 2.9 + 1.0) * 0.6 + sin(t * 0.7 + 2.0) * 0.5
	if "selfie" in GameState.bag:
		noise *= 0.55
	noise *= 1.0 + 0.3 * smoothstep(0.66, 0.9, _chain_s / total)      # sura yaklaştıkça dalga taştan geri döner
	var input := Input.get_axis("move_left", "move_right")
	if GameState.autotest:
		input = 0.0 if GameState.autotest_variant == "fall" else -clampf(_tilt * 3.0 + _tilt_v, -1.0, 1.0)
	# D ibreyi sağa, A sola iter: sola kayan ibreyi D ile ortaya getir
	_tilt_v += ((noise * 0.9 + _tilt * 1.1) * (0.35 if _isinma else 1.0) + input * 2.6) * delta
	_tilt_v *= pow(0.97, delta * 60.0)      # sönüm kare hızından bağımsız (60 fps'deki eski değer)
	_tilt += _tilt_v * delta
	if GameState.autotest and GameState.autotest_variant == "fall":
		_tilt += delta * 0.8
	if _isinma and absf(_tilt) > 0.45:
		_tilt = signf(_tilt) * 0.45      # yürüyüş toparlanabilir bir eğimle başlar
		_tilt_v = 0.0
	var m := hud.get_node_or_null("Balance") as BalanceMeter
	if m:
		m.value = _tilt
	var p := SeaWalls.CHAIN_START.lerp(SeaWalls.CHAIN_END, clampf(_chain_s / total, 0.0, 1.0))
	player.global_position = p + Vector3(_tilt * 0.3, 0.25 + absf(sin(_chain_s * 2.2)) * 0.04, 0)
	player.camera.rotation.z = -_tilt * 0.35
	player.balance_arms(_tilt)
	if absf(_tilt) >= 1.0:
		player.balance_arms(INF)
		player.flail(1.4)
		hud.bark("SPK_TOLGA", "D2_T_FALL_SCREAM", 2.0, true)
		_outcome = "4b.3"
		GameState.flags["fell_chain"] = true
		phase = "fallen"
		return
	if _chain_s >= total:
		phase = "walked"
	# Niko lafı
	var progress := _chain_s / total
	if progress > 0.15 and not _isinma and not GameState.flags.has("_n1"):
		GameState.flags["_n1"] = true
		hud.bark("SPK_NIKO", "D4B_N_01" if GameState.flags.get("fez", true) else "D4B_N_01_NOFEZ", 3.5)
	elif progress > 0.55 and not _isinma and GameState.flags.has("_n1") and not hud.is_talking() and not GameState.flags.has("_n2"):
		GameState.flags["_n2"] = true
		hud.bark("SPK_NIKO", "D4B_N_02", 3.5)
	elif progress > 0.78 and GameState.flags.has("_n2") and not _zincir_tavuk and _outcome == "" and (not hud.is_talking() or progress > 0.97):
		_zincir_tavuk = true
		_tavuk_t = GameState.play_time
		_zincire_tavuk(p)


var _zincir_hiz := 0.45
var _tavuk_t := -INF
var _zincir_tavuk := false        # "Tavuk kaldı. Onu atarım": attı


## Niko'nun ilk tavuğu zincirin üstüne gelir: Tolga'nın burnunun dibinden geçer, ibreyi bir kez sarsar, kanat çırparak
## rıhtıma konar (söylenen tehdit hiç gelmiyordu)
func _zincire_tavuk(p: Vector3) -> void:
	Audio.sfx("kanat", -4.0, 1.07)
	var c := Chicken.new()
	c.flapping = true
	walls.add_child(c)
	var a := walls.niko.global_position + Vector3(0.3, 1.8, 0.4)
	var yan := 1.0 if _tilt <= 0.0 else -1.0            # ibrenin boş yanına iter: düşürmesin, sarssın
	var b := p + Vector3(-0.35 * yan, 1.35, -2.4)      # göz hizasında, tam önünden (kadrajın üst köşesinden geçip görünmüyordu)
	var d := Vector3(1.6, SeaWalls.QUAY_Y, -1.5)
	var hizli := Stage.fast()
	var tw := c.create_tween()
	tw.tween_method(func(f: float) -> void:
		c.global_position = a.lerp(b, f) + Vector3(0, sin(f * PI) * 0.4, 0)
		c.look_at(b + Vector3(0.01, 0, 2.0), Vector3.UP, true), 0.0, 1.0, 0.05 if hizli else 1.3)
	tw.tween_callback(func() -> void:
		Audio.sfx("tavuk_urk", 1.5)
		if phase == "balance":
			_tilt_v += 0.6 * yan
			player.shake(0.5)
			player.flail(0.5))
	tw.tween_method(func(f: float) -> void:
		c.global_position = b.lerp(d, f) + Vector3(0, sin(f * PI) * 0.9, 0)
		c.look_at(d + Vector3(0.01, c.global_position.y - d.y, -3.0), Vector3.UP, true), 0.0, 1.0, 0.05 if hizli else 1.3)
	tw.tween_callback(func() -> void:
		c.flapping = false
		_sepete_don(c))


func _quay_step(delta: float) -> void:
	if _busy:
		return
	var px := player.global_position.x
	# Niko surun tepesinde oyuncuyla birlikte yürür
	var n := walls.niko
	n.position.x = lerpf(n.position.x, px + 3.0, clampf(delta * 1.5, 0.0, 1.0))
	if GameState.autotest:
		player.global_position = Vector3(SeaWalls.GATE_X - 1.0, SeaWalls.QUAY_Y + 0.05, -1.2)
	if player.global_position.y < SeaWalls.QUAY_Y - 0.6:
		_outcome = "4b.3"
		GameState.flags["fell_quay"] = true
		phase = "fallen"
		return
	# Kapıda atış durur, kalan sözler (son tavuk, Sinerji) oyuncu serbestken söylenir ve tuşla geçilir; kapı sahnesi
	# ardından başlar. Oyuncu burada 14 sn donuk bekliyordu.
	var kapida := _kapida()
	player.speed_mult = 1.0 if kapida else RIHTIM_HIZ
	if kapida and _chickens >= 4 and not _son_ucuyor and not _sinerji_soz and (_ad_bitiyor() or (not hud.is_talking() and not hud.chain_busy())):
		phase = "gate_reached"
		return
	if kapida != _kapi_hedef:
		_kapi_hedef = kapida
		if kapida:
			walls.niko.set_meta("afar", true)
			# Kapı kapalı, Niko daha yukarıda: iş, son atılan tavuk (yere inene dek düşeceği yer)
			_tavuk_yeri = player.global_position + Vector3(1.0, 0, 0.6)
			hud.set_objective(tr("UI_OBJ4B_HEN"), func() -> Vector3: return sinerji.global_position if is_instance_valid(sinerji) else _tavuk_yeri, 0.6)
		else:
			_kapi_hedefi()
	if kapida:
		_soz_gec()
	# Dört tavuğu bekleyen yok (yedinci atış 11. sn'de, yol 5 sn): kapıya yaklaşana son tavuk hemen atılır. Havada eşya ya
	# da süren ses varsa bekler.
	if px > SON_ATIS_X and _chickens < 4 and _ucan == 0 and _sustu():
		_throw_t = ATIS_ARA
		_throw(true)
	# Ad koyma: oyuncu tavuğa bakınca; bakmayan da beklemez
	if _sinerji_soz and kapida and not GameState.autotest and _ad_bek < 1.8 and is_instance_valid(sinerji) and not _bakiyor(sinerji.global_position, 20.0):
		_ad_bek += delta
		return
	if _sinerji_soz and _sustu():
		_sinerji_soz = false
		if kapida:
			_ad_koy()
		else:
			sinerji.follow = player
			hud.bark("SPK_TOLGA", "D4B_T_SINERJI", 3.5)
	if kapida or hud.chain_busy():
		_throw_t = maxf(_throw_t, 0.9)
		return
	_throw_t -= delta
	if _throw_t <= 0.0:
		_throw_t = ATIS_ARA
		_throw()


const ATIS_ARA := 1.25            # 1,8 sn'de bir atışla yol iki atışta bitiyordu; şimdi kapıya dek beş altı
const RIHTIM_HIZ := 0.78          # "Başını eğ": eğik, ıslak taşta temkinli adım
var _ad_bek := 0.0
var _tavuk_yeri := Vector3.ZERO   # son tavuğun düşeceği yer


## Oyuncunun bakışı bu noktaya aci dereceden yakın mı
func _bakiyor(p: Vector3, aci: float) -> bool:
	var c := player.camera
	return rad_to_deg((-c.global_transform.basis.z).angle_to(p - c.global_position)) < aci


## Oyuncu kapının önünde (atış buraya gelmez)
func _kapida() -> bool:
	return phase == "quay" and player.global_position.x > SeaWalls.GATE_X - 1.8


func _kapi_hedefi() -> void:
	hud.set_objective(tr("UI_OBJ4B_GATE"), Vector3(SeaWalls.GATE_X, SeaWalls.QUAY_Y + 1.4, SeaWalls.WALL_Z + 0.5))


## Söz bitti mi. Kısa sözün altyazısı sesinden 1 sn uzun durur ("Ay!"): sıradaki söz onu beklemez.
func _sustu() -> bool:
	return not _geciliyor and not hud.line_open and (not hud.is_talking() or (hud._bark_busy and not hud._voice.playing))


## Süren ayak üstü sözü oyuncu tuşla geçer (Boşluk zıplatır, geçmez)
func _soz_gec() -> void:
	if _geciliyor or hud.line_open or not hud.is_talking() or get_tree().paused:
		return
	if hud._pressed("advance") and (player.frozen or not Input.is_action_just_pressed("jump")):
		_geciliyor = true
		await hud.cut_voice()
		_geciliyor = false


## Kapıda ad koyma: tavuk düştüğü yerde, oyuncunun önünde durur; söz bitince peşine takılır
func _ad_koy() -> void:
	var c := sinerji
	var y0 := c.position.y
	var d := player.global_position - c.global_position
	c.rotation.y = atan2(d.x, d.z)
	# Üç kez kanat çırpıp zıplar: yerde dururken altyazı kutusunun ardında kalıyordu
	c.flapping = true
	var tw := c.create_tween().set_loops(3)
	tw.tween_property(c, "position:y", y0 + 0.75, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position:y", y0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.45)
	tw.finished.connect(func() -> void: c.flapping = false)
	await hud.say_chain([["SPK_TOLGA", "D4B_T_SINERJI"]])
	if not is_instance_valid(c):
		return
	tw.kill()
	c.flapping = false
	if _outcome == "":
		c.position.y = y0
		c.follow = player


## Tavuğun adı söylendi, sesin son yarım saniyesi: kararma sözün ardındaki soluğu beklemez
func _ad_bitiyor() -> bool:
	var s := hud.ses_durum()
	return s[0] == "D4B_T_SINERJI" and s[2] - s[1] < 0.5


## Atış repliği: her replik bir kez (her 1,8 sn'de aynı cümle tekrar etmesin). Söz sözü kesmez (incir ve kalkan hep
## ortasından kesiliyordu; uyarıyı kırmızı halka ve uçuş sesi verir) ve sıraya girmez: konuşma sürerken atılanın sözü
## bir sonrakinde gelir. Söylendiyse true.
var _barked := {}
func _throw_bark(key: String) -> bool:
	if _barked.has(key) or _sinerji_soz or _son_ucuyor or hud.is_talking():
		return false
	_barked[key] = true
	hud.bark("SPK_NIKO", key, 1.6)
	return true


## Niko bir şey fırlatır: yere düşeceği yer 1.1 sn önceden kırmızı halkayla belli olur.
## zorla: sırası gelmeden atılan son tavuk (Sinerji). Fazladan atıştır: oyuncunun yanına düşer, darbe saymaz.
func _throw(zorla := false) -> void:
	if not zorla:
		_throws += 1
	var kinds := ["chicken", "sack", "chicken", "shield", "chicken", "sack", "chicken", "shield", "sack"]
	var kind: String = kinds[(_throws - 1) % kinds.size()]
	if zorla:
		kind = "chicken"
		_chickens = 3
	if kind == "chicken" and _chickens >= 4:
		kind = "sack"
	var son := kind == "chicken" and _chickens == 3
	if son:
		_son_ucuyor = true
	_ucan += 1
	var lead := player.velocity * 0.9
	lead.y = 0.0
	var target := player.global_position + lead
	if not zorla and _throws % 2 == 0:
		target.x += 1.9            # sık atışın yarısı önünü keser: düz yürüyeni bulmaz, darbe sayısı eskisi kadar kalır
	if zorla:
		target += Vector3(1.3, 0, -1.3 if target.z > -1.5 else 1.3)
		if _kapida():      # duran oyuncunun baktığı yere, altyazı kutusunun üstünde kalacak uzaklığa: halkayı ve tavuğu görür
			var bak := -player.camera.global_transform.basis.z
			target = player.global_position + Vector3(bak.x, 0, bak.z).normalized() * 3.6
	target.x = clampf(target.x, -3.0, SeaWalls.GATE_X + (2.3 if zorla else 1.0))
	target.z = clampf(target.z, SeaWalls.WALL_Z + 0.5, -0.4)
	if zorla and Vector2(target.x - player.global_position.x, target.z - player.global_position.z).length() < 1.2:
		target.x = player.global_position.x - 1.6
	target.y = SeaWalls.QUAY_Y + 0.02
	target = _engelsiz(target)
	if zorla:
		_tavuk_yeri = target
	var marker := Props.ring(walls, 0.45, 0.6, target + Vector3(0, 0.02, 0), Color("ff3b30"), Vector3.ZERO, 2.0)
	marker.material_override = Props.mat(Color("ff3b30"), 2.0, false, "", false)
	Audio.sfx("whoosh_fly", -10.0, 1.2)
	var from := walls.niko.global_position + Vector3(0.3, 1.8, 0.4)
	var obj: Node3D
	match kind:
		"chicken":
			_chickens += 1
			var c := Chicken.new()
			c.flapping = true
			obj = c
			if son and _kapida():
				hud.say_chain([["SPK_NIKO", "D4B_N_THROW_CHICKEN_4"]])
			elif son:
				hud.bark("SPK_NIKO", "D4B_N_THROW_CHICKEN_4", 1.6, true)
			elif _throw_bark("D4B_N_THROW_CHICKEN_%d" % (_tavuk_soz + 1)):
				_tavuk_soz += 1
		"sack":
			obj = Node3D.new()
			Mutfak.esya(obj, "esya_barut_torbasi", Vector3.ZERO, Vector3(0.42, 0.54, 0.4), 30.0 * _throws, {"doygunluk": 0.45, "ton": Color(0.9, 0.8, 0.64)})
			_throw_bark("D4B_N_THROW_SACK")
		_:
			obj = Node3D.new()
			Mutfak.kalkan(obj, Vector3(0.3, 0, 0), Vector3.RIGHT, PI / 2.0, 0.62)      # yatık, göbeği yukarı
			_throw_bark("D4B_N_THROW_SHIELD")
	walls.add_child(obj)
	obj.global_position = from
	var dur := 1.1 if not GameState.autotest else 0.1
	var tw := create_tween()
	tw.tween_method(func(f: float):
		var p := from.lerp(target, f)
		p.y += sin(f * PI) * 2.5
		obj.global_position = p
		obj.rotation.x = f * 6.0 if kind != "chicken" else 0.0, 0.0, 1.0, dur)
	await tw.finished
	marker.queue_free()
	_ucan -= 1
	if son:
		_son_ucuyor = false
	if phase != "quay" and not zorla:
		obj.queue_free()
		return
	var d := Vector2(player.global_position.x - target.x, player.global_position.z - target.z).length()
	if d < 0.95 and not zorla and not _kapida():
		hits += 1
		player.shake(1.0)
		preload("res://scripts/ui/tutanak.gd").yaz("tavuk", 1.0)
		var hit_key := "D4B_T_HIT_%d" % mini(hits, 3)
		if hits == 2:
			hit_key = {"chicken": "D4B_T_HIT_2_CHICKEN", "shield": "D4B_T_HIT_2_SHIELD"}.get(kind, "D4B_T_HIT_2")
		Audio.sfx("darbe", -11.0)
		if not son or hits >= 3:      # "Son atış. ...Tavuk? Nereye gidiyorsun sen?" ortasından kesilmesin
			hud.bark("SPK_TOLGA", hit_key, 1.8, true)
		if hits >= 3:
			# Üçüncü darbe: rıhtımdan denize, kollar savrulur
			_busy = true
			player.flail(1.2)
			var fall := create_tween()
			fall.tween_property(player, "global_position", player.global_position + Vector3(0, -1.8, 1.8), 0.6)
			await fall.finished
			_busy = false
			_outcome = "4b.3"
			GameState.flags["fell_quay"] = true
			phase = "fallen"
	if kind == "chicken":
		var c := obj as Chicken
		c.flapping = false
		c.rotation.y = randf() * TAU
		if son and sinerji == null and _outcome != "4b.3":
			# Dördüncü tavuk geri dönmez: Tolga'nın peşine takılır
			sinerji = c
			if not _kapida():
				sinerji.follow = player
			GameState.flags["sinerji"] = true
			_sinerji_soz = true
			Audio.sfx("chicken", -10.0, 1.1)
		else:
			_sepete_don(c)
	else:
		_yerde_kal(obj, kind, target)


## Engelin (kayık, sandık) içine düşecek atış, geçidin açık yanına kayar
func _engelsiz(p: Vector3) -> Vector3:
	for e: Rect2 in _engeller:
		if e.grow(0.35).has_point(Vector2(p.x, p.z)):
			p.z = e.position.y - 0.5 if e.position.y > -1.8 else e.end.y + 0.5
	return p


var _engeller: Array[Rect2] = []      # rıhtımdaki siperlerin yeri (x, z)


## Rıhtım düz bir koridordu: bakmadan yürüyen dört adımda geçiyordu. Şimdi iki engelin arasından kıvrılır: önce deniz yanında
## iki sandık, sonra sur dibinde ters çevrilmiş kayık. Geçiş ikisinde de 1,5 m, hep açık.
func _rihtim_engelleri() -> void:
	var y := SeaWalls.QUAY_Y
	# Zincirin rıhtımdaki bağı: düz silindirdi. Yontulmuş kalın baba, belinde halat sargısı
	for n: Node in walls.get_children():
		if n is MeshInstance3D and (n as Node3D).position.distance_to(SeaWalls.CHAIN_END + Vector3(0.9, 0.0, -0.4)) < 0.05:
			(n as Node3D).visible = false
	var baba := SeaWalls.CHAIN_END + Vector3(0.75, -1.6, -0.4)
	Mutfak.direkler(walls, [[baba, baba + Vector3(0.03, 2.35, 0.02), 0.2], [baba + Vector3(0.62, 0, 0.1), baba + Vector3(0.6, 2.05, 0.08), 0.15]], Color("5a4632"), 41)
	for k in 4:
		Stage.rope_coil(walls, baba + Vector3(0.02, 1.86 + k * 0.05, 0.01), 0.225, 1.0, 0.026)
	Mutfak.sandik(walls, Vector3(4.75, y, -1.16), Vector3(0.78, 0.7, 0.7), 6.0)
	var ust := Mutfak.sandik(walls, Vector3(4.7, y, -0.42), Vector3(0.8, 0.72, 0.7), -4.0)
	Mutfak.kati(walls, Vector3(0.8, 1.2, 1.55), Vector3(4.72, y + 0.6, -0.78))      # üstüne sıçranıp geçilmesin
	DON.balik_sepeti(walls, Vector3(4.7, ust, -0.42), 5)
	_engeller.append(Rect2(4.3, -1.55, 0.85, 1.55))
	# Karaya çekilip ters çevrilmiş kayık: karnı yukarıda, küpeştesi taşta
	var alt := Node3D.new()
	alt.position = Vector3(10.2, y + 0.43, -1.95)
	alt.rotation.y = PI / 2.0
	walls.add_child(alt)
	DON.kayik(alt, Vector3.ZERO, 0.0, 0.62, Color("5a3a22"), Color("7a5a34"), {"tohum": 11, "kurek": false, "esya": false}).rotation.z = PI
	Mutfak.kati(walls, Vector3(2.8, 1.1, 0.8), Vector3(10.2, y + 0.55, -1.95))
	_engeller.append(Rect2(8.8, -2.4, 2.8, 0.85))


## Yere düşen çuval yarılır, inciri saçılır; kalkan yatar. İkisi de çarpışmasız kalır: rıhtım atılanlarla dolar (açık yerde
## siliniyorlardı)
func _yerde_kal(obj: Node3D, kind: String, yer: Vector3) -> void:
	obj.global_position = yer
	if kind == "sack":
		obj.rotation = Vector3(0, randf() * TAU, 1.35)
		obj.global_position.y += 0.17
		var b := Mutfak.Boya.new()
		var r := RandomNumberGenerator.new()
		r.seed = 40 + _throws
		for i in 11:
			var a := r.randf() * TAU
			var u := 0.25 + r.randf() * 0.42
			Mutfak.sogan(b, Vector3(cos(a) * u, 0.0, sin(a) * u), r.randf() * TAU, r.randf_range(0.42, 0.55))
		var sac := Node3D.new()
		walls.add_child(sac)
		sac.global_position = yer
		b.kur(sac, "Incir")
	else:
		obj.rotation = Vector3(0, randf() * TAU, 0)


## Tavuk sur dibine sarkıtılan sepete kendi yürür, sepet yukarı çekilir ("Tavuk döndü": duvarda kayboluyordu)
func _sepete_don(c: Chicken) -> void:
	if Stage.fast():
		c.queue_free()
		return
	var yer := Vector3(clampf(c.global_position.x + 1.3, -2.0, SeaWalls.GATE_X - 2.4), SeaWalls.QUAY_Y, SeaWalls.WALL_Z + 0.42)
	var ust := SeaWalls.QUAY_Y + SeaWalls.WALL_H + 0.5
	var s := Node3D.new()
	walls.add_child(s)
	s.position = Vector3(yer.x, ust, yer.z)
	Mutfak.sepetler(s, [Transform3D(Basis.from_scale(Vector3(0.3, 0.3, 0.3)), Vector3.ZERO)])
	for k in 3:
		var a := TAU * k / 3.0
		Stage.rope(s, Vector3(cos(a) * 0.27, 0.28, sin(a) * 0.27), Vector3(0, 0.75, 0), 0.0, 0.008, Color("8a7048"))
	var ip := Props.cyl(walls, 0.011, 1.0, Vector3(yer.x, ust, yer.z), Color("8a7048"), Vector3.ZERO, 5)
	ip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kay := func(y: float) -> void:
		if is_instance_valid(s) and is_instance_valid(ip):
			s.position.y = y
			var boy := maxf(ust - y - 0.75, 0.01)
			ip.scale.y = boy
			ip.position.y = ust - boy * 0.5
	var in_ := s.create_tween()
	in_.tween_method(kay, ust, yer.y, 1.0).set_trans(Tween.TRANS_SINE)
	await _tavuk_yuru(c, [yer + Vector3(0, 0, 0.55)])
	if in_.is_running():
		await in_.finished
	if not is_instance_valid(c) or not is_instance_valid(s):
		return
	c.reparent(s)
	c.position = Vector3(0, 0.06, 0)
	var cik := s.create_tween()
	cik.tween_method(kay, yer.y, ust, 2.6).set_trans(Tween.TRANS_SINE)
	await cik.finished
	if is_instance_valid(s):
		s.queue_free()
		ip.queue_free()


## Tavuk bu noktalardan yürür (göz önünde kaymaz)
func _tavuk_yuru(c: Chicken, noktalar: Array, hiz := 1.9) -> void:
	for p: Vector3 in noktalar:
		var t := 0.0
		while is_instance_valid(c) and c.is_inside_tree() and t < 5.0:
			var d := p - c.global_position
			d.y = 0.0
			if d.length() < 0.06:
				break
			var dt := get_process_delta_time() if not get_tree().paused else 0.0
			t += dt
			c.global_position += d.normalized() * minf(d.length(), hiz * dt)
			c.rotation.y = lerp_angle(c.rotation.y, atan2(d.x, d.z), clampf(dt * 10.0, 0.0, 1.0))
			await get_tree().process_frame


## "Benim tavuğum o. ...Seni seçmiş": Sinerji Tolga'nın arkasından dolanıp Niko'nun önüne gelir, Niko elini uzatır
## (tavuk hep oyuncunun sırtında kalıyor, Niko boşluktan söz ediyordu)
func _tavuk_ortaya() -> void:
	var c := sinerji
	if not is_instance_valid(c) or Stage.fast():
		return
	var n: Person = walls.niko
	c.follow = null
	var p := player.global_position
	var d := n.global_position - p
	d.y = 0.0
	var ara := d.length()
	d = d.normalized()
	var yan := d.cross(Vector3.UP)
	var s := -1.0            # hep soldan: Tolga'nın sağ elindeki eşya tavuğu da konduğu kolu da örtüyordu
	var y := SeaWalls.QUAY_Y
	var kis := func(q: Vector3) -> Vector3: return Vector3(q.x, y, clampf(q.z, SeaWalls.WALL_Z + 0.4, SeaWalls.QUAY_Z - 0.3))
	await _tavuk_yuru(c, [kis.call(p + yan * s * 0.9), kis.call(p + d * maxf(ara - 0.95, 0.7) + yan * s * 0.25)])
	if not is_instance_valid(c):
		return
	Audio.sfx("chicken", -10.0, 1.1)
	# Niko'nun uzattığı kola uçar: yerde kalınca altyazının altında, görünmüyordu
	_tunek = KolaTunek.kur(n)      # Tolga'nın elindeki eşyanın örtmediği kol
	if _tunek == null:
		return
	await _tunek.uzat()
	if not is_instance_valid(c):
		return
	await _tavuk_ucar(c, _tunek.yeri(c), 0.5)
	if not is_instance_valid(c):
		return
	_sinerji_ah = c._ah
	c._ah = null             # gövdeyi zemine oturtan yardımcı, kolda iken susar
	c._body.rotation = Vector3.ZERO
	_tunek.kondur(c)


var _tunek: Node
var _sinerji_ah


func _tavuk_ucar(c: Chicken, hedef: Vector3, sn: float) -> void:
	c.flapping = true
	Audio.sfx_at("kanat", c, -5.0, 1.18)
	var a := c.global_position
	var tw := create_tween()
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(c):
			c.global_position = a.lerp(hedef, f) + Vector3(0, sin(f * PI) * 0.35, 0), 0.0, 1.0, sn)
	await tw.finished
	if is_instance_valid(c):
		c.flapping = false


## "...Seni seçmiş": tavuk Niko'nun kolundan atlayıp Tolga'nın peşine takılır
func _tavuk_secer() -> void:
	var c := sinerji
	if not is_instance_valid(c):
		return
	var n: Person = walls.niko
	if is_instance_valid(_tunek):
		var gt := c.global_transform
		_tunek.birak()
		var p := player.global_position
		var d := p - gt.origin
		d.y = 0.0
		var in_ := p - d.normalized() * 0.55 + d.normalized().cross(Vector3.UP) * 0.5
		await _tavuk_ucar(c, Vector3(in_.x, SeaWalls.QUAY_Y, clampf(in_.z, SeaWalls.WALL_Z + 0.4, SeaWalls.QUAY_Z - 0.3)), 0.55)
		if not is_instance_valid(c):
			return
		c._ah = _sinerji_ah
	c.follow = player


## Niko'nun elindeki eşya (yay, kandil) bırakılır
func _niko_elinden(tur: String) -> Node3D:
	for e: Node in walls.niko.find_children("*", "Node3D", true, false):
		if e.has_meta("esya_tur") and str(e.get_meta("esya_tur")) == tur:
			return e as Node3D
	return null


func _gate() -> void:
	phase = "gate"
	player.frozen = true
	hud.set_objective("")
	var n := walls.niko
	n.remove_meta("afar")
	# Niko surun tepesinden kule merdiveniyle iner: iniş karartmada geçer (anında ışınlanmıyor)
	await hud.fade_to(1.0, 0.5)
	n.position = Vector3(SeaWalls.GATE_X, SeaWalls.QUAY_Y, SeaWalls.WALL_Z + 0.5)
	# İçeriden açılan kanattan çıkmış: kanat aralık, elinde yayı değil kandili
	walls.gate_leaves[0].rotation.y = deg_to_rad(34.0)
	var yay := _niko_elinden("bow")
	if yay:
		yay.queue_free()
	n.equip("lamp")
	# Oyuncu surun dibine girmiş ya da Niko'nun ineceği yerde duruyorsa kapının önüne alınır
	if player.global_position.z < SeaWalls.WALL_Z + 0.35 or player.global_position.distance_to(n.global_position) < 1.5:
		player.global_position = Vector3(SeaWalls.GATE_X - 1.7, SeaWalls.QUAY_Y + 0.05, -1.3)
	player.face(n.global_position + Vector3(0, 1.4, 0))
	await hud.fade_to(0.0, 0.6)
	await _eclipse()
	await _say("SPK_NIKO", "D4B_N_GATE")
	if GameState.flags.get("sinerji", false):
		await _tavuk_ortaya()
		await _say("SPK_NIKO", "D4B_N_CHICKEN")
		_tavuk_secer()
	# Eşya göster (isteğe bağlı)
	var keys: Array = []
	for id in GameState.bag:
		keys.append(Items.name_key(id))
	keys.append("UI_CH4_NOTHING")
	var c := await hud.choose(keys, 0.0, keys.size() - 1)
	if c >= 0 and c < GameState.bag.size():
		var item: String = GameState.bag[c]
		# Eşya ele alınır, Niko'ya uzatılır (elde leblebi dururken Niko "Venedik işi ayna" diyordu)
		player.hold_now(item)
		await _wait(0.4)
		player.hand_gesture("show")
		await _say("SPK_NIKO", "D4B_NIKO_" + ITEM_EMOJI_KEY[item])
		if item == "chickpeas":
			GameState.flags["niko_friend"] = true
			GameState.spend("chickpeas", "niko_leb_4b")
			await _wait(1.4)             # avucuna dökülür (Player._give_chickpeas)
		player.hold_default()
		Quests.menuden(hud, "niko", item)
	# ⏱ Fes kararı Niko'nun önünde
	await _say("SPK_NIKO", "D4B_N_HAT")
	var fez_pick := 1 if GameState.autotest_variant == "nofez" else 0
	# Fes zaten cepteyse seçenekler ona göre (Niko'nun sorusu da: line_variant _NOFEZ)
	var fez_keys := ["UI_CH4B_FEZ_ON", "UI_CH4B_FEZ_OFF"] if GameState.flags.get("fez", true) else ["UI_CH4B_FEZ_PUTON", "UI_CH4B_FEZ_HIDE"]
	var f := await hud.choose(fez_keys, 6.0, fez_pick)
	var was_fez: bool = GameState.flags.get("fez", true)
	if f == 1:
		GameState.flags["fez"] = false
		hud.set_fez(false)
	elif f == 0:
		GameState.flags["fez"] = true
		hud.set_fez(true)
	if f >= 0 and was_fez != GameState.flags.get("fez", true):
		player.show_prop("fez", 1.0)        # fes elde: başından cebe ya da cepten başa
	var yol: Array = []           # kapı açıldıktan sonra yürürken konuşulanlar
	if GameState.flags.get("fez", true):
		_outcome = "4b.1"
		await _say("SPK_NIKO", "D4B_N_SPY")
		yol = [["SPK_TOLGA", "D4B_T_SPY"], ["SPK_NIKO", "D4B_N_SPY2"]]
	else:
		_outcome = "4b.2"
		await _say("SPK_NIKO", "D4B_N_MERCHANT")
		yol = [["SPK_TOLGA", "D4B_T_MERCHANT"], ["SPK_NIKO", "D4B_N_MERCHANT2"]]
	# "İstanbul": 1453'te Bizanslı için ad değil, Rumca "is tin Polin" (Şehre). Şehre yalnızca "Şehir" (hē Polis) denir;
	# Türkler bu sözden "İstanbul"u yapmış, resmî ad ancak 1930'da olur (Bölüm 34O'da Fatih "Kostantiniyye" der).
	yol.append_array([["SPK_TOLGA", "D4B_T_ISTANBUL"], ["SPK_NIKO", "D4B_N_ISTANBUL", _sehri_goster], ["SPK_TOLGA", "D4B_T_ISTANBUL_2"]])
	# Niko kapıyı açar, önden girer; oyuncu ardından geçer, sözün kalanı yolda (40 sn kapalı kapının önünde dinleniyordu)
	await _niko_opens_gate()
	# Kemerin altından surun ardındaki sokağa, ilk evlerin önünden bahçe duvarına: şehir oradan yamaç boyu görünür
	# (karanlık geçidin ortasında görünmez sınıra dayanıp kalıyordu)
	const Yoldas := preload("res://scripts/npc/yoldas.gd")
	var yolu: Array = [Vector3(SeaWalls.GATE_X, SeaWalls.QUAY_Y, SeaWalls.WALL_Z - 2.9)]
	for q: Vector2 in [Vector2(SOKAK_X, -9.0), Vector2(SOKAK_X - 0.5, -15.0), Vector2(SOKAK_X + 0.7, -23.2)]:
		yolu.append(Vector3(q.x, _sokak_y(q.y) + SOKAK_TAS, q.y))
	Yoldas.onden(n, player, yolu, {"hiz": 1.25, "geri": 5.0})
	hud.set_objective(tr("UI_OBJ4B_ENTER"), n, 1.9)
	_iceri = true
	player.frozen = false
	hud.soz_akisi(yol, {"konusan": n, "menzil": 8.0})
	if GameState.autotest:
		_bot_sokak()
	while player.global_position.z > SOKAK_Z0 - 2.0:
		await get_tree().process_frame
	_kapi_surgule()
	hud.set_objective(tr("UI_OBJ4B_CITY"), n, 1.9)
	await hud.soz_bitsin()
	while GameState.autotest and not _bot_sokak_bitti:
		await get_tree().process_frame
	hud.set_objective("")
	_iceri = false
	player.frozen = true


var _iceri := false           # kapı açık: Niko'nun ardından şehre yürünür (rıhtımın kenarından düşülmez)


## "Burası Şehir. Konstantinopolis. Başka şehir mi var?": Niko yamaca döner, eliyle gösterir
func _sehri_goster() -> void:
	var n: Person = walls.niko
	var im := Node3D.new()
	walls.add_child(im)
	im.position = Vector3(-60.0, 26.0, -190.0)
	n.look_target = im
	n.emote("point")
	await _wait(6.0)
	if is_instance_valid(im):
		im.queue_free()
	if is_instance_valid(n):
		n.look_target = player


var _kapi_kapandi := false
var _bot_sokak_bitti := false
var _bot_sokak_hata := ""


## Test sokağı gerçekten yürür: girer, kapı kapanırken rıhtıma döner, bekler, yeniden girer. Kapı arkasından kapanmamalı
func _bot_sokak() -> void:
	player.move_mode = "script"
	var yan := SeaWalls.GATE_X + SeaWalls.KAPI_HW - 0.55
	for a: Array in [[SeaWalls.GATE_X, SeaWalls.WALL_Z - 1.0], [yan, SOKAK_Z0 - 3.4], [yan, SeaWalls.WALL_Z + 1.2], [], [yan, SOKAK_Z0 - 3.4], [SOKAK_X, -17.0]]:
		if a.is_empty():
			player.script_velocity = Vector3.ZERO
			await _wait(4.0)
			if _kapi_kapandi:
				_bot_sokak_hata = "oyuncu rıhtımdayken kapı kapandı"
			continue
		var t := 0.0
		while t < 14.0:
			var d := Vector3(a[0] - player.global_position.x, 0, a[1] - player.global_position.z)
			if d.length() < 0.3:
				break
			player.script_velocity = d.normalized() * Player.WALK
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		if t >= 14.0 and _bot_sokak_hata == "":
			_bot_sokak_hata = "bot %s noktasına varamadı (%s)" % [a, player.global_position]
	player.script_velocity = Vector3.ZERO
	player.move_mode = "walk"
	var u := 0.0
	while not _kapi_kapandi and u < 12.0:
		await get_tree().process_frame
		u += get_process_delta_time()
	if not _kapi_kapandi:
		_bot_sokak_hata = "oyuncu sokaktayken kapı kapanmadı"
	_bot_sokak_bitti = true


## Oyuncu geçince içerideki nöbetçi kanatları kapatır, sürgüyü sürer: kuşatma altındaki kapı açık kalmaz
func _kapi_surgule() -> void:
	if not is_instance_valid(_kapici):
		return
	var zemin := func(_x: float, z: float) -> float: return SeaWalls.QUAY_Y if z > SOKAK_Z0 - 0.2 else _sokak_y(z) + SOKAK_TAS
	await Stage.walk_on_ground(_kapici, Vector3(SOKAK_X, 0, SeaWalls.WALL_Z - 1.75), zemin, 1.9)
	if walls == null or not is_instance_valid(_kapici):
		return
	# Kapı yalnız oyuncu surun içindeyken kapanır, rıhtıma dönerse geri açılır (dışarıda kalıyor, Niko'nun sözü onu bekleyip
	# bölüm hiç ilerlemiyordu)
	var kapi := Kapanis.kur(walls, Vector3(SeaWalls.GATE_X, SeaWalls.QUAY_Y, SeaWalls.WALL_Z), {
		"yaw": 180.0, "pay": 2.2, "yakin": 8.0, "sure": 1.5, "kanatlar": walls.gate_leaves,
		"kati": Vector3(SeaWalls.KAPI_HW * 2.0, 3.0, 0.16), "kati_yer": Vector3(0, 1.4, -0.1),
		"gicir": ["gicir", 1.0, 0.96], "carpma": ["kapi_kapan", -1.5, 0.91], "surgu": ["surgu", -14.0, 0.86],
		"surer": func() -> bool: return is_instance_valid(walls) and phase == "gate"})
	_kapi_kapandi = await kapi.bitti


# ---------------------------------------------------------------- 4b · kapının ardındaki sokak

const SOKAK_X := SeaWalls.GATE_X
const SOKAK_Z0 := SeaWalls.WALL_Z - 4.0       # surun arka yüzü
const SOKAK_Z1 := -25.6                       # bahçe duvarı
const SOKAK_TAS := 0.07                       # taş döşemenin araziden yüksekliği


## Surun ardındaki arazinin sokaktaki yüksekliği (SeaWalls._build_city'nin ızgarası: sıralar arası düz)
func _sokak_y(z: float, x := SeaWalls.GATE_X) -> float:
	var h := func(zz: float) -> float: return 0.7 + smoothstep(-10.0, -150.0, zz) * (32.0 + 8.0 * sin(x * 0.011 + 0.5))
	var a := SeaWalls.WALL_Z - 3.0
	var dz := (a + 540.0) / 27.0
	var i := maxf(floorf((a - z) / dz), 0.0)
	return lerpf(h.call(a - i * dz), h.call(a - (i + 1.0) * dz), clampf((a - z) / dz - i, 0.0, 1.0))


## Kapıdan girince yürünen sokak: taş döşeme, iki yanda gerçek Bizans evleri, sonunda alçak bahçe duvarı ve ardında yamaç
## boyu şehir. Yalnız bu sahnede kurulur (tek haritalı bölümlerin kendi şehri var); yerine düşen rastgele evler kaldırılır.
func _sokak_kur() -> void:
	_sokak_yeri_ac(Rect2(-14.0, -58.0, 62.0, 52.0))
	var kok := Node3D.new()
	kok.name = "KapiArdi"
	walls.add_child(kok)
	# Döşeme: arazinin eğiminde tek levha
	var ya := _sokak_y(SOKAK_Z0) + SOKAK_TAS
	var yb := _sokak_y(SOKAK_Z1 - 0.3) + SOKAK_TAS
	var boy := SOKAK_Z0 - SOKAK_Z1 + 0.3
	var egim := atan2(yb - ya, boy)
	var dos := Props.solid(kok, Vector3(8.6, 0.4, boy / cos(egim)), Vector3(SOKAK_X, (ya + yb) * 0.5 - 0.2 / cos(egim), (SOKAK_Z0 + SOKAK_Z1 - 0.3) * 0.5), Color.WHITE, Vector3(rad_to_deg(egim), 0, 0))
	Props.set_pattern(dos, Color("85765c"), "cobble")
	# Evler: [ölçü sırası (IstEvler.YENI), cephe ortası x, z, bakış]
	const SOL := SeaWalls.GATE_X - 3.6
	const SAG := SeaWalls.GATE_X + 3.6
	for e: Array in [[1, SOL, -10.15, 1.0], [8, SOL, -15.75, 1.0], [2, SOL, -21.4, 1.0], [10, SAG, -11.15, -1.0], [7, SAG, -17.25, -1.0], [3, SAG, -22.85, -1.0]]:
		_sokak_evi(kok, e[0], Vector2(e[1], e[2]), PI / 2.0 * float(e[3]))
	# Bahçe duvarının ardındaki ilk üç sıra da gerçek ev (15 m ötede kaba uzak ev duruyordu); Niko'nun gösterdiği yönde yamaç açık
	for e: Array in [[4, 1.5, -33.5, 0.06, 0], [9, 19.8, -33.0, -0.05, 0], [6, 27.4, -34.5, 0.04, 1], [2, 35.5, -34.0, -0.06, 1], [8, -4.0, -42.0, 0.08, 1], [10, 15.6, -43.0, 0.03, 1], [1, 23.0, -43.5, -0.04, 1],
			[7, 31.5, -44.0, 0.05, 1], [3, -9.0, -52.0, 0.05, 1], [9, 12.5, -53.0, -0.04, 1], [4, 20.5, -53.5, 0.05, 1], [6, 29.0, -54.0, -0.05, 1]]:
		_sokak_evi(kok, e[0], Vector2(e[1], e[2]), e[3], e[4])
	# Sokağın sonu: kuru taş bahçe duvarı; ardında yamaç
	var dv := Node3D.new()
	dv.position = Vector3(SOKAK_X, _sokak_y(SOKAK_Z1) + SOKAK_TAS - 0.03, SOKAK_Z1)
	kok.add_child(dv)
	IstBitkiYama.build_bahce_duvari(dv, 0.5, 0, 7.4, false, false)
	for m: Node in dv.find_children("*", "MeshInstance3D", true, false):      # gündüz için açık renk: gecede badana gibi parlıyordu
		var dm := (m as MeshInstance3D).get_active_material(0) as StandardMaterial3D if (m as MeshInstance3D).mesh else null
		if dm:
			var koyu := dm.duplicate() as StandardMaterial3D
			koyu.albedo_color = Color(0.5, 0.46, 0.4)
			(m as MeshInstance3D).material_override = koyu
	Mutfak.kati(kok, Vector3(7.6, 2.4, 0.2), dv.position + Vector3(0, 1.2, 0))
	# Fenerler: duvara çakılı demir kolda; ışıkları gölgesiz
	for f: Array in [[SOL, -12.85, 1.0], [SAG, -19.9, -1.0]]:
		_sokak_feneri(kok, Vector3(f[0], _sokak_y(f[1]) + 2.45, f[1]), f[2])
	# Kapının içi: nöbet köşesi (su fıçısı, sura atılacak taşlar), sırtı duvarda uyuyan Hektor ve ayakta bekleyen kapıcı
	var yk := func(z: float) -> float: return _sokak_y(z) + SOKAK_TAS
	Mutfak.fici(kok, Vector3(SAG - 0.5, yk.call(-7.75), -7.75), 30.0)
	preload("res://scripts/level/moloz.gd").serp(kok, [Transform3D(Basis.from_scale(Vector3.ONE * 0.26), Vector3(SOL + 0.45, yk.call(-7.8) + 0.1, -7.8)), Transform3D(Basis(Vector3.UP, 1.1).scaled(Vector3.ONE * 0.24), Vector3(SOL + 0.95, yk.call(-7.7) + 0.1, -7.7)),
		Transform3D(Basis(Vector3.UP, 2.3).scaled(Vector3.ONE * 0.25), Vector3(SOL + 0.7, yk.call(-7.75) + 0.3, -7.75))], RandomNumberGenerator.new())
	_kapici = Person.new({"coat": Color("6a3226"), "pants": Color("3e3428"), "hair": Color("3a2a1c"), "hat": "helm", "beard": true, "skin": Color("cf9a74")})
	_kapici.position = Vector3(SOKAK_X + 2.1, yk.call(-8.5), -8.5)
	_kapici.rotation.y = -PI / 2.0
	kok.add_child(_kapici)
	_kapici.look_target = player
	var hektor := Person.new({"coat": Color("4a4a3a"), "pants": Color("3a3228"), "hair": Color("1e1610"), "hat": "helm", "skin": Color("c9946e")})
	hektor.position = Vector3(SOL + 0.62, yk.call(-9.6), -9.6)
	hektor.rotation.y = PI / 2.0
	kok.add_child(hektor)
	hektor.set_activity("sit_ground")
	hektor.shut_eyes(100000.0)


func _sokak_evi(kok: Node3D, tur: int, on: Vector2, yaw: float, lod := 0) -> void:
	const TIP := "sira"
	var v := IstEvler.eski_sayi() + tur * IstEvler.BICIM
	for b in IstEvler.BICIM:      # yan merdiveni olmayan biçim: evler bitişik
		var dd := IstEvler.dims(v + b)
		if not bool(IstEvler.plan(dd.x, dd.z, dd.y, IstEvler._tohum(v + b, TIP), TIP)["merdiven"]):
			v += b
			break
	var d := IstEvler.dims(v)      # cephe, saçak, derinlik
	var don := Basis(Vector3.UP, yaw)
	var c := Vector3(on.x, _sokak_y(on.y, on.x) + SOKAK_TAS + 0.05, on.y) - don * Vector3(0, 0, d.z * 0.5)
	var mi := MeshInstance3D.new()
	mi.name = "KapiArdiEv"
	mi.mesh = IstEvler.mesh(v, TIP, lod)
	mi.transform = Transform3D(don, c)
	kok.add_child(mi)
	if on.y < SOKAK_Z1:      # duvarın ardı: oraya gidilmez; yamaçta arka ucu gömülü, öndeki boşluğu subasman kapatır
		Props.set_pattern(Props.solid(kok, Vector3(d.x + 0.1, 1.6, d.z + 0.1), c + Vector3(0, 0.03 - 0.8, 0), Color.WHITE, Vector3(0, rad_to_deg(yaw), 0)), Color("8c8272"), "rubble")
		return
	var govde := StaticBody3D.new()
	govde.set_meta("no_climb", true)
	mi.add_child(govde)
	for q: Array in IstEvler.shapes(v, TIP):
		var cs := CollisionShape3D.new()
		cs.shape = q[0]
		cs.transform = q[1]
		govde.add_child(cs)
	# Taş subasman: sokak eğimli, evin alt ucu havada kalmasın
	Props.set_pattern(Props.solid(kok, Vector3(d.x + 0.1, 1.2, d.z + 0.1), c + Vector3(0, 0.03 - 0.6, 0), Color.WHITE, Vector3(0, rad_to_deg(yaw), 0)), Color("8c8272"), "rubble")


func _sokak_feneri(kok: Node3D, p: Vector3, yon: float) -> void:
	var kol = preload("res://scripts/level/gemi.gd").Ag.new()
	var dm := Color("35322f")
	var uc := p + Vector3(0.42 * yon, 0.29, 0)
	DON.silindir(kol, p + Vector3(-0.05 * yon, 0.27, 0), uc, 0.018, 0.013, dm, 7)
	DON.silindir(kol, p + Vector3(-0.05 * yon, 0.02, 0), p + Vector3(0.28 * yon, 0.27, 0), 0.012, 0.012, dm, 6)
	DON.silindir(kol, uc, uc + Vector3(0, -0.07, 0), 0.007, 0.007, dm, 5)
	preload("res://scripts/level/gemi.gd")._koy(kok, kol, DON.demir_mat(), "FenerKolu")
	DON.fener(kok, uc + Vector3(0, -0.53, 0), 0.105, true, 0.6)
	var l := OmniLight3D.new()
	l.position = uc + Vector3(0.1 * yon, -0.35, 0)
	l.light_color = Color("ffb060")
	l.light_energy = 1.7
	l.omni_range = 8.5
	l.set_meta("base", 1.7)
	kok.add_child(l)
	_sokak_isik.append(l)


## Sokağın yerine düşen rastgele evler, serviler ve evlerin yanan pencereleri kalkar
func _sokak_yeri_ac(alan: Rect2) -> void:
	for n: Node in walls.get_children():
		var mi := n as MultiMeshInstance3D
		if mi and mi.multimesh and mi.has_meta("xforms"):
			var xs: Array = mi.get_meta("xforms")
			for i in xs.size():
				var o: Vector3 = (xs[i] as Transform3D).origin
				if alan.has_point(Vector2(o.x, o.z)):
					mi.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(o.x, -20.0, o.z)))
			for b: Node in mi.get_children():
				if b is StaticBody3D:
					for so in (b as StaticBody3D).get_shape_owners():
						var q := (b as StaticBody3D).shape_owner_get_transform(so).origin
						if alan.has_point(Vector2(q.x, q.z)):
							(b as StaticBody3D).shape_owner_set_disabled(so, true)
		elif n.has_meta("dressing"):
			for m: Node in n.get_children():
				var am := (m as MeshInstance3D).mesh as ArrayMesh if m is MeshInstance3D else null
				if am == null or am.get_surface_count() != 1:
					continue
				var ar := am.surface_get_arrays(0)
				if ar[Mesh.ARRAY_INDEX] != null or ar[Mesh.ARRAY_TEX_UV] != null:
					continue
				var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				var nr: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
				var rk: PackedColorArray = ar[Mesh.ARRAY_COLOR]
				var v2 := PackedVector3Array()
				var n2 := PackedVector3Array()
				var r2 := PackedColorArray()
				for k in range(0, v.size() - 2, 3):
					var o := (v[k] + v[k + 1] + v[k + 2]) / 3.0
					if alan.has_point(Vector2(o.x, o.z)):
						continue
					for j in 3:
						v2.append(v[k + j])
						n2.append(nr[k + j])
						r2.append(rk[k + j])
				if v2.size() == v.size():
					continue
				if v2.is_empty():
					(m as MeshInstance3D).visible = false
					continue
				ar[Mesh.ARRAY_VERTEX] = v2
				ar[Mesh.ARRAY_NORMAL] = n2
				ar[Mesh.ARRAY_COLOR] = r2
				var yeni := ArrayMesh.new()
				yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
				(m as MeshInstance3D).mesh = yeni


# ---------------------------------------------------------------- 4b · Haliç'teki donanma

## 22 Nisan: gemiler o sabah karadan yürütülüp Haliç'e indirildi (Bölüm 2). Gece karşı kıyının batı ucunda (+x) demirli
## yatarlar: kadırga silüetleri, kıç fenerleri, sudaki ışık yolları, kıyıda ateşler ve çadırlar, yamaçta son iki gemi kızakta
func _halic_donanmasi() -> void:
	var kok := Node3D.new()
	kok.name = "HalicDonanmasi"
	walls.add_child(kok)
	var r := RandomNumberGenerator.new()
	r.seed = 2204
	const K := 1.45
	const SU_CEKIMI := 0.5      # karina (yerel 0,2) suyun bu kadar altında (m); 4 cm üstünde duruyordu
	var gemi := {"osm": [], "osm2": []}
	var fener: Array = []
	var yolu: Array = []
	for i in 27:
		var sira := i % 3
		var x := 52.0 + float(i / 3) * 15.5 + sira * 5.0 + r.randf_range(-3.0, 3.0)
		var z := 146.0 - sira * 19.0 + r.randf_range(-3.0, 3.0)
		var don := Basis(Vector3.UP, r.randf_range(0.35, 0.95) * (1.0 if i % 5 < 3 else -1.0))
		var t := Transform3D(don.scaled(Vector3.ONE * K), Vector3(x, SeaWalls.WATER_Y - 0.2 * K - SU_CEKIMI, z))
		gemi["osm" if i % 2 == 0 else "osm2"].append(t)
		var f := t * Vector3(0, 3.7, 6.6)
		fener.append(Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(1.5, 2.1)), f))
		yolu.append(f)
	# Karşı kıyının yüksekliği (SeaWalls._build_far_side)
	var hf := func(x: float, z: float) -> float:
		var k := smoothstep(160.0, 186.0, z)
		return (2.0 + sin(x * 0.03) * 6.0 + cos(x * 0.05 + 1.0) * 4.0 + (z - 170.0) * 0.12) * k - 1.5 * (1.0 - k)
	# Yamaçta kızağın üstünde iki gemi, iki yanında meşale sırası
	for q: Vector2 in [Vector2(96.0, 172.0), Vector2(101.0, 198.0)]:
		var y0: float = hf.call(q.x, q.y - 9.0)
		var y1: float = hf.call(q.x, q.y + 9.0)
		var bas := Basis(Vector3.RIGHT, -atan2(y1 - y0, 18.0))
		gemi["osm"].append(Transform3D(bas.scaled(Vector3.ONE * K), Vector3(q.x, (y0 + y1) * 0.5 + 0.6, q.y)))
	for i in 12:
		var z := 160.0 + i * 4.6
		for sx: float in [-6.0, 6.0]:
			var x := 96.0 + (z - 172.0) * 0.19 + sx
			fener.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(x, float(hf.call(x, z)) + 2.0, z)))
	for tur: String in gemi:
		DON.gemiler(kok, gemi[tur], tur)
	# Kıyı ordugâhı
	var ates: Array = []
	var cad: Array = []
	var renk: Array = []
	for i in 14:
		var x := 58.0 + i * 11.0 + r.randf_range(-3.0, 3.0)
		var z := 187.0 + r.randf_range(0.0, 14.0)
		var y: float = hf.call(x, z)
		if y < 0.6:
			continue
		ates.append(Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(2.2, 3.2)), Vector3(x, y + 0.1, z)))
		yolu.append(Vector3(x, y + 1.5, z))
		for k in 2:
			var c := Vector3(x + r.randf_range(-6.0, 6.0), 0, z + 9.0 + k * 9.0 + r.randf_range(-2.0, 2.0))
			c.y = float(hf.call(c.x, c.z)) - 0.1
			cad.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * 1.7), c))
			renk.append([Color("d8cbb0"), Color("b98a6a"), Color("a8b0a0")][(i + k) % 3])
	Flame.scatter_glows(kok, fener, 1.1)
	DON.atesler(kok, ates)
	DON.cadirlar(kok, cad, renk)
	DON.isik_yolu(kok, yolu, SeaWalls.WATER_Y + 0.12, 0.5)


## Niko kanatlara döner, iki elini halkalara koyup iter ve kapıyla birlikte bir adım içeri girer; sonra Tolga'ya döner.
## (Eskiden Tolga'ya bakarak dururken kanatlar arkasında kendiliğinden açılıyordu.)
func _niko_opens_gate() -> void:
	var n: Person = walls.niko
	var turn_t := 0.05 if GameState.autotest else 0.3      # dönüş + kanatlar açılırken: toplam özgün 1,2 sn
	var t := 0.05 if GameState.autotest else 0.9
	var mark := Node3D.new()
	walls.add_child(mark)
	mark.position = Vector3(SeaWalls.GATE_X, SeaWalls.QUAY_Y + 1.2, SeaWalls.WALL_Z + 0.12)
	# İki eli kapıya: kandilini sövenin dibine bırakır
	var kd := _niko_elinden("lamp")
	if kd:
		var yer := Vector3(SeaWalls.GATE_X + SeaWalls.KAPI_HW + 0.45, SeaWalls.QUAY_Y + 0.05, SeaWalls.WALL_Z + 0.42)
		if not Stage.fast():
			Stage.reach(n, yer + Vector3(0, 0.35, 0), 0.25)
			await _wait(0.4)
		kd.reparent(walls)
		var ko := kd.scale
		kd.create_tween().tween_property(kd, "global_transform", Transform3D(Basis(Vector3.UP, 0.6).scaled(ko), yer), 0.25)
		await _wait(0.35)
	n.look_target = mark          # gövde (omuzlar) kapıya döner
	await _wait(turn_t)
	var rg := n.rig
	if rg:
		rg.lock += 1
	Stage.work_begin(n, mark.global_position)
	walls.open_gate(t)            # kanatlar iterken açılır (beklenmez: aynı anda)
	var p0 := n.position
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(n):
			return
		n.position = p0 + Vector3(0, 0, -0.5 * k)
		if k < 0.6:        # eller halkalarda; kanatlar açıldıkça uzaklaşır, el bırakır
			var pts: Array = []
			for i in walls.gate_leaves.size():
				var sx := -1.0 if i == 0 else 1.0
				pts.append(walls.gate_leaves[i].to_global(Vector3(-sx * 0.93, 1.25, 0.1)))
			Stage.grip(n, null, pts, {"eksen": Vector3.RIGHT, "r": 0.02, "kay": Vector3(0, -0.085, 0)}), 0.0, 1.0, t)
	await tw.finished
	if rg:
		rg.lock = maxi(0, rg.lock - 1)
	Stage.work_end(n)
	n.look_target = player
	mark.queue_free()


## 4b.3: denize düştü; Bizans nöbetçileri çıkardı, sabahı hücrede bekler.
## Ay tutulması (tarihte 22 Mayıs 1453; burada tam bir ay erken: Tolga'nın paradoksu).
## Bizanslılar ay küçülürken şehrin düşeceğine inanıyordu; Niko alamet görür. Tolga'nın telefon ışığı
## "ikinci alamet" sanılır (tarihte Ayasofya'nın kubbesinde görülen gizemli ışık).
func _eclipse() -> void:
	var moon: SkyBody = null
	for c in walls.get_children():
		if c is SkyBody and (c as SkyBody).is_moon and not c.is_queued_for_deletion():
			moon = c
	if moon == null or GameState.autotest:
		GameState.flags["eclipse_seen"] = true
		return
	player.face(moon.global_position)
	# Ay kararırken oyuncu rıhtımda serbesttir (48 sn donuktu); suya düşülmez (_process'te kenar)
	_tutulma = true
	player.frozen = false
	hud.set_objective(tr("UI_OBJ4B_SKY"))
	var t0 := GameState.play_time      # tutulma (tween) duraklatmada durur, bekleyiş de
	moon.eclipse(true, 5.0)
	get_tree().create_timer(2.2, false).timeout.connect(_kapi_isiklari.bind(false))
	await _say("SPK_NIKO", "D4B_N_ECLIPSE_1")
	# Tutulmanın bitmesini süreyle bekle: ay nesnesi silinirse animasyonun "bitti" sinyali hiç gelmez (oyun kilitleniyordu)
	var left := 5.0 - (GameState.play_time - t0)
	if left > 0.0:
		await _wait(left)
	await _t("D4B_T_ECLIPSE_1")
	await _say("SPK_NIKO", "D4B_N_ECLIPSE_2")
	# Işığı oyuncu yakar: söylediği eşya elinde görünür (elde leblebi varken "fenerimi açıyorum" diyordu)
	var ek := _light_suffix()
	hud.set_objective(tr("UI_OBJ4B_LIGHT"), walls.niko, 1.9)
	await _isik_iste(tr({"": "UI_PHONE_TORCH", "_LIGHTER": Items.name_key("lighter"), "_REMOTE": "UI_HELD_REMOTE"}[ek]))
	hud.set_objective("")
	var secim := [GameState.flags.get("held_item", ""), GameState.flags.get("held_item_scene", "")]      # oyuncunun kendi seçimi
	if ek == "_REMOTE":
		player.select_item(0, true)
	else:
		player.hold_now("phone" if ek == "" else "lighter")
	await _wait(0.4)                 # el inip eşyayı alır; önce çağrılınca alev yakılacak çakmağı bulamıyordu
	Audio.sfx("ui_confirm", -12.0)
	if ek == "_LIGHTER":
		player.cakmak_yak(12.0, false)
	elif ek == "":
		for ps in player.find_children("PhoneScreen", "", true, false):
			(ps as PhoneScreen).show_torch(12.0)      # ekranda fener sekmesi (harita açık duruyordu)
	# Telefonun (kumandanın) ışığı bakılan yere giden beyaz demet; çakmağınki çevresini aydınlatan alev
	var flash: Light3D
	if ek == "_LIGHTER":
		var o := OmniLight3D.new()
		o.omni_range = 8.0
		o.light_energy = 3.0
		o.light_color = Color("ffb060")
		flash = o
	else:
		var sp := SpotLight3D.new()
		sp.spot_range = 18.0
		sp.spot_angle = 27.0
		sp.spot_angle_attenuation = 0.7
		sp.light_energy = 7.0 if ek == "" else 4.0
		sp.light_color = Color("e8f0ff")
		flash = sp
	flash.shadow_enabled = false
	player.camera.add_child(flash)
	flash.position = Vector3(0.22, -0.16, -0.35)
	await _t("D4B_T_ECLIPSE_2" + _light_suffix())
	await _niko_aydinlansin()
	walls.niko.emote("surprise")
	await _say("SPK_NIKO", "D4B_N_ECLIPSE_3")
	await _t("D4B_T_ECLIPSE_3" + _light_suffix())
	flash.queue_free()
	_kapi_isiklari(true)
	GameState.flags["held_item"] = secim[0]
	GameState.flags["held_item_scene"] = secim[1]
	player.hold_default()
	GameState.flags["eclipse_seen"] = true
	GameState.paradox += 5
	if is_instance_valid(moon):
		moon.eclipse(false, 8.0)
	# Uzaklaşan oyuncu Niko'nun yanına kendisi döner (ışınlanmaz)
	if _nikodan() > 3.0:
		hud.set_objective(tr("UI_OBJ4B_DOOR"), walls.niko, 1.9)
		while _nikodan() > 2.4:
			await get_tree().process_frame
		hud.set_objective("")
	_tutulma = false
	player.frozen = true
	player.face(walls.niko.global_position + Vector3(0, 1.4, 0))


## Işık Niko'nun yüzüne tutulunca söz sürer; tutmayan da takılmaz (6 sn)
func _niko_aydinlansin() -> void:
	hud.set_objective(tr("UI_OBJ4B_LIGHTON"), walls.niko, 1.9)
	var t := 0.0
	while t < 6.0 and not (_nikodan() < 10.0 and _bakiyor(walls.niko.global_position + Vector3(0, 1.4, 0), 14.0)):
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	hud.set_objective("")


## Ay kararırken kıyıya esen yel kapıdaki fenerleri, meşaleyi ve Niko'nun kandilini söndürür; söz bitince yeniden yanarlar
## ("Karanlıkta bir şey göremiyorum" denirken Niko iki fenerin ve bir meşalenin dibinde apaydınlıktı)
func _kapi_isiklari(yanik: bool) -> void:
	if walls == null or yanik == _kapi_yanik:
		return
	_kapi_yanik = yanik
	Audio.sfx("nefes_ver" if not yanik else "tutus", -9.5, 0.9 if not yanik else 1.07)
	var kapi := Vector3(SeaWalls.GATE_X, SeaWalls.QUAY_Y, SeaWalls.WALL_Z)
	for l in walls.lights:
		if is_instance_valid(l) and (l as Node3D).global_position.distance_to(kapi) < 9.0:
			if not l.has_meta("asil"):
				l.set_meta("asil", l.get_meta("base", 1.5))
			var asil: float = l.get_meta("asil")
			create_tween().tween_method(func(v: float) -> void:
				if is_instance_valid(l):
					l.set_meta("base", v), 0.02 if yanik else asil, asil if yanik else 0.02, 0.5)
	# Meşalenin alevi de söner (ışığı kısılıp alevi yanmaya devam ediyordu)
	for m: Array in Night._mesaleler:
		if is_instance_valid(m[0]) and is_instance_valid(m[1]) and walls.is_ancestor_of(m[0]) and (m[1] as Node3D).global_position.distance_to(kapi) < 9.0:
			(m[0] as Node3D).visible = yanik
	for f: Node in walls.get_children():
		if not (f is Node3D) or (f as Node3D).global_position.distance_to(kapi) > 9.0:
			continue
		if f.has_meta("asili_fener"):
			for p: Node in f.get_children():
				if p.name == &"Cam":
					(p as MeshInstance3D).material_override = DON._cam_mat(yanik)
				elif p.name != &"Demir":
					(p as Node3D).visible = yanik
	var kd := _niko_elinden("lamp")
	if kd:
		for p: Node in kd.find_children("*", "", true, false):
			if p is OmniLight3D or p.name == &"Flame":
				(p as Node3D).visible = yanik


var _kapi_yanik := true
var _tutulma := false         # rıhtımda ay tutulması: oyuncu serbest, rıhtımın kenarından düşmez


func _nikodan() -> float:
	var d := player.global_position - walls.niko.global_position
	return Vector2(d.x, d.z).length()


## "[E] Fener / Çakmak / Telsiz-Kumanda" istemi: basılınca döner. Basmayan da takılmaz (12 sn).
func _isik_iste(ad: String) -> void:
	hud.set_prompt("[E] " + ad)
	var t := 0.0
	while t < 12.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if Input.is_action_just_pressed("interact"):
			break
	hud.set_prompt("")


func _fell() -> void:
	if is_instance_valid(sinerji):
		sinerji.follow = null
	# Suya giriş: sıçrama, iki halka, damlalar ve ses (eskiden yalnız ses ve kararma)
	var fwd := -player.camera.global_transform.basis.z
	var wp := player.global_position + Vector3(fwd.x, 0, fwd.z).normalized() * 1.6      # tur 2: halka kadrajda
	Vfx.water_entry(self, Vector3(wp.x, SeaWalls.WATER_Y, wp.z), SeaWalls.WATER_Y, 1.0)
	player.flail(0.8)
	player.shake(1.5)
	hud.set_underwater(true)
	await _wait(0.6)
	await hud.fade_to(1.0, 0.6)
	hud.set_underwater(false)
	hud.set_objective("")
	await hud.card([[tr("UI_CH4B_CELL"), 30, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	# Hücre: taş duvarlar, parmaklık, saman
	Audio.voice_space("room")
	var cell := Node3D.new()
	# Hücre deniz seviyesinin üstünde (y = 0 denizdi: Niko suyun içinde duruyordu); parmaklığın ardında koridor duvarı
	# Surun ardındaki evlerin tepesinden yüksekte (kule katı): 6 m'deyken bir evin kiremit çatısı hücrenin içinden geçiyordu
	cell.position = Vector3(40, SeaWalls.QUAY_Y + HUCRE_Y, -40)
	walls.add_child(cell)
	_hucre(cell)
	walls.niko.position = cell.position + Vector3(0.4, 0, 2.8)
	# "Zindan defteri. Adın, baban, fesin rengi": elinde açık defter
	var yay := _niko_elinden("bow")
	if yay:
		yay.queue_free()
	walls.niko.hold_item(Items.open_book("kirmizi"), true, false)
	walls.niko.look_target = player
	player.move_mode = "walk"
	player.gravity_on = true
	player.global_position = cell.position + Vector3(0, 0.05, -0.6)
	player.face(walls.niko.global_position + Vector3(0, 1.4, 0))
	walls.niko.face_toward(player.global_position)      # kararma açılınca sırtı dönük konuşmasın
	player.camera.rotation.z = 0.0
	GameState.flags["wet"] = true
	if is_instance_valid(sinerji):      # peşinden gelen tavuk da içeride (dünyayı boydan boya uçup duvardan giriyordu)
		sinerji.global_position = cell.global_position + Vector3(-0.8, 0.0, 0.9)
		sinerji.rotation.y = 2.4
	await hud.fade_to(0.0, 0.6)
	# Hücre kilitli: Tolga içinde dolaşabilir, söz arkadan akar (16 sn donuk dinleniyordu)
	player.frozen = false
	await hud.soz_akisi([["SPK_NIKO", "D4B_N_CELL"], ["SPK_TOLGA", "D4B_T_CELL"],
		["SPK_NIKO", "D4B_N_CELL2", _niko_defterden]])
	player.frozen = true


## "İyi yüzüyorsun bu arada": Niko başını defterden kaldırır, Tolga'ya bakar (bütün sahneyi yüzü deftere gömülü konuşuyordu)
func _niko_defterden() -> void:
	var defter := ElEsya.eldeki(walls.niko) if walls else null
	if defter:
		walls.niko._el_karis_bas(0.35)
		walls.niko.rig.tut_ham(defter, false, false)


const HUCRE_Y := 26.0

## Zindan hücresi (kök: taban ortası; parmaklık z +2'de, ardında koridor). Çarpışma eski ölçüde; görünüş Bölüm 6'daki
## hücrenin kendisi (düz gri kutu duvarlar, sarı kutu samandı)
func _hucre(cell: Node3D) -> void:
	Props.solid(cell, Vector3(4, 0.2, 4), Vector3(0, -0.1, 0), Color("5a5a5e"))
	for w in [[Vector3(4, 3, 0.2), Vector3(0, 1.5, -2)], [Vector3(0.2, 3, 4), Vector3(-2, 1.5, 0)], [Vector3(0.2, 3, 4), Vector3(2, 1.5, 0)]]:
		Props.set_pattern(Props.solid(cell, w[0], w[1], Color("6d6a64")), Color("6d6a64"), "wall")
	Mutfak.kati(cell, Vector3(4, 3, 0.1), Vector3(0, 1.5, 2.0))      # kilitli parmaklık: içinden koridora yürünüyordu
	for i in 9:
		Props.cyl(cell, 0.04, 2.8, Vector3(-1.8 + i * 0.45, 1.4, 2.0), Color("3a3a3e"), Vector3.ZERO, 5)
	Props.box(cell, Vector3(1.4, 0.2, 0.8), Vector3(-1.1, 0.1, -1.4), Color("c8a860"))
	Props.solid(cell, Vector3(4, 0.2, 2.4), Vector3(0, -0.1, 3.2), Color("5a5a5e"))
	Props.set_pattern(Props.solid(cell, Vector3(4, 3, 0.2), Vector3(0, 1.5, 4.4), Color("6d6a64")), Color("6d6a64"), "wall")
	for sx in [-2.0, 2.0]:
		Props.set_pattern(Props.solid(cell, Vector3(0.2, 3, 2.4), Vector3(sx, 1.5, 3.2), Color("6d6a64")), Color("6d6a64"), "wall")
	Props.solid(cell, Vector3(4, 0.2, 6.6), Vector3(0, 3.1, 1.1), Color("4a4a4e"))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.4, 2.8)
	l.light_color = Color("ff9a40")
	l.light_energy = 1.4
	cell.add_child(l)
	var BIC := preload("res://scripts/world/ist/bizans_ic_kit.gd")
	if not (Mutfak.acik() and BIC.var_mi("zindan_ic")):
		return
	for n in cell.find_children("*", "MeshInstance3D", true, false):      # hücrenin içi modelden; koridor duvarları kalır
		var mi := n as MeshInstance3D
		var yer := cell.to_local(mi.global_position)
		mi.visible = false
	l.light_color = Color("ffd2a0")
	# Koridor: moloz taş duvar, taş döşeme, ahşap tavan, askıda fener (düz pembe levhalardı)
	MekanDoku.duvar(cell, Vector3(-3.6, 0, 4.3), Vector3(3.6, 0, 4.3), -0.02, 3.2, "arsiv_duvar", Color(0.85, 0.8, 0.75), 2.6, 3.2, 0.0, true)
	MekanDoku.duvar(cell, Vector3(-3.6, 0, 2.0), Vector3(-3.6, 0, 4.3), -0.02, 3.2, "arsiv_duvar", Color(0.75, 0.7, 0.66), 2.6, 3.2, 0.0, true)
	MekanDoku.duvar(cell, Vector3(3.6, 0, 4.3), Vector3(3.6, 0, 2.0), -0.02, 3.2, "arsiv_duvar", Color(0.75, 0.7, 0.66), 2.6, 3.2, 0.0, true)
	MekanDoku.zemin(cell, Vector3(0, 0.003, 3.2), Vector2(7.2, 2.6), "arsiv_zemin", Color(0.8, 0.77, 0.74))
	var tv: Array = []
	for i in 9:
		tv.append([Vector3(7.3, 0.05, 0.3), Vector3(0, 3.16, 1.95 + i * 0.305), Color("4a3422").lightened(0.05 * (i % 3))])
	for i in 4:
		tv.append([Vector3(0.16, 0.18, 2.6), Vector3(-2.7 + i * 1.8, 3.05, 3.2), Color("3e2b1c")])
	Mutfak.kalaslar(cell, tv)
	GModel.koy(cell, "otag_ici_fener", Vector3(-0.9, 2.12, 3.5), 15.0, {"uyum": "boy", "boy": 0.42, "kat": "metal", "gomme": 0.0})
	Mutfak.direkler(cell, [[Vector3(-0.9, 2.5, 3.5), Vector3(-0.9, 3.1, 3.5), 0.008, false]], Color("35312e"), 2)
	Flame.glow(cell, Vector3(-0.9, 2.32, 3.5), 0.7, 0.5, Color("ffe0a0"), Color("ff9a3a"))
	var ic := Node3D.new()
	ic.rotation.y = -PI * 0.5      # modelin parmaklığı +x'te
	cell.add_child(ic)
	BIC.zindan(ic, 0, Vector3.ZERO)
	# Kapı aralığında kilitli demir kafes
	var d: Array = []
	for i in 5:
		d.append([Vector3(-0.72 + i * 0.36, 0.0, 2.0), Vector3(-0.72 + i * 0.36, 2.86, 2.0), 0.02, false])
	for y: float in [0.12, 1.05, 2.0]:
		d.append([Vector3(-0.8, y, 2.0), Vector3(0.8, y, 2.0), 0.022, false])
	Mutfak.direkler(cell, d, Color("35312e"), 5)


# ---------------------------------------------------------------- Perde I kapanışı

const KAPANIS_ACI := Vector2(2.443, 1.69)      # kameranın Nihat'ın önüne göre açısı (radyan): omzunun ardı → yanı
const KAPANIS_UZAK := Vector2(3.68, 2.05)

## Kamera gece gökyüzüne kalkar, bir ışık çakar, tepede Nihat belirir ve daktilosuna yazar.
func _act_end() -> void:
	phase = "vista"
	player.frozen = true
	hud.set_objective("")
	await hud.fade_to(1.0, 1.0)
	if camp:
		camp.queue_free()
		camp = null
	if walls:
		walls.queue_free()
		walls = null
	if sinerji:
		sinerji = null
	hud.set_fez(false)
	hud.set_cinematic(true)
	player.show_remote(false)
	# Kapanış arazisinin çarpışması yok: kamera havada, yerçekimi kapalı
	player.gravity_on = false
	player.move_mode = "walk"
	player.velocity = Vector3.ZERO
	player.camera.rotation.z = 0.0
	# Ova bölüm açılırken perde altında kuruldu ve ısıtıldı (burada kurulunca karartmada iki karede 3,9 sn donuyordu)
	var vista: Node3D = IlkKullanim.yer_al(self, "kapanis", _vista_kur)
	Night.environment(vista, 0.0026)
	# Tepede Nihat
	# Görünen yüzeyde (ızgara üçgenleri; hf köşeler arasında ondan sapar)
	var top := Vector3(0, LowPoly.surface_y(0.0, -4.0, -120.0, 120.0, -160.0, 60.0, 40, 36, _vista_y), -4.0)
	var far := _vista_uzak()
	var nihat := _nihat_yap()
	nihat.position = top
	# Kapanış arazisi yalnız görüntü (çarpışması yok; kamera arazinin içinden geçebilsin): ayağının altında çarpışma
	# aranmaz, Nihat görünen yüzeye basar
	nihat.set_meta("no_ground", true)
	vista.add_child(nihat)
	var tw_box := Node3D.new()
	tw_box.position = Vector3(0, 1.0, 0.58)      # 0,44'te kütük karnına giriyordu
	nihat.add_child(tw_box)
	Props.box(tw_box, Vector3(0.42, 0.14, 0.32), Vector3.ZERO, Color("1f2426"))
	Props.box(tw_box, Vector3(0.28, 0.2, 0.01), Vector3(0, 0.16, -0.12), Color("efe9d8"), Vector3(-10, 0, 0))
	# Daktilo, önündeki kütüğün üstünde (iki kutuydu ve havada duruyordu)
	if Mutfak.acik():
		for c in tw_box.get_children():
			if c is MeshInstance3D:
				c.visible = false
		preload("res://scripts/level/buro_koridor.gd").daktilo(tw_box, Vector3(0, -0.08, 0.02), PI)      # tuşlar Nihat'a bakar
		Mutfak.coklu(tw_box, "esya/el/esya_kutuk", [Mutfak.direk(Vector3(0, -1.06, 0.02), Vector3(0.01, -0.08, 0.02), 0.25)])
	nihat.visible = false
	nihat.rotation.y = atan2(far.x - top.x, far.z - top.z)
	# İki eli tuşlarda, sırayla vurur ("carry" yük taşıma duruşuydu: kollar tuşlara değmiyor, dirsekler gövdeye gömülüyordu)
	var tus := Node3D.new()
	tw_box.add_child(tus)
	Stage.grip_hold(nihat, tus, [Vector3(0.075, 0.03, -0.09), Vector3(-0.075, 0.03, -0.09)], -1.0, 0.12)
	var vur := tus.create_tween().set_loops()
	for p: Vector3 in [Vector3(0.012, 0.016, 0), Vector3(0.012, 0, 0), Vector3(-0.02, 0.016, 0.01), Vector3(-0.02, 0, 0.01), Vector3(0, 0.016, 0), Vector3.ZERO]:
		vur.tween_property(tus, "position", p, 0.09)
	vur.tween_interval(0.35)
	# Nihat'ı ay ışığı gibi soğuk bir ışık ve arkadan sıcak bir kenar ışığı aydınlatır
	var key := OmniLight3D.new()
	key.position = top + Vector3(-2.0, 3.0, 3.0)
	key.light_color = Color("b8c8ff")
	key.light_energy = 2.2
	key.omni_range = 9.0
	vista.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = top + Vector3(1.5, 2.2, -2.5)
	rim.light_color = Color("ffb070")
	rim.light_energy = 1.6
	rim.omni_range = 6.0
	vista.add_child(rim)
	# Kamera: aşağıdan gökyüzüne
	player.global_position = top + Vector3(-3.5, -1.2, 7.0)
	player.face(top + Vector3(0, 8.0, -10.0))
	if GameState.shots_dir != "":
		nihat.visible = true
		player.global_position = top + Vector3(-3.4, -0.5, 1.4)
		player.face(top + Vector3(1.4, 1.0, -1.6))
		hud.set_fade(0.0)
		hud._sub_box.visible = false
		return
	await hud.fade_to(0.0, 1.2)
	await _wait(1.6)
	# Işık çakar
	await hud.fade_to(1.0, 0.15, Color.WHITE)
	nihat.visible = true
	player.global_position = top + Vector3(-3.4, -0.5, 1.4)
	player.face(top + Vector3(0.4, 1.2, 0))
	await hud.fade_to(0.0, 0.5, Color.WHITE)
	await _wait(1.0)
	# Nihat uzaktaki fese bakar ve yazar
	var look := create_tween()
	look.tween_method(func(f: float): player.face((top + Vector3(0.4, 1.2, 0)).lerp(top + Vector3(1.4, 1.0, -1.6), f)), 0.0, 1.0, 1.6)
	await look.finished
	# Yazarken kamera omzunun ardından yanına süzülür: yüzü, tuşlardaki elleri ve kâğıt görünür (perde küçük bir sırtla kapanıyordu)
	var on := nihat.global_transform.basis.z
	var yan := Vector3.UP.cross(on)
	var dolan := create_tween()
	dolan.tween_method(func(f: float) -> void:
		var a := lerpf(KAPANIS_ACI.x, KAPANIS_ACI.y, f)
		var r := lerpf(KAPANIS_UZAK.x, KAPANIS_UZAK.y, f)
		player.global_position = top + (on * cos(a) + yan * sin(a)) * r + Vector3(0, lerpf(-0.5, -0.28, f), 0)
		player.face((top + Vector3(1.4, 1.0, -1.6)).lerp(top + on * 0.3 + Vector3(0, 1.22, 0), smoothstep(0.0, 0.7, f))), 0.0, 1.0, 0.05 if GameState.autotest else 3.6).set_trans(Tween.TRANS_SINE)
	await _wait(1.4)
	await hud.typewriter(tr("UI_ACT1_TYPED"))
	vur.kill()
	if dolan.is_running():
		await dolan.finished
	await _wait(1.2)
	await hud.fade_to(1.0, 1.0)
	await hud.card([[tr("UI_ACT1_END"), 40, Color("f2e6c9")], [tr("UI_ACT1_END_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	GameState.flags["act1_done"] = true


func _nihat_yap() -> Person:
	return Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true, "hair": Color("3a2a1e"), "skin": Color("ecb892")})


## Tepe düzlüğü (yarıçap ~4 m): Nihat ızgara üçgenlerinin üstünde havada kalmasın, yere bassın
func _vista_y(x: float, z: float) -> float:
	var hill := clampf(8.2 - Vector2(x, z + 4.0).length() * 0.55, 0.0, 6.0)
	return hill + sin(x * 0.08) * 1.2 + cos(z * 0.06) * 1.0 - 1.0


## Nihat'ın baktığı yer: ordugâhta kamp ateşi ve kırmızı fes, şehirde bir fener
func _vista_uzak() -> Vector3:
	return Vector3(22.0, _vista_y(22.0, -46.0), -46.0)


## Kapanışın ovası ve ufuktaki gece İstanbul'u (IlkKullanim.yer: perde altında kurulur). Ortam ışığı ve Nihat kapanışta eklenir
func _vista_kur(kok: Node3D) -> Node3D:
	var vista := Node3D.new()
	kok.add_child(vista)
	_vista_lights.clear()
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		return Color("1e2a1a").lerp(Color("2c3a24"), clampf(y / 6.0, 0.0, 1.0))
	vista.add_child(LowPoly.terrain(-120.0, 120.0, -160.0, 60.0, 40, 36, _vista_y, cf))
	# Tepenin çevresi: ot öbekleri, uzun ot, taş (Nihat düz yeşil bir levhanın üstündeydi)
	var vy := func(x: float, z: float) -> float: return LowPoly.surface_y(x, z, -120.0, 120.0, -160.0, 60.0, 40, 36, _vista_y)
	var off_top := func(x: float, z: float) -> bool: return Vector2(x, z + 4.0).length() > 1.2
	Nature.ground_detail(vista, Rect2(-16.0, -20.0, 32.0, 32.0), "grass", 1.4, 4031, vy, off_top)
	Nature.ground_detail(vista, Rect2(-16.0, -20.0, 32.0, 32.0), "tall_grass", 0.12, 4032, vy, off_top)
	Nature.ground_detail(vista, Rect2(-16.0, -20.0, 32.0, 32.0), "stone", 0.05, 4033, vy, off_top)
	# Uzakta: ordugâhta (4a) kamp ateşi, kırmızı bir fes ve çadırlar. Şehirdeki rotalarda (4b) Tolga surların içindedir;
	# orada ordugâh ve fes yerine aynı yönde şehrin bir feneri görünür.
	var far := _vista_uzak()
	var in_city := branch == "4b"
	if in_city:
		if GModel.koy(vista, "otag_ici_fener", far, 20.0, {"uyum": "boy", "boy": 0.7, "kat": "metal"}) != null:
			Flame.scatter_glows(vista, [Transform3D(Basis.from_scale(Vector3.ONE * 1.6), far + Vector3(0, 0.4, 0))], 1.2, Color("ffe2a8"), Color("ff9a38"))
		else:
			Props.box(vista, Vector3(0.3, 0.45, 0.3), far + Vector3(0, 0.22, 0), Color("ffb35a"), Vector3.ZERO, 1.5)
		var lamp := OmniLight3D.new()
		lamp.position = far + Vector3(0, 1.2, 0)
		lamp.light_color = Color("ffb35a")
		lamp.light_energy = 1.4
		lamp.omni_range = 14.0
		vista.add_child(lamp)
	else:
		_vista_lights.append(Night.campfire(vista, far, 2.4))
		if Mutfak.esya(vista, "esya_yedek_fes", far + Vector3(1.8, 1.08, 0.4), Vector3(0.7, 0.58, 0.7), 40.0) == null:
			Props.cyl(vista, 0.35, 0.45, far + Vector3(1.8, 1.3, 0.4), Color("c8262f"), Vector3.ZERO, 8, 0.28)
		for i in 12:
			Night.tent(vista, Vector3(-60 + i * 11.0, 0, -95 - (i % 3) * 8.0), 2.2)
	# Karşıda gece İstanbul'u: kara surları, meşaleler, pencere ışıkları, Ayasofya
	_vista_city(vista)
	return vista


## Perde I kapanışının ufku: Nihat'ın arkasında, kameranın baktığı yönde gece Konstantinopolis'i. Surlar ve şehir
## Scenery'den; gece okunsun diye surlarda meşale ışıkları, evlerde pencere ışıkları, Ayasofya'nın kasnağında
## kandil ışığı. Arazi (240 m) biter bitmez karanlık ova düzlemi sürer.
func _vista_city(vista: Node3D) -> void:
	Props.box(vista, Vector3(1800, 0.2, 1800), Vector3(0, -1.6, -300), Color("141c14"))
	var city := Node3D.new()
	vista.add_child(city)
	var dir := Vector2(0.62, -0.78).normalized()
	city.position = Vector3(dir.x * 300.0, -1.5, dir.y * 300.0)
	city.rotation.y = atan2(dir.x, dir.y)
	Scenery.city_walls(city, 0.0, 1100.0, 1.0, 1453, false, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	# Meşaleler alev dili ve sıcak hale (parlak kürelerdi: uzakta sarı top gibi duruyordu)
	var rn := RandomNumberGenerator.new()
	rn.seed = 31
	var torch: Array = []
	var hale: Array = []
	var mesale := func(p: Vector3, k: float) -> void:
		var w := 1.25 * k * rn.randf_range(0.85, 1.15)
		var h := 2.4 * k * rn.randf_range(0.8, 1.2)
		torch.append(Transform3D(Basis.from_scale(Vector3(w, h, w)), p))
		torch.append(Transform3D(Basis.from_scale(Vector3(w * 0.6, h * 0.62, w * 0.6)), p + Vector3(w * 0.28, 0.0, -0.1)))
		hale.append(Transform3D(Basis.from_scale(Vector3.ONE * 6.5 * k), p + Vector3(0, h * 0.4, 0)))
	var x := -540.0
	while x < 540.0:
		mesale.call(Vector3(x, 13.9, 8.0), 1.0)
		if rng.randf() < 0.5:
			mesale.call(Vector3(x + 6.0, 7.8, -1.4), 0.8)
		x += rng.randf_range(9.0, 16.0)
	Flame.scatter_flames(city, torch, 1.6)
	Flame.scatter_glows(city, hale, 0.45)
	var win: Array = []
	for i in 640:
		var p := Vector3(rng.randf_range(-520.0, 520.0), rng.randf_range(2.5, 11.0), rng.randf_range(24.0, 110.0))
		win.append(Scenery._t(p, Vector3.ZERO, Vector3(rng.randf_range(0.6, 1.2), rng.randf_range(0.8, 1.4), 0.3)))
	Scenery.scatter(city, Scenery._boxm(Vector3.ONE), win, [], Props.mat(Color("ffc978"), 2.2, false, "", false))
	# Ayasofya: kameranın bakış hattında, Nihat'ın omzunun üstünde; kasnağında kandil halkası
	var aya := Vector3(-30.0, 0, 70.0)
	Scenery.hagia_sophia(city, aya, 1.0)
	# Kasnağın kırk penceresi içeriden aydınlık (dolu halkaydı: kubbenin iki yanında hilal gibi görünüyordu)
	var kasnak: Array = []
	for i in 40:
		var a := TAU * i / 40.0
		kasnak.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.0, 1.7, 0.3)), aya + Vector3(sin(a) * 17.35, 37.6, cos(a) * 17.35)))
	Scenery.scatter(city, Scenery._boxm(Vector3.ONE), kasnak, [], Props.mat(Color("ffcf80"), 1.8, false, "", false))
	# Surların önünde birkaç nöbet ateşi (yere yakın sıcak ışık, sisin içinde okunur)
	for k in 5:
		var fp := Vector3(-240.0 + k * 120.0 + rng.randf_range(-20, 20), 0.2, -14.0)
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a48")
		l.light_energy = 4.0
		l.omni_range = 26.0
		l.position = fp + Vector3(0, 3.0, 0)
		city.add_child(l)
		_vista_lights.append(l)
		var od := Node3D.new()
		od.position = fp
		city.add_child(od)
		Mutfak.ates_kume(od, 0.0, 1.3, 3.6)
		Flame.glow(city, fp + Vector3(0, 1.5, 0), 11.0, 0.5)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	GameState.set_outcome(4, _outcome)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=4 -> 5 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter5.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter5.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW4_TITLE")
	c.nodes = [
		{"id": "4a", "key": "FLOW4_4A", "pos": Vector2(0.28, 0.17)},
		{"id": "4b", "key": "FLOW4_4B", "pos": Vector2(0.72, 0.17)},
		{"id": "sneak", "key": "FLOW4_SNEAK", "pos": Vector2(0.16, 0.3)},
		{"id": "confront", "key": "FLOW4_CONFRONT", "pos": Vector2(0.38, 0.3)},
		{"id": "chain", "key": "FLOW4_CHAIN", "pos": Vector2(0.72, 0.3)},
		{"id": "niko", "key": "FLOW4_NIKO", "pos": Vector2(0.72, 0.41)},
		{"id": "4a.1", "key": "FLOW_4A_1", "pos": Vector2(0.08, 0.55), "outcome": true},
		{"id": "4a.2", "key": "FLOW_4A_2", "pos": Vector2(0.245, 0.55), "outcome": true},
		{"id": "4a.3", "key": "FLOW_4A_3", "pos": Vector2(0.41, 0.55), "outcome": true},
		{"id": "4b.3", "key": "FLOW_4B_3", "pos": Vector2(0.575, 0.55), "outcome": true},
		{"id": "4b.1", "key": "FLOW_4B_1", "pos": Vector2(0.74, 0.55), "outcome": true},
		{"id": "4b.2", "key": "FLOW_4B_2", "pos": Vector2(0.905, 0.55), "outcome": true},
		{"id": "act2", "key": "FLOW4_ACT2", "pos": Vector2(0.5, 0.69)},
	]
	c.edges = [["4a", "sneak"], ["4a", "confront"], ["sneak", "4a.1"], ["confront", "4a.2"], ["confront", "4a.3"],
		["4b", "chain"], ["chain", "4b.3"], ["chain", "niko"], ["niko", "4b.3"], ["niko", "4b.1"], ["niko", "4b.2"],
		["4a.1", "act2"], ["4a.2", "act2"], ["4a.3", "act2"], ["4b.1", "act2"], ["4b.2", "act2"], ["4b.3", "act2"]]
	c.taken[branch] = true
	if branch == "4a":
		c.taken["sneak" if _outcome == "4a.1" else "confront"] = true
	else:
		c.taken["chain"] = true
		if not GameState.flags.get("fell_chain", false):
			c.taken["niko"] = true
	c.taken[_outcome] = true
	c.seen["act2"] = true
	for id in ["4a.1", "4a.2", "4a.3", "4b.1", "4b.2", "4b.3"]:
		if GameState.has_seen(id):
			c.seen[id] = true
	var fez_on: bool = GameState.flags.get("fez", true)
	var sin: bool = GameState.flags.get("sinerji", false)
	c.footer_lines = [
		tr("UI_FLOW_STATS") % GameState.telsiz_bag + "     ·     " + tr("UI_FLOW_FEZ") % ("✓" if fez_on else "✗") + "     ·     " + tr("UI_SINERJI") + (" ✓" if sin else " ✗"),
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW4_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	if id == "guards" and phase == "sneak" and not _busy:
		hud.set_prompt(tr("UI_PROMPT4_GUARDS"))
	else:
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if id == "guards" and phase == "sneak" and not _busy:
		_confront()


# ================================================================ yardımcılar

func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _h(key: String) -> void:
	await hud.say("SPK_HIKMET", key)


func _say(speaker: String, key: String) -> void:
	var who: Node = null
	if speaker == "SPK_NIKO" and walls:
		who = walls.niko
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.talking = false


func _wait(s: float) -> void:
	if GameState.autotest:
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Denge ipucu süreyle değil, oyuncu iki tuşu da kullanınca gider
func _denge_ipucu() -> void:
	if GameState.autotest:
		return
	var ham := GameState.tr_pad("UI_HINT4B_W")
	hud.set_prompt(ham)
	var sol := 0.0
	var sag := 0.0
	while phase in ["intro", "balance"] and _outcome == "" and (sol < 0.35 or sag < 0.35):
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		var x := Input.get_axis("move_left", "move_right")
		sol += get_process_delta_time() if x < -0.3 else 0.0
		sag += get_process_delta_time() if x > 0.3 else 0.0
	if hud and hud._istem_ham == ham:
		hud.set_prompt("")


# ================================================================ otomatik test

func _autotest_report() -> void:
	var expected: String = {"": "4a.1", "next": "4a.1", "item": "4a.2", "caught": "4a.3", "market": "4a.1",
		"chain": "4b.1", "nofez": "4b.2", "fall": "4b.3", "fez": "4a.2", "wet": "4a.2"}[GameState.autotest_variant]
	var ok: bool = _outcome == expected and GameState.flags.get("act1_done", false)
	if GameState.autotest_variant == "fez" and (GameState.given_to("spare_fez") != "huseyin" or not _huseyin_fez):
		ok = false
		printerr("AUTOTEST: yedek fes Hüseyin'in başında değil")
	if _wet_noted != (GameState.autotest_variant == "wet"):
		ok = false
		printerr("AUTOTEST: ıslak Tolga anılmadı (%s)" % _wet_noted)
	if not ok:
		printerr("AUTOTEST: beklenen sonuç %s, gelen %s" % [expected, _outcome])
	if GameState.autotest_variant in ["chain", "nofez"] and not GameState.flags.get("sinerji", false):
		ok = false
		printerr("AUTOTEST: Sinerji Tolga'nın peşine takılmadı")
	if GameState.autotest_variant in ["chain", "nofez"] and (_bot_sokak_hata != "" or not _bot_sokak_bitti):
		ok = false
		printerr("AUTOTEST: 4b sokağı: %s" % (_bot_sokak_hata if _bot_sokak_hata != "" else "hiç yürünmedi"))
	if GameState.chapter_outcomes.get(4, "") != _outcome:
		ok = false
		printerr("AUTOTEST: bölüm sonucu kaydedilmedi")
	print("AUTOTEST %s chapter=4 variant=%s branch=%s start=%s outcome=%s catches=%d fez=%s telsiz=%d" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, branch, start, _outcome, catches,
		GameState.flags.get("fez", true), GameState.telsiz_bag])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.8, false).timeout
	if branch == "4a":
		# 1. Esir çadırının önü: çıkışta nöbetçiler
		_spawn_4a()
		player.global_position = Vector3(-3.0, 0.05, -1.5)
		player.face(Vector3(0, 1.4, Camp.GATE_Z))
		hud.set_objective(tr("UI_OBJ4A_ESCAPE"), Vector3(0, 1.2, Camp.ESCAPE_Z))
		hud.bark("SPK_TOLGA", "D4A_T_04", 30.0)
		await _shot("c4_01_ordugah.png")
		# 2. Tartışma: sandığın arkasından
		_set_arguing(true)
		player.global_position = Vector3(-2.2, 0.05, 1.3)
		player.face(Vector3(0, 1.5, Camp.GATE_Z + 0.7))
		await get_tree().create_timer(0.6, false).timeout
		await _shot("c4_02_tartisma.png")
		# 3. Yüzleşme: termos
		_set_arguing(false)
		player.global_position = Vector3(0, 0.05, Camp.GATE_Z - 1.8)
		player.face(Vector3(0, 1.5, Camp.GATE_Z + 0.7))
		hud.bark("SPK_HASAN", "D4A_ITEM_THERMOS_1", 30.0)
		await get_tree().create_timer(0.5, false).timeout
		await _shot("c4_03_nobetciler.png")
		get_tree().quit()
		return
	# 4b
	walls.niko.look_target = player
	player.move_mode = "walk"
	player.gravity_on = false
	player.global_position = SeaWalls.CHAIN_START.lerp(SeaWalls.CHAIN_END, 0.55) + Vector3(0.1, 0.25, 0)
	player.face(Vector3(4, 8.0, -3.0))
	player.camera.rotation.z = -0.12
	var meter := BalanceMeter.new()
	meter.label_text = tr("UI_BALANCE")
	meter.show_keys = true
	meter.value = 0.35
	hud.add_child(meter)
	var vp := get_viewport().get_visible_rect().size
	meter.position = Vector2((vp.x - meter.size.x) / 2.0, vp.y * 0.24)   # hedef kutusunun altında (üstüne biniyordu)
	hud.bark("SPK_NIKO", "D4B_N_01", 30.0)
	await _shot("c4_04_zincir.png")
	meter.queue_free()
	player.camera.rotation.z = 0.0
	# 5. Rıhtım: tavuk geliyor
	player.gravity_on = true
	player.global_position = Vector3(2.0, SeaWalls.QUAY_Y + 0.05, -0.5)
	walls.niko.position.x = 9.0
	player.face(Vector3(10.0, 5.0, -2.2))
	var c := Chicken.new()
	c.flapping = true
	walls.add_child(c)
	c.global_position = Vector3(7.0, SeaWalls.QUAY_Y + 4.2, -1.9)
	c.scale = Vector3.ONE * 1.6
	var ring := Props.ring(walls, 0.45, 0.6, Vector3(5.8, SeaWalls.QUAY_Y + 0.04, -1.2), Color("ff3b30"), Vector3.ZERO, 2.0)
	ring.material_override = Props.mat(Color("ff3b30"), 2.0, false, "", false)
	hud.set_objective(tr("UI_OBJ4B_GATE"), Vector3(SeaWalls.GATE_X, SeaWalls.QUAY_Y + 1.4, SeaWalls.WALL_Z + 0.5))
	hud.bark("SPK_NIKO", "D4B_N_THROW_CHICKEN_1", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c4_05_niko.png")
	# 6. Perde I kapanışı
	await _act_end_shot()
	get_tree().quit()


func _act_end_shot() -> void:
	GameState.autotest = true
	await _act_end()
	GameState.autotest = false
	hud.typewriter(tr("UI_ACT1_TYPED"), 0.01)
	await get_tree().create_timer(1.0, false).timeout
	await _shot("c4_06_perde1.png")


## Tutulmada Tolga'nın elindeki ışık: telefon feneri, yoksa çakmak, o da yoksa kumandanın ışığı.
func _light_suffix() -> String:
	if "phone" in GameState.bag:
		return ""
	return "_LIGHTER" if "lighter" in GameState.bag else "_REMOTE"
