extends Node3D
## Soğuk açılış (yeni oyunun ilk dakikası): 29 Mayıs 1453, gece 01.30, kara surlarındaki gedik.
##
## Oyuncu doğrudan kuşatmanın en büyük gecesinde başlar: kolunun altında ok demetleri, ok yağmuru altında gedikteki okçulara
## koşar. Gözcü "Büyük top! Siper!" diye bağırır, gülle arkasına düşer; Tolga havaya savrulurken kare donar
## (renkler solar, "TOLGA · hasar tespit uzmanı" yazısı). Tolga seyirciye döner: "Muhtemelen buraya nasıl geldiğimi
## merak ediyorsunuz." Nihat telsizden araya girer: "Bu sayfa henüz yazılmadı. Geri sarıyoruz." Görüntü kaset gibi
## geri sarılır ve oyun garajda başlar ("Beş hafta önce").
## Bu an oyunda gerçekten gelir: Bölüm 26 (Şafak), Bizans tarafı. Osmanlı tarafını seçen oyuncu için Nihat'ın sözü
## doğrudur: sayfa henüz yazılmamıştır.
##   --chapter=0 --autotest[=next|yuru|kare]   (next: bittiğinde Bölüm 1'e geçer; yuru: gerçek Player botu START → LINE;
##                                            kare: oyuncu kamerasından altı an + bütçe)
##   --eskisur[=0]   eski set (LandWalls) — geri dönüş anahtarı (karar 13); anahtarsız: yeni İstanbul kara suru,
##                   Mesoteikhion kesimi (SurSetSahne + bölüm bağdaştırıcısı SurSet; docs/SUR_SOZLESME.md)

