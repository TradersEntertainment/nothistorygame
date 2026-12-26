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

const Lagim := preload("res://scripts/level/lagim_model.gd")      # ASCI 44: kazılmış tünel (10L ile aynı kit)
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const Olay := preload("res://scripts/level/deniz_olay.gd")
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const LagimAgzi := preload("res://scripts/acikdunya/lagim_agzi.gd")
const TekTween := preload("res://scripts/level/tek_tween.gd")
const IsKandili := preload("res://scripts/level/is_kandili.gd")
const YukTasi := preload("res://scripts/player/yuk_tasi.gd")
const SEG := 2.5
const HAZIR := 4                   # madencilerin günlerdir kazdığı yer: oyuncu gelince tünel 12,7 m (2,7 m'ydi, "günlerdir" deniyordu)
const GOAL := 6
const DIG_TIME := 1.4
const ESCAPE_TIME := 14.0
const MERDIVEN := Vector3(-0.69, 0.0, 3.52)      # kuyudaki merdivenin dibi (Lagim.kuyu, boy 4)
const YUZEY_Y := 6.3               # kuyunun ağzı, ordugâhın zemini
const DIREKLER := Vector3(0.88, 0.0, -10.1)      # dikme istifi: son hazır desteğin yanında
const KANDIL_YER := Vector3(-0.76, 0.0, 0.85)      # kazı yüzüne göre: ekibin yerden yere taşıdığı kandil (yüz desteğe dek kapkaranlıktı)
const KAZAN_YER := Vector3(0.70, 0.0, 0.95)       # kazan adam; yana dönük kazar: arkadan yalnız pelerini görünüyordu
const KAZAN_YON := -0.62 * PI                     # resmi çekilirken: kazması ve yüzü görünür
const KAZAN_YON_IS := -0.82 * PI                  # oyuncu yanında kazarken: kazması onun önüne gelmesin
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
var escaped := false
var _lights: Array = []
var _kandil: Node3D         # kazı yüzünün kandili
var _kaz: Node3D            # kazılmış tünelin görünen ağları (2,2 m enli)
var _t := 0.0
var raided := false
var raid_won := true
var _dinledi := false           # kulağını kazı yüzüne dayadı
var _dikiyor := false           # direk yerine götürülüyor (ikinci E sayılmaz)
var _sarsildi := false
var _yan_duvar: Array = []      # sol yan duvarın katıları (gedik açılınca baskıncılar geçer)
var _sonuk := {}                # sönen kandiller
var _dokulen := 0               # kaçışta arkada çöken yer sayısı
var _doseme := {}               # bölüm sırası -> kandili ve kızak kalasları (kazılınca değil, destek dikilince gelir)
var _istif: Array = []          # girişteki dikmeler: her alışta biri eksilir
var _hazir_destek: Node3D       # yüzde bekleyen çerçeve: bir dikmesi, kirişi, tahtaları tamam, sağ dikmesi eksik
var _direk_xf := Transform3D()  # oyuncunun omzundaki direğin son yeri (yerine oradan gider)
var _gedik: Node3D
var _siper: Node3D              # Dragan'ın baskında önünde tuttuğu kazma
var _titreme := 0.0
var _yuzey: Node3D              # kuyunun ağzı ve ordugâh (merdivene çıkılınca görünür)
var _dz := 0.0                  # dumanın önü
var _duman: Node3D
var _kizil: OmniLight3D
var _leblebi := false
var _kazan_cikti := false
var _yiginlar: Array = []       # kaçışta yola dökülenler: [z, yan, düştü mü]
var _esik: Node3D               # karşılaşmada açılan duvarın eşiği (görünmez)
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
	GModel.on_yukle(["duvar_kandili2", "lagim_destek_cercevesi", "lagim_toprak_sepeti", "lagim_su_kovasi"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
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
	# 0.99.136: kuyu tabanı ilk dilimin başladığı z 0'da biter (eskiden z −1'e uzanıp dilim tabanıyla üst üste biniyordu;
	# dilim tabanı G26b'de moloz dokulu olunca ZFIGHT). Doku dilimle aynı.
	var kuyu_taban := Props.solid(self, Vector3(3.0, 0.2, 4.0), Vector3(0, -0.1, 2.0), Color("4a3828"))
	if GModel.acik() and MekanDoku.var_mi("ahsap_doseme"):
		Props.set_pattern(kuyu_taban, Color("4a3828"), "rubble")
	Props.solid(self, Vector3(3.0, 3.0, 0.3), Vector3(0, 1.5, 4.0), Color("3a2a1e"))
	for sx: float in [-1.0, 1.0]:     # kuyunun yan duvarları: yana yürüyüp karanlığa düşülmesin
		Props.solid(self, Vector3(0.3, 3.0, 4.0), Vector3(sx * 1.35, 1.5, 2.0), Color("3a2a1e"))
	var sun := SpotLight3D.new()      # 16 Mayıs gecesi (gok_takvimi 23.00; karşı yaka, Bölüm 21, aynı gece): ay ışığı sızar
	sun.position = Vector3(0, 6, 2.5)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	sun.spot_angle = 24.0
	sun.spot_range = 8.0
	sun.light_energy = 1.1
	sun.light_color = Color("9fb4ff")
	add_child(sun)
	if Lagim.acik():
		for c in get_children():
			if c is StaticBody3D:
				for m in c.find_children("*", "MeshInstance3D", true, false):
					(m as Node3D).visible = false
		Lagim.kuyu(self, 4.0, false, 0.89)
		Lagim.gun_gucu(get_node("KuyuAgzi"), 0.0)
		# kuyunun kandili: köşe dikmesine çakılı rafta
		Lagim.Mutfak.kalaslar(self, [[Vector3(0.24, 0.03, 0.2), Vector3(1.10, 1.52, 2.25), Color("6d5236")]])
		Lagim.kutuk(self, Vector3(1.20, 1.30, 2.25), Vector3(1.02, 1.51, 2.25), 0.02, Color("6d4e30"))
		Lagim.kandil(self, Vector3(1.08, 1.535, 2.25), PI, 1.25, 5.0)
		_kaz = Node3D.new()
		_kaz.name = "Lagim21o"
		_kaz.scale = Vector3(0.90, 0.90, 1.0)
		add_child(_kaz)
	else:
		Props.box(self, Vector3(1.4, 4.0, 1.4), Vector3(0, 4.6, 2.5), Color("ffe8b0"), Vector3.ZERO, 0.8)
	for i in GOAL + 3 + HAZIR:
		_segment(i)
	face = Node3D.new()
	add_child(face)
	Props.set_pattern(Props.solid(face, Vector3(2.4, 2.4, 0.4), Vector3(0, 1.1, 0), Color.WHITE), Color("5a4430"), "plaster")
	if _kaz:
		(face.get_child(0).get_child(0) as Node3D).visible = false
		var y := Node3D.new()
		y.scale = Vector3(0.90, 0.90, 1.0)
		face.add_child(y)
		Lagim.yuz(y)
	Props.interactable(face, "face", Vector3(2.0, 2.0, 0.8), Vector3(0, 1.1, -0.1))      # duvara dayanan oyuncu kutunun içinde kalmasın (istem çıkmıyordu)
	_place_face()
	# Destek direkleri yığını
	for i in (0 if _kaz else 4):
		Props.cyl(self, 0.08, 2.2, Vector3(1.0, 0.3 + i * 0.17, 2.4 - i * 0.1), Color("6a4a2c"), Vector3(0, 0, 90), 5)
	if _kaz:      # duvar boyunca istif; kazının yanında (son hazır desteğin dibinde): her alışta biri eksilir
		for i in 6:
			var k: int = [0, 0, 0, 1, 1, 2][i]
			var x: float = [0.62, 0.79, 0.96, 0.70, 0.87, 0.78][i]
			Lagim.kutuk(self, Vector3(x, 0.10 + k * 0.150, DIREKLER.z - 0.92 + 0.05 * (i % 3)), Vector3(x + 0.01, 0.10 + k * 0.150, DIREKLER.z + 0.85 + 0.07 * (i % 2)), 0.082, Color("7d5c3a").darkened(0.05 * (i % 4)))
			_istif.append(get_child(get_child_count() - 1))
		for z: float in [-1.55, -6.55, -11.55]:      # hazır desteklerin yeri kazılacakların aralığıyla aynı (5 m)
			_cerceve(z)
		_temel_ve_su()
	Props.interactable(self, "supports", Vector3(1.1, 1.2, 2.0), DIREKLER + Vector3(0, 0.6, 0))
	# G26: giriş kuyusunda lağımcı eşyası (duvar diplerinde; oyuncunun ve Zağanos'un yeri açık)
	preload("res://scripts/level/tahta_kurek.gd").dayali(self, Vector3(0.93, 0, 3.45), -90.0)
	if _kaz:
		Lagim.Mutfak.toprak_kufe(self, Vector3(0.88, 0, 0.62), Vector3(0.48, 0.42, 0.48), 0.4, Color("866545"), 5)
	else:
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
	digger.set_meta("gderi_tip", "madenci")      # 0.99.137: Dragan'ın yanındaki kazıcı Novo Brdo madencisi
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
	_kandil = IsKandili.kur(self, _face_goal() + KANDIL_YER, {"yaw": -0.6, "titre": false})
	_lights.append(_kandil.isik)
	_place_crew()
	dragan.position = Vector3(0.62, 0, 3.0)      # açılışta kuyuda, Paşa'nın yanında; iş anlatılınca kazıya yürür
	dragan.rotation.y = PI
	_yuzey_kur()


func _segment(i: int) -> void:
	var z := -SEG * (i + 0.5)
	# G26b (DÜZELTME 22): tek üslup: taban ve duvarlar kazılmış moloz toprak ("rubble"), tavan kalasları ahşap
	# dokulu (düz kutu kalaslar)
	var tb := Props.solid(self, Vector3(2.6, 0.2, SEG), Vector3(0, -0.1, z), Color("4a3828"))
	var tv := Props.solid(self, Vector3(2.6, 0.2, SEG), Vector3(0, 2.3, z), Color("2a1e14"))
	var gm := GModel.acik() and MekanDoku.var_mi("ahsap_doseme")
	if gm:
		Props.set_pattern(tb, Color("4a3828"), "rubble")
		MekanDoku.giydir(tv.get_child(0) as MeshInstance3D, "ahsap_doseme", Color(0.55, 0.45, 0.36))
	for sx: float in [-1.2, 1.2]:
		var yd := Props.solid(self, Vector3(0.2, 2.4, SEG), Vector3(sx, 1.1, z), Color.WHITE)
		Props.set_pattern(yd, Color("5a4430"), "rubble" if gm else "plaster")
		if sx < 0.0:
			_yan_duvar.append(yd)
		if _kaz:
			(yd.get_child(0) as Node3D).visible = false
	if _kaz:
		(tb.get_child(0) as Node3D).visible = false
		(tv.get_child(0) as Node3D).visible = false
		var b := Node3D.new()
		b.name = "Bolum%d" % i
		_kaz.add_child(b)
		Lagim.bolum(b, i, SEG, INF, false)
		if i % 2 == 0 and i < GOAL + HAZIR:
			_lights.append(Lagim.isiklar(b).back())
		if i > HAZIR:      # el değmemiş toprağın içinden yanan kandil ve döşenmiş yol çıkıyordu
			_doseme[i] = b.get_children().filter(func(n: Node) -> bool: return n is Node3D and not ["LagimGovde", "LagimZemin", "LagimTas"].any(func(a: String) -> bool: return String(n.name).begins_with(a)))
			for n: Node3D in _doseme[i]:
				n.visible = false
		if i == GOAL + 2 + HAZIR:
			Lagim.kapak(_kaz, -SEG * (i + 1) + 0.1, -1.0)
			_karsi_agiz(-SEG * (i + 1) + 0.42)
		return
	if i % 2 == 0 and i < GOAL + HAZIR:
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


## Karşı lağımın ağzı: tünelin kör ucunda düzensiz, karanlık oyuk (geri çekilen karşı lağımcı toprağın içinden geçiyordu)
func _karsi_agiz(z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 2116
	var kenar: Array = []
	for i in 22:
		var a := TAU * i / 22.0
		var k := 1.0 + r.randf_range(-0.09, 0.09)
		kenar.append(Vector3(cos(a) * 0.74 * k, maxf(0.0, 0.92 + sin(a) * 1.0 * k), 0.0))
	for i in 22:
		for p: Vector3 in [Vector3(0, 0.92, 0), kenar[i], kenar[(i + 1) % 22]]:
			st.add_vertex(p)
	var m := MeshInstance3D.new()
	m.name = "KarsiAgiz"
	m.mesh = st.commit()
	var km := StandardMaterial3D.new()
	km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.albedo_color = Color("060403")
	km.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = km
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0.1, 0.0, z)
	add_child(m)
	for i in 9:      # ağzın dibine dökülmüş toprak
		Lagim.topak(self, Vector3.ONE * r.randf_range(0.07, 0.2), Vector3(0.1 + r.randf_range(-0.85, 0.85), 0.05, z + r.randf_range(0.05, 0.4)), 0.2)


## Kazı yüzünün (varacağı) yeri: yüz 0,8 sn'de kayar, o sırada position'ı okuyan 2,5 m geride kalıyordu
func _face_goal() -> Vector3:
	return Vector3(0, 0, -SEG * (dug + 1 + HAZIR) - 0.2)


## Kazılmış tünelin destek takımı (iki dikme, kiriş, tavan tahtaları). Çocuk sırası Lagim.destek'in: 0-2 sol dikme, takozu ve
## payandası, 3-5 sağdakiler, 6 kiriş, 7 tahtalar
func _cerceve(z: float) -> Node3D:
	var d := Node3D.new()
	d.scale = Vector3(0.90, 0.90, 1.0)
	add_child(d)
	Lagim.destek(d, z, int(absf(z) * 4.0) + 60)
	return d


## İki kazıda bir: ekip çerçeveyi kurar, sağ dikmesi eksik bekler. Oyuncunun taşıdığı direk o eksik dikmedir (omuzda gelen tek
## direk yüzde iki dikmeli, kirişli, tahtalı bir çerçeveye dönüşüyordu)
func _destek_hazirla() -> void:
	if not _kaz or is_instance_valid(_hazir_destek):
		return
	_hazir_destek = _cerceve(_face_goal().z + 1.15)
	for i in [3, 4, 5]:
		(_hazir_destek.get_child(i) as Node3D).visible = false
	if Stage.fast():
		return
	_hazir_destek.position.y = -0.5
	_hazir_destek.create_tween().tween_property(_hazir_destek, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	if is_instance_valid(digger):
		digger.emote("swing")
	Audio.sfx("wood_creak", -8.0, 0.8)


## Direk eksik yere gider (omuzdan ya da yerden), tavana sıkışır; takozu çakılır, kandil asılır, kızak yolu uzar
func _dikme_tak() -> void:
	var d := _hazir_destek
	_hazir_destek = null
	var m := d.get_child(3) as Node3D
	var son := m.transform
	var bas := Transform3D(Basis(Vector3.RIGHT, 1.3) * son.basis, Vector3(son.origin.x * 0.7, 0.3, son.origin.z + 0.9))
	if _direk_xf != Transform3D():
		bas = d.global_transform.affine_inverse() * _direk_xf
		_direk_xf = Transform3D()
	m.visible = true
	var bitir := func() -> void:
		if not is_instance_valid(d):
			return
		for i in [4, 5]:
			(d.get_child(i) as Node3D).visible = true
		Audio.sfx("kick_metal", -10.0, 0.75)
		Vfx.dust(self, Vector3(0.7, 1.9, son.origin.z), 0.4)
		_doseme_ac(HAZIR + dug)
	if Stage.fast():
		bitir.call()
		return
	m.transform = bas
	if is_instance_valid(digger):
		digger.emote("swing")
	var tw := m.create_tween()
	tw.tween_method(func(k: float) -> void: m.transform = bas.interpolate_with(son, k), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(bitir)


func _doseme_ac(son: int) -> void:
	for i: int in _doseme:
		if i <= son:
			for n in _doseme[i]:
				if is_instance_valid(n):
					(n as Node3D).visible = true


## Yeni destek: kazı yüzünün hemen önünde, tavana direk (oyuncunun üç metre arkasında beliriyordu)
func _support(z: float) -> void:
	if _kaz:
		_destek_hazirla()
		_dikme_tak()
		return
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
	var to := _face_goal()
	if face.position == Vector3.ZERO or Stage.fast():
		face.position = to
	else:
		face.create_tween().tween_property(face, "position", to, 0.8)      # toprak geri çekilir (sıçrıyordu)


func _place_crew() -> void:
	var fz := _face_goal().z
	# Kazı ilerledikçe yürüyerek yeni yerlerine geçerler (her kazıda tek karede 2 m ileri sıçrıyorlardı)
	var first := digger.position == Vector3.ZERO or Stage.fast()
	if is_instance_valid(_kandil):
		_kandil.git(_face_goal() + KANDIL_YER, null if first or _kapatiyor else digger)
	for pr: Array in [[digger, _face_goal() + KAZAN_YER], [dragan, Vector3(-0.8, 0, fz + 3.3)]]:
		var n: Node3D = pr[0]
		if n == digger and _kapatiyor:      # deliği kapatıyor: bitirince gelir
			continue
		if first:
			n.position = pr[1]
		else:
			TekTween.yer(n, pr[1], 1.2)
	if not _kapatiyor:
		digger.rotation.y = KAZAN_YON if phase == "intro" else KAZAN_YON_IS
	# Dragan kazanın bir adım gerisinde, duvar dibinde: kazı yüzüne gelen oyuncunun yüzüne yapışmasın
	dragan.rotation.y = PI * 0.8


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH21O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH21O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.merdiven_yok = true      # iş bitmeden kuyudan çıkılmaz
	player.global_position = Vector3(0.1, 0.05, 1.1)
	player.face(zaganos.global_position + Vector3(0.35, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı; jestler oynamıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Bu oyunda 10L yolundan gelen Tolga'yı tanır (bütün oyunların ortak kaydına bakıyordu)
	var met := str(GameState.chapter_outcomes.get(10, "")).begins_with("10L")
	# Oyuncu baştan serbest: Paşa ve Dragan konuşurken tünele yürüyebilir, kareyi hemen çekebilir (35 sn donuk dinleniyordu)
	player.frozen = false
	# Paşa geldiği merdivenden çıkar (duvara dönüp gözden siliniyordu); Dragan işi anlatırken kazıya yürür
	var pasa_gitsin := func() -> void: _tirman(zaganos, true)
	var kaziya := func() -> void:
		if phase == "intro":
			Stage.approach(dragan, Vector3(-0.8, 0, _face_goal().z + 3.3), 0.0, 1.5)
	var acilis := func() -> void:
		await hud.soz_akisi([["SPK_ZAGANOS", "D21O_Z_01"], ["SPK_MINER", "D21O_D_01K" if met else "D21O_D_01"], ["SPK_TOLGA", "D21O_T_01", pasa_gitsin]], {"is": true})
		kaziya.call()
		if cam == null or not (cam.done or cam._busy):      # "Önce çek şu işin resmini": resim çoktan çekildiyse söylenmez
			await hud.soz_akisi([["SPK_MINER", "D21O_D_02"]], {"is": true})
	acilis.call()
	# Tespit: madenciler iş başında. Hedef göğüs hizasında (kök ayaklardaydı: yüzüne bakana vizör açılmıyordu)
	var hedef := Node3D.new()
	digger.add_child(hedef)
	hedef.position = Vector3(0, 1.25, 0)
	hud.set_objective(tr("UI_OBJ21O_PHOTO"), hedef, 0.0)
	# Sayfalar sabit yerlerde: kuyuda ve tünelin hazır kısmında
	Lore.scatter(self, "21o", [Vector3(1.0, 0.0, 1.2), Vector3(-0.9, 0.0, -3.6), Vector3(0.85, 0.0, -7.9)])
	cam = TespitCam.new(player, hud, hedef, "siege21o")
	hud.add_child(cam)
	cam.max_dist = 8.0
	cam.cone_deg = 14.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kazan adam yerinde: görev süreyle kapanmaz
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		if not hud.chain_busy():      # süre söz bitince işler
			t += get_process_delta_time()
	cam.stop()
	if hud.chain_busy():      # çekilmiş resmin hedefi ("Tespit et") söz bitene dek kalıyordu
		hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_MINER"), dragan, 1.9)
	await hud.soz_bitsin()      # Dragan işi anlatmayı bitirsin
	# Kaz ve destekle
	phase = "dig"
	digger.create_tween().tween_property(digger, "rotation:y", KAZAN_YON_IS, 0.6)
	_give_pick()
	_update_objective()
	if GameState.autotest:
		_auto_dig()
	# Boş duran oyuncuya Dragan seslenir; yine kazmazsa kazan adam kendisi kazar, direği o diker
	var isi := IsDurumu.tak(self, {"ad": "kazi", "say": func() -> int: return dug, "gerek": GOAL,
		"iz": func() -> Array: return [int(_dig * 4.0), need_support, is_instance_valid(_beam)], "yer": _face_goal,
		"canli": func() -> bool: return phase == "dig" and not player.frozen and not hud.chain_busy(),
		"kademeler": [[14.0, func() -> void: IsDurumu.seslen([dragan], player)], [26.0, _ekip_kazar]], "tekrar": 14.0})
	while dug < GOAL:
		await get_tree().process_frame
	if is_instance_valid(isi):
		isi.call("dur")
	_drop_pick()
	await _breach()
	await _escape()
	await _end_chapter()


func _update_objective() -> void:
	if phase != "dig":
		return
	if need_support and is_instance_valid(_beam):
		hud.set_objective(tr("UI_OBJ21O_SUPPORT_CARRY") % [dug, GOAL], _face_goal() + Vector3(0, 1.2, 0))
	elif need_support:
		hud.set_objective(tr("UI_OBJ21O_DIREK") % [dug, GOAL], DIREKLER + Vector3(0, 0.9, 0))
	else:
		hud.set_objective(tr("UI_OBJ21O_DIG") % [dug, GOAL], _face_goal() + Vector3(0, 1.2, 0))
	_on_focus(player.focus_id)      # bakış aynı yerdeyken iş değişti (direk alındı, dikildi): istem de değişsin


func _istiften_al() -> void:
	for i in range(_istif.size() - 1, -1, -1):
		if (_istif[i] as Node3D).visible:
			(_istif[i] as Node3D).visible = false
			return


func _dig_done() -> void:
	dug += 1
	_place_face()
	_place_crew()
	Audio.sfx("land_thud", -8.0, 0.8)
	need_support = dug % 2 == 0 and dug < GOAL
	if need_support:
		_destek_hazirla()
	if dug >= 3:
		_su_damla(true)
	if dug == RAID_AT and not raided:
		_raid()
		return
	if dug < GOAL:
		if dug % 2 == 1:
			dragan.face_toward(player.global_position)     # konuşurken oyuncuya döner (yan duvara değil; kart yüzünü gösterir)
		hud.bark("SPK_MINER" if dug % 2 == 1 else "SPK_TOLGA", "D21O_DIG_%d" % dug, 2.5)
	_update_objective()


func _ekip_kazar() -> void:
	if phase != "dig" or _dig > 0.0:
		return
	if is_instance_valid(_beam):
		_dragan_diker()
		return
	Vfx.dust(self, _face_goal() + Vector3(0, 1.2, -0.4), 0.9)
	if need_support:
		need_support = false
		_istiften_al()
		_support(_face_goal().z + 1.15)
		Audio.sfx("land_pot", -8.0, 0.8)
		_update_objective()
	else:
		_dig_done()


## Direk oyuncunun omzunda kaldı: Dragan yanına gelir, direği omzundan alır, kazı yüzüne götürüp diker (elinde direkle duran
## oyuncuyu bütün ekip sonsuza dek bekliyordu)
var _dragan_yolda := false

func _dragan_diker() -> void:
	if _dragan_yolda or _dikiyor or phase != "dig":
		return
	_dragan_yolda = true
	TekTween.dur(dragan)
	var donus := dragan.position
	var acik := func() -> bool: return is_inside_tree() and phase == "dig" and is_instance_valid(_beam) and not _dikiyor
	await Stage.approach(dragan, player.global_position, 0.95, 1.7)
	if not acik.call():      # oyuncu bu arada kendisi dikti ya da baskın başladı
		_dragan_yolda = false
		if is_inside_tree() and phase == "dig":
			_place_crew()
		return
	dragan.face_toward(player.global_position)
	dragan.reach_to(player.camera.to_global(Vector3(0.1, -0.35, -0.6)), 0.5)
	await get_tree().create_timer(0.45, false).timeout
	if not acik.call():      # oyuncu bu arada kendisi dikti ya da baskın başladı
		_dragan_yolda = false
		if is_inside_tree() and phase == "dig":
			_place_crew()
		return
	_beam_birak()
	YukTasi.omuzla(dragan, "direk")
	Audio.sfx("cloth", -10.0, 0.9)
	need_support = false      # kazı yüzü o dikerken de kazılabilir
	_update_objective()
	var yuz := _face_goal()
	await Stage.approach(dragan, Vector3(0.45, dragan.position.y, yuz.z + 1.7), 0.0, 1.7)
	if not is_inside_tree() or not is_instance_valid(dragan):
		return
	var omuz := dragan.drop_carry()
	if omuz:
		omuz.queue_free()
	_dragan_yolda = false
	_support(yuz.z + 1.15)
	Audio.sfx("land_pot", -8.0, 0.8)
	if phase == "dig":
		hud.bark("SPK_MINER", "D21O_D_SUPPORT", 2.0)
		await get_tree().create_timer(1.2, false).timeout
		if phase == "dig":
			await Stage.approach(dragan, donus, 0.0, 1.5)
			_place_crew()


## Omuzdaki direk elden çıkar, kazma geri gelir
func _beam_birak() -> void:
	if is_instance_valid(_beam):
		_beam.queue_free()
	_beam = null
	player.free_hold = Vector3.INF
	if is_instance_valid(_pick):
		_pick.visible = true
		_pick_tut()
	player.hiz_al("direk")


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
	hud.kart_beklesin = true      # defter kartı dövüşün önüne açılmasın
	hud.set_prompt("")
	var fz := _face_goal().z
	var hole := Vector3(-1.1, 1.0, fz + 2.2)
	Audio.sfx("land_thud", 0.0, 0.6)
	Audio.sfx("cave_in", -6.0, 1.2)
	Vfx.dust(self, hole, 1.0)
	# Yan duvarda açıklık (kopan parça, koyu boşluk): karşı lağımcılar oradan girer
	_dragan_siper(fz)
	if _kaz:
		_gedik = Node3D.new()
		add_child(_gedik)
		Lagim.gedik(_gedik, Vector3(-1.02, 1.0, fz + 2.2))
	else:
		Props.box(self, Vector3(0.1, 1.5, 1.5), Vector3(-1.19, 1.0, fz + 2.2), Color("0e0a08"))
		Props.box(self, Vector3(0.7, 0.35, 1.3), Vector3(-0.85, 0.18, fz + 2.2), Color("6a5a48"))
	Fx.trauma(0.4)
	# Oyuncu serbesttir: Dragan bağırırken gedik gözünün önündedir (donup sözü dinliyor, sonra dövüşün içine konuyordu)
	hud.set_objective(tr("UI_OBJ21O_BASKIN"))
	hud.soz_akisi([["SPK_MINER", "D21O_D_RAID"]], {"is": true})
	# Gediğin olduğu duvar parçası yalnız oyuncuyu tutar: karşı lağımcılar oradan girer
	var parca := int(floor(-(fz + 2.2) / SEG))
	var duvar: Node = _yan_duvar[parca] if parca >= 0 and parca < _yan_duvar.size() else null
	if duvar:
		duvar.add_to_group("player_only")
	# Kazıcı yüzün dibine siner (tek karede yok oluyordu)
	TekTween.yer(digger, Vector3(0.62, 0, fz + 0.62), 0.6)
	digger.set_activity("crouch")
	digger.look_target = player
	await get_tree().create_timer(0.05 if Stage.fast() else 1.3, false).timeout
	var specs := []
	for k in 2:
		specs.append({"pos": Vector3(-0.7 + k * 0.5, 0, fz + 2.0 - k * 0.6), "blade": "spathion", "shield": false, "name": "SPK_DEFENDER",
			"look": {"coat": [Color("6a5a48"), Color("5a4a3a")][k], "pants": Color("3a3028"), "hat": "helm", "mustache": true, "beard": k == 1}})
	if GameState.autotest:
		player.global_position = Vector3(0.2, 0.05, fz + 3.6)
		player.face(Vector3(0, 1.5, fz + 1.0))
	player.free_hold = Vector3.INF          # kılıç ve kalkan: sol el kazmayı bırakır (kazma dövüşte saklanır)
	var before := get_children()
	var r: Dictionary = await WaveRunner.run(self, hud, player, [
		{"specs": specs, "max_active": 1, "skill": 0.4, "limit": 50.0, "from": Vector3(-1.2, 0, fz + 2.2), "stagger": 1.2}], "kilij")
	raid_won = r["won"]
	hud.kart_beklesin = false
	if is_instance_valid(duvar):
		duvar.remove_from_group("player_only")
	digger.set_activity("chop")
	digger.look_target = null
	if is_instance_valid(_pick):
		_pick.visible = true
		_pick_tut()
	if raid_won:
		GameState.bump_stat("osm_sapper", 1, true)
	_siper_birak()
	# Baskında yere serilenler (yenilen lağımcılar) tünelde kalmaz: sessiz karşılaşmada ayakların dibinde yatmasınlar
	_olu_topla(before)
	if raid_won:
		_gedik_kapat(Vector3(-1.02, 1.0, fz + 2.2))
	else:
		_gedik_ort(Vector3(-1.02, 1.0, fz + 2.2))      # çöken tavan deliği de doldurur
	if raid_won:
		player.frozen = false
		await hud.soz_akisi([["SPK_TOLGA", "D21O_T_RAID_WON"]], {"is": true})
		hud.bark("SPK_MINER", "D21O_DIG_3", 2.5)      # kazanan oyuncuda hiç duyulmuyordu
	else:
		# Çarpışmada destek kırıldı: son kazılan bölüm çöker, yeniden kazılacak
		Audio.sfx("cave_in", -2.0, 0.9)
		Vfx.dust(self, Vector3(0, 1.4, fz + 1.2), 1.2)
		player.frozen = true
		dug = maxi(dug - 1, 0)
		# Çöken toprak oyuncuyu geri iter (geri gelen yüz üstünden geçip onu arkasında bırakabiliyordu)
		var on := _face_goal().z + 2.4
		if player.global_position.z < on:
			var itme := create_tween()
			itme.tween_property(player, "global_position", Vector3(0.2, 0.05, on), 0.05 if Stage.fast() else 0.45)
			await itme.finished
		_place_face()
		_place_crew()
		player.frozen = false
		await hud.soz_akisi([["SPK_MINER", "D21O_D_COLLAPSE"]], {"is": true})
	player.frozen = false
	phase = "dig"
	need_support = false
	_update_objective()


## Baskında Dragan (dövüşmez): kazmasını iki eliyle göğsünün önünde siper tutup deliğin karşısındaki duvara çekilir (düşmanın bir
## metre önünde eli belinde dikiliyordu)
func _dragan_siper(fz: float) -> void:
	dragan.look_target = null
	TekTween.yer(dragan, Vector3(0.80, 0, fz + 4.4), 0.05 if Stage.fast() else 0.6)      # önce başlayan yürüyüş onu deliğin önüne geri çekiyordu
	Stage.face(dragan, Vector3(-0.9, 0, fz + 2.2))
	_siper = Node3D.new()
	dragan.add_child(_siper)
	_siper.position = Vector3(0.02, 1.12, 0.40)
	_siper.rotation_degrees = Vector3(0, 0, 68)
	EsyaModel.alet(_siper, "esya_kazma", 90.0)
	Stage.grip_hold(dragan, _siper, [Vector3(0, 0.16, 0), Vector3(0, -0.20, 0)], -1.0, -0.06, {"eksen": Vector3.UP, "r": 0.018})


func _siper_birak() -> void:
	Stage.grip_release(dragan)
	if is_instance_valid(_siper):
		_siper.queue_free()
	_siper = null


## Yere serilenler oyuncu başka yana bakarken gider (göz önünde silinmez)
func _olu_topla(before: Array) -> void:
	var l: Array = []
	for c in get_children():
		if before.has(c) or not c is Node3D:
			continue
		var g: Variant = c.get("body")
		if Unclip.lying(c) or (g is Node3D and Unclip.lying(g)):
			l.append(c)
	while not l.is_empty() and is_inside_tree():
		for c in l.duplicate():
			if not is_instance_valid(c):
				l.erase(c)
				continue
			var g: Variant = c.get("body")
			var v: Vector3 = (g if g is Node3D else c).global_position - player.camera.global_position
			if Stage.fast() or v.length() > 13.0 or v.normalized().dot(-player.camera.global_basis.z) < 0.3:
				l.erase(c)
				c.queue_free()
		await get_tree().create_timer(0.25, false).timeout


var _kapatiyor := false

## Karşı lağımın deliği açık kalmaz: kazıcı ağzını tekmeyle çökertir, önüne üç kalas çakar
func _gedik_kapat(p: Vector3) -> void:
	if Stage.fast():
		_gedik_ort(p)
		return
	_kapatiyor = true
	TekTween.dur(digger)
	digger.set_activity("")
	digger.look_target = null
	await Stage.approach(digger, Vector3(-0.12, 0, p.z + 0.2), 0.0, 1.8)
	if not is_inside_tree():
		return
	Stage.face(digger, p)
	digger.kick()
	await get_tree().create_timer(0.4, false).timeout
	_kesek_dussun(p.z, 8, -0.75)
	await _gedik_ort(p)
	for k in 3:
		if phase == "escape" or phase == "breach" or not is_inside_tree():
			break
		var n := Node3D.new()
		add_child(n)
		Lagim.Mutfak.kalaslar(n, [[Vector3(0.22, 0.036, 1.75), Vector3.ZERO, Color("7a5a38").darkened(0.12 * k)]])
		var yer := Transform3D(Basis.from_euler(Vector3(deg_to_rad(3.0 - 4.0 * k), 0, 0)) * Basis(Vector3.BACK, PI * 0.5), Vector3(-1.0, 0.45 + 0.52 * k, p.z))
		var yerde := Transform3D(Basis(Vector3.UP, 0.3 - 0.25 * k), Vector3(-0.55 + 0.12 * k, 0.16, p.z + 0.1))
		n.transform = yerde
		digger.reach_to(to_global(Vector3(-0.85, 0.6 + 0.4 * k, p.z)), 0.7)
		var tw := n.create_tween()
		tw.tween_method(func(t: float) -> void: n.transform = yerde.interpolate_with(yer, t), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(0.6, false).timeout
		Audio.sfx("kick_metal", -11.0, 0.75 + 0.05 * k)
		digger.emote("swing")
		await get_tree().create_timer(0.55, false).timeout
	_kapatiyor = false
	if phase == "dig" or phase == "raid":
		digger.set_activity("chop")
		_place_crew()


## Toz kalkarken delik toprakla dolar: ağı, arkasındaki karanlık ve duvar gövdesindeki boşluk kalkar
func _gedik_ort(p: Vector3) -> void:
	Vfx.dust(self, p + Vector3(0.35, 0.2, 0), 1.5)
	Audio.sfx("cave_in", -5.0, 1.0)
	if not Stage.fast():
		await get_tree().create_timer(0.35, false).timeout
	if is_instance_valid(_gedik):
		_gedik.queue_free()
	if _kaz:
		Lagim.mat().set_shader_parameter("gedik", Vector4.ZERO)
		Moloz.dolgu(self, Vector3(-0.78, 0.0, p.z), 0.62, 0.42, Color("866545"), 30, 21)


## "Üstümüzde su var" ve "surun temeli": üçüncü kazıdan sonra tavandan su damlar, dördüncüde sağ duvarda temelin taşları çıkar
var _damlalar: Array = []

func _temel_ve_su() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var bl: Array = []
	var z_uc := -SEG * (GOAL + HAZIR + 1)
	for sira in 4:
		var z := -SEG * (4 + HAZIR) - 0.55 - r.randf() * 0.4
		while z > z_uc:
			var w := r.randf_range(0.48, 0.8)
			bl.append([Vector3(1.09 + r.randf_range(-0.008, 0.008), 0.20 + sira * 0.37, z - w * 0.5), Vector3(0.30, 0.355, w - 0.02), r.randf_range(-0.4, 0.4), Color("a89c86").darkened(r.randf() * 0.22)])
			z -= w
	Moloz.blok(self, bl, "SurTemeli")
	for n in get_children():
		if n is MultiMeshInstance3D and String(n.name).begins_with("SurTemeli"):
			(n as MultiMeshInstance3D).material_override = Lagim._temel_mat()
	var drop := SphereMesh.new()
	drop.radius = 0.0045      # yakından yumurta gibi düşüyordu
	drop.height = 0.026
	drop.radial_segments = 6
	drop.rings = 3
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.72, 0.82, 0.92, 0.8)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.roughness = 0.1
	drop.material = dm
	for q: Vector3 in [Vector3(0.35, 2.05, -18.6), Vector3(-0.45, 2.02, -19.5), Vector3(0.05, 2.08, -21.0)]:
		var d := CPUParticles3D.new()
		d.amount = 3
		d.lifetime = 0.62
		d.mesh = drop
		d.direction = Vector3.DOWN
		d.spread = 0.0
		d.gravity = Vector3(0, -9.8, 0)
		d.position = q
		d.emitting = false
		add_child(d)
		_damlalar.append(d)


func _su_damla(ac: bool) -> void:
	for d in _damlalar:
		(d as CPUParticles3D).emitting = ac


func _breach() -> void:
	phase = "breach"
	hud.set_objective("")
	hud.set_prompt("")
	digger.set_activity("")
	digger.look_target = player
	TekTween.dur(dragan)
	# Dragan "dinle" der: duvar dibinden (6.8 m, sırtı dönük) değil, Tolga'nın yanına gelip (sahneleme raporu)
	Stage.approach(dragan, player.global_position, 1.5, 1.4)
	dragan.look_target = player
	# Bölüm 10L: Tolga toprağı dinlemeyi Nisan'da Dragan'ın yanında öğrendi (ch10l_heard): sesi ondan önce duyar
	_heard_first = GameState.flags.get("ch10l_heard", false)
	if not _heard_first:
		hud.soz_akisi([["SPK_MINER", "D21O_D_LISTEN"]], {"is": true})
	# Kulağını oyuncu dayar: yüze gider, E'ye basar; tıkırtı yaklaştıkça duyulur (donup sözü dinliyordu)
	hud.set_objective(tr("UI_OBJ21O_DINLE"), _face_goal() + Vector3(0, 1.3, 0))
	_on_focus(player.focus_id)
	var bek := 0.0
	var tik := 0.0
	while not _dinledi and not GameState.autotest and bek < 40.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		bek += dt
		tik -= dt
		if tik <= 0.0:
			tik = 1.1
			var uz := absf(player.global_position.z - _face_goal().z)
			Audio.sfx("pick_tap", lerpf(-12.0, -34.0, clampf((uz - 1.0) / 6.0, 0.0, 1.0)), 0.6)
	phase = "dinle"
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	await hud.soz_bitsin()
	if not GameState.autotest:
		await Stage.walk_player(player, _face_goal(), 0.85, _face_goal() + Vector3(0.5, 1.45, 0), 2.0)
		player.duck(0.18, 2.6)
		for k in 3:
			Audio.sfx("pick_tap", -9.0 + k * 3.0, 0.62)
			await get_tree().create_timer(0.55, false).timeout
	player.frozen = false      # sözleri donuk dinlemez; duvar açılırken uzaktaysa yüze döner
	if _heard_first:
		await hud.soz_akisi([["SPK_TOLGA", "D21O_T_LISTEN_FIRST"], ["SPK_MINER", "D21O_D_LISTEN_K"]])
	else:
		await hud.soz_akisi([["SPK_TOLGA", "D21O_T_LISTEN"]])
	if not GameState.autotest and player.global_position.z > _face_goal().z + 4.0:
		await Stage.walk_player(player, _face_goal() + Vector3(0.3, 0, 2.2), 0.1, _face_goal() + Vector3(0, 1.5, 0), 4.0)
	player.frozen = true
	# Duvar açılır: karşıda Grant'in adamlarından biri, elinde fener
	Audio.sfx("land_thud", 0.0, 0.7)
	Vfx.dust(self, face.global_position + Vector3(0, 1.2, 0.3), 1.2)
	face.visible = false
	_doseme_ac(HAZIR + GOAL)
	for c in face.get_children():
		if c is StaticBody3D:
			c.queue_free()
	enemy.visible = true
	enemy.global_position = face.global_position + Vector3(0.2, 0, -1.4)
	enemy.face_toward(player.global_position)
	enemy.equip("lamp")                 # "elinde fener": yalnız ışık vardı, kandil görünmüyordu
	# Kazan adam ve Dragan Tolga'nın arkasına çekilir: başları karşıdaki adamı kadrajda örtüyordu
	# (üçü de geri sıçrar, tek karede yer değiştirmez)
	var sn := 0.01 if Stage.fast() else 0.5
	TekTween.yer(digger, face.position + Vector3(0.55, 0, 3.4), sn)
	TekTween.yer(dragan, face.position + Vector3(-0.6, 0, 3.6), sn)
	var gs := create_tween()
	gs.tween_property(player, "global_position", face.global_position + Vector3(0.3, 0.05, 2.2), sn)
	player.shake(0.4)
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
	# Karşı lağıma geçilmez: öbür yana geçen oyuncu ateş gelince hiç koşamadan dumana yakalanmış sayılıyordu
	_esik = Lagim.Mutfak.kati(self, Vector3(2.4, 2.4, 0.3), Vector3(0, 1.2, face.position.z - 0.4))
	player.frozen = false
	await hud.soz_akisi([["SPK_TOLGA", "D21_T_LEB" if c == 1 else "D21_T_WAVE"]])
	if c == 1:
		GameState.spend("chickpeas", "miner_leb_21o")
		_leblebi = true
		if enemy.rig and not Stage.fast():      # leblebiyi yer, eliyle "git" der; ateşi daha geç atar (_escape)
			enemy.emote("eat")
			await get_tree().create_timer(1.6, false).timeout
			enemy.emote("point")
			await get_tree().create_timer(0.9, false).timeout
	enemy.leave(player.global_position, 6.0, 2.0, true)
	await get_tree().create_timer(0.8, false).timeout


## Kaçış: önce ateş görünür (karşı ağızdan yanan çömlek uçar, kırılır, alev alır), sonra bakış çıkışa döner. Süre aynı (14 sn'de
## duman kuyunun dibindedir): yavaş başlar, hızlanır. Ekranda saniye değil dumanın uzaklığı yazar; yakalayan dumandır.
func _escape() -> void:
	phase = "escape"
	hud.kart_beklesin = true      # yolda alınan defter sayfası merdivenin önüne açılıyordu; yukarıda okunur
	TekTween.dur(dragan)
	TekTween.dur(digger)
	var fz := face.position.z
	_dz = fz - (3.7 if _leblebi else 2.8)
	hud.soz_akisi([["SPK_MINER", "D21O_D_FIRE"]], {"is": true})      # koşarken bağırır (donup dinleniyordu)
	digger.set_activity("")
	dragan.look_target = null
	if not Stage.fast():
		player.frozen = true
		await _ates_gelsin(Vector3(0.1, 0.15, fz - 1.9))
		await _bakis_don(Vector3(0, 1.4, 2.5), 0.45)
	if is_instance_valid(_esik):
		_esik.queue_free()
	player.frozen = false
	hud.set_objective(tr("UI_OBJ21O_ESCAPE"), Vector3(0, 1.5, 2.5))
	_kizil = OmniLight3D.new()
	_kizil.light_color = Color("ff7a30")
	_kizil.light_energy = 2.2
	_kizil.omni_range = 6.0
	add_child(_kizil)
	_dokulen = 0
	_yiginlar = [[-20.2, 1.0, false], [-13.4, -1.0, false], [-5.6, 1.0, false]]
	if GameState.autotest:
		if GameState.autotest_variant == "smoke":
			_dz = player.global_position.z + 0.1
		else:
			player.global_position = Vector3(0, 0.05, 2.5)
	var gecen := 0.0
	var hiz := 1.1
	var ivme := 2.0 * (1.5 - _dz - hiz * ESCAPE_TIME) / (ESCAPE_TIME * ESCAPE_TIME)
	while not escaped:
		await get_tree().process_frame
		if get_tree().paused:
			continue                      # duraklatmada duman ilerlemesin
		var dt := get_process_delta_time()
		gecen += dt
		_dz += (hiz + ivme * gecen) * dt
		_duman_yuru()
		for y: Array in _yiginlar:
			if not y[2] and player.global_position.z > float(y[0]) - 5.5:
				y[2] = true
				_yola_dokul(float(y[0]), float(y[1]))
		if player.global_position.z > fz + 3.2 + _dokulen * SEG:
			_arkada_cok(fz + 1.6 + _dokulen * SEG)
			_dokulen += 1
		var k := clampf(gecen / ESCAPE_TIME, 0.0, 1.0)
		env.fog_density = lerpf(0.04, 0.35, k)
		env.fog_light_color = Color("3a2a1c").lerp(Color("6a5040"), k)
		var uzak := player.global_position.z - _dz
		hud.set_chase(tr("UI_CH21O_DUMAN") % maxi(0, ceili(uzak)), 1.0 - uzak / 12.0)
		if player.global_position.z > 1.5:
			escaped = true
		elif uzak <= 0.0:
			break
	hud.set_chase("", 0.0)
	hud.set_objective("")
	if escaped:
		await _merdiven()
	else:
		await _suruklen()
	await hud.soz_akisi([["SPK_TOLGA", "D21O_T_END"], ["SPK_NIHAT", "D21O_N_END"]])
	player.frozen = true
	_outcome = "21O.1" if escaped else "21O.2"
	Siege.record(21, _photo, "SIEGE_NOTE_21O_%s" % _outcome.split(".")[1])


## Karşı ağızdan yanan çömlek gelir: önce karanlıkta ışığı, sonra kendisi; yerde kırılır, ziftli çalı gibi alev alır
func _ates_gelsin(yer: Vector3) -> void:
	var bek := 0.0
	while enemy.visible and bek < 1.8:
		await get_tree().process_frame
		if not get_tree().paused:
			bek += get_process_delta_time()
	player.face(yer + Vector3(0, 1.0, 0))
	var pot := Olay.comlek(self)
	var a := Vector3(0.1, 1.25, -SEG * (GOAL + 3 + HAZIR) + 0.5)
	pot.position = a
	Audio.sfx("whoosh_fly", -8.0, 0.8)
	var tw := pot.create_tween()
	tw.tween_method(func(k: float) -> void: pot.position = a.lerp(yer, k) + Vector3(0, 0.5 * sin(PI * k), 0), 0.0, 1.0, 0.65)
	await tw.finished
	pot.queue_free()
	Audio.sfx("land_pot", -3.0, 0.7)
	Audio.sfx("fire_crackle", -2.0, 0.9)
	Vfx.sparks(self, yer + Vector3(0, 0.2, 0), 0.8)
	Vfx.fire(self, yer, 0.75, Vector3(0, 0, 1))
	Fx.trauma(0.25)
	_duman_kur()
	await get_tree().create_timer(0.95, false).timeout


## Bakış yumuşakça döner (tek karede sıçramasın)
func _bakis_don(yer: Vector3, sure: float) -> void:
	var d := yer - player.camera.global_position
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	var y1 := atan2(-d.x, -d.z)
	var x1 := atan2(d.y, Vector2(d.x, d.z).length())
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, k)
		player.camera.rotation.x = lerpf(x0, x1, k), 0.0, 1.0, sure).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Dumanın önü: tüneli dolduran koyu, yuvarlanan duman; geçtiği yerde asılı kalır
func _duman_kur() -> void:
	if is_instance_valid(_duman):
		return
	_duman = Vfx.smolder(self, Vector3(0, 0.95, _dz), 0.6, false, true)
	var p := _duman.get_child(0) as CPUParticles3D
	p.amount = 46
	p.lifetime = 4.0
	p.preprocess = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.75, 0.75, 0.5)
	p.direction = Vector3(0, 0.1, 1)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0, 0.03, 0)
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.7


var _puf := 0.0

func _duman_yuru() -> void:
	_duman_kur()
	_duman.position.z = _dz - 0.3
	if is_instance_valid(_kizil):
		_kizil.position = Vector3(0, 1.2, _dz - 0.8)
		_kizil.light_energy = 2.0 + sin(_t * 17.0) * 0.5
	_puf -= get_process_delta_time()
	if _puf <= 0.0:
		_puf = 0.35
		Vfx.dust(self, Vector3(randf_range(-0.7, 0.7), randf_range(0.4, 1.9), _dz), 1.6)


## Kaçışta tavan yolun ortasına dökülür: önde, bir yanı açık kalan yığın (çevresinden dolanılır; KARARLAR: yola düşen toprak)
func _yola_dokul(z: float, yan: float) -> void:
	Audio.sfx("cave_in", -4.0, randf_range(0.9, 1.1))
	Fx.trauma(0.3)
	Vfx.dust(self, Vector3(yan * 0.6, 1.8, z), 1.3)
	_kesek_dussun(z, 9, yan * 0.62)
	var n := Moloz.dolgu(self, Vector3(yan * 0.64, 0.0, z), 0.62, 0.72, Color("866545"), 34, int(absf(z)))
	if not Stage.fast():
		n.scale = Vector3(0.7, 0.05, 0.7)
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.4).set_delay(0.3).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.6, false).timeout
	if is_inside_tree() and Vector2(player.global_position.x - yan * 0.7, player.global_position.z - z).length() > 1.0:
		Lagim.Mutfak.kati(self, Vector3(0.9, 0.9, 0.9), Vector3(yan * 0.75, 0.45, z))


