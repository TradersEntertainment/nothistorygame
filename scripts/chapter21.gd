extends Node3D
## Bölüm 21 — Lağım (Tolga · 16 Mayıs 1453, Mesoteichion ve toprağın altı). docs/SIEGE.md §3.
##
## Zağanos Paşa'nın Novo Brdo'lu madencileri surların altına lağım kazar; mühendis Johannes Grant karşı lağımla
## bulur (ilki 16 Mayıs gecesi; kaynaklar yere konan su kaplarının kazı titreşimiyle dalgalandığını anlatır).
## Oynanış 1: Peribolosta dört su kabı. Tolga'nın telefonundaki deprem uygulaması (şarjı powerbank'ten) sıcak-soğuk
##   gösterir; kabı toprağa koy (E), en çok dalgalanan kabın altı lağımdır. Tespit karesi: Grant'in su kapları.
## Oynanış 2: Karşı lağım: mum ışığında dar tünel. Kazı yüzünü dinle; duvar açılır, karşıda bir madenci.
##   Madencinin (Mirko) arkasından bir yeniçeri seslenir; süreli seçim: sus işareti (leblebi) ya da kaç ve Grant'e bağır.
##   Susarsa madenci kendi tarafına "kaya çıktı" diye yalan söyler, çekilir. Kaçarsa arbede: yeniçeri koşar, Grant ateş
##   kabı atar. İki yolda da Grant'in adamları tüneli ateşle kapatır.
## Oynanış 3: 23 Mayıs. Grant'in adamları bir Osmanlı lağımında lağımcıbaşı Kasım'ı esir aldı (kaynaklar: esirler
##   işkence altında öbür lağımların yerini söyledi). Türkçe bilen Tolga tercümandır: Grant'in sözlerini aynen ya da
##   yumuşatarak çevirir. Güven kurulursa Kasım adamlarının çıkarılması sözüyle konuşur; kurulamazsa Grant onu içeri
##   götürür, kapı kapanır (ekranda gösterilmez), sabah yerler bellidir.
##   21.1 Lağımı Tolga'nın kabı buldu · 21.2 Kaplar tükendi, Grant kendisi buldu
## Kaplar bitince çantada termos varsa kapağı beşinci kap olur (bir bardak dökülür): 21.1'e, oradan Uzun Bekleyiş'e
## (gedik + lağım + kule Tolga'nın eliyle) bir yol daha.
##   10L'de toprağın altında karşı lağımı dinleyen Tolga'nın (ch10l_heard) kulağı bir kap daha sayılır.
## Kaza rotası (30O.2, Dallanma v3 §3): Osmanlı tarafında Blakherna'da surdan atılan kâtibi Rumlar yakalamıştır; Grant
## onu esir tercüman olarak kullanır (kart, Grant, Nihat, Kasım ona göre); sonunda Büro geri alır (Osmanlı: 22o).
##   --autotest[=grant|fight|thermos|ear|captive]   (varsayılan: 21.1, sus, konuşur · fight: kaç, sert çeviri, kapı kapanır)

const MINE := Vector3(-9.0, 0.0, 7.0)
## Sur seti (docs/SUR_SOZLESME.md "Bölüm bağdaştırıcısı"): true → eski LandWalls seti; `--eskisur` ya da `--eskisur=21` de
## eskiyi seçer. Yeni sette (Mesoteikhion kesimi) peribolos sayıları aynı çerçevededir (gedik x 0, dış surun iç yüzü z 14);
## değişenler aşağıdaki *_YENI yerleri: eski yerler gediğin sağındaki iç kulenin (x −2,8…12,2; z ≤ 8) içine düşüyordu.
const ESKI_SUR := false
const GRANT_YENI := Vector3(-4.0, 0.0, 3.4)
const GRANT_KAP_Z_YENI := 2.6               # Grant'in boş kapları (eski z 1,8: yeni sette iç surun dibi eteği)
const OYUNCU_YENI := Vector3(-4.0, 0.05, 6.3)
## Otomatik testin kap yerleri (eski: (2;4) ve sağda dört kap; yeni sette iç kule): uzaklık sınıfı aynı (hepsi "soğuk")
const KAP_TEST_YENI := Vector3(-17.0, 0.0, 8.5)
## Yeni sette depo yığınlarının kaydırması (SurSetSahne.depo_kaydir): en yakın yığın lağıma ≥ 4,6 m (önce 1,3 m)
const DEPO_KAYDIR_21 := Vector3(-7.0, 0.0, 0.0)
const KAPLAR_TEST_YENI := [Vector3(14, 0, 4), Vector3(16, 0, 3), Vector3(15, 0, 9.5), Vector3(18, 0, 6)]
var sur: SurSet
## Kaza rotası: Blakherna'da yakalanan Osmanlı kâtibi, Grant'in esir tercümanı (Siege.captive)
var _door_guards: Array = []      # kapıdaki iki asker: Kasım'ı onlar götürür
var _captive := false
const Lagim := preload("res://scripts/level/lagim_model.gd")      # ASCI 44: kazılmış tünel (10L ile aynı kit)
const BOWLS := 4
const FOUND_R := 2.6
const TUN := Vector3(60.0, -30.0, 0.0)
const TUN_LEN := 16.0
const CAP := Vector3(60.0, -30.0, 40.0)      # 23 Mayıs: Grant'in karşı lağımının başındaki oda

var walls: LandWalls
var player: Player
var hud: Hud
var grant: Person
var miner: Person
var phase := "intro"
var _outcome := ""
var bowls_left := BOWLS
var bowls: Array = []           # {node, ripple, strength}
var found := false
var _thermos_used := false     # kaplar bitince termosun kapağı beşinci kap oldu
var _ear := false              # 10L'de dinlemeyi öğrenen kulak: bir kap daha
var found_by_bowl := false
var _photo := ""
var cam: TespitCam
var _meter: Control
var _heat := 0.0
var _face: Node3D
var _tunnel_lights: Array = []
var _t := 0.0
var _candle: Node3D
var _candle_flame: MeshInstance3D
var _candle_light: OmniLight3D
var _taps_on := false
var _tunnel_way := ""            # "hush" | "leb" | "fight"
var _talk := ""                  # "talk" (güvenle konuştu) | "iron" (içeri götürüldü)
var _trust := 0
var jan: Person                  # madencinin arkasındaki yeniçeri
var _jan_lamp: OmniLight3D
var kasim: Person
var _ropes: Array[Node3D] = []
var _tap_t := 1.5


