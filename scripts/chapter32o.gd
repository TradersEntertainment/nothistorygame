extends Node3D

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const SiperSure := preload("res://scripts/level/siper_sure.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const TuncCatlak := preload("res://scripts/level/tunc_catlak.gd")
const SozSirasi := preload("res://scripts/npc/soz_sirasi.gd")
const IsiIbresi := preload("res://scripts/ui/isi_ibresi.gd")
const Yoldas := preload("res://scripts/npc/yoldas.gd")
const YolAc := preload("res://scripts/npc/yol_ac.gd")
## Bölüm 32 (yalnız Osmanlı tarafı) — Son Gün (Tolga · 28 Mayıs 1453, Lykos vadisi, hendeğin önü). docs/OTTOMAN_STORY.md §4.
##
## Meclisten (25) sonraki gün: Sultan 28 Mayıs'ı oruç ve dinlenme günü ilan etti, ama ordu bütün gün hücuma hazırlandı.
## Bölüm 25 ile 26o arasındaki boşluğu oynanır kılar: hazırlık, son bombardıman, ışıklar ve sükût.
##   0. Şafak: tellal hücumu ilan eder (yürürken).
##   1. Hendek: yığından çalı demeti al, hendeğe at; iki demette bir sepet toprak. Surdan ok yaylımı: mantonun arkasına.
##   2. Usta Mahmud: merdivene basamak çak (işaret ortadayken E), sonra mantoyu hendeğin kıyısına it (E basılı).
##   3. Topçubaşı Ali'nin bataryası: üç atış gedikteki barikata (GunDrill + CannonCrew), aralarda namluyu soğut.
##   4. Akşam: iftar, meşaleyle hattın ateşlerini yak; Sultan ateşlerin önünden geçer (tespit karesi); "Sükût!";
##      Hasan'ın ateşi: üç seçenek (26o'nun ilk Hasan repliği buna göre).
##   32O.1 Hendek doldu, barikat yarıldı · 32O.2 Hendek yarım kaldı, gece azaplar bitirdi
##   Bölüm 20o'da büyük top iki kez çatladıysa Ali onu anar: o gün susar (gun_cracks); şeritliyse şeridiyle konuşur.
##   17o'da Koco'nun fustasını Tolga'nın güllesi vurduysa (siege_gun_hit) Ali onu nişancı diye karşılar: dolumu yamaklar
##   yapar, Tolga yalnız nişan alır (isabet eşiği herkesle aynı). 10B'de Urban'ın topuna ad konduysa Ali o adı sorar.
##   Dallanma v3: dün geceki meclisin (25) izi. Meclisi sonuna kadar dinleyen yamağı (25.1) Kadri korur: yamağı ilk demeti
##   hendeğe atmıştır (beşi kalır). Nöbetçiye iki kez yakalanan (25.2) azar işitir, demetlerin hepsi kendisinindir.
##   --autotest[=late|cracked|gunner|named|council_ok|council_bad]   (varsayılan: 32O.1; =late: dört demette durur, toplar ıskalar;
##   council_ok: 25.1, council_bad: 25.2)

const BUNDLES := 6
## Eski setin (LandWalls) ova sayıları. Yeni sette (TAŞIMA-6) bölümün bütün işi hendeğin önünde: ovadaki her şey
## SurSet.ova_ofs ile yeni ovaya iner (22o kalıbı; aralarındaki mesafeler AYNI). Hendeğin içine düşenler (atılan demet,
## Rum ateşi) eski hendekteki oranlarıyla yeni hendeğe (20 × 6) konur. Süreler (DITCH_TIME, yaylım) aynı.
const PILE_E := Vector3(-9.0, 0.0, 54.0)
const EARTH_E := Vector3(9.0, 0.0, 54.0)
const EDGE_Z_E := 37.4
const COVERS_E := [Vector3(-5.0, 0.0, 43.0), Vector3(5.0, 0.0, 43.0), Vector3(0.0, 0.0, 49.0)]
## Geri dönüş anahtarı (karar 13): true → eski set; komut satırında --eskisur ya da --eskisur=32o
const ESKI_SUR := false
var sur: SurSet
var O := Vector3.ZERO
var PILE := PILE_E
var EARTH := EARTH_E
var EDGE_Z := EDGE_Z_E
var COVERS: Array = COVERS_E
const VOLLEY_EVERY := 13.0
const VOLLEY_WARN := 2.6          # en kısa ok uyarısı: siper uzaktaysa (yığın, küfe) SiperSure onu uzatır
const SIPER := {"r": 2.6, "arka": true, "en": 1.5, "enaz": VOLLEY_WARN}
const DITCH_TIME := 240.0
const BENCH_E := Vector3(-16.0, 0.0, 66.0)
var BENCH := BENCH_E
const USTA_YERI := Vector3(2.62, 0.0, -0.95)      # tezgâhın öbür yanı, sağ ucu: Tolga'nın önünde durup çakılan basamağı kapatıyordu
const RUNGS := 5            # 6 idi: aynı vuruş gereğinden çok yineleniyordu
const MANTLET_FROM_E := Vector3(14.0, 0.0, 64.0)
const MANTLET_TO_E := Vector3(14.0, 0.0, 41.0)
var MANTLET_FROM := MANTLET_FROM_E
var MANTLET_TO := MANTLET_TO_E
const SHOTS := 3
const COOL_TIME := 2.4
const FIRE_Z_E := 92.0
var FIRE_Z := FIRE_Z_E
const GREEK_TIME := 15.0
const FIRES := 6
const KADRI_POT_E := Vector3(-4.0, 0.0, 99.0)
const HASAN_FIRE_E := Vector3(20.0, 0.0, 101.0)
var KADRI_POT := KADRI_POT_E
var HASAN_FIRE := HASAN_FIRE_E

var walls: LandWalls
var gun: Node3D
var player: Player
var hud: Hud
var sozler: Node                  # oyuncu serbestken akan sözler (SozSirasi)
var _azap_tepki: Node
var drill: GunDrill
var gun_crew: CannonCrew
var cam: TespitCam
var assault: Assault
var herald: Person
var azap: Soldier
var usta: Person
var topcu: Person
var kadri: Person
var hasan: Person
var sultan: Person
var horse: Horse
var mantlet: Node3D
var phase := "intro"
var carrying := ""
var _carry: Node3D
var bundles := 0
## Riskli yol: elinde demet varken yığından ikincisini de yüklenir. Bir sefer kazanır ama yavaşlar; açıkta ok yerse üstteki düşer.
var _cift := false
var cift_say := 0
const CIFT_HIZ := 0.52
var earth := 0
var arrows := 0
var rungs := 0
var bad_rungs := 0
var hits := 0
var _atis := 0                    # atılan gülle (iki isabette batarya susar)
var cracks := 0
var fires_lit := 0
var torch_lit := false
var hasan_choice := ""
var _gun_line := ""               # Ali'nin büyük top repliği (20o'daki çatlaklara göre)
var _marksman := false            # 17o'da fustayı vuran gülle Tolga'nındı: Ali ona nişanı bırakır
var _named_line := false          # 10B'de konan ad anıldı
## Nişancıya verilen fazladan nişan bandı (17o'da fustayı vuran)
var _outcome := ""
var _photo := ""
var _acc := 0.0
var _cool := 0.0
var _volley := VOLLEY_EVERY
var _vwarn := -1.0
var _uyari := VOLLEY_WARN       # bu yaylımın uyarı süresi: demetle yürüyen de sipere yetişir (yığından 3,1 sn sürüyor, uyarı 2,6'ydı)
var _yaylim_bekler := false     # yaylım zamanı geldi, süren satırın bitmesini bekliyor
var _yaylim_son := -9.0         # son yaylımın indiği an (_t)
var yaylim_n := 0               # başlayan ok uyarısı (bot özeti)
var _fire_spots: Array[Node3D] = []
var _fire_lights: Array = []
var _night_env := {}
var sur_er: Node3D                # surdaki canlı savunucular (Garrison.karsi_sur)
var _carriers: Array = []        # [Soldier, demet, hedef] — yan bölük demet taşır
var _pushers: Array = []         # mantoyu iten iki asker
const SIRIK_Y := 1.0             # mantonun itme sırığı
const SIRIK_Z := 0.15
var _fire_bekler := false        # ateş gelmek üzere: süren satır ve açık kart bitsin
var _fire_t := -1.0              # Rum ateşi: hendekte yanan demetler (toprak dökülmezse)
var _fire_node: Node3D
var _fire_at := Vector3.ZERO
var fires_out := 0
var fires_lost := 0
var _hammer: Node3D
var _night_lights := {}
var _t := 0.0


func _ready() -> void:
	GameState.snapshot(32)
	if GameState.autotest and GameState.autotest_variant == "cracked":
		GameState.flags["gun_cracks"] = 2          # 20o'da namlu hiç soğutulmadı
	if GameState.autotest and GameState.autotest_variant == "gunner":
		GameState.flags["siege_gun_hit"] = true    # 17o: fustayı Tolga'nın güllesi vurdu
	if GameState.autotest and GameState.autotest_variant == "named":
		GameState.flags["cannon_name"] = 2         # 10B: 'Sigorta'
	if GameState.autotest and GameState.autotest_variant.begins_with("council"):
		GameState.chapter_outcomes[25] = "25.2" if GameState.autotest_variant == "council_bad" else "25.1"
	hud = Hud.new()
	add_child(hud)
	sozler = SozSirasi.kur(hud)
	sozler.dur = _soz_dursun
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	sur = SurSet.sec("32o", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 0.5           # gedik önü dolgusu önceki haftalarda yarıya dek doldu (26o'da tam)
		walls = ss
		O = sur.ova_ofs()
		PILE = PILE_E + O
		EARTH = EARTH_E + O
		EDGE_Z = sur.hendek_z1() + (EDGE_Z_E - 36.0)
		COVERS = COVERS_E.map(func(c: Vector3) -> Vector3: return c + O)
		BENCH = BENCH_E + O
		MANTLET_FROM = MANTLET_FROM_E + O
		MANTLET_TO = MANTLET_TO_E + O
		FIRE_Z = FIRE_Z_E + O.z
		KADRI_POT = KADRI_POT_E + O
		HASAN_FIRE = HASAN_FIRE_E + O
	add_child(walls)
	# Kuşatma sürerken şehir ve surlar arası Bizans'ın: oyuncu gedikten ya da açık bir kapıdan içeri girerse savunucular
	# yakalayıp dışarı atar (Trespass)
	Trespass.attach(self, player, hud)
	_save_night()
	walls.make_day()
	get_tree().create_timer(0.3).timeout.connect(func() -> void: load("res://scripts/level/savas_alani.gd").pus_ac(walls))
	walls.field.bombard = true
	walls.set_repair(LandWalls.STAGES - 2)       # gedikte gece örülmüş barikat
	gun = walls.build_great_gun()
	if not sur.eski_mi:      # hendeğin dolgusu ve kıyısı ova toprağıyla (düz gri plaka gibi duruyordu; 22 ve 26 ile aynı)
		load("res://scripts/level/savas_alani.gd").hendek.call_deferred(walls)
	drill = GunDrill.new()
	hud.add_child(drill)
	drill.fired.connect(func(a: float): _acc = a)
	_setup_gun_crew()
	_build_field()
	_build_people()
	_build_camp()
	_top_basi()
	set_meta("at_isit", HayvanModel.isit("at_sultan", Horse.H))      # Sultan akşam atıyla gelir: model oyun ortasında kurulurken takılmasın
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		if _yuru_on():
			_yuru_surucu()
		_run()


## LandWalls gece kurulur; gündüze geçmeden önce gecenin ayarları saklanır (akşam geri dönülür)
func _save_night() -> void:
	if walls.env == null:
		return
	var e := walls.env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	_night_env = {"top": sm.sky_top_color, "hor": sm.sky_horizon_color, "gh": sm.ground_horizon_color,
		"amb": e.ambient_light_color, "amb_e": e.ambient_light_energy, "fog": e.fog_light_color, "fog_d": e.fog_density,
		"moon_c": walls.moon.light_color, "moon_e": walls.moon.light_energy, "moon_r": walls.moon.rotation_degrees}
	for l in walls.lights:
		if l is OmniLight3D:
			_night_lights[l] = (l as OmniLight3D).light_energy


func _make_night(t: float) -> void:
	if _night_env.is_empty():
		return
	var e := walls.env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = _night_env["top"]
	Look.refresh(walls.env)      # gündüzün pozlaması, doygunluğu ve ton eğrisi gecede kalmasın (sonra bölümün gece değerleri)
	var tw := create_tween().set_parallel()
	tw.tween_property(sm, "sky_top_color", _night_env["top"], t)
	tw.tween_property(sm, "sky_horizon_color", _night_env["hor"], t)
	tw.tween_property(sm, "ground_horizon_color", _night_env["gh"], t)
	tw.tween_property(e, "ambient_light_color", _night_env["amb"], t)
	tw.tween_property(e, "ambient_light_energy", _night_env["amb_e"], t)
	tw.tween_property(e, "fog_light_color", _night_env["fog"], t)
	tw.tween_property(e, "fog_density", _night_env["fog_d"], t)
	tw.tween_property(walls.moon, "light_color", _night_env["moon_c"], t)
	tw.tween_property(walls.moon, "light_energy", _night_env["moon_e"], t)
	tw.tween_property(walls.moon, "rotation_degrees", _night_env["moon_r"], t)
	for l in _night_lights:
		if is_instance_valid(l):
			tw.tween_property(l, "light_energy", _night_lights[l], t)
	walls.field.set_mode("night")


# ================================================================ yerleşim

## Eski hendeğin (z 20–36, dip −2,9) bir noktasını yeni hendekte aynı orana taşır; y: dipten yükseklik
func _hendek_p(x: float, z_eski: float, ust: float) -> Vector3:
	if sur.eski_mi:
		return Vector3(x, -2.9 + ust, z_eski)
	# Gediğin önünde setin yarı dolu dolgusu (x 0 ± 5, şevi hendeğin dibine iner): oraya düşen demet dolgunun üstünde kalır
	# (dibe konunca toprağın içinde kalıyordu). Zemin aşağı ışınla; ışın yoksa hendeğin dibi.
	var z := sur.hendek_z((z_eski - 20.0) / 16.0)
	var y := sur.hendek_dip_y()
	if is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, sur.ova_y() + 2.0, z), Vector3(x, y - 1.0, z))
		q.collision_mask = 1
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty() and not ((h["collider"] as Node).get_parent() is Person or (h["collider"] as Node).get_parent() is Soldier):
			y = (h["position"] as Vector3).y
	return Vector3(x, y + ust, z)


func _gedik() -> Vector3:
	return LandWalls.BREACH if sur.eski_mi else sur.gedik()


func _sur_ust_y() -> float:
	return LandWalls.OUTER_H if sur.eski_mi else sur.dis_yol_y()


func _sur_dis_z() -> float:
	return LandWalls.OUTER_Z1 if sur.eski_mi else sur.dis_sur_z1()


func _build_field() -> void:
	load("res://scripts/level/savas_alani.gd").siper_onu.call_deferred(self, O)      # Hasan'ın ateşinden hendeğe giden yolun iki yanı
	# Ova (hendekten ordugâha) yürünür; sınırlar görünmez
	var pad := Props.solid(self, Vector3(84, 1.2, 76), Vector3(0, -0.6, 74.0) + O, Color("3a3e2a"))
	pad.get_child(0).visible = false
	# Yalnız hendeğin kenarı; yanlar ve arka açık: ötesi dünyanın ovası (WorldWalk)
	var kiyi := Vector2(-42.0, 42.0) if sur.eski_mi else sur.kiyi_x()      # kesimin iki ucuna dek: yanından dolaşan hendeğe düşüyordu (22o)
	for spec in [[Vector3(kiyi.y - kiyi.x, 6, 0.4), Vector3((kiyi.x + kiyi.y) * 0.5, 3, 36.4) + O]]:
		var b := Props.solid(self, spec[0], spec[1], Color.WHITE)
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
		b.set_meta("ball_through", true)
		if spec[1].z == 109.0:
			_back_bar = b
	Scenery.ground_detail(self, Rect2(-38.0, 37.0 + O.z, 76.0, 70.0), 520, func(_x: float, _z: float) -> float: return O.y, Color("3a4a2a"), 3201)
	# Çalı demeti yığını ve toprak sepetleri
	var rng := RandomNumberGenerator.new()
	rng.seed = 3202
	# ASCI 44: demet yığını altıgen kütüktü; üst üste istiflenmiş gerçek çalı demetleri (dört sıra: 5, 4, 3, 2)
	for sr in 4:
		for k in 5 - sr:
			_demet(self, PILE + Vector3(rng.randf_range(-0.16, 0.16), 0.27 + sr * 0.43, (k - (4 - sr) * 0.5) * 0.56), Vector3(0, rng.randf_range(-5, 5), 90),
				0.3, rng.randf_range(1.75, 2.0), Color("6a5636").darkened(rng.randf_range(0.0, 0.25)))
	Props.interactable(self, "pile", Vector3(3.6, 1.8, 2.6), PILE + Vector3(0, 0.9, 0))
	for i in 5:
		var p := EARTH + Vector3(-1.6 + i * 0.8, 0.0, (i % 2) * 0.6)
		Mutfak.toprak_kufe(self, p + Vector3(0, -0.02, 0), Vector3(0.62, 0.5, 0.62), i * 50.0, Color("5a4630"), 11 + i)
	Props.interactable(self, "earth", Vector3(4.0, 1.6, 2.0), EARTH + Vector3(0, 0.8, 0))
	# Hendek kıyısı: buraya atılır
	Props.interactable(self, "edge", Vector3(26.0, 1.8, 1.6), Vector3(0, O.y + 0.9, EDGE_Z))
	# Döküm yerinin işaretleri: yontma kazık, tepesine düğümlenmiş kırmızı bez, dibinde sıkıştırma taşı ("demeti bu kazıkların
	# arasından at"). Eskiden dört köşe kırmızı çubuklardı, ne oldukları anlaşılmıyordu
	for i in 5:
		_isaret(Vector3(-12.0 + i * 6.0, O.y, EDGE_Z + 0.4), 1.25, Color("a3242b"), 40 + i)
	# Mantolar (tekerlekli ahşap perde): ok yaylımında arkasına geçilir
	for c: Vector3 in COVERS:
		_mantlet(c)
	mantlet = _mantlet(MANTLET_FROM)
	Props.interactable(mantlet, "mantlet", Vector3(3.0, 2.0, 2.4), Vector3(0, 1.0, 1.2))
	for sx: float in [-1.9, 1.9]:
		_isaret(MANTLET_TO + Vector3(sx, 0, 0), 1.5, Color("ddd2b8"), 50 + int(sx))      # mantonun duracağı yer: iki beyaz bezli kazık
	# Usta Mahmud'un tezgâhı: sehpalar üstünde yarım merdiven, kalas ve çivi sandığı
	var sehpa: Array = []
	for sx: float in [-1.6, 1.6]:
		Mutfak.kati(self, Vector3(0.12, 0.8, 1.0), BENCH + Vector3(sx, 0.4, 0))
		for sz: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				sehpa.append([BENCH + Vector3(sx + sy * 0.24, -0.04, sz * 0.46), BENCH + Vector3(sx - sy * 0.03, 0.8, sz * 0.38), 0.036])
		sehpa.append([BENCH + Vector3(sx, 0.765, -0.56), BENCH + Vector3(sx, 0.765, 0.56), 0.05])
	Mutfak.direkler(self, sehpa, Color("5e452e"), 32)
	var lad := Node3D.new()
	lad.position = BENCH + Vector3(0, 0.85, 0)
	add_child(lad)
	Mutfak.direkler(lad, [[Vector3(-2.55, 0, -0.35), Vector3(2.55, 0, -0.35), 0.052], [Vector3(-2.5, 0, 0.35), Vector3(2.6, 0, 0.35), 0.05]], Color("6a4a2c"), 47)
	_rung_root = lad
	Props.interactable(self, "bench", Vector3(5.0, 1.6, 2.4), BENCH + Vector3(0, 0.8, 0))
	var kl: Array = []
	for i in 14:
		kl.append([Mutfak.kalas_xf(Vector3(rng.randf_range(4.6, 5.8), 0.055, 0.21), BENCH + Vector3(-4.7 + rng.randf_range(-0.2, 0.2), 0.05 + (i / 4) * 0.062, -0.42 + (i % 4) * 0.25 + (i / 4) * 0.05),
			Vector3(0, rng.randf_range(-3.5, 3.5), 0)), Color("7a5a3a").darkened(rng.randf() * 0.2)])
	Mutfak.kalaslar(self, kl)
	# Tezgâhın çevresi: talaş ve yonga, bitmiş iki merdiven, çivi küfesi, su testisi
	Kit.leke(self, BENCH + Vector3(0.1, 0.012, 0.1), Vector2(6.4, 3.6), Color(0.70, 0.56, 0.36, 0.5), 8.0)
	Nature.ground_detail(self, Rect2(BENCH.x - 2.9, BENCH.z - 1.5, 5.8, 3.0), "chips", 2.4, 3207, func(_x: float, _z: float) -> float: return O.y)
	for k in 2:
		var bm: Array = []
		var mk := Node3D.new()      # her merdiven ayrı: usta "dört kişi bir merdiven" deyince üstteki kıyıya taşınır
		mk.name = "BitmisMerdiven%d" % k
		mk.position = BENCH + Vector3(3.75 + k * 0.16, 0.05 + k * 0.1, 0.3 + k * 0.24)
		add_child(mk)
		_bitmis = mk
		var mo := Vector3.ZERO
		for sx: float in [-0.35, 0.35]:
			bm.append([mo + Vector3(sx, 0, -2.6), mo + Vector3(sx * 0.94, 0.01, 2.6), 0.048])
		for j in 12:
			bm.append([mo + Vector3(-0.43, 0.015, -2.35 + j * 0.425), mo + Vector3(0.43, 0.02, -2.34 + j * 0.425), 0.026])
		Mutfak.direkler(mk, bm, Color("76552f"), 49 + k)
	Mutfak.esya(self, "esya_sepet", BENCH + Vector3(2.35, 0, 0.75), Vector3(0.42, 0.36, 0.42), 20.0)
	Moloz.dolgu(self, BENCH + Vector3(2.35, 0.17, 0.75), 0.17, 0.04, Color("3c3a38"), 14, 5)
	Mutfak.esya(self, "esya/el/esya_testi", BENCH + Vector3(-2.3, 0, 1.0), Vector3(0.26, 0.42, 0.26), 60.0)
	# Hendekte daha önce atılmış demetler (görüntü): az ve dağınık
	for i in 10:
		_demet(self, _hendek_p(rng.randf_range(-24, 24), rng.randf_range(22.0, 34.0), 0.25), Vector3(0, rng.randf_range(-40, 40), 90), 0.3, 1.8, Color("5a4630"))
	# Sancaklı ordu, bataryalar, surda savunanlar (hücum yarın: koşan dalga ve merdiven yok)
	assault = Assault.new()
	assault.sur = null if sur.eski_mi else sur
	assault.keep = Rect2(-40.0, 36.4 + O.z, 80.0, 72.6)
	add_child(assault)
	assault.build_calm()
	# Yeni sette dış surun dişleri insan boyu: yolun iç yanındaki savunanlar ovadan görünmez (22o'nun kalıbı: "dense")
	# 26 Aralık: gediğin iki yanı canlı (okçu, taşçı, mızraklı); yaylımın okları onların elinden çıkar
	sur_er = Garrison.karsi_sur(self, sur, player, {"tohum": 3210, "atis": false, "pay": 0.2, "hasar": 5.0})
	assault.atanlar = sur_er.okcu_yerleri()