const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const GedikOnarimRef := preload("res://scripts/world/ist/sur_oyun_parca.gd").GedikOnarim
const Donus := preload("res://scripts/npc/donus.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const Gecit := preload("res://scripts/level/gedik_gecidi.gd")
const Yigilma := preload("res://scripts/npc/yigilma.gd")
const Yuk := preload("res://scripts/level/elde_yuk.gd")
const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const TOLGA := {"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez", "skin": Color("e6ad88")}
const START := Vector3(7.0, 0.05, 4.0)
## Ok demetlerinin götürüleceği savunucu sırası (gediğin içi)
const LINE := Vector3(-0.6, 0.0, 11.4)
## Donan karede Tolga'nın (havadaki) yeri: gedik önündeki açık peribolos
const STAGE := Vector3(3.0, 0.0, 8.6)
## Yeni set (TAŞIMA-3): gediğin SAĞINDA iç kule peribolosa taşar (x −2,8…12,2, z ≤ 8): eski START (7; 4) kulenin içine düşer.
## Depo ve taşıyıcı şeridi gediğin solunda (SurSet.depo). Koşu yine depo yanından gediğe, peribolosu çaprazlama: START
## deponun önü, LINE gediğin önündeki savunucu sırası (barikatın toprak setinin kutusu z 12,0–13,2: sıra onun şehir yanında).
## START → LINE 10,1 m (eski 10,6). Donan kare gediğin solunda, aynalı (kamera peribolos boyunca −x'e bakar): eski kadrajın
## sağında iç kule kadrajı kapatırdı.
const START_YENI := Vector3(-8.6, 0.05, 4.4)
const LINE_YENI := Vector3(-0.6, 0.0, 10.6)
const STAGE_YENI := Vector3(-3.0, 0.0, 8.6)
const GIUST_YENI := Vector3(-4.6, 0.0, 11.0)
## Ok demetlerinin durduğu yer: açılış kadrajında, oyuncunun üç metre önünde. Oyuncu demetleri kendi alır (E): emir o arada biter
const DEMET_YENI := Vector3(-6.9, 0.0, 6.9)
## Savunucu sırası (6 kişi): işçilerin (barikatın dibi, x ±2,4 z 11,3) önünde ve aralarında, taşıyıcıların varış yerini
## (gedik önü, x 0, z 10,4) açık bırakarak; işçilere ≥ 1,1 m (ilk denemede x −2,3: VISAUDIT overlap … WallFight{hammer})
const SAVUNUCU_YENI := [Vector3(-4.9, 0, 10.05), Vector3(-3.2, 0, 10.4), Vector3(-1.3, 0, 10.8), Vector3(1.3, 0, 10.8),
	Vector3(3.3, 0, 10.5), Vector3(2.4, 0, 10.1)]
## Bölüm sabiti: true → eski set (geri dönüş; komut satırında --eskisur ile de)
const ESKI_SUR := false
## Savunucu sırasındaki okçular (SAVUNUCU_YENI sırası): teslim yerinin iki yanı
const OKCU_SIRA := [1, 2, 3, 5]
## Demet götürülen iki okçu (OKCU_SIRA'daki yeri): önce gediğin öbür yanındaki, sonra siperin yanındaki
const DEMET_OKCU := [2, 0]
## Okçuya bu kadar yaklaşınca demet ona iner (1,9 m'de savunucuların arasında sıkışan oyuncu işaretin dibinde bekliyordu)
const TESLIM_M := 2.5
## Gözcünün bağırışından topun ateşine kadar oyuncunun sipere koşma süresi (sn)
const SIPER_SN := 3.6
## Donan karenin patlaması (stage_p'ye göre, x aynalı): topçuların barut fıçıları burada durur, gülle onların üstüne iner
const PATLAMA := Vector3(5.8, 0.2, 1.3)
const BARUT := [[Vector3(-0.35, 0, -0.1), 20.0], [Vector3(0.36, 0, 0.12), 95.0], [Vector3(-0.02, 0, 0.62), 210.0]]
## Büyük topun güllesi: ufuktan kalkar, gediğin kırık kenarına çarpar, oradan fıçılara düşer. Çıkış (gediğe göre), çarptığı yer
## (gediğin sol kenarına göre), [bekleme, uçuş, düşüş] süreleri (sn)
const GULLE_CIKIS := Vector3(3.0, 19.0, 42.0)
const GULLE_KENAR := Vector3(-0.1, 4.6, -0.2)
const GULLE_SN := [0.28, 0.66, 0.46]
const GULLE_R := 0.34
## Oku biten okçular boş durmaz: oyuncuya el eder, ovayı gösterir (sırayla)
const OKCU_BEKLER := ["point", "shrug"]
const OKCU_SESLEN := 9.0      # m: demetle bu kadar yaklaşana oku bekleyen hep bakar
## Hiç kımıldamayan oyuncu: büyük top yine ateşlenir (sn)
const BEKLEME_SN := 45.0
## Yeni sette ek hücum merdivenleri (Assault.ek_merdiven): x, korkuluğun üstüne ek taşma (m). Açılış kadrajında (START → LINE)
## dış sur x > 4,5 kadrajın üst ortasında görünür (6,4 ve 14,4; yer yazısının üstünde), donma kadrajında x −20 (x −6,3 denendi:
## sabit bakışın bütçesini eskinin üstüne çıkarıyordu, anahtar karede görünmüyordu)
const EK_MERDIVEN_YENI := [{"x": 6.4, "uzat": 1.8}, {"x": 14.4, "uzat": 1.4}, {"x": -20.6, "uzat": 1.3}]
## Yeni sette açılış kadrajındaki yaralılar ve koşanlar (BattleExtras şeridi): [a, b, en, koşan, yatan, siperde, (yalnız ad)].
## Taşıyıcı şeridi (depo → gedik önü) ve oyuncunun yolu (START → LINE) dışında: dış surun eteği önü, gediğin iki yanı (kadrajın
## sağı ve solu; tests/_ist/tasima4_kadraj.gd ile seçildi)
const SERIT_YENI_EK := [[Vector3(-10.9, 0, 11.4), Vector3(-8.2, 0, 11.7), 0.6, 0, 4, 0, 3150], [Vector3(7.4, 0, 12.4), Vector3(10.6, 0, 12.5), 0.8, 1, 3, 0, 3160],
	[Vector3(-7.0, 0, 12.5), Vector3(-4.9, 0, 12.8), 0.6, 0, 3, 0, 3170],       # donma karesinde patlamanın 3 m dışı (yakındakiler gizlenir)
	[Vector3(-7.0, 0, 2.9), Vector3(-5.2, 0, 3.3), 0.5, 0, 3, 0, 3180]]         # donma karesinin sağı, kalas yığınının yanı (yoldan ≥ 2,2 m)
## Gedikten sızanlarla göğüs göğüse çarpışan iki çift (Osmanlı, savunucu): biri setin yarığında, biri gediğin sağında, oyuncunun
## yolundan ≥ 2,5 m (soldaki çift oyuncunun saklanacağı siperin tam dibinde dövüşüyordu, kimse de aldırmıyordu)
const CARPISAN_YENI := [[Vector3(0.75, 0, 14.3), Vector3(-0.5, 0, 13.7)], [Vector3(8.6, 0, 9.65), Vector3(7.0, 0, 9.4)]]
## Yeni sette donma karesinde kameradan bu uzaklığın (m) ötesindeki figüranlar gizlenir (bütçe; bkz. _freeze)
const DONMA_UZAK_YENI := 22.0
## Yeni sette donma kadrajının sağındaki iç kulenin batı yüzüne (x −2,8) dayalı merdiven: ayak, tepe (oyuncu yolundan ≥ 2 m)
## Kulenin köşesinden içeride, duvarda yana kaymış: köşeden taşıp boşlukta dimdik duruyor gibi okunuyordu
const MERDIVEN_KULE_YENI := [Vector3(-4.95, 0.0, 4.35), Vector3(-3.05, 4.7, 2.95)]

## Bölüm bağdaştırıcısı: sette yer soran her şey buradan (eski: LandWalls sabitleri; yeni: SurOyun sorguları)
var sur: SurSet
var start_p := START
var line_p := LINE
var stage_p := STAGE
var demet_p := START.lerp(LINE, 0.35)
## Donan karenin yönü: eski +x (kamera gediğin solunda, sağa bakar), yeni −x (aynalı)
var _ayna := 1.0

var world: Node3D
var walls: LandWalls
var assault: Assault
var player: Player
var hud: Hud
var giust: Person
var _carpisan: Array[Duelist] = []
var phase := "intro"
var _carry: Node3D
var _demet: Node3D                    # yerdeki demetler (alınınca kalkar)
var _barut: Array[Node3D] = []        # patlayacak fıçılar
var _alindi := false
var _verilen := 0                     # ok götürülen okçu sayısı (0..2)
var _alan: Array[Person] = []         # oku gelenler
var _savunucular: Array[Person] = []
var _isi: Node
var _geri: Array = []                 # geri sarmada yerine dönenler: [düğüm, ilk dönüşümü]
var _patlama: Array[Node] = []        # geri sarmada içine çekilen patlama
var _savrulan_ok: Node3D
var _okcular: Array[Person] = []       # gedikteki okçular: oku gelince atmaya başlar
var _nisancilar: Array[Node] = []
var _kosu_t := 0.0
var _shield: Node3D
var _volley_t := 1.2
var _overlay: ColorRect
var _mat: ShaderMaterial
var _caption: Control
var _place: Label
var _place_tw: Tween
## Yer/tarih yazısının yazılış süresi (sn). 1,4 iken bot/PACE koşusunda (yazı 1,7-2,0 sn'de söner) tam yazıldıktan sonra
## ekranda 1,6-1,9 sn kalıyordu; 0,8 ile en az 2,0 sn (ölçüm: PLACE_OUT).
const PLACE_WRITE := 0.8
var _place_age := -1.0       # yazı başladığından beri oyun zamanı (sn); -1 = başlamadı
var freeze_cam: Camera3D
var froze := false


func _ready() -> void:
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(func(id: String) -> void: hud.set_prompt(tr("UI_PROMPT0_TAKE") if id == "demet" and not _alindi else ""))
	player.interacted.connect(func(id: String) -> void:
		if id == "demet":
			_demet_al())
	hud.set_fez(true)
	hud.set_signal(0)
	world = Node3D.new()
	add_child(world)
	var t_kur := Time.get_ticks_usec()
	sur = SurSet.sec("0", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		walls = ss
		start_p = START_YENI
		line_p = LINE_YENI
		stage_p = STAGE_YENI
		demet_p = DEMET_YENI
		_ayna = -1.0
	walls.assault_mode = true
	world.add_child(walls)
	preload("res://scripts/level/savas_alani.gd").hendek.call_deferred(walls)
	walls.set_repair(LandWalls.STAGES - 2)
	if not sur.eski_mi:
		Gecit.ac(walls)      # gülle setin ortasını yarmış: ilk dalganın sızdığı yer (set boydan boya kapalıyken içeride düşman vardı)
	walls.auto_cover = false
	var t_set := Time.get_ticks_usec()
	_build()
	_build_overlay()
	if GameState.autotest:
		# kurulum ölçümü (karar 12; oyunun ilk dakikası): set (sur + ova + dekor) ve bölümün kendi kurulumu
		print("TASIMA0KURULUM sur=%s set_ms=%.0f bolum_ms=%.0f toplam_ms=%.0f" % ["eski" if sur.eski_mi else "yeni",
			(t_set - t_kur) / 1000.0, (Time.get_ticks_usec() - t_set) / 1000.0, (Time.get_ticks_usec() - t_kur) / 1000.0])
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 2.5
	_run()


func _build() -> void:
	giust = Person.new({"face": "giustiniani", "coat": Color("8a8e96"), "pants": Color("3a3a40"), "hat": "condottiero",
		"beard": true, "skin": Color("e0b08a")})
	giust.position = LandWalls.on_rubble(LandWalls.BREACH + Vector3(-4.2, 0, -3.0)) if sur.eski_mi else sur.on_rubble(GIUST_YENI)
	world.add_child(giust)
	giust.look_target = player
	if not sur.eski_mi:
		BattleExtras.kilic_ver(giust)
		_carpistir()
	for i in 6:
		var d := Person.new({"coat": [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96")][i % 3], "pants": Color("3a2a22"), "hat": "helm",
			"beard": i % 2 == 0, "mustache": true, "n": 40 + i})
		d.set_meta("no_talk", true)
		d.set_meta("spk", "SPK_DEFENDER")       # "Oklar!": kartta en yakın savunucu
		if i in OKCU_SIRA:
			d.set_meta("gderi_tip", "biz_okcu")      # hedef "okçulara götür" diyor: sırada yaylı adam yoktu
		# Barikatın arkasında (tabyanın içinde değil)
		d.position = LandWalls.on_rubble(LandWalls.BREACH + Vector3(-3.2 + i * 1.3, 0, -2.7 - (i % 2) * 0.35)) if sur.eski_mi \
			else sur.on_rubble(SAVUNUCU_YENI[i])
		if not sur.eski_mi:
			d.set_meta("no_yield", true)       # yerinde durur: gelen taşıyıcı onu barikata itmesin (tasima2 2a'nın aynısı)
		world.add_child(d)
		_savunucular.append(d)
		if i in OKCU_SIRA:
			d.equip("bow")      # yüzü ovaya: oku bekleyen sırası gelince oyuncuya döner (_okcu_bekler)
			_okcular.append(d)
		else:
			d.equip("spear_shield")      # düşmandan iki metre ötede elleri boş duruyorlardı
	# Surun önü: sancaklı ordu, sura koşan dalgalar, merdivenler, bataryalar, surda savunanlar, ok yağmuru
	assault = Assault.new()
	assault.icten = true
	assault.ilk_dalga = true      # "Birinci dalga": azap ve başıbozuk (yeniçeriler son dalgada; Bölüm 26 da böyle)
	assault.sur = sur
	# yeni sette ordu ova kaydırmasıyla aynı yerde dursun: alan hendeğin uzak yakasına kadar (eski 36 ↔ yeni ova_z0)
	assault.keep = Rect2(-40.0, -10.0, 80.0, 36.0) if sur.eski_mi else Rect2(-40.0, -10.0, 80.0, 36.0 + sur.ova_ofs().z)
	assault.live_span = 30.0
	if not sur.eski_mi:
		# açılış kadrajında (START'tan gediğe bakış: dış sur x −8…−4,5) ve donma karesinde dış sura dayalı hücum merdivenleri;
		# uçları korkuluğun üstüne taşar, tepeye varan tırmanan savunanın mızrağıyla geri düşer (TAŞIMA-4: açılış eskisi
		# kadar destansı olsun; eskide sur yolunda merdiven ve tepede çatışma kadrajın ortasındaydı)
		assault.ek_merdiven = EK_MERDIVEN_YENI
	world.add_child(assault)
	assault.build()
	# Sur yolu dolu, iç surun üstü de (Bölüm 26 gibi). Yeni sette yalnız kazanların yeri boş (eskinin x 13–19 kulesi yeni sette
	# yok; eskinin geniş kazan aralıkları açılış kadrajındaki tek sur yolu parçasını boşaltıyordu: kadrajda 2 m sur yolu kalıyordu)
	var bos: Array = [Vector2(13.0, 19.0), Vector2(-10.4, -6.8), Vector2(6.8, 10.4)] if sur.eski_mi else [Vector2(-9.5, -7.7), Vector2(7.7, 9.5)]
	Garrison.land_walls(world, bos, [Vector2(-30.0, 30.0)], [], 26, 46.0, true, true, true, sur)
	if not sur.eski_mi:
		# dış sur yolunda meşaleler (kazanların yanı) ve surun ardından (teras, hendek) yükselen dumanlar: gece hücumunun
		# ışığı ve dumanı kadrajda (eskide sur yolu meşaleleri ve yangın dumanı)
		for tx: float in [-9.4, 9.4]:          # kazanların yanında (Garrison bu aralıklara adam koymaz)
			Night.torch(world, Vector3(sur.dis_yol_x(tx), sur.dis_yol_y(), sur.dis_yol_ic_z()), 1.6)
		_dekor_merdiven(world, MERDIVEN_KULE_YENI[0], MERDIVEN_KULE_YENI[1])
		load("res://scripts/level/savas_alani.gd").hendek.call_deferred(world)      # peribolos çiğnenmiş toprak (baştan başa yuvarlak çakıldı)
		for dm: Vector3 in [Vector3(-9.0, sur.teras_y(), sur.dis_sur_z1() + 4.0), Vector3(-2.5, sur.teras_y(), sur.hendek_z0() + 3.0),
				Vector3(-16.0, sur.teras_y(), sur.dis_sur_z1() + 6.0)]:
			Vfx.smoke_wisp(world, dm, 14.0, Vector3(0.6, 0, -0.25))
	var fight := WallFight.new()
	fight.sur = sur
	world.add_child(fight)
	for sx: float in [-1.0, 1.0]:
		fight.add_cauldron(Vector3(sx * 8.6, sur.dis_yol_y(), sur.dis_yol_z()), 2640 + int(sx))
	if sur.eski_mi:
		fight.add_carriers(LandWalls.DEPOT + Vector3(-2.6, 0, 2.6), LandWalls.BREACH + Vector3(0, 0, -3.4), 4, 2650)
		fight.add_builders(LandWalls.BREACH + Vector3(0, 0, -2.6), 2, 2660)
		Garrison.squad(world, Vector3(-18.0, 0, 8.0), 5, 2, 0.0, 2610, "spear_shield", true)
		Garrison.squad(world, Vector3(22.5, 0, 9.0), 4, 2, 0.0, 2620, "spear_shield", true)
	else:
		# Bölüm 20'nin yeni yerleşimi: taşıyıcılar depodan (gediğin solu) gedik önünün 0,4 m gerisine, işçiler barikatın dibinde
		# (gedik önü + 1,1), iş başındaki işçi itilmez (taşıyıcı kalabalığı onu barikatın kutusuna itiyordu; tasima2 2a)
		fight.add_carriers(sur.depo() + Vector3(-2.6, 0, 2.6), sur.gedik_onu() + Vector3(0, 0, -0.4), 4, 2650)
		fight.add_builders(sur.gedik_onu() + Vector3(0, 0, 1.1), 2, 2660)
		for c in fight.get_children():
			if c is Person and String((c as Person).activity) in ["hammer", "chop"]:
				c.set_meta("no_yield", true)
		# yedek bölükler: sol ateş halkasının önü ve iç kulenin ötesi (eski −18 / 22,5; kule x −2,8…12,2 z ≤ 8)
		Garrison.squad(world, Vector3(-20.0, 0, 7.6), 5, 2, 0.0, 2610, "spear_shield", true)
		Garrison.squad(world, Vector3(22.5, 0, 9.0), 4, 2, 0.0, 2620, "spear_shield", true)
	# Gerçek savaş: kalkanını başına kaldırıp koşanlar, ok yiyip devrilenler, yerde oklanmış yatanlar, gedikte
	# kalkan kalkana duranlar (oyuncunun yolunu kesmeyen şeritlerde)
	# (Arka şerit depoda biter: eskiden depoyu, toprak yığınını ve fıçıları içinden geçerek kesiyordu.)
	var lanes: Array = [[Vector3(-17.5, 0, 2.4), Vector3(3.0, 0, 2.4), 1.4, 11, 5, 0], [Vector3(6.5, 0, 12.6), Vector3(26, 0, 12.6), 1.2, 6, 3, 0],
			[Vector3(-26, 0, 12.6), Vector3(-6.5, 0, 12.6), 1.2, 6, 3, 0], [START + Vector3(-2.2, 0, 3.0), LINE + Vector3(2.4, 0, -3.0), 3.0, 0, 4, 0]]
	if not sur.eski_mi:
		# yeni peribolos (z 2,4–10,6; sur dibi etekleri dışında): arka şerit deponun solunda biter (iç kulenin ve deponun
		# içinden geçmesin), sur boyu şeritler dış surun eteğinin önünde (z 9,8). Eskinin ok yolu yanındaki dört yaralısı sol
		# sur boyu şeride katıldı: yeni START ile iç kule arasında yer yok, koşunun ilk karesinde kameranın dibinde
		# kalıyorlardı (yanlarındaki kutu biçimli enkazla; kare/c0_yeni ilk tur an_01)
		lanes = [[Vector3(-25.0, 0, 3.4), Vector3(-15.6, 0, 3.4), 1.4, 11, 5, 0], [Vector3(10.8, 0, 9.8), Vector3(26, 0, 9.8), 1.2, 6, 3, 0],
			[Vector3(-26, 0, 9.8), Vector3(-10.5, 0, 9.8), 1.2, 6, 7, 0]]
		for e: Array in SERIT_YENI_EK:
			lanes.append(e.slice(0, 6))
	for lane: Array in lanes:
		var bx := BattleExtras.new()
		world.add_child(bx)
		bx.assault = assault
		bx.hit_every = 1.8
		bx.populate(lane[0], lane[1], lane[2], lane[3], lane[4], lane[5], 3100 + int(lane[0].x))
	# Sur içi kargaşa (Bölüm 26'daki gibi): koşuşan yedekler, kaçan halk, yaralısının başına çökenler. Oyuncunun ok taşıdığı
	# yol (başlangıç → gedik hattı), gediğin arkası, depo ve merdiven ayakları boş kalır.
	var chaos := SiegeChaos.new()
	chaos.player = player
	chaos.area = Rect2(-44.0, 1.4, 88.0, 10.6) if sur.eski_mi else sur.peribolos()
	chaos.static_clear_x = 12.0
	chaos.bells = true
	chaos.seed = 29
	chaos.civ_ratio = 0.0      # savunanlar sur arasına girince iç kapılar kilitlendi: orada koşuşan halk yoktu
	chaos.avoid = [[Vector3(0, 0, 14.0), 5.4], [sur.depo(), 3.0], [Vector3(-8.0, 0, 12.2), 1.8], [Vector3(8.0, 0, 12.2), 1.8],
		[start_p, 2.0], [line_p, 2.4], [stage_p, 2.2], [demet_p, 1.8]]
	chaos.avoid_lines = [[start_p, line_p, 1.6], [start_p, demet_p, 1.4], [demet_p, _okcu_yeri(0), 1.6], [demet_p, _okcu_yeri(1), 1.6]]
	if not sur.eski_mi:
		chaos.avoid += sur.peribolos_engelleri()
		for m: Vector3 in sur.siperler():
			chaos.avoid.append([m + Vector3(0, 0, 0.6), 2.0])
		chaos.avoid_lines.append([sur.depo(), sur.gedik_onu(), 1.6])        # taşıyıcı şeridi
		chaos.avoid.append([_patlama_yeri(), 2.4])           # donan karenin patlama yeri
		for b: Array in BARUT:
			var f: Node3D = Mutfak.esya(world, "esya_barut_fici", sur.on_rubble(_patlama_yeri() * Vector3(1, 0, 1) + b[0]), Vector3(0.62, 0.74, 0.62), b[1])
			if f:
				_barut.append(f)
				Mutfak.kati(world, Vector3(0.5, 0.74, 0.5), f.position + Vector3(0, 0.37, 0), b[1])
		chaos.avoid.append([Vector3(-3.6, 0, 5.0), 3.2])
		for c: Array in CARPISAN_YENI:
			chaos.avoid.append([((c[0] as Vector3) + c[1]) * 0.5, 2.0])
		preload("res://scripts/level/savas_alani.gd").yakin_artik(world, Vector3(-3.6, 0, 5.0), 0.0, 31)      # açılışta oyuncunun önü bomboştu
	world.add_child(chaos)
	if GameState.autotest and not sur.eski_mi:
		# yerleşim denetimi: set noktaları SurOyun.engeller()'in (kule + etek, merdiven, sur gövdesi, poterna…) dışında mı
		var noktalar := {"demet": demet_p, "start": start_p, "line": line_p, "stage": stage_p, "giust": GIUST_YENI, "patlama": _patlama_yeri(),
			"kamera": stage_p + Vector3(4.2, 0, 0.9), "bolük0": Vector3(-20.0, 0, 7.6), "bolük1": Vector3(22.5, 0, 9.0)}
		for i in SAVUNUCU_YENI.size():
			noktalar["savunucu%d" % i] = SAVUNUCU_YENI[i]
		var kotu := 0
		for ad: String in noktalar:
			if sur.engelde(noktalar[ad]):
				kotu += 1
				print("TASIMA0ENGEL %s %s" % [ad, noktalar[ad]])
		print("TASIMA0ENGEL OZET nokta=%d engelde=%d" % [noktalar.size(), kotu])
	# Başın üstünde kalkan (birinci şahıs: ekranın üst solunda, alttan görünür)
	# 26 Aralık: kalkan dekordu (hep havada, hiçbir oku tutmuyordu). Artık sırtta; C basılıyken başın üstüne kalkar, ok saplanır
	if is_instance_valid(player.get("kalkan")):
		player.kalkan.ver("biz")
	else:
		var sh := Node3D.new()
		sh.position = Vector3(-0.44, 0.34, -0.78)
		sh.rotation = Vector3(-1.05, 0.0, 0.35)
		sh.scale = Vector3.ONE * 0.75
		player.camera.add_child(sh)
		player.free_hold = sh.position + Vector3(0.08, -0.2, 0.12)       # sol el kalkanı başın üstünde tutar (havada duruyordu)
		load("res://scripts/npc/kavrama.gd").model_tak(Blades.shield(sh, Color("7a2a24"), Color("9aa0a8")), "shield_biz")      # ASCI 44: düz diskti
		Props.strip_outlines(sh)
		_shield = sh
	# Ok demetleri (gedikteki okçulara; 29 Mayıs gecesi okçuların oku tükeniyordu): yerde durur, oyuncu alır
	_demet = Node3D.new()
	_demet.position = sur.on_rubble(demet_p) if not sur.eski_mi else demet_p
	world.add_child(_demet)
	for k in 2:
		var yd := BattleExtras.arrow_bundle(_demet)
		yd.position = Vector3(k * 0.24 - 0.12, 0.1, k * 0.08)
		yd.rotation.y = 0.35 - k * 0.5
	# Kutu göz boyunu geçer: demetin dibinde karşıya bakan da istemi görür (yalnız yere bakınca çıkıyordu)
	Props.interactable(_demet, "demet", Vector3(1.4, 1.9, 1.4), Vector3(0, 0.9, 0))


func _patlama_yeri() -> Vector3:
	return stage_p + Vector3(PATLAMA.x * _ayna, PATLAMA.y, PATLAMA.z)


func _okcu_yeri(i: int) -> Vector3:
	return SAVUNUCU_YENI[OKCU_SIRA[DEMET_OKCU[i]]] if not sur.eski_mi else line_p


## Demetler yerden sağ ele gelir: yumruk ipinden tutar, sol el kalkana boş kalır
func _demet_al() -> void:
	if _alindi or phase != "run":
		return
	_alindi = true
	var nereden: Array = []
	if is_instance_valid(_demet):
		for d in _demet.get_children():
			if d is MeshInstance3D:
				nereden.append((d as Node3D).global_transform)
		_demet.queue_free()
	hud.set_prompt("")
	_carry = Yuk.al(player, "demet_sag", {"nereden": nereden})
	_hedef_yaz()


## Şu an gidilecek yer: önce demet, sonra oku gelmemiş okçu
func _hedef_yer() -> Vector3:
	if not _alindi:
		return demet_p + Vector3(0, 0.5, 0)
	for i: int in DEMET_OKCU:
		if not _okcular[i] in _alan:
			return _okcular[i].global_position + Vector3(0, 1.4, 0)
	return line_p + Vector3(0, 1.4, 0)


func _hedef_yaz() -> void:
	hud.set_objective(tr("UI_OBJ0_ARROWS_K") % _verilen if _alindi else tr("UI_OBJ0_TAKE"), _hedef_yer())


## Demet okçunun ayağının dibine iner; o okçu ve yanındaki hemen gediğin üstünden atmaya başlar
func _ver(k: Person) -> void:
	_alan.append(k)
	_verilen += 1
	if _carry and _carry.get_child_count() > 0:
		var bd := _carry.get_child(_carry.get_child_count() - 1) as Node3D
		var yer := k.global_position + k.global_transform.basis.x * 0.42 + Vector3(0, 0.1, 0)
		bd.reparent(world, true)
		var tw := bd.create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(bd, "global_position", yer + Vector3(0, 0.55, 0), _hizli(0.22))
		tw.tween_property(bd, "global_position", yer, _hizli(0.16)).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(bd, "global_rotation", Vector3(0, k.global_rotation.y + 0.3, 0), _hizli(0.16))
		tw.tween_callback(func() -> void: Audio.sfx_at("cuval", k, -14.5, 1.10))
	k.emote("nod")
	var s := _okcular.find(k)
	_okcu_atar(k, 0.55)
	_okcu_atar(_okcular[s + 1 if s % 2 == 0 else s - 1], randf_range(0.75, 1.0))
	if _verilen >= DEMET_OKCU.size():
		if _carry:
			Yuk.birak(player, _carry)
			_carry = null
		phase = "delivered"
	else:
		_hedef_yaz()


func _hizli(sn: float) -> float:
	return 0.05 if Stage.fast() else sn


## Dekor merdiven (tırmanılmaz, çarpışmasız): iki yuvarlak dikme ve yuvarlak basamaklar; ayak zeminde, tepe duvara dayalı
func _dekor_merdiven(par: Node3D, ayak: Vector3, tepe: Vector3) -> void:
	var l := Node3D.new()
	par.add_child(l)
	var yv := (tepe - ayak).normalized()
	var yan := yv.cross(Vector3.UP).normalized()
	l.transform = Transform3D(Basis(yan, yv, yan.cross(yv)), ayak)
	var boy := ayak.distance_to(tepe)
	# tek ağ (dikmeler ve basamaklar yuvarlak çubuk; GedikOnarim._cubuk ile): tek çizim çağrısı
	var ag = SurSetSahne.KULE.Ag.new()
	for sx: float in [-0.3, 0.3]:
		GedikOnarimRef._cubuk(ag, Vector3(sx, 0, 0), Vector3(sx, boy + 0.4, 0), 0.05, 6, Color(0.9, 0.84, 0.76))
	for k in int(boy / 0.4):
		GedikOnarimRef._cubuk(ag, Vector3(-0.31, 0.3 + k * 0.4, 0), Vector3(0.31, 0.3 + k * 0.4, 0), 0.03, 5, Color(1, 1, 1))
	ag.mesh_ekle(l, Props.mat(Color("8a6440"), 0.0, false, "wood"), "Ahsap_KuleMerdiveni")


## Donan kare efekti (renk solması, kenar kararması) ve geri sarma (satır kayması, parazit).
func _build_overlay() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 4
	add_child(cl)
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float rewind = 0.0;
uniform vec2 tolga_yer = vec2(-5.0);
uniform vec2 tolga_boy = vec2(0.1, 0.4);
void fragment() {
	vec2 uv = SCREEN_UV;
	float band = step(0.5, fract(uv.y * 70.0 + TIME * 24.0));
	uv.x += rewind * (sin(uv.y * 38.0 + TIME * 55.0) * 0.012 + (band - 0.5) * 0.006);
	vec3 c = texture(screen_tex, uv).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	// Ateş (parlak, sıcak) renginde kalır: sepyanın içinde patlama parlar
	float fire = smoothstep(0.35, 0.6, c.r - c.b) * smoothstep(0.8, 0.97, c.r);
	// ASCI 44: Tolga (kartın adı) renginde kalır: çevresi yumuşak elips; solan dünya da çamur gibi kararmasın diye açılır
	vec2 td = (SCREEN_UV - tolga_yer) / max(tolga_boy, vec2(0.001));
	float renkli = max(fire * 0.85, 1.0 - smoothstep(0.75, 1.15, length(td)));
	float ga = pow(g, 0.82) * 1.12;
	c = mix(c, vec3(ga * 1.08, ga * 0.95, ga * 0.77), amount * 0.82 * (1.0 - renkli));
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - dot(d, d) * 1.1 * amount;
	c += rewind * 0.1 * band;
	COLOR = vec4(c, 1.0);
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_overlay = ColorRect.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.material = _mat
	_overlay.visible = false
	cl.add_child(_overlay)
	# Yer ve zaman yazısı (sol üst, daktilo): siyah kart yerine görüntünün üstünde
	_place = Label.new()
	# Ortada, hedef kutusunun altında (sol üstteki hedef kutusuyla çakışmaz)
	_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_place.offset_top = 168.0
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.add_theme_font_override("font", load(Hud.FONT_TITLE))
	_place.add_theme_font_size_override("font_size", 30)
	_place.add_theme_color_override("font_color", Color("f2e6c9"))
	_place.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_place.add_theme_constant_override("outline_size", 10)
	_place.visible_ratio = 0.0
	cl.add_child(_place)


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	player.global_position = start_p
	player.face(line_p + Vector3(0, 1.4, 0))
	player.show_remote(true)      # sağ el demetlerin altında (elsiz duruyordu); sol el kalkanda olduğu için kumanda cepte
	_capture_mouse()
	Audio.music("tension", 0.0)
	Audio.ambience("amb_wall_night")
	Audio.sfx("cannon", -2.0)
	await hud.fade_to(0.0, 0.8)
	_place.text = tr("UI_CH0_PLACE")
	_place_age = 0.0
	_place_tw = create_tween()
	_place_tw.tween_property(_place, "visible_ratio", 1.0, PLACE_WRITE)
	_place_tw.tween_interval(3.2)      # yazılış 0,6 sn kısaldı; toplam süre (4,5 sn) aynı
	_place_tw.tween_property(_place, "modulate:a", 0.0, 0.5)
	phase = "run"
	player.frozen = false
	# Yeni oyuncunun ilk saniyeleri (oyun testi: "ne yapacağımız anlaşılmıyor"): kontrol önce gösterilir, ilk söz
	# görevi söyleyen Giustiniani'nin; gözcünün "Davul sesi!" bağırışı arkadan gelir (önceden sıra tersti, talimat
	# 3,4 sn gecikiyordu). Kontroller (Bölüm 1'de vardı, ilk sahnede yoktu) teslime ya da 15 sn'ye kadar kalır.
	hud.show_controls(true, "UI_CONTROLS_CH0")
	_first_step_hint()
	hud.marker.hide_near = 1.6      # yol kısa: işaret 4 m'de kaybolunca kime götürüleceği belli olmuyordu
	_hedef_yaz()
	if not sur.eski_mi:
		_emir_ver()
		_okcu_bekler()
	hud.bark("SPK_GIUST", "D0_G_ARROWS", 5.0)
	get_tree().create_timer(5.4, false).timeout.connect(func():
		if phase == "run":
			hud.bark("SPK_LOOKOUT", "D26_L_WAVE_1", 3.2))
	# Oyuncu durursa savaş durmaz: emir yinelenir, oklar üstüne gelir, yanı başındaki savunucu düşer
	_isi = IsDurumu.tak(self, {"ad": "ok", "gerek": DEMET_OKCU.size(), "say": func() -> int: return _verilen, "iz": func() -> Array: return [_alindi, _verilen],
		"yer": _hedef_yer, "canli": func() -> bool: return phase == "run" and not player.frozen,
		"kademeler": [[11.0, _emir_yinele], [15.0, _ustune_yagdir], [23.0, _komsu_dus], [31.0, _emir_yinele]]})
	await _shot("c0_01_run", 0.8)
	if GameState.autotest or GameState.shots_dir != "":
		_demet_al()
		for i: int in DEMET_OKCU:
			player.global_position = _okcular[i].global_position + Vector3(0.3, 0.05, -1.5)
			var bek := 0.0
			while phase == "run" and not _okcular[i] in _alan and bek < 5.0:      # yağmur inene dek teslim olmaz
				await get_tree().process_frame
				bek += get_process_delta_time()
	while phase == "run":
		await get_tree().process_frame
	if is_instance_valid(_isi):
		_isi.call("dur")
	hud.set_qte("")      # kalkan ipucu teslimden sonra ekranda kalmasın
	hud.show_controls(false)
	var saklandi := await _hit()
	await _freeze(saklandi)
	await _rewind()


func _emir_yinele() -> void:
	if phase == "run" and not hud.line_open:
		hud.bark("SPK_GIUST", "D0_G_ARROWS", 5.0)


## Oku gelmeyen gedikte siperin yanındaki mızraklı oklanıp yığılır
func _komsu_dus() -> void:
	var d := _savunucular[0]
	if phase != "run" or not is_instance_valid(d) or d.has_meta("corpse"):
		return
	await get_tree().create_timer(assault.volley(d.global_position, 0.7, 7, true, 1.2), false).timeout
	if phase != "run" or not is_instance_valid(d):
		return
	d.set_meta("corpse", true)
	Audio.sfx_at("dus_govde", d, -9.5, 0.96)
	Yigilma.baslat(d, {"itme": Vector3(0.2, 0, -1.7), "h": 1.35, "diz": 0.7, "sure": 2.5})


## Gerçek düello yapay zekâsıyla çarpışan çiftler (talimdeki gibi can gitmez: sahne boyunca sürer)
func _carpistir() -> void:
	for i in CARPISAN_YENI.size():
		var cift: Array[Duelist] = []
		for k in 2:
			var look := BattleExtras.osm_look(1 + i * 3) if k == 0 else {"coat": [Color("7a2a24"), Color("5a6a7a")][i], "pants": Color("3a2a22"),
				"hat": "helm", "beard": i == 0, "mustache": true, "n": 960 + i}
			var d := Duelist.new(look, "kilij" if k == 0 else "spathion", 0.62 + 0.1 * k, (i + k) % 2 == 1)
			d.practice = true
			d.max_hp = 99999.0
			d.hp = d.max_hp
			d.damage = 0.0
			d.set_meta("no_talk", true)
			d.body.set_meta("no_audit", true)
			d.position = sur.on_rubble(CARPISAN_YENI[i][k])
			d.set_meta("home", d.position)
			world.add_child(d)
			cift.append(d)
		cift[0].target = cift[1]
		cift[1].target = cift[0]
		_carpisan.append_array(cift)


## Çarpışanlar yerlerinden kaymaz (yan adımla oyuncunun yoluna, yaralıların üstüne varırlardı)
func _carpisan_tut(delta: float) -> void:
	for d in _carpisan:
		if is_instance_valid(d):
			var off: Vector3 = d.position - d.get_meta("home")
			off.y = 0.0
			if off.length() > 0.6:
				d.position -= off.normalized() * minf(off.length() - 0.6, delta * 2.4)


## Giustiniani kılıcını çekmiş, bir gediği bir adamlarını göstererek emir yağdırır (savaşın ortasında eli belinde duruyordu)
func _emir_ver() -> void:
	var bakis := Node3D.new()
	world.add_child(bakis)
	var k := 0
	while phase == "run" and is_instance_valid(giust):
		if k % 3 == 0:
			giust.look_target = player
		else:
			bakis.global_position = [sur.on_rubble(Vector3(0.6, 0, 14.5)), sur.on_rubble(CARPISAN_YENI[0][0])][k % 3 - 1] + Vector3(0, 1.4, 0)
			giust.look_target = bakis
		giust.emote(["point", "swing", "point", "cheer"][k % 4])
		k += 1
		await get_tree().create_timer(2.3, false).timeout


## Oku gelmeyen okçular boş yayla dimdik duruyordu. Demet götürülecek iki okçu sırayla oyuncuya dönüp el eder (demetle yaklaşana ikisi
## de bakar); öbürleri düşmana dönük kalır, arada ovayı gösterir, ellerini açar
func _okcu_bekler() -> void:
	var t := 0.0
	var el := -9.0
	while phase == "run":
		var sira: int = DEMET_OKCU[int(t / 3.2) % DEMET_OKCU.size()]
		for i in _okcular.size():
			var o := _okcular[i]
			if not is_instance_valid(o) or o.has_node("Nisanci") or o.has_meta("corpse") or o.rig == null or o.rig.lock != 0:
				continue
			var bekler: bool = i in DEMET_OKCU and not o in _alan
			var bakar := bekler and (i == sira or (_alindi and o.global_position.distance_to(player.global_position) < OKCU_SESLEN))
			if bakar and o.look_target == null:
				o.look_target = player
			elif bakar and i == sira and t - el > 2.6:
				el = t
				o.emote("wave")
			elif not bakar and o.look_target == player:
				o.look_target = null
				Donus.cevir(o, 0.0)
			elif not bekler and randf() < 0.07:
				o.emote(OKCU_BEKLER[i % OKCU_BEKLER.size()])
		await get_tree().create_timer(0.4, false).timeout
		t += 0.4


## Köşedeki kontrol satırı ilk kez oynayana küçük kalıyordu: ilk adıma (2 m) ya da 10 sn'ye kadar ekranın ortasında da durur
func _first_step_hint() -> void:
	# Yer yazısı ("29 Mayıs 1453 · gece 01.30") kaybolana kadar bekler: ortadaki ipucu onun üstüne biniyordu
	var w := 0.0
	while _place.modulate.a > 0.05 and w < 6.0 and player.global_position.distance_to(start_p) < 2.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		w += get_process_delta_time()
	if phase != "run" or player.global_position.distance_to(start_p) >= 2.0:
		return
	hud.set_qte(GameState.tr_pad("UI_CONTROLS_CH0"))
	var t := 0.0
	while phase == "run" and not _alindi and t < 10.0 and player.global_position.distance_to(start_p) < 2.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
	hud.set_qte("")


func _process(delta: float) -> void:
	if _place_age >= 0.0:
		_place_age += delta
	_carpisan_tut(delta)
	if phase != "run":
		return
	# Oklar oyuncunun çevresine yağar (üstüne değil: yakınına saplanır)
	_volley_t -= delta
	_yagmur_t -= delta
	if _yagmur_t <= 0.0 and not _yagmur and _alindi and player.global_position.distance_to(demet_p) > 1.2:
		_ustune_yagdir()
	if _volley_t <= 0.0:
		_volley_t = randf_range(2.2, 3.4)
		var p := player.global_position + Vector3(randf_range(-5, 5), 0, randf_range(1.5, 6.0))
		assault.volley(Vector3(p.x, 0, p.z), 4.5, 9, true)
		Audio.sfx("ok_gec", -9.5, 1.14)
	_kosu_t += delta
	if _alindi and not _yagmur:      # oklar havadayken teslim olmaz: önce kalkan
		for i: int in DEMET_OKCU:
			var k := _okcular[i]
			if not k in _alan and Vector2(player.global_position.x - k.global_position.x, player.global_position.z - k.global_position.z).length() < TESLIM_M:
				_ver(k)
				break
	if phase == "run" and _kosu_t > BEKLEME_SN and not hud.line_open:
		phase = "gec"        # oklar gelmedi: savaş oyuncuyu beklemez, büyük top yine ateşlenir


## Ok yağmuru: demet alınınca, sonra 7-9 sn'de bir, bir yaylım oyuncunun önüne iner. Oklar havada görülür (ilkinde zaman
## ağırlaşır: ipucu okunur, tuş bulunur); 2,6 sn uçarken bölüm bitiyor, kalkan hiçbir işe yaramıyordu. Kalkan
## kaldırılır, siper perdesinin ardına girilir ya da altından kaçılır. Açıkta kalan yara alır, sendeler ve demetinden ok düşürür
## (yere serilmez: oyunun ilk dakikası). İpucu kalkan bir kez ok tutunca bir daha çıkmaz.
const YAGMUR_YARICAP := 2.2
const YAGMUR_UCUS := 1.35
var _yagmur := false
var _yagmur_t := 0.0
var _yagmur_tuttu := 0


func _ustune_yagdir() -> void:
	if _yagmur or phase != "run":
		return
	_yagmur = true
	_yagmur_t = 1.0
	var hiz := Vector3(player.velocity.x, 0, player.velocity.z).limit_length(3.2)
	var yer := player.global_position + hiz * YAGMUR_UCUS * 0.85      # koşan da, kalkanla yavaşlayan da altında kalır; duran kalmaz
	yer.y = 0.0
	var ucus: float = assault.volley(yer, YAGMUR_YARICAP, 18, true, YAGMUR_UCUS)
	if _yagmur_tuttu == 0 and not GameState.autotest:
		Fx.slowmo(0.4, 1.5, 0.3)
	Audio.sfx("ok_gec", -4.5, 0.93)
	if _yagmur_tuttu == 0:
		hud.set_qte(GameState.pad_text(tr("UI_QTE0_SHIELD")))
	await get_tree().create_timer(ucus, false).timeout
	if _yagmur_tuttu == 0:
		hud.set_qte("")
	_yagmur = false
	_yagmur_t = randf_range(6.5, 8.5)
	if phase != "run":
		return
	Audio.sfx("ok_yer", -16.5, 1.24)
	var p := player.global_position
	if Vector2(p.x - yer.x, p.z - yer.z).length() > YAGMUR_YARICAP + 0.5 or _siper_ardinda(p):
		return
	var ust := p + Vector3(0, 9.0, 3.0)
	var k: Node = player.get("kalkan")
	if is_instance_valid(k) and bool(k.get("yukari")):
		for i in 2:
			k.call("_sapla", Vector3(0, -0.94, -0.34))
		k.call("_darbe", ust, 1.0, "ok")
		_yagmur_tuttu += 1
	elif not GameState.autotest and player.hp > 34.0:
		player.hurt(16.0, ust, true)
		player.stagger(0.4)
		if _carry:
			_ok_dusur(p)


## Siper perdesi ovadan geleni keser: hemen ardındaki güvende
func _siper_ardinda(p: Vector3) -> bool:
	if sur.eski_mi:
		return false
	return sur.siperler().any(func(m: Vector3) -> bool: return absf(p.x - m.x) < 1.2 and p.z < m.z + 0.4 and p.z > m.z - 1.6)


## Vurulunca kolun altındaki demetten birkaç ok yere saçılır
func _ok_dusur(p: Vector3) -> void:
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = Assault.arrow_mesh()
		mi.material_override = Crowd.material()
		world.add_child(mi)
		var yon := randf() * TAU
		mi.global_position = p + Vector3(randf_range(-0.3, 0.3), 1.1, randf_range(-0.3, 0.3))
		mi.rotation = Vector3(randf_range(-0.5, 0.5), yon, 0)
		var son := Vector3(p.x + cos(yon) * randf_range(0.4, 0.9), p.y + 0.03, p.z + sin(yon) * randf_range(0.4, 0.9))
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "global_position", son, 0.45).set_ease(Tween.EASE_IN)
		tw.tween_property(mi, "rotation:x", 0.0, 0.45)


## Oklar verilir; gözcü bağırır, herkes siper alır; büyük top; gülle arkaya düşer. Oyuncu siper alabildiyse true.
func _hit() -> bool:
	var verdi := phase != "gec"
	hud.set_objective("")
	if verdi:
		# Söz araya girer: bekleyen Giustiniani'nin arkasında kuyrukta kalıp hiç duyulmuyordu ("Şimdi eğil!")
		hud.bark("SPK_DEFENDER", "D0_S_ARROWS", 2.0, true)
		var soz: AudioStream = hud.voice_stream("D0_S_ARROWS")
		await get_tree().create_timer(clampf(GameState.voice_len(soz) if soz else 1.6, 1.6, 4.0) if not GameState.autotest else 1.6, false).timeout
	hud.bark("SPK_LOOKOUT", "D20_L_WARN_2", 2.4, true)      # gözcü topu görür: bağırış toptan önce
	_place_out()
	for n in _nisancilar:
		if is_instance_valid(n):
			n.call("dur")
	_herkes_siper()
	for sn: float in [0.5, 1.1]:      # o an kolu işte olan (ok çeken, baş sallayan) işini bitirince siner
		get_tree().create_timer(sn, false).timeout.connect(_herkes_siper.bind(true))
	var saklandi := await _sipere_kos()
	player.frozen = true
	walls.fire_flash()
	Audio.sfx_at("sahi", walls.to_global(walls.CANNON), 2.5)
	# Top surun ardında: gökyüzü turuncu parlar, yer sarsılır
	player.shake(0.8)
	hud.set_fade(0.45, Color("ffb45a"))
	hud.fade_to(0.0, 0.5, Color("ffb45a"))
	if sur.eski_mi:
		player.face(sur.gedik() + Vector3(0, 16.0, 40.0))
		await get_tree().create_timer(1.4, false).timeout
	else:
		await _gulle_gelir()
	await _shot("c0_02_gun", 0.0)
	return saklandi


## Gülle görünerek gelir: bakış ufka döner, taş gülle gediğin üstünden aşar, kırık kenardan taş koparır ve barut fıçılarına düşer.
## (Bakış bir karede göğe sıçrıyor, 1,4 sn boş göğe bakılıyor, patlama nedensiz açılıyordu)
func _gulle_gelir() -> void:
	var a := sur.gedik() + GULLE_CIKIS
	var b := Vector3(sur.gedik().x - sur.gedik_en() * 0.5, 0.0, sur.gedik().z) + GULLE_KENAR
	var c := _patlama_yeri() + Vector3(0, 0.3, 0)
	var tas := MeshInstance3D.new()
	var kure := SphereMesh.new()
	kure.radius = GULLE_R
	kure.height = GULLE_R * 2.0
	kure.radial_segments = 16
	kure.rings = 8
	kure.material = Props.mat(Color("8a8478"))
	tas.mesh = kure
	var g := Node3D.new()
	world.add_child(g)
	g.global_position = a
	g.add_child(tas)
	EsyaModel.gulle(tas)      # taş gülle modeli (kürenin yerine geçer)
	Vfx.iz(g)
	g.visible = false
	var t := 0.0
	var carpti := false
	var top_t: float = GULLE_SN[0] + GULLE_SN[1] + GULLE_SN[2]
	while t < top_t:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var u := clampf((t - float(GULLE_SN[0])) / float(GULLE_SN[1]), 0.0, 1.0)
		var w := clampf((t - float(GULLE_SN[0]) - float(GULLE_SN[1])) / float(GULLE_SN[2]), 0.0, 1.0)
		g.visible = u > 0.0
		g.global_position = a.lerp(b, u) + Vector3(0, 10.0 * u * (1.0 - u), 0) if w <= 0.0 else b.lerp(c, w) + Vector3(0, 2.4 * w * (1.0 - w), 0)
		g.rotate_x(dt * 7.0)
		if w > 0.0 and not carpti:
			carpti = true
			var once := walls.get_children()
			# Taş ve toz surun iç yüzünden fışkırır (isabet noktası taşın 1,1 m içinde: bulut surda keskin üçgenlerle kesiliyordu)
			var yuz := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(b.x - 0.5, b.y, b.z - 6.0), Vector3(b.x - 0.5, b.y, b.z)))
			GulleIzi.tas(walls, Vector3(b.x, b.y, (yuz["position"] as Vector3).z - 0.05) if not yuz.is_empty() else b, 1.0, Vector3(0, 0.3, -1.0))
			_kopan = walls.get_children().filter(func(c: Node) -> bool: return not c in once)
			Audio.sfx_at("gulle_duvar", b, 0.0)
			player.shake(0.5)
		_bak_izle(g.global_position, dt)
	g.queue_free()


## Donuk oyuncunun bakışı hareket eden şeyi yumuşakça izler (bir karede sıçramaz)
func _bak_izle(yer: Vector3, dt: float) -> void:
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(yer)
	var k := 1.0 if Stage.fast() else 1.0 - exp(-9.0 * dt)
	player.rotation.y = lerp_angle(y0, player.rotation.y, k)
	player.camera.rotation.x = lerpf(x0, player.camera.rotation.x, k)


## Oku alan okçu gediğin üstünden atar: getirdiğin demet işe yarar (gec: hepsi aynı anda çekmesin)
func _okcu_atar(k: Person, gec: float) -> void:
	if sur.eski_mi:
		return
	await get_tree().create_timer(gec, false).timeout
	if not is_instance_valid(k) or not phase in ["run", "delivered"]:
		return
	var n: Node = Nisanci.tak(k, player, {"silah": "yay", "dost": [], "pay": 0.0, "yurur": false, "bekle": Vector2(1.4, 2.6)})
	if n == null:
		return
	if k.look_target == player:
		k.look_target = null
	n.set("_ev", k.position)      # evi ovaya dönük: demeti alırken oyuncuya dönmüştü
	n.set("_ev_yaw", 0.0)
	_nisancilar.append(n)
	n.call("at_simdi", Vector3(k.global_position.x + randf_range(-1.5, 1.5), sur.dis_yol_y() * 0.5, sur.hendek_z(0.5)))


## Okçular da yayı indirip çömelir: nişan duruşunda kalan, "Yere yatın!" bağırılırken dimdik ovaya bakıyordu
func _herkes_siper(yine := false) -> void:
	if phase == "freeze":
		return
	for k in _okcular:
		if is_instance_valid(k) and k.rig and k.rig.lock == 0 and k.rig.activity == "aim":
			k.set_activity("")
	if yine:
		BattleExtras.duck_all(world, [])
	else:
		BattleExtras.all_take_cover(world, [])


## KARAR EVET: gözcü bağırınca oyuncu siper perdesine koşar (3-4 sn). Döner: siperde ya da kalkanı başının üstünde mi (donan
## karede Tolga siperin dibinde, kalkanın altında), yoksa açıkta mı (gülle onu havaya savurur).
func _sipere_kos() -> bool:
	if GameState.autotest or GameState.shots_dir != "" or _kare_on:
		return GameState.autotest_variant == "siper"
	var yer: Vector3 = sur.siperler()[0]      # hep gediğin solundaki: son okçunun yanı ve donan karenin yeri
	hud.marker.hide_near = 1.2
	player.frozen = false
	hud.set_qte(tr("UI_QTE20_COVER"))
	hud.set_objective(tr("UI_QTE20_COVER"), yer + Vector3(0, 1.2, -0.8))
	Audio.sfx("can_kucuk", 2.5, 1.21)
	var t := 0.0
	var vardi := false      # sipere varan sayılır: son 0,7 sn'de yarım adım kayan yine "açıkta" sayılıyordu
	while t < SIPER_SN:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		t += get_process_delta_time()
		if _siperde(yer):
			vardi = true
			t = maxf(t, SIPER_SN - 0.7)      # siperde: top hemen patlar, boş bekleme olmaz
	hud.set_qte("")
	hud.set_objective("")
	var k: Node = player.get("kalkan")
	return (vardi and player.global_position.distance_to(yer) < 4.0) or (is_instance_valid(k) and bool(k.get("yukari")))


## Siperin dibinde sinmiş savunucular da var: onların yanına çöken oyuncu da siperdedir (1,4 m'de sayılmıyordu, koşan yine savruluyordu)
func _siperde(yer: Vector3) -> bool:
	var p := player.global_position
	return absf(p.x - yer.x) < 2.1 and p.z < yer.z + 0.7 and p.z > yer.z - 2.4


## Kare donar: Tolga havada, arkasında patlama; renk solar; isim yazısı; Tolga seyirciye konuşur; Nihat araya girer.
## İki sonuç da havada biter ("Havada asılı kalan" sözü ikisinde de doğru). saklandi: siper gülleyi yedi, devrilip onunla uçuyor;
## Tolga dizlerini çekmiş, kalkanının ardında. Değilse kolları bacakları açık savrulur, kalkanı elinden uçar.
func _freeze(saklandi := false) -> void:
	phase = "freeze"
	saklandi = saklandi and not sur.eski_mi
	for d in _carpisan:      # biri patlamanın içinde, öbürü kameranın ardında
		if is_instance_valid(d):
			d.queue_free()
	_carpisan.clear()
	# Sabit kadraj (oyuncunun durduğu yerden bağımsız): peribolos boyunca bakılır; solda dış sur ve gedik, sağda iç sur,
	# Tolga ortada havada ve kameraya doğru savrulmuş, patlama arkasında (sur koridorunun derinliğinde)
	# Alçak ve dar kadraj: göz hizasındaki geniş mercekte öne eğik gövdenin başı büyüyor, bacakları kısalıyor, Tolga karede ufak ve
	# dengesiz kalıyordu (sahibi: "vücudu çok kötü, ufak gözüküyor, dengesiz")
	var tp := stage_p + Vector3(0, 0.78, 0)
	var eye := tp + Vector3(0, 1.2, 0)
	var cam_p := stage_p + Vector3(-4.2 * _ayna, 0.75, 0.9)
	var blast := _patlama_yeri()
	for f in _barut:
		f.visible = false      # patlayan onlar
	for k in _kopan:
		if is_instance_valid(k):
			(k as Node3D).visible = false      # surdan kopan taş donan karede kameranın dibinde dev bir kaya gibi asılı kalıyordu
	_kopan.clear()
	var bakis := stage_p + Vector3(0.9 * _ayna, 1.66, 0.08)
	# Kadrajın önüne giren kalabalık gizlenir
	for n in world.find_children("*", "Node3D", true, false):
		if (n is Person or n is Soldier) and n.visible:
			var np: Vector3 = (n as Node3D).global_position + Vector3(0, 1.0, 0)
			var seg := Geometry3D.get_closest_point_to_segment(np, cam_p, eye)
			if np.distance_to(seg) < 1.0 or np.distance_to(cam_p) < 3.4 or np.distance_to(blast) < 3.0:
				n.visible = false
			elif not sur.eski_mi and np.distance_to(cam_p) > DONMA_UZAK_YENI:
				# yeni sette kadraj peribolos koridorunun dibine kadar açık: oradaki küçük figüranlar donmuş karede okunmuyor ama
				# eski setin bütçesini aşıyordu (tasima3 an_06 çizim 4.643 > eski 4.363)
				n.visible = false
	# Üçüncü kişi: Tolga havada; yüzü kameraya (seyirciye konuşacak), başı öne: patlama onu kameraya doğru savurdu
	var tolga := Person.new(TOLGA)
	_tolga = tolga
	tolga.set_meta("no_audit", true)      # patlamanın donmuş karesinde havada: kasıtlı (fizik denetimi saymaz)
	world.add_child(tolga)
	var to_cam := cam_p - tp
	to_cam.y = 0.0
	tolga.global_position = tp
	var egim: Vector3 = EGIM_SIPER if saklandi and tolga.rig else EGIM_SAVRUL
	tolga.rotation = Vector3(0, atan2(to_cam.x, to_cam.z) + egim.y, 0)
	tolga.rotate_object_local(Vector3.RIGHT, egim.x)
	tolga.rotate_object_local(Vector3.FORWARD, egim.z)
	if saklandi and tolga.rig:
		# Dizler karna çekili, kalkan sol ön kolda göğsün önünde, sağ kol yüzünü korur
		tolga.equip("shield")
		# Oyuncunun taşıdığı Bizans kalkanı (Tolga'nın modeline kendiliğinden Osmanlı kalkanı takılıyordu: karede yuvarlak hasır kalkan)
		var ks: Node3D = tolga.rig.arm_shield
		if is_instance_valid(ks) and load("res://scripts/npc/kavrama.gd").model_tak(ks, "shield_biz") != null:
			ks.get_child(0).set_meta("gderi_silah", ks.get_meta("gderi_silah"))
		tolga.rig.lock += 1
		_poz_yaz(POZ_SIPER)
		tolga.set_meta("kalkan_kay", KALKAN_KAY)
		tolga.rig.mood = "surprised"
		# Gülleyi yiyen siper yerinden sökülmüş, arkasında dönerek uçuyor
		var sn := _siper_dugumu()
		if sn:
			_geri.append([sn, sn.global_transform])
			sn.global_position = stage_p + Vector3(2.7 * _ayna, 1.15, 1.75)
			sn.rotate(Vector3(0.35, 0.2, 1.0).normalized(), 0.75)
	# Kollar tam patlama karesinde havaya (önceden kalkmaz); kalkan elden uçar. Bacaklar da savrulur: biri öne kalkık ve
	# bükük, öbürü geride
	if tolga.rig and not saklandi:
		tolga.rig.lock += 1
		_poz_yaz(POZ_SAVRUL)
		tolga.rig.mood = "surprised"
	if not saklandi:
		var fsh := Node3D.new()
		world.add_child(fsh)
		fsh.global_position = tp + Vector3(0.5, 1.95, 1.15)
		fsh.rotation = Vector3(-0.4, 0.6, 0.9)
		var fk := Blades.shield(fsh, Color("7a2a24"), Color("9aa0a8"))
		fk.scale = Vector3.ONE * 1.25
		load("res://scripts/npc/kavrama.gd").model_tak(fk, "shield_biz")
		_geri.append([fsh, Transform3D(Basis.IDENTITY, tp + Vector3(-0.35, 0.6, 0.3))])
	_geri.append([tolga, Transform3D(Basis(Vector3.UP, atan2(to_cam.x, to_cam.z)), Vector3(tp.x, 0.0, tp.z))])
	if _shield:
		_shield.queue_free()
		_shield = null
		player.free_hold = Vector3.INF
	elif is_instance_valid(player.get("kalkan")):
		player.kalkan.al()
	# Patlamanın yanındakiler de savrulur
	for n in world.find_children("*", "Node3D", true, false):
		if (n is Person or n is Soldier) and n != tolga and n.visible:
			var np: Vector3 = (n as Node3D).global_position
			if np.distance_to(blast) < 7.5:
				_geri.append([n, (n as Node3D).global_transform])
				var away := Vector3(np.x - blast.x, 0, np.z - blast.z).normalized()
				(n as Node3D).global_position = np + Vector3(0, randf_range(0.5, 1.1), 0) + away * 0.6
				(n as Node3D).rotate(Vector3.UP.cross(away).normalized(), randf_range(0.5, 0.9))
				n.set_meta("no_audit", true)      # donmuş karede havada savrulmuş: kasıtlı
				# W22: kucağındaki yük elinden kopup onunla savrulur. "fall" pozunda eller yükü bırakıyor ama yük gövdeye bağlı
				# kalıyordu: donan karede toprak sepeti hiçbir el tutmadan göğsün önünde duruyordu
				if n is Person and is_instance_valid((n as Person)._carried):
					var yuk := (n as Person).drop_carry()
					yuk.global_position += away * randf_range(0.45, 0.7) + Vector3(0, randf_range(0.3, 0.6), 0)
					yuk.rotate(Vector3.UP.cross(away).normalized(), randf_range(0.7, 1.2))
					_ucan_yuk.append(yuk)
				var nr: Variant = n.get("rig")
				if nr is Rig:
					(nr as Rig).yuk_egim = 0.0
					(nr as Rig).activity = "fall"
	# Aynı yere savrulan ikisi iç içe geçmesin: ikincisi yana, biraz da yükseğe
	var savrulan: Array[Node3D] = []
	for n in world.find_children("*", "Node3D", true, false):
		if (n is Person or n is Soldier) and n != tolga and n.visible and absf((n as Node3D).rotation.x) + absf((n as Node3D).rotation.z) > 0.3 and not n.has_meta("corpse"):
			for o in savrulan:
				if (n as Node3D).global_position.distance_to(o.global_position) < 1.1:
					(n as Node3D).global_position += Vector3(0.9 * _ayna, 0.55, -1.1)
			savrulan.append(n)
	# Savrulurken kadrajın önüne düşen de gizlenir: iri bir sırt kahramanın önünü ve patlamayı kapatıyordu
	for n in world.find_children("*", "Node3D", true, false):
		if (n is Person or n is Soldier) and n != tolga and n.visible:
			var np: Vector3 = (n as Node3D).global_position + Vector3(0, 0.9, 0)
			if np.distance_to(cam_p) < 4.2 or np.distance_to(Geometry3D.get_closest_point_to_segment(np, cam_p, blast + Vector3(0, 1.5, 0))) < 1.5:
				n.visible = false
	# Kahraman ışığı: patlama arkadan vurunca yüzü ve kolları simsiyah kalıyordu
	for k: Array in [[Vector3(0.2, 1.3, 0.4), Color("ffd9b0"), 2.2], [Vector3(0.0, -0.5, 0.0), Color("ff9a50"), 0.9]]:
		var kl := OmniLight3D.new()
		world.add_child(kl)
		kl.global_position = cam_p.lerp(tp, 0.35) + k[0]
		kl.light_color = k[1]
		kl.light_energy = k[2]
		kl.omni_range = 5.5
	# Savrulan son ok demeti: havada dağılan oklar
	var loose := Node3D.new()
	world.add_child(loose)
	loose.global_position = tp + Vector3(-0.2, 1.95, 0.85)
	_savrulan_ok = loose
	for k in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = Assault.arrow_mesh()
		loose.add_child(mi)
		mi.position = Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.5), randf_range(-0.4, 0.4))
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	freeze_cam = Camera3D.new()
	add_child(freeze_cam)
	freeze_cam.fov = DON_MERCEK + 4.0
	freeze_cam.global_position = cam_p
	freeze_cam.look_at(bakis)
	freeze_cam.make_current()
	_kenar_temiz(cam_p, bakis)      # patlama anında da: kenardakiler bir an görünüp kayboluyordu
	_siluet_temiz(_don_yer(0.0, cam_p))      # savrulan biri donmadan önceki bir iki karede Tolga'nın yüzünün önünden geçiyordu
	# Fes başta kalır: set_cinematic fes kenarını zaten gizler. set_fez(false) kartta Tolga'yı "Fesli olan" derken fessiz gösteriyordu
	hud.set_cinematic(true)      # film karesi: harita, telsiz göstergesi ve çanta kalkar (altyazı kalır)
	if hud.minimap:
		hud.minimap.visible = false
	var once := world.get_children()
	Vfx.explosion(world, blast, 1.0)
	Vfx.dust(world, blast, 1.3)
	var heykel := Vfx.frozen_blast(world, blast, 1.0, 0.13, Vector3(cam_p.x - blast.x, 0, cam_p.z - blast.z).normalized())
	_patlama = world.get_children().filter(func(c: Node) -> bool: return c is Node3D and not c in once)
	Audio.sfx_at("patlama", blast, 9.0)
	Audio.music("", 0.0)
	var don_t := 0.0
	while don_t < 0.16:
		await get_tree().process_frame
		don_t += get_process_delta_time()
		for n in _kenarda:      # kalabalığın kendi düzeni gizleneni bir an geri açıyordu
			if is_instance_valid(n):
				n.visible = false
		_kenar_temiz(cam_p, bakis)      # savrulan gövde bu arada döner: kadraja sonradan giren de
	# DON: dünya durur, ağızdaki söz de yarıda donar (sonraki replik onu beklemesin)
	hud.cut_voice(0.02)
	_pause_world(true)
	player.gravity_on = false      # dünya DISABLED: zemin çarpışmaları kapandı, donmuş oyuncu boşluğa düşmesin
	player.velocity = Vector3.ZERO
	froze = true
	# Donan karede yalnız patlamanın heykeli kalır: kısa ömürlü alev ve duman öbekleri donmuş resimde birer birer yok oluyordu
	for n in _patlama:
		if is_instance_valid(n) and n != heykel and not n is Light3D:
			(n as Node3D).visible = false
	_unstack_frozen()
	# Kaydırma adımlarından SONRA, kameranın gideceği iki uç için: Tolga'nın siluetine kimse değmez
	for k: float in [0.0, 1.0]:
		_siluet_temiz(_don_yer(k, cam_p))
	_kenar_temiz(cam_p, bakis)
	_ciglik(tolga, 0.78)      # tam açıkta çene uzuyor, kaşlar inceliyor: yüz başka birinin yüzü gibi duruyordu
	for g: Array in _geri:
		if is_instance_valid(g[0]) and (g[0] is Person or g[0] is Soldier) and g[0] != tolga:
			_ciglik(g[0], 0.8)
	Audio.sfx("stamp", 0.0)
	_overlay.visible = true
	freeze_cam.fov = DON_MERCEK
	_maske()
	create_tween().tween_method(func(v: float): _mat.set_shader_parameter("amount", v), 0.0, 1.0, 0.25)
	# Donmuş dünyanın çevresinde yavaş dolanış (16 sn kıpırdamayan resimdi); Tolga ekrandaki yerinde kalır
	_don_tw = create_tween()
	_don_tw.tween_method(_don_kam.bind(cam_p, bakis), 0.0, 1.0, 17.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_show_caption()
	await get_tree().create_timer(0.8, false).timeout
	if _kare_on:
		hud.say("SPK_TOLGA", "D0_T_FREEZE_1")
		await _kare("donma")
		print("TASIMA0KARE BITTI")
		get_tree().quit(0)
		return
	if GameState.shots_dir != "":
		hud.say("SPK_TOLGA", "D0_T_FREEZE_1")
		await _shot("c0_03_freeze", 1.2)
		get_tree().quit()
		return
	await hud.say("SPK_TOLGA", "D0_T_FREEZE_1")
	await hud.say("SPK_TOLGA", "D0_T_FREEZE_2")
	Audio.sfx("radio_static", -6.0)
	await hud.say("SPK_NIHAT", "D0_N_FREEZE")


## Donan karenin duruşları: [sol kol, sağ kol, sol dirsek, sağ dirsek, sol bacak, sağ bacak, sol diz, sağ diz]. Kol omuzdan
## yana açılır; başın üstüne dik kalkan kolda (−2,9) ceketin omzu çöküyor, kollar kopuk iki boru gibi duruyordu
const POZ_SAVRUL := [Vector3(-0.2, 0, -1.75), Vector3(-0.7, 0, 2.2), -0.6, -0.3, Vector3(-0.3, 0, -0.5), Vector3(-0.15, 0, 0.45), 0.45, 1.0]
## Gövdenin eğimi: [öne, kameradan yana dönüş, yana]. Gövde kameraya dik durur ki kol ve bacaklar gerçek boyunda görünsün
const EGIM_SAVRUL := Vector3(-0.05, -0.2, 0.16)
const EGIM_SIPER := Vector3(0.05, 0.25, -0.12)
const DON_MERCEK := 36.0
## Kalkanlı kolu kol_kalkan.gd yürütür (buradaki sol kol yalnız iskelet). Kamera alçaktan baktığı için duruşun kalkanı ağzını
## kapatıyordu ("Evet, o benim" diyenin yüzü görünmüyordu): yumruk göğse iner
const KALKAN_KAY := Vector3(0.04, -0.33, -0.12)
const POZ_SIPER := [Vector3(-0.9, 0, 0.25), Vector3(-0.45, 0, 1.75), -0.95, -0.8, Vector3(-0.75, 0, -0.34), Vector3(-0.15, 0, 0.4), 1.4, 0.95]
const DON_ACI := -0.16      # dolanış (radyan): kamera siperden uzağa, surların arasındaki boşluğa kayar
var _tolga: Person
var _don_tw: Tween
var _ucan_yuk: Array[Node3D] = []

func _poz_yaz(p: Array) -> void:
	var r: Rig = _tolga.rig
	r.arm_l.rotation = p[0]
	r.arm_r.rotation = p[1]
	if r.elbow_l:
		r.elbow_l.rotation.x = p[2]
		r.elbow_r.rotation.x = p[3]
	if r.leg_l:
		r.leg_l.rotation = p[4]
		r.leg_r.rotation = p[5]
		if r.knee_l:
			r.knee_l.rotation.x = p[6]
			r.knee_r.rotation.x = p[7]


func _don_yer(k: float, kam: Vector3) -> Vector3:
	var o := Vector3(_tolga.global_position.x, 0.0, _tolga.global_position.z)
	return o + Basis(Vector3.UP, DON_ACI * _ayna * k) * ((kam - o) * Vector3(1.0 - 0.07 * k, 1.0, 1.0 - 0.07 * k))


func _don_kam(k: float, kam: Vector3, bakis: Vector3) -> void:
	var o := Vector3(_tolga.global_position.x, 0.0, _tolga.global_position.z)
	freeze_cam.global_position = _don_yer(k, kam)
	freeze_cam.look_at(o + Basis(Vector3.UP, DON_ACI * _ayna * k) * (bakis - o))
	_maske()


## Renkli kalan leke (Tolga) ekrandaki yerini izler
func _maske() -> void:
	var vps := get_viewport().get_visible_rect().size
	var orta := freeze_cam.unproject_position(_tolga.global_position + Vector3(0, 0.95, 0))
	var ust := freeze_cam.unproject_position(_tolga.global_position + Vector3(0, 2.35, 0))
	var yari := absf(orta.y - ust.y) / vps.y
	_mat.set_shader_parameter("tolga_yer", orta / vps)
	_mat.set_shader_parameter("tolga_boy", Vector2(yari * 0.62 * vps.y / vps.x, yari))


## Tolga'nın siluetine ekranda değen (önündeki ya da arkasındaki) gizlenir: arkasına düşenin elleri belinin iki yanından,
## bacağı ceketinin altından çıkıyor, Tolga dört kollu görünüyordu
func _siluet_temiz(kam: Vector3) -> void:
	var t := Vector2(_tolga.global_position.x - kam.x, _tolga.global_position.z - kam.z)
	var td := t.length()
	var degiyor := func(np: Vector3, pay: float) -> bool:
		var v := Vector2(np.x - kam.x, np.z - kam.z)
		var ileri := v.dot(t) / td
		return ileri >= 0.2 and ileri <= 12.0 and absf(v.cross(t)) / td / ileri * td < 0.95 + pay * td / ileri
	Night.mesale_gizle(world, degiyor.bind(0.3))      # elinin dibindeki meşale başı kara bir yumruk gibi duruyordu
	for n in world.find_children("*", "Node3D", true, false) + _ucan_yuk:
		var yuk: bool = n in _ucan_yuk
		if not is_instance_valid(n) or n == _tolga or not (yuk or n is Person or n is Soldier) or not n.visible:
			continue
		if degiyor.call((n as Node3D).global_position, 0.35 if yuk else 0.85):
			n.visible = false


## Kadrajın sağ ya da sol kenarında yarım kalan yakın kişi gizlenir: sağda başı görünmeyen iki kol, solda yarım gövde duruyordu.
## Kamera dolanırken de (iki uç ve orta) kimse kenardan kesilmez
const KENAR_UZAK := 9.0
var _kenarda: Array[Node3D] = []
var _don_kisi: Array = []
var _kopan: Array = []      # güllenin surdan kopardığı taşlar
func _kenar_temiz(kam: Vector3, bakis: Vector3) -> void:
	var vps := get_viewport().get_visible_rect().size
	var mercek := freeze_cam.fov
	if _don_kisi.is_empty():
		_don_kisi = world.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n != _tolga and (n is Person or n is Soldier))
	for u: Vector2 in [Vector2(0.0, DON_MERCEK + 4.0), Vector2(0.0, DON_MERCEK), Vector2(0.5, DON_MERCEK), Vector2(1.0, DON_MERCEK)]:
		freeze_cam.fov = u.y
		_don_kam(u.x, kam, bakis)
		for n in _don_kisi:
			if not is_instance_valid(n) or not n.visible:
				continue
			var p: Vector3 = (n as Node3D).global_transform * Vector3(0, 0.95, 0)
			var d := -(freeze_cam.global_transform.affine_inverse() * p).z
			if d < 0.3 or d > KENAR_UZAK:
				continue
			var m := vps.y * 0.5 / tan(deg_to_rad(freeze_cam.fov) * 0.5) / d      # 1 m kaç piksel
			var x := freeze_cam.unproject_position(p).x
			var x0 := x - 0.85 * m
			var x1 := x + 0.85 * m
			# Yatay uçanın ortası dışarıda, başı ya da ayağı içeride olabilir: uçları da sayılır. Çizilen model ani dönen kökü
			# geriden izler (kök -0,4, model -2,1 rad): ekranda görünen odur, ikisi de ölçülür
			var gd: Node = n.get_node_or_null("GDeri")
			var md: Variant = gd.get("model") if gd else null
			for gt: Transform3D in [n.global_transform, (md as Node3D).global_transform if md is Node3D and is_instance_valid(md) else n.global_transform]:
				for uc: float in [0.1, 0.95, 1.75]:
					var q := gt.origin + gt.basis.y.normalized() * uc
					if not freeze_cam.is_position_behind(q):
						var ux := freeze_cam.unproject_position(q).x
						x0 = minf(x0, ux - 0.95 * m)      # savrulan kollar başın ötesine uzanır
						x1 = maxf(x1, ux + 0.95 * m)
			if (x0 < 0.0 and x1 > 0.0) or (x0 < vps.x and x1 > vps.x):
				n.visible = false
				_kenarda.append(n)
	freeze_cam.fov = mercek
	_don_kam(0.0, kam, bakis)


## Çığlık: ağız açık, kaşlar yukarıda (dünya durduktan sonra yazılır, üstüne yazan olmaz). Yüzler vesikalık gibi sakindi
func _ciglik(k: Node3D, ac: float) -> void:
	var g: Node = k.get_node_or_null("GDeri")
	var y: Variant = g.get("_yuz") if g else null
	if y == null or not bool(y.get("var_mi")) or (y.get("w") as Dictionary).is_empty():
		return
	y.w["agiz_ac"] = ac
	y.w["kas_kalk"] = ac * ac
	y.w["goz_kirp"] = 0.0
	if y._yama and is_instance_valid(y._yama):
		y._yama_w.fill(0.0)
		y._yama_w[2] = ac      # "a": çene tam açık
		y._yama_acik = y.Yama.cene_payi(y._yama_w, y._yama_cene)
		y.Yama.yaz(y._yama, y._yama_w, 0.0)
	y._uygula()


## Gediğin solundaki tekerlekli siperin düğümü (set dekoru kurar; yerinden bulunur)
func _siper_dugumu() -> Node3D:
	var yer: Vector3 = sur.siperler()[0]
	for n in walls.get_children():
		if n is Node3D and (n as Node3D).global_position.distance_to(yer) < 0.1 and n.get_child_count() > 0:
			return n
	return null


## Yer/tarih yazısı en geç top ateşlenirken söner. Kendi süresi (yazılış 1,4 + bekleme 2,6 + sönme 0,5 sn) oyun
## zamanıyla sayar ve akıştan habersizdi: koşan oyuncu (5,2 m/sn, çizgiye ~2 sn) ya da test botu (ışınlanır; 2,5-4x
## hızda) çizgiye 4,5 sn dolmadan vardığında yazı vuruşun, patlamanın ve donan karenin ("TOLGA" kartı) üstünde
## kalıyordu (fragmanın kanca çekimi yazıyla açılıyordu). Artık bitiş akışa bağlı: süre dolmadıysa burada hızlıca söner.
func _place_out() -> void:
	if _place_tw and _place_tw.is_valid():
		_place_tw.kill()
	if _place.modulate.a <= 0.0:
		return
	# Yazı tam yazıldıktan (PLACE_WRITE) en az 2,0 sn ekranda kalır; ama patlamadan (top ateşinden 1,56 sn sonra) 0,26 sn
	# önce sönmüş olur: bekleme en çok 1,0 sn. Yürüyen oyuncuda bekleme 0 (eski süre), koşanda ~0,3 sn.
	var hold := clampf(PLACE_WRITE + 2.0 - _place_age, 0.0, 1.0) if _place_age >= 0.0 else 0.0
	_place_tw = create_tween()
	if hold > 0.0:
		_place_tw.tween_interval(hold)
	_place_tw.tween_property(_place, "modulate:a", 0.0, 0.3)


## Kaset gibi geri sarma, beyaz ışık, garaj.
func _rewind() -> void:
	phase = "rewind"
	if _don_tw:
		_don_tw.kill()
	if _caption:
		_caption.queue_free()
	Audio.sfx("machine_spin", -2.0, 2.2)
	Audio.sfx("esinti", -4.5, 0.86)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("rewind", v), 0.0, 1.0, 0.4)
	tw.tween_property(freeze_cam, "global_position", freeze_cam.global_position + (freeze_cam.global_transform.basis.z * 7.0) + Vector3(0, 2.5, 0), 1.3)
	tw.tween_property(freeze_cam, "fov", 70.0, 1.3)
	# "Geri sarıyoruz": savrulanlar yerine iner, patlama içine çekilir, oklar geldiği yere uçar (dünya donuk: tween bölümde)
	for g: Array in _geri:
		if is_instance_valid(g[0]):
			tw.tween_property(g[0], "global_transform", g[1], 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for p in _patlama:
		if is_instance_valid(p):
			tw.tween_property(p, "scale", Vector3.ONE * 0.03, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(_savrulan_ok):
		for ok in _savrulan_ok.get_children():
			tw.tween_property(ok, "position", (ok as Node3D).position + Vector3(randf_range(-1.0, 1.0), 5.0, 7.0), 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.85, false).timeout
	for f in _barut:
		f.visible = true      # fıçılar da yerine döner
	await get_tree().create_timer(0.25, false).timeout
	await hud.fade_to(1.0, 0.3, Color.WHITE)
	_pause_world(false)
	player.gravity_on = true
	if GameState.autotest:
		print("AUTOTEST PASS chapter=0 variant=%s froze=%s sur=%s" % [GameState.autotest_variant, froze, "eski" if sur.eski_mi else "yeni"])
		if GameState.autotest_variant != "next":
			get_tree().quit(0 if froze else 1)
			return
	GameState.skip_title = true
	GameState.after_prologue = true
	Engine.time_scale = 1.0
	GameState.change_scene("res://scenes/chapter1.tscn", false)


## Donan karenin ismi: sol altta büyük "TOLGA", altında meslek ve zaman (film açılışlarındaki karakter kartı gibi).
func _show_caption() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 6
	add_child(cl)
	_caption = Control.new()
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_caption)
	var font: Font = load(Hud.FONT_TITLE)
	var name_l := Label.new()
	name_l.text = tr("UI_CH0_NAME")
	name_l.add_theme_font_override("font", font)
	name_l.add_theme_font_size_override("font_size", 120)
	name_l.add_theme_color_override("font_color", Color("ffd24a"))
	name_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	name_l.add_theme_constant_override("outline_size", 18)
	name_l.anchor_top = 1.0
	name_l.anchor_bottom = 1.0
	name_l.offset_left = 70
	name_l.offset_top = -430
	_caption.add_child(name_l)
	var sub := Label.new()
	sub.text = tr("UI_CH0_ROLE")
	sub.add_theme_font_override("font", font)
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", Color("f2e6c9"))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	sub.add_theme_constant_override("outline_size", 10)
	sub.anchor_top = 1.0
	sub.anchor_bottom = 1.0
	sub.offset_left = 78
	sub.offset_top = -290
	_caption.add_child(sub)
	# Soldan kayarak girer
	_caption.position.x = -500.0
	create_tween().tween_property(_caption, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Dünyayı dondurur: süreçler, parçacıklar, canlandırmalar durur (arayüz ve ses çalışır).
func _pause_world(on: bool) -> void:
	world.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	for n in world.find_children("*", "GPUParticles3D", true, false):
		(n as GPUParticles3D).speed_scale = 0.0 if on else 1.0
	for n in world.find_children("*", "CPUParticles3D", true, false):
		(n as CPUParticles3D).speed_scale = 0.0 if on else 1.0


## Ekran görüntüsü kipi (--shots=klasör): akışın ana anlarını kaydeder.
func _shot(file: String, wait: float) -> void:
	if _kare_on:
		await get_tree().create_timer(wait, false).timeout
		await _kare(file.substr(6))
		return
	if GameState.shots_dir == "":
		return
	await get_tree().create_timer(wait, false).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file + ".png"))
	print("shot: ", file)


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Donan karede iç içe yakalanan askerler (merdiven kuyruğu, korkuluk atlayışı) karede öyle kalırdı: aynı yerdeki
## ikinciyi yandaki boş yere (aynı zemin yüksekliğinde) kaydır
func _unstack_frozen() -> void:
	var men: Array[Node3D] = []
	for g in ["soldiers", "persons"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and (n as Node3D).is_visible_in_tree() and not (n as Node3D).has_meta("corpse") and not men.has(n):
				men.append(n)
	for i in men.size():
		for j in range(i + 1, men.size()):
			var a := men[i].global_position
			var b := men[j].global_position
			if Vector2(a.x - b.x, a.z - b.z).length() < 0.4 and absf(a.y - b.y) < 0.6:
				var d := Vector3(b.x - a.x, 0, b.z - a.z)
				d = d.normalized() if d.length() > 0.02 else Vector3.RIGHT
				for k in 6:
					var to := b + d.rotated(Vector3.UP, k * PI / 3.0) * 0.55
					if not Unclip.crowded(men[j], to, 0.4) and not Unclip.in_solid(men[j], to, 0.17):
						var fy := Unclip.floor_y(men[j], to, 0.6, 1.0)
						if not is_nan(fy) and absf(fy - to.y) < 0.5:
							men[j].global_position = Vector3(to.x, fy, to.z)
							break


# ================================================================ yürüyüş ve kare kanıtı (=yuru, =kare; TAŞIMA-3)

## =yuru: gerçek Player botu bölümün tek bacağını yürür: START → savunucu sırası (LINE'a 3 m: teslim). İleri tuşu basılı,
## yön her karede hedefe; takılma (8 sn yaklaşmama), düşme (dikey hız < −7) sayılır. Oklar oyuncunun çevresine yağar (akış
## aynı). Satır: TASIMA0YURU bacak=… ; son satır TASIMA0YURU OZET …
## =kare: oyuncunun kamerasından altı an (--dialogshots klasörüne an_XX_*.jpg) ve her anda 4 karenin ortalama çizim çağrısı /
## ilkel sayısı: açılış (yer yazısı, hedef), koşunun ortası, savunucu sırası (teslim), sabit bakış (iki sette AYNI kamera:
## bütçe), top (gözcü bağırışı + namlu parlaması), donan kare. Bacaklar ışınlanır (yazılımsal GL'de yürüyüş saatler sürer).
var _kare_on := false
var _kare_n := 0

func _yuru() -> void:
	_kare_on = GameState.autotest_variant == "kare"
	Engine.time_scale = 1.0
	hud.set_fade(0.0)
	player.global_position = start_p
	player.face(line_p + Vector3(0, 1.4, 0))
	player.show_remote(false)
	hud.set_objective(tr("UI_OBJ0_ARROWS"), line_p + Vector3(0, 1.4, 0))
	for i in 10:
		await get_tree().physics_frame
	var mes := Vector2(line_p.x - start_p.x, line_p.z - start_p.z).length()
	print("TASIMA0YURU set=%s start=%s line=%s stage=%s mesafe=%.1f teslim_mesafe=%.1f" % ["eski" if sur.eski_mi else "yeni", start_p, line_p,
		stage_p, mes, mes - 3.0])
	if _kare_on:
		_place.text = tr("UI_CH0_PLACE")
		_place.visible_ratio = 1.0
		await _kare("acilis")
		_place.visible_ratio = 0.0
		player.global_position = start_p.lerp(line_p, 0.5) + Vector3(0, 0.05, 0)
		player.face(line_p + Vector3(0, 1.4, 0))
		await _kare("kosu_orta")
		player.global_position = line_p + Vector3(0.8, 0.05, -2.0)
		player.face(line_p + Vector3(0, 1.3, 0.6))
		await _kare("teslim_savunucular")
		# bütçe: iki sette aynı kamera (peribolosun ortası, gediğe ve dış sura bakış)
		player.global_position = Vector3(-6.0, 0.05, 6.0)
		player.face(Vector3(0.0, 2.5, 14.0))
		await _kare("sabit_bakis")
		player.global_position = line_p + Vector3(0.8, 0.05, -2.0)
		player.face(line_p + Vector3(0, 1.3, 0))
		phase = "delivered"
		await _hit()                 # içinde "top" karesi (_shot → _kare)
		await _freeze()              # "donma" karesinden sonra çıkar
		return
	phase = "run"
	player.frozen = false
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	var sayi := 0
	while phase == "run" and t < 60.0:
		var h := _hedef_yer()
		if not _alindi and Vector2(player.global_position.x - h.x, player.global_position.z - h.z).length() < 1.6:
			_demet_al()
			h = _hedef_yer()
			best = 1e9
		if _verilen != sayi:
			sayi = _verilen
			best = 1e9
		player.face(Vector3(h.x, player.global_position.y + 1.4, h.z))
		Input.action_press("move_forward")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var p := player.global_position
		yol += Vector2(p.x - son.x, p.z - son.z).length()
		son = p
		if player.velocity.y < -7.0:
			dus += 1
		var dd := Vector2(p.x - h.x, p.z - h.z).length()
		if dd < best - 0.3:
			best = dd
			iz = t
		if t - iz > 8.0:
			takil += 1
			break
	Input.action_release("move_forward")
	print("TASIMA0YURU bacak=start_line sure=%.1f yol=%.1f takilma=%d dusme=%d teslim=%s son=%s" % [t, yol, takil, dus,
		"tamam" if phase == "delivered" else "YOK", player.global_position.snapped(Vector3.ONE * 0.1)])
	print("TASIMA0YURU OZET set=%s bacak=1 takilma=%d dusme=%d teslim=%s sure=%.1f yol=%.1f" % ["eski" if sur.eski_mi else "yeni",
		takil, dus, "tamam" if phase == "delivered" else "YOK", t, yol])
	get_tree().quit(0)


func _kare(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 4:
		await get_tree().process_frame
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	var cam := get_viewport().get_camera_3d()
	print("TASIMA0KARE %s kamera=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), cam.global_position.snapped(Vector3.ONE * 0.1) if cam else Vector3.ZERO,
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])
