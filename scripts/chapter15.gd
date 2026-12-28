extends Node3D
## Bölüm 15 — Pazartesi (final). CHAPTERS Bölüm 15, §5 (kaderler), §7 (adlandırılmış finaller).
##
## Bütün kaderlerin birleştiği yer. Dört sahne:
##   1. Hikmet'in garajı (H1 / H2 / H3, N4 ortaklığı, W4 portresi, Pijamalı Kurtarma)
##   2. Nihat'ın masası (N1 / N2 / N3 / N4)
##   3. Servis durağı ve ofis (T1 / T2 / T4 × dünya). T1/T4 + honest_with_sultan: "Bilmiyorum" anı
##      T3 (Bölüm 13'te yanlış yıl): 1977, düğünün ertesi sabahı. Oynanır: gazete, iş ilanı, Emniyet Sigorta'da
##      mülakat; telsizde 2026'dan Hikmet'in kayan frekansı. Karar: kırmızı düğme (Geri Çağrı → 49 Yıl Geç) ya da
##      telsizi kapatıp kalmak (Başka Bir Yıl: Tolga 1977'de sigortacı olur, ilk poliçesini genç Hikmet'e yazar).
##   4. Final kartı: adlandırılmış final ve kaderlerin özeti
## Oynanış: caddede durağa ve servise, ofiste toplantıya ve kendi masasına oyuncu yürür (T1/T4); T3'te 1977 sokağı ve iş görüşmesi.
## Tolga'nın dönmediği sonlar (T2) izlenir.
##   --autotest[=missed|wrong|wrong_recall|wrong_stay|recruit|w4|forge|resign|newmodel|pyjama|stay|leblebi|fixed|liar|card]  (card: 23'te İsmail'e verilen kartvizit Sinop'tan çıkar)
##   --autotest=people|people_osm   (İnsanların Akıbeti: Bizans tarafında on kişi iki kâğıtta, Osmanlı tarafında beş kişi)
##   (wrong = wrong_recall: T3, geri çağrılır)

const Esya := preload("res://scripts/level/buro_esya.gd")
const YururSoz := preload("res://scripts/level/yurur_soz.gd")
const Kadraj := preload("res://scripts/level/kadraj.gd")
var garage: Garage
var bureau: Bureau
var monday: Monday
var street: Street1977
var recalled := false      # T3: 1977'den kırmızı düğmeyle geri çağrıldı (49 Yıl Geç)
var _tuned := false        # T3: Hikmet garajda 1977 frekansını kilitledi (geri çağrı penceresi uzar)
var player: Player
var hud: Hud
var T := "T1"
var _t2_buro := false        # T2 ama 1453'te değil: tutuklandı, Büro'nun Bekleme Salonu'nda sırada (14'te işe alınmadı)
var H := "H1"
var N := "N1"
var W := "W1"
var fixed := false
var final_id := ""
var _card_found := false   # Bölüm 23'te İsmail'e verilen kartvizit Sinop'tan çıktı (ofiste anılır)
var _people_pages := 0     # İnsanların Akıbeti kâğıt sayısı (autotest raporu)


func _ready() -> void:
	GameState.snapshot(15)
	_apply_autotest_setup()
	_resolve_fates()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.gravity_on = false
	hud.set_cinematic(true)
	hud.set_fez(false)
	hud.kilik_dolapta = true             # 2026, gündelik kılık: fesi 1453'te çıkaran da durakta ve ofiste kaftanla görünmesin
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	var f := GameState.flags
	match GameState.autotest_variant:
		"missed": f["tolga_fate"] = "T2"
		"wrong", "wrong_recall", "wrong_stay": f["tolga_fate"] = "T3"
		"recruit": f["tolga_fate"] = "T4"
		"w4": GameState.chapter_outcomes[12] = "12.4"
		"w8", "founder":
			GameState.chapter_outcomes.erase(12)
			GameState.chapter_outcomes[10] = "10A.1"
			f["world10"] = "W8"
			if GameState.autotest_variant == "founder":
				f["tolga_fate"] = "T4"
		"w13":
			GameState.chapter_outcomes.erase(12)
			GameState.chapter_outcomes[10] = "10L.1"
			f["world10"] = "W13"
		"w6":
			GameState.chapter_outcomes.erase(12)
			GameState.chapter_outcomes[10] = "10G.1"
			f["world10"] = "W6"
		"w7":
			GameState.chapter_outcomes.erase(12)
			GameState.chapter_outcomes[10] = "10Z.1"
			f["world10"] = "W7"
		"w10", "w11", "w12":
			GameState.chapter_outcomes[12] = "12B.1"
			f["world10"] = GameState.autotest_variant.to_upper()
		"evening":
			GameState.chapter_outcomes[12] = "12B.1"
			f["direnc"] = 1
			f["byz_reasserted"] = true
			f["world10"] = "W1"
		"eaves":
			for k in {17: "17.1", 24: "24.1", 27: "27.1"}.keys():
				GameState.chapter_outcomes[k] = {17: "17.1", 24: "24.1", 27: "27.1"}[k]
		"water":
			for k in {17: "17O.1", 22: "22O.1", 24: "24O.1"}.keys():
				GameState.chapter_outcomes[k] = {17: "17O.1", 22: "22O.1", 24: "24O.1"}[k]
		"boom", "gunner":
			GameState.chapter_outcomes.erase(12)
			GameState.chapter_outcomes[10] = "10B.3" if GameState.autotest_variant == "boom" else "10B.1"
			f["world10"] = "W5B" if GameState.autotest_variant == "boom" else "W5"
			f["big_bang"] = GameState.autotest_variant == "boom"
		"forge": f["nihat_fate"] = "N2"
		"resign": f["nihat_fate"] = "N4"
		"newmodel": f["nihat_fate"] = "N3"
		"pyjama": GameState.chapter_outcomes[13] = "13.4"
		"stay":
			f["tolga_fate"] = "T2"
			f["hikmet_fate"] = "H3"
		"leblebi":
			GameState.chapter_outcomes[12] = "12.2"
			f["nihat_fate"] = "N2"
		"fixed":
			GameState.chapter_outcomes[12] = "12.2"
			f["world_fixed"] = true
		"liar": f["honest_with_sultan"] = false
		"card":
			# 23'te elçi İsmail'e kartvizit verildi; kuşatmaya tanıklık edildi
			f["ismail_card"] = true
			f["siege_done"] = true
		"people", "people_osm":
			_people_setup(GameState.autotest_variant == "people_osm")
		"sealed":
			f["tolga_fate"] = "T2"
			f["machine"] = "confiscated"
			GameState.chapter_outcomes[13] = "13.2"
		"fates":
			# Eşyaların Akıbeti: bant üç yere, leblebi dört avuç (biter), küp Hüseyin'de, kolonya bir fıs
			for u in ["guards_tape_4a", "urban_cannon_6a", "breach_20"]:
				GameState.spend("tape", u)
			for u in ["kadri_leb_6a", "aga_leb_10o", "truce_10l", "mirko_leb_21"]:
				GameState.spend("chickpeas", u)
			GameState.give("cube", "guards", "cube_huseyin_4a")
			GameState.spend("cologne", "lutfi_cologne_6a")
			# Cep ve hediye zincirleri (M2): Haliç'in yedek fesi Hüseyin'e, Misafir İzni cepte; çakmak Giustiniani'ye
			# gidip 26'da geri gelir
			GameState.pocket_add("spare_fez", "fez_halic_2")
			GameState.pocket_give("spare_fez", "huseyin", "fez_huseyin_4a")
			GameState.pocket_add("guest_pass", "permit_6b")
			GameState.bag.append("lighter")
			GameState.give("lighter", "giustiniani", "lighter_giust_6b")
			GameState.gain("lighter", "giust_back_26")
			# M2b: izin üç kez işe yaradı (10H kefalet, 23 ikinci mühür, 25 İmparator'un helalliği); tezkire Fatih'ten,
			# 25'te nöbetçiye, 26'da Isidoros'u çıkardı; termos Kadri'de, 10Z'de tabağı, 24o'da çorbayı kurtardı
			for u in ["pass_10h", "pass_23", "pass_25"]:
				GameState.pocket_use("guest_pass", u)
			GameState.pocket_add("tezkire", "tezkire_12")
			for u in ["tezkire_25", "isidore_26"]:
				GameState.pocket_use("tezkire", u)
			if not "thermos" in GameState.bag:
				GameState.bag.append("thermos")
			GameState.give("thermos", "kadri", "thermos_kadri_6a")
			GameState.note_use("thermos", "kadri_dish_10z")
			GameState.note_use("thermos", "kadri_soup_24o")


## İnsanların Akıbeti testi (M5). Bizans tarafı: ikizler (fes, kefil), Kadri (yamaklık), Niko (zincir, fener, gedik,
## sel), Giustiniani (uyarıldı, dinlemedi), iki denizci, brigantin (tezkire, kaçış oyu, Morosini), Kasım (güven, kafile),
## İsmail (mektup), Marco (saçak, mum), Isidoros (Kasım'ın sözüyle Roma'ya): on kişi, iki kâğıt. Osmanlı tarafı:
## ikizler (köprü, kule), Kadri (ziyafet, kova, çorba, su), Urban (ad, bant), Ali (fusta, nişan), Cenevizli (şarap).
## Final sıradan pazartesi kalır (17.2 / 17O.2: tanığın iki tarafının finalleri oluşmaz).
func _people_setup(osm: bool) -> void:
	var f := GameState.flags
	var o := GameState.chapter_outcomes
	f["guards_like_tolga"] = true
	f["siege_side"] = "O" if osm else "B"
	if osm:
		o[10] = "10Z.1"
		f["ch10z_menu"] = [1, 2, 1]
		f["huseyin_carried"] = true
		f["cannon_name"] = 0
		f["gun_tape_20o"] = true
		f["siege_gun_hit"] = true
		f["toll_gift"] = "refuse"
		f["toll_hidden"] = true
		for k in {17: "17O.2", 18: "18.1", 20: "20O.1", 22: "22O.1", 24: "24O.1", 26: "26.1", 27: "27.1", 32: "32O.1"}.keys():
			o[k] = {17: "17O.2", 18: "18.1", 20: "20O.1", 22: "22O.1", 24: "24O.1", 26: "26.1", 27: "27.1", 32: "32O.1"}[k]
		return
	GameState.pocket_add("spare_fez", "fez_halic_2")
	GameState.pocket_give("spare_fez", "huseyin", "fez_huseyin_4a")
	f["huseyin_vouched"] = true
	f["niko_friend"] = true
	f["chain_watch"] = true
	f["giust_warned"] = true
	f["dawn_warned"] = true
	f["siege_saved"] = 2
	f["brig_vote"] = 1
	f["brig_tezkire"] = true
	f["siege21_talk"] = "talk"
	f["isidore_freed"] = true
	f["isidore_by"] = "kasim"
	f["met_isidore"] = true
	f["siege_kid"] = true
	f["siege_candle"] = true
	f["letter_delivered"] = true
	for k in {17: "17.2", 19: "19.1", 20: "20.1", 21: "21.1", 23: "23.1", 24: "24.1", 25: "25.1", 26: "26.1", 27: "27.2"}.keys():
		o[k] = {17: "17.2", 19: "19.1", 20: "20.1", 21: "21.1", 23: "23.1", 24: "24.1", 25: "25.1", 26: "26.1", 27: "27.2"}[k]


var _servis_gec := false


## Kaderler: önceki bölümlerin bayraklarından.
func _resolve_fates() -> void:
	var f := GameState.flags
	T = f.get("tolga_fate", "T1")
	if f.get("tolga_arrested", false) and not T == "T4":
		T = "T4" if GameState.chapter_outcomes.get(14, "") == "14.3" else "T2"
		_t2_buro = T == "T2"
	H = f.get("hikmet_fate", "H1")
	# El konan makine ancak 13'te depodan alınır: pencere kaçtıysa (13.2) ya da Tolga tutuklanıp 13'ü hiç oynamadıysa makine yok
	var c13: String = GameState.chapter_outcomes.get(13, "")
	if H == "H1" and f.get("machine", "free") == "confiscated" and (c13 == "13.2" or (c13 == "" and f.get("tolga_arrested", false))):
		H = "H2"
	_servis_gec = c13 == "13.5" and T == "T1"      # "Servis saati geçmiş": Hikmet'siz dönen Tolga'yı servis beklemez
	N = f.get("nihat_fate", "N1")
	if f.get("nihat_dismissed", false):
		N = "N3"
	var ch12: String = GameState.chapter_outcomes.get(12, "")
	if (ch12 != "" and not ch12.begins_with("12B")) or not f.has("world10"):
		W = {"12.1": "W1", "12.2": "W2", "12.3": "W3", "12.4": "W4", "12.6": "W4"}.get(GameState.chapter_outcomes.get(12, "12.1"), "W1")
	else:
		# Dal bölümü Bölüm 12'yi atladıysa dünya oradan gelir (W5 Topçubaşı, W5B Büyük Patlama, ...)
		W = String(f["world10"])
	fixed = f.get("world_fixed", false) and W != "W1"
	final_id = _named_final()
	# T3'te final 1977'deki karara bağlı: orada belirlenir (görülen finallere erken yazılmasın)
	if T != "T3":
		GameState.set_last_final(final_id)


## §7: birden fazla tutarsa üstteki kazanır.
func _named_final() -> String:
	var pyjama: bool = GameState.chapter_outcomes.get(13, "") == "13.4"
	if T == "T2" and H == "H3":
		return "two_neighbours"
	# Makineye el konulmuş (3.1) ve pencere kaçmışsa (13.2): Boş Masa'dan önce gelir (H2 ancak T2 ile oluşur;
	# aşağıda sırası gelse ulaşılamazdı)
	if T == "T2" and H == "H2" and not _t2_buro:      # tutuklanan Tolga'nın finali Boş Masa kalır
		return "sealed_garage"
	if T == "T2":
		return "empty_desk"
	if T == "T3":
		return "late_by_49_years" if GameState.flags.get("recalled_1977", false) else "another_year"
	if T == "T4" and W == "W8":
		return "founding_member"
	if T == "T4":
		return "night_shift"
	if W == "W4" and not fixed:
		return "sultans_repair"
	if W == "W12" and not fixed:
		return "missing_paperwork"
	if W == "W11" and not fixed:
		return "long_wait"
	if W == "W10" and not fixed:
		return "one_more_year"
	# Bizans'a yardım edildi ama kuşatmada tutmadı: fetih 1453'te oldu (Siege.resolve)
	if GameState.flags.get("byz_reasserted", false):
		return "one_evening"
	if W == "W7" and not fixed:
		return "sultans_table"
	if W == "W6" and not fixed:
		return "envoy_to_venice"
	if W == "W8" and not fixed:      # düzeltilmiş W8'de şapkalı adam yok: fixed_mostly'ye düşer
		return "bureau_founding"
	if W == "W13" and not fixed:
		return "tunnel_truce"
	if W == "W5B" and not fixed:
		return "big_bang"
	if W == "W5" and not fixed:
		return "master_gunner"
	if N == "N4":
		return "time_repair"
	if N == "N3":
		return "new_model"
	if H == "H2":
		return "sealed_garage"
	if pyjama:
		return "pyjama_rescue"
	# Dünya değişti (Leblebipolis ya da Tavuk Sigorta) ve düzeltilmedi: kimse fark etmez
	if W in ["W2", "W3"] and not fixed:
		return "nobody_noticed"
	# Kuşatmada kimseyi bırakmadı: tanığın iki tarafının kendi finali (Bölüm 17, 22/24, 27)
	if eaves_child(GameState.chapter_outcomes):
		return "eaves_child"
	if water_bearer(GameState.chapter_outcomes):
		return "water_bearer"
	if N == "N2":
		return "off_the_books"
	if fixed:
		return "fixed_mostly"
	return "ordinary_monday"


## Bizans tarafı: üç denizciyi sudan çekti (17.1), seldeki çocuğu saçağa aldı (24.1), Galata'da insanlara "kal" dedi (27.1).
static func eaves_child(o: Dictionary) -> bool:
	return o.get(17, "") == "17.1" and o.get(24, "") == "24.1" and o.get(27, "") == "27.1"


