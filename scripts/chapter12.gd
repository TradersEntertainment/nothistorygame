extends Node3D
## Bölüm 12 — Huzur (Tolga · 26 Nisan 1453, sabah). CHAPTERS Bölüm 12, GDD §9.6, STORY_BRANCHES Son 1–5.
##
## Otağın içinde, Fatih'in karşısında bir diyalog bulmacası. Ekranın köşesinde İkna olasılığı %
## (Merak 0: %10 · 1: %40 · 2: %70 · 3+: %100). Merak gelir:
##   dürüst itiraftan ("Aslında hiçbir şey bilmiyorum"), ilginç eşyadan (📱 🧊 📘),
##   doğru bir mühendislik yorumundan (Urban'ın topu), İmparator'un mektubunu teslim etmekten.
## Yanındakiler sahneyi değiştirir: pijamalı Hikmet (8.4), Nihat (11.3).
## ⏱ Kilit soru: "Madem gelecektensin, söyle bakalım. Bu şehir alınacak mı?"
##   12.1 Tarih Yerinde (W1) · 12.2 Leblebipolis (W2) · 12.3 İki Hükümdar (W3)
##   12.4 Sultan'ın Tamiri (W4) · 12.5 Mutfağa gönderildi (bir kez yeniden denenir) · 12.6 Mühendisler Meclisi
## Dürüst bir cevap `honest_with_sultan` bayrağını açar (Bölüm 15'teki "Bilmiyorum").
##   --autotest[=leblebi|twokings|repair|kitchen|retry|hikmet|nihat|urban|eksi]   (varsayılan: 12.1)

const PERCENT := [10, 40, 70, 100]
const MAX_ITEMS := 3

var hall: OtagHall
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _merak := 0
var _tries := 0
var _shown: Dictionary = {}
var _letter_delivered := false
var _key_asked := 0          # kilit sorunun kaç kez sorulduğu (test raporu: kitchen'da iki kez)
var _envoy := false
var _geri_yolda := false     # iç oğlanı eşyayı geri getiriyor (oyuncu o sırada sıradakini seçebilir)
var _secildi := false        # sıradaki seçim yapıldı: dönen eşya elde uzun gösterilmez
var _yaklas_sozu := ""       # Fatih'in bu eşyaya son sözü: biterken iç oğlanı almaya yanaşır
var _geri_no := 0
var _uyandi := false         # bu huzurda merak kazanıldı (hedef yazısı)
var _ilk_yuzde := -1         # göstergenin ilk değeri (test raporu)
var hikmet: Hikmet
var nihat: Person
var _urban: Person
var _nihat_yolda := false    # Nihat oyuncunun yanından kendi yerine yürüyor
var _tepsi: Node3D           # 10O.2: Kadri'nin tepsisi oyuncunun elinde
var _tepsi_yolda := false    # iç oğlanı tepsiyi alıp sandığın üstüne götürüyor
var _tezkire_yolda := false  # iç oğlanı tezkireyi almaya gitti

## "Ama yaklaş": kürsünün önündeki yakın durak ve iç oğlanının ona göre yeri. TOLGA_SPOT ile PAGE_AT_TOLGA ortak (10a), değişmez
const YAKIN := Vector3(0.0, 0.0, -3.4)
const PAGE_YAKIN := Vector3(0.75, 0.0, -4.75)
## Kâtip kürsünün önünde, Sultan'ın sağında yere oturur: hem Sultan hem oyuncu görür
const KATIP_YERI := Vector3(-1.95, 0.0, -5.15)
const SANDIK := Vector3(5.6, 0.0, -5.4)
const SANDIK_ONU := Vector3(4.75, 0.0, -4.65)


func _ready() -> void:
	GameState.snapshot(12)
	_apply_autotest_setup()
	var ch6: String = GameState.chapter_outcomes.get(6, "6a.1")
	# İmparator'un mektubu: Bizans yolunda (6b.1/6b.2) ya da heyette (10H.1) Tolga'ya verildi
	_envoy = (ch6.begins_with("6b") and ch6 != "6b.3") or GameState.flags.get("byz_letter", false)
	_merak = int(GameState.flags.get("merak", 0))
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	hall = OtagHall.new()
	add_child(hall)
	# Kâtip rahlenin yanında kolları sarkık duruyordu; "Yaz" ve "Yazma" boşluğa söyleniyordu
	hall.scribe.position = KATIP_YERI
	hall.scribe.rotation.y = 0.75
	hall.scribe.set_activity("write")
	_sehpa_kur()
	if GameState.chapter_outcomes.get(8, "") == "8.4" and GameState.chapter_outcomes.get(11, "") != "11.1":
		hikmet = Hikmet.new()
		hikmet.position = OtagHall.HIKMET_SPOT
		hikmet.rotation.y = PI
		add_child(hikmet)
		hikmet.carry_gun()
	if String(GameState.chapter_outcomes.get(10, "")).begins_with("10B"):
		# Urban'ın çırağı yolu: Sultan topun başında görüp çağırttı, usta da yanında gelir (kapıda sıra beklenmez)
		var urban := Person.new({"coat": Color("6a4a2c"), "pants": Color("3a2a1e"), "hat": "kalpak", "face": "urban", "mustache": true,
			"beard": true, "hair": Color("6a5040")})
		urban.set_meta("spk", "SPK_URBAN")
		urban.position = OtagHall.TOLGA_SPOT + Vector3(-1.2, 0, 1.6)
		add_child(urban)
		urban.look_target = hall.fatih
		if not GameState.autotest and GameState.shots_dir == "":      # "Urban'ın ardından otağa girdim": önden yürür (içeride bekliyordu)
			urban.position = OtagHall.ENTRY + Vector3(-0.9, 0, -1.3)
			urban.rotation.y = PI
			urban.look_target = null
			_urban = urban
	if GameState.flags.get("nihat_joined", false):
		nihat = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
			"hair": Color("3a2a1e"), "skin": Color("ecb892")})
		nihat.position = OtagHall.NIHAT_SPOT
		if not GameState.autotest and GameState.shots_dir == "":      # "Yarın otağa sizinle geleceğim": yanında yürüyerek girer
			nihat.position = OtagHall.ENTRY + Vector3(1.05, 0, -0.35)
		nihat.rotation.y = PI
		add_child(nihat)
	# Yanındakiler (Hikmet "evlât", Nihat "Bay Tolga" demeden) adını söylemiyor: Fatih adı yalnız huzurda ya da kapıda
	# duyduysa kullanır (eskiden Hikmet ya da Nihat varken kendiliğinden "Tolga" diyordu)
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
		"leblebi":
			GameState.flags["leblebi_given"] = true
			GameState.paradox = 50
			if not "book" in GameState.bag:
				GameState.bag.append("book")
		"twokings":
			GameState.chapter_outcomes[6] = "6b.1"
			GameState.paradox = 45
		"repair":
			for id in ["tape", "cube", "phone"]:
				if not id in GameState.bag:
					GameState.bag.append(id)
		"hikmet":
			GameState.chapter_outcomes[8] = "8.4"
		"nihat":
			GameState.flags["nihat_joined"] = true
		"urban":
			GameState.chapter_outcomes[10] = "10B.1"      # Urban'ın çırağı yolu (Usta otağda, giriş repliği farklı)
		"eksi":
			GameState.chapter_outcomes[10] = "10H.2"      # heyeti rezil eden: merak eksiyle girer, gösterge %10 olmalı
			GameState.flags["merak"] = -1


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH12_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH12_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	_capture_mouse()
	var tahtta := _route().begins_with("10G") and hall.fatih_otur()
	player.global_position = OtagHall.ENTRY + Vector3(0, 0.05, 0)
	var tepsili := _route() == "10O.2" and not GameState.autotest
	if tepsili:          # "Kadri'nin tepsisiyle arka kapıdan": yan taraftan, tepsi elinde girer
		player.global_position = Vector3(5.2, 0.05, 5.6)
		_tepsi_eline()
	player.face(hall.fatih.global_position + Vector3(0, 1.6, 0))
	Audio.sfx("bez", -1.5, 0.93)          # otağın perdesi aralanır
	if GameState.autotest:
		await hud.fade_to(0.0, 1.0)
		await hall.huzura_yuru(player, hud)
		await _walk_in(OtagHall.TOLGA_SPOT)
		player.face(hall.fatih.global_position + Vector3(0, 1.7, 0))
		if not tahtta:
			hall.fatih.look_target = player
		await _t(_enter_key())
		if tahtta:
			await hall.fatih_kalk()          # söz bitince ayağa kalkar, soruları ayakta sorar
			hall.fatih.look_target = player
		if hikmet:
			# Hikmet sabahtan beri otağda: Tolga onu görür, konuşmadan geçmez (eskiden hiç tepki vermiyordu)
			await _t("D12_T_SEE_HIKMET")
			await _say("SPK_HIKMET", "D12_H_ALREADY")
	else:
		await _giris(tahtta, tepsili)
	await _f(_opening_key())
	_hedef()       # bölümde hedef yoktu: gösterge neyi ölçüyor, ne yapılacak
	_show_persuade()
	await _companions()
	while _outcome == "":
		await _audience()
	hud.set_objective("")
	await _ending()
	await _end_chapter()


