extends Node3D
## Bölüm 13 — Dönüş Penceresi (Hikmet · 2026, pazartesi 07:15). CHAPTERS Bölüm 13, §4.5.
##
## Servise 15 dakika var. Hikmet pencereyi açar; kontrol son saniyelerde Tolga'ya geçer ve Tolga
## Telsiz-Kumanda'nın kırmızı düğmesini basılı tutmalıdır. Pencerenin süresi Telsiz Bağı'na bağlıdır
## (Bağ 0: 3 sn · 5: 12 sn).
## Versiyonlar:
##   garaj   makine Hikmet'te (8.1/8.2): ⏱ zaman frekansı, kolu çek, pencere
##   depo    makineye el konuldu (8.3): sahte kartla Büro deposuna gir (Nihat katıldıysa kapı açık)
##   1453    Hikmet 1453'te (8.4): Urban'ın atölyesinde, topun gücüyle; birlikte dön ya da Hikmet kalsın
##   W4      Fatih Telsiz-Kumanda'yı tamir etti (12.4) ya da Mühendisler Meclisi (12.6): kutlama
##   13.1 döndü (T1) · 13.2 pencere kaçtı (T2) · 13.3 yanlış yıl (T3, 1977 düğünü)
##   13.4 Hikmet ile birlikte döndü · 13.5 Hikmet 1453'te kaldı
##   --autotest[=miss|wrong|depot|together|stay|w4|meclis|kitchen|city]   (varsayılan: 13.1)
##   --autotest=wrong_next: yanlış yıl (13.3), sonra Bölüm 14 ve 15 zincirle (T3 finali)

const TUNE_TIME := 19.0   # zor bir ayar: rahat yetişilsin (+5 sn)
const HOLD_RED := 1.2

