extends Node3D
## Bölüm 11 — Yüzleşme (Nihat + Tolga · 25 Nisan 1453, gece). CHAPTERS Bölüm 11.
##
## Kontrol sahne ortasında el değiştirir: önce Nihat, sonra Tolga.
## Nihat saha kapısından geceye iner. Bölüm 7'de Tolga'nın yeri bulunduysa (7.1) tarayıcı onu
## gösterir; bulunamadıysa (7.2) iz kaybolur (11.4; Büro Baskısı kritikse Nihat görevden alınır).
## Yüzleşme: "Bay Tolga. Form Z-1453'ü doldurmadınız." Araya girenler:
##   Pijamalı Hikmet (8.4) → formlarla sözlü kavga, Tolga kaçar (11.5)
##   Niko (dost, 6b.4) → Sinerji'yi fırlatır, Tolga kaçar (11.6)
## Yoksa ⏱ Nihat olarak: Tutukla / Rapor et ama bırak / Yardım et
##   (Yardım et: Kuralsızsa doğrudan; Sadakat < 35 ise ⏱ Yönetmelik Duvarı; yoksa eli titrer, bırakır)
## Sonra Tolga olarak (tutuklamada): üç tur, ⏱ İkna olasılığı %: eşya göster (🥜 +15), dürüst ol,
##   sigorta mantığı, kaç ya da teslim ol.
##   11.1 tutuklandı · 11.2 serbest/kaçtı · 11.3 Nihat katıldı · 11.4 iz kaybedildi · 11.5 · 11.6
##   --autotest[=arrest|escape|persuade|help|helpwall|lost|fired|hikmet|niko]   (varsayılan: 11.2)

