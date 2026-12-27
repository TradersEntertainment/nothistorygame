class_name FallenCity
extends Node3D
## 29 Mayıs 1453, öğleden sonra: kara surlarının iç kapısından (Aziz Romanos) Mese'ye uzanan cadde. Bölüm 26'da
## Sultan'ın alayı buradan geçer, oyuncu alayın yanında serbestçe dolaşır. LandWalls koordinatları: x sur boyunca,
## -z şehrin içine doğru.
##   · Caddenin iki yanında iki katlı evler: kurum lekeli, yanmış (çatısız, kömürleşmiş kirişler, içi köz),
##     çökmüş (duvar dişleri, sokağa taşan moloz). Kapıları kırık; bazı pencerelerde askerlerin diktiği sancaklar
##     (kaynaklar: yağmacılar girdikleri evi bayrakla işaretlerdi).
##   · Sol yanda kapısı açık bir kilise (önünde yaşlı bir papaz, içeriden sandık taşıyan askerler), sağda damı yanmış,
##     kemerli bir saray cephesi ve devrik sütunlu revak: Sultan burada durur.
##   · Sokakta devrik araba, kırık küpler, düşmüş kirişler; molozların üstünde tüten ateşler; ufukta duman sütunları ve
##     Ayasofya'nın kubbesi.
##   · Yan sokaklar molozla kapalı (görünmez sınır); caddenin sonunda yeniçeri sırası.

const Cephe := preload("res://scripts/level/cephe.gd")
const MUTFAK := preload("res://scripts/level/mutfak.gd")
const KARADAN := preload("res://scripts/level/karadan_kit.gd")
const KUMAS := preload("res://scripts/world/ist/kumas.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Kir := preload("res://scripts/level/kir_esya.gd")
const AYA := preload("res://scripts/level/ayasofya_model.gd")
const ZEMIN := preload("res://scripts/level/zemin.gd")
const KOMUR := Color("2c2521")
const STREET := 4.5            # caddenin yarı genişliği (evlerin cephesi x ±4.5)
const Z0 := -4.4
const Z1 := -86.0
const PALACE := Vector3(4.5, 0.0, -64.0)     # saray cephesinin ortası (sağ)
const CHURCH := Vector3(-4.5, 0.0, -40.0)    # kilisenin cephesinin ortası (sol)
const STOP := Vector3(1.2, 0.0, -63.0)       # Sultan'ın durduğu yer (sarayın önü)

var rng := RandomNumberGenerator.new()
var looters: Array[Person] = []
var fires: Array[Node3D] = []
var _d: Dressing
var _houses := 0


## Surların ovası/şehir silueti (SiegeField): caddenin üstüne düşen uzak evler, serviler, kiliseler gizlenir.
var field: Node3D
## Fethin ertesi (31o): yağmacı yok, yangınlar sönmeye yüz tutmuş. reserve_right: sağ sırada ev kurulmayan z aralığı
## (bölümün kendi yanık evi oraya konur), (z_üst, z_alt).
var quiet := false
var reserve_right := Vector2.ZERO
## Eşya konmayacak yerler (bölümün kişileri ve işleri burada): [Vector3 nokta, yarıçap], …
var bos_yer: Array = []
## TAŞIMA-8 (konum parametresi; görünüş aynı): caddenin yeri. Bütün yapılar düğümün kendi çerçevesinde kurulur; bölüm
## düğümü `yer`e koyar (Bölüm 26 yeni sette: Romanos iç kapısının şehir yanı, SurSet.sehir_ofs). Varsayılan ZERO: eski
## LandWalls çerçevesi (x 0 iç kapı, iç surun şehir yüzü LandWalls.INNER_Z0) — 26 eski set ve 31o bit bit aynı.
## add_child'dan önce verilir.
var yer := Vector3.ZERO
## Alınmış evlerin sancaklarının yeri (düğümün çerçevesinde): bölüm sözü geçerken işaretler
var sancaklar: Array[Vector3] = []
## TAŞIMA-13 (v2 kipi; 31o yeni sette, IstBaglama "fallen31o"): caddenin ardı İstanbul v2'nin şehri. Kutu siluet (_skyline:
## uzak evler, duman, Ayasofya maketi) kurulmaz (v2'nin kendi evleri ve Ayasofya'sı); taş döşeme evlerin ve kilisenin altıyla sınırlı ve iç
## surun şehir yüzüne kadar (eski setin sur önü döşemesi yok). Varsayılan false: 26 ve eski set bit bit aynı. add_child'dan önce.
var v2 := false

func _ready() -> void:
	if yer != Vector3.ZERO:
		position = yer
	rng.seed = 1453529
	if String(name).begins_with("@"):
		name = "YikikCadde"
	_clear_field()
	_d = Dressing.new(529)
	_ground()
	for side: float in [-1.0, 1.0]:
		_row(side)
	_church()
	_palace()
	_street_clutter()
	_end_line()
	if not v2:
		_ova()
	_sokak_sonu()
	_leke_bitir()
	_d.at(Vector3.ZERO)
	_d.build(self)
	if not v2:
		_skyline()
	_people()


## Fetih günü havası: dumanlı pus, turuncuya çalan güneş, koyu ufuk.
static func mood(env: Environment, sun: DirectionalLight3D) -> void:
	if env == null:
		return
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	if sm:
		sm.sky_top_color = Color("6a7a8c")
		sm.sky_horizon_color = Color("b8a088")
		sm.ground_horizon_color = Color("8a7462")
	env.fog_enabled = true
	env.fog_light_color = Color("8a7a6a")
	env.fog_density = 0.011
	env.ambient_light_color = Color("b8aca0")
	env.ambient_light_energy = 0.7
	if sun:
		sun.light_color = Color("ffd8a8")
		sun.light_energy = 1.0


func _clear_field() -> void:
	if field == null:
		return
	var area := Rect2(-40.0 + yer.x, -104.0 + yer.z, 80.0, 64.0)
	for n in field.find_children("*", "", true, false):
		if n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			var mm := mmi.multimesh
			if mm == null:
				continue
			for i in mm.instance_count:
				var g := mmi.global_transform * WorldWalk.inst_xf(mmi, i).origin
				if area.has_point(Vector2(g.x, g.z)):
					WorldWalk.hide_inst(mmi, i)
		elif n is MeshInstance3D:
			var gp := (n as MeshInstance3D).global_position
			if area.has_point(Vector2(gp.x, gp.z)) and gp.y > 0.5:
				(n as MeshInstance3D).visible = false
	# Gizlenen evlerin dünya çarpışması da kalkar (eskiden caddenin sol yarısında z -45…-70 görünmez duvar vardı:
	# "Fatih'i takip edemiyoruz, yürünmüyor")
	get_tree().call_group("world_walk", "sync")


func _ground() -> void:
	# Surun iç yüzünden caddenin sonuna (LandWalls'ın şehir zemini z -44'e kadar)
	# Üst yüzü ovanın zemininden 1 cm yukarıda (aynı düzlemde çimenle çakışmasın)
	if v2:
		# evlerin ve kilisenin altı (x ±15) ve sur dibinden caddenin sonuna (iç surun şehir yüzünün 0,2 m önünden)
		var z0 := LandWalls.INNER_Z0 - 0.2
		var z1 := Z1 - 8.0
		Props.set_pattern(Props.solid(self, Vector3(30, 0.4, z0 - z1), Vector3(0, -0.19, (z0 + z1) * 0.5), Color.WHITE), Color("7a6a54"), "cobble")
	else:
		Props.set_pattern(Props.solid(self, Vector3(70, 0.4, 52), Vector3(0, -0.19, -68.0), Color.WHITE), Color("7a6a54"), "cobble")
		if yer != Vector3.ZERO:      # evlerin ve kilisenin dibi sur dibine kadar (yolun yanında düz yeşil levha görünüyordu)
			var z0 := LandWalls.INNER_Z0 - 0.2
			Props.set_pattern(Props.solid(self, Vector3(30, 0.4, z0 + 42.0), Vector3(0, -0.19, (z0 - 42.0) * 0.5), Color.WHITE), Color("7a6a54"), "cobble")
	# Cadde taşları: ortada daha açık, iki yanda oluk
	var zs := Z1 - 7.9      # v2: döşemenin sonuna kadar (sınır çizgisi sokağın ağzını boydan boya kesiyordu)
	Props.set_pattern(Props.box(self, Vector3(STREET * 2.0 - 1.0, 0.02, absf(zs - Z0)), Vector3(0, 0.01, (Z0 + zs) * 0.5), Color.WHITE), Color("b0a080"), "cobble")
	_duvar_dibi()


## Evlerin dibi: duvara yığılmış toz ve kül, su oluğunun çamuru, döküntü çakıl; kaldırım taşına dişli, yer yer seyrelen kenarla karışır.
## (Döşeme duvara bıçak gibi dayanıyordu; oluk da cetvelle çizilmiş düz koyu bir şeritti.)
func _duvar_dibi() -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 5311
	nz.frequency = 0.55
	nz.fractal_octaves = 3
	var r := RandomNumberGenerator.new()
	r.seed = 5312
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pr := [[4.56, 0.085, 1.0], [4.34, 0.06, 1.0], [4.12, 0.036, 0.95], [3.98, 0.028, 0.95], [3.84, 0.028, 0.9], [3.66, 0.034, 0.7], [3.38, 0.031, 0.42], [3.0, 0.024, 0.0]]      # [duvara doğru x, y, örtü]
	var n := pr.size()
	var ns := int(absf(Z1 - Z0) / 0.34)
	var bas := 0
	for sx: float in [-1.0, 1.0]:
		for j in ns + 1:
			var z := lerpf(Z0, Z1, float(j) / ns)
			var kay := nz.get_noise_2d(z * 0.8, sx * 40.0) * 0.36
			for i in n:
				var q: Array = pr[i]
				var x: float = float(q[0]) + (kay + 0.14 * nz.get_noise_2d(z * 3.0, i * 7.0 + sx * 90.0)) * smoothstep(0.0, 3.0, float(i))
				var g := nz.get_noise_2d(x * 2.4 + sx * 30.0, z * 2.4)
				var kul := smoothstep(0.08, 0.3, nz.get_noise_2d(z * 0.6 + 70.0, sx * 11.0))
				var c := Color("84745a").lerp(Color("55504a"), kul * 0.75)
				c = c.lerp(Color("3f372c"), 0.75 * exp(-pow((float(q[0]) - 3.91) / 0.1, 2.0))).darkened(clampf(0.12 + 0.5 * g, 0.0, 0.42))
				c.a = float(q[2]) * clampf(1.0 + 1.5 * g, 0.25, 1.0) * smoothstep(0.0, 6.0, float(mini(j, ns - j)))
				st.set_color(c)
				st.set_normal(Vector3(-sx * 0.12, 1.0, 0).normalized())
				st.add_vertex(Vector3(sx * x, float(q[1]) + 0.02 * absf(g) * float(q[2]), z))
		for j in ns:
			for i in n - 1:
				var p := bas + j * n + i
				for v: int in [p, p + n, p + 1, p + 1, p + n, p + n + 1]:
					st.add_index(v)
		bas += (ns + 1) * n
		for k in 130:      # duvardan dökülmüş çakıl ve tuğla kırığı, öbek öbek
			var z := lerpf(Z0 - 1.0, Z1 + 1.0, r.randf())
			if nz.get_noise_2d(z * 1.3, sx * 55.0) < -0.12:
				continue
			var b := r.randf_range(0.04, 0.13)
			_tas.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf() * TAU, r.randf_range(-0.4, 0.4))) * Basis.from_scale(Vector3(b, b * 0.7, b * 0.85)),
				Vector3(sx * (4.42 - pow(r.randf(), 1.7) * 0.95), 0.03 + b * 0.18, z)))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.metallic_specular = 0.0
	var mi := MeshInstance3D.new()
	mi.name = "DuvarDibi"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)


## Bir yanın evleri: sur dibinden caddenin sonuna, aralarda (molozla kapalı) dar sokaklar.
func _row(side: float) -> void:
	var z := Z0 - 1.0
	while z > Z1 + 3.0:
		var length := rng.randf_range(5.0, 7.5)
		var zc := z - length * 0.5
		# Kilise (sol) ve saray (sağ) kendi yerlerinde
		var feat: Vector3 = CHURCH if side < 0.0 else PALACE
		var feat_half := 6.5 if side < 0.0 else 8.0
		if absf(zc - feat.z) < feat_half + length * 0.5:
			z = feat.z - feat_half - 1.2
			continue
		if side > 0.0 and reserve_right != Vector2.ZERO and z > reserve_right.y and z - length < reserve_right.x:
			z = reserve_right.y - 0.2
			continue
		var r := rng.randf()
		var state := "burnt" if r < 0.45 else ("collapsed" if r < 0.66 else "sooted")
		_house(Vector3(side * (STREET + 3.0), 0, zc), side, length, rng.randf_range(6.0, 7.6), state)
		z -= length
		# Dar sokak: moloz yığını, üstünde kırık kiriş; arkasında sokağı kapatan bahçe duvarı (açık görünüyor, görünmez duvara
		# çarpılıyordu)
		var gap := rng.randf_range(1.2, 1.8)
		var az := z - gap * 0.5
		if z - gap > Z1 + 3.0:
			_d.at(Vector3(side * (STREET + 1.2), 0, az), 0.0)
			# devrilmiş taş yığını (dört iri düz kutuydu): dibe doğru yayılır
			var ak := Vector3(side * (STREET + 1.35), 0, az)
			_tumsek.append([ak, Vector2(1.25, gap * 0.5 + 0.35), 0.62, 0.0, TOZ])
			for k in 4:
				var kb := Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.3, 0.6), rng.randf_range(0.5, 0.9))
				var kp := Vector3(side * rng.randf_range(0.2, 1.2), 0.2 + k * 0.15, rng.randf_range(-gap * 0.3, gap * 0.3))
				var _t := rng.randf_range(0.0, 0.3)
				var kd := Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 90), rng.randf_range(-20, 20))
				for q in 11:
					var a := q * 2.399 + k
					var u := sqrt((q + 0.4) / 11.0)
					var b := kb * (0.62 - 0.3 * u)
					_tas.append(Transform3D(Basis.from_euler(kd * 0.02 + Vector3(q, q * 1.7, q * 0.6)) * Basis.from_scale(Vector3(b.x, b.y, b.z)),
						_ustune(Vector3(side * (STREET + 1.2), 0, az) + kp * Vector3(1, 0, 1) + Vector3(cos(a) * u * 0.62, 0, sin(a) * u * gap * 0.42), ak, Vector2(1.25, gap * 0.5 + 0.35), 0.62, 0.0, b.y)))
			_komur.append([Vector3(0.17, 0.18, gap + 0.8), Vector3(side * (STREET + 2.1), 0.95, az), KOMUR, Vector3(0, 12, side * 25)])
			_komur.append([Vector3(0.12, 0.14, 1.9), Vector3(side * (STREET + 1.3), 0.62, az + 0.2), KOMUR.lightened(0.05), Vector3(-24, side * 62, 8)])
			MUTFAK.kati(self, Vector3(1.7, 0.5, gap), Vector3(side * (STREET + 1.35), 0.25, az))
			_duvar_or(Vector2(side * (STREET + 2.5), az - gap * 0.5 - 0.12), Vector2(side * (STREET + 2.5), az + gap * 0.5 + 0.12), 2.5)
		z -= gap


