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

const YururSoz := preload("res://scripts/level/yurur_soz.gd")
const MekanModel := preload("res://scripts/level/mekan_model.gd")
const PencereIsik := preload("res://scripts/level/pencere_isik.gd")
const Delil := preload("res://scripts/level/delil_rafi.gd")
const Yagmurluk := preload("res://scripts/level/yagmurluk.gd")
const Sepet := preload("res://scripts/level/hirdavat_sepet.gd")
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
	if version == "depot":
		Delil.garaja(garage)      # "Üç etiket hâlâ üstünde": garajda etiketsizdi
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
	await _is_yap(garage.panel_node, Vector3(0.9, 1.3, 0.9), Vector3(0, 1.1, 0), "UI_OBJ13_PANEL", "UI_PROMPT13_PANEL",
		[["SPK_HIKMET", "D13_H_01"], ["SPK_HIKMET", "D13_H_TUNE"], ["SPK_HIKMET", "D13_H_02"]], null, true, true)      # amacı anlatan söz önce: çabuk davranan da duysun
	_don(garage.panel_node.global_position + Vector3(0, 1.2, 0), 0.3)
	await _open_window()
	await _tolga_moment()


## Oyuncunun kendi yaptığı iş: yer işaretlenir, sözler yürürken akar (açılışlar 25-50 sn donuk dinleniyordu), E ile yapılır; sözler
## bitince sıradaki adıma geçilir. Ulaşılamazsa 90 sn sonra kendiliğinden sürer. erken: iş sözler sürerken de yapılabilir.
## hemen: E'ye basılınca iş o an başlar, kalan sözler işin üstünde akar (basıştan sonra 15-25 sn hiçbir şey olmuyordu).
func _is_yap(yer: Node3D, boy: Vector3, orta: Vector3, hedef: String, istem: String, satirlar: Array, yaninda: Node3D = null, erken := true, hemen := false) -> void:
	if GameState.autotest:
		await YururSoz.oyna(hud, player, satirlar, yaninda)
		player.frozen = true
		return
	var govde := Props.interactable(yer, "c13:is", boy, orta)
	var kapali := YururSoz.yalniz_bu(govde)
	var yapti := [false]
	var soyledi := [false]      # sözler arasında zincir bir kare boş görünür: bitiş ondan okunmaz
	var odak := func(id: String) -> void:
		var hazir: bool = id == "c13:is" and not yapti[0] and (erken or soyledi[0])
		hud.konusurken_is = hazir      # E işindir, sözü geçmez
		hud.set_prompt(tr(istem) if hazir else "")
	var bas := func(id: String) -> void:
		if id == "c13:is" and not yapti[0] and (erken or soyledi[0]):
			yapti[0] = true
			player.hand_gesture("reach")
			Audio.sfx("ui_select", -12.0, 0.8)
			hud.konusurken_is = false
			hud.set_prompt("")
			hud.set_objective("")
	player.focus_changed.connect(odak)
	player.interacted.connect(bas)
	# İş sözden sonra yapılacaksa hedef önce "yanına git" der (E çalışmadan "kaldır" yazıyordu)
	hud.set_objective(tr(hedef if erken else hedef + "0"), yer, orta.y)
	player.frozen = false
	var soyle := func() -> void:
		if hemen:
			soyledi[0] = true
			var o := {"bekle": func() -> bool: return _soz_dur}
			if yaninda != null:
				o.merge({"konusan": yaninda, "menzil": 8.0})
			hud.soz_akisi(satirlar, o)
			return
		await YururSoz.oyna(hud, player, satirlar, yaninda)
		soyledi[0] = true
		if not erken:
			hud.set_objective(tr(hedef), yer, orta.y)
		odak.call(player.focus_id)
	soyle.call()
	var t := 0.0
	while not yapti[0] and t < 90.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	while not soyledi[0]:
		await get_tree().process_frame
	hud.konusurken_is = false
	player.focus_changed.disconnect(odak)
	player.interacted.disconnect(bas)
	govde.queue_free()
	YururSoz.ac(kapali)
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	player.velocity = Vector3.ZERO


## Açık cümle sonuna dek duyulur, sıradakiler düşer (iş erken bitince cümle ortasından kesiliyordu)
var _soz_dur := false

func _cumle_bitsin() -> void:
	_soz_dur = true
	while is_inside_tree() and hud.line_open:
		await get_tree().process_frame
	hud.zincir_birak()
	_soz_dur = false


## Yanında gezilerek dinlenen sözler; ardından oyuncu yeniden durur
func _gezerek(satirlar: Array, yaninda: Node3D = null) -> void:
	await YururSoz.oyna(hud, player, satirlar, yaninda)
	player.frozen = true
	player.velocity = Vector3.ZERO


## Frekans + kol: pencere açılır. 8.2'de (parça eksik) frekans daha zor; kaçarsa yanlış yıl.
## Kadran hemen açılır; sözün kalanı ayar yapılırken akar, ayar bitince susar.
func _open_window() -> void:
	hud.konusurken_is = true
	var parts_missing: bool = GameState.chapter_outcomes.get(8, "") == "8.2"
	var ok := await _tune(TUNE_TIME * (0.6 if parts_missing else 1.0), not GameState.autotest_variant in ["wrong", "wrong_next"])
	hud.konusurken_is = false
	if _fixed_remote():
		await hud.soz_bitsin()      # kadran kendiliğinden, bir saniyede kilitlenir: "Fatih'in tamiri" sözü yutulmasın
	else:
		await _cumle_bitsin()
	if garage:
		garage.panel_screen.text = "1453" if ok else "1977"
	elif _ev_ekran and is_instance_valid(_ev_ekran):
		_ev_ekran.text = "1453" if ok else "1977"
	_wrong_year = _wrong_year or not ok
	# Önce "Şimdi kol", sonra kol: "Kolu çekiyorum. Ellerim titremesin." derken kol elinin altında titreyerek iner (söz
	# kolun gerisinde kalıyordu: pencere açıkken hâlâ "kolu çekiyorum" diyordu)
	await _h("D13_H_TUNED" if ok else "D13_H_WRONG")
	var kol: Node3D = garage.lever if garage else _ev_kol
	if kol:
		_don(kol.global_position + Vector3(0, 0.25, 0), 0.35)
	if GameState.autotest:
		await _h("D13_H_LEVER")
	else:
		hud.konusurken_is = true
		hud.soz_akisi([["SPK_HIKMET", "D13_H_LEVER"]])
	player.hand_gesture("reach")
	var indir := func(k: float) -> void:
		if is_instance_valid(kol):
			kol.rotation.z = deg_to_rad(-62.0 * smoothstep(0.0, 1.0, k) + (1.6 * sin(Time.get_ticks_msec() * 0.043) if k > 0.02 and k < 0.98 else 0.0))
	await _hold_qte("UI_CH13_LEVER", "interact", 3.4, true, "UI_CH13_LEVER_BAR", indir)
	hud.konusurken_is = false
	await hud.soz_bitsin()
	if garage:
		_don(Garage.PLATFORM_POS + Vector3(0, 1.3, 0), 0.6)
	elif is_instance_valid(_evidence):
		_don(_evidence.global_position + Vector3(0, 1.3 * Delil.OLCEK, 0), 0.6)
	Audio.sfx("kick_metal", -10.0, 0.7)          # kol yerine oturur (kol, makine ve pencere sessizdi)
	if garage:
		var tw := create_tween()
		tw.tween_property(garage, "spin", 5.0, 1.5)
		garage.machine_light.light_energy = 2.5
		if garage.lever:
			create_tween().tween_property(garage.lever, "rotation:z", deg_to_rad(-70.0), _d(0.35)).set_trans(Tween.TRANS_BACK)
		# Pencere gerçekten açılır: halkanın içinde parıltı (yalnız makine hızlanıyordu)
		create_tween().tween_property(garage, "portal", 1.0, _d(1.2))
	elif is_instance_valid(_evidence):      # depodaki makine: kol iner, halkalar hızlanır, ışık içlerinde açılır (hiç kıpırdamıyordu)
		create_tween().tween_property(self, "_ev_hiz", 6.0, 1.5)
		if _ev_kol:
			create_tween().tween_property(_ev_kol, "rotation:z", deg_to_rad(-70.0), _d(0.35)).set_trans(Tween.TRANS_BACK)
		if _ev_isik:
			_ev_isik.ac(_d(1.2))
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
		if GameState.flags.get("big_bang", false):      # 10B.3: dev top patlamıştı (sapasağlam duruyordu)
			preload("res://scripts/level/patlama_yeri.gd").kur(camp, camp)
		player.global_position = CampDay.URBAN_POS + Vector3(3.6, 0.05, 0.4)
		player.face(camp.urban.global_position + Vector3(0, 1.4, 0))
	elif place == "city":
		kitchen = false
		city = ByzCity.new()
		add_child(city)
		var gec: bool = GameState.flags.get("late_window", false)      # 12B: "Senin orada güneş batarken açılacak" (gündüz güneşiydi)
		if gec:
			city.make_sunset()
		_place_audio("byzantium_evening" if gec else "byzantium", "amb_city_day")
		player.global_position = ByzCity.START + Vector3(0, 0.05, -4.0)
		# Niko yanı başında (35 m öteden "gözüm üstünde" diyordu)
		var ny := player.global_position + Vector3(0.75, -0.05, -2.6)
		city.niko.discount_move(ny - city.niko.global_position)
		city.niko.global_position = ny
		city.niko.face_toward(player.global_position)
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
	_pencere_kur()
	await hud.fade_to(0.0, 0.4, Color.WHITE)
	# 10G.1: Tolga Venedik gemisiyle yola çıkmıştı. Galata limanı zincirin içinde: gemi zincire kadar gidip döndü
	# (Galata'da belirmesin)
	if place == "galata" and str(GameState.chapter_outcomes.get(10, "")) == "10G.1":
		await _t("D13_T_GALATA_SHIP")
	# "(Telsiz) EVLÂT! BAS!": telsizden gelir (bark yolunda bip ve cızırtı çalmıyordu)
	Audio.sfx("radio_static", -16.0, 1.2)
	player.radio_listen(3.0)
	if GameState.telsiz_bag > 0:      # bağ koptuysa yalnız cızırtı (Hikmet bağırıyor, ardından Tolga "ses yok" diyordu)
		Audio.sfx("radio_beep", -8.0)
		hud.bark("SPK_HIKMET", "D13_H_PRESS", 3.0)
	var pressed := await _red_button()
	if not pressed and is_instance_valid(_pencere):
		if _gidak:      # 16'da daha 90 sn açık: sönmez, kısılıp titrer (önce kapanıyor, sonra "kapanmak üzere" yazıyordu)
			create_tween().tween_property(_pencere, "guc", 0.5, _d(0.8))
		else:
			_pencere.kapan(_d(0.6))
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
		# Geri sayım: çok süre mavi, az süre turuncu, son saniyeler kırmızı (kovalama çubuğunun rengi tersini söylüyordu)
		hud._chase_bar.color = Color("7cc8ff") if left / _window > 0.5 else (Color("ffb13b") if left / _window > 0.25 else Color("ff5a4a"))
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
			_lamba(1.0 + 6.0 * float(fmod(left, 0.5) < 0.25))      # basılmayı bekler: yanıp söner ("Kırmızı düğme yanıp söndü")
		hud.set_red_progress(hold / HOLD_RED)
		if hold >= HOLD_RED:
			break
	hud.set_qte("")
	hud.set_chase("", 0.0)
	hud.set_red_progress(0.0)
	player.press_red(0.0)
	if hold < HOLD_RED and not _gidak:
		_lamba(0.0)                      # "Işık söndü"
	if hold >= HOLD_RED or not _gidak:
		Audio.sfx("radio_beep" if hold >= HOLD_RED else "machine_jump", -6.0 if hold >= HOLD_RED else -10.0)   # kilit ya da pencere kapanır
	return hold >= HOLD_RED


