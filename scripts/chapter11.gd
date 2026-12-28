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
const Gece := preload("res://scripts/level/gece_takip.gd")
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
var _izler: Array = []      # Tolga'nın bıraktığı izler (gece_takip.gd): gösterge sırayla onlardan geçerek dolar
var _iz_no := 0
var _iz_bas := Vector3.ZERO
var _yakin_t := 0.0         # Tolga'nın dibinde taramadan geçen süre
var _hedef_dibi := false


func _process(_delta: float) -> void:
	if phase in ["seek", "kacis"] and is_instance_valid(tolga_npc) or phase == "ara":
		_tarayici_sur(_delta)
	elif player and player.tarayici and player.tarayici.isi and not _taraniyor:      # Tolga bulundu: tarayıcı cebe, konuşurken eli boş
		player.tarayici_ac(false)
	if is_instance_valid(_sapka):
		Gece.salla(_sapka, Time.get_ticks_msec() * 0.001, Vector2(player.velocity.x, player.velocity.z).length())


## Arama: gösterge ve tarayıcı. "kacis": Tolga koşarken gösterge düşer (11.5). "ara": iz kayboldu, hep boş gösterir (11.4)
func _tarayici_sur(_delta: float) -> void:
	var v := 0.0
	if phase == "seek":
		v = _iz_sur(_delta)
	elif phase == "kacis" and tolga_npc.visible:
		v = clampf(1.0 - player.global_position.distance_to(tolga_npc.global_position) / _seek_range, 0.0, 1.0)
	Player.Tarayici.gosterge(hud, v)      # yeşilden kırmızıya; kovalamaca müziği çalmaz
	var t := player.tarayici
	if t and not t.isi:
		player.tarayici_ac(true)
		t.izler = func() -> Array:
			if phase == "seek" and _iz_no < _izler.size():
				return [_izler[_iz_no][0]]
			return [tolga_npc] if is_instance_valid(tolga_npc) and tolga_npc.visible else []
		if phase != "kacis":
			t.tanit(hud)
	if t and phase == "seek" and is_instance_valid(tolga_npc):      # ilk G yönü göstersin: Tolga 48 m ötedeyken dalga 30 m'de bitiyordu
		t.menzil = maxf(30.0, player.global_position.distance_to(tolga_npc.global_position) * 1.1)
	player.set_scanner(v)


## Arama: gösterge kapıdan Tolga'ya giden izlerden geçerek dolar; ize varınca tarayıcı ne olduğunu yazar ve sıradakini gösterir.
## İzleri atlayıp doğruca gelen de bulur. Dönüş: göstergenin değeri
func _iz_sur(delta: float) -> float:
	var ben := player.global_position
	var son := tolga_npc.global_position
	var d_tolga := ben.distance_to(son)
	if _iz_no < _izler.size() and d_tolga < (_izler[-1][0] as Node3D).global_position.distance_to(son):
		_iz_no = _izler.size()
	if _iz_no < _izler.size():
		var iz: Array = _izler[_iz_no]
		var n: Node3D = iz[0]
		if Vector2(ben.x - n.global_position.x, ben.z - n.global_position.z).length() < 2.0 and ben.y < n.global_position.y + 2.5:
			_iz_no += 1
			_iz_bas = n.global_position
			_seek_t = 0.0
			Audio.sfx("radio_beep", -12.0, 1.35)
			if player.tarayici:
				player.tarayici._parla(n, 0.0)
				player.tarayici.tara_bitti(tr(iz[1]), tr(iz[2]), 3.2)
			if _seek_marked:
				_seek_marked = false
				hud.set_objective(tr("UI_OBJ11"))
	var hedef: Node3D = _izler[_iz_no][0] if _iz_no < _izler.size() else tolga_npc
	var parca := maxf(1.0, _iz_bas.distance_to(hedef.global_position))
	var v := (_iz_no + clampf(1.0 - ben.distance_to(hedef.global_position) / parca, 0.0, 1.0)) / (_izler.size() + 1.0)
	# 25 sn'de sıradaki ize varılmadıysa hedef işareti de çıkar
	_seek_t += delta
	if _seek_t > 25.0 and not _seek_marked and not _hedef_dibi:
		_seek_marked = true
		hud.set_objective(tr("UI_OBJ11"), hedef, 1.9 if hedef == tolga_npc else 0.4)
	# Dibinde: hedef taramaya döner (adını söyledikten sonra "aranan kişi bu mu?" diyordu). Taramadan 13 sn dikilirse Tolga onu fark eder
	var dip := _iz_no >= _izler.size() and d_tolga < 6.5
	if dip != _hedef_dibi and not _busy and not _taraniyor:
		_hedef_dibi = dip
		if dip:
			hud.set_objective(tr("UI_OBJ11_SCAN") if _tara_gerek() else tr("UI_OBJ11"), tolga_npc, 1.9)
		else:
			hud.set_objective(tr("UI_OBJ11"))
	_yakin_t = _yakin_t + delta if dip and d_tolga < 4.5 and not _anlat and not _taraniyor and not (player.powers and player.powers.cloaked) else 0.0
	if _yakin_t > 13.0 and not GameState.autotest:
		_confront()
	return v