var _ara: Array = []          # sokakları ve bahçeleri kapatan duvarlar (KARADAN.orgu_duvar girdisi; tek ağ)
var _uzak_dolu: Array[Vector2] = []      # _ova'nın evlerinin yeri: _skyline'ın evleri iç içe geçmesin

## Aşılmayan bahçe duvarı: üstü yer yer yıkık örgü, çarpışması görünen boyunda
func _duvar_or(a: Vector2, b: Vector2, h: float) -> void:
	var L := a.distance_to(b)
	var n := maxi(1, roundi(L / 0.8))
	var yon := atan2(b.x - a.x, b.y - a.y)
	for k in n:
		var m := a.lerp(b, (k + 0.5) / n)
		var hh := h * (1.0 + 0.1 * sin(m.y * 2.3 + m.x * 1.7) + 0.07 * sin(m.y * 5.1 + 1.3))
		_ara.append([Vector3(m.x, 0, m.y), rad_to_deg(yon), 0.44 + 0.04 * (k % 2), L / n + 0.03, -0.35, hh, 0.0])
	MUTFAK.kati(self, Vector3(0.46, h, L), Vector3((a.x + b.x) * 0.5, h * 0.5, (a.y + b.y) * 0.5), rad_to_deg(yon))


## Zemin katın geniş düz sıvası: yer yer dökülmüş, altından tuğla sıraları görünür (kapıdan ve pencereden uzakta).
## Kendi üreteci var: sahnenin dizilimi değişmez.
func _dokuk_siva(length: float, dx: float, wx: float, tohum := 0) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7100 + _houses + tohum
	var yer: Array = []
	for k in 9:
		var x := -length * 0.5 + 0.9 + r.randf() * (length - 1.8)
		var en := r.randf_range(0.45, 0.95)
		if absf(x - dx) < 0.95 + en or absf(x - wx) < 0.5 + en or yer.size() > 2:
			continue
		var uzak := true
		for q: Vector2 in yer:
			uzak = uzak and absf(q.x - x) > q.y + en + 0.3
		if not uzak:
			continue
		yer.append(Vector2(x, en))
		var y0: float = float([0.95, 1.45, 2.15][yer.size() % 3]) + r.randf_range(-0.2, 0.2)
		var boy := r.randf_range(0.28, 0.5)
		var n := int(boy * 2.0 / 0.075)
		for i in n:
			var v := (i + 0.5) / n * 2.0 - 1.0
			var yari := en * sqrt(1.0 - v * v) * r.randf_range(0.72, 1.08)
			var kay := r.randf_range(-0.05, 0.05)
			_d.box(Vector3(yari * 2.0 + 0.05, 0.078, 0.02), Vector3(x + kay, y0 + v * boy, 0.008), Color("8f8370").darkened(0.12))
			var bx := -yari + (0.115 if i % 2 == 0 else 0.0) * 0.5
			while bx < yari - 0.06:
				var bw := minf(0.225, yari - bx)
				_d.box(Vector3(bw - 0.018, 0.056, 0.03), Vector3(x + kay + bx + bw * 0.5, y0 + v * boy, 0.01), Cephe.TUGLA.lightened(0.1).darkened(r.randf() * 0.32))
				bx += 0.235


## İki katlı ev: taban kesme taş, üstü sıvalı. state: "sooted" (çatılı, pencere üstleri kurumlu), "burnt" (çatısız,
## üst kenarı kömür, içi köz, kirişler), "collapsed" (yarı yıkık, sokağa taşan moloz).
func _house(center: Vector3, side: float, length: float, h: float, state: String) -> void:
	_houses += 1
	var depth := 6.0
	var plasters := [Color("e8c890"), Color("d89a78"), Color("efe0c4"), Color("c8a0a0"), Color("b8c4c0"), Color("e0b070")]
	var plaster: Color = (plasters[_houses % plasters.size()] as Color).darkened(0.38)
	var shutter: Color = [Color("3a6a5a"), Color("3a5a8a"), Color("6a3a2a"), Color("5a6a3a")][_houses % 4]
	var soot := Color("1e1a18")
	# Cephe caddeye bakar: yerel +z = -side yönü, yerel x cadde boyunca
	var face := center + Vector3(-side * depth * 0.5, 0, 0)
	_d.at(face, -side * PI * 0.5)
	var hh := h if state != "collapsed" else rng.randf_range(2.6, 3.4)
	_d.box(Vector3(length, hh, depth), Vector3(0, hh * 0.5, -depth * 0.5), plaster)
	_d.solid(Vector3(length, hh, depth), Vector3(0, hh * 0.5, -depth * 0.5))
	# Zemin kat sıva kuşağı: ön yüzü kapının (dressing.house_face, z 0,05) 4 cm gerisinde. Eskiden aynı düzlemdeydi,
	# ahşap kapı ve kemer yer yer sıvanın açık rengini gösteriyordu ("kapılar beyaz", Fatih'in girişi)
	_d.box(Vector3(length + 0.02, minf(3.0, hh), 0.06), Vector3(0, minf(3.0, hh) * 0.5, -0.02), Color("cdbd9e").darkened(0.08))
	match state:
		"sooted":
			_d.house_face(length, h, false, shutter)
			_d.prism(Vector3(depth + 0.8, 1.5, length + 0.6), Vector3(0, h + 0.75, -depth * 0.5), Color("b8603a"), Vector3(0, 90, 0))
			# Pencere üstlerinde kurum dilleri
			for k in 3:
				var x := -length * 0.5 + (k + 0.5) * length / 3.0
				if rng.randf() < 0.6:
					_is(face, side, "is_dil", Vector3(x, 5.5, 0.045), Vector2(1.1, 1.7), rng.randf_range(-6, 6))
		"burnt":
			_d.house_face(length, h, false, soot.lightened(0.1))
			# Üst kenar kömürleşmiş, dam yok: kırık duvar dişleri (ASCI 44: üstü baştan başa siyah kutuydu)
			_is(face, side, "is_ust", Vector3(0, h - 1.0, 0.05), Vector2(length, 2.0))
			_d.box(Vector3(length - 0.4, 0.06, depth - 0.4), Vector3(0, h + 0.01, -depth * 0.5), Color("2a2220"))
			Cephe.dis(_d, rng, -length * 0.5, length * 0.5, h, 1.3, 0.42, plaster.lerp(Color("a89a86"), 0.6), soot, -0.22)
			Cephe.dis(_d, rng, -length * 0.5, length * 0.5, h, 0.9, 0.4, plaster.lerp(Color("a89a86"), 0.6), soot, -depth + 0.22)
			# Kömürleşmiş kirişler, göğe uzanan
			for k in 4:
				var x := -length * 0.4 + k * length * 0.27
				var kx := MUTFAK.kalas_xf(Vector3(0.17, 0.18, depth * rng.randf_range(0.5, 1.1)), Vector3(x, h + 0.4, -depth * 0.5), Vector3(rng.randf_range(-25, 25), rng.randf_range(-15, 15), 0))
				_komur.append([Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * kx, KOMUR])
			# Pencerelerde köz ışığı
			for k in 2:
				_koz.append(Transform3D(Basis.from_scale(Vector3(1.5, 1.1, 1.0)), Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * Vector3(-length * 0.25 + k * length * 0.5, 4.1, 0.12)))
			if fires.size() < 7 and rng.randf() < 0.7:
				var sm := Vfx.smolder(self, center + Vector3(0, h, 0), 1.2, true, true)
				fires.append(sm)
		"collapsed":
			# Duvar dişleri ve caddeye taşan moloz
			Cephe.subasman(_d, rng, -length * 0.5 + 0.05, length * 0.5 - 0.05, 0.5)
			Cephe.dis(_d, rng, -length * 0.5, length * 0.5, hh, 2.6, 0.5, plaster.lerp(Color("a89a86"), 0.55), soot, -0.25)
			# caddeye taşan moloz: devrilmiş taşlar dibe doğru yayılır (eskiden dokuz iri düz kutu)
			var fr := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face)
			var td := Vector2(length * 0.52, 1.75)
			_tumsek.append([face, td, 0.8, -side * PI * 0.5, TOZ])
			for k in 60:
				var u := rng.randf()
				var b := rng.randf_range(0.18, 0.5) * (1.0 - u * 0.35)
				var _y := rng.randf_range(0.4, 1.0)
				var don := Basis.from_euler(Vector3(rng.randf() * 0.8, rng.randf() * TAU, rng.randf() * 0.8)) * Basis.from_scale(Vector3(b, b * 0.72, b * 0.9))
				var yp := fr * Vector3(rng.randf_range(-length * 0.48, length * 0.48), 0, 0.1 + u * 1.5)
				_tas.append(Transform3D(fr.basis * don, _ustune(yp, face, td, 0.8, -side * PI * 0.5, b * 0.72)))
			_komur.append([fr * MUTFAK.kalas_xf(Vector3(0.18, 0.18, 3.2), Vector3(rng.randf_range(-1.0, 1.0), 0.8, 0.8), Vector3(35, rng.randf_range(-30, 30), 0)), Color("4a372a")])
			_d.solid(Vector3(length - 0.6, 0.6, 1.0), Vector3(0, 0.3, 0.6))
	# Duman izi: pencerelerden yukarı uzanan kurum dilleri, saçak altında kararma (yumuşak leke; eskiden siyah levhalar)
	if state != "collapsed":
		for k in 4:
			if rng.randf() < (0.8 if state == "burnt" else 0.45):
				var x := -length * 0.5 + (k + 0.5) * length / 4.0
				_is(face, side, "is_dil", Vector3(x, h - 1.4, 0.055), Vector2(rng.randf_range(1.1, 1.9), rng.randf_range(2.0, 3.0)), rng.randf_range(-8, 8))
		if state == "sooted":
			_is(face, side, "is_ust", Vector3(0, h - 0.6, 0.05), Vector2(length, 1.2))
	# Kırık kapı: kanat yerde, eşikte
	if state != "collapsed":
		var dx := rng.randf_range(-length * 0.25, length * 0.25)
		# Tek kapı, kanadı sökülmüş, içi karanlık (cephenin sağlam kapısının yanında ayrıca kara bir levha duruyordu). Eve
		# girilmez: açıklığa çapraz tahta çakılı ya da üst kattan düşmüş kirişler tıkıyor (açık kapıda görünmez duvara çarpılıyordu)
		var kf := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face)
		var tk: Array = [[Vector3(1.62, 0.17, 0.045), Vector3(dx, 0.62, 0.1), Vector3(0, 0, 17)], [Vector3(1.66, 0.15, 0.045), Vector3(dx + 0.03, 1.12, 0.145), Vector3(0, 0, -21)],
			[Vector3(1.5, 0.19, 0.045), Vector3(dx - 0.02, 1.58, 0.1), Vector3(0, 0, 4)]] if _houses % 3 != 0 else [
			[Vector3(0.2, 2.3, 0.18), Vector3(dx - 0.14, 1.0, 0.16), Vector3(-14, 0, 17)], [Vector3(0.17, 2.1, 0.16), Vector3(dx + 0.2, 0.9, 0.2), Vector3(-17, 0, -23)],
			[Vector3(0.15, 1.7, 0.15), Vector3(dx + 0.02, 0.72, 0.3), Vector3(-24, 0, 44)]]
		for q in tk.size():
			_komur.append([kf * MUTFAK.kalas_xf(tk[q][0], tk[q][1], tk[q][2]), (Color("7a6248").darkened(0.14 * ((q + _houses) % 3)) if _houses % 3 != 0 else KOMUR.lightened(0.05 * q))])
		Cephe.kapi(_d, rng, dx, 1.0, 1.9, soot, true)
		_ic.append([_d._frame * Transform3D(Basis.IDENTITY, Vector3(dx, 0, 0.042)), 1.0, 1.9, 0.24, 0, int(absf(face.z) * 1.7) % 64])
		Cephe.subasman(_d, rng, -length * 0.5 + 0.05, length * 0.5 - 0.05, 0.46, Cephe.TAS, Vector2(dx - 0.78, dx + 0.78))
		var wx := dx + (1.5 if dx < 0.0 else -1.5)
		if absf(wx) < length * 0.5 - 0.5:
			_d.box(Vector3(0.5, 0.55, 0.05), Vector3(wx, 1.9, 0.02), Color("141110"))
			_d.box(Vector3(0.7, 0.1, 0.12), Vector3(wx, 2.22, 0.05), Cephe.TAS)
			_d.box(Vector3(0.7, 0.08, 0.14), Vector3(wx, 1.59, 0.06), Cephe.TAS.lightened(0.05))
			for q in 3:
				_d.cyl(0.012, 0.55, Vector3(wx - 0.15 + q * 0.15, 1.9, 0.06), Color("3a3532"), Vector3.ZERO, 6)
		_dokuk_siva(length, dx, wx)
		# Yan duvarlar (aradan görünen geniş boş sıva): köşe taşları, dökük sıva
		for sx: float in [-1.0, 1.0]:
			_d.at(face + Basis(Vector3.UP, -side * PI * 0.5) * Vector3(sx * length * 0.5, 0, -depth * 0.5), -side * PI * 0.5 + sx * PI * 0.5)
			var yr := RandomNumberGenerator.new()
			yr.seed = 8200 + _houses * 2 + int(sx)
			Cephe.subasman(_d, yr, -depth * 0.5 + 0.05, depth * 0.5 - 0.05, 0.5, Cephe.TAS)
			Cephe.koseler(_d, yr, depth * 0.5, 0.52, h - 0.1, Cephe.TAS)
			Cephe.kusak(_d, yr, -depth * 0.5 + 0.3, depth * 0.5 - 0.3, 2.95)
			_dokuk_siva(depth, 99.0, 99.0, 400 + int(sx) * 60)
		_d.at(face, -side * PI * 0.5)
		# yere serilmiş kanat: beş kalas, iki kuşak (tek düz levhaydı)
		var ky := rng.randf_range(-25, 25)
		var kn := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * Transform3D(Basis(Vector3.UP, deg_to_rad(ky)), Vector3(dx + 0.2, 0.0, 1.1))
		for q in 5:
			_komur.append([kn * MUTFAK.kalas_xf(Vector3(0.19, 0.05, 1.86 - 0.13 * ((q * 3) % 4)), Vector3(-0.4 + q * 0.2, 0.04, 0.0)), Color("7a5636").darkened(0.08 * ((q * 2) % 3))])
		for q: float in [-0.6, 0.55]:
			_komur.append([kn * MUTFAK.kalas_xf(Vector3(0.96, 0.05, 0.13), Vector3(0, 0.085, q)), Color("5e4128")])
	else:
		# Yarı yıkık evin ayakta kalan duvarları da çıplak, tek renk levhaydı: köşe taşı, dökük sıva, üstte is
		var cr := RandomNumberGenerator.new()
		cr.seed = 8600 + _houses
		Cephe.koseler(_d, cr, length * 0.5, 0.52, hh - 0.45, Cephe.TAS)
		# Geniş sıva yüzeyi: tuğla hatıl, içi yanmış pencere, büyük dökükler, tepeden inen çatlaklar
		Cephe.kusak(_d, cr, -length * 0.5 + 0.46, length * 0.5 - 0.46, 1.42, 3)
		var px := length * (0.17 if _houses % 2 == 0 else -0.17)
		Cephe.pencere(_d, cr, px, 2.12, 0.62, 0.74, Color("3a2a20"), Color("4a3527"), -1.0, Cephe.TAS)
		_is(face, side, "is_dil", Vector3(px, 2.95, 0.05), Vector2(1.0, 1.2), cr.randf_range(-6, 6))
		Cephe.dokuk(_d, cr, -px * 1.45, 2.15, cr.randf_range(0.8, 1.05), cr.randf_range(0.42, 0.55))
		Cephe.dokuk(_d, cr, px + (0.95 if px < 0.0 else -0.95) * 0.35, 1.02, 0.62, 0.3)
		for k in 4:
			Cephe.catlak(_d, cr, (k - 1.5) * length * 0.23 + cr.randf_range(-0.2, 0.2), hh - cr.randf_range(0.3, 0.7), cr.randf_range(0.7, 1.3))
		_is(face, side, "is_ust", Vector3(0, hh - 0.75, 0.05), Vector2(length, 1.5))
		for sx: float in [-1.0, 1.0]:
			_d.at(face + Basis(Vector3.UP, -side * PI * 0.5) * Vector3(sx * length * 0.5, 0, -depth * 0.5), -side * PI * 0.5 + sx * PI * 0.5)
			Cephe.subasman(_d, cr, -depth * 0.5 + 0.05, depth * 0.5 - 0.05, 0.5, Cephe.TAS)
			Cephe.koseler(_d, cr, depth * 0.5, 0.52, hh - 0.45, Cephe.TAS)
			Cephe.kusak(_d, cr, -depth * 0.5 + 0.46, depth * 0.5 - 0.46, 1.42, 3)
			Cephe.dokuk(_d, cr, sx * 1.1, 2.1, 0.9, 0.45)
			Cephe.catlak(_d, cr, -sx * 0.9, hh - 0.5, 1.1)
			_dokuk_siva(depth, 99.0, 99.0, 940 + int(sx) * 20)
		_d.at(face, -side * PI * 0.5)
	# Bahçeye bakan arka yüz: caddenin ardı yürünürken (v2) görünür; düz tek renk kutuydu
	if v2:
		var ar := RandomNumberGenerator.new()
		ar.seed = 7700 + _houses
		_d.at(center + Vector3(side * depth * 0.5, 0, 0), side * PI * 0.5)
		if state == "collapsed":
			Cephe.dis(_d, ar, -length * 0.5, length * 0.5, hh, 1.6, 0.5, plaster.lerp(Color("a89a86"), 0.55), soot, -0.25)
		else:
			Cephe.yan_duvar(_d, ar, length, h, 3.0, Color("4a3826"), shutter.darkened(0.25), plaster.darkened(0.12))
		Cephe.subasman(_d, ar, -length * 0.5 + 0.05, length * 0.5 - 0.05, 0.46)
		_d.at(face, -side * PI * 0.5)
	# Askerlerin diktiği sancak (evi alan asker işaret koyar)
	if state != "collapsed" and rng.randf() < 0.45:
		var x := rng.randf_range(-length * 0.3, length * 0.3)
		_d.cyl(0.035, 2.2, Vector3(x, 4.8, 0.7), Color("4a3420"), Vector3(55, 0, 0), 8)
		var ucu := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * Vector3(x, 5.4, 1.56)
		sancaklar.append(ucu)
		KUMAS.bayrak(self, ucu, Vector3.BACK, 1.1, 0.75, Color("a8302a") if rng.randf() < 0.6 else Color("3a6240"), [], 8, "Sancak", 0.22, false, true)


