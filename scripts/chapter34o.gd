extends Node3D
## Bölüm 34 (yalnız Osmanlı tarafı) — Tuncun Sesi (Tolga · Ocak 1453, Edirne). docs/OTTOMAN_NEW_A.md §2.
##
##   1a. Kalıbı kır: tokmakla kil gömleğe 8 darbe (işaret yeşildeyken E); kırmızıda tunca değer → çentik. 40 sn.
##   1b. Çıkrık: Tolga arkadaki, ustabaşı öndeki çıkrıkta; yeşilde Space bir çevirme. Namlunun eğimi (denge ibresi):
##       ustabaşı ara sıra soluklanır (önüne geçme) ya da hızlanır. Kırmızıda 1 sn → zincir kayar. Her 3 iyi
##       çevirmede mandal (E, 1,5 sn) yoksa tambur geri boşalır. 3,2 m'de kızak sürülür, namlu iner. 90 sn.
##   2.  Gülle oluğu: sekiz gülle; E kabul, F geri. Biri büyük (çembere takılır), biri çatlak (yalnız yakından).
##       Dördüncü gülle takozu atlar ve yamaçtan ateşe yuvarlanır: önüne geç, E ile takozu at.
##   3.  Tellal ve kızaklar: tehlike alanındaki dört yetişkini (E) ve kızaklı iki çocuğu (yamaç dibinde E) ipin
##       arkasına al. Buzda denge (A/D). 90 sn.
##   4.  Deneme atışı: barut, tapa, makara (E basılı), tokmak, nişan. Ateş almaz: duman bitene kadar 4 m içine girme
##       (girersen falya öksürür). Sonra falyaya taze barut (E basılı 2 sn) ve 4 sn'de ipin arkasına. Tespit: Sultan.
##   34O.1 gülle direğin 25 m içine · 34O.2 kısa
##   --autotest[=bad]   (varsayılan 34O.1)

const BREAK_TIME := 40.0
const BREAK_HITS := 8
const CRANK_TIME := 90.0
const STEP_UP := 0.13
const BALLS := 8
const BALL_WAIT := 5.0
const BALL_GELIS := 25.0      # oyuncu bu gülleye hiç yaklaşmazsa bekleme bu kadar sonra yine de işler
const CROWD_TIME := 90.0
const HIT_DIST := 25.0
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const OnunuAc := preload("res://scripts/level/onunu_ac.gd")
const CarkTut := preload("res://scripts/player/cark_tut.gd")      # iki elle kollu çark (ortak parça)
const Savrul := preload("res://scripts/level/savrul.gd")
const KalanSn := preload("res://scripts/ui/kalan_sn.gd")
const DISARI_T := 60.0          # kalıbı kırmaya inmeyen oyuncuyu bu kadar bekler, sonra işçiler bitirir

var level: EdirneYard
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

var urban: Person
var foreman: Person
var mason: Person
var herald: Person
var drummer: Person
var fatih: Person
var _workers: Array[Person] = []
var _fire_men: Array[Person] = []
var _itici: Person               # oluğun başında gülleyi salan kalfa
var _isci_merdiven: Ladder

# skor
var nicks := 0
var slips := 0
var calls_ok := 0
var runaway_stopped := 0
var crowd_saved := 0
var _isci_n := -1
var jam := false
var cracked_passed := false
var sparks := 0
var blasted := false
var hit := false


func _ready() -> void:
	GameState.snapshot(34)
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	# yayma P4 (3. tur): alçak kış güneşinde kameradaki ellerin (kumanda, tokmak) gölgesi karda el biçimli gri leke
	# bırakıyordu: kameraya bağlı her şey gölge düşürmez (eşya değişince de, saniyede bir yeniden uygulanır)
	var shade_t := Timer.new()
	shade_t.wait_time = 1.0
	shade_t.autostart = true
	shade_t.timeout.connect(_no_hand_shadow)
	add_child(shade_t)
	_no_hand_shadow.call_deferred()
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	meter.sound = ""                     # karada: kürek ve su sesi değil, işin kendi sesi çalar
	hud.add_child(meter)
	meter.stroke.connect(_on_stroke)
	balance = BalanceMeter.new()
	balance.visible = false
	hud.add_child(balance)
	balance.place_bottom()
	drill = GunDrill.new()
	hud.add_child(drill)
	level = EdirneYard.new()
	add_child(level)
	_build_people()
	if GameState.autotest:
		Engine.time_scale = 3.0
		# Ustabaşının acelesi rastgele: testte sabit tohum (kimi koşuda zincir kayıp 34O.1 düşüyordu)
		if GameState.autotest_variant != "bad":      # =bad yolu kaymayı rastgele aceleyle üretir (ayrıca kararsız)
			seed(3417)
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _variant() -> String:
	return GameState.autotest_variant if GameState.autotest else ""


func _no_hand_shadow() -> void:
	if player and player.camera:
		for g in player.camera.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _gy(p: Vector3) -> Vector3:
	return Vector3(p.x, level.floor_y(p.x, p.z) if level else EdirneYard.ground_y(p.x, p.z), p.z)


func _worker(coat: Color, hat := "bork") -> Person:
	var w := Person.new({"coat": coat, "pants": Color("e8e0d0"), "hat": hat, "mustache": true, "skin": Color("c89070")})
	# Karda çalışan herkes aynı ince gömlekli adamdı: paltolu usta, kalfa ve ocakta terleyen işçi karışık
	_isci_n += 1
	w.set_meta("gderi_tip", ["osm_deveci", "osm_esnaf", "osm_azap"][_isci_n % 3])      # osm_isci karda yalınayak çarıklıydı
	w.set_meta("no_talk", true)
	add_child(w)
	return w


func _build_people() -> void:
	urban = Person.new({"coat": Color("4a3a2a"), "pants": Color("3a2a22"), "hat": "kalpak", "beard": true, "mustache": true, "hair": Color("6a5040"), "face": "urban"})
	urban.set_meta("spk", "SPK_URBAN")
	add_child(urban)
	urban.position = _gy(Vector3(-3.4, 0, -3.0))
	urban.look_target = player
	foreman = _worker(Color("6a4a3a"), "turban")
	foreman.set_meta("spk", "SPK_SOLDIER")
	foreman.position = _gy(EdirneYard.WIND_FRONT + Vector3(1.4, 0, 0))
	foreman.rotation.y = -PI * 0.5
	# Kalıbın öbür yanında, çukurun dibinde tokmakla vuran iki işçi (kenarda durup 4 m aşağıdaki kile vuruyor gibiydiler)
	_isci_merdiven = Ladder.new((-EdirneYard.PIT_Y + 0.95) / cos(deg_to_rad(12.0)), 12.0, EdirneYard.C_WOOD.lightened(0.06))
	_isci_merdiven.position = Vector3(1.4, EdirneYard.PIT_Y + 0.05, EdirneYard.PIT_HZ - 0.36 + EdirneYard.PIT_Y * tan(deg_to_rad(12.0)))
	_isci_merdiven.rotation.y = PI
	_isci_merdiven.inilir = true
	level.add_child(_isci_merdiven)
	for k in 2:
		var w := _worker(Color("7a6a50") if k == 0 else Color("8a6a4a"))
		w.position = _gy(Vector3(1.42, 0, -1.9 + k * 3.8))
		w.rotation.y = -PI * 0.5
		w.set_activity("hammer")
		w.give_tool("mallet")          # yayma P4: tokmak pozunda eli boştu
		_workers.append(w)
	mason = Person.new({"coat": Color("8a7a60"), "pants": Color("e8e0d0"), "hat": "turban", "beard": true, "hair": Color("b8b4a8"), "skin": Color("c89070")})
	mason.set_meta("gderi_tip", "osm_esnaf")      # G25b: kadro modeli tipi (karda çizme)
	mason.set_meta("spk", "SPK_MASON")
	add_child(mason)
	mason.position = _gy(EdirneYard.CHUTE_TOP + Vector3(1.6, 0, -1.4))
	mason.rotation.y = -PI * 0.5          # tezgâhtaki gülleye dönük (boşluğa vuruyordu)
	mason.set_activity("hammer")
	mason.give_tool("hammer")         # yayma P4: çekiç pozunda eli boştu
	mason.is_hedefi(level.is_gulle + Vector3(0.2, 0.2, 0.0))
	# Oluğun başında kalfa: elinde manivela, sıradaki gülleyi salar (gülleler kendiliğinden yuvarlanıyordu)
	_itici = _worker(Color("6a5a48"), "turban")
	_itici.position = _gy(EdirneYard.CHUTE_TOP + Vector3(-0.95, 0, -0.55))
	_itici.rotation.y = PI * 0.5
	_itici.give_tool("handspike")
	_olcu_masasi()
	_saha_halki()
	_tellal_kur()
	# Ateş başındaki işçiler (oturur)
	for k in 3:
		var a := -0.8 + k * 0.8
		var w := _worker(Color("5a4a3a"))
		w.position = _gy(EdirneYard.FIRE + Vector3(sin(a) * 1.6, 0, -cos(a) * 1.6))
		w.look_at(Vector3(EdirneYard.FIRE.x, w.position.y, EdirneYard.FIRE.z), Vector3.UP, true)
		w.set_activity("sit_ground")
		_fire_men.append(w)
	# İpin arkasında uzak kalabalık (Edirneliler)
	var items: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3410
	var coats := [Color("6a4a3a"), Color("4a5a6a"), Color("8a6a4a"), Color("5a3a3a"), Color("6a6a5a"), Color("3a4a3a")]
	for i in 70:
		var p := Vector3(rng.randf_range(-14.0, 22.0), 0, rng.randf_range(-19.0, -11.5))
		if p.distance_to(EdirneYard.SULTAN_SPOT) < 6.0 or (p.x > 9.0 and p.z < -12.0):
			continue
		p = _gy(p)
		# ASCI 44: yetmiş kişi aynı duruşta dikiliyordu: siper edip bakan, yanındakine anlatan, dinleyen, gösteren
		var pz: String = "" if Scenery.HALK0 else ["goge_siper", "sohbet_el", "sohbet_dinle", "", "sohbet_gul", "goge_isaret"][i % 6]
		var dn := rng.randf_range(-0.4, 0.4)
		if pz.begins_with("sohbet"):
			dn += 0.8 if pz == "sohbet_el" else -0.8
		items.append([Transform3D(Basis(Vector3.UP, dn), p),
			# Karda ince gömlekle duran iki tip vardı: paltolu esnaf, hoca, kervancı, kadın, kalpaklı
			{"side": "C", "coat": coats[i % coats.size()], "hat": ["turban", "bork", "scarf"][i % 3], "pose": pz,
				"tip": ["osm_esnaf", "osm_kadin", "osm_deveci", "osm_ulema", "osm_kalpak", "osm_esnaf", "osm_deveci"][i % 7]}])
	# yayma P4: kalabalık blok hâlinde kımıltısızdı; aralıklı jest, baş çevirme
	Crowd.idle_vary(Crowd.place(self, items, true, true))    # içlerinden geçilmesin


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH34O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH34O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.global_position = _gy(Vector3(-EdirneYard.PIT_HX - 0.9, 0, -0.8)) + Vector3(0, 0.05, 0)
	player.face(Vector3(-1.9, 0.5, -3.4))      # sesi gelen Urban solda, çukur ve merdiven sağda
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Gemiyi "ikinci top" ancak Tolga'nın büyük güllesi kaçtıysa batırdı (33O.2'de büyük gülle isabet edebilir)
	var lost33: bool = String(GameState.chapter_outcomes.get(33, "")) == "33O.2" and not GameState.flags.get("toll_big", false)
	# Açılış sözleri oyuncu serbestken söylenir; kalıp kırma bitince başlar
	player.frozen = false
	hud.set_objective(tr("UI_OBJ34O_IN"), Vector3(-1.4, 0.9, -EdirneYard.PIT_HZ - 0.2))
	if GameState.autotest:
		player.face(urban.global_position + Vector3(0, 1.5, 0))      # test botu bakmaz: konuşan Urban görüşte kalsın
	_acilis_sozu("D34O_U_01_ALT" if lost33 else "D34O_U_01")
	Lore.scatter(self, "34o", [_gy(Vector3(-6.0, 0, -6.0)) + Vector3(0, 0.3, 0), _gy(Vector3(-24.0, 0, -6.0)) + Vector3(0, 0.3, 0),
		_gy(Vector3(10.0, 0, -11.0)) + Vector3(0, 0.3, 0)])
	while GameState.autotest and hud.chain_busy():      # Urban anlatırken oyuncu merdivenden iner, işe başlar
		await get_tree().process_frame
	await _break_mould()
	_isciler_cikar()
	await _yuru("UI_OBJ34O_CIKRIK", EdirneYard.WIND_REAR + Vector3(1.5, 0, 0), 1.7, "UI_PROMPT34O_CIKRIK", EdirneYard.WIND_REAR + Vector3(1.05, 1.1, 0))
	await _crank()
	await _balls()
	await _crowd()
	await _test_shot()
	await _end_chapter()


## Önce Urban konuşur: işi o anlatıyor, oyuncu o sırada merdivene yürür (Nihat'ın uzun sözünden sonra çoğu oyuncu Urban'ı
## duymadan işe girişiyordu). Çukura inildiyse Tolga'nın kar sözü düşer
func _acilis_sozu(u01: String) -> void:
	await hud.soz_akisi([["SPK_URBAN", u01], ["SPK_URBAN", "D34O_U_02"]], {"is": true})
	await hud.soz_akisi([["SPK_NIHAT", "D34O_N_01"]], {"is": true})
	if GameState.autotest or player.global_position.y > EdirneYard.PIT_Y + 1.2:
		await hud.soz_akisi([["SPK_TOLGA", "D34O_T_01"]])


