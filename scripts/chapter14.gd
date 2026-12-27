extends Node3D
## Bölüm 14 — Son Form (Nihat · Zaman Bürosu, zamanın dışında). CHAPTERS Bölüm 14.
##
## Nihat vaka raporunu yazar. Rapor dünyayı belirler. Daktiloda yazılabilecek raporlar Nihat'ın
## yolculuğuna göre açılır:
##   14.1 "Tarih düzeltildi."                        her zaman (Kurala sadık, N1)
##   14.2 "Rapor tahrifatı."                          Nihat Kuralsızsa (N2)
##   14.3 "Tolga Bey'in Büro'ya alınmasını öneririm."  Tolga tutuklandıysa (11.1) → T4
##   14.4 İstifa.                                     Hikmet ↔ Nihat Dost ya da Ortaksa → N4
##   14.5 (Yeni model Nihat) Rapor otomatik "düzeltildi"  Nihat görevden alındıysa (N3)
## Tutuklandıysa önce Bekleme Salonu: Tolga, 4.582.119 numaralı sırada.
## Dallanma v3 §4: kuşatma oynandıysa Saniye tanığın Hasar Tespit Dosyası'nı getirir; sicil (iyi ve kötü sayfalar) kartta
## görünür, Nihat'ın yorumu ve öneri raporunun cümlesi sicile göre değişir.
##   --autotest[=forge|recruit|resign|newmodel|wrong|sicil_good|sicil_bad|recruit_bad]   (varsayılan: 14.1; wrong: Tolga
##   1977'de, T3; sicil_*: dosyaya kuşatma sayfaları konur; recruit_bad: kötü sicille öneri)
## Nihat raporu masasında yazar: masanın arkasından dolaşıp sandalyesine oturur, daktilonun başında kalır.

