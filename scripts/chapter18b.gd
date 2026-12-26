extends Node3D
## Bölüm 18 (Bizans tarafı) — Fıçı Köprü, surdan (Tolga · Mayıs başı 1453, Haliç surları).
##
## Osmanlıların Haliç'in iç ucunda kurduğu fıçı köprünün öbür yüzü. Tolga Haliç surunun üstünde küçük bir Bizans topunun
## ekibindedir. Kaynaklar savunucuların büyük toplarını pek kullanamadığını yazar: geri tepme kendi surlarını sarsıyordu.
## Her atıştan önce barut miktarı seçilir (az: sur güvende, menzil kısa · çok: menzil tam, sur çatlar), sonra GunDrill.
## Köprünün ucundaki top karşılık verir. Tespit: köprü ve üstündeki top.
##   18B.1 Köprüye isabet (en az bir) · 18B.2 Gülleler suya düştü
##   --autotest[=miss]   (varsayılan: 18B.1)

const DON := preload("res://scripts/level/donanma.gd")
const SHOTS := 3
const WALL_Z := 62.0
const WALK_Y := 9.6
const BRIDGE_Z0 := 2.0
const SEC_LEN := 3.0
const SECTIONS := 11
const DECK_Y := 0.7
const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
const MU := preload("res://scripts/level/mutfak.gd")
## Ağızdan dolan top doldurulurken mazgaldan geride durur, dolunca mazgala sürülür (ağzı suyun üstündeyken dolduruluyordu)
const TOP_ON := Vector3(-0.25, WALK_Y, WALL_Z - 1.4)
const TOP_GERI := Vector3(0.1, WALK_Y, WALL_Z + 0.4)
## Her atışın başında namlunun yönü (derece): geri tepme topu yana savurur, nişan yeniden alınır (hiç kıpırdatmadan üç atış da isabetti)
const KAYMA := [7.5, 11.0, -13.0]
const USTA_YER := Vector3(1.05, WALK_Y + 0.02, WALL_Z - 1.15)      # sağdaki dişin ardı: falya elinin altında, oyuncunun yolunda değil

var player: Player
var hud: Hud
var gunner: Person
var gun: Node3D
var bridge_gun: Node3D
var sections: Array[Node3D] = []
var drill: GunDrill
var gun_crew: CannonCrew
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var hits := 0
var cracks := 0
var _acc := 0.0
var _photo := ""
var _t := 0.0
var bridge_men: Array[Soldier] = []
var _konan: MultiMeshInstance3D        # korkulukta ve istifte duran martılar
## Surdaki mızraklıların ortak işareti (reserve_loop): kendi kendine ilerlemez, karşı ateşte hep birlikte çökerler
var _siper := {"phase": "idle", "t": 0.0, "dur": 1.0e9, "at": -100.0}
var _dedi := {}                        # bu bölümde söylenmiş replikler
var _dosemede := false                 # son gülle köprünün döşemesine düştü
var _yatik := {}                       # köprü bölümü → isabetten sonra döşemesine düşen gülle sayısı
var _catlaklar: Array[MeshInstance3D] = []
var _catlak_yer: Node3D                # topçunun eğilip baktığı yer
var _sepet: Node3D
var _usta_t := 0.0
var _dusus := 0.0
var _gulleler: Array[Node3D] = []      # topun yanındaki üç gülle: her atışta biri namluya gider
var _kati: CollisionShape3D            # topun çarpışması (yalnız gerideyken: içinden yürünmesin)
var _suruyor := false                  # top mazgala itiliyor
var _buyuk := false                    # bu atışın barutu
var _uzatti := false                   # usta tokmağı uzattı ("Tut şu tokmağı")
var _barut_acik := false               # usta barutu anlatmaya başladı: seçim açık
var _barut_beden: Node3D               # ustanın namluya taşıdığı torba
var _yaris := -1.0                     # son atış: köprüdekilerin doldurmasına kalan süre
var _yaris_ates := false
var _okcular: Array[Node] = []
var _uc: Node3D                        # köprünün ucu (son isabette yana yatar)