func _ready() -> void:
	GameState.snapshot(21)
	if GameState.autotest and GameState.autotest_variant == "captive":
		GameState.chapter_outcomes[30] = "30O.2"
		GameState.flags["siege_side"] = "B"
		GameState.flags["siege_detour"] = {"ch": 21, "from": "O", "after": 30}
	if GameState.autotest and GameState.autotest_variant == "ear":
		GameState.flags["ch10l_heard"] = true        # 10L: toprağın altında karşı lağım duyuldu
	if GameState.autotest and GameState.autotest_variant == "thermos" and not GameState.has_item("thermos"):
		GameState.bag.erase("cube")            # varsayılan çanta dolu (beş göz): küpün yerine termos
		GameState.gain("thermos", "test")
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(false)
	hud.set_signal(0)
	sur = SurSet.sec("21", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		# depo yığınları lağımdan uzağa (7 m sola): lağım deponun dibindeydi (kalas yığınına 2,4 m, küçük fıçılara 1,3 m),
		# kap konan yer kalabalıktı. Lağımın yeri ve kapların sıcak/soğuk dağılımı aynı; 21 depoyu kullanmaz (yük yok).
		ss.depo_kaydir = DEPO_KAYDIR_21
		walls = ss
	add_child(walls)
	walls.set_repair(LandWalls.STAGES)       # yeni sette: gedik onarımının 4. aşaması (barikat tam)
	_build()
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	grant = Person.new({"coat": Color("5a5a62"), "pants": Color("3a3a40"), "hat": "none", "beard": true, "hair": Color("8a5a2a"),
		"apron": Color("3a3028"), "skin": Color("e8b894")})
	grant.set_meta("spk", "SPK_GRANT")
	grant.position = Vector3(-4.0, 0, 3.0) if sur.eski_mi else GRANT_YENI
	add_child(grant)
	grant.look_target = player
	# Grant'in kendi kapları (sırada bekleyen, boş)
	var kz: float = 1.8 if sur.eski_mi else GRANT_KAP_Z_YENI
	if Mutfak.acik():
		_grant_yeri(Vector3(-4.45, 0, kz))
	for i in (0 if Mutfak.acik() else 4):
		Props.cyl(self, 0.22, 0.12, Vector3(-5.2 + i * 0.5, 0.06, kz), Color("9a6a40"), Vector3.ZERO, 10, 0.27)
	# Telefon deprem ölçeri (sağ alt): titreşim çizgisi ve sıcaklık çubuğu
	_meter = Control.new()
	_meter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.visible = false
	_meter.draw.connect(_draw_meter)
	hud.add_child(_meter)
	# Setin gedik ve depo yığını kutuları bu bölümde kullanılmaz: önlerinde E'ye basınca kap konmuyor, uyarı da çıkmıyordu
	for b in walls.find_children("Interact_*", "StaticBody3D", true, false):
		if str(b.get_meta("interact_id", "")) in ["breach", "pile_barrel", "pile_earth", "pile_plank"]:
			(b as StaticBody3D).collision_layer = 0
	_build_tunnel()
	# Garnizon: surlarda nöbetçiler; peribolosun uçlarında ateş başında yedekler (lağım dinlenen yerden uzak)
	Garrison.land_walls(self, [], [Vector2(-32.0, 32.0)], [], 21, 47.0, true, false, false, null if sur.eski_mi else sur)
	Garrison.sakin_yap(self)      # bugün hücum yok
	for spec in [[Vector3(-23.0, 0, 9.0), 5], [Vector3(22.0, 0, 8.0), 4]]:
		walls.lights.append(Garrison.fire_ring(self, spec[0], spec[1], 2100 + int(spec[0].x)))
	if GameState.autotest and not sur.eski_mi:
		# yerleşim denetimi: bölümün peribolos noktaları SurOyun.engeller()'in (kule + etek, merdiven, sur gövdesi…) dışında mı
		var noktalar := {"lagim": MINE, "grant": grant.position, "oyuncu": OYUNCU_YENI, "ates0": Vector3(-23.0, 0, 9.0),
			"ates1": Vector3(22.0, 0, 8.0), "kap_test": KAP_TEST_YENI, "depo": sur.depo() + DEPO_KAYDIR_21}
		for i in KAPLAR_TEST_YENI.size():
			noktalar["kap_test%d" % i] = KAPLAR_TEST_YENI[i]
		var kotu := 0
		for ad: String in noktalar:
			if sur.engelde(noktalar[ad]):
				kotu += 1
				print("TASIMA21ENGEL %s %s" % [ad, noktalar[ad]])
		print("TASIMA21ENGEL OZET nokta=%d engelde=%d" % [noktalar.size(), kotu])


## Grant'in iş yeri: çuval bezinin üstünde sıra bekleyen çanaklar, su testisi ve kovası; iki yanda, sur dibinde lağıma inecek
## destek kütükleri, topraktan boşalmış küfeler, kürek ve kazma. Hepsi çarpışmasız, yolun dışında.
func _grant_yeri(o: Vector3) -> void:
	var y := Node3D.new()
	y.name = "GrantYeri"
	y.position = o
	add_child(y)
	var by := Mutfak.Boya.new()
	for i in 4:
		Mutfak.kase(by, Vector3(-0.75 + i * 0.5, 0.012, 0.04 * (i % 2)), i * 1.7, 2.7, false, i)
	by.kur(y, "Canaklar")
	Mutfak.esya(y, "esya/el/esya_testi", Vector3(-1.32, 0, 0.1), Vector3(0.3, 0.44, 0.3), 30.0)
	Mutfak.kova(y, Vector3(-1.72, 0, -0.12), 0.17, 0.3, Color("2c3a40"))
	var od: Array = []
	for i in 7:
		var s := 0 if i < 4 else (1 if i < 6 else 2)
		var j: int = i - [0, 4, 6][s]
		var z := 0.28 - j * 0.19 - s * 0.095
		# kapların solundaki düz yerde (sağda kulenin dibindeki toprak yamacın içine giriyordu)
		od.append([Vector3(-6.35 + 0.06 * (i % 3), 0.085 + s * 0.16, z), Vector3(-4.2 + 0.08 * (i % 2), 0.085 + s * 0.16, z + 0.02), 0.085])
	Mutfak.direkler(y, od, Color("7a5836"), 211)
	Mutfak.toprak_kufe(y, Vector3(-2.75, 0, 0.55), Vector3(0.56, 0.48, 0.56), 20.0)
	Mutfak.toprak_kufe(y, Vector3(-2.35, 0, -0.1), Vector3(0.52, 0.46, 0.52), 75.0, Color("5a4630"), 8)
	Moloz.topak(y, Vector3(-3.1, 0, -0.05), 0.55, Color("56442f"), 5)
	# Gece çalışılan yerin ışığı: kapların başında dikili meşale (Grant ve ardındaki sur kapkara duruyordu)
	walls.lights.append(Night.torch(y, Vector3(1.72, 0, 0.42), 2.0))


## Karşı lağım: dar, destekli, mumlu bir tünel ve sonunda kazı yüzü.
func _build_tunnel() -> void:
	var t := TUN
	Props.solid(self, Vector3(2.6, 0.2, TUN_LEN + 6.0), t + Vector3(0, -0.1, -TUN_LEN * 0.5), Color("4a3828"))
	Props.solid(self, Vector3(2.6, 0.2, TUN_LEN + 6.0), t + Vector3(0, 2.3, -TUN_LEN * 0.5), Color("2a1e14"))
	for sx: float in [-1.2, 1.2]:
		Props.set_pattern(Props.solid(self, Vector3(0.2, 2.4, TUN_LEN + 6.0), t + Vector3(sx, 1.1, -TUN_LEN * 0.5), Color.WHITE), Color("5a4430"), "plaster")
	Props.solid(self, Vector3(2.6, 2.4, 0.3), t + Vector3(0, 1.1, 2.8), Color("3a2a1e"))
	var kaz := Lagim.acik()
	if kaz:
		_kazilmis(t)
	var z := 0.0 if not kaz else -TUN_LEN
	while z > -TUN_LEN:
		for sx: float in [-1.0, 1.0]:
			Props.cyl(self, 0.08, 2.2, t + Vector3(sx, 1.1, z), Color("6a4a2c"), Vector3.ZERO, 5)
		Props.box(self, Vector3(2.2, 0.16, 0.16), t + Vector3(0, 2.15, z), Color("6a4a2c"))
		z -= 2.5
	for i in (0 if kaz else 4):
		var cp := t + Vector3(-0.95 if i % 2 == 0 else 0.95, 1.2, -1.5 - i * 4.0)
		Props.cyl(self, 0.03, 0.18, cp, Color("f4ecd0"), Vector3.ZERO, 5)
		# Mum duvara çakılı küçük bir rafın üstünde (duvardan 15 cm açıkta havada duruyordu)
		var sx := signf(cp.x - t.x)
		Props.box(self, Vector3(0.22, 0.03, 0.12), Vector3(t.x + sx * 1.0, cp.y - 0.105, cp.z), Color("5a3e26"))
		Props.box(self, Vector3(0.03, 0.1, 0.08), Vector3(t.x + sx * 1.085, cp.y - 0.17, cp.z), Color("5a3e26"))
		var fl := Props.ball(self, 0.03, cp + Vector3(0, 0.12, 0), Color("ffc860"), Vector3(1, 1.6, 1), 5, 3.0)
		fl.material_override = Props.mat(Color("ffc860"), 3.0, false, "", false)
		var l := OmniLight3D.new()
		l.position = cp + Vector3(0, 0.3, 0)
		l.light_color = Color("ffb060")
		l.light_energy = 1.4
		l.omni_range = 5.0
		add_child(l)
		_tunnel_lights.append(l)
	_face = Node3D.new()
	_face.position = t + Vector3(0, 0, -TUN_LEN - 0.2)
	add_child(_face)
	Props.set_pattern(Props.solid(_face, Vector3(2.4, 2.4, 0.4), Vector3(0, 1.1, 0), Color.WHITE), Color("5a4430"), "plaster")
	if kaz:
		(_face.get_child(0).get_child(0) as Node3D).visible = false
		var y := Node3D.new()
		y.scale = Vector3(0.90, 0.90, 1.0)
		_face.add_child(y)
		Lagim.yuz(y)
	Props.interactable(_face, "face", Vector3(2.0, 2.0, 0.8), Vector3(0, 1.1, -0.1))
	# Kazı yüzünün ardı: kısa Osmanlı lağımı (kapalı, karanlık), madenci
	var ot := t + Vector3(0, 0, -TUN_LEN - 3.4)
	var ot0 := get_child_count()
	Props.solid(self, Vector3(2.4, 0.2, 6.0), ot + Vector3(0, -0.1, 0), Color("3a2a1e"))
	Props.solid(self, Vector3(2.4, 0.2, 6.0), ot + Vector3(0, 2.3, 0), Color("22180f"))
	for sx: float in [-1.1, 1.1]:
		Props.solid(self, Vector3(0.2, 2.4, 6.0), ot + Vector3(sx, 1.1, 0), Color("3a2a1e"))
	Props.solid(self, Vector3(2.4, 2.4, 0.2), ot + Vector3(0, 1.1, -3.0), Color("22180f"))
	if kaz:
		for n in range(ot0, get_child_count()):
			for m in get_child(n).find_children("*", "MeshInstance3D", true, false):
				(m as Node3D).visible = false
	for bz: float in ([] if kaz else [-1.5, 0.5, 2.5]):
		Props.box(self, Vector3(2.0, 0.14, 0.14), ot + Vector3(0, 2.1, bz), Color("5a3e26"))
	# Kazı yüzünün ardı: Osmanlı lağımı ve madenci (duvar açılınca görünür)
	# Sultan'ın lağımcısı (Novo Brdo'lu Sırp madenci): Balkan kalpağı, kırmızı-kahve kaftan, bıyıklı, sakalsız;
	# Grant'ten (başı açık, sakallı, gri) ilk bakışta ayrılsın
	# Novo Brdo'lu madenci: keçe başlık, kalın yün ceket, deri önlük (fes 19. yüzyılın başlığıdır, burada olmaz)
	miner = Person.new({"coat": Color("5a4632"), "pants": Color("4a3e30"), "hat": "hood", "beard": true, "mustache": true,
		"apron": Color("3a2a1c"), "hair": Color("2a1e14"), "skin": Color("c89070")})
	miner.set_meta("spk", "SPK_NOVOMINER")
	miner.position = t + Vector3(0.2, 0, -TUN_LEN - 2.2)
	miner.visible = false
	add_child(miner)
	# Madencinin ardında, Osmanlı lağımının dibinde bir yeniçeri (başta görünmez; kandil ışığı önce gelir)
	jan = Person.new({"coat": Color("b3262d"), "pants": Color("3a3028"), "hat": "bork", "mustache": true, "beard": false, "n": 2170})
	jan.set_meta("spk", "SPK_JANISSARY")
	jan.position = t + Vector3(-0.4, 0, -TUN_LEN - 5.8)
	jan.visible = false
	add_child(jan)
	jan.equip("spear")
	_jan_lamp = OmniLight3D.new()
	_jan_lamp.position = t + Vector3(0, 1.4, -TUN_LEN - 5.6)
	_jan_lamp.light_color = Color("ffa050")
	_jan_lamp.light_energy = 0.0
	_jan_lamp.omni_range = 4.0
	add_child(_jan_lamp)


## Kazılmış tünel (lagim_model): bizim yaka z 2,7 → −16, ardında karanlık Osmanlı lağımı → −22,3. Katı kutular aynı, gizli
func _kazilmis(t: Vector3) -> void:
	for c in get_children():
		if c is StaticBody3D and absf((c as Node3D).position.x - t.x) < 2.0 and absf((c as Node3D).position.y - t.y) < 4.0:
			for m in c.find_children("*", "MeshInstance3D", true, false):
				(m as Node3D).visible = false
	var g := Node3D.new()
	g.name = "Lagim21"
	g.position = t
	g.scale = Vector3(0.90, 0.90, 1.0)      # 2,2 m enli, 2,2 m yüksek tünel
	add_child(g)
	Lagim.kapak(g, 2.62, 1.0)
	Lagim.govde(g, 2.70, 2.0, 1.27, 2.47)
	Lagim.zemin(g, -1.42, 1.42, 2.8, 2.0)
	for i in range(-1, 8):
		Lagim.bolum(g, i, 2.0, INF, false)
		Lagim.destek(g, -i * 2.0 - 1.0, i + 9)
	Lagim.govde(g, -16.0, -22.3, 1.24, 2.47)
	Lagim.zemin(g, -1.42, 1.42, -16.0, -22.4)
	Lagim.kapak(g, -22.2, -1.0, 1.24)
	for k in 3:
		Lagim.destek(g, -17.4 - k * 2.0, 40 + k)
	# giriş: yukarı çıkan merdiven
	for x: float in [-0.30, 0.22]:
		Lagim.kutuk(g, Vector3(x, 0.0, 2.10), Vector3(x + 0.01, 2.5, 2.50), 0.030, Color("8a6844"))
	for k in 6:
		Lagim.kutuk(g, Vector3(-0.33, 0.28 + k * 0.36, 2.10 + (0.28 + k * 0.36) * 0.16), Vector3(0.25, 0.29 + k * 0.36, 2.10 + (0.28 + k * 0.36) * 0.16), 0.018, Color("9a7850"))
	for l in Lagim.isiklar(g):
		(l as OmniLight3D).light_color = Color("ffbe80")
		_tunnel_lights.append(l)


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	_captive = Siege.captive(21)
	var card := [[tr("UI_CH21_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH21_SUB"), 20, Color(1, 1, 1, 0.7)]]
	if _captive:
		card.append([tr("UI_CH21_CAPTIVE"), 18, Color("ff8a70")])
	await hud.card(card, 2.8)
	hud.clear_card()
	player.global_position = Vector3(-2.0, 0.05, 5.0) if sur.eski_mi else OYUNCU_YENI
	player.face(grant.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı; kap koyma jesti hiç oynamıyordu)
	player.hold_now("phone")            # deprem ölçeri telefonda: kaplar boyunca telefon elde, sonra cebe
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Yalnız Grant'in ilk sözü (6 sn) donuk dinlenir (açılış 22 sn yere mıhlıydı); kalanı oyuncu serbestken söylenir, kap
	# koyma (phase "bowls") sözler bitince başlar
	var lines: Array = []
	if _captive:
		await hud.say("SPK_GRANT", "D21_G_01_CAPTIVE")
		lines += [["SPK_TOLGA", "D21_T_01_CAPTIVE"], ["SPK_NIHAT", "D21_N_01_CAPTIVE"]]
	else:
		await hud.say("SPK_GRANT", "D21_G_01_KNOWN" if GameState.has_met("grant") else "D21_G_01")   # tünelin öbür ucu (10L)
		lines.append(["SPK_TOLGA", "D21_T_01_KNOWN" if GameState.has_met("grant") else "D21_T_01"])
	lines.append(["SPK_GRANT", "D21_G_02"])
	# Deprem ölçeri telefonda; telefon çantada değilse (1. bölümde alınmadıysa) Büro kendi göstergesini ödünç verir
	if not GameState.has_item("phone"):
		lines.append(["SPK_NIHAT", "D21_N_01_NOPH"])
	else:
		lines.append(["SPK_NIHAT", "D21_N_01" if "powerbank" in GameState.bag else "D21_N_01_NOPB"])
	if GameState.has_item("phone") and not GameState.spend("powerbank", "quake_21"):
		var gone := GameState.gone_text("powerbank")      # powerbank Giustiniani'de ya da bitti: Tolga nereye gittiğini söyler
		if gone != "":
			lines.append(["SPK_TOLGA", gone])
	# Bölüm 10L: Nisan'da toprağın altında dinlemeyi öğrenen Tolga'nın kulağı da bir kaptır
	if GameState.flags.get("ch10l_heard", false):
		_ear = true
		bowls_left += 1
		lines.append(["SPK_TOLGA", "D21_T_EAR"])
	Lore.scatter(self, "21")
	player.frozen = false
	# İş hemen başlar: kaplar konurken Grant ile Nihat anlatır (27 sn boyunca tek hedef "dinle" idi). E kabı koyar, sözü geçmez
	phase = "bowls"
	_meter.visible = true
	_update_objective()
	hud.konusurken_is = true
	hud.say_chain(lines)
	if GameState.autotest:
		_auto_bowls()
	while phase == "bowls" or hud.chain_busy():
		if not hud.chain_busy():
			hud.konusurken_is = false
		await get_tree().process_frame
	hud.konusurken_is = false
	player.frozen = true
	await _found()
	await _tunnel()
	await _end_chapter()


func _update_objective() -> void:
	hud.set_objective(tr("UI_OBJ21_BOWLS_K") % bowls_left if phase == "bowls" else "")


const BOS_SN := 100.0
var _bos_t := 0.0          # son kaptan beri geçen süre
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")

## Dinleme çanağı: çarkta çekilmiş, halka dipli, ağzı sırlı toprak kâse (düz turuncu diskti)
func _canak(b: Node3D) -> void:
	if not Mutfak.acik():
		Props.cyl(b, 0.22, 0.12, Vector3(0, 0.06, 0), Color("9a6a40"), Vector3.ZERO, 10, 0.27)
		return
	var by := Mutfak.Boya.new()
	Mutfak.kase(by, Vector3.ZERO, bowls.size() * 1.3, 2.9, false, bowls.size())
	by.kur(b, "Canak")


func _canak_su(b: Node3D) -> MeshInstance3D:
	var su := Props.cyl(b, 0.246, 0.006, Vector3(0, 0.166 if Mutfak.acik() else 0.115, 0), Color("4a78a8"), Vector3.ZERO, 30)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.22, 0.27, 0.28, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic_specular = 0.9
	su.material_override = m
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return su


## Kap duvarın içine ya da sur dibindeki toprak eteğin altına girmesin: ileride duvar varsa beri alınır, görünen zemine oturur.
## Uzaklık (sıcak/soğuk) yine oyuncunun önündeki ilk noktadan ölçülür.
func _kap_yeri(at: Vector3) -> Vector3:
	var uzay := get_world_3d().direct_space_state
	var p := Vector3(at.x, 0.0, at.z)
	if GameState.autotest and player.global_position.distance_to(at) > 2.0:
		var qt := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.6, 0), p - Vector3(0, 0.5, 0), 1, [player.get_rid()])
		var ht := uzay.intersect_ray(qt)
		return p if ht.is_empty() else Vector3(p.x, (ht["position"] as Vector3).y, p.z)
	var goz := player.global_position + Vector3(0, 1.1, 0)
	var ileri := Vector3(at.x - goz.x, 0, at.z - goz.z)
	var q := PhysicsRayQueryParameters3D.create(goz, goz + ileri + ileri.normalized() * 0.3, 1, [player.get_rid()])
	var h := uzay.intersect_ray(q)
	if not h.is_empty():
		var u := maxf(0.3, Vector2((h["position"] as Vector3).x - goz.x, (h["position"] as Vector3).z - goz.z).length() - 0.35)
		p = Vector3(goz.x, 0, goz.z) + ileri.normalized() * u
	var q2 := PhysicsRayQueryParameters3D.create(Vector3(p.x, goz.y, p.z), Vector3(p.x, player.global_position.y - 1.0, p.z), 1, [player.get_rid()])
	var h2 := uzay.intersect_ray(q2)
	p.y = (h2["position"] as Vector3).y if not h2.is_empty() else player.global_position.y
	return p


