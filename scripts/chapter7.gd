extends Node3D
## Bölüm 7 — Saha Çalışması (Nihat · 24 Nisan 1453). CHAPTERS Bölüm 7, §4.3.
##
## Nihat, Büro'nun kapısından 1453'e iner ve Tolga'nın Paradoks İzlerini tarayıcıyla takip eder.
## Tolga'nın Bölüm 6'da hangi yolda olduğuna göre:
##   7a · Ordugâh (6a): mutfak, tercüman çadırı, topçu, pazar izleri; Kadri, Lütfi, Urban,
##        Hasan ile Hüseyin (⏱ çay molası: 7.4). Lütfi'ye form doldurtmak: Sadakat +10.
##   7b · Bizans (6b): kançılarya, surlar, saray, zindan, kapı izleri; Niko, Theodoros
##        (meslek sohbeti: 7.3), Giustiniani, İmparator.
## Gün 12:00'de başlar, 17:00'de güneş batar: her konuşma ve tarama saat harcar.
## Rapor: şüphelinin konumu doğruysa 7.1, yanlışsa 7.2 (Büro Baskısı +2).
## Raporu bekletmek isterken Sadakat < 35 ise ⏱ Yönetmelik Duvarı: formu yırt (7.5a) ya da yırtma (7.5b).
##   --autotest[=tea|lost|form|wall|wallkeep|byz|byzniko|byzcell|fez]   (varsayılan: 7.1, ordugâh, mutfak)
##   (fez: 4a'da nöbetçiler yedek fesle geçildi; Hüseyin termosu değil fesi inkâr eder)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Leke := preload("res://scripts/level/karadan_kit.gd")
const RaporYaz := preload("res://scripts/level/rapor_yaz.gd")
const SonRapor := preload("res://scripts/level/son_rapor.gd")
const Saha := preload("res://scripts/level/saha_tolga.gd")
const KapiNobeti := preload("res://scripts/level/kapi_nobeti.gd")
const Iz := preload("res://scripts/level/zemin_iz.gd")
const START_HOUR := 12.0
const SUNSET := 17.0
const TALK_COST := 0.5
const SCAN_COST := 1.0
const WALL_PRESSES := 22
const WALL_SECONDS := 7.0
const CAMP_LOCS := ["kitchen", "tent", "artillery", "market", "otag"]
const BYZ_LOCS := ["chancery", "walls", "palace", "cell", "outside"]
const TERMOS_X := -0.38
## 7b: iç mahalle ile surların arası 450 m boş yol. Sokağın ağzında E ile geçilir (6b ile aynı parça), saat harcanmaz; yürümek ve
## uçmak serbest
const SokakGecisi := preload("res://scripts/acikdunya/sokak_gecisi.gd")
const ROUTE_LOC := {"A": "kitchen", "B": "tent", "C": "artillery", "Y": "market"}
const SPEAKERS := {"kadri": "SPK_KADRI", "lutfi": "SPK_LUTFI", "urban": "SPK_URBAN", "guards": "SPK_HASAN",
	"niko": "SPK_NIKO", "theodoros": "SPK_THEODOROS", "giustiniani": "SPK_GIUST", "emperor": "SPK_EMPEROR"}

## Uçuş menzili (kalkış noktasından): ordugâhtan ya da Romanos Kapısı'ndan Üsküdar'a kadar
const FLIGHT_RANGE := 3000.0
var day: CampDay
var city: ByzCity
var player: Player
var hud: Hud
var branch := "7a"
var phase := "intro"
var _outcome := ""
var _busy := false
var _hour := START_HOUR
var _truth := ""
var _route := "A"
var _takas := false                 # 6a.4'e pazardan değil Kadri'nin termos-kaftan takasıyla varıldı
var _mahkum: Person                 # 6b.3: hücredeki Tolga
var _tolga: Person                  # 7a: işinin başındaki Tolga (bölüm başından beri orada)
var _goruldu := false               # Nihat onu (ya da kapıdan çıkan izini) kendi gözüyle gördü: geriye rapor kalır
var _gor_t := 0.0
var _gor_bekle := 0.0               # sıcak izden beri aranıyor (sn): uzarsa yeri işaretlenir
var _is_sayac := 0
var _is_t := 0.0
var _oturak: StaticBody3D           # çay molasında Nihat'ın kütüğü
var _traces: Dictionary = {}        # konum -> {"node", "kind": hot / warm / cold}
var _scanned: Dictionary = {}
var _talked: Dictionary = {}
var _reporting := false
var hasan: Soldier
var huseyin: Soldier
var door: Node3D
var theodoros: Person
var _awed: Dictionary = {}          # Nihat'ı uçarken gören tanıklar: gökten inen denetçiye yalan söylemezler
var _eaves: Dictionary = {}         # görünmezken dinlenen tanıklar
var _fan_line := ""                 # ikizlerin inkâr repliği (4a'da hangi eşya ya da fes yendiyse; autotest raporu)
var _wall_layer: Control
var _wall_form_l: ColorRect
var _wall_form_r: ColorRect
var _wall_bar: ColorRect


func _ready() -> void:
	GameState.snapshot(7)
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.hand_style = "nihat"
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_nihat_mode(true)
	hud.set_fez(false)
	hud.meters.loyalty = _loyalty()
	hud.meters._shown_loyalty = _loyalty()
	var ch6: String = GameState.chapter_outcomes.get(6, "6a.1")
	branch = "7b" if ch6.begins_with("6b") else "7a"
	IstBaglama.hazirla(7)                  # İstanbul v2: uçuş yeni şehirde (anahtar kapalıysa eski dünya)
	if branch == "7a":
		_route = {"6a.1": "A", "6a.2": "B", "6a.3": "C", "6a.4": "Y"}.get(ch6, GameState.flags.get("route", "A"))
		# 6a.4'e pazar yerine Kadri'nin termos-kaftan takasıyla varıldıysa da kaftanlı Tolga pazardadır: Kadri "termosunu bıraktı,
		# kaftanı aldı, gitti" diyor, tezgâhta termosu durur (sıcak iz mutfakta çıkıyor, herkes ayrı şey söylüyordu)
		_takas = _route == "Y" and GameState.flags.get("kaftan_src", "") == "kadri"
		_truth = ROUTE_LOC[_route]
		_build_camp()
		set_meta("ambience", "crowd_camp")      # açık ordugâh (bölüm tablosu Büro'nun floresan uğultusunu veriyordu)
	else:
		_truth = "cell" if ch6 == "6b.3" else "outside"
		_build_city()
		set_meta("steps", "stone")              # Bizans sokakları taş (müzik iki dalda da Büro teması: Nihat'ın bölümü)
	_build_door()
	if city and city.saray_kok != null:
		_gecis = SokakGecisi.kur(self, city, player, hud, func() -> bool: return phase in ["free", "git"] and not _busy)
	player.show_remote(true)
	var pw := player.enable_nihat_powers(7)
	# Tek harita: uçuş dünyanın üstünde (yer işaretleri, parçalar, konma noktaları World1453'ten; çarpışma WorldFlight)
	if IstBaglama.aktif():
		IstBaglama.ucus_bagla(pw, FLIGHT_RANGE, 110.0)
	else:
		WorldFlight.attach(day.world if branch == "7a" else city.world)
	if IstBaglama.aktif():
		pass
	elif branch == "7a":
		pw.add_landmarks(day.world_landmarks(), FLIGHT_RANGE, 110.0)
		pw.add_forms(day.world_forms())
		pw.add_perches(day.world_perches())
	else:
		pw.add_landmarks(city.world_landmarks(), FLIGHT_RANGE, 110.0)
		pw.add_forms(city.world_forms())
		pw.add_perches(city.world_perches())
	pw.witnessed.connect(_on_witnessed)
	pw.eavesdrop.connect(_on_eavesdrop)
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _exit_tree() -> void:
	IstBaglama.birak()


## Otomatik test ve doğrudan başlatma için önceki bölümlerin sonuçları.
func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	var v := GameState.autotest_variant
	match v:
		"tea", "lost", "fez":
			GameState.chapter_outcomes[4] = "4a.2"
			if v == "fez":
				GameState.flags["guards_fez"] = true
				GameState.pocket_add("spare_fez", "fez_halic_2")
				GameState.pocket_give("spare_fez", "huseyin", "fez_huseyin_4a")
			else:
				GameState.flags["guards_break"] = true      # nöbetçiler termosla geçildi
		"form":
			GameState.chapter_outcomes[6] = "6a.2"
			GameState.flags["shown"] = {"lutfi": ["book"]}      # Lütfi'nin yolu yalnız gösterilen eşyayla açılır
		"wall", "wallkeep":
			GameState.flags["sadakat"] = 30
		"byz":
			GameState.chapter_outcomes[4] = "4b.1"
			GameState.chapter_outcomes[6] = "6b.1"
		"byzniko":
			GameState.chapter_outcomes[4] = "4b.1"
			GameState.chapter_outcomes[6] = "6b.2"
			GameState.flags["niko_friend"] = true
		"byzcell":
			GameState.chapter_outcomes[4] = "4b.1"
			GameState.chapter_outcomes[6] = "6b.3"


func _process(_delta: float) -> void:
	if hud == null or player == null:
		return
	if phase == "lost":      # keçinin başında: alet elde, ibre dipte, öter
		Player.Tarayici.gosterge(hud, 1.0)
		player.set_scanner(1.0)
		_is_t -= _delta
		if _is_t <= 0.0:
			_is_t = 0.55
			Audio.sfx("radio_beep", -17.0, 2.1)
		return
	if phase in ["free", "git"] and _gecis != null:
		_gecis.yokla()
	if phase == "git" and not _tolgaya_gidiyor():      # rapor edilen yere ya da daktiloya yürüyor
		_gozetle(_delta)
	if phase != "free" and not _tolgaya_gidiyor():
		hud.set_chase("", 0.0)
		if player.tarayici and player.tarayici.isi:
			player.tarayici_ac(false)
		return
	if player.tarayici and not player.tarayici.isi:      # sahada iz ararken elde, raporda ve sonunda cepte
		player.tarayici_ac(true)
		player.tarayici.izler = _kalan_izler
	_gozetle(_delta)
	if _busy:
		return               # tarama sürerken tarayıcı rengini _scan sürer (yakınlık rengi onu eziyordu)
	var best := 999.0
	for n: Node3D in _kalan_izler():
		best = minf(best, player.global_position.distance_to(n.global_position))
	var v := clampf(1.0 - best / 22.0, 0.0, 1.0)
	if _iz_tut >= 0.0:
		v = _iz_tut
	if _goruldu and v <= 0.0:
		hud.set_chase("", 0.0)      # Tolga görüldü, alet sustu: boş çubuk daktilonun üstünde duruyordu
	else:
		Player.Tarayici.gosterge(hud, v)     # yeşilden kırmızıya; kovalamaca müziği açmaz (bütün bölüm çalıyordu)
	player.set_scanner(v)


## Tarama sözü sürerken gösterge taranan izde kalır: "İz sıcak. Tarayıcı kırmızı." derken sıradaki uzak ize geçip yeşil
## gösteriyordu
var _iz_tut := -1.0

func _iz_sozu(key: String) -> void:
	_iz_tut = {"D7_N_HOT": 1.0, "D7_N_WARM": 0.6}.get(key, 0.05)
	await hud.say_chain([["SPK_NIHAT", key]])
	_iz_tut = -1.0


## Sıcak izden sonra alet öbür izleri değil Tolga'nın kendisini gösterir; görülünce susar
func _kalan_izler() -> Array:
	var l: Array = []
	if _goruldu:
		return l
	if (_scanned.has(_truth) or _tolgaya_gidiyor()) and is_instance_valid(_tolga):
		return [_tolga]
	for loc: String in _traces:
		if not _scanned.has(loc):
			l.append(_traces[loc]["node"])
	return l


## Taranan şeyin ekranda yazan adı (_trace'in görünüşü)
const IZ_AD := {"shells": "UI_CLUE3_SHELLS", "tape": "UI_CLUE3_TAPE", "page": "UI_IZ_PAGE", "soot": "UI_IZ_SOOT", "thread": "UI_IZ_THREAD",
	"ink": "UI_IZ_INK", "wax": "UI_IZ_WAX", "stain": "UI_IZ_STAIN", "tea": "UI_IZ_TEA", "dish": "UI_IZ_DISH", "button": "UI_IZ_BUTTON",
	"tassel": "UI_IZ_TASSEL", "sticker": "UI_IZ_STICKER", "phone": "UI_IZ_PHONE", "card": "UI_IZ_CARD", "flag": "UI_IZ_FLAG", "feather": "UI_IZ_FEATHER"}


var _gecis: Node

func _gec(sura: bool) -> void:
	if _busy:
		return
	_busy = true
	await _gecis.gec(sura, {"bak": city.giustiniani.global_position if sura else city.ic_global(Vector3(0, 1.4, -15.5))})
	_busy = false


## İşaretler: öbür yakadaki yer için sokağın bu yakadaki ağzı
func _yakada(l: Array) -> Array:
	return l if _gecis == null else l.map(func(s: Array) -> Array: return [_gecis.hedef(s[0])] + s.slice(1))


func _loyalty() -> float:
	return float(GameState.flags.get("sadakat", 60))


func _add_loyalty(d: int) -> void:
	GameState.flags["sadakat"] = clampi(int(_loyalty()) + d, 0, 100)
	hud.meters.set_loyalty(_loyalty())


# ================================================================ sahne kurulumu