## Kumandanın kırmızı lambasının parlaklığı
func _lamba(v: float) -> void:
	var m = player.get("_kirmizi_mat")
	if m is StandardMaterial3D:
		(m as StandardMaterial3D).emission_energy_multiplier = v


## Pencere Tolga'nın önünde de görünür: ışık girdabı (kart "pencere açıldı" diyor, ortada hiçbir şey yoktu)
var _pencere: Node3D


func _pencere_kur() -> void:
	_pencere = PencereIsik.new()
	_pencere.boy = 2.1
	add_child(_pencere)
	var ileri := -player.global_transform.basis.z
	ileri = Vector3(ileri.x, 0, ileri.z).normalized().rotated(Vector3.UP, deg_to_rad(32.0))
	_pencere.global_position = player.global_position + ileri * 3.0 + Vector3(0, 1.35, 0)
	var on := player.global_position - _pencere.global_position
	_pencere.rotation.y = atan2(on.x, on.z)
	_pencere.ac(_d(1.0))


## Kaçmayan kırmızı düğme (12.4, 12.6): pencereyi Fatih'in tamiri kendisi açık tutar, süre yok, düğmeye yine Tolga basar
## (bu iki yolda bölüm baştan sona seyirdi).
func _sakin_dugme() -> void:
	hud.set_qte(GameState.tr_pad("UI_CH13_PRESS"))
	var hold := 0.0
	var t := 0.0
	while hold < HOLD_RED:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		if Input.is_action_pressed("red_button") or GameState.autotest:
			hold += dt
			player.press_red(hold / HOLD_RED)
		else:
			hold = maxf(0.0, hold - dt * 2.0)
			player.press_red(0.0)
			_lamba(1.0 + 6.0 * float(fmod(t, 0.5) < 0.25))
		hud.set_red_progress(hold / HOLD_RED)
	hud.set_qte("")
	hud.set_red_progress(0.0)
	player.press_red(0.0)
	Audio.sfx("radio_beep", -6.0)


## Bakışı yumuşak çevirir
func _don(p: Vector3, sure := 0.5) -> void:
	if GameState.autotest and not GameState.pace:
		player.face(p)
		return
	var to := p - player.global_position
	var yaw := atan2(-to.x, -to.z)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(yaw - player.rotation.y, -PI, PI), sure)
	tw.tween_property(player.camera, "rotation:x", atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), sure)
	await tw.finished


