extends Node3D
## Bölüm 41 (yalnız Osmanlı tarafı) — Talim (Tolga · 17 Nisan 1453, ordugâhın talim meydanı, öğleden sonra).
##
## İlk büyük hücumdan (18 Nisan gecesi, Bölüm 37o) bir gün önce Urban kâtibini azaplara ödünç verir; Azap Bölükbaşı
## Turgut "kılıç tutmayı bilmeyen kâtibi barikata göndermem" der ve onu talim meydanına götürür. Meydanda bölükler
## tahta kılıçla talim eder, okçular samana atar; uzakta, ovanın ucunda Kostantiniyye'nin surları.
## Kullanıcı: "ara sahne değil de bence ortak bi bölüm olsun biri bize savaşmayı öğretsin osmanlı kampında ve surların
## içinde farklı bölümler". Arkadaşın notu: "Ne yapmam gerektiğini anlamadım" (30o merdiveninde üç kez düştü).
##   1-5 Kılıç dersleri (Drill): yön, siper, karşılama, tekme, bitirici (saman kukla ve azap Hızır)
##   Oyuncu ovadan meydana kendisi yürür. Selamdan sonra Hızır sehpadan tahta kılıcı getirir (E ile alınır), yerdeki
##   kuklayı diker; oyuncu kuklanın karşısına geçince ders başlar. Dersler arasında kararma yok: herkes yerine yürür.
##   6 Merdiven talimi: iskeleye dayalı merdivene tırman. Üstteki azap kum torbası atar: torba düşerken DUR (W'yi bırak).
##     Öbürü su döker: kap sallanınca A ya da D ile merdivenin yanına sarkıl. Torba ya da su isabet ederse "Taş
##     olsaydı…", "Kaynar yağ olsaydı…"; yeniden tırmanılır. Tepeye çıkınca iner.
##   7 Serbest talim: Hızır gerçekten dövüşür (dört temiz darbe). Tespit karesi: talim eden bölük ve Turgut.
##   41O.1 Talimi geçti (serbest talimde Hızır'ı yendi) · 41O.2 Talimde dayak yedi (Turgut "yarın arkamda dur" der)
## Dallanma: Bölüm 37o (İlk Hücum) Turgut'un ilk sözü talimi hatırlar (41O.1 öne, 41O.2 arkasına alır).
##   37o'da Hızır huruçta yanında dövüşür ve sürüklenen yaralı odur (hizir_fell: çekiş aksarsa yetişemez); sonraki
##   çarpışmalarda sağsa unutulan tekmeyi/bitiriciyi hatırlatır (Mentor); Bölüm 15 İnsanların Akıbeti'nde yazılır.
##   --autotest[=lose]   (varsayılan: 41O.1; lose: serbest talimde bot savunmasız durur)