func _build_camp() -> void:
	day = CampDay.new()
	day.yaya_yok = [Rect2(-3.2, 3.2, 7.6, 5.2), Rect2(3.6, -28.4, 4.6, 4.8)]      # Büro kapısı ile daktilo, ikizlerin çay sofrası
	add_child(day)
	day.meydan_doldur()
	day.goat.chase = player
	day.kadri.look_target = player
	day.lutfi.look_target = player
	day.urban.look_target = player
	if day.ring_node:
		day.ring_node.queue_free()
	if _takas:
		# "Termosunu bıraktı, kaftanı aldı": Tolga'nın termosu Kadri'nin tezgâhında
		Mutfak.esya(self, "esya_termos", CampDay.KADRI_POS + Vector3(TERMOS_X, 0.9, 0.98), Vector3(0.1, 0.3, 0.13), 65.0)
	elif _route == "A":
		# Kadri'nin arkasında, bir kancada fes (D7_KADRI_PROTECT, D7_N_KADRI_FEZ): mutfakta bir yamak yoktu, fes vardı
		var hook := CampDay.KADRI_POS + Vector3(1.15, 1.8, -0.5)      # Kadri'nin yanında (arkasında gövdesi örtüyordu)
		# Kanca tentenin sırt direğinden inen ipin ucunda (havada, hiçbir şeye bağlı olmayan bir demir çubuktu)
		var sirt := Vector3(hook.x, 4.0, hook.z)
		Stage.rope(self, sirt, hook + Vector3(0, 0.1, 0), 0.0, 0.011, Color("a08256"))
		Stage.rope_wrap(self, sirt, 0.07, -0.07, 0.07, 3.0, 0.014, Color("a08256"))
		Props.cyl(self, 0.007, 0.14, hook + Vector3(0, 0.05, 0), Color("3a3a3a"), Vector3.ZERO, 8)
		Props.cyl(self, 0.007, 0.09, hook + Vector3(0, -0.018, 0.04), Color("3a3a3a"), Vector3(90, 0, 0), 8)
		var MK := load("res://scripts/level/mutfak.gd")
		if not MK.acik() or MK.esya(self, "esya_yedek_fes", hook + Vector3(0, -0.2, 0.06), Vector3(0.21, 0.19, 0.21), 20.0) == null:
			Props.cyl(self, 0.15, 0.2, hook + Vector3(0, -0.14, 0), Color("b3262d"), Vector3.ZERO, 8, 0.12)
			Props.cyl(self, 0.008, 0.16, hook + Vector3(0.08, -0.12, -0.06), Color("141414"), Vector3(0, 0, 30), 4)
	# Hasan ile Hüseyin: otağ yolunda çay molası
	var g := Vector3(5.2, 0, -26.5)
	hasan = Soldier.new(Color("b3262d"), "stand", "bork")
	hasan.set_meta("spk", "SPK_HASAN")
	hasan.position = g
	hasan.rotation.y = 0.75      # yüzü çay kütüğüne ve gelene (sırtı sofraya ve Nihat'a dönüktü)
	add_child(hasan)
	huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	huseyin.position = g + Vector3(1.4, 0, -0.3)
	huseyin.rotation.y = -0.65
	add_child(huseyin)
	# Kendi kütükleri arkalarında: "Çay molası, otur" deyince onlar da oturur (_ikizler_otur)
	for s: Soldier in [hasan, huseyin]:
		var kt := s.position - s.basis.z * KUTUK_ARA
		s.set_meta("kutuk", kt)
		if GModel.koy(self, "edirne_kutuk_tabure", kt, s.position.x * 40.0, {"ayak": Vector2(0.46, 0.46), "boy": 0.43, "kat": "ahsap"}) == null:
			Props.cyl(self, 0.22, 0.43, kt + Vector3(0, 0.215, 0), Color("7a5636"), Vector3.ZERO, 10)
	if EsyaModel.K38 and EsyaModel.var_mi("esya_cay_bardagi") and GModel.koy(self, "edirne_kutuk_tabure", g + Vector3(0.7, 0, 0.6), 30.0, {"uyum": "boy", "boy": 0.42, "kat": "ahsap"}) != null:
		var sini := Node3D.new()      # kütüğün üstünde bakır sini, ince belli bardaklar
		sini.position = g + Vector3(0.7, 0.42, 0.6)
		add_child(sini)
		EsyaModel.cay_servisi(sini, 0.26, 3)
	else:
		Props.cyl(self, 0.35, 0.05, g + Vector3(0.7, 0.35, 0.6), Color("8a6440"), Vector3.ZERO, 10)
		Props.cyl(self, 0.05, 0.35, g + Vector3(0.45, 0.17, 0.6), Color("5a4028"), Vector3.ZERO, 5)
		Props.cyl(self, 0.1, 0.16, g + Vector3(0.7, 0.46, 0.6), Color("b87a3a"), Vector3.ZERO, 8, 0.06)
		for i in 3:
			Props.cyl(self, 0.03, 0.06, g + Vector3(0.52 + i * 0.16, 0.41, 0.78), Color("c8603a"), Vector3.ZERO, 6, 0.024)
	# Boş kütük: "Çay molası. Otur." Nihat buraya oturur
	var ky := g + Vector3(0.5, 0, 1.75)
	_oturak = Mutfak.kati(self, Vector3(0.44, 0.44, 0.44), ky + Vector3(0, 0.22, 0))
	if GModel.koy(self, "edirne_kutuk_tabure", ky, 75.0, {"ayak": Vector2(0.5, 0.5), "boy": 0.45, "kat": "ahsap"}) == null:
		Props.cyl(self, 0.24, 0.45, ky + Vector3(0, 0.225, 0), Color("7a5636"), Vector3.ZERO, 10)
	Props.interactable(self, "guards", Vector3(3.0, 2.0, 1.6), g + Vector3(0.7, 1.0, 0))
	# Nöbetçinin arkasında 4a'da yendiği eşya parlar (D7_HUSEYIN_FAN, _CUBE, _TAPE): küp, bantlı kalkan ya da termos.
	# Yedek fesle geçildiyse yerde bir şey yok: fes Hüseyin'in başında
	if GameState.chapter_outcomes.get(4, "") == "4a.2":
		var b := g + Vector3(1.22, 0, 0.6)      # sofranın yanında
		if GameState.flags.get("guards_distracted", false):
			# Küp Hüseyin'in elinde (4a'da ona verildi; "elindeki renkli küpü çeviriyor"): yerde duruyordu
			var cube := Node3D.new()
			var cols := [Color("c8323a"), Color("2f5fa8"), Color("3a8a4a"), Color("f2d040"), Color("f4f1ea"), Color("e8803a")]
			Props.box(cube, Vector3(0.09, 0.09, 0.09), Vector3.ZERO, Color("1a1a1a"))
			for i in 9:
				Props.box(cube, Vector3(0.026, 0.026, 0.003), Vector3(-0.03 + (i % 3) * 0.03, -0.03 + (i / 3) * 0.03, 0.046), cols[(i * 5) % 6])
			var kup := EsyaModel.kup(EsyaModel.KUP_BIR_YUZ) if EsyaModel.K38 else null      # "Bir yüzü tamam"
			if kup != null:
				kup.scale = Vector3.ONE * 0.5          # çantadaki küple aynı model, 9 cm
				kup.position = Vector3(0, -0.062, 0)
				for c in cube.get_children():
					cube.remove_child(c)
					c.queue_free()
				cube.add_child(kup)
			huseyin.rig.hold_item(cube)
		elif GameState.flags.get("guards_taped", false):
			var sh := Blades.shield(self, Color("8a6440"))
			# Çay kütüğüne dayalı, kenarı yerde (bel hizasında havada duruyordu)
			sh.position = g + Vector3(0.7, 0.3, 0.6) + Vector3(0.5, 0, 0.87) * 0.33
			sh.rotation = Vector3(-0.2, 0.52, 0)
			load("res://scripts/npc/kavrama.gd").model_tak(sh, "shield_osm")
			_kalkan_bandi(sh)
		elif GameState.flags.get("guards_break", false) and Mutfak.esya(self, "esya_termos", b, Vector3(0.1, 0.3, 0.1), 40.0) == null:
			Props.cyl(self, 0.07, 0.3, b + Vector3(0, 0.15, 0), Color("c9ccd4"), Vector3.ZERO, 10, -1.0, 0.4)   # termos
	# İzler
	# İzin görünüşü okunan metinle aynı (çakmak yolunda kabuk değil kurum, kolonyada sayfa değil leke...)
	_trace("kitchen", CampDay.KADRI_FRONT + Vector3(2.6, 0, 1.8), _trace_look("kitchen"))
	_trace("tent", CampDay.LUTFI_POS + Vector3(-2.6, 0, 1.8), _trace_look("tent"))
	_trace("artillery", CampDay.URBAN_POS + Vector3(3.4, 0, 2.2), _trace_look("artillery"))
	_trace("market", Vector3(1.5, 0, 10.5), "thread")
	_trace("otag", Vector3(0.0, 0, -28.4), _trace_look("otag"))
	# Otağ yolu bugün de kapalı (Bölüm 6'nın nöbeti): iz nöbetçilerin önünde, onu taramaya izin var, geçmeye yok
	var kapi := KapiNobeti.kur(day, player, {"yer": Vector3(0, 0, -31.6), "yon": Vector3.BACK, "ara": 1.5, "dur_m": 2.0})
	kapi.soz = func(_kez: int, kim: Person) -> void:
		if not _busy:
			kim.emote("point")
			hud.bark("SPK_JANISSARY", "CL_BARK_J_HALT", 3.0, true)
	_tolga = Saha.kur(self, _truth, _tolga_kilik(), _item_suffix("tent", false) if _route == "B" else "")


## Kalkanın yüzüne yapışan gri bant: modelin kubbesini izler (kenarları kalkandan taşan, önünde duran düz bir çıtaydı).
## Ortadaki demir göbeğin üstünden değil, yanından geçer; yükseklik iki kenarda ayrı, üçgenlerin içinden ölçülür
func _kalkan_bandi(sh: Node3D) -> void:
	const N := 18
	const BOY := 0.56
	const EN := 0.056
	const KAY := 0.13
	const YOK := -9.0
	var d := Vector2.from_angle(deg_to_rad(35.0))
	var yan := Vector2(-d.y, d.x)
	var z := PackedFloat32Array()
	z.resize((N + 1) * 2)
	z.fill(YOK)
	var ters := sh.global_transform.affine_inverse()
	for m: MeshInstance3D in sh.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var x := ters * m.global_transform
		var f := m.mesh.get_faces()
		for t in range(0, f.size() - 2, 3):
			var a := x * f[t]
			var b := x * f[t + 1]
			var c := x * f[t + 2]
			var va := Vector2(a.x, a.y).dot(yan) - KAY
			var vb := Vector2(b.x, b.y).dot(yan) - KAY
			var vc := Vector2(c.x, c.y).dot(yan) - KAY
			if minf(va, minf(vb, vc)) > EN * 0.5 or maxf(va, maxf(vb, vc)) < -EN * 0.5:
				continue
			var A := Vector2((Vector2(a.x, a.y).dot(d) / BOY + 0.5) * N, va)
			var B := Vector2((Vector2(b.x, b.y).dot(d) / BOY + 0.5) * N, vb)
			var C := Vector2((Vector2(c.x, c.y).dot(d) / BOY + 0.5) * N, vc)
			var alan := (B - A).cross(C - A)
			if absf(alan) < 1e-9:
				continue
			for i in range(maxi(0, ceili(minf(A.x, minf(B.x, C.x)))), mini(N, floori(maxf(A.x, maxf(B.x, C.x)))) + 1):
				for s in 2:
					var q := Vector2(i, (s - 0.5) * EN)
					var u := (q - A).cross(C - A) / alan
					var v := (B - A).cross(q - A) / alan
					if u >= -0.001 and v >= -0.001 and u + v <= 1.001:
						z[i * 2 + s] = maxf(z[i * 2 + s], a.z + (b.z - a.z) * u + (c.z - a.z) * v)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var say := 0
	for i in N + 1:
		if z[i * 2] <= YOK or z[i * 2 + 1] <= YOK:      # kalkanın dışı
			continue
		for s in 2:
			var o := d * (float(i) / N - 0.5) * BOY + yan * (KAY + (s - 0.5) * EN)
			st.set_normal(Vector3(o.x, o.y, 0.45).normalized())
			st.add_vertex(Vector3(o.x, o.y, z[i * 2 + s] + 0.0025))
		say += 1
	if say < 2:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("9a9c9f")
	mat.roughness = 0.42
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	sh.add_child(mi)


func _build_city() -> void:
	city = ByzCity.new()
	city.yaya_yok = [Rect2(ByzCity.START.x - 3.2, ByzCity.START.z - 1.0, 7.6, 5.2)]      # Büro kapısı ile daktilonun önü
	city.with_cell = true          # Bölüm 6'daki hücrenin kendisi (zindan başka bir evin cephesindeydi)
	add_child(city)
	city.niko.look_target = player
	# Nihat artık oyuncu: Bölüm 6'daki kamera arkası görünüşü kaldırılır
	if city.nihat:
		city.nihat.queue_free()
	var cam_int := (city.saray_kok if city.saray_kok != null else city).get_node_or_null("Interact_nihat")
	if cam_int:
		cam_int.queue_free()
	theodoros = city.clerks[6]
	theodoros.look_target = player
	city.giustiniani.look_target = player
	city.emperor.look_target = player
	# Zindan: Bölüm 6'daki hücre (kançılaryanın batısında, doğu yüzü parmaklık); izi parmaklığın önünde
	var cz := ByzCity.CELL_START + Vector3(2.0, 0, 0)
	preload("res://scripts/level/el_yazi.gd").tabela(self, "ΦΥΛΑΚΗ", cz + Vector3(0.1, 3.3, 0), 34, Color("5a2a2a"), Vector3(0, 90, 0), 1.6)
	# İzler
	_trace("chancery", Vector3(-2.2, 0, -26.5), "ink")
	# G22: sur tarafının izleri (Giustiniani, çıkış kapısı) surdaki parçada: kök ötelenmişse sahne konumu city.sur_global
	_trace("walls", city.sur_global(ByzCity.GIUST_POS + Vector3(-2.8, 0, 3.2)), "thread")      # odun yığınının altında kalıyordu
	_trace("palace", ByzCity.EMPEROR_POS + Vector3(3.2, 0, 2.5), "wax")
	_trace("cell", cz + Vector3(0.9, 0, 0), _trace_look("cell"))
	_trace("outside", city.sur_global(ByzCity.EXIT_POS + Vector3(-3.2, 0, 0.2)), "flag")      # kapı ağzının ortası: açık kanadın dibindeyken kamera tahtaya bakıyor, hologram kanada giriyordu
	if _truth == "outside":      # "İzler kapıdan çıkıyor": bezin yanından geçide giden ayak izleri
		var ayak: Array = []
		Iz.yuru(ayak, [Vector3(-3.8, 0, 0.5), Vector3(-0.3, 0, 0.25), Vector3(3.2, 0, -0.2), Vector3(7.3, 0, -0.2)], 0, 707, 1.0)
		Iz.izler(_traces["outside"]["node"], ayak, Vector3(0.3, 0.8, -0.5).normalized(), func(_x: float, _z: float) -> float: return 0.0)
	if _truth == "cell":
		# Tolga bölüm boyunca hücrede (iz repliği "içeriden bir mırıltı" derken içeride kimse yoktu): dipte, sırtı parmaklığa
		# dönük oturur. Uçan Nihat'a tanık sayılmaz: rapora dek "persons" kümesinin dışında
		_mahkum = Person.new(_tolga_kilik())
		_mahkum.position = ByzCity.CELL_START + Vector3(-1.3, 0, 0.3)
		_mahkum.set_meta("spk", "SPK_TOLGA")
		add_child(_mahkum)
		_mahkum.set_activity("sit_ground")
		_mahkum.rotation.y = -PI * 0.5
		_mahkum.remove_from_group("persons")
		city.hucre_kapat()


## Kapının görünen hâli: pervazlı kasa, çökertme panolu kanat, pirinç kol ve tabela, memur masası ve daktilo; ilkel
## kutular gizlenir, çarpışmaları kalır
func _kapi_giydir() -> void:
	for n in door.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = false
	var of: RefCounted = preload("res://scripts/level/ofis.gd").new()
	var kasa := Color("7f858f")
	var kan := Color("566270")
	var pir := Color("c39a4a")
	for s: float in [-1.0, 1.0]:
		of.kutu(Transform3D(Basis.IDENTITY, Vector3(s * 0.62, 1.2, 0)), Vector3(0.14, 2.42, 0.2), 0.012, kasa)
		for z: float in [-1.0, 1.0]:
			of.kutu(Transform3D(Basis.IDENTITY, Vector3(s * 0.645, 1.22, z * 0.105)), Vector3(0.07, 2.46, 0.03), 0.01, kasa.lightened(0.08))
	of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 2.42, 0)), Vector3(1.4, 0.14, 0.2), 0.012, kasa)
	of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 2.52, 0)), Vector3(1.52, 0.06, 0.28), 0.016, kasa.lightened(0.08))
	of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(1.24, 0.05, 0.26), 0.012, Color("8d8a82"))      # eşik
	of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 1.19, 0.02)), Vector3(1.09, 2.3, 0.035), 0.004, kan.darkened(0.14))
	for z: float in [-1.0, 1.0]:      # kanat iskeleti: kayıtlar ve seren; araları çökertme pano
		var zz := 0.02 + z * 0.022
		for s: float in [-1.0, 1.0]:
			of.kutu(Transform3D(Basis.IDENTITY, Vector3(s * 0.475, 1.19, zz)), Vector3(0.14, 2.3, 0.022), 0.006, kan)
		for y: Array in [[0.16, 0.24], [0.98, 0.16], [1.56, 0.1], [2.26, 0.16]]:
			of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, y[0], zz)), Vector3(0.84, y[1], 0.022), 0.006, kan)
		for y: Array in [[0.6, 0.5], [1.3, 0.3]]:
			of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, y[0], 0.02 + z * 0.017)), Vector3(0.66, y[1], 0.018), 0.008, kan.lightened(0.05))
		of.boru(Vector3(0.44, 1.06, zz), Vector3(0.44, 1.06, zz + z * 0.05), 0.011, pir, "parlak", 10)
		of.boru(Vector3(0.45, 1.06, zz + z * 0.05), Vector3(0.32, 1.055, zz + z * 0.05), 0.010, pir, "parlak", 10)
		of.kutu(Transform3D(Basis.IDENTITY, Vector3(0.44, 1.03, zz + z * 0.013)), Vector3(0.045, 0.2, 0.006), 0.003, pir, "parlak")
	for y: float in [0.35, 1.2, 2.05]:      # menteşe
		of.boru(Vector3(-0.55, y - 0.05, -0.02), Vector3(-0.55, y + 0.05, -0.02), 0.012, pir.darkened(0.2), "parlak", 8)
	of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 1.84, -0.012)), Vector3(0.62, 0.3, 0.012), 0.005, pir, "parlak")
	of.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 1.84, -0.019)), Vector3(0.58, 0.26, 0.012), 0.004, Color("efe6cf"))
	for sx: float in [-0.285, 0.285]:
		of.boru(Vector3(sx, 1.965, -0.02), Vector3(sx, 1.965, -0.03), 0.007, pir.darkened(0.25), "parlak", 8)
	of.kur(door)
	for l in door.find_children("*", "Label3D", false, false):
		(l as Label3D).position = Vector3(0, 1.84, -0.03)
	# Modellerin boyu üstündekilerle birlikte: masa lambasıyla, daktilo kendi sehpasıyla (oyuncak kadar kalıyor, daktilo havada duruyordu)
	var dk := GModel.koy(door, "buro_daktilo", Vector3(1.3, 0, -0.35), 180.0, {"uyum": "boy", "boy": 1.0, "kat": "metal"})
	if dk != null:
		_kagit = SonRapor.yaprak(dk, Vector3(0.005, 0.889, -0.139), -29.4, Vector2(0.335, 0.215))      # kâğıt baştan dolu görünüyordu
	GModel.koy(door, "buro_memur_masasi", Vector3(2.45, 0, -0.2), 165.0, {"uyum": "boy", "boy": 1.25, "kat": "ahsap"})


