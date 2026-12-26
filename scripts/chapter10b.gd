extends Node3D
## Bölüm 10B — Büyük Atış (Tolga · 25 Nisan 1453). CHAPTERS Bölüm 10, STORY_BRANCHES Son 6, EXPANSION §3.
##
## 9.2'de Urban'ın teklifi kabul edildi. Topçu sahasında bir gün:
##   1. Döküm: bronzu üç kalıba dök (güç çubuğu; yeşilde dur). Döküm kalitesi 0–3.
##   2. Topa ad koy (Pazartesi / Koli / Sigorta / Küp).
##   3. Fatih sahaya gelir. Çatlak bantlı değilse ve 📦 çantadaysa şimdi bantlanabilir.
##   4. Barut: normal / iki katı / iki katı + 🔋 powerbank.
##   5. ⏱ Açı: 📱 hesap makinesi (%1) · 👁 göz kararı · 🧊 Rubik küpü.
##   6. ⏱ Fitil: 🔥 çakmak / meşale / Urban yaksın.
## Risk = bantsız çatlak + zayıf döküm (<2) + iki katı barut (powerbank: +2). Risk ≥ 2 → Büyük Patlama.
##   10B.1 Gülle Galata'daki şarap fıçısına (W5) · 10B.2 Yirmi metre öteye (W5)
##   10B.3 Büyük Patlama: ağır çekimde herkes uçar, Tolga Fatih'in önüne düşer (W5B, Paradoks +40)
##   --autotest[=eye|boom|untaped|tape|cube|next]   (varsayılan: 10B.1; cube: açıyı küp hesaplar)

const CANNON := Vector3(3.0, 0.0, -21.0)
const URBAN_AT := Vector3(5.8, 0.0, -23.6)
const TOLGA_AT := Vector3(5.4, 0.0, -16.0)
const FATIH_AT := Vector3(11.0, 0.0, -16.2)
const FOUNDRY := Vector3(13.0, 0.0, -26.5)
const GOAT_TENT := Vector3(17.0, 0.0, -6.0)      # Sultan'ın geliş yolundan uzak (19; −12)'de alay çadırın içinden geçiyordu
const DOKUM_YERI := Vector3(9.8, 0.0, -22.7)      # Tolga'nın döküm yaptığı yer
const TopBandi := preload("res://scripts/level/top_bandi.gd")
const POUR_SPEED := 0.55
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const SPEAKERS := {"urban": "SPK_URBAN", "fatih": "SPK_FATIH", "kadri": "SPK_KADRI", "rider": "SPK_RIDER",
	"hasan": "SPK_HASAN", "huseyin": "SPK_HUSEYIN"}

var day: CampDay
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _quality := 0              # döküm: yeşilde durdurulan kalıp sayısı
var _risk := 0
var _taped := false
var _powder := 0               # 0 normal · 1 iki katı · 2 powerbank
var _calc := "eye"             # phone / eye / cube
var _name := 0
var fatih: Person
var urban: Person
var hasan: Soldier
var huseyin: Soldier
var gunners: Array[Soldier] = []
var chicken: Chicken
var tolga_double: Person
var _crucible: Node3D
var _stream: MeshInstance3D
var _molds: Array[MeshInstance3D] = []
var _ball: Node3D
var _cine: Camera3D
var _agir := false                # patlamanın ağır çekimi sürüyor
var _is_id := ""                  # oyuncunun E ile yapacağı iş ("" yok)
var _is_istem := ""
var _yakin_kaldi := false         # fitil yanarken topun dibinden çekilmedi


func _ready() -> void:
	GameState.snapshot(10)
	_apply_autotest_setup()
	_taped = GameState.flags.get("cannon_taped", false)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	day = CampDay.al(self, {"ates": load("res://scripts/acikdunya/yol.gd").yolda()})      # 9'dan yürüyerek gelindiyse aynı ordugâh
	day.meydan_doldur()
	if day.ring_node:
		day.ring_node.queue_free()
	# Sahadaki Urban sahnenin Urban'ı olur
	urban = day.urban
	urban.position = URBAN_AT
	urban.look_target = player
	urban.set_activity("")          # bu bölümde örste dövmez: çekiç elinden kalkar (CampDay ona çekiç veriyor)
	day.goat.chase = null
	day.goat.caught = true
	day.goat.position = CANNON + Vector3(-2.5, 0, -3.5)
	_build_field()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[9] = "9.2"
	GameState.chapter_outcomes[6] = "6a.3"
	GameState.flags["cannon_taped"] = true
	if not GameState.flags.get("bag_override", false):      # --bag=... verildiyse çanta olduğu gibi
		for id in ["phone", "tape", "powerbank", "lighter"]:
			if not id in GameState.bag:
				GameState.bag.append(id)
	match GameState.autotest_variant:
		"untaped", "tape":
			GameState.flags["cannon_taped"] = false
		"ulighter":
			# 6a'da Urban çakmağı "fitil kutusu" diye cebine attı
			GameState.bag.erase("lighter")
			GameState.flags["given"] = {"lighter": "urban"}


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout      # duraklatmada beklemez


# ================================================================ sahne

func _cannon_dir() -> Vector3:
	return (day.cannon.global_transform.basis * Vector3(0, 0, 1)).normalized()


## Döküm ocağı: iki sıra yontma taş, kenarında taş dudak, içinde kor yatağı ve alevler; yanda körük, odun ve kömür küfesi
## (tahta sandık üstünde ışıyan sarı levhaydı). Çarpışması çağıranın kutusu.
func _ocak_kur(f: Vector3) -> void:
	var o := Node3D.new()
	o.name = "DokumOcagi"
	o.position = f + Vector3(0, 0, -1.2)
	add_child(o)
	var rn := RandomNumberGenerator.new()
	rn.seed = 1453
	var ton := [Color("8d8272"), Color("9a8d79"), Color("7c7265"), Color("a0937f")]
	var bl: Array = []
	for kat in 3:
		var y: float = [-0.04, 0.38, 0.76][kat]
		var h: float = [0.42, 0.38, 0.16][kat]
		var t: float = [0.3, 0.3, 0.36][kat]
		for yan in 4:      # ön, arka, sol, sağ
			var uz: float = 2.44 if yan < 2 else 1.64 - 2.0 * t
			var x := -uz * 0.5
			while x < uz * 0.5 - 0.02:
				var en := minf(rn.randf_range(0.34, 0.62), uz * 0.5 - x)
				if uz * 0.5 - x - en < 0.2:
					en = uz * 0.5 - x
				var m := x + en * 0.5
				var is_: Color = ton[rn.randi() % 4]
				if kat == 2:
					is_ = is_.darkened(0.38)      # üst sıra is tutmuş
				var p := Vector3(m, y, (0.82 - t * 0.5) * (1.0 if yan == 0 else -1.0)) if yan < 2 else Vector3((1.22 - t * 0.5) * (-1.0 if yan == 2 else 1.0), y, m)
				var b := Vector3(en - 0.015, h - 0.01, t) if yan < 2 else Vector3(t, h - 0.01, en - 0.015)
				bl.append([p, b, rn.randf_range(-1.5, 1.5), is_])
				x += en
	Moloz.blok(o, bl)
	var kum := Moloz.dolgu(o, Vector3(0, 0.76, 0), 0.62, 0.05, Color("2b2420"), 10, 7)
	kum.scale = Vector3(1.5, 1.0, 0.92)
	for i in 2:
		var k := Node3D.new()
		k.position = Vector3(-0.42 + i * 0.84, 0.8, 0.0)
		o.add_child(k)
		Mutfak.koz_yatagi(k, 0.0, 0.46, 11 + i)
	Mutfak.ates_kume(o, 0.8, 0.5, 0.34, 1.2)
	# Körük: iki ağaç kapak, arası deri körük, ucu demir boru (ocağın batı yüzünden girer)
	var kr := Node3D.new()
	kr.position = Vector3(-2.02, 0.0, -0.35)
	o.add_child(kr)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ks := 7
	for yan: float in [-1.0, 1.0]:
		for i in ks:
			var y0 := lerpf(0.42, 0.78, float(i) / ks)
			var y1 := lerpf(0.42, 0.78, float(i + 1) / ks)
			var s0 := 0.27 - (0.05 if i % 2 == 0 else 0.0)
			var s1 := 0.27 - (0.05 if i % 2 == 1 else 0.0)
			var a := [Vector3(-0.5, y0, yan * s0), Vector3(-0.5, y1, yan * s1), Vector3(0.45, 0.42 + (y1 - 0.42) * 0.25, yan * s1 * 0.35), Vector3(0.45, 0.42 + (y0 - 0.42) * 0.25, yan * s0 * 0.35)]
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color("6b4329").darkened(0.12 * (i % 2)))
				st.add_vertex(a[v])
	for i in ks:      # arka yüz
		var y0 := lerpf(0.42, 0.78, float(i) / ks)
		var y1 := lerpf(0.42, 0.78, float(i + 1) / ks)
		var s0 := 0.27 - (0.05 if i % 2 == 0 else 0.0)
		var s1 := 0.27 - (0.05 if i % 2 == 1 else 0.0)
		var a := [Vector3(-0.5, y0, -s0), Vector3(-0.5, y1, -s1), Vector3(-0.5, y1, s1), Vector3(-0.5, y0, s0)]
		for v: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color("5d3a24").darkened(0.12 * (i % 2)))
			st.add_vertex(a[v])
	st.generate_normals()
	var dm := StandardMaterial3D.new()
	dm.vertex_color_use_as_albedo = true
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dm.roughness = 0.8
	var dmi := MeshInstance3D.new()
	dmi.mesh = st.commit()
	dmi.material_override = dm
	kr.add_child(dmi)
	Mutfak.kalaslar(kr, [
		[Vector3(1.02, 0.045, 0.58), Vector3(-0.02, 0.4, 0), Color("7a5a3a")],
		[Vector3(1.04, 0.045, 0.58), Vector3(-0.02, 0.665, 0), Color("86643f"), Vector3(0, 0, -15.0)]])
	var di: Array = []
	for sx: float in [-0.42, 0.36]:
		for sz: float in [-0.22, 0.22]:
			di.append([Vector3(sx, -0.08, sz * 1.15), Vector3(sx, 0.39, sz), 0.035])
	di.append([Vector3(-0.5, 0.82, 0), Vector3(-1.02, 0.98, 0), 0.024])
	Mutfak.direkler(kr, di, Color("6d5034"), 5)
	Mutfak.direkler(kr, [[Vector3(0.42, 0.46, 0), Vector3(0.94, 0.74, 0.12), 0.035]], Color("3a3634"), 6)
	Mutfak.kati(kr, Vector3(1.1, 0.8, 0.6), Vector3(-0.02, 0.4, 0))
	# Odun istifi, kömür küfesi, maşa
	var od: Array = []
	for i in 9:
		var s := 0 if i < 4 else (1 if i < 7 else 2)
		var j: int = i - [0, 4, 7][s]
		var z := -0.2 + j * 0.17 + s * 0.085
		od.append(Mutfak.direk(Vector3(1.52, 0.08 + s * 0.145, z), Vector3(2.38, 0.08 + s * 0.145, z + rn.randf_range(-0.03, 0.03)), 0.085, i * 1.3))
	Mutfak.coklu(o, "esya/el/esya_kutuk", od)
	Mutfak.toprak_kufe(o, Vector3(1.72, 0, -0.78), Vector3(0.6, 0.5, 0.6), 30.0, Color("1c1917"), 9)
	Mutfak.kati(o, Vector3(1.0, 0.5, 1.1), Vector3(1.95, 0.25, -0.35))
	Mutfak.tabela(self, f + Vector3(0, 0, -2.75), "DÖKÜMHANE")


