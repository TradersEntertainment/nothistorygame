extends Node3D
## Bölüm 5 — Garajda Gece (Hikmet · 2026, pazar gecesi 04:00). CHAPTERS Bölüm 5.
##
## Oyuncu Hikmet'i ilk kez oynar. Garajın önünde Zaman Bürosu'nun gri minibüsü bekler,
## tavandaki projektörünün ışığı garajın içinde gezinir (ışığa yakalanırsan minibüsün
## hoparlörü konuşur). Bölüm 3'e göre:
##   makine serbest  → sök, üç parçayı bodrum kapağına taşı (5.1)
##   mühürlü         → önce mührü koli bandıyla aş, sonra aynısı (5.1)
##   el konulmuş     → yedek Telsiz-Kumanda'yı bul (hep son bakılan yerde) (5.2)
## Sonra ⏱ telsiz frekansı (Tolga'ya ulaş), bölümün tek ciddi anı (1977 itirafı, üç saniye
## sessizlik, Tolga'nın kazara gelen sesi) ve kartvizit varsa Nihat'ı arama (5.3).
## Frekans bulunamazsa 5.4 (Telsiz Bağı −2).
##   --autotest[=call|confiscated|sealed|noradio]   (varsayılan: 5.1)

const Esya := preload("res://scripts/level/buro_esya.gd")
const TUNE_TIME := 20.0   # +5 sn: frekans ayarı zor
const BEAM_ANGLE := 12.5      # eskiden 16: garajın yarısını tarıyordu, ışıktan kaçmak çok zordu
const SEEN_TIME := 0.9        # ışıkta bu kadar kalınca yakalanır (anında değil)
const PART_NAMES := {"part:ring": "UI_PART_RING", "part:panel": "UI_PART_PANEL", "part:antenna": "UI_PART_ANTENNA"}
const SPOTS := ["spot:tin", "spot:calendar", "spot:tv", "spot:slipper"]

var garage: Garage
var player: Player
var hud: Hud
var phase := "intro"
var machine := "free"          # free, sealed, confiscated
var _outcome := ""
var _busy := false
var _done: Dictionary = {}
var _carrying := ""
var _hidden_parts := 0
var _searched: Array = []
var _parts: Dictionary = {}
var _hatch: Node3D
var _rug: Node3D
var _beam: SpotLight3D
var _van_light: SpotLight3D
var _sokak: Node3D              # yağmurlu sokak (yalnız açılıştaki dış kare)
const VAN := Vector3(-0.85, -0.185, 6.3)
var _beam_on := true
var _t := 0.0
var _caught_cd := 0.0
var _suspicion := 0
var _tuned := false
var _called := false
var _tuner: RadioTuner


func _ready() -> void:
	GameState.snapshot(5)
	machine = GameState.flags.get("machine", "free")
	match GameState.autotest_variant:
		"confiscated":
			machine = "confiscated"
		"sealed":
			machine = "sealed"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.hand_style = "hikmet"
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_signal(GameState.telsiz_bag)
	hud.set_fez(false)
	hud.set_cinematic(true)
	garage = Garage.new()
	add_child(garage)
	_setup_garage()
	_build_outside()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _process(delta: float) -> void:
	_t += delta
	# Projektör: minibüsten garajın içine, soldan sağa gezinir
	if _beam:
		_beam.visible = _beam_on
		_beam.position.x = sin(_t * 0.42) * 3.3
		_van_light.rotation.y = sin(_t * 0.42) * 0.35
		if _projektor:
			_projektor.rotation.y = PI / 2.0 + sin(_t * 0.42) * 0.35      # tavandaki kafa ışığıyla birlikte döner
		if _serit:      # kepengin altından yere sızan ışık: yakalayan alanın kendisi (kapak tarafında ışık hiç görünmüyordu)
			_serit.visible = _beam_on
			_serit.position.x = _beam.position.x
	_caught_cd = maxf(0.0, _caught_cd - delta)
	if phase in ["protect", "to_radio"] and not _busy:
		_check_beam()
	elif _light_t > 0.0:      # iş başlayınca ışık göstergesi ve kovalama müziği takılı kalmasın
		_light_t = 0.0
		hud.set_chase("", 0.0)
	if _sokuyor:
		_sokum_adim(delta)
	if machine == "confiscated" and phase == "protect" and not _done.has("protect"):
		_bip(delta)
	if phase == "tune":
		_tune_step(delta)


# ================================================================ sahne

func _setup_garage() -> void:
	garage.spin = 0.0
	garage.machine_light.light_energy = 0.3
	garage.panel_screen.text = "14:53"
	if GameState.flags.get("panel_cracked", false):
		garage.panel_screen.modulate = Color("ff5a4a")
	# Tolga'nın götürdüğü eşyalar yok; kalanlar etkileşimsiz
	garage.gidenler_rafta_yok()
	var m := garage.get_node("Zamanator") as Node3D
	if machine == "confiscated":
		m.visible = false
		_no_collide(m)      # görünmeyen makinenin sütunları görünmez duvar olmasın
		garage.panel_node.visible = false
		_no_collide(garage.panel_node)      # gizli panelin yerinde görünmez duvar kalıyordu
		garage.machine_light.visible = false      # gücünü garaj her karede yeniden yazıyor
		# Makinenin yerinde tozlu bir çember ve bir "EL KONULDU" etiketi
		Props.ring(garage, 0.95, 1.0, Garage.PLATFORM_POS + Vector3(0, 0.01, 0), Color("6a6e76"))
		Props.label(garage, tr("UI_CH3_TAG_CONFISCATED"), Garage.PLATFORM_POS + Vector3(0, 0.02, 0), 36, Color("ff5a4a"), Vector3(-90, 0, 0), 1.6)
	else:
		if machine == "sealed":
			for a in [-35.0, 35.0]:
				var band := Props.box(m, Vector3(2.3, 0.14, 0.02), Vector3(0, 1.25, 1.13), Color("c8323a"), Vector3(0, 0, a))
				band.name = "Seal"
		_makine_kutu = Props.interactable(garage, "machine", Vector3(2.0, 2.4, 2.0), Garage.PLATFORM_POS + Vector3(0, 1.2, 0))
	# Bodrum kapağı ve üstündeki kilim
	_hatch = Node3D.new()
	_hatch.position = Vector3(-2.1, 0.0, 2.0)
	garage.add_child(_hatch)
	if Esya.acik():
		_kanat = Node3D.new()
		_hatch.add_child(_kanat)
		Esya.bodrum_kapagi(_hatch, _kanat)
	else:
		Props.box(_hatch, Vector3(1.0, 0.02, 0.8), Vector3(0, 0.01, 0), Color("1a1a1e"))
		Props.box(_hatch, Vector3(1.1, 0.03, 0.08), Vector3(0, 0.015, -0.42), Garage.C_WOOD_DARK)
		Props.box(_hatch, Vector3(1.1, 0.03, 0.08), Vector3(0, 0.015, 0.42), Garage.C_WOOD_DARK)
		Props.ring(_hatch, 0.04, 0.07, Vector3(0.35, 0.03, 0), Color("8d949e"))
	_rug = Node3D.new()
	_rug.position = _hatch.position + Vector3(0, 0.02, 0)
	garage.add_child(_rug)
	if Esya.acik():
		Esya.kilim(_rug, 1.62, 1.10)
	else:
		Props.box(_rug, Vector3(1.3, 0.02, 1.0), Vector3.ZERO, Color("8a2b22"))
		Props.box(_rug, Vector3(1.1, 0.02, 0.8), Vector3(0, 0.004, 0), Color("c98a3a"))     # katlar üst üste titreşmesin
		Props.box(_rug, Vector3(0.9, 0.02, 0.6), Vector3(0, 0.008, 0), Color("8a2b22"))
	# Tezgâhta telsiz (Tolga'nınkinin eşi) ve kurabiye kutusu
	var radio := Node3D.new()
	_telsiz_n = radio
	radio.position = Vector3(-3.35, 0.9, -0.35)
	radio.rotation_degrees.y = 90
	garage.add_child(radio)
	if Esya.acik():
		Esya.telsiz(radio)
	else:
		Props.box(radio, Vector3(0.12, 0.2, 0.06), Vector3(0, 0.1, 0), Color("7d8794"))
		Props.cyl(radio, 0.008, 0.2, Vector3(0.04, 0.3, 0), Color("2b2f3a"), Vector3.ZERO, 4)
		Props.box(radio, Vector3(0.05, 0.04, 0.005), Vector3(0, 0.15, 0.031), Color("6ff2c8"), Vector3.ZERO, 1.2)
	Props.interactable(garage, "radio_set", Vector3(0.6, 0.6, 0.8), Vector3(-3.35, 1.1, -0.35))
	# Sabit hat: Hikmet Nihat'ı bununla arar (elinde Tolga'nın cep telefonu duruyordu; o telefon 1453'te)
	_telefon = Node3D.new()
	_telefon.position = TELEFON
	garage.add_child(_telefon)
	HardwareStore.kirmizi_telefon(_telefon)
	if machine == "confiscated":
		if Esya.acik():
			Esya.kurabiye(garage, Vector3(-3.4, 0.90, 0.5))
		else:
			Props.cyl(garage, 0.12, 0.1, Vector3(-3.4, 0.95, 0.5), Color("2f5fa8"), Vector3.ZERO, 12)
			Props.cyl(garage, 0.125, 0.02, Vector3(-3.4, 1.01, 0.5), Color("c49a45"), Vector3.ZERO, 12)
		Props.interactable(garage, "spot:tin", Vector3(0.4, 0.4, 0.4), Vector3(-3.4, 1.0, 0.5))
		Props.interactable(garage, "spot:calendar", Vector3(0.3, 0.8, 0.7), Vector3(-3.85, 1.75, 2.2))
		Props.interactable(garage, "spot:tv", Vector3(0.6, 0.5, 0.6), Vector3(3.6, 2.29, -1.0))
		if Esya.acik():
			Esya.terlik(garage, Vector3(-1.75, 0.005, -0.4), 30.0)
		else:
			Props.box(garage, Vector3(0.12, 0.05, 0.26), Vector3(-1.75, 0.03, -0.4), Color("6b4a3a"), Vector3(0, 30, 0))
		Props.interactable(garage, "spot:slipper", Vector3(0.4, 0.3, 0.4), Vector3(-1.75, 0.1, -0.4))
	# Eski radyo (rafta): dünya değişiyor
	Props.interactable(garage, "radio_old", Vector3(0.5, 0.4, 0.6), Vector3(3.6, 2.19, 0.8))