## Termosun çelik kapağı (seçenek "kapağını da toprağa koy" diyor, yere yine toprak çanak konuyordu)
func _termos_kapagi(b: Node3D) -> void:
	var by := Mutfak.Boya.new()
	by.torna(Transform3D(), [Vector2(0.0, 0.0), Vector2(0.040, 0.0), Vector2(0.046, 0.006), Vector2(0.050, 0.058), Vector2(0.053, 0.062), Vector2(0.049, 0.062),
		Vector2(0.044, 0.010), Vector2(0.0, 0.010)], func(_t: float, _a: float, _g: float) -> Color: return Color("b9bec4"), 24)
	var g := Node3D.new()
	b.add_child(g)
	g.scale = Vector3.ONE * 1.35
	by.kur(g, "TermosKapagi")


func _place_bowl(at: Vector3) -> void:
	if bowls_left <= 0 or phase != "bowls":
		return
	bowls_left -= 1
	_bos_t = 0.0
	var b := Node3D.new()
	b.position = _kap_yeri(at)
	add_child(b)
	var ic := b
	if _thermos_used:
		_termos_kapagi(b)
		ic = Node3D.new()          # su ve halka kapağın çapında
		b.add_child(ic)
		ic.scale = Vector3(0.26, 0.47, 0.26)
	else:
		_canak(b)
	var water := _canak_su(ic)
	var ripple := Props.ring(ic, 0.05, 0.08, Vector3(0, 0.17 if Mutfak.acik() else 0.119, 0), Color("c8e0f8"))      # halka suyun yüzünde yayılır (çanağın üstünde dik duruyordu)
	var d := Vector2(at.x - MINE.x, at.z - MINE.z).length()
	var strength := clampf(1.0 - d / 10.0, 0.0, 1.0)
	bowls.append({"node": b, "water": water, "ripple": ripple, "strength": strength})
	# Kâse elden yere indirilir: Tolga eğilir, kâse elinin önünden zemine iner (yerde kendiliğinden beliriyordu)
	if not Stage.fast():
		var end := b.position
		b.global_position = player.camera.global_position - player.camera.global_basis.z * 0.55 + Vector3(0, -0.45, 0)
		player.duck(0.5, 0.6)
		var bt := b.create_tween()
		bt.tween_property(b, "position", end, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	player.hand_gesture("reach")
	Audio.sfx("splash", -18.0, 1.6)
	if d <= FOUND_R:
		found = true
		found_by_bowl = true
		phase = "found"
	elif bowls_left <= 0:
		if GameState.has_item("thermos") and not _thermos_used:
			_offer_thermos()
		else:
			found = true
			phase = "found"
	else:
		var key := "D21_T_WARM" if strength > 0.55 else ("D21_T_TEPID" if strength > 0.25 else "D21_T_COLD")
		_ipucu_soyle(key)
	_update_objective()


## Sıcak/soğuk ipucu: anlatım sürüyorsa onun bitmesini bekler; bu arada yeni kap konduysa eski ipucu söylenmez
func _ipucu_soyle(key: String) -> void:
	var n := bowls.size()
	while hud.chain_busy():
		await get_tree().process_frame
	if phase == "bowls" and bowls.size() == n:
		hud.bark("SPK_TOLGA", key, 2.5)


## Toprağa konan kaplar (termosun kapağı dahil).
func _bowls_used() -> int:
	return BOWLS + (1 if _ear else 0) - bowls_left + (1 if _thermos_used else 0)


## Kaplar bitti: çantada termos varsa kapağı da su kabı olur (bir bardak dökülür). Grant'ten önce bir şans daha.
func _offer_thermos() -> void:
	player.frozen = true
	var c := await hud.choose(["UI_C21_THERMOS", "UI_C21_GIVEUP"], 0.0, 0 if GameState.autotest_variant == "thermos" else 1)
	player.frozen = false
	if c == 0 and GameState.spend("thermos", "bowl_21"):
		_thermos_used = true
		bowls_left = 1
		player.show_prop("thermos", 1.8)
		hud.bark("SPK_TOLGA", "D21_T_THERMOS", 3.0)
		_update_objective()
		if GameState.autotest:
			await get_tree().create_timer(0.3, false).timeout
			_place_bowl(MINE + Vector3(0.6, 0, -0.4))
		return
	found = true
	phase = "found"


func _found() -> void:
	hud.set_objective("")
	if found_by_bowl:
		await get_tree().create_timer(0.6, false).timeout
		await _grant_gel((bowls[-1]["node"] as Node3D).global_position)
		await hud.say("SPK_GRANT", "D21_G_FOUND" if GameState.has_item("phone") else "D21_G_FOUND_NOPH")
	else:
		await _grant_gel(MINE)
		grant.set_activity("crouch")          # kulağını yere koyar
		await hud.say("SPK_GRANT", "D21_G_SELF")
		grant.set_activity("")
		var b := Node3D.new()
		b.position = MINE
		add_child(b)
		_canak(b)
		var water := _canak_su(b)
		var ripple := Props.ring(b, 0.05, 0.08, Vector3(0, 0.17 if Mutfak.acik() else 0.119, 0), Color("c8e0f8"))
		bowls.append({"node": b, "water": water, "ripple": ripple, "strength": 1.0})
	# Tespit karesi: dalgalanan kap
	var best: Dictionary = bowls[0]
	for bw in bowls:
		if bw["strength"] > best["strength"]:
			best = bw
	var target: Node3D = best["node"]
	Lore.scatter(self, "21")
	player.frozen = false
	hud.set_objective(tr("UI_OBJ21_PHOTO"), target.global_position + Vector3(0, 0.3, 0))
	cam = TespitCam.new(player, hud, target, "siege21")
	hud.add_child(cam)
	cam.max_dist = 6.0
	cam.cone_deg = 16.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	player.frozen = true
	hud.set_objective("")
	_meter.visible = false
	player.hold_default()               # ölçer kapandı: telefon cebe (tünelde ve sorguda da elde kalıyordu)
	await hud.say("SPK_GRANT", "D21_G_DIG")


## Grant kabın yanına yürür (6 m öteden "kaba bak" diyordu, lağımı yerinden kıpırdamadan "buluyordu"). Fotoğrafı kapatmasın
## diye kabın oyuncuya göre yan tarafında durur.
func _grant_gel(kap: Vector3) -> void:
	if sur.eski_mi:
		return
	var to := kap - player.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.3 else -player.global_basis.z
	var yan := to.cross(Vector3.UP).normalized()
	if yan.dot(grant.global_position - kap) < 0.0:
		yan = -yan
	player.frozen = false
	await Stage.approach(grant, kap + yan * 1.15 + to * 0.25, 0.0, 3.0)
	Stage.face(grant, kap)
	player.frozen = true
	hud.set_objective("")


func _w(sec: float) -> void:
	await get_tree().create_timer(0.05 if GameState.autotest else sec, false).timeout


## Karşı lağım. Tolga elinde mumla iner (Grant: mum yanarken hava vardır); yüze yaklaştıkça alev küçülür. Tavandan
## su damlar, uzaktan kazma sesleri gelir ve her vuruşta tavandan toz dökülür. Yüzü dinler: üç vuruş, sessizlik;
## sonra kazma ucu toprağı deler, delikten kandil ışığı sızar, duvar yıkılır: karşıda elinde kandil bir madenci.
## Ayrılınca Grant'in adamları çalı demetleri ve ziftle yüzü doldurur, Grant meşaleyi atar; ateş direkleri yakar,
## tavan çöker ve lağım kapanır.
func _tunnel() -> void:
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH21_TUNNEL"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	phase = "tunnel"
	var e := walls.env.environment
	e.ambient_light_color = Color("5a3a24")
	e.ambient_light_energy = 0.12
	walls.moon.light_energy = 0.0
	Audio.ambience("amb_tunnel")
	Audio.voice_space("room")              # dar karşı lağım: açık hava yankısı kalıyordu
	player.global_position = TUN + Vector3(0, 0.05, 1.5)
	player.face(TUN + Vector3(0, 1.2, -TUN_LEN))
	grant.global_position = TUN + Vector3(0.5, 0, -0.7)    # yan-önde, oyuncuya dönük ("sonuna kadar yürü" arkadan geliyordu)
	grant.face_toward(player.global_position)       # rotation.y = PI onu lağımın içine, sırtı Tolga'ya çeviriyordu
	grant.look_target = player
	_give_candle()
	_build_tunnel_life()
	await hud.fade_to(0.0, 1.0)
	Lore.scatter(self, "21")
	# Tarif lağımda yürürken dinlenir (üç söz boyunca ağızda donuk bekleniyordu); yüze varılınca söz biter, sonra kazma
	player.frozen = false
	_taps_on = true
	hud.set_objective(tr("UI_OBJ21_FACE"), _face.global_position + Vector3(0, 1.2, 0))
	hud.say_chain([["SPK_GRANT", "D21_G_TUNNEL"], ["SPK_NIHAT", "D21_N_MAP"], ["SPK_TOLGA", "D21_T_MAP"]])
	if GameState.autotest:
		_on_interact("face")
	while phase == "tunnel" or hud.chain_busy():
		await get_tree().process_frame
	hud.bark("SPK_TOLGA", "D21_T_LISTEN", 2.5)      # tarif sürerken varılırsa üstüne binmez, ardından gelir
	player.frozen = true
	_taps_on = false
	hud.set_objective("")
	await _breakthrough()
	# Karşısında kazmalı bir adam varken 36 sn donuk dinlenmez: geri çekilir, yana kaçar; karar anında yüze döner
	var yuz_yer := player.global_position
	player.frozen = GameState.autotest
	hud.say_chain([["SPK_NOVOMINER", "D21_M_1"], ["SPK_TOLGA", "D21_T_FACE"], ["SPK_NIHAT", "D21_N_WHO"]])
	while hud.chain_busy():
		await get_tree().process_frame
	# Madencinin ardında, Osmanlı lağımının karanlığında bir kandil yaklaşır: yeniçeri seslenir
	var jl := create_tween()
	jl.tween_property(_jan_lamp, "light_energy", 1.2, _d(1.2))
	hud.say_chain([["SPK_JANISSARY", "D21_J_CALL"]])
	while hud.chain_busy():
		await get_tree().process_frame
	miner.emote("surprise")
	hud.say_chain([["SPK_NIHAT", "D21_N_DANGER"]])
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true
	if player.global_position.distance_to(yuz_yer) > 0.8:
		await Stage.walk_player(player, yuz_yer, 0.0, miner.global_position + Vector3(0, 1.5, 0), 3.0)
	player.face(miner.global_position + Vector3(0, 1.5, 0))
	var has_leb := "chickpeas" in GameState.bag
	if not has_leb:
		await hud.say_gone("chickpeas")     # leblebi bittiyse: sonuncusu nerede kaldı (sus işareti leblebisiz)
	var fight_v := GameState.autotest_variant == "fight"
	var c := await hud.choose(["UI_C21_LEB_HUSH" if has_leb else "UI_C21_HUSH", "UI_C21_RUN"], 8.0, 1 if fight_v else 0)
	if c == 0:
		_tunnel_way = "leb" if has_leb else "hush"
		if has_leb:
			GameState.spend("chickpeas", "mirko_leb_21")
		await _tunnel_peace(has_leb)
	else:
		_tunnel_way = "fight"
		if c < 0:
			await hud.say("SPK_TOLGA", "D21_T_FREEZE")      # süre doldu: Tolga donup kalır, madenci bağırır
		else:
			await hud.say("SPK_TOLGA", "D21_T_SHOUT")
		await _tunnel_fight()
	await _seal_with_fire()
	await hud.say("SPK_GRANT", "D21_G_FIRE")
	await hud.say("SPK_TOLGA", "D21_T_END")
	await _capture()
	await hud.say("SPK_NIHAT", "D21_N_END")
	if _captive:
		await hud.say("SPK_NIHAT", "D21_N_END_CAPTIVE")
	else:
		# Sayfa 23 Mayıs'ta bitiyor, sıradaki (22) 18 Mayıs: geri sarma söylenir (19 → 20'deki D19_N_BACK_B gibi)
		await hud.say("SPK_NIHAT", "D21_N_BACK_B")
	_outcome = "21.1" if found_by_bowl else "21.2"
	GameState.flags["siege21_tunnel"] = _tunnel_way
	GameState.flags["siege21_talk"] = _talk
	var not_ := "SIEGE_NOTE_21_%s_%s" % [_outcome.split(".")[1], "T" if _talk == "talk" else "I"]
	if _outcome == "21.1" and not GameState.has_item("phone"):
		not_ += "_G"          # telefonu olmayanın dosyasında "telefon da titredi" yazıyordu (Büro göstergesi)
	Siege.record(21, _photo, not_)


## Sus işareti: madenci bakar, anlar; arkasındaki yeniçeriye "kaya çıktı" diye bağırır (kendi tarafına yalan), çekilir.
func _tunnel_peace(leb: bool) -> void:
	if leb:
		# Bir avuç leblebi madencinin eline geçer (elde görünmüyordu)
		await Handover.pass_to(self, player, miner, Handover.item_model("chickpeas"))
		await hud.say("SPK_TOLGA", "D21_T_LEB")
		await hud.say("SPK_NOVOMINER", "D21_M_LEB2")
	await hud.say("SPK_TOLGA", "D21_T_HUSH")
	await hud.say("SPK_NOVOMINER", "D21_M_HUSH")
	miner.face_toward(miner.global_position + Vector3(0, 0, -4.0))     # kendi lağımına döner, bağırır
	miner.set_meta("no_turn", true)     # konuşan oyuncuya dönme kuralı (Hud._turn_speaker) bu yalanda devreye girmesin
	await hud.say("SPK_NOVOMINER", "D21_M_LIE")
	miner.remove_meta("no_turn")
	await hud.say("SPK_JANISSARY", "D21_J_OK")
	var jl := create_tween()
	jl.tween_property(_jan_lamp, "light_energy", 0.0, _d(1.6))
	miner.face_toward(player.global_position)
	miner.emote("nod")
	await hud.say("SPK_NIHAT", "D21_N_LIE")
	# Madenci geri geri çekilir; kandilinin ışığı karanlıkta küçülür
	if leb:
		Handover.release(miner)
	if miner.rig:
		miner.rig.lock = 0          # kilitliyken bacakları adım atmıyor, kayıyordu
	miner.set_meta("geri_yuru", true)
	var back := create_tween()
	back.tween_property(miner, "global_position", TUN + Vector3(0.2, 0, -TUN_LEN - 5.4), _d(3.2))
	var ml := miner.find_child("Light", true, false) as OmniLight3D
	if ml:
		back.parallel().tween_property(ml, "light_energy", 0.25, _d(3.2))
	await hud.say("SPK_NOVOMINER", "D21_M_WAVE")
	await hud.say("SPK_GRANT", "D21_G_BACK")
	if back.is_running():
		await back.finished
	miner.visible = false
	miner.remove_meta("geri_yuru")


## Grant'in "yere yat"ı: sn içinde C'ye basan çöker (true); süre dolarsa ayakta kalır
func _yere_yat(sn: float) -> bool:
	var t := 0.0
	hud.set_qte(tr("UI_QTE21_DUCK"))
	while t < sn and not GameState.autotest:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if Input.is_action_pressed("dive"):
			break
	hud.set_qte("")
	if t >= sn:
		return false
	var duck := create_tween()
	duck.tween_property(player, "eye_height", 0.9, _d(0.25))
	return true


## Arbede: madenci bağırır, yeniçeri mızrağıyla koşar; Grant arkadan yetişir, "Yere yat!" der ve ateş kabını gediğe
## atar. Alev duvarı iki tarafı ayırır; madenci ile yeniçeri dumanın içinde geri çekilir.
func _tunnel_fight() -> void:
	miner.emote("surprise")
	await hud.say("SPK_NOVOMINER", "D21_M_SHOUT")
	jan.visible = true
	jan.face_toward(player.global_position)
	var run := create_tween()
	run.tween_property(jan, "global_position", TUN + Vector3(-0.5, 0, -TUN_LEN - 2.6), _d(1.4))
	var gr := create_tween()
	grant.look_target = null
	grant.global_position = player.global_position + Vector3(0.7, -0.05, 6.0)
	grant.rotation.y = PI
	gr.tween_property(grant, "global_position", player.global_position + Vector3(0.6, -0.05, 1.3), _d(1.3))
	hud.bark("SPK_JANISSARY", "D21_J_ATTACK", 2.2)
	await _w(1.2)
	# "Yere yat!": oyuncu kendi yatar (eskiden kendiliğinden çöküyordu). Yatmayanı patlama yere serer, yüzü ise bulanır.
	hud.say_chain([["SPK_GRANT", "D21_G_POT"]])
	var yatti := await _yere_yat(1.7)
	var pot: Node3D = Mutfak.esya(self, "esya_toprak_comlek", Vector3.ZERO, Vector3(0.28, 0.27, 0.28)) if Mutfak.acik() else null
	if pot == null:
		pot = Props.ball(self, 0.13, Vector3.ZERO, Color("8a5a38"), Vector3(1, 1.1, 1), 8)
	pot.global_position = grant.global_position + Vector3(0, 1.5, 0)
	var p0 := pot.global_position
	var p1 := _face.global_position + Vector3(0.1, 0.9, -0.6)
	Audio.sfx("whoosh_fly", -6.0, 0.9)
	var fly := create_tween()
	fly.tween_method(func(k: float): pot.global_position = p0.lerp(p1, k) + Vector3(0, sin(k * PI) * 0.4, 0), 0.0, 1.0, _d(0.6))
	await fly.finished
	pot.queue_free()
	Audio.sfx("land_pot", -4.0, 0.7)
	Audio.sfx("fuse_burn", -2.0, 0.8)
	player.shake(0.5 if yatti else 1.4)
	if not yatti:
		hud.tolga_soot = true
		create_tween().tween_property(player, "eye_height", 0.6, _d(0.2))
	while hud.chain_busy():
		await get_tree().process_frame
	var wall_fire := Vfx.fire(self, p1 - Vector3(0, 0.8, 0), 1.2, Vector3(0, 0, -0.6))
	# Madenci ve yeniçeri alevin ardında, dumanın içinde geri kaçar
	for m: Person in [miner, jan]:
		var away := create_tween()
		away.tween_property(m, "global_position", TUN + Vector3(0.0, 0, -TUN_LEN - 6.0), _d(1.8))
	var ml := miner.find_child("Light", true, false) as OmniLight3D
	if ml:
		create_tween().tween_property(ml, "light_energy", 0.0, _d(1.8))
	create_tween().tween_property(_jan_lamp, "light_energy", 0.0, _d(1.8))
	await _w(2.0)
	miner.visible = false
	jan.visible = false
	var up := create_tween()
	up.tween_property(player, "eye_height", Player.EYE, _d(0.6))
	await hud.say("SPK_GRANT", "D21_G_HARD")
	await hud.say("SPK_TOLGA", "D21_T_FIGHT")
	var dim := create_tween()
	dim.tween_property(wall_fire, "scale", Vector3.ONE * 0.1, _d(1.2))
	await dim.finished
	wall_fire.queue_free()


# ================================================================ 23 Mayıs: sorgu

## Grant'in karşı lağımının başındaki oda: toprak duvarlar, direkler, masa (harita, kandil), direğe bağlı lağımcıbaşı,
## kapıda iki Bizans askeri. Tolga masanın karşısında, Grant yanında.
func _build_capture_room() -> void:
	var c := CAP
	var oda0 := get_child_count()
	Props.solid(self, Vector3(7.0, 0.2, 7.0), c + Vector3(0, -0.1, 0), Color("4a3828"))
	Props.solid(self, Vector3(7.0, 0.2, 7.0), c + Vector3(0, 2.7, 0), Color("2a1e14"))
	for spec in [[Vector3(0.3, 2.8, 7.0), Vector3(-3.4, 1.3, 0)], [Vector3(0.3, 2.8, 7.0), Vector3(3.4, 1.3, 0)],
			[Vector3(7.0, 2.8, 0.3), Vector3(0, 1.3, -3.4)], [Vector3(7.0, 2.8, 0.3), Vector3(0, 1.3, 3.4)]]:
		Props.set_pattern(Props.solid(self, spec[0], c + spec[1], Color.WHITE), Color("5a4430"), "plaster")
	var kaz := Lagim.acik()
	if kaz:
		for n in range(oda0, get_child_count()):
			for m in get_child(n).find_children("*", "MeshInstance3D", true, false):
				(m as Node3D).visible = false
		var od := Node3D.new()
		od.position = c
		add_child(od)
		Lagim.oda_govde(od, 3.25, 3.25, 2.72)
		_sorgu_esyasi(od)
	for x: float in ([] if kaz else [-2.2, 0.0, 2.2]):
		Props.box(self, Vector3(0.18, 0.18, 6.8), c + Vector3(x, 2.5, 0), Color("5a3e26"))
	for p: Vector3 in [] if kaz else [Vector3(-3.1, 0, -3.1), Vector3(3.1, 0, -3.1), Vector3(-3.1, 0, 3.1), Vector3(3.1, 0, 3.1)]:
		Props.cyl(self, 0.1, 2.6, c + p + Vector3(0, 1.3, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	# Kapı (kuzey): kalas kapı, iki asker
	if not kaz:
		Props.box(self, Vector3(1.2, 2.1, 0.12), c + Vector3(-1.8, 1.05, -3.22), Color("5a3e26"))
	for i in 2:
		var g := Person.new({"coat": Color("6a2a2a"), "pants": Color("3a3028"), "hat": "helm", "beard": i == 0, "mustache": true, "n": 2190 + i})
		g.set_meta("no_talk", true)
		g.position = c + Vector3(-2.6 + i * 1.6, 0, -2.6)
		add_child(g)
		g.equip("spear")
		_door_guards.append(g)
	# Masa: harita (surun krokisi), kandil, kalem
	var masa := Props.solid(self, Vector3(1.6, 0.08, 0.9), c + Vector3(1.6, 0.78, 0.4), Color("6b4428"))
	if kaz:
		(masa.get_child(0) as Node3D).visible = false
	for sx: float in ([] if kaz else [-0.7, 0.7]):
		for sz: float in [-0.35, 0.35]:
			Props.box(self, Vector3(0.07, 0.76, 0.07), c + Vector3(1.6 + sx, 0.38, 0.4 + sz), Color("5a3a22"))
	if not kaz:
		Props.box(self, Vector3(0.9, 0.01, 0.6), c + Vector3(1.5, 0.83, 0.4), Color("e8dcc0"))
		Props.box(self, Vector3(0.7, 0.012, 0.05), c + Vector3(1.5, 0.84, 0.3), Color("5a3a2a"))      # sur çizgisi
	var lamp := OmniLight3D.new()
	lamp.position = c + Vector3(1.9, 1.3, 0.3)
	lamp.light_color = Color("ffb060")
	lamp.light_energy = 1.8
	lamp.omni_range = 7.0
	add_child(lamp)
	if not kaz:
		var fl := Props.ball(self, 0.035, c + Vector3(1.9, 0.95, 0.3), Color("ffd070"), Vector3(1, 2, 1), 6, 3.0)
		fl.material_override = Props.mat(Color("ffd070"), 4.0, false, "", false)
		Props.ball(self, 0.08, c + Vector3(1.9, 0.87, 0.3), Color("a0603a"), Vector3(1.0, 0.55, 1.25), 8)
	# Direk ve tabure; lağımcıbaşı direğe bağlı oturur (eller arkada)
	Props.cyl(self, 0.11, 2.6, c + Vector3(-0.6, 1.3, -1.25), Color("5a3e26"), Vector3.ZERO, 8)
	var tab := Props.solid(self, Vector3(0.45, 0.45, 0.45), c + Vector3(-0.6, 0.225, -0.95), Color("6b4428"))
	if kaz:      # kesilmiş kütük
		(tab.get_child(0) as Node3D).visible = false
		Lagim.kutuk(self, c + Vector3(-0.6, -0.02, -0.95), c + Vector3(-0.6, 0.45, -0.95), 0.215, Color("7a5636"))
	kasim = Person.new({"coat": Color("4a5a3a"), "pants": Color("3a3028"), "hat": "turban", "beard": true, "mustache": true,
		"hair": Color("2a1e14"), "skin": Color("c89070"), "n": 2195})
	kasim.set_meta("spk", "SPK_KASIM")
	kasim.position = c + Vector3(-0.6, 0.0, -0.95)     # tabureye oturur (0,2 m yukarıda, taburenin üstünde asılı duruyordu)
	add_child(kasim)
	kasim.set_activity("sit")
	for y: float in [0.82, 1.02]:          # oturan gövdenin karnı ve göğsü; halka önden görünür (gövdenin içinde kalıyordu)
		if kaz:
			_ropes.append(Lagim.dolama(self, c + Vector3(-0.6, y - 0.20, -1.09), 0.275 if y > 0.9 else 0.235, 0.29))
			continue
		var rope := Props.cyl(self, 0.3, 0.045, c + Vector3(-0.6, y, -1.0), Color("8a7450"), Vector3.ZERO, 12)
		rope.scale = Vector3(0.95, 1.0, 1.0)
		_ropes.append(rope)


## Sorgu odasının eşyası: kalas kapı, tahta masa ve üstünde surun krokisi, kandiller, duvar dibinde kazma, küfe, fıçı
func _sorgu_esyasi(o: Node3D) -> void:
	var O := Lagim.Ofis.new()
	var r := RandomNumberGenerator.new()
	r.seed = 2300
	var l: Array = []
	for k in 6:      # kapı kalasları, iki kuşak, çerçeve
		l.append([Vector3(0.185, 2.0, 0.045), Vector3(-2.27 + k * 0.19, 1.02, -3.02), Color("6d4e30").darkened(r.randf() * 0.25)])
	for y: float in [0.45, 1.55]:
		l.append([Vector3(1.08, 0.14, 0.04), Vector3(-1.80, y, -2.975), Color("5a4028")])
	for k in 4:      # masa tablası
		l.append([Vector3(1.66, 0.05, 0.225), Vector3(1.60, 0.795, 0.06 + k * 0.23), Color("7a5636").darkened(r.randf() * 0.2)])
	Lagim.Mutfak.kalaslar(o, l)
	for t: float in [-1.0, 1.0]:
		Lagim.kutuk(o, Vector3(-1.80 + t * 0.66, -0.05, -3.02), Vector3(-1.80 + t * 0.66, 2.16, -3.02), 0.075, Color("735234"))
		for z: float in [-1.0, 1.0]:      # çapraz sehpa ayakları
			Lagim.kutuk(o, Vector3(1.60 + t * 0.62, 0.0, 0.40 + z * 0.40), Vector3(1.60 + t * 0.62, 0.77, 0.40 - z * 0.30), 0.032, Color("6d4e30"))
	Lagim.kutuk(o, Vector3(-2.66, 2.20, -3.02), Vector3(-0.94, 2.22, -3.02), 0.085, Color("735234"))
	for y: float in [0.45, 1.55]:
		O.boru(Vector3(-2.40, y, -2.95), Vector3(-1.95, y, -2.95), 0.014, Color("3a3836"), "parlak", 7)
	O.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-1.36, 1.02, -2.96)), [[0.040, 0.0], [0.052, 0.006], [0.040, 0.012]], Color("3a3836"), 14, "parlak")
	# harita: kıvrık uçlu parşömen; sur çizgisi, kuleler, kırmızı lağım yolları
	var H := Transform3D(Basis(Vector3.UP, 0.06), Vector3(1.48, 0.824, 0.40))
	O.kutu(H, Vector3(0.88, 0.005, 0.56), 0.002, Color("dccfa6"))
	for t: float in [-1.0, 1.0]:
		O.boru(H * Vector3(t * 0.44, 0.012, -0.285), H * Vector3(t * 0.44, 0.012, 0.285), 0.014, Color("cfc096"), "mat", 10)
	for t: float in [-0.10, -0.04]:
		O.kutu(H * Transform3D(Basis(), Vector3(0, 0.004, t)), Vector3(0.74, 0.002, 0.008), 0.0008, Color("4a3324"))
	for k in 9:
		O.kutu(H * Transform3D(Basis(), Vector3(-0.34 + k * 0.085, 0.004, -0.10)), Vector3(0.026, 0.002, 0.030), 0.0008, Color("4a3324"))
	for k in 5:
		var x := -0.28 + k * 0.15 + r.randf_range(-0.03, 0.03)
		O.boru(H * Vector3(x, 0.004, 0.22), H * Vector3(x + r.randf_range(-0.05, 0.05), 0.004, -0.06), 0.0022, Color("a02a1e"), "mat", 5)
	O.torna(Transform3D(Basis(), Vector3(2.22, 0.82, 0.62)), [[0.0, 0.0], [0.030, 0.0], [0.034, 0.03], [0.018, 0.045], [0.018, 0.052], [0.0, 0.052]], Color("2c2a30"), 14, "parlak")
	O.boru(Vector3(2.22, 0.86, 0.62), Vector3(2.28, 1.06, 0.58), 0.003, Color("e8e0cc"), "mat", 6)
	O.kur(o)
	Lagim.kandil(o, Vector3(1.90, 0.82, 0.30), 2.4, 0.0)
	Lagim.kandil(o, Vector3(-3.0, 0.98, 0.9), 0.0, 1.0, 4.4)
	Props.box(o, Vector3(0.34, 0.035, 0.26), Vector3(-3.05, 0.962, 0.9), Color("6d4e30"))
	Lagim.Mutfak.fici(o, Vector3(2.55, 0, -2.2), 0.4, 0.86)
	Lagim.Mutfak.toprak_kufe(o, Vector3(2.35, 0, 2.3), Vector3(0.50, 0.44, 0.50), 0.7, Color("866545"), 6)
	Lagim.Mutfak.toprak_kufe(o, Vector3(-2.5, 0, 2.2), Vector3(0.52, 0.46, 0.52), 1.7, Color("866545"), 12)