## "Makineyi de raftan geri getirdim. Üç etiket hâlâ üstünde." derken ikisi de makineye bakar (oyuncu kepenge bakıyordu)
func _etiket_sozu() -> Array:
	return [func() -> void:
			if is_instance_valid(garage):
				var n := garage.panel_node
				hikmet_npc.look_target = n
				_don(n.global_position + Vector3(-0.45, 0.95, 0.0), 0.7),
		["SPK_HIKMET", "D13_H_BACK_DEPOT"],
		func() -> void:
			if is_instance_valid(hikmet_npc):
				hikmet_npc.look_target = player
				_don(hikmet_npc.global_position + Vector3(0, 1.4, 0), 0.6)]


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
	var soz: Array = [["SPK_HIKMET", "D13_H_BACK_1" if GameState.flags.get("has_kaftan", false) else "D13_H_BACK_1_NOKAFTAN"]]
	if version == "depot":
		soz.append_array(_etiket_sozu())       # makine Büro deposundaydı: garajda dönüyor olması açıklansın
	soz.append_array([["SPK_TOLGA", "D13_T_BACK_2"], ["SPK_HIKMET", "D13_H_BACK_3"], ["SPK_TOLGA", "D13_T_BACK_4"]])
	await _gezerek(soz, hikmet_npc)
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
	# Düğünde gezerken konuşulur, genç Hikmet'i oyuncu kaldırır (35 sn donuk dinleniyordu)
	await _is_yap(young, Vector3(1.1, 1.7, 1.1), Vector3(0, 0.85, 0), "UI_OBJ13_DUGUN", "UI_PROMPT13_KALK", [
		["SPK_TOLGA", "D13_T_1977_1"],
		func() -> void:
			young.look_target = player
			young.talking = true,
		["SPK_HIKMET", "D13_H_1977_2"],
		func() -> void: young.talking = false,
		["SPK_TOLGA", "D13_T_1977_3"],
		# Genç Hikmet sarı elbiseli kıza bakar: o da ona bakıyor (1977'de de bakmıştı)
		func() -> void:
			young.look_target = _girl
			_girl.look_target = young
			young.talking = true,
		["SPK_HIKMET", "D13_H_1977_4"],
		func() -> void: young.talking = false,
		["SPK_TOLGA", "D13_T_1977_5"]], young, false)
	# Kalkar. Davul susar, klarnet o şarkıyı çalmaya başlar; halay yavaşlar
	young.set_activity("")
	young.position.y = 0.0
	young.emote("nod")
	Audio.music("wedding_1977", 2.5)
	_halay_speed = 0.07
	for d in _halay:
		d.rig.halay_bpm = 88.0
	await _don(_girl.global_position + Vector3(0, 1.3, 0), 0.7)
	_izle = young      # kıza yürüyüşünü, mendili alışını, halaya girişini oyuncu görür (kamera boş tabureye bakıyordu)
	var meet := _girl.global_position + (young.global_position - _girl.global_position).normalized() * 0.8
	meet.y = 0.0
	await _alkisla(young, meet)
	young.face_toward(_girl.global_position)
	_girl.emote("laugh")
	await _wait(1.0)
	# Halaybaşı mendili ona uzatır: bu gece başı Hikmet çeker
	var lead: Person = _halay[0]
	_izle = lead
	lead.set_activity("halay")
	lead.emote("wave")
	await _wait(0.6)
	_izle = young
	await _mendil_al(young, lead)
	# İkisi halayın başına girer; Hikmet mendili sallar
	_halay.push_front(_girl)
	_halay.push_front(young)
	_halay_ang += 2.0 * HALAY_GAP      # eskiler yerinde kalır, yeni ikili başa geçer (sekiz dansçı 2 m geriye ışınlanıyordu)
	young.look_target = null
	_girl.look_target = null
	_izle = young
	for d in [young, _girl]:
		d.set_meta("no_yield", true)
	for d in [young, _girl]:
		d.rig.halay_bpm = 88.0
	_halay_join = 0.0
	var bek := 0.0
	while _halay_join < 2.0 and bek < 9.0:      # ikisi de yerine yürüyüp dansa girene dek
		await get_tree().process_frame
		if not get_tree().paused:
			bek += get_process_delta_time()
	await _wait(1.2)
	young.emote("cheer")
	_izle = null
	player.face(young.global_position + Vector3(0, 1.3, 0))
	young.talking = true
	await _say("SPK_HIKMET", "D13_H_1977_6")
	young.talking = false
	await _t("D13_T_1977_7")
	await _hold_qte("UI_CH13_HALAY", "interact", 0.7, true, "UI_CH13_HALAY_BAR")      # halaya oyuncu girer; kaçması yok
	# Tolga da halaya girer: kuyruğa, serçe parmağı son dansçının elinde; kamera halayla döner
	await hud.fade_to(1.0, 0.5, Color.WHITE)
	player.gravity_on = false
	player.show_remote(false)      # elleri halayda: kumanda cepte
	_fotografci_yeri()
	_tolga_in_halay = true
	_tolga_t = 0.0
	_halay_bak = null
	await hud.fade_to(0.0, 0.8, Color.WHITE)
	await _wait(0.7)
	_halay_bak = young
	await _ayak_vur()
	# Düğün fotoğrafçısı: önce ona dönülür, flaş kadrajda patlar (boş avluya bakılırken patlıyordu)
	_halay_bak = _foto
	await _wait(1.0)
	_flash()
	await _wait(0.6)
	get_tree().create_timer(_d(3.4), false).timeout.connect(func() -> void:
		if is_instance_valid(young):
			_halay_bak = young)
	await _t("D13_T_1977_8")
	await _wait(1.4)
	_tolga_in_halay = false
	player.gravity_on = true
	GameState.flags["tolga_fate"] = "T3"


## Hikmet kalktı ama çekiniyor: oyuncu alkışladıkça kıza yürür (kalktıktan sonrası baştan sona seyirdi). Alkışlamayanı
## bekletmez, ağırdan yine yürür
func _alkisla(kim: Person, hedef: Vector3) -> void:
	if GameState.autotest:
		kim.position = hedef
		return
	hud.set_qte(GameState.tr_pad("UI_CH13_ALKIS"))
	var yol := kim.position.distance_to(hedef)
	var hak := 0.25
	var adim := 0.0
	var ara := 0.0
	while kim.position.distance_to(hedef) > 0.03:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		ara = maxf(0.0, ara - dt)
		hak = minf(1.0, hak + dt * 0.10)
		if Input.is_action_just_pressed("interact") and ara <= 0.0:
			ara = 0.18
			hak = minf(1.0, hak + 0.22)
			Audio.sfx("chop", -9.0, randf_range(1.55, 1.75))
			player.hand_gesture("reach")
			if hak > 0.6:
				_girl.emote("clap")
		var kalan := kim.position.distance_to(hedef)
		if 1.0 - kalan / yol < hak:
			kim.position = kim.position.move_toward(hedef, dt * 1.35)
			adim -= dt
			if adim <= 0.0:
				adim = 0.42
				Audio.sfx_at("footstep_stone_%d" % randi_range(1, 4), kim, -12.0)
	hud.set_qte("")


## Hikmet halaybaşının yanına yürür; mendil iki elin arasında el değiştirir (eskisinin elinde silinip uzaktaki Hikmet'te beliriyordu)
func _mendil_al(young: Person, lead: Person) -> void:
	young.set_meta("mendil", true)
	var t := 0.0
	while not GameState.autotest and t < 6.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var ic := (HALAY_C - lead.position) * Vector3(1, 0, 1)
		var y := lead.position - ic.normalized() * 0.95      # halkanın dışından yanaşır
		young.position = young.position.move_toward(Vector3(y.x, 0, y.z), dt * 1.7)
		if young.position.distance_to(Vector3(y.x, 0, y.z)) < 0.12:
			break
	young.face_toward(lead.global_position)
	if not GameState.autotest:
		var orta := (young.global_position + lead.global_position) * 0.5 + Vector3(0, 1.15, 0)
		Stage.reach(lead, orta, 0.45, true)
		Stage.reach(young, orta, 0.45, true)
		await _wait(0.55)
		Audio.sfx_at("cloth", young, -8.0)
	if lead.has_node("Mendil"):
		lead.get_node("Mendil").free()
	_add_mendil(young)
	await _wait(0.35)


## Halayda davulla birlikte ayak vurulur (E): dört vuruşta ya da sekiz saniyede geçer, kaçması yok
func _ayak_vur() -> void:
	if GameState.autotest:
		return
	hud.set_qte(GameState.tr_pad("UI_CH13_TEMPO"))
	var n := 0
	var t := 0.0
	var ara := 0.0
	while n < 4 and t < 8.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		ara = maxf(0.0, ara - dt)
		if Input.is_action_just_pressed("interact") and ara <= 0.0:
			ara = 0.25
			n += 1
			Audio.sfx("footstep_wood_%d" % (n % 4 + 1), -2.0, 0.8)
			Audio.sfx("drum_boom", -14.0, 1.5)
			player.shake(0.10)
			hud.set_red_progress(n / 4.0, tr("UI_CH13_HALAY_BAR"))
			for d in _halay:
				if randf() < 0.3 and is_instance_valid(d):
					(d as Person).emote("laugh")
	hud.set_qte("")
	hud.set_red_progress(0.0)


## Fotoğrafçı beyaz kararma altında halkanın içine geçer: Tolga'nın karşısında, Hikmet'in yanından çeker
func _fotografci_yeri() -> void:
	if not is_instance_valid(_foto):
		return
	var a := _halay_ang + _halay_speed * 7.0 - _halay.size() * HALAY_GAP
	var tol := HALAY_C + Vector3(sin(a), 0, cos(a)) * HALAY_R
	var hik: Vector3 = (_halay[0] as Node3D).position
	var ic := (HALAY_C - tol).normalized()
	var en := -1.0
	for s: float in [-1.0, 1.0]:
		var p := HALAY_C - ic * 0.35 + ic.rotated(Vector3.UP, PI * 0.5) * 0.85 * s
		var ac := absf((p - tol).signed_angle_to(hik - tol, Vector3.UP))
		if ac > en:
			en = ac
			_foto.position = Vector3(p.x, 0, p.z)
	_foto.rotation.y = atan2(tol.x - _foto.position.x, tol.z - _foto.position.z)


## Halay: dansçılar bir yay üstünde yavaşça döner; oyuncu halaya girdiyse kuyrukta onlarla döner.
var _halay: Array = []
var _halay_bak: Node3D         # halaydaki Tolga'nın baktığı kişi (boş: yanındakinin eli)
var _bakis := Vector3.ZERO
var _foto: Person
var _girl: Person
var _halay_ang := 0.0
var _halay_speed := 0.12
var _halay_join := -1.0        # 0: yeni ikili yürüyor; her yerine varan 1 ekler
var _izle: Node3D              # kamera bunu yumuşakça izler
var _tolga_in_halay := false
var _tolga_t := 0.0
var _flash_light: OmniLight3D
const HALAY_C := Vector3(0.6, 0, -0.6)
const HALAY_R := 2.9
const HALAY_GAP := 0.34


func _process(delta: float) -> void:
	if is_instance_valid(_evidence):
		for i in _ev_halka.size():      # garajdaki makineyle aynı dönüş
			var w: float = delta * _ev_hiz * (0.3 + i * 0.18)
			match i:
				0: _ev_halka[i].rotate_y(w)
				1: _ev_halka[i].rotate_x(-w * 0.8)
				_: _ev_halka[i].rotate_z(w * 1.2)
	if is_instance_valid(_izle) and wedding != null and not get_tree().paused:
		var to := _izle.global_position + Vector3(0, 1.3, 0) - player.global_position
		var yum := 1.0 - exp(-delta * 5.0)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), yum)
		player.camera.rotation.x = lerpf(player.camera.rotation.x, atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), yum)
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
			# Yeni girenler yerlerine yürür, varınca dansa girer (dans ede ede yerde kayıyorlardı)
			var yol := (target - d.position) * Vector3(1, 0, 1)
			if yol.length() > 0.06 and not String(d.rig.activity).begins_with("halay"):
				d.position = d.position.move_toward(Vector3(target.x, 0, target.z), delta * (60.0 if GameState.autotest else 1.6))
				d.rotation.y = lerp_angle(d.rotation.y, atan2(yol.x, yol.z), clampf(delta * 6.0, 0.0, 1.0))
				continue
			if not String(d.rig.activity).begins_with("halay"):
				d.set_activity("halay_lead" if i == 0 else "halay")
				_halay_join += 1.0
			d.position = target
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
		# Önce kendisine uzanan ele, sonra halayın başındaki Hikmet'e, flaştan önce fotoğrafçıya bakar
		_tolga_t += delta
		var bak := HALAY_C + Vector3(0, 1.3, 0)
		var son = _halay.back()
		if is_instance_valid(_halay_bak):
			bak = _halay_bak.global_position + Vector3(0, 1.35, 0)
		elif is_instance_valid(son):
			bak = (son as Person).global_position.lerp(pos, 0.35)
			bak.y = 1.08
		_bakis = bak if _tolga_t <= delta * 1.5 else _bakis.lerp(bak, 1.0 - exp(-delta * 3.6))
		player.face(_bakis)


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
			for s: Array in [["sol", 0.24], ["sag", -0.20]]:      # gerçek kollar ("l"/"r" bebeğin harfi: kollar göğsün önünde çaprazdı)
				el.dayan(nb, s[0], xf * Vector3(x + float(s[1]), by.y + 1.008, 0.955), (dis + xf.basis.x.normalized() * float(s[1]) * -0.9).normalized(), 0.75)
			Crowd.sonra(nb, 0.6, func() -> void:
				if is_instance_valid(nb) and nb.rig != null:
					nb.rig.bel_egim = 0.42)
		2:
			nb.position = Vector3(x, by.y, 0.52)
			nb.rotation.y = 0.45
			el.dayan(nb, "sag", xf * Vector3(x - 0.34, by.y + 1.008, 0.955), dis, 0.75)      # çay sol elinde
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
				el.dayan(nb, "sag", xf * Vector3(x - 0.30, by.y + 1.008, 0.955), dis, 0.75)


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
		_konuk(mus, [0, 1, 2][bi], ["s1977_dayi", "s1977_erkek", "s1977_ferit"][bi])      # klarnetçinin ikizi halayda ve masadaydı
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
	_konuk(ph, 0, "s1977_gazeteci")      # halayın sonundaki, Tolga'nın elini tutan dansçıyla aynı adamdı
	_foto = ph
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
	young.set_meta("spk", "SPK_HIKMET")      # konuşan bu kişi (altyazı kartında 2026'nın yaşlı Hikmet'i, telsiz cızırtısıyla çıkıyordu)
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
	var nihat_open: bool = GameState.flags.get("nihat_joined", false) or GameState.flags.get("nihat_rulefree", false) \
		or int(GameState.flags.get("hn_rel", 0)) >= 2
	bureau = Bureau.new()
	bureau.delil_yeri = true
	add_child(bureau)
	Delil.raf(bureau)
	var kapi := Delil.kapi(bureau, nihat_open)      # Nihat açık bıraktıysa kanatlar baştan açık
	Audio.music("bureau", 0.8)
	_hikmet_hand()
	Yagmurluk.giy(player)
	_evidence_machine()
	player.global_position = Vector3(2.2, 0.05, -13.7)      # tezgâhın önünde, Rıza'yla karşı karşıya (kartı 7 m öteden inceliyordu)
	player.face(bureau.riza.global_position + Vector3(0, 1.4, 0))
	bureau.riza.look_target = player
	_capture_mouse()
	await GameState.kurulum_perdesi_kapat()
	var foto := await _vesikalik() if not nihat_open else null
	Yagmurluk.portre(hud, true)
	await hud.fade_to(0.0, 1.0)
	if nihat_open:
		# "Nihat Bey açık bıraktı" yalnız Nihat gerçekten katıldıysa; öbür yollarda Rıza görmezden gelir
		await _gezerek([["SPK_HIKMET", "D13_H_DEPOT_1"],
			["SPK_RIZA", "D13_R_OPEN" if GameState.flags.get("nihat_joined", false) else "D13_R_OPEN_QUIET"], ["SPK_HIKMET", "D13_H_OPEN_THANKS"]])
	else:
		await _is_yap(bureau.riza, Vector3(1.0, 1.9, 1.0), Vector3(0, 1.0, 0), "UI_OBJ13_CARD", "UI_PROMPT13_CARD",
			[["SPK_HIKMET", "D13_H_DEPOT_1"], ["SPK_RIZA", "D13_R_CARD"]], null, false)      # kart istenince gösterilir
		await _don(bureau.riza.global_position + Vector3(0, 1.3, 0), 0.35)
		_kart_cikar(foto)                   # "(Kartı uzatır)": fotoğraflı kart elde
		await _h("D13_H_CARD")
		await _kart_ver(foto)               # Asır'ın eline geçer; o okur
		await _say("SPK_RIZA", "D13_R_CARD_OK")
		_kart_geri()                        # "uzun uzun bakar": sözü bitince geri verir
		Delil.kapi_ac(kapi)                 # "Geçin": geçiş kapısı açılır (kartın dünyada hiçbir sonucu yoktu)
	var pn := _ev_ekran.get_parent() as Node3D
	if not GameState.autotest:      # önce açılan kapı, sonra "İşte orada. Makinem": söz lobiye bakarken geçiyordu
		await _don(Vector3(Delil.KAPI_X, 1.1, (Delil.KAPI_KUZEY + Delil.KAPI_GUNEY) * 0.5), 0.5)
		await _wait(0.5)
		_don(_ev_ekran.global_position + Vector3(0, 0.25, 0), 0.6)
	await _is_yap(pn, Vector3(1.5, 1.7, 1.5) , Vector3(0, 0.8, 0.1), "UI_OBJ13_RAF", "UI_PROMPT13_RAF",
		[["SPK_HIKMET", "D13_H_FOUND"], ["SPK_HIKMET", "D13_H_TUNE_DEPOT_FIXED" if _fixed_remote() else "D13_H_TUNE_DEPOT"]], null, true, true)
	_don(_ev_ekran.global_position, 0.35)
	await _open_window()
	Yagmurluk.portre(hud, false)
	await _tolga_moment()


# ---------------------------------------------------------------- 1453 (8.4)