## Yüzleşmeden önce tarayıcıyla doğrulanır mı: tanışıyorlarsa (10A.2, 10L.3) ya da görünmez yaklaşıp baskın veriyorsa hayır
func _tara_gerek() -> bool:
	return not GameState.autotest and not _taradi and not _ambush and not (player.powers and player.powers.cloaked) \
			and not str(GameState.chapter_outcomes.get(10, "")) in ["10L.3", "10A.2"] and not GameState.flags.get("buried", false)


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
	day.nokta_ac("mg:haggle_urban", false)      # gece pazarı kapalı
	if _tolga_at == KITCHEN_TOLGA:
		day.nokta_ac("mg:cauldron", false)      # yüzleşme ocağın başında: kazan işi açılıp konuşmanın altına giriyordu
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
		Props.is_kutusu(self, "tolga", Vector3(1.4, 2.0, 1.4), _tolga_at + Vector3(0, 1.0, 0), func() -> bool: return _form_bekler)      # form uzatmak iş, yüzleşmek söz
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
	Gece.pazar_kapat(day)
	if tolga_npc:
		var yer: Array = {KITCHEN_TOLGA: [Vector3(-1.5, 0, 2.6), Vector3(-5.3, 0, 0.6), Vector3(-8.3, 0, -2.7)],
			TOLGA_POS: [Vector3(0.7, 0, -5.8), Vector3(0.3, 0, -18.5), Vector3(-1.2, 0, -31.5)],
			CANNON_TOLGA: [Vector3(1.3, 0, -1.6), Vector3(2.4, 0, -7.0), Vector3(4.6, 0, -12.0)]}[_tolga_at]
		_izler = Gece.izler(self, yer, _tolga_at, str(GameState.chapter_outcomes.get(6, "")).begins_with("6b"))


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
	_merakli = [kisi[1], kisi[2]]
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
	# Bölüm 7'de görünürken uçtuysa ordugâh bu gece "fötr şapkalı cin"i konuşuyor: kapıdaki iki meraklı, oyuncu daha yanlarındayken
	# (kalabalıktan uzaklaştıktan sonra tek bir görünmez "Tanık" kendi sorusuna cevap veriyordu)
	var soylenti: Array = []
	if legend:
		soylenti = [["SPK_WITNESS", "D11_RUMOR_1"], ["SPK_WITNESS", "D11_RUMOR_2"], ["SPK_NIHAT", "D11_N_RUMOR"]]
	if not GameState.autotest:      # kapıya dönüktü: bakış ordugâha, izin başladığı yana çevrilir
		var ileri: Vector3 = (_izler[0][0] as Node3D).global_position if not _izler.is_empty() else Vector3(-4.0, 0.0, -4.0)
		Stage.oyuncu_don(player, ileri + Vector3(0, 0.9, 0), 0.0 if legend else 1.1)
		if legend:
			player.face(door.position + Vector3(-2.5, 1.4, 0.2))
	if not _found:
		await _bos_ara(soylenti + lines)
		await _lost()
	else:
		# Arama hemen başlar: ateşler, telsiz ve söylenti oyuncu yürürken konuşulur (35-50 sn donuktu). Görevi anlatan iki söz başta;
		# Tolga'ya varınca kalan sözler, o tarayıcıyla doğrulanırken biter
		# Bölüm 7'de form yırtıldıysa rapor hiç gitmedi: "Raporunuz işleme alındı" denmez
		var islendi: Array = [] if GameState.flags.get("ch7_wall", "") == "torn" else [["SPK_MUFIDE", "D11_M_FOUND"]]
		lines = soylenti + islendi + [["SPK_NIHAT", "D11_N_FOUND"]] + lines
		phase = "seek"
		_iz_bas = player.global_position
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


## Oyuncu yürürken sırayla söylenen sözler. Tolga'ya erken varan, sözler sürerken onu tarayıcıyla doğrular; yüzleşmeye basınca
## açık cümle biter, başlamamış yol sözleri düşer (30-40 sn hedefsiz bekliyordu; hud.kisiyle_konus'un kuralı)
var _anlat := false
var _mirilti := false