func _bant_sar(crack: Node3D) -> void:
	TopBandi.sar(day.cannon, crack)


func _build_field() -> void:
	# Dökümhane: ocak, pota, üç toprak kalıp
	var f := FOUNDRY
	if Mutfak.acik():
		Mutfak.kati(self, Vector3(2.4, 0.9, 1.6), f + Vector3(0, 0.45, -1.2))
		_ocak_kur(f)
	else:
		Props.solid(self, Vector3(2.4, 0.9, 1.6), f + Vector3(0, 0.45, -1.2), Color("6a5040"))      # ocak katı
		var glow := Props.box(self, Vector3(1.4, 0.2, 0.9), f + Vector3(0, 0.95, -1.2), Color("ff7a2a"), Vector3.ZERO, 2.0)
		glow.material_override = Props.mat(Color("ff7a2a"), 2.5, false, "", false)
		Props.label(self, "DÖKÜMHANE", f + Vector3(0, 2.6, -2.05), 30, Color("f2e6c9"), Vector3.ZERO, 2.4)
	var fl := OmniLight3D.new()
	fl.position = f + Vector3(0, 1.6, -1.2)
	fl.light_color = Color("ff9a4a")
	fl.light_energy = 1.6
	fl.omni_range = 6.0
	add_child(fl)
	day.lights.append(fl)
	_crucible = Node3D.new()
	_crucible.position = f + (POTA_EV if POTA else Vector3(0, 1.5, -0.4))
	add_child(_crucible)
	var kap := Node3D.new()
	_crucible.add_child(kap)
	Props.cyl(kap, 0.35, 0.6, Vector3(0, 0, 0), Color("7a7068"), Vector3.ZERO, 10, 0.28)      # tur 2: kil-demir pota, zeminden ayrılsın
	_melt = Props.cyl(_crucible, 0.3, 0.02, Vector3(0, 0.29, 0), Color("ffb040"), Vector3.ZERO, 28 if POTA else 10)
	_melt.material_override = Props.mat(Color("ffb040"), 3.0, false, "", false)
	if POTA:
		EsyaModel.k38_el(kap, "dokum_potasi")
		_pota_egim(0.0)
	else:
		for sx in [-0.8, 0.8]:
			Props.make_solid(Props.cyl(self, 0.05, 1.6, f + Vector3(sx, 0.8, -0.4), Color("3a3a3e"), Vector3.ZERO, 5))
		Props.cyl(self, 0.03, 1.7, f + Vector3(0, 1.55, -0.4), Color("3a3a3e"), Vector3(0, 0, 90), 4)
	_stream = Props.cyl(self, 0.022 if POTA else 0.05, 1.0, Vector3.ZERO, Color("ffb040"), Vector3.ZERO, 10 if POTA else 6, 0.034 if POTA else -1.0)
	_stream.material_override = Props.mat(Color("ffb040"), 3.0, false, "", false)
	_stream.visible = false
	for i in 3:
		var mp := f + Vector3(-1.4 + i * 1.4, 0, 1.4)
		var kalip := Props.cyl(self, 0.45, 0.9, mp + Vector3(0, 0.45, 0), Color("8a6a4a"), Vector3.ZERO, 10)
		Props.make_solid(kalip)      # kalıp
		if POTA:
			kalip.visible = false       # çarpışması kalır, görünen model
			var kd := Node3D.new()
			add_child(kd)
			kd.position = mp
			kd.rotation.y = i * 2.1
			Props.cyl(kd, 0.45, 0.9, Vector3(0, 0.45, 0), Color("8a6a4a"), Vector3.ZERO, 10)
			EsyaModel.k38_el(kd, "dokum_kalibi")
		var fill := Props.cyl(self, 0.32, 0.02, mp + Vector3(0, 0.1, 0), Color("ffb040"), Vector3.ZERO, 28 if POTA else 10)
		fill.material_override = Props.mat(Color("ffb040"), 2.0, false, "", false)
		fill.visible = false
		_molds.append(fill)
	# Topçular
	for i in 3:
		var g := Soldier.new(Color("7a5a2a"), "stand", "turban")
		g.position = CANNON + Vector3(-3.0 + i * 1.3, 0, -3.0 - (i % 2) * 0.8)
		g.rotation.y = PI * 0.2
		add_child(g)
		gunners.append(g)
	# Keçinin konacağı çadır
	Night.tent(self, GOAT_TENT, 2.0, Color("d8cbb0"), Color("3a6b3a"))
	# Sinerji: sahanın kenarında dolaşır
	chicken = Chicken.new()
	chicken.position = CANNON + Vector3(4.0, 0, 3.0)
	chicken.yard = Rect2(CANNON.x + 2.2, CANNON.z + 1.7, 4.0, 3.0)      # gezinir (yalnız yeri veriliyordu: olduğu yerde duruyordu)
	chicken._catch_cd = 1.0e9      # ordugâhın yakalama sayacına karışmaz
	add_child(chicken)
	# Fatih ve muhafızları (sonradan gelir)
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true, "robe": Color("c8323a"),
		"hair": Color("2a1e14"), "skin": Color("e0b08a")})
	fatih.scale = Vector3(1.06, 1.06, 1.06)
	fatih.visible = false
	add_child(fatih)
	hasan = Soldier.new(Color("b3262d"), "stand", "bork")
	hasan.set_meta("spk", "SPK_HASAN")
	huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	for g in [hasan, huseyin]:
		g.visible = false
		add_child(g)
	# Tolga'nın ikizi: geniş planda uçan Tolga (birinci şahıs kameranın dışından görünür)
	tolga_double = player._me_person()      # o anki kılığıyla (fessiz ya da kaftanlı Tolga patlamada fesli uçuyordu)
	tolga_double.visible = false
	add_child(tolga_double)
	# Gülle
	_ball = Node3D.new()
	add_child(_ball)
	if Mutfak.esya(_ball, "esya_gulle", Vector3(0, -0.45, 0), Vector3.ONE * 0.9) == null:
		Props.ball(_ball, 0.45, Vector3.ZERO, Color("4a4a50"), Vector3.ONE, 10)
	_ball.visible = false
	# 8.4: Hikmet "Urban'ın atölyesine gidiyorum" demişti; ocağın yanında kendi işinde (bütün gün ortada yoktu)
	if str(GameState.chapter_outcomes.get(8, "")) == "8.4":
		var hk := Hikmet.new()
		add_child(hk)
		hk.position = CampDay.FURNACE_C + Vector3(3.3, 0, 0.4)
		hk.position.y = CampDay.height(hk.position.x, hk.position.z)
		hk.rotation.y = -PI * 0.5
	# Göz kararı atılan güllenin düşeceği çayır (söz "çayır" diyor, düştüğü yer çıplak meydandı)
	var cy := CANNON + _cannon_dir() * 22.0
	Nature.ground_detail(self, Rect2(cy.x - 3.2, cy.z - 2.6, 6.4, 5.2), "grass", 9.0, 1027, func(x: float, z: float) -> float: return CampDay.height(x, z),
		func(x: float, z: float) -> bool: return Vector2(x - cy.x, (z - cy.z) * 1.25).length() < 3.0)


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH10B_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH10B_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	_capture_mouse()
	if GameState.autotest:
		player.global_position = DOKUM_YERI + Vector3(0, 0.1, 0)
		player.face(FOUNDRY + Vector3(0, 1.2, 0))
		urban.position = FOUNDRY + Vector3(-1.8, 0, -0.2)
		await hud.fade_to(0.0, 1.0)
		await _say("SPK_URBAN", "D10B_U_01")
		await _t("D10B_T_02")
		await _say("SPK_URBAN", "D10B_U_03")
	else:
		# Urban topun başında karşılar, konuşa konuşa ocağa yürür; oyuncu peşinden gider (açılış baştan sona donuktu)
		player.global_position = TOLGA_AT + Vector3(0.4, 0.1, 0.6)
		urban.global_position = TOLGA_AT + Vector3(1.6, 0, -2.6)
		player.face(urban.global_position + Vector3(0, 1.5, 0))
		await hud.fade_to(0.0, 1.0)
		await _say("SPK_URBAN", "D10B_U_01")      # ilk söz yüz yüze; gerisi yürürken biter, ocağın başında beklenmez
		hud.say_chain([["SPK_TOLGA", "D10B_T_02"], ["SPK_URBAN", "D10B_U_03"]])
		hud.set_objective(tr("UI_OBJ10B_OCAK"), DOKUM_YERI, 0.3)
		player.frozen = false
		await _wait(0.8)
		urban.look_target = null
		Stage.approach(urban, FOUNDRY + Vector3(-1.8, 0, -0.2), 0.0, 1.5)
		while is_inside_tree() and (hud.chain_busy() or _uzak(DOKUM_YERI) > 1.3):
			await get_tree().process_frame
		await Stage.settle(urban)
		urban.look_target = player
		player.frozen = true
	await _cast()
	await _naming()
	await _fatih_arrives()
	await _prepare()
	await _fire()
	await _radio()
	await _end_chapter()


