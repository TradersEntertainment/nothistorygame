extends Node3D
## Bölüm 20 (Osmanlı tarafı) — Gedik (Tolga · 7 Mayıs 1453, gündüz, Urban'ın büyük topu).
##
## Aynı günün öbür yüzü: gündüz Urban'ın topu Mesoteichion'u döver, gece savunucular gediği kapatır.
## Tolga topun ekibindedir: doldur ve nişan al (GunDrill), sonra namluyu zeytinyağıyla soğut (E basılı tut).
## Soğutulmayan namlu çatlamaya başlar (Urban: "Tunç sabır ister"). Üç atış. Akşam: açılan gediğin karesi.
##   20O.1 Gedik açıldı (en az iki isabet) · 20O.2 Surlar dayandı, yarın yine
##   Gece yarısı hücumu: Urban'ın uzattığı tüfekle mazgaldakilere, sonra azaplarla gediğe (WaveRunner, surda tüfekçi).
## Sabırsızlığın bedeli: çatlayan namluya Urban yarım barut koyar, sonraki gülle kısa düşer (nişan yükseltilmeli).
## Topun çatlağı 6a'da ya da 10B'de Tolga'nın bandıyla sarıldıysa (cannon_taped) eski şerit ilk çatlağı tutar; değilse
## çantada bant varsa çatlak yeniden sarılabilir. Kalan çatlaklar 32o'da anılır: büyük top o gün susar.
## 10B'de ad konan topu Urban adıyla anar; döküm kötüyse (ch10b_quality < 2) top bir çatlakla başlar.
## Dallanma v3: Edirne'deki kısa deneme güllesi (34O.2) topu bir çatlakla başlatır; 28o'da kayan kızak (28O.2) yatağı eğri
## bırakır (nişan bandı dar), ilk seferde oturan kızak (28O.1) sağlam (bant geniş).
##   --autotest[=wide|lose|hot|hot_taped|hot_tape|named|flawed|edirne|edirne_ok|edirne_cember]   (varsayılan: 20O.1; hot*: namlu hiç
##   soğutulmaz; edirne: 34O.2 + 28O.2, edirne_ok: 34O.1 + 28O.1, edirne_cember: edirne, ama çatlak 34o'da bulunup çemberlenmiş)
##   --eskisur[=20o]   eski set (LandWalls) — geri dönüş anahtarı (karar 13); anahtarsız: yeni Mesoteikhion kesimi
##                     (SurSetSahne + bölüm bağdaştırıcısı SurSet; Bölüm 20 ile aynı sahne ve çerçeve)