## Otağa giriş: Tolga gördüğünü yürürken anlatır (söz ancak Sultan'ın önünde kilitlenince başlıyordu). Varınca yerinde
## durur ama söz bitene dek etrafına bakar; kilit Sultan'ın ilk sözüyle gelir. Yanındakiler onunla birlikte girer.
func _giris(tahtta: bool, tepsili: bool) -> void:
	var soz: Array = [["SPK_TOLGA", _enter_key()]]
	if hikmet:
		# Hikmet sabahtan beri otağda: Tolga onu görür, konuşmadan geçmez
		soz.append(["SPK_TOLGA", "D12_T_SEE_HIKMET", _look_at_speaker.bind(hikmet)])
		soz.append(["SPK_HIKMET", "D12_H_ALREADY", func(): hikmet.look_target = player])
	hud.soz_akisi(soz)
	var yoldas: Node = null
	if nihat:
		yoldas = preload("res://scripts/npc/yoldas.gd").yaninda(nihat, player, {"yan": 1.1, "ileri": 0.1})
	if _urban:
		_yerine(_urban, OtagHall.TOLGA_SPOT + Vector3(-1.2, 0, 1.6), 2.1)
	if not tahtta:
		hall.fatih.look_target = player
	await hud.fade_to(0.0, 1.0)
	await hall.huzura_yuru(player, hud)
	if yoldas:
		yoldas.dur()
		_nihat_yolda = true
		_yerine(nihat, OtagHall.NIHAT_SPOT, 1.5)
	await _walk_in(OtagHall.TOLGA_SPOT)
	player.free_look = true
	if tepsili:
		await _tepsiyi_al()
	await hud.soz_bitsin()
	player.free_look = false
	if hikmet:
		hikmet.look_target = hall.fatih
	if tahtta:
		await hall.fatih_kalk()          # söz bitince ayağa kalkar, soruları ayakta sorar
		hall.fatih.look_target = player


## Tolga'yla giren yerine yürür, yüzünü tahta döner (form sahnesi Nihat'ın o yerine göre kurulu)
func _yerine(p: Person, yer: Vector3, hiz: float) -> void:
	var w := Walker.go(p, yer, hiz)
	await w.arrived
	if not is_inside_tree() or not is_instance_valid(p):
		return
	p.look_target = hall.fatih
	var yon := hall.fatih.global_position - p.global_position
	var fark := wrapf(atan2(yon.x, yon.z) - p.rotation.y, -PI, PI)
	var td := create_tween().set_trans(Tween.TRANS_SINE)
	td.tween_property(p, "rotation:y", p.rotation.y + fark, clampf(absf(fark) / 2.6, 0.1, 1.2))
	await td.finished
	if p == nihat:
		_nihat_yolda = false


## 10O.2: kapıda Kadri'den aldığı tepsi hâlâ elinde (sözü vardı, kendisi yoktu)
func _tepsi_eline() -> void:
	_tepsi = Node3D.new()
	Props.cyl(_tepsi, 0.26, 0.02, Vector3.ZERO, Color("b0703a"), Vector3.ZERO, 18)
	EsyaModel.kase_tepsisi(_tepsi, 0.24, ["corba_kasesi", "corba_kasesi"])
	Props.strip_outlines(_tepsi)
	add_child(_tepsi)
	_tepsi.global_position = player.global_position + Vector3(0, 1.3, 0)
	load("res://scripts/player/tepsi_tasi.gd").kur(player, _tepsi, {"gelis": 0.01})      # 10'daki gibi: yere paralel, iki avuç altında, çorba çalkalanır


## İç oğlanı tepsiyi Tolga'nın elinden iki eliyle alır (tek elle, yanından tutuyordu; tepsi oyuncunun yüzüne dönerek
## uçuyordu); sandığın üstüne koyması beklenmez
func _tepsiyi_al() -> void:
	_tepsi_yolda = true
	await hall.page_walk(OtagHall.TOLGA_SPOT + Vector3(0.35, 0, -1.15))
	await hall.page_don(player.global_position)
	var t := _tepsi
	_tepsi = null
	if not is_instance_valid(t):
		_tepsi_yolda = false
		return
	var p: Person = hall.page
	Stage.oyuncu_don(player, p.global_position + Vector3(0, 1.2, 0), 0.5)
	if not GameState.autotest:
		await get_tree().create_timer(0.5, false).timeout
	var xf := t.global_transform
	t.get_parent().remove_child(t)      # TepsiTasi eldeki tepsinin gittiğini görür, avuçları bırakır
	player._prop_item = null      # sol el tepsiyi hâlâ tutuyor sanıp başının arkasına gidiyor, kol ekranı kapatıyordu
	p.add_child(t)
	t.global_transform = xf
	Audio.sfx("cloth", -14.0, 1.3)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "transform", Transform3D(Basis(), Vector3(0, 1.02, 0.48)), 0.45)
	Stage.grip_hold(p, t, TEPSI_TUT, -1.0, 0.0, {"bak": player})
	await tw.finished
	_tepsiyi_koy(t)


const TEPSI_TUT := [Vector3(-0.2, -0.01, -0.16), Vector3(0.2, -0.01, -0.16)]      # taşıyanın iki eli (tepsinin yereli)

func _tepsiyi_koy(t: Node3D) -> void:
	Stage.grip_hold(hall.page, t, TEPSI_TUT)      # yürürken önüne bakar
	await hall.page_git(SANDIK_ONU, SANDIK)
	if is_instance_valid(t):
		var ust := GModel.yuzey_y("otag_ici_hazine_sandigi", {"on": "-z", "uyum": "boy", "boy": 0.75}, 0.0, 0.0, 3.0)
		t.reparent(self)
		# Eller tepsiyle birlikte iner, sandığın üstünde bırakır
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(t, "global_position", hall.to_global(SANDIK + Vector3(0, 0.76 if ust == -INF else ust + 0.01, 0)), 0.7)
		await tw.finished
		Audio.sfx_at("cloth", t, -14.0, 1.2)
	Stage.grip_release(hall.page)
	hall.page_evine()
	_tepsi_yolda = false


## Hedef yazısı: eşik geçilene dek merak, geçilince asıl soru (gösterge dolduktan sonra da "canlı tut" diyordu)
func _hedef() -> void:
	hud.set_objective(tr("UI_OBJ12_ESIK" if _uyandi and _merak >= 1 else "UI_OBJ12"))


func _yakinda() -> bool:
	return player.global_position.z < -2.2


func _page_yeri() -> Vector3:
	return PAGE_YAKIN if _yakinda() else OtagHall.PAGE_AT_TOLGA


## "Ama yaklaş": oyuncu kürsünün önüne kendisi yürür (bölüm baştan sona 6 m uzaktan geçiyordu, eşya seçilmiyordu)
func _yaklas() -> void:
	if GameState.autotest or _yakinda():
		return
	hud.set_objective(tr("UI_OBJ12_YAKLAS"), YAKIN + Vector3(0, 0.1, 0), 1.0)
	player.frozen = false
	while is_inside_tree() and player.global_position.z > YAKIN.z + 1.4:      # işaretin bir adım gerisinde duran da varmış sayılır
		await get_tree().process_frame
	player.frozen = true
	await _walk_in(YAKIN)
	_look_at_speaker(hall.fatih)      # yere bakarken durduysa söz boyunca halıyı görüyordu
	_hedef()


## Otağa nasıl gelindi: kapıdan (Sorucu Ağa), Urban'ın topunun başından, mutfaktan, arşivden, mektupla...
func _route() -> String:
	return String(GameState.chapter_outcomes.get(10, ""))


func _enter_key() -> String:
	var r := _route()
	if r.begins_with("10B"):
		return "D12_T_ENTER_URBAN"       # topun başında görüldü, Urban'ın ardından girer (kapıda yeniden sıra beklemez)
	if r.begins_with("10Z"):
		return "D12_T_ENTER_KITCHEN"
	if r.begins_with("10A"):
		return "D12_T_ENTER_ARCHIVE"
	if r.begins_with("10G"):
		return "D12_T_ENTER_LETTER"      # mektubu burunda Fatih'e kendisi vermişti: ilk kez görmüyor
	if r == "10O.2":
		return "D12_T_ENTER_TRAY"        # Kadri'nin tepsisiyle arka kapıdan (genel girişe düşüyordu)
	return "D12_T_ENTER"


## Sultan'ın ilk sözü: oraya nasıl gelindiğini ve "gelecekten" geldiğini nereden bildiğini söyler (eskiden her yolda
## "Sorucu Ağa senin için 'soruya soruyla cevap veriyor' dedi" diyordu: kapıdan gelmeyen, doğru cevap veren için de).
func _opening_key() -> String:
	if hikmet:
		return "D12_F_01_HIKMET"         # ihtiyar sabahtan beri anlatıyor
	var r := _route()
	if r.begins_with("10B"):
		return "D12_F_01_URBAN"
	if r.begins_with("10Z"):
		return "D12_F_01_KITCHEN"
	if r.begins_with("10A"):
		return "D12_F_01_ARCHIVE"
	if r.begins_with("10G"):
		return "D12_F_01_LETTER"
	if r.begins_with("10L"):
		return "D12_F_01_MINE"
	if r.begins_with("10H"):
		return "D12_F_01_HEYET"          # heyetle surların içine girdi (Lütfi anlattı)
	if r == "10O.2":
		return "D12_F_01_GATEFAIL"
	if r.begins_with("10O"):
		if GameState.flags.get("ch10_twist", false):
			return "D12_F_01_TWIST"      # gerçekten soruya soruyla cevap verdi
		if GameState.flags.get("ch10_honest", false):
			return "D12_F_01_HONEST"
		if GameState.flags.get("ch10_envoy", false):
			return "D12_F_01_ENVOY"      # elçi töreninden: yalnız üçüncü soru soruldu ("üç soruya da" denmez)
		if GameState.flags.get("ch10_skipped", false):
			return "D12_F_01_POCKETS"    # bir soru eşyayla ya da kefille atlandı: "üç soruya da" denmez
		return "D12_F_01_RIGHT"
	return "D12_F_01_POCKETS"


func _companions() -> void:
	if hikmet:
		await _f("D12_F_HIKMET_1")
		await _say("SPK_HIKMET", "D12_H_02")
		await _f("D12_F_HIKMET_3")
	while (_nihat_yolda or _tepsi_yolda) and is_inside_tree():
		await get_tree().process_frame
	if nihat:
		# Form Nihat'ın elinden Fatih'e geçer, Fatih okur (form kimsenin elinde görünmüyordu)
		var form := Handover.form_model()
		nihat.set_meta("goster_alici", hall.fatih)      # formun yazılı yüzü Sultan'a (GDeri._goster_donuk)
		nihat.rig.hold_item(form, false, false)
		player.tuck_hand(true)          # Nihat formu gösterirken oyuncunun küplü eli formun önüne geliyordu: el iner
		await _say("SPK_NIHAT", "D12_N_01")
		await _give_to_fatih(Handover.form_model(), true, "letter", nihat)      # iç oğlanı Nihat'tan alıp sunar
		nihat.remove_meta("goster_alici")
		player.tuck_hand(false)
		await _f("D12_F_NIHAT_2")
		_sehpaya(true)
		await _say("SPK_NIHAT", "D12_N_03")
	if hikmet and nihat:
		await _f("D12_F_ALL")


