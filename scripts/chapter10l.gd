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
var _face: Node3D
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
	sun.light_energy = 3.0
	sun.light_color = Color("fff0d0")
	add_child(sun)
	if Lagim.acik():
		_gizle(self)
		Lagim.kuyu(self)
	else:
		Props.box(self, Vector3(1.2, 4.0, 1.2), Vector3(0, 4.5, 2.0), Color("ffe8b0"), Vector3.ZERO, 0.8)
	# İlk bölüm ve kazı yüzü
	_add_segment(0, true)
	_face = Node3D.new()
	add_child(_face)
	Props.set_pattern(Props.solid(_face, Vector3(2.4, 2.4, 0.4), Vector3(0, 1.2, 0), Color.WHITE), Color("5a4430"), "plaster")
	if Lagim.acik():
		_gizle(_face)
		Lagim.yuz(_face)
	# Kutu duvarın içinden başlar: yüze yarım metre sokulan oyuncu kutunun içinde kalıyor, istem hiç çıkmıyor, kazamıyordu
	Props.interactable(_face, "face", Vector3(2.0, 2.0, 0.8), Vector3(0, 1.1, -0.1))
	_yuz_esyasi()
	_face.position = Vector3(0, 0, -SEG - 0.2)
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
		var d := Person.new({"coat": Color("7a6a58"), "pants": Color("3a3028"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")})
		d.position = ch + Vector3(sx, 0, -1.6)
		add_child(d)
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


## Kazı yüzüyle birlikte ilerleyenler: solda duvara dayalı destek kütükleri (E: tavanı destekle), sağ duvarda dinleme yeri,
## yerde hava bittikçe kısalan mum. Üç iş menüden değil, yerinden yapılır
func _yuz_esyasi() -> void:
	var k := Node3D.new()
	k.name = "Kutukler"
	k.position = Vector3(-0.98, 0.0, 2.5)
	_face.add_child(k)
	for i in 4:
		var z := -0.24 + i * 0.155
		Lagim.kutuk(k, Vector3(0.2 + 0.03 * (i % 2), 0.0, z), Vector3(-0.1, 1.98 - 0.06 * ((i * 3) % 4), z + 0.03), 0.07 + 0.006 * (i % 3), Color("7d5c3a").darkened(0.07 * (i % 3)))
	Props.interactable(k, "destek", Vector3(0.7, 2.0, 0.9), Vector3(0.0, 1.0, 0.0))
	Props.interactable(_face, "dinle", Vector3(0.4, 1.5, 1.0), Vector3(1.1, 1.1, 1.5))
	if not Lagim.acik():
		return
	_mum = Node3D.new()
	_mum.position = Vector3(0.66, 0.02, 1.15)
	_face.add_child(_mum)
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
	_mum_boyu()


func _mum_boyu() -> void:
	if _mum_govde == null:
		return
	var p := clampf(_candle / CANDLE, 0.06, 1.0)
	_mum_govde.scale.y = p
	_mum_alev.position.y = 0.02 + 0.206 * p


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


## "(Dikmeleri çakar)": Dragan dikmenin yanına gider, iki kez vurur; dikmeler yerden kalkıp yerine oturur
## (eskiden tek karede beliriyordu).
func _hammer_support(i: int) -> void:
	var z := -i * SEG - SEG * 0.5
	var spot := _tunnel.global_transform * Vector3(0.75, 0.0, z)
	await Stage.approach(dragan, spot, 0.0, 1.6)
	Stage.face(dragan, _tunnel.global_transform * Vector3(1.05, 1.0, z))
	dragan.give_tool("mallet", {"activity": "hammer"})      # dikmeyi boş elle çakıyordu
	var s := _add_support(i)
	s.scale = Vector3(1, 0.05, 1)
	var tw := create_tween()
	tw.tween_property(s, "scale", Vector3.ONE, 0.05 if Stage.fast() else 0.9).set_trans(Tween.TRANS_BACK)
	for k in 2:
		await Handover.wait(self, 0.45)
		Audio.sfx("kick_metal", -10.0, 0.7 + k * 0.1)
		Vfx.dust(self, _tunnel.global_transform * Vector3(0.0, 2.2, z), 0.2)
		await Handover.wait(self, 0.25)
	dragan.set_activity("")


func _process(delta: float) -> void:
	_kaz_basili(delta)
	if Lagim.acik():
		Lagim.titret(self)
	if _lamp and player:
		_lamp.global_position = player.global_position + Vector3(0.3, 1.5, -0.4)
		_lamp.light_energy = 0.06 if _sondu else 0.5 + 1.2 * clampf(_candle / CANDLE, 0.0, 1.0) + sin(Time.get_ticks_msec() * 0.02) * 0.08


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
		# Dragan kazmayı uzatır, oyuncu alır; son söz yüze yürürken söylenir (yarım dakika kuyunun dibinde kilitliydi)
		phase = "kazma"
		var kn := Props.interactable(dragan, "kazma", Vector3(1.0, 2.0, 1.0), Vector3(0, 1.0, 0))
		hud.set_objective(tr("UI_OBJ10L_KAZMA"), dragan, 1.2)
		player.frozen = false
		hud.soz_akisi([["SPK_TOLGA", "D10L_T_02"], ["SPK_MINER", "D10L_D_03"]], {"is": true})
		while phase == "kazma":
			await get_tree().process_frame
		kn.queue_free()
		hud.set_objective("")
		hud.set_prompt("")
		player.hand_gesture("reach")
		dragan.set_activity("")
		_give_pick()          # Dragan'ın kazması Tolga'nın elinde (boş elle kazılıyordu)
		Audio.sfx("cloth", -14.0, 1.2)
		phase = "free"
		_update_objective()
		# "is": E kazıdır, sözü geçmez; konuşma sürerken de kazılır
		hud.chain_done.connect(func():      # söz bitince "dinle" istemi de açılır
			if phase == "free" and not _busy:
				_on_focus(player.focus_id))
		hud.soz_akisi([["SPK_TOLGA", "D10L_T_04"], ["SPK_MINER", "D10L_D_05"]], {"is": true})
		_dragan_gelir(_face.position.z + 2.8)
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
		sec.append([_face.get_node("Kutukler"), tr("UI_CH10L_SUPPORT")])
	if not _heard:
		sec.append([_face.get_node("Interact_dinle"), tr("UI_CH10L_DINLE")])
	hud.set_objective(line, _face.get_node("Kutukler") if kritik else _face, 1.1, sec, tr("UI_CH10L_SUPPORT") if kritik else tr("UI_CH10L_DIG"))
	_mum_goster()
	_mum_boyu()


## Mum (hava) çubuğu: doluyken dolu, azaldıkça boşalır (ters doluyordu)
func _mum_goster() -> void:
	hud.set_chase(tr("UI_CH10L_CANDLE"), clampf(_candle / CANDLE, 0.0, 1.0), false)


func _dragan_gelir(z: float) -> void:
	# Dragan kazıyla birlikte ilerler, yüzün iki adım gerisinde duvar dibinde durur (yürürken önüne bakar)
	dragan.look_target = null
	if Stage.fast():
		dragan.position = Vector3(0.8, 0, z)
	else:
		await Stage.approach(dragan, to_global(Vector3(0.8, 0, z)), 0.0, 1.5)
	if is_instance_valid(dragan) and _outcome == "" and phase == "free":
		dragan.look_target = player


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
		var once := _sal if _kazi > 0.0 else 0.0
		_sal = once + delta
		_kazi += delta * (0.4 if hud.chain_busy() else 1.0)      # ilk vuruşlar ağır: Dragan "kazı yüzüne git" derken dört metre açılmasın
		player.shake(0.05)
		if is_instance_valid(_pick):
			_pick.rotation.x = 0.35 - 1.05 * absf(sin(_sal * PI / 0.47))
		if once == 0.0 or fmod(_sal, 0.47) < fmod(once, 0.47):
			Audio.sfx("pick_tap", -6.0, randf_range(0.85, 1.05))
			Lagim.kesek(self, _face.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(1.0, 1.6), 0.15), 4)
			Vfx.dust(self, _face.global_position + Vector3(0, 1.2, 0.2), 0.18)
		hud.set_chase(tr("UI_CH21O_DIG"), _kazi / DIG_TIME, false, false)
		if _kazi >= DIG_TIME:
			_kazi = 0.0
			_pick_dur()
			_work(0)
	elif _kazi > 0.0:
		_kazi = maxf(0.0, _kazi - delta * 1.5)
		if _kazi <= 0.0:
			_pick_dur()
			if not _busy:
				_mum_goster()


## Surların altında (son üç kazı) karşı taraf da kazıyor: tıkırtı gelince kazma susmalı. Vurmayı sürdüren sarsıntıyla tavandan
## toprak döker, mum hava yitirir; her kazıda bekleyiş uzar
var _sal := 0.0
var _sus := 0.0
var _sus_no := -1
var _sus_vurus := 0.0
var _sus_tik := 0.0

func _karsi_ses() -> void:
	_sus_no = _progress
	_sus = [2.0, 2.6, 3.4][clampi(_progress - 3, 0, 2)]
	_sus_vurus = 0.0
	_sus_tik = 0.0
	_pick_dur()
	hud.set_objective(tr("UI_OBJ10L_SUS"))
	dragan.look_target = _face


func _sus_bekle(delta: float) -> void:
	_sus -= delta
	_sus_tik -= delta
	if _sus_tik <= 0.0:
		_sus_tik = 0.42
		Audio.sfx("pick_tap", -15.0, randf_range(0.6, 0.68))
	if Input.is_action_pressed("interact") and player.focus_id == "face" and _sus_vurus >= 0.0:
		_sus_vurus += delta
		if _sus_vurus > 0.7:
			_sus_vurus = -1.0      # bir kez
			_candle -= 0.5
			_mum_boyu()
			player.shake(0.3)
			Audio.sfx("cave_in", -12.0, 1.4)
			Vfx.dust(self, _face.global_position + Vector3(0, 2.0, 0.7), 0.35)
			if Lagim.acik():
				Lagim.kesek(self, _face.global_position + Vector3(0.2, 1.9, 0.6), 7)
	if _sus <= 0.0:
		_sus = 0.0
		dragan.look_target = player
		_update_objective()


func _pick_dur() -> void:
	if is_instance_valid(_pick):
		create_tween().tween_property(_pick, "rotation:x", 0.3, 0.2)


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
				_unsupported = 0
				_candle -= 0.5
				_update_objective()
				if not Stage.fast():
					Stage.hammer_swings(player, 3)      # öbür dikmeyi Tolga çakar
				await _hammer_support(_progress)
				await _kisa("D10L_D_SUPPORT" if "tape" in GameState.bag else "D10L_D_SUPPORT_PLAIN")   # bant çantada yoksa bant şakası yok
				_dragan_gelir(_face.position.z + 2.8)
		2:
			player.frozen = true
			_candle -= 0.5
			player.face(_face.global_position + Vector3(1.25, 1.0, 1.5))
			player.duck(0.8, 2.0)            # çömelir, kulağını toprağa dayar
			player.hand_gesture("ear")
			await _t("D10L_T_LISTEN")
			if _progress >= 3:
				_heard = true
				GameState.flags["ch10l_heard"] = true
				Audio.sfx("kick_metal", -20.0, 0.5)
				await _t("D10L_T_HEARD")
				await _dr("D10L_D_HEARD")
			else:
				await _dr("D10L_D_SILENT")
		_:
			await _dig()
	if _outcome == "" and _candle <= 0.0:
		await _candle_out()
	if _outcome == "":
		_update_objective()
		player.frozen = false
	_busy = false
	if phase == "free" and not player.frozen:
		player.odak_yenile()      # açılan toprağı izleyen oyuncunun odağı hiç değişmiyordu: "Kaz" yazısı bir daha gelmiyordu


## Dragan'ın iş başı sözü: oyuncu beklemeden sürdürür (testte sırayla)
func _kisa(key: String) -> void:
	if GameState.autotest:
		await _dr(key)
	else:
		hud.bark("SPK_MINER", key, 5.0, true)
		dragan.talking = true
		get_tree().create_timer(2.6, false).timeout.connect(func(): dragan.talking = false)


func _dig() -> void:
	Audio.sfx("kick_metal", -8.0, 0.6)
	player.shake(0.25)
	Vfx.dust(self, _face.global_position + Vector3(0, 1.2, 0.2), 0.5)
	if Lagim.acik():
		Lagim.kesek(self, _face.global_position + Vector3(0, 1.3, 0.15))
	_add_segment(_progress + 1, false)
	_progress += 1
	_unsupported += 1
	_candle -= 1.5
	# Toprak geri çekilir (iki metre tek karede sıçrıyordu)
	var fz := -(_progress + 1) * SEG - 0.2
	if Stage.fast():
		_face.position.z = fz
	else:
		var ft := create_tween()
		ft.tween_property(_face, "position:z", fz, 0.8).set_trans(Tween.TRANS_SINE)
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
	Vfx.dust(self, player.global_position + Vector3(0, 2.0, -1.6), 0.6)     # kameranın dibinde kocaman toz topları olmasın
	player.face(player.global_position + Vector3(0, 1.4, 4.0))      # çöken yan: Dragan'ın ardında kapanan dönüş yolu
	await _gocuk()
	hud.set_objective("")       # çöküşten sonra "kaz" hedefi kalmıyordu
	_drop_pick()
	# Tam karartma yerine toz perdesi: kazılan delikten bir ışık hüzmesi ve eğilen Nihat görünür
	await hud.fade_to(0.45, 0.3)
	hud.set_chase("", 0.0)
	# "Toz. Karanlık. Sonra sadece kendi nefesi": Nihat inmeden önce söylenir (Nihat karşısında dikilirken söyleniyordu)
	await _t("D10L_T_COLLAPSE")
	await _wait(0.8)
	var hole := player.global_position + Vector3(0.0, 0.0, -0.6)
	var shaft := OmniLight3D.new()
	shaft.light_color = Color("ffe0a0")
	shaft.light_energy = 3.0
	shaft.omni_range = 6.0
	shaft.position = hole + Vector3(0.0, 2.4, 0.0)
	add_child(shaft)
	var nihat_m := Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true})
	nihat_m.position = hole + Vector3(0.0, 2.6, -1.2)
	nihat_m.look_target = player
	add_child(nihat_m)
	# Yukarıdan kazma sesi, delikten toprak dökülür, Nihat ışık hüzmesinden aşağı iner (önünde beliriyordu)
	for k in 3:
		Audio.sfx("pick_tap", -8.0, 0.9 + k * 0.08)
		Vfx.dust(self, hole + Vector3(0.0, 2.3, -1.2), 0.3)
		await Handover.wait(self, 0.4)
	player.face(hole + Vector3(0, 1.7, -1.2))
	if Lagim.acik():
		Lagim._huzme(self, hole + Vector3(0, 2.5, -1.2), 0.34, 0.72, 2.45, Color("ffe6b8"))
		for k in 9:      # deliğin kırık ağzı
			var a := TAU * k / 9.0
			Lagim.topak(self, Vector3(0.24, 0.2, 0.24), hole + Vector3(cos(a) * 0.46, 2.42, -1.2 + sin(a) * 0.46), 0.3)
	var tw := create_tween()
	tw.tween_property(nihat_m, "position", hole + Vector3(0.0, 0.0, -1.2), 0.05 if Stage.fast() else 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Audio.sfx("land_thud", -8.0)
	Vfx.dust(self, hole + Vector3(0.0, 0.1, -1.2), 0.35)
	nihat_m.hold_item(Handover.form_model(), true, false)      # "Toprak altında kalma formu. Üç nüsha."
	await hud.say("SPK_NIHAT", "D10L_N_DIG_1")
	await _t("D10L_T_COLLAPSE_2B")     # Nihat kendini tanıtmadı (adı Bölüm 11'de)
	await hud.say("SPK_NIHAT", "D10L_N_DIG_2")
	# Beyan ve çıkarılış (bölüm "Beyan edin"de bitiyordu; 11'de "sizi ben çıkardım" deniyordu ama görülmüyordu)
	await _t("D10L_T_DECLARE")
	await hud.say("SPK_NIHAT", "D10L_N_DECLARED")
	shaft.light_energy = 6.0              # delik açılır: ışık büyür, kararma bölüm sonunda
	GameState.paradox += 20
	GameState.flags["buried"] = true
	_outcome = "10L.3"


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
		var c := Lagim.topak(self, Vector3(rng.randf_range(0.35, 0.8), rng.randf_range(0.3, 0.6), rng.randf_range(0.35, 0.8)), Vector3(x, 2.5, z), rng.randf_range(0.0, 0.3))
		var son := Vector3(x, rng.randf_range(0.1, 1.9) if k < 19 else 0.12, z)
		var ct := create_tween().set_parallel()
		ct.tween_property(c, "global_position", son, rng.randf_range(0.3, 0.75)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(rng.randf_range(0.0, 0.5))
		ct.tween_property(c, "rotation_degrees", Vector3(rng.randf_range(-50, 50), rng.randf_range(-90, 90), rng.randf_range(-50, 50)), 0.8)
	for k in 3:
		Vfx.dust(self, Vector3(rng.randf_range(-0.7, 0.7), 1.3, pz + 2.4 + k * 0.5), 1.0)
	await get_tree().create_timer(0.6, false).timeout
	var d := Moloz.dolgu(self, Vector3(0, 0, pz + 2.9), 1.5, 1.7, Color("866545"), 40, 12)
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
	dragan.give_tool("pickaxe", {"activity": "carry"})      # "(kazmasını indirir)"
	# Herkes sofranın başına gelir: Grant karşıya, kazmacıları bir adım arkasına (dördü de 3 m ötede ayakta duruyordu)
	var oz := -SEG * GOAL
	Stage.approach(grant, Vector3(-1.0, 0, oz - 2.5), 0.0, 1.3)
	for i in _kazmacilar.size():
		Stage.approach(_kazmacilar[i], Vector3([-0.35, 0.75][i % 2], 0, oz - 3.3), 0.0, 1.2)
	await Stage.approach(dragan, dragan.get_parent().to_global(Vector3(1.3, 0, oz - 2.3)), 0.0, 1.6)
	await Stage.settle(grant)
	dragan.look_target = grant
	grant.look_target = dragan
	for p in _kazmacilar:
		p.look_target = dragan
	_spread()
	player.face(Vector3(0, 0.6, oz - 1.5))
	await _dr("D10L_D_TRUCE_LEB" if GameState.flags.get("tunnel_leblebi", false) else "D10L_D_TRUCE")      # ekmek sorusu yalnız poliçe yolunda
	dragan.set_activity("sit_ground")
	Audio.sfx("cloth", -12.0, 0.9)
	await _g("D10L_G_TRUCE")
	grant.set_activity("sit_ground")
	_kazmacilar[0].set_activity("sit_ground")
	if not GameState.autotest:
		# Oyuncu da sofraya oturur: bir parça ekmek alır
		phase = "sofra"
		Props.interactable(self, "ekmek", Vector3(1.3, 0.7, 1.1), Vector3(0, 0.3, oz - 1.5))
		hud.set_objective(tr("UI_OBJ10L_EKMEK"), Vector3(-0.25, 0.1, oz - 1.4), 0.3)
		player.frozen = false
		while phase == "sofra":
			await get_tree().process_frame
		player.frozen = true
		hud.set_objective("")
		hud.set_prompt("")
		player.hand_gesture("reach")
		await _wait(0.5)
		player.duck(0.75, 9.0)
		player.face(Vector3(0, 0.9, oz - 2.6))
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
		Vfx.dust(self, Vector3(-0.8 + k * 0.8, 2.3, -SEG * GOAL - 2.0), 0.22)


## Kazma: Dragan'ın verdiği, Tolga'nın sağ elinde; kazınca savrulur.
func _give_pick() -> void:
	if Handover.instant():
		return
	_pick = Node3D.new()
	Props.cyl(_pick, 0.018, 0.55, Vector3(0, 0.0, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	Props.box(_pick, Vector3(0.32, 0.04, 0.05), Vector3(0, 0.27, 0), Color("5a5a60"), Vector3(0, 0, 8))
	EsyaModel.k38(_pick, "esya_kazma", {"ana": "y", "k": Vector3(0, 1, 0), "y": "merkez"})
	Props.strip_outlines(_pick)
	player.hold_model(_pick)
	_pick.position = Vector3(0.22, -0.32, -0.5)
	_pick.rotation = Vector3(0.3, 0, -0.35)


func _drop_pick() -> void:
	if is_instance_valid(_pick):
		_pick.queue_free()


## Tünel Sulhu sofrası: yere serilmiş bez, ekmek, peynir, zeytin, ortada mum (replik ve kart bunları anıyor).
func _spread() -> void:
	var at := Vector3(0.0, 0.02, -SEG * GOAL - 1.5)
	if Lagim.acik():
		var k := Node3D.new()
		k.position = at
		add_child(k)
		Lagim.sofra(k, Vector3.ZERO)
		if not Stage.fast():      # bez yayılır (sofra tek karede beliriyordu)
			Audio.sfx("cloth", -8.0, 0.8)
			k.scale = Vector3(0.1, 1.0, 0.1)
			create_tween().tween_property(k, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		return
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
					"face": p = tr("UI_PROMPT21O_DIG")
					"destek": p = "[E] " + tr("UI_CH10L_SUPPORT").trim_prefix("🪵 ")
					"dinle": p = "" if hud.chain_busy() else "[E] " + tr("UI_CH10L_LISTEN").trim_prefix("👂 ")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase in ["kazma", "sofra"]:
		if id in ["kazma", "ekmek"]:
			phase = "al"
		return
	if phase == "free" and not _busy and (id == "destek" or (id == "dinle" and not hud.chain_busy())):      # tavan söz beklemez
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
	_face.position.z = -(_progress + 1) * SEG - 0.2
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
