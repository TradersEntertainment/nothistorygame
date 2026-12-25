class_name Street1977
extends Node3D
## Bölüm 15, T3: 1977 İstanbul'unda bir mahalle caddesi, düğünün ertesi sabahı (Kurtuluş).
## Cadde x boyunca uzanır (iş x ∈ [-20, 20] arasında; iki uçta karşısı apartmanlı enine sokak); kuzey kaldırımında kahvehane ve Emniyet Sigorta acentesi,
## güney kaldırımında gazete kulübesi ve simitçi. Yolda park etmiş yetmişler arabaları, gidip gelen sarı bir dolmuş.
## Acentenin içi: müdür Ferit Bey'in masası (kapıya dönük), ziyaretçi sandalyesi, daktilolu kâtip, boş bir masa.

const Cadde := preload("res://scripts/level/cadde77.gd")
const Esya := preload("res://scripts/level/buro_esya.gd")
const SPAWN := Vector3(-17.0, 0.0, 4.2)
const KIOSK := Vector3(-11.5, 0.0, 3.85)               # gazete kulübesi (güney kaldırımı, yüzü caddeye)
const NEWSAGENT := Vector3(-11.5, 0.0, 4.45)
const KAHVE := Vector3(-1.0, 0.0, -5.0)               # kahvehanenin ön yüzü (kuzey cephe)
const AGENCY_DOOR := Vector3(10.0, 0.0, -5.0)
const FERIT_POS := Vector3(10.0, 0.0, -10.0)          # acente müdürü, masasının arkasında oturur
const FERIT_DESK := Vector3(10.0, 0.0, -9.2)
const VISITOR := Vector3(10.0, 0.05, -8.05)           # ziyaretçi sandalyesi (Tolga burada oturur)
const TOLGA_DESK := Vector3(6.75, 0.0, -7.6)          # boş masa: batı duvarında, daktilolu
const TOLGA_CHAIR := Vector3(7.55, 0.05, -7.6)

const C_ROAD := Color("4e4c48")
const C_WALK := Color("a8a294")
const FACADES := [Color("d8c7a4"), Color("b98a68"), Color("c9cdb8"), Color("d8b88a"), Color("a8b4b8"), Color("caa08a")]

var newsagent: Person
var ferit: Person
var clerk: Person
var kahveci: Person
var radio_light: OmniLight3D
var dolmus: Node3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1977
	Audio.voice_space("outdoor")
	_build_env()
	_build_ground()
	_build_north()
	_build_south()
	_build_street_props()
	_build_kiosk()
	_build_kahve()
	_build_agency()
	_build_people()


func _build_env() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("7aa4cc")
	sm.sky_horizon_color = Color("f0dcc0")
	sm.ground_horizon_color = Color("d8c8b0")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b0a088")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.9
	e.fog_enabled = true
	e.fog_light_color = Color("e8d8c0")
	e.fog_density = 0.008
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 60, 0)        # sabah güneşi: doğudan (+x), alçak, sıcak
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)


func _build_ground() -> void:
	Cadde.zemin(self)
	_build_uclar()


## Caddenin iki ucu: enine sokak, karşısında apartmanlar; sokak iki yanda da eve dayanır. Eskiden yol ±45'te boşluğa açılıyordu,
## oyuncu ondan önce x ±20,5'te görünmez duvara çarpıyordu.
func _build_uclar() -> void:
	Cadde.D.gunduz = true
	var dg := [Color("ece4d2"), Color("7a5236"), Color("5f7466"), Color("e2dcc8")]
	var r := RandomNumberGenerator.new()
	r.seed = 4519
	for sx: float in [-1.0, 1.0]:
		Cadde.Mutfak.kati(self, Vector3(9.0, 0.2, 30.0), Vector3(sx * 49.4, -0.1, 0))
		Cadde._duzlem(self, Vector3(sx * 47.5, -0.002, 0), Vector2(5.2, 25.0), Cadde.yol_mat(0))
		Cadde._duzlem(self, Vector3(sx * 50.6, 0.012, 0), Vector2(1.2, 25.0), Cadde.yol_mat(1))
		var o := Cadde.Ofis.new()
		for i in 21:
			o.kutu(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * 50.0, 0.02, -12.0 + i * 1.2)), Vector3(1.185, 0.1, 0.17), 0.022, Color("a39c8e").darkened(0.05 * ((i * 7) % 4)))
		o.kur(self)
		var kar := Node3D.new()
		kar.position = Vector3(sx * 51.2, 0, 0)
		kar.rotation.y = -sx * PI * 0.5
		add_child(kar)
		for i in 3:
			Cadde.apartman(kar, [-13.2, -4.6, 4.2][i], [-4.6, 4.2, 13.2][i], [3, 4, 3][i] + int(sx > 0.0 and i == 0), FACADES[(i * 2 + int(sx > 0.0)) % FACADES.size()], dg[(i + int(sx > 0.0)) % 4], r, [], [], i != 1)
		for sz: float in [-1.0, 1.0]:      # sokağın iki yanındaki evler
			var son := Node3D.new()
			son.position = Vector3(sx * 47.8, 0, sz * 12.4)
			son.rotation.y = PI if sz > 0.0 else 0.0
			add_child(son)
			Cadde.apartman(son, -4.0, 4.0, 3, FACADES[(int(sz) + 3 + int(sx > 0.0)) % FACADES.size()], dg[int(sz > 0.0)], r, [], [], true)
	Cadde.D.gunduz = false


