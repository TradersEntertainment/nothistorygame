extends Node3D
## Bölüm 6 — Ordugâh / Surların İçi (Tolga · 23 Nisan 1453). CHAPTERS Bölüm 6a/6b, GDD §9.3–9.4.
##
## 6a · Ordugâh (Bölüm 4a'dan): otağa dört yol.
##   A · Mutfak: Kadri'ye leblebi (ya da çakmak), fesi çıkar, aşçı yamağı ol (6a.1)
##   B · Tercüman: Lütfi'ye tarih kitabı / termos / kolonya, fesle "Frenk elçisi" (6a.2)
##   C · Topçu: Urban'a telefonun "cin"i / çakmak / küp; koli bandı topu bantlar (6a.3)
##   Y · Pazar: keçiyi yakala, yüzüğü bul, mektubu yaz → kaftan (6a.4)
##   Ek: Çandarlı'nın adamının gizli mektubu (6a.5)
## 6b · Surların İçi (Bölüm 4b'den): Theodoros'tan tek mühürlü Misafir İzni (Aziz Yorgi yortusu), kapıda bir
##   martı izni kapar: meydan, pazar, çamaşır ipi, tabela, sur yolu boyunca kovalamaca (leblebi atılırsa martı
##   iner). Sonra Giustiniani (⏱ uyar ya da uyarma), İmparator Konstantinos, mühürlü mektup (aç / açma).
##   6b.1 martı hiç kaçırılmadan · 6b.2 kaçırmalarla yakalandı · 6b.3 üç kaçırma, izin surların ardında, zindan
##   · ekler 6b.4–6b.6
##   --autotest[=b|c|y|letter|byz|byzmistake|byzfail]   (varsayılan: 6a.1)

## 6b serbest tırmanma: çatıda kalınacak alan (cadde boyunca iki ev sırası), çatı sırtındaki seyir noktaları
## ([sırt noktası, bakış, replik]) ve çatılara saklanan iki Tarih Defteri sayfası
const ROOF_BOUNDS := [Rect2(-10.5, -14.5, 21.0, 28.5)]
const VISTAS := [
	[Vector3(-6.65, 8.8, 3.0), Vector3(-14.0, 40.0, -82.0), "D6B_T_VISTA_2"],
	[Vector3(6.65, 8.0, -4.0), Vector3(90.0, 6.0, -14.0), "D6B_T_VISTA_3"],
	[Vector3(-6.65, 9.2, -11.0), Vector3(-60.0, 2.0, 80.0), "D6B_T_VISTA_1"],
]
const ROOF_PAGES := [Vector3(6.2, 7.6, 10.0), Vector3(-6.2, 8.6, -4.0)]
const MAX_MISTAKES := 3     # martıyı üç kez kaçıran izni kaybeder
## Martının tünekleri (ayak hizası): meydan çeşmesinin tepesi, batı pazar tentesi, "surlar" tabelası, caddenin çamaşır
## ipi, sur yolundaki su fıçısı, Giustiniani'nin sözleşme masası. Her tünekte sabır süresi (sn). Sıra repliklere bağlı:
## 3. uçuşta "Çamaşır ipine mi?" denir (ip 2. sıradaydı, söz ipten tabelaya giderken söyleniyordu). İpin z'si ByzCity'nin orta
## çamaşır ipiyle (_build_street, z 1,7) aynı olmalı: ip kaydırılınca martı 0,7 m yanında boşlukta duruyordu.
const PERCHES := [Vector3(0, 2.9, -16.0), Vector3(-4.8, 2.5, -15.2), Vector3(8.5, 2.14, -18.5), Vector3(0.9, 5.25, 1.7),
	Vector3(16.5, 1.27, -11.0), Vector3(24.6, 0.84, -12.4)]
const PATIENCE := [16.0, 14.0, 16.0, 14.0, 14.0, 0.0]
const REACH := 3.2
## G22: bölünmüş hub'da tünekler iki alanda: 0–3 iç mahallede (kök ötelenmiş: sahne = iç grup yereli), 4 (sur yolundaki su
## fıçısı: ByzCity.FICI_POS, kodla sabit kurulur) ve 5 (Giustiniani'nin masası) surdaki parçada. Sayı ve sabır aynı.
func _perch(i: int) -> Vector3:
	if city == null or city.saray_kok == null:
		return PERCHES[i]
	if i == 4:
		return city.sur_global(ByzCity.FICI_POS + Vector3(0, 1.27, 0))
	if i >= 4:
		return city.sur_global(PERCHES[i])
	return city.ic_global(PERCHES[i])


## Oyuncu iç mahallede mi (bölünmemişte her zaman)
func _icte(p: Vector3) -> bool:
	if city == null or city.saray_kok == null:
		return true
	var q := city.saray_kok.to_local(p)
	return ByzCity.IC_RECT.grow(40.0).has_point(Vector2(q.x, q.z))


## İç grup yerelinde konum (bölünmemişte sahne konumu)
func _ic_yerel(p: Vector3) -> Vector3:
	return city.saray_kok.to_local(p) if (city != null and city.saray_kok != null) else p
const NPC_KEYS := {"kadri": "KADRI", "lutfi": "LUTFI", "urban": "URBAN", "niko": "NIKO",
	"giustiniani": "GIUST", "emperor": "EMP"}
const SPEAKERS := {"kadri": "SPK_KADRI", "lutfi": "SPK_LUTFI", "urban": "SPK_URBAN", "niko": "SPK_NIKO",
	"giustiniani": "SPK_GIUST", "emperor": "SPK_EMPEROR", "clerk": "SPK_CLERK", "candarli": "SPK_CANDARLI",
		"merchant": "SPK_MERCHANT"}
const ITEM_KEY := {"phone": "PHONE", "lighter": "LIGHTER", "book": "BOOK", "chickpeas": "CHICKPEAS",
	"powerbank": "POWERBANK", "tape": "TAPE", "thermos": "THERMOS", "selfie": "SELFIE", "cologne": "COLOGNE", "cube": "CUBE"}

var day: CampDay
var city: ByzCity
var player: Player
var hud: Hud
var branch := "6a"
var phase := "intro"
var _outcome := ""
var _busy := false
var _met: Dictionary = {}
var _open: Dictionary = {}          # açılan yollar: "A", "B", "C"
var _favors: Dictionary = {}        # goat, ring, letter
var _fez_blocked := false          # _try_complete: yol açık ama fes şartı tutmadı
var _jobs_told := false            # tüccar üç işi saydı (işaretler ondan sonra)
var _mistakes := 0
var _permit := false
var _giust_done := false
var _emperor_done := false
var sinerji: Chicken
var gull: ThiefGull
var _got_permit := false     # Theodoros mühürledi (martı henüz kapmadı)
var _chase := false
var _lured := false
var _chase_left := 0.0
## 6a: otağ yolunun nöbeti. Yol açılmadan yaklaşanı iki yeniçeri mızraklarıyla durdurur (yanından dolaşanı devriye çevirir);
## yol açılınca oyuncu otağa KENDİSİ yürür (eskiden kararıp yolun ortasına konuyordu, tepsiyi taşıdığı hiç yoktu).
const YerKurali := preload("res://scripts/acikdunya/yer_kurali.gd")
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const KapiNobeti := preload("res://scripts/level/kapi_nobeti.gd")
const Pesinden := preload("res://scripts/npc/pesinden.gd")
const NOBET_Z := -31.6
const VARIS_Z := -44.5        # sancaklı yolun yarısı: buradan sonrası Bölüm 9-10'un otağ kapısı
var kapi: Node3D
var kural: Node
var _yoldas: RefCounted       # Lütfi (B): Tolga'nın yanında otağa yürür


func _ready() -> void:
	GameState.snapshot(6)
	if GameState.autotest and GameState.autotest_variant == "byzgive":
		# Garajdan kitap ve çakmakla çıkılmış: ikisi de Giustiniani'ye bırakılacak
		GameState.bag.assign(["phone", "lighter", "book", "chickpeas", "cologne"])
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.item_handler = _on_item_used
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	var ch4: String = GameState.chapter_outcomes.get(4, "4a.1")
	if GameState.autotest_variant.begins_with("byz"):
		ch4 = "4b.1"
	branch = "6b" if ch4.begins_with("4b") else "6a"
	if branch == "6a":
		day = CampDay.new()
		day.with_merchant = true      # pazar tüccarı (Y yolu: keçi, yüzük, mektup → kaftan)
		add_child(day)
		day.meydan_doldur()
		day.goat.chase = player
		_yol_nobeti()
	else:
		city = ByzCity.new()
		city.with_cell = true         # zindan hücresi (6b.3 ve 4b.3)
		add_child(city)
		set_meta("ambience", "amb_city_day")     # şehir: uzak kalabalık ve kuşlar (ordugâhın at ve bağrışı değil)
		set_meta("music", "byzantium")           # sahne değişiminde Audio ordugâh müziğini çalıyordu
		set_meta("steps", "stone")               # Bizans sokakları taş (çimen adımı çalıyordu)
		city.niko.look_target = player
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.autotest and GameState.autotest_variant == "byzyuru":
		_tasima10_yuru()
		return
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## TAŞIMA-10 =byzyuru: gerçek Player botu martı kovalamacasının sur tarafındaki yolu (cadde → çamaşır ipi → meydan →
## tabela → sur yolundaki fıçı → Giustiniani'nin masası) ve kapı; eski ve yeni sette aynı noktalar (pazar tezgâhları
## arasında bot ileri tuşuyla dolanamıyor: iki sette de; pazar sur dışı, bu ölçüye girmez)
func _tasima10_yuru() -> void:
	var BOT := load("res://tests/_ist/tasima9_bot.gd")
	var bacak: Array = [
		["cadde", Vector3(2.5, 0.0, 4.0), 0.0],
		["camasir_ipi", Vector3(2.5, 0.0, 1.0), 0.0],
		["meydan_cesme", Vector3(2.5, 0.0, -13.7), 0.0],
		["tabela", Vector3(8.0, 0.0, -16.5), 0.0],
		["sur_yolu_fici", Vector3(15.0, 0.0, -13.0), 0.0],
		["giust", ByzCity.GIUST_POS + Vector3(-2.6, 0, 1.2), 0.0],
		["kapi_yolu", Vector3(22.0, 0.0, -2.0), 0.0],
		["kapi", ByzCity.EXIT_POS + Vector3(-2.6, 0, 0.0), 0.0],
	]
	if city.saray_kok != null:
		# G22: iki alan: iç mahallenin bacakları (kök ötelenmiş: sahne = iç yerel), sonra surdaki parça (sur çerçevesi)
		await BOT.yuru(self, player, hud, ByzCity.START + Vector3(0, 0.05, 0), bacak.slice(0, 4), "yeni_ic" if city.sur_yeni else "eski_ic")
		var sb: Array = []
		for b: Array in bacak.slice(4):
			sb.append([b[0], city.sur_global(b[1]), b[2]])
		sb[0][1] = city.sur_global(ByzCity.FICI_POS + Vector3(-1.2, 0.0, 1.4))
		await city.alan_gecis(city.sur_global(Vector3(ByzCity.BOLME_X + 2.0, 0.05, -14.0)))
		await BOT.yuru(self, player, hud, city.sur_global(Vector3(ByzCity.BOLME_X + 2.0, 0.05, -14.0)), sb, "yeni_sur" if city.sur_yeni else "eski_sur")
		return
	await BOT.yuru(self, player, hud, ByzCity.START + Vector3(0, 0.05, 0), bacak, "yeni" if city.sur_yeni else "eski")