## Bir huzur turu: soru, eşyalar, mühendislik, mektup, kilit soru.
func _audience() -> void:
	# 1. Kimsin?
	await _f("D12_F_WHO" if _tries == 0 else "D12_F_AGAIN")
	# Ara bölümü (Edirne, 1444) başka bir oyunda görmüş oyuncuya: Fatih bir an durur (istatistik oyunlar arasında kalır)
	if _tries == 0 and int(GameState.stats.get("edirne_seen", 0)) > 0:
		await _f("D12_F_EDIRNE")
	var v := GameState.autotest_variant
	var pick := 2
	if v == "kitchen" or (v == "retry" and _tries == 0):
		pick = 1
	var c := await hud.choose(["UI_CH12_WHO_A", "UI_CH12_WHO_B", "UI_CH12_WHO_C"], 0.0, pick)
	match c:
		0:
			await _t("D12_T_WHO_A")
			hall.divan_tepki("saskin")
			GameState.flags["fatih_name"] = true
			await _f("D12_F_WHO_A")
		1:
			await _t("D12_T_WHO_B")
			hall.divan_tepki("fisilti")
			await _f("D12_F_WHO_B", -1)
		_:
			await _t("D12_T_WHO_C")
			hall.divan_tepki("gul")
			await _f("D12_F_WHO_C", 1)
			if not GameState.flags.get("ch12_idk", false):
				GameState.flags["ch12_idk"] = true
				_add_merak(1)
			GameState.flags["honest_with_sultan"] = true
			await _yaklas()
	# 2. Eşyalar (en fazla üç)
	var gosterilen := await _items(c == 1 and not hikmet)
	if c == 1 and not hikmet and gosterilen > 0:      # "bunların hiçbiri": hiç eşya görmeden de söylüyordu
		await _f("D12_F_FRANK")         # "Frenk elçisi" cevabından sonra "gelecekten gelen adam" demeden önce
	# 3. Mühendislik sorusu
	if not GameState.flags.get("ch12_cannon", false):
		await _f("D12_F_CANNON")
		# kitchen: top sorusunu bilir (Merak 1), kilit soruya ulaşır, "Salı" deyip (B) mutfağa gider, dönünce kilit soru
		# yeniden sorulur, yine B: 12.5 (CHAPTERS "Mutfağa gönderildi, kilit soru yeniden"). Eskiden burada da yanlış
		# (C) seçiyordu: Merak 0'da kalıyor, merak kapısı (_merak < 1) iki turda da mutfağa yolluyordu; kilit soru hiç
		# sorulmuyordu. Merak 0 ile mutfak kapısını retry'ın ilk turu sınar.
		var cp := 0 if not (v == "retry" and _tries == 0) else 2
		var cc := await hud.choose(["UI_CH12_CANNON_A", "UI_CH12_CANNON_B", "UI_CH12_CANNON_C", "UI_CH12_CANNON_D"], 0.0, cp)
		await _t("D12_T_CANNON_" + ["A", "B", "C", "D"][maxi(cc, 0)])
		hall.divan_tepki(["onay", "saskin", "gul", "fisilti"][maxi(cc, 0)])
		var fk: String = "D12_F_CANNON_" + ["A", "B", "C", "D"][maxi(cc, 0)]
		if fk == "D12_F_CANNON_B" and not GameState.flags.get("cannon_taped", false):
			fk += "_NOTAPE"              # "bandı gördüm" yalnız topa bant sarıldıysa
		if cc == 0:
			_katibe(0.1, 3.4)      # "(Katibe döner) Yaz": kâtip yazar
		await _f(fk, -1 if cc in [1, 2] else 0)
		if cc == 0:
			GameState.flags["ch12_cannon"] = true
			_add_merak(1)
		elif cc == 3:
			GameState.flags["honest_with_sultan"] = true
	await _geri_bekle()
	# 4. Mektuplar
	await _letters()
	# Hikmet makineden bahseder
	if hikmet and not GameState.flags.get("ch12_hikmet_machine", false):
		GameState.flags["ch12_hikmet_machine"] = true
		await _say("SPK_HIKMET", "D12_H_MACHINE")
		await _f("D12_F_MACHINE", 1)
		await _t("D12_T_JEALOUS")
		_add_merak(1)
	# Yeterince merak yoksa: mutfağa
	if _merak < 1:
		await _kitchen()
		return
	await _key_question()


## Dönen: bu turda gösterilen eşya sayısı
func _items(frank := false) -> int:
	if GameState.bag.all(func(b: String) -> bool: return _shown.has(b)):
		return 0          # gösterilmemiş eşya kalmadı: "göster" deyip beklemeden konuyu değiştiriyordu
	while _tepsi_yolda and is_inside_tree():
		await get_tree().process_frame
	var iste := "D12_F_ITEMS_B" if frank else "D12_F_ITEMS"
	if GameState.autotest or _yakinda():
		hall.page_git(_page_yeri(), player.global_position)      # iç oğlanı söz sürerken yanaşır, seçimi yanında bekler
		await _f(iste)
	else:          # "Yanında getirdiklerini göster": Tolga söz sürerken kürsüye yaklaşır
		hud.soz_akisi([["SPK_FATIH", iste]])
		await _yaklas()
		hall.page_git(_page_yeri(), player.global_position)
		await hud.soz_bitsin()
	var n := 0
	var plan: Array = {"": ["cube", "phone"], "repair": ["tape", "cube", "phone"], "leblebi": ["book", "chickpeas"],
		"hikmet": ["cube"], "nihat": ["cube", "phone"], "retry": ["cube", "phone"], "twokings": ["cube"], "next": ["cube", "phone"]}.get(GameState.autotest_variant, [])
	if GameState.autotest_variant == "retry" and _tries == 0:
		plan = []
	while n < MAX_ITEMS:
		var keys: Array = ["UI_CH12_ENOUGH"]
		var ids: Array = [""]
		for id in GameState.bag:
			if not _shown.has(id):
				keys.append(Items.name_key(id))
				ids.append(id)
		if ids.size() == 1:
			break
		var auto_i := 0
		for want in plan:
			if ids.has(want):
				auto_i = ids.find(want)
				break
		_secildi = false
		var c := await hud.choose(keys, 0.0, auto_i)
		_secildi = true
		if c <= 0:
			break
		await _geri_bekle()
		var id: String = ids[c]
		_shown[id] = true
		n += 1
		# Eşya gerçekten el değiştirir: Tolga uzatır, Fatih alır ve inceler (konuşurken elinde döner)
		var model := Items.build(id)
		model.scale = Vector3.ONE * 0.6         # 6 m öteden seçilsin (0,34'te birkaç piksel kalıyordu)
		Props.strip_outlines(model)
		player.hold_now(id)     # verilecek eşya önce Tolga'nın elinde (telefon elde kalıyordu)
		await Handover.wait(self, 0.5)
		await _give_to_fatih(model, false, id, null, true, id in GameState.bag)  # Fatih'teyken el boş; dönünce yeniden elde
		if not id in ["tape", "chickpeas", "thermos", "cologne"]:      # onlar Fatih'te kalır
			_yaklas_sozu = {"cube": "D12_F_CUBE_2", "powerbank": "D12_F_POWERBANK_2", "selfie": "D12_F_SELFIE_2"}.get(id, "D12_F_ITEM_" + id.to_upper())
		hall.divan_tepki("saskin" if n == 1 else "fisilti")
		await _f("D12_F_ITEM_" + id.to_upper(), 1 if id in ["phone", "book", "cube"] else 0)
		match id:
			"phone":
				GameState.flags["phone_shown_sultan"] = true
				_add_merak(1)
			"book":
				GameState.flags["book_shown_sultan"] = true
				GameState.paradox += 10
				_add_merak(1)
			"cube":
				# "...İşte": küp Sultan'ın elinde çözülür, iç oğlanı da çözülmüş küpü geri getirir (karışık dönüyordu)
				GameState.flags["cube_solved_now"] = true
				EsyaModel.kup_boya(hall.fatih)
				Audio.sfx("ui_confirm", -10.0, 1.2)
				await _t("D12_T_CUBE")
				await _f("D12_F_CUBE_2")
				GameState.flags["cube_solved_sultan"] = true
				_add_merak(1)
			"tape":
				GameState.flags["tape_shown_sultan"] = true
				GameState.spend("tape", "fatih_12")          # Fatih bir şerit koparıp dener
			"chickpeas":
				GameState.spend("chickpeas", "fatih_leb_12")
			"thermos":
				GameState.spend("thermos", "fatih_tea_12")
			"powerbank":
				await _t("D12_T_POWERBANK")
				await _f("D12_F_POWERBANK_2")
				GameState.paradox += 5
			"cologne":
				await _t("D12_T_COLOGNE")
				GameState.spend("cologne", "fatih_cologne_12")
			"selfie":
				await _f("D12_F_SELFIE_2")
		# Harcanmayan eşya (telefon, küp, kitap...) iç oğlanının eliyle Tolga'ya geri döner (Fatih'in elinden siliniyordu)
		if id in GameState.bag:
			var back := Items.build(id)
			back.scale = Vector3.ONE * 0.6
			Props.strip_outlines(back)
			_esya_geri(back, id)          # beklenmez: oyuncu eşyası dönerken sıradakini seçer (her eşyada 11 sn boş bakıyordu)
		else:
			_sehpaya()
			hall.page_git(_page_yeri(), player.global_position)
			player._stow(false)
			player.hold_default()
		Quests.menuden(hud, "fatih", id)      # "İki Tarafa Çay" Sultan'ı hiç saymıyordu, görev bitmiyordu
	_evine_yolla()          # beklenmez: son eşya Fatih konuşurken döner (_audience mektuplardan önce bekler)
	return n