var _rung_root: Node3D
var _back_bar: Node3D      # ovanın arka sınırı: topun güllesinin yolunda, batarya fazında kalkar


## İşaret kazığı: baltayla sivriltilmiş kazık, tepesinde düğümlü bez şerit (iki uçlu, rüzgârda savruk), dibinde iki üç taş.
func _isaret(p: Vector3, boy: float, renk: Color, tohum: int) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = tohum
	var n := Node3D.new()
	n.name = "IsaretKazigi"
	add_child(n)
	n.position = p
	n.rotation = Vector3(rr.randf_range(-0.07, 0.07), rr.randf() * TAU, rr.randf_range(-0.07, 0.07))
	Mutfak.direkler(n, [[Vector3(0, -0.15, 0), Vector3(0, boy, 0), 0.038]], Color("6e5236"), tohum)
	Stage.rope_wrap(n, Vector3.ZERO, 0.042, boy - 0.2, boy - 0.13, 2.0, 0.011, renk.darkened(0.25))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for u in 2:
		var uz := rr.randf_range(0.42, 0.6)
		var en := rr.randf_range(0.09, 0.13)
		var yon := Vector3(0.75, 0, -0.35 + 0.9 * u).normalized()
		var yan := Vector3(0, 1, 0)
		var taban := Vector3(0, boy - 0.165, 0) + yon * 0.03
		for k in 7:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var f := float(k + q.x) / 7.0
				var e := en * (0.35 + 0.65 * smoothstep(0.0, 0.35, f)) * (1.0 if q.y == 0 or f < 0.95 else 0.7)
				var o := taban + yon * uz * f * (0.55 + 0.12 * u) - Vector3(0, uz * (0.35 * f + 0.5 * f * f), 0)
				o += yon.cross(yan) * sin(f * 7.0 + u * 1.7) * 0.035 * f
				st.set_color(renk.darkened(0.12 * absf(sin(f * 7.0 + u))))
				st.set_uv(Vector2(0.2 + f * 0.5, 0.3 + q.y * 0.12))
				st.add_vertex(o + (yan * 0.75 + yon * 0.45).normalized() * e * (float(q.y) - 0.5))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Bez"
	mi.mesh = st.commit()
	mi.material_override = Mutfak.bez_mat(false)
	n.add_child(mi)
	var ts: Array = []
	for k in 3:
		var a := k * 2.1 + rr.randf()
		ts.append([Vector3(cos(a) * 0.11, 0.02, sin(a) * 0.11), rr.randf_range(0.09, 0.14), false])
	Moloz.serp(n, ts, rr, "KazikTasi")


## Çalı demeti (fascine): ekseni boyunca bağlanmış dokuz ince dal (boyları ve tonları farklı, uçları düzensiz), iki ip bağı.
## Kök düğüm pos'ta, rot (derece) ile döner; dalların ekseni kökün y'si (Props.cyl gibi). Kutu değil.
func _demet(parent: Node3D, pos: Vector3, rot: Vector3, r: float, boy: float, col: Color) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	n.rotation_degrees = rot
	var rr := RandomNumberGenerator.new()
	rr.seed = 3207 + _demet_n
	_demet_n += 1
	for i in 9:
		var a := TAU * float(i) / 8.0
		var o := Vector2.ZERO if i == 8 else Vector2(cos(a), sin(a)) * r * 0.6
		var L := boy * rr.randf_range(0.9, 1.06)
		Props.cyl(n, r * 0.34, L, Vector3(o.x, rr.randf_range(-0.06, 0.06) * boy, o.y), col.darkened(rr.randf_range(0.0, 0.3)).lightened(rr.randf_range(0.0, 0.08)),
			Vector3(rr.randf_range(-3.0, 3.0), 0, rr.randf_range(-3.0, 3.0)), 6, r * rr.randf_range(0.22, 0.3))
	for y: float in [-0.3, 0.3]:
		Props.cyl(n, r * 1.02, 0.06, Vector3(0, y * boy, 0), Color("8a7a50"), Vector3.ZERO, 10)
	EsyaModel.k38_el(n, "cali_demeti", Transform3D(Basis.from_scale(Vector3(r / 0.21, boy / 1.37, r / 0.21)), Vector3.ZERO))      # G38: eğri dallı, söğüt bağlı demet
	return n

var _demet_n := 0


func _mantlet(at: Vector3) -> Node3D:
	var m := Node3D.new()
	m.position = at
	add_child(m)
	# perde: dikine kalaslar (boyları ve tonları farklı, araları ince yarık; 36b'nin mantosu gibi). Eskiden tek düz levhaydı:
	# arkasına sığınınca kameranın dibinde koca bir kutu okunuyordu (TAŞIMA-7, 32o an_04). Çarpışma aynı kutu, görünmez.
	var sv := Props.solid(m, Vector3(2.4, 2.0, 0.14), Vector3(0, 1.25, 0), Color.WHITE)
	sv.get_child(0).visible = false
	Mutfak.manto(m, 2.4, 2.0, false, int(absf(at.x)))
	# G38: itme sırığı, perdenin ardında; uçları iki yandan taşar. İki asker mantonun dışında duruyor, havayı itiyordu
	Mutfak.direkler(m, [[Vector3(-2.1, SIRIK_Y, SIRIK_Z), Vector3(2.1, SIRIK_Y, SIRIK_Z), 0.045]], Color("6a4a2c"), 9)
	return m


var _marangoz: Array[Soldier] = []
var _bitmis: Node3D               # tezgâhın yanındaki yığının üstteki merdiveni


