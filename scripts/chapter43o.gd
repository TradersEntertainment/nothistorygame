extends Node3D
## Bölüm 43 (yalnız Osmanlı tarafı) — Kuşbakışı (Tolga · 25 Mayıs 1453, Sultan'ın otağı, öğleden sonra).
##
## Büro'da kargaşa: Saniye Hanım'ın yıllık demirbaş sayımında saha deposunun kapısı yanlış tarihe açılır, dört alet
## 1453'e düşer. Biri Büro'nun keşif dronu (Z-DR1): Urban bulur, Sultan'a getirir. Kutunun yazısını okuyabilen tek
## kişi Tolga'dır. Sultan: "Uçurursan ihsan, uçuramazsan kelle." Nihat görünmezdir ve aynı anda engeller (kameranın
## önüne elini koyar, pili gevşetir); her aksaklıkta Tolga'nın bahanesi kelleyi kurtarır ya da Zağanos'u kışkırtır.
## Kullanıcı: "fatih dronela baksın hatta dronu sürmeyi tolgadan öğrensin tolga kellesi gitmemesi için yardım etmeye
## çalışsın nihat da aynı anda engel olmaya çalışsın".
##   1 Telsiz: Nihat Büro'daki kargaşayı anlatır; Tolga otağa yürür.
##   2 Otağın önü: Urban kutuyu getirir, Tolga okur ("Çocukların erişemeyeceği yerde saklayınız"); uçar mı? (seçim)
##   3 Tolga uçurur: kalkış (5 m), meydanın üstünden mutfağa (Nihat kamerayı kapatır: bahane seçimi), yüksel ve surlara dön.
##   4 Sultan öğrenir: üç soru (yükselme, dönme, ileri); yanlış cevapta kuş saçmalar. Sultan surlara uçurur ve görür:
##     surların üstü bomboş, Lykos gediği fıçı ve toprakla kapalı, içerisi bostan ve harabe (1453'te şehrin içi böyleydi).
##     Nihat pili gevşetir (görüntü karlanır: bahane seçimi). Büro kilidi kuşu surun üstüne geçirmez.
##   5 Tespit karesi: kumandanın başındaki Sultan.
##   6 Tehlike: Sultan Urban'a "bundan yüz tane yap" der. Tolga son bir uçuş ister; kuşu Kadri'nin kazanının üstüne
##     getirir, Nihat pili çeker: kuş mercimeğe düşer, çarkları erir. Yetişemezse Nihat kuşu görünmez taşır (Zağanos: cin!).
##   43O.1 Kelle yerinde (kötü bahane < 3) · 43O.2 Büyücü sanıldı, zincire vuruldu; gece Nihat çözdü
## Tarih bozulmaz: Sultan'ın gördüğü (az savunucu, gedik) zaten bilinen ve birkaç gün sonra divanda hücum kararını
## veren şeydir; kuş ordugâhta kalmaz. Sonda Nihat: Saniye Hanım bir eksik daha buldu, saha aydınlatma fişekleri, şehrin
## içinde (Bizans yarısı ve Ayasofya'daki ışık).
##   --autotest[=bad|miss]   (varsayılan: 43O.1; bad: bahanelerin hepsi kötü → 43O.2; miss: kazana yetişilmez, kuş "uçar")