const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const Dugun := preload("res://scripts/level/dugun.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
var garage: Garage
var bureau: Bureau
var hall: OtagHall
var camp: CampDay
var player: Player
var hud: Hud
var version := "garage"
var _outcome := ""
var _wrong_year := false
var _window := 6.0
var hikmet_npc: Hikmet
var wedding: Node3D


var city: ByzCity
var galata: Galata
var _place := "camp"
## Gizli Bölüm 16 (Gıdak) yolu: yalnız mutfakta (Kadri, 12.5) ve Sinerji varsa; kaçan pencere kapanmadan 16'ya geçer,
## bu yüzden kaçış repliklerinde "kapandı" denmez
var _gidak := false


func _ready() -> void:
	GameState.snapshot(13)
	_place = GameState.last_place()     # flags["cur_scene"] burada hâlâ önceki bölümü gösterir
	_apply_autotest_setup()
	var ch8: String = GameState.chapter_outcomes.get(8, "8.1")
	var ch12: String = GameState.chapter_outcomes.get(12, "12.1")
	# Sıra önemli: makinenin yeri (8.4 Hikmet 1453'te, 8.3 makine Büro deposunda) Fatih'in tamiri (12.4) ile
	# çelişmez; 12.4 yalnız makine garajdayken (8.1/8.2) garaj sürümünü W4 yapar
	if ch12 == "12.6":
		version = "meclis"
	elif ch8 == "8.4":
		version = "1453"
	elif ch8 == "8.3":
		version = "depot"
	elif ch12 == "12.4":
		version = "w4"
	_window = 3.0 + GameState.telsiz_bag * 1.8
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "countdown"
	player = Player.new()
	player.hand_style = "tolga" if version in ["1453", "meclis"] else "hikmet"
	add_child(player)
	player.frozen = true
	hud.set_fez(version in ["1453", "meclis"] and GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	match GameState.autotest_variant:
		"wrong", "wrong_next":
			GameState.chapter_outcomes[8] = "8.2"
		"depot":
			GameState.chapter_outcomes[8] = "8.3"
			GameState.flags["machine"] = "confiscated"
		"together", "stay":
			GameState.chapter_outcomes[8] = "8.4"
		"w4":
			GameState.chapter_outcomes[12] = "12.4"
		"meclis":
			GameState.chapter_outcomes[8] = "8.4"
			GameState.chapter_outcomes[12] = "12.6"
		"city":
			GameState.flags["cur_scene"] = "chapter12b"
			_place = "city"
		"kitchen":
			GameState.chapter_outcomes[12] = "12.5"
		"gidak":
			GameState.chapter_outcomes[12] = "12.5"     # Gıdak yalnız mutfakta açılır (aşağıda)
		"galata":                                       # 10G.1: Venedik gemisinden Büro'ya, oradan Galata'ya
			GameState.chapter_outcomes.erase(12)
			GameState.chapter_outcomes[10] = "10G.1"
			GameState.flags["cur_scene"] = "chapter10g"
			_place = "galata"


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH13_TITLE"), 44, Color("f2e6c9")], [tr({"1453": "UI_CH13_SUB_1453", "meclis": "UI_CH13_SUB_MECLIS"}.get(version, GameState.line_variant("UI_CH13_SUB"))), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	match version:
		"garage":
			await _garage_version()
		"depot":
			await _depot_version()
		"1453":
			await _h3_version()
		"w4":
			await _w4_version()
		"meclis":
			await _meclis_version()
	await _end_chapter()


# ---------------------------------------------------------------- garaj

func _load_garage(spin := 0.0) -> void:
	garage = Garage.new()
	add_child(garage)
	garage.spin = spin
	if spin > 0.0:
		_place_audio("garage", "fluorescent")      # garaja dönüş: kendi müziği ve floresan uğultusu
	garage.panel_screen.text = "----"
	garage.gidenler_rafta_yok()


func _garage_version() -> void:
	_load_garage()
	_hikmet_hand()
	player.global_position = Garage.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await _h("D13_H_01")
	await _h("D13_H_02")
	player.face(garage.panel_node.global_position + Vector3(0, 1.2, 0))
	await _open_window("D13_H_TUNE")
	await _tolga_moment()


## Frekans + kol: pencere açılır. 8.2'de (parça eksik) frekans daha zor; kaçarsa yanlış yıl.
func _open_window(line: String) -> void:
	await _h(line)
	var parts_missing: bool = GameState.chapter_outcomes.get(8, "") == "8.2"
	var ok := await _tune(TUNE_TIME * (0.6 if parts_missing else 1.0), not GameState.autotest_variant in ["wrong", "wrong_next"])
	if garage:
		garage.panel_screen.text = "1453" if ok else "1977"
	if not ok:
		_wrong_year = true
		await _h("D13_H_WRONG")
	else:
		await _h("D13_H_TUNED")
	await _h("D13_H_LEVER")
	player.hand_gesture("reach")
	await _hold_qte("UI_CH13_LEVER", "interact", 1.5, true, "UI_CH13_LEVER_BAR")
	Audio.sfx("kick_metal", -10.0, 0.7)          # kol yerine oturur (kol, makine ve pencere sessizdi)
	if garage:
		var tw := create_tween()
		tw.tween_property(garage, "spin", 5.0, 1.5)
		garage.machine_light.light_energy = 2.5
		if garage.lever:
			create_tween().tween_property(garage.lever, "rotation:z", deg_to_rad(-70.0), _d(0.35)).set_trans(Tween.TRANS_BACK)
		# Pencere gerçekten açılır: halkanın içinde parıltı (yalnız makine hızlanıyordu)
		create_tween().tween_property(garage, "portal", 1.0, _d(1.2))
	Audio.sfx("machine_spin", -6.0)
	player.shake(0.5)
	await _h("D13_H_OPEN")


## Kontrol Tolga'ya geçer: pencere açıkken kırmızı düğmeyi basılı tut.
func _tolga_moment() -> void:
	await hud.fade_to(1.0, 0.4, Color.WHITE)
	if garage:
		garage.queue_free()
		garage = null
	if bureau:
		bureau.get_parent().remove_child(bureau)      # aynı karede kurulan sahneyle üst üste binmesin
		bureau.queue_free()
		bureau = null
	var kitchen: bool = GameState.chapter_outcomes.get(12, "") == "12.5"
	# Geri çağrı oyuncuyu en son bulunduğu yerde yakalar: Bizans'tan (ya da kuşatmanın sonunda Ayasofya'dan) gelen
	# otağa ışınlanmaz
	var place := _place
	# Bölüm 12'yi atlayan yollar (10B, 10G, 10L, 10Z → 11 → 13): Tolga Fatih'in otağında değil, 10'da kaldığı yerde
	# (otağda "Burada da bir yerin var" diyen Fatih'i dinliyordu)
	if not GameState.chapter_outcomes.has(12) and place not in ["city", "galata"]:
		var r10 := str(GameState.chapter_outcomes.get(10, ""))
		if r10.begins_with("10Z"):
			kitchen = true
		elif r10.begins_with("10G"):
			place = "galata"
		elif r10.begins_with("10B") or r10.begins_with("10L"):
			place = "camp"
	# G19: beyaz kararma altında koyu perde yok, yalnız nabız (kurulum kapsamı). Şehir (v2 ByzCity) ~30 sn sürüyor:
	# yarım dakikalık boş beyaz ekran yerine yükleme perdesi (kalkınca altından beyaz kararma görünür)
	if place == "city":
		await GameState.kurulum_perdesi_bekle(scene_file_path, "tolga_" + place, player)
	else:
		GameState.kurulum_perdesi_ac(scene_file_path, "tolga_" + place, false, player)
	if place == "camp" and not kitchen:      # mutfak (12.5, 10Z) ordugâhın içinde: önce o (bu dal mutfağı hiç bırakmıyordu)
		camp = CampDay.new()
		add_child(camp)
		camp.meydan_doldur()
		camp.goat.chase = null
		_place_audio("camp_day", "crowd_camp")
		player.global_position = CampDay.URBAN_POS + Vector3(3.6, 0.05, 0.4)
		player.face(camp.urban.global_position + Vector3(0, 1.4, 0))
	elif place == "city":
		kitchen = false
		city = ByzCity.new()
		add_child(city)
		_place_audio("byzantium", "amb_city_day")
		player.global_position = ByzCity.START + Vector3(0, 0.05, -4.0)
		player.face(city.niko.global_position + Vector3(0, 1.5, 0))
		city.niko.look_target = player
		get_tree().call_group("kurulum_akisi", "akis_bitir")      # HIZ 44: yakın katmanlar perde altında (oyunda takılmasın)
	elif place == "galata":
		kitchen = false
		galata = Galata.new()
		add_child(galata)
		_place_audio("galata", "amb_shore_day")
		player.global_position = Galata.SPAWN + Vector3(0, 0.05, 0)
		player.face(Galata.FISH + Vector3(0, 1.2, 0))
	elif kitchen:
		camp = CampDay.new()
		add_child(camp)
		camp.meydan_doldur()
		camp.goat.chase = null
		_place_audio("kitchen", "crowd_camp")
		player.global_position = CampDay.KITCHEN_SPAWN + Vector3(0, 0.05, 0)
		player.face(camp.kadri.global_position + Vector3(0, 1.4, 0))
	else:
		hall = OtagHall.new()
		add_child(hall)
		_place_audio("audience", "crowd_camp")
		player.global_position = OtagHall.TOLGA_SPOT + Vector3(0, 0.05, 0)
		player.face(hall.fatih.global_position + Vector3(0, 1.6, 0))
	await GameState.kurulum_perdesi_kapat()
	# Gıdak (Bölüm 16) yalnız mutfakta: ordugâhta yeniçeriler Tolga'yı oradan taşır. Otağ ya da şehir/Galata'da
	# kalmış Tolga'yı yeniçerilerin omzunda 16'ya taşımak tutarsız olurdu.
	_gidak = kitchen and (GameState.flags.get("sinerji", false) or GameState.autotest_variant == "gidak")
	_switch_hand("tolga")
	player.select_item(0)            # "Telsiz-Kumanda": kırmızı düğme elde (elde telefon vardı)
	hud.set_fez(GameState.flags.get("fez", true))
	# Anlamsız ışınlanma gibi durmasın: nerede olduğumuzu ve ne yapacağımızı söyle
	await hud.card([[tr("UI_CH13_SWITCH"), 26, Color("2a2a30")], [tr("UI_CH13_SWITCH_SUB"), 18, Color(0.2, 0.2, 0.25, 0.85)]], 2.4)
	hud.clear_card()
	await hud.fade_to(0.0, 0.4, Color.WHITE)
	# 10G.1: Tolga Venedik gemisiyle yola çıkmıştı. Galata limanı zincirin içinde: gemi zincire kadar gidip döndü
	# (Galata'da belirmesin)
	if place == "galata" and str(GameState.chapter_outcomes.get(10, "")) == "10G.1":
		await _t("D13_T_GALATA_SHIP")
	# "(Telsiz) EVLÂT! BAS!": telsizden gelir (bark yolunda bip ve cızırtı çalmıyordu)
	Audio.sfx("radio_beep", -8.0)
	Audio.sfx("radio_static", -16.0, 1.2)
	player.radio_listen(3.0)
	hud.bark("SPK_HIKMET", "D13_H_PRESS", 3.0)
	var pressed := await _red_button()
	if pressed:
		await _t("D13_T_PRESSED")
		if _wrong_year:
			await _wrong_year_scene()
			_outcome = "13.3"
		else:
			await _return_scene()
			_outcome = "13.1"
	else:
		# Gıdak yolunda pencere henüz kapanmadı (16'da 90 sn): "kapandı" repliği yok, doğrudan kart
		if not _gidak:
			await _t("D13_T_MISSED")
			if GameState.telsiz_bag <= 0:
				await _t("D9_T_RADIO_DEAD")      # telsiz bağı yok: Hikmet'in cızırtılı sesi gelmez (12B ile aynı kural)
			else:
				await _say("SPK_HIKMET", "D13_H_MISSED")
			if kitchen:
				await _say("SPK_KADRI", "D13_K_MISSED")
			elif place == "city":
				var knows: bool = GameState.flags.get("niko_friend", false) or str(GameState.chapter_outcomes.get(6, "")).begins_with("6b")
				await hud.say("SPK_NIKO", "D13_N_MISSED" if knows else "D13_N_MISSED_STRANGER")
			elif place == "galata":
				await _t("D13_T_MISSED_GALATA")
			elif place == "camp":
				pass                        # ordugâhta Urban'ın topunun başında: Fatih yok
			else:
				await hud.say("SPK_FATIH", "D13_F_MISSED" if GameState.flags.get("fatih_name", false) else "D13_F_MISSED_NONAME")
		GameState.flags["tolga_fate"] = "T2"
		_outcome = "13.2"


## Pencere geri sayımı; kırmızı düğme HOLD_RED saniye basılı tutulmalı.
func _red_button() -> bool:
	var left := _window
	var hold := 0.0
	var auto_press := GameState.autotest_variant not in ["miss", "gidak", "city"]
	hud.set_qte(GameState.tr_pad("UI_CH13_PRESS"))          # kolda kırmızı düğme B
	var beeped := false
	while left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue                     # duraklatma menüsünde pencere beklemede (sayaç akıyordu)
		var dt := get_process_delta_time()
		left -= dt
		hud.set_chase(tr("UI_CH13_WINDOW") % ceili(left), left / _window)
		var down := Input.is_action_pressed("red_button") or (GameState.autotest and auto_press and left < _window - 0.5)
		if down:
			if not beeped:
				beeped = true
				Audio.sfx("ui_select", -12.0, 0.8)       # düğmeye basılır
			hold += dt
			player.press_red(hold / HOLD_RED)
		else:
			hold = maxf(0.0, hold - dt * 2.0)
			player.press_red(0.0)
		hud.set_red_progress(hold / HOLD_RED)
		if hold >= HOLD_RED:
			break
	hud.set_qte("")
	hud.set_chase("", 0.0)
	hud.set_red_progress(0.0)
	player.press_red(0.0)
	Audio.sfx("radio_beep" if hold >= HOLD_RED else "machine_jump", -6.0 if hold >= HOLD_RED else -10.0)   # kilit ya da pencere kapanır
	return hold >= HOLD_RED


func _return_scene() -> void:
	await hud.fade_to(1.0, 0.6, Color.WHITE)
	_clear_levels()
	_load_garage(1.0)
	player.global_position = _off_ring()
	player.face(Garage.SPAWN_POS + Vector3(0, 1.4, 0))
	hikmet_npc = Hikmet.new()
	hikmet_npc.position = Garage.SPAWN_POS + Vector3(0, 0, -0.3)
	hikmet_npc.look_target = player
	add_child(hikmet_npc)
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	var tw := create_tween()
	tw.tween_property(garage, "spin", 0.0, 2.0)
	await _say("SPK_HIKMET", "D13_H_BACK_1" if GameState.flags.get("has_kaftan", false) else "D13_H_BACK_1_NOKAFTAN")
	if version == "depot":
		await _say("SPK_HIKMET", "D13_H_BACK_DEPOT")       # makine Büro deposundaydı: garajda dönüyor olması açıklansın
	await _t("D13_T_BACK_2")
	await _say("SPK_HIKMET", "D13_H_BACK_3")
	await _t("D13_T_BACK_4")
	GameState.flags["tolga_fate"] = "T1"


func _wrong_year_scene() -> void:
	await hud.fade_to(1.0, 0.6, Color.WHITE)
	_clear_levels()
	var young := _build_wedding()
	player.global_position = Vector3(-1.2, 0.05, 6.4)
	player.face(young.global_position + Vector3(0, 1.0, 0))
	Audio.music("halay_1977", 1.0)
	Audio.ambience("crowd_camp")
	await hud.card([[tr("UI_CH13_1977"), 34, Color("2a2a30")], [tr("UI_CH13_1977_SUB"), 20, Color(0.2, 0.2, 0.25, 0.8)]], 2.6)
	hud.clear_card()
	# Sahne kurulu: beyazdan açılır (eskiden beyaz ekranda kalıyordu)
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	# Önce düğün: halay dönüyor, balkonlardan alkış; sonra köşede oturan genç Hikmet
	player.face(Vector3(0, 1.2, -1.0))
	await _wait(1.8)
	player.face(young.global_position + Vector3(0, 1.0, 0))
	await _t("D13_T_1977_1")
	young.look_target = player
	young.talking = true
	await _say("SPK_HIKMET", "D13_H_1977_2")
	young.talking = false
	await _t("D13_T_1977_3")
	# Genç Hikmet sarı elbiseli kıza bakar: o da ona bakıyor (1977'de de bakmıştı)
	young.look_target = _girl
	_girl.look_target = young
	player.face(_girl.global_position + Vector3(0, 1.4, 0))
	await _wait(1.0)
	player.face(young.global_position + Vector3(0, 1.0, 0))
	young.talking = true
	await _say("SPK_HIKMET", "D13_H_1977_4")
	young.talking = false
	await _t("D13_T_1977_5")
	# Kalkar. Davul susar, klarnet o şarkıyı çalmaya başlar; halay yavaşlar
	young.set_activity("")
	young.position.y = 0.0
	young.emote("nod")
	Audio.music("wedding_1977", 2.5)
	_halay_speed = 0.07
	for d in _halay:
		d.rig.halay_bpm = 88.0
	await _wait(0.8)
	var meet := _girl.global_position + (young.global_position - _girl.global_position).normalized() * 0.8
	meet.y = 0.0
	var tw := create_tween()
	tw.tween_property(young, "position", meet, _d(2.6))
	if not GameState.autotest:
		for k in 6:
			get_tree().create_timer(k * 0.42, false).timeout.connect(func():
				if is_instance_valid(young):
					Audio.sfx_at("footstep_stone_%d" % (k % 4 + 1), young, -12.0))
	await tw.finished
	young.face_toward(_girl.global_position)
	_girl.emote("laugh")
	await _wait(1.0)
	# Halaybaşı mendili ona uzatır: bu gece başı Hikmet çeker
	var lead: Person = _halay[0]
	lead.set_activity("halay")
	lead.emote("wave")
	await _wait(0.8)
	# İkisi halayın başına girer; Hikmet mendili sallar
	_halay.push_front(_girl)
	_halay.push_front(young)
	young.look_target = null
	_girl.look_target = null
	_girl.set_activity("halay")
	young.set_activity("halay_lead")
	for d in [young, _girl]:
		d.set_meta("no_yield", true)
	young.set_meta("mendil", true)
	if lead.has_node("Mendil"):
		lead.get_node("Mendil").queue_free()      # mendil el değiştirir (eskisinin elinde de kalıyordu)
	_add_mendil(young)
	for d in [young, _girl]:
		d.rig.halay_bpm = 88.0
	_halay_join = 0.0
	await _wait(3.0)
	young.emote("cheer")
	player.face(young.global_position + Vector3(0, 1.3, 0))
	young.talking = true
	await _say("SPK_HIKMET", "D13_H_1977_6")
	young.talking = false
	await _t("D13_T_1977_7")
	# Tolga da halaya girer: kuyruğa, serçe parmağı son dansçının elinde; kamera halayla döner
	await hud.fade_to(1.0, 0.5, Color.WHITE)
	player.gravity_on = false
	player.show_remote(false)      # elleri halayda: kumanda cepte
	_tolga_in_halay = true
	_tolga_t = 0.0
	await hud.fade_to(0.0, 0.8, Color.WHITE)
	await _wait(3.5)
	# Düğün fotoğrafçısı: flaş
	_flash()
	await _wait(0.6)
	await _t("D13_T_1977_8")
	await _wait(2.0)
	_tolga_in_halay = false
	player.gravity_on = true
	GameState.flags["tolga_fate"] = "T3"


## Halay: dansçılar bir yay üstünde yavaşça döner; oyuncu halaya girdiyse kuyrukta onlarla döner.
var _halay: Array = []
var _girl: Person
var _halay_ang := 0.0
var _halay_speed := 0.12
var _halay_join := -1.0
var _tolga_in_halay := false
var _tolga_t := 0.0
var _flash_light: OmniLight3D
const HALAY_C := Vector3(0.6, 0, -0.6)
const HALAY_R := 2.9
const HALAY_GAP := 0.34


func _process(delta: float) -> void:
	if wedding == null or not is_instance_valid(wedding) or _halay.is_empty():
		return
	_halay_ang += delta * _halay_speed
	for i in _halay.size():
		var d: Person = _halay[i]
		if not is_instance_valid(d):
			continue
		var a := _halay_ang - i * HALAY_GAP
		var target := HALAY_C + Vector3(sin(a), 0, cos(a)) * HALAY_R
		if _halay_join >= 0.0 and i < 2:
			# Yeni girenler yerlerine yürüyerek geçer
			d.position = d.position.lerp(target, clampf(delta * 1.6, 0.0, 1.0))
			d.position.y = 0.0
		else:
			d.position = target
		# Yüzü halkanın içine, biraz gidiş yönüne
		var inward := HALAY_C - d.position
		d.rotation.y = lerp_angle(d.rotation.y, atan2(inward.x, inward.z) + 0.5, clampf(delta * 4.0, 0.0, 1.0))
	if _tolga_in_halay:
		var a := _halay_ang - _halay.size() * HALAY_GAP
		var pos := HALAY_C + Vector3(sin(a), 0, cos(a)) * HALAY_R
		pos.y = 0.05 + maxf(0.0, sin(GameState.play_time * TAU * 88.0 / 60.0)) * -0.04
		player.global_position = pos
		# Önce kendisine uzanan ele bakar, sonra başını kaldırıp halkanın karşısındakileri görür
		_tolga_t += delta
		var karsi := HALAY_C + Vector3(sin(a - 1.4), 0, cos(a - 1.4)) * HALAY_R + Vector3(0, 1.3, 0)
		var son = _halay.back()
		if is_instance_valid(son):
			var el: Vector3 = (son as Person).global_position.lerp(pos, 0.35)
			el.y = 1.08
			karsi = el.lerp(karsi, smoothstep(1.3, 2.7, _tolga_t))
		player.face(karsi)


func _flash() -> void:
	if _flash_light == null:
		return
	Audio.sfx("camera", -8.0)          # düğün fotoğrafçısının flaşı (mühür sesi çalıyordu)
	var tw := create_tween()
	_flash_light.light_energy = 14.0
	tw.tween_property(_flash_light, "light_energy", 0.0, 0.35)


## Halaybaşının mendili: dıştaki boş elinde, bir ucundan tuttuğu kırmızı basma mendil; kol sallandıkça dalgalanır (level/mendil.gd).
func _add_mendil(p: Person) -> void:
	if p.rig == null or p.rig.arm_l == null:
		return
	var m: MeshInstance3D = preload("res://scripts/level/mendil.gd").new()
	m.set("kisi", p)
	p.add_child(m)


## Zurna / klarnet: dudaktan öne aşağı uzanır, iki el borunun üstünde (eskiden boru göğsün önünde havada, kollar yanda).
func _nefesli(mus: Person, zurna: bool) -> void:
	mus.set_activity("nefesli")
	mus.set_meta("el_hedef", [Vector3(0.03, 1.455, 0.25), Vector3(-0.03, 1.4, 0.35)] if zurna
		else [Vector3(0.03, 1.4, 0.26), Vector3(-0.03, 1.28, 0.38)])
	var n := Node3D.new()
	n.name = "Nefesli"
	mus.add_child(n)
	n.position = Vector3(0, 1.545, 0.135)
	n.rotation_degrees = Vector3(118 if zurna else 132, 0, 0)      # yerel +Y borunun ucuna doğru
	if zurna:
		Props.cyl(n, 0.004, 0.05, Vector3(0, 0.025, 0), Color("d8c69a"), Vector3.ZERO, 8, 0.007)
		Props.cyl(n, 0.016, 0.006, Vector3(0, 0.052, 0), Color("c9a24a"), Vector3.ZERO, 14)
		Props.cyl(n, 0.011, 0.3, Vector3(0, 0.2, 0), Color("6a3a1a"), Vector3.ZERO, 14, 0.015)
		Props.cyl(n, 0.015, 0.11, Vector3(0, 0.4, 0), Color("6a3a1a"), Vector3.ZERO, 16, 0.05)
		Props.cyl(n, 0.051, 0.008, Vector3(0, 0.456, 0), Color("c9a24a"), Vector3.ZERO, 16)
		for k in 6:
			Props.cyl(n, 0.004, 0.003, Vector3(0, 0.1 + k * 0.034, -0.0135), Color("1a0f08"), Vector3(90, 0, 0), 8)
	else:
		Props.cyl(n, 0.007, 0.07, Vector3(0, 0.035, 0), Color("141416"), Vector3.ZERO, 12, 0.014)
		Props.cyl(n, 0.0145, 0.42, Vector3(0, 0.28, 0), Color("1b1b1e"), Vector3.ZERO, 14)
		Props.cyl(n, 0.0145, 0.1, Vector3(0, 0.54, 0), Color("1b1b1e"), Vector3.ZERO, 16, 0.036)
		for yy: float in [0.075, 0.2, 0.34, 0.488]:
			Props.cyl(n, 0.0165, 0.008, Vector3(0, yy, 0), Color("c8ccd2"), Vector3.ZERO, 14)
		for k in 7:
			Props.cyl(n, 0.0075, 0.004, Vector3(0, 0.11 + k * 0.052, -0.0165), Color("d4d8de"), Vector3(90, 0, 0), 10)
		Props.cyl(n, 0.0025, 0.34, Vector3(0.012, 0.29, -0.012), Color("c8ccd2"), Vector3.ZERO, 6)
	Props.strip_outlines(n)


## Düğündeki kişinin modeli: sırayla değişir (herkes aynı kadın ve aynı adamdı). Sarı elbise yalnız Hikmet'e bakan kızda.
func _konuk(p: Person, no: int, ad := "") -> void:
	p.set_meta("gderi_tip", "s1977_kadin" if p.skirt else "s1977_erkek")
	if ad == "":
		ad = ["s1977_kadin", "s1977_teyze", "s1977_kadin_b"][no % 3] if p.skirt else ["s1977_genc", "s1977_erkek", "s1977_dayi", "s1977_erkek_b"][no % 4]
	if GModel.dosya_var("res://assets/models/g/kadro/%s.glb" % ad):
		p.set_meta("gderi_model", ad)


## Balkondaki komşunun işi (hepsi elleri önde kenetli, manken gibi duruyordu): 1 iki eli korkulukta aşağı eğilmiş, 2 çayını içiyor,
## 3 ipten çamaşır topluyor, 4 bir eli korkulukta el sallayan/alkışlayan
func _balkon_is(el: Node, side: Node3D, nb: Person, by: Vector3, no: int, alkis: bool, pay: float) -> void:
	var xf := side.transform
	var dis := xf.basis.z.normalized()
	var x := by.x
	match no % 4:
		1:
			nb.position = Vector3(x, by.y, 0.58)
			for s: Array in [["l", 0.24], ["r", -0.20]]:
				el.dayan(nb, s[0], xf * Vector3(x + float(s[1]), by.y + 1.008, 0.955), (dis + xf.basis.x.normalized() * float(s[1]) * -0.9).normalized(), 0.75)
			Crowd.sonra(nb, 0.6, func() -> void:
				if is_instance_valid(nb) and nb.rig != null:
					nb.rig.bel_egim = 0.42)
		2:
			nb.position = Vector3(x, by.y, 0.52)
			nb.rotation.y = 0.45
			el.dayan(nb, "l", xf * Vector3(x + 0.34, by.y + 1.008, 0.955), dis, 0.75)
			nb.hold_item(Handover.tea_glass(), false, false)
		3:
			nb.position = Vector3(x + 0.1, by.y, 0.42)
			var cr := RandomNumberGenerator.new()
			cr.seed = 77 + no
			Dugun.camasir(side, Vector3(x - 1.16, by.y + 1.86, 0.90), Vector3(x + 1.16, by.y + 1.86, 0.90), cr, 4)
			nb.carry("basket")
		_:
			nb.position = Vector3(x, by.y, 0.55)
			if alkis:
				nb.set_activity("clap")
				nb.rig.halay_offset = pay
			else:
				nb.rotation.y = -0.4
				el.dayan(nb, "r", xf * Vector3(x - 0.30, by.y + 1.008, 0.955), dis, 0.75)


## 1977 · mahalle düğünü: apartmanların arasındaki avlu; balkonlardan bakan komşular, ampul dizileri ve bayrak
## süsleri, sahnede davul-zurna ve klarnet, gelin ile damadın masası, halay, çay bardakları, koşuşan çocuklar,
## fotoğrafçı. Köşede taburesinde oturan genç Hikmet (siyah saç, kalın gözlük) ve ona bakan sarı elbiseli kız.
func _build_wedding() -> Person:
	wedding = Node3D.new()
	add_child(wedding)
	_halay.clear()
	_halay_ang = 0.0
	_halay_speed = 0.12
	_halay_join = -1.0
	Audio.voice_space("outdoor")
	# Yaz gecesi: yıldızlı gök, ay; avluyu ampuller ısıtır (gök düz mor levhaydı)
	Night.environment(wedding, 0.004)
	for c in wedding.get_children():
		if c is WorldEnvironment:
			var e: Environment = (c as WorldEnvironment).environment
			e.ambient_light_color = Color("c9a884")
			e.ambient_light_energy = 0.36
			e.glow_intensity = 0.55
		elif c is DirectionalLight3D:
			(c as DirectionalLight3D).light_energy *= 0.55      # avluda ay ışığı ampullerden baskındı (mor yarım gölgeler)
	Dugun.zemin(wedding)
	Dugun.isik_yer.clear()
	var balkon_el := preload("res://scripts/level/el_sabit.gd").new()
	wedding.add_child(balkon_el)
	# Avluyu çeviren apartmanlar: üç katlı cepheler, ışıklı pencereler, balkonlar (sahne tarafı: kuzey)
	var sides := [[Vector3(0, 0, -10), 0.0], [Vector3(-10, 0, 0), PI / 2.0], [Vector3(10, 0, 0), -PI / 2.0], [Vector3(0, 0, 10), PI]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	var komsu := 0
	for si in sides.size():
		var side := Node3D.new()
		side.position = sides[si][0]
		side.rotation.y = sides[si][1]
		wedding.add_child(side)
		Mutfak.kati(side, Vector3(20, 12.0, 0.5), Vector3(0, 6.0, -0.25))
		# Balkondaki komşular: aşağı bakar, bazısı alkışlar
		for by: Vector3 in Dugun.cephe(side, si, rng, si == 3):
			if rng.randf() > 0.8:
				continue
			var nb := Person.new({"coat": [Color("8a4a5a"), Color("4a6a8a"), Color("6a7a4a"), Color("e8e0d0")][rng.randi() % 4],
				"hat": "scarf" if rng.randf() < 0.5 else "none", "scarf": [Color("d88aa0"), Color("e8e0c8"), Color("7a9ac8")][rng.randi() % 3],
				"mustache": rng.randf() < 0.4, "skirt": komsu % 2 == 0})
			_konuk(nb, komsu + 1)
			komsu += 1
			nb.position = by
			nb.set_meta("no_audit", true)
			nb.set_meta("no_talk", true)
			side.add_child(nb)
			var alkis := rng.randf() < 0.5
			var pay := rng.randf() * 0.4 if alkis else 0.0
			_balkon_is(balkon_el, side, nb, by, komsu, alkis, pay)
	# Telde sallanan renkli ampuller ve flamalar (ampuller havada, telsizdi)
	var ipler := Ofis.new()
	for k in 4:
		var z := -6.0 + k * 4.0
		Dugun.ampuller(wedding, ipler, Vector3(-9.9, 4.3, z), Vector3(9.9, 4.3, z + (1.2 if k % 2 == 0 else -1.2)), 0.75, 15, k)
		Dugun.flamalar(wedding, ipler, Vector3(-9.9, 5.0, z + 2.0), Vector3(9.9, 5.0, z + 1.4), 0.7, 22, rng)
		var l := OmniLight3D.new()
		l.position = Vector3(0, 3.3, z)
		l.light_color = Color("ffd2a0")
		l.light_energy = 1.25
		l.omni_range = 9.0
		wedding.add_child(l)
	ipler.kur(wedding)
	Dugun.havuz(wedding)
	Dugun.camasir(wedding, Vector3(-9.0, 7.6, 3.4), Vector3(-9.0, 7.6, 9.0), rng)
	Dugun.camasir(wedding, Vector3(9.0, 7.4, 2.6), Vector3(9.0, 7.4, 8.6), rng)
	# Avlunun köşesinde çınar
	Dugun.cinar(wedding, Vector3(-7.4, 0, 7.0), 6.2)
	BitkiKit.govde(wedding, Vector3(-7.4, 0, 7.0), 0.3, 2.6)
	Dugun.agac_dibi(wedding, Vector3(-7.4, 0, 7.0))
	preload("res://scripts/level/avlu_esya.gd").kur(wedding)      # ön zemin: seksek, oyuncak, gazoz kasası, serpantin
	# Sahne: tahta kürsü, davulcu, zurnacı, klarnetçi; direkte hoparlör
	Dugun.kursu(wedding, Vector3(0, 0, -8.6), Vector2(4.4, 1.9), 0.3)
	var band := [[-1.2, "davul"], [0.0, "zurna"], [1.2, "klarnet"]]
	for bi in band.size():
		var mus := Person.new({"coat": [Color("5a3a2a"), Color("3a4a6a"), Color("2a2a30")][bi], "pants": Color("2a2a30"),
			"mustache": true, "hair": Color("1a1a1a")})
		_konuk(mus, [0, 1, 2][bi], ["s1977_dayi", "s1977_erkek", "s1977_genc"][bi])
		mus.position = Vector3(band[bi][0], 0.3, -8.7)
		mus.set_meta("no_talk", true)
		wedding.add_child(mus)
		match band[bi][1]:
			"davul":
				DrumBeat.attach(mus, Color("d8b070"), false)     # düğün müziği kayıttan çalar: davulcu sessiz vurur
			"zurna":
				_nefesli(mus, true)
			"klarnet":
				_nefesli(mus, false)
	Dugun.hoparlor(wedding, Vector3(2.75, 0, -8.9))
	# Gelin ve damadın masası (iki katlı pasta, karanfiller, beyaz örtü)
	var gt := Vector3(6.2, 0, -6.4)
	Dugun.masa(wedding, gt, Vector2(2.2, 0.9), rng, true)
	var bride := Person.new({"coat": Color("f8f6f0"), "pants": Color("f8f6f0"), "skirt": true, "hat": "veil", "hair": Color("3a2414")})
	_konuk(bride, 0, "s1977_gelin")
	bride.set_meta("no_unclip", true)
	Dugun.sandalye(wedding, gt + Vector3(-0.45, 0, -0.75), 0.0)
	Dugun.sandalye(wedding, gt + Vector3(0.45, 0, -0.75), 0.0)
	bride.position = gt + Vector3(-0.45, 0, -0.75)
	bride.set_meta("no_talk", true)
	wedding.add_child(bride)
	bride.set_activity("sit")
	var groom := Person.new({"coat": Color("2a2a34"), "pants": Color("2a2a34"), "mustache": true, "hair": Color("1a1410")})
	_konuk(groom, 0, "s1977_damat")
	groom.set_meta("no_unclip", true)
	groom.position = gt + Vector3(0.45, 0, -0.75)
	groom.set_meta("no_talk", true)
	wedding.add_child(groom)
	groom.set_activity("sit")
	# Konuk masaları: çay bardakları, gazoz şişeleri, oturan konuklar (bazısı alkışlar)
	for ti in 3:
		var t: Vector3 = [Vector3(-6.5, 0, -5.5), Vector3(-6.5, 0, -1.5), Vector3(6.5, 0, -1.5)][ti]
		Dugun.masa(wedding, t, Vector2(2.4, 1.0), rng)
		for sx: float in [-0.6, 0.6]:
			Dugun.sandalye(wedding, t + Vector3(sx, 0, -0.95), 0.0)
		Dugun.sandalye(wedding, t + Vector3(-0.7, 0, 1.0), PI + 0.2)
		for k in 2:
			var g := Person.new({"coat": [Color("7a5a3a"), Color("8a4a5a"), Color("4a5a7a")][(ti + k) % 3], "skirt": (ti + k) % 2 == 0,
				"hat": "scarf" if (ti + k) % 3 == 0 else "none", "mustache": (ti + k) % 2 == 1})
			_konuk(g, ti + 2)
			# Masanın arkasında (sahne tarafı), yüzü avluya ve halaya dönük
			g.position = t + Vector3(-0.6 + k * 1.2, 0, -0.95)
			g.rotation.y = 0.0
			g.set_meta("no_talk", true)
			g.set_meta("no_unclip", true)
			wedding.add_child(g)
			g.set_activity("sit")
	# Halay: yay biçiminde, serçe parmaklar birbirine; başta mendil sallayan halaybaşı
	var coats := [Color("c8323a"), Color("2f5fa8"), Color("e8b040"), Color("3a8a4a"), Color("9a4a8a"), Color("e87a4a"), Color("5a7a9a"), Color("b8604a")]
	for i in 8:
		var d := Person.new({"coat": coats[i], "pants": Color("3a3a40"), "skirt": i % 2 == 0, "hair": Color("2a1e14"),
			"mustache": i % 2 == 1, "hat": "scarf" if i == 4 else "none"})
		_konuk(d, i / 2)
		d.set_meta("no_unclip", true)
		d.set_meta("no_audit", true)
		d.set_meta("no_talk", true)
		d.set_meta("no_yield", true)      # yeri halay yayından gelir: dönen komşusu onu itmesin
		wedding.add_child(d)
		d.set_activity("halay_lead" if i == 0 else "halay")
		d.rig.halay_offset = i * 0.05
		if i == 0:
			_add_mendil(d)
		_halay.append(d)
	var he: Node = preload("res://scripts/level/halay_el.gd").new()      # avuç avuca el ele
	he.set("bolum", self)
	wedding.add_child(he)
	_process(0.0)
	# Koşuşan iki çocuk (halkanın dışında)
	for ci in 2:
		var kid := Person.new({"child": true, "coat": [Color("e8c040"), Color("4a9ad8")][ci], "pants": Color("3a3a48")})
		kid.set_meta("gderi_tip", "s1977_cocuk")      # G25b: kadro modeli tipi
		kid.set_meta("no_audit", true)
		kid.set_meta("no_talk", true)
		wedding.add_child(kid)
		# Sahnenin önünde, halayın arkasında kovalamaca (oyuncunun yanından geçmez)
		var ang0 := ci * PI
		var ktw := kid.create_tween().set_loops()
		for s in 8:
			var a := ang0 + s * TAU / 8.0
			ktw.tween_property(kid, "position", Vector3(sin(a) * 4.5, 0, -5.4 + cos(a) * 1.3), 0.8)
	# Fotoğrafçı (flaşlı makine)
	var ph := Person.new({"coat": Color("6a6a70"), "pants": Color("2a2a30"), "mustache": true, "hat": "fedora"})
	_konuk(ph, 0, "s1977_erkek_b")
	ph.position = Vector3(3.6, 0, 3.8)
	ph.rotation.y = atan2(HALAY_C.x - 3.6, HALAY_C.z - 3.8)
	ph.set_meta("no_talk", true)
	wedding.add_child(ph)
	ph.set_activity("kamera")      # makineyi iki eliyle gözüne tutar (kutu yüzünün önünde havadaydı)
	var mk := Items.bureau_camera()
	EsyaModel.buro_makinesi(mk)
	ph.add_child(mk)
	mk.position = Vector3(0, 1.595, 0.255)
	mk.rotation.y = PI
	_flash_light = OmniLight3D.new()
	_flash_light.position = Vector3(0, 1.7, 0.4)
	_flash_light.light_color = Color("f0f4ff")
	_flash_light.light_energy = 0.0
	_flash_light.omni_range = 12.0
	ph.add_child(_flash_light)
	# Köşede taburesinde oturan genç Hikmet; halayın kenarında ona bakan sarı elbiseli kız
	Dugun.iskemle(wedding, Vector3(-4.2, 0, 4.4), PI * 0.75)
	var young := Person.new({"coat": Color("7fa7d6"), "pants": Color("3a3a48"), "glasses": true, "hair": Color("1a1410"), "skin": Color("e8b894")})
	young.set_meta("gderi_tip", "hikmet_genc")      # G25b: kadro modeli tipi
	young.position = Vector3(-4.2, 0.0, 4.4)
	young.rotation.y = PI * 0.75
	young.set_meta("no_unclip", true)      # taburede oturur (Unclip onu taburenin üstüne kaldırmasın)
	wedding.add_child(young)
	young.set_activity("sit")
	# 1977: gür, kulakları örten simsiyah saç ve favoriler (yaşlı Hikmet'in kel başının kırk dokuz yıl öncesi)
	var yh: Node3D = young.get("_head")
	if yh:
		Props.ball(yh, 0.235, Vector3(0, 0.07, -0.04), Color("1a1410"), Vector3(1.06, 0.82, 1.1), 10)
		Props.ball(yh, 0.12, Vector3(0.05, 0.16, 0.14), Color("1a1410"), Vector3(1.6, 0.45, 0.7), 8)
		for sx: float in [-1.0, 1.0]:
			Props.box(yh, Vector3(0.05, 0.14, 0.07), Vector3(sx * 0.2, -0.04, 0.05), Color("1a1410"))
	_girl = Person.new({"coat": Color("f0d040"), "pants": Color("f0d040"), "skirt": true, "hat": "bun", "hair": Color("5a3418"), "skin": Color("ecc0a0")})
	_konuk(_girl, 0, "s1977_kiz")
	_girl.position = Vector3(-2.4, 0, 1.9)
	_girl.set_meta("no_talk", true)
	_girl.set_meta("no_unclip", true)
	wedding.add_child(_girl)
	_girl.face_toward(young.global_position)
	return young


# ---------------------------------------------------------------- depo (8.3)

func _depot_version() -> void:
	await GameState.kurulum_perdesi_bekle(scene_file_path, "depo")
	bureau = Bureau.new()
	add_child(bureau)
	Audio.music("bureau", 0.8)
	_hikmet_hand()
	_evidence_machine()
	player.global_position = Vector3(0.0, 0.05, Bureau.DEPOT_Z0 + 2.5)
	player.face(bureau.riza.global_position + Vector3(0, 1.4, 0))
	bureau.riza.look_target = player
	_capture_mouse()
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.0)
	await _h("D13_H_DEPOT_1")
	var nihat_open: bool = GameState.flags.get("nihat_joined", false) or GameState.flags.get("nihat_rulefree", false) \
		or int(GameState.flags.get("hn_rel", 0)) >= 2
	if nihat_open:
		# "Nihat Bey açık bıraktı" yalnız Nihat gerçekten katıldıysa; öbür yollarda Rıza görmezden gelir
		await _say("SPK_RIZA", "D13_R_OPEN" if GameState.flags.get("nihat_joined", false) else "D13_R_OPEN_QUIET")
		await _h("D13_H_OPEN_THANKS")
	else:
		await _say("SPK_RIZA", "D13_R_CARD")
		_agent_card()                       # "(Kartı uzatır)": kart elde (el boş uzanıyordu)
		await _h("D13_H_CARD")
		await _say("SPK_RIZA", "D13_R_CARD_OK")
	if _evidence:
		player.face(_evidence.global_position + Vector3(0, 0.9, 0))
	await _h("D13_H_FOUND")
	await _open_window("D13_H_TUNE_DEPOT_FIXED" if _fixed_remote() else "D13_H_TUNE_DEPOT")
	await _tolga_moment()


# ---------------------------------------------------------------- 1453 (8.4)

func _h3_version() -> void:
	await GameState.kurulum_perdesi_bekle(scene_file_path, "h3_ordugah", player)      # G19: başlık kartından sonra, siyahta
	camp = CampDay.new()
	add_child(camp)
	camp.meydan_doldur()
	camp.goat.chase = null
	_place_audio("camp_day", "crowd_camp")
	if GameState.flags.get("big_bang", false) and camp.cannon:
		camp.cannon.scale = Vector3.ONE * 0.55
	hikmet_npc = Hikmet.new()
	hikmet_npc.position = CampDay.URBAN_POS + Vector3(2.0, 0, 1.4)
	hikmet_npc.look_target = player
	add_child(hikmet_npc)
	camp.urban.look_target = player
	# Döküm ocağının kubbesi Urban'ı örtmesin: oyuncu topun yanında, Urban'la arası açık
	player.global_position = CampDay.URBAN_POS + Vector3(3.6, 0.05, 0.4)
	player.face(hikmet_npc.global_position + Vector3(0, 1.4, 0))
	await GameState.kurulum_perdesi_kapat()
	player.show_remote(true)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	if _place in ["city", "galata"]:
		await _say("SPK_HIKMET", "D13_H3_00_CITY")      # surlardan Urban'ın topunun başına geçiş açıklanır (geçiş yoktu)
	elif GameState.chapter_outcomes.has(12) or str(GameState.chapter_outcomes.get(10, "")).begins_with("10Z"):
		# Otağdan (12.1-12.4) ya da mutfaktan (12.5, 10Z) gelen Tolga da topun başına çekilir: o geçiş de söylenir
		await _say("SPK_HIKMET", "D13_H3_00_CAMP")
	await _say("SPK_HIKMET", "D13_H3_01")
	await _t("D13_T3_02")
	await _say("SPK_URBAN", "D13_U3_03")
	await _say("SPK_HIKMET", "D13_H3_TUNE_FIXED" if _fixed_remote() else "D13_H3_TUNE")
	var ok := await _tune(TUNE_TIME, true)
	if not ok:
		await _say("SPK_HIKMET", "D13_H3_FAIL")
		# İkisi de 1453'te kalır ("burada biraz daha kalacağız"): İki Komşu
		GameState.flags["tolga_fate"] = "T2"
		GameState.flags["hikmet_fate"] = "H3"
		_outcome = "13.2"
		return
	# Büyük Patlama'da (10B.3) büyük top patlamıştı: küçüğü ateşlenir (sağlam top yeniden ateşleniyordu)
	if GameState.flags.get("big_bang", false):
		await _say("SPK_URBAN", "D13_U3_SMALL")
	await _say("SPK_URBAN", "D13_U3_FIRE")
	# Topa dön: ateşlemeyi ve pencerenin açılışını gör
	player.face(camp.cannon.global_position + Vector3(0, 1.5, 0))
	# Çakmağı varsa fitili Tolga yakar (eşya kullanımı: ateş yakılacak yer)
	if "lighter" in GameState.bag:
		player.hold_now("lighter")
		await _wait(0.4)
		player.cakmak_yak(1.6)
		player.hand_gesture("reach")
		Audio.sfx("fuse_burn", -8.0, 1.4)
		Vfx.sparks(self, camp.cannon.global_position + Vector3(0, 1.1, 0), 0.6)      # fitil tutuşur (yalnız ses vardı)
		await _wait(0.6)
	await _hold_qte("UI_CH13_FIRE", "interact", 1.5, true, "UI_CH13_FIRE_BAR")
	camp.fire_cannon(GameState.autotest)
	player.shake(1.2)
	camp.urban.emote("cheer")
	await _wait(0.9)
	camp.open_window_at_crack()
	player.face(camp.cannon.global_position + Vector3(0, 2.6, 0))
	Audio.sfx("machine_spin", -6.0)
	await _say("SPK_HIKMET", "D13_H3_OPEN")
	# ⏱ Birlikte mi, Hikmet kalsın mı?
	await _say("SPK_URBAN", "D13_U3_ASK")
	var pick := 1 if GameState.autotest_variant == "stay" else 0
	var c := await hud.choose(["UI_CH13_TOGETHER", "UI_CH13_HE_STAYS"], 8.0, pick)
	if c == 1:
		await _t("D13_T3_STAY")
		await _say("SPK_HIKMET", "D13_H3_STAY")
	else:
		await _t("D13_T3_TOGETHER")
		await _say("SPK_HIKMET", "D13_H3_TOGETHER")
	player.select_item(0)
	var pressed := await _red_button()
	if not pressed:
		await _t("D13_T_MISSED")
		await _say("SPK_HIKMET", "D13_H3_MISSED")
		GameState.flags["tolga_fate"] = "T2"
		GameState.flags["hikmet_fate"] = "H3"
		_outcome = "13.2"
		return
	if c == 1:
		await hud.fade_to(1.0, 0.8, Color.WHITE)
		await hud.card([[tr("UI_CH13_STAY_CARD"), 30, Color("2a2a30")], [tr("UI_CH13_STAY_SUB"), 20, Color(0.2, 0.2, 0.25, 0.8)]], 2.6)
		hud.clear_card()
		await _return_alone()
		GameState.flags["hikmet_fate"] = "H3"
		GameState.flags["tolga_fate"] = "T1"
		_outcome = "13.5"
	else:
		await _return_together()
		_outcome = "13.4"


func _return_together() -> void:
	await hud.fade_to(1.0, 0.6, Color.WHITE)
	_clear_levels()
	_load_garage(1.0)
	player.global_position = _off_ring() + Vector3(0.4, 0, 0)
	player.face(Garage.SPAWN_POS + Vector3(0, 1.4, 0))
	hikmet_npc = Hikmet.new()
	hikmet_npc.position = _off_ring() + Vector3(-0.9, -0.05, 0.9)      # yanında, kadrajda (platformda arkada kalıyordu)
	hikmet_npc.look_target = player
	add_child(hikmet_npc)
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	var tw := create_tween()
	tw.tween_property(garage, "spin", 0.0, 2.0)
	await _say("SPK_HIKMET", "D13_H_TOG_1")
	if version == "depot":
		await _say("SPK_HIKMET", "D13_H_BACK_DEPOT")
	await _t("D13_T_TOG_2")
	await _say("SPK_HIKMET", "D13_H_TOG_3")
	GameState.flags["hikmet_fate"] = "H1"
	GameState.flags["tolga_fate"] = "T1"


## 13.5: Hikmet 1453'te kaldı; Tolga boş garaja tek başına iner (soğumuş çay, açık radyo, cızırtı).
func _return_alone() -> void:
	await hud.fade_to(1.0, 0.6, Color.WHITE)
	_clear_levels()
	_load_garage(1.0)
	player.global_position = _off_ring()
	player.face(Garage.SPAWN_POS + Vector3(0, 1.4, 0))
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	var tw := create_tween()
	tw.tween_property(garage, "spin", 0.0, 2.0)
	Audio.sfx("radio_static", -18.0, 0.9)        # açık kalmış radyo cızırdar
	await _t("D13_T_ALONE_1")
	if "thermos" in GameState.bag:
		player.show_prop("tea", 2.2)                # "çay soğumuş": termostan sıcağını koyar, bir yudum
	await _t("D13_T_ALONE_2")


# ---------------------------------------------------------------- W4

func _w4_version() -> void:
	_load_garage(0.0)
	_hikmet_hand()
	player.global_position = Garage.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await _h("D13_W4_1")
	var tw := create_tween()
	tw.tween_property(garage, "spin", 4.0, 2.0)
	garage.machine_light.light_energy = 2.5
	garage.panel_screen.text = "1453"
	await _h("D13_W4_2")
	player.shake(0.6)
	await hud.fade_to(1.0, 0.5, Color.WHITE)
	var t := Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})
	t.position = _off_ring() - Vector3(0, 0.05, 0)       # halkanın önünde (halkanın içinde, tüp göğsünden geçiyordu)
	t.look_target = player
	add_child(t)
	await hud.fade_to(0.0, 0.8, Color.WHITE)
	var tw2 := create_tween()
	tw2.tween_property(garage, "spin", 0.0, 2.0)
	t.talking = true
	await _t("D13_W4_3")
	t.talking = false
	await _h("D13_W4_4")
	await _t("D13_W4_5")
	GameState.flags["tolga_fate"] = "T1"
	_outcome = "13.1"