func _build_people() -> void:
	herald = Person.new({"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true, "skin": Color("d9a07a")})
	herald.set_meta("spk", "SPK_HERALD")
	herald.position = Vector3(-22.0, 0, 60.0) + O
	add_child(herald)
	azap = Soldier.new(Color("b3262d"), "stand", "azap")
	azap.set_meta("spk", "SPK_AZAP")
	azap.position = Vector3(2.0, 0, 46.0) + O
	azap.rotation.y = PI
	add_child(azap)
	_azap_tepki = DostTepki.tak(azap, player, {})      # oklar yağarken dimdik duruyordu
	usta = Person.new({"coat": Color("6a5a3a"), "pants": Color("3a3028"), "hat": "turban", "beard": true, "mustache": true,
		"hair": Color("5a5a5a"), "apron": Color("8a7050"), "skin": Color("d9a07a")})
	usta.set_meta("spk", "SPK_USTA")
	usta.position = BENCH + USTA_YERI
	add_child(usta)
	usta.look_target = player
	topcu = Person.new({"coat": Color("6a4a2c"), "pants": Color("3a2a1e"), "hat": "bork", "mustache": true, "beard": true,
		"apron": Color("3a2a1a"), "skin": Color("c89070")})
	topcu.set_meta("spk", "SPK_TOPCU")
	topcu.position = gun.position + Vector3(4.8, 0, 4.4)
	add_child(topcu)
	topcu.look_target = player
	# Yan bölük: demet taşıyıp hendeğe atan azaplar (yürür, demet sırtında)
	for i in 4:
		var c := Soldier.new([Color("b3262d"), Color("8a6a4a"), Color("6a4a3a"), Color("b3262d")][i], "stand", "azap")
		var x: float = [-22.0, -17.0, 17.0, 22.0][i]
		c.position = Vector3(x, 0, 52.0 - i * 3.0) + O
		add_child(c)
		var b := _demet(c, Vector3(0, 1.45, -0.1), Vector3(0, 90, 90), 0.28, 1.5, Color("6a5636"))
		_carriers.append([c, b, Vector3(x, O.y, EDGE_Z + 1.2), DostTepki.tak(c, player, {"izle": false, "vurulabilir": i % 2 == 1})])
	for k in 2:
		var ps := Soldier.new(Color("8a6a4a"), "push", "turban" if k == 0 else "bork")
		add_child(ps)
		ps.visible = false
		_pushers.append(ps)
	for i in 3:
		var s := Soldier.new([Color("8a6a4a"), Color("6a4a3a"), Color("2f5fa8")][i], "stand", ["turban", "bork", "turban"][i])
		s.position = BENCH + Vector3(-1.35 + i * 1.4, 0, -1.08 - 0.05 * (i % 2))
		if i == 1:
			s.set_meta("spk", "SPK_SOLDIER")      # "Kâtip! Kule gecesinde merdiveni tutan sendin" diyen marangoz
		add_child(s)
		# Ellerinde çekiç, tezgâhtaki sırığa vururlar (Soldier'da set_activity yok: elleri belinde dikiliyorlardı)
		s.give_tool("hammer", CEKIC)
		_marangoz.append(s)


func _build_camp() -> void:
	# Akşam yakılacak ateş yerleri: kütük yığını (sönük)
	for i in FIRES:
		var p := Vector3(-25.0 + i * 10.0, O.y, FIRE_Z + (i % 2) * 2.0)
		var n := Node3D.new()
		n.position = p
		add_child(n)
		# Sönük ocak: çatılmış yarma odun, altında kırık çalı, çevresinde ocak taşları (dört düz çubuk üst üsteydi)
		var od: Array = []
		for k in 7:
			var a := k * TAU / 7.0 + 0.3 * sin(k * 3.1 + i)
			od.append([Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), Vector3(cos(a + 2.7) * 0.07, 0.5 + 0.08 * sin(k * 2.0), sin(a + 2.7) * 0.07), 0.05 + 0.012 * (k % 3)])
		for k in 5:
			var a := k * 1.3 + i
			od.append([Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3), Vector3(-cos(a) * 0.24, 0.12, -sin(a) * 0.24), 0.018])
		Mutfak.direkler(n, od, Color("5a4129"), 60 + i)
		Mutfak.ocak_taslari(n, 0.62, 10, 70 + i)
		Props.interactable(n, "fire_%d" % i, Vector3(1.8, 1.4, 1.8), Vector3(0, 0.7, 0))
		_fire_spots.append(n)
	# Öteki bölümlerdeki Kadri'nin kendisi: aşçı başlığı, önlük, yüzü (portredeki görünüşle aynı)
	kadri = Person.new(PortraitLooks.LOOKS["SPK_KADRI"].duplicate())
	kadri.set_meta("spk", "SPK_KADRI")
	kadri.position = KADRI_POT + Vector3(1.2, 0, 0.4)
	add_child(kadri)
	kadri.look_target = player
	if Mutfak.kazan(self, KADRI_POT, 1.15, 20.0, {"ates": false, "ayak": 0.34}) == null:
		Props.cyl(self, 0.6, 0.7, KADRI_POT + Vector3(0, 0.55, 0), Color("2e2c2a"), Vector3.ZERO, 12, 0.7)
	_fire_lights.append(Night.campfire(self, KADRI_POT, 0.8))
	Props.interactable(self, "kadri", Vector3(2.4, 2.0, 2.4), KADRI_POT + Vector3(0, 1.0, 0))
	hasan = Person.new({"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("d9a07a")})
	hasan.set_meta("spk", "SPK_HASAN")
	hasan.position = HASAN_FIRE + Vector3(-1.3, 0, 0.6)
	hasan.visible = false
	add_child(hasan)
	hasan.look_target = player
	Props.interactable(hasan, "hasan", Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH32O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH32O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.global_position = Vector3(-14.0, 0.05, 72.0) + O
	player.face(Vector3(0, 4.0, 15.0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	# Kadri açılışta Tolga'nın yanında, sura bakan tarafta durur (kazanı 29 m geride, konuşan görünmüyordu);
	# konuşma bitince kazanına döner
	var pot_spot := kadri.position
	kadri.position = Vector3(-12.6, 0.0, 70.4) + O
	kadri.look_target = player
	await hud.fade_to(0.0, 1.0)
	# Nihat'ın sözü de yürürken dinlenir (13 sn donuk bekleniyordu); tellal ve Kadri onun hemen ardından
	sozler.ekle([["SPK_NIHAT", "D32O_N_01"], ["SPK_HERALD", "D32O_TL_01"]], {"one": 5})
	_acilis_soz(pot_spot)
	await _herald()
	await _ditch()
	await _ladders()
	if _yuru_on():
		_yuru_bitir()
		return
	await _guns()
	await _evening()
	await _silence()
	await _end_chapter()


## Dallanma v3: 25'in izi. Kadri dün gece otağın arkasında olanı bilir (yamak onun yamağıdır). 25.1: nöbetçiler aradı
## ama bulamadı, Kadri korur ve kendi yamağına ilk demeti attırır. 25.2: nöbetçi Tolga'yı iki kez mutfağa yolladı.
var council_help := false
var _council_said := ""

func _council_memory() -> Array:
	var o := String(GameState.chapter_outcomes.get(25, ""))
	if o == "":
		return []
	if o == "25.1":
		council_help = true
		_council_said = "ok"
		return [["SPK_KADRI", "D32O_K_25_OK"], ["SPK_TOLGA", "D32O_T_25_OK"]]
	_council_said = "bad"
	return [["SPK_KADRI", "D32O_K_25_BAD"], ["SPK_TOLGA", "D32O_T_25_BAD"]]


## Açılış sözleri oyuncu yürürken akar (açılışta 25-45 sn donuk duruyordu): önce tellal bağırır, Kadri yanında yürürken emri söyler.
## Oyuncu azaba varınca azabın sözü öne geçer (iş tarifi üçüncü demette geliyordu); Kadri'nin dün geceye dair sözü ondan sonra,
## arkadaki mantonun ardında söylenir, sonra kazanına döner.
func _acilis_soz(pot_spot: Vector3) -> void:
	var y: Node = Yoldas.yaninda(kadri, player, {"yan": 1.25})
	var eski := _council_memory()
	_kadri_siper(y, pot_spot if eski.is_empty() else (COVERS[2] as Vector3) + Vector3(1.0, 0, 1.6))
	if not eski.is_empty():
		await sozler.ekle(eski, {"one": 1, "konusan": kadri, "menzil": 18.0})
		Walker.go(kadri, pot_spot)
		kadri.look_target = player


func _kadri_siper(y: Node, yer: Vector3) -> void:
	await sozler.ekle([["SPK_KADRI", "D32O_K_01"]], {"one": 4})
	if is_instance_valid(y):
		y.dur()
	Walker.go(kadri, yer)
	kadri.look_target = player


## Sakin söz bekler: Rum ateşi yanarken, ok yaylımı gelirken ve hemen ardından ("Geçti", "Ah!" duyulsun); Ali'nin isabet sözü
## barikat dağılırken söylensin diye gülle havadayken de
func _soz_dursun() -> bool:
	if int(hud.get("_zincir_beklenen")) > 0:      # ana sahnenin sözü ("İsabet!") süren satırdan hemen sonra: sıradaki araya girmez
		return true
	match phase:
		"ditch":
			return _fire_bekler or _fire_t >= 0.0 or _yaylim_bekler or _vwarn >= 0.0 or _t - _yaylim_son < 4.0
		"drill":
			return gun_crew != null and (gun_crew.state in ["fly", "done"] or not drill.active)
		"mantlet":      # yolun yarısındaki yaylım: azabın "Yaylım!" bağırışı uzun bir sözün altında kalıp düşüyordu
			return _manto_yayli < 0.0 and _manto_pay() > 0.28 or _manto_yayli >= 0.0 and _t - _manto_yayli < 3.0
	return false


var _manto_yayli := -1.0          # mantoya yaylımın geldiği an (_t); -1: daha gelmedi

## Manto yolun ne kadarını aldı (0..1)
func _manto_pay() -> float:
	return inverse_lerp(MANTLET_FROM.z, MANTLET_TO.z, mantlet.global_position.z)


func _tellal_yuru() -> void:
	var tw := herald.create_tween()
	tw.tween_property(herald, "position:x", 22.0, 22.0)
	tw.tween_callback(func():
		if herald.rig:
			herald.rig.activity = "")      # hattın ucunda durur (yerinde yürüyordu)
	herald.rotation.y = PI * 0.5
	if herald.rig:
		herald.rig.activity = "walk"


## 0. Tellal: Tolga azaba yürürken tellal hattın önünden geçer ve bağırır (yürüyüş durmaz)
func _herald() -> void:
	phase = "herald"
	player.frozen = false
	hud.set_objective(tr("UI_OBJ32O_WALK"), azap.global_position + Vector3(0, 2.0, 0))
	_tellal_yuru()      # hedef "tellalın ardından" diyor: tellal, Kadri susana dek yerinde duruyordu
	while player.global_position.distance_to(azap.global_position) > 3.2:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if GameState.autotest and not _yuru_on() and sozler.bos():
			player.global_position = azap.global_position + Vector3(0, 0.05, 2.4)
	# Azabın sözü iş başlarken akar, bekleyen açılış sözlerinin önüne geçer; ilk demetler konuşurken taşınır
	var l: Array = []
	# Blakherna'yı hatırlayan azap: sırtında taşındıysa (30O.1) teşekkür, kâtip yerde kalıp esir düştüyse (30O.2) şaşkınlık
	match Siege.outcome(30):
		"30O.1":
			l.append(["SPK_AZAP", "D32O_AZ_01"])
		"30O.2":
			l.append(["SPK_AZAP", "D32O_AZ_01_LOST"])
		_:
			l.append(["SPK_AZAP", "D32O_AZ_01_NEW"])
	l.append(["SPK_AZAP", "D32O_AZ_02"])
	l.append(["SPK_TOLGA", "D32O_T_03"])
	sozler.ekle(l, {"one": 2, "konusan": azap, "menzil": 22.0})


## 1. Hendek: demet ve toprak; ok yaylımında mantonun arkasına
func _ditch() -> void:
	phase = "ditch"
	_volley = 8.0
	sur_er.dostlar(_carriers.map(func(c: Array): return c[0]))
	sur_er.basla()
	if council_help and bundles == 0:
		bundles = 1                  # Kadri'nin yamağı ilk demeti attı (25.1)
		_throw_in("bundle", -4.0)      # yamak atar, oyuncunun eli değil
		sozler.ekle([["SPK_AZAP", "D32O_AZ_25_BUNDLE"]], {"gecerli": func() -> bool: return phase == "ditch"})
	player.frozen = false
	# Hattın ucuna varan tellal işin üstünden bağırır, Tolga ona ve Kadri'nin emrine laf atar
	sozler.ekle([["SPK_HERALD", "D32O_TL_02"], ["SPK_TOLGA", "D32O_T_02"], ["SPK_HERALD", "D32O_TL_03"]], {"one": 1})
	sozler.ekle([["SPK_TOLGA", "D32O_T_01"]])
	Lore.scatter(self, "32o")
	_update_objective()
	var t := 0.0
	var limit := DITCH_TIME
	var late := GameState.autotest_variant == "late"
	while (bundles < BUNDLES or _fire_t >= 0.0 or _fire_bekler) and t < limit:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		if GameState.autotest and not _yuru_on():
			await _bot_ditch(late)
			if late and bundles >= 4:
				t = limit
	while _tasiniyor:
		await get_tree().process_frame
	_drop_carry()
	if _fire_t >= 0.0:
		_greek_fire_end(true)
	_fire_bekler = false
	hud.kart_beklesin = false
	_yaylim_bekler = false
	_vwarn = -1.0
	hud.set_qte("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	# Dolan hendeğin sözü ustanın dersinden sonra gelir (_ladders): sıra boşken 6 sn sürüp dersi düşürüyordu
	if bundles < BUNDLES:
		sozler.ekle([["SPK_AZAP", "D32O_AZ_HALF"]], {"one": 3})


## Bot: demet al → kıyıya at; iki demette bir toprak. Yaylım uyarısında en yakın mantonun arkasına geçer.
func _bot_ditch(late: bool) -> void:
	# Önce siper: Rum ateşi beklenirken dönüp kıyıda, açıkta duruyordu (kusursuz oyunda bir ok yeniyordu)
	if _vwarn >= 0.0:
		var c: Vector3 = COVERS[0]
		player.global_position = c + Vector3(0, 0.05, 1.4)
		return
	if _fire_bekler:
		return
	if carrying == "":
		var need_earth := (bundles > 0 and bundles % 2 == 0 and earth < bundles / 2) or _fire_t >= 0.0
		player.global_position = (EARTH if need_earth else PILE) + Vector3(0, 0.05, -2.0)
		await get_tree().create_timer(0.4, false).timeout
		_on_interact("earth" if need_earth else "pile")
		if GameState.autotest_variant == "cift" and _cift_olur():
			_on_interact("pile")
	else:
		player.global_position = Vector3(randf_range(-8, 8), O.y + 0.05, EDGE_Z + 1.4)
		await get_tree().create_timer(0.4, false).timeout
		_on_interact("edge")
	if late and bundles >= 4:
		return


func _update_objective() -> void:
	match phase:
		"ditch":
			var need_earth := (bundles > 0 and bundles % 2 == 0 and earth < bundles / 2) or _fire_t >= 0.0
			if _vwarn >= 0.0 and not _covered():      # açıktaki oyuncuya en yakın manto işaretlenir (22o ve 26o'daki gibi)
				hud.set_objective(tr("UI_OBJ32O_COVER_M"), SiperSure.en_yakin(player.global_position, COVERS) + Vector3(0, 1.4, 0))
			elif carrying == "earth" and _fire_t >= 0.0:
				hud.set_objective(tr("UI_OBJ32O_FIRE"), _fire_at + Vector3(0, 2.6, 0))
			elif carrying == "bundle" or carrying == "earth":
				hud.set_objective(tr("UI_OBJ32O_DROP") % [bundles, BUNDLES] if carrying == "bundle" else tr("UI_OBJ32O_EARTH"), Vector3(0, O.y + 1.0, EDGE_Z))
			elif need_earth:
				hud.set_objective(tr("UI_OBJ32O_KUFE"), EARTH + Vector3(0, 1.2, 0))
			else:
				hud.set_objective(tr("UI_OBJ32O_BUNDLE") % [bundles, BUNDLES], PILE + Vector3(0, 1.4, 0))
		"rungs":
			hud.set_objective(tr("UI_OBJ32O_RUNG_M") % [rungs, RUNGS], BENCH + Vector3(0, 1.4, 0))
		"mantlet":
			hud.set_objective(GameState.tr_pad("UI_OBJ32O_MANTLET"), mantlet, 2.2)      # manto yürür: işaret onunla gider
		"fires":
			if torch_lit:
				var nxt := _next_fire()
				hud.set_objective(tr("UI_OBJ32O_FIRES") % [fires_lit, FIRES], nxt.global_position + Vector3(0, 1.0, 0) if nxt else Vector3.INF)
			elif fires_lit >= 3:
				# Rüzgâr meşaleyi söndürdü: ne olduğu ve ne yapılacağı söylenir (eski iftar hedefi geri geliyordu)
				hud.set_objective(tr("UI_OBJ32O_RELIGHT"), KADRI_POT + Vector3(0, 1.8, 0))
			else:
				hud.set_objective(tr("UI_OBJ32O_TORCH"), KADRI_POT + Vector3(0, 1.8, 0))


func _covered() -> bool:
	var p := player.global_position
	for c: Vector3 in COVERS:
		if Vector2(p.x - c.x, p.z - c.z).length() < float(SIPER["r"]) and p.z > c.z:
			return true
	if mantlet and Vector2(p.x - mantlet.global_position.x, p.z - mantlet.global_position.z).length() < 2.6 and p.z > mantlet.global_position.z:
		return true
	return false


## Okla yere düşen kâtibi azap sırtına alıp mantonun arkasına taşır ("seni ben taşırım"). Bayrak 31o'ya gider.
## Düşüş (Player.down) 2,5 sn sürer, taşıma ondan uzun: oyuncu taşıma bitene kadar kilitli (yaylım da durur).
var _tasiniyor := false

func _azap_carry() -> void:
	GameState.flags["azap_carried_32o"] = true
	if not is_instance_valid(azap):
		return
	_tasiniyor = true
	player.frozen = true
	if is_instance_valid(_azap_tepki):      # taşırken çömelmez
		if _azap_tepki._siper >= 0.0:
			_azap_tepki._kalk(azap.rig)
		_azap_tepki.isli = true
	if not player.is_down:
		player.down(false)
	var pl := player.global_position
	var cov := _nearest_cover(pl)
	var rest := Vector3(cov.x, O.y, cov.z + 1.4)        # mantonun arkası: oklar orada değmez
	# Mantonun önündeyse yanından dolaşır (perde 1,2, itme sırığı 2,1 m yana taşar), içinden geçmez
	var yan := cov.x + (2.8 if pl.x >= cov.x else -2.8)
	var kose: Array[Vector3] = [rest]
	if pl.z < cov.z:
		kose = [Vector3(yan, O.y, minf(cov.z - 0.5, pl.z)), Vector3(yan, O.y, cov.z + 0.8), rest]
	var yon := Vector3(kose[0].x - pl.x, 0, kose[0].z - pl.z)
	yon = yon.normalized() if yon.length() > 0.5 else Vector3(0, 0, 1)
	var mid := Vector3(pl.x, O.y, pl.z) + yon * 0.9     # azap önce kâtibin yanına çöker
	var yer := azap.global_position
	await get_tree().create_timer(0.5, false).timeout    # ekran kararırken: uzaktaki azap yakına gelmiş olur
	if yer.distance_to(mid) > 4.0:
		azap.global_position = mid + (yer - mid).normalized() * 3.0
	await Stage.approach(azap, mid, 0.0, 3.4)
	player.face(player.global_position + yon * 6.0 + Vector3(0, 1.3, 0))
	var yol := PackedVector3Array([azap.global_position])
	yol.append_array(PackedVector3Array(kose))
	var uz := 0.0
	for i in yol.size() - 1:
		uz += yol[i].distance_to(yol[i + 1])
	var tw := create_tween()
	tw.tween_method(_carry_to.bind(yol), 0.0, uz, clampf(uz / 4.0, 1.8, 5.0))
	await tw.finished
	while player.is_down:
		await get_tree().process_frame
	player.frozen = false
	_tasiniyor = false
	if is_instance_valid(_azap_tepki):
		_azap_tepki.isli = false
	Stage.approach(azap, yer, 0.0, 2.0)                  # yerine döner


## Azap yolun s'inci metresinde, kâtip sırtında: göz azabın omzunun üstünde, bakış yavaşça yola döner
func _carry_to(s: float, yol: PackedVector3Array) -> void:
	var at := _yolda(yol, s)
	var geri := _yolda(yol, s - 0.7)
	var yon := Vector3(at.x - geri.x, 0, at.z - geri.z).normalized()
	azap.global_position = at
	Stage.face(azap, at + yon)
	player.global_position = geri + Vector3(yon.z, 0, -yon.x) * 0.24 + Vector3(0, 0.12, 0)
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-yon.x, -yon.z), minf(get_process_delta_time() * 5.0, 1.0))


static func _yolda(yol: PackedVector3Array, s: float) -> Vector3:
	var i := 0
	while i < yol.size() - 2 and s > yol[i].distance_to(yol[i + 1]):
		s -= yol[i].distance_to(yol[i + 1])
		i += 1
	return yol[i] + (yol[i + 1] - yol[i]).normalized() * s


func _nearest_cover(p: Vector3) -> Vector3:
	var best: Vector3 = COVERS[0]
	for c: Vector3 in COVERS:
		if Vector2(p.x - c.x, p.z - c.z).length() < Vector2(p.x - best.x, p.z - best.z).length():
			best = c
	return best


func _pick(kind: String) -> void:
	if carrying != "":
		return
	carrying = kind
	_carry = Node3D.new()
	player.camera.add_child(_carry)
	match kind:
		"bundle":
			_carry.position = Vector3(0.45, -0.55, -0.9)
			# çalı demeti: bağlı ince dallar (tek altı köşeli silindir kameranın dibinde iri, kutu gibi bir levha okunuyordu:
			# TAŞIMA-7, 32o an_02); iki ip bağı
			var dm := _demet(_carry, Vector3.ZERO, Vector3(0, 70, 90), 0.3, 1.6, Color("6a5636"))
			if dm.has_node("GModel"):
				dm.scale = Vector3(0.7, 0.86, 0.7)      # G38: el demetin üstünde, içinde kalmasın
			player.speed_mult = 0.7
			Audio.sfx("cloth", -8.0, 0.8)
		"earth":
			_carry.position = Vector3(0.35, -0.55, -0.8)
			Props.cyl(_carry, 0.26, 0.36, Vector3.ZERO, Color("8a6a3a"), Vector3.ZERO, 8, 0.3)
			preload("res://scripts/level/moloz.gd").dolgu(_carry, Vector3(0, 0.0, 0), 0.205, 0.05, Color("5a4630"))
			# G38: hasır küfe, içi toprak dolu (eskisi 1,6 m'ye açılan ters koniydi); el kulpunda
			var toprak := _carry.get_child(_carry.get_child_count() - 1) as Node3D
			toprak.name = "Toprak"
			if EsyaModel.k38(_carry, "esya_sepet", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 1), "keep": ["Toprak"], "kutu": AABB(Vector3(-0.24, -0.2, -0.24), Vector3(0.48, 0.4, 0.48))}) != null:
				toprak.position.y = 0.045
			player.speed_mult = 0.75
		"torch":
			_carry.position = Vector3(0.32, -0.42, -0.7)
			Props.cyl(_carry, 0.03, 0.6, Vector3.ZERO, Color("4a3020"), Vector3(-20, 0, 0), 5)
			if EsyaModel.alet(_carry, "esya_mesale", 0.0, 0.0, AABB(Vector3(-0.05, -0.3, -0.05), Vector3(0.1, 0.62, 0.1))) != null:      # G38
				_carry.rotation_degrees.x = -20.0
				Flame.add(_carry, Vector3(0, 0.3, 0), 0.16, 0.32, 0.7)
			var l := OmniLight3D.new()
			l.position = Vector3(0, 0.5, -0.1)
			l.light_color = Color("ff9a40")
			l.light_energy = 1.4
			l.omni_range = 7.0
			_carry.add_child(l)
	Props.strip_outlines(_carry)
	# Yük sol elde (demet, toprak, meşale havada asılıydı); sağ elde eşya kalır
	_carry.position.x = -absf(_carry.position.x)
	player.free_hold = _carry.position + Vector3(0.0, 0.12, 0.06)
	if kind == "earth" and _carry.has_node("GModel"):
		player.sol_tut(_carry.position + Vector3(0, EsyaModel.kutu(_carry).end.y - 0.012, 0), Vector3.FORWARD)
	if kind == "torch" and _carry.has_node("GModel"):
		player.sol_tut(_carry.position, _carry.basis.y)
	_update_objective()


func _drop_carry() -> void:
	player.free_hold = Vector3.INF
	if is_instance_valid(_carry):
		_carry.queue_free()
	_carry = null
	carrying = ""
	_cift = false
	player.speed_mult = 1.0


## Hendeğe atılan demet/toprak: kıyıdan aşağı yuvarlanır, dipte kalır (hendek görünür biçimde dolar)
## Tempo (ASCI 44): altı demet + üç küfe, aynı yolda dokuz seferdi. "Sağdaki bölük de yetişti" denince sağdaki bölük gerçekten yetişir:
## oyuncunun üçüncü ve beşinci demetinin ardından onlar da birer demet atar (dört sefer yeter).
var _komsu := 0

func _komsu_demet() -> void:
	if _komsu >= 2 or bundles < (3 if _komsu == 0 else 5):
		return
	_komsu += 1
	# Rum ateşi bu demetle birlikte geldiyse bölük onun sönmesini bekler (yoksa hendek dolmuş sayılıp ateş yanar hâlde kalıyordu)
	await get_tree().process_frame
	await get_tree().process_frame
	while _fire_t >= 0.0 or _fire_bekler:
		if phase != "ditch":
			return
		await get_tree().process_frame
	if not GameState.autotest or _yuru_on():
		await get_tree().create_timer(1.5, false).timeout
	if phase != "ditch" or bundles >= BUNDLES:
		return
	_throw_in("bundle", clampf(player.global_position.x + 5.5, -12.0, 12.0))
	bundles += 1
	if bundles == 5 and fires_out + fires_lost < 2:
		_greek_fire.call_deferred()
	elif bundles == 6:
		hud.bark("SPK_AZAP", "D32O_AZ_B6", 3.5)
	_update_objective()


## atan_x verilirse demeti oyuncu değil, kıyının o yerindeki bölük atar
func _throw_in(kind: String, atan_x := INF) -> void:
	if atan_x == INF:
		player.hand_gesture("throw")
	var x := clampf(player.global_position.x, -12.0, 12.0) if atan_x == INF else atan_x
	var from := Vector3(x, O.y + 1.0, EDGE_Z - 0.4)
	var layer := (bundles + earth) / 6
	var to := _hendek_p(x + randf_range(-1.0, 1.0), randf_range(29.0, 34.0), 0.3 + layer * 0.35)
	var n: Node3D
	if kind == "bundle":
		n = _demet(self, from, Vector3(0, randf_range(-30, 30), 90), 0.32, 1.8, Color("6a5636").darkened(randf_range(0.0, 0.25)))
	else:
		n = preload("res://scripts/level/moloz.gd").topak(self, from, 0.75, Color("6a5236"))      # yassı top değil, kesek kesek toprak
	var tw := n.create_tween()
	tw.tween_property(n, "position", to, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Vfx.dust(self, to, 0.6)
		_atilan.append(n)
		_dolgu_yuksel())
	Audio.sfx("cuval", -11.5, lerpf(1.0, 0.8 if kind == "bundle" else 0.6, 0.35))


## Hendek görünür biçimde dolar: her demetle gedik önündeki dolgu bu yakaya bir basamak uzar (yarımdan onda sekize; tam dolusu
## 29 Mayıs'ın hâli, oyuncu üstünden sura geçemez). Rum ateşi iki demet yakınca geri iner. Eskiden sayaç dolar, hendek aynı kalırdı.
var _atilan: Array = []
var _dolgu_adim := 6

func _dolgu_yuksel() -> void:
	if sur.eski_mi:
		return
	var adim := floori(lerpf(0.5, 0.85, float(bundles) / BUNDLES) * 12.0 + 0.001)
	var kesim = walls.get("kesim")
	if adim == _dolgu_adim or not kesim is Dictionary:
		return
	var d: Node3D = (kesim as Dictionary).get("parca", {}).get("dolgu")
	if d == null:
		return
	_dolgu_adim = adim
	d.call("doluluk", adim / 12.0)
	load("res://scripts/level/savas_alani.gd").hendek(d)
	for k in 2:
		Vfx.dust(self, Vector3(-2.5 + 5.0 * k, sur.ova_y() - 0.8, sur.hendek_z(adim / 12.0) + randf_range(-0.6, 0.6)), 0.9)
	Audio.sfx("moloz", -13.5, 0.90)      # "rubble" diye ses dosyası yok: hendek sessiz doluyordu
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for n in _atilan:      # atılmış demetler toprağın altında kalmaz, üstüne çıkar
		if is_instance_valid(n) and absf((n as Node3D).position.x) < 8.0:
			var p: Vector3 = (n as Node3D).position
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, sur.ova_y() + 2.0, p.z), Vector3(p.x, sur.hendek_dip_y() - 1.0, p.z), 1)
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty():
				(n as Node3D).create_tween().tween_property(n, "position:y", (h["position"] as Vector3).y + 0.22, 0.3)


func _on_focus(id: String) -> void:
	var k := ""
	match id:
		"pile":
			if phase == "ditch" and carrying == "" and not _toprak_lazim():
				k = "UI_PROMPT32O_BUNDLE"
			elif _cift_olur():
				k = "UI_PROMPT32O_CIFT"
		"earth":
			if phase == "ditch" and carrying == "":
				k = "UI_PROMPT32O_EARTH"
		"edge":
			if phase == "ditch" and carrying != "":
				k = "UI_PROMPT32O_THROW"
		"bench":
			if phase == "rungs":
				k = "UI_PROMPT32O_RUNG"
		"mantlet":
			if phase == "mantlet":
				k = "UI_PROMPT32O_PUSH"
		"kadri":
			if phase == "fires" and not torch_lit:
				k = "UI_PROMPT32O_TORCH"
		"hasan":
			if phase == "hasan":
				k = "UI_PROMPT32O_HASAN"
		_:
			if id.begins_with("fire_") and phase == "fires" and torch_lit and not _fire_spots[int(id.trim_prefix("fire_"))].has_meta("lit"):
				k = "UI_PROMPT32O_FIRE"
	hud.set_prompt(tr(k) if k != "" else "")


func _toprak_lazim() -> bool:
	return (bundles > 0 and bundles % 2 == 0 and earth < bundles / 2) or _fire_t >= 0.0


## İş yapılınca bakılan şeyin istemi yenilenir: demet atıldıktan sonra eller boşken "E: hendeğe at" yazısı kalıyordu
func _on_interact(id: String) -> void:
	_etkilesim(id)
	if id in ["pile", "earth", "edge", "kadri"] or id.begins_with("fire_"):
		player.odak_yenile()


func _etkilesim(id: String) -> void:
	match id:
		"pile":
			if _cift_olur():
				_cift_yuklen()
			elif phase == "ditch" and carrying == "":
				if _toprak_lazim():
					hud.bark("SPK_AZAP", "D32O_AZ_EARTH", 3.5)
					return
				_pick("bundle")
		"earth":
			if phase == "ditch" and carrying == "":
				_pick("earth")
		"edge":
			if phase == "ditch" and carrying != "":
				var kind := carrying
				var iki := _cift
				_drop_carry()
				_throw_in(kind)
				if kind == "bundle":
					_demet_atildi()
					if iki and bundles < BUNDLES:
						cift_say += 1
						_throw_in(kind)
						_demet_atildi()
				elif _fire_t >= 0.0:
					_greek_fire_end(true)
				else:
					earth += 1
				_update_objective()
		"bench":
			if phase == "rungs":
				_rung_press = true
		"mantlet":
			pass
		"kadri":
			if phase == "fires" and not torch_lit:
				_drop_carry()
				_pick("torch")
				torch_lit = true
				Audio.sfx("tutus", -5.5, 1.07)
				_update_objective()
		"hasan":
			if phase == "hasan":
				_hasan_go = true
		_:
			if id.begins_with("fire_") and phase == "fires" and torch_lit:
				var i := int(id.trim_prefix("fire_"))
				_light_fire(i)


func _demet_atildi() -> void:
	bundles = mini(BUNDLES, bundles + 1)      # son demeti komşu bölük attıysa eldeki fazladan sayılmaz
	if (bundles == 3 or bundles == 5) and fires_out + fires_lost < 2:
		_greek_fire.call_deferred()
	if bundles == 1:
		sozler.ekle([["SPK_AZAP", "D32O_AZ_B1"]], {"one": 3, "gecerli": func() -> bool: return phase == "ditch" and bundles < 3})
	elif bundles == 3:
		hud.bark("SPK_AZAP", "D32O_AZ_B3", 3.5)
	elif bundles == 6:
		hud.bark("SPK_AZAP", "D32O_AZ_B6", 3.5)
	_komsu_demet()


func _cift_olur() -> bool:
	return phase == "ditch" and carrying == "bundle" and not _cift and bundles + 1 < BUNDLES and is_instance_valid(_carry)


func _cift_yuklen() -> void:
	_cift = true
	var d := _demet(_carry, Vector3(-0.08, 0.26, -0.16), Vector3(4, 66, 90), 0.3, 1.6, Color("6a5636"))
	d.name = "Ikinci"
	if d.has_node("GModel"):
		d.scale = Vector3(0.7, 0.86, 0.7)
	Props.strip_outlines(d)
	player.speed_mult = CIFT_HIZ
	Audio.sfx("cloth", -6.0, 0.65)


## Açıkta ok yiyen, üstteki demeti düşürür: acele eden kazandığı seferi geri verir
func _cift_dusur() -> void:
	if not _cift:
		return
	_cift = false
	if is_instance_valid(_carry) and _carry.has_node("Ikinci"):
		_carry.get_node("Ikinci").queue_free()
	player.speed_mult = 0.7
	var y := player.global_position - player.global_transform.basis.z * 0.9
	_demet(self, Vector3(y.x, preload("res://scripts/combat/nisanci.gd").zemin_y(self, y, player.global_position.y) + 0.24, y.z), Vector3(0, rad_to_deg(player.global_rotation.y) + 70.0, 90), 0.3, 1.6, Color("6a5636"))
	Audio.sfx("cloth", -4.0, 0.6)


func _light_fire(i: int) -> void:
	var n := _fire_spots[i]
	if n.has_meta("lit"):
		return
	n.set_meta("lit", true)
	_fire_lights.append(Night.campfire(self, n.global_position, 1.0, false))
	fires_lit += 1
	_ordugah_isigi(fires_lit)
	Audio.sfx("tutus", -2.0, 0.96)
	if fires_lit == 1:
		hud.bark("SPK_TOLGA", "D32O_T_FIRE_1", 3.5)
	elif fires_lit == 3:
		hud.bark("SPK_TOLGA", "D32O_T_FIRE_3", 3.5)
		# Rüzgâr meşaleyi söndürür: Kadri'nin kazanının ateşinden yeniden yakılır
		torch_lit = false
		_drop_carry()
		Audio.sfx("tutus", -6.5, 0.86)
	elif fires_lit == FIRES:
		hud.bark("SPK_TOLGA", "D32O_T_FIRE_6", 3.5)
	_update_objective()


func _next_fire() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for n in _fire_spots:
		if n.has_meta("lit"):
			continue
		var d := n.global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = n
	return best