## Kuzey yaka (z = -5): kahvehane (x -4..2) ve acentenin (x 6..14) zemin katı açık; güney yaka (z = +5): üç dükkân.
## Güney yakanın yereli ters: yerel x = −dünya x.
func _build_north() -> void:
	Cadde.D.gunduz = true
	var yan := Node3D.new()
	yan.position = Vector3(0, 0, -5.0)
	add_child(yan)
	var dg := [Color("ece4d2"), Color("7a5236"), Color("e2dcc8"), Color("5f7466")]
	var seg := [[-44.0, -34.5, 4], [-34.5, -26.0, 3], [-26.0, -15.8, 4], [-15.8, -4.0, 3], [-4.0, 2.0, 4], [2.0, 6.0, 3], [6.0, 14.0, 4], [14.0, 24.0, 3], [24.0, 33.0, 4], [33.0, 44.0, 3]]
	for i in seg.size():
		var a: Array = seg[i]
		var acik: Array = [[a[0], a[1]]] if i in [4, 6] else []
		Cadde.apartman(yan, a[0], a[1], a[2], FACADES[(i * 2 + 1) % FACADES.size()], dg[i % 4], _rng, acik, [[-15.8, -14.2]], absf((a[0] + a[1]) * 0.5) > 29.0)


func _build_south() -> void:
	var yan := Node3D.new()
	yan.position = Vector3(0, 0, 5.0)
	yan.rotation.y = PI
	add_child(yan)
	var dg := [Color("e2dcc8"), Color("6b4a34"), Color("ece4d2"), Color("4f6470")]
	# dükkânlar (dünya x): bakkal -4, berber 4,5, terzi 15
	var dk := [[-4.0, 3.7, "BAKKAL · ŞEKER · ÇAY · GAZOZ", Color("2f5fa8"), "bakkal"], [4.5, 3.7, "BERBER CEMAL · TIRAŞ 5 TL", Color("8a2b22"), "berber"], [15.0, 3.8, "TERZİ · PANTOLON PAÇASI GENİŞLETİLİR", Color("3a6b3a"), "terzi"]]
	var seg := [[-44.0, -34.0, 3], [-34.0, -25.0, 4], [-25.0, -16.5, 3], [-16.5, -7.5, 4], [-7.5, 0.5, 3], [0.5, 9.5, 4], [9.5, 20.0, 3], [20.0, 29.0, 4], [29.0, 37.0, 3], [37.0, 44.0, 4]]
	for i in seg.size():
		var a: Array = seg[i]
		var acik: Array = []
		for q: Array in dk:
			if q[0] > a[0] and q[0] < a[1]:
				acik.append([-float(q[0]) - float(q[1]) * 0.5, -float(q[0]) + float(q[1]) * 0.5])
		Cadde.apartman(yan, -float(a[1]), -float(a[0]), a[2], FACADES[(i * 5 + 3) % FACADES.size()], dg[i % 4], _rng, acik, [[14.0, 15.0], [10.0, 13.0], [-9.0, -8.0]], absf((a[0] + a[1]) * 0.5) > 29.0)
	for q: Array in dk:
		Cadde.dukkan(yan, -float(q[0]), q[1], q[2], q[3], q[4], _rng)
	Cadde.D.gunduz = false
	# Duvarda afişler (yapıştırılmış kâğıt)
	var posters := [[Vector3(-14.5, 1.7, 4.985), "SİNEMA\n'HALAYIN KUYRUĞU'\nYAKINDA", Color("c8323a")],
		[Vector3(8.5, 1.6, 4.985), "KAYIP: FES\nKIRMIZIMSI\nBULANA ÇAY", Color("2a2a30")]]
	var o := Cadde.Ofis.new()
	for pp in posters:
		o.kutu(Transform3D(Basis(Vector3.BACK, 0.02), pp[0]), Vector3(0.8, 1.1, 0.006), 0.002, Color("efe5c8"))
		for e: float in [-1.0, 1.0]:
			o.kutu(Transform3D(Basis(), pp[0] + Vector3(0, e * 0.49, -0.004)), Vector3(0.72, 0.03, 0.003), 0.001, pp[2])
		Props.label(self, pp[1], pp[0] + Vector3(0, 0, -0.012), 22, pp[2], Vector3(0, 180, 0), 0.7)
	o.kur(self)