func _yolda_anlat(lines: Array, evre: String) -> void:
	_anlat = true
	for l: Array in lines:
		while _mirilti and phase == evre:      # Tolga'nın mırıltısı duyulurken bekler
			await get_tree().process_frame
		if phase != evre and not GameState.autotest:
			break
		if str(l[1]).begins_with("D11_RUMOR"):
			_fisilda(0 if str(l[1]).ends_with("1") else 1)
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
	hud.set_objective(tr("UI_OBJ11_ARA"), null, 1.4, secim)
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
	hud.set_objective(tr("UI_PROMPT11_TOLGA").trim_prefix("[E] "), tolga_npc, 1.9)
	hud.set_prompt("")
	var was_cloaked := player.powers != null and player.powers.cloaked
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)
	if GameState.autotest:
		while _anlat:
			await get_tree().process_frame
		player.global_position = _tolga_at + Vector3(0.4, 0.05, 2.2)
		player.face(tolga_npc.global_position + Vector3(0, 1.2, 0))
	tolga_npc.look_target = player
	tolga_npc.set_activity("")                 # denetçiyi görünce ayağa kalkar; yolda açılmış cümle bu sırada biter
	while _anlat:
		await get_tree().process_frame
	if _tolga_at == KITCHEN_TOLGA and day.kadri:      # Kadri iki adım ötede başını kaldırmadan doğruyordu
		day.kadri.set_activity("")
		day.kadri.look_target = tolga_npc
	if not GameState.autotest:
		player.face(tolga_npc.global_position + Vector3(0, 1.3, 0))
		await get_tree().create_timer(0.8, false).timeout      # doğrulur, sonra adı söylenir
	# Konuşma donuk dinlenmez (40 sn'ydi): ateşin başında gezilir
	var satir: Array = []
	var tunel: bool = GameState.chapter_outcomes.get(10, "") == "10L.3"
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
		# Lağımda (10L.3) Nihat toprağın altından Tolga'yı çıkardı: tanışmışlardı. Bunu bir kez söyler (D11_N_BURIED ile
		# D11_N_KNOWN_TUNNEL art arda aynı şeyi söylüyordu)
		satir.append(["SPK_NIHAT", "D11_N_KNOWN_TUNNEL" if tunel else "D11_N_BURIED"])
		satir.append(["SPK_TOLGA", "D11_T_BURIED"])
	elif int(GameState.flags.get("direnc", 0)) >= 1:
		satir.append(["SPK_NIHAT", "D11_N_BYZ"])
		satir.append(["SPK_TOLGA", "D11_T_BYZ" if GameState.flags.get("breach_taped", false) else "D11_T_BYZ_HELP"])
	# Arşivde (10A, kurucu formunu reddetti) tanıştılar: yeniden kendini tanıtması resmîyetten
	if GameState.chapter_outcomes.get(10, "") == "10A.2":
		satir.append(["SPK_NIHAT", "D11_N_KNOWN"])
	elif tunel and not GameState.flags.get("buried", false):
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
	await _formu_uzat()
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
		hud.set_objective(tr("UI_OBJ11_KOS"), tolga_npc, 1.9)
	h.emote("offer")                          # cebinden kendi kâğıdını çıkarır (eli boştu)
	await _say("SPK_HIKMET", "D11_H_07")
	await _tolga_gone()
	if GameState.autotest:
		player.face(_tolga_at + Vector3(0, 1.4, 0))
	await _n("D11_N_H_08")
	await _kart_bekle()
	phase = "talk"
	hud.set_chase("", 0.0)
	hud.set_objective("")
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
	Audio.sfx("tavuk_urk", 3.5, 1.07)        # fırlatılan tavuk çığlık atar (sessizdi)
	niko.emote("swing")
	# Yay çizip şapkaya konar ve orada kalır (oyuncunun o anki yerinin üstünde, boşlukta asılı kalıyordu)
	var h0 := hen.global_position
	hen.flapping = true
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		if is_instance_valid(hen):
			hen.global_position = h0.lerp(player.camera.global_transform * Vector3(0.03, 0.2, -0.4), u) + Vector3(0, sin(u * PI) * 0.5, 0),
		0.0, 1.0, 0.7 if not GameState.autotest else 0.05)
	await tw.finished
	_sapka = Gece.sapkada(player.camera, hen)
	Audio.sfx("kanat", -1.0, 1.07)
	player.shake(0.4)
	# Nihat tavukla uğraşırken Tolga kaçar
	_tolga_flee()
	if not GameState.autotest:      # şapkasında tavukla peşinden koşabilir (17 sn donuk dinleniyordu)
		phase = "kacis"
		player.frozen = false
		hud.set_objective(tr("UI_OBJ11_KOS"), tolga_npc, 1.9)
	await _n("D11_N_NK_02")
	await _tolga_gone()
	await _say("SPK_NIKO", "D11_NK_03")
	await _n("D11_N_NK_04")
	await _kart_bekle()
	phase = "talk"
	hud.set_chase("", 0.0)
	hud.set_objective("")
	player.frozen = true
	_outcome = "11.6"