# ---------------------------------------------------------------- döküm

## G38 POTA: pota ocaktan kalıba kendi başına uçuyor, Urban'ın elleri kenarına değiyordu. Şimdi demir masasının T kolundan iki elle
## tutulur; Urban onu ocaktan çeker, dönerek kalıba getirir, kolu çevirip dudağından döker ve ocağa geri koyar. GDERI_POTA0=1: eskisi
static var POTA := not OS.has_environment("GDERI_POTA0") and EsyaModel.K38 and EsyaModel.acik() and EsyaModel.var_mi("esya/el/esya_dokum_potasi")
const POTA_EV := Vector3(0, 1.24, -0.95)     # ocağın korunda (FOUNDRY'ye göre)
const POTA_Y := 1.25                         # taşınırken
const POTA_KOL := 0.722                      # kabın ortasından T koluna
const POTA_ADIM := 1.38                     # kabın ortasından Urban'ın köküne
const POTA_EGIM := 0.62                      # dökerken (rad)
const POTA_DUDAK := Vector3(0.262, 0.19, 0)  # akıtma ağzı
var _melt: MeshInstance3D
var _pota_u := 0.0                           # 0 ocakta, 1 kalıbın başında
var _pota_x := 0.0
var _pota_f := 0.0


## Erimiş tunç yatay kalır; yüzeyi dudaktan geçer
func _pota_egim(f: float) -> void:
	_pota_f = f
	_melt.rotation = Vector3(0, 0, f)
	var k := clampf(f / 0.3, 0.0, 1.0)
	var x := 0.029 * k                       # kap dibe daralır: elips dudağa kayık
	_melt.position = Vector3(x, lerpf(0.13, 0.198 + (x - 0.236) * tan(f), k), 0)
	_melt.scale = Vector3(lerpf(0.202, 0.207 / cos(f), k) / 0.3, 1.0, lerpf(0.202, 0.19, k) / 0.3)


## Urban ile pota birlikte: u boyunca ocaktan kalıba. Yüzü önce ocağa (kuzey), sonunda kalıba (güney) dönük
func _pota_yol(u: float) -> void:
	_pota_u = u
	var k := smoothstep(0.12, 1.0, u)
	var yon := -1.0 if _pota_x < 0.3 else 1.0           # batıdaki kalıplara batıdan, doğudakine doğudan döner
	var yaw := PI + (-yon) * PI * k
	var z0 := POTA_EV.z + POTA_ADIM
	var yer := FOUNDRY + Vector3(lerpf(0.0, _pota_x, k), 0, lerpf(z0, 1.4 - POTA_ADIM, k) + 0.12 * sin(PI * clampf(u / 0.3, 0.0, 1.0)))
	yer.y = urban.global_position.y
	urban.global_position = yer
	urban.global_rotation = Vector3(0, yaw, 0)
	var y := lerpf(FOUNDRY.y + POTA_EV.y, FOUNDRY.y + POTA_Y + 0.03, smoothstep(0.0, 0.12, u)) + 0.008 * sin(u * 26.0) * sin(PI * u)
	_pota_koy(y)


func _pota_koy(y: float) -> void:
	var b := Basis(Vector3.UP, urban.global_rotation.y + PI)
	# Yürürken potayı kendine çeker (gövde adımda kökün bir karış gerisinde kalıyor, sol el yetişmeyip kolu bırakıyordu)
	var yak := 0.08 * smoothstep(0.0, 0.25, _pota_u) * (1.0 - smoothstep(0.8, 1.0, _pota_u))
	var p := urban.global_position + Basis(Vector3.UP, urban.global_rotation.y) * Vector3(0, 0, POTA_ADIM - yak)
	_crucible.global_transform = Transform3D(b * Basis(Vector3.BACK, -_pota_f), Vector3(p.x, y, p.z))


func _pota_al(kx: float) -> void:
	# Dudak batıya bakar; kalıbın ortasına düşsün diye kap doğuda durur
	var d := POTA_DUDAK.rotated(Vector3.BACK, -POTA_EGIM)
	_pota_x = kx - FOUNDRY.x + d.x
	await Stage.approach(urban, FOUNDRY + Vector3(0, urban.global_position.y - FOUNDRY.y, POTA_EV.z + POTA_ADIM), 0.0, 1.8)
	urban.look_target = null
	urban.set_meta("geri_yuru", true)            # gövdesi potayla döner, yürüdüğü yöne değil
	var y0 := urban.global_rotation.y
	var don := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	don.tween_method(func(k: float): urban.global_rotation = Vector3(0, lerp_angle(y0, PI, k), 0), 0.0, 1.0, _d(0.5)).set_trans(Tween.TRANS_SINE)
	await don.finished
	await _wait(0.2)
	Stage.grip_hold(urban, _crucible, [Vector3(-0.2, 0, POTA_KOL), Vector3(0.2, 0, POTA_KOL)], -1.0, 0.1, {"eksen": Vector3.RIGHT, "r": 0.018})
	await _wait(0.3)
	urban.set_meta("stage_walk", true)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)      # kol çözümünden önce: eller aynı karede potada
	tw.tween_method(_pota_yol, 0.0, 1.0, _d(1.9))
	await tw.finished
	urban.remove_meta("stage_walk")


func _pota_dok(mold: Node3D) -> void:
	var y := _crucible.global_position.y
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(f: float):
		_pota_egim(f)
		_pota_koy(y), 0.0, POTA_EGIM, _d(0.55)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_akis(mold.global_position)


func _akis(dip: Vector3) -> void:
	_stream.visible = true
	var top := _crucible.to_global(POTA_DUDAK)
	_stream.global_position = Vector3(top.x, (top.y + dip.y) * 0.5, top.z)
	_stream.scale = Vector3(1, maxf(top.y - dip.y, 0.05), 1)


func _pota_birak() -> void:
	var y := _crucible.global_position.y
	var egik := _pota_f
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(f: float):
		_pota_egim(f)
		_pota_koy(y), egik, 0.0, _d(0.35))
	await tw.finished
	urban.set_meta("stage_walk", true)
	var tb := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tb.tween_method(_pota_yol, 1.0, 0.0, _d(1.7))
	await tb.finished
	urban.remove_meta("stage_walk")
	Stage.grip_release(urban)
	urban.remove_meta("geri_yuru")
	urban.look_target = player