func _process(_delta: float) -> void:
	if hud == null:
		return
	if branch == "6b":
		_process_roof()
		_process_space()
	elif _yoldas != null:
		_lutfi_yuru(_delta)
	hud.fez.motion = player.horizontal_speed() * 0.6
	if phase == "free" and not _busy and Input.is_action_just_pressed("fez"):
		var on: bool = not GameState.flags.get("fez", true)
		GameState.flags["fez"] = on
		hud.set_fez(on)
		_update_objective()
	# Mühürlü izinle kançılaryadan çıkınca martı kapar
	if branch == "6b" and _got_permit and not _chase and not _permit and not _busy and _outcome == "" \
			and _icte(player.global_position) and _ic_yerel(player.global_position).z > ByzCity.HALL_Z0 + 0.6:
		_gull_chase()


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	var title := "UI_CH6A_TITLE" if branch == "6a" else "UI_CH6B_TITLE"
	var sub := "UI_CH6A_SUB" if branch == "6a" else "UI_CH6B_SUB"
	hud.cover_override = "ch6a" if branch == "6a" else "ch6b"
	if branch != "6a":
		Audio.music("byzantium")
	await hud.card([[tr(title), 44, Color("f2e6c9")], [tr(sub), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	if branch == "6a":
		await _run_6a()
	else:
		await _run_6b()
	await _end_chapter()


# ---------------------------------------------------------------- 6a · ordugâh

func _run_6a() -> void:
	var kitchen: bool = GameState.chapter_outcomes.get(4, "") == "4a.3"
	player.global_position = CampDay.KITCHEN_SPAWN if kitchen else CampDay.SPAWN
	player.face(day.kadri.global_position + Vector3(0, 1.4, 0) if kitchen else Vector3(0, 3.0, CampDay.OTAG_POS.z))
	day.kadri.look_target = player
	day.lutfi.look_target = player
	day.urban.look_target = player
	day.merchant.look_target = player
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	if kitchen:
		# Bulaşıktan gelenler Kadri'yi zaten tanır: mutfak yolu açık
		_open["A"] = true
		_met["kadri"] = true
		await _say("SPK_KADRI", "D6A_KADRI_KITCHEN")
	await _t("D6A_T_01")
	if GameState.autotest:
		await _radio_call()
	phase = "free"
	Lore.scatter(self, branch)
	player.frozen = false
	_update_objective()
	if GameState.autotest:
		await _auto_6a()
	else:
		_radio_yolda(6.0)
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _otag_yolu()


## Otağ yolunun başındaki iki yeniçeri ve otağın çevresindeki yer kuralı
func _yol_nobeti() -> void:
	kapi = KapiNobeti.kur(day, player, {"yer": Vector3(0, 0, NOBET_Z), "yon": Vector3.BACK, "ara": 1.5})
	kapi.soz = _nobet_soz
	var y2 := [Yer.IZIN, Yer.IZIN]
	kural = YerKurali.kur(self, player, hud, {"taraf": "", "donem": "kusatma", "bolgeler": [Yer.yap("otag", "otag",
		func(p: Vector3) -> bool: return p.z < NOBET_Z - 0.6 and p.z > -88.0 and absf(p.x) < 40.0, 90,
		{"cikis": Vector3(0, 0, NOBET_Z + 7.0), "kural": {"sahip": "O", "O": y2, "B": y2, "": y2, "kagit": [], "kilik": false}})]})


## Yol kapalıyken durdurulan Tolga'ya nöbetçinin sözü: önce "Dur!", sonra nereye gitmesi gerektiği (fesliye Tercüman'ın çadırı)
func _nobet_soz(kez: int, kim: Person) -> void:
	if phase == "yol":
		return
	kim.emote("point")
	var fesli: bool = GameState.flags.get("fez", true)
	var k := "CL_BARK_J_HALT"
	if kez == 2:
		k = "DST_JAN_FEZ_1" if fesli else "DST_WARN_O_2"
	elif kez > 2:
		k = "DST_JAN_AGAIN_1"
	hud.bark("SPK_JANISSARY", k, 4.0, true)


## Yol açıldı: Tolga otağa kendisi yürür. Mutfaktan tepsiyle, topçudan çırak olarak gidene mızraklar önce çaprazlanır, sonra kalkar;
## Lütfi'yle gelende tercüman konuşur; kaftanlıyı kimse durdurmaz ("otağ yolunda kimse durdurmuyor").
func _otag_yolu() -> void:
	var route: String = GameState.flags.get("route", "A")
	phase = "yol"
	kural.gorev_izni(["otag"])
	match route:
		"A":
			day.kadri.look_target = player
			day.kadri.emote("point")
		"B":
			_yoldas = Pesinden.new(day.lutfi, 0.26)
			_yoldas.yakin_hiz = 2.6
			_yoldas.uzak_hiz = 5.4
			day.lutfi.look_target = null
		"C":
			day.urban.emote("wave")
		"Y":
			kapi.ac(false)
	hud.set_objective(tr("UI_OBJ6A_OTAG"), Vector3(0, 2.6, CampDay.OTAG_POS.z + 9.0))
	player.frozen = false
	if GameState.autotest:
		_auto_yol()
	var selam := false
	var bekle := -1.0
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var d := player.global_position.z - NOBET_Z
		if route == "Y" and not selam and d < 7.0:
			selam = true
			for g: Person in kapi.kisiler:
				g.emote("bow")
		elif not kapi.acik and kapi.kez > 0 and d < kapi.dur_m:
			# Mızraklar çaprazlandı: nöbetçi bakar, tanır, yol verir
			if bekle < 0.0:
				bekle = 1.5
				if route == "B" and day.lutfi.global_position.distance_to(player.global_position) < 6.0:
					day.lutfi.face_toward((kapi.kisiler[1] as Person).global_position)
					day.lutfi.emote("point")
				elif route != "B":
					kapi.kisiler[0].emote("nod")
			bekle -= get_process_delta_time()
			if bekle <= 0.0:
				kapi.ac()
		if player.global_position.z < NOBET_Z - 1.5:
			break
	var road_key := "D6A_T_ROAD_" + route
	# Leblebi verilmediyse (çakmakla ya da mutfak yoluyla) tepsi leblebi değildir
	if route == "A" and not GameState.flags.get("leblebi_given", false):
		road_key = "D6A_T_ROAD_A_FIRE"
	elif route == "Y" and not GameState.flags.get("fez", true) and tr("D6A_T_ROAD_Y_NOFEZ") != "D6A_T_ROAD_Y_NOFEZ":
		road_key = "D6A_T_ROAD_Y_NOFEZ"
	await hud.say_chain([["SPK_TOLGA", road_key]])      # yürürken düşünür: söz oyuncuyu durdurmaz
	while player.global_position.z > VARIS_Z and not _instant():
		await get_tree().process_frame
	phase = "done"


## Bot gerçek yoldan geçer: nöbetçinin önü, mızraklar kalkınca yolun içi
func _auto_yol() -> void:
	player.global_position = Vector3(0.0, 0.05, NOBET_Z + 3.4)
	player.face(CampDay.OTAG_POS + Vector3(0, 3.0, 0))
	var t := 0.0
	while not kapi.acik and t < 12.0:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		t += get_process_delta_time()
	if not kapi.acik:
		printerr("AUTOTEST: otağ yolunun nöbeti yol vermedi")
	player.global_position = Vector3(0.0, 0.05, NOBET_Z - 3.0)


## Lütfi oyuncunun sağ önünde yürür (Pesinden: zemine basar, çadırların içinden geçmez); durunca ona döner
func _lutfi_yuru(delta: float) -> void:
	if get_tree().paused or not is_instance_valid(day.lutfi) or phase == "done":
		return
	var l := day.lutfi
	var once := l.global_position
	var b := player.global_transform.basis
	var on := Vector3(-b.z.x, 0, -b.z.z).normalized()
	var hedef := player.global_position + Vector3(b.x.x, 0, b.x.z).normalized() * 1.15 + on * 0.9
	_yoldas.adim(delta, player, hedef, 0.55)
	var y := l.global_position - once
	y.y = 0.0
	if y.length() > 0.2 * delta:
		l.rotation.y = lerp_angle(l.rotation.y, atan2(y.x, y.z), clampf(delta * 7.0, 0.0, 1.0))
	elif not l.is_busy():
		var o := player.global_position - l.global_position
		l.rotation.y = lerp_angle(l.rotation.y, atan2(o.x, o.z), clampf(delta * 3.0, 0.0, 1.0))


## Telsiz oyuncu yoldayken çağırır (bölüm başında donuk dinleniyordu): kimseyle konuşmadığı ilk anda. Yalnız çağrı ve seçim
## durdurur, cevap yürürken söylenir
func _radio_yolda(sonra: float) -> void:
	await _wait(sonra)
	while is_inside_tree() and (_busy or player.frozen or phase != "free" or hud.chain_busy() or hud.line_open or get_tree().paused):
		await get_tree().process_frame
	if not is_inside_tree() or _outcome != "":
		return
	_busy = true
	player.frozen = true
	await _radio_call(true)


## Hikmet'in telsiz çağrısı (Bölüm 5'te frekans bulunduysa). ⏱ cevap ver / verme.
func _radio_call(yolda := false) -> void:
	var birak := func():
		if yolda:
			_busy = false
			player.frozen = false
	if GameState.chapter_outcomes.get(5, "5.1") == "5.4":
		birak.call()
		await _t("D6_T_RADIO_DEAD")
		return
	await _h("D6_H_CALL")      # "(Telsiz)": bip ve cızırtıyı hud çalar
	var c := await hud.choose(["UI_CH6_ANSWER", "UI_CH6_IGNORE"], 5.0, 0)
	birak.call()
	if c == 0:
		GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
		player.hand_gesture("ear", 2.4)
		await _t("D6_T_ANSWER" if branch == "6a" else "D6B_T_ANSWER")     # 6b: surların içinde, otağa gidilmiyor
		Audio.sfx("radio_static", -14.0, 0.9)
		await _h("D6_H_ANSWER" if branch == "6a" else "D6_H_ANSWER_6B")      # 6b'de Padişah'a gidilmiyor
	else:
		GameState.telsiz_bag = maxi(0, GameState.telsiz_bag - 1)
		await _h("D6_H_NO_ANSWER")
	hud.set_signal(GameState.telsiz_bag)


## 6a: yolu henüz açılmamış en yakın kapı (A Kadri, B Lütfi, C Urban); pazarın üç işi bittiyse tüccar
func _route_spot() -> Callable:
	return func():
		if _favors.size() >= 3:
			return day.merchant
		var open := _open_route()
		if open != "":
			return _npc_node(ROUTE_NPC[open])
		var best: Node3D = null
		var bd := INF
		for pair in [["A", "kadri"], ["B", "lutfi"], ["C", "urban"]]:
			if _open.has(pair[0]):
				continue
			var n := _npc_node(pair[1])
			if n and is_instance_valid(n):
				var d := player.global_position.distance_to(n.global_position)
				if d < bd:
					bd = d
					best = n
		return best


const ROUTE_NPC := {"A": "kadri", "B": "lutfi", "C": "urban"}


## Açılmış ama tamamlanmamış yol (A, B, C): hedef o kişiye döner. Birden çoksa en yakını.
func _open_route() -> String:
	var best := ""
	var bd := INF
	for r in ["A", "B", "C"]:
		var n := _npc_node(ROUTE_NPC[r]) if _open.has(r) else null
		if n and is_instance_valid(n):
			var d := player.global_position.distance_to(n.global_position)
			if d < bd:
				bd = d
				best = r
	return best


## Pazarın işleri: tüccar işleri saymadan önce yalnız tüccar, sonra kalan üç iş (keçi, yüzük, mektup) adlı işaretle.
func _market_spots() -> Array:
	if _favors.size() >= 3:
		return []
	if not _jobs_told:
		return [[func(): return day.merchant, tr("UI_OBJ6A_M_MERCHANT"), 1.6]]
	return [
		[func(): return null if _favors.has("goat") else day.goat, tr("UI_OBJ6A_M_GOAT"), 0.9],
		[func(): return null if _favors.has("ring") else day.ring_node, tr("UI_OBJ6A_M_RING"), 0.3],
		[func(): return null if _favors.has("letter") else day.letter_soldier, tr("UI_OBJ6A_M_LETTER"), 1.6]]


func _update_objective() -> void:
	if branch == "6a":
		# Bir yol açıldıysa hedef o kişiye döner ve ne eksikse onu söyler (eskiden işaret başka kapıya kayıyor, "✓" bitti
		# sanılıyordu; oysa fes şartı sağlanıp o kişiyle bir kez daha konuşmak gerekiyordu)
		var open := _open_route()
		if open != "" and _favors.size() < 3:
			var fez_on: bool = GameState.flags.get("fez", true)
			var key := "UI_OBJ6A_GO_" + open
			if (open == "A" and fez_on) or (open == "B" and not fez_on):
				key += "_FEZ"
			hud.set_objective(GameState.tr_pad(key), _route_spot())
			return
		var parts: Array = []
		for r in ["A", "B", "C"]:
			# "Kadri ✓": ✓ = yol açık. Baştaki "A: / B: / C:" yolun iç kodu: tuş sanılıyor, kolda "C:" "LT:" oluyordu
			parts.append(tr("UI_OBJ6A_" + r).trim_prefix(r + ": ") + (" ✓" if _open.has(r) else ""))
		if _favors.size() >= 3:
			parts.append(tr("UI_OBJ6A_Y_BACK"))
		else:
			parts.append(tr("UI_OBJ6A_Y") % _favors.size())
		var market := _market_spots()
		hud.set_objective(tr("UI_OBJ6A_YOL") % "  ·  ".join(parts), _route_spot(), 1.6, market,
			tr("UI_OBJ6A_M_MAIN") if not market.is_empty() else "")
		return
	# Kovalamaca her şeyden önce: Niko'yla konuşmadan izni alan oyuncu bütün kovalamacayı "Niko'yla konuş" yazısıyla,
	# süresiz ve işaretsiz oynuyordu
	if _chase:
		var t := tr("UI_OBJ6B_CHASE") % [_mistakes, MAX_MISTAKES]
		if _chase_left > 0.0:
			t += "  ·  ⏱ %d" % ceili(_chase_left)
		if GameState.has_item("chickpeas") and not _lured:
			t += "\n" + GameState.tr_pad("UI_OBJ6B_LURE")
		hud.set_objective(t, gull)
		return
	if not _permit and not _got_permit and not _met.has("niko"):
		# İlk iş: Niko. Hedef ve işaret olmadan oyuncu şehirde ne yapacağını bilmiyordu.
		hud.set_objective(tr("UI_OBJ6B_NIKO"), _npc_node("niko"))
		return
	if not _permit and not _got_permit:
		hud.set_objective(tr("UI_OBJ6B_THEO"), city.clerks[6])
	elif not _permit:
		# Mühürlü izin elde: kapıdan çık (martı kapıda bekliyor)
		hud.set_objective(tr("UI_OBJ6B_OUT"), Vector3(0, 1.4, ByzCity.HALL_Z0 + 1.0))
	elif not _giust_done:
		hud.set_objective(tr("UI_OBJ6B_GIUST"), _npc_node("giustiniani"))
	elif not _emperor_done:
		hud.set_objective(tr("UI_OBJ6B_EMPEROR"), _npc_node("emperor"))
	else:
		hud.set_objective(tr("UI_OBJ6B_EXIT"), hud.spot("exit"), 0.2)


## Bir karakterle konuş: eşya göster, yol sor ya da vazgeç. Otomatik testte seçim verilir.
func _talk(npc: String, auto_pick := -1) -> void:
	if _busy:
		return
	_busy = true
	player.frozen = true
	var node := _npc_node(npc)
	if node:
		player.face(node.global_position + Vector3(0, 1.45, 0))
	var spk: String = SPEAKERS[npc]
	var key: String = NPC_KEYS[npc]
	if not _met.has(npc):
		_met[npc] = true
		GameState.meet(npc)
		await _say(spk, "D6_%s_HELLO" % key)
	# Açık yolu tamamlama kontrolü (fes şartı)
	_fez_blocked = false
	if await _try_complete(npc):
		_busy = false
		return
	if _fez_blocked:
		# Fes şartı tutmadı: eşya menüsü açılmaz, replik ikinci kez söylenmez; oyuncu fesi değiştirip yeniden konuşur
		_update_objective()
		player.frozen = false
		_busy = false
		return
	var keys: Array = []
	for id in GameState.bag:
		keys.append(Items.name_key(id))
	keys.append("UI_CH6_ASK")
	keys.append("UI_CH4_NOTHING")
	var c := await hud.choose(keys, 0.0, auto_pick if auto_pick >= 0 else keys.size() - 1)
	if c >= 0 and c < GameState.bag.size():
		await _give(npc, GameState.bag[c])
	elif c == GameState.bag.size():
		await _say(spk, "D6_%s_ASK" % key)
	if await _try_complete(npc):
		_busy = false      # yol tamamlandı: oyuncu otağ yolunda, hedef yazısı ve denetim geri açılmaz
		return
	_update_objective()
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


func _npc_node(npc: String) -> Node3D:
	if day:
		match npc:
			"kadri": return day.kadri
			"lutfi": return day.lutfi
			"urban": return day.urban
			"candarli": return day.candarli
			"merchant": return day.merchant
	if city:
		match npc:
			"niko": return city.niko
			"giustiniani": return city.giustiniani
			"emperor": return city.emperor
	return null


## Eldeki eşyayı doğrudan bir karaktere göstermek (sağ tık): menüdeki "göster" ile aynı etki.
func _on_item_used(target: String, item: String) -> bool:
	if not SPEAKERS.has(target) or not NPC_KEYS.has(target) or _busy or phase != "free" or _chase:
		return false
	# Konuşmadaki kapılar burada da geçerli: izinsiz Giustiniani, Giustiniani'den önce İmparator eşya almaz
	if target == "giustiniani" and not _permit:
		hud.bark("SPK_GIUST", "D6_GIUST_NO_PERMIT", 3.0)
		return true
	if target == "emperor" and not _giust_done:
		hud.bark("SPK_NIKO", "D6B_N_NOT_YET", 3.0)
		return true
	if target == "emperor" and not _emperor_done:
		_emperor()      # önce huzur: eşya gösterildikten sonra "yolunu mu kaybettin, yabancı?" diye karşılıyordu
		return true
	_busy = true
	player.frozen = true
	var node := _npc_node(target)
	if node:
		player.face(node.global_position + Vector3(0, 1.45, 0))
	# Tanışma burada da olur: E'den önce eşya gösterilen kişi sonraki konuşmada Tolga'yı ilk kez görüyormuş gibi
	# karşılıyordu ("Mutfağıma kim girdi?", ardından önlük). Niko dışarıda: onun kaydı hedef sırasını yönetir.
	if target in ["kadri", "lutfi", "urban", "giustiniani"] and not _met.has(target):
		_met[target] = true
		if target != "giustiniani":
			GameState.meet(target)
		await _say(SPEAKERS[target], "D6_%s_HELLO" % NPC_KEYS[target])
	await _give(target, item)
	if await _try_complete(target):
		_busy = false
		return true
	_update_objective()
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false
	return true


## Eşya göster: tepki ve etkisi.
func _give(npc: String, item: String) -> void:
	var shown: Dictionary = GameState.flags.get("shown", {})
	if not shown.has(npc):
		shown[npc] = []
	var first: bool = not item in shown[npc]      # aynı eşya aynı kişiye ikinci kez gösterilince bir şey harcanmaz
	if first:
		shown[npc].append(item)
	GameState.flags["shown"] = shown
	var spk: String = SPEAKERS[npc]
	var key := "D6_%s_%s" % [NPC_KEYS[npc], ITEM_KEY[item]]
	if npc == "niko":
		key = "D4B_NIKO_" + ITEM_KEY[item]
	if tr(key) == key:
		key = "REACT_GENERIC"      # tepkisi yazılmamış eşya: ham anahtar ekrana çıkmasın
	# Giden eşya karşıdakinin eline geçer ve repliği boyunca orada durur; yalnız gösterilen Tolga'nın elinde kalır
	var holder: Person = null
	var lent := [npc, item] in LENDS
	if (first and [npc, item] in COSTS) or lent:
		holder = await _hand_to(npc, item)
	else:
		player.show_prop(item, 2.2)
	await _say(spk, key)
	var tk := key + "_T"
	if tr(tk) != tk:
		await _t(tk)
	var tk2 := key + "_2"
	if tr(tk2) != tk2:
		await _say(spk, tk2)
	if holder and is_instance_valid(holder):
		holder.release_item()
		if lent:
			player.show_prop(item, 1.2)      # ödünç: İmparator içer/okur, sonra geri verir
	Quests.menuden(hud, npc, item)      # menüden ikram görevlere sayılmıyordu (sağ tıkta zaten sayılmıştır, ikinci kez sayılmaz)
	if first:
		_item_cost(npc, item)
	match npc:
		"kadri":
			GameState.meet("kadri")          # 12B: Kadri'yi tanıyan onu anar (6a.4 termos takasında tanışılıyordu)
			if item == "chickpeas":
				_open["A"] = true
				GameState.flags["leblebi_given"] = true
				GameState.paradox += 10
			elif item == "lighter":
				_open["A"] = true
			elif item == "thermos":
				# Takas: termos Kadri'de kalır, kaftan elden Tolga'ya geçer ve giyilir
				GameState.flags["kaftan_src"] = "kadri"      # Bölüm 9'da Paşa kaftanın nereden geldiğini bilir
				await _take_from(day.kadri, _kaftan_model(), "kaftan")
				await _wear_kaftan()
				await _complete("Y")
		"lutfi":
			if item in ["book", "thermos", "cologne"]:
				_open["B"] = true
				if item == "book":
					GameState.paradox += 5
		"urban":
			if item in ["phone", "lighter", "cube", "tape"]:
				_open["C"] = true
			if item == "phone":
				GameState.paradox += 5
			if item == "tape":
				GameState.flags["cannon_taped"] = true
				GameState.paradox += 20
				_tape_cannon()
			if item == "cube":
				GameState.flags["urban_friend"] = true
		"niko":
			if item == "chickpeas":
				GameState.flags["niko_friend"] = true
		"giustiniani", "emperor":
			# İmparator leblebiyi kendisi yer (Niko tatmaz: 10H'de Niko leblebiyi yalnız kendisi tattıysa bilir)
			if npc == "emperor" and item == "chickpeas":
				GameState.paradox += 5


## Gösterilen eşyadan ne gitti (docs/BRANCHING_V2.md): Kadri bir avuç leblebiyi Sultan'ın sofrasına ayırır, termosu
## kaftanla takas eder (termos artık Kadri'de); Lütfi bir fıs kolonya, bir bardak çay ister; Urban'ın topuna bir şerit
## bant gider; Niko ile İmparator birer avuç leblebi yer; Giustiniani çakmağı alır ("Ama alırım": 20'de topçuları onunla
## fitil yakar, 26'da yaralanırsa geri verir). Urban da çakmağı fitil kutusu diye cebine atar (10B'de fitili onunla
## yakar, 20o'da Tolga'ya gösterir).
## Ödünç verilip geri alınan (eşya elden ele geçer, harcanmaz): İmparator termostan bir yudum alır, kitabı karıştırır
## (yalnız Tolga'nın elinde gösteriliyordu; "(Bir yudum alır)" İmparator'un elinde boşluğa oynuyordu)
const LENDS := [["emperor", "thermos"], ["emperor", "book"]]
const COSTS := [["kadri", "chickpeas"], ["kadri", "thermos"], ["lutfi", "cologne"], ["lutfi", "thermos"], ["urban", "tape"],
	["niko", "chickpeas"], ["emperor", "chickpeas"], ["giustiniani", "lighter"], ["urban", "lighter"]]

func _item_cost(npc: String, item: String) -> void:
	match [npc, item]:
		["kadri", "chickpeas"]: GameState.spend("chickpeas", "kadri_leb_6a")
		["kadri", "thermos"]: GameState.give("thermos", "kadri", "thermos_kadri_6a")
		["lutfi", "cologne"]: GameState.spend("cologne", "lutfi_cologne_6a")
		["lutfi", "thermos"]: GameState.spend("thermos", "lutfi_tea_6a")
		["urban", "tape"]: GameState.spend("tape", "urban_cannon_6a")
		["niko", "chickpeas"]: GameState.spend("chickpeas", "niko_leb_6b")
		["emperor", "chickpeas"]: GameState.spend("chickpeas", "emperor_leb_6b")
		["giustiniani", "lighter"]: GameState.give("lighter", "giustiniani", "lighter_giust_6b")    # "Ama alırım."
		["urban", "lighter"]: GameState.give("lighter", "urban", "lighter_urban_6a")             # "Fitil kutusu, bende kalsın."


func _tape_cannon() -> void:
	var crack := day.cannon.get_node_or_null("Crack")
	if crack:
		preload("res://scripts/level/top_bandi.gd").sar(day.cannon, crack)      # öbür bölümlerdeki bandın aynısı (düz levhaydı)


## Açık bir yolu tamamla. Fes şartı: mutfak fessiz, tercüman fesli.
func _try_complete(npc: String) -> bool:
	if _outcome != "":
		return true      # bölümün yolu belli oldu (Kadri'ye termos → kaftan): mutfak sahnesi bir de otağ yolunda oynamasın
	var fez_on: bool = GameState.flags.get("fez", true)
	match npc:
		"kadri":
			if _open.has("A"):
				if fez_on:
					await _say("SPK_KADRI", "D6_KADRI_FEZ_OFF")
					_fez_blocked = true
					return false
				await _say("SPK_KADRI", _kadri_done_key())
				# "Önlüğü giy, tepsiyi al": önlük elden geçer, tepsi Tolga'nın elinde otağ yoluna gider
				day.kadri.set_activity("")      # satırı tezgâha bırakır: önlüğü ve tepsiyi satırla birlikte uzatıyordu
				await _take_from(day.kadri, _apron_model(), "apron")
				await _carry_tray()
				await _complete("A")
				return true
		"lutfi":
			if _open.has("B"):
				if not fez_on:
					await _say("SPK_LUTFI", "D6_LUTFI_FEZ_ON")
					_fez_blocked = true
					return false
				await _say("SPK_LUTFI", "D6_LUTFI_DONE")
				await _complete("B")
				return true
		"urban":
			if _open.has("C"):
				await _say("SPK_URBAN", "D6_URBAN_DONE")
				await _complete("C")
				return true
	return false


## Mutfak ya da tercüman: Kadri hangi tamamlama repliğini söylesin? Leblebi verildiyse tepsi; çakmak gösterildiyse
## ocak; hiçbiri yoksa (mutfak yolu, 4a.3) bulaşığı bitirme repliği. Çakmak hiç gösterilmediyse "ocağı yakan" denmez.
func _kadri_done_key() -> String:
	if GameState.flags.get("leblebi_given", false):
		return "D6_KADRI_DONE"
	if "lighter" in GameState.flags.get("shown", {}).get("kadri", []):
		return "D6_KADRI_DONE_FIRE"
	return "D6_KADRI_DONE_KITCHEN"


## Pazar tüccarı (Y yolu): keçi, yüzük ve mektup bitince kaftanı kendisi verir. Üçü bitmeden işleri anlatır.
func _merchant() -> void:
	if _busy or phase != "free":
		return
	_busy = true
	player.frozen = true
	player.face(day.merchant.global_position + Vector3(0, 1.45, 0))
	if _favors.size() < 3:
		# İşler bir kez sayılır: keçi yanına getirildikten sonra "Keçim kaçtı" demesin. Hiç duymamış oyuncu (keçi hâlâ
		# kayıpsa) kaftan teklifini kaçırmaz; öteki durumda başıyla onaylar, kalan işler işaretle görünür.
		if _favors.is_empty() or (not _jobs_told and not _favors.has("goat")):
			await _say("SPK_MERCHANT", "D6A_M_JOBS")
		else:
			day.merchant.emote("nod")
			await _wait(0.9)
		_jobs_told = true
		_update_objective()
	else:
		await _say("SPK_MERCHANT", "D6A_M_KAFTAN")
		GameState.flags["kaftan_src"] = "merchant"
		await _take_from(day.merchant, _kaftan_model(), "kaftan")
		await _wear_kaftan()
		await _t("D6A_T_KAFTAN")
		await _complete("Y")
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


func _favor(id: String) -> void:
	if _busy or _favors.has(id) or _outcome != "":
		return
	_busy = true
	player.frozen = true
	match id:
		"goat":
			day.goat.caught = true
			day.goat.goturulen = true      # sekmenin ortasında yakalandıysa yere iner, götürülürken yürür
			GameState.flags["goat_caught"] = true
			player.face(day.goat.global_position + Vector3(0, 0.5, 0))
			await player.reach_grab(day.goat.global_position + Vector3(0, 0.75, 0.3))     # boynuzundan tutar
			Audio.sfx("goat", -6.0)
			player.shake(0.15)
			await _t("D6A_T_GOAT")
			player.release_grab()
			await _lead_goat()
		"ring":
			player.face(day.ring_node.global_position)
			await player.reach_grab(day.ring_node.global_position)
			day.ring_node.visible = false
			player.release_grab()
			player.show_prop("ring", 2.6)
			await _t("D6A_T_RING")
		"letter":
			player.face(day.letter_soldier.global_position + Vector3(0, 1.5, 0))
			await _say("SPK_SOLDIER", "D6A_S_LETTER")
			var c := await hud.choose(["UI_CH6A_LETTER_1", "UI_CH6A_LETTER_2", "UI_CH6A_LETTER_3"], 0.0, 0)
			# Tolga yazar: kâğıt elde, öteki el kalemle gider gelir; sonra mektup askere geçer
			player.show_prop("letter", 2.4)
			player.hand_gesture("write", 2.0)
			Audio.sfx("paper_tear", -16.0, 1.4)
			await _wait(1.6)
			var sheet := _letter_model()
			sheet.scale = Vector3.ONE * 0.8
			await _pass_to(day.letter_soldier, sheet)
			await _say("SPK_SOLDIER", "D6A_S_LETTER_R%d" % (clampi(c, 0, 2) + 1))
			_release(day.letter_soldier)
			# Annenin cevabı (Bölüm 7, 9) Tolga'nın yazdığına göre gelir
			GameState.flags["letter_written"] = true
			GameState.flags["letter_choice"] = clampi(c, 0, 2)
	_favors[id] = true
	_update_objective()
	if _favors.size() >= 3:
		await _t("D6A_T_THREE")     # kaftan tüccardan: önce ona dönülecek (_merchant)
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


func _candarli() -> void:
	if _busy or GameState.flags.has("candarli_met"):
		return
	_busy = true
	player.frozen = true
	GameState.flags["candarli_met"] = true
	player.face(day.candarli.global_position + Vector3(0, 1.45, 0))
	await _say("SPK_CANDARLI", "D6A_C_01")
	await _t("D6A_T_C_02")
	await _say("SPK_CANDARLI", "D6A_C_03")
	var pick := 0 if GameState.autotest_variant == "letter" else 1
	var c := await hud.choose(["UI_CH6A_TAKE_LETTER", "UI_CH6A_REFUSE_LETTER"], 0.0, pick)
	if c == 0:
		GameState.flags["candarli_letter"] = true
		GameState.paradox += 10
		await _take_from(day.candarli, _letter_model(), "letter")
		await _say("SPK_CANDARLI", "D6A_C_TAKEN")
		await _t("D6A_T_C_TAKEN")
	else:
		await _say("SPK_CANDARLI", "D6A_C_REFUSED")
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


## Yol tamamlandı: gerisini oyuncu yürür (_otag_yolu).
func _complete(route: String) -> void:
	if _outcome != "":
		return
	_outcome = {"A": "6a.1", "B": "6a.2", "C": "6a.3", "Y": "6a.4"}[route]
	GameState.flags["route"] = route
	phase = "yol"
	hud.set_objective("")


## Bot konuşulacak kişinin önüne konur: önce yüzünün baktığı yön, olmazsa oyuncudan yana ya da yanları; aradaki
## yol duvarsız olmalı (eskiden oyuncudan yana konup Urban'ın atölye duvarının arkasında kalıyordu).
func _auto_stand_near(n: Node3D) -> void:
	var base := Vector3(n.global_position.x, 0.05, n.global_position.z)
	var fwd := n.global_transform.basis.z
	fwd.y = 0.0
	var away := player.global_position - n.global_position
	away.y = 0.0
	var dirs: Array = [fwd, away, fwd.rotated(Vector3.UP, 0.8), fwd.rotated(Vector3.UP, -0.8), fwd.rotated(Vector3.UP, 1.6),
		fwd.rotated(Vector3.UP, -1.6)]
	var space := get_world_3d().direct_space_state
	var head := n.global_position + Vector3(0, 1.4, 0)
	var pick := base + Vector3(0, 0, 1.7)
	for d: Vector3 in dirs:
		if d.length() < 0.1:
			continue
		var p := base + d.normalized() * 1.7
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), head)
		var down := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p + Vector3(0, -0.5, 0))
		var hit := space.intersect_ray(q)
		var floor_hit := space.intersect_ray(down)
		if (hit.is_empty() or hit.get("collider") == n or n.is_ancestor_of(hit.get("collider"))) \
				and not floor_hit.is_empty() and floor_hit["position"].y < 0.4:
			pick = p
			break
	player.global_position = pick
	player.face(n.global_position + Vector3(0, 1.2, 0))