## Oyuncu bir sonraki işin başına kendisi yürür (işler arasında ekran kararıp yer değiştiriyordu). istem verilirse orada
## E'ye basar; sinir verilirse o kadar saniye sonra gitmese de iş sürer.
func _yuru(metin: String, yer: Vector3, r: float, istem := "", isaret := Vector3.INF, sinir := INF) -> void:
	player.frozen = false
	var im := isaret if isaret != Vector3.INF else yer + Vector3(0, 1.4, 0)
	var hedef := ObjectiveMarker.merdivenle(im)      # çukurdayken önce merdiveni gösterir (tahta duvarı gösteriyordu)
	var t := 0.0
	while t < sinir:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		hud.set_objective(tr(metin), hedef)
		if GameState.autotest:
			player.global_position = _gy(yer) + Vector3(0, 0.05, 0)
			break
		var p := player.global_position
		var yakin := Vector2(p.x - yer.x, p.z - yer.z).length() < r and absf(p.y - _gy(yer).y) < 1.0 and player.ladder == null
		if istem == "":
			if yakin:
				break
			continue
		hud.set_prompt(tr(istem) if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			break
	hud.set_prompt("")
	hud.set_objective("")


# ================================================================ 1a. kalıbı kır

var _hits := 0
var _mallet: Node3D
var _break_t := 0.0


func _player_chunks() -> Array:
	# Oyuncunun tarafındaki (dünyada −x) kil parçaları, en yakını başta; yoksa herhangi biri
	var out: Array = []
	for i in level.clay.size():
		var c: MeshInstance3D = level.clay[i]
		if c != null and c.global_position.x < 0.15:
			out.append(i)
	if out.is_empty():
		for i in level.clay.size():
			if level.clay[i] != null:
				out.append(i)
	var g := player.camera.global_position
	out.sort_custom(func(a: int, b: int) -> bool:
		return level.clay[a].global_position.distance_squared_to(g) < level.clay[b].global_position.distance_squared_to(g))
	return out


## Öbür yandaki işçi önündeki kili kırar: parçanın hizasına yürür, vurur (parçalar kimse dokunmadan düşüyordu)
var _isci_sira := 0

func _isci_kir() -> void:
	var w := _workers[_isci_sira % 2]
	_isci_sira += 1
	var en := -1
	var bd := INF
	for i in level.clay.size():
		var c: MeshInstance3D = level.clay[i]
		if c == null or c.global_position.x < 0.15:
			continue
		var u := absf(c.global_position.z - w.global_position.z) + (0.0 if c.global_position.z * w.global_position.z > 0.0 else 6.0)
		if u < bd:
			bd = u
			en = i
	if en < 0 or (bd > 6.0 and _isci_sira % 4 != 0):
		return
	var hz := clampf(level.clay[en].global_position.z, -3.3, 3.3)
	if absf(hz - w.global_position.z) > 0.5 and not Stage.fast():
		w.set_activity("")
		w.rotation.y = 0.0 if hz > w.global_position.z else PI
		var tw := w.create_tween()
		tw.tween_property(w, "position:z", hz, absf(hz - w.global_position.z) / 1.2)
		await tw.finished
		w.rotation.y = -PI * 0.5
		w.set_activity("hammer")
		w.give_tool("mallet")
		await get_tree().create_timer(0.9, false).timeout
	if phase == "break" and is_instance_valid(level.clay[en]):
		level.break_clay(en)
		Audio.sfx_at("comlek", w, -8.5, 1.07)


## Kil kırılınca işçiler merdivenden çıkar, namlunun iki yanında bekler (top üstlerinden kalkıyordu)
func _isciler_cikar() -> void:
	for k in [1, 0]:
		_isci_cik(_workers[k], k)
		await get_tree().create_timer(3.2, false).timeout


func _isci_cik(w: Person, k: int) -> void:
	w.set_meta("yurur", true)
	w.set_activity("")
	w.drop_tools()
	var son := _gy(Vector3(EdirneYard.PIT_HX + 1.1, 0, -1.6 + k * 3.2))
	if Stage.fast():
		w.global_position = son
	else:
		var dip := Vector3(1.4, w.global_position.y, 3.45)
		w.rotation.y = 0.0
		var tw := w.create_tween()
		tw.tween_property(w, "global_position", dip, maxf(0.3, w.global_position.distance_to(dip) / 1.5))
		await tw.finished
		var ca: Node = CLIMB.attach(w, _isci_merdiven, 0.0, "34o")
		ca.go_to(9.0, 0.75)
		var t := 0.0
		while is_instance_valid(ca) and not ca.at_top() and t < 9.0:
			await get_tree().process_frame
			if not get_tree().paused:      # menüde süre işlemez
				t += get_process_delta_time()
		if is_instance_valid(ca):
			ca.mantle(_gy(Vector3(1.4, 0, EdirneYard.PIT_HZ + 0.55)), Vector3(0, 0, 1), 1.4)
			await get_tree().create_timer(1.6, false).timeout
		await Stage.walk_on_ground(w, Vector3(EdirneYard.PIT_HX + 1.3, 0, EdirneYard.PIT_HZ + 0.4), func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y, 1.7)
		await Stage.walk_on_ground(w, son, func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y, 1.7, level.gun.global_position)
	w.global_position = son
	if w.rig and w.rig.body:
		w.rig.body.position = Vector3.ZERO
	w.remove_meta("yurur")
	w.set_activity("")
	w.rotation.y = -PI * 0.5
	w.look_target = level.gun


func _clay_left() -> int:
	var n := 0
	for c in level.clay:
		if c != null:
			n += 1
	return n


func _break_mould() -> void:
	phase = "break"
	player.frozen = false
	_mallet = Node3D.new()
	player.camera.add_child(_mallet)
	_mallet.position = Vector3(-0.3, -0.4, -0.75)        # tokmak sol elde (havada süzülüyordu)
	player.free_hold = Vector3(-0.3, -0.42, -0.7)
	player.stow_hands(true)          # yayma P4: sağ elde kumanda kalmasın
	# yayma P4: sol el kameraya yakın; güneş gölgesi karda el biçimli gri leke bırakıyordu (bırakılırken de)
	for g in player.free_hand.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Props.cyl(_mallet, 0.03, 0.8, Vector3(0, 0.0, 0), Color("6a4a2c"), Vector3(-60, 0, 0), 6)
	Props.cyl(_mallet, 0.11, 0.32, Vector3(0, 0.36, -0.2), Color("8a6a44"), Vector3(0, 0, 90), 8)
	Props.strip_outlines(_mallet)
	EsyaModel.alet(_mallet, "esya_tokmak", 65.0, -29.0, AABB(Vector3(-0.1, -0.12, -0.1), Vector3(0.2, 0.6, 0.2)))      # G38: çemberli meşe tokmak
	var left := BREAK_TIME
	var disari := 0.0
	var work_t := 2.0
	var bad_left := 3 if _variant() == "bad" else 0
	while _hits < BREAK_HITS and _clay_left() > 0 and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		var asagida := player.global_position.y < EdirneYard.PIT_Y + 1.2 or _hits > 0
		if asagida:
			left -= dt      # süre çukura inince işler
		else:
			if not hud.chain_busy():
				disari += dt
			if disari > DISARI_T:
				break
		_mallet.visible = player.ladder == null
		if _mallet.has_node("GModel") and _mallet.visible:
			player.sol_tut(_mallet.position, _mallet.basis * Vector3(0, 0.875, -0.485))      # yumruk sapla döner
		var near := _near_barrel()
		meter.enabled = near
		var sira := _player_chunks()
		if asagida and not sira.is_empty():
			hud.set_objective(tr("UI_OBJ34O_BREAK") % [_hits, BREAK_HITS] + KalanSn.yaz(left), level.clay[sira[0]].global_position + Vector3(0, 0.25, 0))
		else:
			hud.set_objective(tr("UI_OBJ34O_IN"), Vector3(-1.4, 0.9, -EdirneYard.PIT_HZ - 0.2))
		hud.set_prompt(tr("UI_PROMPT34O_STRIKE") if near else "")
		# Öbür yandaki işçiler kendi ritimlerinde vurur
		work_t -= dt
		if work_t <= 0.0:
			work_t = randf_range(3.2, 4.6)
			_isci_kir()
		if GameState.autotest:
			var bz := clampf(level.clay[sira[0]].global_position.z, -3.0, 3.0) if not sira.is_empty() else 0.0
			player.global_position = _gy(Vector3(-1.4, 0, bz)) + Vector3(0, 0.1, 0)
			# =bad: üç kez erken vurur (kırmızı)
			if bad_left > 0 and meter.enabled and meter.phase > 0.3 and meter.phase < 0.5 and not meter._pressed_this:
				bad_left -= 1
				meter.press()
	meter.enabled = false
	hud.set_prompt("")
	hud.set_objective("")
	# Kalan kili işçiler kırar
	for i in level.clay.size():
		if level.clay[i] != null:
			level.break_clay(i)
			await get_tree().create_timer(0.12, false).timeout
	_mallet.queue_free()
	player.free_hold = Vector3.INF
	player.free_hand.visible = false   # el aşağı inerken karda gölgesi kalmasın: anında gizlenir
	player.stow_hands(false)


## Çukurun dibinde ve bir kil parçası tokmağın yetişeceği yerde (kenardan 4,7 m aşağıdaki kalıba vuruluyordu)
func _near_barrel() -> bool:
	if player.global_position.y > EdirneYard.PIT_Y + 1.2 or player.ladder != null:
		return false
	var ch := _player_chunks()
	return not ch.is_empty() and level.clay[ch[0]].global_position.distance_to(player.camera.global_position) < 1.75


func _swing_mallet() -> void:
	if not is_instance_valid(_mallet):
		return
	var tw := _mallet.create_tween()
	tw.tween_property(_mallet, "rotation:x", 0.9, 0.12)
	tw.tween_property(_mallet, "rotation:x", -0.5, 0.1)
	tw.tween_property(_mallet, "rotation:x", 0.0, 0.25)


var _iyi_soylendi := false

## Tolga'nın kalıp sözü açılış konuşması bitince; kalıp kırılırken ya da çıkrığa yürürken yerindedir
func _kalip_sozu() -> void:
	if not GameState.autotest:
		await hud.soz_bitsin()
	if is_inside_tree() and phase == "break":
		hud.bark("SPK_TOLGA", "D34O_T_02", 4.0)


func _on_stroke(good: bool) -> void:
	match phase:
		"break":
			_swing_mallet()
			if good:
				var ch := _player_chunks()
				if not ch.is_empty():
					level.break_clay(ch[0])
				_hits += 1
				player.shake(0.12)
				if not _iyi_soylendi and (GameState.autotest or not hud.chain_busy()):      # açılış sözü sürerken harcanmaz (bekleyip düşüyordu)
					_iyi_soylendi = true
					hud.bark("SPK_URBAN", "D34O_U_HIT_OK", 2.5)
				if _hits == 4:
					_kalip_sozu()
			else:
				nicks += 1
				level.add_nick(randf_range(-2.8, 2.8))
				Audio.sfx("orsu", -2.5, 1.18)
				player.shake(0.25)
				if GameState.autotest or not hud.chain_busy():
					hud.bark("SPK_URBAN", "D34O_U_HIT_BAD", 3.0)
		"crank":
			_crank_stroke(good)


# ================================================================ 1b. çıkrık

var _rear := 0.0          # arka (Tolga) yükseklik
var _front := 0.0         # ön (ustabaşı)
var _good_run := 0
var _pawl_due := 0.0
var _tut := false                    # ön zincir bakla atladı: Tolga çıkrığını tutar, ustabaşı arayı kapatır
var _kenar := false                  # son çeyrek: namlu çukurun ağzında, mandal sıklaşır
var _red_t := 0.0
var _fore_rng := RandomNumberGenerator.new()
var _bad_tilted := false
var _gun_base_y := 0.0


## Çıkrıkta duruş: çarkın önündeki basamakta, bakış yükselen namluya; çark altta kalır (oyuncu 40-90 sn kendi çarkına bakıyordu)
const CARK_YER := Vector3(1.6, 0.2, -0.08)      # iki el de kolların üstüne yetişir (sağ el erimin ucunda, kolun yanında havada kalıyordu)
const CARK_BAK := Vector3(-0.743, -0.2, 0.669)
const CARK_AYAR := {"kol": 8, "yari": 0.49, "sol": 0.785, "sag": 0.0}
var _cark: Node      # iki eli kollarda, çarkı döndüren parça (player/cark_tut.gd)


func _set_gun_lift() -> void:
	var avg := (_rear + _front) * 0.5
	var tilt := _rear - _front
	level.gun.position.y = _gun_base_y + avg
	# Kök π döndürülmüş: yerel +x ekseni etrafında (dünya −x) eğim
	level.gun.rotation = Vector3(atan2(tilt, EdirneYard.BAND_Z * 2.0), PI, 0)
	level.update_chains()
	for k in 2:
		var sp: MeshInstance3D = level.spools[k]
		var h := _rear if k == 0 else _front
		sp.scale = Vector3(1.0 + h * 0.12, 1.0, 1.0 + h * 0.12)


func _crank() -> void:
	phase = "crank"
	if GameState.autotest:
		_fore_rng.seed = 34
	_gun_base_y = level.gun.position.y
	player.frozen = true
	var cark_yer := _gy(EdirneYard.WIND_REAR) + CARK_YER
	var gz := cark_yer + Vector3(0, player.camera.global_position.y - player.global_position.y, 0) + CARK_BAK * 8.0
	if Stage.fast():
		player.global_position = cark_yer
		player.face(gz)
	else:      # kolu tutmaya bir adım atar (1,6 m öteden tek karede çarkın başına konuyordu)
		var ct := create_tween().set_trans(Tween.TRANS_SINE)
		ct.tween_property(player, "global_position", cark_yer, clampf(player.global_position.distance_to(cark_yer) / 3.0, 0.15, 0.7))
		await ct.finished
	foreman.look_target = null
	# yayma P4: ustabaşının iki eli kendi çıkrığının el çarkında (çark döndükçe eller kollarla gelir); eskiden "row"
	# pozunda kollar havada sallanıyordu
	Stage.grip_hold(foreman, level.drums[1], [Vector3(0.14, 0.58, 0.0), Vector3(0.14, 0.0, 0.58)], -1.0, 0.0,
			{"eksenler": [Vector3.UP, Vector3.BACK], "r": 0.045, "kay": Vector3(-0.14, 0, 0)})
	hud.bark("SPK_SOLDIER", "D34O_S_CRANK", 3.0)
	# Ustabaşı karşı çıkrıkta seslenirken bakış ona döner (eli çarkta), sonra kendi çıkrığına (ustabaşı kadraj dışındaydı)
	player.face(foreman.global_position + Vector3(0, 1.1, 0))
	# 4. tur: yakınlaşma kaldırıldı (görüntüyü beyaza yıkıyordu); 1 sn'lik bakış, sonra kendi çıkrığı
	await get_tree().create_timer(1.0, false).timeout
	await Stage.oyuncu_don(player, gz, 0.4)      # çark altta, yükselen namlu ortada
	player.frozen = true
	_cark = CarkTut.kur(player, level.drums[0], CARK_AYAR)
	meter.bot_basar = _bot_should_press
	meter.enabled = true
	balance.visible = true
	balance.show_keys = false
	balance.label_text = tr("UI_34O_EGIM")      # hedef yazısı göstergenin üstünde ikinci kez yazıyordu
	var left := CRANK_TIME
	var fore_skip := 0
	var last_phase := meter.phase
	var tilt_warned := false
	var atladi := false
	var tut_t := 0.0
	var bosaldi := false
	while (_rear + _front) * 0.5 < EdirneYard.LIFT and left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		left -= dt
		var orta := (_rear + _front) * 0.5
		# Yolun ortasında ön zincir bir bakla atlar: iş değişir, oyuncu çevirmez, çıkrığını tutar; ustabaşı arayı kapatır.
		# Tutmazsa kendi tamburu da geri boşalır (dört tur birbirinin aynıydı)
		if not atladi and orta >= EdirneYard.LIFT * 0.45 and _pawl_due <= 0.0:
			atladi = true
			_tut = true
			tut_t = 0.0
			meter.bekle = true
			_front = maxf(0.0, _front - 0.36)
			_set_gun_lift()
			Audio.sfx("cark", -0.5, 0.90)
			Vfx.dust(self, level.gun.global_position + Vector3(0, -0.4, 0), 0.8)
			Fx.trauma(0.3)
			for w: Person in _workers:
				w.emote("surprise")
			hud.set_qte(tr("UI_34O_BAKLA"))
		if _tut:
			tut_t -= dt
			left += dt      # kaza oyuncunun süresinden yemez
			if tut_t <= 0.0:
				tut_t = 0.85
				_turn(1)
			if not (Input.is_action_pressed("interact") or GameState.autotest) and _rear > _front:
				_rear = maxf(_front, _rear - dt * 0.22)
				_cark.kaydir(-dt * 5.0)
				_set_gun_lift()
				if not bosaldi:
					bosaldi = true
					Audio.sfx("cark", 5.5, 1.18)
			if _front >= _rear - 0.04:
				_tut = false
				meter.bekle = false
				hud.set_qte("")
				if bosaldi:
					hud._toast(tr("UI_34O_BOSALDI"), Color("ff9a6a"), 2.4)
		if not _kenar and orta >= EdirneYard.LIFT * 0.75:
			_kenar = true
			_good_run = 0
			hud._toast(tr("UI_34O_KENAR"), Color("ffd27a"), 3.0)
			for w: Person in _workers:
				w.set_activity("haul")
		# Ustabaşı: her evrenin ortasında çevirir; ara sıra soluklanır (bir evre bekler) ya da hızlanır (iki çevirme)
		if meter.phase < last_phase and not _tut:
			if fore_skip > 0:
				fore_skip -= 1
			else:
				var r := _fore_rng.randf()     # kendi zarı: başka sistemlerin randf çağrıları ritmi kaydırmasın (denetim kararlı)
				_turn(1)
				if r < 0.16:
					fore_skip = 1
				elif r < 0.26:
					# Hızlanır (bir çevirme daha), sonra soluklanır
					get_tree().create_timer(0.5, false).timeout.connect(_fore_extra)
					fore_skip = 1
		last_phase = meter.phase
		if Input.is_action_just_pressed("jump"):
			meter.press()
		# Mandal
		if _pawl_due > 0.0:
			_pawl_due -= dt
			hud.set_qte(tr("UI_OBJ34O_PAWL"))
			if Input.is_action_just_pressed("interact") or GameState.autotest:
				_drop_pawl()
			elif _pawl_due <= 0.0:
				# Tambur geri boşalır
				hud.set_qte("")
				_rear = maxf(0.0, _rear - 0.5)
				_cark.don(-PI * 3.0, 0.5)
				Audio.sfx("cark", 6.5, 1.21)
				hud.bark("SPK_URBAN", "D34O_U_PAWL", 3.0)
				_set_gun_lift()
		# "bad" botu çıkrığı bir kez boşa kaçırır (ustabaşının zarına bırakılınca kayma bazen hiç olmuyordu)
		if GameState.autotest and _variant() == "bad" and not _bad_tilted and left < CRANK_TIME - 1.0:
			_bad_tilted = true
			_slip()
		var tilt := _rear - _front
		balance.value = clampf(tilt / 0.6, -1.2, 1.2)
		if _tut:
			_red_t = 0.0      # bakla atlayınca eğimi oyuncu yapmadı ve elinden bir şey gelmez: ustabaşı arayı kapatana dek zincir kaymaz
		elif absf(balance.value) > 0.8:
			_red_t += dt
			if not tilt_warned:
				tilt_warned = true
				hud.bark("SPK_URBAN", "D34O_U_TILT", 2.5)
			if _red_t > 1.0:
				_slip()
		else:
			_red_t = 0.0
			if absf(balance.value) < 0.4:
				tilt_warned = false
		hud.set_objective(tr("UI_OBJ34O_CRANK") % [int((_rear + _front) * 0.5), int(EdirneYard.LIFT)] + KalanSn.yaz(left))
	meter.enabled = false
	meter.bot_basar = Callable()
	meter.bekle = false
	_cark.birak()
	_tut = false
	for w: Person in _workers:
		if _kenar and w.activity == "haul":
			w.set_activity("")
	balance.visible = false
	hud.set_qte("")
	hud.set_objective("")
	if (_rear + _front) * 0.5 < EdirneYard.LIFT:
		# Süre doldu: ustalar kaldırır
		var tw := create_tween()
		tw.tween_method(_lift_both, (_rear + _front) * 0.5, EdirneYard.LIFT, 2.0)
		await tw.finished
	await _onto_sled()


func _fore_extra() -> void:
	if phase == "crank" and not _tut:
		_turn(1)


## Bot (RowMeter pencerenin ortasında sorar): ustabaşının önüne geçmiyorsa basar
func _bot_should_press() -> bool:
	if _variant() == "bad":
		# =bad: ustabaşının önüne geçer (aceleyle bir çevirme daha)
		if not _tut and randf() < 0.45:
			_turn(0)
		return true
	return _rear - _front < 0.05


func _lift_both(v: float) -> void:
	_rear = v
	_front = v
	_set_gun_lift()


func _turn(side: int) -> void:
	# side 0: Tolga (arka), 1: ustabaşı (ön)
	if side == 0:
		_rear += STEP_UP
	else:
		_front += STEP_UP
		foreman.set_activity("row")
	if side == 0:
		_cark.don(PI * 0.25, 0.35)      # Tolga'nın eli kolla birlikte döner
	else:
		var hub: Node3D = level.drums[side]
		hub.create_tween().tween_property(hub, "rotation:x", hub.rotation.x + PI * 0.5, 0.35)
	Audio.sfx("cark", -5.5, lerpf(1.0, 1.0 + side * 0.2, 0.35))
	_set_gun_lift()


func _crank_stroke(good: bool) -> void:
	if not good or _tut:
		return
	_turn(0)
	_good_run += 1
	if _good_run >= (2 if _kenar else 3):
		_good_run = 0
		_pawl_due = 1.5


func _drop_pawl() -> void:
	_pawl_due = 0.0
	hud.set_qte("")
	for pw: Node3D in level.pawls:
		var tw := pw.create_tween()
		tw.tween_property(pw, "rotation:x", 0.1, 0.12)
		tw.tween_property(pw, "rotation:x", -0.6, 0.3)
	Audio.sfx("demir_kucuk", -10.0, 1.28)


func _slip() -> void:
	slips += 1
	_red_t = 0.0
	# Yüksek taraftaki zincir kayar: o uç 0,5 m düşer
	if _rear > _front:
		_rear = maxf(_front, _rear - 0.5)
	else:
		_front = maxf(_rear, _front - 0.5)
	_set_gun_lift()
	Fx.trauma(0.4)
	Audio.sfx_at("zincir", level.gun, 1.0, 0.86)
	Vfx.dust(self, level.gun.global_position + Vector3(0, -0.5, 0), 1.0)
	for w: Person in _workers:
		if w.has_meta("yurur"):      # merdivende ya da yolda: o anki yere geri konursa döşemeye gömülüyor
			continue
		var tw := w.create_tween()
		tw.tween_property(w, "position", w.position + Vector3(1.2, 0, 0), 0.25)
		tw.tween_property(w, "position", w.position, 1.2)
	hud.bark("SPK_URBAN", "D34O_U_SLIP", 4.0)
	print("CHAIN_SLIP %d" % slips) if GameState.autotest else null


func _input(event: InputEvent) -> void:
	if phase == "break" and event.is_action_pressed("interact") and _near_barrel():
		meter.press()
	# Karar yalnız istem ekrandayken (gülleden uzakta basılan tuş ya da başka bir şeye atılan tekme karar sayılıyordu)
	if phase == "balls" and _ball_waiting and _ball_yakin():
		if event.is_action_pressed("interact"):
			_decide(true)
		elif event.is_action_pressed("kick"):
			_decide(false)
	if event.is_action_pressed("interact"):
		match phase:
			"runaway":
				_try_chock()
			"crowd":
				_try_shoo()


func _process(delta: float) -> void:
	if _runaway:
		_roll_runaway(delta)
	if phase == "crowd" or (not _folk.is_empty() and phase in ["intro", "break", "crank", "balls_walk", "balls", "runaway", "balls_done", "crowd_intro"] and not GameState.autotest):
		_crowd_tick(delta)
	if phase == "hang" or phase == "prime":
		_hang_tick(delta)
	if not _yuruyen.is_empty():
		_halk_yurut(delta)


func _onto_sled() -> void:
	hud.bark("SPK_URBAN", "D34O_U_LIFTED", 5.0)
	_usta_iner()
	# Sıra gerçekteki gibi: namlu biraz daha kalkar, altı kalaslarla döşenir, iki işçi kızağı halatla çeker, en son namlu iner
	# (kızak boş çukurun üstünde havada kayıyor, döşeme tek karede beliriyordu)
	player.pinned = true
	player.frozen = false
	var kt := create_tween()
	kt.tween_method(_lift_both, (_rear + _front) * 0.5, EdirneYard.LIFT + 0.95, 1.4).set_trans(Tween.TRANS_SINE)
	await kt.finished
	await _doseme_dos()
	await _kizak_cek()
	var deck := Props.solid(level, Vector3(EdirneYard.PIT_HX * 2.0 + 0.6, 0.2, EdirneYard.PIT_HZ * 2.0 + 0.6), Vector3(0, -0.1, 0), Color("7a5a3a"))
	deck.set_meta("ball_through", true)
	deck.set_meta("adim", "wood")
	deck.get_child(0).visible = false
	level.deck = true
	if is_instance_valid(_isci_merdiven):      # kapanan çukurda işçi merdiveni de kalkar (kalasların içinden iniliyordu)
		_isci_merdiven.queue_free()
	var y_to := EdirneYard.SLED_Y + EdirneYard.BARREL_R
	var gt := level.gun.create_tween()
	gt.tween_property(level.gun, "position:y", y_to, 2.0).set_trans(Tween.TRANS_SINE)
	gt.parallel().tween_property(level.gun, "rotation", Vector3(0, PI, 0), 2.0)
	gt.tween_property(level.sled, "position:y", -0.02, 0.15)
	gt.tween_callback(func():
		Audio.sfx("agir_otur", -1.5, 0.86)
		Fx.trauma(0.2))
	while gt.is_running():
		level.update_chains()
		await get_tree().process_frame
	# Zincirler çözülür
	for c in level.chains:
		c.visible = false
	Stage.grip_release(foreman)
	foreman.set_activity("")
	player.pinned = false
	# Tolga namluya gerçekten eğilip seslenir (sözü çıkrığın başında, donuk beklerken söylüyordu)
	await _yuru("UI_OBJ34O_NAMLU", level.muzzle.global_position + Vector3(0, 0, 0.9), 1.5, "", level.muzzle.global_position, 25.0)
	var ag := level.muzzle.global_position
	if Vector2(player.global_position.x - ag.x, player.global_position.z - ag.z).length() < 3.2:      # gitmeyen "eğilip seslendim" demez
		player.frozen = true
		await Stage.oyuncu_don(player, ag, 0.6)      # namlunun ağzı kadrajda
		hud.bark("SPK_TOLGA", "D34O_T_REVEAL", 4.0)
		await get_tree().create_timer(2.0, false).timeout
		player.frozen = false


## Çukurun üstü: iki işçi iki uçtan ortaya doğru sıra sıra döşer
const DOSEME_N := 6

func _doseme_dos() -> void:
	if Stage.fast():
		level.doseme()
		return
	var g := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	for s in DOSEME_N / 2:
		for k in 2:
			var z := (-1.0 if k == 0 else 1.0) * (EdirneYard.PIT_HZ - 0.9 - s * 1.7)
			if not _workers[k].has_meta("yurur"):
				Stage.walk_on_ground(_workers[k], Vector3(EdirneYard.PIT_HX + 0.95, 0, z), g, 2.6, Vector3(0, 0, z))
		await get_tree().create_timer(1.1 if s == 0 else 0.75, false).timeout
		for k in 2:
			_workers[k].set_activity("lean_down")
			var m := level.doseme(s if k == 0 else DOSEME_N - 1 - s, DOSEME_N)
			if m != null:
				m.position = Vector3(0.8, 0.6, 0)
				m.create_tween().tween_property(m, "position", Vector3.ZERO, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await get_tree().create_timer(0.34, false).timeout
		Audio.sfx("kalas", 2.5, lerpf(1.0, 0.7 + s * 0.06, 0.35))
		Vfx.dust(self, Vector3(1.6, 0.1, 0), 0.4)
		for k in 2:
			_workers[k].set_activity("")


## Kızağı iki işçi halatla çeker, döşemenin üstüne gelir
func _kizak_cek() -> void:
	var g := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	var ipler: Array = []
	if not Stage.fast():
		for k in 2:
			if not _workers[k].has_meta("yurur"):
				Stage.walk_on_ground(_workers[k], Vector3(EdirneYard.PIT_HX + 1.7, 0, -1.8 + k * 3.6), g, 2.4, Vector3(0, 0, -1.8 + k * 3.6))
		await get_tree().create_timer(1.0, false).timeout
		for k in 2:
			_workers[k].set_activity("haul")
			ipler.append(Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.022))
	Audio.sfx("surukle", 4.0, 0.93)
	var bas: Vector3 = level.sled.position
	var st := create_tween()
	st.tween_method(func(u: float):
		level.sled.position = bas.lerp(Vector3.ZERO, u)
		for k in ipler.size():
			var a := level.sled.global_position + Vector3(1.12, 0.2, -1.8 + k * 3.6)
			var b := _workers[k].global_position + Vector3(-0.42, 1.0, 0)
			Stage.rope_to(ipler[k], Stage.sag_points(a, b, 0.05, 6)), 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE)
	await st.finished
	Audio.sfx("agir_otur", -7.5, 0.93)
	for ip: Node in ipler:
		ip.queue_free()
	for w in _workers:
		if not w.has_meta("yurur"):
			w.set_activity("")


## Taşçı ustası tezgâhından ölçü çemberinin yanına iner: "geçti, geçmedi" sözlerini güllenin başında söyler (22 m uzaktan
## bağırıyordu)
func _usta_iner() -> void:
	mason.set_activity("")
	mason.drop_tools()
	var g := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	for p: Vector3 in [Vector3(-24.5, 0, -21.62), Vector3(-27.5, 0, -21.62), Vector3(-27.5, 0, -10.0), USTA_YER]:
		await Stage.walk_on_ground(mason, p, g, 1.9)
	mason.rotation.y = PI * 0.5
	mason.look_target = player
	_takoz_ipi_kur()


# ================================================================ 2. gülle oluğu

var _ball: Node3D
var _ball_i := 0
var _ball_waiting := false
var _ball_decision := ""
var _runaway := false
var _run_v := 0.0
var _run_t := 0.0
var _run_yon := Vector3.BACK
var _sonraki := {}               # oluktan inmekte olan sıradaki gülle
var _kabul_n := 0
var _kabul_l: Array = []         # kabul edilenler: [gülle, yarıçap, çatlak mı, büyük mü]; ikindi biri topa girer
var _geri_n := 0

const USTA_YER := Vector3(-27.6, 0.0, -0.9)      # takozun hizasında, ipin boyu kadar geride
const MASA_Y := 0.55             # ölçü masasının döşemesi, yerden (oluğun ucuyla bir)


## Oluğun ucuyla çemberin arasında tahta masa, çemberin ardında kabul oluğu ve güllelerin dizildiği yatak (gülle çembere hiç
## uğramadan arabaya havadan süzülüp siliniyordu)
func _olcu_masasi() -> void:
	var x := EdirneYard.RING.x
	var g0 := EdirneYard.ground_y(x, 0.0)
	var ust := g0 + MASA_Y - 0.03
	var rn := RandomNumberGenerator.new()
	rn.seed = 3442
	var kl: Array = []
	for i in 3:
		kl.append([Vector3(0.285, 0.06, 2.46), Vector3(x + (i - 1) * 0.295, ust, -0.26 + rn.randf_range(-0.02, 0.02)), EdirneYard.C_WOOD.lightened(rn.randf_range(0.05, 0.2)), Vector3.ZERO])
	kl.append([Vector3(0.06, 0.2, 2.46), Vector3(x - 0.5, ust + 0.08, -0.26), EdirneYard.C_WOOD.darkened(0.08), Vector3.ZERO])
	kl.append([Vector3(0.06, 0.2, 0.42), Vector3(x + 0.5, ust + 0.08, 0.78), EdirneYard.C_WOOD.darkened(0.12), Vector3.ZERO])
	# çemberden sonra yere inen kısa oluk
	var a := Vector3(x, ust, 0.98)
	var b := Vector3(x, EdirneYard.ground_y(x, 3.0) + 0.03, 3.0)
	var eg := Basis.from_euler(Vector3(atan2(a.y - b.y, b.z - a.z), 0, 0))
	var uz := a.distance_to(b)
	for i in 3:
		kl.append([Vector3(0.285, 0.06, uz), (a + b) * 0.5 + Vector3((i - 1) * 0.295, 0, 0), EdirneYard.C_WOOD.lightened(rn.randf_range(0.02, 0.18)), eg])
	for sx: float in [-0.5, 0.5]:
		kl.append([Vector3(0.06, 0.2, uz), (a + b) * 0.5 + eg * Vector3(sx, 0.08, 0), EdirneYard.C_WOOD.darkened(rn.randf_range(0.02, 0.18)), eg])
	Mutfak.kalaslar(level, kl)
	var ay: Array = []
	for z: float in [-1.15, -0.2, 0.92]:
		for sx: float in [-0.42, 0.42]:
			ay.append([Vector3(x + sx, g0 - 0.15, z), Vector3(x + sx, ust - 0.02, z), 0.055])
		ay.append([Vector3(x - 0.56, ust - 0.07, z), Vector3(x + 0.56, ust - 0.07, z), 0.05])
	# yatak: iki sıra gülleyi tutan yarı gömülü kütükler
	for z: float in [3.16, 3.86, 4.0, 4.76]:
		var p := Vector3(-30.1, 0, z)
		var q := Vector3(-25.3, 0, z)
		ay.append([p + Vector3(0, EdirneYard.ground_y(p.x, z) + 0.03, 0), q + Vector3(0, EdirneYard.ground_y(q.x, z) + 0.03, 0), 0.07])
	Mutfak.direkler(level, ay, Color("6e5236"), 67)
	level._gizli_kati(Vector3(1.0, 0.3, 2.46), Vector3(x, ust - 0.05, -0.26))
	level._gizli_kati(Vector3(1.0, 0.2, uz), (a + b) * 0.5, Vector3(rad_to_deg(atan2(a.y - b.y, b.z - a.z)), 0, 0))


## Kabul edilen gülle yatağa dizilir: önce uzaktaki göz; büyük ve fazlası arka sıraya
func _kabul_yeri(r: float, arka: bool) -> Vector3:
	var x := -28.96 + 0.74 * (_kabul_n % 5) if not arka else -26.6
	var z := 3.51 if _kabul_n < 5 and not arka else 4.38
	if not arka:
		_kabul_n += 1
	return Vector3(x, EdirneYard.ground_y(x, z) + r, z)


func _geri_yeri(r: float) -> Vector3:
	var l := [Vector3(-21.45, 0, 1.35), Vector3(-21.6, 0, 2.3), Vector3(-22.45, 0, 2.75), Vector3(-20.75, 0, 1.9), Vector3(-21.7, 0, 3.2), Vector3(-20.8, 0, 2.8), Vector3(-23.3, 0, 3.0), Vector3(-20.0, 0, 2.4)]
	var p: Vector3 = l[_geri_n % l.size()]
	_geri_n += 1
	return Vector3(p.x, EdirneYard.ground_y(p.x, p.z) + r, p.z)


## Gülle verilen noktalardan yuvarlanır, gittiği yöne döner; önünde duran oyuncuyu kenara iter
func _yuvarla(b: Node3D, yol: Array, sure: float, r: float) -> void:
	var boy := 0.0
	var o := b.global_position
	for q: Vector3 in yol:
		boy += o.distance_to(q)
		o = q
	var m := b.get_node_or_null("Mesh") as Node3D
	var i := 0
	while is_instance_valid(b) and i < yol.size():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var kalan := boy / maxf(sure, 0.05) * get_process_delta_time()
		while kalan > 0.0 and i < yol.size():
			var v: Vector3 = (yol[i] as Vector3) - b.global_position
			var u := v.length()
			var ad := minf(kalan, u)
			if u > 0.0001:
				b.global_position += v / u * ad
				var ek := Vector3.UP.cross(v)
				if m and ek.length() > 0.001:
					m.global_rotate(ek.normalized(), ad / r)
			kalan -= ad
			if ad >= u - 0.0001:
				i += 1
		_oyuncuyu_it(b, r)


func _oyuncuyu_it(b: Node3D, r: float) -> void:
	if player.frozen or player.ladder != null:
		return
	var v := player.global_position - b.global_position
	v.y = 0.0
	if v.length() < r + 0.36 and v.length() > 0.01:
		player.move_and_collide(v.normalized() * (r + 0.37 - v.length()))


var _takoz_ip: MeshInstance3D      # takozun ipi: ucu ustanın iki elinde
var _takoz_el: Node3D


## Usta takozu ipinden çeker (elindeki demir saplı manivela oluğun içinden geçiyor, takoz kendiliğinden kayıyordu)
func _takoz_ipi_kur() -> void:
	if not phase in ["break", "crank", "balls_walk", "balls", "runaway"] or not is_instance_valid(level.chock) or is_instance_valid(_takoz_el):
		return
	_takoz_el = Node3D.new()
	add_child(_takoz_el)
	_takoz_el.global_transform = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), mason.to_global(Vector3(0, 0.98, 0.36)))
	_takoz_ip = Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.013, Color("c8b080"))
	Stage.grip_hold(mason, _takoz_el, [Vector3(-0.1, 0, 0), Vector3(0.12, 0, 0)])
	while is_instance_valid(_takoz_el) and is_instance_valid(level.chock):
		var a: Vector3 = level.chock.to_global(Vector3(-0.17, 0.13, 0))
		var e := _takoz_el.global_position + Vector3(0.12, 0, 0)
		var pts: Array = Stage.sag_points(a, e, clampf((1.05 - a.distance_to(e)) * 0.55, 0.02, 0.3), 7)
		var k := _takoz_el.global_position + Vector3(-0.1, 0, 0)
		pts.append_array([k, k + Vector3(-0.05, -0.12, 0.05), k + Vector3(0.02, -0.42, 0.08), k + Vector3(-0.02, -0.7, 0.05)])
		Stage.rope_to(_takoz_ip, pts)
		await get_tree().process_frame