func _evine_yolla() -> void:
	await _geri_bekle()
	hall.page_evine()


## Fatih'in eşyaya son sözü biterken iç oğlanı yanaşır (söz bitince 2 sn onun yürümesi bekleniyordu)
func _yanas(key: String) -> void:
	_yaklas_sozu = ""
	if Handover.instant():
		return
	var no := _geri_no
	var vs := hud.voice_stream(key)
	await get_tree().create_timer(maxf((GameState.voice_len(vs) if vs else 3.0) - 2.2, 0.0), false).timeout
	if no == _geri_no and is_inside_tree():      # söz geçildiyse geri dönüş çoktan başladı
		hall.page_git(hall.sun_yeri(), hall.fatih.global_position)


## İç oğlanı eşyayı Fatih'ten alıp Tolga'ya getirir ve yanında kalır (sıradakini alacak)
func _esya_geri(back: Node3D, id: String) -> void:
	_geri_yolda = true
	_geri_no += 1
	await _page_return(back, id, true)
	if id == "cube":
		EsyaModel.kup_boya(player, -1, EsyaModel.KUP_UST)
		GameState.flags.erase("cube_solved_now")      # Tolga cebinde yine çevirir, bir yüzü kalır
		GameState.flags["cube_one_face"] = true
	player._stow(false)
	player.hold_default()          # gösterilen eşya iş bitince cebe (telefon bölüm boyunca elde kalıyordu)
	_geri_yolda = false


func _geri_bekle() -> void:
	while _geri_yolda and is_inside_tree():
		await get_tree().process_frame


func _letters() -> void:
	if GameState.flags.get("letter_route", "") == "fatih" and not GameState.flags.get("ch12_candarli", false):
		GameState.flags["ch12_candarli"] = true
		player.show_prop("letter", 3.0)      # "Bu mektup": Çandarlı'nın mektubu elde
		await _t("D12_T_CANDARLI")
		# Çandarlı'nın mektubu da elden verilir (yalnız İmparator'unki el değiştiriyordu)
		await _give_to_fatih(_letter_model(false), true, "letter")
		Audio.sfx("paper_tear", -14.0, 1.4)       # mühür kırılır
		await _f("D12_F_CANDARLI")
		_sehpaya(true)
	if _envoy and not _letter_delivered:
		_letter_delivered = true
		GameState.flags["letter_delivered"] = true
		# 10H'deki mektubun metni başka (UI_CH10H_LETTER_TEXT): Fatih o cümleyi okumalı, 6b'deki değil
		var heyet: bool = GameState.flags.get("byz_letter", false)
		player.show_prop("letter", 3.2)      # "kendi elinden aldım": mektup elde (replikten sonra ortaya çıkıyordu)
		await _t("D12_T_LETTER_HEYET" if heyet else "D12_T_LETTER")
		# Mektubu uzatır; Fatih mührü görür, açar ve okur (okurken mektup yüzünün önünde)
		await _give_to_fatih(_letter_model(GameState.flags.get("letter_opened", false)), true, "letter")
		if not GameState.flags.get("letter_opened", false):
			Audio.sfx("kagit_yirt", -8.5, 1.14)   # Fatih mührü kırar (mühürlü mektubu açmadan okuyordu)
		await _f("D12_F_LETTER_HEYET" if heyet else "D12_F_LETTER")
		# "Onu gördün. Nasıl bir adam?": cevabı oyuncu verir, Sultan bir an düşünür, başını sallar. Merakı da sonu da değiştirmez
		await hud.choose(["UI_CH12_ADAM_A", "UI_CH12_ADAM_B", "UI_CH12_ADAM_C"], 0.0, 0)
		player.hand_gesture("show")
		hall.divan_tepki("fisilti")
		await Handover.wait(self, 0.7)
		await hall.fatih.emote("nod")
		await Handover.wait(self, 0.4)
		_add_merak(1)
		if GameState.flags.get("letter_opened", false):
			await _f("D12_F_SEAL")
			var c := await hud.choose(["UI_CH12_CONFESS", "UI_CH12_HIDE"], 8.0, 0)
			if c == 0:
				await _t("D12_T_CONFESS")
				hall.divan_tepki("saskin")
				await _f("D12_F_CONFESS", 1)
				GameState.flags["honest_with_sultan"] = true
				_add_merak(1)
			elif c < 0:
				pass                      # süre doldu: susmak itiraf da yalan da değil (yalan sayılıyordu)
			else:
				await _t("D12_T_HIDE")
				hall.divan_tepki("fisilti")
				await _f("D12_F_HIDE", -1)
				_add_merak(-1)
		await _sehpaya(true)


## ⏱ Kilit soru.
func _key_question() -> void:
	_key_asked += 1
	hall.divan_bak(player)
	hud.set_objective(tr("UI_OBJ12_KILIT"))
	await _f("D12_F_KEY")
	if "book" in GameState.bag:
		await _book_rummage()
	var keys := ["UI_CH12_KEY_A", "UI_CH12_KEY_B", "UI_CH12_KEY_C"]
	var ids := ["a", "b", "c"]
	if hikmet and _merak >= 2:
		keys.append("UI_CH12_KEY_D")
		ids.append("d")
	var repair_ok: bool = GameState.flags.get("tape_shown_sultan", false) and GameState.flags.get("cube_solved_sultan", false) \
		and GameState.flags.get("phone_shown_sultan", false) and _merak >= 3 and GameState.paradox < 60
	if repair_ok:
		keys.append("UI_CH12_KEY_E")
		ids.append("e")
	var want: String = {"leblebi": "b", "twokings": "c", "repair": "e", "hikmet": "d", "kitchen": "b"}.get(GameState.autotest_variant, "a")
	if GameState.autotest_variant == "retry" and _tries == 0:
		want = "b"
	var c := await hud.choose(keys, 12.0, maxi(0, ids.find(want)))
	var ans: String = "a" if c < 0 else ids[c]
	if c < 0:
		await _f("D12_F_KEY_SILENT")
	if c >= 0:
		hall.divan_tepki({"a": "fisilti", "b": "saskin", "c": "gul"}.get(ans, "onay"))
	match ans:
		"a":
			await _t("D12_T_KEY_A")
			GameState.flags["honest_with_sultan"] = true
			if GameState.flags.get("leblebi_given", false) and GameState.flags.get("book_shown_sultan", false) and GameState.paradox >= 60:
				_outcome = "12.2"
			else:
				_outcome = "12.1"
		"b":
			await _t("D12_T_KEY_B" if "book" in GameState.bag else "D12_T_KEY_B_NOBOOK")
			GameState.paradox += 20
			if GameState.flags.get("leblebi_given", false) and GameState.flags.get("book_shown_sultan", false):
				_outcome = "12.2"
			else:
				_katibe(0.7, 2.6, true)      # "(Katibe) Yazma": kalem durur
				await _f("D12_F_KEY_B_NO")
				await _kitchen(true)
		"c":
			await _t("D12_T_KEY_C")
			if _envoy and _letter_delivered and GameState.paradox >= 40:
				_outcome = "12.3"
			else:
				await _f("D12_F_KEY_C_NO", -1)
				await _kitchen(true)
		"d":
			await _t("D12_T_KEY_D")
			_outcome = "12.6"
		"e":
			player.select_item(0)          # "Telsiz-Kumanda göstereyim": kumanda ele gelir (elde telefon kalıyordu)
			await _t("D12_T_KEY_E")
			_outcome = "12.4"


## Kibarca mutfağa: "danışman". Bir kez yeniden denenir; ikincisinde sonuç 12.5.
## soru: kilit sorudan gelindi. O cevabın kendi ret sözü var; "merakımı yeterince uyandırmadın" yalnız merak kapısında
## söylenir (gösterge %100'ken de söyleniyordu).
func _kitchen(soru := false) -> void:
	if not soru:
		await _f("D12_F_KITCHEN", -1)
	_tries += 1
	if _tries >= 2:
		if hikmet:
			_hikmet_cikar()      # Fatih birazdan "gecelikli ihtiyarı da getir" der: Hikmet Tolga'nın arkasında duruyordu
		await _t("D12_T_KITCHEN_END")
		_outcome = "12.5"
		return
	await hud.fade_to(1.0, 0.6)
	# Mutfak arası: kart arka planda kalır (sahne kurulmadan kara ekranda konuşulmasın)
	await hud.card([[tr("UI_CH12_KITCHEN"), 28, Color("f2e6c9")]], 1.4)
	if GameState.autotest:
		await _say("SPK_KADRI", "D12_K_01")
		await _t("D12_T_K_02")
		await _say("SPK_KADRI", "D12_K_03")
		hud.clear_card()
		await hud.fade_to(0.0, 0.6)
	else:
		# Mutfak görünür: Tolga Kadri'nin tezgâhında soğan doğrar, sonra otağa kendisi döner (üç söz siyah kartta geçiyordu)
		await preload("res://scripts/level/mutfak_arasi.gd").oyna(self, hall)
		await hall.huzura_yuru(player, hud)
		await _walk_in(OtagHall.TOLGA_SPOT)
		player.face(hall.fatih.global_position + Vector3(0, 1.7, 0))
		hall.fatih.look_target = player
	_hedef()
	_show_persuade()          # kararma ve kart göstergeyi siliyor: ikinci denemede çubuk yoktu
	await _f("D12_F_RETRY")


## Hikmet girişten çıkar (Person değil: dönüşü ve yürüyüşü tween'le, bacaklar hızdan yürür)
func _hikmet_cikar() -> void:
	hikmet.look_target = null
	if Handover.instant():
		hikmet.visible = false
		return
	for h: Vector3 in [Vector3(-0.7, 0, 3.0), Vector3(0, 0, 12.0)]:
		var yon := h - hikmet.position
		var fark := wrapf(atan2(yon.x, yon.z) - hikmet.rotation.y, -PI, PI)
		var td := create_tween().set_trans(Tween.TRANS_SINE)
		td.tween_property(hikmet, "rotation:y", hikmet.rotation.y + fark, clampf(absf(fark) / 2.6, 0.15, 1.2))
		await td.finished
		var sn := yon.length() / 1.35
		for k in int(yon.length() / 0.6):
			get_tree().create_timer(k * 0.44, false).timeout.connect(func():
				Audio.sfx_at("footstep_soft_%d" % (k % 4 + 1), hikmet, -12.0))
		var tw := create_tween()
		tw.tween_property(hikmet, "position", h, sn)
		await tw.finished
	hikmet.visible = false