const Mutfak := preload("res://scripts/level/mutfak.gd")
const CADIRIM := preload("res://scripts/acikdunya/yol_satir_p3.gd").CADIR      # Tolga'nın çadırının önü
const YOL := preload("res://scripts/acikdunya/yol.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const OTAG := CampDay.OTAG_POS
const STAGE := Vector3(0.0, 0.0, -47.0)            # halının ortası (sayebanın önü)
const FATIH_AT := Vector3(-1.4, 0.0, -50.6)
const ZAGANOS_AT := Vector3(-3.2, 0.0, -49.8)
const URBAN_AT := Vector3(2.4, 0.0, -48.6)
const PLAYER_AT := Vector3(1.0, 0.0, -44.4)
## Açılış: oyuncu meydanın ön ucunda; Urban dökümhanesinin yanından çıkar, kutuyu kucağında halıya taşır; Sultan ile
## Zağanos otağın kapısındadır, kutu gelince halının başına yürürler
const BAS := Vector3(0.3, 0.0, 9.0)
const URBAN_YOL := [Vector3(-7.0, 0.0, -19.0), Vector3(-6.5, 0.0, -27.0), Vector3(-1.5, 0.0, -34.0), Vector3(0.9, 0.0, -40.0), Vector3(0.95, 0.0, -45.95)]
const FATIH_KAPI := Vector3(-0.9, 0.0, -53.3)
const ZAGANOS_KAPI := Vector3(0.5, 0.0, -53.1)
const MUHAFIZ := [Vector3(-2.35, 0.0, -54.1), Vector3(2.35, 0.0, -54.1)]
## Kazanın başı (kuş mercimeğe düşünce Sultan ve yanındakiler buraya gelir): yol ve herkesin yeri
const KAZAN_YOL := [Vector3(-1.2, 0.0, -36.0), Vector3(-5.8, 0.0, -30.0), Vector3(-11.0, 0.0, -29.0), Vector3(-14.0, 0.0, -25.5), Vector3(-14.0, 0.0, -14.5), Vector3(-15.6, 0.0, -13.0)]
const KAZAN_YER := [Vector3(-18.9, 0.0, -10.1), Vector3(-19.4, 0.0, -11.7), Vector3(-17.2, 0.0, -11.0), Vector3(-21.0, 0.0, -10.6), Vector3(-20.8, 0.0, -12.0)]      # Sultan, Zağanos, Urban, iki muhafız
## Son uçuşta Sultan'a gösterilen birliklerin sancakları
const SANCAKLAR := [Vector3(15.0, 0.0, -31.0), Vector3(21.0, 0.0, 2.0), Vector3(-8.0, 0.0, 13.0)]
const CAULDRON := Vector3(-16.6, 0.0, -9.2)
## Kara surları ordugâhın yerel +z'sinde: hendek ≈ z 382, dış sur ≈ 400, iç sur ≈ 420 (World1453 "camp": dünya z =
## 418 − yerel z). Lykos vadisindeki gedik (Mesoteichion) yerel x ≈ 20. Kuşun baktığı nokta:
const WALLS_AT := Vector3(20.0, 10.0, 405.0)
## Büro kilidi: kuş şehrin dışına çıkmaz. Eskiden hendeğin önünde (yerel z 370) duruyordu; surun ötesine geçememek
## saçmaydı (kullanıcı). Şimdi bütün şehir (surlar, Ayasofya, burun, yerel z ≈ 2170) ve Haliç'in karşısı (Galata, yerel
## x ≈ 1090) içeride; dünya = (30 − x, y, 418 − z)
const FENCE := Rect2(-700.0, -105.0, 1820.0, 2300.0)
const BAD_LIMIT := 3

var day: CampDay
var defense: DroneDefense
var player: Player
var hud: Hud
var drone: Drone
var fatih: Person
var zaganos: Person
var urban: Person
var kadri: Person
var nihat: Person
var muhafizlar: Array[Person] = []
var _bakan: Array[Person] = []         # sancakların dibinde göğe bakan erler
var _sur_ek: Node3D                    # burçlardaki nöbetçiler ve yıkık gedik (dünya ekseninde)
var _canta: Node3D
var _urban_w: Walker
var _urban_yolda := false
var _kutu_geldi := false
var _golge_mat: ShaderMaterial
var _golge_tw: Tween
var cam: TespitCam
var cut: Camera3D
var phase := "intro"
var _outcome := ""
var _photo := ""
var bad := 0
var lessons := 0
var soup := false
var _remote: Node3D
var _yolda := false            # oyuncu bu bölüme 24o'dan yürüyerek geldi (açık dünya yolu): ateş başında uyandı


func _ready() -> void:
	GameState.snapshot(43)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	_yolda = YOL.yolda()
	day = CampDay.al(self, {"ates": _yolda})
	if is_instance_valid(day.ring_node):
		day.ring_node.queue_free()        # 23 Nisan'ın kayıp yüzüğü hâlâ pazarda parlıyordu
	if _yolda:            # Urban otağda, kutunun başında: dökümhanesinde onunla konuşulmaz, pazarlık edilmez
		day.nokta_ac("urban", false)
		day.nokta_ac("mg:haggle_urban", false)
	_build()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _gy(p: Vector3) -> Vector3:
	return Vector3(p.x, CampDay.height(p.x, p.z), p.z)


# ================================================================ kurulum

func _build() -> void:
	fatih = Person.new(PortraitLooks.LOOKS["SPK_FATIH"])
	fatih.set_meta("spk", "SPK_FATIH")
	fatih.set_meta("no_chat", true)
	add_child(fatih)
	fatih.global_position = _gy(FATIH_KAPI)
	zaganos = Person.new(PortraitLooks.LOOKS["SPK_ZAGANOS"])
	zaganos.set_meta("spk", "SPK_ZAGANOS")
	zaganos.set_meta("no_chat", true)
	add_child(zaganos)
	zaganos.global_position = _gy(ZAGANOS_KAPI)
	fatih.face_toward(zaganos.global_position + Vector3(0, 0, 0.8))
	zaganos.face_toward(fatih.global_position + Vector3(0, 0, 0.8))
	# Sultan'ın kapısında iki yeniçeri: "Zincire vurun" denince gelenler de onlardır (Sultan'ın arkasında yoktan beliriyorlardı)
	for q: Vector3 in MUHAFIZ:
		var m := Person.new(PortraitLooks.LOOKS["SPK_GUARDS"].duplicate())
		m.set_meta("no_chat", true)
		add_child(m)
		m.global_position = _gy(q)
		m.face_toward(_gy(Vector3(q.x, 0, -40.0)))
		m.equip("spear")
		muhafizlar.append(m)
	# Urban topçu alanında değil, kutuyla otağın önünde (ordugâhın kendi Urban'ı gizlenir: iki Urban olmasın)
	if day.urban:
		day.urban.visible = false
		day.urban.process_mode = Node.PROCESS_MODE_DISABLED
	urban = Person.new(PortraitLooks.LOOKS["SPK_URBAN"])
	urban.set_meta("spk", "SPK_URBAN")
	urban.set_meta("no_chat", true)
	add_child(urban)
	urban.global_position = _gy(URBAN_YOL[0])
	urban.face_toward(_gy(URBAN_YOL[1]))
	kadri = day.kadri
	_sancaklari_dik()
	# Otağın önüne serilmiş halı ve dronun Büro kutusu
	var hl := Mutfak.hali(self, _gy(STAGE), 0.0, Vector2(3.4, 2.3))      # üç düz renk levhaydı
	if hl:
		hl.scale.y *= 1.9      # yerdeki nal izleri (2,5 cm) halının üstüne çıkmasın
	_canta = Drone.canta(self, Transform3D(Basis(Vector3.UP, -0.16), _gy(STAGE) + Vector3(0.95, 0.036, 0.1)),
		"ZAMAN BÜROSU\nZ-DR1 · 1453/7\nÇocukların erişemeyeceği yerde saklayınız.")
	_canta.visible = false          # kutu kapalı, Urban'ın kucağında gelir
	drone = Drone.new()
	drone.ground_fn = func(x: float, z: float) -> float: return CampDay.height(x, z)
	add_child(drone)
	drone.global_position = _gy(STAGE) + Vector3(-0.3, 0.165, 0.0)      # kızak halıya değer
	drone.yaw = PI                       # burnu otağa değil ordugâha (+z): kamera yerel -z'ye bakar
	drone.fence = FENCE
	drone.visible = false
	_kutuyu_kucakla()
	# Kuş surların/şehrin üstünde alçalırsa Bizans savunucuları ateş eder (DroneDefense)
	defense = DroneDefense.new(self, drone, hud, player)
	add_child(defense)
	Props.interactable(self, "kutu", Vector3(0.9, 0.9, 0.9), _gy(STAGE) + Vector3(0.95, 0.42, -0.2))
	Props.interactable(self, "drone", Vector3(1.2, 0.8, 1.2), _gy(STAGE) + Vector3(-0.3, 0.4, 0))
	# Nihat: görünmez; yalnız havanın kırılması (kenarları parlayan bir titreşim) seçilir
	nihat = _ghost()
	add_child(nihat)
	nihat.visible = false
	cut = Camera3D.new()
	cut.fov = 55.0
	add_child(cut)
	if day.world != null and SiegeField.yeni_kalem_on:
		_sur_ek = Node3D.new()
		_sur_ek.name = "SurEki43"
		_sur_ek.set_meta("no_walk", true)
		day.world.add_child(_sur_ek)
		_burc_nobetcileri()
		if WallRear.stockade_on(day.world):
			_gedigi_yik()


## Ordugâh bir sonraki bölüme devredilebiliyor (Emanet): bu bölümün sura eklediği orada kalmasın, ikinci oynayışta üst üste binmesin
func _exit_tree() -> void:
	if is_instance_valid(_sur_ek):
		_sur_ek.queue_free()


## Kuşun gördüğü kesimde (Romanos Kapısı'nın iki yanı) her burçta iki üç adam: Sultan'ın saydığı bunlardır; burç tepeleri
## bomboştu. Uzaktan görülen pişmiş figürler (Crowd): iki tür, kuş alçalınca DroneDefense öbür sur figürleri gibi canlandırır.
## Mızraklı olanlar kuşa ok atan sayısını değiştirmez. Yerler dünya (SiegeField) ekseninde: +z ova.
func _burc_nobetcileri() -> void:
	var tur := [{"side": "B", "coat": Garrison.COATS[0], "arm": "spear"}, {"side": "B", "coat": Garrison.COATS[5], "arm": "spear_shield"}]
	var kim: Array = []
	for sx: float in [1.0, -1.0]:
		for k in 5:
			var y: Variant = SiegeField.EskiSur.sancak_yeri(sx, k)
			if y == null or absf((y as Vector3).x - 28.0) > 170.0:
				continue
			var no := kim.size()
			for q: Vector3 in [Vector3(1.7, 0, 3.6), Vector3(-1.6, 0, 3.7), Vector3(-3.1, 0, 0.6)].slice(0, 2 + (k + int(sx > 0.0)) % 2):
				kim.append([Transform3D(Basis(Vector3.UP, -q.x * 0.22 + 0.3 * sin(no * 2.3 + q.x)), (y as Vector3) + q), tur[kim.size() % 2]])
	var d := IstSurlar.dims(1.0)      # dış surun alçak burçları: ikişer adam
	for x: float in SiegeField.EskiSur.dis_kuleler():
		if absf(x - 28.0) < 130.0:
			var orta := Vector3(x, float(d["OTH"]), SiegeField.EskiSur.ZC + float(d["zo0"]) + (float(d["OT"]) + float(d["OTP"])) * 0.5)
			for q: Vector3 in [Vector3(0.9, 0, 1.6), Vector3(-1.0, 0, 0.9)]:
				kim.append([Transform3D(Basis(Vector3.UP, 0.35 * sin(x + q.x * 3.0)), orta + q), tur[(kim.size() + 1) % 2]])
	Crowd.place(_sur_ek, kim)


## Lykos gediği: dünyanın barikatı düz kesilmiş duvarın arasında kutu gibi bir toprak setti, yukarıdan yama okunuyordu. Yıkılan sur
## iki uçta omuz omuza kırık kalır, molozu terasa ve hendek ağzına akar; setin toprağı engebeli, içine ağaç gövdeleri örülmüş,
## üstünde onaranlar. Yalnız görünüm (dünya ekseni; STOCKADE x 1…19, dış surun ova yüzü z ≈ 18,7)
func _gedigi_yik() -> void:
	var kok := _sur_ek
	var a := WallRear.STOCKADE.x
	var b := WallRear.STOCKADE.y
	var orta := (a + b) * 0.5
	var nz := FastNoiseLite.new()
	nz.seed = 1453
	nz.frequency = 0.16
	var yuk := func(x: float, z: float) -> float:
		var t := absf(x - orta) / ((b - a) * 0.5)
		var tepe := 4.55 + 3.0 * pow(minf(t, 1.0), 6.0) + 0.55 * nz.get_noise_2d(x * 1.6, 3.0)
		var h := tepe
		if z > 18.9:      # ova yanı: döküntü yamacı
			h = lerpf(tepe, -0.3, pow(clampf((z - 18.9) / (4.6 + 0.9 * nz.get_noise_1d(x * 2.0)), 0.0, 1.0), 0.8))
		elif z < 16.4:      # peribolos yanı: setin arka kenarı
			h = lerpf(3.6, tepe, clampf((z - 15.7) / 0.7, 0.0, 1.0))
		h += 0.42 * nz.get_noise_2d(x * 3.1, z * 3.1)
		return lerpf(h, -0.4, smoothstep(1.0, 1.35, t))      # iki yanda surun dibine söner
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 44
	const NZ := 16
	var x0 := a - 3.2
	var dx := (b - a + 6.4) / NX
	for j in NZ + 1:
		for i in NX + 1:
			var x := x0 + dx * i
			var z := lerpf(15.7, 24.4, float(j) / NZ)
			st.add_vertex(Vector3(x, float(yuk.call(x, z)), z))
	for j in NZ:
		for i in NX:
			var q := j * (NX + 1) + i
			for v: int in [q, q + 1, q + NX + 1, q + 1, q + NX + 2, q + NX + 1]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Toprak_Gedik"
	mi.mesh = st.commit()
	mi.material_override = Moloz.toprak_mat(Color("6a5438"))
	kok.add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2905
	# Kırık omuzlar: surdan kopmuş örgü parçaları iki uçta basamak basamak, birkaçı yamaçta
	var parca: Array = []
	for uc: float in [-1.0, 1.0]:
		var kx := a if uc < 0.0 else b
		for k in 9:
			var x := kx - uc * (0.35 + 0.42 * k)
			var z := [18.3, 17.0, 19.4][k % 3] as float
			parca.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.1), rng.randf_range(-0.5, 0.5), -uc * rng.randf_range(0.05, 0.5))) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.0, 1.35)),
				Vector3(x, float(yuk.call(x, z)) + 0.25, z)))
	for k in 9:
		var x := rng.randf_range(a + 0.5, b - 0.5)
		var z := rng.randf_range(20.6, 23.6)
		parca.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.3), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), Vector3(x, float(yuk.call(x, z)) + 0.15, z)))
	Moloz.parcalar(kok, parca)
	var tas: Array = []
	for k in 150:
		var x := rng.randf_range(a - 1.6, b + 1.6)
		var z := 19.4 + 5.6 * sqrt(rng.randf())
		tas.append([Vector3(x, maxf(float(yuk.call(x, z)), 0.0), z), rng.randf_range(0.28, 0.85), k % 6 == 0])
	Moloz.serp(kok, tas, rng, "Tas_Gedik")
	# Toprağa örülen ağaç gövdeleri: uçları ovaya bakar, birkaçı yamaca uzunlamasına yatırılmış
	var govde := preload("res://scripts/level/kutuk.gd").kur(kok, [[Vector3(0, -1.5, 0), Vector3(0, 1.5, 0), 0.17]], 7)
	govde.visible = false
	var xf: Array[Transform3D] = []
	for k in 11:
		var x := a + 1.6 + (b - a - 3.2) * k / 10.0 + rng.randf_range(-0.3, 0.3)
		var z := [20.3, 21.2][k % 2] as float
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, PI * 0.5 + 0.12), Vector3(x, float(yuk.call(x, z)) - 0.1, z - 0.75)))
	for k in 5:
		var x := a + 2.5 + (b - a - 5.0) * k / 4.0
		var z := [19.9, 21.9][k % 2] as float
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, PI * 0.5 + rng.randf_range(-0.1, 0.1)), Vector3(x, float(yuk.call(x, z)) + 0.1, z)))
	for k in govde.mesh.get_surface_count():
		govde.mesh.surface_set_material(k, govde.get_surface_override_material(k))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = govde.mesh
	mm.instance_count = xf.size()
	for k in xf.size():
		mm.set_instance_transform(k, xf[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GedikAgaclari"
	mmi.multimesh = mm
	kok.add_child(mmi)
	# Setin üstünde onaranlar ve iki nöbetçi
	var kim: Array = []
	for l: Array in [[4.2, 17.0, 0.6, 0], [5.6, 17.3, -1.9, 0], [12.4, 16.9, 0.3, 0], [14.6, 17.2, 2.4, 0], [8.8, 17.4, 0.0, 1], [16.4, 17.3, 0.2, 1]]:
		kim.append([Transform3D(Basis(Vector3.UP, float(l[2])), Vector3(float(l[0]), float(yuk.call(l[0], l[1])) - 0.04, float(l[1]))),
			{"side": "B", "coat": Garrison.COATS[0], "arm": "spear"} if int(l[3]) == 1 else {"side": "C", "coat": Color("8a6a4a"), "hat": "none", "pose": "hammer", "tip": "biz_isci"}])
	Crowd.place(kok, kim)


## Görünmez Nihat: kendi biçiminde (fötrüyle) saydam bir hava titremesi, yalnız kenarları ışır. İç içe kapsül ve küreydi,
## dronun gözünün önünde cam şişe gibi duruyordu.
func _ghost() -> Person:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
uniform float strength = 0.55;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float dalga = 0.75 + 0.25 * sin(TIME * 6.0 + VERTEX.y * 11.0);
	float k = clamp(f * strength * dalga * 1.5, 0.0, 1.0);
	ALBEDO = mix(vec3(0.10, 0.15, 0.20), vec3(0.85, 0.95, 1.0), k);
	ALPHA = mix(0.20 * dalga, 0.95, k);
}"""
	_golge_mat = ShaderMaterial.new()
	_golge_mat.shader = sh
	var g := Person.new((PortraitLooks.LOOKS["SPK_NIHAT"] as Dictionary).duplicate())
	for m in ["no_chat", "no_talk", "no_audit", "no_yield", "no_block", "no_ground", "no_unclip", "airborne", "geri_yuru"]:
		g.set_meta(m, true)
	return g


func _golge_bak(p: Vector3) -> void:
	var d := p - nihat.global_position
	nihat.rotation = Vector3(0, atan2(d.x, d.z), 0)


## Model sonradan giyildiği için her görünüşte yeniden boyanır
func _golge_boya() -> void:
	for c in nihat.find_children("*", "GeometryInstance3D", true, false):
		var gi := c as GeometryInstance3D
		if gi.material_override != _golge_mat:
			gi.material_override = _golge_mat
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Elini öne (ya da verilen yere) uzatır
func _golge_uzan(sn: float, yer := Vector3.INF) -> void:
	Stage.reach(nihat, yer if yer != Vector3.INF else nihat.global_transform * Vector3(-0.12, 1.45, 0.75), sn)


## Son uçuşta üstünden geçilen birliklerin sancağı ve dibinde bir er (kuş gelince göğü gösterir)
func _sancaklari_dik() -> void:
	for i in SANCAKLAR.size():
		var q := _gy(SANCAKLAR[i])
		var hd := GModel.gercek_hedef("sancak2", {"kat": "kumas", "yaw": 90.0 if i % 2 == 0 else -90.0})
		if i == 1:
			hd["kirmizi"] = Color("2f6a3a")
		if GModel.koy(self, "sancak2", q, 0.0, hd) != null:
			Mutfak.kati(self, Vector3(0.14, 3.0, 0.14), q + Vector3(0, 1.5, 0))
		var er := day._meydan_kisi({"coat": [Color("7a2a24"), Color("3a6b3a"), Color("2f5fa8")][i], "pants": Color("3a2a1e"), "hat": "bork", "mustache": true},
			SANCAKLAR[i] + Vector3(1.1, 0, 0.7), SANCAKLAR[i] + Vector3(-4.0, 0, 3.0), "")
		er.reparent(self)
		_bakan.append(er)


## Kutu kapalı, Urban'ın kucağında
func _kutuyu_kucakla() -> void:
	urban.carry("crate")
	var c := urban._carried
	for ch in c.get_children():
		ch.queue_free()
	c.position = Vector3(0, 1.0, 0.58)
	Drone.canta_kapali(c)


## Urban kutuyla yola çıkar: oyuncu yanına gelince ya da Nihat "Urban bulmuş, otağa götürüyor" deyince
func _urban_bekle() -> void:
	while not _urban_yolda and is_inside_tree():
		if player.global_position.distance_to(urban.global_position) < 9.0 or player.global_position.z < -22.0:
			_urban_yola()
		await get_tree().process_frame


func _urban_yola() -> void:
	if _urban_yolda:
		return
	_urban_yolda = true
	for i in range(1, URBAN_YOL.size()):
		var hd := _gy(URBAN_YOL[i])
		for deneme in 6:      # oyuncu yolunu kestiyse Walker olduğu yerde bitirir: yeniden yürür
			_urban_w = Walker.go(urban, hd, 1.7 if hud.chain_busy() and not _n03 else 2.4)
			await _urban_w.arrived
			if _kutu_geldi:
				return
			if _hdist(urban.global_position, hd) < 1.3:
				break
			await get_tree().create_timer(0.3, false).timeout
	_yuru(fatih, [FATIH_AT], 1.5)
	_yuru(zaganos, [ZAGANOS_AT], 1.5)
	await _kutuyu_koy()
	if _kutu_geldi:
		return
	_kutu_geldi = true
	await _yuru(urban, [URBAN_AT], 1.3)
	for p: Person in [fatih, zaganos, urban]:
		if phase in ["radio", "walk", "box", "oku"]:
			p.face_toward(player.global_position)


## Urban eğilir, kutuyu halıya bırakır, kapağı açar, kuşu çıkarıp yanına koyar
func _kutuyu_koy() -> void:
	urban.face_toward(_canta.global_position)
	urban.set_activity("crouch")
	var k := urban.drop_carry()
	urban.set_activity("crouch")
	var tw := create_tween()
	if k != null:
		tw.tween_property(k, "global_transform", _canta.global_transform.translated_local(Vector3(0, 0.105, 0)), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.3)
	await tw.finished
	Audio.sfx("chop", -16.0)
	if k != null:
		k.queue_free()
	if _kutu_geldi:
		return
	_canta.visible = true
	drone.visible = true
	var son := drone.global_position
	var ic := _canta.global_transform * Vector3(-0.03, 0.27, 0.0)
	drone.global_position = ic
	var t2 := create_tween()
	t2.tween_property(drone, "global_position", ic.lerp(son, 0.45) + Vector3(0, 0.45, 0), 0.6).set_trans(Tween.TRANS_SINE)
	t2.tween_property(drone, "global_position", son, 0.6).set_trans(Tween.TRANS_SINE)
	await t2.finished
	urban.set_activity("")


## Otomatik test ve kare: herkes ve kutu son yerinde
func _hazir_kur() -> void:
	_kutu_geldi = true
	_urban_yolda = true
	if is_instance_valid(_urban_w):
		_urban_w.queue_free()
	var k := urban.drop_carry()
	if k != null:
		k.queue_free()
	urban.set_activity("")
	_canta.visible = true
	drone.visible = true
	for q: Array in [[fatih, FATIH_AT], [zaganos, ZAGANOS_AT], [urban, URBAN_AT]]:
		(q[0] as Person).global_position = _gy(q[1])
		(q[0] as Person).face_toward(_gy(PLAYER_AT))


## Kişi verilen noktalardan sırayla yürür. Yeni yürüyüş eskisini bırakır
func _yuru(p: Person, noktalar: Array, hiz: float) -> void:
	var no := int(p.get_meta("yuru_no", 0)) + 1
	p.set_meta("yuru_no", no)
	var eski = p.get_meta("yuru_w") if p.has_meta("yuru_w") else null
	if is_instance_valid(eski):
		(eski as Node).queue_free()
	for q: Vector3 in noktalar:
		var w := Walker.go(p, _gy(q), hiz)
		p.set_meta("yuru_w", w)
		await w.arrived
		if not is_instance_valid(p) or int(p.get_meta("yuru_no")) != no:
			return


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH43O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH43O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	if not _yolda:
		player.global_position = _gy(BAS) + Vector3(0, 0.05, 0)
		player.face(_gy(OTAG) + Vector3(0, 3.0, 0))
	player.show_remote(true)        # el açık: elde eşya; dron kumandası gelince sol elle tutulur, eşya cebe girer
	await hud.fade_to(0.0, 1.2)
	if _yolda:
		await _radio_yolda()
	else:
		await _radio_intro()
	await _walk_to_otag()
	await _box_scene()
	await _tolga_flies()
	await _sultan_learns()
	await _sultan_sees()
	await _photo_phase()
	await _last_flight()
	await _end_talk()
	await _end_chapter()


## Altı söz telsizden yürürken dinlenir (oyuncu yarım dakika donuk bekliyor, sonra 17 m'yi sessizce yürüyordu)
func _radio_intro() -> void:
	phase = "radio"
	player.frozen = false
	_capture_mouse()
	await _radyo_sozleri()


var _n03 := false               # Nihat "Urban bulmuş, Sultan'ın otağına götürüyor" dedi


func _radyo_sozleri() -> void:
	Audio.sfx("radio_static", -14.0)
	hud.set_objective(tr("UI_OBJ43O_MEYDAN"), _gy(URBAN_YOL[1]) + Vector3(0, 1.6, 0))
	_urban_bekle()
	hud.soz_akisi([["SPK_NIHAT", "D43O_N_01"], ["SPK_NIHAT", "D43O_N_02"], ["SPK_TOLGA", "D43O_T_01"], ["SPK_NIHAT", "D43O_N_03", _urban_soylendi], ["SPK_TOLGA", "D43O_T_02"]])
	while hud.chain_busy():
		await get_tree().process_frame
	hud.say_chain([["SPK_NIHAT", "D43O_N_04"]])


func _urban_soylendi() -> void:
	_n03 = true
	if is_instance_valid(_urban_w):
		_urban_w.speed = 2.4
	_urban_yola()
	if not _kutu_geldi:
		hud.set_objective(tr("UI_OBJ43O_URBAN"), urban, 2.1)


## Yoldan gelen oyuncu donmaz: ateşten kalkar, aynı altı söz aynı sırayla telsizden çalar (~28 sn). İlk beşinde istediği gibi
## dolaşır; "Otağa yürüyün" diyen altıncıda hedef açılır (_walk_to_otag), otağa erken varsa da söz bitmeden sahne başlamaz.
func _radio_yolda() -> void:
	phase = "radio"
	player.frozen = false
	_capture_mouse()
	await YOL.ortu_acilsin()      # "acildi" sinyalini kaçırınca sözler hiç başlamıyordu
	await get_tree().create_timer(1.2, false).timeout
	await _radyo_sozleri()


func _walk_to_otag() -> void:
	phase = "walk"
	player.frozen = false
	_capture_mouse()
	var t := 0.0
	var hali := false
	while true:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if _kutu_geldi and not hali:
			hali = true
			hud.set_objective(tr("UI_OBJ43O_OTAG"), _gy(STAGE) + Vector3(0, 1.0, 0))
		if _kutu_geldi and not hud.chain_busy() and _huzurda():
			break
		if GameState.autotest and t > 0.8:
			_hazir_kur()
			player.global_position = _gy(PLAYER_AT) + Vector3(0, 0.05, 0)
			break
	hud.set_objective("")
	# Yalnız halının arkasına (Sultan'ın ardına) geçmiş oyuncu, halının çevresinden dolaşıp öne alınır; ötekiler durduğu yerde dinler
	if player.global_position.z < STAGE.z - 1.6:
		player.frozen = true
		var yan := 4.4 if player.global_position.x > STAGE.x else -4.6
		await Stage.walk_player(player, _gy(Vector3(yan, 0, -46.0)), 0.0, fatih.global_position + Vector3(0, 1.5, 0), 5.0)
		await Stage.walk_player(player, _gy(PLAYER_AT), 0.0, fatih.global_position + Vector3(0, 1.5, 0), 4.0)


## Halının, Sultan'ın ya da Urban'ın yanı: üçünden biri yeter (yalnız halının önündeki 3 m sayılıyordu; Urban'ın dibinde duran
## oyuncu ipucusuz bekliyordu)
func _huzurda() -> bool:
	var p := player.global_position
	return _hdist(p, STAGE) < 3.5 or _hdist(p, fatih.global_position) < 4.0 or _hdist(p, urban.global_position) < 3.0


func _box_scene() -> void:
	phase = "box"
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	# Huzurda serbest durulur; "Oku" denince kutunun başına oyuncu gider, yazıyı E ile okur (on replik donuk dinleniyordu)
	player.frozen = false
	_capture_mouse()
	hud.set_objective(tr("UI_OBJ43O_YANINDA"), fatih, 2.2)      # uzaklaşanı söz bekler: geri çağıran işaret Sultan'da
	await hud.soz_akisi([["SPK_URBAN", "D43O_U_01"], ["SPK_ZAGANOS", "D43O_Z_01"], ["SPK_FATIH", "D43O_F_01"]], {"konusan": fatih, "menzil": 11.0})
	phase = "oku"
	var kutu := _gy(STAGE) + Vector3(0.95, 0.42, -0.2)
	hud.set_objective(tr("UI_OBJ43O_READ"), kutu + Vector3(0, 0.5, 0))
	_on_focus(player.focus_id)
	while phase == "oku":
		await get_tree().process_frame
		if GameState.autotest:
			phase = "box"
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	player.face(kutu)
	await hud.say("SPK_TOLGA", "D43O_T_READ")
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	await hud.say("SPK_FATIH", "D43O_F_02")
	_ghost_at(player.global_position + Vector3(-0.9, 0, 0.7))
	await hud.say("SPK_NIHAT", "D43O_N_WHISPER")
	var pick := await hud.choose(["UI_C43O_Q1_A", "UI_C43O_Q1_B", "UI_C43O_Q1_C"], 0.0, 1 if GameState.autotest_variant == "bad" else 0)
	match pick:
		1:
			bad += 1
			urban.emote("point")
			await hud.say("SPK_URBAN", "D43O_U_LIE")
			await hud.say("SPK_ZAGANOS", "D43O_Z_LIE")
		2:
			await hud.say("SPK_FATIH", "D43O_F_UNSURE")
	player.frozen = false
	# "Uçur" denince iş başlar: kuşun hedefi sözle birlikte görünür (söz bitene dek hedef yoktu; uzaklaşan oyuncuyu söz
	# bekliyor, geri çağıran bir şey olmadığı için bölüm duruyordu)
	hud.soz_akisi([["SPK_FATIH", "D43O_F_03"], ["SPK_ZAGANOS", "D43O_Z_03"], ["SPK_TOLGA", "D43O_T_03"], ["SPK_NIHAT", "D43O_N_05"]],
		{"konusan": fatih, "menzil": 11.0})


## Tolga kuşu çalıştırır ve uçurur: kalkış, meydanın üstünden mutfağa (Nihat kamerayı kapatır), yüksel ve surlara dön.
func _tolga_flies() -> void:
	phase = "power"
	hud.set_objective(tr("UI_OBJ43O_POWER"), drone.global_position + Vector3(0, 0.4, 0))
	player.frozen = false
	_capture_mouse()
	var t := 0.0
	while phase == "power":
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest and t > 0.6:
			_power_on()
	await hud.soz_bitsin()      # pervaneler dönerken sözün kalanı; görüş ondan sonra kuşa geçer
	hud.set_objective("")
	player.frozen = true
	player.face(drone.global_position + Vector3(0, 0.5, 0))
	await get_tree().create_timer(0.8, false).timeout
	drone.pilot(true)
	_view_drone(true)
	_capture_mouse()
	_ucus_yardimi(14.0)
	# 1 · kalkış
	var home := drone.global_position
	hud.set_objective(tr("UI_OBJ43O_HOVER"), home + Vector3(0, 5.0, 0), 0.0)
	await _until(func(): return drone.altitude() >= 4.5, home + Vector3(0, 5.2, 0))
	# 2 · meydanın üstünden mutfağa; yarı yolda Nihat'ın eli. Hedef sözden önce değişir ("5 metreye yüksel" 9 metrede de yazıyordu)
	var kitchen := _gy(CAULDRON) + Vector3(4.0, 7.0, 3.0)
	hud.set_objective(tr("UI_OBJ43O_KITCHEN"), kitchen, 0.0)
	await hud.say("SPK_FATIH", "D43O_F_HOVER")
	await hud.say("SPK_ZAGANOS", "D43O_Z_HOVER")
	await _until(func(): return _hdist(drone.global_position, kitchen) < 14.0, kitchen)
	hud.set_objective("")
	await _nihat_yaklas()      # ekran kararmadan önce nedeni görünür: havadaki titreşim kuşa gelir, elini uzatır
	drone.cover_lens(true)
	Audio.sfx("cloth", -6.0)
	await get_tree().create_timer(0.6, false).timeout
	hud.set_objective("")
	await hud.say("SPK_FATIH", "D43O_F_DARK")
	var pick := await hud.choose(["UI_C43O_DARK_A", "UI_C43O_DARK_B", "UI_C43O_DARK_C"], 0.0, 2 if GameState.autotest_variant == "bad" else 1)
	match pick:
		0:
			bad += 1
			await hud.say("SPK_FATIH", "D43O_F_DARK_A")
		1:
			fatih.emote("laugh")
			await hud.say("SPK_FATIH", "D43O_F_DARK_B")
		_:
			bad += 1
			await hud.say("SPK_ZAGANOS", "D43O_Z_DARK_C")
	await hud.say("SPK_TOLGA", "D43O_T_HAND")
	await hud.say("SPK_NIHAT", "D43O_N_HAND")
	drone.cover_lens(false)
	if GameState.autotest_variant == "dive":
		await _dive_test()
	# 3 · yüksel ve surlara dön
	var high := Vector3(drone.global_position.x, CampDay.height(drone.global_position.x, drone.global_position.z) + 31.0, drone.global_position.z)
	hud.set_objective(tr("UI_OBJ43O_HIGH"), _gy(Vector3(WALLS_AT.x, 0, 400.0)) + Vector3(0, 30.0, 0), 0.0)
	await _until(func(): return drone.altitude() >= 28.0 and _facing_walls(), high, WALLS_AT)
	hud.set_objective("")
	await hud.say("SPK_FATIH", "D43O_F_WALLS")
	_yardim_kapat()


## Sultan kumandayı alır: üç soru; doğru cevapta kuş ister gibi davranır, yanlışta saçmalar ve Tolga düzeltir.
func _sultan_learns() -> void:
	phase = "learn"
	drone.pilot(false)
	# Devir oyuncunun gözünden görünür: Tolga kumandayı uzatır, Sultan alır ve göğsünün önünde tutup ekranına bakar
	_view_drone(false)
	player.face(fatih.global_position + Vector3(0, 1.3, 0))
	await _close_gap()
	fatih.face_toward(player.global_position)
	await hud.say("SPK_FATIH", "D43O_F_GIVE")
	await _give_remote(true)
	drone.drain = 0.0          # Sultan uçururken ve fotoğraf çekilirken pil erimez; son uçuş 24 ile başlar
	_kus_ordu_ustune()
	await hud.say("SPK_TOLGA", "D43O_T_GIVE")
	await hud.say("SPK_FATIH", "D43O_F_GIVE2")
	_view_drone(true)
	var wrong := GameState.autotest_variant == "bad"
	# Yükselme
	var a := await hud.choose(["UI_C43O_UP_A", "UI_C43O_UP_B", "UI_C43O_UP_C"], 0.0, 1 if wrong else 0)
	var p := drone.global_position
	var ordu := p - (WALLS_AT - p) * Vector3(1, 0, 1)      # surların tam tersi: Sultan'ın ordusu
	match a:
		0:
			lessons += 1
			await drone.fly_to(p + Vector3(0, 6.0, 0), 4.0, ordu)
			await hud.say("SPK_FATIH", "D43O_F_UP_OK")
		1:
			await drone.fly_to(p + Basis(Vector3.UP, drone.yaw) * Vector3(0, -8.0, -10.0), 9.0, ordu)
			await hud.say("SPK_FATIH", "D43O_F_UP_B")
			await hud.say("SPK_TOLGA", "D43O_T_FIX")
			await drone.fly_to(p + Vector3(0, 6.0, 0), 5.0, ordu)
		_:
			# Sultan kumandayı başının üstüne kaldırır; kuş kıpırdamaz (oyuncu bunu kendi gözüyle görür)
			_view_drone(false)
			await _raise_remote()
			await hud.say("SPK_FATIH", "D43O_F_UP_C")
			await hud.say("SPK_TOLGA", "D43O_T_FIX")
			_view_drone(true)
			await drone.fly_to(p + Vector3(0, 6.0, 0), 5.0, ordu)
	# Dönme
	await hud.say("SPK_FATIH", "D43O_F_TURN")
	a = await hud.choose(["UI_C43O_TURN_A", "UI_C43O_TURN_B", "UI_C43O_TURN_C"], 0.0, 2 if wrong else 0)
	match a:
		0:
			lessons += 1
			await _surlara_don()
			await hud.say("SPK_FATIH", "D43O_F_TURN_OK")
		1:
			# Sultan kumandayla birlikte kendisi döner: oyuncu gözüyle görünür
			_view_drone(false)
			var tw := fatih.create_tween()
			tw.tween_property(fatih, "rotation:y", fatih.rotation.y + PI, 0.7)
			await tw.finished
			await get_tree().create_timer(0.4, false).timeout
			await hud.say("SPK_FATIH", "D43O_F_TURN_B")
			fatih.face_toward(player.global_position)
			await hud.say("SPK_TOLGA", "D43O_T_FIX")
			_view_drone(true)
			await _surlara_don()
		_:
			await get_tree().create_timer(0.8, false).timeout
			await hud.say("SPK_FATIH", "D43O_F_TURN_C")
			await hud.say("SPK_TOLGA", "D43O_T_FIX")
			await _surlara_don()
	# İleri: surlara
	await hud.say("SPK_FATIH", "D43O_F_FWD")
	a = await hud.choose(["UI_C43O_FWD_A", "UI_C43O_FWD_B", "UI_C43O_FWD_C"], 0.0, 1 if wrong else 0)
	match a:
		0:
			lessons += 1
			_elinden_tut()      # kuş giderken konuşulur (söz bitince kalkıyordu)
			await hud.say("SPK_FATIH", "D43O_F_FWD_OK")
		1:
			var off := drone.global_position + Vector3(32.0, 6.0, 30.0)
			await drone.fly_to(off, 15.0)
			await hud.say("SPK_FATIH", "D43O_F_FWD_B")
			await hud.say("SPK_TOLGA", "D43O_T_FIX")
			_elinden_tut()
		_:
			await get_tree().create_timer(0.8, false).timeout
			await hud.say("SPK_FATIH", "D43O_F_FWD_C")
			await hud.say("SPK_TOLGA", "D43O_T_FIX")
			_elinden_tut()
	if lessons >= 2:
		await hud.say("SPK_TOLGA", "D43O_T_PRO")


## Kumanda Sultan'ın elinde kalır, Tolga elinden tutup yol gösterir: kuşu bundan sonra oyuncu uçurur (surların önü, gedik,
## şehrin üstü). Yanlış öğrettiği her ders Sultan'ın elini kararsızlaştırır: kuş yana kayar, oyuncu düzeltir.
func _elinden_tut() -> void:
	drone.auto_target = Vector3.INF
	drone.sapma = 1.4 * (3 - lessons)
	drone.hiz_kat = 1.5            # 350 m yol: ordugâhın içindeki hızla kırk beş saniye sürerdi
	drone.pilot(true)
	_view_drone(true)
	_capture_mouse()
	_ucus_yardimi(6.0)
	hud.set_objective(tr("UI_OBJ43O_SUR"), _sur_onu(), 0.0)


func _sur_onu() -> Vector3:
	return _gy(Vector3(2.0, 0, 352.0)) + Vector3(0, 40.0, 0)


## Uçuş sürerken konuşuldu: kuş varmadan sıradaki adıma geçilmez
func _ucus_bitsin(kala := 0.0) -> void:
	while drone.auto_target != Vector3.INF and drone.global_position.distance_to(drone.auto_target) > kala:
		await get_tree().physics_frame


## Kumanda el değiştirirken ekran kapalı: kuş ordugâhın üstünde, burnu orduya dönük bekler. Oyuncu onu surların önünde ya da
## şehrin içinde bıraktıysa Sultan'ın ilk uçuşu geri geri, dakikalarca sürüyordu; surlara zaten dönük olduğu için de
## "Surlara dönmek istiyorum" sözünde tam tur atıp aynı görüntüye geliyordu.
func _kus_ordu_ustune() -> void:
	drone.auto_target = Vector3.INF
	drone.vel = Vector3.ZERO
	if drone.global_position.z > 100.0 or drone.altitude() < 20.0:
		drone.global_position = _gy(CAULDRON + Vector3(6.0, 0, 8.0)) + Vector3(0, 31.0, 0)
	var d := WALLS_AT - drone.global_position
	drone.yaw = atan2(d.x, d.z)
	drone.pitch = deg_to_rad(-14.0)


## Yarım tur: burnu ordudan surlara gelir
func _surlara_don() -> void:
	var d := WALLS_AT - drone.global_position
	await _spin(PI + angle_difference(drone.yaw + PI, atan2(-d.x, -d.z)), 1.9)


## Sultan şehri görür: oyuncu kuşu surların önüne, gediğe, surun üstünden şehrin içine götürür; Nihat pili gevşetir
## (görüntü karlanır). Her söz, sözünü ettiği yer kadrajdayken başlar.
func _sultan_sees() -> void:
	phase = "see"
	var front := _sur_onu()
	await _until(func(): return _hdist(drone.global_position, front) < 85.0 or drone.global_position.z > 290.0, front, WALLS_AT, 14.0)
	# İşaret yüksekte: 6 m'deydi, ona uçan kuş okçuların menziline iniyor, "kimse bakmıyor" sözleri atlanıyordu
	var gedik := _gy(Vector3(24.0, 0, 400.0)) + Vector3(0, 30.0, 0)
	hud.set_objective(tr("UI_OBJ43O_GEDIK"), gedik, 0.0)
	drone.hiz_kat = 0.8            # söz bitmeden sur geride kalmaz
	await hud.say("SPK_FATIH", "D43O_F_VIEW1")
	await hud.say("SPK_ZAGANOS", "D43O_Z_VIEW1")
	drone.hiz_kat = 1.5
	await _until(func(): return _hdist(drone.global_position, gedik) < 62.0 and _bakiyor(gedik, 32.0),
		_gy(Vector3(24.0, 0, 352.0)) + Vector3(0, 40.0, 0), gedik, 14.0)
	drone.hiz_kat = 0.5            # Sultan bakarken kuş ağırlaşır: söz bitmeden gedik geride kalmaz
	var ic := _gy(Vector3(20.0, 0, 475.0)) + Vector3(0, 38.0, 0)
	hud.set_objective(tr("UI_OBJ43O_SEHIR"), ic, 0.0)
	await hud.say("SPK_FATIH", "D43O_F_VIEW2")
	drone.hiz_kat = 1.3
	await _until(func(): return drone.global_position.z > 376.0, ic, _gy(Vector3(20.0, 0, 560.0)), 10.0)
	# Surdakiler az önce kuşa ok attıysa ya da kuş suru çoktan geçtiyse "kimse bakmıyor, kuş sanıyorlar" denmez
	if defense._spotted == 0 and drone.global_position.z < 432.0:
		drone.hiz_kat = 0.8
		await hud.say("SPK_FATIH", "D43O_F_OVER")
		await hud.say("SPK_TOLGA", "D43O_T_OVER")
		drone.hiz_kat = 1.3
	await hud.say("SPK_FATIH", "D43O_F_FENCE2")
	await _until(func(): return drone.global_position.z > 450.0, ic, _gy(Vector3(20.0, 0, 560.0)), 10.0)
	hud.set_objective("")
	await hud.say("SPK_FATIH", "D43O_F_VIEW3")
	# Nihat pili gevşetir
	await _nihat_yaklas()
	drone.set_static(0.65)
	Audio.sfx("radio_static", -10.0)
	await hud.say("SPK_FATIH", "D43O_F_STATIC")
	var pick := await hud.choose(["UI_C43O_ST_A", "UI_C43O_ST_B", "UI_C43O_ST_C"], 0.0, 1 if GameState.autotest_variant == "bad" else 0)
	match pick:
		0:
			await hud.say("SPK_FATIH", "D43O_F_ST_A")
		1:
			bad += 1
			await hud.say("SPK_FATIH", "D43O_F_ST_B")
		_:
			bad += 1
			await hud.say("SPK_ZAGANOS", "D43O_Z_ST_C")
	await hud.say("SPK_NIHAT", "D43O_N_STATIC")
	# Görüntü kumandadan çekilir; kuş surların önünde kalır (tespit karesi onunla çekilir), otağa dönüş fotoğraftan sonra
	drone.set_static(0.15)
	drone.pilot(false)
	drone.auto_target = Vector3.INF
	drone.sapma = 0.0
	drone.hiz_kat = 1.0
	_yardim_kapat()
	_view_drone(false)


func _photo_phase() -> void:
	phase = "photo"
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	# Sultan kumandanın ekranına eğilmiş, kuşun gözünden bakıyor (kumanda onda; Tolga'nın elinde yalnız Tespit makinesi)
	fatih.face_toward(_gy(WALLS_AT))
	player.frozen = false
	hud.say_chain([["SPK_NIHAT", "D43O_N_PHOTO"]])
	_capture_mouse()
	# Hedef Sultan'ın göğsündeki kumanda (ayak ucuydu: yüzüne ya da kumandaya bakınca vizör açılmıyordu)
	var gogus := Node3D.new()
	fatih.add_child(gogus)
	gogus.position = Vector3(0, 1.4, 0)
	hud.set_objective(tr("UI_OBJ43O_PHOTO"), gogus, 0.0)
	cam = TespitCam.new(player, hud, gogus, "siege43o")
	hud.add_child(cam)
	cam.max_dist = 14.0
	cam.cone_deg = 22.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # Sultan kumandanın başında durur: iş kendiliğinden kapanmaz
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	player.frozen = true
	# Sultan kuşu otağın önüne geri yollar (fotoğraftan sonra). Şehrin içlerine uçulduysa yolun çoğu görünmeden alınır:
	# z 900'den dönüş 40 sn sürüyor, oyuncu Sultan'ın önünde donuk bekliyordu
	var uz := (drone.global_position - _gy(STAGE)) * Vector3(1, 0, 1)
	if uz.length() > 150.0:
		var q := _gy(STAGE) + uz.normalized() * 135.0
		drone.global_position = Vector3(q.x, CampDay.height(q.x, q.z) + 30.0, q.z)
		drone.vel = Vector3.ZERO
	drone.fly_to(_gy(STAGE) + Vector3(0.0, 6.0, 4.0), 22.0)


## Sultan Urban'a "yüz tane yap" der; Tolga son bir uçuş ister ve kuşu Kadri'nin kazanının üstüne getirir.
func _last_flight() -> void:
	phase = "last"
	player.frozen = false      # kuş dönerken huzurda gezinerek dinlenir
	hud.set_objective(tr("UI_OBJ43O_LAST"), fatih, 2.2)
	await hud.soz_akisi([["SPK_FATIH", "D43O_F_URBAN"], ["SPK_URBAN", "D43O_U_URBAN"], ["SPK_NIHAT", "D43O_N_06"], ["SPK_TOLGA", "D43O_T_LAST"],
		["SPK_FATIH", "D43O_F_LAST"]], {"konusan": fatih, "menzil": 11.0})
	hud.set_objective("")
	player.frozen = true
	if player.global_position.distance_to(fatih.global_position) > 3.0:
		await Stage.walk_player(player, fatih.global_position, 2.2, fatih.global_position + Vector3(0, 1.5, 0), 5.0)
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	await _ucus_bitsin()      # kuş dönerken konuşuldu (25 sn sessiz bekleniyordu)
	fatih.face_toward(player.global_position)
	await _give_remote(false)
	drone.set_static(0.0)
	drone.battery = 24.0      # oyalanan oyuncunun pili burada bitmiş oluyor, son uçuş ilk karede kapanıyordu
	drone.drain = 0.45
	drone.pilot(true)
	_view_drone(true)
	_capture_mouse()
	_ucus_yardimi(6.0)
	var over := _gy(CAULDRON) + Vector3(0, 3.2, 0)
	# "Kuş size ordunuzu tepeden göstersin": önce üç birliğin sancağı, sonra kazan. Pil azalırsa doğru kazana dönülür
	var no := 0
	var beacon := _sancak_hedefi(0)
	var miss := GameState.autotest_variant == "miss"
	var t := 0.0
	var reached := false
	while true:
		await get_tree().physics_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_physics_process_delta_time()
		if GameState.autotest and drone.auto_target == Vector3.INF and t > 0.3:
			var git: Vector3 = over if no >= SANCAKLAR.size() else _gy(SANCAKLAR[no]) + Vector3(0, 9.0, 0)
			drone.fly_to(git if not miss else _gy(Vector3(24.0, 0, -30.0)) + Vector3(0, 8.0, 0), 12.0)
		if no < SANCAKLAR.size():
			var gecti := not miss and _hdist(drone.global_position, SANCAKLAR[no]) < 5.5
			if gecti or drone.battery <= 13.0:
				beacon.queue_free()
				if gecti:
					Audio.sfx("war_cry", -16.0)
					_bakan[no].set_activity("goge_isaret")
				no = no + 1 if gecti and drone.battery > 13.0 else SANCAKLAR.size()
				if no < SANCAKLAR.size():
					beacon = _sancak_hedefi(no)
				else:
					hud.set_objective(tr("UI_OBJ43O_CAULDRON"), _gy(CAULDRON) + Vector3(0, 1.2, 0), 0.0)
					beacon = _beacon(_gy(CAULDRON))
		elif _hdist(drone.global_position, CAULDRON) < 1.8 and drone.altitude() < 14.0:      # sancakların üstünden 9-11 m'de gelinir
			reached = true
			break
		if drone.battery <= 0.0 or t > (14.0 if miss else (45.0 if GameState.autotest else 70.0)):
			break
	hud.set_objective("")
	_yardim_kapat()
	beacon.queue_free()
	if reached:
		# Nihat pili çeker; kuş kazana düşer. Ekran karlanır, mutfaktan bakılır: kuş kazanın üstünde asılı, yanında Nihat'ın
		# titreşimi; pil çıkınca kuş gözün önünde düşer (düşüşün son 0,4 sn'si görünüyordu)
		Audio.sfx("radio_beep", -6.0, 0.7)
		drone.auto_target = Vector3.INF
		drone.vel = Vector3.ZERO
		drone.pilot(false)
		_view_drone(true)
		drone.set_static(0.6)
		await get_tree().create_timer(0.35, false).timeout
		_view_drone(false)
		var ust := _gy(CAULDRON) + Vector3(-0.3, 4.6, 0)      # mutfak saçağının kenarından uzak
		if drone.global_position.distance_to(ust) > 3.0:
			drone.global_position = ust + (drone.global_position - ust).limit_length(2.0)
		_cut_to_kitchen()
		var kt := create_tween()
		kt.tween_property(drone, "global_position", ust, 0.5).set_trans(Tween.TRANS_SINE)
		_ghost_at(ust + Vector3(0.75, -1.45, 0.35), 1.5, false)
		_golge_uzan(1.0, ust)
		_kazana_yuru()
		await get_tree().create_timer(0.85, false).timeout
		_cut_izle()
		await _dusur(3.0)
		soup = true
		_soup_fx()
		preload("res://scripts/ui/tutanak.gd").yaz("dron", 1.6)
		await get_tree().create_timer(0.6, false).timeout
		kadri.face_toward(_gy(CAULDRON))
		kadri.emote("surprise")
		await hud.say("SPK_KADRI", "D43O_K_SOUP")
		_view_drone(false)
		await _kazan_basina()
		fatih.emote("laugh")
		await hud.say("SPK_FATIH", "D43O_F_SOUP")
		await _urban_kepce()
		await hud.say("SPK_URBAN", "D43O_U_SOUP")
		_urban_birak()
	else:
		# Yetişemedi: Nihat kuşu havada görünmez taşır; ordugâh cin sanar
		bad += 1
		drone.kill()
		drone.pilot(false)
		_view_drone(false)
		await get_tree().create_timer(0.3, false).timeout
		drone.set_physics_process(false)
		var to := _gy(OTAG + Vector3(-18.0, 0, 6.0)) + Vector3(0, 3.0, 0)
		# Kuş olduğu yerden (ışınlanmadan) süzülür; Nihat altından tutar, hayalet taşıma süresince görünür kalır
		_ghost_at(drone.global_position - Vector3(0, 1.8, 0), 4.5, false)
		_golge_uzan(3.4, drone.global_position)
		player.face(drone.global_position)
		var tw := create_tween()
		tw.tween_property(drone, "global_position", to, 4.0)
		tw.parallel().tween_property(nihat, "global_position", to - Vector3(0, 1.8, 0), 4.0)
		await hud.say("SPK_ZAGANOS", "D43O_Z_FLOAT")
		await hud.say("SPK_NIHAT", "D43O_N_FLOAT")
		if tw.is_running():
			await tw.finished
		drone.visible = false
		nihat.visible = false


## Sıradaki sancak: ışık sütunu, işaret ve sayaç
func _sancak_hedefi(no: int) -> Node3D:
	hud.set_objective(tr("UI_OBJ43O_SANCAK") % no, _gy(SANCAKLAR[no]) + Vector3(0, 5.0, 0), 0.0)
	return _beacon(_gy(SANCAKLAR[no]))


## Mutfak karesi sürerken Sultan, Zağanos, Urban ve iki muhafız kazana doğru yola çıkar
func _kazana_yuru() -> void:
	var l: Array[Person] = [fatih, zaganos, urban, muhafizlar[0], muhafizlar[1]]
	for i in l.size():
		if GameState.autotest:
			l[i].global_position = _gy(KAZAN_YER[i])
		else:
			_yuru(l[i], KAZAN_YOL.slice(0, 2), 2.6 - 0.12 * i)


## Kuşa bakmaya herkes kazanın başına gelir; oyuncu da kendi koşar. F_SOUP ve U_SOUP kazanın başında söylenir (Urban kuşu
## 45 m öteden görmeden anlatıyordu)
func _kazan_basina() -> void:
	_hold_remote(false)      # kuş çorbada: kumanda cebe girer, el boş yumruk kalmaz
	var l: Array[Person] = [fatih, zaganos, urban, muhafizlar[0], muhafizlar[1]]
	if GameState.autotest:
		player.global_position = _gy(Vector3(-18.3, 0, -7.5)) + Vector3(0, 0.05, 0)
	else:
		# Mutfak karesi sürerken yolun yarısını almışlardır
		for i in l.size():
			var yer := _gy(Vector3(-11.0 + 1.3 * i, 0, -29.0 - 0.35 * i))
			if l[i].global_position.z < yer.z:
				l[i].global_position = yer
			_yuru(l[i], KAZAN_YOL.slice(3) + [KAZAN_YER[i]], 2.7 - 0.08 * i)
		player.frozen = false
		_capture_mouse()
		player.face(fatih.global_position + Vector3(0, 1.4, 0))
		hud.set_objective(tr("UI_OBJ43O_KAZANA"), _gy(CAULDRON) + Vector3(0, 2.0, 0), 0.0)
		var t := 0.0
		while true:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			t += get_process_delta_time()
			var geldi := _hdist(fatih.global_position, KAZAN_YER[0]) < 0.6 and _hdist(urban.global_position, KAZAN_YER[2]) < 0.6
			if t > 22.0 and not geldi:      # yolda biri takıldıysa
				for i in l.size():
					l[i].set_meta("yuru_no", int(l[i].get_meta("yuru_no", 0)) + 1)
					if l[i].has_meta("yuru_w") and is_instance_valid(l[i].get_meta("yuru_w")):
						(l[i].get_meta("yuru_w") as Node).queue_free()
					l[i].global_position = _gy(KAZAN_YER[i])
				geldi = true
			if geldi and _hdist(player.global_position, CAULDRON) < 6.0:
				break
		hud.set_objective("")
	for p: Person in l:
		p.face_toward(_gy(CAULDRON))
	kadri.face_toward(_gy(CAULDRON))


var _kepce: Node3D
var _parca: Node3D


## Erimiş motor ve bükülmüş kol
func _erimis_parca() -> Node3D:
	var pc := Node3D.new()
	var o := preload("res://scripts/level/ofis.gd").new()
	var is_ := Color("1d1a17")
	o.torna(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), [[0.0, 0.0], [0.040, 0.003], [0.043, 0.023], [0.031, 0.050], [0.0, 0.054]], is_, 14, "parlak")
	o.boru(Vector3(0.0, 0.030, 0.0), Vector3(0.08, 0.075, 0.03), 0.012, is_.lightened(0.08), "mat", 8)
	o.boru(Vector3(0.08, 0.075, 0.03), Vector3(0.19, 0.05, 0.08), 0.010, is_.lightened(0.08), "mat", 8)
	o.kur(pc)
	return pc


## Urban kepçeyi kazana daldırır, erimiş çarkı çıkarır, eline alıp Sultan'a gösterir; kepçe kazanda kalır
func _urban_kepce() -> void:
	urban.face_toward(_gy(CAULDRON))
	_kepce = urban.give_tool("ladle", {"aim": _gy(CAULDRON) + Vector3(-0.1, 1.2, 0.0), "aim_world": true})
	if _kepce == null:
		return
	await get_tree().create_timer(0.1 if GameState.autotest else 1.5, false).timeout
	Audio.sfx("splash", -14.0)
	var kalan := _kepce.duplicate() as Node3D
	add_child(kalan)
	kalan.global_transform = _kepce.global_transform
	kalan.create_tween().tween_property(kalan, "global_position:y", kalan.global_position.y - 0.12, 0.3)
	urban.set_activity("")      # elindeki alet bununla bırakılır
	_parca = _erimis_parca()
	urban.hold_item(_parca, false, false)
	urban.face_toward(fatih.global_position.lerp(player.global_position, 0.35))
	await get_tree().create_timer(0.1 if GameState.autotest else 0.6, false).timeout


## Parçayı kazana geri bırakır (kalanı Nihat çıkaracak: D43O_N_END_SOUP)
func _urban_birak() -> void:
	urban.face_toward(_gy(CAULDRON))
	if not is_instance_valid(_parca):
		return
	await get_tree().create_timer(0.05 if GameState.autotest else 0.5, false).timeout
	var bas := _parca.global_position if is_instance_valid(_parca) else urban.global_position + Vector3(0, 1.2, 0)
	urban.release_item()
	var p := _erimis_parca()
	add_child(p)
	p.global_position = bas
	var son := _gy(CAULDRON) + Vector3(-0.1, 1.0, 0.0)
	var tw := p.create_tween()
	tw.tween_method(func(u: float) -> void: p.global_position = bas.lerp(son, u) + Vector3(0, sin(u * PI) * 0.35, 0), 0.0, 1.0, 0.5)
	await tw.finished
	p.queue_free()
	Audio.sfx("splash", -16.0)


func _end_talk() -> void:
	phase = "end"
	_outcome = "43O.2" if bad >= BAD_LIMIT else "43O.1"
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	if _outcome == "43O.1":
		player.frozen = false
		fatih.face_toward(player.global_position)
		await hud.say_chain([["SPK_FATIH", "D43O_F_END_OK"], ["SPK_FATIH", "D43O_F_END_OK2"]])
		_otaga_don()
		hud.set_objective(tr("UI_OBJ43O_CADIR"), _gy(CADIRIM) + Vector3(0, 1.4, 0))      # telsiz yürürken dinlenir; yol çadırda sürer
	else:
		player.frozen = true
		player.face(fatih.global_position + Vector3(0, 1.5, 0))
		await hud.say("SPK_ZAGANOS", "D43O_Z_END_BAD")
		_muhafizlar_gelsin()      # emir sözüyle birlikte yürürler
		await hud.say("SPK_FATIH", "D43O_F_END_BAD")
		await _chained()
	Audio.sfx("radio_static", -14.0)
	await hud.say_chain([["SPK_NIHAT", "D43O_N_END_SOUP" if soup else "D43O_N_END"],      # çorbada eriyen kuşun kalanı
		["SPK_TOLGA", "D43O_T_END"], ["SPK_NIHAT", "D43O_N_END2"]])
	hud.set_objective("")
	player.frozen = true


## İş bitti: Sultan, Zağanos ve muhafızlar otağa döner (kazanın başı Kadri'ye kalır); Urban dökümhanesine
func _otaga_don() -> void:
	if not soup or GameState.autotest:
		return
	var geri: Array = KAZAN_YOL.duplicate()
	geri.reverse()
	var l: Array[Person] = [fatih, zaganos, muhafizlar[0], muhafizlar[1]]
	var yer: Array = [FATIH_KAPI, ZAGANOS_KAPI, MUHAFIZ[0], MUHAFIZ[1]]
	for i in l.size():
		_yuru(l[i], geri + [yer[i]], 1.5 - 0.06 * i)
	_yuru(urban, geri.slice(0, 5) + [Vector3(-6.8, 0, -24.5)], 1.3)


func _muhafizlar_gelsin() -> void:
	for i in 2:
		_yuru(muhafizlar[i], [player.global_position + _sag() * (-0.95 if i == 0 else 0.95) + _ileri() * 0.3], 2.0)


func _ileri() -> Vector3:
	return -Basis(Vector3.UP, player.rotation.y).z


func _sag() -> Vector3:
	return Basis(Vector3.UP, player.rotation.y).x


## Görev bitti, oyuncu serbest (açık dünya yolu). 43O.1: ordugâhın yan işleri açılır; Urban hâlâ otağda, pazarlığı kapalıdır.
## 43O.2: gece, Tolga aranıyor: yan iş yok; saatler önce otağın önünde duran Sultan, Zağanos ve Urban çekilmiştir.
func _yolda_serbest(_m: Node) -> void:
	if _outcome == "43O.2":
		for p: Person in [fatih, zaganos, urban, muhafizlar[0], muhafizlar[1]]:
			p.visible = false
			p.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		day.nokta_ac("urban", false)
		day.nokta_ac("mg:haggle_urban", false)
	if not (YOL.satir().get("icerik", []) as Array).is_empty():
		day.serbest_ac(self)


func _end_chapter() -> void:
	player.frozen = true
	_hold_remote(false)                  # bölüm bitti: kumanda Tolga'nın kamerasında kalmasın (HELDAUDIT)
	GameState.set_outcome(43, _outcome)
	# Kazana düşmeden (yetişilemedi) alınan kuş: "kazanda eridi" değil, ordugâh cin dedi
	var note := "SIEGE_NOTE_43O_%s" % _outcome.split(".")[1]
	if _outcome == "43O.1" and not soup:
		note = "SIEGE_NOTE_43O_1B"
	Siege.record(43, _photo, note)
	await Siege.show_page(hud, 43)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	if YOL.dugum():
		YOL.dugum().serbest.connect(_yolda_serbest, CONNECT_ONE_SHOT)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(43)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


# ================================================================ yardımcılar

func _on_focus(id: String) -> void:
	if phase == "oku" and id in ["kutu", "drone"]:
		hud.set_prompt(tr("UI_PROMPT43O_READ"))
		return
	hud.set_prompt(GameState.tr_pad("UI_PROMPT43O_POWER") if phase == "power" and id == "drone" else "")


func _on_interact(id: String) -> void:
	if phase == "oku" and id in ["kutu", "drone"]:
		phase = "box"
	elif phase == "power" and id == "drone":
		_power_on()


func _power_on() -> void:
	if phase != "power":
		return
	phase = "fly"
	hud.set_prompt("")
	hud.set_objective(tr("UI_OBJ43O_YANINDA"), fatih, 2.2)      # "Kuşu çalıştır" yapıldı: söz bitene dek ekranda kalmaz
	drone.power(true)
	_hold_remote(true)
	Audio.sfx("radio_beep", -8.0)


## Kumandanın modeli (Tolga'nın birinci şahıs kumandasıyla aynı görünüş): Sultan'ın elinde tutulur.
func _remote_model() -> Node3D:
	var r := Node3D.new()
	Props.box(r, Vector3(0.2, 0.025, 0.1), Vector3.ZERO, Color("3a3c42"))
	Props.box(r, Vector3(0.12, 0.004, 0.07), Vector3(0, 0.014, -0.005), Color("1a2a3a"), Vector3.ZERO, 0.6)
	for sx in [-0.075, 0.075]:
		Props.cyl(r, 0.007, 0.03, Vector3(sx, 0.025, 0.02), Color("1e1e22"), Vector3.ZERO, 6)
	Props.cyl(r, 0.003, 0.12, Vector3(-0.08, 0.06, -0.04), Color("6a6e74"), Vector3(20, 0, 0), 4)
	r.scale = Vector3.ONE * 1.7          # Sultan'ın elinde uzaktan da seçilsin
	if EsyaModel.k38_el(r, "dron_kumandasi") != null:
		r.scale = Vector3.ONE * 1.25      # G38: gerçek kumanda boyu (~25 cm); ilkel levha seçilsin diye 1,7 katıydı
	Props.strip_outlines(r)
	return r


## Kumanda el değiştirir: to_fatih ise Tolga uzatır ve Sultan alır (göğsünün önünde, ekranına eğik); değilse Sultan
## geri verir ve kumanda yeniden Tolga'nın elindedir.
## Kumanda el değiştirmeden Tolga Sultan'a kol boyuna yürür (5,7 m öteden uçuyordu, WARN_FLY_ITEM). "Ver kumandayı"
## sözünden önce de çağrılır: söz 6.6 m öteden söyleniyordu (sahneleme raporu SAYDIST).
func _close_gap() -> void:
	var gap := Vector2(fatih.global_position.x - player.global_position.x, fatih.global_position.z - player.global_position.z).length()
	if gap > 1.8:
		var to := _gy(player.global_position.move_toward(fatih.global_position, gap - 1.4)) + Vector3(0, 0.05, 0)
		var wt := create_tween()
		wt.tween_property(player, "global_position", to, 0.05 if Handover.instant() else minf(2.4, (gap - 1.4) / 1.4))
		await wt.finished
		player.face(fatih.global_position + Vector3(0, 1.3, 0))


func _give_remote(to_fatih: bool) -> void:
	await _close_gap()
	if to_fatih:
		# Tolga uzatır, kumanda Sultan'ın eline geçer (eskiden Tolga'nın elinde silinip Sultan'ın elinde beliriyordu)
		_hold_remote(false)
		await Handover.pass_to(self, player, fatih, _remote_model(), true)      # okuma tutuşu: ekranına eğik; dönmez (4,5 sn'de bir tur atıyordu)
	else:
		# Sultan uzatır, kumanda Tolga'nın eline gelir
		var from := fatih.global_position + Vector3(0, 1.25, 0)
		if fatih.rig and is_instance_valid(fatih.rig._held):
			from = fatih.rig._held.global_position
		fatih.release_item()
		var m := _remote_model()
		add_child(m)
		m.global_position = from
		var dest := player.camera.global_transform * Vector3(0.08, -0.25, -0.5)
		Handover.audit_distance(fatih, from, dest)
		var tw := create_tween()
		tw.tween_property(m, "global_position", dest, 0.05 if Handover.instant() else 0.4).set_trans(Tween.TRANS_SINE)
		await tw.finished
		m.queue_free()
		_hold_remote(true)
	Audio.sfx("cloth", -10.0)
	await get_tree().create_timer(0.5, false).timeout


## Sultan kumandayı başının üstüne kaldırır (yanlış "yükselme" cevabı), sonra indirir.
func _raise_remote() -> void:
	var rig := fatih.rig
	if rig == null or rig.arm_r == null:
		await get_tree().create_timer(1.0, false).timeout
		return
	var arm0: Vector3 = rig.arm_r.rotation
	var tw := fatih.create_tween()
	tw.tween_property(rig.arm_r, "rotation", Vector3(-2.9, 0, -0.15), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.1)
	tw.tween_property(rig.arm_r, "rotation", arm0, 0.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.0, false).timeout


## Kötü son: Zağanos'un iki askeri Tolga'yı kollarından tutar, bileklere zincir vurulur; karartma; nöbetçi çadırının
## arkasında, direğe zincirli Tolga. Görünmez Nihat zinciri çözer (zincir yere düşer), ikisi oradan sessizce uzaklaşır.
func _chained() -> void:
	_hold_remote(false)                  # kumanda Tolga'nın elinden alınır
	var bek := 0.0
	while bek < (0.2 if GameState.autotest else 3.0) and muhafizlar.any(func(g: Person): return _hdist(g.global_position, player.global_position) > 1.6):
		await get_tree().process_frame
		if not get_tree().paused:
			bek += get_process_delta_time()
	for g in muhafizlar:
		g.face_toward(player.global_position)
	# Bileklere zincir: birinci şahıs kameranın altında iki demir halka ve aradaki zincir
	var cuffs := Node3D.new()
	player.camera.add_child(cuffs)
	cuffs.position = Vector3(0, -0.42, -0.55)
	for sx in [-0.13, 0.13]:
		var ring := Props.cyl(cuffs, 0.055, 0.05, Vector3(sx, 0, 0), Color("4a4846"), Vector3(0, 0, 90), 10)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		Props.box(cuffs, Vector3(0.045, 0.018, 0.018), Vector3(-0.09 + k * 0.045, -0.03 - 0.02 * sin(k * 0.8), 0), Color("5a5856"),
			Vector3(0, 0, 35 if k % 2 == 0 else -35))
	Props.strip_outlines(cuffs)
	var el_vardi := player._hand_shown
	if EsyaModel.k38_el(cuffs, "pranga") != null:      # G38: dövme demir halkalar iki bileğin üstünde, zincir arada
		cuffs.position = Vector3(0, -0.33, -0.6)
		player.show_remote(true)
		player.iki_tut(Vector3(-0.12, -0.31, -0.68), Vector3.UP, Vector3(0.12, -0.31, -0.68), Vector3.UP)
	Audio.sfx("chop", -8.0)
	await get_tree().create_timer(1.4, false).timeout
	await hud.fade_to(1.0, 1.0)
	day.make_night()          # birkaç saat sonra: gece (gündüz ışığında zincir sahnesi olmasın)
	# Nöbetçi çadırının arkası, birkaç saat sonra: direk, yerdeki zincir; Sultan ve otağ görüş dışında
	for g in muhafizlar:
		g.visible = false
		g.process_mode = Node.PROCESS_MODE_DISABLED
	var spot := _gy(Vector3(-24.0, 0, -30.0))
	var post := Props.cyl(self, 0.12, 2.4, spot + Vector3(0, 1.2, -0.5), Color("5a4026"), Vector3.ZERO, 8)
	post.set_meta("no_audit", true)
	player.global_position = spot + Vector3(0, 0.05, 0.3)
	player.face(spot + Vector3(-6.0, 1.0, -2.0))
	await hud.card([[tr("UI_43O_CHAINED"), 30, Color("f2e6c9")]], 2.2)
	hud.clear_card()
	await hud.fade_to(0.0, 0.8)          # Nihat ekran açıkken konuşur (siyah ekranda çalıyordu, WARN_SAY_ON_FADE)
	await hud.say("SPK_NIHAT", "D43O_N_END_BAD")
	# Zincir çözülür: halkalar bileklerden düşer, yerde kalır
	if cuffs.has_node("GModel"):
		player.release_both()
		player.show_remote(el_vardi)
	cuffs.queue_free()
	Audio.sfx("chop", -10.0)
	for k in 6:
		Props.box(self, Vector3(0.07, 0.025, 0.03), spot + Vector3(-0.2 + k * 0.07, 0.02, 0.6), Color("4a4846"), Vector3(0, k * 40.0, 0))
	_ghost_at(spot + Vector3(0.9, 0, 0.6))
	await get_tree().create_timer(0.8, false).timeout


## Tolga'nın elinde kumanda (Büro grisi, iki çubuk, ekranlı): birinci şahıs kameranın sağ altında.
func _hold_remote(on: bool) -> void:
	# Kumanda elde: sol el kenarından tutar, eldeki eşya cebe girer (eskiden kameraya asılı, elsiz havada duruyordu)
	if not on:
		if is_instance_valid(_remote):
			_remote.queue_free()
		_remote = null
		return
	if _remote == null:
		_remote = Node3D.new()
		_remote.position = Vector3(0.08, -0.25, -0.5)
		_remote.rotation_degrees = Vector3(32, -10, 0)
		_remote.scale = Vector3.ONE * 0.75
		Props.box(_remote, Vector3(0.2, 0.025, 0.1), Vector3.ZERO, Color("3a3c42"))
		Props.box(_remote, Vector3(0.12, 0.004, 0.07), Vector3(0, 0.014, -0.005), Color("1a2a3a"), Vector3.ZERO, 0.6)
		for sx in [-0.075, 0.075]:
			Props.cyl(_remote, 0.007, 0.03, Vector3(sx, 0.025, 0.02), Color("1e1e22"), Vector3.ZERO, 6)
		Props.cyl(_remote, 0.003, 0.12, Vector3(-0.08, 0.06, -0.04), Color("6a6e74"), Vector3(20, 0, 0), 4)
		Props.strip_outlines(_remote)
		if EsyaModel.k38_el(_remote, "dron_kumandasi") != null:      # G38
			_remote.scale = Vector3.ONE * 0.9
		player.hold_model(_remote)


## Oyuncu uçarken koşul sağlanana dek bekler; otomatik testte dronu hedefe kendisi götürür.
var _fence_joked := false


## Test (--autotest=dive): kuş surun üstüne alçalır, savunucular canlanıp ateş eder; üç isabette acil yükseliş
func _dive_test() -> void:
	var low := _gy(Vector3(20.0, 0, 425.0)) + Vector3(0, 14.0, 0)
	await drone.fly_to(low, 14.0, low + Vector3(0, -6.0, 30.0))
	drone.auto_target = Vector3.INF
	var t := 0.0
	var men := 0
	while t < 40.0 and defense.hits < 3 and not defense._lifting:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if defense.crowd:
			men = maxi(men, defense.crowd.men.size())
	while defense._lifting:
		await get_tree().physics_frame
	print("DIVE men=%d lifted=%s alt=%.0f t=%.0f" % [men, str(drone.altitude() > 30.0), drone.altitude(), t])
	if men == 0:
		print("WALKTHRU 43o dive: surun üstünde canlanan savunucu yok")


func _until(cond: Callable, auto_to: Vector3, auto_face := Vector3.INF, auto_hiz := 10.0) -> void:
	var t := 0.0
	while not cond.call():
		await get_tree().physics_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_physics_process_delta_time()
		if GameState.autotest and drone.auto_target == Vector3.INF:
			drone.fly_to(auto_to, auto_hiz, auto_face)
		# Şehrin içine uzak uçuş pili bitirip bölümü kilitlemesin: oyuncunun uçtuğu aşamalarda yedek %25 kalır
		# (son uçuşta pil zaten bilerek kısılır)
		drone.battery = maxf(drone.battery, 25.0)
		# Şehrin kıyısına ya da 60 m tavana dayanınca Tolga bir kez açıklar
		if drone.fenced and drone.piloted and not _fence_joked:
			_fence_joked = true
			hud.bark("SPK_TOLGA", "D43O_T_FENCE", 3.0)
		if t > 240.0:
			break
	drone.auto_target = Vector3.INF


var _yardim_no := 0

## Uçuş tuşları bir süre yazar, sonra kapanır (bütün uçuş boyunca görüşün ortasında duruyordu)
func _ucus_yardimi(sn: float) -> void:
	_yardim_no += 1
	var no := _yardim_no
	hud.set_prompt(GameState.tr_pad("UI_DRONE_HELP"))
	await get_tree().create_timer(sn, false).timeout
	if no == _yardim_no:
		hud.set_prompt("")


func _yardim_kapat() -> void:
	_yardim_no += 1
	hud.set_prompt("")


func _facing_walls() -> bool:
	return _bakiyor(WALLS_AT, 35.0)


## Kuşun gözü noktaya dönük mü (yatayda, derece)
func _bakiyor(p: Vector3, derece: float) -> bool:
	var fwd := -drone.cam.global_transform.basis.z
	var to := p - drone.global_position
	return absf(Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z))) < deg_to_rad(derece)


## Kumandanın ekranı (kuşun gözü) açılır ya da oyuncunun gözüne dönülür; ekrandayken Tolga'nın fesinin kenarı gizlenir.
func _view_drone(on: bool) -> void:
	drone.feed(on)
	hud.fez.visible = not on and bool(GameState.flags.get("fez", true))
	if not on:
		player.camera.make_current()


## Dronun kamerasından da görünen işaret: yerden yükselen yumuşak altın ışık. Kenarı ve tepesi erir, kuş yaklaşınca açılır
## (düz sarı boruydu: yakından bütün ekranı kapatıyor, dibindeki sancağı ve kazanı örtüyordu)
func _beacon(at: Vector3) -> Node3D:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
varying float boy;
void vertex() { boy = UV.y; }
void fragment() {
	float kenar = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float tepe = smoothstep(0.0, 0.55, boy);
	float uzak = smoothstep(4.0, 16.0, length(VERTEX));
	ALBEDO = vec3(1.0, 0.72, 0.22);
	ALPHA = kenar * tepe * uzak * (0.62 + 0.14 * sin(TIME * 2.6 - boy * 9.0));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var cy := CylinderMesh.new()
	cy.top_radius = 0.55
	cy.bottom_radius = 0.55
	cy.height = 26.0
	cy.cap_top = false
	cy.cap_bottom = false
	cy.radial_segments = 24
	var b := MeshInstance3D.new()
	b.mesh = cy
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.set_meta("no_audit", true)
	add_child(b)
	b.global_position = at + Vector3(0, 13.0, 0)
	return b


func _hdist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _spin(angle: float, secs: float) -> void:
	var y0 := drone.yaw
	var tw := create_tween()
	tw.tween_method(func(v: float): drone.yaw = y0 + v, 0.0, angle, secs)
	await tw.finished


func _ghost_at(p: Vector3, secs := 3.5, ground := true) -> void:
	nihat.global_position = Vector3(p.x, CampDay.height(p.x, p.z) if ground else p.y, p.z)
	_golge_bak(player.global_position)
	nihat.visible = true
	_golge_boya()
	if _golge_tw:
		_golge_tw.kill()
	_golge_tw = create_tween()
	_golge_tw.tween_interval(secs)
	_golge_tw.tween_callback(func(): nihat.visible = false)


## Nihat kuşun önünde, havanın titremesi olarak belirir, süzülüp yaklaşır ve elini kuşun gözüne uzatır (~1,2 sn). Kuş
## oyuncunun elinde: titreşim kuşun önüne bağlıdır, dönse de kadrajda kalır.
func _nihat_yaklas() -> void:
	if _golge_tw:
		_golge_tw.kill()
	_golge_mat.set_shader_parameter("strength", 1.3)
	_yardim_kapat()
	nihat.visible = true
	_golge_boya()
	Audio.sfx("cloth", -8.0)
	var t := 0.0
	var uzandi := false
	while t < 1.25:
		var c := drone.cam.global_transform
		var ileri := -c.basis.z
		var o := c.origin + ileri * lerpf(3.8, 0.95, smoothstep(0.35, 1.25, t))
		nihat.global_position = o - Vector3(0, 1.42, 0)
		_golge_bak(c.origin)
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
		if t > 0.4 and not uzandi:
			uzandi = true
			_golge_uzan(0.8)
	nihat.visible = false
	_golge_mat.set_shader_parameter("strength", 0.55)


## Pil çıkar, kuş düşer; durana dek bekler (durduysa hiç beklemez)
func _dusur(max_t: float) -> void:
	drone.kill()
	var t := 0.0
	while not drone.kondu and t < max_t:
		await get_tree().physics_frame
		if not get_tree().paused:      # duraklatmada sayaç akmaz
			t += get_physics_process_delta_time()


## Kesme kamera: kazan, Kadri ve düşen kuş birlikte görünsün.
func _cut_to_kitchen() -> void:
	var c := _gy(CAULDRON)
	cut.global_position = c + Vector3(-4.6, 2.1, 1.8)
	cut.look_at(c + Vector3(0.6, 2.7, 0.2), Vector3.UP)      # kuş kazanın üstünde asılıyken ikisi de kadrajda
	cut.make_current()
	hud.fez.visible = false


## Kesme kamera düşen kuşla birlikte kazana iner
func _cut_izle() -> void:
	var c := _gy(CAULDRON)
	var tw := create_tween()
	tw.tween_method(func(y: float): cut.look_at(c + Vector3(0.6, y, 0.2), Vector3.UP), 2.7, 1.1, 0.6).set_trans(Tween.TRANS_SINE)


func _soup_fx() -> void:
	var c := _gy(CAULDRON) + Vector3(0, 1.1, 0)
	Vfx.splash(self, c, 0.6)
	Audio.sfx("splash", -4.0)
	var tw := create_tween()
	tw.tween_property(drone, "global_position:y", drone.global_position.y - 0.45, 1.2)
	tw.tween_callback(func(): drone.visible = false)


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW43O_TITLE")
	c.nodes = [
		{"id": "box", "key": "FLOW43O_BOX", "pos": Vector2(0.5, 0.1)},
		{"id": "lesson", "key": "FLOW43O_LESSON", "pos": Vector2(0.5, 0.26)},
		{"id": "view", "key": "FLOW43O_VIEW", "pos": Vector2(0.5, 0.42)},
		{"id": "43O.1", "key": "FLOW_43O_1" if soup else "FLOW_43O_1B", "pos": Vector2(0.3, 0.62), "outcome": true},
		{"id": "43O.2", "key": "FLOW_43O_2", "pos": Vector2(0.7, 0.62), "outcome": true},
	]
	c.edges = [["box", "lesson"], ["lesson", "view"], ["view", "43O.1"], ["view", "43O.2"]]
	for k in ["box", "lesson", "view"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH43O_STATS") % [mini(bad, BAD_LIMIT), lessons, int(drone.traveled), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "43O.1", "bad": "43O.2", "miss": "43O.1"}.get(v, "43O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("43", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	ok = ok and drone.traveled > 80.0 and (soup if v == "" else true) and (not soup if v == "miss" else true)
	ok = ok and (lessons == 3 if v == "" else true)
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s çorba=%s ders=%d uçuş=%.0f)" % [expected, _outcome,
			not page.is_empty(), cam != null and cam.done, soup, lessons, drone.traveled])
	print("AUTOTEST %s chapter=43 variant=%s outcome=%s bad=%d lessons=%d soup=%s flown=%.0f battery=%.0f" % [
		"PASS" if ok else "FAIL", v, _outcome, bad, lessons, soup, drone.traveled, drone.battery])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(2.5, false).timeout
	_hazir_kur()
	player.global_position = _gy(PLAYER_AT) + Vector3(0, 0.05, 0)
	player.face(_gy(STAGE) + Vector3(-0.8, 0.9, -1.6))
	await _shot("c43o_01_tent.png")
	drone.power(true)
	_hold_remote(true)
	drone.global_position = _gy(STAGE) + Vector3(0, 2.2, 1.2)
	player.face(drone.global_position)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c43o_02_hover.png")
	drone.global_position = _gy(Vector3(-4.0, 0, -20.0)) + Vector3(0, 9.0, 0)
	drone.yaw = PI
	drone.pitch = deg_to_rad(-40.0)
	drone.pilot(true)
	_view_drone(true)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c43o_03_feed_camp.png")
	drone.cover_lens(true)
	await _shot("c43o_04_hand.png")
	drone.cover_lens(false)
	drone.global_position = _gy(Vector3(2.0, 0, 352.0)) + Vector3(0, 50.0, 0)
	drone.yaw = PI
	drone.pitch = deg_to_rad(-24.0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c43o_05_feed_walls.png")
	drone.set_static(0.6)
	await _shot("c43o_06_static.png")
	drone.set_static(0.0)
	drone.pilot(false)
	_view_drone(false)
	_ghost_at(player.global_position + Vector3(-1.2, 0, -1.6))
	player.face(nihat.global_position + Vector3(0, 1.2, 0))
	await _shot("c43o_07_ghost.png")
	drone.global_position = _gy(CAULDRON) + Vector3(0, 2.0, 0)
	_cut_to_kitchen()
	await _shot("c43o_08_cauldron.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = _gy(STAGE) + Vector3(-3.8, 1.9, 5.2)
	cv.look_at(_gy(STAGE) + Vector3(0.6, 1.5, -3.0), Vector3.UP)
	cv.fov = 60.0
	drone.global_position = _gy(STAGE) + Vector3(0.4, 2.6, 0.8)
	cv.make_current()
	await _shot("c43o_cover.png")
	get_tree().quit()