const YururSoz := preload("res://scripts/level/yurur_soz.gd")
const Esya := preload("res://scripts/level/buro_esya.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const TOLGA_POS := Vector3(-4.0, 0.0, -43.0)
const FIRE_POS := Vector3(-4.6, 0.0, -41.6)
const KITCHEN_TOLGA := Vector3(-11.4, 0.0, -5.2)
const KITCHEN_FIRE := Vector3(1.5, 0.0, 0.7)      # tentenin köşe direğinden ve bezinden uzakta (altında yanıyordu)
const CANNON_TOLGA := Vector3(6.5, 0.0, -17.0)
const TURNS := 3
## Dal bölümü başarıyla kapanırsa Tolga'nın 1453 hikâyesi biter, Bölüm 12 oynanmaz (CHAPTERS Bölüm 10)
const SKIP_12 := ["10B.1", "10B.2", "10B.3", "10Z.1", "10G.1", "10A.1", "10L.1"]

var day: CampDay
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _tolga_saw_fly := false
var _ambush := false
var _found := true
var _tolga_at := TOLGA_POS
var _persuade := 25.0
var _used: Dictionary = {}
var tolga_npc: Person
var nihat_npc: Person
var hikmet_npc: Hikmet
var door: Node3D


func _ready() -> void:
	GameState.snapshot(11)
	_apply_autotest_setup()
	_found = GameState.chapter_outcomes.get(7, "7.1") != "7.2"
	# Nihat onu bugün topraktan çıkardı (10L.3) ya da arşivde tanıştılar (10A.2): iz kaybolsa da nerede olduğunu bilir
	if str(GameState.chapter_outcomes.get(10, "")) in ["10L.3", "10A.2"] or GameState.flags.get("buried", false):
		_found = true
	var ch10: String = GameState.chapter_outcomes.get(10, "10O.1")
	if ch10 == "10O.2" or ch10.begins_with("10Z"):
		_tolga_at = KITCHEN_TOLGA
	elif ch10.begins_with("10B"):
		_tolga_at = CANNON_TOLGA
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
	IstBaglama.hazirla(11, true)           # İstanbul v2: gece uçuşu yeni şehirde (anahtar kapalıysa eski dünya)
	day = CampDay.new()
	add_child(day)
	day.make_night(true)
	day.goat.chase = null
	if day.ring_node:
		day.ring_node.queue_free()
	_build()
	if GameState.flags.get("big_bang", false):
		_patlama_yeri()
	player.show_remote(true)
	var pw := player.enable_nihat_powers(11)
	if IstBaglama.aktif():
		IstBaglama.ucus_bagla(pw, 3000.0, 110.0)
	else:
		WorldFlight.attach(day.world)         # tek harita: uçuşun zemini, suyu, konma noktaları
		pw.add_landmarks(day.world_landmarks(), 3000.0, 110.0)
		pw.add_forms(day.world_forms())
		pw.add_perches(day.world_perches())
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


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	match GameState.autotest_variant:
		"help":
			GameState.flags["nihat_rulefree"] = true
		"helpwall":
			GameState.flags["sadakat"] = 30
			GameState.flags.erase("nihat_rulefree")
		"lost":
			GameState.chapter_outcomes[7] = "7.2"
		"fired":
			GameState.chapter_outcomes[7] = "7.2"
			GameState.flags["buro_baskisi"] = 4
		"hikmet":
			GameState.chapter_outcomes[8] = "8.4"
		"niko":
			GameState.flags["niko_friend"] = true


func _loyalty() -> float:
	return float(GameState.flags.get("sadakat", 60))


var _seek_range := 45.0     # tarayıcının menzili: başlangıç uzaklığından az olmaz (47 m'den başlayınca gösterge 0'dı)
var _seek_t := 0.0
var _seek_marked := false


func _process(_delta: float) -> void:
	if phase in ["seek", "kacis"] and is_instance_valid(tolga_npc) or phase == "ara":
		_tarayici_sur(_delta)
	elif player and player.tarayici and player.tarayici.isi and not _taraniyor:      # Tolga bulundu: tarayıcı cebe, konuşurken eli boş
		player.tarayici_ac(false)


## Arama: gösterge ve tarayıcı. "kacis": Tolga koşarken gösterge düşer (11.5). "ara": iz kayboldu, hep boş gösterir (11.4)
func _tarayici_sur(_delta: float) -> void:
	var v := 0.0
	if phase == "seek" or phase == "kacis" and tolga_npc.visible:
		var d := player.global_position.distance_to(tolga_npc.global_position)
		v = clampf(1.0 - d / _seek_range, 0.0, 1.0)
	if phase == "seek":
		# Tarayıcı yön göstermez: 45 sn'de bulunamadıysa hedef işareti de çıkar
		_seek_t += _delta
		if _seek_t > 45.0 and not _seek_marked and not _anlat:
			_seek_marked = true
			hud.set_objective(tr("UI_OBJ11"), tolga_npc, 1.9)
	Player.Tarayici.gosterge(hud, v)      # yeşilden kırmızıya; kovalamaca müziği çalmaz
	var t := player.tarayici
	if t and not t.isi:
		player.tarayici_ac(true)
		t.izler = func() -> Array: return [tolga_npc] if is_instance_valid(tolga_npc) and tolga_npc.visible else []
		if phase != "kacis":
			t.tanit(hud)
	player.set_scanner(v)


## Büyük Patlama'dan (10B.3) geriye: savrulmuş toprağın çukuru, yanık kalas kırıkları, tüten yer (10B'nin bıraktığı enkaz). Top
## gizlenince görünmez duvarı ve "topçuların yanına git" noktası kalıyordu
func _patlama_yeri() -> void:
	preload("res://scripts/level/patlama_yeri.gd").kur(day, self)
	hud.tolga_soot = true      # "yüzü hâlâ is içinde": Tolga'ya geçince portresinde de
	if tolga_npc:
		Crowd.sonra(self, 0.6, func() -> void:
			if is_instance_valid(tolga_npc):
				Vfx.soot(tolga_npc))


## Ateş yatağının çevresi: kül halkası, kömür parçaları, yarı yanmış odun (her tür tek çoklu ağ, çarpışmasız)
func _hearth(c: Vector3) -> void:
	var hy := func(x: float, z: float) -> float: return CampDay.height(x, z)
	var ring := func(x: float, z: float) -> bool:
		var d := Vector2(x - c.x, z - c.z).length()
		return d > 0.45 and d < 1.25
	var area := Rect2(c.x - 1.3, c.z - 1.3, 2.6, 2.6)
	Nature.ground_detail(self, area, "ash", 2.2, 1101, hy, ring)
	Nature.ground_detail(self, area, "coal", 6.0, 1102, hy, ring)


func _build() -> void:
	# Tolga: ateşin başında, yarını bekliyor
	# Fes kapalıysa Tolga başı açık (her yolda fesliydi). İz kaybolduysa (11.4) burada yok: ateş boş yanar
	if _found:
		tolga_npc = Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"),
			"hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})
		tolga_npc.position = _tolga_at
		add_child(tolga_npc)
	if _tolga_at == CANNON_TOLGA:
		# Elçi ile Saruca'nın sahnesi Tolga'nın oturduğu yerdeydi: biri içinde duruyor, istemleri de onunkini örtüyordu
		for p: Person in [day.envoy, day.saruca]:
			if p:
				p.visible = false
		day.nokta_ac("ev:envoy", false)
	# Gece yarısı nişan talimi olmaz
	for a in day.find_children("*", "Node", true, false):
		if a.get_script() == preload("res://scripts/npc/archer_loop.gd") and a.get_parent() is Person:
			(a.get_parent() as Person).visible = false
	day.nokta_ac("mg:archery", false)
	var bakis := func(f: Vector3) -> void:
		if tolga_npc:
			tolga_npc.rotation.y = atan2(f.x - _tolga_at.x, f.z - _tolga_at.z)
	if _tolga_at == KITCHEN_TOLGA:
		# Mutfak yolunda da ateşin başında ("Ateşin başında", "Ateş çıtırdıyor": mutfakta ateş yoktu)
		var kfire := _tolga_at + KITCHEN_FIRE
		day.lights.append(Night.campfire(day, kfire, 0.7))
		bakis.call(kfire)
	if _tolga_at == TOLGA_POS:
		day.lights.append(Night.campfire(day, FIRE_POS, 0.8))
		bakis.call(FIRE_POS)
	elif _tolga_at == CANNON_TOLGA:
		# 10B: Tolga topun başında, ateşin başında replikleri (D11_N_FOUND, D11_N_DECIDE) her yolda geçer: ateş de orada
		var fire_at := _tolga_at + Vector3(-2.0, 0.0, 1.4)
		day.lights.append(Night.campfire(day, fire_at, 0.8))
		bakis.call(fire_at)
	# Ateşin dibinde kül ve dökülmüş kömür
	var fire_here: Vector3 = {KITCHEN_TOLGA: KITCHEN_TOLGA + KITCHEN_FIRE, TOLGA_POS: FIRE_POS,
		CANNON_TOLGA: CANNON_TOLGA + Vector3(-2.0, 0.0, 1.4)}.get(_tolga_at, Vector3.INF)
	if fire_here != Vector3.INF:
		_hearth(fire_here)
	# 10Z.2: mutfak bugün yandı; tentenin arkası ve kazanların başı hâlâ tütüyor (aynı gece sapasağlamdı)
	if str(GameState.chapter_outcomes.get(10, "")) == "10Z.2":
		Vfx.smolder(self, Vector3(-12.0, 0.9, -9.3), 0.5, true, true)
		Vfx.smolder(self, Vector3(-13.9, 0.5, -10.7), 0.7, true, true)
	if tolga_npc:
		Props.interactable(self, "tolga", Vector3(1.4, 2.0, 1.4), _tolga_at + Vector3(0, 1.0, 0))
		tolga_npc.set_activity("sit_ground")       # ateşin başında oturur, yarını bekler (ayakta duruyordu)
	# Ordugâh yolunda (6a) keçi Tolga'nın peşinde: yanında yatar ("beni kendisi takip ediyordu"; 55 m ötedeydi)
	if tolga_npc and day.goat and not str(GameState.chapter_outcomes.get(6, "")).begins_with("6b"):
		day.goat.global_position = _tolga_at + (Vector3(-1.3, 0, 0.9) if _tolga_at == KITCHEN_TOLGA else Vector3(1.3, 0, 0.9))
		day.goat.follow = tolga_npc
	# Büro'nun saha kapısı (Bölüm 7'deki)
	door = Node3D.new()
	door.position = CampDay.SPAWN + Vector3(0, 0, 2.6)
	add_child(door)
	if Esya.acik():
		Esya.saha_kapisi(door)
	else:
		for s in [-1, 1]:
			Props.box(door, Vector3(0.14, 2.4, 0.2), Vector3(s * 0.62, 1.2, 0), Color("8a8f98"))
		Props.box(door, Vector3(1.38, 0.14, 0.2), Vector3(0, 2.4, 0), Color("8a8f98"))
		Props.box(door, Vector3(1.1, 2.3, 0.06), Vector3(0, 1.15, 0.02), Color("5a6470"))
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.8, -0.8)
	glow.light_color = Color("b8d8ff")
	glow.light_energy = 1.2
	glow.omni_range = 4.0
	glow.light_specular = 0.0      # kanadın üstünde beyaz top gibi parlıyordu
	door.add_child(glow)
	_kapi_cevresi()