## Kaçanların geçeceği yan: dökülen toprağın boş yanı
func _acik_x(z: float, x: float) -> float:
	for y: Array in _yiginlar:
		if y[2] and z > float(y[0]) - 2.2 and z < float(y[0]) + 0.9:
			return -0.55 * float(y[1])
	return x


## Son iş merdiven: duman kuyuya dolar, kazan adam önden çıkıp gözden kaybolur, oyuncu tırmanır, Dragan arkasından gelir.
## "Çıktık. İkimiz de." yukarıda, yıldızların altında söylenir (çukurun dibinde söyleniyor, duman bir çizgide yok oluyordu)
func _merdiven() -> void:
	phase = "merdiven"
	_yuzey_ac()
	if GameState.autotest:
		await _tepede(false)
		return
	hud.set_objective(GameState.tr_pad("UI_OBJ21O_MERDIVEN"), MERDIVEN + Vector3(0, 2.4, 0))
	player.merdiven_yok = false
	var bek := 0.0
	var iki := false
	while player.global_position.y < YUZEY_Y - 0.35:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		bek += dt
		_dz = move_toward(_dz, 1.2, dt * 2.0)
		_duman_yuru()
		_ortam(player.global_position.y)
		if not iki and player.global_position.y > 2.9:
			iki = true
			_dragan_cikar()
		if bek > 8.0 and not iki:
			bek = 0.0
			Audio.sfx("cough", -5.0)
			dragan.emote("wave")
			IsDurumu.seslen([dragan], player)
	hud.set_objective("")
	await _tepede(false)


