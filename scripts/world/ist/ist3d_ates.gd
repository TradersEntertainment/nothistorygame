extends RefCounted
## IST3D ateşi ve dumanı (P6). Tablo ve doku P5'in: assets/ist3d/duman.json (türler: ates, kivilcim, ocak_dumani, tutme, sutun, uzak; gün
## satırları), doku/{alev,puf_a,puf_b}.png. Yerler oyunun: FallenCity'nin bugünkü ateşleri (cadde) ve tüten yanık evleri; `tutme` P5'in yanık
## izlerinin üstünde. Bölgenin bütün dumanı, kıvılcımı ve alevi TEK çizim: çoklu ağın örnekleri doğum yerini, hızı, ömrü taşır, hareketi
## ist3d_ates.gdshader hesaplar (önce her sütun ayrı CPUParticles3D idi: 11 çizim). Saydam sıra: uzaktaki ateşin dumanı önce, alevler ve
## kıvılcımlar en son; kamera yer değiştirip sıra bozulunca (ist3d_ates_sira.gd, saniyede 4) örnekler yeniden dizilir.

const KOK := "res://assets/ist3d/"
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const Sira := preload("res://scripts/world/ist/ist3d_ates_sira.gd")
const SATIR := ["ocak_dumani", "sutun", "tutme", "kivilcim"]            # yaşam eğrisi dokusunun satırları
static var _tablo := {}
static var _mal: ShaderMaterial
static var _lamba: Array = []            # canlı ateş lambaları (saat değişince enerjileri değişir)
static var _kip := "gunduz_duman"
static var _gece_esya: Array = []        # yalnız akşam ve gece duran düğümler (sağ öndeki evin duvar meşalesi: tools/ist3d/mesale.py)
## Ateş başına duman: [ömür, hız, duvardan uzaklaşma, caddeye boyuna yatma, puf boyu] çarpanı. Boylar ayrı, rüzgâr tek (sancakların yönü, −x).
const OCAK_CESIT := [[1.0, 1.0, 1.0, 1.0, 1.0], [0.72, 0.78, 0.8, 0.5, 0.86], [1.25, 1.12, 1.3, 1.7, 1.1], [0.88, 0.92, 0.9, 0.8, 0.95]]
## Meşalelerin alevi ve duvardan dışarı yönü (gövdesi tools/ist3d/mesale.py; ikisi kulelerin yüzünde, biri sağ öndeki evin duvarında): yalnız akşam ve gece
const MESALE := [[Vector3(3.84, 2.71, -4.79), Vector3(0, 0, -1)], [Vector3(-3.84, 2.71, -4.79), Vector3(0, 0, -1)], [Vector3(-3.948, 2.56, -24.45), Vector3(1, 0, 0)]]
## Meşale alevinin levhaları: [yer, boy, kare evresi]. Yerdekinin üç levhası tek bükülmüş şerit gibi okunuyordu (ara 12a): beş levha üst üste, daha kısa ve dolgun
const MESALE_ALEV := [[Vector3(0, 0, 0), 0.82, 0.0], [Vector3(0.06, 0, 0.04), 0.68, 2.7], [Vector3(-0.06, 0, 0.03), 0.70, 5.1], [Vector3(0.03, 0, -0.06), 0.58, 3.9], [Vector3(-0.04, 0, 0.06), 0.50, 1.4]]
## Dumanın gölgede kalan yanına gök payı: gece sütun yıldızlı göğün önünde hacimsiz kara delik gibi duruyordu (ara 12a)
const DUMAN_GOK := {"gece": 0.40, "gunduz_duman": 0.16, "gunduz": 0.16, "aksam": 0.12}
## Dumanın örtmesi: gece taş kulenin önünde kara oyuk, gündüz katı pamuk okunuyordu (tur U, iki göz)
const DUMAN_ORT := {"gece": 0.62, "aksam": 0.86}
## Taşınan ateş (ATILIM_P6 md. 2): fallen_city.gd'nin (−3,7; −27) ateşi güneşli duvarın önünde kayboluyordu, yalnız çizimi karşı evin gölgeli dibine geçer.
## İs ağı, duvar isi ve odun aynı ötelemeyle tools/ist3d/ates_yeri.py'de. [eski x,z → yeni x,z, lambanın gündüz payı, lamba yüksekliği, lambanın caddeye payı m]
const YER := [[Vector2(-3.7, -27.0), Vector2(3.5, -24.7), 3.4, 0.60, -1.05]]
## Kapının dışındaki çadırların (tools/ist3d/varis.py) ocağından ince duman: [yer, ölçek, OCAK_CESIT satırı gibi çarpanlar]
const DIS_OCAK := [Vector3(1.9, -3.2, 95.0), 1.7, [1.5, 1.25, 1.0, 0.6, 0.62]]
const ALEV_EN := 1.45              # levhanın en çarpanı: gövde dolgun
## P5 tablosunun üstüne P6 ayarı (ara 8 kör turu: "duman alevden kopuk, havada asılı"). Duman alevin ucunda belirir (alev ≈ 0,85 m; eskiden
## orada örtme %10–17, asıl kütle 1,4 m'deydi), dipte dar ve ateşin rengini taşır, yukarıda saydamlaşır.
const AYAR := {"ocak_dumani": {
	"alfa": [[0, 0], [0.02, 0.10], [0.05, 0.30], [0.11, 0.36], [0.22, 0.28], [0.34, 0.16], [0.5, 0.065], [0.68, 0.018], [1, 0]],      # yukarısı cephede pembe tül gibi asılı kalıyordu (ara 11)
	"scale_curve": [[0, 0.24], [0.05, 0.36], [0.12, 0.56], [0.22, 0.88], [0.36, 1.16], [0.6, 1.6], [1, 2.2]],
	"koyuluk": [[0, 0.34], [0.1, 0.27], [0.35, 0.31], [1, 0.52]],
	"yangin_payi": [[0, 1.0], [0.05, 0.66], [0.11, 0.38], [0.2, 0.20], [0.34, 0.08], [0.5, 0], [1, 0]]},
	"sutun": {"yangin_payi": [[0, 0.85], [0.07, 0.40], [0.16, 0.16], [0.30, 0.05], [0.44, 0], [1, 0]]},      # gece dumanın altını yangın aydınlatır (ara 10, 11); gündüz payı gölgelendiricide ateş gücüyle kısılır
	"kivilcim": {"renk_ucu": [[0, [2.6, 0.95, 0.20, 1]], [0.6, [1.9, 0.50, 0.07, 1]], [1, [0.5, 0.07, 0.01, 0]]]}}      # 6/2,6 ekranda sarı-yeşil noktaya kırpılıyordu