func _cast() -> void:
	phase = "cast"
	hud.set_objective(tr("UI_OBJ10B_CAST"))
	await _say("SPK_URBAN", "D10B_U_CAST_INTRO")
	var meter := KickMeter.new()
	meter.add_to_group("is_olcer")      # çubuk açıkken E çubuğundur: söz sürerken basış çubuğu durdurmuyor, cümleyi geçiyordu
	hud.add_child(meter)
	var vp := get_viewport().get_visible_rect().size
	meter.position = Vector2((vp.x - meter.size.x) / 2.0, vp.y * 0.24)   # hedef kutusunun altında (üstüne biniyordu)
	var auto_bad := GameState.autotest_variant == "untaped"
	for i in 3:
		meter.label_text = GameState.tr_pad("UI_CH10B_POUR") % (i + 1)
		meter.visible = true
		var mold := _molds[i]
		player.face(mold.global_position + Vector3(0, 0.5, 0))
		mold.visible = true
		if POTA:
			while hud.chain_busy() and not GameState.autotest:      # Urban'ın önceki kalıp için sözü potayı alırken biter
				await get_tree().process_frame
				if urban.global_position.distance_to(FOUNDRY) < 3.0:
					break
			await _pota_al(mold.global_position.x)
			await _pota_dok(mold)
			player.show_prop("ladle", 30.0)      # kepçe tunç akarken elde (4,5 sn önce boşa eğiliyordu)
			player.hand_gesture("pour")
		else:
			player.show_prop("ladle", 30.0)
			player.hand_gesture("pour")
			# Urban kalıbın öbür yanına geçer, potayı iki elinden kavrayıp eğer (pota kendi kendine eğiliyordu,
			# Urban'ın eli kalıba ve potaya değmiyordu)
			# Potanın yolunun dışında, kalıbın dış yanında durur (pota ocaktan kalıba gelirken gövdesinin içinden geçmesin)
			var mp := mold.global_position
			# Batıdaki iki kalıpta batı yanı (Tolga'nın güneybatıdan baktığı yerden potanın yanında görünür), doğudakinde doğu
			# Tur 2: hep batı yanda (Tolga güneybatıdan bakar: Urban potanın yanında görünür); pota L yolunda gelir
			var side := -1.0
			await Stage.approach(urban, Vector3(mp.x + side * 0.62, urban.global_position.y, mp.z - 0.2), 0.0, 1.8)
			Stage.face(urban, Vector3(mp.x, urban.global_position.y, mp.z))
			# Pota kalıbın tam üstüne gelir (eskiden ocak önünde kalıyordu: akış kalıba değmeden havada asılıydı)
			var home := FOUNDRY + Vector3(0, 1.5, -0.4)
			var above := Vector3(mold.position.x, home.y, mold.position.z)
			# Ocak direklerinden öne çıkar, kalıbın hizasına kayar, kalıbın üstüne gelir; sonra eğilir
			var tilt := create_tween()
			tilt.tween_property(_crucible, "position", Vector3(home.x, home.y, home.z + 0.7), _d(0.15))
			tilt.tween_property(_crucible, "position", Vector3(above.x, home.y, home.z + 0.7), _d(0.15))
			tilt.tween_property(_crucible, "position", above, _d(0.15))
			tilt.tween_property(_crucible, "rotation:z", -0.9, _d(0.25))
			await tilt.finished
			Stage.grip_hold(urban, _crucible, [Vector3(side * 0.3, 0.06, -0.16), Vector3(side * 0.3, 0.06, 0.16)], -1.0, 0.12, {"r": 0.03})
			_stream.visible = true
			var top := _crucible.global_position + Vector3(0, 0.1, 0)
			var bottom := mold.global_position
			_stream.global_position = (top + bottom) * 0.5
			_stream.scale = Vector3(1, top.y - bottom.y, 1)
		Audio.sfx("bronze_pour", -8.0)
		var t := 0.0
		var v := 0.0
		var auto_at := 0.3 if auto_bad else 0.7
		var pota_y := _crucible.global_position.y
		while true:
			if get_tree().paused:          # duraklatma menüsünde dolum durur (sayaç akıyordu)
				await get_tree().process_frame
				continue
			t += get_process_delta_time()
			v = pingpong(t * POUR_SPEED * (1.0 + i * 0.25), 1.0)
			meter.value = v
			# Bronz kalıbın ağzında görünür: kapalı silindirin içinde kalıyordu; dolum arttıkça ağız dolar
			mold.position.y = FOUNDRY.y + 0.905
			# Kalıp, çubuğun yeşil bölgesinin ortasında (0,7) dolu görünür: "kalıp dolunca dur" sözü çubukla aynı anı
			# göstersin (kalıp ancak kırmızının sonunda doluyordu, söze uyan döküyordu)
			var sc := 0.15 + 0.85 * minf(1.0, v / 0.7)
			mold.scale = Vector3(sc, 1.0, sc)
			if POTA:                     # kuyunun dibinden yükselir
				mold.position.y = FOUNDRY.y + lerpf(0.565, 0.868, sc)
				mold.scale = Vector3(1.01, 1.0, 1.01)
				# İbre geri dönerken pota doğrulur, akış kesilir (dökerken kalıptaki tunç geri iniyordu)
				var iniyor := fmod(t * POUR_SPEED * (1.0 + i * 0.25), 2.0) > 1.0
				var eg := move_toward(_pota_f, POTA_EGIM * (0.35 if iniyor else 1.0), get_process_delta_time() * 1.8)
				if not is_equal_approx(eg, _pota_f):
					_pota_egim(eg)
					_pota_koy(pota_y)
				if not iniyor and eg > POTA_EGIM * 0.8:
					_akis(mold.global_position)
				else:
					_stream.visible = false
			# Otomatik testte kare adımı pencereden büyükse hedef yakalanmaz: tolerans adıma göre
			if GameState.autotest and absf(v - auto_at) < maxf(0.05, get_process_delta_time() * POUR_SPEED * (1.0 + i * 0.25) * 1.5):
				break
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("kick"):
				break
			await get_tree().process_frame
		meter.flash = 1.0
		_stream.visible = false
		player.drop_prop()                       # kepçe iner
		if not POTA:
			Stage.grip_release(urban)               # döküm bitti: potayı bırakır, pota askısına döner
			var back := create_tween().set_parallel(true)
			back.tween_property(_crucible, "rotation:z", 0.0, _d(0.3))
			back.tween_property(_crucible, "position", FOUNDRY + Vector3(0, 1.5, -0.4), _d(0.3))
		var z := KickMeter.zone(v)
		await _wait(0.2)
		meter.visible = false
		if POTA and not GameState.autotest:
			# Sözünü potayı geri götürürken söyler, öteki kalıp hemen gelir (iki kalıp arası on saniye bekleniyordu)
			var soz: Array = []
			match z:
				"sweet":
					_quality += 1
					soz = [["SPK_URBAN", "D10B_U_CAST_OK" if _quality == 1 else "D10B_U_CAST_OK2"]]
				"weak":
					soz = [["SPK_URBAN", "D10B_U_CAST_COLD"]]
				_:
					Vfx.dust(self, mold.global_position + Vector3(0, 0.9, 0), 0.4)
					Vfx.sparks(self, mold.global_position + Vector3(0, 0.5, 0), 0.5)
					soz = [["SPK_URBAN", "D10B_U_CAST_SPILL"], ["SPK_TOLGA", "D10B_T_CAST_SPILL"]]
			hud.say_chain(soz)
			await _pota_birak()
			if i == 2:
				await Stage.approach(urban, FOUNDRY + Vector3(-1.8, 0, -0.2), 0.0, 2.0)
				Stage.face(urban, player.global_position)
				while hud.chain_busy():
					await get_tree().process_frame
			continue
		if POTA:
			await _pota_birak()
		# Urban kalıbın başından ocağın yanındaki yerine döner (potanın ardında kalıp yüzü örtülmesin), Tolga'ya döner
		await Stage.approach(urban, FOUNDRY + Vector3(-1.8, 0, -0.2), 0.0, 2.0)
		Stage.face(urban, player.global_position)
		match z:
			"sweet":
				_quality += 1
				await _say("SPK_URBAN", "D10B_U_CAST_OK" if _quality == 1 else "D10B_U_CAST_OK2")
			"weak":
				await _say("SPK_URBAN", "D10B_U_CAST_COLD")
			_:
				Vfx.dust(self, mold.global_position + Vector3(0, 0.9, 0), 0.4)
				await _say("SPK_URBAN", "D10B_U_CAST_SPILL")
				await _t("D10B_T_CAST_SPILL")
	meter.queue_free()
	hud.set_objective("")
	GameState.flags["ch10b_quality"] = _quality
	await _say("SPK_URBAN", "D10B_U_CAST_GOOD" if _quality >= 2 else "D10B_U_CAST_BAD")


func _naming() -> void:
	# "'Küp' olmaz" yalnız Urban'a küp gösterildiyse; 'Koli' ve 'Küp' adları yalnız o eşyalar çantadaysa
	await _say("SPK_URBAN", "D10B_U_NAME" if GameState.showed("urban", "cube") else "D10B_U_NAME_PLAIN")
	var ids := [0, 2]
	if "tape" in GameState.bag:
		ids.insert(1, 1)
	if "cube" in GameState.bag:
		ids.append(3)
	var keys := []
	for i in ids:
		keys.append("UI_CH10B_NAME_%d" % (i + 1))
	var pick := maxi(ids.find(1), 0)
	_name = ids[clampi(await hud.choose(keys, 0.0, pick), 0, ids.size() - 1)]
	GameState.flags["cannon_name"] = _name
	await _say("SPK_URBAN", "D10B_U_NAME_%d" % (_name + 1))


# ---------------------------------------------------------------- Sultan sahada

func _fatih_arrives() -> void:
	if GameState.autotest:
		await hud.fade_to(1.0, 0.6)
		urban.position = URBAN_AT
		player.global_position = TOLGA_AT + Vector3(0, 0.1, 0)
		player.face(CANNON + Vector3(0, 1.3, 0))
	# Elçi ile Saruca, Sultan'ın geleceği yerin kenarında bekler (Tolga ile Fatih'in arasında kalmasınlar; eskiden
	# göz önünde kayarak geri çekiliyorlardı ve yolları Tolga'nın içinden geçiyordu)
	for k in 2:
		var side: Person = [day.envoy, day.saruca][k]
		if side == null:
			continue
		var yer := Vector3(7.6 - k * 1.3, 0, -12.4 - k * 0.3)
		if GameState.autotest:
			side.position = yer
			side.rotation.y = atan2(FATIH_AT.x - 7.0, FATIH_AT.z + 12.5)
		else:
			Stage.approach(side, yer, 0.0, 1.6)
	if GameState.autotest:
		await hud.fade_to(0.0, 0.8)
	Audio.sfx("drum_boom", -4.0)      # uzaktan davul: Sultan'ın geldiğini duyuran ses
	if GameState.autotest:
		await _t("D10B_T_ARRIVE")
	else:
		# Davul duyulur; oyuncu topun yanına kendisi yürür (kararıp oraya konuyordu)
		Stage.approach(urban, URBAN_AT, 0.0, 1.8)
		hud.say_chain([["SPK_TOLGA", "D10B_T_ARRIVE"]])
		hud.set_objective(tr("UI_OBJ10B_TOP"), TOLGA_AT, 0.3)
		player.frozen = false
	fatih.visible = true
	fatih.position = FATIH_AT + Vector3(8.0, 0, 4.4)
	hasan.visible = true
	huseyin.visible = true
	hasan.position = FATIH_AT + Vector3(9.6, 0, 5.4)
	huseyin.position = FATIH_AT + Vector3(8.6, 0, 6.2)
	if GameState.autotest:
		player.face(FATIH_AT + Vector3(3.0, 1.5, 2.0))
	# Sultan ağır adımla gelir (koşar gibi 3,3 m/sn kayıyordu)
	Stage.approach(hasan, FATIH_AT + Vector3(1.2, 0, 1.4), 0.0, 1.6)
	Stage.approach(huseyin, FATIH_AT + Vector3(-0.6, 0, 1.8), 0.0, 1.6)
	await Stage.approach(fatih, FATIH_AT, 0.0, 1.55)
	if not GameState.autotest:
		while is_inside_tree() and (hud.chain_busy() or _uzak(TOLGA_AT) > 1.8):
			await get_tree().process_frame
		player.frozen = true
		hud.set_objective("")
	await Stage.settle(hasan)
	await Stage.settle(huseyin)
	for g in [hasan, huseyin]:
		g.face_toward(CANNON)
	fatih.look_target = player
	player.face(fatih.global_position + Vector3(0, 1.6, 0))
	# Urban Sultan'ın önüne yürür, eğilir; sonra konuşur (9 m öteden sesleniyordu)
	await Stage.approach(urban, FATIH_AT, 1.8, 1.4)
	urban.emote("bow")
	await _say("SPK_URBAN", "D10B_U_BOW")
	await _say("SPK_FATIH", "D10B_F_01")
	await _say("SPK_URBAN", "D10B_U_TAPED" if _taped else "D10B_U_UNTAPED")
	await _say("SPK_FATIH", "D10B_F_02")