func _bind_kasim() -> void:
	if kasim.rig:
		# Oturuş anında kurulur: rig tabureye yavaş iner, kilit erken gelince Kasım ayakta kalıyordu
		var rg := kasim.rig
		rg.body.position.y = -0.22
		rg.body.rotation.x = 0.0
		if rg.leg_l:
			rg.leg_l.rotation = Vector3(-1.45, 0, -0.1)
		if rg.leg_r:
			rg.leg_r.rotation = Vector3(-1.45, 0, 0.1)
		if rg.knee_l:
			rg.knee_l.rotation.x = 1.45
		if rg.knee_r:
			rg.knee_r.rotation.x = 1.45
		kasim.rig.lock += 1
	kasim._arm_l.rotation = Vector3(0.75, 0, -0.12)      # kollar arkada, direğe bağlı
	kasim._arm_r.rotation = Vector3(0.75, 0, 0.12)
	kasim._elbow_l.rotation = Vector3(-0.6, 0, 0)
	kasim._elbow_r.rotation = Vector3(-0.6, 0, 0)


## 23 Mayıs. Tolga tercüman: Grant'in her sözünü aynen ya da yumuşatarak çevirir. Güven (_trust) 2'ye ulaşırsa Kasım,
## adamları çıkarılmadan tünellerin yakılmayacağı sözüyle konuşur; ulaşmazsa Grant onu içeri götürür (kapı kapanır).
func _capture() -> void:
	player.frozen = true
	await hud.fade_to(1.0, 0.8)
	_drop_candle()               # 23 Mayıs, sorgu odası: tünelin mumu elde kalmaz
	_build_capture_room()
	for l in _tunnel_lights:
		(l as OmniLight3D).light_energy = 0.0
	await hud.card([[tr("UI_CH21_CAPTURE"), 26, Color("f2e6c9")]], 2.4)
	hud.clear_card()
	player.eye_height = Player.EYE
	player.global_position = CAP + Vector3(-0.4, 0.05, 1.0)
	grant.visible = true
	grant.global_position = CAP + Vector3(0.5, 0, 1.3)      # Tolga'nın sağında, masanın önünde
	grant.look_target = kasim
	await _w(0.4)
	_bind_kasim()
	kasim.look_target = player
	player.face(kasim.global_position + Vector3(0, 1.1, 0))
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_NIHAT", "D21_N_CAP")
	if _captive:
		# Esir tercüman: Grant ona da güvenmez; Kasım onu Blakherna'dan tanır
		await hud.say("SPK_GRANT", "D21_G_CAP1_CAPTIVE")
		await hud.say("SPK_KASIM", "D21_K_CAPTIVE")
		await hud.say("SPK_TOLGA", "D21_T_CAPTIVE_K")
	else:
		await hud.say("SPK_GRANT", "D21_G_CAP1")
	var fight_v := GameState.autotest_variant == "fight"
	# 1. tur: tehdit
	await hud.say("SPK_GRANT", "D21_G_Q1")
	var a1 := await hud.choose(["UI_C21_Q1_A", "UI_C21_Q1_B", "UI_C21_Q1_C"], 0.0, 0 if fight_v else 1)
	match a1:
		1:
			_trust += 1
			await hud.say("SPK_TOLGA", "D21_T_Q1_B")
			await hud.say("SPK_KASIM", "D21_K_B1_CAPTIVE" if _captive else "D21_K_B1")      # tutsakta onu zaten tanıdı
			await hud.say("SPK_TOLGA", "D21_T_B1")
		2:
			_trust += 1
			await hud.say("SPK_TOLGA", "D21_T_Q1_C")
			await hud.say("SPK_KASIM", "D21_K_C1")
		_:
			await hud.say("SPK_TOLGA", "D21_T_Q1_A")
			await hud.say("SPK_KASIM", "D21_K_A1")
	# Tüneldeki gece: Mirko ona anlatmış
	match _tunnel_way:
		"leb":
			_trust += 1
			await hud.say("SPK_KASIM", "D21_K_MIRKO_LEB")
		"hush":
			_trust += 1
			await hud.say("SPK_KASIM", "D21_K_MIRKO_HUSH")
		_:
			await hud.say("SPK_KASIM", "D21_K_FIRE")
	# 2. tur: kızgın demir
	await hud.say("SPK_GRANT", "D21_G_Q2")
	var a2 := await hud.choose(["UI_C21_Q2_A", "UI_C21_Q2_B"], 0.0, 0 if fight_v else 1)
	if a2 == 1:
		_trust += 1
		await hud.say("SPK_TOLGA", "D21_T_Q2_B")
		await hud.say("SPK_KASIM", "D21_K_B2")
	else:
		await hud.say("SPK_TOLGA", "D21_T_Q2_A")
		await hud.say("SPK_KASIM", "D21_K_A2")
	if _trust >= 2:
		_talk = "talk"
		await hud.say("SPK_TOLGA", "D21_T_PROMISE")
		await hud.say("SPK_GRANT", "D21_G_PROMISE")
		kasim.emote("nod")
		await hud.say("SPK_KASIM", "D21_K_TELL")
		await hud.say("SPK_NIHAT", "D21_N_TALK")
	else:
		_talk = "iron"
		await hud.say("SPK_GRANT", "D21_G_TAKE")
		# Askerler onu kapıya götürür; kapı kapanır. Ekranda gösterilmez: kararır, Tolga dışarıda bekler.
		kasim.look_target = null
		for r in _ropes:
			r.visible = false            # ipler çözülür, kolları arkada bağlı kalır
		# Ayağa kaldırılır: oturuş bırakılır, kollar arkada bağlı kalır
		if kasim.rig:
			kasim.rig.lock = maxi(0, kasim.rig.lock - 1)
		kasim.set_activity("")
		kasim.position.y = CAP.y
		kasim.position.z += 0.45        # taburenin önüne kalkar (taburenin içinde ayakta kalmasın: VISAUDIT sunk)
		await _w(0.4)
		# Ayakta, eli arkada bağlı yürür (oturuş yeniden kuruluyor, oturur pozda havada kayıyordu)
		if kasim.rig:
			kasim.rig.lock = 0
			kasim.rig.body.position.y = 0.0
		kasim.set_activity("hands_behind")
		# Kapıdaki iki asker gelip kollarından tutar, onu kapıya birlikte götürürler (kendi kendine kayıyordu)
		for k in _door_guards.size():
			var gd: Person = _door_guards[k]
			if is_instance_valid(gd):
				Stage.approach(gd, kasim.global_position, 0.7, 2.0, gd.global_transform.basis.x * (0.5 if k == 0 else -0.5))
		await _w(0.9)
		for gd: Person in _door_guards:
			if is_instance_valid(gd):
				Stage.reach(gd, kasim.global_position + Vector3(0, 1.2, 0), 1.2)
		var drag := create_tween().set_parallel()
		var door := CAP + Vector3(-1.8, 0, -3.0)
		drag.tween_property(kasim, "global_position", door, _d(2.2))
		for k in _door_guards.size():
			if is_instance_valid(_door_guards[k]):
				drag.tween_property(_door_guards[k], "global_position", door + Vector3(-0.6 if k == 0 else 0.6, 0, 0.3), _d(2.2))
		await _w(1.4)
		await hud.fade_to(1.0, 0.8)
		Audio.sfx("door_metal", -6.0, 0.6)
		kasim.visible = false
		await _w(1.2)
		await hud.say("SPK_TOLGA", "D21_T_WAIT")
		grant.global_position = CAP + Vector3(0.6, 0, 0.0)
		grant.look_target = player
		player.face(grant.global_position + Vector3(0, 1.5, 0))
		await hud.fade_to(0.0, 1.0)
		await hud.say("SPK_GRANT", "D21_G_MAP")
		await hud.say("SPK_NIHAT", "D21_N_TORTURE")


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