const Esya := preload("res://scripts/level/buro_esya.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const YururSoz := preload("res://scripts/level/yurur_soz.gd")
const RaporYaz := preload("res://scripts/level/rapor_yaz.gd")
const SonRapor := preload("res://scripts/level/son_rapor.gd")
const VakaDosya := preload("res://scripts/level/vaka_dosya.gd")
var bureau: Bureau
var player: Player
var hud: Hud
var _outcome := ""
var _sicil_31 := ""          # Nihat'ın raporundaki Cuma satırı (31O.1 / 31O.2), söylendiyse
var _sicil_tier := ""         # Siege.sicil_tier(): good / mid / bad ("" kuşatma oynanmadıysa)
var tolga_npc: Person
var _rapor: SonRapor           # daktiloda duran, yazılan, mühürlenen, Saniye'nin okuduğu tek kâğıt
var _foto: Texture2D           # vaka dosyasındaki Tolga
var _ek: Array[String] = []    # Nihat'ın "yazıyorum" dediği cümleler: rapora da yazılır


func _ready() -> void:
	GameState.snapshot(14)
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.hand_style = "nihat"   # Nihat oynanır: Tolga'nın çantası elde olmaz
	add_child(player)
	player.frozen = true
	player.show_remote(true)      # Nihat'ın eli: kâğıt takar, mühür basar, rozet bırakır (tarayıcının burada işi yok: cepte)
	hud.set_nihat_mode(true)
	hud.set_fez(false)
	hud.meters.loyalty = float(GameState.flags.get("sadakat", 60))
	hud.meters._shown_loyalty = hud.meters.loyalty
	bureau = Bureau.new()
	add_child(bureau)
	player.global_position = Bureau.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(Vector3(0, 1.2, 4.3))
	bureau.mufide.look_target = player
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	match GameState.autotest_variant:
		"forge":
			GameState.flags["nihat_rulefree"] = true
		"recruit":
			GameState.flags["tolga_arrested"] = true
			GameState.chapter_outcomes[11] = "11.1"
		"resign":
			GameState.flags["hn_rel"] = 1
		"newmodel":
			GameState.flags["nihat_dismissed"] = true
		"wrong":
			GameState.flags["tolga_fate"] = "T3"
		"sicil_good", "sicil_bad", "recruit_bad":
			var bad := GameState.autotest_variant != "sicil_good"
			var d := {}
			for ch: int in [29, 17, 20, 30, 22, 24, 26]:
				d[str(ch)] = {"photo": "", "note": ""}
				GameState.chapter_outcomes[ch] = "%d.%d" % [ch, 2 if bad and ch != 26 else 1]
			# Cuma (31o): fethin ertesi üç gün; Nihat raporuna bir satır daha yazar
			d["31"] = {"photo": "", "note": ""}
			GameState.chapter_outcomes[31] = "31O.2" if bad else "31O.1"
			GameState.flags["dossier"] = d
			if GameState.autotest_variant == "recruit_bad":
				GameState.flags["tolga_arrested"] = true
				GameState.chapter_outcomes[11] = "11.1"


func _run() -> void:
	hud.set_fade(1.0)
	var model: bool = GameState.flags.get("nihat_dismissed", false)
	await hud.card([[tr("UI_CH14_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH14_SUB_NEW" if model else "UI_CH14_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	SonRapor.eski_sayfayi_cikar(bureau)
	_rapor = SonRapor.new()
	_rapor.kur(bureau)
	_foto = await VakaDosya.vesikalik(hud)
	if not GameState.autotest and GameState.shots_dir == "":      # imleç ekranda duruyor, fareyle bakılamıyordu
		preload("res://scripts/autoload/fare.gd").kilitle()
	var tutuklu: bool = not model and GameState.flags.get("tolga_arrested", false)
	if tutuklu:
		_salon_kur()      # koridorun ucunda baştan yerinde: oyuncu yürürken gözünün önünde kurulmaz
	await hud.fade_to(0.0, 1.0)
	if model:
		await _new_model()
	else:
		if tutuklu:
			await _waiting_room()
			_oda_isleri()
			await _odaya_don()
		else:
			_sinir = ODA
			_oda_isleri()
			await YururSoz.oyna(hud, player, [["SPK_NIHAT", "D14_N_01"]])
		await _desk()
		hud.set_objective("")
	await _end_chapter()


## N3: Yeni model Nihat. Rapor kendiliğinden yazılır; eskisinin masada bir notu vardır.
func _new_model() -> void:
	# Eskisinin notu baştan masada, koltuğun önünde (Saniye "bir not var" dedikten sonra yoktan beliriyordu)
	var np := Vector3(0.74, 0.828, 4.64)
	_not = Node3D.new()
	_not.position = np
	bureau.add_child(_not)
	if Mutfak.esya(_not, "esya/el/esya_not_yapragi", Vector3.ZERO, Vector3(0.12, 0.004, 0.16), 98.0, {"e": Mutfak.YATIK}) == null:
		Props.box(_not, Vector3(0.16, 0.004, 0.12), Vector3.ZERO, Color("f4eed8"), Vector3(0, 8, 0))
	Props.label(_not, "Kırmızımsı.", Vector3(0, 0.004, 0), 20, Color("8a2020"), Vector3(-90, 8, 0), 0.14)
	_oda_isleri(true)
	await _mufide_at_door()
	await hud.say_chain([["SPK_MUFIDE", "D14_M_NEW_1"]])
	await _oturmayi_bekle()
	player.face(np)
	_note_in_hand()
	await _n("D14_NN_2")
	await _say("SPK_MUFIDE", "D14_M_NEW_3")
	await _n("D14_NN_4")
	await _yazdir(tr("UI_CH14_R_FIXED"), false)
	await _turn_to(np)
	# "(Notu çöpe atmaz...)": sahne notu Nihat'ın balonunda mırıltıyla okunuyordu; sessiz bir ara yazı
	await hud.card([[tr("D14_NN_5"), 22, Color(1, 1, 1, 0.8)]], 2.4)
	hud.clear_card()
	GameState.flags["nihat_fate"] = "N3"
	GameState.flags["world_fixed"] = true
	_outcome = "14.5"


## Bekleme Salonu'nun uzayan sırası: koridorun çağlar salonuna açılan kısmı
func _salon_kur() -> void:
	tolga_npc = Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})
	tolga_npc.position = Vector3(1.4, 0, -46.0)
	tolga_npc.rotation.y = -PI / 2.0
	tolga_npc.look_target = player
	add_child(tolga_npc)
	if Esya.acik():
		Esya.bank(self, Vector3(1.57, 0, -45.6), -90.0, 2.4)
		Esya.numarator(self, Vector3(2.0, 2.3, -46.0), -90.0, 1.5, 0.42)
	else:
		Props.box(self, Vector3(0.5, 0.45, 2.4), Vector3(1.55, 0.22, -46.0), Color("6a4a30"))
	Props.label(self, "4.582.119", Vector3(1.878 if Esya.acik() else 1.9, 2.3, -46.0), 40, Color("ffd08a"), Vector3(0, -90, 0), 1.2)
	tolga_npc.set_activity("sit")      # yalnız rig.activity yazılınca kişi ayakta sayılıyordu
	_waiting_crowd()


## 11.1: önce sıradaki Tolga. Nihat odasından çıkar, koridoru oyuncu yürür (44 m kararmayla atlanıyor, konuşma bitince yine
## kararmayla masasına konuyordu); ilk sözü yolda duyulur, yanına varınca konuşurlar, dönüşü de yürür.
func _waiting_room() -> void:
	player.frozen = false
	if GameState.autotest:
		await hud.say("SPK_NIHAT", "D14_N_01")
		player.global_position = Vector3(-0.3, 0.05, -42.6)
		player.face(tolga_npc.global_position + Vector3(0, 1.0, 0))
	else:
		hud.set_objective(tr("UI_OBJ14_WAIT"), tolga_npc, 0.9)
		hud.soz_akisi([["SPK_NIHAT", "D14_N_01"]])
		while player.global_position.distance_to(tolga_npc.global_position) > 2.8:
			await get_tree().process_frame
		await hud.soz_bitsin()
		hud.set_objective("")
	var satir: Array = [["SPK_TOLGA", "D14_T_W1"], ["SPK_NIHAT", "D14_N_W2"],
		["SPK_TOLGA", "D14_T_W3" if GameState.flags.get("sinerji", false) else "D14_T_W3_NOSINERJI"],      # tavuk yalnız Sinerji yolunda
		["SPK_NIHAT", "D14_N_W4"]]
	# 1444 dipnotu "sizinki", "kurdurmuşsunuz" diye Tolga'ya söylenir: odada Saniye'ye değil, burada yüzüne
	if Siege.sicil_tier() != "" and _edirne_tolgaya():
		satir.append(["SPK_NIHAT", "D14_N_SICIL_EDIRNE_" + _edirne()])
	await YururSoz.oyna(hud, player, satir, tolga_npc, 6.0)
	if GameState.autotest:
		player.global_position = Bureau.SPAWN_POS + Vector3(0, 0.05, 0)
		player.face(Vector3(0, 1.2, 4.3))


## Koridordan odasına kendi yürür; hedef (boru kolu) yolu gösterir. Eşiği geçince oda yeniden "odadan çıkılmaz" olur, Saniye o
## zaman gelir (kapının önünde, koridordaki oyuncunun gözü önünde beliriyordu)
func _odaya_don() -> void:
	while not GameState.autotest and player.global_position.z < ODA.position.y + 0.5:
		await get_tree().process_frame
	_sinir = ODA


## Masanın arkası: odanın döner koltuğu (ortası 1.0, 5.35; eskiden 1 m yanındaki boş yere oturuluyordu), daktilo (0.45, 0.82,
## 4.25), tuşları koltuğa dönük.
const CHAIR := Vector3(0.97, 0.05, 5.30)
const EGIL := Vector3(0.70, 0.05, 4.95)         # yazarken daktiloya eğilir: kâğıttaki satırlar okunur
const DAKTILO := Vector3(0.45, 1.15, 4.12)      # kâğıdın üst ucu: rapor yazısı üstte, daktilo altında kalır
const BEHIND_DESK := Vector3(1.5, 0.05, 5.2)


## Nihat masanın sağından dolaşıp sandalyenin yanına yürür (masanın önünde, ziyaretçi tarafında oturmasın).
func _walk_to_chair() -> void:
	for p: Vector3 in [Vector3(1.55, 0.05, 2.9), BEHIND_DESK]:
		await _turn_to(p + Vector3(0, 1.4, 0))       # yumuşak dönüş (kamera bir anda ~120° dönüyordu)
		var secs := player.global_position.distance_to(p) / 1.6
		var tw := create_tween()
		tw.tween_property(player, "global_position", p, 0.05 if GameState.autotest else secs)
		if not GameState.autotest:
			for k in int(secs / 0.42):        # ahşap döşemede adımlar (tween yürüyüşü sessizdi)
				get_tree().create_timer(k * 0.42, false).timeout.connect(Audio.sfx.bind("footstep_wood_%d" % (k % 4 + 1), -12.0))
		await tw.finished


func _turn_to(p: Vector3) -> void:
	if GameState.autotest and not GameState.pace:
		player.face(p)
		return
	var to := p - player.global_position
	var yaw := atan2(-to.x, -to.z)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(yaw - player.rotation.y, -PI, PI), 0.35)
	tw.tween_property(player.camera, "rotation:x", atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), 0.35)
	await tw.finished


## Sandalyeye oturur: göz oturma yüksekliğinde, yüzü daktiloya.
func _sit_at_desk() -> void:
	player.frozen = true      # oturanın önündeki daktiloda "Kullan (E)" yazmasın
	player.velocity = Vector3.ZERO
	var tw := create_tween()
	tw.tween_property(player, "global_position", CHAIR, 0.05 if GameState.autotest else 0.7)
	player.face(DAKTILO)
	await tw.finished
	player.sit_view(true)
	Audio.sfx("gicir_ince", -3.5, 1.07)          # sandalye
	if not GameState.autotest:
		await get_tree().create_timer(0.5, false).timeout      # duraklatmada akmaz
	await _turn_to(DAKTILO)


## Pnömatik boru: kapsül tavandan masanın köşesine iner, içinden dosya çıkar (boru bölüm boyunca işlevsizdi).
func _tube_delivery() -> void:
	_sicil_dosya = VakaDosya.sicil_kur(bureau, SICIL)
	_sicil_dosya.visible = false
	while _oturuyor:
		await get_tree().process_frame
	if player.frozen:
		await _turn_to(Vector3(bureau.capsule.global_position.x, 1.3, bureau.capsule.global_position.z))      # masada otururken kapsüle döner
	await _kapsul_in(_sicil_dosya)
	# Dosyayı oyuncu açar: ayaktaysa masaya yürür, oturuyorsa önündedir
	if _oturdu:
		player.face(_sicil_dosya.global_position + Vector3(0, 0.1, 0))
		await _press_e("UI_PROMPT3_FILE")
	elif not GameState.autotest:
		if not _vaka:      # kolu çekmeden gelen kapsül iki dosyayı birden getirir
			_vaka = true
			bureau._handlers.erase(BORU)
			bureau.file_node.visible = true
			bureau.dosya_katman(2)
		_dosya_bekler = true
		_hedef()
		while _dosya_bekler:
			await get_tree().process_frame
		_hedef()
	player.hand_gesture("reach")


## Eskisinin notu elde: "Kırmızımsı." okunur boyda (masada uzaktan okunmuyordu).
func _note_in_hand() -> void:
	_not.visible = false      # masadaki kopyası da duruyordu: aynı anda iki not
	var n := Node3D.new()
	Props.box(n, Vector3(0.16, 0.12, 0.003), Vector3.ZERO, Color("f4eed8"))
	EsyaModel.k38_el(n, "not_kagidi")
	Props.label(n, "Kırmızımsı.", Vector3(0, 0, 0.002), 32, Color("8a2020"), Vector3.ZERO, 0.11)
	Props.strip_outlines(n)
	player.hold_model(n)
	n.position = Vector3(0.0, -0.06, -0.28)
	Audio.sfx("paper_tear", -16.0, 1.6)
	get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else 3.2, false).timeout.connect(func():
		_not.visible = true
		if is_instance_valid(n):
			n.queue_free())