const Kir := preload("res://scripts/level/kir_esya.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Uzak := preload("res://scripts/npc/uzak_hedef.gd")
const YARD_AT := Vector3(-72.0, 0.0, 134.0)
const TURGUT_AT := Vector3(3.4, 0.0, 6.2)          # yerel: halkanın girişinin yanında
const HIZIR_LOOK := {"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": false,
	"skin": Color("d8a07a")}
const TURGUT_LOOK := {"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true,
	"skin": Color("c89070")}
const AZAPS := [
	{"coat": Color("6a4a3a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true},
	{"coat": Color("3a6b3a"), "pants": Color("d8d0c0"), "hat": "azap", "beard": true},
	{"coat": Color("c98a3a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": true},
	{"coat": Color("8a2b22"), "pants": Color("d8d0c0"), "hat": "azap", "mustache": true},
	{"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "turban", "beard": true},
	{"coat": Color("6a5a3a"), "pants": Color("d8d0c0"), "hat": "azap"},
]
# Açılış yürüyüşü (yerel): oyuncu ovadan gelir, Nihat'ın sözü yolda sürer; Turgut meydanın dışında karşılar, halkaya birlikte
# yürürler, onun sözleri de bu yolda söylenir (halkanın içinde yirmi dört saniye durup dinleniyordu)
const BASLANGIC := Vector3(1.0, 0.0, 54.0)
const KARSILAMA := Vector3(2.6, 0.0, 26.0)
const MEYDAN_YOLU := [Vector3(1.4, 0.0, 19.5), Vector3(0.9, 0.0, 13.5), Vector3(0.6, 0.0, 8.2), Vector3(0.5, 0.0, 5.0)]
const YOL_ADIMI := 1.35                            # Turgut'un yürüyüşü (m/sn)
const YOL_ARA := 4.5                               # oyuncu bundan geride kalırsa durup bekler (m)
const YOL_BOS := Rect2(YARD_AT.x - 4.0, YARD_AT.z + 15.0, 10.0, 43.0)      # bu yola ova eşyası konmaz
const HIZIR_CAGRI := 4.6                           # "Hızır! Tahta kılıçları getir" sözün kaçıncı saniyesinde
const FOTO_AT := Vector3(-7.2, 1.2, 5.6)           # yerel: bir çift talimde, iki okçu, iki oturan aynı karede (tek çift görünüyordu)
const BAG_AT := Vector3(-1.3, 0.0, 0.5)     # iskelenin üstünde kum torbası atan azap (iskeleye göre)
const POT_AT := Vector3(1.3, 0.0, 0.5)      # su döken azap
const POT_EL := Vector3(0, 0.84, 0.36)      # kovanın elde durduğu yer

var walls: LandWalls
## TAŞIMA-12: sur seti (SurSet.sec) ve ova kaydırması (eski: 0; yeni: SurSet.ova_ofs — meydan ovayla iner)
var sur: SurSet
var O := Vector3.ZERO
var yard: TrainingYard
var player: Player
var hud: Hud
var drill: Drill
var turgut: Person
var hizir: Duelist
var kukla: Duelist
var cam: TespitCam
var bag_man: Person
var pot_man: Person
var _pot: Node3D
var phase := "intro"
var _outcome := ""
var _photo := ""
var bag_hits := 0
var water_hits := 0
var bags := 0
var _bag_falling := false
var _water := ""                   # "" | "warn" | "pour" | "back" (azap yerine dönüyor)
var _water_done := false
var _sular := 0
var climbs := 0


func _ready() -> void:
	GameState.snapshot(41)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	# TAŞIMA-12: sur fonda yeni surun Mesoteikhion kesimi (17 Nisan: gedikli kip, onarım 3); `--eskisur=41o` eski set.
	# Meydan ovada: ova düğümü SurSet.ova_ofs ile yeni ovaya iner, field_keep eski ova koordinatında kalır (SurSetSahne)
	sur = SurSet.sec("41o")
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 0.0           # 17 Nisan: hendek boş, köprü yok (ertesi gece 37o'da bölük getirir); dolu hendekle kuruluyordu
		ss.kalas = false
		ss.gun_gate = true       # bu üçü 37o'nun setiyle aynı: oyuncu oraya yürürken sur yeniden kurulmaz (açık dünya, emanet "sur")
		ss.gun_gate_ayrinti = true
		ss.hendek_bolme = false
		walls = ss
		O = sur.ova_ofs()
	walls.field_keep = [Rect2(YARD_AT.x - 13.0, YARD_AT.z - 15.0, 26.0, 30.0), Rect2(-53.0, 128.0, 10.0, 11.5), YOL_BOS]      # talim meydanı; yolun çadırı (yol_satir_p5.gd)
	add_child(walls)
	walls.set_repair(3)
	walls.make_day()
	_build()
	preload("res://scripts/acikdunya/yer_kurali.gd").sur_onu(self, player, hud, sur)      # talimden kaçıp sura yürüyen
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ kurulum

func _yard_y() -> float:
	# Talim meydanı ovanın en yüksek köşesine oturur (eğimde kum zemin havada kalmasın, kenarı toprağa gömülür)
	var y := -INF
	for dx: float in [-12.0, 0.0, 12.0]:
		for dz: float in [-15.0, 0.0, 13.0]:
			y = maxf(y, SiegeField.surf(YARD_AT.x + dx, YARD_AT.z + dz))
	return y + 0.02 + O.y


func _build() -> void:
	yard = TrainingYard.new("O")
	add_child(yard)
	yard.global_position = Vector3(YARD_AT.x + O.x, _yard_y(), YARD_AT.z + O.z)
	turgut = Person.new(TURGUT_LOOK)
	turgut.set_meta("spk", "SPK_AZAPBASI")
	add_child(turgut)
	turgut.global_position = yard.at(TURGUT_AT)
	turgut.face_toward(yard.at(TrainingYard.RING))
	# Saman kukla ve talim arkadaşı Hızır (hasır kalkanlı azap)
	kukla = yard.make_kukla("O")
	kukla.npc_killed = true            # kuklanın "ölümü" oyuncunun hanesine yazılmaz
	hizir = Duelist.new(HIZIR_LOOK, "kilij", 0.4, true)
	hizir.name_key = "SPK_HIZIR_TAG"        # can çubuğunda adı (replikte "Hızır" deniyor, etiket "Azap"tı)
	hizir.body.set_meta("spk", "SPK_AZAP")
	hizir.drill = true
	hizir.max_hp = 99999.0
	hizir.hp = hizir.max_hp
	hizir.damage = 6.0
	hizir.set_meta("no_finish", true)
	add_child(hizir)
	hizir.global_position = yard.at(TrainingYard.PARTNER)
	TrainingYard.woodify(hizir.sword)
	# Meydanın canlısı: iki çift tahta kılıçla talimde, iki okçu samana atar, balyalarda oturan azaplar
	yard.add_sparring_pair(Vector3(7.6, 0, -2.0), [AZAPS[0], AZAPS[1]], "kilij")
	yard.add_sparring_pair(Vector3(-7.4, 0, 8.6), [AZAPS[2], AZAPS[3]], "kilij")
	for k in 2:
		var a := Person.new(AZAPS[4 + k])
		a.set_meta("no_talk", true)
		add_child(a)
		a.global_position = yard.at(Vector3(-8.5 + k * 1.2, 0, 4.5 + k * 0.6))
		var hf: Vector3 = [Vector3(-8.75, 1.1, -3.8), Vector3(-7.05, 1.1, -4.1)][k]      # karşısındaki saman hedefin yüzü
		a.face_toward(yard.at(Vector3(hf.x, 0, hf.z)))
		a.equip("bow")
		var loop := preload("res://scripts/npc/archer_loop.gd").new()
		loop.reach = Vector2(7.0, 9.5)
		if TrainingYard.Talim.acik():
			loop.hedef = yard.at(hf)      # hedefe atar (oklar iki yana saçılıp toprağa düşüyordu)
		a.add_child(loop)
	for k in 2:
		var s := Person.new(AZAPS[(k + 3) % AZAPS.size()])
		s.set_meta("no_talk", true)
		add_child(s)
		s.global_position = yard.at(TrainingYard.RING + Vector3(-TrainingYard.RING_R - 1.6, 0.0 if TrainingYard.Talim.acik() else 0.7, -1.0 + k * 1.0))
		s.face_toward(yard.at(TrainingYard.RING))
		s.set_activity("sit")
	# İskelenin üstünde kum torbası ve su kabıyla bekleyen iki azap
	# Kulenin üstündekiler talim çiftleri ve okçularla aynı kılıkta olmasın (aynı adam iki yerde görünüyordu)
	bag_man = _top_man(BAG_AT, AZAPS[0].merged({"coat": Color("8a6a3a")}, true))
	# Ardında torba yığını: "kum torbası atacaklar" denince aşağıdan görülür (torba elinde birden beliriyordu)
	for k in 5:
		var ty := Node3D.new()
		add_child(ty)
		Props.box(ty, Vector3(0.36, 0.22, 0.26), Vector3.ZERO, Color("b89a6a"))
		EsyaModel.k38_el(ty, "kum_torbasi")
		ty.global_position = bag_man.global_position + [Vector3(-0.5, 0.11, 0.18), Vector3(-0.5, 0.11, -0.12), Vector3(-0.52, 0.11, -0.42), Vector3(-0.5, 0.31, 0.05), Vector3(-0.51, 0.31, -0.27)][k]
		ty.rotation.y = 0.12 * (k - 2)
	pot_man = _top_man(POT_AT, AZAPS[5].merged({"coat": Color("4a5a3a"), "beard": true}, true))
	_pot = Node3D.new()
	add_child(_pot)
	if Mutfak.esya(_pot, "esya_kova", Vector3.ZERO, Vector3(0.4, 0.42, 0.4), 90.0) == null:
		Props.cyl(_pot, 0.22, 0.42, Vector3(0, 0.21, 0), Color("b8743a"), Vector3.ZERO, 12, 0.17)
		Props.ring(_pot, 0.15, 0.2, Vector3(0, 0.42, 0), Color("8a4a24"))
	_pot.global_position = pot_man.global_position + POT_EL
	_kova_tut(0.0)
	drill = Drill.new()
	add_child(drill)
	drill.setup(self, hud, player, yard, "D41O", "kilij")
	drill.teacher = turgut
	drill.teacher_spk = "SPK_AZAPBASI"
	drill.partner = hizir
	drill.partner_spk = "SPK_AZAP"
	drill.kukla = kukla


## Azap kovayı iki eliyle tutar (kova önünde, dökerken merdivenin tepesinde kendi başına havada duruyordu)
func _kova_tut(egil: float) -> void:
	Stage.grip_hold(pot_man, _pot, [Vector3(-0.185, 0.24, -0.03), Vector3(0.185, 0.24, -0.03)], -1.0, egil, {"top": true})


func _top_man(off: Vector3, look: Dictionary) -> Person:
	var m := Person.new(look)
	m.set_meta("no_talk", true)
	add_child(m)
	m.global_position = yard.at(TrainingYard.TOWER + off + Vector3(0, TrainingYard.TOWER_H + 0.14, 0))
	m.face_toward(yard.at(TrainingYard.TOWER + off + Vector3(0, 0, 6.0)))
	return m


# ================================================================ akış

## Oyuncu yanına vardı: hedef silinir, hoca döner, başını sallar; söz bitince konuşur
func _karsila() -> void:
	hud.set_objective("")
	turgut.look_target = player
	turgut.emote("nod")


## 28O'nun izi: Şahi'yi öküzlere çektirdiysen öküzcü yolda seni tanır, el eder; avucuna kolonya döktüysen kokuyu anar
const OKUZCU_YERI := Vector3(-2.6, 0, 42.0)

func _oku_selam() -> void:
	if str(GameState.flags.get("ch28o_yol", "")) != "okuz":
		return
	var s := Soldier.new(Color("7a5232"), "stand", "turban")
	s.set_meta("no_talk", true)
	s.set_meta("gderi_model", "deveci")      # 28o'daki öküzcünün yüzü ve paltosu
	s.set_meta("gderi_tohum", 0)
	s.set_meta("gderi_sabit", true)
	s.set_meta("spk", "SPK_SOLDIER")
	add_child(s)
	load("res://scripts/npc/uvendire.gd").kur(s)
	var y := yard.at(OKUZCU_YERI)
	s.global_position = Vector3(y.x, SiegeField.surf(y.x - O.x, y.z - O.z) + O.y, y.z)
	s.face_toward(player.global_position)
	while is_inside_tree() and player.global_position.distance_to(s.global_position) > 5.0:
		if GameState.autotest:
			return
		await get_tree().create_timer(0.2, false).timeout
	if not is_inside_tree():
		return
	s.look_target = player
	s.emote("wave")
	if GameState.flags.get("ch28o_koku", false):
		hud.bark("SPK_SOLDIER", "DST_ODD_COLOGNE_O_1", 4.5)


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH41O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH41O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	# "Hızır! Tahta kılıçları getir, kuklayı dik.": kukla baştan yerde, Hızır'ın eli boş (kukla baştan dikiliydi)
	yard.kukla_yatir()
	hizir.sword.visible = false
	# Oyuncu ovadan meydana kendisi yürür; Nihat'ın sözü yolda sürer (yirmi beş saniye kıpırdamadan dinliyordu)
	var bas := yard.at(BASLANGIC)
	player.global_position = Vector3(bas.x, SiegeField.surf(bas.x - O.x, bas.z - O.z) + O.y + 0.12, bas.z)
	if not GameState.autotest:
		var ks := yard.at(KARSILAMA)
		turgut.global_position = Vector3(ks.x, SiegeField.surf(ks.x - O.x, ks.z - O.z) + O.y, ks.z)
		turgut.face_toward(player.global_position)
	player.face(turgut.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)        # el açık: elde eşya (düelloda kapanır, bitince geri açılır)
	_capture_mouse()
	await hud.fade_to(0.0, 1.2)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ_TALIM_HOCA_O"), turgut, 1.9)
	hud.say_chain([["SPK_NIHAT", "D41O_N_01"]])
	_oku_selam()
	await drill.yaklas(turgut, 4.6, _karsila)
	turgut.look_target = player
	if GameState.autotest:
		hud.set_objective("")
		player.frozen = true
		await drill.teacher_near()      # selamı halkanın kenarından değil, yanına gelip verir (5.5 m; SAYDIST)
		await hud.say("SPK_AZAPBASI", "D41O_H_HELLO")
	else:
		# Nihat kulakta sözünü bitirirken ve Turgut selam verirken oyuncu serbest
		_dinle_hedefi()
		await drill.teacher_near()
		hud.say_chain([["SPK_AZAPBASI", "D41O_H_HELLO"]])
		while hud.chain_busy() and hud.simdiki.get("anahtar", "") != "D41O_H_HELLO":
			await get_tree().process_frame
		await get_tree().create_timer(2.5, false).timeout
		drill._teacher_home = yard.at(TURGUT_AT)      # derste halkanın girişinde durur, karşıladığı yere dönmez
	await _halkaya_yuru()
	await drill.directions()
	await drill.blocking()
	await drill.parrying()
	await drill.kicking()
	await drill.finishing(true)
	await _ladder_drill()
	var won := await drill.spar(GameState.autotest_variant == "lose")
	_outcome = "41O.1" if won else "41O.2"
	await _after_spar(won)
	await _photo_phase()
	await _end_talk(won)
	await _end_chapter()


## Selamdan sonra oyuncu serbest: sözler yürürken sürer, Turgut önden gider. "Tahta kılıçları getir, kuklayı dik":
## Hızır kılıcı getirir, oyuncu E ile alır; sonra kuklayı diker. Ders, oyuncu kılıcıyla kuklanın karşısına geçince başlar.
var _kukla_hazir := false

func _halkaya_yuru() -> void:
	phase = "walk"
	player.frozen = false
	# Kukla daha yerde yatıyor, kılıç da yok: önce halkaya
	drill.halka_hedefi(func() -> bool: return is_inside_tree() and phase == "walk" and not _isi_basladi, _dinle_hedefi)
	if GameState.autotest:
		player.global_position = yard.at(Vector3(-0.6, 0.05, 7.0))
	else:
		Stage.approach(hizir, yard.at(Drill.SEHPA_ONU), 0.0, 1.5)      # çağrılınca sehpanın başındadır, kılıcı bekletmeden getirir
	_turgut_onden()
	await hud.say_chain([["SPK_TOLGA", "D41O_T_01"], ["SPK_AZAPBASI", "D41O_H_02", _hizir_cagir]])
	_hizir_isi()
	await hud.say_chain([["SPK_TOLGA", "D41O_T_02"]])
	turgut.emote("point")
	await hud.say_chain([["SPK_AZAPBASI", "D41O_H_03"]])
	if not drill.kilic_elde:
		await drill.kilic_alindi
	await drill.varinca(TrainingYard.DRILL_AT, 1.9)
	while not _kukla_hazir and not Stage.fast():
		await get_tree().process_frame
	phase = "drill"
	player.frozen = true
	hud.set_objective("")
	await Stage.settle(turgut)
	if Stage.fast():
		drill.karanlikta = _ders_hazir


func _dinle_hedefi() -> void:
	_dinle_kisi(turgut, "SPK_AZAPBASI")


func _dinle_kisi(kisi: Node3D, spk: String) -> void:
	hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr(spk), kisi, 1.9)


## "Hızır!" denince kılıcı alıp gelir; sözün bitmesini beklemez
func _hizir_cagir() -> void:
	if Stage.fast():
		return
	await get_tree().create_timer(HIZIR_CAGRI, false).timeout
	_hizir_isi()


## Hızır'ın işi: önce kılıç (sehpadan alır, getirir), sonra kukla, en son kendi kılıcı
var _isi_basladi := false

func _hizir_isi() -> void:
	if _isi_basladi:
		return
	_isi_basladi = true
	await Stage.settle(hizir)
	await drill.kilic_getir()
	hud.set_objective("")
	await _kukla_dik()
	if phase == "walk":
		drill.kukla_hedefi(func() -> bool: return is_inside_tree() and phase == "walk", _dinle_hedefi)
	_kukla_hazir = true
	if not Stage.fast():
		await drill.kendi_kilici()


## Turgut halkanın girişinden geçip kuklanın karşısına yürür; oyuncu geride kalırsa durup bekler
func _turgut_onden() -> void:
	for p: Vector3 in MEYDAN_YOLU:
		if GameState.autotest and p.z > 9.0:
			continue
		await Stage.approach(turgut, yard.at(p), 0.0, YOL_ADIMI)
		if phase == "walk" and player.global_position.distance_to(turgut.global_position) > YOL_ARA:
			Stage.face(turgut, player.global_position)
			while phase == "walk" and player.global_position.distance_to(turgut.global_position) > YOL_ARA:
				await get_tree().process_frame
		if phase != "walk":
			return
	Stage.face(turgut, player.global_position)


## Hızır yerde yatan kuklanın yanına çömelir, kazığından tutup diker, yerine döner
func _kukla_dik() -> void:
	await Stage.approach(hizir, yard.at(TrainingYard.KUKLA + Vector3(0.52, 0, -0.55)), 0.0, 1.5)
	if phase != "walk" or Stage.fast():
		return      # sözler geçildi: kuklayı _ders_hazir karanlıkta diker
	var sw := yard.kukla_root.get_node("Sway") as Node3D
	Stage.face(hizir, sw.global_transform * Vector3(0, 0.8, 0))
	hizir.set_process(false)            # duruş klibi çömelmeyi ezmesin (LimbAnim ayrı işler)
	drill._gosteri = true               # "söz sürerken canlı dursun" adımı çömelmişi yana itip konuşana döndürüyordu
	hizir.anim.fade = 0.35
	hizir.anim.play("Crouch_Idle_Loop")
	hizir.create_tween().tween_property(hizir.anim, "lean", 0.5, 0.4)
	Stage.grip_hold(hizir.body, sw, [Vector3(0.05, 0.60, 0.0), Vector3(0.17, 0.98, 0.0)], -1.0, 0.0, {"eksen": Vector3.UP, "r": 0.05})
	await get_tree().create_timer(0.6, false).timeout
	if phase != "walk":
		return
	Audio.sfx("bez", 1.0, 0.90)
	yard.kukla_raise(1.2)
	hizir.create_tween().tween_property(hizir.anim, "lean", 0.0, 0.9)
	await get_tree().create_timer(0.4, false).timeout
	if phase != "walk":
		return
	hizir.anim.fade = 0.7
	hizir.anim.play("Idle_Loop")
	await get_tree().create_timer(0.95, false).timeout
	if phase != "walk":
		return
	Audio.sfx_at("tokmak", sw, -15.0)      # kazık yerine oturdu
	await get_tree().create_timer(0.35, false).timeout
	if phase != "walk":
		return
	_hizir_birak()


func _hizir_birak() -> void:
	if drill:
		drill._gosteri = false
	Stage.grip_release(hizir.body)
	hizir.body.rotation.y = 0.0
	hizir.anim.lean = 0.0
	hizir.set_process(true)


## Ekran karanlıkken: sözler geçildiyse bile kukla dikili, Hızır tahta kılıcıyla hazır
func _ders_hazir() -> void:
	_hizir_birak()
	hizir.sword.visible = true
	hizir.global_position = yard.at(TrainingYard.PARTNER)
	Stage.face(hizir, yard.at(TrainingYard.DRILL_AT))
	yard.kukla_raise(0.0)


func _after_spar(won: bool) -> void:
	phase = "after"
	player.frozen = false      # serbest dinler, hedef konuşanı gösterir (on saniye donuk ve hedefsiz bekleniyordu)
	if won:
		_dinle_kisi(hizir, "SPK_AZAP")
		await Stage.approach(hizir, player.global_position, 2.0, 1.6)     # yenilen arkadaş gülerek yanına gelir (6 m)
		hizir.body.emote("laugh")
		await hud.say("SPK_AZAP", "D41O_P_SPAR_WIN")
		_dinle_hedefi()
		await hud.say("SPK_AZAPBASI", "D41O_H_SPAR_WIN")
	else:
		_dinle_hedefi()
		await hud.say("SPK_AZAPBASI", "D41O_H_SPAR_STOP")
		_dinle_kisi(hizir, "SPK_AZAP")
		await hud.say("SPK_AZAP", "D41O_P_SPAR_LOSE")
		await hud.say("SPK_TOLGA", "D41O_T_SPAR_LOSE")


# ================================================================ merdiven talimi

const TORBA_PAY := 0.30         # torba elden çıktıktan sonra durma payı (sn); 30o'daki taşla aynı
const TORBA_ARA := Vector2(0.8, 1.3)      # iki torba arası (sn): çıkış dur-kalk geçer, bir torba, bir metre, bir torba
const TIRMAN_ORAN := 0.6         # talim merdiveni ağır çıkılır (Ladder.hiz): 2 sn'de tepeye varılıyor, Turgut'un dersi boyunca orada asılı bekleniyordu
const TIRMAN_HIZ := 2.2 * TIRMAN_ORAN      # merdiven hızı (Player._ladder_physics)
const SU_SINIR := 3.3           # su inene dek bundan yukarı çıkılmaz (kovayı döken azabın içine girilmesin)

## Merdivenden iskelenin üstüne çıkıldı mı. Yalnız yüksekliğe bakılırken yukarıda torba yiyip düşen de çıkmış sayılıyordu
func _tepede() -> bool:
	return player.ladder == null and player._ladder_t >= TrainingYard.LADDER_H - 0.25 \
		and player.global_position.y > yard.global_position.y + TrainingYard.TOWER_H - 0.3 \
		and yard.to_local(player.global_position).z < TrainingYard.TOWER.z + TrainingYard.TOWER_D * 0.5


## İskeleye dayalı merdiven: W ile tırman. Kum torbası düşerken dur; su kabı sallanınca A/D ile yana sarkıl.
func _ladder_drill() -> void:
	phase = "ladder"
	drill.phase = "ladder"
	# Turgut'la halkadan merdivenin dibine yürünür, merdiveni yolda anlatır (karartıp ışınlanıyor, sonra on dört saniye
	# kıpırdamadan dinleniyordu). Turgut merdivenin yanında durur; düşenin ve torbanın yolunda değil
	drill._teacher_home = Vector3.INF
	var yani := yard.at(yard.ladder_foot() + Vector3(1.5, 0, -1.3))
	player.ladder_no_top = true
	yard.ladder.hiz = TIRMAN_ORAN
	if GameState.autotest:
		turgut.global_position = yani
		turgut.face_toward(yard.at(yard.ladder_foot()))
		await drill.place_player(yard.ladder_foot(), null)
		player.face(yard.ladder.point_at(2.4))
		await hud.say("SPK_AZAPBASI", "D41O_H_LADDER_1")
		await hud.say("SPK_AZAPBASI", "D41O_H_LADDER_2")
		_torba_olur = true
		_anlatildi = true
		player.frozen = false
		hud.say_chain([["SPK_TOLGA", "D41O_T_LADDER"]])
	else:
		player.frozen = false
		hud.set_objective(tr("UI_OBJ_TALIM_MERDIVEN"), yard.at(yard.ladder_foot()), 1.2)
		_merdivene_yuru(yani)
		_merdiven_anlat()
		while player.ladder != yard.ladder and yard.to_local(player.global_position).distance_to(yard.ladder_foot()) > 2.4:
			await get_tree().process_frame
	hud.set_objective(GameState.tr_pad("UI_OBJ41O_TIRMAN"), yard.ladder.point_at(TrainingYard.LADDER_H))
	var hz := 0.25          # ilk torba 1 m dolayında (1,2 iken W'yi bırakmayan tek torba görmeden tepeye varıyordu)
	var t := 0.0
	var was_on := false
	var top_y := yard.global_position.y + TrainingYard.TOWER_H - 0.3
	while not _tepede():
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var on := player.ladder == yard.ladder
		if on and not was_on:
			climbs += 1
			hz = 0.25      # "Yeniden!": düşen, ikinci çıkışta da torbayla sınanır
		was_on = on
		# Su dökülmeden ve torba havadayken tepeye çıkılmaz: ders boş geçilmesin, torbadan yukarı kaçılmasın
		# Turgut anlatırken torba düşmeye başlar: "torba düşerken dur" denen an başının üstündedir (söz bitene dek
		# merdivenin tepesinde boş duruluyor, sonra su gelince torba hiç görülmüyordu)
		player.ladder_no_top = not _water_done or _bag_falling
		if on and not _water_done:
			player._ladder_t = minf(player._ladder_t, _su_sinir)
		if on and _anlatildi and bags > 0 and not _water_done and _water == "" and not _bag_falling and player._ladder_t > TrainingYard.LADDER_H * 0.45:
			_su_sinir = maxf(SU_SINIR, player._ladder_t)      # daha yukarıdaysa aşağı çekilmez
			_pour()
		# Ara, torba inince işler: düşerken de sayılınca beş torba art arda iniyor, duran oyuncu altı saniye hiç çıkamıyordu
		if on and _torba_olur and _water == "" and player._ladder_t > 0.6 and not _bag_falling:
			hz -= dt
			if hz <= 0.0:
				hz = randf_range(TORBA_ARA.x, TORBA_ARA.y)
				_drop_bag()
		if not on and player.global_position.y < top_y - 2.0 and t > 1.0:
			hud.set_objective(GameState.tr_pad("UI_OBJ41O_TIRMAN"), yard.ladder.point_at(TrainingYard.LADDER_H))
		if GameState.autotest:
			_bot_climb(t)
	if GameState.autotest:
		for a in ["move_forward", "move_left", "move_right"]:
			Input.action_release(a)
	hud.set_qte("")
	player.ladder_no_top = false
	turgut.emote("nod")
	# "İn, son bir iş var": oyuncu iskeleden kendisi iner (merdivenden ya da arkadaki rampadan), Turgut halkaya döner
	if GameState.autotest:
		hud.set_objective("")
		player.frozen = true
		await hud.say("SPK_AZAPBASI", "D41O_H_LADDER_TOP" if bag_hits + water_hits == 0 else "D41O_H_LADDER_TOP_2")
		drill._teacher_home = yard.at(TURGUT_AT)
		return
	yard.ladder.inilir = true
	hud.set_objective(tr("UI_OBJ_TALIM_DON"), hizir, 1.9)
	_inis_istemi()
	hud.soz_akisi([["SPK_AZAPBASI", "D41O_H_LADDER_TOP" if bag_hits + water_hits == 0 else "D41O_H_LADDER_TOP_2"]], {"is": true})
	get_tree().create_timer(2.5, false).timeout.connect(func() -> void: Stage.approach(turgut, yard.at(TURGUT_AT), 0.0, 1.9))
	# Bitiş, işaretin kendisi: Hızır'ın yanına varınca (arka yanındaki bir noktaya bakılıyordu; önünde duran oyuncuya
	# dört dakika hiçbir şey olmuyordu). Süren sözü de bekler
	await drill.yaklas(hizir, 2.6)
	hud.set_objective("")
	await Stage.settle(turgut)


func _merdivene_yuru(yani: Vector3) -> void:
	await Stage.settle(turgut)
	Stage.approach(turgut, yani, 0.0, 2.2)


var _torba_olur := false      # "Yukarıdakiler sana kum torbası atacak" dendi: atarlar
var _anlatildi := false
var _su_sinir := SU_SINIR

## Torba ve su, sözünün söylendiği anda gelir (satırın ortasında geçiyorlar); söz geçilirse hemen. Oyuncu görünmez bir
## sınırda sözün bitmesini beklemez: torbalar merdiven boyunca Turgut konuşurken düşer
func _merdiven_anlat() -> void:
	_torba_olur = true           # yukarıdakiler sözü beklemez: ne yapılacağı torba düşerken ekranda yazar, Turgut üstüne anlatır
	while drill._anlatiyor:      # bitiricilerin son sözü yürürken sürer
		await get_tree().process_frame
	await hud.say_chain([["SPK_AZAPBASI", "D41O_H_LADDER_1"]])
	while _azar_bekler:      # söz sürerken yenen torbanın azarı iki satırın arasına girer
		await get_tree().process_frame
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void: _anlatildi = true)
	await hud.say_chain([["SPK_AZAPBASI", "D41O_H_LADDER_2"]])
	_anlatildi = true
	hud.say_chain([["SPK_TOLGA", "D41O_T_LADDER"]])


## Test botu insan gibi tırmanır: torba düşerken durur, su kabı sallanırken sola sarkar
func _bot_climb(t: float) -> void:
	if player.ladder == null and player._ladder_cool <= 0.0:
		player.face(yard.ladder.point_at(2.4))
	elif player.ladder:
		player.face(yard.ladder.point_at(clampf(player._ladder_t + 2.0, 0.0, TrainingYard.LADDER_H)))
	var stop := _bag_falling or _water != ""
	if stop:
		Input.action_release("move_forward")
	else:
		Input.action_press("move_forward")
	if _water != "":
		Input.action_press("move_left")
	else:
		Input.action_release("move_left")
	if t > 60.0:
		player.ladder = null
		player._ladder_t = TrainingYard.LADDER_H
		player.global_position = yard.ladder.top_exit()


## Kum torbası: azap torbayı başının üstüne kaldırır, merdivenin önünden aşağı atar (30o'daki taşla aynı kural). Torba,
## elden çıktığı an oyuncunun olduğu yerin biraz üstüne düşer: duran kurtulur, çıkmayı sürdüren altına girer. Yer uyarı
## anında hesaplanıyordu: yazıya uyup duran vuruluyor, W'yi hiç bırakmayan aralığın dışına çıkıp kurtuluyordu.
func _drop_bag() -> void:
	var l := yard.ladder
	if bags >= 5 or (bags > 0 and player._ladder_t > l.height - 1.3):
		return
	bags += 1
	_bag_falling = true
	hud.set_qte(GameState.tr_pad("UI_QTE41O_BAG"))
	if bag_man.rig:
		bag_man.rig.activity = "throw_up"
	var bag := Node3D.new()
	add_child(bag)
	Props.box(bag, Vector3(0.36, 0.22, 0.26), Vector3.ZERO, Color("b89a6a"))
	Props.box(bag, Vector3(0.05, 0.24, 0.27), Vector3(0.1, 0, 0), Color("6a4a2c"))
	EsyaModel.k38_el(bag, "kum_torbasi")
	bag.global_position = bag_man.global_position + Vector3(0, 2.08, 0.2)
	Stage.grip_hold(bag_man, bag, [Vector3(-0.17, -0.05, 0), Vector3(0.17, -0.05, 0)], -1.0, 0.0, {"top": true})      # G38: torba iki elinde
	Audio.sfx("cuval", 0.5, 0.93)
	await get_tree().create_timer(0.5, false).timeout
	Stage.grip_release(bag_man)
	if bag_man.rig:
		bag_man.rig.activity = "throw_down"
	var y1: float = player._ladder_t
	# Duranın başının az üstündeki basamak; merdivenin boyunu aşıyorsa torba basamağa değmeden başının üstünden geçer
	var at := l.global_position + l.up_dir() * minf(y1 + 2.3, l.height + 1.0) + l.front_dir() * 0.4
	Audio.sfx("whoosh_fly", -6.0, 0.6)
	var tw := bag.create_tween()
	tw.tween_property(bag, "global_position", at, 0.75).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(bag, "rotation", Vector3(1.6, 0.8, 0.4), 0.75)
	await tw.finished
	var hit := player.ladder == l and player._ladder_t - y1 > TORBA_PAY * TIRMAN_HIZ
	if hit:
		bag_hits += 1
		Audio.sfx("cuval", -7.0, 1.04)
		Vfx.dust(self, bag.global_position, 0.5)
		player.shake(0.5)
		player.flail(0.7)          # merdivenden düşerken kollar savrulur
		Audio.sfx("fall_scream", -12.0, 1.2)
		# Torba çarptı: merdivenden düşülür (talimde yalnız gurur kırılır)
		player.ladder = null
		player._ladder_cool = 0.8
		player.velocity = l.front_dir() * 2.4 + Vector3.UP * 1.0
		_tepki("D41O_H_LADDER_HIT", 2.8)
	_bag_falling = false
	hud.set_qte("")
	if bag_man.rig:
		bag_man.rig.activity = ""
	var tw2 := bag.create_tween()
	var dis := Vector3(l.front_dir().x, 0, l.front_dir().z).normalized()
	if not hit:
		# Basamağa çarpıp dışarı seker, duranın arkasından yere iner (gövdesinin içinden geçiyordu)
		if y1 + 2.3 < l.height:
			Audio.sfx("cuval", -12.5, 1.07)
		tw2.tween_property(bag, "global_position", at + dis * 0.95 + Vector3(0, 0.1, 0), 0.12).set_ease(Tween.EASE_OUT)
	# Düştüğü yerde kalır (dört saniye sonra yok oluyordu); üst üste binmesinler diye her biri başka yana
	var yana: Vector3 = Vector3(dis.z, 0, -dis.x) * float([0.15, -0.55, 0.7, -1.05, 1.2][(bags - 1) % 5])
	tw2.tween_property(bag, "global_position", l.global_position + dis * (1.3 if hit else 2.2) + yana + Vector3(0, 0.12, 0), 0.45).set_ease(Tween.EASE_IN)
	tw2.parallel().tween_property(bag, "rotation", Vector3(0, 0.6 * bags, 0), 0.45)
	tw2.tween_callback(func(): Audio.sfx_at("cuval", bag, -15.0))


## Turgut'un övgüsü ve azarı olaya bağlıdır: süren satır iki buçuk saniyede bitmezse söylenmez (on saniye geç geliyordu).
## hemen: su, anlatımın son yarım saniyesinde biter; sözü sıradaki satırdan önce söylenir (hiç duyulmuyordu)
var _azar_bekler := false

func _tepki(key: String, sn: float, hemen := false) -> void:
	if hemen:
		hud.bark("SPK_AZAPBASI", key, sn, true)
		return
	_azar_bekler = true
	var u := 0.0
	while hud.line_open and u < 2.5:
		await get_tree().process_frame
		if not get_tree().paused:
			u += get_process_delta_time()
	if not hud.line_open and phase == "ladder":
		await hud.bark("SPK_AZAPBASI", key, sn, true)      # azar bitince sıradaki satır ve suyun sayacı birlikte başlar
	_azar_bekler = false


## Merdivenin başındayken nasıl inileceği yazar
func _inis_istemi() -> void:
	var acik := false
	while phase == "ladder" and is_inside_tree():
		var ust := yard.ladder.top_exit()
		var yakin := player.ladder == null and absf(player.global_position.y - ust.y) < 1.0 \
			and Vector2(player.global_position.x - ust.x, player.global_position.z - ust.z).length() < 1.2
		if yakin != acik:
			acik = yakin
			hud.set_prompt(GameState.tr_pad("UI_PROMPT26_DOWN") if yakin else "")
		await get_tree().process_frame
	if acik:
		hud.set_prompt("")


## Su: azap kabı kaldırır, sallar (uyarı), merdivenin ortasından aşağı boşaltır. Ortada kalan ıslanır.
func _pour() -> void:
	_water = "warn"
	hud.set_qte(GameState.tr_pad("UI_QTE41O_WATER"))
	# Azap kovayla merdivenin başına gelir, mazgal açıklığından öne eğilip boşaltır
	var l := yard.ladder
	var ilk := pot_man.global_position
	var bas_yeri := yard.at(TrainingYard.TOWER + Vector3(0, TrainingYard.TOWER_H + 0.14, TrainingYard.TOWER_D * 0.5 - 0.1))
	var top := bas_yeri + l.front_dir() * 0.46 + Vector3(0, 0.78, 0)
	_kova_tut(0.2)
	pot_man.create_tween().tween_property(pot_man, "global_position", bas_yeri, 0.4)
	var tw := _pot.create_tween()
	tw.tween_property(_pot, "global_position", top, 0.4)
	for i in (10 if hud.line_open else 4):      # Turgut "kabı sallarlarsa" derken sallanır: söz bitmeden dökülmez
		tw.tween_property(_pot, "rotation:z", 0.25, 0.15)
		tw.tween_property(_pot, "rotation:z", -0.25, 0.15)
	await tw.finished
	_water = "pour"
	var tip := _pot.create_tween()
	tip.tween_property(_pot, "rotation:x", 1.9, 0.25)
	Audio.sfx("dok", -1.0, 1.10)
	# Su: kabın ağzından merdivenin önüne yay çizip düşer, düşerken açılır (dümdüz mavi bir çubuktu)
	var stream := Node3D.new()
	add_child(stream)
	var b := l.point_at(0.0) + l.front_dir() * 0.45
	var on := l.front_dir()
	var bas := top + on * 0.36 - Vector3(0, 0.1, 0)      # devrilen kovanın ağzı
	var yol: Array = [bas]
	for k in [[0.06, 0.12], [0.28, 0.26], [0.62, 0.36], [1.0, 0.40]]:
		var q := bas.lerp(b + on * 0.0, float(k[0]))
		var duz := bas + (b - bas) * float(k[0])
		yol.append(Vector3(duz.x, q.y, duz.z) + on * float(k[1]) * (1.0 - float(k[0]) * 0.6))
	Kir.su_seridi(stream, yol, 0.26, on)
	Kir.su_seridi(stream, yol.map(func(v: Vector3) -> Vector3: return v + on.cross(Vector3.UP) * 0.05 - on * 0.05), 0.15, on)
	var damla := CPUParticles3D.new()
	damla.amount = 40
	damla.lifetime = 0.55
	damla.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	damla.emission_sphere_radius = 0.12
	damla.direction = on + Vector3.UP * 0.6
	damla.spread = 55.0
	damla.initial_velocity_min = 0.8
	damla.initial_velocity_max = 2.2
	var dm := SphereMesh.new()
	dm.radius = 0.011
	dm.height = 0.030
	dm.radial_segments = 6
	dm.rings = 3
	dm.material = Props.mat(Color(0.80, 0.88, 0.92))
	damla.mesh = dm
	damla.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	stream.add_child(damla)
	damla.global_position = b + on * 0.16 + Vector3(0, 0.1, 0)
	damla.emitting = true
	var wet := false
	var vardi := false      # su dökülürken merdivende biri var mıydı
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if player.ladder == l:
			vardi = true
			if absf(player.ladder_side) < 0.3:
				wet = true
	if wet:
		water_hits += 1
		hud.wet(2.5)
		Audio.sfx("dok", 3.5)
		_tepki("D41O_H_LADDER_WET", 2.8, true)
	elif player.ladder == l:      # boş merdivene dökülen su için övülmez
		_tepki("D41O_H_LADDER_DRY", 2.2, true)
	Vfx.splash(self, b, 0.5)
	stream.queue_free()
	var back := _pot.create_tween()
	back.tween_property(_pot, "rotation", Vector3.ZERO, 0.3)
	back.tween_property(_pot, "global_position", ilk + POT_EL, 0.6)
	var don := pot_man.create_tween()
	don.tween_interval(0.3)
	don.tween_property(pot_man, "global_position", ilk, 0.6)
	don.tween_callback(func(): _kova_tut(0.0))
	hud.set_qte("")
	# Azap merdivenin başından çekilince yol açılır; su boş merdivene döküldüyse bir kez daha dökülür
	_water = "back"
	await don.finished
	_sular += 1
	_water_done = vardi or _sular >= 2
	_water = ""


# ================================================================ tespit, son

func _photo_phase() -> void:
	phase = "photo"
	player.frozen = false
	if Stage.fast():
		await hud.say_chain([["SPK_NIHAT", "D41O_N_PHOTO"]])
	else:      # dinlerken yürür, hedef baştan görünür; Hızır eşlerin yanına, talime döner (kadrajın ortasında dikiliyordu)
		hud.say_chain([["SPK_NIHAT", "D41O_N_PHOTO"]])
		_hizir_talime()
	var target := Node3D.new()
	yard.add_child(target)
	target.position = FOTO_AT
	hud.set_objective(tr("UI_OBJ41O_PHOTO"), target.global_position)
	cam = TespitCam.new(player, hud, target, "siege41o")
	hud.add_child(cam)
	cam.max_dist = 30.0
	cam.cone_deg = 20.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")


func _hizir_talime() -> void:
	hizir.target = null
	await Stage.settle(hizir)
	await Stage.approach(hizir, yard.at(Vector3(5.0, 0.0, -0.6)), 0.0, 1.7)
	if is_instance_valid(hizir):
		Stage.face(hizir, yard.at(Vector3(7.6, 0.0, -2.0)))


func _end_talk(won: bool) -> void:
	turgut.look_target = player
	# Oyuncu fotoğraf için nereye gittiyse Turgut oradan uzakta konuşuyordu: yakınsa yanına gelir, uzaktaysa (ya da
	# iskelenin üstündeyse) oyuncu onun yanına döner
	if player.global_position.distance_to(turgut.global_position) > 8.0 or absf(player.global_position.y - turgut.global_position.y) > 1.0:
		hud.set_objective(tr("UI_OBJ_TALIM_HOCA_O"), turgut, 1.9)
		await drill.yaklas(turgut, 4.0)
		hud.set_objective("")
	player.frozen = true
	await drill.teacher_near()
	player.face(turgut.global_position + Vector3(0, 1.5, 0))
	await hud.say("SPK_AZAPBASI", "D41O_H_END_1" if won else "D41O_H_END_2")
	player.frozen = false      # hocanın sözü bitti: gerisi tahta kılıcı geri götürürken
	_sehpaya_koy()
	await hud.soz_akisi([["SPK_TOLGA", "D41O_T_END"], ["SPK_NIHAT", "D41O_N_END"]], {"is": true})
	while not _kilic_kondu:
		await get_tree().process_frame


## Son iş: "Tahta kılıçlar burada kalıyor": oyuncu kalkanını ve kılıcını aldığı sehpaya kendisi koyar (kapanış ayakta dinleniyordu)
var _kilic_kondu := false


func _sehpaya_koy() -> void:
	await drill.silahlari_birak({"kalkan": [tr("UI_OBJ_TALIM_KALKAN_BIRAK"), tr("UI_PROMPT_TALIM_KALKAN_BIRAK")],
		"kilic": [tr("UI_OBJ41O_SEHPA"), tr("UI_PROMPT41O_SEHPA")]})
	_kilic_kondu = true


func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(41, _outcome)
	Siege.record(41, _photo, "SIEGE_NOTE_41O_%s" % _outcome.split(".")[1])
	await Siege.show_page(hud, 41)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	drill.cleanup()
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(41)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW41O_TITLE")
	c.nodes = [
		{"id": "lend", "key": "FLOW41O_LEND", "pos": Vector2(0.5, 0.1)},
		{"id": "sword", "key": "FLOW41O_SWORD", "pos": Vector2(0.5, 0.26)},
		{"id": "ladder", "key": "FLOW41O_LADDER", "pos": Vector2(0.5, 0.42)},
		{"id": "41O.1", "key": "FLOW_41O_1", "pos": Vector2(0.3, 0.62), "outcome": true},
		{"id": "41O.2", "key": "FLOW_41O_2", "pos": Vector2(0.7, 0.62), "outcome": true},
	]
	c.edges = [["lend", "sword"], ["sword", "ladder"], ["ladder", "41O.1"], ["ladder", "41O.2"]]
	for k in ["lend", "sword", "ladder"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	var s := drill.summary()
	c.footer_lines = [
		tr("UI_CH41O_STATS") % [int(s["parries"]), int(s["spar_hits"]), bag_hits + water_hits, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "41O.1", "lose": "41O.2"}.get(v, "41O.1")
	if v == "sure" and not drill.spar_sureyle:      # süre yolu sınanmadı
		expected = "?"
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("41", {})
	var s := drill.summary()
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	ok = ok and int(s["dir"]) >= 3 and int(s["blocks"]) >= 3 and bool(s["kick"]) and bool(s["kick_down"]) and int(s["finishers"]) >= 3
	ok = ok and climbs >= 1 and _water_done
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s ders=%s tırmanış=%d su=%s)" % [expected, _outcome,
			not page.is_empty(), cam != null and cam.done, s, climbs, _water_done])
	print("AUTOTEST %s chapter=41 variant=%s outcome=%s dir=%d bumps=%d blocks=%d parries=%d kick=%s down=%s fins=%s spar=%d/%d bags=%d/%d water=%d" % [
		"PASS" if ok else "FAIL", v, _outcome, int(s["dir"]), int(s["bumps"]), int(s["blocks"]), int(s["parries"]), s["kick"],
		s["kick_down"], s["fin_kinds"], int(s["spar_hits"]), int(s["spar_taken"]), bag_hits, bags, water_hits])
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
	await get_tree().create_timer(2.5, false).timeout
	player.global_position = yard.at(TrainingYard.START) + Vector3(0, 0.05, 0)
	player.face(yard.at(TrainingYard.RING) + Vector3(0, 1.2, 0))
	await _shot("c41o_01_yard.png")
	player.global_position = yard.at(TrainingYard.DRILL_AT) + Vector3(0, 0.05, 0)
	player.face(kukla.global_position + Vector3(0, 1.45, 0))
	drill._start_duel([kukla] as Array[Duelist])
	kukla.drill_guard = Duelist.DIR_LEFT
	yard.set_guard_visual(Duelist.DIR_LEFT)
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c41o_02_kukla.png")
	drill.duel.stop()
	player.global_position = yard.at(drill._partner_front()) + Vector3(0, 0.05, 0)
	player.face(hizir.global_position + Vector3(0, 1.45, 0))
	drill._start_duel([hizir] as Array[Duelist])
	hizir.drill_attack(Duelist.DIR_RIGHT, 1.6)
	await get_tree().create_timer(1.1, false).timeout
	await _shot("c41o_03_block.png")
	drill.duel.stop()
	player.global_position = yard.at(yard.ladder_foot()) + Vector3(0, 0.05, 0)
	player.face(yard.ladder.point_at(3.5))
	await _shot("c41o_04_ladder.png")
	player.global_position = yard.at(TrainingYard.START + Vector3(-3.0, 0, 2.0)) + Vector3(0, 0.05, 0)
	player.face(yard.at(Vector3(7.6, 1.2, -2.0)))
	await _shot("c41o_05_sparring.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = yard.at(Vector3(9.0, 6.0, 14.0))
	cv.look_at(yard.at(Vector3(-1.0, 1.0, -2.0)), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot("c41o_cover.png")
	get_tree().quit()
