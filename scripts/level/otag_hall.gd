class_name OtagHall
extends Node3D
## Bölüm 12: Padişah'ın otağının içi. Yuvarlak, kırmızı-altın çadır; halılar, fenerler, orta direk,
## arka tarafta minderli taht, solda katip masası, iki yanda muhafızlar. Giriş +Z tarafında.

const RADIUS := 9.0
const THRONE := Vector3(0.0, 0.0, -6.2)
const ENTRY := Vector3(0.0, 0.0, 7.8)
const TOLGA_SPOT := Vector3(0.0, 0.0, -0.6)
const HIKMET_SPOT := Vector3(-1.5, 0.0, 0.3)
const NIHAT_SPOT := Vector3(1.5, 0.0, 0.3)
const LUTFI_SPOT := Vector3(2.8, 0.0, 1.8)
## İç oğlanı: huzurda Sultan'a kimse yaklaşmaz, eşya onun eliyle gider gelir (tahtın sağında bekler)
const PAGE_HOME := Vector3(1.7, 0.0, -4.6)
const PAGE_AT_THRONE := Vector3(0.4, 0.0, -5.45)
const PAGE_AT_TOLGA := Vector3(0.7, 0.0, -2.0)     # Tolga'dan 1,6 m (0,9 m'de uzun külahı kadrajın yarısını kapatıyordu)
## W19 adım 16: elden ele sunuşta iç oğlanı kürsünün önüne dek gelir (kürsünün ön kenarı z -5,8; PAGE_AT_THRONE'da Fatih'e
## 1,3 m, eller buluşamıyordu) ve verenin bu kadar önünde durur
const PAGE_SUN := Vector3(0.25, 0.0, -5.62)
const DEVIR_ARA := 1.0
## Sultan eşyaya bakarken iç oğlanının beklediği yer: kürsünün önünde bir adım yanda, Sultan'ı örtmez
const PAGE_YAN := Vector3(1.2, 0.0, -5.4)

var fatih: Person
var scribe: Person
var page: Person
var guards: Array = []
var divan: Array[Person] = []      # iki yandaki vezirler ve ulema: huzurda söylenene tepki verirler (divan_tepki)
var lights: Array = []
var _t := 0.0


func _ready() -> void:
	GModel.on_yukle(["otag_ici_taht", "otag_ici_fener", "otag_ici_rahle", "sedir2", "otag_ici_mangal", "otag_ici_hazine_sandigi", "otag_ici_kilic_askisi", "otag_ici_ibrik_legen", "harita_masasi2", "otag_ici_sofra", "tug2"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
	Audio.voice_space("hall")
	_build_env()
	_build_tent()
	_build_floor()
	_build_throne()
	_build_people()


func _process(delta: float) -> void:
	_t += delta
	Night.flicker(lights, _t)


func _build_env() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1a0c08")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a0603a")
	e.ambient_light_energy = 0.2
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	env.environment = e
	add_child(env)
	# Tepeden süzülen gün ışığı (çadırın tepe açıklığı)
	var sun := SpotLight3D.new()
	sun.position = Vector3(0, 9.5, 0)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	sun.spot_angle = 35.0
	sun.spot_range = 14.0
	sun.light_energy = 3.0
	sun.light_color = Color("ffe8c0")
	add_child(sun)
	# Tahtın odak ışığı (oylama 2: göz tahta gitmiyordu; oda baştan başa aynı parlaklıktaydı): tepe açıklığından eğik düşen, gölgesiz
	var odak := SpotLight3D.new()
	odak.position = Vector3(0, 7.6, -1.2)
	odak.spot_angle = 17.0
	odak.spot_angle_attenuation = 0.7
	odak.spot_range = 14.0
	odak.light_energy = 13.0
	odak.light_color = Color("ffe2a8")
	add_child(odak)
	odak.look_at_from_position(odak.position, Vector3(0, 1.7, -RADIUS + 1.9), Vector3.UP)


## Kumaşın çarpışması: çadırı izleyen on iki düz parça, giriş aralığı (+Z) boş. Eskiden üç düz duvardı: önde kumaşın içinden
## geçiliyor, arka köşelerde kumaşın 2,4 m dışında görünmez duvar kalıyordu.
func _kumas_katisi() -> void:
	const MUTFAK_K := preload("res://scripts/level/mutfak.gd")
	const N := 12
	const BAS := 0.2
	var da := (TAU - 2.0 * BAS) / N
	for i in N:
		var a := BAS + da * (i + 0.5)
		var r := RADIUS * cos(da * 0.5) + 0.12
		MUTFAK_K.kati(self, Vector3(2.0 * RADIUS * sin(da * 0.5) + 0.1, 5.0, 0.3), Vector3(sin(a) * r, 2.5, cos(a) * r), rad_to_deg(a))
	# Kapının önündeki yer (OtagDisi'nin görünen zemini) de basılır
	MUTFAK_K.kati(self, Vector3(60.0, 0.6, 40.0), Vector3(0, -0.3, RADIUS + 23.0)).set_meta("adim", "grass")
	# Otağın yanından arkaya geçilmez (kapıdan girmeden huzura varmış sayılıyor, bezin arkasında donuyordu); basılır yerin
	# kenarından boşluğa da düşülmez
	for s: float in [-1.0, 1.0]:
		MUTFAK_K.kati(self, Vector3(8.0, 5.0, 0.3), Vector3(s * 6.1, 2.5, 9.6))
		MUTFAK_K.kati(self, Vector3(0.3, 5.0, 2.8), Vector3(s * 10.0, 2.5, 10.9))
		MUTFAK_K.kati(self, Vector3(20.2, 5.0, 0.3), Vector3(s * 20.0, 2.5, 12.2))
		MUTFAK_K.kati(self, Vector3(0.3, 5.0, 40.0), Vector3(s * 29.8, 2.5, RADIUS + 23.0))
	MUTFAK_K.kati(self, Vector3(60.0, 5.0, 0.3), Vector3(0, 2.5, RADIUS + 42.8))


## Girişten görünen dışarısı: ordugâh (OtagDisi); kapalıysa eski parlak levha
func _disarisi() -> void:
	if OtagDisi.acik():
		add_child(OtagDisi.new())
		if dokulu():      # perdelerin üstünde kumaş saçak: tavanla perde arasından gök sızmasın
			MekanDoku.halka(self, RADIUS - 0.03, 4.42, 5.06, 6, "otag_tavan", Color(0.7, 0.55, 0.55), -0.205, 0.205)
	else:
		Props.box(self, Vector3(3.0, 4.6, 0.05), Vector3(0, 2.3, RADIUS + 1.5), Color("f4e8c8"), Vector3.ZERO, 1.2)


func _inside_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## G26b (DÜZELTME 19): oda tek üslupta, paket dokularıyla: duvar `otag_kumas` (kemerli panolar, yuvarlak halka; kapı aralığı
## açık), tavan `otag_tavan` (koni), zemin `ahsap_doseme`, halılar `kilim`, direkler ahşap. Süs kutuları (kemer, çintemani,
## lale, bant) kalkar. Doku yoksa bugünkü kurucu (oda başına ya hep ya hiç).
static func dokulu() -> bool:
	return GModel.acik() and MekanDoku.var_mi("otag_kumas") and MekanDoku.var_mi("otag_tavan") and MekanDoku.var_mi("kilim") and MekanDoku.var_mi("ahsap_doseme")


func _build_tent() -> void:
	if dokulu():
		_tent_dokulu()
		return
	var n := 24
	var red := _inside_mat(Color("a82830"))
	var red2 := _inside_mat(Color("8a2026"))
	var gold := _inside_mat(Color("d8b040"))
	for i in n:
		var a := TAU * (i + 0.5) / n
		var p := Vector3(sin(a) * RADIUS, 0, cos(a) * RADIUS)
		var w := TAU * RADIUS / n + 0.05
		# Giriş aralığı (+Z)
		if absf(a - TAU) < 0.2 or a < 0.2:
			continue
		var panel := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, 5.0, 0.1)
		panel.mesh = bm
		panel.position = p + Vector3(0, 2.5, 0)
		panel.rotation.y = a
		panel.material_override = red if i % 2 == 0 else red2
		add_child(panel)
		for y in [0.4, 4.3]:
			var band := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(w, 0.3, 0.12)
			band.mesh = bb
			band.position = p * 0.995 + Vector3(0, y, 0)
			band.rotation.y = a
			band.material_override = gold
			add_child(band)
		# Otağ içi aplike işleme: her panoda krem çerçeveli sivri kemer (mihrabiye), içinde lacivert zemin ve altın
		# çintemani/lale motifi; Topkapı'daki otağ ve çadırların iç yüzü gibi
		var rd := rad_to_deg(a)
		var ip := p * 0.975
		var cream := Color("f0e2c0")
		var navy := Color("223066") if i % 2 == 0 else Color("1e5a4a")
		Props.box(self, Vector3(w * 0.72, 2.4, 0.04), ip + Vector3(0, 2.1, 0), cream, Vector3(0, rd, 0))
		Props.box(self, Vector3(w * 0.51, w * 0.51, 0.04), ip + Vector3(0, 3.3, 0), cream, Vector3(0, rd, 45))
		Props.box(self, Vector3(w * 0.52, 2.1, 0.05), (p * 0.972) + Vector3(0, 2.0, 0), navy, Vector3(0, rd, 0))
		Props.box(self, Vector3(w * 0.37, w * 0.37, 0.05), (p * 0.972) + Vector3(0, 3.05, 0), navy, Vector3(0, rd, 45))
		var mp := p * 0.968
		if i % 2 == 0:
			for k in 3:  # çintemani: üç benek
				var off := Vector3(0.14 * (k - 1), 2.3 + (0.14 if k == 1 else 0.0), 0).rotated(Vector3.UP, a)
				Props.ball(self, 0.1, mp + off, Color("e0b848"), Vector3.ONE, 6)
		else:  # lale
			Props.ball(self, 0.16, mp + Vector3(0, 2.4, 0), Color("d84040"), Vector3(1, 1.4, 1), 8)
			Props.cyl(self, 0.03, 0.7, mp + Vector3(0, 1.9, 0), Color("4a8a4a"), Vector3.ZERO, 4)
	_kumas_katisi()
	# Tavan: koni, altından görünür
	var roof := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = RADIUS + 0.2
	cm.top_radius = 0.6
	cm.height = 4.0
	cm.radial_segments = n
	roof.mesh = cm
	roof.position = Vector3(0, 7.0, 0)
	roof.material_override = _inside_mat(Color("c8a060"))
	add_child(roof)
	# İki taşıyıcı direk (ortadaki tek direk Sultan'ı kapatıyordu)
	for sx in [-2.6, 2.6]:
		Props.cyl(self, 0.16, 8.4, Vector3(sx, 4.2, -1.0), Color("d8b040"), Vector3.ZERO, 10)
		Props.ball(self, 0.28, Vector3(sx, 8.4, -1.0), Color("d8b040"), Vector3.ONE, 8)
	# Giriş perdesi (açık, iki yana toplanmış)
	for s in [-1, 1]:
		Props.box(self, Vector3(0.6, 4.6, 0.12), Vector3(s * 1.6, 2.3, RADIUS - 0.1), Color("6a1418"))
	# Dışarısı (girişten görünen gün ışığı)
	_disarisi()
	# Asılı fenerler
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var lp := Vector3(sin(a) * 5.5, 3.6, cos(a) * 5.5)
		Props.cyl(self, 0.01, 1.8, lp + Vector3(0, 0.9, 0), Color("3a3a3a"), Vector3.ZERO, 3)
		# G26: asılı pirinç fener modeli (askı halkası zincirin ucunda); ışık aynı
		if GModel.koy(self, "otag_ici_fener", lp - Vector3(0, 0.4, 0), rad_to_deg(a), {"uyum": "boy", "boy": 0.82, "kat": "metal", "gd": GD_OTAG}) == null:
			Props.cyl(self, 0.16, 0.36, lp, Color("d8b040"), Vector3.ZERO, 8)
			var glow := Props.ball(self, 0.13, lp, Color("ffc070"), Vector3.ONE, 8, 3.0)
			glow.material_override = Props.mat(Color("ffc070"), 3.0, false, "", false)
		var l := OmniLight3D.new()
		l.position = lp
		l.light_color = Color("ffb870")
		l.light_energy = 1.3
		l.omni_range = 7.0
		add_child(l)
		lights.append(l)