func _auto_6a() -> void:
	var v := GameState.autotest_variant
	var bag := GameState.bag
	# Çantasında mutfak yolunu açacak eşya (leblebi, çakmak) olmayan oyuncu iyilik yolundan gider (rastgele çantalı
	# test, tests/fuzz_run.sh: bot leblebisiz Kadri'nin önünde sonsuza dek bekliyordu)
	if v == "" and bag.find("chickpeas") < 0 and bag.find("lighter") < 0:
		v = "y"
	match v:
		"b":
			_auto_stand_near(day.lutfi)
			await _talk("lutfi", bag.find("cologne"))
		"c":
			_auto_stand_near(day.urban)
			await _talk("urban", bag.find("phone"))
		"y":
			# Bot her işin yanına yürümüş gibi durur (çekimde konuşan ve tutulan şey kadrajda olsun)
			for f in ["goat", "ring", "letter"]:
				var at: Node3D = {"goat": day.goat, "ring": day.ring_node, "letter": day.letter_soldier}[f]
				_auto_stand_near(at)
				await _favor(f)
			_auto_stand_near(day.merchant)
			await _merchant()      # kaftan: tüccara dönülünce Y tamamlanır
		_:
			if v == "letter":
				_auto_stand_near(day.candarli)
				await _candarli()
			if GameState.chapter_outcomes.get(4, "") != "4a.3":
				_auto_stand_near(day.kadri)
			GameState.flags["fez"] = true
			await _talk("kadri", bag.find("chickpeas") if bag.has("chickpeas") else bag.find("lighter"))
			GameState.flags["fez"] = false
			hud.set_fez(false)
			await _talk("kadri")