## Osmanlı tarafı: kadırganın yangınını kova zinciriyle çabuk söndürdü (17O.1), yanan kuleden marangozları indirdi
## (22O.1), kanlı ay gecesi üç ateşin başındaki askerleri Kadri'nin çorbasıyla yatıştırdı (24O.1).
static func water_bearer(o: Dictionary) -> bool:
	return o.get(17, "") == "17O.1" and o.get(22, "") == "22O.1" and o.get(24, "") == "24O.1"


# ================================================================ sahneler

func _run() -> void:
	hud.set_fade(1.0)
	_bolum_karti = true
	# "Evlât servise yetişti" ancak oyuncu servise bindikten sonra söylenir (daha cadde oynanmadan bitmiş duyuruluyordu)
	_garaj_sonra = T != "T3" and _garaj_sozu() in ["D15_G_H1", "D15_G_T4_ARREST"]
	if not _garaj_sonra:
		await _scene_garage()
	await _scene_nihat()
	if T == "T3":
		await _scene_1977()
	else:
		await _scene_monday()
	if not _masada:      # Tolga ofisindeyse kâğıtları kendi masasında açtı
		for k: Array in _kagitlar():
			await _paper(k[0], 9.0, k[1])
	await _final_card()
	if not _rewinding:
		_finish()


func _cam(pos: Vector3, look: Vector3) -> void:
	player.global_position = pos
	player.face(look)


var _garaj_sonra := false


## Hikmet'in garajda söyleyeceği (final, dünya ve kaderlerden)
func _garaj_sozu() -> String:
	var key: String = {"two_neighbours": "D15_G_TWO", "time_repair": "D15_G_N4", "pyjama_rescue": "D15_G_PYJAMA", "eaves_child": "D15_G_EAVES",
		"water_bearer": "D15_G_WATER", "sealed_garage": "D15_G_H2"}.get(final_id, "D15_G_H1")
	if final_id == "empty_desk":      # Tolga 1453'te kaldı (pencere kaçtı): Hikmet telsiz başında bekliyor; W varyantları bu dünyada yok
		key = "D15_G_T2_BURO" if _t2_buro else "D15_G_T2"
	elif final_id == "one_evening":
		key = "D15_G_EVENING" if _wall_tape() else "D15_G_EVENING_PLAIN"
	if H == "H3" and final_id != "two_neighbours":
		key = "D15_G_H3"
	if key == "D15_G_H1" and W in ["W4", "W5", "W5B", "W6", "W7", "W8", "W13", "W10", "W11", "W12"] and not fixed:
		key = "D15_G_" + W
	key = _peas_key(key)
	# Tutuklu Tolga (11.1) Bekleme Salonu'ndan Büro'ya alındı (T4): pencere hiç açılmadı, "servise yetişti" denmez
	if key == "D15_G_H1" and T == "T4" and GameState.flags.get("tolga_arrested", false):
		key = "D15_G_T4_ARREST"
	return key


## 1. Hikmet'in garajı
func _scene_garage() -> void:
	hud.set_fade(1.0)
	await GameState.kurulum_perdesi_bekle(scene_file_path, "garaj")
	garage = Garage.new()
	add_child(garage)
	garage.spin = 0.0
	garage.gidenler_rafta_yok()      # Bölüm 13'teki gibi ("Eşyaların Akıbeti" ile çelişiyordu)
	var hikmet: Hikmet = null
	if H != "H3":
		hikmet = Hikmet.new()
		hikmet.position = Garage.HIKMET_POS
		add_child(hikmet)
		# Garajda taburesinde oturur (çay, radyo); "(Kalkar)" deyince ayağa kalkar
		Esya.tabure(garage, Garage.HIKMET_POS + Vector3(0, 0, -0.2))
		hikmet.rig.activity = "sit"
	_tea_table()          # H3: garaj boş, çay soğumuş (buharsız)
	_cam(Garage.SPAWN_POS + Vector3(0.4, 0.0, 0.4), Garage.PLATFORM_POS + Vector3(-0.6, 1.2, 0))
	var m := garage.get_node("Zamanator") as Node3D
	var key := _garaj_sozu()
	match final_id:
		"time_repair":
			var nihat := _nihat_person()
			nihat.position = Garage.HIKMET_POS + Vector3(1.2, 0, 0.3)
			add_child(nihat)
			_rep_nihat = nihat
			# Tabela kameranın baktığı arka duvarda (kapının üstünde, kameranın arkasında kalıyordu)
			if Esya.acik():
				Esya.levha(garage, Vector3(0, 2.75, -Garage.D / 2.0 + 0.053), 0.0, 2.3, 0.36, Color("20252e"))
			else:
				Props.box(garage, Vector3(2.2, 0.35, 0.05), Vector3(0, 2.75, -Garage.D / 2.0 + 0.05), Color("20252e"))
			Props.label(garage, "HİKMET & NİHAT · ZAMAN TAMİR SERVİSİ", Vector3(0, 2.75, -Garage.D / 2.0 + 0.08), 30, Color("ffc98a"), Vector3.ZERO, 2.1)
		"pyjama_rescue":
			var t := _tolga_person(true)
			t.position = Garage.HIKMET_POS + Vector3(1.0, 0, 0.6)
			add_child(t)
		"sealed_garage":
			m.visible = false
			garage.panel_node.visible = false         # makineyle birlikte paneli ve ışığı da götürdüler
			garage.machine_light.light_energy = 0.0
			Props.label(garage, "ZAMANATÖR 3001", Garage.PLATFORM_POS + Vector3(0, 0.05, 0), 36, Color("6ff2c8"), Vector3(-90, 0, 0), 1.4)
	if H == "H2" and final_id != "sealed_garage":      # makineyi 3'te götürmüşlerdi (kart "makine elinde" diyor, garajda da duruyordu)
		m.visible = false
		garage.panel_node.visible = false
		garage.machine_light.visible = false
	if T == "T3":
		garage.panel_screen.text = "1977"         # "Panel hâlâ 1977 diyor" ("----" yazıyordu)
		# Boş çerçevede 1977 düğününün fotoğrafı: başta mendilli genç Hikmet, kuyrukta fesli biri (Bölüm 13)
		garage.frame_inner.visible = false
		Props.picture(garage, "res://assets/art/posters/wedding_1977.svg", 0.72, Vector3(-2.6, 1.9, -Garage.D / 2 + 0.06))
	if W == "W4" and not fixed:
		# Duvarda: Fatih'in, makineyi elinde tutarken yapılmış portresi
		var fp := Vector3(-Garage.W / 2.0 + 0.06, 1.8, -1.0)
		const FATIH_TABLO := "res://assets/art/desen/fatih_portre.webp"
		if Esya.acik() and ResourceLoader.exists(FATIH_TABLO):
			# Elinde makinenin çarkı, yağlıboya; arka duvarda boş çerçevenin solunda (alet panosunun içine asılıydı)
			fp = Vector3(-3.55, 1.86, -Garage.D / 2.0 + 0.012)
			Esya.portre(garage, fp, 0.0, 0, FATIH_TABLO, 1.35)
		else:
			Props.box(garage, Vector3(0.05, 1.1, 0.85), fp, Color("d8b040"))
			Props.box(garage, Vector3(0.06, 0.95, 0.7), fp + Vector3(0.01, 0, 0), Color("6a1418"))
			Props.ball(garage, 0.16, fp + Vector3(0.05, 0.25, 0), Color("f4f1ea"), Vector3(0.3, 1, 1), 8)
			Props.box(garage, Vector3(0.02, 0.35, 0.3), fp + Vector3(0.05, -0.15, 0), Color("c8323a"))
		if key.begins_with("D15_G_W4") and hikmet:
			hikmet.look_target = null
			hikmet.face_toward(fp)            # "(Duvardaki portreye bakar)"
	if GameState.flags.get("sinerji_2026", false):
		# Sinerji eklentisi: hangi final olursa olsun garajda bir tavuk
		var ch := Chicken.new()
		ch.position = Garage.HIKMET_POS + Vector3(0.9, 0, 0.9)
		add_child(ch)
	if key in ["D15_G_H1", "D15_G_T4_ARREST"] and W == "W1":
		if Esya.acik():      # 1453'ten kalan mor kaftan, rafın ön direğindeki çivide asılı (rafın içine gömülü mor levhaydı)
			Esya.Koridor.kiyafetler(garage, [{"yer": Vector3(3.27, 1.93, 1.70), "yaw": -PI * 0.5 + 0.12, "renk": Color("6a2f78"), "faz": 1.4,
				"boy": 1.22, "etek": 0.24, "sus": Color("c9a24a"), "kusak": Color("c9a24a")}])
		else:
			Props.box(garage, Vector3(0.05, 1.3, 0.5), Vector3(Garage.W / 2.0 - 0.3, 1.2, 1.4), Color("7a3a8a"))
	# "Radyo açık" ve "Radyoda ne çalıyor?": raftaki radyo gerçekten çalar (şarkı sorudan sonra başlıyordu, boş garaj sessizdi)
	var radyo: AudioStreamPlayer3D = null
	if key in ["D15_G_H3", "D15_G_TWO", "D15_G_PYJAMA"]:
		Audio.music("", 0.8)
		radyo = _radyo()
	if key == "D15_G_N4" and hikmet and is_instance_valid(_rep_nihat):
		hikmet.rig.activity = ""          # çayı ayakta sunar (bardak elinden çıkınca tek karede tabureye oturuyordu)
		hikmet.rig.hold_item(_tea_glass(), false, false)   # "Nihat Bey, çayınız": bardak perde açılırken Hikmet'in elinde
	await GameState.kurulum_perdesi_kapat()
	await _title("UI_CH15_S1")      # kart kurulumdan sonra: önceyken ardından ikinci bir "Yükleniyor" çıkıyordu
	await hud.fade_to(0.0, 0.8)
	if T == "T3" and hikmet:
		await _garage_1977(hikmet)
	elif key in ["D15_G_H3", "D15_G_TWO"]:
		# Garaj boş (Hikmet 1453'te): parantez içi betimleme, Hikmet'in adıyla değil
		await _stage(key)
	else:
		if hikmet:
			hikmet.talking = true
			if key in ["D15_G_H1", "D15_G_T4_ARREST"]:
				hikmet.emote("stir_cup")
			elif key == "D15_G_N4" and is_instance_valid(_rep_nihat):
				hikmet.look_target = _rep_nihat
			elif key == "D15_G_W6":
				hikmet.rig.hold_item(_kartpostal(), true, false)   # arkasını okuduğu kartpostal elinde
			elif key == "D15_G_W8":
				hikmet.rig.hold_item(_buro_karti(), true, false)
		if T in ["T1", "T4"] and not _garaj_sonra:
			await _gezerken("SPK_HIKMET", key)      # Tolga evde: Hikmet'i dinlerken garajda gezer (açılış donuktu)
		else:
			await _uzaktan("SPK_HIKMET", key)       # servise binmiş Tolga burada değil: Hikmet yanındakine "servise yetişti" diyordu
		if hikmet:
			hikmet.talking = false
			if key in ["D15_G_W6", "D15_G_W8"]:
				hikmet.rig.release_item()
			if key == "D15_G_N4" and is_instance_valid(_rep_nihat):
				# Çay elden ele Nihat'a geçer (bardak Hikmet'in elinden siliniyor, havadan geliyordu)
				await _rep_nihat.receive_from(hikmet, _tea_glass(), false, false)
				await _wait(0.8)
	if final_id == "pyjama_rescue":
		await hud.say("SPK_TOLGA", "D15_G_PYJAMA_T")
		if hikmet:
			hikmet.rig.activity = ""                  # "(Kalkar)": oturmaya devam ediyordu
		# Radyoda o düğünün şarkısı (Bölüm 13'teki klarnet): kalkarken sesini açar
		if radyo:
			create_tween().tween_property(radyo, "volume_db", -7.0, 1.6)
		await hud.say("SPK_HIKMET", "D15_G_PYJAMA_2")
		if hikmet:
			hikmet.rig.activity = "halay"             # "ilk kez dans ediyor" (yalnız gövdesi sallanıyordu)
			hikmet.rig.halay_bpm = 88.0
			await _wait(2.6)
			hikmet.rig.activity = ""
	if radyo:
		create_tween().tween_property(radyo, "volume_db", -50.0, 0.6)
	await hud.fade_to(1.0, 0.6)
	garage.queue_free()
	garage = null
	if hikmet:
		hikmet.queue_free()
	for c in get_children():
		if c is Person or c is Chicken:
			c.queue_free()


## Raftaki radyo: 1977 düğününün şarkısı, kısık
func _radyo() -> AudioStreamPlayer3D:
	var r := AudioStreamPlayer3D.new()
	r.stream = Audio._music_stream("wedding_1977")
	r.bus = "Music"
	r.volume_db = -19.0
	r.unit_size = 9.0
	garage.add_child(r)
	r.position = Vector3(3.54, 2.2, 0.8)
	r.play()
	return r


## Venedik'ten kartpostal: okuyana arkası (yazı, pul, damga), karşıdakine resmi (kanal, saraylar, gondol)
func _kartpostal() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.150, 0.105, 0.002), Vector3.ZERO, Color("f3ead2"))
	for k in 4:
		Props.box(n, Vector3(0.062 - 0.012 * (k % 2), 0.003, 0.0006), Vector3(-0.034, 0.026 - k * 0.014, 0.0013), Color("2a3a6a"))
		Props.box(n, Vector3(0.050, 0.0016, 0.0006), Vector3(0.040, -0.002 - k * 0.012, 0.0013), Color("8a8676"))
	Props.box(n, Vector3(0.001, 0.085, 0.0006), Vector3(0.006, 0, 0.0013), Color("8a8676"))
	Props.box(n, Vector3(0.022, 0.027, 0.0006), Vector3(0.056, 0.032, 0.0013), Color("a8382c"))
	Props.cyl(n, 0.013, 0.0004, Vector3(0.036, 0.030, 0.0016), Color("3a3a44"), Vector3(90, 0, 0), 18)
	Props.box(n, Vector3(0.138, 0.046, 0.0006), Vector3(0, 0.0235, -0.0013), Color("9fc6dc"))
	Props.box(n, Vector3(0.138, 0.044, 0.0006), Vector3(0, -0.0225, -0.0013), Color("3f8a8c"))
	for k in 6:
		var h: float = [0.026, 0.034, 0.022, 0.030, 0.038, 0.024][k]
		var x := -0.058 + k * 0.0232
		Props.box(n, Vector3(0.0222, h, 0.0008), Vector3(x, h * 0.5, -0.0017), [Color("d98a5a"), Color("e8c88a"), Color("c8684a"), Color("ead9b8"), Color("d07a52"), Color("e0b070")][k])
		for q in 2:
			Props.box(n, Vector3(0.0040, 0.0078, 0.0004), Vector3(x - 0.005 + q * 0.010, h * 0.55, -0.0022), Color("4a3a34"))
	Props.box(n, Vector3(0.056, 0.0044, 0.0008), Vector3(0.012, -0.026, -0.0018), Color("1c1a1e"))
	for sx: float in [-1.0, 1.0]:
		Props.box(n, Vector3(0.0034, 0.0130, 0.0008), Vector3(0.012 + sx * 0.0285, -0.0215, -0.0018), Color("1c1a1e"), Vector3(0, 0, sx * -24.0))
	Props.box(n, Vector3(0.0045, 0.0150, 0.0008), Vector3(0.026, -0.0165, -0.0018), Color("f0ece4"))
	Props.box(n, Vector3(0.0055, 0.0045, 0.0008), Vector3(0.026, -0.0075, -0.0018), Color("c22e28"))      # kırmızı şapkalı biri
	Props.strip_outlines(n)
	return n


