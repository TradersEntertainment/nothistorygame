extends RefCounted
## IST3D GÜN tablosu (ŞARTNAME §4): yedi kip, tek yer. Kitin güneşi, gök ve yer ışığı buradan; bölüm yalnız kip adını (ve en çok
## güneşin yatay yönünü) verir. Tabloyu `tools/ist3d/gun_yaz.py` P5'in `gun.json`'undan yazar, elle değiştirilmez.
##
## KİŞİ satırı (P6): kişiler StandardMaterial ile boyanır ve Compatibility çizicisinde gölgeli güneşi sRGB'de, düzeltmesiz toplar.
## GUN'ün düzeltmeli değerleri kişiye verilse yüzler patlardı. Bu yüzden motorun güneşi ve ortamı BUGÜNKÜ değerinde kalır
## (ŞARTNAME §4 tablosunun güneş sütunu = bugünkü kod), kit kendi güneşini `gunes_carpan` ile bunun katı olarak hesaplar.

const GOK := "res://assets/models/g/halic/gok/"      # Haliç ekibinin göğü: bütün oyunun göğü bu olacak (GOZ_ARA11 madde 4)
## Caddenin gök payı. Akşam: gök güneşe doğru ayarlı; güneşin tersine bakan caddede tepe öğle mavisiydi, alacanın külrengi morca mavisine çekildi.
const GOK_PAY := {"gunduz": {"yumusak": 0.25}, "gunduz_duman": {"yumusak": 0.3, "kume": 1.0, "sirus": 0.6},
	"aksam": {"tepe": Vector3(0.105, 0.130, 0.255), "orta": Vector3(0.190, 0.172, 0.262), "yumusak": 0.3, "obek": 0.14, "sirus": 1.15}, "gece": {"yumusak": 0.3}}

# GUN BASI (tools/ist3d/gun_yaz.py)
const GUN := {
	"sabah": {"gunes_donus": Vector2(-14, 168), "gunes_renk": Color("ffcf98"), "gunes_enerji": 1.642, "gok_ust": Vector3(0.3302, 0.4503, 0.6604), "gok_ufuk": Vector3(0.7505, 0.6004, 0.4503), "yer_sekme": Vector3(0.3002, 0.2402, 0.1801), "yangin": Vector3(0, 0, 0),
		"poz": 0.9, "sis": 0.0035, "golge_m": 60, "islak": 0, "kisi_k": 1},
	"gunduz": {"gunes_donus": Vector2(-48, 150), "gunes_renk": Color("fff4e0"), "gunes_enerji": 2.344, "gok_ust": Vector3(0.3676, 0.4902, 0.7108), "gok_ufuk": Vector3(0.5392, 0.5637, 0.5882), "yer_sekme": Vector3(0.3676, 0.3186, 0.2451), "yangin": Vector3(0, 0, 0),
		"poz": 0.92, "sis": 0.003, "golge_m": 45, "islak": 0, "kisi_k": 1},
	"gunduz_duman": {"gunes_donus": Vector2(-46, 130), "gunes_renk": Color("ffe9cf"), "gunes_enerji": 2.46, "gok_ust": Vector3(0.5434, 0.6365, 0.7918), "gok_ufuk": Vector3(0.495, 0.585, 0.735), "yer_sekme": Vector3(0.56, 0.48, 0.37), "yangin": Vector3(0.13, 0.068, 0.026),
		"poz": 0.92, "sis": 0.0042, "golge_m": 45, "islak": 0, "kisi_k": 1, "sis_renk": Vector3(0.46, 0.41, 0.345), "sis_bas": 15, "sis_d": Vector3(370, 0.47, 0.77)},
	"ikindi": {"gunes_donus": Vector2(-16, 230), "gunes_renk": Color("ffd7a6"), "gunes_enerji": 2.171, "gok_ust": Vector3(0.342, 0.456, 0.684), "gok_ufuk": Vector3(0.7125, 0.5985, 0.456), "yer_sekme": Vector3(0.342, 0.2707, 0.1852), "yangin": Vector3(0, 0, 0),
		"poz": 0.92, "sis": 0.003, "golge_m": 60, "islak": 0, "kisi_k": 1},
	"aksam": {"gunes_donus": Vector2(-9, -95), "gunes_renk": Color("ff9a5a"), "gunes_enerji": 2.73, "gok_ust": Vector3(0.6749, 0.7592, 1.4341), "gok_ufuk": Vector3(2.0246, 1.2654, 0.928), "yer_sekme": Vector3(0.7592, 0.5062, 0.3374), "yangin": Vector3(0, 0, 0),
		"poz": 0.9, "sis": 0.0035, "golge_m": 60, "islak": 0, "kisi_k": 1},
	"gece": {"gunes_donus": Vector2(-38, -150), "gunes_renk": Color("9fb4ff"), "gunes_enerji": 0.935, "gok_ust": Vector3(0.051, 0.068, 0.1445), "gok_ufuk": Vector3(0.068, 0.085, 0.153), "yer_sekme": Vector3(0.017, 0.0204, 0.034), "yangin": Vector3(0, 0, 0),
		"poz": 1.1, "sis": 0.012, "golge_m": 22, "islak": 0, "kisi_k": 1},
	"firtina": {"gunes_donus": Vector2(-50, 150), "gunes_renk": Color("c8d0dc"), "gunes_enerji": 0.252, "gok_ust": Vector3(0.42, 0.462, 0.546), "gok_ufuk": Vector3(0.546, 0.588, 0.63), "yer_sekme": Vector3(0.168, 0.168, 0.168), "yangin": Vector3(0, 0, 0),
		"poz": 0.9, "sis": 0.012, "golge_m": 45, "islak": 0.8, "kisi_k": 1},
}
# GUN SONU

