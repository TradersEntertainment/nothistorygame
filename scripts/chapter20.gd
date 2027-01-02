extends Node3D
## Bölüm 20 — Gedik (Tolga · 7 Mayıs 1453 gecesi, Mesoteichion). docs/SIEGE.md §3.
##
## Gündüz Urban'ın topu dış surda gedik açar; savunucular her gece fıçı, toprak ve kalasla kapatır (Barbaro,
## Kritovoulos). Tolga, Giustiniani'nin emrinde yük taşır: depodan istenen malzemeyi alır, gediğe götürür.
## Büyük top ateşlenmeden önce gözcü bağırır: tahta siperin arkasına geçmeyen devrilir, yükünü düşürür.
## Gecenin ortasında hücum: Tolga okçulara ok sandığı yetiştirir. Şafakta kapanmış gedik tespit edilir.
##   20.1 Gedik şafaktan önce kapandı · 20.2 Kapandı, Tolga koli bandıyla "sağlamlaştırdı" · 20.3 Yarım kaldı,
##   şafakta Giustiniani'nin adamları bitirdi (tarih yine aynı)
## Niko dostsa (niko_friend) taşıyıcıların arasındadır: gece boyunca belli aralıkla gediğe bir yük de o getirir
## (20.1'e, oradan Uzun Bekleyiş'e bir yol daha).
##   --autotest[=tape|late|hit|niko_idle|idle]   (varsayılan: 20.1; *idle: Tolga beş yük getirip yalnız okları taşır)
##   --eskisur[=20]   eski set (LandWalls) — geri dönüş anahtarı (karar 13); anahtarsız: yeni İstanbul kara suru,
##                    Mesoteikhion kesimi (SurSetSahne + bölüm bağdaştırıcısı SurSet; docs/SUR_SOZLESME.md)