func _h3_version() -> void:
	await GameState.kurulum_perdesi_bekle(scene_file_path, "h3_ordugah", player)      # G19: başlık kartından sonra, siyahta
	camp = CampDay.new()
	add_child(camp)
	camp.meydan_doldur()
	for k: String in ["mg:haggle_urban", "mg:cauldron", "mg:archery", "ev:envoy"]:
		camp.nokta_ac(k, false)      # topun başında gezerken pazarlık açılıyor, altında süreli frekans ayarı başlıyordu
	camp.goat.chase = null
	_place_audio("camp_day", "crowd_camp")
	if GameState.flags.get("late_window", false):
		camp.aksam()      # 12B: pencere güneş batarken açılır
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
	if _place == "galata":      # surlarda değildi ("Kumanda seni surlardan çekti" deniyordu): geçişi kart söyler
		await hud.card([[tr("UI_CH13_GEMI_DONDU" if str(GameState.chapter_outcomes.get(10, "")) == "10G.1" else "UI_CH13_GALATADAN"), 24, Color("f2e6c9")]], 3.0)
		hud.clear_card()
	await hud.fade_to(0.0, 1.0)
	var soz: Array = []
	if _place == "city":
		soz.append(["SPK_HIKMET", "D13_H3_00_CITY"])      # surlardan Urban'ın topunun başına geçiş açıklanır (geçiş yoktu)
	elif _place == "galata":
		pass
	elif GameState.chapter_outcomes.has(12) or str(GameState.chapter_outcomes.get(10, "")).begins_with("10Z"):
		# Otağdan (12.1-12.4) ya da mutfaktan (12.5, 10Z) gelen Tolga da topun başına çekilir: o geçiş de söylenir
		soz.append(["SPK_HIKMET", "D13_H3_00_CAMP"])
	soz.append_array([["SPK_HIKMET", "D13_H3_01"], ["SPK_TOLGA", "D13_T3_02"], ["SPK_URBAN", "D13_U3_03"]])
	var top := Node3D.new()
	add_child(top)
	top.global_position = camp.cannon.global_position
	var sira := [0]
	for i in soz.size():
		(soz[i] as Array).append(func() -> void: sira[0] = i)
	await _is_yap(top, Vector3(3.0, 2.2, 3.0), Vector3(0, 1.1, 0), "UI_OBJ13_TOP", "UI_PROMPT13_TOP", soz, hikmet_npc, true, true)
	await _kumanda_dolsun(top, sira, soz.size())
	var ok := false
	if _fixed_remote() or GameState.autotest:
		await _say("SPK_HIKMET", "D13_H3_TUNE_FIXED" if _fixed_remote() else "D13_H3_TUNE")
		ok = await _tune(TUNE_TIME, true)
	else:      # kadran sözle birlikte açılır
		hud.konusurken_is = true
		hud.soz_akisi([["SPK_HIKMET", "D13_H3_TUNE"]])
		ok = await _tune(TUNE_TIME, true)
		hud.konusurken_is = false
		await hud.soz_bitsin()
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
	await _fitil_yak()
	camp.fire_cannon(GameState.autotest)
	player.shake(1.2)
	camp.urban.emote("cheer")
	_sendele()
	await _wait(0.9)
	var pencere := camp.open_window_at_crack(player.global_position)
	if GameState.autotest:
		player.face(camp.cannon.global_position + Vector3(0, 2.6, 0))
	else:      # pencere çatlağın üstünde; yanında Hikmet'le Urban. Bakış ufka yakın: ikisi de söz kutusunun üstünde kalır
		var orta := pencere.global_position.lerp(hikmet_npc.global_position, 0.45)
		var goz := player.camera.global_position
		orta.y = goz.y + Vector2(orta.x - goz.x, orta.z - goz.z).length() * 0.05
		Stage.oyuncu_don(player, orta, 0.5, 9.0)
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


## Kumanda topun başında gücünü alır: sözler akarken kıvılcım ve dolan çubuk (basınca 25 sn hiçbir şey olmuyordu)
func _kumanda_dolsun(top: Node3D, sira: Array, n: int) -> void:
	if GameState.autotest:
		return
	player.frozen = false
	var v := 0.0
	var kiv := 0.0
	while hud.chain_busy() or v < 0.995:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		if hud.chain_busy():
			v = lerpf(v, (sira[0] + 1.0) / (n + 0.6), 1.0 - exp(-dt * 0.55))
		else:
			v = move_toward(v, 1.0, dt * 1.1)
		hud.set_chase(tr("UI_CH13_DOLUM"), v, false, false)
		kiv -= dt
		if kiv <= 0.0:
			kiv = 1.5
			var d := top.global_position - player.global_position
			if d.length() < 5.0:
				Vfx.sparks(self, player.global_position + d.limit_length(1.2) + Vector3(0, 1.1, 0), 0.3)
				Audio.sfx("radio_static", -20.0, 1.2 + v * 0.5)
			_lamba(1.0 + 5.0 * v)
	hud.set_chase("", 0.0)
	Audio.sfx("radio_beep", -8.0)
	player.frozen = true
	player.velocity = Vector3.ZERO


## Fitil: oyuncu namlunun arkasına, falyanın yanına geçer; "ATEŞ!" ile iş aynı anda başlar, kıvılcım fitilin ucunda (namlunun
## ağzında, 5 m öteden havaya basılıyordu). Yer topun kendi düğümünden: küçük topta (big_bang) da doğru
func _fitil_yak() -> void:
	var top := camp.cannon
	var fit := top.get_node_or_null("Fitil") as Node3D
	if GameState.autotest or fit == null:
		await _say("SPK_URBAN", "D13_U3_FIRE")
		player.face(top.global_position + Vector3(0, 1.5, 0))
		await _hold_qte("UI_CH13_FIRE", "interact", 1.5, true, "UI_CH13_FIRE_BAR")
		return
	var olc := top.global_transform.basis.get_scale().x
	# Hikmet'le Urban da namlunun yanına gelir: pencere açılınca üçü aynı kadrajda (15 m ötede kalıyorlardı)
	camp.urban.set_activity("")
	_topun_yanina(hikmet_npc, [Vector3(-2.9, 0, 0.2), Vector3(-2.5, 0, 0.6), Vector3(-2.2, 0, -0.2), Vector3(-2.0, 0, 1.0)])
	_topun_yanina(camp.urban, [Vector3(-2.0, 0, 2.3), Vector3(-2.1, 0, 3.0), Vector3(-1.9, 0, 1.7), Vector3(-2.3, 0, 3.6)])
	# İş namlunun arkasında, topun geri tepmeyeceği batı yanında
	var yer := _top_yeri(Vector3(-1.3 - 0.5 / olc, 0, -3.0))
	var dur := Node3D.new()
	add_child(dur)
	dur.global_position = yer
	dur.global_rotation.y = top.global_rotation.y
	await _is_yap(dur, Vector3(2.2, 2.8, 2.4), Vector3(0, 1.3, 0), "UI_OBJ13_FITIL", "UI_PROMPT13_FITIL", [], null, true, true)
	if player.global_position.distance_to(yer) < 3.0 and Stage._acik_mi(player, yer):
		create_tween().tween_property(player, "global_position", yer + Vector3(0, 0.05, 0), 0.5).set_trans(Tween.TRANS_SINE)
	await _wait(0.5)
	const YOL: Array[Vector3] = [Vector3(0.17, 0.06, -0.10), Vector3(0.12, 0.12, -0.09), Vector3(0.05, 0.13, -0.06), Vector3(0, 0.08, -0.01),
		Vector3(-0.03, 0, 0.04), Vector3(-0.085, -0.1, 0.085), Vector3(-0.1, -0.2, 0.1)]      # ipin ucundan falyaya (camp_day "Fitil")
	var uc := fit.global_transform * YOL[0]
	var bak := uc
	if "lighter" in GameState.bag:      # çakmak elde, kadrajın sağında yanar: fitilin ucu alevin üstüne gelsin
		var goz := player.camera.global_position
		var v := (uc - goz).rotated(Vector3.UP, deg_to_rad(18.0))
		bak = goz + v + Vector3(0, v.length() * 0.09, 0)
	Stage.oyuncu_don(player, bak, 0.3, 14.0)      # "ATEŞ!" diyen Urban'a dönmesin: fitile bakılır
	# Çakmağı varsa Tolga çakmağıyla, yoksa topçunun yanan fitil sopasıyla yakar
	var sopa: Node3D = null
	if "lighter" in GameState.bag:
		player.hold_now("lighter")
		get_tree().create_timer(0.35, false).timeout.connect(func() -> void: player.cakmak_yak(2.6))
	else:
		sopa = _fitil_sopasi()
		player.hold_model(sopa)
		sopa.position = Vector3(0.30, -0.78, -0.30)
		sopa.rotation_degrees = Vector3(-52, 14, 0)
	hud.konusurken_is = true
	hud.soz_akisi([["SPK_URBAN", "D13_U3_FIRE"]])
	camp.urban.emote("cheer")
	var son := [-1.0]
	var yan_is := func(k: float) -> void:
		if is_instance_valid(sopa):      # yanan ucu fitilin ucuna değer
			var son_yer := player.camera.to_local(uc) - sopa.basis * Vector3(0, 1.385, 0)
			var esas := Vector3(0.24, -0.72, -0.62)
			sopa.position = Vector3(0.30, -0.78, -0.30).lerp(esas + (son_yer - esas).limit_length(0.6), smoothstep(0.0, 0.2, k))
		if k <= 0.04:
			son[0] = -1.0
			return
		if son[0] < 0.0:
			Audio.sfx("fuse_burn", -6.0, 1.2)
		if k - son[0] > 0.12 or son[0] < 0.0:
			son[0] = k
			var i := mini(int(k * 6.0), 5)      # kıvılcım ipin kendisinde ilerler
			Vfx.sparks(self, fit.global_transform * YOL[i].lerp(YOL[i + 1], clampf(k * 6.0 - i, 0.0, 1.0)), 0.35)
	await _hold_qte("UI_CH13_FIRE", "interact", 2.0, true, "UI_CH13_FIRE_BAR", yan_is)
	hud.konusurken_is = false
	fit.visible = false
	if is_instance_valid(sopa):
		player.drop_prop()
	else:
		player.select_item(0)      # çakmak cebe: pencerenin önünde, Hikmet'in üstünde duruyordu
	dur.queue_free()
	await _wait(0.12)