## Bant, barut, açı: riski belirleyen üç karar.
func _prepare() -> void:
	player.face(CANNON + Vector3(0, 1.4, 0))
	var v := GameState.autotest_variant
	# Çatlak
	if not _taped and GameState.has_item("tape"):
		await _t("D10B_T_TAPE_Q")
		var c := await hud.choose(["UI_CH10B_TAPE_YES", "UI_CH10B_TAPE_NO"], 0.0, 0 if v == "tape" else 1)
		if c == 0:
			_taped = true
			GameState.flags["cannon_taped"] = true
			# Tolga çatlağın yanına yürür ve bandı sarar: el uzanır, bant sesi (5 m öteden sarıyordu)
			if not await _oyuncu_yapar("catlak", Vector3(0.9, 1.4, -0.6), Vector3(1.4, 1.5, 1.4), "UI_OBJ10B_BANT", "UI_PROMPT10B_BANT"):
				await _go(Vector3(2.7, 0, -0.6), Vector3(0.88, 1.62, -0.6))
			player.show_prop("tape", 1.0)
			player.hand_gesture("reach")
			Audio.sfx("paper_tear", -6.0, 0.8)
			await _wait(0.9)
			GameState.spend("tape", "cannon_10b")
			var crack := day.cannon.get_node_or_null("Crack")
			if crack:
				_bant_sar(crack as Node3D)
			# Yerine döner; Fatih'i oradan görür (çatlağın dibinde gülle yığını Fatih'in yüzünü kapatıyordu)
			await Stage.walk_player(player, TOLGA_AT, 0.0, FATIH_AT + Vector3(0, 1.6, 0))
			await _say("SPK_FATIH", "D10B_F_TAPE")
	# Barut. Urban Sultan'ın önünden Tolga'nın yanına gelir: barut, açı ve fitil soruları çırağına (7.6 m öteden
	# soruluyordu; sahneleme raporu SAYDIST). Tolga ile Fatih'in arasına girmez.
	await Stage.approach(urban, TOLGA_AT + Vector3(1.2, 0, -1.6), 0.0, 1.6)
	urban.face_toward(player.global_position)
	await _say("SPK_URBAN", "D10B_U_POWDER")
	if not _taped:
		await hud.say_gone("tape")         # bant bittiyse çatlak bantsız kalır: Tolga sonuncusunu nereye sardığını söyler
	var keys := ["UI_CH10B_POWDER_1", "UI_CH10B_POWDER_2"]
	if GameState.has_item("powerbank"):
		keys.append("UI_CH10B_POWDER_3")
	var pp := 0
	if v == "boom":
		pp = 2
	elif v == "untaped":
		pp = 1
	_powder = clampi(await hud.choose(keys, 0.0, pp), 0, keys.size() - 1)
	var powder_key := "D10B_U_POWDER_%d" % (_powder + 1)
	# Powerbank'ı Urban'a hiç göstermediyse "dün hissettim" demez (D10B_U_POWDER_3_NEW)
	if _powder == 2 and not GameState.showed("urban", "powerbank"):
		powder_key = "D10B_U_POWDER_3_NEW"
	await _say("SPK_URBAN", powder_key)
	# Barut torbası Tolga'nın eline geçer; namlunun ağzına kendisi götürür, E ile boşaltır (kendiliğinden yürütülüyordu)
	if _powder != 2:
		player.show_prop("powder", 60.0 if not GameState.autotest else 1.6)
	if not await _oyuncu_yapar("namlu", Vector3(0.0, 1.3, 3.7), Vector3(1.9, 1.7, 1.5), "UI_OBJ10B_BARUT", "UI_PROMPT10B_BARUT"):
		await _go(Vector3(0.9, 0, 4.3), Vector3(0, 1.3, 3.2))
	player.hand_gesture("reach")
	Audio.sfx("land_thud", -14.0, 0.7)
	Vfx.dust(self, _muzzle(), 0.25)
	if _powder == 2:
		player.show_prop("powerbank", 2.0)     # "kutuyu barutun yanına koy": powerbank elde görünür, sonra namluya
		await _t("D10B_T_POWDER_3")
		GameState.spend("powerbank", "powder_10b", GameState.charge("powerbank"))      # kutu da patlar: çantada kalmaz
	await Handover.wait(self, 0.6)
	if _powder != 2:
		player.drop_prop()
	if GameState.autotest:
		await Stage.walk_player(player, TOLGA_AT, 0.0, CANNON + Vector3(0, 1.4, 0))
	else:
		await Stage.approach(urban, player.global_position, 1.9, 1.8)
		player.face(urban.global_position + Vector3(0, 1.5, 0))
	# Açı ("cin kutusu" telefondur: telefon seçeneği yoksa Urban hesabı kimin yapacağını sorar)
	var ckeys: Array = []
	var cids: Array = []
	if GameState.has_item("phone") and int(GameState.flags.get("ch9_trial_urban", 0)) != 2:
		ckeys.append("UI_CH10B_CALC_PHONE")
		cids.append("phone")
	# "Cin kutun" yalnız Urban telefonu gördüyse (6a/9); görmediyse kimin hesap yapacağını sorar
	await _say("SPK_URBAN", "D10B_U_CALC" if cids.has("phone") and GameState.showed("urban", "phone") else "D10B_U_CALC_NOPHONE")
	ckeys.append("UI_CH10B_CALC_EYE")
	cids.append("eye")
	if GameState.has_item("cube"):
		ckeys.append("UI_CH10B_CALC_CUBE")
		cids.append("cube")
	var cp := cids.find("eye") if v == "eye" else (maxi(0, cids.find("cube")) if v == "cube" else 0)
	var cc := await hud.choose(ckeys, 10.0, cp)
	_calc = "eye" if cc < 0 else String(cids[cc])
	if _calc in ["phone", "cube"]:
		player.show_prop(_calc, 3.0)             # telefonla ya da küple hesap: eşya elde (hiç görünmüyordu)
		GameState.spend(_calc, "angle_10b")       # şarjsız eşya: yalnız deftere yazılır
	await _t("D10B_T_CALC_" + _calc.to_upper())
	await _say("SPK_URBAN", {"eye": "D10B_U_CALC_EYE", "cube": "D10B_U_CALC_OK_CUBE"}.get(_calc, "D10B_U_CALC_OK"))
	_risk = (0 if _taped else 1) + (1 if _quality < 2 else 0) + [0, 1, 2][_powder]
	GameState.flags["ch10b_risk"] = _risk


## Tolga topun yanındaki bir noktaya (topun yerel koordinatında) yürür ve look'a bakar.
func _go(stand_local: Vector3, look_local: Vector3) -> void:
	var t: Transform3D = day.cannon.global_transform
	await Stage.walk_player(player, t * stand_local, 0.0, t * look_local)


func _fire() -> void:
	await _say("SPK_URBAN", "D10B_U_FUSE")
	var keys: Array = []
	var ids: Array = []
	if GameState.has_item("lighter"):
		keys.append("UI_CH10B_FUSE_LIGHTER")
		ids.append("lighter")
	keys.append("UI_CH10B_FUSE_TORCH")
	ids.append("torch")
	keys.append("UI_CH10B_FUSE_URBAN")
	ids.append("urban")
	var c := await hud.choose(keys, 6.0, ids.find("urban") if GameState.autotest_variant == "ulighter" else 0)
	var how: String = "urban" if c < 0 else String(ids[c])
	if how != "urban" and not GameState.autotest:
		# Oyuncu fitile kendisi yürür. Oyalanırsa Urban sabırsızlanır, fitili kendisi yakar
		if not await _oyuncu_yapar("fitil", Vector3(0.1, 1.8, -3.0), Vector3(1.8, 1.8, 1.8), "UI_OBJ10B_FITIL", "UI_PROMPT10B_FITIL", 25.0):
			how = "urban"
	elif how != "urban":
		await _go(Vector3(1.75, 0, -2.9), Vector3(0.1, 2.1, -3.0))      # fitilin yanına (5 m öteden yakıyordu)
	if how == "lighter":
		Stage.approach(urban, player.global_position, 2.0, 1.8)     # Urban yanına gelir (kamp eşyalarının ardında kalıyordu)
		player.show_prop("lighter", 1.4)       # çakmak çakılır, fitile uzatılır
		player.cakmak_yak(1.6)
		player.hand_gesture("reach")
		await _wait(0.8)
		GameState.spend("lighter", "fuse_10b")
		await Stage.settle(urban)
		await _say("SPK_URBAN", "D10B_U_FUSE_LIGHTER")
	elif how == "torch":
		# Meşale: Urban uzattırır (seçenek vardı ama hiçbir tepki yoktu)
		Stage.approach(urban, player.global_position, 2.0, 1.8)     # Urban yanına gelir
		player.show_prop("torch", 2.2)        # meşale elde, fitile uzanır (elde hiçbir şey yoktu)
		player.hand_gesture("reach")
		await Stage.settle(urban)
		await _say("SPK_URBAN", "D10B_U_FUSE_TORCH")
	elif how == "urban":
		# Çakmak 6a'dan beri Urban'da: fitili Tolga'nın ateş kutusuyla kendisi yakar (replik _ULIGHTER sürümü)
		if GameState.given_to("lighter") == "urban":
			GameState.note_use("lighter", "urban_fuse_10b")
		# Urban fitilin başına yürür, eğilip yakar (yerinden kıpırdamadan yakıyordu)
		await Stage.approach(urban, day.cannon.global_transform * Vector3(0.1, 0, -3.0), 1.0, 1.8)
		Stage.reach(urban, day.cannon.global_transform * Vector3(0.1, 2.1, -3.0), 0.8)
		await _say("SPK_URBAN", "D10B_U_FUSE_URBAN")
	Audio.sfx("fuse_burn", -8.0)
	# Fitil tutuşur: falyada kıvılcım ve duman (yalnız ses vardı)
	var vent: Vector3 = day.cannon.global_transform * Vector3(0.1, 2.3, -3.0)
	Vfx.sparks(self, vent, 0.6)
	Vfx.dust(self, vent + Vector3(0, 0.2, 0), 0.3)
	if GameState.autotest:
		# Fitil yandı: Tolga topun yanından geri çekilir (ateşlenirken namlunun dibinde durmasın)
		_retreat_and_face_urban(how != "urban")
		# Urban da yanan fitilden çekilir, Tolga'nın yanına gelir (topun dibinde, kamp eşyalarının ardından bağırıyordu)
		Stage.approach(urban, TOLGA_AT + Vector3(1.2, 0, -1.6), 0.0, 1.8)
		await Stage.settle(urban)
		var wait_t := 0.0
		while not _face_urban_done and wait_t < 2.0:      # Tolga geri çekilip dönmeden Urban konuşmaya başlamasın
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
			wait_t += get_process_delta_time()
		await _say("SPK_URBAN", "D10B_U_EARS")
		await _wait(1.0)
	else:
		await _geri_cekil()
	if _risk >= 2:
		await _explosion()
	elif _calc == "eye":
		await _near_shot()
	else:
		await _galata_shot()


