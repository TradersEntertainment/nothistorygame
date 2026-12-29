class_name Night
## 1453 gecesi için ortak parçalar: gece gökyüzü, ay, yıldızlar, kamp ateşi, çadır, meşale.
## Bölüm 4'ün iki yolu (ordugâh ve deniz surları) ve Perde I kapanışı bunları kullanır.

const Mutfak := preload("res://scripts/level/mutfak.gd")


## Gece ortamı: lacivert gökyüzü, ay ışığı, soğuk sis. Ay ışığını döndürür.
static func environment(parent: Node3D, fog := 0.012) -> DirectionalLight3D:
	var env := WorldEnvironment.new()
	env.set_meta("look", "night")
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("0b1330")
	sm.sky_horizon_color = Color("2a3560")
	sm.ground_horizon_color = Color("1c2238")
	sm.ground_bottom_color = Color("0a0d18")
	# Ufkun altı ufuk renginde kalır: arazinin bittiği yerde (22: surun ucu ile sırt arası) göğün dibi kara dikdörtgen okunuyordu.
	# Bu göğü kullanan şafak ve gündüzler yalnız ufuk rengini değiştiriyor, dip kara kalıyordu. Ortam ışığı sabit renkten: ışık aynı
	sm.ground_curve = 0.6
	sm.sky_energy_multiplier = 1.0
	sm.sun_angle_max = 5.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("6a7ab8")
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color("1a2240")
	e.fog_density = fog
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_bloom = 0.1
	env.environment = e
	parent.add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, -150, 0)
	moon.light_color = Color("9fb4ff")
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	# Ay gölgesi soluk (enerji 0,55): 35 m ötesinde fark edilmez. 60 m'de kuşatma gecelerinde gölge geçişi karede
	# ~6 milyon üçgen çiziyordu (açılış sahnesi)
	# (eski: 35 m)
	# TUR-9: ay gölgesinin kenarı testere dişliydi (Bölüm 20 an_03 x≈620–660, D2 kareleri). Kök neden gölge haritası
	# texel'i: ay ışığı sur yüzünü sıyırarak geliyor (texel yüzde uzuyor), 2 dilimde ilk dilim yalnız 0–3,5 m; sur dibi
	# (8–25 m) kaba ikinci dilimde. Ölçüldü (tests/_ist/tur9_gece): Compatibility'de shadow_blur kareyi DEĞİŞTİRMİYOR
	# (1,4 ↔ 3,0 piksel farkı 0), ilk dilim payı (split_1 0,1 → 0,5) etkisiz; yalnız mesafe texel'i küçültüyor (texel ∝ mesafe:
	# 35 → 22 m ≈ %37 küçük); erken solma (0,55: 12–22 m) gölgenin bittiği yerde ani aydınlık bant bırakmaz. Dilim sayısı
	# ve atlas aynı (look.gd, project.godot).
	moon.directional_shadow_max_distance = 22.0
	moon.directional_shadow_fade_start = 0.55
	parent.add_child(moon)
	# Ay (ay ışığının geldiği yönde, sisten etkilenmez) ve yıldızlar
	SkyBody.attach(parent, moon, true)
	var stars := MultiMeshInstance3D.new()
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.set_script(preload("res://scripts/level/star_field.gd"))
	parent.add_child(stars)
	return moon


## Kamp ateşi: taşlar, odunlar, alev konileri ve titreyen turuncu ışık.
## Şafak: gök ağarır, ufuk kızıl, ay ışığı sabah güneşine döner (root'un çocuklarındaki ortam ve ışık).
static func dawn(root: Node) -> void:
	for c in root.get_children():
		if c is WorldEnvironment and (c as WorldEnvironment).environment:
			var e := (c as WorldEnvironment).environment
			if e.sky and e.sky.sky_material is ProceduralSkyMaterial:
				var sm := e.sky.sky_material as ProceduralSkyMaterial
				sm.sky_top_color = Color("4a5a8a")
				sm.sky_horizon_color = Color("f0a878")
				sm.ground_horizon_color = Color("a07868")
			# Gölge serin, güneş sıcak: ikisi de aynı pembeyken sur, gök ve deniz tek renge karışıyordu
			e.ambient_light_color = Color("7e86b0")
			e.ambient_light_energy = 0.5
			e.fog_light_color = Color("a88890")
			e.fog_density *= 0.64
		elif c is DirectionalLight3D:
			(c as DirectionalLight3D).light_color = Color("ff9e58")
			(c as DirectionalLight3D).light_energy = 1.7
			(c as DirectionalLight3D).rotation_degrees = Vector3(-10, -50, 0)
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var su := m.material_override as ShaderMaterial
		if su and su.shader and su.shader.resource_path.ends_with("water.gdshader"):
			su.set_shader_parameter("sky_tint", Color(0.5, 0.47, 0.6))
			su.set_shader_parameter("glint", 0.35)