const TOZ := Color("83786a")
var _tumsek: Array = []       # yığınların altını dolduran kütleler (Kir.tumsekler girdisi; tek ağ)
var _ic: Array = []           # kapıların ardındaki odalar (Kir.ic_derinlik girdisi)
var _kup: Array = []          # devrik küpler (Kir.kupler girdisi)
var _tas: Array = []          # devrilmiş taşlar (tek çoklu ağ)
var _is_xf := {}              # kurum lekeleri: tür → dönüşümler
var _komur: Array = []        # kalaslar, kirişler (Mutfak.kalaslar girdisi; tek çoklu ağ)
var _koz: Array = []          # yanık evlerin pencerelerinde köz ışıması (yumuşak hale; düz turuncu levhaydı)


## Yığının üstüne oturan taşın yeri: tümseğin o noktadaki yüksekliği, taş dibinden üçte bir gömülü
func _ustune(p: Vector3, orta: Vector3, yc: Vector2, h: float, yaw: float, tas_boy: float) -> Vector3:
	var q := Basis(Vector3.UP, -yaw) * (p - orta)
	var u := Vector2(q.x / yc.x, q.z / yc.y).length()
	return Vector3(p.x, Kir.tumsek_h(u) * h + tas_boy * 0.18, p.z)


## Cephe yüzüne kurum lekesi (yerel: x cadde boyunca, y yukarı, z dışarı)
func _is(face: Vector3, side: float, tur: String, p: Vector3, boy: Vector2, egim := 0.0) -> void:
	if not _is_xf.has(tur):
		_is_xf[tur] = []
	var kok := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face)
	var n := maxi(1, roundi(boy.x / (boy.y * 1.15))) if tur == "is_ust" else 1      # üst kenar isi yatay uzamasın: dikişsiz parçalar
	for k in n:
		(_is_xf[tur] as Array).append(kok * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(egim)) * Basis.from_scale(Vector3(boy.x / n, boy.y, 1.0)), p + Vector3((k + 0.5) * boy.x / n - boy.x * 0.5, 0, 0)))


func _leke_bitir() -> void:
	for tur: String in _is_xf:
		Cephe.is_lekeleri(self, tur, _is_xf[tur], 0.9 if tur != "is_yer" else 0.8)
	_is_xf.clear()
	Kir.tumsekler(self, _tumsek, 533)
	_tumsek.clear()
	Kir.kupler(self, _kup, 534)
	Kir.ic_derinlik(self, _ic)
	_ic.clear()
	_kup.clear()
	MUTFAK.coklu(self, "esya_tas", _tas, {"doygunluk": 0.35, "ton": Color(0.86, 0.78, 0.68)})
	_tas.clear()
	MUTFAK.kalaslar(self, _komur)
	_komur.clear()
	if not _koz.is_empty():
		Flame.scatter_glows(self, _koz, 0.34, Color("ff9a50"), Color("d8400e"))
	_koz.clear()


## Kilise (sol): tuğla-taş bantlı gövde, pencereli kasnak ve kurşun kubbe; kapısı ardına kadar açık, içi karanlık.
func _church() -> void:
	var c := CHURCH + Vector3(-5.0, 0, 0)
	var body := Props.solid(self, Vector3(10.0, 8.0, 12.0), c + Vector3(0, 4.0, 0), Color.WHITE)
	Props.set_pattern(body, Color("fff0e6"), "brick")
	body.set_meta("facade", true)
	# Kubbede sancak (kilise ele geçirildi)
	Props.cyl(self, 0.05, 3.0, c + Vector3(0, 13.4, 0), Color("4a3420"), Vector3.ZERO, 8)
	KUMAS.bayrak(self, c + Vector3(0, 14.85, 0), Vector3.BACK, 1.7, 1.05, Color("b3262d"), [], 8, "Sancak", 0.22)
	# Cephe (caddeye bakan, x = -4.5): Petrion'daki mahalle kilisesinin işçiliği; kapısı açık, içi karanlık
	var fx := CHURCH.x + 0.02
	var kr := RandomNumberGenerator.new()
	kr.seed = 3101
	_d.at(Vector3(CHURCH.x, 0, CHURCH.z), PI * 0.5)
	Cephe.kilise(_d, kr, 12.0, 8.0, 2.2, 3.2)
	_ic.append([_d._frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.022)), 2.2, 3.2, 0.0, 1, 0])
	for sz: float in [-1.0, 1.0]:
		_d.at(c + Vector3(0, 0, sz * 6.0), 0.0 if sz > 0.0 else PI)
		for y: float in [1.35, 2.75, 4.15, 5.55]:
			Cephe.kusak(_d, kr, -4.95, 4.95, y, 4)
		_d.box(Vector3(10.2, 0.2, 0.4), Vector3(0, 7.6, 0.1), Cephe.TAS)
	_d.at(c + Vector3(0, 8.0, 0))
	Cephe.kubbe(_d, kr, 2.8, false)
	# Kapı kanatları sökülmüş, basamakta
	Props.solid(self, Vector3(1.6, 0.3, 4.0), Vector3(fx + 0.8, 0.15, CHURCH.z), Color.WHITE).get_child(0).visible = false      # basamak: üstüne çıkılır
	# İki sıra uzun mermer taş (uçları çarpık kesik moloz bloklarıydı: papaz yarım bir taşın üstünde oturuyor gibiydi)
	var bas: Array = []
	for i in 2:
		var ek: Array = [[-2.0, -0.72, 0.62, 2.0], [-2.0, -1.62, 0.02, 1.3, 2.0]][i]
		for k in ek.size() - 1:
			bas.append([Vector3(fx + 0.4 + i * 0.8, 0.0, CHURCH.z + (float(ek[k]) + float(ek[k + 1])) * 0.5), Vector3(0.792, 0.302 - 0.005 * ((k + i) % 2), float(ek[k + 1]) - float(ek[k]) - 0.008), 0.0, Cephe.TAS.darkened(0.08 + 0.05 * ((k * 2 + i) % 3))])
	Kir.basamak(self, bas, 3107)
	var kan := Props.solid(self, Vector3(0.1, 2.2, 1.1), Vector3(fx + 1.6, 0.35, CHURCH.z + 1.9), Color.WHITE)      # sökülmüş kanat: üstüne basılır
	kan.rotation_degrees = Vector3(0, 20, 78)
	kan.get_child(0).visible = false
	for q in 5:
		_komur.append([kan.transform * MUTFAK.kalas_xf(Vector3(0.05, 2.2 - 0.09 * ((q * 3) % 4), 0.21), Vector3(0, 0, -0.44 + q * 0.22)), Color("6e4a2c").darkened(0.09 * ((q * 2) % 3))])
	for q: float in [-0.75, 0.05, 0.8]:
		_komur.append([kan.transform * MUTFAK.kalas_xf(Vector3(0.05, 0.14, 1.06), Vector3(0.05, q, 0)), Color("54381f")])
	# Kapıyı içeriden değil dışarıdan kapatmışlar: iki söveye dayalı kalın sürgü ve çapraz kalas (nöbetçi önünde; içerisi görünür, girilmez)
	for q: Array in [[Vector3(0.16, 0.24, 3.0), Vector3(fx + 0.22, 1.32, CHURCH.z), Vector3(1.5, 0, 0), Color("5e452c")], [Vector3(0.12, 0.2, 2.9), Vector3(fx + 0.33, 1.5, CHURCH.z), Vector3(27, 0, 0), Color("6e5538")],
			[Vector3(0.12, 0.19, 2.8), Vector3(fx + 0.2, 0.86, CHURCH.z), Vector3(-3, 0, 0), Color("4f3a26")]]:
		_komur.append(q.slice(0, 2) + [q[3], q[2]])
	# Önünde dökülmüş şamdanlar ve kitap yaprakları (basamağın dışındakiler havada duruyordu)
	var syf: Array = []
	for k in 5:
		var sx := fx + 1.0 + rng.randf() * 1.6
		var sz := CHURCH.z + rng.randf_range(-2.0, 2.0)
		var sa := rng.randf() * TAU
		for q in 2:
			var sp := Vector3(sx + 0.42 * q * cos(sa), 0.0, sz + 0.42 * q * sin(sa))
			sp.y = 0.305 if sp.x < fx + 1.42 else 0.008
			if sp.x > fx + 1.42 and sp.x < fx + 1.74:
				sp.x = fx + 1.78
			syf.append([sp, sa * (1.0 + q)])
	Kir.sayfalar(self, syf, 3105)
	_d.at(Vector3(fx + 2.4, 0, CHURCH.z - 1.2), 0.0)
	_d.cyl(0.04, 0.9, Vector3(0, 0.08, 0), Color("c8a040"), Vector3(0, 0, 88), 6)