func _build_street_props() -> void:
	var o := Cadde.Ofis.new()
	# Kuzey kaldırımında ahşap elektrik direkleri, aralarında sarkan teller; güneyde sokak lambaları
	var dx := [-42.0, -29.0, -14.2, 4.0, 21.5, 36.0]
	for i in dx.size():
		Cadde.Mutfak.esya(self, "mekan2/elektrik_diregi_1977", Vector3(dx[i], 0, -3.42), Vector3(1.5, 6.4, 1.5), 90.0)
		Cadde.Mutfak.kati(self, Vector3(0.24, 3.0, 0.24), Vector3(dx[i], 1.5, -3.42))
		if i > 0:
			for k in 3:
				Cadde.D.tel(o, Vector3(dx[i - 1], 6.15, -3.42 + (k - 1) * 0.42), Vector3(dx[i], 6.15, -3.42 + (k - 1) * 0.42), 0.45, 1, 0.009)
	for q: Array in [[-14.2, Vector3(-12.0, 5.2, 4.95)], [4.0, Vector3(1.8, 5.4, 4.95)], [4.0, Vector3(5.6, 6.6, -4.95)], [21.5, Vector3(17.0, 5.6, 4.95)]]:
		Cadde.D.tel(o, Vector3(q[0], 6.05, -3.42), q[1], 0.35, 1, 0.008)
	for x: float in [-36.0, -22.5, -8.2, 8.0, 22.5, 36.0]:
		Cadde.Mutfak.esya(self, "mekan2/sokak_lambasi_1977", Vector3(x, 0, 3.45), Vector3(1.5, 5.4, 1.5), 90.0)
		Cadde.Mutfak.kati(self, Vector3(0.2, 3.0, 0.2), Vector3(x, 1.5, 3.45))
	# Park etmiş arabalar: herkes gidiş yönüne bakar (sağdan trafik)
	_sedan(Vector3(-7.4, 0, -2.0), PI, Color("e8d9b0"))
	_sedan(Vector3(4.6, 0, -2.0), PI, Color("a8382a"))
	_sedan(Vector3(16.5, 0, 2.0), 0.0, Color("5f8f7c"))
	_sedan(Vector3(-24.0, 0, 2.0), 0.0, Color("4a6f9e"))
	_sedan(Vector3(-31.0, 0, -2.0), PI, Color("d8d4c8"))
	_sedan(Vector3(29.0, 0, -2.0), PI, Color("c98a3a"))
	# Dolmuş: sarı, tavanında tabela; cadde boyunca gidip gelir
	dolmus = Node3D.new()
	add_child(dolmus)
	_dolmus_body(dolmus)
	Cadde.Mutfak.kati(dolmus, Vector3(4.3, 1.45, 1.66), Vector3(0, 0.75, 0))
	_dolmus_yeri(0.0)
	# Simit arabası ve simitçi (güney kaldırımı)
	var sc := Vector3(-4.7, 0, 3.8)
	Cadde.Mutfak.esya(self, "istanbul2026/istanbul2026_simit_tezgahi", sc, Vector3(1.3, 1.75, 0.85), 90.0)
	Cadde.Mutfak.kati(self, Vector3(0.8, 1.6, 1.3), sc + Vector3(0, 0.8, 0))
	o.kutu(Transform3D(Basis(), sc + Vector3(0, 0.56, -0.655)), Vector3(0.6, 0.16, 0.02), 0.006, Color("f2ead2"))
	Props.label(self, "SİMİT 1 TL", sc + Vector3(0, 0.56, -0.67), 26, Color("a8262a"), Vector3(0, 180, 0), 0.55)
	# Sokak tabelası: emaye levha
	Cadde.tabela(self, o, Vector3(-15.0, 2.6, -4.95), Vector2(1.4, 0.32), Color("2f5fa8"), Color("f0ead8"), "KURTULUŞ CAD.", 26, Color("f4f1ea"))
	o.kur(self)


