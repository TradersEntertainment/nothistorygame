extends RefCounted
## F2 · Bizans sarayı kiti: huzur avlusu, kançılarya, zindan, konsey, 10a arşivi. class_name YOK (preload ile).
## Bütün parçalar Blender'da/numpy'de kodla modellendi (docs/_ajan/blender/bizans/, cephe ve revak: IST3D P15). Işık ve malzeme IST3D ile aynı
## gölgelendirici ve GÜN tablosundan: tek görsel dil.
## Kural: çarpışma, kişilerin yeri, etkileşim alanları eski kodun; kit yalnız GÖRÜNÜŞÜ değiştirir. Modeller yoksa hiçbir şey yapmaz, eski görünüş kalır.
const KOK := "res://assets/ist3d/bizans/"
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
## Tam boy ortak doku gelirse (P6: assets/ist3d/doku) o kullanılır; yoksa bu klasördeki küçük boyu
const DOKU := {"ist_renk": ["ist_renk.png", "ist_renk.webp"], "ist_nrk": ["ist_nrk.png", "ist_nrk.webp"], "ist_ince": ["ist_ince.png", "ist_ince.png"],
	"ist_isci": ["ist_isci.png", "ist_isci.png"], "ist_makro": ["ist_makro.png", "ist_makro.png"], "ist_palet": ["ist_palet.png", "ist_palet.png"]}
## Kendi süs malzemelerimiz (bizans.gdshader): ad → [kumaş mı, sallanma]
const SUS := {"sus": [false, 0.0], "ipek": [true, 1.0], "sancak": [true, 1.0], "hali": [false, 0.0], "ic_sus": [false, 0.0], "ic_sancak": [true, 0.35], "ic_ipek": [true, 0.25], "ic_hali": [false, 0.0]}
const YAKIN := 45.0        # k0 → k1 (m)
const AVLU := Rect2(-31.5, -26.5, 17.5, 25.0)        # huzur avlusunun döşemesi (hub yereli x, z): avlu_diz.py X0…Z1 ile aynı

## Kapalı mekân ("ic" malzemesi): ışık köşelere pişer (docs/_ajan/blender/bizans/pisir.py). COLOR.r kandil ve mum, COLOR.g pencere ve kapıdan gelen gün.
## Lambalar yalnız kişileri ve eski eşyayı aydınlatır: kitin çizim katmanı onların dışındadır (hem gölgeli hem ucuz)
## KARAR 12: kapalı taht salonu (hub yereli x, z). İç döşeme salon.py ic(), dış yüz dis() ile aynı; doğu yüzü (kapı) x −15,5
const SALON_ZEMIN := Rect2(-31.5, -21.95, 15.0, 15.9)
const KONSEY_YER := Vector3(3.0, 0.0, -6.5)      # danışma masasının salon kökünden uzaklığı (byz_city.gd _build_council, salon.py konsey)
const SALON_DIS := Rect2(-32.1, -22.55, 16.6, 17.1)
const IC_KATMAN := 1 << 10
const KANDIL := Vector3(2.60, 1.62, 0.86)
const IC_GUN := {"gunduz": Vector3(1.50, 1.72, 2.05), "aksam": Vector3(1.60, 0.95, 0.70), "gece": Vector3(0.05, 0.065, 0.12)}

static var kip := "gunduz"
static var _hale_mal: ShaderMaterial = null
static var _huzme_mal: ShaderMaterial = null
static var _kapi_mal: ShaderMaterial = null
static var _mal := {}      # ad → ShaderMaterial
static var _cevre: WeakRef
const GUNLUK := {"gunduz": Color(0.72, 0.82, 0.92), "aksam": Color(0.85, 0.55, 0.38), "gece": Color(0.06, 0.08, 0.15)}
static var _gunler: Array = []          # pencerelerin gök malzemeleri (zayıf): saat sahne içinde değişince (10h, make_night) pencere gündüz kalmasın
static var _salon_isik: Array = []      # salonun lambaları (zayıf): kişileri aydınlatır, saate göre yeniden ayarlanır
## Salonun kişi ışığı: kandiller (üç halka) ve kapı/pencereden giren gün: [renk, güç] kip başına
const SALON_KANDIL := {"gunduz": 0.75, "aksam": 1.1, "gece": 1.5}
const HALE := {"gunduz": 0.75, "aksam": 0.95, "gece": 1.25}
## salon_isik.gdshaderinc: [pencereden giren güneş, döşemede kapının yansıması, kandilin yansıması, kandil havuzu (dışı, altı) ve kuytu (dibi, açığı)]
const SALON_EK := {"gunduz": [Vector3(2.5, 2.15, 1.60), Vector3(1.05, 1.12, 1.20), Vector3(0.42, 0.26, 0.12), Vector4(0.80, 1.12, 0.58, 1.06)],
	"aksam": [Vector3.ZERO, Vector3(0.70, 0.45, 0.30), Vector3(0.85, 0.50, 0.22), Vector4(0.72, 1.25, 0.62, 1.05)], "gece": [Vector3.ZERO, Vector3(0.03, 0.04, 0.07), Vector3(1.30, 0.76, 0.33), Vector4(0.42, 1.78, 0.60, 1.05)]}
