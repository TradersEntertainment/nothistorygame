class_name IstGok
extends RefCounted
## IST3D P8 — gök ve su, saat kipine göre. Kipler: SARTNAME §4 GUN tablosu (sabah, gunduz, duman, ikindi, aksam, gece, firtina).
##   IstGok.kur(env, "gunduz", gunes)      ortamın göğünü kurar (sis, ton, ortam enerjisi ayarlarına dokunmaz)
##   IstGok.su(malzeme, "gunduz")          water.gdshader malzemesine aynı saatin renklerini yazar
## Bulut kayması global shader uniform ile yürür: radiance küpü süreç başına bir kez kurulur, her karede değil.

const YOL := "res://assets/shaders/"          # dosyalar başka yerdeyse IstGok.yol = "res://…/" yazın
const ZAMAN := &"ist_gok_zaman"
static var yol := ""
static var _bagli := false
static var _onbellek := {}

# Bütün renkler GUN satırından türer (SARTNAME §4; duvarlarla aynı kaynak). Burada yalnız biçim sayıları var, renk yok:
# hale güneş çevresi, ates ufuktaki sıcak kuşak, kume/sirus/obek/tavan bulut örtüsü, pus_boy ufuk pusunun inceliği, kayma şeridin başlangıç yönü, isik bulutun güneş payı
const BICIM := {
	"sabah": {"hale": .55, "ates": .50, "kume": .85, "sirus": .48, "obek": .45, "pus_boy": 9.0, "kayma": 0.9800},
	"gunduz": {"hale": .38, "ufuk_isi": .42, "tepe_k": .90, "doygun": 1.42, "kume": 1.0, "isik": .45, "golge_k": 1.12, "golge_mavi": 1.6, "sirus": .52, "obek": .12, "pus_boy": 10.0, "pus_mavi": .85, "kayma": 0.3180},
	"gunduz_duman": {"hale": .55, "ates": .20, "kume": .55, "sirus": .35, "pus_boy": 5.0, "kayma": 0.0000},
	"ikindi": {"hale": .55, "ates": .40, "kume": 1.0, "sirus": .50, "obek": .30, "pus_boy": 10.0, "kayma": 0.5625},
	"aksam": {"hale": 1.2, "ates": .80, "kume": .95, "sirus": .80, "obek": .75, "pus_boy": 7.0, "kayma": 0.4375},
	"gece": {"hale": .42, "tepe_k": .28, "kume": .75, "sirus": .60, "yildiz": 1.0, "obek": .26, "pus_boy": 9.0, "kayma": 0.8750, "isik": .13},
	"firtina": {"golge_k": .62, "tavan": 1.0, "isik": .47, "pus_boy": 9.0},
}
const SU := {
	"gunduz": {"tepe_boy": .52, "gok_dik": 6.2, "gunes_yolu": .55, "glint": 1.5, "leke_guc": .35, "alan_guc": .60}, "ikindi": {"gok_dik": 3.4, "leke_guc": .5}, "sabah": {"gok_dik": 3.0, "leke_guc": .5}, "aksam": {"leke_guc": .55}, "gunduz_duman": {"leke_guc": .5}, "duman": {"leke_guc": .5},   # yalnız sayılar; suyun kendi rengi bütün saatlerde aynıdır, ışığı GUN satırı verir
	"gece": {"gunes_yolu": .8, "glint": .5, "govde_isik": .60, "alan_guc": .70, "yol_orta": 1.9, "yol_yakin": .62},
	"firtina": {"firtina": 1.0, "dalga_olcek": 2.6, "dalgacik": 1.25, "gunes_yolu": .6, "glint": .0},
}
# Ortam küpü çarpanı: gri kartla (deneme/gri.gd, 26 yön) bugünkü gökle eşitlendi; ekrandaki göğü değiştirmez. Gök renkleri değişirse yeniden ölçülmeli.
const ORTAM := {"sabah": Vector3(1.050, 1.050, 1.050), "gunduz": Vector3(0.650, 0.874, 1.246), "duman": Vector3(0.970, 0.970, 0.970), "ikindi": Vector3(1.010, 1.010, 1.010), "aksam": Vector3(1.398, 1.398, 1.398), "gece": Vector3(0.45, 0.47, 0.66), "firtina": Vector3(2.198, 2.198, 2.198)}
const BULUT_YANSIMA := "M3kMACtjCQAbGAIANgkBADUFBgEtAxACGgMJATEQBwAuJhYBDCgnAgEdIQEHBQQAGQMBAA0UDwEFLjMCFjQvAg0iFwEBBQMADQoAADU4AwA+bg0AQpAVAVlWEQEoMDUDBzZJBA0pIgEsDwYAXg4EAToJFgQKAhUEAAkOAQAePAMAIEEEAB8tAgAOEAEDFAMADScEAAohBwACNSQBBUg5AhxAIgE2NhABakgHAFU8EwJFLRYDOxYIASoSHAEtHzwDJRsuAiIPEAErEwIAKRcCACAoCAAaOg4ABRkGAAIDBQEXDBoDLhElBRQEDwIVAQEAIgQAACUjBgA0aBYBMGkTAQ=="     # bulut.py yazar: şeridin 64 yön × 4 yükseklik örtüsü
const SIG := Color("2b706c"); const DERIN := Color("0c3943")      # Haliç suyunun kendi rengi
static var son := 1.0      # KARAR 2: oyunda (glow ya da adjustment açık) 1, düz Environment'ta 0; kur() ortamdan okur
static var tablo := {}                        # P5'in gun.json'u; boşsa yol + "gun.json" okunur


static func satir(kip: String) -> Dictionary:
	if tablo.is_empty():
		tablo = JSON.parse_string(FileAccess.get_file_as_string((yol if yol != "" else YOL) + "gun.json"))
	return tablo.get("gunduz_duman" if kip == "duman" else kip, tablo["gunduz"])


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## GUN satırından göğün ve suyun renkleri (doğrusal)
static func renk(kip: String) -> Dictionary:
	var s := satir(kip)
	var ust := _v(s["gok_ust"]); var ufk := _v(s["gok_ufuk"]); var yer := _v(s["yer_sekme"])
	var gc := Color(str(s["gunes_renk"])).srgb_to_linear()
	var gun := Vector3(gc.r, gc.g, gc.b) * float(s["gunes_enerji"])
	var b: Dictionary = BICIM.get("gunduz_duman" if kip == "duman" else kip, BICIM["gunduz"])
	var isik := gun * float(b.get("isik", .47)) + ust * .55
	var golge := ufk.lerp(ust, .6) * .85
	# gok_ust bulutlarla birlikte ortalamadır: açık göğün rengi, bulutun payı ortalamadan çıkarılarak bulunur
	var pay := .26 * float(b.get("kume", 0.0))
	var tepe := ((ust - (isik * .7 + golge * .3) * pay) / (1.0 - pay)).max(ust * .22)
	tepe *= .78 * float(b.get("tepe_k", 1.0))      # gözle görülen açık gök: ortam payının bir kısmı güneş çevresi ve bulut kenarından gelir
	tepe = (Vector3.ONE * tepe.dot(Vector3(.30, .55, .15))).lerp(tepe, float(b.get("doygun", 1.0))).max(Vector3.ZERO)      # açık günde tepe mavisi doygun, parlaklığı aynı
	tepe *= Vector3(.88, 1.05, .97)       # bütün saatlerde aynı küçük kayma: süzgeçten (Filmic + renk düzeltmesi) sonra mor değil mavi
	ufk *= Vector3(.97, 1.02, .98)
	var o := {"tepe": tepe, "ufuk": ufk * .50 + tepe * .36, "orta": ufk * .22 + tepe * .84, "pus": (ufk * .74 + gun * .03).lerp(ust * Vector3(.92, 1.06, 1.04), float(b.get("pus_mavi", 0.0))), "yer": yer.lerp(ufk, .4)}
	o["isik_renk"] = isik
	o["golge_renk"] = golge * float(b.get("golge_k", 1.0)) * Vector3.ONE.lerp(Vector3(.84, .98, 1.14), float(b.get("golge_mavi", 0.0)))      # gündüz bulut gölgesi göğün mavisini taşır
	o["alt_renk"] = yer * 1.15 + ufk * .1
	o["hale_renk"] = gun / maxf(gun.x, maxf(gun.y, gun.z))
	o["gun"] = gun
	o["dolayli"] = ufk.lerp(ust, .25) * .5 + yer * .5
	return o


