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
const DIG_TIME := 1.4        # bir kazının (2 m) tamı; vuruşlar bunu paylaşır (PAY)
const Moloz := preload("res://scripts/level/moloz.gd")
const DarGecit := preload("res://scripts/npc/dar_gecit.gd")
const ToprakDok := preload("res://scripts/level/toprak_dok.gd")
const Ekmek := preload("res://scripts/level/ekmek.gd")
const TepsiTasi := preload("res://scripts/player/tepsi_tasi.gd")
const Yonerge := preload("res://scripts/ui/yonerge.gd")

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
var _ritim: RowMeter          # kazma ve tokmak ritmi: ibre yeşildeyken vurulur
## Her yüzün yuttuğu tam vuruş: taş damarı ile sur temeli daha inatçı
const PAY := [3, 3, 4, 4, 3, 3]


func _ready() -> void:
	Audio.voice_space("room")      # dar tünel: önceki sahnenin açık hava yankısı kalıyordu
	GameState.snapshot(10)
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	hud.street_eye.set("enabled", false)      # yerin altında Dragan'la baş başa: "Herkes bakıyor" diyordu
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
	_ritim = RowMeter.new()
	_ritim.sound = ""
	_ritim.show_noise = false
	hud.add_child(_ritim)
	_ritim.stroke.connect(_vurus)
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
		Lagim.kuyu(self, 3.0, false)
		_halat_kur()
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
		_yuz_aglari()
		_manzara_goster(0)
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
	_kufe_toprak = _kufe_model(_kufe, 0.25)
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
	for n: Variant in [_kutukler, _kufe, _mum]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
		if n == null or not is_instance_valid(n) or (n == _kufe and _kufe_is > 0):
			continue
		var z := _yuz_z(_progress) + float(n.get_meta("ara"))
		if absf(n.position.z - z) < 0.02 and n.visible:
			continue
		var gorunur := false
		for y: float in [0.05, 0.9, 1.9]:
			for zz: float in [n.position.z, z]:
				gorunur = gorunur or player.camera.is_position_in_frustum(Vector3(n.position.x, y, zz))
		if Stage.fast() or not gorunur:
			n.position.z = z
			n.visible = true
			if n == _kutukler:
				for c in n.get_children():
					if c is MeshInstance3D:
						(c as MeshInstance3D).visible = true      # Dragan yenilerini dayadı