# ---------------------------------------------------------------- 6b · surların içi

func _run_6b() -> void:
	var cell: bool = GameState.chapter_outcomes.get(4, "") == "4b.3"
	player.global_position = ByzCity.CELL_START if cell else ByzCity.START
	if cell:
		city.niko.position = ByzCity.NIKO_CELL     # Niko parmaklığın önünde: "Kalk" derken yanındadır
	player.face(city.niko.global_position + Vector3(0, 1.5, 0))
	if GameState.flags.get("sinerji", false):
		sinerji = Chicken.new()
		city.add_child(sinerji)
		sinerji.global_position = player.global_position + Vector3(0.8, 0, 1.0)
		sinerji.follow = player
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	if cell:
		await _say("SPK_NIKO", "D6B_N_CELL_MORNING")
	if GameState.autotest:
		await _t("D6B_T_01")
		if not cell:
			await _t("D6B_T_01_NIGHT")      # 4b.1/4b.2: gece kapıdan girilmişti, sabaha kadar nerede olunduğu söylenmiyordu
		await _radio_call()
	# Niko kançılaryanın önünde bekler
	phase = "free"
	# Serbest tırmanma: cadde boyunca evlerin duvarları ve çatıları (sınır: iki ev sırası)
	player.enable_climb(ROOF_BOUNDS)
	_vistas()
	Lore.scatter(self, branch, ROOF_PAGES)
	player.frozen = false
	_update_objective()
	if GameState.autotest:
		hud.bark("SPK_NIKO", "D6B_N_CALL", 4.0)
		await _auto_6b()
	else:
		# İç konuşma sokağa bakarken; telsiz oyuncu yoldayken gelir (24 sn donuktu)
		hud.say_chain([["SPK_TOLGA", "D6B_T_01"]] if cell else [["SPK_TOLGA", "D6B_T_01"], ["SPK_TOLGA", "D6B_T_01_NIGHT"]])
		_niko_cagir()
		_radio_yolda(20.0)
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame


func _niko_cagir() -> void:
	await hud.soz_bitsin()
	if is_inside_tree() and phase == "free" and not _busy:
		hud.bark("SPK_NIKO", "D6B_N_CALL", 4.0)


var vistas_seen := 0
var _roof_joke := false


func _vistas() -> void:
	for i in VISTAS.size():
		var v: Array = VISTAS[i]
		var hedef: Vector3 = v[1]
		# G22: "Kara surları" bakışı gerçek sura (bölünmüşte ~430 m ötede, surdaki parçanın kulesi)
		if i == 1 and city.saray_kok != null:
			hedef = city.sur_global(Vector3(34.0, 10.0, -14.0))
		# Ayasofya gerçek yerinde (v2'nin kökeni, ~1,3 km ötede): eski bileşik sahnenin noktasına, ~90° yana bakılıyordu
		if i == 0 and city.saray_kok != null and is_instance_valid(IstBaglama.kok):
			hedef = IstBaglama.kok.to_global(Vector3(IstGeo.OX, 45.0, IstGeo.OZ))
		var vs := Vista.make(self, "6b", i + 1, v[0], hedef, v[2])
		vs.seen.connect(_on_vista)


func _on_vista(_id: String) -> void:
	vistas_seen += 1
	await hud.card([[tr("UI_VISTA_FOUND") % [Vista.count("6b", VISTAS.size()), VISTAS.size()], 24, Color("ffd070")]], 1.6)
	hud.clear_card()


## Ses ortamı: kançılaryanın salonu ve zindan hücresi kapalı yer (dışarının yankısıyla çalıyordu)
var _space := ""
var _amb := "amb_city_day"
func _process_space() -> void:
	var ic := _icte(player.global_position)
	var p := _ic_yerel(player.global_position)
	var s := "outdoor"
	if ic and p.z < ByzCity.HALL_Z0:
		s = "hall"
	if ic and p.distance_to(ByzCity.CELL_START) < 3.5:
		s = "room"
	if s != _space:
		_space = s
		Audio.voice_space(s)
	# Kara surları (Giustiniani'nin masası): rüzgâr ve nöbetçiler; şehrin içinde kalabalık. G22: bölünmüşte surdaki parça
	var amb := "amb_wall_day" if ((p.x > 14.0) if city.saray_kok == null else not ic) else "amb_city_day"
	if amb != _amb:
		_amb = amb
		Audio.ambience(amb)


func _process_roof() -> void:
	# İlk kez çatıya çıkınca Nihat telsizden takılır
	# (surdaki parçanın sokağı da sahnede y ~7,5: orada çatı şakası yapılmaz, Niko 440 m uzakta)
	if not _roof_joke and phase == "free" and player.global_position.y > 5.5 and player.is_on_floor() and _icte(player.global_position):
		_roof_joke = true
		hud.bark("SPK_NIKO", "D6B_NK_ROOF", 4.5)     # Nihat henüz 1453'te değil; aşağıdan Niko bağırır