## Kapı boş bozkıra çakılmış gibiydi: eşiğin çevresinde itilmiş toprak, dışa yatmış ezik ot, aralıktan yere düşen ışık, gürültüye
## gelmiş iki kişi (biri kandiliyle eğilmiş bakıyor, öbürü yanındakine kapıyı anlatıyor).
func _kapi_cevresi() -> void:
	var Iz := preload("res://scripts/level/zemin_iz.gd")
	var hf := func(x: float, z: float) -> float: return CampDay.height(x, z)
	var k: Vector3 = door.position
	Iz.itilmis(self, k, Vector2(0.82, 0.32), 0.62, 0.15, Color("3d3226"), 11)
	Iz.tas(self, [[k + Vector3(-1.1, 0, -0.5), 0.6, 14, 0.02, 0.07], [k + Vector3(1.2, 0, 0.2), 0.6, 14, 0.02, 0.08], [k + Vector3(0, 0, -1.6), 1.7, 34, 0.012, 0.05]], 1101, hf)
	Iz.saman(self, [[k, 2.3, 760]], 1102, Color("4d5c2e"), Color("8a8650"), Vector2(0.10, 0.26), hf, true, 0.34)
	Iz.saman(self, [[k + Vector3(0, 0, -1.0), 2.4, 160]], 1103, Color("a58a55"), Color("cbb37c"), Vector2(0.05, 0.14), hf)
	Nature.ground_detail(self, Rect2(k.x - 3.6, k.z - 3.2, 7.2, 6.4), "grass", 7.0, 1104, hf, func(x: float, z: float) -> bool:
		var d := Vector2(x - k.x, z - k.z).length()
		return d > 2.0 and d < 3.6 and not (absf(x - k.x - 0.9) < 0.7 and z < k.z))
	var l: Array = []
	Iz.yuru(l, [k + Vector3(0.2, 0, -0.5), k + Vector3(0.7, 0, -1.6), k + Vector3(0.9, 0, -2.3)], 0, 1105)
	Iz.yuru(l, [k + Vector3(7.0, 0, -2.0), k + Vector3(4.0, 0, -0.6), k + Vector3(2.2, 0, 0.1)], 0, 1106)
	Iz.yuru(l, [k + Vector3(-6.5, 0, -3.0), k + Vector3(-4.0, 0, -0.8), k + Vector3(-2.4, 0, 0.0)], 0, 1107)
	Iz.izler(self, l, Vector3(0.3, 0.8, -0.5).normalized(), hf)
	# Işık: gölgesiz dar spot otu ve toprağı aydınlatır, ince leke iki kanadın arasını yere çizer
	var sp := SpotLight3D.new()
	sp.position = Vector3(0, 2.2, -0.2)
	sp.rotation_degrees = Vector3(-62.0, 0, 0)
	sp.light_color = Color("cfe2ff")
	sp.light_energy = 1.35
	sp.light_specular = 0.2
	sp.spot_range = 4.6
	sp.spot_angle = 44.0
	sp.spot_attenuation = 1.1
	door.add_child(sp)
	var im := ShaderMaterial.new()
	im.shader = preload("res://scripts/level/kapi_isik.gdshader")
	im.set_shader_parameter("doku", Dressing.siva_doku())
	for yon: float in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.name = "KapiIsigi"
		var q := PlaneMesh.new()
		q.size = Vector2(3.0, 2.8)
		mi.mesh = q
		mi.material_override = im
		mi.position = Vector3(0, 0.022, yon * (0.33 + 1.4))
		mi.rotation.y = 0.0 if yon > 0.0 else PI
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		mi.set_meta("is_golgesiz", true)
		door.add_child(mi)
	# Meraklılar
	var kisi: Array = []
	for q: Array in [["osm_azap", Vector3(2.05, 0, 0.45), Color("6a4a34"), "azap"], ["osm_isci", Vector3(-2.15, 0, 0.55), Color("4a5a3a"), "turban"], ["osm_isci", Vector3(-2.95, 0, -0.05), Color("7a6a4a"), "turban"]]:
		var p := Person.new({"coat": q[2], "pants": Color("3a342c"), "hat": q[3], "mustache": true, "n": 1100 + kisi.size()})
		p.set_meta("gderi_tip", q[0])
		p.set_meta("no_talk", true)
		p.set_meta("no_chat", true)
		add_child(p)
		p.look_at_from_position(k + (q[1] as Vector3), Vector3(k.x, 0, k.z - 0.1) if kisi.size() != 1 else k + Vector3(-2.7, 0, -0.1), Vector3.UP)
		p.rotate_y(PI)
		kisi.append(p)
	(kisi[0] as Person).equip("lamp")
	(kisi[1] as Person).set_activity("sohbet_el")
	(kisi[2] as Person).set_activity("goge_siper")
	Crowd.sonra(self, 0.8, func() -> void:
		if is_instance_valid(kisi[0]) and kisi[0].rig:
			kisi[0].rig.bel_egim = 0.32)


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH11_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH11_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	player.global_position = door.position + Vector3(0.9, 0.05, -2.2)
	player.face(door.position + Vector3(0, 1.4, 0))       # "Saha kapısı yine tarlanın ortasında": kapı kadrajda
	_capture_mouse()
	Audio.sfx("door_metal", -8.0)          # saha kapısından iniş
	player.shake(0.15)
	await hud.fade_to(0.0, 1.0)
	await _n("D11_N_ARRIVE")
	var legend: bool = GameState.flags.get("flying_legend", false)
	# Şenlik ateşleri: tarihte 26 Mayıs gecesi; burada bir ay erken (Büro bunu anomali olarak kaydeder)
	var lines: Array = [["SPK_NIHAT", "D11_N_ILLUM"], ["SPK_MUFIDE", "D11_M_ILLUM"], ["SPK_NIHAT", "D11_N_ILLUM_2"]]
	# Bölüm 7'de görünürken uçtuysa ordugâh bu gece "fötr şapkalı cin"i konuşuyor
	if legend:
		lines.append_array([["SPK_WITNESS", "D11_RUMOR_1"], ["SPK_WITNESS", "D11_RUMOR_2"], ["SPK_NIHAT", "D11_N_RUMOR"]])
	if not _found:
		await _bos_ara(lines)
		await _lost()
	else:
		# Arama hemen başlar: ateşler, telsiz ve söylenti oyuncu yürürken konuşulur (35-50 sn donuktu). Görevi anlatan iki söz başta;
		# Tolga'ya varınca kalan sözler, o tarayıcıyla doğrulanırken biter
		lines = [["SPK_MUFIDE", "D11_M_FOUND"], ["SPK_NIHAT", "D11_N_FOUND"]] + lines
		phase = "seek"
		_seek_range = maxf(45.0, player.global_position.distance_to(tolga_npc.global_position) * 1.15) if tolga_npc else 45.0
		hud.set_objective(tr("UI_OBJ11"))
		player.frozen = false
		_yolda_anlat(lines, "seek")
		if GameState.autotest:
			while _anlat:      # test botu ışınlanır: konuşan görüşten çıkmasın
				await get_tree().process_frame
			await _confront()
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _end_chapter()


## Oyuncu yürürken sırayla söylenen sözler. Hiçbiri düşmez: Tolga'ya erken varan, sözler sürerken onu tarayıcıyla doğrular
var _anlat := false
var _mirilti := false

func _yolda_anlat(lines: Array, evre: String) -> void:
	_anlat = true
	for l: Array in lines:
		while _mirilti and phase == evre:      # Tolga'nın mırıltısı duyulurken bekler
			await get_tree().process_frame
		await hud.say_chain([l])
	_anlat = false