func _ready() -> void:
	GameState.snapshot(18)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", false))
	hud.set_signal(0)
	drill = GunDrill.new()
	hud.add_child(drill)
	drill.fired.connect(func(a: float): _acc = a)
	_build()
	_setup_gun_crew()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4a86c8")
	sm.sky_horizon_color = Color("bcd8ec")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color("c8d8e8")
	e.fog_density = 0.0022
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)      # öğle: güneş güneyde, şehrin üstünde (18. bölümdeki gibi; kuzeyde, Osmanlı kıyısının üstündeydi)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	SkyBody.attach(self, sun)
	# Haliç: su, karşıda Osmanlı kıyısı (tepeler, ordugâh, köprü malzemesi, kadırgalar); bu yanda Haliç surları ve şehir
	# Su çizgisi dört yüz metre cetvelle çekilmiş gibiydi: köprü başının iki yanında koylar ve burunlar
	var koy := func(x: float) -> float: return smoothstep(26.0, 52.0, absf(x)) * (2.6 * sin(x * 0.062 + 0.7) + 1.5 * sin(x * 0.151 + 2.0) - 2.6)
	Horn.kiyi_egri = koy
	Horn.build(self, WALL_Z, Rect2(), Vector2(-20.0, 20.0), 1811, true, false, true, "", "horn_bridge")
	Horn.kiyi_egri = Callable()
	World1453.build(self, "horn_bridge", [Rect2(-Horn.WORLD_E, -Horn.WORLD_E, Horn.WORLD_E * 2.0, Horn.WORLD_E + WALL_Z + 3.0)], false)
	# Köprünün kıyı başı: Haliç'in kumsalı burada bir dil gibi suya uzanır (su çizgisi 5 m gerideydi: köprü suda başlıyor, fıçı
	# istifi ve başındaki adam suyun içinde duruyordu); üstünde kısa iskele ve kalas rampa (18. bölümdeki köprü başı)
	var kum := Node3D.new()
	kum.position.y = 0.33
	add_child(kum)
	_kum_h = DON.kumsal(kum, -34.0, 34.0, -9.5, 2.4, 0.03 - 0.33, Color("6e5e42"), 18, Color("3b3226"), func(x: float) -> float: return -7.0 * smoothstep(10.0, 30.0, absf(x)), 0.16)
	for s: float in [-1.0, 1.0]:      # iki yanda kumsalın devamı (koyları izler), kıyısında köpük
		DON.kumsal(kum, minf(s * 33.0, s * 170.0), maxf(s * 33.0, s * 170.0), -15.5, -4.6, 0.03 - 0.33, Color("6e5e42"), 18, Color("3b3226"), koy, 0.16)
	DON.iskele(self, Vector3(0, DECK_Y, 0.5), 5.0, 3.0, [1.3], 18, Color("8a6440"))
	Props.set_pattern(Props.ramp(self, Vector3(0, kum_y(0.0, -3.4), -3.4), Vector3(0, DECK_Y, -1.0), 4.6, Color.WHITE), Color("8a6440"), "wood")
	# Çalışan ve bekleyen askerler, fıçı yığını
	var dd := Dressing.new(1812)
	for row in 3:
		for k in 5 - row:
			DON.fici_yatik(self, Vector3(-7.5 + k * 0.82 + row * 0.41, kum_y(-6.0, -5.0) + 0.4 + row * 0.7, -5.0), 0.41, 1.2)
	var ky: Array = []
	for i in 7:
		for m in 2:
			ky.append([Vector3(3.6 - 0.15 * ((i + m) % 3), 0.08, 0.26), Vector3(5.86 + m * 0.28, kum_y(6.0, -5.5) + 0.05 + i * 0.11, -5.5 + 0.06 * sin(i * 2.0 + m)), Color("9a7248").darkened(0.07 * ((i + m) % 4)), Vector3(0, 90.0 + 1.5 * sin(i * 1.7), 0)])
	preload("res://scripts/level/mutfak.gd").kalaslar(self, ky)
	dd.build(self)
	var men: Array = []
	if not Scenery.HALK0:      # ASCI 44: 2,6 m arayla dizili sekiz kişi yerine üç küme (konuşan, oturan, köprüyü gösteren)
		var halk: Array = []
		for i in 3:
			halk.append_array(Scenery._halk_kumesi(Vector3(-9.5 + i * 8.6, 0.3, -7.6 - (i % 2) * 1.6), [3, 2, 3][i], func(x: float, z: float) -> float: return kum_y(x, z), 1816 + i, 0.0))
		Crowd.idle_vary(Crowd.place(self, halk, true, false), {"max_mm": 3, "turn": 0.25})
		Crowd.yumusak(self, halk)
	for i in (8 if Scenery.HALK0 else 0):
		men.append([Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(-10.0 + i * 2.6, 0.3, -6.0 - (i % 3) * 1.5)), Horn.COATS[i % 6]])
	Horn.figures(self, men)
	# Köprü: tamamlanmış yedi bölüm, ucunda top
	for i in SECTIONS:
		var s := Node3D.new()
		s.position = Vector3(0, 0, BRIDGE_Z0 + SEC_LEN * (i + 0.5))
		add_child(s)
		for sx: float in [-1.3, 1.3]:
			DON.fici_yatik(s, Vector3(sx, 0.15, 0), 0.57, 2.2)
		DON.kopru_doseme(s, DECK_Y + 0.005, SEC_LEN, i)
		for zz: float in [-0.6, 0.6]:
			var bg := Node3D.new()
			bg.position = Vector3(0, -0.085, zz)      # döşemenin altında: halat kalasların üstünden çıkmasın
			s.add_child(bg)
			DON.kopru_bagi(bg)
		for sx: float in [-2.15, 2.15]:
			DON.korkuluk(s, Vector3(sx, DECK_Y, 0), SEC_LEN, 0.9, i * 2 + int(sx > 0.0))
		sections.append(s)
	# Martılar: korkuluk dikmelerine ve fıçı istifine konmuş, su üstünde dönen
	load("res://scripts/level/gulls.gd").make(self, Vector3(-16.0, 0, 34.0), 8, 20.0, 15.0, 181)
	_konan = load("res://scripts/level/gulls.gd").konan(self, [[Vector3(-2.15, DECK_Y + 0.955, BRIDGE_Z0 + SEC_LEN * 5 + 0.06), -1.2], [Vector3(2.15, DECK_Y + 0.955, BRIDGE_Z0 + SEC_LEN * 3 + 0.06), 0.9],
		[Vector3(-5.86, kum_y(-6.0, -5.0) + 2.2, -5.0), 0.3]], 181)
	bridge_gun = Node3D.new()
	bridge_gun.position = Vector3(0, DECK_Y, BRIDGE_Z0 + SEC_LEN * (SECTIONS - 1))
	add_child(bridge_gun)
	EsyaModel.bombard(bridge_gun, Vector3(0, 0, 0.15), 0.0, 1.08)
	for i in 3:
		var s := Soldier.new([Color("8a6a4a"), Color("6a4a3a"), Color("b3262d")][i], "stand", "turban")
		s.position = bridge_gun.position + Vector3([-1.5, 0.1, 1.5][i], 0, [-0.5, -1.9, -0.3][i])      # topun yanında ve ardında: surdan ok geliyor
		add_child(s)
		bridge_men.append(s)
	# Haliç surunun bu kesimi: gövde, yürüyüş yolu, mazgallar, yan kuleler
	# TAŞIMA 11: çarpışma kutuları aynı; yeni kipte görünüş deniz suru kalemiyle (_yeni_sur), `--eskisur` eskisi
	var eski := SurSet.eski_istendi("18b")
	print("DENIZSET bolum=18b set=%s" % ("eski" if eski else "yeni"))
	var govde := Props.solid(self, Vector3(40, WALK_Y, 3.0), Vector3(0, WALK_Y * 0.5, WALL_Z + 1.5), Color.WHITE)
	Props.set_pattern(govde, Color("cdbd9e"), "ashlar")
	# Yol döşemesi sur gövdesinin üstünden 2 cm yukarıda: aynı yüzeyde iki doku üst üste titreşmesin
	var yol := Props.solid(self, Vector3(40, 0.3, 4.0), Vector3(0, WALK_Y - 0.13, WALL_Z - 0.5), Color.WHITE)
	Props.set_pattern(yol, Color("b8a888"), "cobble")
	if eski:
		for i in 16:
			Props.set_pattern(Props.box(self, Vector3(1.2, 1.1, 0.5), Vector3(-19.0 + i * 2.5, WALK_Y + 0.55, WALL_Z - 2.3), Color.WHITE), Color("a89878"), "ashlar")
	var rail := Props.solid(self, Vector3(40, 1.1, 0.3), Vector3(0, WALK_Y + 0.55, WALL_Z - 2.4), Color.WHITE)
	rail.get_child(0).visible = false
	rail.set_meta("no_climb", true)
	var kule_kutu: Array = []
	for sx: float in [-1.0, 1.0]:
		var kb := Props.solid(self, Vector3(6.2, WALK_Y + 5.0, 6.2), Vector3(sx * 17.0, (WALK_Y + 5.0) * 0.5, WALL_Z), Color.WHITE)
		Props.set_pattern(kb, Color("c8b898"), "ashlar")
		kule_kutu.append(kb)
	if not eski:
		_yeni_sur(govde, yol, kule_kutu)
	# İç kenar açık: yürüyüş yolundan şehir tarafına atlanır (ötesi dünyanın şehri, yürünür)
	# Küçük Bizans topu (mazgal aralığında)
	gun = Node3D.new()
	gun.position = TOP_ON
	add_child(gun)
	Props.box(gun, Vector3(0.9, 0.35, 1.8), Vector3(0, 0.3, 0.2), Color("5a3e26"))
	for sx: float in [-0.5, 0.5]:
		Props.cyl(gun, 0.3, 0.1, Vector3(sx, 0.3, 0.6), Color("3a2a1c"), Vector3(0, 0, 90), 10)
	# Namlu muylu ekseninde (elle nişan): Pivot, ağzında Muzzle (-Z dışarı, köprüye doğru)
	var pv := Node3D.new()
	pv.name = "Pivot"
	pv.position = Vector3(0, 0.7, 0.2 - MUYLU_Z)      # tam muylunun ekseninde: namlu kalkıp inerken mil yuvasında kalır
	gun.add_child(pv)
	Props.cyl(pv, 0.2, 1.8, Vector3(0, 0, MUYLU_Z - 0.4), Color("7a5020"), Vector3(90, 0, 0), 10)
	Props.cyl(pv, 0.25, 0.18, Vector3(0, 0, MUYLU_Z - 1.25), Color("6a4418"), Vector3(90, 0, 0), 10)
	var mz := Node3D.new()
	mz.name = "Muzzle"
	mz.position = Vector3(0, 0, MUYLU_Z - 1.36)
	pv.add_child(mz)
	EsyaModel.top_kucuk(gun, pv)      # G28: yeni modeller açıkken namlu modelle (nişan, ateş noktası aynı)
	if EsyaModel.acik():
		_yatak_kur(pv)
	for k in 3:
		var gl := Node3D.new()
		gl.position = Vector3([1.8, 1.965, 1.88][k], WALK_Y + GULLE_R + 0.01, WALL_Z + [0.42, 0.42, 0.565][k])
		add_child(gl)
		EsyaModel.gulle(Props.ball(gl, GULLE_R, Vector3.ZERO, Color("8a8480"), Vector3.ONE, 8))
		_gulleler.append(gl)
	# Barut fıçısı torbaların yanında ("Barut fıçısına git" deniyordu, ortada yalnız torba vardı)
	if MU.esya(self, "esya_barut_fici", Vector3(-5.05, WALK_Y + 0.02, WALL_Z + 0.75), Vector3(0.62, 0.78, 0.62), 40.0) == null:
		DON.fici_yatik(self, Vector3(-5.05, WALK_Y + 0.41, WALL_Z + 0.75), 0.31, 0.78, Color("7a5634"), Vector3.ZERO)
	var kt := AnimatableBody3D.new()
	kt.sync_to_physics = false
	kt.set_meta("ball_through", true)
	kt.set_meta("no_climb", true)
	_kati = CollisionShape3D.new()
	var kb2 := BoxShape3D.new()
	kb2.size = Vector3(0.8, 0.9, 2.1)
	_kati.shape = kb2
	_kati.position = Vector3(0, 0.45, 0.05)
	_kati.disabled = true
	kt.add_child(_kati)
	gun.add_child(kt)
	gunner = Person.new({"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": true, "mustache": true, "skin": Color("e0b08a")})
	gunner.set_meta("spk", "SPK_DEFENDER")
	gunner.position = Vector3(-2.6, WALK_Y, WALL_Z - 0.4)
	gunner.rotation.y = PI * 0.8
	add_child(gunner)
	gunner.look_target = player
	_catlak_yer = Node3D.new()
	_catlak_yer.position = Vector3(0.62, WALK_Y, WALL_Z - 1.9)
	add_child(_catlak_yer)
	# Korkuluğun dibinde boş sepet: ilk karşı ateşte sarsıntıdan devrilir
	_sepet = Node3D.new()
	_sepet.position = Vector3(2.15, WALK_Y + 0.02, WALL_Z - 1.6)
	add_child(_sepet)
	var sp := MeshInstance3D.new()
	sp.mesh = DON.sepet_ag()
	sp.material_override = DON.Gemi._iki_yuz()
	sp.scale = Vector3.ONE * 1.25
	_sepet.add_child(sp)
	# Surda savunanlar: topun iki yanında okçular ve mızraklılar (köprüye bakar), kule tepelerinde gözcüler;
	# iki yanda Haliç surunun devamı boyunca sık nöbetçi sırası (uzak)
	var k := 0
	for x: float in [-11.5, -8.6, -5.8, 5.6, 8.4, 11.3]:
		_nobetci(Vector3(x, WALK_Y, WALL_Z - 1.2 + (k % 2) * 0.3), PI + (0.12 if x < 0.0 else -0.12), 180 + k,
			["bow", "spear_shield", "bow"][k % 3])
		k += 1
	for sx: float in [-1.0, 1.0]:
		for j in 2:
			_nobetci(Vector3(sx * 17.0 - 1.2 + j * 2.4, WALK_Y + 5.0, WALL_Z - 0.8), PI, 190 + k, ["bow", "spear"][j])
			k += 1
	var far: Array = []
	var cols: Array = []
	for sx: float in [-1.0, 1.0]:
		var x := 22.0
		while x < 160.0:
			far.append(Transform3D(Basis(Vector3.UP, PI + randf_range(-0.3, 0.3)), Vector3(sx * x, 9.6, WALL_Z + 1.0)))
			cols.append(Garrison.COATS[far.size() % Garrison.COATS.size()])
			x += randf_range(3.0, 6.5)
	Garrison.far_men(self, far, cols)


## Haliç surundaki nöbetçi: önü su, merdiven dayayan yok (oklar suya batar, kimse boşluğa mızrak dürtmez)
## Yüzü köprünün ucuna dönük; okçunun oku topun önündeki döşemeye saplanır (iki yanda boş suyu dövüyorlardı)
func _nobetci(at: Vector3, _yaw: float, i: int, arm: String) -> void:
	var uc := Vector3(0, DECK_Y, BRIDGE_Z0 + SEC_LEN * (SECTIONS - 1) + 1.8)
	var yon := Vector2(uc.x - at.x, uc.z - at.z)
	for c in Garrison.man(self, at, atan2(yon.x, yon.y), i, arm, "", "", true).get_children():
		if c.get("wall") == true:
			c.set("group", _siper)
		elif c.get("reach") != null:
			c.set("su", false)
			c.set("reach", Vector2(yon.length() - 1.0, yon.length() + 1.0))
			c.set("yan", 0.9)
			c.set("inis", Vector2(DECK_Y + 0.02, DECK_Y + 0.05))
			_okcular.append(c)


var _kum_h: Callable