const SavasAlani := preload("res://scripts/level/savas_alani.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const NIGHT := 170.0
const ASSAULT_AT := 0.52       # gecenin bu oranında hücum
const ARCHERS := Vector3(-9.0, 0.0, 11.0)
const ARROWS := Vector3(6.2, 0.0, 0.2)
## Yeni sette (iç kule gediğin sağında peribolosa çıkıntı yapar: okçu sırası ve ok sandığı solda). Okçular eskideki yerinde
## (gediğe 9,8 m: gedik düellosu oyuncunun durduğu yerde başlar, okçular 21,8 m uzakken düello peribolosun ortasında
## açılıyordu); ok sandığı depo yanında, iç surun dibinde. Hücumdaki ok koşusu (gedik önü → sandık → okçular) eski 13,0 +
## 18,6 = 31,6 m ↔ yeni 18,1 + 12,0 = 30,1 m (docs/_kanit_ist2_pilot20/rapor.md)
const ARCHERS_YENI := Vector3(-9.0, 0.0, 11.0)
## Giustiniani'nin yeni setteki yeri: sağ siperin önü (bkz. _build)
const GIUST_YENI := Vector3(5.0, 0.0, 9.4)
const Gecit := preload("res://scripts/level/gedik_gecidi.gd")
const ARROWS_YENI := Vector3(-16.0, 0.0, 1.2)
## Bölüm sabiti: true → eski set (geri dönüş; komut satırında --eskisur ile de)
const ESKI_SUR := false
## Yeni sette düello yaklaşması (_yaklasma): 1. dalga teras eteğinden (hendeğin iç yakasının bu kadar ötesi, m; eksi:
## berisi), 2. dalga dolgunun uzak ucundan (hendeğin dış yakasının bu kadar berisi, m); bölükte çıkış aralığı (sn).
## TAŞIMA-6: azaplar barikatın ucundan sonra tekerlekli siperi dolanır (≈ 6 m uzun yol); 1. dalga eskiden dolgunun yakın
## ucundan (+1,0) 2,0 sn arayla çıkıyordu, şimdi teras eteğinden (−2,6) 1,2 sn arayla: dalga süresi taşıma 4'teki gibi.
const YAKLASMA_1_Z := -2.6
const YAKLASMA_1_ARA := 1.2
const YAKLASMA_2_Z := 3.0
const YAKLASMA_2_ARA := 2.5
const NIKO_EVERY := 15.0       # Niko'nun bir yükü (gece 170 sn: dost taşıyıcı yarım gedik kadar getirir)

var walls: LandWalls
## Bölüm bağdaştırıcısı: sette yer soran her şey buradan (eski: LandWalls sabitleri; yeni: SurOyun sorguları)
var sur: SurSet
var _dalga2 := false                       # düellonun 2. dalgası başladı (=kare: dalga2 kareleri)
var _ceset: SurSetSahne.CesetSayac        # autotest: düellocuların zemine göre en derin yeri (tasima4 §3)
var archers_p := ARCHERS
var arrows_p := ARROWS
var player: Player
var hud: Hud
var giust: Person
var _leon: Person              # 36.1: huruçtan dönen Leon (gedikte, oyuncunun solunda)
const LEON_LOOK := {"coat": Color("5a6a7a"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": false}
var phase := "intro"
var _outcome := ""
var _time := NIGHT
var repair := 0
var carrying := ""
var _carry_node: Node3D
const Yuk := preload("res://scripts/level/elde_yuk.gd")
const BarikatYuku := preload("res://scripts/level/barikat_yuku.gd")
var _gun_t := 20.0
var _warn := false
var _knocks := 0
var _assault_done := false
var fight: WallFight
var chaos: SiegeChaos
var assault: Assault
var _arrows_ok := false
var _ok_bitti := false        # ok işi kapandı (verildi ya da süre doldu): hedef bir daha "ok sandığını al" demez
var okcular: Array[Person] = []
var _nisancilar: Array[Node] = []
var _acik := false            # top uyarısında oyuncu açıkta (yazı ve siper işareti yalnız o zaman)
var _taped := false
var _photo := ""
## Gedik düellosu kazanıldı mı (yenilgi: gedik sabaha yetişmez, 20.3)
var _duel_won := true
var cam: TespitCam
var _t := 0.0
## Dost Niko (niko_friend): taşıyıcılardan biri o
var niko: Person
var _niko_t := NIKO_EVERY
var _niko_loads := 0
var _nk_selam := false
var _nk_dendi := false
## Tüfek: gediğe koşan azaplardan vurulmayanlar gedik dövüşüne katılır (en çok 2)
var gun_shots := 0
var gunner_shots := 0
var gunner_dodged := 0
var gun_hits := 0
var _gun_missed := 0


func _ready() -> void:
	if GameState.autotest and GameState.autotest_variant.ends_with("idle"):
		GameState.flags["niko_friend"] = GameState.autotest_variant == "niko_idle"
	GameState.snapshot(20)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.hands_free = true      # açılışta el boş (yayma P6: elde koli bandı/leblebi dikiliyordu); çantadan seçilebilir
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(false)
	hud.set_signal(0)
	hud.chase_music = "tension"
	var t_kur := Time.get_ticks_usec()
	sur = SurSet.sec("20", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		walls = ss
		archers_p = ARCHERS_YENI
		arrows_p = ARROWS_YENI
	if not sur.eski_mi:
		(walls as SurSetSahne).cit_gecidi(Vector2(-3.7, -1.7))      # aşama 4'ün kazık çiti yolu baştan başa kesiyordu
	add_child(walls)
	SavasAlani.hendek.call_deferred(walls)
	if GameState.autotest:
		_ceset = SurSetSahne.ceset_sayac(self, sur)
	var t_set := Time.get_ticks_usec()
	# HIZ 44: hücumda ve gedikteki düelloda ilk kez görünenler
	preload("res://scripts/npc/g_deri.gd").on_yukle(["asker_yeniceri_kirmizi", "osm_sarikli_er", "azap3a", "azap3b", "azap3c", "sipahi"], ["sword", "spathion", "bow", "shield_osm", "shield_biz"])
	_build()
	if GameState.autotest:
		# kurulum ölçümü (karar 12): set (sur + ova + dekor) ve bölümün kendi kurulumu (kişiler, hücum, garnizon)
		print("PILOT20KURULUM sur=%s set_ms=%.0f bolum_ms=%.0f toplam_ms=%.0f" % ["eski" if sur.eski_mi else "yeni",
			(t_set - t_kur) / 1000.0, (Time.get_ticks_usec() - t_set) / 1000.0, (Time.get_ticks_usec() - t_kur) / 1000.0])
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
		return
	if GameState.autotest and GameState.autotest_variant == "butce":
		_butce()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	giust = Person.new({"face": "giustiniani", "coat": Color("8a8e96"), "pants": Color("3a3a40"), "hat": "condottiero",
		"beard": true, "skin": Color("e0b08a")})
	giust.position = sur.on_rubble(sur.gedik() + Vector3(-4.4, 0, -5.4))     # işçilerin ve taşıyıcı şeritlerinin dışında
	if not sur.eski_mi:
		# yeni sette depo ve taşıyıcı şeridi gediğin SOLUNDA: komutan eskideki gibi şeridin karşı yanında (gediğin sağı, iç
		# kulenin önü; işçilerin ve sağ siperin arası). Solda, şeridin 0,7 m yanındayken gedikten bakan oyuncuya taşıyıcılar
		# onu örtüyordu (VISAUDIT personhidden D20_G_ASSAULT / D20_G_DUEL). Doğuştan uzaklığı eskiyle aynı (≈14 m).
		# (TAŞIMA-2) Sağ siperin önü (siper z 10,9–11,6): eski yer gedik önü + (3,6; 1,8) barikatın fıçı sırası kutusunun
		# (aşama 3–4, z 12,0–13,2) içindeydi; kutu görünen katı sayılınca VISAUDIT insolid. Doğuştan 14,8 m.
		giust.position = sur.on_rubble(GIUST_YENI)
	add_child(giust)
	giust.look_target = player
	# Huruçtan dönen Leon (36.1): Giustiniani "gedikte, senin yanında" der; _breach_duel'da oyuncunun solunda durur
	if Siege.outcome(36) == "36.1":
		_leon = Person.new(LEON_LOOK)
		_leon.set_meta("spk", "SPK_LEON")
		_leon.position = sur.on_rubble(sur.gedik() + Vector3(-2.2, 0, -3.6)) if sur.eski_mi else sur.on_rubble(sur.gedik_onu() + Vector3(1.6, 0, -1.0))
		add_child(_leon)
		_leon.look_target = giust
	# Yük taşıyan savunucular: WallFight.add_carriers (aşağıda). Ayrı bir işçi takımı yok: iki takımın yolları
	# kesişiyordu, adamlar birbirinin içinden geçiyordu. Her taşıyıcının kendi şeridi var.
	# Ok sandıkları (hücumda okçulara) ve okçular
	for i in 3:
		var oks := Props.box(self, Vector3(0.9, 0.45, 0.5), arrows_p + Vector3(0, 0.23 + i * 0.46, 0), Color("6a4a2c"))
		Props.make_solid(oks)      # ok sandıkları katı
		# #31: dokusuz kutu ve dört köşeli çubuk oklar (KUTU) yerine açık kapaklı, oklu sandık modeli; katı kutu görünmez kalır
		if EsyaModel.agi_degistir(oks, "esya_ok_sandigi", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 1, 1)}) != null:
			continue
		for k in 5:
			Props.cyl(self, 0.012, 0.8, arrows_p + Vector3(-0.3 + k * 0.15, 0.55 + i * 0.46, 0), Color("c8b894"), Vector3(0, 0, 90), 4)
	Props.interactable(self, "pile_arrows", Vector3(1.2, 1.6, 1.0), arrows_p + Vector3(0, 0.8, 0))
	for i in 3:
		var a := Person.new({"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": i == 1})
		a.set_meta("no_talk", true)
		a.set_meta("gderi_tip", "biz_okcu")      # hedef "okçulara ver" diyor, ellerinde yay yoktu
		a.position = archers_p + Vector3(-1.5 + i * 1.5, 0, 0.6)
		add_child(a)
		a.equip("bow")
		okcular.append(a)
	Props.is_kutusu(self, "archers", Vector3(4.6, 2.4, 1.6), archers_p + Vector3(0, 1.2, 0.2))
	# Garnizon: dış surda ve kule tepelerinde nöbetçiler, iç surda sıra; peribolosun iki ucunda ateş başında
	# dinlenen yedekler (gediğin iş alanından uzak)
	var bos: Array = [Vector2(-10.4, -6.8), Vector2(6.8, 10.4)]
	if not sur.eski_mi:
		var ix := _ic_merdiven_x()
		bos.append(Vector2(ix - 1.2, ix + 1.2))
		bos[0] = Vector2(-12.3, -3.9)     # merdivenden gedik başındaki atış yerine giden yol
		bos.append(Vector2(_kazan_x() - 1.8, _kazan_x() + 1.8))
		_ic_merdiven_kur(ix)
	Garrison.land_walls(self, bos, [Vector2(-32.0, 32.0)], [Vector2(-14.0, 14.0)], 20, 47.0, true, false, false, sur)
	Garrison.sakin_yap(self)      # hücum başlayana dek boşluğa mızrak, taş ve ok atılmaz
	# Gediğin iki yanında, dış surun yürüyüş yolunda kaynar yağ kazanları (hücumda sur dibine dökülür); peribolosta
	# Tolga'yla birlikte gediği onaran ekip: depodan toprak, fıçı, kalas taşıyanlar ve gedikte kazık çakanlar
	fight = WallFight.new()
	fight.sur = sur
	add_child(fight)
	for sx: float in [-1.0, 1.0]:
		fight.add_cauldron(Vector3(_kazan_x() if sx < 0.0 else 8.6, sur.dis_yol_y(), sur.dis_yol_z()), 2040 + int(sx))
	# yeni sette taşıyıcıların varışı teslim yerinin 0,9 m gerisi: şerit, barikatın dibindeki işçilerden ≥1,2 m uzak geçer
	# (0,4'te dış şeritler işçiye 0,8-0,95 m'den sürtüyordu: taşıyıcı işçinin kolunun içinde duruyordu)
	fight.add_carriers(sur.depo() + Vector3(-2.6, 0, 2.6), sur.gedik_onu() + (Vector3.ZERO if sur.eski_mi else Vector3(0, 0, -0.9)), 5, 2050)
	if GameState.flags.get("niko_friend", false):
		niko = fight.swap_carrier(4, Person.new({"face": "niko", "coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hair": Color("2a1e14"),
			"hat": "helm", "mustache": true, "beard": true, "skin": Color("d9a07a")}), "plank")
		niko.set_meta("spk", "SPK_NIKO")
	# yeni sette işçiler barikatın dibinde (gedik önü + 1,1: z 10,9–11,4; fıçı sırası kutusu 12,0'da başlar). Gedik önü + 0,4'te
	# soldakiler depodan gelen taşıyıcı şeridinin üstündeydi: taşıyıcılar onları adım adım barikata itiyordu (VISAUDIT insolid)
	fight.add_builders(sur.gedik() + Vector3(0, 0, -2.6) if sur.eski_mi else sur.gedik_onu() + Vector3(0, 0, 1.1), 4, 2060)
	if not sur.eski_mi:
		# iş başındaki işçi yerinden itilmez (taşıyıcı kalabalığı onu adım adım barikatın kutusuna itiyordu: VISAUDIT insolid
		# z 11,9–12,1); taşıyıcı şeridi onlardan uzak geçer (yukarıda)
		for c in fight.get_children():
			if c is Person and String((c as Person).activity) in ["hammer", "chop"]:
				c.set_meta("no_yield", true)
	fight.set_crew_active(false)
	# Önceki gecelerin bedeli: peribolosta yerde yatan oklanmış savunucular, düşmüş kalkanlar, surdan kopmuş taşlar,
	# kırık kılıçlar, dağılmış kalaslar (oyuncunun depo–gedik yolunu ve okçu sırasını kesmeyen yerlerde)
	var lanes: Array = [[Vector3(-18.0, 0, 4.2), Vector3(-5.0, 0, 4.2), 1.6], [Vector3(8.0, 0, 12.9), Vector3(24.0, 0, 12.9), 0.8]]
	if not sur.eski_mi:
		# yeni peribolos: iç kule (gediğin sağı) ve depo/okçu yolları dışında, sur dibi eteklerinin önünde
		lanes = [[Vector3(-42.0, 0, 6.0), Vector3(-29.0, 0, 6.0), 1.6], [Vector3(14.0, 0, 9.6), Vector3(30.0, 0, 9.6), 0.8]]
	for lane: Array in lanes:
		var bx := BattleExtras.new()
		add_child(bx)
		bx.hit_every = 0.0
		bx.populate(lane[0], lane[1], lane[2], 0, 3, 0, 2000 + int(lane[0].x))
	# Hücum: gece yarısı ovadan gediğe ve surlara koşan, merdiven dayayan ordu (başta gizli; hücumda görünür)
	assault = Assault.new()
	assault.icten = true
	assault.sur = sur
	# yeni sette ordu ova kaydırmasıyla aynı yerde dursun: alan hendeğin uzak yakasına kadar (eski 36 ↔ yeni ova_z0)
	assault.keep = Rect2(-40.0, -10.0, 80.0, 36.0) if sur.eski_mi else Rect2(-40.0, -10.0, 80.0, 36.0 + sur.ova_ofs().z)
	assault.with_defenders = false
	assault.intensity = 0.95       # 7 Mayıs gece hücumu (eskiden 0,7: ova boş görünüyordu)
	add_child(assault)
	assault.build()
	assault.visible = false
	assault.process_mode = Node.PROCESS_MODE_DISABLED
	var rings: Array = [[Vector3(-22.0, 0, 8.5), 5], [Vector3(23.0, 0, 9.0), 5]] if sur.eski_mi else [[Vector3(-33.0, 0, 6.6), 5], [Vector3(24.0, 0, 6.2), 5]]
	for spec in rings:
		walls.lights.append(Garrison.fire_ring(self, spec[0], spec[1], 2000 + int(spec[0].x)))
	if not sur.eski_mi:
		# Gece çalışan depo ve sura çıkılan merdivenin dibi aydınlık: fıçı, ok sandığı ve basamaklar karanlıkta seçilmiyordu
		for m: Vector3 in [Vector3(-14.5, 0, 0.9), Vector3(_ic_merdiven_x() - 1.7, 0, sur.dis_sur_z0() - 1.5)]:
			walls.lights.append(Night.torch(self, m, 2.3))
	# Hücumda sur içi kargaşa: yedekler gediğe ve merdivenlere koşar, halk taş taşır, yaralılar geri (Bölüm 26 gibi).
	# Koşanlar hücumla gelir, püskürtülünce çekilir; yerde yatan yaralılar ve dua edenler baştan beri orada (önceki geceler)
	chaos = SiegeChaos.new()
	chaos.player = player
	chaos.area = sur.peribolos()
	chaos.static_clear_x = 12.0
	chaos.seed = 20
	chaos.n_run = 80
	chaos.n_static = 30
	chaos.start_active = false
	chaos.avoid = [[Vector3(0, 0, 14.0), 5.4], [sur.depo(), 3.0], [arrows_p, 2.2], [archers_p, 3.4], [Vector3(-8.0, 0, 12.2), 1.8],
		[Vector3(8.0, 0, 12.2), 1.8], [sur.dogus(), 1.8], [rings[0][0], 3.0], [rings[1][0], 3.0]]
	if not sur.eski_mi:
		chaos.avoid += sur.peribolos_engelleri()
		for m: Vector3 in sur.siperler():
			chaos.avoid.append([m + Vector3(0, 0, 0.6), 2.0])
		chaos.avoid.append([Vector3(-3.6, 0, 5.0), 3.2])
		chaos.avoid.append([Vector3(2.2, 0, 9.0), 2.2])      # döküntünün üstünde kimse oturmaz, koşmaz
		SavasAlani.yakin_artik(self, Vector3(-3.6, 0, 5.0))      # açılışta oyuncunun önü bomboştu
	chaos.avoid_lines = [[sur.depo(), sur.gedik_onu(), 1.6], [arrows_p, archers_p, 1.4]]
	add_child(chaos)
	if not sur.eski_mi:
		_dokuntu_kur()
	if GameState.autotest and not sur.eski_mi:
		# yerleşim denetimi: set noktaları SurOyun.engeller()'in (kule + etek, merdiven, sur gövdesi, poterna…) dışında mı
		var noktalar := {"depo": sur.depo(), "dogus": sur.dogus(), "ok_sandigi": arrows_p, "okcular": archers_p,
			"siper0": sur.siperler()[0], "siper1": sur.siperler()[1], "giust": giust.position, "ates0": rings[0][0], "ates1": rings[1][0]}
		var kotu := 0
		for ad: String in noktalar:
			if sur.engelde(noktalar[ad]):
				kotu += 1
				print("PILOT20ENGEL %s %s" % [ad, noktalar[ad]])
		print("PILOT20ENGEL OZET nokta=%d engelde=%d" % [noktalar.size(), kotu])


# ================================================================ akış

## Stage.approach için zemin: gedik yamacında moloz yüzeyi.
func _rubble_y(x: float, z: float) -> float:
	return sur.on_rubble(Vector3(x, 0.0, z)).y


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH20_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH20_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.global_position = sur.dogus()
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	if not sur.eski_mi:
		# "Gündüz açılan gedik" denirken gedik kadrajda: doğuştan bakınca tahta siper tam önünü kapatıyordu
		player.global_position = Vector3(-6.8, 0.05, 6.2)
		player.face(sur.gedik() + Vector3(0, 1.2, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Komutan gedikten Tolga'yı karşılamaya iner (14 m öteden "eli boş gelmişsin" diyordu; sahneleme raporu SAYDIST).
	# Nihat konuşurken yürür (beklenmez); yamaçta yürürken moloza gömülmesin diye zemin yüksekliği on_rubble'dan.
	Stage.approach(giust, player.global_position, 2.2, 2.4, Vector3.ZERO, _rubble_y)
	await hud.say("SPK_NIHAT", "D20_N_01")
	await Stage.settle(giust)
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	# Perde II'de tanıştılarsa _KNOWN; tanışmadılarsa ama talimde (42b) ya da huruçta (36b) birlikteydilerse _DRILL
	var g01 := "D20_G_01"
	if GameState.has_met("giustiniani"):
		g01 = "D20_G_01_KNOWN"
	elif Siege.outcome(42) != "" or Siege.outcome(36) != "":
		g01 = "D20_G_01_DRILL"
	# Yalnız Nihat'ın sözü (7 sn) donuk dinlenir; kalan açılış sözleri oyuncu serbestken, ilk yükü taşırken söylenir
	var lines: Array = [["SPK_GIUST", g01], ["SPK_TOLGA", "D20_T_01"], ["SPK_GIUST", "D20_G_02"], ["SPK_GIUST", "D20_G_03"]]
	# Huruçun (36, 9 Nisan) izi: omzunda dönen okçu Leon gedikte; dışarıda kalan Leon'un yeri boş
	match Siege.outcome(36):
		"36.1":
			lines.append(["SPK_GIUST", "D20_G_LEON_OK"])
		"36.2":
			lines.append(["SPK_GIUST", "D20_G_LEON_LOST"])
	Lore.scatter(self, "20")
	player.frozen = false
	# İlk yük sözler sürerken alınabilir ("Al: fıçı" yazıyor, E bir şey yapmıyordu; ilk işe 45 sn vardı). Gece saati ilk
	# yükle ya da sözler bitince başlar
	phase = "giris"
	_update_objective()
	hud.say_chain(lines)
	while hud.chain_busy() and phase == "giris":
		await get_tree().process_frame
	if phase == "giris":
		phase = "work"
	_set_crew(true)
	_update_objective()
	_on_focus(player.focus_id)
	while hud.chain_busy():
		await get_tree().process_frame
	# Komutan sözü bitince gediğin yanındaki yerine döner (taşıyıcı şeridinin üstünde kalıyordu)
	if not sur.eski_mi and phase == "work":
		Stage.approach(giust, sur.on_rubble(GIUST_YENI), 0.0, 1.6, Vector3.ZERO, _rubble_y)
	if niko:
		hud.bark("SPK_NIKO", "D20_NK_01", 3.5)
		_nk_selam = true
	if GameState.autotest:
		_auto()
	while phase in ["work", "assault", "gun", "duel"]:
		await get_tree().process_frame
	await _dawn()
	await _end_chapter()


## Onarım ekibi (taşıyıcılar) giriş konuşmasında görünmez: kameranın önünden geçip konuşanı örtmesinler.
func _set_crew(on: bool) -> void:
	fight.set_crew_active(on)


func needed() -> String:
	if repair < 4:
		return "barrel"
	if repair < 6:
		return "earth"
	return "plank"


var _gun_on := false      # tüfek sahnesinde hedefi GunRange yazar ("ok sandığını al" üstüne yazılıyordu)

func _update_objective() -> void:
	if _gun_on or phase in ["duel", "dawn"]:      # şafakta yarılan barikat "Depodan getir" hedefini geri getiriyordu
		return
	if _warn and _acik and phase == "work":
		var best: Vector3 = sur.siperler()[0]
		for m: Vector3 in sur.siperler():
			if player.global_position.distance_to(m) < player.global_position.distance_to(best):
				best = m
		hud.set_objective(tr("UI_QTE20_COVER"), best + Vector3(0, 1.2, -0.8))
		return
	if phase == "assault":
		if _arrows_ok or _ok_bitti:
			hud.set_objective("")
			return
		hud.set_objective(tr("UI_OBJ20_ARROWS_2") if carrying != "arrows" else tr("UI_OBJ20_ARCHERS"),
			arrows_p + Vector3(0, 1.0, 0) if carrying != "arrows" else archers_p + Vector3(0, 1.6, 0))
		return
	if repair >= LandWalls.STAGES:
		hud.set_objective("")
		return
	var want := tr("UI_ITEM20_" + needed().to_upper())
	# Sıra yük eldeyken değiştiyse (gülle bir sırayı yıktı, Niko bir sıra getirdi) hedef doğru malzemeyi söyler
	if carrying == "" or carrying != needed():
		hud.set_objective(tr("UI_OBJ20_FETCH2" if _dokuntu.has(needed()) and not GameState.autotest else "UI_OBJ20_FETCH") % [want, repair, LandWalls.STAGES], (_yigin(needed())[1] as Vector3) + Vector3(0, 0.7, 0))      # istenen yığının üstünde (deponun ortası, toprak yığını gösteriliyordu)
	else:
		hud.set_objective(tr("UI_OBJ20_BRING") % [tr("UI_ITEM20_" + carrying.to_upper()), repair, LandWalls.STAGES], sur.barikat())


func _process(delta: float) -> void:
	_t += delta
	IcMerdiven.elde_yuk(ic_merdiven, carrying != "")      # iki eli dolu merdivene tutunmaz
	if phase in ["work", "assault", "duel"]:
		Gecit.iceride_tut(player, hud, sur, delta)
	if _duel_on and GameState.autotest and "--sonda6" in OS.get_cmdline_user_args():
		_t6_iz -= delta
		if _t6_iz <= 0.0:
			_t6_iz = 0.25
			var d := get_tree().get_first_node_in_group("active_duel")
			print("SONDA6 t=%.2f p=%s v=%s mod=%s duel=%s ev=%s" % [_t, player.global_position.snapped(Vector3.ONE * 0.1),
				player.velocity.snapped(Vector3.ONE * 0.1), player.move_mode, d != null,
				str(d.get("_bot_home")) if d else "-"])
	if phase != "work" and phase != "assault":
		return
	_time -= delta
	hud.set_chase(tr("UI_CH20_TIME") % _clock(), 1.0 - _time / NIGHT, true, false)    # gece saati: kovalama müziği değil
	if phase == "work":
		if not _assault_done and _time < NIGHT * (1.0 - ASSAULT_AT):
			_start_assault()
			return
		if _assault_done and repair >= LandWalls.STAGES:
			phase = "done"
			return
		_gun_t -= delta
		if hud.chain_busy():
			_gun_t = maxf(_gun_t, 8.0)      # açılış sözleri sürerken top atılmaz (uyarı sözün altında kalırdı)
		if not _warn and _gun_t <= 4.0:
			_warn = true
			hud.bark("SPK_LOOKOUT", "D20_L_WARN_%d" % (randi() % 3 + 1), 3.0)
			Audio.stinger("warn", -9.0)
			Audio.sfx("can_kucuk", 2.5, 1.21)
			BattleExtras.cover_briefly(self, 5.4)      # ekip de çömelir (uyarı yalnız oyuncuya değil), gülle düşünce işine döner
			_acik = false
			# Siper koşusu ağır çekimde: gülle gelene dek zaman yavaşlar (uyarıdan ateşe ~4 sn gerçek, daha uzun hissedilir)
			if _exposed():
				Fx.slowmo(0.55, 2.2, 0.6)
		# Yazı ve siper işareti yalnız açıktayken: depoda güvende duran oyuncuyu vurulma alanına koşturuyordu
		if _warn and _exposed() != _acik:
			_acik = not _acik
			hud.set_qte(tr("UI_QTE20_COVER") if _acik else "")
			_update_objective()
		if _gun_t <= 0.0:
			_fire()
		# Dost Niko kendi şeridinde yük getirir (Tolga'nın getirdiği sırayla: önce fıçı, sonra toprak, sonra kalas)
		if niko and repair < LandWalls.STAGES:
			_niko_t -= delta
			# Sayaç dolduğunda gedikte olsun: hızı kalan süreye uydurulur (yükü yolun ortasındayken sayılıyordu)
			if fight.crew.size() > 4 and fight.crew[4]["node"] == niko:
				fight.crew[4]["speed"] = clampf(fposmod(0.5 - float(fight.crew[4]["t"]), 1.0) / maxf(_niko_t, 0.5), 0.01, 0.08)
			if _niko_t <= 0.0:
				_niko_t = NIKO_EVERY
				repair += 1
				_niko_loads += 1
				_barikat_kur()
				Audio.sfx("cuval", -15.0, 1.04)
				if _nk_selam and not _nk_dendi:      # selamdan sonraki ilk yükte: açılış sözleri sürerken gelen yük bu sözü yutuyordu
					_nk_dendi = true
					hud.bark("SPK_NIKO", "D20_NK_DROP", 3.0)
				_update_objective()
		if repair >= LandWalls.STAGES:
			if _assault_done:
				phase = "done"
			else:
				# Gedik hücumdan önce kapandı: hücum yine gelir (atlanıyordu, şafak gece yarısı çıkıyordu)
				_time = minf(_time, NIGHT * (1.0 - ASSAULT_AT))
	if _time <= 0.0:
		_time = 0.0
		# Hücum (çarpışma) sürerken gece bitse de bölüm yarıda kesilmez: hücum bitince "work"a dönülür, bir sonraki karede biter
		if phase == "work":
			phase = "done"


## Gece saati: 21.00'dan şafağa (05.00) doğru ilerler.
func _clock() -> String:
	var h := 21.0 + (1.0 - _time / NIGHT) * 8.0
	var hh := int(h) % 24
	return "%02d.%02d" % [hh, int(fmod(h, 1.0) * 60.0)]


func _fire() -> void:
	_warn = false
	_acik = false
	_gun_t = randf_range(24.0, 30.0)
	hud.set_qte("")
	walls.fire_flash()
	Audio.sfx_at("sahi", walls.to_global(walls.CANNON), 2.5)
	await get_tree().create_timer(1.1, false).timeout
	var at := sur.gedik() + Vector3(randf_range(-2.5, 2.5), 2.0, 0.6)
	walls.impact(at)
	Audio.sfx_at("gulle_duvar", at, -2.5)
	player.shake(0.5)
	if not phase in ["work", "assault"]:
		return          # gecenin son saniyesindeki gülle şafak konuşmasının üstüne düşüp donuk oyuncuyu deviriyordu
	if repair > 0 and repair < LandWalls.STAGES:
		repair -= 1
		walls.set_repair(repair)
		BarikatYuku.kur(walls, repair)
		hud.bark("SPK_GIUST", "D20_G_LOSS", 2.5)
	if _exposed():
		_knock()
	_update_objective()


## Siperin arkasında mı, depoda mı, gediğe uzak mı?
func _exposed() -> bool:
	var p := player.global_position
	if p.distance_to(sur.gedik()) > 9.0 or p.distance_to(sur.depo()) < 4.5:
		return false
	for m: Vector3 in sur.siperler():
		if absf(p.x - m.x) < 1.5 and p.z < m.z + 0.9 and p.z > m.z - 2.2:
			return false
	return true


func _knock() -> void:
	_knocks += 1
	player.stagger(1.2)
	player.hurt(40.0, sur.gedik() + Vector3(0, 2.0, 30.0))
	Audio.sfx("dus_govde", -5.0)
	if carrying != "":
		_drop(true)
	_time -= 5.0
	hud.bark("SPK_TOLGA", "D20_T_KNOCK_%d" % mini(_knocks, 3), 3.0)


func _start_assault() -> void:
	_assault_done = true
	phase = "assault"
	if _dokuntu.has("barrel"):      # gedikteki dövüşte ayağa takılmaz
		_dokuntu["barrel"].get_node("Kati").queue_free()
	_warn = false
	_acik = false
	hud.set_qte("")
	if carrying != "":
		_drop()
	Audio.sfx("crowd_camp", -2.0)
	# "Hücum!" diye bağıran komutana dönülür (gedikte sendeleyen Tolga'nın arkasından bağırıyordu)
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	hud.say("SPK_GIUST", "D20_G_ASSAULT")
	_update_objective()
	# Ordu görünür: ovadan koşanlar, merdivenler, arkada ateş eden bataryalar
	assault.visible = true
	assault.process_mode = Node.PROCESS_MODE_INHERIT
	Garrison.sakin_yap(self, false)
	chaos.set_active(true)
	var t := 0.0
	var limit := 30.0
	var pour_t := 2.5
	var side := 0
	while not _arrows_ok and t < limit:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		pour_t -= dt
		if pour_t <= 0.0:
			# Kazanlar sırayla gediğin önüne kaynar yağ döker; surdan ok yağar
			pour_t = randf_range(4.0, 6.0)
			var d: Dictionary = fight.cauldrons[side % fight.cauldrons.size()]
			fight.pour(d, Vector3((d["pos"] as Vector3).x, sur.teras_y(), sur.dis_sur_z1() + 2.0), 2)
			# Surun boyunca (eskiden hep gediğin önünde aynı yere); ovadaki okçular da sura atar
			if sur.eski_mi:
				assault.volley(Vector3(randf_range(-30.0, 30.0), 0, randf_range(21.0, 33.0)), 6.0, 22)
			else:
				# yeni: teras ve hendeğin yakın yarısı (eski hendek kuşağının aynı oranı)
				assault.volley(Vector3(randf_range(-30.0, 30.0), sur.teras_y(), randf_range(sur.dis_sur_z1() + 3.0, sur.hendek_z(0.8))), 6.0, 22)
			var wx := randf_range(-30.0, 30.0)
			if absf(wx - sur.gedik().x) > sur.gedik_en() * 0.5 + 1.0 and absf(wx - player.global_position.x) > 4.0:
				assault.volley(Vector3(wx, sur.dis_yol_y(), sur.dis_yol_z()), 3.0, 12, true)
			side += 1
		if randf() < 0.02:
			Gecit.gulle_duser(walls, sur, -12.0, 12.0, 0.5)
	_ok_bitti = true
	_update_objective()
	if not _arrows_ok:
		_gun_missed_ek = 1          # ok atılmadı: bir azap fazladan gediğe varır
		hud.bark("SPK_GIUST", "D20_G_ARROWS_LATE", 3.0)
		if carrying == "arrows":
			_drop()
	for i in 4:
		Gecit.gulle_duser(walls, sur, -10.0, 10.0, 0.7)
		await get_tree().create_timer(0.35, false).timeout
	await _gun_phase()
	_komutan_silahlanir()
	for n in _nisancilar:
		if is_instance_valid(n):
			n.call("dur")
	# Dövüşte gece saati durur (KARAR): uzun süren iki dalga geceyi bitiriyor, "İşe dön!" sözünden hemen sonra şafak söküyordu
	phase = "duel"
	fight.geri_cek(true)
	await _yarik_ac()
	await _breach_duel()
	fight.geri_cek(false)
	phase = "assault"
	if _time > 0.0 and repair < LandWalls.STAGES:
		player.sheathe_blade()      # işe dönülür: kılıç gece boyu ve şafak fotoğrafında elde kalıyordu
		giust.look_target = player
		Stage.approach(giust, player.global_position, 2.2, 3.0, Vector3.ZERO, _rubble_y)      # söz sürerken yanına gelir (8 m öteden konuşuyordu)
		await hud.say("SPK_GIUST", "D20_G_REPELLED")
	# Püskürtüldüler: ordu geri çekilir (ova yine sessiz)
	assault.visible = false
	assault.process_mode = Node.PROCESS_MODE_DISABLED
	Garrison.sakin_yap(self)
	chaos.set_active(false)
	phase = "work"
	_gun_t = 14.0
	_update_objective()


## Komutan dövüşte eli boş, oyuncunun dibinde durmaz: kılıcını çeker, gedik başındaki yerine geçer (rakip öldürmez)
func _komutan_silahlanir() -> void:
	if sur.eski_mi:
		return
	if giust.get_node_or_null("Kilicli") == null:
		var im := Node.new()
		im.name = "Kilicli"
		giust.add_child(im)
		BattleExtras.kilic_ver(giust)
	giust.look_target = null
	await Stage.approach(giust, sur.on_rubble(GIUST_YENI), 0.0, 3.0, Vector3.ZERO, _rubble_y)
	if is_instance_valid(giust) and phase == "duel":
		giust.face_toward(sur.gedik() + Vector3(0, 1.0, 0))
	giust.look_target = player


## Saldırının sonunda iki azap gediği aşıp Tolga'nın önüne düşer: kısa düello (StoryDuel: ölüm yok,
## yenilen kılıcını bırakıp geri çekilir). 7 Mayıs gecesi gedikte göğüs göğüse çarpışma oldu.
func _breach_duel() -> void:
	if carrying != "":
		_drop()
	var p := player.global_position
	if GameState.autotest:
		_t6_sonda("duello_basi", p)
	var to := sur.gedik() - p
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3(0, 0, 1)
	var side := to.cross(Vector3.UP).normalized()
	if _leon and _leon.global_position.distance_to(p) > 3.5:
		_leon_yanina(p)
	var specs := []
	for k in 2:
		specs.append({"pos": p + to * 3.6 + side * (-1.1 + k * 2.2), "blade": "kilij", "shield": k == 1,
			"name": "SPK_AZAP", "look": {"coat": [Color("8a6a4a"), Color("b3262d")][k], "pants": Color("e8e0d0"),
			"hat": "turban", "mustache": true, "beard": k == 0}})
	if sur.eski_mi:
		player.face(giust.global_position + Vector3(0, 1.5, 0))     # komutu veren komutana döner (sonra düello rakibe çevirir)
		await hud.say("SPK_GIUST", "D20_G_DUEL")
	# İki azap, ardından gedikten iki tane daha; iki savunucu yanında çarpışır
	var more := []
	for k in 2:
		var s2: Dictionary = (specs[k] as Dictionary).duplicate(true)
		s2["pos"] = (sur.gedik() + Vector3(-1.4 + k * 2.8, 0, 1.2)) if sur.eski_mi else sur.moloz_sirti() + Vector3(-1.4 + k * 2.8, 0, 0)
		(s2["look"] as Dictionary)["coat"] = [Color("6a4a3a"), Color("8a6a4a")][k]
		more.append(s2)
	# Tüfekle vurulamayan azaplar ikinci dalgaya katılır
	for k in mini(_gun_missed + _gun_missed_ek, 2):
		var s3: Dictionary = (specs[k] as Dictionary).duplicate(true)
		s3["pos"] = (sur.gedik() + Vector3(-0.6 + k * 1.2, 0, 2.2)) if sur.eski_mi else sur.moloz_sirti() + Vector3(-0.6 + k * 1.2, 0, 0.9)
		(s3["look"] as Dictionary)["coat"] = Color("7a5a3a")
		more.append(s3)
	# Gedik ağzında bir tüfekçi: nişan alınca yer değiştir ya da siper al
	# Testte ilk atış erken: bot dalgaları hızlı bitirince tüfekçi hiç ateş etmeden duruyordu
	var gpos := sur.on_rubble(sur.gedik() + Vector3(2.2, 0, 1.4)) if sur.eski_mi else sur.on_rubble(sur.moloz_sirti() + Vector3(2.2, 0, 0.3))
	var gn := Gunner.spawn(self, gpos, player, hud, 3.0 if GameState.autotest else 6.0)
	# Talimin hocası Leon (42) huruçtan döndüyse (36.1) gedikte yanında: ilk bölük gelirken talimi hatırlatır
	var w1 := {"specs": specs, "max_active": 2, "skill": 0.35, "limit": 60.0}
	var talim: bool = Mentor.current() == "leon" and Siege.outcome(36) == "36.1"
	w1["intro"] = func():
		if not sur.eski_mi:
			# "İki tanesi gediği aştı!": söz, ikisi yarıktan girerken; bakış gedikte, oyuncu serbest
			player.frozen = false
			await Gecit.girsin(self, player, sur)
			hud.bark("SPK_GIUST", "D20_G_DUEL", 4.0)
		if talim:
			hud.bark("SPK_LEON", "D20_LN_TALIM", 3.5)
			await get_tree().process_frame
		if _leon:
			_leon_dovus()
	var w2 := {"specs": more, "max_active": 2, "skill": 0.4, "allies": 2, "limit": 60.0,
		"intro": func():
			_dalga2 = true
			# Dövüşün ortasında haykırış (Tolga kılıç sallarken komutana dönmez)
			hud.bark("SPK_GIUST", "D20_G_SECOND", 3.5)
			await get_tree().create_timer(1.5, false).timeout
			if not sur.eski_mi:
				await Gecit.girsin(self, player, sur)}
	if not sur.eski_mi:
		_yaklasma(w1, w2, more.size() - 2)
	_duel_on = true
	var r: Dictionary = await WaveRunner.run(self, hud, player, [w1, w2], "spathion")
	if _gun_missed + _gun_missed_ek > 0:
		print("GUN extra=%d" % mini(_gun_missed + _gun_missed_ek, 2))
	await gn.settle_test()
	gunner_shots += gn.shots
	gunner_dodged += gn.dodged
	gn.stop()
	_duel_won = r["won"]
	if not _duel_won and repair > 0:
		# "Gedik yine açıldı": barikatın üst sırası gerçekten devrilir; kalan gecede yeniden kurulmalı
		repair = maxi(0, repair - 2)
		walls.set_repair(repair)
		BarikatYuku.kur(walls, repair)
		Vfx.dust(self, sur.gedik() + Vector3(0, 1.0, 0), 1.2)
		Audio.sfx("cave_in", -6.0, 1.1)
		_update_objective()
	if GameState.autotest:
		_t6_sonda("duello_sonu", p)
	await hud.say("SPK_TOLGA", "D20_T_DUEL" if _duel_won else "D20_T_LOST")
	await _see_giust(p)     # Giustiniani konuşacak


var _gun_missed_ek := 0       # oklar yetişmediyse ikinci dalgaya katılan azap


## Leon oyuncunun solunda durur (talimdeki yanı)
func _leon_yanina(p: Vector3) -> void:
	var to := sur.gedik() - p
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3(0, 0, 1)
	_leon.position = sur.on_rubble(p - to.cross(Vector3.UP).normalized() * 1.6 - to * 0.4)
	_leon.look_target = player


## Dövüşe kalkan kişinin dövüşçüsü (kişinin kendisi gizlenir, Melee yerine Duelist kurar); yoksa null
func _ayaklanan(kisi: Node3D) -> Duelist:
	for c in get_children():
		if c is Melee:
			for r: Dictionary in (c as Melee)._risen:
				if is_instance_valid(r["src"]) and r["src"] == kisi and is_instance_valid(r["d"]):
					return r["d"]
	return null


## KARAR: "Sol yanın bende" diyen Leon gerçekten dövüşür. Alarmda ayaklanabilsin diye konuşmacı işareti kısa süre kalkar;
## en yakındaki miğferli savunucu olduğu için ilk o kılıç çeker. Adı olan biri olduğu için bu dövüşte ölmez.
func _leon_dovus() -> void:
	_leon.remove_meta("spk")
	var t := 0.0
	while t < 6.0 and is_instance_valid(_leon) and _ayaklanan(_leon) == null:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		t += get_process_delta_time()
	if not is_instance_valid(_leon):
		return
	_leon.set_meta("spk", "SPK_LEON")
	var d := _ayaklanan(_leon)
	if d:
		d.max_hp = 99999.0
		d.hp = d.max_hp


## Ok sandığı okçuların önüne, yere konur ve orada kalır (elden yok oluyordu)
func _sandik_yeri() -> Transform3D:
	var p := archers_p + Vector3(0.1, 0.0, -0.45)
	p.y = _rubble_y(p.x, p.z) + 0.2
	return Transform3D(Basis(Vector3.UP, 0.12), p)


func _sandik_birak(n: Node3D) -> void:
	var cabuk := GameState.autotest and not GameState.pace
	Yuk.indir(player, n, self, _sandik_yeri().origin, cabuk, _sandik_yeri(), true)
	if cabuk:
		return
	await get_tree().create_timer(Yuk.OTURT_SN, false).timeout
	Audio.sfx("sandik", -12.0, 0.96)
	Vfx.dust(self, _sandik_yeri().origin, 0.3)
	var kati := Props.solid(self, Vector3(0.8, 0.4, 0.45), _sandik_yeri().origin, Color.WHITE)
	kati.get_child(0).visible = false


## Oku alan okçular gediğe koşar, barikatın üstünden atar: getirdiğin sandık işe yarar (surun dibinde bekliyorlardı,
## oradan ova görünmez)
func _okcular_gedige() -> void:
	if sur.eski_mi:
		return
	for i in okcular.size():
		var k := okcular[i]
		if is_instance_valid(k):
			_okcu_gedige(k, i, [Vector3(-3.9, 0, 10.9), Vector3(-2.7, 0, 10.3), Vector3(3.3, 0, 10.8)][i])


func _okcu_gedige(k: Person, i: int, yer: Vector3) -> void:
	if not Stage.fast():      # sandıktan sırayla bir avuç ok alır, sonra koşar (sandığa dokunmadan gidiyorlardı)
		await get_tree().create_timer(0.55 + i * 0.4, false).timeout
		if not is_instance_valid(k) or k.get_parent() is Duelist:
			return
		await Stage.reach(k, _sandik_yeri().origin + Vector3((i - 1) * 0.15, 0.25, 0), 0.3)
		if not is_instance_valid(k) or not phase in ["assault", "gun"] or k.get_parent() is Duelist:
			return
	await Stage.approach(k, sur.on_rubble(yer), 0.0, 3.4, Vector3.ZERO, _rubble_y)
	if not is_instance_valid(k) or not phase in ["assault", "gun"] or k.get_parent() is Duelist:
		return
	k.face_toward(Vector3(yer.x, 1.0, sur.hendek_z0()))
	await get_tree().process_frame
	var n: Node = Nisanci.tak(k, player, {"silah": "yay", "dost": [], "pay": 0.0, "yurur": false, "bekle": Vector2(1.4, 2.6),
		"bos": Vector2(12.0, 22.0)})
	_nisancilar.append(n)


## Yeni sette düello azaplarının yaklaşması (TAŞIMA-4, sahibinin kararı: "düello çok kısa olmuş"; 2. dalga medyanı 7,8 sn,
## eski sette 22,7). Eskiden azaplar gedik ağzının hemen ötesinde (Melee.auto_entry, 6–10 m) belirip iki adımda gelirdi.
## Şimdi gerçekten ovadan gelirler: hendek dolgusunu geçer, teras boyunca moloz yamacını tırmanır, sırttan gedikten iner
## (görünür yaklaşma); bölük birlikte değil kademeli katılır (WaveRunner "stagger"), 2. dalgada önce iki azap gelir,
## düşenin yerine sıradaki aynı yoldan koşar ("group"). Tüfekle vurulamayanlar (ek azaplar) zaten gediğe varmıştı: teras
## eteğinden tırmanır. 1. dalga ("iki azap gediği aşıp Tolga'nın önüne düşer"): dolgunun yakın ucundan. Eski sette
## (barikata takılma eski sürenin bir parçasıydı) yol değişmez. Düşman sayısı, dalga sınırı, can, hasar aynı.
## (KUSATMA) Yol artık barikatın ucundan değil, güllenin ortada açtığı yarıktan geçer (level/gedik_gecidi.gd): barikat tamken
## uçta gövde sığacak yer yoktu, azaplar ova yüzünde kalıyor, oyuncu iki dalga boyunca toprağa bakıyordu.
func _yaklasma(w1: Dictionary, w2: Dictionary, ek: int) -> void:
	Gecit.yol(sur, player, w1, [-1.6, 1.6], sur.hendek_z0() + YAKLASMA_1_Z)
	w1["stagger"] = YAKLASMA_1_ARA
	var xler: Array = [-1.8, 1.8]
	var zler: Array = [sur.hendek_z1() - YAKLASMA_2_Z, sur.hendek_z1() - YAKLASMA_2_Z]
	for k in ek:
		xler.append(-0.8 + k * 1.6)
		zler.append(sur.hendek_z0() - 2.6)
	Gecit.yol(sur, player, w2, xler, zler)
	w2["group"] = 2
	w2["stagger"] = YAKLASMA_2_ARA


## Dövüşten hemen önce bir gülle barikatın ortasını yarar: azaplar içeri oradan girer. Barikat tamamsa en üst sıra gider
## ("Bir sıra gitti. Yeniden."), dövüşten sonra iş kalır; yarığı sonraki ilk yük kapatır.
func _yarik_ac() -> void:
	if sur.eski_mi:
		return
	player.face(sur.moloz_sirti() + Vector3(0, 1.4, 0))
	walls.fire_flash()
	Audio.sfx_at("sahi", walls.to_global(walls.CANNON), 2.5)
	await get_tree().create_timer(1.1, false).timeout
	walls.impact(sur.gedik() + Vector3(0, 2.0, 0.6))
	Audio.sfx_at("gulle_duvar", sur.gedik() + Vector3(0, 2.0, 0.6), -2.5)
	player.shake(0.6)
	Vfx.dust(self, sur.barikat(), 1.4)
	if repair >= LandWalls.STAGES:
		repair = LandWalls.STAGES - 1
		walls.set_repair(repair)
		BarikatYuku.kur(walls, repair)
		hud.bark("SPK_GIUST", "D20_G_LOSS", 2.5)
	Gecit.ac(walls)
	BarikatYuku.orta_ac(walls)
	_update_objective()


## TAŞIMA-6 sondası (yalnız autotest): düello bitince oyuncu nerede, kamerası neye bakıyor, önündeki ilk gövde ne.
## "TASIMA6DUELLO etiket=… p=… bas=… ileri=… ilk=<yol>@<uzaklık>" (0,5 m = hud'un "wall" denetimi; 3 m'ye kadar bakılır).
var _t6_iz := 0.0

func _t6_sonda(etiket: String, bas: Vector3) -> void:
	if player.camera == null:
		return
	var eye := player.camera.global_position
	var fwd := -player.camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * 3.0)
	q.exclude = [player.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	var ilk := "yok"
	if not h.is_empty():
		var col: Node = h["collider"]
		ilk = "%s@%.2f" % [str(col.get_path()).replace(str(get_path()), ""), eye.distance_to(h["position"])]
	print("TASIMA6DUELLO etiket=%s p=%s bas=%s ileri=%s ilk=%s" % [etiket, player.global_position.snapped(Vector3.ONE * 0.1),
		bas.snapped(Vector3.ONE * 0.1), fwd.snapped(Vector3.ONE * 0.01), ilk])


## Giustiniani konuşmadan önce görünür olsun: uzun dövüşte (zor zorlukta dalga süre dolana dek sürer) oyuncu gediğin
## yanındaki tahta siperin arkasına kadar itilip "Püskürttük"ü siperin ardından dinliyordu. Görüş kapalıysa kısa bir
## kararmayla dövüşün başladığı yere döner.
func _see_giust(back: Vector3) -> void:
	var head := giust.global_position + Vector3(0, 1.5, 0)
	var eye := player.camera.global_position if player.camera else player.global_position + Vector3(0, 1.6, 0)
	var q := PhysicsRayQueryParameters3D.create(eye, head, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit["collider"] is StaticBody3D and Unclip.visible_body(hit["collider"]) \
			and eye.distance_to(hit["position"]) < eye.distance_to(head) - 0.4:
		await hud.fade_to(1.0, 0.25)
		player.global_position = back
		player.face(head)
		await hud.fade_to(0.0, 0.25)
	else:
		player.face(head)
	await _giust_hatti_ac()


## Komutan konuşmadan önce görüş hattı: yana çekilebilenler çekilir (Unclip.clear_line). 0.99.126 (CI, zor zorluk, iki
## koşuda iki ayrı replik): dövüşten sonra nefeslenen dost düellocu (moloz yamacında iki yanda da yer yok; no_yield)
## oyuncuyla komutanın arasında kalıyordu (VISAUDIT personhidden D20_G_REPELLED, D20_G_DONE). Hat hâlâ kapalıysa komutan
## oyuncunun yanında, hattı açık bir yere gelir (tüfek sahnesindeki gibi yanına gelip konuşur) ve oyuncu ona döner.
func _giust_hatti_ac() -> void:
	Unclip.clear_line(self, player.global_position, [giust], [player])
	if _hat_dolu(giust.global_position + Vector3(0, 1.5, 0)):
		var c := _giust_acik_yer()
		if GameState.autotest:
			print("D20 hat_kapali komutan_yeri=%s" % c)
		if c != Vector3.INF:
			await Stage.approach(giust, c, 0.0, 1.6, Vector3.ZERO, _rubble_y)
			Stage.face(giust, player.global_position)
			player.face(giust.global_position + Vector3(0, 1.5, 0))


## Oyuncunun gözünden `bas`a uzanan hattın üstünde (gözün önünden hattın %95'ine dek, yana 0,7 m'den yakın) görünen ayakta biri var mı
## (komutan hariç; yatan ve ceset sayılmaz).
func _hat_dolu(bas: Vector3) -> bool:
	var eye := player.camera.global_position if player.camera else player.global_position + Vector3(0, 1.6, 0)
	var a := Vector2(eye.x, eye.z)
	var ab := Vector2(bas.x, bas.z) - a
	if ab.length_squared() < 0.25:
		return false
	for n in get_tree().get_nodes_in_group("persons"):
		var o := n as Node3D
		if o == null or o == giust or not o.is_visible_in_tree() or o.has_meta("corpse") or Unclip.lying(o):
			continue
		if o.get_parent() != null and o.get_parent().has_meta("corpse"):
			continue
		var q := Vector2(o.global_position.x, o.global_position.z)
		var t := (q - a).dot(ab) / ab.length_squared()
		if t > 0.0 and t < 0.95 and (a + ab * t).distance_to(q) < 0.7:
			return true
	return false


## Komutanın konuşacağı açık yer: oyuncunun 1,7–2,2 m çevresinde, şimdiki yönünden başlayıp yanlara dönerek; zemini
## moloz/teras (oyuncudan en çok 1 m farklı), katının ve kalabalığın içi değil, oyuncudan hattı açık.
func _giust_acik_yer() -> Vector3:
	var pp := player.global_position
	var d0 := Vector3(giust.global_position.x - pp.x, 0, giust.global_position.z - pp.z)
	d0 = d0.normalized() if d0.length() > 0.1 else Vector3.FORWARD
	for a: float in [35.0, -35.0, 70.0, -70.0, 105.0, -105.0, 0.0]:
		for r: float in [1.7, 2.2]:
			var c := pp + d0.rotated(Vector3.UP, deg_to_rad(a)) * r
			c.y = _rubble_y(c.x, c.z)
			if absf(c.y - pp.y) > 1.0 or Unclip.in_solid(giust, c, 0.25) or Unclip.crowded(giust, c, 0.6):
				continue
			if _hat_dolu(c + Vector3(0, 1.5, 0)):
				continue
			return c
	return Vector3.INF


## Tüfek yeri: dış korkuluğun gediğe bakan dişsiz ucu. Mazgal açıklığından (x = -10) koşanların yolu hep yandaki dişin ve surun
## arkasında kalıyordu: işaret taşın üstünde duruyor, oyuncu duvara nişan alıyordu. Uçtan hem dolgu hem gediğin dibi görünür
func _gun_spot() -> Vector3:
	return Vector3(sur.gedik().x - sur.gedik_en() * 0.5 - 0.72, sur.dis_yol_y() + 0.05, sur.dis_yol_z())


## Soldaki yağ kazanı merdivenin ötesinde: merdivenle atış yerinin arasındaki dar yolu kapatmaz
func _kazan_x() -> float:
	if sur.eski_mi:
		return -8.6
	var dolu: Array = sur.stauroma_xs(walls)
	for x: float in [-16.6, -17.3, -18.0, -18.7]:
		if sur.dis_yol_bos(x) and dolu.all(func(f: float) -> bool: return absf(f - x) > 2.3):
			return x
	return -16.6


## Kırık uçta aşağı düşülmesin: iki kazığa bağlı iki sırık (basamakla birlikte kurulur) ve görünmez sınır
func _kenar_korkulugu(n: Node3D) -> void:
	var x := sur.gedik().x - sur.gedik_en() * 0.5 - 0.07
	var y := sur.dis_yol_y()
	var z0 := sur.dis_yol_ic_z() - 0.2
	var z1 := sur.dis_yol_on_z() + 0.25
	var t := Color("6a4a2c")
	Mutfak.direkler(n, [[Vector3(x, y - 0.1, z0), Vector3(x - 0.03, y + 1.05, z0 + 0.02), 0.05], [Vector3(x, y - 0.1, z1), Vector3(x - 0.02, y + 1.0, z1 - 0.03), 0.05],
		[Vector3(x - 0.07, y + 0.9, z0 - 0.15), Vector3(x - 0.06, y + 0.86, z1 + 0.12), 0.035], [Vector3(x - 0.07, y + 0.48, z0 - 0.1), Vector3(x - 0.06, y + 0.52, z1 + 0.15), 0.032]], t, 61)
	var kati := StaticBody3D.new()
	kati.add_to_group("player_only")
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.12, 2.6, z1 - z0 + 0.6)
	c.shape = b
	kati.add_child(c)
	kati.position = Vector3(x, y + 1.3, (z0 + z1) * 0.5)
	n.add_child(kati)


const IcMerdiven := preload("res://scripts/level/ic_merdiven.gd")
var ic_merdiven: Ladder


## İç merdivenin yeri: atış yerinin solunda, kazanın, okçuların ve sandıkların dışında
func _ic_merdiven_x() -> float:
	for x: float in [-13.4, -14.0, -12.8, -14.6, -15.2, -12.2, -15.8, -16.6]:
		var dip := Vector3(x, 0.0, sur.dis_sur_z0() - 2.6)
		if sur.dis_yol_bos(x) and not sur.engelde(dip) and Vector2(dip.x - archers_p.x, dip.z - archers_p.z).length() > 2.6 \
				and Vector2(dip.x - arrows_p.x, dip.z - arrows_p.z).length() > 1.8:
			return x
	return -13.4


func _ic_merdiven_kur(ix: float) -> void:
	ic_merdiven = await IcMerdiven.kur(self, sur, ix, _gorunen_zemin)
	if GameState.autotest:
		print("K20 ic merdiven ayak=%s boy=%.1f" % [ic_merdiven.position.snapped(Vector3.ONE * 0.1), ic_merdiven.height])


func _gorunen_zemin(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p + Vector3(0, -1.8, 0), 1)
	for i in 12:
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			break
		if h["collider"] is StaticBody3D and Unclip.visible_body(h["collider"]):
			return (h["position"] as Vector3).y
		var disi := q.exclude
		disi.append((h["collider"] as CollisionObject3D).get_rid())
		q.exclude = disi
	return NAN


func _surda() -> bool:
	return not sur.eski_mi and player.global_position.y > sur.dis_yol_y() - 0.4


## Tüfeği alan oyuncu iç merdivenden sura çıkar, mazgaldaki basamağa yürür. 50 sn'de varmazsa false (bölüm eski geçişle sürer).
func _sura_cik(yer: Vector3) -> bool:
	if ic_merdiven == null or GameState.autotest:
		return false
	ic_merdiven.inilir = false      # hedef "basamağa çık" iken tepede "Merdivenden in" denmez (basan, atış yerine varmadan geri iniyordu)
	var cikti := await _sura_cik_ic(yer)
	ic_merdiven.inilir = true
	return cikti


func _sura_cik_ic(yer: Vector3) -> bool:
	player.frozen = false
	var t := 0.0
	var evre := -1
	while t < 50.0 or player.ladder != null:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var p := player.global_position
		if _surda() and player.ladder == null and Vector2(p.x - yer.x, p.z - yer.z).length() < 1.3:
			player.frozen = true
			hud.set_objective("")
			var goz := player.camera.global_position
			player.global_position = yer      # basamağın üstü (son adım); göz kayarak yetişir
			player.his.kamera_yetis(goz)
			return true
		var e := 2 if _surda() and player.ladder == null else (1 if player.ladder == ic_merdiven else 0)
		if e != evre:
			var tepede := evre == 1 and e == 2
			evre = e
			hud.set_objective(tr("UI_OBJ20_GUNSPOT" if e == 2 else "UI_OBJ26_CLIMB"), [ic_merdiven.point_at(1.5), ic_merdiven.point_at(ic_merdiven.height), yer + Vector3(0, 1.2, 0)][e])
			if tepede:      # yüzü mazgal taşına dönük çıkıyordu, basılı W fıçılara sürtüyordu: sur yoluna, basamağa döner
				await GunRange.don(player, yer + Vector3(0, 1.2, 0))
				player.frozen = false
	player.frozen = true
	hud.set_objective("")
	return false


## Barikatın gerisindeki kazık çitin ardı: dövüş oradan başlarsa azaplarla oyuncunun arasında çit kalır, kılıçlar kazıkların
## arasından sallanır
func _cit_ardinda(p: Vector3) -> bool:
	return not sur.eski_mi and absf(p.x - sur.gedik().x) < sur.gedik_en() * 0.5 + 0.4 and p.z < sur.dis_sur_z0() - 5.2 and p.z > sur.dis_sur_z0() - 12.0


## Atıştan sonra aynı merdivenden gediğe iner; azaplar gediğe varmak üzere: 40 sn'de inmezse false
func _gedige_in() -> bool:
	player.frozen = false
	var t := 0.0
	var evre := -1
	while t < 40.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var p := player.global_position
		if p.y < sur.dis_yol_y() - 3.0 and player.ladder == null and p.distance_to(sur.gedik_onu()) < 5.0 and not _cit_ardinda(p):
			player.frozen = true
			hud.set_objective("")
			return true
		var e := 2 if player.ladder != null else (0 if _surda() else 1)
		if e != evre:
			evre = e
			hud.set_objective(tr("UI_OBJ26_DOWN"), sur.gedik_onu() + Vector3(0, 1.2, 0) if e == 1 else IcMerdiven.inis_yeri(ic_merdiven, sur, player))
	player.frozen = true
	hud.set_objective("")
	return false


## Atış basamağı: mazgalın dibinde tahta sehpa (0,45 m). Sahibi (27 Kasım): "duvara ateş atıyoruz; nişan almak için
## çıkılacak bir yükselti olabilir". Gedik koşucuları surun dibinde: 1,2 m'lik korkuluğun ardından göz hizasından
## görünmüyorlardı, tüfek taşa nişan alıyordu. Basamaktan göz mazgal dişlerinin hizasında, açıklıktan aşağı bakılır.
## Dört tahta, iki kiriş, dört ayak (düz kutu değil); çarpışma tek görünmez gövde. Döner: düğüm ("ust": oyuncunun yeri).
func _gun_step(at: Vector3) -> Node3D:
	var n := IcMerdiven.basamak(self, sur, at, 0.85)      # 0,45'te korkuluğun üstü koşanları yolun yarısında örtüyordu
	n.set_meta("ust", (n.get_meta("ust") as Vector3) + Vector3(0.2, 0, 0))
	_kenar_korkulugu(n)
	return n


## Hücumun sonu: Giustiniani bir Ceneviz tüfeği verir; Tolga dış surun yürüyüş yolundan, gediğe koşan dört azabı
## vurmaya çalışır (4 atış, 25 sn). Vurulmayanlar gediğe varır ve gedik dövüşünün ikinci dalgasına katılır.
func _gun_phase() -> void:
	if GameState.autotest and GameState.autotest_variant == "kare":
		return          # =kare (yalnız kare çeşidi): tüfek evresi ekranlı yazılımsal GL'de çok uzun; düello karesine geçilir
	if carrying != "":
		_drop()
	# Tüfek sahnesinde gece saati durur (yoksa gedik onarımı sabaha yetişmeyebilir)
	var was := phase
	phase = "gun"
	hud.set_chase("", 0.0)          # saat duruyor: tüfek ve dövüş boyunca boş çubuk, hedef kutusunun ve uyarının üstüne biniyordu
	# Ovayı surdan izleyen oyuncu: komutan tüfeği surun dibinden, bir sur boyu aşağıdan uzatıyordu
	if not GameState.autotest and (_surda() or player.ladder != null):
		player.ladder = null
		await Gecit.iceri_al(player, hud, sur, sur.gedik_onu())
	var back := player.global_position
	player.frozen = true          # uzaklaşırsa komutan boşluğa konuşuyor, sonra yerde kayarak yetişiyordu
	await Stage.settle(giust)
	# Tüfeği veren önce yanına gelir, sonra konuşur (arkadan "Tut şunu" diyordu)
	await Stage.approach(giust, player.global_position, 1.8, 2.4, Vector3.ZERO, _rubble_y)
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	var tufek := Handover.tufek_goster(giust)      # "Tut şunu" derken tüfek elinde
	await hud.say("SPK_GIUST", "D20_G_GUN")
	await Handover.hand_rifle(self, player, giust, tufek)
	var yer := Vector3(-10.0, sur.dis_yol_y() + 0.05, 15.3) if sur.eski_mi else _gun_spot()
	var step: Node3D = null if sur.eski_mi else _gun_step(yer)
	if step:
		yer = step.get_meta("ust")
	# Sura kendi çıkar (kararıp ışınlanıyordu); çıkmazsa eski geçiş
	var kendi := await _sura_cik(yer)
	if not kendi:
		await hud.fade_to(1.0, 0.35)
		player.global_position = yer
	var runners: Array = []
	# Yeni: hendek dolgudan geçilir (karar 7-A); yolun boyu eskisiyle aynı (≈18 m: koşu süresi aynı, karar 1-A): dolgunun
	# ortasından terasa, oradan gediğin dibine
	var look := Vector3(0, -1.0, 28.0) if sur.eski_mi else Vector3(0, sur.teras_y() - 1.0, 28.6)
	for i in 4:
		var x0 := -4.0 + i * 2.6
		var path: Array = [Vector3(x0, 0, 35.5), Vector3(x0 * 0.4, 0, 25.0), Vector3(x0 * 0.15, 0, 17.6)]
		if not sur.eski_mi:
			path = [Vector3(x0, 0, sur.hendek_z(0.45)), Vector3(x0 * 0.4, 0, sur.teras()["z1"] - 1.0), Vector3(x0 * 0.15, 0, sur.dis_sur_z1() + 1.2)]
		runners.append({"coat": [Color("8a6a4a"), Color("6a4a3a"), Color("b3262d"), Color("7a5a3a")][i], "hat": "turban",
			"path": path, "delay": i * 2.2})
	player.face(look)
	var atis := {"runners": runners, "kosar_biter": true, "ground": LandWalls.outside_y if sur.eski_mi else sur.dis_zemin_y,
		"objective": tr("UI_OBJ20_GUN") % 4, "look": look,
		"son_soz": func(isabet: int) -> void: await hud.say_chain([["SPK_TOLGA", "D20_T_GUN_GOOD" if isabet >= 2 else "D20_T_GUN_BAD"]])}
	atis["hazir"] = await GunRange.hazirla(self, player, atis)      # koşanlar gizli kurulur
	for k: Soldier in atis["hazir"]["men"]:
		k.equip("torch")          # barikatı yakmaya koşan dört azap: karanlıkta, kalabalığın içinde seçilir
	if not kendi:
		await hud.fade_to(0.0, 0.35)
	hud.bark("SPK_GIUST", "D20_G_GUN_GO", 3.0)
	_gun_on = true
	var res: Dictionary = await GunRange.run(self, hud, player, atis)
	_gun_on = false
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	_gun_missed = res["missed"]
	GameState.flags["gun_used"] = true
	if kendi and await _gedige_in():
		if _leon:
			Stage.approach(_leon, player.global_position, 1.6, 3.2, Vector3.ZERO, _rubble_y)
	else:
		await hud.fade_to(1.0, 0.35)
		if step and is_instance_valid(step):
			step.queue_free()
		if _cit_ardinda(back):
			back = sur.on_rubble(sur.gedik_onu()) + Vector3(0, 0.05, 0)
		player.global_position = back
		player.face(sur.gedik() + Vector3(0, 1.5, 0))
		if _leon:
			_leon_yanina(back)          # kararmada: ekran açıkken oyuncunun yanına ışınlanıyordu
		await hud.fade_to(0.0, 0.35)
	phase = was
	player.frozen = false


var _azar := ""                   # komutanın "önce bu" diye azarladığı yük


## Komutan bu sırada ne istediğini söyledi: yanlış yığın artık "Al" demez (istem çıkıyor, E her seferinde geri çevriliyordu)
func _yanlis(kind: String) -> bool:
	return _azar != "" and _azar == needed() and kind != needed()


func _pick(kind: String) -> void:
	if carrying != "" and phase == "work" and carrying != needed() and kind == needed():
		_drop()          # eldeki yük artık istenmiyor: doğru yığında yenisiyle değiştirilir
	if carrying != "":
		hud.bark("SPK_TOLGA", "D20_T_FULL", 2.0)
		return
	if phase == "assault" and kind != "arrows":
		hud.bark("SPK_GIUST", "D20_G_ARROWS_FIRST", 2.5)
		return
	if phase == "work" and kind == "arrows":
		return
	# Yanlış yığın baştan geri çevrilir (yanlış yük gediğe kadar taşınıyor, orada da bırakılamıyordu)
	if phase in ["work", "giris"] and kind != needed() and repair < LandWalls.STAGES:
		hud.bark("SPK_GIUST", "D20_G_WRONG_" + needed().to_upper(), 3.0)
		_azar = needed()
		_on_focus(player.focus_id)
		return
	carrying = kind
	_carry_node = Yuk.al(player, kind, {"hiz": 0.75,
		"agirlik": 0.8 if kind in ["barrel", "plank"] else 0.6, "ses": "al", "ses_db": -4.0, "ton": 0.93})
	_on_focus(player.focus_id)      # eldeyken "Al: fıçı" yazısı kalıyordu
	_update_objective()

## fall: top oyuncuyu devirdiğinde yük sessizce silinmez; elden fırlar, yere düşer, "güm" diye yatar, birkaç sn sonra kalkar.
func _drop(fall := false) -> void:
	carrying = ""
	if fall and is_instance_valid(_carry_node):
		Yuk.dusur(player, _carry_node, self, GameState.autotest and not GameState.pace)
	else:
		Yuk.birak(player, _carry_node)
	_carry_node = null
	_on_focus(player.focus_id)      # elde yük yokken "Barikata koy" yazısı kalıyordu
	_update_objective()


func _deliver() -> void:
	if carrying == "" or carrying == "arrows":
		return
	if repair >= LandWalls.STAGES:
		return
	if carrying != needed():
		# Sıra, yük taşınırken değişebilir (top bir sırayı yıkar, Niko bir sıra getirir): eldeki yük yere bırakılır.
		# Eskiden ne teslim edilebiliyor ne bırakılabiliyordu; oyuncu yanlış yükle kalıyordu.
		hud.bark("SPK_GIUST", "D20_G_WRONG_" + needed().to_upper(), 3.0)
		Audio.sfx("sandik", -15.5, 0.96)
		_drop()
		return
	# Yük elden gediğe iner (anında siliniyordu); barikat o inince bir sıra yükselir
	# Otomatik testin anlık kipinde uzanma atlanır: bölüm birkaç gerçek kareyle geçtiği için bırakma zamanlayıcısı
	# sonraki yük alınmadan dolmuyor, sol el gözün önünde "yumruk" olarak donup kalıyordu (kare çekimlerinde)
	var cabuk := GameState.autotest and not GameState.pace
	Yuk.indir(player, _carry_node, self, _teslim(), cabuk, BarikatYuku.yer(walls, repair + 1))
	_carry_node = null
	var tur := carrying
	_drop()
	repair += 1
	_barikat_kur(0.0 if cabuk else Yuk.OTURT_SN, tur)
	_benim = _benim + 1 if tur == _benim_tur else 1
	_benim_tur = tur
	if _benim >= 2 and needed() == tur and repair < LandWalls.STAGES and not GameState.autotest:
		_ekip_tamamlar(tur)
	if repair in [4, 6, 8]:
		hud.bark("SPK_GIUST", "D20_G_STAGE_%d" % repair, 3.0)
	elif repair < LandWalls.STAGES:
		# DROP_1 "Bir fıçı daha" der: yalnız sıradaki yük fıçıyken (kalas koyunca da söylüyordu)
		var soz := repair % 3 + 1
		if repair == 2 and needed() == "barrel":
			soz = 1      # "Bir fıçı daha": üçüncü fıçıyı artık ekip koyuyor, söz hiç duyulmuyordu
		hud.bark("SPK_TOLGA", "D20_T_DROP_%d" % (3 if soz == 1 and needed() != "barrel" else soz), 2.2)
	_update_objective()


## Taşıyıcılar bütün gece gidip geliyor, getirdikleri hiç sayılmıyordu; Tolga aynı fıçıyı dört kez çekiyordu. Şimdi bir türden iki
## yük getirince üçüncüsünü sıradaki taşıyıcı koyar (tür başına bir kez).
var _benim := 0
var _benim_tur := ""
var _ekip_koydu := {}

func _ekip_tamamlar(tur: String) -> void:
	if _ekip_koydu.has(tur) or fight == null or fight.crew.is_empty():
		return
	_ekip_koydu[tur] = true
	var t := 0.0
	var vardi := false
	while t < 9.0 and not vardi:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if phase != "work":
			_ekip_koydu.erase(tur)
			return
		for c: Dictionary in fight.crew:      # gediğe varan taşıyıcı (evre 0,45-0,55: yükünü bırakıyor)
			if t > 1.5 and is_instance_valid(c["node"]) and c["node"] != niko and absf(fposmod(float(c["t"]), 1.0) - 0.5) < 0.04:
				vardi = true
	if needed() != tur or repair >= LandWalls.STAGES:
		return
	repair += 1
	_barikat_kur()
	Audio.sfx("cuval", -13.0, 1.04)
	Vfx.dust(self, _teslim() + Vector3(0, 0.6, 0), 0.4)
	_update_objective()


## Barikatın görünüşü sayaca uyar (güllenin açtığı yarık da kapanır). gecik: elden çıkan yük yerine varınca; tur: o yükün sesi, tozu
func _barikat_kur(gecik := 0.0, tur := "") -> void:
	if gecik > 0.0:
		await get_tree().create_timer(gecik, false).timeout
		if phase == "duel":      # o arada dövüş başladı: geçit açık kalır
			return
	Gecit.kur(walls, repair)
	BarikatYuku.kur(walls, repair)
	if tur != "":
		Audio.sfx("cuval", -10.5, 1.07)
		if tur != "earth":
			Audio.sfx("sandik", -15.5, 0.96)
		if gecik > 0.0:
			var kondu := BarikatYuku.yer(walls, repair).origin
			Vfx.dust(self, kondu if kondu.is_finite() else _teslim(), 0.35)


## Yükün bırakıldığı yer (eski: gediğin ortası 1 m; yeni: barikatın önü)
func _teslim() -> Vector3:
	return sur.gedik() + Vector3(0, 1.0, 0) if sur.eski_mi else sur.barikat()


func _dawn() -> void:
	phase = "dawn"
	player.frozen = true
	hud.set_chase("", 0.0)
	hud.set_qte("")
	hud.set_prompt("")
	hud.set_objective("")
	if carrying != "":
		_drop()
	# Düello kaybedildiyse ya da Tolga gece iki kez yere serildiyse gedik sabaha yetişmez. Barikat o ana dek tamamlandıysa gecenin
	# son güllesi ortasını yarar: dolu barikatın önünde "gedik hâlâ yarım" deniyordu
	if repair >= LandWalls.STAGES and player.downs >= 2:
		await _yarik_ac()
		await get_tree().create_timer(0.1 if Stage.fast() else 2.4, false).timeout      # "Bir sıra gitti. Yeniden."
	var complete := repair >= LandWalls.STAGES and player.downs < 2      # düello kaybı barikatı söker (yukarıda)
	player.sheathe_blade()
	await Stage.settle(giust)
	await Stage.approach(giust, player.global_position, 2.2, 3.4, Vector3.ZERO, _rubble_y)      # "Kapandı"yı 10 m öteden, kalabalığın içinden söylüyordu
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	await _giust_hatti_ac()
	if complete:
		await hud.say("SPK_GIUST", "D20_G_DONE")
	else:
		await hud.say("SPK_GIUST", "D20_G_UNFINISHED")
	await hud.fade_to(1.0, 0.8)
	walls.make_dawn(0.01)
	if not sur.eski_mi:
		# gece yardıma koşup dövüşten sonra "nefeslenip kalan" dost düellocular şafakta sahnede değil (kararma kesmesi).
		# Barikat tamamlanmadan ÖNCE çekilirler: =late'te gedik aşama 2'deyken (açık moloz) gedikte duran dost, sayaç 5 → 10
		# sıçrayınca aşama 4'ün toprak setinin içinde kalıyordu (VISAUDIT insolid Toprak_GedikSet_Carp). Bir kare beklenir:
		# queue_free kare sonunda siler.
		Duelist.dismiss_idle(self)
		await get_tree().process_frame
	repair = LandWalls.STAGES
	Gecit.kur(walls, repair)
	BarikatYuku.kur(walls, repair)
	if not sur.eski_mi:
		fight.paydos_yap([niko] if niko else [])      # iş bitti: ekip iki yanda dinlenir, kapanan gediğin önü boş
	if sur.eski_mi:
		player.global_position = LandWalls.BREACH + Vector3(1.5, 0.05, -7.5)
		player.face(LandWalls.BREACH + Vector3(0, 2.4, 0))
	else:
		# tespit yeri aşama 4'ün kazık çitinin (savunanın arkası, teslim yerinin 2,8 m gerisi) önünde, gediğin hafif sağında:
		# barikata 4,5 m. Eskiden gedik önü − 4 m: çit kareyi kesiyordu (TESPITBLOCK Ahsap_GedikCit_Carp), Giustiniani'nin son
		# sözü çitin ardında kalıyordu (VISAUDIT hidden). Solda (−6,5; 9,5) denendi: soldan gelen taşıyıcı şeridi ve sol
		# işçiler kadraj çizgisindeydi (TESPITBLOCK person 17/18 koşu); sağda ikisi de çizginin ≥1,3 m dışında.
		player.global_position = Vector3(2.0, 0.05, sur.gedik_onu().z - 1.4)
		player.face(sur.barikat() + Vector3(0, 0.6, 0))
		# kararma kesmesinde komutan yerine döner (gece hücumda/tüfekte oyuncunun yanına gelmişti; çitin öbür yanında kalıyordu)
		giust.global_position = sur.on_rubble(GIUST_YENI)
		# (dost düellocular yukarıda, barikat tamamlanmadan çekildi: yeni tespit yeri gecenin düello alanına yakın, biri
		# oyuncunun 0,5 m önünde kalıp komutanı örtüyordu: VISAUDIT personhidden D20_G_END by=…(no_talk,no_chat,no_yield))
	await hud.card([[tr("UI_CH20_DAWN"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	await hud.fade_to(0.0, 1.0)
	if complete and not "tape" in GameState.bag:
		await hud.say_gone("tape")          # bant bittiyse gedik bantsız kalır: Tolga sonuncusunun nereye gittiğini söyler
	if complete and "tape" in GameState.bag:
		var pick := await hud.choose(["UI_C20_TAPE", "UI_C20_LEAVE"], 0.0, 0 if GameState.autotest_variant == "tape" else 1)
		if pick == 0:
			_taped = true
			GameState.spend("tape", "breach_20")
			# Tolga gediğe yürür, bandı bir uçtan öbürüne çekerek sarar; bant elinin gittiği yere kadar uzar
			# (bant gedikte tek karede beliriyordu, Tolga 7 m öteden duruyordu)
			var bp := LandWalls.BREACH + Vector3(0, 2.5, -0.9) if sur.eski_mi else sur.barikat()
			await Stage.walk_player(player, LandWalls.BREACH + Vector3(0, 0, -0.9) if sur.eski_mi else sur.gedik_onu(), 1.6, bp)
			player.show_prop("tape", 2.0)
			var band := Props.box(walls, Vector3(sur.gedik_en() - 0.6, 0.12, 0.02), bp, Color("c98a3a"))
			band.rotation_degrees = Vector3(0, 0, 3)
			band.scale = Vector3(0.02, 1, 1)
			for k in 3:
				player.hand_gesture("reach")
				Audio.sfx("bant", 4.5, lerpf(1.0, 0.7 + k * 0.08, 0.35))
				var btw := create_tween()
				btw.tween_property(band, "scale:x", (k + 1) / 3.0, 0.05 if Stage.fast() else 0.55)
				await btw.finished
			await hud.say("SPK_TOLGA", "D20_T_TAPE")
			await hud.say("SPK_GIUST", "D20_G_TAPE")
	# Tespit karesi: şafakta kapanmış gedik
	var target := Node3D.new()
	target.position = LandWalls.BREACH + Vector3(0, 2.4, -0.6) if sur.eski_mi else sur.barikat() + Vector3(0, 0.9, 0.8)
	walls.add_child(target)
	hud.set_objective(tr("UI_OBJ20_PHOTO"), target.global_position)
	Lore.scatter(self, "20")
	player.frozen = false
	cam = TespitCam.new(player, hud, target, "siege20")
	hud.add_child(cam)
	cam.max_dist = 30.0
	cam.cone_deg = 14.0
	cam.yakin_r = 2.2      # işarete yürüyüp barikata dayanan da çekebilsin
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
	# Son söz yanına gelip (7 m öteden): komutan oyuncuyla barikatın arasında, hafif yanda durur; ardında kapanan gedik
	var bk := sur.barikat() - player.global_position
	bk.y = 0.0
	if not sur.eski_mi and bk.length() > 3.6:
		bk = bk.normalized()
		var yer := player.global_position + bk * 2.1 + bk.cross(Vector3.UP) * 0.8
		await Stage.approach(giust, sur.on_rubble(yer), 0.0, 1.8, Vector3.ZERO, _rubble_y)
		Stage.face(giust, player.global_position)
	else:
		await Stage.approach(giust, player.global_position, 2.0, 1.8, Vector3.ZERO, _rubble_y)
	Unclip.clear_line(self, player.global_position, [giust], [player])
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	# Son sözler (≈22 sn) şafakta, barikatın önünde serbestken
	player.frozen = GameState.autotest
	hud.say_chain([["SPK_GIUST", "D20_G_END"], ["SPK_TOLGA", "D20_T_END"], ["SPK_NIHAT", "D20_N_END"]])
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true
	_outcome = ("20.2" if _taped else "20.1") if complete else "20.3"
	GameState.flags["breach_night_taped"] = _taped
	Siege.record(20, _photo, "SIEGE_NOTE_20_%s" % _outcome.split(".")[1])


## İkinci malzeme yolu: gündüz yıkılan barikattan gediğin içine saçılanlar. Depodan yakın ama açıklığın tam karşısında: topun
## gördüğü yer, iki siperin de dışı (_exposed). Her türden bir parça, aynı "repair" sayacı. Top devirince elden düşen geri gelmez
const DOKUNTU := {"barrel": [Vector3(3.3, 0.3, 9.8), Vector3(0, 0.7, 0.05), 0.95], "earth": [Vector3(0.9, 0.2, 8.5), Vector3(0.1, 0.4, -0.08), 1.0],
	"plank": [Vector3(2.5, 0.09, 8.6), Vector3(0.05, 1.15, 0.0), 0.85]}
var _dokuntu := {}      # tür → yerdeki parça

func _dokuntu_kur() -> void:
	for tur: String in DOKUNTU:
		var d: Array = DOKUNTU[tur]
		var n := Node3D.new()
		n.name = "Dokuntu_" + tur
		var yer: Vector3 = d[0]
		n.position = sur.on_rubble(Vector3(yer.x, 0.0, yer.z))
		add_child(n)
		var g := Node3D.new()
		g.position.y = yer.y
		g.rotation = d[1]
		g.scale = Vector3.ONE * float(d[2])
		n.add_child(g)
		Yuk.model(g, tur)
		Props.strip_outlines(g)
		Props.interactable(n, "dokuntu_" + tur, Vector3(1.15, 1.0, 1.0), Vector3(0, 0.5, 0))
		if tur == "barrel":      # dolu fıçının içinden geçilmez; hücumdakiler yolunu değiştirmez
			var kati := StaticBody3D.new()
			kati.name = "Kati"
			kati.add_to_group("player_only")
			var sekil := CollisionShape3D.new()
			var kutu := BoxShape3D.new()
			kutu.size = Vector3(0.8, 0.6, 0.6)
			sekil.shape = kutu
			sekil.position.y = 0.3
			sekil.rotation.y = (d[1] as Vector3).y
			kati.add_child(sekil)
			n.add_child(kati)
		_dokuntu[tur] = n
	const MOLOZ := preload("res://scripts/level/moloz.gd")
	MOLOZ.topak(self, sur.on_rubble(Vector3(3.55, 0, 8.75)), 0.5, Color("6a5a44"), 20)
	MOLOZ.topak(self, sur.on_rubble(Vector3(1.65, 0, 8.35)), 0.34, Color("8a8070"), 21)


func _dokuntu_al(tur: String) -> void:
	if not _dokuntu.has(tur):
		return
	var once := _carry_node
	_pick(tur)
	if carrying != tur or _carry_node == once:      # yanlış sıra, el dolu
		return
	var n: Node3D = _dokuntu[tur]
	_dokuntu.erase(tur)
	n.queue_free()
	hud.set_prompt("")
	_update_objective()


func _on_focus(id: String) -> void:
	match id:
		"dokuntu_barrel", "dokuntu_earth", "dokuntu_plank":
			hud.set_prompt(tr("UI_PROMPT20_TAKE") % tr("UI_ITEM20_" + id.trim_prefix("dokuntu_").to_upper()) if phase in ["giris", "work"] and not _yanlis(id.trim_prefix("dokuntu_")) else "")
		"ic_merdiven":
			hud.set_prompt(tr("UI_PROMPT26_DOWN") if _surda() and player.ladder == null and ic_merdiven.inilir else "")
		"ic_merdiven_alt":
			hud.set_prompt(tr("UI_PROMPT26_UP") if phase == "gun" and not _surda() and player.ladder == null else "")
		"pile_barrel", "pile_earth", "pile_plank":      # yük eldeyken ve dövüşte "Al" yazmaz
			hud.set_prompt(tr("UI_PROMPT20_TAKE") % tr("UI_ITEM20_" + id.trim_prefix("pile_").to_upper()) \
				if phase in ["giris", "work"] and (carrying == "" or carrying != needed()) and not _yanlis(id.trim_prefix("pile_")) else "")
		"pile_arrows":
			hud.set_prompt(tr("UI_PROMPT20_TAKE") % tr("UI_ITEM20_ARROWS") if phase == "assault" and not _arrows_ok and carrying == "" else "")
		"breach":
			hud.set_prompt(tr("UI_PROMPT20_PUT") if carrying != "" and carrying != "arrows" else "")
		"archers":
			hud.set_prompt(tr("UI_PROMPT20_GIVE") if carrying == "arrows" else "")
		_:
			hud.set_prompt("")


func _on_interact(id: String) -> void:
	if phase == "giris" and id != "pile_arrows" and (id.begins_with("pile_") or id.begins_with("dokuntu_")):
		if id.begins_with("dokuntu_"):
			_dokuntu_al(id.trim_prefix("dokuntu_"))
		else:
			_pick(id.trim_prefix("pile_"))
		if carrying != "":
			phase = "work"          # ilk yük alındı: gece saati şimdi başlar
		return
	# Merdiven tüfek evresinde ("gun") kullanılır: evre denetiminden önce (E hiç çalışmıyordu, 40 sn sonra ışınlıyordu)
	if id == "ic_merdiven":
		if _surda() and player.ladder == null and not player.frozen and ic_merdiven.inilir:
			player.merdiven_inis()
		return
	if id == "ic_merdiven_alt":
		if phase == "gun" and not _surda() and player.ladder == null and not player.frozen:
			IcMerdiven.tutun(ic_merdiven, player)
			hud.set_prompt("")
		return
	if phase != "work" and phase != "assault":
		return
	match id:
		"pile_barrel", "pile_earth", "pile_plank", "pile_arrows":
			_pick(id.trim_prefix("pile_"))
		"dokuntu_barrel", "dokuntu_earth", "dokuntu_plank":
			if phase == "work":
				_dokuntu_al(id.trim_prefix("dokuntu_"))
		"breach":
			_deliver()
		"archers":
			if carrying == "arrows":
				_arrows_ok = true
				var n := _carry_node
				_carry_node = null
				_drop()
				_sandik_birak(n)
				hud.bark("SPK_TOLGA", "D20_T_ARROWS_2", 2.5)
				_okcular_gedige()


func _auto() -> void:
	await get_tree().create_timer(0.3, false).timeout
	if GameState.autotest_variant == "hit":
		# Gediğin önü, barikatın 1,6 m berisi (eski sette gedik − 3 m = z 12, barikat z 13,6'dan başlar). Yeni sette aynı
		# sayı (gedik z 15,3 − 3 = 12,3) aşama 3–4'ün toprak setinin (arka yüzü z ≈ 12,4) dibine düşüyordu: bot düelloyu
		# sete yaslanıp köşeden gelen azaba yan yan yürüyerek bitiriyor, D20_T_DUEL'i sete 0,3 m'den bakarak söylüyordu
		# (VISAUDIT wall; TAŞIMA-6 §1). Yeni sette gediğin önü (gedik_onu: barikatın 1,6 m berisi, top hâlâ görür).
		var yer := sur.gedik() + Vector3(0, 0, -3.0) if sur.eski_mi else sur.gedik_onu()
		player.global_position = sur.on_rubble(yer) + Vector3(0, 0.05, 0)
		_gun_t = 0.05
		await get_tree().create_timer(2.0, false).timeout
	var idle := GameState.autotest_variant.ends_with("idle")
	var loads := 5 if GameState.autotest_variant == "late" or idle else LandWalls.STAGES
	while repair < loads and phase in ["work", "assault", "gun", "duel"]:
		if phase == "assault":
			if not _arrows_ok and carrying == "":
				_pick("arrows")
				_on_interact("archers")
			await get_tree().process_frame
			continue
		if phase != "work":          # tüfek ve dövüş sürerken yük taşınmaz (oyuncuda da öyle): yarık dövüşün ortasında kapanıyordu
			await get_tree().process_frame
			continue
		# lose: dövüşü kaybeden kâtip işi sürdürür ama gece ikinci kez yere serilir; barikat dolsa da sabah yarım kalır (20.3)
		if GameState.autotest_variant == "lose" and repair >= LandWalls.STAGES - 1 and player.downs == 1 and not player.is_down:
			player.down()
		_pick(needed())
		_deliver()
		_gun_t = 30.0
		# Hücum da denensin: altıncı yükten sonra gece yarısına sar
		if repair == 6 and not _assault_done and GameState.autotest_variant != "late":
			_time = NIGHT * (1.0 - ASSAULT_AT) - 0.5
		await get_tree().create_timer(0.2, false).timeout
	if GameState.autotest_variant == "late":
		_time = 0.05
	# idle: Tolga beş yükten sonra bekler (hücum gelirse yalnız ok taşır); gece kendi hızında akar. Niko dostsa gedik
	# gece yarısından önce onunla kapanır, değilse yarım kalır.
	while idle and phase in ["work", "assault", "gun", "duel"]:
		if phase == "assault" and not _arrows_ok and carrying == "":
			_pick("arrows")
			_on_interact("archers")
		_gun_t = 30.0
		await get_tree().process_frame


# ================================================================ yürüyüş kanıtı (=yuru)

## Gerçek Player botu bölümün ana döngüsünü yürür (tests/_ist/pilot20_yuru.tscn; eski set için --eskisur): doğuş → depo →
## gedik (yükle) ×3 → ok sandığı → okçular → siper → gedik düello yeri. Yük alma/bırakma GERÇEK etkileşim tuşuyla (bot
## hedefe bakar, oyuncunun odak ışını etkileşim alanını bulursa "interact" basılır; bulamazsa ETKILESIM_YOK yazılır).
## Satır: PILOT20YURU bacak=<ad> sure=… yol=… takilma=… dusme=… etkilesim=… ; son satır PILOT20YURU OZET …
## Top atışı ve hücum bu koşuda yok (yalnız yürüme ölçülür); taşıyıcılar ve kalabalık açık.
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "etkilesim_yok": 0, "sure": 0.0, "yol": 0.0}
## =kare: aynı yürüyüş, oyuncunun kamerasından on anın karesi (--dialogshots klasörüne an_XX_*.jpg): açılış, depo, gediğe
## taşıma, onarım aşaması 2 ve 4 (dokuz yük), top uyarısında siper, hücum başlangıcı, ok sandığı, okçular, düello. Top
## uyarısı ve hücum bölümün kendi akışından gelir (_process: _gun_t ve gece saati); tüfek ve düello test botuyla oynanır.
var _duel_on := false
var _kare_n := 0

func _kare(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	# =kare: gece saati yürüyüşte 9999'a sabit (top ve hücum kendiliğinden gelmesin); karede saat onarıma göre gerçekçi
	# görünsün (HUD'da "Saat -9.-31" çıkıyordu)
	var saat := _time
	if phase == "work" and _time > NIGHT:
		_time = NIGHT * (0.92 - 0.04 * repair)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if saat > NIGHT:
		_time = saat
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	# teşhis (TAŞIMA-2): --kim=x,y → o pikselin ardındaki görünür ağların listesi (tests/_ist/tasima2_kim.gd)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kim="):
			var xy := arg.trim_prefix("--kim=").split(",")
			load("res://tests/_ist/tasima2_kim.gd").sor(self, get_viewport().get_camera_3d(), Vector2(float(xy[0]), float(xy[1])))
	print("PILOT20KARE %s repair=%d asama=%d phase=%s oyuncu=%s" % [f.get_file(), repair, SurSet.asama_of(repair), phase, player.global_position])


var _asama4_ok := false
var _asama3_ok := false

func _kare_asama4() -> void:
	_asama4_ok = true
	await _kare_gedik("onarim_asama4")
	if not sur.eski_mi:
		# aşama 4'ün kazık çiti: şehir tarafından (doğuşun önü), çit + işçiler + barikat bir arada
		var p := player.global_position
		player.global_position = Vector3(-6.0, 0.05, 5.6)
		player.face(Vector3(0.0, 1.6, sur.gedik_onu().z + 0.6))
		await _kare("cit_sehir_tarafindan")
		player.global_position = p


## Onarım karesi: teslim yerinin 1,6 m gerisinden ve solundan (taşıyıcıların varış noktası teslim yerinin hemen önü:
## oradan bakınca kamerayı bir taşıyıcı kapatıyordu), barikata bakarak; sonra teslim yerine döner
func _kare_gedik(ad: String) -> void:
	var p := player.global_position
	player.global_position = p + Vector3(-1.4, 0, -1.6)
	player.face(sur.barikat() + Vector3(0, 0.3, 0))
	await _kare(ad)
	player.global_position = p


func _yuru() -> void:
	Engine.time_scale = 1.0
	var kare := GameState.autotest_variant == "kare"
	hud.set_fade(0.0)
	player.global_position = sur.dogus()
	player.frozen = false
	phase = "work"
	_time = 9999.0
	_gun_t = 9999.0
	_set_crew(true)
	for i in 10:
		await get_tree().physics_frame
	var dep_on: Vector3 = _yigin("barrel")[0]                     # fıçı yığınının önü (peribolos yanı)
	var dep_bak: Vector3 = _yigin("barrel")[1]
	var g_on := sur.gedik() + Vector3(0, 0, -4.2) if sur.eski_mi else sur.gedik_onu() + Vector3(0, 0, -0.8)
	var g_bak := sur.gedik() + Vector3(0, 1.5, -1.6) if sur.eski_mi else Vector3(0, 1.2, sur.gedik_onu().z + 1.4)
	var ok_on := arrows_p + Vector3(0, 0, 1.4)
	var ok_bak := arrows_p + Vector3(0, 0.8, 0)
	var ar_on := archers_p + Vector3(0, 0, -1.6)
	var ar_bak := archers_p + Vector3(0, 1.2, 0.2)
	var sp: Vector3 = sur.siperler()[0] + Vector3(0.3, 0, -1.2)
	print("PILOT20YURU set=%s dogus=%s depo=%s gedik_onu=%s ok=%s okcu=%s siper=%s" % ["eski" if sur.eski_mi else "yeni", sur.dogus(), dep_on, g_on, ok_on, ar_on, sp])
	if kare:
		player.face(giust.global_position + Vector3(0, 1.5, 0))
		await _kare("acilis")
	await _yb("dogus_depo", [dep_on], dep_bak, "pile_barrel", "depo" if kare else "")
	var yk := 0
	var siper_ok := false
	while (kare and repair < 9) or (not kare and yk < 3):
		await _yb("depo_gedik_%d" % (yk + 1), [g_on], g_bak, "breach", "gedige_tasima" if kare and yk == 0 else "")
		if kare and repair == 3 and _kare_n < 4:
			await _kare_gedik("onarim_asama2")
		if kare and repair >= 6 and repair <= 8 and not _asama3_ok:
			_asama3_ok = true
			await _kare_gedik("onarim_asama3")
		if kare and repair >= 9:
			await _kare_asama4()
			break
		if kare and repair >= 4 and not siper_ok:
			# top uyarısı: bölümün kendi akışı (_process) ateşler; oyuncu siperin ardında
			siper_ok = true
			await _yb("gedik_siper", [sp], Vector3.INF, "")
			_gun_t = 4.6
			while not _warn:
				await get_tree().process_frame
			player.face(sur.top())
			await _kare("top_uyarisi_siper")
			while _warn:
				await get_tree().process_frame
			await get_tree().create_timer(1.6, false).timeout
			print("PILOT20YURU siperde_devrilme=%d onarim=%d" % [_knocks, repair])
			_gun_t = 9999.0
		yk += 1
		if (kare and repair < 9) or (not kare and yk < 3):
			var pl := _yigin(needed())
			await _yb("gedik_depo_%d" % yk, [pl[0]], pl[1], "pile_" + needed())
	if kare and not _asama4_ok:
		# taşıyıcı ekip de yük getirir: sayaç döngünün dışında (depoya dönerken) 9'a varabilir
		await _yb("depo_gedik_son", [g_on], Vector3.INF, "")
		await _kare_asama4()
	if kare:
		# hücum: gece saati gece yarısına (bölümün kendi _start_assault'u, _process'ten)
		_time = NIGHT * (1.0 - ASSAULT_AT) + 0.2
		while phase != "assault":
			await get_tree().process_frame
		for k in 30:
			await get_tree().process_frame
		player.face(sur.gedik() + Vector3(0, 3.0, 8.0))
		await _kare("hucum_baslangici")
	else:
		phase = "assault"
	await _yb("gedik_oksandigi", [ok_on], ok_bak, "pile_arrows", "")
	if kare:
		await _kare("ok_sandigi")
	await _yb("oksandigi_okcular", [ar_on], ar_bak, "archers", "")
	if kare:
		player.face(archers_p + Vector3(0, 1.4, 1.0))
		await _kare("okcular")
		# tüfek ve gedik düellosu bölümün akışında (test botu); oyuncu gediğin önüne (düello yeri: =yuru'nun son bacağı)
		await _yb("okcular_gedik_duello", [g_on], Vector3.INF, "")
		player.face(sur.gedik() + Vector3(0, 1.4, 0))
		while not _duel_on:
			await get_tree().process_frame
		await get_tree().create_timer(2.5, false).timeout
		await _kare("duello")
		# 2. dalga (TAŞIMA-4): başlangıcı (azaplar ovadan, dolgu ve moloz yamacından geliyor) ve ortası, oyuncunun kamerasından
		while not _dalga2:
			await get_tree().process_frame
		await get_tree().create_timer(2.0, false).timeout
		await _kare("dalga2_baslangic")
		await get_tree().create_timer(7.0, false).timeout
		await _kare("dalga2_orta")
		print("PILOT20KARE BITTI")
		get_tree().quit(0)
		return
	await _yb("okcular_siper", [sp], Vector3.INF, "")
	print("PILOT20YURU siper_korunuyor=%s" % (not _exposed()))
	await _yb("siper_gedik_duello", [g_on], Vector3.INF, "")
	print("PILOT20YURU OZET set=%s bacak=%d takilma=%d dusme=%d etkilesim_yok=%d sure=%.1f yol=%.1f repair=%d arrows=%s" % ["eski" if sur.eski_mi else "yeni",
		_yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["etkilesim_yok"], _yz["sure"], _yz["yol"], repair, _arrows_ok])
	get_tree().quit(0)


## Depodaki yığının önü ve bakılacak yeri (etkileşim alanları SurSetSahne/LandWalls._build_depot ile aynı)
func _yigin(tur: String) -> Array:
	var d := sur.depo()
	match tur:
		"earth":
			return [d + Vector3(0.9, 0, 2.3), d + Vector3(0.9, 0.8, 0.5)]
		"plank":
			return [d + Vector3(3.8, 0, 1.2), d + Vector3(3.8, 0.6, -0.3)]
	return [d + Vector3(-1.8, 0, 1.4), d + Vector3(-1.8, 1.0, -0.2)]


func _yb(ad: String, wps: Array, bak: Vector3, etk: String, ara_kare := "") -> void:
	var t := 0.0
	var i := 0
	var iz := 0.0
	var best := 1e9
	var son := player.global_position
	var yol := 0.0
	var takil := 0
	var dus := 0
	var dus_on := false
	var notlar: Array = []
	if GameState.autotest_variant == "kare":
		# =kare: bacak yürünmez, ışınlanır (yürüyüş =yuru'da ölçülür). Ekranlı yazılımsal GL'de kare başına ≈1,3 sn ve fizik
		# kare başına en çok 8 adım: gerçek yürüyüşle on an saatler sürüyordu. Ara kare bacağın ortasından, hedefe bakarak.
		var son_wp: Vector3 = wps[wps.size() - 1]
		if ara_kare != "":
			var orta := player.global_position.lerp(son_wp, 0.5)
			player.global_position = Vector3(orta.x, sur.zemin_y(orta.x, orta.z) + 0.05 if not sur.eski_mi else orta.y, orta.z)
			player.face(Vector3(son_wp.x, player.global_position.y + 1.2, son_wp.z) if bak == Vector3.INF else bak)
			await _kare(ara_kare)
		player.global_position = son_wp + Vector3(0, 0.05, 0)
		i = wps.size()
	while i < wps.size() and t < 90.0:
		var wp: Vector3 = wps[i]
		player.face(Vector3(wp.x, player.global_position.y + 1.4, wp.z))
		Input.action_press("move_forward")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		yol += Vector2(player.global_position.x - son.x, player.global_position.z - son.z).length()
		son = player.global_position
		var p := player.global_position
		if player.velocity.y < -7.0 and not dus_on:
			dus += 1
			dus_on = true
			notlar.append("DUSME (%.1f,%.1f,%.1f)" % [p.x, p.y, p.z])
		elif player.velocity.y > -2.0:
			dus_on = false
		var dd := Vector2(p.x - wp.x, p.z - wp.z).length()
		if ara_kare != "" and t > 2.2:
			Input.action_release("move_forward")
			await _kare(ara_kare)
			ara_kare = ""
		if dd < best - 0.3:
			best = dd
			iz = t
		if dd < 0.6:
			i += 1
			best = 1e9
			iz = t
		elif t - iz > 8.0:
			takil += 1
			notlar.append("TAKILDI (%.1f,%.2f,%.1f)" % [p.x, p.y, p.z])
			break
	Input.action_release("move_forward")
	for k in 4:
		await get_tree().physics_frame
	var etk_ok := true
	if etk != "":
		player.face(bak)
		for k in 6:
			await get_tree().physics_frame
		if player.focus_id == etk:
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
		else:
			etk_ok = false
			_yz["etkilesim_yok"] += 1
			notlar.append("ETKILESIM_YOK odak=%s" % player.focus_id)
			_on_interact(etk)
		for k in 3:
			await get_tree().physics_frame
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += dus
	_yz["sure"] += t
	_yz["yol"] += yol
	print("PILOT20YURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d etkilesim=%s yuk=%s onarim=%d %s" % [ad, t, yol, takil, dus,
		"tamam" if etk_ok else "YOK", carrying, repair, " ".join(notlar)])


## Bütçe (=butce, pencereli koşu: çizim çağrısı başsızda 0): dört bakışta kare başına çizim çağrısı ve ilkel sayısı (10 kare
## ortalaması). Bakışlar iki sette aynı göreli yerden: peribolos (doğuştan gediğe), gedik ağzı (gedikten ovaya), sur yolu
## (tüfek yeri, hücum görünür), hava (yukarıdan bütün sahne).
func _butce() -> void:
	Engine.time_scale = 1.0
	hud.set_fade(0.0)
	player.frozen = true
	_set_crew(true)
	# --butce_onarim=N: barikat aşaması (TAŞIMA-3: aşama 3–4 görünüşünün bütçesi; yoksa 0, aşama 1)
	var on_ek := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--butce_onarim="):
			repair = int(arg.trim_prefix("--butce_onarim="))
			walls.set_repair(repair)
			on_ek = " onarim=%d asama=%d" % [repair, SurSet.asama_of(repair)]
	var hava := Camera3D.new()
	add_child(hava)
	var bakis := [
		["peribolos", sur.dogus() + Vector3(0, 0.05, 0), sur.gedik() + Vector3(0, 2.0, 0), false],
		["gedik_agzi", (sur.gedik() + Vector3(0, 0, -4.2)) if sur.eski_mi else sur.gedik_onu(), sur.gedik() + Vector3(0, 1.0, 30.0), false],
		["sur_yolu", Vector3(-10.0, sur.dis_yol_y() + 0.05, 15.3 if sur.eski_mi else sur.dis_yol_z()), Vector3(0, sur.teras_y() - 1.0, 28.0), true],
		["hava", Vector3(-30.0, 34.0, -16.0), sur.gedik() + Vector3(0, 0, 12.0), true]]
	for b: Array in bakis:
		assault.visible = b[3]
		assault.process_mode = Node.PROCESS_MODE_INHERIT if b[3] else Node.PROCESS_MODE_DISABLED
		if String(b[0]) == "hava":
			hava.global_position = b[1]
			hava.look_at(b[2], Vector3.UP)
			hava.make_current()
		else:
			player.camera.make_current()
			player.global_position = b[1]
			player.face(b[2])
		for k in 40:
			await get_tree().process_frame
		var dc := 0.0
		var pr := 0.0
		for k in 10:
			await RenderingServer.frame_post_draw
			dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("PILOT20BUTCE sur=%s bakis=%s cizim=%.0f ilkel=%.0f%s" % ["eski" if sur.eski_mi else "yeni", b[0], dc / 10.0, pr / 10.0, on_ek])
		if GameState.shots_dir != "":
			get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join("butce_%s_%s.png" % ["eski" if sur.eski_mi else "yeni", b[0]]))
	get_tree().quit(0)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(20, _outcome)
	await Siege.show_page(hud, 20)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(20)
			if nxt != "":
				GameState.change_scene(nxt)
			else:
				hud.set_fade(1.0)
				await hud.card([[tr("UI_SIEGE_TBC"), 30, Color("f2e6c9")], [tr("UI_SIEGE_TBC_SUB"), 18, Color(1, 1, 1, 0.7)]], 3.5)
				GameState.change_scene("res://scenes/main.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW20_TITLE")
	c.nodes = [
		{"id": "carry", "key": "FLOW20_CARRY", "pos": Vector2(0.5, 0.14)},
		{"id": "arrows", "key": "FLOW20_ARROWS", "pos": Vector2(0.3, 0.32)},
		{"id": "noarrows", "key": "FLOW20_NOARROWS", "pos": Vector2(0.7, 0.32)},
		{"id": "20.1", "key": "FLOW_20_1", "pos": Vector2(0.2, 0.58), "outcome": true},
		{"id": "20.2", "key": "FLOW_20_2", "pos": Vector2(0.5, 0.58), "outcome": true},
		{"id": "20.3", "key": "FLOW_20_3", "pos": Vector2(0.8, 0.58), "outcome": true},
	]
	c.edges = [["carry", "arrows"], ["carry", "noarrows"]]
	for a in ["arrows", "noarrows"]:
		for o in ["20.1", "20.2", "20.3"]:
			c.edges.append([a, o])
	c.taken["carry"] = true
	c.taken["arrows" if _arrows_ok else "noarrows"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH20_STATS") % [_knocks, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("20"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "20.1", "tape": "20.2", "late": "20.3", "hit": "20.1", "lose": "20.3", "niko_idle": "20.1",
		"idle": "20.3"}.get(v, "20.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("20", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	# Yenilgi testi: oyuncu düelloda yere düşmüş ve düello kaybedilmiş olmalı
	if v.ends_with("lose"):
		ok = ok and player.downs >= 1 and not _duel_won
	if v == "hit":
		ok = ok and _knocks >= 1
	# niko_idle/idle: Tolga yalnız beş yük getirir; gediği Niko tamamlar (Niko'suz yarım kalır)
	ok = ok and (niko != null) == v.begins_with("niko")
	if v == "niko_idle":
		ok = ok and _niko_loads >= LandWalls.STAGES - 5
	# Tüfek (hücum sonuna kadar yaşanan varyantlarda; =late gece biter, =niko_idle gedik gece yarısından önce kapanır):
	# en az üç atış, en az bir isabet
	if v != "late" and v != "niko_idle":
		ok = ok and gun_shots >= 3 and gun_hits >= 1
		# Düşman tüfekçisi: en az bir atış; bot kaçar (=lose'da kaçmaz, yine de ateş edilmiş olmalı)
		ok = ok and gunner_shots >= 1 and (gunner_dodged >= 1 or v.ends_with("lose"))
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s, knocks=%d, duel=%s, downs=%d, repair=%d)" % [expected, _outcome, not page.is_empty(), _knocks, _duel_won, player.downs, repair])
	if _ceset:
		print(_ceset.ozet("bolum=%s variant=%s" % ["20", v]))
	print("AUTOTEST %s chapter=20 variant=%s outcome=%s repair=%d knocks=%d arrows=%s gun=%d/%d gunner=%d/%d niko=%d sur=%s" % ["PASS" if ok else "FAIL", v,
		_outcome, repair, _knocks, _arrows_ok, gun_hits, gun_shots, gunner_dodged, gunner_shots, _niko_loads, "eski" if sur.eski_mi else "yeni"])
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
	phase = "work"
	repair = 5
	walls.set_repair(repair)
	player.global_position = sur.depo() + Vector3(-3.0 if sur.eski_mi else 3.0, 0.05, 4.0)
	await get_tree().create_timer(0.6, false).timeout
	player.face(sur.gedik() + Vector3(0, 2.0, 0))
	_pick("earth")
	await _shot("c20_01_carry.png")
	_warn = true
	hud.set_qte(tr("UI_QTE20_COVER"))
	player.global_position = sur.siperler()[0] + Vector3(0.3, 0.05, -1.6)
	player.face(sur.top())
	walls.fire_flash()
	await _shot("c20_02_cover.png")
	hud.set_qte("")
	var top := Camera3D.new()
	add_child(top)
	top.global_position = Vector3(18, 16, -8)
	top.look_at(sur.gedik() + Vector3(-2, 0, 0), Vector3.UP)
	top.make_current()
	await _shot("c20_03_overview.png")
	walls.make_dawn(0.01)
	repair = LandWalls.STAGES
	walls.set_repair(repair)
	player.camera.make_current()
	_drop()
	player.global_position = sur.gedik() + Vector3(1.5, 0.05, -7.5) if sur.eski_mi else sur.gedik_onu() + Vector3(-1.5, 0.05, -4.0)
	player.face(sur.gedik() + Vector3(0, 2.4, 0))
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c20_04_dawn.png")
	hud.visible = false
	walls.set_repair(7)
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = sur.gedik() + Vector3(4.5 if sur.eski_mi else -4.5, 1.4, -6.5)
	cv.look_at(sur.gedik() + Vector3(-1.0, 2.2, 0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	giust.global_position = sur.on_rubble(sur.gedik() + Vector3(-1.5, 0, -3.2))
	await _shot("c20_cover.png")
	get_tree().quit()