const MUM_HALKA := Vector3(0.095, 0.0, 0.0)      # mumluğun parmak halkası (model uzayı)
const MUM_ALEV := Vector2(0.05, 0.1)             # alevin eni ve boyu (_candle uzayı)

## Tolga'nın mumu: sol elde, küçük pirinç tabakta (eskiden kameraya yapışık havada duruyordu); alev titrer, ışığı yakını
## aydınlatır. Sağ elde eşya kalır.
func _give_candle() -> void:
	_candle = Node3D.new()
	_candle.position = Vector3(-0.22, -0.26, -0.55)
	player.free_hold = Vector3(-0.22, -0.29, -0.55)
	_candle.scale = Vector3.ONE * 0.7
	player.camera.add_child(_candle)
	Props.cyl(_candle, 0.07, 0.015, Vector3.ZERO, Color("b8903a"), Vector3.ZERO, 10)
	Props.cyl(_candle, 0.022, 0.12, Vector3(0, 0.065, 0), Color("f0e6c8"), Vector3.ZERO, 8)
	_candle_flame = Flame.tongue(_candle, Vector3(0, 0.112, 0), MUM_ALEV.x, MUM_ALEV.y)      # parlak yumurtaydı: titreyen mum alevi
	_candle_flame.material_override = Flame.mat("flame", 2.2, Color("fff6cc"), Color("ffa634"))
	_candle_light = OmniLight3D.new()
	_candle_light.position = Vector3(0, 0.2, 0)
	_candle_light.light_color = Color("ffb868")
	_candle_light.light_energy = 1.2
	_candle_light.omni_range = 4.5
	_candle.add_child(_candle_light)
	Props.strip_outlines(_candle)
	# G38: pirinç mumluk; parmak halkası sol yumrukta, alev ve ışık aynı düğümler
	_candle_flame.name = "Alev"
	if EsyaModel.k38_el(_candle, "mum_tabagi", Transform3D.IDENTITY, {"keep": ["Alev"]}) != null:
		player.sol_tut(_candle.transform * MUM_HALKA)


