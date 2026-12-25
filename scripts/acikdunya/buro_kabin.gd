extends Node
## AÇIK DÜNYA · BÜRO KAPISININ İÇERİSİ. Tarlada tek başına duran kapının arkasında oda yoktur; içerisi (asansör kabini ve
## ardında Büro koridoru) burada, kendi dünyasında (SubViewport) kurulur, kapının açıklığından görünür. Koridorun duvar
## kâğıdı, lambrisi, lambası ve kanatlar Büro'nun kendi parçalarıdır (buro_koridor, buro_esya): Bölüm 17'deki yer.
## Yerel eksen kapınınkidir: açıklık z = 0 düzleminde, içeri −Z. class_name yok: preload ile kullanılır.
## ARAYÜZ
##   pencere(kapi, kamera) → bool   açıklıktan bakış; görüntü tam açıklığa oturur (doku() kapının levhasına verilir)
##   dolu(kamera_yerel, fov)        içeri girildi: görüntü bütün ekran
##   dur()                          çizim durur (kapı kapalı, uzak ya da arkadan bakılıyor)
##   on_kanat(0–1), arka_kanat(0–1) dünyaya ve koridora bakan kanatlar (1 açık)
##   yazilar(kalkis, varis) · kadran(kay, hiz, donuyor) · son_hucre() · lamba(renk, guc) · disarisi(doku)