## Büro'nun kapısı: tarlanın ortasında tek başına duran gri bir kapı. Rapor burada yazılır.
func _build_door() -> void:
	door = Node3D.new()
	var base := CampDay.SPAWN + Vector3(0, 0, 2.6) if branch == "7a" else ByzCity.START + Vector3(0, 0, 2.6)
	door.position = base
	add_child(door)
	var frame := Color("8a8f98")
	# Kasa ve kanat katı: tarladaki kapının içinden yürünmesin (çevresinden dolanılır)
	Props.make_solid(Props.box(door, Vector3(0.14, 2.4, 0.2), Vector3(-0.62, 1.2, 0), frame))
	Props.make_solid(Props.box(door, Vector3(0.14, 2.4, 0.2), Vector3(0.62, 1.2, 0), frame))
	Props.box(door, Vector3(1.38, 0.14, 0.2), Vector3(0, 2.4, 0), frame)
	Props.make_solid(Props.box(door, Vector3(1.1, 2.3, 0.06), Vector3(0, 1.15, 0.02), Color("5a6470")))
	Props.ball(door, 0.04, Vector3(0.4, 1.1, -0.04), Color("d8b070"), Vector3.ONE, 6)
	Props.box(door, Vector3(0.5, 0.22, 0.02), Vector3(0, 1.8, -0.02), Color("efe6cf"))
	Props.label(door, tr("UI_CH7_DOOR_SIGN_1") + "\n" + tr("UI_CH7_DOOR_SIGN_2"), Vector3(0, 1.8, -0.035), 14, Color("2a2a30"), Vector3(0, 180, 0), 0.48)
	# Kapının önünde daktilo masası
	Props.box(door, Vector3(0.8, 0.05, 0.5), Vector3(1.4, 0.75, -0.3), Color("6a4a30"))
	var tb := Props.solid(door, Vector3(0.8, 0.78, 0.5), Vector3(1.4, 0.39, -0.3), Color.WHITE)      # daktilo masası katı
	tb.get_child(0).visible = false
	for k in 4:
		Props.cyl(door, 0.025, 0.75, Vector3(1.1 + (k % 2) * 0.6, 0.375, -0.5 + (k / 2) * 0.4), Color("4a3020"), Vector3.ZERO, 4)
	Props.box(door, Vector3(0.36, 0.12, 0.26), Vector3(1.4, 0.84, -0.3), Color("2a2a30"))
	Props.box(door, Vector3(0.3, 0.2, 0.01), Vector3(1.4, 1.0, -0.2), Color("f4f1ea"), Vector3(-15, 0, 0))
	if GModel.acik() and GModel.var_mi("buro_daktilo"):
		_kapi_giydir()
	Props.interactable(door, "report", Vector3(2.6, 2.4, 1.2), Vector3(0.7, 1.2, -0.3))


## İz repliği oyuncunun gerçekte yaptığına göre. Mektup sarayda mühürlendi, (açıldıysa) çıkış kapısında açıldı:
## sarayda balmumu damlası, kırık mühür parçaları kapıda.
func _trace_key(loc: String) -> String:
	if loc == "palace":
		return "D7_N_TRACE_PALACE_WAX" if GameState.flags.get("letter_opened", false) else "D7_N_TRACE_PALACE_SEALED"
	if loc == "otag" and not GameState.flags.get("has_kaftan", false):
		return "D7_N_TRACE_OTAG_PLAIN"          # kaftan yalnız pazar yolunda: düğme değil püskül ipliği
	return "D7_N_TRACE_%s" % loc.to_upper() + _item_suffix(loc, true)


## İz ve hologram, Bölüm 6'da gerçekten gösterilen eşyaya göre: mutfak leblebi ya da çakmak, çadır kitap/termos/kolonya,
## top bant/çakmak/telefon/küp; zindanda leblebi kabuğu yalnız çantada leblebi varsa.
func _item_suffix(loc: String, trace: bool) -> String:
	match loc:
		"kitchen":
			return "" if GameState.flags.get("leblebi_given", false) else "_FIRE"
		"tent":
			var t := GameState.showed_first("lutfi", ["book", "thermos", "cologne"])
			return "" if t in ["book", ""] else "_" + t.to_upper()
		"artillery":
			if GameState.flags.get("cannon_taped", false):
				return "_TAPE" if trace else ""
			var a := GameState.showed_first("urban", ["lighter", "phone", "cube"])
			if a == "lighter" and trace and "cologne" in GameState.bag:
				return ""                   # eski iz: çakmak kokusu, kolonyayla karışık
			return "_" + a.to_upper() if a != "" else ("_TAPE" if trace else "")
		"cell":
			return "" if not trace or "chickpeas" in GameState.bag else "_CARD"
	return ""


## İz repliğinin ve hologramın anlattığı şey 6'da gerçekten oldu mu? Olmadıysa yalnız izin sıcaklığı söylenir (çakmağı hiç
## görmeyen Kadri'nin ocağında "çakmak kokusu", keçiyi yakalamayan Tolga'nın pazarında "keçiyle boğuşmuş fes" vardı)
func _kanit(loc: String) -> bool:
	match loc:
		"kitchen":
			return GameState.flags.get("leblebi_given", false) or GameState.showed("kadri", "lighter")
		"tent":
			return GameState.showed_first("lutfi", ["book", "thermos", "cologne"]) != ""
		"artillery":
			return GameState.flags.get("cannon_taped", false) or GameState.showed_first("urban", ["lighter", "phone", "cube"]) != ""
		"market":
			return GameState.flags.get("goat_caught", false)
		"cell":
			return loc == _truth                # "içeriden bir mırıltı": içeride biri varsa
	return true


func _trace_look(loc: String) -> String:
	var s := _item_suffix(loc, true)
	if loc in ["kitchen", "tent", "artillery"] and _iz_turu(loc) != "cold" and not _kanit(loc):
		# Uğradı ama o eşyayı göstermedi: mutfakta ıslak kâse (4'teki bulaşık) ya da çay lekesi (termos), öbürlerinde fes ipliği
		return "thread" if loc != "kitchen" else ("tea" if _takas else "dish")
	match loc:
		"otag":
			return "button" if GameState.flags.get("has_kaftan", false) else "tassel"
		"kitchen":
			return "soot" if s == "_FIRE" else "shells"
		"tent":
			return {"_COLOGNE": "stain", "_THERMOS": "tea"}.get(s, "page")
		"artillery":
			return {"_TAPE": "tape", "_CUBE": "sticker", "_PHONE": "phone"}.get(s, "soot")
		"cell":
			return "card" if s == "_CARD" else "shells"
	return "none"


func _iz_turu(loc: String) -> String:
	return "hot" if loc == _truth else ("warm" if _was_there(loc) else "cold")


func _trace(loc: String, pos: Vector3, look: String) -> void:
	var kok := Node3D.new()
	kok.position = pos
	add_child(kok)
	var n := Node3D.new()           # yerdeki eşya: soğuk izde tarama bitince söner (_sogut)
	n.name = "Esya"
	kok.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(loc)
	match look:
		"shells":
			# Görünür bir kabuk yığını (tek tek 2 cm'lik taneler birkaç metreden seçilmiyordu)
			for i in 22:
				Props.ball(n, 0.035, Vector3(rng.randf_range(-0.35, 0.35), 0.015, rng.randf_range(-0.3, 0.3)), Color("d9b98a"), Vector3(1.2, 0.55, 1.0), 6)
		"page":
			# Yırtık sayfa: yerde yatan gerçek kâğıt, yanında kopan parçası
			Mutfak.esya(n, "esya/el/esya_not_yapragi", Vector3(0, 0.004, 0), Vector3(0.32, 0.012, 0.42), 25.0, {"e": Mutfak.YATIK})
			Mutfak.esya(n, "esya/el/esya_not_yapragi", Vector3(0.3, 0.004, 0.14), Vector3(0.09, 0.01, 0.12), -50.0, {"e": Mutfak.YATIK})
		"soot":
			Leke.leke(n, Vector3(0, 0.006, 0), Vector2(0.95, 0.8), Color(0.06, 0.05, 0.045, 0.92))
			Leke.leke(n, Vector3(0.28, 0.008, 0.2), Vector2(0.45, 0.32), Color(0.06, 0.05, 0.045, 0.7), 0.6)
		"thread":
			# Çantadan sökülmüş üç iplik: kıvrıla kıvrıla yatar
			for i in 3:
				var ip: Array = []
				var a := rng.randf_range(0.0, TAU)
				var q := Vector3(-0.1 + i * 0.1, 0.012, 0.0)
				for k in 9:
					a += rng.randf_range(-0.75, 0.75)
					var q2 := q + Vector3(cos(a), 0, sin(a)) * 0.05
					q2.y = 0.012 + 0.006 * (k % 2)
					ip.append([q, q2, 0.0045])
					q = q2
				Mutfak.direkler(n, ip, Color("b3262d") if i != 1 else Color("141414"), 3 + i)
		"ink":
			Leke.leke(n, Vector3(0, 0.006, 0), Vector2(0.55, 0.46), Color(0.09, 0.05, 0.14, 0.95), 0.3)
			for k in 5:
				var ka := rng.randf_range(0.0, TAU)
				var kb := rng.randf_range(0.05, 0.11)
				Leke.leke(n, Vector3(cos(ka) * 0.32, 0.007 + k * 0.0004, sin(ka) * 0.3), Vector2(kb, kb * 1.2), Color(0.09, 0.05, 0.14, 0.95), ka)
			Mutfak.esya(n, "esya/el/esya_not_yapragi", Vector3(0.32, 0.004, 0.12), Vector3(0.22, 0.01, 0.3), -20.0, {"e": Mutfak.YATIK})
		"wax":
			# Damlayıp donmuş mühür mumu: bir büyük, çevresinde küçük damlalar
			Props.ball(n, 0.07, Vector3(0, 0.006, 0), Color("a01c22"), Vector3(1.0, 0.2, 0.86), 12)
			for k in 6:
				var wa := k * TAU / 6.0 + rng.randf_range(-0.3, 0.3)
				Props.ball(n, rng.randf_range(0.012, 0.026), Vector3(cos(wa), 0, sin(wa)) * rng.randf_range(0.1, 0.17) + Vector3(0, 0.004, 0), Color("a01c22"), Vector3(1.0, 0.25, 1.0), 8)
		"stain":
			Leke.leke(n, Vector3(0, 0.006, 0), Vector2(0.6, 0.48), Color(0.66, 0.7, 0.34, 0.72), 0.4)          # kolonya lekesi (limonlu)
			Leke.leke(n, Vector3(0.3, 0.007, 0.12), Vector2(0.16, 0.12), Color(0.66, 0.7, 0.34, 0.72))
		"tea":
			Leke.leke(n, Vector3(0, 0.006, 0), Vector2(0.52, 0.42), Color(0.3, 0.13, 0.04, 0.85), 0.5)          # çay lekesi
			Leke.leke(n, Vector3(0.27, 0.007, 0.1), Vector2(0.15, 0.12), Color(0.3, 0.13, 0.04, 0.85))
		"dish":
			# Dünkü bulaşık: ıslak toprak, unutulmuş iki boş kâse (biri ağzı aşağı kurumaya bırakılmış)
			Leke.leke(n, Vector3(0, 0.006, 0), Vector2(0.8, 0.62), Color(0.13, 0.09, 0.06, 0.8), 0.3)
			Leke.leke(n, Vector3(0.38, 0.007, 0.16), Vector2(0.26, 0.2), Color(0.13, 0.09, 0.06, 0.7), 1.1)
			for sx: float in [-1.0, 1.0]:
				var ks := _kase_modeli(sx > 0.0)
				ks.position = Vector3(sx * 0.1, 0.002, sx * 0.05)
				n.add_child(ks)
		"button":
			# Kaftanın kubbeli yaldız düğmesi, ucunda kopan mor ipliği
			Props.ball(n, 0.026, Vector3(0, 0.014, 0), Color("d8a840"), Vector3(1.0, 0.7, 1.0), 14)
			Props.cyl(n, 0.027, 0.006, Vector3(0, 0.004, 0), Color("a87c28"), Vector3.ZERO, 14)
			_iplik(n, Vector3(0.03, 0.006, 0.0), 0.3, 6, 0.0022, Color("7a3a8a"), rng, 5)
		"tassel":
			# Fesin püskülünden kopmuş birkaç kırmızı iplik
			Props.ball(n, 0.011, Vector3(-0.092, 0.008, 0.0), Color("9a2028"), Vector3(1.3, 0.8, 1.0), 10)
			for i in 8:
				_iplik(n, Vector3(-0.085, 0.006 + 0.001 * (i % 3), -0.004 + i * 0.0011), -0.30 + i * 0.085, 6, 0.0017, Color("b3262d") if i % 3 else Color("8a1c24"), rng, 7 + i, 0.22)
		"tape":
			_bez(n, Vector2(0.32, 0.05), 0.012, Color("8f9194"), 30.0, 0.35)      # gri bant parçası
		"sticker":
			_bez(n, Vector2(0.06, 0.06), 0.004, Color("c8323a"), 15.0, 0.4)       # küpün çıkartması
		"phone":
			Leke.leke(n, Vector3(0, 0.005, 0), Vector2(0.14, 0.24), Color(0.16, 0.13, 0.11, 0.8), deg_to_rad(20.0))  # tozda telefon izi
		"card":
			# Kartvizit (gerçeğinden büyük: seçilsin)
			Mutfak.esya(n, "esya/el/esya_kart_sigorta", Vector3(0, 0.004, 0), Vector3(0.18, 0.006, 0.11), 35.0, {"e": Mutfak.YATIK})
		"flag":
			_bez(n, Vector2(0.55, 0.38), 0.035, Color("efeae0"), 40.0, 0.9)
			if GameState.flags.get("letter_opened", false):
				# Mektup burada açıldı: kırık kırmızı mühürün iki yarısı ve balmumu kırıntıları
				for sx in [-1.0, 1.0]:
					Props.cyl(n, 0.05, 0.02, Vector3(0.28 + sx * 0.05, 0.01, 0.12), Color("b3262d"), Vector3(0, sx * 25.0, 0), 8)
				for k in 5:
					Props.ball(n, 0.012, Vector3(0.2 + rng.randf_range(-0.1, 0.12), 0.006, 0.05 + rng.randf_range(-0.08, 0.1)), Color("a8182a"), Vector3.ONE, 4)
	var marker := Props.ring(kok, 0.24, 0.3, Vector3(0, 0.02, 0), Color("6ff2c8"), Vector3.ZERO, 1.5)
	marker.name = "Marker"
	Props.interactable(kok, "trace:" + loc, Vector3(1.2, 0.8, 1.2), Vector3(0, 0.4, 0))
	_traces[loc] = {"node": kok, "kind": _iz_turu(loc), "look": look}


## Boş toprak kâse (yıkanmış)
func _kase_modeli(ters := false) -> Node3D:
	var n := Node3D.new()
	var b := Mutfak.Boya.new()
	Mutfak.kase(b, Vector3.ZERO, 0.0, 1.0, ters, 1 if ters else 0)
	b.kur(n, "Kase")
	n.set_meta("kaba", true)      # kâse cebe girmez (ElEsya)
	return n


## Yerde kıvrılıp yatan kopuk iplik
func _iplik(n: Node3D, bas: Vector3, yon: float, adim: int, r: float, renk: Color, rng: RandomNumberGenerator, tohum: int, kivrim := 0.45) -> void:
	var ip: Array = []
	var a := yon
	var q := bas
	for k in adim:
		a += rng.randf_range(-kivrim, kivrim)
		var q2 := q + Vector3(cos(a), 0, sin(a)) * 0.032
		q2.y = bas.y + 0.004 * (k % 2)
		ip.append([q, q2, r])
		q = q2
	Mutfak.direkler(n, ip, renk, tohum)