## Dolmuşun yolu: batıdaki enine sokaktan çıkar, köşeyi döner, caddeyi boydan boya geçer, doğudaki sokağa sapıp durur.
## m: yol başından metre. Yeri ve burnunun yönünü verir
const DOLMUS_YOL := [6.8, 4.712, 88.8, 4.712, 6.2]
var _dol_m := 0.0
var _dol_bekle := 4.0

func _dolmus_yeri(m: float) -> void:
	var p: Vector3
	var yon: Vector3
	var y: Array = DOLMUS_YOL
	if m < y[0]:
		p = Vector3(-47.4, 0, -9.5 + m)
		yon = Vector3.BACK
	elif m < y[0] + y[1]:
		var a: float = (m - y[0]) / 3.0
		p = Vector3(-44.4 - cos(a) * 3.0, 0, -2.7 + sin(a) * 3.0)
		yon = Vector3(sin(a), 0, cos(a))
	elif m < y[0] + y[1] + y[2]:
		p = Vector3(-44.4 + (m - y[0] - y[1]), 0, 0.3)
		yon = Vector3.RIGHT
	elif m < y[0] + y[1] + y[2] + y[3]:
		var a: float = (m - y[0] - y[1] - y[2]) / 3.0
		p = Vector3(44.4 + sin(a) * 3.0, 0, 3.3 - cos(a) * 3.0)
		yon = Vector3(cos(a), 0, sin(a))
	else:
		p = Vector3(47.4, 0, 3.3 + m - y[0] - y[1] - y[2] - y[3])
		yon = Vector3.BACK
	dolmus.position = p
	dolmus.rotation.y = atan2(-yon.z, yon.x)


func _process(delta: float) -> void:
	if dolmus == null or not is_visible_in_tree():
		return
	var kam := get_viewport().get_camera_3d()
	var k := to_local(kam.global_position) if kam else Vector3(INF, 0, 0)
	if _dol_m >= 111.2:
		# Yolun sonunda durur; iki uç da gözden uzakken batıdan yeniden gelir (oyuncunun önünde belirip kaybolmaz)
		_dol_bekle -= delta
		if _dol_bekle <= 0.0 and absf(k.x) < 30.0:
			_dol_m = 0.0
			_dol_bekle = 6.0
			_dolmus_yeri(0.0)
		return
	var on := dolmus.transform.affine_inverse() * k
	if on.x > 1.2 and on.x < 6.0 and absf(on.z) < 1.5 and absf(on.y) < 3.0:
		return      # önünde biri var: durur
	var viraj := _dol_m < 12.0 or _dol_m > 99.0
	_dol_m = minf(_dol_m + delta * (3.2 if viraj else 5.25), 111.2)
	_dolmus_yeri(_dol_m)


## Yetmişlerin yerli sedanı. yaw 0: burnu +x.
func _sedan(p: Vector3, yaw: float, col: Color) -> void:
	Cadde.araba(self, p, yaw, col)


## Dolmuş: sarı sedan, tavanında ışıklı "DOLMUŞ", ön camda hat levhası. Burnu +x
func _dolmus_body(c: Node3D) -> void:
	var boy := Vector3(4.5, 1.5, 1.76)
	Cadde.araba(c, Vector3.ZERO, 0.0, Color("f2bb18"), boy, false)
	var o := Cadde.Ofis.new()
	o.kutu(Transform3D(Basis(), Vector3(-0.15, 1.57, 0)), Vector3(0.24, 0.2, 0.9), 0.04, Color("f6eed6"))
	for e: float in [-0.3, 0.3]:
		o.kutu(Transform3D(Basis(), Vector3(-0.15, 1.475, e)), Vector3(0.1, 0.05, 0.05), 0.01, Color("2a2a2e"))
	o.kur(c)
	Props.label(c, "DOLMUŞ", Vector3(-0.026, 1.57, 0), 26, Color("1a1a1e"), Vector3(0, 90, 0), 0.8)
	Props.label(c, "DOLMUŞ", Vector3(-0.274, 1.57, 0), 26, Color("1a1a1e"), Vector3(0, -90, 0), 0.8)