## G26b: dokulu otağ kabuğu (bkz. dokulu())
func _tent_dokulu() -> void:
	var ton := Color(1.0, 0.94, 0.9)
	_duvar(ton)
	_kumas_katisi()
	# Tavan: koni (duvarın üst ucundan tepe açıklığına), altından görünür
	_dilimli_tavan()
	# İki taşıyıcı direk: ahşap (dokulu silindir), tepede yaldızlı topuz (koninin yüzeyine değer)
	for sx in [-2.6, 2.6]:
		var top_y := 5.0 + (RADIUS + 0.05 - absf(sx)) / (RADIUS + 0.05 - 0.6) * 4.0
		var d := Props.cyl(self, 0.16, top_y, Vector3(sx, top_y * 0.5, -1.0), Color("8a6440"), Vector3.ZERO, 12)
		MekanDoku.giydir(d, "ahsap_doseme", Color(1.25, 1.15, 1.05))
		Props.ball(self, 0.22, Vector3(sx, top_y - 0.12, -1.0), Color("d8b040"), Vector3.ONE, 8)
	# Giriş perdesi (açık, iki yana toplanmış): kumaş dokulu, kapı aralığının iki kenarında
	var MK := preload("res://scripts/level/mutfak.gd")
	for s: float in [-1.0, 1.0]:      # beli bağlı pileli kumaş (yassı kırmızı bir kutuydu)
		var pz := RADIUS - 0.12
		pileli(self, Vector3(s * 2.1, 0, pz), Vector3(s * 0.75, 0, pz), 0.03, 4.55, "otag_tavan", Color(0.95, 0.8, 0.8), {"pile": 4.5, "derin": 0.09, "topla": 0.62, "aski": 6, "sark": 0.05, "karo": 1.6, "dik": 2.6})
		Props.ring(self, 0.15, 0.185, Vector3(s * 1.76, 2.62, pz), Color("c79a3a"), Vector3(0, 0, s * 12.0))      # bağı: sırma kuşak
	MK.direkler(self, [[Vector3(-2.3, 4.6, RADIUS - 0.12), Vector3(2.3, 4.6, RADIUS - 0.12), 0.045]], Color("b8893a"), 3)
	# Dışarısı (girişten görünen gün ışığı)
	_disarisi()
	# Asılı fenerler: zincir (r 0,02) koninin yüzeyinden fenerin askısına; fenerin alt ucu 2,5 m (DÜZELTME 19)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var r := 5.5
		var tavan_y := 5.0 + (RADIUS + 0.05 - r) / (RADIUS + 0.05 - 0.6) * 4.0
		var lp := Vector3(sin(a) * r, 2.5, cos(a) * r)
		var fn := GModel.koy(self, "otag_ici_fener", lp, rad_to_deg(a), {"uyum": "boy", "boy": 0.7, "kat": "metal", "gd": GD_OTAG, "gomme": 0.0})
		var ust := lp.y + (0.7 if fn != null else 0.4)
		if fn == null:
			Props.cyl(self, 0.16, 0.36, lp + Vector3(0, 0.2, 0), Color("d8b040"), Vector3.ZERO, 8)
			var glow := Props.ball(self, 0.13, lp + Vector3(0, 0.2, 0), Color("ffc070"), Vector3.ONE, 8, 3.0)
			glow.material_override = Props.mat(Color("ffc070"), 3.0, false, "", false)
		else:      # oylama 2 ("fenerler sönük"): camın içinde yanan fitil ve sıcak hale
			Flame.tongue(self, lp + Vector3(0, 0.17, 0), 0.1, 0.2, 1.8)
			Flame.glow(self, lp + Vector3(0, 0.27, 0), 1.15, 0.85)
		Props.cyl(self, 0.02, tavan_y - ust + 0.1, Vector3(lp.x, (ust + tavan_y) * 0.5, lp.z), Color("4a3a24"), Vector3.ZERO, 4)
		var l := OmniLight3D.new()
		l.position = lp + Vector3(0, 0.35, 0)
		l.light_color = Color("ffb870")
		l.light_energy = 2.0      # fenerin çevresi sıcak ve parlak, aralar loş (1,3 ve 7 m: oda baştan başa aynı parlaklıktaydı)
		l.omni_range = 6.2
		l.omni_attenuation = 1.35
		add_child(l)
		lights.append(l)