static func tablo() -> Dictionary:
	if _tablo.is_empty() and FileAccess.file_exists(KOK + "duman.json"):
		_tablo = JSON.parse_string(FileAccess.get_file_as_string(KOK + "duman.json"))
		for t: String in AYAR:
			(_tablo["tur"][t] as Dictionary).merge(AYAR[t], true)
	return _tablo


static func _deger(e: Array, t: float) -> float:
	for i in e.size() - 1:
		if t <= float(e[i + 1][0]):
			return lerpf(e[i][1], e[i + 1][1], (t - float(e[i][0])) / maxf(float(e[i + 1][0]) - float(e[i][0]), 1e-5))
	return e[-1][1]


static func _malzeme() -> ShaderMaterial:
	if _mal == null:
		_mal = ShaderMaterial.new()
		_mal.resource_name = "ist3d_ates"
		_mal.shader = load("res://scripts/world/ist/ist3d_ates.gdshader")
		for k: String in ["alev", "puf_a", "puf_b"]:
			_mal.set_shader_parameter(k, load(KOK + "doku/" + k + ".png"))
		var im := Image.create_empty(64, SATIR.size(), false, Image.FORMAT_RGBAF)
		var ayar := PackedVector4Array()
		for s in SATIR.size():
			var T: Dictionary = tablo()["tur"][SATIR[s]]
			var h: Array = T["initial_velocity"]
			ayar.append(Vector4((float(h[1]) - float(h[0])) / (float(h[1]) + float(h[0])), deg_to_rad(float(T.get("angle", [0, 0])[1])), deg_to_rad(float(T.get("angular_velocity", [0, 0])[1])), 0))
			for i in 64:
				var t := i / 63.0
				if T["doku"] == null:
					var k := func(n: int) -> float: return _deger((T["renk_ucu"] as Array).map(func(e): return [e[0], e[1][n]]), t)
					im.set_pixel(i, s, Color(k.call(0), k.call(1), k.call(2), k.call(3)))
				else:
					im.set_pixel(i, s, Color(_deger(T["scale_curve"], t), _deger(T["koyuluk"], t), _deger(T["yangin_payi"], t), _deger(T["alfa"], t)))
		_mal.set_shader_parameter("egri", ImageTexture.create_from_image(im))
		_mal.set_shader_parameter("ayar", ayar)
		_mal.set_shader_parameter("en_boy", tablo()["tur"]["ates"]["en_boy"])
		_mal.set_shader_parameter("dip", tablo()["tur"]["ates"]["dip_gomme"])
	return _mal


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func saat(kip: String) -> void:
	_kip = kip
	if tablo().is_empty():
		return
	var g: Dictionary = _tablo["gun"][kip]
	var ik := _v(g["isik"])
	var gri := ik.dot(Vector3(0.2126, 0.7152, 0.0722))                     # güneşin sıcağı ince dumanda pembe okunuyordu: rengin yarısı griye
	_malzeme().set_shader_parameter("isik", ik.lerp(Vector3.ONE * gri, 0.5))
	_malzeme().set_shader_parameter("golge", _v(g["golge"]).lerp(ik, float(DUMAN_GOK.get(kip, 0.0))))
	_malzeme().set_shader_parameter("ort", float(DUMAN_ORT.get(kip, 0.92)))
	_malzeme().set_shader_parameter("alev_kat", g["alev_kat"])
	_malzeme().set_shader_parameter("ates_guc", maxf(float(g["isik_enerji"]) - 0.5, 0.0) / 2.1)      # gündüz ≈ 0,1 · akşam ≈ 0,5 · gece 1
	var d: Vector2 = Gun.GUN[kip]["gunes_donus"]
	_malzeme().set_shader_parameter("gunes_yon", Basis.from_euler(Vector3(deg_to_rad(d.x), deg_to_rad(d.y), 0.0)) * Vector3(0, 0, 1))
	_lamba = _lamba.filter(func(l): return is_instance_valid(l))
	for e: Variant in _gece_esya:
		if is_instance_valid(e):
			(e as Node3D).visible = float(g["isik_enerji"]) > 1.0
	for l: OmniLight3D in _lamba:
		l.light_energy = g["isik_enerji"] * float(l.get_meta("pay", 1.0)) * _kat(l, float(g["isik_enerji"]))
		if not l.has_meta("pay"):                                          # karanlıkta ateş üst kata da yetişir: gece ışığın yeri 0,8 m yukarıda, menzili +0,9 m (gündüz tablodaki). Daha geniş menzil karşı duvarı pembeye boyuyordu
			var gc := clampf((float(g["isik_enerji"]) - 0.5) / 2.1, 0.0, 1.0)
			l.omni_range = float(_tablo["tur"]["ates"]["isik"]["menzil"]) + 0.9 * gc
			l.position.y = float(l.get_meta("yer_y", l.position.y)) + 0.8 * gc
			var x0 := float(l.get_meta("yer_x", l.position.x))                  # duvara 80 cm'lik lamba cepheyi doygun turuncu levhaya çeviriyordu (ara 12b): gece ışığın yeri caddeye kayar, rengi solar
			l.position.x = x0 - signf(x0) * (0.55 if float(l.get_meta("kat", 1.0)) == 1.0 else 0.0) * gc
			l.light_color = Color(String(_tablo["tur"]["ates"]["isik"]["renk"])).lerp(Color("ffb27a"), 0.4 * gc)
		if l.has_meta("pay"):
			l.visible = float(g["isik_enerji"]) > 1.0