## Gazete kulübesi (gazeteci içinde ayakta; yüzü caddeye)
func _build_kiosk() -> void:
	Cadde.kulube(self, KIOSK + Vector3(0, 0, -0.2))
	Props.interactable(self, "y_kiosk", Vector3(2.2, 1.6, 0.8), KIOSK + Vector3(0, 0.9, -0.2))


## Çınaraltı Kahvesi: zemin katta açık önlü oda; masalar içeride ve kaldırımda, rafta radyo, duvarda takvim.
func _build_kahve() -> void:
	Cadde.kahve(self, KAHVE, _rng)
	radio_light = OmniLight3D.new()
	radio_light.position = KAHVE + Vector3(-1.31, 2.13, -3.1)
	radio_light.light_color = Color("ffd890")
	radio_light.light_energy = 0.0
	radio_light.omni_range = 2.5
	add_child(radio_light)


## Emniyet Sigorta acentesi: tabela, vitrin camı, kapı; içeride Ferit Bey'in masası, ziyaretçi sandalyesi, kâtibin masası,
## boş masa (daktilolu), dosya dolabı, tavan vantilatörü, duvarda takvim ve "Yangın · Kaza · Hayat" afişi.
func _build_agency() -> void:
	var c := Vector3(10.0, 0, -8.0)
	Cadde.acente(self, FERIT_POS, VISITOR, TOLGA_DESK, TOLGA_CHAIR, _rng)
	var lamp := OmniLight3D.new()
	lamp.position = c + Vector3(1.6, 2.52, -0.4)      # opal kürenin içinde (ayrı yerdeyken küre duvara koca bir gölge düşürüyordu)
	lamp.light_color = Color("fff0d0")
	lamp.light_energy = 1.2
	lamp.omni_range = 7.0
	lamp.shadow_enabled = true
	add_child(lamp)
	# Tavan vantilatörü: pirinç göbek, beş ahşap kanat
	var fan := Node3D.new()
	fan.position = c + Vector3(-0.8, 2.62, -0.3)
	add_child(fan)
	var o := Cadde.Ofis.new()
	o.torna(Transform3D.IDENTITY, [[0.0, -0.08], [0.06, -0.07], [0.09, -0.01], [0.085, 0.05], [0.02, 0.08], [0.016, 0.28], [0.05, 0.3], [0.0, 0.31]], Color("b08a42"), 18, "parlak")
	for k in 5:
		var t := Transform3D(Basis(Vector3.UP, TAU * k / 5.0), Vector3.ZERO)
		o.kutu(t * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.42, 0, 0)), Vector3(0.58, 0.012, 0.13), 0.005, Color("6a4428"))
		o.kutu(t * Transform3D(Basis(), Vector3(0.12, 0, 0)), Vector3(0.14, 0.014, 0.03), 0.004, Color("b08a42"), "parlak")
	o.kur(fan)
	# Vantilatör lambanın üstünde döner: gölgesi tavanda tırtıklı lekeler yapıyordu
	for m in fan.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ftw := fan.create_tween().set_loops()
	ftw.tween_property(fan, "rotation:y", TAU, 2.4).from(0.0)