## Topun gümbürtüsü oyuncuyu bir buçuk adım geri savurur: falyanın dibinde pencere tepede, kadrajın dışında kalıyordu
func _sendele() -> void:
	if GameState.autotest:
		return
	var cat := (camp.cannon.get_node("Crack") as Node3D).global_position
	var geri := ((player.global_position - cat) * Vector3(1, 0, 1)).normalized()
	for m: float in [1.9, 1.4, 0.9]:
		var y := player.global_position + geri * m
		if Stage._acik_mi(player, y):
			y.y = CampDay.height(y.x, y.z) + 0.05
			create_tween().tween_property(player, "global_position", y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			return


## Topa göre bir yer (topun kendi ölçüsünde), yerde
func _top_yeri(p: Vector3) -> Vector3:
	var y := camp.cannon.global_transform * p
	return Vector3(y.x, CampDay.height(y.x, y.z), y.z)


## Kişi namlu boyunca verilen yerlerden boş olan ilkine yürür, penceredeki işe döner
func _topun_yanina(kim: Node3D, yerler: Array) -> void:
	for p: Vector3 in yerler:
		var y := _top_yeri(p)
		if Stage._acik_mi(kim, y):
			Stage.walk_on_ground(kim, y, CampDay.height, 1.9, camp.cannon.global_position)
			return


## Topçunun fitil sopası: ucu çatallı, sarılı fitili yanan değnek
func _fitil_sopasi() -> Node3D:
	var n := Node3D.new()
	Props.cyl(n, 0.013, 1.55, Vector3(0, 0.5, 0), Color("6b4a2c"), Vector3.ZERO, 8)
	for s: float in [-1.0, 1.0]:
		Props.cyl(n, 0.006, 0.09, Vector3(0.014 * s, 1.30, 0), Color("3a3a40"), Vector3(0, 0, -18.0 * s), 6)
	for k in 6:
		Props.ring(n, 0.012, 0.018, Vector3(0, 1.12 + k * 0.016, 0), Color("b8a478"), Vector3(0, 0, 8.0 if k % 2 == 0 else -8.0))
	Props.cyl(n, 0.007, 0.09, Vector3(0, 1.335, 0), Color("b8a478"), Vector3(0, 0, 6), 6)
	Props.ball(n, 0.012, Vector3(-0.005, 1.385, 0), Color("ff7a28"), Vector3.ONE, 8, 3.0)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1.40, 0)
	l.light_color = Color("ffa050")
	l.light_energy = 0.6
	l.omni_range = 1.4
	n.add_child(l)
	Props.strip_outlines(n)
	return n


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
	var soz: Array = [["SPK_HIKMET", "D13_H_TOG_1"]]
	if version == "depot":
		soz.append_array(_etiket_sozu())
	soz.append_array([["SPK_TOLGA", "D13_T_TOG_2"], ["SPK_HIKMET", "D13_H_TOG_3"]])
	await _gezerek(soz, hikmet_npc)
	GameState.flags["hikmet_fate"] = "H1"
	GameState.flags["tolga_fate"] = "T1"


## 13.5: Hikmet 1453'te kaldı; Tolga boş garaja tek başına iner (soğumuş çay, açık radyo, cızırtı).
func _return_alone() -> void:
	await hud.fade_to(1.0, 0.6, Color.WHITE)
	_clear_levels()
	_load_garage(1.0)
	player.global_position = _off_ring() + Vector3(0.5, 0, 0.3)
	player.face(Vector3(-2.5, 0.75, -1.3))      # boş sandalye, arkasında semaver (kapalı kepenge bakılıyordu)
	# Açık kalmış radyo kendi rafından cızırdar
	var radyo := Node3D.new()
	radyo.position = Vector3(3.7, 2.1, 0.8)
	garage.add_child(radyo)
	for k in 5:
		get_tree().create_timer(_d(0.6 + k * 4.0), false).timeout.connect(func() -> void:
			if is_instance_valid(radyo):
				Audio.sfx_at("radio_static", radyo, -8.0, 0.9))
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	var tw := create_tween()
	tw.tween_property(garage, "spin", 0.0, 2.0)
	await _wait(0.6)
	await _gezerek([["SPK_TOLGA", "D13_T_ALONE_1"], func() -> void:
			if "thermos" in GameState.bag:
				player.show_prop("tea", 2.2)                # "çay soğumuş": termostan sıcağını koyar, bir yudum
			_don(radyo.global_position, 0.9),
		["SPK_TOLGA", "D13_T_ALONE_2"]])
	_don(Vector3(-2.2, 0.7, -0.9), 1.0)      # son bakış: boş sandalye
	await _wait(1.6)


# ---------------------------------------------------------------- W4

func _w4_version() -> void:
	_load_garage(0.0)
	_hikmet_hand()
	player.global_position = Garage.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	player.frozen = false
	if not GameState.autotest:
		hud.set_objective(tr("UI_OBJ13_W4"), garage.panel_node, 1.2)
	await _h("D13_W4_1")
	# Halkalar oyuncu makineye varınca hızlanır (hedef "yaklaş" diyordu, yaklaşmak hiçbir şeyi değiştirmiyordu)
	var bek := 0.0
	while not GameState.autotest and bek < 15.0 and Vector2(player.global_position.x - garage.panel_node.global_position.x, player.global_position.z - garage.panel_node.global_position.z).length() > 2.2:
		await get_tree().process_frame
		if not get_tree().paused:
			bek += get_process_delta_time()
	var tw := create_tween()
	tw.tween_property(garage, "spin", 4.0, 2.0)
	garage.machine_light.light_energy = 2.5
	garage.panel_screen.text = "1453"
	await _h("D13_W4_2")
	player.frozen = true
	player.velocity = Vector3.ZERO
	hud.set_objective("")
	player.shake(0.6)
	await hud.fade_to(1.0, 0.5, Color.WHITE)
	# Bu sırada otağda: düğmeye Tolga basar (bölümde oynanacak hiçbir şey yoktu)
	_clear_levels()
	await _otag_dugme(false)
	await hud.fade_to(1.0, 0.5, Color.WHITE)
	_clear_levels()
	_load_garage(4.0)
	garage.machine_light.light_energy = 2.5
	garage.panel_screen.text = "1453"
	garage.portal = 1.0
	hud.set_fez(false)
	_switch_hand("hikmet")
	_hikmet_hand()
	player.global_position = Garage.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	var t := Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})
	t.position = _off_ring() - Vector3(0, 0.05, 0)       # halkanın önünde (halkanın içinde, tüp göğsünden geçiyordu)
	t.look_target = player
	add_child(t)
	# Kapağı açık kumanda Tolga'nın elinde: "Kabloyu buradan değil, buradan geçirdi!" derken elleri boştu
	_tolga_gosterir(t)
	await hud.fade_to(0.0, 0.8, Color.WHITE)
	var tw2 := create_tween()
	tw2.tween_property(garage, "spin", 0.0, 2.0)
	create_tween().tween_property(garage, "portal", 0.0, 1.4)
	await _is_yap(t, Vector3(1.0, 1.9, 1.0), Vector3(0, 1.0, 0), "UI_OBJ13_TAMIR", "UI_PROMPT13_TAMIR", [["SPK_TOLGA", "D13_W4_3"]], t, true, true)
	if not GameState.autotest:      # kumanda Hikmet'in eline gelir, kabloları göz hizasında döner; söz bitince geri verilir
		Handover.release(t)
		var tamir := _acik_kumanda()
		player.hold_model(tamir)
		tamir.position = Vector3(0.05, -0.42, -0.36)
		tamir.rotation_degrees = Vector3(20, 0, 0)
		var tb := create_tween()
		tb.tween_property(tamir, "position", Vector3(0.0, -0.045, -0.27), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tb.tween_property(tamir, "rotation_degrees", Vector3(14, 22, 0), 1.6).set_trans(Tween.TRANS_SINE)
		tb.tween_property(tamir, "rotation_degrees", Vector3(14, -20, 0), 2.2).set_trans(Tween.TRANS_SINE)
		await hud.soz_bitsin()
	await _h("D13_W4_4")
	if not GameState.autotest:
		player.drop_prop()
		_tolga_gosterir(t)
	await _gezerek([["SPK_TOLGA", "D13_W4_5"]], t)
	GameState.flags["tolga_fate"] = "T1"
	_outcome = "13.1"


## Açık kumanda avucunun önünde, içi karşısındakine dönük (parmaklarının arkasında kalıyor, elleri boş duruyordu)
func _tolga_gosterir(t: Person) -> void:
	var k := _acik_kumanda()
	(k.get_child(0) as Node3D).position = Vector3(0, -0.01, 0.045)
	t.rig.hold_item(k, false, false)


## Telsiz-Kumanda, arka kapağı sökülü: içinde üç kablo; kırmızısı Fatih'in geçirdiği yerden dolanır, ucu altın mühür mumlu
func _acik_kumanda() -> Node3D:
	var n := Node3D.new()
	var ic := Node3D.new()      # sırtı (açık yanı) +z'ye, anteni yukarı; elin tuttuğu yer başlangıçta
	ic.position = Vector3(0, -0.03, -0.026)
	n.add_child(ic)
	var govde := player._remote_model.duplicate() as Node3D
	govde.visible = true
	govde.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)), Vector3.ZERO)
	ic.add_child(govde)
	const Z := 0.0592
	var o := Ofis.new()
	o.kutu(Transform3D(Basis(), Vector3(0, 0.062, Z)), Vector3(0.050, 0.088, 0.0016), 0.0006, Color("14161a"))
	o.kutu(Transform3D(Basis(), Vector3(0, 0.062, Z + 0.0010)), Vector3(0.042, 0.078, 0.0014), 0.0004, Color("2f6b46"))
	o.kutu(Transform3D(Basis(), Vector3(-0.008, 0.045, Z + 0.0030)), Vector3(0.015, 0.011, 0.0030), 0.0004, Color("17181c"))
	o.kutu(Transform3D(Basis(), Vector3(0.010, 0.078, Z + 0.0028)), Vector3(0.008, 0.014, 0.0026), 0.0004, Color("b9bdc4"))
	for d: Array in [[Vector2(-0.015, 0.092), Color("c49a45")], [Vector2(0.0, 0.092), Color("c49a45")], [Vector2(0.015, 0.092), Color("c49a45")],
			[Vector2(-0.015, 0.030), Color("c49a45")], [Vector2(0.0, 0.030), Color("c49a45")], [Vector2(0.015, 0.030), Color("c49a45")]]:
		o.kutu(Transform3D(Basis(), Vector3(d[0].x, d[0].y, Z + 0.0022)), Vector3(0.0046, 0.0046, 0.0016), 0.0004, d[1])
	var kablo := func(renk: Color, yol: Array) -> void:
		for i in yol.size() - 1:
			o.boru(yol[i], yol[i + 1], 0.0013, renk, "mat", 8)
	kablo.call(Color("e2b52c"), [Vector3(-0.015, 0.092, Z + 0.003), Vector3(-0.016, 0.075, Z + 0.006), Vector3(-0.017, 0.050, Z + 0.0062), Vector3(-0.015, 0.030, Z + 0.003)])
	kablo.call(Color("2f62b0"), [Vector3(0.0, 0.092, Z + 0.003), Vector3(0.001, 0.070, Z + 0.0064), Vector3(-0.001, 0.050, Z + 0.0072), Vector3(0.0, 0.030, Z + 0.003)])
	# Fatih'in kablosu: düz gitmez, yandan dolanıp öbür uca varır
	kablo.call(Color("d0302c"), [Vector3(0.015, 0.092, Z + 0.003), Vector3(0.0205, 0.084, Z + 0.0065), Vector3(0.0205, 0.064, Z + 0.0085), Vector3(0.008, 0.056, Z + 0.0105),
		Vector3(-0.004, 0.058, Z + 0.0110), Vector3(-0.0205, 0.052, Z + 0.0085), Vector3(-0.0200, 0.036, Z + 0.0065), Vector3(-0.0095, 0.026, Z + 0.0060), Vector3(0.006, 0.024, Z + 0.0058), Vector3(0.015, 0.030, Z + 0.003)])
	# Sökülen kapak: yan kenarında açık durur
	o.kutu(Transform3D(Basis(Vector3.UP, deg_to_rad(68.0)), Vector3(-0.034, 0.062, Z + 0.021)), Vector3(0.050, 0.088, 0.0024), 0.0008, Color("7d8794"))
	o.kur(ic)
	Props.strip_outlines(n)
	return n


## Otağ: Fatih (12.6'da yanında Hikmet) bakarken pencere kendiliğinden açılır, Tolga kırmızı düğmeyi basılı tutar.
func _otag_dugme(birlikte: bool) -> void:
	await GameState.kurulum_perdesi_ac(scene_file_path, "tolga_otag", false, player)
	hall = OtagHall.new()
	add_child(hall)
	_place_audio("audience", "crowd_camp")
	player.global_position = OtagHall.TOLGA_SPOT + Vector3(0, 0.05, 0)
	hall.fatih.look_target = player
	if birlikte:
		hikmet_npc = Hikmet.new()
		hikmet_npc.position = OtagHall.TOLGA_SPOT + Vector3(-1.25, 0, -1.3)
		hikmet_npc.look_target = player
		add_child(hikmet_npc)
	player.face(hall.fatih.global_position + Vector3(0, 1.6, 0))
	await GameState.kurulum_perdesi_kapat()
	_switch_hand("tolga")
	player.select_item(0)
	hud.set_fez(GameState.flags.get("fez", true))
	if birlikte:
		_capture_mouse()
	else:
		await hud.card([[tr("UI_CH13_SWITCH"), 26, Color("2a2a30")], [tr("UI_CH13_SWITCH_SUB"), 18, Color(0.2, 0.2, 0.25, 0.85)]], 2.4)
		hud.clear_card()
	_pencere_kur()
	Audio.sfx("machine_spin", -10.0)
	await hud.fade_to(0.0, 0.6, Color.BLACK if birlikte else Color.WHITE)
	await _sakin_dugme()


func _meclis_version() -> void:
	# Fatih ile Hikmet makineyi birlikte tamir etti: ikisi birlikte döner. Kartın dediği yerde, otağda başlar
	await hud.fade_to(1.0, 0.1)
	await _otag_dugme(true)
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
func _hold_qte(label_key: String, action: String, seconds: float, auto_ok: bool, bar_key := "", her := Callable()) -> void:
	hud.set_qte(GameState.tr_pad(label_key))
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
		if her.is_valid():
			her.call(clampf(hold / seconds, 0.0, 1.0))
	hud.set_red_progress(0.0)
	hud.set_qte("")


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	hud.set_objective("")
	# Gizli Bölüm 16: mutfakta pencere kaçtı ama Sinerji her şeyi gördü (Bizans yolu, 4b'de Tolga'ya takılan tavuk)
	if _outcome == "13.2" and _gidak:
		GameState.set_outcome(13, _outcome)
		await _bayil()
		await hud.fade_to(1.0, 0.6)
		await hud.card([[tr("UI_CH13_GIDAK"), 30, Color("f2e6c9")], [tr("UI_CH13_GIDAK_SUB2"), 18, Color(1, 1, 1, 0.75)]], 4.2)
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


