extends Node3D
## Bölüm 21 (Osmanlı tarafı) — Lağım (Tolga · 16 Mayıs 1453, toprağın altı).
##
## Zağanos Paşa'nın emrinde Novo Brdo'lu madenciler surların altına lağım kazar. Tolga Lağımcı Dragan'ın yanındadır:
##   kaz (E basılı) · destek koy (E) sırayla; madencilerin karesi (tespit). Altıncı bölümde kazı yüzünün öbür
##   yanında kazma sesi: karşı lağım. Duvar açılır, iki taraf karanlıkta bir an durur, ikisi de geri çekilir.
##   Sonra Rum ateşinin dumanı gelir: girişe koş (süre, duman kalınlaşır).
##   21O.1 Dumandan önce çıkıldı · 21O.2 Dumana yakalandı, Dragan çekip çıkardı
##   Yarı yolda karşı lağımcı baskını (dar tünelde düello; yenilgide bir bölüm çöker).
##   10L'de toprağı dinleyip karşı lağımı duyan Tolga (ch10l_heard) sesi bu kez Dragan'dan önce duyar.
##   --autotest[=smoke|lose|ear]   (varsayılan: 21O.1)

const SEG := 2.5
const GOAL := 6
const DIG_TIME := 1.4
const ESCAPE_TIME := 14.0
const RAID_AT := 3                 # yarı yolda yan duvardan karşı lağımcılar dalar

var player: Player
var hud: Hud
var dragan: Person
var zaganos: Person
var digger: Person
var enemy: Person
var env: Environment
var face: Node3D
var phase := "intro"
var _outcome := ""
var dug := 0
var need_support := false
var _dig := 0.0
var _photo := ""
var cam: TespitCam
var _escape_t := 0.0
var escaped := false
var _lights: Array = []
var _t := 0.0
var raided := false
var raid_won := true
var _heard_first := false       # 10L'de toprağı dinlemeyi öğrenen Tolga sesi Dragan'dan önce duydu