## Uzak siluetler için önerilen sis rengi (sRGB): ufuk pusu, bulut gölgesinin serinliğiyle; akşam tepeler çamur değil mor katman olur
static func sis_renk(kip: String, ca := .5) -> Color:
	var r := renk(kip); var isi := float((BICIM.get("gunduz_duman" if kip == "duman" else kip, BICIM["gunduz"]) as Dictionary).get("ufuk_isi", 0.0))
	if isi > 0.0:      # göğün ufuktaki aydınlık kuşağıyla aynı renk (ist_gok.gdshader, ufuk_isi satırı; yana bakış): pus gökten ayrı bir bant olmaz
		var p: Vector3 = r["pus"]; r["pus"] = p.lerp(Vector3(.86, 1.0, 1.16).lerp((r["hale_renk"] as Vector3) * Vector3(1.03, 1.0, .94), .12 + .55 * ca * ca) * (p.dot(Vector3(.3, .5, .2)) * (1.66 + .55 * ca * ca)), isi * .85)
	return _srgb((r["pus"] as Vector3).lerp(r["golge_renk"], .45 if kip in ["aksam", "ikindi", "sabah"] else .15) * (Vector3(.58, .62, .69) if kip == "firtina" else Vector3.ONE * (.72 if kip == "gece" else 1.0)))      # gece ve fırtınada tepeler gökten koyu kalır


static func _srgb(v: Vector3) -> Color:
	return Color(v.x, v.y, v.z).linear_to_srgb()


static func _dosya(ad: String) -> Resource:
	if not _onbellek.has(ad):
		_onbellek[ad] = load((yol if yol != "" else YOL) + ad)
	return _onbellek[ad]