## kip: [güneş rengi, enerji, ortam rengi, ortam enerjisi, sis rengi, gök tepesi, gök ufku, yer ufku] — bugünkü kodun değerleri:
## sabah/gunduz/ikindi/fırtına ŞARTNAME §4 [K]; gunduz_duman FallenCity.mood + chapter31o; aksam/gece Night.
const KISI := {
	"sabah": [Color("ffcf98"), 1.15, Color("c8b8a8"), 0.70, Color("d0bca4"), Color("5a80b8"), Color("e8c8a0"), Color("a89878")],
	"gunduz": [Color("fff4e0"), 1.20, Color("c8ccd4"), 0.80, Color("c8d4e0"), Color("4a86c8"), Color("c8dcec"), Color("a89878")],
	"gunduz_duman": [Color("ffd8a8"), 1.15, Color("b8aca0"), 0.70, Color("8a7a6a"), Color("6a7a8c"), Color("b8a088"), Color("8a7462")],
	"ikindi": [Color("ffd7a6"), 1.10, Color("c8b8a4"), 0.72, Color("d0bca0"), Color("5a80b8"), Color("e8cca4"), Color("a89070")],
	"aksam": [Color("ff9a5a"), 1.30, Color("c8a8a0"), 0.80, Color("c89880"), Color("4a5a8a"), Color("f0a878"), Color("a07868")],
	"gece": [Color("9fb4ff"), 0.55, Color("6a7ab8"), 0.45, Color("1a2240"), Color("0b1330"), Color("2a3560"), Color("1c2238")],
	"firtina": [Color("c8d0dc"), 0.12, Color("9aa4b0"), 0.60, Color("6a7480"), Color("4a5460"), Color("7a8490"), Color("5a5c5c")],
}