const Esya := preload("res://scripts/level/buro_esya.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const Koridor := preload("res://scripts/level/buro_koridor.gd")
const Doku := preload("res://scripts/level/mekan_doku.gd")
const LEVHA := preload("res://scripts/acikdunya/buro_kapisi.gdshader")
const KADRAN := preload("res://scripts/acikdunya/buro_kadran.gdshader")

## Açıklık (kasanın iç ölçüsünden bir parmak geniş: kenarı kasanın içinde kalır)
const PEN := Vector2(1.10, 2.32)
const PEN_Y := 1.205
const PEN_Z := -0.005
const EN := 0.93                 # kabinin yarı eni
const Z0 := -0.13                # dünya yanındaki duvarın dış yüzü
const Z1 := -1.92                # koridor yanındaki duvar
const TAVAN := 2.74
const KOR_Z := -2.12             # koridorun başladığı yer
const KOR_BOY := 24.0
const CEVIZ := Color("6d4529")
const CEVIZ_K := Color("4a2c1c")
const EMAYE := Color("7d9088")
const PIRINC := Color("b58a3e")
const YILLAR := ["1215", "1347", "1444", "1455", "1492", "1517", "1687", "1769", "1789", "1815", "1914", "1977", "1989", "2026", "2150"]
const ISIK := Color("fff0d6")
const HUCRE := Vector2i(420, 72)      # kadran şeridinin hücresi (piksel)
const SUTUN := 3
const SATIR := 6

var vp: SubViewport
var kam: Camera3D
var kok: Node3D
var _kor: Node3D
var _lamba: OmniLight3D
var _lamba_m: StandardMaterial3D
var _on: Array[Node3D] = []
var _arka: Array[Node3D] = []
var _kad: ShaderMaterial
var _serit: SubViewport
var _adet := 3
var _dis: MeshInstance3D


func _init() -> void:
	name = "BuroKabin"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	vp = SubViewport.new()
	vp.name = "Goruntu"
	vp.own_world_3d = true
	vp.size = Vector2i(256, 512)
	vp.msaa_3d = get_viewport().msaa_3d
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	kok = Node3D.new()
	vp.add_child(kok)
	kam = Camera3D.new()
	kam.near = 0.05
	kam.far = 40.0
	kam.environment = _ortam()
	vp.add_child(kam)
	kam.current = true
	_kabin()
	_koridor()
	yazilar("1453", "1453")
	on_kanat(1.0)
	arka_kanat(1.0)


func _ortam() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("120d0a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("f1d9b0")
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return e


static func _t(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)


# ---------------------------------------------------------------- kabin

func _kabin() -> void:
	var o := Ofis.new()
	o.agac = true
	var zo := (Z0 + Z1) * 0.5
	var der := Z0 - Z1
	Doku.zemin(kok, Vector3(0, 0.060, (0.05 + KOR_Z) * 0.5), Vector2(EN * 2.0, 0.05 - KOR_Z), "buro_karo_1977", Color(1.02, 0.98, 0.90))
	for s: float in [-1.0, 1.0]:      # yan duvarlar: emaye levha, ceviz lambri, pirinç kuşak ve tutamak
		o.kutu(_t(Vector3(s * (EN + 0.02), 1.40, zo)), Vector3(0.04, 2.70, der), 0.004, EMAYE)
		for k in 2:
			var z := zo + (float(k) - 0.5) * der * 0.49
			o.kutu(_t(Vector3(s * (EN - 0.008), 0.60, z)), Vector3(0.024, 0.86, 0.80), 0.006, CEVIZ_K, "parlak")
			o.kutu(_t(Vector3(s * (EN - 0.022), 0.60, z)), Vector3(0.018, 0.68, 0.62), 0.008, CEVIZ, "parlak")
			o.kutu(_t(Vector3(s * (EN - 0.003), 1.86, z)), Vector3(0.010, 1.34, 0.76), 0.004, EMAYE.lightened(0.10), "parlak")
			for e: float in [-1.0, 1.0]:
				o.kutu(_t(Vector3(s * (EN - 0.008), 1.86, z + e * 0.375)), Vector3(0.010, 1.36, 0.010), 0.003, PIRINC, "metal")
				o.kutu(_t(Vector3(s * (EN - 0.008), 1.86 + e * 0.675, z)), Vector3(0.010, 0.010, 0.76), 0.003, PIRINC, "metal")
		o.kutu(_t(Vector3(s * (EN - 0.012), 0.12, zo)), Vector3(0.034, 0.13, der), 0.008, CEVIZ_K, "parlak")
		o.kutu(_t(Vector3(s * (EN - 0.014), 1.06, zo)), Vector3(0.036, 0.045, der), 0.010, PIRINC, "metal")
		o.boru(Vector3(s * (EN - 0.075), 0.98, Z0 - 0.12), Vector3(s * (EN - 0.075), 0.98, Z1 + 0.12), 0.016, PIRINC, "metal", 12)
		for k in 3:
			var z := lerpf(Z0 - 0.20, Z1 + 0.20, k / 2.0)
			o.boru(Vector3(s * (EN - 0.075), 0.98, z), Vector3(s * (EN - 0.012), 0.98, z), 0.010, PIRINC, "metal", 8)
			o.torna(Transform3D(Basis(Vector3.BACK, s * PI * 0.5), Vector3(s * (EN - 0.022), 0.98, z)), [[0.026, 0.0], [0.024, 0.006], [0.0, 0.010]], PIRINC, 14, "metal")
		for k in 3:      # üstte basamaklı art deko kuşak
			o.kutu(_t(Vector3(s * (EN - 0.010 - 0.012 * k), 2.60 + 0.045 * k, zo)), Vector3(0.030 + 0.024 * k, 0.030, der), 0.006, PIRINC if k != 1 else CEVIZ_K, "metal" if k != 1 else "parlak")
	for on: bool in [true, false]:      # iki uç duvar: açıklığın iki yanı ve üstü
		var z := Z0 - 0.02 if on else Z1 - 0.02
		var y := -1.0 if on else 1.0      # iç yüz ne yana bakar
		for s: float in [-1.0, 1.0]:
			o.kutu(_t(Vector3(s * 0.745, 1.40, z)), Vector3(0.42, 2.70, 0.04), 0.004, EMAYE)
			o.kutu(_t(Vector3(s * 0.752, 0.60, z + y * 0.028)), Vector3(0.33, 0.86, 0.024), 0.006, CEVIZ, "parlak")
			o.kutu(_t(Vector3(s * 0.752, 1.06, z + y * 0.032)), Vector3(0.34, 0.045, 0.030), 0.010, PIRINC, "metal")
			o.kutu(_t(Vector3(s * 0.560, 1.20, z + y * 0.026)), Vector3(0.050, 2.29, 0.030), 0.008, PIRINC, "metal")
		o.kutu(_t(Vector3(0, 2.555, z)), Vector3(1.90, 0.43, 0.04), 0.004, EMAYE)
		o.kutu(_t(Vector3(0, 2.365, z + y * 0.026)), Vector3(1.17, 0.050, 0.030), 0.008, PIRINC, "metal")
		o.kutu(_t(Vector3(0, 0.064, z)), Vector3(1.10, 0.014, 0.16), 0.004, PIRINC.darkened(0.1), "metal")
	# Kanat yuvaları: kanat duvarın gerisinde kayar; yandan bakınca duvarla kanat arasından dışarısı görünmesin
	for q: Array in [[Z0 - 0.04, 0.045], [Z1 - 0.04, KOR_Z - 0.03]]:
		var a := minf(q[0], q[1])
		var b := maxf(q[0], q[1])
		for s: float in [-1.0, 1.0]:
			o.kutu(_t(Vector3(s * 0.562, 1.205, (a + b) * 0.5)), Vector3(0.022, 2.33, b - a), 0.004, CEVIZ_K, "parlak")
		o.kutu(_t(Vector3(0, 2.352, (a + b) * 0.5)), Vector3(1.14, 0.022, b - a), 0.004, CEVIZ_K, "parlak")
	# Kadran: dünya yanındaki açıklığın üstünde, içeri bakar (kapı kapanınca yolcunun karşısında)
	var kz := Z0 - 0.052
	o.kutu(_t(Vector3(0, 2.55, kz - 0.006)), Vector3(0.90, 0.215, 0.030), 0.012, PIRINC, "metal")
	o.kutu(_t(Vector3(0, 2.55, kz - 0.018)), Vector3(0.83, 0.150, 0.020), 0.005, Color("17130f"), "parlak")
	for s: float in [-1.0, 1.0]:
		o.torna(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.432, 2.55, kz - 0.021)), [[0.010, 0.0], [0.008, 0.004], [0.0, 0.005]], PIRINC.darkened(0.3), 10, "metal")
	# Tavan: krem emaye, pirinç halka, sütlü cam
	o.kutu(_t(Vector3(0, TAVAN + 0.01, zo)), Vector3(1.94, 0.04, der + 0.1), 0.004, Color("d8cdb0"))
	var ust := Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, TAVAN - 0.008, zo))
	o.torna(ust, [[0.30, 0.0], [0.30, 0.012], [0.275, 0.030], [0.245, 0.034], [0.235, 0.016]], PIRINC, 36, "metal")
	o.torna(ust, [[0.42, 0.0], [0.42, 0.006], [0.405, 0.010], [0.0, 0.010]], Color("c9bc98"), 36)
	o.kur(kok)
	_lamba_m = StandardMaterial3D.new()
	_lamba_m.albedo_color = Color("fff1d2")
	_lamba_m.emission_enabled = true
	_lamba_m.emission = Color("ffe6bc")
	_lamba_m.emission_energy_multiplier = 1.15
	var cam := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.238
	sm.height = 0.16
	sm.radial_segments = 32
	sm.rings = 12
	cam.mesh = sm
	cam.material_override = _lamba_m
	cam.position = Vector3(0, TAVAN - 0.022, zo)
	kok.add_child(cam)
	_lamba = OmniLight3D.new()
	_lamba.position = Vector3(0, 2.36, zo)
	_lamba.light_color = ISIK
	_lamba.light_energy = 1.15
	_lamba.light_specular = 0.25
	_lamba.omni_range = 3.6
	_lamba.omni_attenuation = 0.8
	kok.add_child(_lamba)
	# Tarih paneli (çark ve kırmızı topuzlu kol) sol duvarda, tablo sağ duvarda; koridor kapısının üstünde tabela
	var cark := Node3D.new()
	cark.position = Vector3(-EN + 0.123, 1.66, zo - 0.06)
	kok.add_child(cark)
	Esya.tarih_paneli(kok, cark, Vector3(-EN + 0.013, 1.71, zo))
	Props.label(kok, "TARİH", Vector3(-EN + 0.125, 1.94, zo), 16, Color("ffb020"), Vector3(0, 90, 0), 0.34)
	Esya.portre(kok, Vector3(EN - 0.030, 1.78, zo), -90.0, 1, Esya.PORTRE, 0.9)
	Esya.levha(kok, Vector3(0, 2.555, Z1 + 0.014), 0.0, 0.92, 0.17)
	Props.label(kok, "ZAMAN BÜROSU", Vector3(0, 2.555, Z1 + 0.040), 24, Color("e9d9a8"), Vector3.ZERO, 0.80)
	_on = kanatlar(kok, 0.0)
	_arka = kanatlar(kok, Z1 - 0.10)
	_kadran_kur(Vector3(0, 2.55, kz - 0.030))