## Garajın dışı: sokak, karşı evler, sokak lambası ve Büro'nun gri minibüsü.
func _build_outside() -> void:
	var out := Node3D.new()
	add_child(out)
	var z0 := Garage.D / 2.0 + 0.2
	# ASCI 44: garajın önünde artık ıslak, yağmurlu gerçek sokak var (Garage._build_outside); buradaki kutu sokak onun üstünü
	# örtüyordu. Yalnız CEVRE3D=0'da kurulur.
	var yeni := preload("res://scripts/level/garaj_model.gd").ACIK
	if yeni:
		var S := load("res://scripts/level/sokak_model.gd")
		_sokak = Node3D.new()
		_sokak.name = "Sokak5"
		add_child(_sokak)
		var kok: Node3D = S.kur(_sokak, {"kepenk": true, "gok": true, "x": 64.0, "oto": Vector4(VAN.x, VAN.z, 2.5, 0.92)})
		S.yagmur(_sokak, kok, Vector3(0, 7.5, 10.4), Vector3(14, 0.8, 6.9), 540)
		S.yagmur_isikli(_sokak)
		S.haleler(_sokak, kok)
		S._golge(_sokak)
		(_sokak.get_child(-1) as Node3D).transform = Transform3D(Basis.from_scale(Vector3(1.22, 1, 1.12)), VAN + Vector3(0, 0.02, 0))
		# Sokağın ışığı pişmiş: minibüse vuran lamba ve gök ışığı ayrıca
		for q: Array in [[Vector3(-4.6, 4.4, 7.4), Color("ffb060"), 3.2, 9.0], [Vector3(2.5, 3.2, 11.5), Color("9fb0d8"), 1.6, 9.0], [Vector3(3.6, 1.8, 7.6), Color("ffd9a0"), 0.7, 5.0]]:
			var l := OmniLight3D.new()
			l.position = q[0]
			l.light_color = q[1]
			l.light_energy = q[2]
			l.omni_range = q[3]
			l.light_specular = 0.0      # ıslak yolda keskin beyaz leke bırakıyordu
			_sokak.add_child(l)
	else:
		_eski_sokak(out, z0)
	# Minibüs. G26b (DÜZELTME 22): Bölüm 8'deki modelli minibüsün aynısı (HardwareStore.build_van; kutu minibüs yerine)
	var van := Vector3(1.8, 0, z0 + 6.5) if not yeni else VAN      # yeni sokakta kepengin önündeki boş park yeri
	var arac := HardwareStore.build_van(out, van, 90.0)
	_projektor = arac.get_node_or_null("Projektor") as Node3D
	_van_light = SpotLight3D.new()
	_van_light.position = van + Vector3(0, 2.3, -0.7)
	if _projektor:      # ışık tavandaki projektörün camından çıkar
		_van_light.position = arac.transform * (_projektor.position + Vector3(0.22, 0.24, 0))
	_van_light.rotation_degrees = Vector3(-8, 0, 0)
	# ASCI 44: dar ve çok güçlü ışık kepenkte keskin beyaz bir top gibi duruyordu; yumuşak kenarlı, geniş
	_van_light.spot_angle = 24.0
	_van_light.spot_angle_attenuation = 1.8
	_van_light.spot_attenuation = 0.8
	_van_light.spot_range = 14.0
	_van_light.light_energy = 2.4
	_van_light.light_color = Color("dfe8ff")
	out.add_child(_van_light)
	# Garajın içine düşen projektör ışığı (gölgesiz: kapıdan "sızar")
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0, 1.9, Garage.D / 2.0 + 0.5)
	_beam.rotation_degrees = Vector3(-12, 0, 0)
	_beam.spot_angle = BEAM_ANGLE
	_beam.spot_range = 9.0
	_beam.light_energy = 5.0
	_beam.light_color = Color("dfe8ff")
	_beam.shadow_enabled = false
	add_child(_beam)
	_serit_kur()