func _ready() -> void:
	GameState.snapshot(21)
	if GameState.autotest and GameState.autotest_variant == "ear":
		GameState.flags["ch10l_heard"] = true        # 10L: karşı lağımın sesi duyuldu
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
	_build()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	GModel.on_yukle(["duvar_kandili2", "lagim_destek_cercevesi", "lagim_kazma_kurek", "lagim_toprak_sepeti", "lagim_su_kovasi"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a0806")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a3a24")
	env.ambient_light_energy = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("1a120c")
	env.fog_density = 0.04
	env.glow_enabled = true
	we.environment = env
	add_child(we)
	# Giriş kuyusu (gün ışığı sızar) ve ilk bölüm
	var kuyu_taban := Props.solid(self, Vector3(3.0, 0.2, 5.0), Vector3(0, -0.1, 1.5), Color("4a3828"))
	# G26c (ZFIGHT, G26b'den beri): kuyu tabanı ile ilk tünel tabanı z −1…0'da aynı düzlemdeydi. Kuyu tabanının yalnız görünen
	# ağı 1,2 cm aşağıda (çarpışma aynı); örtüşmede tünelin toprak tabanı görünür
	for c in kuyu_taban.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).position.y -= 0.012
	Props.solid(self, Vector3(3.0, 3.0, 0.3), Vector3(0, 1.5, 4.0), Color("3a2a1e"))
	for sx: float in [-1.0, 1.0]:     # kuyunun yan duvarları: yana yürüyüp karanlığa düşülmesin
		Props.solid(self, Vector3(0.3, 3.0, 4.0), Vector3(sx * 1.35, 1.5, 2.0), Color("3a2a1e"))
	var sun := SpotLight3D.new()
	sun.position = Vector3(0, 6, 2.5)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	sun.spot_angle = 20.0
	sun.spot_range = 8.0
	sun.light_energy = 3.0
	sun.light_color = Color("fff0d0")
	add_child(sun)
	Props.box(self, Vector3(1.4, 4.0, 1.4), Vector3(0, 4.6, 2.5), Color("ffe8b0"), Vector3.ZERO, 0.8)
	for i in GOAL + 3:
		_segment(i)
	face = Node3D.new()
	add_child(face)
	Props.set_pattern(Props.solid(face, Vector3(2.4, 2.4, 0.4), Vector3(0, 1.1, 0), Color.WHITE), Color("5a4430"), "plaster")
	Props.interactable(face, "face", Vector3(2.0, 2.0, 0.8), Vector3(0, 1.1, 0.5))
	_place_face()
	# Destek direkleri yığını
	for i in 4:
		Props.cyl(self, 0.08, 2.2, Vector3(1.0, 0.3 + i * 0.17, 2.4 - i * 0.1), Color("6a4a2c"), Vector3(0, 0, 90), 5)
	Props.interactable(self, "supports", Vector3(1.2, 1.2, 1.2), Vector3(1.0, 0.6, 2.4))
	# G26: giriş kuyusunda lağımcı eşyası (duvar diplerinde; oyuncunun ve Zağanos'un yeri açık)
	GModel.koy(self, "lagim_kazma_kurek", Vector3(0.95, 0, 3.45), -90.0, {"uyum": "boy", "boy": 0.95, "kat": "ahsap"})
	GModel.koy(self, "lagim_toprak_sepeti", Vector3(0.9, 0, 0.55), 20.0, {"uyum": "boy", "boy": 0.5, "kat": "bitki"})
	GModel.koy(self, "lagim_su_kovasi", Vector3(-0.92, 0, 0.7), 60.0, {"uyum": "boy", "boy": 0.45, "kat": "ahsap"})
	# G26b: turuncu şekilsiz toprak yığını modeli çıktı (DÜZELTME 14; "turuncu topak")
	dragan = Person.new({"coat": Color("6a5a48"), "pants": Color("3a3028"), "hat": "none", "beard": true, "mustache": true,
		"hair": Color("4a3a2a"), "apron": Color("4a3a2a"), "skin": Color("c89070")})
	dragan.set_meta("spk", "SPK_MINER")
	add_child(dragan)
	dragan.look_target = player
	digger = Person.new({"coat": Color("7a6a58"), "pants": Color("3a3028"), "hat": "none", "mustache": true, "apron": Color("4a3a2a"), "skin": Color("d9a07a")})
	digger.set_meta("no_talk", true)
	add_child(digger)
	digger.set_activity("chop")
	zaganos = Person.new({"coat": Color("2f4a6a"), "pants": Color("2a2a30"), "hat": "turban", "beard": true, "mustache": true, "robe": Color("2f4a6a"),
		"skin": Color("d9a07a"), "face": {"nose": "hook", "brow": 1.3, "brow_tilt": 8.0, "beard": "short", "head": Vector3(0.98, 1.08, 0.98)}})
	zaganos.set_meta("spk", "SPK_ZAGANOS")
	zaganos.position = Vector3(-0.7, 0, 3.0)
	zaganos.rotation.y = PI
	add_child(zaganos)
	enemy = Person.new({"coat": Color("7a6a58"), "pants": Color("3a3028"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")})
	enemy.visible = false
	enemy.set_meta("no_talk", true)
	add_child(enemy)
	_place_crew()


func _segment(i: int) -> void:
	var z := -SEG * (i + 0.5)
	# G26b (DÜZELTME 22): tek üslup: taban ve duvarlar kazılmış moloz toprak ("rubble"), tavan kalasları ahşap
	# dokulu (düz kutu kalaslar)
	var tb := Props.solid(self, Vector3(2.6, 0.2, SEG), Vector3(0, -0.1, z), Color("4a3828"))
	var tv := Props.solid(self, Vector3(2.6, 0.2, SEG), Vector3(0, 2.3, z), Color("2a1e14"))
	var gm := GModel.acik() and MekanDoku.var_mi("ahsap_doseme")
	if gm:
		Props.set_pattern(tb, Color("4a3828"), "dirt")       # G26c: kazılmış toprak taban (taş döşeme deseni değil)
		MekanDoku.giydir(tv.get_child(0) as MeshInstance3D, "ahsap_doseme", Color(0.55, 0.45, 0.36))
	for sx: float in [-1.2, 1.2]:
		var dv := Props.solid(self, Vector3(0.2, 2.4, SEG), Vector3(sx, 1.1, z), Color.WHITE)
		Props.set_pattern(dv, Color("5a4430"), "rubble" if gm else "plaster")
		if gm:
			# G26c: kazılmış toprak yüzü: düz kutu duvar yerine eğri, kabarık toprak (çarpışma yüzünün ARDINDA: x ±1,1 … ±1,32;
			# yürüme yolu aynı). Kutunun görünen ağı gizlenir.
			for c in dv.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).visible = false
			_toprak_yuz(sx, z, i)
	if gm:
		_tavan_kalas(z, i)
	if i % 2 == 0 and i < GOAL:
		var l := OmniLight3D.new()
		l.position = Vector3(0.9, 1.3, z)
		l.light_color = Color("ffb060")
		l.light_energy = 1.3
		l.omni_range = 5.0
		add_child(l)
		_lights.append(l)
		# G26b: duvar kandili `duvar_kandili2` gerçek ölçüde (0,25 m; levhası duvarın iç yüzünde, mumu tünele; ortası 1,5 m);
		# ışık mumun ucunda (80 cm'lik parlayan taş niş yerine)
		if GModel.koy(self, "duvar_kandili2", Vector3(1.03, 1.375, z), 90.0, GModel.gercek_hedef("duvar_kandili2", {"on": "+x", "kat": "metal", "gomme": 0.0})) != null:
			l.position = Vector3(0.93, 1.62, z)
			return
		Props.cyl(self, 0.03, 0.18, Vector3(0.95, 1.1, z), Color("f4ecd0"), Vector3.ZERO, 5)
		# Mum duvara çakılı küçük rafta, ucunda alev (duvardan 15 cm açıkta havada duruyordu)
		Props.box(self, Vector3(0.22, 0.03, 0.12), Vector3(1.0, 0.995, z), Color("5a3e26"))
		Props.box(self, Vector3(0.03, 0.1, 0.08), Vector3(1.085, 0.93, z), Color("5a3e26"))
		var fl := Props.ball(self, 0.03, Vector3(0.95, 1.22, z), Color("ffc860"), Vector3(1, 1.6, 1), 5, 3.0)
		fl.material_override = Props.mat(Color("ffc860"), 3.0, false, "", false)


## G26c (lağım, 1453): kazılmış toprak duvar yüzü. Segment boyunca 0,25 m'lik ızgara, yüzey çarpışma düzleminin (x ±1,1)
## ardında 0,02–0,22 m geride dalgalanır (kazma izleri, eğri hat: segmentten segmente kayan uzun dalga); dipte hafif şev.
## Malzeme toprak ("dirt" deseni: düzensiz, taş sırası okunmaz). Tek ağ.
func _toprak_yuz(sx: float, z: float, i: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := 10
	var ny := 10
	var sgn := signf(sx)
	var pts: Array = []
	for a in nz + 1:
		var row: Array = []
		for b in ny + 1:
			var zz := z + SEG * 0.5 - SEG * float(a) / nz
			var yy := -0.05 + 2.45 * float(b) / ny
			# uzun dalga (tünelin eğrisi) + kazma izi (kısa) + dipte şev
			var dalga := 0.11 + 0.08 * sin(zz * 0.55 + sgn * 1.3) + 0.04 * sin(zz * 3.1 + yy * 2.3 + sgn) * cos(yy * 4.7 - zz * 1.7)
			var sev := clampf(0.35 - yy, 0.0, 0.35) * -0.25
			var xx := sgn * (1.1 + clampf(dalga + sev, 0.02, 0.22))
			row.append(Vector3(xx, yy, zz))
		pts.append(row)
	for a in nz:
		for b in ny:
			var p0: Vector3 = pts[a][b]
			var p1: Vector3 = pts[a + 1][b]
			var p2: Vector3 = pts[a + 1][b + 1]
			var p3: Vector3 = pts[a][b + 1]
			for t: Array in [[p0, p1, p2], [p0, p2, p3]]:
				# yüz tünele (−sgn x) bakar. Godot'da ön yüz, normal tarafından bakınca saat yönü: köşe sırasının vektörel
				# çarpımı istenen normalin TERSİ olmalı
				var cr := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3))
				if cr.x * -sgn > 0.0:
					t = [t[0], t[2], t[1]]
					cr = -cr
				var n := -cr.normalized()
				for v: Vector3 in t:
					st.set_normal(n)
					st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "LagimToprak_%d" % i
	mi.mesh = st.commit()
	mi.material_override = Props.mat(Color("6a5238"), 0.0, false, "dirt")
	add_child(mi)


## G26c: tavan kalasları (enine ahşap, 0,6 m arayla, tavanın altında 2,08–2,2) ve iki yanda boyuna başlık kirişi
func _tavan_kalas(z: float, i: int) -> void:
	var ah := Props.mat(Color("4a3424"), 0.0, false, "wood")
	for k in 4:
		var kz := z + SEG * 0.5 - 0.3 - k * 0.62
		var b := Props.box(self, Vector3(2.5, 0.12, 0.26), Vector3(0, 2.135 - 0.01 * float((i + k) % 3), kz), Color("6a4a2c"))
		b.material_override = ah
		b.rotation_degrees = Vector3(0, 2.5 * sin(float(i * 4 + k) * 1.7), 0)
	for sx: float in [-1.0, 1.0]:
		var kk := Props.box(self, Vector3(0.18, 0.16, SEG), Vector3(sx * 1.16, 2.12, z), Color("3a2a1a"))
		kk.material_override = ah


## Yeni destek: kazılmış bölümün tavanına direk
func _support(i: int) -> void:
	var z := -SEG * (i + 0.2)
	var s := Node3D.new()
	add_child(s)
	# G26: ahşap destek çerçevesi modeli (iki dikme + başlık; tünelin enine)
	if GModel.koy(s, "lagim_destek_cercevesi", Vector3(0, 0, z), 90.0, {"ayak": Vector2(2.3, 0.4), "boy": 2.25, "kat": "ahsap"}) == null:
		for sx: float in [-1.0, 1.0]:
			Props.cyl(s, 0.08, 2.2, Vector3(sx, 1.1, z), Color("6a4a2c"), Vector3.ZERO, 5)
		Props.box(s, Vector3(2.2, 0.16, 0.16), Vector3(0, 2.15, z), Color("6a4a2c"))
	# Direkler yerden kalkıp tavana oturur, kazıcı vurur (tek karede beliriyordu)
	if not Stage.fast():
		s.scale = Vector3(1, 0.05, 1)
		s.create_tween().tween_property(s, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK)
		if is_instance_valid(digger):
			digger.emote("swing")
		Audio.sfx("kick_metal", -10.0, 0.75)


func _place_face() -> void:
	var to := Vector3(0, 0, -SEG * (dug + 1) - 0.2)
	if face.position == Vector3.ZERO or Stage.fast():
		face.position = to
	else:
		face.create_tween().tween_property(face, "position", to, 0.8)      # toprak geri çekilir (sıçrıyordu)


func _place_crew() -> void:
	var fz := -SEG * (dug + 1) - 0.2      # yüzün varacağı yer (yüz o sırada geri çekiliyor olabilir)
	# Kazı ilerledikçe yürüyerek yeni yerlerine geçerler (her kazıda tek karede 2 m ileri sıçrıyorlardı)
	var first := digger.position == Vector3.ZERO or Stage.fast()
	for pr: Array in [[digger, Vector3(0.5, 0, fz + 1.0)], [dragan, Vector3(-0.8, 0, fz + 3.3)]]:
		var n: Node3D = pr[0]
		if first:
			n.position = pr[1]
		else:
			n.create_tween().tween_property(n, "position", pr[1], 1.2).set_trans(Tween.TRANS_SINE)
	digger.rotation.y = PI
	# Dragan kazanın bir adım gerisinde, duvar dibinde: kazı yüzüne gelen oyuncunun yüzüne yapışmasın
	dragan.rotation.y = PI * 0.8


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH21O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH21O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.global_position = Vector3(0.3, 0.05, 2.0)
	player.face(zaganos.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı; jestler oynamıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_ZAGANOS", "D21O_Z_01")
	var met := GameState.has_seen("10L.1") or GameState.has_seen("10L.2") or GameState.has_seen("10L.3")
	await hud.say("SPK_MINER", "D21O_D_01K" if met else "D21O_D_01")
	await hud.say("SPK_TOLGA", "D21O_T_01")
	await hud.say("SPK_MINER", "D21O_D_02")
	zaganos.leave(player.global_position, 4.0, 1.5, true)
	# Paşa kuyudan çıkar; Tolga tünele, iş başındaki madencilere döner (karanlık köşeye bakıp kalmasın)
	player.face(digger.global_position + Vector3(0, 1.2, 0))
	# Tespit: madenciler iş başında
	player.frozen = false
	hud.set_objective(tr("UI_OBJ21O_PHOTO"), digger.global_position + Vector3(0, 1.2, 0))
	# Tünel bu anda kısa (kazı yeni başlıyor): sayfalar sabit yerlerde, kuyuda ve ilerideki bölümlerde
	Lore.scatter(self, "21o", [Vector3(1.0, 0.0, 0.9), Vector3(-0.9, 0.0, -3.6), Vector3(0.85, 0.0, -6.2)])
	cam = TespitCam.new(player, hud, digger, "siege21o")
	hud.add_child(cam)
	cam.max_dist = 8.0
	cam.cone_deg = 14.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else 30.0):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	# Kaz ve destekle
	phase = "dig"
	_give_pick()
	_update_objective()
	if GameState.autotest:
		_auto_dig()
	while dug < GOAL:
		await get_tree().process_frame
	_drop_pick()
	await _breach()
	await _escape()
	await _end_chapter()


func _update_objective() -> void:
	if phase != "dig":
		return
	if need_support and is_instance_valid(_beam):
		hud.set_objective(tr("UI_OBJ21O_SUPPORT_CARRY") % [dug, GOAL], face.global_position + Vector3(0, 1.2, 0))
	elif need_support:
		hud.set_objective(tr("UI_OBJ21O_SUPPORT") % [dug, GOAL], Vector3(1.0, 1.0, 2.4))
	else:
		hud.set_objective(tr("UI_OBJ21O_DIG") % [dug, GOAL], face.global_position + Vector3(0, 1.2, 0))


func _dig_done() -> void:
	dug += 1
	_place_face()
	_place_crew()
	Audio.sfx("land_thud", -8.0, 0.8)
	need_support = dug % 2 == 0 and dug < GOAL
	if dug == RAID_AT and not raided:
		_raid()
		return
	if dug < GOAL:
		if dug % 2 == 1:
			dragan.face_toward(player.global_position)     # konuşurken oyuncuya döner (yan duvara değil; kart yüzünü gösterir)
		hud.bark("SPK_MINER" if dug % 2 == 1 else "SPK_TOLGA", "D21O_DIG_%d" % dug, 2.5)
	_update_objective()


func _auto_dig() -> void:
	while dug < GOAL:
		await get_tree().create_timer(0.1, false).timeout
		if phase != "dig":
			continue
		if need_support:
			_on_interact("supports")
		else:
			_dig_done()


## Yarı yolda: yan duvar çöker, Johannes Grant'in karşı lağımcıları kandil ışığında dalar (tarihte Grant lağımları
## dinleyerek buldu, içeride göğüs göğüse çarpışıldı). Dar tünel: aynı anda tek rakip. Ölüm yok; yenilirse destek
## çöker ve bir bölüm yeniden kazılır. Sondaki sessiz karşılaşma (iki tarafın geri çekilmesi) bundan sonra gelir.
func _raid() -> void:
	raided = true
	phase = "raid"
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	var fz := face.position.z
	var hole := Vector3(-1.1, 1.0, fz + 2.2)
	Audio.sfx("land_thud", 0.0, 0.6)
	Audio.sfx("cave_in", -6.0, 1.2)
	Vfx.dust(self, hole, 1.0)
	# Yan duvarda açıklık (kopan parça, koyu boşluk): karşı lağımcılar oradan girer
	Props.box(self, Vector3(0.1, 1.5, 1.5), Vector3(-1.19, 1.0, fz + 2.2), Color("0e0a08"))
	Props.box(self, Vector3(0.7, 0.35, 1.3), Vector3(-0.85, 0.18, fz + 2.2), Color("6a5a48"))
	Fx.trauma(0.4)
	player.face(dragan.global_position + Vector3(0, 1.5, 0))     # bağıran Dragan kadrajda (arkada kalıyordu)
	await hud.say("SPK_MINER", "D21O_D_RAID")
	var specs := []
	for k in 2:
		specs.append({"pos": Vector3(-0.7 + k * 0.5, 0, fz + 2.0 - k * 0.6), "blade": "spathion", "shield": false, "name": "SPK_DEFENDER",
			"look": {"coat": [Color("6a5a48"), Color("5a4a3a")][k], "pants": Color("3a3028"), "hat": "helm", "mustache": true, "beard": k == 1}})
	digger.visible = false
	player.global_position = Vector3(0.2, 0.05, fz + 3.6)
	player.face(Vector3(0, 1.5, fz + 1.0))
	player.frozen = false
	player.free_hold = Vector3.INF          # kılıç ve kalkan: sol el kazmayı bırakır (kazma dövüşte saklanır)
	var before := get_children()
	var r: Dictionary = await WaveRunner.run(self, hud, player, [
		{"specs": specs, "max_active": 1, "skill": 0.4, "limit": 50.0}], "kilij")
	raid_won = r["won"]
	if is_instance_valid(_pick):
		_pick.visible = true
		player.free_hold = _pick.position
	if raid_won:
		GameState.bump_stat("osm_sapper", 1, true)
	# Baskında yere serilenler (yenilen lağımcılar) tünelde kalmaz: sessiz karşılaşmada ayakların dibinde yatmasınlar
	for c in get_children():
		if not before.has(c) and c is Node3D and Unclip.lying(c):
			c.queue_free()
	player.frozen = true
	digger.visible = true
	if raid_won:
		await hud.say("SPK_TOLGA", "D21O_T_RAID_WON")
	else:
		# Çarpışmada destek kırıldı: son kazılan bölüm çöker, yeniden kazılacak
		Audio.sfx("cave_in", -2.0, 0.9)
		Vfx.dust(self, Vector3(0, 1.4, fz + 1.2), 1.2)
		dug = maxi(dug - 1, 0)
		_place_face()
		_place_crew()
		await hud.say("SPK_MINER", "D21O_D_COLLAPSE")
	player.frozen = false
	phase = "dig"
	need_support = false
	_update_objective()


func _breach() -> void:
	phase = "breach"
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	# Dragan "dinle" der: duvar dibinden (6.8 m, sırtı dönük) değil, Tolga'nın yanına gelip (sahneleme raporu)
	await Stage.approach(dragan, player.global_position, 1.5, 1.4)
	dragan.look_target = player
	# Bölüm 10L: Tolga toprağı dinlemeyi Nisan'da Dragan'ın yanında öğrendi (ch10l_heard): sesi ondan önce duyar
	if GameState.flags.get("ch10l_heard", false):
		_heard_first = true
		Audio.sfx("timer_tick", -6.0, 0.6)
		await hud.say("SPK_TOLGA", "D21O_T_LISTEN_FIRST")
		await hud.say("SPK_MINER", "D21O_D_LISTEN_K")
	else:
		await hud.say("SPK_MINER", "D21O_D_LISTEN")
		Audio.sfx("timer_tick", -6.0, 0.6)
		await hud.say("SPK_TOLGA", "D21O_T_LISTEN")
	# Duvar açılır: karşıda Grant'in adamlarından biri, elinde fener
	Audio.sfx("land_thud", 0.0, 0.7)
	Vfx.dust(self, face.global_position + Vector3(0, 1.2, 0.3), 1.2)
	face.visible = false
	for c in face.get_children():
		if c is StaticBody3D:
			c.queue_free()
	enemy.visible = true
	enemy.global_position = face.global_position + Vector3(0.2, 0, -1.4)
	enemy.face_toward(player.global_position)
	enemy.equip("lamp")                 # "elinde fener": yalnız ışık vardı, kandil görünmüyordu
	# Kazan adam ve Dragan Tolga'nın arkasına çekilir: başları karşıdaki adamı kadrajda örtüyordu
	digger.position = face.position + Vector3(0.55, 0, 3.4)
	dragan.position = face.position + Vector3(-0.6, 0, 3.6)
	player.global_position = face.global_position + Vector3(0.3, 0.05, 2.2)
	player.face(enemy.global_position + Vector3(0, 1.5, 0))
	await get_tree().create_timer(0.6, false).timeout
	await hud.say("SPK_TOLGA", "D21O_T_FACE")
	var opts := ["UI_C21_WAVE"]
	if "chickpeas" in GameState.bag:
		opts.append("UI_C21_LEB")       # cebinde leblebi yoksa seçenek de yok
	var c := await hud.choose(opts, 0.0, 0)
	if c == 1:
		player.hold_now("chickpeas")    # avuçta leblebi
	player.hand_gesture("show", 2.4)    # elini kaldırır / avucunu açar
	if c == 0 and enemy.rig:
		get_tree().create_timer(0.5, false).timeout.connect(enemy.rig.emote.bind("wave"))    # "adam da kaldırır"
	if c == 1:
		# Avuçtaki leblebi karşı lağımcının eline geçer (avuç açılıp leblebi sessizce harcanıyordu)
		await Handover.pass_to(self, player, enemy, Handover.item_model("chickpeas"))
	await hud.say("SPK_TOLGA", "D21_T_LEB" if c == 1 else "D21_T_WAVE")
	if c == 1:
		GameState.spend("chickpeas", "miner_leb_21o")
		if enemy.rig:
			enemy.emote("eat")
	enemy.leave(player.global_position, 6.0, 2.0, true)
	await get_tree().create_timer(0.8, false).timeout
	await hud.say("SPK_MINER", "D21O_D_FIRE")


func _escape() -> void:
	phase = "escape"
	player.frozen = false
	_escape_t = ESCAPE_TIME
	hud.set_objective(tr("UI_OBJ21O_ESCAPE"), Vector3(0, 1.5, 2.5))
	# Oyuncu çıkışa dönük başlar ve duman iki metre geriden gelir: karşıdaki adama bakarken serbest kalan oyuncuyu
	# görünmeyen duman iki saniyede yakalıyordu (ekranda 14 sn yazarken)
	player.face(Vector3(0, 1.5, 2.5))
	var smoke_z := face.position.z - 2.0
	# Madenciler de kaçar: kazan adam kazmayı bırakıp önden koşar, Dragan oyuncunun yanında kalır. Eskiden ikisi de kazı
	# yüzünde dikili kalıyordu; Dragan sonra kuyuda "ikimiz de çıktık" diyordu.
	digger.set_activity("")
	dragan.look_target = null
	if GameState.autotest:
		if GameState.autotest_variant == "smoke":
			_escape_t = 0.05
		else:
			player.global_position = Vector3(0, 0.05, 2.5)
	while _escape_t > 0.0 and not escaped:
		await get_tree().process_frame
		if get_tree().paused:
			continue                      # duraklatmada duman ilerlemesin
		var dt := get_process_delta_time()
		_escape_t -= dt
		smoke_z += dt * (SEG * GOAL / ESCAPE_TIME) * 1.05
		env.fog_density = lerpf(0.04, 0.35, 1.0 - _escape_t / ESCAPE_TIME)
		env.fog_light_color = Color("3a2a1c").lerp(Color("6a5040"), 1.0 - _escape_t / ESCAPE_TIME)
		hud.set_chase(tr("UI_CH21O_SMOKE") % maxi(0, int(ceil(_escape_t))), 1.0 - _escape_t / ESCAPE_TIME)
		if player.global_position.z > 1.5:
			escaped = true
		elif player.global_position.z < smoke_z:
			_escape_t = 0.0
	hud.set_chase("", 0.0)
	hud.set_objective("")
	player.frozen = true
	if not escaped:
		Audio.sfx("crowd_gasp", -4.0, 0.8)
		await hud.fade_to(1.0, 0.6)
		player.global_position = Vector3(0.3, 0.05, 1.8)     # Dragan'dan 1,5 m (0,85 m'de yüzü kadrajı kaplıyordu)
		# Dragan çekip çıkardı: kuyuda yanında; kazan adam da çıkmış
		dragan.position = FLEE_DRAGAN
		digger.position = FLEE_DIGGER
		dragan.look_target = player
		player.face(dragan.global_position + Vector3(0, 1.5, 0))
		env.fog_density = 0.08
		await hud.fade_to(0.0, 0.8)
		await hud.say("SPK_MINER", "D21O_D_PULLED")
		Audio.sfx("cough", -4.0)
		player.duck(0.12, 0.35)          # öksürükte iki büklüm
		player.shake(0.25)
		await hud.say("SPK_TOLGA", "D21O_T_COUGH")
	else:
		env.fog_density = 0.08
		# "İkimiz de çıktık": Dragan da kuyuya varmış olsun (geride kaldıysa son adımları)
		var wt := 0.0
		while dragan.position.z < FLEE_DRAGAN.z - 0.4 and wt < 3.0:
			await get_tree().process_frame
			if get_tree().paused:      # duraklatmada sayaç akmaz
				continue
			wt += get_process_delta_time()
		if dragan.position.z < FLEE_DRAGAN.z - 0.4:
			dragan.position = FLEE_DRAGAN
		dragan.look_target = player
		await hud.say("SPK_MINER", "D21O_D_OUT")
	await hud.say("SPK_TOLGA", "D21O_T_END")
	await hud.say("SPK_NIHAT", "D21O_N_END")
	_outcome = "21O.1" if escaped else "21O.2"
	Siege.record(21, _photo, "SIEGE_NOTE_21O_%s" % _outcome.split(".")[1])


## Kaçışta madencilerin kuyudaki yerleri (Dragan destek yığınının karşı yanında: yığın x -0.1…1.2, z 2.1…2.4)
const FLEE_DRAGAN := Vector3(-0.8, 0.0, 2.9)
const FLEE_DIGGER := Vector3(0.4, 0.0, 1.0)


## Kaçış: Dragan oyuncunun en çok iki adım önünde koşar, oyuncu geride kalırsa durup döner ve el eder (yanında kalır);
## kazan adam kazmayı bırakıp oyuncunun bir adım ardından koşar (dar tünelde içinden geçmesin diye önüne geçmez).
## out: oyuncu çıktı, Dragan da kuyuya koşar.
func _crew_flee(dt: float, out := false) -> void:
	var dz := minf(player.global_position.z - 1.1, FLEE_DIGGER.z) - digger.position.z
	if dz > 0.05:
		digger.look_target = null
		digger.position.z += minf((3.6 if dz < 2.5 else 5.4) * dt, dz)
		digger.position.x = move_toward(digger.position.x, clampf(player.global_position.x, -0.5, 0.5), dt * 1.2)
	elif digger.look_target == null:
		digger.look_target = player
	var want := FLEE_DRAGAN.z if out else minf(player.global_position.z + 1.6, FLEE_DRAGAN.z)
	var gap := want - dragan.position.z
	if gap > 0.05:
		dragan.look_target = null
		var sp := 3.4 if gap < 2.5 else 5.4      # geride kaldıysa (oyuncu öne geçtiyse) yetişir
		dragan.position.z += minf(sp * dt, gap)
		dragan.position.x = move_toward(dragan.position.x, FLEE_DRAGAN.x, dt * 1.2)
		_wave_t = 0.0
	elif dragan.position.z < FLEE_DRAGAN.z - 0.2:
		# Oyuncuyu bekler: döner, el eder ("gel!")
		dragan.look_target = player
		_wave_t += dt
		if _wave_t > 1.4:
			_wave_t = 0.0
			dragan.emote("wave")
	else:
		dragan.look_target = player


var _wave_t := 0.0


func _process(delta: float) -> void:
	_t += delta
	for i in _lights.size():
		(_lights[i] as OmniLight3D).light_energy = 1.2 + sin(_t * 7.0 + i) * 0.15
	if phase == "escape":
		_crew_flee(delta, escaped)
	if phase == "dig" and not need_support:
		var near := player.focus_id == "face"
		if near and Input.is_action_pressed("interact"):
			_dig += delta
			player.shake(0.05)
			if is_instance_valid(_pick):
				_pick.rotation_degrees.x = -20.0 + 45.0 * absf(sin(_dig * PI / 0.45))     # her vuruşta kazma iner
			if fmod(_dig, 0.45) < delta:
				Audio.sfx("pick_tap", -6.0, randf_range(0.85, 1.05))     # kazma toprağa (kazı sessizdi)
			hud.set_chase(tr("UI_CH21O_DIG"), _dig / DIG_TIME, false, false)    # iş çubuğu: kovalama müziği değil
			if _dig >= DIG_TIME:
				_dig = 0.0
				hud.set_chase("", 0.0)
				_dig_done()
		elif _dig > 0.0:
			_dig = maxf(0.0, _dig - delta)
			if _dig <= 0.0:
				hud.set_chase("", 0.0)


## Tolga'nın kazması: sol elde, sap aşağıda; kazarken iner kalkar (kazıda elde hiçbir şey yoktu).
var _pick: Node3D


func _give_pick() -> void:
	_pick = Node3D.new()
	_pick.position = Vector3(-0.24, -0.34, -0.55)
	_pick.rotation_degrees.x = -20.0
	player.camera.add_child(_pick)
	Props.cyl(_pick, 0.018, 0.5, Vector3(0, 0.16, 0), Color("6a4a2a"), Vector3.ZERO, 6)
	Props.box(_pick, Vector3(0.32, 0.04, 0.04), Vector3(0, 0.4, 0), Color("6a6e74"))
	Props.strip_outlines(_pick)
	player.free_hold = Vector3(-0.24, -0.34, -0.55)


func _drop_pick() -> void:
	if is_instance_valid(_pick):
		_pick.queue_free()
	_pick = null
	player.free_hold = Vector3.INF


func _on_focus(id: String) -> void:
	match id:
		"face":
			if is_instance_valid(_beam):
				hud.set_prompt(tr("UI_PROMPT21O_SUPPORT"))
			else:
				hud.set_prompt(tr("UI_PROMPT21O_DIG") if phase == "dig" and not need_support else "")
		"supports":
			hud.set_prompt(tr("UI_PROMPT21O_SUPPORT") if phase == "dig" and need_support else "")
		_:
			hud.set_prompt("")


## Direk girişteki yığından alınır, omuzda kazı yüzüne taşınır, orada tavana dikilir. Eskiden girişte E'ye basınca
## direk 10-20 m ötedeki kazı yüzünde kendiliğinden beliriyordu (taşıyan da, çakan da yoktu).
var _beam: Node3D


func _on_interact(id: String) -> void:
	if id == "supports" and phase == "dig" and need_support and not is_instance_valid(_beam):
		if is_instance_valid(_pick):
			_pick.visible = false             # kazma bele: iki el direkte
		_beam = Node3D.new()
		player.camera.add_child(_beam)
		_beam.position = Vector3(0.3, -0.42, -0.9)
		Props.cyl(_beam, 0.08, 2.0, Vector3.ZERO, Color("6a4a2c"), Vector3(80, 25, 0), 6)
		Props.strip_outlines(_beam)
		player.free_hold = Vector3(-0.05, -0.36, -0.7)
		player.speed_mult = 0.75
		Carry.attach(player, _beam, {"weight": 0.8})
		Audio.sfx("land_pot", -10.0, 0.8)
		_update_objective()
		if GameState.autotest:
			_place_beam()
	elif id == "face" and is_instance_valid(_beam):
		_place_beam()


func _place_beam() -> void:
	if not is_instance_valid(_beam):
		return
	if not GameState.autotest:
		await Stage.walk_player(player, face.global_position, 1.6, face.global_position + Vector3(0, 1.6, 0), 2.0)
	_beam.queue_free()
	_beam = null
	player.free_hold = Vector3.INF
	if is_instance_valid(_pick):
		_pick.visible = true
		player.free_hold = _pick.position
	player.speed_mult = 1.0
	need_support = false
	_support(dug - 1)
	player.hand_gesture("reach")
	Audio.sfx("land_pot", -8.0, 0.8)
	hud.bark("SPK_MINER", "D21O_D_SUPPORT", 2.0)
	_update_objective()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(21, _outcome)
	await Siege.show_page(hud, 21)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(21)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW21O_TITLE")
	c.nodes = [
		{"id": "dig", "key": "FLOW21O_DIG", "pos": Vector2(0.5, 0.12)},
		{"id": "meet", "key": "FLOW21_TUNNEL", "pos": Vector2(0.5, 0.3)},
		{"id": "21O.1", "key": "FLOW_21O_1", "pos": Vector2(0.3, 0.52), "outcome": true},
		{"id": "21O.2", "key": "FLOW_21O_2", "pos": Vector2(0.7, 0.52), "outcome": true},
	]
	c.edges = [["dig", "meet"], ["meet", "21O.1"], ["meet", "21O.2"]]
	for k in ["dig", "meet", _outcome]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH21O_STATS") % [dug, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("21o"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "21O.1", "smoke": "21O.2", "lose": "21O.1"}.get(v, "21O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("21", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and dug == GOAL
	# Karşı lağımcı baskını yaşanmış olmalı; yenilgi testinde düşülmüş ve baskın kaybedilmiş olmalı
	ok = ok and raided and (raid_won != v.ends_with("lose")) and _heard_first == (v == "ear")
	if v.ends_with("lose"):
		ok = ok and player.downs >= 1
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=21o variant=%s outcome=%s dug=%d raid=%s ear=%s" % ["PASS" if ok else "FAIL", v, _outcome, dug, raid_won,
		_heard_first])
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
	player.show_remote(false)
	dug = 3
	_place_face()
	_place_crew()
	_support(1)
	player.global_position = face.global_position + Vector3(0.4, 0.05, 3.2)
	await get_tree().create_timer(0.8, false).timeout
	player.face(digger.global_position + Vector3(0, 1.2, 0))
	hud.set_objective(tr("UI_OBJ21O_DIG") % [3, GOAL], face.global_position)
	await _shot_png("c21o_01_dig.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = face.global_position + Vector3(-0.7, 1.7, 4.2)
	cv.look_at(face.global_position + Vector3(0.2, 1.0, 0), Vector3.UP)
	cv.fov = 62.0
	cv.make_current()
	await _shot_png("c21o_cover.png")
	# Kaçış: Dragan önde koşar, kazan adam arkadan gelir; kuyuda ikisi de oyuncunun yanında
	dug = GOAL
	_place_face()
	_place_crew()
	face.visible = false
	zaganos.visible = false        # oyunda paşa kazının başında kuyudan çıkıp gitmişti
	player.global_position = Vector3(0.2, 0.05, -9.0)
	phase = "escape"
	cv.global_position = Vector3(0.4, 1.65, -9.3)
	cv.look_at(Vector3(-0.6, 1.0, -5.0), Vector3.UP)
	await get_tree().create_timer(0.9, false).timeout
	await _shot_png("c21o_02_escape_ahead.png")
	cv.global_position = Vector3(0.3, 1.65, -8.7)
	cv.look_at(Vector3(0.2, 1.0, -14.0), Vector3.UP)
	await _shot_png("c21o_03_escape_behind.png")
	player.global_position = Vector3(0.3, 0.05, 1.8)
	escaped = true
	await get_tree().create_timer(4.0, false).timeout
	cv.global_position = Vector3(0.5, 1.65, 1.4)
	cv.look_at(Vector3(-0.7, 1.2, 3.4), Vector3.UP)
	await _shot_png("c21o_04_out.png")
	cv.global_position = Vector3(0.3, 1.65, 2.6)
	cv.look_at(Vector3(0.3, 1.0, -1.5), Vector3.UP)
	await _shot_png("c21o_05_out_back.png")
	get_tree().quit()