## Pirinç kanat çifti (sahanın ve Büro'nun asansör kapısı). z: ortası
static func kanatlar(b: Node3D, z: float) -> Array[Node3D]:
	var r: Array[Node3D] = []
	for s: float in [-1.0, 1.0]:
		var k := Node3D.new()
		k.position = Vector3(s * 0.268, 1.205, z)
		k.rotation.y = PI * 0.5
		k.scale = Vector3(1.0, 2.28 / 2.6, 0.535 / 0.95)
		b.add_child(k)
		var g := Ofis.new()
		g.kutu(Transform3D.IDENTITY, Vector3(0.06, 2.6, 0.95), 0.006, Color("8f6c2c"), "parlak")
		g.kur(k)
		Esya.asansor_kanadi(k, -s)
		r.append(k)
	return r


static func kanat_ac(l: Array[Node3D], v: float) -> void:
	for i in l.size():
		var s := -1.0 if i == 0 else 1.0
		l[i].position.x = s * (0.268 + 0.545 * v)


func on_kanat(v: float) -> void:
	kanat_ac(_on, v)
	for k in _on:
		k.visible = v < 0.999


func arka_kanat(v: float) -> void:
	kanat_ac(_arka, v)


# ---------------------------------------------------------------- koridor

func _koridor() -> void:
	_kor = Node3D.new()
	_kor.position = Vector3(0, 0.06, KOR_Z)
	kok.add_child(_kor)
	var om := -KOR_BOY * 0.5
	var mal := func(tur: int) -> Material:
		if Koridor.acik():
			return Koridor._malzeme(_kor, tur)
		return Ofis.malzeme("mat")
	for q: Array in [[Vector3(0.2, 3.4, KOR_BOY), Vector3(-2.1, 1.7, om), 0], [Vector3(0.2, 3.4, KOR_BOY), Vector3(2.1, 1.7, om), 0],
			[Vector3(4.4, 3.4, 0.2), Vector3(0, 1.7, -KOR_BOY - 0.1), 0], [Vector3(4.4, 0.2, KOR_BOY), Vector3(0, 3.5, om), 1],
			[Vector3(4.4, 0.2, KOR_BOY), Vector3(0, -0.1, om), 2], [Vector3(1.4, 0.012, KOR_BOY - 0.5), Vector3(0, 0.006, om), 3]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = q[0]
		mi.mesh = bm
		mi.position = q[1]
		var m: Material = mal.call(int(q[2]))
		if int(q[2]) == 3 and m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("kilim", Color("7c2a28"))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kor.add_child(mi)
	Koridor.kirisler(_kor)
	Koridor.lambalar(_kor, [[Vector3(0, 0, -3), true], [Vector3(0, 0, -8), true], [Vector3(0, 0, -13), true], [Vector3(0, 0, -18), true], [Vector3(0, 0, -23), true]])
	var o := Ofis.new()
	o.agac = true
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(s * 0.72, 0.010, om)), Vector3(0.05, 0.016, KOR_BOY - 0.5), 0.004, PIRINC, "parlak")
	for q: Array in [[1.0, -5.4, "1492", Color("5d3a26")], [-1.0, -7.2, "1769", Color("7a6a50")], [1.0, -9.8, "1903", Color("3d5a52")],
			[-1.0, -12.0, "1815", Color("5d3a26")], [1.0, -14.6, "1969", Color("7a6a50")], [-1.0, -17.0, "1215", Color("3d5a52")]]:
		_yil_kapisi(o, q[0], q[1], q[2], q[3])
	o.kur(_kor)
	Esya.mudur_kapisi(_kor, Vector3(0, 0, -KOR_BOY + 0.02), 0.0)
	Esya.portre(_kor, Vector3(-1.985, 1.95, -3.2), 90.0, 0)
	Esya.portre(_kor, Vector3(-1.985, 1.95, -4.6), 90.0, 2)
	Esya.portre(_kor, Vector3(1.985, 1.95, -3.1), -90.0, 3)
	Esya.bank(_kor, Vector3(1.60, 0, -3.1), -90.0, 1.7)
	Esya.bitki(_kor, Vector3(-1.62, 0, -5.6), 1.25, 3)
	Esya.hoparlor(_kor, Vector3(1.98, 2.62, -7.4), -90.0)
	for z: float in [-3.0, -11.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.5, z)
		l.light_color = Color("ffdca8")
		l.light_energy = 1.1
		l.light_specular = 0.2
		l.omni_range = 7.0
		_kor.add_child(l)