## Kıyı başının zemini: kumsalın yüzeyi ile Haliç kıyısının (Horn, 0,35) yükseği
func kum_y(x: float, z: float) -> float:
	var h := lerpf(0.35, -1.2, clampf((z + 6.0) / 6.0, 0.0, 1.0))
	return maxf(h, float(_kum_h.call(x, z)) + 0.33) if z > -9.5 else 0.36


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH18B_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH18B_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	# Sur yolunda, topun on adım ötesinde başlar: Nihat yolda anlatır, köprüye mazgaldan kendisi bakar, barutu fıçının
	# başında seçer (yarım dakika kıpırdamadan dört söz dinliyordu)
	player.global_position = Vector3(12.6, WALK_Y + 0.05, WALL_Z + 0.6)
	player.face(gunner.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	hud.fade_to(0.0, 1.0)
	await get_tree().create_timer(0.35, false).timeout
	await _acilis()
	for shot in SHOTS:
		var big: bool = await _barut_sec(shot)
		_buyuk = big
		phase = "drill"
		gun_crew.objective_head = tr("UI_OBJ18B_VUR") % [shot + 1, SHOTS]      # adım ipucunun üstünde ve nişanda durur
		if shot == SHOTS - 1 and not GameState.autotest:      # son atış yarış: köprüdekiler de dolduruyor
			gun_crew.objective_head = tr("UI_OBJ18B_YARIS") % [shot + 1, SHOTS]
			_yaris = 44.0
			_yaris_ates = false
			_askerler_doldur()
		_dosemede = false
		_atis = shot
		# İlk topu Tolga kendi doldurur; sonra barutu ve tapayı usta koyar, gülle ve tokmak Tolga'nın (aynı beş adım üç kezdi)
		gun_crew.helped = shot > 0 and not GameState.autotest
		gun_crew.help_kadar = "ball"
		_top_koy(0.0, 0.0)      # hız ve menzil topun mazgaldaki yerine göre
		drill.start(0.3 + shot * 0.1, 0.18, 1.0 if big else 0.72)
		_top_koy(1.0, KAYMA[shot])
		gun_crew.yaw = KAYMA[shot]
		if gun_crew.helped:
			gun_crew._help_t = 2.0
			_usta_barut(big)
		elif not GameState.autotest:
			gun_crew._take("powder")      # seçtiği torba elinde
			_usta_yerine()
		while drill.active:
			await get_tree().process_frame
		_yaris = -1.0
		if GameState.autotest and GameState.autotest_variant == "miss":
			_acc = 0.2      # test: ıskalayan atış (bot kusursuz nişan alır)
		hud.set_objective("")
		await _fire(big, shot)
		if shot < SHOTS - 1:
			await _reply(shot)
	await hud.soz_bitsin()
	await _photo_step()
	await _end_chapter()


func _uzak(p: Vector3) -> float:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()


func _acilis() -> void:
	phase = "acilis"
	player.frozen = false
	_usta_alet("rammer", Vector3(0.25, 3.0, 0.6))
	(gun_crew._rammer_prop as Node3D).visible = false      # tokmak ustanın elinde, sehpa boş
	hud.set_objective(tr("UI_OBJ18B_USTA"), gunner, 2.0)
	hud.soz_akisi([["SPK_NIHAT", "D18B_N_01"]])
	var hiz := GameState.autotest
	while not hiz and _uzak(gunner.global_position) > 4.6:
		await get_tree().process_frame
	# "Tut şu tokmağı": usta uzatır, Tolga alıp fıçının yanındaki sehpaya dayar. "Bak: fıçıların üstüne kalas": eliyle gösterir,
	# oyuncu mazgaldan bakar. Barutu anlatmaya başlayınca seçim açılır (sözün bitmesi 25 sn bekleniyordu)
	# Tokmak söz sırasında uzanır: Nihat konuşurken alınıp sehpaya konuyor, "Tut şu tokmağı" on beş saniye sonra geliyordu.
	# O arada oyuncu mazgaldan köprüye bakar (Nihat da onu anlatıyor)
	gunner.look_target = player
	var sozler := func() -> void:
		await hud.soz_bitsin()
		await hud.soz_akisi([["SPK_DEFENDER", "D18B_G_01", _tokmak_uzat], ["SPK_TOLGA", "D18B_T_01", func() -> void: gunner.look_target = bridge_gun],
			["SPK_DEFENDER", "D18B_G_02", func() -> void:
				_barut_acik = true
				gunner.look_target = player]], {"is": true})
	if hiz:
		await sozler.call()
		_tokmak_birak()
		player.frozen = true
		return
	sozler.call()
	var bakti := 0.0
	var is_ad := ""
	var aldi := false
	var biraktim := false
	while true:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		var istenen := "bak" if bakti < 1.2 else ""
		if _uzatti and not biraktim:
			istenen = "sehpa" if aldi else "tokmak"
		elif istenen == "" and _barut_acik:
			break
		if istenen != is_ad:
			is_ad = istenen
			hud.set_prompt("")
			match istenen:
				"bak": hud.set_objective(tr("UI_OBJ18B_BAK"), bridge_gun.global_position + Vector3(0, 1.2, 0))
				"tokmak": hud.set_objective(tr("UI_CREW_TAKE_RAMMER"), gunner, 1.6)
				"sehpa": hud.set_objective(tr("UI_18B_SEHPA"), (gun_crew.supplies["rammer"] as Vector3) + Vector3(0, 1.2, 0))
				_: hud.set_objective("")
		match istenen:
			"bak":
				var yon := (bridge_gun.global_position + Vector3(0, 1.0, 0) - player.camera.global_position).normalized()
				if player.global_position.z < WALL_Z - 0.2 and (-player.camera.global_basis.z).dot(yon) > 0.97:
					bakti += get_process_delta_time()
			"tokmak":
				var yakin := _uzak(gunner.global_position) < 2.6
				hud.set_prompt(("[E] " + tr("UI_CREW_TAKE_RAMMER")) if yakin else "")
				if yakin and Input.is_action_just_pressed("interact"):
					aldi = true
					gunner.drop_tools()
					gun_crew._stow_hands(true)
					gun_crew._take("rammer")
					gunner.look_target = bridge_gun
					gunner.emote("point")
			"sehpa":
				var orada := _uzak(gun_crew.supplies["rammer"]) < 1.7
				hud.set_prompt(("[E] " + tr("UI_18B_SEHPA")) if orada else "")
				if orada and Input.is_action_just_pressed("interact"):
					biraktim = true
					_tokmak_birak()
	hud.set_prompt("")


## Usta tokmağı oyuncuya doğru uzatır (sözünü eli boş söylüyordu)
func _tokmak_uzat() -> void:
	_uzatti = true
	gunner.look_target = player
	for t in gunner._tools:
		if is_instance_valid(t):
			t.set_meta("tool_aim", Vector3(-0.15, 1.2, 1.9))


## Eldeki tokmak sehpaya dayanır
func _tokmak_birak() -> void:
	gunner.drop_tools()
	gun_crew._release_two()
	if is_instance_valid(gun_crew._held):
		gun_crew._held.queue_free()
	gun_crew._held = null
	gun_crew.carrying = ""
	player.free_hold = Vector3.INF
	player.speed_mult = 1.0
	gun_crew._stow_hands(false)
	(gun_crew._rammer_prop as Node3D).visible = true
	Audio.sfx("land_thud", -14.0, 1.3)


## Bölümün kararı her atışta fıçının başında, E ile (menü topun arkasında kendiliğinden açılıyor, oyuncu ışınlanıyordu)
func _barut_sec(shot: int) -> bool:
	phase = "barut"
	if GameState.autotest:
		player.frozen = true
		return await hud.choose(["UI_C18B_SMALL", "UI_C18B_BIG"], 0.0, 0 if GameState.autotest_variant == "miss" else 1) == 1
	var fici: Vector3 = gun_crew.supplies["powder"]
	if shot > 0:
		_usta_git(Vector3(-3.35, 0, WALL_Z - 0.55), fici + Vector3(0, 0.5, 0), 2.0)
	hud.set_objective(tr("UI_OBJ18B_BARUT"), fici + Vector3(0, 0.9, 0))
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var yakin := _uzak(fici) < 2.2 and not player.frozen
		hud.set_prompt(("[E] " + tr("UI_CREW_TAKE_POWDER")) if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			break
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	var big: bool = await hud.choose(["UI_C18B_SMALL", "UI_C18B_BIG"]) == 1
	player.frozen = false
	return big


# ---------------------------------------------------------------- usta (topun sahibi asker)

## Yürüyüp yerini alır; önceki yürüyüş bitmeden yenisi başlamaz
func _usta_git(p: Vector3, bak: Vector3, hiz := 1.7) -> void:
	while is_instance_valid(gunner) and gunner.has_meta("stage_walk"):
		await get_tree().process_frame
	gunner.look_target = null
	await Stage.walk_on_ground(gunner, p, func(_x: float, _z: float) -> float: return WALK_Y + 0.02, hiz, bak)


func _usta_alet(tur: String, is_yeri: Vector3, dunya := false) -> void:
	gunner.drop_tools()
	var t: Node3D = gunner.give_tool(tur, {"aim": is_yeri, "aim_world": dunya})
	if t and tur == "handspike":      # fitil çubuğu: ucunda için için yanan fitil
		var uc := Vector3(0, 0, float(t.get_meta("len", 1.18)))
		var f := Props.ball(t, 0.028, uc, Color("ff7a2a"), Vector3.ONE, 8)
		f.material_override = Props.mat(Color("ff7a2a"), 2.4, false, "", false)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Topun sağındaki yerine geçer, elinde fitil çubuğu (üç atış boyunca elleri boş seyrediyordu; fitil kendi kendine yanıyordu)
func _usta_yerine() -> void:
	await _usta_git(USTA_YER, gun.global_position + Vector3(0, 0.6, 0.5))
	if gunner.activity == "":
		_usta_alet("handspike", Vector3(0.2, 2.5, 0.7))


## 2. ve 3. atış: usta fıçıdan torbayı alır, namluya sürer, tapayı basar; sonra yerine geçer
func _usta_barut(big: bool) -> void:
	gunner.drop_tools()
	_barut_beden = Node3D.new()
	gunner.add_child(_barut_beden)
	_barut_beden.position = Vector3(0, 1.02, 0.36)
	var b := _kese(big)
	b.rotation.y = PI * 0.5      # göğsünde enine, iki elinde
	_barut_beden.add_child(b)
	var el := 0.12 if big else 0.065
	Stage.grip_hold(gunner, _barut_beden, [Vector3(-el, 0, 0), Vector3(el, 0, 0)], -1.0, 0.05, {"eksen": Vector3.RIGHT, "r": KESE_R})
	await _usta_git(Vector3(-1.3, 0, WALL_Z - 1.0), gun_crew.muzzle.global_position, 2.3)
	gun_crew.help_from = gunner.global_position + Vector3(0, 1.05, 0) + gunner.global_basis.z * 0.4


## Yamağın adımı bitti (CannonCrew.on_help): torba elinden gitti; gülle sırası gelince yolu açar
func _usta_adim(adim: String) -> void:
	if adim == "powder":
		return
	if is_instance_valid(_barut_beden):
		Stage.grip_release(gunner)
		_barut_beden.queue_free()
		_barut_beden = null
	if adim == "ball":
		_usta_yerine()


# ---------------------------------------------------------------- topun yeri

## k 0: mazgalda, 1: doldurma yerinde. yon: derece (kundak namluyla birlikte döner)
func _top_koy(k: float, yon: float) -> void:
	gun.position = TOP_ON.lerp(TOP_GERI, k)
	gun.rotation.y = deg_to_rad(yon)


# ---------------------------------------------------------------- top yatağı ve barut kesesi

const MUYLU_Z := 0.475      # muylunun (taşıma mili) namlu modelindeki yeri
const GULLE_R := 0.08       # namlu deliği 18 santim
const KESE_R := 0.075       # kese deliğe girer

var _takoz: Node3D


## 1453'ün küçük topu ağaç yatakta: iki kızak kirişi, üstünde kalın yanaklar, muylu iki dayak arasındaki yuvada, iple bağlı;
## kuyruğun altında takoz. Eskiden dört küçük tekerlekli gemi kundağı (sonraki yüzyıllar) ters konmuştu: yuvası arkada
## boş duruyor, mil önünde havada kalıyordu.
func _yatak_kur(pv: Node3D) -> void:
	for c in gun.get_children():
		if c != pv:
			c.queue_free()
	var mese := Color("5e4630")
	var koyu := Color("4c3826")
	var z := pv.position.z
	var l: Array = []
	for s: float in [-1.0, 1.0]:
		l.append([Vector3(0.17, 0.2, 2.1), Vector3(s * 0.295, 0.1, -0.03), koyu, Vector3(0, s * 0.4, 0)])
		l.append([Vector3(0.105, 0.25, 1.74), Vector3(s * 0.288, 0.32, -0.03), mese, Vector3(0, 0, s * 0.6)])
		l.append([Vector3(0.1, 0.205, 1.4), Vector3(s * 0.287, 0.538, -0.1), mese.lightened(0.05), Vector3.ZERO])
		# Muylu yuvası: önünde ve ardında dayak
		l.append([Vector3(0.1, 0.14, 0.32), Vector3(s * 0.287, 0.709, z - 0.055 - 0.16), mese.darkened(0.06), Vector3(0, 0, 0)])
		l.append([Vector3(0.1, 0.15, 0.4), Vector3(s * 0.287, 0.713, z + 0.055 + 0.2), mese, Vector3(0, 0, 0)])
	for q: Array in [[-0.84, 0.0], [-0.1, 1.0], [0.72, -1.0]]:
		l.append([Vector3(0.94, 0.12, 0.17), Vector3(0, 0.165, q[0]), koyu.lightened(0.04), Vector3(0, q[1], 0)])
	l.append([Vector3(0.52, 0.12, 0.17), Vector3(0, 0.36, 0.78), koyu, Vector3.ZERO])
	MU.kalaslar(gun, l)
	# Mil yuvasına iple bağlı: ip milin üstünden geçer, yanağı sarar
	for s: float in [-1.0, 1.0]:
		var ip: Array = []
		for t in 3:
			var zz := z - 0.028 + t * 0.026
			for n: Vector2 in [Vector2(0.224, 0.42), Vector2(0.222, 0.66), Vector2(0.236, 0.752), Vector2(0.287, 0.764), Vector2(0.342, 0.75), Vector2(0.353, 0.64), Vector2(0.353, 0.42),
					Vector2(0.346, 0.212), Vector2(0.23, 0.212)]:
				ip.append(Vector3(s * n.x, n.y, zz))
		Stage.rope_to(Stage.rope(gun, Vector3.ZERO, Vector3.UP, 0.0, 0.012, Color("9a8052")), ip)
	_takoz = Node3D.new()
	gun.add_child(_takoz)
	MU.kalaslar(_takoz, [[Vector3(0.19, 0.085, 0.5), Vector3(0, 0, 0), mese.lightened(0.1), Vector3.ZERO]])
	_takoz_yerles()


## Takozun ucu namlu kuyruğunun altında, gerisi arka kirişte: namlu kalkıp indikçe takoz da sürülür
func _takoz_yerles() -> void:
	if not is_instance_valid(_takoz):
		return
	var pv := gun.get_node("Pivot") as Node3D
	var kuyruk := gun.to_local(pv.to_global(Vector3(0, -0.186, MUYLU_Z + 0.27)))
	var uc := Vector3(0, kuyruk.y - 0.05, kuyruk.z)
	var arka := Vector3(0, 0.468, 0.84)
	_takoz.transform = Transform3D(Basis.looking_at((uc - arka).normalized(), Vector3.UP), uc + (arka - uc).normalized() * 0.2)


func _namluya_bakiyor() -> bool:
	var goz := player.camera.global_position
	var on := -player.camera.global_basis.z
	for geri: float in [-0.1, 0.35]:
		if on.angle_to(gun_crew.muzzle.to_global(Vector3(0, 0, geri)) - goz) < deg_to_rad(24.0):
			return true
	return false


## Kese ve tapa iki elde, göğsün önünde; ikisi de namlu deliğinin boyunda
func _ele_yerles(h: Node3D) -> void:
	h.set_meta("olcu", true)
	player.free_hold = Vector3.INF
	gun_crew._two_hands = true
	if gun_crew.carrying == "wad":
		h.scale = Vector3.ONE * 0.55
		h.position = Vector3(0, -0.27, -0.56)
		player.hold_both(Vector3(-0.15, -0.02, 0.03), Vector3(0.15, -0.02, 0.03), h)
		return
	for c in h.get_children():
		c.queue_free()
	h.add_child(_kese(_buyuk))
	h.position = Vector3(0, -0.25, -0.6)
	h.rotation = Vector3(-0.12, 0.35, 0)
	var u := 0.11 if _buyuk else 0.05
	player.avuclarla(Vector3(-0.055, -0.06, u), Vector3(0.055, -0.06, -u), h)


static var _kese_ag := {}
static var _bez_mal: StandardMaterial3D

## Barut kesesi: namlu deliğinden ince uzun bez kese, ağzı büzülüp iple bağlı (+Z'de). Çok barut iki kat uzun
static func _kese(cok: bool) -> Node3D:
	var boy := 0.5 if cok else 0.28
	var k := Node3D.new()
	k.name = "Kese"
	if not _kese_ag.has(cok):
		_kese_ag[cok] = _kese_agi(boy)
	var mi := MeshInstance3D.new()
	mi.mesh = _kese_ag[cok]
	mi.material_override = _bez()
	k.add_child(mi)
	var bz := boy * 0.5 - 0.075
	var ip: Array = []
	for i in 31:
		var a := i / 30.0 * TAU * 2.5
		ip.append(Vector3(cos(a) * 0.031, sin(a) * 0.031, bz - 0.006 + 0.012 * i / 30.0))
	ip.append_array([Vector3(-0.05, -0.012, bz + 0.012), Vector3(-0.066, -0.05, bz + 0.004), Vector3(-0.069, -0.086, bz - 0.012)])
	Stage.rope_to(Stage.rope(k, Vector3.ZERO, Vector3.UP, 0.0, 0.0042, Color("7a6038")), ip)
	return k


static func _kese_agi(boy: float) -> ArrayMesh:
	const YAN := 32
	var gr := FastNoiseLite.new()
	gr.seed = 1453
	gr.frequency = 1.0
	var bz := boy - 0.075      # boğum (dipten)
	var hal: Array = []        # [dipten uzaklık, yarıçap, büzgü]
	for i in 9:
		var a := i / 8.0 * PI * 0.5
		hal.append([0.045 * (1.0 - cos(a)), KESE_R * maxf(sin(a), 0.02), 0.0])
	var n := int(ceilf((bz - 0.045) / 0.016))
	for i in range(1, n + 1):
		var z := lerpf(0.045, bz, float(i) / n)
		var d := smoothstep(bz - 0.075, bz, z)
		hal.append([z, lerpf(KESE_R, 0.026, d * d * (3.0 - 2.0 * d) if d < 1.0 else 1.0), smoothstep(bz - 0.13, bz - 0.01, z)])
	for q: Array in [[0.012, 0.03, 1.3], [0.03, 0.043, 1.6], [0.052, 0.052, 1.9], [0.07, 0.054, 2.1], [0.075, 0.048, 2.0], [0.062, 0.03, 1.4], [0.045, 0.004, 0.5]]:
		hal.append([bz + q[0], q[1], q[2]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in hal.size():
		var z: float = hal[h][0]
		var b: float = hal[h][2]
		for j in YAN + 1:
			var a := TAU * j / YAN
			var yon := Vector3(cos(a), sin(a), 0)
			var r: float = hal[h][1]
			r *= 1.0 + 0.09 * b * cos(9.0 * a + 0.6 * sin(2.0 * a)) + 0.09 * gr.get_noise_3d(yon.x * 1.4, yon.y * 1.4, z * 9.0) + 0.03 * gr.get_noise_3d(yon.x * 5.0, yon.y * 5.0, z * 30.0)
			var p := yon * r
			p.y = maxf(p.y, -KESE_R * 0.86)      # elde ve yerde altı biraz yassı
			# Barut tozu: boğumda, ağzında ve yer yer gövdesinde
			var is_ := clampf(0.1 + 0.55 * smoothstep(0.5, 1.0, b) + 0.45 * gr.get_noise_3d(yon.x * 0.8 + 7.0, yon.y * 0.8, z * 3.0), 0.0, 0.75)
			st.set_color(Color.WHITE.lerp(Color(0.34, 0.32, 0.31), is_))
			st.set_uv(Vector2(a * KESE_R, z) * 22.0)
			st.add_vertex(Vector3(p.x, p.y, z - boy * 0.5))
	for h in hal.size() - 1:
		for j in YAN:
			var i0 := h * (YAN + 1) + j
			for q: int in [i0, i0 + YAN + 1, i0 + 1, i0 + 1, i0 + YAN + 1, i0 + YAN + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Kaba dokunmuş keten: iplikleri dokuda (renk ve kabartma), kodda üretilir
static func _bez() -> StandardMaterial3D:
	if _bez_mal:
		return _bez_mal
	const B := 128
	var im := Image.create(B, B, true, Image.FORMAT_RGB8)
	var yk := Image.create(B, B, true, Image.FORMAT_RGB8)
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	var en: Array = []
	for i in 64:
		en.append(rn.randf_range(-0.09, 0.09))
	for y in B:
		for x in B:
			var ix := x / 8
			var iy := y / 8
			var ust: bool = (ix + iy) % 2 == 0
			var t := absf(((y if ust else x) % 8) - 3.5) / 3.5      # ipliğin ortasına uzaklık
			var e := absf(((x if ust else y) % 8) - 3.5) / 3.5
			var h := (1.0 - t * t) * (1.0 - 0.35 * e * e)
			var c: float = 0.74 + 0.2 * h + float(en[iy if ust else 32 + ix]) + rn.randf_range(-0.03, 0.03)
			im.set_pixel(x, y, Color(0.86, 0.79, 0.64) * clampf(c, 0.0, 1.1))
			yk.set_pixel(x, y, Color(h, h, h))
	yk.bump_map_to_normal_map(2.2)
	im.generate_mipmaps()
	yk.generate_mipmaps(true)
	_bez_mal = StandardMaterial3D.new()
	_bez_mal.albedo_texture = ImageTexture.create_from_image(im)
	_bez_mal.vertex_color_use_as_albedo = true
	_bez_mal.vertex_color_is_srgb = true
	_bez_mal.normal_enabled = true
	_bez_mal.normal_texture = ImageTexture.create_from_image(yk)
	_bez_mal.roughness = 0.95
	_bez_mal.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _bez_mal


## Fıçının yanı: doldurulmuş keseler iki öbek (kısası az, uzunu çok barut), altında kalas ızgara: barut nemli taşa değmez.
## Eskiden ağzı açık un çuvalları gibi duruyordu
func _barut_yeri(p: Vector3) -> void:
	var y := Node3D.new()
	add_child(y)
	y.position = Vector3(p.x, WALK_Y + 0.02, p.z)
	var l: Array = []
	for s: float in [-0.42, 0.42]:
		l.append([Vector3(0.07, 0.06, 0.72), Vector3(s, 0.03, 0.05), Color("4c3826"), Vector3.ZERO])
	for i in 5:
		l.append([Vector3(1.12, 0.03, 0.125), Vector3(0, 0.075, -0.24 + i * 0.145), Color("6a5034").lightened(0.03 * (i % 3)), Vector3(0, [0.6, -0.8, 0.3, 1.0, -0.5][i], 0)])
	MU.kalaslar(y, l)
	# Üçer kese: ikisi yan yana, biri üstlerindeki çukurda
	for cok: bool in [false, true]:
		var x := 0.27 if cok else -0.3
		for i in 3:
			var k := _kese(cok)
			y.add_child(k)
			k.position = Vector3(x + [-0.08, 0.08, 0.0][i], 0.09 + (0.066 if i < 2 else 0.196), 0.05 + [0.0, 0.02, -0.02][i])
			k.rotation = Vector3(0, [0.03, -0.05, 0.08][i], [0.0, 0.7, 0.2][i] * 0.4)


## Topun arkasına geçince E: Tolga topu mazgala iter, ağzı dişlerin arasından çıkar, sonra nişan alır
func _topu_sur() -> void:
	_top_koy(0.0, gun_crew.yaw)
	gun_crew._pred_key = Vector3.INF
	gun_crew.predicted = Vector3.INF
	gun_crew._show_prediction()      # düşüş yeri mazgaldaki yerine göre
	if GameState.autotest:
		return
	_suruyor = true
	var yon: float = gun_crew.yaw
	gun_crew.set_process(false)
	gun_crew.set_process_unhandled_input(false)
	_top_koy(1.0, yon)
	Audio.sfx("ship_haul", -7.0, 1.1)
	Audio.sfx("wood_creak", -5.0, 0.9)
	var u := 0.0
	while u < 1.0:
		gun_crew._land.visible = false
		gun_crew._arc.visible = false
		await get_tree().process_frame
		if get_tree().paused:
			continue
		u = minf(1.0, u + get_process_delta_time() / 1.15)
		_top_koy(1.0 - smoothstep(0.0, 1.0, u), yon)
		gun_crew._apply_aim()
	Audio.sfx("land_thud", -7.0, 0.8)
	player.shake(0.15)
	gun_crew.set_process(true)
	gun_crew.set_process_unhandled_input(true)
	gun_crew._cooldown = 0.15
	gun_crew._pred_key = Vector3.INF
	gun_crew._apply_aim()
	_suruyor = false


## Geri tepme: top mazgaldan doldurma yerine kadar geri fırlar, bir yana savrulur
func _geri_tep() -> void:
	var y0 := gun.rotation.y
	var y1 := deg_to_rad(KAYMA[mini(_atis + 1, SHOTS - 1)])
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		gun.position = TOP_ON.lerp(TOP_GERI, k)
		gun.rotation.y = lerp_angle(y0, y1, k), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


## Yolun şehir yanı açık (oradan atlanır), ama aşağıdan yukarı çıkış yok: topu doldururken düşen oyuncu kısa bir kararmayla
## topun başına döner, elindeki torba ya da gülle durur. Eskiden doldurma sonsuza dek bekliyordu
func _surdan_dustu(delta: float) -> void:
	if get_tree().paused:
		return
	if player.frozen or player.global_position.y > WALK_Y - 3.0:
		_dusus = 0.0
		return
	_dusus += delta
	if _dusus < 0.15 or (not player.is_on_floor() and _dusus < 1.6):
		return
	_dusus = 0.0
	player.frozen = true
	await hud.fade_to(1.0, 0.35)
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(-1.7, WALK_Y + 0.05, WALL_Z + 0.9)
	player.face(bridge_gun.global_position + Vector3(0, 1.0, 0))
	await hud.fade_to(0.0, 0.5)
	# Kararma açılırken E ile nişana geçtiyse kilit topun: burada çözülürse nişan ve uçuş boyunca W/A/S/D onu da yürütürdü
	if not gun_crew._aiming and not gun_crew.state in ["fly", "done"]:
		player.frozen = false


## Küçük Bizans topu: elle doldurma ve nişan (CannonCrew). Barut, tapa, tokmak yürüyüş yolunda.
func _setup_gun_crew() -> void:
	gun_crew = CannonCrew.new()
	add_child(gun_crew)
	gun_crew.player = player
	gun_crew.hud = hud
	gun_crew.pivot = gun.get_node("Pivot")
	gun_crew.muzzle = gun.get_node("Pivot/Muzzle")
	gun_crew.aim_spot = Vector3(-1.45, WALK_Y, WALL_Z + 1.2)      # geri tepme bölümün (_geri_tep): top geride durur
	gun_crew.aim_back = 2.6
	gun_crew.supplies = {"powder": Vector3(-4.25, WALK_Y, WALL_Z + 0.4), "ball": Vector3(1.88, WALK_Y, WALL_Z + 0.5),
		"wad": Vector3(3.0, WALK_Y, WALL_Z - 0.3), "rammer": Vector3(-2.95, WALK_Y, WALL_Z + 1.5)}
	gun_crew.spawn = ["wad"]
	_barut_yeri(gun_crew.supplies["powder"])
	gun_crew.target = func() -> Vector3: return bridge_gun.global_position + Vector3(0, 0.8, 0)
	gun_crew.hit_radius = 2.6
	gun_crew.tolerance = 10.0
	gun_crew.ground_y = 0.0
	gun_crew.load_radius = 2.4
	gun_crew.design_elev = 3.0
	gun_crew.pitch_min = -20.0
	gun_crew.pitch_max = 20.0
	gun_crew.yaw_limit = 20.0
	gun_crew.on_ground = _dosemeye_dustu
	gun_crew.tas_hedef = true      # dolu taş gülle: alevle patlamaz, kırılır
	gun_crew.falya = Node3D.new()
	gun_crew.falya.position = Vector3(0, 0.24, MUYLU_Z + 0.3)
	gun_crew.gulle_r = GULLE_R      # gülle namlunun deliğine girecek boyda (26 santimdi, delik 18)
	gun_crew.pivot.add_child(gun_crew.falya)
	gun_crew.on_help = _usta_adim
	gun_crew.on_aim = _topu_sur
	gun_crew.before_fire = _fitil_ver
	gun_crew.on_blast = _geri_tep
	gun_crew.setup()
	_top_koy(1.0, KAYMA[0])
	drill.bind(gun_crew)


## Usta fitil çubuğunu falyaya değdirir; alev oradan başlar
func _fitil_ver() -> void:
	gunner.look_target = null
	if GameState.autotest or gunner.has_meta("stage_walk"):
		return
	_usta_alet("handspike", gun_crew.falya.global_position, true)
	await get_tree().create_timer(0.4, false).timeout


## TAŞIMA 11: Haliç suru kesiminin yeni görünüşü (deniz suru kalemi, scripts/world/ist/deniz_set.gd). Ölçüler eski kutuların:
## gövde x −20…20, z 62–65 (dış yüz 62,00), tepe 9,6; yol taşı z 59,5–63,5, y 9,32–9,62 (gövdenin 2,5 m önüne taşan konsol:
## altı kademeli taş bingilerle dolu); korkuluk + dişler yolun dış kenarında (eski diş dizisi −19 + 2,5 k, görünmez korkuluğun
## hizası; dişler çarpışmasız); topun mazgalında (x −0,9…0,4) korkuluk açık; kuleler x ±17 (6,2 × 6,2, tepe 14,6).
## Bingiler diş hizasında (−1,5 ve 1,0'da).
func _yeni_sur(govde: StaticBody3D, yol: StaticBody3D, kule_kutu: Array) -> void:
	var D := load("res://scripts/world/ist/deniz_set.gd")
	D.gizle(govde)
	D.gizle(yol, true)
	for kb: StaticBody3D in kule_kutu:
		D.gizle(kb)
	var gor := Node3D.new()
	gor.name = "DenizSetGorunus"
	add_child(gor)
	var yt := WALK_Y + 0.02
	var g := {"zf": WALL_Z, "s": -1.0, "T": 3.0, "H": WALK_Y, "dip": -3.0, "su": 0.0, "lod": 0, "tohum": 1813, "ust": false,
		"kz": WALL_Z - 2.5, "PT": 0.5, "PH": 0.5, "yol": yt}
	D.govde(gor, -20.0, 20.0, g)
	var bos: Array = [Vector2(-20.2, -13.9), Vector2(13.9, 20.2)]
	var xs: Array = D.dis_dizisi(-19.0, 2.5, 18.6, 1.2, bos)
	var bingi: Array = []
	for x: float in xs:
		if absf(x) < 13.0:
			bingi.append(x)
	D.konsol(gor, -13.9, 13.9, {"s": -1.0, "zf": WALL_Z, "zk": WALL_Z - 2.5, "zy": WALL_Z + 3.0, "yk": WALK_Y - 0.28, "yt": yt}, bingi)
	var mazgal := Vector2(-0.9, 0.4)
	D.korkuluk(gor, -13.9, 13.9, g, [mazgal])
	D.disler(gor, xs, 1.2, 0.6, g, 1814)
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		D.kule(gor, {"cx": sx * 17.0, "w": 6.2, "zi": WALL_Z + 3.1, "zo": WALL_Z - 3.1, "HT": WALK_Y + 5.0, "yb": yt, "pah": 0.45,
			"bat": 0.2, "tohum": 1815 + i * 11}, g)
	var nb: int = D.bitir(gor, "DenizBirlesik")
	print("DENIZSET birlestir=%d" % nb)


## Büyük barutun geri tepmesi mazgalın dibini çatlatır: topun iki yanında döşemeye, mazgalın iki yanındaki dişin iç yüzüne
## yürüyen dört çatlak; her çok barutlu atışta uzar ve açılır (eskiden yolun altında çiziliyordu, oyuncu hiçbirini göremiyordu)
func _crack_mark(n: int) -> void:
	var y0 := WALK_Y + 0.03
	var zi := WALL_Z - 1.99      # korkuluğun iç yüzü z 60,00
	var yer: Array = [      # başlangıç, gidiş yönü, yüzeyin yönü, üçüncü atıştaki boyu, dalların yanı (dişte mazgal boşluğuna taşmasın; 0: iki yan)
		[Vector3(-1.1, y0, zi + 0.01), Vector3(-0.25, 0, 1.0), Vector3.UP, 2.3, 0.0],
		[Vector3(0.6, y0, zi + 0.01), Vector3(0.4, 0, 1.0), Vector3.UP, 1.5, 0.0],
		[Vector3(-1.1, y0 - 0.01, zi), Vector3(-0.36, 1.0, 0), Vector3.BACK, 1.1, 1.0],
		[Vector3(0.6, y0 - 0.01, zi), Vector3(0.42, 1.0, 0), Vector3.BACK, 1.0, -1.0]]
	var k1 := minf(n, SHOTS) / SHOTS
	var k0 := minf(n - 1, SHOTS) / SHOTS
	for i in yer.size():
		if _catlaklar.size() <= i:
			var mi := MeshInstance3D.new()
			mi.name = "SurCatlak"
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_catlaklar.append(mi)
		var c := _catlaklar[i]
		var y: Array = yer[i]
		var tw := c.create_tween()
		tw.tween_method(func(k: float) -> void: c.mesh = _catlak_ag(y[0], y[1], y[2], float(y[3]) * k, 0.022 + 0.036 * k, 180 + i, float(y[4])), maxf(k0, 0.04), k1, 0.45)
	for sx: float in [-1.1, 0.6]:
		Vfx.dust(self, Vector3(sx, WALK_Y + 0.12, zi + 0.15), 0.35)


## İncelen, kırık hatlı çatlak ve dalları tek ağda; yüzeye yatık. Aynı tohum hep aynı yolu çizer: boyu artınca olduğu yerden uzar
static func _catlak_ag(o: Vector3, yon: Vector3, n: Vector3, boy: float, en: float, tohum: int, dal_yan := 0.0) -> ArrayMesh:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var xf := Transform3D(Basis(yon.normalized(), n.cross(yon.normalized()), n), o)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ana: Array = [[Vector2.ZERO, en, rn.randf(), rn.randf()]]      # [yer, en, iki kenarın kırıklığı]
	var dallar: Array = []
	var p := Vector2.ZERO
	var yol := 0.0
	var taraf := 1.0
	for j in 30:      # ana hat: kısa, sağa sola kırılan parçalar; dallar buradan ayrılır
		var a := taraf * rn.randf_range(0.15, 0.7)
		var d := rn.randf_range(0.06, 0.15)
		var dal := rn.randf()
		var dal_a := rn.randf_range(0.6, 1.1)
		var k0 := rn.randf()
		var k1 := rn.randf()
		taraf = -taraf if rn.randf() < 0.75 else taraf
		if yol >= boy:
			continue
		d = minf(d, boy - yol)
		if dal < 0.3 and j > 0:
			var kb := minf((boy - yol) * 0.5, 0.42)
			var kn := en * 0.5 * (1.0 - yol / boy)
			var kol: Array = [[p, kn, 0.5, 0.5]]
			var q := p
			for i in 4:
				q += Vector2.from_angle((dal_yan if dal_yan != 0.0 else -signf(a)) * dal_a + (0.35 if i % 2 == 0 else -0.35)) * kb * 0.25
				kol.append([q, kn * (0.75 - i * 0.25), k0, k1])
			dallar.append(kol)
		p += Vector2(cos(a), sin(a)) * d
		yol += d
		ana.append([p, en * pow(1.0 - yol / boy, 0.8), k0, k1])
	for kol: Array in dallar:
		_catlak_serit(st, xf, kol)
	_catlak_serit(st, xf, ana)
	return st.commit()


## Çatlağın bir kolu: birbirine eklenen parçalar; koyu yarık, bir yanında kopmuş taşın açık yüzü, öbür yanında ince gölge
static func _catlak_serit(st: SurfaceTool, xf: Transform3D, l: Array) -> void:
	var kes: Array = []
	for i in l.size():
		var y := ((l[mini(i + 1, l.size() - 1)][0] as Vector2) - (l[maxi(i - 1, 0)][0] as Vector2)).orthogonal().normalized()
		var w: float = l[i][1]
		var a: float = l[i][2]
		var b: float = l[i][3]
		var c: Vector2 = l[i][0]
		var s0 := c - y * w * lerpf(0.25, 0.65, a)
		var s1 := c + y * w * lerpf(0.25, 0.65, b)
		kes.append([s0 - y * w * lerpf(0.05, 0.75, b), s0, s1, s1 + y * w * 0.22])
	for i in kes.size() - 1:
		for k: Array in [[0, 1, Color("85796a"), 0.0], [2, 3, Color("4c443a"), 0.0], [1, 2, Color("17130f"), 0.002]]:
			for q: Array in [[i, k[0]], [i, k[1]], [i + 1, k[1]], [i, k[0]], [i + 1, k[1]], [i + 1, k[0]]]:
				var v: Vector2 = kes[q[0]][q[1]]
				st.set_normal(xf.basis.z)
				st.set_color(k[2])
				st.add_vertex(xf * Vector3(v.x, v.y, float(k[3])))


## Gülle köprünün döşemesine indi (hedef uçtaki top: ıska sayılır). Suya düşmüş gibi köpük fışkırmaz: kıymık savrulur, gülle
## sekip köprünün yanında suya iner. Hiç isabet yokken o bölüm batıp çıkar ve doğrulur: sonunda usta "Bugün köprüye bir şey
## olmadı" der, köprü fotoğrafta sağlam durur. İsabetten sonra yatık kalır. Suya inmiş bölümde altı zaten su; askerlerin ve
## topun durduğu son iki bölüm yatmaz.
func _dosemeye_dustu(p: Vector3) -> bool:
	_dosemede = absf(p.x) < 2.3 and p.z > BRIDGE_Z0 and p.z < BRIDGE_Z0 + SEC_LEN * SECTIONS
	if not _dosemede:
		return false
	var i := clampi(int((p.z - BRIDGE_Z0) / SEC_LEN), 0, SECTIONS - 1)
	var s := sections[i]
	if s.position.y < -0.5:
		return false
	gun_crew._say(tr("UI_18B_DOSEME"), 2.4)      # "Uzun gitti: 13 m" yazıyordu: köprüyü vurdu, topa değmedi
	var yer := Vector3(p.x, DECK_Y + 0.1, p.z)
	Vfx._burst(self, yer, 46, _kiymik(), Vfx._grad([Color("8a6440"), Color("6a4a2e"), Color("3e2c1c")]), 2.1, Vector2(5.0, 13.0), 62.0,
		Vector3(0, -11.0, 0), Vector2(0.5, 1.7))      # 40 m öteden seçilsin: kopan tahta boyunda
	Vfx.dust(self, yer, 1.8)
	Vfx.water_ring(self, p, 0.03, 0.8, 3.6, 1.6, 0.5)
	Audio.sfx("explosion_small", -8.0, 1.2)
	Audio.sfx("wood_creak", -4.0, 0.85)
	var yan := 1.0 if p.x > -1.0 else -1.0      # ortaya düşen sağa: solunda suyu mazgalın dişi kapatıyor
	_gulle_seker(yer, yan, 0.0 if i >= SECTIONS - 2 else 4.0)
	if i >= SECTIONS - 2:
		_askerler_irkil()
		return true
	if hits == 0:
		var sal := create_tween()
		sal.tween_property(s, "position:y", -0.2, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sal.parallel().tween_property(s, "rotation:z", -0.1 * yan, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sal.tween_property(s, "position:y", 0.0, 2.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		sal.parallel().tween_property(s, "rotation:z", 0.0, 2.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	else:
		_yatik[i] = int(_yatik.get(i, 0)) + 1
		var tw := create_tween().set_parallel()
		tw.tween_property(s, "position:y", -0.09 * _yatik[i], 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "rotation:z", -0.075 * _yatik[i] * yan, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if i in [5, 3]:      # korkuluğuna konmuş martı kaçtı (yatan bölümün üstünde havada kalmasın)
		_konan.multimesh.set_instance_transform(0 if i == 5 else 1, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5.0, 0)))
	return true


## Döşemeden seken gülle korkuluğun üstünden aşar, köprünün yanında suya iner (dosya notu: "gülleleri suya düştü")
func _gulle_seker(o: Vector3, yan: float, ileri: float) -> void:
	var v := Vector3(yan * 3.4, 6.2, -ileri)
	var sure := (v.y + sqrt(v.y * v.y + 2.0 * CannonCrew.G * o.y)) / CannonCrew.G
	var g: Node3D = gun_crew._ball_node(self, 0.2, Color("2a2624"))
	g.position = o
	var tw := g.create_tween()
	tw.tween_method(func(t: float) -> void: g.position = gun_crew._ball_at(o, v, t), 0.0, sure, sure)
	tw.tween_callback(func() -> void:
		DON.su_sutunu(self, Vector3(g.position.x, 0.03, g.position.z), 3.5)
		Audio.sfx("splash", -9.0, 1.15)
		g.queue_free())


static var _kiymik_ag: ArrayMesh

## Kırık kalastan kopan kıymık: iki ucu sivrilen, üç yüzlü ince dil (birim boy)
static func _kiymik() -> ArrayMesh:
	if _kiymik_ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var o := [Vector3(0.075, 0.0, -0.12), Vector3(-0.06, 0.03, -0.05), Vector3(-0.01, -0.045, 0.1)]
		for uc: Vector3 in [Vector3(0.02, 0.0, -0.5), Vector3(-0.03, 0.01, 0.5)]:
			for j in 3:
				var a: Vector3 = o[j]
				var b: Vector3 = o[(j + 1) % 3]
				var nn := (b - a).cross(uc - a).normalized()
				nn = nn if nn.dot(a + b) > 0.0 else -nn
				for q: Vector3 in [a, b, uc]:
					st.set_normal(nn)
					st.set_color(Color.WHITE)
					st.add_vertex(q)
		_kiymik_ag = st.commit()
		var m := Vfx._mat(Color.WHITE).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_kiymik_ag.surface_set_material(0, m)
	return _kiymik_ag


## Köprüdeki üç asker: duraklar topun yerine göredir (z −: kıyı yanı); herkes kendi yanında koşar, sonunda sura döner
func _askerler_kos(yollar: Array, hiz := 2.7, sonra := "") -> void:
	for i in bridge_men.size():
		var s := bridge_men[i]
		s.rig.activity = ""
		if s.has_meta("kosu") and (s.get_meta("kosu") as Tween).is_valid():
			(s.get_meta("kosu") as Tween).kill()
		var tw := s.create_tween()
		s.set_meta("kosu", tw)
		var son := s.position
		for y: Vector3 in yollar[i]:
			var h := bridge_gun.position + y
			tw.tween_property(s, "position", h, maxf(son.distance_to(h) / hiz, 0.05))
			son = h
		tw.tween_callback(func() -> void:
			var r0 := s.rotation.y
			s.rig.activity = sonra
			s.create_tween().tween_method(func(k: float) -> void: s.rotation.y = lerp_angle(r0, 0.0, k), 0.0, 1.0, 0.35))


## Yanlarına gülle düştü: irkilir, topun iki yanına ve arkasına sığınırlar
func _askerler_irkil() -> void:
	for s in bridge_men:
		s.emote("surprise")
	await get_tree().create_timer(0.8, false).timeout
	_askerler_kos([[Vector3(-1.5, 0, -0.5)], [Vector3(0.1, 0, -1.9)], [Vector3(1.5, 0, -0.3)]], 2.7, "crouch")


## Köprüdekiler topu yeniden doldurur: biri namluya gülle taşır, öbürleri iki yanda
func _askerler_doldur() -> void:
	_askerler_kos([[Vector3(-1.5, 0, -2.6), Vector3(-1.5, 0, 0.6), Vector3(-1.5, 0, -0.5)], [Vector3(0.5, 0, -2.3), Vector3(-0.6, 0, -2.4), Vector3(0.1, 0, -1.9)],
		[Vector3(1.5, 0, -2.0), Vector3(1.5, 0, 0.9), Vector3(1.5, 0, -0.3)]], 1.5)


## Topçunun repliği bu bölümde bir kez söylenir; aynısı gerekirse yerine yalnız tepkisi görünür (üç atışta aynı söz iki üç kez
## baştan çalıyordu)
func _usta_der(anahtar: String, tepki := "nod", bak: Node3D = null) -> void:
	gunner.look_target = bak if bak else player
	if _dedi.has(anahtar):
		gunner.emote(tepki)
		await get_tree().create_timer(1.5 if not GameState.autotest else 0.05, false).timeout
		return
	_dedi[anahtar] = true
	if bak:      # sözünü ettiği yeri gösterir
		gunner.emote("point")
	await hud.say("SPK_DEFENDER", anahtar)


## Topçu yanındaki çatlağa döner, eğilip bakar
func _usta_catlaga() -> void:
	gunner.look_target = _catlak_yer
	await get_tree().create_timer(0.4 if not GameState.autotest else 0.05, false).timeout
	gunner.set_activity("lean_down")
	await get_tree().create_timer(1.3 if not GameState.autotest else 0.05, false).timeout
	if gunner.activity == "lean_down":
		gunner.set_activity("")
	gunner.look_target = player


var _atis := 0                         # kaçıncı atış (0..2)

## Atıştan sonra oyuncu serbesttir (her atışta 16-19 sn kilitliydi). Bakış isabette batan bölüme, çatlakta mazgalın dibine
## yumuşakça döner, sonra fare yine onundur; kilitliyken hud her sözde bakışı ustanın yüzüne çeviriyor, ne isabet ne çatlak görünüyordu
func _fire(big: bool, shot := 0) -> void:
	phase = "sonuc"
	if drill.physical and not GameState.autotest:
		player.frozen = false
	if not drill.physical:
		Audio.sfx("cannon", -2.0, 1.25)
		Vfx.explosion(self, gun.global_position + Vector3(0, 0.7, -1.4), 0.5)
		player.shake(0.6 if big else 0.3)
		await get_tree().create_timer(1.2, false).timeout
	# Elle nişanda isabet güllenin gerçek çarpmasıdır (doğruluk 1.0); barut miktarı yalnız menzili değiştirir
	var hit := (_acc >= 0.99) if drill.physical else (big and _acc >= 0.5)
	var at := bridge_gun.global_position + (Vector3(randf_range(-1.0, 1.0), 0.6, randf_range(-3.0, 1.0)) if hit else Vector3(randf_range(-6, 6), 0.0, randf_range(8.0, 16.0)))
	if drill.physical and drill.last_impact != Vector3.INF:
		at = drill.last_impact
	if hit:
		hits += 1
		# Topun ve askerlerin durduğu son iki bölüm suda kalmaz, gerisindekiler sırayla suya iner (üstlerindekiler havada kalıyordu)
		var i := SECTIONS - 2 - mini(hits, 3)
		_isabet(at, i, shot == SHOTS - 1)
		Stage.oyuncu_don(player, sections[i].global_position + Vector3(0, DECK_Y, 0), 0.4)
		await get_tree().create_timer(0.7 if not GameState.autotest else 0.05, false).timeout
		await _usta_der("D18B_G_HIT_%d" % mini(hits, 2), "cheer", bridge_gun)
	else:
		if not drill.physical:
			Vfx.dust(self, at, 0.8)
			Audio.sfx("splash", -2.0, 0.7)
		# Kısa kaldıysa (köprüye varmadan suya) "az yol", yoksa "yanından geçti"
		var short := not big
		if drill.physical and drill.last_impact != Vector3.INF:
			var gz := TOP_ON.z
			short = absf(drill.last_impact.z - gz) < absf(bridge_gun.global_position.z - gz) - 3.0
		if _dosemede or (short and not big and cracks > 0):      # döşemeye indi: "yanından geçti" denmez; dibinde çatlak varken "Sur sağlam" da denmez
			gunner.look_target = player
			gunner.emote("shrug")
			await get_tree().create_timer(1.6 if not GameState.autotest else 0.05, false).timeout
		else:
			await _usta_der(("D18B_G_SHORT_BIG" if big else "D18B_G_SHORT") if short else "D18B_G_MISS", "facepalm")
	if big:
		# Büyük barut: geri tepme surun taşlarını oynatır
		cracks += 1
		if _uzak(gun.global_position) < 7.0:
			Stage.oyuncu_don(player, Vector3(-0.95, WALK_Y + 0.35, WALL_Z - 1.95), 0.45)
			await get_tree().create_timer(0.35 if not GameState.autotest else 0.05, false).timeout
		_crack_mark(cracks)
		if cracks == 1:
			preload("res://scripts/ui/tutanak.gd").yaz("sur1", 0.5)
		elif cracks >= 3:
			preload("res://scripts/ui/tutanak.gd").yaz("sur3", 0.5)
		Audio.sfx("land_thud", -2.0, 0.6)
		Audio.sfx("cave_in", -10.0, 1.3)        # sur taşları oynar
		player.shake(0.25)
		_usta_catlaga()
		var c := "D18B_G_CRACK_%d" % mini(cracks, 2)
		if not _dedi.has(c):      # söz akarken köprüdekiler karşılığa hazırlanır
			_dedi[c] = true
			hud.soz_akisi([["SPK_DEFENDER", c]], {"is": true})
		await get_tree().create_timer(2.2 if not GameState.autotest else 0.05, false).timeout


## Taş gülle köprüdeki topun yanına çarpar, sekip gerideki bölüme iner; o bölümün fıçısı yarılır, yana yatıp batar. (Gülle topta
## alevle patlıyor, değmediği bölüm batıyordu.) Top yerinden oynar, bir asker sendeler; son isabette köprünün ucu da yana yatar
func _isabet(at: Vector3, i: int, son: bool) -> void:
	var s := sections[i]
	var yan := 1.0 if hits % 2 == 0 else -1.0
	Vfx._burst(self, at, 30, _kiymik(), Vfx._grad([Color("8a6440"), Color("6a4a2e"), Color("3e2c1c")]), 1.6, Vector2(4.0, 9.0), 55.0, Vector3(0, -11.0, 0), Vector2(0.3, 1.1))
	Audio.sfx_at("wood_creak", bridge_gun, -2.0)
	var tt := bridge_gun.create_tween().set_parallel()
	tt.tween_property(bridge_gun, "rotation:y", 0.2 * yan, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(bridge_gun, "position:x", 0.22 * yan, 0.18)
	_askerler_irkil()
	# Sekiş: güllenin kendi yönünde, 0,55 sn
	var hedef := s.global_position + Vector3(0.5 * yan, DECK_Y + 0.1, 0.3)
	var sure := 0.55 + 0.12 * (hits - 1)
	var v := (hedef - at) / sure
	v.y += 0.5 * CannonCrew.G * sure
	var g: Node3D = gun_crew._ball_node(self, 0.2, Color("2a2624"))
	Vfx.iz(g)
	var tg := g.create_tween()
	tg.tween_method(func(t: float) -> void: g.global_position = gun_crew._ball_at(at, v, t), 0.0, sure, sure)
	await tg.finished
	g.queue_free()
	Vfx._burst(self, hedef, 60, _kiymik(), Vfx._grad([Color("8a6440"), Color("6a4a2e"), Color("3e2c1c")]), 2.1, Vector2(5.0, 13.0), 62.0,
		Vector3(0, -11.0, 0), Vector2(0.5, 1.7))
	Vfx.dust(self, hedef, 1.8)
	DON.su_sutunu(self, Vector3(2.0 * yan, 0.03, s.position.z), 5.0)
	Audio.sfx("explosion_small", -7.0, 1.1)
	Audio.sfx("wood_creak", -1.0, 0.7)
	# Önce yarılan fıçının yanına yatar, sonra ağır ağır su alıp batar ("bak eğiliyor" derken ekranda)
	var tw := create_tween()
	tw.tween_property(s, "rotation:z", -0.11 * yan, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "position:y", -0.12, 0.3)
	tw.tween_property(s, "rotation:z", -0.29 * yan, 2.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(s, "position:y", -0.82, 2.8).set_trans(Tween.TRANS_SINE)
	_kalas_kay(s, -yan)
	if son:
		_uc_yatir(yan)
	for k in 4:
		await get_tree().create_timer(0.55, false).timeout
		Vfx.water_ring(self, Vector3(1.6 * yan, 0, s.position.z + randf_range(-1.0, 1.0)), 0.03, 0.4, 2.6, 1.5, 0.5)
		Audio.sfx("splash", -14.0, randf_range(0.7, 0.9))


## Yatan bölümden kopan kalaslar suya kayar ve yüzer
func _kalas_kay(s: Node3D, yan: float) -> void:
	for k in 3:
		var n := Node3D.new()
		n.position = Vector3(0.3 * yan, DECK_Y + 0.12, s.position.z - 0.9 + k * 0.8)
		add_child(n)
		MU.kalaslar(n, [[Vector3(2.6, 0.06, 0.3), Vector3.ZERO, Color("8a6440").darkened(0.08 * k), Vector3.ZERO]])
		var tw := n.create_tween()
		tw.tween_interval(0.5 + k * 0.55)
		tw.tween_property(n, "rotation:z", -0.3 * yan, 0.35)
		tw.tween_property(n, "position", Vector3((3.4 + k * 0.5) * yan, 0.05, n.position.z + randf_range(-0.4, 0.4)), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n, "rotation", Vector3(0, randf_range(-0.9, 0.9), 0), 0.9)
		tw.tween_callback(func() -> void: Vfx.water_ring(self, n.position, 0.03, 0.3, 1.8, 1.3, 0.5))
		tw.tween_property(n, "position", n.position + Vector3((5.0 + k) * yan, 0.05 - n.position.y, 1.5), 14.0)


## Son isabet: topun durduğu uç da bir yanına yatar (döşeme, top ve askerler birlikte; fotoğrafta köprünün hâli görünsün)
func _uc_yatir(yan: float) -> void:
	_uc = Node3D.new()
	_uc.position = Vector3(0, 0.15, BRIDGE_Z0 + SEC_LEN * (SECTIONS - 1))
	add_child(_uc)
	for n: Node3D in [sections[SECTIONS - 2], sections[SECTIONS - 1], bridge_gun]:
		n.reparent(_uc)
	for s in bridge_men:
		if s.has_meta("kosu") and (s.get_meta("kosu") as Tween).is_valid():
			(s.get_meta("kosu") as Tween).kill()
		s.reparent(_uc)
	for o in _okcular:
		for ok: Array in o.get("_arrows"):
			if ok[1] == Vector3.ZERO and is_instance_valid(ok[0]):
				(ok[0] as Node3D).reparent(_uc)
		o.set("sakin", true)
	var tw := _uc.create_tween()
	tw.tween_property(_uc, "rotation:z", -0.1 * yan, 1.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_uc, "position:y", 0.03, 1.7).set_trans(Tween.TRANS_SINE)
	for s in bridge_men:      # adamlar yatan döşemede dik kalır
		tw.parallel().tween_property(s, "rotation:z", 0.1 * yan, 1.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Köprüdeki topun ateşi: alev, 1 sn uçan görünür gülle. Bitince gülle hedefe varmıştır
func _karsi_gulle(hedef: Vector3) -> void:
	var a := bridge_gun.global_position + Vector3(0, 1.05, 2.0)
	Vfx.explosion(self, a + Vector3(0, 0, 0.5), 0.6)
	Audio.sfx("cannon", -8.0, 0.9)
	var g: Node3D = gun_crew._ball_node(self, 0.2, Color("2a2624"))
	Vfx.iz(g)
	var v := (hedef - a) + Vector3(0, 0.5 * CannonCrew.G, 0)
	var tw := g.create_tween()
	tw.tween_method(func(t: float) -> void: g.global_position = gun_crew._ball_at(a, v, t), 0.0, 1.0, 1.0)
	await tw.finished
	if is_instance_valid(g):
		g.queue_free()


## Karşı gülle dişe çarptı: taş kopar, içeri tozla dökülür; dişin iç yüzünde iz kalır
func _dise_carpti(x: float) -> void:
	var p := Vector3(x, WALK_Y + 0.95, WALL_Z - 2.6)
	GulleIzi.tas(self, p, 1.1, Vector3(0, 0.7, 1.0))
	Vfx.dust(self, p + Vector3(0, 0.2, 0.9), 0.8)
	Audio.sfx("explosion_big", -5.0)
	Audio.sfx("cave_in", -6.0, 1.2)
	var mi := MeshInstance3D.new()
	mi.mesh = _catlak_ag(Vector3(x, WALK_Y + 1.05, WALL_Z - 1.985), Vector3(0.2, -1.0, 0), Vector3.BACK, 0.9, 0.05, 40 + int(x * 3.0))
	mi.material_override = _catlaklar[0].material_override if not _catlaklar.is_empty() else null
	if mi.material_override == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
	add_child(mi)


## Köprüdeki top karşılık verir. Topu düzeltip doldururlar, fitil parlar; usta dişin ardına çöker, oyuncu da E ile çökebilir.
## İlk gülle surun dibinde suya iner (sepet devrilir), ikincisi yandaki dişi kırar. Ayakta kalan taşı ve tozu yer; can gitmez.
func _reply(n: int) -> void:
	phase = "karsi"
	var hizli := GameState.autotest
	var tt := bridge_gun.create_tween().set_parallel()
	tt.tween_property(bridge_gun, "rotation:y", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	tt.tween_property(bridge_gun, "position:x", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	_askerler_doldur()
	if not hizli:
		Stage.oyuncu_don(player, bridge_gun.global_position + Vector3(0, 1.4, 0), 0.5)
	await get_tree().create_timer(1.3 if not hizli else 0.1, false).timeout
	# Fitil: köprüdeki topun kuyruğunda parlar; surdakiler görür, çöker
	var f := preload("res://scripts/level/flame.gd").tongue(bridge_gun, Vector3(0, 1.45, -0.7), 0.3, 0.6, 2.6)
	Audio.sfx("fuse_burn", -12.0)
	gunner.look_target = bridge_gun
	gunner.set_activity("crouch")
	_siper_al("cover")
	hud.set_objective(tr("UI_OBJ18B_COK"))
	hud.set_prompt("[E] " + tr("UI_18B_COK"))
	var coktu := [false]
	var egil := func(kalan: float) -> void:
		if not coktu[0] and Input.is_action_just_pressed("interact"):
			coktu[0] = true
			hud.set_prompt("")
			player.duck(0.62, kalan + 0.7)
	var t := 0.0
	while t < (1.7 if not hizli else 0.1):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		egil.call(2.7 - t)
	f.queue_free()
	var bitti := [false]
	var sx := randf_range(-3.0, 3.0)
	var hedef := Vector3(sx, 0.03, WALL_Z - 9.0) if n == 0 else Vector3(3.5, WALK_Y + 0.75, WALL_Z - 2.7)
	(func() -> void:
		await _karsi_gulle(hedef)
		bitti[0] = true).call()
	t = 0.0
	while not bitti[0] and t < 3.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		egil.call(1.0 - t)
	hud.set_prompt("")
	hud.set_objective("")
	if n == 0:
		DON.su_sutunu(self, Vector3(sx, 0.03, WALL_Z - 9.0), 13.0)
		Vfx.dust(self, Vector3(sx, WALK_Y + 0.6, WALL_Z - 1.9), 0.45)      # korkuluktan harç dökülür
		Audio.sfx("explosion_big", -6.0)
		Audio.sfx("splash", -5.0, 0.75)
		_sepeti_devir()
	else:
		_dise_carpti(3.5)
	if coktu[0]:
		player.shake(0.3)
	else:      # ayakta kaldı: sarsılır, yüzüne taş tozu gelir
		player.shake(0.9)
		player.stagger(0.4)
		Fx.edge(Color("cdbfa4"), 0.45, 0.5)
		Vfx.dust(self, player.global_position + Vector3(0, 1.5, -0.9), 0.5)
	if not _dedi.has("D18B_T_REPLY"):
		_dedi["D18B_T_REPLY"] = true
		hud.soz_akisi([["SPK_TOLGA", "D18B_T_REPLY"]], {"is": true})
	_askerler_kos([[Vector3(-1.5, 0, -0.5)], [Vector3(0.1, 0, -1.9)], [Vector3(1.5, 0, -0.3)]], 2.7, "crouch")
	await get_tree().create_timer(1.0 if not hizli else 0.05, false).timeout
	# "Kimse yaralı değil mi?": çökenler doğrulur, usta başını sallar
	_siper_al("idle")
	gunner.set_activity("")
	gunner.look_target = player
	gunner.emote("nod")
	await get_tree().create_timer(0.8 if not hizli else 0.05, false).timeout


## Son atışta köprüdekiler önce davrandı: gülle yandaki dişi kırar, sarsıntı topun nişanını kaydırır; yeniden doldurmaya başlarlar
func _yaris_atesi() -> void:
	_yaris_ates = true
	_siper_al("cover")
	await _karsi_gulle(Vector3(-4.0, WALK_Y + 0.75, WALL_Z - 2.7))
	_dise_carpti(-4.0)
	player.shake(0.7)
	Fx.edge(Color("cdbfa4"), 0.4, 0.5)
	if drill.active and not gun_crew.state in ["fly", "done"]:
		gun_crew.yaw = clampf(gun_crew.yaw + (9.0 if gun_crew.yaw < 0.0 else -9.0), -18.0, 18.0)
		if not gun_crew._aiming:
			gun.rotation.y = deg_to_rad(gun_crew.yaw)
		_askerler_doldur()
		_yaris = 40.0
	_yaris_ates = false
	await get_tree().create_timer(1.0, false).timeout
	_siper_al("idle")


## Surdaki mızraklılar: "cover" hep birlikte kalkanın altına çöker, "idle" doğrulur
func _siper_al(evre: String) -> void:
	_siper["phase"] = evre
	_siper["at"] = GameState.play_time


## Sepet ağzı oyuncuya dönük yana yatar (yan yüzü döşemeye oturur)
func _sepeti_devir() -> void:
	var tw := _sepet.create_tween().set_parallel()
	tw.tween_property(_sepet, "rotation:x", deg_to_rad(73.0), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sepet, "position", _sepet.position + Vector3(0, 0.257, 0.3), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Audio.sfx("land_pot", -8.0, 0.7)


## Hasar tutanağı kartı (ui/tutanak.gd, kendi katmanında) ekrandayken fotoğraf çekilmesin: kart karenin içinde kalıyordu
func _tutanak_acik() -> bool:
	for c in hud.get_children():
		if c is CanvasLayer and (c as CanvasLayer).layer == 11 and not c.is_queued_for_deletion():
			return true
	return false


func _photo_step() -> void:
	phase = "foto"
	var bek := 0.0
	player.frozen = false
	while not GameState.autotest and _tutanak_acik() and bek < 9.0:
		await get_tree().process_frame
		bek += get_process_delta_time()
	var target := Node3D.new()
	bridge_gun.add_child(target)
	target.position = Vector3(0, 1.0, 0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ18B_PHOTO"), bridge_gun.global_position + Vector3(0, 1.2, 0))
	cam = TespitCam.new(player, hud, target, "siege18b")
	hud.add_child(cam)
	cam.max_dist = 90.0
	cam.cone_deg = 10.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	gunner.look_target = bridge_gun
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	player.frozen = true
	gunner.look_target = player
	hud.set_objective("")
	await hud.say("SPK_DEFENDER", "D18B_G_END_HIT" if hits > 0 else "D18B_G_END_MISS")
	player.frozen = false      # topçunun sözü bitti: gerisi surun üstünde yürürken
	await hud.say_chain([["SPK_TOLGA", "D18B_T_END"], ["SPK_NIHAT", "D18B_N_END"]])
	player.frozen = true
	_outcome = "18B.1" if hits > 0 else "18B.2"
	# Az barutla vurana "Bedeli: surda çatlak" yazılmaz
	Siege.record(18, _photo, "SIEGE_NOTE_18B_3" if hits > 0 and cracks == 0 else "SIEGE_NOTE_18B_%s" % _outcome.split(".")[1])


func _process(delta: float) -> void:
	_t += delta
	if gun_crew == null:
		return
	if phase in ["acilis", "barut", "drill", "sonuc", "karsi", "foto"] and not player.frozen:
		_surdan_dustu(delta)
	if gun_crew._aiming and not _suruyor:      # kundak da namluyla döner
		gun.rotation.y = deg_to_rad(gun_crew.yaw)
	var dolum: bool = drill.active and gun_crew.state in ["powder", "wad", "ball", "ram"]
	if _kati.disabled == dolum:
		var yp := gun.to_local(player.global_position)
		if not dolum or absf(yp.x) > 0.8 or absf(yp.z - 0.2) > 1.35:
			_kati.set_deferred("disabled", not dolum)
	_takoz_yerles()
	# Namluya sürme yazısı yalnız namluya bakınca çıkar (yerdeki güllelere bakarken de çıkıyordu)
	if not GameState.autotest:
		gun_crew.load_radius = 2.4 if gun_crew.carrying == "" or _namluya_bakiyor() else 0.0
	# Eldeki kese seçilen barut kadar; topun yanındaki güllelerden biri eksilir
	if gun_crew.carrying in ["powder", "wad"] and is_instance_valid(gun_crew._held) and not gun_crew._held.has_meta("olcu"):
		_ele_yerles(gun_crew._held)
	if gun_crew.carrying == "ball" and is_instance_valid(gun_crew._held) and not gun_crew._held.has_meta("yigindan"):
		gun_crew._held.set_meta("yigindan", true)
		if not _gulleler.is_empty():
			(_gulleler.pop_back() as Node3D).queue_free()
	if _yaris > 0.0 and drill.active and not gun_crew.state in ["fly", "done"]:
		_yaris -= delta
		if _yaris <= 0.0 and not _yaris_ates:
			_yaris_atesi()
	# Tolga topu doldururken topçu köprüyü gözler, arada dönüp ona bakar (üç atış boyunca kımıldamadan onu seyrediyordu)
	if drill.active and gun_crew.state != "fly" and not gunner.has_meta("stage_walk") and not is_instance_valid(_barut_beden):
		_usta_t -= delta
		if _usta_t <= 0.0:
			var kopruye := gunner.look_target == player
			gunner.look_target = bridge_gun if kopruye else player
			_usta_t = randf_range(4.0, 7.0) if kopruye else randf_range(1.2, 2.2)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(18, _outcome)
	await Siege.show_page(hud, 18)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(18)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW18B_TITLE")
	c.nodes = [
		{"id": "gun", "key": "FLOW18B_GUN", "pos": Vector2(0.5, 0.14)},
		{"id": "18B.1", "key": "FLOW_18B_1", "pos": Vector2(0.3, 0.38), "outcome": true},
		{"id": "18B.2", "key": "FLOW_18B_2", "pos": Vector2(0.7, 0.38), "outcome": true},
	]
	c.edges = [["gun", "18B.1"], ["gun", "18B.2"]]
	c.taken["gun"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH18B_STATS") % [hits, SHOTS, cracks, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "18B.1", "miss": "18B.2"}.get(v, "18B.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("18", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=18b variant=%s outcome=%s hits=%d cracks=%d" % ["PASS" if ok else "FAIL", v, _outcome, hits, cracks])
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
	_top_koy(0.0, 0.0)
	player.global_position = gun.position + Vector3(0.0, 0.05, 1.7)
	await get_tree().create_timer(0.8, false).timeout
	player.face(bridge_gun.global_position + Vector3(0, 1.0, 0))
	drill.start(0.0, 0.18)
	drill.step = 4
	await _shot_png("c18b_01_aim.png")
	drill.stop()
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = gun.global_position + Vector3(3.0, 1.6, 2.5)
	cv.look_at(bridge_gun.global_position + Vector3(0, 1.0, 6.0), Vector3.UP)
	cv.fov = 50.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c18b_cover.png")
	get_tree().quit()