func _takoz_ipi_birak() -> void:
	if not is_instance_valid(_takoz_el):
		return
	Stage.grip_release(mason)
	_takoz_el.queue_free()
	_takoz_ip.queue_free()


## Takoz: gülleyi oluğun ucunda tutan kama; karar verilince usta ipinden çeker, sonra yerine sürer
func _takoz(acik: bool) -> void:
	if not is_instance_valid(level.chock):
		return
	if not level.chock.has_meta("ev"):
		level.chock.set_meta("ev", level.chock.position)
	var ev: Vector3 = level.chock.get_meta("ev")
	var tw: Tween = level.chock.create_tween()      # yan tahtanın üstünden aşar (içinden geçiyordu)
	if acik:
		tw.tween_property(level.chock, "position", ev + Vector3(-0.3, 0.18, 0.0), 0.12)
		tw.tween_property(level.chock, "position", ev + Vector3(-0.68, 0.17, 0.0), 0.16)
		Audio.sfx_at("wood_creak", level.chock, -8.0, 1.3)
	else:
		tw.tween_property(level.chock, "position", ev + Vector3(-0.3, 0.18, 0.0), 0.18)
		tw.tween_property(level.chock, "position", ev, 0.14)
	if is_instance_valid(_takoz_el):
		var el := mason.to_global(Vector3(0, 1.04, 0.2) if acik else Vector3(0, 0.98, 0.36))
		_takoz_el.create_tween().tween_property(_takoz_el, "global_position", el, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _ball_yakin() -> bool:
	return is_instance_valid(_ball) and player.global_position.distance_to(_ball.global_position) < 4.0


func _gulle_yap(i: int, r: float, crack: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var ag := Props.ball(n, r, Vector3.ZERO, Color("b8b4aa").darkened(0.04 * (i % 3)), Vector3.ONE, 10)
	var mesh: Node3D = EsyaModel.gulle(ag)      # model varsa ağın yerine geçer
	if mesh == null:
		mesh = ag
	mesh.name = "Mesh"
	if crack:
		var c := Props.box(n, Vector3(0.012, 0.5, 0.02), Vector3(0, 0.02, r - 0.004), Color("2a2622"))
		c.rotation.z = 0.5
		c.visibility_range_end = 2.2
	return n


## Sıradaki gülle oluğun başından salınır; önceki daha ölçülürken inmeye başlar
func _gulle_sal(i: int) -> void:
	if i >= BALLS:
		_sonraki = {}
		return
	var big_ball := i == 1
	var crack := i == 5
	var r := 0.46 if big_ball else 0.34
	var n := _gulle_yap(i, r, crack)
	var mesh := n.get_node("Mesh") as Node3D
	var top := level.chute_top() + Vector3(0, r - 0.32, 0)
	var bot := level.chute_bot() + Vector3(0, r - 0.32, 0)
	n.global_position = top
	_itici.reach_to(top, 0.5)
	Audio.sfx_at("surukle", n, 3.5, 0.90)
	var sure := 2.6 if Stage.fast() else 4.2
	var tw := n.create_tween()
	# Kaçacak olan (dördüncü) yavaşlamadan gelir
	tw.tween_property(n, "global_position", bot, sure).set_trans(Tween.TRANS_QUAD if i == 3 else Tween.TRANS_SINE).set_ease(Tween.EASE_IN if i == 3 else Tween.EASE_IN_OUT)
	tw.parallel().tween_property(mesh, "rotation:x", top.distance_to(bot) / r, sure).set_trans(Tween.TRANS_QUAD if i == 3 else Tween.TRANS_SINE).set_ease(Tween.EASE_IN if i == 3 else Tween.EASE_IN_OUT)
	_sonraki = {"n": n, "tw": tw, "r": r, "big": big_ball, "crack": crack}


func _balls() -> void:
	phase = "balls_walk"
	await _yuru("UI_OBJ34O_OLUK", EdirneYard.RING + Vector3(1.6, 0, -1.4), 4.0, "", EdirneYard.RING + Vector3(0, 1.6, 0))
	# "Gülleler geliyor" denirken ilk gülle iner (söz bitene dek oluk boştu, hedef yoktu); karar yine gülle çembere gelince
	hud.set_objective(GameState.tr_pad("UI_OBJ34O_BALL") % [1, BALLS], EdirneYard.RING + Vector3(0, 1.0, 0))
	player.frozen = false
	_gulle_sal(0)
	await hud.soz_akisi([["SPK_MASON", "D34O_M_01"]], {"is": true})
	phase = "balls"      # E/F kararı yalnız bu evrede sayılır (ilk güllelerde "balls_walk" kalıyor, tuşlar işlemiyordu)
	hud.bark("SPK_TOLGA", "D34O_T_03", 3.0)
	for i in BALLS:
		_ball_i = i
		await _one_ball(i)
	phase = "balls_done"
	_takoz_ipi_birak()
	hud.set_objective("")
	hud.set_prompt("")
	if calls_ok == BALLS:
		hud.bark("SPK_MASON", "D34O_M_DONE", 3.5)
	await get_tree().create_timer(1.5, false).timeout


func _one_ball(i: int) -> void:
	_ball = _sonraki["n"]
	var r: float = _sonraki["r"]
	var big_ball: bool = _sonraki["big"]
	var crack: bool = _sonraki["crack"]
	var tw: Tween = _sonraki["tw"]
	if tw.is_running():
		await tw.finished
	Audio.sfx_at("agir_otur", _ball, 0.5, 0.93)
	# Dördüncü gülle: takozu atlar
	if i == 3:
		await _runaway_ball()
		_gulle_sal(i + 1)
		return
	_ball_waiting = true
	_ball_decision = ""
	var wait := BALL_WAIT
	var gelis := BALL_GELIS      # süre oyuncu gülleye varınca başlar (kaçan gülleden dönerken yenisi de kaçıyordu)
	var bot_t := 0.0
	while _ball_decision == "" and wait > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		gelis = 0.0 if _ball_yakin() else gelis - dt
		if gelis <= 0.0:
			wait -= dt
		hud.set_objective(GameState.tr_pad("UI_OBJ34O_BALL") % [i + 1, BALLS], EdirneYard.RING + Vector3(0, 1.0, 0))
		hud.set_prompt(GameState.tr_pad("UI_PROMPT34O_ACCEPT") if _ball_yakin() else "")
		if GameState.autotest:
			bot_t += dt
			if bot_t > 1.0:
				if _variant() == "bad":
					_decide(true)
				else:
					_decide(not (big_ball or crack))
	_ball_waiting = false
	hud.set_prompt("")
	if _ball_decision == "":
		# Karar yok: gülle takozu atlar
		await _runaway_ball()
		_gulle_sal(i + 1)
		return
	var accept := _ball_decision == "accept"
	var correct := accept == (not big_ball and not crack)
	if correct:
		calls_ok += 1
	_gulle_sal(i + 1)
	_takoz(true)
	var y0 := _ball.global_position.y
	var x0 := EdirneYard.RING.x
	var yer := func(x: float, z: float) -> Vector3: return Vector3(x, EdirneYard.ground_y(x, z) + r, z)
	if accept:
		_kabul_l.append([_ball, r, crack, big_ball])
		if big_ball:
			jam = true
		if crack:
			cracked_passed = true
			hud.bark("SPK_MASON", "D34O_M_WRONG", 3.0)
		elif correct:
			hud.bark("SPK_MASON", "D34O_M_GOOD", 2.0)
		if big_ball:
			# Çembere çarpar, geri teper; kâtip "olsun" dediği için çemberin yanından dolaştırılıp arka sıraya konur
			await _yuvarla(_ball, [Vector3(x0, y0, 0.12)], 0.45, r)
			Audio.sfx_at("kick_metal", _ball, 2.0, 0.6)
			Vfx.dust(self, Vector3(x0, y0, 0.45), 0.4)
			player.shake(0.12)
			await _yuvarla(_ball, [Vector3(x0, y0, -0.45), yer.call(-24.95, -0.5), yer.call(-24.8, 2.4), yer.call(-25.2, 5.3), _kabul_yeri(r, true)], 2.0, r)
		else:
			await _yuvarla(_ball, [Vector3(x0, y0 + 0.02, 0.45), Vector3(x0, y0, 0.98), yer.call(x0, 3.05), _kabul_yeri(r, false)], 1.6, r)
		Audio.sfx_at("agir_otur", _ball, -1.5, 0.96)
	else:
		if big_ball:
			# Neden geri gittiği görünür: çembere dayanır, geçmez
			await _yuvarla(_ball, [Vector3(x0, y0, 0.12), Vector3(x0, y0, -0.45)], 0.6, r)
			Audio.sfx_at("kick_metal", _ball, 0.0, 0.7)
			hud.bark("SPK_MASON", "D34O_M_BIG", 3.0)
		elif crack:
			hud.bark("SPK_MASON", "D34O_M_CRACK", 3.0)
		else:
			hud.bark("SPK_MASON", "D34O_M_REJ_GOOD", 3.0)      # sağlam gülleyi geri çevirdi ("kabul ettin" diyordu)
		await _yuvarla(_ball, [Vector3(x0 + 0.4, y0, -0.7), yer.call(-24.95, -0.5), yer.call(-23.6, 0.1), yer.call(-22.0, 0.35), _geri_yeri(r)], 1.5, r)
		Vfx.dust(self, _ball.global_position, 0.3)
	_takoz(false)


func _decide(accept: bool) -> void:
	if not _ball_waiting or _ball_decision != "":
		return
	_ball_decision = "accept" if accept else "reject"


var _kacis_soz := false

func _runaway_ball() -> void:
	phase = "runaway"
	hud.bark("SPK_MASON", "D34O_M_RUN", 3.0)
	# Takozun üstünden sıçrar, masanın açık yanından yere düşer (yarım metre öteye ışınlanıyordu); takozu kimse çekmedi
	var b0 := _ball.global_position
	var b1 := _gy(Vector3(-24.75, 0, 0.55)) + Vector3(0, 0.34, 0)
	var ziplat := _ball.create_tween()
	ziplat.tween_method(func(k: float): _ball.global_position = b0.lerp(b1, k) + Vector3(0, sin(k * PI) * 0.35, 0), 0.0, 1.0, 0.6)
	await ziplat.finished
	Audio.sfx_at("gulle_yer", _ball, 2.5, 0.90)
	Vfx.dust(self, b1, 0.6)
	if not _kacis_soz:      # her kaçan güllede aynı söz yineleniyordu
		_kacis_soz = true
		hud.bark("SPK_TOLGA", "D34O_T_RUN", 3.0)
	_run_yon = Vector3(EdirneYard.FIRE.x - b1.x, 0, EdirneYard.FIRE.z - b1.z).normalized()
	_runaway = true
	_run_v = 1.0
	_run_t = 0.0
	var bot_done := false
	while _runaway:
		await get_tree().process_frame
		hud.set_objective(tr("UI_OBJ34O_RUNAWAY"), _ball.global_position + Vector3(0, 0.8, 0))
		hud.set_prompt(tr("UI_PROMPT34O_CHOCK") if _onunde() else "")
		if GameState.autotest and _variant() != "bad" and not bot_done and _run_t > 0.8:
			bot_done = true
			player.global_position = _ball.global_position + Vector3(0.9, 0.0, 1.6)
			_try_chock()
	hud.set_prompt("")
	hud.set_objective("")
	phase = "balls"


## Takoz güllenin önünden atılır: arkasında ya da yanında duran oyuncu durduramaz
func _onunde() -> bool:
	if not is_instance_valid(_ball):
		return false
	var v := player.global_position - _ball.global_position
	v.y = 0.0
	return v.length() < 2.2 and v.dot(_run_yon) > 0.35 * v.length()


func _roll_runaway(delta: float) -> void:
	_run_t += delta
	_run_v = minf(7.0, _run_v + delta * 1.6)
	var p := _ball.global_position
	var to := EdirneYard.FIRE
	var dir := Vector3(to.x - p.x, 0, to.z - p.z)
	var d := dir.length()
	dir = dir / maxf(d, 0.01)
	_run_yon = dir
	p += dir * _run_v * delta
	# Tümsekte seker
	var bump := 0.12 * absf(sin(_run_t * 5.0)) * (_run_v / 7.0)
	p.y = EdirneYard.ground_y(p.x, p.z) + 0.34 + bump
	_ball.global_position = p
	(_ball.get_node("Mesh") as Node3D).rotation.x += _run_v * delta / 0.34
	# Karda iz
	if Engine.get_process_frames() % 6 == 0:
		var tr_m := preload("res://scripts/level/karadan_kit.gd").leke(self, Vector3(p.x, EdirneYard.ground_y(p.x, p.z) + 0.02, p.z), Vector2(0.55, 1.5), Color(0.42, 0.45, 0.52, 0.55),
			atan2(dir.x, dir.z))      # karda oluk izi (gri kutucuklardı)
		get_tree().create_timer(20.0, false).timeout.connect(tr_m.queue_free)
	# Oyuncuya çarpma
	if player.global_position.distance_to(p) < 0.8 and _run_v > 2.0:
		player.hurt(20.0, p)
		player.stagger(1.2)
		_run_v *= 0.6
	if d < 1.8:
		# Ateşe çarptı: kıvılcım, işçiler kaçar
		_runaway = false
		Vfx.sparks(self, to + Vector3(0, 0.5, 0), 2.0)      # odunlar dağılır, köz saçılır (alev topu patlıyordu)
		Vfx.dust(self, to + Vector3(0, 0.4, 0), 1.4)
		Audio.sfx("kalas", -5.5, 0.90)
		for w: Person in _fire_men:
			w.set_activity("")
			var away := (w.position - to).normalized() * 4.0
			away.y = 0.0
			w.rotation.y = atan2(away.x, away.z)
			w.create_tween().tween_property(w, "position", _gy(w.position + away), 1.2)
			w.look_target = player


func _try_chock() -> void:
	if not _runaway or not is_instance_valid(_ball):
		return
	if not _onunde():
		return
	_runaway = false
	runaway_stopped += 1
	calls_ok += 1
	# Takoz önüne atılır, gülle durur; kar püskürür
	var p := _ball.global_position
	# Takoz elden atılır, yay çizip güllenin önüne düşer (güllenin önünde kendiliğinden beliriyordu)
	player.hand_gesture("throw")
	var ck_to := _gy(p + _run_yon * 0.43) + Vector3(0, 0.1, 0)
	var ck := Node3D.new()
	add_child(ck)
	ck.rotation.y = atan2(_run_yon.x, _run_yon.z)
	ck.global_position = player.camera.global_transform * Vector3(0.2, -0.3, -0.5)
	Props.prism(ck, Vector3(0.6, 0.22, 0.28), Vector3.ZERO, Color("4a3424"))
	# G38: yontulmuş meşe takoz; kama ucu güllenin altına (−Z) bakar
	EsyaModel.k38_el(ck, "takoz", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.9, 1.0, 1.0)), Vector3.ZERO))
	if not Stage.fast():
		var ck_from := ck.global_position
		var ctw := create_tween()
		ctw.tween_method(func(t: float):
			if is_instance_valid(ck):
				ck.global_position = ck_from.lerp(ck_to, t) + Vector3(0, sin(t * PI) * 0.8, 0), 0.0, 1.0, 0.35)
		await ctw.finished
	ck.global_position = ck_to
	Vfx.dust(self, p, 0.7)
	Audio.sfx("kalas", -7.0, 1.04)
	player.shake(0.3)
	hud.bark("SPK_MASON", "D34O_M_STOP", 3.0)
	# Gülle ve takoz durduğu yerde kalır; ateştekiler el sallar (gülle o an yok oluyordu)
	for w: Person in _fire_men:
		w.look_target = player
		w.emote("wave")