## Duvar kumaşı (kör oylama 3: "düz duvar kâğıdı; kıvrım, dikiş, direk ve ip yok; ışık her yerde aynı"): tavanın dikiş açılarında
## on beş ahşap direk; kumaş direğe iple bağlı, iki direk arasında dışa bel verir, bağdan kırışıklar iner. Köşe rengi: direk ve
## dikiş dibinde, etekte ve fenerden uzakta koyu, fenerin karşısında açık. Desenin yeri eskisiyle aynı (karo 6 m).
func _duvar(ton: Color) -> void:
	const N := 16
	const SUT := 14
	const SIRA := 9
	var H := 5.0
	var karo: float = float(MekanDoku.KARO.get("otag_kumas", 6.0))
	var fener: Array = []
	for k in 6:
		fener.append(TAU * k / 6.0 + 0.3)
	var nokta := func(i: int, u: float, t: float) -> Array:      # t: 0 etek … 1 üst
		var a := TAU * (i + u) / N
		var bag := absf(sin(PI * u))                              # 0 direkte, 1 ortada
		var kir := 0.0                                             # bağ yerinden eğik inen kırışık
		for y0: float in [0.96, 0.5]:
			var dy := t - y0
			var d0 := minf(u, 1.0 - u)
			kir += 0.030 * sin((d0 * 34.0 - dy * 16.0)) * exp(-d0 * 5.0) * exp(-absf(dy) * 4.5)
		var pile := 0.020 * sin(u * TAU * 6.0 + 1.3 * sin(i * 2.1 + t * 1.7)) * (0.35 + 0.65 * (1.0 - t))
		pile *= smoothstep(0.0, 0.09, minf(u, 1.0 - u))      # direkte sıfır: iki dilim aynı yerde birleşsin (arasından gök sızıyordu)
		var r := RADIUS - 0.07 + 0.13 * bag * (0.55 + 0.45 * sin(PI * clampf(t * 0.9 + 0.1, 0.0, 1.0))) + kir + pile
		var y := H * t - 0.05 * bag * smoothstep(0.8, 1.0, t)
		var yak := 9.0
		for f: float in fener:
			yak = minf(yak, absf(wrapf(a - f, -PI, PI)))
		var fen := exp(-pow(yak * 2.9, 2.0) - pow((t - 0.52) * 1.75, 2.0))
		var g := lerpf(0.46, 1.12, fen)
		g *= lerpf(0.52, 1.0, smoothstep(0.0, 0.075, minf(u, 1.0 - u)))      # direğin gölgesi
		g *= lerpf(0.6, 1.0, smoothstep(0.0, 0.16, t)) * lerpf(1.0, 0.7, smoothstep(0.86, 1.0, t))
		g *= clampf(1.0 + (kir + pile) * -7.0, 0.72, 1.16)
		return [Vector3(sin(a) * r, maxf(y, 0.0), cos(a) * r), Vector2(RADIUS * (a - 0.2) / karo, 1.0 - t), Color(minf(g * 1.02, 1.0), minf(g * 0.96, 1.0), minf(g * 0.9, 1.0))]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		for x in SUT:
			var u0 := float(x) / SUT
			var u1 := float(x + 1) / SUT
			var a0 := TAU * (i + u0) / N
			var a1 := TAU * (i + u1) / N
			if a1 < 0.2 or a0 > TAU - 0.2:      # giriş aralığı
				continue
			if a0 < 0.2:
				u0 = 0.2 * N / TAU
			if a1 > TAU - 0.2:
				u1 = (TAU - 0.2) * N / TAU - i
			for y in SIRA:
				var a: Array = nokta.call(i, u0, float(y) / SIRA)
				var b: Array = nokta.call(i, u1, float(y) / SIRA)
				var c: Array = nokta.call(i, u0, float(y + 1) / SIRA)
				var d: Array = nokta.call(i, u1, float(y + 1) / SIRA)
				for v: Array in [a, d, b, a, c, d]:
					st.set_color(v[2])
					st.set_uv(v[1])
					st.add_vertex(v[0])
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "OtagDuvari"
	mi.mesh = st.commit()
	var m := MekanDoku.mat("otag_kumas", ton, true).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("mekan_doku", "otag_kumas")
	mi.set_meta("no_bake", true)
	add_child(mi)
	# Direkler ve bağları: direk kumaşın önünde, ip iki yerde dolanır, ucu sarkar
	var dr: Array = []
	var ip: Array = []
	var topuz: Array = []
	for i in range(1, N):
		var a := TAU * i / N
		var dis := Vector3(sin(a), 0, cos(a))
		var yan := Vector3(cos(a), 0, -sin(a))
		var p := dis * (RADIUS - 0.17)
		dr.append([p, p + Vector3(0, 4.86, 0), 0.05])
		topuz.append([p + Vector3(0, 0.0, 0), p + Vector3(0, 0.16, 0), 0.066])
		for y: float in [2.5, 4.72]:
			if i == 8 and y < 3.0:      # tahtın ardındaki asma kumaşın arkası
				continue
			for k in 3:
				var q := p + Vector3(0, y + k * 0.035, 0)
				ip.append([q - yan * 0.062 - dis * 0.03, q + yan * 0.062 - dis * 0.03, 0.013])
				ip.append([q - yan * 0.062 - dis * 0.03, q - yan * 0.05 + dis * 0.12, 0.012])
				ip.append([q + yan * 0.062 - dis * 0.03, q + yan * 0.05 + dis * 0.12, 0.012])
			ip.append([p + Vector3(0, y, 0) - dis * 0.055 + yan * 0.02, p + Vector3(0, y - 0.24, 0) - dis * 0.06 + yan * (0.035 + 0.02 * sin(i * 2.0)), 0.011])
	var MK := preload("res://scripts/level/mutfak.gd")
	MK.direkler(self, dr, Color("7a5230"), 31)
	MK.direkler(self, topuz, Color("b8893a"), 32)
	MK.direkler(self, ip, Color("c9b182"), 33)