func _niko_talk(auto_pick := -1) -> void:
	if _busy or _chase:
		return
	_busy = true
	player.frozen = true
	player.face(city.niko.global_position + Vector3(0, 1.45, 0))
	if not _met.has("niko"):
		_met["niko"] = true
		if not _permit and not _got_permit:      # izin zaten alındıysa "Misafir İzni lazım" denmez
			await _say("SPK_NIKO", "D6B_N_PERMIT")
			_update_objective()
	var keys: Array = [] if _permit or _got_permit else ["UI_CH6B_HINT"]      # izin alındıktan sonra "hangi odada?" sorulmaz
	var ilk := keys.size()
	for id in GameState.bag:
		keys.append(Items.name_key(id))
	keys.append("UI_CH4_NOTHING")
	var c := await hud.choose(keys, 0.0, auto_pick if auto_pick >= 0 else keys.size() - 1)
	if c >= 0 and c < ilk:
		await _say("SPK_NIKO", "D6B_N_HINT")
	elif c >= ilk and c < ilk + GameState.bag.size():
		await _give("niko", GameState.bag[c - ilk])
	_update_objective()
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


## Memurlar: altısı bugün yalnız sayar (yortu); Theodoros (Η) tek mühürle izni verir.
func _clerk(i: int, _auto_pick := 0) -> void:
	if _busy or _permit or _got_permit or _outcome != "":
		return
	_busy = true
	player.frozen = true
	player.face(city.clerks[i].global_position + Vector3(0, 1.45, 0))
	if i != 6:
		await _say("SPK_CLERK", "D6B_C_FEAST")
	else:
		await _say("SPK_THEODOROS", "D6B_THEO_GRANT")
		await city.clerks[i].stamp()
		_got_permit = true
		player.show_prop("guest_pass", 2.6)     # mühürlü izin elde: martı birazdan bunu kapacak
		await _t("D6B_T_GOT_PERMIT")
	_update_objective()
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


# ---------------------------------------------------------------- martı kovalamacası

## Kapıda martı izni kapar; tünekten tüneğe kovalanır. Tünekte sabır süresi dolmadan yanına (REACH) varılamazsa
## kaçırma sayılır ve martı bir sonraki tüneğe geçer; üç kaçırmada surların üstünden uçar (6b.3). Leblebi atılırsa
## (yakınken) martı yere iner ve izni bırakır. Son tünek Giustiniani'nin sözleşme masası: orada yakalanır.
func _gull_chase() -> void:
	_chase = true
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	Audio.music("chase")
	gull = ThiefGull.new()
	city.add_child(gull)
	gull.global_position = Vector3(0.6, 7.45, ByzCity.HALL_Z0 + 1.4)
	gull.paper.visible = false
	var hand := player.global_position + Vector3(0, 1.3, 0) - player.global_transform.basis.z * 0.5
	player.face(gull.global_position)
	player.show_prop("guest_pass", 3.0)     # izin elde; martı elden kapar
	Audio.sfx("chicken", -6.0, 1.9)
	await gull.fly_to(hand, 12.0)
	player.drop_prop()
	gull.paper.visible = true
	_update_objective()
	gull.flying = true
	Audio.sfx("chicken", -4.0, 2.1)
	player.shake(0.3)
	gull.fly_to(_perch(0), 7.0)
	preload("res://scripts/ui/tutanak.gd").yaz("marti", 0.6)
	await _t("D6B_T_GULL")
	while gull.flying and gull.global_position.distance_to(player.global_position) < 4.0:
		await get_tree().process_frame      # martı yüzden uzaklaşmadan Niko konuşmasın (onu örtüyordu)
	await _say("SPK_NIKO", "D6B_N_GULL")
	if gull.flying:
		await gull.landed
	player.frozen = false
	_busy = false
	var i := 0
	while i < PERCHES.size():
		var last := i == PERCHES.size() - 1
		if i > 0:
			hud.bark("SPK_TOLGA", "D6B_T_CHASE_%d" % mini(i, 5), 3.0)
			if i == 4 and city.saray_kok != null:
				await _sura_gecis()
			else:
				await gull.fly_to(_perch(i), 7.0)
		_chase_left = PATIENCE[i]
		var reached := false
		var shown := -1
		while true:
			if get_tree().paused:
				await get_tree().process_frame      # duraklatma menüsünde tünek sabrı akmaz
				continue
			if GameState.autotest:
				_auto_chase_step(i)
			if _lured:
				break
			if _hdist(gull.global_position) < REACH and player.global_position.y > gull.global_position.y - 6.0:
				reached = true
				break
			if not last:
				_chase_left -= get_process_delta_time()
				if _chase_left <= 0.0:
					break
			if ceili(_chase_left) != shown:
				shown = ceili(_chase_left)
				_update_objective()
			await get_tree().process_frame
		_chase_left = 0.0
		if _lured:
			await _gull_lure()
			break
		if reached and last:
			await _gull_caught(true)
			break
		if not reached:
			_mistakes += 1
			Audio.sfx("chicken", -6.0, 2.2)
			_update_objective()      # yeni kaçırma sayısı hemen yazılır, eski son saniye ekranda kalmaz
			if _mistakes >= MAX_MISTAKES:
				await _gull_lost()
				break
			# Sabrı dolan martı hemen havalanır: söz bitene dek aynı tünekte duruyor, o arada yanına varan sayılmıyordu.
			# Kaçırma sözü bitene dek Tolga'nın başının üstünde döner, sonra uçuş sözüyle (D6B_T_CHASE_n) sıradaki tüneğe
			# gider. Beklenmeyince uçuş sözleri hud.bark sırasında birikiyor, 6 sn'yi aşan "Çamaşır ipine mi?" atılıyor,
			# "Surlara gidiyor!" sura geçtikten sonra söyleniyordu.
			var tolga := _mistakes % 2 == 1
			if i == 3 and city.saray_kok != null:
				# Sıradaki uçuş surlara (kararma): önce havalanıp uzaklaşır, söz bitince "Surlara gidiyor!" ile ikinci kol
				_sura_dogru(33.0 if tolga else 20.0)
				await hud.bark("SPK_TOLGA" if tolga else "SPK_NIKO", "D6B_T_MISS" if tolga else "D6B_N_MISS", 3.0)
				while gull.flying:
					await get_tree().process_frame
			else:
				gull.don(player.global_position)
				await hud.bark("SPK_TOLGA" if tolga else "SPK_NIKO", "D6B_T_MISS" if tolga else "D6B_N_MISS", 3.0)
		else:
			Audio.sfx("chicken", -8.0, 1.8)
			_update_objective()
		i += 1
	_chase = false
	if _outcome == "":      # izin gittiyse (6b.3) "Mühürlü izin elinde" yazısı görünmesin
		_update_objective()


## Leblebi boşa atılır (bir karaktere gösterilmez): yakındaki martı iner. Basış Player'dan önce burada tüketilir; yoksa
## Tolga aynı basışta leblebiyi hem atıyor hem yiyor ("Çıtır..."), martı sözü de onun bitmesini bekliyordu. Koşullar
## Player._item_input ve _use_held ile aynı.
func _input(event: InputEvent) -> void:
	if not _chase or _lured or _busy or gull == null or gull.flying or not event.is_action_pressed("use_item"):
		return
	if player.frozen or player.is_down or player.get("_item_busy") or player.get("_outfit_busy") or hud.is_bag_open():
		return
	if player.held_item() != "chickpeas" or player.focus_id != "" or _hdist(gull.global_position) >= 9.0:
		return
	if player.can_climb and player.traversal and player.traversal.wall_ahead():
		return      # duvara bakılıyorsa tık tırmanmanındır
	get_viewport().set_input_as_handled()
	_lured = true
	player.item_used.emit("", "chickpeas")      # çevredekiler tuhaf eşyaya yine bakar (StreetEye)
	player.hand_gesture("throw")
	_scatter_chickpeas()
	GameState.spend("chickpeas", "gull_leb_6b")


## Atılan leblebi: bir avuç tane elden yere saçılır (martı oraya iner), biraz sonra kaybolur.
func _scatter_chickpeas() -> void:
	var from := player.camera.global_transform * Vector3(0.05, -0.15, -0.5)
	var ground := player.global_position - player.global_transform.basis.z * 1.6
	for k in 7:
		var c := Props.ball(self, 0.018, Vector3.ZERO, Color("e2b85a"), Vector3.ONE, 5)
		c.global_position = from
		var to := ground + Vector3(randf_range(-0.35, 0.35), 0.02, randf_range(-0.35, 0.35))
		var mid := from.lerp(to, 0.5) + Vector3(0, 0.5, 0)
		var tw := create_tween()
		# taneler gövdeyle uçar, yere düşünce seker, yuvarlanır (EsyaFizik; aynı yere aynı sürede: 0,4 sn); olmazsa eski yay
		var ucus := (to - from) / 0.4 + Vector3.UP * 4.9 * 0.4
		if EsyaFizik.dusur(c, "tane", ucus, Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))):
			tw.tween_interval(0.4)
		else:
			tw.tween_property(c, "global_position", mid, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "global_position", to, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(6.0)
		tw.tween_callback(c.queue_free)
	Audio.sfx("paper_tear", -14.0, 1.5)


func _hdist(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


## Otomatik test: tünek başına ya kaçır (sabrı bitir) ya da yanına ışınlan.
func _auto_chase_step(i: int) -> void:
	var v := GameState.autotest_variant
	var miss := (v == "byzmistake" and i == 1) or (v == "byzfail" and i < 3)
	if miss and i < PERCHES.size() - 1:
		_chase_left = 0.0001
	else:
		var pq := _perch(i)
		var yer := city.ic_global(Vector3.ZERO).y if i < 4 else city.sur_global(Vector3.ZERO).y
		player.global_position = Vector3(pq.x + 1.0, yer + 0.05, pq.z + 1.5)


## G22: 3→4 geçişi (bölünmüş hub): "Surlara gidiyor!" çalarken martı yükselip sura doğru uzaklaşır, kararma; martı sur
## yolundaki su fıçısına (4. tünek) konar, oyuncu fıçıya ~11 m'de (bugünkü tabela→fıçı uzaklığı) surdaki parçada. Sabır
## kararma açılınca başlar (denge aynı). Yakalasa da kaçırsa da.
func _sura_gecis() -> void:
	await _sura_dogru(14.0)        # uçuş biter (tween sürerse martı fıçıdan uzaklaşırdı), sonra kararma
	var dur := player.frozen
	player.frozen = true
	await hud.fade_to(1.0, 0.6)
	var f := _perch(4)
	gull.global_position = f
	var yer := city.sur_global(ByzCity.FICI_POS + Vector3(-1.5, 0.05, 10.9))
	_tirmanma(yer)
	player.global_position = yer
	player.face(f + Vector3(0, 0.3, 0))
	if sinerji:
		sinerji.global_position = yer + Vector3(0.8, 0, 1.0)
	await city.alan_gecis(yer)
	await hud.fade_to(0.0, 0.6)
	player.frozen = dur


## Martı bulunduğu yerden sura doğru yükselip uz metre uzaklaşır
func _sura_dogru(uz: float) -> void:
	var g0 := gull.global_position
	var dis := (city.sur_global(Vector3(30.0, 0, -14.0)) - g0)
	dis.y = 0.0
	await gull.fly_to(g0 + dis.normalized() * uz + Vector3(0, 9.0, 0), 7.0)


## Serbest tırmanma yalnız iç mahallede. Çatı sınırı (Traversal._keep_inside) sahne y'si 1,5'in üstünde uygulanıyor; surdaki
## parçanın zemini ~7,5 m'de olduğu için oraya geçen oyuncu her seferinde 440 m gerideki caddeye geri atılıyordu (martı,
## Giustiniani ve çıkış kapısı ulaşılmaz kalıyordu; bot her karede ışınlandığı için görmüyordu).
func _tirmanma(yer: Vector3) -> void:
	if _icte(yer):
		player.enable_climb(ROOF_BOUNDS)
	else:
		player.disable_climb()
		# Nefes halkasını yalnız Traversal güncelliyor: tırmanma kapanınca yarım halka ekranda takılı kalıyordu
		hud.set_stamina(1.0, false, false)


## G22: hedef öteki alanda: kararma + yerleştirme (10h kalıbı), v2 arazi çarpışması yeni yerde, kısa bekleme
func _alana_git(yer: Vector3, bak: Vector3) -> void:
	var dur := player.frozen
	player.frozen = true
	await hud.fade_to(1.0, 0.6)
	_tirmanma(yer)
	player.global_position = yer
	player.face(bak + Vector3(0, 1.4, 0))
	if sinerji:
		sinerji.global_position = yer + Vector3(0.8, 0, 1.0)
	await city.alan_gecis(yer)
	await hud.fade_to(0.0, 0.6)
	player.frozen = dur


func _gull_lure() -> void:
	_busy = true
	player.frozen = true
	await _t("D6B_T_LURE")
	var ground := player.global_position - player.global_transform.basis.z * 1.6
	ground.y = player.global_position.y
	player.face(ground)
	await gull.fly_to(ground, 9.0)
	await _gull_caught(false)
	# G22: leblebiyle iç mahallede yakalandı: hedef (Giustiniani) ~430 m ötede, surdaki parçada → kararma
	if city.saray_kok != null and _icte(player.global_position):
		await _alana_git(city.sur_global(ByzCity.GIUST_POS + Vector3(-3.2, 0.05, 1.6)), city.giustiniani.global_position)


## Martı izni bırakır; kâğıt alınır. Masada yakalandıysa Giustiniani konuşmaya başlar.
func _gull_caught(at_table: bool) -> void:
	_busy = true
	player.frozen = true
	_chase = false
	hud.set_objective("")      # izin yerden alınana dek yazı yok ("kançılaryadan çık" görünüyordu); _permit_done yenisini yazar
	Audio.music("byzantium")   # kovalamaca müziği masadaki konuşma boyunca sürüyordu
	var pp := gull.drop_paper(player.global_position.y, at_table)
	Audio.sfx("chicken", -6.0, 2.0)
	_gull_leave(Vector3(-40, 30, -60) if city.saray_kok == null else gull.global_position + Vector3(-40, 28, -46))
	if is_instance_valid(pp):
		player.face(pp.global_position)                    # düşen izne bakılır (kamera gökyüzünde kalıyordu)
		await player.reach_grab(pp.global_position)      # yere düşen izin alınır
	await _wait(0.6)
	player.release_grab()
	if is_instance_valid(pp):
		pp.queue_free()
	Audio.sfx("newspaper", -8.0)
	player.show_prop("guest_pass", 2.2)
	await _t("D6B_T_CAUGHT")
	await _permit_done()
	if at_table:
		player.face(city.giustiniani.global_position + Vector3(0, 1.45, 0))     # kamera gökyüzünde kalıyordu
		await _say("SPK_GIUST", "D6B_G_GULL")
	player.frozen = false
	_busy = false
	if at_table:
		await _giust()


func _gull_leave(to: Vector3) -> void:
	var g := gull
	gull = null
	await g.fly_to(to, 12.0)
	g.queue_free()


func _gull_lost() -> void:
	_busy = true
	player.frozen = true
	player.face(gull.global_position)
	_gull_leave(Vector3(46, 26, -14) if city.saray_kok == null else city.sur_global(Vector3(46, 26, -14)))
	await _t("D6B_T_LOST")
	await _labyrinth_fail()
	_busy = false


func _permit_done() -> void:
	_permit = true
	# Theodoros'un tek mühürlü Misafir İzni Tolga'nın cebinde kalır (Aziz Yorgi yortusu, bugün): kuşatmada Bizans
	# nöbetçilerine gösterilir (docs/BRANCHING_V2.md §4)
	GameState.pocket_add("guest_pass", "permit_6b")
	_outcome = ""
	GameState.flags["labyrinth_mistakes"] = _mistakes
	_update_objective()


## Oyuncu bulunduğu parçanın zemininden yüksekte mi (çatı, saçak)
func _catida() -> bool:
	var yer := city.ic_global(Vector3.ZERO) if _icte(player.global_position) else city.sur_global(Vector3.ZERO)
	return player.global_position.y - yer.y > 1.5


## Caddede, çatıdaki oyuncunun gözünden görünen boş bir yer (yoksa INF)
func _sokakta_gorunen() -> Vector3:
	if not _icte(player.global_position):
		return Vector3.INF
	var sp := get_world_3d().direct_space_state
	var goz := player.camera.global_position
	var z := _ic_yerel(player.global_position).z
	for dz: float in [0.0, 2.5, -2.5, 5.0, -5.0, 8.0, -8.0]:
		for x: float in [2.0, -2.0, 0.6, -0.6]:
			var g := city.ic_global(Vector3(x, 0.0, clampf(z + dz, -12.0, 13.0)))
			var q := PhysicsRayQueryParameters3D.create(goz, g + Vector3(0, 1.5, 0))
			q.exclude = [player.get_rid()]
			var alt := sp.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 2.0, 0), g + Vector3(0, -0.6, 0)))
			if sp.intersect_ray(q).is_empty() and not alt.is_empty() and absf((alt["position"] as Vector3).y - g.y) < 0.3:
				return alt["position"]
	return Vector3.INF