func _process(delta: float) -> void:
	_t += delta
	if phase in ["herald", "ditch", "rungs", "mantlet"]:
		_update_carriers(delta)
	if phase == "hasan":
		for p in _arife:
			if p.look_target == null and p.global_position.distance_to(player.global_position) < 3.4:
				p.look_target = player
	if phase == "mantlet" and mantlet:
		for k in _pushers.size():
			var ps: Soldier = _pushers[k]
			ps.visible = true
			var px := -1.6 + k * 3.2
			ps.position = mantlet.position + Vector3(px, 0, SIRIK_Z + Slipway.IRGAT_GERI)
			ps.rotation.y = PI
			if not ps.has_meta("grip_tw") and ps.pose == "push":
				Stage.grip_hold(ps, mantlet, [Vector3(px - 0.22, SIRIK_Y, SIRIK_Z), Vector3(px + 0.22, SIRIK_Y, SIRIK_Z)], -1.0, 0.42, {"r": 0.05, "it": true})
	if phase != "ditch" or player.frozen:
		return
	if _fire_bekler and _vwarn < 0.0:
		_volley = maxf(_volley, 8.0)
		_yaylim_bekler = false
	if _fire_t >= 0.0:
		_fire_t += delta
		if _vwarn < 0.0:      # ok uyarısı sürerken geri sayım onun üstüne yazmaz
			hud.set_qte(tr("UI_QTE32O_FIRE") % ceili(GREEK_TIME - _fire_t))
		if _fire_t >= GREEK_TIME:
			_greek_fire_end(false)
	# Ok yaylımı: uyarı → oklar oyuncunun çevresine iner; mantonun arkasında değilse yaralanır
	if _vwarn >= 0.0:
		var before := _vwarn
		_vwarn += delta
		# Canlı okçular yayı oyuncunun gözü önünde gerer; kalabalığın okları da onların yerinden çıkar
		var ysn: float = clampf(_uyari - sur_er.varis_sn(player.global_position), 0.0, _uyari - 0.5)
		if before <= ysn and _vwarn > ysn:
			sur_er.yaylim(player.global_position, 10, 5.0, 2.4 if _covered() else 1.0)
		if before < _uyari - Assault.VOLLEY_FLIGHT and _vwarn >= _uyari - Assault.VOLLEY_FLIGHT and assault:
			assault.volley(Vector3(player.global_position.x, O.y, player.global_position.z), 7.0, 24)
		if _vwarn >= _uyari:
			_vwarn = -1.0
			_volley = VOLLEY_EVERY
			_yaylim_son = _t
			Audio.sfx("ok_gec", -1.0)
			hud.set_qte("")
			_update_objective()
			if not _covered():
				arrows += 1
				_cift_dusur()
				player.stagger(0.8)
				# Elinde demetle açıkta yenen üçüncü ok yere serer (can iki yaylım arasında dolduğu için hiç düşülmüyordu).
				# O okta Tolga'nın 7 sn'lik sözü söylenmez, azabınkini düşürürdü. Yere seren oku azap karşılar: hurt() kendi
				# düşüşünü başlatmaz (Dusus aynı azabı ikinci kez çağırıyor, ekran kararmadığı için sıçraması görünüyordu).
				var kurtariliyor := player.has_node("Dusus")
				var can := 30.0 * GameState.diff("hazard")
				var serer: bool = carrying == "bundle" and not kurtariliyor and (player.is_down or player.hp <= can
					or (arrows >= 3 and not GameState.flags.get("azap_carried_32o", false)))
				var atis := Vector3(player.global_position.x, _sur_ust_y(), _sur_dis_z())
				if serer:
					player.hurt(can, atis, true)
				else:
					player.hurt(30.0, atis)
				if not serer:
					if not player.is_down:
						hud.bark("SPK_TOLGA", "D32O_T_HIT_1" if arrows == 1 else "D32O_T_HIT_2", 3.0)
				else:
					_drop_carry()
					_update_objective()      # demet düştü: hedef "Demeti hendeğe at" diye kalıyor, oyuncu kıyıda boş elle duruyordu
					# "Sıra bende" yalnız Blakherna'da Tolga onu taşıdıysa (30O.1)
					hud.bark("SPK_AZAP", "D32O_AZ_DOWN" if Siege.outcome(30) == "30O.1" else "D32O_AZ_DOWN_NEW", 3.0)
					_azap_carry()
			else:
				hud.bark("SPK_AZAP", "D32O_AZ_SAFE", 2.5)
	else:
		_volley -= delta
		# Uyarı süren satırın bitmesini bekler (sıra o arada durur: _soz_dursun); en çok 10 sn
		_yaylim_bekler = _volley <= 0.0
		if _yaylim_bekler and (_volley < -10.0 or not (hud.line_open or (hud._bark_busy and hud._voice.playing))):
			_yaylim_bekler = false
			_vwarn = 0.0
			_uyari = SiperSure.uyari_sn(player.global_position, COVERS, Player.WALK * player.hiz(), SIPER)
			yaylim_n += 1
			hud.set_qte(tr("UI_OBJ32O_COVER_M"))
			hud.bark("SPK_AZAP", "D32O_AZ_VOLLEY", _uyari)
			_update_objective()