## Saniye Hanım Nihat'ın odasının kapısına gelir ("Kapıdan" der).
func _mufide_at_door() -> void:
	# Eşiğin iç yanında durur: tam eşikteyken konuşma kartının kamerası odayı engel sayıp kulağını gösteriyordu
	if bureau.mufide.position.distance_to(Vector3(0.15, 0, 0.3)) > 0.5:
		Audio.sfx("kapi_oda", -3.5, 1.04)       # "Kapıdan": kapı aralanır
		# Kapı duvarının arkasından girer: yeri 26 m ötedeydi, duvarların içinden koşar hızda geliyor, sözünü görünmeden söylüyordu
		var bas: Vector3 = bureau.mufide.get_parent().to_global(Vector3(1.4, 0, -1.9))
		bureau.mufide.discount_move(bas - bureau.mufide.global_position)
		bureau.mufide.global_position = bas
		# Kapı arkada kaldıysa bakış bir kez oraya döner: "(Kapıdan) Nihat Bey" derken Saniye hiç görünmüyordu
		var esik: Vector3 = bureau.mufide.get_parent().to_global(Vector3(0.15, 1.5, 0.3))
		var f: Vector3 = esik - player.camera.global_position
		if player.frozen or (-player.camera.global_transform.basis.z).angle_to(f) > deg_to_rad(38.0):
			_turn_to(esik)
	await Stage.approach(bureau.mufide, bureau.mufide.get_parent().to_global(Vector3(0.15, 0, 0.3)), 0.0, 1.3)
	bureau.mufide.face_toward(bureau.mufide.get_parent().to_global(Vector3(0, 0, 3.0)))
	bureau.mufide.look_target = player


## Bekleme Salonu: her çağdan sıra bekleyenler. Tolga'nın yanında 1204'ten beri bekleyen bir Haçlı şövalyesi
## ("Burada biri 1204'ten beri bekliyormuş"); karşı bankta bir keşiş, peçeli bir kadın, 1920'lerden şapkalı bir adam.
## Duvarda numaratör: şu an 1453 (Büro'nun bekleme odasındaki gibi, hiç değişmez). Tolga 4.582.119.
func _waiting_crowd() -> void:
	if Esya.acik():
		Esya.bank(self, Vector3(1.57, 0, -50.0), -90.0, 2.6)
		Esya.bank(self, Vector3(-1.57, 0, -49.4), 90.0, 2.6)
	else:
		Props.box(self, Vector3(0.5, 0.45, 2.6), Vector3(1.55, 0.22, -50.0), Color("6a4a30"))
		Props.box(self, Vector3(0.5, 0.45, 2.6), Vector3(-1.55, 0.22, -49.4), Color("6a4a30"))
	var who := [
		[Vector3(1.4, 0, -44.9), -PI / 2.0, {"coat": Color("e8e4d8"), "pants": Color("7a7a80"), "hat": "helm", "beard": true, "skin": Color("e8c0a0")}, "cross"],
		[Vector3(1.4, 0, -49.3), -PI / 2.0, {"coat": Color("3a3028"), "robe": Color("3a3028"), "pants": Color("3a3028"), "hat": "hood", "beard": true, "skin": Color("d8b090")}, ""],
		[Vector3(1.4, 0, -50.7), -PI / 2.0, {"coat": Color("2a4a6a"), "pants": Color("2a2a30"), "skirt": true, "hat": "veil", "skin": Color("e8c0a0")}, ""],
		[Vector3(-1.4, 0, -48.9), PI / 2.0, {"coat": Color("6a5a48"), "pants": Color("4a4038"), "hat": "fedora", "mustache": true, "skin": Color("e0b08a")}, "paper"],
		[Vector3(-1.4, 0, -49.9), PI / 2.0, {"coat": Color("8a2b22"), "pants": Color("2a2a30"), "hat": "fez", "mustache": true, "skin": Color("d8a070")}, ""],
	]
	for e in who:
		var p := Person.new(e[2])
		p.set_meta("gderi_tip", "cag_hayaleti")      # G25b: kadro modeli tipi
		# kadro7: Haçlı, keşiş, peçeli Bizanslı, 1920 fötrlü, fesli efendi (GDeri açıkken; model yoksa eski bebek)
		p.set_meta("gderi_model", ["hacli_sovalye", "biz_kesis", "bizans_pecheli", "fotrlu_1920", "fesli_efendi"][who.find(e)])
		p.position = e[0]
		p.rotation.y = e[1]
		p.set_meta("no_talk", true)
		add_child(p)
		p.set_activity("sit")      # yalnız rig'e yazılınca gazete eline verilen adam ayağa kalkıp bankın içinde duruyordu
		match e[3]:
			"cross" when not (load("res://scripts/npc/g_deri.gd") as GDScript).acik():      # modelli şövalyenin cüppesinde haç zaten dikili
				Props.box(p, Vector3(0.07, 0.4, 0.02), Vector3(0, 1.05, 0.25), Color("b3262d"))
				Props.box(p, Vector3(0.26, 0.07, 0.02), Vector3(0, 1.13, 0.25), Color("b3262d"))
			"paper":
				var pp := Node3D.new()
				Esya.gazete_el(pp, 14)
				# Gazete, adam yerine oturunca eline geçer: eşya gövdeyi kilitliyor, oturuş yarım kalıp bankın içinde ayakta duruyordu
				pp.visible = false
				p.add_child(pp)
				get_tree().create_timer(1.4, false).timeout.connect(func() -> void:
					if is_instance_valid(p) and is_instance_valid(pp):
						pp.visible = true
						p.hold_item(pp, true))
	# Numaratör: kırmızı rakamlar, siyah kutu
	if Esya.acik():
		Esya.numarator(self, Vector3(-2.0, 2.62, -44.8), 90.0, 1.2, 0.5)      # duvar lambasının üstünde (abajuru rakamların önüne giriyordu)
		Esya.levha(self, Vector3(-1.996, 3.0, -44.8), 90.0, 1.24, 0.17)
	else:
		Props.box(self, Vector3(0.1, 0.5, 1.2), Vector3(-1.9, 2.4, -44.8), Color("15171c"))
	Props.label(self, "1453", Vector3(-1.878, 2.62, -44.8) if Esya.acik() else Vector3(-1.84, 2.4, -44.8), 64, Color("ff3a2a"), Vector3(0, 90, 0), 0.9)
	Props.label(self, "ŞU ANKİ NUMARA", Vector3(-1.972, 3.0, -44.8) if Esya.acik() else Vector3(-1.84, 2.8, -44.8), 22, Color("f2e6c9"), Vector3(0, 90, 0), 1.2)


