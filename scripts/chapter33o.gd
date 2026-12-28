extends Node3D
## Bölüm 33 (yalnız Osmanlı tarafı) — Boğazkesen (Tolga · 31 Ağustos ve 26 Kasım 1452). docs/OTTOMAN_NEW_A.md §1.
##
##   1a. İskele: merdivenle 2. kata; ikinci merdiven önde tırmanan işçinin altında kırılır, dikme demetinden serbest
##       tırmanış (yukarıdan kova ve keser düşer: önce kırmızı halka). Tepede çatırdayan kalaslar (1,5 sn'de düşer).
##   1b. Çıkrık: dört taş; taş yükselirken salınır, kılavuz ipiyle (A/D) tut, yeşilde E: "İndir!". Kırmızıda
##       indirilen taş duvara çarpar; üç çarpışta kıskaç açılır. Bora. Ezana kadar 4 dk.
##   2.  Gümrük (Kasım): akıntıya karşı kürek (RowMeter; kayalar), bordada ip merdiven (yalpada dur, yoksa suya),
##       ambarda beşinci kalem (saklı arbalet okları), hediye seçimi.
##   3.  Uyarı atışı: Rizzo'nun gemisinin burnunun önündeki halkaya küçük topla (75 sn).
##   4.  Büyük top: tokmak, öne nişan; ateşten önce topun arkasından çekil. Tespit: yatan direk ve kule.
##   5.  Kıyı: sandal rıhtıma çıkar; kapanış.
##   33O.1 uyarı yerinde ve büyük top isabet · 33O.2 aksi
##   --autotest[=wide|fall]   (varsayılan 33O.1)

const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const Olay := preload("res://scripts/level/deniz_olay.gd")
const YanTop := preload("res://scripts/combat/yan_top.gd")
const Gemi := preload("res://scripts/level/gemi.gd")
const Kurekci := preload("res://scripts/player/kurekci.gd")
const Brigantin := preload("res://scripts/level/brigantin.gd")
const Sohbet := preload("res://scripts/npc/sohbet.gd")
const IKINCI_TOP := Bogaz.BIG_GUN + Vector3(14.0, 0.0, 0.6)      # Urban'ın ikinci topu (kasımda)
const OYNA_ESIK := 0.22        # taşın salınımı bundan azken (rad) indirilir: göstergenin yeşil bandı da budur
const STONES := 4
const CRANE_TIME := 240.0
const ROW_TIME := 60.0
const KOLTUK := Vector3(0, 0.24, 2.32)      # Tolga'nın kayıktaki yeri: kıç oturağı (oturur, kendi iki küreği önünde)
const HOLD_TIME := 40.0
const WARN_TIME := 75.0
const SHIP_Z := 170.0
const SHIP_SPEED := 1.8        # Rizzo'nun gemisi: iki atış boyunca topların menzilinde kalır (eskiden 5 m/sn: hemen kaçıyordu)
const GENOA := Vector3(-30.0, 0.0, 54.0)       # rıhtıma yakın (eskiden 140 m: kürek çok uzun sürüyordu)

var level: Bogaz
var player: Player
var hud: Hud
var meter: RowMeter
var balance: BalanceMeter
var drill: GunDrill
var crew: CannonCrew
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var _photo := ""
var _strokes: Array = []
var _kurek: Node                 # oyuncunun kürekleri (player/kurekci.gd)

var mason: Person
var firuz: Person
var urban: Person
var genoese: Person
var climber: Person
var _yardimci: Person            # ikinci katta, yeni merdiveni dayayan
var _yeni_mer: Node3D            # duvar dibinde yatan yedek merdiven (kökü)
var _topcular: Array[Person] = []
var _yan: Node                   # ikinci topun adamları (YanTop)

# skor
var scaffold_falls := 0
var stones_set := 0
var crane_hits := 0
var water_falls := 0
var hidden_found := false
var gift := ""
var warn := "miss"
var big := false
var _acc := 0.0


func _ready() -> void:
	GameState.snapshot(33)
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	hud.add_child(meter)
	meter.stroke.connect(func(good: bool): _strokes.append(good))
	balance = BalanceMeter.new()
	balance.show_keys = true
	balance.visible = false
	hud.add_child(balance)
	balance.place_bottom()
	drill = GunDrill.new()      # ekrana top başında eklenir (_warn_shot): baştan dururken Tarih Defteri kartı çıkrık sayacının üstüne kayıyordu
	drill.fired.connect(func(a: float): _acc = a)
	level = Bogaz.new()
	add_child(level)
	_build_people()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _variant() -> String:
	return GameState.autotest_variant if GameState.autotest else ""


func _build_people() -> void:
	mason = Person.new({"coat": Color("8a7a60"), "pants": Color("e8e0d0"), "hat": "turban", "beard": true, "hair": Color("b8b4a8"), "skin": Color("c89070")})
	mason.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
	mason.set_meta("spk", "SPK_MASON")
	add_child(mason)
	mason.position = Vector3(-6.0, Bogaz.QUAY_Y, -10.0)
	mason.look_target = player
	climber = Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("c89070")})
	climber.set_meta("gderi_tip", "osm_isci")      # hisarı ustalar ve ırgatlar yapar (yeniçeri börklüydü)
	climber.set_meta("no_talk", true)
	climber.set_meta("climber", true)
	add_child(climber)
	climber.position = Vector3(-6.5, Bogaz.DECK2_Y, -19.6)   # merdiven düzleminin (z -20.4) önünde, içinde değil
	climber.rotation.y = PI
	_yardimci = Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("c89070")})
	_yardimci.set_meta("gderi_tip", "osm_isci")
	_yardimci.set_meta("no_talk", true)
	add_child(_yardimci)
	_yardimci.position = Vector3(-9.5, Bogaz.DECK2_Y, -21.5)
	_yardimci.rotation.y = 0.6
	_yedek_merdiven()
	# Çıkrığı çeviren iki işçi (rıhtımda)
	for sx: float in [-1.0, 1.0]:
		var w := Person.new({"coat": Color("7a6a50"), "pants": Color("e8e0d0"), "hat": "turban", "mustache": true, "skin": Color("c89070")})
		w.set_meta("gderi_tip", "osm_deveci" if sx < 0.0 else "osm_isci")      # G25b: kadro modeli tipi (iki eş işçiydi)
		w.set_meta("no_talk", true)
		add_child(w)
		w.position = Bogaz.DRUM + Vector3(sx * 1.6, 0, 0.0)
		w.rotation.y = -sx * PI * 0.5
		_turners.append(w)
	# Kule tepesinde iki usta (harç, tokmak)
	for k in 2:
		var u := Person.new({"coat": Color("8a6a4a"), "pants": Color("e8e0d0"), "hat": "turban", "beard": k == 0, "skin": Color("c89070")})
		u.set_meta("gderi_tip", "osm_isci" if k == 0 else "osm_azap")      # G25b: kadro modeli tipi
		u.set_meta("no_talk", true)
		add_child(u)
		u.position = Bogaz.TOWER + Vector3(-3.0 + k * 6.0, Bogaz.TOP_Y, Bogaz.TOWER_R - 2.6)
		u.rotation.y = 0.0
		u.set_activity("hammer")
		# Çekiç elde, önünde yontulan taş (yayma P3: aletsiz havaya vuruyorlardı)
		Kit.yontma(self, [[u.position + Vector3(0, 0, 0.66), Vector3(0.7, 0.62, 0.5), 4.0 - 9.0 * k, Bogaz.C_STONE.darkened(0.14)]])
		u.give_tool("hammer")
		_masons_top.append(u)
	_build_santiye()


## Rıhtımın şantiye canlılığı: taş yontan, harç karan, sırtında yük taşıyan, mola veren işçiler (kulenin dibi bomboştu)
func _build_santiye() -> void:
	var once := get_child_count()
	_build_santiye_isi()
	for i in range(once, get_child_count()):
		_agustos.append(get_child(i))


## Kasımda kalkan şantiye eşyası (_toll)
var _agustos: Array[Node] = []


## Kule ağustosta bitti: kasımda devletliler, ustalar ve işçiler, kızak, sepet gitmiş olur (yalnız taşçı ustası kalır). Düzey,
## iskeleyi ve çıkrığı kendi kaldırır (Bogaz._santiye_kaldir).
func _agustos_bitti() -> void:
	for n in get_children():
		if n is Person and n != mason:
			n.queue_free()
	for n in _agustos:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
	_agustos.clear()
	if is_instance_valid(_yeni_mer):      # iskele kalkınca yedek merdiven gökte asılı kalıyordu
		_yeni_mer.queue_free()
	_turners.clear()
	_masons_top.clear()


func _build_santiye_isi() -> void:
	add_child(load("res://scripts/level/karadan_hamal.gd").new())      # uzak rıhtımda sırık hamalları, kum çeken, kızak çekenler
	var y := Bogaz.QUAY_Y
	# [yer, yön (derece), tip, iş, alet]
	var l: Array = [
		[Vector3(-10.9, y, -8.6), 180.0, "osm_azap", "hammer", "hammer"],
		[Vector3(-4.3, y, -7.2), 235.0, "osm_deveci", "stir", "paddle"],
		[Bogaz.OCAK + Vector3(-1.42, 0, -0.3), 90.0, "osm_esnaf", "sit_ground", ""],      # ateşin başında, kilimde, yüzü ateşe dönük
		[Bogaz.OCAK + Vector3(-0.66, 0, -1.3), 18.0, "osm_isci", "sit_ground", ""],
		[Vector3(9.6, y, -11.8), 205.0, "osm_deveci", "arms_folded", ""],
		[Vector3(10.4, y, -13.4), 330.0, "osm_azap", "", ""],
	]
	for i in l.size():
		var w := Person.new({"coat": [Color("8a6a4a"), Color("6a5040"), Color("7a6a50")][i % 3], "pants": Color("e8e0d0"), "hat": "turban", "mustache": true, "beard": i % 2 == 0,
			"skin": [Color("c89070"), Color("b8805e"), Color("d0a07c")][i % 3]})
		w.set_meta("gderi_tip", l[i][2])
		w.set_meta("no_talk", true)
		add_child(w)
		w.position = l[i][0]
		w.rotation.y = deg_to_rad(l[i][1])
		if l[i][3] != "":
			w.set_activity(l[i][3])
		if l[i][4] == "hammer":
			w.give_tool("hammer")
			var on_ := w.basis.z
			Kit.yontma(self, [[w.position + on_ * 0.68, Vector3(0.78, 0.6, 0.54), l[i][1] + 5.0, Bogaz.C_STONE.darkened(0.12)]])
			Mutfak.kati(self, Vector3(0.78, 0.6, 0.54), w.position + on_ * 0.68 + Vector3(0, 0.3, 0), l[i][1])
		elif l[i][4] == "paddle":
			w.give_tool("paddle", {"aim": Vector3(-0.1, 0.5, 0.75)})
	# Mola verenlerin yanında ekmek sepeti (testi ve kâse ocak başında)
	Mutfak.esya(self, "esya_sepet", Bogaz.OCAK + Vector3(-2.05, 0, -1.25), Vector3(0.44, 0.36, 0.44), 25.0)
	# Taş kızağı: yontulmuş iki blok, ahşap kızak ve çekme halatı; yanında çivi ve kama küfesi
	var kz := Vector3(9.2, y, -9.6)
	Mutfak.direkler(self, [[kz + Vector3(-0.42, 0.09, -1.1), kz + Vector3(-0.42, 0.12, 1.15), 0.09], [kz + Vector3(0.42, 0.09, -1.1), kz + Vector3(0.42, 0.12, 1.15), 0.09],
		[kz + Vector3(-0.6, 0.21, -0.75), kz + Vector3(0.6, 0.21, -0.75), 0.06], [kz + Vector3(-0.6, 0.21, 0.0), kz + Vector3(0.6, 0.21, 0.02), 0.06],
		[kz + Vector3(-0.6, 0.21, 0.78), kz + Vector3(0.6, 0.21, 0.76), 0.06]], Color("6a4a2c"), 91)
	Kit.yontma(self, [[kz + Vector3(0.02, 0.26, -0.42), Vector3(0.95, 0.5, 0.66), 3.0, Bogaz.C_STONE.darkened(0.16)], [kz + Vector3(-0.03, 0.26, 0.34), Vector3(0.9, 0.46, 0.68), -4.0, Bogaz.C_STONE.darkened(0.1)]])
	Mutfak.kati(self, Vector3(1.1, 0.8, 2.2), kz + Vector3(0, 0.4, 0))
	Stage.rope(self, kz + Vector3(-0.42, 0.14, 1.12), kz + Vector3(-0.1, 0.03, 2.5), 0.05, 0.02)
	Stage.rope(self, kz + Vector3(0.42, 0.14, 1.12), kz + Vector3(-0.1, 0.03, 2.5), 0.05, 0.02)
	Stage.rope_coil(self, kz + Vector3(-0.15, 0.03, 2.85), 0.32, 3.0, 0.022)
	Mutfak.toprak_kufe(self, kz + Vector3(1.15, 0, 0.5), Vector3(0.55, 0.45, 0.55), 30.0, Color("b8b0a0"), 92)


var _turners: Array[Person] = []
var _masons_top: Array[Person] = []