func _meclis_version() -> void:
	# Fatih ile Hikmet makineyi birlikte tamir etti: ikisi birlikte döner
	await hud.fade_to(1.0, 0.1)
	await _return_together()
	await _say("SPK_HIKMET", "D13_MECLIS_1")
	await _t("D13_MECLIS_2")
	_outcome = "13.4"


# ================================================================ mini oyunlar

## Zaman frekansı (Bölüm 5'teki telsiz kadranı): A/D ile çevir, E'yi basılı tutup kilitle.
func _tune(seconds: float, auto_ok: bool) -> bool:
	var tuner := RadioTuner.new()
	tuner.label_text = tr("UI_CH13_TUNER")
	tuner.hint_text = GameState.tr_pad("UI_TUNER_HINT")      # kolda "sol çubuk / X" (klavye yazısı kalıyordu)
	tuner.target = [92.6, 104.5, 99.8][randi() % 3]
	hud.add_child(tuner)
	var vp := get_viewport().get_visible_rect().size
	tuner.position = Vector2((vp.x - tuner.size.x) / 2.0, vp.y * 0.1)
	var left := seconds
	var ok := false
	# Fatih'in tamir ettiği kumanda (12.4) frekansı kendisi bulur: 1453 ve depo sürümlerinde de pencere kendiliğinden
	# açılır (12.4 kartı bunu söylüyor; yalnız garaj sürümü okuyordu)
	var fixed := _fixed_remote()
	if fixed:
		tuner.freq = tuner.target
	var prev_music := Audio.current_music()
	Audio.music("countdown", 0.5)
	while left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue                     # duraklatmada frekans sayacı akmaz
		var dt := get_process_delta_time()
		left -= dt
		tuner.time_left = clampf(left / seconds, 0.0, 1.0)
		var dir := 0.0 if fixed else Input.get_axis("move_left", "move_right")
		if fixed:
			tuner.freq = tuner.target
		if GameState.autotest:
			dir = 0.0
			if auto_ok:
				tuner.freq = tuner.target
		tuner.freq = clampf(tuner.freq + dir * 4.0 * dt, 88.0, 108.0)
		var holding := fixed or Input.is_action_pressed("interact") or (GameState.autotest and auto_ok)
		if holding and tuner.strength() > 0.8:
			tuner.lock = minf(1.0, tuner.lock + dt * 1.2)
		else:
			tuner.lock = maxf(0.0, tuner.lock - dt * 0.6)
		if tuner.lock >= 1.0:
			ok = true
			break
	tuner.queue_free()
	Audio.music(prev_music, 1.0)
	return ok