## Kepengin altından sızıp yere yayılan ışık. Eni _in_beam ile aynı: oyuncu ışığın nerede olduğunu yerde görür, kapağa giderken bile.
func _serit_kur() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var kes := func(i: int) -> Array:
		var k := float(i) / n
		var dz := lerpf(0.55, 6.4, k)
		var yari := dz * tan(deg_to_rad(BEAM_ANGLE)) + 0.25
		return [Vector3(-yari, 0, 3.5 - dz), Vector3(yari, 0, 3.5 - dz), k]
	for i in n:
		var a: Array = kes.call(i)
		var b: Array = kes.call(i + 1)
		for v: Array in [[a[0], 0.0, a[2]], [b[0], 0.0, b[2]], [b[1], 1.0, b[2]], [a[0], 0.0, a[2]], [b[1], 1.0, b[2]], [a[1], 1.0, a[2]]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float kenar = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	float boy = mix(1.0, 0.28, UV.y) * smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.03, UV.y);
	ALBEDO = vec3(0.62, 0.72, 0.95) * 0.34;
	ALPHA = kenar * boy;
}"""
	var mt := ShaderMaterial.new()
	mt.shader = sh
	_serit = MeshInstance3D.new()
	_serit.name = "IsikSeridi"
	_serit.mesh = st.commit()
	_serit.material_override = mt
	_serit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_serit.position = Vector3(0, 0.045, 0)
	add_child(_serit)


func _eski_sokak(out: Node3D, z0: float) -> void:
	Props.solid(out, Vector3(90, 0.2, 40), Vector3(0, -0.115, z0 + 15.0), Color("2a2c30"))   # garaj zemininin 1,5 cm altında
	Props.box(out, Vector3(90, 0.12, 2.0), Vector3(0, 0.06, z0 + 1.0), Color("5a5c60"))
	# Garajın dış cephesi ve dışarıdan kepenk
	Props.box(out, Vector3(Garage.W + 0.6, Garage.H + 0.6, 0.1), Vector3(0, (Garage.H + 0.6) / 2.0, z0), Color("8a8478"))
	for i in 7:
		Props.box(out, Vector3(4.4, 0.33, 0.05), Vector3(0, 0.2 + i * 0.36, z0 + 0.08), Color("9aa2ac") if i % 2 == 0 else Color("8d959f"))
	Props.box(out, Vector3(2.2, 0.35, 0.05), Vector3(2.2, Garage.H + 0.1, z0 + 0.08), Color("20252e"))
	Props.label(out, "HİKMET TAMİR", Vector3(2.2, Garage.H + 0.1, z0 + 0.12), 40, Color("ffc98a"), Vector3.ZERO, 2.0)
	# Garaj Hikmet'in apartmanının zemin katında; iki yanda bitişik apartmanlar ve dükkânlar
	Street2026.build(out, z0)
	# Karşı evler: ışığı yanan tek tük pencereler
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	for i in 6:
		var x := -15.0 + i * 6.0
		var h := rng.randf_range(5.0, 9.0)
		Props.box(out, Vector3(5.4, h, 5.0), Vector3(x, h / 2.0, z0 + 17.0), Color("3a3834"))
		for k in 4:
			var lit := rng.randf() < 0.3
			var win := Props.box(out, Vector3(0.8, 0.9, 0.05), Vector3(x - 1.3 + (k % 2) * 2.6, 1.8 + (k / 2) * 2.6, z0 + 14.47), Color("ffd08a") if lit else Color("1a1e28"), Vector3.ZERO, 1.2 if lit else 0.0)
			win.material_override = Props.mat(Color("ffd08a") if lit else Color("1a1e28"), 1.2 if lit else 0.0, false, "", false)
	# Sokak lambası. G26b: gerçek ölçüde prosedürel 2026 lambası (6,5 m konik çelik direk, kavisli kol; Street2026); ışık
	# lamba başında
	var lb := Street2026.sokak_lambasi(out, Vector3(-5.0, 0, z0 + 2.2), 90.0)
	var sl := OmniLight3D.new()
	sl.position = lb
	sl.light_color = Color("ffb870")
	sl.light_energy = 2.0
	sl.omni_range = 9.0
	out.add_child(sl)
	# Ay ışığı gibi soğuk bir dolgu ışığı (sokağı ve minibüsün yan yüzünü aydınlatır)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.0, 4.0, z0 + 12.0)
	fill.light_color = Color("9fb4ff")
	fill.light_energy = 1.6
	fill.omni_range = 14.0
	out.add_child(fill)


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH5_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH5_SUB"), 20, Color(1, 1, 1, 0.7)]], 1.8)
	hud.clear_card()
	# Dışarıdan: minibüs
	player.gravity_on = false
	player.global_position = Vector3(-3.0, 0.2, Garage.D / 2.0 + 13.5)
	player.face(Vector3(0.6, 1.4, Garage.D / 2.0 + 5.5))
	await hud.fade_to(0.0, 0.8)
	await _h("D5_H_01")
	await _h("D5_H_02")
	await hud.fade_to(1.0, 0.6)
	if _sokak:
		_sokak.visible = false      # kepenk kapalı: içeriden görünmez
	# İçeride
	player.gravity_on = true
	player.global_position = Garage.SPAWN_POS
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	hud.set_cinematic(false)
	player.show_remote(true)
	# Telsiz-Kumanda Tolga'da (1453): Hikmet'in eli boş; yedek kumanda bulunursa ele geçer
	player.set_holding_remote(GameState.flags.get("backup_remote", false))
	_capture_mouse()
	# Radyo ve Hikmet konuşurken oyuncu serbest: garajda dolaşır, ışığı görür (20 sn donuk bekliyordu)
	hud.marker.hide_near = 1.2      # garaj 8x6 m: 4 metrede sönen işaret hiç görünmüyordu
	player.frozen = false
	_update_objective()
	await hud.fade_to(0.0, 0.8)
	# Dünya Tolga'nın 1453'e götürdüğüyle kıpırdar: leblebi yoksa radyo sigortaya kayar
	var leb := "" if "chickpeas" in GameState.bag else "_NOLEB"
	await _say("SPK_RADIO", "D5_RADIO_01" + leb)
	await _h("D5_H_03" + leb + ("_CONF" if machine == "confiscated" else ""))      # el konduysa makine değil yedek kumanda
	# Neden saklıyor? Nihat dokunmadı (ya da mühürledi), ama kapıdaki minibüs Nihat değil: Büro kuralla gelir (5.3 telefonu doğrular)
	if machine == "free":
		await _h("D5_H_WHY_FREE")
	elif machine == "sealed":
		await _h("D5_H_WHY_SEALED")
	# Koru ve sakla
	phase = "protect"
	_update_objective()
	_isik_ipucu()
	if GameState.autotest:
		await _auto_protect()
	while not _done.has("protect"):
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	# Telsiz
	phase = "to_radio"
	hud.set_objective(tr("UI_OBJ5_RADIO"), hud.spot("radio_set"), 0.4)
	if GameState.autotest:
		await _start_tuning()
	while not _done.has("radio"):
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _confession()
	# Nihat'ı arama yalnız Tolga'ya ulaşılınca (5.3 tasarımı); ulaşılamadıysa sonuç 5.4 ve arama sunulmaz
	if GameState.flags.get("nihat_card", false) and _tuned:
		await _card_call()
	await _ending()
	await _end_chapter()


## Saklanacak parçaların hepsi, her biri kendi renginde ve adıyla
func _part_spots() -> Array:
	var names := {}
	for id in PART_NAMES:
		if _parts.has(id) and (_parts[id] as Node3D).visible:      # saklanan parça listede kalmasın
			names[id] = tr(PART_NAMES[id])
	return hud.spots(names.keys(), Callable(), names, 0.4)


func _update_objective() -> void:
	match machine:
		"confiscated":
			hud.set_objective(tr("UI_OBJ5_BACKUP2") % _searched.size(), null, 0.3, hud.spots(SPOTS, func(id): return id in _searched, {}, 0.3))
		"sealed":
			if not _done.has("seal"):
				hud.set_objective(tr("UI_OBJ5_SEAL"), hud.spot("machine"), 0.4)
			else:
				_hide_objective()
		_:
			_hide_objective()


## Makine sökülmeden parçalar sahnede yoktur: o zamana dek işaret makinenin kendisinde (ilk adımda işaret yoktu)
func _hide_objective() -> void:
	if not _done.has("dismantled"):
		hud.set_objective(tr("UI_OBJ5_HIDE") % _hidden_parts, hud.spot("machine"), 0.4)
	else:
		hud.set_objective(tr("UI_OBJ5_HIDE") % _hidden_parts, null, 0.4, _part_spots())


# ---------------------------------------------------------------- projektör

func _in_beam() -> bool:
	if not _beam_on:
		return false
	var p := player.global_position
	var dz := _beam.position.z - p.z
	if dz < 0.0 or dz > 8.0:
		return false
	var half := dz * tan(deg_to_rad(BEAM_ANGLE)) + 0.25
	return absf(p.x - _beam.position.x) < half


var _light_t := 0.0


## Işıkta kalma süresi dolunca yakalanır. Sonucu var: elindeki parçayı telaşla bırakır (yerine döner, yeniden
## taşınmalı); üçüncü yakalanmada Büro kapıyı çalar, Hikmet kapıyı tutarken 6 sn kaybeder.
func _check_beam() -> void:
	if GameState.autotest:
		return
	var dt := get_process_delta_time()
	if _in_beam() and _caught_cd <= 0.0:
		_light_t += dt
	else:
		_light_t = maxf(0.0, _light_t - dt * 1.5)
	hud.set_chase(tr("UI_CH5_LIGHT") if _light_t > 0.02 else "", clampf(_light_t / SEEN_TIME, 0.0, 1.0))
	if _light_t < SEEN_TIME:
		return
	_light_t = 0.0
	hud.set_chase("", 0.0)
	_caught_cd = 4.0
	_suspicion += 1
	player.shake(0.3)
	# 1: tespit · 2: ışıkta durma yasağı · 3: "kapıyı çalacağız" ve gerçekten çalınır · sonra: pijama
	hud.bark("SPK_VAN", "D5_V_%d" % ([1, 3, 4, 2][mini(_suspicion, 4) - 1]), 3.5, true)      # süren sözü beklemez: neden yakalandığı o an duyulur
	if _sokuyor:      # telaşla tornavida kayar: o parçaya baştan
		_sokum_k = 0.0
		Audio.sfx("kick_metal", -10.0, 0.8)
	if _carrying != "":
		_drop_back()
	if _suspicion == 3:
		_knock()


## Işığa yakalanan Hikmet elindeki parçayı bırakır: parça bulunduğu yere geri döner.
func _drop_back() -> void:
	var id := _carrying
	_carrying = ""
	if _held and is_instance_valid(_held):
		_held.queue_free()
	var node: Node3D = _parts[id]
	var home := node.global_position
	node.global_position = player.camera.global_position - player.camera.global_transform.basis.z * 0.5 + Vector3(0, -0.4, 0)
	node.visible = true
	var back := create_tween()
	back.tween_property(node, "global_position", home, _d(0.5)).set_trans(Tween.TRANS_QUAD)
	for c in node.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 2
	Audio.sfx("land_pot", -6.0, 0.8)
	get_tree().create_timer(3.6, false).timeout.connect(func(): hud.bark("SPK_HIKMET", "D5_H_DROPPED", 3.0))
	_update_objective()


## Dördüncü yakalanmada Büro'dan biri kapıyı çalar... ve yanlış garajı çaldığını söyler.
func _knock() -> void:
	await get_tree().create_timer(3.6, false).timeout
	# Bu sırada telsiz ayarı ya da bodrum sahnesi sürüyorsa önce o bitsin; kilitler birbirini ezmesin
	while _busy:
		await get_tree().process_frame
	if phase in ["confession", "done"]:
		return      # itiraf başladıysa kapı çalınmaz (repliği itirafın üstüne biniyordu)
	_busy = true
	player.frozen = true
	player.shake(1.0)
	Audio.sfx("door_metal", -2.0, 0.9)
	# Kepenge koşup sırtını dayar ("Sırtını kapıya dayar": eskiden neredeyse orada donuyordu)
	await hud.fade_to(1.0, 0.18)
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.05, Garage.D / 2.0 - 0.42)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	await hud.fade_to(0.0, 0.25)
	await hud.say("SPK_VAN", "D5_V_KNOCK_REAL")
	await hud.say("SPK_HIKMET", "D5_H_KNOCK")
	await get_tree().create_timer(2.0, false).timeout
	Audio.sfx("door_metal", -8.0, 1.05)      # ikinci vuruş
	player.shake(0.5)
	hud.bark("SPK_VAN", "D5_V_KNOCK", 4.0)
	player.frozen = false
	_busy = false


# ---------------------------------------------------------------- makineyi sakla

func _seal() -> void:
	_busy = true
	player.frozen = true
	await _h("D5_H_SEAL")
	var m := garage.get_node("Zamanator") as Node3D
	# Mührün tam üstüne, çapraz koli bandı: mühür bozulmadı, sadece "askıya alındı"
	player.show_prop("tape", 1.8)          # bant elde (el boşken sarılıyordu)
	player.hand_gesture("rub")
	Audio.sfx("paper_tear", -8.0, 0.8)
	for a in [-35.0, 35.0]:
		Props.box(m, Vector3(2.35, 0.1, 0.02), Vector3(0, 1.25, 1.15), Garage.C_TAPE, Vector3(0, 0, a + 5.0))
	GameState.flags["seal_bypassed"] = true
	_done["seal"] = true
	await _h("D5_H_SEAL2")
	_update_objective()
	player.frozen = false
	_busy = false


## Söküm oyuncunun elinde: makinenin başında E basılı tutulur, parçalar tek tek iner. Oyuncu serbesttir; ışık gelince bırakıp
## çekilir, dönünce kaldığı yerden sürer. (Eskiden bir tuşla bütün makine kendi kendine küçülüyordu.)
func _dismantle() -> void:
	if _sokuyor:
		return
	_busy = true
	player.frozen = true
	await _h("D5_H_DISMANTLE")
	var m := garage.get_node("Zamanator") as Node3D
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.0, 0))
	player.show_prop("screwdriver", 900.0)      # tornavida elde: parçalar elle sökülür (yalnız el uzanıyordu)
	_sokum_gruplari(m)
	_sokum_k = 0.0
	_sokum_i = 0
	_sokuyor = true
	player.frozen = false
	_busy = false
	_on_focus(player.focus_id)
	while _sokum_i < _gruplar.size():
		await get_tree().process_frame
	_sokuyor = false
	_busy = true
	player.frozen = true
	hud.set_red_progress(0.0)
	hud.set_prompt("")
	player.drop_prop()                         # tornavida iner
	Audio.sfx("paper_tear", -10.0, 0.7)
	_no_collide(m)
	m.visible = false                          # odaya vuran turkuaz da söner
	garage.panel_node.visible = false
	_no_collide(garage.panel_node)
	garage.machine_light.visible = false
	if _makine_kutu:      # görünmez kutu parçaların önünü kapatıyordu
		_no_collide(_makine_kutu)
		if _makine_kutu is CollisionObject3D:
			(_makine_kutu as CollisionObject3D).collision_layer = 0
	# Parçalar platformun üstünde
	var base := Garage.PLATFORM_POS
	var ring := Node3D.new()
	ring.position = base + Vector3(-0.4, 0.0, 0.2)      # kaide de söküldü: parçalar yerde (12 cm havada duruyordu)
	garage.add_child(ring)
	Props.ring(ring, 0.42, 0.52, Vector3(0, 0.05, 0), Color("9aa3ad"))
	Props.box(ring, Vector3(0.14, 0.14, 0.14), Vector3(0.47, 0.05, 0), Garage.C_TAPE)
	_part_model("part:ring", ring, Transform3D(Basis(Vector3.UP, deg_to_rad(-35.0)), Vector3(0, 0.032, 0)))
	var panel := Node3D.new()
	panel.position = base + Vector3(0.45, 0.0, 0.35)
	garage.add_child(panel)
	Props.box(panel, Vector3(0.5, 0.12, 0.35), Vector3(0, 0.06, 0), Color("3d4450"))
	Props.box(panel, Vector3(0.3, 0.02, 0.1), Vector3(0, 0.13, -0.05), Color("0f1a14"))
	Props.label(panel, "14:53", Vector3(0, 0.145, -0.05), 20, Color("6ff2c8"), Vector3(-90, 0, 0), 0.26)
	_part_model("part:panel", panel, Transform3D(Basis(Vector3.UP, deg_to_rad(12.0)), Vector3(0, 0.039, 0)))
	var ant := Node3D.new()
	ant.position = base + Vector3(0.1, 0.0, -0.45)
	garage.add_child(ant)
	Props.cyl(ant, 0.12, 0.45, Vector3(0, 0.22, 0), Color("8d949e"), Vector3(0, 0, 70), 8, 0.35)
	Props.ball(ant, 0.08, Vector3(0.28, 0.12, 0), Color("ff5a4a"), Vector3.ONE, 8, 1.5)
	# yan yatar: tabanının ve huninin kenarı platformda (eksen 12° kalkık)
	_part_model("part:antenna", ant, Transform3D(Basis(Vector3.BACK, deg_to_rad(-78.0)), Vector3(0, 0.061, 0)))
	for pair in [["part:ring", ring], ["part:panel", panel], ["part:antenna", ant]]:
		var node: Node3D = pair[1]
		Props.interactable(node, pair[0], Vector3(0.9, 0.6, 0.9), Vector3(0, 0.25, 0))
		_parts[pair[0]] = node
	# Sökülen parçalar platformda belirir
	for pair in [ring, panel, ant]:
		var nd: Node3D = pair
		nd.scale = Vector3.ONE * 0.01
		var tp := create_tween()
		tp.tween_property(nd, "scale", Vector3.ONE, _d(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Audio.sfx("land_pot", -14.0, 1.2)
	Props.interactable(_hatch, "hatch", Vector3(1.1, 0.5, 0.9), Vector3(0, 0.2, 0))
	_done["dismantled"] = true
	await _h("D5_H_DISMANTLE2")
	_update_objective()
	player.frozen = false
	_busy = false


func _pick_part(id: String) -> void:
	if _carrying != "":
		hud.bark("SPK_HIKMET", "D5_H_HANDS_FULL", 2.5)
		return
	_carrying = id
	player.hand_gesture("reach")
	(_parts[id] as Node3D).visible = false
	_show_carried(id)
	Audio.sfx("land_pot", -14.0, 1.4)
	_disable_interact(_parts[id])
	hud.set_prompt("")
	hud.bark("SPK_HIKMET", "D5_H_PICK_" + id.trim_prefix("part:").to_upper(), 3.0)
	hud.set_objective(tr("UI_OBJ5_CARRY") % tr(PART_NAMES[id]), hud.spot("hatch"), 0.4)


## Kilimi Hikmet çeker, kapağı kendisi kaldırır (kilim kendi kendine kayıyor, parçalar kapalı tahtanın içinden geçiyordu)
func _kapak_ac() -> void:
	if _acik:
		return
	_acik = true
	player.hand_gesture("reach")
	Audio.sfx("cloth", -8.0, 0.8)
	var tw := create_tween()
	tw.tween_property(_rug, "position", _hatch.position + Vector3(1.35, 0.02, 0.3), _d(0.45)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	Vfx.dust(garage, _hatch.global_position + Vector3(0, 0.1, 0), 0.5)
	if _kanat:
		player.hand_gesture("reach")
		Audio.sfx("door_metal", -16.0, 0.7)
		var tw2 := create_tween()
		tw2.tween_property(_kanat, "rotation_degrees:z", 104.0, _d(0.55)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw2.finished


func _kapak_kapat() -> void:
	player.hand_gesture("reach")
	if _kanat:
		var tw := create_tween()
		tw.tween_property(_kanat, "rotation_degrees:z", 0.0, _d(0.4)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Audio.sfx("land_thud", -6.0, 1.1)
		Vfx.dust(garage, _hatch.global_position + Vector3(0, 0.1, 0), 0.6)
		player.shake(0.15)
	player.hand_gesture("reach")
	Audio.sfx("cloth", -8.0, 0.9)
	var tw2 := create_tween()
	tw2.tween_property(_rug, "position", _hatch.position + Vector3(0, 0.02, 0), _d(0.4)).set_trans(Tween.TRANS_QUAD)
	await tw2.finished
	_acik = false


func _drop_part() -> void:
	if _carrying == "":
		hud.bark("SPK_HIKMET", "D5_H_HATCH_EMPTY", 2.5)
		return
	if _busy:
		return
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	await _kapak_ac()
	var what := _carrying
	_carrying = ""
	_hidden_parts += 1
	# Konduğu belli olsun: parça kapaktan aşağı süzülür, tok bir ses, toz, sayaç
	_drop_into_hatch(what)
	player.shake(0.2)
	_update_objective()
	if _hidden_parts < 3:
		player.frozen = false
		_busy = false
		_flash_prompt(tr("UI_CH5_HIDDEN_N") % [_hidden_parts, 3], 2.2)
		return
	await _wait(0.6)
	await _kapak_kapat()
	_disable_interact(_hatch)
	GameState.flags["machine_hidden"] = true
	await _h("D5_H_HIDDEN")
	player.frozen = false
	_done["protect"] = true
	_busy = false


# ---------------------------------------------------------------- söküm

var _sokuyor := false
var _sokum_k := 0.0            # o anki parçanın ilerlemesi (0..1)
var _sokum_i := 0
var _gruplar: Array = []       # her biri birlikte inen düğümler
var _sokum_ses := 0.0
var _acik := false
var _kanat: Node3D
var _makine_kutu: Node
var _projektor: Node3D
var _serit: MeshInstance3D
var _telefon: Node3D
var _telsiz_n: Node3D         # tezgâhtaki telsiz (itirafta Hikmet'in elinde)
var _ipucu := ""
const TELEFON := Vector3(-3.45, 0.90, -1.15)


## Makinenin ağları elle sökülecek öbeklere ayrılır: halkalar, üst kiriş, sol sütun, sağ sütun, kaide.
## Gövde tek ağ (88 bin üçgen); üçgenler orta noktalarının yerine göre bölünür, sütunlar ve kiriş zaten ayrı parçalar.
func _sokum_gruplari(m: Node3D) -> void:
	var halka: Array = []
	var ust: Array = []
	var sol: Array = []
	var sag: Array = []
	var taban: Array = []
	for c: Node in m.get_children():
		var n := c as Node3D
		if n == null or not n.visible or n is CollisionObject3D:
			continue
		if n is MeshInstance3D and n.name == "M_makine" and (n as MeshInstance3D).mesh is ArrayMesh and not GameState.autotest:
			var p := _ag_bol(n as MeshInstance3D)
			ust.append(p[0])
			sol.append(p[1])
			sag.append(p[2])
			taban.append(p[3])
			n.visible = false
		elif n.position.y > 2.4:
			ust.append(n)
		elif n is MeshInstance3D and n.name in ["M_makine", "M_levha"]:
			taban.append(n)
		else:
			halka.append(n)
	_gruplar = []
	for g: Array in [halka, ust, sol, sag, taban]:
		if not g.is_empty():
			_gruplar.append(g)


func _ag_bol(mi: MeshInstance3D) -> Array:
	var cik: Array = []
	var ag := mi.mesh as ArrayMesh
	var kaym := mi.position      # ağ odanın yerinde yazılı; öbek sınırları da oda ölçüsünde
	var top := [ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new()]
	for y in ag.get_surface_count():
		var d := ag.surface_get_arrays(y)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
		var p0 := PackedInt32Array()
		var p1 := PackedInt32Array()
		var p2 := PackedInt32Array()
		var p3 := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var o := v[ix[i]]
			var uc := PackedInt32Array([ix[i], ix[i + 1], ix[i + 2]])
			if o.y > 2.46:
				p0.append_array(uc)
			elif o.x < -1.14:
				p1.append_array(uc)
			elif o.x > 1.14:
				p2.append_array(uc)
			else:
				p3.append_array(uc)
		var par: Array = [p0, p1, p2, p3]
		for k in 4:
			var pk: PackedInt32Array = par[k]
			if pk.size() > 0:
				var e := d.duplicate()
				e[Mesh.ARRAY_INDEX] = pk
				(top[k] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e)
	for k in 4:
		var yn := MeshInstance3D.new()
		yn.mesh = top[k]
		yn.material_override = mi.material_override
		yn.layers = mi.layers
		yn.cast_shadow = mi.cast_shadow
		yn.gi_mode = mi.gi_mode
		mi.get_parent().add_child(yn)
		yn.position = kaym
		cik.append(yn)
	return cik


func _sokum_adim(delta: float) -> void:
	if _busy or _sokum_i >= _gruplar.size():
		return
	var tut := GameState.autotest or (player.focus_id == "machine" and Input.is_action_pressed("interact"))
	if not tut:
		return
	_sokum_k += delta / (0.05 if GameState.autotest else 0.95)
	_sokum_ses -= delta
	if _sokum_ses <= 0.0:
		_sokum_ses = 0.34
		Audio.sfx("kick_metal", -15.0, randf_range(1.2, 1.6))
		player.hand_gesture("reach")
	hud.set_red_progress((_sokum_i + clampf(_sokum_k, 0.02, 1.0)) / _gruplar.size(), tr("UI_QTE5_BAR"))
	if _sokum_k < 1.0:
		return
	_sokum_k = 0.0
	var g: Array = _gruplar[_sokum_i]
	_sokum_i += 1
	Audio.sfx("land_pot", -8.0, randf_range(0.7, 0.9))
	player.shake(0.12)
	for n: Node3D in g:
		_parca_iner(n)


## Sökülen parça kendi yerinde çöker: kendi ortasına toplanıp yere iner, toz kalkar (odanın ortasına doğru küçülüyordu)
func _parca_iner(n: Node3D) -> void:
	var orta := n.global_position
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var kutu := (n as MeshInstance3D).mesh.get_aabb()
		orta = n.global_transform * Vector3(kutu.get_center().x, kutu.position.y, kutu.get_center().z)
	Vfx.dust(garage, Vector3(orta.x, maxf(0.15, orta.y), orta.z), 0.28)      # 0,7'de toz bulutu sökülen makineyi örtüyordu
	if GameState.autotest:
		n.visible = false
		return
	var ilk := n.global_transform
	var tw := create_tween()
	tw.tween_method(func(s: float):
		if is_instance_valid(n):
			n.global_transform = Transform3D(Basis.from_scale(Vector3(lerpf(1.0, s, 0.7), s, lerpf(1.0, s, 0.7))), Vector3(orta.x, lerpf(0.05, orta.y, s), orta.z)) * Transform3D(Basis(), -orta) * ilk
		, 1.0, 0.02, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.hide)


var _held: Node3D


## Taşınan parça elde görünür (kamera önünde).
func _show_carried(id: String) -> void:
	if _held and is_instance_valid(_held):
		_held.queue_free()
	_held = Node3D.new()
	_part_mesh(id, _held)
	Props.strip_outlines(_held)
	player.hold_model(_held)        # sol el taşır (kamerada asılı duruyordu)
	_held.position = Vector3(-0.06, -0.2, -0.45)
	if _held.has_node("GModel"):
		# G38: gerçek boyda model (platformdaki parçanın kendisi); el halkanın çemberini, panelin köşesini, antenin çubuğunu sarar
		match id:
			"part:ring":
				var a := deg_to_rad(38.0)
				_held.position = Vector3(-0.03, -0.17, -0.62)
				_held.rotation_degrees = Vector3(62, 0, -6)
				_held.set_meta("tutus_sap", [Vector3(-cos(a), 0, sin(a)) * 0.2, Vector3(-sin(a), 0, -cos(a))])
			"part:panel":
				_held.position = Vector3(-0.02, -0.18, -0.58)
				_held.rotation_degrees = Vector3(72, 0, 3)
				_held.set_meta("kutu", AABB(Vector3(-0.17, -0.11, -0.03), Vector3(0.34, 0.22, 0.06)))
			_:
				_held.position = Vector3(-0.13, -0.22, -0.56)
				_held.rotation_degrees = Vector3(12, 0, -16)
				_held.set_meta("tutus_sap", [Vector3(0, -0.055, 0), Vector3.UP])


## G38 (KUTU YASAĞI): Zamanatör'ün sökülen parçaları tek boyda gerçek model (tambur halkası, 14:53 paneli, anten hunisi):
## platformda, elde ve kapaktan düşerken aynı eşya. Eskiden üç ayrı boyda ilkel halka, kutu ve silindirdi
const PART_MODELS := {"part:ring": "zaman_halkasi", "part:panel": "zaman_paneli", "part:antenna": "zaman_anteni"}


static func _part_model(id: String, n: Node3D, xf := Transform3D.IDENTITY) -> void:
	if EsyaModel.k38_el(n, PART_MODELS[id], xf) == null:
		return
	for c in n.get_children():
		if c is Label3D:
			c.queue_free()


func _part_mesh(id: String, parent: Node3D) -> void:
	match id:
		"part:ring":
			Props.ring(parent, 0.14, 0.18, Vector3.ZERO, Color("9aa3ad"), Vector3(70, 0, 0))
		"part:panel":
			Props.box(parent, Vector3(0.22, 0.06, 0.16), Vector3.ZERO, Color("3d4450"))
			Props.box(parent, Vector3(0.12, 0.012, 0.05), Vector3(0, 0.036, -0.02), Color("6ff2c8"))
		_:
			Props.cyl(parent, 0.04, 0.22, Vector3.ZERO, Color("8d949e"), Vector3(0, 0, 70), 8, 0.03)
			Props.ball(parent, 0.035, Vector3(0.1, 0.04, 0), Color("ff5a4a"), Vector3.ONE, 8, 1.5)
	_part_model(id, parent)


func _drop_into_hatch(id: String) -> void:
	if _held and is_instance_valid(_held):
		_held.queue_free()
		_held = null
	var p := Node3D.new()
	garage.add_child(p)
	p.global_position = _hatch.global_position + Vector3(0, 0.8, 0)
	_part_mesh(id, p)
	Audio.sfx("whoosh_fly", -16.0, 1.3)
	var tw := create_tween()
	tw.tween_property(p, "global_position", _hatch.global_position + Vector3(0, -0.6, 0), _d(0.45)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		Audio.sfx("land_thud", -8.0)
		Vfx.dust(garage, _hatch.global_position + Vector3(0, 0.15, 0), 0.45)
		p.queue_free())


## Yedek kumanda gerçekten bir yerde: ara sıra bipler, yaklaştıkça sıklaşır. (Eskiden hep üçüncü bakılan yerdeydi: arama sahteydi.)
const SPOT_YERI := {"spot:tin": Vector3(-3.4, 1.0, 0.5), "spot:calendar": Vector3(-3.85, 1.75, 2.2), "spot:tv": Vector3(3.6, 2.29, -1.0), "spot:slipper": Vector3(-1.75, 0.1, -0.4)}
var _kumanda_yeri := ""
var _bip_t := 1.5
var _bip_d: Node3D


func _bip(delta: float) -> void:
	if _kumanda_yeri == "":
		_kumanda_yeri = "spot:tv" if GameState.autotest else SPOTS[randi() % SPOTS.size()]
		_bip_d = Node3D.new()
		garage.add_child(_bip_d)
		_bip_d.position = SPOT_YERI[_kumanda_yeri]
	if _busy or hud.is_talking():
		return
	_bip_t -= delta
	if _bip_t > 0.0:
		return
	var d := player.global_position.distance_to(_bip_d.global_position - Vector3(0, _bip_d.position.y, 0))
	_bip_t = lerpf(0.45, 2.6, clampf((d - 0.8) / 5.5, 0.0, 1.0))
	Audio.sfx_at("radio_beep", _bip_d, -4.0, 1.35)


func _search(id: String) -> void:
	if id in _searched or _done.has("protect"):
		return
	_busy = true
	player.frozen = true
	_searched.append(id)
	var key := id.trim_prefix("spot:").to_upper()
	_update_objective()        # sayaç replikten önce artar (bir geride kalıyordu)
	player.hand_gesture("reach")
	Audio.sfx("cloth", -12.0, randf_range(0.9, 1.1))
	if id != _kumanda_yeri:
		await _wait(0.6)
		player.frozen = false      # sözünü söylerken öbür yere yürüyebilir (her yanlış yerde 6-8 sn donuyordu)
		await _h("D5_H_SPOT_" + key)
	else:
		Audio.sfx("radio_beep", -10.0, 1.2)
		await _h("D5_H_FOUND_" + key)
		await _h("D5_H_FOUND")
		GameState.flags["backup_remote"] = true
		player.set_holding_remote(true)
		_done["protect"] = true
	player.frozen = false
	_busy = false


func _no_collide(node: Node) -> void:
	for c in node.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = 0


func _disable_interact(node: Node) -> void:
	for c in node.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 0


func _auto_protect() -> void:
	if machine == "confiscated":
		_bip(0.0)
		for s in ["spot:tin", "spot:calendar", "spot:tv"]:
			await _search(s)
		return
	if machine == "sealed":
		await _seal()
	await _dismantle()
	for id in ["part:ring", "part:panel", "part:antenna"]:
		_pick_part(id)
		await _drop_part()


# ---------------------------------------------------------------- ⏱ telsiz frekansı

var _tune_retried := false


func _start_tuning() -> void:
	if _busy or _done.has("radio"):
		return
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	# Telsizin başına iki adım (ışınlanıyordu), sol el kadrana uzanır; bakış adımdan sonra (önce bakınca duvara dönüyordu)
	var step := create_tween()
	step.tween_property(player, "global_position", Vector3(-2.4, 0.05, -0.35), _d(0.35))
	await step.finished
	player.face(Vector3(-3.35, 1.05, -0.35))
	player.reach_grab(Vector3(-3.3, 1.0, -0.35))
	await _h("D5_H_TUNE")
	hud.set_objective("")
	phase = "tune"
	_tuner = RadioTuner.new()
	_tuner.label_text = tr("UI_TUNER")
	_tuner.hint_text = GameState.tr_pad("UI_TUNER_HINT")
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	_tuner.target = [91.4, 103.7, 99.2][rng.randi() % 3]
	hud.add_child(_tuner)
	var vp := get_viewport().get_visible_rect().size
	_tuner.position = Vector2((vp.x - _tuner.size.x) / 2.0, vp.y * 0.1)
	_tuner.set_meta("left", TUNE_TIME)
	while phase == "tune":
		await get_tree().process_frame
	_tuner.queue_free()
	_tuner = null
	_done["radio"] = true
	_busy = false


func _tune_step(delta: float) -> void:
	var left: float = _tuner.get_meta("left") - delta
	_tuner.set_meta("left", left)
	_tuner.time_left = clampf(left / TUNE_TIME, 0.0, 1.0)
	var dir := Input.get_axis("move_left", "move_right")
	if GameState.autotest:
		if GameState.autotest_variant == "noradio":
			dir = 0.0
		else:
			_tuner.freq = _tuner.target
	_tuner.freq = clampf(_tuner.freq + dir * 4.0 * delta, 88.0, 108.0)
	var holding := Input.is_action_pressed("interact") or (GameState.autotest and GameState.autotest_variant != "noradio")
	if holding and _tuner.strength() > 0.8:
		_tuner.lock = minf(1.0, _tuner.lock + delta * 1.2)
	else:
		_tuner.lock = maxf(0.0, _tuner.lock - delta * 0.6)
	if _tuner.lock >= 1.0:
		_tuned = true
		Audio.sfx("radio_beep", -8.0)
		player.release_grab()
		phase = "tuned"
	elif left <= 0.0 and not _tune_retried:
		# Süre doldu: sessizce kaybetmek yerine bir kez daha, daha kısa süreyle (başarısızlık hiç söylenmiyordu)
		_tune_retried = true
		_tuner.set_meta("left", TUNE_TIME * 0.6)
		_tuner.label_text = tr("UI_TUNER_RETRY")
		_tuner.queue_redraw()
		Audio.sfx("radio_static", -10.0)
	elif left <= 0.0:
		_tuned = false
		player.release_grab()
		phase = "tuned"


# ---------------------------------------------------------------- 1977

## Bölümün tek ciddi anı: Hikmet boş garajda telsize konuşur. Üç saniye sessizlik. Sonra mizah.
func _confession() -> void:
	phase = "confession"
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	hud.marker.hide_near = ObjectiveMarker.HIDE_NEAR
	hud.set_chase("", 0.0)       # projektör etiketi ve kovalama müziği itirafa taşmasın
	# Samimi an: tek ney (tender), dışarının uğultusu kesilir; üç saniye sessizlik gerçekten sessiz olur
	Audio.music("tender", 1.5)
	Audio.ambience("")
	_beam_on = false
	# Hikmet'in sandalyesine oturur, telsize bakar (karartmayla: anında yer değiştiriyordu; oturma hizası)
	await hud.fade_to(1.0, 0.35)
	player.gravity_on = false
	player.velocity = Vector3.ZERO
	if garage.sandalye_kati:
		garage.sandalye_kati.set("collision_layer", 0)      # gövdesi oyuncuyu yarım metre yana itiyordu: sandalyenin yanında oturuyordu
	player.global_position = Vector3(-2.2, 0.0, -0.9)
	player.face(Vector3(-3.3, 0.8, 0.7))
	player.sit_view(true)
	_telsizi_al()
	await hud.fade_to(0.0, 0.4)
	await _mandal()
	if _tuned:
		GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
		hud.set_signal(GameState.telsiz_bag)
		await _h("D5_H_CONF_0")
	else:
		await _h("D5_H_CONF_0_NO")
	if GameState.flags.get("red_after_warranty", false):
		await _h("D5_H_CONF_RED")
	for k in ["D5_H_CONF_1", "D5_H_CONF_2", "D5_H_CONF_3", "D5_H_CONF_4"]:
		await _h(k)
	# Üç saniye sessizlik: hiçbir şey (müzik de susar)
	Audio.music("", 0.8)
	await _wait(3.2)
	if _tuned:
		# Tolga o gece nerede: otağ yolunda, bulaşıkta, tavuğuyla, hücrede ya da surların içinde (Hikmet ona göre selam yollar)
		var ch4: String = GameState.chapter_outcomes.get(4, "4a.1")
		var where := "CAMP"
		if ch4.begins_with("4b"):
			if GameState.flags.get("sinerji", false):
				where = "CHICKEN"
			else:
				where = "CELL" if ch4 == "4b.3" else "CITY"
		elif ch4 == "4a.3":
			where = "DISHES"
		Audio.sfx("radio_static", -12.0)        # telsiz hattı cızırdar, sonra Tolga
		await hud.say("SPK_TOLGA", "D5_T_ACCIDENT_" + where)
		await _h("D5_H_AFTER" if where == "CHICKEN" else "D5_H_AFTER_" + where)
	else:
		Audio.sfx("radio_static", -10.0, 0.8)
		await _say("SPK_BUREAU_RADIO", "D5_B_INTERCEPT")
		await _h("D5_H_AFTER_NO")
		GameState.telsiz_bag = maxi(0, GameState.telsiz_bag - 2)
		hud.set_signal(GameState.telsiz_bag)
	# Telsizi tezgâha bırakır
	player.drop_prop()
	await _wait(0.35)
	_telsiz_n.visible = true


## Telsiz tezgâhtan ele geçer (bir metre ötedeki telsize boş yumruk uzatıp konuşuyordu)
func _telsizi_al() -> void:
	_telsiz_n.visible = false
	var el := Node3D.new()
	if Esya.acik():
		Esya.telsiz(el)
	else:
		Props.box(el, Vector3(0.12, 0.2, 0.06), Vector3(0, 0.1, 0), Color("7d8794"))
	el.set_meta("tutus_sap", [Vector3(-0.045, 0.06, 0.012), Vector3.UP])      # sol yumruk gövdenin kenarını sarar
	player.hold_model(el)
	el.position = Vector3(-0.12, -0.27, -0.46)
	el.rotation_degrees = Vector3(-10, 12, 4)


## İtiraf oyuncunun elinden başlar: mandala o basar (basmayanı 15 sn sonra beklemez)
func _mandal() -> void:
	if GameState.autotest:
		return
	hud.set_objective(tr("UI_OBJ5_TALK"))
	hud.set_prompt(tr("UI_PROMPT5_TALK"))
	await get_tree().process_frame
	var t := 0.0
	while t < 15.0 and not hud._pressed("interact"):
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	Audio.sfx("ui_select", -12.0, 0.7)
	hud.set_prompt("")
	hud.set_objective("")


func _card_call() -> void:
	player.show_prop("card", 3.0)      # Nihat'ın kartviziti: "Tel: —"
	await _h("D5_H_CARD")
	var pick := 0 if GameState.autotest_variant == "call" else 1
	var c := await hud.choose(["UI_CH5_CALL", "UI_CH5_NO_CALL"], 0.0, pick)
	if c != 0:
		await _h("D5_H_NO_CALL")
		return
	_called = true
	player.shake(0.2)
	# Tezgâhtaki kırmızı telefonun ahizesi: konuşma bitene dek kulakta (7 saniyede iniyordu)
	player.drop_prop()                 # kartviziti indirir: el ahizeye gidince kart havada asılı kalıyordu
	await _wait(0.35)
	player.release_grab()
	player.show_prop("handset", 90.0)
	var ahize := _telefon.get_node_or_null("Ahize") as Node3D
	if ahize:
		ahize.visible = false
	Audio.sfx("ui_select", -10.0, 0.7)
	await _h("D5_H_CALL_1")
	await _say("SPK_NIHAT", "D5_N_CALL_2")
	await _h("D5_H_CALL_3")
	await _say("SPK_NIHAT", "D5_N_CALL_4")
	await _h("D5_H_CALL_5")
	await _say("SPK_NIHAT", "D5_N_CALL_6")
	player.drop_prop()
	if ahize:
		ahize.visible = true
	Audio.sfx("ui_select", -12.0, 0.6)
	GameState.flags["hn_rel"] = mini(2, int(GameState.flags.get("hn_rel", 0)) + 1)
	GameState.flags["buro_baskisi"] = maxi(0, int(GameState.flags.get("buro_baskisi", 0)) - 1)
	GameState.flags["sadakat"] = int(GameState.flags.get("sadakat", 60)) - 5


func _ending() -> void:
	player.release_grab()
	player.sit_view(false)      # sandalyeden kalkar
	Audio.music("garage", 2.0)
	Audio.ambience("city_2026")
	await hud.fade_to(1.0, 0.4)        # kapıya doğru yürüyüş karartmada (ışınlanıyordu)
	player.gravity_on = true
	player.global_position = Garage.SPAWN_POS + Vector3(0, 0.05, 0.3)
	player.face(Vector3(0, 1.4, -Garage.D / 2.0))      # garajın içine, zamanatöre (arkadaki kapıya değil)
	await hud.fade_to(0.0, 0.5)
	await _h("D5_H_END")
	if not _tuned:
		_outcome = "5.4"
	elif _called:
		_outcome = "5.3"
	elif machine == "confiscated":
		_outcome = "5.2"
	else:
		_outcome = "5.1"
	GameState.flags["van_suspicion"] = _suspicion


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	GameState.set_outcome(5, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=5 -> 6 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter6.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter6.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW5_TITLE")
	c.nodes = [
		{"id": "van", "key": "FLOW5_VAN", "pos": Vector2(0.5, 0.16)},
		{"id": "hide", "key": "FLOW5_HIDE", "pos": Vector2(0.3, 0.27)},
		{"id": "backup", "key": "FLOW5_BACKUP", "pos": Vector2(0.7, 0.27)},
		{"id": "radio", "key": "FLOW5_RADIO", "pos": Vector2(0.5, 0.38)},
		{"id": "confess", "key": "FLOW5_CONFESS", "pos": Vector2(0.5, 0.49)},
		{"id": "5.1", "key": "FLOW_5_1", "pos": Vector2(0.14, 0.63), "outcome": true},
		{"id": "5.2", "key": "FLOW_5_2", "pos": Vector2(0.38, 0.63), "outcome": true},
		{"id": "5.3", "key": "FLOW_5_3", "pos": Vector2(0.62, 0.63), "outcome": true},
		{"id": "5.4", "key": "FLOW_5_4", "pos": Vector2(0.86, 0.63), "outcome": true},
	]
	c.edges = [["van", "hide"], ["van", "backup"], ["hide", "radio"], ["backup", "radio"], ["radio", "confess"],
		["confess", "5.1"], ["confess", "5.2"], ["confess", "5.3"], ["confess", "5.4"]]
	for id in ["van", "radio", "confess"]:
		c.taken[id] = true
	c.taken["backup" if machine == "confiscated" else "hide"] = true
	c.taken[_outcome] = true
	for id in ["5.1", "5.2", "5.3", "5.4"]:
		if GameState.has_seen(id):
			c.seen[id] = true
	var rel: int = GameState.flags.get("hn_rel", 0)
	var rel_names := {-2: "UI_REL_ENEMY", -1: "UI_REL_COLD", 0: "UI_REL_NEUTRAL", 1: "UI_REL_FRIEND", 2: "UI_REL_PARTNER"}
	c.footer_lines = [
		tr("UI_FLOW_STATS") % GameState.telsiz_bag + "     ·     " + tr("UI_FLOW5_STATS") % [tr(rel_names[rel]), int(GameState.flags.get("buro_baskisi", 0)), _suspicion],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW5_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if not _busy:
		if phase == "protect":
			if id == "machine" and machine == "sealed" and not _done.has("seal"):
				p = tr("UI_PROMPT5_SEAL")
			elif id == "machine" and not _done.has("dismantled") and (machine == "free" or _done.has("seal")):
				p = GameState.tr_pad("UI_QTE5_UNSCREW") if _sokuyor else tr("UI_PROMPT5_DISMANTLE")
			elif id.begins_with("part:") and _carrying == "":
				p = tr("UI_PROMPT5_PICK") % tr(PART_NAMES[id])
			elif id == "hatch":
				p = tr("UI_PROMPT5_DROP") if _carrying != "" else tr("UI_PROMPT5_EMPTY")
			elif id.begins_with("spot:") and not id in _searched:
				p = tr("UI_PROMPT5_SEARCH")
		elif phase == "to_radio" and id == "radio_set":
			p = tr("UI_PROMPT5_RADIO")
		if id == "radio_old":
			p = tr("UI_PROMPT3_LOOK")
	if _ipucu != "" and phase == "protect":      # ipucu ile istem birbirini ezmesin
		p = _ipucu if p == "" else p + "\n" + _ipucu
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if _busy:
		return
	if phase == "protect":
		if id == "machine" and machine == "sealed" and not _done.has("seal"):
			_seal()
		elif id == "machine" and not _done.has("dismantled") and (machine == "free" or _done.has("seal")):
			_dismantle()
		elif id.begins_with("part:"):
			_pick_part(id)
		elif id == "hatch":
			_drop_part()
		elif id.begins_with("spot:"):
			_search(id)
	elif phase == "to_radio" and id == "radio_set":
		_start_tuning()
	if id == "radio_old":
		hud.bark("SPK_RADIO", "D5_RADIO_02" if "chickpeas" in GameState.bag else "D5_RADIO_02_NOLEB", 4.0)
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

func _h(key: String) -> void:
	await hud.say("SPK_HIKMET", key)


func _say(speaker: String, key: String) -> void:
	await hud.say(speaker, key)


func _wait(s: float) -> void:
	if GameState.autotest:
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Işık uyarısı süreyle değil, oyuncu ışığı bir kez savuşturunca (ya da makineyi sökmeye başlayınca) gider
func _isik_ipucu() -> void:
	if GameState.autotest:
		return
	var yazi := tr("UI_HINT5_BEAM")
	_ipucu = yazi
	_on_focus(player.focus_id)
	var gordu := false
	while phase == "protect" and _ipucu == yazi and not _sokuyor:
		await get_tree().process_frame
		if _light_t > 0.05:
			gordu = true
		elif gordu and _light_t <= 0.0:
			break
	if _ipucu == yazi and hud:
		_ipucu = ""
		_on_focus(player.focus_id)


func _flash_prompt(text: String, seconds: float) -> void:
	_ipucu = text
	_on_focus(player.focus_id)
	await _wait(seconds)
	if _ipucu == text and hud:
		_ipucu = ""
		_on_focus(player.focus_id)


# ================================================================ otomatik test

func _autotest_report() -> void:
	var expected: String = {"": "5.1", "next": "5.1", "call": "5.3", "confiscated": "5.2", "sealed": "5.1", "noradio": "5.4"}[GameState.autotest_variant]
	var ok := _outcome == expected
	if GameState.autotest_variant == "sealed" and not GameState.flags.get("seal_bypassed", false):
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen sonuç %s, gelen %s" % [expected, _outcome])
	if GameState.chapter_outcomes.get(5, "") != _outcome:
		ok = false
	print("AUTOTEST %s chapter=5 variant=%s machine=%s outcome=%s telsiz=%d rel=%d" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, machine, _outcome, GameState.telsiz_bag, int(GameState.flags.get("hn_rel", 0))])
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
	# 1. Dışarıda minibüs
	player.gravity_on = false
	player.global_position = Vector3(-3.0, 0.2, Garage.D / 2.0 + 13.5)
	player.face(Vector3(0.6, 1.4, Garage.D / 2.0 + 5.5))
	hud.bark("SPK_HIKMET", "D5_H_01", 30.0)
	await _shot("c5_01_minibus.png")
	# 2. İçeride projektör
	player.gravity_on = true
	hud.set_cinematic(false)
	player.show_remote(true)
	player.global_position = Vector3(-1.6, 0.05, -0.8)
	player.face(Vector3(1.0, 0.9, 2.6))
	_t = 1.2
	hud.set_objective(tr("UI_OBJ5_HIDE") % 0, null, 0.4, _part_spots())
	hud.bark("SPK_VAN", "D5_V_1", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c5_02_projektor.png")
	# 3. Sökülen makine ve bodrum kapağı
	GameState.autotest = true
	await _dismantle()
	GameState.autotest = false
	hud.set_fade(0.0)
	player.global_position = Vector3(-0.9, 0.05, 1.6)
	player.face(Vector3(-1.2, 0.2, -0.6))
	hud.set_objective(tr("UI_OBJ5_CARRY") % tr("UI_PART_ANTENNA"), hud.spot("hatch"), 0.4)
	hud.bark("SPK_HIKMET", "D5_H_PICK_ANTENNA", 30.0)
	await _shot("c5_03_sakla.png")
	# 4. Telsiz frekansı
	player.global_position = Vector3(-2.4, 0.05, -0.35)
	player.face(Vector3(-3.35, 1.05, -0.35))
	hud.set_objective("")
	var tn := RadioTuner.new()
	tn.label_text = tr("UI_TUNER")
	tn.hint_text = tr("UI_TUNER_HINT")
	tn.freq = 102.6
	tn.target = 103.7
	tn.lock = 0.4
	tn.time_left = 0.55
	hud.add_child(tn)
	var vp := get_viewport().get_visible_rect().size
	tn.position = Vector2((vp.x - tn.size.x) / 2.0, vp.y * 0.1)
	hud.bark("SPK_HIKMET", "D5_H_TUNE", 30.0)
	await _shot("c5_04_frekans.png")
	tn.queue_free()
	# 5. 1977
	hud.set_objective("")
	_beam_on = false
	player.global_position = Vector3(-2.2, -0.35, -0.9)
	player.face(Vector3(-3.35, 1.0, -0.35))
	hud.bark("SPK_HIKMET", "D5_H_CONF_3", 30.0)
	await _shot("c5_05_1977.png")
	# 6. Akış şeması
	_outcome = "5.1"
	GameState.seen_outcomes["5.4"] = true
	hud.add_child(_make_chart())
	await _shot("c5_06_akis.png")
	get_tree().quit()


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec
