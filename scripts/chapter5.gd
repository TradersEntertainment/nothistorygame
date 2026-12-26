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
		var sapma := -sin(_t * 0.42) * 0.35      # içerideki ışıkla aynı yana
		_van_light.rotation.y = sapma
		if _projektor:
			_projektor.rotation.y = sapma      # kafanın yüzü +x, araç 90° dönük: cam kepenge bakar (sokak boyunca yana bakıyordu)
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
	if _itirafta:
		_mandal_adim(delta)
	if _kordonda:
		_kordon()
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
		garage.panel_catlat()      # Bölüm 1'de tekmelenen cam burada da çatlak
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
		if machine == "confiscated":      # telsizi makine besliyordu: yedek kumanda bağlanana dek ekranı ölü
			_telsiz_ekrani(false)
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
	_kadran_kur()
	Props.interactable(garage, "sabit_hat", Vector3(0.5, 0.45, 0.5), TELEFON + Vector3(0, 0.12, 0))
	if machine == "confiscated":
		if Esya.acik():
			_kutu_kur(Vector3(-3.4, 0.90, 0.5))
			_takvim_ayir()
		else:
			Props.cyl(garage, 0.12, 0.1, Vector3(-3.4, 0.95, 0.5), Color("2f5fa8"), Vector3.ZERO, 12)
			Props.cyl(garage, 0.125, 0.02, Vector3(-3.4, 1.01, 0.5), Color("c49a45"), Vector3.ZERO, 12)
		Props.interactable(garage, "spot:tin", Vector3(0.4, 0.4, 0.4), Vector3(-3.4, 1.0, 0.5))
		Props.interactable(garage, "spot:calendar", Vector3(0.3, 0.8, 0.7), Vector3(-3.85, 1.75, 2.2))
		Props.interactable(garage, "spot:tv", Vector3(0.6, 0.5, 0.6), Vector3(3.6, 2.29, -1.0))
		if Esya.acik():
			_terlik_n = Node3D.new()
			_terlik_n.position = Vector3(-1.75, 0.005, -0.4)
			_terlik_n.rotation_degrees.y = 30.0
			garage.add_child(_terlik_n)
			Esya.terlik(_terlik_n, Vector3.ZERO, 0.0)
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
	if _sokak:
		_kahve_kapat()
	# Minibüs. G26b (DÜZELTME 22): Bölüm 8'deki modelli minibüsün aynısı (HardwareStore.build_van; kutu minibüs yerine)
	var van := Vector3(1.8, 0, z0 + 6.5) if not yeni else VAN      # yeni sokakta kepengin önündeki boş park yeri
	var arac := HardwareStore.build_van(out, van, 90.0)
	_projektor = arac.get_node_or_null("Projektor") as Node3D
	_van_light = SpotLight3D.new()
	_van_light.position = van + Vector3(0, 2.3, -0.7)
	if _projektor:      # ışık tavandaki projektörün camından çıkar
		_van_light.position = arac.transform * (_projektor.position + Vector3(0.22, 0.24, 0))
		_isin_kur()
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
	# Işığın girdiği yer: kepengin alt aralığında parlayan çizgi ve çevresine taşan pus (içeri bakınca ışığın kapıdan geldiği belli olmuyordu)
	var ks := Shader.new()
	ks.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float yan = pow(max(1.0 - abs(UV.x * 2.0 - 1.0), 0.0), 1.4);
	float dip = 1.0 - UV.y;
	float cizgi = smoothstep(0.94, 0.985, UV.y);
	ALBEDO = vec3(0.70, 0.80, 1.0);
	ALPHA = yan * (cizgi * 0.95 + 0.30 * pow(1.0 - dip, 5.0));
}"""
	var km := ShaderMaterial.new()
	km.shader = ks
	var kq := QuadMesh.new()
	kq.size = Vector2(1.9, 0.62)
	var kn := MeshInstance3D.new()
	kn.name = "KepenkSizinti"
	kn.mesh = kq
	kn.material_override = km
	kn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kn.position = Vector3(0, 0.30 - 0.045, Garage.D / 2.0 - 0.10)
	_serit.add_child(kn)


## Projektörden kepenge uzanan ışık konisi: dış karede minibüsün garajı taradığı okunsun
func _isin_kur() -> void:
	var sh := Shader.new()
	sh.code = preload("res://scripts/level/garaj_model.gd").KOD_HAVA
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("renk", Color("cfe0ff"))
	m.set_shader_parameter("guc", 0.34)
	m.set_shader_parameter("koni", 1.0)
	var k := CylinderMesh.new()
	k.top_radius = 0.15
	k.bottom_radius = 0.92
	k.height = 2.75
	k.radial_segments = 40
	k.rings = 1
	k.cap_top = false
	k.cap_bottom = false
	var mil := Node3D.new()
	mil.position = Vector3(0.186, 0.24, 0)
	mil.rotation_degrees.z = -8.0
	_projektor.add_child(mil)
	var mi := MeshInstance3D.new()
	mi.name = "ProjektorIsini"
	mi.mesh = k
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(k.height * 0.5, 0, 0)
	mi.rotation.z = PI * 0.5
	mil.add_child(mi)


## Saat dört: kıraathane kapalı. Camının önüne tamirhanenin kepenginin eşi iner; ıslak yoldaki yansıması da (pişmiş görüntü) yanındaki
## manavın kapalı kepengiyle örtülür
func _kahve_kapat() -> void:
	var kok := _sokak.get_node_or_null("Sokak") as Node3D
	if kok == null or GameState.autotest:
		return
	var kp := kok.get_node_or_null("S_kepenk") as MeshInstance3D
	if kp:
		var y := kp.duplicate() as MeshInstance3D
		y.name = "KahveKepenk"
		kok.add_child(y)
		y.transform = Transform3D(Basis.from_scale(Vector3(3.56 / 4.5, 2.26 / 2.5, 1.0)), Vector3(6.385, 0.24, 3.31))
		var o := preload("res://scripts/level/ofis.gd").new()      # kepengin sarıldığı kutu
		o.kutu(Transform3D(Basis(), Vector3(6.385, 2.57, 3.25)), Vector3(3.62, 0.20, 0.30), 0.02, Color("2c332f"), "parlak")
		o.kur(_sokak)
	var yeni := {}
	for q: Array in [["yn_dukkan", Rect2(0.6700, 0.8450, 0.0840, 0.1500), Rect2(0.4870, 0.8330, 0.1170, 0.1480)], ["yn_cephe", Rect2(0.6590, 0.9290, 0.0380, 0.0670), Rect2(0.5720, 0.9270, 0.0550, 0.0650)]]:
		var dk := load("res://assets/models/g/mekan_b1/sokak/%s.webp" % q[0]) as Texture2D
		var im := dk.get_image() if dk else null
		if im == null or im.is_empty():
			continue
		if im.is_compressed():
			im.decompress()
		im.clear_mipmaps()
		var bo := Vector2(im.get_size())
		var al := Rect2i(Rect2((q[1] as Rect2).position * bo, (q[1] as Rect2).size * bo))
		var ko := Rect2i(Rect2((q[2] as Rect2).position * bo, (q[2] as Rect2).size * bo))
		var pr := im.get_region(al)
		pr.resize(ko.size.x, ko.size.y, Image.INTERPOLATE_BILINEAR)
		im.blit_rect(pr, Rect2i(Vector2i.ZERO, ko.size), ko.position)
		im.generate_mipmaps()
		yeni[q[0]] = ImageTexture.create_from_image(im)
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m == null:
			continue
		for ad: String in yeni:
			if m.get_shader_parameter(ad) != null:
				m.set_shader_parameter(ad, yeni[ad])
		if str(n.name).begins_with("S_cam"):
			m.set_shader_parameter("kahve", Vector4(4.66, 4.67, 0.35, 0.36))      # camdaki sıcak buğu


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
	if machine != "confiscated":
		_ag_hazirla()      # makinenin ağı karanlıkta öbeklere ayrılır: ilk E'de takılma olmasın
	hud.marker.hide_near = 1.2      # garaj 8x6 m: 4 metrede sönen işaret hiç görünmüyordu
	# Işık soldan başlar: oyuncu önce geçtiğini görür. Hedef yazıldığı an E de ışık da çalışır (20 sn söz bitene dek ikisi de ölüydü)
	_t = -PI * 0.5 / 0.42
	_caught_cd = 2.0
	phase = "protect"
	player.frozen = false
	_update_objective()
	_isik_ipucu()
	await hud.fade_to(0.0, 0.8)
	# Dünya Tolga'nın 1453'e götürdüğüyle kıpırdar: leblebi yoksa radyo sigortaya kayar
	var leb := "" if "chickpeas" in GameState.bag else "_NOLEB"
	var acilis := [["SPK_RADIO", "D5_RADIO_01" + leb], ["SPK_HIKMET", "D5_H_03" + leb + ("_CONF" if machine == "confiscated" else "")]]      # el konduysa makine değil yedek kumanda
	# Neden saklıyor? Nihat dokunmadı (ya da mühürledi), ama kapıdaki minibüs Nihat değil: Büro kuralla gelir (5.3 telefonu doğrular)
	if machine == "free":
		acilis.append(["SPK_HIKMET", "D5_H_WHY_FREE"])
	elif machine == "sealed":
		acilis.append(["SPK_HIKMET", "D5_H_WHY_SEALED"])
	_soz(acilis)
	# Koru ve sakla
	if GameState.autotest:
		await _soz_bitti()
		await _auto_protect()
	while not _done.has("protect"):
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	# Telsiz
	phase = "to_radio"
	hud.set_objective(tr("UI_OBJ5_RADIO2" if machine == "confiscated" else "UI_OBJ5_RADIO"), hud.spot("radio_set"), 0.4)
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
		hud.set_objective(tr("UI_OBJ5_STASH") % _hidden_parts, null, 0.4, _part_spots())


## Oyuncu serbestken akan sözler tek sırada, yazıldığı sırayla söylenir; E o sürede işindir. Satır: [konuşan, anahtar, geçerli mi (isteğe bağlı)].
## Yalnız işi anlatan söz, iş çoktan bittiyse atlanır (sökülmüş makinenin başında "sökmem lazım" denmesin).
var _sozler: Array = []
var _soz_akiyor := false


## one: o anda yapılan işin sözü. Sıranın sonuna değil başına girer, o anki satır bitince söylenir (söküm yönergesi yine önde kalır)
func _soz(satirlar: Array, one := false) -> void:
	if one:
		_sozler = _sozler.filter(func(l: Array) -> bool: return l[1] != satirlar[0][1])      # aynı parça yeniden alınınca söz iki kez sıraya girmesin
		var y := 1 if not _sozler.is_empty() and _sozler[0][1] == "D5_H_DISMANTLE2" else 0
		for i in satirlar.size():
			_sozler.insert(y + i, satirlar[i])
	else:
		_sozler.append_array(satirlar)
	if _soz_akiyor:
		return
	_soz_akiyor = true
	while not _sozler.is_empty():
		var l: Array = _sozler.pop_front()
		if l.size() > 2 and not GameState.autotest and not (l[2] as Callable).call():
			continue
		await hud.soz_akisi([[l[0], l[1]]], {"is": true})
		if not is_inside_tree():
			return
	_soz_akiyor = false


func _soz_bitti() -> void:
	while _soz_akiyor:
		await get_tree().process_frame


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


## Işığa yakalanan Hikmet elindeki parçayı bırakır: parça ayağının dibine düşer, seker, geldiği yere (platforma) doğru biraz yuvarlanır.
## İşareti orada çıkar; yeniden eğilip alması gerekir (parça havada uçup eski yerine dönüyordu).
func _drop_back() -> void:
	var id := _carrying
	_carrying = ""
	if _held and is_instance_valid(_held):
		_held.queue_free()
	var node: Node3D = _parts[id]
	var goz := player.camera.global_transform
	var ileri := -goz.basis.z
	ileri = Vector3(ileri.x, 0, ileri.z).normalized()
	var el_yeri := goz.origin + ileri * 0.45 + Vector3(0, -0.5, 0)
	var yer := _acik_yer(player.global_position + ileri * 0.55)
	var ev := Vector3(Garage.PLATFORM_POS.x, 0, Garage.PLATFORM_POS.z)
	var uzak := Vector2(ev.x - yer.x, ev.z - yer.z).length()
	var son := _acik_yer(yer.move_toward(ev, clampf(uzak - 0.5, 0.0, 1.3)))
	node.global_position = el_yeri
	node.visible = true
	var duz := node.rotation
	var dus := create_tween()
	dus.tween_method(func(k: float) -> void:
		if is_instance_valid(node):
			node.global_position = Vector3(lerpf(el_yeri.x, yer.x, k), lerpf(el_yeri.y, 0.0, k * k), lerpf(el_yeri.z, yer.z, k)), 0.0, 1.0, _d(0.34))
	dus.tween_callback(func() -> void:
		Audio.sfx("land_pot", -6.0, 0.8)
		Vfx.dust(garage, yer + Vector3(0, 0.05, 0), 0.2))
	dus.tween_method(func(k: float) -> void:
		if is_instance_valid(node):
			node.global_position = yer.lerp(son, k) + Vector3(0, 0.22 * absf(sin(PI * minf(k * 1.6, 1.0))) * (1.0 - k), 0)
			node.rotation = duz + Vector3(0, k * TAU * 0.6, 0), 0.0, 1.0, _d(0.7)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for c in node.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 2
	get_tree().create_timer(3.6, false).timeout.connect(func() -> void:
		if _carrying == "" and node.visible:      # parça çoktan yeniden elindeyse "yeniden alacağım" denmez
			hud.bark("SPK_HIKMET", "D5_H_DROPPED", 3.0))
	_update_objective()


## Düşen parça duvara, tezgâha, rafa ve kapağın üstüne girmez
func _acik_yer(p: Vector3) -> Vector3:
	var q := Vector3(clampf(p.x, -2.5, 2.6), 0.0, clampf(p.z, -2.1, 2.5))
	var kd := Vector2(q.x - _hatch.position.x, q.z - _hatch.position.z)
	if absf(kd.x) < 0.95 and absf(kd.y) < 0.75:
		q.x = _hatch.position.x + 1.0
	if Vector2(q.x + 2.2, q.z + 0.9).length() < 0.6:      # sandalye
		q.x = -1.55
	return q


## Dördüncü yakalanmada Büro'dan biri kapıyı çalar... ve yanlış garajı çaldığını söyler.
func _knock() -> void:
	await get_tree().create_timer(3.6, false).timeout
	# Bu sırada telsiz ayarı ya da bodrum sahnesi sürüyorsa önce o bitsin; kilitler birbirini ezmesin
	while _busy:
		await get_tree().process_frame
	if phase in ["confession", "phone", "son", "done"]:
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
	hud.set_prompt("")
	_soz([["SPK_HIKMET", "D5_H_SEAL"]])      # söz işi bekletmez: Hikmet söylerken bantlar
	var m := garage.get_node("Zamanator") as Node3D
	# Mührün tam üstüne, çapraz koli bandı: mühür bozulmadı, sadece "askıya alındı"
	player.show_prop("tape", 3.2)          # bant elde (el boşken sarılıyordu)
	await _wait(0.8)
	for a in [-35.0, 35.0]:
		player.hand_gesture("reach")
		Audio.sfx("paper_tear", -8.0, 0.8)
		Props.box(m, Vector3(2.35, 0.1, 0.02), Vector3(0, 1.25, 1.15), Garage.C_TAPE, Vector3(0, 0, a + 5.0))
		await _wait(0.7)
	GameState.flags["seal_bypassed"] = true
	_done["seal"] = true
	_soz([["SPK_HIKMET", "D5_H_SEAL2"]])
	_update_objective()
	player.frozen = false
	_busy = false
	_on_focus(player.focus_id)


## Söküm oyuncunun elinde: makinenin başında E basılı tutulur, parçalar tek tek iner. Oyuncu serbesttir; ışık gelince bırakıp
## çekilir, dönünce kaldığı yerden sürer. (Eskiden bir tuşla bütün makine kendi kendine küçülüyordu.)
func _dismantle() -> void:
	if _sokuyor:
		return
	_soz([["SPK_HIKMET", "D5_H_DISMANTLE", func() -> bool: return not _done.has("dismantled")]])      # söz sökerken akar (makine sözün bitmesini bekliyordu)
	var m := garage.get_node("Zamanator") as Node3D
	player.show_prop("screwdriver", 900.0)      # tornavida elde: parçalar elle sökülür (yalnız el uzanıyordu)
	_sokum_gruplari(m)
	_sokum_k = 0.0
	_sokum_i = 0
	_sokuyor = true
	_on_focus(player.focus_id)
	while _sokum_i < _gruplar.size():
		await get_tree().process_frame
	_sokuyor = false
	hud.set_red_progress(0.0)
	hud.set_prompt("")
	player.drop_prop()                         # tornavida iner
	Audio.sfx("paper_tear", -10.0, 0.7)
	_no_collide(m)
	_no_collide(garage.panel_node)
	garage.machine_light.visible = false       # odaya vuran turkuaz da söner
	if _makine_kutu:      # görünmez kutu parçaların önünü kapatıyordu
		_no_collide(_makine_kutu)
		if _makine_kutu is CollisionObject3D:
			(_makine_kutu as CollisionObject3D).collision_layer = 0
	for id in PARCA_YERI:      # öbeği kurulmayan (testte tek ağ) parça da yerinde olsun
		_parca_cikar(id)
	for id in _parts:
		Props.interactable(_parts[id], id, Vector3(0.9, 0.6, 0.9), Vector3(0, 0.25, 0))
	Props.interactable(_hatch, "hatch", Vector3(1.1, 0.5, 0.9), Vector3(0, 0.2, 0))
	_done["dismantled"] = true
	_soz([["SPK_HIKMET", "D5_H_DISMANTLE2", func() -> bool: return _hidden_parts == 0]], true)      # ne yapılacağını söyler: açıklamalardan önce
	_update_objective()
	await _wait(0.4)
	m.visible = false
	garage.panel_node.visible = false


## Saklanacak parça kendi öbeği sökülünce, takılı olduğu yerden kopup kaidenin üstüne düşer; kaide sökülünce yere iner.
## (Üç parça iş bitince aynı anda yoktan büyüyordu.)
const PARCA_YERI := {"part:ring": Vector3(-0.4, 0.0, 0.2), "part:panel": Vector3(0.45, 0.0, 0.35), "part:antenna": Vector3(0.1, 0.0, -0.45)}
const PARCA_TAKILI := {"part:ring": Vector3(0.0, 1.0, 0.0), "part:panel": Vector3(1.55, 1.15, 0.6), "part:antenna": Vector3(0.0, 2.6, -0.3)}
const KAIDE_USTU := 0.135


func _parca_cikar(id: String) -> void:
	if _parts.has(id):
		return
	var n := Node3D.new()
	garage.add_child(n)
	match id:
		"part:ring":
			Props.ring(n, 0.42, 0.52, Vector3(0, 0.05, 0), Color("9aa3ad"))
			Props.box(n, Vector3(0.14, 0.14, 0.14), Vector3(0.47, 0.05, 0), Garage.C_TAPE)
			_part_model(id, n, Transform3D(Basis(Vector3.UP, deg_to_rad(-35.0)), Vector3(0, 0.032, 0)))
		"part:panel":
			Props.box(n, Vector3(0.5, 0.12, 0.35), Vector3(0, 0.06, 0), Color("3d4450"))
			Props.box(n, Vector3(0.3, 0.02, 0.1), Vector3(0, 0.13, -0.05), Color("0f1a14"))
			Props.label(n, "14:53", Vector3(0, 0.145, -0.05), 20, Color("6ff2c8"), Vector3(-90, 0, 0), 0.26)
			_part_model(id, n, Transform3D(Basis(Vector3.UP, deg_to_rad(12.0)), Vector3(0, 0.039, 0)))
		_:
			Props.cyl(n, 0.12, 0.45, Vector3(0, 0.22, 0), Color("8d949e"), Vector3(0, 0, 70), 8, 0.35)
			Props.ball(n, 0.08, Vector3(0.28, 0.12, 0), Color("ff5a4a"), Vector3.ONE, 8, 1.5)
			# yan yatar: tabanının ve huninin kenarı yerde (eksen 12° kalkık)
			_part_model(id, n, Transform3D(Basis(Vector3.BACK, deg_to_rad(-78.0)), Vector3(0, 0.061, 0)))
	_parts[id] = n
	var son: Vector3 = Garage.PLATFORM_POS + PARCA_YERI[id]
	var kaide := _sokum_i < _gruplar.size()      # kaide hâlâ duruyor: üstüne konur
	if kaide:
		son.y = KAIDE_USTU
	if GameState.autotest:
		n.position = son
		return
	var ilk: Vector3 = Garage.PLATFORM_POS + PARCA_TAKILI[id]
	n.position = ilk
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(n):
			n.position = Vector3(lerpf(ilk.x, son.x, k), lerpf(ilk.y, son.y, k * k), lerpf(ilk.z, son.z, k)), 0.0, 1.0, 0.36)
	tw.tween_callback(func() -> void: Audio.sfx("land_pot", -10.0, 1.2))
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(n):
			n.position = son + Vector3(0, 0.07 * sin(PI * k), 0), 0.0, 1.0, 0.18)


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
	_parca_sozu(id)
	hud.set_objective(tr("UI_OBJ5_CARRY") % tr(PART_NAMES[id]), hud.spot("hatch"), 0.4)


var _son_parca := ""


## Parçanın sözü sıranın başına girer; arkasından başka parça alındıysa ya da iş bittiyse söylenmez (panel eldeyken halka anlatılıyordu)
func _parca_sozu(id: String) -> void:
	_son_parca = id
	_soz([["SPK_HIKMET", "D5_H_PICK_" + id.trim_prefix("part:").to_upper(), func() -> bool: return _son_parca == id and _hidden_parts < 3]], true)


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
	_soz([["SPK_HIKMET", "D5_H_HIDDEN"]])      # telsize yürürken söyler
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


## Makinenin ağları elle sökülecek öbeklere ayrılır: halkalar, üst kiriş, sol sütun, sağ sütun, 14:53 konsolu, kaide.
## Gövde tek ağ (88 bin üçgen); üçgenler orta noktalarının yerine göre bölünür, sütunlar ve kiriş zaten ayrı parçalar.
## Her öbek kendi ortasına çöker; halka, kiriş ve konsol inince saklanacak parça çıkar.
const SOKUM_SURE := 4.75      # bütün söküm (sn): öbek sayısı değişse de aynı


func _sokum_gruplari(m: Node3D) -> void:
	var halka: Array = []
	var ust: Array = []
	var sol: Array = []
	var sag: Array = []
	var taban: Array = []
	_ag_hazirla()
	if not _ag_parca.is_empty():
		(m.get_node("M_makine") as Node3D).visible = false
		var hedef := [ust, sol, sag, taban]
		for k in 4:
			(_ag_parca[k] as Node3D).visible = true
			(hedef[k] as Array).append(_ag_parca[k])
	for c: Node in m.get_children():
		var n := c as Node3D
		if n == null or not n.visible or n is CollisionObject3D or n in _ag_parca:
			continue
		if n is MeshInstance3D and n.name == "M_levha":      # gerilim levhası sağ sütunda asılı
			sag.append(n)
		elif n.position.y > 2.4:
			ust.append(n)
		elif n is MeshInstance3D and n.name == "M_makine":
			taban.append(n)
		elif absf(n.position.x) > 1.0:      # ışıklı tüpün halesi, ibreler: kendi sütunuyla iner (havada asılı kalıyorlardı)
			(sol if n.position.x < 0.0 else sag).append(n)
		else:
			halka.append(n)
	_gruplar = []
	var orta := Garage.PLATFORM_POS
	for g: Array in [["part:ring", halka, null], ["part:antenna", ust, orta + Vector3(0, 0, -0.3)], ["", sol, orta + Vector3(-1.38, 0, -0.3)], ["", sag, orta + Vector3(1.38, 0, -0.3)],
			["part:panel", [garage.panel_node], garage.panel_node.position], ["", taban, orta]]:
		if not (g[1] as Array).is_empty():
			_gruplar.append(g)


## Gövde ağının dört öbeği [üst, sol sütun, sağ sütun, kaide]; gizli hazırlanır, söküm başlayınca bütün gövdenin yerini alır
var _ag_parca: Array = []


func _ag_hazirla() -> void:
	if not _ag_parca.is_empty() or GameState.autotest:
		return
	var g := garage.get_node("Zamanator/M_makine") if garage.has_node("Zamanator/M_makine") else null
	if g is MeshInstance3D and (g as MeshInstance3D).mesh is ArrayMesh:
		_ag_parca = _ag_bol(g)
		for n: Node3D in _ag_parca:
			n.visible = false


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
			elif absf(o.x) > 1.0 and (o.y > 0.4 or (absf(o.x) > 1.14 and absf(o.z + 1.9) < 0.34)):      # cam tüpler de sütunla; kaidenin kenarı kaidede kalır
				if o.x < 0.0:
					p1.append_array(uc)
				else:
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
	_sokum_k += delta / (0.05 if GameState.autotest else SOKUM_SURE / _gruplar.size())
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
	if g[0] != "":
		_parca_cikar(g[0])
	elif _sokum_i == _gruplar.size():      # kaide söküldü: üstündeki parçalar yere iner
		for id in _parts:
			var p: Node3D = _parts[id]
			var tw := create_tween()
			tw.tween_property(p, "position:y", 0.0, _d(0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Audio.sfx("land_pot", -8.0, randf_range(0.7, 0.9))
	player.shake(0.12)
	for n: Node3D in g[1]:
		_parca_iner(n, g[2])


## Sökülen parça kendi yerinde çöker: kendi ortasına toplanıp yere iner, toz kalkar (odanın ortasına doğru küçülüyordu)
func _parca_iner(n: Node3D, merkez: Variant = null) -> void:
	var orta := n.global_position
	if merkez != null:      # sütun kendi dibine çöker (duvara giden kablosu ortalamayı yana çekiyordu)
		orta = garage.to_global(merkez)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			orta.y = maxf(orta.y, (n.global_transform * Vector3(0, (n as MeshInstance3D).mesh.get_aabb().position.y, 0)).y)
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh:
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
	if _busy:
		return
	_bip_t -= delta
	if _bip_t > 0.0:
		return
	var d := player.global_position.distance_to(_bip_d.global_position - Vector3(0, _bip_d.position.y, 0))
	_bip_t = lerpf(0.45, 2.6, clampf((d - 0.8) / 5.5, 0.0, 1.0))
	Audio.sfx_at("radio_beep", _bip_d, -12.0 if hud.is_talking() else -4.0, 1.35)      # söz sürerken kısık: ipucu hiç susmaz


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
	_kipirdat(id)
	await _wait(0.6)
	if id != _kumanda_yeri:
		# Sözünü söylerken öbür yere yürür, orayı da arar (her yanlış yerde 6-8 sn kilitliydi); arkada kalan yerin sözü düşer
		_soz([["SPK_HIKMET", "D5_H_SPOT_" + key, func() -> bool: return not _done.has("protect") and (key == "CALENDAR" or _searched.back() == id)]])
	else:
		# Bulunan kumanda önce ele gelir, sonra adı söylenir (iki söz boyunca el boştu); telsize yürürken sürer
		Audio.sfx("radio_beep", -10.0, 1.2)
		GameState.flags["backup_remote"] = true
		player.set_holding_remote(true)
		player.hand_gesture("show")
		_soz([["SPK_HIKMET", "D5_H_FOUND_" + key], ["SPK_HIKMET", "D5_H_FOUND"]])
		await _wait(1.0)
		_done["protect"] = true
	player.frozen = false
	_busy = false


var _kapak_n: Node3D          # kurabiye kutusunun kapağı (menteşe arka kenarda)
var _takvim_n: Node3D         # duvardaki 1977 takvimi (üst kenarından asılı)
var _takvim_iz: MeshInstance3D
var _terlik_n: Node3D


## Kurabiye kutusu: kapağı ayrı düğümde, içinde dikiş seti (makaralar, iğnelik)
func _kutu_kur(p: Vector3) -> void:
	var k := Node3D.new()
	k.position = p
	garage.add_child(k)
	Esya.kurabiye(k, Vector3.ZERO)
	if GameState.autotest:
		return
	var o := preload("res://scripts/level/ofis.gd").new()
	o.torna(Transform3D(), [[0.1165, 0.0735], [0.1165, 0.008], [0.0, 0.008]], Color("8f9aa8"), 30, "parlak")
	for q: Array in [[Vector3(0.04, 0.008, 0.03), "c8323a"], [Vector3(-0.03, 0.008, 0.055), "e8d9a0"], [Vector3(0.055, 0.008, -0.035), "3a6ab0"], [Vector3(-0.06, 0.008, -0.01), "2f7a4a"]]:
		var t := Transform3D(Basis(), q[0])
		o.torna(t, [[0.0, 0.0], [0.016, 0.0], [0.016, 0.004], [0.012, 0.006], [0.012, 0.030], [0.016, 0.032], [0.016, 0.036], [0.0, 0.036]], Color(str(q[1])), 14)
	o.torna(Transform3D(Basis(), Vector3(-0.005, 0.008, -0.045)), [[0.0, 0.0], [0.026, 0.0], [0.030, 0.014], [0.020, 0.030], [0.0, 0.034]], Color("a8283a"), 16)
	var ic := Node3D.new()
	k.add_child(ic)
	o.kur(ic)
	_kapak_n = Node3D.new()
	_kapak_n.position = Vector3(-0.122, 0.074, 0)
	k.add_child(_kapak_n)
	for mi: MeshInstance3D in k.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D):
		_ag_kes(mi, _kapak_n, func(v: Vector3) -> bool: return v.y > 0.0732)


## Takvim duvardaki kâğıtlarla tek ağda: üçgenleri ayrılıp üst kenarından asılı düğüme geçer
func _takvim_ayir() -> void:
	var af := garage.get_node_or_null("M_afis") as MeshInstance3D
	if af == null or GameState.autotest:
		return
	_takvim_n = Node3D.new()
	_takvim_n.position = Vector3(-3.983, 2.065, 2.2)
	garage.add_child(_takvim_n)
	_ag_kes(af, _takvim_n, func(v: Vector3) -> bool: return v.x < -3.9 and v.z > 1.95 and v.y < 2.1)
	# Altındaki duvar pişmiş gölgede simsiyahtı: yaprak kalkınca yıllardır güneş görmemiş, çevresinden açık boya görünür
	var q := QuadMesh.new()
	q.size = Vector2(0.475, 0.675)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("a87441")
	_takvim_iz = MeshInstance3D.new()
	_takvim_iz.mesh = q
	_takvim_iz.material_override = m
	_takvim_iz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_takvim_iz.position = Vector3(-3.984, 1.7175, 2.2)
	_takvim_iz.rotation_degrees.y = 90.0
	_takvim_iz.visible = false
	garage.add_child(_takvim_iz)


## Ağın koşula uyan üçgenlerini hedef düğümün altına ayırır (dünyadaki yerleri değişmez)
func _ag_kes(mi: MeshInstance3D, hedef: Node3D, uyar: Callable) -> void:
	if not mi.mesh is ArrayMesh:
		return
	var kalan := ArrayMesh.new()
	var giden := ArrayMesh.new()
	for y in mi.mesh.get_surface_count():
		var d := mi.mesh.surface_get_arrays(y)
		if d.is_empty():
			return
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if d[Mesh.ARRAY_INDEX] != null:
			ix = d[Mesh.ARRAY_INDEX]
		if ix.is_empty():
			ix = PackedInt32Array(range(v.size()))
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var uc := PackedInt32Array([ix[i], ix[i + 1], ix[i + 2]])
			if uyar.call((v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0):
				b.append_array(uc)
			else:
				a.append_array(uc)
		for q: Array in [[a, kalan], [b, giden]]:
			if not (q[0] as PackedInt32Array).is_empty():
				var e := d.duplicate()
				e[Mesh.ARRAY_INDEX] = q[0]
				(q[1] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e)
	if giden.get_surface_count() == 0:
		return
	var yn := MeshInstance3D.new()
	yn.mesh = giden
	yn.material_override = mi.material_override
	yn.layers = mi.layers
	yn.cast_shadow = mi.cast_shadow
	hedef.add_child(yn)
	yn.global_transform = mi.global_transform
	mi.mesh = kalan


## Bakılan yer kıpırdar: kutunun kapağı kalkar, takvim duvardan aralanır, terlik havalanıp ters düşer, televizyondan toz çıkar
func _kipirdat(id: String) -> void:
	if GameState.autotest:
		return
	match id:
		"spot:tin":
			if _kapak_n:
				Audio.sfx("land_pot", -14.0, 1.5)
				create_tween().tween_property(_kapak_n, "rotation_degrees:z", 112.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"spot:calendar":
			if _takvim_n:
				_takvim_iz.visible = true
				var tw := create_tween()
				tw.tween_property(_takvim_n, "rotation_degrees:z", 58.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_interval(1.4)
				tw.tween_property(_takvim_n, "rotation_degrees:z", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tw.tween_callback(_takvim_iz.hide)
		"spot:tv":
			Vfx.dust(garage, Vector3(3.3, 2.3, -1.0), 0.3)
			Audio.sfx("radio_static", -20.0, 1.4)
		"spot:slipper":
			if _terlik_n:
				var ilk := _terlik_n.transform
				var don := create_tween()
				don.tween_method(func(k: float) -> void:
					if is_instance_valid(_terlik_n):
						var b := ilk.basis * Basis(Vector3.BACK, PI * minf(k * 1.15, 1.0))
						_terlik_n.transform = Transform3D(b, ilk.origin + Vector3(0.10 * k, 0.34 * sin(PI * k) + 0.075 * k, 0.05 * k)), 0.0, 1.0, 0.55)
				don.tween_callback(func() -> void: Audio.sfx("land_pot", -16.0, 1.3))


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
	await Stage.oyuncu_don(player, Vector3(-3.35, 1.05, -0.35), 0.0 if GameState.autotest else 0.25)
	if machine == "confiscated":
		await _kumandayi_bagla()
	player.reach_grab(Vector3(-3.3, 1.0, -0.35))
	_soz([["SPK_HIKMET", "D5_H_TUNE"]], true)      # kadranı çevirirken söyler (sıranın sonunda, frekans bulunduktan sonra geliyordu)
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


## Makine gidince telsizi yedek kumanda besler: yanına konur, ekran canlanır (aranan kumanda bir daha hiç kullanılmıyordu)
func _kumandayi_bagla() -> void:
	player.hand_gesture("reach")
	await _wait(0.2)
	player.set_holding_remote(false)
	var k := Node3D.new()
	k.position = Vector3(-3.16, 0.962, -0.28)
	k.rotation_degrees = Vector3(0, 62, 0)
	garage.add_child(k)
	Props.box(k, Vector3(0.05, 0.022, 0.15), Vector3(0, -0.012, -0.07), Color("1f2229"))
	Props.box(k, Vector3(0.058, 0.035, 0.1), Vector3(0, -0.04, -0.06), Color("7d8794"))
	if EsyaModel.acik():
		EsyaModel.kumanda(k)
	Audio.sfx("land_pot", -14.0, 1.5)
	await _wait(0.35)
	for i in 3:      # ekran iki kez kırpıp açılır
		_telsiz_ekrani(i != 1)
		Audio.sfx("radio_beep", -14.0, 0.8 + 0.2 * i)
		await _wait(0.14)


func _telsiz_ekrani(acik: bool) -> void:
	var e := _telsiz_n.get_node_or_null("TelsizEkran") as Node3D
	if e:
		e.visible = acik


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
	phase = "confession"      # hemen: üçüncü yakalanmanın kapı baskını söz beklenirken itirafın içine giriyordu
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
		_sandalye_kat = int(garage.sandalye_kati.get("collision_layer"))
		garage.sandalye_kati.set("collision_layer", 0)      # gövdesi oyuncuyu yarım metre yana itiyordu: sandalyenin yanında oturuyordu
	player.global_position = Vector3(-2.2, 0.0, -0.9)
	player.face(Vector3(-3.3, 0.8, 0.7))
	player.sit_view(true)
	_telsizi_al()
	player.free_look = true      # otururken başını çevirebilir
	await hud.fade_to(0.0, 0.4)
	await _soz_bitti()           # kalan sözler oturma hazırlığının üstünde akar (ayardan sonra 5-9 sn boş ekranda donuk bekleniyordu)
	# Hikmet yalnız mandal basılıyken söze başlar: elini çekersen susar, sırada bekler
	hud.konusurken_is = true
	hud.set_objective(tr("UI_OBJ5_TALK"))
	_itirafta = not GameState.autotest
	var sozler := []
	if _tuned:
		GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
		sozler.append("D5_H_CONF_0")
	else:
		sozler.append("D5_H_CONF_0_NO")
	if GameState.flags.get("red_after_warranty", false):
		sozler.append("D5_H_CONF_RED")
	for k in sozler + ["D5_H_CONF_1", "D5_H_CONF_2", "D5_H_CONF_3", "D5_H_CONF_4"]:
		await _mandal()
		if k == "D5_H_CONF_0":
			hud.set_signal(GameState.telsiz_bag)
		hud.set_objective("")
		await _h(k)
	_itirafta = false
	hud.konusurken_is = false
	hud.set_prompt("")
	_mandal_birak()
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
	player.free_look = false
	_telsiz_el = null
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
	el.position = TELSIZ_ASAGI
	el.rotation_degrees = Vector3(-10, 12, 4)
	_telsiz_el = el
	_tx = Props.ball(el, 0.006, Vector3(0.0, 0.176, 0.030), Color("ff3b30"), Vector3.ONE, 8, 3.0)      # yayın lambası: mandal basılıyken yanar
	_tx.visible = false


const TELSIZ_ASAGI := Vector3(-0.12, -0.27, -0.46)
const TELSIZ_AGIZDA := Vector3(-0.10, -0.205, -0.40)
var _telsiz_el: Node3D
var _tx: Node3D
var _itirafta := false
var _basili := false           # mandal basılı (oyuncu ya da 15 sn sonra Hikmet'in kendisi)
var _kendi_basar := false
var _mandal_k := 0.0
var _sandalye_kat := 1


## Mandal basılana dek sıradaki söz başlamaz (hiç basmayanı 15 sn sonra beklemez: Hikmet kendisi basar, sonuna dek anlatır)
func _mandal() -> void:
	if GameState.autotest:
		return
	var t := 0.0
	while t < 15.0 and not _basili:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	if not _basili:
		_kendi_basar = true


## Basınca telsiz ağza kalkar, yayın lambası yanar; bırakınca iner, hat cızırdar
func _mandal_adim(delta: float) -> void:
	var b := _kendi_basar or Input.is_action_pressed("interact")
	if b != _basili:
		_basili = b
		Audio.sfx("ui_select", -12.0, 0.7 if b else 0.55)
		if not b:
			Audio.sfx("radio_static", -22.0, 1.2)
		if is_instance_valid(_tx):
			_tx.visible = b
	var yazi := "" if _basili else tr("UI_PROMPT5_HOLD")
	if hud._istem_ham != yazi:
		hud.set_prompt(yazi)
	_mandal_k = move_toward(_mandal_k, 1.0 if _basili else 0.0, delta * 4.5)
	if is_instance_valid(_telsiz_el):
		_telsiz_el.position = TELSIZ_ASAGI.lerp(TELSIZ_AGIZDA, smoothstep(0.0, 1.0, _mandal_k))


func _mandal_birak() -> void:
	_basili = false
	_mandal_k = 0.0
	if is_instance_valid(_tx):
		_tx.visible = false
	if is_instance_valid(_telsiz_el) and not GameState.autotest:
		Audio.sfx("ui_select", -14.0, 0.55)
		_telsiz_el.create_tween().tween_property(_telsiz_el, "position", TELSIZ_ASAGI, 0.6).set_trans(Tween.TRANS_SINE)


## Sandalyeden kalkıp tezgâhın önüne geçer
func _kalk() -> void:
	player.release_grab()
	player.sit_view(false)
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(-2.4, 0.05, -0.25), _d(0.5)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.gravity_on = true
	if garage.sandalye_kati:
		garage.sandalye_kati.set("collision_layer", _sandalye_kat)


func _card_call() -> void:
	player.show_prop("card", 3.0)      # Nihat'ın kartviziti: "Tel: —"
	await _h("D5_H_CARD")
	var pick := 0 if GameState.autotest_variant == "call" else 1
	var c := await hud.choose(["UI_CH5_CALL", "UI_CH5_NO_CALL"], 0.0, pick)
	if c != 0:
		await _h("D5_H_NO_CALL")
		return
	_called = true
	# Tezgâhtaki kırmızı telefona kendisi gider, ahizeyi kaldırır (bir metre öteden, bakmadığı telefonun ahizesi elinde beliriyordu)
	player.drop_prop()                 # kartviziti indirir: el ahizeye gidince kart havada asılı kalıyordu
	await _kalk()
	hud.marker.hide_near = 0.9
	phase = "phone"
	hud.set_objective(tr("UI_OBJ5_PHONE"), hud.spot("sabit_hat"), 0.4)
	player.frozen = false
	if GameState.autotest:
		_telefon_ac()
	while not _done.has("phone"):
		await get_tree().process_frame
	GameState.flags["hn_rel"] = mini(2, int(GameState.flags.get("hn_rel", 0)) + 1)
	GameState.flags["buro_baskisi"] = maxi(0, int(GameState.flags.get("buro_baskisi", 0)) - 1)
	GameState.flags["sadakat"] = int(GameState.flags.get("sadakat", 60)) - 5


## Ahize kalkar, kadran gelişigüzel çevrilir, konuşurken oyuncu kordonun boyunca dolaşabilir
func _telefon_ac() -> void:
	if _busy or _done.has("phone"):
		return
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	hud.set_objective("")
	var kadran := _telefon.global_position + Vector3(0, 0.09, 0)
	# Telefonun başına yanaşır (bir metre öteden çeviriyordu)
	var adim := create_tween()
	adim.tween_property(player, "global_position", Vector3(-2.5, player.global_position.y, TELEFON.z + 0.06), _d(0.3))
	await adim.finished
	await Stage.oyuncu_don(player, kadran, 0.0 if GameState.autotest else 0.25)
	var ahize := _telefon.get_node_or_null("Ahize") as Node3D
	if ahize:
		ahize.visible = false
	Audio.sfx("ui_select", -10.0, 0.7)
	player.show_prop("handset", 120.0)
	_ahize_boya()
	await _wait(0.5)
	if not GameState.autotest:
		await _parmak_uzat()
		for r: int in [7, 2, 9]:
			await _cevir(r)
		_parmak_cek()
	player.frozen = false
	_kordonda = true
	await hud.soz_akisi([["SPK_HIKMET", "D5_H_CALL_1"], ["SPK_NIHAT", "D5_N_CALL_2"], ["SPK_HIKMET", "D5_H_CALL_3"], ["SPK_NIHAT", "D5_N_CALL_4"],
		["SPK_HIKMET", "D5_H_CALL_5"], ["SPK_NIHAT", "D5_N_CALL_6"]])
	_kordonda = false
	player.drop_prop()
	if ahize:
		ahize.visible = true
	Audio.sfx("ui_select", -12.0, 0.6)
	await _wait(0.4)
	_done["phone"] = true
	_busy = false


var _kordonda := false
var _kadran: Node3D


## Eldeki ahize tezgâhtaki kırmızı telefonun rengindedir (bej çıkıyordu). Malzemenin kopyası boyanır: eşyanın ortak malzemesi değişmez
func _ahize_boya() -> void:
	var el: Node3D = player._prop_item
	if not is_instance_valid(el):
		return
	for mi: MeshInstance3D in el.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m:
				var k := m.duplicate() as BaseMaterial3D
				k.albedo_color = Color(m.albedo_color.r * 0.80, m.albedo_color.g * 0.15, m.albedo_color.b * 0.15, m.albedo_color.a)
				mi.set_surface_override_material(i, k)


## Telefon kordonu: ahize eldeyken telefondan 1,5 m'den uzağa gidilmez
func _kordon() -> void:
	var d := Vector2(player.global_position.x - TELEFON.x, player.global_position.z - TELEFON.z)
	if d.length() > 1.5:
		d = d.normalized() * 1.5
		player.global_position.x = TELEFON.x + d.x
		player.global_position.z = TELEFON.z + d.y


## Dönen kadran: gövdenin kadranının üstüne oturan delikli disk (HardwareStore.kirmizi_telefon ile aynı yer ve ölçü)
func _kadran_kur() -> void:
	_kadran = Node3D.new()
	_kadran.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, 0.45), Vector3(-0.030, 0.090, 0)) * Transform3D(Basis(), Vector3(0, 0.0125, 0))
	_telefon.add_child(_kadran)
	var o := preload("res://scripts/level/ofis.gd").new()
	o.torna(Transform3D(), [[0.0, 0.0], [0.0565, 0.0], [0.0545, 0.004], [0.0, 0.005]], Color("ece6d8"), 24, "parlak")
	o.torna(Transform3D(Basis(), Vector3(0, 0.0045, 0)), [[0.0, 0.0], [0.020, 0.0], [0.019, 0.002], [0.0, 0.0025]], Color("b82a2a"), 16, "parlak")
	for i in 10:
		var a := 0.6 + i * 0.52
		o.torna(Transform3D(Basis(), Vector3(cos(a) * 0.041, 0.0035, sin(a) * 0.041)), [[0.0, 0.0], [0.0075, 0.0], [0.0075, 0.0025], [0.0, 0.0025]], Color("2a2c30"), 10)
	o.kur(_kadran)


## Kadran deliği (kadranın yerelinde): 1 sağ üstte, 0 sağ altta, durak saat üç yönünde
func _delik(rakam: int) -> float:
	return 0.6 + ((10 - rakam) % 10) * 0.52


## Sağ elin işaret parmağının ucunu dünyadaki noktanın ekrandaki yerine götürür (w: 0 eski yer, 1 tam üstünde)
func _parmak_koy(dunya: Vector3, w: float, ilk: Vector3) -> void:
	var uc: Node3D = player.rig.fingers[0][1]
	var u: Vector3 = player.camera.to_local(uc.to_global(Vector3(0, 0, -0.045)))
	var h: Vector3 = player.camera.to_local(dunya)
	h *= minf(1.0, 0.64 / h.length())      # kol bu kadar uzar; bakış doğrultusunda kaldığı için parmak yine deliğin üstünde görünür
	player.hand.position = ilk.lerp(player.hand.position + h - u, w)


## İşaret parmağı açık, öbürleri kapalı; el ilk rakamın deliğine uzanır
func _parmak_uzat() -> void:
	if player.rig == null or player.hand == null or not player.hand.visible:
		return
	if player._hand_tween and player._hand_tween.is_running():
		player._hand_tween.kill()
	player._hand_tween = create_tween()      # el bu sürede bölümün: yürüyüş salınımı karışmaz
	player._hand_tween.tween_interval(60.0)
	for i in 4:
		(player.rig.fingers[i][0] as Node3D).rotation_degrees = Vector3(-14.0 if i == 0 else -66.0, 0, 0)
		(player.rig.fingers[i][1] as Node3D).rotation_degrees = Vector3(-16.0 if i == 0 else -78.0, 0, 0)
	var ilk: Vector3 = player.hand.position
	var t := _delik(7)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _parmak_koy(_kadran.to_global(Vector3(cos(t) * 0.041, 0.006, sin(t) * 0.041)), k, ilk), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _parmak_cek() -> void:
	if player.rig == null or player.hand == null:
		return
	if player._hand_tween and player._hand_tween.is_running():
		player._hand_tween.kill()            # el kendiliğinden yerine iner (Player her karede yumuşatır)
	player.rig.pose(player.rig.grip)


## Bir rakam: parmak deliğe girer, kadranı durağa kadar çeker, bırakınca kadran tıkırdayarak geri döner
func _cevir(rakam: int) -> void:
	var t := _delik(rakam)
	var a := fposmod(TAU + 0.09 - t, TAU)
	var b0 := _kadran.transform.basis
	var delik := Vector3(cos(t) * 0.041, 0.006, sin(t) * 0.041)
	var el := player.rig != null and player.hand != null and player.hand.visible
	if el:
		var ilk: Vector3 = player.hand.position
		var g := create_tween()
		g.tween_method(func(k: float) -> void: _parmak_koy(_kadran.to_global(delik), k, ilk), 0.0, 1.0, 0.13).set_trans(Tween.TRANS_SINE)
		await g.finished
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_kadran.transform.basis = b0 * Basis(Vector3.UP, -a * k)
		if el:
			_parmak_koy(_kadran.to_global(delik), 1.0, Vector3.ZERO), 0.0, 1.0, 0.16 + a * 0.07).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void: _kadran.transform.basis = b0 * Basis(Vector3.UP, -a * (1.0 - k)), 0.0, 1.0, 0.14 + a * 0.085)
	for i in rakam:
		tw.parallel().tween_callback(func() -> void: Audio.sfx("timer_tick", -14.0, 1.5)).set_delay(0.045 * (i + 1))
	await tw.finished
	_kadran.transform.basis = b0


func _ending() -> void:
	phase = "son"
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	player.release_grab()
	player.sit_view(false)      # sandalyeden kalkar
	Audio.music("garage", 2.0)
	Audio.ambience("city_2026")
	await hud.fade_to(1.0, 0.4)        # yürüyüş karartmada (ışınlanıyordu)
	player.gravity_on = true
	if garage.sandalye_kati:
		garage.sandalye_kati.set("collision_layer", _sandalye_kat)
	# "Minibüs gitmedi": odanın ortasında durup kepenge bakar; minibüsün ışığı alttan sızıp ayağının dibinden geçer
	# (söz, ışık sönükken boş arka duvara bakarken söyleniyordu)
	player.global_position = Vector3(0.35, 0.05, -0.9)
	player.face(Vector3(0.0, 0.62, Garage.D / 2.0))
	_beam_on = true
	_t = -0.95 / 0.42
	await hud.fade_to(0.0, 0.5)
	await _wait(0.5)
	await _h("D5_H_END")
	await _wait(0.6)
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
			elif id == "radio_set" and machine == "confiscated":
				p = tr("UI_PROMPT5_DEAD")
		elif phase == "to_radio" and id == "radio_set":
			p = tr("UI_PROMPT5_RADIO2" if machine == "confiscated" else "UI_PROMPT5_RADIO")
		elif phase == "phone" and id == "sabit_hat":
			p = tr("UI_PROMPT5_PHONE")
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
	elif phase == "phone" and id == "sabit_hat":
		_telefon_ac()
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
