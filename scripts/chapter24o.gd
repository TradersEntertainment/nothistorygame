extends Node3D
## Bölüm 24 (Osmanlı tarafı) — Alametler (Tolga · 22 ve 24 Mayıs 1453, ordugâh).
##
## 22 Mayıs gecesi ay tutulur (kanlı ay). Şehirde bu, "ay küçülünce şehir düşer" kehaneti diye okunur; ordugâhta
## da askerler tedirgindir. Tolga Aşçıbaşı Kadri'nin çorbasını ateş başlarına taşırken üç ateşteki askerlerle konuşur
## (ay bitmeden). Tespit: kanlı ay. 24 Mayıs: fırtına ve dolu ordugâhı döver; Tolga mutfak çadırlarının iplerini
## tutar (E basılı), rüzgâr sertleştikçe ip kayar.
##   24O.1 Üç ateş de sakinleşti · 24O.2 Ay geri geldi; kalan ateşleri derviş sakinleştirdi
## 10Z'de ziyafet menüsü kurulduysa (ch10z_menu) kazandaki çorba Tolga'nın seçtiğidir; 4b.3'te tutulmayı bir ay erken
## gören Tolga (eclipse_seen) onu ikinci kez görür.
##   --autotest[=late|thermos|tea|menu|eclipse]   (varsayılan: 24O.1)

const YOL := preload("res://scripts/acikdunya/yol.gd")
const FIRES := [Vector3(-12.0, 0.0, -2.0), Vector3(11.0, 0.0, -3.0), Vector3(-4.0, 0.0, 9.0)]
const ECLIPSE_TIME := 75.0
const YATISMA := ["calm", "moon_back"]      # son ateş de yatışsın: sözü bitince evre hemen değişiyor, iki asker ayakta kalıyordu
const IpCek := preload("res://scripts/npc/ip_cek.gd")
const TENTS := [Vector3(-33.0, 0.0, -13.0), Vector3(-33.5, 0.0, -5.5), Vector3(-33.0, 0.0, 2.0)]   # ordugâhın batı kenarı, mutfak ambarları
const HOLD_TIME := 2.2
const Mutfak = preload("res://scripts/level/mutfak.gd")
const CADIRIM := preload("res://scripts/acikdunya/yol_satir_p3.gd").CADIR      # Tolga'nın çadırının önü (43o ve 25 ile aynı çadır)
const SERVIS := Vector3(-11.35, 0.0, -6.3)        # tezgâhın yanındaki fıçı: tepsi burada dolar, boşu buraya döner
const YIKILAN := Vector3(-26.2, 0.0, -15.8)       # fırtınanın başında gözünün önünde devrilen çadır: komşu birliğin (yeşil), bizim üçünden uzak
const RUZGAR := Vector3(0.24, 0.0, 0.97)          # uçan bez şehre, surlara (+z) doğru gider ("Bizim çadır Bizans'a uçuyor!")
const TEPSI := preload("res://scripts/player/tepsi_servis.gd")
const STORM_TIME := 40.0
const GUST_SN := 9.0            # boşta kalan çadırı rüzgâr bu kadar saniyede kaldırır
const GUST_YARDIM := 14.0       # ateşi yatıştırılan asker ipine asılıyorsa daha uzun dayanır (aynı hızla uçuyordu)

var day: CampDay
var player: Player
var hud: Hud
var dervish: Person
var groups: Array = []          # [[Person, Person], ...]
var calmed: Array[bool] = [false, false, false]
var moon: SkyBody
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var _eclipse_t := 0.0
var tents: Array[Node3D] = []
var _tent_hold: Array[float] = [0.0, 0.0, 0.0]
var tent_state: Array[int] = [0, 0, 0]     # 0 bekliyor · 1 bağlandı · -1 uçtu
var _stakes: Array[Node3D] = []
var _rope_top: Array[Vector3] = []
var _rope_peg: Array[Vector3] = []
var _rope_loose: Array[Node3D] = []
var _rope_taut: Array[Node3D] = []
var _rope_knot: Array[Node3D] = []
var _rope_tur: Array = []         # çadır başına üç tek tur: sarıldıkça görünür
var _iki_el := false              # iki el ipte

var _gust: Array[float] = [0.0, 0.0, 0.0]
var _storm_t := 0.0
const YAGMUR := preload("res://scripts/level/yagmur.gd")
var rain: CPUParticles3D
var hail: CPUParticles3D
var _photo := ""
var _t := 0.0
## Kadri'deki termos (6a takası, docs/BRANCHING_V2.md §4): çorbayı sıcak tutar; mutfağa en yakın ateşe Kadri kendisi
## götürür, o ateş ay dönmeden sakinleşir
var kadri_fire := false
## Çantadaki termostan ateş başlarına dağıtılan bardaklar
var tea_cups := 0
var _menu_line := false        # 10Z'deki ziyafet çorbası kazanda (Kadri anar)
var _eclipse_again := false    # 4b.3'te bir ay erken görülen tutulma: Tolga ikinci kez görür
## Kadri'nin kazanından kâse tepsisi: Tolga'nın elinde (kameraya bağlı, 25'teki tepsi gibi); her ateşte bir kâse askere uzanır
var tray: Node3D
var _in_talk := false           # ateş başında konuşma ve seçim sürüyor (ay sayacı durur)
var _storm_snd: Node
var _bowls: Array[Node3D] = []
## Yatıştırılan her ateşten bir asker fırtınada yardıma gelir: bir çadırın öbür ipine asılır (ateş
## başında yapılan işin sonraki sahnede karşılığı yoktu). Esintinin hızı aynı kalır: denge değişmez
var _yardim: Array = [null, null, null]      # çadır başına Person ya da null
var _yardim_ip: Array = [null, null, null]
const YARDIM_YON := Vector3(0.35, 0.0, -0.937)
var _tutan: Array = [null, null, null]       # ipi tutmaya çağrılan asker (üçüncü yol; ötekiler: kazığa sarmak, bantlamak)
var _tut_kutu: Array[Node] = []
var _son_ip := -1                            # E basılıyken sarılan ip (bırakılınca gevşer)
var _dervis_yolda := false
var _kase_dolu := 0                          # Kadri anlatırken doldurulan kâseler
var _doluyor := false
var _tepsi_alindi := false
var _tasi: Node               # tepsi_servis.gd: iki avuç, denge, konuşurken tek el
var _yikilan: Node3D
const RUZGAR_BEZI := preload("res://scripts/level/cadir_ruzgar.gd")
const KASE := preload("res://scripts/npc/kase_tutus.gd")      # çorba kâsesini iki eliyle tutan ve içen
var _uctu_soz := false
var _bez := {}                               # çadır → rüzgâr parçası (çırpınma, devrilme, uçma)
var _kadri_ilk := []                         # [yeri, yönü, işi]: fırtınadan sonra tezgâhına döner


func _ready() -> void:
	GameState.snapshot(24)
	if GameState.autotest:
		match GameState.autotest_variant:
			"thermos":
				GameState.flags["given"] = {"thermos": "kadri"}      # 6a'da kaftanla takas
				GameState.bag.erase("thermos")
			"tea":
				if not "thermos" in GameState.bag:
					if GameState.bag.size() >= GameState.BAG_MAX:
						GameState.bag.pop_back()
					GameState.bag.append("thermos")
			"menu":
				GameState.flags["ch10z_menu"] = [2, 1, 1]        # 10Z: mercimek, yahni, zerde
				GameState.chapter_outcomes[10] = "10Z.1"
			"eclipse":
				GameState.flags["eclipse_seen"] = true           # 4b.3: tutulma Nisan'da görüldü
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
	# Fırtına çadırları, kazıkları ve oyuncunun fırtınada başladığı yer: ordugâhın manzara çadırları buraya konmaz
	# (eskiden oyuncu bir çadırın kenarının içinde başlıyordu, kazıkların önü çadırlarla kapanıyordu)
	day = CampDay.al(self, {"avoid": [Rect2(-40.0, -18.0, 16.0, 25.0)], "gece": true})
	_build()
	preload("res://scripts/acikdunya/yer_kurali.gd").ordugah(self, player, hud)
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Stage.approach için zemin yüksekliği (ordugâh yamacı).
func _ground_y(x: float, z: float) -> float:
	return CampDay.height(x, z)


func _gy(p: Vector3) -> Vector3:
	return Vector3(p.x, CampDay.height(p.x, p.z), p.z)


## Ordugâhın mini oyunları bölüm sürerken kapalı (kazan oyunundayken tutulma ve ay sayacı arkada işliyordu)
func _yan_isler(on: bool) -> void:
	for k: String in ["mg:cauldron", "mg:archery", "mg:haggle_urban"]:
		day.nokta_ac(k, on)