func _ending() -> void:
	var up := _outcome.replace(".", "_")
	var remote: Node3D = null
	for i in 3:
		var k := "D12_END_%s_%d" % [up, i + 1]
		if tr(k) == k:
			break
		# 12.4: Telsiz-Kumanda Fatih'in eline geçer, açılır, bantlanır, Tolga'ya geri döner (Tolga'da kalıyordu)
		if _outcome == "12.4" and i == 0 and player._remote_model:
			remote = player._remote_model.duplicate()
			remote.visible = true
			remote.scale = Vector3.ONE * 1.6
			player.set_holding_remote(false)
			await _give_to_fatih(remote, true, "phone", null, false, true)
		elif _outcome == "12.4" and i == 1 and remote:
			for n in 4:
				get_tree().create_timer(n * 0.35, false).timeout.connect(Audio.sfx.bind("ui_select", -14.0, 1.6 + n * 0.15))
			Audio.sfx("paper_tear", -12.0, 0.8)
		if _outcome == "12.6" and i == 0:
			await _meclis_kur()
		elif _outcome == "12.1" and i == 1:
			_geri_bekle_git()          # Tolga konuşurken iç oğlanı sandığa gider
		elif _outcome == "12.1" and i == 2:
			_kaftan_getir()          # "Hediyelerini al": katlı kaftan sandıktan çıkar
		elif i == 2 and _outcome in TEZKIRE_OUTCOMES and _outcome != "12.6":
			_tezkire_al()          # Fatih son sözünü söylerken iç oğlanı tezkireyi çıkarır, kürsünün yanına gelir
		var spk := _end_speaker(_outcome, i)
		if _outcome != "12.6":          # orada ikisi yerde: bakış çizimde kalır (ayaktaki boya bakınca altyazının altında kalıyorlardı)
			await _look_at_speaker({"SPK_FATIH": hall.fatih, "SPK_HIKMET": hikmet, "SPK_NIHAT": nihat}.get(spk))
		if spk == "SPK_HIKMET":
			hikmet.talking = true
		await hud.say(spk, _end_variant(k))
		if spk == "SPK_HIKMET":
			hikmet.talking = false
		if _outcome == "12.4" and i == 1 and remote:
			var fixed := player._remote_model.duplicate() as Node3D
			fixed.visible = true
			fixed.scale = Vector3.ONE * 1.6
			await _page_return(fixed, "")
			remote = null
			player.set_holding_remote(true)
			player.hand_gesture("reach")
			Audio.sfx("radio_beep", -10.0)            # tamir edilen kumanda öter
	if _outcome == "12.6":
		await _meclis_bitir()
	if _outcome == "12.1":
		await _kaftani_ver()
		_tezkire_al()
	if _outcome in TEZKIRE_OUTCOMES:
		await _tezkire()
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH12_END_" + up), 34, Color("f2e6c9")], [tr("UI_CH12_END_" + up + "_SUB"), 20, Color(1, 1, 1, 0.75)]], 3.0)
	hud.clear_card()
	if _outcome == "12.1":
		GameState.flags["has_kaftan"] = true      # "hediyeler, bir kaftan ve iyi dileklerle yolcu edildin"


var _kaftan: Node3D
var _kaftan_yolda := false

func _geri_bekle_git() -> void:
	await _geri_bekle()
	hall.page_git(SANDIK_ONU, SANDIK)


## Kaftan sandıktan iç oğlanının kollarına, ondan Tolga'ya geçer. Bayrak (has_kaftan) kararmadan sonra: oyuncunun kolu
## daha giymeden kaftanlıya dönmesin
func _kaftan_getir() -> void:
	if Handover.instant():
		return
	_kaftan_yolda = true
	await hall.page_git(SANDIK_ONU, SANDIK)
	_kaftan = Handover.kaftan_model()
	hall.page.rig.hold_item(_kaftan, false, false)
	Audio.sfx_at("cloth", hall.page, -8.0, 0.9)
	await Handover.wait(self, 0.35)
	await hall.page_git(_page_yeri(), player.global_position)
	_kaftan_yolda = false


func _kaftani_ver() -> void:
	while _kaftan_yolda and is_inside_tree():
		await get_tree().process_frame
	if not is_instance_valid(_kaftan):
		return
	await _ogla_bak()
	await Handover.take_from(self, player, hall.page, _kaftan, "kaftan", 1.4)


## 12.6 "Hikmet'le yere çömelmiş, halkaların çizimine bakıyor": ikisi halıda, Tolga'nın önünde çizimin başında bağdaş
## kurar (Fatih kürsüde tek başına oturuyordu, Hikmet 7 m ötede ayaktaydı, çizim yoktu). Hikmet yandan ve biraz arkadan
## görünür: pijamasının paçası bağdaşta yırtılıyor (g_deri.gd), kucağı oyuncuya açık durmasın
const MECLIS := Vector3(0.05, 0.0, -2.95)            # çizimin ortası
const MECLIS_FATIH := Vector3(0.42, 0.0, -3.82)
const MECLIS_HIKMET := Vector3(-0.98, 0.0, -2.98)
var _cizim: Node3D
var _fatih_yeri := Transform3D.IDENTITY

func _meclis_kur() -> void:
	await hud.fade_to(1.0, 0.5)
	player.global_position = OtagHall.TOLGA_SPOT + Vector3(0, 0.05, 0)      # yakın durakta kalırsa çizimin üstünde olur
	var f := hall.fatih
	_fatih_yeri = f.transform
	f.look_target = null
	f.discount_move(MECLIS_FATIH - f.position)
	f.position = MECLIS_FATIH
	f.rotation.y = deg_to_rad(-25.0)          # yüzü çizime ve Tolga'ya
	f.set_activity("sit_ground")
	hikmet.look_target = null
	hikmet.position = MECLIS_HIKMET
	hikmet.rotation.y = deg_to_rad(125.0)      # çizimin üstünden Fatih'e
	hikmet.rig.activity = "sit_ground"
	_cizim = _halka_cizimi()
	add_child(_cizim)
	_cizim.position = MECLIS + Vector3(0, 0.018, 0)
	player.face(MECLIS + Vector3(-0.1, 0.62, 0))
	await Handover.wait(self, 0.9)            # oturuş karanlıkta tamamlanır
	await hud.fade_to(0.0, 0.6)


func _meclis_bitir() -> void:
	await hud.fade_to(1.0, 0.5)
	var f := hall.fatih
	f.set_activity("")
	f.discount_move(_fatih_yeri.origin - f.position)
	f.transform = _fatih_yeri
	f.look_target = player
	hikmet.rig.activity = ""
	hikmet.position = OtagHall.HIKMET_SPOT
	hikmet.rotation.y = PI
	_cizim.queue_free()
	_tezkire_al()
	player.face(f.global_position + Vector3(0, 1.7, 0))
	await Handover.wait(self, 0.9)
	await hud.fade_to(0.0, 0.6)


## Hikmet'in çizimi: yere serili kâğıtta iki halka, ikisini saran kayış, huni ve notlar. Tek ağ, köşe renkli
static func _halka_cizimi() -> MeshInstance3D:
	const EN := 0.66
	const BOY := 0.48
	var kat := func(p: Vector2, ust: float) -> Vector3:      # köşeleri hafif kıvrık
		return Vector3(p.x, ust + 0.03 * pow(clampf(absf(p.x) * 2.0 / EN, 0.0, 1.0) * clampf(absf(p.y) * 2.0 / BOY, 0.0, 1.0), 5.0), p.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Color("eadfc2"))
	for i in 12:
		for j in 9:
			var a := Vector2(-EN * 0.5 + EN * i / 12.0, -BOY * 0.5 + BOY * j / 9.0)
			var u := Vector2(EN / 12.0, 0)
			var v := Vector2(0, BOY / 9.0)
			for q: Vector2 in [a, a + u, a + v, a + u, a + u + v, a + v]:
				st.add_vertex(kat.call(q, 0.0))
	st.set_color(Color("3b2616"))
	var cizgi := func(a: Vector2, b: Vector2, kal := 0.0016) -> void:
		var n := maxi(1, int(a.distance_to(b) / 0.05))
		var y := (b - a).normalized().orthogonal() * kal
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var r := a.lerp(b, float(i + 1) / n)
			for q: Vector2 in [p - y, r - y, p + y, r - y, r + y, p + y]:
				st.add_vertex(kat.call(q, 0.0015))
	var halka := func(m: Vector2, r: float, kal := 0.0016) -> void:
		for i in 48:
			cizgi.call(m + Vector2.from_angle(TAU * i / 48.0) * r, m + Vector2.from_angle(TAU * (i + 1) / 48.0) * r, kal)
	var h1 := Vector2(-0.17, 0.03)
	var h2 := Vector2(0.06, 0.03)
	for m: Vector2 in [h1, h2]:
		halka.call(m, 0.088, 0.0026)
		halka.call(m, 0.072)
		halka.call(m, 0.012, 0.0022)
		for i in 6:
			var yon := Vector2.from_angle(TAU * i / 6.0 + 0.3)
			cizgi.call(m + yon * 0.012, m + yon * 0.072)
	for s: float in [-1.0, 1.0]:                             # iki halkayı saran kayış
		cizgi.call(h1 + Vector2(0, s * 0.096), h2 + Vector2(0, s * 0.096), 0.0022)
	var hu := Vector2(-0.055, -0.115)                        # huni: ağzı yukarıda, borusu halkaların arasına
	for s: float in [-1.0, 1.0]:
		cizgi.call(hu + Vector2(s * 0.075, -0.075), hu + Vector2(s * 0.016, 0.0), 0.0024)
		cizgi.call(hu + Vector2(s * 0.016, 0.0), hu + Vector2(s * 0.016, 0.055), 0.0024)
	cizgi.call(hu + Vector2(-0.075, -0.075), hu + Vector2(0.075, -0.075), 0.0024)
	for i in 7:                                              # kenarda el yazısı notlar
		var y0 := -0.17 + i * 0.03
		var x0 := 0.19
		for k in 5 - i % 3:
			cizgi.call(Vector2(x0, y0), Vector2(x0 + 0.017, y0 + 0.004 * sin(i * 2.0 + k)), 0.0013)
			x0 += 0.023
	cizgi.call(Vector2(0.185, 0.075), h2 + Vector2(0.092, 0.01), 0.0012)      # nottan halkaya ok
	cizgi.call(h2 + Vector2(0.092, 0.01), h2 + Vector2(0.108, 0.0), 0.0012)
	cizgi.call(h2 + Vector2(0.092, 0.01), h2 + Vector2(0.106, 0.024), 0.0012)
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.roughness = 0.95
	var mi := MeshInstance3D.new()
	mi.name = "HalkaCizimi"
	mi.mesh = st.commit()
	mi.material_override = mt
	return mi