## Tolga koşarak kaçar ve gözden kaybolur (Nihat bakınca yerinde kimse yoktur).
func _tolga_flee() -> void:
	if tolga_npc == null or not is_instance_valid(tolga_npc):
		return
	if GameState.autotest and not GameState.pace:
		tolga_npc.visible = false
		return
	# Bir çadırın yanından arkasına koşar, orada gözden kaybolur (18 m ötede, otağın dibinde göz önünde siliniyordu). Yanından
	# geçerken cebinden kartviziti düşer: yetişmeye çalışan onu bulur
	tolga_npc.look_target = null
	tolga_npc.talking = false
	for k in 9:
		get_tree().create_timer(k * 0.3, false).timeout.connect(Audio.sfx_at.bind("footstep_grass_%d" % (k % 4 + 1), tolga_npc, -6.0))
	var yol := Gece.kacis(day.cadirlar, tolga_npc.global_position, player.global_position, [CampDay.OTAG_POS])
	for i in yol.size():
		await Stage.walk_on_ground(tolga_npc, yol[i], CampDay.height, 5.4)
		if not is_instance_valid(tolga_npc) or phase == "done":
			return
		if i == 0:
			_kart_dus(tolga_npc.global_position)
	for k in 6:      # hâlâ görünüyorsa koşmayı sürdürür
		if not _goruyor(tolga_npc.global_position + Vector3(0, 1.0, 0)):
			break
		var ote := tolga_npc.global_position + ((tolga_npc.global_position - player.global_position) * Vector3(1, 0, 1)).normalized() * 6.0
		await Stage.walk_on_ground(tolga_npc, ote, CampDay.height, 5.4)
		if not is_instance_valid(tolga_npc) or phase == "done":
			return
	tolga_npc.visible = false
	if phase == "kacis" and is_instance_valid(_kart):
		hud.set_objective(tr("UI_OBJ11_KART"), _kart, 0.4)


func _goruyor(p: Vector3) -> bool:
	var cam := player.camera
	return cam.is_position_in_frustum(p) and cam.global_position.distance_to(p) < 45.0 and not Gece.ortulu(day.cadirlar, cam.global_position, p)


var _kart: Node3D
var _sapka: Node3D
var _merakli: Array = []

func _kart_dus(p: Vector3) -> void:
	_kart = Node3D.new()
	add_child(_kart)
	_kart.global_position = Vector3(p.x, CampDay.height(p.x, p.z), p.z)
	var k := Handover.card_model("sigorta")
	k.scale = Vector3.ONE * 1.35
	k.position = Vector3(0, 0.035, 0)
	k.rotation = Vector3(0.2, 0.5, 0.1)
	_kart.add_child(k)
	Props.interactable(_kart, "kart", Vector3(1.0, 0.6, 1.0), Vector3(0, 0.25, 0))


## Sözler bitince, karta doğru koşan oyuncu onu alabilsin (en çok 9 sn; uzaktaysa beklenmez)
func _kart_bekle() -> void:
	var t := 0.0
	while not GameState.autotest and is_instance_valid(_kart) and t < 9.0 and player.global_position.distance_to(_kart.global_position) < 16.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	if _kart_alindi and not GameState.autotest:
		await get_tree().create_timer(1.6, false).timeout


var _kart_alindi := false

func _kart_al() -> void:
	_kart_alindi = true
	_kart.queue_free()
	_kart = null
	hud.set_prompt("")
	hud.set_objective("")
	Audio.sfx("newspaper", -12.0, 1.5)
	player.duck(0.3, 0.7)
	player.show_prop("tolga_card", 3.0)


## Görevin eşyası oyuna girer: form Tolga'ya uzatılır, bakar, boş geri verir ("Form Z-1453'ü doldurtun" deniyor, form 3 sn görünüyordu)
var _form_bekler := false

func _formu_uzat() -> void:
	if GameState.autotest or tolga_npc == null:
		return
	_form_bekler = true
	hud.set_objective(tr("UI_OBJ11_FORM"), tolga_npc, 1.5)
	player.show_prop("form", 90.0)
	_on_focus(player.focus_id)
	var t := 0.0
	while _form_bekler and t < 14.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	_form_bekler = false
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	player.velocity = Vector3.ZERO
	if player.global_position.distance_to(tolga_npc.global_position) > 1.7:
		await Stage.walk_player(player, tolga_npc.global_position, 1.35, tolga_npc.global_position + Vector3(0, 1.4, 0), 4.0)
	player.face(tolga_npc.global_position + Vector3(0, 1.35, 0))
	var f := Handover.form_model()
	await Handover.pass_to(self, player, tolga_npc, f, true)
	await get_tree().create_timer(1.7, false).timeout
	if not is_instance_valid(f):
		f = Handover.form_model()
	await Handover.take_from(self, player, tolga_npc, f, "form", 4.0)