## Basılı tutma: kol çekmek, topu ateşlemek.
func _hold_qte(label_key: String, action: String, seconds: float, auto_ok: bool, bar_key := "") -> void:
	hud.set_qte(tr(label_key))
	var hold := 0.0
	while hold < seconds:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		if Input.is_action_pressed(action) or (GameState.autotest and auto_ok):
			hold += dt
		else:
			hold = maxf(0.0, hold - dt)
		hud.set_red_progress(hold / seconds, tr(bar_key) if bar_key != "" else "")      # çubuk "KIRMIZI DÜĞME" demesin
	hud.set_red_progress(0.0)
	hud.set_qte("")


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	hud.set_objective("")
	# Gizli Bölüm 16: mutfakta pencere kaçtı ama Sinerji her şeyi gördü (Bizans yolu, 4b'de Tolga'ya takılan tavuk)
	if _outcome == "13.2" and _gidak:
		GameState.set_outcome(13, _outcome)
		await hud.fade_to(1.0, 0.6)
		await hud.card([[tr("UI_CH13_GIDAK"), 30, Color("f2e6c9")], [tr("UI_CH13_GIDAK_SUB"), 18, Color(1, 1, 1, 0.75)]], 2.6)
		hud.clear_card()
		if GameState.autotest:
			print("AUTOTEST chapter=13 -> 16 outcome=%s" % _outcome)
			GameState.autotest_variant = ""
		GameState.change_scene("res://scenes/chapter16.tscn")
		return
	GameState.set_outcome(13, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant in ["next", "wrong_next"]:
		print("AUTOTEST chapter=13 -> 14 outcome=%s" % _outcome)
		# T3 zinciri Bölüm 14'ten de sürer (14 → 15)
		GameState.autotest_variant = "next" if GameState.autotest_variant == "wrong_next" else ""
		get_tree().change_scene_to_file("res://scenes/chapter14.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter14.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW13_TITLE")
	c.nodes = [
		{"id": "garage", "key": "FLOW13_GARAGE", "pos": Vector2(0.14, 0.15)},
		{"id": "depot", "key": "FLOW13_DEPOT", "pos": Vector2(0.38, 0.15)},
		{"id": "1453", "key": "FLOW13_1453", "pos": Vector2(0.62, 0.15)},
		{"id": "w4", "key": "FLOW13_W4", "pos": Vector2(0.86, 0.15)},
		{"id": "window", "key": "FLOW13_WINDOW", "pos": Vector2(0.38, 0.36)},
		{"id": "13.1", "key": "FLOW_13_1", "pos": Vector2(0.12, 0.6), "outcome": true},
		{"id": "13.2", "key": "FLOW_13_2", "pos": Vector2(0.32, 0.72), "outcome": true},
		{"id": "13.3", "key": "FLOW_13_3", "pos": Vector2(0.52, 0.6), "outcome": true},
		{"id": "13.4", "key": "FLOW_13_4", "pos": Vector2(0.72, 0.72), "outcome": true},
		{"id": "13.5", "key": "FLOW_13_5", "pos": Vector2(0.9, 0.6), "outcome": true},
	]
	c.edges = [["garage", "window"], ["depot", "window"], ["window", "13.1"], ["window", "13.2"], ["window", "13.3"],
		["1453", "13.4"], ["1453", "13.5"], ["1453", "13.2"], ["w4", "13.1"], ["w4", "13.4"]]
	c.taken[{"meclis": "w4"}.get(version, version)] = true
	if version in ["garage", "depot"]:
		c.taken["window"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH13_STATS") % [GameState.telsiz_bag, _window],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW13_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ yardımcılar

func _clear_levels() -> void:
	for n in [garage, bureau, hall, camp, hikmet_npc, wedding, city, galata]:
		if n and is_instance_valid(n):
			n.visible = false       # silinene kadarki son karede yeni seviyeyle iç içe görünmesin
			n.queue_free()
	garage = null
	bureau = null
	hall = null
	camp = null
	city = null
	galata = null
	hikmet_npc = null
	wedding = null


func _switch_hand(style: String) -> void:
	player.hand_style = style
	player.hand.queue_free()
	player.scanner_screen = null
	player._hand_shown = false
	player._build_hand()
	player.show_remote(true)


## Geri çağrının yakaladığı yerin müziği ve ortam sesi (garajın floresanı ve garaj parçası çalıyordu).
## Hikmet'in birinci şahıs eli (pijama kolu): garajda, depoda ve W4'te el hiç açılmıyordu; kumanda Tolga'da, el boş.
func _hikmet_hand() -> void:
	player.show_remote(true)
	player.set_holding_remote(false)


## Büro deposunda el konulmuş makine: rafta, üç etiketli (yalnız koridor görünüyordu, "İşte orada, makinem" boşa
## söyleniyordu). Oyuncu ona bakar.
var _evidence: Node3D


## Hikmet'in sahte Büro kartı: "AJAN H." (elde birkaç saniye görünür, sonra cebe).
func _agent_card() -> void:
	var c := Node3D.new()
	Props.box(c, Vector3(0.09, 0.055, 0.003), Vector3.ZERO, Color("f7f3ea"))
	Props.box(c, Vector3(0.09, 0.01, 0.0035), Vector3(0, 0.021, 0.0005), Color("2a4a8a"))
	EsyaModel.k38_el(c, "kart_buro")
	Props.label(c, "AJAN H.", Vector3(0, 0.003, 0.002), 32, Color("2a2a30"), Vector3.ZERO, 0.07)
	Props.label(c, "Yönetmelik 7/c", Vector3(0, -0.013, 0.002), 32, Color("5a5a64"), Vector3.ZERO, 0.06)
	Props.strip_outlines(c)
	player.hold_model(c)
	c.position = Vector3(0.03, -0.05, -0.24)
	c.rotation_degrees = Vector3(0, -6, 2)
	Audio.sfx("cloth", -14.0, 1.4)
	# Rıza uzanıp kartı tutar, uzun uzun bakar ("(Uzun uzun bakar)"; kart yalnız Tolga'nın elinde duruyordu)
	if bureau and is_instance_valid(bureau.riza):
		bureau.riza.look_target = c
		get_tree().create_timer(0.4, false).timeout.connect(func():
			if is_instance_valid(c) and is_instance_valid(bureau.riza):
				Stage.reach(bureau.riza, c.global_position, 1.4))
	get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else 2.8, false).timeout.connect(func():
		if bureau and is_instance_valid(bureau.riza):
			bureau.riza.look_target = player
		if is_instance_valid(c):
			c.queue_free())


func _evidence_machine() -> void:
	var m := Node3D.new()
	m.position = Vector3(Bureau.COR_W / 2 - 0.65, 0, Bureau.DEPOT_Z0 + 0.75)      # koridorda, 1492 kapısının önünde (depo duvarının arkasında kalıyordu)
	bureau.add_child(m)
	Props.solid(m, Vector3(0.9, 0.7, 0.6), Vector3(0, 0.35, 0), Color("6a5a40"))           # raf
	Props.box(m, Vector3(0.7, 0.35, 0.45), Vector3(0, 0.88, 0), Color("7d8794"))           # makinenin gövdesi
	Props.cyl(m, 0.28, 0.05, Vector3(0, 1.2, 0), Color("e0b020"), Vector3(90, 0, 0), 14)   # sarı halka
	Props.box(m, Vector3(0.72, 0.06, 0.05), Vector3(0, 0.95, 0.24), Color("c98a3a"), Vector3(0, 0, 6))   # koli bandı
	for k in 3:
		Props.box(m, Vector3(0.16, 0.1, 0.004), Vector3(-0.22 + k * 0.22, 0.82, 0.229), Color("f4f1ea"))
		Props.label(m, "1453-T", Vector3(-0.22 + k * 0.22, 0.82, 0.232), 24, Color("a8182a"), Vector3.ZERO, 0.1)
	Props.strip_outlines(m)
	_evidence = m


## Dönüşte platformun önü: dönen sarı halka kameranın önünden geçip ekranı kesmesin (halkanın içindeydi).
func _off_ring() -> Vector3:
	return Garage.PLATFORM_POS.lerp(Garage.SPAWN_POS, 0.4) + Vector3(0, 0.05, 0)


func _fixed_remote() -> bool:
	return GameState.chapter_outcomes.get(12, "") == "12.4"


func _place_audio(music: String, amb: String) -> void:
	Audio.music(music, 0.8)
	Audio.ambience(amb)


func _h(key: String) -> void:
	await hud.say("SPK_HIKMET", key)


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	# Konuşan kadrajda değilse ona dön (1453'te Urban ve Hikmet konuşurken top namlusuna bakılıyordu)
	var who: Node3D = hikmet_npc if speaker == "SPK_HIKMET" else (camp.urban if speaker == "SPK_URBAN" and camp else null)
	if who and is_instance_valid(who) and who.is_inside_tree():
		var p := who.global_position + Vector3(0, 1.45, 0)
		if not player.camera.is_position_in_frustum(p):
			player.face(p)
	if speaker == "SPK_HIKMET" and hikmet_npc:
		hikmet_npc.talking = true
	await hud.say(speaker, key)
	if hikmet_npc and is_instance_valid(hikmet_npc):
		hikmet_npc.talking = false


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var expected: String = {"": "13.1", "miss": "13.2", "wrong": "13.3", "depot": "13.1", "together": "13.4",
		"stay": "13.5", "w4": "13.1", "meclis": "13.4", "kitchen": "13.1", "city": "13.2", "next": "13.1", "galata": "13.1"}[GameState.autotest_variant]
	var ok := _outcome == expected
	if GameState.chapter_outcomes.get(13, "") != _outcome:
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=13 variant=%s version=%s outcome=%s window=%.1f tolga=%s hikmet=%s" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, version, _outcome, _window,
		GameState.flags.get("tolga_fate", ""), GameState.flags.get("hikmet_fate", "")])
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
	_load_garage(3.0)
	garage.machine_light.light_energy = 2.5
	garage.panel_screen.text = "1453"
	player.global_position = Garage.SPAWN_POS + Vector3(0.6, 0.05, 0)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	await get_tree().create_timer(0.8, false).timeout
	hud.bark("SPK_HIKMET", "D13_H_OPEN", 30.0)
	hud.set_qte(tr("UI_CH13_LEVER"))
	hud.set_red_progress(0.7)
	await _shot("c13_01_pencere.png")
	hud.set_qte("")
	hud.set_red_progress(0.0)
	_clear_levels()
	GameState.kurulum_perdesi_ac(scene_file_path, "otag_cekim", false)      # G19: çekim yolu, yalnız nabız
	hall = OtagHall.new()
	add_child(hall)
	GameState.kurulum_perdesi_kapat()
	_switch_hand("tolga")
	hud.set_fez(true)
	player.global_position = OtagHall.TOLGA_SPOT + Vector3(0, 0.05, 0)
	player.face(hall.fatih.global_position + Vector3(0, 1.6, 0))
	await get_tree().create_timer(0.6, false).timeout
	hud.bark("SPK_HIKMET", "D13_H_PRESS", 30.0)
	hud.set_qte(GameState.tr_pad("UI_CH13_PRESS"))          # kolda kırmızı düğme B
	hud.set_chase(tr("UI_CH13_WINDOW") % 5, 0.45)
	hud.set_red_progress(0.6)
	player.press_red(0.6)
	await _shot("c13_02_dugme.png")
	get_tree().quit()


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout      # duraklatmada akmaz