## Çadır tavanı on altı dilimdir: dilimlerin arası dikişli ve sırma kordonlu, kumaş iki dikiş arasında kendi ağırlığıyla sarkar
## (oylama 2: tek düz desenli koni duvar kâğıdı gibiydi). Desenin adımı MekanDoku.koni ile aynı.
func _dilimli_tavan() -> void:
	const N := 16
	const SUT := 8
	const SIRA := 12
	var r0 := RADIUS + 0.05
	var r1 := 0.6
	var y0 := 5.0
	var y1 := 9.0
	var eg := Vector2(r0 - r1, y1 - y0).length()
	var k: float = float(MekanDoku.KARO.get("otag_tavan", 2.0))
	var tekrar := maxf(1.0, roundf(TAU * r0 / k))
	var ic := Vector2(-(y1 - y0), r1 - r0) / eg      # (r, y): içeri ve aşağı
	var nokta := func(i: int, u: float, t: float) -> Array:
		var a := TAU * (i + u) / N
		var r := lerpf(r0, r1, t)
		var sark := 0.13 * (TAU * r / N) * sin(PI * u) * sin(PI * clampf(t * 0.94 + 0.03, 0.0, 1.0))
		var rr := r + ic.x * sark
		var kose := smoothstep(0.0, 0.26, minf(u, 1.0 - u))
		return [Vector3(sin(a) * rr, lerpf(y0, y1, t) + ic.y * sark, cos(a) * rr), Vector2(tekrar * (i + u) / N, eg / k * (1.0 - t)), Color.WHITE * lerpf(0.5, 1.0, kose)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kordon: Array = []
	for i in N:
		for x in SUT:
			for y in SIRA:
				var a: Array = nokta.call(i, float(x) / SUT, float(y) / SIRA)
				var b: Array = nokta.call(i, float(x + 1) / SUT, float(y) / SIRA)
				var c: Array = nokta.call(i, float(x) / SUT, float(y + 1) / SIRA)
				var d: Array = nokta.call(i, float(x + 1) / SUT, float(y + 1) / SIRA)
				for v: Array in [a, b, d, a, d, c]:
					var cc: Color = v[2]
					cc.a = 1.0
					st.set_color(cc)
					st.set_uv(v[1])
					st.add_vertex(v[0])
		var p0: Vector3 = nokta.call(i, 0.0, 0.0)[0]
		var p1: Vector3 = nokta.call(i, 0.0, 1.0)[0]
		var oa := TAU * i / N
		var of := Vector3(sin(oa) * ic.x, ic.y, cos(oa) * ic.x) * 0.03
		kordon.append([p0 + of, p1 + of, 0.026])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "DilimliTavan"
	mi.mesh = st.commit()
	var m := MekanDoku.mat("otag_tavan", Color(0.95, 0.9, 0.88), true).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	preload("res://scripts/level/mutfak.gd").direkler(self, kordon, Color("b8893a"), 16)
	Props.ring(self, RADIUS - 0.1, RADIUS - 0.03, Vector3(0, 4.98, 0), Color("b8893a"))


## Pileli, sarkan kumaş levha (perde, zokak, sancak bezi): a → b arası, y0 … y1. Desen dokusu MekanDoku'dan; iki yüzlü.
## opts: pile (m başına), derin (pile derinliği, m), karo (u, m), dik (v karo sayısı; 0 = boy boyunca tek), sark (askılar arası
## üst kenar sarkması, m), aski (askı aralığı sayısı), topla (alt/orta toplanma 0…1: iki yana toplanmış perde)
static var _pile_mat := {}
static func pileli(parent: Node3D, a: Vector3, b: Vector3, y0: float, y1: float, ad: String, ton := Color.WHITE, opts := {}) -> MeshInstance3D:
	var key := "%s|%s" % [ad, ton.to_html()]
	if not _pile_mat.has(key):
		var pm := MekanDoku.mat(ad, ton, true).duplicate() as StandardMaterial3D
		pm.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		pm.backlight_enabled = true
		pm.backlight = Color(0.16, 0.08, 0.05)
		_pile_mat[key] = pm
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var yon := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var dik := Vector3(-yon.z, 0, yon.x)
	var pile: float = opts.get("pile", 3.0)
	var derin: float = opts.get("derin", 0.05)
	var karo: float = opts.get("karo", float(MekanDoku.KARO.get(ad, 2.0)))
	var dk: float = opts.get("dik", 0.0)
	var sark: float = opts.get("sark", 0.03)
	var aski: int = opts.get("aski", 3)
	var topla: float = opts.get("topla", 0.0)
	var u0: float = opts.get("u0", 0.0)
	var nx := clampi(int(L * pile * 7.0), 10, 160)
	var ny := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny + 1:
		var v := float(j) / ny
		for i in nx + 1:
			var t := float(i) / nx
			var x := t * L
			var ust := y1 - sark * absf(sin(t * aski * PI))
			var w := derin * (0.35 + 0.65 * v) * (sin(x * pile * TAU + 0.9 * sin(x * 2.3)) * 0.7 + 0.3 * sin(x * pile * 3.1 + 1.7))
			var k := 1.0 - topla * sin(clampf(v * 1.35, 0.0, 1.0) * PI) * 0.8      # beli bağlı perde
			st.set_uv(Vector2(u0 + x / karo, v * (dk if dk > 0.0 else 1.0)))
			st.add_vertex(Vector3(a.x, 0, a.z) + yon * (x * k) + dik * w + Vector3(0, lerpf(ust, y0 + 0.012 * sin(x * 9.0), v), 0))
	for j in ny:
		for i in nx:
			var p := j * (nx + 1) + i
			for q: int in [p, p + 1, p + nx + 1, p + 1, p + nx + 2, p + nx + 1]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Pile_" + ad
	mi.mesh = st.commit()
	mi.material_override = _pile_mat[key]
	mi.set_meta("mekan_doku", ad)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi


## G26b: dokulu zemin (ahşap döşeme) ve kilim halılar (dörtgen; halı modeli 0,2 m kalın çıktı: DÜZELTME 19 "< 3 cm, yoksa
## dörtgen + kilim"). Kilimin bordürü uzun kenarlarda (v halının eni boyunca tek karo).
func _floor_dokulu() -> void:
	var fz := Props.solid(self, Vector3(RADIUS * 2 + 2, 0.1, RADIUS * 2 + 4), Vector3(0, -0.05, 1), Color("5a3a24"))
	fz.get_child(0).visible = false
	fz.set_meta("adim", "wood")
	MekanDoku.zemin(self, Vector3(0, 0.001, 1), Vector2(RADIUS * 2 + 2, RADIUS * 2 + 4), "ahsap_doseme", Color(1.15, 1.05, 0.95))
	var rugs := [[Vector3(0, 0.012, 0.5), Vector2(9.0, 5.0)], [Vector3(-4.6, 0.014, 0), Vector2(5.0, 2.8)], [Vector3(4.6, 0.014, 0), Vector2(5.0, 2.8)]]
	for r: Array in rugs:
		var sz: Vector2 = r[1]
		preload("res://scripts/ses/zemin_ses.gd").bolge(self, "carpet", r[0], Vector3(sz.x, 0.6, sz.y))
		MekanDoku.kilim(self, (r[0] as Vector3) * Vector3(1, 0, 1) + Vector3(0, 0.002, 0), sz, 90.0)      # bordürü dört kenarda, uçları saçaklı


func _build_floor() -> void:
	if dokulu():
		_floor_dokulu()
		_esya()
		return
	Props.solid(self, Vector3(RADIUS * 2 + 2, 0.1, RADIUS * 2 + 4), Vector3(0, -0.05, 1), Color("5a3a24"))
	var rugs := [[Vector3(0, 0.01, 0.5), Vector3(5.0, 0.02, 9.0), Color("8a1c24"), Color("d8b040")],
		[Vector3(-4.6, 0.012, 0), Vector3(2.8, 0.02, 5.0), Color("2a3a6a"), Color("c8a060")],
		[Vector3(4.6, 0.012, 0), Vector3(2.8, 0.02, 5.0), Color("2a5a4a"), Color("c8a060")]]
	for r in rugs:
		var pos: Vector3 = r[0]
		var size: Vector3 = r[1]
		Props.box(self, size, pos, r[3])
		Props.box(self, size - Vector3(0.4, -0.004, 0.4), pos + Vector3(0, 0.003, 0), r[2])
		Props.box(self, Vector3(size.x * 0.4, 0.028, size.z * 0.3), pos + Vector3(0, 0.006, 0), r[3])
	# Minderler (G26: modeller varsa yerine yan duvarlarda sedirler; bkz. _esya)
	if _esya():
		return
	for k in 6:
		var x := -3.0 + k * 1.2
		if absf(x) < 1.2:
			continue
		Props.box(self, Vector3(0.9, 0.25, 0.9), Vector3(x, 0.13, -3.6), Color("c8323a") if k % 2 == 0 else Color("d8b040"))


## Tahtın kürsüsü (üstü 0,7 m; önü çarpışma kutusuyla aynı z −5,8): ceviz kaplama, yaldızlı kenar, üstünde ve önünden sarkan
## halı, sol yanda iki basamak
func _taht_kursusu(t: Vector3) -> void:
	var MK := preload("res://scripts/level/mutfak.gd")
	var on := t.z + 0.4
	var arka := t.z - 2.25
	var orta := (on + arka) * 0.5
	var L := on - arka
	var ceviz := Color("5a3420")
	var l: Array = []
	for i in 10:
		l.append([Vector3(4.2, 0.04, L / 10.0 - 0.004), Vector3(0, 0.66, arka + (i + 0.5) * L / 10.0), ceviz.lightened(0.04 * (i % 3))])
	for i in 9:      # ön yüz: dikme ve çökertme pano
		var x := -1.86 + i * 0.465
		l.append([Vector3(0.455, 0.56, 0.03), Vector3(x, 0.33, on - 0.035), ceviz.darkened(0.12 + 0.05 * (i % 2))])
	for i in 10:
		l.append([Vector3(0.075, 0.6, 0.045), Vector3(-2.065 + i * 0.459, 0.33, on - 0.02), ceviz])
	for s: float in [-1.0, 1.0]:
		for i in 3:
			l.append([Vector3(0.04, 0.205, L), Vector3(s * 2.08, 0.115 + i * 0.21, orta), ceviz.darkened(0.06 * i)])
	for i in 2:      # sol yanda basamaklar
		var h := 0.46 - i * 0.23
		var bx := -2.26 - i * 0.3
		l.append([Vector3(0.32, 0.04, 0.95), Vector3(bx, h, orta), ceviz.lightened(0.08)])
		l.append([Vector3(0.03, h, 0.9), Vector3(bx - 0.13, h * 0.5, orta), ceviz])
		for s: float in [-1.0, 1.0]:
			l.append([Vector3(0.28, h, 0.03), Vector3(bx, h * 0.5, orta + s * 0.43), ceviz])
	MK.kalaslar(self, l)
	var y: Array = []
	for yy: float in [0.05, 0.635]:
		y.append([Vector3(-2.1, yy, on + 0.005), Vector3(2.1, yy, on + 0.005), 0.022])
		for s: float in [-1.0, 1.0]:
			y.append([Vector3(s * 2.105, yy, on), Vector3(s * 2.105, yy, arka), 0.022])
	MK.direkler(self, y, Color("c79a3a"), 8)
	MK.hali(self, Vector3(0, 0.681, orta + 0.02), 90.0, Vector2(L - 0.08, 3.7), {"gd": GD_OTAG})
	# Önden sarkan sırmalı örtü
	pileli(self, Vector3(-1.1, 0, on + 0.045), Vector3(1.1, 0, on + 0.045), 0.2, 0.7, "otag_tavan", Color(0.95, 0.8, 0.8), {"pile": 0.8, "derin": 0.018, "aski": 0, "karo": 1.5, "dik": 2.0})
	var ps: Array = [[Vector3(-1.1, 0.205, on + 0.05), Vector3(1.1, 0.205, on + 0.05), 0.014]]
	for i in 37:
		var px := -1.08 + i * 0.06
		ps.append([Vector3(px, 0.205, on + 0.05), Vector3(px + 0.004 * sin(i * 2.1), 0.1, on + 0.05), 0.012])
	MK.direkler(self, ps, Color("c79a3a"), 9)


func _build_throne() -> void:
	var t := THRONE
	var kursu := Props.solid(self, Vector3(4.2, 0.4, 2.0), t + Vector3(0, 0.2, -0.6), Color("6a3a24"))
	var minder := Props.solid(self, Vector3(4.0, 0.3, 1.8), t + Vector3(0, 0.55, -0.6), Color("b3262d"))   # minder (Fatih üstünde durur)
	# G26: oymalı taht modeli kürsünün üstünde, Fatih'in ayakları minderin hizasında (çarpışma kutuları aynı)
	# G26b: taht 0,4 m geriye (Fatih tahtın oturağının önünde, minderin üstünde durur; iç içe görünüyordu)
	# Taht, halı serili alçak bir kürsünün üstünde ve Fatih'in arkasında: Sultan oturağın üstünde ayakta duruyordu
	var taht := GModel.koy(self, "otag_ici_taht", t + TAHT_YERI, 180.0, _taht_hedef())
	if taht != null:
		_taht_kursusu(t)
		minder.get_child(0).visible = false
		kursu.get_child(0).visible = false
	else:
		Props.box(self, Vector3(4.0, 1.2, 0.4), t + Vector3(0, 1.1, -1.4), Color("8a1c24"))
		for s in [-1, 1]:
			Props.box(self, Vector3(0.9, 0.5, 0.9), t + Vector3(s * 1.2, 0.95, -0.9), Color("d8b040"))
	# Arkada sancak ve tuğ. G26b: sancak bezi tahtın ardındaki duvara asılı (0,9 m önünde havada duruyordu), kumaş dokulu
	if dokulu():
		var zw := -sqrt(RADIUS * RADIUS - 1.5 * 1.5) + 0.12
		# Sırığa asılı ağır kumaş: üstte halkalı sırık, hafif kıvrım, altta sırma püskül şeridi (düz bir levhaydı)
		pileli(self, Vector3(-1.5, 0, zw), Vector3(1.5, 0, zw), 1.3, 4.76, "otag_tavan", Color(1.0, 0.86, 0.86), {"pile": 1.1, "derin": 0.035, "aski": 6, "sark": 0.045, "karo": 1.5, "dik": 2.0})
		var MK2 := preload("res://scripts/level/mutfak.gd")
		# Sırık duvar kemerlerinin sivri uçlarının üstünde (4,3'teyken iki beyaz uç perdenin ardından çıkıyordu)
		MK2.direkler(self, [[Vector3(-1.66, 4.8, zw + 0.02), Vector3(1.66, 4.8, zw + 0.02), 0.035]], Color("b8893a"), 4)
		var ps: Array = []
		for i in 50:
			var px := -1.47 + i * 0.06
			ps.append([Vector3(px, 1.33, zw + 0.03), Vector3(px + 0.004 * sin(i * 2.1), 1.19 + 0.008 * sin(i * 1.3), zw + 0.03), 0.014])
		ps.append([Vector3(-1.5, 1.335, zw + 0.035), Vector3(1.5, 1.335, zw + 0.035), 0.02])
		MK2.direkler(self, ps, Color("c79a3a"), 6)
		_madalyon(Vector3(0, 3.78, zw + 0.05))      # Sultan'ın başının üstünde (3,0'da başında hale gibi duruyordu)
	else:
		Props.box(self, Vector3(3.0, 3.0, 0.05), t + Vector3(0, 2.8, -1.9), Color("8a1c24"))
		_madalyon(t + Vector3(0, 3.0, -1.875))
	preload("res://scripts/level/tug.gd").koy(self, t + Vector3(2.4, 0, -1.6), 3.1, 0.4)
	# Katip masası (G26: rahle modeli; çarpışma aynı kutu)
	var d := Vector3(-4.2, 0, -2.5)
	var km := Props.solid(self, Vector3(1.4, 0.5, 0.8), d + Vector3(0, 0.25, 0), Color("6a4a30"))
	if GModel.koy(self, "otag_ici_rahle", d, 140.0, {"on": "+x", "uyum": "boy", "boy": 0.72, "kat": "ahsap", "gd": GD_OTAG}) != null:
		km.get_child(0).visible = false
		return
	Props.box(self, Vector3(0.5, 0.02, 0.35), d + Vector3(0, 0.51, 0), Color("efe6cf"), Vector3(0, 10, 0))
	Props.cyl(self, 0.05, 0.08, d + Vector3(0.4, 0.55, 0.1), Color("1a1a1e"), Vector3.ZERO, 6)


## G26: otağın eşyası (G-model): yan duvarlarda sedirler, köşelerde mangal, hazine sandığı, kılıç askısı, ibrik-leğen,
## harita sehpası, sofra. Oyuncu, iç oğlanı ve divan yolları (merkez |x| < 3,4) açık; her birinin görünmez çarpışma kutusu.
## Dönen: kuruldu mu (bayrak kapalıysa bugünkü minderler).
const GD_OTAG := false
func _esya() -> bool:
	if not GModel.acik() or not GModel.var_mi("sedir2"):
		return false
	var liste := [
		# [model, konum, yaw, hedef, kutu]
		# G26b: sedirler `sedir2` gerçek ölçüde (2,0 × 0,8 m; yaslığı duvarda), her yan duvarda iki
		["sedir2", Vector3(-7.9, 0, -2.2), -112.0, GModel.gercek_hedef("sedir2", {"on": "+x"}), Vector3(2.0, 0.6, 0.9)],
		["sedir2", Vector3(-7.2, 0, -4.4), -127.0, GModel.gercek_hedef("sedir2", {"on": "+x"}), Vector3(2.0, 0.6, 0.9)],
		["sedir2", Vector3(7.9, 0, -2.2), 112.0, GModel.gercek_hedef("sedir2", {"on": "+x"}), Vector3(2.0, 0.6, 0.9)],
		["sedir2", Vector3(7.2, 0, -4.4), 127.0, GModel.gercek_hedef("sedir2", {"on": "+x"}), Vector3(2.0, 0.6, 0.9)],
		["otag_ici_mangal", Vector3(-4.0, 0, 2.9), 0.0, {"uyum": "boy", "boy": 0.75}, Vector3(0.9, 0.75, 0.9)],
		["otag_ici_hazine_sandigi", Vector3(5.6, 0, -5.4), 134.0, {"on": "-z", "uyum": "boy", "boy": 0.75}, Vector3(1.0, 0.75, 0.7)],
		["otag_ici_kilic_askisi", Vector3(-5.5, 0, -5.6), -135.0, {"on": "+x", "uyum": "boy", "boy": 1.7}, Vector3(1.4, 1.7, 0.6)],
		# G26b: harita masası `harita_masasi2` (kabartma şehir maketi; dikenli kara dağlar yok), gerçek ölçü 1,4 m
		["harita_masasi2", Vector3(-6.4, 0, 3.4), 20.0, GModel.gercek_hedef("harita_masasi2"), Vector3(1.4, 0.45, 1.4)],
		["otag_ici_sofra", Vector3(6.3, 0, 3.2), 0.0, {"uyum": "boy", "boy": 0.45}, Vector3(1.1, 0.45, 1.1)],
	]
	for e: Array in liste:
		var hd: Dictionary = (e[3] as Dictionary).duplicate()
		hd["gd"] = GD_OTAG
		if GModel.koy(self, String(e[0]), e[1], float(e[2]), hd) == null:
			continue
		var bx: Vector3 = e[4]
		var b := Props.solid(self, bx, (e[1] as Vector3) + Vector3(0, bx.y * 0.5, 0), Color.WHITE, Vector3(0, float(e[2]), 0))
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
	# G26b: ibrik ve leğen (0,3 m) sofranın üstünde (havada ve yeniçerinin içinde duruyordu)
	var sofra_y := GModel.yuzey_y("otag_ici_sofra", {"uyum": "boy", "boy": 0.45}, 0.0, 0.0, 3.0)
	if sofra_y != -INF:
		GModel.koy(self, "otag_ici_ibrik_legen", Vector3(6.3, sofra_y - GModel.GOMME + 0.005, 3.2), 30.0, {"uyum": "boy", "boy": 0.3, "gd": GD_OTAG})
	return true


const TAHT_YERI := Vector3(0, 0.7, -1.42)
var _ayakta := Vector3.INF        # Fatih oturuyorsa kalkınca duracağı yer


static func _taht_hedef() -> Dictionary:
	return {"on": "+x", "ayak": Vector2(2.3, 1.42), "boy": 1.62, "kat": "ahsap", "gd": GD_OTAG}


## Fatih tahtta oturur (12, mektubu burunda vermiş olan: "genç adam şimdi tahtında oturuyor"). Taht modeli yoksa ayakta kalır
func fatih_otur() -> bool:
	if not GModel.acik() or not GModel.var_mi("otag_ici_taht"):
		return false
	var oy := GModel.yuzey_y("otag_ici_taht", _taht_hedef(), 0.0, -0.32, 1.1)      # taht 180° dönük: önü yerelde -z
	if oy < 0.3 or oy > 0.8:
		return false
	_ayakta = fatih.position
	var yer := THRONE + TAHT_YERI + Vector3(0, oy - 0.44 * fatih.scale.y, 0.32)
	fatih.discount_move(yer - fatih.position)
	fatih.position = yer
	fatih.rotation.y = 0.0
	fatih.set_activity("sit")
	return true


func fatih_kalk() -> void:
	if _ayakta == Vector3.INF:
		return
	fatih.set_activity("")
	if GameState.autotest and not GameState.pace:
		fatih.discount_move(_ayakta - fatih.position)
		fatih.position = _ayakta
	else:
		Audio.sfx_at("cloth", fatih, -10.0)
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(fatih, "position", _ayakta, 1.3)
		await tw.finished
	_ayakta = Vector3.INF


func _build_people() -> void:
	# Fatih: genç sultan, büyük kavuk, kırmızı-altın kaftan
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	fatih.position = THRONE + Vector3(0, 0.7, -0.5)
	fatih.scale = Vector3(1.08, 1.08, 1.08)
	fatih.set_meta("el_tur", 3)      # bir eli kuşağında, öbürü salık; gövde hafif yana dönük (tahtın önünde dimdik, eller kavuşuk put gibiydi)
	fatih.rotation.y = 0.24
	# W19M onarım (Ö1): sunmaya gelen iç oğlanı tahttaki Sultan'ı yana itiyordu (Person yana çekilme): 12'de Fatih tahtın
	# 0,74-0,80 m yanına kayıyor (mv1 s12n), sunuş yeri onu izleyince her sunuşta 0,36-0,47 m daha kayıyordu (r12n3); iç oğlanı
	# Fatih'in sol yanında kalıp el arası 0,27-0,60 oluyordu. Sultan yerinden itilmez. GDERI_TAHTYER0=1: eski
	if not OS.has_environment("GDERI_TAHTYER0"):
		fatih.set_meta("no_yield", true)
	add_child(fatih)
	page = Person.new({"coat": Color("efe0b8"), "pants": Color("8a1c24"), "hat": "bork", "skin": Color("e6b88a"), "hair": Color("2a1e14")})
	page.position = PAGE_HOME
	page.set_meta("no_talk", true)
	page.set_meta("no_chat", true)
	# İç oğlanı asker değil: muhafızın eşi yeniçeri modeliydi (börk, pala bıyık, kuşağında bıçak). Kadroda bıyıksız genç yok; sarıklı sivil giyer
	page.set_meta("gderi_sivil", true)
	page.set_meta("gderi_model", "osm_sarikli_sivil")
	add_child(page)
	scribe = Person.new({"coat": Color("3a4a3a"), "pants": Color("2a2a24"), "hat": "turban", "beard": true, "robe": Color("3a4a3a"), "skin": Color("d9a07a")})
	scribe.set_meta("gderi_tip", "osm_ulema")      # G25b: kadro modeli tipi
	scribe.position = Vector3(-4.2, 0, -1.6)
	scribe.rotation.y = PI * 0.8
	add_child(scribe)
	for s in [-1, 1]:
		var g := Soldier.new(Color("b3262d") if s < 0 else Color("2f5fa8"), "stand", "bork")
		g.position = THRONE + Vector3(s * 3.0, 0, 0.6)
		add_child(g)
		guards.append(g)
	# Divan: yan halılarda ayakta vezirler ve ulema (ortaya bakar); kapıdan tahta giden yolun iki yanında muhafızlar
	var robes := [Color("2f4a6a"), Color("3a6b3a"), Color("f0e8d8"), Color("6a4a2c"), Color("5a2a4a"), Color("2a5a5a")]
	# Oylama 3: altısı da aynı duruşta, aynı boyda, cetvelle dizilmişti. Her birinin eli, boyu, ağırlığı ve döndüğü yer kendine göre;
	# [el duruşu (GDeri.EL_TUR), boy]
	var durus := [[2, 1.04], [3, 0.98], [6, 0.94], [0, 1.01], [4, 0.98], [0, 1.03]]
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var du: Array = durus[i]
		var v := Person.new({"coat": robes[i], "pants": Color("2a2a30"), "hat": "vizier" if i < 4 else "turban", "beard": true,
			"mustache": true, "robe": robes[i], "hair": [Color("6a6a6a"), Color("2a1e14"), Color("8a8a8a")][i % 3], "skin": Color("d9a07a"), "n": i})
		v.set_meta("gderi_tip", "osm_vezir" if i < 4 else "osm_ulema")      # G25b: kadro modeli tipi
		v.set_meta("gderi_model", ["vezir", "vezir2", "vezir2", "vezir", "osm_ulema", "osm_sarikli_sivil"][i])      # altı kişi, dört ayrı giysi (hepsi yeşil kaftanlıydı)
		v.set_meta("no_talk", true)
		v.set_meta("no_chat", true)     # huzurda sohbet edilmez
		v.set_meta("el_tur", du[0])
		v.scale = Vector3.ONE * float(du[1])
		# Kör oylama 3: herkes ayrı yöne bakıyordu. Solda üçü harita masasının (-6,4, 3,4) başında (duvar yanı) yarım daire, sağda üçü
		# birbirine dönük; [yer, baktığı nokta]
		var kd: Array = [[Vector3(-6.6, 0, 1.92), Vector3(-6.4, 0, 3.4)], [Vector3(5.35, 0, -0.75), Vector3(6.6, 0, -0.1)], [Vector3(-7.8, 0, 2.75), Vector3(-5.4, 0, 3.2)],
			[Vector3(6.55, 0, 0.55), Vector3(5.75, 0, -0.75)], [Vector3(-7.05, 0, 4.7), Vector3(-6.3, 0, 2.6)], [Vector3(6.75, 0, -0.95), Vector3(5.6, 0, -0.1)]][i]
		v.position = kd[0]
		var ba: Vector3 = (kd[1] as Vector3) - (kd[0] as Vector3)
		v.rotation.y = atan2(ba.x, ba.z)
		add_child(v)
		divan.append(v)
		if i == 5 and EsyaModel.acik() and EsyaModel.var_mi("esya_sehzade_defteri"):      # defterdarın koltuğunda defteri
			v.tuck(EsyaModel.kur("esya_sehzade_defteri", AABB(Vector3(-0.095, -0.03, -0.135), Vector3(0.19, 0.06, 0.27)),
				{"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"}))
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var g := Soldier.new([Color("b3262d"), Color("2f5fa8")][i / 2], "stand", "bork")
		g.position = Vector3(side * 2.5, 0, 4.3 + (i / 2) * 2.0)
		g.rotation.y = -side * PI * 0.5
		add_child(g)
		g.equip("spear")


## Sultan'ın önüne oyuncu kendisi yürür: divan başını çevirir, o yaklaşırken fısıldaşır. Otağın içinde gezinebilir; TOLGA_SPOT
## hizasına gelince durulur (eskiden perde açılınca kendiliğinden kürsüye yürütülüyordu). Otomatik testte beklemez
func huzura_yuru(pl: Player, hud: Hud) -> void:
	divan_bak(pl)
	if GameState.autotest:
		return
	hud.set_objective(tr("UI_OBJ12_YURU"), to_global(TOLGA_SPOT + Vector3(0, 0.1, 0)), 1.0)
	pl.frozen = false
	var fisildadi := false
	while is_inside_tree():
		var yer := to_local(pl.global_position)
		if yer.z <= TOLGA_SPOT.z + 1.0 and Vector2(yer.x, yer.z).length() < RADIUS - 0.5:      # içeride ve hizada
			break
		await get_tree().process_frame
		if not fisildadi and to_local(pl.global_position).z < 4.6:
			fisildadi = true
			divan_tepki("fisilti")
	pl.frozen = true
	hud.set_objective("")


## Divan gelene bakar (kim: null ise yine kendi işine döner)
func divan_bak(kim: Node3D) -> void:
	for v in divan:
		if is_instance_valid(v):
			v.look_target = kim


## Huzurda söylenene divanın tepkisi: "fisilti", "saskin", "onay", "gul". Herkes aynı anda değil, birer ikişer
const DIVAN_TEPKI := {"fisilti": ["whisper", "think", "whisper"], "saskin": ["surprise", "whisper", "think"], "onay": ["nod", "nod", "think"],
	"gul": ["laugh", "nod", "whisper"]}
var _divan_no := 0

func divan_tepki(tur: String) -> void:
	if GameState.autotest and not GameState.pace:
		return
	_divan_no += 1
	var no := _divan_no
	var liste: Array = DIVAN_TEPKI.get(tur, ["nod"])
	for i in divan.size():
		var v := divan[(i * 5 + no) % divan.size()]
		get_tree().create_timer(0.15 + i * 0.32, false).timeout.connect(func():
			if no == _divan_no and is_instance_valid(v) and not v.is_busy():
				v.emote(liste[i % liste.size()]))


## İç oğlanı (yerel koordinatta) bir yere yürür; bacaklar tween hızından yürür, halıda yumuşak adım.
## W19M onarım (adım 16): iç oğlanı yürümeye yönüne TEK KAREDE dönerek başlıyordu (face_toward): 12'de Nihat'tan aldığı form
## elinde bir karede 1,03 m sıçrayıp 170° dönüyordu (mv1 s12n f187; r12n3 f190: 1,02 m). Dönüş sinüsle; tepe hızı (rad/s)
## 1/15 sn'lik karede 14,5° (eşya dönüşü ölçütü kare başı ≤ 15°), 180° dönüş 1,3 sn. GDERI_PAGEDON0=1: eski anlık dönüş
const SAYFA_DON_HIZ := 3.8
## Dönüş süresinin bu kesrinde yürüme başlar (sinüste açının %97,6'sı dönülmüş). 0,7'de (%79) kalan açıyı yürüyüşün
## gidiş yönüne dönmesi (Person, delta × 8) yakalamadaki 0,13 sn'lik karede tek karede kapatıyordu: eldeki form 0,76 m
## sıçrayıp 43,9° dönüyordu (r12n4 f285)
const SAYFA_DON_YURU := 0.9
static var SAYFA_DON := not OS.has_environment("GDERI_PAGEDON0")


## W20 FX-E (LOOKAUDIT kökü, 12:nihat "LOOKAUDIT raw ... kind=walk", koşudan koşuya 0-1): otomatik testte iç oğlanı
## yürümez, ışınlanır (Fatih'in yanından PAGE_HOME'a 1,77 m, tek karede). Bakış denetimi 0,25 sn'lik örnekte bunu 7 m/s
## yürüyüş sayıyordu (2 m'nin altı); iç oğlanı Fatih'e dönük (look_target) ve Person._process onu kayma yönüne delta × 8 ile
## çevirdiğinden açı örneğin düştüğü kareye göre 66-111° (FXELOOK izi, YOKLA açık da kapalı da). Stage.walk_to'nun hızlı yolu
## gibi ışınlama discount_move ile yürüyüşten düşülür (gövde kayma yönüne dönmez, denetim görmez). GDERI_FXE0=1 /
## GDERI_FXEISIN0=1: eski yol
static var FXE_ISIN := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEISIN0")


## Yürüyüşün sırası ve süren yürüyüş ile dönüş: yeni yürüyüş eskisini keser. Eve dönüş beklenmeden çağrılıyor (12); oyuncu
## hemen yeni eşya seçince iki yürüyüş çakışıyor, iç oğlanı kayıyor ya da eşyayı uzakta alıyordu
var _yuru_no := 0
var _yuru_tw: Tween
var _don_tw: Tween


func page_walk(to_local: Vector3) -> void:
	_yuru_no += 1
	var no := _yuru_no
	for es: Tween in [_yuru_tw, _don_tw]:
		if es != null and es.is_valid():
			es.kill()
	to_local.y = 0.0
	if GameState.autotest and not GameState.pace:
		var adim := to_global(to_local) - page.global_position
		if FXE_ISIN and page.is_inside_tree():
			page.discount_move(adim)
		page.position = to_local
		return
	if page.position.distance_to(to_local) < 0.05:
		return
	if SAYFA_DON:
		# W19M onarım: önce yerinde yumuşakça döner (sinüs; tepe hızı SAYFA_DON_HIZ), dönüşün SAYFA_DON_YURU'sünde yürümeye başlar
		var yon := to_global(to_local) - page.global_position
		var y0 := page.global_rotation.y
		var fark := wrapf(atan2(yon.x, yon.z) - y0, -PI, PI)
		if absf(fark) > 0.02:
			var ts := PI / 2.0 * absf(fark) / SAYFA_DON_HIZ
			_don_tw = create_tween()
			_don_tw.tween_method(func(a: float): page.global_rotation = Vector3(0, y0 + fark * a, 0), 0.0, 1.0, ts) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			await get_tree().create_timer(ts * SAYFA_DON_YURU, false).timeout
			if not is_instance_valid(page) or no != _yuru_no:
				return
	else:
		page.face_toward(to_global(to_local))
	var d := page.position.distance_to(to_local)
	var tw := create_tween()
	_yuru_tw = tw
	tw.tween_property(page, "position", to_local, maxf(d / 1.5, 0.05))
	for k in int(d / 0.55):
		get_tree().create_timer(k * 0.37, false).timeout.connect(func():
			if no == _yuru_no:
				Audio.sfx_at("footstep_soft_%d" % (k % 4 + 1), page, -14.0))
	while is_inside_tree() and no == _yuru_no and tw.is_valid() and tw.is_running():      # kesilen tween "finished" vermez: ona takılmasın
		await get_tree().process_frame


## Yürür, varınca bir noktaya (dünya) döner. Beklenmeden çağrılabilir: araya yeni yürüyüş girerse dönmez
func page_git(to_local: Vector3, bak: Vector3) -> void:
	var no := _yuru_no + 1
	await page_walk(to_local)
	if no == _yuru_no and is_inside_tree():
		await page_don(bak)


## Yerine döner, yüzü yine huzura (yürüdüğü yöne, çadır duvarına dönük kalıyordu)
func page_evine() -> void:
	await page_git(PAGE_HOME, to_global(PAGE_HOME + Vector3(-0.6, 0.0, 6.0)))


## W19M onarım 2 (çürütücü mv2: devirde alan iç oğlanı vereni bırakıp tek karede dönüyordu: 10a 126°, 12 26°): yürüyüş bitince
## face_toward tek karede döndürüyor, sonraki karede Person._process onu gidiş yönüne geri çeviriyordu: _last_pos yürüyüş
## tween'inin son adımından önce alındığından o karede mv sıfır değil, look_target yok, 7,5 fps'te delta × 8 > 1 (tek kare).
## Dönüş sinüsle (tepe SAYFA_DON_HIZ); tween Person._process'ten sonra işlediğinden bayat adımın çevirmesi görünmez, dönüş
## bitince mv sıfırdır. GDERI_PAGEYUZ0=1: face_toward
static var SAYFA_YUZ := not OS.has_environment("GDERI_PAGEYUZ0")


## İç oğlanı yerinde bir noktaya (dünya) yumuşakça döner; dönüş bitince döner
func page_don(hedef: Vector3) -> void:
	if not SAYFA_YUZ or (GameState.autotest and not GameState.pace):
		page.face_toward(hedef)
		return
	var yon := hedef - page.global_position
	if Vector2(yon.x, yon.z).length() < 0.01:
		return
	var y0 := page.global_rotation.y
	var fark := wrapf(atan2(yon.x, yon.z) - y0, -PI, PI)
	var ts := maxf(PI / 2.0 * absf(fark) / SAYFA_DON_HIZ, 0.1)
	if _don_tw != null and _don_tw.is_valid():
		_don_tw.kill()
	var td := create_tween()
	_don_tw = td
	td.tween_method(func(a: float):
		if is_instance_valid(page):
			page.global_rotation = Vector3(0, y0 + fark * a, 0), 0.0, 1.0, ts).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	while is_inside_tree() and td.is_valid() and td.is_running():
		await get_tree().process_frame


## Sancak bezindeki altın madalyon (p: bezin ön yüzünde merkez; +z odaya doğru). inceleme14 (10a/12 Fatih yakın kareleri):
## basık 10 dilimli küre tahtın ardında köşeli turuncu bir sekizgen gibi görünüyordu; yuvarlak kenarlı, kabartmalı disk
func _madalyon(p: Vector3) -> void:
	# Oylama 2 ("düz sarı daire"): kabartma halkalar uzaktan tek altın diske karışıyordu. Şemse gölgelendiricide çizilir.
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.92, 0.92 * 1.45)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/semse.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	mi.set_meta("no_bake", true)
	add_child(mi)


