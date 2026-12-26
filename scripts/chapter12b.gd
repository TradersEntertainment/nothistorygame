extends Node3D
## Bölüm 12B — Son Akşam (Tolga · 26 Nisan 1453, gün batımı). EXPANSION §2.5.
##
## Bizans'ı Kurtar yolunda (Direniş ≥ 1) Bölüm 12'nin (Fatih'in huzuru) yerine oynanır.
## Konstantinos surlarda, gün batımında Tolga'yla konuşur. Espri yok: Fatih'in huzurundaki
## "Bunu size söyleyemem" sahnesinin aynası.
##   ⏱ "Yaptığın şey yetecek mi?"
##     12B.1 "Bunu size söyleyemem." (dürüst) · 12B.2 "Yetecek." (iyi niyetli yalan) · 12B.3 "Belki bir yıl."
## Sorunun cevabını kuşatma verir (Siege.resolve, Bölüm 26'nın şafağı): burada dünya yazılmaz. Tolga'nın bildiği
## sonu söylemesi ya da söylememesi, İmparator'un 29 Mayıs sabahı gedikte ona ne diyeceğini belirler.
##   --autotest[=lie|year|d2|d3|next]   (varsayılan: 12B.1, Direniş 1)

const WALL_TOP_ESKI := Vector3(33.3, 12.05, -11.2)
const EMP_AT_ESKI := Vector3(34.75, 12.0, -8.6)
const SPH_AT_ESKI := Vector3(33.4, 12.0, -6.4)
const DOOR_ESKI := Vector3(33.4, 12.0, -5.2)
## TAŞIMA-10: sur yolu yeni surun iç sur yolunda (SurHub, Romanos kesimi): kapı kulesinin şehir yanındaki geçidi "kuleye açılan
## kapı"; bütün sur yolu noktaları eskisiyle aynı aralıkta, tek kaydırmayla (OFS: eski kapı → kule geçidi) taşınır.
## Eski: ByzCity'nin kutu iç surunun üstü (x 32,3–34,9, z −14,9…−5,2); `--eskisur=12b` eskisi.
var WALL_TOP := WALL_TOP_ESKI
var EMP_AT := EMP_AT_ESKI
var SPH_AT := SPH_AT_ESKI
var DOOR := DOOR_ESKI
var OFS := Vector3.ZERO
## Meşale yürüyüşünün sınırı (x0, x1, z0, z1) ve otomatik testin yürüdüğü x
var YOL := Vector4(32.3, 34.9, -14.9, -5.7)
var YOL_X := 33.4
const SurHub := preload("res://scripts/world/ist/sur_set_hub.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")

var city: ByzCity
var player: Player
var hud: Hud
var _outcome := ""
var _direnc := 1
var sphrantzes: Person
var _fires: Array[Node3D] = []
var _torches: Array[Node3D] = []
var _sinematik := false      # bölüm akışı sürüyor: HUD baştan sona sinematik
var _aralik: Array[float] = []      # oyuncunun yürüdüğü yolda dış korkuluğun mazgal aralıkları (z)
var _dis_x := 0.0                   # dış korkuluğun ortası (x)
var _orta := 0.0                    # sayım ve sorunun geçtiği aralık (z): İmparator bir, Sfrancis öbür yanında, ova ikisinin arasında
var _uc_nobet: Person               # yolun güney ucundaki mızraklı
var _mesaleci: Person               # güney kulesinden yanan meşaleyle gelen nöbetçi
var _cadirlar: Array = []           # [yer, yarıçap]: ateşler çadırların önünde yanar


func _ready() -> void:
	GameState.snapshot(12)
	_apply_autotest_setup()
	_direnc = clampi(int(GameState.flags.get("direnc", 1)), 1, 3)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	hud.set_cinematic(true)
	player.hands_free = true      # açılışta el boş: İmparator'un karşısında çakmak tutuyordu; meşale işinde ele gelir, çantadan seçilebilir
	city = ByzCity.new()
	add_child(city)
	_yeni_yerler()
	city.make_sunset()
	# Güneş ordugâhın üstüne batar (kara surlarının batısı; "Güneş Sultan'ın çadırlarının üstüne batıyor")
	var sun = city.get("_sun")
	if sun:
		sun.rotation_degrees = Vector3(-5, 85, 0)
		sun.light_energy = 1.05
	# Daha geç bir saat: gök koyulaşır, ufuk kızıl, ordugâh alacakaranlıkta (ateşler görünsün)
	var sky = city.get("_sky_mat")
	if sky:
		sky.sky_top_color = Color("262a5c")
		sky.sky_horizon_color = Color("e07840")
		sky.ground_horizon_color = Color("6a4030")
	var env = city.get("_env")
	if env:
		env.fog_light_color = Color("b86a48")
		env.fog_density = 0.006
		env.ambient_light_energy = 0.42      # 0.28: alçak güneşte yatay zemin kömür gibi kalıyordu
		if city.sur_yeni:
			# Kit göğü gölgelendirici: ışığı küresel ışığa geçmez (isik.gd), güneş sönünce gölge zifiri kalıyordu
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color("c8a8a0")
	# İmparator surun üstünde, iki mazgalın arasından dışarıya (ordugâha) bakar. G22: bölünmüş hub'da İmparator iç mahallede
	# (saray_kok) kurulur: surda doğrudan city'nin altına alınır (konum tweeni sur çerçevesinde)
	if city.emperor.get_parent() != city:
		city.emperor.reparent(city, false)
	city.emperor.position = EMP_AT
	city.emperor.rotation.y = PI / 2.0
	city.emperor.look_target = null
	_build_camp_view()
	_build_wall_walk()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.autotest and GameState.autotest_variant == "yuru":
		_tasima10_yuru()
		return
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## TAŞIMA-10: yeni surda sur yolu noktaları. Kapı = kapı kulesinin (Romanos'un güney kulesi, hub −z yanı) sur yolu geçidi;
## İmparator, Sfrancis, oyuncu, meşaleler eski yerlerinin kapıya göre aynı yerinde (geçidin ortası sur yolunun ortasında).
func _yeni_yerler() -> void:
	if not city.sur_yeni:
		return
	var kule_z := INF
	var kule_w := 0.0
	for t: Dictionary in SurHub.ic_kuleler():
		# çıkış kapısının −z yanındaki kule (sur yolu iki kule arası: kapı kulesi ile güneydeki dilimin kulesi)
		if float(t["z"]) < SurHub.KAPI_Z and (kule_z == INF or float(t["z"]) > kule_z):
			kule_z = float(t["z"])
			kule_w = float(t["w"])
	var yy := SurHub.ic_yol_y()
	DOOR = Vector3(SurHub.ic_yol_x(), yy, kule_z - kule_w * 0.5)
	OFS = DOOR - DOOR_ESKI
	OFS.y = yy - DOOR_ESKI.y
	WALL_TOP = WALL_TOP_ESKI + OFS
	EMP_AT = EMP_AT_ESKI + OFS
	SPH_AT = SPH_AT_ESKI + OFS
	# yürünür en: sur yolu 4,1 m (eski 2,6); şehir yanı korkuluğun ve dış korkuluğun içi
	var yx := SurHub.ic_yol_x()
	YOL = Vector4(yx - 1.75, yx + 1.75, -14.9 + OFS.z, DOOR.z - 0.5)
	YOL_X = SurHub.ic_yol_x() - 0.2
	# Mazgal aralıkları (kesimin kendi listesi): güneşe, ateşlere ve ordugâha buradan bakılır
	_dis_x = SurHub.ic_sur_dis_x() - 0.225
	for m: Dictionary in SurHub.arayuz().mazgallar("ic"):
		var z := SurHub.h((m["p"] as Dictionary)["yerel"]).z
		if z > YOL.z and z < YOL.w:
			_aralik.append(z)
	_orta = WALL_TOP.z + 0.3
	for z: float in _aralik:
		if absf(z - WALL_TOP.z - 0.3) < absf(_orta - WALL_TOP.z - 0.3) or not _aralik.has(_orta):
			_orta = z
	SPH_AT = Vector3(EMP_AT.x, EMP_AT.y, _orta + 0.85)
	# Oyuncu kapının yanından gelir: İmparator'la gerçekten yürünecek yol kalsın
	WALL_TOP = Vector3(yx - 0.8, WALL_TOP.y, DOOR.z - 1.7)
	if GameState.autotest:
		print("T10_12B kapi=%s ofs=%s duvar=%s imp=%s yol=%s aralik=%s orta=%.2f" % [DOOR, OFS, WALL_TOP, EMP_AT, YOL, _aralik, _orta])