## Gıdak yolu: Tolga olduğu yere yığılır; yerden, yan yatmış bakışta iki yeniçerinin koşan ayakları yaklaşır (yalnız kart
## yazısıydı). Pencere arkalarında kısık ışıkla döner, kumandanın lambası yanıp söner
func _bayil() -> void:
	if GameState.autotest or not is_instance_valid(camp):
		return
	player.frozen = true
	player.velocity = Vector3.ZERO
	var yer := player.global_position
	var yon := -player.global_transform.basis.z
	for k in [0, 1, -1, 2, -2, 3, -3, 4]:      # yeniçerilerin geleceği açık yön
		var d := (-player.global_transform.basis.z).rotated(Vector3.UP, k * PI / 5.0)
		var acik := true
		for m: float in [1.6, 2.6, 3.6, 4.6]:
			acik = acik and Stage._acik_mi(player, yer + d * m)
		if acik:
			yon = d
			break
	Audio.sfx("cough", -8.0)
	var cam := player.camera
	var y0 := player.rotation.y
	var y1 := atan2(-yon.x, -yon.z)
	var h0 := cam.position.y
	var x0 := cam.rotation.x
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, k)
		cam.position.y = lerpf(h0, 0.24, k * k)
		cam.rotation.x = lerpf(x0, 0.05, k)
		cam.rotation.z = deg_to_rad(64.0) * k * k, 0.0, 1.0, 0.95)
	await tw.finished
	Audio.sfx("land_thud", -6.0)
	player.shake(0.3)
	_lamba_yanip(7.0)
	for k in 2:
		var s := Person.new({"coat": Color("b3262d"), "pants": Color("3a2a1e"), "hat": "bork", "mustache": true})
		s.set_meta("gderi_model", ["asker_yeniceri_kirmizi", "asker_yeniceri_mavi"][k])
		s.set_meta("no_talk", true)
		var yan := yon.rotated(Vector3.UP, PI * 0.5) * (0.42 if k == 0 else -0.45)
		var p := yer + yon * (4.9 + 0.5 * k) + yan * 1.6
		s.position = Vector3(p.x, CampDay.height(p.x, p.z), p.z)
		camp.add_child(s)
		s.face_toward(yer)
		Stage.walk_on_ground(s, yer + yon * (1.25 + 0.15 * k) + yan, CampDay.height, 2.3)
	var t := 0.0
	var adim := 0.0
	while t < 3.2:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		adim -= get_process_delta_time()
		if adim <= 0.0 and t < 2.2:
			adim = 0.27
			Audio.sfx("footstep_grass_%d" % randi_range(1, 4), -14.0 + 5.0 * t)


## Kumandanın lambası bir süre yanıp söner
func _lamba_yanip(sn: float) -> void:
	var t := 0.0
	while t < sn and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		_lamba(1.0 + 6.0 * float(fmod(t, 0.5) < 0.25))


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
	_izle = null
	for n in [garage, bureau, hall, camp, hikmet_npc, wedding, city, galata, _pencere]:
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
	_pencere = null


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


## Hikmet'in sahte Büro kartı: 8. bölümün laminasyonlu, pijamalı fotoğraflı kartı ("Fotoğrafta pijama var" deniyor, kartta
## fotoğraf yoktu). Önce elinde görünür (yazılı yüzü oyuncuya), sonra Asır'ın eline geçer.
var _kart: Node3D


func _kart_cikar(foto: Texture2D) -> void:
	if GameState.autotest:
		return
	_kart = Sepet.kart(foto)
	player.hold_model(_kart)
	_kart.position = Vector3(0.10, -0.44, -0.42)
	_kart.rotation_degrees = Vector3(-10, 8, 4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_kart, "position", Vector3(0.09, -0.045, -0.38), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_kart, "rotation_degrees", Vector3(0, -8, 1), 0.4)
	Audio.sfx("cloth", -14.0, 1.4)


## Asır kartı alır, yüzü kendine dönük okur
func _kart_ver(foto: Texture2D) -> void:
	if GameState.autotest:
		return
	_kart = Sepet.kart(foto)
	await Handover.pass_to(self, player, bureau.riza, _kart, true)


func _kart_geri() -> void:
	if GameState.autotest or bureau == null or not is_instance_valid(bureau.riza):
		return
	Handover.release(bureau.riza)
	if is_instance_valid(_kart):
		_kart.queue_free()
	bureau.riza.look_target = player
	player.hand_gesture("reach")
	Audio.sfx("cloth", -16.0, 1.3)


## Karttaki fotoğraf 8. bölümdeki gibi portre stüdyosundan, tek kare (kararma sürerken)
func _vesikalik() -> Texture2D:
	if GameState.autotest or hud._studio == null or not hud._studio.show_for("SPK_HIKMET", Color("9aa4b4")):
		return null
	# İlk kullanımda model ve ışık birkaç kare geç gelir (kartta fotoğraf kapkara çıkıyordu): dolu kare beklenir
	var im: Image = null
	var dolu := 0
	for i in 240:
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return null
		if i % 4 == 3:
			im = hud._studio.get_texture().get_image()
			if im != null and not im.is_empty():
				# Zemin geldi, yüz daha gelmediyse kartta düz mavi kare kalıyordu: ortası köşesinden ayrı olmalı
				var kose := im.get_pixel(im.get_width() / 8, im.get_height() / 8)
				var yuz := im.get_pixel(im.get_width() / 2, int(im.get_height() * 0.45))
				var fark := maxf(absf(kose.r - yuz.r), maxf(absf(kose.g - yuz.g), absf(kose.b - yuz.b)))
				if kose.get_luminance() > 0.06 and fark > 0.15:
					dolu += 1
		if dolu >= 4:
			break
	hud._studio.stop()
	if dolu == 0:
		return null
	return ImageTexture.create_from_image(im) if im != null and not im.is_empty() else null


var _ev_halka: Array[Node3D] = []
var _ev_hiz := 0.0
var _ev_kol: Node3D
var _ev_ekran: Label3D
var _ev_isik: Node3D


## Makine tezgâhın arkasında, alçak ağır yük rafında; yüzü geçiş kapısına dönük. Parçaları garajdaki makinenin kendi modelleri
## (duvar rafında bir metrelik maketti: "kırk dokuz yılın emeği" oyuncak boyundaydı).
func _evidence_machine() -> void:
	var m := Node3D.new()
	m.position = Delil.MAKINE
	m.rotation_degrees.y = -90.0
	bureau.add_child(m)
	var o := Node3D.new()
	o.scale = Vector3.ONE * Delil.OLCEK
	m.add_child(o)
	var koy := func(ust: Node3D, ad: String, yer: Vector3) -> void:
		var ag := MekanModel.ag("garaj", ad)
		if ag == null:
			return
		var mi := MeshInstance3D.new()
		mi.mesh = ag
		mi.material_override = MekanModel.malzeme("garaj", ad)
		mi.position = yer
		mi.set_meta("model", true)
		ust.add_child(mi)
	koy.call(o, "makine", -Garage.PLATFORM_POS)
	koy.call(o, "panel", -Garage.PLATFORM_POS)
	_ev_halka.clear()
	for i in 3:
		var h := Node3D.new()
		h.position = Vector3(0, 1.3, 0)
		h.rotation_degrees = Vector3([0.0, 24.0, 50.0][i], [18.0, 0.0, 0.0][i], [0.0, 30.0, 12.0][i])      # sökülmüş: halkalar yana yatık durur
		o.add_child(h)
		koy.call(h, "halka%d" % i, Vector3.ZERO)
		_ev_halka.append(h)
	var pn := Node3D.new()      # panelin garajdaki yeri: ekran yazısı ve kol onun ölçüsünde
	pn.position = Vector3(1.55, 0, -1.0) - Garage.PLATFORM_POS
	pn.rotation_degrees.y = -35.0
	o.add_child(pn)
	_ev_kol = Node3D.new()
	_ev_kol.position = Vector3(-0.37, 0.71, 0.05)
	pn.add_child(_ev_kol)
	koy.call(_ev_kol, "kol", Vector3.ZERO)
	_ev_ekran = Props.label(pn, "----", Vector3(0, 1.247, -0.1105), 34, Color("6ff2c8"), Vector3(-10, 0, 0))
	_ev_ekran.pixel_size *= 1.25
	_ev_isik = PencereIsik.new()
	_ev_isik.boy = 1.9
	_ev_isik.position = Vector3(0, 1.3, 0.05)
	o.add_child(_ev_isik)
	Delil.etiketle(o, pn)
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