## Saray (sağ): Tekfur Sarayı gibi tuğla-mermer bantlı, sivri kemerli pencereli üç katlı cephe; dam yanmış, önünde
## devrik sütunlu revak. Sultan burada durur.
func _palace() -> void:
	var c := PALACE + Vector3(4.5, 0, 0)
	var body := Props.solid(self, Vector3(9.0, 11.0, 15.0), c + Vector3(0, 5.5, 0), Color.WHITE)
	Props.set_pattern(body, Color("fff0e6"), "brick")
	body.set_meta("facade", true)
	var fx := PALACE.x - 0.02
	# Mermer silmeler, tuğla kuşaklar ve kemerli pencereler (üç kat); pencerelerden kurum (ASCI 44: siyah levha pencerelerdi)
	var sr := RandomNumberGenerator.new()
	sr.seed = 3102
	var yuz := Vector3(PALACE.x, 0, PALACE.z)
	_d.at(yuz, -PI * 0.5)
	Cephe.subasman(_d, sr, -7.45, 7.45, 0.62)
	Cephe.koseler(_d, sr, 7.5, 0.62, 9.6)
	for y: float in [3.2, 6.6, 9.7]:
		_d.box(Vector3(15.2, 0.2, 0.22), Vector3(0, y, 0.04), Color("d8cdb8"))
		_d.box(Vector3(15.2, 0.09, 0.32), Vector3(0, y + 0.14, 0.06), Color("e2d8c4"))
		for k in 58:
			_d.box(Vector3(0.14, 0.12, 0.13), Vector3(-7.4 + k * 0.26, y - 0.17, 0.04), Cephe.TUGLA.darkened(sr.randf() * 0.2), Vector3(0, 45, 0))
	for row in 2:
		for k in 5:
			var x := -6.0 + k * 3.0
			var y := 4.0 + row * 3.4
			Cephe.kemerli(_d, sr, x, y, 1.0, 1.4, Cephe.TAS, false)
			_is(yuz, 1.0, "is_dil", Vector3(x, y + 2.6, 0.06), Vector2(1.7, 2.2 if (row + k) % 2 == 0 else 1.3), sr.randf_range(-5, 5))
	# Yanmış dam: kırık duvar dişleri, kararmış üst kenar, kömür kirişler; tepesinden duman
	_is(yuz, 1.0, "is_ust", Vector3(0, 9.9, 0.05), Vector2(15.0, 2.2))
	Cephe.dis(_d, sr, -7.5, 7.5, 11.0, 1.1, 0.5, Color("a08a74"), Color("221c18"), -0.25)
	for sz: float in [-1.0, 1.0]:
		_d.at(Vector3(c.x, 0, c.z + sz * 7.5), 0.0 if sz > 0.0 else PI)
		Cephe.dis(_d, sr, -4.5, 4.5, 11.0, 1.0, 0.5, Color("a08a74"), Color("221c18"), -0.25)
	Props.box(self, Vector3(8.6, 0.06, 14.6), Vector3(c.x, 11.01, c.z), Color("2a2220"))
	for k in 5:
		_komur.append([Vector3(8.0, 0.22, 0.2), Vector3(c.x, 11.4, c.z - 6.0 + k * 3.0), KOMUR, Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-10, 10))])
	fires.append(Vfx.smolder(self, c + Vector3(0, 11.2, 0), 2.0, true, true))
	# Revak: dört sütun, biri devrik ve kırık (is görmüş mermer; bembeyaz alçı gibi parlıyordu)
	# Gövdeler damarlı Marmara mermeri, başlıklar oymalı sepet (düz bej borular gibi duruyordu)
	var isli := StandardMaterial3D.new()
	isli.albedo_texture = AYA.mal("beyaz").albedo_texture
	isli.albedo_color = Color("c4b69e")
	isli.uv1_triplanar = true
	isli.uv1_world_triplanar = true
	isli.uv1_scale = Vector3.ONE * 0.45
	isli.roughness = 0.62
	var rv := Node3D.new()
	rv.name = "Revak"
	rv.position = Vector3(PALACE.x - 1.6, 0, PALACE.z)
	add_child(rv)
	var rg = AYA.Ag.new()
	for k in 4:
		var z := PALACE.z - 5.4 + k * 3.6
		if k == 2:
			# Devrik sütunun çarpışması görünen gövdesinin kendisi (eskiden z boyunca düz kutuydu, sütun ise x'e yakın
			# yatıyor: sütunun yanında görünmez engel, üstünde boşluk)
			var dv := Props.cyl(self, 0.24, 2.9, Vector3(PALACE.x - 1.8, 0.26, z + 0.6), Color("b4a892"), Vector3(0, 30, 90), 24)
			dv.material_override = isli
			var dx := dv.transform
			Props.make_solid(dv)
			# kırık uçları: kopan yerde kaba taş yüzey
			for s: float in [-1.0, 1.0]:
				for q in 5:
					var a := q * TAU / 5.0 + s
					_tas.append(Transform3D(dx.basis * Basis.from_euler(Vector3(q * 1.3, q * 2.1, s)) * Basis.from_scale(Vector3(0.2, 0.15, 0.18)), dx * Vector3(cos(a) * 0.12, s * 1.45, sin(a) * 0.12)))
			Cephe.sutun(self, Vector3(PALACE.x - 1.6, 0, z), 0.25, 0.8, true).material_override = isli
			# Kütüğün üstünde ahşap dikme ve yastığı: saray çoktan haraptı, kirişi bu taşıyor (7 metrelik açıklık desteksiz duruyordu)
			_komur.append([Vector3(0.24, 2.94, 0.24), Vector3(PALACE.x - 1.6, 2.27, z), Color("5a4632")])
			_komur.append([Vector3(0.3, 0.14, 1.1), Vector3(PALACE.x - 1.6, 3.81, z), Color("4f3c2a")])
			for s: float in [-1.0, 1.0]:
				_komur.append([Vector3(0.13, 0.92, 0.13), Vector3(PALACE.x - 1.6, 3.42, z + s * 0.33), Color("54402c"), Vector3(s * 42.0, 0, 0)])
			MUTFAK.kati(self, Vector3(0.6, 3.8, 0.6), Vector3(PALACE.x - 1.6, 1.9, z))
		else:
			AYA.sutun(rg, "beyaz", Vector3(0, 0, z - PALACE.z), 0.24, 3.88)
			var col2 := Props.solid(self, Vector3(0.55, 3.8, 0.55), Vector3(PALACE.x - 1.6, 1.9, z), Color.WHITE)
			col2.get_child(0).visible = false
	rg.kur(rv, "Revak")
	for m: MeshInstance3D in rv.get_children():
		var sm := (m.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		sm.albedo_color = Color("c9bba3")      # yangının isi
		m.material_override = sm
	# Revakın üst örtüsü: yontma levhalar, kurumlu (tek parça bembeyaz düz levhaydı; 31o'da oyuncu üstünde yürür)
	var ort: Array = []
	for i in 2:
		for k in 10:
			ort.append([Vector3(PALACE.x - 0.55 - i * 1.1, 4.025, PALACE.z - 0.1 - 5.58 + k * 1.24), Vector3(1.09, 0.35 - 0.008 * ((k * 3 + i) % 4), 1.23), 0.0,
				Color("9c8d77").darkened(0.05 * ((k * 5 + i * 3) % 6)).lerp(Color("4a4038"), 0.12 * ((k + i) % 3))])
	# Baş taban: sütundan sütuna taş kiriş ve sütunlardan duvara bağ taşları (levhalar sütun başlarının 14 cm üstünde havadaydı)
	for k in 3:
		ort.append([Vector3(PALACE.x - 1.6, 3.88, PALACE.z - 3.6 + k * 3.6), Vector3(0.44, 0.143, 3.44), 0.0, Color("94856f").darkened(0.06 * k)])
	for k in 4:
		ort.append([Vector3(PALACE.x - 0.7, 3.882, PALACE.z - 5.4 + k * 3.6), Vector3(1.42, 0.14, 0.36), 0.0, Color("8c7e69").darkened(0.05 * (k % 2))])
	for z: float in [-5.6, 5.45]:
		ort.append([Vector3(PALACE.x - 1.6, 3.881, PALACE.z + z), Vector3(0.44, 0.142, 0.5), 0.0, Color("94856f").darkened(0.1)])
	Moloz.blok(self, ort, "Revak_Ustu")


func _street_clutter() -> void:
	# Devrik araba (yan yatmış), dökülmüş yükü. Caddenin sol kenarında (alayın ve esir kafilesinin yolu açık)
	var kg := 3.1 / maxf(0.01, GModel.kutu("kagni2").size.z) if GModel.var_mi("kagni2") else 1.0
	if not _devrik("kagni2", Vector3(-3.35, 0, -22.0), Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, deg_to_rad(90.0)), kg, Vector3(1.3, 1.5, 3.1)):
		_d.at(Vector3(-3.3, 0, -22.0), 0.15)
		_d.box(Vector3(1.4, 0.7, 2.4), Vector3(0, 0.55, 0), Color("6a4a2c"), Vector3(0, 0, 70))
		_d.cyl(0.55, 0.1, Vector3(0.9, 0.3, 0.6), Color("4a3420"), Vector3(90, 0, 0), 12)
		_d.cyl(0.55, 0.1, Vector3(1.6, 0.06, -1.4), Color("4a3420"), Vector3(0, 0, 0), 12)
		_d.solid(Vector3(1.6, 1.2, 2.6), Vector3(0.3, 0.6, 0))
	# Kırık küpler, dağılmış eşya, düşmüş kirişler (caddenin kenarlarında: alayın yolu açık)
	var bez: Array = []
	for k in 26:
		var sx := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(sx * rng.randf_range(3.1, 4.1), 0, rng.randf_range(Z1 + 4.0, Z0 - 3.0))     # cephe dibinde: yürüyenlerin ve alayın yolu açık
		var yaw := rng.randf() * TAU
		var ekle: Array = []
		match k % 6:
			0: ekle = [rng.randf_range(60, 90)]
			5: ekle = [rng.randi() % 3]
		if bos_yer.any(func(y: Array) -> bool: return p.distance_to(y[0]) < float(y[1])):
			continue
		_d.at(p, yaw)
		match k % 6:
			0: _kup.append([p, yaw, 1.0 + 0.004 * (float(ekle[0]) - 60.0)])
			1: _d.sack(Vector3.ZERO)
			2: _komur.append([Vector3(0.17, 0.18, 2.4), p + Vector3(0, 0.1, 0), KOMUR, Vector3(2.0, rad_to_deg(yaw) if absf(sin(yaw)) < 0.35 else 12.0, 0)])
			3: _d.basket(Vector3.ZERO, [Color("7c4a26"), Color("5f6832"), Color("6d7f3a")][(k / 6) % 3])      # soğan, lahana, bakla (mayıs sonu)
			4: _yigin(p, 0.62, 26, k)
			5: bez.append([p, yaw, Vector2(1.25, 0.85), [Color("74473c"), Color("3a5074"), Color("9a8048")][ekle[0]]])
	Kir.yer_bezleri(self, bez, 531)
	# Yerde is lekeleri (yanan eşyanın izi)
	for k in 14:
		_d.at(Vector3(rng.randf_range(-3.8, 3.8), 0, rng.randf_range(Z1 + 4.0, Z0 - 3.0)), rng.randf() * TAU)
		if not _is_xf.has("is_yer"):
			_is_xf["is_yer"] = []
		(_is_xf["is_yer"] as Array).append(Cephe.yer_xf(_d._frame.origin + Vector3(0, 0.035 + k * 0.0008, 0), rng.randf_range(1.6, 3.4), k * 1.3, 0.8))
	# Molozların üstünde tüten ateşler (caddenin kenarı)
	for p: Vector3 in [Vector3(-3.6, 0, -16.0), Vector3(3.7, 0, -31.0), Vector3(-3.5, 0, -55.0), Vector3(3.4, 0, -76.0),
			Vector3(3.6, 0, -11.0), Vector3(-3.7, 0, -27.0), Vector3(3.5, 0, -48.0), Vector3(-3.6, 0, -70.0)]:
		# yanık evin (31o) önündeki yığın hâlâ alev alev: kapısının önündeki ateş avuç içi kadardı
		_yangin(p, rng.randf() * TAU, not quiet or fires.size() % 2 == 0 or p.z == -76.0)
		var l := OmniLight3D.new()
		l.light_color = Color("ff8a3a")
		l.light_energy = 1.2
		l.omni_range = 5.0
		l.position = p + Vector3(0, 1.0, 0)
		add_child(l)


## Taş öbeği: altı dolu tümsek, üstüne oturan taşlar (taşlar _tas'ta toplanır: caddenin bütün molozu tek çoklu ağ)
func _yigin(p: Vector3, r: float, adet: int, tohum: int) -> void:
	var yc := Vector2(r * 1.08, r * 0.95)
	_tumsek.append([p, yc, r * 0.36, float(tohum), TOZ])
	for q in adet:
		var a := q * 2.399 + tohum
		var u := sqrt((q + 0.3) / adet)
		var b := lerpf(0.34, 0.1, u) * (0.75 + 0.5 * absf(sin(q * 5.1 + tohum)))
		var y := p + Vector3(cos(a) * u * r, 0, sin(a) * u * r)
		_tas.append(Transform3D(Basis.from_euler(Vector3(q * 1.3, q * 2.1, q * 0.7)) * Basis.from_scale(Vector3(b, b * 0.72, b * 0.9)), _ustune(y, p, yc, r * 0.36, float(tohum), b * 0.72)))


## Sokakta yanan yığın: alçak moloz halkası, üstüste devrilmiş kömür kirişler (biri molozdan uzanır), aralarından çıkan köz,
## iç içe alev dilleri, duman (tek düz alev levhasıydı; sonra kamp ateşi gibi çatılıydı, alev taşın içinde kalıyordu)
func _yangin(p: Vector3, yaw: float, alevli: bool) -> void:
	# Yıkıntı yığınının üstüne düşen ateş yığının tepesinde yanar (alev molozun içinde kalıyordu)
	for t: Array in _tumsek:
		var q := Basis(Vector3.UP, -float(t[3])) * (p - (t[0] as Vector3))
		p.y = maxf(p.y, Kir.tumsek_h(Vector2(q.x / (t[1] as Vector2).x, q.z / (t[1] as Vector2).y).length()) * float(t[2]) * 0.92)
	var f := Node3D.new()
	f.position = p
	add_child(f)
	var th := fires.size()
	if p.y < 0.08:
		_tumsek.append([p, Vector2(1.05, 0.9), 0.17, yaw, Color("4a433c")])
	for q in (26 if p.y < 0.08 else 0):
		var a := q * 2.399 + th
		var u := lerpf(0.62, 1.12, fmod(q * 0.618, 1.0))
		var b := 0.1 + 0.15 * absf(sin(q * 5.1 + th))
		_tas.append(Transform3D(Basis.from_euler(Vector3(q * 1.3, q * 2.1, q * 0.7)) * Basis.from_scale(Vector3(b, b * 0.72, b * 0.9)), p + Vector3(cos(a) * u, b * 0.16, sin(a) * u * 0.85)))
	# [boy, yer (yerel), yaw°, yatış°]: altta iki kiriş yerde, üstünde ikisi çapraz, biri uzanır
	for k: Array in [[1.9, Vector3(-0.1, 0.14, -0.26), 14.0, 1.5], [1.6, Vector3(0.08, 0.13, 0.28), -11.0, -2.0], [1.75, Vector3(0.12, 0.27, 0.0), 78.0, 5.0], [1.2, Vector3(-0.42, 0.29, 0.05), 104.0, -7.0],
			[1.5, Vector3(0.5, 0.33, -0.12), 38.0, 22.0], [0.8, Vector3(-0.1, 0.36, 0.1), -36.0, 10.0]]:
		var kb := Basis(Vector3.UP, yaw + deg_to_rad(k[2])) * Basis(Vector3.RIGHT, deg_to_rad(k[3]))
		var en := 0.12 + 0.04 * absf(sin(float(k[0]) * 9.0 + th))
		_komur.append([MUTFAK.kalas_xf(Vector3(en, en * 0.95, k[0]), p + Basis(Vector3.UP, yaw) * (k[1] as Vector3), kb), KOMUR.darkened(0.12 * absf(sin(float(k[0]) * 5.0)))])
	var kn := f.get_child_count()
	MUTFAK.koz_yatagi(f, 0.15, 0.5, th + 3)
	(f.get_child(kn) as Node3D).scale *= Vector3(0.42, 1.0, 0.42)      # kül yalnız tümseğin tepesinde (geniş levha kenarları havada kalıyordu)
	if alevli:
		Kir.yangin(f, 0.2, 0.44, 1.15)
	else:      # sönmeye yüz tutmuş: kirişlerin arasında kısa diller
		Kir.yangin(f, 0.22, 0.34, 0.5)
	Flame.glow(f, Vector3(0, 0.55, 0), 2.2, 0.3, Color("ffd890"), Color("ff7a20"))
	Vfx.smolder(f, Vector3(0, 0.6, 0), 0.55, alevli, true)
	MUTFAK.kati(f, Vector3(1.1, 0.8, 1.1), Vector3(0, 0.4, 0))
	fires.append(f)


