extends Node3D
## Bölüm 10L — Lağım (Tolga · 25 Nisan 1453, toprağın altında). EXPANSION §7.
##
## Tarihî zemin: Osmanlı ordusu kuşatmada Novo Brdo'lu madencilerle surların altına lağım kazdı;
## Bizans tarafı karşı lağımlarla (mühendis Johannes Grant) bunları buldu.
## 9.7'de Lağımcı Dragan'ın teklifi kabul edildi. Mum ışığında, toprağın altında:
##   Kazı yüzüne her gelişte: ⛏ Kaz (2 m ilerler) · 🪵 Destek koy · 👂 Dinle
##   Mum (hava) her işte azalır; biterse geri çekilinir. Üç kez desteksiz kazılırsa tavan çöker.
##   Altı ilerlemede tünel, Bizanslıların karşı lağımına açılır: iki taraf karanlıkta yüz yüze.
##   10L.1 Tünel Sulhu: poliçe ya da leblebi, karanlıkta ekmek bölüşülür (W13, Bölüm 12 atlanır)
##   10L.2 Geri çekil (sessizce) · 10L.3 Tavan çöktü: Nihat bir formla kazıp çıkarır
##   --autotest[=collapse|retreat|leb|next]   (varsayılan: 10L.1)

const Lagim := preload("res://scripts/level/lagim_model.gd")      # ASCI 44: kazılmış tünel, kuyu, karşı lağım odası
const SEG := 2.0
const GOAL := 6
const CANDLE := 14.0
const START := Vector3(0.0, 0.0, 0.0)
const DIG_TIME := 1.4        # Bölüm 21o'daki gibi: basılı tutarak kazılır
const Moloz := preload("res://scripts/level/moloz.gd")

var _pick: Node3D
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _progress := 0
var _unsupported := 0
var _candle := CANDLE
var _heard := false
var dragan: Person
var grant: Person
var _face: Node3D             # yalnız toprak yüz: kazma vurdukça geri çekilir
var _kutukler: Node3D         # destek kütükleri, küfe ve mum ayrı durur, oyuncu görmezken yeni yerine geçer
var _kufe: Node3D
var _yiginlar: Array[Node3D] = []      # kazılan toprak: duvar diplerinde birikir, Dragan küfeye atar
var _acilan := 0              # duvarları kurulmuş son bölüm
var _yakilacak: Array = []    # yeni bölümün kandili: Dragan gelince yanar
var _dragan_no := 0
var _dinle_ac := false        # Dragan "Şimdi sessiz ol" dedi: duvar dinlenebilir
var _acilis := false          # Dragan ilk talimatı verirken vuruşlar ağır
var _tunnel: Node3D
var _lamp: OmniLight3D
var _kazi := 0.0              # basılı tutulan kazının süresi
var _uyardi := false          # "Tavan!" azarı bir kez; sonrakileri hedef yazısı taşır
var _mum: Node3D              # kazı yüzünün yanında, hava bittikçe kısalan mum
var _mum_govde: Node3D
var _mum_alev: Node3D
var _sondu := false
var _kazmacilar: Array[Person] = []


func _ready() -> void:
	Audio.voice_space("room")      # dar tünel: önceki sahnenin açık hava yankısı kalıyordu
	GameState.snapshot(10)
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	player.outfit_enabled = false
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(maxi(0, GameState.telsiz_bag - 2))
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	_build()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[9] = "9.7"
	if not "chickpeas" in GameState.bag:
		GameState.bag.append("chickpeas")


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout      # duraklatmada beklemez


# ================================================================ sahne

func _build() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("0a0806")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("5a3a24")
	e.ambient_light_energy = 0.25
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("1a120c")
	e.fog_density = 0.05
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	_tunnel = Node3D.new()
	add_child(_tunnel)
	# Giriş: yukarıda gün ışığı sızan kuyu
	Props.solid(self, Vector3(3.0, 0.2, 4.0), Vector3(0, -0.1, 1.0), Color("4a3828"))
	Props.solid(self, Vector3(3.0, 3.0, 0.3), Vector3(0, 1.5, 3.0), Color("3a2a1e"))
	for sx: float in [-1.0, 1.0]:     # kuyunun yan duvarları: yana yürüyüp karanlığa düşülmesin
		Props.solid(self, Vector3(0.3, 3.0, 3.0), Vector3(sx * 1.35, 1.5, 1.5), Color("3a2a1e"))
	var sun := SpotLight3D.new()
	sun.position = Vector3(0, 6, 2.0)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	sun.spot_angle = 18.0
	sun.spot_range = 8.0
	sun.light_energy = 1.1      # akşamüstü: "İyi akşamlar", "O gece iki lağım birleşti" (kuyudan öğle güneşi iniyordu)
	sun.light_color = Color("ffc48c")
	add_child(sun)
	if Lagim.acik():
		_gizle(self)
		Lagim.kuyu(self)
		Lagim.gun_gucu(get_node("KuyuAgzi"), 0.34)
	else:
		Props.box(self, Vector3(1.2, 4.0, 1.2), Vector3(0, 4.5, 2.0), Color("ffe8b0"), Vector3.ZERO, 0.8)
	# İlk bölüm ve kazı yüzü
	_add_segment(0, true)
	_face = Node3D.new()
	add_child(_face)
	Props.set_pattern(Props.solid(_face, Vector3(2.4, 2.4, 0.4), Vector3(0, 1.2, 0), Color.WHITE), Color("5a4430"), "plaster")
	if Lagim.acik():
		_gizle(_face)
		var y := Node3D.new()
		Lagim.yuz(y)
		var toprak := y.get_child(0)      # yalnız toprak yüz (yığın, küfe, kürek yüzle birlikte raylı duvar gibi kayıyordu)
		y.remove_child(toprak)
		_face.add_child(toprak)
		y.free()
	# Kutu duvarın içinden başlar: yüze yarım metre sokulan oyuncu kutunun içinde kalıyor, istem hiç çıkmıyor, kazamıyordu
	Props.interactable(_face, "face", Vector3(2.0, 2.0, 0.8), Vector3(0, 1.1, -0.1))
	_face.position = Vector3(0, 0, _yuz_z(0))
	_yuz_esyasi()
	# Dragan: arkada, sepetle toprak taşıyor; yanında mum
	dragan = Person.new({"coat": Color("6a5a48"), "pants": Color("3a3028"), "hat": "none", "beard": true, "mustache": true,
		"hair": Color("4a3a2a"), "apron": Color("4a3a2a"), "skin": Color("c89070")})
	dragan.set_meta("spk", "SPK_MINER")
	dragan.position = Vector3(0.8, 0, 0.6)
	dragan.rotation.y = PI
	dragan.look_target = player
	add_child(dragan)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffb060")
	_lamp.light_energy = 1.6
	_lamp.omni_range = 7.0
	add_child(_lamp)
	# Karşı lağım (Bizans): kazı bitince açılan oda, mumlar, Grant ve iki kazmacı
	var ch := Vector3(0, 0, -SEG * GOAL - 3.6)
	var oda0 := get_child_count()
	Props.solid(self, Vector3(5.0, 0.2, 5.0), ch + Vector3(0, -0.1, 0), Color("4a3828"))
	Props.solid(self, Vector3(5.0, 3.0, 0.3), ch + Vector3(0, 1.5, -2.5), Color("3a2a1e"))
	for sx in [-2.5, 2.5]:
		Props.solid(self, Vector3(0.3, 3.0, 5.0), ch + Vector3(sx, 1.5, 0), Color("3a2a1e"))
	if Lagim.acik():
		for n in range(oda0, get_child_count()):
			_gizle(get_child(n), true)
		Lagim.oda(self, ch)
	else:
		Props.box(self, Vector3(5.0, 0.3, 5.0), ch + Vector3(0, 2.8, 0), Color("2a1e14"))
	grant = Person.new({"coat": Color("5a5a62"), "pants": Color("3a3a40"), "hat": "none", "beard": true, "hair": Color("8a5a2a"),
		"apron": Color("3a3028"), "skin": Color("e8b894")})
	grant.set_meta("spk", "SPK_GRANT")
	grant.position = ch + Vector3(0, 0, -1.2)
	add_child(grant)
	for sx in [-1.4, 1.4]:
		# İki kazmacı işçidir (miğferli, pelerinli muhafız gibi eli boş dikiliyorlardı): biri kazma vurur, öbürü kürekler
		var d := Person.new({"coat": Color("7a6a58") if sx < 0.0 else Color("6a6452"), "pants": Color("3a3028"), "hat": "none", "mustache": true, "beard": sx > 0.0, "skin": Color("d9a07a")})
		d.set_meta("gderi_tip", "biz_isci")
		d.position = ch + Vector3(sx * 0.72, 0, 0.55)
		d.rotation.y = 0.0      # gediğin iki yanında, bize doğru kazıyorlar
		add_child(d)
		d.give_tool("pickaxe" if sx < 0.0 else "shovel", {"activity": "chop" if sx < 0.0 else "dig"})
		_kazmacilar.append(d)
	var cl := OmniLight3D.new()
	cl.position = ch + Vector3(0, 2.4, 0.2)
	cl.light_color = Color("ffc070")
	cl.light_energy = 2.6
	cl.omni_range = 6.0
	if Lagim.acik():
		cl.queue_free()      # oda kendi fenerini yakar
	else:
		add_child(cl)
	grant.visible = false


## p kazı bitince toprak yüzün yeri; son kazıda yüz odanın gediğinde durur, orada yıkılır
func _yuz_z(p: int) -> float:
	return -(p + 1) * SEG - 0.2 if p < GOAL else -SEG * GOAL - 0.95