const HUZME := {"gunduz": 0.13, "aksam": 0.0, "gece": 0.0}
const KAPI_GUN := {"gunduz": 0.12, "aksam": 0.05, "gece": 0.0}
## ic_perde.gd: salonun içi ve kapı eşiği; dışarının görüldüğü kapı düzlemi (payıyla)
const SALON_PERDE := {"ic": [AABB(Vector3(-5.2, -0.3, -7.95), Vector3(15.7, 9.3, 15.9)), AABB(Vector3(10.4, -0.3, -1.35), Vector3(0.8, 4.0, 2.7))],
	"kapi": [AABB(Vector3(11.2, -0.1, -1.7), Vector3(0.8, 4.0, 3.4))]}
## salonun [kandil, gün] payı: gündüz ışık pencereden ve kapıdan gelir
const SALON_DENGE := {"gunduz": [0.62, 1.55], "aksam": [0.9, 1.15], "gece": [1.10, 0.30]}
const SALON_GUN := {"gunduz": [Color(0.90, 0.94, 1.0), 1.0], "aksam": [Color(1.0, 0.72, 0.5), 0.6], "gece": [Color(1.0, 0.78, 0.55), 0.10]}


static func var_mi(ad := "avlu_yapi_k0") -> bool:
	return ResourceLoader.exists(KOK + ad + ".res") and ResourceLoader.exists(KOK + "doku/ist_renk.webp") and not OS.get_cmdline_user_args().has("--bizans-eski")


static func _doku(ad: String) -> Texture:
	var y := "res://assets/ist3d/doku/" + String(DOKU[ad][0])
	return load(y if ResourceLoader.exists(y) else KOK + "doku/" + String(DOKU[ad][1]))


## kit: taş, tuğla, ahşap, maden (IST3D katmanları)
## "ic@salon" gibi ad: aynı malzemenin salona özgü ışık dengeli kopyası (öbür odalar değişmez)
static func malzeme(tam := "kit") -> ShaderMaterial:
	if _mal.has(tam):
		return _mal[tam]
	var ad := tam.get_slice("@", 0)
	var m := ShaderMaterial.new()
	m.resource_name = "bizans_" + tam
	if SUS.has(ad):
		var g: Shader = load("res://scripts/world/ist/bizans.gdshader")
		if SUS[ad][0]:                                       # bez iki yüzlü çizilir; kod aynı
			var c := Shader.new()
			c.code = g.code.replace("cull_back", "cull_disabled")
			g = c
		m.shader = _salon_golge(g) if tam.ends_with("@salon") else g
		m.set_shader_parameter("renk", load(KOK + "doku/%s_renk.webp" % ad.trim_prefix("ic_")))
		m.set_shader_parameter("nrk", load(KOK + "doku/%s_nrk.jpg" % ad.trim_prefix("ic_")))
		m.set_shader_parameter("kumas", 1.0 if SUS[ad][0] else 0.0)
		m.set_shader_parameter("ruzgar", SUS[ad][1])
		_mal[tam] = m
		_yaz(m)
		return m
	m.shader = load("res://scripts/world/ist/%s.gdshader" % {"kit": "ist3d", "ic": "ist3d", "kumas": "ist3d_kumas"}[ad])
	if tam.ends_with("@salon"):
		m.shader = _salon_golge(m.shader)
	for k: String in DOKU:
		if ad != "kumas" or k != "ist_isci":
			m.set_shader_parameter(k, _doku(k))
	_mal[tam] = m
	_yaz(m)
	return m