## Söylentiyi kapıdaki iki meraklı sırayla söyler: konuşanın işareti birinden öbürüne geçer
func _fisilda(i: int) -> void:
	for k in _merakli.size():
		var p: Person = _merakli[k]
		if not is_instance_valid(p):
			continue
		if k == i:
			p.set_meta("spk", "SPK_WITNESS")
			p.set_activity("sohbet_el")
		else:
			if p.has_meta("spk"):
				p.remove_meta("spk")
			p.set_activity("sohbet_dinle")


func _tolga_gone() -> void:
	var t := 0.0
	while is_instance_valid(tolga_npc) and tolga_npc.visible and t < 9.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()


## ⏱ Nihat'ın kararı.
func _nihat_decides() -> void:
	if GameState.autotest:
		player.show_prop("form", 3.0)        # "Elinde form": Z-1453 kadrajda (oyunda _formu_uzat'tan geri alınan form)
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
	add_child(nihat_npc)
	# Ateşin yanında durur, ateş ikisinin yanında kalır (oyuncunun yerine konunca alevlerin içinde beliriyordu)
	nihat_npc.global_position = _nihat_yeri(nihat_spot)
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
	nihat_npc.face_toward(player.global_position)
	if nihat_npc.rig:      # Z-1453 elinde kalır (elleri boştu, "(Formu indirir)" denince yoktan kâğıt çıkıyordu)
		nihat_npc.rig.hold_item(Handover.form_model(), false, false)
	hud.set_nihat_mode(false)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.update_bag(GameState.bag)
	await hud.card([[tr("UI_CH11_SWITCH"), 26, Color("f2e6c9")]], 1.0)
	hud.clear_card()
	await hud.fade_to(0.0, 0.5)


func _tolga_released() -> void:
	await _say("SPK_NIHAT", "D11_N_RELEASE" if _to_sultan() else "D11_N_RELEASE_ALT")
	_nihat_gider()
	await _t("D11_T_RELEASE")
	await _uzaklassin()
	GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 1
	_outcome = "11.2"


## Bırakan Nihat formu cebine koyup saha kapısına yürür; Tolga serbesttir (karar verilince ikisi de kıpırdamadan kararıyordu)
func _nihat_gider() -> void:
	if not is_instance_valid(nihat_npc):
		return
	Handover.release(nihat_npc)
	if Stage.fast():
		return
	nihat_npc.look_target = null
	player.frozen = false
	Stage.walk_on_ground(nihat_npc, door.global_position + Vector3(0, 0, -1.2), CampDay.height, 1.5)


func _uzaklassin() -> void:
	var t := 0.0
	while not Stage.fast() and t < 5.0 and nihat_npc.global_position.distance_to(player.global_position) < 11.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()


## Yüzleşmede Nihat'ın yeri: Tolga'dan 1,9 m, ateşe en az 1,3 m, boş zeminde; oyuncunun bıraktığı yere en yakını
func _nihat_yeri(eski: Vector3) -> Vector3:
	var ates := _ates()
	var yonu := ((ates - _tolga_at) * Vector3(1, 0, 1)).normalized() if ates != Vector3.INF else Vector3.FORWARD
	var en := INF
	var sec := Vector3(eski.x, CampDay.height(eski.x, eski.z), eski.z)
	for k in range(-11, 12):
		if absi(k) < 4:      # ateş arada kalmasın: en az 60° yanda
			continue
		var p := _tolga_at + yonu.rotated(Vector3.UP, k * PI / 12.0) * 1.9
		p.y = CampDay.height(p.x, p.z)
		var puan := p.distance_to(eski)
		if _kisi_var(p, 1.5):      # ateşte ellerini ısıtan yeniçerinin tam önüne konuyordu; boş yer varsa orası
			puan += 6.0
		if ates != Vector3.INF and Vector2(p.x - ates.x, p.z - ates.z).length() < 1.3 or puan >= en or not _bos_mu(nihat_npc, p):
			continue
		en = puan
		sec = p
	return sec


func _bos_mu(kim: Node3D, p: Vector3) -> bool:
	if not Stage._acik_mi(kim, p):
		return false
	for l in day.lights:      # meşale ve ateş dibi
		if is_instance_valid(l) and l is Node3D and Vector2(l.global_position.x - p.x, l.global_position.z - p.z).length() < 0.9:
			return false
	for q: Variant in [day.kadri, day.urban, hikmet_npc]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
		if is_instance_valid(q) and q.visible and q.global_position.distance_to(p) < 0.9:
			return false
	return true