## İz kayıp (7.2): Nihat yine de üç ateş başına bakar, tarayıcı hiçbirinde ötmez (42 sn donuk dinleniyordu). Üçü görülünce ya da
## 70 sn sonra _lost
func _bos_ara(lines: Array) -> void:
	if GameState.autotest:
		await _yolda_anlat(lines, phase)
		return
	phase = "ara"
	var kalan: Array = [Vector3(-4.0, 0, 9.0), Vector3(-12.0, 0, -2.0), Vector3(11.0, 0, -3.0)]
	var isaret: Array = []
	for p: Vector3 in kalan:
		var m := Marker3D.new()
		m.position = Vector3(p.x, CampDay.height(p.x, p.z), p.z)
		add_child(m)
		isaret.append(m)
	var secim: Array = isaret.map(func(m: Marker3D) -> Array: return [func(): return m if is_instance_valid(m) else null, "", 1.4])
	hud.set_objective(tr("UI_OBJ11"), null, 1.4, secim)
	player.frozen = false
	_yolda_anlat(lines, "ara")
	var t := 0.0
	while not isaret.is_empty() and t < 70.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		for m: Marker3D in isaret.duplicate():
			if Vector2(m.position.x - player.global_position.x, m.position.z - player.global_position.z).length() < 4.5:
				isaret.erase(m)
				m.queue_free()
	for m: Marker3D in isaret:
		m.queue_free()
	while _anlat:
		await get_tree().process_frame
	phase = "lost"
	hud.set_chase("", 0.0)
	hud.set_objective("")
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)