# ================================================================ 3. tellal ve kızaklar

var _folk: Array = []          # [{"p": Person, "kind": "adult"|"kid", "state": "field"|"saved"|"sled", ...}]
var _crowd_left := 0.0
var _ice_t := 0.0
var _down_t := 0.0


## Bölümün başından beri sahada gezinen halk ve yamaçta kızak kayan çocuklar (tellaldan önce karartmada beliriyorlardı)
func _saha_halki() -> void:
	# Tehlike alanındakiler: dört yetişkin, iki kızaklı çocuk
	var specs := [
		[{"coat": Color("7a3a3a"), "pants": Color("4a3a3a"), "hat": "scarf", "skin": Color("d8a888"), "female": true}, "woman", Vector3(-4.0, 0, 22.0)],
		[{"coat": Color("5a5a4a"), "pants": Color("4a4a3a"), "hat": "turban", "beard": true, "hair": Color("c8c4b8"), "skin": Color("c89070")}, "old", Vector3(8.0, 0, 34.0)],
		[{"coat": Color("6a4a2a"), "pants": Color("4a3a2a"), "hat": "bork", "mustache": true, "skin": Color("c89070")}, "carter", Vector3(-10.0, 0, 48.0)],
		[{"coat": Color("4a6a5a"), "pants": Color("4a4a3a"), "hat": "bork", "skin": Color("d0a07a")}, "boy", Vector3(12.0, 0, 60.0)],
	]
	for s: Array in specs:
		var p := Person.new(s[0])
		p.set_meta("no_talk", true)
		# 0.99.137: Edirne halkı (Osmanlı): kadın, sarıklı ihtiyar esnaf, arabacı, delikanlı (kadro modeli tipi; Kentli
		# konuşanı burada Bizans sivili değil)
		p.set_meta("gderi_tip", {"woman": "osm_kadin", "old": "osm_esnaf", "carter": "osm_isci", "boy": "osm_isci"}[s[1]])
		if s[1] == "woman":
			p.set_meta("spk", "SPK_WOMAN")
			p.equip("basket")
		elif s[1] == "carter":
			p.equip("plank")
		elif s[1] == "old":
			p.set_meta("spk", "SPK_TOWNSMAN")     # "Murad Han'ın toplarını da gördüm"
		add_child(p)
		p.position = _gy(s[2])
		_folk.append({"p": p, "kind": "adult", "who": s[1], "state": "field", "home": s[2], "t": randf() * 6.0})
	for k in 2:
		var kid := Person.new({"coat": [Color("b3462d"), Color("3a6a9a")][k], "pants": Color("4a3a2a"), "hat": "bork", "skin": Color("d8a888"), "child": true})
		kid.set_meta("gderi_tip", "osm_cocuk")      # G25b: kadro modeli tipi
		kid.set_meta("no_talk", true)
		add_child(kid)
		var sled := Node3D.new()
		add_child(sled)
		# Çocuk kızağı: kıvrık burunlu iki ayak, üç kiriş, dört tahta, çekme ipi (üç kutuydu)
		var ky: Array = []
		for sx: float in [-0.2, 0.2]:
			ky.append([Vector3(sx, 0.035, -0.55), Vector3(sx, 0.035, 0.45), 0.022])
			ky.append([Vector3(sx, 0.035, 0.44), Vector3(sx, 0.12, 0.62), 0.021])
			ky.append([Vector3(sx, 0.12, 0.61), Vector3(sx, 0.24, 0.68), 0.019])
			for z: float in [-0.4, 0.0, 0.36]:
				ky.append([Vector3(sx, 0.03, z), Vector3(sx, 0.13, z), 0.017])
		for z: float in [-0.4, 0.0, 0.36]:
			ky.append([Vector3(-0.25, 0.125, z), Vector3(0.25, 0.125, z), 0.018])
		ky.append([Vector3(-0.24, 0.235, 0.675), Vector3(0.24, 0.235, 0.675), 0.017])
		preload("res://scripts/level/mutfak.gd").direkler(sled, ky, Color("5e452e"), 340 + k)
		var kt: Array = []
		for j in 4:
			kt.append([Vector3(0.112, 0.022, 1.0 + 0.04 * (j % 2)), Vector3(-0.18 + j * 0.12, 0.155, -0.03), Color("8a6844").darkened(0.08 * ((j + k) % 3)), Vector3.ZERO])
		preload("res://scripts/level/mutfak.gd").kalaslar(sled, kt)
		Stage.rope(sled, Vector3(-0.2, 0.235, 0.68), Vector3(0.2, 0.235, 0.68), 0.32, 0.009)
		_folk.append({"p": kid, "kind": "kid", "state": "slide", "sled": sled, "s": 0.35 + k * 0.45, "lane": -1.6 + k * 3.2, "t": 0.0})