## Devrilmiş hazır model: eğilmiş hâlinin dibi yere oturur. Döner: kuruldu mu
func _devrik(ad: String, p: Vector3, b: Basis, olcek: float, kutu: Vector3) -> bool:
	if not GModel.var_mi(ad):
		return false
	var kb := GModel.kutu(ad)
	var t := Transform3D(b, Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3(0, -kb.position.y * olcek, 0))
	var dip := (t * kb).position.y
	var n := Node3D.new()
	n.transform = Transform3D(b, p + Vector3(0, -dip - 0.03, 0))
	add_child(n)
	if GModel.koy(n, ad, Vector3.ZERO, 0.0, {"uyum": "olcek", "olcek": olcek}) == null:
		n.free()
		return false
	MUTFAK.kati(self, kutu, p + Vector3(0, kutu.y * 0.5, 0), rad_to_deg(b.get_euler().y))
	return true


## Caddenin sonu. v2 (31o): açık, bostanlara ve şehre yürünür (oradaki duvar, ağaç, ev, kağnı katı). Ötekilerde ardı yürünmez
## araziydi, görünmez kutularla kesiliyordu: artık evlerin arkasını bahçe duvarı kapatır, caddeyi nöbetçilerin yol kesme sırığı.
func _end_line() -> void:
	if not v2:
		var half := STREET + 6.8
		var zs := Z1 + 1.5
		for sx: float in [-1.0, 1.0]:
			var feat: Vector3 = CHURCH if sx < 0.0 else PALACE
			var fy := 6.0 if sx < 0.0 else 7.5
			_duvar_or(Vector2(sx * half, LandWalls.INNER_Z0), Vector2(sx * half, feat.z + fy - 0.1), 2.7)
			_duvar_or(Vector2(sx * half, feat.z - fy + 0.1), Vector2(sx * half, zs), 2.7)
			_duvar_or(Vector2(sx * (STREET - 0.1), zs), Vector2(sx * half, zs), 2.7)
			_yigin(Vector3(sx * 3.75, 0, zs), 0.85, 40, 61 + int(sx))
			_komur.append([Vector3(0.16, 0.16, 2.1), Vector3(sx * 3.7, 0.42, zs), KOMUR, Vector3(12, 70, 0)])
			for e: float in [-27.0, 27.0]:      # çatal ayak: sırık iki bacağın arasına oturur
				_komur.append([Vector3(0.09, 1.55, 0.09), Vector3(sx * 2.75, 0.68, zs), Color("5e472e"), Vector3(e, 0, 0)])
		_komur.append([Vector3(6.1, 0.15, 0.15), Vector3(0, 0.93, zs), Color("b08c5a")])
		_komur.append([Vector3(5.7, 0.11, 0.11), Vector3(0, 0.45, zs + 0.06), Color("9a7848"), Vector3(0, 0, 1.6)])
		for x: float in [-1.9, 0.0, 1.9]:      # uzaktan seçilsin diye sarılmış kırmızı bez
			_bez_bagla(Vector3(x, 0.93, zs), 0.078, int(x * 10.0))
		MUTFAK.kati(self, Vector3(STREET * 2.0, 2.2, 0.5), Vector3(0, 1.1, zs))
	if not _ara.is_empty():
		KARADAN.orgu_duvar(self, _ara, Color("9c8d76"), 3114, 0.0)


## Sırığa düğümlenmiş bez: kırışık sargı, önde düğüm, iki sarkan uç (kutu gibi duran kırmızı bloklardı). x ekseninde uzanan
## kare kesitli sırık; y: yarı kalınlığı
func _bez_bagla(o: Vector3, y: float, tohum: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := FastNoiseLite.new()
	g.seed = tohum + 26
	g.frequency = 2.2
	var ana := Color("8e2a2a")
	var izgara := func(ps: Array, kapali: bool, ters: bool) -> void:      # ps: satırlar; ortak normalli ağ
		var sat: int = ps[0].size()
		for i in ps.size() - 1:
			for k in (sat if kapali else sat - 1):
				for j in 6:
					var q: Vector2i = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)][5 - j if ters else j]
					var a: int = i + q.x
					var b: int = (k + q.y) % sat
					var da: Vector3 = ps[mini(a + 1, ps.size() - 1)][b] - ps[maxi(a - 1, 0)][b]
					var db: Vector3 = ps[a][(b + 1) % sat if kapali else mini(b + 1, sat - 1)] - ps[a][(b + sat - 1) % sat if kapali else maxi(b - 1, 0)]
					var p: Vector3 = ps[a][b]
					st.set_normal(db.cross(da).normalized() * (-1.0 if ters else 1.0))
					st.set_color(ana.darkened(clampf(0.16 + g.get_noise_3d(p.x * 3.0, p.y * 3.0, p.z * 3.0) * 0.5, 0.0, 0.45)))
					st.add_vertex(o + p)
	var sargi: Array = []
	for i in 11:
		var u := float(i) / 10.0
		var hal := PackedVector3Array()
		for k in 24:
			var a := TAU * k / 24.0
			var kare := 1.0 / pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), 1.0 / 6.0)
			var on := maxf(0.0, cos(a))      # önde (+z) düğüme doğru toplanır
			var x := (u - 0.5) * (0.27 - 0.13 * on) + g.get_noise_2d(a * 0.9, 5.0 if u > 0.5 else 9.0) * 0.035
			var r := y * kare + 0.009 + 0.016 * absf(g.get_noise_2d(u * 1.9 + 3.0, a * 0.35)) + 0.006 * sin(u * 25.0 + a) - (0.012 if i == 0 or i == 10 else 0.0)
			hal.append(Vector3(x, sin(a) * r, cos(a) * r))
		sargi.append(hal)
	izgara.call(sargi, true, true)
	var dug := Vector3(0, -0.01, y + 0.03)
	var top: Array = []
	for i in 7:
		var t := PI * i / 6.0
		var hal := PackedVector3Array()
		for k in 12:
			var a := TAU * k / 12.0
			var r := 0.036 + 0.012 * g.get_noise_2d(a * 0.7, t * 1.3 + 20.0)
			hal.append(dug + Vector3(cos(t) * r * 1.25, sin(a) * sin(t) * r, cos(a) * sin(t) * r))
		top.append(hal)
	izgara.call(top, true, false)
	for s: float in [-1.0, 1.0]:
		var boy := 0.3 + 0.07 * s
		var uc: Array = []
		for i in 9:
			var v := float(i) / 8.0
			var en := lerpf(0.018, 0.062, smoothstep(0.0, 0.5, v))
			var hal := PackedVector3Array()
			for k in 5:
				var w := (float(k) / 4.0 - 0.5) * 2.0
				hal.append(dug + Vector3(s * (0.02 + 0.075 * sqrt(v)) + w * en + 0.012 * sin(v * 7.0 + s), -v * boy + 0.02 * sin(v * 3.1) - (0.03 * w * s if i == 8 else 0.0), 0.012 + 0.02 * sin(w * 2.6 + v * 5.0 + s) * v))
			uc.append(hal)
		izgara.call(uc, false, true)
	var mi := MeshInstance3D.new()
	mi.name = "SirikBezi"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


## Şehrin ev kitinden evler (her örnek bir çizim); xf: yerler
func _kit_evler(xf: Array, ad: String, kay: int) -> void:
	if xf.is_empty():
		return
	var eski := IstSehir.v2
	IstSehir.v2 = true
	var ev: Array = IstEvler.ornekler(1) + IstEvler.ornekler(2)
	for t in 5:
		var l := range(t, xf.size(), 5)
		if l.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = IstEvler.mesh(ev[(t * 7 + kay) % ev.size()], "sira", 1)
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, xf[l[i]])
		var em := MultiMeshInstance3D.new()
		em.name = ad
		em.multimesh = mm
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		em.set_meta("no_walk", true)
		add_child(em)
	IstSehir.v2 = eski


func _skyline() -> void:
	# Evlerin ardında şehrin çatıları ve duman sütunları; ufukta Ayasofya
	# (birim ağ 0,9-1,6 kat büyütülüyordu: evler bir metre enindeydi)
	var xf: Array = []
	var cols: Array = []
	var yakin: Array = []
	var dolu: Array[Vector2] = _uzak_dolu.duplicate()
	for i in 140:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(sx * rng.randf_range(13.0, 70.0), 0, rng.randf_range(-10.0, -240.0))
		var yon := rng.randf() * TAU
		var b := rng.randf_range(0.9, 1.6)
		if p.z < -92.0:      # caddenin ucundan görünen yer: yakını ev kitinden (_ova), sade evler yalnız sisin ardında
			p.z -= 105.0
			p.x *= 1.9
			p.y = _zemin(p.x, p.z) - 0.4
		else:      # cadde evlerinin hemen arkası: kilisenin ve sarayın gövdesinden de uzak
			p.x += sx * 8.0
		if dolu.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(p.x, p.z)) < 10.5):
			continue
		dolu.append(Vector2(p.x, p.z))
		if p.z > -92.0:
			yakin.append(Transform3D(Basis(Vector3.UP, -sx * PI * 0.5 + (yon - PI) * 0.12), p + Vector3(0, -0.1, 0)))
			continue
		xf.append(Transform3D(Basis(Vector3.UP, yon) * Basis.from_scale(Vector3(5.6 * b, 4.6 + 2.0 * (b - 0.9), 9.6 - 2.6 * b)), p))
		cols.append([Color("d8b89a"), Color("c8a888"), Color("b89878"), Color("e0c8a8")][i % 4])
	_kit_evler(yakin, "ArkaEvler", 2)
	Scenery.scatter(self, Scenery.house_mesh(), xf, cols)
	# Koyu (yanan evlerden) ve açık (sönmekte olan) duman sütunları
	for k in 14:
		Scenery.smoke_column(self, Vector3(rng.randf_range(-80, 80), rng.randf_range(4, 10), rng.randf_range(-20, -320)), k % 3 != 0)
	Scenery.hagia_sophia(self, Vector3(-40.0, 0, -520.0), 2.2, false, false, 34.0)


## Yağmacılar (kapılar arasında sandık, çuval taşır), kilisenin önünde yaşlı papaz, duvar dibinde oturan halk,
## caddenin sonunda yeniçeriler.
func _people() -> void:
	var doors: Array[Vector3] = []
	for k in 10:
		var sx := -1.0 if k % 2 == 0 else 1.0
		# Yürüyüş noktaları caddenin içinde: kenardaki enkaz şeridinin (x ±2.6–4.1) içinden geçilmesin
		doors.append(Vector3(sx * 2.0, 0, rng.randf_range(Z1 + 6.0, Z0 - 6.0)))
	for i in (0 if quiet else 4):
		var p := Person.new({"coat": [Color("b3262d"), Color("2f5fa8"), Color("6a4a3a"), Color("3a6b3a")][i], "pants": Color("e8e0d0"),
			"hat": "bork" if i % 2 == 0 else "turban", "mustache": true, "beard": i == 3, "skin": Color("d9a07a"), "n": 5290 + i})
		p.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		p.set_meta("walker", true)
		p.position = doors[i * 2]
		add_child(p)
		p.carry(["crate", "sack", "basket", "sack"][i])
		var w := Walker.new()
		w.nodes = doors
		w.seed_value = 529 + i
		w.space_owner = self
		w.person = p
		add_child(w)
		looters.append(p)
	# Kilisenin basamağında yaşlı papaz; yanında bir asker nöbette
	var priest := Person.new({"coat": Color("1e1e22"), "robe": Color("1e1e22"), "beard": true, "hat": "kamelaukion", "hair": Color("c8c8c8"),
		"skin": Color("e0b08a"), "n": 5300})
	priest.set_meta("no_talk", true)
	priest.position = Vector3(CHURCH.x + 1.15, 0.3, CHURCH.z - 1.0)      # sökülmüş kapı kanadının üstünde oturuyordu
	priest.rotation.y = PI * 0.5
	add_child(priest)
	priest.set_activity("sit_ground")
	# Fethin nöbetçisi yeniçeridir (burada mızraklı bir Bizans askeri nöbet tutuyordu)
	var nob := Soldier.new(Color("b3262d"), "stand", "bork")
	nob.position = Vector3(CHURCH.x + 2.15, 0, CHURCH.z - 2.5)
	nob.rotation.y = PI * 0.42
	add_child(nob)
	nob.equip("spear")
	# Duvar dibinde oturan halk (sağda, sarayın öncesinde)
	for i in 3:
		var c := Person.new({"coat": [Color("6a5040"), Color("7a8a5a"), Color("5a6a7a")][i], "pants": Color("3a3028"), "skirt": i != 1,
			"hair": Color("3a2a1e"), "hat": "bun" if i == 0 else "none", "n": 5310 + i})
		c.set_meta("gderi_tip", "biz_sivil")      # G25b: kadro modeli tipi
		c.set_meta("no_talk", true)
		c.position = Vector3(3.55, 0, -44.9 - i * 0.85)
		c.rotation.y = -PI * 0.5
		add_child(c)
		c.set_activity("sit_ground")
	# Caddenin sonunu iki nöbetçi tutar, ötekiler iki yanda öbek öbek bekler; ortası alaya açık (sekizi yan yana, dimdik ve
	# aynı duruştaydı; alay aralarından geçiyordu)
	for d: Array in [[Vector3(-2.5, 0, Z1 + 2.3), 10.0], [Vector3(2.5, 0, Z1 + 2.4), -12.0]]:
		var s := Soldier.new(Color("b3262d"), "stand", "bork")
		s.position = d[0]
		s.rotation.y = deg_to_rad(float(d[1]))
		add_child(s)
		s.equip("spear")
	var ob: Array = []
	# Konuşanlar birbirine döner; duvar dibindeki, kapıdan çıkarılmış bir sandıkta oturur (boşlukta çömelmiş, kolları dümdüz ileri uzanmıştı)
	MUTFAK.sandik(self, Vector3(-3.98, 0, Z1 + 5.8), Vector3(0.62, 0.45, 0.44), 50.0, Color(0.7, 0.58, 0.46))
	for d: Array in [[Vector3(-3.75, 0, Z1 + 4.4), Vector3(-2.75, 0, Z1 + 5.45), "sohbet_el", Color("2f5fa8")], [Vector3(-2.75, 0, Z1 + 5.45), Vector3(-3.75, 0, Z1 + 4.4), "sohbet_dinle", Color("b3262d")],
			[Vector3(-3.9, 0, Z1 + 5.74), Vector3(-3.0, 0, Z1 + 4.98), "sit", Color("b3262d")],
			[Vector3(3.7, 0, Z1 + 3.9), Vector3(3.35, 0, Z1 + 5.3), "sohbet_iki_el", Color("b3262d")], [Vector3(3.35, 0, Z1 + 5.3), Vector3(3.7, 0, Z1 + 3.9), "arms_folded", Color("2f5fa8")]]:
		var yon: Vector3 = (d[1] as Vector3) - (d[0] as Vector3)
		ob.append([Transform3D(Basis(Vector3.UP, atan2(yon.x, yon.z)), d[0]), {"side": "O", "coat": d[3], "hat": "bork", "arm": "", "pose": d[2]}])
	Crowd.place(self, ob, false, true)