## tas: false ise taş halkası kurulmaz (yeri önceden taşlı ocak)
static func campfire(parent: Node3D, pos: Vector3, size := 1.0, tas := true) -> OmniLight3D:
	var f := Node3D.new()
	f.position = pos
	parent.add_child(f)
	var yeni := Mutfak.acik() and EsyaModel.var_mi("esya_tas")
	if yeni:      # ASCI 44: köşeli küre taş ve düz silindir odun yerine kırık taş ve kabuklu kütük (iki çizim)
		if tas:
			Mutfak.ocak_taslari(f, 0.54 * size, 9, int(absf(pos.x * 7.0 + pos.z * 11.0)) + 1)
		var od: Array = []
		for i in 5:
			var a := TAU * i / 5.0 + 0.5 + 0.22 * sin(i * 2.7)
			var u := Vector3(cos(a), 0, sin(a)) * (0.43 + 0.05 * (i % 2)) * size
			od.append(Mutfak.direk(u + Vector3(0, 0.03 * size, 0), Vector3(-u.x * 0.16, (0.17 + 0.035 * (i % 3)) * size, -u.z * 0.16), (0.055 + 0.008 * (i % 3)) * size, i * 1.1))
		Mutfak.yanan_odun(f, od)
	if not yeni and tas:
		Mutfak.ocak_taslari(f, 0.54 * size, 9, 1)
	for i in (0 if yeni else 3):
		Props.cyl(f, 0.06 * size, 0.8 * size, Vector3(0, 0.12, 0), Color("4a3020"), Vector3(80, i * 60, 0), 14)
	# Alev: iç içe geçen alev kümesi, köz yatağı ve közün sıcak halesi (tek düz alev levhası ve kırmızı silindirdi)
	if Mutfak.acik():
		Mutfak.koz_yatagi(f, 0.0, 0.34 * size, int(absf(pos.x * 5.0 + pos.z * 3.0)) + 1)
		Mutfak.ates_kume(f, 0.06 * size, 0.36 * size, 1.2 * size, 1.5)
		Flame.glow(f, Vector3(0, 0.55 * size, 0), 3.0 * size, 0.5, Color("ffd890"), Color("ff7a20"))
	else:
		Props.cyl(f, 0.26 * size, 0.05 * size, Vector3(0, 0.07, 0), Color("7a2a0e"), Vector3.ZERO, 8, -1.0, 0.7)     # kor
		Flame.add(f, Vector3(0, 0.1 * size, 0), 0.75 * size, 1.15 * size, 3.2 * size)
		Flame.tongue(f, Vector3(0.16, 0.08, 0.1) * size, 0.38 * size, 0.7 * size)
		Flame.tongue(f, Vector3(-0.14, 0.08, -0.12) * size, 0.34 * size, 0.6 * size)
	# Ateşin içine yürünmesin: taş halka ve alev boyu kadar silindir
	var fb := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var fsh := CylinderShape3D.new()
	fsh.radius = 0.62 * size
	fsh.height = maxf(0.95, 0.8 * size)      # bel boyu: düellocu da görsün (Unclip dizden yukarısına bakar)
	fcs.shape = fsh
	fcs.position = Vector3(0, fsh.height * 0.5, 0)
	fb.add_child(fcs)
	fb.set_meta("wall", true)
	fb.set_meta("no_climb", true)
	f.add_child(fb)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.9 * size, 0)
	light.light_color = Color("ff9a40")
	light.light_energy = 2.2 * size
	light.omni_range = 9.0 * size
	light.set_meta("base", light.light_energy)
	f.add_child(light)
	return light


static var _sirik_mat: StandardMaterial3D