## Duvarda kapalı yıl kapısı: kasa, oymalı kanat, üstünde yılı
func _yil_kapisi(o: Ofis, s: float, z: float, yil: String, renk: Color) -> void:
	var x := s * 1.985
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(x, 1.14, z + e * 0.56)), Vector3(0.10, 2.28, 0.11), 0.012, CEVIZ_K, "parlak")
	o.kutu(_t(Vector3(x, 2.32, z)), Vector3(0.11, 0.13, 1.25), 0.014, CEVIZ_K, "parlak")
	o.kutu(_t(Vector3(s * 1.975, 1.10, z)), Vector3(0.036, 2.19, 1.0), 0.004, renk.darkened(0.12))
	o.kutu(_t(Vector3(s * 1.931, 1.62, z)), Vector3(0.006, 0.30, 0.50), 0.002, Color("efe8d4"))
	var k := Node3D.new()
	k.position = Vector3(s * 1.975, 0, z + 0.5)
	_kor.add_child(k)
	Koridor.kapi(k, renk)
	Props.label(_kor, yil, Vector3(s * 1.926, 1.62, z), 34, Color("22242a"), Vector3(0, -90.0 * s, 0), 0.42)


# ---------------------------------------------------------------- kadran ve ışık

func _kadran_kur(p: Vector3) -> void:
	_kad = ShaderMaterial.new()
	_kad.shader = KADRAN
	var mi := MeshInstance3D.new()
	mi.name = "Kadran"
	var q := QuadMesh.new()
	q.size = Vector2(0.80, 0.125)
	mi.mesh = q
	mi.material_override = _kad
	mi.position = p
	mi.rotation.y = PI
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mi)