## Sultan'ın tezkiresi (docs/BRANCHING_V2.md §4): gönlünü kazanan tuğralı bir kâğıtla yolcu edilir. Fatih iç oğlanının
## sunduğu kâğıdı okur, Tolga'ya verir; cebe girer. Kuşatmada Osmanlı nöbetçisine gösterilir (25: yakalanan yamak
## mutfağa gönderilmez, 39o: baltalılar üçüncü kez bekler), şehir düşünce esir kafilesinden birini çıkarır (26).
const TEZKIRE_OUTCOMES := ["12.1", "12.2", "12.4", "12.6"]

## İç oğlanı tezkireyi eline alır, kürsünün yanında bekler (kâğıt Fatih'in yanında, boşlukta beliriyordu)
## Önce yürür, sırtı Tolga'ya dönükken çıkarır (kâğıt göz önünde elinde beliriyordu)
func _tezkire_al() -> void:
	_tezkire_yolda = true
	await _geri_bekle()
	await hall.page_git(OtagHall.PAGE_YAN, hall.fatih.global_position)
	hall.page.set_meta("goster_alici", hall.fatih)
	hall.page.rig.hold_item(_tezkire_kagidi(), false, false)
	_tezkire_yolda = false


static func _tezkire_kagidi() -> Node3D:
	var paper := Node3D.new()
	var tez := Items.build("tezkire")
	paper.add_child(tez)
	tez.rotation_degrees = Vector3(-90, 0, 0)        # mektup gibi yatık: Fatih okur gibi tutar
	tez.scale = Vector3.ONE * 0.8            # elinde okunan kâğıt (1,5 katı yanında dik bir levha gibiydi)
	Props.strip_outlines(paper)
	return paper


func _tezkire() -> void:
	var page := hall.page
	while _tezkire_yolda and is_inside_tree():
		await get_tree().process_frame
	await _page_walk(hall.sun_yeri())
	await hall.page_don(hall.fatih.global_position)
	page.emote("nod")                     # eğilerek sunar
	await Handover.wait(self, 0.4)
	await hall.fatih.receive_from(page, _tezkire_kagidi(), true)
	page.remove_meta("goster_alici")
	hall.page_git(OtagHall.PAGE_YAN, hall.fatih.global_position)
	await _f("D12_F_TEZKIRE_HIKMET" if hikmet else "D12_F_TEZKIRE")
	var tz := Items.build("tezkire")
	tz.scale = Vector3.ONE * 0.6
	Props.strip_outlines(tz)
	await _page_return(tz, "tezkire")       # iç oğlanı getirir (Tolga'nın önünde yeniden doğuyordu)
	GameState.pocket_add("tezkire", "tezkire_12")
	await _t("D12_T_TEZKIRE")


## Son sözlerde Fatih Tolga'ya adıyla seslenir: adı kapıda, topun başında ya da huzurda söylenmediyse "yabancı".
## Gecelikli ihtiyarı (Hikmet) yalnız otağda gördüyse anar.
func _end_variant(k: String) -> String:
	if k == "D12_END_12_5_3" and hikmet == null:
		return k + "_NOH"
	if not GameState.flags.get("fatih_name", false) and tr(k + "_NONAME") != k + "_NONAME":
		return k + "_NONAME"
	return k


## Son sahnesinde kimin konuştuğu (satır sırasına göre).
func _end_speaker(outcome: String, i: int) -> String:
	var table := {
		"12.1": ["SPK_FATIH", "SPK_TOLGA", "SPK_FATIH"],
		"12.2": ["SPK_FATIH", "SPK_TOLGA", "SPK_FATIH"],
		"12.3": ["SPK_FATIH", "SPK_TOLGA", "SPK_FATIH"],
		"12.4": ["SPK_FATIH", "SPK_TOLGA", "SPK_FATIH"],
		"12.5": ["SPK_FATIH", "SPK_TOLGA", "SPK_FATIH"],
		"12.6": ["SPK_FATIH", "SPK_HIKMET", "SPK_FATIH"],
	}
	return table.get(outcome, ["SPK_FATIH"])[mini(i, 2)]


func _add_merak(d: int) -> void:
	_merak = maxi(0, _merak + d)
	GameState.flags["merak"] = _merak
	_uyandi = _uyandi or d > 0
	_hedef()
	_show_persuade()