## W19M onarım (Ö1, çürütücü mv1: 12'de iç oğlanı→Fatih el arası 0,27-0,60): sunuş yeri (yerel) Fatih'in o anki yerine göre,
## PAGE_SUN'un tahta göre yanlığıyla (Fatih'in sağ eli yanı) ve kürsünün önünde. Fatih tahtın 0,74-0,80 m yanına itilmişken
## (z -6,84) sabit PAGE_SUN onun sol yanında kalıyor, Fatih sağ eliyle gövdesinin önünden 1,07 m uzanamıyordu (oyun r12n2:
## el arası 0,26-0,30). Fatih artık itilmiyor (no_yield, _build_people): yerindeyken bu PAGE_SUN'dur; başka bir yolla
## yer değiştirirse sunuş onu izler. GDERI_SUNYERI0=1: sabit PAGE_SUN
func sun_yeri() -> Vector3:
	if OS.has_environment("GDERI_SUNYERI0") or fatih == null or not is_instance_valid(fatih):
		return PAGE_SUN
	var f := to_local(fatih.global_position)
	return Vector3(f.x + PAGE_SUN.x - THRONE.x, 0.0, PAGE_SUN.z)


## W19 adım 16: iç oğlanının verenin önünde duracağı yer (yerel): verenden yakin yönünde DEVIR_ARA
static func devir_yakin(veren: Vector3, yakin: Vector3) -> Vector3:
	var yn := yakin - veren
	yn.y = 0.0
	var p := veren + (yn.normalized() if yn.length() > 0.01 else Vector3.BACK) * DEVIR_ARA
	p.y = 0.0
	return p