func _labyrinth_fail() -> void:
	_outcome = "6b.3"
	phase = "done"
	player.frozen = true
	_chase = false
	hud.set_objective("")
	# İzinsiz yabancı: sur yolundaki muhafız yakalar
	var guard := Person.new({"coat": Color("7a2a24"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "beard": true})
	city.add_child(guard)
	var catida := _catida()
	if catida:
		# Çatıda yakalanan: muhafız sokakta durur, aşağıdan seslenir (çatı hizasında boşlukta yürüyordu)
		var alt := _sokakta_gorunen()
		guard.visible = alt != Vector3.INF
		guard.global_position = alt if guard.visible else city.ic_global(Vector3(0, 0.05, 0))
		guard.rotation.y = atan2(player.global_position.x - guard.global_position.x, player.global_position.z - guard.global_position.z)
		guard.look_target = player
	else:
		# Sur yolunda koşarak gelir, sonra yakalar (1.8 m önde beliriyordu)
		var gp := player.global_position - player.global_transform.basis.z * 6.0
		guard.global_position = Vector3(gp.x, player.global_position.y, gp.z)
		guard.look_target = player
		await Stage.approach(guard, player.global_position, 1.3, 3.0)
	if guard.visible:
		guard.set_meta("spk", "SPK_CITY_GUARD")
	guard.talking = true
	await hud.say("SPK_CITY_GUARD", "D6B_GUARD_FAIL")
	guard.talking = false
	if not catida:
		guard.reach_to(player.global_position + Vector3(0, 1.2, 0), 0.6)     # yakadan tutar
	await _wait(0.5)
	Audio.music("byzantium")      # kovalamaca müziği zindan sahnesi boyunca sürüyordu
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH6B_DUNGEON"), 30, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	# Zindan gerçekten görünsün: hücrede uyanır, Niko parmaklığın önünde (karanlıkta konuşulmasın)
	var surdan := not _icte(player.global_position)
	player.global_position = ByzCity.CELL_START + Vector3(0, 0.05, 0)
	city.hucre_kapat()      # zindana atılan Tolga'nın hücresinin kapısı ardına kadar açık duruyordu
	if surdan:
		await city.alan_gecis(player.global_position)      # hücre 440 m içeride: zemin çarpışması orada kurulsun
	city.niko.position = ByzCity.NIKO_CELL
	city.niko.look_target = player
	player.face(city.niko.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	# "İkinci zindanım", "Yine mi?": yalnız Bölüm 4'te denize düşüp hücreye girdiyse (4b.3)
	var again: bool = GameState.chapter_outcomes.get(4, "") == "4b.3"
	await _t("D6B_T_DUNGEON" if again else "D6B_T_DUNGEON_FIRST")
	await _say("SPK_NIKO", "D6B_N_DUNGEON" if again else "D6B_N_DUNGEON_FIRST")


func _giust(auto := false) -> void:
	if _busy or not _permit or _giust_done:
		if not _permit and not _busy:
			hud.bark("SPK_GIUST", "D6_GIUST_NO_PERMIT", 3.0)
		return
	_busy = true
	player.frozen = true
	player.face(city.giustiniani.global_position + Vector3(0, 1.45, 0))
	var soz: Array = []
	if not _met.has("giustiniani"):      # önce eşya gösterildiyse tanışıldı (_on_item_used)
		_met["giustiniani"] = true
		soz.append(["SPK_GIUST", "D6_GIUST_HELLO"])
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, city.giustiniani, soz + [["SPK_TOLGA", "D6B_T_INSURANCE"], ["SPK_GIUST", "D6B_G_INSURANCE"],
		["SPK_TOLGA", "D6B_T_INSURANCE2"], ["SPK_GIUST", "D6B_G_INSURANCE2"]])
	player.face(city.giustiniani.global_position + Vector3(0, 1.45, 0))
	# Kitap çantadaysa göstermek oyuncunun seçimi; gösterilirse elde gerçekten açılır
	var show_book := false
	if "book" in GameState.bag:
		show_book = await hud.choose(["UI_CH6B_SHOW_BOOK", "UI_CH6B_KEEP_BOOK"], 0.0, 0) == 0
	if show_book:
		player.show_prop("book", 60.0)       # seçim bitene dek elde açık (drop_prop indirir)
		await _t("D6B_T_BOOK")
		await _say("SPK_GIUST", "D6_GIUST_BOOK")
		# Kitabı ona bırakmak: 29 Mayıs sayfasını okur (20'de ve 26'da bunu bilen biri olarak konuşur)
		var leave_pick := 0 if GameState.autotest_variant == "byzgive" else 1
		if await hud.choose(["UI_CH6B_LEAVE_BOOK", "UI_CH6B_TAKE_BOOK"], 0.0, leave_pick) == 0:
			player.drop_prop()
			var b := Items.build("book")
			b.scale = Vector3.ONE * 0.6
			await _pass_to(city.giustiniani, b)
			GameState.give("book", "giustiniani", "book_giust_6b")
			await _say("SPK_GIUST", "D6B_G_BOOK_KEEP")
			city.giustiniani.release_item()
			await _t("D6B_T_BOOK_KEEP")
		else:
			await _say("SPK_GIUST", "D6B_G_BOOK_BACK")
			player.drop_prop()
	else:
		await hud.think("SPK_TOLGA", "D6B_T_KNOW")      # iç ses (parantezli): mırıltı değil düşünce
	# ⏱ Uyar ya da uyarma
	var pick := 0 if GameState.autotest_variant == "byzmistake" else 1
	var c := await hud.choose(["UI_CH6B_WARN", "UI_CH6B_SILENT"], 6.0, pick)
	if c == 0:
		GameState.flags["giustiniani_warned"] = true
		GameState.paradox += 30
		GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 2
		await _t("D6B_T_WARN")
		await _say("SPK_GIUST", "D6B_G_WARN")
		player.shake(0.6)
		Audio.sfx("typewriter", -12.0)      # "(Uzaktan, daktilo sesi)": Büro'da biri raporu yazmaya başladı
		hud.bark("SPK_NIHAT", "D6B_NIHAT_ALARM", 3.5)
	else:
		await _t("D6B_T_SILENT")
		await _say("SPK_GIUST", "D6B_G_SILENT")
	_giust_done = true
	_update_objective()
	# G22: "İmparator'a git": saray avlusu iç mahallede (~430 m içeri) → kararma, avlunun kenarı
	if city.saray_kok != null:
		await _alana_git(city.ic_global(ByzCity.EMPEROR_POS + Vector3(8.0, 0.05, 0.6)), city.emperor.global_position)
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


func _emperor() -> void:
	if _busy or not _giust_done or _emperor_done:
		if not _giust_done and not _busy:
			hud.bark("SPK_NIKO", "D6B_N_NOT_YET", 3.0)
		return
	_busy = true
	player.frozen = true
	await hud.fade_to(1.0, 0.6)      # sahne değişimi karartılarak: Niko ve Tolga uzaktan ışınlanmasın
	# Niko tercüman olarak yanına gelir
	# Tolga İmparator'a çaprazdan bakar, Niko ikisinin arasında, kadrajın sağında (eskiden yanda, görünmüyordu)
	player.global_position = ByzCity.EMPEROR_POS + Vector3(2.4, 0.05, 0.9)
	city.niko.position = ByzCity.EMPEROR_POS + Vector3(1.0, 0, -1.0)
	city.niko.look_target = player
	player.face(city.emperor.global_position.lerp(city.niko.global_position, 0.3) + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.6)
	# Huzurda oyuncu serbesttir (yarım dakika kıpırdayamadan dinliyordu); "tavuk kokuyor" yalnız Sinerji peşindeyse
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, city.emperor, [["SPK_EMPEROR", "D6B_E_01"], ["SPK_NIKO", "D6B_N_E_01" if sinerji else "D6B_N_E_01_NOCHICK"],
		["SPK_TOLGA", "D6B_T_E_02"], ["SPK_EMPEROR", "D6B_E_03"]])
	await _take_from(city.emperor, _letter_model(), "letter")      # mühürlü mektup elden ele
	var son: Array = [["SPK_NIKO", "D6B_N_E_03"], ["SPK_EMPEROR", "D6B_E_04"], ["SPK_NIKO", "D6B_N_E_04"]]
	if GameState.flags.get("niko_friend", false):
		GameState.flags["niko_friend_6b"] = true
		son.append(["SPK_NIKO", "D6B_N_FRIEND"])
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, city.emperor, son, 7.0)
	_emperor_done = true
	_update_objective()
	# G22: çıkış kapısı surdaki parçada → kararma, kapının şehir yanı (Niko yanında; "kapı şu tarafta")
	if city.saray_kok != null:
		await _alana_git(city.sur_global(ByzCity.EXIT_POS + Vector3(-6.0, 0.05, 0.0)), city.sur_global(ByzCity.EXIT_POS + Vector3(0, 1.6, 0)))
		city.niko.global_position = city.sur_global(ByzCity.EXIT_POS + Vector3(-5.2, 0.0, -1.3))
	Lore.scatter(self, branch)
	player.frozen = false
	_busy = false