## Kazı yüzünün yanındakiler: solda duvara dayalı destek kütükleri (E: tavanı destekle), sağ duvarda dinleme yeri, yerde
## toprak küfesi ve hava bittikçe kısalan mum. Üç iş menüden değil, yerinden yapılır
func _yuz_esyasi() -> void:
	var k := Node3D.new()
	k.name = "Kutukler"
	k.position = Vector3(-0.98, 0.0, _face.position.z + 2.5)
	k.set_meta("ara", 2.5)
	add_child(k)
	_kutukler = k
	for i in 4:
		var z := -0.24 + i * 0.155
		Lagim.kutuk(k, Vector3(0.2 + 0.03 * (i % 2), 0.0, z), Vector3(-0.1, 1.98 - 0.06 * ((i * 3) % 4), z + 0.03), 0.07 + 0.006 * (i % 3), Color("7d5c3a").darkened(0.07 * (i % 3)))
	Props.interactable(k, "destek", Vector3(0.7, 2.0, 0.9), Vector3(0.0, 1.0, 0.0))
	Props.interactable(_face, "dinle", Vector3(0.4, 1.5, 1.0), Vector3(1.1, 1.1, 1.5))
	if not Lagim.acik():
		return
	_kufe = Node3D.new()
	_kufe.position = Vector3(0.88, 0.0, _face.position.z + 1.95)
	_kufe.set_meta("ara", 1.95)
	add_child(_kufe)
	Lagim.Mutfak.toprak_kufe(_kufe, Vector3.ZERO, Vector3(0.44, 0.40, 0.44), 0.4, Color("866545"), 5)
	_yigin_kur(_face.position.z + 0.75, 1.0)
	_mum = Node3D.new()
	_mum.position = Vector3(0.70, 0.02, _face.position.z + 1.35)
	_mum.set_meta("ara", 1.35)
	add_child(_mum)
	var tabak: RefCounted = Lagim.Ofis.new()
	tabak.torna(Transform3D(Basis(), Vector3.ZERO), [[0.0, 0.0], [0.055, 0.0], [0.058, 0.010], [0.018, 0.016], [0.0, 0.016]], Color("6a5a3a"), 16, "parlak")
	tabak.kur(_mum)
	_mum_govde = Node3D.new()
	_mum_govde.position.y = 0.012
	_mum.add_child(_mum_govde)
	var g: RefCounted = Lagim.Ofis.new()
	g.torna(Transform3D(Basis(), Vector3.ZERO), [[0.018, 0.0], [0.017, 0.2], [0.012, 0.206], [0.0, 0.2]], Color("efe4c4"), 12)
	g.kur(_mum_govde)
	_mum_alev = Node3D.new()
	_mum.add_child(_mum_alev)
	Lagim.alev(_mum_alev, Vector3.ZERO, 1.0, 1.1, 3.4)
	Lagim._kaydet(_mum)
	_mum_boyu()


func _mum_boyu() -> void:
	if _mum_govde == null:
		return
	var p := clampf(_candle / CANDLE, 0.06, 1.0)
	_mum_govde.scale.y = p
	_mum_alev.position.y = 0.02 + 0.206 * p
	_mum_alev.scale = Vector3.ONE * lerpf(0.62, 1.0, p)
	if _sondu:
		return
	# Hava azaldıkça mum ve kandiller kısılır, sararıp kızıllaşır (14'ten 5'e inerken tünel aynı aydınlıkta kalıyordu)
	for l in get_tree().get_nodes_in_group("lagim_kandil"):
		if _tunnel.is_ancestor_of(l) or _mum.is_ancestor_of(l):
			if not l.has_meta("guc0"):
				l.set_meta("guc0", l.get_meta("guc"))
			if not l.has_meta("yanmadi"):
				l.set_meta("guc", float(l.get_meta("guc0")) * _hava(0.26))
			l.light_color = Color("ff8a34").lerp(Color("ffa650"), _hava(0.0))
	if _lamp:
		_lamp.light_color = Color("ff9440").lerp(Color("ffb060"), _hava(0.0))


## Kalan havanın ışığa etkisi: dolu mumda 1, biterken en_az
func _hava(en_az: float) -> float:
	return lerpf(en_az, 1.0, smoothstep(0.0, 0.85, _candle / CANDLE))


## Duvar diplerinde iki toprak yığını; dolu: 0-1 ne kadar biriktiği
func _yigin_kur(z: float, dolu: float) -> Node3D:
	var y := Node3D.new()
	y.position = Vector3(0, 0, z)
	add_child(y)
	var s := _yiginlar.size()
	Moloz.dolgu(y, Vector3(-0.84, 0.0, 0.3), 0.36, 0.25, Color("866545"), 22, 4 + s).set_meta("yigin", true)
	Moloz.dolgu(y, Vector3(0.86, 0.0, -0.3), 0.30, 0.18, Color("866545"), 18, 8 + s).set_meta("yigin", true)
	var r := RandomNumberGenerator.new()
	r.seed = 99 + s
	var t: Array = []
	for k in 18:
		t.append([Vector3((-1.0 if r.randf() < 0.55 else 1.0) * r.randf_range(0.5, 1.08), 0.03, r.randf_range(-0.8, 0.8)), 0.03 + 0.10 * pow(r.randf(), 2.0), false])
	Moloz.serp(y, t, r, "YuzTas")
	_yiginlar.append(y)
	_yigin_boy(y, dolu)
	return y


func _yigin_boy(y: Node3D, dolu: float) -> void:
	y.set_meta("dolu", dolu)
	for c in y.get_children():
		if c.has_meta("yigin"):
			var h := Vector3(lerpf(0.55, 1.0, dolu), maxf(0.04, dolu), lerpf(0.55, 1.0, dolu))
			if Stage.fast():
				(c as Node3D).scale = h
			else:
				c.create_tween().tween_property(c, "scale", h, 0.35).set_trans(Tween.TRANS_SINE)
		else:
			(c as Node3D).visible = dolu > 0.3


## Kütükler, küfe ve mum: eski ve yeni yerleri oyuncunun görüşünde değilken Dragan'ın getirdiği yerde durur
func _esya_gelsin() -> void:
	if phase != "free" or player.camera == null:
		return
	for n: Node3D in [_kutukler, _kufe, _mum]:
		if n == null or not is_instance_valid(n):
			continue
		var z := _yuz_z(_progress) + float(n.get_meta("ara"))
		if absf(n.position.z - z) < 0.02:
			continue
		var gorunur := false
		for y: float in [0.05, 0.9, 1.9]:
			for zz: float in [n.position.z, z]:
				gorunur = gorunur or player.camera.is_position_in_frustum(Vector3(n.position.x, y, zz))
		if Stage.fast() or not gorunur:
			n.position.z = z
			if n == _kutukler:
				for c in n.get_children():
					if c is MeshInstance3D:
						(c as MeshInstance3D).visible = true      # Dragan yenilerini dayadı


## Hava bitti: mum, kandiller, Tolga'nın ışığı söner; yalnız kuyudan sızan gün ışığı kalır
func _sondur() -> void:
	_sondu = true
	Audio.sfx("cloth", -12.0, 1.6)
	if _mum_alev:
		_mum_alev.visible = false
	for m: MeshInstance3D in _tunnel.find_children("*", "MeshInstance3D", true, false):
		var mt := m.material_override as BaseMaterial3D
		if mt and mt.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			m.visible = false
	for l in get_tree().get_nodes_in_group("lagim_kandil"):
		if _tunnel.is_ancestor_of(l):
			var g: float = l.get_meta("guc", 1.0)
			create_tween().tween_method(func(v: float) -> void: if is_instance_valid(l): l.set_meta("guc", v), g, g * 0.06, _d(0.7))


## Bir tünel bölümü: zemin, duvarlar, tavan; destekli ise ahşap çerçeve.
func _add_segment(i: int, supported: bool) -> void:
	var z := -i * SEG - SEG * 0.5
	if Lagim.acik():
		var son := -SEG * GOAL - 1.10      # son bölüm odanın gediğinde biter
		var boy := SEG if i < GOAL else -i * SEG - son
		for b: Array in [[Vector3(2.4, 0.2, SEG), Vector3(0, -0.1, z)], [Vector3(0.3, 2.6, boy), Vector3(-1.3, 1.3, -i * SEG - boy * 0.5)], [Vector3(0.3, 2.6, boy), Vector3(1.3, 1.3, -i * SEG - boy * 0.5)]]:
			_gizle(Props.solid(_tunnel, b[0], b[1], Color.WHITE), true)
		Lagim.bolum(_tunnel, i, SEG, INF if i < GOAL else son)
		if supported:
			_add_support(i)
		return
	Props.solid(_tunnel, Vector3(2.4, 0.2, SEG), Vector3(0, -0.1, z), Color("4a3828"))
	for sx in [-1.3, 1.3]:
		Props.set_pattern(Props.solid(_tunnel, Vector3(0.3, 2.6, SEG), Vector3(sx, 1.3, z), Color.WHITE), Color("5a4430"), "plaster")
	Props.box(_tunnel, Vector3(2.8, 0.3, SEG), Vector3(0, 2.55, z), Color("3a2a1e"))
	if supported:
		_add_support(i)


## Katı kutunun görünen ağını gizler, çarpışması kalır (yeni model görünür)
func _gizle(n: Node, kendisi := false) -> void:
	for c in ([n] if kendisi else n.get_children()):
		if c is StaticBody3D:
			for m in c.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).visible = false


func _add_support(i: int) -> Node3D:
	var z := -i * SEG - SEG * 0.5
	var s := Node3D.new()
	_tunnel.add_child(s)
	if Lagim.acik():
		Lagim.destek(s, z, i)
		return s
	for sx in [-1.05, 1.05]:
		Props.cyl(s, 0.09, 2.3, Vector3(sx, 1.15, z), Color("7a5a38"), Vector3.ZERO, 6)
	Props.box(s, Vector3(2.3, 0.16, 0.2), Vector3(0, 2.35, z), Color("7a5a38"))
	return s


## "(Dikmeleri çakar)": yedekten iki kütük alınır; Tolga sol dikmeyi, Dragan sağ dikmeyi çakar. Desteksiz kalmış bütün
## bölümlere konur (yalnız sonuncusuna konuyor, önceki iki metre açık kalıyordu)
func _hammer_support(i: int, once := 0) -> void:
	var z := -i * SEG - SEG * 0.5
	var spot := _tunnel.global_transform * Vector3(0.52, 0.0, z + 0.2)
	if not Stage.fast():
		var dik := Vector3(-1.0, 1.35, z)
		player.frozen = true
		_kazma_dayar(Vector3(1.08, 0.42, z + 1.7))
		player.hand_gesture("reach")
		var al := 2
		for c in _kutukler.get_children():
			if al > 0 and c is MeshInstance3D and (c as MeshInstance3D).visible:
				(c as MeshInstance3D).visible = false
				al -= 1
		Audio.sfx("wood_creak", -10.0, 1.2)
		Stage.walk_player(player, Vector3(-0.22, 0, z + 0.85), 0.0, dik, 1.4)
	await Stage.approach(dragan, spot, 0.0, 1.9)
	Stage.face(dragan, _tunnel.global_transform * Vector3(1.05, 1.0, z))
	dragan.give_tool("mallet", {"activity": "hammer"})      # dikmeyi boş elle çakıyordu
	dragan.is_hedefi(_tunnel.global_transform * Vector3(0.99, 1.2, z))
	for b in once + 1:
		var s := _add_support(i - b)
		s.scale = Vector3(1, 0.05, 1)
		var tw := create_tween()
		tw.tween_property(s, "scale", Vector3.ONE, 0.05 if Stage.fast() else 0.55).set_trans(Tween.TRANS_BACK)
	if not Stage.fast():
		await Handover.wait(self, 0.5)
		player.face(Vector3(-1.0, 1.35, z))
		Stage.hammer_swings(player, 3)
	for k in 2:
		await Handover.wait(self, 0.45)
		Audio.sfx("kick_metal", -10.0, 0.7 + k * 0.1)
		Vfx.dust(self, _tunnel.global_transform * Vector3(0.0, 2.2, z), 0.2)
		await Handover.wait(self, 0.25)
	dragan.set_activity("")
	_kazma_al()