## Surun yürüyüş yolu (iki kule arası): dış kenarda mazgallar, kulede Palaiologos sancağı, kuleye açılan kapı,
## söndürülmüş meşaleler (sahne sonunda yakılır), uzakta seyrek nöbetçiler (beş bin kişiyle yirmi iki kilometre sur),
## İmparator'un yanında kâtibi ve dostu Yorgi Sfrancis, elinde sayım listesi.
func _build_wall_walk() -> void:
	if city.sur_yeni:
		_build_wall_walk_yeni()
		return
	var x_out := 35.3
	var z := -14.6
	while z < -5.2:
		var m := Props.solid(self, Vector3(0.45, 1.15, 0.75), Vector3(x_out, 12.575, z), Color.WHITE)
		Props.set_pattern(m, Color("e8d8bc"), "ashlar")
		m.set_meta("no_climb", true)
		z += 1.5
	# Kuleye açılan kapı (sahne sonunda İmparator ile Sfrancis buradan içeri girer)
	Props.box(self, Vector3(1.1, 2.2, 0.06), DOOR + Vector3(0, 1.1, 0.17), Color("1c1614"))
	Props.ball(self, 0.55, DOOR + Vector3(0, 2.2, 0.17), Color("1c1614"), Vector3(1, 0.6, 0.12), 10)
	# Palaiologos sancağı: kırmızı zemin, altın haç, haçın dört köşesinde dört B (Basileus basileon basileuon basileuonton)
	var fp := Vector3(34.0, 16.9, -2.0)
	Props.cyl(self, 0.06, 5.0, fp + Vector3(0, 2.5, 0), Color("5a4028"), Vector3.ZERO, 6)
	var flag := Node3D.new()
	flag.position = fp + Vector3(0, 4.1, -0.05)
	add_child(flag)
	Props.box(flag, Vector3(0.04, 1.4, 2.0), Vector3(0, 0, -1.0), Color("b0202a"))
	Props.box(flag, Vector3(0.05, 1.3, 0.14), Vector3(0.01, 0, -1.0), Color("e0b030"))
	Props.box(flag, Vector3(0.05, 0.14, 1.9), Vector3(0.01, 0, -1.0), Color("e0b030"))
	for q in [Vector2(-0.4, -0.45), Vector2(-0.4, -1.55), Vector2(0.38, -0.45), Vector2(0.38, -1.55)]:
		Props.label(flag, "B", Vector3(0.035, q.x, q.y), 40, Color("e0b030"), Vector3(0, 90, 0), 0.3)
		Props.label(flag, "B", Vector3(-0.035, q.x, q.y), 40, Color("e0b030"), Vector3(0, -90, 0), 0.3)
	var ftw := flag.create_tween().set_loops()
	ftw.tween_property(flag, "rotation:y", 0.12, 1.6).set_trans(Tween.TRANS_SINE)
	ftw.tween_property(flag, "rotation:y", -0.08, 1.6).set_trans(Tween.TRANS_SINE)
	# Söndürülmüş meşaleler (iç kenarda)
	for tz: float in [-14.2, -7.4, -5.8]:
		var t := Node3D.new()
		t.position = Vector3(32.75, 12.0, tz)
		add_child(t)
		var fl := Node3D.new()
		fl.name = "Flame"
		t.add_child(fl)
		Night.torch(t, Vector3.ZERO, 1.8, false, fl)      # ASCI 44: beşgen çubuk ve koni alev yerine ortak meşale (sönük başlar)
		fl.visible = false
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.2, 0)
		l.light_color = Color("ff9a40")
		l.light_energy = 0.0
		l.omni_range = 7.0
		l.name = "Light"
		t.add_child(l)
		_torches.append(t)
	# Seyrek nöbetçiler: yolun ucunda biri, kule tepelerinde birer gözcü (koca surda bir avuç insan)
	Garrison.man(self, Vector3(33.9, 12.0, -14.2), PI * 0.5, 1210, "spear")
	Garrison.man(self, Vector3(34.6, 16.0, -18.0), PI * 0.5, 1211, "bow")
	Garrison.man(self, Vector3(34.6, 16.0, -1.2), PI * 0.5, 1212, "spear")
	Garrison.sakin_yap(self)      # akşam sakin: gözcüler boşluğa dürtmez, ok atmaz
	# Sfrancis: koyu mavi kaftan, sakallı; elinde sayım listesi (rulo)
	sphrantzes = Person.new({"coat": Color("2a3a5a"), "robe": Color("2a3a5a"), "pants": Color("2a2a30"), "beard": true, "mustache": true,
		"hair": Color("5a4a3a"), "hat": "skiadion", "skin": Color("e0b894")})
	sphrantzes.position = SPH_AT
	sphrantzes.set_meta("no_talk", true)
	sphrantzes.set_meta("gderi_model", "sfrancis")     # GDeri açıksa kendi modeli (skiadion, koyu mavi cüppe)
	add_child(sphrantzes)
	sphrantzes.face_toward(EMP_AT)
	_sayim_listesi()


## Sfrancis sayım listesini önünde, iki eliyle tutar (ASCI 44: rulo eski bebeğin koluna bağlıydı, modelin yanında havada duruyordu)
var _liste: Node3D = null
func _sayim_listesi() -> void:
	sphrantzes.set_activity("hands_behind")
	_liste = Node3D.new()
	_liste.name = "SayimListesi"
	sphrantzes.add_child(_liste)
	_liste.position = LISTE_YERI
	_liste.rotation_degrees = Vector3(8, 0, 82)
	Props.cyl(_liste, 0.02, 0.27, Vector3.ZERO, Color("e4d6b4"), Vector3.ZERO, 14)
	Props.cyl(_liste, 0.0215, 0.02, Vector3(0, 0.05, 0), Color("8a2a22"), Vector3.ZERO, 14)
	for sy: float in [-0.137, 0.137]:
		Props.cyl(_liste, 0.012, 0.012, Vector3(0, sy, 0), Color("b8a67e"), Vector3.ZERO, 10)


const LISTE_YERI := Vector3(0.0, 0.93, 0.24)


## TAŞIMA-10: yeni surun sur yolu. Mazgallar, korkuluk, kule ve kulenin geçidi (kapı) kesimin kendisi; bölümün kurduğu:
## kulede Palaiologos sancağı (kumaş), söndürülmüş meşaleler (iç kenarda), seyrek nöbetçiler, Sfrancis.
func _build_wall_walk_yeni() -> void:
	# Sancak: kapı kulesinin tepesinde, direk kulenin döşemesine basar (kumaş: kutu levha değil)
	var fp := DOOR + Vector3(0.0, 0.0, 2.2)
	fp.y = SurHub.h(Vector3(0, float(SurHub.arayuz().d["HT"]), 0)).y
	Mutfak.direkler(self, [[fp - Vector3(0, 0.05, 0), fp + Vector3(0.02, 5.05, 0), 0.055]], Color("6a4c30"), 4)
	Props.ball(self, 0.085, fp + Vector3(0.02, 5.1, 0), Color("c79a3a"), Vector3(1, 1.15, 1), 14)
	var flag := Node3D.new()
	flag.position = fp + Vector3(0, 4.8, 0)
	add_child(flag)
	preload("res://scripts/world/ist/kumas.gd").bayrak(flag, Vector3.ZERO, Vector3.FORWARD, 2.0, 1.4, Color("b0202a"), _palaiologos(), 8, "Sancak")
	_flag_top = fp
	# Söndürülmüş meşaleler (iç kenarda, şehir yanı korkuluğun dibinde)
	for tz: float in [-14.2, -7.4, -5.8]:
		var t := Node3D.new()
		t.position = Vector3(YOL.x + 0.3, DOOR.y, tz + OFS.z)
		add_child(t)
		var fl := Node3D.new()
		fl.name = "Flame"
		t.add_child(fl)
		Night.torch(t, Vector3.ZERO, 1.8, false, fl)      # ASCI 44: beşgen çubuk ve koni alev yerine ortak meşale (sönük başlar)
		fl.visible = false
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.2, 0)
		l.light_color = Color("ff9a40")
		l.light_energy = 0.0
		l.omni_range = 7.0
		l.name = "Light"
		t.add_child(l)
		_torches.append(t)
	# Seyrek nöbetçiler: yolun ucunda biri, kapı kulelerinin tepesinde birer gözcü
	_uc_nobet = Garrison.man(self, Vector3(SurHub.ic_yol_x() + 1.2, DOOR.y, YOL.z + 0.1), PI * 0.5, 1210, "spear")
	# Akşam meşalelerini yaktıran nöbetçi: elinde yanan meşale, güney kulesinin geçidinde bekler (_mesaleci_gelsin)
	_mesaleci = Garrison.man(self, Vector3(SurHub.ic_yol_x(), DOOR.y, YOL.z - 3.4), 0.0, 1214, "torch")
	# Kule geçidinin nöbetçisi: sövenin dibinde durur, oyuncu yolda serbestken geçidin ortasına geçer (görünmez sınır yerine o kapatır)
	_kapi_nobet = Garrison.man(self, DOOR + Vector3(-0.88, 0, -0.2), PI, 1213, "spear")
	var ht := SurHub.h(Vector3(0, float(SurHub.arayuz().d["HT"]), 0)).y
	for t2: Dictionary in SurHub.ic_kuleler():
		Garrison.man(self, Vector3(SurHub.ic_sur_dis_x() + 2.0, ht, float(t2["z"]) + 1.5), PI * 0.5, 1211 if float(t2["z"]) < SurHub.KAPI_Z else 1212,
			"bow" if float(t2["z"]) < SurHub.KAPI_Z else "spear")
	Garrison.sakin_yap(self)      # akşam sakin: gözcüler boşluğa dürtmez, ok atmaz
	sphrantzes = Person.new({"coat": Color("2a3a5a"), "robe": Color("2a3a5a"), "pants": Color("2a2a30"), "beard": true, "mustache": true,
		"hair": Color("5a4a3a"), "hat": "skiadion", "skin": Color("e0b894")})
	sphrantzes.position = SPH_AT
	sphrantzes.set_meta("no_talk", true)
	sphrantzes.set_meta("gderi_model", "sfrancis")     # GDeri açıksa kendi modeli (skiadion, koyu mavi cüppe)
	add_child(sphrantzes)
	sphrantzes.face_toward(EMP_AT)
	_sayim_listesi()


## Palaiologos sancağının deseni (bayrak yamaları: u direkten uca, v yukarıdan aşağı, 0…1): altın haç, dört köşesinde dört B
## (Basileus basileon basileuon basileuonton). Direk yanındaki ikisi aynalı: bez iki yüzünden de aynı okunur.
func _palaiologos() -> Array:
	var al := Color("e0b030")
	var out: Array = [[0.0, 0.44, 1.0, 0.56, al], [0.46, 0.0, 0.54, 1.0, al]]
	for sag: bool in [false, true]:
		for v0: float in [0.08, 0.64]:
			for q: Array in [[0.0, 0.0, 0.26, 1.0], [0.0, 0.0, 0.84, 0.16], [0.0, 0.42, 0.84, 0.58], [0.0, 0.84, 0.84, 1.0],
					[0.74, 0.1, 1.0, 0.44], [0.74, 0.56, 1.0, 0.9]]:
				var a: float = q[0] if sag else 1.0 - float(q[2])
				var b: float = q[2] if sag else 1.0 - float(q[0])
				var u0 := 0.67 if sag else 0.15
				out.append([u0 + a * 0.18, v0 + float(q[1]) * 0.28, u0 + b * 0.18, v0 + float(q[3]) * 0.28, al])
	return out

var _flag_top := Vector3.ZERO