var _davul: DrumBeat

## Tellal ile davulcu baştan ipin arkasında, kalabalığın ucunda bekler (sırası gelince oyuncunun 15 m önünde yoktan beliriyorlardı);
## davul sırası gelene dek susar
func _tellal_kur() -> void:
	herald = Person.new({"coat": Color("2a5a8a"), "pants": Color("e8e0d0"), "hat": "turban", "beard": true, "skin": Color("c89070")})
	herald.set_meta("spk", "SPK_HERALD")
	add_child(herald)
	herald.position = _gy(Vector3(-15.0, 0, -10.2))      # ipin arkasında yürür ("ipin önüne geçmeyin" derken önündeydi)
	drummer = _worker(Color("8a2b22"))
	drummer.position = _gy(Vector3(-16.5, 0, -10.2))
	_davul = DrumBeat.attach(drummer)      # göğüste davul, tokmak ve çubuk gerçekten deriye iner
	_davul.set_process(false)


func _crowd() -> void:
	phase = "crowd_intro"
	_davul.set_process(true)
	for n: Person in [herald, drummer]:
		var yt := n.create_tween()
		yt.tween_property(n, "position", _gy(n.position + Vector3(30.0, 0, 0)), 40.0)
		yt.tween_callback(func(): n.rotation.y = 0.0)
		n.set_meta("yuruyus", [yt])
	for n: Person in [herald, drummer]:
		n.rotation.y = PI * 0.5
	hud.bark("SPK_HERALD", "D34O_HR_01", 5.0)
	get_tree().create_timer(6.0, false).timeout.connect(func(): hud.bark("SPK_HERALD", "D34O_HR_02", 5.0))
	phase = "crowd"
	player.frozen = false
	hud.marker.hide_near = 1.6
	_crowd_left = CROWD_TIME
	var kids_said := false
	var yolda := 0.0
	var muhafiz := false
	var bot_t := 0.0
	while _crowd_left > 0.0 and crowd_saved < 6:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		# Süre oluktan sahaya varınca işler (eskiden karartmayla sahanın başına konuyordu)
		if GameState.autotest or crowd_saved > 0 or yolda > 14.0 or player.global_position.x > -14.0 or player.global_position.z > 14.0:
			_crowd_left -= dt
		else:
			yolda += dt
		# Süre azalınca iki muhafız kalanlara koşar: son sözde "Muhafızlar, çekin şunları!" deniyor, ortada muhafız yoktu
		if not muhafiz and _crowd_left < 12.0 and not GameState.autotest:
			muhafiz = true
			_muhafiz_kos()
		_muhafiz_izle(dt)
		var hd := _nearest_folk()
		hud.set_objective(tr("UI_OBJ34O_KIZAK" if hd[1] else "UI_OBJ34O_CROWD") % [crowd_saved, 6, ceili(_crowd_left)], hd[0])
		if not kids_said and player.global_position.z > 30.0:
			kids_said = true
			hud.bark("SPK_TOLGA", "D34O_T_KIDS", 3.5)
		if GameState.autotest:
			bot_t += dt
			if bot_t > 1.2:
				bot_t = 0.0
				_bot_crowd_step()
	if crowd_saved < 6:
		hud.bark("SPK_URBAN", "D34O_U_LATE", 4.0)
		for f: Dictionary in _folk:
			if f["state"] != "saved":
				gec_kalan += 1
				f["gec"] = true
				_send_behind(f)
				_muhafiz_gotur(f)
		_muhafiz_don()
	else:
		hud.bark("SPK_TOLGA", "D34O_T_CROWD_OK", 3.5)
	phase = "crowd_done"
	hud.marker.hide_near = ObjectiveMarker.HIDE_NEAR
	balance.visible = false
	hud.set_prompt("")
	hud.set_objective("")
	# Geç kaldıysa muhafızların onları ipin arkasına götürüşü görülür (üç saniyede kesiliyor, adamlar topun önünde kalıyordu)
	var bt := 0.0
	while bt < 3.0 or (bt < 7.5 and gec_kalan > 0 and not _yuruyen.is_empty() and not GameState.autotest):
		await get_tree().process_frame
		if not get_tree().paused:
			bt += get_process_delta_time()
	player.frozen = true


## En yakın kurtarılacak kişi: [işaretin yeri, inen kızak mı]. Kızak inerken işaret yolunun dibinde durur: orada kesilir
## (işaret tepeye çıkmış kızağı gösteriyor, orada ne istem çıkıyor ne tuş çalışıyordu)
func _nearest_folk() -> Array:
	var best := Vector3.ZERO
	var kizak := false
	var bd := INF
	for f: Dictionary in _folk:
		if f["state"] == "saved":
			continue
		var p: Vector3 = (f["p"] as Node3D).global_position
		var d := p.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = p + Vector3(0, 2.0, 0)
			kizak = f["kind"] == "kid" and f["state"] == "slide"
			if kizak and float(f["s"]) < 0.7:
				var q := (EdirneYard.SLED_TOP + Vector3(float(f["lane"]), 0, 0)).lerp(EdirneYard.POND + Vector3(float(f["lane"]), 0, -1.0), 0.7)
				best = Vector3(q.x, EdirneYard.ground_y(q.x, q.z) + 1.2, q.z)
	return [best, kizak]


const SOY_MENZIL := 3.1      # halka seslenme uzaklığı


func _crowd_tick(delta: float) -> void:
	var prompt := ""
	for f: Dictionary in _folk:
		var p: Person = f["p"]
		if f["state"] == "saved":
			continue
		if f["kind"] == "adult":
			# Alanda gezinir: yakın bir yere yürür (yürüyüş adımıyla), durup bakınır, yine yürür. Eskiden yavaş bir
			# daire çizerek durmadan kayıyorlardı.
			var h: Vector3 = f["home"]
			var ara := (p.global_position - player.global_position) * Vector3(1, 0, 1)
			if phase == "crowd" and ara.length() < SOY_MENZIL:
				# Yanına gelinince durup oyuncuya döner; dibine girilirse bir adım geri çekilir (başörtüsü ekranı kaplıyordu)
				p.rotation.y = lerp_angle(p.rotation.y, atan2(-ara.x, -ara.z), minf(1.0, delta * 6.0))
				if ara.length() < 1.75:
					p.position = _gy(p.position + ara.normalized() * minf(1.75 - ara.length(), 1.9 * delta))
				prompt = "UI_PROMPT34O_SHOO"
				continue
			if not f.has("goal"):
				f["goal"] = h
				f["wait"] = randf_range(0.0, 2.0)
			if float(f["wait"]) > 0.0:
				f["wait"] = float(f["wait"]) - delta
				if float(f["wait"]) <= 0.0:
					f["goal"] = h + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-2.5, 2.5))
			else:
				var g: Vector3 = f["goal"]
				var mv := Vector3(g.x - p.position.x, 0, g.z - p.position.z)
				var step := 1.15 * delta
				if mv.length() <= step:
					p.position = _gy(Vector3(g.x, 0, g.z))
					f["wait"] = randf_range(1.5, 3.5)
				else:
					p.rotation.y = atan2(mv.x, mv.z)
					p.position = _gy(p.position + mv.normalized() * step)
		else:
			_kid_tick(f, delta)
			if f["state"] == "slide" and float(f["s"]) > 0.55 and (f["sled"] as Node3D).global_position.distance_to(player.global_position) < 2.2:
				prompt = "UI_PROMPT34O_SLED"
			elif f["state"] == "climb" and p.global_position.distance_to(player.global_position) < 2.5:
				prompt = "UI_PROMPT34O_SHOO"      # yokuşu çıkan çocukla konuşulur
	if phase != "crowd":
		return
	hud.set_prompt(tr(prompt) if prompt != "" else "")
	_ice(delta)