func _process(delta: float) -> void:
	_kaz_basili(delta)
	_pick_tut()
	_esya_gelsin()
	_tikirti(delta)
	if Lagim.acik():
		Lagim.titret(self)
	if _lamp and player:
		_lamp.global_position = player.global_position + Vector3(0.3, 1.5, -0.4)
		_lamp.light_energy = 0.06 if _sondu else 1.7 * _hava(0.28) + sin(Time.get_ticks_msec() * 0.02) * 0.08


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH10L_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH10L_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	# Dragan'ın iki adım gerisinden başla: yüzü kameranın dibinde durmasın
	# Kuyudan inen ışık hüzmesi ikisinin arasında kalmasın (Dragan hayalet gibi soluk görünüyordu): ikisi de tünelin ağzında
	dragan.position = Vector3(0.5, 0, -1.25)
	player.global_position = Vector3(-0.25, 0.1, 0.55)
	player.face(dragan.global_position + Vector3(0, 1.4, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	if not GameState.autotest:
		dragan.give_tool("pickaxe", {"activity": "carry"})
	await _dr("D10L_D_01")
	if GameState.autotest:
		await _t("D10L_T_02")
		await _dr("D10L_D_03")
		await _t("D10L_T_04")
		await _dr("D10L_D_05")
		phase = "free"
		player.frozen = false
	else:
		# Soru ile cevabı bitişik; Dragan "Demek ki yoksun" derken kazmayı uzatır, oyuncu alır, "(Kazmaya bakar)" elindeyken
		# söylenir. Kazı "Kazı yüzüne git" sözüyle açılır (ilk talimat sekiz metre kazıldıktan sonra geliyordu)
		phase = "ver"
		player.frozen = false
		var kn := [null]
		var talimat := func() -> void:
			while phase in ["ver", "kazma"]:      # kazma alınmadan yola çıkılmaz
				await get_tree().process_frame
			_acilis = true
			hud.soz_akisi([["SPK_MINER", "D10L_D_05", func():
				phase = "free"
				_update_objective()
				player.odak_yenile()
				_dragan_gelir(_face.position.z + 2.8)]], {"is": true})
			await hud.soz_bitsin()
			_acilis = false
		hud.soz_akisi([["SPK_TOLGA", "D10L_T_02"], ["SPK_MINER", "D10L_D_03", func():
				phase = "kazma"
				kn[0] = Props.interactable(dragan, "kazma", Vector3(1.0, 2.0, 1.0), Vector3(0, 1.0, 0))
				hud.set_objective(tr("UI_OBJ10L_KAZMA"), dragan, 1.2)
				player.odak_yenile()],
			["SPK_TOLGA", "D10L_T_04"]], {"is": true, "bekle": func() -> bool: return phase == "kazma"})
		while phase in ["ver", "kazma"]:
			await get_tree().process_frame
		(kn[0] as Node).queue_free()
		hud.set_objective("")
		hud.set_prompt("")
		player.hand_gesture("reach")
		dragan.set_activity("")
		_give_pick()          # Dragan'ın kazması Tolga'nın elinde (boş elle kazılıyordu)
		Audio.sfx("cloth", -14.0, 1.2)
		hud.chain_done.connect(func():      # söz bitince "dinle" istemi ve hedefi de açılır
			if phase == "free" and not _busy and _sus <= 0.0:
				_update_objective()
				_on_focus(player.focus_id))
		await hud.soz_bitsin()      # "(Kazmaya bakar)" sözü elindeki kazmaya bakarken
		talimat.call()
		while phase != "free":
			await get_tree().process_frame
	_update_objective()
	if GameState.autotest:
		await _auto()
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _end_chapter()


func _update_objective() -> void:
	var line := (tr("UI_OBJ10L") % [_progress * 2, GOAL * 2, int(ceil(_candle)), ""]).strip_edges()
	var kritik := _unsupported >= 2
	if kritik:
		line += "\n" + tr("UI_OBJ10L_TAVAN")
	var sec: Array = []
	if not kritik and _unsupported > 0:
		sec.append([_kutukler, tr("UI_CH10L_SUPPORT")])
	if _dinle_ac and not _heard and not hud.chain_busy():      # işe yaradığı yerde, istemi de açıkken görünür
		sec.append([_face.get_node("Interact_dinle"), tr("UI_CH10L_DINLE")])
	hud.set_objective(line, _kutukler if kritik else _face, 1.1, sec, tr("UI_CH10L_SUPPORT") if kritik else tr("UI_CH10L_DIG"))
	_mum_goster()
	_mum_boyu()


## Mum (hava) çubuğu: doluyken dolu, azaldıkça boşalır (ters doluyordu)
func _mum_goster() -> void:
	hud.set_chase(tr("UI_CH10L_CANDLE"), clampf(_candle / CANDLE, 0.0, 1.0), false)


func _dragan_gelir(z: float) -> void:
	# Dragan kazıyla birlikte ilerler, yüzün iki adım gerisinde durur (yürürken önüne bakar); duvara yapışmaz, konuşurken
	# yüzü görünür. Yeni bölümün kandilini yakar, sözü yoksa biriken toprağı küfeye atar
	_dragan_no += 1
	var no := _dragan_no
	dragan.look_target = null
	if Stage.fast():
		dragan.position = Vector3(0.8, 0, z)
	else:
		dragan.set_activity("")
		await Stage.approach(dragan, to_global(Vector3(0.47, 0, z)), 0.0, 1.5)
	if not is_instance_valid(dragan) or _outcome != "" or phase != "free" or no != _dragan_no:
		return
	dragan.look_target = player
	_kandil_yak()
	if Stage.fast():
		return
	await _wait(2.2)
	while _konusur or dragan.talking:
		await get_tree().process_frame
	for y in _yiginlar:
		if no != _dragan_no or phase != "free":
			return
		if float(y.get_meta("dolu")) < 0.9 or absf(y.position.z - dragan.position.z) > 2.4:
			continue
		dragan.look_target = null
		await Stage.approach(dragan, to_global(Vector3(0.1, 0, y.position.z + 0.75)), 0.0, 1.4)
		if no != _dragan_no or phase != "free":
			return
		Stage.face(dragan, y.global_position + Vector3(-0.84, 0, 0.3))
		dragan.give_tool("shovel", {"activity": "dig"})
		await _wait(3.6)
		if no != _dragan_no or phase != "free":
			return
		_yigin_boy(y, 0.4)
		dragan.set_activity("")
	await Stage.approach(dragan, to_global(Vector3(0.47, 0, z)), 0.0, 1.5)
	if no == _dragan_no and phase == "free":
		dragan.look_target = player


## Yeni kazılan bölümün duvar kandili: kap da alev de Dragan gelince konur (toprak açılırken yanar hâlde çıkıyordu)
func _kandil_yak() -> void:
	for n: Node3D in _yakilacak:
		if not is_instance_valid(n):
			continue
		n.visible = true
		if n is OmniLight3D:
			n.remove_meta("yanmadi")
			var g := float(n.get_meta("guc0")) * _hava(0.26)
			n.create_tween().tween_method(func(v: float) -> void: n.set_meta("guc", v), 0.0, g, 0.7)
			Audio.sfx("cloth", -16.0, 1.7)
	_yakilacak.clear()


## Toprağın ardındaki bölüm: duvarı, tavanı, zemini kazma ilk vurduğunda kurulur, yüz çekildikçe görünür
func _bolum_ac() -> void:
	if _acilan > _progress:
		return
	_acilan = _progress + 1
	var n0 := _tunnel.get_child_count()
	_add_segment(_acilan, false)
	if Stage.fast() or not Lagim.acik():
		return
	_yigin_kur(-_acilan * SEG - 0.95, 0.06)
	for j in range(n0, _tunnel.get_child_count()):
		var l := _tunnel.get_child(j)
		if not l is OmniLight3D:
			continue
		l.set_meta("guc0", l.get_meta("guc"))
		l.set_meta("guc", 0.0)
		l.set_meta("yanmadi", true)
		for q in range(j, n0, -1):      # ışık, hâle, alev ve kandilin kabı
			var m := _tunnel.get_child(q)
			if m is MeshInstance3D and (m as MeshInstance3D).get_aabb().size.length() > 0.9:
				break
			(m as Node3D).visible = false
			_yakilacak.append(m)


## Kopan toprak: yuvarlak, topraklı topaklar öne dökülür, yerde bir kez seker (hazır parçalar düz boyalı küptü)
func _kesek(p: Vector3, adet := 9) -> void:
	if Stage.fast():
		return
	if _kesek_mal.is_empty():
		for k in 3:
			_kesek_mal.append(Lagim.mat_topak(0.05 + 0.16 * k))
	var kap := Node3D.new()
	add_child(kap)
	for k in adet:
		var m := MeshInstance3D.new()
		m.mesh = Nature.rock(k % 5)
		m.material_override = _kesek_mal[k % 3]
		var b := randf_range(0.05, 0.15) * (1.0 if k % 3 else 0.6)
		m.basis = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3(b, b * 0.8, b * 0.9))
		m.position = p + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), 0.0)
		kap.add_child(m)
		var son := Vector3(p.x + randf_range(-0.7, 0.7), b * 0.3, p.z + randf_range(0.35, 1.3))
		var h0 := m.position
		var b0 := m.basis
		var tw := m.create_tween()
		tw.tween_interval(0.12 + randf() * 0.35)
		tw.tween_method(func(t: float) -> void:
			m.position = Vector3(lerpf(h0.x, son.x, t), maxf(lerpf(h0.y, son.y, t * t) + 0.12 * sin(PI * minf(t * 1.4, 1.0)), son.y), lerpf(h0.z, son.z, t))
			m.basis = Basis(Vector3(0.8, 0.3, 0.5).normalized(), 3.4 * (t - 0.3 * t * t)) * b0, 0.0, 1.0, randf_range(0.42, 0.62))
		tw.tween_method(func(t: float) -> void: m.position = son + Vector3(0.0, 0.06 * sin(PI * t), 0.05 * t), 0.0, 1.0, 0.18)
	get_tree().create_timer(9.0, false).timeout.connect(kap.queue_free)


var _kesek_mal: Array = []

## Kazmanın kaldırdığı toz, tünelin karanlığında toprağın renginde (mumun yanında parlak turuncu bulut oluyordu)
func _toz(p: Vector3, boy: float) -> void:
	var c := Color(0.36, 0.26, 0.17) * _hava(0.5)
	c.a = 0.5
	Vfx.dust_puff(self, p, boy, c)