## Hava bitti: mum, kandiller, Tolga'nın ışığı söner; yalnız kuyudan sızan gün ışığı kalır
func _sondur() -> void:
	_sondu = true
	Audio.sfx("nefes_ver", -6.0, 1.21)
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
	var elde: Node3D = null
	if not Stage.fast():
		var dik := Vector3(-1.0, 1.35, z)
		player.frozen = true
		_kazma_dayar(Vector3(1.08, 0.42, z + 1.7))
		var al := 2
		for c in _kutukler.get_children():
			if al > 0 and c is MeshInstance3D and (c as MeshInstance3D).visible:
				(c as MeshInstance3D).visible = false
				al -= 1
				if elde == null:
					elde = _dikme_kucakla((c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb().get_center())
		Audio.sfx("wood_creak", -10.0, 1.2)
		Stage.walk_player(player, Vector3(-0.22, 0, z + 0.85), 0.0, dik, 1.4)
	await _dragan_yuru(to_local(spot), 1.9, _dragan_no)
	Stage.face(dragan, _tunnel.global_transform * Vector3(1.05, 1.0, z))
	dragan.give_tool("mallet", {"activity": "hammer"})      # dikmeyi boş elle çakıyordu
	dragan.is_hedefi(_tunnel.global_transform * Vector3(0.99, 1.2, z))
	if is_instance_valid(elde):      # sol dikmeyi yerine diker, çerçevenin gerisi onun üstüne kalkar
		player.release_both()
		var g := elde.global_transform
		player.camera.remove_child(elde)
		add_child(elde)
		elde.global_transform = g
		var tk := create_tween().set_trans(Tween.TRANS_SINE)
		tk.tween_property(elde, "global_transform", _tunnel.global_transform * Transform3D(Basis.IDENTITY, Vector3(-1.01, 1.035, z)), 0.45)
		await tk.finished
		Audio.sfx("tokmak", -18.5, 1.07)
	var cerceve: Array = []
	for b in once + 1:
		var s := _add_support(i - b)
		if Stage.fast():
			continue
		if b == 0 and is_instance_valid(elde) and Lagim.acik():
			(s.get_child(0) as Node3D).visible = false      # sol dikme: oyuncunun diktiği
		# Çerçeve yerden dikilir (dikmeler yerden bitki gibi büyüyordu), sonra çakıldıkça yerine oturur
		cerceve.append([s, z + b * SEG])
		create_tween().tween_method(func(a: float) -> void: s.transform = _egik(z + b * SEG, a), -1.35, 0.09, 0.8).set_trans(Tween.TRANS_QUAD)
	if not Stage.fast():
		await Handover.wait(self, 0.85)
		if is_instance_valid(elde):
			((cerceve[0][0] as Node3D).get_child(0) as Node3D).visible = true
			elde.queue_free()
		Audio.sfx("wood_creak", -8.0, 0.9)
		player.face(Vector3(-1.0, 1.35, z))
		await _cak(cerceve, z)
	for k in (2 if Stage.fast() else 0):
		await Handover.wait(self, 0.45)
		Audio.sfx_at("tokmak", _tunnel.global_transform * Vector3(0.0, 1.5, z), -5.0, lerpf(1.0, 0.7 + k * 0.1, 0.35))
		Vfx.dust(self, _tunnel.global_transform * Vector3(0.0, 2.2, z), 0.2)
		await Handover.wait(self, 0.25)
	dragan.set_activity("")
	_kazma_al()


func _process(delta: float) -> void:
	_kaz_basili(delta)
	_alet_oynat(delta)
	_pick_tut()
	_yuk_tut(delta)
	_esya_gelsin()
	_tikirti(delta)
	_kalbim(delta)
	if Lagim.acik():
		Lagim.titret(self)
	if _lamp and player:
		_lamp.global_position = player.global_position + Vector3(0.3, 1.5, -0.4)
		_titreme = maxf(0.0, _titreme - delta * 0.9)
		_lamp.light_energy = 0.06 if _sondu else (1.7 * _hava(0.28) + sin(Time.get_ticks_msec() * 0.02) * 0.08) * (1.0 - 0.45 * _titreme * absf(sin(Time.get_ticks_msec() * 0.031)))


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
				kn[0] = Props.is_kutusu(dragan, "kazma", Vector3(1.0, 2.0, 1.0), Vector3(0, 1.0, 0))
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
	if _progress >= GOAL or _outcome != "":      # duvar yıkıldı, sulh konuşuluyor: geç kalan bir söz sonu "kaz, tavanı dik" hedefini geri getirmesin
		return
	var line := (tr("UI_OBJ10L") % [_progress * 2, GOAL * 2, int(ceil(_candle)), ""]).strip_edges()
	var kritik := _unsupported >= 2
	if kritik:
		line += "\n" + tr("UI_OBJ10L_TAVAN")
	var sec: Array = []
	if not kritik and _unsupported > 0 and _kufe_is != 2:      # yük elindeyken destek konmaz
		sec.append([_kutukler, tr("UI_CH10L_SUPPORT")])
	if _dinle_ac and not _heard and _kufe_is != 2 and not hud.chain_busy():      # işe yaradığı yerde, istemi de açıkken görünür
		sec.append([_face.get_node("Interact_dinle"), tr("UI_CH10L_DINLE")])
	if _kufe_is == 2:      # küfe kucakta: tavan desteksiz de olsa tek açık iş onu halata asmak
		hud.set_objective(tr("UI_OBJ10L_KUFE") + ("\n" + tr("UI_OBJ10L_TAVAN") if kritik else ""), KANCA, 0.3, sec)
	elif _kufe_is == 1 and not kritik:      # dolan küfe kazıyı bekletir: önce kuyuya
		hud.set_objective(tr("UI_OBJ10L_KUFE"), _kufe, 0.6, sec)
	else:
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
	while not Stage.fast() and no == _dragan_no and phase == "free" and _outcome == "" and player.global_position.z > z - 0.7:
		await get_tree().process_frame      # oyuncu açılan yere yürüsün: Dragan onun önüne geçip yolunu kesmesin
	if no != _dragan_no or _outcome != "" or not is_instance_valid(dragan):
		return
	dragan.look_target = null
	if Stage.fast():
		dragan.position = Vector3(0.8, 0, z)
	else:
		dragan.set_activity("")
		await _dragan_yuru(Vector3(0.55, 0, z), 1.5, no)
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
		await _dragan_yuru(Vector3(0.1, 0, y.position.z + 0.75), 1.4, no)
		if no != _dragan_no or phase != "free":
			return
		Stage.face(dragan, y.global_position + Vector3(-0.84, 0, 0.3))
		dragan.give_tool("shovel", {"activity": "dig"})
		await _wait(3.6)
		if no != _dragan_no or phase != "free":
			return
		_yigin_boy(y, 0.4)
		dragan.set_activity("")
	await _dragan_yuru(Vector3(0.55, 0, z), 1.5, no)
	if no == _dragan_no and phase == "free":
		dragan.look_target = player


## Dar tünelde Dragan oyuncunun yanından geçer (kazma başındaki oyuncunun yüzünün içinden geçiyordu)
func _dragan_yuru(h: Vector3, hiz: float, no: int) -> void:
	await DarGecit.gec(dragan, player, to_global(h), {"hiz": hiz, "eksen": global_transform, "iptal": func() -> bool: return no != _dragan_no})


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
			Audio.sfx("tutus", -10.0, 1.24)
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


## Yığından alınan kütük kucakta, iki yumruk gövdesinde (Dragan yanından geçerken boş yumrukla duvara bakıyordu)
func _dikme_kucakla(yer: Vector3) -> Node3D:
	var n := Node3D.new()
	n.set_meta("transient", true)
	Lagim.kutuk(n, Vector3(0, -1.085, 0), Vector3(0, 1.085, 0), 0.093)
	Props.strip_outlines(n)
	player.camera.add_child(n)
	n.global_transform = Transform3D(Basis.IDENTITY, yer)
	var b := Basis(Vector3.BACK, 0.62)
	n.create_tween().tween_property(n, "transform", Transform3D(b, Vector3(-0.02, -0.24, -0.56)), 0.5).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(0.3, false).timeout.connect(func() -> void:
		if is_instance_valid(n) and n.get_parent() == player.camera:
			player.hold_both(Vector3(-0.02, 0.21, 0.10), Vector3(0.02, -0.17, 0.10), n))
	return n


## Kopan toprak öne dökülür (hazır parçalar düz boyalı küptü)
func _kesek(p: Vector3, adet := 9) -> void:
	ToprakDok.dok(self, p, {"adet": adet})


## Kazmanın kaldırdığı toz, tünelin karanlığında toprağın renginde (mumun yanında parlak turuncu bulut oluyordu)
func _toz(p: Vector3, boy: float) -> void:
	var c := Color(0.36, 0.26, 0.17) * _hava(0.5)
	c.a = 0.5
	Vfx.dust_puff(self, p, boy, c)


# ---------------------------------------------------------------- kazı: ritim, oyuk, manzara

var _yarim := 0               # yarım vuruş sayısı: yeşilde iki, şaşan vuruşta bir ilerler
var _vur_t := -1.0            # inen aletin süresi (-1: inmiyor)
var _vur_iyi := false
var _kaldir := 0.0            # aletin kalkıklığı (0-1): ibre yeşile yaklaştıkça kalkar
var _basi := 0.0
var _al_t := 0.0              # alet ele geliyor/iniyor: poz tween'in

## Kazı ritmi: kazma ibreyle kalkar, yeşilde vurulursa iri parça koparır, şaşan vuruş yarısını. Basılı tutan da kazar ama
## yavaş ve ritimsiz (on iki metre E'ye basılı durmaktı)
func _kaz_basili(delta: float) -> void:
	if GameState.autotest or hud == null or _ritim == null:
		return
	var kazar := phase == "free" and _outcome == "" and not _busy and not player.frozen and _sus <= 0.0 and _kufe_is == 0 \
		and player.focus_id == "face" and is_instance_valid(_pick) and _pick.get_parent() == player.camera
	if kazar and _progress in [1, 3, 4, 5] and _sus_no != _progress and _kazi > DIG_TIME * 0.5 and _vur_t < 0.0:
		_ritim.enabled = false
		_karsi_ses()
		return
	_ritim.enabled = kazar or _cak_kalan > 0.0
	if phase == "free" and _sus > 0.0:
		_sus_bekle(delta)
		return
	if not _ritim.enabled:
		_basi = 0.0
		return
	_basi = _basi + delta if Input.is_action_pressed("interact") else 0.0
	if Input.is_action_just_pressed("interact"):
		_ritim.press()
	elif _basi > 2.0:
		_basi = 0.0
		_ritim.press()


func _vurus(iyi: bool) -> void:
	_vur_t = 0.0
	_vur_iyi = iyi


## Eldeki aletin (kazma, tokmak) pozu: ibreyle kalkar, basınca iner, değdiği anda iş görür
func _alet_oynat(delta: float) -> void:
	_al_t = maxf(0.0, _al_t - delta)
	if _ritim == null:
		return
	var cakar := _cak_kalan > 0.0 and is_instance_valid(_tokmak)
	if _vur_t < 0.0:
		var h := 0.0
		if _ritim.enabled and not _ritim._pressed_this:
			h = smoothstep(0.25, RowMeter.WIN_A, _ritim.phase) * (1.0 - smoothstep(RowMeter.WIN_B, 1.0, _ritim.phase))
		_kaldir = move_toward(_kaldir, h, delta * 5.0)
	else:
		var once := _vur_t
		_vur_t += delta
		if once < 0.1 and _vur_t >= 0.1:
			if _cak_kalan > 0.0:
				_tokmak_indi(_vur_iyi)
			else:
				_darbe(_vur_iyi)
		if _vur_t > 0.55:
			_vur_t = -1.0
			_kaldir = 0.0
	var kal := _kaldir * (1.0 - smoothstep(0.0, 0.1, maxf(_vur_t, 0.0)))
	var ind := smoothstep(0.0, 0.1, _vur_t) * (1.0 - smoothstep(0.22, 0.55, _vur_t)) if _vur_t >= 0.0 else 0.0
	if cakar:
		_tokmak.rotation_degrees.x = -30.0 + 85.0 * kal - 14.0 * ind
		player.sol_tut(_tokmak.position, _tokmak.basis.y)
	elif is_instance_valid(_pick) and _pick.get_parent() == player.camera and _al_t <= 0.0 and (_ritim.enabled or _vur_t >= 0.0 or _kaldir > 0.01):
		_pick.rotation.x = 0.3 + 0.5 * kal - 1.05 * ind
		_pick.position = KAZMA_ELDE + Vector3(0, 0.09, 0.03) * kal + Vector3(0, -0.04, -0.12) * ind


## Kazma toprağa değdi: ses o yüzün gerecinden, oyuk büyür, oyuğun yuttuğu şeyler dökülür
func _darbe(iyi: bool) -> void:
	if _outcome != "" or _busy or phase != "free":
		return
	var p := _progress
	var tam: int = int(PAY[p]) * 2
	var o: Array = OYUK[p][mini(_yarim / 2, PAY[p] - 1)]
	var yer := _face.to_global(Vector3(o[0], o[1], _yuzey(p, _yarim, o[0], o[1]) + 0.05))
	_bolum_ac()
	_yarim += 2 if iyi and not _acilis else 1      # Dragan "kazı yüzüne git" derken vuruşlar ağır: iki metre sözün altında açılmasın
	_kazi = DIG_TIME * _yarim / tam
	player.shake(0.12 if iyi else 0.05)
	Audio.sfx("pick_tap", -3.0 if iyi else -9.0, randf_range(0.82, 0.95) if iyi else randf_range(1.1, 1.25))
	if p in [2, 3]:      # taşa değen demir çınlar; şaşan vuruş kıvılcım çıkarır
		Audio.sfx("kazma_tas", -16.5 if iyi else -9.5, randf_range(1.18, 1.26))
		if not iyi:
			Vfx.sparks(self, yer + Vector3(0, 0, 0.06), 0.35)
	elif p == 4:
		Audio.sfx("camur", -17.0, randf_range(1.21, 1.31))
		Vfx.water_drops(self, yer + Vector3(0, 0, 0.1), 0.03, 7 if iyi else 4, 1.1, 0.010)
	_kesek(yer, 9 if iyi else 4)
	_toz(yer, 2.2 if iyi else 1.2)
	if _yiginlar.size() > 1:
		_yigin_boy(_yiginlar.back(), minf(1.0, float(_yarim) / tam))
	if _yarim >= tam:
		_yarim = 0
		_kazi = 0.0
		_work(0)
	else:
		_manzara_asama(p, _yarim)


## Altı kazı, altı yüz: kökler, eski mezarlığın kemikleri, taş damarı, surun temeli, su sızan çatlak, karşı lağımın sızan ışığı
## (Dragan'ın sözleriyle: "Toprak yumuşak" · "Yumuşak vur" · "Surların altına girdik" · "Taş kokuyor" · "Bir kazma daha").
## Kazmanın her yüzde açtığı oyuklar: [x, y, yarıçap, derinlik]
const OYUK := [
	[[-0.18, 1.22, 0.60, 0.42], [0.30, 1.04, 0.62, 0.42], [0.02, 1.40, 0.80, 0.46]],
	[[0.22, 1.20, 0.60, 0.42], [-0.28, 1.10, 0.64, 0.42], [0.0, 1.38, 0.80, 0.46]],
	[[0.02, 1.30, 0.52, 0.34], [-0.36, 1.05, 0.58, 0.36], [0.36, 1.20, 0.60, 0.36], [0.0, 1.35, 0.82, 0.40]],
	[[-0.12, 1.24, 0.52, 0.36], [0.34, 1.05, 0.58, 0.36], [-0.40, 1.02, 0.58, 0.36], [0.0, 1.35, 0.82, 0.40]],
	[[0.16, 1.26, 0.60, 0.42], [-0.28, 1.12, 0.62, 0.42], [0.0, 1.38, 0.80, 0.46]],
	[[-0.05, 1.28, 0.62, 0.42], [0.30, 1.10, 0.60, 0.40], [0.0, 1.36, 0.80, 0.46]],
]
const YN := 60
const YM := 22
var _asama_ag: Array = []     # [yüz][yarım vuruş] → ağ
var _mz: Node3D               # görünen yüzün toprağı ve içindekiler
var _yuz_mi: MeshInstance3D
var _serit_kok: Node3D


## Kazılmamış yüzün (x, y)'deki z'si, _face yerelinde
static func _yuz0(p: int, x: float, y: float) -> float:
	var d := Vector2(x / 1.3, (y - 1.2) / 1.3).length()
	return 0.16 - 0.30 * (1.0 - smoothstep(0.0, 1.05, d)) + Lagim._g(Vector3(x, y, 3.0 + p * 7.3), 2.2) * 0.10 \
		+ Lagim._g(Vector3(x, y, 9.0 + p * 7.3), 5.5) * 0.035 + 0.10 * smoothstep(0.7, 0.0, y)


## s yarım vuruş sonra oyuğun (x, y)'deki derinliği
static func _oyuk(p: int, s: int, x: float, y: float) -> float:
	var t := 0.0
	var eg := 0.13 * sin(x * 11.0 + y * 7.0 + p) * sin(y * 13.0 - x * 5.0)      # kenarı pergelle çizilmiş gibi olmasın
	for k in (OYUK[p] as Array).size():
		var f := clampf((s - 2.0 * k) * 0.5, 0.0, 1.0)
		if f <= 0.0:
			break
		var o: Array = OYUK[p][k]
		var q := Vector2(x - float(o[0]), y - float(o[1])).length() / (float(o[2]) * (0.72 + 0.28 * f)) + eg
		t += float(o[3]) * f * (1.0 - smoothstep(0.25, 1.0, q))
	return t


static func _yuzey(p: int, s: int, x: float, y: float) -> float:
	return _yuz0(p, x, y) - _oyuk(p, s, x, y)


static func _catlak_x(y: float) -> float:
	return 0.12 + 0.13 * sin(y * 3.1) + 0.05 * sin(y * 8.7)


## Bütün yüzlerin bütün aşamaları açılışta bir kez kurulur: vuruş anında yalnız ağ değişir, oyun takılmaz
func _yuz_aglari() -> void:
	for p in GOAL:
		var tb := PackedVector3Array()
		for i in YN:
			var a := TAU * i / YN
			var bx := clampf(signf(cos(a)) * pow(absf(cos(a)) * 1.04, 0.62) * 1.36, -1.42, 1.42)
			var by := clampf(1.22 + signf(sin(a)) * pow(absf(sin(a)) * 1.04, 0.62) * 1.34, -0.05, 2.62)
			for j in YM + 1:
				var x := bx * j / YM
				var y := lerpf(1.22, by, float(j) / YM)
				tb.append(Vector3(x, y, _yuz0(p, x, y)))
		var l: Array = []
		for s in (1 if Stage.fast() else int(PAY[p]) * 2):
			l.append(_yuz_agi(p, s, tb))
		_asama_ag.append(l)


static func _yuz_agi(p: int, s: int, tb: PackedVector3Array) -> ArrayMesh:
	var sat := YM + 1
	var vs := tb.duplicate()
	var cs := PackedColorArray()
	var ns := PackedVector3Array()
	cs.resize(vs.size())
	ns.resize(vs.size())
	for k in vs.size():
		var q := tb[k]
		var d := _oyuk(p, s, q.x, q.y) if s > 0 else 0.0
		vs[k].z -= d
		var r := lerpf(0.55, 1.0, smoothstep(0.0, 0.5, q.y)) * lerpf(1.0, 0.72, smoothstep(0.95, 1.3, absf(q.x))) * lerpf(1.0, 0.55, smoothstep(0.12, 1.05, d))
		var nem := 0.5 + 0.35 * smoothstep(0.02, 0.2, d)      # yeni açılan toprak nemli
		if p == 4:
			var w := exp(-pow((q.x - _catlak_x(q.y)) / 0.24, 2.0))
			nem = maxf(nem, w)
			r *= 1.0 - 0.32 * w
		cs[k] = Color(r, 0.0, nem)
	for i in YN:
		for j in sat:
			var k := i * sat + j
			if j == 0:
				ns[k] = Vector3.BACK
				continue
			var a := vs[((i + 1) % YN) * sat + j] - vs[((i + YN - 1) % YN) * sat + j]
			var b := vs[i * sat + mini(j + 1, YM)] - vs[k - 1]
			var n := a.cross(b)
			ns[k] = (n if n.z >= 0.0 else -n).normalized()
	var ix := PackedInt32Array()
	for i in YN:
		for j in YM:
			var a := i * sat + j
			var c := ((i + 1) % YN) * sat + j
			ix.append_array([a, c, c + 1, a, c + 1, a + 1])
	var dz: Array = []
	dz.resize(Mesh.ARRAY_MAX)
	dz[Mesh.ARRAY_VERTEX] = vs
	dz[Mesh.ARRAY_NORMAL] = ns
	dz[Mesh.ARRAY_COLOR] = cs
	dz[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	return m


## p. kazının yüzü: toprağı, içine gömülü şeyler (oyuk derinleştikçe ortaya çıkarlar)
func _manzara_goster(p: int) -> void:
	if p >= _asama_ag.size():
		return
	if is_instance_valid(_mz):
		_face.remove_child(_mz)
		_mz.queue_free()
	_mz = Node3D.new()
	_mz.name = "Manzara"
	_face.add_child(_mz)
	_yuz_mi = MeshInstance3D.new()
	_yuz_mi.name = "LagimYuz"
	_yuz_mi.material_override = Lagim.mat()
	_yuz_mi.set_meta("no_walk", true)
	_yuz_mi.set_meta("birlesik", true)
	_mz.add_child(_yuz_mi)
	_serit_kok = null
	var r := RandomNumberGenerator.new()
	r.seed = 1453 + p
	match p:
		0: _mz_kok(r)
		1: _mz_kemik(r)
		2: _mz_tas(r, 30, Color("c4b99e"), 1.0)
		3: _mz_temel(r)
		4:
			_mz_tas(r, 12, Color("8d8676"), 0.75)
			_su_birikintisi(_tunnel, Vector3(0.06, 0, _face.position.z + 0.72), Vector2(0.50, 0.42))
		5: _mz_tas(r, 14, Color("a39a86"), 0.8)
	_manzara_asama(p, 0)


func _manzara_asama(p: int, s: int) -> void:
	if not is_instance_valid(_yuz_mi):
		return
	var l: Array = _asama_ag[p]
	_yuz_mi.mesh = l[mini(s, l.size() - 1)]
	for c in _mz.get_children():
		if c.has_meta("r"):
			var m: Vector3 = (c as Node3D).position
			if m.z - _yuzey(p, s, m.x, m.y) > float(c.get_meta("r")):
				_kopar(c)
	_seritler(p, s)


## Yüzden kopan taş, kök, kemik: yere düşer, yan dibinde yatar kalır
func _kopar(n: Node3D) -> void:
	var g := n.global_transform
	n.remove_meta("r")
	_mz.remove_child(n)
	if Stage.fast():
		n.queue_free()
		return
	add_child(n)
	n.global_transform = g
	var yan := signf(g.origin.x + randf_range(-0.25, 0.25))
	var son := Vector3((yan if yan != 0.0 else 1.0) * randf_range(0.52, 0.92), float(n.get_meta("taban", 0.05)), g.origin.z + randf_range(0.5, 1.3))
	var q0 := g.basis.get_rotation_quaternion()
	var q1 := Quaternion(Vector3.UP, randf() * TAU) * ((n.get_meta("yat", Basis.IDENTITY) as Basis).get_rotation_quaternion())
	var tw := n.create_tween()
	tw.tween_method(func(t: float) -> void:
		n.position = Vector3(lerpf(g.origin.x, son.x, t), maxf(lerpf(g.origin.y, son.y, t * t) + 0.10 * sin(PI * minf(t * 1.4, 1.0)), son.y), lerpf(g.origin.z, son.z, t))
		n.quaternion = q0.slerp(q1, t), 0.0, 1.0, randf_range(0.42, 0.56))
	tw.tween_callback(func() -> void:
		Audio.sfx("tas", -22.0, randf_range(1.10, 1.24))
		_toz(son + Vector3(0, 0.05, 0), 0.6))


## Son vuruş: oyuğun kenarı da iner, yüz iki metre geriye çekilir
func _yuz_yik() -> void:
	if not is_instance_valid(_mz):
		return
	var on := _face.global_position
	var kopan := 0
	for c in _mz.get_children():
		if c.has_meta("r") and kopan < 7 and absf((c as Node3D).position.x) < 0.95:
			var m: Vector3 = (c as Node3D).position
			if m.z - _yuzey(_progress - 1, 99, m.x, m.y) > -0.1:
				kopan += 1
				_kopar(c)
	for k in 6:
		var c := ToprakDok.parca(self, Vector3(randf_range(0.16, 0.34), randf_range(0.12, 0.24), randf_range(0.16, 0.32)), on + Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 2.1), 0.1), randf() * 0.25)
		var ct := create_tween().set_parallel()
		ct.tween_property(c, "global_position", Vector3((-1.0 if k % 2 == 0 else 1.0) * randf_range(0.68, 1.02), 0.05, on.z + randf_range(-0.9, 0.7)), randf_range(0.35, 0.55)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_kesek(on + Vector3(0, 1.4, 0.1), 14)
	for x: float in [-0.5, 0.05, 0.55]:
		_toz(on + Vector3(x, 1.2 + 0.3 * absf(x), 0.1), 3.2)
	player.shake(0.3)
	Audio.sfx("moloz", -16.5, 1.18)


# ---------------------------------------------------------------- yüzün içindekiler

var _mal: Dictionary = {}

func _malzeme(ad: String) -> StandardMaterial3D:
	if not _mal.has(ad):
		var m := StandardMaterial3D.new()
		m.albedo_color = {"kok": Color("7d5a3a"), "kemik": Color("d8c9a2"), "catlak": Color("0c0907")}[ad]
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * {"kok": 5.0, "kemik": 3.0, "catlak": 1.0}[ad]
		m.normal_enabled = true
		m.normal_texture = load("res://assets/art/desen/lagim_n.webp")
		m.normal_scale = {"kok": 1.2, "kemik": 0.35, "catlak": 0.2}[ad]
		m.roughness = {"kok": 0.95, "kemik": 0.7, "catlak": 0.5}[ad]
		_mal[ad] = m
	return _mal[ad]


## Yüze gömülü parça: yer merkez, tut: yüz bunun bu kadar arkasına çekilince kopar
func _parca_koy(yer: Vector3, tut: float, taban := 0.05, yat := Basis.IDENTITY) -> Node3D:
	var n := Node3D.new()
	n.position = yer
	n.set_meta("r", tut)
	n.set_meta("taban", taban)
	n.set_meta("yat", yat)
	_mz.add_child(n)
	return n


## Eğri boyunca, kalınlığı değişen yuvarlak gövde (kök, kemik). yol ve yar aynı boyda; n'nin yerelinde
func _govde(n: Node3D, yol: Array, yar: Array, mal: String, bol := 5) -> void:
	var pt := PackedVector3Array()
	var ry := PackedFloat32Array()
	for i in yol.size() - 1:
		var a: Vector3 = yol[i]
		var b: Vector3 = yol[i + 1]
		var on: Vector3 = yol[maxi(i - 1, 0)]
		var ar: Vector3 = yol[mini(i + 2, yol.size() - 1)]
		for k in bol:
			var t := float(k) / bol
			pt.append(a.cubic_interpolate(b, on, ar, t))
			ry.append(lerpf(yar[i], yar[i + 1], t))
	pt.append(yol.back())
	ry.append(yar.back())
	var K := 9
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in pt.size():
		var t := (pt[mini(i + 1, pt.size() - 1)] - pt[maxi(i - 1, 0)]).normalized()
		var x := t.cross(Vector3.BACK if absf(t.z) < 0.9 else Vector3.UP).normalized()
		var y := t.cross(x)
		for k in K:
			var a := TAU * k / K
			var d := x * cos(a) + y * sin(a)
			vs.append(pt[i] + d * ry[i])
			ns.append(d)
			if i < pt.size() - 1:
				var q := i * K + k
				var e := i * K + (k + 1) % K
				ix.append_array([q, q + K, e + K, q, e + K, e])
	var dz: Array = []
	dz.resize(Mesh.ARRAY_MAX)
	dz[Mesh.ARRAY_VERTEX] = vs
	dz[Mesh.ARRAY_NORMAL] = ns
	dz[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _malzeme(mal)
	mi.set_meta("no_walk", true)
	n.add_child(mi)


## Yüzün üstünden giden kök: noktalar (x, y, yüzden pay)
func _kok_koy(p: int, nokta: Array, r0: float, r1: float, tut: float) -> void:
	var yol: Array = []
	var orta := Vector3.ZERO
	for q: Vector3 in nokta:
		var v := Vector3(q.x, q.y, _yuz0(p, q.x, q.y) + q.z)
		yol.append(v)
		orta += v / nokta.size()
	var yar: Array = []
	for i in yol.size():
		yol[i] = (yol[i] as Vector3) - orta
		yar.append(lerpf(r0, r1, float(i) / (yol.size() - 1)))
	_govde(_parca_koy(orta, tut, 0.03, Basis(Vector3.RIGHT, PI * 0.5)), yol, yar, "kok")


func _mz_kok(r: RandomNumberGenerator) -> void:
	_kok_koy(0, [Vector3(-1.2, 2.30, -0.04), Vector3(-0.72, 1.98, 0.03), Vector3(-0.22, 1.80, -0.01), Vector3(0.22, 1.42, 0.03), Vector3(0.44, 0.98, -0.02), Vector3(0.50, 0.62, -0.09)], 0.058, 0.020, 0.16)
	_kok_koy(0, [Vector3(0.95, 2.35, -0.04), Vector3(0.66, 1.98, 0.05), Vector3(0.72, 1.58, 0.02), Vector3(0.46, 1.22, 0.06), Vector3(0.52, 0.84, 0.10)], 0.038, 0.008, 0.18)
	_kok_koy(0, [Vector3(-0.22, 1.80, -0.01), Vector3(-0.38, 1.46, 0.05), Vector3(-0.34, 1.12, 0.02), Vector3(-0.55, 0.78, 0.07)], 0.026, 0.006, 0.16)
	_kok_koy(0, [Vector3(-0.95, 1.52, -0.34), Vector3(-0.35, 1.34, -0.40), Vector3(0.25, 1.24, -0.36), Vector3(0.90, 1.36, -0.42)], 0.045, 0.026, 0.17)      # derindeki kalın kök
	_kok_koy(0, [Vector3(-0.60, 0.86, -0.30), Vector3(-0.10, 1.02, -0.52), Vector3(0.40, 0.90, -0.48)], 0.030, 0.016, 0.15)
	for k in 7:      # saçak kökler
		var x := -0.95 + k * 0.31 + r.randf_range(-0.08, 0.08)
		var y := 2.32 - 0.18 * x * x
		var b := r.randf_range(0.28, 0.62)
		_kok_koy(0, [Vector3(x, y, 0.02), Vector3(x + r.randf_range(-0.05, 0.05), y - b * 0.4, 0.10), Vector3(x + r.randf_range(-0.09, 0.09), y - b * 0.75, 0.08), Vector3(x + r.randf_range(-0.12, 0.12), y - b, 0.13)], 0.011, 0.003, 0.45)
	_mz_tas(r, 7, Color("8a7c64"), 0.55)


## Uzun kemik: iki ucu tokmaklı, ortası ince; boyu y ekseninde
func _uzun_kemik(n: Node3D, boy: float, k := 1.0) -> void:
	var yol: Array = []
	var yar: Array = []
	for q: Array in [[0.0, 0.004], [0.012, 0.024], [0.045, 0.033], [0.09, 0.027], [0.18, 0.016], [0.5, 0.0135], [0.82, 0.016], [0.91, 0.028], [0.955, 0.034], [0.988, 0.025], [1.0, 0.004]]:
		yol.append(Vector3(0.012 * sin(float(q[0]) * PI), (float(q[0]) - 0.5) * boy, 0.0))
		yar.append(float(q[1]) * k)
	_govde(n, yol, yar, "kemik", 2)


## Surun dibindeki eski mezarlık: kaburga dizisi, uzun kemikler, kırık testi
func _mz_kemik(r: RandomNumberGenerator) -> void:
	var z := func(x: float, y: float, k: float) -> float: return _yuz0(1, x, y) + k
	for i in 6:      # kaburgalar: her biri ayrı kopar
		var x := -0.62 + i * 0.135
		var ust := 1.52 - 0.03 * absf(i - 2.5)
		var n := _parca_koy(Vector3(x, 1.22, z.call(x, 1.22, 0.0)), 0.13, 0.03, Basis(Vector3.RIGHT, PI * 0.5))
		var e := r.randf_range(-0.03, 0.03)
		_govde(n, [Vector3(0, ust - 1.22, -0.06), Vector3(0.03 + e, 0.16, 0.05), Vector3(0.05 + e, -0.06, 0.085), Vector3(0.02, -0.24, 0.05), Vector3(-0.05, -0.36 + 0.02 * i, -0.04)], [0.013, 0.015, 0.014, 0.012, 0.008], "kemik")
	for i in 7:      # omurga
		var x := -0.66 + i * 0.125
		var n := _parca_koy(Vector3(x, 1.555 - 0.03 * absf(i - 3.0), z.call(x, 1.55, 0.005)), 0.10, 0.03)
		var m := MeshInstance3D.new()
		m.mesh = Nature.rock(i % 5)
		m.material_override = _malzeme("kemik")
		m.scale = Vector3(0.095, 0.10, 0.10)
		m.rotation = Vector3(r.randf() * 0.5, r.randf() * TAU, 0)
		n.add_child(m)
	for q: Array in [[Vector3(0.52, 1.62, 0.0), 0.44, 0.9, 0.12], [Vector3(0.30, 0.86, -0.10), 0.40, 1.9, 0.12], [Vector3(-0.10, 1.30, -0.42), 0.46, 1.25, 0.13], [Vector3(0.20, 1.12, -0.55), 0.38, 2.4, 0.13], [Vector3(-0.72, 0.66, 0.02), 0.36, 1.4, 0.12]]:
		var a: Vector3 = q[0]
		var n := _parca_koy(Vector3(a.x, a.y, z.call(a.x, a.y, a.z)), q[3], 0.035, Basis(Vector3.RIGHT, PI * 0.5))
		n.rotation = Vector3(r.randf_range(-0.3, 0.3), 0.0, q[2])
		_uzun_kemik(n, q[1], 1.05)
	var t := _parca_koy(Vector3(0.62, 0.62, z.call(0.62, 0.62, -0.02)), 0.18, 0.10, Basis(Vector3.RIGHT, PI * 0.5))
	t.rotation = Vector3(0.9, 0.2, 0.7)
	_testi(t)
	_mz_tas(r, 6, Color("8a7c64"), 0.5)


## Ağzı kırık toprak testi (mezar hediyesi)
func _testi(n: Node3D) -> void:
	var o: RefCounted = Lagim.Ofis.new()
	var c := Color("a5623c")
	o.torna(Transform3D(Basis(), Vector3(0, -0.17, 0)), [[0.0, 0.0], [0.055, 0.0], [0.060, 0.012], [0.105, 0.09], [0.125, 0.17], [0.112, 0.24], [0.070, 0.295], [0.048, 0.32], [0.050, 0.352], [0.043, 0.350], [0.040, 0.32], [0.060, 0.290], [0.100, 0.235], [0.112, 0.17], [0.0, 0.05]], c, 26)
	o.boru(Vector3(0.052, 0.155, 0), Vector3(0.112, 0.115, 0), 0.011, c, "mat", 8)
	o.boru(Vector3(0.112, 0.115, 0), Vector3(0.118, 0.045, 0), 0.010, c, "mat", 8)
	o.kur(n)


## Toprağın içindeki taşlar. sik 1: çapraz giden taş damarı, azı: dağınık çakıl
func _mz_tas(r: RandomNumberGenerator, adet: int, renk: Color, sik: float) -> void:
	var p := _progress
	for k in adet:
		var x := r.randf_range(-1.05, 1.05)
		var y := r.randf_range(0.25, 2.05)
		var b := r.randf_range(0.07, 0.15)
		if sik >= 1.0:
			var t := (k + r.randf()) / adet
			x = lerpf(-1.1, 1.1, t)
			y = lerpf(0.55, 1.95, t) + r.randf_range(-0.30, 0.30)
			b = r.randf_range(0.16, 0.36)
		var derin := r.randf_range(-0.04, 0.10) if k % 5 < 3 else r.randf_range(0.2, 0.85)
		var n := _parca_koy(Vector3(x, y, _yuz0(p, x, y) - derin), b * 0.55, b * 0.22)
		n.rotation = Vector3(r.randf(), r.randf(), r.randf()) * TAU
		var m := MeshInstance3D.new()
		m.mesh = Nature.rock(k % 5)
		m.material_override = _tas_mal(renk.darkened(r.randf() * 0.22))
		m.scale = Vector3(b, b * r.randf_range(0.7, 1.0), b * r.randf_range(0.8, 1.1))
		n.add_child(m)


func _tas_mal(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = Nature.rock_material().duplicate()
	m.vertex_color_use_as_albedo = false
	m.albedo_color = c
	return m


## Surun eski temeli: kesme taş sıraları, arada tuğla hatıl, arkasında moloz dolgu
func _mz_temel(r: RandomNumberGenerator) -> void:
	var y := 0.02
	for sira in 5:
		var hh: float = [0.31, 0.30, 0.13, 0.29, 0.27][sira]
		var x := -1.12 - 0.2 * (sira % 2)
		while x < 1.05:
			var w := r.randf_range(0.42, 0.64) if sira != 2 else 0.33
			if sira == 4 and absf(x + w * 0.5 + 0.15) > 0.62:      # üst sıra yıkık
				x += w
				continue
			var n := _parca_koy(Vector3(x + w * 0.5, y + hh * 0.5, -0.145 + r.randf_range(-0.03, 0.03)), 0.20, hh * 0.45 if sira != 2 else 0.06)
			n.rotation.y = r.randf_range(-0.03, 0.03)
			for t in (2 if sira == 2 else 1):
				var h2 := hh if sira != 2 else 0.052
				var col := Color("9a5a42").darkened(r.randf() * 0.25) if sira == 2 else Color("a89c86").darkened(r.randf() * 0.22)
				_blok(n, Vector3(0, -hh * 0.5 + h2 * 0.5 + 0.010 + t * 0.063 if sira == 2 else 0.0, 0), Vector3(w - 0.018, h2 - 0.014, 0.34), col, r.randi() % 4)
			x += w
		y += hh
	var p := _progress
	for k in 18:      # arkadaki moloz dolgu: oyuk derinleşince görünür
		var b := r.randf_range(0.20, 0.36)
		var x := r.randf_range(-0.85, 0.85)
		var yy := r.randf_range(0.45, 1.75)
		var n := _parca_koy(Vector3(x, yy, _yuz0(p, x, yy) - r.randf_range(0.36, 0.95)), b * 0.55, b * 0.22)
		n.rotation = Vector3(r.randf(), r.randf(), r.randf()) * TAU
		var m := MeshInstance3D.new()
		m.mesh = Nature.rock(k % 5)
		m.material_override = _tas_mal(Color("a0967f").darkened(r.randf() * 0.2))
		m.scale = Vector3(b, b * 0.8, b)
		n.add_child(m)


## Kesme taş ya da tuğla: köşesi kırık, karşı lağımın temeliyle aynı gereç
func _blok(n: Node3D, yer: Vector3, boy: Vector3, renk: Color, tur: int) -> void:
	var mi: MultiMeshInstance3D = Scenery.scatter(n, Moloz.taslar(true)[tur], [Transform3D(Basis.from_scale(boy), yer)], [renk], Lagim._temel_mat())
	mi.set_meta("no_walk", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Yüzün üstünden giden ince şerit (çatlak, su, sızan ışık): oyuk büyüdükçe yüzeyi izler
func _serit(p: int, s: int, yol: Array, en: float, kay: float, mal: Material) -> void:
	var pt := PackedVector2Array()
	for i in yol.size() - 1:
		for k in 6:
			var q: Vector2 = (yol[i] as Vector2).lerp(yol[i + 1], k / 6.0)
			pt.append(q + Vector2(Lagim._g(Vector3(q.y, p, 5.0), 6.0), Lagim._g(Vector3(q.x, p, 8.0), 6.0)) * 0.045)
	pt.append(yol.back())
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uv := PackedVector2Array()
	var tn := PackedFloat32Array()
	var ix := PackedInt32Array()
	var u := 0.0
	for i in pt.size():
		var y := (pt[mini(i + 1, pt.size() - 1)] - pt[maxi(i - 1, 0)]).normalized()
		var d := Vector2(-y.y, y.x) * en * 0.5
		u = float(i) / (pt.size() - 1)
		for t in 3:
			var q := pt[i] + d * (t - 1.0)
			vs.append(Vector3(q.x, q.y, _yuzey(p, s, q.x, q.y) + kay))
			ns.append(Vector3.BACK)
			uv.append(Vector2(t * 0.5, u))
			tn.append_array([1.0, 0.0, 0.0, 1.0])
			if i > 0 and t < 2:
				var k := i * 3 + t
				ix.append_array([k - 3, k, k + 1, k - 3, k + 1, k - 2])
	var dz: Array = []
	dz.resize(Mesh.ARRAY_MAX)
	dz[Mesh.ARRAY_VERTEX] = vs
	dz[Mesh.ARRAY_NORMAL] = ns
	dz[Mesh.ARRAY_TEX_UV] = uv
	dz[Mesh.ARRAY_TANGENT] = tn
	dz[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	_serit_kok.add_child(mi)


func _seritler(p: int, s: int) -> void:
	if p < 4:
		return
	if is_instance_valid(_serit_kok):
		_serit_kok.queue_free()
	_serit_kok = Node3D.new()
	_mz.add_child(_serit_kok)
	if p == 4:
		var yol: Array = []
		for k in 9:
			var y := 2.12 - k * 0.255
			yol.append(Vector2(_catlak_x(y), maxf(y, 0.06)))
		_serit(p, s, yol, 0.030, 0.016, _malzeme("catlak"))
		_serit(p, s, yol, 0.20, 0.026, _su_mal())
		_serit(p, s, [Vector2(_catlak_x(1.35), 1.35), Vector2(0.45, 1.12), Vector2(0.52, 0.72), Vector2(0.46, 0.10)], 0.10, 0.026, _su_mal())
	else:
		var g := 1.0 + 0.55 * s
		var a := [Vector2(-0.46, 1.86), Vector2(-0.20, 1.58), Vector2(-0.06, 1.34), Vector2(0.18, 1.10), Vector2(0.30, 0.80)]
		var b := [Vector2(-0.06, 1.34), Vector2(0.26, 1.48), Vector2(0.52, 1.42)]
		var c := [Vector2(0.18, 1.10), Vector2(-0.12, 0.92), Vector2(-0.34, 0.94)]
		for q: Array in [[a, 0.012], [b, 0.009], [c, 0.008]]:
			_serit(p, s, q[0], float(q[1]) * g + 0.10 + 0.05 * s, 0.024, _isik_mal(float(q[1]) * g / (float(q[1]) * g + 0.10 + 0.05 * s)))
		var l := OmniLight3D.new()
		l.position = Vector3(0.0, 1.3, _yuzey(p, s, 0.0, 1.3) + 0.30)
		l.light_color = Color("ffc27a")
		l.light_energy = 0.22 + 0.14 * s
		l.omni_range = 2.4
		_serit_kok.add_child(l)


var _su: ShaderMaterial

## Toprağın üstünden süzülen su: ince, parlak, aşağı akan zar
func _su_mal() -> ShaderMaterial:
	if _su == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
void fragment() {
	float k = 1.0 - abs(UV.x * 2.0 - 1.0);
	vec3 a = texture(nrm, vec2(UV.x * 0.16, UV.y * 1.5 - TIME * 0.16)).xyz;
	vec3 b = texture(nrm, vec2(UV.x * 0.22 + 0.4, UV.y * 2.3 - TIME * 0.27)).xyz;
	ALBEDO = vec3(0.13, 0.11, 0.09);
	ROUGHNESS = 0.07;
	SPECULAR = 0.9;
	NORMAL_MAP = (a + b) * 0.5;
	NORMAL_MAP_DEPTH = 1.6;
	ALPHA = 0.66 * smoothstep(0.0, 0.55, k + (a.x - 0.5) * 0.7) * smoothstep(0.0, 0.05, UV.y);
}
"""
		_su = ShaderMaterial.new()
		_su.shader = sh
		_su.set_shader_parameter("nrm", load("res://assets/art/desen/lagim_n.webp"))
	return _su


## Karşı lağımın kandili çatlaktan sızar. oz: şeridin ortasındaki parlak çizginin payı
func _isik_mal(oz: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float oz = 0.1;
void fragment() {
	float d = abs(UV.x * 2.0 - 1.0);
	float uc = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.90, UV.y);
	float t = 0.86 + 0.14 * sin(TIME * 6.1 + UV.y * 9.0) * sin(TIME * 3.7);
	float c = 1.0 - smoothstep(oz * 0.55 * uc, oz * uc + 0.02, d);
	ALBEDO = (vec3(1.0, 0.80, 0.46) * c * 1.5 + vec3(1.0, 0.52, 0.18) * pow(1.0 - d, 2.2) * 0.26) * uc * t;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("oz", oz)
	return m


## Yerde toplanan su
func _su_birikintisi(ust: Node3D, yer: Vector3, r: Vector2) -> void:
	var vs := PackedVector3Array([Vector3(yer.x, Lagim.zemin_y(yer.x, yer.z) + 0.018, yer.z)])
	var ns := PackedVector3Array([Vector3.UP])
	var uv := PackedVector2Array([Vector2(0.5, 0.5)])
	var tn := PackedFloat32Array([1.0, 0.0, 0.0, 1.0])
	var ix := PackedInt32Array()
	var S := 40
	for k in S:
		var a := TAU * k / S
		var f := 1.0 + 0.55 * Lagim._g(Vector3(cos(a) * 1.4, 3.0, sin(a) * 1.4), 1.5)
		var q := Vector2(cos(a) * r.x, sin(a) * r.y) * f
		vs.append(Vector3(yer.x + q.x, vs[0].y, yer.z + q.y))
		ns.append(Vector3.UP)
		uv.append(Vector2(0.0, 0.5 + 0.2 * sin(a)))
		tn.append_array([1.0, 0.0, 0.0, 1.0])
		ix.append_array([0, 1 + k, 1 + (k + 1) % S])
	var dz: Array = []
	dz.resize(Mesh.ARRAY_MAX)
	dz[Mesh.ARRAY_VERTEX] = vs
	dz[Mesh.ARRAY_NORMAL] = ns
	dz[Mesh.ARRAY_TEX_UV] = uv
	dz[Mesh.ARRAY_TANGENT] = tn
	dz[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	var mi := MeshInstance3D.new()
	mi.name = "Birikinti"
	mi.mesh = m
	mi.material_override = _su_mal()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	ust.add_child(mi)


## Kazılıp geçilen yerin izi tünelin duvarlarında kalır: tavandan sarkan kök, duvarda taş damarı, iki yanda surun temeli
func _yan_iz(p: int) -> void:
	if not Lagim.acik() or p > 3:
		return
	var n := Node3D.new()
	n.name = "YanIz%d" % p
	n.position.z = -(p + 1) * SEG - SEG * 0.5
	_tunnel.add_child(n)
	var r := RandomNumberGenerator.new()
	r.seed = 77 + p
	match p:
		0:
			for k in 7:
				var x: float = [-0.92, -0.70, 0.78, 0.96, -0.98, 0.55, -0.50][k]
				var z := r.randf_range(0.35, 0.85) * (-1.0 if k % 2 == 0 else 1.0)
				var y := 2.42 - 0.35 * x * x
				var b := r.randf_range(0.22, 0.55)
				_govde(n, [Vector3(x, y + 0.08, z), Vector3(x * 0.98, y - b * 0.4, z + 0.03), Vector3(x * 0.96 + r.randf_range(-0.05, 0.05), y - b * 0.75, z - 0.02), Vector3(x * 0.96, y - b, z + 0.04)], [0.022, 0.015, 0.008, 0.003], "kok")
		1:
			for q: Array in [[Vector3(1.08, 0.25, 0.55), -0.35], [Vector3(-1.12, 0.62, -0.60), 0.9]]:
				var k := Node3D.new()
				k.position = q[0]
				k.rotation = Vector3(0.5, 0, q[1])
				n.add_child(k)
				_uzun_kemik(k, 0.42, 1.05)
		2:
			for k in 12:
				var t := -1.0 if k % 2 == 0 else 1.0
				var b := r.randf_range(0.18, 0.36)
				var m := MeshInstance3D.new()
				m.mesh = Nature.rock(k % 5)
				m.material_override = _tas_mal(Color("c4b99e").darkened(r.randf() * 0.22))
				m.scale = Vector3(b, b * 0.8, b)
				m.rotation = Vector3(r.randf(), r.randf(), r.randf()) * TAU
				var z := r.randf_range(-0.9, 0.9)
				m.position = Vector3(t * r.randf_range(1.17, 1.24), clampf(1.25 + z * 0.55 * t + r.randf_range(-0.25, 0.25), 0.2, 1.9), z)
				n.add_child(m)
		3:
			for t: float in [-1.0, 1.0]:
				var y := 0.02
				for sira in 4:
					var hh: float = [0.31, 0.30, 0.13, 0.29][sira]
					for zz: float in [-0.62, 0.62]:
						if sira == 3 and zz * t > 0.0:
							continue
						for u in (2 if sira == 2 else 1):
							var h2 := hh if sira != 2 else 0.052
							_blok(n, Vector3(t * (1.20 + r.randf_range(-0.02, 0.02)), y + h2 * 0.5 + u * 0.063, zz + r.randf_range(-0.05, 0.05)), Vector3(0.32, h2 - 0.014, r.randf_range(0.48, 0.60)),
								Color("9a5a42").darkened(r.randf() * 0.25) if sira == 2 else Color("a89c86").darkened(r.randf() * 0.22), r.randi() % 4)
					y += hh


# ---------------------------------------------------------------- dikmeyi çakmak

var _cak_kalan := 0.0
var _tokmak: Node3D

## z'deki çerçevenin dibinden a kadar eğik duruşu
static func _egik(z: float, a: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, z)) * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -z))


## Oyuncu dikmeyi kendisi çakar: ibre yeşildeyken üç vuruş; her vuruşta eğik çerçeve yerine oturur. Dragan da kendi yanını
## çakar, oyuncu durursa işi o bitirir
func _cak(cerceve: Array, _z: float) -> void:
	_tokmak = Node3D.new()
	_tokmak.set_meta("transient", true)
	player.camera.add_child(_tokmak)
	_tokmak.position = Vector3(-0.2, -0.3, -0.55)
	_tokmak.rotation_degrees = Vector3(-30, 0, -10)
	Props.cyl(_tokmak, 0.014, 0.32, Vector3(0, -0.06, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	Props.cyl(_tokmak, 0.045, 0.14, Vector3(0, 0.1, 0), Color("8a6a44"), Vector3(0, 0, 90), 8)
	EsyaModel.alet(_tokmak, "esya_tokmak", 65.0, 0.0, AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.4, 0.2)))
	Props.strip_outlines(_tokmak)
	_cak_kalan = 3.0
	hud.set_prompt(tr("UI_PROMPT34O_STRIKE"))
	var t := 0.0
	var d_vur := 0.7
	var egim := 0.09
	while _cak_kalan > 0.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var dt := get_process_delta_time()
		t += dt
		d_vur -= dt
		if d_vur <= 0.0:
			d_vur = RowMeter.PERIOD
			Audio.sfx_at("tokmak", dragan, -13.5, 0.92)
		if t > 7.0:
			_cak_kalan -= dt * 0.6
		egim = move_toward(egim, 0.09 * maxf(0.0, _cak_kalan) / 3.0, dt * 0.35)
		for c: Array in cerceve:
			(c[0] as Node3D).transform = _egik(c[1], egim)
	for c: Array in cerceve:
		(c[0] as Node3D).transform = Transform3D.IDENTITY
	hud.set_prompt("")
	await _wait(0.35)
	player.free_hold = Vector3.INF
	_tokmak.queue_free()
	_tokmak = null


func _tokmak_indi(iyi: bool) -> void:
	_cak_kalan = maxf(0.0, _cak_kalan - (1.0 if iyi else 0.5))
	Audio.sfx("tokmak", -7.5 if iyi else -13.5, lerpf(1.0, 0.68 if iyi else 0.95, 0.35))
	Audio.sfx("tokmak", -11.5, 0.93)
	player.shake(0.10 if iyi else 0.04)
	var z := player.global_position.z - 0.85
	Vfx.dust(self, Vector3(-0.7, 2.2, z), 0.22 if iyi else 0.12)
	_kesek(Vector3(-0.6, 2.15, z), 3)


# ---------------------------------------------------------------- toprak küfesi: kuyuya taşı, halata as

const KANCA := Vector3(0.50, 0.98, 1.95)
var _kufe_is := 0             # 0 boş, 1 doldu, 2 oyuncunun kucağında, 3 halata asılıyor
var _kufe_toprak: Node3D
var _kufe_alan: Node3D
var _halat: Node3D
var _halat_kufe: Node3D
var _yuk: Node3D
var _yuk_t := 0.0
var _yuk_gel := 1.0
var _yuk_bas := Transform3D.IDENTITY

## Sepet ve içindeki toprak (döner: toprak; dolu 0-1)
func _kufe_model(n: Node3D, dolu: float) -> Node3D:
	if Lagim.Mutfak.esya(n, "esya_sepet", Vector3.ZERO, Vector3(0.44, 0.40, 0.44), 0.4) == null:
		Props.cyl(n, 0.185, 0.24, Vector3(0, 0.12, 0), Color("8a6a3a"), Vector3.ZERO, 14, 0.2)
	var t := Moloz.dolgu(n, Vector3.ZERO, 0.189, 0.048, Color("866545"), 14, 5)
	_toprak_boy(t, dolu)
	return t


static func _toprak_boy(t: Node3D, dolu: float) -> void:
	t.position.y = lerpf(0.10, 0.205, dolu)
	t.scale = Vector3(lerpf(0.82, 1.0, dolu), lerpf(0.8, 2.4, dolu), lerpf(0.82, 1.0, dolu))


func _kufe_dolsun(dolu: float) -> void:
	if Stage.fast():
		_toprak_boy(_kufe_toprak, dolu)
	else:
		create_tween().tween_method(func(v: float) -> void: _toprak_boy(_kufe_toprak, v), dolu - 0.35, dolu, 0.9)


func _halat_kur() -> void:
	_halat = Node3D.new()
	_halat.name = "KufeHalati"
	add_child(_halat)
	var o: RefCounted = Lagim.Ofis.new()
	o.boru(Vector3(KANCA.x, 6.05, 1.75), KANCA, 0.013, Color("b09a6c"), "mat", 7)
	for t: float in [-1.0, 1.0]:
		o.boru(KANCA, KANCA + Vector3(t * 0.20, -0.58, 0), 0.010, Color("b09a6c"), "mat", 6)
	o.kur(_halat)
	_halat_kufe = Node3D.new()
	_halat_kufe.position = Vector3(KANCA.x, 0.05, KANCA.z)
	_halat.add_child(_halat_kufe)
	_kufe_model(_halat_kufe, 1.0)


## Kuyudaki halat çekilir (yukarı 5,2 m) ya da iner; çıkrık her asılışta gıcırdar
func _halat_yuru(son: float, asilis: int) -> void:
	var bas := _halat.position.y
	for k in asilis:
		var tw := create_tween()
		tw.tween_property(_halat, "position:y", lerpf(bas, son, float(k + 1) / asilis), 0.62).set_trans(Tween.TRANS_SINE)
		Audio.sfx_at("ip_ger", _halat, -2.0, randf_range(0.90, 0.95))
		await tw.finished
		await _wait(0.08)
		if not is_inside_tree():
			return


## İki kazının toprağı küfeyi doldurdu: kuyudaki dolu küfe çekilir, halat boş iner; sıra bu küfede
func _kufe_doldu() -> void:
	_kufe_is = 1
	_kufe_alan = Props.interactable(_kufe, "kufe", Vector3(0.9, 1.1, 0.9), Vector3(0, 0.5, 0))
	Props.interactable(self, "kanca", Vector3(1.3, 2.0, 1.3), KANCA)
	await _halat_yuru(5.2, 5)
	if is_inside_tree() and _halat_kufe.visible:
		_halat_kufe.visible = false
		await _halat_yuru(0.0, 3)


func _kufe_al() -> void:
	_kufe_is = 2
	hud.set_prompt("")
	_kufe_alan.queue_free()
	_kazma_dayar(Vector3(1.05, 0.42, _kufe.global_position.z + 0.7))
	_yuk = Node3D.new()
	_yuk.set_meta("transient", true)
	_kufe_model(_yuk, 1.0)
	player.camera.add_child(_yuk)
	_yuk_bas = _kufe.global_transform
	_yuk.global_transform = _yuk_bas
	_yuk_gel = 0.0
	_kufe.visible = false
	Audio.sfx("gicir_ince", -3.0, 0.96)
	Audio.sfx("cloth", -12.0, 0.8)
	player.hiz_ver("yuk", 0.78)      # dolu küfe ağır
	_update_objective()


## Küfe kucakta: yere paralel durur, iki el kenarında, adımla hafif sallanır. Bırakılan kazmanın yanından geçerken geri alınır
func _yuk_tut(delta: float) -> void:
	if is_instance_valid(_yuk) and _yuk.get_parent() == player.camera:
		var c := player.camera
		var yaw := Basis(Vector3.UP, c.global_rotation.y)
		var hiz := Vector2(player.velocity.x, player.velocity.z).length()
		_yuk_t += delta * hiz * 2.4
		_yuk_gel = minf(1.0, _yuk_gel + delta / 0.5)
		var h := Transform3D(yaw * Basis(Vector3.BACK, 0.025 * sin(_yuk_t)), c.global_position + yaw * Vector3(0.012 * sin(_yuk_t), -0.60 + 0.014 * absf(cos(_yuk_t)), -0.60))
		_yuk.global_transform = _yuk_bas.interpolate_with(h, smoothstep(0.0, 1.0, _yuk_gel))
		if _yuk_gel > 0.35:
			player.hold_both(Vector3(-0.205, 0.235, 0.02), Vector3(0.205, 0.235, 0.02), _yuk)
	elif _kufe_is == 0 and phase == "free" and _outcome == "" and not _busy and is_instance_valid(_pick) and _pick.get_parent() != player.camera \
			and _pick.global_position.distance_to(player.global_position) < 1.8:
		_kazma_al()


func _kufe_as() -> void:
	_kufe_is = 3
	hud.set_prompt("")
	hud.set_objective("")
	player.hiz_al("yuk")
	var g := _yuk.global_transform
	while _halat.position.y > 0.05 and is_inside_tree():
		await get_tree().process_frame
	# Küfeyi iki eliyle kancanın altına indirir
	var kk: Node = preload("res://scripts/player/yerine_koy.gd").gotur(player, _yuk, self, Vector3(KANCA.x, 0.05, KANCA.z), {"don": Quaternion(Vector3.UP, g.basis.get_euler().y), "adim_sn": 3.0})
	await kk.bitti
	Audio.sfx("ip_ger", 0.5, 1.04)
	if not is_inside_tree():
		return
	remove_child(_yuk)
	_halat.add_child(_yuk)
	_yuk.position = Vector3(KANCA.x, 0.05, KANCA.z)
	_kufe_is = 0
	_kufe_dolsun(0.3)      # Dragan yüzün yanına boş küfe koyar (_esya_gelsin)
	_update_objective()
	player.odak_yenile()
	await _halat_yuru(5.2, 6)
	if is_inside_tree() and is_instance_valid(_yuk):
		_yuk.queue_free()


# ---------------------------------------------------------------- sallantı

var _titreme := 0.0

## Yukarıda Şahi ateşler: tavan titrer, toprak dökülür, kandiller kısılıp açılır
func _tavan_salla() -> void:
	Audio.sfx("top_uzak", -7.0, randf_range(0.79, 0.81))
	player.shake(0.3)
	_titreme = 1.0
	for k in 3:
		var y := Vector3(randf_range(-0.7, 0.7), 2.25, player.global_position.z - 0.9 + k * 0.7)
		Vfx.dust(self, y, 0.28)
		_kesek(y, 3)


## Surların altında (son üç kazı) karşı taraf da kazıyor: tıkırtı gelince kazma susmalı. Vurmayı sürdüren sarsıntıyla tavandan
## toprak döker, mum hava yitirir; her kazıda bekleyiş uzar
var _sus_top := false         # bu bekleyiş yukarıdaki toplardan: tıkırtı yok, tavan sallanıyor
var _sus_tam := 0.0
var _sus_basi := 0.0
var _sus := 0.0
var _sus_no := -1
var _sus_vurus := 0.0
var _sus_tik := 0.0

func _karsi_ses() -> void:
	_sus_no = _progress
	_sus_top = _progress < 3
	_sus = 2.4 if _sus_top else [2.0, 2.6, 3.4][clampi(_progress - 3, 0, 2)] as float
	_sus_tam = _sus
	_sus_vurus = 0.0
	_sus_tik = 0.0
	_pick_dur()
	if _sus_top:
		_tavan_salla()
	hud.set_objective(tr("UI_OBJ10L_SARSINTI" if _sus_top else "UI_OBJ10L_SUS"))
	hud.set_prompt("")      # "bekle" derken ortada "[E basılı] Kaz" kalıyordu
	dragan.set_activity("")
	dragan.look_target = _face


func _sus_bekle(delta: float) -> void:
	# Vurmayı sürdüren duyulur: karşıdaki tıkırtı kesilir, bekleyiş baştan başlar
	var vuruyor := Input.is_action_pressed("interact") and player.focus_id == "face"
	_sus_basi = _sus_basi + delta if vuruyor else 0.0
	if vuruyor and Input.is_action_just_pressed("interact") and _sus < _sus_tam - 0.5:
		_sus_basi = 0.5      # sabırsız vuruş da duyulur
		_kesek(_face.global_position + Vector3(0.1, 2.0, 0.6), 4)
	if _sus_basi > 0.4:
		_sus = _sus_tam
		_sus_tik = 0.9
	_sus -= delta
	_sus_tik -= delta
	if _sus_tik <= 0.0 and _sus_top:
		_sus_tik = 1.1
		_tavan_salla()
	elif _sus_tik <= 0.0:
		_sus_tik = 0.42
		Audio.sfx_at("kazma_uzak", _face, -0.5, randf_range(0.86, 0.89))
	if vuruyor and _sus_vurus >= 0.0:
		_sus_vurus += delta
		if _sus_vurus > 0.7:
			_sus_vurus = -1.0      # bir kez
			if not _sus_top:
				_candle -= 0.5
			_mum_boyu()
			player.shake(0.3)
			Audio.sfx("moloz", -14.0, 1.14)
			_toz(_face.global_position + Vector3(0, 2.0, 0.6), 1.6)
			if Lagim.acik():
				_kesek(_face.global_position + Vector3(0.2, 1.9, 0.6), 7)
	if _sus <= 0.0:
		_sus = 0.0
		dragan.look_target = player
		if _sus_vurus >= 0.0 and not _heard and not _sus_top:      # kazmayı bırakıp bekledi: karşı lağımı duydu
			_duydu()
		_update_objective()
		player.odak_yenile()


## Tolga karşı lağımı duydu (susarak ya da kulağını dayayarak): buluşmada "Sizi duymuştuk" der, 21'de de bilinir
func _duydu() -> void:
	_heard = true
	GameState.flags["ch10l_heard"] = true
	hud.soz_akisi([["SPK_TOLGA", "D10L_T_HEARD"], ["SPK_MINER", "D10L_D_HEARD", func():
		Stage.face(dragan, player.global_position)]], {"is": true})


## Dragan'ın bu sabahki kulak sınaması (Bölüm 9) toprağın altında yaşar. 2 "bir kazma sesi": iyi kulak, karşı lağımın tıkırtısı
## ona daha açık gelir. 1 "kalbimin sesini": desteksiz tavanın altında kalbini yine duyar, tavan ağırlaştıkça hızlanır.
## 0 "hiçbir şey": hiçbir şey
func _sinav() -> int:
	return int(GameState.flags.get("ch9_trial_miner", -1))


var _kalp_t := 0.0

func _kalbim(delta: float) -> void:
	if _sinav() != 1 or phase != "free" or _busy or _unsupported <= 0 or _progress >= GOAL:
		return
	_kalp_t -= delta
	if _kalp_t <= 0.0:
		_kalp_t = 1.6 if _unsupported == 1 else 0.8
		Audio.stinger("heart", -2.0)


## Dinlemenin işe yaradığı yerde duvardan ara ara hafif kazma sesi gelir
var _tik := 0.0

func _tikirti(delta: float) -> void:
	if not _dinle_ac or _heard or phase != "free" or _busy or _sus > 0.0 or _vur_t >= 0.0:
		return
	_tik -= delta
	if _tik <= 0.0:
		_tik = 0.45 if randf() < 0.6 else 2.6
		Audio.sfx_at("kazma_uzak", _face.get_node("Interact_dinle"), -4.5 if _sinav() == 2 else -10.5, randf_range(0.86, 0.89))


func _pick_dur() -> void:
	if is_instance_valid(_pick):
		_al_t = 0.25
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
				hud.set_objective(tr("UI_CH10L_SUPPORT"))      # dikme çakılırken sıradaki iş (küfe) yazıyordu
				_dragan_no += 1      # küreği bırakır
				await _hammer_support(_progress, once)
				player.frozen = false
				_update_objective()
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
					Audio.sfx_at("kazma_uzak", _face.get_node("Interact_dinle"), 0.5, 0.87)
					await _wait(0.42)
				if not _heard:
					_duydu()      # sözün gerisi oyuncu serbestken
			elif _progress >= 3:
				_heard = true
				GameState.flags["ch10l_heard"] = true
				Audio.sfx("kazma_uzak", -14.0, 0.82)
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
		await _wait(Yonerge.sure(hud, key))
		if is_instance_valid(dragan):
			dragan.talking = false
	_konusur = false
	if _progress >= 3 and not _dinle_ac and phase == "free":
		_dinle_ac = true      # "Şimdi sessiz ol": duvar şimdi dinlenir
		if _sus <= 0.0 and not _busy:
			_update_objective()


func _dig() -> void:
	Audio.sfx("kazma", -8.0, 0.86)
	player.shake(0.25)
	_toz(_face.global_position + Vector3(0, 1.1, 0.15), 2.2)      # top top toz öbeği bu yakınlıkta patlamış mısır gibi duruyordu
	if Lagim.acik():
		_kesek(_face.global_position + Vector3(0, 1.3, 0.15))
	_bolum_ac()
	_progress += 1
	_unsupported += 1
	_candle -= 1.5
	var fz := _yuz_z(_progress)
	if not Stage.fast():
		if not _yiginlar.is_empty():
			_yigin_boy(_yiginlar.back(), 1.0)
		_yuz_yik()
		await Handover.wait(self, 0.1)      # kalan kabuk tozun içinde iner
	_yan_iz(_progress - 1)
	_face.position.z = fz
	if _progress < GOAL:
		_manzara_goster(_progress)
	if _unsupported >= 3:
		await _collapse()
		return
	if _kufe_toprak != null and _progress < 3:
		_kufe_dolsun(0.25 + 0.4 * _progress)
	if _progress == 2 and not Stage.fast() and _kufe != null:
		_kufe_doldu()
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
	Audio.sfx("toprak_cok", 0.5)          # tavan çöker (top sesi çalıyordu)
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
	Audio.sfx("toprak_cok", -8.0, 1.14)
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
		await Yonerge.bekle(hud, "D10L_N_DECLARED", "(")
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
	var s: Dictionary = preload("res://scripts/level/ag_kes.gd").sec(g, func(o: Vector3) -> bool: return o.y >= 1.8 and Vector2(o.x - h.x, o.z - h.z).length() <= 0.52, true)
	if s.is_empty():
		return
	g.mesh = s["kalan"]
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


const GOCUK := Vector3(2.9, 1.5, 1.7)      # yığın: oyuncunun kaç m ardında, yarıçapı, boyu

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
		var c := ToprakDok.parca(self, Vector3(rng.randf_range(0.35, 0.8), rng.randf_range(0.3, 0.6), rng.randf_range(0.35, 0.8)), Vector3(x, 2.5, z), rng.randf_range(0.18, 0.42))
		var uzak := Vector2(x, z - pz - GOCUK.x).length() / GOCUK.y      # yığının yüzüne yarı gömülü durur (havada kalıyordu)
		var son := Vector3(x, 0.12 + (GOCUK.z * Moloz._kabarti(uzak, GOCUK.y) if uzak < 1.0 else 0.0), z)
		var ct := create_tween().set_parallel()
		ct.tween_property(c, "global_position", son, rng.randf_range(0.3, 0.75)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(rng.randf_range(0.0, 0.5))
		ct.tween_property(c, "rotation_degrees", Vector3(rng.randf_range(-50, 50), rng.randf_range(-90, 90), rng.randf_range(-50, 50)), 0.8)
	for k in 3:
		Vfx.dust(self, Vector3(rng.randf_range(-0.7, 0.7), 1.3, pz + 2.4 + k * 0.5), 1.0)
	await get_tree().create_timer(0.6, false).timeout
	var d := Moloz.dolgu(self, Vector3(0, 0, pz + GOCUK.x), GOCUK.y, GOCUK.z, Color("866545"), 40, 12)
	(d.get_child(0) as MeshInstance3D).material_override = Lagim.mat_topak(0.22)      # tünelin toprağı (deri gibi parlak kızıl tepeydi)
	d.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(d, "scale", Vector3.ONE, 0.5)
	Audio.sfx("toprak_cok", -2.5, 0.86)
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
	Audio.sfx("toprak_cok", -4.5, 1.10)
	if not Stage.fast():      # yıkılan duvarın topakları ayak dibine dökülür
		for k in 12:
			var c := ToprakDok.parca(self, Vector3(randf_range(0.2, 0.42), randf_range(0.15, 0.3), randf_range(0.2, 0.4)), _face.global_position + Vector3(randf_range(-0.9, 0.9), randf_range(0.4, 2.0), 0.1), randf() * 0.25)
			var ct := create_tween().set_parallel()
			ct.tween_property(c, "global_position", Vector3(signf(c.global_position.x) * randf_range(0.55, 1.1), 0.08, _face.global_position.z + randf_range(-0.3, 1.2)), randf_range(0.35, 0.6)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_toz(_face.global_position + Vector3(0, 1.2, -0.6), 2.6)      # toz duvarın ötesinde (kamerayı kapatıyordu)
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
		Stage.walk_player(player, SOFRA + Vector3(-0.22, 0, 1.08), 0.0, SOFRA + Vector3(-0.2, 0.1, 0.1), 1.2)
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
		Audio.sfx("top_uzak", -12.0, lerpf(1.0, 0.42 + k * 0.03, 0.35))
		player.shake(0.12)
		Vfx.dust(self, Vector3(-0.8 + k * 0.8, 2.3, SOFRA.z), 0.22)


## "(kazmasını indirir)": sözünün başında kazmayı omzundan indirip duvara dayar
func _kazma_iner() -> void:
	await _wait(1.4)
	if not is_instance_valid(dragan):
		return
	dragan.set_activity("")
	Audio.sfx("demir_kucuk", -15.0, 0.96)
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
	if _kufe_is == 2 or _kufe_is == 3 or _pick.global_position.distance_to(player.global_position) > 2.6:
		return      # elleri dolu ya da kazma uzakta, duvara dayalı: yanına gelince alır (_yuk_tut)
	_al_t = 0.4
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
const SOMUN_TUT := {"kase": "-", "kenar": 0.085, "el_alt": 0.05, "alcak": 0.24, "onde": 0.46, "gelis": 0.7}      # iki avuçta somun
const SOFRA_YERI: Array[Vector3] = [Vector3(0.30, 0.12, 0.12), Vector3(0.10, -0.18, 0.09), Vector3(0, -0.02, 0.07), Vector3(-0.42, -0.22, 0.08), Vector3(-0.20, 0.13, 0.13), Vector3(-0.20, 0.29, 0.12)]      # x, z, yarıçap: peynir, zeytin, mum, testi, ekmek
var _sofra_hazir := false
var _somun: Node3D            # ikiye bölünmüş somunun oyuncuya yakın yarısı

func _spread(leb := false) -> void:
	var at := SOFRA + Vector3(0, 0.02, 0)
	if Lagim.acik():
		var bez := Node3D.new()
		var yer := func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 1.15
			var z := (v - 0.5) * 0.85
			var kir := 0.016 + 0.036 * absf(Lagim._g(Vector3(x, 2, z), 7.0))
			for q: Vector3 in SOFRA_YERI:      # eşyanın altında bez basık (mumun tablası, zeytin çanağı kırışığa gömülüyordu)
				kir = lerpf(0.027, kir, smoothstep(q.z, q.z + 0.05, Vector2(x - q.x, z - q.y).length()))
			# Kenarları toprağa iner (oda zemininin yüksekliği: Lagim.oda SOFRA'nın 0,55 m gerisinde kurulu); havada duruyordu
			var yer_y := Lagim.zemin_y(x, z + 0.55, 2.45) - 0.016
			return Vector3(x, lerpf(yer_y, maxf(kir, yer_y), smoothstep(0.0, 0.12, minf(0.575 - absf(x), 0.425 - absf(z)))), z)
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
			Audio.sfx("bez", 0.5, 0.93)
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
		_somun = _parca("yarim_sol")
		var oteki := _parca("yarim")
		if leb or Stage.fast():
			await _koy(dragan, oteki, y + Vector3(-0.17, 0, 0.12))
			await _koy(dragan, _somun, y + Vector3(-0.23, 0, 0.14))
		else:      # "Prim: bir somun ekmek": kuşağından çıkarır, sofraya yürür, ikiye böler, bırakır
			player.frozen = true
			var ek := Node3D.new()
			ek.add_child(oteki)
			ek.add_child(_somun)
			add_child(ek)
			ek.global_transform = player.camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.62, -0.3))
			var el: Node = TepsiTasi.kur(player, ek, SOMUN_TUT)
			var son := Transform3D(Basis(Vector3.UP, 0.12), y + Vector3(-0.20, 0, 0.29))
			await Stage.walk_player(player, SOFRA + Vector3(-0.1, 0, 0.70), 0.0, son.origin + Vector3(0, 0.45, 0), 2.5)
			await _wait(0.35)
			Audio.sfx("yirt", -5.5, 0.87)
			var bol := ek.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for q: Array in [[oteki, 1.0], [_somun, -1.0]]:
				bol.tween_property(q[0], "position:x", 0.032 * float(q[1]), 0.3)
				bol.tween_property(q[0], "rotation:z", -0.16 * float(q[1]), 0.3)
			await _wait(0.6)
			for q: Array in [[oteki, 1.0], [_somun, -1.0]]:
				(q[0] as Node3D).create_tween().tween_property(q[0], "rotation:z", 0.0, 0.7)
			await el.koy(self, son, 0.95, 1.0)
			for n: Node3D in [oteki, _somun]:
				var ng := n.global_transform
				ek.remove_child(n)
				add_child(n)
				n.global_transform = ng
			ek.queue_free()
			player.frozen = false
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
	Flame.mum(self, at + Vector3(0, 0.146, -0.05), 0.055)


## Kişi parçayı elinde getirir, eğilip yerine bırakır
func _koy(kisi: Person, parca: Node3D, yer: Vector3) -> void:
	if Stage.fast():
		add_child(parca)
		parca.global_position = yer
		return
	var olcek := parca.scale
	kisi.hold_item(parca, false, false)
	await _wait(0.45)
	await ElEsya.koy(kisi, Transform3D(Basis(Vector3.UP, 0.4).scaled(olcek), yer), self)
	await _wait(0.3)


## Sofranın parçaları (Lagim.sofra'nın ölçüleriyle), her biri ayrı elde taşınır
const EKMEKLER := {"yarim": ["yarim", 0.72, 0.0], "yarim_sol": ["yarim", 0.72, PI], "ceyrek": ["ceyrek", 0.72, PI], "lokma": ["ceyrek", 0.42, 0.4]}      # Ekmek.kur'un değerleri

static func _parca(ad: String) -> Node3D:
	if EKMEKLER.has(ad):
		return Ekmek.kur(EKMEKLER[ad][0], EKMEKLER[ad][1], EKMEKLER[ad][2])
	var n := Node3D.new()
	var o: RefCounted = Lagim.Ofis.new()
	var d := Transform3D.IDENTITY
	match ad:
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
		for c in _somun.get_children():
			c.queue_free()
		_somun.add_child(_parca("ceyrek"))      # yarının yarısı oyuncunun elinde
	Audio.sfx("yirt", -7.5, 0.90)
	var l := _parca("lokma")
	player.hold_model(l)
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
		for k: Variant in [_kazmacilar[0], dragan, _kazmacilar[1], grant]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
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
	rg.tut_ham(l, false, false)      # kolu aşağıda bu iş sürer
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
					"face": p = tr("UI_PROMPT34O_STRIKE") if _sus <= 0.0 and _kufe_is == 0 else ""
					"destek": p = "[E] " + tr("UI_CH10L_SUPPORT").trim_prefix("🪵 ") if _kufe_is < 2 else ""
					"kufe": p = tr("UI_PROMPT10L_KUFE") if _kufe_is == 1 else ""
					"kanca": p = tr("UI_PROMPT10L_KANCA") if _kufe_is == 2 else ""
					"dinle": p = "" if hud.chain_busy() or _heard or _kufe_is == 2 else "[E] " + tr("UI_CH10L_LISTEN").trim_prefix("👂 ")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase in ["kazma", "sofra"]:
		if id in ["kazma", "ekmek"]:
			phase = "al"
		return
	if phase == "free" and not _busy and id == "kufe" and _kufe_is == 1:
		_kufe_al()
		return
	if phase == "free" and not _busy and id == "kanca" and _kufe_is == 2:
		_kufe_as()
		return
	if _kufe_is == 2:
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
	_manzara_goster(_progress)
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