## Caddenin ardındaki zeminin yüksekliği (v2 arazisi, caddenin kendi çerçevesinde)
func _zemin(x: float, z: float) -> float:
	if not v2:      # Bölüm 26: kendi arazimiz (_ova), şehrin tepelerine doğru yükselir
		var d := -96.0 - z
		if d <= 0.0:
			return 0.0
		return 11.0 * smoothstep(25.0, 210.0, d) + 1.6 * sin(x * 0.043 + 1.3) * sin(z * 0.037) * smoothstep(10.0, 90.0, d) \
			+ 5.0 * smoothstep(40.0, 150.0, absf(x)) * smoothstep(0.0, 70.0, d)
	var g := IstBaglama.v2(Vector3(x, 0, z) + position)
	return IstBaglama.yerel(Vector3(g.x, IstGeo.h(g.x, g.z), g.z)).y - position.y


## Cadde sonunun dizilişi (bölüme göre). duvar: [baş, son, baştaki ve sondaki boy, kapı boşluğu (0–1)]; bostan: [alan, karık arası];
## ev: [yer, baktığı yön]; yol: (kıvrım genliği, sıklığı)
const SONU_31 := {"tohum": 3108, "iz": {"teker": Vector3(2.75, -90.3, 0.9), "sepet": Vector3(-2.7, -89.4, 0.5), "testi": [Vector3(-3.5, -90.9, 2.1), Vector3(3.6, -92.6, 0.4)]}, "yol": Vector2(2.6, 0.055), "kilise": Vector2(-13.5, -131.0), "kilise_yaw": 0.42,
	"bostan": [[Rect2(-20.5, -111.0, 11.4, 13.4), 0.76], [Rect2(10.6, -124.5, 9.0, 11.5), 0.8]],
	"duvar": [[Vector2(-6.4, -95.2), Vector2(-7.6, -112.0), 0.75, 1.25, Vector2(0.42, 0.56)], [Vector2(-7.6, -112.0), Vector2(-25.0, -113.6), 1.5, 0.9, Vector2(0.55, 0.62)],
		[Vector2(6.6, -95.4), Vector2(9.6, -111.5), 1.2, 0.7, Vector2(0.6, 0.72)], [Vector2(9.6, -111.5), Vector2(25.0, -108.5), 1.0, 1.6, Vector2(0.3, 0.36)],
		[Vector2(13.0, -99.0), Vector2(20.5, -98.0), 2.9, 1.3, Vector2(0.4, 0.52)], [Vector2(13.0, -99.0), Vector2(13.9, -105.6), 3.1, 1.0, Vector2(9, 9)],
		[Vector2(-9.0, -118.0), Vector2(-5.2, -137.0), 1.1, 0.6, Vector2(0.1, 0.25)]],
	"agac": [["incir", [Vector2(-9.8, -114.8), Vector2(18.6, -103.5), Vector2(8.6, -128.0)]], ["zeytin", [Vector2(16.0, -110.6), Vector2(-15.5, -116.2), Vector2(-21.0, -119.0), Vector2(22.5, -114.0), Vector2(3.8, -143.0)]],
		["nar", [Vector2(9.0, -99.2), Vector2(-8.6, -97.2), Vector2(-4.4, -127.5)]], ["dut", [Vector2(-18.0, -141.0), Vector2(24.0, -128.0)]]],
	"ev": [[Vector2(14.5, -130.0), Vector2(-0.6, 1.0)], [Vector2(21.5, -134.5), Vector2(-0.35, 1.0)], [Vector2(7.6, -139.0), Vector2(-0.25, 1.0)], [Vector2(-1.6, -149.0), Vector2(0.1, 1.0)],
		[Vector2(-23.5, -127.0), Vector2(1.0, 0.8)], [Vector2(15.5, -147.0), Vector2(-0.3, 1.0)], [Vector2(-11.0, -152.0), Vector2(0.3, 1.0)], [Vector2(27.0, -120.0), Vector2(-1.0, 0.4)]]}
const SONU_26 := {"tohum": 2687, "iz": {"teker": Vector3(-3.3, -91.4, 2.3), "sepet": Vector3(2.5, -90.2, -0.9), "testi": [Vector3(3.3, -91.6, 1.2)]}, "yol": Vector2(-3.4, 0.042), "kilise": Vector2(15.0, -125.5), "kilise_yaw": -0.58,
	"bostan": [[Rect2(8.8, -103.4, 10.4, 7.6), 0.8], [Rect2(-17.0, -132.0, 10.6, 10.5), 0.76]],
	"duvar": [[Vector2(-5.4, -96.6), Vector2(-14.5, -99.0), 0.5, 1.4, Vector2(0.16, 0.3)], [Vector2(-14.5, -99.0), Vector2(-18.5, -116.0), 1.5, 0.8, Vector2(9, 9)],
		[Vector2(7.6, -94.8), Vector2(6.6, -104.4), 1.7, 0.5, Vector2(0.5, 0.64)], [Vector2(6.6, -104.4), Vector2(21.0, -106.6), 0.6, 1.3, Vector2(0.7, 0.76)],
		[Vector2(-12.8, -107.0), Vector2(-6.4, -108.8), 2.9, 0.9, Vector2(9, 9)], [Vector2(-12.8, -107.0), Vector2(-11.2, -113.6), 3.0, 1.1, Vector2(0.38, 0.54)],
		[Vector2(5.2, -120.0), Vector2(8.6, -139.0), 0.9, 0.6, Vector2(0.6, 0.72)], [Vector2(-6.0, -119.5), Vector2(-18.0, -120.6), 1.0, 0.7, Vector2(0.3, 0.42)]],
	"agac": [["dut", [Vector2(-7.6, -112.6), Vector2(23.5, -136.0)]], ["zeytin", [Vector2(-9.6, -102.4), Vector2(-21.5, -106.0), Vector2(21.5, -111.5), Vector2(-20.5, -124.0), Vector2(4.4, -130.0), Vector2(11.0, -112.8)]],
		["incir", [Vector2(22.5, -99.0), Vector2(-3.6, -135.5)]], ["nar", [Vector2(-16.8, -96.4), Vector2(6.2, -109.6), Vector2(-4.6, -122.6)]]],
	"ev": [[Vector2(-13.0, -142.0), Vector2(0.5, 1.0)], [Vector2(-22.5, -137.5), Vector2(0.4, 1.0)], [Vector2(-5.0, -147.0), Vector2(0.1, 1.0)], [Vector2(6.8, -151.0), Vector2(-0.2, 1.0)],
		[Vector2(27.0, -120.0), Vector2(-1.0, 0.3)], [Vector2(-26.5, -114.0), Vector2(1.0, 0.6)], [Vector2(18.0, -144.0), Vector2(-0.3, 1.0)], [Vector2(-17.0, -153.0), Vector2(0.3, 1.0)]]}


## Döşemenin üstüne yürüyen toprak: kaldırımın desenini (kaldirim.gd ile aynı okuma) yükseklik sayar; derz önce dolar, taşın
## sırtı en son örtülür. UV2.x örtü, UV2.y dış kenar.
func _toprak_ortu() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D desen : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gur : filter_linear_mipmap, repeat_enable;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz;
	vec2 uv = p * 0.4;
	vec4 b = texture(gur, p / 13.0);
	vec4 k = texture(gur, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / 2.6 + 0.31);
	vec4 u = texture(gur, p / 1.1 + 0.13);
	float sec = b.r + (k.r - 0.5) * 0.22;
	vec3 t = mix(texture(desen, uv).rgb, texture(desen, vec2(-uv.y, uv.x) * 0.87 + vec2(0.37, 0.61)).rgb, smoothstep(0.485, 0.515, sec));
	float l = dot(t, vec3(0.2126, 0.7152, 0.0722));
	float tas = smoothstep(0.28, 0.44, l);
	float yuk = tas * 0.52 + (l - 0.42) * 0.7 + (k.r - 0.5) * 0.7 + (u.g - 0.5) * 0.25;
	float o = smoothstep(-0.02, 0.09, UV2.x - yuk - 0.12) * smoothstep(0.02, 0.12, UV2.x);
	float d = smoothstep(0.42, 0.66, UV2.y + (k.g - 0.5) * 1.1 + (u.r - 0.5) * 0.7);
	vec3 c = COLOR.rgb * (0.78 + 0.44 * k.g) * (0.86 + 0.28 * u.g) * (0.92 + 0.16 * b.g);
	float r0 = 0.08 + 0.12 * fract(k.a * 7.31);
	float cak = (1.0 - smoothstep(r0 - 0.04, r0, k.b)) * step(0.70, k.a);
	c = mix(c, vec3(0.52, 0.475, 0.405) * (0.72 + 0.5 * fract(k.a * 13.7)), cak * 0.7);
	c *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.5, UV2.x - yuk - 0.12)) * step(UV2.x, 1.35);      // taşın dibinde kabaran toprak koyu
	ALBEDO = pow(c, vec3(2.2));
	ALPHA = o * d;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("desen", (Props.mat(Color("b0a080"), 0.0, false, "cobble") as StandardMaterial3D).albedo_texture)
	m.set_shader_parameter("gur", load("res://assets/textures/zemin_gurultu.png"))
	return m


## Döşemenin çözülen ucu: toprağa gömülü tek tek kaldırım taşları. Komşu taşlar birbirine uyar (Voronoi), kenardan uzaklaştıkça
## seyrelir, alçalır, yana yatar. Tek ağ.
func _son_taslar(nz: FastNoiseLite, asin_: Callable, th: int) -> void:
	const H := 0.46
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nokta := func(i: int, j: int) -> Vector2:
		var a := hash([i, j, th])
		return Vector2((i + 0.5 + (float(a & 1023) / 1023.0 - 0.5) * 0.72) * H, (j + 0.5 + (float((a >> 10) & 1023) / 1023.0 - 0.5) * 0.72) * H)
	var n := 0
	for i in range(-19, 19):
		for j in range(int(-101.5 / H), int(-86.6 / H)):
			var o: Vector2 = nokta.call(i, j)
			var as_: float = asin_.call(o.x, o.y)
			if as_ * 1.25 < 0.62 and o.y > -92.6:
				continue      # döşeme burada sağlam
			var h := hash([j, i, th + 9])
			var zar := float(h & 1023) / 1023.0
			var uzak := clampf((-89.0 - o.y) / 11.0, 0.0, 1.0) + absf(o.x) * 0.022 + nz.get_noise_2d(o.x * 0.9, o.y * 0.9 + 80.0) * 0.75
			if zar > lerpf(0.86, 0.0, smoothstep(0.0, 0.95, uzak)):
				continue
			var pl := PackedVector2Array([o + Vector2(-0.4, -0.4), o + Vector2(0.4, -0.4), o + Vector2(0.4, 0.4), o + Vector2(-0.4, 0.4)])
			for di in range(-2, 3):
				for dj in range(-2, 3):
					if di == 0 and dj == 0:
						continue
					var q: Vector2 = nokta.call(i + di, j + dj)
					var y := (q - o).normalized()
					var s := (q - o).length() * 0.5 - 0.02      # derz
					var yeni := PackedVector2Array()
					for e in pl.size():
						var a := pl[e]
						var b := pl[(e + 1) % pl.size()]
						var da := (a - o).dot(y) - s
						var db := (b - o).dot(y) - s
						if da <= 0.0:
							yeni.append(a)
						if da * db < 0.0:
							yeni.append(a.lerp(b, da / (da - db)))
					pl = yeni
			# köşeler yuvarlanır (bir kez köşe kesme)
			var kn_ := PackedVector2Array()
			for e in pl.size():
				kn_.append(pl[e].lerp(pl[(e + 1) % pl.size()], 0.22))
				kn_.append(pl[e].lerp(pl[(e + 1) % pl.size()], 0.78))
			var zem := maxf(_zemin(o.x, o.y), 0.02 if o.y > -94.05 else -1.0) + 0.014
			var ust := zem + lerpf(0.026, 0.008, clampf(uzak, 0.0, 1.0)) + 0.012 * (float((h >> 10) & 255) / 255.0 - 0.3)
			var yat := Vector2(float((h >> 18) & 63) / 63.0 - 0.5, float((h >> 24) & 63) / 63.0 - 0.5) * lerpf(0.05, 0.22, clampf(uzak, 0.0, 1.0))
			var ton: Color = [Color("7f735b"), Color("766b56"), Color("887a60"), Color("6f6757")][h % 4]
			ton = ton.darkened(0.16 * float((h >> 6) & 63) / 63.0)
			var m := kn_.size()
			for hal in 4:      # 0 sırt, 1 omuz, 2 pah, 3 toprağın altı
				var kc: float = [0.62, 0.9, 1.0, 1.0][hal]
				var ky: float = [0.004, 0.0, -0.016, -0.12][hal]
				for e in m + 1:
					var v := kn_[e % m] - o
					var d := v * kc
					var nv := Vector3(v.normalized().x * [0.05, 0.3, 0.8, 1.0][hal], [1.0, 0.95, 0.6, 0.05][hal], v.normalized().y * [0.05, 0.3, 0.8, 1.0][hal]).normalized()
					var c := ton.darkened([0.0, 0.03, 0.22, 0.45][hal])
					c.a = 0.0
					st.set_normal(nv)
					st.set_color(c)
					st.add_vertex(Vector3(o.x + d.x, ust + ky + d.dot(yat), o.y + d.y))
			st.set_normal(Vector3.UP)
			ton.a = 0.0
			st.set_color(ton)
			st.add_vertex(Vector3(o.x, ust + 0.005, o.y))
			for e in m:
				st.add_index(n + 4 * (m + 1))
				st.add_index(n + e)
				st.add_index(n + e + 1)
				for hal in 3:
					var a := n + hal * (m + 1) + e
					var b := a + m + 1
					for v: int in [a, b, a + 1, a + 1, b, b + 1]:
						st.add_index(v)
			n += 4 * (m + 1) + 1
	if n == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "SonTaslar"
	mi.mesh = st.commit()
	mi.material_override = load("res://scripts/level/kuyu_agzi.gd")._mal()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)