## Meşale: direk, alev ve ışık.
## alev: verilirse alevler bu düğüme kurulur (yakılana dek gizli tutulabilen sönük meşale; parent ile aynı yerde durmalı)
static var _mesaleler: Array = []      # [alev kökü, ışığı (yoksa null), sırığı (yoksa null)]


## kok altındaki torch() meşalelerini söndürür ya da yakar: gündüz direk, isli bez kalır; alev, hale ve ışık olmaz
## (güpegündüz rıhtımda yanan meşale ve taşta turuncu leke). Gündüze çeviren kurucular (make_day) false, geceye çevirenler true der.
static func mesaleler(kok: Node, yanik: bool) -> void:
	_mesaleler = _mesaleler.filter(func(m: Array) -> bool: return is_instance_valid(m[0]))
	for m: Array in _mesaleler:
		if not kok.is_ancestor_of(m[0]):
			continue
		(m[0] as Node3D).visible = yanik
		if is_instance_valid(m[1]):
			var l := m[1] as OmniLight3D
			l.visible = yanik
			if yanik and l.light_energy <= 0.0:
				l.light_energy = l.get_meta("base", 1.8)
		if is_instance_valid(m[2]):
			(m[2] as MeshInstance3D).material_override = _sirik_mat if yanik else load("res://scripts/level/mutfak.gd").damar_mat()
	# Asılı kafesli fenerler (Donanma.fener) de gündüz söner: camı kalır, alevi ve halesi gizlenir
	# (imle aranır: aynı düğümün altındaki ikinci fenerin adını motor değiştiriyor, adıyla arayınca yalnız ilki sönüyordu)
	for f in kok.find_children("*", "Node3D", true, false):
		if not f.has_meta("asili_fener"):
			continue
		var cam := f.get_node_or_null("Cam") as MeshInstance3D
		if cam == null or (yanik and not f.has_meta("gunduz_sondu")):
			continue
		f.set_meta("gunduz_sondu", true)
		cam.material_override = load("res://scripts/level/donanma.gd")._cam_mat(yanik)
		for c in f.get_children():
			if c is Node3D and c != cam and c.name != "Demir":
				(c as Node3D).visible = yanik


## Şehrin canlı katmanı (İstanbul v2) bölümün gecesine geçer: halk seyrelir, çamaşır toplanır, pencereler yanar. Gündüz kurulan
## şehirde bölüm gece olunca aynı kalabalık yürüyor, ipte çamaşır asılı duruyordu. Kararma altında çağrılır
static func canli_gece(dugum: Node, gece := true) -> void:
	if not dugum.is_inside_tree():
		return
	var kok := dugum.get_tree().root
	for u in kok.find_children("UzakIsiklar", "Node3D", true, false):
		(u as Node3D).visible = gece
	for c in kok.find_children("CityLife", "", true, false):
		if "gece" in c:
			c.set("gece", gece)
		elif "night" in c:
			c.set("night", gece)


## Kadraja giren meşaleyi bütün parçalarıyla gizler (ışığı kalır). kosul: Callable(dibi, dünya konumu) -> bool
## Örnek: Night.mesale_gizle(world, func(yer: Vector3) -> bool: return yer.distance_to(p) < 1.0)
static func mesale_gizle(kok: Node, kosul: Callable) -> void:
	for m: Array in _mesaleler:
		if not is_instance_valid(m[0]) or not kok.is_ancestor_of(m[0]) or not (m[0] as Node).has_meta("dip"):
			continue
		var alev: Node3D = m[0]
		if not kosul.call((alev.get_parent() as Node3D).to_global(alev.get_meta("dip"))):
			continue
		alev.visible = false
		for p in alev.get_meta("parca"):
			if is_instance_valid(p) and p is Node3D:
				(p as Node3D).visible = false