static func _v(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## Kitin güneşi / motorun güneşi (doğrusal, kanal kanal)
static func gunes_carpan(kip: String) -> Vector3:
	var g: Dictionary = GUN[kip]
	var k: Array = KISI[kip]
	return _v(g["gunes_renk"]) * float(g["gunes_enerji"]) / (_v(k[0]) * float(k[1])).max(Vector3.ONE * 1e-4)


## Kit malzemelerine kipin değişkenlerini yazar
static func malzemeye(m: ShaderMaterial, kip: String, e: Environment) -> void:
	var g: Dictionary = GUN[kip]
	for ad in ["gok_ust", "gok_ufuk", "yer_sekme", "yangin", "islak"]:
		m.set_shader_parameter(ad, g[ad])
	m.set_shader_parameter("poz", e.tonemap_exposure if e != null else float(g["poz"]))
	m.set_shader_parameter("son", 1.0 if e == null or e.glow_enabled or e.adjustment_enabled else 0.0)
	m.set_shader_parameter("gunes_carpan", gunes_carpan(kip))


## Bölümün ortamını ve güneşini kipe getirir. gok: gök ve sis renkleri de yazılsın mı (31o'nun kendi gündüzünde hayır: aynısı kuruludur)
static func ortama(kip: String, we: WorldEnvironment, gunes: DirectionalLight3D, gok := true) -> void:
	var g: Dictionary = GUN[kip]
	var k: Array = KISI[kip]
	if we != null and we.environment != null:
		var e := we.environment
		e.set_meta("kendi_tonu", true)                                     # Look.apply_env (kalite değişince yeniden koşar) pozu, sisi ve ortamı ezmesin
		e.tonemap_exposure = g["poz"]
		if g.has("sis_bas"):                                               # KARAR 3: yakında pus yok; kit de kişi de aynı ortam sisinden geçer
			var d: Vector3 = g["sis_d"]                                    # gun_yaz.py uydurur: son (m), eğri, en çok
			e.fog_mode = Environment.FOG_MODE_DEPTH
			e.fog_depth_begin = g["sis_bas"]
			e.fog_depth_end = d.x
			e.fog_depth_curve = d.y
			e.fog_density = d.z
		else:
			e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			e.fog_density = g["sis"]
		e.ambient_light_color = k[2]
		e.ambient_light_energy = k[3]
		if gok:
			e.fog_light_color = k[4]
		if g.has("sis_renk"):
			var r: Variant = g["sis_renk"]
			e.fog_light_color = r if r is Color else Color(r.x, r.y, r.z).linear_to_srgb()
		if gok:
			var sm := e.sky.sky_material as ProceduralSkyMaterial if e.sky != null else null
			if sm != null:
				sm.sky_top_color = k[5]
				sm.sky_horizon_color = k[6]
				sm.ground_horizon_color = k[7]
				if kip == "gece":
					sm.ground_bottom_color = Color("0a0d18")
		if kip == "gece":
			e.fog_sky_affect = 0.0
		if ResourceLoader.exists(GOK + "ist_gok.gdshader"):                 # P8 → Haliç göğü. Renkleri kendi gun.json'undan: kitin GUN satırı duvar için
			var Gok: GDScript = load(GOK + "ist_gok.gd")
			Gok.yol = GOK                                               # KARAR 3'te büyütüldü, gökte patlardı. Ortam ışığı renkten geliyor (Night): gök değişince kişiler değişmez
			var gm: ShaderMaterial = Gok.kur(e, kip, gunes)
			if kip == "firtina":
				load("res://scripts/level/gok.gd").dikissiz(gm.shader)
			for ad: String in GOK_PAY.get(kip, {}):
				gm.set_shader_parameter(ad, GOK_PAY[kip][ad])
	if gunes != null:
		gunes.light_color = k[0]
		gunes.light_energy = k[1]
		gunes.rotation_degrees = Vector3((g["gunes_donus"] as Vector2).x, (g["gunes_donus"] as Vector2).y, 0.0)
		gunes.directional_shadow_max_distance = g["golge_m"]
		gunes.shadow_bias = 0.10
		gunes.shadow_normal_bias = 3.0
		gunes.shadow_blur = 2.0
		# Yakın basamak bütün caddeyi örter ve basamaklar karışır: saçak gölgesi basamağın sınırında dik çizgiyle kesiliyordu (alçak güneşte)
		gunes.directional_shadow_blend_splits = true
		gunes.directional_shadow_split_1 = minf(0.3, 8.0 / float(g["golge_m"]))      # yakın dilim ≤ 8 m: 13,5 m iken gölge kenarı taşta basamaklıydı (GOZ_ARA11)
		# Gece sokağı boydan boya kesen dik kenar evin ay gölgesiydi: yarı saydam, iki kat iri haritayla yumuşak
		gunes.shadow_opacity = 0.7 if kip == "gece" else 1.0
		var boy := int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"))
		var bit16: bool = ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/16_bits")
		RenderingServer.directional_shadow_atlas_set_size(mini(boy, 1024) if kip == "gece" else boy, bit16)
		# ayar bütün oyunun: gece kuran sahne kapanınca proje değeri geri yazılır (sonraki bölümün gölgesi kaba kalıyordu)
		if kip == "gece" and boy > 1024 and not gunes.has_meta("golge_geri"):
			gunes.set_meta("golge_geri", true)
			gunes.tree_exited.connect(func() -> void: RenderingServer.directional_shadow_atlas_set_size(boy, bit16))