## Yan bölüğün demet taşıyanları: yığından kıyıya yürür, demeti atar (demet hendeğe yuvarlanır), boş döner
func _update_carriers(delta: float) -> void:
	for c: Array in _carriers:
		var s: Soldier = c[0]
		var bundle: Node3D = c[1]
		var goal: Vector3 = c[2]
		if c[3].mesgul():      # ok yağınca çöker; vurulanı yanındaki geriye çeker
			continue
		var d := goal - s.position
		d.y = 0.0
		if d.length() < 0.3:
			if bundle.visible:
				bundle.visible = false
				var n := _demet(self, s.position + Vector3(0, 1.4, -0.6), Vector3(0, randf_range(-30, 30), 90), 0.3, 1.6, Color("6a5636"))
				var to := _hendek_p(s.position.x + randf_range(-1, 1), randf_range(29.0, 34.0), 0.3)
				var tw := n.create_tween()
				tw.tween_property(n, "position", to, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				c[2] = Vector3(s.position.x, O.y, 54.0 + O.z)
			else:
				bundle.visible = true
				c[2] = Vector3(s.position.x, O.y, EDGE_Z + 1.2)
			continue
		var step := d.normalized() * minf(d.length(), (1.3 if bundle.visible else 1.9) * delta)
		s.position += step
		s.rotation.y = atan2(step.x, step.z)


## Rum ateşi: surdan atılan çömlek hendekteki demetleri tutuşturur; GREEK_TIME içinde üstüne toprak dökülmezse
## son iki demet yanar (hendek geri boşalır)
func _greek_fire() -> void:
	if _fire_t >= 0.0 or _fire_bekler:
		return
	# Süren satır ve açık defter kartı bitsin, sonra uyarı gelir; kalan sözler ve yeni kart yangın sönünce (üçü üst üste biniyordu)
	_fire_bekler = true
	var t := 0.0
	while t < 12.0 and phase == "ditch" and _fire_bekler and (hud.line_open or _vwarn >= 0.0 or is_instance_valid(hud._lore_panel)):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if not get_tree().paused:
			t += get_process_delta_time()
	if phase != "ditch" or not _fire_bekler:
		_fire_bekler = false
		return
	_fire_bekler = false
	hud.kart_beklesin = true      # beklemeden sonra: açık kartı da kapatır, okunması yukarıda beklendi
	_fire_t = 0.0
	_fire_at = _hendek_p(clampf(player.global_position.x, -10.0, 10.0), 31.0, 0.5)
	# Çömlek surdan yay çizerek gelir
	var pot := Node3D.new()      # ağzı alevli testi, dönerek düşer (düz küreydi; 37o'daki gibi)
	add_child(pot)
	pot.position = Vector3(_fire_at.x, _sur_ust_y() + 1.5, _sur_dis_z())
	for y: Vector3 in sur_er.okcu_yerleri():      # surda gerçekten duran birinin elinden çıkar
		if not pot.has_meta("atan") or absf(y.x - _fire_at.x) < absf(pot.position.x - _fire_at.x):
			pot.position = y + Vector3(0, 0.4, 0.2)
			pot.set_meta("atan", true)
	if Mutfak.esya(pot, "esya/el/esya_testi", Vector3(0, -0.22, 0), Vector3(0.36, 0.46, 0.36), 0.0) == null:
		Props.ball(pot, 0.2, Vector3.ZERO, Color("6a4a2a"), Vector3.ONE, 8)
	Flame.add(pot, Vector3(0, 0.22, 0), 0.18, 0.38, 0.7)
	pot.create_tween().tween_property(pot, "rotation", Vector3(4.2, 0, 0.8), 0.9)
	var tw := pot.create_tween()
	tw.tween_property(pot, "position", _fire_at, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		pot.queue_free()
		Audio.sfx_at("tutus", _fire_at, 0.0, 0.9, 6.0, 60.0)
		Vfx.explosion(self, _fire_at + Vector3(0, 0.4, 0), 0.7)
		if _fire_t < 0.0:      # toprak çömlek havadayken döküldü: ateş tutunmaz (yoksa bölüm boyu sönmeden yanıyordu)
			Vfx.dust(self, _fire_at, 1.2)
			return
		_fire_node = Node3D.new()
		add_child(_fire_node)
		_fire_node.global_position = _fire_at
		for k in 3:
			Night.campfire(_fire_node, Vector3(-1.2 + k * 1.2, 0, randf_range(-0.6, 0.6)), 1.6)
		Vfx.smolder(self, _fire_at, 2.0, true))
	hud.bark("SPK_AZAP", "D32O_AZ_GREEKFIRE", 4.0)
	Audio.stinger("warn", -2.0)
	_update_objective()


func _greek_fire_end(out: bool) -> void:
	_fire_t = -1.0
	hud.kart_beklesin = false
	hud.set_qte("")
	if is_instance_valid(_fire_node):
		if out:
			Vfx.steam(self, _fire_at + Vector3(0, 0.6, 0), false, 3.0)
			Vfx.dust(self, _fire_at, 1.2)
			_fire_node.queue_free()
		else:
			var tw := _fire_node.create_tween()
			tw.tween_interval(6.0)
			tw.tween_callback(_fire_node.queue_free)
	if out:
		fires_out += 1
		hud.bark("SPK_AZAP", "D32O_AZ_FIRE_OUT", 3.5)
	else:
		fires_lost += 1
		bundles = maxi(0, bundles - 2)
		_dolgu_yuksel()
		hud.bark("SPK_AZAP", "D32O_AZ_FIRE_LOST", 3.5)
	_update_objective()


# ---------------------------------------------------------------- 2. merdiven ve manto

var _rung_press := false
var _rung_iyi := false            # işaret ortada ve tezgâhın yanında (yalnız =yuru botu okur)


var _gevsek: Node3D               # sıradaki basamak: yerine konmuş, eğri duruyor, çivi bekliyor


## Marangoz sıradaki basamağı sırıkların üstüne koyar; Tolga onu çakar
func _marangoz_koyar() -> void:
	if rungs >= RUNGS:
		return
	if _marangoz.size() > 1:
		_marangoz[1].emote("nod")
	await get_tree().create_timer(0.7, false).timeout
	if rungs >= RUNGS or is_instance_valid(_gevsek) or not is_instance_valid(_rung_root):
		return
	_gevsek = Node3D.new()
	_rung_root.add_child(_gevsek)
	_gevsek.position = Vector3(-2.2 + rungs * 1.06, 0.3, 0.0)
	_gevsek.rotation.y = 0.17
	Mutfak.direkler(_gevsek, [[Vector3(0, 0.045, -0.44), Vector3(0.015, 0.05, 0.45), 0.03]], Color("7a5836"), 80 + rungs)
	_gevsek.create_tween().tween_property(_gevsek, "position:y", 0.02, 0.22).set_ease(Tween.EASE_IN)
	Audio.sfx_at("wood_creak", _gevsek, -6.0, 1.2)


## Tolga hendekten gelir: marangozlar tezgâhın hendeğe bakan yanını ona bırakır, sağ ucundan dolaşıp karşı yanda çakarlar; usta
## iki adım öne çıkıp onu karşılar. (Aralarına girip duruyordu: çekiçleri ve kolları yüzünün önünde savruluyordu.)
const TEZGAH_KARSI := [Vector3(1.45, 0, 1.1), Vector3(0.05, 0, 1.15), Vector3(-1.35, 0, 1.1)]      # önce sağdaki geçer, en uca gider
const TEZGAH_UCU := [Vector3(2.95, 0, -1.0), Vector3(2.95, 0, 1.25)]
const USTA_KARSILAR := Vector3(2.5, 0.0, -2.0)
const CEKIC := {"aim": Vector3(0.0, 0.92, 0.72)}

func _tezgah_yeri_ac() -> void:
	Walker.go(usta, BENCH + USTA_KARSILAR, 1.7)
	for i in range(_marangoz.size() - 1, -1, -1):
		_karsiya_gec(_marangoz[i], BENCH + TEZGAH_KARSI[i])
		if not Stage.fast():
			await get_tree().create_timer(0.9, false).timeout


func _karsiya_gec(s: Soldier, varis: Vector3) -> void:
	s.drop_tools()
	s.rig.activity = ""
	await _sirayla_yuru(s, [BENCH + TEZGAH_UCU[0], BENCH + TEZGAH_UCU[1], varis], 2.2, "rungs")
	if is_instance_valid(s) and phase == "rungs":
		Stage.face(s, Vector3(varis.x, O.y, BENCH.z))
		s.give_tool("hammer", CEKIC)


## Noktalardan sırayla geçer; evre verilirse o evre bitince yarıda bırakır
func _sirayla_yuru(s: Soldier, yol: Array, hiz: float, evre := "") -> void:
	var yer := func(_x: float, _z: float) -> float: return O.y
	for p: Vector3 in yol:
		if not is_instance_valid(s) or (evre != "" and phase != evre):
			return
		await Stage.walk_on_ground(s, p, yer, hiz)


func _basamak_koy() -> void:
	if is_instance_valid(_gevsek):
		_gevsek.free()
	var bx := -2.2 + rungs * 1.06
	Mutfak.direkler(_rung_root, [[Vector3(bx, 0.045, -0.44), Vector3(bx + 0.015, 0.05, 0.45), 0.03]], Color("7a5836"), 80 + rungs)
	rungs += 1


var _kalan_soz: Array = []        # manto bitince sırada kalan, yere bağlı olmayan sözler

func _ladders() -> void:
	# Tolga tezgâha kendisi yürür (kararıp tezgâhın başında beliriyordu; 30 m)
	if GameState.autotest and not _yuru_on():
		await sozler.bitsin()
		player.global_position = BENCH + Vector3(0.4, 0.05, -2.2)
		player.face(usta.global_position + Vector3(0, 1.5, 0))
	usta.face_toward(BENCH + Vector3(0.4, 0.0, -6.0))
	var limp: bool = String(GameState.chapter_outcomes.get(22, "")).ends_with("2") if "chapter_outcomes" in GameState else false
	# Usta, Tolga yanaşınca konuşur; Tolga dinlerken basamak çakar
	# İşi geride bırakan söz söylenmez ("çivi tam ortaya" dersi manto itilirken geliyordu)
	# Usta Tolga'yı yürürken çağırır (30 m), marangoz ve ders tezgâhta gelir; hepsi sırada kalmış hendek sözlerinin önünde
	var is_surer := func() -> bool: return phase == "rungs"
	phase = "rungs"      # sözlerden önce: sıra boşken ilk söz o anda söylenir, "iş bitti" sayılıp düşüyordu (D32O_U_01)
	# Ders çağrının hemen ardında (marangozdan sonra gelince basamaklar bitmiş oluyor, söylenmiyordu)
	sozler.ekle([["SPK_USTA", "D32O_U_01"]], {"one": 3, "is": true, "gecerli": is_surer})
	sozler.ekle([["SPK_USTA", "D32O_U_02"]], {"one": 3, "konusan": usta, "menzil": 11.0, "is": true, "gecerli": is_surer})
	# Merdiveni marangozlar manto itilirken de taşır: onun sözü o işte de yerinde
	sozler.ekle([["SPK_SOLDIER", "D32O_S_CARP_LIMP" if limp else "D32O_S_CARP"]], {"one": 2, "konusan": _marangoz[1] if _marangoz.size() > 1 else usta,
		"menzil": 16.0, "is": true, "gecerli": func() -> bool: return phase in ["rungs", "mantlet"]})
	sozler.ekle([["SPK_TOLGA", "D32O_T_U1"]], {"one": 2, "is": true})
	if bundles >= BUNDLES:
		sozler.ekle([["SPK_TOLGA", "D32O_T_DITCH"]], {"one": 1, "is": true})
	player.frozen = false
	_update_objective()
	_tezgah_yeri_ac()
	_marangoz_koyar()
	var t := 0.0
	var bos := 0.0                 # oyuncu çekiç vurmadan geçen süre: usta seslenir, sonra basamağı kendisi çakar
	var bos_n := 0
	var olcer := BalanceMeter.new()      # oyunun öbür ibreli göstergeleri gibi (yazıyla çiziliyordu)
	olcer.vurus = true
	olcer.win = 0.28
	olcer.label_text = tr("UI_QTE32O_RUNG")
	olcer.visible = false
	hud.add_child(olcer)
	olcer.place_bottom()
	var egri_sirada := [false]
	var sirada := 0.0              # marangoz sıradaki basamağı yerine koyarken ibre yok
	while rungs < RUNGS:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		bos += dt
		if _rung_press or player.frozen:
			bos = 0.0
			bos_n = 0
		elif bos > (16.0 if bos_n == 0 else 12.0) and not GameState.autotest:
			bos = 0.0
			bos_n += 1
			if bos_n == 1:
				Audio.sfx_at("heave_shout", usta, -4.0, 1.0)
				usta.emote("wave")
			else:
				usta.face_toward(BENCH)
				usta.emote("swing")
				Audio.sfx_at("cekic", usta, -3.0)
				_basamak_koy()
				_update_objective()
				continue
		sirada = maxf(0.0, sirada - dt)
		var near := player.global_position.distance_to(BENCH) < 4.5 and sirada <= 0.0
		# İşaret: çivi yeri gidip gelir; ortadayken E
		var v := 0.5 + 0.5 * sin(t * 3.2)
		var good := absf(v - 0.5) < 0.14
		_rung_iyi = good and near
		if near:
			olcer.value = (v - 0.5) * 2.0
		olcer.visible = near
		if GameState.autotest and not _yuru_on():
			_rung_press = good and fmod(t, 0.9) < dt * 3.0
		if _rung_press and near:
			_rung_press = false
			_swing_hammer()
			olcer.vur(good)
			if good:
				_basamak_koy()
				Audio.sfx("cekic", -4.5)
				if not GameState.autotest or _yuru_on():
					sirada = 1.2
					_marangoz_koyar()
				if rungs == 3:
					sozler.ekle([["SPK_USTA", "D32O_U_RUNG_OK"]], {"one": 2, "is": true, "gecerli": func() -> bool:
						return phase in ["rungs", "mantlet"] and player.global_position.distance_to(BENCH) < 14.0})
			else:
				bad_rungs += 1
				Audio.sfx("zirh", -6.5, 1.10)
				# Aynı basamak hâlâ eğriyken söylenir: 15 sn sıra bekleyip iş bittikten sonra, manto itilirken geliyordu
				if not egri_sirada[0]:
					egri_sirada[0] = true
					var n0 := rungs
					sozler.ekle([["SPK_USTA", "D32O_U_RUNG_BAD"]], {"one": 3, "is": true, "gecerli": func() -> bool:
						egri_sirada[0] = false
						return phase == "rungs" and rungs == n0})
			_update_objective()
		_rung_press = false
	olcer.queue_free()
	if is_instance_valid(_hammer):
		_hammer.queue_free()
	player.free_hold = Vector3.INF
	_merdiven_tasi()                 # marangozlar merdiveni kaldırır, kıyıya götürür
	# "Dört kişi bir merdiven, sen öndesin" (D32O_U_CARRY) burada söylenmez: Tolga merdiven taşımıyor, mantoyu itiyor
	phase = "mantlet"
	sozler.ekle([["SPK_USTA", "D32O_U_MANTLET"], ["SPK_TOLGA", "D32O_T_MANTLET"]], {"one": 3, "is": true,
		"gecerli": func() -> bool: return phase == "mantlet" and mantlet.global_position.z > lerpf(MANTLET_TO.z, MANTLET_FROM.z, 0.15)})
	sozler.ekle([["SPK_NIHAT", "D32O_N_DITCH"]], {"one": 1, "is": true})
	var manto_ok := false
	var itiyor := false
	Walker.go(usta, MANTLET_TO + Vector3(0.6, 0, 4.2), 1.9)      # usta mantonun ardından kıyıya gelir, son sözünü orada söyler (iten askerlerin arasında, açıkta)
	_update_objective()
	t = 0.0
	while mantlet.global_position.z > MANTLET_TO.z + 0.2:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		if itiyor and not Input.is_action_pressed("interact"):
			itiyor = false
			player.release_both()
		var behind := player.global_position.z > mantlet.global_position.z and \
			Vector2(player.global_position.x - mantlet.global_position.x, player.global_position.z - mantlet.global_position.z).length() < 3.0
		hud.set_prompt(tr("UI_PROMPT32O_PUSH") if behind else "")
		if GameState.autotest and not _yuru_on():
			player.global_position = mantlet.global_position + Vector3(0, 0.05, 1.8)
			behind = true
		if behind and (Input.is_action_pressed("interact") or (GameState.autotest and not _yuru_on())):
			mantlet.global_position.z -= 1.4 * dt
			if not Stage.fast():
				if not itiyor:
					_mantoya_don()
				itiyor = true
				_manto_eller(dt)
			if fmod(t, 0.5) < dt:
				Audio.sfx("wood_creak", -10.0, randf_range(0.9, 1.1))
		# İş çubuğu: kovalama müziği ve kırmızı nabız yok (KARARLAR: "kovalama müziği sussun")
		hud.set_chase(tr("UI_CH32O_MANTLET"), 1.0 - (mantlet.global_position.z - MANTLET_TO.z) / (MANTLET_FROM.z - MANTLET_TO.z), false, false)
		# Yolun yarısında surdakiler perdeye atar: oklar mantoya saplanır (tasarım notu)
		if not manto_ok and mantlet.global_position.z < lerpf(MANTLET_FROM.z, MANTLET_TO.z, 0.45):
			manto_ok = true
			_manto_yayli = _t
			hud.bark("SPK_AZAP", "D32O_AZ_VOLLEY", 2.5)
			sur_er.yaylim(mantlet.global_position + Vector3(0, 0, -1.2), 10, 2.6)
	sur_er.sus()
	player.release_both()
	player.show_remote(true)
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_objective("")
	for ps in _pushers:
		Stage.grip_release(ps)
		(ps as Soldier).pose = "stand"
	# Hızlı oynayanın arkasında kalmış sözler boş ovada bekletmez: yere bağlı olmayanlar top doldurulurken, namlu soğurken gelir
	_kalan_soz = sozler.birak(["D32O_T_DITCH", "D32O_N_DITCH", "D32O_T_U1", "D32O_T_01"])
	sozler.ekle([["SPK_USTA", "D32O_U_END"]])
	player.frozen = true
	if not Stage.fast():      # mantonun tahtasına bakarken konuşuyordu: ardından gelen ustaya döner
		await GunRange.don(player, usta.global_position + Vector3(0, 1.5, 0))
	await sozler.bitsin()


## İterken sırığa ve perdeye bakar: yana bakarken E'ye basılınca yere, yanındaki askere bakıp 16 sn görünmeyen ellerle itiyordu.
## Yalnız başlarken bir kez döner; sonra oyuncu istediği yere bakar.
func _mantoya_don() -> void:
	var d := mantlet.global_position - player.global_position
	var bak := -player.global_transform.basis.z
	if Vector2(bak.x, bak.z).angle_to(Vector2(0, -1)) > -0.6 and Vector2(bak.x, bak.z).angle_to(Vector2(0, -1)) < 0.6 and player.camera.rotation.x < 0.1:
		return
	Stage.oyuncu_don(player, Vector3(player.global_position.x + clampf(d.x, -0.5, 0.5), O.y + 0.95, player.global_position.z - 1.9), 0.5)


## Tolga da sırığa iki eliyle dayanır, manto yürüdükçe onunla yürür (telsiz elinde, kolu boşta itiyordu)
func _manto_eller(dt: float) -> void:
	player.show_remote(false)
	var c := player.camera
	player.global_position.z = move_toward(player.global_position.z, mantlet.global_position.z + SIRIK_Z + 0.72, 2.4 * dt)
	# İki askerin arasına, sırığın ortasına geçer (yandaki askerin içinde itiyordu)
	player.global_position.x = move_toward(player.global_position.x, clampf(player.global_position.x, mantlet.global_position.x - 0.55, mantlet.global_position.x + 0.55), 1.8 * dt)
	var x := clampf(mantlet.to_local(player.global_position).x, -1.0, 1.0)
	var ek := c.global_basis.inverse() * mantlet.global_basis.x
	var sol := c.to_local(mantlet.to_global(Vector3(x - 0.24, SIRIK_Y, SIRIK_Z)))
	var sag := c.to_local(mantlet.to_global(Vector3(x + 0.24, SIRIK_Y, SIRIK_Z)))
	if maxf(sol.length(), sag.length()) < 1.25:
		player.iki_tut(sol, ek, sag, -ek)      # yatay sırık: iki başparmak da içeri (sağ avuç alttan tutuyordu)


## İki marangoz bitmiş merdiveni kaldırıp hendeğin kıyısındaki yığına taşır (söz vardı, taşıyan yoktu). Merdiven kenarı
## üstünde, sağ yanlarında; ikisi üst sırığı iki eliyle tutar.
func _merdiven_tasi() -> void:
	if not is_instance_valid(_bitmis) or _marangoz.size() < 3:
		return
	var m := _bitmis
	var iki: Array[Soldier] = [_marangoz[0], _marangoz[2]]
	var ev: Array = [BENCH + Vector3(-1.35, 0, -1.08), BENCH + Vector3(1.45, 0, -1.08)]      # dönünce tezgâhın kıyıya bakan yanında dururlar
	var yer := func(_x: float, _z: float) -> float: return O.y
	for s in iki:
		s.drop_tools()
		s.rig.activity = ""
	var uc: Array = [m.position + Vector3(-0.5, 0, -1.9), m.position + Vector3(-0.5, 0, 1.9)]
	# Karşı yandan gelirler: biri tezgâhın ucundan, öbürü arkadan dolaşır (tezgâhın içinden geçmesinler)
	_sirayla_yuru(iki[1], [BENCH + Vector3(0.6, 0, 2.3), uc[1]], 1.8)
	await _sirayla_yuru(iki[0], [BENCH + TEZGAH_UCU[1], uc[0]], 1.8)
	await get_tree().create_timer(0.6, false).timeout
	if not is_instance_valid(m):
		return
	for k in 2:
		iki[k].position = Vector3(m.position.x - 0.5, O.y, m.position.z + [-1.9, 1.9][k])
		iki[k].rotation.y = PI
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "position:y", O.y + 0.92, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "rotation:z", PI * 0.5, 0.7).set_trans(Tween.TRANS_SINE)
	for k in 2:
		var z0: float = [-1.9, 1.9][k]
		Stage.grip_hold(iki[k], m, [Vector3(0.35, 0, z0 - 0.3), Vector3(0.35, 0, z0 + 0.12)], -1.0, 0.0, {"r": 0.05})
	await tw.finished
	while is_instance_valid(m) and phase in ["rungs", "mantlet"] and m.position.z > EDGE_Z + 4.4:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var ad := 1.15 * get_process_delta_time()
		m.position.z -= ad
		for k in 2:
			iki[k].position.z -= ad
	if not is_instance_valid(m):
		return
	for s in iki:
		Stage.grip_release(s)
	var iner := create_tween().set_parallel()
	iner.tween_property(m, "position:y", O.y + 0.05, 0.6).set_trans(Tween.TRANS_SINE)
	iner.tween_property(m, "rotation:z", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	await iner.finished
	Audio.sfx_at("wood_creak", m, -8.0)
	for k in 2:
		if is_instance_valid(iki[k]) and phase in ["rungs", "mantlet"]:
			Stage.walk_on_ground(iki[k], ev[k], yer, 1.8)


func _swing_hammer() -> void:
	if not is_instance_valid(_hammer):
		_hammer = Node3D.new()
		_hammer.position = Vector3(-0.3, -0.42, -0.75)       # çekiç sol elde (havada asılıydı)
		player.camera.add_child(_hammer)
		player.free_hold = Vector3(-0.3, -0.36, -0.72)
		Props.cyl(_hammer, 0.025, 0.42, Vector3(0, 0.12, 0), Color("6a4a2c"), Vector3.ZERO, 5)
		Props.box(_hammer, Vector3(0.16, 0.07, 0.07), Vector3(0, 0.34, 0), Color("4a4a50"))
		Props.strip_outlines(_hammer)
		if EsyaModel.alet(_hammer, "esya_cekic", 130.0) != null:      # G38
			player.sol_tut(_hammer.position, Vector3.UP)
	var tw := _hammer.create_tween()
	tw.tween_property(_hammer, "rotation:x", deg_to_rad(-70.0), 0.08)
	tw.tween_property(_hammer, "rotation:x", deg_to_rad(15.0), 0.07)
	tw.tween_property(_hammer, "rotation:x", 0.0, 0.18)
	player.shake(0.15)


# ---------------------------------------------------------------- 3. son gülleler

func _setup_gun_crew() -> void:
	gun_crew = CannonCrew.new()
	add_child(gun_crew)
	gun_crew.player = player
	gun_crew.hud = hud
	gun_crew.pivot = gun.get_node("Pivot")
	gun_crew.muzzle = gun.get_node("Pivot/Muzzle")
	gun_crew.recoil_node = gun
	gun_crew.aim_spot = gun.to_global(Vector3(0, 0, 8.5))
	gun_crew.aim_back = 13.5
	gun_crew.aim_side = 2.6          # namlunun yanında: dev namlu barikata bakışı kapatmasın (20o)
	gun_crew.supplies = {"powder": gun.to_global(Vector3(-2.7, 0, 2.2)), "ball": gun.to_global(Vector3(3.8, 0, -0.5)),
		"wad": gun.to_global(Vector3(-2.8, 0, 5.6)), "rammer": gun.to_global(Vector3(2.8, 0, 5.6))}
	gun_crew.spawn = ["wad"]
	gun_crew.target = func() -> Vector3: return _gedik() + Vector3(0, 4.0, 0)
	gun_crew.hit_radius = 5.0
	gun_crew.tolerance = 16.0
	gun_crew.ground_y = 0.0 if sur.eski_mi else sur.ova_y()      # yeni ova 3,6 m aşağıda (0'da gülle namludan çıkınca "yere düşüyordu")
	gun_crew.ok_acc = 0.5            # bölümün isabet eşiği: "İsabet!" denirken ekran "Kısa kaldı" yazmaz
	gun_crew.zemin = sur.dis_zemin_y  # kara: düşen gülle toprak savurur, hendeğin dibine kadar iner
	gun_crew.load_radius = 3.2
	gun_crew.design_elev = 5.0
	gun_crew.pitch_min = -2.0
	gun_crew.pitch_max = 14.0
	gun_crew.yaw_limit = 6.0
	# Nişana geçerken siperlik halatlarla kalkar: oyuncu barikatı görür (kapalı kalasa bakarak nişan alıyordu)
	gun_crew.on_aim = func(): walls.gun_screen(true, 0.7 if not GameState.autotest else 0.02)
	# Parlama ve duman topun sesiyle aynı anda (fitil yanmadan önce parlıyordu)
	gun_crew.on_blast = func():
		walls.fire_flash()
		_patlama = _t
		TuncCatlak.sizdir(self, gun, cracks)
	gun_crew.ball_cam = true         # kamera gülleyi barikata kadar izler (isabet yalnız yazıda kalıyordu)
	gun_crew.after_fire = func():      # kamera hâlâ barikattayken fıçılar, kalaslar dağılır
		if gun_crew.counted:
			walls.set_repair(maxi(0, LandWalls.STAGES - 2 - (hits + 1) * 3))
			Vfx.dust(self, _gedik() + Vector3(0, 2.0, 1.0), 2.2)
	gun_crew.setup()
	drill.bind(gun_crew)


## Büyük topun çevresi (kör tur: topçubaşı bomboş ovada tek başınaydı): surları gösteren, konuşan, soluklanan topçular (her
## biri başka duruşta), sünger suyu, kilim ve azık, silah çatması, yedek halat, kalas. Barutun yanında ateş yakılmaz.
func _top_basi() -> void:
	var k := Node3D.new()
	k.name = "TopBasi"
	add_child(k)
	k.transform = gun.transform
	var l: Array = []
	for a: Array in [[6.1, -2.7, 0.35, Scenery._H_KIRMIZI, "goge_isaret"], [7.0, -1.7, PI * 0.93, Scenery._H_AZAP, "goge_bak"],
			[-5.0, 1.0, -0.35, Scenery._H_MAVI, "sohbet_el"], [-5.5, 2.5, 2.8, Scenery._H_ISCI, "sohbet_dinle"],
			[-6.9, 6.5, 0.9, Scenery._H_AZAP, "sit_ground"], [-5.5, 7.8, -2.4, Scenery._H_YESIL, "sit_ground"]]:
		var sp: Dictionary = (a[3] as Dictionary).duplicate()
		sp["pose"] = a[4]
		var yon: float = a[2] if a[4] != "goge_isaret" else PI - 0.2      # +z önü: surlar −z'de
		l.append([Transform3D(Basis(Vector3.UP, yon), Vector3(a[0], 0, a[1])), sp])
		if a[4] == "sit_ground":
			GModel.koy(k, "ordugah_kilim_yatak", Vector3(a[0], 0.012, a[1]), rad_to_deg(yon) + 4.0, {"ayak": Vector2(1.5, 0.85), "kat": "kumas"})
	Crowd.idle_vary(Crowd.place(k, l, false, true), {"max_mm": 2, "turn": 0.25})
	Mutfak.esya(k, "esya/el/esya_testi", Vector3(-6.75, 0, 7.75), Vector3(0.23, 0.38, 0.23), 30.0)
	# (oturanların önünde iki dolu çorba kâsesi vardı: gündüz bütün ordu oruçlu)
	Mutfak.esya(k, "esya_sepet", Vector3(-7.7, 0, 7.4), Vector3(0.46, 0.36, 0.46), 25.0)
	Mutfak.su_ficisi(k, Vector3(-4.7, 0, -1.7), 0.46, 1.0)      # namluyu serinleten sünger suyu
	Mutfak.kova(k, Vector3(-4.0, 0, -1.3), 0.18, 0.31, Color("4a5a5c"))
	Mutfak.kova(k, Vector3(-5.3, 0, -1.05), 0.18, 0.31, Color("4a5a5c"))
	Mutfak.catma(k, Vector3(8.6, 0, 6.2), 8)
	Mutfak.catma(k, Vector3(10.4, 0, 7.4), 9)
	Stage.rope_coil(k, Vector3(6.6, 0.03, 2.2), 0.44, 4.0, 0.038)
	Stage.rope_coil(k, Vector3(6.62, 0.1, 2.22), 0.4, 3.5, 0.038, Color("a8895a"))
	var ks: Array = []
	for i in 7:
		ks.append([Vector3(3.2 + 0.1 * (i % 3), 0.09, 0.34), Vector3(9.4 + 0.06 * ((i * 2) % 3), 0.05 + 0.1 * (i / 3), 0.6 + (i % 3) * 0.37 + 0.18 * (i / 6)), Color("6e5236").darkened(0.06 * ((i * 3) % 4)), Vector3(0, 86.0 + (i % 3) * 2.0, 0)])
	for i in ks.size():      # boyu z'ye uzanan istif: yan yana x'te
		ks[i][1] = Vector3(9.0 + (i % 3) * 0.37 + 0.18 * (i / 6), 0.05 + 0.1 * (i / 3), 0.9 + 0.05 * (i % 2))
	Mutfak.kalaslar(k, ks)
	Mutfak.kati(k, Vector3(1.2, 0.35, 3.3), Vector3(9.4, 0.17, 0.9))
	var hy: float = k.global_position.y
	var h := func(_x: float, _z: float) -> float: return hy
	var g := k.global_position
	for t: Array in [["straw", 0.16], ["camp_mud", 0.07], ["grass", 0.45], ["tall_grass", 0.03], ["pebble", 0.6]]:
		Nature.ground_detail(self, Rect2(g.x - 13.0, g.z - 4.0, 27.0, 20.0), t[0], t[1], 3260 + int(t[1] * 100.0), h,
			func(x: float, z: float) -> bool: return absf(x - g.x) > 3.4 or z - g.z > 7.0)


var _patlama := -99.0

## Atıştan sonra topçular siperliği yeniden kaldırır: "Barikat yarıldı!" denirken gedik namlunun ötesinde görünür (atışın kendi
## kapanışı 4,1 sn sürer, sonra açılır)
func _siperlik_ac() -> void:
	while is_inside_tree() and _t - _patlama < 4.2:
		await get_tree().process_frame
	if is_inside_tree() and phase in ["drill", "guns"]:
		walls.gun_screen(true, 0.6)


## "Hedef şu: gedikteki barikat": siperlik kalkar, Ali eliyle gösterir
func _hedef_goster() -> void:
	walls.gun_screen(true, 0.8)
	Stage.face(topcu, _gedik())
	topcu.emote("point")


func _guns() -> void:
	phase = "guns"
	await hud.fade_to(1.0, 0.6)
	await hud.card([[tr("UI_CH32O_AFTERNOON"), 26, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	# İkindi güneşi batıda, ordunun arkasında: surun ovaya bakan yüzü aydınlanır (şafak kurulumu güneşi şehrin üstüne koyup
	# 35 sn'de turuncuya çeviriyordu; gece ateşleri de yanıyordu)
	walls.moon.rotation_degrees = Vector3(-28.0, 12.0, 0.0)
	walls.moon.light_color = Color("ffdcae")
	if is_instance_valid(_back_bar):
		_back_bar.queue_free()
	# Topçunun 3.4 m önü: 5.7 m öteden, sırtı dönük konuşuyordu (sahneleme raporu). Namlu araya girmez.
	player.global_position = gun.position + Vector3(3.2, 0.05, 7.4)
	topcu.face_toward(player.global_position)
	player.face(topcu.global_position + Vector3(0, 1.5, 0))
	# Bölüm 17o: Koco'nun fustasını Tolga'nın güllesi vurduysa Ali onu nişancısı olarak hatırlar
	_marksman = GameState.flags.get("siege_gun_hit", false)
	if _marksman:
		_yamak_kur()      # perde açılmadan: yamaklar Ali konuşurken namlunun ağzında birden beliriyordu
	await hud.fade_to(0.0, 0.6)
	await hud.say("SPK_TOPCU", "D32O_TP_01_HIT" if _marksman else "D32O_TP_01")
	# Gerisi top doldurulurken söylenir (30 sn donuk dinleniyordu)
	sozler.ekle([["SPK_TOLGA", "D32O_T_TP1"], ["SPK_TOPCU", "D32O_TP_02", _hedef_goster]], {"konusan": topcu, "menzil": 16.0, "is": true,
		"gecerli": func() -> bool: return hits == 0})      # barikat dağıldıktan sonra "Hedef şu" denmez
	var l: Array = []
	# Bölüm 20o: soğutulmayan büyük top iki kez çatladıysa bugün susar; Tolga'nın şeridi namludaysa anılır
	_gun_line = "D32O_TP_URBAN"
	if int(GameState.flags.get("gun_cracks", 0)) >= 2:
		_gun_line = "D32O_TP_URBAN_CRACKED"
	elif GameState.flags.get("gun_tape_20o", false):
		_gun_line = "D32O_TP_URBAN_TAPED"
	l.append(["SPK_TOPCU", _gun_line])
	# Bölüm 10B: Urban'ın topuna Tolga ad koyduysa (patlamadıysa) Ali o adı duymuştur
	if GameState.flags.has("cannon_name") and not GameState.flags.get("big_bang", false):
		var n := clampi(int(GameState.flags["cannon_name"]), 0, 3) + 1
		l.append(["SPK_TOPCU", "D32O_TP_NAME_%d" % n])
		l.append(["SPK_TOLGA", "D32O_T_NAME_4" if n == 4 else "D32O_T_NAME"])
		_named_line = true
	sozler.ekle(l, {"konusan": topcu, "menzil": 16.0, "is": true})
	if not _kalan_soz.is_empty():
		sozler.ekle(_kalan_soz, {"one": -1, "is": true})
	if GameState.autotest:
		await sozler.bitsin()
	var late := GameState.autotest_variant == "late"
	for shot in SHOTS:
		phase = "drill"
		if GameState.autotest:      # oyuncu zaten topun başında: her atışta yeniden ışınlanmaz
			player.global_position = gun.position + Vector3(3.0, 0.05, 6.0)
			player.face(_gedik() + Vector3(0, 4.0, 0))
		gun_crew.objective_head = tr("UI_OBJ32O_LOAD") % [shot + 1, SHOTS]
		# Nişancı (17o): dolumu yamaklar yapar, Tolga yalnız nişan alır
		gun_crew.helped = _marksman
		drill.start(0.25 + shot * 0.1, 0.16)
		while drill.active:
			await get_tree().process_frame
		if GameState.autotest and late:
			_acc = 0.2
		hud.set_objective("")
		await _fire()
		_atis = shot + 1
		if hits >= 2:      # ASCI 44: iki isabet barikatı yarar; üçüncü doldurma yalnız ıskalayana (aynı iş üç kez sürüyordu)
			break
		if shot < SHOTS - 1:
			await _cool_step()
	phase = "guns"      # "drill" kalırsa söz sırası durur (_soz_dursun)
	await Stage.approach(topcu, player.global_position, 2.2, 1.6)
	Stage.oyuncu_don(player, _gedik() + Vector3(0, 3.0, 0), 0.8, 5.0)
	await hud.say("SPK_TOPCU", "D32O_TP_END_OK" if hits >= 2 else "D32O_TP_END_BAD")
	walls.gun_screen(false, 1.4)
	player.frozen = false
	sozler.ekle([["SPK_TOLGA", "D32O_T_GUNS"]], {"one": -2})
	await sozler.bitsin()
	player.frozen = true


func _fire() -> void:
	if not drill.physical:
		walls.fire_flash()
		Audio.sfx_at("sahi", gun, 2.5)
		Vfx.explosion(self, gun.position + Vector3(0, 1.6, -5.0), 1.6)
		player.shake(1.0)
		await get_tree().create_timer(1.6, false).timeout
	var hit := _acc >= 0.5
	var at := _gedik() + Vector3(randf_range(-1.5, 1.5) if hit else randf_range(-14, 14), 3.0 if hit else 1.0, 1.2 if hit else 6.0)
	if not sur.eski_mi and not hit:
		at.y = sur.dis_zemin_y(at.x, at.z) + 1.0      # ıskalayan gülle surun önüne (yeni sette teras eski zeminin 3,7 m altı)
	if drill.physical and drill.last_impact != Vector3.INF:
		at = drill.last_impact
	walls.impact(at)
	Audio.sfx_at("gulle_duvar", at, -6.5)
	_siperlik_ac()
	if hit:
		hits += 1
		walls.set_repair(maxi(0, LandWalls.STAGES - 2 - hits * 3))
		for y in _yamaklar:
			y.emote("cheer")
		await hud.say("SPK_TOPCU", "D32O_TP_HIT_1" if hits == 1 else "D32O_TP_HIT_2")
	elif not drill.physical or gun_crew.miss_dir == "long":
		await hud.say("SPK_TOPCU", "D32O_TP_MISS")      # "Uzun düştü … namluyu indir": yalnız gülle hedefi aştıysa
	else:
		await get_tree().create_timer(1.6, false).timeout      # kısa ve yandan ıskada yönü ekrandaki ölçü söyler


## 17o'nun nişancısına Ali iki yamak verir: biri barut kepçesiyle, biri tokmakla namlunun ağzında çalışır, nişanda
## namlunun önünden çekilirler. Yerler topun yerelinde (ağız z -4,6; siperlik z -6,5).
var _yamaklar: Array[Soldier] = []
const YAMAK_IS := [Vector3(1.8, 0, -5.5), Vector3(-1.8, 0, -5.5)]
const YAMAK_BEKLE := [Vector3(4.5, 0, -3.8), Vector3(-5.0, 0, -3.4)]


func _yamak_kur() -> void:
	for i in 2:
		var s := Soldier.new([Color("6a4a3a"), Color("8a6a4a")][i], "stand", ["azap", "turban"][i])
		s.set_meta("no_talk", true)
		add_child(s)
		s.global_position = gun.to_global(YAMAK_IS[i])
		Stage.face(s, gun_crew.muzzle.global_position)
		_yamaklar.append(s)
	gun_crew.on_help = _yamak_adim
	gun_crew.help_from = gun.to_global(Vector3(1.35, 1.25, -5.4))
	_yamak_adim("ball")


func _yamak_adim(adim: String) -> void:
	var agiz := gun_crew.muzzle.global_position
	var dik := Vector3(0.25, 3.0, 0.6)
	var yer := func(_x: float, _z: float) -> float: return gun.global_position.y
	if adim in ["powder", "aim"]:
		for i in 2:
			Stage.walk_on_ground(_yamaklar[i], gun.to_global((YAMAK_IS if adim == "powder" else YAMAK_BEKLE)[i]), yer, 2.4, agiz)
	gun_crew._crew_tool(_yamaklar[0], "powder_ladle", agiz if adim in ["powder", "wad"] else dik, adim in ["powder", "wad"])
	gun_crew._crew_tool(_yamaklar[1], "rammer", agiz if adim == "ram" else dik, adim == "ram")
	for t in _yamaklar[1].find_children("Tool_rammer", "Node3D", true, false):
		t.set_meta("tool_ram", adim == "ram")


func _cool_step() -> void:
	phase = "cool"
	walls.gun_screen(false, 1.2)      # namlu soğurken topçular siperliğin ardında
	_cool = 0.0
	player.frozen = false
	hud.set_objective(tr("UI_OBJ32O_COOL_B"), gun.global_position + Vector3(0, 2.4, 0))
	Stage.approach(topcu, player.global_position, 2.2, 1.8)      # "soğut" emrini Tolga'nın yanına gelirken verir (6.5 m öteden)
	hud.bark("SPK_TOPCU", "D32O_TP_COOL", 3.5, true)      # emir iki satırın arasına girer; söylenirken testi elde, iş başlar
	_karsi_ates()
	# Yağ testisi elde (20o'daki gibi; "[E basılı] Yağ dök" derken eli boştu)
	var jug := Node3D.new()
	player.camera.add_child(jug)
	jug.position = Vector3(0.05, -0.36, -0.62)
	Props.cyl(jug, 0.07, 0.16, Vector3.ZERO, Color("a8683a"), Vector3.ZERO, 8, 0.05)
	Props.cyl(jug, 0.025, 0.06, Vector3(0, 0.1, 0), Color("8a5430"), Vector3.ZERO, 6)
	Props.strip_outlines(jug)
	EsyaModel.degistir(jug, "esya_toprak_comlek", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0), "y": "merkez", "golge": false})
	player.free_hold = jug.position + Vector3(-0.06, 0.0, 0.04)
	Carry.attach(player, jug, {"weight": 0.3})
	var t := 0.0
	var limit := 14.0
	# 20o'daki ibre: namlunun sıcağı görünür (yalnız dolan çubuk vardı); tunç soğurken tıkırdar, namludan duman tüter
	var ibre: Control = IsiIbresi.new()
	hud.add_child(ibre)
	ibre.place_bottom()
	var tik := 1.2
	var duman := 0.0
	while _cool < COOL_TIME and t < limit:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var near := player.global_position.distance_to(gun.global_position + Vector3(0, 0, -1.0)) < 5.0
		hud.set_prompt(tr("UI_PROMPT20O_COOL") if near else "")
		if (near and Input.is_action_pressed("interact")) or GameState.autotest:
			_cool += dt
			jug.rotation_degrees.x = -35.0           # testi eğilir, yağ dökülür
			if fmod(_cool, 0.8) < dt:
				Vfx.steam(self, gun.global_position + Vector3(randf_range(-0.6, 0.6), 1.9, randf_range(-3.0, -0.5)), false, 1.5)
				Audio.sfx_at("cizir", gun, -8.0)
			ibre.bas = true
		else:
			jug.rotation_degrees.x = 0.0
			ibre.bas = false
		var isi := clampf(1.0 - _cool / COOL_TIME, 0.0, 1.0)
		ibre.isi = isi
		ibre.kalan = ceili(limit - t)
		tik -= dt * (0.5 + 2.5 * isi)
		if tik <= 0.0:
			tik = randf_range(0.8, 1.6)
			Audio.sfx_at("demir_kucuk", gun, -13.0 + 7.0 * isi + 1.5, randf_range(1.28, 1.52))
		duman -= dt
		if duman <= 0.0 and isi > 0.35:
			duman = 1.1
			TuncCatlak.tuter(self, gun.global_position + Vector3(randf_range(-0.5, 0.5), 2.7, randf_range(-3.4, 0.0)), 1.8, 2.5)
	ibre.queue_free()
	hud.set_prompt("")
	hud.set_objective("")
	player.free_hold = Vector3.INF
	jug.queue_free()
	player.frozen = true
	if not Stage.fast():      # yerine döner: nişan halkasının içinde, oyuncunun yolunda duruyordu
		Walker.go(topcu, gun.position + Vector3(4.8, 0, 4.4), 1.7)
	if _cool < COOL_TIME:
		# Çatlak görünür: namlunun omzunda kor gibi açılır, sonraki atışlarda duman sızdırır (yalnız sözle haber veriliyordu)
		await TuncCatlak.an(self, gun, cracks, player)
		cracks += 1
		player.face(topcu.global_position + Vector3(0, 1.5, 0))
		await hud.say("SPK_TOPCU", "D32O_TP_CRACK")      # Ali'nin bataryası: çatlak onun namlusunda (Urban öbür bataryada)


## Namlu soğurken surdan karşılık gelir: ıslık, bataryanın yanına düşen küçük gülle, toprak ve sarsıntı (zararsız)
func _karsi_ates() -> void:
	await get_tree().create_timer(0.9, false).timeout
	if phase != "cool":
		return
	var y := gun.global_position + Vector3(-9.5, 0.0, -5.0)
	sur_er.gulle(y, 1.2)       # kule tepesindeki küçük top parlar, gülle havada görünür
	await get_tree().create_timer(0.4, false).timeout
	Audio.sfx("top_uzak", -3.5, 1.12)
	await get_tree().create_timer(0.8, false).timeout
	if phase != "cool":
		return
	Vfx.explosion(self, y + Vector3(0, 0.4, 0), 0.7)
	Vfx.dust(self, y + Vector3(0, 0.3, 0), 1.8)
	Audio.sfx_at("gulle_yer", y, 0.5, 0.90)
	player.shake(0.55)


# ---------------------------------------------------------------- 4. iftar, ateşler, Sultan

func _evening() -> void:
	Audio.ambience("night_camp")      # akşam: gece ordugâhı (bölümde ortam sesi yoktu)
	Audio.music("camp_night")
	phase = "fires"
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH32O_DUSK"), 26, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	walls.field.bombard = false
	assault.sustur()      # yakındaki bataryalar ve mancınıklar da susar: iftarda ve "Sükût!" denirken top patlıyor, taş sura iniyordu
	# _guns'taki ağarma (make_dawn: 35 sn'lik dawn_to) hâlâ sürüyordu ve geceyi her karede gündüze geri çeviriyordu.
	# Önce gündüzü bitirip (make_day ağarmayı iptal eder) sonra geceye geçilir.
	walls.make_day()
	_aksam_goku()
	for s in _marangoz:      # akşam iş biter: çekiçler bırakılır
		if is_instance_valid(s):
			s.drop_tools()
			s.rig.activity = ""
	_arife_kur()
	player.global_position = KADRI_POT + Vector3(0.2, 0.05, -1.9)
	player.face(kadri.global_position + Vector3(0, 1.4, 0))
	var tas := _iftar_tasi()
	await hud.fade_to(0.0, 0.8)
	sozler.ekle([["SPK_KADRI", "D32O_K_IFTAR"], ["SPK_TOLGA", "D32O_T_IFTAR"], ["SPK_HERALD", "D32O_TL_04"]])
	await _iftar(tas)
	player.frozen = false
	_update_objective()
	var t := 0.0
	var limit := 120.0
	while fires_lit < FIRES and t < limit:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest and fmod(t, 0.8) < get_process_delta_time() * 3.0:
			if not torch_lit:
				_on_interact("kadri")
			else:
				var n := _next_fire()
				if n:
					player.global_position = n.global_position + Vector3(0, 0.05, 1.8)
					_on_interact("fire_%d" % _fire_spots.find(n))
	# Yakılmayanları yan bölük yakar
	for i in FIRES:
		if not _fire_spots[i].has_meta("lit"):
			_fire_spots[i].set_meta("lit", true)
			_fire_lights.append(Night.campfire(self, _fire_spots[i].global_position, 1.0, false))
			_ordugah_isigi(i + 1)
	hud.set_objective("")
	_drop_carry()
	if _aksam_tw and _aksam_tw.is_valid():      # Sultan gelirken gece tamamdır
		_aksam_tw.set_speed_scale(8.0)
	for d in _ikili:
		_ikili_sussun(d)
	Audio.intensity(1, "walls_night")
	await hud.say("SPK_NIHAT", "D32O_N_LIGHTS")
	await _sultan()


## Gün batımı: gök alacakaranlıktan geceye, ateşler yakılırken yavaş yavaş kararır ("Güneş battı!" denirken yıldızlı zifiri geceydi)
const AKSAM_SN := 55.0
var _aksam_tw: Tween

func _aksam_goku() -> void:
	if _night_env.is_empty():
		_make_night(0.01)
		return
	var e := walls.env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	Look.refresh(walls.env)
	walls.field.set_mode("night")
	for l in _night_lights:
		if is_instance_valid(l):
			(l as OmniLight3D).light_energy = _night_lights[l]
	var n := _night_env
	var gece: Color = n["top"]
	var tw := create_tween().set_parallel()
	_aksam_tw = tw
	tw.tween_property(sm, "sky_top_color", gece, AKSAM_SN).from(gece.lerp(Color("46609c"), 0.75))
	tw.tween_property(sm, "sky_horizon_color", n["hor"], AKSAM_SN).from(Color("d98c5c"))
	tw.tween_property(sm, "ground_horizon_color", n["gh"], AKSAM_SN).from(Color("7c5a4c"))
	tw.tween_property(e, "ambient_light_color", n["amb"], AKSAM_SN).from(Color("b09a9c"))
	tw.tween_property(e, "ambient_light_energy", n["amb_e"], AKSAM_SN).from(lerpf(float(n["amb_e"]), 0.6, 0.5))
	tw.tween_property(e, "fog_light_color", n["fog"], AKSAM_SN).from(Color("9a7a6c"))
	tw.tween_property(e, "fog_density", n["fog_d"], AKSAM_SN).from(0.0032)
	# Güneş ufkun altında: önce son sıcak ışık söner, sonra ay kendi yerine doğru ufuktan yükselir (disk ışığın yönündedir)
	var ay: Vector3 = n["moon_r"]
	walls.moon.rotation_degrees = Vector3(3.0, 12.0, 0.0)
	walls.moon.light_color = Color("ffb27a")
	walls.moon.light_energy = 0.0
	# Batan güneşin ufuktaki son ışığı: yüzler dümdüz aydınlanmasın (gölgesiz, yarı yolda söner)
	var son := DirectionalLight3D.new()
	son.rotation_degrees = Vector3(-9.0, 12.0, 0.0)
	son.light_color = Color("ff9e62")
	son.light_energy = 0.5
	son.shadow_enabled = false
	son.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(son)
	var sn := son.create_tween()
	sn.tween_property(son, "light_energy", 0.0, AKSAM_SN * 0.45)
	sn.tween_callback(son.queue_free)
	var dog := create_tween()
	dog.tween_interval(AKSAM_SN * 0.35)
	dog.tween_callback(func():
		walls.moon.light_color = n["moon_c"]
		walls.moon.rotation_degrees = Vector3(4.0, ay.y, ay.z))
	dog.tween_property(walls.moon, "rotation_degrees", ay, AKSAM_SN * 0.6).set_trans(Tween.TRANS_SINE)
	dog.parallel().tween_property(walls.moon, "light_energy", n["moon_e"], AKSAM_SN * 0.6)


## Kadri'nin uzattığı su tası: geniş kenarlı bakır tas, kenarında iki hurma (çorba kâsesi modelinin çorbası görünüyordu)
func _iftar_tasi() -> Node3D:
	var t := Node3D.new()
	var pr: Array[Vector2] = [Vector2(0.001, -0.036), Vector2(0.036, -0.036), Vector2(0.062, -0.022), Vector2(0.076, 0.004), Vector2(0.08, 0.028), Vector2(0.106, 0.035),
		Vector2(0.106, 0.039), Vector2(0.079, 0.032), Vector2(0.073, 0.004), Vector2(0.058, -0.018), Vector2(0.001, -0.03)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pr.size() - 1:
		for k in 28:
			var q: Array = []
			for c: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a := TAU * float(c[1]) / 28.0
				var v: Vector2 = pr[c[0]]
				q.append(Vector3(cos(a) * v.x, v.y, sin(a) * v.x))
			for v: Vector3 in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("a8683c")
	mt.metallic = 0.55
	mt.roughness = 0.38
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mt
	t.add_child(mi)
	var su := Props.cyl(t, 0.0755, 0.003, Vector3(0, 0.014, 0), Color("6f8f98"), Vector3.ZERO, 24)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.50, 0.62, 0.66, 0.62)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.06
	sm.metallic_specular = 0.8
	su.material_override = sm
	for i in 2:
		var a := deg_to_rad(38.0 + 30.0 * i)
		var h := Props.ball(t, 0.0115, Vector3(cos(a) * 0.093, 0.047, sin(a) * 0.093), Color("4a2412"), Vector3(1.0, 0.9, 1.9), 10)
		h.rotation.y = -a
		h.name = "Hurma%d" % i
	Props.strip_outlines(t)
	if kadri.rig:
		kadri.rig.hold_item(t, false, false)
	else:
		add_child(t)
	return t


## "Bir hurma, bir yudum su": Kadri tası uzatır, Tolga iki eliyle alır, hurmaları yer, suyu içer (iftar yalnız sözdeydi)
func _iftar(t: Node3D) -> void:
	if Stage.fast() or not is_instance_valid(t):
		if kadri.rig:
			kadri.rig.release_item()
		if is_instance_valid(t):
			t.queue_free()
		return
	await get_tree().create_timer(1.5, false).timeout
	var once := player.camera.global_transform * Vector3(0.0, -0.3, -0.62)
	kadri._uzat(once, 0.45)
	await get_tree().create_timer(0.45, false).timeout
	if not is_instance_valid(t):
		return
	var g := t.global_transform
	t.get_parent().remove_child(t)
	player.camera.add_child(t)
	t.global_transform = g
	kadri.rig.release_item()
	var al := t.create_tween().set_parallel()
	al.tween_property(t, "position", Vector3(0.0, -0.27, -0.5), 0.4).set_trans(Tween.TRANS_SINE)
	al.tween_property(t, "quaternion", Quaternion.IDENTITY, 0.4)
	await al.finished
	kadri._uzat_birak(0.4, true)
	player.avuclarla(Vector3(-0.058, -0.05, 0.02), Vector3(0.058, -0.05, 0.02), t)
	for i in 2:
		await get_tree().create_timer(0.45, false).timeout
		var h := t.get_node_or_null("Hurma%d" % i) as Node3D
		if h:      # hurma ağza gider
			var ye := h.create_tween()
			ye.tween_property(h, "position", Vector3(0.0, 0.2, 0.34), 0.32).set_trans(Tween.TRANS_SINE)
			ye.tween_callback(h.queue_free)
	await get_tree().create_timer(0.8, false).timeout
	var ic := t.create_tween()
	ic.tween_property(t, "position", Vector3(0.0, -0.13, -0.3), 0.45).set_trans(Tween.TRANS_SINE)
	ic.parallel().tween_property(t, "rotation:x", deg_to_rad(38.0), 0.45)
	ic.tween_callback(Audio.sfx.bind("tea_sip", -9.0, 0.9))
	ic.tween_interval(0.9)
	ic.tween_property(t, "position", Vector3(0.0, -0.6, -0.42), 0.4).set_trans(Tween.TRANS_SINE)
	ic.parallel().tween_property(t, "rotation:x", 0.0, 0.3)
	await ic.finished
	player.release_both()
	t.queue_free()


## "Her çadırın önünde meşale, her bölüğün başında ateş": oyuncu ateş yaktıkça ordugâh sıra sıra aydınlanır, altıncıda sırtlar boydan
## boya ışır. Yalnız parıltı (sırada iki çizim), gerçek ışık yok.
func _ordugah_isigi(sira: int) -> void:
	var f := walls.field as Node3D
	if f == null or f.has_node("Aksam%d" % sira):
		return
	var k := Node3D.new()
	k.name = "Aksam%d" % sira
	f.add_child(k)
	var rn := RandomNumberGenerator.new()
	rn.seed = 3280 + sira
	var alev: Array = []
	var hale: Array = []
	# İlk iki sıra topçu ordugâhının çadırları önünde meşale, sonrakiler geriye ve sırtlara doğru bölük ateşleri
	var z0: float = [136.0, 140.0, 156.0, 176.0, 204.0, 246.0][clampi(sira - 1, 0, 5)]
	var genis: float = [56.0, 74.0, 110.0, 150.0, 200.0, 260.0][clampi(sira - 1, 0, 5)]
	var n: int = [9, 12, 18, 26, 38, 60][clampi(sira - 1, 0, 5)]
	for i in n:
		var x := lerpf(-genis, genis, (i + rn.randf_range(0.15, 0.85)) / n) + 8.0
		var z := z0 + rn.randf_range(-5.0, 5.0) * (1.0 + sira * 0.35)
		var y: float = SiegeField.surf(x, z)
		var boy := rn.randf_range(0.8, 1.15) * (0.8 if sira <= 2 else 1.1 + sira * 0.28)
		var yer := Vector3(x, y + (1.75 if sira <= 2 else 0.05), z)
		alev.append(Transform3D(Basis.from_scale(Vector3(boy * 0.6, boy, boy * 0.6)), yer))
		hale.append(Transform3D(Basis.from_scale(Vector3.ONE * boy * 3.4), yer + Vector3(0, boy * 0.45, 0)))
		if sira <= 2:
			Props.cyl(k, 0.035, 1.8, Vector3(x, y + 0.88, z), Color("4a3020"), Vector3.ZERO, 6)
	Flame.scatter_flames(k, alev, 1.5)
	Flame.scatter_glows(k, hale, 0.55, Color("ffd890"), Color("ff7a20"))


## Ateş başında ayakta konuşan ikili susar: ateşin yanında yola, sura döner. Donmuş kopyalar olduğundan yalnız göz görmezken değişir
func _ikili_degis(d: Dictionary) -> void:
	d["sustu"] = true
	(d["kok"] as Node3D).visible = false
	(d["sus"] as Node3D).visible = true


func _ikili_gorunur(d: Dictionary) -> bool:
	var c := get_viewport().get_camera_3d()
	var p: Vector3 = d["yer"] + Vector3(0, 1.2, 0)
	return c != null and c.global_position.distance_to(p) < 45.0 and (c.is_position_in_frustum(p) or c.is_position_in_frustum(p + Vector3(0.9, 0, 0)) or c.is_position_in_frustum(p - Vector3(0.9, 0, 0)))


func _ikili_sussun(d: Dictionary) -> void:
	while is_inside_tree() and not d["sustu"]:
		if not _ikili_gorunur(d):
			_ikili_degis(d)
			return
		await get_tree().create_timer(0.15, false).timeout


## "Herkes bölüğüne!": bakışın yeni yönündeki en yakın iki ikili gerçekten yürüyüp gider, ötekiler susmuş durur
func _boluge() -> void:
	var l := _ikili.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["yer"] as Vector3).distance_to(player.global_position) < (b["yer"] as Vector3).distance_to(player.global_position))
	var giden := 0
	for d: Dictionary in l:
		if giden < 2 and _ikili_gorunur(d) and (d["yer"] as Vector3).distance_to(player.global_position) < 26.0:
			giden += 1
			d["sustu"] = true
			(d["kok"] as Node3D).visible = false
			(d["sus"] as Node3D).visible = false
			for k in 2:
				var sp: Dictionary = d["sp"][k]
				var er := Person.new({"coat": sp["coat"], "pants": Color("3a3028"), "hat": sp["hat"], "mustache": true, "beard": sp["hat"] == "turban", "skin": Color("d9a07a")})
				er.set_meta("no_talk", true)
				add_child(er)
				er.global_transform = d["xf"][k]
				_gider(er, 1.6 + giden * 0.5 + k * 0.4)
		elif not d["sustu"]:
			_ikili_degis(d)