## Soğuk iz: tarayıcının gördüğü eşya yanılgıymış, söner; yerinde bir tavuk tüyü kalır (D7_N_COLD). Tüy tarama bitmeden
## görünmez: oyuncu saat harcamadan soğuk izi seçemesin
func _sogut(node: Node3D) -> void:
	var e := node.get_node_or_null("Esya") as Node3D
	if e:
		var tw := create_tween()
		tw.tween_property(e, "scale", Vector3.ONE * 0.02, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await tw.finished
		e.queue_free()
	Mutfak.esya(node, "esya/el/esya_tuy_kalem", Vector3(0, 0.006, 0), Vector3(0.024, 0.02, 0.17), 35.0, {"e": Mutfak.YATIK})


## Yere düşmüş kumaş ya da bant parçası: kıvrımlı tek ağ, kenarları yere değer
func _bez(parent: Node3D, boy: Vector2, kabar: float, renk: Color, yaw: float, puruz: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 14
	var nz := 10
	for j in nz + 1:
		for i in nx + 1:
			var u := float(i) / nx - 0.5
			var v := float(j) / nz - 0.5
			var kenar := (1.0 - pow(absf(u) * 2.0, 4.0)) * (1.0 - pow(absf(v) * 2.0, 4.0))
			var y := 0.005 + kabar * (0.25 + 0.75 * kenar) * (0.5 + 0.5 * sin(u * 13.0 + 3.0 * sin(v * 5.0))) * (0.6 + 0.4 * cos(v * 9.0 + u * 4.0))
			st.set_uv(Vector2(u + 0.5, v + 0.5))
			st.add_vertex(Vector3((u + 0.03 * sin(v * 11.0)) * boy.x, y, (v + 0.03 * sin(u * 9.0)) * boy.y))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for t: int in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(t)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Bez"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = puruz
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.rotation_degrees.y = yaw
	mi.set_meta("no_walk", true)
	parent.add_child(mi)


## Tolga Bölüm 6'da buradan geçti mi? (Sıcak iz: hâlâ burada. Ilık iz: geçmiş.)
func _was_there(loc: String) -> bool:
	if branch == "7a":
		# Tanığın dediğiyle aynı: Kadri "geldi, leblebi gösterdi", Urban "geldi" derken iz soğuk çıkıyordu
		match loc:
			"kitchen":
				return _kadri_no_key() != "D7_KADRI_NO_PLAIN"
			"tent":
				return GameState.has_met("lutfi") or GameState.showed_first("lutfi", ["book", "thermos", "cologne"]) != ""
			"artillery":
				return GameState.showed_first("urban", ["phone", "lighter", "cube", "tape"]) != ""
		return loc == "market" or loc == "otag"
	match loc:
		"chancery":
			return true
		"walls", "palace", "outside":
			return _truth != "cell"
		"cell":
			return GameState.chapter_outcomes.get(4, "") == "4b.3"      # dün geceyi burada geçirdi
	return false


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH7_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH7_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	# "Kapı var, bina yok": kapıya bakar (sırtı dönük söylüyordu, daktilonun yeri de görülmüyordu), sonra ordugâha döner
	var start := door.position + Vector3(0.35, 0.05, -3.3)
	player.global_position = start
	player.face(door.position + Vector3(0.35, 1.15, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await _n("D7_N_ARRIVE")
	await _bak(start + Vector3(0, 1.4, -10.0), 0.8)
	# Müfide'nin telsiz talimatı oyuncu yürürken akar (31 sn donuktu). Saat yalnız tarama ve konuşmayla ilerler.
	# Bu sırada tarama ya da konuşma başlarsa talimatın kalanı onun bitmesini bekler (iş talimatı bekliyordu: sıcak izi ilk
	# dakikada bulan oyuncu 25 sn donuk kalıyordu)
	phase = "free"
	Lore.scatter(self, "7")
	player.frozen = false
	if player.tarayici:
		player.tarayici.tanit(hud)
	_update_objective()
	_giris_sozu()
	if GameState.autotest:
		await _auto()
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _end_chapter()


## Tarayıcının nasıl okunduğu ilk taramadan önce söylenir; ilk izi çoktan bulmuş oyuncuya rapor başında anlatılmaz
func _giris_sozu() -> void:
	await hud.soz_akisi([["SPK_MUFIDE", "D7_M_BRIEF"], ["SPK_NIHAT", "D7_N_BRIEF"], ["SPK_MUFIDE", "D7_M_BUDGET"]], {"bekle": _is_soyler})
	# Raporu erken açıp "daha değil" diyen oyuncu da duyar (açıkken deneniyor, bir daha söylenmiyordu)
	while is_inside_tree() and _outcome == "" and (_reporting or _busy) and not GameState.autotest:
		await get_tree().process_frame
	if is_inside_tree() and _outcome == "" and _scanned.is_empty() and not _goruldu and not _reporting:
		hud.soz_akisi([["SPK_NIHAT", "D7_N_SCANNER"]], {"bekle": _is_soyler})


func _update_objective() -> void:
	var h := int(_hour)
	var m := int(round((_hour - h) * 60.0))
	var clock := "%02d:%02d" % [h, m]
	var ids: Array = []
	for loc in _traces:
		ids.append("trace:" + loc)
	var kapida := {"report": tr("UI_OBJ7_REPORT_SPOT")}
	if _goruldu:      # iş belli: geriye rapor kaldı ("izleri bul" yazmaya devam ediyordu)
		hud.set_objective(tr("UI_OBJ7_DON") % clock, null, 0.3, _yakada(hud.spots(["report"], Callable(), kapida, 0.3)))
		return
	if (_scanned.has(_truth) or _tolgaya_gidiyor()) and is_instance_valid(_tolga):
		var iz_de: Array = [[func(): return _tolga if (_gor_bekle > 40.0 or phase == "git") and is_instance_valid(_tolga) else null, "", 1.9]]
		hud.set_objective(tr("UI_OBJ7_GOR") % clock, null, 0.3, iz_de + ([] if phase == "git" else hud.spots(["report"], Callable(), kapida, 0.3)))
		return
	if _scanned.size() + _talked.size() >= 1 or _hour >= SUNSET - 1.0:
		ids.append("report")      # ilk izden ya da ilk tanıktan sonra rapor kapısı da adıyla işaretli (dönüş yolu aranıyordu)
	hud.set_objective(tr("UI_OBJ7") % [clock, _scanned.size()], null, 0.3, _yakada(hud.spots(ids,
		func(id): return _scanned.has(str(id).trim_prefix("trace:")), kapida, 0.3)))


## Saat harcar. Güneş batarsa rapor zorunlu olur.
func _spend(hours: float) -> void:
	_hour += hours
	_update_objective()
	if _hour >= SUNSET and not _reporting and _outcome == "":
		_reporting = true
		_busy = true                 # gün batımı anlatılırken yeni tarama/konuşma başlamasın (rapor üstüne biniyordu)
		player.frozen = true
		# Kapıya dönülür (rapor pazarda, surda ya da havada yazılıyordu); söz batan güneşe bakarken söylenir
		await hud.fade_to(1.0, 0.6)
		if player.powers:
			player.powers.set_flying(false)
			player.powers.set_cloak(false)
		_daktilo_basina()
		player.face(player.global_position + (Vector3(-1.5, 3.2, -30.0) if day else Vector3(30.0, 5.0, -2.0)))
		_aksam_isigi()
		if city:
			await city.alan_gecis(player.global_position)
		await hud.fade_to(0.0, 0.8)
		await _n("D7_N_SUNSET")
		await _report()
	elif _hour < SUNSET:
		_gunes_ilerlesin()


var _kagit: Label3D      # daktilodaki kâğıdın yazısı: rapor yazıldıkça dolar

## Raporu oyuncu yazar; harfler kâğıda da düşer
func _raporu_yaz(metin: String) -> void:
	var bas := tr("UI_CH7_REPORT_HEAD")
	var dus := func(m: String) -> void:
		if is_instance_valid(_kagit):
			_kagit.text = bas + "\n" + m
	_bak(door.global_position + Vector3(1.3, 1.02, -0.2), 0.4)
	player._fov_to(0.7, 0.5)
	await RaporYaz.yaz(hud, bas, metin, true, 0.03, 0.35, dus)
	player._fov_to(1.0, 0.5)


func _daktilo_basina() -> void:
	player.velocity = Vector3.ZERO
	player.global_position = door.global_position + Vector3(1.4, 0.05, -1.3)
	player.face(door.global_position + Vector3(1.4, 0.9, -0.3))


## 17:00: "Güneş batıyor". Batı ordugâhta −z, şehirde +x (make_sunset güneşi doğuya koyar, Bölüm 12B gibi düzeltilir)
func _aksam_isigi() -> void:
	if day:
		day.aksam()
	elif city:
		city.make_sunset()
		city._sun.rotation_degrees = Vector3(-9, 80, 0)


## Her konuşma ve taramadan sonra güneş biraz alçalır, gölgeler uzar; parlaklık kısılmaz. Adım adım: gök yansıması her
## güneş değişiminde yeniden kurulur, her karede çevirmek pahalı
func _gunes_ilerlesin() -> void:
	var g: DirectionalLight3D = day._sun if day else city._sun
	if g == null:
		return
	if not g.has_meta("ogle"):
		g.set_meta("ogle", g.rotation_degrees)
		g.set_meta("ogle_guc", g.light_energy)
	var ogle: Vector3 = g.get_meta("ogle")
	var k := clampf((_hour - START_HOUR) / (SUNSET - START_HOUR), 0.0, 1.0)
	var bas := g.rotation_degrees
	var son := Vector3(lerpf(ogle.x, -24.0, k), lerpf(ogle.y, 168.0 if day else 96.0, k), 0.0)
	var guc0 := g.light_energy
	var guc1 := float(g.get_meta("ogle_guc")) * lerpf(1.0, 1.2, k)
	for i in 8:
		await get_tree().create_timer(0.12, false).timeout
		if not is_instance_valid(g) or _reporting:
			return
		g.rotation_degrees = bas.lerp(son, (i + 1) / 8.0)
		g.light_energy = lerpf(guc0, guc1, (i + 1) / 8.0)


func _time_left() -> bool:
	return _hour < SUNSET


# ---------------------------------------------------------------- izler

func _scan(loc: String) -> void:
	if _busy or _scanned.has(loc):
		return
	_busy = true
	player.frozen = true
	var node: Node3D = _traces[loc]["node"]
	player.face(node.global_position + Vector3(0, 0.1, 0))
	var ta := player.tarayici
	if ta:
		player.tarayici_ac(true)
		ta.tara_basla(node)
	hud.set_prompt("")
	for i in 5:
		hud.set_red_progress((i + 1) / 5.0, tr("UI_SCANNING"))
		if is_instance_valid(ta):
			ta.tara_ilerle((i + 1) / 5.0)
		Audio.sfx("radio_beep", -20.0, 1.5 + i * 0.12)      # tarayıcı her adımda öter (sessizdi)
		await _wait(0.2)
	hud.set_red_progress(0.0)
	_scanned[loc] = true
	var marker := node.get_node_or_null("Marker")
	if marker:
		marker.queue_free()
	var kind: String = _traces[loc]["kind"]
	if is_instance_valid(ta):
		ta.tara_bitti(tr("UI_IZ_FEATHER" if kind == "cold" else IZ_AD.get(_traces[loc]["look"], "UI_TARA_DIP")), tr({"hot": "UI_TARA_SICAK", "warm": "UI_TARA_ILIK"}.get(kind, "UI_TARA_SOGUK")))
	if kind != "hot":
		_update_objective()      # "taranan iz" sayısı söz bitene dek eski kalıyordu
	player.frozen = kind == "hot"      # sıcak izde hologram izlenecek; ötekilerde söz yürürken duyulur (her izde 12 sn donuktu)
	# Soğuk iz: Tolga buraya hiç gelmedi; ona ait kanıtı anlatan özel replik okunmaz
	if kind != "cold" and _kanit(loc):
		await _n(_trace_key(loc))
		if loc == "outside" and GameState.flags.get("letter_opened", false):
			await _n("D7_N_TRACE_PALACE")   # "Kırık bir mühür. Kırmızı balmumu..."
	var son := "D7_N_WARM"
	match kind:
		"hot":
			await _holo(loc)
			son = "D7_N_HOT"
		"cold":
			await _sogut(node)
			son = "D7_N_COLD"
	Lore.scatter(self, "7")
	player.frozen = false
	_busy = false
	_iz_sozu(son)
	while GameState.autotest and hud.chain_busy():
		await get_tree().process_frame
	await _spend(SCAN_COST)
	if kind == "hot" and not _reporting and _outcome == "":
		await _sicak_sonrasi(loc)


## Sıcak izden sonrası orada yaşanır: şehirde iz kapıdan çıkar ya da hücredeki görülür; ordugâhta Tolga aranır (_gozetle)
func _sicak_sonrasi(loc: String) -> void:
	if not loc in ["outside", "cell"]:
		return
	while _iz_tut >= 0.0:
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	if _reporting or phase != "free" or player.global_position.distance_to((_traces[loc]["node"] as Node3D).global_position) > 9.0:
		return
	_busy = true
	if loc == "outside":
		await _bak(city.sur_global(ByzCity.EXIT_POS + Vector3(2.0, 1.5, 0)))
		await _n("D7_N_FOUND_OUT")
	else:
		player.frozen = true
		await _hucre_gor(true)
		player.frozen = false
	_goruldu = true
	_busy = false
	_update_objective()


## Hücredeki Tolga görülür. yerinde: göz önünde (kararma yok), dipten kalkıp parmaklığa yürür
func _hucre_gor(yerinde: bool) -> void:
	var m := _mahkum
	m.add_to_group("persons")
	var on := ByzCity.CELL_START + Vector3(-0.6, 0, 0.3)
	if yerinde:
		await _bak(m.global_position + Vector3(0, 0.8, 0))
		# Yalnız bu satır beklenir: zincirin bitmesi beklenirse, zincir de `_busy`nin düşmesini beklediğinden (giriş sözünün
		# `bekle`si) ikisi birbirini sonsuza dek bekliyor, oyuncu hücrenin önünde donuk kalıyordu
		var bitti := [false]
		var soyle := func() -> void:
			await _n("D7_N_FOUND_CELL")
			bitti[0] = true
		soyle.call()
		if not Stage.fast():
			m.set_activity("")
			var tw := create_tween()
			tw.tween_property(m, "rotation:y", PI * 0.5, 0.8).set_trans(Tween.TRANS_SINE)
			tw.tween_property(m, "position", on, 0.9)
			await tw.finished
			m.set_activity("sit_ground")
		while not bitti[0]:
			await get_tree().process_frame
	else:
		m.position = on
		m.rotation.y = PI * 0.5            # parmaklığa (doğuya) dönük
		player.face(m.global_position + Vector3(0, 0.8, 0))
		await hud.fade_to(0.0, 0.6)
		await _n("D7_N_FOUND_CELL")
	m.position = on
	m.rotation.y = PI * 0.5
	m.talking = true
	await _say("SPK_TOLGA", "D7_T_CELL" if GameState.chapter_outcomes.get(4, "") == "4b.3" else "D7_T_CELL_FIRST")
	m.talking = false
	await _n("D7_N_FOUND_CELL2")


## 7a: Tolga'yı arayan göz. Sıcak izden sonra 17 m'den, izsiz arayan 9 m'den fark eder
func _gozetle(delta: float) -> void:
	if not is_instance_valid(_tolga):
		return
	_is_t -= delta
	if _is_t <= 0.0:
		_is_t = 5.0
		_is_sayac += 1
		Saha.isle(_tolga, _truth, _is_sayac)
	var sicak := _scanned.has(_truth) or _tolgaya_gidiyor()
	if sicak and not _goruldu:
		_gor_bekle += delta
	if _goruldu or _busy or (_reporting and not _tolgaya_gidiyor()) or player.frozen or _iz_tut >= 0.0 or hud.is_choosing() or (player.powers and player.powers.flying) \
			or not Saha.gorunur(player, _tolga, 17.0 if sicak else 9.0, _route == "B"):
		_gor_t = 0.0
		return
	_gor_t += delta
	if _gor_t < 0.35:
		return
	_gor_t = -0.6
	# Çarpışmasız örtüler de (çadır bezi, tente) görüşü keser
	if hud._mesh_between(get_tree().current_scene, player, _tolga, player.camera.global_position, _tolga.global_position + Vector3(0, 1.05 if _route == "B" else 1.45, 0)) == null:
		_tolga_goruldu()


## "Şüpheli tespit edildi. Uzaktan. Fark etmedi." Rapordan önce, oyuncu onu kendisi görünce
func _tolga_goruldu() -> void:
	_busy = true
	_goruldu = true
	player.frozen = true
	hud.set_prompt("")
	hud.set_chase("", 0.0)      # yakınlık çubuğu tam yüzünün üstüne geliyordu
	await _bak(_tolga.global_position + Vector3(0, 0.85 if _route == "B" else 1.15, 0))
	await _tolga_seyret()
	player.frozen = false
	_busy = false
	_update_objective()
	hud.soz_akisi([["SPK_NIHAT", "D7_N_FOUND2"]])
	while GameState.autotest and hud.chain_busy():
		await get_tree().process_frame


## Uzaktan ama yaklaştırılmış bakış; Tolga işini bırakmadan söylenir
func _tolga_seyret() -> void:
	var uz := maxf(player.global_position.distance_to(_tolga.global_position), 1.0)
	player._fov_to(clampf(3.9 / uz, 0.3, 0.8), 1.0)      # kalabalıkta bir nokta kadardı, kimin bulunduğu seçilmiyordu
	await _n("D7_N_FOUND")
	# Mutfakta: leblebi ya da çakmak; hiçbiri gösterilmediyse sessizce işini yapar
	if _route != "A" or _kanit("kitchen"):
		_tolga.add_to_group("persons")      # portresi ve kadrajı kendisi olsun
		_tolga.talking = true
		await _say("SPK_TOLGA", "D7_T_FAR_" + _route + ("_FIRE" if _route == "A" and not GameState.flags.get("leblebi_given", false) else ""))
		_tolga.talking = false
		_tolga.remove_from_group("persons")
	else:
		await _wait(1.5)
	player._fov_to(1.0, 0.6)


## Baş yumuşakça döner (ışınlanır gibi çevriliyordu)
func _bak(p: Vector3, sure := 0.55) -> void:
	await Stage.oyuncu_don(player, p, sure)


## Hologram sözde anlatılanı yapar: leblebiyi döker, kitabı sallar, bandı dolar, poliçeyi gösterir, bayrağı sallar
## (çay karıştırıyor, kâğıt okuyor, boş elle değnek savuruyordu). Hücrede form okur
func _holo_act(holo: Person, loc: String) -> void:
	await _wait(0.45)
	if not is_instance_valid(holo) or not holo.has_meta("hareket"):
		return
	Saha.oynat(holo, holo.get_meta("esya"), holo.get_meta("hareket"))
	await _wait(3.0)
	if is_instance_valid(holo) and loc == "kitchen":
		holo.emote("wave")      # "Aşçıya el sallıyor"


## Tolga'nın bugünkü kılığı (hologram, uzaktaki, zindandaki): fes gerçek durumuyla; mutfakta önlük, kaftan yolunda kaftan
func _tolga_kilik() -> Dictionary:
	var p := {"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "skin": Color("e6ad88"),
		"hat": "fez" if GameState.flags.get("fez", true) else "none"}
	if branch == "7a":
		if _route == "Y" or _takas:
			p["robe"] = Color("7a3a8a")
		elif _route == "A":
			p["apron"] = Color("e8e2d4")
	return p


## Hologram görünüşü: camgöbeği, taramalı, kenarı parlak; yüz, önlük ve kaftan seçilsin diye kişinin kendi dokusunun açıklığıyla
const HOLO_KOD := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform float dokulu = 0.0;
uniform vec3 taban : source_color = vec3(0.6);
uniform vec3 renk : source_color = vec3(0.35, 0.95, 1.0);
void fragment() {
	float p = dot(mix(taban, texture(doku, UV).rgb, dokulu), vec3(0.30, 0.59, 0.11));
	float on = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float kenar = pow(1.0 - on, 2.2);
	float y = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	float cizgi = 0.86 + 0.14 * sin(y * 210.0 - TIME * 6.0);
	ALBEDO = renk * (0.10 + 0.95 * sqrt(p) * (0.5 + 0.5 * on) + 0.85 * kenar) * cizgi;
	ALPHA = clamp(0.66 + 0.34 * kenar, 0.0, 1.0);
}
"""


## Kişinin modeli (GDeri) ilk _process'inde giyilir; malzeme ondan önce konunca bebeğe gidiyor, hologram renkli, gerçek Tolga
## gibi duruyordu. Önce model giydirilir, sonra boyanır
func _holo_boya(holo: Person) -> void:
	var gd: Node3D = load("res://scripts/npc/g_deri.gd").hemen(holo)
	holo.set_meta("hologram", true)
	if gd and holo.apron.a > 0.0:
		_onluk_giydir(gd, holo.apron)
	var g := Shader.new()
	g.code = HOLO_KOD
	for n in holo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var ust := mi.material_override
		mi.material_override = null
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var e: Material = ust if ust != null else mi.get_active_material(i)
			var m := ShaderMaterial.new()
			m.shader = g
			var t: Variant = null
			if e is BaseMaterial3D:
				t = (e as BaseMaterial3D).albedo_texture
				m.set_shader_parameter("taban", (e as BaseMaterial3D).albedo_color)
			elif e is ShaderMaterial:
				t = (e as ShaderMaterial).get_shader_parameter("texture_albedo")
			if t is Texture2D:
				m.set_shader_parameter("doku", t)
				m.set_shader_parameter("dokulu", 1.0)
			mi.set_surface_override_material(i, m)


## "Önlük takmış": Tolga'nın modelinde önlük yok, hologram önlüksüz çıkıyordu. Göğüslük, etek, boyun ve bel bağı modelin
## iskeletine bağlı kumaş olarak giydirilir. Satır: yükseklik, öndeki en ileri nokta, yana kavis, yarı en (model ölçüsü)
func _onluk_giydir(gd: Node3D, renk: Color) -> void:
	var govde: MeshInstance3D = null
	var sk: Skeleton3D = null
	for n in gd.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.skin != null and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
			govde = mi
			sk = mi.get_node(mi.skeleton)
			break
	if govde == null:
		return
	var sira := {}
	for i in govde.skin.get_bind_count():
		var ad := str(govde.skin.get_bind_name(i))
		sira[ad if ad != "" else sk.get_bone_name(govde.skin.get_bind_bone(i))] = i
	if not (sira.has("Pelvis") and sira.has("Spine01") and sira.has("Spine02")):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kose := func(p: Vector3, n: Vector3) -> void:
		var a := smoothstep(0.46, 0.56, p.y)
		var b := smoothstep(0.56, 0.66, p.y)
		st.set_normal(n)
		st.set_bones(PackedInt32Array([sira["Pelvis"], sira["Spine01"], sira["Spine02"], 0]))
		st.set_weights(PackedFloat32Array([1.0 - a, a * (1.0 - b), a * b, 0.0]))
		st.add_vertex(p)
	# Dış yüz ve iç yüz: a-b alt kenar, c-d üst kenar
	var dort := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var n: Vector3 = (b - a).cross(c - a).normalized()
		if n.dot(Vector3((a.x + d.x) * 0.5 + 0.02, 0.0, (a.z + d.z) * 0.5)) < 0.0:
			n = -n
		var duz := (b - a).cross(c - a).dot(n) < 0.0      # ön yüz saat yönünde
		for t: Array in ([[a, b, c], [b, d, c]] if duz else [[a, c, b], [b, c, d]]):
			for p: Vector3 in t:
				kose.call(p, n)
			for k in [0, 2, 1]:
				kose.call(t[k] - n * 0.003, -n)
	var satir: Array = [[0.285, 0.118, 2.0, 0.108], [0.35, 0.118, 2.2, 0.114], [0.42, 0.120, 2.6, 0.118], [0.48, 0.128, 3.4, 0.120],
		[0.535, 0.133, 4.0, 0.120], [0.55, 0.133, 4.0, 0.092], [0.58, 0.129, 4.2, 0.076], [0.62, 0.118, 4.4, 0.070],
		[0.66, 0.105, 3.8, 0.066], [0.705, 0.091, 3.2, 0.062]]
	for y in satir.size() - 1:
		for k in 10:
			var p: Array[Vector3] = []
			for u: Array in [[y, k], [y, k + 1], [y + 1, k], [y + 1, k + 1]]:
				var r: Array = satir[u[0]]
				var z: float = r[3] * (u[1] / 5.0 - 1.0)
				# Eteğin kumaşı hafif dalgalı; bele çıktıkça düzelir
				var dalga: float = sin(u[1] * 1.9 + 0.6) * 0.005 * clampf((0.50 - r[0]) / 0.2, 0.0, 1.0)
				p.append(Vector3(r[1] - r[2] * z * z + dalga, r[0], z))
			dort.call(p[0], p[1], p[2], p[3])
	# Boyun bağı: göğüslüğün iki üst köşesinden ense arkasına
	var yol: Array[Vector3] = [Vector3(0.079, 0.700, 0.056), Vector3(0.064, 0.735, 0.054), Vector3(0.052, 0.770, 0.050),
		Vector3(0.020, 0.800, 0.050), Vector3(-0.020, 0.808, 0.046), Vector3(-0.050, 0.802, 0.028), Vector3(-0.060, 0.800, 0.0)]
	for yan: float in [1.0, -1.0]:
		for i in yol.size() - 1:
			var a := Vector3(yol[i].x, yol[i].y, yol[i].z * yan)
			var b := Vector3(yol[i + 1].x, yol[i + 1].y, yol[i + 1].z * yan)
			dort.call(a - Vector3(0, 0, 0.006), b - Vector3(0, 0, 0.006), a + Vector3(0, 0, 0.006), b + Vector3(0, 0, 0.006))
	# Bel bağı: eteğin iki ucundan arkaya
	for i in 15:
		var u0 := deg_to_rad(56.0 + i * 248.0 / 15.0)
		var u1 := deg_to_rad(56.0 + (i + 1) * 248.0 / 15.0)
		var r0 := 0.132 + 0.012 * absf(sin(u0))
		var r1 := 0.132 + 0.012 * absf(sin(u1))
		dort.call(Vector3(cos(u0) * r0, 0.528, sin(u0) * r0), Vector3(cos(u1) * r1, 0.528, sin(u1) * r1),
			Vector3(cos(u0) * r0, 0.542, sin(u0) * r0), Vector3(cos(u1) * r1, 0.542, sin(u1) * r1))
	var o := MeshInstance3D.new()
	o.name = "Onluk"
	o.mesh = st.commit()
	o.material_override = Props.mat(renk)
	o.skin = govde.skin
	govde.get_parent().add_child(o)
	o.transform = govde.transform
	o.skeleton = o.get_path_to(sk)


## Hologramın elindeki iş (boyanmadan önce verilir: eşya da camgöbeği olur): hücrede form okur, eşya göstermeden yamak olduysa
## yıkadığı kâseye bakar, öbürlerinde sözün anlattığı eşya (Saha.holo_isi)
func _holo_eline(holo: Person, loc: String) -> void:
	if loc == "cell":
		holo.hold_item(_form_model(), true)
	elif loc == "kitchen" and not _kanit(loc):
		holo.hold_item(_kase_modeli(), false, true)      # yıkadığı kâseyi elinde evirip çevirir
	else:
		var i := Saha.holo_isi(loc, _item_suffix(loc, false), _kanit(loc))
		if i.is_empty():
			return
		holo.hold_item(i[0], false, i[1] == "cevir")
		holo.set_meta("esya", i[0])
		holo.set_meta("hareket", i[1])


## Sıcak izin hologramı: Tolga'nın burada yaptığı son şey.
func _holo(loc: String) -> void:
	# Hologram izin yanında, Nihat'ın görebileceği tarafta (sabit kayma onu duvarın içine ya da kadraj dışına koyuyordu)
	var tp: Vector3 = (_traces[loc]["node"] as Node3D).global_position
	var to_me := player.global_position - tp
	to_me.y = 0.0
	to_me = to_me.normalized() if to_me.length() > 0.1 else Vector3(0, 0, 1)
	var spot: Vector3 = tp + to_me * 1.2
	var space := get_world_3d().direct_space_state
	var goz := player.global_position + Vector3(0, 1.5, 0)
	hud.set_chase("", 0.0)
	# Önce izin öbür yanı: boydan boya görünür (burnunun dibinde çıkıyor, başı kadraja sığmıyordu)
	for a: float in [2.4, -2.4, 2.0, -2.0, PI, 1.6, -1.6, 0.8, -0.8, 0.0]:
		var c := tp + to_me.rotated(Vector3.UP, a) * 1.2
		# İzden oraya (bel ve baş hizasında) yol açık olmalı: kapı direğinin içine konuyordu
		var blocked := false
		for hgt: float in [0.5, 1.5]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(tp + Vector3(0, hgt, 0), c + to_me.rotated(Vector3.UP, a) * 0.35 + Vector3(0, hgt, 0))).is_empty():
				blocked = true
		if not blocked and absf(a) > 1.0:
			blocked = not Stage._acik_mi(player, c) or not space.intersect_ray(PhysicsRayQueryParameters3D.create(goz, c + Vector3(0, 1.3, 0), 1, [player.get_rid()])).is_empty()
		if not blocked:
			spot = c
			break
	if loc == "cell":
		spot = ByzCity.CELL_START + Vector3(0.6, 0, 0.3)      # "parmaklıkların arkasında" (dışarıda, Nihat'ın yanında çıkıyordu)
	# Fes gerçek durumuyla: mutfak yolunda fes kancada asılı (hologram fesli çıkıyordu)
	var holo := Person.new(_tolga_kilik())
	holo.position = spot
	holo.visible = false           # ilk karede renkli Tolga görünüyordu: hologram malzemesi giydirilince açılır
	add_child(holo)
	await get_tree().process_frame
	_holo_eline(holo, loc)
	_holo_boya(holo)
	holo.visible = true
	holo.rotation.y = PI * 0.5 if loc == "cell" else atan2(player.global_position.x - spot.x, player.global_position.z - spot.z) + 0.9
	_bak(spot + Vector3(0, 1.2, 0), 0.4)
	var holo_key := "D7_N_HOLO_%s" % loc.to_upper() + _item_suffix(loc, false)
	if player.tarayici:
		player.tarayici.indir = true
	_holo_act(holo, loc)
	if _kanit(loc):
		await _n(holo_key)       # replik olarak: bark'ken sıcak iz repliği uzun İngilizce anlatımı kesiyordu
	else:
		await _wait(3.2)         # anlatılan eşya gösterilmedi (ya da önlük yok): yalnız görüntü
	if player.tarayici:
		player.tarayici.indir = false
	var tw := create_tween()
	tw.tween_property(holo, "scale", Vector3(1, 0.01, 1), 0.3)
	await tw.finished
	holo.queue_free()


# ---------------------------------------------------------------- ordugâh tanıkları

func _talk(npc: String, auto_pick := -1) -> void:
	if _busy or _talked.has(npc):
		if _talked.has(npc) and not _busy:
			hud.bark(SPEAKERS[npc], _again_key(npc), 2.5)
		return
	_busy = true
	if player.powers:
		player.powers.set_cloak(false)
	player.frozen = true
	hud.set_chase("", 0.0)
	var node := _npc_node(npc)
	if npc == "guards" and node:
		_ikizlere_don()
	elif node:
		player.face(node.global_position + Vector3(0, 1.45, 0))
	_talked[npc] = true
	# Gökten inen denetçi: tanık önce huşuyla karşılar
	if _awed.has(npc):
		var awe_key := "D7_AWE_" + npc.to_upper()
		if tr(awe_key) != awe_key:
			await _say("SPK_HUSEYIN" if npc == "guards" else SPEAKERS[npc], awe_key)     # "Hasan... bu o": Hüseyin söyler
	match npc:
		"kadri":
			await _say("SPK_KADRI", "D7_KADRI_HELLO")
			await _n("D7_N_KADRI_ASK")
			if _route == "A":
				await _say("SPK_KADRI", "D7_KADRI_PROTECT")
				await _n("D7_N_KADRI_FEZ")
			else:
				await _say("SPK_KADRI", _kadri_no_key())
		"urban":
			await _say("SPK_URBAN", "D7_URBAN_HELLO")
			await _n("D7_N_URBAN_ASK" if "phone" in GameState.bag else "D7_N_URBAN_ASK_PLAIN")
			if _route == "C":
				# Urban çırağının hangi eşyasını hatırlıyor: Bölüm 6'da ona gösterilen
				var u := "" if GameState.showed("urban", "phone") else GameState.showed_first("urban", ["tape", "lighter", "cube"])
				await _say("SPK_URBAN", "D7_URBAN_DJINN" + ("_" + u.to_upper() if u != "" else ""))
				await _n("D7_N_URBAN_DJINN" if u == "" else "D7_N_URBAN_DJINN_PLAIN")
			elif GameState.showed_first("urban", ["phone", "lighter", "cube", "tape"]) != "":
				await _say("SPK_URBAN", "D7_URBAN_SAW")       # gelip bir şey göstermiş, çırak olmamış
			else:
				await _say("SPK_URBAN", "D7_URBAN_NO")
		"lutfi":
			await _lutfi(auto_pick)
		"guards":
			await _guards(auto_pick)
		"niko":
			await _niko()
		"theodoros":
			await _theodoros(auto_pick)
		"giustiniani":
			await _giust()
		"emperor":
			await _say("SPK_EMPEROR", "D7_EMP_HELLO")
			await _n("D7_N_EMP")
			await _give_form(city.emperor)
			await _say("SPK_EMPEROR", "D7_EMP_FORM")
			await _form_back(city.emperor)
	Lore.scatter(self, "7")
	player.frozen = false
	_busy = false
	await _spend(TALK_COST)


## İkinci konuşma: ilkinde ne olduysa ona göre (form verilmeden "kâğıdın bende", çay içilmeden "çay bitti" denmez).
func _again_key(npc: String) -> String:
	match npc:
		"lutfi":
			if not GameState.flags.get("ch7_form", false):
				return "D7_LUTFI_AGAIN_LEFT"
		"guards":
			if not GameState.flags.get("ch7_tea", false):
				return "D7_GUARDS_AGAIN_NOTEA"
		"theodoros":
			if not GameState.flags.get("ch7_theo", false):
				return "D7_THEODOROS_AGAIN_PLAIN"
	return "D7_%s_AGAIN" % npc.to_upper()


## Kadri Tolga'yı başka yolda gördüyse "buraya gelmedi" demez: leblebi ya da çakmak göstermiş, ya da Bölüm 4'te
## mutfakta bulaşık yıkamış (4a.3).
func _kadri_no_key() -> String:
	if _takas:
		return "D7_KADRI_SAW_THERMOS"
	if GameState.showed("kadri", "chickpeas"):
		return "D7_KADRI_SAW"
	if GameState.showed("kadri", "lighter"):
		return "D7_KADRI_SAW_FIRE"
	if GameState.chapter_outcomes.get(4, "") == "4a.3":
		return "D7_KADRI_SAW_KITCHEN"
	return "D7_KADRI_NO_PLAIN"


## "Bize de leblebi getirdi" yalnız leblebi verildiyse (mutfak yolu çakmakla da açılır).
func _huseyin_truth_key() -> String:
	# "Bize de leblebi getirdi" yalnız ikizler 4'te leblebi aldıysa; ocak lafı yalnız Kadri çakmağı gördüyse
	if _route == "A" and not (GameState.flags.get("leblebi_given", false) and GameState.flags.get("guards_got_leb", false)):
		return "D7_HUSEYIN_TRUTH_A_FIRE" if GameState.showed("kadri", "lighter") else "D7_HUSEYIN_TRUTH_A_PLAIN"
	return "D7_HUSEYIN_TRUTH_" + _route


## Form Z-1453: Nihat elinde gösterir, form karşıdakinin eline geçer ve okunur gibi tutulur (doldurulurken).
func _give_form(who: Person) -> void:
	if who == null or not is_instance_valid(who):
		return
	player.show_prop("form", 0.9)
	await _wait(0.5)
	var f := _form_model()
	await Handover.pass_to(self, player, who, f, true)      # elden ele (form havada uçuyordu)
	Audio.sfx("paper_tear", -16.0, 1.4)


## Form geri gelir (İmparator "nazikçe geri verir"): karşıdakinin elinden Nihat'ın eline.
func _form_back(who: Person) -> void:
	if who == null or not is_instance_valid(who):
		return
	await ElEsya.oyuncuya(who, player)      # elinden Nihat'ın eline (karşıdakinin elinde silinip Nihat'ta beliriyordu)
	Audio.sfx("paper_tear", -16.0, 1.2)
	player.show_prop("form", 1.6)
	await _wait(0.8)


static func _form_model() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.21, 0.29, 0.004), Vector3.ZERO, Color("f4f1ea"))
	Props.box(n, Vector3(0.21, 0.03, 0.005), Vector3(0, 0.12, 0), Color("5a6470"))
	for k in 7:
		Props.box(n, Vector3(0.15, 0.004, 0.005), Vector3(-0.01, 0.07 - k * 0.025, 0), Color("8a8f98"))
	Props.strip_outlines(n)
	return n


func _lutfi(auto_pick: int) -> void:
	# Lütfi Tolga'yı yalnız B yolunda "elçi" olarak tanıdı; öbür yollarda "dünkü elçi" yok
	var met_l := GameState.has_met("lutfi")
	await _say("SPK_LUTFI", "D7_LUTFI_HELLO" if met_l else "D7_LUTFI_HELLO_NEW")
	await _n("D7_N_LUTFI_ASK" if met_l else "D7_N_LUTFI_ASK_NEW")
	await _say("SPK_LUTFI", "D7_LUTFI_FEE")
	var c := await hud.choose(["UI_CH7_FORM", "UI_CH7_LEAVE"], 0.0, auto_pick if auto_pick >= 0 else 1)
	if c != 0:
		await _n("D7_N_LUTFI_LEAVE")
		return
	# Bir tarihi kişiye form doldurtmak: Sadakat +10
	await _n("D7_N_FORM_GIVE")
	await _give_form(day.lutfi)
	await _say("SPK_LUTFI", "D7_LUTFI_FORM")
	day.lutfi.release_item()
	_add_loyalty(10)
	GameState.flags["ch7_form"] = true
	await _say("SPK_LUTFI", "D7_LUTFI_TRUTH_" + _route)
	await _n("D7_N_LUTFI_THANKS")
	_hour += 0.5        # seçenek "1 saat": sohbetin yarım saati (TALK_COST) + formun yarım saati


func _guards(auto_pick: int) -> void:
	var fans: bool = GameState.chapter_outcomes.get(4, "") == "4a.2"
	await _say("SPK_HASAN", "D7_HASAN_HELLO")
	await _say("SPK_HUSEYIN", "D7_HUSEYIN_HELLO")
	await _n("D7_N_GUARDS_ASK")
	if fans:
		# Bölüm 4'te nöbetçileri hangi eşya yendiyse onu inkâr ederler
		var sfx := "_CUBE" if GameState.flags.get("guards_distracted", false) else ("_TAPE" if GameState.flags.get("guards_taped", false) else "")
		# Fesle geçildiyse (4a, yedek fes Hüseyin'de) ikisi de fesi inkâr eder: _HUFEZ sürümleri termosu anmaz
		_fan_line = GameState.line_variant("D7_HUSEYIN_FAN" + sfx)
		if _fan_line.ends_with("_HUFEZ") and huseyin:
			# El fese gider, eli baştayken çıkarır, sonra kol iner (tek karede kayboluyordu). "Hüseyin fesini hemen çıkarıp
			# arkasına saklar": kafada da, kartta da fes kalmaz
			await huseyin.emote_tepede("hat", huseyin.take_off_hat)
		await _say("SPK_HASAN", "D7_HASAN_FAN" + sfx)
		await _say("SPK_HUSEYIN", "D7_HUSEYIN_FAN" + sfx)
	# ⏱ Çay molası: katıl (Sadakat −10, 7.4) ya da reddet
	await _say("SPK_HUSEYIN", "D7_HUSEYIN_TEA")
	var pick := auto_pick if auto_pick >= 0 else 1
	var c := await hud.choose(["UI_CH7_TEA", "UI_CH7_NO_TEA"], 8.0, pick)
	if c == 0:
		await _cay_otur()
		await _n("D7_N_TEA")
		# Nöbetçiler de çaylarını içer
		for g in [hasan, huseyin]:
			if g and is_instance_valid(g):
				g.emote("sip")
		Audio.sfx("tea_sip", -10.0)
		_add_loyalty(-10)
		GameState.flags["ch7_tea"] = true
		await _say("SPK_HASAN", "D7_HASAN_TEA")
		await _say("SPK_HUSEYIN", _huseyin_truth_key())
		await _n("D7_N_TEA_DONE")
		await _cay_kalk()
		_hour += 0.5        # "1 saat": sohbet + mola
		return
	await _n("D7_N_NO_TEA")
	if fans and _awed.has("guards"):
		# Tolga'yı severler ama gökten inen denetçiye yalan söyleyemezler
		await _say("SPK_HUSEYIN", "D7_HUSEYIN_AWE_TRUTH")
		await _say("SPK_HASAN", "D7_HASAN_TRUTH_" + _route)
		await _n("D7_N_AWE_TRUTH")
	elif fans:
		# Tolga'yı severler: yanlış yeri gösterirler
		var lie := _lie_loc()
		GameState.flags["ch7_lie"] = lie
		await _say("SPK_HASAN", "D7_HASAN_LIE_" + lie.to_upper())     # yer adı repliğin içinde (biçimli replik mırıltıyla okunuyordu)
		await _say("SPK_HUSEYIN", "D7_HUSEYIN_LIE")
	else:
		await _say("SPK_HASAN", "D7_HASAN_TRUTH_" + _route)
		await _say("SPK_HUSEYIN", "D7_HUSEYIN_WHO")


const KUTUK_ARA := 0.44      # ayakta duran ikizle arkasındaki kütüğün arası

## İkizler gelene döner; ikisi de kadrajda (bütün konuşma Hasan'ın omzuna bakıyordu, Hüseyin ekranda yoktu)
func _ikizlere_don() -> void:
	var a := hasan.global_position
	var b := huseyin.global_position
	hasan.look_target = player
	huseyin.look_target = player
	var n := player.global_position
	var aci := Vector2(a.x - n.x, a.z - n.z).angle_to(Vector2(b.x - n.x, b.z - n.z))
	player.face((a.lerp(b, 0.5) if absf(aci) < 1.4 else (a if n.distance_to(a) < n.distance_to(b) else b)) + Vector3(0, 1.35, 0))


## Çay molasında ikisi de arkasındaki kütüğe oturur (misafire "otur" deyip ayakta içiyorlardı)
func _ikizler_otur() -> void:
	for s: Soldier in [hasan, huseyin]:
		if not is_instance_valid(s) or not s.has_meta("kutuk"):
			continue
		if s.rig and s.rig._held != null:
			s.rig.release_item()      # küp kuşağa
		var kt: Vector3 = s.get_meta("kutuk")
		var hedef := Vector3(kt.x, s.position.y, kt.z) + Vector3(s.position.x - kt.x, 0, s.position.z - kt.z).normalized() * 0.1
		s.set_meta("no_ground", true)
		s.set_activity("otur_tabure")
		if Stage.fast():
			s.position = hedef
		else:
			create_tween().tween_property(s, "position", hedef, 0.55).set_trans(Tween.TRANS_SINE)


## "(Oturur)": boş kütüğe geçer, Hüseyin bardağını uzatır, Nihat içer (ayakta boş elini ağzına götürüyordu)
func _cay_otur() -> void:
	_ikizler_otur()
	(_oturak.get_child(1) as CollisionShape3D).disabled = true
	var yer := Vector3(_oturak.global_position.x, 0.02, _oturak.global_position.z)
	yer.y = CampDay.height(yer.x, yer.z) + 0.02
	player.velocity = Vector3.ZERO
	player.sit_view(true)
	if Stage.fast():
		player.global_position = yer
		player.face(huseyin.global_position + Vector3(0, 1.35, 0))
		return
	var tw := create_tween()
	tw.tween_property(player, "global_position", yer, 0.7).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await _bak(hasan.global_position.lerp(huseyin.global_position, 0.6) + Vector3(0, 0.95, 0), 0.4)
	huseyin.emote("offer_cup")
	await _wait(1.0)
	player.show_prop("tea", 60.0)      # kalkana dek elinde


func _cay_kalk() -> void:
	player.drop_prop()      # kalktıktan sonra bir elinde bardak, ötekinde tarayıcı kalıyordu
	player.sit_view(false)
	if not Stage.fast():
		var tw := create_tween()
		tw.tween_property(player, "global_position", player.global_position + Vector3(-0.1, 0.05, 0.75), 0.6).set_trans(Tween.TRANS_SINE)
		await tw.finished
	else:
		player.global_position += Vector3(-0.1, 0.05, 0.75)
	(_oturak.get_child(1) as CollisionShape3D).disabled = false


func _lie_loc() -> String:
	var i := CAMP_LOCS.find(_truth)
	return CAMP_LOCS[(i + 1) % 4]


# ---------------------------------------------------------------- Bizans tanıkları

func _niko() -> void:
	await _say("SPK_NIKO", "D7_NIKO_HELLO")
	await _n("D7_N_NIKO_ASK")
	if GameState.flags.get("niko_friend", false) and _awed.has("niko"):
		# Dost, ama gökten inen birine yalan söylenmez (Niko haç çıkarır)
		await _say("SPK_NIKO", "D7_NIKO_AWE_TRUTH")
		await _say("SPK_NIKO", _niko_cell_key() if _truth == "cell" else "D7_NIKO_OUTSIDE")
		await _n("D7_N_AWE_TRUTH")
	elif GameState.flags.get("niko_friend", false):
		# Dost casusu korur: yanlış yer
		GameState.flags["ch7_lie"] = "palace"
		await _say("SPK_NIKO", "D7_NIKO_LIE")
	elif _truth == "cell":
		await _say("SPK_NIKO", _niko_cell_key())
	else:
		await _say("SPK_NIKO", "D7_NIKO_OUTSIDE")


## "Yine" yalnız Bölüm 4'te de hücreye düştüyse (4b.3); yoksa bu Tolga'nın ilk zindanı.
func _niko_cell_key() -> String:
	return "D7_NIKO_CELL" if GameState.chapter_outcomes.get(4, "") == "4b.3" else "D7_NIKO_CELL_FIRST"


func _theodoros(auto_pick: int) -> void:
	await _say("SPK_THEODOROS", "D7_THEO_HELLO")
	await _n("D7_N_THEO_ASK")
	await _say("SPK_THEODOROS", "D7_THEO_FORM_Z9")
	var c := await hud.choose(["UI_CH7_THEO_CHAT", "UI_CH7_THEO_FORM", "UI_CH7_LEAVE"], 0.0, auto_pick if auto_pick >= 0 else 2)
	match c:
		0:
			# Meslek dostluğu: Sadakat −10 (7.3)
			await _n("D7_N_THEO_CHAT")
			await _say("SPK_THEODOROS", "D7_THEO_CHAT")
			await _n("D7_N_THEO_CHAT2")
			await _say("SPK_THEODOROS", "D7_THEO_CHAT2")
			_add_loyalty(-10)
			GameState.flags["ch7_theo"] = true
			await _say("SPK_THEODOROS", "D7_THEO_TRUTH_" + ("CELL" if _truth == "cell" else "OUT"))
			_hour += 0.5
		1:
			await _n("D7_N_FORM_GIVE")
			await _give_form(theodoros)
			await _say("SPK_THEODOROS", "D7_THEO_FORM")
			theodoros.release_item()
			_add_loyalty(10)
			GameState.flags["ch7_form"] = true
			await _say("SPK_THEODOROS", "D7_THEO_TRUTH_" + ("CELL" if _truth == "cell" else "OUT"))
			_hour += 0.5
		_:
			await _n("D7_N_LUTFI_LEAVE")


func _giust() -> void:
	if _truth == "cell":      # Tolga ona hiç ulaşmadı: "bu da mı sigorta satıyor" demez
		await _n("D7_N_GUARDS_ASK")
		await _say("SPK_GIUST", "D7_GIUST_NO")
		return
	await _say("SPK_GIUST", "D7_GIUST_HELLO")
	await _n("D7_N_GIUST_ASK")
	await _say("SPK_GIUST", "D7_GIUST_TRUTH")
	if GameState.flags.get("giustiniani_warned", false):
		await _say("SPK_GIUST", "D7_GIUST_WARNED")
		await _n("D7_N_GIUST_WARNED")


## Nihat uçarken görüldü: tanık hangi karakterse "huşu" işaretlenir (sonra doğruyu söyler).
func _on_witnessed(node: Node3D) -> void:
	for npc in SPEAKERS:
		if _npc_node(npc) == node or (npc == "guards" and node == huseyin and huseyin != null):
			_awed[npc] = true


## Görünmez Nihat tanığın yanında: kendi aralarında konuştuklarını duyar. Tolga'yı saklayanlar gerçeği fısıldar.
func _on_eavesdrop(node: Node3D) -> void:
	for npc in SPEAKERS:
		if _eaves.has(npc) or _talked.has(npc):
			continue
		if not (_npc_node(npc) == node or (npc == "guards" and node == huseyin and huseyin != null)):
			continue
		# "Söylemeyelim" yalnız saklayacak olana: Tolga'nın dostu olmayan doğruyu zaten kendi söylüyor
		if npc == "guards" and GameState.chapter_outcomes.get(4, "") != "4a.2" or npc == "niko" and not GameState.flags.get("niko_friend", false):
			return
		# Başka söz sürerken beklenir (sırada bayatlayıp düşüyor ama duyulmuş sayılıyordu); bu arada uzaklaşılırsa sonra yine söylenir
		while phase == "free" and player.powers.cloaked and (hud.street_busy() or _busy):
			await get_tree().process_frame
		if not is_instance_valid(node) or phase != "free" or not player.powers.cloaked or _talked.has(npc) or _eaves.has(npc) \
				or node.global_position.distance_to(player.global_position) > 4.5:
			if is_instance_valid(node):
				player.powers._near.erase(node.get_instance_id())
			return
		_eaves[npc] = true
		var loc := _truth.to_upper()
		match npc:
			"guards":
				hud.bark("SPK_HASAN", "D7_EAVES_GUARDS", 5.0)
				get_tree().create_timer(5.2, false).timeout.connect(func(): hud.bark("SPK_HUSEYIN", "D7_EAVES_GUARDS_2_" + loc, 5.0))
			"niko":
				hud.bark("SPK_NIKO", "D7_EAVES_NIKO_%s_CASUS" % loc, 5.0)    # Niko onun adını bilmez: hep "casus"
			_:
				hud.bark(SPEAKERS[npc], "D7_EAVES_" + npc.to_upper(), 4.0)     # kendi sesiyle (tek asker sesi herkese çalıyordu)
		get_tree().create_timer(10.5, false).timeout.connect(func():
			if not hud.is_talking():
				hud.bark("SPK_NIHAT", "D7_N_EAVES", 3.0))


func _npc_node(npc: String) -> Node3D:
	if day:
		match npc:
			"kadri": return day.kadri
			"lutfi": return day.lutfi
			"urban": return day.urban
			"guards": return hasan
	if city:
		match npc:
			"niko": return city.niko
			"theodoros": return theodoros
			"giustiniani": return city.giustiniani
			"emperor": return city.emperor
	return null


# ---------------------------------------------------------------- rapor

## Telsiz sürerken daktiloya basan oyuncu donuk beklemez (17 sn sürüyordu): kâğıdı takar, sözü gezinerek dinler; söz
## bitince hâlâ daktilonun başındaysa rapor açılır
var _rapor_bekler := false
var _git_rapor := false      # "git": daktiloya dönüyor
var _daktiloda := false

func _rapor_beklet() -> void:
	if _rapor_bekler:
		return
	_rapor_bekler = true
	hud.set_prompt("")      # kâğıt takıldı: istem durunca oyuncu E'ye basıp duruyor, yanıt yok sanıyordu
	player.hand_gesture("reach")
	Audio.sfx("typewriter", -18.0)
	while is_inside_tree() and phase == "free" and _outcome == "" and hud.chain_busy():
		await get_tree().process_frame
	_rapor_bekler = false
	if is_inside_tree() and phase == "free" and not _busy and _outcome == "" and player.focus_id == "report":
		_report()
	elif is_inside_tree():
		_on_focus(player.focus_id)


## Rapora yazacak bir şey var mı: bir iz tarandı, bir tanık konuştu ya da konuşurken dinlendi (bölümün ilk saniyesinde rapor
## yazılıp tek yanlış yerle bölüm bitiyordu)
func _bir_iz_var() -> bool:
	return GameState.autotest or _goruldu or not (_scanned.is_empty() and _talked.is_empty() and _eaves.is_empty()) or not _time_left()


## Rapordan sonra gidilecek yere oyuncu kendisi yürür (kararıp 23 m ötede açılıyordu). O sırada tarama, konuşma ve saat durur;
## uçmak, saklanmak ve sokağın geçidi açıktır. oldu: ne zaman vardı sayılır. Bot olduğu yere konur
func _yerine_git(oldu: Callable, yazi := "", yer: Variant = null, bot_yer := Vector3.INF) -> void:
	if GameState.autotest:
		if bot_yer != Vector3.INF:
			player.global_position = bot_yer
			if city:
				await city.alan_gecis(bot_yer)
	phase = "git"
	_busy = false
	player.frozen = false
	_update_objective()
	if yazi != "":
		var h := int(_hour)
		hud.set_objective(tr(yazi) % ("%02d:%02d" % [h, int(round((_hour - h) * 60.0))]), _gecis.hedef(yer) if _gecis != null else yer, 0.3)
	while is_inside_tree() and not (oldu.call() and not _busy):
		await get_tree().process_frame
	_busy = true
	phase = "report"
	player.frozen = true
	hud.set_prompt("")
	hud.set_objective("")
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)


## Yerini bilip rapora yazdı, bakmaya gidiyor: tarayıcı Tolga'yı gösterir, oyuncu onu kendisi görür
func _tolgaya_gidiyor() -> bool:
	return phase == "git" and not _git_rapor and not _goruldu and is_instance_valid(_tolga) and str(GameState.flags.get("ch7_report", "")) == _truth


func _yakininda(yer: Vector3, r: float) -> bool:
	return not (player.powers and player.powers.flying) and Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() < r \
			and absf(player.global_position.y - yer.y) < 2.5


## Daktilo başında: şüphelinin konumu. Doğruysa 7.1, yanlışsa 7.2.
func _report() -> void:
	_reporting = true
	_busy = true
	phase = "report"
	player.frozen = true
	hud.set_prompt("")
	await _bak(door.global_position + Vector3(1.4, 0.9, -0.3), 0.4)
	Audio.sfx("typewriter", -12.0)
	player.hand_gesture("write", 2.4)     # daktiloda yazar
	await _n("D7_N_REPORT")
	var locs: Array = CAMP_LOCS if branch == "7a" else BYZ_LOCS
	var keys: Array = []
	for l in locs:
		keys.append("LOC7_" + String(l).to_upper())
	# Gün batmadıysa vazgeçilebilir: daktilo başlangıç noktasının yanında, yanlışlıkla açılan rapor geri alınamıyordu
	var can_wait := _time_left()
	if can_wait:
		keys.append("UI_CH9_NOT_YET")
	var c := await hud.choose(keys, 0.0, locs.find(_auto_answer()))
	if can_wait and c == locs.size():
		_reporting = false
		phase = "free"
		player.frozen = false
		_update_objective()
		_busy = false
		return
	var loc: String = locs[clampi(c, 0, locs.size() - 1)]
	hud.set_objective("")
	GameState.flags["ch7_report"] = loc
	if loc == _truth:
		await _found(loc)
		await _file_report()
		_outcome = "7.1"
	else:
		await _lost(loc)
		_outcome = "7.2"
	_busy = false


func _auto_answer() -> String:
	match GameState.autotest_variant:
		"lost", "byzniko":
			return GameState.flags.get("ch7_lie", "palace")
	return _truth


## Doğru yer, ama Nihat henüz kendi gözüyle görmedi (yeri tanıktan öğrendi): oraya yürür, uzaktan bakar. Gördüyse rapora geçilir.
func _found(loc: String) -> void:
	if _goruldu and loc != "outside":
		return
	var iz := (_traces[loc]["node"] as Node3D).global_position
	if loc == "outside":
		if not _goruldu:      # kapının önü: yerde bez, geçitten çıkan ayak izleri
			var kapi := city.sur_global(ByzCity.EXIT_POS + Vector3(0.5, 1.2, 0.2))
			await _yerine_git(_yakininda.bind(iz, 6.0), "UI_OBJ7_BAK", iz, city.sur_global(ByzCity.EXIT_POS + Vector3(-5.6, 0.05, 1.0)))
			await _bak(kapi)
			await _n("D7_N_FOUND_OUT")
		await hud.budget_map(tr("UI_CH7_MAP"), tr("UI_CH7_MAP_FROM"), tr("UI_CH7_MAP_TO"), 3.0)
		await _n("D7_N_BUDGET")
		_goruldu = true
		return
	if loc == "cell":
		await _yerine_git(_yakininda.bind(iz, 3.2), "UI_OBJ7_BAK", iz, iz + Vector3(0.8, 0.05, 0.6))
		await _hucre_gor(true)
		_goruldu = true
		return
	# Ordugâhta onu oyuncunun gözü bulur (_gozetle → _tolga_goruldu: bakış ve sözler orada)
	var spot := _tolga.global_position
	if GameState.autotest:
		player.face(spot + Vector3(0, 0.85 if _route == "B" else 1.1, 0))
	await _yerine_git(func() -> bool:
		if GameState.autotest:
			player.face(_tolga.global_position + Vector3(0, 1.0 if _route == "B" else 1.4, 0))
		return _goruldu, "", null, _clear_view(spot, _tolga) if GameState.autotest else Vector3.INF)


## Uzaktan bakış noktası: hedef kişiyle arası boş (görünür bir katı ya da başka biri yok) ilk açı.
func _clear_view(spot: Vector3, target: Node3D) -> Vector3:
	var space := get_world_3d().direct_space_state
	var head := spot + Vector3(0, 1.4, 0)
	var people: Array = get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers")
	for k in 8:
		var off := Vector3(9.2, 0, 0).rotated(Vector3.UP, 0.7 + k * TAU / 8.0)
		var v := spot + off + Vector3(0, 0.05, 0)
		var eye := v + Vector3(0, 1.6, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, head))
		if not hit.is_empty():
			continue
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, v + Vector3(0, -1.0, 0)))
		if floor_hit.is_empty() or absf((floor_hit["position"] as Vector3).y - spot.y) > 0.6:
			continue
		# Çarpışmasız görünür ağlar da (çadır örtüsü, tente) görüşü kapatır: VISAUDIT'in kutu testiyle bak
		var blocked: bool = hud._mesh_between(get_tree().current_scene, player, target, eye, head) != null
		for p in people:
			if blocked:
				break
			if p == target or not (p is Node3D) or not (p as Node3D).is_visible_in_tree():
				continue
			var q: Vector3 = (p as Node3D).global_position + Vector3(0, 1.2, 0)
			var seg := head - eye
			var t := clampf((q - eye).dot(seg) / seg.length_squared(), 0.0, 1.0)
			if t > 0.05 and t < 0.95 and (eye + seg * t).distance_to(q) < 0.8:
				blocked = true
				break
		if not blocked:
			return v
	return spot + Vector3(7.0, 0.05, 6.0)


## Yanlış yer: iz kaybedildi. Büro Baskısı +2.
func _lost(loc: String) -> void:
	var spot: Vector3 = (_traces[loc]["node"] as Node3D).global_position
	var hayvan: Node3D
	if day:
		hayvan = day.goat
		day.goat.chase = null
		day.goat.position = spot      # oyuncu daktiloya bakarken; oraya varınca keçiyi izin başında bulur
	else:
		hayvan = Chicken.new()
		hayvan.position = spot
		add_child(hayvan)
	await _yerine_git(func() -> bool: return _yakininda(spot, 4.2) or _yakininda(hayvan.global_position, 3.4), "UI_OBJ7_BAK", spot, spot + Vector3(2.2, 0.05, 2.2))
	await _bak(hayvan.global_position + Vector3(0, 0.5, 0))
	if day:      # "Keçi beni süzüyor": iki adım sokulur, gözünü ayırmaz (put gibi duruyordu)
		day.goat.takip_ara = 2.7
		day.goat.follow = player
	# "Tarayıcı ötüyor": alet elde kalır, ibresi hayvanın üstünde
	phase = "lost"
	player.tarayici_ac(true)
	if player.tarayici:
		player.tarayici.izler = func() -> Array: return [day.goat] if day else []
	player.frozen = false      # donukken konuşunca alet cebe giriyor
	await _n("D7_N_LOST_GOAT" if day else "D7_N_LOST_HEN")
	await _say("SPK_MUFIDE", "D7_M_LOST" if day else "D7_M_LOST_HEN")
	GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 2
	await _n("D7_N_LOST_END")


## Rapor gönderilsin mi? Bekletmek empatik bir seçim: Sadakat < 35 ise Yönetmelik Duvarı.
func _file_report() -> void:
	hud.set_objective("")
	var masa := door.global_position + Vector3(1.4, 0.05, -1.3)
	if player.global_position.distance_to(masa) > 2.5:      # daktiloya kendisi döner, E ile raporu yazar
		_daktiloda = GameState.autotest
		_git_rapor = true
		await _yerine_git(func() -> bool: return _daktiloda, "", null, masa)
		_git_rapor = false
		await _bak(door.global_position + Vector3(1.4, 0.9, -0.3), 0.4)
	player.frozen = true
	var loc_name := tr("LOC7_" + _truth.to_upper())
	await _raporu_yaz(tr(GameState.line_variant("UI_CH7_REPORT_TEXT")) % loc_name)     # fes kapalıysa "Fes: yok"
	await _n("D7_N_SEND_Q" if _truth in CAMP_LOCS else "D7_N_SEND_Q_PLAIN")     # "mutlu görünüyordu" yalnız uzaktan görüldüyse
	var pick := 1 if GameState.autotest_variant in ["wall", "wallkeep"] else 0
	var c := await hud.choose(["UI_CH7_SEND", "UI_CH7_DELAY"], 0.0, pick)
	if c == 0:
		_add_loyalty(5)
		await _kagit_gider("gonder")
		await _n("D7_N_SENT")
		return
	if _loyalty() < 35.0:
		var torn := await _regulation_wall()
		if torn:
			GameState.flags["ch7_wall"] = "torn"
			GameState.flags["nihat_rulefree"] = true
			_kagit_gider("yirt")
			await _n("D7_N_WALL_TORN")
			await _say("SPK_MUFIDE", "D7_M_WALL_TORN")
		else:
			GameState.flags["ch7_wall"] = "kept"
			GameState.flags["sadakat"] = 50
			hud.meters.set_loyalty(50.0)
			_kagit_gider("gonder")
			await _n("D7_N_WALL_KEPT")
		return
	_add_loyalty(-5)
	GameState.flags["ch7_delayed"] = true
	await _kagit_gider("cep")
	await _n("D7_N_DELAYED")


## Kararın görünen sonucu: gönderilen rapor daktilodan çekilip Büro kapısının altından içeri sürülür, bekletilen Nihat'ın cebine
## girer, yırtılanın parçaları daktilonun dibine dökülür (hepsinde kâğıt makinede kalıyordu)
func _kagit_gider(nasil: String) -> void:
	if not is_instance_valid(_kagit):
		return
	var k := _kagit.get_parent() as Node3D
	_kagit = null
	if Stage.fast():
		k.queue_free()
		return
	if nasil == "yirt":
		k.queue_free()
		var r := RandomNumberGenerator.new()
		r.seed = 75
		for i in 14:
			var p := Props.box(door, Vector3(r.randf_range(0.05, 0.1), 0.002, r.randf_range(0.04, 0.09)), Vector3(1.4 + r.randf_range(-0.3, 0.3), 1.2, -0.75), Color("f6f1e2"), Vector3(0, r.randf() * 360.0, 0))
			var tw0 := create_tween().set_parallel(true)
			var son := Vector3(1.4 + r.randf_range(-0.75, 0.6), 0.012 + i * 0.0008, -0.85 + r.randf_range(-0.5, 0.3))
			tw0.tween_property(p, "position:y", son.y, r.randf_range(0.7, 1.2)).set_trans(Tween.TRANS_SINE)
			tw0.tween_property(p, "position:x", son.x, 0.9)
			tw0.tween_property(p, "position:z", son.z, 0.9)
		_bak(door.to_global(Vector3(1.4, 0.35, -0.7)), 0.8)
		return
	var bas := k.global_transform
	var ust := Transform3D(bas.basis, bas.origin + Vector3(0, 0.24, 0) - door.global_transform.basis.z * 0.1)
	Audio.sfx("paper_tear", -14.0, 1.3)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(u: float) -> void: k.global_transform = bas.interpolate_with(ust, u), 0.0, 1.0, 0.4)
	if nasil == "cep":
		var cep := Transform3D(player.camera.global_transform.basis.scaled(Vector3.ONE * 0.7), player.camera.global_transform * Vector3(0.16, -0.42, -0.34))
		tw.tween_method(func(u: float) -> void: k.global_transform = ust.interpolate_with(cep, u), 0.0, 1.0, 0.7)
		await tw.finished
	else:
		var olc := k.global_transform.basis.get_scale().x
		var yat := Basis.from_euler(Vector3(deg_to_rad(-90), 0, 0)).scaled(Vector3.ONE * olc)
		var esik := door.global_transform * Transform3D(yat, Vector3(0.12, 0.052, -0.42))
		var ic := door.global_transform * Transform3D(yat, Vector3(0.12, 0.052, 0.02))
		_bak(door.to_global(Vector3(0.4, 0.3, -0.3)), 0.7)
		tw.tween_method(func(u: float) -> void: k.global_transform = ust.interpolate_with(esik, u), 0.0, 1.0, 0.8)
		tw.tween_interval(0.15)
		tw.tween_method(func(u: float) -> void: k.global_transform = esik.interpolate_with(ic, u), 0.0, 1.0, 0.45)
		await tw.finished
		Audio.sfx("paper_tear", -18.0, 1.7)
	k.queue_free()


## ⏱ Yönetmelik Duvarı: dev bir yönetmelik metni; formu yırtmak için tuşa art arda bas.
func _regulation_wall() -> bool:
	_build_wall_ui()
	await _n("D7_N_WALL")
	var presses := 0
	var t := 0.0
	var auto_tear: bool = GameState.autotest_variant == "wall"
	hud.set_qte(tr("UI_CH7_TEAR"))
	var shown_s := -1
	while t < WALL_SECONDS and presses < WALL_PRESSES:
		await get_tree().process_frame
		if get_tree().paused:
			continue        # menüdeyken süre akmaz
		var dt := get_process_delta_time()
		t += dt
		if GameState.autotest:
			if auto_tear and fmod(t, 0.2) < dt:
				presses += 1
		elif Input.is_action_just_pressed("advance") or Input.is_action_just_pressed("interact"):
			presses += 1
			player.shake(0.05)
			Audio.sfx("paper_tear", -14.0, randf_range(0.9, 1.3))
		# ⏱ Kalan süre görünür (süre dolunca form sessizce "kept" oluyordu)
		if ceili(WALL_SECONDS - t) != shown_s:
			shown_s = ceili(WALL_SECONDS - t)
			hud.set_qte(tr("UI_CH7_TEAR") + "   ⏱ %d" % shown_s)
		var v := float(presses) / WALL_PRESSES
		_wall_bar.size.x = 520.0 * v
		_wall_form_l.rotation = -v * 0.25
		_wall_form_r.rotation = v * 0.25
		_wall_form_l.position.x = 380.0 - v * 60.0
		_wall_form_r.position.x = 640.0 + v * 60.0
	hud.set_qte("")
	var torn := presses >= WALL_PRESSES
	if torn:
		Audio.sfx("kagit_yirt", 4.0, 0.93)      # form ikiye ayrılır
		# "Kâğıt parçaları yere dökülüyor": iki yarım dönerek ekranın altına düşer
		var fall := create_tween().set_parallel(true)
		fall.tween_property(_wall_form_l, "position:y", _wall_form_l.position.y + 600.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(_wall_form_r, "position:y", _wall_form_r.position.y + 640.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(_wall_form_l, "rotation", -1.2, 0.9)
		fall.tween_property(_wall_form_r, "rotation", 1.4, 1.0)
		await _wait(0.8)
	var tw := create_tween()
	tw.tween_property(_wall_layer, "modulate:a", 0.0, 0.6)
	await tw.finished
	_wall_layer.queue_free()
	return torn


func _build_wall_ui() -> void:
	_wall_layer = Control.new()
	_wall_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wall_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_wall_layer)
	# Altyazı ve "FORMU YIRT!" duvarın üstünde kalsın (opak duvar ikisini de örtüyordu)
	for n in [hud._sub_box, hud._qte]:
		if n and n.get_parent() == hud:
			hud.move_child(n, -1)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.06, 0.05, 0.93)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wall_layer.add_child(bg)
	var text := Label.new()
	var lines := PackedStringArray()
	for i in 34:
		lines.append(tr("UI_CH7_WALL_LINE") % [7, i + 1, i * 3 + 2])
	text.text = "\n".join(lines)
	text.add_theme_font_size_override("font_size", 15)
	text.add_theme_color_override("font_color", Color(0.85, 0.35, 0.3, 0.55))
	text.position = Vector2(40, 10)
	_wall_layer.add_child(text)
	var head := Label.new()
	head.text = tr("UI_CH7_WALL_TITLE")
	head.add_theme_font_size_override("font_size", 38)
	head.add_theme_color_override("font_color", Color("ff7a6a"))
	head.position = Vector2(300, 70)
	_wall_layer.add_child(head)
	_wall_form_l = ColorRect.new()
	_wall_form_l.color = Color("efe6cf")
	_wall_form_l.size = Vector2(260, 330)
	_wall_form_l.position = Vector2(380, 190)
	_wall_form_l.pivot_offset = Vector2(260, 330)
	_wall_layer.add_child(_wall_form_l)
	_wall_form_r = ColorRect.new()
	_wall_form_r.color = Color("e8dfc6")
	_wall_form_r.size = Vector2(260, 330)
	_wall_form_r.position = Vector2(640, 190)
	_wall_form_r.pivot_offset = Vector2(0, 330)
	_wall_layer.add_child(_wall_form_r)
	var ft := Label.new()
	ft.text = tr("UI_CH7_WALL_FORM")
	ft.add_theme_font_size_override("font_size", 20)
	ft.add_theme_color_override("font_color", Color("2a2a30"))
	ft.position = Vector2(24, 24)
	_wall_form_l.add_child(ft)
	var ft2 := Label.new()
	ft2.text = tr("UI_CH7_WALL_FORM2")
	ft2.add_theme_font_size_override("font_size", 20)
	ft2.add_theme_color_override("font_color", Color("2a2a30"))
	ft2.position = Vector2(20, 24)
	_wall_form_r.add_child(ft2)
	var back := ColorRect.new()
	back.color = Color(1, 1, 1, 0.15)
	back.size = Vector2(520, 12)
	back.position = Vector2(380, 560)
	_wall_layer.add_child(back)
	_wall_bar = ColorRect.new()
	_wall_bar.color = Color("ff5a4a")
	_wall_bar.size = Vector2(0, 12)
	_wall_bar.position = Vector2(380, 560)
	_wall_layer.add_child(_wall_bar)
	_wall_layer.move_to_front()
	for n in [hud._sub_box, hud._qte]:
		if n and n.get_parent() == hud:
			hud.move_child(n, -1)      # duvar öne alınınca altyazı ve "FORMU YIRT" yine üstte


# ---------------------------------------------------------------- otomatik test

## Bot konuşulacak kişinin önüne konur: önce yüzünün baktığı yön, olmazsa oyuncudan yana ya da yanları; aradaki
## yol duvarsız olmalı (eskiden oyuncudan yana konup Urban'ın atölye duvarının arkasında kalıyordu).
func _auto_stand_near(n: Node3D) -> void:
	# G22: zemin tanığın kendi yüksekliğinde (bölünmüş hub'da surdaki parça iç mahalleden farklı y'de)
	var gy := n.global_position.y
	var base := Vector3(n.global_position.x, gy + 0.05, n.global_position.z)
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
				and not floor_hit.is_empty() and floor_hit["position"].y < gy + 0.4:
			pick = p
			break
	player.global_position = pick
	player.face(n.global_position + Vector3(0, 1.2, 0))


## Otomatik testte bot konuşacağı tanığın önüne konur (uzaktan konuşulan çekimde kadraj denetlenemiyordu).
func _auto_talk(npc: String, pick := -1) -> void:
	var n := _npc_node(npc)
	if npc == "guards":
		n = huseyin
	if n:
		_auto_stand_near(n)
	await _talk(npc, pick)


func _auto_scan(loc: String) -> void:
	_auto_stand_near(_traces[loc]["node"])     # bot izin başına gider (uzaktan taranınca kadrajda iz ve hologram yoktu)
	await _scan(loc)
	if loc == _truth and is_instance_valid(_tolga) and _outcome == "" and not _reporting:
		# Sıcak izden sonra Tolga'yı kendi gözüyle görür: açık bir açıya gider, bakar
		player.global_position = _clear_view(_tolga.global_position, _tolga)
		player.face(_tolga.global_position + Vector3(0, 1.0 if _route == "B" else 1.4, 0))
		var son := Time.get_ticks_msec() + 9000
		while not _goruldu and Time.get_ticks_msec() < son:
			await get_tree().process_frame
		if not _goruldu:
			printerr("AUTOTEST: Tolga görülmedi (%s)" % _truth)
		while _busy or hud.chain_busy():
			await get_tree().process_frame


func _auto() -> void:
	match GameState.autotest_variant:
		"", "wall", "wallkeep", "next":
			await _auto_talk("kadri")
			await _auto_scan("kitchen")
		"tea", "fez":
			await _auto_talk("guards", 0)
		"lost":
			await _auto_talk("guards", 1)
		"form":
			await _auto_talk("lutfi", 0)
			await _auto_scan("tent")
		"byz":
			await _auto_talk("theodoros", 0)
			await _auto_scan("outside")
		"byzniko":
			await _auto_talk("niko")
		"byzcell":
			await _auto_scan("cell")
	if _outcome == "":
		await _report()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)
		if player.powers.seen_here >= NihatPowers.LEGEND_AT:
			await _say("SPK_MUFIDE", "D7_M_LEGEND")
			await _n("D7_N_LEGEND")
		elif player.powers.seen_here > 0:
			await _say("SPK_MUFIDE", "D7_M_SEEN")
	hud.set_objective("")
	hud.set_chase("", 0.0)
	GameState.set_outcome(7, _outcome)
	for extra in _extras():
		GameState.seen_outcomes[extra] = true
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=7 -> 8 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter8.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter8.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _extras() -> Array:
	var a := []
	if GameState.flags.get("ch7_theo", false):
		a.append("7.3")
	if GameState.flags.get("ch7_tea", false):
		a.append("7.4")
	match GameState.flags.get("ch7_wall", ""):
		"torn":
			a.append("7.5a")
		"kept":
			a.append("7.5b")
	return a


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW7_TITLE")
	var side_id := "7.4" if branch == "7a" else "7.3"
	c.nodes = [
		{"id": "arrive", "key": "FLOW7_ARRIVE", "pos": Vector2(0.5, 0.15)},
		{"id": "witness", "key": "FLOW7_WITNESS_A" if branch == "7a" else "FLOW7_WITNESS_B", "pos": Vector2(0.5, 0.28)},
		{"id": side_id, "key": "FLOW_7_4" if branch == "7a" else "FLOW_7_3", "pos": Vector2(0.82, 0.28), "outcome": true},
		{"id": "report", "key": "FLOW7_REPORT", "pos": Vector2(0.5, 0.42)},
		{"id": "7.1", "key": "FLOW_7_1", "pos": Vector2(0.3, 0.56), "outcome": true},
		{"id": "7.2", "key": "FLOW_7_2", "pos": Vector2(0.72, 0.56), "outcome": true},
		{"id": "wall", "key": "FLOW7_WALL", "pos": Vector2(0.3, 0.7)},
		{"id": "7.5a", "key": "FLOW_7_5A", "pos": Vector2(0.14, 0.84), "outcome": true},
		{"id": "7.5b", "key": "FLOW_7_5B", "pos": Vector2(0.46, 0.84), "outcome": true},
	]
	c.edges = [["arrive", "witness"], ["witness", side_id], ["witness", "report"], ["report", "7.1"], ["report", "7.2"],
		["7.1", "wall"], ["wall", "7.5a"], ["wall", "7.5b"]]
	c.taken["arrive"] = true
	c.taken["witness"] = true
	c.taken["report"] = true
	c.taken[_outcome] = true
	for e in _extras():
		c.taken[e] = true
	if GameState.flags.has("ch7_wall"):
		c.taken["wall"] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH7_STATS") % [int(_loyalty()), GameState.paradox, int(GameState.flags.get("buro_baskisi", 0))],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW7_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if not _busy and phase == "git" and id == "report" and _git_rapor:
		p = tr("UI_PROMPT7_REPORT")
	elif not _busy and phase in ["free", "git"] and id.begins_with("gecis:"):
		p = _gecis.istem(id)
	elif not _busy and phase == "free":
		if SPEAKERS.has(id):
			p = tr("UI_PROMPT3_TALK") % tr(SPEAKERS[id] if id != "guards" else "UI_CH7_GUARDS")
		elif id == "clerk:6":
			p = tr("UI_PROMPT3_TALK") % tr("SPK_THEODOROS")
		elif id.begins_with("clerk:"):
			p = tr("UI_PROMPT6_CLERK") % ByzCity.GREEK[int(id.trim_prefix("clerk:"))]     # yanıt veriyordu ama istem yoktu
		elif id.begins_with("trace:") and not _scanned.has(id.trim_prefix("trace:")):
			p = tr("UI_PROMPT7_SCAN")
		elif id == "report" and not _rapor_bekler:
			p = tr("UI_PROMPT7_REPORT" if _bir_iz_var() else "UI_PROMPT7_BOS")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if not _busy and phase in ["free", "git"] and id.begins_with("gecis:"):
		_gec(id == "gecis:sur")
		return
	if not _busy and phase == "git" and _git_rapor and id == "report":
		_daktiloda = true
		return
	if _busy or phase != "free":
		return
	if id == "clerk:6":
		id = "theodoros"
	if SPEAKERS.has(id):
		_talk(id)
	elif id.begins_with("trace:"):
		_scan(id.trim_prefix("trace:"))
	elif id == "report":
		if not _bir_iz_var():
			player.hand_gesture("reach")      # kâğıt boş kalır: istem ne gerektiğini yazıyor
		elif hud.chain_busy() and not GameState.autotest:
			_rapor_beklet()
		else:
			_report()
	elif id.begins_with("clerk:"):
		hud.bark("SPK_CLERK", "D7_CLERK_QUEUE", 2.5)
	else:
		match id:
			"goat":
				# "Sigortası var": keçiyi yalnız pazarda yakaladıysa (goat_caught; Kadri'nin termos takasında keçi yok)
				hud.bark("SPK_NIHAT", "D7_N_GOAT" if GameState.flags.get("goat_caught", false) else "D7_N_GOAT_PLAIN", 3.0)
			"cannon":
				hud.bark("SPK_NIHAT", "D7_N_CANNON" if GameState.flags.get("cannon_taped", false) else "D7_N_CANNON_PLAIN", 3.5)
			"candarli":
				hud.bark("SPK_CANDARLI", "D7_C_NOBODY", 3.0)
			"letter":
				hud.bark("SPK_SOLDIER", GameState.letter_reply_key(), 3.0)
			"exit":
				hud.bark("SPK_NIHAT", "D7_N_GATE", 3.0)
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

## Tarama ya da konuşma sürüyor: sözü yoldaki talimatın önüne geçer
func _is_soyler() -> bool:
	return _busy and not _reporting


func _n(key: String) -> void:
	await hud.say("SPK_NIHAT", key, _is_soyler())


func _say(speaker: String, key: String) -> void:
	var who: Node3D = null
	for k in SPEAKERS:
		if SPEAKERS[k] == speaker:
			who = _npc_node(k)
	if who and who is Person:
		(who as Person).talking = true
	await hud.say(speaker, key, _is_soyler())
	if who and is_instance_valid(who) and who is Person:
		(who as Person).talking = false


func _wait(s: float) -> void:
	if GameState.autotest and not GameState.pace:      # PACE çekiminde beklemeler gerçek
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout     # duraklatmada beklemez


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var expected: String = {"": "7.1", "tea": "7.1", "lost": "7.2", "form": "7.1", "wall": "7.1", "wallkeep": "7.1",
		"byz": "7.1", "byzniko": "7.2", "byzcell": "7.1", "next": "7.1", "fez": "7.1"}[GameState.autotest_variant]
	var ok := _outcome == expected
	match GameState.autotest_variant:
		"tea":
			ok = ok and GameState.flags.get("ch7_tea", false)
		"fez":
			ok = ok and GameState.flags.get("ch7_tea", false) and _fan_line == "D7_HUSEYIN_FAN_HUFEZ" and huseyin.hat == "fez" and not huseyin.has_hat_on()
		"form":
			ok = ok and GameState.flags.get("ch7_form", false)
		"wall":
			ok = ok and GameState.flags.get("ch7_wall", "") == "torn" and GameState.flags.get("nihat_rulefree", false)
		"wallkeep":
			ok = ok and GameState.flags.get("ch7_wall", "") == "kept" and int(_loyalty()) == 50
		"byz":
			ok = ok and GameState.flags.get("ch7_theo", false)
	if GameState.chapter_outcomes.get(7, "") != _outcome:
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=7 variant=%s branch=%s outcome=%s extras=%s sadakat=%d baski=%d hour=%.1f" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, branch, _outcome, str(_extras()), int(_loyalty()),
		int(GameState.flags.get("buro_baskisi", 0)), _hour])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	Engine.time_scale = 0.0
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	Engine.time_scale = 1.0
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.8, false).timeout
	phase = "free"
	_hour = 13.5
	_update_objective()
	if branch == "7a":
		player.global_position = door.position + Vector3(-0.6, 0.05, -2.0)
		player.face(Vector3(-2.0, 1.2, -20.0))
		hud.bark("SPK_MUFIDE", "D7_M_BRIEF", 30.0)
		await get_tree().create_timer(0.4, false).timeout
		await _shot("c7_01_saha.png")
		player.global_position = hasan.global_position + Vector3(-1.6, 0.05, 2.4)
		player.face(hasan.global_position + Vector3(0.8, 1.3, 0))
		hud.bark("SPK_HUSEYIN", "D7_HUSEYIN_TEA", 30.0)
		await get_tree().create_timer(0.4, false).timeout
		await _shot("c7_02_cay.png")
		var n: Node3D = _traces["kitchen"]["node"]
		player.global_position = n.global_position + Vector3(2.4, 0.05, 2.2)
		player.face(n.global_position)
		await get_tree().create_timer(0.3, false).timeout
		await _shot("c7_03_iz.png")
		phase = "scan"
		_holo_shot("kitchen")
		await get_tree().create_timer(0.6, false).timeout
		await _shot("c7_04_hologram.png")
		_build_wall_ui()
		_wall_bar.size.x = 300
		_wall_form_l.rotation = -0.14
		_wall_form_r.rotation = 0.14
		hud.set_qte(tr("UI_CH7_TEAR"))
		await _shot("c7_05_duvar.png")
		get_tree().quit()
		return
	player.global_position = theodoros.global_position + Vector3(0.9, 0.05, 2.6)
	player.face(theodoros.global_position + Vector3(0, 1.3, 0))
	hud.bark("SPK_THEODOROS", "D7_THEO_CHAT", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c7_06_theodoros.png")
	var cn: Node3D = _traces["cell"]["node"]
	player.global_position = cn.global_position + Vector3(1.6, 0.05, 1.4)
	player.face(Vector3(-4.2, 1.2, 12.0))
	hud.bark("SPK_NIHAT", "D7_N_TRACE_CELL", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c7_07_zindan.png")
	get_tree().quit()


func _holo_shot(loc: String) -> void:
	var spot: Vector3 = (_traces[loc]["node"] as Node3D).global_position + Vector3(0.9, 0, -0.6)
	var holo := Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez", "apron": Color("e8e2d4")})
	holo.position = spot
	add_child(holo)
	holo.rotation.y = -0.6
	await get_tree().process_frame
	_holo_boya(holo)
	player.face(spot + Vector3(0, 1.0, 0))
	hud.bark("SPK_NIHAT", "D7_N_HOLO_KITCHEN", 30.0)
	holo.stamp()