## Basılı tutarak kazı: her vuruşta kazma iner, kesek kopar; süre dolunca iki metre açılır
func _kaz_basili(delta: float) -> void:
	if phase != "free" or GameState.autotest or hud == null:
		return
	if _sus > 0.0:
		_sus_bekle(delta)
		return
	if _progress >= 3 and _sus_no != _progress and _kazi > DIG_TIME * 0.5 and not _busy:
		_karsi_ses()
		return
	if not _busy and not player.frozen and player.focus_id == "face" and Input.is_action_pressed("interact"):
		var once := _sal
		_sal += delta
		_kazi += delta * (0.4 if _acilis else 1.0)      # ilk vuruşlar ağır: Dragan "kazı yüzüne git" derken dört metre açılmasın
		_bolum_ac()
		# Her vuruşta toprağın üçte biri kopar, yüz o kadar geri çekilir; Tolga da ardından yürür
		var adim := mini(3, int(_kazi / DIG_TIME * 3.0) + 1)
		_face.position.z = move_toward(_face.position.z, lerpf(_yuz_z(_progress), _yuz_z(_progress + 1), adim / 3.0), delta * 3.4)
		player.global_position.z = move_toward(player.global_position.z, minf(player.global_position.z, _face.position.z + 1.45), delta * 2.6)
		player.shake(0.05)
		if is_instance_valid(_pick):
			var v := absf(sin(_sal * PI / 0.47))
			_pick.rotation.x = 0.35 - 1.05 * v
			_pick.position = KAZMA_ELDE + Vector3(0, -0.04, -0.08) * v
		if once == 0.0 or fmod(_sal, 0.47) < fmod(once, 0.47):
			Audio.sfx("pick_tap", -6.0, randf_range(0.85, 1.05))
			_kesek(_face.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(1.0, 1.6), 0.15), 7)
			_toz(_face.global_position + Vector3(randf_range(-0.5, 0.5), randf_range(0.7, 1.5), 0.1), 2.0)
			if _yiginlar.size() > 1:
				_yigin_boy(_yiginlar.back(), adim / 3.0)
		hud.set_chase(tr("UI_CH21O_DIG"), _kazi / DIG_TIME, false, false)
		if _kazi >= DIG_TIME:
			_kazi = 0.0
			_sal = 0.0
			_pick_dur()
			_work(0)
	elif _sal > 0.0:      # kazma indi: kazılan toprak kazılmış kalır (duvar geri geliyordu)
		_sal = 0.0
		_pick_dur()
		if not _busy:
			_mum_goster()


## Surların altında (son üç kazı) karşı taraf da kazıyor: tıkırtı gelince kazma susmalı. Vurmayı sürdüren sarsıntıyla tavandan
## toprak döker, mum hava yitirir; her kazıda bekleyiş uzar
var _sal := 0.0
var _sus_tam := 0.0
var _sus_basi := 0.0
var _sus := 0.0
var _sus_no := -1
var _sus_vurus := 0.0
var _sus_tik := 0.0

func _karsi_ses() -> void:
	_sus_no = _progress
	_sus = [2.0, 2.6, 3.4][clampi(_progress - 3, 0, 2)]
	_sus_tam = _sus
	_sus_vurus = 0.0
	_sus_tik = 0.0
	_sal = 0.0
	_pick_dur()
	hud.set_objective(tr("UI_OBJ10L_SUS"))
	hud.set_prompt("")      # "bekle" derken ortada "[E basılı] Kaz" kalıyordu
	dragan.set_activity("")
	dragan.look_target = _face


func _sus_bekle(delta: float) -> void:
	# Vurmayı sürdüren duyulur: karşıdaki tıkırtı kesilir, bekleyiş baştan başlar
	var vuruyor := Input.is_action_pressed("interact") and player.focus_id == "face"
	_sus_basi = _sus_basi + delta if vuruyor else 0.0
	if _sus_basi > 0.4:
		_sus = _sus_tam
		_sus_tik = 0.9
	_sus -= delta
	_sus_tik -= delta
	if _sus_tik <= 0.0:
		_sus_tik = 0.42
		Audio.sfx_at("pick_tap", _face, -6.0, randf_range(0.6, 0.68))
	if vuruyor and _sus_vurus >= 0.0:
		_sus_vurus += delta
		if _sus_vurus > 0.7:
			_sus_vurus = -1.0      # bir kez
			_candle -= 0.5
			_mum_boyu()
			player.shake(0.3)
			Audio.sfx("cave_in", -12.0, 1.4)
			Vfx.dust(self, _face.global_position + Vector3(0, 2.0, 0.7), 0.35)
			if Lagim.acik():
				_kesek(_face.global_position + Vector3(0.2, 1.9, 0.6), 7)
	if _sus <= 0.0:
		_sus = 0.0
		dragan.look_target = player
		if _sus_vurus >= 0.0 and not _heard:      # kazmayı bırakıp bekledi: karşı lağımı duydu
			_duydu()
		_update_objective()
		player.odak_yenile()


## Tolga karşı lağımı duydu (susarak ya da kulağını dayayarak): buluşmada "Sizi duymuştuk" der, 21'de de bilinir
func _duydu() -> void:
	_heard = true
	GameState.flags["ch10l_heard"] = true
	hud.soz_akisi([["SPK_TOLGA", "D10L_T_HEARD"], ["SPK_MINER", "D10L_D_HEARD", func():
		Stage.face(dragan, player.global_position)]], {"is": true})


## Dinlemenin işe yaradığı yerde duvardan ara ara hafif kazma sesi gelir
var _tik := 0.0

func _tikirti(delta: float) -> void:
	if not _dinle_ac or _heard or phase != "free" or _busy or _sus > 0.0 or _sal > 0.0:
		return
	_tik -= delta
	if _tik <= 0.0:
		_tik = 0.45 if randf() < 0.6 else 2.6
		Audio.sfx_at("pick_tap", _face.get_node("Interact_dinle"), -16.0, randf_range(0.6, 0.68))


func _pick_dur() -> void:
	if is_instance_valid(_pick):
		var tw := _pick.create_tween().set_parallel()
		tw.tween_property(_pick, "rotation:x", 0.3, 0.2)
		tw.tween_property(_pick, "position", KAZMA_ELDE, 0.2)


## Kazı yüzünde bir iş: 0 kaz, 1 destek koy, 2 dinle. Oyuncu serbesttir, kısa sözler ayak üstü söylenir
func _work(is_no: int) -> void:
	if _busy or phase != "free":
		return
	_busy = true
	hud.set_prompt("")
	match is_no:
		1:
			if _unsupported == 0:
				await _kisa("D10L_D_SUPPORT_NO")
			else:
				var once := _unsupported - 1
				_unsupported = 0
				_candle -= 0.5
				_update_objective()
				_dragan_no += 1      # küreği bırakır
				await _hammer_support(_progress, once)
				player.frozen = false
				await _kisa("D10L_D_SUPPORT" if "tape" in GameState.bag else "D10L_D_SUPPORT_PLAIN")   # bant çantada yoksa bant şakası yok
				_dragan_gelir(_face.position.z + 2.8)
		2:
			player.frozen = true
			_candle -= 0.5
			player.face(_face.global_position + Vector3(1.25, 1.0, 1.5))
			_kazma_dayar(Vector3(1.02, 0.42, _face.global_position.z + 0.5))
			player.duck(0.8, 2.0)            # çömelir, kulağını toprağa dayar
			player.hand_gesture("ear")
			await _t("D10L_T_LISTEN")
			if _progress >= 3 and not GameState.autotest:
				for k in 3:
					Audio.sfx_at("pick_tap", _face.get_node("Interact_dinle"), -5.0, 0.62)
					await _wait(0.42)
				if not _heard:
					_duydu()      # sözün gerisi oyuncu serbestken
			elif _progress >= 3:
				_heard = true
				GameState.flags["ch10l_heard"] = true
				Audio.sfx("kick_metal", -20.0, 0.5)
				await _t("D10L_T_HEARD")
				await _dr("D10L_D_HEARD")
			else:
				await _dr("D10L_D_SILENT")
		_:
			await _dig()
	_kazma_al()
	if _outcome == "" and _candle <= 0.0:
		await _candle_out()
	if _outcome == "":
		_update_objective()
		player.frozen = false
	_busy = false
	if phase == "free" and not player.frozen:
		player.odak_yenile()      # açılan toprağı izleyen oyuncunun odağı hiç değişmiyordu: "Kaz" yazısı bir daha gelmiyordu


## Dragan'ın iş başı sözü: oyuncu beklemeden sürdürür (testte sırayla). Açılış konuşması bitmeden araya girmez; sırası
## gelince artık doğru olmayan söz (destek konmuşken "Tavan!") söylenmez, birikenlerden yalnız sonuncusu kalır
var _kisa_sira := ""
var _konusur := false

func _kisa(key: String) -> void:
	if GameState.autotest:
		await _dr(key)
		return
	_kisa_sira = key
	if not _konusur:
		_kisa_soyle()


func _kisa_soyle() -> void:
	_konusur = true
	while _kisa_sira != "":
		while hud.chain_busy() or hud.line_open or dragan.talking or _sus > 0.0:
			await get_tree().process_frame
		var key := _kisa_sira
		_kisa_sira = ""
		if _outcome != "" or phase != "free" or _progress >= GOAL:
			break
		if key == "D10L_D_WARN" and _unsupported < 2:
			continue
		if dragan.activity == "dig":
			dragan.set_activity("")
		dragan.look_target = player
		Stage.face(dragan, player.global_position)      # karttaki yüzü görünsün (duvara dönükken ensesi görünüyordu)
		hud.bark("SPK_MINER", key, 5.0, true)
		dragan.talking = true
		await _wait(3.0)
		if is_instance_valid(dragan):
			dragan.talking = false
	_konusur = false
	if _progress >= 3 and not _dinle_ac and phase == "free":
		_dinle_ac = true      # "Şimdi sessiz ol": duvar şimdi dinlenir
		if _sus <= 0.0 and not _busy:
			_update_objective()


func _dig() -> void:
	Audio.sfx("kick_metal", -8.0, 0.6)
	player.shake(0.25)
	Vfx.dust(self, _face.global_position + Vector3(0, 1.2, 0.2), 0.5)
	if Lagim.acik():
		_kesek(_face.global_position + Vector3(0, 1.3, 0.15))
	_bolum_ac()
	_progress += 1
	_unsupported += 1
	_candle -= 1.5
	var fz := _yuz_z(_progress)
	if Stage.fast():
		_face.position.z = fz
	else:
		if not _yiginlar.is_empty():
			_yigin_boy(_yiginlar.back(), 1.0)
		if absf(_face.position.z - fz) > 0.01:
			var ft := create_tween()
			ft.tween_property(_face, "position:z", fz, 0.18).set_trans(Tween.TRANS_SINE)
			await ft.finished
	if _unsupported >= 3:
		await _collapse()
		return
	if _progress < GOAL:
		_dragan_gelir(fz + 2.8)
		if _unsupported == 2 and not _uyardi:
			_uyardi = true
			await _kisa("D10L_D_WARN")
		else:
			await _kisa("D10L_D_DIG_%d" % mini(_progress, 5))
	if _progress >= GOAL:
		await _breakthrough()