func _run() -> void:
	hud.set_fade(1.0)
	# Rıhtımın öbür ucunda başlar: kule bütün boyuyla karşısında, ustaya ve iskeleye yürürken Nihat dosyayı anlatır
	player.global_position = Vector3(10.4, Bogaz.QUAY_Y + 0.05, -4.6)
	player.face(Bogaz.TOWER + Vector3(-3.0, 8.5, 0))
	_acilis()
	await hud.card([[tr("UI_CH33O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH33O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Açılış sözleri oyuncu rıhtımda serbestken söylenir; iskele (kule/kalas) konuşma bitince başlar
	player.frozen = false
	hud.set_objective(tr("UI_OBJ33O_CLIMB"), level.ladder1.global_position + Vector3(0, 1.6, 0))
	# İkinci sayfa Sultan'ın yanına giden yolda (yedek merdivenin dibindeyken kartı çıkrık işinin ortasında açılıyordu)
	Lore.scatter(self, "33o", [Vector3(-14.0, Bogaz.QUAY_Y + 0.3, -9.0), Vector3(4.6, Bogaz.QUAY_Y + 0.3, -10.6), Vector3(14.0, Bogaz.QUAY_Y + 0.3, -3.0)])
	while GameState.autotest and hud.chain_busy():      # usta arkasından seslenirken oyuncu iskeleye yürür
		await get_tree().process_frame
	await _scaffold()
	await _crane()
	await _toll()
	await _warn_shot()
	await _big_gun()
	await _coast()
	await _end_chapter()


## Açılış sözleri işe göre akar: Nihat yazının üstünde başlar; usta çağırır, Tolga "Tepeye çıkıyorum" der, merdiven ondan sonra
## kırılır; çıkrığı anlatan söz (M_02) çıkrığın başında söylenir (_cikrik_sozu). Beş sözlük zincir işin 20-40 sn gerisinde
## kalıyor, "Tepeye çıkıyorum" kulenin tepesinde söyleniyordu
var _kalasta := false          # kalas bir kez çatırdadı
var _ac := 0                   # açılış sözlerinden kaçı başladı


func _acilis() -> void:
	await get_tree().create_timer(0.5, false).timeout
	await hud.soz_akisi([["SPK_NIHAT", "D33O_N_01", func(): _ac = 1], ["SPK_TOLGA", "D33O_T_01", func(): _ac = 2],
		["SPK_MASON", "D33O_M_01", func(): _ac = 3], ["SPK_TOLGA", "D33O_T_02", func(): _ac = 4]])


## Çıkrığın tarifi çıkrığın başında, ilk taş yükselirken
func _cikrik_sozu() -> void:
	while is_inside_tree() and hud.chain_busy():
		await get_tree().process_frame
	if is_inside_tree() and phase == "crane":
		await hud.soz_akisi([["SPK_MASON", "D33O_M_02"]], {"is": true})
	if is_inside_tree():
		_vezirler()


## Araya giren bağırışlar, biri bitince öbürü
func _bagir(l: Array) -> void:
	for q: Array in l:
		await hud._wait_bark_voice(9.0)
		if not is_inside_tree():
			return
		hud.bark(q[0], q[1], q[2], true)


var _yedek_kaldi := false      # yedek merdivenin sözü inişte söylenecek


## Yedek merdivenin sözü, usta susunca. Oyuncu o ana dek merdivene atladıysa söz inişe kalır (aynı merdivenden inerken):
## çıkarken söylenince kalaslara sarkıyor, "Kalas çatırdıyor" hiç duyulmuyordu
func _yedek_sozu() -> void:
	await get_tree().create_timer(0.1, false).timeout
	await hud._wait_bark_voice(9.0)
	if not is_inside_tree():
		return
	if not GameState.autotest and (player.ladder != null or player.global_position.y > Bogaz.DECK2_Y + 0.5):
		_yedek_kaldi = true
		return
	hud.bark("SPK_TOLGA", "D33O_T_LADDER2", 3.0, true)


# ================================================================ 1a. iskele

var _plank_t: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _plank_gone: Array = [false, false, false, false, false, false]


func _scaffold() -> void:
	phase = "scaffold"
	player.frozen = false
	# İşaret adım adım: önce rıhtımdan 2. kata çıkan merdiven, sonra dikme demeti, en son kulenin tepesi
	hud.set_objective(tr("UI_OBJ33O_CLIMB"), level.ladder1.global_position + Vector3(0, 1.6, 0))
	var stage := "ladder"
	var t := 0.0
	var bot_t := 0.0
	var fall_wait := _variant() == "fall"
	var soz_t := -1.0
	var ca: Node = null
	while true:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var p := player.global_position
		match stage:
			"ladder":
				if p.y > Bogaz.DECK2_Y - 0.3 and p.z < -19.0 and soz_t < 0.0:
					# İkinci kata varıldı: önde tırmanan işçi merdivene çıkar, bakış ona döner (oyuncu serbest). Merdivenin üstünde
					# basamak basamak (ortak tırmanma animasyonu; merdiven 2'nin basamak hattı: 0,4 m aralık, geriye yatık)
					soz_t = 0.0
					hud.set_objective(tr("UI_OBJ33O_BEKLE"))      # merdiven dolu: çıkılamayan yere işaret koyulmaz
					Stage.oyuncu_don(player, climber.global_position + Vector3(0, 2.4, 0), 0.5)
					ca = CLIMB.attach(climber, null, 0.0, "33o")
					ca.set_line(Vector3.ZERO, Vector3(0, 8.0, -0.48), Vector3(0, 0, 1), 0.3, 0.4, 0.7, level.ladder2)
					ca.blend_from(climber.global_position, 0.3)
				elif soz_t >= 0.0:
					soz_t += dt
					# Basamak basamak: birinde durup bağını yoklar, sonra bir üsttekine geçer
					var adim := clampf((soz_t - 1.4) / 6.8, 0.0, 2.4)
					ca.follow(minf(soz_t / 1.4, 1.0) * 2.0 + minf(floorf(adim) + smoothstep(0.0, 0.3, adim - floorf(adim)), 2.4))
				# "Tepeye çıkıyorum" bitince (en çok 18 sn; E sözü geçer) altında merdiven kırılır
				if soz_t > 1.4 and ((_ac >= 4 and not hud.line_open) or soz_t > 18.0):
					stage = "break"
					_break_ladder()
					# Merdivene en yakın işçi işini bırakıp düşene döner (yüzü kulenin taşına dönük kalmaz; kartta da yüzü
					# görünür), sonra çekicine döner
					var sh := level.shouter
					if is_instance_valid(sh):
						sh.set_activity("")
						sh.face_toward(climber.global_position)
						get_tree().create_timer(4.0, false).timeout.connect(func():
							if is_instance_valid(sh):
								sh.rotation.y = PI
								sh.set_activity("hammer")
								sh.give_tool("hammer"))          # iş değişince düşen çekici yeniden alır (yayma P3)
					# Bağırış hemen; ardından usta yenisini getirtir
					_bagir([["SPK_SOLDIER", "D33O_S_LADDER_B", 3.0], ["SPK_MASON", "D33O_M_NEWLADDER", 3.0]])
					Fx.trauma(0.2)
					# Merdivenle birlikte 2. kata düşer (havada yana kaymaz), sırtüstü yatar, kalkıp kenara çekilir
					var fca: Node = CLIMB.of(climber)
					if fca:
						fca.release(true, "fall")
					climber.set_activity("fall")
					var ct := climber.create_tween()
					ct.tween_property(climber, "position", Vector3(-6.2, Bogaz.DECK2_Y, -20.0), 0.45).set_ease(Tween.EASE_IN)
					ct.tween_callback(func():
						Audio.sfx("inis", -8.0, 0.96)
						Vfx.dust(self, climber.global_position, 0.4))
					ct.tween_interval(0.75)
					ct.tween_callback(func(): climber.set_activity(""))
					climber.set_meta("tw", [ct])
					await get_tree().create_timer(0.8, false).timeout      # yenisi dayanana kadar iskelede gezebilir
					hud.set_objective(tr("UI_OBJ33O_MERDIVEN"), Vector3(Bogaz.CLIMB_X, Bogaz.DECK2_Y + 1.6, -20.4))
					# Usta yenisini getirtir: iki işçi dikme demetinin önüne yeni merdiveni dayar (serbest tırmanış yok;
					# eskiden oyuncu dikmelere tutunup tırmanıyordu, düşüp takılıyordu)
					await _raise_ladder()
					_yedek_sozu()
					player.frozen = false
					stage = "climb"
				if GameState.autotest:
					bot_t += dt
					if bot_t > 0.8:
						player.global_position = Vector3(-4.0, Bogaz.DECK2_Y + 0.05, -21.0)
			"climb":
				if _kalas_yenile and (player.ladder != null or GameState.autotest):      # oyuncu merdivendeyken ustalar yenisini çakar
					_kalas_yenile = false
					_reset_planks()
				if p.y < Bogaz.DECK2_Y - 1.0:      # rıhtıma dek düşen önce ikinci kata çıkar
					hud.set_objective(tr("UI_OBJ33O_CLIMB"), level.ladder1.global_position + Vector3(0, 1.6, 0))
				else:
					hud.set_objective(tr("UI_OBJ33O_CLIMB"), _ladder3.top_exit() + Vector3(0, 0.6, 0) if is_instance_valid(_ladder3) else Vector3(Bogaz.CLIMB_X, Bogaz.WALK_Y + 1.0, Bogaz.WALK_Z))
				if p.y > Bogaz.WALK_Y - 0.25:
					stage = "walk"
				if GameState.autotest:
					bot_t += dt
					if bot_t > 2.0:
						player.global_position = Vector3(Bogaz.WALK_X0 + 1.0, Bogaz.WALK_Y + 0.1, Bogaz.WALK_Z)
			"walk":
				hud.set_objective(tr("UI_OBJ33O_CLIMB"), Bogaz.ARM_PIVOT + Vector3(0, -2.0, 0))
				# Çatırdayan kalaslar: basılan kalas 1,5 sn sonra düşer
				var on := -1
				for i in 6:
					if _plank_gone[i]:
						continue
					var pl: Node3D = level.planks[i]
					if absf(p.x - pl.global_position.x) < 1.0 and absf(p.z - pl.global_position.z) < 0.9 and absf(p.y - Bogaz.WALK_Y) < 0.5:
						on = i
				if on >= 0:
					if _plank_t[on] == 0.0:
						hud.set_qte(tr("UI_HINT33O_PLANK"))
						Audio.sfx("wood_creak", -4.0, 1.0)
						level.planks[on].position.y -= 0.02
						Vfx.dust(self, level.planks[on].global_position, 0.2)
					if not _kalasta and not (hud._bark_busy and hud._voice.playing):      # bir kez; ustanın bağırışı biter bitmez
						_kalasta = true
						hud.bark("SPK_TOLGA", "D33O_T_PLANK", 2.0, true)
					_plank_t[on] += dt
					if _plank_t[on] > 1.5:
						_drop_plank(on)
				else:
					hud.set_qte("")
				if p.y < Bogaz.WALK_Y - 1.5:
					# Düştü: kalasla birlikte 2. kata iner, düştüğü yerde kalkar, yedek merdivene kendi yürür (merdivenin dibine
					# ışınlanıyordu)
					scaffold_falls += 1
					hud.set_qte("")
					hud.set_objective("")
					player.ladder = null
					await _dususu_bitir()
					_kalas_yenile = true
					stage = "climb"
					bot_t = 0.0
					fall_wait = false
					continue
				if p.distance_to(Bogaz.ARM_PIVOT) < 5.5 and p.y > Bogaz.TOP_Y - 0.3:
					break
				if GameState.autotest:
					if fall_wait:
						pass             # =fall: kalasın üstünde bekler, düşer
					else:
						player.global_position = player.global_position.move_toward(Vector3(1.6, Bogaz.WALK_Y + 0.1, Bogaz.WALK_Z), dt * 4.5)
						if player.global_position.x > 1.4:
							player.global_position = Vector3(0.6, Bogaz.TOP_Y + 0.1, -25.0)
		if t > (240.0 if GameState.autotest else 480.0):      # takılıp kalan: karartmada yukarı alınır (göz önünde kulenin tepesine sıçrıyordu)
			if not GameState.autotest:
				await hud.fade_to(1.0, 0.6)
			player.ladder = null
			player.global_position = Vector3(0.6, Bogaz.TOP_Y + 0.1, -25.0)
			if not GameState.autotest:
				await hud.fade_to(0.0, 0.6)
			break
	hud.set_qte("")
	hud.set_objective("")
	player.disable_climb()
	player.frozen = true


var _kalas_yenile := false      # düşen kalasın yeri daha boş


## Düşen oyuncu yere varana dek beklenir; dizlerinin üstüne çöker, kalkar, yedek merdivene döner
func _dususu_bitir() -> void:
	var t := 0.0
	while t < 3.5 and not player.is_on_floor():
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if not get_tree().paused:
			t += get_physics_process_delta_time()
	Audio.sfx("inis", -3.0, 0.86)
	Vfx.dust(self, player.global_position, 0.5)
	player.hurt(15.0, Vector3.INF, true)
	hud.bark("SPK_MASON", "D33O_M_FALL", 3.0)
	if Stage.fast():
		return
	player.frozen = true
	Fx.trauma(0.5)
	var tw := player.create_tween()
	tw.tween_property(player, "eye_height", 0.55, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(player, "eye_height", Player.EYE, 0.7).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if player.global_position.y > Bogaz.DECK2_Y - 1.0 and is_instance_valid(_ladder3):
		Stage.oyuncu_don(player, _ladder3.global_position + Vector3(0, 1.8, 0), 0.6)
	player.frozen = false


func _break_ladder() -> void:
	Audio.sfx("tahta_kir", 5.0, 0.86)
	Audio.sfx("kalas", -8.5, 1.07)
	var lad: Node3D = level.ladder2
	var parts := lad.get_children()
	for i in parts.size():
		var c := parts[i] as Node3D
		if i < 2 or i % 3 == 0:
			var tw := c.create_tween()
			tw.tween_property(c, "position", c.position + Vector3(randf_range(-1.0, 1.0), -Bogaz.DECK2_Y + 0.4 - c.position.y * 0.5, randf_range(0.5, 2.0)), 0.8).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(c, "rotation", Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), 0.8)
		else:
			c.visible = false
	Vfx.dust(self, lad.global_position + Vector3(0, 3.0, 0), 0.8)


var _ladder3: Ladder

## Yedek merdiven baştan beri iskelenin ikinci katında, kule duvarının dibinde yatar (ortada yoktan beliriyordu)
func _yedek_merdiven() -> void:
	_yeni_mer = Node3D.new()
	add_child(_yeni_mer)
	_yeni_mer.position = Vector3(-10.1, Bogaz.DECK2_Y + 0.07, -22.75)
	# yerel +Y dünyada +x, önü yukarı; Ladder'ın kendi yatıklığı (12°) geri alınır
	_yeni_mer.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)) * Basis(Vector3.RIGHT, deg_to_rad(12.0))
	_ladder3 = Ladder.new(Bogaz.WALK_Y - Bogaz.DECK2_Y + 0.6, 12.0, Color("7a5634"))
	_yeni_mer.add_child(_ladder3)
	_merdiven_kati(false)


func _merdiven_kati(acik: bool) -> void:
	for c in _ladder3.find_children("*", "CollisionObject3D", true, false):
		var o := c as CollisionObject3D
		if not o.has_meta("kat"):
			o.set_meta("kat", [o.collision_layer, o.collision_mask])
		var k: Array = o.get_meta("kat")
		o.collision_layer = k[0] if acik else 0
		o.collision_mask = k[1] if acik else 0


## Yeni merdiven: iki işçi yerde yatanın iki ucuna geçer, dibini yerine taşır, kaldırıp yürüme yolunun batı ucuna dayar
func _raise_ladder() -> void:
	var h := Bogaz.WALK_Y - Bogaz.DECK2_Y + 0.6
	var top_z := Bogaz.WALK_Z + 0.75
	var base := Vector3(Bogaz.CLIMB_X, Bogaz.DECK2_Y, top_z + h * sin(deg_to_rad(12.0)))
	var k := 0.15 if GameState.autotest else 1.0
	var ky := Bogaz.DECK2_Y
	for t in climber.get_meta("tw", []):
		(t as Tween).kill()
	climber.set_activity("")
	await _adam_git([[_yardimci, Vector3(-9.8, ky, -21.95)], [climber, Vector3(-2.6, ky, -21.95)]], 1.1 * k)
	for w: Person in [_yardimci, climber]:
		w.rotation.y = PI
		w.set_activity("lean_down")
	await get_tree().create_timer(0.45 * k, false).timeout
	_yardimci.set_activity("carry")
	climber.set_activity("carry")
	Audio.sfx_at("wood_creak", _yeni_mer, -4.0, 0.8)
	# Bel hizasına kalkar, dibi yerine gelir
	var t0 := _yeni_mer.transform
	var t1 := Transform3D(t0.basis, base + Vector3(0.2, 0.75, 0.0))
	var tw := create_tween()
	tw.tween_method(func(u: float): _yeni_mer.transform = t0.interpolate_with(t1, u), 0.0, 1.0, 1.1 * k).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_yardimci, "position", base + Vector3(-0.35, 0, 0.55), 1.1 * k)
	tw.parallel().tween_property(climber, "position", base + Vector3(6.6, 0, 0.6), 1.1 * k)
	await tw.finished
	# Biri dibine basar, öbürü altına girip iterek diker
	_yardimci.set_activity("lean_down")
	_yardimci.rotation.y = PI * 0.6
	climber.rotation.y = -PI * 0.5
	climber.set_activity("stretch_up")
	var t2 := Transform3D(Basis(), base)
	var t3 := _yeni_mer.transform
	tw = create_tween()
	tw.tween_method(func(u: float): _yeni_mer.transform = t3.interpolate_with(t2, u), 0.0, 1.0, 1.7 * k).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(climber, "position", base + Vector3(1.15, 0, 0.7), 1.5 * k)
	await tw.finished
	_merdiven_kati(true)
	Audio.sfx_at("merdiven", _yeni_mer, -8.5, 1.10)
	Vfx.dust(self, Vector3(base.x, Bogaz.WALK_Y, top_z), 0.3)
	climber.set_activity("")
	_yardimci.set_activity("")
	# Biri merdiveni yandan tutar (ayağı kaymasın), öbürü oyuncuya yol verir
	_yardimci.rotation.y = PI * 0.5
	_yardimci.look_target = player
	climber.look_target = player
	_adam_git([[_yardimci, base + Vector3(-0.95, 0, 0.1)], [climber, Vector3(-6.4, ky, -21.9)]], 1.4 * k)


## Kısa yürüyüş (iskelede): [[kişi, yer], …] aynı anda; yürüdükleri yöne dönerler
func _adam_git(l: Array, sn: float) -> void:
	var tw := create_tween().set_parallel()
	for q: Array in l:
		var w: Person = q[0]
		var v: Vector3 = (q[1] as Vector3) - w.position
		if v.length() > 0.2:
			w.rotation.y = atan2(v.x, v.z)
		tw.tween_property(w, "position", q[1], maxf(sn, 0.05))
	await tw.finished


## Yukarıdan kova ya da keser: 1,2 sn önce kırmızı halka ve uyarı; isabet −20 can, tutunma bırakılır
func _drop_tool(at: Vector3) -> void:
	hud.set_qte(tr("UI_HINT33O_ABOVE"))
	hud.bark("SPK_SOLDIER", "D33O_S_ABOVE", 1.6)
	var target := Vector3(at.x, at.y, at.z)
	var ring := Props.ring(self, 0.45, 0.6, target + Vector3(0, 0.05, 0.4), Color("ff3020"), Vector3(90, 0, 0), 1.0)
	var bucket := Node3D.new()
	add_child(bucket)
	bucket.position = target + Vector3(0, 8.0, 0.4)
	Mutfak.kova(bucket, Vector3(0, -0.16, 0), 0.2, 0.34, Color("b8b0a0"))
	await get_tree().create_timer(1.2, false).timeout
	var tw := bucket.create_tween()
	tw.tween_property(bucket, "position:y", target.y - 0.3, 0.6).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(bucket, "rotation:x", TAU, 0.6)
	await tw.finished
	if is_instance_valid(ring):
		ring.queue_free()
	hud.set_qte("")
	var p := player.global_position
	var dodge := 1.0 if not GameState.autotest else 0.0
	if Vector2(p.x - target.x, p.y - target.y).length() < 0.8 * dodge and phase == "scaffold":
		player.hurt(20.0, target + Vector3(0, 4, 0))
		Fx.trauma(0.4)
		player.global_position = Vector3(-6.0, Bogaz.DECK2_Y + 0.1, -21.0)
	Vfx.dust(self, bucket.global_position, 0.4)
	Audio.sfx("sandik", -0.5)
	var bt := bucket.create_tween()
	bt.tween_property(bucket, "position:y", Bogaz.QUAY_Y + 0.2, 0.5)
	bt.tween_interval(4.0)
	bt.tween_callback(bucket.queue_free)


func _drop_plank(i: int) -> void:
	_plank_gone[i] = true
	var pl: Node3D = level.planks[i]
	for c in pl.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 0
	Audio.sfx("wood_creak", -2.0, 0.6)
	_altindan_kac(pl.global_position.x)
	var tw := pl.create_tween()
	pl.set_meta("dusus", tw)
	# Altındaki ikinci kat döşemesine düşer, orada yatar (döşemenin içinden geçip rıhtıma iniyordu)
	tw.tween_property(pl, "position:y", Bogaz.DECK2_Y + 0.09, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var don := randf_range(-0.5, 0.5)
	var yat := randf_range(-0.8, 0.8)
	tw.parallel().tween_method(func(k: float): pl.rotation = Vector3(0, don * k, yat * sin(k * PI)), 0.0, 1.0, 1.0)
	tw.tween_callback(func():
		Audio.sfx_at("kalas", pl, -4.0, 0.92)
		Vfx.dust(self, pl.global_position, 0.6))


var _kacan: Array = []      # [işçi, yeri, yönü, işi]: kalas düşerken altından çekilenler

## İkinci katta kalasın altına denk gelen işçi çatırtıyı duyar, iki adım açılır; yenisi çakılınca işine döner (kalas da, düşen
## Tolga da üstlerine iniyordu)
func _altindan_kac(x: float) -> void:
	if Stage.fast():
		return
	var altta: Array = [climber, _yardimci]
	altta.append_array(level.get_children())
	for c: Node in altta:
		var w := c as Person
		if w == null or absf(w.position.y - Bogaz.DECK2_Y) > 0.5 or absf(w.position.x - x) > 1.35 or w.position.z > -21.4:
			continue
		_kacan.append([w, w.position, w.rotation.y, w.activity])
		w.set_activity("")
		w.emote("surprise")
		w.rotation.y = 0.0
		w.create_tween().tween_property(w, "position:z", -20.6, 0.6).set_trans(Tween.TRANS_SINE)


func _ise_don() -> void:
	for q: Array in _kacan:
		var w: Person = q[0]
		if not is_instance_valid(w):
			continue
		w.rotation.y = PI
		var tw := w.create_tween()
		tw.tween_property(w, "position", q[1], 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func():
			w.rotation.y = q[2]
			w.set_activity(q[3])
			if q[3] == "hammer":
				w.give_tool("hammer")
			elif q[3] == "stir":
				w.give_tool("paddle", {"aim": Vector3(-0.55, 0.62, 0.35)}))
	_kacan.clear()


func _reset_planks() -> void:
	_ise_don()
	for i in 6:
		_plank_t[i] = 0.0
		var dus = level.planks[i].get_meta("dusus") if level.planks[i].has_meta("dusus") else null      # düşmekte olan kalas da yerine çakılır (tween geri çekiyordu)
		if dus is Tween and (dus as Tween).is_valid():
			(dus as Tween).kill()
		if _plank_gone[i]:
			# Ustalar yeni kalas çaktı
			_plank_gone[i] = false
			var pl: Node3D = level.planks[i]
			pl.position.y = Bogaz.WALK_Y - 0.08
			pl.rotation = Vector3.ZERO
			for c in pl.get_children():
				if c is StaticBody3D:
					(c as StaticBody3D).collision_layer = 1
		else:
			level.planks[i].position.y = Bogaz.WALK_Y - 0.08
			level.planks[i].rotation = Vector3.ZERO


# ================================================================ 1b. çıkrık

var _stone: Node3D
var _rope: MeshInstance3D
var _guide: MeshInstance3D
var _lower_req := false
var _inebilir := false         # taş yukarıda, "İndir" istemi ekranda


## Aşağıdan seslenenler (Zağanos, Halil, Sultan) rıhtımda, kuleye bakan küçük bir heyet: kartta stüdyo kopyası değil
## aşağıdaki kendileri görünür. Kuleden bakıldığı için iskele kalasının ardında kalmaları görünürlük hatası sayılmaz.
func _dignitaries() -> void:
	for d: Array in [["SPK_ZAGANOS", Vector3(8.0, 0, -9.5)], ["SPK_FATIH", Vector3(9.7, 0, -9.0)], ["SPK_HALIL", Vector3(11.4, 0, -9.5)]]:
		var p := Person.new(PortraitLooks.look(d[0])["p"])
		p.set_meta("spk", d[0])
		p.set_meta("afar", true)
		p.position = (d[1] as Vector3) + Vector3(0, Bogaz.QUAY_Y, 0)
		add_child(p)
		p.face_toward(Vector3(0.0, Bogaz.QUAY_Y, -23.0))
		p.look_target = player


## Ayak üstü sözler sırayla: her biri öncekinin sesi bitince istenir (üst üste istenince 6 sn'den çok bekleyen söz
## sessizce atılıyor, Firuz'un atış emri ve Urban'ın öğüdü duyulmuyordu). Beklenmeden çağrılır: oyun sürer.
## l: [[kim, anahtar, sn], ...]; fazlar: sözün geçerli olduğu evreler; atis: fitil yanınca kalan sözler susar.
func _sirayla(l: Array, fazlar: Array, atis := false) -> void:
	for s: Array in l:
		await hud._wait_bark_voice(12.0)
		if not is_inside_tree() or not (phase in fazlar) or (atis and is_instance_valid(crew) and crew.state in ["fly", "done"]):
			return
		hud.bark(s[0], s[1], s[2])


var _hits_this := 0            # eldeki taşın çarpma sayısı (üçüncüde kıskaç açılır)
var _yuz_yil := false          # Tolga "beş yüz yılı geçer" dedi

## Ustanın çarpma sözü; ilkinde Tolga "yüz yıl sonra da biri bakacak" sözünü yanıtlar. Beklerken taş yerine oturduysa,
## düştüyse ya da yeniden çarptıysa söz bayattır, söylenmez.
func _carpma_sozu(no: int) -> void:
	await hud._wait_bark_voice(12.0)
	if phase != "crane" or crane_hits != no or _hits_this == 0:
		return
	hud.bark("SPK_MASON", "D33O_M_STONE_BAD", 2.5)
	if not _yuz_yil:
		_yuz_yil = true
		_sirayla([["SPK_TOLGA", "D33O_T_STONE", 3.0]], ["crane"])


func _crane() -> void:
	phase = "crane"
	_dignitaries()
	_cikrik_sozu()
	# Vincin başına kendi yürür (dört adım öteden ışınlanıyordu)
	var vinc := Vector3(0.0, Bogaz.TOP_Y + 0.1, -25.6)
	if Stage.fast():
		player.global_position = vinc
	else:
		await Stage.walk_player(player, vinc, 0.0, Bogaz.ARM_TIP + Vector3(0, -6.0, 0), 4.0)
		var kay := create_tween()
		kay.tween_property(player, "global_position", vinc, maxf(0.05, player.global_position.distance_to(vinc) / 2.6)).set_trans(Tween.TRANS_SINE)
		await kay.finished
	player.face(Bogaz.ARM_TIP + Vector3(0, -6.0, 0))
	_rope = Bogaz.make_rope(self)
	# Kılavuz ipi (yayma P3): taştan Tolga'nın iki yumruğuna, oradan ayağının dibindeki kangala. Yakın planda yuvarlak
	# kesitli, dış çizgisiz ağ (ip kameranın sol altında havada bitiyordu)
	_guide = _tube_node()
	_guide_coil = _tube_node()
	_guide_coil.mesh = ThraceRoad.tube_mesh(ThraceRoad.coil_points(0.26, 3.0, 0.018), 0.017, GUIDE_COL)
	_guide_coil.global_position = Vector3(0.5, Bogaz.TOP_Y + 0.0, -25.15)
	var left := CRANE_TIME
	var theta := 0.0
	var omega := 0.0
	var lift := 0.0
	# Bora saate değil taşa bağlı (hızlı oynayan hiç görmüyordu): ikinci taşta bir kez, üçüncüde çıkrık da boşalır, son taşta
	# üst üste. Rüzgâr her taşta biraz daha sertleşir. Süre taş kule kenarının üstünde göründükten sonra işler (gor): bora
	# ve boşalma taş gizliyken oluyordu
	var gor := 0.0
	var gusts := []
	var taslar := -1
	var bosal := false
	var dusus := 0.0
	const SERT := [0.8, 1.0, 1.15, 1.35]
	var gust_warn := -1.0
	var gust := 0.0
	var drop_once := _variant() == "fall"
	var bark_wind := false
	_new_stone()
	player.frozen = true
	await get_tree().create_timer(0.4, false).timeout
	while stones_set < STONES and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		left -= dt
		var elapsed := CRANE_TIME - left
		hud.set_objective(tr("UI_OBJ33O_CRANE") % [stones_set, STONES])
		if taslar != stones_set:
			taslar = stones_set
			gor = 0.0
			gusts = [[], [1.3], [1.2], [1.1, 6.5, 12.5, 19.5]][mini(stones_set, 3)]
			bosal = stones_set == 2
		# Üçüncü taş: bora vururken çıkrık elden kaçar, taş yarı yola kadar boşalır; işçiler yeniden yüklenir
		if bosal and gust > 0.6:
			bosal = false
			dusus = minf(0.36, maxf(lift - 0.08, 0.0))
			Audio.sfx("ship_haul", -1.0, 1.7)
			Fx.trauma(0.25)
			for w in _turners:
				w.emote("surprise")
		# Tambur: işçiler kolu çevirir, taş yükselir
		if dusus > 0.0:
			var in_ := minf(dusus, dt * 0.85)
			dusus -= in_
			lift -= in_
			(level.get_node("Drum") as Node3D).rotation.x -= dt * 11.0
			if dusus <= 0.0:
				omega += 0.8      # kısa kalan ip gerilir, taş savrulur
				Audio.sfx("ip_ger", -2.0, 0.90)
				Fx.trauma(0.2)
		elif lift < 1.0:
			lift = minf(lift + dt * (0.225 if lift < 0.72 else 0.1), 1.0)      # yine 6 sn; gizli kalan kısmı çabuk geçer
			var drum := level.get_node("Drum") as Node3D
			drum.rotation.x += dt * 2.0
			for w in _turners:
				if w.rig:
					w.rig.lock = 1
					w.rig.arm_r.rotation = Vector3(-1.2 + sin(elapsed * 4.0) * 0.6, 0, 0.2)
					w.rig.arm_l.rotation = Vector3(-1.2 + cos(elapsed * 4.0) * 0.6, 0, -0.2)
		# Bora: 1 sn önce uyarı
		if lift >= GORUNUR or (gor > 0.0 and gust > 0.0):
			gor += dt
		if gusts.size() > 0 and lift >= GORUNUR and gor > float(gusts[0]) - 1.0 and gust_warn < 0.0:
			gust_warn = 1.0
			hud.set_qte(tr("UI_HINT33O_GUST"))
		if gust_warn > 0.0:
			gust_warn -= dt
			if gust_warn <= 0.0:
				gusts.pop_front()
				gust = 1.0
				gust_warn = -1.0
				hud.set_qte("")
				if not bark_wind and _ses_bos():      # vezirler konuşurken değil: sonraki borada
					bark_wind = true
					hud.bark("SPK_TOLGA", "D33O_T_WIND", 2.5)
		gust = maxf(0.0, gust - dt * 0.8)
		# Sarkaç: rüzgâr iter (3–5 sn'de bir), kılavuz ipi (A/D) çeker ya da salar
		var input := Input.get_axis("move_left", "move_right")
		if GameState.autotest:
			input = clampf(-theta * 3.0 - omega * 1.2, -1.0, 1.0)
		var wind := (sin(elapsed * 1.7) * 0.35 + sin(elapsed * 0.53) * 0.25) * float(SERT[mini(stones_set, 3)]) + gust * 2.4
		omega += (-theta * 3.2 + wind * 0.8 + input * 1.8 - omega * 0.25) * dt
		theta += omega * dt
		theta = clampf(theta, -1.2, 1.2)
		balance.visible = true
		balance.value = theta / 0.9
		balance.win = OYNA_ESIK / 0.9
		balance.ruzgar = clampf(wind, -1.0, 1.0)
		var hang := Bogaz.ARM_TIP + Vector3(sin(theta) * 4.0, -lerpf(Bogaz.ARM_TIP.y - Bogaz.QUAY_Y - 1.2, 3.6, lift), 0)
		_stone.global_position = hang
		_stone.rotation.z = theta * 0.6
		Bogaz.rope(_rope, Bogaz.ARM_TIP, hang + Vector3(0, 0.45, 0))
		# Bakış taşı izler: yükselirken aşağıya, rıhtıma doğru (taş gelene dek boş denize bakılıyordu)
		var bv := hang + Vector3(0, 0.6, 0) - player.camera.global_position
		player.camera.rotation.x = lerpf(player.camera.rotation.x, clampf(atan2(bv.y, Vector2(bv.x, bv.z).length()), -0.62, -0.12), 1.0 - exp(-dt * 3.0))
		_guide_lay(hang + Vector3(0, 0.1, -0.3), input)
		var ok := absf(theta) < OYNA_ESIK
		_inebilir = lift >= 1.0
		hud.set_prompt(tr("UI_PROMPT33O_LOWER") if _inebilir else "")
		if lift >= 1.0 and (_lower_req or (GameState.autotest and (ok or (drop_once and crane_hits == 0 and absf(theta) > 0.3)))):
			_lower_req = false
			if ok and not (drop_once and crane_hits == 0):
				_inebilir = false
				await _set_stone()
				_lower_req = false
				stones_set += 1
				# Atasözü bir kez, taş oturduğu anda (başka söz sürüyorsa sonraki taşta; dört taşta dört kez söyleniyordu)
				if not _atasozu and stones_set < STONES and _ses_bos():
					_atasozu = true
					hud.bark("SPK_MASON", "D33O_M_STONE_1", 2.5)
				elif not _atasozu and stones_set == STONES - 1:      # hızlı bitirende hiç söylenmiyordu: son taştan önce sırasını bekler
					_atasozu = true
					_sirayla([["SPK_MASON", "D33O_M_STONE_1", 2.5]], ["crane"])
				_hits_this = 0
				if stones_set < STONES:
					_new_stone()
					lift = 0.0
					theta = 0.0
					omega = 0.0
			else:
				crane_hits += 1
				_hits_this += 1
				drop_once = false
				left -= 6.0
				omega -= signf(theta) * 2.0
				Audio.sfx("tas", -6.5, 1.04)
				Fx.trauma(0.3)
				Vfx.dust(self, _stone.global_position, 0.6)
				for k in 3:
					var ch := Node3D.new()
					add_child(ch)
					ch.global_position = _stone.global_position
					Kit.yontma(ch, [[Vector3(0, -0.07, 0), Vector3(0.22, 0.14, 0.17), k * 50.0, Bogaz.C_STONE]], true)
					var ct := ch.create_tween()
					ct.tween_property(ch, "position", ch.position + Vector3(randf_range(-2, 2), -12.0, randf_range(-1, 2)), 1.2).set_ease(Tween.EASE_IN)
					ct.tween_callback(ch.queue_free)
				if _hits_this < 3:
					_carpma_sozu(crane_hits)
				else:
					# Kıskaç açılır: taş düşer, yeni taş. Uyarı düşüşle birlikte: önceki sözü keser
					hud.bark("SPK_MASON", "D33O_M_DROP", 3.0, true)
					var st := _stone
					var ft := st.create_tween()
					ft.tween_property(st, "global_position:y", Bogaz.QUAY_Y + 0.4, 1.0).set_ease(Tween.EASE_IN)
					ft.tween_callback(func(): Vfx.dust(self, st.global_position, 1.0))
					left -= 15.0
					_hits_this = 0
					_new_stone()
					lift = 0.0
					theta = 0.0
					omega = 0.0
	_inebilir = false
	balance.visible = false
	balance.win = 0.0
	balance.ruzgar = 0.0
	hud.set_qte("")
	hud.set_prompt("")
	hud.set_objective("")
	for w in _turners:
		if w.rig:
			w.rig.lock = 0
	if is_instance_valid(_stone) and stones_set < STONES:
		_stone.queue_free()
	_rope.visible = false
	_guide.visible = false
	_guide_coil.visible = false
	player.release_both()
	await _sultana_in()


const GORUNUR := 0.82          # taş bu yükseklikte kule kenarının ve konmuş taşların üstünden görünür
var _atasozu := false


## Şu an konuşan yok (açık replik, sıradaki söz, çalan ses)
func _ses_bos() -> bool:
	return not hud.chain_busy() and not hud.line_open and not (hud._bark_busy and hud._voice.playing)


## Aşağıdaki vezirler, ustanın tarifi bitince sırayla; Tolga'nın yanıtı onların ardından ("iki vezir" derken ikisi de konuşmuş olur)
func _vezirler() -> void:
	while is_inside_tree() and phase == "crane" and hud.chain_busy():
		await get_tree().process_frame
	await _sirayla([["SPK_ZAGANOS", "D33O_Z_01", 4.0], ["SPK_HALIL", "D33O_H_01", 4.0], ["SPK_TOLGA", "D33O_T_03", 3.0]], ["crane"])


## Kule kapandı: Tolga iskeleden iner, rıhtımda bekleyen Sultan'ın önüne gelir; Sultan'ın sözü ve Edirne'deki havuz orada,
## yüz yüze (kule tepesinde hedefsiz, görünmeyen birinin sesi olarak dinleniyordu). İki merdiven de inilir (E).
func _sultana_in() -> void:
	phase = "crane_bitti"
	_tas_basamagi()
	player.frozen = false
	_reset_planks()
	for l in [level.ladder1, _ladder3]:
		if is_instance_valid(l):
			(l as Ladder).inilir = true
	var sultan: Person = null
	for p in get_children():
		if p is Person and p.get_meta("spk", "") == "SPK_FATIH":
			sultan = p
	hud.soz_akisi([["SPK_MASON", "D33O_M_DONE" if stones_set >= STONES else "D33O_M_DONE_LATE"]], {"is": true})
	if GameState.autotest and sultan:
		player.global_position = sultan.global_position + Vector3(0.0, 0.05, 3.0)
	var t := 0.0
	while is_instance_valid(sultan) and t < 180.0:
		var p := player.global_position
		if p.y < Bogaz.QUAY_Y + 1.0 and Vector2(p.x - sultan.global_position.x, p.z - sultan.global_position.z).length() < 4.2:
			break
		# İşaret adım adım: yürüme yolunun ucundaki merdiven, alt merdiven, Sultan
		var yer := sultan.global_position + Vector3(0, 1.7, 0)
		if p.y > Bogaz.DECK2_Y + 3.0 and is_instance_valid(_ladder3):
			yer = _ladder3.top_exit() + Vector3(0, 0.9, 0)
		elif p.y > Bogaz.DECK2_Y - 0.6:
			yer = level.ladder1.top_exit() + Vector3(0, 0.9, 0)
		hud.set_objective(tr("UI_OBJ33O_IN"), yer)
		if _yedek_kaldi and p.y < Bogaz.WALK_Y - 0.4 and _ses_bos():
			_yedek_kaldi = false
			hud.bark("SPK_TOLGA", "D33O_T_LADDER2", 3.0)
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
	hud.set_objective("")
	await hud.soz_bitsin()
	if is_instance_valid(sultan):
		Stage.oyuncu_don(player, sultan.global_position + Vector3(0, 1.6, 0), 0.5)
	await hud.soz_akisi([["SPK_FATIH", "D33O_F_01"], ["SPK_TOLGA", "D33O_T_04"]])
	# Ara bölüm (Edirne, 1444; Büro'nun kalibrasyon atlaması): Fatih havuzdaki adamı tanır. Sekiz yıl geçmiştir, Tolga için
	# iki saat.
	var who := str(GameState.flags.get("edirne_who", ""))
	if who != "":
		await hud.soz_akisi([["SPK_FATIH", "D33O_F_EDIRNE_" + who.to_upper()], ["SPK_TOLGA", "D33O_T_EDIRNE"]])
	player.frozen = true


## Yuvalar dolunca yürüme yoluna konmuş taşların (diz boyu) üstünden geçilir: katı, iki yanı yürünecek kadar eğik. Taşların
## çarpışması yoktu, içlerinden yürünürdü
func _tas_basamagi() -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sek := ConvexPolygonShape3D.new()
	var nk := PackedVector3Array()
	for x: float in [-3.15, 3.15]:
		for q: Vector2 in [Vector2(-24.6, Bogaz.TOP_Y - 0.02), Vector2(-23.75, Bogaz.TOP_Y + 0.56), Vector2(-22.8, Bogaz.TOP_Y + 0.56), Vector2(-21.75, Bogaz.WALK_Y - 0.1), Vector2(-24.6, Bogaz.TOP_Y - 0.3)]:
			nk.append(Vector3(x, q.y, q.x))
	sek.points = nk
	cs.shape = sek
	b.add_child(cs)
	b.set_meta("ground", true)
	add_child(b)
	_agustos.append(b)      # kasımda kule yükselir, iskeleyle birlikte kalkar


var _sockets_used := 0
var _guide_coil: MeshInstance3D
const GUIDE_COL := Color("c8a878")


func _tube_node() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.set_meta("no_walk", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = ThraceRoad.tube_material()
	add_child(mi)
	return mi


## Kılavuz ipi: taştan (stone_pt) iki yumruktan geçip kangala. A/D ile çekerken eller geri ve yana gelir. Uçlar 5 mm'den
## az oynadıysa ağ yeniden kurulmaz.
func _guide_lay(stone_pt: Vector3, pull: float) -> void:
	# İp iki yumruktan bir çizgide geçer: öndeki el hedefe doğru, arkadaki el geride (eller ipe dik bir çubuk tutar
	# gibi yan yana durmasın)
	var back := absf(pull) * 0.05
	var c := player.camera
	var d := c.to_local(stone_pt)
	d = (d / maxf(d.length(), 0.01))
	var base := Vector3(-0.02 + pull * 0.03, -0.25 - back * 0.4, -0.52 + back)
	player.hold_both(base - d * 0.11 + Vector3(-0.04, 0, 0), base + d * 0.11 + Vector3(0.04, 0, 0))
	var l: Vector3 = player.free_rig.socket.global_position if player.free_rig and player.free_rig.socket else player.camera.to_global(Vector3(-0.14, -0.22, -0.56))
	var r: Vector3 = player.rig.socket.global_position if player.rig and player.rig.socket else player.camera.to_global(Vector3(0.09, -0.26, -0.49))
	var up := player.camera.global_transform.basis.y * 0.035      # avucun ortası
	l += up
	r += up
	var pts: Array = Stage.sag_points(stone_pt, r, 0.08, 10)
	pts.append(l)
	var below := l + (l - r).normalized() * 0.08 + Vector3(0, -0.3, 0)
	pts.append(below)
	pts.append_array(Stage.sag_points(below, _guide_coil.global_position + Vector3(0, 0.08, 0), 0.0, 1).slice(1))
	var last: Array = _guide.get_meta("tube_pts", [])
	if last.size() == pts.size():
		var same := true
		for i in pts.size():
			if (last[i] as Vector3).distance_squared_to(pts[i]) > 0.000025:
				same = false
				break
		if same:
			return
	_guide.set_meta("tube_pts", pts.duplicate())
	_guide.mesh = ThraceRoad.tube_mesh(pts, 0.016, GUIDE_COL)


func _new_stone() -> void:
	_stone = Node3D.new()
	add_child(_stone)
	var b := Node3D.new()      # yontulmuş, köşeleri kırık yapı taşı (keskin kenarlı bir kutuydu)
	_stone.add_child(b)
	Kit.yontma(b, [[Vector3(0, -0.35, 0), Vector3(1.2, 0.7, 0.9), 0.0, Bogaz.C_STONE.darkened(0.1)]], true)
	b.set_meta("stone", true)
	# Kıskaç: taşın iki yanındaki oyuklara geçen demir kollar
	var kis: Array = []
	for sx: float in [-1.0, 1.0]:
		kis.append([Vector3(sx * 0.6, -0.06, 0), Vector3(sx * 0.7, 0.1, 0), 0.03])
		kis.append([Vector3(sx * 0.7, 0.09, 0), Vector3(-sx * 0.06, 0.62, 0.03 * sx), 0.028])
	kis.append([Vector3(0, 0.57, -0.07), Vector3(0, 0.57, 0.07), 0.04])
	Mutfak.direkler(_stone, kis, Color("3a3a40"), 339)
	_stone.global_position = Bogaz.ARM_TIP + Vector3(0, -(Bogaz.ARM_TIP.y - Bogaz.QUAY_Y - 1.2), 0)


## Taşı yuvaya indir: kol taşın üstüne döner, halkası kol boyunca içeri kayar, halat hep taşa bağlıdır, kılavuz ipi taşı izler;
## yakındaki usta gelip taşı eliyle yuvasına alır (halat gizleniyor, taş 7 m'yi havada kendi başına uçuyordu)
func _set_stone() -> void:
	var target: Vector3 = Bogaz.SOCKETS[_sockets_used % 4]
	_sockets_used += 1
	var st := _stone
	var from := st.global_position
	var don0 := st.rotation
	var usta: Person = null
	for u in _masons_top:
		if usta == null or absf(u.global_position.x - target.x) < absf(usta.global_position.x - target.x):
			usta = u
	var ev := usta.position if usta else Vector3.ZERO
	var hizli := Stage.fast()
	if usta and not hizli:
		usta.set_activity("")
		_usta_gel(usta, Vector3(target.x + signf(ev.x) * 0.98, Bogaz.TOP_Y, target.z - 0.35), target)
	var tw := st.create_tween()
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(st):
			return
		var yatay := smoothstep(0.0, 0.8, k)
		var o := from.lerp(target, yatay)
		# Önce kenarı aşacak kadar kalkar, yuvanın üstünde durur, sonra iner
		o.y = lerpf(lerpf(from.y, target.y + 0.95, smoothstep(0.0, 0.35, k)), target.y + 0.35, smoothstep(0.8, 1.0, k))
		st.global_position = o
		st.rotation = don0.lerp(Vector3.ZERO, smoothstep(0.0, 0.6, k))
		var kol := o - Bogaz.ARM_PIVOT
		level.arm.rotation.y = atan2(kol.x, kol.z)
		var ust := Vector3(o.x, Bogaz.ARM_TIP.y, o.z)
		Bogaz.rope(_rope, ust, o + Vector3(0, 0.45, 0))
		_guide_lay(o + Vector3(0, 0.1, -0.3), 0.0)
		var bv := o + Vector3(0, 0.2, 0) - player.camera.global_position
		player.camera.rotation.x = lerpf(player.camera.rotation.x, clampf(atan2(bv.y, Vector2(bv.x, bv.z).length()), -0.62, 0.1), 0.12), 0.0, 1.0, 0.1 if hizli else 2.0)
	await tw.finished
	Audio.sfx("agir_otur", -7.5, 0.96)
	for c in st.get_children():
		if not (c as Node).has_meta("stone"):
			(c as Node3D).visible = false
	Props.box(self, Vector3(1.3, 0.06, 1.0), target + Vector3(0, 0.0, 0), Color("b8b0a0"))      # taşan harç
	for u in _masons_top:
		Audio.sfx_at("cekic", u, -3.0, 0.96)
	# Boş kanca geri döner
	var a0: float = level.arm.rotation.y
	var kanca := st.global_position + Vector3(0, 0.9, 0)
	var geri := create_tween()
	geri.tween_method(func(k: float) -> void:
		level.arm.rotation.y = lerpf(a0, 0.0, k)
		var u := Vector3(kanca.x, Bogaz.ARM_TIP.y, kanca.z).lerp(Bogaz.ARM_TIP, k)
		Bogaz.rope(_rope, u, u + Vector3(0, lerpf(kanca.y - Bogaz.ARM_TIP.y, -4.0, k), 0)), 0.0, 1.0, 0.05 if hizli else 0.7)
	await geri.finished
	level.arm.rotation.y = 0.0
	if usta and not hizli:
		_usta_don(usta, ev)


func _usta_gel(u: Person, yer: Vector3, tas: Vector3) -> void:
	await Stage.walk_on_ground(u, yer, func(_x: float, _z: float) -> float: return Bogaz.TOP_Y, 2.4, tas)
	if is_instance_valid(u):
		u.reach_to(tas + Vector3(signf(yer.x - tas.x) * 0.5, 0.3, 0), 1.0)


func _usta_don(u: Person, ev: Vector3) -> void:
	await Stage.walk_on_ground(u, ev, func(_x: float, _z: float) -> float: return Bogaz.TOP_Y, 1.8, ev + Vector3(0, 0, 2))
	if is_instance_valid(u) and phase in ["crane", "crane_bitti"]:
		u.position = ev
		u.rotation.y = 0.0
		u.set_activity("hammer")
		u.give_tool("hammer")


# ================================================================ 2. gümrük (Kasım 1452)

var genoa: Node3D
var boat: Node3D
var _rowers: Array[Person] = []
var _ladder_side: Node3D
var _cargo: Dictionary = {}
var _inspected: Dictionary = {}
var _lift_bale := false


func _toll() -> void:
	phase = "toll"
	await hud.fade_to(1.0, 0.8)
	level.make_november()
	_agustos_bitti()
	await hud.card([[tr("UI_CH33O_TOLL"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	# Firuz rıhtımda; Ceneviz gemisi yelkeni inik, akıntıyla sürükleniyor
	firuz = Person.new({"coat": Color("6a1a1a"), "pants": Color("e8e0d0"), "hat": "turban", "mustache": true, "beard": true, "skin": Color("c89070")})
	firuz.set_meta("spk", "SPK_FIRUZ")
	add_child(firuz)
	firuz.position = Vector3(5.9, Bogaz.QUAY_Y, -7.0)
	firuz.look_target = player
	genoa = SeaBattle.carrack(self, GENOA, -PI * 0.5, 6, 3301)
	# Yelkeni inik: emre uyup durdu, akıntıyla sürükleniyor (yelkenleri açık görünüyordu)
	for s: Node3D in genoa.get_meta("sails", []):
		var w: float = s.get_meta("w")
		s.visible = false
		Gemi.sarili(s.get_parent(), Vector3(-w * 0.56, w * 0.5 - 0.14, 0.12), Vector3(w * 0.56, w * 0.5 - 0.14, 0.12), 0.21, Color("c4b797"), int(w))
	genoese = Person.new({"coat": Color("2f4a6a"), "pants": Color("2a2226"), "hat": "berretta", "mustache": true, "beard": true,
		"skin": Color("e0b08a"), "n": 72})
	genoese.set_meta("spk", "SPK_GENOESE")
	if EsyaModel.acik():      # Bölüm 27'de rıhtımda konuşan tüccarın kendisi (miğferli Ceneviz askeri olarak beyan veriyordu)
		genoese.set_meta("gderi_tip", "ceneviz_tuccar")
		genoese.set_meta("gderi_tohum", 24)
	genoa.add_child(genoese)
	genoese.position = Vector3(0.6, SeaBattle.CARRACK_DECK, 1.0)
	genoese.look_target = player
	if EsyaModel.acik() and EsyaModel.var_mi("esya_sehzade_defteri"):      # yük beyanı koltuğunun altında
		genoese.tuck(EsyaModel.kur("esya_sehzade_defteri", AABB(Vector3(-0.095, -0.03, -0.135), Vector3(0.19, 0.06, 0.27)),
			{"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"}))
	_gemi_isleri()
	_build_cargo()
	_build_boat()
	_resif_kur()
	player.global_position = Vector3(7.8, Bogaz.QUAY_Y + 0.05, -5.6)      # kayık on adım ötede (bir adım ötedeydi, ilk saniyede biniliyordu)
	player.face(firuz.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	# Sözler oyuncu rıhtımda serbestken; kayığa kendisi biner (73 sn kilitliydi, sonra karartmayla kendini kayıkta buluyordu)
	player.frozen = false
	_rihtim_sozu()
	await _kayiga_bin()
	# Erken binen beklemez: kayık hemen açılır. Görevi anlatan söz (FZ_02: ambarı say, beyanla karşılaştır) kesilmez: Firuz
	# rıhtımın kenarına gelip ayrılan kayığın ardından seslenir (binince kalan sözler atılıyordu)
	_kayikta = true
	_erken = _fz_soz < 3 or hud.line_open
	Stage.walk_on_ground(firuz, Vector3(10.4, 0, -1.5), Bogaz.ground_y, 1.9, boat.global_position)
	while GameState.autotest and hud.chain_busy():
		await get_tree().process_frame
	await _row()
	await _board()
	await _hold()


## Durdurulan Ceneviz gemisinde herkesin işi var: iki tayfa inen yelkenin halatını toplar, ikisi başta söyleşir, ikisi yaklaşan
## kayığı gözler (altısı da küpeştede sırtını dönüp kıpırdamadan duruyordu)
func _gemi_isleri() -> void:
	var t: Array[Person] = []
	t.assign((genoa.get_meta("crew", []) as Array).filter(func(c: Node) -> bool: return c is Person))
	if t.size() < 6:
		return
	# Halatçı geniş güvertede çömelir (küpeşte önündeki yükseltide kangal bordaya giriyordu). Duruşu önceden oturur: tutuş
	# gövdeyi kilitler, sonradan çömelemez (ayakta kalıyor, halat ellerinin altında boşta duruyordu)
	t[3].position = Vector3(1.9, SeaBattle.CARRACK_DECK, 0.0)
	t[3].rotation.y = 0.0
	t[3].set_activity("crouch")
	for k in 12:
		t[3].rig.update(0.1, false, false)
	Brigantin.rodada(genoa, t[3])
	Brigantin.kangalda(t[5])
	for p: Person in [t[2], t[4]]:
		p.look_target = player
	# Başta söyleşen ikili güverteye iner, birbirine döner
	t[0].position = Vector3(-0.75, SeaBattle.CARRACK_DECK, -5.9)
	t[1].position = Vector3(0.45, SeaBattle.CARRACK_DECK, -5.8)
	Sohbet.halka([t[0], t[1]], {"topla": false})


## Rıhtımdaki ve kayıktaki sözler tek sıra: T_06'dan sonrası kayığa binince akar
const RIHTIM_SOZ := [["SPK_FIRUZ", "D33O_FZ_01"], ["SPK_TOLGA", "D33O_T_05"], ["SPK_FIRUZ", "D33O_FZ_02"], ["SPK_TOLGA", "D33O_T_06"],
	["SPK_FIRUZ", "D33O_FZ_03"], ["SPK_ROWER", "D33O_R_01"]]
var _fz_soz := 0          # RIHTIM_SOZ'dan başlayan son sözün sırası (1'den)
var _kayikta := false
var _erken := false       # Firuz görevi anlatmadan bindi


func _rihtim_sozu() -> void:
	var l: Array = []
	for i in RIHTIM_SOZ.size():
		l.append(RIHTIM_SOZ[i] + [func(): _fz_soz = i + 1])
	await hud.soz_akisi(l, {"is": true, "bekle": func() -> bool: return _fz_soz >= 3 and not _kayikta})


## Oyuncu rıhtıma yanaşık kayığa yürür, E ile kıçına atlar
func _kayiga_bin() -> void:
	var kenar := Vector3(13.4, Bogaz.QUAY_Y, -0.9)
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if GameState.autotest:
			break
		var p := player.global_position
		hud.set_objective(tr("UI_OBJ33O_KAYIK"), boat.to_global(Vector3(0, 1.4, KOLTUK.z)))
		var yakin := not _fishing and p.y > Bogaz.QUAY_Y - 0.4 and Vector2(p.x - kenar.x, p.z - kenar.z).length() < 2.0
		hud.set_prompt(tr("UI_PROMPT33O_KAYIK") if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			break
	hud.set_prompt("")
	hud.set_objective("")
	await _kurek.bin()
	boat.create_tween().tween_property(boat, "rotation:z", 0.0, 0.6).from(0.07)
	_ileri_bak()


## Kayıkta ilk bakış: gemi üstte, sapları tutan eller altta görünür
func _ileri_bak() -> void:
	var q := genoa.global_position
	var goz := player.camera.global_position
	q.y = goz.y - 0.16 * Vector2(q.x - goz.x, q.z - goz.z).length()
	player.face(q)


func _build_boat() -> void:
	boat = Node3D.new()
	add_child(boat)
	boat.position = Vector3(11.8, -0.15, 1.35)      # bordasını rıhtıma vermiş
	boat.rotation.y = PI * 0.5
	Vfx.wake(boat, 0.0, {"stern": Vector3(0, 0, 3.2), "bow": Vector3(0, 0, -3.3), "width": 1.6})      # kayığın izi (yayma P3)
	var ks := [
		{"z": -3.4, "w": 0.1, "top": 0.95, "bottom": 0.4},
		{"z": -1.0, "w": 1.0, "top": 0.75, "bottom": -0.1},
		{"z": 1.4, "w": 0.95, "top": 0.75, "bottom": -0.1},
		{"z": 3.4, "w": 0.1, "top": 1.0, "bottom": 0.5},
	]
	boat.add_child(LowPoly.hull(ks, Color("4a3422"), Color("6a4a2c"), 0.6))
	Mutfak.kalaslar(boat, Kit.kayik_tahta(ks, 0.35, [[-1.51, 0.67], [-0.1, 0.67], [2.35, 0.62]]))      # içinden deniz görünüyordu. Oturak kürekçinin kalçasının altında (ölçüldü)
	for k in 2:
		var r := Person.new({"coat": [Color("8a6a4a"), Color("6a5040")][k], "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("c89070")})
		r.set_meta("spk", "SPK_ROWER")
		r.set_meta("no_talk", true)
		r.set_meta("gderi_tip", ["osm_isci", "osm_azap"][k])      # kürekçi gemicidir, yeniçeri değil; ikisi eş olmasın
		boat.add_child(r)
		# Kıça (Tolga'ya) bakar, her elinde bir kürek; ıskarmozlar küpeştede, yarım metre kıç tarafında (OarGrip:
		# kürekler kürekçinin gövdesine yapışık değil, ıskarmozda döner, eller sapın ucunda)
		var z := -1.6 + k * 1.4
		r.position = Vector3(0, 0.35, z)
		r.set_activity("row")
		r.rig.row_phase = Rig.ROW_REST
		_rowers.append(r)
		var pair: Array = []
		for sx: float in [-1.0, 1.0]:
			pair.append([OarGrip.make_oar(boat, Vector3(sx * 0.82, 0.85, z + 0.5), sx, 0.6, 1.5, 0.03, Vector2(0.42, 0.15), 0.12), "auto"])
		OarGrip.attach(r, pair)
	_kurek = Kurekci.kur(boat, player, {"koltuk": KOLTUK, "olcer": meter, "kurekciler": _rowers})


## Akıntıburnu'nun sığ kayaları: kayığın yolunun solunda, akıntının altında (kaya yoktu; "Kayalar!" sözü boş denizde söyleniyordu)
const RESIF := Vector3(-3.2, 0.0, 35.3)
var _resif_n: Node3D


func _resif_kur() -> void:
	_resif_n = Node3D.new()
	add_child(_resif_n)
	var kaya: Array = []
	for k: Array in [[0.0, 0.0, 3.0, -0.9], [2.6, 1.2, 2.2, -0.8], [-2.4, 1.6, 1.9, -0.75], [0.8, -2.2, 1.5, -0.6], [4.6, -0.4, 1.3, -0.5], [-0.9, 3.4, 1.6, -0.7], [-3.9, -0.6, 1.0, -0.4]]:
		kaya.append([RESIF + Vector3(k[0], k[3], k[1]), k[2], false])
	var kr := RandomNumberGenerator.new()
	kr.seed = 3307
	Moloz.serp(_resif_n, kaya, kr, "Kaya", Color("8d8a80"))
	Kit.kopuk(_resif_n, Vector3(RESIF.x + 1.5, 0.07, RESIF.z), Vector2(13.0, 9.0), 0.7)
	Kit.kopuk(_resif_n, Vector3(RESIF.x + 5.5, 0.07, RESIF.z + 1.5), Vector2(9.0, 5.0), 0.5)


## Kürekçiler tempoyu oyuncudan bekler. Yolun ortasında akıntı kayığı Akıntıburnu'nun kayalarına çeker: yeşilde iki kürek
## kurtarır, olmazsa kayık kayaya bindirir ve kürekle itilerek ayrılır. Hiç basmayana kürekçiler ağır ağır kendileri çeker.
func _row() -> void:
	player.frozen = false      # yerinden kalkamaz (pinned) ama çekerken çevresine bakar
	# Kayıkta ve ip merdivende oyuncu yerine sabittir: kayığın gövdesi katı değil, altında su (çarpışmasız) var;
	# serbest bırakılsa suyun içinden haritanın altına düşerdi
	player.pinned = true
	meter.enabled = true
	_strokes.clear()
	var target := genoa.global_position + Vector3(0, 0, -5.5)       # iskele (sol) bordası
	var left := ROW_TIME
	var uyandi := false         # Firuz'un boş atışından sonra: kürekçiler sıkı çeker
	var speed := 0.0
	var rocks := false          # akıntı kayalara çekiyor
	var gecti := false          # kayalar geride
	var rock_good := 0
	var geri_t := 0.0           # kayadan itilip ayrılıyor
	var bos := 0.0              # en son basıştan beri
	var t := 0.0
	_ileri_bak()
	while boat.global_position.distance_to(Vector3(target.x, boat.global_position.y, target.z)) > 4.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		bos += dt
		# Görev sözü sürerken akıntı kayığı kayalara varmadan ağırlaştırır: söz "Kayalar!"la kesilmez, bu sürede süre işlemez
		var agir := not GameState.autotest and hud.chain_busy() and _fz_soz < (4 if _erken else 6)
		if not agir:
			left -= dt
		target = genoa.global_position + Vector3(0, 0, -5.5)
		if Input.is_action_just_pressed("jump"):
			meter.press()
		while _strokes.size() > 0:
			bos = 0.0
			var good: bool = _strokes.pop_front() or GameState.autotest
			if good:
				speed = minf(speed + 2.2, 7.5)
				if rocks:
					rock_good += 1
			else:
				speed *= 0.5
			Audio.sfx("kurek", -9.0, 1.07)
		speed = maxf(3.4 if uyandi else (2.0 if bos > 5.0 else 0.0), speed - dt * 0.7)
		# İşaret direk boyunda: öndeki kürekçinin yüzünün üstüne düşüyordu
		hud.set_objective(tr("UI_OBJ33O_ROW"), target + Vector3(0, 3.0 + 0.17 * boat.global_position.distance_to(target), 0))
		var to := target - boat.global_position
		to.y = 0.0
		var dir := to.normalized()
		var bp := boat.global_position
		var kv := Vector3(RESIF.x - bp.x, 0, RESIF.z - bp.z)
		if agir and not gecti:
			speed = minf(speed, maxf(0.6, (kv.length() - 17.6) * 0.15))
		var hiz := dir * speed + Vector3(0.9, 0, 0)
		if not gecti and not rocks and geri_t <= 0.0 and kv.length() < 17.0 and not agir:
			rocks = true
			rock_good = 0
			hud.set_qte(tr("UI_HINT33O_ROCKS"))
			hud.bark("SPK_ROWER", "D33O_R_ROCKS", 2.5, true)
			Audio.sfx("esinti", -8.5, 0.86)
		if rocks:
			hiz = kv.normalized() * (2.5 - 0.7 * rock_good)
			if rock_good >= 2:
				rocks = false
				gecti = true
				speed = 6.5
				hud.set_qte("")
			elif kv.length() < 4.6:      # bindirdi
				rocks = false
				geri_t = 2.6
				speed = 0.0
				left -= 10.0
				hud.set_qte("")
				Audio.sfx("tekne", -5.0, 0.90)
				Audio.sfx("wood_creak", 0.0, 0.7)
				Fx.trauma(0.6)
				Vfx.water_drops(self, bp + kv.normalized() * 2.4, 0.0, 14, 3.2)
				Vfx.water_ring(self, Vector3(bp.x, 0, bp.z) + kv.normalized() * 2.0, 0.0, 0.6, 3.0, 1.3, 0.6)
				boat.create_tween().tween_property(boat, "rotation:z", 0.0, 1.6).from(0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				for r in _rowers:
					r.emote("surprise")
		elif geri_t > 0.0:      # kürekle kayadan itilir
			geri_t -= dt
			hiz = -kv.normalized() * 4.2 * clampf(geri_t / 2.0, 0.0, 1.0)
			gecti = geri_t <= 0.0
		elif kv.length() < 7.0:      # geride kalan kayaya yeniden sürtünmez
			hiz -= kv.normalized() * 2.2
		boat.global_position += hiz * dt
		boat.rotation.y = lerp_angle(boat.rotation.y, atan2(-dir.x, -dir.z), dt * 2.0)
		if left <= 0.0 and not uyandi and not agir:
			# Firuz surdan boş barut atar, uyandırma: kürekçiler irkilir, sıkı çeker; gemidekiler de duyar (süre sessizce baştan
			# başlıyor, atış hiçbir şeyi değiştirmiyordu)
			uyandi = true
			_kurek.ayar["kendi_sn"] = 1.2
			hud.bark("SPK_FIRUZ", "D33O_FZ_LATE", 3.0)
			_bos_barut()
		if t > 240.0:
			boat.global_position = Vector3(target.x, boat.global_position.y, target.z)
	hud.set_qte("")
	meter.enabled = false
	hud.set_objective("")
	for r in _rowers:
		if r.rig:
			r.rig.row_phase = Rig.ROW_REST


## Rıhtımdaki küçük top boş barut atar: namlu parlar, kürekçiler sıçrar, gemidekiler rıhtıma döner
func _bos_barut() -> void:
	Vfx.gun_blast(self, (level.small_gun.get_node("Pivot/Muzzle") as Node3D).global_position, 1.0, Vector3.INF, true)
	Audio.sfx("top_orta", 4.0, 1.07)
	player.shake(0.3)
	for r in _rowers:
		r.emote("surprise")
	var bakan := {}
	for c: Node in genoa.get_meta("crew", []):
		if c is Person:
			bakan[c] = (c as Person).look_target
			(c as Person).look_target = level.small_gun
			if not c.has_meta("is_ip"):      # halatı elinde olan yalnız bakar: irkilme elini halattan ayırır
				(c as Person).emote("surprise")
	genoese.emote("surprise")
	await get_tree().create_timer(4.0, false).timeout      # sonra herkes işine döner
	for c in bakan:
		if is_instance_valid(c):
			(c as Person).look_target = bakan[c] if is_instance_valid(bakan[c]) else null


## Bordada ip merdiven: W ile tırman; gemi 4 sn'de bir yalpalar (1 sn önce uyarı); yalpada tırmanmaya devam eden suya düşer
func _board() -> void:
	# Merdiven ve kayık geminin kendisine bağlı: gemi akıntıyla sürüklenirken birlikte gider (eskiden merdiven denizde
	# yerinde kalıyor, gemi uzaklaşıyordu; oyuncu boşlukta tırmanıyordu)
	# Gövde su üstünde karınlı: merdiven en geniş yerin dışından sarkar (üst basamaklar ve eller kaplamanın içinde kalıyordu);
	# iki kalkanın arasında, ipleri küpeşteden aşıp içeri bağlanır
	var lad_local := Vector3(-3.79, 0.3, 1.34)
	_ladder_side = Node3D.new()
	genoa.add_child(_ladder_side)
	_ladder_side.position = lad_local
	for sx: float in [-0.25, 0.25]:
		var ust := SeaBattle.RAIL_TOP - lad_local.y
		Stage.rope(_ladder_side, Vector3(0, 0, sx), Vector3(0, ust - 0.22, sx), 0.0, 0.02)
		Stage.rope(_ladder_side, Vector3(0, ust - 0.22, sx), Vector3(0.3, ust + 0.05, sx), 0.0, 0.02)
		Stage.rope(_ladder_side, Vector3(0.3, ust + 0.05, sx), Vector3(0.62, ust - 0.3, sx), 0.0, 0.02)
	Slipway.kutuk_ertele = true
	for k in 12:
		if Slipway.kutuk_xf(_ladder_side, 0.026, 0.58, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.3 + k * 0.42, 0)), Color("8a6440")) == null:
			Props.box(_ladder_side, Vector3(0.06, 0.05, 0.55), Vector3(0, 0.3 + k * 0.42, 0), Color("8a6440"))
	Slipway.kutuk_ertele = false
	if GModel.acik():
		Slipway._kutuk_yenile(Slipway._kutuk_acc(_ladder_side))
	# Kayık son metreleri kayarak yanaşır: burnu gemi boyunca döner, kürekler içeri alınır, oyuncunun oturduğu yer merdivenin
	# dibine gelir (kayık ve oyuncu bir karede 5 m atlıyordu, kayığın burnu gövdenin içindeydi)
	var ters := absf(wrapf(genoa.rotation.y + PI - boat.rotation.y, -PI, PI)) < PI * 0.5
	var kayik_yer := lad_local + Vector3(-1.75, 0, KOLTUK.z if ters else -KOLTUK.z)
	var kayik_yon := func() -> float: return genoa.rotation.y + (PI if ters else 0.0)
	var otur := KOLTUK
	player.stow_hands(true)      # eşya güverteye dek cepte: iki el küreklerden basamaklara geçer
	_kurek.birak(false)
	_kurek.iceri_al()
	var b0 := boat.global_position
	var r0 := boat.rotation.y
	var yan := create_tween()
	yan.tween_method(func(k: float):
		var b1 := genoa.to_global(kayik_yer)
		boat.global_position = Vector3(lerpf(b0.x, b1.x, k), b0.y, lerpf(b0.z, b1.z, k))
		var y0 := boat.rotation.y
		boat.rotation.y = lerp_angle(r0, kayik_yon.call(), smoothstep(0.0, 0.85, k))
		player.rotation.y += wrapf(boat.rotation.y - y0, -PI, PI)
		player.global_position = boat.to_global(otur), 0.0, 1.0, 0.05 if Stage.fast() else clampf(b0.distance_to(genoa.to_global(kayik_yer)) / 2.4, 1.4, 3.2)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await yan.finished
	Audio.sfx("wood_creak", -8.0, 0.9)
	boat.create_tween().tween_property(boat, "rotation:z", 0.0, 0.8).from(0.06)
	Stage.oyuncu_don(player, genoa.to_global(lad_local + Vector3(0, 2.4, 0)), 0.5)
	player.sit_view(false)      # ayağa kalkar
	# Oturduğu yerden merdivene geçer
	var gec := create_tween()
	gec.tween_method(func(k: float):
		boat.global_position = _yatay(genoa.to_global(kayik_yer), boat.global_position.y)
		_merdiven_eli(0.0)
		player.global_position = boat.to_global(otur).lerp(genoa.to_global(lad_local + Vector3(-0.5, 0.2, 0)), k) + Vector3(0, sin(k * PI) * 0.15, 0), 0.0, 1.0, 0.05 if Stage.fast() else 0.8).set_trans(Tween.TRANS_SINE)
	await gec.finished
	var s := 0.0
	var roll_t := 3.0
	var warn_on := false
	var t := 0.0
	var wf_once := _variant() == "fall"
	hud.set_objective(tr("UI_OBJ33O_BOARD"), genoa.to_global(Vector3(0, SeaBattle.CARRACK_DECK + 1.0, 0)))
	while s < 1.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		roll_t -= dt
		# Kayık bordada, merdivenin dibinde bekler
		boat.global_position = _yatay(genoa.to_global(kayik_yer), boat.global_position.y)
		var climb := Input.is_action_pressed("move_forward")
		if roll_t < 1.0 and not warn_on:
			warn_on = true
			hud.set_qte(tr("UI_HINT33O_ROLL"))
			hud.bark("SPK_GENOESE", "D33O_G_ROLL", 1.5)
		if GameState.autotest:
			climb = not warn_on or wf_once
		elif t > 120.0:      # hiç tırmanmayan: Tolga kendisi, yalpaları kollayarak çıkar (bir anda küpeştede beliriyordu)
			climb = not warn_on
		var rolling := roll_t <= 0.0
		if rolling:
			genoa.rotation.z = sin(t * 6.0) * 0.06
			_ladder_side.rotation.x = 0.2
			if climb:
				# El kayar: aşağıdaki kayığa düşer (suya değil: kamera suyun içine girip ekran bozuluyordu)
				water_falls += 1
				wf_once = false
				hud.set_qte("")
				Audio.sfx("tekne", -7.0, 0.96)
				Audio.sfx("dalis", -4.5, 1.04)
				Fx.trauma(0.4)
				player.release_both()
				# Düşüş görünür: gövde merdivenden kopar, kayığın dibine iner (kararıp kayıkta beliriyordu)
				var dusus := player.global_position
				var dt_w := create_tween()
				dt_w.tween_method(func(k: float):
					var b := boat.to_global(otur + Vector3(0, 0.12, 0))      # kayığın tahtasında ayakta
					player.global_position = Vector3(lerpf(dusus.x, b.x, k), lerpf(dusus.y, b.y, k * k), lerpf(dusus.z, b.z, k)), 0.0, 1.0, 0.05 if GameState.autotest else clampf(sqrt(maxf(0.1, dusus.y - boat.global_position.y - 0.6) * 0.2) + 0.15, 0.3, 1.0))
				await dt_w.finished
				Audio.sfx("dus_govde", -5.5, 0.93)
				player.shake(0.4)
				genoa.rotation.z = 0.0
				_ladder_side.rotation.x = 0.0
				player.face(genoa.to_global(lad_local + Vector3(0, 2.5, 0)))
				hud.bark("SPK_TOLGA", "D33O_T_SLIP", 3.0)
				await get_tree().create_timer(1.2, false).timeout
				s = 0.0
				roll_t = 4.0
				warn_on = false
				continue
			if roll_t < -0.6:
				roll_t = 4.0
				warn_on = false
				hud.set_qte("")
				genoa.rotation.z = 0.0
				_ladder_side.rotation.x = 0.0
		elif climb:
			s = minf(s + dt / 4.0, 1.0)
		_merdiven_eli(s * 5.4)
		player.global_position = genoa.to_global(lad_local + Vector3(-0.5, 0.2 + s * 5.4, 0))
		player.face(genoa.to_global(lad_local + Vector3(2.0, 0.7 + s * 5.4, 0)))
		if t > 120.0 and GameState.autotest:
			s = 1.0
	hud.set_qte("")
	genoa.rotation.z = 0.0
	# Küpeşteyi aşar, güverteye iner (tepeden güvertenin ortasına atlıyordu)
	hud.set_objective("")
	var as0 := genoa.to_local(player.global_position)
	var asma := create_tween()
	asma.tween_method(func(k: float):
		var q := as0.lerp(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 0.1, lad_local.z), minf(k * 2.0, 1.0)) if k < 0.5 else \
			Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 0.1, lad_local.z).lerp(Vector3(-1.9, SeaBattle.CARRACK_DECK + 0.1, lad_local.z), (k - 0.5) * 2.0)
		player.global_position = genoa.to_global(q), 0.0, 1.0, 0.05 if Stage.fast() else 1.1)
	if not Stage.fast():
		asma.parallel().tween_callback(player.release_both).set_delay(0.6)
		asma.parallel().tween_callback(func(): Stage.oyuncu_don(player, genoese.global_position + Vector3(0, 1.5, 0), 0.5)).set_delay(0.45)
	await asma.finished
	player.release_both()
	player.stow_hands(false)
	Audio.sfx("inis", -14.0, 0.96)
	player.face(genoese.global_position + Vector3(0, 1.5, 0))
	player.pinned = false


func _yatay(q: Vector3, y: float) -> Vector3:
	return Vector3(q.x, y, q.z)


## İp merdivende eller: alttaki el bırakır, iki basamak üste uzanır (Player._ladder_hands_tick'in düzeni); tepede küpeşteyi tutar
func _merdiven_eli(h: float) -> void:
	var c := h / 0.42
	var n := floorf(c)
	var mv := smoothstep(0.15, 0.8, c - n)
	var k0 := n + roundf((Player.EYE - 0.55) / 0.42)
	var hi := lerpf(k0, k0 + 2.0, mv)
	var acik := sin(mv * PI) * 0.08
	var sol_up := int(n) % 2 == 0
	var y := func(k: float) -> float: return minf(0.3 + k * 0.42 + 0.025, SeaBattle.RAIL_TOP - 0.25)
	var x := func(yy: float) -> float: return lerpf(-0.03, 0.2, smoothstep(5.05, 5.45, yy))      # tepede ip küpeşteye yatar
	var ys: float = y.call(hi if sol_up else k0 + 1.0)
	var yr: float = y.call(k0 + 1.0 if sol_up else hi)
	player.hold_both(Vector3(x.call(ys) - (acik if sol_up else 0.0), ys, -0.17),
		Vector3(x.call(yr) - (0.0 if sol_up else acik), yr, 0.17), _ladder_side)


## Kenevir balyası: çuval bezine sarılı, köşeleri yumuşak, halatların sıktığı yerde boğumlu (düz bir kutuydu). Tabanı y 0
func _balya(n: Node3D, h: float, tohum: int) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 1.6
	var yari := Vector3(0.5, h * 0.5, 0.4)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 14
	var nokta := func(yon: Vector3) -> Vector3:
		# Üst elips (p 5): kutuya yakın ama köşesi yuvarlak; iki halat hizasında (x ±0,24) içeri çekilir
		var q := yon.abs()
		var r := pow(pow(q.x, 5.0) + pow(q.y, 5.0) + pow(q.z, 5.0), -0.2)
		var p := yon * r * yari
		var bog := 0.0
		for hx: float in [-0.24, 0.24]:
			bog = maxf(bog, exp(-pow((p.x - hx) / 0.055, 2.0)))
		p *= Vector3(1.0, 1.0 - 0.075 * bog, 1.0 - 0.075 * bog)
		p += yon * nz.get_noise_3dv(p * 2.2) * 0.045
		p.y = maxf(p.y, -yari.y)
		return p + Vector3(0, yari.y, 0)
	for f in 6:
		var u: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD][f]
		var a := Vector3(u.y, u.z, u.x)
		var b := u.cross(a)
		for i in N:
			for j in N:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var s := float(i + q.x) / N * 2.0 - 1.0
					var t := float(j + q.y) / N * 2.0 - 1.0
					var p: Vector3 = nokta.call((u + a * s + b * t).normalized())
					st.set_color(Color("b49c6c").darkened(clampf(0.12 - nz.get_noise_3dv(p * 5.0) * 0.4, 0.0, 0.4)))
					st.set_uv(Vector2(s, t) * 0.8 + Vector2(0.5, 0.5))
					st.set_smooth_group(0)
					st.add_vertex(p)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Balya"
	mi.mesh = st.commit()
	mi.material_override = Mutfak.bez_mat(false)
	n.add_child(mi)
	for hx: float in [-0.24, 0.24]:
		var pts: Array = []
		for k in 25:
			var w := TAU * k / 24.0
			var p: Vector3 = nokta.call(Vector3(0.0, sin(w) * yari.z, cos(w) * yari.y).normalized())
			pts.append(Vector3(hx, (p.y - yari.y) * 0.95 + yari.y, p.z * 0.95) )
		var ip := MeshInstance3D.new()
		ip.set_meta("rope", [0.016, Color("8a7040")])
		ip.set_meta("no_walk", true)
		ip.material_override = Stage.rope_material()
		n.add_child(ip)
		Stage.rope_to(ip, pts)


func _build_cargo() -> void:
	var items := [["fish", Vector3(-1.4, 0, -2.0), "barrel"], ["hemp_1", Vector3(1.2, 0, -3.0), "bale"], ["hemp_2", Vector3(1.4, 0, -1.4), "bale"],
		["hemp_3", Vector3(-1.2, 0, -4.2), "bale"], ["honey", Vector3(-1.6, 0, 3.2), "jars"], ["wine", Vector3(1.4, 0, 3.4), "barrel"]]
	for it: Array in items:
		var n := Node3D.new()
		genoa.add_child(n)
		n.position = (it[1] as Vector3) + Vector3(0, SeaBattle.CARRACK_DECK, 0)
		match String(it[2]):
			"barrel":
				if Mutfak.esya(n, "esya_fici", Vector3.ZERO, Vector3(0.76, 0.95, 0.76), n.position.x * 40.0) == null:
					Props.cyl(n, 0.4, 0.95, Vector3(0, 0.48, 0), Color("6a4a2c"), Vector3.ZERO, 10)
			"bale":
				_balya(n, 0.7, int(n.position.z * 10.0))
			"jars":
				for k in 3:
					if Mutfak.esya(n, "esya/el/esya_testi", Vector3(-0.42 + k * 0.42, 0, 0.1 * (k % 2)), Vector3(0.36, 0.52, 0.36), k * 65.0) == null:
						Props.cyl(n, 0.2, 0.5, Vector3(-0.4 + k * 0.4, 0.25, 0), Color("a8683a"), Vector3.ZERO, 8, 0.12)
		Props.interactable(n, it[0], Vector3(1.4, 1.2, 1.4), Vector3(0, 0.5, 0))
		_cargo[it[0]] = n
	# Saklı sandık: hafif balyanın altında
	_ok_sandigi(_cargo["hemp_2"])


## Balyanın altındaki kaçak: kapağı sökülmüş tahta sandık, içinde sıra sıra arbalet oku (kısa kalın sap, demir uç, deri kanat).
## Güverteye gömülü düz kutu ve beş gri çubuktu.
func _ok_sandigi(n: Node3D) -> void:
	var crate := Node3D.new()
	crate.name = "Crate"
	crate.visible = false
	n.add_child(crate)
	var c := Color("7a5a38")
	var ks: Array = [[Vector3(0.92, 0.03, 0.56), Vector3(0, 0.03, 0), c.darkened(0.2)]]
	for s: float in [-1.0, 1.0]:
		for k in 2:
			ks.append([Vector3(0.96, 0.155, 0.026), Vector3(0, 0.1 + k * 0.16, s * 0.29), c.lightened(0.05 * k)])
			ks.append([Vector3(0.026, 0.155, 0.555), Vector3(s * 0.467, 0.1 + k * 0.16, 0), c.darkened(0.06 * k)])
			ks.append([Vector3(0.05, 0.32, 0.03), Vector3(s * 0.4, 0.18, (k * 2 - 1) * 0.317), c.darkened(0.12)])
		ks.append([Vector3(0.94, 0.024, 0.28), Vector3(-0.02 * s, 0.17 + s * 0.13, 0.4 + 0.0 * s), c.lightened(0.08), Vector3(-68, 0, 0)])      # sökülmüş kapak sandığa dayalı
	Mutfak.kalaslar(crate, ks)
	var ok: Array = []
	var kan: Array = []
	for kat in 3:
		for k in 15:
			var x := -0.42 + k * 0.06 + (0.03 if kat % 2 == 1 else 0.0)
			var y := 0.235 + kat * 0.026
			var on := 1.0 if (k + kat) % 2 == 0 else -1.0      # baş-ayak dizilir
			ok.append([Vector3(x, y, -0.2 * on), Vector3(x, y, 0.15 * on), 0.0085, 0.0, Color("a5824f")])
			ok.append([Vector3(x, y, 0.145 * on), Vector3(x, y, 0.19 * on), 0.0125, 0.045, Color("55575c")])
			kan.append([Vector3(0.036, 0.0025, 0.085), Vector3(x, y, -0.145 * on), Color("8c6a48")])
	Mutfak.direkler(crate, ok, Color("a5824f"), 338)
	Mutfak.kalaslar(crate, kan)


func _hold() -> void:
	phase = "hold"
	player.frozen = false
	hud.soz_akisi([["SPK_GENOESE", "D33O_G_01"]], {"is": true})      # beyanını oyuncu ambara bakarken sayar
	if GameState.autotest:
		await hud.soz_bitsin()
	var left := HOLD_TIME
	var drum_t := 0.0
	var bot_t := 0.0
	var order := ["fish", "hemp_1", "wine", "hemp_2"]
	while not hidden_found and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		left -= dt
		drum_t -= dt
		if drum_t <= 0.0:
			drum_t = 1.0
			Audio.sfx("drum_boom", -18.0, 1.0)
		hud.set_objective(tr("UI_OBJ33O_SAY") % ceili(left))      # "ambarda beş" sırrı baştan söylüyordu
		if GameState.autotest and _variant() != "wide":
			bot_t += dt
			if bot_t > 1.0 and order.size() > 0:
				bot_t = 0.0
				var id: String = order.pop_front()
				player.global_position = (_cargo[id] as Node3D).global_position + Vector3(-1.0, 0.1, 0)
				_on_interact(id)
				if id == "hemp_2":
					_on_interact(id)
	player.frozen = true
	hud.set_objective("")
	await hud.soz_bitsin()
	if hidden_found:
		await hud.say("SPK_TOLGA", "D33O_T_FIFTH")
		await hud.say("SPK_GENOESE", "D33O_G_BRIBE")
	else:
		hud.bark("SPK_FIRUZ", "D33O_FZ_DRUM", 3.0)
		await hud.say("SPK_GENOESE", "D33O_G_HASTE")
	# Hediye: şarap şişesi uzatılır
	var bottle := Node3D.new()
	bottle.name = "Sise"
	Props.cyl(bottle, 0.07, 0.32, Vector3.ZERO, Color("3a5a2a"), Vector3.ZERO, 8)
	# G38: hasır örgülü cam şişe Cenevizlinin elinde (göğsünün önünde havada asılı duruyordu); kök boyunda, el oradan kavrar
	if EsyaModel.k38_el(bottle, "sarap_sisesi") != null:
		bottle.set_meta("esya_tur", "sise_boyun")
	genoese.rig.hold_item(bottle, false, false)
	# Sandığı bulamayan oyuncunun beşinci kalemden haberi yok: seçenekler dört kalem der
	var pick := await hud.choose(["UI_C33O_REFUSE", "UI_C33O_TAKE"] if hidden_found else ["UI_C33O_REFUSE4", "UI_C33O_TAKE4"], 0.0, 0)
	gift = ["refuse", "take"][clampi(pick, 0, 1)]
	GameState.flags["toll_hidden"] = hidden_found
	GameState.flags["toll_gift"] = gift
	if gift == "refuse":
		await hud.say("SPK_TOLGA", "D33O_T_REFUSE" if hidden_found else "D33O_T_REFUSE_FAST")
		await hud.say("SPK_GENOESE", "D33O_G_REFUSE")
		genoese.rig.release_item()
	else:
		await hud.say("SPK_TOLGA", "D33O_T_TAKE" if hidden_found else "D33O_T_TAKE_FAST")      # satır pazarlığı yalnız sandık bulunduysa
		# Şişe Cenevizlinin elinden Tolga'nın sol eline geçer (kameraya ışınlanıp havada duruyordu), sonra heybeye
		var boyun := Vector3(-0.23, -0.17, -0.55)
		if not Handover.instant() and Person.DEVIR:
			genoese._uzat(player.camera.global_transform * Vector3(-0.1, -0.2, -0.8), Person.DEVIR_UZAN)
			await get_tree().create_timer(Person.DEVIR_UZAN, false).timeout
		bottle.reparent(player.camera)
		genoese.rig.release_item()
		if genoese._devir_veren:
			genoese._el_karis_bas(Person.DEVIR_BIRAK)
			genoese._uzat_birak(Person.DEVIR_BIRAK, true)
		var sn := 0.05 if Handover.instant() else 0.4
		var bt := create_tween().set_parallel()
		bt.tween_property(bottle, "position", boyun, sn).set_trans(Tween.TRANS_SINE)
		bt.tween_property(bottle, "quaternion", Quaternion.from_euler(Vector3(0.12, 0, -0.14)), sn).set_trans(Tween.TRANS_SINE)
		player.sol_tut(boyun, Basis.from_euler(Vector3(0.12, 0, -0.14)).y)
		hud.bark("SPK_NIHAT", "D33O_N_TAKE" if hidden_found else "D33O_N_TAKE_FAST", 4.0)
		await get_tree().create_timer(1.4, false).timeout
		Audio.sfx("cloth", -12.0, 1.2)
		bottle.queue_free()
		player.free_hold = Vector3.INF
	# Mühür: kâğıda kırmızı damga
	var paper := Node3D.new()
	paper.position = Vector3(-0.05, -0.3, -0.55)
	player.camera.add_child(paper)
	player.free_hold = Vector3(-0.17, -0.34, -0.55)      # kâğıdı sol el tutar, sağ el damgalar
	player.hand_gesture("reach")
	Props.box(paper, Vector3(0.26, 0.2, 0.01), Vector3.ZERO, Color("e8dcc0"))
	var seal := Props.cyl(paper, 0.035, 0.01, Vector3(0.06, -0.04, 0.01), Color("b3262d"), Vector3(90, 0, 0), 10)
	seal.name = "Muhur"
	if EsyaModel.k38_el(paper, "not_yapragi", Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(0, 0.05, 0)), {"keep": ["Muhur"]}) != null:
		seal.position = Vector3(0.04, -0.045, 0.006)      # G38: yazılı kâğıt; mühür son satırın altında
	seal.scale = Vector3(0.1, 1, 0.1)
	seal.create_tween().tween_property(seal, "scale", Vector3.ONE, 0.2)
	Audio.sfx("stamp", -4.0, 1.0)
	Props.strip_outlines(paper)
	await get_tree().create_timer(1.2, false).timeout
	paper.queue_free()
	player.free_hold = Vector3.INF


# ================================================================ 3. uyarı atışı (26 Kasım)

var rizzo: Node3D
var _ring: MeshInstance3D
var _ship_moving := false


func _rizzo_bow() -> Vector3:
	return rizzo.global_position + Vector3(12.5, 0, 0)


func _ring_pos() -> Vector3:
	return Vector3(rizzo.global_position.x + 12.5 + 38.0, 0.05, rizzo.global_position.z)


func _warn_shot() -> void:
	phase = "warn"
	await hud.fade_to(1.0, 0.8)
	# Gemi silinmeden kıyıya alınır: karanlıkta güvertesiz kalıp denize düşüyor, "denizden çıkarıldı" sayılıyor,
	# üstünden damlayan su yeni sahnede kameranın önünde görünüyordu
	player.global_position = Bogaz.SMALL_GUN + Vector3(1.6, 0.05, -2.0)
	player.velocity = Vector3.ZERO
	if is_instance_valid(genoa):
		genoa.queue_free()
	if is_instance_valid(boat):
		boat.queue_free()
	if is_instance_valid(_ladder_side):
		_ladder_side.queue_free()
	await hud.card([[tr("UI_CH33O_RIZZO"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	# Venedik gemisi: yelkeninde haç yok, kıçında Aziz Markos sancağı (Ceneviz haçı ve sancağı taşıyordu)
	var al := Color("c89a34")
	rizzo = SeaBattle.carrack(self, Vector3(-130.0, 0.0, SHIP_Z), -PI * 0.5, 8, 3302, {"hac": SeaBattle.YELKEN_BEZ,
		"sancak": [Color("9a1f24"), [[0.0, 0.0, 1.0, 0.1, al], [0.0, 0.9, 1.0, 1.0, al], [0.0, 0.0, 0.07, 1.0, al], [0.34, 0.3, 0.6, 0.7, al], [0.28, 0.44, 0.7, 0.56, al]]]})
	SeaBattle.fill_sails(rizzo, 1.0)
	var rz := Person.new({"coat": Color("6a1a2a"), "pants": Color("2a2226"), "hat": "berretta", "mustache": true, "beard": true})
	rz.set_meta("spk", "SPK_RIZZO")
	rizzo.add_child(rz)
	rz.position = Vector3(0, 7.0, 9.4)
	rz.rotation.y = PI * 0.5
	if drill.get_parent() == null:
		hud.add_child(drill)
	_ring = Props.cyl(self, 5.0, 0.05, _ring_pos(), Color(1.0, 0.2, 0.15, 0.4), Vector3.ZERO, 24)
	_ring.material_override = Props.mat(Color(1.0, 0.2, 0.15, 0.35), 0.6, true, "", false)
	_ship_moving = true
	player.global_position = Bogaz.SMALL_GUN + Vector3(1.6, 0.05, -2.0)
	player.face(rizzo.global_position + Vector3(0, 6.0, 0))
	firuz.position = Bogaz.SMALL_GUN + Vector3(-2.0, 0, -1.5)
	_batarya_kur()
	if hidden_found and gift == "refuse":      # deftere yazılan kaçak ok sandığı indirildi, Firuz'un yanında durur
		var el := Node3D.new()
		add_child(el)
		el.position = Bogaz.SMALL_GUN + Vector3(-1.9, 0, -2.7)
		el.rotation.y = 0.35
		_ok_sandigi(el)
		(el.get_node("Crate") as Node3D).visible = true
	_setup_crew(level.small_gun, false)      # perde açılmadan: barut, tapa ve gülle yığını 3,5 sn sonra birden beliriyordu
	await hud.fade_to(0.0, 0.8)
	_sirayla([["SPK_FIRUZ", "D33O_FZ_SHIP", 3.0], ["SPK_RIZZO", "D33O_RZ_01", 3.5], ["SPK_FIRUZ", "D33O_FZ_WARN", 4.0],
		["SPK_TOLGA", "D33O_T_WARN", 4.0]], ["warn"], true)
	await get_tree().create_timer(3.5, false).timeout
	var left := WARN_TIME
	crew.objective_head = tr("UI_OBJ33O_WARN") % ceili(left)
	drill.start(0.3, 0.18)
	# Fitil yandıysa süre kesmez: atılmış gülle sayılır (havada asılı kalıyor, atış ıska yazılıyordu)
	while drill.active and (left > 0.0 or crew.state in ["fly", "done"]):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		left = maxf(left - get_process_delta_time(), 0.0)
		crew.set_head(tr("UI_OBJ33O_WARN") % ceili(left))      # altında adım ipucu ve işareti durur (her karede siliniyordu)
	hud.set_objective("")
	if drill.active:
		drill.stop()
		warn = "miss"
		# Süre doldu: Firuz topu kendi ateşler; gülle geminin çok gerisine düşer (yalnız bir ses çıkıyordu)
		firuz.reach_to(level.small_gun.global_position + Vector3(0, 0.6, -0.4), 0.6)
		var mz: Node3D = level.small_gun.get_node("Pivot/Muzzle")
		await Olay.gulle_at(self, mz.global_position, rizzo.global_position + Vector3(-34.0, 0.0, -16.0), 0.0, 0.45, -2.0)
		hud.bark("SPK_FIRUZ", "D33O_FZ_WARN_MISS", 3.0)
	else:
		var at: Vector3 = drill.last_impact
		if _variant() == "wide":
			at = rizzo.global_position + Vector3(0, 2.0, 0)
		if at != Vector3.INF and Vector2(at.x - rizzo.global_position.x, at.z - rizzo.global_position.z).length() < 12.0:
			warn = "hit"
		elif crew.counted:      # halkanın 9 m çevresi; ekrandaki yazı da aynı ölçüden
			warn = "ok"
		else:
			warn = "miss"
		if at != Vector3.INF:      # su sütununu top ekibi kaldırdı (aynı yerde ikincisi fışkırıyordu): burada köpük ve halkalar
			Vfx.water_entry(self, at, 0.0, 2.4 if warn == "ok" else 1.0)
		_topcu_tepki(warn == "ok")
		hud.bark("SPK_FIRUZ", {"ok": "D33O_FZ_WARN_OK", "hit": "D33O_FZ_WARN_HIT", "miss": "D33O_FZ_WARN_MISS"}[warn], 3.5)
	print("WARN %s" % warn) if GameState.autotest else null
	await get_tree().create_timer(2.0, false).timeout
	hud.bark("SPK_RIZZO", "D33O_RZ_02", 3.0)
	_ring.visible = false
	await get_tree().create_timer(1.5, false).timeout


## Kasım bataryası: Urban'ın ikinci topu ve adamları, küçük ve büyük topun yanında birer çift topçu (top başında yalnız Tolga
## vardı; "ikinci top" ortada olmayan bir yerden patlıyordu)
func _batarya_kur() -> void:
	var g: Node3D = level._gun(IKINCI_TOP, 0.45, 3.6, Color("8a6428"))
	var ks: Array = []
	for k in 16:
		ks.append([Vector3(0.31, 0.07, 5.6 + 0.2 * sin(k * 2.3)), IKINCI_TOP + Vector3(-2.45 + k * 0.324, 0.035, 0.5 + 0.1 * sin(k * 1.7)), Color("6e5236").darkened(0.05 * (k % 4)), Vector3(0, 0.4 * sin(k * 3.1), 0)])
	Mutfak.kalaslar(self, ks)
	var y := Node3D.new()
	g.get_node("Pivot").add_child(y)
	y.rotation.y = PI
	var ikili: Array = []
	for i in 6:
		var p := Person.new({"coat": [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][i % 3], "pants": Color("e8e0d0"), "hat": ["bork", "azap"][i % 2], "mustache": true, "beard": i % 3 == 1, "skin": Color("c89070")})
		p.set_meta("no_talk", true)
		add_child(p)
		p.position = [IKINCI_TOP + Vector3(-1.6, 0, -1.4), IKINCI_TOP + Vector3(1.6, 0, -1.8), Bogaz.SMALL_GUN + Vector3(-4.3, 0, -2.6), Bogaz.SMALL_GUN + Vector3(-5.2, 0, -1.7),
			Bogaz.BIG_GUN + Vector3(-6.4, 0, -2.6), Bogaz.BIG_GUN + Vector3(5.6, 0, -3.4)][i]
		p.look_target = rizzo
		if i < 2:
			ikili.append(p)
		else:
			_topcular.append(p)
	_yan = YanTop.tak(g, y, ikili, {"agiz": 3.6 * 0.98, "su_y": 0.0, "acik": false, "zemin": func(_x: float, _z: float) -> float: return Bogaz.QUAY_Y})


## Topçular atışa bakar: isabette sevinir, ıskada başını sallar
func _topcu_tepki(iyi: bool) -> void:
	for p in _topcular:
		if is_instance_valid(p) and randf() < 0.8:
			get_tree().create_timer(randf_range(0.0, 0.7), false).timeout.connect(func():
				if is_instance_valid(p):
					p.emote(["cheer", "wave", "point"][randi() % 3] if iyi else ["shrug", "facepalm", "point"][randi() % 3]))


## Urban'ın ikinci topu gemiye döner ve atar; gülle bordaya değince döner
func _ikinci_top() -> void:
	var g := _yan.get_parent() as Node3D
	var yer := func() -> Vector3: return rizzo.global_position + Vector3(SHIP_SPEED * 2.0, 2.2, -SeaBattle.RAIL_X)
	var v: Vector3 = yer.call() - g.global_position
	var a := g.rotation.y + wrapf(PI + atan2(v.x, v.z) - g.rotation.y, -PI, PI)
	var tw := g.create_tween()
	tw.tween_property(g, "rotation:y", a, 0.05 if Stage.fast() else 1.1).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await _yan.at_simdi(yer.call())


func _splash(at: Vector3, h: float) -> void:
	Audio.sfx_at("sutun", at, 2.5, 0.90)
	Vfx.water_entry(self, at, 0.0, clampf(h * 0.4, 1.0, 2.4))      # dibinde köpük, halka, damla (yayma P3)
	# fışkırıp dağılan su (düz, parlak bir silindirdi)
	preload("res://scripts/level/donanma.gd").su_sutunu(self, Vector3(at.x, 0.0, at.z), h * 1.35)


func _setup_crew(gun: Node3D, is_big: bool) -> void:
	if is_instance_valid(crew):
		crew.queue_free()
	crew = CannonCrew.new()
	add_child(crew)
	crew.player = player
	crew.hud = hud
	crew.pivot = gun.get_node("Pivot")
	crew.muzzle = gun.get_node("Pivot/Muzzle")
	crew.recoil_node = gun
	crew.aim_spot = gun.to_global(Vector3(0, 0, 3.2 if not is_big else 6.5))
	crew.aim_back = 3.0 if not is_big else 6.0
	crew.supplies = {"powder": gun.to_global(Vector3(-3.0, 0, 2.0)), "ball": gun.to_global(Vector3(2.6, 0, 1.4)),
		"wad": gun.to_global(Vector3(-2.4, 0, 3.6)), "rammer": gun.to_global(Vector3(2.8, 0, 3.4))}
	# Bütün malzeme (barut, tapa, gülle) topun yanında görünür yığın olarak durur; tayfa oradan alır (eskiden gülle
	# ve büyük topun barutu boş yerden alınıyordu)
	crew.spawn = ["powder", "wad", "ball"]
	# Gemi fitil (0.55 sn), uçuş (~2.1 sn) ve büyük topta geri çekilme (2 sn) boyunca ilerler: öne nişan
	if is_big:
		crew.target = func() -> Vector3: return rizzo.global_position + Vector3(SHIP_SPEED * 4.8, 0.0, 0)
		crew.hit_radius = 9.0
		# İsabet: gülle geminin merkezine 12 m'den yakın, bordaya ya da suya değdiği yerde ölçülür
		crew.real_target = func() -> Vector3: return rizzo.global_position
		crew.ok_dist = 12.0
		crew.hull = _borda
	else:
		crew.target = func() -> Vector3: return _ring_pos() + Vector3(SHIP_SPEED * 2.65, 0, 0)
		crew.hit_radius = 5.0
		# Gülle düştükten 0,6 sn sonraki halka: su burnun önünde bu sırada yükselir
		crew.real_target = func() -> Vector3: return _ring_pos() + Vector3(SHIP_SPEED * 0.6, 0, 0)
		crew.ok_dist = 9.0
		crew.hit_water = true
	crew.tolerance = 30.0
	crew.ground_y = 0.0
	crew.load_radius = 2.6 if not is_big else 3.4
	crew.design_elev = 6.0
	crew.pitch_min = -6.0
	crew.pitch_max = 16.0
	crew.yaw_limit = 40.0
	crew.aim_mark = false            # hedef yürüyen geminin önü: işaret değil düşüş halkası gösterir
	if is_big:
		crew.before_fire = func():
			# Arkadan çekil: 2 sn içinde topun arkasındaki kırmızı alandan çık
			hud.set_qte(tr("UI_HINT33O_RECOIL"))
			hud.bark("SPK_URBAN", "D33O_U_BACK", 2.0, true)      # tehlike sözü: beklemez
			player.frozen = false
			if GameState.autotest:
				player.global_position = Bogaz.BIG_GUN + Vector3(4.0, 0.1, -2.0)
			await get_tree().create_timer(2.0, false).timeout
			hud.set_qte("")
		# Ceza patlama anında: top o an arkasında duranı teper (3 sn sonra, gülle gemiye varınca can gidiyordu)
		crew.on_blast = func():
			var p := player.global_position - Bogaz.BIG_GUN
			if absf(p.x) < 2.2 and p.z < 0.5 and p.z > -7.0:
				player.hurt(30.0, Bogaz.BIG_GUN + Vector3(0, 1, 2))
				player.stagger(1.5)
				var son := [0.0]
				player.create_tween().tween_method(func(k: float):
					player.move_and_collide(Vector3(0, 0, -1.6 * (k - float(son[0]))))
					son[0] = k, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	crew.setup()
	drill.bind(crew)


## Güllenin Rizzo'nun gövdesine girdiği nokta (su kesiminden küpeşteye), değmediyse INF
func _borda(a: Vector3, b: Vector3) -> Vector3:
	var x := SeaBattle.RAIL_X + 0.1
	var g := AABB(Vector3(-x, -1.0, -11.2), Vector3(x * 2.0, SeaBattle.RAIL_TOP + 1.0, 22.4))
	var n: Variant = g.intersects_segment(rizzo.to_local(a), rizzo.to_local(b))
	return rizzo.to_global(n) if n != null else Vector3.INF


# ================================================================ 4. büyük top

func _big_gun() -> void:
	phase = "big"
	urban = Person.new({"coat": Color("4a3a2a"), "pants": Color("3a2a22"), "hat": "kalpak", "beard": true, "mustache": true, "hair": Color("6a5040"), "face": "urban"})
	urban.set_meta("spk", "SPK_URBAN")
	add_child(urban)
	urban.position = Bogaz.BIG_GUN + Vector3(-5.3, 0, -1.0)      # toprak setin yanında, rıhtımda (setin üstünde havada sayılıyordu)
	urban.look_target = player
	# On dört adım ötedeki büyük topa kendisi koşar (karartmasız ışınlanıyordu); malzeme işareti onu oraya götürür
	if GameState.autotest:
		player.global_position = Bogaz.BIG_GUN + Vector3(2.0, 0.05, -3.0)
		player.face(urban.global_position + Vector3(0, 1.5, 0))
	player.frozen = false
	hud.set_objective(tr("UI_OBJ33O_BIG"), Bogaz.BIG_GUN + Vector3(0, 1.8, -2.0))
	_setup_crew(level.big_gun, true)      # sahne buraya geçerken: malzeme yığınları 2,5 sn sonra birden beliriyordu
	_sirayla([["SPK_FIRUZ", "D33O_FZ_BIG", 3.0], ["SPK_URBAN", "D33O_U_01", 4.5], ["SPK_TOLGA", "D33O_T_URBAN", 3.5]], ["big"], true)
	await get_tree().create_timer(2.5, false).timeout
	crew.objective_head = tr("UI_OBJ33O_BIG")
	drill.start(0.3, 0.16)
	var t := 0.0
	# Gemi topun dönebildiği açının dışına çıkmadan (x ~ büyük topun 120 m ötesi) atış yapılmış olmalı; sonra Urban
	# öbür topla ateşler (gemi o sırada hâlâ menzilde)
	while drill.active and ((t < 80.0 and rizzo.global_position.x < Bogaz.BIG_GUN.x + 120.0) or crew.state in ["fly", "done"]):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	if drill.active:
		drill.stop()
	var at: Vector3 = drill.last_impact
	big = crew.counted
	if _variant() == "wide":
		big = false
	print("BIG %s" % ("hit" if big else "miss")) if GameState.autotest else null
	if big:
		hud.bark("SPK_URBAN", "D33O_U_HIT", 3.0)
	else:
		if at != Vector3.INF and at.x < rizzo.global_position.x:      # "Kıçının arkasına!": yalnız gülle geminin gerisine düştüyse
			hud.bark("SPK_URBAN", "D33O_U_MISS", 3.0)
		_topcu_tepki(false)
		await get_tree().create_timer(1.0, false).timeout
		player.frozen = false
		await _ikinci_top()
		hud.bark("SPK_URBAN", "D33O_U_SECOND", 3.0)
	_topcu_tepki(true)
	_sink()
	# Tespit: yatan direk ve arkada kule
	player.frozen = false
	var target := Node3D.new()
	rizzo.add_child(target)
	target.position = Vector3(0, SeaBattle.CARRACK_DECK + 18.0, -1.0)
	hud.set_objective(tr("UI_OBJ33O_PHOTO"), target.global_position)
	hud.bark("SPK_TOLGA", "D33O_T_SINK", 4.0)
	cam = TespitCam.new(player, hud, target, "siege33o")
	hud.add_child(cam)
	cam.max_dist = 260.0
	cam.cone_deg = 10.0
	cam.taken.connect(func(path: String): _photo = path)
	if not GameState.autotest:
		cam.sure = 20.0      # gemi batıyor: kalan süre hedefin yanında sayılır
	cam.start()
	t = 0.0
	while not cam.done and not cam.doldu and (t < 3.0 or not GameState.autotest):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest:
			player.face(target.global_position)
	cam.stop()
	hud.set_objective("")
	player.frozen = true
	if not _photo.is_empty():
		hud.bark("SPK_NIHAT", "D33O_N_PHOTO", 2.0)


## Batış: gövdede delik (kalaslar dışarı açılır), su fışkırır; gemi 6 sn'de 25° yatar, burnu batar (kıyıdan yandan
## görünür: yalnız yatınca direk dik duruyor gibiydi, karede "yatan direk" yoktu), direk iner, tayfa suya atlar,
## enkaz akıntıyla sürüklenir
func _sink() -> void:
	_ship_moving = false
	Fx.trauma(0.6)
	Audio.sfx("tahta_kir", -3.0, 0.93)
	var hole := rizzo.to_global(Vector3(-SeaBattle.RAIL_X, 2.0, 0.0))
	for k in 8:
		var pl := Node3D.new()      # kırık borda kalası
		add_child(pl)
		pl.position = hole
		pl.rotation.y = randf_range(-0.6, 0.6)
		Mutfak.kalaslar(pl, [[Vector3(0.2, 0.06, randf_range(0.7, 1.3)), Vector3.ZERO, Color("5a4230").lightened(randf() * 0.12), Vector3(randf_range(-6, 6), 0, randf_range(-12, 12))]])
		var tw := pl.create_tween()
		tw.tween_property(pl, "position", hole + Vector3(randf_range(-3, -1), randf_range(0.5, 2.5), randf_range(-2, 2)), 0.6)
		tw.tween_property(pl, "position:y", 0.1, 0.8).set_ease(Tween.EASE_IN)
	_splash(hole, 4.0)
	var st := rizzo.create_tween()
	st.tween_property(rizzo, "rotation:z", deg_to_rad(25.0), 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	st.parallel().tween_property(rizzo, "rotation:x", deg_to_rad(-17.0), 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	st.parallel().tween_property(rizzo, "position:y", -3.5, 9.0)
	for c: Person in rizzo.get_meta("crew", []):
		if is_instance_valid(c):
			var ct := c.create_tween()
			ct.tween_interval(randf_range(1.0, 4.0))
			ct.tween_callback(func():
				if is_instance_valid(c):
					var w := c.global_transform
					c.reparent(self)
					c.global_transform = w
					var jt := c.create_tween()
					jt.tween_property(c, "global_position", c.global_position + Vector3(randf_range(-2, 2), -c.global_position.y - 0.4, randf_range(-6, -3)), 0.9)
					jt.tween_callback(func():
						Audio.sfx("dalis", -3.0, 1.07)
						if is_instance_valid(c):
							Vfx.water_entry(self, c.global_position, 0.0, 1.0))      # suya atlayan tayfa (yayma P3)
					c.set_activity("swim"))


# ================================================================ 5. kıyı

const KIYI_X := 23.4          # sandalın yanaştığı yer: iki topun arasındaki açıklık (büyük topun küfe ve güllelerinin içine iniyorlardı)


func _sandal(yer: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = yer
	var ks := [{"z": -2.6, "w": 0.1, "top": 0.8, "bottom": 0.3}, {"z": 0.0, "w": 0.9, "top": 0.6, "bottom": -0.1}, {"z": 2.6, "w": 0.1, "top": 0.9, "bottom": 0.4}]
	n.add_child(LowPoly.hull(ks, Color("4a3422"), Color("6a4a2c"), 0.55))
	Mutfak.kalaslar(n, Kit.kayik_tahta(ks, 0.35, [[-1.58, 0.6], [-0.58, 0.6], [0.42, 0.6], [1.42, 0.6]]))
	return n


## Tutsaklar ve askerler topların ardından rıhtım boyunca batıya, hisar kapısına doğru yürür; sonsöz bitene dek yoldadırlar
## (tepeye düz çizgide giderken kapısız surun içinden geçiyorlardı)
func _gotur(n: Node3D, serit: float, gec: float) -> void:
	await get_tree().create_timer(gec, false).timeout
	if not is_instance_valid(n):
		return
	if n is Person:
		(n as Person).set_activity("")
	for q: Vector3 in [Vector3(20.4 + serit, 0, -9.6 - serit), Vector3(-46.0, 0, -11.6 - serit)]:
		await Stage.walk_on_ground(n, q, Bogaz.ground_y, 1.25)
		if not is_instance_valid(n) or not n.is_inside_tree():
			return


func _coast() -> void:
	phase = "coast"
	await hud.fade_to(1.0, 0.8)
	if is_instance_valid(rizzo):
		rizzo.visible = false
	# Sandal iki topun arasında rıhtıma yanaşır. Gemide Rizzo ve sekiz tayfa vardı: beşi ilk sandalla çıkmış, askerlerin
	# başında oturuyor; Rizzo ve son üç kişi ikincide (yalnız dört kişi çıkıyordu, kaptan ortada yoktu)
	var sandal := _sandal(Vector3(KIYI_X, -0.1, 30.0))
	_sandal(Vector3(KIYI_X + 6.6, -0.1, 1.2)).rotation.y = PI * 0.5
	var renk := [Color("8a8e96"), Color("2f4a6a"), Color("6a2a24"), Color("5a6a7a")]
	var crewmen: Array[Person] = []
	for k in 4:
		var c := Person.new({"coat": Color("6a1a2a"), "pants": Color("2a2226"), "hat": "berretta", "mustache": true, "beard": true} if k == 0 else
			{"coat": renk[k], "pants": Color("2a2226"), "hat": "", "mustache": true})
		if k == 0:
			c.set_meta("spk", "SPK_RIZZO")
		else:
			c.set_meta("gderi_tip", "venedik_denizci")      # G25b: kadro modeli tipi
		c.set_meta("no_talk", true)
		sandal.add_child(c)
		c.position = Vector3(0, 0.35, -1.5 + k * 1.0)
		c.set_activity("sit")
		crewmen.append(c)
	var oncekiler: Array[Person] = []
	for k in 5:
		var c := Person.new({"coat": renk[(k * 3 + 1) % 4], "pants": Color("2a2226"), "hat": "berretta" if k == 3 else "", "mustache": k % 2 == 0, "beard": k == 1})
		c.set_meta("gderi_tip", "venedik_denizci")
		c.set_meta("no_talk", true)
		add_child(c)
		c.position = Vector3(20.9 + k * 0.92, Bogaz.QUAY_Y, -6.7 - 0.3 * (k % 2))
		c.rotation.y = -0.25 + 0.13 * k
		c.set_activity("sit_ground")
		oncekiler.append(c)
	# İkisi kürekte (sandal kendiliğinden geliyordu)
	var kurekci: Array[Person] = []
	for k: int in [1, 2]:
		var c := crewmen[k]
		c.set_activity("row")
		var pair: Array = []
		for sx: float in [-1.0, 1.0]:
			pair.append([OarGrip.make_oar(sandal, Vector3(sx * 0.8, 0.72, c.position.z + 0.5), sx, 0.6, 1.5, 0.03, Vector2(0.42, 0.15), 0.12), "auto"])
		OarGrip.attach(c, pair)
		kurekci.append(c)
	# Teslim alacak askerler baştan rıhtımda bekler (tayfanın yanında birden beliriyorlardı)
	var askerler: Array[Soldier] = []
	for i in 4:
		var s := Soldier.new(Color("b3262d") if i % 2 == 0 else Color("6a4a3a"), "stand", ["bork", "azap", "bork", "turban"][i])
		add_child(s)
		s.position = [Vector3(21.0, Bogaz.QUAY_Y, -4.2), Vector3(24.2, Bogaz.QUAY_Y, -4.4), Vector3(20.0, Bogaz.QUAY_Y, -7.6), Vector3(24.7, Bogaz.QUAY_Y, -8.2)][i]
		s.equip("spear")
		askerler.append(s)
	player.global_position = Vector3(26.3, Bogaz.QUAY_Y + 0.05, -3.8)
	player.face(sandal.global_position + Vector3(0, 1.0, 0))
	firuz.position = Vector3(19.9, Bogaz.QUAY_Y, -2.4)
	await hud.fade_to(0.0, 0.8)
	player.frozen = false      # kıyıda gezip bakabilir
	var tw := sandal.create_tween()
	var hizli := GameState.autotest
	tw.tween_method(func(k: float):
		sandal.position = Vector3(KIYI_X, -0.1, lerpf(30.0, 3.4, k))
		for c in kurekci:
			if is_instance_valid(c) and c.rig:
				c.rig.row_phase = fposmod(k * 4.0, 1.0), 0.0, 1.0, 5.0 if not hizli else 0.8).set_trans(Tween.TRANS_SINE)
	# Bordasını rıhtıma verir
	tw.tween_property(sandal, "position:z", 1.25, 1.4 if not hizli else 0.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(sandal, "rotation:y", PI * 0.5, 1.4 if not hizli else 0.2).set_trans(Tween.TRANS_SINE)
	hud.bark("SPK_FIRUZ", "D33O_FZ_BOAT", 3.5)
	await tw.finished
	for c in kurekci:
		c.rig.row_phase = Rig.ROW_REST
	hud.bark("SPK_TOLGA", "D33O_T_BOAT", 4.0)
	# Tayfa iner, askerlerle yan yana yokuştan çıkar (arkaları dönük, uzaklaşır)
	for i in crewmen.size():
		var c := crewmen[i]
		var w := c.global_transform
		c.reparent(self)
		c.global_transform = w
		c.set_activity("")
		var s := askerler[i]
		# Sandaldan rıhtıma birer birer atlar (rıhtımda beliriyorlardı)
		var at0 := c.global_position
		var at1 := Vector3(at0.x, Bogaz.QUAY_Y, -1.5)
		c.rotation.y = PI
		var ht := c.create_tween()
		if not hizli:
			ht.tween_interval(0.05 + i * 0.55)
		ht.tween_method(func(k: float): c.global_position = at0.lerp(at1, k) + Vector3(0, sin(k * PI) * 0.45, 0), 0.0, 1.0, 0.75 if not hizli else 0.05)
		ht.tween_callback(func(): Audio.sfx_at("inis", c, -11.5, 1.04))
		_gotur(c, 0.3 * (i % 2), (3.4 + i * 0.9) if not hizli else 0.4)
		_gotur(s, 1.3 + 0.2 * (i % 2), (3.6 + i * 2.2) if not hizli else 0.4)
	for i in oncekiler.size():      # yerdekiler kalkar, ardlarına katılır
		_gotur(oncekiler[i], 0.3 * (i % 2), (6.4 + i * 0.9) if not hizli else 0.4)
	await get_tree().create_timer(4.6 if not hizli else 1.0, false).timeout
	Stage.approach(urban, player.global_position, 1.9, 1.7)      # yürüyerek yanına gelir (ışınlanıyordu)
	urban.look_target = player
	await hud.say("SPK_NIHAT", "D33O_N_END")
	await hud.say("SPK_TOLGA", "D33O_T_END")
	_outcome = "33O.1" if warn == "ok" and big else "33O.2"
	if urban.global_position.distance_to(player.global_position) > 3.2:
		await Stage.approach(urban, player.global_position, 1.9, 2.4)
	if urban.global_position.distance_to(player.global_position) > 6.0:      # engele takıldıysa
		urban.global_position = Person.clear_spot(get_tree(), player.global_position + Vector3(-1.6, -0.05, -1.0), urban)
	player.face(urban.global_position + Vector3(0, 1.5, 0))
	GameState.flags["toll_big"] = big     # büyük gülle gemiyi buldu mu (34O'da Urban "ikinci top" der mi)
	# Büyük gülle bulduysa "ikinci top yetişti" denmez (uyarı atışı kaçsa da gemiyi Tolga'nın güllesi buldu)
	await hud.say("SPK_URBAN", "D33O_U_END_OK" if big else "D33O_U_END_BAD")
	# 33O.2'nin notu hangi atışın kaçtığını söyler ("ikisi de olmadı" diyordu, biri isabet etse de)
	var note := "SIEGE_NOTE_33O_%s" % _outcome.split(".")[1]
	if _outcome == "33O.1" and gift == "take":      # şişeyi alanın beyanı usulüne uygun değil
		note += "S"
	if _outcome == "33O.2":
		note += "W" if warn != "ok" and big else ("B" if warn == "ok" else "")
	Siege.record(33, _photo, note)


func _process(delta: float) -> void:
	# Denize düşen (rıhtımın önünden, toptan geri kayarken): ustalar ip atar, rıhtıma çekilir. Su çarpışmasızdır;
	# kural olmasa suyun içinden haritanın altına düşülürdü.
	if phase in ["scaffold", "crane_bitti", "toll", "warn", "big", "coast", "hold"] and not _fishing and is_instance_valid(player) and not player.pinned \
			and player.global_position.y < Bogaz.QUAY_Y - 1.4 and player.global_position.z > -1.0:
		_fish_out()
	if _ship_moving and is_instance_valid(rizzo):
		rizzo.global_position.x += SHIP_SPEED * delta
		if is_instance_valid(_ring):
			_ring.global_position = _ring_pos()
	if phase == "toll" and is_instance_valid(genoa):
		genoa.global_position.x += 0.3 * delta


var _fishing := false


func _fish_out() -> void:
	_fishing = true
	water_falls += 1
	var was_frozen := player.frozen
	player.frozen = true
	player.pinned = true
	Audio.sfx("dalis", 5.5, 0.96)
	# Oyuncunun kendi düşüşü: kameranın içine köpük küresi değil, çevresinde su hizasında halka ve 1,2 m ötede damla (yayma P3)
	var wp := Vector3(player.global_position.x, 0.0, player.global_position.z)
	Vfx.water_ring(self, wp, 0.0, 0.5, 2.4, 1.2, 0.55)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Vfx.water_drops(self, wp + Vector3(cos(a), 0, sin(a)) * 1.2, 0.0, 5)
	await _sudan_cik()
	player.velocity = Vector3.ZERO
	player.pinned = false
	var gy := player.global_position.y - 0.05
	Vfx.water_exit(player, func(_x: float, _z: float) -> float: return gy, 6.0, player.camera)      # sırılsıklam çıkar
	if phase == "scaffold":
		hud.bark("SPK_MASON", "D33O_M_WATER", 3.0)
	else:      # kasımda (uyarı atışı, büyük top, kıyı, ambar) Tolga da konuşur: "Haliç'ten de soğuk"
		_sirayla([["SPK_MASON", "D33O_M_WATER", 3.0], ["SPK_TOLGA", "D33O_T_WATER", 3.0]], ["toll", "warn", "big", "coast", "hold"])
	player.frozen = was_frozen
	_fishing = false


## Sudan çıkış: su yüzüne çıkar, yüzünü rıhtıma (ya da geminin bordasına) döner, kenara tutunup kendini yukarı çeker
## (ekran kararıyor, 5 m içeride kuru yerde beliriyordu)
func _sudan_cik() -> void:
	var p := player.global_position
	var gemide := phase == "hold" and is_instance_valid(genoa)
	var yol: Array[Vector3] = []
	if gemide:
		var lp := genoa.to_local(p)
		var sx := 1.0 if lp.x >= 0.0 else -1.0
		var z := clampf(lp.z, -4.0, 4.0)
		for q: Vector3 in [Vector3(sx * (SeaBattle.RAIL_X + 0.9), -Player.EYE + 0.2, z), Vector3(sx * (SeaBattle.RAIL_X + 0.5), SeaBattle.RAIL_TOP + 0.1, z),
				Vector3(sx * (SeaBattle.RAIL_X - 0.4), SeaBattle.RAIL_TOP + 0.1, z), Vector3(sx * (SeaBattle.RAIL_X - 1.5), SeaBattle.CARRACK_DECK + 0.1, z)]:
			yol.append(genoa.to_global(q))
	else:
		var x := clampf(p.x, -Bogaz.QUAY_HALF + 5.0, Bogaz.QUAY_HALF - 5.0)
		var son := Person.clear_spot(get_tree(), Vector3(x, Bogaz.QUAY_Y + 0.05, -1.7), null, 0.5)
		yol = [Vector3(son.x, -Player.EYE + 0.2, 0.25), Vector3(son.x, Bogaz.QUAY_Y + 0.12, 0.05), Vector3(son.x, Bogaz.QUAY_Y + 0.12, -0.9), Vector3(son.x, Bogaz.QUAY_Y + 0.05, son.z)]
	player.su_y = 0.0
	player.floating = true
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(p.x, -Player.EYE + 0.15, p.z), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(player, "global_position", yol[0], clampf(Vector2(p.x - yol[0].x, p.z - yol[0].z).length() / 1.6, 0.5, 2.6)).set_trans(Tween.TRANS_SINE)
	# Yüzerken bakış kenara döner
	var don := create_tween()
	don.tween_method(func(_k: float):
		var v := (yol[2] if not gemide else yol[1]) + Vector3(0, 0.3, 0) - player.camera.global_position
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-v.x, -v.z), 0.09)
		player.camera.rotation.x = lerpf(player.camera.rotation.x, clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.5, 0.7), 0.09), 0.0, 1.0, 1.4)
	await tw.finished
	# Kenara tutunur, çekilir
	player.floating = false
	var kenar := Node3D.new()
	add_child(kenar)
	kenar.global_position = Vector3(yol[1].x, (Bogaz.QUAY_Y if not gemide else yol[1].y) + 0.03, -0.55) if not gemide else yol[1]
	if not gemide:
		player.hold_both(Vector3(-0.24, 0, 0), Vector3(0.24, 0, 0), kenar)
	Audio.sfx("dok", -3.0, 1.07)
	Audio.sfx("bez", 0.5, 0.93)
	var cek := create_tween()
	cek.tween_property(player, "global_position", yol[1], 0.8 if not gemide else 1.8).set_trans(Tween.TRANS_SINE)
	cek.tween_property(player, "global_position", yol[2], 0.4).set_trans(Tween.TRANS_SINE)
	cek.tween_callback(player.release_both)
	cek.tween_property(player, "global_position", yol[3], 0.35).set_trans(Tween.TRANS_SINE)
	await cek.finished
	kenar.queue_free()
	Audio.sfx("inis", -14.0, 0.96)


func _on_focus(id: String) -> void:
	var k := ""
	if phase == "hold" and _cargo.has(id):
		k = "UI_PROMPT33O_LIFT" if id == "hemp_2" and _inspected.has(id) else "UI_PROMPT33O_CARGO"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	if phase == "hold" and _cargo.has(id):
		if not _inspected.has(id):
			_inspected[id] = true
			Audio.sfx("cloth", -10.0, 1.0)
			var n: Node3D = _cargo[id]
			var tw := n.create_tween()
			# Kenevir dolu balya ağırdır, zor kımıldar; altı boş olan elle dürtülünce oynar, kalkar
			var hafif := id == "hemp_2"
			tw.tween_property(n, "rotation:y", 0.42 if hafif else 0.06, 0.25 if hafif else 0.45)
			if hafif:
				var y1 := n.position.y
				tw.parallel().tween_property(n, "position:y", y1 + 0.14, 0.2)
				tw.tween_property(n, "position:y", y1, 0.16).set_ease(Tween.EASE_IN)
				Audio.sfx("wood_creak", -8.0, 1.3)
			tw.tween_property(n, "rotation:y", 0.0, 0.3)
		elif id == "hemp_2" and not hidden_found:
			# Hafif balya: kaldırılır, altında sandık
			var n2: Node3D = _cargo[id]
			for c in n2.get_children():
				if c.name != "Crate" and c is MeshInstance3D:
					var t2 := (c as Node3D).create_tween()
					var y0 := (c as Node3D).position      # kaldırılır, yana bırakılır (havada asılı kalıyordu)
					t2.tween_property(c, "position", y0 + Vector3(-0.1, 0.75, 0.6), 0.4).set_ease(Tween.EASE_OUT)
					t2.tween_property(c, "position", y0 + Vector3(-0.15, 0.0, 1.12), 0.35).set_ease(Tween.EASE_IN)
			n2.get_node("Crate").visible = true
			hidden_found = true
			Audio.sfx("sandik", 1.0, 1.10)
		_on_focus(id)      # istem hemen yenilenir ("yükü gözle" yazısı "balyayı kaldır"a ancak bakış kayınca dönüyordu)


func _input(event: InputEvent) -> void:
	# "İndir" yalnız istem ekrandayken: yükselirken basılan tuş saklanıp taş varır varmaz indiriyordu
	if phase == "crane" and _inebilir and event.is_action_pressed("interact"):
		_lower_req = true


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(33, _outcome)
	await Siege.show_page(hud, 33)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(33)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW33O_TITLE")
	c.nodes = [
		{"id": "scaffold", "key": "FLOW33O_ISKELE", "pos": Vector2(0.5, 0.1)},
		{"id": "crane", "key": "FLOW33O_CRANE", "pos": Vector2(0.5, 0.22)},
		{"id": "toll", "key": "FLOW33O_TOLL", "pos": Vector2(0.5, 0.34)},
		{"id": "warn", "key": "FLOW33O_WARN", "pos": Vector2(0.5, 0.46)},
		{"id": "big", "key": "FLOW33O_BIG", "pos": Vector2(0.5, 0.58)},
		{"id": "33O.1", "key": "FLOW_33O_1", "pos": Vector2(0.3, 0.72), "outcome": true},
		{"id": "33O.2", "key": "FLOW_33O_2", "pos": Vector2(0.7, 0.72), "outcome": true},
	]
	c.edges = [["scaffold", "crane"], ["crane", "toll"], ["toll", "warn"], ["warn", "big"], ["big", "33O.1"], ["big", "33O.2"]]
	for k in ["scaffold", "crane", "toll", "warn", "big"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("33o"),
		tr("UI_CH33O_STATS") % [stones_set, STONES, scaffold_falls, tr("UI_CH33O_WARN_" + warn.to_upper()), tr("UI_CH33O_BIG_HIT" if big else "UI_CH33O_BIG_MISS"),
			Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "33O.1", "wide": "33O.2", "fall": "33O.1"}.get(v, "33O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("33", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null
	match v:
		"":
			ok = ok and stones_set == STONES and crane_hits == 0 and hidden_found and gift == "refuse" and warn == "ok" and big and cam.done
		"wide":
			ok = ok and warn == "hit" and not big
		"fall":
			ok = ok and scaffold_falls >= 1 and water_falls >= 1 and crane_hits >= 1
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s taş=%d çarpma=%d düşüş=%d su=%d sandık=%s uyarı=%s büyük=%s foto=%s)" % [expected, _outcome,
			not page.is_empty(), stones_set, crane_hits, scaffold_falls, water_falls, hidden_found, warn, big, cam != null and cam.done])
	print("AUTOTEST %s chapter=33o variant=%s outcome=%s stones=%d hits=%d falls=%d water=%d hidden=%s gift=%s warn=%s big=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, stones_set, crane_hits, scaffold_falls, water_falls, hidden_found, gift, warn, big])
	get_tree().quit(0 if ok else 1)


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
	hud.visible = false
	player.show_remote(false)
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(26.0, 6.0, 22.0)
	cv.look_at(Vector3(-2.0, 10.0, -28.0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	_new_stone()
	_stone.global_position = Bogaz.ARM_TIP + Vector3(0.6, -6.0, 0)
	_rope = Bogaz.make_rope(self)
	Bogaz.rope(_rope, Bogaz.ARM_TIP, _stone.global_position + Vector3(0, 0.45, 0))
	await get_tree().create_timer(0.8, false).timeout
	await _shot_png("c33o_cover.png")
	cv.global_position = Vector3(-6.0, Bogaz.DECK2_Y + 1.7, -17.0)
	cv.look_at(Vector3(-8.0, Bogaz.WALK_Y, -22.6), Vector3.UP)
	await get_tree().create_timer(0.4, false).timeout
	await _shot_png("c33o_01_scaffold.png")
	rizzo = SeaBattle.carrack(self, Vector3(-20.0, 0.0, SHIP_Z), -PI * 0.5, 8, 3302)
	SeaBattle.fill_sails(rizzo, 1.0)
	cv.global_position = Bogaz.BIG_GUN + Vector3(-1.0, 3.0, -6.0)
	cv.look_at(rizzo.global_position + Vector3(0, 6.0, 0), Vector3.UP)
	await get_tree().create_timer(0.4, false).timeout
	await _shot_png("c33o_02_battery.png")
	get_tree().quit()