func _show_persuade() -> void:
	var p: int = PERCENT[clampi(_merak, 0, 3)]      # heyeti rezil eden eksiyle gelir: dizinin sonundan %100 okunuyordu
	if _ilk_yuzde < 0:
		_ilk_yuzde = p
	if not hud.secimde_gosterge:
		hud.secimde_gosterge = true      # tam karar anında gizleniyordu
		hud.gosterge_esik(PERCENT[1] / 100.0, tr("UI_CH12_ESIK"))
	hud.set_chase(tr("UI_CH12_PERSUADE") % p, p / 100.0, false, false)      # merak dolar: kovalamaca müziği ve kızarma yok


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_chase("", 0.0)
	GameState.set_outcome(12, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		var nxt := Siege.gate("res://scenes/chapter13.tscn")
		print("AUTOTEST chapter=12 -> %s outcome=%s" % [nxt.get_file().get_basename().trim_prefix("chapter"), _outcome])
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file(nxt)
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene(Siege.gate("res://scenes/chapter13.tscn"))
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW12_TITLE")
	c.nodes = [
		{"id": "enter", "key": "FLOW12_ENTER", "pos": Vector2(0.5, 0.13)},
		{"id": "merak", "key": "FLOW12_MERAK", "pos": Vector2(0.5, 0.27)},
		{"id": "key", "key": "FLOW12_KEY", "pos": Vector2(0.5, 0.41)},
		{"id": "12.1", "key": "FLOW_12_1", "pos": Vector2(0.1, 0.6), "outcome": true},
		{"id": "12.2", "key": "FLOW_12_2", "pos": Vector2(0.27, 0.72), "outcome": true},
		{"id": "12.3", "key": "FLOW_12_3", "pos": Vector2(0.44, 0.6), "outcome": true},
		{"id": "12.4", "key": "FLOW_12_4", "pos": Vector2(0.61, 0.72), "outcome": true},
		{"id": "12.6", "key": "FLOW_12_6", "pos": Vector2(0.78, 0.6), "outcome": true},
		{"id": "12.5", "key": "FLOW_12_5", "pos": Vector2(0.88, 0.27), "outcome": true},
	]
	c.edges = [["enter", "merak"], ["merak", "key"], ["merak", "12.5"], ["key", "12.1"], ["key", "12.2"],
		["key", "12.3"], ["key", "12.4"], ["key", "12.6"], ["key", "12.5"]]
	c.taken["enter"] = true
	c.taken["merak"] = true
	if _key_asked > 0:          # iki turda da merak kapısından dönen, kilit soruyu hiç duymadı
		c.taken["key"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH12_STATS") % [maxi(_merak, 0), GameState.paradox, "✓" if GameState.flags.get("honest_with_sultan", false) else "✗"],
		tr("UI_FLOW_LEGEND"),
		Siege.next_line("UI_FLOW12_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ yardımcılar

## Tolga eşyayı uzatır (birinci şahıs el), eşya Fatih'in eline geçer.
## geri: eşya az sonra geri verilecek, iç oğlanı kürsünün yanında bekler (yoksa yerine döner)
func _give_to_fatih(model: Node3D, read := false, id := "", giver: Node3D = null, keep_stowed := false, geri := false) -> void:
	# İç oğlanı gelir, eşyayı Tolga'nın (ya da yanındakinin) elinden alır, tahtın önüne götürüp eğilerek sunar
	# (eşya 6 m havada uçuyordu). İç oğlanı yanındayken oyuncunun eli ve eşyası kadrajdan iner (iç oğlanı ve tuttuğu
	# kâğıt Rubik küplü kolun arkasında kalıyordu); tahtın önüne varınca geri gelir
	player.tuck_hand(true)
	# W19 adım 16: elinde eşya olan veren (Person) eşyayı iç oğlanına, iç oğlanı Fatih'e el ele verir (Person.receive_from)
	var g_rig0 := Handover.rig_of(giver)
	var el_ele := Person.DEVIR and giver is Person and g_rig0 != null and g_rig0._held != null
	var yakin := _page_yeri() if giver == null else giver.global_position.lerp(OtagHall.PAGE_AT_TOLGA, 0.55)
	if el_ele:
		yakin = OtagHall.devir_yakin(giver.global_position, yakin)
	await _page_walk(yakin)
	var page := hall.page
	# Eşyanın kendi sesi (teslim sessiz geçiyordu)
	var snd: Array = {"phone": ["kamera", -12.0, 1.0], "selfie": ["kamera", -12.0, 1.0], "cube": ["ui_select", -16.0, 2.4],
		"book": ["kagit", -7.5, 1.10], "tape": ["bant", -4.0, 0.93], "chickpeas": ["al", -11.0, 1.18],
		"thermos": ["yudum", -10.0, 1.0], "cologne": ["damla", -15.5, 1.28], "powerbank": ["ui_select", -18.0, 2.0],
		"letter": ["kagit", -7.0, 1.07]}.get(id, ["kumas", -9.0, 1.10])
	Audio.sfx(snd[0], snd[1], snd[2])
	# Gösterdiği kâğıdın yazılı yüzü Sultan'a döner (GDeri._goster_donuk)
	page.set_meta("goster_alici", hall.fatih)
	if giver == null:
		await hall.page_don(player.global_position)
		await _ogla_bak()
		# Elde gösterilen kâğıt (mektup) iç oğlanına geçer: elde bir kopyası kalmaz
		if is_instance_valid(player._prop_item):
			player._prop_item.queue_free()
		player._stow(true)          # eşya iç oğlanına geçti: el boşalır (eldeki telefon da yanında duruyordu)
		player.hand_gesture("give")
		await page.receive_item(model, player.camera.global_transform * Vector3(0.1, -0.2, -0.6), false, false)
		if not keep_stowed:
			player._stow(false)
	else:
		await hall.page_don(giver.global_position)
		var g_rig := Handover.rig_of(giver)
		var gfrom := giver.global_position + Vector3(0, 1.2, 0)
		if el_ele:
			model = await page.receive_from(giver, model, false, false)
		else:
			if g_rig:
				g_rig.release_item()
			await page.receive_item(model, gfrom, false, false)
	player.free_look = true          # eşya gitti: oyuncu taşınırken etrafına bakabilir
	var sun := Person.DEVIR and model != null and is_instance_valid(model)
	await _page_walk(hall.sun_yeri() if sun else OtagHall.PAGE_AT_THRONE)
	player.tuck_hand(false)
	await hall.page_don(hall.fatih.global_position)
	page.emote("nod")                     # eğilerek sunar
	await Handover.wait(self, 0.4)
	if sun and page.rig._held != null:
		await hall.fatih.receive_from(page, null, read)
		page.remove_meta("goster_alici")
		_sunduktan_sonra(geri)
		return
	if model == null:
		model = Handover.form_model()
	var from := model.global_position if model.is_inside_tree() else page.global_position + Vector3(0, 1.2, 0)
	var m2 := model.duplicate() as Node3D
	page.release_item()
	page.remove_meta("goster_alici")
	await hall.fatih.receive_item(m2, from, read)
	_sunduktan_sonra(geri)


func _sunduktan_sonra(geri: bool) -> void:      # beklenmez
	player.free_look = false
	if geri:
		hall.page_git(OtagHall.PAGE_YAN, hall.fatih.global_position)
	else:
		hall.page_evine()


## Eşya kameraya göre el değiştirir: oyuncu o an iç oğlanına bakar (başka yere bakarken eşya boşluğa uçardı)
func _ogla_bak() -> void:
	player.free_look = false
	await _look_at_speaker(hall.page)


## İç oğlanının yürüyüşü (otağ başlangıçta: yerel = dünya koordinatı).
func _page_walk(to: Vector3) -> void:
	await hall.page_walk(to)


## W19M onarım 2 (plan adım 16 elden ele): eşya Fatih'in elinden iç oğlanının eline el ele geçer (Person.receive_from: aynı
## düğüm; model yalnız devir yarıda kalırsa kullanılır), iç oğlanı Fatih'e ve Tolga'ya yumuşakça döner (page_don). Ölçü (oyun
## 12:repair, devir 0 f59): Fatih'in release_item'ı ve iç oğlanının hold_item'ıyla eşya bir karede 1,43 m sıçrıyor, 86°
## dönüyordu; iç oğlanı tek karede dönüyordu. GDERI_GERIAL0=1: eski yol
static var GERI_AL := not OS.has_environment("GDERI_GERIAL0")


## Fatih eşyayı iç oğlanına verir, o Tolga'ya getirir. kind: Tolga'nın elinde gösterilecek şey (show_prop); boşsa
## yalnız getirir (kumanda gibi el modeli olan şey: çağıran geri koyar).
## kal: sonra Tolga'nın yanında bekler (sıradaki eşyayı alacak), yoksa yerine döner
func _page_return(model: Node3D, kind: String, kal := false) -> void:
	var page := hall.page
	player.free_look = true
	var f_rig := Handover.rig_of(hall.fatih)
	var el_ele := GERI_AL and Person.DEVIR and f_rig != null and f_rig._held != null
	await _page_walk(hall.sun_yeri() if el_ele else OtagHall.PAGE_AT_THRONE)
	if el_ele:
		await hall.page_don(hall.fatih.global_position)
		var m := await page.receive_from(hall.fatih, model, false, false)
		if page.rig._held == null:
			# Devir yarıda kaldı: eski yol (eldeki eşya silinir, iç oğlanı yedeği tutar)
			hall.fatih.release_item()
			page.rig.hold_item(m if m != null and is_instance_valid(m) else model, false, false)
		elif m != null and is_instance_valid(m):
			model = m
	else:
		page.face_toward(hall.fatih.global_position)
		hall.fatih.release_item()
		page.rig.hold_item(model, false, false)
	player.tuck_hand(true)          # iç oğlanı eşyayla yanına gelirken el kadrajdan iner (bkz. _give_to_fatih)
	await _page_walk(_page_yeri())
	if el_ele:
		await hall.page_don(player.global_position)
	else:
		page.face_toward(player.global_position)
	await _ogla_bak()
	if kind != "":
		var m: Node3D = null
		if el_ele and is_instance_valid(model) and page.rig._held != null and model.get_parent() == page.rig._held:
			m = model           # elden ele gelen düğüm Tolga'ya geçer (yenisiyle değişince elde boyu ve yönü atlıyordu)
		else:
			m = Items.build(kind) if kind in Items.IDS or kind in Items.POCKET_IDS else Node3D.new()
			m.scale = Vector3.ONE * 0.6
			Props.strip_outlines(m)
		await Handover.take_from(self, player, page, m, kind, 0.4 if kal and _secildi else 1.2)
	else:
		page.release_item()
		Audio.sfx("cloth", -14.0, 1.3)
	player.tuck_hand(false)
	if not kal:
		hall.page_evine()


## Bizans mührüyle kapatılmış mektup; açıldıysa mühür ikiye kırık.
static func _letter_model(broken: bool) -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.24, 0.004, 0.32), Vector3.ZERO, Color("efe2c4"))
	for k in 6:
		Props.box(n, Vector3(0.17 - (k % 2) * 0.03, 0.002, 0.008), Vector3(-0.01, 0.003, -0.1 + k * 0.035), Color("4a3a2a"))
	if broken:
		for sx in [-1.0, 1.0]:
			Props.cyl(n, 0.022, 0.008, Vector3(sx * 0.018, 0.005, 0.11), Color("a8182a"), Vector3(0, 0, sx * 12.0), 8)
	else:
		Props.cyl(n, 0.028, 0.01, Vector3(0, 0.006, 0.11), Color("a8182a"), Vector3.ZERO, 12)
	Props.strip_outlines(n)
	return n


## Otağa yürüyerek girer: adım sesi ve kafa salınımı oyuncunun kendi yürüyüşünden gelir (tween'le kayıyordu)
func _walk_in(to: Vector3) -> void:
	if GameState.autotest and not GameState.pace:
		player.global_position = to + Vector3(0, 0.05, 0)
		return
	var mode := player.move_mode
	var was_frozen := player.frozen
	player.move_mode = "script"
	player.frozen = false
	var t := 0.0
	while t < 6.0:
		var d := Vector3(to.x - player.global_position.x, 0.0, to.z - player.global_position.z)
		if d.length() < 0.3:
			break
		player.script_velocity = d.normalized() * Player.WALK * 0.7      # huzurda ağır adım
		await get_tree().physics_frame
		if not get_tree().paused:
			t += get_physics_process_delta_time()
	player.script_velocity = Vector3.ZERO
	player.move_mode = mode
	player.frozen = was_frozen


## Kitap çantadaysa Tolga hemen cevap vermez: "Hmm..." der, lise tarih kitabını çıkarıp sayfaları karıştırır;
## Fatih bekler ve cevabın kitaptan değil ondan gelmesini ister. Sonra seçim gelir.
func _book_rummage() -> void:
	var book := Items.open_book()
	book.set_meta("tur", "book")          # iki el iki kenarında (Player, SagTut)
	book.set_meta("tut_kip", "kalin")
	player.hold_model(book)               # eldeki eşya cebe girer (bir el iki şey tutmaz)
	book.position = Vector3(0.0, -0.26, -0.52)      # iki kenarındaki eller de görünsün
	book.rotation = Vector3(1.05, 0.0, 0.0)
	book.scale = Vector3.ONE * 0.9
	player.hand_gesture("show")
	Audio.sfx("kitap", -2.5)
	Items.flip_pages(book, 9, 0.28, true)
	await _t("D12_T_KEY_HMM")
	await _f("D12_F_KEY_BOOK")
	book.set_meta("transient", true)      # kendi kendine aşağı çekilip silinir (Hud._held_audit saymaz)
	var tw := create_tween()
	tw.tween_property(book, "position", Vector3(0.03, -0.75, -0.45), 0.35)
	tw.tween_callback(book.queue_free)


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


## Akış şeması ve menü imleci açık bırakıyor: kilitlenmeyince konuşurken fareyle bakılamıyordu
func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Konuşan kadrajda değilse başını ona çevirir (Hikmet ve Nihat Tolga'nın yanında, arkada kalıyordu; ani dönüş yerine
## kısa bir dönüş).
func _look_at_speaker(n: Node3D) -> void:
	if n == null or not n.is_inside_tree() or not n.visible:
		return
	var p := n.global_position + Vector3(0, 1.55, 0)
	var half_w := get_viewport().get_visible_rect().size.x * 0.5
	if player.camera.is_position_in_frustum(p) and absf(player.camera.unproject_position(p).x - half_w) < half_w * 0.76:
		return
	if GameState.autotest and not GameState.pace:
		player.face(p)
		return
	var to := p - player.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y - player.eye_height, Vector2(to.x, to.z).length())
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(yaw - player.rotation.y, -PI, PI), 0.4)
	tw.tween_property(player.camera, "rotation:x", pitch, 0.4)
	await tw.finished