## Tavan çöker: toz, karanlık, ve Nihat bir formla kazıp çıkarır.
func _collapse() -> void:
	player.shake(1.0)
	Audio.sfx("cave_in", -2.0)          # tavan çöker (top sesi çalıyordu)
	player.frozen = true
	if Stage.fast():      # bot kazı yüzüne yürümez: çöküş oyundaki yerinde denensin
		player.global_position = Vector3(0.0, player.global_position.y, _face.position.z + 1.95)
	else:      # sarsıntıyla yarım adım geriler
		create_tween().tween_property(player, "global_position", Vector3(0.0, player.global_position.y, _face.position.z + 1.95), 0.35).set_trans(Tween.TRANS_SINE)
		await _wait(0.36)
	Vfx.dust(self, player.global_position + Vector3(0, 2.0, -1.6), 0.6)     # kameranın dibinde kocaman toz topları olmasın
	player.face(player.global_position + Vector3(0, 1.4, 4.0))      # çöken yan: Dragan'ın ardında kapanan dönüş yolu
	await _gocuk()
	hud.set_objective("")       # çöküşten sonra "kaz" hedefi kalmıyordu
	_drop_pick()
	# "Toz. Karanlık. Sonra sadece kendi nefesi": mum ve kandiller söner, görüntü iyice koyulur
	_sondur()
	await hud.fade_to(0.72, 0.3)
	hud.set_chase("", 0.0)
	await _t("D10L_T_COLLAPSE")
	await _wait(0.8)
	var hole := Vector3(0.0, 0.0, player.global_position.z - 1.0)
	# Yukarıdan kazma sesi, tavandan toprak dökülür, sonra delik açılır: Nihat ağzında çömelmiş, elinde form
	for k in 3:
		Audio.sfx("pick_tap", -8.0, 0.9 + k * 0.08)
		Vfx.dust(self, hole + Vector3(0.0, 2.3, 0.0), 0.3)
		_kesek(hole + Vector3(0.0, 2.2, 0.0), 4)
		await Handover.wait(self, 0.4)
	var delik := _delik_ac(hole)
	var nihat_m := Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true})
	nihat_m.set_meta("spk", "SPK_NIHAT")
	nihat_m.set_meta("airborne", true)      # deliğin ağzındaki çıkıntıda: ayağı tünelin zeminini aramasın
	nihat_m.position = hole + Vector3(0.0, 2.62, -1.0)
	nihat_m.look_target = player
	add_child(nihat_m)
	nihat_m.set_activity("crouch")
	nihat_m.hold_item(Handover.form_model(), true, false)      # "Toprak altında kalma formu. Üç nüsha."
	Audio.sfx("cave_in", -12.0, 1.4)
	_kesek(hole + Vector3(0.0, 2.3, 0.0), 12)
	Vfx.dust(self, hole + Vector3(0.0, 1.6, 0.0), 0.5)
	hud.fade_to(0.0, 0.9)
	player.set_meta("bakis_tut", true)
	await Stage.oyuncu_don(player, hole + Vector3(0, 3.45, -0.8), 0.9)
	await _nihat_der(nihat_m, "D10L_N_DIG_1")
	await _t("D10L_T_COLLAPSE_2B")     # Nihat kendini tanıtmadı (adı Bölüm 11'de)
	_nihat_kazar(nihat_m, hole, delik)      # "(İç çeker, kazmaya devam eder)"
	await _nihat_der(nihat_m, "D10L_N_DIG_2")
	await _t("D10L_T_DECLARE")
	# "(Bileğinden tutup yukarı çeker) Çıktınız": kolunu uzatır, Tolga deliğe doğru yükselir; kararma bölüm sonunda
	if Stage.fast():
		await _nihat_der(nihat_m, "D10L_N_DECLARED")
	else:
		var bitti := [false]
		var soz := func() -> void:
			await _nihat_der(nihat_m, "D10L_N_DECLARED")
			bitti[0] = true
		soz.call()
		await _wait(1.3)
		nihat_m.drop_tools()
		Stage.reach(nihat_m, player.camera.global_position + Vector3(0.1, 0.55, -0.35), 2.6)
		player.hand_gesture("reach")
		await _wait(0.7)
		Audio.sfx("cloth", -8.0, 0.8)
		player.gravity_on = false
		var y0 := player.global_position.y
		var cek := create_tween()
		for h: Array in [[0.7, 0.35, 0.75], [1.3, 0.7, 0.7], [1.85, 0.95, 0.8]]:      # üç çekişte
			cek.tween_property(player, "global_position", Vector3(0.0, y0 + h[0], lerpf(hole.z + 1.0, hole.z + 0.12, h[1])), h[2]).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			cek.parallel().tween_callback(_kesek.bind(hole + Vector3(0, 2.3, 0), 5))
			cek.tween_interval(0.12)
		while cek.is_running() or not bitti[0]:
			player.face(nihat_m.global_position + Vector3(0, 0.95, 0.2))
			var el := player.camera.to_local(_avuc(nihat_m))      # Tolga da kolunu uzatır, bilek bileğe
			if el.z < -0.15 and cek.is_running():
				player.free_hold = (el - Vector3(0, 0.05, 0)).limit_length(0.6)
			elif not cek.is_running():
				player.free_hold = Vector3.INF
			await get_tree().process_frame
	GameState.paradox += 20
	GameState.flags["buried"] = true
	_outcome = "10L.3"


## Kişinin çizilen sağ avucu (dünya)
static func _avuc(kim: Person) -> Vector3:
	var gd := kim.get_node_or_null("GDeri")
	if gd != null and gd.has_method("avuc"):
		var av: Array = gd.avuc("r")
		if (av[1] as Vector3).is_finite():
			return av[1]
	return kim.rig.elbow_r.global_transform * (kim.rig.elbow_r.get_meta("hand", Vector3(0, -0.3, 0)) as Vector3)


func _nihat_der(kim: Person, key: String) -> void:
	kim.talking = true
	await hud.say("SPK_NIHAT", key)
	kim.talking = false


## Form koltuğunun altında, elinde kazma: deliğin kenarını genişletir, aşağı toprak dökülür
func _nihat_kazar(kim: Person, hole: Vector3, delik: ShaderMaterial) -> void:
	if Stage.fast():
		return
	kim.emote("sigh")
	await _wait(0.9)
	kim.release_item()
	kim.tuck(Handover.form_model())
	kim.give_tool("pickaxe", {"activity": "crouch"})
	for k in 5:
		if _outcome != "" or not is_instance_valid(kim):
			return
		var yer := hole + Vector3([0.35, -0.3, 0.2, -0.38, 0.05][k], 2.6, -0.5)
		Stage.reach(kim, yer, 0.12)
		await _wait(0.36)
		Audio.sfx("pick_tap", -6.0, 0.88 + 0.05 * (k % 3))
		_kesek(yer + Vector3(0, -0.25, 0.1), 5)
		Vfx.dust(self, yer + Vector3(0, -0.2, 0.1), 0.25)
		delik.set_shader_parameter("gedik", Vector4(hole.x, 2.4, hole.z, 0.56 + 0.03 * k))
		await _wait(0.75)


## Deliğin üçgenleri ağdan da çıkar (yukarıdaki fenerin ışığı ve bakış delikten geçsin); kenarı malzeme kodu yuvarlar
func _agdan_kes(g: MeshInstance3D, h: Vector3) -> void:
	if not g.mesh is ArrayMesh or g.mesh.get_surface_count() != 1:
		return
	var dz: Array = g.mesh.surface_get_arrays(0)
	var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
	var eski: PackedInt32Array = dz[Mesh.ARRAY_INDEX]
	var yeni := PackedInt32Array()
	for k in range(0, eski.size(), 3):
		var o: Vector3 = g.global_transform * ((ver[eski[k]] + ver[eski[k + 1]] + ver[eski[k + 2]]) / 3.0)
		if o.y < 1.8 or Vector2(o.x - h.x, o.z - h.z).length() > 0.52:
			yeni.append_array([eski[k], eski[k + 1], eski[k + 2]])
	if yeni.size() == eski.size():
		return
	dz[Mesh.ARRAY_INDEX] = yeni
	var ag := ArrayMesh.new()
	ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	g.mesh = ag
	g.set_meta("birlesik", true)      # kutusu deliği de kapsar: görüş denetimi üçgenlere bakar


## Tavanda, h'nin üstünde kazılmış delik: tavanın toprağı o yerde kesilir, üstünde akşam göğüne çıkan dar kuyu; arka yanında
## Nihat'ın çömeldiği çıkıntı. Döner: tavanın malzemesi (gedik.w: yarıçap)
func _delik_ac(h: Vector3) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if Lagim.acik():
		var ortak := Lagim.mat()
		var sh := Shader.new()
		var bas := Lagim.KOD.find("if (gedik.w > 0.5")
		var son := Lagim.KOD.find("discard;", bas)
		sh.code = Lagim.KOD.substr(0, bas) + "if (dp.y > 1.8 && length(dp.xz - gedik.xz) < gedik.w + (t.r - 0.5) * 0.30) " + Lagim.KOD.substr(son)
		m.shader = sh
		m.set_shader_parameter("doku", ortak.get_shader_parameter("doku"))
		m.set_shader_parameter("nrm", ortak.get_shader_parameter("nrm"))
		m.set_shader_parameter("gedik", Vector4(h.x, 2.4, h.z, 0.56))
		for g: MeshInstance3D in _tunnel.find_children("*", "MeshInstance3D", true, false):
			if g.material_override == ortak:
				g.material_override = m
				_agdan_kes(g, h)
		var yer := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := 0.66 + 0.75 * maxf(0.0, -sin(a)) * smoothstep(0.2, 0.36, v) * lerpf(1.0, 0.55, smoothstep(0.5, 1.0, v)) + 0.10 * smoothstep(0.3, 0.6, v)
			var y := 2.36 + (v / 0.2 * 0.24 if v < 0.2 else (0.24 + (v - 0.2) * 0.12 if v < 0.36 else 0.26 + (v - 0.36) * 4.0))
			var dudak := maxf(0.0, 1.0 - v / 0.07)      # ağzı tavanın üstünde dışa yayılır: genişleyen deliğin kenarında kara boşluk kalmasın
			var p := h + Vector3(cos(a) * (r + 0.5 * dudak), y + 0.2 * dudak, sin(a) * (r + 0.5 * dudak))
			return p + Vector3(cos(a), 0, sin(a)) * Lagim._g(p, 2.0) * 0.09
		var renk := func(_p: Vector3, _u: float, v: float) -> Color: return Color(lerpf(0.75, 1.0, v), 0.0, 0.35)
		Lagim._ag(self, 44, 30, yer, renk, "KurtarmaDeligi").material_override = Lagim._iki_yuz()
	var gok := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 3.4)
	gok.mesh = q
	gok.position = h + Vector3(0, 5.1, -0.2)
	gok.rotation.x = PI * 0.5
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(0.11, 0.14, 0.25)
	gm.disable_fog = true
	gok.material_override = gm
	add_child(gok)
	for y: Array in [[Vector3(0.35, 3.75, 0.25), 2.6, 4.2], [Vector3(-0.15, 1.95, 0.1), 0.9, 4.0]]:      # Nihat'ın yanındaki fener ve aşağı düşen payı
		var l := OmniLight3D.new()
		l.light_color = Color("ffd79a")
		l.light_energy = y[1]
		l.omni_range = y[2]
		l.position = h + (y[0] as Vector3)
		add_child(l)
	return m