## Fitil yanıyor: oyuncu toptan kendisi uzaklaşır. Dibinde kalan ateşte sarsılır, isten yüzü kararır (kendiliğinden çekiliyordu)
func _geri_cekil() -> void:
	urban.look_target = null
	Stage.approach(urban, TOLGA_AT + Vector3(1.2, 0, -1.6), 0.0, 2.2)
	hud.set_objective(tr("UI_OBJ10B_CEKIL"), TOLGA_AT, 0.3)
	player.frozen = false
	var t := 0.0
	var vent: Vector3 = day.cannon.global_transform * Vector3(0.1, 2.3, -3.0)
	while is_inside_tree() and t < 7.0 and (_uzak(CANNON) < 5.2 or urban.get_meta("stage_walk", false)):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var once := t
		t += get_process_delta_time()
		if fmod(t, 0.8) < fmod(once, 0.8):
			Vfx.sparks(self, vent, 0.45)
	urban.look_target = player
	await _say("SPK_URBAN", "D10B_U_EARS")
	await _wait(1.0)
	_yakin_kaldi = _uzak(CANNON) < 4.2
	hud.set_objective("")
	player.frozen = true


func _uzak(p: Vector3) -> float:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()


## Oyuncunun E ile yapacağı iş (yer: topun yerel koordinatı): yapınca true. Testte hemen false: eski yürüyüş kalıbı işler.
## sure > 0: bu kadar beklenir, yapılmazsa false
func _oyuncu_yapar(id: String, yer: Vector3, boy: Vector3, hedef: String, istem: String, sure := 0.0) -> bool:
	if GameState.autotest:
		return false
	var p: Vector3 = day.cannon.global_transform * yer
	var n := Props.interactable(self, id, boy, p)
	_is_id = id
	_is_istem = istem
	hud.set_objective(tr(hedef), p, 0.5)
	player.frozen = false
	var t := 0.0
	while is_inside_tree() and _is_id == id:
		await get_tree().process_frame
		if sure > 0.0 and not get_tree().paused:
			t += get_process_delta_time()
			if t > sure:
				break
	var oldu := _is_id == ""
	_is_id = ""
	n.queue_free()
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	return oldu


func _on_focus(id: String) -> void:
	hud.set_prompt(tr(_is_istem) if _is_id != "" and id == _is_id else "")


func _process(_delta: float) -> void:
	# Ağır çekimde menüden dönünce hız 1'e çıkıyordu
	if _agir and not get_tree().paused and Engine.time_scale > 0.3:
		Engine.time_scale = 0.2


## Patlamanın ortasında bölüm yeniden başlatılır ya da menüye dönülürse kulak çınlaması süzgeci kalmasın
func _exit_tree() -> void:
	_agir = false
	_ear_ring(false)


# ---------------------------------------------------------------- atış sonuçları

func _muzzle() -> Vector3:
	return CANNON + Vector3(0, 1.3, 0) + _cannon_dir() * 3.3


func _shot_fx() -> void:
	Audio.sfx("cannon", 0.0)
	player.shake(1.0 if _yakin_kaldi else 0.6)
	if _yakin_kaldi:
		hud.tolga_soot = true
		Audio.sfx("ear_ring", -10.0)
		Vfx.dust(self, player.global_position + Vector3(0, 1.0, -0.6), 0.5)
	Vfx.explosion(self, _muzzle(), 0.45)
	var recoil := create_tween()
	var home := day.cannon.position
	recoil.tween_property(day.cannon, "position", home - _cannon_dir() * 0.8, _d(0.08))
	recoil.tween_property(day.cannon, "position", home, _d(0.9))


func _fly_ball(to: Vector3, peak: float, dur: float) -> void:
	var from := _muzzle()
	_ball.visible = true
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var p := from.lerp(to, k)
		p.y += sin(k * PI) * peak
		_ball.global_position = p, 0.0, 1.0, _d(dur))
	await tw.finished


## 10B.1: hesap "tuttu": gülle surları aşar ve tarafsız Galata'ya, bir şarap fıçısına düşer.
func _galata_shot() -> void:
	_shot_fx()
	player.face(_muzzle() + _cannon_dir() * 30.0 + Vector3(0, 18, 0))
	await _fly_ball(Vector3(30.0, -6.0, 620.0), 165.0, 4.2)      # surların (dış sur z 400) çok ötesine (170 m kala ovada bitiyordu)
	_ball.visible = false
	await _t("D10B_T_B1_1")
	await Stage.approach(urban, player.global_position, 2.0, 1.6)     # fitilden Tolga'nın yanına döner
	player.face(urban.global_position + Vector3(0, 1.6, 0))
	await _say("SPK_URBAN", "D10B_U_B1_2")
	await _t("D10B_T_B1_3")
	await _wait(0.8)
	var rider := Person.new({"coat": Color("3a5a8a"), "pants": Color("2a2a30"), "hat": "turban", "mustache": true, "skin": Color("d9a07a")})
	rider.set_meta("spk", "SPK_RIDER")
	rider.position = FATIH_AT + Vector3(9.0, 0, 3.4)
	add_child(rider)
	await Stage.approach(rider, FATIH_AT + Vector3(1.9, 0, 0.6), 0.0, 3.2)      # ulak koşarak gelir
	player.face(rider.global_position + Vector3(0, 1.5, 0))
	rider.talking = true
	await hud.say("SPK_RIDER", "D10B_RIDER")
	rider.talking = false
	player.face(fatih.global_position + Vector3(0, 1.6, 0))
	# "Hesap makinesi yüzde birdeydi" telefonla hesaplandıysa; küple hesaplandıysa renkler suçlanır
	var cb := "_CUBE" if _calc == "cube" else ""
	await _sonrasi([["SPK_FATIH", "D10B_F_B1_1"], ["SPK_TOLGA", "D10B_T_B1_4" + cb], ["SPK_FATIH", "D10B_F_B1_2" + cb],
		["SPK_TOLGA", "D10B_T_B1_5" + cb], ["SPK_FATIH", "D10B_F_B1_3" + cb]])
	_fatih_leaves()
	GameState.flags["merak"] = int(GameState.flags.get("merak", 0)) + 1
	GameState.paradox += 15
	GameState.flags["world10"] = "W5"
	_outcome = "10B.1"


## Atıştan sonraki sözler oyuncu serbestken söylenir: gidip çukura, surlara, topa bakabilir (kırk saniye donuktu)
func _sonrasi(sozler: Array) -> void:
	if GameState.autotest:
		for s: Array in sozler:
			var kim := _npc(s[0])
			if kim:
				player.face(kim.global_position + Vector3(0, 1.6 if kim == fatih else 1.0, 0))
			await _say(s[0], s[1])
		return
	player.frozen = false
	await hud.soz_akisi(sozler, {"konusan": fatih, "menzil": 10.0})
	player.frozen = true


## 10B.2: göz kararı: gülle yirmi metre öteye düşer.
func _near_shot() -> void:
	_shot_fx()
	var land := CANNON + _cannon_dir() * 22.0
	land.y = 0.3
	player.face(land + Vector3(0, 2.0, 0))
	await _fly_ball(land, 4.0, 1.0)
	if Mutfak.acik():      # gülle toprağı kaldırır, çukuruna gömülür
		var ck := MeshInstance3D.new()
		ck.mesh = Mutfak.cukur_ag()
		ck.material_override = Mutfak.cukur_mat()
		ck.position = Vector3(land.x, CampDay.height(land.x, land.z) + 0.02, land.z)
		ck.scale = Vector3(0.85, 0.8, 0.95)
		add_child(ck)
	Vfx.dust(self, land, 1.4)
	Audio.sfx("goat", -6.0)
	await _t("D10B_T_B2_1")
	player.face(urban.global_position + Vector3(0, 1.6, 0))
	await _sonrasi([["SPK_URBAN", "D10B_U_B2_2"], ["SPK_FATIH", "D10B_F_B2_1"], ["SPK_URBAN", "D10B_U_B2_3"], ["SPK_FATIH", "D10B_F_B2_2"]])
	_fatih_leaves()
	GameState.paradox += 5
	GameState.flags["world10"] = "W5"
	_outcome = "10B.2"