func _desk() -> void:
	if GameState.autotest:
		hud.set_objective(tr("UI_OBJ14"))
	# Saniye Hanım kapıda belirir; sözleri Nihat odadaki işini yaparken akar. T3: Tolga 1453'te değil, 1977'de (Bölüm 13, yanlış yıl)
	var t3: bool = GameState.flags.get("tolga_fate", "") == "T3"
	_t3_bekler = t3 and not GameState.autotest
	if GameState.autotest:
		await _kapsul_in()
	await _mufide_at_door()
	if not GameState.autotest:
		await get_tree().create_timer(0.6, false).timeout      # odaya dönmeden konuşunca kartta kulağı görünüyordu
	var satir: Array = [["SPK_MUFIDE", "D14_M_02"], ["SPK_NIHAT", "D14_N_03"]]      # "Yukarısı bekliyor" → "Yukarısı hep bekler" (araya hava sahası dosyası giriyordu)
	# Uçarken görüldüyse: hava sahası ihlali dosyası
	if int(GameState.flags.get("nihat_seen", 0)) > 0:
		satir.append(["SPK_MUFIDE", "D14_M_SEEN_LEGEND" if GameState.flags.get("flying_legend", false) else "D14_M_SEEN"])
		satir.append(["SPK_NIHAT", "D14_N_SEEN"])
	await hud.say_chain(satir)
	await _sicil()
	if t3:
		# "(Kapıdan, bir dosya daha uzatır)": Nihat kapıya gelip alır; oyalanırsa Saniye bir adım gelir, dosya elden ele
		var t := 0.0
		while not GameState.autotest and t < 15.0 and player.global_position.distance_to(bureau.mufide.global_position) > 1.9:
			await get_tree().process_frame
			if not get_tree().paused:
				t += get_process_delta_time()
		player.frozen = true
		player.velocity = Vector3.ZERO
		await Stage.approach(bureau.mufide, player.global_position, 1.1, 1.3)
		player.face(bureau.mufide.global_position + Vector3(0, 1.4, 0))
		await Handover.take_from(self, player, bureau.mufide, Handover.form_model(), "form", 2.2)
		player.frozen = false
		_t3_bekler = false
		_hedef()
		_ek.append("UI_CH14_EK_T3")
		await hud.say_chain([["SPK_MUFIDE", "D14_M_T3"], ["SPK_NIHAT", "D14_N_T3"]])
	# Form Z-1 masanın üstünde, tam karşıda: Saniye susunca bakış bir kez ona döner, söz o an gelir; yürümek serbest. Eskiden
	# masanın arkasına geçilince, dibinden ve yandan görünürken söyleniyordu
	# Sicil yorumu sürerken dönülüyor, söz geldiğinde oyuncu oturmuş kapıya bakıyordu: önce yorum biter, sonra belgeye bakılır
	if not _oturuyor and not _oturdu:
		_z1_bekler = not GameState.autotest
		_hedef()
		while _z1_bekler and hud.chain_busy():
			await get_tree().process_frame
		_donuyor = true
		await Stage.oyuncu_don(player, Vector3(0, 1.95, 5.8), 0.7)
		_donuyor = false
	await hud.say_chain([["SPK_NIHAT", _z1_key()]])
	_z1_bekler = false
	_saniye_bitti = true
	_hedef()
	await _oturmayi_bekle()
	await _turn_to(DAKTILO)
	# Açık raporlar
	var keys: Array = ["UI_CH14_R_FIXED_OPT"]
	var ids: Array = ["fixed"]
	if GameState.flags.get("nihat_rulefree", false):
		keys.append("UI_CH14_R_FORGE_OPT")
		ids.append("forge")
	# Öneri: tutuklu Tolga, ya da 10A'da (Bizans) Büro'nun yanında kalan Tolga. 1453'te (T2) ya da 1977'de (T3) kalmış
	# Tolga Büro'da değildir: o öneri yok.
	# 10A.2'de Tolga Form Z-1'i son anda reddetti: ona öneri yok (metin "ilk denemede imzaladı" diyordu)
	var at_bureau: bool = GameState.flags.get("tolga_arrested", false) \
		or (GameState.chapter_outcomes.get(10, "").begins_with("10A") and GameState.flags.get("tolga_fate", "T1") in ["T1", ""]
			and not GameState.flags.get("refused_bureau", false))
	if at_bureau:
		keys.append("UI_CH14_R_RECRUIT_OPT")
		ids.append("recruit")
	# Hikmet 1453'te kaldıysa (H3) garaj boş: "çay beni bekliyor" da yok
	if int(GameState.flags.get("hn_rel", 0)) >= 1 and GameState.flags.get("hikmet_fate", "H1") != "H3":
		keys.append("UI_CH14_R_RESIGN_OPT")
		ids.append("resign")
	# "(Kâğıdı takar...)": sahne notu mırıltıyla okunuyordu; zil çalar, yazmaya başlar
	player.hand_gesture("reach")
	Audio.sfx("typewriter_bell", -14.0)
	var av: String = {"recruit_bad": "recruit"}.get(GameState.autotest_variant, GameState.autotest_variant)
	var want := av if av in ids else "fixed"
	# Tek rapor açıksa seçim kutusu çıkmaz ("ne yazacağımı bilmiyorum"un ardından tek seçenekli soru geliyordu)
	var c := await hud.choose(keys, 0.0, ids.find(want)) if ids.size() > 1 else 0
	var pick: String = ids[maxi(c, 0)]
	var text_key: String = {"fixed": "UI_CH14_R_FIXED", "forge": "UI_CH14_R_FORGE", "recruit": "UI_CH14_R_RECRUIT", "resign": "UI_CH14_R_RESIGN"}[pick]
	# Öneri raporu sicile göre: temiz sicil övgüyle, lekeli sicil çekinceyle
	if pick == "recruit" and _sicil_tier in ["good", "bad"]:
		text_key = "UI_CH14_R_RECRUIT_" + _sicil_tier.to_upper()
	# Tutuklanmadan (10A) önerilen Tolga Büro'da bekleyip sırasını almadı: rapor "sırada bekledi" demez
	if pick == "recruit" and not GameState.flags.get("tolga_arrested", false):
		text_key = "UI_CH14_R_RECRUIT_10A"
	if text_key == "UI_CH14_R_FORGE" and not "chickpeas" in GameState.bag:
		text_key = "UI_CH14_R_FORGE_NOLEB"
	var metin := tr(text_key)
	# "Yazıyorum: ..." ve "Rapora dipnot düşerim" dediyse o cümle rapordadır (tahrifatta ve istifada çelişir)
	if pick in ["fixed", "recruit"]:
		for e in _ek:
			metin += " " + tr(e)
	await _yazdir(metin)     # raporu oyuncu yazar (v0.99.95; kendiliğinden diziliyordu)
	hud.set_objective("")
	_rapor.imza(pick == "forge")
	player.hand_gesture("reach")
	await _rapor.masaya(GameState.autotest and not GameState.pace)
	if pick != "resign":
		# Mühür: raporun altına, bir kez, sert. Oyuncu basar; damga rapora gidip vurur, yazı vuruşta çıkar
		await _turn_to(_rapor.global_position)
		await _press_e("UI_PROMPT14_STAMP")
		player.hand_gesture("reach")
		await _muhurle()
	# Saniye raporu eline alıp okur, sonra hüküm verir (okumadan, elleri boş konuşuyordu). Masanın önünde, koltuğun tam
	# karşısında durur (masa z 3.8-4.8)
	await Stage.approach(bureau.mufide, bureau.mufide.get_parent().to_global(Vector3(0.95, 0, 3.4)), 0.0, 1.3)
	bureau.mufide.face_toward(player.global_position)
	await _turn_to(bureau.mufide.global_position + Vector3(0, 1.4, 0))
	if pick != "resign":
		_rapor.get_parent().remove_child(_rapor)
		_rapor.transform = Transform3D.IDENTITY
		await Handover.pass_to(self, player, bureau.mufide, _rapor, true)
		if not GameState.autotest:
			await get_tree().create_timer(1.4, false).timeout
	match pick:
		"fixed":
			await _say("SPK_MUFIDE", "D14_M_FIXED")
			await _n("D14_N_FIXED")
			GameState.flags["nihat_fate"] = "N1"
			GameState.flags["world_fixed"] = true
			_outcome = "14.1"
			await _vaka_kapandi()
		"forge":
			await _say("SPK_MUFIDE", "D14_M_FORGE")
			await _n("D14_N_FORGE")
			GameState.flags["nihat_fate"] = "N2"
			_outcome = "14.2"
			await _vaka_yok()
		"recruit":
			await _say("SPK_MUFIDE", "D14_M_RECRUIT")
			await _n("D14_N_RECRUIT" if GameState.flags.get("tolga_arrested", false) else "D14_N_RECRUIT_10A")
			GameState.flags["nihat_fate"] = "N1"
			GameState.flags["tolga_fate"] = "T4"
			_outcome = "14.3"
			await _aday()
		"resign":
			# Rozet masaya: pirinç, altı köşe
			var bp := Vector3(0.74, 0.826, 4.63)      # koltuğun önünde, raporun yanında
			await _press_e("UI_PROMPT14_BADGE")
			player.hand_gesture("reach")
			Props.cyl(bureau, 0.05, 0.012, bp, Color("c49a45"), Vector3.ZERO, 6)
			Props.cyl(bureau, 0.03, 0.014, bp + Vector3(0, 0.002, 0), Color("8a6a2a"), Vector3.ZERO, 12)
			Audio.sfx("zil_kucuk", -14.5, 1.28)          # rozet masaya bırakılır
			player.face(bp + Vector3(0, 0.3, 0.2))
			await _n("D14_N_RESIGN_1")
			await _kalk()
			await _say("SPK_MUFIDE", "D14_M_RESIGN")
			_sapka_elde()
			await _n("D14_N_RESIGN_2")
			GameState.flags["nihat_fate"] = "N4"
			_outcome = "14.4"
			await _cik()