func _kid_tick(f: Dictionary, delta: float) -> void:
	var p: Person = f["p"]
	var sled: Node3D = f["sled"]
	var lane: float = f["lane"]
	var top := EdirneYard.SLED_TOP + Vector3(lane, 0, 0)
	var bot := EdirneYard.POND + Vector3(lane, 0, -1.0)
	match String(f["state"]):
		"slide":
			# Yamaçtan aşağı: hızlanarak; dipte birikintiye varınca yukarı yürür
			f["s"] = minf(1.0, float(f["s"]) + delta * (0.06 + 0.12 * float(f["s"])))
			var q := top.lerp(bot, float(f["s"]))
			q.y = EdirneYard.ground_y(q.x, q.z)
			sled.global_position = q
			sled.look_at(q + (bot - top).normalized(), Vector3.UP, true)
			p.global_position = q + Vector3(0, 0.12, 0)
			p.rotation = sled.rotation
			p.set_activity("sit")
			if int(Engine.get_process_frames()) % 8 == 0:
				Vfx.dust(self, q, 0.15)
			if float(f["s"]) >= 1.0:
				f["state"] = "climb"
				f["s"] = 1.0
		"climb":
			f["s"] = maxf(0.0, float(f["s"]) - delta * 0.05)
			var q2 := top.lerp(bot, float(f["s"])) + Vector3(0.9, 0, 0)
			q2.y = EdirneYard.ground_y(q2.x, q2.z)
			p.set_activity("")
			p.global_position = q2
			p.rotation = Vector3(0, PI, 0)
			sled.global_position = q2 + Vector3(0.6, 0, 0.6)
			if float(f["s"]) <= 0.0:
				f["state"] = "slide"


func _try_shoo() -> void:
	for f: Dictionary in _folk:
		if f["state"] == "saved":
			continue
		var p: Person = f["p"]
		if f["kind"] == "adult" and p.global_position.distance_to(player.global_position) < SOY_MENZIL + 0.1:
			_save(f)
			return
		if f["kind"] == "kid" and f["state"] == "climb" and p.global_position.distance_to(player.global_position) < 2.5:
			_save(f)
			return
		if f["kind"] == "kid" and f["state"] == "slide" and float(f["s"]) > 0.55 and (f["sled"] as Node3D).global_position.distance_to(player.global_position) < 2.2:
			# Kızak durur, yan döner; çocuk kalkar, silkinir, ipe koşar
			var sled: Node3D = f["sled"]
			sled.create_tween().tween_property(sled, "rotation:y", sled.rotation.y + 1.4, 0.4)
			Vfx.dust(self, sled.global_position, 0.6)
			Audio.sfx("agir_otur", -8.0, 1.14)
			_save(f)
			return


func _save(f: Dictionary) -> void:
	f["state"] = "saved"
	crowd_saved += 1
	var p: Person = f["p"]
	match String(f.get("who", "")):
		"woman":
			hud.bark("SPK_WOMAN", "D34O_W_01", 3.0)
			get_tree().create_timer(3.2, false).timeout.connect(func(): hud.bark("SPK_TOLGA", "D34O_T_W1", 3.0))
			get_tree().create_timer(6.4, false).timeout.connect(func(): hud.bark("SPK_WOMAN", "D34O_W_02", 2.5))
		"old":
			hud.bark("SPK_TOWNSMAN", "D34O_TW_01", 4.0)
	_send_behind(f)


var _behind_spots: Array[Vector3] = []


func _send_behind(f: Dictionary) -> void:
	f["state"] = "saved"
	var p: Person = f["p"]
	p.set_activity("")
	p.rotation = Vector3.ZERO
	var to := _gy(Vector3(randf_range(-10.0, 6.0), 0, randf_range(-14.0, -11.0)))
	# Hâlâ yolda olan bir öncekinin hedefi de dolu sayılır: clear_spot yalnız varmış olanları görür (CI'da 34o: iki
	# kurtarılan art arda gönderilince aynı noktaya varıp iç içe duruyordu, VISAUDIT overlap)
	for tries in 8:
		var free := true
		for q: Vector3 in _behind_spots:
			if Vector2(q.x - to.x, q.z - to.z).length() < 1.3:
				free = false
				break
		if free:
			break
		to = _gy(Vector3(randf_range(-10.0, 6.0), 0, randf_range(-14.0, -11.0)))
	to = _gy(Person.clear_spot(get_tree(), to, p))      # ipin arkasındaki kalabalıktan birinin içine varmasın
	_behind_spots.append(to)
	f["to"] = to
	_yuruyen.append({"p": p, "yol": _ipe_yol(p.global_position, to), "hiz": 3.2})


var gec_kalan := 0                   # süre dolunca muhafızların çektiği
var _yuruyen: Array = []             # ipin arkasına koşanlar ve muhafızlar: {"p", "yol": [noktalar], "hiz"}
var _muhafizlar: Array[Person] = []


## Çukurun, topun ve çatının çevresinden dolaşan yol (kurtarılanlar topun içinden dümdüz kayıyordu)
func _ipe_yol(p: Vector3, to: Vector3) -> Array:
	var l: Array = []
	if p.z > -7.0:
		var yan := 8.6 if p.x > 0.0 else -8.6
		if p.z > 10.0:
			l.append(Vector3(yan, 0, 9.6))
		l.append(Vector3(yan, 0, -7.6))
	l.append(to)
	return l


func _halk_yurut(dt: float) -> void:
	for y: Dictionary in _yuruyen.duplicate():
		var p: Person = y["p"]
		var yol: Array = y["yol"]
		if not is_instance_valid(p) or yol.is_empty():
			_yuruyen.erase(y)
			if is_instance_valid(p):
				p.rotation.y = 0.0
				p.look_target = level.gun
			continue
		var v: Vector3 = (yol[0] as Vector3) - p.global_position
		v.y = 0.0
		var ad: float = float(y["hiz"]) * dt
		if v.length() <= ad:
			p.global_position = _gy(yol[0])
			yol.pop_front()
			continue
		p.rotation.y = atan2(v.x, v.z)
		p.global_position = _gy(p.global_position + v.normalized() * ad)


func _muhafiz_yap(at: Vector3) -> Person:
	var m := _worker(Color("b3262d"))
	m.set_meta("gderi_tip", "osm_azap")
	m.global_position = _gy(at)
	_muhafizlar.append(m)
	return m


## İki muhafız ipin arkasından kalanlara koşar
func _muhafiz_kos() -> void:
	var kalan: Array = _folk.filter(func(f: Dictionary) -> bool: return f["state"] != "saved")
	if kalan.is_empty():
		return
	for k in 2:
		var m := _muhafiz_yap(Vector3(-11.0 + k * 20.0, 0, -9.9))
		var h: Vector3 = (kalan[k % kalan.size()]["p"] as Node3D).global_position
		var l := [Vector3(-8.6 if k == 0 else 8.6, 0, -7.6)]
		if h.z > 9.6:
			l.append(Vector3(-8.6 if k == 0 else 8.6, 0, 9.6))
		l.append(h + Vector3(1.2 if k == 0 else -1.2, 0, -1.2))
		_yuruyen.append({"p": m, "yol": l, "hiz": 5.2})
		_muhafiz_is.append({"m": m, "f": kalan[k % kalan.size()], "t": 0.0})


var _muhafiz_is: Array = []      # sahadaki muhafızlar: {"m", "f": başına gittiği kişi, "t": sıradaki işaretine kalan}


func _yolda(p: Person) -> bool:
	return _yuruyen.any(func(y: Dictionary) -> bool: return y["p"] == p)


func _yol_ver(p: Person, yol: Array, hiz: float) -> void:
	for y: Dictionary in _yuruyen.duplicate():
		if y["p"] == p:
			_yuruyen.erase(y)
	_yuruyen.append({"p": p, "yol": yol, "hiz": hiz})


## Varan muhafız kişiye ipin arkasını gösterir (yanına varıp topa bakarak duruyordu); onu Tolga gönderdiyse sıradaki kalana
## koşar, kimse kalmadıysa kendi de ipin arkasına çıkar. Kişiyi süre dolmadan götürmez: sayı oyuncunundur.
func _muhafiz_izle(dt: float) -> void:
	for g: Dictionary in _muhafiz_is.duplicate():
		var m: Person = g["m"]
		if not is_instance_valid(m):
			_muhafiz_is.erase(g)
			continue
		if g["f"]["state"] == "saved":
			var kalan: Array = _folk.filter(func(f: Dictionary) -> bool: return f["state"] != "saved")
			if kalan.is_empty():
				_muhafiz_is.erase(g)
				_yol_ver(m, _ipe_yol(m.global_position, _gy(Vector3(m.global_position.x, 0, -10.6))), 3.6)
				continue
			g["f"] = kalan[0]
			_yol_ver(m, [(kalan[0]["p"] as Node3D).global_position + Vector3(1.2, 0, -1.2)], 5.2)
		elif not _yolda(m):
			m.face_toward((g["f"]["p"] as Node3D).global_position)
			g["t"] = float(g["t"]) - dt
			if float(g["t"]) <= 0.0:
				g["t"] = 2.8
				m.emote("point")


## Süre doldu: kişinin başındaki muhafız onu kolundan tutar, yanı başında ipin arkasına götürür
func _muhafiz_gotur(f: Dictionary) -> void:
	for g: Dictionary in _muhafiz_is.duplicate():
		if g["f"] == f and is_instance_valid(g["m"]):
			_muhafiz_is.erase(g)
			var m: Person = g["m"]
			Stage.reach(m, (f["p"] as Node3D).global_position + Vector3(0, 1.2, 0), 0.6)
			_yol_ver(m, _ipe_yol(m.global_position, _gy((f["to"] as Vector3) + Vector3(0.8, 0, 0.9))), 3.2)
			return


## Kişisi kalmayan muhafız da topun önünde durmaz
func _muhafiz_don() -> void:
	for g: Dictionary in _muhafiz_is:
		if is_instance_valid(g["m"]):
			_yol_ver(g["m"], _ipe_yol((g["m"] as Node3D).global_position, _gy(Vector3(9.0, 0, -10.6))), 3.6)
	_muhafiz_is.clear()


func _bot_crowd_step() -> void:
	for f: Dictionary in _folk:
		if f["state"] == "saved":
			continue
		if f["kind"] == "adult":
			player.global_position = (f["p"] as Node3D).global_position + Vector3(1.2, 0.05, 0)
			_try_shoo()
			return
		if f["kind"] == "kid" and f["state"] == "slide" and float(f["s"]) > 0.6:
			player.global_position = (f["sled"] as Node3D).global_position + Vector3(1.2, 0.05, 0.6)
			_try_shoo()
			return


## Buzlu birikinti: üstünde kayarsın (denge); düşersen 3 sn yerdesin
func _ice(delta: float) -> void:
	var p := player.global_position
	var on := Vector2(p.x - EdirneYard.POND.x, p.z - EdirneYard.POND.z).length() < EdirneYard.POND_R
	if _down_t > 0.0:
		_down_t -= delta
		if _down_t <= 0.0:
			player.frozen = false
		return
	if on and not GameState.autotest:
		if not balance.visible:
			balance.visible = true
			balance.show_keys = true
			balance.label_text = tr("UI_34O_DENGE")      # çıkrıktan kalan "Namlunun eğimi" yazıyordu
			balance.value = randf_range(-0.2, 0.2)
			_ice_t = 0.0
			hud.bark("SPK_TOLGA", "D34O_T_ICE", 2.5)
		_ice_t += delta
		balance.value += (signf(balance.value) * 0.9 + randf_range(-0.5, 0.5)) * delta
		# A ibreyi sola, D sağa çeker (bütün denge göstergelerinde aynı yön)
		balance.value += Input.get_axis("move_left", "move_right") * 1.8 * delta
		player.global_position += Vector3(sin(_ice_t * 2.0), 0, cos(_ice_t * 1.3)) * 0.8 * delta
		if absf(balance.value) >= 1.0:
			balance.visible = false
			player.frozen = true
			player.hurt(5.0, Vector3.INF, true)
			Vfx.dust(self, p, 0.6)
			_down_t = 3.0
	elif balance.visible:
		balance.visible = false


# ================================================================ 4. deneme atışı

var _smoke_t := 0.0
var _smoke_on := false
var _primed := 0.0
var _puff_t := 0.0
var _grace := 0.0
var _horses: Array[Horse] = []