## O günün izi: kaçarken bırakılanlar. Kırılıp yatmış araba tekeri, devrilmiş sepetten dökülmüş soğan, kırık testi. Yolun ortası boş.
func _gunun_izi(l: Dictionary) -> void:
	var yer := func(p: Vector2) -> Vector3: return Vector3(p.x, maxf(_zemin(p.x, p.y), 0.02 if p.y > -94.05 else -1.0) + 0.014, p.y)
	var t: Vector3 = l["teker"]
	_kirik_teker(Transform3D(Basis(Vector3.UP, t.z) * Basis(Vector3.RIGHT, deg_to_rad(12.9)), (yer.call(Vector2(t.x, t.y)) as Vector3) + Vector3(0, 0.126, 0)))
	for q: Vector3 in l["testi"]:
		_kup.append([yer.call(Vector2(q.x, q.y)), q.z, 0.86])
	var s: Vector3 = l["sepet"]
	var o: Vector3 = yer.call(Vector2(s.x, s.y))
	var dn := Node3D.new()      # yan yatmış sepet: ağzı dn'nin -z'sine bakar, karnı yere değer
	dn.name = "DevrikSepet"
	dn.transform = Transform3D(Basis(Vector3.UP, s.z) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.06), o + Vector3(0, 0.2, 0))
	add_child(dn)
	MUTFAK.esya(dn, "esya_sepet", Vector3(0, -0.15, 0), Vector3(0.44, 0.32, 0.44), 30.0)
	var rn := RandomNumberGenerator.new()
	rn.seed = 3141
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for k in 13:      # soğan: basık gövde, büzülmüş boğaz, saçaklı dip
		var u := 0.16 + 0.95 * pow(rn.randf(), 1.3)
		var a := rn.randf_range(-0.62, 0.62)
		var p := Basis(Vector3.UP, s.z) * Vector3(sin(a) * u, 0, -0.02 - cos(a) * u)
		var r := rn.randf_range(0.032, 0.046)
		var y: Vector3 = yer.call(Vector2(o.x + p.x, o.z + p.z))
		var b := Basis.from_euler(Vector3(rn.randf_range(1.0, 2.0), rn.randf() * TAU, 0.0))
		var c: Color = [Color("a8683c"), Color("b57a48"), Color("93502f")][k % 3]
		var pr := [[0.0, -0.80], [0.30, -0.80], [0.74, -0.52], [0.98, -0.06], [0.90, 0.36], [0.52, 0.72], [0.20, 0.94], [0.12, 1.30], [0.0, 1.42]]
		for i in pr.size():
			for j in 10:
				var an := TAU * (j % 9) / 9.0
				var v := Vector3(cos(an) * float(pr[i][0]), pr[i][1], sin(an) * float(pr[i][0]))
				st.set_normal((b * Vector3(v.x, v.y * 0.7, v.z)).normalized())
				st.set_color((c.darkened(0.16 * float(j % 2)) if i < 6 else Color("b9a06c")).darkened(0.35 if i < 2 else 0.0))
				st.add_vertex(y + Vector3(0, r * 0.86, 0) + b * v * r)
		for i in pr.size() - 1:
			for j in 9:
				var q := n + i * 10 + j
				for v: int in [q, q + 1, q + 10, q + 1, q + 11, q + 10]:
					st.add_index(v)
		n += pr.size() * 10
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "DokulmusSogan"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.set_meta("no_walk", true)
	add_child(mi)
	Kir.dip_golgesi(self, [[o + Vector3(0, 0.006, 0), 0.62, 0.55, s.z], [(yer.call(Vector2(t.x, t.y)) as Vector3) + Vector3(0, 0.006, 0), 1.15, 1.15, t.z]])