func _dragan_cikar() -> void:
	dragan.look_target = null
	_dragan_tirmaniyor = true
	await Stage.approach(dragan, MERDIVEN + Vector3(0, 0, -0.4), 0.0, 2.6)
	if is_inside_tree() and phase == "merdiven" or phase == "yukari":
		_tirman(dragan, false)


var _dragan_tirmaniyor := false

## Kişi kuyunun merdivenini tırmanır (elleri ve ayakları basamakta). gizle: ağzı geçince gözden kaybolur; yoksa ordugâhın
## zeminine basar
func _tirman(kisi: Person, gizle: bool, hiz := 1.2) -> void:
	if not is_instance_valid(kisi):
		return
	kisi.look_target = null
	for m: String in ["climber", "no_audit", "no_ground"]:
		kisi.set_meta(m, true)
	if Stage.fast():
		kisi.visible = not gizle
		if not gizle:
			kisi.global_position = Vector3(-0.69, YUZEY_Y, 4.75)
		return
	var bas := kisi.global_position
	var ca: Node = CLIMB.attach(kisi, null, 0.0, "")
	var boy := 9.0 if gizle else 7.4      # gizlenen, ağızdan bütün boyuyla geçer
	ca.set_line(MERDIVEN, MERDIVEN + Vector3(0, boy, 0.0286 * boy), Vector3(0, 0, -1), 0.30, 0.34, 0.46)
	ca.blend_from(bas, 0.6)
	ca.go_to(boy, hiz)
	var t := 0.0
	while is_instance_valid(kisi) and is_instance_valid(ca) and not ca.at_top() and t < 14.0:
		if gizle and ca.at_m() > YUZEY_Y + 0.1:
			break
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	if not is_instance_valid(kisi) or not is_instance_valid(ca):
		return
	if gizle:
		kisi.visible = false
		ca.release(true, "")
	else:
		ca.mantle(Vector3(-0.69, YUZEY_Y, 4.75), Vector3(0, 0, 1), 1.3)