func _test_shot() -> void:
	phase = "shot"
	await hud.fade_to(1.0, 0.8)
	level.make_afternoon()
	await hud.card([[tr("UI_CH34O_SHOT"), 26, Color("f2e6c9")]], 2.2)
	hud.clear_card()
	_yuruyen.clear()
	for f: Dictionary in _folk:
		var fp := f["p"] as Person
		fp.visible = f["kind"] == "adult"
		if f.has("sled"):
			(f["sled"] as Node3D).visible = false
		if not f.has("to") or f["kind"] != "adult":
			continue
		var yer: Vector3 = f["to"]
		if yer.x > -7.5 and yer.x < -2.0:      # Sultan'ın durduğu yerin önü açık kalır
			yer = _gy(Person.clear_spot(get_tree(), _gy(yer + Vector3(-6.0, 0, 0)), fp))
		fp.global_position = yer
		fp.rotation.y = 0.0
		if f.get("gec", false) and not Stage.fast():      # kurtarılmayan: sahne açılırken muhafız onu ipin önünden çekiyor
			var on := Vector3(yer.x, 0, -3.6 - randf() * 1.6)
			if absf(on.x) < 5.0:
				on.x = 5.0 * (1.0 if on.x >= 0.0 else -1.0)
			fp.global_position = _gy(on)
			_yuruyen.append({"p": fp, "yol": [yer], "hiz": 1.9})
			var m := _muhafizlar.pop_front() as Person if not _muhafizlar.is_empty() else _muhafiz_yap(on)
			_muhafizlar.erase(m)      # yeni kurulan listeye giriyor: sonraki kişiye de o veriliyordu
			m.global_position = _gy(on + Vector3(0.75, 0, 0.2))
			_yuruyen.append({"p": m, "yol": [yer + Vector3(0.75, 0, 0.9)], "hiz": 1.9})
	for i in _muhafizlar.size():
		_muhafizlar[i].global_position = _gy(Vector3(8.0 + i * 1.4, 0, -10.6))
		_muhafizlar[i].rotation.y = 0.0
	# Sultan ve maiyeti: atlılar ipin arkasına gelir
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true, "robe": Color("c8323a"),
		"hair": Color("2a1e14"), "skin": Color("e0b08a")})
	fatih.set_meta("spk", "SPK_FATIH")
	for k in 3:
		var h := Horse.new(Color("f2efe8") if k == 0 else Color("6a4a3a"), Color("b3262d") if k == 0 else Color("2a4a6a"), "at_sultan" if k == 0 else "at")
		add_child(h)
		h.position = _gy(Vector3(-40.0 - k * 3.0, 0, -22.0 - k * 2.0))
		_horses.append(h)
		if k == 0:
			h.mount(fatih)
		else:
			var r := Person.new({"coat": Color("2a4a6a"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("c89070")})
			r.set_meta("no_talk", true)
			h.mount(r)
		var to := _gy(EdirneYard.SULTAN_SPOT + Vector3(-k * 2.6, 0, -k * 1.8))
		var bas := _gy(h.position.lerp(to, 0.35))      # 6 sn'de tırısla (4 m/sn) gelir; adım gidilen yolla aynı
		h.position = bas
		h.look_at(Vector3(to.x, h.position.y, to.z), Vector3.UP, true)
		h.speed = bas.distance_to(to) / 6.0
		var tw := h.create_tween()
		tw.tween_method(func(t: float): h.position = _gy(bas.lerp(to, t)), 0.0, 1.0, 6.0)
		tw.tween_callback(func():
			h.speed = 0.0
			h.rotation.y = 0.0)
	player.global_position = _gy(Vector3(2.8 if GameState.autotest else -2.9, 0, -1.0 if GameState.autotest else -2.6)) + Vector3(0, 0.05, 0)      # topun Sultan yanı: gelişi namlunun arkasında kalıyordu
	player.face(level.gun.global_position if GameState.autotest else EdirneYard.SULTAN_SPOT + Vector3(0, 1.6, 0))      # Sultan'ın gelişi görülür
	urban.position = _gy(Vector3(-2.2, 0, -5.4))
	urban.look_target = fatih      # gelen Sultan'a döner (Sultan ona seslenirken Tolga'ya bakıyordu)
	Stage.face(urban, _gy(EdirneYard.SULTAN_SPOT))
	# Atış hattında ve topun dibinde kimse kalmaz: ustalar ve tellal da ipin arkasında (ustabaşı namlunun önünde duruyordu)
	var arka := [_workers[0], _workers[1], foreman, mason, _itici, herald, drummer]
	for i in arka.size():
		var w: Person = arka[i]
		for tw: Tween in w.get_meta("yuruyus", []):
			if tw.is_valid():
				tw.kill()
		if w != drummer:
			w.set_activity("")
			w.drop_tools()
		w.look_target = level.gun
		w.global_position = _gy(Person.clear_spot(get_tree(), _gy(Vector3(2.6 + i * 1.35, 0, -10.3 - 0.35 * (i % 2))), w))
		w.rotation.y = 0.0
	_atis_gullesi()
	_setup_crew()      # perde açılmadan: makara sehpası, barut ve tapa oyuncunun önünde birden beliriyordu
	_makara_adamlari()
	await hud.fade_to(0.0, 0.8)
	if not GameState.autotest:      # doldurma, Sultan atını durdurup ilk sözü söyleyince başlar
		player.frozen = false
		await get_tree().create_timer(3.4, false).timeout
		hud.bark("SPK_FATIH", "D34O_F_01", 4.5)
		await get_tree().create_timer(3.0, false).timeout
	drill.start(0.3, 0.16)
	# Doldururken Sultan ve Urban konuşur (bark)
	var lines := [["SPK_FATIH", "D34O_F_01"], ["SPK_URBAN", "D34O_U_F1"], ["SPK_FATIH", "D34O_F_02"], ["SPK_URBAN", "D34O_U_F2"],
		["SPK_TOLGA", "D34O_T_SULTAN" if GameState.chapter_outcomes.has(12) else "D34O_T_SULTAN_ALT"]]
	var line_t := 6.0
	if not GameState.autotest:
		lines.pop_front()
		line_t = 2.0
	var jam_said := false
	var t := 0.0
	# Sınır yalnız testte ve gülle atılmışken işlemez: süre ekranda yazmıyor, dolunca atış yapılmadan "kısa düştü" deniyor,
	# ateş almama sahnesi arkada sürüyordu (öteki top bölümleri de sınırsız)
	while drill.active and (not GameState.autotest or t < 240.0 or crew.state in ["fly", "done"]):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		line_t -= dt
		_makara_tick()
		if phase == "fire" and crew.feedback != "":
			drill.visible = true      # "İSABET!" yazısı
		if line_t <= 0.0 and not lines.is_empty() and crew.state != "fly":
			line_t = 5.0
			var ln: Array = lines.pop_front()
			hud.bark(ln[0], ln[1], 4.5)
			if String(ln[1]).begins_with("D34O_U_F"):      # padişaha dönük konuşur (Tolga'ya bakıyordu)
				urban.look_target = fatih
				urban.face_toward(fatih.global_position)
		if jam and crew.state == "ram" and not jam_said:
			jam_said = true
			hud.bark("SPK_URBAN", "D34O_U_JAM", 4.0)
	if drill.active:
		drill.stop()
	var at: Vector3 = drill.last_impact
	var post := level.post.global_position
	hit = at != Vector3.INF and Vector2(at.x - post.x, at.z - post.z).length() < HIT_DIST
	print("SHOT %s at=%s" % ["hit" if hit else "short", at]) if GameState.autotest else null
	# Düşüş: toprak ve kar sütunu, krater
	if at != Vector3.INF:
		_dusus_tozu(at)
		# Taş gülle patlamaz: kar ve kopan toprak bir kule gibi fışkırır, geri yağar (alev topu çıkıyordu)
		for q: Array in [[44, Vector2(14.0, 27.0), 16.0, Vector2(0.35, 1.0)], [36, Vector2(7.0, 16.0), 42.0, Vector2(0.25, 0.7)]]:
			Vfx._burst(self, at + Vector3(0, 0.4, 0), q[0], Vfx._kirik(3), Vfx._grad([Color("e8ecf0"), Color("7a6148"), Color("54402e")]),
				3.4, q[1], q[2], Vector3(0, -10.5, 0), q[3])
		preload("res://scripts/level/karadan_kit.gd").krater(self, at, 1.35, Color("5a4634"), 34)      # savrulmuş toprak halkası (düz kahverengi diskti)
	await get_tree().create_timer(2.5, false).timeout
	# "Kısa düştü" yalnız gerçekten kısa düşene; uzun ve yandan ıskada yönü ekrandaki ölçü söyler
	if hit or at == Vector3.INF or crew.miss_dir == "short":
		hud.bark("SPK_URBAN", "D34O_U_HIT" if hit else "D34O_U_SHORT", 4.0)
	await get_tree().create_timer(2.0, false).timeout
	hud.bark("SPK_FATIH", "D34O_F_03", 4.0)
	await _photo_sultan()


## Topa girecek gülle, oyuncunun ölçüp kabul ettiklerinden: büyüğü geçirdiyse o (sıkışacak), çatlağı geçirdiyse o (makarada bir
## parçası kopacak), yoksa sağlam biri. Sabah ölçülenler oluğun yanında unutuluyor, topa havada beliren bir gülle giriyordu
var _atis: Node3D
var _atis_r := 0.34
var _atis_catlak := false
var _parca := false
var _mak_ip: MeshInstance3D
var _mak_kuyruk: MeshInstance3D
var _mak_bitti := false


func _atis_gullesi() -> void:
	var sec: Array = []
	for g: Array in _kabul_l:
		if is_instance_valid(g[0]) and (sec.is_empty() or g[3] or (g[2] and not sec[3])):
			sec = g
	_atis = sec[0] if not sec.is_empty() else _gulle_yap(0, 0.34, false)
	_atis_r = float(sec[1]) if not sec.is_empty() else 0.34
	_atis_catlak = not sec.is_empty() and bool(sec[2])


## Makaranın ipini çeken iki işçi
func _makara_adamlari() -> void:
	var h := level.hoist.global_position
	_atis.global_position = _gy(h + Vector3(0.5, 0, 0.8)) + Vector3(0, _atis_r, 0)
	if Stage.fast():
		return
	for k in 2:
		var w := _workers[k]
		w.global_position = _gy(h + Vector3(2.7 + k * 0.8, 0, 0.35 + k * 0.5))
		w.face_toward(h)
	_mak_ip = Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.02)
	_mak_kuyruk = Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.02)
	_makara_ipi(_atis.global_position + Vector3(0, _atis_r, 0))


func _makara_ipi(bag: Vector3) -> void:
	if _mak_ip == null:
		return
	var tepe := level.hoist.global_position + Vector3(0, 2.9, 0)
	Stage.rope_to(_mak_ip, Stage.sag_points(bag, tepe, 0.02, 5))
	Stage.rope_to(_mak_kuyruk, Stage.sag_points(tepe + Vector3(0.1, 0.05, 0), _workers[0].global_position + Vector3(-0.35, 1.15, 0), 0.12, 6))


## Gülle E basılı tutuldukça yerden kalkar, namlunun ağzına iner, içeri kayar; ipi işçiler çeker
func _makara_tick() -> void:
	if not is_instance_valid(_atis) or _mak_bitti:
		return
	if crew.state in ["ram", "aim", "fly", "done"]:
		_mak_bitti = true
		_atis.visible = false
		_makara_topla()
		return
	if crew._hoist_ball == null:
		return
	(crew._hoist_ball as Node3D).visible = false      # ekibin kendi güllesi havada beliriyordu
	var k := clampf(crew._hoist_t / crew.hoist_time, 0.0, 1.0)
	var h := level.hoist.global_position
	var ag := level.muzzle.global_position
	var ileri := (ag - level.gun.global_position) * Vector3(1, 0, 1)
	ileri = ileri.normalized()
	var yer := _gy(h) + Vector3(0, _atis_r, 0)
	var ust := h + Vector3(0, 2.05, 0)
	var p := _gy(h + Vector3(0.5, 0, 0.8)) + Vector3(0, _atis_r, 0)
	p = p.lerp(yer, clampf(k / 0.12, 0.0, 1.0)).lerp(ust, smoothstep(0.12, 0.55, k)).lerp(ag + ileri * 0.6, smoothstep(0.55, 0.78, k)).lerp(ag - ileri * 1.0, clampf((k - 0.8) / 0.2, 0.0, 1.0))
	_atis.global_position = p
	var basili := Input.is_action_pressed("interact")
	for w in _workers:
		w.set_activity("haul" if basili and k < 0.8 else "")
	if _mak_ip:
		_mak_ip.visible = k < 0.8
		_makara_ipi(p + Vector3(0, _atis_r, 0))
	if _atis_catlak and not _parca and k > 0.34:
		_parca = true
		_parca_kop(p)