## ilgi: 1 Sultan'ın merakı uyandı (bir adım öne gelir, eğilir), -1 hoşuna gitmedi (geri çekilir, bakışını çevirir)
func _f(key: String, ilgi := 0) -> void:
	await _look_at_speaker(hall.fatih)
	if key == _yaklas_sozu:
		_yanas(key)
	if ilgi != 0:
		_egil(ilgi)
	hall.fatih.talking = true
	await hud.say("SPK_FATIH", key)
	hall.fatih.talking = false
	if ilgi != 0:
		await _egil(0)


var _egil_tw: Tween
var _fatih_ayak := Vector3.INF

## Cevabın karşılığı Sultan'ın bedeninde görünür (yalnız köşedeki yüzde değişiyordu). Kürsünün kenarına 0,26 m yaklaşır;
## eşya elden ele geçmeden yerine döner (iç oğlanının sunuş yeri onun ayakta durduğu yere göre ayarlı)
func _egil(ilgi: int) -> void:
	if Handover.instant():
		return
	var f := hall.fatih
	if _fatih_ayak == Vector3.INF:
		_fatih_ayak = f.position
	f.look_target = hall.scribe if ilgi < 0 else player
	if _egil_tw != null and _egil_tw.is_valid():
		_egil_tw.kill()
	var p0 := f.position
	var p1 := _fatih_ayak + Vector3(0, 0, [0.0, 0.26, -0.13][ilgi])
	var a0 := f.rotation.x
	var a1: float = [0.0, 0.1, -0.035][ilgi]
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_egil_tw = tw
	tw.tween_method(func(k: float):
		var p := p0.lerp(p1, k)
		f.discount_move(p - f.position)
		f.position = p
		f.rotation.x = lerpf(a0, a1, k), 0.0, 1.0, 0.45 if ilgi == 0 else 0.8)
	while is_inside_tree() and tw.is_valid() and tw.is_running():
		await get_tree().process_frame


## Sultan sözün [bas, bit] saniyelerinde kâtibe döner. Kâtip başını kaldırır, "Yaz"da yeniden deftere eğilir;
## dur: "Yazma", kalem havada kalır. Beklenmez
func _katibe(bas: float, bit: float, dur := false) -> void:
	if Handover.instant():
		return
	var f := hall.fatih
	var k := hall.scribe
	await get_tree().create_timer(bas, false).timeout
	f.look_target = k
	k.look_target = f
	if dur:
		k.rig.lock += 1
	await get_tree().create_timer(0.9 if not dur else bit - bas, false).timeout
	if not dur:
		k.look_target = null
		await get_tree().create_timer(maxf(bit - bas - 0.9, 0.05), false).timeout
	f.look_target = player
	if dur:
		await get_tree().create_timer(2.0, false).timeout
		k.rig.lock = maxi(0, k.rig.lock - 1)
		k.look_target = null


# ---------------------------------------------------------------- tahtın yanındaki sehpa

const SEHPA := Vector3(-0.78, 0.7, -6.42)
const SEHPA_YER := [Vector3(-0.13, 0, 0.1), Vector3(0.12, 0, 0.11), Vector3(-0.12, 0, -0.12), Vector3(0.13, 0, -0.11), Vector3(0, 0, 0.02)]
var _sehpa_ust := -INF
var _sehpa_n := 0
var _sehpa_kagit := 0

## Sultan'da kalan eşya (bant, leblebi, termos, kolonya, mektuplar, form) elinde silinmez: yanındaki sehpaya koyar
func _sehpa_kur() -> void:
	var hd := {"uyum": "boy", "boy": 0.52, "gd": OtagHall.GD_OTAG}
	var g := GModel.koy(hall, "otag_ici_sofra", SEHPA, 0.0, hd)
	if g == null:
		return
	g.scale *= Vector3(0.44, 1.0, 0.44)
	var y := GModel.yuzey_y("otag_ici_sofra", hd, 0.0, 0.0, 3.0)
	_sehpa_ust = 0.52 if y == -INF else y


func _sehpaya(kagit := false) -> void:
	var f := hall.fatih
	if _sehpa_ust == -INF or Handover.instant() or not is_instance_valid(f.rig._held) or f.rig._held.get_child_count() == 0:
		f.release_item()
		return
	var yer := SEHPA + Vector3(0, _sehpa_ust, 0)
	if kagit:
		yer += Vector3(0.01 * _sehpa_kagit, 0.006 + 0.012 * _sehpa_kagit, 0.0)
		_sehpa_kagit += 1
	else:
		yer += SEHPA_YER[_sehpa_n % SEHPA_YER.size()] + Vector3(0, 0.012 * _sehpa_kagit, 0)
		_sehpa_n += 1
	await _elden_koy(f, yer, f.rig._held.get_child(0) as Node3D)


## Elindeki eşyayı uzanıp bir yüzeye bırakır (düğüm silinmez, orada kalır). yer: eşyanın tabanı
func _elden_koy(p: Person, yer: Vector3, m: Node3D) -> void:
	if not is_instance_valid(m) or not m.is_inside_tree():
		p.release_item()
		return
	var kutu := AABB()
	var ilk := true
	for n in m.find_children("*", "VisualInstance3D", true, false):
		var b := (m.global_transform.affine_inverse() * (n as VisualInstance3D).global_transform) * (n as VisualInstance3D).get_aabb()
		kutu = b if ilk else kutu.merge(b)
		ilk = false
	var olcek := m.global_transform.basis.get_scale()
	p._uzat(yer + Vector3(0, 0.12, 0), Person.DEVIR_UZAN)
	await get_tree().create_timer(Person.DEVIR_UZAN, false).timeout
	if not is_inside_tree() or not is_instance_valid(m) or not m.is_inside_tree():
		p._uzat_birak(Person.DEVIR_BIRAK, true)
		return
	var g0 := m.global_transform
	m.get_parent().remove_child(m)
	add_child(m)
	m.global_transform = g0
	p.release_item()
	p.rig._hold_check = 1
	p._el_karis_bas(Person.DEVIR_BIRAK)
	p._uzat_birak(Person.DEVIR_BIRAK, true)
	var b1 := Basis(Vector3.UP, g0.basis.get_euler().y).scaled(olcek)
	var g1 := Transform3D(b1, yer - Vector3(0, kutu.position.y * olcek.y, 0))
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float):
		if is_instance_valid(m):
			m.global_transform = g0.interpolate_with(g1, k), 0.0, 1.0, 0.4)
	await tw.finished
	Audio.sfx_at("cloth", m, -14.0, 1.2)


func _say(speaker: String, key: String) -> void:
	var who: Node3D = null
	if speaker == "SPK_NIHAT":
		who = nihat
	elif speaker == "SPK_HIKMET":
		who = hikmet
	await _look_at_speaker(who)
	var prev_look: Variant = null
	if who and "look_target" in who:
		prev_look = who.look_target
		who.look_target = player          # konuşurken Tolga'ya döner (Hikmet sırtı dönük konuşuyordu)
	if who and who is Person:
		(who as Person).talking = true
	elif who and who is Hikmet:
		(who as Hikmet).talking = true
	await hud.say(speaker, key)
	if who is Person:
		(who as Person).talking = false
	elif who is Hikmet:
		(who as Hikmet).talking = false
	if who and "look_target" in who:
		who.look_target = prev_look


func _autotest_report() -> void:
	var expected: String = {"": "12.1", "leblebi": "12.2", "twokings": "12.3", "repair": "12.4", "kitchen": "12.5",
		"retry": "12.1", "hikmet": "12.6", "nihat": "12.1", "urban": "12.1", "next": "12.1", "eksi": "12.1"}[GameState.autotest_variant]
	var ok := _outcome == expected
	match GameState.autotest_variant:
		"retry":
			ok = ok and _tries == 1
		"kitchen":
			# 12.5 "kilit soru yeniden": iki turda da kilit soruya ulaşıldı (merak kapısında kalmadı)
			if _key_asked < 2:
				printerr("AUTOTEST: kitchen kilit soruya %d kez ulaştı (beklenen 2)" % _key_asked)
				ok = false
		"eksi":
			if _ilk_yuzde != PERCENT[0]:
				printerr("AUTOTEST: eksi merakla gösterge %%%d (beklenen %%%d)" % [_ilk_yuzde, PERCENT[0]])
				ok = false
		"", "nihat":
			ok = ok and GameState.flags.get("honest_with_sultan", false)
	if GameState.chapter_outcomes.get(12, "") != _outcome:
		ok = false
	# Tezkire yalnız Fatih'in gönlünü kazananın cebinde (mutfağa giden, iki hükümdardan kovulan almaz)
	var tez := GameState.in_pocket("tezkire")
	if tez != (_outcome in TEZKIRE_OUTCOMES):
		printerr("AUTOTEST: tezkire=%s sonuç=%s" % [tez, _outcome])
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=12 variant=%s outcome=%s merak=%d paradox=%d tries=%d key=%d honest=%s tezkire=%s" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, _merak, GameState.paradox, _tries, _key_asked,
		str(GameState.flags.get("honest_with_sultan", false)), tez])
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
	await get_tree().create_timer(0.8, false).timeout
	player.global_position = OtagHall.ENTRY + Vector3(0, 0.05, -0.5)
	player.face(hall.fatih.global_position + Vector3(0, 1.4, 0))
	hud.bark("SPK_TOLGA", "D12_T_ENTER", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c12_01_otag.png")
	player.global_position = OtagHall.TOLGA_SPOT + Vector3(0, 0.05, 0)
	player.face(hall.fatih.global_position + Vector3(0, 1.8, 0))
	hall.fatih.look_target = player
	hall.fatih.talking = true
	_merak = 2
	_show_persuade()
	hud.bark("SPK_FATIH", "D12_F_ITEM_CUBE", 30.0)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c12_02_fatih.png")
	hud.bark("SPK_FATIH", "D12_F_KEY", 30.0)
	hud.choose(["UI_CH12_KEY_A", "UI_CH12_KEY_B", "UI_CH12_KEY_C"], 12.0, 0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c12_03_kilit.png")
	get_tree().quit()