## Büro'nun kartviziti ("Kuruluş: 1453")
func _buro_karti() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.095, 0.058, 0.002), Vector3.ZERO, Color("f7f3ea"))
	for sz: float in [-1.0, 1.0]:
		Props.box(n, Vector3(0.095, 0.009, 0.0008), Vector3(0, 0.0215, sz * 0.0011), Color("2a4a8a"))
		Props.label(n, "ZAMAN BÜROSU", Vector3(0, 0.004, sz * 0.0016), 32, Color("2a2a30"), Vector3(0, 0 if sz > 0.0 else 180, 0), 0.074)
		Props.label(n, "Kuruluş: 1453", Vector3(0, -0.012, sz * 0.0016), 32, Color("5a5a64"), Vector3(0, 0 if sz > 0.0 else 180, 0), 0.050)
	Props.strip_outlines(n)
	return n


## 2. Nihat'ın masası
func _scene_nihat() -> void:
	hud.set_fade(1.0)
	await GameState.kurulum_perdesi_bekle(scene_file_path, "buro")
	bureau = Bureau.new()
	add_child(bureau)
	Audio.music("bureau", 1.0)
	Audio.ambience("fluorescent")         # Büro'nun floresanı (dış şehir ortamı çalıyordu)
	var nihat: Person = null
	if N != "N4":
		nihat = _nihat_person()
		# Masasında, sandalyesinde oturur (masanın içinde ayakta durmasın)
		nihat.position = Vector3(0.0, 0, 5.2)
		nihat.rotation.y = PI
		nihat.set_meta("no_unclip", true)
		add_child(nihat)
		nihat.set_activity("sit")
		_makam_koltugu(nihat.position)
	_desk_files()
	if N == "N4" and bureau.mufide:
		# İstifada boş masanın başında Saniye konuşur: kadrajda (kapıda, kameranın arkasındaydı)
		bureau.mufide.position = Vector3(1.35, 0, 3.6)
		bureau.mufide.face_toward(Vector3(-0.4, 0, 2.6))     # masanın yanında, yarı kameraya dönük (masa görünsün)
	_cam(Vector3(0.9, 0.0, 1.8), Vector3(0, 1.3, 4.6))
	await GameState.kurulum_perdesi_kapat()
	await _title("UI_CH15_S2")
	await hud.fade_to(0.0, 0.8)
	var key: String = {"N1": "D15_N_N1", "N2": "D15_N_N2", "N3": "D15_N_N3", "N4": "D15_N_N4"}[N]
	if T == "T4":
		key = "D15_N_T4"
	if nihat:
		nihat.talking = true
		if N == "N1":
			nihat.stamp()
	var muf: Person = bureau.mufide if N == "N4" else null
	if muf:
		muf.talking = true
		muf.emote("point")                 # "(Masa boş. Rozet masada.)": masayı gösterir
	if T == "T4":
		await _gezerken("SPK_NIHAT" if N != "N4" else "SPK_MUFIDE", key)
	else:
		await _uzaktan("SPK_NIHAT" if N != "N4" else "SPK_MUFIDE", key)      # yalnız gece mesaisine alınan Tolga (T4) Büro'dadır
	if nihat:
		nihat.talking = false
	if muf:
		muf.talking = false
	if T == "T3" and nihat:
		# Masaya yeni bir dosya düşer: aynı fes, başka bir yıl
		var fp := Vector3(0.05, 0.83, 3.98)
		if GameState.autotest:
			player.global_position = Vector3(0.5, 0.0, 2.75)
		else:
			create_tween().tween_property(player, "global_position", Vector3(0.5, 0.0, 2.75), 0.6).set_trans(Tween.TRANS_SINE)      # masaya eğilir: dosya uzaktan seçilmiyordu
			await Stage.oyuncu_don(player, Vector3(0.05, 0.74, 4.0), 0.6)      # dosya konuşma kutusunun üstünde kalsın
		var yeni := Node3D.new()
		bureau.add_child(yeni)
		yeni.position = fp + Vector3(0, 1.6, 0)      # kadrajın üstünden iner
		yeni.rotation.x = 0.16
		Esya.dosya(yeni, Vector3(0, -0.008, 0), -8.0)
		Props.label(yeni, "VAKA 1977-T", Vector3(0, 0.012, 0.04), 30, Color("3a2a18"), Vector3(-90, 180 - 8, 0), 0.3)
		Props.label(yeni, "HALAY", Vector3(0, 0.013, -0.06), 34, Color("c8262f"), Vector3(-90, 180 + 10, 0), 0.2)
		var dus := create_tween().set_parallel()
		dus.tween_property(yeni, "position", fp, 0.03 if GameState.autotest else 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		dus.tween_property(yeni, "rotation:x", 0.0, 0.03 if GameState.autotest else 0.55)
		await dus.finished
		Audio.sfx("paper_tear", -16.0, 1.6)
		nihat.look_target = null
		nihat.talking = true
		await hud.say("SPK_NIHAT", "D15_N_T3")
		nihat.talking = false
	await hud.fade_to(1.0, 0.6)
	# Ağaçtan hemen çıkar: Pazartesi sahnesi aynı karede kurulunca katıları bekleme salonunun figürleriyle üst üste
	# biniyordu (queue_free kare sonunda siler; VISAUDIT insolid Hitler, 0.99.97)
	remove_child(bureau)
	bureau.queue_free()
	bureau = null
	if nihat:
		nihat.queue_free()


## 3. Servis ve ofis
func _scene_monday() -> void:
	await _title("UI_CH15_S3")
	await GameState.kurulum_perdesi_bekle(scene_file_path, "pazartesi")
	_pazartesi_kur()
	# Durak
	_cam(Monday.STOP + Vector3(1.5, 0.13, 6.0), Monday.STOP + Vector3(2.5, 2.4, -4.2))
	if N == "N3":
		_eski_nihat = _nihat_person()
		_eski_nihat.position = Monday.STOP + Vector3(-7.4, 0.13, -2.4)      # W8'in fötrlüsü ve gazete okuyan yolcuyla iç içe durmasın
		add_child(_eski_nihat)
		_eski_nihat.rotation.y = 0.0
		# Telefonlu ve gazeteli iki yolcu durağın öbür yanında bekler: duraktan bakınca iki Nihat'ın önünü kapatıyorlardı
		for p in monday.get_children():
			if p is Person and p.position.z > -2.6 and p.position.x > Monday.STOP.x - 5.0 and p.position.x < Monday.STOP.x - 2.4:
				p.position.x += 7.4
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 0.8)
	Audio.voice_space("outdoor")          # durak dışarıda (ofisin oda yankısı vardı)
	Audio.ambience("city_2026")           # Büro'nun floresan uğultusu ve müziği caddede de sürüyordu
	Audio.music("theme", 1.5)
	if T == "T2":
		Audio.sfx_at("motor", monday.bus, 0.0)       # servisin motoru (otobüs sessizdi)
		var tw := create_tween()
		# Kamera gelen servise döner (otobüs kadrajın ~70° dışında kalıyordu)
		player.face(Monday.STOP + Vector3(-6.0, 1.6, 0.6))
		tw.tween_property(monday.bus, "position", SERVIS_YERI, 3.4 if not GameState.autotest else 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished
		if not fixed and W != "W1":
			# Tolga yok: gazete standının manşetine bakılır
			_cam(Monday.STOP + Vector3(-5.4, 0.13, -1.1), Monday.STOP + Vector3(-6.2, 1.35, -3.25))
			await _manset()
			_cam(Monday.STOP + Vector3(1.5, 0.13, 6.0), Monday.STOP + Vector3(-4.0, 1.8, -1.0))      # servis ve durak birlikte
		await _stage("D15_S_T2")      # betimleme: şoförün adı yok (Tolga yok, kimse binmedi)
		# "Şoför omuz silkti ve gitti": servis gerçekten kalkar (durakta kalıyordu)
		var go := create_tween()
		go.tween_property(monday.bus, "position", monday.bus.position + Vector3(-14.0, 0, 0), 0.05 if (GameState.autotest and not GameState.pace) else 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		Audio.sfx_at("motor", monday.bus, 0.0)
		await go.finished
	else:
		await _durakta()
	if N == "N3":
		await _iki_nihat()
	if T != "T2":
		await _servise_bin()
	await hud.fade_to(1.0, 0.6)
	if _garaj_sonra:
		# Servis gitti: şimdi Hikmet'in garajı (iki yer aynı noktada kurulur, cadde kalkar; sonra ofis yeniden kurulur)
		remove_child(monday)
		monday.queue_free()
		monday = null
		if is_instance_valid(_eski_nihat):
			_eski_nihat.queue_free()
		Audio.voice_space("room")
		Audio.ambience("")
		await _scene_garage()
		await _title("UI_CH15_S3_OFIS")
		await GameState.kurulum_perdesi_bekle(scene_file_path, "ofis")
		_pazartesi_kur()
		await GameState.kurulum_perdesi_kapat()
	# Ofis
	Audio.voice_space("room")
	Audio.ambience("fluorescent")
	if T == "T2":
		_cam(Monday.TOLGA_DESK + Vector3(2.5, 0.0, 3.0), Monday.TOLGA_DESK + Vector3(0, 0.9, 0))
		await hud.fade_to(0.0, 0.8)
		await _wait(1.2)                      # boş masa görünür; sonra konuşan müdüre dönülür (kameranın arkasındaydı)
		player.face(monday.manager.global_position + Vector3(0, 1.4, 0))
		monday.manager.talking = true
		await hud.say("SPK_MANAGER", "D15_O_T2")
		monday.manager.talking = false
		if H == "H3":
			await hud.fade_to(1.0, 0.6)
			await _atolye_1453()
	else:
		await _toplanti()
		await _masama()
		if _masada:
			return      # final kartı ofisin üstünde açılır
	await hud.fade_to(1.0, 0.6)


func _pazartesi_kur() -> void:
	monday = Monday.new(W, fixed)
	monday.final_id = final_id
	monday.wall_tape = _wall_tape()
	add_child(monday)


## Pazartesi toplantısı: Tolga ofise girer, masaya kendisi yürür; iş arkadaşlarının lafı o yürürken geçer
func _toplanti() -> void:
	player.global_position = Monday.OFFICE + Vector3(-7.6, 0.05, 0.4)      # masa sıralarının arasındaki koridor
	player.face(Monday.MEET + Vector3(0, 1.3, 0))
	player.gravity_on = true
	await hud.fade_to(0.0, 0.8)
	hud.marker_in_cinematic = true
	_free_walk(true)
	var laf: Array = []
	if W in ["W6", "W10", "W11", "W12"] and not fixed:
		# Takvim değişti; ofiste kimse şaşırmıyor
		laf = [["SPK_COWORKER_A", "D15_O_%s_A" % W], ["SPK_COWORKER_B", "D15_O_%s_B" % W]]
	elif final_id in ["one_evening", "eaves_child", "water_bearer"]:
		# Kuşatmanın izi: ofiste biri anlatır, Tolga kulaklıklıdır
		var k: String = {"one_evening": "EVENING", "eaves_child": "EAVES", "water_bearer": "WATER"}[final_id]
		laf = [["SPK_COWORKER_A", "D15_O_EVENING_A_PLAIN" if k == "EVENING" and not _wall_tape() else "D15_O_%s_A" % k], ["SPK_COWORKER_B", "D15_O_%s_B" % k]]
	if not laf.is_empty():
		hud.soz_akisi(laf)
	await _yere_git("UI_OBJ15_MEET", Monday.MEET_CAM, 1.5)
	await _yanas(Monday.MEET_CAM, monday.manager.global_position + Vector3(0, 1.45, 0), 0.5)
	await _say("SPK_MANAGER", "D15_O_Q", monday.manager)
	for c in monday.colleagues:
		c.look_target = player          # herkes Tolga'ya döner
	if GameState.flags.get("honest_with_sultan", false):
		await hud.say("SPK_TOLGA", "D15_O_IDK")
		await _wait(1.2)
		await _say("SPK_MANAGER", "D15_O_IDK_2", monday.manager)
	else:
		await hud.say("SPK_TOLGA", "D15_O_DOCS")
		await _say("SPK_MANAGER", "D15_O_DOCS_2", monday.manager)
	for c in monday.colleagues:
		c.look_target = monday.manager
	if T == "T4":
		await hud.say("SPK_TOLGA", "D15_O_T4")
	# Bölüm 23: elçi İsmail'e verilen kartvizit (ismail_card) beş yüz yıl sonra Sinop'ta bir yazmanın arasından çıkar
	if GameState.flags.get("ismail_card", false):
		_card_found = true
		await Stage.oyuncu_don(player, monday.colleagues[2].global_position + Vector3(0, 1.15, 0), 0.5)
		await hud.say("SPK_COWORKER_B", "D15_O_CARD")
		await hud.say("SPK_TOLGA", "D15_O_CARD_T")
		await Stage.oyuncu_don(player, monday.manager.global_position + Vector3(0, 1.45, 0), 0.5)
	await _siege_question()


var _masada := false      # kâğıtlar Tolga'nın masasında açıldı


## Kendi masası: Tolga yürüyerek döner, çantasından bir hatıra koyar, Büro'nun bıraktığı dosyayı açıp kâğıtları okur
## (eşya, hasar ve kişi kâğıtları kara ekranda art arda geliyordu)
func _masama() -> void:
	var l := _hatira_listesi()
	if l.is_empty() and _kagitlar(false).is_empty():
		return
	_masada = true
	var dosya := Monday.TOLGA_DESK + Vector3(-0.42, 0.768, 0.10)
	Esya.dosya(monday, dosya, 7.0, 0.34, 0.25, Color("d8b878"))
	var yer := Monday.TOLGA_DESK + Vector3(0.62, 0.0, 0.72)
	_free_walk(true)
	await _yere_git("UI_OBJ15_DESK", yer, 1.0)
	if not l.is_empty():
		await _hatira(l, yer)
	var kagit := _kagitlar()
	if kagit.is_empty():
		return
	var kutu := Props.interactable(monday, "dosya", Vector3(0.75, 0.34, 0.6), dosya + Vector3(0, 0.1, 0))
	await _yanas(Monday.TOLGA_DESK + Vector3(-0.1, 0.0, 0.82), dosya)
	for i in kagit.size():
		_free_walk(true)
		hud.set_objective(tr("UI_OBJ15_KAGIT"), dosya + Vector3(0, 0.22, 0))
		await _wait_interact("dosya", "UI_PROMPT15_KAGIT" if i == 0 else "UI_PROMPT15_SAYFA", yer)
		hud.set_objective("")
		_free_walk(false)
		Audio.sfx("newspaper", -14.0, 1.3)
		await _paper(kagit[i][0], 9.0, kagit[i][1])
	kutu.queue_free()
	hud.marker_in_cinematic = false


## Oyuncu birkaç adımda bir yere yanaşır, bakışı döner (kesme yerine)
func _yanas(yer: Vector3, bak: Vector3, t := 0.6) -> void:
	yer.y = player.global_position.y
	if Stage.fast():
		player.global_position = yer
		player.face(bak)
		return
	var tw := player.create_tween()
	tw.tween_property(player, "global_position", yer, clampf(player.global_position.distance_to(yer) / 2.2, 0.15, 0.7)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await Stage.oyuncu_don(player, bak, t)


## İki Komşu: söz 1453'te geçer, orada görülür (2026 ofisinde müdürün yüzüne bakarken çalıyordu). Urban'ın döküm ocağının önü;
## Hikmet sakladığı bandı (yoksa çayı) çıkarır
func _atolye_1453() -> void:
	await _title("UI_CH15_ATOLYE")
	await GameState.kurulum_perdesi_bekle(scene_file_path, "atolye")
	remove_child(monday)
	monday.queue_free()
	monday = null
	var gun := CampDay.new()
	# Kamera burada hiç oynamaz: arkada kalan sur, şehir ve Haliç kurulmaz (bu kısacık kare için oyuncu iki dakika bekliyordu)
	gun.kadraj = Kadraj.kur(Vector3(-4.75, 0, -18.75), Vector3(-5.75, 0, -21.12), {"aci": 90.0, "uzak": 600.0})
	add_child(gun)
	if gun.ring_node:
		gun.ring_node.queue_free()
	gun.goat.chase = null
	var yer := func(x: float, z: float) -> Vector3: return Vector3(x, CampDay.height(x, z), z)
	hud.kilik_dolapta = false      # 1453: kaftanı ve fesi üstünde
	var tolga := player._me_person(1 if GameState.flags.get("fez", true) else 0)
	tolga.set_meta("no_chat", true)
	tolga.position = yer.call(-6.35, -20.9)
	add_child(tolga)
	var hk := Hikmet.new()
	hk.position = yer.call(-5.15, -21.35)
	add_child(hk)
	tolga.face_toward(hk.position)
	hk.face_toward(tolga.position)
	tolga.look_target = hk
	hk.look_target = tolga
	_cam(yer.call(-4.75, -18.75), (tolga.position + hk.position) * 0.5 + Vector3(0, 1.22, 0))
	player.bakis_sinirla(20.0)
	Audio.voice_space("outdoor")
	Audio.ambience("crowd_camp")
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 0.8)
	await _wait(0.6)
	var bant: bool = "tape" in GameState.bag
	var key := "D15_O_T2_1453" if bant else "D15_O_T2_1453_TEA"
	tolga.emote("shrug")
	# "Bitmedi evlât, ben sakladım": sözün ikinci yarısında elinde
	get_tree().create_timer(_voice_len(key, 4.0) * 0.5, false).timeout.connect(func() -> void:
		if is_instance_valid(hk):
			hk.rig.hold_item(Handover.item_model("tape") if bant else _tea_glass(), false, false))
	await hud.say("SPK_TOLGA", key)
	hk.emote("laugh")
	await _wait(2.0)
	player.bakis_sinirla(0.0)


const SERVIS_YERI := Monday.STOP + Vector3(-9.5, 0, 0.45)
var _cadde := false           # oyuncu caddede serbest


func _process(_delta: float) -> void:
	if _cadde and not player.frozen:      # iki kaldırım ve yol arası; caddenin ucuna yürünmez
		var p := player.global_position
		player.global_position = Vector3(clampf(p.x, -14.5, 8.5), p.y, clampf(p.z, -4.8, 7.6))


## Pazartesi sabahı oyuncunun elinde (baştan sona kamera izleniyordu): karşı kaldırımdan durağa geçer, değişen şehre bakar,
## servis gelir, standda manşeti okur
func _durakta() -> void:
	var durak := Monday.STOP + Vector3(-2.0, 0.13, -1.5)
	player.gravity_on = true
	hud.marker_in_cinematic = true
	hud.marker.hide_near = 1.4
	_cadde = true
	_free_walk(true)
	hud.set_objective(tr("UI_OBJ15_STOP"), durak + Vector3(0, 1.7, 0))
	await _wait_near(durak, 1.7, Vector3.INF, -1.2)      # kaldırıma çıkmış olmalı: servis yoldaki oyuncunun üstünden geçiyordu
	if _servis_gec:
		monday.bus.visible = false      # servis kaçmış: durakta kimse yok, cadde boş
		hud.set_objective("")
		await _wait(1.2)
	else:
		# Servis yanaşırken kaldırımda durulur, etrafa bakılır
		hud.set_objective("")          # "Servise bin" servis durunca, kapısı açılabilirken çıkar
		player.pinned = true
		Stage.oyuncu_don(player, Vector3(16.0, 1.3, 0.45), 0.6)      # geldiği yöne bakar
		Audio.sfx_at("motor", monday.bus, 0.0)       # servisin motoru
		var tw := create_tween()
		tw.tween_property(monday.bus, "position", SERVIS_YERI, 3.4 if not GameState.autotest else 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished
		player.pinned = false
	if (not fixed and W != "W1") or _servis_gec:
		var stand := Monday.STOP + Vector3(-6.2, 0, -3.6)
		var kutu := Props.interactable(monday, "manset", Vector3(1.6, 1.8, 0.9), stand + Vector3(0, 1.0, 0.1))
		hud.set_objective(tr("UI_OBJ15_NEWS"), stand + Vector3(0, 1.95, 0.1))
		await _wait_interact("manset", "UI_PROMPT15_NEWS", stand + Vector3(0.2, 0, 1.6))
		kutu.queue_free()
		hud.set_objective("")
		_free_walk(false)
		player.face(stand + Vector3(0, 1.45, 0.1))
		await _manset()
		_free_walk(true)
	var sk := _peas_key("D15_S_" + ({"W2": "W2", "W3": "W3", "W4": "W4", "W5": "W5", "W5B": "W5B", "W6": "W6", "W7": "W7", "W8": "W8", "W13": "W13", "W10": "W10", "W11": "W11", "W12": "W12"}.get(W, "W1") if not fixed else "FIXED"))
	if _servis_gec and sk in ["D15_S_W1", "D15_S_FIXED", "D15_S_W4"]:
		pass                      # "Servis. 07:30. Dakik." denmez: servis gelmedi
	elif tr(sk).begins_with("("):
		if monday.sapkali:        # selam gerçekten verilir ve görülür: Tolga adama döner, sonra omzunun üstünden arkasına bakar
			_free_walk(false)
			monday.sapkali.face_toward(player.global_position)
			await Stage.oyuncu_don(player, monday.sapkali.global_position + Vector3(0, 1.45, 0), 0.5)
			monday.sapkali.emote("hat")
			_arkaya_bak(1.7)
		await _stage(sk)          # yalnız sahne notu (W8): Tolga'nın balonunda mırıltıyla okunuyordu
		_arka_iptal = true        # yazıyı erken geçen oyuncunun bakışı yürürken geriye çevrilmesin
		if _arka_tw and _arka_tw.is_running():
			_arka_tw.kill()
		if monday.sapkali:
			_free_walk(true)
	elif fixed:
		# "...Şu tabela hariç": sözle birlikte tabelaya bakılır
		_free_walk(false)
		hud.soz_akisi([["SPK_TOLGA", sk]])
		await Stage.oyuncu_don(player, Monday.STOP + Vector3(-5.0, 2.1, -1.56), 0.5)
		await _wait(2.0)
		_free_walk(true)
	else:
		hud.soz_akisi([["SPK_TOLGA", sk]])      # servise yürürken söylenir


var _eski_nihat: Person


## Yeni Nihat büfenin arkasından çıkıp eskisinin önünden geçer; durur, birbirlerine bakarlar, yoluna gider. Oyuncu bu an onlara bakar
## (yazı "yanından geçer" derken bakılan yerde kimse yoktu, yenisi de göz önünde beliriyordu)
func _iki_nihat() -> void:
	var g := Monday.STOP + Vector3(0, 0.13, 0)
	var hiz := 0.02 if Stage.fast() else 1.0
	await hud.soz_bitsin()
	hud.set_objective("")
	if T != "T2":
		_free_walk(false)
		await Stage.oyuncu_don(player, _eski_nihat.global_position + Vector3(0.0, 0.1, 0.4), 0.6)      # bakış ayak hizasına iner: başları ekranın ortasındaki yazının üstünde kalır
	var nu := _nihat_person()
	nu.position = g + Vector3(-11.1, 0, -5.0)
	nu.set_meta("no_yield", true)
	monday.add_child(nu)      # caddeyle birlikte kalkar: garaj aynı noktada kurulunca içinden yürüyüp duvardan çıkıyordu
	var yol: Array[Vector3] = [Vector3(-10.95, 0, -1.7), Vector3(-7.3, 0, -1.45)]
	var tw := create_tween()
	var son := nu.position
	for p: Vector3 in yol:
		tw.tween_callback(nu.face_toward.bind(g + p))
		tw.tween_property(nu, "position", g + p, son.distance_to(g + p) / 1.65 * hiz)
		son = g + p
	tw.tween_callback(func() -> void:
		nu.look_target = _eski_nihat
		_eski_nihat.look_target = nu)
	tw.tween_interval(1.5 * hiz)
	await _stage("D15_S_N3")      # betimleme: yeni Nihat'ın adı yok, eski Nihat'ın değil
	if tw.is_running():
		await tw.finished
	nu.look_target = null
	nu.face_toward(g + Vector3(8.0, 0, -1.2))
	nu.create_tween().tween_property(nu, "position", g + Vector3(8.0, 0, -1.2), 9.3 * hiz)
	if T != "T2":
		_free_walk(true)


func _manset() -> void:
	Audio.sfx("newspaper", -6.0)
	await _wait(0.6)
	var paper := monday.news_texture()
	if paper != null:
		await hud.spin_newspaper(paper, 2.6)
	else:
		await _wait(1.4)


## Servise oyuncu kendisi biner; servis kaçtıysa işe yürür
func _servise_bin() -> void:
	_free_walk(true)
	if _servis_gec:
		var ote := Monday.STOP + Vector3(-13.2, 0.13, -2.2)
		hud.set_objective(tr("UI_OBJ15_WALK"), ote + Vector3(0, 1.6, 0))
		await _wait_near(ote, 1.6)
	else:
		# Kapı kaldırım yanında (servis PI dönük: dünya −z = yerel +z)
		var kutu := Props.interactable(monday.bus, "servis", Vector3(3.4, 2.0, 0.7), Vector3(0.4, 1.1, 1.0))
		hud.set_objective(tr("UI_OBJ15_BUS"), monday.bus, 1.9)
		await _wait_interact("servis", "UI_PROMPT15_BUS", SERVIS_YERI + Vector3(-0.4, 0.13, -1.7))
		kutu.queue_free()
		player.hand_gesture("reach")
		Audio.sfx("kapi_demir", 0.0)
		await _wait(0.35)
	hud.set_objective("")
	await hud.soz_bitsin()
	hud.marker_in_cinematic = false
	_free_walk(false)
	_cadde = false
	player.gravity_on = false


## Hatıra (ASCI 44, oynanış): finalde oyuncu çoğunlukla izleyiciydi. Tolga çantasında kalan eşyalardan birini masasına koyar (ya da
## çantada bırakır); eşya masada durur, final kartında adı geçer. Çanta boşsa atlanır.
var _hatira_ad := ""
var _hatira_soruldu := false      # Eşyaların Akıbeti seçime uyar (ItemFates.trace)

const HATIRA_BOY := {"cube": 0.075, "spare_fez": 0.2, "tezkire": 0.24, "thermos": 0.27, "cologne": 0.17, "chickpeas": 0.16, "book": 0.23,
	"lighter": 0.075, "tape": 0.12, "selfie": 0.3, "powerbank": 0.15, "guest_pass": 0.12}      # eşyanın gerçek uzun kenarı (m)

func _hatira_listesi() -> Array:
	var l: Array = []
	for id: String in GameState.bag:
		if l.size() < 3 and HATIRA_BOY.has(id):
			l.append(id)
	return l


func _hatira(l: Array, yer: Vector3) -> void:
	var masa := Monday.TOLGA_DESK + Vector3(0.4, 0.75, -0.08)      # ekranla kupa arasındaki boş yer
	await _yanas(yer, masa + Vector3(-0.05, 0.06, 0.0))
	var ops: Array = []
	for id: String in l:
		ops.append(Items.name_key(id))
	ops.append("UI_CH15_HATIRA_YOK")
	var c := await hud.choose(ops, 0.0, 0, "UI_CH15_HATIRA")
	_hatira_soruldu = true
	if c >= 0 and c < l.size():
		_hatira_ad = l[c]
		var n := Items.build(_hatira_ad)
		if _hatira_ad == "cube":
			# FATE26_CUBE_KEPT: "Tolga'nın masasında. Bir yüzü tamam"; kamera masaya yukarıdan bakar
			EsyaModel.kup_boya(n, EsyaModel.KUP_BIR_YUZ, EsyaModel.KUP_UST)
		add_child(n)
		n.global_position = Vector3.ZERO
		var kutu := AABB()
		var ilk := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			kutu = b if ilk else kutu.merge(b)
			ilk = false
		var k: float = float(HATIRA_BOY[_hatira_ad]) / maxf(maxf(kutu.size.x, kutu.size.y), maxf(kutu.size.z, 0.01))
		n.scale *= k
		var son := masa - Vector3(kutu.get_center().x, kutu.position.y, kutu.get_center().z) * k
		n.global_position = son + Vector3(0, 0.22, 0.1)
		var tw := create_tween()
		tw.tween_property(n, "global_position", son, 0.05 if GameState.autotest else 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Audio.sfx("land_pot", -14.0, 1.5)
		await _wait(1.4)


## Kuşatmaya tanıklık ettiyse: müdür bir tuhaflık sezer (Büro'da bir ay, burada bir gece)
func _siege_question() -> void:
	if not GameState.flags.get("siege_done", false):
		return
	monday.manager.talking = true
	await hud.say("SPK_MANAGER", "D26_MG_ASK")
	monday.manager.talking = false
	var c := await hud.choose(["UI_C26_HONEST", "UI_C26_INSURER", "UI_C26_SILENT"], 0.0, 0)
	# Dürüst cevap, tanığın gerçekten yaptıklarına göre: fetih ertelendiyse (W10–W12) tarihi değiştirdi; "sudan çektim"
	# yalnız denizciler sudan çekildiyse (17.1) doğrudur
	var honest := "D26_T_HONEST"
	if String(GameState.flags.get("world10", "")) in ["W10", "W11", "W12"]:
		honest = "D26_T_HONEST_CHANGED"
	elif GameState.chapter_outcomes.get(17, "") != "17.1":
		honest = "D26_T_HONEST_PLAIN"
	await hud.say("SPK_TOLGA", [honest, "D26_T_INSURER", "D26_T_SILENT"][c])
	monday.manager.talking = true
	await hud.say("SPK_MANAGER", ["D26_MG_HONEST", "D26_MG_INSURER", "D26_MG_SILENT"][c])
	monday.manager.talking = false
	GameState.flags["act4_answer"] = c


## Final kâğıtları, sırayla: [satırlar, genişlik]. yaz: denetim çıktısı da basılsın
func _kagitlar(yaz := true) -> Array:
	var l: Array = []
	var esya := _item_fates(yaz)
	if not esya.is_empty():
		l.append([esya, 820.0])
	var hd: Array = preload("res://scripts/ui/tutanak.gd").dosya()      # Hasar Dosyası: oyuncunun yol açtığı kazalar
	if not hd.is_empty():
		l.append([hd, 720.0])
	for rows: Array in _people_fates(yaz):
		l.append([rows, 820.0])
	return l


## 3b. Eşyaların Akıbeti: garajdan çıkan her eşyanın yolculuğu ve 2026'daki izi (ItemFates).
func _item_fates(yaz: bool) -> Array:
	# 1453'te, Büro'da ya da 1977'de kalanın eşyası 2026'da elinde görünmez (13'ün bayrağı yetmez: 11.1 burada çözülür)
	var tolga_burada: bool = T in ["T1", "T4"] or (T == "T3" and recalled)
	var hikmet_burada: bool = H != "H3"
	var masada: String = _hatira_ad if _hatira_soruldu else ItemFates.SORULMADI
	var rows := ItemFates.rows(tolga_burada, hikmet_burada, masada)
	if rows.size() <= 2:
		return []
	if GameState.autotest and yaz:
		for id in ItemFates.items():
			var j := ItemFates.journey(id)
			print("FATES %s end=%s steps=%s trace=%s" % [id, j["end"], ",".join(j["steps"]), ItemFates.trace(id, tolga_burada, hikmet_burada, masada) != ""])
	return rows


## 3c. İnsanların Akıbeti: Tolga'nın yolunu değiştirdiği insanlar ve 2026'daki izleri (PeopleFates). Kişi çoksa iki kâğıt.
func _people_fates(yaz: bool) -> Array:
	var pages := PeopleFates.pages()
	if GameState.autotest and yaz:
		for p: Dictionary in PeopleFates.people():
			print("PEOPLE %s steps=%s trace=%s" % [p["name"], ",".join(p["steps"]), p["trace"]])
		_people_pages = pages.size()
	return pages


## 4. Final kartı
func _final_card() -> void:
	Audio.music("credits", 2.0)
	hud.fade_to(0.85, 0.8)   # final kartı açık renk ofisin üstünde okunsun (0,72 yetmiyordu)
	var lines := [[tr("UI_CH15_FINAL_" + final_id.to_upper()), 50, Color("ffd24a")],
		[tr(_final_sub_key()), 20, Color(1, 1, 1, 0.8)],
		["", 12, Color.WHITE],
		[tr("UI_CH15_FATE_T") % tr("FATE_T3_BACK" if T == "T3" and recalled else ("FATE_T2_BURO" if _t2_buro else ("FATE_T1_GEC" if _servis_gec else "FATE_" + T))), 20, Color("8ecbff")],
		[tr("UI_CH15_FATE_H") % tr("FATE_" + H), 20, Color("ffc98a")],
		[tr("UI_CH15_FATE_N") % tr("FATE_" + N), 20, Color("c9b8ff")],
		[tr("UI_CH15_FATE_W") % (tr("FATE_" + W) + (tr("UI_CH15_FIXED") if fixed else "")), 20, Color("f2e6c9")]]
	if _hatira_ad != "":
		lines.append([tr("UI_CH15_HATIRA_KART") % tr(Items.name_key(_hatira_ad)), 17, Color("ffd9a0")])
	if GameState.flags.get("flying_legend", false):
		lines.append([tr("UI_CH15_LEGEND"), 17, Color("c9b8ff")])
	if GameState.flags.get("nihat_seyyah", false):
		lines.append([tr("UI_CH15_SEYYAH"), 17, Color("6ff2c8")])
	if Quests.is_done("forms"):
		lines.append([tr("UI_CH15_FORMS"), 17, Color("ffe08a")])
	if GameState.flags.get("honest_with_sultan", false) and T in ["T1", "T4"]:
		lines.append([tr("UI_CH15_IDK_BADGE"), 18, Color("6ff2c8")])
	# Kart okunacak kadar durur (6 sn'de en kısası bile yetişmiyordu); E ile geçilir
	var harf := 0
	for l: Array in lines:
		harf += String(l[0]).length()
	await hud.card(lines, maxf(6.0, harf * 0.045 + 0.8))
	GameState.flags["final"] = final_id
	GameState.set_outcome(15, final_id)
	await _wait(1.0)
	hud.clear_card()
	await hud.card([[tr("UI_CH15_THE_END"), 40, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	await _journey()
	await _review()


## 4b. Yolculuk (Detroit tarzı): bütün oyunun akış şeması; oyuncunun geçtiği bölümler ve seçtiği sonuçlar baştan finale
## sırayla açılır (Journey). Vaka Dosyası'ndan yeniden izlenebilir.
func _journey() -> void:
	var j := Journey.new()
	j.final_id = final_id
	j.fast = GameState.autotest
	hud.add_child(j)
	if GameState.autotest:
		await get_tree().process_frame
		j.queue_free()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await j.finished
	j.queue_free()


## 5. Vaka Dosyası: bu final, oyuncunun yolu, kaçırılan finaller ve her birine doğrudan dönüş
var _rewinding := false


func _review() -> void:
	var r := FinalReview.new()
	r.final_id = final_id
	hud.add_child(r)
	if GameState.autotest:
		# Testte ekran kurulur (hata yakalanır) ve kapanır
		await get_tree().process_frame
		print("AUTOTEST review cards=%d" % r.find_children("*", "PanelContainer", true, false).size())
		r.queue_free()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var res: Array = await r.finished
	r.queue_free()
	if res[0] == "journey":
		await _journey()
		await _review()
	elif res[0] == "rewind":
		_rewinding = true
		GameState.rewind_to(int(res[1]))


func _finish() -> void:
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	GameState.change_scene("res://scenes/main.tscn", false)


# ================================================================ T3: 1977

const PHOTO := Vector3(-2.6, 1.9, -Garage.D / 2 + 0.06)
const RECALL_WINDOW := 5.0          # kırmızı düğme penceresi (sn); Hikmet frekansı kilitlediyse +4


## Garaj (T3): servis geldi gitti, evlât yok. Hikmet duvardaki düğün fotoğrafında kendini (halayın başında) ve
## kuyruktaki fesliyi görür; kalkar, frekansı 1977'ye ayarlar (oynanır: A/D, E) ve telsizden seslenir.
func _garage_1977(hikmet: Hikmet) -> void:
	# Tolga 1977'de: garajda gezen yok, yalnız bakış serbest
	hikmet.emote("stir_cup")
	player.free_look = true
	await _say("SPK_HIKMET", "D15_G_T3_1", hikmet)
	_cam(Vector3(-1.9, 0.0, -1.25), PHOTO)
	await _wait(0.6)
	await _say("SPK_HIKMET", "D15_G_T3_2", hikmet)
	await _say("SPK_HIKMET", "D15_G_T3_3", hikmet)
	# Kalkar, panelin başına geçer (platformun önünden dolaşarak); "panik yok" derken yürür
	_cam(Garage.SPAWN_POS + Vector3(0.4, 0.0, 0.4), Garage.PLATFORM_POS + Vector3(0.4, 1.1, 0.4))
	hikmet.rig.activity = ""
	var front := garage.panel_node.global_position + garage.panel_node.global_transform.basis.z * 0.6
	front.y = 0.0
	hud.soz_akisi([["SPK_HIKMET", "D15_G_T3_4"]])
	for p: Vector3 in [Vector3(0.0, 0.0, 0.3), front]:
		hikmet.face_toward(p)
		var tw := create_tween()
		tw.tween_property(hikmet, "position", p, 0.05 if GameState.autotest else hikmet.position.distance_to(p) / 1.3)
		await tw.finished
	hikmet.face_toward(garage.panel_node.global_position)
	await hud.soz_bitsin()
	player.free_look = false
	_tuned = await _tune_1977()
	garage.panel_screen.text = "1977"
	if _tuned:
		var stw := create_tween()
		stw.tween_property(garage, "spin", 1.5, 1.2)
		garage.machine_light.light_energy = 1.6
		Audio.sfx("machine_spin", -10.0, 0.8)
	hikmet.talking = true
	await hud.say("SPK_HIKMET", "D15_G_T3_TUNED" if _tuned else "D15_G_T3_DRIFT")
	Audio.sfx("radio_static", -10.0)
	await hud.say("SPK_HIKMET", "D15_G_T3_CALL")
	hikmet.talking = false


## Zaman frekansı 1977'ye: Bölüm 13'teki kadran, ama hedef kayar (1977'nin sinyali bir yerde durmaz).
## Kilitlenmezse de oyun sürer: frekans kayık kalır, geri çağrı penceresi kısalır.
func _tune_1977() -> bool:
	var tuner := RadioTuner.new()
	tuner.label_text = tr("UI_CH15_TUNER")
	tuner.hint_text = GameState.tr_pad("UI_TUNER_HINT")      # kolda doğru tuş
	tuner.freq = 91.0
	hud.add_child(tuner)
	var vp := get_viewport().get_visible_rect().size
	tuner.position = Vector2((vp.x - tuner.size.x) / 2.0, vp.y * 0.1)
	var seconds := 16.0
	var left := seconds
	var t := 0.0
	var ok := false
	var prev_music := Audio.current_music()
	Audio.music("countdown", 0.5)
	while left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue                     # duraklatmada frekans sayacı akmaz
		var dt := get_process_delta_time()
		left -= dt
		t += dt
		tuner.target = 99.2 + sin(t * 0.7) * 2.2
		tuner.time_left = clampf(left / seconds, 0.0, 1.0)
		var dir := Input.get_axis("move_left", "move_right")
		if GameState.autotest:
			dir = 0.0
			tuner.freq = tuner.target
		tuner.freq = clampf(tuner.freq + dir * 4.0 * dt, 88.0, 108.0)
		var holding := Input.is_action_pressed("interact") or GameState.autotest
		if holding and tuner.strength() > 0.75:
			tuner.lock = minf(1.0, tuner.lock + dt * 1.0)
		else:
			tuner.lock = maxf(0.0, tuner.lock - dt * 0.5)
		if tuner.lock >= 1.0:
			ok = true
			break
	tuner.queue_free()
	Audio.music(prev_music, 1.0)
	return ok


## 1977, düğünün ertesi sabahı (Kurtuluş). Oynanır: gazete al, iş ilanlarına bak, Emniyet Sigorta'ya git.
## Yolda kahvehanenin radyosu ve cepteki telsiz cızırdar (2026'dan Hikmet). Mülakattan sonra telsiz net çeker: karar.
func _scene_1977() -> void:
	await _title("UI_CH15_S3_1977")
	await GameState.kurulum_perdesi_bekle(scene_file_path, "1977")
	street = Street1977.new()
	add_child(street)
	hud.set_cinematic(false)
	hud.kilik_dolapta = false            # 1453'ten doğruca buraya düştü: kaftan da üstünde (geri çağrılınca da öyle)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	player.gravity_on = true
	player.global_position = Street1977.SPAWN + Vector3(0, 0.05, 0)
	player.face(Vector3(-5.0, 1.5, 0.0))
	player.show_remote(true)             # Tolga'nın eli görünür (1977 sokağında el hiç açılmıyordu); telsiz cepte
	player.set_holding_remote(false)
	Audio.music("tender", 2.0)
	Audio.ambience("amb_city_day")
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.0)
	# 1. Gazete: güney kaldırımındaki kulübe (ilk sözleri sokağa bakarken, yürürken söyler)
	_free_walk(true)
	hud.soz_akisi([["SPK_TOLGA", "D15_Y_T_01"], ["SPK_TOLGA", "D15_Y_T_02"]])
	hud.set_objective(tr("UI_OBJ15_PAPER"), Street1977.KIOSK + Vector3(0, 1.5, 0))
	await _wait_interact("y_kiosk", "UI_PROMPT_Y_PAPER", Street1977.KIOSK + Vector3(0, 0, -1.3))
	_free_walk(false)
	hud.set_objective("")
	player.face(street.newsagent.global_position + Vector3(0, 1.55, 0))
	await _say("SPK_NEWSAGENT", "D15_Y_K_01", street.newsagent)
	# "(Cebinden 2026'nın parasını uzatır)": banknot elde (yalnız replikti)
	var note := Node3D.new()
	Props.box(note, Vector3(0.14, 0.07, 0.003), Vector3.ZERO, Color("c8b8e0"))
	EsyaModel.k38_el(note, "banknot")
	Props.label(note, "200 TL · 2026", Vector3(0, 0, 0.002), 24, Color("4a3a6a"), Vector3.ZERO, 0.11)
	Props.strip_outlines(note)
	player.hold_model(note)
	note.position = Vector3(0.05, -0.08, -0.3)
	player.hand_gesture("show")
	# Para gazetecinin eline geçer (siliniyordu), o da gazeteyi uzatır (kâğıt ekranda kendiliğinden beliriyordu)
	var bill := Node3D.new()
	Props.box(bill, Vector3(0.14, 0.004, 0.07), Vector3.ZERO, Color("c8b8e0"))
	EsyaModel.k38_el(bill, "banknot", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	Props.strip_outlines(bill)
	await hud.say_ile("SPK_TOLGA", "D15_Y_T_03", func() -> void:
		if is_instance_valid(note):
			note.queue_free()
		await Handover.pass_to(self, player, street.newsagent, bill), 0.9)
	await _say("SPK_NEWSAGENT", "D15_Y_K_02", street.newsagent)
	Handover.release(street.newsagent)
	var np := Node3D.new()
	Props.box(np, Vector3(0.2, 0.26, 0.004), Vector3.ZERO, Color("e8e4d8"))
	EsyaModel.k38(np, "esya_gazete", EsyaModel.GAZETE)
	Props.strip_outlines(np)
	Audio.sfx("newspaper", -10.0)
	await Handover.take_from(self, player, street.newsagent, np, "newspaper", 1.2)
	Audio.sfx("newspaper", -6.0)
	await _paper(ads_rows(), 5.0)
	await _t("D15_Y_T_04")
	# 2. Acente; kahvehanenin önünden geçerken telsiz cızırdar
	_free_walk(true)
	hud.set_objective(tr("UI_OBJ15_AGENCY"), Street1977.AGENCY_DOOR + Vector3(0, 1.8, -0.9))      # iş kapının içinde biter: işaret de orada
	var heard := [false]
	# Tetik caddenin iki yanını kaplar ve kahveden önce başlar (kahvenin önünden koşan oyuncu sözleri acentenin kapısında bekliyordu)
	Props.trigger(street, Vector3(-6.5, 1.0, 0.0), Vector3(5.0, 2.0, 13.0), func():
		if not heard[0]:
			heard[0] = true
			_kahve_radio())
	# Mülakat, radyo sözleri bitince başlar; o arada oyuncu serbesttir, hedef yerinde durur (kapıda kilitleniyordu)
	while true:
		await _wait_near(Street1977.AGENCY_DOOR + Vector3(0, 0, -0.9), 1.0, Vector3(-6.5, 0, -3.5))
		if not heard[0]:
			heard[0] = true
			_kahve_radio()
		if not _radio_busy:
			break
		await get_tree().process_frame
	_free_walk(false)
	hud.set_objective("")
	# Mülakat: ziyaretçi sandalyesinde, Ferit Bey'in karşısında
	var ferit := street.ferit
	player.face(ferit.global_position + Vector3(0, 1.25, 0))
	await _say("SPK_AGENCY", "D15_Y_F_01", ferit)
	await hud.fade_to(1.0, 0.35)
	player.global_position = Street1977.VISITOR
	Audio.voice_space("room")      # acentenin içi: sokağın yankısıyla konuşuyorlardı
	player.sit_view(true)
	await _wait(0.5)
	player.face(ferit.global_position + Vector3(0, 1.2, 0))
	await hud.fade_to(0.0, 0.4)
	await _t("D15_Y_T_05")
	await _say("SPK_AGENCY", "D15_Y_F_02", ferit)
	await _t("D15_Y_T_06")
	await _say("SPK_AGENCY", "D15_Y_F_03", ferit)
	# "Şu masayı sigortala": satışı oyuncu yapar, masayı değil binayı gösterir
	await _e_bekle("UI_PROMPT15_BINA", ferit)
	player.hand_gesture("show")
	Audio.sfx("kapi_tik", -10.5, 0.90)
	_binaya_bak(ferit)
	await _t("D15_Y_T_07")
	await _say("SPK_AGENCY", "D15_Y_F_04", ferit)
	set_meta("telefon_yer", tr("UI_CH15_S3_1977"))      # telefonun üst çubuğu ve konumu 1977'yi göstersin
	if "phone" in GameState.bag:
		await _e_bekle("UI_PROMPT15_TELEFON", ferit)
		player.hold_now("phone", 5.0)      # "Cepteki telefondan": telefon elde, sonra cebe (telsizde elde kalıyordu)
		player.hand_gesture("show")
	await _t("D15_Y_T_08")
	ferit.emote("laugh")
	await _say("SPK_AGENCY", "D15_Y_F_05", ferit)
	# Telsiz: bu sefer net. Hikmet frekansı tutuyor
	Audio.sfx("radio_static", -6.0)
	player.show_remote(true)
	hud.set_signal(4 if _tuned else 2)
	await hud.say("SPK_HIKMET", "D15_Y_H_RADIO_CALL" if _tuned else "D15_Y_H_RADIO_CALL_DRIFT")
	ferit.look_target = player
	await _say("SPK_AGENCY", "D15_Y_F_RADIO", ferit)
	await _t("D15_Y_T_RADIO")
	var want := 1 if GameState.autotest_variant == "wrong_stay" else 0
	var pick := await hud.choose(["UI_CH15_C_RECALL", "UI_CH15_C_STAY"], 12.0, want)
	var missed := false
	if pick == 0:
		recalled = await _recall_button()
		missed = not recalled
	GameState.flags["recalled_1977"] = recalled
	final_id = _named_final()
	GameState.set_last_final(final_id)
	if recalled:
		await _recall_ending()
	else:
		await _stay_ending(missed)
	hud.set_cinematic(true)


## Kahvehanenin önü: radyo cızırdar, cepteki telsizden kırık bir ses; kahveci söylenir. Akış beklemez.
var _radio_busy := false
var _rep_nihat: Person      # W: zaman tamir servisi finalinde garajdaki Nihat (çayı alır)


func _tea_glass() -> Node3D:
	return Handover.tea_glass()


func _kahve_radio() -> void:
	_radio_busy = true
	street.radio_flicker(true)
	Audio.sfx("radio_static", -8.0)
	# Her replik kendi sesi bitince (Kahveci Tolga'nın esprisini yarıda kesiyordu: 3 sn'de bir bark)
	hud.bark("SPK_HIKMET", "D15_Y_H_RADIO_1", 3.0)
	await _wait(_voice_len("D15_Y_H_RADIO_1", 3.0))
	if street == null:
		_radio_busy = false
		return
	hud.bark("SPK_TOLGA", "D15_Y_T_RADIO_2", 3.0)
	# Kahveci peşinden gelir: "Fesli! Radyoyu karıştırma" 11 m arkada, görülmeden söyleniyordu
	var kv := street.kahveci
	var ev := kv.position
	kv.look_target = player
	if not Stage.fast() and kv.global_position.distance_to(player.global_position) > 5.0:
		Stage.approach(kv, player.global_position, 3.0, 2.3)
	await _wait(_voice_len("D15_Y_T_RADIO_2", 3.0))
	if street == null:
		_radio_busy = false
		return
	var gec := 0.0
	while not Stage.fast() and gec < 5.0 and kv.global_position.distance_to(player.global_position) > 5.5:
		gec += 0.25
		await _wait(0.25)
	kv.talking = true
	hud.bark("SPK_KAHVECI", "D15_Y_KV_3", 3.0)
	await _wait(_voice_len("D15_Y_KV_3", 2.5))
	_radio_busy = false
	if street != null:
		kv.talking = false
		kv.look_target = null
		if kv.position.distance_to(ev) > 0.5:
			Stage.approach(kv, ev, 0.05, 1.4)


## Görüşmede oyuncunun hamlesi: süresiz bekler, bakış serbesttir (6-7 sn sonra söz kendiliğinden sürüyordu). Oyalanana
## Ferit Bey karşısında baş sallar, istem yeniden parlar
func _e_bekle(prompt_key: String, ferit: Person) -> void:
	player.free_look = true
	await hud.e_bekle(tr(prompt_key), {"hatirla": func() -> void:
		if is_instance_valid(ferit):
			ferit.emote("nod")})
	player.free_look = false


## Bakış masadan binanın duvarına kalkar, sonra Ferit Bey'e iner
func _binaya_bak(ferit: Person) -> void:
	await Stage.oyuncu_don(player, Vector3(10.9, 2.35, -11.0), 0.6)
	await _wait(1.6)
	if street != null and player.frozen:
		await Stage.oyuncu_don(player, ferit.global_position + Vector3(0, 1.2, 0), 0.6)


## Geri çağrı: pencere açıkken kırmızı düğme basılı tutulur (Bölüm 13'teki gibi); Hikmet 2026'da frekansı tutar.
func _recall_button() -> bool:
	var window := RECALL_WINDOW + (4.0 if _tuned else 0.0)
	var left := window
	var hold := 0.0
	const HOLD := 1.2
	hud.set_qte(GameState.tr_pad("UI_CH13_PRESS"))
	hud.bark("SPK_HIKMET", "D15_Y_H_HOLD", 3.0)
	var clicked := false
	while left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue                     # duraklatmada pencere beklemede
		var dt := get_process_delta_time()
		left -= dt
		hud.set_chase(tr("UI_CH13_WINDOW") % ceili(left), left / window)
		# Geri sayım: çok süre mavi, az süre turuncu, son saniyeler kırmızı (13'teki gibi; kovalama rengi tersini söylüyordu)
		hud._chase_bar.color = Color("7cc8ff") if left / window > 0.5 else (Color("ffb13b") if left / window > 0.25 else Color("ff5a4a"))
		if not clicked and (Input.is_action_pressed("red_button") or (GameState.autotest and left < window - 0.3)):
			clicked = true
			Audio.sfx("ui_select", -12.0, 0.8)       # düğmeye basılır (sessizdi)
		var down := Input.is_action_pressed("red_button") or (GameState.autotest and left < window - 0.3)
		if down:
			hold += dt
			player.press_red(hold / HOLD)
		else:
			hold = maxf(0.0, hold - dt * 2.0)
			player.press_red(0.0)
		hud.set_red_progress(hold / HOLD)
		if hold >= HOLD:
			break
	hud.set_qte("")
	hud.set_chase("", 0.0)
	hud.set_red_progress(0.0)
	player.press_red(0.0)
	return hold >= HOLD


## Geri Çağrı (49 Yıl Geç): garaja iner, servis çoktan gitmiş; duvardaki düğün fotoğrafı yerinde kalır.
## Ofiste toplantının sonuna yetişir. Müdürün babası 1977'de Emniyet Sigorta'nın müdürüymüş.
func _recall_ending() -> void:
	await _t("D15_R_T_GO")
	await hud.fade_to(1.0, 0.6, Color.WHITE)
	street.queue_free()
	street = null
	player.sit_view(false)
	player.show_remote(false)
	player.gravity_on = false
	hud.set_cinematic(true)
	Audio.ambience("")
	GameState.kurulum_perdesi_ac(scene_file_path, "garaj_donus", false)      # beyaz kararma altında: yalnız nabız
	garage = Garage.new()
	add_child(garage)
	garage.spin = 2.0
	garage.gidenler_rafta_yok()
	garage.frame_inner.visible = false
	Props.picture(garage, "res://assets/art/posters/wedding_1977.svg", 0.72, PHOTO)
	garage.panel_screen.text = "1977"
	# Bölüm 13'teki dönüş gibi: Tolga platformda, Hikmet karşısında (kapı tarafında), yüzü platforma
	var hikmet := Hikmet.new()
	# Panelin önünde, eli çekili kolda: Tolga'yı o geri çekti ("Kolu bırakır, ter içinde" derken kapıda eli boş duruyordu)
	hikmet.position = Vector3(0.98, 0, -0.62)
	add_child(hikmet)
	garage.lever.rotation.z = deg_to_rad(-70.0)
	hikmet.face_toward(garage.panel_node.global_position)
	Stage.grip_hold(hikmet, garage.lever, [Vector3(-0.1, 0.39, 0)], -1.0, 0.12)
	# Platformun önü (Bölüm 13'teki gibi): makinenin borusu ve halkası kadrajın ortasını kapatıyordu
	_cam(Garage.PLATFORM_POS.lerp(Garage.SPAWN_POS, 0.52) + Vector3(-0.45, 0.05, 0), hikmet.position + Vector3(0, 1.25, 0))
	GameState.kurulum_perdesi_kapat()
	Audio.sfx("machine_jump", -6.0)
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	var tw := create_tween()
	tw.tween_property(garage, "spin", 0.0, 2.0)
	var kol := create_tween()
	kol.tween_interval(0.05 if Stage.fast() else 0.5)
	kol.tween_property(garage.lever, "rotation:z", 0.0, 0.05 if Stage.fast() else 0.45).set_trans(Tween.TRANS_SINE)
	kol.tween_callback(func() -> void:
		Stage.grip_release(hikmet)
		hikmet.look_target = player
		hikmet.face_toward(player.global_position))
	await _say("SPK_HIKMET", "D15_R_H_1", hikmet)
	# Platformdan iner, duvardaki fotoğrafa kendisi yürür; Hikmet önden gider, söz yolda sürer (bakış fotoğrafın önüne
	# ışınlanıyordu)
	const Yoldas := preload("res://scripts/npc/yoldas.gd")
	player.gravity_on = true
	Yoldas.onden(hikmet, player, [Vector3(0.75, 0, 1.3), Vector3(-1.8, 0, 0.9), Vector3(-1.9, 0, -2.2)], {"hiz": 1.4})
	hud.set_objective(tr("UI_OBJ15_PHOTO"), PHOTO, 0.0)
	_free_walk(true)
	hud.soz_akisi([["SPK_TOLGA", "D15_R_T_2"], ["SPK_HIKMET", "D15_R_H_3"]])
	await _wait_near(PHOTO + Vector3(0.3, 0, 0.8), 1.7)      # fotoğrafın önünün iki yanı da sayılır
	await hud.soz_bitsin()
	hud.set_objective("")
	_free_walk(false)
	hikmet.face_toward(PHOTO)
	await Stage.oyuncu_don(player, PHOTO, 0.5)
	await _wait(0.8)
	await _t("D15_R_T_4")
	await _say("SPK_HIKMET", "D15_R_H_5", hikmet)
	await hud.fade_to(1.0, 0.6)
	garage.queue_free()
	garage = null
	hikmet.queue_free()
	# Ofis: toplantının sonu
	await _title("UI_CH15_S3_LATE")
	await GameState.kurulum_perdesi_bekle(scene_file_path, "ofis")
	monday = Monday.new(W, fixed)
	monday.final_id = final_id
	add_child(monday)
	_cam(Monday.MEET_CAM, monday.manager.global_position + Vector3(0, 1.2, 0))
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 0.8)
	for c in monday.colleagues:
		c.look_target = player          # geç kalan herkesin bakışını toplar
	await _say("SPK_MANAGER", "D15_R_M_1", monday.manager)
	await _t("D15_R_T_6")
	await _say("SPK_MANAGER", "D15_R_M_2", monday.manager)
	await _t("D15_R_T_7")
	await _say("SPK_MANAGER", "D15_R_M_3", monday.manager)
	for c in monday.colleagues:
		c.look_target = monday.manager
	await _siege_question()
	await hud.fade_to(1.0, 0.6)


## Başka Bir Yıl: Tolga telsizi kapatır (ya da pencere kaçar) ve acentede işe başlar. Bir hafta sonra genç Hikmet
## sarı elbiseli kızla gelir: ilk poliçe. 2026'da yaşlı Hikmet tezgâhın çekmecesinde o poliçeyi bulur.
func _stay_ending(missed: bool) -> void:
	var ferit := street.ferit
	if missed:
		await hud.say("SPK_HIKMET", "D15_S7_H_RADIO_LOST")
		await _t("D15_S7_T_LOST")
	else:
		await _t("D15_S7_T_OFF")
	Audio.sfx("radio_beep", -8.0)
	hud.set_signal(0)
	player.show_remote(false)
	await _say("SPK_AGENCY", "D15_S7_F_1", ferit)
	# Bir hafta sonra: Tolga kendi masasında, daktilonun başında
	await hud.fade_to(1.0, 0.6)
	player.global_position = Street1977.TOLGA_CHAIR
	player.sit_view(true)
	await hud.card([[tr("UI_CH15_WEEK_LATER"), 30, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	var young := _young_hikmet()
	young.position = Street1977.AGENCY_DOOR + Vector3(0, 0, -0.5)
	street.add_child(young)
	var girl := Person.new({"coat": Color("f0d040"), "pants": Color("f0d040"), "skirt": true, "hat": "bun", "hair": Color("5a3418"), "skin": Color("ecc0a0")})
	girl.set_meta("gderi_tip", "s1977_kadin")      # G25b: kadro modeli tipi
	girl.set_meta("gderi_model", "s1977_kiz")      # düğündeki sarı elbiseli kız: aynı kişi
	girl.position = Street1977.AGENCY_DOOR + Vector3(0.6, 0, -0.4)
	girl.set_meta("no_talk", true)
	girl.set_meta("no_unclip", true)
	street.add_child(girl)
	player.face(Vector3(6.75, 0.95, -7.5))
	Audio.music("wedding_1977", 2.0)
	await hud.fade_to(0.0, 0.8)
	Audio.sfx("typewriter", -8.0)
	await _wait(0.8)
	# Kapıdan girerler; Tolga döner
	var spot := Vector3(9.25, 0, -7.2)
	for who: Person in [young, girl]:
		var to := spot if who == young else Vector3(9.7, 0, -6.4)
		who.face_toward(to)
		var tw := create_tween()
		tw.tween_property(who, "position", to, 0.05 if GameState.autotest else who.position.distance_to(to) / 1.2)
	await _wait(2.6)
	young.face_toward(player.global_position)
	girl.face_toward(player.global_position)
	young.look_target = player
	player.face(young.global_position + Vector3(0, 1.5, 0))
	await _say("SPK_HIKMET", "D15_S7_YH_1", young)
	await _t("D15_S7_T_2")
	young.look_target = girl
	girl.look_target = young
	await _say("SPK_HIKMET", "D15_S7_YH_3", young)
	young.look_target = player
	await _t("D15_S7_T_4")
	await _say("SPK_HIKMET", "D15_S7_YH_5", young)
	player.face(Vector3(6.75, 0.95, -7.5))
	Audio.sfx("typewriter", -6.0)
	await _t("D15_S7_T_6")
	Audio.sfx("typewriter_bell", -8.0)
	await hud.fade_to(1.0, 0.8)
	street.queue_free()
	street = null
	player.sit_view(false)
	player.gravity_on = false
	hud.set_cinematic(true)
	Audio.ambience("")
	Audio.music("", 1.0)                  # 1977'nin şarkısı burada susar; radyo açılınca yeniden çalar
	await _garaj_cekmece()


## 2026: Hikmet tezgâhın çekmecesini açar, 49 yıllık poliçeyi okur
func _garaj_cekmece() -> void:
	await _title("UI_CH15_S1_2026")
	await GameState.kurulum_perdesi_bekle(scene_file_path, "garaj_2026")
	garage = Garage.new()
	add_child(garage)
	garage.spin = 0.0
	garage.gidenler_rafta_yok()
	garage.frame_inner.visible = false
	Props.picture(garage, "res://assets/art/posters/wedding_1977.svg", 0.72, PHOTO)
	garage.panel_screen.text = "1977"
	# Tezgâhın çekmecesi, içinde sararmış bir zarf: kapalı başlar, Hikmet çekince kayar (49 yıl açılmamış çekmece açık duruyordu)
	var dr := Vector3(-2.95, 0.66, 0.35)
	var cek := Node3D.new()
	garage.add_child(cek)
	cek.position.x = -0.37
	if Esya.acik():
		Esya.cekmece(cek, dr)
	else:
		Props.box(cek, Vector3(0.5, 0.14, 0.5), dr, Color("6b4428"))
		Props.box(cek, Vector3(0.42, 0.02, 0.3), dr + Vector3(0.0, 0.08, 0.0), Color("e8d8a8"), Vector3(0, 8, 0))
	var hikmet := Hikmet.new()
	hikmet.position = Vector3(-2.3, 0, 0.35)
	add_child(hikmet)
	hikmet.face_toward(dr)
	_cam(Vector3(-1.2, 0.0, 1.75), Vector3(-2.75, 1.0, 0.3))
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 0.8)
	# Kulpu tutup çeker, sonra konuşur
	var kulp := dr + Vector3(-0.08, 0, 0)
	Stage.reach(hikmet, kulp, 0.85)
	await _wait(0.05 if Stage.fast() else 0.4)
	Audio.sfx("kapi_demir", 0.5, 1.07)
	var ctw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ctw.tween_property(cek, "position:x", 0.0, 0.05 if Stage.fast() else 0.8)
	ctw.tween_property(hikmet, "_uzan_hedef", kulp + Vector3(0.33, 0, 0), 0.05 if Stage.fast() else 0.8)      # el kulpla gelir
	await ctw.finished
	await _wait(0.05 if Stage.fast() else 0.35)
	await _say("SPK_HIKMET", "D15_S7_H_1", hikmet)
	# Tezgâha bir adım, çekmeceye uzanır; zarf çekmeceden eline geçer (poliçe elinde beliriyordu)
	await Stage.approach(hikmet, dr, 0.55, 0.9)
	var pol := Handover.form_model()
	garage.add_child(pol)
	pol.transform = Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, -PI * 0.5), dr + Vector3(0, 0.085, 0))
	Audio.sfx("paper_tear", -14.0, 1.4)
	await ElEsya.al(hikmet, pol, true)      # çekmeceden uzanıp alır (elinde beliriyordu)
	await _paper(policy_rows(), 5.0, 520.0)
	hikmet.face_toward(player.global_position)
	await _say("SPK_HIKMET", "D15_S7_H_2", hikmet)      # imzayı elindeki poliçeden okur (söz başlarken kâğıdı koynuna sokuyordu)
	hikmet.rig.release_item()
	hikmet.emote("laugh")
	Audio.sfx("radio_static", -16.0, 1.2)
	Audio.music("wedding_1977", 1.0)      # "Radyoyu açar; o şarkı çalar"
	await _say("SPK_HIKMET", "D15_S7_H_3", hikmet)


## Genç Hikmet (1977): Bölüm 13'teki gibi açık mavi gömlek, kalın gözlük, gür siyah saç ve favoriler.
func _young_hikmet() -> Person:
	var y := Person.new({"coat": Color("7fa7d6"), "pants": Color("3a3a48"), "glasses": true, "hair": Color("1a1410"), "skin": Color("e8b894")})
	y.set_meta("spk", "SPK_HIKMET")
	y.set_meta("gderi_model", "hikmet_genc")      # "gderi_tip" yetmez: "spk" önce okunur, 2026'nın yaşlı Hikmet'i otururdu
	y.set_meta("no_unclip", true)
	var yh: Node3D = y.get("_head")
	if yh == null:
		y.ready.connect(func(): _young_hair(y), CONNECT_ONE_SHOT)
	else:
		_young_hair(y)
	# Elinde iki ince belli çay, küçük tepside (tek bardak vardı)
	var tea := Node3D.new()
	Props.cyl(tea, 0.12, 0.015, Vector3.ZERO, Color("c0c0c4"), Vector3.ZERO, 16)
	for k in 2:
		Props.cyl(tea, 0.026, 0.08, Vector3(-0.045 + k * 0.09, 0.05, 0), Color("a0301a"), Vector3.ZERO, 8, 0.02)
	EsyaModel.cay_servisi(tea, 0.12, 2)
	tea.set_meta("kaba", true)      # dolu tepsi cebe girmez (ElEsya)
	y.ready.connect(func(): y.hold_item(tea, false, false), CONNECT_ONE_SHOT)
	return y


func _young_hair(y: Person) -> void:
	var yh: Node3D = y.get("_head")
	if yh == null:
		return
	Props.ball(yh, 0.235, Vector3(0, 0.07, -0.04), Color("1a1410"), Vector3(1.06, 0.82, 1.1), 10)
	Props.ball(yh, 0.12, Vector3(0.05, 0.16, 0.14), Color("1a1410"), Vector3(1.6, 0.45, 0.7), 8)
	for sx: float in [-1.0, 1.0]:
		Props.box(yh, Vector3(0.05, 0.14, 0.07), Vector3(sx * 0.2, -0.04, 0.05), Color("1a1410"))


## Gazetenin iş ilanları sayfası: üstte manşet, altta ilanlar; sigorta ilanı kırmızı halkalı.
static func ads_rows() -> Array:
	return [["UI_Y_PAPER_MAST", 30, Color("1d2330"), "title"], ["UI_Y_PAPER_DATE", 13, Color("5a5040"), ""],
		["UI_Y_PAPER_HEAD", 20, Color("b3262d"), "title"], ["UI_Y_PAPER_ADS", 18, Color("1d2330"), "rule"],
		["UI_Y_AD_1", 15, Color("2a2622"), ""], ["UI_Y_AD_INS", 16, Color("1d2330"), "circle"],
		["UI_Y_AD_2", 15, Color("2a2622"), ""], ["UI_Y_AD_3", 15, Color("2a2622"), ""]]


## 1977 poliçesi: Emniyet Sigorta, sigortalı Hikmet, acente T.; özel şartta kırmızı düğme.
static func policy_rows() -> Array:
	return [["UI_Y_POL_HEAD", 26, Color("1d2a4a"), "title"], ["UI_Y_POL_NO", 13, Color("5a5040"), "rule"],
		["UI_Y_POL_1", 16, Color("2a2622"), ""], ["UI_Y_POL_2", 16, Color("2a2622"), ""],
		["UI_Y_POL_3", 16, Color("b3262d"), "circle"], ["UI_Y_POL_SIGN", 22, Color("1a2a6a"), "sign"]]


## Kâğıt (gazete sayfası, poliçe): ekranın ortasında sararmış kâğıt, satır satır. Satır: [anahtar, boyut, renk, tür]
## tür: "title" (başlık yazısı), "rule" (altı çizgili), "circle" (kırmızı halka içinde), "sign" (sağa yaslı imza).
func _paper(rows: Array, hold: float, width := 580.0) -> void:
	var root := paper_panel(rows, width)
	hud.add_child(root)
	root.modulate.a = 0.0
	await get_tree().process_frame
	var vs := get_viewport().get_visible_rect().size
	var sz := root.get_combined_minimum_size()
	root.size = sz
	root.position = (vs - sz) * 0.5
	root.pivot_offset = sz * 0.5
	root.modulate.a = 1.0
	root.rotation = -0.025
	root.scale = Vector2(0.2, 0.2)
	# Eşyası çok yol gezen oyunda kâğıt 720p'ye sığmayabilir: küçülerek sığar
	var fit := minf(1.0, minf((vs.y - 40.0) / sz.y, (vs.x - 40.0) / sz.x))
	var tw := create_tween()
	tw.tween_property(root, "scale", Vector2.ONE * fit, 0.05 if GameState.autotest else 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	if GameState.autotest:
		await _wait(hold)
	else:
		# En az 3 sn ekranda; sonra tuşla geçilir. Kendiliğinden kapanma satır sayısına göre uzar (on satırlık kâğıt 9 sn'de
		# okunmuyor, geçilemiyor, uzatılamıyordu)
		var limit := maxf(hold, rows.size() * 1.6)
		var t := 0.0
		var hint: Label = null
		while t < limit:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			t += get_process_delta_time()
			if t >= 3.0:
				if hint == null:
					hint = Label.new()
					hint.text = GameState.tr_pad("UI_CONTINUE")
					hint.add_theme_font_size_override("font_size", 18)
					hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
					hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
					hint.add_theme_constant_override("outline_size", 6)
					hud.add_child(hint)
					hint.position = Vector2((vs.x - hint.get_combined_minimum_size().x) * 0.5, vs.y - 34.0)
				if hud._pressed("advance"):      # E, Boşluk, Enter, sol tık (altta "Tık: devam" yazıyor, tık geçmiyordu)
					break
		if hint:
			hint.queue_free()
	var out := create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.05 if GameState.autotest else 0.4)
	await out.finished
	root.queue_free()


## Kâğıdın kendisi (arayüz düğümü); ekran görüntüsü betikleri de kullanır.
static func paper_panel(rows: Array, width := 580.0) -> PanelContainer:
	var root := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("efe4c8")
	sb.set_content_margin_all(26)
	sb.set_corner_radius_all(3)
	sb.shadow_size = 14
	sb.shadow_color = Color(0, 0, 0, 0.55)
	root.add_theme_stylebox_override("panel", sb)
	root.custom_minimum_size = Vector2(width, 0)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	root.add_child(v)
	for r in rows:
		var l := Label.new()
		l.text = TranslationServer.translate(r[0])
		l.add_theme_font_size_override("font_size", r[1])
		l.add_theme_color_override("font_color", r[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(width - 60, 0)
		if r[3] == "title":
			l.add_theme_font_override("font", load(Hud.FONT_TITLE))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elif r[3] == "sign":
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if r[3] == "circle":
			var box := PanelContainer.new()
			var bs := StyleBoxFlat.new()
			bs.bg_color = Color(1, 1, 1, 0.0)
			bs.border_color = Color("c8262f")
			bs.set_border_width_all(3)
			bs.set_corner_radius_all(18)
			bs.set_content_margin_all(10)
			box.add_theme_stylebox_override("panel", bs)
			l.custom_minimum_size.x = width - 80
			box.add_child(l)
			v.add_child(box)
		else:
			v.add_child(l)
		if r[3] == "rule":
			var line := ColorRect.new()
			line.color = Color(0.2, 0.18, 0.15, 0.6)
			line.custom_minimum_size = Vector2(width - 60, 2)
			v.add_child(line)
	return root


## Serbest yürüme (1977 sokağı): fare yakalanır, oyuncu çözülür; kapatınca donar.
func _free_walk(on: bool) -> void:
	player.frozen = not on
	if on and not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Söz sürerken oyuncu gezer; söz bitince durur
func _gezerken(kim: String, key: String) -> void:
	player.gravity_on = true
	_free_walk(true)
	hud.soz_akisi([[kim, key]])
	await hud.soz_bitsin()
	_free_walk(false)
	player.gravity_on = false


## Tolga'nın bulunmadığı yer: kadraj yerinde durur, bakış serbesttir; konuşan kimseye dönmez, odada tek başına söylenir
func _uzaktan(kim: String, key: String) -> void:
	player.free_look = true
	await hud.say(kim, key)
	player.free_look = false


## E ile etkileşim bekler (ipucu yazısıyla). Testte oyuncu durması gereken yere konur.
func _wait_interact(id: String, prompt_key: String, stand: Vector3) -> void:
	if GameState.autotest:
		player.global_position = stand + Vector3(0, 0.05, 0)
		await get_tree().physics_frame
		return
	var got := [false]
	var on_use := func(i: String) -> void:
		if i == id:
			got[0] = true
	var on_focus := func(i: String) -> void:
		hud.set_prompt(tr(prompt_key) if i == id else "")
	player.interacted.connect(on_use)
	player.focus_changed.connect(on_focus)
	on_focus.call(player.focus_id)      # zaten bakıyorsa istem hemen çıkar
	while not got[0]:
		await get_tree().process_frame
	player.interacted.disconnect(on_use)
	player.focus_changed.disconnect(on_focus)
	hud.set_prompt("")


func _don_tw(nokta: Vector3, t: float) -> Tween:
	var yon := nokta - player.global_position
	var tw := player.create_tween().set_parallel()
	tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(atan2(-yon.x, -yon.z) - player.rotation.y, -PI, PI), t).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player.camera, "rotation:x", atan2(yon.y - player.eye_height, Vector2(yon.x, yon.z).length()), t).set_trans(Tween.TRANS_SINE)
	return tw


## Selamı başkasına sanan Tolga: `sonra` sn sonra arkasına döner, kimse yok, yeniden adama bakar
var _arka_iptal := false
var _arka_tw: Tween


func _arkaya_bak(sonra: float) -> void:
	if Stage.fast():
		return
	_arka_iptal = false
	await _wait(sonra)
	if _arka_iptal or not is_inside_tree() or not is_instance_valid(monday.sapkali):
		return
	var on := monday.sapkali.global_position + Vector3(0, 1.45, 0)
	var p := player.global_position
	for d: Array in [[Vector3(2.0 * p.x - on.x, p.y + 1.35, 2.0 * p.z - on.z), 0.55], [on, 0.5]]:
		_arka_tw = _don_tw(d[0], d[1])
		while _arka_tw.is_running():
			await get_tree().process_frame
		await _wait(0.6)
		if _arka_iptal or not is_inside_tree():
			return


## Oyuncuyu bir yere yollar, varınca durdurur. İşaret ile işin bittiği yer aynı noktadır ve işaret iş bitmeden sönmez (ayrı
## yazılınca işaretin yanında duran oyuncu boşta kalıyordu). Yolda akan sözler de biter; o arada uzaklaşan geri gelir
func _yere_git(metin: String, nokta: Vector3, r: float) -> void:
	hud.marker.hide_near = r - 0.1
	hud.set_objective(tr(metin), nokta + Vector3(0, 1.35, 0))
	await _wait_near(nokta, r)
	await hud.soz_bitsin()
	await _wait_near(nokta, r)
	hud.set_objective("")
	_free_walk(false)


## Bir noktaya (yatayda r metre) varılmasını bekler. Testte önce ara noktadan (via) geçirilir, sonra hedefe konur.
## z_ust: ayrıca bu z'nin kuzeyinde olmalı (kaldırım)
func _wait_near(pos: Vector3, r: float, via := Vector3.INF, z_ust := INF) -> void:
	if GameState.autotest:
		if via != Vector3.INF:
			player.global_position = via + Vector3(0, 0.05, 0)
			for i in 3:
				await get_tree().physics_frame
		player.global_position = pos + Vector3(0, 0.05, 0)
		await get_tree().physics_frame
		return
	while Vector2(player.global_position.x - pos.x, player.global_position.z - pos.z).length() > r or player.global_position.z > z_ust:
		await get_tree().process_frame


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


## Konuşmacısız sahne notu (boş garaj, boş durak): kimsenin adıyla değil, betimleme olarak kartta.
func _stage(key: String) -> void:
	await hud.card([[tr(key), 22, Color(1, 1, 1, 0.9)]], maxf(3.6, tr(key).length() * 0.045 + 0.8))
	hud.clear_card()


## Konuşan sahnedeyse (kişi ya da Hikmet) konuşurken ağzı oynar.
func _say(speaker: String, key: String, who: Node3D = null) -> void:
	if who and is_instance_valid(who):
		who.set("talking", true)
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.set("talking", false)


# ================================================================ yardımcılar

## Hikmet'in taburesinin yanında çay (Bölüm 3'teki "Buyrun çay"ın garajdaki hali)
func _tea_table() -> void:
	# Taburenin yanında küçük sehpa: ince belli çay bardağı, tabağı, buharı
	var tp := Garage.HIKMET_POS + Vector3(0.55, 0, 0.1)
	if Esya.acik():
		Esya.cay_sehpasi(garage, tp, final_id == "two_neighbours")
	else:
		Props.cyl(garage, 0.2, 0.03, tp + Vector3(0, 0.55, 0), Color("6b4428"), Vector3.ZERO, 12)
		Props.cyl(garage, 0.03, 0.54, tp + Vector3(0, 0.27, 0), Color("4a3020"), Vector3.ZERO, 6)
		Props.cyl(garage, 0.055, 0.01, tp + Vector3(0, 0.57, 0), Color("f0ece4"), Vector3.ZERO, 10)
		Props.cyl(garage, 0.03, 0.085, tp + Vector3(0, 0.62, 0), Color("a0301a"), Vector3.ZERO, 8, 0.024)
	if final_id == "two_neighbours" and not Esya.acik():
		# "Masada iki boş çay bardağı"
		Props.cyl(garage, 0.055, 0.01, tp + Vector3(0.1, 0.57, 0.07), Color("f0ece4"), Vector3.ZERO, 10)
		Props.cyl(garage, 0.03, 0.085, tp + Vector3(0.1, 0.62, 0.07), Color("e8d8c0"), Vector3.ZERO, 8, 0.024)
	# Soğumuş çay buhar çıkarmaz: Hikmet 1453'te (H3) ya da Tolga dönmedi, çay bekliyor (T2)
	if H != "H3" and T != "T2":
		if Esya.acik():      # ince tüten buhar (yukarı çıkan yumurta gibi duruyordu)
			var bu := Vfx.steam(garage, tp + Vector3(0, 0.66, 0))
			bu.amount = 8
			bu.initial_velocity_min = 0.08
			bu.initial_velocity_max = 0.18
			bu.scale_amount_min = 0.10
			bu.scale_amount_max = 0.26
		else:
			var steam := Props.ball(garage, 0.04, tp + Vector3(0, 0.74, 0), Color(1, 1, 1, 0.35), Vector3(1, 2.2, 1), 6)
			steam.material_override = Props.mat(Color(1, 1, 1, 0.3), 0.0, true, "", false)
			var stw := steam.create_tween().set_loops()
			stw.tween_property(steam, "position:y", tp.y + 0.86, 1.6).from(tp.y + 0.7)


## Nihat'ın masası: kapanan vaka (1453-T, kırmızı KAPANDI mührü) ve sıradaki vaka yığını
## (1204-K: Dördüncü Haçlı Seferi'nin Konstantinopolis'i yağmalaması; "uzun sürecek").
func _desk_files() -> void:
	var dz := 4.3
	var fz := Vector3(-0.35, 0.83, dz - 0.1)
	Esya.dosya(bureau, fz + Vector3(0, -0.008, 0), 6.0, 0.36, 0.26, Color("d8b878"))
	Props.label(bureau, "VAKA 1453-T", fz + Vector3(0, 0.012, 0.05), 30, Color("3a2a18"), Vector3(-90, 180 + 6, 0), 0.3)
	if N != "N4":
		Props.label(bureau, "KAPANDI", fz + Vector3(0.02, 0.013, -0.05), 40, Color("c8262f"), Vector3(-90, 180 - 14, 0), 0.26)
	match N:
		"N2":
			# Raporun altındaki sahte imza (metin ona bakıyor; masada yoktu)
			var rp := Vector3(0.1, 0.83, dz - 0.2)
			Props.box(bureau, Vector3(0.21, 0.004, 0.29), rp, Color("f4f1ea"), Vector3(0, -10, 0))
			Props.label(bureau, "~~ ~~~ ~~", rp + Vector3(0, 0.004, -0.1), 30, Color("2a4a8a"), Vector3(-90, 180 - 10, 0), 0.22)
		"N3":
			# Eskisinin notu, Bölüm 14'teki yerinde
			var np := Vector3(-0.05, 0.83, 3.95)
			Props.box(bureau, Vector3(0.16, 0.004, 0.12), np, Color("f4eed8"), Vector3(0, 8, 0))
			Props.label(bureau, "Kırmızımsı.", np + Vector3(0, 0.004, 0), 20, Color("8a2020"), Vector3(-90, 188, 0), 0.14)
		"N4":
			# Rozet masada (Bölüm 14'te bıraktığı yerde)
			var bp := Vector3(-0.2, 0.83, 4.0)
			Props.cyl(bureau, 0.05, 0.012, bp, Color("c49a45"), Vector3.ZERO, 6)
			Props.cyl(bureau, 0.03, 0.014, bp + Vector3(0, 0.002, 0), Color("8a6a2a"), Vector3.ZERO, 12)
	if N == "N1":
		var sp := Vector3(-0.85, 0.82, dz + 0.1)
		if Esya.acik():
			Esya.Koridor.dosyalar(bureau, [[sp, 0.34, 0.34, 0.25, 12]])
		else:
			for k in 9:
				Props.box(bureau, Vector3(0.34, 0.035, 0.25), sp + Vector3(randf_range(-0.02, 0.02), 0.02 + k * 0.037, 0), [Color("c8a868"), Color("b89858"), Color("d8c088")][k % 3], Vector3(0, randf_range(-6, 6), 0))
		Props.box(bureau, Vector3(0.2, 0.08, 0.005), sp + Vector3(0, 0.2, -0.13), Color("f4f1ea"))
		Props.label(bureau, "1204-K\nHAÇLILAR", sp + Vector3(0, 0.2, -0.134), 24, Color("2a4a8a"), Vector3(0, 180, 0), 0.18)


## Bölümün adı ilk yer kurulduktan sonra yazar: kart önce çıkınca ardından ikinci bir "Yükleniyor" (Büro: 12 sn) geliyordu
var _bolum_karti := false

func _title(key: String) -> void:
	hud.set_fade(1.0)
	if _bolum_karti:
		_bolum_karti = false
		await hud.card([[tr("UI_CH15_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH15_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
		hud.clear_card()
	await hud.card([[tr(key), 30, Color("f2e6c9")]], 1.6)
	hud.clear_card()


## Nihat'ın altındaki makam koltuğu: odanın modelindeki koltuk masanın yanında duruyor, o havada oturuyordu
func _makam_koltugu(p: Vector3) -> void:
	var o: RefCounted = preload("res://scripts/level/ofis.gd").new()
	preload("res://scripts/level/cadde77.gd").koltuk77(o, Vector3(p.x, 0, p.z + 0.06), PI)
	o.kur(bureau)


func _nihat_person() -> Person:
	return Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
		"hair": Color("3a2a1e"), "skin": Color("ecb892")})


func _tolga_person(pyjama := false) -> Person:
	return Person.new({"face": "tolga", "coat": Color("7fa7d6") if pyjama else Color("23262d"), "pants": Color("7fa7d6") if pyjama else Color("23262d"),
		"hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})


func _wait(s: float) -> void:
	if GameState.autotest and not GameState.pace:
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout      # duraklatmada akmaz


## Replik sesinin süresi (yoksa varsayılan) + kısa ara.
func _voice_len(key: String, fallback: float) -> float:
	var vs := hud.voice_stream(GameState.line_variant(key))
	return GameState.voice_len(vs) + 0.25 if vs else fallback


func _autotest_report() -> void:
	var expected: String = {"": "ordinary_monday", "missed": "empty_desk", "wrong": "late_by_49_years", "wrong_recall": "late_by_49_years",
		"wrong_stay": "another_year", "recruit": "night_shift",
		"w4": "sultans_repair", "forge": "off_the_books", "resign": "time_repair", "newmodel": "new_model",
		"pyjama": "pyjama_rescue", "stay": "two_neighbours", "leblebi": "nobody_noticed", "fixed": "fixed_mostly",
		"liar": "ordinary_monday", "boom": "big_bang", "gunner": "master_gunner",
		"w6": "envoy_to_venice", "w13": "tunnel_truce", "w8": "bureau_founding", "founder": "founding_member", "w7": "sultans_table", "w10": "one_more_year", "w11": "long_wait", "w12": "missing_paperwork", "sealed": "sealed_garage", "evening": "one_evening", "eaves": "eaves_child", "water": "water_bearer", "fates": "ordinary_monday", "card": "ordinary_monday",
		"people": "ordinary_monday", "people_osm": "ordinary_monday"}[GameState.autotest_variant]
	if GameState.autotest_variant == "" and T == "T3":
		expected = "late_by_49_years"     # zincirle gelen T3 (Bölüm 13 wrong_next): varsayılan seçim geri çağrı
	var ok: bool = final_id == expected and GameState.chapter_outcomes.get(15, "") == final_id
	ok = ok and _card_found == (GameState.autotest_variant == "card")
	# Eşyaların Akıbeti: bant ve leblebi bitti, küp Hüseyin'de, kolonya çantada; her birinin 2026 izi var
	# Tolga dönmese de sıkılan kolonyanın izi sözlükte kalır; hiç kullanılmamışsa yazılmaz (tests/_cevre/fates_dene)
	if GameState.autotest_variant == "fates":
		ok = ok and ItemFates.journey("tape")["end"] == "empty" and ItemFates.journey("cube")["end"] == "given" \
			and ItemFates.journey("cologne")["end"] == "kept" and ItemFates.trace("tape") != "" and ItemFates.trace("cube") != "" \
			and ItemFates.journey("spare_fez")["end"] == "given" and ItemFates.trace("spare_fez") != "" \
			and ItemFates.journey("guest_pass")["end"] == "kept" and ItemFates.trace("guest_pass") == tr("FATE26_GUEST_PASS_PASS_25") \
			and ItemFates.journey("lighter")["end"] == "kept" and ItemFates.trace("lighter") == tr("FATE26_LIGHTER_GIUST_BACK_26") \
			and ItemFates.journey("tezkire")["end"] == "kept" and ItemFates.trace("tezkire") == tr("FATE26_TEZKIRE_ISIDORE_26") \
			and ItemFates.journey("thermos")["end"] == "given" and ItemFates.trace("thermos") == tr("FATE26_THERMOS_KADRI_SOUP_24O") \
			and ItemFates.trace("lighter", false) == "" and ItemFates.trace("cologne", false) == tr("FATE26_COLOGNE_LUTFI_COLOGNE_6A") and ItemFates.trace("guest_pass", false) == "" \
			and ItemFates.trace("tezkire", false, false) == tr("FATE26_TEZKIRE_ISIDORE_26") and ItemFates.trace("tape", false, false) != "" \
			and ItemFates.trace("lighter", true, true, "lighter") == tr("UI_CH15_HATIRA_KART") % tr(Items.name_key("lighter")) \
			and ItemFates.trace("lighter", true, true, "") == tr("FATE26_LIGHTER_GIUST_BACK_26")
	# İnsanların Akıbeti: yalnız Tolga'nın dokunduğu kişiler, adımları oynanış sırasıyla; Bizans tarafı iki kâğıt
	var people := {}
	for p: Dictionary in PeopleFates.people():
		people[p["name"]] = p
	if GameState.autotest_variant == "people":
		ok = ok and people.size() == 10 and _people_pages == 2 and not people.has("PF_GENOESE") and not people.has("PF_ALI") \
			and people["PF_TWINS"]["steps"] == ["PF_TWINS_FRIENDS", "PF_TWINS_FEZ", "PF_TWINS_VOUCH"] \
			and people["PF_KADRI"]["steps"] == ["PF_KADRI_APPRENTICE"] \
			and people["PF_NIKO"]["steps"] == ["PF_NIKO_FRIEND", "PF_NIKO_CHAIN", "PF_NIKO_LANTERN", "PF_NIKO_BREACH", "PF_NIKO_KID"] \
			and people["PF_GIUST"]["steps"] == ["PF_GIUST_WARNED", "PF_GIUST_WARN_HURT"] and people["PF_GIUST"]["trace"] == "PF26_GIUST" \
			and people["PF_SAILORS"]["steps"].size() == 2 and people["PF_BRIG"]["trace"] == "PF26_BRIG_SAILED" \
			and people["PF_BRIG"]["steps"] == ["PF_BRIG_TEZKIRE", "PF_BRIG_FLEE", "PF_BRIG_SAILED"] \
			and people["PF_KASIM"]["steps"] == ["PF_KASIM_TALK", "PF_KASIM_FREE"] \
			and people["PF_ISMAIL"]["steps"] == ["PF_ISMAIL_LETTER"] and people["PF_ISMAIL"]["trace"] == "" \
			and people["PF_MARCO"]["steps"] == ["PF_MARCO_EAVES", "PF_MARCO_CANDLE"] \
			and people["PF_ISIDORE"]["steps"] == ["PF_ISIDORE_LITURGY", "PF_ISIDORE_KASIM", "PF_ISIDORE_ROME"] \
			and people["PF_ISIDORE"]["trace"] == "PF26_ISIDORE_KASIM"
	elif GameState.autotest_variant == "people_osm":
		ok = ok and _people_pages == 1 and not people.has("PF_NIKO") and not people.has("PF_ISIDORE") \
			and people["PF_TWINS"]["steps"] == ["PF_TWINS_FRIENDS", "PF_TWINS_BRIDGE", "PF_TWINS_TOWER"] \
			and people["PF_KADRI"]["steps"] == ["PF_KADRI_APPRENTICE", "PF_KADRI_FEAST", "PF_KADRI_BUCKETS", "PF_KADRI_SOUP", "PF_KADRI_WATER"] \
			and people["PF_URBAN"]["steps"] == ["PF_URBAN_NAME_1", "PF_URBAN_TAPE_20O"] and people["PF_URBAN"]["trace"] == "PF26_URBAN_NAME_1" \
			and people["PF_ALI"]["steps"] == ["PF_ALI_HIT", "PF_ALI_MARKSMAN"] \
			and people["PF_GENOESE"]["steps"] == ["PF_GENOESE_FOUND", "PF_GENOESE_REFUSE", "PF_GENOESE_STAYED"]
	if T == "T3" and bool(GameState.flags.get("recalled_1977", false)) != (final_id == "late_by_49_years"):
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, final_id])
	print("AUTOTEST %s chapter=15 variant=%s final=%s T=%s H=%s N=%s W=%s fixed=%s" % ["PASS" if ok else "FAIL",
		GameState.autotest_variant, final_id, T, H, N, W, str(fixed)])
	get_tree().quit(0 if ok else 1)


func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	# Garaj ve Nihat'ın masası
	garage = Garage.new()
	add_child(garage)
	garage.spin = 0.0
	var hk := Hikmet.new()
	hk.position = Garage.HIKMET_POS
	add_child(hk)
	hk.rig.activity = "sit"
	Esya.tabure(garage, Garage.HIKMET_POS + Vector3(0, 0, -0.2))
	_tea_table()
	_cam(Garage.SPAWN_POS + Vector3(0.4, 0.0, 0.4), Garage.PLATFORM_POS + Vector3(-0.6, 1.2, 0))
	await get_tree().create_timer(0.8, false).timeout
	hud.bark("SPK_HIKMET", "D15_G_H1", 30.0)
	await _shot("c15_00a_garaj.png")
	garage.queue_free()
	hk.queue_free()
	bureau = Bureau.new()
	add_child(bureau)
	var nh := _nihat_person()
	nh.position = Vector3(0.0, 0, 5.2)
	nh.rotation.y = PI
	add_child(nh)
	nh.set_activity("sit")
	_desk_files()
	_cam(Vector3(0.9, 0.0, 1.8), Vector3(0, 1.3, 4.6))
	await get_tree().create_timer(0.8, false).timeout
	hud.bark("SPK_NIHAT", "D15_N_N1", 30.0)
	await _shot("c15_00b_nihat.png")
	bureau.queue_free()
	nh.queue_free()
	await get_tree().process_frame
	monday = Monday.new("W2", false)
	add_child(monday)
	monday.bus.position = Monday.STOP + Vector3(-9.5, 0, 1.2)
	_cam(Monday.STOP + Vector3(1.5, 0.13, 6.0), Monday.STOP + Vector3(2.5, 2.4, -4.2))
	await get_tree().create_timer(0.8, false).timeout
	hud.bark("SPK_TOLGA", "D15_S_W2", 30.0)
	await _shot("c15_01_leblebipolis.png")
	_cam(Monday.MEET_CAM, monday.manager.global_position + Vector3(0, 1.2, 0))
	monday.manager.talking = true
	hud.bark("SPK_TOLGA", "D15_O_IDK", 30.0)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c15_02_bilmiyorum.png")
	hud.bark("", "", 0.01)
	hud.set_fade(0.72)
	await hud.card([[tr("UI_CH15_FINAL_ORDINARY_MONDAY"), 50, Color("ffd24a")], [tr("UI_CH15_FINAL_ORDINARY_MONDAY_SUB"), 20, Color(1, 1, 1, 0.8)],
		["", 12, Color.WHITE], [tr("UI_CH15_FATE_T") % tr("FATE_T1"), 20, Color("8ecbff")], [tr("UI_CH15_FATE_H") % tr("FATE_H1"), 20, Color("ffc98a")],
		[tr("UI_CH15_FATE_N") % tr("FATE_N1"), 20, Color("c9b8ff")], [tr("UI_CH15_FATE_W") % tr("FATE_W1"), 20, Color("f2e6c9")]], 0.1)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c15_03_final.png")
	get_tree().quit()


## Surda 570 yıllık bant: heyet gecesi gedik (10H) ya da 7 Mayıs gecesi gedik (20.2) bantlandıysa.
func _wall_tape() -> bool:
	return GameState.flags.get("breach_taped", false) or GameState.flags.get("breach_night_taped", false)


## Final kartının alt yazısı yalnız gerçekten yaşananı anar: dolaptaki kaftan, surdaki bant, leblebili pilav.
func _final_sub_key() -> String:
	return preload("res://scripts/ui/final_review.gd").sub_key(final_id, H)


## Leblebili dünya izleri yalnız leblebi gerçekten 1453'e girdiyse: Kadri'nin pilavı (Bölüm 6/10Z), tüneldeki leblebi (10L).
func _peas_key(key: String) -> String:
	# W4'e Mühendisler Meclisi'yle (12.6) gelindiyse Hikmet de onarımdaydı: "benden iyi tamir etmiş" denmez
	if key in ["D15_G_W4", "D15_S_W4"] and str(GameState.chapter_outcomes.get(12, "")) == "12.6":
		return key + "_MECLIS"
	if key in ["D15_G_W7", "D15_S_W7"] and not GameState.flags.get("leblebi_given", false):
		return key + "_PLAIN"
	if key == "D15_G_W13" and not GameState.flags.get("tunnel_leblebi", false):
		return key + "_PLAIN"
	return key