## 10B.3: Büyük Patlama. Ağır çekim, herkes uçar, kimse yaralanmaz (çizgi film kuralı).
func _explosion() -> void:
	# Urban "...Hmm." derken oyuncu ona bakar (eskiden Fatih'e bakıyordu: Urban kadrajın sağ kenarında kolu kesik görünüyordu)
	player.face(urban.global_position + Vector3(0, 1.0, 0))
	await _say("SPK_URBAN", "D10B_U_B3_1")
	await _t("D10B_T_B3_2")
	var slow := not GameState.autotest
	# Geniş plan: sinematik kamera (fragman karesi)
	_cine = Camera3D.new()
	add_child(_cine)
	_cine.global_position = CANNON + Vector3(-11.0, 3.4, 4.0)
	_cine.look_at(CANNON + Vector3(2.0, 3.6, -0.5), Vector3.UP)
	_cine.fov = 64.0
	_cine.make_current()
	tolga_double.visible = true
	tolga_double.global_position = TOLGA_AT
	tolga_double.look_at_from_position(TOLGA_AT, CANNON, Vector3.UP)
	tolga_double.rotate_y(PI)
	hud.set_cinematic(true)
	var center := CANNON + Vector3(0, 1.3, 0)
	_boom_sfx()
	hud.set_fade(0.95, Color.WHITE)
	hud.fade_to(0.0, 0.1 if slow else 0.5, Color.WHITE)      # ağır çekimde beş kat uzuyordu: havalanış beyazın ardında kalıyordu
	Vfx.explosion(self, center, 1.3)
	day.cannon.visible = false
	if slow:
		_agir = true
		Engine.time_scale = 0.2
		Audio.music("explosion_slowmo", 0.1)
	_ear_ring(true)
	# Herkes uçar: nereden, nereye, ne kadar yükseğe, ne kadar döner
	var kitchen := Vector3(-13.0, 0, -8.8)
	chicken.yard = Rect2()      # havaya uçar: gezinme uçuşla çekişmesin
	var flights: Array = [
		[tolga_double, FATIH_AT + Vector3(-1.4, 0, -0.8), 9.0, 2.0],
		[hasan, kitchen + Vector3(-1.8, 0.45, 0), 12.0, 3.0],
		[huseyin, kitchen + Vector3(0.0, 0.45, 0), 12.5, -3.0],
		[urban, CANNON + Vector3(3.2, 0.4, 1.8), 7.0, 1.5],
		[day.goat, GOAT_TENT + Vector3(0, 2.75, 0), 10.0, 4.0],
		[chicken, CANNON + Vector3(-6.0, 0, 9.0), 14.0, 6.0],
	]
	for i in gunners.size():
		flights.append([gunners[i], CANNON + Vector3(-9.0 + i * 5.0, 0, -9.0 + i * 3.0), 8.0 + i * 2.0, 2.5])
	# İnenler zemine basar (Urban ve ikizler 40-45 cm havada kalıyordu)
	for f in flights:
		if f[0] in [hasan, huseyin, urban]:
			var to: Vector3 = f[1]
			f[1] = Vector3(to.x, CampDay.height(to.x, to.z), to.z)
	# Fatih'in muhafızları uçtuğu için Fatih yalnız kalır; yerinden kıpırdamaz
	var dur := 1.3
	for fl in flights:
		_fly(fl[0], fl[1], fl[2], fl[3], dur)
	Audio.sfx("whoosh_fly", -4.0)
	Audio.sfx("crowd_gasp", -8.0)
	hud.tolga_soot = true
	# Uçuşun ortasında Tolga'nın gözünden
	await get_tree().create_timer(dur * 0.45, false).timeout
	player.gravity_on = false
	player.global_position = TOLGA_AT + Vector3(0, 6.0, 0) + (FATIH_AT - TOLGA_AT) * 0.45
	player.face(FATIH_AT + Vector3(2.0, 1.0, 6.0))
	tolga_double.visible = false
	player.camera.make_current()
	var roll := create_tween()
	roll.tween_property(player.camera, "rotation:z", 1.2, dur * 0.5)
	hud.bark("SPK_TOLGA", "D10B_T_B3_AIR", 8.0)
	await get_tree().create_timer(dur * 0.25, false).timeout
	if _radio_up():
		Audio.sfx("radio_beep", -12.0, 1.2)     # bark sahne notunu çalmaz: telsiz bipi elle
		player.radio_listen(4.0)
		hud.bark("SPK_HIKMET", "D10B_H_B3_AIR", 8.0)
	var land := FATIH_AT + Vector3(-1.4, 0.1, -0.8)
	var tw := create_tween()
	tw.tween_property(player, "global_position", land, dur * 0.3)
	await tw.finished
	player.camera.rotation.z = 0.0
	player.gravity_on = true
	player.shake(0.5)
	Vfx.dust(self, land, 0.8)
	Audio.sfx("land_thud", -2.0)
	Audio.sfx("cartoon_boing", -10.0)
	Vfx.stars(self, land + Vector3(0, 1.9, 0))
	await get_tree().create_timer(dur * 0.3, false).timeout
	_agir = false
	Engine.time_scale = 2.5 if GameState.autotest else 1.0
	hud.set_cinematic(false)
	preload("res://scripts/ui/tutanak.gd").yaz("patlama", 1.5)
	_ear_ring(false)
	Audio.music("camp_day", 1.5)
	# Enkaz: topun yerinde kararmış bir krater, dağılmış tahtalar
	if Mutfak.acik():      # siyah diskti: savrulmuş toprağın dişli çukuru, yanık kalas kırıkları, taş ve kesekler
		var ck := MeshInstance3D.new()
		ck.mesh = Mutfak.cukur_ag()
		ck.material_override = Mutfak.cukur_mat()
		ck.position = CANNON + Vector3(0, 0.02, 0)
		ck.scale = Vector3(3.1, 1.6, 2.8)
		add_child(ck)
		var kr: Array = []
		for i in 11:
			var a := i * 1.13
			var u := 2.7 + fmod(i * 1.7, 2.1)
			kr.append([Vector3(0.6 + fmod(i * 0.37, 0.8), 0.07 + 0.02 * (i % 3), 0.17 + 0.03 * (i % 4)), CANNON + Vector3(cos(a) * u, 0.05 + 0.02 * (i % 3), sin(a) * u), Color("4a3020").darkened(0.12 * (i % 4)), Vector3(0, rad_to_deg(a) + i * 23.0, 6.0 * ((i % 3) - 1))])
		Mutfak.kalaslar(self, kr)
		for i in 5:
			var a := i * 1.31 + 0.4
			Moloz.topak(self, CANNON + Vector3(cos(a) * 3.2, 0.0, sin(a) * 3.0), 0.34 + 0.08 * (i % 3), Color("4c3b2a"), 3 + i)
	else:
		Props.cyl(self, 2.6, 0.04, CANNON + Vector3(0, 0.02, 0), Color("2a2420"), Vector3.ZERO, 14)
		for i in 6:
			var a := i * 1.1
			Props.box(self, Vector3(1.2, 0.12, 0.3), CANNON + Vector3(cos(a) * 4.0, 0.06, sin(a) * 4.0), Color("4a3020"), Vector3(0, rad_to_deg(a), 0))
	for p in [urban, hasan, huseyin] + gunners:
		Vfx.soot(p)
		if p.has_method("emote"):
			p.emote(["surprise", "facepalm", "shrug"][randi() % 3])
	# Fatih'in yüzünde tek bir is lekesi; kavuğu yerinde
	Vfx.soot(fatih, 1.62, false)
	player.face(fatih.global_position + Vector3(0, 1.6, 0))
	await _t("D10B_T_B3_3")
	Vfx.smoke_ring(self, player.global_position + Vector3(0, 1.55, 0) + (fatih.global_position - player.global_position).normalized() * 0.4)
	await _wait(0.8)
	GameState.flags["fatih_name"] = true
	await _sonrasi([["SPK_FATIH", "D10B_F_B3_1"], ["SPK_URBAN", "D10B_U_B3_4"],
		["SPK_FATIH", "D10B_F_B3_2P" if _powder == 2 else ("D10B_F_B3_2" if _taped else "D10B_F_B3_2_PLAIN")],
		["SPK_FATIH", "D10B_F_B3_3"], ["SPK_TOLGA", "D10B_T_B3_4"], ["SPK_FATIH", "D10B_F_B3_4"], ["SPK_TOLGA", "D10B_T_B3_5"], ["SPK_FATIH", "D10B_F_B3_5"]])
	_fatih_leaves(false)      # Hasan ile Hüseyin kazanda kalır: Kadri onlara bağırıyor (kazan boştu)
	await _say("SPK_KADRI", "D10B_KADRI_B3")
	GameState.paradox += 40
	GameState.flags["world10"] = "W5B"
	GameState.flags["big_bang"] = true
	_outcome = "10B.3"


## Bir karakteri yay çizerek, dönerek uçurur (fizik yok; tween).
func _fly(node: Node3D, to: Vector3, peak: float, spin: float, dur: float) -> void:
	var from := node.global_position
	var rot0 := node.rotation
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var p := from.lerp(to, k)
		p.y += sin(k * PI) * peak
		node.global_position = p
		node.rotation = Vector3(rot0.x + sin(k * TAU) * 0.6 * spin * (1.0 - k), rot0.y + k * spin * TAU * (1.0 - k * 0.5), rot0.z + k * spin * 1.4 * (1.0 - k)), 0.0, 1.0, dur)
	tw.tween_callback(func():
		node.rotation = rot0
		Vfx.dust(self, to, 0.5)
		if node == hasan or node == huseyin:
			Audio.sfx("land_pot", -4.0)
		else:
			Audio.sfx("land_thud", -8.0))


func _boom_sfx() -> void:
	if ResourceLoader.exists("res://assets/audio/sfx/explosion_big.ogg"):
		Audio.sfx("explosion_big", 2.0)
	else:
		Audio.sfx("cannon", 2.0, 0.55)
		Audio.sfx("cannon", 0.0, 0.8)


## Patlamadan sonra kulak çınlaması: bütün sesler boğuklaşır.
func _ear_ring(on: bool) -> void:
	var master := AudioServer.get_bus_index("Master")
	if on:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 500.0
		AudioServer.add_bus_effect(master, lp)
		Audio.sfx("ear_ring", -6.0)
	else:
		for i in range(AudioServer.get_bus_effect_count(master) - 1, -1, -1):
			if AudioServer.get_bus_effect(master, i) is AudioEffectLowPassFilter:
				AudioServer.remove_bus_effect(master, i)