## Kağnı değil at arabası tekeri: altı ispit, on iki parmak, göbek; bir ispiti kopmuş, oradaki parmaklar kırık. Göbeği ve jantın
## bir yanı yere değer (12,9° yatık)
func _kirik_teker(xf: Transform3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rn := RandomNumberGenerator.new()
	rn.seed = 3142
	var ag := Color("6a5138")
	var n := [0]
	# yol boyunca dikdörtgen kesit: [nokta, yan (en), üst (boy)]
	var kol := func(yol: Array, c: Color) -> void:
		var b: int = n[0]
		var uz := 0.0
		for i in yol.size():
			var q: Array = yol[i]
			if i > 0:
				uz += (q[0] as Vector3).distance_to(yol[i - 1][0])
			var e: Vector3 = q[1]
			var u: Vector3 = q[2]
			var ks := [q[0] - e - u, q[0] + e - u, q[0] + e + u, q[0] - e + u]
			var ny := [-u.normalized(), e.normalized(), u.normalized(), -e.normalized()]
			for f in 4:
				for g in 2:
					st.set_normal(xf.basis * (ny[f] as Vector3))
					st.set_color(c.darkened([0.18, 0.05, 0.0, 0.1][f]))
					st.set_uv(Vector2(f * 0.25 + g * 0.2 + b * 0.01, uz / 1.3 + b * 0.037))
					st.add_vertex(xf * (ks[(f + g) % 4] as Vector3))
		for i in yol.size() - 1:
			for f in 4:
				var a := b + i * 8 + f * 2
				for v: int in [a, a + 1, a + 9, a, a + 9, a + 8]:
					st.add_index(v)
		for uc in 2:
			var a := b + (yol.size() - 1) * 8 * uc
			for v: int in ([a, a + 4, a + 2, a, a + 6, a + 4] if uc == 0 else [a, a + 2, a + 4, a, a + 4, a + 6]):
				st.add_index(v)
		n[0] = b + yol.size() * 8
	const R := 0.46
	for i in 6:
		if i == 2:
			continue
		var yol: Array = []
		for j in 9:
			var a := (i + 0.012 + 0.976 * j / 8.0) * TAU / 6.0
			var d := Vector3(cos(a), 0, sin(a))
			yol.append([d * (R - 0.035), d * -0.036, Vector3(0, 0.0275, 0)])
		kol.call(yol, ag.darkened(rn.randf() * 0.16))
	for i in 12:
		var a := (i + 0.5) * TAU / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		var y := Vector3(-sin(a), 0, cos(a))
		var kr := i / 2 == 2
		var son := rn.randf_range(0.18, 0.27) if kr else R - 0.06
		kol.call([[d * 0.06, y * 0.021, Vector3(0, 0.019, 0)], [d * lerpf(0.06, son, 0.55), y * 0.017, Vector3(0, 0.016, 0)], [d * son, y * (0.004 if kr else 0.016), Vector3(0, 0.012 if kr else 0.015, 0)]], ag.lightened(0.05).darkened(rn.randf() * 0.2))
	# göbek: iki yanı demir çemberli
	var pr := [[0.0, -0.13], [0.052, -0.13], [0.058, -0.125], [0.062, -0.09], [0.082, -0.05], [0.086, 0.0], [0.082, 0.05], [0.062, 0.09], [0.058, 0.125], [0.052, 0.13], [0.026, 0.13], [0.024, 0.09], [0.0, 0.09]]
	var b0: int = n[0]
	for i in pr.size():
		for j in 17:
			var a := TAU * (j % 16) / 16.0
			var d := Vector3(cos(a), 0, sin(a))
			var tv: Array = pr[mini(i + 1, pr.size() - 1)]
			var ta: Array = pr[maxi(i - 1, 0)]
			st.set_normal((xf.basis * (d * (float(tv[1]) - float(ta[1])) + Vector3.UP * (float(ta[0]) - float(tv[0])))).normalized())
			st.set_color(Color("45403b") if i in [2, 3, 7, 8] else (Color("1f1812") if i > 10 else ag.darkened(0.15)))
			st.set_uv(Vector2(j / 16.0, float(pr[i][1]) + 0.2))
			st.add_vertex(xf * (d * float(pr[i][0]) + Vector3(0, pr[i][1], 0)))
	for i in pr.size() - 1:
		for j in 16:
			var q := b0 + i * 17 + j
			for v: int in [q, q + 1, q + 18, q, q + 18, q + 17]:
				st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.name = "KirikTeker"
	mi.mesh = st.commit()
	mi.material_override = MUTFAK.damar_mat()
	mi.set_meta("no_walk", true)
	add_child(mi)


## Caddenin sonu düz çim ovaydı. 1453'te surun içi böyleydi: seyrek evler arasında yıkık bahçe duvarları, bostanlar, zeytin ve
## incir ağaçları, küçük bir mahalle kilisesi. v2'de oyuncu buraya yürür: duvar, gövde, ev ve kağnı katı.
func _sokak_sonu() -> void:
	var katilar := StaticBody3D.new()
	katilar.name = "SokakSonuKati"
	var kati := func(sekil: Shape3D, t: Transform3D) -> void:
		var cs := CollisionShape3D.new()
		cs.shape = sekil
		cs.transform = t
		katilar.add_child(cs)
	var kutu := func(boy: Vector3) -> BoxShape3D:
		var bs := BoxShape3D.new()
		bs.size = boy
		return bs
	var rn := RandomNumberGenerator.new()
	# İki bölüm aynı semt değil: 31o'da kilise ve bostan solda, 26'da kilise sağda, solda yıkık ev köşesi ve kuyu. (Tohum da
	# diziliş de birdi: iki caddenin ucunda aynı ağaçlar, aynı duvar, aynı bostan duruyordu.)
	var D: Dictionary = SONU_31 if v2 else SONU_26
	var th: int = D["tohum"]
	rn.seed = th
	var kiv: Vector2 = D["yol"]
	var yol := func(z: float) -> float: return kiv.x * sin((z + 93.0) * kiv.y)
	# Toprak yol: kenarı otların arasına karışır, ortasında ot sırtı
	var nz := FastNoiseLite.new()
	nz.seed = th + 1
	nz.frequency = 0.35
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pr := [[-3.1, 0.0], [-2.3, 0.75], [-1.1, 1.0], [0.0, 0.6], [1.1, 1.0], [2.3, 0.75], [3.1, 0.0]]
	var ns := 46
	for j in ns + 1:
		var z := -93.4 - j * 1.3
		var cx: float = yol.call(z)
		for q: Array in pr:
			var x: float = cx + float(q[0]) * (1.0 + 0.35 * nz.get_noise_2d(float(q[0]) * 3.0, z))
			var g := nz.get_noise_2d(x * 3.0, z * 2.0)
			var c := Color("8d7a5c").darkened(0.16 + 0.22 * g)
			c.a = clampf(float(q[1]) * (0.95 + 0.6 * g), 0.0, 1.0) * smoothstep(0.0, 3.0, float(j) + 1.0) * smoothstep(0.0, 6.0, float(ns - j))
			st.set_color(c)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, _zemin(x, z) + 0.045, z))
	for j in ns:
		for i in 6:
			var p := j * 7 + i
			for v: int in [p, p + 7, p + 1, p + 1, p + 7, p + 8]:
				st.add_index(v)
	# Taş döşemenin bittiği yer: taşlar tek tek sökülmüş, toprak ve ot dil dil içeri girmiş; en çok araba izinde ve kenarlarda.
	# (Bütün cadde boyu aynı hizada biten bir şeritti: cetvelle kesilmiş gibi duruyordu.)
	var kn := 104
	var ks := 44
	var asin_ := func(x: float, z: float) -> float:      # 0: sağlam döşeme, 1: toprak
		var iz := exp(-pow((absf(x) - 0.85) / 0.42, 2.0)) * 0.24 + smoothstep(3.4, 5.4, absf(x)) * 0.2
		var buyuk := nz.get_noise_2d(x * 0.62 + 11.0, z * 0.5) * 1.15
		var ufak := nz.get_noise_2d(x * 3.4, z * 3.1 + 30.0) * 0.42
		return smoothstep(-85.6, -93.6, z) * 1.02 + iz * smoothstep(-83.5, -90.0, z) + (buyuk + ufak) * smoothstep(-82.5, -88.0, z)
	# Toprak örtü: önce derze, sonra taşın üstüne yürür; kenarı taşların biçimini izler (saydam geçiş taşı çimene eritiyordu)
	var so := SurfaceTool.new()
	so.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ks + 1:
		var z := lerpf(-82.6, -98.6, float(j) / ks)
		for i in kn + 1:
			var x := lerpf(-15.6, 15.6, float(i) / kn)
			var as_: float = asin_.call(x, z)
			var ot := smoothstep(1.3, 5.5, absf(x) + nz.get_noise_2d(x * 1.7, z * 1.7 + 60.0) * 4.0)
			var c := Color("85775a").darkened(0.14 + 0.24 * nz.get_noise_2d(x * 3.0, z * 2.0)).lerp(Color("6a7044"), 0.4 * ot)
			so.set_color(c)
			so.set_normal(Vector3.UP)
			# x: taşın üstünü ne kadar örttüğü (döşeme z -94'te biter: orada tam), y: dışta çimene karışma payı
			so.set_uv2(Vector2(clampf(maxf(as_ * 1.25 - 0.1, smoothstep(-91.6, -93.6, z) * 1.4), 0.0, 1.5), lerpf(-0.4, 1.7, smoothstep(-98.4, -94.7, z + nz.get_noise_2d(x * 1.1, 9.0) * 1.3)) if z < -94.1 else 1.7))
			so.add_vertex(Vector3(x, maxf(_zemin(x, z), 0.02 if z > -94.05 else -1.0) + 0.014, z))
	for j in ks:
		for i in kn:
			var p := j * (kn + 1) + i
			for v: int in [p, p + kn + 1, p + 1, p + 1, p + kn + 1, p + kn + 2]:
				so.add_index(v)
	var omi := MeshInstance3D.new()
	omi.name = "ToprakOrtu"
	omi.mesh = so.commit()
	omi.material_override = _toprak_ortu()
	omi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	omi.set_meta("no_walk", true)
	add_child(omi)
	_son_taslar(nz, asin_, th)
	_gunun_izi(D["iz"])
	# Yerinden oynamış, toprağa gömülmüş kaldırım taşları: seyrekleşerek yola karışır
	for k in 90:
		var z := -86.5 - absf(rn.randfn(0.0, 1.0)) * 6.2
		var x := rn.randf_range(-6.6, 6.6)
		if z < -101.0 or z > -94.0 and float(asin_.call(x, z)) < 0.7 or k % 3:      # tek tek kaldırım taşları _son_taslar'da
			continue
		var tb_ := rn.randf_range(0.2, 0.46)
		_tas.append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.2, 0.2), rn.randf() * TAU, rn.randf_range(-0.2, 0.2))) * Basis.from_scale(Vector3(tb_, tb_ * 0.34, tb_ * rn.randf_range(0.6, 0.95))),
			Vector3(x, _zemin(x, z) + tb_ * rn.randf_range(-0.04, 0.05), z)))
	var ym := StandardMaterial3D.new()
	ym.vertex_color_use_as_albedo = true
	ym.vertex_color_is_srgb = true
	ym.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ym.cull_mode = BaseMaterial3D.CULL_DISABLED
	ym.roughness = 1.0
	ym.metallic_specular = 0.0
	var ymi := MeshInstance3D.new()
	ymi.name = "ToprakYol"
	ymi.mesh = st.commit()
	ymi.material_override = ym
	ymi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ymi.set_meta("no_walk", true)
	add_child(ymi)
	# Yıkık bahçe duvarları: [baş, son, baştaki ve sondaki boy, kapı boşluğu (0–1 aralığı)]
	var dv: Array = []
	for w: Array in D["duvar"]:
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var L := a.distance_to(b)
		var yon := rad_to_deg(atan2(b.x - a.x, b.y - a.y))
		var s := 0.0
		while s < L - 0.2:
			var boy := minf(rn.randf_range(0.45, 1.05), L - s)
			var t := (s + boy * 0.5) / L
			var m := a.lerp(b, t)
			s += boy
			var g: Vector2 = w[4]
			var y := _zemin(m.x, m.y)
			var hh := lerpf(w[2], w[3], t) * clampf(0.82 + nz.get_noise_2d(m.x * 1.6 + 40.0, m.y * 1.6) * 1.3 + rn.randf_range(-0.12, 0.12), 0.18, 1.35)
			if t > g.x and t < g.y:
				hh = 0.0
			elif absf(t - g.x) * L < 1.2 or absf(t - g.y) * L < 1.2:
				hh *= 0.6
			if hh > 0.3:
				kati.call(kutu.call(Vector3(0.42, hh + 0.5, boy + 0.03)), Transform3D(Basis(Vector3.UP, deg_to_rad(yon)), Vector3(m.x, y + (hh - 0.5) * 0.5, m.y)))
			if hh > 0.12:
				dv.append([Vector3(m.x, 0, m.y), yon, 0.4 + rn.randf() * 0.06, boy + 0.03, y - 0.5, y + hh, y])
			var dik := Vector2(b.y - a.y, a.x - b.x).normalized()
			for k in (2 if hh > 0.12 else 1):      # tepede oynak, dibinde dökülmüş taşlar
				var bt := rn.randf_range(0.16, 0.34)
				var ust := k == 0 and hh > 0.12
				var p := m + dik * (rn.randf_range(-0.1, 0.1) if ust else (rn.randf_range(0.4, 1.3) * (1.0 if rn.randf() < 0.6 else -1.0)))
				_tas.append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.25, 0.25), rn.randf() * TAU, rn.randf_range(-0.25, 0.25))) * Basis.from_scale(Vector3(bt, bt * 0.62, bt * 0.85)), Vector3(p.x, y + (hh if ust else 0.0) + bt * 0.2, p.y)))
	KARADAN.orgu_duvar(self, dv, Color("a2947c") if v2 else Color("9a8a74"), th + 2, 0.0)
	# Bostan: karık karık çapalanmış toprak, sıralarında lahana, soğan, bakla
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sx := {"lahana": [], "sogan": [], "bakla": []}
	var sr := {"lahana": [], "sogan": [], "bakla": []}
	var tb := 0
	for al: Array in D["bostan"]:
		var ar: Rect2 = al[0]
		var ad: float = al[1]
		var nx := int(ar.size.x / ad) * 4
		var nzz := int(ar.size.y / 0.9)
		for j in nzz + 1:
			for i in nx + 1:
				var x := ar.position.x + ar.size.x * i / nx
				var z := ar.position.y + ar.size.y * j / nzz
				var kenar := minf(minf(i, nx - i) / 3.0, minf(j, nzz - j) / 1.0)
				var tepe := 0.5 - 0.5 * cos(TAU * i / 4.0)
				var g := nz.get_noise_2d(x * 5.0, z * 5.0)
				sb.set_color(Color("5a4632").lightened(0.16 * tepe).darkened(0.12 + 0.3 * absf(g)))
				sb.add_vertex(Vector3(x + 0.05 * g, _zemin(x, z) + lerpf(-0.12, 0.05 + 0.13 * tepe + 0.05 * g, clampf(kenar, 0.0, 1.0)), z + 0.2 * g))
		for j in nzz:
			for i in nx:
				var p := tb + j * (nx + 1) + i
				for v: int in [p, p + nx + 1, p + 1, p + 1, p + nx + 1, p + nx + 2]:
					sb.add_index(v)
		tb += (nx + 1) * (nzz + 1)
		for i in int(ar.size.x / ad):
			var tur: String = ["lahana", "sogan", "bakla", "lahana", "sogan"][(i / (2 if v2 else 3) + (0 if v2 else 2)) % 5]
			var ara: float = {"lahana": 0.56, "sogan": 0.24, "bakla": 0.42}[tur]
			var x := ar.position.x + ar.size.x * (i + 0.5) / int(ar.size.x / ad)
			for k in int((ar.size.y - 1.2) / ara):
				if rn.randf() < 0.13:
					continue      # sökülmüş, çiğnenmiş
				var z := ar.position.y + 0.6 + k * ara + rn.randf_range(-0.05, 0.05)
				var b := rn.randf_range(0.8, 1.25)
				(sx[tur] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * b), Vector3(x + rn.randf_range(-0.05, 0.05), _zemin(x, z) + 0.15, z)))
				(sr[tur] as Array).append(Color.WHITE.darkened(rn.randf() * 0.2))
	sb.generate_normals()
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.vertex_color_is_srgb = true
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.roughness = 1.0
	bm.metallic_specular = 0.0
	var bmi := MeshInstance3D.new()
	bmi.name = "Bostan"
	bmi.mesh = sb.commit()
	bmi.material_override = bm
	bmi.set_meta("no_walk", true)
	add_child(bmi)
	for tur: String in sx:
		var mi := Scenery.scatter(self, Kir.sebze_ag(tur), sx[tur], sr[tur], Kir.cicek_mat())
		mi.name = "Bostan_" + tur
		mi.set_meta("no_walk", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Meyve ağaçları
	var AGAC := load("res://scripts/level/bitki_kit.gd")
	for t: Array in D["agac"]:
		var xf: Array = []
		var rk: Array = []
		for p: Vector2 in t[1]:
			var b := rn.randf_range(0.8, 1.1)
			xf.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(b, b * rn.randf_range(0.9, 1.08), b)), Vector3(p.x, _zemin(p.x, p.y) - 0.08, p.y)))
			var gs := CylinderShape3D.new()
			gs.radius = (0.14 if t[0] == "nar" else 0.24) * b
			gs.height = 2.2
			kati.call(gs, Transform3D(Basis(), Vector3(p.x, _zemin(p.x, p.y) + 1.0, p.y)))
			rk.append(Color.WHITE.darkened(rn.randf() * 0.16))
		var ami := Scenery.scatter(self, AGAC.agac(t[0], 1), xf, rk)
		ami.set_meta("no_walk", true)
		ami.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Mahalle kilisesi: tuğla-taş gövde, kiremit çatıdan yükselen pencereli kasnak ve kurşun kubbe
	var kc: Vector2 = D["kilise"]
	var ky := _zemin(kc.x, kc.y)
	var kyaw: float = D["kilise_yaw"]
	var kb := Basis(Vector3.UP, kyaw)
	var km := Vector3(kc.x, ky, kc.y)
	var gov := Props.solid(self, Vector3(8.0, 7.2, 10.0), km + Vector3(0, 3.0, 0), Color.WHITE)
	gov.rotation.y = kyaw
	Props.set_pattern(gov, Color("fff0e6"), "brick")
	gov.set_meta("facade", true)
	_d.at(km + kb * Vector3(0, 0, 5.0), kyaw)
	Cephe.kilise(_d, rn, 8.0, 6.6, 1.5, 2.4)
	_ic.append([_d._frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.022)), 1.5, 2.4, 0.0, 1, 11])
	for s: float in [-1.0, 1.0]:
		_d.at(km + kb * Vector3(s * 4.0, 0, 0), kyaw + s * PI * 0.5)
		for y: float in [1.35, 2.75, 4.15, 5.55]:
			Cephe.kusak(_d, rn, -4.95, 4.95, y, 4)
		for x: float in [-2.6, 0.0, 2.6]:
			Cephe.kemerli(_d, rn, x, 3.0, 0.62, 1.2)
		_d.box(Vector3(10.2, 0.2, 0.36), Vector3(0, 6.5, 0.1), Cephe.TAS)
	_d.at(km, kyaw)
	_d.prism(Vector3(8.7, 1.25, 10.7), Vector3(0, 7.2, 0), Color("a8583a"))
	_d.at(km + Vector3(0, 6.7, 0), kyaw)
	Cephe.kubbe(_d, rn, 2.25)
	# Uzak ev kümesi (şehrin kendi ev kiti, sade katman)
	var eski := IstSehir.v2
	IstSehir.v2 = true
	var ev: Array = IstEvler.ornekler(1) + IstEvler.ornekler(2)
	var i_ev := 0
	for e: Array in D["ev"]:
		var m := MeshInstance3D.new()
		m.name = "UzakEv"
		m.mesh = IstEvler.mesh(ev[(i_ev * 5 + (2 if v2 else 4)) % ev.size()], "sira", 1)
		var p: Vector2 = e[0]
		var y: Vector2 = e[1]
		m.transform = Transform3D(Basis(Vector3.UP, atan2(y.x, y.y)), Vector3(p.x, _zemin(p.x, p.y) - 0.1, p.y))
		m.set_meta("no_walk", true)
		add_child(m)
		var bo: Vector3 = IstEvler.dims(ev[(i_ev * 5 + (2 if v2 else 4)) % ev.size()])
		kati.call(kutu.call(Vector3(bo.x, bo.y + 1.0, bo.z)), m.transform * Transform3D(Basis(), Vector3(0, bo.y * 0.5 - 0.5, 0)))
		i_ev += 1
	IstSehir.v2 = eski
	# Bostan kapısında yüklü kağnı (31o); yol kıyısında kuyu ve yalak, dibinde testi (26)
	if not v2:
		_d.at(Vector3(-4.4, _zemin(-4.4, -103.6), -103.6), 0.5)
		_d.well(Vector3.ZERO)
		_d.trough(Vector3(-1.9, 0, 0.5))
		_d.at(Vector3.ZERO)
	elif GModel.var_mi("kagni2"):
		GModel.koy(self, "kagni2", Vector3(-4.7, _zemin(-4.7, -101.8), -101.8), 14.0, {"uyum": "olcek", "olcek": 3.1 / maxf(0.01, GModel.kutu("kagni2").size.z)})
		kati.call(kutu.call(Vector3(1.4, 1.5, 3.0)), Transform3D(Basis(Vector3.UP, deg_to_rad(14.0)), Vector3(-4.7, _zemin(-4.7, -101.8) + 0.75, -101.8)))
	add_child(katilar)
	var ot_yok := (D["bostan"][0][0] as Rect2).grow(0.4)
	Kir.ortu(self, Rect2(-24.0, -112.5, 48.0, 18.0), _zemin(0, -100.0) - 0.01, th + 4, func(x: float, z: float) -> bool:
		return absf(x - float(yol.call(z))) > 2.2 and not ot_yok.has_point(Vector2(x, z)), 1.6)


## Bölüm 26'da caddenin ardında yer yoktu: gökyüzünün mor alt yarısı düz bir deniz gibi görünüyor, uzak evler onun üstünde
## yüzüyordu. Şehrin tepelerine yükselen toprak ve otluk, üstünde seyrek evler, serviler, zeytinler.
func _ova() -> void:
	var mat: ShaderMaterial = ZEMIN.kopya("sehir")
	mat.set_shader_parameter("ipucu", Color("857f58"))
	var zl: Array[float] = [-93.8, -95.0, -96.5, -98.5]
	while zl[-1] > -345.0:
		zl.append(zl[-1] - lerpf(3.0, 9.0, clampf((-zl[-1] - 98.0) / 200.0, 0.0, 1.0)))
	const N := 72
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in zl:
		for i in N + 1:
			var u := lerpf(-1.0, 1.0, float(i) / N)
			var x := signf(u) * (absf(u) * 70.0 + pow(absf(u), 3.0) * 150.0)
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(x, _zemin(x, z) - (0.02 if z > -94.0 else 0.0), z))
	for j in zl.size() - 1:
		for i in N:
			var q := j * (N + 1) + i
			for k: int in [q, q + N + 1, q + 1, q + 1, q + N + 1, q + N + 2]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "SehirOvasi"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)
	var rn := RandomNumberGenerator.new()
	rn.seed = 2609
	var dolu: Array[Vector2] = []
	var bos := func(p: Vector2, r: float) -> bool:
		return not dolu.any(func(q: Vector2) -> bool: return q.distance_to(p) < r)
	# Evler: şehrin ev kiti, öbek öbek (her örnek bir çizim)
	var evler: Array = []
	for t in 5:
		var xf: Array = []
		for k in 40:
			var p := Vector2(rn.randf_range(-105.0, 105.0), rn.randf_range(-158.0, -245.0))
			if xf.size() >= 9 or not bos.call(p, 11.0):
				continue
			dolu.append(p)
			xf.append(Transform3D(Basis(Vector3.UP, atan2(-p.x * 0.6, 60.0) + rn.randf_range(-0.5, 0.5)), Vector3(p.x, _zemin(p.x, p.y) - 0.35, p.y)))
		evler.append_array(xf)
	_kit_evler(evler, "TepeEvleri", 3)
	_uzak_dolu = dolu.duplicate()
	var AGAC := load("res://scripts/level/bitki_kit.gd")
	for t: Array in [["servi", 26], ["zeytin", 22], ["incir", 12]]:
		var xf: Array = []
		var rk: Array = []
		for k in 160:
			var p := Vector2(rn.randf_range(-100.0, 100.0), rn.randf_range(-140.0, -250.0))
			if xf.size() >= int(t[1]) or (absf(p.x) < 28.0 and p.y > -156.0) or not bos.call(p, 6.0):
				continue
			dolu.append(p)
			var b := rn.randf_range(0.75, 1.15)
			xf.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(b, b * rn.randf_range(0.9, 1.1), b)), Vector3(p.x, _zemin(p.x, p.y) - 0.1, p.y)))
			rk.append(Color.WHITE.darkened(rn.randf() * 0.2))
		var am := Scenery.scatter(self, AGAC.agac(t[0], 2), xf, rk)
		am.set_meta("no_walk", true)
		am.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