func _gider(er: Person, bekle: float) -> void:
	await get_tree().create_timer(bekle, false).timeout
	if is_instance_valid(er):
		er.leave(er.global_position + Vector3(randf_range(-1.5, 1.5), 0, -5.0), 24.0, 3.6)


## Sultan geçerken yakındaki ateş başındakiler ayağa kalkıp ona döner, eğilir; uzaklaşınca işlerine dönerler (kimse aldırmıyordu)
func _saygi_tick() -> void:
	if not is_instance_valid(horse):
		return
	for p in _arife:
		var dx := horse.global_position.x - p.global_position.x
		if dx > -13.0 and dx < 9.0:
			if not p.has_meta("saygi"):
				p.set_meta("saygi", true)
				p.set_activity("")
				p.look_target = sultan
			if absf(dx) < 11.0:
				p.rotation.y = lerp_angle(p.rotation.y, atan2(dx, horse.global_position.z - p.global_position.z), minf(get_process_delta_time() * 3.0, 1.0))
			if dx > -4.0 and not p.has_meta("egildi"):
				p.set_meta("egildi", true)
				p.emote("bow")
		elif dx >= 9.0 and p.has_meta("saygi") and not p.has_meta("oturdu"):
			p.set_meta("oturdu", true)
			p.look_target = null
			var isi: Array = p.get_meta("isi")
			var y0 := p.rotation.y
			var tw := p.create_tween()
			tw.tween_interval(randf_range(0.5, 2.5))
			tw.tween_method(func(u: float) -> void: p.rotation.y = lerp_angle(y0, isi[1], u), 0.0, 1.0, 0.8)
			tw.tween_callback(p.set_activity.bind(isi[0]))