## Ortak gölgelendirici + salonun kendi ışığı (salon_isik.gdshaderinc). Ortak dosyalar değişmez; ek yeri bulunmazsa salon ortak hâliyle çizilir
static func _salon_golge(g: Shader) -> Shader:
	var k := g.code
	var ek := "	vec3 sp_ = (salon_ters * INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; isi = salon_kis(isi * salon_derin(COLOR.r + COLOR.g, sp_, mat3(salon_ters) * Ng)) * salon_hali(sp_) + salon_gunes(sp_, mat3(salon_ters) * Np);"
	var yer := {
		"	vec3 al = dog(a); float sp = ": ek + " if (kat > 3.5 && kat < 4.5) yan += salon_cila(sp_, mat3(salon_ters) * (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, mat3(salon_ters) * normalize(mix(Ng, Np, 0.25)), 1.0 - 0.9 * kr);\n",
		"	vec3 al = dog(a); float pz = ": ek + "\n",
		# cilalı mermerde oyuk ve kılcal çatlak yok (renk dokusundaki kara çizgi de törpülenir; damar kalır)
		"	vec3 Ng = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float dik = ": "	if (kat > 3.5 && kat < 4.5) { cu = 0.0; q.a = max(q.a, 0.94); q.rg = mix(vec2(0.5), q.rg, 0.45); float ls_ = dot(a4.rgb, vec3(0.30, 0.59, 0.11)) / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.02); a4.rgb *= max(ls_, 0.86) / max(ls_, 0.05); }\n"}
	# sıva: kaba kireç lekesi ve kılcal ağ yalnız kirin olduğu yerde (korniş altı, denizlik); her yana eşit serpilince leke okunuyordu
	k = k.replace("0.88 * wo.a)", "0.88 * wo.a * smoothstep(0.05, 0.13, COLOR.b))").replace("float sk = smoothstep(0.61, 0.75, mk.b", "float sk = smoothstep(0.05, 0.13, COLOR.b) * smoothstep(0.61, 0.75, mk.b")
	var n := 0
	for a: String in yer:
		if k.count(a) == 1:
			k = k.replace(a, String(yer[a]) + a)
			n += 1
	k = k.replace("ATTENUATION * ao_l", "ATTENUATION * (LIGHT_IS_DIRECTIONAL ? salon_yon : 1.0) * ao_l")
	var bas := k.find("render_mode")
	bas = k.find("\n", bas) + 1
	if n == 0 or bas <= 0:
		push_warning("bizans_ic_kit: salon ışığı eklenemedi")
		return g
	var c := Shader.new()
	c.code = k.insert(bas, "#include \"res://scripts/world/ist/salon_isik.gdshaderinc\"\n")
	return c


static func _yaz(m: ShaderMaterial) -> void:
	var e: Environment = _cevre.get_ref() if _cevre != null else null
	Gun.malzemeye(m, kip, e)
	if m.resource_name.begins_with("bizans_ic"):
		var gun: Vector3 = IC_GUN.get(kip, IC_GUN["gunduz"])
		m.set_shader_parameter("gok_ust", KANDIL)
		m.set_shader_parameter("gok_ufuk", KANDIL)
		m.set_shader_parameter("yer_sekme", gun)
		m.set_shader_parameter("yangin", Vector3.ZERO)
		if m.resource_name.ends_with("@salon"):              # salon: gündüz pencere ve kapının günü öne çıkar, kandil geride kalır
			var sd: Array = SALON_DENGE.get(kip, SALON_DENGE["gunduz"])
			m.set_shader_parameter("gok_ust", KANDIL * float(sd[0]))
			m.set_shader_parameter("gok_ufuk", KANDIL * float(sd[0]))
			m.set_shader_parameter("yer_sekme", gun * float(sd[1]))
			m.set_shader_parameter("salon_yon", 0.0 if kip == "gece" else 1.0)
			m.set_shader_parameter("salon_serin", 0.8 if kip == "gece" else 0.0)
			var si: Array = SALON_EK.get(kip, SALON_EK["gunduz"])
			for i in 4:
				m.set_shader_parameter(["salon_gunes_renk", "salon_kapi_renk", "salon_mum_renk", "salon_havuz_ayar"][i], si[i])