## Son söz öncesi oda Nihat'ın: konuşma akarken gezer, işini yapar (açılış 99 sn donuk dinleniyordu). Sıra: borudan vaka dosyası
## (kolu çeker), varsa ardından düşen tanık sicili, sandalye. Odadan çıkılmaz: kapıda Saniye durur.
const ODA := Rect2(-9.0, 1.15, 18.0, 12.0)
const SIRA_Z := Vector2(-33.0, -36.0)      # sırada bekleyenlerin uğultusu: z ikinciden geriye inince başlar, birinciyi geçince biter
const BORU := "bur_tube"
const SICIL := "c14:sicil"
var _vaka_acildi := false      # vaka dosyasına bakıldı (bakmadan da oturulur)
var _sicil_dosya: Node3D       # ikinci kapsülden düşen sicil dosyası
var _not: Node3D               # yeni model yolunda eskisinin notu
var _z1_bekler := false         # duvardaki Form Z-1'in sözü gelecek
var _donuyor := false          # bakış Form Z-1'e dönüyor: o sırada oturulmaz
var _sinir := Rect2()
var _ugultu := false           # Bekleme Salonu'nun uğultusu çalıyor
var _vaka := false             # vaka dosyası masada
var _dosya_bekler := false     # tanığın sicil dosyası masada, açılmadı
var _t3_bekler := false        # Saniye'nin elindeki ikinci dosya (T3) alınmadı: oturulmaz
var _oturuyor := false
var _oturdu := false
var _sandalye: Node3D


func _process(_delta: float) -> void:
	if player == null:
		return
	if tolga_npc != null:      # her çağdan sıra bekleyenlerin uğultusu yanlarına yaklaşınca duyulur
		var z := player.global_position.z
		if (z < SIRA_Z.y) if not _ugultu else (z > SIRA_Z.x):
			_ugultu = not _ugultu
			Audio.ambience("crowd_camp" if _ugultu else "fluorescent")
	if _sinir.size == Vector2.ZERO or player.frozen:
		return
	var p := player.global_position
	var q := Vector2(clampf(p.x, _sinir.position.x, _sinir.end.x), clampf(p.z, _sinir.position.y, _sinir.end.y))
	if q != Vector2(p.x, p.z):
		player.global_position = Vector3(q.x, p.y, q.y)


## Oda işleri başlar. dosyasiz: yeni model Nihat'ın raporu kendiliğinden yazılır, yalnız oturur
func _oda_isleri(dosyasiz := false) -> void:
	if GameState.autotest:
		return
	if player.global_position.z > ODA.position.y:
		_sinir = ODA
	player.frozen = false
	_sandalye = Node3D.new()
	_sandalye.position = Vector3(CHAIR.x, 0, CHAIR.z)
	add_child(_sandalye)
	Props.interactable(_sandalye, "c14:sandalye", Vector3(0.9, 1.3, 0.9), Vector3(0, 0.65, 0))
	player.focus_changed.connect(_odak)
	player.interacted.connect(_bas)
	if dosyasiz:
		_vaka = true
		_saniye_bitti = true
	else:
		bureau._handlers[BORU] = _kol_cek
		bureau._prompts[BORU] = "UI_PROMPT14_TUBE"
	_hedef()