static func torch(parent: Node3D, pos: Vector3, height := 2.2, with_light := true, alev: Node3D = null) -> OmniLight3D:
	var kayit: Array = []
	if alev == null:
		alev = Node3D.new()
		alev.name = "MesaleAlevi"
		parent.add_child(alev)
		kayit = [alev, null, null]
		_mesaleler.append(kayit)
	var ilk := parent.get_child_count()
	var dr := Props.cyl(parent, 0.05, height, pos + Vector3(0, height / 2, 0), Color("4a3020"), Vector3.ZERO, 5)
	Props.make_solid(dr)      # direğin içinden yürünmesin
	var mf: GDScript = load("res://scripts/level/mutfak.gd")
	if mf.acik() and EsyaModel.var_mi("esya_mesale") and height > 1.2:      # ASCI 44: beşgen çubuk ve siyah kutu yerine yontma direğe bağlı meşale
		dr.visible = false
		var sirik: MeshInstance3D = mf.direkler(parent, [[pos + Vector3(0, -0.12, 0), pos + Vector3(0.012, height - 0.2, 0), 0.046]], Color("8a6a48"), int(pos.x * 13.0 + pos.z * 7.0) + 3)
		# Işık sırığın tam tepesinde: gövdesi hiç aydınlanmıyor, gece düz siyah boru gibi duruyordu. Alevin yerden seken sıcağı
		if _sirik_mat == null:
			_sirik_mat = mf.damar_mat().duplicate()
			_sirik_mat.emission_enabled = true
			_sirik_mat.emission = Color(0.52, 0.34, 0.2)
			_sirik_mat.emission_energy_multiplier = 0.72
			_sirik_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			_sirik_mat.emission_texture = _sirik_mat.albedo_texture
		sirik.material_override = _sirik_mat
		if not kayit.is_empty():
			kayit[2] = sirik
		mf.esya(parent, "esya_mesale", pos + Vector3(0.0, height - 0.52, 0.054), Vector3(0.15, 0.66, 0.15), pos.x * 90.0)
		# sapı direğe iki yerden kalın iple bağlı (tek ince tel gibi duruyor, meşale havada sanılıyordu)
		Stage.rope_wrap(parent, pos + Vector3(0.008, height - 0.47, 0.012), 0.063, 0.0, 0.085, 5.0, 0.019, Color("7a6040"))
		Stage.rope_wrap(parent, pos + Vector3(0.010, height - 0.29, 0.012), 0.062, 0.0, 0.068, 4.0, 0.019, Color("7a6040"), 1.0)
		# Zifte batırılmış bez sarılı baş: alev onu kavrar (oylama 1: alev ince fitilin ucunda ayrı bir damlaydı)
		var bas := pos + Vector3(0.0, height - 0.06, 0.054)
		Stage.rope_wrap(parent, bas, 0.05, 0.0, 0.2, 5.0, 0.028, Color("4a3524"))
		Stage.rope_wrap(parent, bas, 0.028, 0.01, 0.21, 4.0, 0.03, Color("2a1c12"), 1.5)
		Flame.add(alev, bas + Vector3(0, 0.03, 0), 0.4, 0.66, 1.1)
		Flame.tongue(alev, bas + Vector3(0.03, 0.0, 0.03), 0.3, 0.42)
	else:
		Props.cyl(parent, 0.09, 0.2, pos + Vector3(0, height, 0), Color("2a2a2a"), Vector3.ZERO, 6)
	# Kâsedeki zifte sarılı bezden yükselen alev (eskiden tek turuncu koni)
	if dr.visible:
		Flame.add(alev, pos + Vector3(0, height + 0.06, 0), 0.24, 0.48, 1.0)
	if not kayit.is_empty():      # mesale_gizle: direği, bağları, başı ve dibi
		alev.set_meta("parca", parent.get_children().slice(ilk))
		alev.set_meta("dip", pos)
	if not with_light:
		return null
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, height + 0.4, 0)
	light.light_color = Color("ff9a40")
	light.light_energy = 1.8
	light.omni_range = 8.0
	light.set_meta("base", light.light_energy)
	parent.add_child(light)
	if not kayit.is_empty():
		kayit[1] = light
	return light