## Mum söner, elden kalkar (tünelden çıkınca). Eskiden bölüm sonuna dek elde kalıyordu: 23 Mayıs'ın sorgu odasında da
## Tolga tüneldeki mumu tutuyordu (HELDAUDIT).
func _drop_candle() -> void:
	if is_instance_valid(_candle):
		_candle.queue_free()
		player.free_hold = Vector3.INF
	_candle = null
	_candle_light = null
	_candle_flame = null


## Tünelin canlılığı: tavandan damlayan su (ince çizgi damlalar), yerde küçük su birikintileri, yüzün yanında
## sepetler ve kürekler (kazılan toprak), direklerde kandil isi.
func _build_tunnel_life() -> void:
	var drop := SphereMesh.new()
	drop.radius = 0.015
	drop.height = 0.06
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.7, 0.8, 0.9, 0.8)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.metallic = 0.5
	dm.roughness = 0.1
	drop.material = dm
	for z: float in [-3.2, -7.8, -11.4]:
		var d := CPUParticles3D.new()
		d.amount = 3
		d.lifetime = 0.9
		d.mesh = drop
		d.direction = Vector3.DOWN
		d.spread = 0.0
		d.initial_velocity_min = 0.2
		d.initial_velocity_max = 0.4
		d.gravity = Vector3(0, -9.8, 0)
		d.position = TUN + Vector3(0.4 - absf(z) * 0.03, 2.18, z)
		add_child(d)
		d.emitting = true
		var puddle := Props.cyl(self, 0.35, 0.01, TUN + Vector3(0.4 - absf(z) * 0.03, 0.005, z), Color("3a4450"), Vector3.ZERO, 12)
		puddle.material_override = Props.mat(Color("3a4450"), 0.0, false, "", false)
	for i in 2:
		var kp := TUN + Vector3(-0.72, 0.0, -TUN_LEN + 1.6 + i * 0.62)
		if Mutfak.acik():
			Mutfak.toprak_kufe(self, kp, Vector3(0.52, 0.46, 0.52), i * 70.0)
		else:
			Props.cyl(self, 0.22, 0.3, kp + Vector3(-0.08, 0.15, 0), Color("8a6a40"), Vector3.ZERO, 8, 0.26)
	# Duvara yaslı kürek (düz levhaydı)
	if Mutfak.acik():
		preload("res://scripts/level/tahta_kurek.gd").kur(self, TUN + Vector3(0.8, 0.0, -TUN_LEN + 2.2), -90.0, Vector3(-8.5, 0, 0), 1.35)
	else:
		Props.cyl(self, 0.025, 1.3, TUN + Vector3(0.85, 0.65, -TUN_LEN + 2.2), Color("6a4a2c"), Vector3(0, 0, 12), 5)


## Yüzün ardındaki kazı: kazma vuruşu, yüzden ve tavandan toz; Tolga'ya yaklaştıkça yüksek.
func _tap(strong := false) -> void:
	var d := player.global_position.distance_to(_face.global_position)
	Audio.sfx("pick_tap", clampf(-4.0 - d * 1.1, -24.0, 0.0) + (4.0 if strong else 0.0), randf_range(0.85, 1.15))
	var at := _face.global_position + Vector3(randf_range(-0.6, 0.6), 2.1, 0.8)
	Vfx.dust(self, at, 0.25 if not strong else 0.5)
	if d < 6.0:
		player.shake(0.06 if not strong else 0.2)


func _breakthrough() -> void:
	# Tolga kulağını yüze dayar: üç net vuruş, sonra sessizlik
	var lean := create_tween()
	lean.tween_property(player, "global_position", _face.global_position + Vector3(-0.3, 0.05, 1.0), _d(0.8))
	await lean.finished
	player.face(_face.global_position + Vector3(0, 1.3, 0))
	for i in 3:          # "Tık... tık..." sözü yüze bakınca söylendi (iki kez üst üste okunuyordu)
		_tap(true)
		Vfx.dust(self, _face.global_position + Vector3(0.2, 1.3, 0.3), 0.3)
		await _w(0.75)
	await _w(1.1)
	# Çatlak yayılır
	for k in 5:
		var a := randf_range(-60.0, 60.0)
		Props.box(_face, Vector3(0.03, randf_range(0.3, 0.7), 0.02), Vector3(0.2 + randf_range(-0.4, 0.4), 1.3 + randf_range(-0.4, 0.4), 0.21 if not Lagim.acik() else 0.05), Color("1a120c"), Vector3(0, 0, a))
	_tap(true)
	await _w(0.4)
	# Kazma ucu delip çıkar, geri çekilir
	var tip := Node3D.new()
	add_child(tip)
	tip.global_position = _face.global_position + Vector3(0.2, 1.35, -0.2)
	Props.box(tip, Vector3(0.05, 0.06, 0.5), Vector3(0, 0, 0), Color("4a4a50"))
	var poke := create_tween()
	poke.tween_property(tip, "global_position:z", _face.global_position.z + 0.55, _d(0.12))
	Audio.sfx("land_thud", -2.0, 1.4)
	Vfx.dust(self, _face.global_position + Vector3(0.2, 1.35, 0.5), 0.5)
	await poke.finished
	# Delikten kandil ışığı sızar
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffb060")
	glow.light_energy = 0.0
	glow.omni_range = 3.0
	add_child(glow)
	glow.global_position = _face.global_position + Vector3(0.2, 1.35, 0.3)
	var gl := create_tween()
	gl.tween_property(glow, "light_energy", 1.6, _d(0.6))
	await _w(0.7)
	tip.queue_free()
	await _w(0.6)
	# Duvar yıkılır: parçalar yuvarlanıp Tolga'nın ayaklarına dökülür
	Audio.sfx("cave_in", -4.0, 1.3)
	player.shake(0.5)
	_face.visible = false
	for ch in _face.get_children():
		if ch is StaticBody3D:
			ch.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2116
	for k in 14:
		var from := _face.global_position + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.3, 2.0), 0.1)
		var chunk := Lagim.topak(self, Vector3(rng.randf_range(0.2, 0.45), rng.randf_range(0.15, 0.3), rng.randf_range(0.2, 0.4)), from, rng.randf() * 0.25) if Lagim.acik() else Props.box(self, Vector3(rng.randf_range(0.2, 0.45), rng.randf_range(0.15, 0.3), rng.randf_range(0.2, 0.4)), from, Color("5a4430").darkened(rng.randf_range(0.0, 0.3)))
		var to := Vector3(from.x * 0.7 + _face.global_position.x * 0.3, TUN.y + 0.1, _face.global_position.z + rng.randf_range(0.2, 1.6))
		var ft := create_tween().set_parallel()
		ft.tween_property(chunk, "global_position", to, _d(rng.randf_range(0.35, 0.6))).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		ft.tween_property(chunk, "rotation_degrees", Vector3(rng.randf_range(-90, 90), rng.randf_range(-90, 90), rng.randf_range(-90, 90)), _d(0.5))
	for k in 3:
		Vfx.dust(self, _face.global_position + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.5, 1.8), -0.6), 0.55)   # kameranın önünü kapatıyordu
	glow.queue_free()
	# Karşıda madenci: bir elinde kandil (göğüs hizasında kaldırmış), öbüründe kazma
	miner.visible = true
	miner.global_position = TUN + Vector3(0.2, 0, -TUN_LEN - 1.4)
	miner.face_toward(player.global_position)
	if miner.find_child("Lamp", true, false) == null:
		miner.equip("lamp")
		miner.equip("pick")
	if miner.rig:
		miner.rig.lock += 1
		miner._arm_r.rotation = Vector3(-1.05, 0, 0.1)
		miner._elbow_r.rotation = Vector3(-0.9, 0, 0)
	player.face(miner.global_position + Vector3(0, 1.5, 0))
	await _w(1.0)


## "Geri! İkimiz de geri!": oyuncu kendi yürüyerek çekilir (KARAR; yüzü ileri dönükken 7 m geri kaydırılıyordu). Yıkılan yüzün
## ardı kapalı; oyalanan oyuncuyu Grant'in süresi dolunca tünelin gerisinde buluruz. Çekildikten sonra yangına geri dönülmez.
func _geri_cekil(face_z: float) -> void:
	var son := TUN + Vector3(-0.75, 0.05, face_z + 8.0)
	if not GameState.autotest:
		var set_ := Props.solid(self, Vector3(3.0, 2.6, 0.2), TUN + Vector3(0, 1.3, face_z - 0.3), Color.BLACK)
		set_.get_child(0).visible = false
		set_.set_meta("no_climb", true)
		set_.name = "YuzKapali"
		player.frozen = false
		hud.set_objective(tr("UI_OBJ21_BACK"), son + Vector3(0, 1.3, 0))
		var t := 0.0
		while t < 14.0 and player.global_position.z < TUN.z + face_z + 7.6:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			t += get_process_delta_time()
		hud.set_objective("")
		if player.global_position.z >= TUN.z + face_z + 7.6:
			set_.global_position.z = TUN.z + face_z + 6.4
			return
		player.frozen = true
	var back := create_tween()
	back.tween_property(player, "global_position", son, _d(1.6))
	await back.finished
	player.face(TUN + Vector3(0, 1.0, face_z + 2.0))