func _hedef() -> void:
	if GameState.autotest or _sandalye == null:
		return
	if _oturuyor or _oturdu:
		hud.set_objective("")
	elif _dosya_bekler:
		hud.set_objective(tr("UI_OBJ14_FILE"), _sicil_dosya, 0.3)
	elif not _vaka:
		hud.set_objective(tr("UI_OBJ14_TUBE"), hud.spot(BORU), 0.3)
	elif not _vaka_acildi and not _saniye_bitti:
		hud.set_objective(tr("UI_OBJ14_OPEN"), bureau.file_node, 0.3)
	elif _t3_bekler:
		hud.set_objective(tr("UI_OBJ14_T3"), bureau.mufide, 0.9)
	elif _z1_bekler:
		hud.set_objective(tr("UI_OBJ14_Z1"), Vector3(0, 1.95, 5.75), 0.1)
	elif not _saniye_bitti:
		hud.set_objective("")
	else:
		hud.set_objective(tr("UI_OBJ14_CHAIR" if _not == null else "UI_OBJ14_NOTE"), _sandalye, 0.9)
	_odak(player.focus_id)


## Saniye'nin sözleri bitmeden oturulmaz: oturan 45 sn yerinden kalkamadan dinliyordu
var _saniye_bitti := false


func _otur_olur() -> bool:
	return _vaka and _saniye_bitti and not _dosya_bekler and not _t3_bekler and not _oturuyor and not _oturdu and not _donuyor


func _odak(id: String) -> void:
	if id == "c14:sandalye" and _otur_olur():
		hud.set_prompt(tr("UI_PROMPT31O_SIT"))
	elif id == SICIL and _dosya_bekler:
		hud.set_prompt(tr("UI_PROMPT14_OPEN"))
	elif id == "file" and _vaka and not is_instance_valid(player._prop_item):
		hud.set_prompt(tr("UI_PROMPT14_OPEN"))
	else:
		hud.set_prompt(bureau.prompt_for(id))


func _bas(id: String) -> void:
	if player.frozen:
		return
	if id == "c14:sandalye" and _otur_olur():
		_otur()
	elif id == SICIL and _dosya_bekler:
		_dosya_bekler = false
	elif id == "file" and _vaka and not is_instance_valid(player._prop_item):
		_vaka_acildi = true
		VakaDosya.goster(player, _foto)
		_hedef()