static func kur(env: Environment, kip: String, gunes: DirectionalLight3D) -> ShaderMaterial:
	if not _bagli:
		_bagli = true
		if not ProjectSettings.has_setting("shader_globals/" + ZAMAN):
			RenderingServer.global_shader_parameter_add(ZAMAN, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
		(Engine.get_main_loop() as SceneTree).process_frame.connect(func() -> void: RenderingServer.global_shader_parameter_set(ZAMAN, Time.get_ticks_msec() * 0.001))
	var r := renk(kip)
	var k: Dictionary = BICIM.get("gunduz_duman" if kip == "duman" else kip, BICIM["gunduz"])
	var m := ShaderMaterial.new()
	m.shader = _dosya("ist_gok.gdshader")
	m.set_shader_parameter("bulut", _dosya("gok_bulut.png"))
	m.set_shader_parameter("bulut_yan", _dosya("gok_bulut_yan.png"))
	m.set_shader_parameter("tul", _dosya("gok_tul.png"))
	if kip == "firtina": m.set_shader_parameter("bulut_f", _dosya("gok_firtina.png"))
	for a: String in ["tepe", "orta", "ufuk", "pus", "yer", "isik_renk", "golge_renk", "alt_renk", "hale_renk"]:
		m.set_shader_parameter(a, r[a])
	for a: Array in [["hale", "hale"], ["ufuk_ates", "ates"], ["ufuk_isi", "ufuk_isi"], ["kume", "kume"], ["sirus", "sirus"], ["obek", "obek"], ["tavan", "tavan"], ["yildiz", "yildiz"], ["pus_boy", "pus_boy"], ["yon_kayma", "kayma"]]:
		m.set_shader_parameter(a[0], float(k.get(a[1], 0.0)))
	m.set_shader_parameter("ortam_carpan", ORTAM.get("duman" if kip == "gunduz_duman" else kip, Vector3.ONE))
	var s := Sky.new()
	s.sky_material = m
	s.process_mode = Sky.PROCESS_MODE_QUALITY       # küp bir kez, tek karede süzülür
	s.radiance_size = Sky.RADIANCE_SIZE_256
	son = 1.0 if env.glow_enabled or env.adjustment_enabled else 0.0
	env.background_mode = Environment.BG_SKY
	env.sky = s
	if gunes:
		gunes.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	return m


static func _yansima() -> PackedVector4Array:
	var b := Marshalls.base64_to_raw(BULUT_YANSIMA); var o := PackedVector4Array()
	for i in 64: o.append(Vector4(b[i * 4], b[i * 4 + 1], b[i * 4 + 2], b[i * 4 + 3]) / 255.0)
	return o


## water.gdshader malzemesine aynı saatin göğünü ve ışığını yazar
static func su(m: ShaderMaterial, kip: String, gunes: DirectionalLight3D = null) -> void:
	var r := renk(kip); var s := satir(kip)
	m.set_shader_parameter("gun_isik", 1.0)
	m.set_shader_parameter("gunes_golgeli", 1.0)      # KARAR 1: gölgeli güneş doğrusal toplanır; güneşin gölgesi kapalıysa 0 yapılmalı
	m.set_shader_parameter("poz", s["poz"])
	m.set_shader_parameter("son", son)
	m.set_shader_parameter("gok_ust", _v(s["gok_ust"]))
	m.set_shader_parameter("gok_ufuk", _v(s["gok_ufuk"]))
	m.set_shader_parameter("shallow_color", SIG)
	m.set_shader_parameter("deep_color", DERIN)
	m.set_shader_parameter("sky_tint", _srgb((r["ufuk"] as Vector3).lerp(r["pus"], .22 if kip == "gunduz" else .5)))
	var b: Dictionary = BICIM.get("gunduz_duman" if kip == "duman" else kip, BICIM["gunduz"])
	var y := Vector3(0, 0, 1).rotated(Vector3.RIGHT, deg_to_rad(s["gunes_donus"][0])).rotated(Vector3.UP, deg_to_rad(s["gunes_donus"][1]))
	if gunes: y = gunes.global_basis.z
	m.set_shader_parameter("gunes_yon", Vector2(y.x, y.z).normalized())
	# uzak kıyının yansıması: bakana dönük yamaç güneş alıyorsa açık, güneş arkadaysa koyu; araya hava girer
	m.set_shader_parameter("tepe_yansima", _srgb((((r["dolayli"] as Vector3) * 1.4 + (r["gun"] as Vector3) * (.62 * maxf(y.z, 0.0) + .40 * y.y)) * (Vector3(.135, .140, .066) if kip != "gunduz" else Vector3(.118, .140, .034))).lerp((r["pus"] as Vector3).lerp(r["golge_renk"], .45 if kip in ["aksam", "ikindi", "sabah"] else .15), .12 if kip == "gunduz" else (.14 if kip in ["aksam", "sabah"] else .34))))
	m.set_shader_parameter("ates_renk", r["hale_renk"])
	m.set_shader_parameter("ates", b.get("ates", 0.0))
	m.set_shader_parameter("bulut_yansima", _yansima())
	m.set_shader_parameter("bulut_renk", (r["isik_renk"] as Vector3) * .62 + (r["golge_renk"] as Vector3) * .40)
	m.set_shader_parameter("bulut_guc", (0.0 if kip == "firtina" else float(b.get("kume", 0.0)) * (.42 if kip == "gunduz" else .50)))
	m.set_shader_parameter("bulut_kayma", b.get("kayma", 0.0))
	var t := (r["tepe"] as Vector3).lerp(r["isik_renk"] if kip != "firtina" else r["golge_renk"], .05 if kip == "gunduz" else .16)
	var c := _srgb(t); c.a = 1.0
	m.set_shader_parameter("gok_tepe", c)
	m.set_shader_parameter("kiyi_yansima", _srgb(((r["dolayli"] as Vector3) + (r["gun"] as Vector3) * .22) * Vector3(.30, .27, .20)))
	for a: String in ["firtina", "dalga_olcek", "dalgacik", "gunes_yolu", "glint", "govde_isik", "gok_dik", "tepe_boy", "leke_guc", "alan_guc", "yol_orta", "yol_yakin"]:
		m.set_shader_parameter(a, SU.get(kip, {}).get(a, null))

## Sudaki ayakları, tekneleri ve iskele tablasını suya bildirir: yansımaları ve temas halkaları bunlardan hesaplanır.
## ayaklar: Vector4(x, z, yarıçap, su üstündeki boy). cisimler: [Vector3 yer (y: altının sudan yüksekliği; tekne 0), rotation.y, yarı en, yarı boy, üst kenar, çektiği su]
## En yakın 24 ayak ve 8 cisim yeter; tekne gezerse her karede yeniden çağrılabilir (yalnız uniform yazar).
static func cisimler(m: ShaderMaterial, ayaklar: PackedVector4Array, cisim_listesi: Array = []) -> void:
	var a := ayaklar.slice(0, 24); m.set_shader_parameter("engel_say", a.size()); a.resize(24); m.set_shader_parameter("engel", a)
	var c := PackedVector4Array(); var b := PackedVector4Array()
	for q: Array in cisim_listesi.slice(0, 8): c.append(Vector4(q[0].x, q[0].z, q[1], q[0].y)); b.append(Vector4(q[2], q[3], q[4], q[5]))
	m.set_shader_parameter("cisim_say", c.size()); c.resize(8); b.resize(8); m.set_shader_parameter("cisim", c); m.set_shader_parameter("cisim_boy", b)