## Gölgeye taşınan ateşin lambası gündüz 3,4 kat, duvardan 1 m açıkta (yakınken cephe baştan başa turuncuya boyanıyordu) (döşeme 1 m ≥ 1,8 · 2 m ≥ 1,4 · 4 m ≤ 1,2); gece öbür ateşlerle bir
static func _kat(l: Node3D, enerji: float) -> float:
	return lerpf(float(l.get_meta("kat", 1.0)), 1.0, clampf((enerji - 0.5) / 2.1, 0.0, 1.0))


static func _isaret(n: Node3D) -> void:
	n.set_meta("ist3d", "ates")
	n.set_meta("no_bake", true)
	n.set_meta("birlik_yok", true)
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bölgenin bütün ateşleri. eski: FallenCity.fires (kok'un çerçevesine çevrilmiş yerler)
static func kur(kok: Node3D, eski: Array[Vector3]) -> void:
	_gece_esya = kok.find_children("mesale_ev*", "Node3D", false, false)
	for e: Node3D in _gece_esya:
		e.visible = float(tablo()["gun"][_kip]["isik_enerji"]) > 1.0
	var no := 0
	var ates := 0
	var duman: Array = []                                              # [[yer, PackedFloat32Array], …]: sütun başına bir öbek
	var ust: Array = []                                                # alevler ve kıvılcımlar
	var kutu := AABB()
	for y in eski:
		no += 1
		if y.y < 1.0:
			var p := Vector3(y.x, 0.16, y.z)
			var tasi: Array = []
			for q: Array in YER:
				if Vector2(y.x, y.z).distance_to(q[0]) < 0.3:
					tasi = q
					p = Vector3(q[1].x, 0.16, q[1].y)
			var o := 0.95 + 0.05 * (no % 3)
			ust.append([p, _hale(p + Vector3(0, 0.45, 0), 2.3) + _alev(p, o, no) + _puf("kivilcim", p, o, no)])
			duman.append([p, _puf("ocak_dumani", p, o, no, OCAK_CESIT[ates % OCAK_CESIT.size()])])
			_isik(kok, p, ates, 1.0, tasi)
			ates += 1
		else:                                                              # çatısız yanık evin içinden yükselen sütun
			duman.append([Vector3(y.x, 0.0, y.z), _puf("sutun", Vector3(y.x, 0.0, y.z), 0.9, no)])
	# P5 tablosunun `tutme` yerleri (yol ortasındaki yanık izleri) çizilmez: ateşi olmayan yerden çıkan küçük puflar kaynaksız okunuyordu (ara 12a, 1_ana)
	if duman.is_empty() and ust.is_empty():
		return
	no += 1
	duman.append([DIS_OCAK[0], _puf("ocak_dumani", DIS_OCAK[0], DIS_OCAK[1], no, DIS_OCAK[2])])
	for m: Array in MESALE:
		no += 1
		ust.append([m[0], _hale(m[0] + Vector3(0, 0.25, 0), 1.7) + _alev(m[0], 1.0, no, 1.0)])
		_isik(kok, m[0], ates, 0.62, [], m[1])
		ates += 1
	for q: Array in duman + ust:
		kutu = AABB(q[0], Vector3.ZERO) if kutu.size == Vector3.ZERO and kutu.position == Vector3.ZERO else kutu.expand(q[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var ag := QuadMesh.new()
	ag.size = Vector2.ONE
	mm.mesh = ag
	var a: MultiMeshInstance3D = Sira.new()
	a.name = "Ist3dAtes"
	a.multimesh = mm
	a.material_override = _malzeme()
	a.custom_aabb = kutu.grow(9.0).merge(AABB(kutu.position + Vector3(-14, 0, -6), kutu.size + Vector3(18, 34, 12)))      # sütun ≈ 28 m yükselir, rüzgârla −x'e yatar
	a.set("duman", duman)
	a.set("ust", ust)
	_isaret(a)
	kok.add_child(a)
	a.call("diz", Vector3.ZERO, true)


static func _isik(kok: Node3D, yer: Vector3, no: int, pay := 1.0, tasi: Array = [], yon := Vector3.ZERO) -> void:
	var I: Dictionary = tablo()["tur"]["ates"]["isik"]
	var l := OmniLight3D.new()
	l.name = "Ist3dAtesIsigi%d" % no
	l.light_color = Color(String(I["renk"]))
	l.light_energy = _tablo["gun"][_kip]["isik_enerji"]
	l.omni_range = I["menzil"]
	l.omni_attenuation = I["sonum"]
	l.position = yer + Vector3(0, float(I["yukseklik"]) * (0.3 if pay < 1.0 else 1.0), 0)
	if not tasi.is_empty():
		l.position.y = yer.y + float(tasi[3])
		l.position.x += float(tasi[4])
		l.set_meta("kat", tasi[2])
		l.light_energy *= _kat(l, l.light_energy)
	if pay < 1.0:                                                          # meşale: ışığı duvardan 45 cm önde ve geniş; dibindeki taşı yakmadan kapı önünü aydınlatır
		l.position += yon * 0.45
		l.light_color = Color("ffa04c")
		l.omni_range = 6.4
		l.omni_attenuation = 2.0          # 1,55: soldaki evin cephesi baştan başa eşit turuncuydu (ara 12, kamera 2 gece)
		l.set_meta("pay", pay)
		l.light_energy *= pay
		l.visible = float(_tablo["gun"][_kip]["isik_enerji"]) > 1.0
	_isaret(l)
	l.set_meta("yer_y", l.position.y)
	l.set_meta("yer_x", l.position.x)
	kok.add_child(l)
	_lamba.append(l)


## Çoklu ağın bir örneği (20 sayı): dönüşüm satır satır, COLOR, CUSTOM
static func _ornek(L: PackedFloat32Array, x: Vector3, y: Vector3, z: Vector3, o: Vector3, renk: Array, ozel: Array) -> void:
	L.append_array(PackedFloat32Array([x.x, y.x, z.x, o.x, x.y, y.y, z.y, o.y, x.z, y.z, z.z, o.z]))
	L.append_array(PackedFloat32Array(renk))
	L.append_array(PackedFloat32Array(ozel))


## Alevin çevresindeki ışıma (gündüz yok): alev tek başına "yapıştırma, ışığı kendinden güçlü" okunuyordu (tur U)
static func _hale(yer: Vector3, cap: float) -> PackedFloat32Array:
	var L := PackedFloat32Array()
	_ornek(L, Vector3(cap, 0, 0), Vector3(0, cap, 0), Vector3(0, 0, cap), yer, [3, 0, 0, 0], [0, 0, 0, 0])
	return L


static func _alev(yer: Vector3, o: float, no: int, mesale := 0.0) -> PackedFloat32Array:
	var V: Array = tablo()["tur"]["ates"]["alev"]
	var L := PackedFloat32Array()
	for i in (MESALE_ALEV.size() if mesale > 0.0 else V.size()):
		var s: Array = MESALE_ALEV[i] if mesale > 0.0 else [_v(V[i]["yer"]), V[i]["boy"], V[i]["faz"]]
		var en := ALEV_EN * (1.12 if mesale > 0.0 else 1.0)
		var b := Vector3(en, 0.88, en) * float(s[1]) * o
		_ornek(L, Vector3(b.x, 0, 0), Vector3(0, b.y, 0), Vector3(0, 0, b.z), yer + s[0] * o, [2, mesale, 0, 0], [float(s[2]) + no * 1.7, float((i + no) % 2), 0, 0])
	return L


static func _puf(ad: String, yer: Vector3, o: float, no: int, cs: Array = OCAK_CESIT[0]) -> PackedFloat32Array:
	var T: Dictionary = tablo()["tur"][ad]
	var dl: Array = T["doku"] if T["doku"] != null else []
	var pay_a := 0.0                                                       # puf_a'nın payı (gerisi puf_b)
	for i in dl.size():
		if dl[i] == "puf_a.png":
			pay_a += float(T["doku_payi"][i])
	var p0 := yer + Vector3(0, float(T["yukseklik"]) * o, 0)
	var yatis := Vector3(cs[2], 1.0, cs[3])
	o *= float(cs[4])
	# Rüzgâr −x (sancaklarla bir). Batı evinin dibindeki ateşte duman önce duvardan açılır, rüzgâr onu ancak saçak boyunda çevirir
	var bati := yer.x < -2.0 and ad in ["ocak_dumani", "kivilcim"]
	var v := (_v(T["direction"]) * (Vector3(-0.9, 1, 1) if bati else Vector3.ONE) * yatis).normalized() * (float(T["initial_velocity"][0]) + float(T["initial_velocity"][1])) * 0.5 * float(cs[1])
	var g := _v(T["gravity"]) * Vector3(0.7 if bati else 1.0, 1, 1) * yatis
	var n := maxi(1, roundi(float(T["amount"]) * float(cs[0])))
	var zar := RandomNumberGenerator.new()
	zar.seed = 1453 + 100 * no
	var S := range(n)                                                      # evreler eşit aralıklı, sıra karışık
	for i in range(n - 1, 0, -1):
		var j := zar.randi_range(0, i)
		var t: int = S[i]
		S[i] = S[j]
		S[j] = t
	var L := PackedFloat32Array()
	for i in n:
		var omur := float(T["lifetime"]) * float(cs[0]) * (1.0 - 0.6 * zar.randf() if T["doku"] == null else 1.0)
		_ornek(L, v, g, Vector3(float(T["scale"][0]) * o, float(T["scale"][1]) * o, tan(deg_to_rad(float(T["spread"])))), p0,
			[0 if T["doku"] != null else 1, omur, (S[i] + 0.5 * zar.randf()) / n, pay_a], [SATIR.find(ad), i + 60 * (no % 16), 1.0 if T.get("yangin_alt", false) else 0.0, float(T["emission_sphere_radius"]) * o])
	return L