## Kol çekilir, kapsül iner, 1453-T dosyası masaya düşer (rapor onun önünde yazılır)
func _kol_cek() -> void:
	if _vaka:
		return
	bureau._handlers.erase(BORU)
	hud.set_prompt("")
	player.hand_gesture("reach")
	var kol := bureau._of_lever
	if is_instance_valid(kol):
		var tw := create_tween()
		tw.tween_property(kol, "rotation_degrees:x", -50.0, 0.2)
		tw.tween_callback(Audio.sfx_at.bind("kapi_tik", kol, -2.0, 0.9))
		tw.tween_property(kol, "rotation_degrees:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK)
	await _kapsul_in(bureau.file_node)
	if not _vaka:
		bureau.dosya_katman(2)
	_vaka = true
	_hedef()


var _boru_dolu := false


## dosya: kapsülden çıkıp masaya düşen
func _kapsul_in(dosya: Node3D = null) -> void:
	var c := bureau.capsule
	if c == null:
		return
	while _boru_dolu:
		await get_tree().process_frame
	_boru_dolu = true
	var top := c.position
	c.visible = true
	Audio.sfx("tup", -7.5, 1.14)
	var tw := create_tween()
	tw.tween_property(c, "position:y", 1.0, 0.05 if (GameState.autotest and not GameState.pace) else 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Audio.sfx("demir_kucuk", -12.5, 1.21)
	if not GameState.autotest:
		await get_tree().create_timer(0.4, false).timeout
	c.visible = false
	c.position = top
	_boru_dolu = false
	(dosya if dosya != null else bureau.file_node).visible = true
	Audio.sfx("paper_tear", -16.0, 1.4)


## Rapor daktiloda yazılır: Nihat eğilir, harfler ekrandaki yazıyla birlikte kâğıda düşer
func _yazdir(metin: String, elle := true) -> void:
	var yavas: bool = not GameState.autotest or GameState.pace
	if yavas:
		player._fov_to(0.72, 0.5)
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(player, "global_position", EGIL, 0.5)
		await tw.finished
		await _turn_to(DAKTILO)
	await RaporYaz.yaz(hud, tr("UI_CH14_REPORT_HEAD"), metin, elle, 0.03, 0.3, _rapor.yazildi)
	if yavas:
		player._fov_to(1.0, 0.5)
		var tw2 := create_tween().set_trans(Tween.TRANS_SINE)
		tw2.tween_property(player, "global_position", CHAIR, 0.5)
		await tw2.finished


## Damga yerinden kalkar, rapora vurur, yerine döner; yazı vuruş anında çıkar ve kâğıtla gider
func _muhurle() -> void:
	var d := bureau._of_stamp_node
	if (GameState.autotest and not GameState.pace) or not is_instance_valid(d):
		Audio.sfx("stamp", -4.0)
		_rapor.muhur()
		return
	var yer := d.global_position
	var vur := _rapor.muhur_yeri()
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(d, "global_position", yer + Vector3(0, 0.12, 0), 0.16)
	tw.tween_property(d, "global_position", vur + Vector3(0, 0.13, 0), 0.28)
	tw.tween_property(d, "global_position", vur, 0.09).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Audio.sfx("stamp", -4.0)
		_rapor.muhur())
	tw.tween_interval(0.12)
	tw.tween_property(d, "global_position", vur + Vector3(0, 0.13, 0), 0.2)
	tw.tween_property(d, "global_position", yer, 0.3)
	await tw.finished
	await get_tree().create_timer(0.7, false).timeout


# --- Raporun etkisi: hükümden sonra her sonuca bir an (hepsi aynı kadrajda bitiyor, fark yalnız şemadan okunuyordu)

func _an(sn: float) -> void:
	if not GameState.autotest:
		await get_tree().create_timer(sn, false).timeout


## 14.1: dosya kapanır, kapsül onu yukarı götürür
func _vaka_kapandi() -> void:
	await _dosya_one()
	Audio.sfx("stamp", -5.0)
	Props.label(bureau.file_node, tr("UI_CH14_KAPANDI"), Vector3(0.0, 0.027, -0.03), 40, Color("a8242a"), Vector3(-90, 14, 0), 0.26)
	await _an(1.3)
	player._fov_to(1.0, 0.4)
	bureau.file_node.visible = false
	Audio.sfx("kagit", -8.0, 1.07)
	var c := bureau.capsule
	if c != null and not GameState.autotest:
		var ust := c.position
		c.position.y = 1.0
		c.visible = true
		var tw := create_tween()
		tw.tween_property(c, "position:y", ust.y, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_turn_to(Vector3(bureau.to_global(c.position).x, 1.35, bureau.to_global(c.position).z))
		await tw.finished
		c.visible = false
		await _an(0.6)


## 14.2: "Olay yaşanmamıştır": dosyanın adı silinir, geriye adsız bir dosya kalır
func _vaka_yok() -> void:
	await _dosya_one()
	await _an(0.5)
	Audio.sfx("cloth", -12.0, 1.5)
	var tw := create_tween().set_parallel(true)
	tw.tween_interval(0.05)
	for l: Node in bureau.file_node.find_children("*", "Label3D", true, false):
		tw.tween_property(l, "modulate:a", 0.0, 0.05 if GameState.autotest else 1.1)
	await tw.finished
	await _an(1.0)


## Vaka dosyası masada daktilonun ardında kalıyordu: Nihat önüne çeker, bakış ona iner
func _dosya_one() -> void:
	var d := bureau.file_node
	d.visible = true
	var yer := Vector3(0.93, 0.845, 4.50)
	if GameState.autotest and not GameState.pace:
		d.position = yer
		return
	player._fov_to(0.62, 0.7)
	player.hand_gesture("reach")
	Audio.sfx("cloth", -14.0, 1.2)
	var bas := d.position
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(u: float) -> void: d.position = bas.lerp(yer, u) + Vector3(0, 0.26 * sin(u * PI), 0), 0.0, 1.0, 0.7)      # daktilonun üstünden
	_turn_to(bureau.to_global(yer) + Vector3(0, 0.04, 0))
	await tw.finished


## 14.3: Saniye aday denetçi kartını masaya bırakır
func _aday() -> void:
	var yer := Vector3(0.92, 0.832, 4.38)
	player._fov_to(0.55, 0.7)
	await _turn_to(yer + Vector3(0, 0.05, 0))
	bureau.mufide.emote("lean")
	await _an(0.4)
	Audio.sfx("paper_tear", -12.0, 1.5)
	var k := VakaDosya.aday_karti(bureau, _foto, yer)
	if not GameState.autotest:
		k.position = yer + Vector3(0, 0.05, -0.45)
		var tw := create_tween()
		tw.tween_property(k, "position", yer, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await tw.finished
	await _an(2.2)


## 14.4: Nihat koltuğundan kalkar, şapkasını eline alır, takar ve kapıya yürür
func _kalk() -> void:
	player.sit_view(false)
	Audio.sfx("gicir_ince", -6.0, 1.04)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "global_position", Vector3(1.45, 0.05, 4.95), 0.05 if GameState.autotest else 0.8)
	await tw.finished
	await _turn_to(bureau.mufide.global_position + Vector3(0, 1.45, 0))


func _sapka_elde() -> void:
	if GameState.autotest:
		return
	var s := Node3D.new()
	if Esya.acik():
		Esya.fotr(s)
	else:
		Props.cyl(s, 0.2, 0.02, Vector3(0, 0.01, 0), Color("4a4038"), Vector3.ZERO, 10)
		Props.cyl(s, 0.12, 0.12, Vector3(0, 0.08, 0), Color("4a4038"), Vector3.ZERO, 8, 0.1)
	player.hold_model(s)
	s.position = Vector3(0.10, -0.60, -0.62)
	s.rotation_degrees = Vector3(12, 0, 0)
	Audio.sfx("cloth", -12.0, 1.2)
	create_tween().tween_property(s, "position", Vector3(0.10, -0.27, -0.62), 0.4).set_trans(Tween.TRANS_SINE)


func _cik() -> void:
	if GameState.autotest:
		return
	var s := player._prop_item
	if is_instance_valid(s):
		var tw := create_tween()
		tw.tween_property(s, "position", Vector3(0.0, 0.34, -0.30), 0.35).set_trans(Tween.TRANS_SINE)
		await tw.finished
		player._prop_item = null
		s.queue_free()
	hud.set_fez(true)      # Nihat'ta bu katman fötrün kenarıdır
	for p: Vector3 in [Vector3(1.7, 0.05, 3.2), Vector3(0.5, 0.05, 1.3)]:
		await _turn_to(p + Vector3(0, 1.5, 0))
		var sn := player.global_position.distance_to(p) / 1.7
		for k in int(sn / 0.42):
			get_tree().create_timer(k * 0.42, false).timeout.connect(Audio.sfx.bind("footstep_wood_%d" % (k % 4 + 1), -12.0))
		var yur := create_tween()
		yur.tween_property(player, "global_position", p, sn)
		await yur.finished


func _otur() -> void:
	_oturuyor = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	hud.set_prompt("")
	_hedef()
	if player.global_position.z < 4.6:      # hâlâ masanın önünde
		await _walk_to_chair()
	await _sit_at_desk()
	_oturuyor = false
	_oturdu = true


## Oturana dek bekler, sonra oda işlerini kapatır
func _oturmayi_bekle() -> void:
	if GameState.autotest:
		await _walk_to_chair()
		await _sit_at_desk()
		return
	while not _oturdu:
		await get_tree().process_frame
	_sinir = Rect2()
	player.focus_changed.disconnect(_odak)
	player.interacted.disconnect(_bas)
	hud.set_prompt("")
	hud.set_objective("")
	_sandalye.queue_free()
	_sandalye = null


## Oyuncunun eli: istem görünür, E beklenir (dosya, mühür, rozet). Süre yok: 8 sn sonra kendiliğinden basılıyordu. Bakış serbesttir;
## oyalanana istem yeniden parlar, Saniye saatine bakar gibi ona döner
func _press_e(prompt_key: String) -> void:
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.free_look = true
	await hud.e_bekle(tr(prompt_key), {"hatirla": func() -> void:
		if is_instance_valid(bureau.mufide) and bureau.mufide.is_visible_in_tree():
			bureau.mufide.look_target = player
			bureau.mufide.emote("nod")})
	player.free_look = false
	# Beklerken başka yere bakmışsa gözü yeniden işine döner (mühür arkasında vurulmasın)
	var sapma := wrapf(y0 - player.rotation.y, -PI, PI)
	if not GameState.autotest and (absf(sapma) > 0.05 or absf(x0 - player.camera.rotation.x) > 0.05):
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
		tw.tween_property(player, "rotation:y", player.rotation.y + sapma, 0.3)
		tw.tween_property(player.camera, "rotation:x", x0, 0.3)
		await tw.finished


## Saniye tanığın Hasar Tespit Dosyası'nı bırakır: kartta iyi ve kötü iş sayısı, Nihat kademesine göre yorumlar.
func _sicil() -> void:
	_sicil_tier = Siege.sicil_tier()
	if _sicil_tier == "":
		return
	var s := Siege.sicil()
	await hud.say_chain([["SPK_MUFIDE", "D14_M_SICIL"]])
	await _tube_delivery()               # dosya pnömatik borudan masaya düşer (kapıdan 5 m "uzatılıyordu")
	var gezer := not player.frozen
	player.frozen = true
	hud.set_objective("")
	await hud.fade_to(0.72, 0.3)      # oda kararır: yazı lambanın üstünde okunmuyordu
	if not GameState.autotest:
		VakaDosya.fotograflar.call_deferred(hud)      # kart kurulduktan sonra: dosyadaki son üç kare sayıların üstünde
	await hud.card([[tr("UI_CH14_SICIL_HEAD"), 24, Color("f2e6c9")],
		[tr("UI_CH14_SICIL") % [int(s["good"]), int(s["bad"])], 30, Color("ffd070")]], 3.2)
	hud.clear_card()
	await hud.fade_to(0.0, 0.3)
	player.frozen = not gezer
	_saniye_bitti = true      # Nihat raporu mırıldanırken masasına geçip oturabilir (30 sn hedefsiz kalıyordu)
	_hedef()
	var satir: Array = [["SPK_NIHAT", "D14_N_SICIL_" + _sicil_tier.to_upper()]]
	# Fethin ertesi üç gün (31o, yalnız Osmanlı tarafı): Nihat raporuna bir satır daha yazar
	match Siege.outcome(31):
		"31O.1":
			_sicil_31 = "31O.1"
			_ek.append("UI_CH14_EK_31O1")
			satir.append(["SPK_NIHAT", "D14_N_SICIL_31O_1"])
		"31O.2":
			_sicil_31 = "31O.2"
			_ek.append("UI_CH14_EK_31O2")
			satir.append(["SPK_NIHAT", "D14_N_SICIL_31O_2"])
	# Ara bölüm (Edirne, 1444): kalibrasyon atlamasının dipnotu
	var dipnot := [["SPK_NIHAT", "D14_N_SICIL_EDIRNE_" + _edirne()]]
	if _edirne() != "" and not _edirne_tolgaya():
		satir.append(dipnot[0])
	await hud.say_chain(satir)
	# Tolga'ya söylenen dipnot: tutukluysa Bekleme Salonu'nda yüzüne söylendi; değilse dosyadaki fotoğrafına bakarken
	if _edirne_tolgaya() and not GameState.flags.get("tolga_arrested", false):
		VakaDosya.goster(player, _foto, 5.0)
		await hud.say_chain(dipnot)


func _edirne() -> String:
	return str(GameState.flags.get("edirne_vlad", "")).to_upper()


## LEGEND dışındaki dipnotlar Tolga'ya seslenir ("sizinki", "kurdurmuşsunuz", "benzemişsiniz")
func _edirne_tolgaya() -> bool:
	return _edirne() in ["KEBAB", "POLICY", "NONE"]


func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(14, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=14 -> 15 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter15.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter15.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW14_TITLE")
	c.nodes = [
		{"id": "desk", "key": "FLOW14_DESK", "pos": Vector2(0.5, 0.15)},
		{"id": "14.1", "key": "FLOW_14_1", "pos": Vector2(0.1, 0.45), "outcome": true},
		{"id": "14.2", "key": "FLOW_14_2", "pos": Vector2(0.3, 0.6), "outcome": true},
		{"id": "14.3", "key": "FLOW_14_3", "pos": Vector2(0.5, 0.45), "outcome": true},
		{"id": "14.4", "key": "FLOW_14_4", "pos": Vector2(0.7, 0.6), "outcome": true},
		{"id": "14.5", "key": "FLOW_14_5", "pos": Vector2(0.9, 0.45), "outcome": true},
	]
	c.edges = [["desk", "14.1"], ["desk", "14.2"], ["desk", "14.3"], ["desk", "14.4"], ["desk", "14.5"]]
	c.taken["desk"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Flowchart.iliski(tr("UI_CH11_STATS")) % [int(GameState.flags.get("sadakat", 60)), int(GameState.flags.get("buro_baskisi", 0)), Flowchart.iliski_adi()],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW14_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _n(key: String) -> void:
	await hud.say("SPK_NIHAT", key)


func _t(key: String) -> void:
	if tolga_npc:
		tolga_npc.talking = true
	await hud.say("SPK_TOLGA", key)
	if tolga_npc:
		tolga_npc.talking = false


func _say(speaker: String, key: String) -> void:
	if speaker == "SPK_MUFIDE":
		bureau.mufide.talking = true
	await hud.say(speaker, key)
	bureau.mufide.talking = false


func _autotest_report() -> void:
	var expected: String = {"": "14.1", "forge": "14.2", "recruit": "14.3", "resign": "14.4", "newmodel": "14.5", "next": "14.1", "wrong": "14.1",
		"sicil_good": "14.1", "sicil_bad": "14.1", "recruit_bad": "14.3"}[GameState.autotest_variant]
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(14, "") == _outcome
	# Sicil: dosyaya konan sayfalara göre kademe (zincir testinde gelen gerçek dosya da bir kademe verir)
	var want_tier: String = {"sicil_good": "good", "sicil_bad": "bad", "recruit_bad": "bad"}.get(GameState.autotest_variant, "")
	if want_tier != "":
		ok = ok and _sicil_tier == want_tier and _sicil_31 == ("31O.1" if want_tier == "good" else "31O.2")
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=14 variant=%s outcome=%s nihat=%s tolga=%s sicil=%s cuma=%s" % ["PASS" if ok else "FAIL",
		GameState.autotest_variant, _outcome, GameState.flags.get("nihat_fate", ""), GameState.flags.get("tolga_fate", ""), _sicil_tier, _sicil_31])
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
	# Bekleme Salonu
	player.global_position = Vector3(-0.3, 0.05, -42.6)
	tolga_npc = Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})
	tolga_npc.position = Vector3(1.4, 0, -46.0)
	tolga_npc.rotation.y = -PI / 2.0
	tolga_npc.look_target = player
	add_child(tolga_npc)
	Props.box(self, Vector3(0.5, 0.45, 2.4), Vector3(1.55, 0.22, -46.0), Color("6a4a30"))
	tolga_npc.set_activity("sit")      # yalnız rig.activity yazılınca kişi ayakta sayılıyordu
	_waiting_crowd()
	player.face(Vector3(1.0, 0.9, -47.5))
	await get_tree().create_timer(0.8, false).timeout
	hud.bark("SPK_TOLGA", "D14_T_W1", 30.0)
	await _shot("c14_00a_bekleme.png")
	# Saniye kapıda
	player.global_position = Bureau.SPAWN_POS + Vector3(0, 0.05, 0)
	_mufide_at_door()
	player.face(bureau.mufide.global_position + Vector3(0, 1.5, 0))
	await get_tree().create_timer(0.4, false).timeout
	hud.bark("SPK_MUFIDE", "D14_M_02", 30.0)
	await _shot("c14_00b_mufide.png")
	# Masada: sandalyede oturur, daktilonun başında
	player.global_position = CHAIR
	player.sit_view(true)
	await get_tree().create_timer(0.6, false).timeout
	player.face(Vector3(0.45, 0.9, 4.25))
	hud.bark("SPK_NIHAT", "D14_N_TYPE", 30.0)
	hud.choose(["UI_CH14_R_FIXED_OPT", "UI_CH14_R_FORGE_OPT", "UI_CH14_R_RECRUIT_OPT", "UI_CH14_R_RESIGN_OPT"], 0.0, 0)
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c14_01_son_form.png")
	get_tree().quit()


## Form Z-1 repliği Nihat'ın bildiklerine göre: arşivde (10A) "T."nin kim olduğunu öğrendiyse artık merak etmez.
func _z1_key() -> String:
	if GameState.flags.get("form_z1_signed", false):
		return "D14_N_Z1_KNOWN"
	if GameState.flags.get("refused_bureau", false):
		return "D14_N_Z1_REFUSED"
	# Bölüm 3'te Nihat'ın masasındaki Form Z-1'e bakıldıysa: her sabah günaydın dediği imza
	if GameState.flags.get("seen_z1", false):
		return "D14_N_Z1_SEEN"
	return "D14_N_Z1"