## Osmanlı ordugâh çadırı: yuvarlak gövde, sivri tepe, üstünde küçük bayrak.
static func tent(parent: Node3D, pos: Vector3, radius := 1.8, color := Color("d8cbb0"), band := Color("8a2b22")) -> Node3D:
	var t := Node3D.new()
	t.position = pos
	parent.add_child(t)
	# Keçe ve kalın keten: soluk, organik; bant bitki boyası (düz plastik renk değil)
	color = color.lerp(Color("b8a888"), 0.25)
	band = band.lerp(Color("6a5a48"), 0.35)
	# G26: G-model çadır kabuğu (kapı +z; çarpışma aşağıdaki silindir, değişmedi). GMODEL=0 / model yoksa bugünkü çadır.
	if _tent_model(t, radius, color):
		_tent_body(t, radius)
		return t
	Props.cyl(t, radius, 1.4, Vector3(0, 0.7, 0), color, Vector3.ZERO, 10)
	Props.cyl(t, radius * 1.05, 1.3, Vector3(0, 2.05, 0), color.darkened(0.08), Vector3.ZERO, 10, 0.05)
	Props.cyl(t, radius * 1.01, 0.18, Vector3(0, 1.3, 0), band, Vector3.ZERO, 10)
	Props.cyl(t, radius * 1.005, 0.06, Vector3(0, 0.12, 0), band.darkened(0.2), Vector3.ZERO, 10)
	Props.cyl(t, 0.03, 0.8, Vector3(0, 3.0, 0), Color("4a3020"), Vector3.ZERO, 4)
	# Tepede pirinç alem (top ve küçük hilal), yanında kısa flama
	Props.ball(t, 0.07, Vector3(0, 3.42, 0), Color("b8963e"), Vector3.ONE, 6)
	Props.ring(t, 0.06, 0.09, Vector3(0, 3.56, 0), Color("b8963e"), Vector3(90, 0, 0))
	Props.box(t, Vector3(0.02, 0.22, 0.36), Vector3(0, 3.2, 0.2), band)
	# Kapı aralığı
	Props.box(t, Vector3(0.9, 1.2, 0.05), Vector3(0, 0.6, radius + 0.01), Color("1a1410"))
	_tent_body(t, radius)
	return t


## G26: çadırın model kabuğu (kapı +z). G26b (DÜZELTME 8): sırık demetli `cadir_can` çıktı. Yarıçap 1,6–2,15 m → asker
## çadırı `asker_cadiri2` gerçek ölçüsünde (4 m), çeşit çarpanı r/1,85 ∈ [0,85; 1,15]; daha büyüğü `cadir_koni` (oyun ölçüsü:
## ayak izi bugünkü çapın %8 eteği; ölçek istisna tablosu "Night.tent yarıçapı"). Bez tonu çadırın kendi renginden (yan
## yana aynı çadır iki tonda). Çarpışma aşağıdaki silindir (değişmedi).
const TENT_MODEL := "asker_cadiri2"
const TENT_ON := "+x"
const TENT_BUYUK := "cadir_koni"
static func _tent_model(t: Node3D, radius: float, color := Color.WHITE) -> bool:
	var ton := color.lerp(Color.WHITE, 0.45)
	if radius <= 2.15 and GModel.var_mi(TENT_MODEL):
		var h := GModel.gercek_hedef(TENT_MODEL, {"on": TENT_ON, "kat": "kumas", "ton": ton, "carpan": clampf(radius / 1.85, 0.85, 1.15)})
		return GModel.koy(t, TENT_MODEL, Vector3.ZERO, 180.0, h) != null
	var m := GModel.koy(t, TENT_BUYUK, Vector3.ZERO, 180.0, {"ayak": Vector2(radius * 2.16, radius * 2.16), "on": "-z", "kat": "kumas", "ton": ton})
	return m != null


static func _tent_body(t: Node3D, radius: float) -> void:
	# Katı: oyuncu ve yürüyen kalabalık çadırın içinden geçmesin
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius * 0.97
	shape.height = 2.7
	cs.shape = shape
	cs.position = Vector3(0, 1.35, 0)
	body.add_child(cs)
	t.add_child(body)


## Titreyen ışıklar: ateş ve meşale ışıklarını hafifçe oynatır (her karede çağrılır).
static func flicker(lights: Array, t: float) -> void:
	for i in lights.size():
		if not is_instance_valid(lights[i]):      # ateş başı garnizonla birlikte silinmiş olabilir
			continue
		var l: OmniLight3D = lights[i]
		if l == null:
			continue
		var base: float = l.get_meta("base", 1.5)
		l.light_energy = base * (0.85 + 0.15 * sin(t * 11.0 + i * 1.7) + 0.08 * sin(t * 23.0 + i * 3.1))