func _sultan() -> void:
	phase = "sultan"
	horse = Horse.new(Color("e4e0d8"), Color("b3262d"), "at_sultan")
	add_child(horse)
	sultan = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	sultan.set_meta("spk", "SPK_FATIH")
	horse.mount(sultan)
	var from := Vector3(-34.0, O.y, FIRE_Z - 3.5)
	var to := Vector3(34.0, O.y, FIRE_Z - 3.5)
	horse.position = from
	horse.rotation.y = PI * 0.5
	# Son ateşin ötesinde karanlığa karışır: gözün önünde silinmez (kare çekilince at duruyor, dördü birden yok oluyordu)
	var cik := Vector3(75.0, O.y, FIRE_Z - 3.5)
	var guards: Array = []
	for k in 2:
		var g := Soldier.new(Color("b3262d"), "stand", "bork")
		g.position = from + Vector3(-2.0 - k * 1.6, 0, -1.2 + k * 2.4)
		g.rotation.y = PI * 0.5
		add_child(g)
		g.equip("spear")
		guards.append(g)
	hud.bark("SPK_SOLDIER", "D32O_S_SULTAN", 3.0)
	var target := Node3D.new()
	sultan.add_child(target)
	target.position = Vector3(0, 1.4, 0)
	hud.set_objective(tr("UI_OBJ32O_PHOTO"), from + Vector3(0, 2.6, 0))
	cam = TespitCam.new(player, hud, target, "siege32o")
	hud.add_child(cam)
	cam.max_dist = 40.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var dur := 26.0
	horse.speed = from.distance_to(to) / dur      # adım boyu gidilen yolla aynı (1,4 idi, at 2,6 ile kayıyordu)
	var t := 0.0
	var said := 0
	while t < dur:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var p := from.lerp(to, t / dur)
		horse.position = p
		YolAc.yana_al(player, horse.global_position, to - from, dt, {"en": 1.9})      # at ve muhafızlar oyuncunun içinden geçiyordu
		_saygi_tick()
		for k in guards.size():
			(guards[k] as Node3D).position = p + Vector3(-2.0 - k * 1.6, 0, -1.2 + k * 2.4)
		hud.set_objective(tr("UI_OBJ32O_PHOTO"), p + Vector3(0, 2.6, 0))
		if said == 0 and t > 4.0:
			hud.bark("SPK_FATIH", "D32O_F_01", 5.0)
			said = 1
		elif said == 1 and t > 11.0:
			hud.bark("SPK_FATIH", "D32O_F_02", 5.0)
			said = 2
		if GameState.autotest and t > 7.0 and not cam.done:
			player.global_position = p + Vector3(0, 0.05, 8.0)
			player.face(p + Vector3(0, 2.0, 0))
		if cam.done and t > 14.0:
			break
	_sultan_gider(guards, cik)
	cam.stop()
	hud.set_objective("")
	# Sözler serbestken akar, baş bir kez ateşlerin arasından giden Sultan'a döner (24 sn donuk, boş göğe bakılıyordu)
	Stage.oyuncu_don(player, horse.global_position + Vector3(12.0, 1.7, 0), 1.2)
	if not _photo.is_empty():
		sozler.ekle([["SPK_NIHAT", "D32O_N_PHOTO"]])
	# Üç gün önceki 43 (otağda dron): Sultan'ın kararı ne oldu; yoksa 12'nin ya da genel satırın
	var o43 := Siege.outcome(43)
	var met: bool = "chapter_outcomes" in GameState and (GameState.chapter_outcomes as Dictionary).has(12)
	var key := "D32O_T_SULTAN_43_BAD" if o43 == "43O.2" else ("D32O_T_SULTAN_43" if o43 == "43O.1" else ("D32O_T_SULTAN" if met else "D32O_T_SULTAN_ALT"))
	sozler.ekle([["SPK_TOLGA", key]])
	await sozler.bitsin()


## Sultan ve muhafızları aynı hızla son ateşin ötesine gider; karanlıkta, kamera bakmazken ya da 45 m'den uzakta silinirler
func _sultan_gider(guards: Array, cik: Vector3) -> void:
	var at := horse
	var hiz := maxf(at.speed, 1.2)
	at.speed = hiz
	while is_instance_valid(at) and at.is_inside_tree() and at.position.x < cik.x:
		await get_tree().process_frame
		if get_tree().paused or not is_instance_valid(at):
			continue
		at.position.x += hiz * get_process_delta_time()
		YolAc.yana_al(player, at.global_position, Vector3.RIGHT, get_process_delta_time(), {"en": 1.9})
		_saygi_tick()
		for k in guards.size():
			(guards[k] as Node3D).position = at.position + Vector3(-2.0 - k * 1.6, 0, -1.2 + k * 2.4)
	while is_instance_valid(at) and at.is_inside_tree() and get_viewport().get_camera_3d() != null and get_viewport().get_camera_3d().is_position_in_frustum(at.global_position + Vector3(0, 1.2, 0)) \
			and at.global_position.distance_to(player.global_position) < 45.0:
		await get_tree().create_timer(0.4, false).timeout
	if is_instance_valid(at):
		at.queue_free()
	for g in guards:
		if is_instance_valid(g):
			g.queue_free()


var _hasan_go := false


var _arife: Array[Person] = []
var _ikili: Array = []            # ateş başında ayakta konuşan ikililer: {yer, kok (konuşan), sus (susmuş), sp, xf, sustu}

## Hücumdan önceki gece, ateşlerin başı: okuyan, yontan, sura bakan askerler ve çatılmış silahlar. Hasan'ın ateşine giden yol (sultanın
## geçtiği yerden 70 m'ye varıyor) boş karanlıktı; şimdi her ateşte biri var, yanına varınca başını kaldırır, istersen konuşur.
func _arife_kur() -> void:
	# [ateş, ateşe göre x, z, iş, baktığı yer (true: sur), renk, başlık, sakal]
	for a: Array in [[0, -1.25, 1.25, "read_ground", false, "5a4a3a", "turban", true], [0, 1.2, 1.4, "sit_ground", false, "8a6a4a", "bork", false],
			[1, -1.5, 0.9, "whittle", false, "6a4a3a", "turban", true], [1, 2.0, 1.1, "arms_folded", true, "7a2a24", "bork", false],
			[2, -1.3, 1.3, "sit_ground", false, "4a5a4a", "turban", false], [3, 1.3, 1.3, "whittle", false, "7a5a3a", "bork", true],
			[3, -1.3, 1.45, "sit_ground", false, "3a4a5a", "turban", true], [4, 1.25, 1.4, "read_ground", false, "6a5a44", "turban", true],
			[5, -1.4, 1.1, "sit_ground", false, "8a3a2a", "bork", false]]:
		var f: Vector3 = _fire_spots[a[0]].global_position
		var p := Person.new({"coat": Color(a[5]), "pants": Color("e8e0d0"), "hat": a[6], "mustache": true, "beard": a[7], "skin": Color("c89070")})
		p.position = f + Vector3(a[1], 0, a[2])
		add_child(p)
		p.face_toward(p.position + (Vector3(0, 0, -5) if a[4] else Vector3(f.x - p.position.x, 0, f.z - p.position.z)))
		p.set_activity(a[3])
		p.set_meta("isi", [a[3], p.rotation.y])
		_arife.append(p)
		if a[3] == "whittle":      # yontan er kütüğe oturur (havada oturuyordu)
			var ark := Vector3(p.position.x - f.x, 0, p.position.z - f.z).normalized()
			var yan := ark.cross(Vector3.UP)
			var ot := p.position + ark * 0.04 + Vector3(0, 0.17, 0)
			Mutfak.direkler(self, [[ot - yan * 0.62, ot + yan * 0.5, 0.2]], Color("5e4a34"), 700 + int(a[0]))
	# Hasan ve ateşi baştan orada: Sükût'tan sonra oyuncunun gözü önünde yoktan beliriyordu
	_hasan_fire = Night.campfire(self, HASAN_FIRE, 0.7)
	hasan.visible = true
	hasan.set_activity("sit_ground")
	for k: Array in [[2, 2.7, 1.9], [4, -2.6, 2.1]]:
		Mutfak.catma(self, _fire_spots[k[0]].global_position + Vector3(k[1], 0, k[2]), 3 + int(k[0]))
	_ates_esya()


## Ateşlerin çevresi yaşanan yer: oturanın altında kilim, közün yanında bakraç ve testi, kâseler, odun yığını, heybe, dayalı kalkan;
## ateşlerin arasında ayakta konuşan ikişer er (ocaklar çıplak toprakta tek başınaydı). Yalnız görünüş, çarpışmasız.
func _ates_esya() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3232
	var kok := Node3D.new()
	kok.name = "AtesEsya"
	add_child(kok)
	for p in _arife:
		if p.activity in ["sit_ground", "read_ground"]:
			GModel.koy(kok, "ordugah_kilim_yatak", p.position + Vector3(0, 0.012, 0), rad_to_deg(p.rotation.y) + rn.randf_range(-9, 9), {"ayak": Vector2(1.5, 0.85), "kat": "kumas"})
	var kut: Array = []
	var ayakta: Array = []
	_ikili.clear()
	for i in _fire_spots.size():
		var f: Vector3 = _fire_spots[i].global_position
		var yer := func(a: float, r: float, y := 0.0) -> Vector3: return f + Vector3(cos(deg_to_rad(a)) * r, y, sin(deg_to_rad(a)) * r)
		var don := rn.randf_range(-10.0, 10.0)
		Mutfak.esya(kok, "esya_kazan", yer.call(172.0 + don, 0.98), Vector3(0.36, 0.28, 0.36), rn.randf() * 360.0)
		Mutfak.esya(kok, "esya/el/esya_testi", yer.call(84.0 + don, 1.62), Vector3(0.23, 0.38, 0.23), rn.randf() * 360.0)
		for a: float in [74.0, 101.0]:
			Mutfak.esya(kok, "esya/el/esya_corba_kasesi", yer.call(a + don, 1.2 + rn.randf_range(-0.08, 0.1)), Vector3(0.17, 0.075, 0.17), rn.randf() * 360.0)
		for s in 6:      # odun yığını: üç, iki, bir
			var kat := 0 if s < 3 else (1 if s < 5 else 2)
			var c: Vector3 = yer.call(-28.0 + don, 2.0, 0.075 + kat * 0.125)
			var t := Vector3(cos(0.6 + i), 0, sin(0.6 + i))
			var yan := Vector3(-t.z, 0, t.x) * ((s - int([0, 3, 5][kat]) - (2 - kat) * 0.5) * 0.155)
			kut.append(Mutfak.direk(c + yan - t * 0.36, c + yan + t * (0.36 + rn.randf_range(-0.05, 0.05)), 0.07, rn.randf() * 3.0))
		Mutfak.esya(kok, "esya_barut_torbasi", yer.call(122.0 + don, 2.35), Vector3(0.5, 0.42, 0.36), rn.randf() * 360.0, {"doygunluk": 0.45, "ton": [Color(0.8, 0.62, 0.5), Color(0.62, 0.66, 0.56)][i % 2]})
		if i % 2 == 1:
			Mutfak.catma(kok, yer.call(62.0 + don, 2.9), 20 + i)
		var o: Vector3 = yer.call([52.0, 118.0][i % 2], 3.9)      # ayaktakiler: yüz yüze iki er
		var e := Vector3(0.7, 0, 0).rotated(Vector3.UP, rn.randf() * TAU)
		var iki: Array = []
		var sus: Array = []
		for s: float in [-1.0, 1.0]:
			var q := o + e * s
			var sp: Dictionary = ([Scenery._H_KIRMIZI, Scenery._H_AZAP, Scenery._H_MAVI, Scenery._H_YESIL, Scenery._H_AZAP][(i * 2 + int(s > 0.0)) % 5] as Dictionary).duplicate()
			# Göğe bakan ikili yok: Sultan önünden geçerken gökyüzünü gösteriyorlardı (24o'nun tutulmasında yeri var)
			sp["pose"] = [["sohbet_iki_el", "sohbet_dinle"], ["sohbet_el", "sohbet_gul"], ["sohbet_dinle", "sohbet_el"]][i % 3][int(s > 0.0)]
			iki.append([Transform3D(Basis(Vector3.UP, atan2(o.x - q.x, o.z - q.z)), q), sp])
			var sp2 := sp.duplicate()
			sp2["pose"] = "arms_folded" if (i + int(s > 0.0)) % 3 == 0 else ""
			sus.append([Transform3D(Basis(Vector3.UP, PI + rn.randf_range(-0.35, 0.35)), q), sp2])
		ayakta.append_array(iki)
		var d := {"yer": o, "sustu": false, "sp": [iki[0][1], iki[1][1]], "xf": [iki[0][0], iki[1][0]], "kok": Node3D.new(), "sus": Node3D.new()}
		for ad: String in ["kok", "sus"]:
			kok.add_child(d[ad])
		Crowd.idle_vary(Crowd.place(d["kok"], iki, false, false), {"max_mm": 2, "turn": 0.25})
		Crowd.place(d["sus"], sus, false, false, null, "saf")      # Sultan geçerken susarlar
		(d["sus"] as Node3D).visible = false
		_ikili.append(d)
	Mutfak.coklu(kok, "esya/el/esya_kutuk", kut)
	Crowd.yumusak(kok, ayakta)
	var h := func(_x: float, _z: float) -> float: return O.y
	var orta := (_fire_spots[0].global_position + _fire_spots[-1].global_position) * 0.5
	var kutu := Rect2(orta.x - 30.0, orta.z - 5.0, 60.0, 14.0)
	for k: Array in [["straw", 0.12], ["camp_mud", 0.06], ["grass", 0.5], ["pebble", 0.5]]:
		Nature.ground_detail(kok, kutu, k[0], k[1], 3240 + int(k[1] * 100.0), h)


## Sükût: ateşler kısılır, ordu susar. Hasan'ın ateşi; seçim 26o'nun ilk Hasan repliğini belirler.
func _silence() -> void:
	phase = "silence"
	# "Sükût!" diye ordugâhı dolaşan yeniçeri oyuncunun önünden geçer: kartta stüdyo kopyası değil kendisi görünür
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	# Yandan, kadrajın dışından yürüyerek gelir (5 m önde yoktan beliriyordu); sözü gelince söyler. Duracağı yer ve yolu ateşlerden
	# ve insanlardan uzak seçilir (başka bir yeniçerinin içine girip duruyordu)
	var dolu: Array = []
	for d in _ikili:
		dolu.append_array([(d["xf"][0] as Transform3D).origin, (d["xf"][1] as Transform3D).origin])
	for p in _arife:
		dolu.append(p.global_position)
	for n in _fire_spots:
		dolu.append(n.global_position)
	var at := Vector3.INF
	var dur := Vector3.INF
	var iyi := -INF
	for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1]:
		for s: float in [1.0, -1.0]:
			var f := fwd.rotated(Vector3.UP, a)
			var b := player.global_position + f * 2.3
			var c := b + fwd.cross(Vector3.UP) * s * 11.0 + f * 1.0
			var bos := 9.0
			for q: Vector3 in dolu:
				var y := Geometry3D.get_closest_point_to_segment(Vector3(q.x, b.y, q.z), b, c)
				bos = minf(bos, Vector2(q.x - y.x, q.z - y.z).length())
			if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(b + Vector3(0, 1.2, 0), c + Vector3(0, 1.2, 0))).is_empty():
				bos -= 3.0
			var puan := minf(bos, 1.4) - absf(a) * 0.1
			if puan > iyi:
				iyi = puan
				at = c
				dur = b
	# Ordugâh düzdür: zemin aşağı ışınla aranınca sepet siperin tepesi bulunuyor, yeniçeri havada yürüyordu
	at.y = O.y
	dur.y = O.y
	var crier := Person.new(PortraitLooks.look("SPK_JANISSARY")["p"])
	crier.set_meta("spk", "SPK_JANISSARY")
	crier.position = at
	add_child(crier)
	for _i in 3:      # oyuncu o arada serbesttir: uzaklaştıysa yanına dek gelir
		await Stage.approach(crier, dur, 0.0, 2.4)
		var ayri := crier.global_position - player.global_position
		if ayri.length() < 4.0:
			break
		dur = player.global_position + Vector3(ayri.x, 0, ayri.z).normalized() * 2.3
		dur.y = O.y
	crier.face_toward(player.global_position)
	crier.look_target = player
	Stage.oyuncu_don(player, LivePortrait.head_of(crier), 0.5)
	_boluge()
	_atesler_kisilsin()
	for p in _arife:      # yontma sesi de susar ("bütün ordu bir anda sustu" denirken bıçak işliyordu)
		var isi: Array = p.get_meta("isi")
		if isi[0] == "whittle":
			p.set_meta("isi", ["sit", isi[1]])
			if p.activity == "whittle":
				p.set_activity("sit")
	await hud.say("SPK_JANISSARY", "D32O_J_SILENCE")
	crier.leave(player.global_position, 8.0, 5.0, true)
	player.frozen = false
	Audio.intensity(0, "walls_night")
	Audio.sfx("church_bell", -18.0, 0.9)
	sozler.ekle([["SPK_NIHAT", "D32O_N_SILENCE"]])      # Hasan'ın ateşine yürürken
	phase = "hasan"
	# Yakma işi bitti: ateşlerin etkileşim alanı kalkar, başındakilerle konuşulabilir (alan 2,2 m'den yakınken kişi konuşmaz)
	for n in _fire_spots:
		for c in n.get_children():
			if String(c.name).begins_with("Interact_"):
				c.queue_free()
	for p in _arife:
		p._crowd_talk()
	player.frozen = false
	hud.set_objective(tr("UI_OBJ32O_HASAN"), hasan.global_position + Vector3(0, 1.4, 0))
	var t := 0.0
	while not _hasan_go and player.global_position.distance_to(hasan.global_position) > 2.6:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest and t > 1.0:
			player.global_position = hasan.global_position + Vector3(1.6, 0.05, 1.0)
	hud.set_objective("")
	hud.set_prompt("")
	await sozler.bitsin()
	player.frozen = true
	await Stage.walk_player(player, hasan.global_position, 1.75, hasan.global_position + Vector3(0, 0.8, 0), 2.5)
	await hud.say("SPK_HASAN", "D32O_H_01")
	# "Gel kâtip, otur": Tolga da çöker, göz göze konuşurlar (ayakta, tepeden bakıyordu)
	player.sit_view(true)
	Stage.oyuncu_don(player, hasan.global_position + Vector3(0, 0.95, 0), 0.6)
	await hud.say("SPK_TOLGA", "D32O_T_H1")
	await hud.say("SPK_HASAN", "D32O_H_02")
	await hud.say("SPK_HASAN", "D32O_H_03")
	# Cebinde leblebi yoksa leblebi seçeneği de yok (bittiyse Tolga sonuncusunun nereye gittiğini söyler)
	if not "chickpeas" in GameState.bag:
		await hud.say_gone("chickpeas")
	var ids := ["water", "leb", "sit"] if "chickpeas" in GameState.bag else ["water", "sit"]
	var keys := []
	for id in ids:
		keys.append("UI_C32O_" + id.to_upper())
	var pick := await hud.choose(keys, 0.0, 0)
	hasan_choice = ids[clampi(pick, 0, ids.size() - 1)]
	GameState.flags["hasan_night"] = hasan_choice
	match hasan_choice:
		"water":
			# Su testisi elden ele geçer, Hasan ondan içer (Tolga elindeki keseyi kaldırıyor, ortada su kabı görünmüyordu)
			var testi := Node3D.new()
			Mutfak.esya(testi, "esya/el/esya_testi", Vector3(0, -0.13, 0), Vector3(0.18, 0.28, 0.18), 0.0)
			await hud.say_ile("SPK_TOLGA", "D32O_T_WATER", func() -> void: await Handover.pass_to(self, player, hasan, testi))
			await hud.say("SPK_HASAN", "D32O_H_WATER")
			Handover.release(hasan)
		"leb":
			# Torba uzatılır, Hasan bir tane alır (leblebi elden sessizce siliniyordu); ikisi yan yana oturuyor
			await hud.say_ile("SPK_TOLGA", "D32O_T_LEB", func() -> void: await Handover.pass_to(self, player, hasan, Handover.item_model("chickpeas")))
			GameState.spend("chickpeas", "hasan_leb_32o")
			await hud.say("SPK_HASAN", "D32O_H_LEB")
			Handover.release(hasan)
		_:
			await hud.say("SPK_TOLGA", "D32O_T_SIT")
			await hud.say("SPK_HASAN", "D32O_H_SIT")
	await hud.say("SPK_HASAN", "D32O_H_04")
	await hud.say("SPK_TOLGA", "D32O_T_END")
	hasan.set_activity("")      # "Bölüğüm çağırıyor": kalkar, sözü bitince ordugâha yürür
	Stage.oyuncu_don(player, hasan.global_position + Vector3(0, 1.45, 0), 1.1)
	await hud.say("SPK_HASAN", "D32O_H_GO")
	hasan.look_target = null
	var hy := hasan.global_position + Vector3(-3.0, 0, 13.0)
	Stage.walk_on_ground(hasan, hy, func(_x: float, _z: float) -> float: return O.y, 1.4)
	Stage.oyuncu_don(player, hasan.global_position.lerp(hy, 0.45) + Vector3(0, 1.2, 0), 1.6)
	await hud.say("SPK_NIHAT", "D32O_N_END")
	player.sit_view(false)
	var ok := bundles >= BUNDLES and hits >= 2
	_outcome = "32O.1" if ok else "32O.2"
	# Yalnız biri olduysa not ve çizelge öbürünü inkâr etmez (hendeği dolduran topta ıskalayınca "hendek yarım kaldı" yazıyordu)
	_yarim = "" if ok or (bundles < BUNDLES and hits < 2) else ("H" if bundles >= BUNDLES else "B")
	Siege.record(32, _photo, "SIEGE_NOTE_32O_%s%s" % [_outcome.split(".")[1], _yarim])