func _build() -> void:
	if is_instance_valid(day.ring_node):
		day.ring_node.queue_free()        # 23 Nisan'ın kayıp yüzüğü hâlâ pazarda parlıyordu
	_yan_isler(false)
	for c in day.get_children():
		if c is SkyBody and (c as SkyBody).is_moon:
			moon = c
	# "Ay küçülünce şehir düşer": 22 Mayıs akşamı dolunay doğudan, surların üstünden (+z) yükselir (mutfağın ardında, şehrin
	# tersindeydi)
	if moon and is_instance_valid(moon.light):
		moon.light.rotation_degrees = Vector3(-27, 12, 0)
	# Ateş başlarında ikişer asker
	for i in FIRES.size():
		var g: Array = []
		for k in 2:
			# Ateşin iki yanındaki kütüğün önü (Mutfak.ates_basi): ordugâhın kendi oturanlarının içine oturmasınlar
			var a: float = [PI * 0.5, 0.0, PI * 0.75][i] + (1.32 if k == 1 else -1.32)
			var s := Person.new({"coat": [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][(i + k) % 3], "pants": Color("e8e0d0"),
				"hat": "bork" if k == 0 else "turban", "mustache": true, "beard": k == 1, "skin": Color("d9a07a")})
			s.set_meta("no_talk", true)
			s.set_meta("gderi_tip", "osm_asker")      # 0.99.137: kadro modeli tipi (sarıklı ateş başı askeri tipsizdi)
			if k == 0:
				s.set_meta("spk", "SPK_SOLDIER")    # ateş başında konuşan (oyuncu ona döner)
			s.position = _gy((FIRES[i] as Vector3) + Vector3(cos(a), 0, sin(a)) * 1.3)
			_turn(s, FIRES[i])
			add_child(s)
			s.set_activity("sit_ground")
			s.set_meta("otur", s.position)
			g.append(s)
		groups.append(g)
		Props.interactable(self, "fire_%d" % i, Vector3(3.2, 1.6, 3.2), _gy(FIRES[i]) + Vector3(0, 0.8, 0))
		var snd := Node3D.new()
		add_child(snd)
		snd.position = _gy(FIRES[i]) + Vector3(0, 0.4, 0)
		Audio.loop_at.call_deferred("ates", snd, -11.0)     # ateş başları çıtırdar (sessizdi)
	dervish = Person.new({"coat": Color("6a5a48"), "pants": Color("4a4038"), "hat": "turban", "beard": true, "robe": Color("7a6a50"),
		"hair": Color("8a8a88"), "skin": Color("c89070")})
	dervish.set_meta("spk", "SPK_DERVISH")
	dervish.position = _gy(Vector3(2.0, 0, 3.0))
	add_child(dervish)
	dervish.look_target = player
	_servis_kur()
	# Fırtınada tutulacak çadırlar (mutfak tarafı): ipler ve kazıklar
	for i in TENTS.size():
		var t := Night.tent(self, _gy(TENTS[i]), 1.7, Color("d8cbb0"), Color("8a2b22"))
		tents.append(t)
		# Gergi ipi: çatının kenarından (bant hizası) dışarıdaki kazığa
		var dir := Vector3(1.9, 0, 1.2).normalized()
		var peg := _gy((TENTS[i] as Vector3) + dir * 3.4)
		var stake := Props.cyl(self, 0.06, 0.6, peg + Vector3(0, 0.3, 0), Color("5a3e26"), Vector3(0, 0, -15), 5)
		_stakes.append(stake)
		# Kazığın dibi: dövülmüş çamur (yağmurda ıslak)
		Props.cyl(self, 0.2, 0.012, peg + Vector3(0, 0.006, 0), Color("3a2c1e"), Vector3.ZERO, 8)
		# İp: bağlanmadan önce kazığın dibinde gevşek (rüzgârda savrulur); bağlarken çadırın tepesinden kazığa uzar ve
		# gerilir; bağlanınca kazıkta düğüm. (Eskiden dikey duran 1 cm'lik bir çizgiydi, görünmüyordu.)
		var top := _gy(TENTS[i]) + dir * 1.8 + Vector3(0, 1.5, 0)
		_rope_top.append(top)
		_rope_peg.append(peg + Vector3(0, 0.5, 0))
		# Gevşek ip: çadırın tepesinden (bağlı ucu) yere sarkar, yerde kazığa doğru kıvrılarak uzanır; rüzgârda savrulur
		# (eskiden kazığın dibinde yatan üç düz çubuktu, çadıra bağlı değildi)
		var loose := Node3D.new()
		add_child(loose)
		loose.global_position = top
		loose.set_meta("base", 0.0)
		var lr := Stage.rope(loose, Vector3.ZERO, Vector3(0, -0.3, 0), 0.0, 0.036, Color("c09a68"))      # tur 2: kalın, açık kenevir
		lr.name = "Rope"
		_rope_loose.append(loose)
		_loose_rope_pts(i, 0.0)
		# Gergin ip: çadırın tepesinden elde/kazıkta (sarkan, burgulu Stage halatı)
		var taut := Stage.rope(self, to_local(top), to_local(peg + Vector3(0, 0.5, 0)), 0.1, 0.036, Color("c09a68"))
		taut.visible = false
		_rope_taut.append(taut)
		# Bağlanınca: kazığa sarılmış üç tur ip ve düğüm (kazıkla birlikte çakılır: kazığın çocuğu)
		var knot := Node3D.new()
		stake.add_child(knot)
		var wrap := Stage.rope_wrap(knot, Vector3(0, 0.08, 0), 0.085, 0.0, 0.2, 3.0, 0.04, Color("c09a68"))
		Props.ball(knot, 0.045, (wrap.get_meta("end") as Vector3) + Vector3(0.02, 0.0, 0.0), Color("7a5a34"), Vector3(1.3, 1.0, 1.0), 6)
		knot.set_meta("end", wrap.get_meta("end"))
		knot.visible = false
		_rope_knot.append(knot)
		var turlar: Array = []
		for n in 3:      # E basılı tutuldukça kazığa bir, iki, üç tur
			var st := Stage.rope_wrap(stake, Vector3(0, 0.08, 0), 0.085, n * 0.066, (n + 1) * 0.066, 1.0, 0.04, Color("c09a68"))
			st.visible = false
			turlar.append(st)
		_rope_tur.append(turlar)
		Props.interactable(self, "rope_%d" % i, Vector3(1.4, 1.6, 1.4), peg + Vector3(0, 0.6, 0))
	rain = _particles(900, Vector3(0.01, 0.5, 0.01), Color(0.75, 0.82, 0.95, 0.55), -40.0, 1.0)
	YAGMUR.giydir(rain, "damla")
	hail = _particles(160, Vector3(0.06, 0.06, 0.06), Color("f4f6fa"), -30.0, 1.4)