## Ölçüden geçirilen çatlak gülleden bir parça kopar, yere düşer
func _parca_kop(p: Vector3) -> void:
	var t := EsyaModel.tas(self, 0.15, Vector3.ZERO, Vector3(1.3, 0.7, 1.0), Color("b8b4aa"))
	t.global_position = p + Vector3(0.1, -0.1, _atis_r * 0.8)
	Audio.sfx("kick_metal", -4.0, 0.6)
	Vfx.dust(self, t.global_position, 0.4)
	hud._toast(tr("UI_34O_PARCA"), Color("ff9a6a"), 3.0)
	player.shake(0.15)
	var yer := _gy(t.global_position + Vector3(0.25, 0, 0.35)) + Vector3(0, 0.07, 0)
	var tw := t.create_tween()
	tw.tween_property(t, "global_position", yer, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(t, "rotation", Vector3(2.1, 0.8, 1.2), 0.5)
	tw.tween_callback(func():
		Audio.sfx("tas", -8.5, 1.07)
		Vfx.dust(self, yer, 0.5))


## Doldurma bitti: işçiler sehpayı nişan hattından yana çeker, sonra ipin arkasına geçer
func _makara_topla() -> void:
	if _mak_ip == null:
		return
	_mak_ip.queue_free()
	_mak_kuyruk.queue_free()
	_mak_ip = null
	var g := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	var h := level.hoist.global_position
	for k in 2:
		_workers[k].set_activity("")
		Stage.walk_on_ground(_workers[k], h + Vector3(1.75, 0, -0.7 + k * 1.4), g, 2.2, h)
	await get_tree().create_timer(1.3, false).timeout
	for w in _workers:
		w.set_activity("haul")
	Audio.sfx("ship_haul", -10.0, 0.9)
	var tw := create_tween()
	tw.tween_method(func(u: float):
		var o := Vector3(u * 5.2, 0, u * 0.8)
		level.hoist.global_position = h + o
		for k in 2:
			_workers[k].global_position = _gy(h + o + Vector3(1.75, 0, -0.7 + k * 1.4)), 0.0, 1.0, 2.8).set_trans(Tween.TRANS_SINE)
	await tw.finished
	for k in 2:
		_workers[k].set_activity("")
		_yuruyen.append({"p": _workers[k], "yol": [Vector3(8.6, 0, 1.0 + k), Vector3(8.6, 0, -7.6), Vector3(9.0 + k * 1.3, 0, -10.4)], "hiz": 2.6})


## Tespit sürerken: kar durur, namlunun ince dumanı ipin üstünden Sultan'ın ardına sürüklenir ("Duman, at, Sultan. Kar bile bir an
## yağmayı unuttu" denirken kar yağıyor, duman 17 m öbür yanda kalıyordu)
func _ince_duman() -> void:
	var m := Vfx.puf(1.0, Color(0.82, 0.81, 0.79, 0.3))
	while is_inside_tree() and is_instance_valid(cam) and not cam.done:
		var d := MeshInstance3D.new()
		d.mesh = m
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		var arka := randf() < 0.7
		var a := Vector3(randf_range(2.0, 6.0), randf_range(1.0, 2.6), randf_range(-16.5, -14.6)) if arka else Vector3(randf_range(1.0, 4.0), 0.35, randf_range(-11.5, -9.5))
		d.global_position = _gy(a) + Vector3(0, a.y, 0)
		d.scale = Vector3.ONE * (0.8 if arka else 0.45)
		var tw := d.create_tween()
		tw.tween_property(d, "global_position", d.global_position + Vector3(-13.0, 0.9 if arka else 0.1, randf_range(-1.0, 0.6)), 7.0)
		tw.parallel().tween_property(d, "scale", Vector3.ONE * (2.4 if arka else 1.0), 5.5)
		tw.tween_property(d, "scale", Vector3.ZERO, 0.8)
		tw.tween_callback(d.queue_free)
		await get_tree().create_timer(0.45, false).timeout
	await get_tree().create_timer(5.0, false).timeout
	if is_inside_tree():
		level.set_snow(true)


## Atıştan sonra bakış güllenin peşinden tepeye döner ve yakınlaşır: "Direğin dibine! Toprağa gömüldü!" denirken oyuncu topun
## yanına bakıyordu
func _gulleye_bak() -> void:
	if Stage.fast():
		return
	await get_tree().create_timer(0.7, false).timeout
	var fov0 := player.camera.fov
	Stage.oyuncu_don(player, level.post.global_position + Vector3(0, 6.0, 0), 1.1)
	var tw := create_tween()
	tw.tween_property(player.camera, "fov", 26.0, 1.4).set_trans(Tween.TRANS_SINE)
	while phase == "fire" and drill.active:
		await get_tree().process_frame
	await get_tree().create_timer(3.4, false).timeout
	if tw.is_valid():
		tw.kill()
	create_tween().tween_property(player.camera, "fov", fov0, 0.8).set_trans(Tween.TRANS_SINE)


## Güllenin gömüldüğü yerde toprak ve kar bir süre savrulur (380 m öteden de görülsün)
func _dusus_tozu(at: Vector3) -> void:
	for k in 7:
		Vfx.dust(self, at + Vector3(randf_range(-2.5, 2.5), 1.5 + k * 1.1, randf_range(-1.5, 1.5)), 5.0 - k * 0.35)
		await get_tree().create_timer(0.22, false).timeout


func _setup_crew() -> void:
	crew = CannonCrew.new()
	add_child(crew)
	crew.player = player
	crew.hud = hud
	crew.pivot = level.pivot
	crew.muzzle = level.muzzle
	crew.recoil_node = level.gun
	var g := level.gun
	crew.aim_spot = _gy(g.to_global(Vector3(0, 0, EdirneYard.BARREL_LEN * 0.5 + 1.4)))
	crew.aim_back = 5.0
	crew.supplies = {"powder": _gy(g.to_global(Vector3(-2.6, 0, 1.6))), "wad": _gy(g.to_global(Vector3(2.4, 0, 2.6))),
		"rammer": _gy(g.to_global(Vector3(2.6, 0, -1.0)))}
	crew.spawn = ["powder", "wad"]
	crew.hoist_prompt = "UI_PROMPT34O_HOIST"
	crew.ram_needed = 6 if jam else 3
	level.build_hoist(_gy(level.muzzle.global_position + Vector3(0, 0, 0.6)))
	var post := level.post.global_position + Vector3(0, 3.0, 0)
	if _variant() == "bad":
		crew.target = func() -> Vector3: return post + Vector3(0, -10.0, -120.0)
	else:
		crew.target = func() -> Vector3: return post
	crew.hit_radius = 3.0            # direğin kendisi; isabet sayımı düştüğü yere göre (HIT_DIST)
	crew.real_target = func() -> Vector3: return level.post.global_position
	crew.ok_dist = HIT_DIST          # ekrandaki yazı da aynı sınırla: 20 m öteye düşene "Kısa kaldı" yazıp "Direğin dibine!" denmesin
	crew.tolerance = 120.0
	crew.ground_y = -20.0
	crew.load_radius = 3.0
	crew.design_elev = 8.0
	crew.pitch_min = -2.0
	crew.pitch_max = 20.0
	crew.yaw_limit = 12.0
	crew.before_fire = func(): await _misfire()
	crew.on_aim = func():
		if "uzak_yazi" in hud.marker:      # nişanda "görev geride, işarete dön" yazmasın (ortak_istek.md)
			hud.marker.set("uzak_yazi", false)
		hud.set_objective(tr("UI_OBJ34O_NISAN"), level.post.global_position + Vector3(0, 9.0, 0))
		urban.look_target = level.gun
		var th := level.touch_hole.global_position
		Stage.approach(urban, _gy(th + Vector3(-1.4, 0, -0.8)), 0.0, 1.7, Vector3.ZERO, func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	crew.falya = level.touch_hole
	crew.setup()
	drill.bind(crew)


## Ateş almadı: falya fışırdar ve söner; ince duman tüter. Duman bitene kadar 4 m içine girme.
func _misfire() -> void:
	var th := level.touch_hole.global_position
	var yanina := _gy(th + Vector3(-1.4, 0, -0.8))
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	if urban.global_position.distance_to(yanina) > 0.4:      # nişan alınırken yürüdü; yetişmediyse tamamlar
		await Stage.approach(urban, yanina, 0.0, 2.4, Vector3.ZERO, gz)
	urban.look_target = level.gun
	urban.reach_to(th, 1.4)
	await get_tree().create_timer(0.8, false).timeout
	Audio.sfx("fuse_burn", -4.0, 1.0)
	drill.visible = false      # doldurma bitti: iş listesi kalksın (hasar tutanağı ve top onun altında kalıyordu)
	preload("res://scripts/ui/tutanak.gd").yaz("ilkatis", 1.6)
	var fl := Flame.add(self, th + Vector3(0, 0.05, 0), 0.16, 0.36, 0.7)
	await get_tree().create_timer(0.7, false).timeout
	fl.queue_free()
	hud.bark("SPK_URBAN", "D34O_U_HANG", 4.0)
	Stage.approach(urban, _gy(th + Vector3(-5.0, 0, -3.0)), 0.0, 3.2, Vector3.ZERO, gz)      # koşup açılır (ışınlanıyordu)
	player.frozen = false
	get_tree().create_timer(3.0, false).timeout.connect(func(): hud.bark("SPK_TOLGA", "D34O_T_HANG", 4.0))
	_smoke_t = randf_range(8.0, 12.0)
	_smoke_on = true
	_grace = 2.5
	phase = "hang"
	var bot_t := 0.0
	var bot_sparked := false
	while _smoke_on:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		hud.set_objective(tr("UI_OBJ34O_KACIS"), Vector3(player.global_position.x, 1.2, EdirneYard.ROPE_Z - 1.0) if Vector2(player.global_position.x - th.x, player.global_position.z - th.z).length() < 4.6 else Vector3.INF)
		if GameState.autotest:
			bot_t += get_process_delta_time()
			if _variant() == "bad" and not bot_sparked and bot_t > 1.5:
				bot_sparked = true
				_grace = 0.0
				player.global_position = _gy(th + Vector3(2.0, 0, -0.5)) + Vector3(0, 0.05, 0)
			elif bot_t > 0.2 and (bot_sparked or _variant() != "bad"):
				player.global_position = _gy(th + Vector3(7.0, 0, -6.0)) + Vector3(0, 0.05, 0)
	# Yeniden falya
	hud.bark("SPK_URBAN", "D34O_U_PRIME", 4.0)
	phase = "prime"
	_primed = 0.0
	while _primed < 2.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var near := player.global_position.distance_to(th) < 2.4
		hud.set_objective(tr("UI_OBJ34O_PRIME"), th + Vector3(0, 0.5, 0))
		hud.set_prompt(tr("UI_PROMPT34O_PRIME") if near else "")
		if near and (Input.is_action_pressed("interact") or GameState.autotest):
			_primed += get_process_delta_time()
		if GameState.autotest:
			player.global_position = _gy(th + Vector3(1.2, 0, 0)) + Vector3(0, 0.05, 0)
	hud.set_prompt("")
	Audio.sfx("demir_kucuk", -6.5, 1.14)
	hud.set_objective(tr("UI_OBJ34O_KOS"), Vector3(0, 1.0, EdirneYard.ROPE_Z - 2.0))
	# "Ben yakıyorum!": Urban falyanın başına gelir (ikinci atışta topun yanında kimse yoktu)
	Stage.approach(urban, yanina, 0.0, 2.2, Vector3.ZERO, gz)
	# 4 sn: ipin arkasına koş
	var run_t := 4.0
	while run_t > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		run_t -= get_process_delta_time()
		hud.set_qte("%.1f" % run_t)
		if GameState.autotest:
			player.global_position = _gy(Vector3(3.0, 0, EdirneYard.ROPE_Z - 2.5)) + Vector3(0, 0.05, 0)
	hud.set_qte("")
	hud.set_objective("")
	phase = "fire"
	blasted = player.global_position.z > EdirneYard.ROPE_Z
	player.frozen = true
	player.face(level.gun.global_position)
	urban.reach_to(th, 0.7)
	# Fitil 0,55 sn sonra ateşler (CannonCrew._fire): o anda alev, ağır çekim ve basınç
	get_tree().create_timer(0.55, false).timeout.connect(_after_blast)
	_gulleye_bak()


func _hang_tick(delta: float) -> void:
	var th := level.touch_hole.global_position
	if phase == "hang":
		_smoke_t -= delta
		# İnce duman sütunu, gittikçe incelir
		_puff_t -= delta
		if _puff_t <= 0.0:
			_puff_t = 0.12
			var k := clampf(_smoke_t / 10.0, 0.15, 1.0)
			var puff := MeshInstance3D.new()      # yumuşak duman (beş köşeli gri toplardı)
			puff.mesh = Vfx.puf(0.12 * k + 0.05, Color(0.78, 0.77, 0.74, 0.55))
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(puff)
			puff.position = th + Vector3(0, 0.1, 0)
			var tw := puff.create_tween()
			tw.tween_property(puff, "position", puff.position + Vector3(0.2, 2.2, 0.1), 2.0)
			tw.parallel().tween_property(puff, "scale", Vector3.ONE * 3.0, 2.0)
			tw.tween_callback(puff.queue_free)
		var p := player.global_position
		_grace -= delta
		if _grace <= 0.0 and Vector2(p.x - th.x, p.z - th.z).length() < 4.0:
			# Falya öksürür: kıvılcım, geri savrulma, bekleme baştan
			sparks += 1
			print("HANG_SPARK %d" % sparks) if GameState.autotest else null
			Vfx.explosion(self, th + Vector3(0, 0.4, 0), 0.4)
			Audio.sfx_at("patlama_kucuk", th, -6.5, 1.28)
			player.hurt(25.0, th)
			_grace = maxf(_grace, 1.0)      # savrulurken ikinci kez patlamaz
			Savrul.it(player, p - th, 3.5, 0.4, EdirneYard.ground_y)
			player.stagger(1.2)
			hud.bark("SPK_URBAN", "D34O_U_SPARK", 3.0)
			_smoke_t = randf_range(8.0, 12.0)
		if _smoke_t <= 0.0:
			_smoke_on = false


func _after_blast() -> void:
	Fx.slowmo(0.4, 1.4, 0.4)
	# Atış: büyük alev ve duman, kalabalık eğilir, at başını sallar; ipin önündeysen basınç seni düşürür
	Vfx.gun_blast(self, level.muzzle.global_position + (level.muzzle.global_position - level.gun.global_position).normalized() * 2.0, 2.4, Vector3.INF, true)
	Fx.trauma(0.8)
	for h: Horse in _horses:
		var tw := h.create_tween()
		tw.tween_property(h, "rotation:y", h.rotation.y + 0.25, 0.2)
		tw.tween_property(h, "rotation:y", h.rotation.y - 0.2, 0.3)
		tw.tween_property(h, "rotation:y", h.rotation.y, 0.4)
	if blasted:
		player.hurt(30.0, level.gun.global_position)
		player.stagger(2.0)
		Audio.stinger("heart")
		hud.bark("SPK_URBAN", "D34O_U_BLAST", 4.0)


const SULTAN_YANI := 3.5      # maiyetin durduğu yer (m): fotoğrafta yerinden oynatılmaz

func _photo_sultan() -> void:
	player.frozen = false
	var target := Node3D.new()
	fatih.add_child(target)
	target.position = Vector3(0, 1.65, 0)
	hud.set_objective(tr("UI_OBJ34O_PHOTO"), target.global_position)
	cam = TespitCam.new(player, hud, target, "siege34o")
	hud.add_child(cam)
	cam.max_dist = 18.0      # 28 m'den Sultan karede nokta gibiydi
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	level.set_snow(false)
	_ince_duman()
	# Oyuncuyla Sultan'ın arasına giren kenara çekilir (kolunu kaldıran muhafız kareyi kapatıyordu); Sultan'ın yanındakiler durur
	var onde: Array = find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return n is Person and not n.get_parent() is Horse and (n as Person).is_visible_in_tree() and (n as Person).global_position.distance_to(fatih.global_position) > SULTAN_YANI)
	var ac := OnunuAc.kur(self, player, target, onde, {"en": 0.6, "koni": 0.06, "arka": -SULTAN_YANI,
		"zemin": func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y,
		"once": func(m: Node3D) -> void: _yuruyen = _yuruyen.filter(func(y: Dictionary) -> bool: return y["p"] != m)})
	var t := 0.0
	# Sultan yerinde duruyor: görev oyuncuda süreyle kapanmaz (15 sn sonra sessizce kaçıyordu)
	while not cam.done and t < (3.0 if GameState.autotest else INF):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest:
			player.global_position = _gy(EdirneYard.SULTAN_SPOT + Vector3(5.0, 0, 3.0)) + Vector3(0, 0.05, 0)
			player.face(target.global_position)
	cam.stop()
	ac.queue_free()
	hud.set_objective("")
	if not _photo.is_empty():
		hud.bark("SPK_TOLGA", "D34O_T_PHOTO", 3.5)
		await get_tree().create_timer(2.0, false).timeout
	_outcome = "34O.1" if hit else "34O.2"
	# Urban oyuncunun yanına gelir; ipin arkasında duran kalabalıktan biri ikisinin arasına düşmesin (görüş denetimi)
	# ...yürüyerek gelir (yanına ışınlanıyordu)
	var uto := _gy(Person.clear_spot(get_tree(), _gy(player.global_position + Vector3(-1.6, 0, -1.6)), urban, 0.7,
		player.camera.global_position))
	urban.look_target = player
	await Stage.approach(urban, uto, 0.0, 1.8, Vector3.ZERO, func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if GameState.autotest:
		player.face(urban.global_position + Vector3(0, 1.5, 0))
	# Son sözler oyuncu topun ve hedefin çevresinde serbestken
	await hud.soz_akisi([["SPK_NIHAT", "D34O_N_END"], ["SPK_URBAN", "D34O_U_END_NICK" if nicks >= 3 else "D34O_U_END"]], {"konusan": urban, "menzil": 9.0})
	Siege.record(34, _photo, "SIEGE_NOTE_34O_%s" % _outcome.split(".")[1])


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(34, _outcome)
	await Siege.show_page(hud, 34)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(34)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW34O_TITLE")
	c.nodes = [
		{"id": "mould", "key": "FLOW34O_MOULD", "pos": Vector2(0.5, 0.1)},
		{"id": "lift", "key": "FLOW34O_LIFT", "pos": Vector2(0.5, 0.22)},
		{"id": "balls", "key": "FLOW34O_BALLS", "pos": Vector2(0.5, 0.34)},
		{"id": "herald", "key": "FLOW34O_HERALD", "pos": Vector2(0.5, 0.46)},
		{"id": "shot", "key": "FLOW34O_SHOT", "pos": Vector2(0.5, 0.58)},
		{"id": "34O.1", "key": "FLOW_34O_1", "pos": Vector2(0.3, 0.72), "outcome": true},
		{"id": "34O.2", "key": "FLOW_34O_2", "pos": Vector2(0.7, 0.72), "outcome": true},
	]
	c.edges = [["mould", "lift"], ["lift", "balls"], ["balls", "herald"], ["herald", "shot"], ["shot", "34O.1"], ["shot", "34O.2"]]
	for k in ["mould", "lift", "balls", "herald", "shot"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	var ek: Array = []      # kararların izi
	if jam:
		ek.append(tr("UI_34O_SON_BUYUK"))
	elif cracked_passed:
		ek.append(tr("UI_34O_SON_CATLAK"))
	if gec_kalan > 0:
		ek.append(tr("UI_34O_SON_HALK") % gec_kalan)
	c.footer_lines = [
		Grade.finish("34o"),
		tr("UI_CH34O_STATS") % [nicks, slips, calls_ok, BALLS, crowd_saved, 6, tr("UI_CH34O_HIT" if hit else "UI_CH34O_SHORT"),
			Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	for i in ek.size():
		c.footer_lines.insert(2 + i, ek[i])
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "34O.1", "bad": "34O.2"}.get(v, "34O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("34", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null
	match v:
		"":
			ok = ok and nicks == 0 and slips == 0 and calls_ok == BALLS and runaway_stopped == 1 and crowd_saved == 6 and sparks == 0 \
				and not blasted and hit and cam.done and not jam
		"bad":
			ok = ok and jam and slips >= 1 and sparks >= 1 and not hit and nicks >= 3
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s çentik=%d kayma=%d karar=%d kaçak=%d kalabalık=%d kıvılcım=%d basınç=%s isabet=%s sıkışma=%s foto=%s)" % [
			expected, _outcome, not page.is_empty(), nicks, slips, calls_ok, runaway_stopped, crowd_saved, sparks, blasted, hit, jam, cam != null and cam.done])
	print("AUTOTEST %s chapter=34o variant=%s outcome=%s nicks=%d slips=%d calls=%d/%d stopped=%d crowd=%d sparks=%d blast=%s jam=%s hit=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, nicks, slips, calls_ok, BALLS, runaway_stopped, crowd_saved, sparks, blasted, jam, hit])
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
	cv.fov = 60.0
	cv.make_current()
	# Kapak: çukur, A çatısı, çıkrıklar; arkada Edirne
	cv.global_position = Vector3(8.5, 3.6, 10.5)
	cv.look_at(Vector3(-1.0, 1.2, -3.0), Vector3.UP)
	foreman.set_activity("row")
	player.global_position = _gy(EdirneYard.WIND_REAR + Vector3(1.5, 0, 0))
	player.show_remote(false)
	for i in level.clay.size():
		if i % 3 != 0:
			level.break_clay(i)
	_rear = 3.0
	_front = 2.7
	_gun_base_y = level.gun.position.y
	_set_gun_lift()
	await get_tree().create_timer(1.0, false).timeout
	await _shot_png("c34o_cover.png")
	# Davulcu: göğsünde davul; tokmak sağ yüze, çubuk sol yüze iner (iki karede)
	var dr := _worker(Color("8a2b22"))
	dr.position = _gy(Vector3(6.0, 0, 6.0))
	dr.rotation.y = PI * 0.8
	DrumBeat.attach(dr)
	cv.global_position = dr.global_position + Vector3(-1.2, 1.5, -2.2)
	cv.look_at(dr.global_position + Vector3(0, 1.1, 0), Vector3.UP)
	await get_tree().create_timer(1.13, false).timeout
	await _shot_png("c34o_drum_a.png")
	await get_tree().create_timer(0.47, false).timeout
	await _shot_png("c34o_drum_b.png")
	dr.queue_free()
	cv.global_position = Vector3(8.5, 3.6, 10.5)
	cv.look_at(Vector3(-1.0, 1.2, -3.0), Vector3.UP)
	# Gülle oluğu
	cv.global_position = EdirneYard.RING + Vector3(4.0, 3.0, 4.0)
	cv.look_at(EdirneYard.CHUTE_TOP + Vector3(0, 1.0, 0), Vector3.UP)
	await get_tree().create_timer(0.4, false).timeout
	await _shot_png("c34o_01_chute.png")
	# Kızak yamacı ve atış sahası
	cv.global_position = Vector3(-6.0, 3.0, -12.0)
	cv.look_at(Vector3(10.0, 2.0, 60.0), Vector3.UP)
	await get_tree().create_timer(0.4, false).timeout
	await _shot_png("c34o_02_range.png")
	# Edirne (arkaya bakış)
	cv.global_position = Vector3(0.0, 6.0, -20.0)
	cv.look_at(Vector3(-40.0, 10.0, -220.0), Vector3.UP)
	await get_tree().create_timer(0.4, false).timeout
	await _shot_png("c34o_03_edirne.png")
	get_tree().quit()