## Tepede: Tolga kenara çekilip arkasına bakar; Dragan dumanın içinden çıkar
func _tepede(cekildi: bool) -> void:
	phase = "yukari"
	hud.kart_beklesin = false
	player.merdiven_yok = true
	_ortam(YUZEY_Y + 1.0)
	Vfx.smolder(_yuzey, Vector3(0.1, YUZEY_Y + 0.2, 2.0), 0.8, false, true)
	var yer := Vector3(-1.2, YUZEY_Y + 0.05, 7.0)
	var bak := Vector3(-0.62, YUZEY_Y + 1.05, 4.4)
	if cekildi or GameState.autotest:
		player.global_position = yer
		player.face(bak)
		dragan.position = Vector3(-0.75, YUZEY_Y, 5.35)
		for m: String in ["climber", "no_audit", "no_ground"]:
			dragan.set_meta(m, true)
		Stage.face(dragan, yer)
		dragan.look_target = player
	else:
		await Stage.walk_player(player, yer, 0.1, bak, 3.0)
		var t := 0.0
		while CLIMB.of(dragan) != null or dragan.global_position.y < YUZEY_Y - 0.2:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			t += get_process_delta_time()
			if t > 9.0:
				dragan.global_position = Vector3(-0.75, YUZEY_Y, 5.0)
				break
		dragan.look_target = player
		Audio.sfx("cough", -8.0, 0.85)
		await Stage.approach(dragan, player.global_position, 1.6, 1.3)
	player.frozen = false
	if not cekildi:
		await hud.soz_akisi([["SPK_MINER", "D21O_D_OUT"]])