## Kapatma: iki adam çalı demetleri, biri zift kabı getirir; Grant meşaleyi atar. Ateş büyür, direkler kömürleşir,
## tavan çöker. Tolga girişe geri çekilmiş, yandan izler.
func _seal_with_fire() -> void:
	var face_z := TUN.z - TUN_LEN
	await _geri_cekil(face_z)
	var men: Array[Person] = []
	for i in 2:
		var m := Person.new({"coat": [Color("5a4a3a"), Color("6a5a48")][i], "pants": Color("3a3028"), "hat": "none", "mustache": true,
			"beard": i == 0, "apron": Color("4a3a2a"), "n": 2150 + i})
		m.set_meta("gderi_tip", "biz_isci")      # G25b: kadro modeli tipi
		m.set_meta("no_talk", true)
		m.position = TUN + Vector3(0.55, 0, face_z + 11.5 + i * 0.9)
		m.rotation.y = PI
		add_child(m)
		m.carry("sack" if i == 0 else "basket")
		if Mutfak.acik() and is_instance_valid(m._carried):          # taşınan da yığılan da çalı demeti
			for c in m._carried.get_children():
				if c is Node3D:
					(c as Node3D).visible = false
			Mutfak.esya(m._carried, "ortu_dal_yigini", Vector3(0, -0.14, 0.02), Vector3(0.62, 0.34, 0.36), 0.0, {"doygunluk": 0.6})
		men.append(m)
	# Çalı demetlerini yüze taşırlar, bırakıp dönerler
	for i in 2:
		var go := create_tween()
		go.tween_property(men[i], "global_position", TUN + Vector3(0.45 - i * 0.9, 0, face_z + 1.6 + i * 0.4), _d(4.2 + i * 0.4))
	await _w(4.8)
	var pile := Node3D.new()
	add_child(pile)
	pile.global_position = TUN + Vector3(0, 0, face_z + 0.9)
	for k in 9:      # çalı demetleri (altıgen kütüklerdi): bağlı dal yığını
		var bp := Vector3(-0.8 + (k % 3) * 0.8, (k / 3) * 0.32, -0.3 + (k / 3) * 0.1)
		var ry := randf_range(-20, 20)
		if Mutfak.esya(pile, "ortu_dal_yigini", bp, Vector3(1.25, 0.44, 0.5), ry, {"doygunluk": 0.6}) == null:
			var b := Props.cyl(pile, 0.22, 1.2, bp + Vector3(0, 0.22, 0), Color("7a6a3a"), Vector3(0, 0, 90), 6)
			b.rotation_degrees.y = ry
	Props.cyl(pile, 0.9, 0.02, Vector3(0, 0.01, 0.8), Color("141010"), Vector3.ZERO, 12)     # dökülen zift
	for i in men.size():
		var m := men[i]
		var yuk := m.drop_carry()          # yük bırakılınca kollar da iner (boşluğu kucaklayarak dönüyorlardı)
		if yuk:
			yuk.queue_free()
		var ret := create_tween()
		ret.tween_property(m, "global_position", TUN + Vector3(0.6 - i * 1.1, 0, face_z + 12.5 + i * 0.6), _d(3.8))      # yan yana döner
	await _w(2.4)
	# Grant arkadan, elinde meşaleyle gelir ve atar (oyuncunun önünde birden beliriyordu)
	grant.look_target = null
	if grant.global_position.distance_to(TUN + Vector3(0.6, 0, face_z + 12.4)) > 2.0 and grant.global_position.z < TUN.z + face_z + 9.0:
		grant.visible = false
		grant.global_position = TUN + Vector3(0.62, 0, face_z + 12.4)
		grant.visible = true
	grant.rotation.y = PI
	grant.equip("torch")
	var gel := create_tween()
	gel.tween_property(grant, "global_position", TUN + Vector3(0.62, 0, face_z + 7.2), _d(3.2))
	await gel.finished
	grant.rotation.y = PI
	grant.emote("swing")
	await _w(0.35)
	var elde := grant.find_child("Torch", true, false) as Node3D
	var torch := Node3D.new()
	add_child(torch)
	torch.global_position = elde.global_position if elde else grant.global_position + Vector3(0.3, 1.2, -0.3)
	if elde:
		elde.queue_free()
	if Mutfak.esya(torch, "esya_mesale", Vector3(0, -0.33, 0), Vector3(0.15, 0.66, 0.15)) == null:
		Props.cyl(torch, 0.03, 0.6, Vector3.ZERO, Color("5a3a22"), Vector3.ZERO, 5)
	Flame.add(torch, Vector3(0, 0.27, 0), 0.24, 0.44, 0.9)      # parlak top yerine dalgalı alev
	var tl := OmniLight3D.new()
	tl.light_color = Color("ff9a40")
	tl.light_energy = 2.0
	tl.omni_range = 6.0
	tl.position = Vector3(0, 0.4, 0)
	torch.add_child(tl)
	Audio.sfx("whoosh_fly", -6.0, 0.8)
	var throw := create_tween()
	var p0 := torch.global_position
	var p1 := pile.global_position + Vector3(0, 0.6, 0)
	throw.tween_method(func(k: float):
		torch.global_position = p0.lerp(p1, k) + Vector3(0, sin(k * PI) * 0.8, 0)
		torch.rotation.x = k * 8.0, 0.0, 1.0, _d(0.9))
	await throw.finished
	torch.queue_free()
	# Ateş: zift tutuşur, alevler çalıyı sarar, is tavanda Tolga'ya doğru yayılır
	Audio.sfx("fuse_burn", -2.0, 0.7)
	var fire := Vfx.fire(self, pile.global_position + Vector3(0, 0.2, 0), 1.0, Vector3(0, 0, 0.9))
	fire.scale = Vector3.ONE * 0.2
	var grow := create_tween()
	grow.tween_property(fire, "scale", Vector3.ONE * 1.35, _d(3.0)).set_ease(Tween.EASE_OUT)
	var roar := AudioStreamPlayer3D.new()
	var st := (load("res://assets/audio/sfx/fire_crackle.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	st.loop = true
	roar.stream = st
	roar.unit_size = 6.0
	roar.bus = "SFX"
	fire.add_child(roar)
	roar.play()
	for l in _tunnel_lights:
		(l as OmniLight3D).light_energy = 0.4
	await _w(3.2)
	# Direkler kömürleşir, çatırdar
	var char_mat := Props.mat(Color("1e1612"), 0.0, false, "", false)
	var l21 := get_node_or_null("Lagim21")
	for n in get_children() + (l21.find_children("*", "MeshInstance3D", true, false) if l21 else []):
		if n is MeshInstance3D and (n as MeshInstance3D).global_position.z < TUN.z - TUN_LEN + 5.0 and absf((n as MeshInstance3D).global_position.x - TUN.x) < 1.3 \
				and (n as MeshInstance3D).global_position.y > TUN.y and (n as MeshInstance3D).global_position.y < TUN.y + 2.4 and (n as MeshInstance3D).mesh is CylinderMesh:
			(n as MeshInstance3D).material_override = char_mat
	Audio.sfx("land_thud", -6.0, 0.6)
	player.shake(0.2)
	await _w(1.6)
	# Tavan çöker: toprak ve kalas yüzü doldurur
	Audio.sfx("cave_in", 0.0)
	player.shake(0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2117
	for k in 22:
		var from := TUN + Vector3(rng.randf_range(-1.1, 1.1), 2.2, face_z + rng.randf_range(0.2, 4.5))
		var chunk := Lagim.topak(self, Vector3(rng.randf_range(0.4, 0.9), rng.randf_range(0.3, 0.6), rng.randf_range(0.4, 0.9)), from, rng.randf_range(0.0, 0.35)) if Lagim.acik() \
			else Props.box(self, Vector3(rng.randf_range(0.4, 0.9), rng.randf_range(0.3, 0.6), rng.randf_range(0.4, 0.9)), from, Color("4a3828").darkened(rng.randf_range(0.0, 0.35)))
		var to := Vector3(from.x, TUN.y + rng.randf_range(0.2, 1.8) * (1.0 - (from.z - face_z) / 5.0), from.z)
		var ct := create_tween().set_parallel()
		ct.tween_property(chunk, "global_position", to, _d(rng.randf_range(0.3, 0.7))).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		ct.tween_property(chunk, "rotation_degrees", Vector3(rng.randf_range(-40, 40), rng.randf_range(-40, 40), rng.randf_range(-40, 40)), _d(0.6))
	for k in 5:
		Vfx.dust(self, TUN + Vector3(rng.randf_range(-0.8, 0.8), 1.2, face_z + 1.0 + k * 0.9), 1.4)
	var shrink := create_tween()
	shrink.tween_property(fire, "scale", Vector3.ONE * 0.25, _d(1.5))
	shrink.tween_property(roar, "volume_db", -30.0, _d(1.5))
	await shrink.finished
	fire.queue_free()
	# Moloz tüter
	Vfx.smolder(self, TUN + Vector3(0, 0.4, face_z + 2.0), 0.6)
	await _w(1.0)


func _process(delta: float) -> void:
	_t += delta
	for bw in bowls:
		var s: float = bw["strength"]
		var r: MeshInstance3D = bw["ripple"]
		var k := fmod(_t * (0.8 + s * 2.2), 1.0)
		var en := minf(0.4 + k * 2.2 * (0.3 + s), 2.95)      # çanağın içinde kalır
		r.scale = Vector3(en, 0.45, en)
		(bw["water"] as Node3D).position.y = (0.166 if Mutfak.acik() else 0.115) + sin(_t * 30.0) * 0.004 * s
	if phase in ["bowls", "found"]:          # "Telefonun da titriyor" denirken çizgi donuk kalıyordu
		var d := Vector2(player.global_position.x - MINE.x, player.global_position.z - MINE.z).length()
		_heat = lerpf(_heat, clampf(1.0 - d / 14.0, 0.0, 1.0), delta * 3.0)
		_meter.queue_redraw()
	if phase in ["tunnel"]:
		for i in _tunnel_lights.size():
			(_tunnel_lights[i] as OmniLight3D).light_energy = 0.7 + sin(_t * 7.0 + i) * 0.1       # mum yakını aydınlatsın; tünel baştan sona aydınlıktı
	if phase == "bowls" and not player.frozen and not GameState.autotest and not hud.line_open:
		_bos_t += delta
		if _bos_t > BOS_SN:          # hiç kap konmazsa Grant yeri kendi kulağıyla bulur (21.2)
			found = true
			phase = "found"
			hud.set_prompt("")
	if _candle_light:
		# Mum titrer; yüze yaklaştıkça (hava azaldıkça) alev küçülür ve söner gibi olur
		var d := player.global_position.distance_to(_face.global_position) if _face else 10.0
		var air := clampf(d / 10.0, 0.35, 1.0)
		var flick := 0.85 + sin(_t * 23.0) * 0.08 + sin(_t * 37.0) * 0.06 + randf() * 0.05
		_candle_light.light_energy = 1.25 * air * flick
		_candle_flame.scale = Vector3(MUM_ALEV.x, MUM_ALEV.y * air * flick, MUM_ALEV.x)
	if _taps_on:
		_tap_t -= delta
		if _tap_t <= 0.0:
			_tap_t = randf_range(1.2, 2.2)
			_tap()


func _draw_meter() -> void:
	var vs := _meter.size
	var lift := hud.minimap.size.y + 36.0 if hud.minimap and hud.minimap.visible else 110.0    # haritanın üstünde
	var r := Rect2(Vector2(vs.x - 330, vs.y - lift - 130), Vector2(300, 120))
	_meter.draw_rect(r, Color(0.05, 0.06, 0.08, 0.85))
	_meter.draw_rect(r, Color("7fd3ff"), false, 2.0)
	_meter.draw_string(ThemeDB.fallback_font, r.position + Vector2(10, 22), tr("UI_CH21_APP"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7fd3ff"))
	var pts := PackedVector2Array()
	for i in 60:
		var x := r.position.x + 10 + i * 4.7
		var amp := 4.0 + _heat * 34.0
		var y := r.position.y + 70 + sin(_t * 18.0 + i * 0.9) * amp * (0.4 + 0.6 * sin(i * 0.37 + _t * 3.0))
		pts.append(Vector2(x, y))
	_meter.draw_polyline(pts, Color("5fcf6a").lerp(Color("ff5a4a"), _heat), 2.0)
	_meter.draw_rect(Rect2(r.position + Vector2(10, 100), Vector2(280 * _heat, 8)), Color("ff9a4a"))


func _unhandled_input(event: InputEvent) -> void:
	# Kabı toprağa koymak: bakılan bir şey yokken E
	if phase == "bowls" and event.is_action_pressed("interact") and player.focus_id == "" and not player.frozen:
		var fwd := -player.global_transform.basis.z
		fwd.y = 0.0
		_place_bowl(player.global_position + fwd.normalized() * 0.9)
		get_viewport().set_input_as_handled()


func _auto_bowls() -> void:
	await get_tree().create_timer(0.3, false).timeout
	if GameState.autotest_variant in ["grant", "thermos", "ear"]:
		for p: Vector3 in ([Vector3(8, 0, 4), Vector3(10, 0, 2), Vector3(6, 0, 10), Vector3(12, 0, 8)] if sur.eski_mi else KAPLAR_TEST_YENI):
			_place_bowl(p)
		if GameState.autotest_variant == "ear":
			_place_bowl(MINE + Vector3(0.6, 0, -0.4))      # kulağın kabı: dört kap ıskaladı, beşincisi bulur
	else:
		_place_bowl(Vector3(2, 0, 4) if sur.eski_mi else KAP_TEST_YENI)
		_place_bowl(MINE + Vector3(1.2, 0, 0.5))


func _on_focus(id: String) -> void:
	hud.set_prompt(tr("UI_PROMPT21_FACE") if id == "face" and phase == "tunnel" else "")


func _on_interact(id: String) -> void:
	if id == "face" and phase == "tunnel":
		phase = "breach"
		Audio.sfx("timer_tick", -6.0, 0.6)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(21, _outcome)
	await Siege.show_page(hud, 21)
	await hud.fade_to(1.0, 0.8)
	_drop_candle()
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(21)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW21_TITLE")
	c.nodes = [
		{"id": "bowls", "key": "FLOW21_BOWLS", "pos": Vector2(0.5, 0.15)},
		{"id": "21.1", "key": "FLOW_21_1", "pos": Vector2(0.3, 0.27), "outcome": true},
		{"id": "21.2", "key": "FLOW_21_2", "pos": Vector2(0.7, 0.27), "outcome": true},
		{"id": "tunnel", "key": "FLOW21_TUNNEL", "pos": Vector2(0.5, 0.39)},
		{"id": "peace", "key": "FLOW21_PEACE", "pos": Vector2(0.3, 0.51)},
		{"id": "fight", "key": "FLOW21_FIGHT", "pos": Vector2(0.7, 0.51)},
		{"id": "capture", "key": "FLOW21_CAPTURE", "pos": Vector2(0.5, 0.63)},
		{"id": "talk", "key": "FLOW21_TALK", "pos": Vector2(0.3, 0.75)},
		{"id": "iron", "key": "FLOW21_IRON", "pos": Vector2(0.7, 0.75)},
	]
	c.edges = [["bowls", "21.1"], ["bowls", "21.2"], ["21.1", "tunnel"], ["21.2", "tunnel"], ["tunnel", "peace"], ["tunnel", "fight"],
		["peace", "capture"], ["fight", "capture"], ["capture", "talk"], ["capture", "iron"]]
	for k in ["bowls", "tunnel", _outcome, "fight" if _tunnel_way == "fight" else "peace", "capture", _talk]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH21_STATS") % [_bowls_used(), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "21.1", "grant": "21.2", "fight": "21.1", "thermos": "21.1", "ear": "21.1", "captive": "21.1"}.get(v, "21.1")
	var exp_talk := "iron" if v == "fight" else "talk"
	var exp_way := "fight" if v == "fight" else ("leb" if "chickpeas" in GameState.bag else "hush")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("21", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and _talk == exp_talk and _tunnel_way == exp_way \
		and tr(String(page.get("note", ""))) != String(page.get("note", ""))
	# termos: dört kap ıskalar, kapak lağımı bulur (çantada termos yoksa kaplar biter, Grant bulur)
	ok = ok and _thermos_used == (v == "thermos") and _ear == (v == "ear")
	# Esir sayfası: Osmanlı sırasının numarası, dosyada "esir"; sonra Büro geri alır → 22o (Osmanlı)
	var nxt := ""
	if v == "captive":
		ok = ok and _captive and page.get("captive", false) and Siege.number("res://scenes/chapter21.tscn") == Siege.number_of(21, "O")
		nxt = Siege.next_path(21)
		ok = ok and nxt == "res://scenes/chapter22o.tscn" and Siege.side() == "O" and int(GameState.flags.get("siege_detour_back", 0)) == 22
	else:
		ok = ok and not _captive and not page.get("captive", false)
	if not ok:
		printerr("AUTOTEST: beklenen %s/%s/%s, gelen %s/%s/%s (sayfa=%s)" % [expected, exp_way, exp_talk, _outcome, _tunnel_way, _talk, page])
	print("AUTOTEST %s chapter=21 variant=%s outcome=%s bowls=%d tunnel=%s talk=%s trust=%d captive=%s next=%s sur=%s" % ["PASS" if ok else "FAIL", v,
		_outcome, _bowls_used(), _tunnel_way, _talk, _trust, _captive, nxt.get_file(), "eski" if sur.eski_mi else "yeni"])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	phase = "bowls"
	_meter.visible = true
	_place_bowl(Vector3(-5.0, 0, 6.0))
	_place_bowl(MINE + Vector3(3.5, 0, 0.0))
	player.global_position = MINE + Vector3(4.2, 0.05, 2.4)
	await get_tree().create_timer(0.8, false).timeout
	player.face(MINE + Vector3(3.5, 0.0, 0.0))
	_heat = 0.7
	await _shot("c21_01_bowls.png")
	_meter.visible = false
	phase = "shots"
	player.global_position = TUN + Vector3(0, 0.05, -TUN_LEN + 1.6)
	var e := walls.env.environment
	e.ambient_light_color = Color("5a3a24")
	e.ambient_light_energy = 0.2
	walls.moon.light_energy = 0.0
	_face.visible = false
	miner.visible = true
	miner.global_position = TUN + Vector3(0.2, 0, -TUN_LEN - 1.4)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.3, 1.3, 0.4)
	lamp.light_color = Color("ffb060")
	lamp.light_energy = 1.6
	lamp.omni_range = 5.0
	miner.add_child(lamp)
	miner.face_toward(player.global_position)
	await get_tree().create_timer(0.4, false).timeout
	player.face(miner.global_position + Vector3(0, 1.5, 0))
	await _shot("c21_02_miner.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = TUN + Vector3(0.7, 1.5, -TUN_LEN + 3.0)
	cv.look_at(miner.global_position + Vector3(0, 1.3, 0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot("c21_cover.png")
	get_tree().quit()


# ================================================================ yürüyüş ve kare kanıtı (=yuru, =kare; TAŞIMA-2)

## Gerçek Player botu bölümün ana döngüsünü yürür: doğuş → Grant → 1. kap (uzak, gerçek etkileşim tuşuyla toprağa) →
## lağımın üstü (2. kap: bulur) → tespit yeri (bulunan kabın önü). =kare: bacaklar ışınlanır, altı an kaydedilir
## (--dialogshots=<klasör>), sonra tünelin içi. Satır: TASIMA21YURU bacak=… sure=… yol=… takilma=… dusme=… kap=… ;
## son satır TASIMA21YURU OZET … ; =kare: TASIMA21KARE <dosya>.
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "sure": 0.0, "yol": 0.0, "kap_yok": 0}
var _kare_n := 0


func _yuru() -> void:
	Engine.time_scale = 1.0
	var kare := GameState.autotest_variant == "kare"
	hud.set_fade(0.0)
	player.global_position = Vector3(-2.0, 0.05, 5.0) if sur.eski_mi else OYUNCU_YENI
	player.show_remote(true)
	player.hold_now("phone")
	for i in 10:
		await get_tree().physics_frame
	var kap_a: Vector3 = Vector3(2, 0, 4) if sur.eski_mi else KAP_TEST_YENI
	var kap_b: Vector3 = MINE + Vector3(1.2, 0, 0.5)
	var g := grant.global_position
	print("TASIMA21YURU set=%s dogus=%s grant=%s kap_a=%s lagim=%s" % ["eski" if sur.eski_mi else "yeni", player.global_position, g, kap_a, MINE])
	if kare:
		player.face(g + Vector3(0, 1.5, 0))
		await _kare("acilis_grant")
	phase = "bowls"
	_meter.visible = true
	player.frozen = false
	await _yb("dogus_grant", g + (player.global_position - g).normalized() * 1.6, g + Vector3(0, 1.5, 0), false)
	await _yb("grant_kap1", kap_a, Vector3.INF, true)
	if kare:
		player.face(MINE + Vector3(0, 0.2, 0))
		await _kare("kap1_peribolos")
	await _yb("kap1_lagim", kap_b, Vector3.INF, true)
	if kare:
		# kabın 2,4 m gerisinden (dibinden bakınca kadrajı kabın tepesi dolduruyordu)
		var geri := player.global_position
		var yon := player.global_position - MINE
		yon.y = 0.0
		player.global_position = MINE + yon.normalized() * 2.4 + Vector3(0, 0.05, 0)
		player.face(MINE + Vector3(0, 0.6, 0))
		await _kare("lagim_kap")
		player.global_position = geri
	var best: Vector3 = MINE
	for bw in bowls:
		if float(bw["strength"]) > 0.0 and (bw["node"] as Node3D).global_position.distance_to(MINE) < FOUND_R:
			best = (bw["node"] as Node3D).global_position
	await _yb("lagim_tespit", best + Vector3(-1.6, 0, 1.2), best, false)
	if kare:
		await _kare("tespit")
		# peribolos boyunca gediğe (onarılmış barikat) ve sur yoluna
		player.global_position = Vector3(-14.0, 0.05, 9.0)
		player.face(Vector3(0, 2.0, 12.0))
		await _kare("peribolos_gedik")
		player.global_position = TUN + Vector3(0, 0.05, 1.5)
		player.face(TUN + Vector3(0, 1.2, -TUN_LEN))
		await _kare("tunel")
		print("TASIMA21KARE BITTI")
		get_tree().quit(0)
		return
	print("TASIMA21YURU OZET set=%s bacak=%d takilma=%d dusme=%d kap_yok=%d sure=%.1f yol=%.1f bulundu=%s kap=%d" % ["eski" if sur.eski_mi else "yeni",
		_yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["kap_yok"], _yz["sure"], _yz["yol"], found, _bowls_used()])
	get_tree().quit(0)


## Tek bacak: hedefe yürü (gerçek ileri tuşu), varınca istenirse kabı GERÇEK etkileşim tuşuyla koy (kap hedefin 0,9 m önüne
## düşer: bot hedefin 0,9 m gerisinde durur). =kare: ışınlanır.
func _yb(ad: String, hedef: Vector3, bak: Vector3, kap: bool) -> void:
	var to := hedef
	if kap:
		var d := hedef - player.global_position
		d.y = 0.0
		to = hedef - d.normalized() * 0.9
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	if GameState.autotest_variant == "kare":
		var yon := to - player.global_position
		yon.y = 0.0
		player.global_position = Vector3(to.x, player.global_position.y, to.z)
		player.face(player.global_position + yon.normalized() * 3.0 + Vector3(0, 1.4, 0))
	else:
		while t < 60.0:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if player.velocity.y < -7.0:
				dus += 1
			var dd := Vector2(p.x - to.x, p.z - to.z).length()
			if dd < best - 0.3:
				best = dd
				iz = t
			if dd < 0.5:
				break
			if t - iz > 8.0:
				takil += 1
				break
		Input.action_release("move_forward")
	for k in 4:
		await get_tree().physics_frame
	var once := bowls.size()
	if kap:
		var yon2 := hedef - player.global_position
		player.face(player.global_position + Vector3(yon2.x, 0, yon2.z).normalized() * 3.0 + Vector3(0, 0.2, 0))
		for k in 4:
			await get_tree().physics_frame
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
		for k in 3:
			await get_tree().physics_frame
		var ev2 := InputEventAction.new()
		ev2.action = "interact"
		ev2.pressed = false
		Input.parse_input_event(ev2)
		for k in 6:
			await get_tree().physics_frame
		if bowls.size() == once:
			_yz["kap_yok"] += 1
	elif bak != Vector3.INF:
		player.face(bak)
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += dus
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA21YURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d kap=%s son=%s" % [ad, t, yol, takil, dus,
		("tamam" if bowls.size() > once else "YOK") if kap else "-", player.global_position.snapped(Vector3.ONE * 0.1)])


func _kare(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 20:
		await get_tree().process_frame
	# bütçe: bu bakışta 10 karenin ortalama çizim çağrısı ve ilkel sayısı (eski ↔ yeni aynı kameradan)
	var dc := 0.0
	var pr := 0.0
	for k in 10:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	if ResourceLoader.exists("res://tests/_ist/tasima5_pik.gd"):      # tests/ pakete girmez: preload bölümü indirilen oyunda derletmiyordu
		load("res://tests/_ist/tasima5_pik.gd").uygula(self)
	await get_tree().process_frame
	if ResourceLoader.exists("res://tests/_ist/tasima5_pik.gd"):
		load("res://tests/_ist/tasima5_pik.gd").yaz(self, ad)      # --pik5=x,y;… (TAŞIMA-5 sondası; argümansız hiçbir şey yapmaz)
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA21KARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 10.0, pr / 10.0, "eski" if sur.eski_mi else "yeni"])