## Bu noktanın `r` yakınında biri duruyor mu (sahnedeki kişiler ve donmuş kalabalık)
func _kisi_var(p: Vector3, r: float) -> bool:
	for q in get_tree().get_nodes_in_group("persons"):
		if q is Node3D and q != nihat_npc and q != tolga_npc and (q as Node3D).is_visible_in_tree() \
				and Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length() < r:
			return true
	for n in get_tree().get_nodes_in_group("crowd_block"):
		var hucre = n.get("_hucre")
		if not hucre is Dictionary or not (n as Node3D).is_visible_in_tree():
			continue
		var y := (n as Node3D).to_local(p)
		for x in range(floori((y.x - r) / 16.0), floori((y.x + r) / 16.0) + 1):
			for z in range(floori((y.z - r) / 16.0), floori((y.z + r) / 16.0) + 1):
				for q: Vector3 in (hucre as Dictionary).get(Vector2i(x, z), PackedVector3Array()):
					if Vector2(q.x - y.x, q.z - y.z).length() < r:
						return true
	return false


func _ates() -> Vector3:
	return {KITCHEN_TOLGA: KITCHEN_TOLGA + KITCHEN_FIRE, TOLGA_POS: FIRE_POS, CANNON_TOLGA: CANNON_TOLGA + Vector3(-2.0, 0.0, 1.4)}.get(_tolga_at, Vector3.INF)


func _tolga_helped() -> void:
	# Surların içine giden (12B) Tolga'nın yanında Nihat yok: "yanınızdayım" demez
	# Nihat formu konuşurken uzatır, Tolga alır (yardım dalında hiçbir şey el değiştirmiyordu)
	await hud.ile(func() -> void: await _say("SPK_NIHAT", "D11_N_HELP_1" if _to_sultan() else ("D11_N_HELP_1_WALLS" if int(GameState.flags.get("direnc", 0)) >= 1 else "D11_N_HELP_1_ALT")),
		func() -> void: await Handover.take_from(self, player, nihat_npc, Handover.form_model(), "form", 2.2), 3.0)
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
		get_tree().process_frame.connect(_gosterge_acik, CONNECT_ONE_SHOT)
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
				# Oyuncu gerçekten koşar (_kos): ateşin yanından karanlığa. Yakalanacaksa Nihat iki saniye sonra önündedir
				# Telefon varsa önce flaş: Nihat bir an kamaşır, gözünü kapatır (kaçış bir eşyaya bağlanır, şans +10)
				if "phone" in GameState.bag and GameState.charge("phone") > 0:
					player.hand_gesture("show")
					player.camera_flash()
					Audio.sfx("camera", -6.0)
					nihat_npc.emote("facepalm")
					_persuade = minf(100.0, _persuade + 10.0)
					_show_persuade()
					await Handover.wait(self, 0.5)
				await _kos(_persuade >= 50.0)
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
				_formu_indir()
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
					Handover.release(nihat_npc)      # bir el iki şey tutmaz: form iner, eşya bırakılınca geri çıkar
					await Handover.pass_to(self, player, nihat_npc, Handover.item_model(pick))
				else:
					player.show_prop(pick, 2.4)
					player.hand_gesture("show")
				await _say("SPK_NIHAT", k if tr(k) != k else "D11_N_ITEM_ANY")
				if pick in ["chickpeas", "thermos", "cologne"]:
					Handover.release(nihat_npc)
					if nihat_npc.rig:
						nihat_npc.rig.hold_item(Handover.form_model(), false, false)
				_add_persuade(15.0 if pick == "chickpeas" else 5.0)
				if pick in ["chickpeas", "thermos", "cologne"]:
					GameState.spend(pick, {"chickpeas": "nihat_leb_11", "thermos": "nihat_tea_11", "cologne": "nihat_cologne_11"}[pick])
				Quests.menuden(hud, "nihat", pick)
		if _persuade >= 70.0:
			await _say("SPK_NIHAT", "D11_N_GIVE_UP")
			hud.set_chase("", 0.0)
			_nihat_gider()
			await _uzaklassin()
			GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 1
			_outcome = "11.2"
			hud.set_chase("", 0.0)
			return
	await _say("SPK_NIHAT", "D11_N_TIME_UP")
	await _arrested()


func _arrested() -> void:
	hud.set_chase("", 0.0)
	# Bilek formla bağlanır: kâğıt hışırtısı ve düğüm ("kelepçe yerine" denirken iki metal kelepçe sesi çalıyordu)
	Audio.sfx("ip_sur", -3.0, 1.09)
	get_tree().create_timer(0.7, false).timeout.connect(Audio.sfx.bind("cloth", -8.0, 0.8))
	if _tolga_at == KITCHEN_TOLGA and day.kadri:
		day.kadri.look_target = player
	if is_instance_valid(nihat_npc):
		Handover.release(nihat_npc)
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
	await _kapiya_goturur()
	GameState.flags["tolga_arrested"] = true
	_outcome = "11.1"