## Tavan iner: Dragan kuyu tarafına kaçar, arkasından toprak ve kesek iki yana ve dönüş yoluna dolar (tünel sapasağlam
## duruyordu, Dragan da yanı başında dikiliyordu). Nihat'ın ineceği ön taraf boş kalır
func _gocuk() -> void:
	dragan.look_target = null
	dragan.set_activity("")
	var pz := player.global_position.z
	if Stage.fast():
		dragan.visible = false
		return
	Stage.approach(dragan, Vector3(0.5, 0, minf(pz + 7.0, 1.4)), 0.0, 3.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1012
	for k in 26:
		var x := rng.randf_range(-1.1, 1.1)
		var z := pz + (rng.randf_range(2.0, 3.6) if k < 19 else rng.randf_range(-0.2, 1.6))
		if k >= 19:
			x = signf(x) * rng.randf_range(0.85, 1.15)
		var c := Lagim.topak(self, Vector3(rng.randf_range(0.35, 0.8), rng.randf_range(0.3, 0.6), rng.randf_range(0.35, 0.8)), Vector3(x, 2.5, z), rng.randf_range(0.18, 0.42))
		var son := Vector3(x, rng.randf_range(0.1, 1.9) if k < 19 else 0.12, z)
		var ct := create_tween().set_parallel()
		ct.tween_property(c, "global_position", son, rng.randf_range(0.3, 0.75)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(rng.randf_range(0.0, 0.5))
		ct.tween_property(c, "rotation_degrees", Vector3(rng.randf_range(-50, 50), rng.randf_range(-90, 90), rng.randf_range(-50, 50)), 0.8)
	for k in 3:
		Vfx.dust(self, Vector3(rng.randf_range(-0.7, 0.7), 1.3, pz + 2.4 + k * 0.5), 1.0)
	await get_tree().create_timer(0.6, false).timeout
	var d := Moloz.dolgu(self, Vector3(0, 0, pz + 2.9), 1.5, 1.7, Color("866545"), 40, 12)
	(d.get_child(0) as MeshInstance3D).material_override = Lagim.mat_topak(0.22)      # tünelin toprağı (deri gibi parlak kızıl tepeydi)
	d.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(d, "scale", Vector3.ONE, 0.5)
	Audio.sfx("land_thud", -3.0, 0.6)
	player.shake(0.6)
	await get_tree().create_timer(1.1, false).timeout
	dragan.visible = false


func _candle_out() -> void:
	player.frozen = true
	_sondur()
	hud.set_objective("")
	hud.set_chase("", 0.0)
	await _t("D10L_T_CANDLE")
	await _dr("D10L_D_CANDLE")
	_outcome = "10L.2"


## Tünel, karşı lağıma açılır.
func _breakthrough() -> void:
	GameState.bump_stat("tunnel_met", 1, true)      # "Yeraltı Diplomasisi": karşı kazıcıyla gerçekten karşılaştı
	player.frozen = true
	player.shake(0.6)
	Audio.sfx("cave_in", -8.0, 1.3)
	if not Stage.fast():      # yıkılan duvarın topakları ayak dibine dökülür
		for k in 12:
			var c := Lagim.topak(self, Vector3(randf_range(0.2, 0.42), randf_range(0.15, 0.3), randf_range(0.2, 0.4)), _face.global_position + Vector3(randf_range(-0.9, 0.9), randf_range(0.4, 2.0), 0.1), randf() * 0.25)
			var ct := create_tween().set_parallel()
			ct.tween_property(c, "global_position", Vector3(signf(c.global_position.x) * randf_range(0.55, 1.1), 0.08, _face.global_position.z + randf_range(-0.3, 1.2)), randf_range(0.35, 0.6)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Vfx.dust(self, _face.global_position + Vector3(0, 1.2, -0.6), 0.5)      # toz duvarın ötesinde (kamerayı kapatıyordu)
	_drop_pick()
	_face.visible = false
	_face.position.y = -20.0
	grant.visible = true
	grant.look_target = player
	for d in _kazmacilar:      # iş üstünde yakalanırlar: kazma ve kürek durur, dönüp bakarlar
		d.set_activity("")
		d.give_tool("pickaxe" if d == _kazmacilar[0] else "shovel", {"activity": "carry"})
		d.look_target = player
		d.emote("surprise")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(0, 0.1, -SEG * GOAL - 0.6), _d(1.2))
	await tw.finished
	player.face(grant.global_position + Vector3(0, 1.5, 0))
	await _t("D10L_T_MEET_1")
	await _g("D10L_G_MEET_2")
	await _t("D10L_T_MEET_3" if _heard else "D10L_T_MEET_3B")
	await _g("D10L_G_MEET_4")
	var keys := ["UI_CH10L_POLICY", "UI_CH10L_RETREAT"]
	if "chickpeas" in GameState.bag:
		keys.insert(1, "UI_CH10L_LEBLEBI")
	else:
		await hud.say_gone("chickpeas")
	var pick := 0
	match GameState.autotest_variant:
		"retreat": pick = keys.size() - 1
		"leb": pick = 1
	var c := await hud.choose(keys, 10.0, pick)
	var chosen: String = keys[c] if c >= 0 else "UI_CH10L_RETREAT"
	match chosen:
		"UI_CH10L_POLICY":
			await _t("D10L_T_POLICY")
			await _g("D10L_G_POLICY")
			await _truce()
		"UI_CH10L_LEBLEBI":
			GameState.spend("chickpeas", "truce_10l")
			player.show_prop("chickpeas", 1.6)          # "(Cebinden bir avuç leblebi çıkarır)": elde, sonra Grant'in eline
			await _t("D10L_T_LEBLEBI")
			var bag := Handover.item_model("chickpeas")
			bag.scale = Vector3.ONE * 0.4                # küçük torba: Grant'in yüzünü kapatıyordu
			await Stage.approach(grant, player.global_position, 1.6, 1.4)      # elden ele (torba 3 m havada uçuyordu)
			await Handover.pass_to(self, player, grant, bag)
			await _g("D10L_G_LEBLEBI")
			GameState.flags["leblebi_given"] = true
			GameState.flags["tunnel_leblebi"] = true
			await _truce()
		_:
			# "(Geri geri yürür)": Tolga Grant'e bakarak geri çekilir; buluşma sayılmaz (Bölüm 21 onu tanımaz)
			var back := create_tween()
			back.tween_property(player, "global_position", player.global_position + Vector3(-0.35, 0, 1.2), _d(1.4))   # Dragan'ın içinden geçmez
			await _t("D10L_T_RETREAT")
			await _g("D10L_G_RETREAT")
			_outcome = "10L.2"


## Tünel Sulhu: iki taraf karanlıkta ekmek bölüşür, kimse kimseyi görmemiş sayılır.
func _truce() -> void:
	GameState.meet("grant")              # yüz yüze tanıştılar: kuşatmada (Bölüm 21) onu tanır (geri çekilmede değil)
	Handover.release(grant)
	# Sofra Tolga'nın önünde; Dragan ve Grant iki yanında, ikisi de kadrajda (ayak dibindeydi, Dragan arkada kalıyordu)
	# Dragan arkadan, Tolga'nın yanından dolaşarak sofraya gelir (tek karede öne sıçrıyordu)
	dragan.visible = true
	dragan.look_target = null
	_dragan_no += 1
	dragan.give_tool("pickaxe", {"activity": "carry"})
	# Dragan arkadan gelir, önce sözünü söyler; sofra ondan sonra, elle kurulur (ekmek, peynir, mum 0,6 saniyede kendi
	# kendine büyüyordu, üstelik "Ekmek mi var?" sorusundan önce ve gedikten dökülen taşların üstünde)
	var leb: bool = GameState.flags.get("tunnel_leblebi", false)
	await Stage.approach(dragan, to_global(Vector3(0.95, 0, SOFRA.z + 1.0)), 0.0, 1.7)
	dragan.look_target = grant
	grant.look_target = dragan
	for p in _kazmacilar:
		p.look_target = dragan
	if not Stage.fast():
		Stage.oyuncu_don(player, dragan.global_position.lerp(grant.global_position, 0.45) + Vector3(0, 1.4, 0), 0.7)
		_kazma_iner()
	await _dr("D10L_D_TRUCE_LEB" if leb else "D10L_D_TRUCE")      # ekmek sorusu yalnız poliçe yolunda
	# Herkes sofranın başına gelir
	for i in _kazmacilar.size():
		_kazmacilar[i].set_activity("")
		_yere_koy(["pickaxe", "shovel"][i % 2], _kazmacilar[i].global_position + Vector3([-0.4, 0.35][i % 2], 0, 0.1), [0.4, -0.5][i % 2])
		_kazmacilar[i].look_target = null
		Stage.approach(_kazmacilar[i], SOFRA + Vector3([-0.5, 0.55][i % 2], 0, -0.98), 0.0, 1.2)
	grant.look_target = null
	dragan.look_target = null
	dragan.set_activity("")
	Stage.approach(grant, SOFRA + Vector3(-0.98, 0, -0.12), 0.0, 1.3)
	player.frozen = GameState.autotest
	await Stage.approach(dragan, SOFRA + Vector3(0.98, 0, 0.0), 0.0, 1.5)
	await Stage.settle(grant)
	_spread(leb)
	await _g("D10L_G_TRUCE")
	while not _sofra_hazir:
		await get_tree().process_frame
	if not GameState.autotest:
		# Oyuncu da sofraya oturur: bir parça ekmek alır
		phase = "sofra"
		Props.interactable(self, "ekmek", Vector3(1.4, 0.8, 1.3), SOFRA + Vector3(0, 0.3, 0.1))
		hud.set_objective(tr("UI_OBJ10L_EKMEK"), SOFRA + Vector3(-0.25, 0.1, 0.1), 0.3)
		player.frozen = false
		while phase == "sofra":
			await get_tree().process_frame
		player.frozen = true
		hud.set_objective("")
		hud.set_prompt("")
		Stage.walk_player(player, SOFRA + Vector3(0, 0, 1.02), 0.0, SOFRA + Vector3(-0.2, 0.1, 0.1), 1.2)
		player.duck(0.75, 14.0)
		await _wait(0.5)
		player.hand_gesture("reach")
		await _wait(0.35)
		_yari_al()
		Stage.oyuncu_don(player, SOFRA + Vector3(0, 0.62, -0.7), 0.7)
		_yesinler()
	_top_gurler()
	await _t("D10L_T_TRUCE")
	if await _radio_ok():      # "Toprağın altındayım. Piknikteyim": sofrada otururken (kararmış ekranda söyleniyordu)
		await hud.say("SPK_HIKMET", "D10L_H_RADIO")
		await _t("D10L_T_RADIO")
	await hud.fade_to(1.0, 1.0)
	await hud.card([[tr("UI_CH10L_TRUCE"), 28, Color("f2e6c9")], [tr("UI_CH10L_TRUCE_SUB"), 18, Color(1, 1, 1, 0.8)]], 3.0)
	hud.clear_card()
	GameState.flags["world10"] = "W13"
	GameState.paradox += 15
	_outcome = "10L.1"


## Yukarıda toplar: boğuk gürleme, tavandan ince toprak
func _top_gurler() -> void:
	for k in 3:
		await _wait(0.6 if k == 0 else 1.7)
		Audio.sfx("cannon", -20.0, 0.42 + k * 0.03)
		player.shake(0.12)
		Vfx.dust(self, Vector3(-0.8 + k * 0.8, 2.3, SOFRA.z), 0.22)


## "(kazmasını indirir)": sözünün başında kazmayı omzundan indirip duvara dayar
func _kazma_iner() -> void:
	await _wait(1.4)
	if not is_instance_valid(dragan):
		return
	dragan.set_activity("")
	Audio.sfx("kick_metal", -16.0, 0.9)
	_yere_koy("pickaxe", dragan.global_position + Vector3(0.8, 0, 0.1), 0.3)


## Elden bırakılan kazma ya da kürek yerde, sahibinin yanında yatar (elden bir anda yok oluyordu)
func _yere_koy(tur: String, yer: Vector3, yaw: float) -> void:
	if Stage.fast() or not Lagim.acik():
		return
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(yer.x, 0.05, yer.z)
	n.rotation.y = yaw
	if tur == "shovel":
		preload("res://scripts/level/tahta_kurek.gd").kur(n, Vector3.ZERO, 0.0, Vector3(-88, 0, 0), 1.3)
	else:
		var k := _kazma_model()
		k.scale = Vector3.ONE * 1.5
		k.rotation.x = PI * 0.5
		n.add_child(k)


## Kazma: Dragan'ın verdiği, Tolga'nın sağ elinde; kazınca savrulur.
const KAZMA_ELDE := Vector3(0.2, -0.28, -0.56)

func _give_pick() -> void:
	if Handover.instant():
		return
	_pick = _kazma_model()
	_pick.set_meta("transient", true)
	player.camera.add_child(_pick)
	_pick.position = KAZMA_ELDE
	_pick.rotation = Vector3(0.3, 0, -0.35)
	_pick_tut()


## İki yumruk sapta: sağ el başa yakın, sol el aşağıda; kazma savruldukça sapla döner (tek yumruk sapın yanında duruyordu)
func _pick_tut() -> void:
	if not is_instance_valid(_pick) or _pick.get_parent() != player.camera:
		return
	var y := _pick.basis.y.normalized()
	player.iki_tut(_pick.position - y * 0.15, y, _pick.position + y * 0.06, y)


## Eller başka işe gerekince (tokmak, duvarı dinlemek) kazma duvara dayanır, iş bitince yine ele alınır
func _kazma_dayar(yer: Vector3) -> void:
	if not is_instance_valid(_pick) or _pick.get_parent() != player.camera:
		return
	player.stow_hands(true)
	player.release_both()
	var g := _pick.global_transform
	player.camera.remove_child(_pick)
	add_child(_pick)
	_pick.global_transform = g
	var son := Basis(Vector3.BACK, -0.28 * signf(yer.x)) * Basis(Vector3.UP, 1.2)
	var tw := _pick.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pick, "global_transform", Transform3D(son.scaled(Vector3.ONE * 1.4), yer), 0.4)


func _kazma_al() -> void:
	if not is_instance_valid(_pick) or _pick.get_parent() == player.camera:
		return
	var g := _pick.global_transform
	remove_child(_pick)
	player.camera.add_child(_pick)
	_pick.global_transform = g
	var tw := _pick.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pick, "position", KAZMA_ELDE, 0.35)
	tw.tween_property(_pick, "rotation", Vector3(0.3, 0, -0.35), 0.35)
	tw.tween_property(_pick, "scale", Vector3.ONE, 0.35)
	player.stow_hands(false)
	Audio.sfx("cloth", -16.0, 1.2)


static func _kazma_model() -> Node3D:
	var k := Node3D.new()
	Props.cyl(k, 0.018, 0.55, Vector3(0, 0.0, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	Props.box(k, Vector3(0.32, 0.04, 0.05), Vector3(0, 0.27, 0), Color("5a5a60"), Vector3(0, 0, 8))
	EsyaModel.k38(k, "esya_kazma", {"ana": "y", "k": Vector3(0, 1, 0), "y": "merkez"})
	Props.strip_outlines(k)
	return k


func _drop_pick() -> void:
	if is_instance_valid(_pick):
		if _pick.get_parent() == player.camera:
			player.release_both()
		_pick.queue_free()


## Tünel Sulhu sofrası: yere serilmiş bez, ekmek, peynir, zeytin, ortada mum (replik ve kart bunları anıyor). Odanın içinde,
## taşsız yerde; her şeyi biri eliyle koyar: bezi, zeytini, testiyi ve mumu Grant, peyniri Dragan, ekmeği Tolga (leblebi
## yolunda ekmek de Dragan'dan)
const SOFRA := Vector3(0.0, 0.0, -SEG * GOAL - 3.05)
var _sofra_hazir := false
var _somun: Node3D            # ikiye bölünmüş somunun oyuncuya yakın yarısı

func _spread(leb := false) -> void:
	var at := SOFRA + Vector3(0, 0.02, 0)
	if Lagim.acik():
		var bez := Node3D.new()
		var yer := func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 1.15
			var z := (v - 0.5) * 0.85
			return Vector3(x, 0.016 + 0.036 * absf(Lagim._g(Vector3(x, 2, z), 7.0)), z)
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color("8f7f60")
		bm.roughness = 1.0
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		Lagim._ag(bez, 30, 22, yer, func(_p: Vector3, _u: float, _v: float) -> Color: return Color.WHITE, "SofraBezi").material_override = bm
		for k in [grant, dragan]:
			(k as Person).set_activity("crouch")
			Stage.face(k, SOFRA)
		if Stage.fast():
			add_child(bez)
			bez.global_position = at
		else:
			await _wait(0.75)      # ikisi de çöksün: eşya tutan kişinin duruşu kilitlenir, Grant ayakta kalıyordu
			bez.scale = Vector3(0.24, 1.0, 0.2)      # dürülü bez
			await _koy(grant, bez, at + Vector3(-0.42, 0, 0))
			Audio.sfx("cloth", -8.0, 0.8)
			var tw := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(bez, "scale", Vector3.ONE, 0.7)
			tw.tween_property(bez, "global_position", at, 0.7)
			await tw.finished
		var y := at + Vector3(0, 0.03, 0)
		_koy(dragan, _parca("peynir"), y + Vector3(0.30, 0, 0.12))
		await _koy(grant, _parca("zeytin"), y + Vector3(0.10, 0, -0.18))
		var mum := _parca("mum")
		await _koy(grant, mum, y + Vector3(0, 0, -0.02))
		Lagim.alev(mum, Vector3(0, 0.128, 0), 1.0, 0.85, 3.2)
		Lagim._kaydet(mum)
		_koy(grant, _parca("testi"), y + Vector3(-0.42, 0, -0.22))
		_somun = _parca("yarim")
		var oteki := _parca("yarim")
		if leb or Stage.fast():
			await _koy(dragan, oteki, y + Vector3(-0.19, 0, 0.10))
			await _koy(dragan, _somun, y + Vector3(-0.36, 0, 0.12))
		else:      # "Prim: bir somun ekmek"
			var ek := Node3D.new()
			ek.add_child(oteki)
			ek.add_child(_somun)
			oteki.position.x = 0.085
			_somun.position.x = -0.085
			player.hold_model(ek)
			ek.position = Vector3(0.02, -0.26, -0.5)
			await _wait(0.9)
			player.hand_gesture("reach")
			for p: Array in [[oteki, Vector3(-0.19, 0, 0.10)], [_somun, Vector3(-0.36, 0, 0.12)]]:
				var n: Node3D = p[0]
				var g := n.global_transform
				ek.remove_child(n)
				add_child(n)
				n.global_transform = g
				var tw := create_tween().set_trans(Tween.TRANS_SINE)
				tw.tween_property(n, "global_transform", Transform3D(Basis(Vector3.UP, 0.4), y + (p[1] as Vector3)), 0.55)
			ek.queue_free()
			await _wait(0.6)
			Audio.sfx("cloth", -14.0, 1.3)
		for k: Person in [grant, dragan] + _kazmacilar:
			k.set_activity("sit_ground")
			Stage.face(k, SOFRA)
		_sofra_hazir = true
		return
	_sofra_hazir = true
	Props.box(self, Vector3(1.1, 0.01, 0.8), at, Color("c8b48a"))
	Props.cyl(self, 0.12, 0.08, at + Vector3(-0.3, 0.05, 0.1), Color("c89048"), Vector3(0, 0, 90), 10)
	Props.box(self, Vector3(0.16, 0.08, 0.12), at + Vector3(0.25, 0.04, 0.15), Color("efe6c0"))
	for k in 6:
		Props.ball(self, 0.025, at + Vector3(0.1 + (k % 3) * 0.06, 0.025, -0.2 + (k / 3) * 0.06), Color("3a3a24"), Vector3(1.0, 0.8, 1.0), 5)
	Props.cyl(self, 0.025, 0.14, at + Vector3(0, 0.07, -0.05), Color("f2ead8"), Vector3.ZERO, 8)
	var flame := OmniLight3D.new()
	flame.light_color = Color("ffb45a")
	flame.light_energy = 1.2
	flame.omni_range = 3.0
	flame.position = at + Vector3(0, 0.22, -0.05)
	add_child(flame)
	Props.ball(self, 0.015, at + Vector3(0, 0.17, -0.05), Color("ffd27a"), Vector3(1, 1.6, 1), 6, 3.0)


## Kişi parçayı elinde getirir, eğilip yerine bırakır
func _koy(kisi: Person, parca: Node3D, yer: Vector3) -> void:
	if Stage.fast():
		add_child(parca)
		parca.global_position = yer
		return
	var olcek := parca.scale
	kisi.hold_item(parca, false, false)
	await _wait(0.45)
	Stage.reach(kisi, yer + Vector3(0, 0.1, 0), 0.4)
	await _wait(0.42)
	if not is_instance_valid(parca) or not parca.is_inside_tree():
		return
	var g := parca.global_transform
	parca.get_parent().remove_child(parca)
	kisi.release_item()
	add_child(parca)
	parca.global_transform = g
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(parca, "global_transform", Transform3D(Basis(Vector3.UP, 0.4).scaled(olcek), yer), 0.24)
	await tw.finished
	await _wait(0.25)


## Sofranın parçaları (Lagim.sofra'nın ölçüleriyle), her biri ayrı elde taşınır
static func _parca(ad: String) -> Node3D:
	var n := Node3D.new()
	var o: RefCounted = Lagim.Ofis.new()
	var d := Transform3D.IDENTITY
	match ad:
		"yarim":
			o.torna(d, [[0.0, 0.0], [0.085, 0.004], [0.105, 0.030], [0.085, 0.062], [0.040, 0.078], [0.0, 0.080]], Color("b87a38"), 18)
		"lokma":
			o.torna(d, [[0.0, 0.0], [0.030, 0.002], [0.040, 0.016], [0.030, 0.034], [0.012, 0.040], [0.0, 0.040]], Color("c89048"), 12)
		"peynir":
			o.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 0.030, 0)), Vector3(0.15, 0.065, 0.11), 0.014, Color("efe6c8"))
			o.kutu(Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.12, 0.014, -0.08)), Vector3(0.09, 0.028, 0.07), 0.010, Color("efe6c8"))
		"zeytin":
			o.torna(d, [[0.0, 0.0], [0.040, 0.0], [0.075, 0.030], [0.080, 0.034], [0.070, 0.030], [0.0, 0.012]], Color("8a4e2e"), 18)
			for k in 11:
				var a := k * 2.4
				o.torna(Transform3D(Basis(), Vector3(cos(a) * 0.0156 * sqrt(k), 0.016 + 0.008 * (k % 3), sin(a) * 0.0156 * sqrt(k))), [[0.0, 0.0], [0.010, 0.005], [0.010, 0.012], [0.0, 0.018]],
					Color("2e2a1c") if k % 3 else Color("5a5a2a"), 8, "parlak")
		"testi":
			o.torna(d, [[0.0, 0.0], [0.060, 0.0], [0.092, 0.07], [0.088, 0.13], [0.040, 0.18], [0.032, 0.23], [0.044, 0.25], [0.036, 0.25], [0.0, 0.20]], Color("9a5a36"), 20)
		"mum":
			o.torna(d, [[0.0, 0.0], [0.055, 0.0], [0.058, 0.010], [0.018, 0.016], [0.0, 0.016]], Color("6a5a3a"), 16, "parlak")
			o.torna(Transform3D(Basis(), Vector3(0, 0.012, 0)), [[0.016, 0.0], [0.015, 0.105], [0.010, 0.110], [0.0, 0.106]], Color("efe4c4"), 12)
	o.kur(n)
	return n


## Oyuncunun kopardığı parça: yakın yarı küçülür, lokma elinde; toplar gürlerken ağzına götürür
func _yari_al() -> void:
	if is_instance_valid(_somun):
		_somun.create_tween().tween_property(_somun, "scale", Vector3(0.68, 0.9, 0.74), 0.15)
	Audio.sfx("paper_tear", -16.0, 0.7)
	var l := _parca("lokma")
	player.hold_model(l)
	l.scale = Vector3.ONE * 1.25
	l.position = Vector3(0.13, -0.1, -0.44)      # konuşma kutusunun üstünde, görünür yerde
	l.rotation = Vector3(0.3, 0.4, 0.2)
	await _wait(2.6)
	if not is_instance_valid(l):
		return
	var tw := l.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "position", Vector3(0.03, -0.13, -0.22), 0.45)
	tw.parallel().tween_property(l, "scale", Vector3.ONE * 0.5, 0.45)
	tw.tween_callback(l.queue_free)


## Oturanlar sırayla yer
func _yesinler() -> void:
	for t in 3:
		for k: Person in [_kazmacilar[0], dragan, _kazmacilar[1], grant]:
			if phase == "done" or not is_instance_valid(k):
				return
			k.look_target = null
			_lokma_ye(k)
			await _wait(0.9)


## Lokmayı ağzına götürür: çizilen avuç ağzın önüne gelene dek kol düzeltilir (hazır tepkide Dragan'ın eli alnını kapatıyordu)
func _lokma_ye(k: Person) -> void:
	var rg: Rig = k.rig
	if rg == null or rg.arm_r == null or rg.elbow_r == null or k.has_meta("yiyor"):
		return
	k.set_meta("yiyor", true)
	var l := _parca("lokma")
	l.scale = Vector3.ONE * 0.75
	k.hold_item(l, false, false)
	await _wait(0.45)
	if not is_instance_valid(k):
		return
	var bas := k.to_local(rg._em_bebek_el(rg.elbow_r))
	rg.arm_r.set_meta("uzan_kay", Vector3.ZERO)
	var t := 0.0
	while t < 2.0 and is_instance_valid(k) and k.is_inside_tree():
		await get_tree().process_frame      # önceki karenin çizilmiş ağzı ve avucu okunur
		t += get_process_delta_time()
		var w := smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(1.45, 2.0, t))
		var ag := rg._agiz_yeri()
		var yer: Vector3 = (ag[0] as Vector3) + (ag[1] as Vector3) * 0.07 - Vector3(0, 0.05, 0)
		rg._el_uzan(rg.arm_r, rg.elbow_r, bas.lerp(k.to_local(yer), w), 1.0, 0.12 * w)
		if t > 1.2 and is_instance_valid(l):
			l.visible = false
	if not is_instance_valid(k):
		return
	rg.arm_r.set_meta("uzan_kay", Vector3.ZERO)
	k.release_item()
	k.remove_meta("yiyor")


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	hud.set_chase("", 0.0)
	GameState.set_outcome(10, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=10l -> 11 outcome=%s" % _outcome)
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
	c.title_text = tr("UI_FLOW10L_TITLE")
	c.nodes = [
		{"id": "dig", "key": "FLOW10L_DIG", "pos": Vector2(0.2, 0.16)},
		{"id": "listen", "key": "FLOW10L_LISTEN", "pos": Vector2(0.5, 0.16)},
		{"id": "meet", "key": "FLOW10L_MEET", "pos": Vector2(0.8, 0.16)},
		{"id": "10L.1", "key": "FLOW_10L_1", "pos": Vector2(0.8, 0.48), "outcome": true},
		{"id": "10L.2", "key": "FLOW_10L_2", "pos": Vector2(0.5, 0.48), "outcome": true},
		{"id": "10L.3", "key": "FLOW_10L_3", "pos": Vector2(0.2, 0.48), "outcome": true},
	]
	c.edges = [["dig", "listen"], ["listen", "meet"], ["meet", "10L.1"], ["meet", "10L.2"], ["dig", "10L.3"], ["dig", "10L.2"]]
	c.taken["dig"] = true
	if _heard:
		c.taken["listen"] = true
	if _progress >= GOAL:
		c.taken["meet"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH10L_STATS") % [_progress * 2, int(ceil(maxf(_candle, 0.0))), GameState.paradox],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW10L_NEXT_1") if _outcome == "10L.1" else tr("UI_FLOW10L_NEXT_2"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	match phase:
		"kazma":
			if id == "kazma":
				p = tr("UI_PROMPT10L_KAZMA")
		"sofra":
			if id == "ekmek":
				p = tr("UI_PROMPT10L_EKMEK")
		"free":
			if not _busy:
				match id:
					"face": p = tr("UI_PROMPT21O_DIG") if _sus <= 0.0 else ""
					"destek": p = "[E] " + tr("UI_CH10L_SUPPORT").trim_prefix("🪵 ")
					"dinle": p = "" if hud.chain_busy() or _heard else "[E] " + tr("UI_CH10L_LISTEN").trim_prefix("👂 ")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase in ["kazma", "sofra"]:
		if id in ["kazma", "ekmek"]:
			phase = "al"
		return
	if phase == "free" and not _busy and (id == "destek" or (id == "dinle" and not _heard and _sus <= 0.0 and not hud.chain_busy())):      # tavan söz beklemez
		await _work(1 if id == "destek" else 2)
		_on_focus(player.focus_id)


func _auto() -> void:
	var plan: Array
	match GameState.autotest_variant:
		"collapse":
			plan = [0, 0, 0]
		_:
			plan = [0, 0, 1, 0, 2, 0, 1, 0, 0, 1, 0]
	for a in plan:
		if _outcome != "":
			break
		await _work(a)


# ================================================================ yardımcılar

func _dr(key: String) -> void:
	dragan.talking = true
	await hud.say("SPK_MINER", key)
	dragan.talking = false


func _g(key: String) -> void:
	grant.talking = true
	await hud.say("SPK_GRANT", key)
	grant.talking = false


## Hikmet telsizi: 8.4'te Hikmet zaten 1453'te Tolga'yla (telsizden konuşmaz). Bağ sıfırsa yalnız "telsiz sessiz".
func _radio_ok() -> bool:
	# 8.4'te Hikmet 1453'te, Urban'ın atölyesinde: telsizden konuşur (_H1453 replikleri; Bölüm 9 "çok yakından")
	if GameState.telsiz_bag <= 0:
		if str(GameState.chapter_outcomes.get(8, "")) == "8.4":
			return false        # Hikmet ordugâhta, Tolga'nın yanında: "ses yok" denmez, telsiz sahnesi atlanır
		await _t("D9_T_RADIO_DEAD")
		return false
	return true


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "10L.1", "collapse": "10L.3", "retreat": "10L.2", "leb": "10L.1", "next": "10L.1"}[v]
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(10, "") == _outcome
	if v == "":
		ok = ok and _heard
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=10l variant=%s outcome=%s progress=%d candle=%.1f heard=%s" % ["PASS" if ok else "FAIL", v, _outcome,
		_progress, _candle, str(_heard)])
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
	for i in 4:
		_add_segment(i + 1, i != 2)
	_progress = 4
	_acilan = 4
	_face.position.z = _yuz_z(_progress)
	player.global_position = Vector3(0, 0.1, -_progress * SEG + 1.2)
	player.face(_face.global_position + Vector3(0, 1.2, 0))
	dragan.position = Vector3(0.7, 0, -_progress * SEG + 2.6)
	_candle = 7.0
	_update_objective()
	await get_tree().create_timer(0.8, false).timeout
	hud.bark("SPK_MINER", "D10L_D_HEARD", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10l_01_lagim.png")
	hud.set_objective("")
	hud.set_chase("", 0.0)
	_face.visible = false
	for i in [5, 6]:
		_add_segment(i, true)
	grant.visible = true
	player.global_position = Vector3(0, 0.1, -SEG * GOAL - 0.6)
	player.face(grant.global_position + Vector3(0, 1.5, 0))
	grant.look_target = player
	hud.bark("SPK_GRANT", "D10L_G_MEET_2", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10l_02_karsi_lagim.png")
	get_tree().quit()