## Biri (Nihat, Tolga'nın yanındakiler) eşyayı Sultan'a sunacaksa iç oğlanı gelip alır, tahtın önünde eğilerek sunar.
## from: eşyanın şu an durduğu yer (verenin eli). Eşya Fatih'in elinde kalır (release_item ile bırakılır).
## giver: eşyayı elinde tutan kişi (W19 adım 16): iç oğlanı onun elinden, Fatih iç oğlanının elinden alır (Person.receive_from;
## aynı düğüm el ele geçer). Yoksa (ya da GDERI_DEVIR0) eski yol: eşya verenin elinden iç oğlanına, ondan Fatih'e uçar
func page_present(model: Node3D, from: Vector3, read := false, giver: Node3D = null) -> void:
	# İç oğlanı oyuncunun önünden geçip eşyayı alırken oyuncunun eli ve eşyası kadrajdan iner (10a'da iç oğlanı ve tuttuğu
	# form oyuncunun telsizli kolunun arkasında kalıyordu); tahtın önüne varınca el geri gelir
	var pl := get_tree().get_first_node_in_group("player") as Player
	if pl:
		pl.tuck_hand(true)
	var el_ele := Person.DEVIR and giver != null and is_instance_valid(giver) and Handover.rig_of(giver) != null \
			and Handover.rig_of(giver)._held != null
	var near := to_local(from).lerp(PAGE_AT_TOLGA, 0.5)
	if el_ele:
		# Eller buluşsun: iç oğlanı verenin DEVIR_ARA önünde durur (1,4 m'de kol erimi yetmiyordu, stüdyo v15u)
		near = devir_yakin(to_local(giver.global_position), near)
	await page_walk(near)
	await page_don(giver.global_position if el_ele else from)
	# Gösterdiği formun yazılı yüzü Sultan'a döner (GDeri._goster_donuk; yandan karede kameraya yarı dönüktü)
	page.set_meta("goster_alici", fatih)
	if el_ele:
		model = await page.receive_from(giver, model, false, false)
	else:
		await page.receive_item(model, from, false, false)
	await page_walk(sun_yeri() if el_ele else PAGE_AT_THRONE)
	if is_instance_valid(pl):
		pl.tuck_hand(false)
	await page_don(fatih.global_position)
	page.emote("nod")
	await Handover.wait(self, 0.4)
	if el_ele and model != null and is_instance_valid(model) and page.rig._held != null:
		await fatih.receive_from(page, null, read)
		page.remove_meta("goster_alici")
		page_evine()
		return
	var at := model.global_position if model != null and model.is_inside_tree() else page.global_position + Vector3(0, 1.2, 0)
	var m2 := model.duplicate() as Node3D if model != null else Handover.form_model()
	page.release_item()
	page.remove_meta("goster_alici")
	await fatih.receive_item(m2, at, read)
	page_evine()