## Tutuklanan Tolga son sözünü saha kapısına yürürken söyler, ışıkta kararır ("Bekleme Salonu" deniyor, kapıya adım atılmıyordu)
func _kapiya_goturur() -> void:
	if Stage.fast() or not is_instance_valid(nihat_npc):
		await _t("D11_T_CUFF")
		return
	await hud.fade_to(1.0, 0.35)
	var k := door.global_position
	player.global_position = Vector3(k.x + 0.35, CampDay.height(k.x + 0.35, k.z - 7.4) + 0.05, k.z - 7.4)
	nihat_npc.look_target = null
	nihat_npc.global_position = Vector3(k.x - 0.8, CampDay.height(k.x - 0.8, k.z - 6.6), k.z - 6.6)
	player.face(k + Vector3(0, 1.3, 0))
	hud.fade_to(0.0, 0.4)
	Stage.walk_on_ground(nihat_npc, k + Vector3(-0.62, 0, -1.2), CampDay.height, 1.35)
	player.move_mode = "script"
	player.frozen = false
	player.script_velocity = Vector3(0, 0, 1.35)
	get_tree().create_timer(4.2, false).timeout.connect(func() -> void:
		if is_instance_valid(player):
			player.script_velocity = Vector3.ZERO)
	await _t("D11_T_CUFF")
	Audio.sfx("door_metal", -8.0)
	player.script_velocity = Vector3.ZERO
	player.move_mode = "walk"
	player.frozen = true


## Kaçış: oyuncu üç dört saniye gerçekten koşar (düz çizgide, tezgâhın içinden kaydırılıyordu). İkna 50'nin altındaysa Nihat
## göz kırpınca önündedir ("Denetçiler koşmaz, zaten oradadır"); üstündeyse arkasından bakar, oyuncu geri dönmez
func _kos(kurtulur: bool) -> void:
	var bas := player.global_position
	var yer := _kos_yeri()
	if Stage.fast():
		player.global_position = Vector3(yer.x, bas.y, yer.z)
		await _t("D11_T_RUN")
		return
	var soz := [false]
	var soyle := func() -> void:
		await _t("D11_T_RUN")
		soz[0] = true
	soyle.call()
	Handover.release(nihat_npc)
	hud.set_objective(tr("UI_OBJ11_KAC"), yer + Vector3(0, 0.2, 0), 1.0)
	await Stage.oyuncu_don(player, yer + Vector3(0, 1.4, 0), 0.35)
	player.frozen = false
	var t := 0.0
	while t < (7.0 if kurtulur else 1.9):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if kurtulur and t > 2.5 and player.global_position.distance_to(nihat_npc.global_position) > 10.0:
			break
	hud.set_objective("")
	while not soz[0]:
		await get_tree().process_frame
	if kurtulur:
		return
	# Göz kırpma: karanlık açılınca Nihat bir adım önündedir, açık zeminde
	player.frozen = true
	player.velocity = Vector3.ZERO
	await hud.fade_to(1.0, 0.09)
	var on := (-player.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
	var p := player.global_position + on * 1.25
	for k in [0, 1, -1, 2, -2, 3, -3, 4]:
		var q := player.global_position + on.rotated(Vector3.UP, k * PI / 5.0) * 1.25
		if _bos_mu(nihat_npc, q):
			p = q
			break
	nihat_npc.global_position = Vector3(p.x, CampDay.height(p.x, p.z), p.z)
	nihat_npc.face_toward(player.global_position)
	nihat_npc.look_target = player
	player.face(nihat_npc.global_position + Vector3(0, 1.5, 0))
	player.shake(0.35)
	await hud.fade_to(0.0, 0.12)


## Kaçılacak yer: ateşin öbür yanı, 13 m ötede, Nihat'tan uzak ve yolu açık olan yön
func _kos_yeri() -> Vector3:
	var bas := player.global_position
	var nihat := nihat_npc.global_position
	var ters := ((bas - nihat) * Vector3(1, 0, 1)).normalized()
	var en := -INF
	var sec := bas + ters * 6.0
	var sk := PhysicsShapeQueryParameters3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.42
	kap.height = 1.2
	sk.shape = kap
	sk.collision_mask = 1
	sk.exclude = [player.get_rid()]
	var uzay := get_world_3d().direct_space_state
	for k in 24:
		var d := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 24.0)
		if d.dot(ters) < -0.3:      # Nihat'ın üstüne koşmaz
			continue
		# Gövde eninde yol: ince ışın kazanla direğin arasından geçiyor, oyuncu çuvallara takılıp Nihat'ın dibinde kalıyordu
		var uz := 0.8
		while uz < 13.0:
			var p := bas + d * uz
			sk.transform = Transform3D(Basis(), Vector3(p.x, CampDay.height(p.x, p.z) + 0.95, p.z))
			if not uzay.intersect_shape(sk, 1).is_empty() or _kisi_var(p, 0.7):
				break
			uz += 0.5
		var ates := _ates()
		if ates != Vector3.INF and Vector2(ates.x, ates.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(ates.x, ates.z), Vector2(bas.x, bas.z), Vector2(bas.x, bas.z) + Vector2(d.x, d.z) * 13.0)) < 0.9:
			continue
		var puan := uz + 2.5 * d.dot(ters)
		if puan > en:
			en = puan
			sec = bas + d * minf(uz - 0.8, 12.0)
	return sec