## "Ateşler kısılsın": alevler de küçülür (yalnız ışık kısılıyor, alevler aynı boyda yanıyordu). Hasan'ın közü biraz canlı kalır
func _atesler_kisilsin() -> void:
	var tw := create_tween().set_parallel()
	var l: Array = _fire_lights.duplicate()
	l.append(_hasan_fire)
	for i in l:
		if not is_instance_valid(i):
			continue
		var hasanin: bool = i == _hasan_fire
		var isik := i as OmniLight3D
		tw.tween_property(isik, "light_energy", isik.light_energy * (0.75 if hasanin else 0.25), 3.0)
		for c in isik.get_parent().get_children():
			var g := c as GeometryInstance3D
			if g == null or not (g.material_override is ShaderMaterial) or not (c is MultiMeshInstance3D or (c as MeshInstance3D).mesh == Flame.glow_mesh()):
				continue
			if g.material_override == Flame.mat("flame", 1.5) or (c is MeshInstance3D and (c as MeshInstance3D).mesh == Flame.glow_mesh()):
				tw.tween_property(c, "scale", (c as Node3D).scale * (0.72 if hasanin else 0.34), 3.0).set_trans(Tween.TRANS_SINE)
	for k in range(1, FIRES + 1):      # uzaktaki ordugâh ışıkları da sıra sıra söner
		var n := (walls.field as Node3D).get_node_or_null("Aksam%d" % k) as Node3D
		if n:
			tw.tween_callback(func(): n.visible = k > 4).set_delay(1.0 + k * 0.7)


var _yarim := ""                  # 32O.2'nin hâli: H hendek doldu, B barikat yarıldı


var _hasan_fire: OmniLight3D


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(32, _outcome)
	await Siege.show_page(hud, 32)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(32)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW32O_TITLE")
	c.nodes = [
		{"id": "herald", "key": "FLOW32O_HERALD", "pos": Vector2(0.5, 0.1)},
		{"id": "ditch", "key": "FLOW32O_DITCH", "pos": Vector2(0.5, 0.2)},
		{"id": "ladder", "key": "FLOW32O_LADDER", "pos": Vector2(0.5, 0.3)},
		{"id": "guns", "key": "FLOW32O_GUNS", "pos": Vector2(0.5, 0.4)},
		{"id": "lights", "key": "FLOW32O_LIGHTS", "pos": Vector2(0.5, 0.5)},
		{"id": "silence", "key": "FLOW32O_SILENCE", "pos": Vector2(0.5, 0.6)},
		{"id": "32O.1", "key": "FLOW_32O_1", "pos": Vector2(0.3, 0.72), "outcome": true},
		{"id": "32O.2", "key": "FLOW_32O_2" + (_yarim if _outcome == "32O.2" else ""), "pos": Vector2(0.7, 0.72), "outcome": true},
	]
	c.edges = [["herald", "ditch"], ["ditch", "ladder"], ["ladder", "guns"], ["guns", "lights"], ["lights", "silence"],
		["silence", "32O.1"], ["silence", "32O.2"]]
	for k in ["herald", "ditch", "ladder", "guns", "lights", "silence"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("32o"),
		tr("UI_CH32O_STATS") % [bundles, BUNDLES, hits, maxi(_atis, 1), arrows, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "32O.1", "late": "32O.2", "cracked": "32O.1", "council_ok": "32O.1", "council_bad": "32O.1"}.get(v, "32O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("32", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	ok = ok and rungs == RUNGS and mantlet.global_position.z <= MANTLET_TO.z + 0.3 and fires_lit == FIRES
	ok = ok and hasan_choice == "water" and GameState.flags.get("hasan_night", "") == "water"
	ok = ok and _gun_line == ("D32O_TP_URBAN_CRACKED" if v == "cracked" else "D32O_TP_URBAN")
	ok = ok and _marksman == (v == "gunner") and _named_line == (v == "named")
	# 25'in izi: Kadri'nin yamağı ilk demeti atar (25.1); azar işiten (25.2) yardım görmez
	if v == "council_ok":
		ok = ok and council_help and _council_said == "ok" and bundles == BUNDLES
	elif v == "council_bad":
		ok = ok and not council_help and _council_said == "bad" and bundles == BUNDLES
	if v == "":
		ok = ok and bundles == BUNDLES and earth >= 2 and arrows == 0 and hits >= 2 and fires_out == 2 and fires_lost == 0
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s basamak=%d ateş=%d demet=%d toprak=%d ok=%d isabet=%d)" % [expected, _outcome,
			not page.is_empty(), cam != null and cam.done, rungs, fires_lit, bundles, earth, arrows, hits])
	print("SOZ32O yaylim=%d dusen=%s" % [yaylim_n, sozler.dusen])
	print("AUTOTEST %s chapter=32o variant=%s outcome=%s cift=%d bundles=%d/%d earth=%d arrows=%d rungs=%d bad=%d hits=%d/%d fires=%d greek=%d/%d hasan=%s sur=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, cift_say, bundles, BUNDLES, earth, arrows, rungs, bad_rungs, hits, SHOTS, fires_lit,
		fires_out, fires_out + fires_lost, hasan_choice, "eski" if sur.eski_mi else "yeni"])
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
	phase = "ditch"
	player.global_position = PILE + Vector3(3.0, 0.05, -6.0)
	await get_tree().create_timer(0.8, false).timeout
	_pick("bundle")
	player.face(_hendek_p(0.0, 30.0, 0.0))
	_update_objective()
	await _shot_png("c32o_01_ditch.png")
	_drop_carry()
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(-10.0, 4.5, 50.0) + O
	cv.look_at(_hendek_p(2.0, 30.0, 0.0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c32o_cover.png")
	# Gece: ateşler ve Sultan
	_make_night(0.01)
	walls.field.bombard = false
	for i in FIRES:
		_light_fire_quiet(i)
	horse = Horse.new(Color("e4e0d8"), Color("b3262d"), "at_sultan")
	add_child(horse)
	sultan = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	horse.mount(sultan)
	horse.position = Vector3(0.0, O.y, FIRE_Z - 3.5)
	horse.rotation.y = PI * 0.5
	cv.global_position = Vector3(4.0, O.y + 1.7, FIRE_Z + 6.0)
	cv.look_at(Vector3(-1.0, O.y + 1.8, FIRE_Z - 3.5), Vector3.UP)
	await get_tree().create_timer(0.5, false).timeout
	await _shot_png("c32o_02_sultan.png")
	# Hasan ateş başında oturur (sit_ground): duruşu ve konuşurken oturuşu
	hasan.visible = true
	hasan.set_activity("sit_ground")
	cv.global_position = Vector3(HASAN_FIRE.x + 2.6, O.y + 1.5, HASAN_FIRE.z + 3.2)
	cv.look_at(hasan.global_position + Vector3(0, 0.9, 0), Vector3.UP)
	await get_tree().create_timer(1.5, false).timeout
	await _shot_png("c32o_03_hasan.png")
	hud.bark("SPK_HASAN", "D32O_H_01", 4.0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot_png("c32o_04_hasan_talk.png")
	get_tree().quit()


func _light_fire_quiet(i: int) -> void:
	_fire_spots[i].set_meta("lit", true)
	_fire_lights.append(Night.campfire(self, _fire_spots[i].global_position, 1.0, false))


# ================================================================ yürüyüş kanıtı (=yuru) ve kareler (=kare) — TAŞIMA-7

## Gerçek Player botu bölümün ana döngüsünü gerçek tuşlarla oynar (ileri tuşu, E): tellalın geçtiği yoldan azaba →
## hendek: yığından çalı demeti (E) → kıyıya at (E); iki demette bir toprak sepeti (E) → kıyı (E); Rum ateşinde toprak;
## ok yaylımı uyarısında en yakın mantonun arkasına → Usta'nın tezgâhı: işaret ortadayken E (basamak) → manto: arkasına
## geç, E basılı it. Bölümün kendi akışı (diyaloglar, süreler: DITCH_TIME, yaylım, Rum ateşi) aynen çalışır; autotest
## kısayolları (ışınlama, kendiliğinden basma) bu kipte kapalı. Satırlar: TASIMA32OYURU bacak=… ; son: TASIMA32OYURU OZET …
## =kare: aynı yol, bacaklar ışınlanır; oyuncunun kamerasından 6 an (--dialogshots klasörüne an_XX_*.jpg; TASIMA32OKARE).
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "tus_yok": 0, "sure": 0.0, "yol": 0.0, "siper": 0}
var _kare_n := 0
var _kare_cekildi := {}


func _yuru_on() -> bool:
	return GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]


func _kare_mi() -> bool:
	return GameState.autotest_variant == "kare"


func _yuru_surucu() -> void:
	await get_tree().process_frame
	Engine.time_scale = 1.0
	var set_ad := "eski" if sur.eski_mi else "yeni"
	print("TASIMA32OYURU set=%s O=%s pile=%s earth=%s edge_z=%.1f covers=%s bench=%s manto=%s>%s fire_z=%.1f" % [set_ad, O,
		PILE, EARTH, EDGE_Z, COVERS, BENCH, MANTLET_FROM, MANTLET_TO, FIRE_Z])
	# Mesafe tablosu (düz çizgi, xz; eski ↔ yeni aynı olmalı)
	var bas := Vector3(-14.0, 0.0, 72.0) + O
	var azap_yeri := Vector3(2.0, 0, 46.0) + O
	var kiyi_pile := Vector3(PILE.x, O.y, EDGE_Z + 1.6)
	var kiyi_earth := Vector3(EARTH.x, O.y, EDGE_Z + 1.6)
	for m: Array in [["baslangic_azap", bas, azap_yeri], ["yigin_kiyi", PILE + Vector3(0, 0, -2.0), kiyi_pile],
			["toprak_kiyi", EARTH + Vector3(0, 0, -2.0), kiyi_earth], ["kiyi_manto0", kiyi_pile, (COVERS[0] as Vector3) + Vector3(0, 0, 1.4)],
			["yigin_manto2", PILE + Vector3(0, 0, -2.0), (COVERS[2] as Vector3) + Vector3(0, 0, 1.4)],
			["kiyi_tezgah", kiyi_pile, BENCH], ["manto_yolu", MANTLET_FROM, MANTLET_TO], ["tezgah_manto", BENCH, MANTLET_FROM],
			["kiyi_hendek_ortasi", Vector3(0, O.y, EDGE_Z), _hendek_p(0.0, 28.0, 0.0)], ["kiyi_sur", Vector3(0, O.y, EDGE_Z), Vector3(0, _sur_ust_y(), _sur_dis_z())]]:
		var a: Vector3 = m[1]
		var b: Vector3 = m[2]
		print("TASIMA32OMESAFE set=%s %s=%.1f dy=%.1f" % [set_ad, m[0], Vector2(a.x - b.x, a.z - b.z).length(), b.y - a.y])
	# 0. Tellal: azaba yürü
	while phase != "herald" or player.frozen:
		await get_tree().process_frame
	await _kare_bir("acilis", _gedik() + Vector3(0, _sur_ust_y() * 0.5, 0))
	await _yb("azap", azap.global_position + Vector3(0, 0, 2.4), azap.global_position + Vector3(0, 1.6, 0))
	# 1. Hendek
	while phase != "ditch" or player.frozen:
		await get_tree().process_frame
	var ilk := true
	while phase == "ditch":
		if player.frozen or player.is_down:
			await get_tree().process_frame
			continue
		if _vwarn >= 0.0:
			var c := _nearest_cover(player.global_position)
			_yz["siper"] += 1
			await _yb_rota("siper", c + Vector3(0, 0, 1.4), Vector3(c.x, _sur_ust_y(), _sur_dis_z()))
			# kadraj: mantonun omzunun üstünden sura (manto solda/sağda, sur ve okçular görünür)
			player.global_position += Vector3(signf(c.x) * 0.9 if absf(c.x) > 0.1 else 0.9, 0, 0.6)
			await _kare_bir("manto_arkasi", Vector3(c.x + (signf(c.x) if absf(c.x) > 0.1 else 1.0) * 6.0, _sur_ust_y() + 2.0, _sur_dis_z()))
			while _vwarn >= 0.0 and phase == "ditch":
				await get_tree().process_frame
			continue
		if carrying == "":
			var need_earth := (bundles > 0 and bundles % 2 == 0 and earth < bundles / 2) or _fire_t >= 0.0
			var hedef := EARTH if need_earth else PILE
			if not await _yb_rota("toprak" if need_earth else "yigin", hedef + Vector3(0, 0, -2.0), hedef + Vector3(0, 0.6, 0), _vuyari):
				continue
			await _tus()
			if carrying == "" and _vwarn < 0.0 and phase == "ditch":
				_yz["tus_yok"] += 1
				print("TASIMA32OYURU tus_yok yer=%s odak=%s" % ["toprak" if need_earth else "yigin", player.focus_id])
			if carrying == "bundle" and ilk:
				ilk = false
				player.face(_hendek_p(0.0, 30.0, 0.0))
				await _kare_bir("yigin", _hendek_p(0.0, 30.0, 0.0))
		else:
			var x := clampf(player.global_position.x, -11.0, 11.0)
			if not await _yb_rota("kiyi", Vector3(x, O.y, EDGE_Z + 1.6), Vector3(x, O.y + 0.6, EDGE_Z), _vuyari):
				continue
			var once := carrying
			await _tus()
			if carrying != "" and _vwarn < 0.0 and phase == "ditch":
				_yz["tus_yok"] += 1
				print("TASIMA32OYURU tus_yok yer=kiyi odak=%s" % player.focus_id)
			if once == "bundle" and carrying == "" and not _kare_cekildi.has("kiyi"):
				player.face(_hendek_p(x, 30.0, 0.0))
				await get_tree().create_timer(0.6, false).timeout
				await _kare_bir("kiyi", _hendek_p(x, 30.0, 0.0))
	# 2. Basamak: işaret ortadayken E
	while phase != "rungs" or player.frozen:
		await get_tree().process_frame
	await _yb("tezgah", BENCH + Vector3(0.0, 0, -2.2), BENCH + Vector3(0, 0.8, 0))
	await _kare_bir("tezgah", BENCH + Vector3(0, 0.8, 0))
	var bekle := 0.0
	while phase == "rungs" and rungs < RUNGS:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		bekle += get_process_delta_time()
		if _rung_iyi:
			var r0 := rungs + bad_rungs
			await _tus()
			if rungs + bad_rungs == r0:
				_yz["tus_yok"] += 1
				print("TASIMA32OYURU tus_yok yer=tezgah odak=%s" % player.focus_id)
			await get_tree().create_timer(0.35, false).timeout
		if bekle > 60.0:
			_yz["takilma"] += 1
			print("TASIMA32OYURU takilma yer=tezgah rungs=%d" % rungs)
			break
	# 3. Manto: arkasına geç, E basılı it
	while phase != "mantlet" or player.frozen:
		await get_tree().process_frame
	await _yb("manto_arkasi_it", mantlet.global_position + Vector3(0, 0, 1.8), mantlet.global_position + Vector3(0, 1.2, 0))
	var t := 0.0
	var z0 := mantlet.global_position.z
	Input.action_press("interact")
	while phase == "mantlet" and mantlet.global_position.z > MANTLET_TO.z + 0.2 and t < 60.0:
		var mp := mantlet.global_position
		player.face(Vector3(mp.x, player.global_position.y + 1.4, mp.z))
		var dd := Vector2(player.global_position.x - mp.x, player.global_position.z - mp.z).length()
		if dd > 1.7:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t > 6.0 and t < 6.0 + get_physics_process_delta_time() * 1.5:
			await _kare_bir("manto_it", Vector3(mp.x, _sur_ust_y(), _sur_dis_z()))
	Input.action_release("move_forward")
	Input.action_release("interact")
	var it_ok := mantlet.global_position.z <= MANTLET_TO.z + 0.3
	if not it_ok:
		_yz["takilma"] += 1
	print("TASIMA32OYURU bacak=manto_itme sure=%.1f yol=%.1f ok=%s" % [t, z0 - mantlet.global_position.z, it_ok])
	_yz["sure"] += t


## Yol bir mantonun (katı perde, 2,4 m) içinden geçiyorsa yanından dolanır (oyuncu da öyle yürür): ara nokta mantonun
## hedefe yakın ucunun 2,2 m yanı, mantonun hizasında
func _yb_rota(ad: String, to: Vector3, bak: Vector3, iptal := Callable()) -> bool:
	if not _kare_mi():
		var p := player.global_position
		for c: Vector3 in COVERS:
			var dz0 := p.z - c.z
			var dz1 := to.z - c.z
			if signf(dz0) == signf(dz1) or absf(dz0) < 0.05:
				continue
			var k := dz0 / (dz0 - dz1)
			var xk := lerpf(p.x, to.x, k)
			if absf(xk - c.x) < 1.7:
				var yan := signf(to.x - c.x) if absf(to.x - c.x) > 0.3 else (signf(p.x - c.x) if absf(p.x - c.x) > 0.3 else -1.0)
				if not await _yb(ad + "_dolan", Vector3(c.x + yan * 2.2, O.y, c.z), bak, iptal):
					return false
				break
	return await _yb(ad, to, bak, iptal)


func _vuyari() -> bool:
	return _vwarn >= 0.0 or phase != "ditch"


func _yuru_bitir() -> void:
	print("TASIMA32OYURU OZET set=%s bacak=%d takilma=%d dusme=%d tus_yok=%d sure=%.1f yol=%.1f siper=%d ok=%d demet=%d/%d toprak=%d rum_ates=%d/%d basamak=%d/%d kotu=%d manto=%s" % [
		"eski" if sur.eski_mi else "yeni", _yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["tus_yok"], _yz["sure"], _yz["yol"], _yz["siper"],
		arrows, bundles, BUNDLES, earth, fires_out, fires_out + fires_lost, rungs, RUNGS, bad_rungs, mantlet.global_position.z <= MANTLET_TO.z + 0.3])
	# PACE=1 ile sözler gerçek süresinde akar: oyuncuya hiç yaylım gelmediyse ya da ustanın dersi düştüyse kaldı
	# Düşmesi bilerek göze alınanlar: ilk demetin ve üçüncü basamağın övgüsü (iş onları geçtiyse anlamı kalmaz)
	var kacan: Array = sozler.dusen.filter(func(k: String) -> bool: return not k in ["D32O_AZ_B1", "D32O_U_RUNG_OK", "D32O_AZ_25_BUNDLE"])
	var ok: bool = not GameState.pace or (yaylim_n > 0 and kacan.is_empty())
	print("SOZ32O yaylim=%d dusen=%s %s" % [yaylim_n, sozler.dusen, "PASS" if ok else "FAIL"])
	if _kare_mi():
		print("TASIMA32OKARE BITTI")
	get_tree().quit(0 if ok else 1)


## Gerçek etkileşim tuşu (bas, 3 kare, bırak)
func _tus() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	for k in 3:
		await get_tree().physics_frame
	var ev2 := InputEventAction.new()
	ev2.action = "interact"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	for k in 6:
		await get_tree().physics_frame


## Tek bacak: hedefe yürü (gerçek ileri tuşu), varınca bak. iptal() doğru olursa bacak yarıda kalır (false döner; ok
## yaylımı uyarısı). =kare: ışınlanır.
func _yb(ad: String, to: Vector3, bak: Vector3, iptal := Callable()) -> bool:
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	var kesik := false
	if _kare_mi():
		player.global_position = Vector3(to.x, to.y + 0.05, to.z)
		player.velocity = Vector3.ZERO
	else:
		while t < 40.0:
			if iptal.is_valid() and iptal.call():
				kesik = true
				break
			if player.frozen or player.is_down:
				Input.action_release("move_forward")
				await get_tree().physics_frame
				iz += get_physics_process_delta_time()
				t += get_physics_process_delta_time()
				continue
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if player.velocity.y < -7.0:
				dus += 1
			var dd := Vector2(p.x - to.x, p.z - to.z).length()
			if dd < best - 0.2:
				best = dd
				iz = t
			if dd < 0.35:
				break
			if t - iz > 6.0:
				takil += 1
				break
		Input.action_release("move_forward")
	for k in 3:
		await get_tree().physics_frame
	if not kesik:
		player.face(bak)
		for k in 3:
			await get_tree().physics_frame
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += dus
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA32OYURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d kesik=%s son=%s odak=%s" % [ad, t, yol, takil, dus, kesik,
		player.global_position.snapped(Vector3.ONE * 0.1), player.focus_id])
	return not kesik


## =kare: bir an bir kez (bakış verilen noktaya)
func _kare_bir(ad: String, bak: Vector3) -> void:
	if not _kare_mi() or _kare_cekildi.has(ad):
		return
	_kare_cekildi[ad] = true
	player.face(bak)
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):      # tests/ pakete girmez: preload bölümü indirilen oyunda derletmiyordu
		load("res://tests/_ist/tasima7_pik.gd").uygula(self)
	for k in 20:
		await get_tree().process_frame
	player.face(bak)
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):
		load("res://tests/_ist/tasima7_pik.gd").yaz(self, ad)
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA32OKARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])