## Kapı: mektubu aç ya da açma (iki kez onay), sonra beyaz bayrakla çıkış.
func _exit() -> void:
	if _busy or not _emperor_done or _outcome != "":
		return
	_busy = true
	player.frozen = true
	await _t("D6B_T_LETTER")
	var open_pick := 0 if GameState.autotest_variant == "byzmistake" else 1
	var c := await hud.choose(["UI_CH6B_OPEN", "UI_CH6B_KEEP"], 0.0, open_pick)
	if c == 0:
		var sure := await hud.choose(["UI_CH6B_OPEN_SURE", "UI_CH6B_KEEP"], 0.0, 0)
		if sure == 0:
			await _read_letter()
	if not GameState.flags.get("letter_opened", false):
		await _t("D6B_T_SEALED")
	# Beyaz bayrak
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH6B_FLAG"), 28, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	var door := ByzCity.EXIT_POS
	# G22: kök ötelenmiş (iç ağırlıklı bölüm): kapı sur çerçevesinde; bayrak city'nin yerelinde, kişiler sahnede
	var dg := city.sur_global(door)
	# Kapının iç yanında beyaz bayrak; karanlıktan kapıda açılır: Tolga geçitte, Niko yanında
	Props.cyl(city, 0.03, 2.6, door + Vector3(-2.0, 1.3, 1.6), Color("5a4028"))
	if city.sur_yeni:
		# TAŞIMA-10: yeni surun kapısında bayrak kumaş (kutu levha değil), aynı yer ve ölçü
		preload("res://scripts/world/ist/kumas.gd").bayrak(city, door + Vector3(-2.0, 2.58, 1.6), Vector3.BACK, 0.9, 0.7, Color("f4f1ea"), [], 6, "BeyazBayrak")
	else:
		Props.box(city, Vector3(0.05, 0.7, 0.9), door + Vector3(-2.0, 2.4, 2.05), Color("f4f1ea"))
	player.global_position = dg + Vector3(-2.6, 0.05, 0.0)
	city.niko.global_position = dg + Vector3(-1.4, 0.0, -1.1)     # Tolga ile kapı arasında, kapıya bakan kadrajın içinde
	city.niko.look_target = player
	player.face(dg.lerp(city.niko.global_position, 0.55) + Vector3(0.0, 1.5, 0.0))
	await hud.fade_to(0.0, 0.8)
	await _say("SPK_NIKO", "D6B_N_BYE")
	_outcome = "6b.1" if _mistakes == 0 else "6b.2"
	phase = "done"
	_busy = false


## Mektup açılırsa: Tolga'nın oyundaki tek ciddi anı. Sonra tavuk gagalar.
func _read_letter() -> void:
	GameState.flags["letter_opened"] = true
	GameState.paradox += 15
	await hud.fade_to(0.7, 0.8)
	await hud.card([[tr("UI_CH6B_LETTER_HEAD"), 22, Color("f2e6c9")], [tr("UI_CH6B_LETTER_TEXT"), 20, Color(1, 1, 1, 0.9)]], 5.0)
	hud.clear_card()
	await _wait(3.2)
	await hud.fade_to(0.0, 0.6)
	if sinerji:
		sinerji.peck()
		await _t("D6B_T_PECK")
	else:
		await _t("D6B_T_AFTER_LETTER")


func _auto_6b() -> void:
	var v := GameState.autotest_variant
	if v == "byzclimb":
		await _auto_climb()
	_auto_stand_near(city.niko)
	await _niko_talk(0)
	_auto_stand_near(city.clerks[2])
	await _clerk(2)
	_auto_stand_near(city.clerks[6])
	await _clerk(6)
	player.global_position = Vector3(0, 0.05, ByzCity.HALL_Z0 + 2.0)
	while not _chase:
		await get_tree().process_frame
	while _chase:
		await get_tree().process_frame
	if v == "byzfail":
		return
	while _busy:
		await get_tree().process_frame
	if not _giust_done:
		await _giust()
	if v == "byzgive" and "lighter" in GameState.bag:
		await _give("giustiniani", "lighter")
	await _emperor()
	await _exit()


## Bot: ara sokakta evin yan duvarına gerçek tuşlarla tutunur (Space), tırmanır (W), çatıya çıkar, sırttaki seyir
## noktasına yürür, sonra caddeye iner. Traversal, katı çatı ve Vista birlikte denenir.
var climb_top := 0.0