## Hikmet telsizden: pencere için hazırlanıyor.
func _radio() -> void:
	await _wait(0.6)
	player.frozen = GameState.autotest      # telsiz oyuncu top sahasında serbestken konuşur (39 sn donuk kapanış)
	if not await _radio_ok():
		return
	await hud.say("SPK_HIKMET", "D10B_H_RADIO_1")
	await _t("D10B_T_RADIO_" + _outcome.substr(4, 1))
	await hud.say("SPK_HIKMET", "D10B_H_RADIO_3")
	if _outcome == "10B.3":
		await _t("D10B_T_RADIO_4")


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	Engine.time_scale = 1.0
	GameState.set_outcome(10, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=10b -> 11 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter11.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter11.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW10B_TITLE")
	c.nodes = [
		{"id": "cast", "key": "FLOW10B_CAST", "pos": Vector2(0.14, 0.14)},
		{"id": "name", "key": "FLOW10B_NAME", "pos": Vector2(0.38, 0.14)},
		{"id": "tape", "key": "FLOW10B_TAPE", "pos": Vector2(0.62, 0.14)},
		{"id": "powder", "key": "FLOW10B_POWDER", "pos": Vector2(0.86, 0.14)},
		{"id": "calc", "key": "FLOW10B_CALC", "pos": Vector2(0.5, 0.34)},
		{"id": "10B.1", "key": "FLOW_10B_1", "pos": Vector2(0.2, 0.56), "outcome": true},
		{"id": "10B.2", "key": "FLOW_10B_2", "pos": Vector2(0.5, 0.56), "outcome": true},
		{"id": "10B.3", "key": "FLOW_10B_3", "pos": Vector2(0.8, 0.56), "outcome": true},
	]
	c.edges = [["cast", "name"], ["name", "tape"], ["tape", "powder"], ["powder", "calc"], ["calc", "10B.1"], ["calc", "10B.2"],
		["calc", "10B.3"]]
	for id in ["cast", "name", "powder", "calc", _outcome]:
		c.taken[id] = true
	if _taped:
		c.taken["tape"] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH10B_STATS") % [_quality, _risk, GameState.paradox],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW10B_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim ve yardımcılar

func _on_interact(id: String) -> void:
	if _is_id != "" and id == _is_id:
		_is_id = ""


func _npc(speaker: String) -> Person:
	match speaker:
		"SPK_URBAN": return urban
		"SPK_FATIH": return fatih
	return null


## Hikmet telsizi açık mı? 8.4'te Hikmet zaten 1453'te Tolga'yla (telsizden konuşmaz); bağ sıfırsa sessiz.
func _radio_up() -> bool:
	return GameState.chapter_outcomes.get(8, "") != "8.4" and GameState.telsiz_bag > 0


## Telsiz satırı öncesi kontrol: bağ sıfırsa Bölüm 9'daki "telsiz sessiz" satırı, 8.4'te hiçbir şey.
func _radio_ok() -> bool:
	if _radio_up():
		return true
	if GameState.chapter_outcomes.get(8, "") != "8.4":
		await _t("D9_T_RADIO_DEAD")
	return false


## "(Gider)": Fatih muhafızlarıyla birlikte Tolga'dan uzaklaşıp kadrajdan çıkar.
## Ağır adımla geldiği yoldan döner; telsiz o yürürken başlar, bölüm o yürürken kararır (açıkta yok oluyordu)
func _fatih_leaves(muhafizlar := true) -> void:
	fatih.talking = false
	fatih.look_target = null
	var l: Array = [[fatih, Vector3(13.0, 0, 3.4)]]
	if muhafizlar:
		l.append([hasan, Vector3(12.0, 0, 5.0)])
		l.append([huseyin, Vector3(13.6, 0, 5.6)])
	for k: Array in l:
		var who = k[0]      # Fatih Person, nöbetçiler Soldier
		who.look_target = null
		Stage.approach(who, FATIH_AT + (k[1] as Vector3), 0.0, 1.6)


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	var who := _npc(speaker)
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.talking = false


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var expected: String = {"": "10B.1", "eye": "10B.2", "boom": "10B.3", "untaped": "10B.3", "tape": "10B.1",
		"cube": "10B.1", "next": "10B.1", "ulighter": "10B.1"}[GameState.autotest_variant]
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(10, "") == _outcome
	if GameState.autotest_variant == "tape":
		ok = ok and _taped
	# Urban'daki çakmak: fitil onunla yakıldı, çakmak Urban'da kaldı
	if GameState.autotest_variant == "ulighter" and not (GameState.last_use("lighter") == "urban_fuse_10b" and GameState.given_to("lighter") == "urban"):
		printerr("AUTOTEST: Urban'ın çakmağı fitilde kullanılmadı (%s)" % GameState.last_use("lighter"))
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=10b variant=%s outcome=%s quality=%d risk=%d calc=%s paradox=%d" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, _quality, _risk, _calc, GameState.paradox])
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
	# 1. Döküm
	urban.position = FOUNDRY + Vector3(-1.8, 0, -0.2)
	player.global_position = FOUNDRY + Vector3(-3.2, 0.1, 3.8)
	_molds[0].visible = true
	_molds[0].position.y += 0.5
	if POTA:
		_pota_x = _molds[1].global_position.x - FOUNDRY.x + POTA_DUDAK.rotated(Vector3.BACK, -POTA_EGIM).x
		urban.set_meta("geri_yuru", true)
		_pota_yol(1.0)
		_pota_egim(POTA_EGIM)
		_pota_koy(FOUNDRY.y + POTA_Y + 0.03)
		Stage.grip_hold(urban, _crucible, [Vector3(-0.2, 0, POTA_KOL), Vector3(0.2, 0, POTA_KOL)], 60.0, 0.1, {"eksen": Vector3.RIGHT, "r": 0.018})
	else:
		_crucible.position.x = _molds[1].global_position.x
		_crucible.rotation.z = -0.9
	_stream.visible = true
	var top := _crucible.global_position + Vector3(0, 0.1, 0)
	var bottom := _molds[1].global_position
	_molds[1].visible = true
	_stream.global_position = (top + bottom) * 0.5
	_stream.scale = Vector3(1, top.y - bottom.y, 1)
	if POTA:
		_akis(bottom)
	player.face(_molds[1].global_position + Vector3(0, 0.6, 0))
	hud.bark("SPK_URBAN", "D10B_U_CAST_INTRO", 30.0)
	await _shot("c10b_01_dokum.png")
	_stream.visible = false
	# 2. Sultan sahada
	urban.position = URBAN_AT
	fatih.visible = true
	fatih.position = FATIH_AT
	fatih.look_target = player
	hasan.visible = true
	huseyin.visible = true
	hasan.position = FATIH_AT + Vector3(1.2, 0, 1.4)
	huseyin.position = FATIH_AT + Vector3(-0.6, 0, 1.8)
	player.global_position = TOLGA_AT + Vector3(0, 0.1, 0)
	player.face(fatih.global_position + Vector3(-1.5, 1.4, -1.5))
	hud.bark("SPK_FATIH", "D10B_F_02", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10b_02_sultan.png")
	# 3. Büyük Patlama: ağır çekim geniş plan (fragman karesi)
	hud.bark("", "", 0.01)
	_cine = Camera3D.new()
	add_child(_cine)
	_cine.global_position = CANNON + Vector3(-11.0, 3.4, 4.0)
	_cine.look_at(CANNON + Vector3(2.0, 3.6, -0.5), Vector3.UP)
	_cine.fov = 64.0
	_cine.make_current()
	hud.set_cinematic(true)
	day.cannon.visible = false
	tolga_double.visible = true
	tolga_double.global_position = TOLGA_AT
	Vfx.explosion(self, CANNON + Vector3(0, 1.3, 0), 1.3)
	var poses: Array = [[tolga_double, TOLGA_AT + Vector3(1.5, 5.0, 1.0), Vector3(0.5, 0.8, 1.2)],
		[hasan, CANNON + Vector3(-2.5, 7.0, 2.0), Vector3(1.4, 0.2, 0.6)], [huseyin, CANNON + Vector3(-3.6, 6.4, 2.6), Vector3(-1.0, 1.0, -0.8)],
		[urban, CANNON + Vector3(2.4, 4.2, -1.5), Vector3(0.3, 2.0, 1.6)], [day.goat, CANNON + Vector3(5.0, 6.5, 4.0), Vector3(1.2, 0.4, 2.2)],
		[chicken, CANNON + Vector3(-1.0, 9.0, 5.0), Vector3(0.4, 2.0, 0.3)]]
	chicken.yard = Rect2()
	for i in gunners.size():
		poses.append([gunners[i], CANNON + Vector3(-5.0 + i * 3.0, 4.0 + i * 1.2, -2.0 + i * 2.0), Vector3(i * 0.9, i * 1.3, 1.0)])
	for p in poses:
		(p[0] as Node3D).global_position = p[1]
		(p[0] as Node3D).rotation = p[2]
	fatih.look_target = null
	fatih.face_toward(CANNON)
	await get_tree().create_timer(0.35, false).timeout
	get_tree().paused = true
	await _shot("c10b_03_patlama.png")
	get_tree().paused = false
	get_tree().quit()


## Tolga geri çekilir (beklenmez: eskisi gibi Urban'ın yürüyüşüyle birlikte sürer), sonra bakışı Urban'a döner: "Kulaklarınızı
## kapatın" derken Urban kadrajda olsun (VISAUDIT offview; geri çekilme biterken topa çevirdiği bakış onu kadraj dışı bırakıyordu).
var _face_urban_done := false

func _retreat_and_face_urban(walk: bool) -> void:
	_face_urban_done = false
	if walk:
		await Stage.walk_player(player, TOLGA_AT, 0.0, CANNON + Vector3(0, 1.4, 0))
	await _ease_face_urban(TOLGA_AT + Vector3(1.2, 1.4, -1.6))
	_face_urban_done = true


## Oyuncunun bakışı Urban'a yumuşakça döner (0,6 sn; testte anında): Urban yanına gelip konuşurken kadrajda olsun.
func _ease_face_urban(target: Vector3) -> void:
	if Stage.fast():
		player.face(target)
		return
	var from_y := player.rotation.y
	var from_x := player.camera.rotation.x
	player.face(target)
	var to_y := player.rotation.y
	var to_x := player.camera.rotation.x
	player.rotation.y = from_y
	player.camera.rotation.x = from_x
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "rotation:y", from_y + angle_difference(from_y, to_y), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player.camera, "rotation:x", to_x, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