## "(Formu indirir)": elindeki kâğıt iner; uzatma jesti oynamaz
func _formu_indir() -> void:
	var rg := nihat_npc.rig if is_instance_valid(nihat_npc) else null
	if rg == null or rg._held == null or Stage.fast():
		return
	nihat_npc._busy = true
	var tw := nihat_npc.create_tween().set_parallel(true)
	tw.tween_property(rg.arm_r, "rotation", Vector3(-0.15, 0, -0.18), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(rg.elbow_r, "rotation:x", -0.35, 0.7).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
		if is_instance_valid(nihat_npc):
			nihat_npc._busy = false)


func _add_persuade(v: float) -> void:
	_persuade = clampf(_persuade + v, 0.0, 100.0)
	_show_persuade()


func _item_rank(id: String, held: String) -> int:
	if id == held:
		return 0
	return 1 if id in ["chickpeas", "thermos", "cologne"] else 2


func _show_persuade() -> void:
	_esik_ciz()
	hud.set_chase(tr("UI_CH11_PERSUADE") % int(_persuade), _persuade / 100.0, false, false)    # ikna göstergesi: dolması iyi (%60 üstünde kızarıyordu), müzik değişmez


## Eşikler göstergede: 50'de kaçış, 70'te bırakma. Sonuç şans değil, oyuncu neye ulaşması gerektiğini görsün
var _esikler: Array = []

func _esik_ciz() -> void:
	if not _esikler.is_empty():
		return
	var iz := hud._chase_track
	iz.custom_minimum_size.y = 38.0
	for e: Array in [[0.5, "UI_CH11_ESIK_KAC"], [0.7, "UI_CH11_ESIK_BIRAK"]]:
		var x := 6.0 + 348.0 * float(e[0])
		var c := ColorRect.new()
		c.color = Color("f2e6c9")
		c.position = Vector2(x - 1.0, 2.0)
		c.size = Vector2(2.0, 16.0)
		iz.add_child(c)
		var l: Label = hud._label(tr(e[1]), 14, Color("f2e6c9"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(90.0, 18.0)
		l.position = Vector2(x - 45.0, 18.0)
		hud._outline(l, 5)
		iz.add_child(l)
		_esikler.append_array([c, l])


## Gösterge seçim yapılırken de açık kalır (tam karar anında gizleniyordu)
func _gosterge_acik() -> void:
	if hud._choice_box.visible:
		hud._chase_box.visible = true
		hud._place_choices.call_deferred()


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
	var s := ""
	if id == "tolga" and _form_bekler:
		s = tr("UI_PROMPT11_FORM")
	elif id == "tolga" and phase == "seek" and not _busy and not _taraniyor:
		s = tr("UI_PROMPT3_SCAN") if _tara_gerek() else tr("UI_PROMPT11_TOLGA")
	elif id == "kart" and is_instance_valid(_kart):
		s = tr("UI_PROMPT11_KART")
	hud.set_prompt(s)


func _on_interact(id: String) -> void:
	if id == "kart" and is_instance_valid(_kart):
		_kart_al()
	elif id == "tolga" and _form_bekler:
		_form_bekler = false
	elif id == "tolga" and phase == "seek" and not _busy and not _taraniyor:
		if _tara_gerek():
			await _tolga_tara()
		_confront()


## Aranan kişi önce tarayıcıyla doğrulanır: adı ve yılı ekranda yazar; sonra Tolga döner, "Bay Tolga" o an söylenir
var _taradi := false
var _taraniyor := false

func _tolga_tara() -> void:
	_taradi = true
	_taraniyor = true
	hud.set_objective("")
	hud.set_prompt("")
	player.tarayici_ac(true)
	var ta := player.tarayici
	if ta:
		ta.tara_basla(tolga_npc)
		for i in 8:
			hud.set_red_progress((i + 1) / 8.0, tr("UI_SCANNING"))
			ta.tara_ilerle((i + 1) / 8.0)
			Audio.sfx("radio_beep", -20.0, 1.5 + i * 0.1)
			await get_tree().create_timer(0.2, false).timeout
		hud.set_red_progress(0.0)
		ta.tara_bitti(tr("SPK_TOLGA"), tr("UI_CH11_SCAN_ALT"), 4.0)
		await get_tree().create_timer(2.2, false).timeout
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