## 7.2: iz yok. Büro Baskısı kritikse görevden alınır (N3).
func _lost() -> void:
	# Eli boş dönüş: telsiz konuşması saha kapısına yürürken akar (30 sn donuk dinleniyordu), kapıya varınca biter
	if not GameState.autotest:
		hud.set_objective(tr("UI_OBJ11_DOOR"), door, 1.2)
	# Bizans yolunda (7b) rapor "tavuk" gitti, ordugâhta "keçi"
	var hen := str(GameState.chapter_outcomes.get(6, "")).begins_with("6b")
	await YururSoz.oyna(hud, player, [["SPK_NIHAT", "D11_N_LOST_1_HEN" if hen else "D11_N_LOST_1"],
		["SPK_MUFIDE", "D11_M_LOST_HEN" if hen else "D11_M_LOST"]])
	if int(GameState.flags.get("buro_baskisi", 0)) >= 4:
		await YururSoz.oyna(hud, player, [["SPK_MUFIDE", "D11_M_FIRED"], ["SPK_NIHAT", "D11_N_FIRED"]])
		await _kapiya()
		await hud.card([[tr("UI_CH11_FIRED"), 30, Color("f2e6c9")], [tr("UI_CH11_FIRED_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
		hud.clear_card()
		# Görevden alınan Nihat kuşatma boyunca Büro'yu yine yönetiyor (17-27): yeni model gelene kadar dosya onda
		await _n("D11_N_FIRED_LAST")
		GameState.flags["nihat_dismissed"] = true
	else:
		await YururSoz.oyna(hud, player, [["SPK_NIHAT", "D11_N_LOST_2"]])
		await _kapiya()
	_outcome = "11.4"


func _kapiya() -> void:
	var t := 0.0
	while not GameState.autotest and t < 60.0 and player.global_position.distance_to(door.global_position) > 3.4:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	hud.set_objective("")
	player.frozen = true
	player.velocity = Vector3.ZERO
	if not GameState.autotest:
		player.face(door.global_position + Vector3(0, 1.4, 0))


func _confront() -> void:
	if _busy or phase != "seek":
		return
	_busy = true
	phase = "talk"
	hud.set_chase("", 0.0)
	hud.set_objective("")
	# Önce tarayıcı Tolga'ya tutulur; yolda başlayan sözler bu sırada biter (oyuncu donup bekliyor ya da sözler düşüyordu)
	_tara_bekler = tolga_npc != null and not GameState.autotest
	if _tara_bekler:
		hud.set_objective(tr("UI_OBJ11_SCAN"), tolga_npc, 1.9)
		_on_focus(player.focus_id)
	while _anlat or _taraniyor:
		await get_tree().process_frame
	var was_cloaked := player.powers != null and player.powers.cloaked
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)
	if GameState.autotest:
		player.global_position = _tolga_at + Vector3(0.4, 0.05, 2.2)
		player.face(tolga_npc.global_position + Vector3(0, 1.2, 0))
	tolga_npc.look_target = player
	tolga_npc.set_activity("")                 # denetçiyi görünce ayağa kalkar
	# Konuşma donuk dinlenmez (40 sn'ydi): ateşin başında gezilir, bu sırada tarayıcı Tolga'ya tutulup kim olduğu doğrulanır
	var satir: Array = []
	# Tolga, denetçiyi uçarken gördüyse ya da denetçi görünmezken yanında belirdiyse: ilk tepki odur (iki söz konuştuktan sonra
	# "AAH! Nereden çıktınız?!" diyordu)
	if was_cloaked or _ambush:
		satir.append(["SPK_NIHAT", "D11_N_AMBUSH"])
		satir.append(["SPK_TOLGA", "D11_T_AMBUSH"])
	elif _tolga_saw_fly:
		satir.append(["SPK_TOLGA", "D11_T_SAW_FLY"])
		satir.append(["SPK_NIHAT", "D11_N_SAW_FLY"])
	if GameState.flags.get("big_bang", false):
		satir.append(["SPK_NIHAT", "D11_N_BOOM"])
		satir.append(["SPK_TOLGA", "D11_T_BOOM"])
	elif GameState.flags.get("buried", false):
		# Lağımda (10L.3) Nihat toprağın altından Tolga'yı çıkardı: tanışmışlardı
		satir.append(["SPK_NIHAT", "D11_N_BURIED"])
		satir.append(["SPK_TOLGA", "D11_T_BURIED"])
	elif int(GameState.flags.get("direnc", 0)) >= 1:
		satir.append(["SPK_NIHAT", "D11_N_BYZ"])
		satir.append(["SPK_TOLGA", "D11_T_BYZ" if GameState.flags.get("breach_taped", false) else "D11_T_BYZ_HELP"])
	# Arşivde (10A, kurucu formunu reddetti) tanıştılar: yeniden kendini tanıtması resmîyetten
	if GameState.chapter_outcomes.get(10, "") == "10A.2":
		satir.append(["SPK_NIHAT", "D11_N_KNOWN"])
	elif GameState.chapter_outcomes.get(10, "") == "10L.3":
		satir.append(["SPK_NIHAT", "D11_N_KNOWN_TUNNEL"])
	satir.append(["SPK_NIHAT", "D11_N_01"])
	satir.append(["SPK_TOLGA", "D11_T_02"])
	# Keçi Osmanlı ordugâhında (6a) peşe takılır; "sigortalı" yalnız pazarda Tolga onu yakaladıysa (goat_caught; 6a.4
	# yetmez, kaftan termos takasıyla da gelir). Bizans yolunda tavuk.
	var ch6 := str(GameState.chapter_outcomes.get(6, ""))
	if ch6.begins_with("6b"):
		satir.append(["SPK_NIHAT", "D11_N_03_HEN" if "chickpeas" in GameState.bag else "D11_N_03_HEN_NOLEB"])
		satir.append(["SPK_TOLGA", "D11_T_04_SINERJI" if GameState.flags.get("sinerji", false) else "D11_T_04_HEN"])     # adını kendi koyduğu tavuğu reddetmez
	else:
		satir.append(["SPK_NIHAT", "D11_N_03" if "chickpeas" in GameState.bag else "D11_N_03_NOLEB"])
		satir.append(["SPK_TOLGA", "D11_T_04" if GameState.flags.get("goat_caught", false) else "D11_T_04_GOAT"])
	satir.append(["SPK_NIHAT", "D11_N_05"])
	await YururSoz.oyna(hud, player, satir, tolga_npc, 6.0)
	while _taraniyor:
		await get_tree().process_frame
	_tara_bekler = false
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.face(tolga_npc.global_position + Vector3(0, 1.5, 0))
	# Araya girenler
	if GameState.chapter_outcomes.get(8, "") == "8.4":
		await _hikmet_interrupts()
		_busy = false
		return
	if GameState.flags.get("niko_friend", false):
		await _niko_interrupts()
		_busy = false
		return
	await _nihat_decides()
	_busy = false


func _hikmet_interrupts() -> void:
	var h := Hikmet.new()
	hikmet_npc = h
	# Karanlıktan koşarak gelir (ışınlanır gibi beliriyordu); Nihat sesin geldiği yere döner
	# (Topun başında ateş o yanda: taşların üstünde duruyordu, öbür yandan gelir)
	var yan := 1.0 if _tolga_at == CANNON_TOLGA else -1.0
	var h_to := _tolga_at + Vector3(2.4 * yan, 0, 1.2)
	h.position = h_to + Vector3(5.0 * yan, 0, 3.0)
	h.look_target = player
	add_child(h)
	h.carry_gun()
	h.face_toward(h_to)
	var hw := create_tween()
	hw.tween_property(h, "position", h_to, 0.05 if (GameState.autotest and not GameState.pace) else 1.4)
	for k in 5:
		get_tree().create_timer(k * 0.26, false).timeout.connect(Audio.sfx.bind("footstep_slipper_%d" % (k % 4 + 1), -6.0))
	player.face(h.position + Vector3(0, 1.4, 0))     # karanlıktan çıktığı yere bakar, gelişini izler
	if hw.is_running():
		await hw.finished
	player.face(h_to + Vector3(0, 1.4, 0))
	await _say("SPK_HIKMET", "D11_H_01")
	await _n("D11_N_H_02")
	await _n("D11_N_H_GUN")
	await _say("SPK_HIKMET", "D11_H_GUN")
	# Form savaşı ayakta dinlenir: oyuncu Hikmet'in çevresinde serbesttir (sekiz söz üst üste donuktu)
	await YururSoz.oyna(hud, player, [["SPK_HIKMET", "D11_H_03"], ["SPK_NIHAT", "D11_N_H_04"],
		["SPK_HIKMET", "D11_H_05"], ["SPK_NIHAT", "D11_N_H_06"]], h, 6.0)
	# Bu arada Tolga sıvışır: Nihat Hikmet'e bakarken koşarak uzaklaşır ve gözden kaybolur
	_tolga_flee()
	if not GameState.autotest:      # oyuncu peşinden koşabilir, gösterge düşer (80 sn donuk dinleniyordu)
		phase = "kacis"
		player.frozen = false
	h.emote("offer")                          # cebinden kendi kâğıdını çıkarır (eli boştu)
	await _say("SPK_HIKMET", "D11_H_07")
	await _tolga_gone()
	if GameState.autotest:
		player.face(_tolga_at + Vector3(0, 1.4, 0))
	await _n("D11_N_H_08")
	phase = "talk"
	hud.set_chase("", 0.0)
	player.frozen = true
	# Kavga Hikmet ↔ Nihat ilişkisini bir kademe düşürür (yazılan "kilit" bayrağı hiçbir yerde okunmuyordu)
	GameState.flags["hn_rel"] = maxi(-2, int(GameState.flags.get("hn_rel", 0)) - 1)
	_outcome = "11.5"


func _niko_interrupts() -> void:
	# Bizanslı nöbetçi gece Osmanlı ordugâhında: yamuk sarılmış bir sarıkla kılık değiştirmiş
	var niko := Person.new({"face": "niko", "coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "turban", "mustache": true, "beard": true, "skin": Color("d9a07a")})
	# Karanlıktan koşarak gelir (yanında beliriyordu)
	niko.position = _tolga_at + Vector3(7.5, 0, 3.0)
	niko.look_target = player
	add_child(niko)
	player.face(_tolga_at + Vector3(2.6, 1.5, 1.0))
	await Stage.approach(niko, _tolga_at, 2.8, 3.0)
	player.face(niko.global_position + Vector3(0, 1.5, 0))      # Niko ve fırlattığı tavuk kadrajda (görünmüyorlardı)
	await _say("SPK_NIKO", "D11_NK_00")
	# "Sinerji" Bölüm 4'te Tolga'nın peşine takılan tavuk; o yoksa Niko kendi tavuğunu fırlatır
	await _say("SPK_NIKO", "D11_NK_01" if GameState.flags.get("sinerji", false) else "D11_NK_01_HEN")
	var hen := Chicken.new()
	hen.position = niko.position + Vector3(0, 1.4, 0)
	add_child(hen)
	Audio.sfx("chicken", -4.0, 1.2)        # fırlatılan tavuk çığlık atar (sessizdi)
	niko.emote("swing")
	var tw := create_tween()
	tw.tween_property(hen, "position", player.global_position + Vector3(0, 1.9, 0), 0.6 if not GameState.autotest else 0.05)
	await tw.finished
	player.shake(0.4)
	# Nihat tavukla uğraşırken Tolga kaçar
	_tolga_flee()
	if not GameState.autotest:      # şapkasında tavukla peşinden koşabilir (17 sn donuk dinleniyordu)
		phase = "kacis"
		player.frozen = false
	await _n("D11_N_NK_02")
	await _tolga_gone()
	await _say("SPK_NIKO", "D11_NK_03")
	await _n("D11_N_NK_04")
	phase = "talk"
	hud.set_chase("", 0.0)
	player.frozen = true
	_outcome = "11.6"


## Tolga koşarak kaçar ve gözden kaybolur (Nihat bakınca yerinde kimse yoktur).
func _tolga_flee() -> void:
	if tolga_npc == null or not is_instance_valid(tolga_npc):
		return
	if GameState.autotest and not GameState.pace:
		tolga_npc.visible = false
		return
	# Koşarak uzaklaşır: adım sesleri (gerçek hızda çekimde de görünür; testte anında kayboluyordu)
	for k in 6:
		get_tree().create_timer(k * 0.22, false).timeout.connect(Audio.sfx_at.bind("footstep_grass_%d" % (k % 4 + 1), tolga_npc, -6.0))
	await tolga_npc.leave(player.global_position, 18.0, 0.75, true)


func _tolga_gone() -> void:
	var t := 0.0
	while is_instance_valid(tolga_npc) and tolga_npc.visible and t < 4.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()


## ⏱ Nihat'ın kararı.
func _nihat_decides() -> void:
	player.show_prop("form", 3.0)            # "Elinde form": Z-1453 kadrajda (Nihat'ın eli boştu)
	await _n("D11_N_DECIDE")
	var pick: int = {"arrest": 0, "escape": 0, "persuade": 0, "help": 2, "helpwall": 2}.get(GameState.autotest_variant, 1)
	var c := await hud.choose(["UI_CH11_ARREST", "UI_CH11_RELEASE", "UI_CH11_HELP"], 10.0, pick)
	if c < 0:
		await _n("D11_N_FROZE")
		c = 0
	if c == 2:
		var ok := false
		if GameState.flags.get("nihat_rulefree", false):
			ok = true
		elif _loyalty() < 35.0:
			await _n("D11_N_WALL")
			ok = await RegulationWall.run(hud, player, GameState.autotest_variant == "helpwall")
			if ok:
				GameState.flags["nihat_rulefree"] = true
				await _n("D11_N_WALL_TORN")
			else:
				GameState.flags["sadakat"] = 50
				hud.meters.set_loyalty(50.0)
				await _n("D11_N_WALL_KEPT")
		else:
			await _n("D11_N_CANT_HELP")
		if ok:
			await _switch_to_tolga()
			await _tolga_helped()
			return
		c = 1
	await _switch_to_tolga()
	if c == 1:
		await _tolga_released()
	else:
		await _tolga_arrested()


## Kontrol el değiştirir: Nihat'ın gözünden Tolga'nın gözüne.
func _on_witnessed(n: Node3D) -> void:
	if n == tolga_npc:
		_tolga_saw_fly = true


func _on_eavesdrop(n: Node3D) -> void:
	if n == tolga_npc and phase == "seek" and not _ambush:
		_ambush = true      # açık satır bitince Tolga'nın mırıltısı duyulur, yoldaki sözler onu bekler (sırada bayatlayıp düşüyordu)
		_mirilti = true
		while hud.line_open and phase == "seek":
			await get_tree().process_frame
		if phase == "seek":
			hud.bark("SPK_TOLGA", "D11_T_EAVES" if _to_sultan() else "D11_T_EAVES_ALT", 5.0)
			await get_tree().create_timer(5.6, false).timeout
		_mirilti = false


func _switch_to_tolga() -> void:
	if player.powers:
		player.powers.shutdown()
	await hud.fade_to(1.0, 0.5)
	var nihat_spot := player.global_position
	nihat_npc = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
		"hair": Color("3a2a1e"), "skin": Color("ecb892")})
	nihat_npc.position = Vector3(nihat_spot.x, 0, nihat_spot.z)
	add_child(nihat_npc)
	tolga_npc.visible = false
	player.hand_style = "tolga"
	player.hand.queue_free()
	player.scanner_screen = null
	player._hand_shown = false
	player._build_hand()
	player.show_remote(true)
	player.global_position = _tolga_at + Vector3(0, 0.05, 0)
	player.face(nihat_npc.global_position + Vector3(0, 1.5, 0))
	nihat_npc.look_target = player
	hud.set_nihat_mode(false)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.update_bag(GameState.bag)
	await hud.card([[tr("UI_CH11_SWITCH"), 26, Color("f2e6c9")]], 1.0)
	hud.clear_card()
	await hud.fade_to(0.0, 0.5)


func _tolga_released() -> void:
	await _say("SPK_NIHAT", "D11_N_RELEASE" if _to_sultan() else "D11_N_RELEASE_ALT")
	await _t("D11_T_RELEASE")
	GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 1
	_outcome = "11.2"


func _tolga_helped() -> void:
	# Surların içine giden (12B) Tolga'nın yanında Nihat yok: "yanınızdayım" demez
	await _say("SPK_NIHAT", "D11_N_HELP_1" if _to_sultan() else ("D11_N_HELP_1_WALLS" if int(GameState.flags.get("direnc", 0)) >= 1 else "D11_N_HELP_1_ALT"))
	# Nihat formu uzatır, Tolga alır (yardım dalında hiçbir şey el değiştirmiyordu)
	await Handover.take_from(self, player, nihat_npc, Handover.form_model(), "form", 2.2)
	await _t("D11_T_HELP_2")
	await _say("SPK_NIHAT", "D11_N_HELP_3")
	await _t("D11_T_HELP_4" if _to_sultan() else "D11_T_HELP_4_ALT")
	nihat_npc.emote("nod")
	player.hand_gesture("reach")              # el sıkışma
	GameState.flags["nihat_joined"] = true
	_outcome = "11.3"


## Tutuklama: Tolga'nın üç turu. İkna olasılığı %70'e ulaşırsa Nihat bırakır.
func _tolga_arrested() -> void:
	await _say("SPK_NIHAT", "D11_N_ARREST")
	_persuade = 25.0 + int(GameState.flags.get("hn_rel", 0)) * 10.0
	_show_persuade()
	var plan: Array = {"arrest": ["surrender"], "escape": ["chickpeas", "honest", "run"],
		"persuade": ["chickpeas", "honest", "insurance"]}.get(GameState.autotest_variant, ["surrender"])
	for turn in TURNS:
		var keys: Array = []
		var ids: Array = []
		# Seçenekler en çok 6 (kolda 1-6 tuşları): önce kalan sözlü seçenekler, eşyalar kalan yere
		var opts_left := 0
		for opt in ["honest", "insurance", "run", "surrender"]:
			if not _used.has(opt):
				opts_left += 1
		# Sıra: eldeki eşya, sonra Nihat'a verilebilenler (leblebi, termos, kolonya), sonra kalanlar
		var held := player.held_item() if is_instance_valid(player) else ""     # şu an eldeki (bayrak "remote" da olabilir)
		var order: Array = GameState.bag.duplicate()
		order.sort_custom(func(a, b): return _item_rank(a, held) < _item_rank(b, held))
		for id in order:
			if not _used.has(id) and ids.size() < 6 - opts_left:
				keys.append(Items.name_key(id))
				ids.append(id)
		for opt in ["honest", "insurance", "run", "surrender"]:
			if not _used.has(opt):
				keys.append("UI_CH11_T_" + opt.to_upper())
				ids.append(opt)
		var want: String = plan[mini(turn, plan.size() - 1)]
		var c := await hud.choose(keys, 9.0, maxi(0, ids.find(want)))
		if c < 0:
			await _say("SPK_NIHAT", "D11_N_T_SILENT")
			_add_persuade(-10.0)      # "Kötü bir cevap": susmak ikna olasılığını düşürür
			continue
		var pick: String = ids[c]
		_used[pick] = true
		match pick:
			"surrender":
				await _t("D11_T_SURRENDER")
				await _arrested()
				return
			"run":
				# Tolga gerçekten koşar: Nihat'tan uzağa birkaç adım, adım sesleri; yakalanırsa omzundan tutulur
				var away := player.global_position - nihat_npc.global_position
				away.y = 0.0
				away = away.normalized() if away.length() > 0.1 else -player.global_transform.basis.z
				# Arkasını dönüp koşar (kamera Nihat'a dönük geri geri kayıyordu); yakalanacaksa Nihat bir adımda önüne geçer
				# Telefon varsa önce flaş: Nihat bir an kamaşır, gözünü kapatır (kaçış bir eşyaya bağlanır, şans +10)
				if "phone" in GameState.bag and GameState.charge("phone") > 0:
					player.hand_gesture("show")
					player.camera_flash()
					Audio.sfx("camera", -6.0)
					nihat_npc.emote("facepalm")
					_persuade = minf(100.0, _persuade + 10.0)
					_show_persuade()
					await Handover.wait(self, 0.5)
				player.face(player.global_position + away * 6.0 + Vector3(0, 1.5, 0))
				var fast := GameState.autotest and not GameState.pace
				var dash := create_tween()
				dash.tween_property(player, "global_position", player.global_position + away * (4.0 if _persuade >= 50.0 else 1.6),
						0.05 if fast else 0.9)
				if _persuade < 50.0:
					var ahead := player.global_position + away * 2.6
					ahead.y = nihat_npc.global_position.y
					create_tween().tween_property(nihat_npc, "global_position", ahead, 0.05 if fast else 0.8)
				for k in 4:
					get_tree().create_timer(k * 0.2, false).timeout.connect(Audio.sfx.bind("footstep_grass_%d" % (k + 1), -8.0))
				await _t("D11_T_RUN")
				if _persuade < 50.0:
					player.shake(0.35)
				player.face(nihat_npc.global_position + Vector3(0, 1.5, 0))     # dönüp bakar (kaçarken arkasından bakan Nihat)
				if _persuade >= 50.0:
					await _say("SPK_NIHAT", "D11_N_RUN_OK")
					GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 1
					_outcome = "11.2"
				else:
					await _say("SPK_NIHAT", "D11_N_RUN_FAIL")
					await _arrested()
				return
			"honest":
				await _t("D11_T_HONEST")
				await _say("SPK_NIHAT", "D11_N_HONEST")
				_add_persuade(20.0)
			"insurance":
				await _t("D11_T_INSURANCE")
				await _say("SPK_NIHAT", "D11_N_INSURANCE")
				_add_persuade(10.0)
			_:
				var k := "D11_N_ITEM_" + pick.to_upper()
				# Eşya elde gösterilir; leblebi, termos, kolonya Nihat'ın eline geçer (hiçbiri görünmüyordu)
				if pick in ["chickpeas", "thermos", "cologne"]:
					await Handover.pass_to(self, player, nihat_npc, Handover.item_model(pick))
				else:
					player.show_prop(pick, 2.4)
					player.hand_gesture("show")
				await _say("SPK_NIHAT", k if tr(k) != k else "D11_N_ITEM_ANY")
				Handover.release(nihat_npc)
				_add_persuade(15.0 if pick == "chickpeas" else 5.0)
				if pick in ["chickpeas", "thermos", "cologne"]:
					GameState.spend(pick, {"chickpeas": "nihat_leb_11", "thermos": "nihat_tea_11", "cologne": "nihat_cologne_11"}[pick])
				Quests.menuden(hud, "nihat", pick)
		if _persuade >= 70.0:
			await _say("SPK_NIHAT", "D11_N_GIVE_UP")
			GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 1
			_outcome = "11.2"
			hud.set_chase("", 0.0)
			return
	await _say("SPK_NIHAT", "D11_N_TIME_UP")
	await _arrested()


func _arrested() -> void:
	hud.set_chase("", 0.0)
	# Kelepçe: iki metal tık, Tolga'nın elleri öne (sessizdi)
	Audio.sfx("kick_metal", -12.0, 1.9)
	get_tree().create_timer(0.35, false).timeout.connect(Audio.sfx.bind("kick_metal", -12.0, 2.1))
	# Nihat yanına gelip bileğine uzanır (kendi yerinden bağlıyordu)
	if is_instance_valid(nihat_npc) and nihat_npc.visible:
		await Stage.approach(nihat_npc, player.global_position, 1.0, 1.8)
		Stage.reach(nihat_npc, Stage.player_arm(player), 0.8)
	player.hand_gesture("show")
	# "Kelepçe yerine bileğinize bir form bağlar": form bilekte görünür
	var cuff := Handover.form_model()
	cuff.scale = Vector3.ONE * 0.5
	player.hold_model(cuff)
	cuff.position = Vector3(0.13, -0.1, -0.36)       # altyazının üstünde, elin yanında (altyazının altında kalıyordu)
	cuff.rotation = Vector3(0.9, 0.2, 0)
	await _say("SPK_NIHAT", "D11_N_CUFF")
	await _t("D11_T_CUFF")
	GameState.flags["tolga_arrested"] = true
	_outcome = "11.1"


func _add_persuade(v: float) -> void:
	_persuade = clampf(_persuade + v, 0.0, 100.0)
	_show_persuade()


func _item_rank(id: String, held: String) -> int:
	if id == held:
		return 0
	return 1 if id in ["chickpeas", "thermos", "cologne"] else 2


func _show_persuade() -> void:
	hud.set_chase(tr("UI_CH11_PERSUADE") % int(_persuade), _persuade / 100.0, false, false)    # ikna göstergesi: dolması iyi (%60 üstünde kızarıyordu), müzik değişmez


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	hud.set_chase("", 0.0)
	GameState.set_outcome(11, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=11 -> %s outcome=%s" % [_next_scene().get_file(), _outcome])
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file(_next_scene())
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene(_next_scene())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


## "Yarın Fatih'in huzuru" replikleri yalnız Bölüm 12'ye giden yolda doğru (dal bölümü kapandıysa ya da
## Direniş yolunda 12B'ye gidiliyorsa huzur yok).
func _to_sultan() -> bool:
	return not GameState.chapter_outcomes.get(10, "10O.1") in SKIP_12 and int(GameState.flags.get("direnc", 0)) < 1


## 11.1 → Bölüm 14 (Bekleme Salonu). Dal bölümü kapandıysa → 13. Yoksa → 12 (huzur).
func _next_scene() -> String:
	if _outcome == "11.1":
		return Siege.gate("res://scenes/chapter14.tscn", "arrest")
	if GameState.chapter_outcomes.get(10, "10O.1") in SKIP_12:
		return Siege.gate("res://scenes/chapter13.tscn", "elsewhere")
	if int(GameState.flags.get("direnc", 0)) >= 1:
		return "res://scenes/chapter12b.tscn"
	return "res://scenes/chapter12.tscn"


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW11_TITLE")
	c.nodes = [
		{"id": "night", "key": "FLOW11_NIGHT", "pos": Vector2(0.5, 0.13)},
		{"id": "11.4", "key": "FLOW_11_4", "pos": Vector2(0.86, 0.26), "outcome": true},
		{"id": "face", "key": "FLOW11_FACE", "pos": Vector2(0.4, 0.28)},
		{"id": "11.5", "key": "FLOW_11_5", "pos": Vector2(0.1, 0.42), "outcome": true},
		{"id": "11.6", "key": "FLOW_11_6", "pos": Vector2(0.1, 0.56), "outcome": true},
		{"id": "nihat", "key": "FLOW11_NIHAT", "pos": Vector2(0.45, 0.44)},
		{"id": "tolga", "key": "FLOW11_TOLGA", "pos": Vector2(0.32, 0.62)},
		{"id": "11.1", "key": "FLOW_11_1", "pos": Vector2(0.22, 0.8), "outcome": true},
		{"id": "11.2", "key": "FLOW_11_2", "pos": Vector2(0.5, 0.8), "outcome": true},
		{"id": "11.3", "key": "FLOW_11_3", "pos": Vector2(0.78, 0.62), "outcome": true},
	]
	c.edges = [["night", "face"], ["night", "11.4"], ["face", "11.5"], ["face", "11.6"], ["face", "nihat"],
		["nihat", "tolga"], ["nihat", "11.3"], ["nihat", "11.2"], ["tolga", "11.1"], ["tolga", "11.2"]]
	c.taken["night"] = true
	if _outcome != "11.4":
		c.taken["face"] = true
	if _outcome in ["11.1", "11.2", "11.3"]:
		c.taken["nihat"] = true
	if _outcome == "11.1" or (_outcome == "11.2" and not _used.is_empty()):
		c.taken["tolga"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Flowchart.iliski(tr("UI_CH11_STATS")) % [int(_loyalty()), int(GameState.flags.get("buro_baskisi", 0)), Flowchart.iliski_adi()],
		tr("UI_FLOW_LEGEND"),
		Siege.next_line("UI_FLOW11_NEXT_WAIT") if _outcome == "11.1" else (tr("UI_FLOW_NEXT_SIEGE") if _next_scene().ends_with("chapter17.tscn") else tr("UI_FLOW11_NEXT_13") if _next_scene().ends_with("chapter13.tscn") else (tr("UI_FLOW11_NEXT_12B") if _next_scene().ends_with("chapter12b.tscn") else tr("UI_FLOW11_NEXT"))),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	hud.set_prompt(tr("UI_PROMPT3_SCAN") if id == "tolga" and _tara_bekler
		else (tr("UI_PROMPT11_TOLGA") if id == "tolga" and phase == "seek" and not _busy else ""))


func _on_interact(id: String) -> void:
	if id == "tolga" and _tara_bekler:
		_tolga_tara()
	elif id == "tolga" and phase == "seek":
		_confront()


## Aranan kişi bulununca tarayıcı son kez çıkar: adı ve yılı ekranda yazar, sonra cebe girer. Konuşma bu sırada sürer
var _tara_bekler := false
var _taraniyor := false

func _tolga_tara() -> void:
	_tara_bekler = false
	_taraniyor = true
	hud.set_objective("")
	player.tarayici_ac(true)
	var ta := player.tarayici
	if ta:
		ta.tara_basla(tolga_npc)
		for i in 8:
			hud.set_prompt(tr("UI_SCANNING") + " " + "▮".repeat(i + 1) + "▯".repeat(7 - i))
			ta.tara_ilerle((i + 1) / 8.0)
			Audio.sfx("radio_beep", -20.0, 1.5 + i * 0.1)
			await get_tree().create_timer(0.2, false).timeout
		hud.set_prompt("")
		ta.tara_bitti(tr("SPK_TOLGA"), tr("UI_CH11_SCAN_ALT"), 4.0)
		await get_tree().create_timer(3.4, false).timeout
	_taraniyor = false


# ================================================================ yardımcılar

func _n(key: String) -> void:
	await hud.say("SPK_NIHAT", key)


func _t(key: String) -> void:
	await _say("SPK_TOLGA", key)      # karşımızdaki Tolga'nın ağzı oynar (Tolga'ya geçilince gizli: yalnız ses)


func _say(speaker: String, key: String) -> void:
	var who: Node3D = {"SPK_NIHAT": nihat_npc, "SPK_HIKMET": hikmet_npc, "SPK_TOLGA": tolga_npc}.get(speaker)
	if who and not who.visible:
		who = null
	if who:
		who.set("talking", true)
	await hud.say(speaker, key)
	if is_instance_valid(who):
		who.set("talking", false)


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var expected: String = {"": "11.2", "arrest": "11.1", "escape": "11.2", "persuade": "11.2", "help": "11.3",
		"helpwall": "11.3", "lost": "11.4", "fired": "11.4", "hikmet": "11.5", "niko": "11.6", "next": "11.2"}[GameState.autotest_variant]
	var ok := _outcome == expected
	match GameState.autotest_variant:
		"fired":
			ok = ok and GameState.flags.get("nihat_dismissed", false)
		"helpwall":
			ok = ok and GameState.flags.get("nihat_rulefree", false)
		"arrest":
			ok = ok and GameState.flags.get("tolga_arrested", false)
		"persuade":
			ok = ok and not _used.has("run")
	if GameState.chapter_outcomes.get(11, "") != _outcome:
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=11 variant=%s outcome=%s persuade=%d sadakat=%d baski=%d" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, int(_persuade), int(_loyalty()),
		int(GameState.flags.get("buro_baskisi", 0))])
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
	await get_tree().create_timer(1.0, false).timeout
	phase = "seek"
	hud.set_objective(tr("UI_OBJ11"))
	player.global_position = _tolga_at + Vector3(2.0, 0.05, 6.0)
	player.face(tolga_npc.global_position + Vector3(0, 1.4, 0))
	tolga_npc.look_target = player
	hud.bark("SPK_NIHAT", "D11_N_01", 30.0)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c11_01_yuzlesme.png")
	phase = "talk"
	hud.set_chase("", 0.0)
	hud.set_objective("")
	await _switch_to_tolga()
	_persuade = 55.0
	_show_persuade()
	hud.bark("SPK_NIHAT", "D11_N_HONEST", 30.0)
	hud.choose(["UI_CH11_T_HONEST", "UI_CH11_T_INSURANCE", "UI_CH11_T_RUN", "UI_CH11_T_SURRENDER"], 9.0, 0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c11_02_tolga.png")
	get_tree().quit()