## Sokakta ve kahvehanede insanlar: gazeteci, kahveci, tavla oynayan iki ihtiyar, gazete okuyan biri,
## acentede Ferit Bey (2026'daki müdürün babası: aynı yüz, simsiyah saç) ve kâtip; birkaç yaya.
func _build_people() -> void:
	newsagent = Person.new({"coat": Color("6a5a48"), "pants": Color("3a3a42"), "hat": "fedora", "mustache": true, "glasses": true, "skin": Color("d8a880")})
	newsagent.position = NEWSAGENT
	newsagent.set_meta("no_unclip", true)
	newsagent.set_meta("spk", "SPK_NEWSAGENT")      # konuşan gazeteci portre denetiminde tanınsın
	add_child(newsagent)
	newsagent.face_toward(NEWSAGENT + Vector3(0, 0, -1))
	kahveci = Person.new({"coat": Color("f0ece4"), "pants": Color("3a3a42"), "mustache": true, "hair": Color("2a2a2a"), "skin": Color("d8a070"), "apron": Color("e8e0d0")})
	kahveci.position = KAHVE + Vector3(0.5, 0, -0.4)
	kahveci.set_meta("spk", "SPK_KAHVECI")
	kahveci.set_meta("no_unclip", true)
	add_child(kahveci)
	kahveci.face_toward(KAHVE + Vector3(0.5, 0, 3.0))
	var tray := Node3D.new()
	Props.cyl(tray, 0.16, 0.02, Vector3.ZERO, Color("c0c0c4"), Vector3.ZERO, 12)
	for k in 3:
		Props.cyl(tray, 0.026, 0.08, Vector3(-0.07 + k * 0.07, 0.05, 0), Color("a0301a"), Vector3.ZERO, 8, 0.02)
	EsyaModel.cay_servisi(tray, 0.16, 3)
	kahveci.hold_item(tray, false, false)      # tepsi elde kendi çevresinde dönmez
	# Oturanlar: tavlacılar kaldırımdaki masada karşılıklı, biri içeride gazete okur
	var sitters := [
		[KAHVE + Vector3(-2.35, 0, 0.9), PI / 2.0, {"coat": Color("5a5040"), "pants": Color("3a3430"), "mustache": true, "hair": Color("9a9a9a"), "hat": "fedora"}, ""],
		[KAHVE + Vector3(-1.25, 0, 0.9), -PI / 2.0, {"coat": Color("4a5a6a"), "pants": Color("3a3a42"), "mustache": true, "hair": Color("c8c8c8"), "glasses": true}, ""],
		[KAHVE + Vector3(0.6, 0, -2.15), 0.0, {"coat": Color("6a4a3a"), "pants": Color("3a3430"), "mustache": true, "hair": Color("3a2a1e")}, "paper"],
		[KAHVE + Vector3(1.4, 0, 0.35), 0.0, {"coat": Color("8a7a5a"), "pants": Color("4a4038"), "hair": Color("6a6a6a"), "mustache": true}, ""],
	]
	for e in sitters:
		var p := Person.new(e[2])
		p.set_meta("gderi_tip", "s1977_erkek")      # G25b: kadro modeli tipi
		p.set_meta("gderi_model", ["s1977_erkek", "s1977_dayi", "s1977_genc", "s1977_erkek_b"][sitters.find(e)])      # dört ayrı yüz (tohumla ikisi aynı düşebiliyordu)
		p.position = e[0]
		p.rotation.y = e[1]
		p.set_meta("no_talk", true)
		p.set_meta("no_unclip", true)
		p.set_meta("no_audit", true)
		add_child(p)
		p.set_activity("sit")
		Cadde.sandalye(self, (e[0] as Vector3) - Vector3(sin(e[1]), 0, cos(e[1])) * 0.13, e[1])
		if e[3] == "paper":
			var pp := Node3D.new()
			Esya.gazete_el(pp, 77)
			# Gazete, kişi yerine oturunca eline geçer: eşya gövdeyi kilitliyor, oturuş yarım kalıp adam sandalyenin içinde ayakta duruyordu
			pp.visible = false
			p.add_child(pp)
			get_tree().create_timer(1.4, false).timeout.connect(func() -> void:
				if is_instance_valid(p) and is_instance_valid(pp):
					pp.visible = true
					p.hold_item(pp, true))
	# Acente: Ferit Bey (oturur, yüzü kapıya) ve kâtip (daktilonun başında)
	ferit = Person.new({"face": CharKit.random_face(hash(str(MANAGER_LOOK))), "coat": Color("4a4038"), "pants": Color("2a2a30"), "glasses": true,
		"hair": Color("1a1410"), "mustache": true, "skin": Color("e0b08a")})
	ferit.position = FERIT_POS - Vector3(0, 0, 0.08)      # elleri kucağında: masanın kenarına girmesin
	ferit.set_meta("no_unclip", true)
	ferit.set_meta("spk", "SPK_AGENCY")
	add_child(ferit)
	ferit.set_activity("sit")
	clerk = Person.new({"coat": Color("c87a4a"), "pants": Color("6a4a3a"), "skirt": true, "hat": "bun", "glasses": true, "hair": Color("4a2a18"), "skin": Color("ecc0a0")})
	clerk.set_meta("gderi_tip", "s1977_kadin")      # G25b: kadro modeli tipi
	clerk.set_meta("gderi_model", "s1977_kadin_b")
	clerk.position = Vector3(12.57, 0, -7.6)
	clerk.rotation.y = PI / 2.0
	clerk.set_meta("no_unclip", true)
	clerk.set_meta("no_talk", true)
	add_child(clerk)
	clerk.set_meta("el_hedef", [Vector3(0.075, 0.930, 0.37), Vector3(-0.075, 0.930, 0.37)])      # avuçlar daktilonun tuşlarında
	var de: Node = preload("res://scripts/level/daktilo_el.gd").new()      # parmaklar tuşlarda
	de.set("kisi", clerk)
	de.set("makine", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(13.21, 0.8, -7.6)))
	de.set("acik", 1.35)
	clerk.add_child(de)
	clerk.set_activity("write_desk")      # elleri daktiloda (masadan uzakta, elleri kucağında oturuyordu)
	# Yayalar: çarşı filesiyle bir teyze, okul önlüklü iki çocuk, sohbet eden iki adam (kaldırımda, oyuncunun yolunda değil)
	var walkers := [
		[Vector3(-8.0, 0, -4.4), {"coat": Color("6a7a4a"), "skirt": true, "hat": "scarf", "scarf": Color("e8e0c8"), "pants": Color("4a4038")}, "basket"],
		[Vector3(6.6, 0, 4.5), {"child": true, "coat": Color("2a3a6a"), "pants": Color("2a3a6a")}, ""],
		[Vector3(7.2, 0, 4.6), {"child": true, "coat": Color("2a3a6a"), "pants": Color("2a3a6a"), "skirt": true}, ""],
		[Vector3(17.0, 0, -4.3), {"coat": Color("8a6a4a"), "pants": Color("6a5a48"), "mustache": true, "hair": Color("1a1410")}, ""],
		[Vector3(17.8, 0, -4.1), {"coat": Color("3a4a5a"), "pants": Color("8a7a5a"), "mustache": true, "hair": Color("2a1e14")}, ""],
	]
	for i in walkers.size():
		var w := Person.new(walkers[i][1])
		w.set_meta("gderi_tip", "s1977_cocuk" if walkers[i][1].get("child", false) else ("s1977_kadin" if walkers[i][1].get("skirt", false) else "s1977_erkek"))      # G25b: kadro modeli tipi
		w.set_meta("gderi_model", ["s1977_teyze", "s1977_cocuk", "s1977_cocuk_b", "s1977_erkek_b", "s1977_genc"][i])
		w.position = walkers[i][0]
		w.set_meta("no_talk", true)
		add_child(w)
		if walkers[i][2] == "basket":
			w.carry("basket")
		if i in [1, 2]:
			w.face_toward(Vector3(0, 0, 4.5))
		elif i == 3:
			w.face_toward(walkers[4][0])
		elif i == 4:
			w.face_toward(walkers[3][0])
		else:
			w.face_toward(w.position + Vector3(1, 0, 0))


	# Simitçi, arabasının arkasında
	var sm := Person.new({"coat": Color("8a7a5a"), "pants": Color("4a4038"), "mustache": true, "hair": Color("c8c8c8")})
	sm.set_meta("gderi_tip", "s1977_erkek")
	sm.set_meta("gderi_model", "s1977_dayi")
	sm.position = Vector3(-5.55, 0, 3.95)
	sm.rotation.y = PI
	sm.set_meta("no_talk", true)
	add_child(sm)


## 2026'daki müdürün görünüşü (Monday._build_office): Ferit Bey aynı yüzle doğar (babası).
const MANAGER_LOOK := {"coat": Color("3a3a42"), "pants": Color("2a2a30"), "glasses": true, "hair": Color("6a6a6a"), "mustache": true, "skin": Color("e0b08a")}


## Kahvehanenin radyosu cızırdar (telsizden önce o çeker): ışığı titrer.
func radio_flicker(on: bool) -> void:
	if radio_light == null:
		return
	radio_light.light_energy = 0.0
	if on:
		var tw := radio_light.create_tween().set_loops(6)
		tw.tween_property(radio_light, "light_energy", 1.4, 0.08)
		tw.tween_property(radio_light, "light_energy", 0.2, 0.12)