## Person +Z'ye bakar: hedefe döndür.
## _turn'un göz önündeki hâli: tek karede değil, dönerek
func _don(n: Node3D, to: Vector3) -> void:
	if Handover.instant():
		_turn(n, to)
		return
	var d := to - n.position
	var r0 := n.rotation.y
	n.create_tween().tween_method(func(k: float) -> void: n.rotation.y = lerp_angle(r0, atan2(d.x, d.z), k), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _turn(n: Node3D, to: Vector3) -> void:
	var d := to - n.position
	n.rotation.y = atan2(d.x, d.z)


func _particles(n: int, size: Vector3, col: Color, grav: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14, 1, 14)
	p.position = Vector3(0, 9, 0)
	p.direction = Vector3(0.3, -1, 0)
	p.spread = 6.0
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 18.0
	p.gravity = Vector3(0, grav, 0)
	var m: PrimitiveMesh
	if size.x == size.y:      # dolu tanesi yuvarlaktır (gözün önünden geçeni beyaz kutu gibi görünüyordu)
		var y := SphereMesh.new()
		y.radius = size.x * 0.4
		y.height = size.x * 0.8
		y.radial_segments = 8
		y.rings = 4
		m = y
	else:
		var b := BoxMesh.new()
		b.size = size
		m = b
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.emitting = false
	player.add_child(p)
	return p


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	var yerine := func() -> void:      # karttan önce de: perde altındaki kurulum ve ısıtma oyuncunun duracağı yere göre olsun (kart kalkarken donuyordu)
		player.global_position = _gy(CADIRIM) + Vector3(0, 0.05, 0)
		player.face(day.kadri.global_position + Vector3(0, 1.5, 0))
	yerine.call()
	await hud.card([[tr("UI_CH24O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH24O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	# Tolga çadırının önündedir; Nihat telsizde konuşurken mutfağa yürür
	yerine.call()
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	player.item_handler = _on_item
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# İlk sözler oyuncu serbestken söylenir; tutulma sahnesi (kamera dönüşü, ışınlanma) donuk kalır
	var lines: Array = [["SPK_KADRI", "D24O_K_01"]]
	# Bölüm 10Z: Sultan'ın ziyafetine Tolga'nın seçtiği çorba (ch10z_menu[0]: 1 tarhana, 2 mercimek) bu kazanda
	var menu: Array = GameState.flags.get("ch10z_menu", [])
	if not menu.is_empty():
		_menu_line = true
		if str(GameState.chapter_outcomes.get(10, "")) == "10Z.2":
			lines.append(["SPK_KADRI", "D24O_K_MENU_BURNED"])
		else:
			lines.append(["SPK_KADRI", "D24O_K_MENU_%d" % clampi(int(menu[0]), 1, 2)])
	lines.append(["SPK_TOLGA", "D24O_T_01"])
	var thermos_kadri := GameState.given_to("thermos") == "kadri"
	if thermos_kadri:
		lines.append(["SPK_KADRI", "D24O_K_THERMOS"])
	player.frozen = false
	phase = "yol"
	hud.set_objective(tr("UI_OBJ24O_MUTFAK"), _gy(SERVIS) + Vector3(0, 1.5, 0))
	hud.say_chain([["SPK_NIHAT", "D24O_N_01"]])
	if GameState.autotest:
		player.global_position = _gy(CampDay.KADRI_FRONT + Vector3(0.8, 0, 2.0)) + Vector3(0, 0.05, 0)
		player.face(day.kadri.global_position + Vector3(0, 1.5, 0))
	day.kadri.look_target = player
	while hud.chain_busy() or _yat(player.global_position, day.kadri.global_position) > 5.0:
		await get_tree().process_frame
	# Kadri anlatırken Tolga'nın eli iştedir: üç kâse çorba doldurur (yalnız dinleniyordu)
	phase = "kase"
	_update_objective()
	hud.say_chain(lines)
	if GameState.autotest:
		for k in 3:
			await _kase_doldur()
	var bos := 0.0
	while hud.chain_busy() or _doluyor or (_kase_dolu < 3 and bos < 25.0):
		await get_tree().process_frame
		if not hud.chain_busy() and not get_tree().paused:
			bos += get_process_delta_time()
	phase = "intro"
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	# Tutulma başlar
	if thermos_kadri:
		_kadri_to_fire(0)            # Tolga aya bakarken Kadri termosla mutfağa en yakın ateşe geçer
	if moon:
		# Tolga tentenin altından çıkar: ayı görebileceği ilk açık yere (tentenin iç yüzüne bakmasın)
		await _clear_moon_view()
		player.face(moon.global_position)
		moon.eclipse(true, 6.0)
		_goge_bakanlar(true)
	# Eksik kalan kâseleri, Tolga aya bakarken Kadri doldurur (fıçının üstünde boş tepsi duruyor, ele alınca kâseler beliriyordu)
	_kase_dolu = 3
	for b in _bowls:
		b.visible = true
	# Derviş öğüdünü Tolga'nın yanına gelip verir (13 m öteden "evlât" diyordu); ay kararırken yola çıkar
	Stage.approach(dervish, player.global_position, 1.8, 1.3, Vector3.ZERO, _ground_y)
	if moon and not kadri_fire and not GameState.autotest:
		_kadri_aya_bakar()
	Audio.sfx("crowd_gasp", -6.0, 0.8)
	# Ay göz önünde kararır; "kararıyor!" sözü gelince Kadri ile ay aynı karededir (kamera 1,5 sn sonra Kadri'ye iniyordu)
	await get_tree().create_timer(4.4, false).timeout
	if moon and not GameState.autotest:
		var goz := player.global_position + Vector3(0, 1.6, 0)
		var orta := (moon.global_position - goz).normalized() + (day.kadri.global_position + Vector3(0, 1.6, 0) - goz).normalized()
		if orta.length() > 1.4:      # Kadri ayın tam tersindeyse ikisi bir kareye sığmaz
			await _yumusak_bak(goz + orta.normalized() * 30.0, 0.7)
	await hud.say("SPK_KADRI", "D24O_K_02")
	# Bölüm 4b.3: Tolga bu tutulmayı bir ay erken, Nisan'da surların hücresinden görmüştü (eclipse_seen)
	_eclipse_again = GameState.flags.get("eclipse_seen", false)
	# Tespit: kanlı ay. Derviş gelip öğüdünü verirken oyuncu serbesttir, resmini çeker
	Lore.scatter(self, "24o")
	player.frozen = false
	_dervis_sozu()
	await _moon_photo()
	# Askerler ayakta, aya bakar: her ateş ancak Tolga çorbayla gelip konuşunca oturur (oyuncu varmadan sakindiler)
	# Dolu tepsi fıçının üstünde bekler: Tolga kendisi alır (elinde beliriyordu)
	phase = "tepsi"
	_kadri_ise()
	_update_objective()
	_on_focus(player.focus_id)
	while not _tepsi_alindi and not GameState.autotest:
		await get_tree().process_frame
	await _give_bowls()
	# Üç ateş: ay geri gelmeden. Hedef ve istem tepsi alınır alınmaz açılır; sayaç derviş susunca işler
	phase = "calm"
	_eclipse_t = ECLIPSE_TIME
	if kadri_fire:
		calmed[0] = true
		GameState.note_use("thermos", "kadri_soup_24o")
		_termos_atesi()
	_update_objective()
	_on_focus(player.focus_id)
	if GameState.autotest:
		_auto_calm()
	while phase == "calm" and _eclipse_t > 0.0 and calmed.count(true) < 3:
		await get_tree().process_frame
		# Konuşma, seçim kutusu ya da duraklatma sürerken ay beklemez (seçim açıkken ay dönüyordu)
		if not hud.is_talking() and not hud.is_choosing() and not _in_talk and not _dervis_konusur and not get_tree().paused:
			_eclipse_t -= get_process_delta_time()
			if not _dervis_yolda and (_eclipse_t < 20.0 or calmed.count(true) == 2):
				_dervis_ugrar()
		# Ay dönüyor: tehlike değil, dolan süre. Konuşurken ay da beklediğinden gösterge kalkar (askerin gözünün üstüne biniyordu)
		hud.set_chase("" if _in_talk or _yuz_yuze() else tr("UI_CH24O_MOON") % maxi(0, int(ceil(_eclipse_t))), 1.0 - _eclipse_t / ECLIPSE_TIME, false, false)
	while hud.is_talking() or _in_talk:
		await get_tree().process_frame
	phase = "moon_back"
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	# Ay geri gelirken oyuncu serbesttir: boş tepsiyi tezgâha götürür, derviş yanında yürüyüp konuşur (25 sn donuk ve
	# hedefsiz duruluyordu)
	player.frozen = false
	if moon:
		moon.eclipse(false, 6.0)
	_update_objective()
	_dervis_yaninda()
	await _ay_doner()
	await _storm()
	await _ending()
	await _end_chapter()


## Fıçının üstünde boş tepsi, yanında ateşte küçük çorba kazanı
func _servis_kur() -> void:
	var p := _gy(SERVIS)
	var fici := Node3D.new()
	add_child(fici)
	fici.position = p
	Mutfak.fici(fici, Vector3.ZERO, 30.0)
	if Mutfak.kazan(self, _gy(SERVIS + Vector3(0.72, 0, 0.12)), 0.58, 10.0) == null:
		Props.cyl(self, 0.28, 0.5, _gy(SERVIS + Vector3(0.72, 0, 0.12)) + Vector3(0, 0.25, 0), Color("4a4a4e"), Vector3.ZERO, 12)
	var ust := p.y + 0.95
	var en := -INF
	for m in fici.find_children("*", "MeshInstance3D", true, false):
		en = maxf(en, ((m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()).end.y)
	if en > p.y + 0.4:
		ust = en
	tray = Node3D.new()
	tray.set_meta("ust", ust + 0.02)
	add_child(tray)
	tray.position = Vector3(p.x, ust + 0.02, p.z)
	Props.cyl(tray, 0.32, 0.03, Vector3.ZERO, Color("c8a040"), Vector3.ZERO, 16)
	for k in 3:
		_bowls.append(Props.cyl(tray, 0.07, 0.07, Vector3(-0.18 + k * 0.18, 0.05, 0.0), Color("e8e0d0"), Vector3.ZERO, 10))
	var km := EsyaModel.kase_tepsisi(tray, 0.3, ["corba_kasesi", "corba_kasesi", "corba_kasesi"])
	if not km.is_empty():
		_bowls.assign(km)
	Props.strip_outlines(tray)
	for b in _bowls:
		b.visible = false
	Props.is_kutusu(self, "servis", Vector3(1.9, 1.7, 1.6), p + Vector3(0.3, 0.85, 0.2))


## Kazandan bir kâse çorba: el uzanır, kâse tepsiye konur
func _kase_doldur() -> void:
	if _kase_dolu >= 3 or _doluyor:
		return
	_doluyor = true
	var b := _bowls[_kase_dolu]
	Audio.sfx("doldur", -15.5, 1.24)      # çorba kâseye dolar
	# Kâse kazana dalar, dolu çıkar, tepsideki yerine konur; Tolga'nın eli üstünde (tepside bir anda beliriyordu)
	if not Handover.instant():
		var son := b.position
		var kz := tray.to_local(_gy(SERVIS + Vector3(0.72, 0, 0.12)) + Vector3(0, 0.56, 0))
		var t := 0.0
		while t < 1.0:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			t += get_process_delta_time() / 1.05
			var cik := smoothstep(0.30, 0.55, t)
			var git := smoothstep(0.50, 0.95, t)
			var yuk := maxf(kz.y + 0.42 * cik, 0.0)
			b.position = Vector3(kz.x, yuk, kz.z).lerp(son, git) + Vector3(0, sin(git * PI) * 0.10, 0)
			b.visible = t > 0.25
			player.reach_grab(b.global_position + Vector3(0, 0.03, 0))
		b.position = son
		player.release_grab()
	b.visible = true
	_kase_dolu += 1
	Audio.sfx("kap", -10.0, 1.10)
	_doluyor = false
	_update_objective()
	_on_focus(player.focus_id)


## Ay dönerken yürüyüş: derviş yetişince konuşma başlar; tepsi tezgâha varınca elden bırakılır
func _ay_doner() -> void:
	var t := 0.0
	while t < 7.0 and dervish.global_position.distance_to(player.global_position) > 4.0 and not GameState.autotest:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	hud.say_chain([["SPK_DERVISH", "D24O_D_ALL" if calmed.count(true) == 3 else "D24O_D_REST"], ["SPK_TOLGA", "D24O_T_MOON"]])
	if GameState.autotest:
		player.global_position = _gy(SERVIS + Vector3(0, 0, 1.3)) + Vector3(0, 0.05, 0)
	var verildi := false
	var yatti := GameState.autotest
	var bos := 0.0
	while hud.chain_busy() or ((not verildi or not yatti) and bos < 45.0):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if not hud.chain_busy():
			bos += get_process_delta_time()
		# Tepsi bitince gece de biter: Tolga çadırına yürür, fırtına onu orada bulur (söz sürerken hedefsiz duruluyordu)
		if verildi and not yatti and Vector2(player.global_position.x - CADIRIM.x, player.global_position.z - CADIRIM.z).length() < 2.6:
			yatti = true
			hud.set_objective("")
		if not verildi and Vector2(player.global_position.x - SERVIS.x, player.global_position.z - SERVIS.z).length() < 1.9:
			verildi = true
			hud.set_objective("" if yatti else tr("UI_OBJ24O_YAT"), _gy(CADIRIM) + Vector3(0, 1.4, 0))
			_tepsi_birak()


func _tepsi_birak(hemen := false) -> void:
	if not is_instance_valid(tray) or tray.get_parent() == self:
		return
	var p := _gy(SERVIS)
	var yer := Transform3D(Basis.IDENTITY, Vector3(p.x, float(tray.get_meta("ust", p.y + 0.97)), p.z))
	if not is_instance_valid(_tasi) or hemen:
		if is_instance_valid(_tasi):
			_tasi.ver(self)
		else:
			tray.reparent(self)
		tray.global_transform = yer
		return
	await _tasi.koy(self, yer, 0.6)
	Audio.sfx("kap", -6.5, 0.96)


## Derviş oyuncunun yanında yürür
func _dervis_yaninda() -> void:
	dervish.look_target = player
	while phase == "moon_back" and is_instance_valid(dervish):
		if dervish.global_position.distance_to(player.global_position) > 2.8:
			await Stage.approach(dervish, player.global_position, 1.9, 2.2, Vector3.ZERO, _ground_y)
		await get_tree().create_timer(0.25, false).timeout


## Kamera bir anda dönmez, bakış o yöne kayar
func _yumusak_bak(p: Vector3, sn: float) -> void:
	var y0 := player.rotation.y
	var x0: float = player.camera.rotation.x
	player.face(p)
	var y1 := player.rotation.y
	var x1: float = player.camera.rotation.x
	player.rotation.y = y0
	player.camera.rotation.x = x0
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, k)
		player.camera.rotation.x = lerpf(x0, x1, k), 0.0, 1.0, sn)
	await tw.finished


var _dervis_konusur := false

func _dervis_sozu() -> void:
	_dervis_konusur = true
	if _eclipse_again:
		await hud.say_chain([["SPK_TOLGA", "D24O_T_ECLIPSE_AGAIN"]])
	await _dervis_gelsin()
	await hud.say_chain([["SPK_DERVISH", "D24O_D_01"]])
	_dervis_konusur = false


## Kadri işini bırakır, oyuncuyla ayın arasına, bir adım yana çıkar ve göğe bakar (ay artık mutfağın karşısında)
func _kadri_aya_bakar() -> void:
	var k := day.kadri
	if not is_instance_valid(k):
		return
	var yon := ((moon.global_position - player.global_position) * Vector3(1, 0, 1)).normalized()
	var yan := Vector3(-yon.z, 0, yon.x)
	for q: Vector2 in [Vector2(2.6, 1.3), Vector2(2.6, -1.3), Vector2(3.4, 1.6), Vector2(3.4, -1.6), Vector2(1.8, 1.4), Vector2(1.8, -1.4)]:
		var to := _gy(player.global_position + yon * q.x + yan * q.y)
		if Unclip.in_solid(k, to, 0.25) or Unclip.crowded(k, to, 0.6):
			continue
		if _kadri_ilk.is_empty():
			_kadri_ilk = [k.global_position, k.rotation.y, k.activity]
		k.look_target = null
		k.set_activity("")
		await Stage.approach(k, to, 0.0, 2.3, Vector3.ZERO, _ground_y)
		if is_instance_valid(k) and phase in ["intro", "tepsi"]:
			k.face_toward(k.global_position + yon * 5.0)
			k.set_activity("goge_bak")
		return


## Aya bakan Kadri tezgâhına döner
func _kadri_ise() -> void:
	var k := day.kadri
	if not is_instance_valid(k) or _kadri_ilk.is_empty() or kadri_fire:
		return
	k.set_activity("")
	await Stage.approach(k, _kadri_ilk[0], 0.0, 1.9, Vector3.ZERO, _ground_y)
	if is_instance_valid(k) and phase in ["tepsi", "calm", "moon_back"]:
		k.global_position = _kadri_ilk[0]
		k.rotation.y = _kadri_ilk[1]
		k.set_activity(_kadri_ilk[2])


## Yola çıkmış derviş yanına varana dek beklenir; uzakta kaldıysa son adımları atar
func _dervis_gelsin() -> void:
	await Stage.settle(dervish)
	if dervish.global_position.distance_to(player.global_position) > 3.0:
		await Stage.approach(dervish, player.global_position, 1.8, 1.8, Vector3.ZERO, _ground_y)


## Ay dönmek üzereyken derviş yatışmamış son ateşe kendi kâsesiyle yürür ("kalan ateşlere ben uğradım" derken yerinden
## kıpırdamamış oluyordu); iki ateş yatıştıysa üçüncünün yakınına gelir, Tolga'yı orada karşılar
func _dervis_ugrar() -> void:
	_dervis_yolda = true
	var i := calmed.rfind(false)
	if i < 0:
		return
	var kase := Node3D.new()      # kâsesi yola çıkarken elinde
	EsyaModel.k38_el(kase, "corba_kasesi")
	KASE.kur(dervish, kase)
	for adim in 4:      # Stage.approach tek seferde 6 sn yürütür: uzun yol parça parça
		if phase != "calm" or not is_instance_valid(dervish):
			return
		await Stage.approach(dervish, _gy(FIRES[i]), 3.0, 1.6, Vector3.ZERO, _ground_y)
	while phase == "calm" and is_instance_valid(dervish) and not calmed[i] and _eclipse_t >= 7.0:      # önce Tolga'yı bekler
		await get_tree().create_timer(0.3, false).timeout
	if phase != "calm" or not is_instance_valid(dervish) or calmed[i] or _in_talk:
		return
	# Tolga yetişemedi: kâseyi askere verir, ateş onun sözüyle oturur
	var s: Person = groups[i][0]
	await Stage.approach(dervish, s.global_position, 1.0, 1.6, Vector3.ZERO, _ground_y)
	if _in_talk or not is_instance_valid(s):
		return
	s.set_activity("")
	_don(s, dervish.global_position)
	var alan = KASE.gecir(dervish, s)
	if alan:
		await alan.alinsin()
	if not _in_talk:
		await _oturt(i)
		if is_instance_valid(alan):
			alan.ic(2)


func _moon_photo() -> void:
	var target := Node3D.new()
	add_child(target)
	# İşaret aya doğru, oyuncuyla birlikte gider (sabit noktadaydı: yürüyünce aydan kayıyor, "295 m, görev geride" yazıyordu)
	var yon := ((moon.global_position - player.global_position) if moon else Vector3(0, 150, -300)).normalized()
	target.global_position = player.global_position + yon * 60.0
	hud.set_objective(tr("UI_OBJ24O_PHOTO"), target, 0.0)
	cam = TespitCam.new(player, hud, target, "siege24o")
	hud.add_child(cam)
	cam.max_dist = 1000.0
	cam.cone_deg = 10.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # tutulan ay yerinde: iş oyuncuda, süresi yok (30 sn'de kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		target.global_position = player.global_position + yon * 60.0
	cam.stop()
	hud.set_objective("")


func _update_objective() -> void:
	if phase == "kase" and _kase_dolu < 3:
		hud.set_objective(tr("UI_OBJ24O_BOWLS") % _kase_dolu, _gy(SERVIS) + Vector3(0, 1.3, 0))
		return
	elif phase == "tepsi" or phase == "moon_back":
		hud.set_objective(tr("UI_OBJ24O_TRAY" if phase == "tepsi" else "UI_OBJ24O_BACK" if _bowls.is_empty() else "UI_OBJ24O_BACK2"), _gy(SERVIS) + Vector3(0, 1.3, 0))
		return
	elif phase == "calm":
		for i in 3:
			if not calmed[i]:
				hud.set_objective(tr("UI_OBJ24O_CALM2") % [calmed.count(true), 3], _gy(FIRES[i]) + Vector3(0, 1.2, 0))
				return
	elif phase == "storm":
		for i in 3:
			if tent_state[i] == 0:
				hud.set_objective(tr("UI_OBJ24O_ROPE") % [tent_state.count(1), 3], _rope_peg[i] + Vector3(0, 0.3, 0))
				return
	hud.set_objective("")


## Kadri'nin termosla uğradığı ateş baştan sakindir: oturmuş, ona dönüktür
func _termos_atesi() -> void:
	await _oturt(0)
	for s in groups[0]:
		_turn(s, day.kadri.position)
	while (_dervis_konusur or hud.chain_busy()) and phase == "calm":
		await get_tree().process_frame
	if phase == "calm":
		hud.bark("SPK_SOLDIER", "D24O_S_1_THERMOS", 4.5)


## Yatışan ateş: iki asker kütüğün önüne döner, bağdaş kurar
func _oturt(i: int) -> void:
	var sn := 0.05 if Handover.instant() else 0.9
	for s: Person in groups[i]:
		if s.activity == "sit_ground":
			continue
		s.look_target = null
		if s.activity != "":
			s.set_activity("")
		var yer: Vector3 = s.get_meta("otur", s.position)
		_don(s, to_global(yer))
		s.create_tween().tween_property(s, "position", yer, sn)
	await get_tree().create_timer(sn + 0.05, false).timeout
	for s: Person in groups[i]:
		if is_instance_valid(s) and phase in ["calm", "moon_back"]:
			_don(s, FIRES[i])
			s.set_activity("sit_ground")


## Yerden alınan taş karanlığa atılır ("Yine de bir tane atayım, ne olur ne olmaz")
func _tas_at(s: Person) -> void:
	s.set_activity("")
	_turn(s, s.position + Vector3(-1.0, 0, -0.6))
	s.emote("swing")
	await get_tree().create_timer(0.35, false).timeout
	if not is_instance_valid(s):
		return
	var t := EsyaModel.tas(self, 0.06, s.position + Vector3(0, 1.6, 0))
	var a := t.position
	var b := _gy(a + Vector3(-9.0, 0, -5.0))
	var tw := t.create_tween()
	tw.tween_method(func(k: float) -> void: t.position = a.lerp(b, k) + Vector3(0, sin(k * PI) * 2.6, 0), 0.0, 1.0, 1.1)
	tw.tween_callback(Audio.sfx_at.bind("pick_tap", t, -4.0, 0.8))
	await get_tree().create_timer(0.9, false).timeout


func _auto_calm() -> void:
	var late := GameState.autotest_variant == "late"
	for i in 3:
		await get_tree().create_timer(0.3, false).timeout
		if late and i == 2:
			_eclipse_t = 0.0
			return
		# Oyuncu gibi ateşin başına gelinir (uzaktan konuşulmaz; kartta da ateştekinin yüzü)
		player.global_position = _gy(FIRES[i]) + Vector3(0, 0.05, 2.6)
		await _talk(i)


func _talk(i: int) -> void:
	if calmed[i] or phase != "calm":
		return
	player.frozen = true
	_in_talk = true
	hud.set_prompt("")
	var g: Array = groups[i]
	if not GameState.autotest and _yat(g[1].global_position, player.global_position) < _yat(g[0].global_position, player.global_position) - 0.3:
		g.reverse()      # hangisi yakınsa onunla konuşulur (ateşin öbür yanına dolanılıyordu)
	# Konuşan, karşısındaki askerdir: yüz kartı ve bakış ona geçer (öteki susarken onun yüzü çıkıyordu)
	(g[1] as Person).remove_meta("spk")
	(g[0] as Person).set_meta("spk", "SPK_SOLDIER")
	(g[0] as Person).look_target = player
	if (g[0] as Person).activity != "sit_ground":
		(g[0] as Person).set_activity("")
	_don(g[0], player.global_position)      # ateşe bakarken sırtı dönük konuşuyordu: önce Tolga'ya döner
	if is_instance_valid(_tasi):
		_tasi.tek_el(true)      # tepsi bele iner (askerin yüzünü örtüyordu), sağ el kâseyi uzatır
	await _step_to(g[0])      # önce karşısına geçilir, sonra konuşulur (kâse elden ele geçsin)
	while _dervis_konusur or hud.chain_busy():
		await get_tree().process_frame
	Audio.sfx("kap", -5.0, 1.04)
	if i == 2:      # "Rumlar surda dua ediyor, duyuyor musun?": yanındaki surları gösterir
		_don(g[1], (g[1] as Node3D).global_position + Vector3(0.6, 0, 6.0))
		(g[1] as Person).set_activity("")
		(g[1] as Person).emote("point")
	await hud.say("SPK_SOLDIER", "D24O_S_%d" % (i + 1))
	# Çantada termos varsa dördüncü yol: bir bardak çay (bardak harcanır; biterse seçenek de kalkar)
	var opts := ["UI_C24O_SCIENCE", "UI_C24O_SOUP", "UI_C24O_JOKE"]
	if GameState.has_item("thermos"):
		opts.append("UI_C24O_TEA")
	var pick := 3 if GameState.autotest_variant == "tea" and opts.size() == 4 else i % 3
	var c := await hud.choose(opts, 0.0, pick)
	if c == 3:
		GameState.spend("thermos", "tea_24o")
		tea_cups += 1
		player.show_prop("thermos", 2.2)
		await hud.say("SPK_TOLGA", "D24O_T_TEA")
		# "Bardağı iki eliyle tutar": bardak askerin eline geçer (ekranda tutulan bir bardak yoktu)
		var cup := Node3D.new()
		Props.cyl(cup, 0.04, 0.08, Vector3.ZERO, Color("e8e0d0"), Vector3.ZERO, 10)
		Props.cyl(cup, 0.034, 0.01, Vector3(0, 0.035, 0), Color("a0582a"), Vector3.ZERO, 10)
		EsyaModel.k38_el(cup, "kil_bardak")
		player.hand_gesture("show")
		await KASE.kur(g[0], cup, {"nereden": player.camera.global_transform * Vector3(0.05, -0.2, -0.6)}).alinsin()
		_icsin(g[0])
		await hud.say("SPK_SOLDIER", "D24O_S_TEA")
	else:
		var koy := i == 0 and c == 1      # "Koy şuraya": bu sözde kâse sonra verilir (elinde dolu kâseyle söylüyordu)
		if not koy:
			await _serve(g[0])     # "Çorba ver, konuş": Tolga tepsiden bir kâse alıp askere uzatır
			_icsin(g[0])      # Tolga konuşurken ilk yudum ("Mercimek mi bu?" diyen tatmış olur)
		await hud.say("SPK_TOLGA", ["D24O_T_SCIENCE", "D24O_T_SOUP", "D24O_T_JOKE"][c])
		await hud.say("SPK_SOLDIER", "D24O_S_%d_%s" % [i + 1, ["SCIENCE", "SOUP", "JOKE"][c]])
		if koy:
			await _serve(g[0])
			_icsin(g[0])
	if is_instance_valid(_tasi):
		_tasi.tek_el(false)
	calmed[i] = true
	_in_talk = false
	_don(g[1], player.global_position)
	if (g[1] as Person).activity not in ["", "sit_ground"]:
		(g[1] as Person).set_activity("")
	# Söylenen söze göre ateş başı gözle görülür değişir: şakaya güler, açıklamayı duyan yanındakine ayı gösterir
	var tepki: String = {0: "point", 2: "laugh"}.get(c, "nod")
	(g[1] as Person).emote(tepki)
	if c == 2:
		(g[0] as Person).emote("laugh")
	_yatis(i, c)
	Lore.scatter(self, "24o")
	player.frozen = false
	_update_objective()


## Çorbasını içen asker hâlâ oyuncunun karşısında ayakta mı (ay göstergesi yüzünün önüne binmesin)
func _yuz_yuze() -> bool:
	for g: Array in groups:
		var s := g[0] as Person
		if is_instance_valid(s) and s.activity == "" and KASE.tutan(s) and s.global_position.distance_to(player.global_position) < 2.4:
			return true
	return false


## Ateş yatışır: ikinci ateşte önce bir taş atılır, sonra ikisi de oturur, kâse elden ele geçer
func _yatis(i: int, c: int) -> void:
	await get_tree().create_timer(0.05 if Handover.instant() else (2.4 if c == 2 else 1.6), false).timeout      # önce güler ya da gösterir
	if phase not in YATISMA:
		return
	if i == 1 and not Handover.instant():
		await _tas_at(groups[i][1])
	if phase not in YATISMA:
		return
	await _oturt(i)
	_kase_dolasir(groups[i])


## Elindeki kâseden içer (elinde kâse yoksa hiçbir şey olmaz)
func _icsin(s: Person, kez := 1) -> void:
	var t = KASE.tutan(s)
	if t:
		await t.ic(kez)


## Elindeki kâseyi ve eşyayı bırakır
func _eli_bos(s: Person) -> void:
	KASE.birak(s)
	s.release_item()


## Konuşma bitince asker bir yudum daha alır, kâseyi yanındakine geçirir; o da içer (kâse elinde yok oluyordu)
func _kase_dolasir(g: Array) -> void:
	var bir := g[0] as Person
	var iki := g[1] as Person
	await get_tree().create_timer(0.6, false).timeout
	if phase not in YATISMA or not is_instance_valid(bir):
		return
	await _icsin(bir)
	await get_tree().create_timer(1.0, false).timeout
	if phase not in YATISMA or not is_instance_valid(iki):
		return
	_don(bir, iki.global_position)
	var alan = KASE.gecir(bir, iki)
	while phase in YATISMA and is_instance_valid(alan):
		await alan.ic()
		await get_tree().create_timer(5.0, false).timeout


## Tolga dolu tepsiyi fıçının üstünden iki avucuyla alır; koşan döker
func _give_bowls() -> void:
	for b in _bowls:
		b.visible = true
	hud.set_prompt("")
	_tasi = TEPSI.kur(player, tray)
	await get_tree().create_timer(0.05 if Handover.instant() else 0.6, false).timeout


## Tolga'nın uzattığı elin parmakları kâsenin kenarında
func _eldeki_kase() -> Vector3:
	var kb := player.camera.global_basis
	if player.rig and player.rig.socket:
		return player.rig.socket.global_position + kb * Vector3(-0.07, -0.02, -0.03)
	return player.camera.global_transform * Vector3(0.1, -0.3, -0.62)


## Tepsideki bir kâseyi Tolga uzatır, asker iki eliyle alır. Tepsi boşsa ya da yoksa hiçbir şey olmaz.
func _serve(s: Person) -> void:
	if _bowls.is_empty() or not is_instance_valid(tray):
		return
	var src: Node3D = _bowls.pop_back()
	var from := src.global_position
	Handover.audit_distance(s, from, s.global_position + Vector3(0, 1.0, 0))
	src.queue_free()
	var bowl := Node3D.new()
	Props.cyl(bowl, 0.08, 0.07, Vector3.ZERO, Color("e8e0d0"), Vector3.ZERO, 10)
	Props.cyl(bowl, 0.065, 0.02, Vector3(0, 0.03, 0), Color("9a6a3a"), Vector3.ZERO, 10)
	EsyaModel.k38_el(bowl, "corba_kasesi")
	# Kâse önce tepsiden Tolga'nın uzattığı ele kalkar, asker oradan uzanıp alır
	if not Handover.instant():
		add_child(bowl)
		bowl.global_position = from
		player.hand_gesture("give", 0.9)
		var u := 0.0
		while u < 0.45:      # kâse Tolga'nın elini izler (elin yanında boşta geliyordu)
			await get_tree().process_frame
			u += get_process_delta_time()
			bowl.global_position = from.lerp(_eldeki_kase(), smoothstep(0.0, 0.45, u))
		from = bowl.global_position
	await KASE.kur(s, bowl, {"nereden": from}).alinsin()


## Kadri termosla ateşin başına geçer (oyuncu aya bakarken): ateşin çevresinde boş, düz bir yer; elinde kırmızı termos.
func _kadri_to_fire(i: int) -> void:
	var k := day.kadri
	if not is_instance_valid(k):
		return
	var f: Vector3 = FIRES[i]
	for a: float in [2.4, 2.0, 2.9, 1.5, 3.4, 1.0, 4.0, 0.4]:
		var to := _gy(f + Vector3(cos(a), 0, sin(a)) * 1.7)
		if Unclip.in_solid(k, to, 0.25) or Unclip.crowded(k, to, 0.6):
			continue
		k.look_target = null
		if _kadri_ilk.is_empty():
			_kadri_ilk = [k.global_position, k.rotation.y, k.activity]
		k.set_activity("")          # satırı bırakır: soğan doğrarken termosla kayarak, tezgâhın içinden gidiyordu
		k.hold_item(Handover.item_model("thermos"), false, false)      # öbür bölümlerdeki boy (48 cm'lik dev termostu)
		_kadri_yurur(k, to, _gy(f))
		kadri_fire = true
		return


func _kadri_yurur(k: Person, to: Vector3, ates: Vector3) -> void:
	await Stage.approach(k, to, 0.0, 1.7, Vector3.ZERO, _ground_y)
	if is_instance_valid(k):
		k.face_toward(ates)


## Fırtına sahnesi kurulur: Kadri çadırların önünde, yatışan ateşlerden birer asker iplerde; ateş başları ve derviş yok
## (iki gece sonra hepsi aynı yerde oturuyordu)
func _firtina_kisileri() -> void:
	var k := day.kadri
	if is_instance_valid(k):
		if _kadri_ilk.is_empty():
			_kadri_ilk = [k.global_position, k.rotation.y, k.activity]
		k.set_activity("")
		k.release_item()
		k.global_position = _gy(Vector3(-31.6, 0, -10.4))
		k.look_target = player
		k.face_toward(_gy(TENTS[0]))
	dervish.visible = false
	dervish.process_mode = Node.PROCESS_MODE_DISABLED
	# Dördüncü çadır ve dördünün içindeki erzak: bez gidince altındaki çuvallar yağmurda kalır
	# Devrilen, komşu birliğin yeşil çadırıdır, içinde bizim erzak yok: "Hepsi ayakta! Kazanlar kuru!" yerde yatan mutfak
	# çadırının yanında söyleniyordu
	_yikilan = Night.tent(self, _gy(YIKILAN), 1.55, Color("8fa07a"), Color("2f5a3a"))
	_bez[_yikilan] = RUZGAR_BEZI.kur(_yikilan, {"yon": RUZGAR, "zemin": _gy})
	for t: Node3D in tents:
		_bez[t] = RUZGAR_BEZI.kur(t, {"yon": RUZGAR, "zemin": _gy})
		_erzak(t.position)
	for i in groups.size():
		for s: Person in groups[i]:
			s.visible = false
			s.process_mode = Node.PROCESS_MODE_DISABLED
		if not calmed[i]:
			continue
		var y: Person = groups[i][1]
		y.visible = true
		y.process_mode = Node.PROCESS_MODE_INHERIT
		_eli_bos(y)
		y.look_target = null
		y.global_position = _gy((TENTS[i] as Vector3) + YARDIM_YON * 3.6)
		_turn(y, TENTS[i])
		_yardim[i] = y
		var ust := _gy(TENTS[i]) + YARDIM_YON * 1.8 + Vector3(0, 1.5, 0)
		var el := y.global_position - YARDIM_YON * 0.45 + Vector3(0, 1.05, 0)
		_yardim_ip[i] = Stage.rope(self, to_local(ust), to_local(el), 0.05, 0.03, Color("c09a68"))
		IpCek.kur(y, ust, _yardim_ip[i], {"zemin": _gy})


func _erzak(p: Vector3) -> void:
	Mutfak.fici(self, _gy(p + Vector3(-0.45, 0, -0.4)), p.x * 40.0, 0.9)
	Mutfak.cuval(self, _gy(p + Vector3(0.35, 0, -0.3)), Vector3(0.55, 0.7, 0.5), 20.0)
	Mutfak.cuval(self, _gy(p + Vector3(0.0, 0, 0.45)), Vector3(0.6, 0.55, 0.5), 75.0)


## Ateş başındakilerin kalanı fırtınada koşuşturur: ikisi devrilen çadırın bezine asılır, öbürleri çuval kaçırır
func _kosanlar() -> void:
	var orta := YIKILAN + RUZGAR * 2.5
	var bezde := 0
	for i in groups.size():
		for k in 2:
			var s: Person = groups[i][k]
			if s == _yardim[i]:
				continue
			s.visible = true
			s.process_mode = Node.PROCESS_MODE_INHERIT
			_eli_bos(s)
			s.look_target = null
			s.set_activity("")
			_tut_kutu.append(Props.is_kutusu(s, "tut_%d" % (i * 2 + k), Vector3(1.1, 1.9, 1.1), Vector3(0, 0.95, 0)))
			if bezde < 2:
				s.global_position = _gy(Vector3(-24.9 + bezde * 0.9, 0, -8.6 - bezde * 1.6))
				_beze_asil(s, _gy(orta + [Vector3(1.0, 0, 2.3), Vector3(-0.9, 0, 2.4)][bezde]), _gy(orta))
				bezde += 1
			else:
				_cuval_tasi(s, i * 2 + k)


func _beze_asil(s: Person, yer: Vector3, orta: Vector3) -> void:
	await get_tree().create_timer(1.8, false).timeout
	if not is_instance_valid(s) or phase != "storm":
		return
	await Stage.approach(s, yer, 0.0, 3.2, Vector3.ZERO, _ground_y)
	if is_instance_valid(s) and s.has_meta("ipte"):
		_ipe_gec(s)
	elif is_instance_valid(s) and phase == "storm":
		s.set_meta("bos", true)
		_turn(s, orta)
		var v := (s.global_position - orta) * Vector3(1, 0, 1)      # devrilen çadırın kenar ipine asılır, bez uçmasın
		IpCek.kur(s, _gy(orta + v.limit_length(1.0)) + Vector3(0, 0.3, 0), null, {"zemin": _gy})


## Çuvalı kucaklar, mutfağa koşar, boş döner
func _cuval_tasi(s: Person, n: int) -> void:
	var al := _gy(Vector3(-28.9 + (n % 2) * 0.8, 0, -12.2 + (n % 3) * 5.4))
	var koy := _gy(Vector3(-24.6, 0, -9.6 + (n % 3) * 2.6))
	s.global_position = koy
	while is_instance_valid(s) and phase == "storm":
		await Stage.approach(s, al, 0.0, 3.1, Vector3.ZERO, _ground_y)
		if is_instance_valid(s) and s.has_meta("ipte"):
			_ipe_gec(s)
			return
		await get_tree().create_timer(0.5, false).timeout
		if not is_instance_valid(s) or phase != "storm":
			return
		s.carry("sack")
		await Stage.approach(s, koy, 0.0, 2.6, Vector3.ZERO, _ground_y)
		await get_tree().create_timer(0.4, false).timeout
		if is_instance_valid(s):
			_yuk_birak(s)
			if s.has_meta("ipte"):
				_ipe_gec(s)
				return


## Boşta duran en yakın ip (asker ya da oyuncu tutmuyor)
func _bos_ip(p: Vector3) -> int:
	var en := -1
	var u0 := INF
	for i in 3:
		if tent_state[i] == 0 and _tutan[i] == null and _son_ip != i and _yat(p, _rope_peg[i]) < u0:
			u0 = _yat(p, _rope_peg[i])
			en = i
	return en


## Üçüncü yol: çuval taşıyan ya da devrilen beze asılan asker ipe çağrılır; elindeki işi bitirir, koşar, ipe asılır
func _asker_cagir(k: int) -> void:
	var s: Person = groups[k / 2][k % 2]
	var i := _bos_ip(s.global_position)
	if i < 0 or s.has_meta("ipte") or phase != "storm":
		return
	_tutan[i] = s
	s.set_meta("ipte", i)
	player.hand_gesture("show")
	if s.has_meta("bos"):
		s.set_activity("")
		s.emote("nod")
		_ipe_gec(s)
	else:
		s.look_target = player
	_on_focus(player.focus_id)


func _ipe_gec(s: Person) -> void:
	var i: int = s.get_meta("ipte")
	var disa := (_rope_peg[i] - _rope_top[i]) * Vector3(1, 0, 1)
	s.look_target = null
	await Stage.approach(s, _gy(_rope_peg[i] + disa.normalized() * 0.55), 0.0, 3.4, Vector3.ZERO, _ground_y)
	if not is_instance_valid(s):
		return
	if phase != "storm" or tent_state[i] != 0:      # geç kaldı: çadır uçtu ya da oyuncu sardı
		_tutan[i] = null
		s.look_target = tents[i] if tent_state[i] == -1 else null
		return
	_turn(s, _gy(TENTS[i]))
	Audio.sfx_at("ip_ger", s, -3.0, 1.1)
	_tutuldu(i)
	IpCek.kur(s, _rope_top[i], _rope_taut[i], {"r": 0.036, "zemin": _gy})


func _yuk_birak(s: Person) -> void:
	var c := s.drop_carry()
	if c:
		c.queue_free()
	s.set_activity("")


## 24 Mayıs: fırtına ve dolu. Üç çadırın ipleri: her çadır ara ara sert bir esintiyle zorlanır; ipin başında E basılı
## tutulunca bağlanır. Esinti dolduğunda bağlanmamış çadır uçar.
func _storm() -> void:
	await hud.fade_to(1.0, 0.8)
	hud.set_objective("")
	_tepsi_birak(true)      # götürmeyen oyuncu fırtınada ipi elinde çorba tepsisiyle sarıyordu
	_storm_sky()
	_wet_ground()
	_firtina_kisileri()
	await hud.card([[tr("UI_CH24O_STORM"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	rain.emitting = true
	hail.emitting = true
	Audio.sfx("gok", -9.5, 0.81)
	player.global_position = _gy(Vector3(-28.5, 0, -8.0)) + Vector3(0, 0.05, 0)      # arabanın önü: ardındayken ilk ipe koşan kasaya takılıyordu
	player.face(_gy(Vector3(-28.2, 0, -15.0)) + Vector3(0, 1.3, 0))
	# Kadri bağırırken oyuncu serbesttir: karşısındaki çadır devrilir, herkes koşuşturur, üç çadırın ipi boştadır
	phase = "storm"
	_kosanlar()
	Lore.scatter(self, "24o")
	await hud.fade_to(0.0, 0.8)
	day.kadri.emote("point")
	get_tree().create_timer(0.5, false).timeout.connect(_bez[_yikilan].devril)
	hud.soz_akisi([["SPK_KADRI", "D24O_K_STORM"]], {"konusan": day.kadri, "menzil": 40.0, "is": true})      # E ipin işi: sözü geçmesin
	player.frozen = false
	_storm_t = STORM_TIME + 3.0
	for i in 3:
		_gust[i] = -0.33 - i * 0.5     # 12, 16,5 ve 18. saniyede uçar (-4 ile ikinci ve üçüncü çadır hiç uçamıyordu)
	_storm_snd = Audio.loop_at("amb_rain", player, -8.0)
	_update_objective()
	if GameState.autotest:
		_auto_ropes()
	while phase == "storm" and _storm_t > 0.0 and tent_state.count(0) > 0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		_storm_t -= get_process_delta_time()
	phase = "after_storm"
	_ip_birak()
	for i in 3:
		if tent_state[i] == 0:      # bağlanmamış çadır kendiliğinden ayakta kalmaz: son esintide olduğu yere çöker
			tent_state[i] = -2
			_bez[tents[i]].devril()
			_rope_taut[i].visible = false
			_rope_loose[i].visible = false      # ip bezle indi (ucu havada dik duruyordu)
			if _yardim_ip[i]:
				(_yardim_ip[i] as Node3D).visible = false
	for b in _tut_kutu:
		if is_instance_valid(b):
			b.queue_free()
	_tut_kutu.clear()
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_objective("")
	_yagis_diner(4.5)
	var lost := 3 - tent_state.count(1)
	if lost == 2 and tent_state.count(-1) == 0:      # ikisi de çöktü, uçan yok: "ikisi uçtu" denmez
		lost = 3
	# Rüzgâr diner: bezler durulur, ipi tutanlar doğrulur; Kadri konuşurken ortalıkta gezilir
	for i in 3:
		_bez[tents[i]].siddet(0.25 if tent_state[i] != -2 else 0.7)
	if is_instance_valid(_yikilan):
		_bez[_yikilan].siddet(0.4)
	for g: Array in groups:
		for s: Person in g:
			if s.visible:
				if s.activity == "carry":
					_yuk_birak(s)
				if not _tutan.has(s):      # ipi tutan bırakmaz, önce kazığa sarar
					s.set_activity("")
	for i in 3:
		if _tutan[i] != null and tent_state[i] == 1:
			_asker_sarar(i)
	var bekle := 0.0
	while _uctu_soz and bekle < 6.0:      # "Gitti!" bitmeden "ikisi uçtu" başlamaz
		await get_tree().process_frame
		bekle += get_process_delta_time()
	if lost < 3:      # üçü de uçtuysa "ikisi uçtu" denmez; Kadri giden her çadırda zaten bağırdı
		await hud.say_chain([["SPK_KADRI", "D24O_K_LOST_%d" % lost]])
	player.frozen = true


## Dolu önce, yağmur ardından seyrekleşerek diner, sesi onunla kısılır (üçüncü ip bağlanınca hepsi tek karede kesiliyordu)
func _yagis_diner(sn: float) -> void:
	if is_instance_valid(_storm_snd):
		create_tween().tween_property(_storm_snd, "volume_db", -60.0, sn).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE).finished.connect(_storm_snd.queue_free)
	if Stage.fast():
		rain.emitting = false
		hail.emitting = false
		return
	var su := rain.mesh.surface_get_material(0) as ShaderMaterial
	var buz := (hail.mesh as PrimitiveMesh).material as StandardMaterial3D
	var a := buz.albedo_color.a
	var tw := create_tween().set_parallel(true)
	tw.tween_property(buz, "albedo_color:a", 0.0, sn * 0.45)
	tw.tween_method(func(v: float) -> void: su.set_shader_parameter("koyu", v), 0.5, 0.0, sn)
	tw.tween_callback(func() -> void:
		hail.emitting = false
		hail.visible = false
		buz.albedo_color.a = a).set_delay(sn * 0.45)
	await tw.finished
	rain.emitting = false


func _auto_ropes() -> void:
	for i in 3:
		await get_tree().create_timer(0.3, false).timeout
		_tie(i)


func _world_env() -> WorldEnvironment:
	for c in day.get_children():
		if c is WorldEnvironment:
			return c as WorldEnvironment
	return null


func _sky_mat() -> ProceduralSkyMaterial:
	var we := _world_env()
	if we and we.environment and we.environment.sky and we.environment.sky.sky_material is ProceduralSkyMaterial:
		return we.environment.sky.sky_material as ProceduralSkyMaterial
	return null


## Ay ve yıldızlar kapanır (fırtınada bulut, sabahleyin güneş var)
func _night_sky_off() -> void:
	if moon:
		moon.visible = false
	for c in day.get_children():
		if c is MultiMeshInstance3D and c.get_script() != null:
			(c as Node3D).visible = false


## 24 Mayıs fırtınası: kapalı, gri gök ve sis; gece ışıkları (ateş, meşale) kalır
func _storm_sky() -> void:
	_night_sky_off()
	var sm := _sky_mat()
	if sm:
		sm.sky_top_color = Color("4a4f58")
		sm.sky_horizon_color = Color("6a6e76")
		sm.ground_horizon_color = Color("4a4a48")
	var we := _world_env()
	if we:
		we.environment.fog_light_color = Color("5a5e66")
		we.environment.fog_density = 0.02


## 25 Mayıs sabahı: gündüz ortamı (CampDay.make_day benzeri; güneş ayın lambasından alınır, sabah ayı yok)
func _morning_sky() -> void:
	_night_sky_off()
	for t: Node3D in tents:
		_bez[t].bitir()      # ikinci çadır sabahın göğünde de uçuyordu
	if day.world:
		day.world.set_mode("day")      # uzak ordugâhın ateşleri, ışıklı pencereler sabah da yanıyordu
	var sm := _sky_mat()
	if sm:
		sm.sky_top_color = Color("6a94c4")
		sm.sky_horizon_color = Color("d8dee4")
		sm.ground_horizon_color = Color("8a9a7a")
	var we := _world_env()
	if we:
		Look.refresh(we)                         # gece görünümü (lacivert pus, gece ton eğrisi) kalmasın
		we.environment.tonemap_exposure = 0.92
		we.environment.ambient_light_color = Color("c4c8cc")
		we.environment.ambient_light_energy = 0.8
		we.environment.fog_light_color = Color("c8d0d8")
		we.environment.fog_density = 0.002
	if moon:
		var l := moon.light
		l.rotation_degrees = Vector3(-34, 150, 0)
		l.light_color = Color("fff2e0")
		l.light_energy = 1.05
		SkyBody.attach(day, l, false)            # güneş diski (aynı ışığa bağlı)


## İpi çekmek: k (0…1). Çekerken ip çadırın tepesinden Tolga'nın eline gider (k arttıkça gerilir, sarkma azalır);
## bağlanınca (k = 1) kazığa sarılı düğüme. (Eskiden ucu havada, kazığa doğru uzayan düz bir çubuktu.)
func _rope(i: int, k: float) -> void:
	var a: Vector3 = _rope_top[i]
	var r := _rope_taut[i] as MeshInstance3D
	r.visible = k > 0.0
	var b: Vector3
	if _tutan[i] != null and tent_state[i] == 1:      # askerin ellerinde: ipi IpCek çizer
		_rope_loose[i].visible = false
		return
	elif tent_state[i] == 1 or k >= 1.0:
		b = _rope_knot[i].to_global(_rope_knot[i].get_meta("end", Vector3.ZERO))
	else:
		b = _hand_point()
	var sag := lerpf(0.35, 0.04, clampf(k, 0.0, 1.0))
	var yol: Array = []
	if tent_state[i] == 0 and k > 0.0:
		for n in 3:
			(_rope_tur[i][n] as Node3D).visible = k > 0.22 + n * 0.28
	if tent_state[i] == 0 and k > 0.22:      # ilk turdan sonra ip kazığın belinden geçip ellere gelir
		yol = Stage.sag_points(a, _stakes[i].to_global(Vector3(0, 0.2, 0)), sag, 7)
		yol.append(b)
	else:
		yol = Stage.sag_points(a, b, sag, 8)
	var pts: Array = []
	for p: Vector3 in yol:
		pts.append(to_local(p))
	Stage.rope_to(r, pts)
	_rope_loose[i].visible = k <= 0.0


## Tolga'nın ipi tutan eli (görünen el; yoksa kameranın sağ altı)
func _hand_point() -> Vector3:
	# Görünen sağ elin avucu (kameranın sağ altı; tur 2: player.hand düğümü görünen elden ayrı yerdeydi, ip ekranın sol
	# altından çıkıyordu)
	if _iki_el and player.rig and player.rig.socket:
		return player.rig.socket.global_position + player.camera.global_transform.basis.y * 0.03
	return player.camera.global_transform * Vector3(0.1, -0.1, -0.5)


## İki el ipin ucunda durur, asıldıkça geri gelir (yumruk ipin yanında boş duruyordu)
func _ip_eller(i: int) -> void:
	_iki_el = true
	var d := player.camera.to_local(_stakes[i].to_global(Vector3(0, 0.2, 0)))
	d = d / maxf(d.length(), 0.01)
	var cek := 0.5 + 0.5 * sin(_t * 7.0)
	var orta := Vector3(-0.01 + 0.05 * sin(_t * 3.5), -0.25 - 0.03 * cek, -0.54 + 0.09 * cek)
	player.hold_both(orta - d * 0.11 + Vector3(-0.04, 0, 0), orta + d * 0.11 + Vector3(0.04, 0, 0))


func _ip_birak() -> void:
	if _iki_el:
		_iki_el = false
		player.release_both()


## Gevşek ipin noktaları (loose düğümünün yerelinde): tepeden yere iner, yerde kazığa doğru kıvrılır; w rüzgâr salınımı
func _loose_rope_pts(i: int, w: float) -> void:
	var loose := _rope_loose[i]
	var top: Vector3 = _rope_top[i]
	var peg: Vector3 = _rope_peg[i] - Vector3(0, 0.5, 0)
	var d := Vector3(peg.x - top.x, 0, peg.z - top.z)
	var side := Vector3(-d.z, 0, d.x).normalized()
	var pts: Array = []
	for k in 9:
		var t := float(k) / 8.0
		var g := top.lerp(peg, t * 0.8)
		var gy := _gy(g).y + 0.03
		var y := lerpf(top.y, gy, smoothstep(0.0, 0.45, t))
		var swing := sin(t * 7.0 + w) * 0.18 * t + w * 0.0
		pts.append(loose.to_local(Vector3(g.x, y, g.z) + side * swing))
	Stage.rope_to(loose.get_node("Rope") as MeshInstance3D, pts)


func _tie(i: int) -> void:
	if tent_state[i] != 0:
		return
	_tutan[i] = null
	_tutuldu(i)
	_rope_knot[i].visible = true
	for tr_: Node3D in _rope_tur[i]:
		tr_.visible = false
	_ip_birak()
	# Kazık yere çakılır
	var tw := create_tween()
	tw.tween_property(_stakes[i], "position:y", _stakes[i].position.y - 0.18, 0.25).set_trans(Tween.TRANS_BACK)
	Audio.sfx("tokmak", -7.0, 0.96)
	Audio.sfx("tokmak", -14.0, 1.14)


## Rüzgâr dindi: ipi elinde tutan asker onu kazığa sarar, doğrulur
func _asker_sarar(i: int) -> void:
	var s: Person = _tutan[i]
	await get_tree().create_timer(1.0 + 0.5 * i, false).timeout
	if not is_instance_valid(s) or _tutan[i] != s:
		return
	s.set_activity("")
	_tutan[i] = null
	_rope(i, 1.0)
	_rope_knot[i].visible = true
	Audio.sfx_at("tokmak", _stakes[i], -9.0, 1.05)
	await Stage.reach(s, _stakes[i].to_global(Vector3(0, 0.12, 0)), 0.7)
	if is_instance_valid(s):
		s.look_target = player


## Çadır kurtuldu (kazığa sarıldı, bantlandı ya da bir asker asıldı)
func _tutuldu(i: int) -> void:
	tent_state[i] = 1
	_gust[i] = 0.0
	_bez[tents[i]].siddet(0.45)
	_rope(i, 1.0)
	hud.bark("SPK_TOLGA", "D24O_T_TIED_%d" % (tent_state.count(1)), 2.0)
	_update_objective()
	_on_focus(player.focus_id)


func _fly(i: int) -> void:
	tent_state[i] = -1
	var t := tents[i]
	# İp kopar, bez şişip rüzgâra yatar, döne döne yükselip surlara doğru gider; altındaki erzak yağmurda kalır
	_bez[t].ucur(_rope_top[i])
	_rope_taut[i].visible = false
	_rope_loose[i].visible = false
	_uctu_de()
	if _yardim_ip[i]:
		(_yardim_ip[i] as Node3D).visible = false
	if _yardim[i]:      # ip elinden kaçtı: uçan çadırın ardından bakar
		(_yardim[i] as Person).set_activity("")
	_ucana_bak(t, _yardim[i])
	_update_objective()
	_on_focus(player.focus_id)


## Kadri'nin "Gitti!" sözü: ikinci çadır peş peşe uçarsa söz sıraya girmez ("İkisi uçtu"dan sonra yeniden söyleniyordu)
func _uctu_de() -> void:
	if _uctu_soz:
		return
	_uctu_soz = true
	await hud.bark("SPK_KADRI", "D24O_K_FLY", 2.5)
	_uctu_soz = false


## Kadri, ipi kaçıran asker ve yakında duranlar başını çevirip uçan çadırı izler
func _ucana_bak(t: Node3D, elinden: Person) -> void:
	var k := day.kadri
	var bakan: Array = []
	if is_instance_valid(k):
		bakan.append(k)
	if elinden:
		bakan.append(elinden)
	for n in day.find_children("*", "Person", true, false):
		var p := n as Person
		if p != null and p != k and p.visible and p.activity == "" and p.look_target == null and _yat(p.global_position, t.global_position) < 22.0 and bakan.size() < 8:
			bakan.append(p)
	RUZGAR_BEZI.baksinlar(bakan, t, 5.3, [elinden, k], {k: player})


## Açık dünya yolu bu sonuçla oyuncuyu bu sabahta serbest bırakacaksa sabah boyanmış gece olmaz: meşaleler söner, dünya gündüze
## döner, ateş başları yanar, güneş surların üstündedir. Yol kapalıyken bugünkü sabah.
func _yol_sabahi() -> bool:
	if not YOL.satir_var(scene_file_path, "24O.1" if calmed.count(true) == 3 else "24O.2"):
		return false
	moon = null
	day.gunduz(true)
	day.sabah()
	return true


## Görev bitti, oyuncu serbest: ordugâhın yan işleri açılır
func _yolda_serbest(_m: Node) -> void:
	if not (YOL.satir().get("icerik", []) as Array).is_empty():
		day.serbest_ac(self)


## Sabah: Kadri tezgâhında, bir ateşin iki askeri ellerinde kâse çorba sırasında; ötekiler nöbette (sahnede yok)
func _sabah_kisileri() -> void:
	var k := day.kadri
	if is_instance_valid(k) and not _kadri_ilk.is_empty():
		k.release_item()
		k.global_position = _kadri_ilk[0]
		k.set_activity("")
		_cadir_say(k)
	for i in 3:
		if _tutan[i] != null and tent_state[i] == 1:      # askerin tuttuğu ip fırtınadan sonra kazığa sarılmıştır
			(_tutan[i] as Person).set_activity("")
			_tutan[i] = null
			_rope(i, 1.0)
			_rope_knot[i].visible = true
		if _yardim[i]:
			(_yardim[i] as Person).set_activity("")
			(_yardim[i] as Person).visible = false
			(_yardim[i] as Person).process_mode = Node.PROCESS_MODE_DISABLED
		if _yardim_ip[i]:
			(_yardim_ip[i] as Node3D).visible = false
	for n in 2:
		var s: Person = groups[1][n]
		s.visible = true
		s.process_mode = Node.PROCESS_MODE_INHERIT
		_eli_bos(s)
		s.set_activity("")
		s.look_target = null
		s.global_position = _gy(CampDay.KADRI_FRONT + Vector3(2.6 + 1.0 * n, 0, 0.7 + 0.5 * n))
		s.face_toward(k.global_position)
		var kase := Node3D.new()
		EsyaModel.k38_el(kase, "corba_kasesi")
		KASE.kur(s, kase)
		_icsin(s, 3)


## "Bir aşçı çadır sayıyor": Kadri tezgâhın başında batıdaki çadırlara dönük, birini gösterir, ötekine geçer
func _cadir_say(k: Person) -> void:
	k.look_target = null
	var i := 0
	while is_instance_valid(k) and phase == "sabah":
		k.face_toward(_gy(TENTS[i % 3]) + Vector3(0, 1.5, 0))
		await k.emote("point")
		await get_tree().create_timer(0.7, false).timeout
		i += 1
	if is_instance_valid(k) and not _kadri_ilk.is_empty():
		k.rotation.y = _kadri_ilk[1]
		k.set_activity(_kadri_ilk[2])


func _ending() -> void:
	await hud.fade_to(1.0, 0.8)
	if not _yol_sabahi():
		_morning_sky()
	await hud.card([[tr("UI_CH24O_AFTER"), 26, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	phase = "sabah"
	_sabah_kisileri()
	player.global_position = _gy(CampDay.KADRI_FRONT + Vector3(0.8, 0, 2.0)) + Vector3(0, 0.05, 0)
	player.face(day.kadri.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	player.frozen = false      # son sözler sabah ordugâhında gezerken (17 sn donuk dinleniyordu)
	await hud.say_chain([["SPK_KADRI", "D24O_K_END"], ["SPK_TOLGA", "D24O_T_END"], ["SPK_NIHAT", "D24O_N_END"]])
	player.frozen = true
	phase = "bitti"
	_outcome = "24O.1" if calmed.count(true) == 3 else "24O.2"
	Siege.record(24, _photo, "SIEGE_NOTE_24O_%s" % _outcome.split(".")[1])


func _process(delta: float) -> void:
	_t += delta
	if phase == "storm":
		var worst := 0.0
		for i in 3:
			var t := tents[i]
			if tent_state[i] == 0:
				_loose_rope_pts(i, sin(_t * 3.5 + i * 2.0) * 1.6)
				_gust[i] += delta / (GUST_YARDIM if _yardim[i] else GUST_SN)
				_bez[t].siddet(0.8 + 1.4 * clampf(_gust[i], 0.0, 1.0))
				t.rotation.z = sin(_t * 6.0 + i) * 0.06 * (1.0 + clampf(_gust[i], 0.0, 1.0) * 2.0)
				worst = maxf(worst, _gust[i])
				if _gust[i] >= 1.0:
					_fly(i)
			elif tent_state[i] == 1:
				t.rotation.z = sin(_t * 6.0 + i) * 0.02
				_rope(i, 1.0)
		hud.set_chase(tr("UI_CH24O_WIND"), clampf(worst, 0.0, 1.0))
		var id := player.focus_id
		var tutulan := int(id.trim_prefix("rope_")) if id.begins_with("rope_") and Input.is_action_pressed("interact") else -1
		if _son_ip >= 0 and _son_ip != tutulan:
			if tent_state[_son_ip] == 0:      # bırakılan ip gevşer, istem geri gelir (gergin ip havada asılı kalıyordu)
				_rope(_son_ip, 0.0)
				for tr_: Node3D in _rope_tur[_son_ip]:
					tr_.visible = false
			_ip_birak()
			_on_focus(id)
		_son_ip = tutulan
		if tutulan >= 0:
			var k := tutulan
			if tent_state[k] == 0:
				_ip_eller(k)
				if _tent_hold[k] == 0.0 or fmod(_tent_hold[k], 0.7) < delta:
					Audio.sfx("ip_ger", -4.5, randf_range(1.07, 1.18))    # ip gerilir
				_tent_hold[k] += delta
				_gust[k] = maxf(0.0, _gust[k] - delta * 0.3)
				_rope(k, _tent_hold[k] / HOLD_TIME)
				hud.set_prompt(tr("UI_CH24O_TYING") + "  %d%%" % int(100.0 * _tent_hold[k] / HOLD_TIME))
				if _tent_hold[k] >= HOLD_TIME:
					_tie(k)


## Fırtınada çantadaki bant: çadırın ipini sarar, E basılı tutmaya gerek kalmaz (bandın üç şarjı üç çadıra yeter).
func _on_item(target: String, item: String) -> bool:
	if phase == "storm" and target.begins_with("rope_") and item == "tape":
		var k := int(target.trim_prefix("rope_"))
		if tent_state[k] == 0 and GameState.spend("tape", "tent_24o"):
			Audio.sfx("bant", 0.5, 0.90)
			_tie(k)
			return true
	return false


## Fırtınada zemin ıslanır: çadırların çevresinde koyu çamur yamaları ve parlak su birikintileri (eskiden
## dolu yağarken zemin kupkuruydu). Fırtına sonrası sabah da ıslak kalır.
func _wet_ground() -> void:
	var area := Rect2(-41.0, -19.0, 18.0, 27.0)
	Nature.ground_detail(self, area, "camp_mud", 0.22, 2431, _ground_y)
	Nature.ground_detail(self, area, "grease", 0.05, 2432, _ground_y)
	Nature.ground_detail(self, area, "footprint", 0.12, 2433, _ground_y)
	# Mutfağın önü de ıslak: sabah sözleri orada geçer, fırtınadan hiçbir iz yoktu
	Nature.ground_detail(self, Rect2(-18.0, -6.0, 11.0, 9.0), "camp_mud", 0.2, 2435, _ground_y)
	for q: Vector3 in [Vector3(-10.6, 0, -3.2), Vector3(-14.9, 0, -3.6), Vector3(-12.9, 0, -4.3), Vector3(-8.7, 0, -5.4)]:
		if _yat(q, FIRES[0]) > 1.6:
			Vfx.wet_mark(self, _gy(q) + Vector3(0, 0.02, 0), q.x * 3.0, false, 9999.0, 1.7, true)
	# Parlak ince su birikintileri (Tolga'nın baktığı yerde, çadırla arası)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2434
	for k in 9:
		var p := _gy(Vector3(rng.randf_range(-32.5, -27.0), 0, rng.randf_range(-12.0, -6.5)))
		if Vector2(p.x - TENTS[0].x, p.z - TENTS[0].z).length() < 2.2:
			continue
		Vfx.wet_mark(self, p + Vector3(0, 0.02, 0), rng.randf() * TAU, false, 9999.0, rng.randf_range(1.6, 2.8), true)


## Tolga konuşacağı kişinin karşısına yürür (eşya elden ele geçsin; 1 m'ye). Ateşin çevresinde başkaları da oturur, ayakta
## ısınır: eskiden ayaktaki adamın yüzünün içinden geçiliyordu. Askerin çevresindeki yerler ve oraya giden yollar (doğru;
## herkesin dışından sağdan ve soldan dolanan) denenir, kimseye ve aleve değmeyen en kısası yürünür.
func _step_to(s: Node3D) -> void:
	var goz := 0.8 if s is Person and (s as Person).activity == "sit_ground" else 1.45
	var ates: Vector3 = FIRES[0]
	for f: Vector3 in FIRES:
		if _yat(f, s.global_position) < _yat(ates, s.global_position):
			ates = f
	var kisiler: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group("persons"):
		var k := n as Node3D
		if k and k != s and k.is_visible_in_tree() and _yat(k.global_position, ates) < 5.0:
			kisiler.append(k.global_position)
	var p0 := player.global_position
	var en_iyi: Array = []
	var en_az := INF
	for i in 12:
		var a := i * TAU / 12.0
		var yer := s.global_position + Vector3(sin(a), 0, cos(a)) * 1.1
		for yon in 3:
			var yol := [p0, yer] if yon == 0 else _dolan(ates, p0, yer, 1.0 if yon == 1 else -1.0)
			var boy := 0.0
			for q in yol.size() - 1:
				var u: Vector3 = yol[q]
				var v: Vector3 = yol[q + 1]
				var d := _yat(u, v)
				boy += d
				for m in maxi(1, ceili(d / 0.25)):
					var w := u.lerp(v, (m + 1.0) / maxf(1.0, ceilf(d / 0.25)))
					if _yat(w, ates) < 1.25:
						boy += 3.0
					for k in kisiler:
						if _yat(w, k) < 0.75 and _yat(w, k) < _yat(p0, k):
							boy += 3.0
			if boy < en_az:
				en_az = boy
				en_iyi = yol
	for q in range(1, en_iyi.size()):
		var u := player.global_position
		var v: Vector3 = en_iyi[q]
		var d := _yat(u, v)
		if d < 0.1:
			continue
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			player.global_position = _gy(u.lerp(v, k)) + Vector3(0, 0.05, 0)
			player.face(s.global_position + Vector3(0, goz, 0)), 0.0, 1.0, 0.02 if Handover.instant() else d / 2.8)
		await tw.finished
	player.face(s.global_position + Vector3(0, goz, 0))
	_don(s, player.global_position)      # kâseyi yüzü Tolga'ya dönük alır


static func _yat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Ateş başındakilerin dışından (3,2 m) dolanan yol
func _dolan(ates: Vector3, a: Vector3, b: Vector3, yon: float) -> Array:
	var a0 := atan2(a.x - ates.x, a.z - ates.z)
	var a1 := atan2(b.x - ates.x, b.z - ates.z)
	var fark := fposmod((a1 - a0) * yon, TAU) * yon
	var n := maxi(1, ceili(absf(fark) / 0.35))
	var yol: Array = [a]
	for k in n + 1:
		var c := a0 + fark * k / n
		yol.append(Vector3(ates.x + sin(c) * 3.2, a.y, ates.z + cos(c) * 3.2))
	yol.append(b)
	return yol


func _on_focus(id: String) -> void:
	if phase == "calm" and id.begins_with("fire_") and not calmed[int(id.trim_prefix("fire_"))]:
		hud.set_prompt(tr("UI_PROMPT24O_TALK"))
	elif id == "servis" and phase == "kase" and _kase_dolu < 3:
		hud.set_prompt(tr("UI_PROMPT24O_BOWL"))
	elif id == "servis" and phase == "tepsi":
		hud.set_prompt(tr("UI_PROMPT24O_TRAY"))
	elif phase == "storm" and id.begins_with("rope_") and tent_state[int(id.trim_prefix("rope_"))] == 0:
		var bant := GameState.bag.find("tape") + 1      # çantada bant varsa kısa yolu da yazar (çalışıyordu, bilinmiyordu)
		var t := GameState.tr_pad("UI_PROMPT24O_BANT") if bant > 0 and GameState.has_item("tape") else tr("UI_PROMPT24O_ROPE")
		hud.set_prompt(t % bant if "%d" in t else t)
	elif phase == "storm" and id.begins_with("tut_") and not (groups[int(id.trim_prefix("tut_")) / 2][int(id.trim_prefix("tut_")) % 2] as Person).has_meta("ipte") \
			and _bos_ip(player.global_position) >= 0:
		hud.set_prompt(tr("UI_PROMPT24O_TUT"))
	else:
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if phase == "calm" and id.begins_with("fire_") and not player.frozen:
		_talk(int(id.trim_prefix("fire_")))
	elif phase == "storm" and id.begins_with("tut_") and not player.frozen:
		_asker_cagir(int(id.trim_prefix("tut_")))
	elif id == "servis" and not player.frozen:
		if phase == "kase":
			_kase_doldur()
		elif phase == "tepsi":
			_tepsi_alindi = true


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	_yan_isler(true)
	GameState.set_outcome(24, _outcome)
	await Siege.show_page(hud, 24)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	if YOL.dugum():
		YOL.dugum().serbest.connect(_yolda_serbest, CONNECT_ONE_SHOT)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(24)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW24O_TITLE")
	c.nodes = [
		{"id": "moon", "key": "FLOW24O_MOON", "pos": Vector2(0.5, 0.12)},
		{"id": "24O.1", "key": "FLOW_24O_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "24O.2", "key": "FLOW_24O_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "storm", "key": "FLOW24O_STORM", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["moon", "24O.1"], ["moon", "24O.2"], ["24O.1", "storm"], ["24O.2", "storm"]]
	for k in ["moon", _outcome, "storm"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH24O_STATS") % [calmed.count(true), tent_state.count(1), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "24O.1", "late": "24O.2", "thermos": "24O.1", "tea": "24O.1"}.get(v, "24O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("24", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and tent_state.count(1) == 3
	# Kadri'deki termos bir ateşi kendisi sakinleştirir; çantadaki termos her ateşte bir bardak verir (üç bardak, biter)
	if kadri_fire != (v == "thermos") or (v == "tea" and (tea_cups != 3 or GameState.has_item("thermos"))):
		printerr("AUTOTEST: Kadri'nin ateşi=%s çay=%d" % [kadri_fire, tea_cups])
		ok = false
	if _menu_line != (v == "menu") or _eclipse_again != (v == "eclipse"):
		printerr("AUTOTEST: ziyafet çorbası=%s ikinci tutulma=%s" % [_menu_line, _eclipse_again])
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=24o variant=%s outcome=%s calmed=%d kadri=%s tea=%d menu=%s eclipse=%s" % ["PASS" if ok else "FAIL", v, _outcome,
		calmed.count(true), kadri_fire, tea_cups, _menu_line, _eclipse_again])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot_png(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


## ASCI 44: ay kararırken ateş başındakiler oturup ateşe bakmayı sürdürüyordu; ayağa kalkar, göğe bakar, biri parmağıyla
## gösterir. Fotoğraftan sonra yerlerine otururlar (kâse dağıtımı eskisi gibi oturanlarla).
func _goge_bakanlar(ac: bool) -> void:
	if Scenery.HALK0 or moon == null:
		return
	for i in groups.size():
		for k in (groups[i] as Array).size():
			var s: Person = groups[i][k]
			# Ayağa kalkan, kütükle alevin arasında kalıp ateşi örtüyordu (kör oylama 3): ateşin yanına, kütüğün dışına çıkar
			var arka: float = [PI * 0.5, 0.0, PI * 0.75][i]
			var a: float = arka + ([-0.72, 2.4][k] if ac else (1.32 if k == 1 else -1.32))
			s.position = _gy((FIRES[i] as Vector3) + Vector3(cos(a), 0, sin(a)) * ([2.35, 2.05][k] if ac else 1.3))
			if ac:
				var d := (moon.global_position - s.global_position) * Vector3(1, 0, 1)
				_turn(s, s.position + d.normalized() * 5.0)
				s.set_activity(["goge_bak", "goge_isaret", "goge_siper"][(i * 2 + k) % 3])
				if i == 1 and k == 1:      # "Ay kararırsa kuyuya taş at. Taş çok ama": yerde taş arar
					_turn(s, s.position + Vector3(-1.0, 0, -0.6))
					s.set_activity("read_ground")
			else:
				_turn(s, FIRES[i])
				s.set_activity("sit_ground")


func _ay_gorunur(p: Vector3) -> bool:
	var eye := p + Vector3(0, 1.6, 0)
	var q := PhysicsRayQueryParameters3D.create(eye, eye + (moon.global_position - eye).normalized() * 60.0)
	q.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty() and not _roof_between(eye)


## Oyuncu ayı bulunduğu yerden görüyorsa yerinde kalır; görmüyorsa en yakın açık yere yürür (tek karede ışınlanıyordu)
func _clear_moon_view() -> void:
	var simdi := player.global_position
	if not GameState.autotest and _ay_gorunur(simdi) and simdi.distance_to(day.kadri.global_position) < 14.0:
		return
	for off: Vector3 in [Vector3(0.8, 0, 2.0), Vector3(0.8, 0, 4.5), Vector3(2.5, 0, 5.5), Vector3(-1.5, 0, 5.5), Vector3(0.5, 0, 7.5), Vector3(3.5, 0, 8.5)]:
		var p := _gy(CampDay.KADRI_FRONT + off) + Vector3(0, 0.05, 0)
		if not _ay_gorunur(p):
			continue
		if simdi.distance_to(p) > 16.0 and not GameState.autotest:      # çok uzaklaşmış: kısa karartma
			await hud.fade_to(1.0, 0.3)
			player.global_position = p
			player.face(moon.global_position)
			await hud.fade_to(0.0, 0.4)
		else:
			await Stage.walk_player(player, p, 0.0, moon.global_position, 6.0)
			if GameState.autotest:
				player.global_position = p
		return


## Tente, çadır gibi çarpışmasız örtüler de görüşü kapatır: göz ile ay arasında görünür mesh var mı (kaba AABB denetimi)
func _roof_between(eye: Vector3) -> bool:
	var dir := (moon.global_position - eye).normalized()
	for n in day.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if not m.is_visible_in_tree():
			continue
		var bb := m.global_transform * m.get_aabb()
		# Birleşik (baked) dolgu meshleri bütün ordugâhı kapsar: yalnız tek parça, yakın örtüler sayılır
		if bb.size.length() < 1.5 or bb.size.length() > 16.0 or bb.get_center().distance_to(eye) > 12.0:
			continue
		if bb.grow(0.05).intersects_segment(eye, eye + dir * 12.0):
			return true
	return false


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	if moon:
		moon.eclipse(true, 0.1)
	player.global_position = _gy(FIRES[0] as Vector3 + Vector3(2.6, 0, 2.4)) + Vector3(0, 0.05, 0)
	await get_tree().create_timer(0.8, false).timeout
	player.face(_gy(FIRES[0]) + Vector3(0, 0.8, 0))
	phase = "calm"
	_update_objective()
	await _shot_png("c24o_01_fire.png")
	player.global_position = _gy(Vector3(-27.5, 0, -5.5)) + Vector3(0, 0.05, 0)
	player.face(_gy(TENTS[0]) + Vector3(0, 1.5, 0))
	phase = "storm"
	rain.emitting = true
	hail.emitting = true
	_tie(1)
	_rope(0, 0.6)
	_update_objective()
	await get_tree().create_timer(1.0, false).timeout
	await _shot_png("c24o_02_storm.png")
	phase = "shots"
	rain.emitting = false
	hail.emitting = false
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = _gy(FIRES[0] as Vector3 + Vector3(4.0, 0, 4.0)) + Vector3(0, 1.2, 0)
	cv.look_at(_gy(FIRES[0]) + Vector3(0, 3.5, 0), Vector3.UP)
	cv.fov = 70.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c24o_cover.png")
	get_tree().quit()