## Dumana yakalandı: göz kararırken Dragan döner, iki eliyle yakasından tutup çıkışa sürükler; ayıldığında yukarıdadır
func _suruklen() -> void:
	player.frozen = true
	Audio.sfx("crowd_gasp", -4.0, 0.8)
	Audio.sfx("cough", -4.0)
	if not Stage.fast():
		_yiginlar = []
		await hud.fade_to(0.45, 0.35)
		var pz := player.global_position.z
		dragan.look_target = null
		phase = "suruklen"
		await Stage.approach(dragan, player.global_position, 0.75, 4.2)
		_bakis_don(dragan.global_position + Vector3(0, 1.35, 0), 0.3)
		player.duck(0.4, 3.0)
		Stage.grip_hold(dragan, player.camera, [Vector3(-0.13, -0.30, -0.34), Vector3(0.13, -0.30, -0.34)], -1.0, 0.25)
		await get_tree().create_timer(0.45, false).timeout
		Audio.sfx("cloth", -4.0, 0.8)
		var gz := minf(pz + 3.4, 1.0)
		var tw := create_tween().set_parallel()
		tw.tween_property(player, "global_position:z", gz, 1.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(dragan, "global_position:z", gz + 0.75, 1.9).set_trans(Tween.TRANS_SINE)
		get_tree().create_timer(0.7, false).timeout.connect(func() -> void: hud.fade_to(1.0, 1.1))
		await tw.finished
		await get_tree().create_timer(0.3, false).timeout
		Stage.grip_release(dragan)
	else:
		await hud.fade_to(1.0, 0.6)
	await hud.soz_bitsin()
	digger.visible = false      # kazan adam önden çıkmıştı
	_yuzey_ac()
	await _tepede(true)
	player.frozen = true
	player.duck(0.8, 9.0)      # yerde oturur, soluklanır
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_MINER", "D21O_D_PULLED")
	Audio.sfx("cough", -4.0)
	player.shake(0.25)
	await hud.say("SPK_TOLGA", "D21O_T_COUGH")
	player.frozen = false


# ---------------------------------------------------------------- kuyunun ağzı

func _yer_y(x: float, z: float) -> float:
	var r := Vector2(x, z - 2.0).length()
	return YUZEY_Y + smoothstep(34.0, 70.0, r) * (sin(x * 0.07 + 1.3) * 0.8 + sin(z * 0.06 - x * 0.03) * 0.9)


## Yukarısı: açık dünyadaki lağım ağzının aynısı (acikdunya/lagim_agzi.gd: aynı eksenler, aynı merdiven), çevresinde ordugâhın ilk
## çadırları, saz çitin ötesinde surlar. Merdivene çıkılana dek kapalı durur.
func _yuzey_kur() -> void:
	if not _kaz:
		return
	_yuzey = Node3D.new()
	_yuzey.name = "Yuzey"
	add_child(_yuzey)
	var xs: Array = []
	var zs: Array = []
	for k in 13:      # kuyunun çevresi sık, uzağı seyrek
		var u := 1.1 * pow(1.52, k)
		xs.append(u)
		xs.push_front(-u)
		zs.append(4.0 + 1.1 * (pow(1.52, k) - 1.0) * 1.0)
		zs.push_front(-1.1 * (pow(1.52, k) - 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			if is_equal_approx(zs[j], 0.0) and is_equal_approx(zs[j + 1], 4.0) and is_equal_approx(xs[i], -1.1):
				continue      # kuyunun ağzı
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var x: float = xs[q[0]]
				var z: float = zs[q[1]]
				st.set_uv(Vector2(x, z))
				st.add_vertex(Vector3(x, _yer_y(x, z), z))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "OrdugahYeri"
	mi.mesh = st.commit()
	_yuzey.add_child(mi)
	preload("res://scripts/level/zemin.gd").kutu_zemin(mi, Color("6f5c40"))
	for q: Array in [[0.0, -40.0, 160.0, 80.0], [0.0, 44.0, 160.0, 80.0], [-41.1, 2.0, 80.0, 4.0], [41.1, 2.0, 80.0, 4.0]]:
		Lagim.Mutfak.kati(_yuzey, Vector3(q[2], 0.4, q[3]), Vector3(q[0], YUZEY_Y - 0.2, q[1]))
	LagimAgzi.kur(_yuzey, Transform3D(Basis.IDENTITY, Vector3(0, YUZEY_Y, 0)), {"uz": 4.0, "gece": true, "calis": false, "zemin": _yer_y})
	for q: Array in [[-10.5, 16.0, 1.9], [-3.8, 21.0, 2.1], [5.5, 18.5, 1.8], [12.5, 14.5, 2.0], [19.0, 23.0, 2.2], [-18.5, 23.5, 2.2], [-20.0, 9.0, 1.9], [1.5, 30.0, 2.3], [-9.5, 32.0, 2.0], [11.5, 31.0, 2.1], [22.0, 6.0, 1.9]]:
		var c := Night.tent(_yuzey, Vector3(q[0], _yer_y(q[0], q[1]), q[1]), q[2])
		c.rotation.y = atan2(-float(q[0]), 2.0 - float(q[1]))
	Night.campfire(_yuzey, Vector3(-6.4, YUZEY_Y, 13.6))
	Night.campfire(_yuzey, Vector3(9.4, YUZEY_Y, 21.5))
	var sur := Node3D.new()
	sur.position.y = YUZEY_Y - 0.8
	_yuzey.add_child(sur)
	Scenery.city_walls(sur, -112.0, 300.0, -1.0, 1204, false, true)
	Night.environment(_yuzey)      # ay ve yıldızlar; ortamı bölümünkine katılır (iki WorldEnvironment olmaz)
	for n in _yuzey.get_children():
		if n is WorldEnvironment:
			_gece = (n as WorldEnvironment).environment
			_yuzey.remove_child(n)
			n.free()
	_yuzey.visible = false
	_yuzey.process_mode = Node.PROCESS_MODE_DISABLED


var _gece: Environment

func _yuzey_ac() -> void:
	if not is_instance_valid(_yuzey):
		return
	_yuzey.visible = true
	_yuzey.process_mode = Node.PROCESS_MODE_INHERIT
	var agiz := get_node_or_null("KuyuAgzi") as Node3D
	if agiz:
		agiz.visible = false      # göğün yerine geçen levha: artık gerçek gök var
	if _gece:
		env.background_mode = Environment.BG_SKY
		env.sky = _gece.sky
		env.fog_sky_affect = 0.0
	if _merdiven_alani == null:      # tırmanma oyuncunun merdiven mekaniğiyle (W); ağacı kuyunun kendi merdiveni
		_merdiven_alani = Ladder.new(YUZEY_Y, 1.64, Color("8a6844"), 0.34)
		add_child(_merdiven_alani)
		_merdiven_alani.position = MERDIVEN
		_merdiven_alani.rotation.y = PI
		for m in _merdiven_alani.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).visible = false


var _merdiven_alani: Ladder

## Yükseldikçe tünelin dumanı ve sıcak karanlığı geceye açılır
func _ortam(y: float) -> void:
	var k := smoothstep(1.5, YUZEY_Y, y)
	env.fog_density = lerpf(0.16, 0.012, k)
	env.fog_light_color = Color("5a4638").lerp(Color("1a2240"), k)
	env.ambient_light_color = Color("5a3a24").lerp(Color("6a7ab8"), k)
	env.ambient_light_energy = lerpf(0.25, 0.45, k)
	var ic := _yuzey.find_child("KuyuIci", true, false) as Node3D if is_instance_valid(_yuzey) else null
	if ic:
		ic.visible = player.camera.global_position.y > YUZEY_Y + 0.35


## Oyuncunun geçtiği yer arkasından dökülür: kesekler tavandan düşer, toz kalkar, o yerin kandili söner
func _arkada_cok(z: float) -> void:
	Audio.sfx("cave_in", -7.0, randf_range(0.85, 1.15))
	Fx.trauma(0.22)
	Vfx.dust(self, Vector3(0, 1.5, z), 1.4)
	_kesek_dussun(z, 7)
	for i in _lights.size():
		var l: OmniLight3D = _lights[i]
		if is_instance_valid(l) and l.global_position.z < z + 0.9:
			_kandil_son(i)


func _kesek_dussun(z: float, adet: int, orta := 0.0) -> void:
	for k in adet:
		var b := randf_range(0.07, 0.22)
		var p := Vector3(orta + randf_range(-0.85, 0.85) * (1.0 if orta == 0.0 else 0.45), 2.1, z + randf_range(-0.6, 0.6))
		var m := Lagim.topak(self, Vector3(b, b * randf_range(0.6, 0.95), b), p, randf() * 0.25)
		var tw := m.create_tween()
		tw.tween_interval(randf() * 0.35)
		tw.tween_property(m, "position:y", b * 0.35, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(m, "rotation", Vector3(randf() * 4.0, randf() * 4.0, 0), 0.55)


func _kandil_son(i: int) -> void:
	if _sonuk.has(i):
		return
	_sonuk[i] = true
	var l: OmniLight3D = _lights[i]
	l.light_energy = 0.0
	for c in l.get_parent().get_children():      # alevi ve hâlesi de söner
		if c is MeshInstance3D and (c as MeshInstance3D).position.distance_to(l.position) < 0.12:
			(c as MeshInstance3D).visible = false


## Beşinci kazıda yukarıda büyük top atar: tünel sarsılır, tavandan toprak dökülür, kandiller titrer
func _tavan_sarsil() -> void:
	_sarsildi = true
	Audio.sfx("rumble", -2.0, 0.7)
	Audio.sfx("cave_in", -12.0, 1.2)
	Fx.trauma(0.5)
	player.shake(0.6)
	var z := player.global_position.z
	Vfx.dust(self, Vector3(0, 1.9, z - 0.4), 1.2)
	_kesek_dussun(z + 0.9, 6)
	_kesek_dussun(z - 0.8, 4)
	for q: Person in [dragan, digger]:
		q.emote("surprise")
	_titreme = 2.4      # kandiller titrer, sönmez ("mum sönerse yukarı çık" denmişti; sönünce kimse çıkmıyordu)


## Kaçışta Dragan'ın kuyuda beklediği yer (merdivenin önü oyuncuya açık)
const FLEE_DRAGAN := Vector3(0.45, 0.0, 2.6)


## Kaçış: kazan adam önden koşar, merdivenden çıkıp gözden kaybolur; Dragan oyuncunun en çok iki adım önünde koşar, oyuncu geride
## kalırsa durup döner ve el eder (yanında kalır). out: oyuncu kuyuda, Dragan da kuyuya koşar.
func _crew_flee(dt: float, out := false) -> void:
	if not _kazan_cikti:
		var dz := MERDIVEN.z - 0.42 - digger.position.z
		digger.look_target = null
		if dz > 0.05:
			digger.position.z += minf(5.2 * dt, dz)
			digger.position.x = move_toward(digger.position.x, _acik_x(digger.position.z, MERDIVEN.x if digger.position.z > -1.0 else 0.0), dt * 1.8)
		else:
			_kazan_cikti = true
			_tirman(digger, true, 1.7)
	if _dragan_tirmaniyor:
		return
	var want := FLEE_DRAGAN.z if out else minf(player.global_position.z + 1.6, FLEE_DRAGAN.z)
	var gap := want - dragan.position.z
	if gap > 0.05:
		dragan.look_target = null
		var sp := 3.4 if gap < 2.5 else 5.4      # geride kaldıysa (oyuncu öne geçtiyse) yetişir
		dragan.position.z += minf(sp * dt, gap)
		dragan.position.x = move_toward(dragan.position.x, _acik_x(dragan.position.z, FLEE_DRAGAN.x if dragan.position.z > -0.5 else -0.55), dt * 1.8)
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
		(_lights[i] as OmniLight3D).light_energy = 0.0 if _sonuk.has(i) else (1.2 + sin(_t * 7.0 + i) * 0.15) * (1.0 - minf(_titreme, 1.0) * (0.45 + 0.4 * sin(_t * 31.0 + i * 2.0)))
	_titreme = maxf(0.0, _titreme - delta)
	if enemy.visible and enemy.global_position.z < -SEG * (GOAL + 3 + HAZIR) + 0.45:
		enemy.visible = false      # karşı lağımın karanlığına girdi
	if phase == "escape" or phase == "merdiven":
		_crew_flee(delta, escaped)
	if phase == "dig" and not need_support:
		var near := player.focus_id == "face"
		if near and Input.is_action_pressed("interact"):
			_dig += delta
			player.shake(0.05)
			if dug == 4 and not _sarsildi and _dig > DIG_TIME * 0.5:
				_tavan_sarsil()
			if is_instance_valid(_pick):
				_pick.rotation_degrees.x = -20.0 + 45.0 * absf(sin(_dig * PI / 0.45))     # her vuruşta kazma iner
				if _pick.visible and _pick.has_node("GModel"):
					_pick_tut()          # yumruk sapla döner
			if fmod(_dig, 0.45) < delta:
				Audio.sfx("pick_tap", -6.0, randf_range(0.85, 1.05))     # kazma toprağa (kazı sessizdi)
				# Her vuruşta kesek kopar, yüz biraz çekilir (toprak yalnız çubuk dolunca oynuyordu)
				Lagim.kesek(self, face.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(1.0, 1.6), 0.25), 4)
				face.position.z = maxf(face.position.z - 0.12, _face_goal().z - 0.4)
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
	EsyaModel.alet(_pick, "esya_kazma", -50.0)      # G38: gerçek kazma, sivri ucu önde
	_pick_tut()


## Sol el kazmanın sapında
func _pick_tut() -> void:
	if _pick.has_node("GModel"):
		player.sol_tut(_pick.position, _pick.basis.y)
	else:
		player.free_hold = _pick.position


func _drop_pick() -> void:
	if is_instance_valid(_pick):
		_pick.queue_free()
	_pick = null
	player.free_hold = Vector3.INF


func _on_focus(id: String) -> void:
	match id:
		"face" when phase == "breach":
			hud.set_prompt(tr("UI_PROMPT21O_DINLE"))
		"face":
			if is_instance_valid(_beam):
				hud.set_prompt("[E] " + tr("UI_CH10L_SUPPORT").trim_prefix("🪵 "))      # direk omuzda: "Tavanı destekle"
			else:
				hud.set_prompt(tr("UI_PROMPT21O_DIG") if phase == "dig" and not need_support else "")
		"supports":
			hud.set_prompt(tr("UI_PROMPT21O_SUPPORT") if phase == "dig" and need_support and not is_instance_valid(_beam) else "")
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
		player.free_eksen = Vector3.ZERO      # yumruk kazma sapının yönünde kalmasın (free_hold onu yalnız bırakılınca siler)
		EsyaModel.k38_el(_beam, "direk", Transform3D(Basis.from_euler(Vector3(80, 25, 0) * PI / 180.0), Vector3.ZERO))      # G38: baltayla düzeltilmiş direk
		_istiften_al()
		player.hiz_ver("direk", 0.75)
		Carry.attach(player, _beam, {"weight": 0.8})
		Audio.sfx("land_pot", -10.0, 0.8)
		_update_objective()
		if GameState.autotest:
			_place_beam()
	elif id == "face" and is_instance_valid(_beam):
		_place_beam()
	elif id == "face" and phase == "breach":
		_dinledi = true


func _place_beam() -> void:
	if not is_instance_valid(_beam) or _dikiyor:      # ikinci E yürüyüşü üst üste bindiriyor, oyuncu bir daha yürüyemiyordu
		return
	_dikiyor = true
	if not GameState.autotest:
		await Stage.walk_player(player, _face_goal(), 2.0, _face_goal() + Vector3(0, 1.6, 0), 2.0)
	_dikiyor = false
	_direk_xf = _beam.global_transform * Transform3D(Basis.from_euler(Vector3(80, 25, 0) * PI / 180.0), Vector3.ZERO)
	_beam_birak()
	need_support = false
	_support(_face_goal().z + 1.15)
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
		preload("res://scripts/autoload/fare.gd").kilitle()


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
	_support(_face_goal().z + 1.15)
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
	_dz = -14.0
	_duman_yuru()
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
	_yuzey_ac()
	await _tepede(true)
	_ortam(YUZEY_Y + 1.0)
	cv.global_position = Vector3(-1.3, YUZEY_Y + 1.65, 7.6)
	cv.look_at(Vector3(-0.4, YUZEY_Y + 1.0, 3.0), Vector3.UP)
	await _shot_png("c21o_04_out.png")
	cv.look_at(Vector3(-4.0, YUZEY_Y + 1.2, 16.0), Vector3.UP)
	await _shot_png("c21o_05_out_back.png")
	get_tree().quit()