static func _dugum(ust: Node3D, ad: String, yer: Vector3, mal: Material, bas := 0.0, son := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = ad
	n.mesh = load(KOK + ad + ".res")
	n.material_override = mal
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_begin = bas
	n.visibility_range_end = son
	n.set_meta("no_bake", true)
	n.set_meta("birlik_yok", true)
	n.position = yer
	ust.add_child(n)
	return n


## Işığı pişmiş iç mekân parçası: lambaların dışında, ayrı katmanda
static func _ic(ust: Node3D, ad: String, mal := "ic", son := 60.0) -> void:
	if var_mi(ad):
		_dugum(ust, ad, Vector3.ZERO, malzeme(mal), 0.0, son).layers = IC_KATMAN


## Mekânın kendi lambaları kitin katmanını atlar
static func _lamba_ayir(ust: Node3D, ilk: int) -> void:
	for i in range(ilk, ust.get_child_count()):
		var l := ust.get_child(i) as Light3D
		if l != null and not (l is DirectionalLight3D):
			l.light_cull_mask &= ~IC_KATMAN


static func _golge(ust: Node3D, ad: String, yer: Vector3) -> void:
	var g := _dugum(ust, ad, yer, null)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


# ------------------------------------------------------------------ ışık

## Hub'ın saati: gündüz (KARAR 7 yönü), akşam, gece. byz_city.gd _build_sky / make_sunset / make_night sonunda çağrılır.
static func isik(yeni: String, we: WorldEnvironment, gunes: DirectionalLight3D, disk: Node = null) -> void:
	if not var_mi():
		return
	kip = yeni
	_cevre = weakref(we.environment)
	Gun.ortama(kip, we, gunes)
	if kip == "gunduz":
		gunes.rotation_degrees = Vector3(-46, 130, 0)        # KARAR 7: ışık avluya doğudan ve kuzeyden iner, sütunların gölgesi avluya ve cepheye düşer
	gunes.visible = true                                     # gece: ay
	if disk is Node3D:
		(disk as Node3D).visible = false                     # gökteki disk Haliç göğünün kendi hâlesi
	for ad: String in _mal:
		_yaz(_mal[ad])
	for w: WeakRef in _gunler.duplicate():
		var g: StandardMaterial3D = w.get_ref()
		if g == null:
			_gunler.erase(w)
		else:
			g.albedo_color = GUNLUK.get(kip, GUNLUK["gunduz"])
	_salon_isik_ayar()


# ------------------------------------------------------------------ taht salonu (KARAR 12)

static func salon_var() -> bool:
	return var_mi("salon_ic") and not OS.get_cmdline_user_args().has("--salon-eski")


## Salonun çarpışma gövdeleri (görünüşü huzur/_soy kaldırır): dört duvar, doğuda 2,4 × 3,6 m'lik açık kapı, kapı kanatları, altı sütun,
## yarım ayaklar, kürsünün alt basamağı, damlar (uçan Nihat içinden geçmesin). c: EMPEROR_POS
static func salon_govde(ust: Node3D, c: Vector3) -> void:
	for g: Array in [
			[Vector3(1.0, 9.3, 17.1), Vector3(-5.0, 4.65, 0.0)],                    # batı (tahtın arkası)
			[Vector3(1.9, 6.0, 4.6), Vector3(-6.4, 3.0, 0.0)],                      # apsisin dışı
			[Vector3(16.0, 5.5, 0.6), Vector3(3.5, 2.75, -8.25)],                   # kuzey, güney
			[Vector3(16.0, 5.5, 0.6), Vector3(3.5, 2.75, 8.25)],
			[Vector3(15.0, 4.25, 0.7), Vector3(3.0, 7.175, -4.35)],                 # orta sahnın üst duvarları (kemer tepesinden yukarısı)
			[Vector3(15.0, 4.25, 0.7), Vector3(3.0, 7.175, 4.35)],
			[Vector3(1.0, 8.2, 7.35), Vector3(11.0, 4.1, -4.875)],                  # doğu yüzü, kapının iki yanı ve üstü
			[Vector3(1.0, 8.2, 7.35), Vector3(11.0, 4.1, 4.875)],
			[Vector3(1.0, 5.6, 2.4), Vector3(11.0, 6.4, 0.0)],
			[Vector3(0.80, 3.62, 0.80), Vector3(-4.10, 1.81, -4.35)],               # yarım ayaklar
			[Vector3(0.80, 3.62, 0.80), Vector3(-4.10, 1.81, 4.35)],
			[Vector3(0.60, 3.62, 0.80), Vector3(10.20, 1.81, -4.35)],
			[Vector3(0.60, 3.62, 0.80), Vector3(10.20, 1.81, 4.35)],
			[Vector3(1.84, 0.20, 2.46), Vector3(-3.66, 0.10, 0.0)]]:                # kürsünün alt basamağı
		Props.solid(ust, g[0], c + g[1], Color.WHITE)
	for s: float in [-1.0, 1.0]:                                                    # duvara yaslanan kapı kanatları (salon.py KANAT)
		Props.solid(ust, Vector3(1.16, 3.56, 0.12), c + Vector3(10.17, 1.78, s * 1.86), Color.WHITE, Vector3(0, s * 74.0, 0))
	for x: float in [-0.5, 3.1, 6.7]:
		for z: float in [-4.35, 4.35]:
			Props.make_solid(Props.cyl(ust, 0.32, 3.6, c + Vector3(x, 1.8, z), Color.WHITE, Vector3.ZERO, 12))
	for s: float in [-1.0, 1.0]:                                                    # damlar: yan sahın 14,3°, orta sahın 23,4°
		Props.solid(ust, Vector3(17.0, 0.12, 4.30), c + Vector3(3.2, 6.02, s * 6.80), Color.WHITE, Vector3(s * 14.3, 0, 0))
		Props.solid(ust, Vector3(17.2, 0.12, 5.55), c + Vector3(3.2, 10.33, s * 2.53), Color.WHITE, Vector3(s * 23.4, 0, 0))


## Salonun görünüşü ve kişi ışıkları. ilk: _build_palace başlarken çocuk sayısı
static func salon(ust: Node3D, ilk: int, c: Vector3) -> void:
	_soy(ust, ilk)
	var kok := _kok(ust, "BizansSalon", c)
	_ic(kok, "salon_ic", "ic@salon", 90.0)
	_golge(kok, "salon_g", Vector3.ZERO)
	for p: Array in [["salon_sus", "ic_sus"], ["salon_taht", "ic_sus"], ["salon_ipek", "ic_ipek"], ["salon_sancak", "ic_sancak"], ["salon_hali", "ic_hali"]]:
		_ic(kok, p[0], p[1] + "@salon")
	if var_mi("salon_alev"):
		_dugum(kok, "salon_alev", Vector3.ZERO, _alev(), 0.0, 60.0)
	if var_mi("salon_hale"):                                 # alevlerin çevresindeki ışıltı (saate göre güç)
		_hale_mal = _isilti("hale")
		_dugum(kok, "salon_hale", Vector3.ZERO, _hale_mal, 0.0, 45.0)
	if var_mi("salon_huzme"):
		_huzme_mal = _isilti("huzme")
		_dugum(kok, "salon_huzme", Vector3.ZERO, _huzme_mal, 0.0, 45.0)
	_kapi_mal = _isilti("kapi_gun")
	var kg := MeshInstance3D.new()
	var kq := QuadMesh.new()
	kq.size = Vector2(2.36, 3.56)
	kg.name = "salon_kapi_gun"
	kg.mesh = kq
	kg.material_override = _kapi_mal
	kg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kg.position = Vector3(11.30, 1.80, 0.0)
	kg.rotation.y = -PI * 0.5                                # yüzü içeri (−x)
	kok.add_child(kg)
	if var_mi("salon_gun"):
		_dugum(kok, "salon_gun", Vector3.ZERO, _gunluk(), 0.0, 60.0)
	if var_mi("salon_dis_k0"):
		_dugum(kok, "salon_dis_k0", Vector3.ZERO, malzeme(), 0.0, YAKIN)
		_dugum(kok, "salon_dis_k1" if var_mi("salon_dis_k1") else "salon_dis_k0", Vector3.ZERO, malzeme(), YAKIN)
	if var_mi("salon_meydan"):
		_dugum(kok, "salon_meydan", Vector3.ZERO, malzeme(), 0.0, 90.0)      # sarayın önündeki sokağın taş levhaları
	# Kapalı kutu: salonun içinden duvarın ardındaki şehir, sokaktan da salonun içi çizilmez (yalnız kapı boşluğundan görülen kalır)
	for g: Array in [
			[Vector3(0.40, 9.0, 16.4), Vector3(-4.85, 4.5, 0.0)],
			[Vector3(15.4, 5.3, 0.40), Vector3(3.0, 2.65, -8.25)], [Vector3(15.4, 5.3, 0.40), Vector3(3.0, 2.65, 8.25)],
			[Vector3(15.4, 0.25, 3.9), Vector3(3.0, 5.50, -6.3)], [Vector3(15.4, 0.25, 3.9), Vector3(3.0, 5.50, 6.3)],
			[Vector3(15.4, 3.5, 0.40), Vector3(3.0, 7.20, -4.35)], [Vector3(15.4, 3.5, 0.40), Vector3(3.0, 7.20, 4.35)],
			[Vector3(15.4, 0.25, 8.7), Vector3(3.0, 9.14, 0.0)],
			[Vector3(0.50, 8.0, 6.9), Vector3(11.0, 4.0, -4.80)], [Vector3(0.50, 8.0, 6.9), Vector3(11.0, 4.0, 4.80)],
			[Vector3(0.50, 4.2, 2.9), Vector3(11.0, 5.9, 0.0)]]:
		Props.occluder(kok, g[0], g[1], 0.0)
	load("res://scripts/world/ic_perde.gd").kur(kok, SALON_PERDE.merged({"dunya": func() -> Node: return IstBaglama.dunya}))      # içerideyken duvarın ardındaki şehir çizilmez
	_salon_isik.clear()
	var gz := VisibleOnScreenNotifier3D.new()               # iç grup kurulduktan sonra taşınabilir (ic_global): yeri, salon görünmeye başlarken okunur
	gz.name = "SalonGoz"
	gz.aabb = AABB(Vector3(-6.5, -0.2, -8.6), Vector3(18.2, 11.0, 17.2))
	gz.screen_entered.connect(_salon_yer.bind(gz))
	kok.add_child(gz)
	for x: float in [1.3, 4.9, 8.5]:
		_salon_lamba(kok, Vector3(x, 4.3, 0.0), 8.5, "kandil")
	_salon_lamba(kok, Vector3(9.4, 3.0, 0.0), 11.0, "gun")
	_salon_lamba(kok, Vector3(2.0, 5.6, 3.0), 11.0, "gun")
	_salon_lamba(kok, Vector3(-1.2, 3.1, 0.0), 3.2, "taht")      # taht önü: imparator arkasındaki kumaştan ayrılır
	_salon_lamba(kok, KONSEY_YER + Vector3(0.35, 1.5, 0.05), 2.6, "mum")      # danışma masasının mumu: gece masadakilerin yüzü karanlıkta kalıyordu
	_lamba_ayir(kok, 0)
	_salon_isik_ayar()


static func _salon_yer(gz: Node3D) -> void:
	for ad: String in _mal:
		if ad.ends_with("@salon"):
			(_mal[ad] as ShaderMaterial).set_shader_parameter("salon_ters", gz.global_transform.orthonormalized().affine_inverse())


static func _salon_lamba(kok: Node3D, yer: Vector3, menzil: float, tur: String) -> void:
	var l := OmniLight3D.new()
	l.name = "SalonIsik"
	l.position = yer
	l.omni_range = menzil
	l.omni_attenuation = 0.9
	l.light_color = Color("ffd8a0")
	l.shadow_enabled = false
	l.set_meta("tur", tur)
	l.set_meta("ic_kutu", AABB(Vector3(-6.3, -0.5, -8.4) - yer, Vector3(16.8, 10.0, 16.8)))      # kapalı salon: gündüz de kişinin gölgesini bu ışıklar verir, duvarın dışına taşmaz (temas_golge.gd)
	kok.add_child(l)
	_salon_isik.append(weakref(l))


static func _isilti(ad: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/ist/%s.gdshader" % ad)
	return m


static func _salon_isik_ayar() -> void:
	for q: Array in [[_hale_mal, HALE], [_huzme_mal, HUZME], [_kapi_mal, KAPI_GUN]]:
		if q[0] != null:
			(q[0] as ShaderMaterial).set_shader_parameter("guc", (q[1] as Dictionary).get(kip, 0.0))
	for w: WeakRef in _salon_isik:
		var l: OmniLight3D = w.get_ref()
		if l == null:
			continue
		if l.get_meta("tur") == "kandil":
			l.light_energy = SALON_KANDIL.get(kip, 0.75)
		elif l.get_meta("tur") == "taht":
			l.light_energy = 2.0
		elif l.get_meta("tur") == "mum":
			l.light_energy = {"gunduz": 0.3, "aksam": 0.9}.get(kip, 1.7)
		else:
			var g: Array = SALON_GUN.get(kip, SALON_GUN["gunduz"])
			l.light_color = g[0]
			l.light_energy = g[1]


# ------------------------------------------------------------------ huzur avlusu (6, 7, 10h, 12b, 13, 23 …)

## ust: byz_city'nin iç grubu; ilk: _build_palace başlarken çocuk sayısı; c: EMPEROR_POS
static func huzur(ust: Node3D, ilk: int, c: Vector3) -> void:
	if salon_var():
		salon(ust, ilk, c)
		return
	if not var_mi():
		return
	_soy(ust, ilk)
	var kok := Node3D.new()
	kok.name = "BizansHuzur"
	kok.position = c
	kok.set_meta("no_bake", true)
	kok.set_meta("birlik_yok", true)
	ust.add_child(kok)
	var m := malzeme()
	_dugum(kok, "avlu_yapi_k0", Vector3.ZERO, m, 0.0, YAKIN)
	_dugum(kok, "avlu_yapi_k1", Vector3.ZERO, m, YAKIN)
	_golge(kok, "avlu_yapi_g", Vector3.ZERO)
	_dugum(kok, "avlu_zemin_k0", Vector3.ZERO, m, 0.0, YAKIN)
	_dugum(kok, "avlu_zemin_k1", Vector3.ZERO, m, YAKIN)
	for ad: String in ["sus", "ipek", "sancak"]:            # taht, baldaken, şamdan, mangala masası · perde, minder · sancaklar
		if var_mi("huzur_" + ad):
			_dugum(kok, "huzur_" + ad, Vector3.ZERO, malzeme(ad), 0.0, 70.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if var_mi("huzur_alev"):
		_dugum(kok, "huzur_alev", Vector3.ZERO, _alev(), 0.0, 40.0)


## Yerleştirilen parçanın kökü
static func _kok(ust: Node3D, ad: String, yer: Vector3) -> Node3D:
	var kok := Node3D.new()
	kok.name = ad
	kok.position = yer
	kok.set_meta("no_bake", true)
	kok.set_meta("birlik_yok", true)
	ust.add_child(kok)
	return kok


## Tolga'nın ve Niko'nun hücresi. c: CELL_START
static func zindan(ust: Node3D, ilk: int, c: Vector3) -> void:
	if not var_mi("zindan_ic"):
		return
	_soy(ust, ilk)
	_lamba_ayir(ust, ilk)
	var kok := _kok(ust, "BizansZindan", c)
	_dugum(kok, "zindan_dis", Vector3.ZERO, malzeme())
	_ic(kok, "zindan_ic")
	_dugum(kok, "zindan_alev", Vector3.ZERO, _alev(), 0.0, 40.0)
	_golge(kok, "zindan_g", Vector3.ZERO)


## Konsey masası. c: masanın ortası (kişiler ve etkileşim eski yerinde)
static func konsey(ust: Node3D, ilk: int, c: Vector3) -> void:
	if not var_mi("konsey_sus"):
		return
	_soy(ust, ilk)
	var kok := _kok(ust, "BizansKonsey", c)
	if salon_var() and var_mi("salon_konsey"):      # kapalı salonda masa da salonun pişmiş ışığını alır (ay ışığında mavi kalıyordu)
		for p: Array in [["salon_konsey", "ic_sus"], ["salon_konsey_ipek", "ic_ipek"], ["salon_konsey_kit", "ic"]]:
			_ic(kok, p[0], p[1] + "@salon")
			(kok.get_child(-1) as Node3D).position = -KONSEY_YER
		_dugum(kok, "konsey_alev", Vector3.ZERO, _alev(), 0.0, 60.0)
		return
	_dugum(kok, "konsey_sus", Vector3.ZERO, malzeme("sus"), 0.0, 60.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_dugum(kok, "konsey_ipek", Vector3.ZERO, malzeme("ipek"), 0.0, 60.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_dugum(kok, "konsey_kit", Vector3.ZERO, malzeme(), 0.0, 40.0)
	if var_mi("konsey_alev"):
		_dugum(kok, "konsey_alev", Vector3.ZERO, _alev(), 0.0, 40.0)


## 10h: elçinin elindeki beyaz bayrak (gönder ve bez aynı yerde ve boyda; bez dalgalanır)
static func bayrak(elci: Node3D) -> bool:
	if not var_mi("heyet_bayrak"):
		return false
	var b := _dugum(elci, "heyet_bayrak", Vector3(0.70, 0.0, 0.20), malzeme("kumas"), 0.0, 90.0)      # gönderi (0,35; 0,1) yerinde, bezi geriye dalgalanır: huzurda sayebanın önünde asılı bez gibi duruyordu
	b.rotation.y = PI
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return true


## Logothetis kançılaryası: cephe, revak, koridor ve yedi oda (hub yereli)
static func kancilarya(ust: Node3D, ilk: int) -> void:
	if not var_mi("kanc_dis_k0"):
		return
	_soy(ust, ilk)
	_lamba_ayir(ust, ilk)
	var kok := _kok(ust, "BizansKancilarya", Vector3.ZERO)
	_dugum(kok, "kanc_dis_k0", Vector3.ZERO, malzeme())
	_golge(kok, "kanc_g", Vector3.ZERO)
	for ad: String in ["kanc_kor", "kanc_oda_0", "kanc_oda_1", "kanc_oda_2", "kanc_oda_3", "kanc_oda_4", "kanc_oda_5", "kanc_oda_6"]:      # koridor · batıdan doğuya yedi oda
		_ic(kok, ad)
	_dugum(kok, "kanc_alev", Vector3.ZERO, _alev(), 0.0, 40.0)
	if var_mi("kanc_gun"):
		_dugum(kok, "kanc_gun", Vector3.ZERO, _gunluk(), 0.0, 60.0)


## 23: heyetin yürüdüğü yolun halısı. m: halının ortası (y zemin)
static func hali(ust: Node3D, m: Vector3) -> bool:
	if salon_var() and var_mi("salon_hali"):        # salonun kendi halısı kapıdan kürsüye uzanır
		return true
	if not var_mi("huzur_hali"):
		return false
	_dugum(ust, "huzur_hali", m, malzeme("hali"), 0.0, 70.0)
	return true


## Kendi ortamı olan kapalı mekân (10a): kit bu ortamın pozunu kullanır
static func ic_ortam(e: Environment) -> void:
	if not var_mi("arsiv_oda"):
		return
	kip = "gunduz"
	_cevre = weakref(e)
	for ad: String in _mal:
		_yaz(_mal[ad])


## 10a arşivi (odanın yereli). yigin: masadaki dosyalar (kod tek tek gizler), resim: duvardaki belge, ust: masanın üstü (y)
static func arsiv(ust: Node3D, yigin: Array[MeshInstance3D], renkler: Array, resim: Node3D, masa: float) -> void:
	if not var_mi("arsiv_oda"):
		return
	_soy(ust, 0, [resim] + yigin)
	_lamba_ayir(ust, 0)
	var kok := _kok(ust, "BizansArsiv", Vector3.ZERO)
	_ic(kok, "arsiv_oda")
	_ic(kok, "arsiv_raf")
	_ic(kok, "arsiv_sus", "ic_sus")
	_ic(kok, "arsiv_ipek", "ic_sancak")
	_dugum(kok, "arsiv_alev", Vector3.ZERO, _alev(), 0.0, 40.0)
	if var_mi("arsiv_gun"):                                  # kafesli pencerelerin arkasındaki gün
		_dugum(kok, "arsiv_gun", Vector3.ZERO, _gunluk())
	for i in yigin.size():
		dosya(yigin[i], renkler[i], false)
		yigin[i].position.y = masa + 0.030 + i * 0.0585      # üst üste oturur
		yigin[i].rotation.y = [0.05, -0.07, 0.03, 0.10, -0.04, 0.06][i % 6]


## Tolga'nın dosyası: deri kaplı, kurdeleli defter. dik: rafta, sırtı üstte değil dışarıda
static func dosya(d: MeshInstance3D, renk: String, dik: bool) -> void:
	var ad := "arsiv_dosya_" + renk
	if not var_mi(ad):
		return
	d.mesh = load(KOK + ad + ".res")
	d.material_override = malzeme("ic")
	d.layers = IC_KATMAN
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if dik:
		d.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).scaled(Vector3(0.9, 0.9, 0.9))


## Kafesli pencerenin arkasındaki gök ışığı (saate göre)
static func _gunluk() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.albedo_color = GUNLUK.get(kip, GUNLUK["gunduz"])
	_gunler.append(weakref(g))
	return g


static func _alev() -> StandardMaterial3D:
	var a := StandardMaterial3D.new()
	a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	a.albedo_color = Color(1.0, 0.80, 0.42)
	a.emission_enabled = true
	a.emission = Color(1.0, 0.62, 0.22)
	a.emission_energy_multiplier = 2.2
	return a


## Eski parçaların görünüşünü kaldırır; gövdeleri (çarpışma), alanları, kişileri ve ışığı bırakır
static func _soy(ust: Node3D, ilk: int, koru: Array = []) -> void:
	for i in range(ust.get_child_count() - 1, ilk - 1, -1):
		var n := ust.get_child(i)
		if n is Person or n is Area3D or n is Light3D or n is Label3D or n in koru:
			continue
		if n is MeshInstance3D and n.get_child_count() == 0:
			ust.remove_child(n)
			n.queue_free()
			continue
		if n.get_script() == null:
			for g in n.find_children("*", "MeshInstance3D", true, false):
				g.get_parent().remove_child(g)
				g.queue_free()
			if n.get_child_count() == 0:
				ust.remove_child(n)
				n.queue_free()


## Döşemenin çizimini dikdörtgenin içinde keser (çarpışma aynen): kitin döşemesi derzleriyle aynı yükseklikte durur.
## govde: Props.solid'in kutusu; yalnız düz kutu ise (başka ekip değiştirdiyse dokunmaz)
static func zemin_kes(govde: Node3D, r: Rect2) -> void:
	if govde == null or not var_mi():
		return
	for g in govde.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		var b := mi.mesh as BoxMesh
		if b == null:
			continue
		var o := govde.position + mi.position
		var x0 := o.x - b.size.x * 0.5
		var x1 := o.x + b.size.x * 0.5
		var z0 := o.z - b.size.z * 0.5
		var z1 := o.z + b.size.z * 0.5
		if not Rect2(x0, z0, x1 - x0, z1 - z0).encloses(r):
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y := b.size.y * 0.5
		for q: Rect2 in [Rect2(x0, z0, x1 - x0, r.position.y - z0), Rect2(x0, r.end.y, x1 - x0, z1 - r.end.y),
				Rect2(x0, r.position.y, r.position.x - x0, r.size.y), Rect2(r.end.x, r.position.y, x1 - r.end.x, r.size.y)]:
			var k := [Vector3(q.position.x, y, q.position.y), Vector3(q.end.x, y, q.position.y), Vector3(q.end.x, y, q.end.y), Vector3(q.position.x, y, q.end.y)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.add_vertex(k[i] - Vector3(o.x, 0, o.z))
		st.generate_normals()
		mi.mesh = st.commit()