## Silindirin hücreleri: kalkış, aradaki yıllar, varış. Bir kez çizilir; dönüşü gölgelendirici yapar
func yazilar(kalkis: String, varis: String) -> void:
	var l: Array = [kalkis]
	l.append_array(YILLAR)
	l.append(varis)
	_adet = mini(l.size(), SUTUN * SATIR)
	if is_instance_valid(_serit):
		_serit.queue_free()
	_serit = SubViewport.new()
	_serit.disable_3d = true
	_serit.size = Vector2i(HUCRE.x * SUTUN, HUCRE.y * SATIR)
	_serit.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_serit)
	var z := ColorRect.new()
	z.color = Color("1a1510")
	z.size = Vector2(_serit.size)
	_serit.add_child(z)
	# Önce bütün çizgiler, sonra bütün yazılar. Bir yazı bir çizgi dizilince (her öğe ayrı çizim grubu) bir kez çizilen bu
	# görüntüde ilk 18 öğeden sonrası çıkmıyordu: 9. yıldan sonrası, varış tarihi de boş kalıyordu
	for i in l.size():
		var c := ColorRect.new()      # hücrelerin arasındaki ince çizgi
		c.color = Color("6a4c1c")
		c.position = Vector2(HUCRE.x * (i / SATIR), HUCRE.y * (i % SATIR))
		c.size = Vector2(HUCRE.x, 2)
		_serit.add_child(c)
	for i in l.size():
		var y := Label.new()
		y.text = String(l[i])
		var yer := Vector2(HUCRE.x * (i / SATIR), HUCRE.y * (i % SATIR))
		y.add_theme_font_override("font", Props.sign_font())
		y.add_theme_color_override("font_color", Color("ffb62e"))
		var boy := 50
		y.add_theme_font_size_override("font_size", boy)
		while boy > 20 and Props.sign_font().get_string_size(y.text, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > HUCRE.x * 0.93:
			boy -= 2
		y.add_theme_font_size_override("font_size", boy)
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		y.position = yer
		y.size = Vector2(HUCRE)
		_serit.add_child(y)
	_kad.set_shader_parameter("serit", _serit.get_texture())
	_kad.set_shader_parameter("adet", float(_adet))
	kadran(0.0)


func son_hucre() -> float:
	return float(_adet - 1)


func kadran(kay: float, hiz := 0.0, donuyor := false) -> void:
	_kad.set_shader_parameter("kay", kay)
	_kad.set_shader_parameter("hiz", hiz)
	_kad.set_shader_parameter("don", donuyor)


func lamba(renk: Color, guc: float) -> void:
	_lamba.light_color = renk
	_lamba.light_energy = 1.15 * guc
	_lamba_m.emission = renk
	_lamba_m.emission_energy_multiplier = 1.15 * minf(guc, 1.6)


# ---------------------------------------------------------------- görüntü

func doku() -> ViewportTexture:
	return vp.get_texture()


func dur() -> void:
	if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Açıklıktan bakış: kameranın yakın düzlemi açıklığın kendisi (ayna.gd _dik_kur gibi): görüntü yalnız kapının açıklığı kadar
## çizilir, kasaya tam oturur
func pencere(kapi: Node3D, ana: Camera3D) -> bool:
	var l := kapi.global_transform.affine_inverse() * ana.global_position
	var d := l.z - PEN_Z
	if d < 0.03:
		dur()
		return false
	var yk := maxf(d, 0.05)
	var k := yk / d
	kam.transform = Transform3D(Basis.IDENTITY, l)
	kam.keep_aspect = Camera3D.KEEP_HEIGHT
	kam.set_frustum(PEN.y * k, Vector2(-l.x, PEN_Y - l.y) * k, yk, 40.0)
	var ekr := ana.get_viewport().get_visible_rect().size.y
	var px := ekr / (2.0 * tan(deg_to_rad(ana.fov) * 0.5) * maxf(l.length(), 0.35)) * PEN.y * 1.25
	var h := clampi(int(ceilf(px / 128.0)) * 128, 256, 1408)      # basamaklı: yürürken her karede yeniden boyutlanmasın
	var want := Vector2i(int(h * PEN.x / PEN.y), h)
	if vp.size != want:
		vp.size = want
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return true


func dolu(yer: Transform3D, fov: float) -> void:
	kam.set_perspective(fov, 0.05, 40.0)
	kam.keep_aspect = Camera3D.KEEP_HEIGHT
	kam.transform = yer
	var s := (Engine.get_main_loop() as SceneTree).root.size
	if vp.size != s and s.x > 8:
		vp.size = s
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Kapı kapanırken aralıktan görünen dünya (eşikten bir kez çekilmiş kare)
func disarisi(t: Texture2D) -> void:
	if _dis == null:
		_dis = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(8, 8)
		_dis.mesh = q
		var m := ShaderMaterial.new()
		m.shader = LEVHA
		_dis.material_override = m
		_dis.position = Vector3(0, 1.6, 4.35)
		_dis.rotation.y = PI
		_dis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(_dis)
	(_dis.material_override as ShaderMaterial).set_shader_parameter("gorunum", t)
	_dis.visible = t != null