const Yoldas := preload("res://scripts/npc/yoldas.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
var sur_er: Node3D                # surdaki canlı savunucular (Garrison.karsi_sur)
const SavasAlani := preload("res://scripts/level/savas_alani.gd")      # topun çevresi: çiğnenmiş toprak, iş yeri, toz, duman
const Mutfak := preload("res://scripts/level/mutfak.gd")
const SurYikim := preload("res://scripts/level/sur_yikim.gd")
const KarsiAtes := preload("res://scripts/combat/karsi_ates.gd")
const DipKurtar := preload("res://scripts/player/dip_kurtar.gd")
const Omuz := preload("res://scripts/npc/omuz.gd")
const NamluCember := preload("res://scripts/level/namlu_cember.gd")
const IsiIbresi := preload("res://scripts/ui/isi_ibresi.gd")
const SHOTS := 3
const COOL_TIME := 2.4
const COOL_SICAK := 4.2          # ikinci soğutma: namlu kor gibi, yağ kesilince yeniden kızar
const ISI_GERI := 8.0
## Bölüm sabiti: true → eski set (geri dönüş; komut satırında --eskisur ile de)
const ESKI_SUR := false

var walls: LandWalls
## Bölüm bağdaştırıcısı (Bölüm 20 ile aynı): sette yer soran her şey buradan
var sur: SurSet
var _ceset: SurSetSahne.CesetSayac        # autotest: düellocuların zemine göre en derin yeri (tasima4 §3)
var gun: Node3D
var player: Player
var hud: Hud
var urban: Person
var crew: Array[Soldier] = []
var drill: GunDrill
var gun_crew: CannonCrew
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var hits := 0
var _acc := 0.0
var _cool := 0.0
var cracks := 0
var _tape_held := false       # namludaki eski şerit (6a/10B) bir çatlağı tuttu
var _taped_now := 0           # bu bölümde bantla sarılan çatlaklar
var _yine_dedi := false       # Urban "Yine mi şerit?" dedi
var _sogumadi := 0               # yetişilemeyen soğutma
var _flawed := false           # 10B'nin kötü dökümü: top bir çatlakla başladı
var _edirne_crack := false     # 34O.2: Edirne'de deneme güllesi kısa düştü, tunç orada yoruldu (top bir çatlakla başlar)
var _bed := ""                 # 28o'da kızağın yatağı: "crooked" (28O.2, nişan bandı dar) / "sound" (28O.1, geniş)
var _photo := ""
var _t := 0.0
var yikim: Node3D                # güllenin aşama aşama yıktığı duvar (eski sette yok)
var karsi: Node3D                # surdaki topun karşı ateşi (ikinci doldurma)
var _toplar: Array = []          # surdaki öteki küçük toplar
var _atis := 0                   # süren atış (1..3)
var _carpilan := 0               # sonucu sura işlenen son atış
var _crew_onceki := ""
var _trespass: Trespass


func _ready() -> void:
	GameState.snapshot(20)
	var v := GameState.autotest_variant
	if GameState.autotest and v.begins_with("hot"):
		# hot: bantsız çanta, hot_taped: top 6a'da bantlandı (çantada bant yok), hot_tape: çantada bant
		# hot_bang: 10B.3, bantlı top Nisan'da patladı (bu topta eski şerit yok), çantada bant
		GameState.flags["cannon_taped"] = v in ["hot_taped", "hot_bang"]
		GameState.flags["big_bang"] = v == "hot_bang"
		if not v in ["hot_tape", "hot_bang"]:
			GameState.bag.erase("tape")
		elif not GameState.has_item("tape"):
			GameState.gain("tape", "test")
	if GameState.autotest and v.begins_with("edirne"):
		# Dallanma v3: topun geçmişi. edirne: 34O.2 + 28O.2 (kısa deneme, eğri yatak) · edirne_ok: 34O.1 + 28O.1
		var bad := v != "edirne_ok"
		if v == "edirne_cember":
			GameState.flags["cember34"] = true
		GameState.chapter_outcomes[34] = "34O.2" if bad else "34O.1"
		GameState.chapter_outcomes[28] = "28O.2" if bad else "28O.1"
	if GameState.autotest and v in ["named", "flawed"]:
		# 10B: topa ad kondu ('Pazartesi' / 'Koli'); flawed: döküm Sırp kalıplarıyla (kalite 1)
		GameState.flags["cannon_name"] = 0 if v == "named" else 1
		GameState.flags["ch10b_quality"] = 2 if v == "named" else 1
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	sur = SurSet.sec("20o", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		walls = ss
	add_child(walls)
	SavasAlani.hendek.call_deferred(walls)
	if GameState.autotest:
		_ceset = SurSetSahne.ceset_sayac(self, sur)
	# Kuşatma sürerken şehir ve surlar arası Bizans'ın: oyuncu gedikten ya da açık bir kapıdan içeri girerse savunucular
	# yakalayıp dışarı atar (Trespass)
	_trespass = Trespass.attach(self, player, hud).savas(func() -> bool: return phase in ["assault", "rush", "geri"])      # gece hücumunda kılıcı belinde: yakalanmaz, dövüşür
	_dip = DipKurtar.kur(self, player, hud, {"yer": _dolgu_basi, "bak": sur.gedik() + Vector3(0, 1.6, 0), "evre": func() -> String: return phase,
		"acik": not sur.eski_mi, "dipte": func(p: Vector3) -> bool: return phase in ["evening", "assault", "rush", "geri"] \
			and p.y < sur.teras_y() - 2.6 and p.z > sur.hendek_z0()})
	walls.make_day()
	SavasAlani.isik(walls)
	walls.field.bombard = true          # bütün hat döver: sağda solda bataryalar ateş eder
	yikim = SurYikim.kur(walls, sur)      # gün sağlam surla başlar: her isabet bir aşama yıkar (gedik ve moloz baştan hazırdı)
	walls.set_repair(LandWalls.STAGES if yikim == null else 0)
	gun = walls.build_great_gun()
	if GameState.flags.get("cember34", false):      # Edirne'de geçirilen çemberler topla birlikte geldi (yazı "çember tutmuş" diyor)
		for c: Vector2 in [Vector2(-2.01, 1.03), Vector2(-2.53, 1.045), Vector2(-2.95, 1.055)]:      # yarıçaplar: tests/_cevre/cember_olc.gd
			NamluCember.halka(gun.get_node("Pivot"), c.x, c.y, 0.0, 0.11, 0.022)
	SavasAlani.topcu_yeri(gun)
	SavasAlani.set_nobeti.call_deferred(self, [-20.5, -23.5, -27.5, -30.5, -34.5, -38.5, -42.0, -46.5])      # setin nöbetçileri ve kazıcıları
	SavasAlani.zemin.call_deferred(gun, Vector2(gun.position.x, gun.position.z))      # ova maskesi kurulunca
	drill = GunDrill.new()
	hud.add_child(drill)
	drill.fired.connect(func(a: float): _acc = a)
	_setup_gun_crew()
	# 6a/10B'de sarılan şerit namlunun belinde, iki parçanın birleştiği yerde görünür
	if _eski_serit():
		_tape_band(0.15)
	urban = Person.new({"coat": Color("6a4a2c"), "pants": Color("3a2a1e"), "hat": "kalpak", "face": "urban", "mustache": true, "beard": true,
		"hair": Color("8a5a2a"), "apron": Color("4a3020"), "skin": Color("e8b894")})
	# Urban topun kuyruğunun sağında: oyuncunun ilk bakışında namlu araya girmesin
	urban.position = gun.position + Vector3(4.8, 0, 4.4)
	add_child(urban)
	urban.look_target = player
	_build_tally()
	# Önceki hücumlardan kalanlar: hendekte ve sur dibinde yatan azaplar, düşmüş hasır kalkanlar
	var lanes: Array = [[Vector3(-26.0, 0, 27.5), Vector3(26.0, 0, 27.5), 5.0], [Vector3(-24.0, 0, 17.9), Vector3(24.0, 0, 17.9), 0.6]]
	if not sur.eski_mi:
		# yeni: hendek dibi (aynı oranda; dolgu yanları) ve teras (sur dibi)
		var zh := sur.hendek_z(0.47)
		var zt := sur.dis_sur_z1() + 1.9
		lanes = [[Vector3(-26.0, 0, zh), Vector3(-9.0, 0, zh), 5.0], [Vector3(9.0, 0, zh), Vector3(26.0, 0, zh), 5.0],
			[Vector3(-24.0, 0, zt), Vector3(-4.5, 0, zt), 0.6, 3, 2041], [Vector3(4.5, 0, zt), Vector3(24.0, 0, zt), 0.6, 2, 2057]]      # ortası boş: dövüş bir ölünün üstündeydi
	for lane: Array in lanes:
		var bx := BattleExtras.new()
		bx.side = "osm"
		add_child(bx)
		bx.hit_every = 0.0
		bx.populate(lane[0], lane[1], lane[2], 0, 5 if lane.size() < 4 else int(lane[3]), 0, 2020 + int(lane[0].z) if lane.size() < 5 else int(lane[4]))
	for i in 4:
		var s := Soldier.new([Color("b3262d"), Color("6a4a3a"), Color("2f5fa8"), Color("8a6a4a")][i], "stand", "bork" if i % 2 == 0 else "turban")
		s.position = gun.position + Vector3([-6.2, -7.4, 6.6, 8.2][i], 0, [2.4, 3.9, 2.4, 3.4][i])      # soldaki ikisi hedef hattının dışında (biri nişanda gediği başıyla örtüyordu)
		add_child(s)
		crew.append(s)
	# Topun çevresi boş kalmasın: iki yanda (setle topçu ordugâhı arasında) sancaklı bölükler, halat çitin ardında
	# topu seyreden askerler, karşıda surlarda Bizans nöbetçileri (uzak)
	for spec in [[Vector3(-40.0, 0, 123.0), Color("b3262d"), Color("2e6a3a")], [Vector3(-22.0, 0, 124.0), Color("2f5fa8"), Color("b3262d")],
			[Vector3(40.0, 0, 123.0), Color("6a4a3a"), Color("f0ece0")], [Vector3(58.0, 0, 124.0), Color("3a6b3a"), Color("b3262d")]]:
		walls.field.formation(spec[0], spec[1], 8, 5, spec[2])
	for i in 7:
		var o := Soldier.new([Color("8a6a4a"), Color("b3262d"), Color("6a4a3a"), Color("3a6b3a")][i % 4], "stand", ["bork", "turban"][i % 2])
		o.position = gun.position + Vector3(-7.5 + i * 2.6 + (i % 2) * 0.4, 0, 13.0 + (i % 3) * 0.5)
		o.rotation.y = PI + (i - 3) * 0.08
		add_child(o)
		DostTepki.tak(o, player, {"kalkan": false})      # surdan gelen gülleye eğilir, sesin geldiği yere bakar
		if i % 3 == 1:
			o.equip("spear")
		elif not Scenery.HALK0:      # ASCI 44: seyirciler sıra hâlinde dikilmez: ikişer konuşur, biri elini siper edip bakar
			o.rig.activity = ["sohbet_el", "", "sohbet_dinle", "sohbet_iki_el", "", "goge_siper", "sit_ground"][i]
		if not Scenery.HALK0:      # oylama 1: eşit aralıkla sıra: üçlü ve ikili öbek (birbirine dönük), bir gözcü, bir oturan
			var ob: Vector3 = [Vector3(-5.6, 0, 13.6), Vector3(-5.6, 0, 13.6), Vector3(-5.6, 0, 13.6), Vector3(0.7, 0, 14.0), Vector3(0.7, 0, 14.0), Vector3.ZERO, Vector3.ZERO][i]
			if i < 5:
				var a: float = [0.4, 2.6, 4.6, 0.3, 3.3][i]
				o.position = gun.position + ob + Vector3(sin(a), 0, cos(a)) * (0.75 if i < 3 else 0.6)
				o.rotation.y = a + PI
			else:
				o.position = gun.position + (Vector3(4.6, 0, 12.9) if i == 5 else Vector3(6.6, 0, 13.5))
				o.rotation.y = PI + (0.0 if i == 5 else 0.5)
	# 26 Aralık: surdakiler canlı; gece hücumunda gerçekten atarlar (gündüz top 120 m ötede: atış yok, siperde iş görürler)
	sur_er = Garrison.karsi_sur(self, sur, player, {"tohum": 2010, "atis": false, "pay": 0.12, "hasar": 5.0, "bos": Vector2(12.0, 34.0), "alev": 0.4})
	_toplar = (sur_er.toplar as Array).duplicate()
	if yikim:
		var sp: MultiMeshInstance3D = null
		for m: MultiMeshInstance3D in gun.find_children("*", "MultiMeshInstance3D", true, false):
			if m.has_meta("xforms") and (m.get_meta("xforms") as Array).size() == 12:
				sp = m
		karsi = KarsiAtes.kur(self, player, hud, sur_er, {"zemin": func(_x: float, _z: float) -> float: return sur.ova_y(), "sepet": sp,
			"yazi": tr("UI_20O_KARSI"), "bagli": func() -> bool: return gun_crew.state == "aim" or hud.is_choosing()})
	# Karşıda gedikte Bizanslılar gündüz de onarır: kazık çakanlar, toprak ve kalas taşıyanlar (top vurdukça)
	var fight := WallFight.new()
	_onaran = fight
	fight.sur = sur
	add_child(fight)
	if sur.eski_mi:
		fight.add_builders(LandWalls.BREACH + Vector3(0, 0, -1.4), 4, 2070)
		fight.add_carriers(LandWalls.DEPOT + Vector3(-2.6, 0, 2.6), LandWalls.BREACH + Vector3(0, 0, -2.6), 4, 2080)
	else:
		fight.add_builders(sur.gedik_onu() + Vector3(0, 0, 0.4), 4, 2070)
		fight.add_carriers(sur.depo() + Vector3(-2.6, 0, 2.6), sur.gedik_onu(), 4, 2080)
	if yikim:      # duvar ayaktayken onarılacak gedik yok: akşam, gedik açılınca gelirler
		fight.visible = false
		fight.process_mode = Node.PROCESS_MODE_DISABLED
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		if GameState.autotest and not _kisa():
			_yuru_surucu()
		_run()


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH20O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH20O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	# Tolga topçu yerine arkadan gelir, Urban'a kendi yürür (testte ustanın 3.4 m önü: SAYDIST). Namlu ikisinin arasına girmez.
	player.global_position = gun.position + (Vector3(3.2, 0.05, 7.4) if GameState.autotest else Vector3(2.6, 0.05, 11.6))
	player.face(urban.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Açılış sözleri oyuncu serbestken akar (65 sn donuk dinliyordu): selam ustaya yürürken; "bana el lazım" der demez iş açılır, ustanın tarifi top doldurulurken.
	# Topun geçmişi (çatlak, nişan bandı) ilk doldurmadan önce kurulur, yalnız sözü sonra gelir.
	# Büyük top günde en çok yedi kez atabilirdi (her atıştan sonra soğuma, yeniden doldurma saatler sürerdi)
	var tarif: Array = [["SPK_TOLGA", "D20O_T_01"], ["SPK_URBAN", "D20O_U_02"], ["SPK_URBAN", "D20O_U_SEVEN", urban.emote.bind("nod")]] + _named_gun() + _gun_history()
	hud.set_objective(tr("UI_OBJ20O_URBAN"), urban, 1.9)
	player.frozen = false
	await hud.soz_akisi([["SPK_NIHAT", "D20O_N_01"], ["SPK_URBAN", "D20O_U_01"]], {"konusan": urban, "menzil": 9.0})
	hud.soz_akisi(tarif, {"is": true})
	_usta_yaninda()
	if GameState.autotest:
		await hud.soz_bitsin()      # test botu ışınlanır: konuşan görüşten çıkmasın
	if cracks > 0:
		_catlak_ciz(0, false)
	var atislar := SHOTS
	if GameState.autotest and not _kisa():      # yürüyen botun işi akşamdan sonra: gündüzü öteki botlar oynar
		atislar = 0
		hits = SHOTS
		for i in SHOTS:
			yikim.ilerle(sur.gedik() + Vector3(0, 4.0, 1.3))
	for shot in atislar:
		phase = "drill"
		_atis = shot + 1
		if GameState.autotest:      # oyuncu zaten topun başında: her atışta yeniden ışınlanmaz
			player.global_position = gun.position + Vector3(3.0, 0.05, 6.0)
			player.face(sur.gedik() + Vector3(0, 4.0, 0))
		gun_crew.objective_head = tr("UI_OBJ20O_LOAD") % [shot + 1, SHOTS]
		var wide := GameState.autotest_variant == "wide"
		# Üçüncü doldurma öncekilerin aynısı değil: iki topçu barutu ve tapayı koyar, Tolga'ya gülle, tokmak ve nişan kalır
		gun_crew.helped = shot == SHOTS - 1 and not GameState.autotest
		gun_crew.help_kadar = "ball"
		gun_crew.on_help = _yamak_adim
		# Çatlak namluya tam barut konmaz: gülle kısa düşer
		drill.start(0.25 + shot * 0.1, 0.16, 1.0 - 0.1 * cracks)
		_karsi_ac(shot)
		while drill.active:
			await get_tree().process_frame
		if karsi:
			karsi.kapa()
		if GameState.autotest and wide:
			_acc = 0.2
		hud.set_objective("")
		await _fire()
		if shot < SHOTS - 1:
			_gun_ilerle(shot)
			if shot == SHOTS - 2 and not GameState.autotest:
				_yamak_gel()
			await _cool_step(shot == SHOTS - 2)
	await _evening()
	# Gece yarısı hücumu (7 Mayıs gecesi azaplar gediğe yüklendi): Bölüm 20'nin Osmanlı aynası
	await _assault()
	await _end_chapter()


## Urban'ın topu: elle doldurma ve nişan (CannonCrew). Barut fıçıları ve gülle yığını topun yanında.
func _setup_gun_crew() -> void:
	gun_crew = CannonCrew.new()
	add_child(gun_crew)
	gun_crew.player = player
	gun_crew.hud = hud
	gun_crew.pivot = gun.get_node("Pivot")
	gun_crew.muzzle = gun.get_node("Pivot/Muzzle")
	gun_crew.recoil_node = gun
	gun_crew.aim_spot = gun.to_global(Vector3(0, 0, 8.5))
	gun_crew.aim_back = 13.5
	gun_crew.aim_side = 2.6          # namlunun yanında: dev namlu sura bakışı kapatmasın
	gun_crew.supplies = {"powder": gun.to_global(Vector3(-2.7, 0, 2.2)), "ball": gun.to_global(Vector3(3.8, 0, -0.5)),
		"wad": gun.to_global(Vector3(-2.8, 0, 5.6)), "rammer": gun.to_global(Vector3(2.8, 0, 5.6))}
	gun_crew.spawn = ["wad"]
	gun_crew.target = func() -> Vector3: return sur.gedik() + Vector3(0, 4.0, 0)
	gun_crew.hit_radius = 5.0
	gun_crew.tolerance = 16.0
	gun_crew.ground_y = sur.ova_y()
	gun_crew.ok_acc = 0.5            # bölümün isabet eşiği: "İsabet!" denirken ekran "Kısa kaldı" yazmaz
	gun_crew.zemin = sur.dis_zemin_y  # kara: düşen gülle toprak savurur, hendeğin dibine kadar iner
	gun_crew.load_radius = 3.2
	gun_crew.design_elev = 5.0
	gun_crew.pitch_min = -2.0
	gun_crew.pitch_max = 14.0
	gun_crew.yaw_limit = 6.0
	# Nişana geçerken siperlik halatlarla kalkar: oyuncu hedefini (gediği) görür
	gun_crew.on_aim = func(): walls.gun_screen(true, 0.7 if not GameState.autotest else 0.02)
	# Parlama ve duman topun sesiyle aynı anda (fitil yanmadan önce parlıyordu)
	gun_crew.on_blast = func(): walls.fire_flash()
	gun_crew.after_fire = func():
		pass     # siperlik fire_flash'ten sonra kendiliğinden iner
	gun_crew.help_from = gun.to_global(Vector3(1.35, 1.25, -5.4))
	gun_crew.ball_cam = true       # ateşte kamera gülleyi sura kadar izler
	gun_crew.tas_hedef = true      # taş gülle: sura çarpınca kırık taş ve kireç tozu (alev topu değil)
	if not sur.eski_mi:
		gun_crew.yuzeyde = true
		gun_crew.cam_geri = 15.0   # çöken duvar baştan sona kadraja sığsın
		gun_crew.cam_bekle = 2.7
	gun_crew.setup()
	drill.bind(gun_crew)


func _fire() -> void:
	if not drill.physical:
		walls.fire_flash()
		Audio.sfx_at("sahi", gun, 2.5)
		Vfx.explosion(self, gun.position + Vector3(0, 1.6, -5.0), 1.6)
		player.shake(1.0)
		var tw := create_tween()
		tw.tween_property(gun, "position:z", gun.position.z + 0.8, 0.12)
		tw.tween_property(gun, "position:z", gun.position.z, 1.2)
		await get_tree().create_timer(1.6, false).timeout
	var hit := _acc >= 0.5
	var at := sur.gedik() + Vector3(randf_range(-1.5, 1.5) if hit else randf_range(-14, 14), 3.0 if hit else 1.0, 1.2 if hit else 6.0)
	if not sur.eski_mi and not hit:
		# ıska: sur dibine, terasa (eski: sur dibinin 6 m önü, set)
		at = Vector3(at.x, sur.teras_y() + 1.0, sur.dis_sur_z1() + 4.4)
	if drill.physical and drill.last_impact != Vector3.INF:
		at = drill.last_impact
	if yikim == null or not drill.physical:
		walls.impact(at)
		Audio.sfx_at("gulle_duvar", at, -6.5)
	_tally_mark(hit)
	if yikim:
		_carpti(hit, at)
	if hit:
		hits += 1
		if yikim == null:
			walls.set_repair(maxi(0, LandWalls.STAGES - hits * 4))
		# Ekip ve Urban sevinir; seyreden askerler bağırır
		for c in crew:
			if is_instance_valid(c):
				c.emote("cheer")
		urban.emote("cheer")
		Audio.sfx("sevinc", 1.0, 1.05)
		await hud.say("SPK_URBAN", "D20O_U_HIT_%d" % mini(hits, 3))
	elif _hendege_dustu():
		await hud.say("SPK_URBAN", "D20O_U_MISS")
	else:
		await get_tree().create_timer(1.6, false).timeout      # suru aşan ya da yana giden gülle: ölçüsü ekranda


## Gülle değdiği anda (gülle kamerası hâlâ oradayken) duvarın sıradaki aşaması yıkılır. Iska hiçbir şey açmaz.
func _carpti(hit: bool, at: Vector3) -> void:
	if _carpilan >= _atis:
		return
	_carpilan = _atis
	var top_vardi: bool = is_instance_valid(yikim.top)
	if hit:
		yikim.ilerle(at)
	if _atis == 2:      # karşı ateşin sonu da oyuncunun eseri
		var sustu: bool = top_vardi and not is_instance_valid(yikim.top)
		hud._toast(tr("UI_20O_KARSI_SUS" if sustu else "UI_20O_KARSI_SUR"), Color("9fe0a0") if sustu else Color("ff9a6a"), 3.6)
	if not is_instance_valid(yikim.top):
		sur_er.toplar = _toplar.duplicate()


## İkinci doldurmada gediğin yanındaki küçük top topçuya nişan alır; vurulup düşmediyse üçüncüde de (daha seyrek) sürer
func _karsi_ac(atis: int) -> void:
	if karsi == null or atis == 0 or not is_instance_valid(yikim.top):
		return
	sur_er.toplar = [yikim.top_agzi()]
	karsi.ara = Vector2(5.0, 7.0) if atis == 1 else Vector2(8.0, 10.0)
	karsi.ac(3.5 if atis == 1 else 7.0)


## Son gülle surun önüne, hendeğe düştü mü (Urban'ın "Hendeğe düştü" sözü ancak o zaman doğru)
func _hendege_dustu() -> bool:
	var z := drill.last_impact.z
	return not drill.physical or z == INF or (z > sur.dis_sur_z1() + 1.0 and z < sur.hendek_z1() + 6.0)


## Atış tahtası: kara tahta bir direğe çakılı, üstünde "BUGÜN · 7 ATIŞ"; her atışta bir çizik (isabet kırmızı).
var _tally: Node3D
var _tally_n := 0


func _build_tally() -> void:
	_tally = Node3D.new()
	add_child(_tally)
	_tally.global_position = gun.position + Vector3(6.2, 0, 3.0)
	_tally.rotation.y = deg_to_rad(-35)
	# İki kazığa çakılmış is karası dört tahta (eskiden tek direkte havada duran düz siyah kutuydu)
	Mutfak.direkler(_tally, [[Vector3(-0.56, -0.2, 0), Vector3(-0.52, 2.42, 0.01), 0.05], [Vector3(0.55, -0.2, 0), Vector3(0.57, 2.34, 0.0), 0.047]], Color("6a4e32"), 20)
	var th: Array = []
	for i in 4:
		th.append([Mutfak.kalas_xf(Vector3(1.42 - 0.05 * (i % 2), 0.205, 0.035), Vector3(0.02 * (i % 3 - 1), 1.555 + i * 0.207, 0.068), Vector3(0, 0, [0.6, -0.5, 0.3, -0.8][i])),
			Color("3a3027").lightened(0.03 * (i % 2))])
	Mutfak.kalaslar(_tally, th)
	preload("res://scripts/level/el_yazi.gd").tabela(_tally, "BUGÜN · 7 ATIŞ", Vector3(0, 2.13, 0.12), 26, Color("f2eee0"), Vector3.ZERO, 1.15)


func _tally_mark(hit: bool) -> void:
	if _tally == null:
		return
	Props.box(_tally, Vector3(0.04, 0.34, 0.01), Vector3(-0.5 + _tally_n * 0.14, 1.8, 0.115), Color("d83a2a") if hit else Color("f2eee0"), Vector3(0, 0, 8))
	_tally_n += 1


## Namlunun çevresinde gri bir şerit (koli bandı): pivotun yerel z'sinde (namlu -z'ye bakar).
## Urban şeride uzanıp parmağıyla vurur, dinler (yalnız şaşırıyordu).
## Önce namlunun yanına yürür (7 m öteden boşluğa uzanıyordu), namlunun yan yüzüne vurur; bekleyen sonra konuşturur.
func _urban_tap(z: float) -> void:
	var pv := gun.find_child("Pivot", true, false) as Node3D
	if pv == null or urban == null:
		return
	if _urban_yer == Vector3.INF:
		_urban_yer = urban.global_position
	var ys := -1.0 if pv.to_local(urban.global_position).x < 0.0 else 1.0      # durduğu yandan
	var yan := pv.to_global(Vector3(1.75 * ys, 0, z))
	yan.y = urban.global_position.y
	await Stage.approach(urban, yan, 0.0, 2.6)
	var at := pv.to_global(Vector3(1.05 * ys, 0.15, z))
	Stage.face(urban, at)
	Stage.reach(urban, at, 0.5)
	get_tree().create_timer(0.45, false).timeout.connect(Audio.sfx.bind("kick_metal", -14.0, 1.6))


## Tarif sürerken usta da topun kuyruğundan dolanıp barut ve tapanın durduğu yana geçer: söylediği iş yapılırken oyuncunun
## karşısındadır (namlunun öbür yanında kalıyordu). Atışlarda nişancının sol önünde durur: "İsabet!" diye sevinirken kadrajdadır
## (sağda, kadrajın dışındaydı; soğutmadan sonra da tokmak sehpası yüzünü örtüyordu).
func _usta_yaninda() -> void:
	_urban_yer = gun.position + Vector3(-4.7, 0, 4.5)
	if Stage.fast():
		urban.global_position = _urban_yer
		return
	var kuyruk := gun.position + Vector3(0.8, 0, 9.2)
	var y = Yoldas.onden(urban, player, [kuyruk, gun.position + Vector3(-5.0, 0, 5.8)], {"geri": 60.0, "hiz": 2.0})
	await hud.soz_bitsin()
	y = Yoldas.onden(urban, player, [_urban_yer], {"geri": 60.0, "hiz": 2.2})
	var t := 0.0
	while not y.bitti and t < 14.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
	y.dur()


var _urban_yer := Vector3.INF

## Söz bitti: Urban topun kuyruğundaki yerine döner (dolduran oyuncunun önünden çekilir)
func _urban_don() -> void:
	if _urban_yer != Vector3.INF:
		Stage.approach(urban, _urban_yer, 0.0, 2.0)


func _tape_band(z: float) -> void:
	var pv := gun.find_child("Pivot", true, false) as Node3D
	if pv:
		Props.cyl(pv, 1.075, 0.22, Vector3(0, 0, z), Color("9a9a94"), Vector3(90, 0, 0), 16)


## 6a/10B'de sarılan şerit bu topta mı: Büyük Patlama'da (10B.3) bantlı top Nisan'da patladı, buradaki onun ağabeyi.
func _eski_serit() -> bool:
	return GameState.flags.get("cannon_taped", false) and not GameState.flags.get("big_bang", false)


## Bölüm 10B'de Tolga'nın ad koyduğu top (cannon_name): Urban onu adıyla anar. 10B.3'te (Büyük Patlama) o top patlamıştı;
## bu onun ağabeyidir. Döküm "Sırp kalıplarıyla" yapıldıysa (ch10b_quality < 2) tuncun karnında bir kabarcık vardır: top
## güne bir çatlakla başlar (barutu azalır; 32o'da iki çatlakla susar).
func _named_gun() -> Array:
	if not GameState.flags.has("cannon_name"):
		return []
	if GameState.flags.get("big_bang", false):
		return [["SPK_URBAN", "D20O_U_NAME_GONE"]]
	var soz: Array = [["SPK_URBAN", "D20O_U_NAME_%d" % (clampi(int(GameState.flags["cannon_name"]), 0, 3) + 1)]]
	if int(GameState.flags.get("ch10b_quality", 2)) < 2:
		_flawed = true
		cracks = 1
		soz.append(["SPK_URBAN", "D20O_U_FLAW", urban.emote.bind("facepalm")])
	return soz


## Dallanma v3 (docs/BRANCHING_V3.md §2.1): topun geçmişi burada hatırlanır. Ocak'ta Edirne'deki deneme güllesi kısa
## düştüyse (34O.2) tunç orada yorulmuştu: top güne bir çatlakla başlar (10B'nin kötü dökümü gibi; ikisi birden bir çatlak).
## 11 Nisan'da kızak kaydıysa (28O.2) topun yatağı eğri oturdu: nişan bandı dar; ilk seferde oturduysa (28O.1) geniş.
func _gun_history() -> Array:
	var soz: Array = []
	match Siege.outcome(34):
		"34O.2":
			# 34o'da tunç korunduysa (kolonyayla bulunan çatlağa çember ya da az barut) top güne çatlakla başlamaz
			var korundu := ""
			if GameState.flags.get("cember34", false):
				korundu = "UI_20O_TUNC_CEMBER"
			elif String(GameState.flags.get("tunc34", "")) == "az_barut":
				korundu = "UI_20O_TUNC_AZBARUT"
			if cracks == 0 and korundu != "":
				get_tree().create_timer(3.0, false).timeout.connect(func() -> void: hud._toast(tr(korundu), Color("c8e6c8"), 4.5))
			elif cracks == 0:
				cracks = 1
				_edirne_crack = true
				soz.append(["SPK_URBAN", "D20O_U_EDIRNE_SHORT", urban.emote.bind("facepalm")])
		"34O.1":
			if not _flawed:      # "bir çatlakla başlıyor"un ardından "Tunç sağlam, yamak" demez
				soz.append(["SPK_URBAN", "D20O_U_EDIRNE_OK"])
	match Siege.outcome(28):
		"28O.2":
			_bed = "crooked"
			gun_crew.tolerance = 11.0
			soz.append(["SPK_URBAN", "D20O_U_BED_CROOKED"])
		"28O.1":
			_bed = "sound"
			gun_crew.tolerance = 21.0
			soz.append(["SPK_URBAN", "D20O_U_BED_SOUND"])
	return soz


## Büyük top saatlerce soğur (günde yedi atış): her atıştan sonra güneş ilerler. Sabah şehrin üstünde, öğle güneyde, ikindi ordunun
## ardında; surun yüzü ve gölgeler atıştan atışa değişir
func _gun_ilerle(atis: int) -> void:
	if not is_instance_valid(walls.moon):
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(walls.moon, "rotation_degrees", [Vector3(-62, 88, 0), Vector3(-32, 32, 0)][mini(atis, 1)], 9.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(walls.moon, "light_color", [Color("fff4e0"), Color("ffdcae")][mini(atis, 1)], 9.0)


const YAMAK := [2, 0]                  # crew sırası: sağdaki barut kepçesini, soldaki tokmağı tutar
const YAMAK_IS := [Vector3(1.8, 0, -5.4), Vector3(-1.8, 0, -5.4)]
const YAMAK_YOL := [Vector3(6.2, 0, -3.6), Vector3(-5.4, 0, -3.2)]      # gülle yığınının ve küpün dışından

## İkinci soğutma sürerken iki topçu namlunun ağzına gelir; barutla tapa konunca yerlerine döner
func _yamak_gel() -> void:
	for i in 2:
		_yamak_yuru(i, [YAMAK_YOL[i], YAMAK_IS[i]])


func _yamak_yuru(i: int, yol: Array) -> void:
	var s := crew[YAMAK[i]]
	var yer := func(_x: float, _z: float) -> float: return gun.global_position.y
	for q: Vector3 in yol:
		if not is_instance_valid(s):
			return
		await Stage.walk_on_ground(s, gun.position + q, yer, 2.4, gun_crew.muzzle.global_position)


func _yamak_adim(adim: String) -> void:
	var agiz := gun_crew.muzzle.global_position
	var dik := Vector3(0.25, 3.0, 0.6)
	var is_ := adim in ["powder", "wad"]
	gun_crew._crew_tool(crew[YAMAK[0]], "powder_ladle", agiz if is_ else dik, is_)
	gun_crew._crew_tool(crew[YAMAK[1]], "rammer", dik, false)
	if not is_:
		_yamak_yuru(0, [YAMAK_YOL[0], Vector3(6.6, 0, 2.4)])
		_yamak_yuru(1, [YAMAK_YOL[1], Vector3(-6.2, 0, 2.4)])


## Kızgın tunç: namlu ağları sıcaklıkla kor rengi alır (0: soğuk, kaplama kalkar)
var _kor: ShaderMaterial

func _kor_ver(isi: float) -> void:
	var pv := gun.find_child("Pivot", true, false) as Node3D
	if pv == null:
		return
	if _kor == null:
		# Isı ağızda toplanır, kuyruğa doğru söner (bütün namlu turuncu plastik gibi parlıyordu)
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled;\nuniform vec3 agiz;\nuniform float isi = 0.0;\nvarying vec3 w;\nvoid vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() { float k = 1.0 - smoothstep(0.4, 4.6, distance(w, agiz)); k *= 0.78 + 0.22 * sin(w.x * 7.0 + w.y * 9.0 + w.z * 4.0 + TIME * 2.4); ALBEDO = vec3(0.62, 0.1, 0.012) * k * isi * isi; }"
		_kor = ShaderMaterial.new()
		_kor.shader = sh
	_kor.set_shader_parameter("agiz", gun_crew.muzzle.global_position)
	_kor.set_shader_parameter("isi", isi)
	for m: MeshInstance3D in pv.find_children("*", "MeshInstance3D", true, false):
		if not m.has_meta("catlak"):
			m.material_overlay = _kor if isi > 0.02 else null


## Tunçtaki kıl payı çatlak görünür: namlunun iki omzunda zikzak iz; yeniyken içi kor gibi, sonra kararır
func _catlak_ciz(k: int, yeni := true) -> void:
	var pv := gun.find_child("Pivot", true, false) as Node3D
	if pv == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0a0806")
	mat.roughness = 1.0
	if yeni:
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.36, 0.08)
		mat.emission_energy_multiplier = 3.0
		create_tween().tween_property(mat, "emission_energy_multiplier", 0.0, 9.0).set_ease(Tween.EASE_IN)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20 + k
	for yan: float in [-1.0, 1.0]:
		var z := -2.9 + k * 1.5
		var a := deg_to_rad(38.0 + 10.0 * k)
		for i in 9:
			var a2 := a + rng.randf_range(0.05, 0.13) * (1.0 if i % 2 == 0 else -0.8)
			var z2 := z + rng.randf_range(0.14, 0.24)
			var p := Vector3(sin(a) * yan, cos(a), 0) * 1.07 + Vector3(0, 0, z)
			var q := Vector3(sin(a2) * yan, cos(a2), 0) * 1.07 + Vector3(0, 0, z2)
			var s := Props.box(pv, Vector3(0.05 * (1.0 - absf(i - 4.0) / 6.5), 0.03, p.distance_to(q) + 0.02), Vector3.ZERO, Color.BLACK)
			var dis := ((p + q) * Vector3(0.5, 0.5, 0)).normalized()
			s.transform = Transform3D(Basis.looking_at(q - p, dis), (p + q) * 0.5)
			s.material_override = mat
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.set_meta("catlak", true)
			a = a2
			z = z2


## Tunç çatlıyor: tok bir tık, çatlaktan fışkıran buhar
func _catlak_ani() -> void:
	_catlak_ciz(cracks)
	Audio.sfx("demir", 2.5, 1.24)
	Audio.sfx("kick_metal", -2.0, 0.6)
	Fx.trauma(0.32)
	for i in 3:
		Vfx.steam(self, gun.global_position + Vector3([-0.8, 0.8, 0.0][i], 2.4, -2.4 + 0.6 * i), false, 1.4)


## Namluyu zeytinyağıyla soğut: E basılı tutulur (Urban'ın topu sıcakken yeniden atılamazdı).
## sicak: ikinci atıştan sonra namlu kor gibi. Yağ kesilince ibre yeniden kırmızıya tırmanır; tam o sırada surdan bir gülle gelir.
func _cool_step(sicak := false) -> void:
	phase = "cool"
	_cool = 0.0
	var isi := 1.0
	var sure := COOL_SICAK if sicak else COOL_TIME
	player.frozen = false
	hud.set_objective(tr("UI_OBJ20O_COOL2" if sicak else "UI_OBJ20O_COOL"), gun.global_position + Vector3(0, 2.4, 0))
	Lore.scatter(self, "20o")
	if not sicak:      # tarif bir kez; ikincide işi ibre anlatır (aynı söz iki kez söyleniyordu)
		hud.say_chain([["SPK_URBAN", "D20O_U_COOL"]])      # söylenirken testi elde, iş başlar
	var ibre: Control = IsiIbresi.new()
	hud.add_child(ibre)
	ibre.place_bottom()
	var tik := 1.2
	var duman := 0.0
	var geldi := false
	# Yağ testisi elde (kap yoktu); döktükçe namlu cızırdar ("cızırtı bitti" deniyordu, ses yoktu)
	var jug := Node3D.new()
	player.camera.add_child(jug)
	jug.position = Vector3(0.05, -0.36, -0.62)
	Props.cyl(jug, 0.07, 0.16, Vector3.ZERO, Color("a8683a"), Vector3.ZERO, 8, 0.05)
	Props.cyl(jug, 0.025, 0.06, Vector3(0, 0.1, 0), Color("8a5430"), Vector3.ZERO, 6)
	Props.strip_outlines(jug)
	EsyaModel.degistir(jug, "esya_toprak_comlek", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0), "y": "merkez", "golge": false})      # G28: toprak testi modeli
	player.free_hold = jug.position + Vector3(-0.06, 0.0, 0.04)
	Carry.attach(player, jug, {"weight": 0.3})
	var t := 0.0
	var limit := 14.0                # sözün süresi içinde
	while isi > 0.0 and t < limit:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var near := player.global_position.distance_to(gun.global_position + Vector3(0, 0, -1.0)) < 5.0
		hud.set_prompt(tr("UI_PROMPT20O_COOL") if near else "")
		if (near and Input.is_action_pressed("interact")) or (GameState.autotest and not GameState.autotest_variant.begins_with("hot")):
			_cool += dt
			isi = maxf(0.0, isi - dt / sure)
			ibre.bas = true
			if fmod(_cool, 0.8) < dt:
				# Buhar namlunun üstünde, seyrek: kadrajın üst yarısını kaplıyordu
				Vfx.steam(self, gun.global_position + Vector3(randf_range(-0.6, 0.6), 1.9, randf_range(-3.0, -0.5)), false, 1.5)
				Audio.sfx_at("cizir", gun, -8.0)
				jug.rotation_degrees.x = -35.0           # testi eğilir, yağ dökülür
		else:
			jug.rotation_degrees.x = 0.0
			ibre.bas = false
			if sicak:
				isi = minf(1.0, isi + dt / ISI_GERI)
		ibre.isi = isi
		ibre.kalan = ceili(limit - t)
		_kor_ver(isi * (1.0 if sicak else 0.6))
		# Tunç soğuyana dek tıkırdar; ibre kırmızıdayken tıklar sıklaşır, namludan duman tüter
		tik -= dt * (0.5 + 2.5 * isi)
		if tik <= 0.0:
			tik = randf_range(0.8, 1.6)
			Audio.sfx_at("demir_kucuk", gun, -13.0 + 7.0 * isi + 1.5, randf_range(1.28, 1.52))
		duman -= dt
		if duman <= 0.0 and isi > 0.35:
			duman = 1.1
			Vfx.smoke_wisp(self, gun.global_position + Vector3(randf_range(-0.5, 0.5), 2.7, randf_range(-3.4, 0.0)), 1.8)
		if sicak and not geldi and t > 1.6 and karsi:
			geldi = true
			karsi.ates()
	ibre.queue_free()
	_kor_ver(isi * 0.5)
	if isi > 0.0:
		create_tween().tween_method(_kor_ver, isi * 0.5, 0.0, 12.0)
	hud.set_prompt("")
	hud.set_objective("")
	player.free_hold = Vector3.INF
	jug.queue_free()
	player.frozen = true
	if isi > 0.0:
		_catlak_ani()
		if not GameState.autotest:      # çatlak oyuncunun gözünün önünde açılır (yalnız sözle haber veriliyordu)
			var pv0 := gun.find_child("Pivot", true, false) as Node3D
			var yan0 := 1.0 if pv0 != null and pv0.to_local(player.global_position).x >= 0.0 else -1.0
			await Stage.oyuncu_don(player, pv0.global_transform * Vector3(0.75 * yan0, 0.75, -2.3 + cracks * 1.5) if pv0 else gun.global_position, 0.3)
			await get_tree().create_timer(1.1, false).timeout
		player.face(urban.global_position + Vector3(0, 1.5, 0))      # tuncu dinleyen ustaya dönük
		if _eski_serit() and not _tape_held:
			# 6a/10B'de sarılan şerit hâlâ namlunun belinde: kıl payı çatlağı o tutar
			_tape_held = true
			await _urban_tap(0.15)           # "(Namlunun belindeki gri şeride vurur.)": şerit _tape_band(0.15)
			await hud.say("SPK_URBAN", "D20O_U_TAPED")
			_urban_don()
			return
		var use_tape := false
		# Çatlak haberi seçimden önce (kimse çatlaktan söz etmeden "Çatlağı koli bandıyla sar" çıkıyordu)
		_sogumadi += 1
		await hud.say("SPK_URBAN", "D20O_U_CRACK")
		if GameState.has_item("tape"):
			var c := await hud.choose(["UI_C20O_TAPE", "UI_C20O_NOTAPE"], 0.0, 0)
			use_tape = c == 0
		if use_tape:
			GameState.spend("tape", "cannon_20o")
			_taped_now += 1
			# Tolga namlunun yanına yürür, bandı sarar (bant 5 m öteden kendiliğinden belirip namluya sarılıyordu)
			var pv := gun.find_child("Pivot", true, false) as Node3D
			if pv:
				var band_at := pv.global_transform * Vector3(0, 0, -2.6 + _taped_now * 0.9)
				await Stage.walk_player(player, band_at, 1.6, band_at, 3.0)
			player.show_prop("tape", 2.2)
			player.hand_gesture("reach")
			Audio.sfx("bant", 2.0, 0.93)
			await get_tree().create_timer(0.6, false).timeout
			_tape_band(-2.6 + _taped_now * 0.9)
			await hud.say("SPK_TOLGA", "D20O_T_TAPE")
			await _urban_tap(-2.6 + _taped_now * 0.9)      # "(Vurur, dinler.)"
			# Urban namlunun öbür yanında, kuyruk tarafında: Tolga namlu boyunca kuyruğun ardına çekilir, ustayı görür
			# (bant sarılan yerden konuşunca usta namlunun ardında kalıyordu)
			if pv:
				var ax := pv.global_basis.z
				ax.y = 0.0
				ax = ax.normalized()
				var rel := urban.global_position - pv.global_position
				var along := rel.dot(ax)
				var lat := ax.cross(Vector3.UP)
				var ls := signf((player.global_position - pv.global_position).dot(lat))
				var back := pv.global_position + ax * (along + signf(along) * 1.2) + lat * (ls if ls != 0.0 else 1.0) * 0.9
				back.y = player.global_position.y
				await Stage.walk_player(player, back, 0.0, urban.global_position + Vector3(0, 1.5, 0), 3.0)
			# Şeridi bu bölümde ya da patlayan topta (10B.3) zaten gördüyse "yapışkan bir şerit mi bu?" demez
			var ilk: bool = _taped_now == 1 and not _tape_held and not GameState.flags.get("cannon_taped", false)
			if ilk or not _yine_dedi:
				_yine_dedi = not ilk
				await hud.say("SPK_URBAN", "D20O_U_TAPE_NEW" if ilk else "D20O_U_TAPE_AGAIN")
			else:
				urban.emote("nod")            # aynı söz iki kez söylenmez
				await get_tree().create_timer(0.9, false).timeout
			_urban_don()
			return
		cracks += 1
		preload("res://scripts/ui/tutanak.gd").yaz("namlu", 0.8)
		await hud.say("SPK_URBAN", "D20O_U_LESS")
	elif sicak:
		urban.emote("nod")      # "Cızırtı bitti" ilkinde söylendi; ikincide usta başıyla onaylar, iş hemen sürer
	else:
		await Stage.walk_player(player, urban.global_position, 2.2, urban.global_position + Vector3(0, 1.5, 0), 3.0)
		await hud.say("SPK_URBAN", "D20O_U_COOLED")


func _dusk() -> void:
	# Karartma sürerken bir anda: kart kalkınca gök zaten akşam (2 sn'lik geçiş replikler boyunca gündüz kalıyordu)
	if walls.env == null:
		return
	var e: Environment = walls.env.environment
	if e.sky and e.sky.sky_material is ProceduralSkyMaterial:
		var sm := e.sky.sky_material as ProceduralSkyMaterial
		sm.sky_top_color = Color("33406e")
		sm.sky_horizon_color = Color("e0804a")
		sm.ground_horizon_color = Color("8a5a48")
	e.ambient_light_color = Color("c8a090")
	e.ambient_light_energy = 0.55
	e.fog_light_color = Color("c88a6a")
	e.fog_density = minf(e.fog_density, 0.003)      # 130 m'deki sur turuncu pusta tek renge dönüyordu
	SavasAlani.pus_renk(get_tree(), Color(0.86, 0.62, 0.5, 0.9))
	if walls.moon:
		walls.moon.light_color = Color("ff9a5a")
		walls.moon.light_energy = 0.75
		walls.moon.rotation_degrees = Vector3(-9, 15, 0)      # güneş batıda, ordunun ardında batar (güneydoğudan vuruyordu)


var _gedik_duman: Array = []
const AKSAM := Vector2(3.0, 36.0)      # akşam ve gecenin ileri açıklığı: x, ova kıyısından uzaklık


## Gece gediğin eni gündüzün isabetine bağlı (m): üç isabet boydan boya, iki isabet dar; gerisi ötedeki topların açtığı yarık
func _gedik_eni() -> float:
	return [4.8, 4.8, 6.4, 8.0][clampi(hits, 0, 3)]


## Akşam ustanın durduğu açıklık (yikim)
func _aksam_usta() -> Vector3:
	return Vector3(AKSAM.x + 3.4, sur.ova_y(), sur.ova_z0() + AKSAM.y + 11.5)


func _evening() -> void:
	phase = "evening"
	await hud.fade_to(1.0, 0.8)
	_dusk()
	await hud.card([[tr("UI_CH20O_EVENING"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	if yikim:
		# Toz dindi: usta ile Tolga bataryadan ileri, açıklığa çıkmış; gedik kadrajın ortasında (sepetlerin dibinden görünmüyordu)
		if hits >= 2:
			yikim.gece(_gedik_eni())
			SavasAlani.rampa(walls)
			_onaran.visible = true
			_onaran.process_mode = Node.PROCESS_MODE_INHERIT
		if _kisa():
			player.global_position = Vector3(AKSAM.x, sur.ova_y() + 0.05, sur.ova_z0() + AKSAM.y)
			urban.global_position = Vector3(AKSAM.x + 3.4, sur.ova_y(), sur.ova_z0() + AKSAM.y + 11.5)
		else:      # bataryanın önünde, siper sepetlerinin dışında açılır; açıklığa ustanın ardından kendi yürür (55 m ileri konuyordu)
			player.global_position = Vector3(gun.position.x + 3.0, sur.ova_y() + 0.05, gun.position.z - 8.6)
			urban.global_position = Vector3(gun.position.x + 5.4, sur.ova_y(), gun.position.z - 11.0)
	else:
		walls.gun_screen(true, 0.02)      # siperlik kalkık: fotoğraf kapalı kalaslara bakarak çekiliyordu
		# Fotoğraf siperliğin açık ağzından: topun arkasından çekilince karede gedik değil namlu ve siperlik çıkıyordu
		player.global_position = gun.position + Vector3(-2.5, 0.05, -5.2)
		urban.global_position = gun.position + Vector3(-5.6, 0, -3.9)
	player.face(sur.gedik() + Vector3(0, 4.0, 0))
	Stage.face(urban, sur.gedik())
	# Son atışın tozu ve dumanı gediğin ardında asılı: 130 m'den gedik arkadaki iç surla aynı renkte, seçilmiyordu
	for dx: float in ([-3.4, -1.0, 1.4] if yikim == null or hits >= 2 else []):
		var gz := sur.gedik().z - 3.5
		var dm := Vfx.smolder(walls, Vector3(dx, sur.dis_zemin_y(dx, gz) + 1.0, gz), 2.0, false, true)
		for c in dm.get_children():
			if c is CPUParticles3D:
				# Koyu ve ince: güneş vuran surun önünde gediğin biçimi okunur, arkası seçilir (kızıl düz bir levha gibi kapatıyordu)
				(c as CPUParticles3D).color = Color(0.36, 0.33, 0.33, 0.42)
				(c as CPUParticles3D).amount = maxi(4, (c as CPUParticles3D).amount / 2)
		_gedik_duman.append(dm)
	await hud.fade_to(0.0, 0.8)
	var target := Node3D.new()
	walls.add_child(target)
	target.position = sur.gedik() + Vector3(0, 3.0, 0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ20O_PHOTO" if hits >= 2 else "UI_OBJ20O_PHOTO_HOLD"), target.global_position)
	cam = TespitCam.new(player, hud, target, "siege20o")
	hud.add_child(cam)
	cam.max_dist = 140.0
	if yikim and not _kisa():      # sepetlerin dibinden gedik seçilmiyor: açıklığa gelince çekilir (vizör o zamana dek "uzak")
		cam.max_dist = _aksam_usta().distance_to(target.global_position) + 3.0
		Yoldas.onden(urban, player, [_aksam_usta()], {"geri": 22.0, "hiz": 2.7})
	cam.cone_deg = 8.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if _kisa() else INF):      # kare çekilene dek beklenir
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	var opened := hits >= 2
	if _kisa() or yikim == null:
		player.frozen = true
		await Stage.walk_player(player, urban.global_position, 2.2, urban.global_position + Vector3(0, 1.5, 0), 4.0)    # son söz yanında
		await hud.say("SPK_URBAN", "D20O_U_END_OPEN" if opened else "D20O_U_END_HOLD")
		player.frozen = false
		await hud.say_chain([["SPK_TOLGA", "D20O_T_END"], ["SPK_NIHAT", "D20O_N_END"]])
		player.frozen = true
	else:
		# Ustanın yanına oyuncu yürür, sözler yürürken akar (fotoğraftan sonra 30 sn yalnız dinleniyordu). Nihat'ın sözü gece
		# sipere yürürken gelir
		hud.set_objective(tr("UI_OBJ20O_DON"), urban, 1.9)
		urban.look_target = player
		_dip.bak = urban
		hud.soz_akisi([["SPK_URBAN", "D20O_U_END_OPEN" if opened else "D20O_U_END_HOLD"], ["SPK_TOLGA", "D20O_T_END"]])
		while player.global_position.distance_to(urban.global_position) > 3.2 or _dip.aliniyor:
			await get_tree().process_frame
		hud.set_objective("")
		await hud.soz_bitsin()
		await _dip.bitsin()
		player.frozen = true
	_outcome = "20O.1" if opened else "20O.2"
	# 32o'da Topçubaşı Ali büyük topu anar: iki çatlaksa o gün susar, şeritliyse şeridiyle konuşur
	GameState.flags["gun_cracks"] = cracks
	GameState.flags["gun_tape_20o"] = _tape_held or _taped_now > 0
	var ek := "C" if opened and _sogumadi > 0 else ""      # soğutulmadıysa not "her atışta yağla soğutuldu" demez
	Siege.record(20, _photo, "SIEGE_NOTE_20O_%s%s" % [_outcome.split(".")[1], ek])


var gun_shots := 0
var gun_hits := 0
var gunner_shots := 0
var gunner_dodged := 0
var _duel_won := true


## Gece yarısı: Urban bir tüfek uzatır (kendi dökümü değil). Önce hendeğin ötesinden surdaki savunuculara
## (mazgalda görünüp saklanırlar), sonra azaplarla gediğin molozuna: Cenevizliler ve savunucular, surda bir
## tüfekçi. Ölüm yok; kaybedilirse Tolga geri çekilir (sonuç topun açtığı gediğe bağlıdır, hücuma değil).
func _assault() -> void:
	phase = "assault"
	await hud.fade_to(1.0, 0.6)
	# 20O.2'de gedik kapanmıştır: hücum surun dibine, "yarın yine" diyen Urban'ın yeni denemesi
	Audio.ambience("amb_battle_o")     # gece hücumu: mehter, nara, ok (gündüz ordugâhı uğultusu kalıyordu)
	await hud.card([[tr("UI_CH20O_NIGHT_HOLD" if _outcome == "20O.2" else "UI_CH20O_NIGHT"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	_make_night()
	for n: Node in _gedik_duman:
		n.queue_free()
	_gedik_duman.clear()
	if yikim:
		if hits < 2:
			yikim.gece(_gedik_eni())
			SavasAlani.rampa(walls)
		_sirt_isigi()
	# Hücum başlayınca gediği onaranlar içeri kaçmıştır (hamallar dövüşün ortasında yük taşıyordu)
	if is_instance_valid(_onaran):
		_onaran.queue_free()
	var y := sur.dis_yol_y()
	# Yakın ova (hendeğin dış kıyısı) bu bölümde boş: hücumun toplandığı yere çiğnenmiş toprak (yeni sette ova zemini var)
	if get_node_or_null("AssaultGround") == null and sur.eski_mi:
		var g := Props.solid(self, Vector3(44.0, 0.4, 18.0), Vector3(0, -0.2, 45.2), Color("6a5a40"))
		g.name = "AssaultGround"
		Props.set_pattern(g, Color("6a5a40"), "dirt")
	# hendeğin uzak yakasının 5 m ötesi (eski z 41 ↔ yeni ova_z0 + 5)
	var oz := sur.ova_z0() - 36.0
	var yuru := yikim != null and not _kisa()
	if not yuru:
		player.global_position = Vector3(2.0, sur.ova_y() + 0.05, 41.0 + oz)
	elif player.global_position.z < sur.ova_z0() + 24.0:      # yoksa akşam durduğu yerde kalır, sipere kendi yürür (21 m ileri konuyordu)
		player.global_position = Vector3(AKSAM.x, sur.ova_y() + 0.05, sur.ova_z0() + 24.0)
	player.face(Vector3(0, y + 1.2, 15.3))
	sur_er.bosalt(-12.5, 12.5)       # atış hedefleri bu mazgallara dizilir
	urban.global_position = Vector3(4.2, sur.ova_y(), (42.5 if not yuru else 39.4) + oz)
	_dip.bak = urban
	urban.look_target = player
	var peek: Array = []
	var xs := [-10.0, -7.5, 7.5, 10.0]
	for i in 4:
		peek.append({"coat": [Color("7a2a24"), Color("8a8e96"), Color("5a6a7a"), Color("6a5a3a")][i], "hat": "helm",
			"pos": Vector3(sur.dis_yol_x(xs[i]), y, 15.25 if sur.eski_mi else sur.dis_yol_on_z() - 0.5), "face": Vector3(xs[i], y, 40.0 + oz), "phase": i * 0.9})
	var atis := {"peek": peek, "limit": 28.0, "targets": sur_er.hedefler(), "yakin": 0.5,
		"crowd_box": AABB(Vector3(0.0 - 32.0, sur.dis_yol_y() - 1.5, (LandWalls.INNER_Z0 if sur.eski_mi else sur.ic_sur_z1() - float(sur.d["T"])) - 3.0), Vector3(64.0, 11.5, 25.0)),
		"mesale": true, "karsi_hasar": 2.2,
		"objective": tr("UI_OBJ20O_GUN") % 4, "look": Vector3(0, y + 1.2, 15.3),
		"son_soz": func(isabet: int) -> void: await hud.say_chain([["SPK_TOLGA", "D20_T_GUN_GOOD" if isabet >= 2 else "D26O_T_GUN_BAD"]])}      # "bu alet" derken tüfek elde
	if not sur.eski_mi:
		_akin_kur()
	if yikim:      # iki mazgalın arasında, dişin ardında ateş kazanı: başını çıkaranı yandan aydınlatır, koyu gökte seçilir (hedefin
		for x: float in [-8.75, 8.75]:      # tam ardındayken adam alevin içinde kayboluyordu)
			var ka := Vfx.fire(self, Vector3(x, y + 0.1, sur.dis_sur_z0() + 0.9), 0.85)
			var isik := ka.get_meta("light") as OmniLight3D
			isik.omni_range = 7.0
			isik.light_energy *= 1.6
	atis["hazir"] = await GunRange.hazirla(self, player, atis)      # surdakiler kararmış ekranda kurulur (gözün önünde bir an kaybolup kukla görünüyorlardı)
	await hud.fade_to(0.0, 0.6)
	Audio.intensity(2, "walls_night")
	if is_instance_valid(urban) and not yuru:
		player.face(urban.global_position + Vector3(0, 1.5, 0))     # "Al şunu" diyen usta kadrajda
	var tufek := Handover.tufek_goster(urban)      # "Al şunu" derken tüfek ustanın elinde
	if yuru:
		# Sipere azaplarla oyuncu yürür; Nihat'ın sözü yolda, ustanınki tüfeği uzatırken ve ilk atışa hazırlanırken akar
		player.frozen = false
		hud.set_objective(tr("UI_OBJ20O_GECE"), urban, 1.9)
		_akin_ileri()
		hud.soz_akisi([["SPK_NIHAT", "D20O_N_END"]])
		while player.global_position.distance_to(urban.global_position) > 3.4 or _dip.aliniyor:
			await get_tree().process_frame
		hud.set_objective("")
		await hud.soz_bitsin()
		await _dip.bitsin()
		hud.soz_akisi([["SPK_URBAN", "D20O_U_GUN"]], {"is": true})
		player.frozen = true
		await get_tree().create_timer(1.0, false).timeout
	else:
		await hud.say("SPK_URBAN", "D20O_U_GUN")
	await Handover.hand_rifle(self, player, urban, tufek)
	if yuru:
		_urban_cekil()
	sur_er.basla()
	var res: Dictionary = await GunRange.run(self, hud, player, atis)
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	if yikim:
		_trespass.enabled = false      # hücum başladı: gediğin tepesi ve ardı bu gece dövüş yeri (tüfekten önce oraya geçilmez)
	_mazgal_sonucu()
	# Gedik: moloz dilinin üstünde, azaplarla birlikte (görünen moloz kutularının içine düşmeden). Tolga oraya dolgudan kendisi
	# koşar (karartıp molozun dibine ışınlanıyordu); eski sette dolgu yok, orada karartma kalır
	# "Azaplar, ileri!": bölük emirle birlikte kalkar (emirden önce koşuyordu)
	var soz: Array = [["SPK_URBAN", "D20O_U_CHARGE" if _outcome == "20O.1" else "D20O_U_CHARGE_HOLD", _akin_kos]]
	if sur.eski_mi or _kisa():
		await hud.say_chain(soz)
		await hud.fade_to(1.0, 0.4)
	else:
		player.frozen = false
		hud.say_chain(soz)
	# gediğin önü: eski moloz dili (sur dibinin 3,6 m önü) ↔ yeni moloz yamacının teras ucu (azaplar dolgudan gelir)
	# Dövüş molozun tepesindeki düzlükte, duvarın iki yarısının arasında (yamaçta hep aşağıdan yukarı, duvarın dibinde geçiyordu)
	var at := _clear_spot(LandWalls.BREACH + Vector3(0, 0, 4.6) if sur.eski_mi else Vector3(0, 0, sur.dis_sur_z0() + 1.5))
	if hud.is_faded():
		player.global_position = at + Vector3(0, 0.05, 0)
		player.face(sur.gedik() + Vector3(0, 2.0, 0))
	sur_er.bosalt(-12.5, 12.5, false, not hud.is_faded())
	# "Azaplar gediğe yükleniyor": dolgudan terasa koşan bölük (dövüşe karışmaz: dalganın dengesi aynı)
	var dost_yer := Vector3.INF
	if not sur.eski_mi:
		dost_yer = Vector3(1.5, 0, sur.hendek_z0() + 2.5)
		dost_yer.y = sur.dis_zemin_y(dost_yer.x, dost_yer.z)
	if hud.is_faded():
		await hud.fade_to(0.0, 0.4)
	else:
		await _gedige_kos(at)
	var crest := sur.moloz_sirti() if sur.eski_mi else sur.on_rubble(Vector3(0, 0, sur.dis_sur_z0() - 1.6))
	var spots := [crest + Vector3(-1.2, 0, 0), crest + Vector3(1.2, 0, 0)]
	var specs := []
	var extra := 1 if gun_hits < 2 else 0          # mazgaldakiler susturulmadıysa gediğin ilk dalgası daha kalabalık
	for k in 2 + (extra if yikim else 0):
		specs.append({"pos": spots[k % 2], "blade": "spathion", "shield": k < 2, "name": "SPK_GENOESE",
			"look": {"coat": Color("8a8e96"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": k == 0}})
	var more := []
	for k in 3 + (0 if yikim else extra):
		more.append({"pos": spots[k % 2], "blade": "spathion", "shield": k % 2 == 0, "name": "SPK_DEFENDER",
			"look": {"coat": [Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a")][k % 3], "pants": Color("3a2a22"), "hat": "helm",
			"mustache": true, "beard": k % 2 == 1}})
	player.frozen = false
	_dip.yer = at
	# Tüfekçi iç surun yolunda: gediğin tepesini oradan görür (dış sur yolundan gediğe duvarın kendisi örtüyordu)
	var gn := Gunner.spawn(self, Vector3(8.4, y, 15.4) if sur.eski_mi else Vector3(-5.5, sur.ic_yol_y(), sur.ic_yol_z()), player, hud, 6.0, Color("7a2a24"), "helm")
	# Birinci dalgada da iki azap dövüşür (sahibinin kararı); ikisi de dolgudan koşarak gelir (arkada boş yer bulunamayınca
	# hiç gelmiyorlardı: kayıtlarda allies=0+0)
	var w1 := {"specs": specs, "max_active": 2, "skill": 0.4, "allies": 2, "limit": 60.0}
	var w2 := {"specs": more, "max_active": 2, "skill": 0.45, "allies": 2, "limit": 60.0,
		"intro": func():
			# Dövüşün ortasında haykırış (Tolga kılıç sallarken Urban'a dönmez)
			hud.bark("SPK_URBAN", "D20O_U_MORE", 3.5)
			await get_tree().create_timer(1.5, false).timeout}
	if dost_yer != Vector3.INF:
		w1["ally_from"] = dost_yer
		w2["ally_from"] = dost_yer
	if not sur.eski_mi:
		_savunan_yolu(w1, w2, hits >= 2)
	var r: Dictionary = await WaveRunner.run(self, hud, player, [w1, w2], "kilij")
	await gn.settle_test()
	gunner_shots = gn.shots
	gunner_dodged = gn.dodged
	gn.stop()
	_duel_won = r["won"]
	sur_er.sus()
	if _duel_won:
		Audio.sfx("horn", -6.0)      # Tolga "Geri çekilme borusu mu o?" diyor: boru çalar
		GameState.bump_stat("osm_breach", 1, true)
	if yikim:
		await _geri_don()
		return
	# Boru çaldı: bölük ve sağ kalan dostlar dolgudan ovaya çekilir, Tolga başını onlara çevirir (söz "püskürtüldü" derken kimse
	# kıpırdamıyordu)
	_geri_cekil()
	await _ovaya_bak()
	player.frozen = false
	await hud.say_chain([["SPK_TOLGA", "D20O_T_DUEL" if _duel_won else "D20O_T_LOST"], ["SPK_NIHAT", "D20O_N_NIGHT"]])
	player.frozen = true


## Hücum bölüğü: tüfek atışı boyunca Tolga'nın ardında kalkan altında çömelir, boru çalınca yanından geçip dolguya koşar,
## gediğin dibinde yine kalkan altında bekler (atış bitince 18 m ötede yoktan beliriyor, yarısı surdan geri kaçıyordu)
var _akin: Node3D = null
var _onaran: WallFight = null

func _akin_kur() -> void:
	# Akının asıl kalabalığı: emirle birlikte ovadan kalkar, marşın vuruşlarında dalga dalga dolgudan geçip gediğin eteğine ve sur dibine
	# yüklenir (yüz kişilik hücum altı kişiydi). Dövüşe karışmaz: rakip ve dost sayısı aynı
	if not Stage.fast():
		var k := Assault.new()
		k.sur = sur
		k.icten = true
		k.ilk_dalga = true
		k.intensity = 0.32
		k.keep = Rect2(-7.0, sur.hendek_z1(), 14.0, 10.0)
		k.saf = [[Vector2(-14.5, 13.0), 5], [Vector2(20.0, 13.0), 5]]      # Tolga'nın sipere indiği yolun iki yanında; emirde iki yanından geçerler (arkası bomboştu)
		add_child(k)
		k.build_akin()
		hucum = HucumAni.kur(self, {"ordu": k, "oyuncu": player, "zemin": sur.dis_zemin_y, "muzik": "walls_night", "dalga": [3, 4], "nefes": 3.0})
		hucum.bekle()
	_akin = BattleExtras.new()
	_akin.side = "osm"
	_akin.set_meta("no_rally", true)
	add_child(_akin)
	_akin.hit_every = 0.0
	_akin.populate(Vector3(0, 0, sur.hendek_z1() + AKIN_GERI), Vector3(0, 0, sur.hendek_z0() - 0.6), 5.0, 6, 0, 0, 2077)
	for i in _akin._runners.size():
		var r: Dictionary = _akin._runners[i]
		var boy := _akin_boy(i)
		r["b"] = Vector3(AKIN_YER[i].x, (r["b"] as Vector3).y, sur.hendek_z0() - AKIN_YER[i].y)
		r["dir"] = 1.0
		r["t"] = 0.005 + 0.03 * i
		if i < 3:      # üçü dolgunun başında, Tolga'nın iki yanında: gece boş ovada iki kişi değil, hücum bölüğü bekliyor
			var a: Vector3 = r["a"]
			r["a"] = Vector3([-5.4, 6.6, -7.6][i], a.y, a.z)
			r["t"] = (AKIN_GERI - [1.5, 2.2, 3.6][i]) / boy
		else:      # üçü geride: oyuncuyla birlikte sipere yürür
			var g: Vector3 = r["a"]
			r["a"] = Vector3([-3.8, 11.0, -5.6][i - 3], g.y, g.z)      # şerit dolguya doğru daralır: 5,8'den çıkanın mızrağı Tolga'nın nişanını kesiyordu
		(r["p"] as Node3D).global_position = _akin._ground((r["a"] as Vector3).lerp(r["b"], r["t"]))
		_akin_cok(r)


const HucumAni := preload("res://scripts/level/hucum_ani.gd")
var hucum: Node3D
const AKIN_GERI := 26.0          # bölük şeridinin ova ucu: hendek kıyısından bu kadar geride
## Altı azabın gediğin dibinde kalkan altında beklediği yer (x, hendekten içeri m): molozun iki yanı. Dolgunun çıkışına yan yana dizilince
## arkadan gelen bütün akın orada tıkanıyordu
const AKIN_YER := [Vector2(-3.7, 5.0), Vector2(3.7, 5.0), Vector2(-5.2, 5.6), Vector2(-3.6, 6.9), Vector2(5.2, 5.8), Vector2(-5.0, 7.2)]

func _akin_boy(i: int) -> float:
	return AKIN_GERI + sur.hendek_z1() - sur.hendek_z0() + AKIN_YER[i].y


## Gece sipere yürüyüş: gerideki üç azap oyuncunun yanından öne geçer, siperin başında çöker
func _akin_ileri() -> void:
	if not is_instance_valid(_akin):
		return
	var l: Array = _akin._runners.slice(3)
	while is_inside_tree() and phase == "assault" and player.global_position.z > sur.hendek_z1() + AKIN_GERI + 3.5:      # yanlarına gelince kalkarlar
		await get_tree().process_frame
	if not is_instance_valid(_akin):
		return
	for i in l.size():
		l[i]["siper"] = 0.3 + 0.5 * i
	while is_inside_tree() and is_instance_valid(_akin) and phase == "assault":
		var kalan := 0
		for i in l.size():
			var r: Dictionary = l[i]
			if not is_instance_valid(r["p"]) or float(r.get("siper", 0.0)) > 1e6:
				continue
			kalan += 1
			if float(r["t"]) > (AKIN_GERI - 5.0 - 1.4 * i) / _akin_boy(3 + i):
				_akin_cok(r)
		if kalan == 0:
			return
		await get_tree().process_frame


func _akin_cok(r: Dictionary) -> void:
	var p: Person = r["p"]
	r["siper"] = 1e9
	p.face_toward(Vector3(p.global_position.x, p.global_position.y, sur.dis_sur_z1()))      # sura dönük bekler (yüzü ovaya bakıyordu)
	p.set_activity("crouch")
	BattleExtras.kalkan_kaldir(p)


func _akin_kos() -> void:
	if hucum:
		hucum.basla()
		if hucum.evre == HucumAni.NEFES:
			await hucum.koptu      # altı azap da ovadaki kalabalıkla aynı vuruşta kalkar
	else:
		await HucumAni.vurus_bekle(self, 2.5)
	if not is_instance_valid(_akin):
		return
	var l: Array = _akin._runners
	for i in l.size():
		l[i]["siper"] = 0.1 + 0.25 * i
	Audio.sfx("war_cry", -4.0)
	while is_inside_tree() and is_instance_valid(_akin) and not _akin_geri:
		var kalan := 0
		for r: Dictionary in l:
			if not is_instance_valid(r["p"]) or float(r.get("siper", 0.0)) > 1e6:
				continue
			kalan += 1
			if float(r["t"]) > 0.98 or float(r["dir"]) < 0.0:      # gediğin dibine vardı: kalkan altına çöker
				r["dir"] = 1.0
				_akin_cok(r)
		if kalan == 0:
			return
		await get_tree().process_frame


var _akin_geri := false

func _geri_cekil() -> void:
	_akin_geri = true
	if hucum:
		hucum.sondur()
	if sur.eski_mi:
		return
	if is_instance_valid(_akin):
		var n := 0
		for r: Dictionary in _akin._runners:
			if is_instance_valid(r["p"]):
				r["dir"] = -1.0
				r["siper"] = 0.2 + 0.35 * n
				n += 1
	var k := 0
	for d in find_children("*", "", true, false):
		if d is Duelist and (d as Duelist).team == 0 and (d as Duelist).alive():
			var x := -1.4 + 1.4 * (k % 3)
			var yol: Array[Vector3] = []
			for q: Vector3 in [Vector3(x, 0, sur.hendek_z0() + 1.5), Vector3(x, 0, sur.hendek_z1() + 1.0), Vector3(x * 3.0, 0, sur.hendek_z1() + 16.0)]:
				yol.append(Vector3(q.x, sur.dis_zemin_y(q.x, q.z), q.z))
			(d as Duelist).target = null
			(d as Duelist).path = yol
			(d as Duelist).run_speed = 3.6
			k += 1
	# Ovaya varan durur (şeridin ucundan geri dönüp yeniden saldırmasın)
	while is_inside_tree() and is_instance_valid(_akin):
		for r: Dictionary in _akin._runners:
			if is_instance_valid(r["p"]) and float(r.get("siper", 0.0)) < 1e6 and (float(r["t"]) < 0.04 or float(r["dir"]) > 0.0):
				_akin_cok(r)
		await get_tree().process_frame


## Boru sesinin geldiği yana, çekilenlere döner
func _ovaya_bak() -> void:
	await Stage.oyuncu_don(player, Vector3(0.0, sur.ova_y() + 1.0, sur.hendek_z1()), 1.1)


var _tepe_yer := Vector3.INF     # hücumda koşulacak yer (hedef işareti)

## Tolga azaplarla dolgudan gediğe koşar. Açıkta oyalanana surdakiler daha çok nişan alır, on saniyede bir çevresine yaylım iner.
## Hendeğe düşen (dipten çıkış yok) kısa kararmayla dolgunun başına alınır.
func _gedige_kos(at: Vector3) -> void:
	phase = "rush"
	_tepe_yer = at
	if GameState.autotest:
		print("YURU20O hedef=%s" % at.snapped(Vector3.ONE * 0.1))
	_dip.bak = sur.gedik() + Vector3(0, 1.6, 0)
	hud.set_objective(tr("UI_OBJ20O_RUSH"), at + Vector3(0, 1.6, 0))
	var en := INF
	var bos := 0.0
	var yagdi := false
	while true:
		var p := player.global_position
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d < (4.0 if sur.eski_mi else 2.0) and absf(p.y - at.y) < 2.0:
			break
		if d < en - 2.0:
			en = d
			bos = 0.0
			sur_er.pay_ver(_ok_payi)
			if _ok_payi > 0.3 and not yagdi and p.z < sur.hendek_z1() - 2.0:      # mazgallar susmadıysa dolguda bir yaylım
				yagdi = true
				sur_er.yaylim(p + Vector3(0, 0, -4.0), 8, 3.5, 1.4)
		elif not get_tree().paused and not Trespass.SurNobeti.mesgul(self):      # savunanların içinde dövüşen oyalanmıyor
			bos += get_process_delta_time()
			if bos > 10.0:
				bos = 0.0
				sur_er.pay_ver(0.5)
				sur_er.yaylim(p, 8, 4.0, 1.4)
		await get_tree().process_frame
	sur_er.pay_ver(0.12)
	hud.set_objective("")
	phase = "assault"


var _ok_payi := 0.12             # hücumda surdakilerin oyuncuya attığı ok oranı: tüfekle düşürdüklerine bağlı

## Tüfeğin sonucu dünyaya işler ve söylenir: düşen savunucu kadar az ok gelir (kimse düşmediyse yaylım, kalabalık ilk dalga)
func _mazgal_sonucu() -> void:
	if yikim == null:
		return
	_ok_payi = [0.45, 0.3, 0.16, 0.08, 0.04][clampi(gun_hits, 0, 4)]
	var yazi := tr("UI_20O_MAZGAL_DOLU") if gun_hits == 0 else tr("UI_20O_MAZGAL_SUS" if gun_hits >= 3 else "UI_20O_MAZGAL_AZ") % gun_hits
	hud._toast(yazi, Color("ff9a6a") if gun_hits == 0 else Color("9fe0a0"), 5.0)


## Gediğin tepesi: iki yanda meşale, kenarda yanan kalaslar; rakip ve zemin seçilsin
func _sirt_isigi() -> void:
	var z0 := sur.dis_sur_z0()
	var hw := _gedik_eni() * 0.5
	for yan: float in [-1.0, 1.0]:
		var p := sur.on_rubble(Vector3(yan * (hw + 0.9), 0, z0 - 1.1))
		Night.torch(self, p, 2.3)
	var f := Vfx.fire(self, sur.on_rubble(Vector3(-hw + 0.5, 0, z0 + 0.4)) + Vector3(0, 0.1, 0), 0.8)
	var l := f.get_meta("light") as OmniLight3D
	l.omni_range = 14.0
	l.omni_attenuation = 1.2
	l.position = Vector3(1.2, 1.9, 0.2)


var _yarali: Person
var _sirtta: Node                 # Omuz: yaralı oyuncunun omzuna yaslanmış yürüyor
var tasidi := false

## Boru çaldı: geri çekilişi oyuncu oynar (zaferden sonra 16 sn boş ovaya bakıyordu). Molozdan inip dolgudan ovaya, ok altında,
## bölükle yan yana koşar; yolda düşen azabı isterse sırtlar. Sözler koşarken akar.
func _geri_don() -> void:
	phase = "geri"
	_dip.yer = _dolgu_basi
	_dip.bak = urban
	urban.set_activity("")      # usta siperden doğrulur, dönenleri bekler
	urban.look_target = player
	_geri_cekil()
	var ev := Vector3(2.0, sur.ova_y(), sur.hendek_z1() + 11.0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ20O_GERI"), ev + Vector3(0, 1.6, 0))
	hud.soz_akisi([["SPK_TOLGA", "D20O_T_DUEL" if _duel_won else "D20O_T_LOST"], ["SPK_NIHAT", "D20O_N_NIGHT"]])
	if _kisa():
		player.global_position = ev + Vector3(0, 0.05, 0)
	else:
		_yarali_dus()
		sur_er.basla()
		sur_er.pay_ver(maxf(_ok_payi, 0.12))
	var ok_t := 1.6
	while true:
		var p := player.global_position
		if p.z > ev.z - 2.5 and absf(p.y - ev.y) < 1.5:
			break
		if not get_tree().paused and not player.is_down and not Trespass.SurNobeti.mesgul(self):
			ok_t -= get_process_delta_time()
			if ok_t <= 0.0:      # yaylım koşanın önüne ve ardına iner
				ok_t = randf_range(3.2, 4.6)
				sur_er.yaylim(p + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-3.0, 5.0)), 6 if gun_hits >= 2 else 9, 3.6, 1.6)
		if player.is_down and _sirtta != null:      # yere düşen, sırtındakini de düşürür; kalkınca yeniden alabilir
			_yarali_indir()
			tasidi = false
			hud.set_objective(tr("UI_OBJ20O_GERI"), ev + Vector3(0, 1.6, 0))
		_yarali_bak()
		await get_tree().process_frame
	sur_er.sus()
	hud.set_prompt("")
	hud.set_objective("")
	if _sirtta != null:
		_yarali_indir()
		await _yarali_sarilir()
		# Taşıdığı dosyaya da geçer (sonuç notunun sonunda)
		var not_: String = (GameState.flags.get("dossier", {}) as Dictionary).get("20", {}).get("note", "")
		if not_ != "":
			Siege.record(20, _photo, not_ + "Y")
	await hud.soz_bitsin()
	player.frozen = true


var _dip: Node                    # DipKurtar: hendeğe düşeni geri alır (akşamdan bölüm sonuna dek)

## Hendeğe düşen (dipten çıkış yok) dolgunun başına alınır; dövüşte gediğin tepesine (_dip.yer)
func _dolgu_basi() -> Vector3:
	return Vector3(0.0, sur.dis_zemin_y(0.0, sur.hendek_z1() + 2.0), sur.hendek_z1() + 2.0)


## Tüfeği veren usta oyuncunun önünden yana çekilir, sura döner (nişan alırken kadrajın ortasında duruyordu)
func _urban_cekil() -> void:
	var on := sur.gedik() - player.global_position
	on.y = 0.0
	on = on.normalized()
	var yan := on.cross(Vector3.UP)
	var u := urban.global_position
	var hedef := player.global_position + yan * 2.7 - on * 0.2
	# Önce yana, sonra oyuncunun hizasına: gövdesinin içinden geçmez
	await Stage.walk_on_ground(urban, Vector3(u.x, 0, u.z) + yan * 2.2, sur.dis_zemin_y, 2.4)
	await Stage.walk_on_ground(urban, hedef, sur.dis_zemin_y, 2.0, sur.gedik() + Vector3(0, 4, 0))
	if is_instance_valid(urban) and phase == "assault":
		urban.look_target = null
		urban.set_activity("crouch")


## Bot kısayolu açık mı (=yuru botu akşamı, gece yürüyüşünü, koşuyu ve dönüşü oyuncu gibi yürür)
func _kisa() -> bool:
	return GameState.autotest and GameState.autotest_variant != "yuru"


## Çekilirken gediğin dibinde bacağından vurulan azap: bölüğün kendi adamıdır (yoktan belirmez), oturur, yetişeni bekler
func _yarali_dus() -> void:
	var en: Dictionary = {}
	if is_instance_valid(_akin):
		for r: Dictionary in _akin._runners:
			var p := r["p"] as Person
			if is_instance_valid(p) and String(p.gderi_p.get("hat", "")) == "azap" and p.global_position.z < sur.hendek_z0() + 4.0 \
					and (en.is_empty() or absf(p.global_position.x) < absf((en["p"] as Person).global_position.x)):
				en = r
	if en.is_empty():
		_yarali = Person.new(BattleExtras.osm_look(0))
		_yarali.set_meta("gderi_tip", "osm_asker")
		add_child(_yarali)
		var z := sur.dis_sur_z1() + 4.6
		_yarali.global_position = Vector3(1.5, sur.dis_zemin_y(1.5, z), z)
	else:
		_akin._runners.erase(en)
		_yarali = en["p"]
		BattleExtras.kalkan_indir(_yarali)
	_yarali.set_meta("no_talk", true)
	_yarali.set_meta("no_rally", true)
	_yarali.face_toward(player.global_position)
	_yarali.set_activity("sit_ground")
	SavasAlani.lekeler(self, [[_yarali.global_position + Vector3(0.1, 0.02, 0.3), 0.5]])
	Audio.sfx_at("fall_scream", _yarali, -4.0, 1.1)


func _yarali_bak() -> void:
	if not is_instance_valid(_yarali) or _sirtta != null:
		return
	var yakin := player.global_position.distance_to(_yarali.global_position) < 2.6
	hud.set_prompt(tr("UI_PROMPT20O_YARALI") if yakin else "")
	if yakin and Input.is_action_just_pressed("interact"):
		_yarali_al()


func _yarali_al() -> void:
	hud.set_prompt("")
	tasidi = true
	_sirtta = Omuz.kur(self, player, _yarali, {"zemin": func(p: Vector3) -> float: return sur.dis_zemin_y(p.x, p.z), "hiz": 0.75})
	_sirtta.kaldir()
	hud.set_objective(tr("UI_OBJ20O_YARALI"), Vector3(2.0, sur.ova_y() + 1.6, sur.hendek_z1() + 11.0))


## Ovaya inen yaralıyı usta karşılar: koşup yanına çömelir, bacağını sarar; azap taşıyana elini kaldırır (bırakıldığı an iş
## bitiyor, taşımanın karşılığı görülmüyordu)
func _yarali_sarilir() -> void:
	if Stage.fast() or not is_instance_valid(_yarali):
		return
	_yarali.look_target = player
	Stage.oyuncu_don(player, _yarali.global_position + Vector3(0, 0.8, 0), 0.6, 2.5)
	var on := player.global_position - _yarali.global_position
	on.y = 0.0
	var yan := on.normalized().cross(Vector3.UP) if on.length() > 0.1 else Vector3.RIGHT
	if yan.dot(urban.global_position - _yarali.global_position) < 0.0:
		yan = -yan
	urban.look_target = null
	await Stage.approach(urban, _yarali.global_position + yan * 0.85 + on.normalized() * 0.25, 0.0, 4.2, Vector3.ZERO, sur.dis_zemin_y)
	Stage.face(urban, _yarali.global_position)
	urban.set_activity("crouch")
	urban.reach_to(_yarali.global_position + Vector3(0, 0.3, 0), 1.8)
	Audio.sfx_at("kumas", urban, -6.0)
	await get_tree().create_timer(1.4, false).timeout
	if is_instance_valid(_yarali):
		_yarali.emote("wave")
	await get_tree().create_timer(1.8, false).timeout


func _yarali_indir() -> void:
	_sirtta.birak()
	_sirtta = null
	_yarali.set_activity("sit_ground")


## Barikat kapalıyken (aşama ≥ 3: 20O.2 "surlar dayandı") savunanların gelişi (TAŞIMA-4, sahibinin kararı: "düello çok
## kısa"; =wide 1. dalga 3,7–7,6 sn, eski 9,3). Kök neden: savunanın giriş noktası (Melee.auto_entry) düello yerinin
## ötesinde, gediğin içinde aranır; kapalı barikattan geçen yol bulunamayınca (walkable) giriş yok sayılır ve savunan
## oyuncunun 3 m önünde, moloz sırtında doğar. Şimdi peribolostan koşarak gelir: siperin ardından, barikatın ucundan
## dolanıp gedik ağzından sırta çıkar, yamaçtan oyuncuya iner; bölük kademeli katılır, 2. dalgada önce iki kişi gelir
## ve düşenin yerine sıradaki aynı yoldan koşar. Açık gedikte (20O.1) auto_entry gediğin ortasında, oyuncunun
## 14 m önünde yoktan çıkarıyordu: iki dalga da ayaktaki surun ardından (gedik ağzının iki yanı) koşarak girer.
const SAVUNAN_ARA_1 := 1.0
const SAVUNAN_ARA_2 := 3.0
func _savunan_yolu(w1: Dictionary, w2: Dictionary, acik := false) -> void:
	var hw := (sur.gedik_en() if yikim == null else _gedik_eni()) * 0.5
	var z0 := sur.dis_sur_z0()
	var from: Array = []
	var via: Array = []
	for yan: float in [-1.0, 1.0]:
		from.append(sur.on_rubble(Vector3(yan * (hw + 7.5), 0.0, z0 - 4.6)))
		via.append([sur.on_rubble(Vector3(yan * (hw + 3.4), 0.0, z0 - 1.6)), sur.on_rubble(Vector3(yan * (hw + 0.8), 0.0, z0 - 0.5)),
			sur.on_rubble(Vector3(yan * (hw - 1.4), 0.0, z0 + 0.6)), sur.on_rubble(Vector3(yan * 1.0, 0.0, sur.moloz_sirti().z))])
	if yikim:
		# Duvarın iki yarısının dibinden (tepedeki oyuncu orayı görmez) düz peribolosta gediğin ağzına: kimse duvarın içinden
		# geçmez, göz önünde belirmez
		var ic := []
		for yan: float in [-1.0, 1.0]:
			ic.append([sur.on_rubble(Vector3(yan * (hw + 1.6), 0.0, z0 - 2.2)), sur.on_rubble(Vector3(yan * 2.4, 0.0, z0 - 2.6)),
				sur.on_rubble(Vector3(yan * 1.2, 0.0, z0 - 1.7))])
		for w: Dictionary in [w1, w2]:
			w["from"] = [sur.on_rubble(Vector3(-hw - 6.5, 0.0, z0 - 1.2)), sur.on_rubble(Vector3(hw + 6.5, 0.0, z0 - 1.2))]
			w["via"] = ic
		if not acik:
			w1["stagger"] = SAVUNAN_ARA_1
			w2["stagger"] = SAVUNAN_ARA_2 * 0.5
		return
	w2["from"] = from
	w2["via"] = via
	# 1. dalga barikatın ucundaki toplanma yerinden çıkar (peribolostan koşu 2. dalgaya kalır): ilk denemelerde 1. dalga
	# 12,4–13,9 sn (hedef ≈ 8–12; sonda: varış ~4 sn, gerisi düello)
	var from1: Array = []
	var via1: Array = []
	for k in via.size():
		from1.append((via[k] as Array)[0])
		via1.append((via[k] as Array).slice(1))
	w1["from"] = from1
	w1["via"] = via1
	if acik:
		w2["from"] = from1
		w2["via"] = via1
		return
	w1["stagger"] = SAVUNAN_ARA_1
	w2["stagger"] = SAVUNAN_ARA_2
	w2["group"] = 2


## Gece ortamı (22O ile aynı palet). Süren şafak tween'i (make_dawn) gece renklerini ezmesin diye önce durdurulur.
func _make_night() -> void:
	walls._dawn_gen += 1
	if walls._dawn_tw and walls._dawn_tw.is_valid():
		walls._dawn_tw.kill()
	var e := walls.env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color("0b1330")
	Look.refresh(walls.env)      # gündüzün pozlaması, doygunluğu ve ton eğrisi gecede kalmasın
	sm.sky_horizon_color = Color("2a3560")
	sm.ground_horizon_color = Color("1c2238")
	e.ambient_light_color = Color("6a7ab8")
	e.ambient_light_energy = 0.5
	e.fog_light_color = Color("1a2240")
	e.fog_density = 0.006
	walls.moon.light_color = Color("9fb4ff")
	walls.moon.light_energy = 0.6
	walls.moon.rotation_degrees = Vector3(-34, -20, 0)
	if walls.field:
		walls.field.set_mode("night")
	Night.mesaleler(walls, true)
	SavasAlani.gece(get_tree())


## Moloz yamacındaki kutuların (görünen, çarpışmasız) içine düşmemek için p'ye en yakın serbest nokta.
func _clear_spot(base: Vector3) -> Vector3:
	for dz in [0.0, 1.0, -1.0, 2.0]:
		for dx in [0.0, 1.5, -1.5, 3.0, -3.0] if yikim == null else [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1, 3.0, -3.0]:
			var p := base + Vector3(dx, 0.0, dz)
			p.y = sur.dis_zemin_y(p.x, p.z)
			# Yıkılan duvarın yığını zeminden yüksek, tepesi de kendi ağının kutusunun tepesi: gediğin ortası "eşyanın üstü" sayılıp
			# dövüş yeri duvarın dibine (x 3) kayıyordu. Ayağın altında basılacak katı varsa ağ sorulmaz.
			var fy := Unclip.floor_y(self, p, 1.6, 1.2) if yikim else NAN
			if not is_nan(fy):
				p.y = fy
			if p.y < sur.teras_y() - 1.0:
				continue
			var kati := Unclip.in_solid(self, p) or Unclip.in_solid(self, p + Vector3(0, 0.6, 0))
			if GameState.autotest:
				print("YURU20O yer=%s kati=%s ag=%s" % [p.snapped(Vector3.ONE * 0.1), kati, Unclip.on_mesh(self, p)])
			if kati or (is_nan(fy) and Unclip.on_mesh(self, p)):
				continue
			return p
	return base


func _process(delta: float) -> void:
	_t += delta
	if yikim and gun_crew:
		if _crew_onceki == "fly" and gun_crew.state != "fly" and gun_crew.last_impact != Vector3.INF:
			_carpti(gun_crew.counted and GameState.autotest_variant != "wide", gun_crew.last_impact)
		_crew_onceki = gun_crew.state
	# Doldururken surdaki Bizans topçuları karşılık verir: küçük taş gülleler bataryanın çevresine düşer (oyuncuya
	# değmez; toprak fışkırır, ekip sinip başını kaldırır). Gerilim: top susmadan önce bir atış daha.
	if phase == "drill" and gun_crew and gun_crew.state in ["powder", "wad", "ball", "ram", "aim"]:
		if karsi == null or not karsi.acik:
			_incoming_t -= delta
		if _incoming_t <= 0.0:
			_incoming_t = randf_range(2.8, 5.0)
			_incoming()


var _incoming_t := 20.0          # ilk karşı ateş: Urban işi anlattıktan sonra


## Karşı ateş: sur yönünden ıslıkla gelen küçük gülle, topun 7-15 m ötesine düşer (yan, ön ya da arka).
func _incoming() -> void:
	var a := randf_range(-PI, PI)
	var at := gun.position + Vector3(cos(a), 0, sin(a)) * randf_range(7.0, 15.0)
	at.y = sur.ova_y()
	if Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length() < 5.0:
		at += (at - player.global_position).normalized() * 5.0
		at.y = sur.ova_y()
	sur_er.gulle(at, 1.3)      # kule tepesindeki küçük top parlar, gülle havada görünür
	await get_tree().create_timer(0.55, false).timeout
	if not is_inside_tree():
		return
	Audio.sfx("top_uzak", -7.5, 1.12)
	await get_tree().create_timer(0.3, false).timeout
	Audio.sfx("gulle_gec", -4.5, 1.21)
	await get_tree().create_timer(0.45, false).timeout
	if not is_inside_tree():
		return
	Vfx.dust(self, at + Vector3(0, 0.3, 0), 1.4)
	Vfx.explosion(self, at, 0.35)
	Audio.sfx_at("gulle_yer", at, 3.0)
	Fx.trauma(clampf(0.5 - at.distance_to(player.global_position) / 40.0, 0.08, 0.35))
	for c in crew:
		if is_instance_valid(c) and c.global_position.distance_to(at) < 9.0:
			c.emote("surprise")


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
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW20O_TITLE")
	c.nodes = [
		{"id": "load", "key": "FLOW20O_LOAD", "pos": Vector2(0.5, 0.14)},
		{"id": "20O.1", "key": "FLOW_20O_1", "pos": Vector2(0.3, 0.38), "outcome": true},
		{"id": "20O.2", "key": "FLOW_20O_2", "pos": Vector2(0.7, 0.38), "outcome": true},
	]
	c.edges = [["load", "20O.1"], ["load", "20O.2"]]
	c.taken["load"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("20o"),
		tr("UI_CH20O_STATS") % [hits, SHOTS, cracks, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "20O.1", "wide": "20O.2", "lose": "20O.1"}.get(v, "20O.1")
	# Soğutulmayan namlu: iki çatlak; 6a'nın şeridi birini tutar; çantadaki bant ikisini de sarar
	var want_cracks: int = {"hot": 2, "hot_taped": 1, "hot_tape": 0, "flawed": 1, "edirne": 1}.get(v, 0)
	var crack_ok: bool = cracks == want_cracks and _tape_held == (v == "hot_taped") and (_taped_now == 2) == (v in ["hot_tape", "hot_bang"]) \
		and _flawed == (v == "flawed") and _edirne_crack == (v == "edirne")
	# Kızağın yatağı (28o): eğri → bant dar, sağlam → geniş
	var want_tol: float = {"edirne": 11.0, "edirne_cember": 11.0, "edirne_ok": 21.0}.get(v, 16.0)
	crack_ok = crack_ok and is_equal_approx(gun_crew.tolerance, want_tol) \
		and _bed == ({"edirne": "crooked", "edirne_cember": "crooked", "edirne_ok": "sound"}.get(v, "") as String)
	if v in ["hot_tape", "hot_bang"]:
		crack_ok = crack_ok and GameState.last_use("tape") == "cannon_20o"
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("20", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	# Gece hücumu: tüfekle en az üç atış ve bir isabet, tüfekçi en az bir kez ateş etmiş; yenilgi testinde düşmüş olmalı
	ok = ok and gun_shots >= 3 and gun_hits >= 1 and gunner_shots >= 1 and crack_ok
	if v.ends_with("lose"):
		ok = ok and player.downs >= 1 and not _duel_won
	if v == "yuru":      # akşam bilerek hendeğe düştü ve alındı, dört yürüyüş takılmadı, yaralı sırtlandı
		ok = ok and _dip.sayi == 1 and _yz["takilma"] == 0 and _yz["bacak"] >= 9 and tasidi
		print("YURU20O OZET bacak=%d takilma=%d kurtarma=%d tasidi=%s sure=%.1f yol=%.1f" % [_yz["bacak"], _yz["takilma"], _dip.sayi, tasidi, _yz["sure"], _yz["yol"]])
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	if _ceset:
		print(_ceset.ozet("bolum=%s variant=%s" % ["20o", v]))
	print("AUTOTEST %s chapter=20o variant=%s outcome=%s hits=%d cracks=%d gun=%d/%d gunner=%d/%d duel=%s bed=%s sur=%s" % ["PASS" if ok else "FAIL",
		v, _outcome, hits, cracks, gun_hits, gun_shots, gunner_dodged, gunner_shots, _duel_won, _bed, "eski" if sur.eski_mi else "yeni"])
	get_tree().quit(0 if ok else 1)


# ================================================================ yürüyen bot (=yuru)

## Gündüz öteki botlar gibi; akşamdan sonra oyuncu gibi ileri tuşuyla yürür: önce dolgunun yanından hendeğe düşer (kurtarma),
## gediği çeker (E), Urban'a döner, gece sipere yürür, dolgudan gediğe koşar, dönüşte yaralıyı sırtlar (E).
var _yz := {"bacak": 0, "takilma": 0, "sure": 0.0, "yol": 0.0}


func _yuru_surucu() -> void:
	while phase != "evening" or player.frozen or cam == null or hud.is_faded():
		await get_tree().process_frame
	await _yb("kiyi", Vector3(9.5, 0, sur.hendek_z1() + 1.5))
	await _yb("hendek", Vector3(9.5, 0, sur.hendek_z0() + 6.0), func() -> bool: return _dip.sayi > 0)
	while _dip.aliniyor or player.frozen:
		await get_tree().process_frame
	player.face(sur.gedik() + Vector3(0, 3.0, 0))
	for k in 20:
		if cam.done:
			break
		await _tus()
		await get_tree().create_timer(0.5, false).timeout
	await _yb("urban_aksam", _aksam_usta(), func() -> bool: return phase != "evening" or player.frozen)
	while phase != "assault" or player.frozen or hud.is_faded():
		await get_tree().process_frame
	await _yb("urban_gece", urban.global_position, func() -> bool: return player.frozen)
	while phase != "rush" or player.frozen:
		await get_tree().process_frame
	await _yb("dolgu_basi", Vector3(0, 0, sur.hendek_z1() + 1.0))
	await _yb("dolgu_sonu", Vector3(0, 0, sur.hendek_z0() - 1.0))
	await _yb("tepe", _tepe_yer, func() -> bool: return phase != "rush")      # oyuncu gibi işarete: boş yer aranırken yana kayabilir
	while phase != "geri" or player.frozen:
		await get_tree().process_frame
	await _yb("yarali", _yarali.global_position + Vector3(0, 0, -1.2))
	player.face(_yarali.global_position + Vector3(0, 0.8, 0))
	await _tus()
	await _yb("donus_dolgu", Vector3(0, 0, sur.hendek_z0() - 1.0))
	await _yb("donus_kiyi", Vector3(0, 0, sur.hendek_z1() + 1.0))
	await _yb("donus_ova", Vector3(2.0, 0, sur.hendek_z1() + 11.0), func() -> bool: return player.frozen)


## İleri tuşuyla hedefe; 6 sn yaklaşamazsa takılma sayılır
func _yb(ad: String, to: Vector3, bitti := Callable()) -> void:
	var t := 0.0
	var iz := 0.0
	var en := INF
	var yol := 0.0
	var son := player.global_position
	Engine.time_scale = 1.0      # yürürken gerçek hız; dövüş ve kararmalar hızlı akar
	while t < 45.0 and not (bitti.is_valid() and bitti.call()):
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		if player.frozen or player.is_down:
			Input.action_release("move_forward")
			iz = t
			continue
		var p := player.global_position
		player.face(Vector3(to.x, p.y + 1.4, to.z))
		Input.action_press("move_forward")
		yol += Vector2(p.x - son.x, p.z - son.z).length()
		son = p
		var d := Vector2(p.x - to.x, p.z - to.z).length()
		if d < 0.5:
			break
		if d < en - 0.2:
			en = d
			iz = t
		if t - iz > 6.0:
			_yz["takilma"] += 1
			break
	Input.action_release("move_forward")
	Engine.time_scale = 3.0
	_yz["bacak"] += 1
	_yz["sure"] += t
	_yz["yol"] += yol
	print("YURU20O bacak=%s sure=%.1f yol=%.1f kalan=%.1f yer=%s kurtarma=%d hp=%.0f" % [ad, t, yol, en, player.global_position.snapped(Vector3.ONE * 0.1), _dip.sayi, player.hp])


func _tus() -> void:
	for on: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = on
		Input.parse_input_event(ev)
		for k in 3:
			await get_tree().physics_frame


# ================================================================ ekran görüntüleri

func _shot_png(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	player.global_position = gun.position + Vector3(3.0, 0.05, 6.0)
	await get_tree().create_timer(0.8, false).timeout
	player.face(sur.gedik() + Vector3(0, 4.0, 0))
	drill.start(0.0, 0.16)
	drill.step = 4
	await _shot_png("c20o_01_aim.png")
	drill.stop()
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = gun.position + Vector3(9.0, 3.0, 7.0)
	cv.look_at(gun.position + Vector3(-1.0, 1.8, -8.0), Vector3.UP)
	cv.fov = 58.0
	cv.make_current()
	await get_tree().create_timer(0.25, false).timeout
	await _shot_png("c20o_cover.png")
	# Siperlik: kapak halatlarla kalkar, top ateşlenir (yandan)
	cv.global_position = gun.position + Vector3(15.0, 6.5, 3.0)
	cv.look_at(gun.position + Vector3(0.0, 3.0, -5.5), Vector3.UP)
	await _shot_png("c20o_02_closed.png")
	await get_tree().create_timer(walls.gun_screen(true, 0.4) + 0.1, false).timeout
	await _shot_png("c20o_03_open.png")
	get_tree().quit()