func _auto_climb() -> void:
	var start := Vector3(-5.6, 0.05, -0.55)
	player.global_position = start
	player.face(start + Vector3(0, 1.6, 2.0))
	await get_tree().create_timer(0.3, false).timeout
	Input.action_press("move_forward")
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	var t := 0.0
	while t < 20.0 and not (player.traversal.state == "" and player.is_on_floor() and player.global_position.y > 5.0):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		climb_top = maxf(climb_top, player.global_position.y)
		if player.traversal.state == "" and player.is_on_floor() and player.global_position.y < 1.0 and t > 1.0:
			# Tutunamadıysa yeniden dene
			Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
	print("CLIMB6B t=%.1f y=%.2f state=%s climbs=%d mantles=%d" % [t, player.global_position.y, player.traversal.state,
		player.traversal.climbs, player.traversal.mantles])
	# Çatıda sırttaki seyir noktasına yürü
	var vp: Vector3 = VISTAS[0][0]
	t = 0.0
	while t < 12.0 and vistas_seen < 1:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		climb_top = maxf(climb_top, player.global_position.y)
		var flat := Vector3(vp.x, player.global_position.y + 1.6, vp.z)
		player.face(flat)
		if Vector2(player.global_position.x - vp.x, player.global_position.z - vp.z).length() < 0.6:
			Input.action_release("move_forward")
	Input.action_release("move_forward")
	while vistas_seen < 1 and t < 20.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	print("VISTA6B seen=%d at=%s" % [vistas_seen, player.global_position.snapped(Vector3.ONE * 0.1)])
	player.traversal.cancel()
	player.global_position = Vector3(0, 0.05, -2.0)
	await get_tree().create_timer(0.3, false).timeout


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	GameState.set_outcome(6, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=6 -> 7 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter7.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter7.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	if branch == "6a":
		c.title_text = tr("UI_FLOW6A_TITLE")
		c.nodes = [
			{"id": "morning", "key": "FLOW6A_MORNING", "pos": Vector2(0.5, 0.16)},
			{"id": "A", "key": "FLOW6A_A", "pos": Vector2(0.14, 0.32)},
			{"id": "B", "key": "FLOW6A_B", "pos": Vector2(0.38, 0.32)},
			{"id": "C", "key": "FLOW6A_C", "pos": Vector2(0.62, 0.32)},
			{"id": "Y", "key": "FLOW6A_Y", "pos": Vector2(0.86, 0.32)},
			{"id": "6a.1", "key": "FLOW_6A_1", "pos": Vector2(0.14, 0.48), "outcome": true},
			{"id": "6a.2", "key": "FLOW_6A_2", "pos": Vector2(0.38, 0.48), "outcome": true},
			{"id": "6a.3", "key": "FLOW_6A_3", "pos": Vector2(0.62, 0.48), "outcome": true},
			{"id": "6a.4", "key": "FLOW_6A_4", "pos": Vector2(0.86, 0.48), "outcome": true},
			{"id": "6a.5", "key": "FLOW_6A_5", "pos": Vector2(0.5, 0.62), "outcome": true},
		]
		c.edges = [["morning", "A"], ["morning", "B"], ["morning", "C"], ["morning", "Y"],
			["A", "6a.1"], ["B", "6a.2"], ["C", "6a.3"], ["Y", "6a.4"], ["morning", "6a.5"]]
		c.taken["morning"] = true
		c.taken[GameState.flags.get("route", "A")] = true
		if GameState.flags.get("candarli_letter", false):
			c.taken["6a.5"] = true
	else:
		c.title_text = tr("UI_FLOW6B_TITLE")
		c.nodes = [
			{"id": "maze", "key": "FLOW6B_MAZE", "pos": Vector2(0.5, 0.16)},
			{"id": "6b.1", "key": "FLOW_6B_1", "pos": Vector2(0.2, 0.3), "outcome": true},
			{"id": "6b.2", "key": "FLOW_6B_2", "pos": Vector2(0.5, 0.3), "outcome": true},
			{"id": "6b.3", "key": "FLOW_6B_3", "pos": Vector2(0.8, 0.3), "outcome": true},
			{"id": "giust", "key": "FLOW6B_GIUST", "pos": Vector2(0.35, 0.44)},
			{"id": "emperor", "key": "FLOW6B_EMPEROR", "pos": Vector2(0.35, 0.56)},
			{"id": "6b.4", "key": "FLOW_6B_4", "pos": Vector2(0.12, 0.7), "outcome": true},
			{"id": "6b.5", "key": "FLOW_6B_5", "pos": Vector2(0.37, 0.7), "outcome": true},
			{"id": "6b.6", "key": "FLOW_6B_6", "pos": Vector2(0.62, 0.7), "outcome": true},
		]
		c.edges = [["maze", "6b.1"], ["maze", "6b.2"], ["maze", "6b.3"], ["6b.1", "giust"], ["6b.2", "giust"],
			["giust", "emperor"], ["giust", "6b.5"], ["emperor", "6b.4"], ["emperor", "6b.6"]]
		c.taken["maze"] = true
		if _outcome != "6b.3":
			c.taken["giust"] = true
			c.taken["emperor"] = true
		if GameState.flags.get("niko_friend", false):
			c.taken["6b.4"] = true
		if GameState.flags.get("giustiniani_warned", false):
			c.taken["6b.5"] = true
		if GameState.flags.get("letter_opened", false):
			c.taken["6b.6"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_FLOW_STATS") % GameState.telsiz_bag + "     ·     " + tr("UI_PARADOX") % GameState.paradox + "     ·     " + tr("UI_FLOW_FEZ") % ("✓" if GameState.flags.get("fez", true) else "✗"),
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW6_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if not _busy and phase == "free":
		if id == "candarli" and GameState.flags.has("candarli_met"):
			p = ""
		elif id == "niko" and _chase:
			p = ""
		elif id == "nihat":
			p = tr("UI_PROMPT3_LOOK")      # Nihat yalnız bir laf eder, konuşma açılmaz
		elif id in ["kadri", "lutfi", "urban", "niko", "giustiniani", "emperor", "candarli", "merchant"]:
			p = tr("UI_PROMPT3_TALK") % tr(SPEAKERS.get(id, "SPK_NIHAT"))
		elif id.begins_with("clerk:") and (_permit or _got_permit):
			p = ""
		elif id.begins_with("clerk:"):
			p = tr("UI_PROMPT6_CLERK") % ByzCity.GREEK[int(id.trim_prefix("clerk:"))]
		elif id in ["goat", "ring", "letter"] and not _favors.has(id):
			p = tr("UI_PROMPT6_" + id.to_upper())
		elif id == "cannon":
			p = tr("UI_PROMPT3_LOOK")
		elif id == "exit" and _emperor_done:
			p = tr("UI_PROMPT6_EXIT")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if _busy or phase != "free":
		return
	match id:
		"kadri", "lutfi", "urban":
			_talk(id)
		"candarli":
			_candarli()
		"merchant":
			_merchant()
		"goat":
			if player.global_position.distance_to(day.goat.global_position) < 2.2:
				_favor("goat")
			else:
				hud.bark("SPK_TOLGA", "D6A_T_GOAT_MISS", 2.0)
		"ring", "letter":
			_favor(id)
		"cannon":
			hud.bark("SPK_TOLGA", "D6A_T_CANNON", 4.0)
		"niko":
			_niko_talk()
		"nihat":
			hud.bark("SPK_NIHAT", "D6B_NIHAT_CAMEO", 5.0)
		"giustiniani":
			_giust()
		"emperor":
			_emperor()
		"exit":
			_exit()
		_:
			if id.begins_with("clerk:"):
				_clerk(int(id.trim_prefix("clerk:")))
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

## Verilen eşya karşıdakinin eline geçer (QA: verilen şey alanın elinde görünür): Tolga uzatır, eşya ona uçar,
## o tutar. Dönen kişi eşyayı bırakana dek (release_item) elinde taşır.
func _hand_to(npc: String, item: String) -> Person:
	var node := _npc_node(npc)
	if not (node is Person) or not item in Items.IDS:
		player.show_prop(item, 2.2)
		return null
	player.hand_gesture("show")
	var m := Items.build(item)
	m.scale = Vector3.ONE * 0.6
	await _pass_to(node, m)
	return node as Person


## Model Tolga'nın önünden karşıdakinin eline geçer (Person: receive_item; Soldier: rig.hold_item).
func _pass_to(node: Node3D, model: Node3D) -> void:
	var from := player.camera.global_transform * Vector3(0.05, -0.2, -0.6)
	if node is Person:      # elden ele (eşya havada uçuyordu)
		await Handover.pass_to(self, player, node, model)
	elif node is Soldier and (node as Soldier).rig:
		add_child(model)
		model.global_position = from
		var tw := create_tween()
		tw.tween_property(model, "global_position", node.global_position + Vector3(0, 1.25, 0) + node.global_transform.basis.z * 0.35,
				0.05 if _instant() else 0.45).set_trans(Tween.TRANS_SINE)
		while tw.is_valid() and tw.is_running():
			await get_tree().process_frame
		(node as Soldier).rig.hold_item(model, false, false)
	else:
		model.queue_free()


func _release(node: Node3D) -> void:
	if node is Person:
		(node as Person).release_item()
	elif node is Soldier and (node as Soldier).rig:
		(node as Soldier).rig.release_item()


## Karşıdaki bir eşyayı uzatır, Tolga alır: eşya önce onun elinde görünür, Tolga'ya doğru gelir, sonra Tolga'nın
## elindedir (show_prop kind).
func _take_from(node: Node3D, model: Node3D, kind: String) -> void:
	await Handover.take_from(self, player, node, model, kind)      # elden ele (eşya verenin göğsünden kameraya uçuyordu)


## Kaftan giyilir: elden sonra Tolga kendini görür (outfit_view); bayrak ondan sonra yazılırsa _process tekrar oynatmaz.
func _wear_kaftan() -> void:
	GameState.flags["has_kaftan"] = true
	if not _instant():
		await get_tree().process_frame
		# Donuk oyuncuda bakış ilk karede kapanıp bekleyen işe dönüyor, sonra başka yerde kendiliğinden açılıyordu
		var donuk := player.frozen
		player.frozen = false
		await player.outfit_view()
		player.set("_outfit_pending", false)
		player.frozen = donuk


## Önlük: katlanmış beyaz bez (Kadri'nin "Önlüğü giy"i).
func _apron_model() -> Node3D:
	return Handover.apron_model()


## Tepsi Kadri'den Tolga'ya geçer ve elde kalır (otağ yolunda "Elimde leblebi tepsisi"): yuvarlak bakır tepsi, leblebi
## verildiyse üstünde leblebi tası, değilse tabaklar.
func _carry_tray() -> void:
	var tray := Node3D.new()
	Props.cyl(tray, 0.26, 0.02, Vector3.ZERO, Color("b0703a"), Vector3.ZERO, 18)
	if GameState.flags.get("leblebi_given", false):
		Props.cyl(tray, 0.09, 0.05, Vector3(0, 0.035, 0), Color("e8e2d4"), Vector3.ZERO, 12)
		for k in 7:
			Props.ball(tray, 0.016, Vector3(-0.04 + (k % 4) * 0.026, 0.065, -0.02 + (k / 4) * 0.03), Color("e2b85a"), Vector3.ONE, 5)
	else:
		for x in [-0.1, 0.1]:
			Props.cyl(tray, 0.07, 0.015, Vector3(x, 0.02, 0), Color("e8e2d4"), Vector3.ZERO, 12)
	EsyaModel.kase_tepsisi(tray, 0.24, ["leblebi_kasesi"] if GameState.flags.get("leblebi_given", false) else ["corba_kasesi", "corba_kasesi"])
	Props.strip_outlines(tray)
	if _instant():
		tray.queue_free()
		return
	day.kadri.hold_item(tray, false, false)
	await _wait(0.8)
	var gt := tray.global_transform
	tray.get_parent().remove_child(tray)
	day.kadri.release_item()
	player.hold_model(tray)       # kamera çocuğu, sol el tutar; bölüm sonunda sahneyle gider
	tray.global_transform = gt
	tray.scale = Vector3.ONE * 0.6
	var tw := create_tween()
	tw.tween_property(tray, "position", Vector3(0.0, -0.26, -0.5), 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(tray, "rotation", Vector3(0.5, 0, 0), 0.45)
	while tw.is_valid() and tw.is_running():
		await get_tree().process_frame


## Kaftan: katlanmış kırmızı kumaş, altın şeritli (tüccarın ya da Kadri'nin elinde, sonra Tolga'nın).
func _kaftan_model() -> Node3D:
	return Handover.kaftan_model()


## Mühürlü mektup (Çandarlı'nın adamı, İmparator): katlanmış kâğıt ve kırmızı mühür.
func _letter_model() -> Node3D:
	return Handover.letter_model()


## Keçi tüccara götürülür: yakalandığı yerden tüccarın yanına seke seke yürür (eskiden bir anda kayboluyordu).
func _lead_goat() -> void:
	var g := day.goat
	var to := day.merchant.global_position + day.merchant.global_transform.basis.x * 1.2
	var dir := to - g.global_position
	dir.y = 0.0
	if Vector2(dir.x, dir.z).length() > 0.1:
		g.rotation.y = atan2(dir.x, dir.z)
	var secs := 0.05 if _instant() else clampf(dir.length() / 2.2, 0.8, 3.0)
	# Yalnız yatay: yüksekliği keçi kendisi zemine oturtur (sekerken yakalanan keçi 22 cm havada kayıyordu)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(g, "global_position:x", to.x, secs).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "global_position:z", to.z, secs).set_trans(Tween.TRANS_SINE)
	if not _instant():
		Audio.sfx("goat", -10.0, 1.1)
	while tw.is_valid() and tw.is_running():
		await get_tree().process_frame
	g.rotation.y = day.merchant.rotation.y


func _instant() -> bool:
	return GameState.autotest and not GameState.pace

func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _h(key: String) -> void:
	await hud.say("SPK_HIKMET", key)


func _say(speaker: String, key: String) -> void:
	var who: Node3D = null
	for k in SPEAKERS:
		if SPEAKERS[k] == speaker:
			who = _npc_node(k)
	if who == null:
		who = _speaker_node(speaker)
	if who and (who is Person or who is Soldier):
		who.set("talking", true)
	await hud.say(speaker, key)
	if who and is_instance_valid(who) and (who is Person or who is Soldier):
		who.set("talking", false)


## SPEAKERS dışındaki konuşanlar: spk meta'sı olan memurlar (Theodoros), mektup askeri.
func _speaker_node(speaker: String) -> Node3D:
	var pool: Array = []
	if city:
		pool.append_array(city.clerks)
	if day and day.letter_soldier:
		pool.append(day.letter_soldier)
	var best: Node3D = null
	var bd := INF
	for n in pool:
		if is_instance_valid(n) and n.get_meta("spk", "") == speaker:
			var d: float = player.global_position.distance_to(n.global_position)
			if d < bd:
				bd = d
				best = n
	return best


## Biçimlendirmeli replik: çevirinin içindeki %s doldurulur (hud.say, çevrilmiş metni olduğu gibi gösterir).
func _say_fmt(speaker: String, key: String, arg: String) -> void:
	await hud.say(speaker, tr(key) % arg)


func _wait(s: float) -> void:
	if _instant():      # PACE çekiminde beklemeler gerçek (eşya elden ele geçerken üst üste biniyordu)
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout      # duraklatmada beklemez


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


# ================================================================ otomatik test

func _autotest_report() -> void:
	var expected: String = {"": "6a.1", "b": "6a.2", "c": "6a.3", "y": "6a.4", "letter": "6a.1",
		"byz": "6b.1", "byzmistake": "6b.2", "byzfail": "6b.3", "next": "6a.1", "byzclimb": "6b.1", "byzgive": "6b.1"}[GameState.autotest_variant]
	var ok := _outcome == expected
	# Bizans'ta bırakılanlar: kitap ve çakmak Giustiniani'de, Misafir İzni cepte (6b.3'te izin martıyla gider)
	if GameState.autotest_variant == "byzgive" and not (GameState.given_to("book") == "giustiniani"
			and GameState.given_to("lighter") == "giustiniani" and GameState.in_pocket("guest_pass")):
		printerr("AUTOTEST: bırakılanlar kitap=%s çakmak=%s izin=%s" % [GameState.given_to("book"), GameState.given_to("lighter"), GameState.in_pocket("guest_pass")])
		ok = false
	if GameState.autotest_variant == "byzfail" and GameState.in_pocket("guest_pass"):
		ok = false
	if GameState.autotest_variant == "letter" and not GameState.flags.get("candarli_letter", false):
		ok = false
	if GameState.autotest_variant == "byzmistake" and not (GameState.flags.get("giustiniani_warned", false) and GameState.flags.get("letter_opened", false)):
		ok = false
	# Serbest tırmanma: bot gerçekten çatıya çıkmış ve seyir noktasını görmüş olmalı
	if GameState.autotest_variant == "byzclimb" and (climb_top < 6.0 or vistas_seen < 1 or not _roof_joke):
		printerr("AUTOTEST: tırmanma tepe=%.1f seyir=%d şaka=%s" % [climb_top, vistas_seen, _roof_joke])
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen sonuç %s, gelen %s" % [expected, _outcome])
	if GameState.chapter_outcomes.get(6, "") != _outcome:
		ok = false
	print("AUTOTEST %s chapter=6 variant=%s branch=%s outcome=%s paradox=%d mistakes=%d telsiz=%d" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, branch, _outcome, GameState.paradox, _mistakes, GameState.telsiz_bag])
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
	if branch == "6a":
		phase = "free"
		_update_objective()
		player.global_position = Vector3(0.5, 0.05, 6.0)
		player.face(Vector3(0, 4.0, CampDay.OTAG_POS.z))
		hud.bark("SPK_TOLGA", "D6A_T_01", 30.0)
		await _shot("c6_01_ordugah.png")
		player.global_position = CampDay.KADRI_FRONT + Vector3(1.8, 0.05, 2.6)
		player.face(day.kadri.global_position + Vector3(0, 1.3, 0))
		day.kadri.look_target = player
		hud.bark("SPK_KADRI", "D6_KADRI_CHICKPEAS", 30.0)
		await get_tree().create_timer(0.3, false).timeout
		await _shot("c6_02_kadri.png")
		player.global_position = CampDay.URBAN_POS + Vector3(2.2, 0.05, 3.2)
		player.face(day.urban.global_position + Vector3(-1.2, 1.3, 0))
		day.urban.look_target = player
		hud.bark("SPK_URBAN", "D6_URBAN_PHONE", 30.0)
		await get_tree().create_timer(0.3, false).timeout
		await _shot("c6_03_urban.png")
		player.global_position = Vector3(-1.0, 0.05, 6.5)
		player.face(Vector3(1.0, 0.6, 13.0))
		hud.bark("SPK_TOLGA", "D6A_T_GOAT_MISS", 30.0)
		await _shot("c6_04_pazar.png")
		get_tree().quit()
		return
	phase = "free"
	_update_objective()
	player.global_position = Vector3(0.5, 0.05, 4.0)
	player.face(Vector3(0, 3.0, -30.0))
	hud.bark("SPK_NIKO", "D6B_N_CALL", 30.0)
	await _shot("c6_05_sehir.png")
	# Martı kovalamacası: izin gagada, meydan çeşmesinin tepesinde; Tolga çeşmenin önünde
	_chase = true
	_chase_left = 11.0
	gull = ThiefGull.new()
	city.add_child(gull)
	gull.global_position = PERCHES[0]
	gull.rotation.y = PI * 0.8
	_update_objective()
	player.global_position = Vector3(-1.6, 0.05, -11.2)
	player.face(PERCHES[0] + Vector3(0, 0.3, 0))
	hud.bark("SPK_TOLGA", "D6B_T_CHASE_1", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c6_06_marti.png")
	gull.global_position = PERCHES[3]
	player.global_position = Vector3(-0.8, 0.05, 5.5)
	player.face(PERCHES[3] + Vector3(0, 0.3, 0))
	hud.bark("SPK_TOLGA", "D6B_T_CHASE_3", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c6_06b_ip.png")
	gull.queue_free()
	_chase = false
	_permit = true
	_update_objective()
	player.global_position = city.sur_global(ByzCity.GIUST_POS + Vector3(-2.6, 0.05, 1.2))
	player.face(city.giustiniani.global_position + Vector3(0, 1.4, 0))
	city.giustiniani.look_target = player
	hud.bark("SPK_GIUST", "D6B_G_INSURANCE", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c6_07_giustiniani.png")
	_giust_done = true
	_update_objective()
	city.niko.position = ByzCity.EMPEROR_POS + Vector3(1.0, 0, -1.4)     # mangala masasının içinde değil, karşı yanda
	player.global_position = ByzCity.EMPEROR_POS + Vector3(2.4, 0.05, 0.6)
	player.face(city.emperor.global_position + Vector3(0, 1.5, 0))
	hud.bark("SPK_NIKO", "D6B_N_E_04", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c6_08_imparator.png")
	get_tree().quit()