## Surların dışı: ovada Osmanlı ordugâhı. Gün batımında çadırlar ve yanmaya başlayan ateşler (boş ufuk yok).
func _build_camp_view() -> void:
	if city.sur_yeni:
		_build_camp_view_yeni()
		return
	# Şehrin 400 m'lik dolgu zemininin (üstü y=-0.02) üstünde kalsın: ova surdan dışarıda
	var ground := Props.box(self, Vector3(420, 0.2, 360), Vector3(247, -0.08, -10), Color("6a6440"))
	ground.material_override = Props.mat(Color("6a6440"), 0.0, false, "", false)
	# Ön hat: hendeğin karşısında kazık çit (palisad) ve toprak tabyalarda büyük toplar
	var zp := -70.0
	while zp < 60.0:
		Props.cyl(self, 0.12, 2.2, Vector3(62.0, 1.1, zp), Color("5a4028"), Vector3(0, 0, randf_range(-4, 4)), 5)
		zp += 0.6
	for bz: float in [-30.0, -8.0, 16.0]:
		Props.box(self, Vector3(4.0, 1.4, 8.0), Vector3(66.0, 0.7, bz), Color("7a6440"))
		EsyaModel.bombard(self, Vector3(66.3, 1.4, bz), -90.0, 1.7)
	# Hendek ve dış sur
	Props.box(self, Vector3(8, 0.3, 120), Vector3(44, -0.25, -10), Color("3a4a3a"))
	Props.set_pattern(Props.box(self, Vector3(2.0, 7.0, 120.0), Vector3(50, 3.5, -10), Color.WHITE), Color("e8d8c0"), "ashlar")
	for z in [-60.0, -40.0, -20.0, 0.0, 20.0, 40.0]:
		Props.set_pattern(Props.box(self, Vector3(5.0, 10.0, 5.0), Vector3(50, 5.0, z), Color.WHITE), Color("e0d0b8"), "ashlar")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var colors := [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8"), Color("b8a888")]
	var bands := [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a")]
	for i in 170:
		var p := Vector3(rng.randf_range(72.0, 300.0), 0, rng.randf_range(-150.0, 130.0))
		var t := Night.tent(self, p, rng.randf_range(1.8, 3.4), colors[i % 4], bands[i % 4])
		t.rotation.y = rng.randf() * TAU
	# Otağ: uzakta, kırmızı-altın
	Props.cyl(self, 9.0, 6.0, Vector3(170, 3.0, -10), Color("b3262d"), Vector3.ZERO, 16)
	Props.cyl(self, 9.4, 5.0, Vector3(170, 8.5, -10), Color("c8323a"), Vector3.ZERO, 16, 0.4)
	Props.ball(self, 0.8, Vector3(170, 11.5, -10), Color("d8b040"), Vector3.ONE, 8)
	# Ateşler: sıcak ışık noktaları ve ince duman
	for i in 64:
		# Yakındakiler daha seyrek, ordugâhın içi daha sık: ateş sayısı ordunun büyüklüğünü anlatır
		var x := 66.0 + pow(rng.randf(), 0.8) * 214.0
		var p := Vector3(x, 0.0, rng.randf_range(-140.0, 120.0))
		var fire := Node3D.new()
		fire.position = p
		add_child(fire)
		var sz := 1.0 + (x - 66.0) / 214.0 * 1.6        # uzaktakiler de seçilsin
		var fl := Props.ball(fire, 0.7 * sz, Vector3(0, 0.7 * sz, 0), Color("ffa040"), Vector3(1.0, 1.7, 1.0), 6, 5.0)
		fl.material_override = Props.mat(Color("ffa040"), 5.0, false, "", false)
		var core := Props.ball(fire, 0.4 * sz, Vector3(0, 0.55 * sz, 0), Color("fff0a0"), Vector3(1.0, 1.5, 1.0), 6, 6.0)
		core.material_override = Props.mat(Color("fff0a0"), 6.0, false, "", false)
		fire.scale = Vector3.ONE * 0.01       # akşam yaklaştıkça birer birer yanar (_light_fires)
		_fires.append(fire)
		if i % 5 == 0:
			var l := OmniLight3D.new()
			l.position = Vector3(0, 1.5, 0)
			l.light_color = Color("ff9a4a")
			l.light_energy = 2.5
			l.omni_range = 16.0
			fire.add_child(l)
	# Uzakta tepeler (ufuk kapanır)
	for i in 9:
		var hp := Vector3(330.0 + rng.randf_range(-20.0, 20.0), -6.0, -200.0 + i * 50.0)
		Props.ball(self, rng.randf_range(40.0, 70.0), hp, Color("6a6048"), Vector3(1.0, 0.45, 1.3), 10)


## TAŞIMA-10: yeni surda ordugâh görünümü. Hendek, dış sur ve kuleleri kesimin (kutu set yok); ovanın zemini v2 arazisi.
## Çit, tabyalar, çadırlar, ateşler, otağ ve tepeler eskisiyle aynı dizide (aynı tohum), hendeğin karşı yakasından başlar
## (eski ön hat x 62 → yeni ova başı + 3 m) ve arazinin üstüne oturur.
func _build_camp_view_yeni() -> void:
	var a: RefCounted = SurHub.arayuz()
	var ova_x := SurHub.h(Vector3(0, 0, float(a.d["zm1"]))).x + 3.0
	var dx := ova_x - 62.0
	var zp := -70.0
	var kaz: Array = []      # sivri kazık çit: tek ağ (217 ayrı çubuktu)
	while zp < 60.0:
		var px := 62.0 + dx
		var y0 := _oy(px, zp)
		kaz.append([Vector3(px, y0 - 0.3, zp), Vector3(px + randf_range(-0.12, 0.12), y0 + randf_range(1.95, 2.35), zp + randf_range(-0.08, 0.08)), 0.12, 0.3])
		zp += 0.6
	Mutfak.direkler(self, kaz, Color("6a4c30"), 12)
	for bz: float in [-30.0, -8.0, 16.0]:
		var by := _oy(66.0 + dx, bz)
		# toprak tabya: yığma set (ön yüzü sura bakar), iki yanında toprak dolu sepet siperler, gerisinde top (top topağın üstündeydi)
		var ts := MeshInstance3D.new()
		ts.mesh = Mutfak.toprak_set(9.0, 31 + int(bz))
		ts.material_override = Mutfak.cukur_mat()
		ts.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.55, 0.6)), Vector3(65.0 + dx, by - 0.1, bz))
		add_child(ts)
		var sp: Array = []
		for s: float in [-3.6, -2.7, -1.8, 1.8, 2.7, 3.6]:
			sp.append(Transform3D(Basis.from_scale(Vector3(0.44, 1.25, 0.44)), Vector3(65.4 + dx + absf(s) * 0.1, by + 0.35, bz + s)))
		Mutfak.sepetler(self, sp)
		EsyaModel.bombard(self, Vector3(68.6 + dx, _oy(68.6 + dx, bz) + 0.05, bz), -90.0, 1.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var colors := [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8"), Color("b8a888")]
	var bands := [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a")]
	for i in 170:
		var p := Vector3(rng.randf_range(72.0, 300.0) + dx, 0, rng.randf_range(-150.0, 130.0))
		p.y = _oy(p.x, p.z)
		var cr := rng.randf_range(1.8, 3.4)
		var t := Night.tent(self, p, cr, colors[i % 4], bands[i % 4])
		t.rotation.y = rng.randf() * TAU
		_cadirlar.append([p, cr])
	var oy := _oy(170.0 + dx, -10.0)
	# Otağ: işlemeli yuvarlak padişah çadırı (kırmızı silindir ve koniydi)
	if GModel.koy(self, "otag3", Vector3(170 + dx, oy - 0.2, -10), 90.0, GModel.gercek_hedef("otag3", {"on": "+x", "kat": "kumas", "carpan": 1.15})) == null:
		Props.cyl(self, 9.0, 6.0, Vector3(170 + dx, oy + 3.0, -10), Color("b3262d"), Vector3.ZERO, 16)
		Props.cyl(self, 9.4, 5.0, Vector3(170 + dx, oy + 8.5, -10), Color("c8323a"), Vector3.ZERO, 16, 0.4)
		Props.ball(self, 0.8, Vector3(170 + dx, oy + 11.5, -10), Color("d8b040"), Vector3.ONE, 8)
	for i in 64:
		var p := _ocak_yeri(rng, i)
		p.y = _oy(p.x, p.z)
		var fire := Node3D.new()
		fire.position = p
		add_child(fire)
		# Ocak ateşi: dizden bele alev (2,4-6 m'lik alevde çadırlar yanıyor gibiydi); uzakta seçilmesini parıltısı ve dumanı sağlar
		var sz := 1.0 + clampf((p.x - dx - 66.0) / 214.0, 0.0, 1.1) * 0.9
		Mutfak.ates_kume(fire, 0.0, 0.42 * sz, 0.85 * sz, 2.6)
		Flame.glow(fire, Vector3(0, 0.5 * sz, 0), 3.8 * sz, 1.0)
		fire.scale = Vector3.ONE * 0.01
		_fires.append(fire)
		if i % 5 == 0:
			var l := OmniLight3D.new()
			l.position = Vector3(0, 1.5, 0)
			l.light_color = Color("ff9a4a")
			l.light_energy = 2.5
			l.omni_range = 16.0
			fire.add_child(l)
	_ordugah_halki(dx)
	_uzak_atesler(dx)
	for i in 9:
		var hp := Vector3(330.0 + dx + rng.randf_range(-20.0, 20.0), 0.0, -200.0 + i * 50.0)
		hp.y = _oy(hp.x, hp.z) - 6.0
		Props.ball(self, rng.randf_range(40.0, 70.0), hp, Color("6a6048"), Vector3(1.0, 0.45, 1.3), 10)


## Ocak bir çadırın önünde yanar (sura bakan yanında), başka çadırın içinde değil. Yakındaki çadırlar daha sık seçilir.
func _ocak_yeri(rng: RandomNumberGenerator, i: int) -> Vector3:
	var p := Vector3.ZERO
	for deneme in 24:
		# İlk sekizi surun karşısındaki ön sıralarda: başındakiler gözle seçilsin
		var c: Array = _cadirlar[rng.randi_range(0, _cadirlar.size() - 1)]
		var cp: Vector3 = c[0]
		if i < 8 and deneme < 20 and (cp.x > _dis_x + 95.0 or absf(cp.z - _orta) > 42.0):
			continue
		var a := PI + rng.randf_range(-0.7, 0.7)
		p = cp + Vector3(cos(a), 0, sin(a)) * (float(c[1]) + 2.6)
		var acik := true
		for d: Array in _cadirlar:
			var dp: Vector3 = d[0]
			acik = acik and Vector2(p.x - dp.x, p.z - dp.z).length() > float(d[1]) + 2.2
		for f in _fires:
			acik = acik and Vector2(p.x - f.position.x, p.z - f.position.z).length() > 5.5
		if acik:
			break
	return p


## Ordunun geri kalanı: ova boyunca yüzlerce küçük ateş. Sayım bitince, gece inerken çoğalır (sayılanlar yalnız _fires)
const UZAK_ATES := 420
var _uzak: Array[MultiMeshInstance3D] = []


func _uzak_atesler(dx: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4773
	var alev: Array = []
	var hale: Array = []
	while alev.size() < UZAK_ATES:
		var p := Vector3(dx + 84.0 + pow(rng.randf(), 0.7) * 236.0, 0.0, rng.randf_range(-190.0, 170.0))
		var acik := true
		for d: Array in _cadirlar:
			var dp: Vector3 = d[0]
			if Vector2(p.x - dp.x, p.z - dp.z).length() < float(d[1]) + 1.4:
				acik = false
				break
		if not acik:
			continue
		p.y = _oy(p.x, p.z)
		var b := rng.randf_range(0.8, 1.35)
		alev.append(Transform3D(Basis.from_scale(Vector3(0.55, 0.95, 0.55) * b), p))
		hale.append(Transform3D(Basis.from_scale(Vector3.ONE * 4.4 * b), p + Vector3(0, 0.45 * b, 0)))
	_uzak = [Flame.scatter_flames(self, alev, 2.2), Flame.scatter_glows(self, hale, 1.1)]
	_uzak_ates_say(0.0)


func _uzak_ates_say(oran: float) -> void:
	for m in _uzak:
		m.visible = oran > 0.0
		m.multimesh.visible_instance_count = int(oran * UZAK_ATES)


## Ordugâh boş değil: ön sıradaki ateşlerin başında oturanlar, topların yanında topçular; birkaç ocağın ince dumanı
func _ordugah_halki(dx: float) -> void:
	var yakin := _fires.duplicate()
	yakin.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return Vector2(a.position.x - _dis_x, (a.position.z - _orta) * 1.4).length() < Vector2(b.position.x - _dis_x, (b.position.z - _orta) * 1.4).length())
	for i in mini(7, yakin.size()):
		Mutfak.ates_basi(self, (yakin[i] as Node3D).position, PI, 121 + i, 3, _oy)
	var l: Array = []
	for bz: float in [-30.0, -8.0, 16.0]:
		for s: float in [-1.0, 1.0]:
			var q := Vector3(69.4 + dx + 0.5 * s, 0.0, bz + s * 1.7)
			q.y = _oy(q.x, q.z)
			var sp := (Scenery._H_ISCI if s < 0.0 else Scenery._H_KIRMIZI).duplicate()
			sp["pose"] = "sohbet_iki_el" if s < 0.0 else "goge_bak"
			l.append([Transform3D(Basis(Vector3.UP, -s * 1.2), q), sp])
	Crowd.idle_vary(Crowd.place(self, l, false, false), {"max_mm": 2, "turn": 0.25})


## Ovanın zemini (hub yereli): v2'de arazi (IstGeo), değilse kesimin ova düzeyi
func _oy(x: float, z: float) -> float:
	if IstBaglama.aktif():
		var w := IstBaglama.v2(Vector3(x, 0.0, z))
		return IstGeo.h(w.x, w.z) - IstBaglama.xf.origin.y
	return SurHub.h(Vector3(0, SurHub.arayuz().y_ova(), 0)).y


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[10] = "10H.1"
	var f := GameState.flags
	f["direnc"] = {"d2": 2, "d3": 3}.get(GameState.autotest_variant, 1)
	f["breach_taped"] = true


func _wait(sec: float) -> void:
	await get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else sec, false).timeout     # duraklatmada akmaz


# ================================================================ ana akış

## Bölüm sinematik HUD'da oynar. Meşale işinde serbest kalan oyuncu V'ye basınca ya da selfie çubuğunu kullanınca, dışarıdan bakış
## biterken Player HUD'u normale çeviriyor (fesi de unutuyor): çanta şeridi ve nişangâh konuşmanın kalanında ekranda kalıyordu.
func _process(delta: float) -> void:
	_aksam_yuru(delta)
	if _yolda and not player.frozen:
		var gp := player.global_position
		player.global_position = Vector3(clampf(gp.x, YOL.x, YOL.y), gp.y, clampf(gp.z, YOL.z, YOL.w))
	if not _sinematik or hud.cinematic or player._outfit_busy:
		return
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_cinematic(true)


## Akşam bölüm boyunca ilerler (gök yalnız açılışta kuruluyordu: güneş hiç batmıyor, yakılan meşalenin farkı görülmüyordu).
## _aksam_h: hedef saat, 0 güneş ufkun üstünde · 1 güneş battı. Işık her karede yumuşak kayar; göğün rengi ve güneşin yönü küçük
## basamaklarla yazılır (her yazış göğün yansıma küpünü yeniden kurdurur: küp bu yüzden küçültülür).
var _aksam_h := 0.0
var _aksam_u := 0.0
var _aksam_son := -1.0
var _gok0 := {}
func _aksam_yuru(delta: float) -> void:
	if _aksam_u >= _aksam_h or not city.sur_yeni:
		return
	var e: Environment = city.get("_env")
	var g: DirectionalLight3D = city.get("_sun")
	if e == null or g == null:
		return
	_aksam_u = minf(_aksam_u + delta * 0.022, _aksam_h)
	var u := _aksam_u
	e.tonemap_exposure = lerpf(0.9, 0.68, u)
	e.background_energy_multiplier = lerpf(1.0, 0.78, u)
	# Güneş sönerken gölge de koyulaşır ama yüzler ve taş okunur kalır; çadırlar kararınca ateşler seçilir (0,46'da gündüz gibiydi)
	e.ambient_light_energy = lerpf(0.34, 0.17, smoothstep(0.0, 0.7, u))
	_uzak_ates_say(smoothstep(0.76, 1.0, u))
	e.ambient_light_color = Color("c8a8a0").lerp(Color("8f92bc"), u)
	e.fog_light_color = Color("b86a48").lerp(Color("5c4862"), u)
	g.light_energy = lerpf(1.05, 0.16, u)
	g.light_color = Color("ff9a5a").lerp(Color("ff6438"), u)
	if u < _aksam_son + 0.035 and u < _aksam_h:
		return
	_aksam_son = u
	g.rotation_degrees = Vector3(lerpf(-5.0, -0.9, u), 85, 0)
	var m := e.sky.sky_material as ShaderMaterial if e.sky != null else null
	if m == null:
		return
	if _gok0.is_empty():
		e.sky.radiance_size = Sky.RADIANCE_SIZE_64
		for ad: String in ["tepe", "orta", "ufuk", "pus", "isik_renk", "golge_renk"]:
			_gok0[ad] = m.get_shader_parameter(ad)
	for ad: String in _gok0:
		var k: Vector3 = {"tepe": Vector3(0.42, 0.46, 0.66), "orta": Vector3(0.52, 0.48, 0.68), "ufuk": Vector3(0.88, 0.58, 0.50),
			"pus": Vector3(0.80, 0.55, 0.52), "isik_renk": Vector3(0.70, 0.46, 0.46), "golge_renk": Vector3(0.52, 0.50, 0.66)}[ad]
		m.set_shader_parameter(ad, (_gok0[ad] as Vector3) * Vector3.ONE.lerp(k, u))


func _run() -> void:
	_sinematik = true
	hud.set_fade(1.0)
	Audio.music("byzantium_evening" if ResourceLoader.exists("res://assets/audio/music/byzantium_evening.ogg") else "tender")
	await hud.card([[tr("UI_CH12B_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH12B_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()      # imleç ekranda kalıyor, yürürken fareyle bakılamıyordu
	player.gravity_on = false
	player.global_position = WALL_TOP
	player.face((Vector3(90.0, 8.0, -12.0) + OFS))
	await hud.fade_to(0.0, 1.4)
	await _wait(1.5)
	player.face(city.emperor.global_position + Vector3(0, 1.5, 0))
	city.emperor.look_target = player
	await _k("D12B_K_01")
	await _t("D12B_T_02")
	# Buradan güneş batana kadar oyuncu serbest: İmparator surda yürür, anlattıkları yürürken dinlenir (50 sn donuk duruluyordu)
	var soz: Array = []
	if GameState.flags.get("byz_letter", false):
		soz.append(["SPK_EMPEROR", "D12B_K_LETTER"])       # 10H'de verdiği mektup Sultan'a gitmedi: İmparator anar (hiç söz edilmiyordu)
	# Gece yapılanları İmparator biliyor
	var f := GameState.flags
	# Cümle, o gece gerçekten yapılanlara göre parça parça kurulur (eski: yalnız Direniş sayısı)
	var done_lines: Array[String] = []
	if f.get("breach_taped", false):
		done_lines.append("D12B_K_DONE_GEDIK")
	if f.get("giust_armored", false):
		done_lines.append("D12B_K_DONE_OMUZ")
	elif f.get("giust_warned", false):
		done_lines.append("D12B_K_DONE_UYARI")
	if f.get("chain_watch", false):
		done_lines.append("D12B_K_DONE_NOBET")
	if not done_lines.is_empty():
		# İlk cümlede "da/de" bağlacı öncülsüz kalır: tek başına söylenen UYARI/NOBET ve tek hediyede tekil kapanış
		for i in done_lines.size():
			var key: String = done_lines[i]
			soz.append(["SPK_EMPEROR", key + "_1" if i == 0 and key in ["D12B_K_DONE_UYARI", "D12B_K_DONE_NOBET"] else key])
		soz.append(["SPK_EMPEROR", "D12B_K_DONE_SON" if done_lines.size() > 1 else "D12B_K_DONE_SON_1"])
	elif _direnc >= 1:
		soz.append(["SPK_EMPEROR", "D12B_K_DONE_%d" % _direnc])
	# Dört gün önce: gemiler karadan Haliç'e (Tolga o kızaklardan birinden kaymıştı, Bölüm 2)
	soz.append(["SPK_EMPEROR", "D12B_K_SHIPS"])
	soz.append(["SPK_TOLGA", "D12B_T_SHIPS"])
	await _surda_yuru(soz)
	# Güneş ordugâhın üstüne batar; şehirde akşam duası için çanlar çalar
	Audio.sfx("church_bell", -8.0, 0.9)
	_aksam_h = 0.35
	await _gunese_bak()
	_mesaleci_gelsin()
	await hud.soz_akisi([["SPK_EMPEROR", "D12B_K_03"],
		# Kadri'yi tanımayan onu düşünmez
		["SPK_TOLGA", "D12B_T_04" if GameState.has_met("kadri") else "D12B_T_04_PLAIN", _light_fires.bind(9.0)]])
	hud.set_objective("")
	_yolda = false
	# İlk seçime kadar 75-84 sn kesintisiz donuk dinleniyordu: ordugâhta ateşler yanarken Tolga da surun bir meşalesini yakar
	# (kalan ikisini İmparator gidince), sonra konuşma İmparator'un yanında sürer
	_aksam_h = 0.6
	await _light_torches_yourself(true)
	await _wait(0.5)                         # tutuşan alev bir an görülsün
	_nobetciler_cekil()
	# Sfrancis'in sayımı: surları tutacak adamlar (kuşatmadan önce, gizli). Oyuncu kendisi döner, İmparator anlatırken
	# ovadaki ateşleri sayar ("Ateşlerini sayıyorum, o yetiyor"; 21 sn donuk dinleniyordu)
	await _ates_say()
	await _imparatora_don()
	hud.set_objective("")
	_aksam_h = 0.75
	city.emperor.look_target = player
	await _k("D12B_K_Q")
	var pick: int = {"lie": 1, "year": 2}.get(GameState.autotest_variant, 0)
	var c := await hud.choose(["UI_CH12B_CANT_SAY", "UI_CH12B_LIE", "UI_CH12B_YEAR"], 12.0, pick)
	match c:
		1:
			await _t("D12B_T_LIE")
			await _k("D12B_K_LIE")
			_outcome = "12B.2"
		2:
			await _t("D12B_T_YEAR")
			await _k("D12B_K_YEAR")
			_outcome = "12B.3"
		_:
			await _t("D12B_T_CANT_SAY")
			await _k("D12B_K_CANT_SAY")
			GameState.flags["honest_with_sultan"] = true
			GameState.flags["byz_honest"] = true
			_outcome = "12B.1"
	await _wait(0.6)
	# Her akşamki gibi: İmparator ile Sfrancis surları dolaşmaya gider; arkalarında meşaleler yakılır. Oyuncu serbesttir: onlar
	# kuleye yürürken kalan meşalelere başlar (bir dakikadır donuktu, üstüne on saniye iki sırtı izliyordu)
	player.frozen = false
	_yolda = true
	await hud.soz_akisi([["SPK_EMPEROR", "D12B_K_END"], ["SPK_EMPEROR", "D12B_K_WALK", func() -> void:
		city.emperor.look_target = sphrantzes      # "Gel, Yorgi": bakışı boş olan konuşan oyuncuya çevriliyordu
		sphrantzes.look_target = city.emperor
		sphrantzes.emote("nod")]])
	_aksam_h = 0.9
	if city.sur_yeni:
		_kuleye_gir()
		_mesaleci_kapiya()
	else:
		await _kuleye_gir_eski()
	await _light_torches_yourself()
	_aksam_h = 1.0
	await _son_bakis()
	# Pencere 07:15'te (26 Nisan öğlesi) açılacaktı; Tolga gün batımında hâlâ surda. Hikmet son dakikaya (07:29) alır:
	# Büro onu gün batımında alıp gün batımına bırakır, Bölüm 13'te saat 07:29 (D*_DUSK replikleri).
	GameState.flags["late_window"] = true
	# Telsiz: 8.4'te Hikmet 1453'te, Urban'ın atölyesinde: yine telsizden konuşur (_H1453; 10H'deki _radio_ok düzeni). Bağ
	# sıfırsa 8.4'te telsiz sahnesi atlanır, değilse yalnız "telsiz sessiz"
	# Telsiz elde, ordugâh karşıda, güneş batmışken konuşulur (haber kararmış ekranda veriliyordu); ekran son sözle kararır
	if GameState.telsiz_bag > 0:
		await hud.soz_akisi([["SPK_HIKMET", "D12B_H_RADIO"], ["SPK_TOLGA", "D12B_T_RADIO"]])
	elif str(GameState.chapter_outcomes.get(8, "")) != "8.4":
		await hud.soz_akisi([["SPK_TOLGA", "D9_T_RADIO_DEAD"]])
	await _wait(1.2)
	player.frozen = true
	_yolda = false
	await hud.fade_to(1.0, 1.4)
	# Dünya burada yazılmaz: eski bir kayıttan kalan ertelemeyi sil, hükmü kuşatma verecek
	GameState.flags.erase("world10")
	await _end_chapter()


## TAŞIMA-10 =yuru: gerçek Player botu sur yolunda (yerçekimi açık): üç meşale, kuleye açılan kapının önü, yolun başı.
## Eski ve yeni sette aynı noktalar (bölümün kendi değişkenleri). Satır: T9YURU … OZET (tests/_ist/tasima9_bot.gd)
func _tasima10_yuru() -> void:
	var BOT := load("res://tests/_ist/tasima9_bot.gd")
	hud.set_cinematic(false)
	player.gravity_on = true
	var yy := DOOR.y
	var bacak: Array = []
	for t in _torches:
		bacak.append(["mesale_%.1f" % t.global_position.z, Vector3(YOL_X, yy, t.global_position.z), yy])
	bacak.append(["kapi_onu", Vector3(DOOR.x, yy, DOOR.z - 0.8), yy])
	bacak.append(["yol_basi", Vector3(YOL_X, yy, YOL.z + 0.4), yy])
	await BOT.yuru(self, player, hud, WALL_TOP + Vector3(0, 0.1, 0), bacak, "yeni" if city.sur_yeni else "eski")


## Eski kutu surda (--eskisur=12b) kuleye çıkış: siyah boyalı kapıya yürürler.
func _kuleye_gir_eski() -> void:
	sphrantzes.set_activity("")
	if _liste:
		_liste.visible = false               # yürürken listeyi koynuna koyar
	city.emperor.look_target = null
	var tw := create_tween().set_parallel(true)
	tw.tween_property(city.emperor, "position", DOOR + Vector3(0.35, 0, -0.9), _d(3.2))
	tw.tween_property(sphrantzes, "position", DOOR + Vector3(-0.35, 0, -1.3), _d(2.8))
	player.face(DOOR + Vector3(0, 1.5, 0))
	# Meşaleleri onlar gidince Tolga kendisi yakar (aşağıda): çakmağıyla, çakmak yoksa nöbetçinin bıraktığı yanan meşaleyle
	# Taş üstünde iki kişinin adımları (adımsız kayıyorlardı)
	for k in 10:
		get_tree().create_timer(k * 0.3, false).timeout.connect(func():
			Audio.sfx_at("footstep_stone_%d" % (k % 4 + 1), city.emperor, -8.0))
	await tw.finished
	# Kapıdan içeri: kapı kulenin gövdesine çizili, çarpışmasında açıklık yok. Eskiden 0,2 m girip bir saniye yarı gövdeleri
	# duvarda bekliyorlardı (CI'da WALKTHRU): artık yan yana kararan kapının ardında tümüyle kaybolana dek yürürler, sonra
	# gizlenirler. Bilerek girilen kapı (26'daki poterna gibi): içinden geçme denetimi saymaz.
	for k in 2:
		var n: Person = [city.emperor, sphrantzes][k]
		n.set_meta("no_audit", true)
		var t2 := create_tween()
		t2.tween_property(n, "position", DOOR + Vector3(0.25 - 0.5 * k, 0, 0.9), _d(1.2))
	Audio.sfx_at("door_metal", city.emperor, -6.0)       # kule kapısı
	await _wait(1.3)
	city.emperor.visible = false
	sphrantzes.visible = false


## İmparator mazgal boyunca yürür, anlatır; oyuncu yanında gider. Yol sözlere yayılıdır: her sözde biraz ilerler, durup aralıktan
## dışarı bakar, yolun ucundan dönüp Sfrancis'in yanına gelir (4 m'yi sekiz saniyede yürüyüp kalan sözleri dikilerek söylüyordu,
## Sfrancis de oyuncunun arkasında kalıyordu). Oyuncu geride kalırsa söz onu bekler.
var _yolda := false           # oyuncu sur yolunda serbest: yolun dışına (ve kapıya) geçemez
func _surda_yuru(soz: Array) -> void:
	var imp: Person = city.emperor
	hud.marker_in_cinematic = true
	hud.marker.hide_near = 2.4
	hud.set_objective(tr("UI_OBJ12B_WALK"), imp, 2.0)
	_kapi_tut(true)
	_yolda = true
	player.frozen = false
	imp.look_target = null
	imp.set_meta("no_yield", true)
	sphrantzes.set_meta("no_yield", true)
	sphrantzes.look_target = imp
	var y := EMP_AT.y
	var ic := EMP_AT.x - 1.0                  # Sfrancis'in önünden geçerken yolun ortası
	var nokta: Array[Vector3] = [imp.position, Vector3(ic, y, _orta + 1.7), Vector3(ic, y, _orta - 1.2),
		Vector3(EMP_AT.x - 0.2, y, YOL.z + 2.3), Vector3(EMP_AT.x, y, _orta - 0.85)]
	if not city.sur_yeni:
		nokta = [imp.position, imp.position + Vector3(0, 0, -4.2)]
	var boy := 0.0
	for i in nokta.size() - 1:
		boy += nokta[i].distance_to(nokta[i + 1])
	var akan: Array = []
	for i in soz.size():
		var l: Array = (soz[i] as Array).duplicate()
		l.append(_imp_ilerle.bind(nokta, boy * i / soz.size(), boy * (i + 1) / soz.size(), i == 0))
		akan.append(l)
	await hud.soz_akisi(akan, {"konusan": imp, "menzil": 3.6})
	if _imp_tw != null and _imp_tw.is_running():
		await _imp_tw.finished
	imp.set_meta("no_yield", false)
	sphrantzes.set_meta("no_yield", false)


var _imp_tw: Tween
func _imp_ilerle(nokta: Array[Vector3], s0: float, s1: float, ilk: bool) -> void:
	var imp: Person = city.emperor
	imp.look_target = null
	if _imp_tw != null and _imp_tw.is_valid():
		_imp_tw.kill()                        # söz erken geçildiyse kaldığı yerden sürer
	var bas := float(imp.get_meta("yol_s", s0))
	var sn := (s1 - bas) / 0.72               # konuşa konuşa, ağır adım
	_imp_tw = create_tween()
	if ilk:
		_imp_tw.tween_interval(_d(0.8))
	_imp_tw.tween_method(func(u: float) -> void:
		imp.set_meta("yol_s", u)
		imp.position = _yol_nokta(nokta, u), bas, s1, _d(sn))
	_imp_tw.tween_callback(func() -> void:
		imp.face_toward(Vector3(90.0, 12.0, imp.position.z))
		imp.look_target = player)
	for k in int(sn / 0.52):
		get_tree().create_timer(_d(0.8 * float(ilk) + k * 0.52), false).timeout.connect(func():
			if _imp_tw.is_running():
				Audio.sfx_at("footstep_stone_%d" % (k % 4 + 1), imp, -12.0))


static func _yol_nokta(n: Array[Vector3], s: float) -> Vector3:
	for i in n.size() - 1:
		var b := n[i].distance_to(n[i + 1])
		if s <= b or i == n.size() - 2:
			return n[i].lerp(n[i + 1], clampf(s / maxf(b, 0.01), 0.0, 1.0))
		s -= b
	return n[-1]


## İmparator'un yanına yürünür, o sayımı anlatırken oyuncu karşıdaki ateşleri gözüyle sayar: nişangâhın üstünden geçen ateş bir an
## harlanır, hedefteki sayı artar. Saymadan dinlemek de olur, söz bitince sahne sürer.
func _ates_say() -> void:
	var imp: Person = city.emperor
	if GameState.autotest and not GameState.pace:
		sphrantzes.emote("nod")
		await _k("D12B_K_COUNT")
		await _t("D12B_T_COUNT")
		await _k("D12B_K_COUNT2")
		_kapi_tut(false)
		return
	_yolda = true
	player.frozen = false
	hud.marker_in_cinematic = true
	hud.marker.metre = true
	hud.set_objective(tr("UI_OBJ12B_BACK"), imp, 1.6)
	var t := 0.0
	while not GameState.autotest and t < 25.0 and Vector2(player.global_position.x - imp.global_position.x, player.global_position.z - imp.global_position.z).length() > 3.2:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	imp.look_target = player
	sphrantzes.look_target = null
	sphrantzes.face_toward(player.global_position)
	hud.soz_akisi([["SPK_EMPEROR", "D12B_K_COUNT", func(): sphrantzes.emote("nod")], ["SPK_TOLGA", "D12B_T_COUNT"],
		["SPK_EMPEROR", "D12B_K_COUNT2", func() -> void:
			imp.look_target = null
			imp.set_meta("no_face_player", true)      # ovaya bakar: bakışı boş olan konuşan oyuncuya çevriliyordu
			imp.face_toward(Vector3(90.0, 12.0, imp.global_position.z))]], {"konusan": imp, "menzil": 7.0})
	hud.marker.metre = false                 # ovadaki ateşler: "55 m" yazısı ordugâhı surun dibinde gösteriyordu
	hud.set_objective(tr("UI_OBJ12B_FIRES") % 0, _aralik_nokta(_orta))
	var sayilan := {}
	while hud.chain_busy():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var goz := player.camera.global_position
		var yon := -player.camera.global_basis.z
		for f in _fires:
			if sayilan.has(f) or f.scale.x < 0.5:
				continue
			var d := f.global_position + Vector3(0, 0.5, 0) - goz
			if yon.angle_to(d) > 0.045 or not _gorus_acik(d):
				continue
			sayilan[f] = true
			var tw := f.create_tween()
			tw.tween_property(f, "scale", Vector3.ONE * 1.9, 0.18).set_trans(Tween.TRANS_SINE)
			tw.tween_property(f, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_SINE)
			Audio.sfx("timer_tick", -26.0, 0.8)
			hud.set_objective(tr("UI_OBJ12B_FIRES") % sayilan.size())
			break
	if imp.has_meta("no_face_player"):
		imp.remove_meta("no_face_player")
	player.frozen = true
	_yolda = false
	_kapi_tut(false)
	hud.marker_in_cinematic = false
	hud.marker.metre = true


## Dış korkuluktaki aralığın ortası (hedef işareti buraya konur)
func _aralik_nokta(z: float) -> Vector3:
	return Vector3(_dis_x if _dis_x > 0.0 else 90.0 + OFS.x, DOOR.y + 1.5, z)


func _yakin_aralik() -> float:
	var en := _orta
	for z in _aralik:
		if absf(z - player.global_position.z) < absf(en - player.global_position.z):
			en = z
	return en


## Bu yöne bakan göz taşa mı bakıyor: bakış dış korkuluğu dişlerin üstünden ya da bir mazgal aralığından mı geçiyor
func _gorus_acik(yon: Vector3) -> bool:
	if _aralik.is_empty():
		return true
	var g := player.camera.global_position
	if yon.x <= 0.01:
		return false
	var p := g + yon * maxf((_dis_x - g.x) / yon.x, 0.0)
	if p.y > DOOR.y + 1.9:
		return true
	if p.y < DOOR.y + 1.15:
		return false
	for z in _aralik:
		if absf(p.z - z) < 0.40:
			return true
	return false


## Ovaya açık bir yerden bakılana dek (en çok sn) bekler. İşaret, bakış taşta kalırken en yakın aralığı gösterir.
## yakin: aralığa en çok bu kadar uzaktan (dış korkuluktan, m) bakılmış sayılır
func _ovaya_baksin(yazi: String, nokta: Vector3, sn: float, aci: float, yakin := 99.0) -> bool:
	hud.marker_in_cinematic = true
	hud.marker.hide_near = 0.9
	hud.marker.metre = false
	var ara := _yakin_aralik()
	hud.set_objective(yazi, _aralik_nokta(ara))
	var t := 0.0
	var bakti := 0.0
	while t < sn and bakti < 0.8:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		if _yakin_aralik() != ara:
			ara = _yakin_aralik()
			hud.set_objective(yazi, _aralik_nokta(ara))
		var bakis := -player.camera.global_basis.z
		var gp := player.global_position
		var dibinde := yakin > 90.0 or _dis_x - gp.x < yakin and absf(gp.z - ara) < 0.8
		bakti = bakti + dt if dibinde and bakis.angle_to(nokta - player.camera.global_position) < aci and _gorus_acik(bakis) else 0.0
	hud.marker.metre = true
	return bakti >= 0.8


## "Bak. Güneş...": İmparator ovaya döner; oyuncu bir mazgal aralığından kendisi bakınca (en çok 12 sn) söz başlar
func _gunese_bak() -> void:
	var gunes := Vector3(90.0, 9.0, -10.0) + OFS
	city.emperor.look_target = null
	city.emperor.face_toward(Vector3(90.0, 12.0, city.emperor.position.z))
	sphrantzes.look_target = null
	if GameState.autotest:
		hud.set_objective(tr("UI_OBJ12B_SUN"), gunes)
		player.face(gunes)
		return
	await _ovaya_baksin(tr("UI_OBJ12B_SUN2"), gunes, 12.0, 0.42)
	hud.set_objective("")


## Son bakış: oyuncu bir aralığa kendisi yürür, akşamın ateşlerine bakar (son görüntü taş korkuluktu). Gelmezse yanaştırılır.
func _son_bakis() -> void:
	var ova := Vector3(90.0, 7.0, -10.0) + OFS
	if GameState.autotest and not GameState.pace or not city.sur_yeni:
		hud.set_objective("")
		await _yuru_bak(player.global_position, ova, 0.9)
		return
	player.frozen = false
	_yolda = true
	if _mesaleci != null:                    # işi bitti: şehir yanından güney kulesine döner, mazgalların önü boş kalır
		var x := SurHub.ic_yol_x()
		_mesaleci.look_target = null
		_yuru_kisi(_mesaleci, [Vector3(x - 0.7, DOOR.y, _mesaleci.position.z - 1.0), Vector3(x - 0.5, DOOR.y, YOL.z - 0.4), Vector3(x - 0.45, DOOR.y, YOL.z - 4.4)], 1.4)
	await _wait(0.5)
	# Aralığın dibine gelir: 3 m geriden ordugâh iki dişin arasında bir karış görünüyordu
	var bakti := await _ovaya_baksin(tr("UI_OBJ12B_LOOK"), ova, 14.0, 0.5, _dis_x - YOL.y + 0.55)
	hud.set_objective("")
	hud.marker_in_cinematic = false
	if not bakti:
		player.frozen = true
		await _yuru_bak(Vector3(minf(_dis_x - 0.95, YOL.y), player.global_position.y, _yakin_aralik()), ova, 1.6)
		player.frozen = false


## Yeni surda kuleye çıkış. DOOR kulenin yan yüzündeki gerçek geçit (2,2 m), ardında oda var. İmparator Sfrancis'in önünden geçer,
## Sfrancis yarım adım gerisinden yürür; ikisi geçitten geçip odada ova yanına (+x) döner. Oyuncu bu sırada serbesttir (kalan
## meşaleler); geçidin nöbetçisi onlar geçince ortaya geçip kapatır. Gizlenme yalnız görülmezken olur.
const KULE_HIZ := 1.2
func _kuleye_gir() -> void:
	var imp: Person = city.emperor
	for n: Person in [imp, sphrantzes]:
		n.set_meta("no_yield", true)         # yan yana geçerken birbirini itmesinler
	imp.look_target = null
	sphrantzes.look_target = imp
	var yan := Vector3(0.3, 0, _orta + 0.85 - DOOR.z)
	var son := _kule_yolu(imp, [yan, Vector3(0.6, 0, -1.2), Vector3(0.6, 0, 1.6), Vector3(2.5, 0, 2.0)], 0.0)
	var bekle := (imp.position.distance_to(DOOR + yan) + 0.7) / KULE_HIZ
	get_tree().create_timer(_d(bekle), false).timeout.connect(func():
		sphrantzes.look_target = null
		sphrantzes.set_activity("")
		if _liste:
			_liste.visible = false)          # yürürken listeyi koynuna koyar
	var son2 := _kule_yolu(sphrantzes, [Vector3(0.35, 0, -1.4), Vector3(-0.1, 0, 1.5), Vector3(2.1, 0, 2.2)], bekle)
	# İki kişinin taş üstünde adımları; kulenin içinde uzaklaşarak sürer
	for k in 36:
		get_tree().create_timer(k * 0.28, false).timeout.connect(func():
			if k % 2 == 0 or k * 0.28 > bekle:
				Audio.sfx_at("footstep_stone_%d" % (k % 4 + 1), imp if k % 2 == 0 else sphrantzes, -8.0 - maxf(0.0, k - 20.0) * 0.8))
	if son.is_running():
		await son.finished
	if son2.is_running():
		await son2.finished
	_kapi_tut(true)


## n'yi noktalardan (DOOR'a göre) aynı hızla yürütür, sonunda gizler.
func _kule_yolu(n: Person, noktalar: Array, bekle: float) -> Tween:
	var tw := create_tween()
	if bekle > 0.0:
		tw.tween_interval(_d(bekle))
	var son := n.position
	for p: Vector3 in noktalar:
		tw.tween_property(n, "position", DOOR + p, _d(son.distance_to(DOOR + p) / KULE_HIZ))
		son = DOOR + p
	tw.tween_callback(_gormezken_gizle.bind(n))
	return tw


## Odada duran kişi, oyuncu geçitten içeri bakıyorsa göz önünde yok olmaz: bakış başka yere dönünce gizlenir
func _gormezken_gizle(n: Person) -> void:
	while is_instance_valid(n) and not (GameState.autotest and not GameState.pace):
		var p := n.global_position + Vector3(0, 1.2, 0)
		var q := PhysicsRayQueryParameters3D.create(player.camera.global_position, p, 1)
		var v := get_world_3d().direct_space_state.intersect_ray(q)
		if not player.camera.is_position_in_frustum(p) or (not v.is_empty() and (v["position"] as Vector3).distance_to(p) > 0.8):
			break
		await get_tree().create_timer(0.3, false).timeout
	if is_instance_valid(n):
		n.visible = false


## n surda p'ye yürür (adım sesiyle), sonunda is_ çağrılır
func _yuru_kisi(n: Person, yol: Array, hiz := 1.4, is_ := Callable()) -> Tween:
	n.set_meta("no_yield", true)
	n.look_target = null
	var tw := create_tween()
	var son := n.position
	var sure := 0.0
	for p: Vector3 in yol:
		var sn := son.distance_to(p) / hiz
		sure += sn
		tw.tween_property(n, "position", p, _d(sn))
		son = p
	if is_.is_valid():
		tw.tween_callback(is_)
	for k in int(sure / 0.46):
		get_tree().create_timer(_d(k * 0.46), false).timeout.connect(func() -> void:
			if tw.is_running():
				Audio.sfx_at("footstep_stone_%d" % (k % 4 + 1), n, -13.0))
	return tw


## Güney kulesinden elinde yanan meşaleyle bir nöbetçi gelir, sönük meşalenin yanında durup onu gösterir: işi oyuncuya o verir
## (kimse istemeden meşale yakılıyordu)
func _mesaleci_gelsin() -> void:
	if _mesaleci == null:
		return
	var t := _torches[0].position
	var yer := Vector3(t.x + 1.15, DOOR.y, t.z - 0.15)
	_yuru_kisi(_mesaleci, [Vector3(yer.x, yer.y, YOL.z - 0.6), yer], 1.4, func() -> void:
		_mesaleci.face_toward(t)
		_mesaleci.look_target = player)


## Oyuncu meşaleyi yakana dek arada bir yine gösterir
var _gosteriyor := false
func _goster_tekrar() -> void:
	_gosteriyor = true
	while _gosteriyor and is_instance_valid(_mesaleci):
		_mesaleci.emote("point")
		await get_tree().create_timer(4.5, false).timeout


func _mesale_elinde(on: bool) -> void:
	var m := _mesaleci.find_child("Torch", true, false) as Node3D if _mesaleci else null
	if m:
		m.visible = on


## İmparator'un bir baş işaretiyle iki nöbetçi güney kulesine çekilir: gizli sayı onların yanında söylenmez
func _nobetciler_cekil() -> void:
	if _mesaleci == null:
		return
	_mesale_elinde(true)                     # verdiği meşaleyi geri almıştır
	city.emperor.look_target = _uc_nobet
	city.emperor.emote("nod")
	var x := SurHub.ic_yol_x()
	_mesaleci.look_target = null
	_yuru_kisi(_mesaleci, [Vector3(x - 0.45, DOOR.y, YOL.z - 0.6), Vector3(x - 0.45, DOOR.y, YOL.z - 4.4)], 1.3)
	_yuru_kisi(_uc_nobet, [Vector3(x + 0.5, DOOR.y, YOL.z - 0.5), Vector3(x + 0.5, DOOR.y, YOL.z - 3.8)], 1.1)


## İmparator giderken meşaleci yine çıkar, kapının yanındaki son iki meşaleye gelir: çakmağı olmayan oyuncuya meşalesini verir,
## oyuncu işi bırakırsa kalanları o yakar
func _mesaleci_kapiya() -> void:
	if _mesaleci == null:
		return
	_mesale_elinde(true)
	await _wait(3.5)
	var x := SurHub.ic_yol_x() + (0.8 if player.global_position.x < SurHub.ic_yol_x() else -0.5)      # oyuncunun durmadığı yandan
	_yuru_kisi(_mesaleci, [Vector3(x, DOOR.y, YOL.z - 0.4), Vector3(x, DOOR.y, _torches[1].position.z - 2.6),
		Vector3(_torches[1].position.x + 1.2, DOOR.y, _torches[1].position.z - 1.0)], 1.6, func() -> void:
			_mesaleci.look_target = player
			var sonuk := _torches.filter(func(t: Node3D) -> bool: return not (t.get_node("Flame") as Node3D).visible)
			if sonuk.is_empty():                 # oyuncu o yürürken hepsini yakmış
				_mesaleci.emote("nod")
				return
			sonuk.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.position.distance_to(_mesaleci.position) < b.position.distance_to(_mesaleci.position))
			_mesaleci.face_toward(sonuk[0].position)
			_mesaleci.emote("point"))


## Nöbetçi meşaleyi kendisi yakar: dibine yürür, elindeki alevi başına değdirir, meşale o an tutuşur (kendiliğinden yanıyordu)
func _nobetci_yakar(t: Node3D) -> void:
	if _mesaleci == null:
		return
	_mesale_elinde(true)
	var yer := Vector3(t.position.x + 0.85, DOOR.y, t.position.z - 0.3)
	var tw := _yuru_kisi(_mesaleci, [yer], 1.5)
	if tw.is_running():
		await tw.finished
	_mesaleci.face_toward(t.position)
	_mesaleci.emote("offer2")
	await _wait(0.55)
	_mesale_yan(t)
	await _wait(0.6)


func _mesale_yan(t: Node3D) -> void:
	(t.get_node("Flame") as Node3D).visible = true
	create_tween().tween_property(t.get_node("Light"), "light_energy", 2.2, _d(0.5))
	Audio.sfx_at("fire_crackle", t, -8.0, 1.2)


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


## Ordugâhın ateşleri birer birer yanar (dur süresinde hepsi).
func _light_fires(dur: float) -> void:
	var order := _fires.duplicate()
	order.shuffle()
	for i in order.size():
		var fire: Node3D = order[i]
		var t := create_tween()
		t.tween_interval(_d(dur) * float(i) / order.size())
		t.tween_property(fire, "scale", Vector3.ONE, _d(0.6))
		if i % 7 == 0 and city.sur_yeni:       # birkaç ocağın ince dumanı, ateş yanınca
			t.tween_callback(Scenery.smoke_column.bind(self, fire.position, true))


## İmparator gitti, sur kararıyor: Tolga meşaleleri kendisi yakar (v0.99.95; çakmakla ya da elde yanan meşaleyle). Eskiden konuşma baştan sona
## seyirdi; en yakın meşaleyi sahne yakıyor, ötekileri görünmez bir nöbetçi yakıyordu. Oyuncu sur yolunda yürür, her
## meşalenin dibinde E. Yerçekimi kapalı bölümde sur yolunun dışına (iç kenar boşluk) çıkılmaz.
## tek: konuşmanın ortasındaki kısa iş, bir meşale yanınca (ya da 30 sn'de nöbetçi yakınca) biter.
var _kapi_nobet: Person


func _kapi_tut(on: bool) -> void:
	if not is_instance_valid(_kapi_nobet):
		return
	var tw := create_tween()
	tw.tween_property(_kapi_nobet, "position", DOOR + (Vector3(0, 0, -0.1) if on else Vector3(-0.88, 0, -0.2)), _d(0.9))
	tw.tween_callback(func(): _kapi_nobet.rotation.y = PI)


var _verecek := false
func _light_torches_yourself(tek := false) -> void:
	var left: Array[Node3D] = []
	for t in _torches:
		if tek and t != _torches[0]:         # "gösterilen meşaleyi yak": iş yalnız işaretin gösterdiği meşaledir
			continue
		if not (t.get_node("Flame") as Node3D).visible:
			left.append(t)
	if left.is_empty():
		return
	var sure := 30.0 if tek else 90.0
	var with_lighter := "lighter" in GameState.bag
	var bos_el: bool = player.hands_free
	_verecek = false                         # çakmaksız oyuncu nöbetçinin meşalesini alır (yanına gelince)
	if with_lighter:
		_cakmak_ele()
	elif _mesaleci != null and not (GameState.autotest and not GameState.pace):
		_verecek = true
	else:
		player.show_prop("torch", 120.0)     # nöbetçinin bıraktığı yanan meşale (çakmak 10B'de harcandıysa)
		if is_instance_valid(player._prop_item):
			player._prop_item.set_meta("tutus_sap", [Vector3(0, -0.09, 0), Vector3.UP])     # sol yumruk sapı sarar (elsiz duruyordu)
		player.hand_tuck = true              # boş sağ el kadrajdan iner
	# Bölüm sinematik HUD'da oynar: hedef işareti burada özellikle açılır (bölümün tek serbest işi işaretsizdi) ve
	# meşaleler 3 m aralıklı olduğundan yakında da görünür kalır
	hud.marker_in_cinematic = true
	hud.marker.hide_near = 1.2
	if tek:                                  # sondaki işte İmparator hâlâ geçitten geçiyor: nöbetçi o geçince ortaya geçer (_kuleye_gir)
		_kapi_tut(true)
		_goster_tekrar()
	hud.marker.metre = true
	# İlk iş tek meşale (sayaç 0/3 deyip birincide kesiliyordu), sonda kalanlar sayılır
	var yazi := func() -> String: return tr("UI_OBJ12B_TORCH1") if tek else tr("UI_OBJ12B_TORCH2") % left.size()
	var hedef_ := func() -> Vector3:
		if _verecek:                         # önce elinde alev olan nöbetçi
			return _mesaleci.global_position + Vector3(0, 2.0, 0)
		var n: Node3D = _torches[0] if tek and left.has(_torches[0]) else _en_yakin(left)
		return n.global_position + Vector3(0, 2.0, 0)
	hud.set_objective(yazi.call(), hedef_.call())
	player.frozen = false
	_yolda = true
	var t0 := 0.0
	var yandi := false
	while not left.is_empty() and t0 < sure and not (tek and yandi):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t0 += get_process_delta_time()
		var gp := player.global_position
		if _verecek and not tek and Engine.get_process_frames() % 15 == 0:
			hud.set_objective(yazi.call(), hedef_.call())      # nöbetçi yürüyor: işaret onunla
		if _verecek and gp.distance_to(_mesaleci.global_position) < 2.1:
			_verecek = false
			hud.set_objective(yazi.call(), hedef_.call())
			_mesaleci.emote("nod")
			_mesale_elinde(false)
			player.show_prop("torch", 120.0)
			if is_instance_valid(player._prop_item):
				player._prop_item.set_meta("tutus_sap", [Vector3(0, -0.09, 0), Vector3.UP])
			player.hand_tuck = true
		var near := _en_yakin(left)          # iki meşale de menzildeyken dibindeki yanar (listedeki son yanıyordu)
		if _mesale_uzak(near) >= 1.6:
			near = null
		if GameState.autotest and near == null:
			player.global_position = Vector3(YOL_X, gp.y, _en_yakin(left).global_position.z)
			continue
		if player._outfit_busy or _verecek:
			near = null                      # kendine dışarıdan bakarken E meşaleyi yakmaz
		hud.set_prompt(tr("UI_PROMPT12B_TORCH") if near else "")
		if near and (Input.is_action_just_pressed("interact") or GameState.autotest):
			hud.set_prompt("")
			player.frozen = true
			await _mesaleye_uzan(near, with_lighter)
			_mesale_yan(near)
			left.erase(near)
			yandi = true
			if with_lighter and _mesaleci != null and _mesaleci.global_position.distance_to(near.global_position) < 3.0:
				_mesaleci.emote("surprise")      # avuçtan çıkan alev: çakmağı ilk kez görüyor
			if tek or left.is_empty():
				hud.set_objective("")
			else:
				hud.set_objective(yazi.call(), hedef_.call())
			player.frozen = false
	hud.set_prompt("")
	hud.marker_in_cinematic = false
	_verecek = false
	_gosteriyor = false
	if with_lighter:
		if bos_el and player._hand_shown:
			player.toggle_hands_free()       # çakmak cebe girer, el yine boş
		else:
			player.hold_default()
	else:
		player.hand_tuck = false
		player.drop_prop()
	if not (tek and yandi) and not left.is_empty():
		# Süre doldu: nöbetçi yürür, kendisi yakar
		hud.set_objective("")
		if _mesaleci != null:
			for t: Node3D in ([_torches[0]] if tek else left):
				await _nobetci_yakar(t)
		else:
			_light_torches(_torches[0] if tek else null)
	player.frozen = GameState.autotest and not GameState.pace


func _mesale_uzak(t: Node3D) -> float:
	var gp := player.global_position
	return Vector2(t.global_position.x - gp.x, t.global_position.z - gp.z).length()


func _en_yakin(l: Array[Node3D]) -> Node3D:
	var en: Node3D = l[0]
	for t in l:
		if _mesale_uzak(t) < _mesale_uzak(en):
			en = t
	return en


## Meşalenin dibine gelir ve ateşi başına değdirir; ateş değdiği an döner (el kendiliğinden geri iner). Eskiden meşale 1,6 m
## öteden, alevsiz çakmakla ve el değmeden tutuşuyordu.
const MESALE_BAS := Vector3(0.0, 1.8, 0.07)      # Night.torch(1,8): zifte batırılmış bezin tepesi
func _mesaleye_uzan(t: Node3D, cakmak: bool) -> void:
	var bas := t.global_position + MESALE_BAS
	var gp := player.global_position
	var to := Vector2(gp.x - t.global_position.x, gp.z - t.global_position.z)
	to = (to.normalized() if to.length() > 0.05 else Vector2.RIGHT) * clampf(to.length(), 0.6, 0.72)
	var yer := Vector3(clampf(t.global_position.x + to.x, YOL.x, YOL.y), gp.y, clampf(t.global_position.z + to.y, YOL.z, YOL.w))
	for n: Person in [city.emperor, sphrantzes]:
		if n.visible and Vector2(n.global_position.x - yer.x, n.global_position.z - yer.z).length() < 0.6:
			yer = gp                             # dibinde biri duruyor: içine girmeden olduğu yerden uzanır
	if yer.distance_to(gp) > 0.3:
		Audio.sfx("footstep_stone_1", -12.0)
	if cakmak:
		_cakmak_ele()                            # yolda telefona, kolonyaya geçtiyse ya da eli boşalttıysa: yaklaşırken çakmağı alır
	await _yuru_bak(yer, bas, 0.4)
	Audio.sfx("fuse_burn", -14.0, 1.6)
	if GameState.autotest and not GameState.pace:
		return
	# Başın oyuncuya bakan alt yüzü: ateş önünden yalar (tam ortasına uzanan el ve alev başın arkasında kayboluyordu)
	var hedef := player.camera.to_local(bas) + Vector3(0.05, -0.02, 0.17)
	if cakmak and is_instance_valid(player._held_model) and player.hand.visible:
		player.cakmak_yak(1.1)
		var alev := player.camera.to_local(player._held_model.to_global(Vector3(0, 0.2, 0)))
		if player._hand_tween and player._hand_tween.is_running():
			player._hand_tween.kill()
		var el := create_tween()
		player._hand_tween = el
		el.tween_property(player.hand, "position", player.hand.position + (hedef - alev).limit_length(0.4), 0.35).set_trans(Tween.TRANS_SINE)
		el.tween_interval(0.35)
		el.tween_property(player.hand, "position", player._hand_base, 0.35).set_trans(Tween.TRANS_SINE)
	elif is_instance_valid(player._prop_item):
		# Elde yanan meşalenin kendisi eğilip başa uzanır (kameraya bağlı eşya: el hareketi onu kıpırdatmıyordu)
		var es := player._prop_item
		var y0 := es.position
		var r0 := es.rotation_degrees
		var r1 := Vector3(-35.0, r0.y, r0.z)
		var uc := Basis.from_euler(r1 * (PI / 180.0)) * Vector3(0, 0.2, 0)
		var ut := create_tween()
		ut.tween_property(es, "position", y0 + (hedef - uc - y0).limit_length(0.4), 0.35).set_trans(Tween.TRANS_SINE)
		ut.parallel().tween_property(es, "rotation_degrees", r1, 0.35)
		ut.tween_interval(0.35)
		ut.tween_property(es, "position", y0, 0.35).set_trans(Tween.TRANS_SINE)
		ut.parallel().tween_property(es, "rotation_degrees", r0, 0.35)
	await _wait(0.6)


## Çakmak ele gelir: oyuncu serbestken tekerlekle, 1-5 ile başka eşyaya geçmiş ya da eli boşaltmış olabilir (hold_now boş elde
## eşyayı yalnız iki saniye gösterir). Oyuncunun seçimi unutulmaz, iş bitince hold_default onu geri verir.
func _cakmak_ele() -> void:
	if player.held_item() != "lighter" or not player._hand_shown:
		player.select_item(GameState.bag.find("lighter") + 1, false)


## Oyuncuyu yere götürürken bakışını noktaya çevirir (anlık sıçrama yok).
func _yuru_bak(yer: Vector3, nokta: Vector3, sn: float) -> void:
	var to := nokta - yer
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y - player.eye_height, Vector2(to.x, to.z).length())
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "global_position", yer, _d(sn)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(yaw - player.rotation.y, -PI, PI), _d(sn)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player.camera, "rotation:x", pitch, _d(sn)).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Meşaleden sonra Tolga İmparator'un yanına, eski yerine döner: konuşma uzaktan sürmesin, çıkışta geçit karşısında kalsın.
func _imparatora_don() -> void:
	var yuz := city.emperor.global_position + Vector3(0, 1.5, 0)
	var yol: Array[Vector3] = []
	if city.sur_yeni:
		# Üçü de kadrajda: İmparator bir yanda, Sfrancis öbür yanda, aralarında batan güneş ve ordugâh. Oyuncu zaten karşılarında,
		# uygun uzaklıktaysa yürütülmez, yalnız bakışı döner (gidip geri çekiliyordu)
		var yer := Vector3(EMP_AT.x - 2.3, player.global_position.y, _orta + 0.15)
		var gp := player.global_position
		if gp.x > yer.x + 0.45 or gp.x < yer.x - 0.7 or absf(gp.z - yer.z) > 1.1:
			yol.append(yer)
		yuz = city.emperor.global_position.lerp(Vector3(EMP_AT.x, DOOR.y, _orta), 0.45) + Vector3(0, 1.45, 0)
		if yol.is_empty():
			await _yuru_bak(gp, yuz, 0.6)
	else:
		var ara := Vector3(YOL_X - 0.3, player.global_position.y, city.emperor.global_position.z)
		if player.global_position.z > ara.z - 0.6:
			yol.append(ara)                          # İmparator'un ardındaysa şehir yanından dolaşır, içinden geçmez
		yol.append(Vector3(WALL_TOP.x, player.global_position.y, WALL_TOP.z))
	for p in yol:
		var uz := player.global_position.distance_to(p)      # hiç yürümediyse de bakışı İmparator'a döner (süreyi etrafa bakarak doldurdu)
		for k in int(uz / 0.75):
			get_tree().create_timer(k * 0.34, false).timeout.connect(Audio.sfx.bind("footstep_stone_%d" % (k % 4 + 1), -14.0))
		await _yuru_bak(p, yuz, maxf(uz / 2.2, 0.35))


## Surdaki meşaleler: bir nöbetçi sırayla yakıyormuş gibi, arka arkaya (Tolga'nın yaktığı atlanır). yalniz: yalnız o meşale.
func _light_torches(yalniz: Node3D = null) -> void:
	for i in _torches.size():
		var t := _torches[i]
		if (t.get_node("Flame") as Node3D).visible or (yalniz != null and t != yalniz):
			continue
		var tw := create_tween()
		tw.tween_interval(_d(0.9 + i * 0.9))
		tw.tween_callback(func():
			(t.get_node("Flame") as Node3D).visible = true
			Audio.sfx("fire_crackle", -18.0, 1.2))
		tw.tween_property(t.get_node("Light"), "light_energy", 2.2, _d(0.5))


func _k(key: String) -> void:
	city.emperor.talking = true
	await hud.say("SPK_EMPEROR", key)
	city.emperor.talking = false


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	GameState.set_outcome(12, _outcome)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		var nxt := Siege.gate("res://scenes/chapter13.tscn", "walls")
		print("AUTOTEST chapter=12b -> %s outcome=%s" % [nxt.get_file().get_basename().trim_prefix("chapter"), _outcome])
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file(nxt)
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene(Siege.gate("res://scenes/chapter13.tscn", "walls"))
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW12B_TITLE")
	c.nodes = [
		{"id": "walls", "key": "FLOW12B_WALLS", "pos": Vector2(0.5, 0.14)},
		{"id": "12B.1", "key": "FLOW_12B_1", "pos": Vector2(0.18, 0.42), "outcome": true},
		{"id": "12B.2", "key": "FLOW_12B_2", "pos": Vector2(0.5, 0.42), "outcome": true},
		{"id": "12B.3", "key": "FLOW_12B_3", "pos": Vector2(0.82, 0.42), "outcome": true},
		{"id": "siege", "key": "FLOW12B_SIEGE", "pos": Vector2(0.5, 0.72)},
	]
	c.edges = [["walls", "12B.1"], ["walls", "12B.2"], ["walls", "12B.3"], ["12B.1", "siege"], ["12B.2", "siege"], ["12B.3", "siege"]]
	c.taken["walls"] = true
	c.taken[_outcome] = true
	c.taken["siege"] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH12B_STATS") % _direnc,
		tr("UI_FLOW_LEGEND"),
		Siege.next_line("UI_FLOW12B_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "12B.1", "lie": "12B.2", "year": "12B.3", "d2": "12B.1", "d3": "12B.1", "next": "12B.1"}[v]
	var world: String = GameState.flags.get("world10", "")
	var want_world := ""      # dünyayı kuşatma yazar
	var ok: bool = _outcome == expected and world == want_world and GameState.chapter_outcomes.get(12, "") == _outcome
	if not ok:
		printerr("AUTOTEST: beklenen %s/%s, gelen %s/%s" % [expected, want_world, _outcome, world])
	print("AUTOTEST %s chapter=12b variant=%s outcome=%s world=%s honest=%s" % ["PASS" if ok else "FAIL", v, _outcome, world,
		str(GameState.flags.get("honest_with_sultan", false))])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.gravity_on = false
	# 1) İmparator ve Sfrancis, arkada ordugâhın ateşleri yanıyor
	_light_fires(0.1)
	player.global_position = WALL_TOP + Vector3(-0.2, 0, -1.6)
	player.face(city.emperor.global_position + Vector3(2.0, 1.3, 0.4))
	await get_tree().create_timer(0.8, false).timeout
	hud.bark("SPK_EMPEROR", "D12B_K_COUNT2", 30.0)
	await _snap("c12b_01_son_aksam.png")
	# 2) Mazgalın arasından ordugâh: çit, toplar, ateşler
	player.global_position = WALL_TOP + Vector3(1.2, 0, 0.2)
	player.face((Vector3(80.0, 6.0, -14.0) + OFS))
	hud.bark("SPK_EMPEROR", "D12B_K_03", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _snap("c12b_02_ordugah.png")
	# 3) Gel, Yorgi: kuleye yürüyüş, meşaleler yanmış
	_light_torches()
	await get_tree().create_timer(3.8, false).timeout
	city.emperor.position = DOOR + Vector3(0.35, 0, -1.6)
	city.emperor.face_toward(DOOR)
	sphrantzes.position = DOOR + Vector3(-0.35, 0, -2.0)
	sphrantzes.face_toward(DOOR)
	player.global_position = WALL_TOP
	player.face(DOOR + Vector3(0, 1.2, 0))
	hud.bark("SPK_EMPEROR", "D12B_K_WALK", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _snap("c12b_03_yorgi.png")
	get_tree().quit()


func _snap(name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)
