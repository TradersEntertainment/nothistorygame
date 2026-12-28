class_name World1453
extends RefCounted
## Tek İstanbul haritası (1453). Bütün kuşatma bölümleri aynı coğrafyanın bir parçasında oynanır; her bölümün ayrıntılı
## "bölge"si (LandWalls kesiti, Blakherna, Haliç kıyısı, Petrion, ...) bu haritada sabit bir yerde durur ve çevresi
## (surların devamı, şehir, ordugâh, Haliç, Galata, Boğaz, Marmara) her bölümde aynı kurulur.
##
## Dünya koordinatları = LandWalls/SiegeField koordinatları: x kara surları boyunca (+x Marmara, −x Haliç), +z ova ve
## ordugâh, −z şehir. Surun ortası (x 0) Lykos vadisi, Aziz Romanos kapısı ve gedik. Ölçek gerçeğin ≈ 1/4,5'i.
##   · Kara surları x −580…+700 (z 0); Blakherna x −700…−580; surun güney ucu Marmara'da (+700, 0).
##   · Haliç: güney (şehir) kıyısı x = −700, Blakherna köşesinden (z +40) ağza (z −1520, Eugenius kulesi); genişlik
##     ~220 m, kuzey kıyı (Galata, Kasımpaşa, Pınarlar Vadisi) x ≈ −920. Haliç'in iç kolu surların dışında +z'ye
##     uzanır; Eyüp güney kıyıda, surların dışında.
##   · Marmara kıyısı (+700, 0)'dan şehrin burnuna (−560, −1700); burnun ötesi Boğaz.
## Bölge dönüşümü (REGIONS): bölgenin yerel koordinatından dünyaya. Bölüm kendi bölgesini yerel koordinatta kurar;
## dünyanın geri kalanı bölge dönüşümünün tersiyle eklenir (build).

const Bekle := preload("res://scripts/veri/bekle.gd")

const HORN_S_X := -700.0          # Haliç'in şehir kıyısı
const HORN_N_X := -920.0          # Haliç'in kuzey (Galata/Kasımpaşa) kıyısı
const HORN_IN_Z := 40.0           # Blakherna köşesi (şehir suru burada Haliç'e iner)
const MOUTH_Z := -1520.0          # Haliç ağzı (zincir)
const TIP := Vector3(-600.0, 0.0, -1720.0)   # şehrin burnu
const SHORE_END_Z := -1660.0      # Haliç kıyısının düz bittiği yer (sonra kıyı buruna döner)
const WALL_N_X := -580.0          # Theodosius surlarının kuzey ucu (Blakherna başlar)

const LANDMARKS := {
	"ayasofya": Vector3(-560.0, 0.0, -1480.0),     # iki kıyıya ~140 m (Haliç ve Marmara)
	"galata_tower": Vector3(-971.2, 0.0, -1330.0),
	"galata_center": Vector3(-1060.0, 0.0, -1340.0),
	"blachernae": Vector3(-640.0, 0.0, -20.0),
	"eugenius": Vector3(-690.0, 0.0, -1525.0),
	"chain_s": Vector3(-700.0, 0.0, -1500.0),
	"chain_n": Vector3(-930.0, 0.0, -1480.0),
	"petrion_gate": Vector3(-700.0, 0.0, -650.0),
	"springs": Vector3(-960.0, 0.0, -900.0),
	"eyup": Vector3(-690.0, 0.0, 250.0),
	"bridge": Vector3(-810.0, 0.0, -90.0),
	"romanos": Vector3(0.0, 0.0, 0.0),
	"hippodrome": Vector3(-470.0, 0.0, -1440.0),   # Ayasofya'nın güneybatısı, Marmara'ya doğru
	"column": Vector3(-470.0, 0.0, -1300.0),       # Konstantin Sütunu (Mese üstünde, batıda)
	"great_palace": Vector3(-560.0, 0.0, -1590.0),
	"apostles": Vector3(-330.0, 0.0, -760.0),      # Havariyun Kilisesi (dördüncü tepe)
	"aqueduct_a": Vector3(-420.0, 0.0, -880.0),    # Bozdoğan Kemeri (Valens): Havariyun'dan üçüncü tepeye
	"aqueduct_b": Vector3(-300.0, 0.0, -980.0),
	"damalis": Vector3(-560.0, 0.0, -2072.0),      # Kız Kulesi adacığı (Asya kıyısının önünde)
	"uskudar": Vector3(-700.0, 0.0, -2240.0),      # Khrysopolis / Üsküdar (Asya yakası)
	# Landmarks1453 (docs/CITY_LIFE.md §2): şehrin 1453'te ayakta olan öteki yapıları
	"aya_irini": Vector3(-640.0, 0.0, -1550.0),    # Ayasofya'nın kuzeydoğusu
	"augustaion": Vector3(-555.0, 0.0, -1405.0),   # Mese'nin başı; Justinianus Sütunu
	"cistern": Vector3(-590.0, 0.0, -1378.0),      # Yerebatan Sarnıcı'nın girişi
	"forum_tauri": Vector3(-390.0, 0.0, -1130.0),  # Theodosius Forumu (zafer takı, sütun)
	"pantokrator": Vector3(-540.0, 0.0, -930.0),   # Zeyrek: üç kilise
	"khora": Vector3(-500.0, 0.0, -85.0),          # Kariye, Harisios Kapısı'nın içi
	"pammakaristos": Vector3(-575.0, 0.0, -470.0), # Fethiye, Haliç'e bakan beşinci tepe
	"studios": Vector3(540.0, 0.0, -158.0),        # Marmara surlarının dibinde
	"golden_gate": Vector3(650.0, 0.0, -10.0),     # Altınkapı (kara surlarının güney kapısı)
	"harbor_theodosius": Vector3(32.0, 0.0, -852.0),
	"harbor_kontoskalion": Vector3(-331.0, 0.0, -1329.0),
	"quay_venice": Vector3(-678.0, 0.0, -900.0),   # Haliç iskeleleri (kapıların içi)
	"quay_amalfi": Vector3(-678.0, 0.0, -1180.0),
	"quay_genoa": Vector3(-678.0, 0.0, -1450.0),
	"blachernae_palace": Vector3(-668.0, 0.0, -72.0),
}

## Haliç bölgelerinde yerel su yüzeyi (y 0) dünyanın deniz seviyesine (−1,6) oturur
const SEA_Y := -1.6
const BRIDGE_W := 62.0            # köprünün yerinde Haliç'in genişliği
## Haliç seviyesi (Horn.build) yerel çerçevesi: −z Osmanlı (kuzey) kıyısı, +z karşıdaki şehir suru. Dünyada şehir suru
## x = HORN_S_X boyunca uzanır: yerel +z → dünya +x, yerel +x → dünya −z (y ekseni etrafında +90°).
static var _TO_CITY := Basis(Vector3.UP, PI * 0.5)
## Eyüp (31o): yerel −z güney kıyı (surların dışı), +z Haliç'in iç kolu ve karşı kıyı: yerel +z → dünya −x.
static var _TO_NORTH := Basis(Vector3.UP, -PI * 0.5)

## Ayasofya'nın tepesinin (birinci tepe) görünen yüzeyi: byz_aya bölgesinin yüksekliği
const AYA_Y := 17.6

## Bölüm 2'nin kızak yolunun tepesi (Slipway yerel 0): yokuş 130 m, 7°; ucu kıyıda (x −922), su yerelde −16,64
const SLIP_TOP := Vector3(-1051.0, 15.043, -930.0)

## Bölge → dönüşüm (yerel → dünya)
static var REGIONS := {
	"landwalls": Transform3D.IDENTITY,
	"blachernae": Transform3D(Basis.IDENTITY, Vector3(-640.0, 0.0, 0.0)),
	# 18 ve 18b: Osmanlı köprüsü, Haliç'in en dar yeri (62 m): kuzey kıyı yerel z 0, şehir suru yerel z 62
	"horn_bridge": Transform3D(_TO_CITY, Vector3(HORN_S_X - BRIDGE_W, SEA_Y, -90.0)),
	# 38o: Petrion'un yakınında Haliç surları (yerel sur z 62)
	"horn_wall_o": Transform3D(_TO_CITY, Vector3(HORN_S_X - 62.0, SEA_Y, -560.0)),
	# 31o Eyüp: surların dışında güney kıyı, karşıda Haliç'in iç kolu
	"eyup": Transform3D(_TO_NORTH, Vector3(HORN_S_X, SEA_Y, 250.0)),
	# SeaWalls (17, 19, 19o, 29, 29o): ağızda, zincirin dış yanında şehir suru ve rıhtım; yerel +z Haliç'in karşısı
	# (kuzey), yerel +x Haliç'in içine doğru (yerel x 75'teki deniz savaşı zincirin hemen önünde)
	"horn_chain": Transform3D(_TO_NORTH, Vector3(HORN_S_X, SEA_Y, -1600.0)),
	# 39o Petrion: cadde yerel −z boyunca şehrin içine; kapının suru (yerel z 5,5) Haliç surunun üstünde (x −700)
	"petrion": Transform3D(_TO_NORTH, Vector3(HORN_S_X + 5.5, 0.0, -650.0)),
	# 27 Galata: rıhtım (yerel z 1,2) kuzey kıyının 8 m önünde (kıyı yamacı rıhtımın önüne taşmasın), karşı şehir yerel +z; Galata Kulesi yerel (8, −58) = galata_tower.
	# Yerel su (−1,2) dünyanın deniz seviyesine oturur.
	"galata": Transform3D(_TO_CITY, Vector3(HORN_N_X + 6.8, -0.4, -1322.0)),
	# 17o: Kasımpaşa kıyısında Osmanlı bataryası (Pınarlar Vadisi'nin ağzı); kıyı yerel z 0, Galata yerel +x'te (~180 m).
	# Yerel su (−0,35) deniz seviyesinde.
	"springs": Transform3D(_TO_CITY, Vector3(HORN_N_X, SEA_Y + 0.35, -1150.0)),
	# 2 (Yağlı Kızaklar): kızak yolunun Haliç'e indiği yer, Pınarlar Vadisi'nin ağzı (Kasımpaşa). Yokuş kıyıya dik iner:
	# yerel −z dünya +x (Haliç'e), yerel −x dünya −z (Galata, ağız ve zincir solda). Yokuşun tepesi (yerel 0) SLIP_TOP,
	# ucu kıyıda (−922, −930); yerel su (−16,64) deniz seviyesinde.
	"slipway": Transform3D(_TO_NORTH, SLIP_TOP),
	# CampDay (ordugâh bölümleri): yerel +z surlara (dünya −z), otağ yerel (0, −62) = Maltepe'deki otağ (30, 480)
	"camp": Transform3D(Basis(Vector3.UP, PI), Vector3(30.0, 0.0, 418.0)),
	# ByzCity'nin sur parçası (6, 10H, 12B, 13, 23, 24): iç sur (yerel x 34) = kara surlarının iç suru (dünya z −2,3),
	# Romanos Kapısı (yerel z 5,5) = dünya x 0; yerel +x ova, yerel +z Haliç yönü
	"byz_walls": Transform3D(_TO_NORTH, Vector3(5.5, 0.0, -36.3)),
	# ByzCity'nin Ayasofya parçası (24, 25, 26, 31o): yerel AYA (−14, −82) = dünyanın Ayasofya'sı. Yükseklik birinci
	# tepenin görünen yüzeyi (AYA_Y): eskiden 0'daydı, bölüm Ayasofya'yı 17 m'lik bir çukura kuruyordu; uçuşta aynı
	# Ayasofya tepenin üstündeydi (iki bölümde iki farklı yerde)
	"byz_aya": Transform3D(_TO_NORTH, Vector3(-560.0 - 82.0, AYA_Y, -1480.0 + 14.0)),
}


## Uzak görünüşü dünyada kurulan bölgeler: bölge → oynanış dikdörtgeni (yerel). Bölüm o bölgede değilse dünya, bölgenin
## kendi kurucusunun pişirilmiş sürümünü koyar (ByzCity.far_hub). Ayasofya (byz_aya) HornWorld'de (World1453.far_aya).
## G22: hub bölünmüş (ByzCity.BOLME_X, IC_RECT, SurHub.SARAY_OFS): sur parçası (iç sur hattını, dünya z −2,3'ü keser:
## SiegeField orada kendi iç surunu ve kapısını kurmaz) ve ~430 m içerideki iç mahalle (saray avlusu, kançılarya, meydan)
const FAR_REGIONS := {"byz_walls": [Rect2(18.0, -48.0, 20.0, 70.0), Rect2(-446.0, 82.0, 64.0, 70.0)]}


## Tepelerin arasındaki bölgeler: dünya zemini düz alana rampayla iner
## Kara surlarının kapıları (dünya x'i): Harisios (Edirnekapı), Pempton, Romanos (Bizans şehri bölgesinin iç surundaki kapıyla aynı
## hizada), Rhegion, Pege (Silivrikapı), Ksylokerkos, Altınkapı. Kanatları ve hâli world/ist/eski_kapi.gd'de, bölümün gününden:
## 6 Nisan – 29 Mayıs 1453 kapalı, arkası örülü, köprüsü yıkık; önce ve sonra açık, hendekte geçit.
const LAND_GATES := [-460.0, -230.0, 37.0, 170.0, 340.0, 520.0, 650.0]
## Kıyı surlarının kapıları: Haliç kıyısında (z) ve Marmara kıyısında (0..1 kesir) Petrion'a ek olarak
const HORN_GATE_Z := [-260.0, -520.0, -900.0, -1180.0, -1450.0]
const MARMARA_GATES := [0.22, 0.5, 0.78]
## Bölgenin altında dünya zemininin ineceği yükseklik (bölgenin arazisi kıyıya, suya iniyorsa)
const FLAT_Y := {"slipway": -6.0}
const BLEND := {"petrion": 70.0, "galata": 60.0, "camp": 90.0, "byz_aya": 70.0}


static func region(name: String) -> Transform3D:
	if REGIONS.has(name):
		return REGIONS[name]
	return Transform3D.IDENTITY


## Bölgenin yerel noktasını dünyaya çevirir
static func to_world(name: String, p: Vector3) -> Vector3:
	return region(name) * p


## Dünyadaki bir yer işaretinin bölgedeki yerel konumu
static func landmark_local(name: String, key: String) -> Vector3:
	return region(name).affine_inverse() * (LANDMARKS[key] as Vector3)


# ---------------------------------------------------------------- coğrafya

## Marmara kıyısının x'i (z < 0: kara surlarının güney ucundan şehrin burnuna)
static func marmara_x(z: float) -> float:
	if z >= 0.0:
		return 700.0
	return lerpf(700.0, TIP.x, clampf(-z / -TIP.z, 0.0, 1.0))


## Şehrin içinde mi (surların içi, deniz değil)
static func in_city(x: float, z: float, margin := 0.0) -> bool:
	return z < -margin and z > TIP.z + margin and x > HORN_S_X + margin and x < marmara_x(z) - margin


## Su mu (Haliç, Boğaz, Marmara)
static func is_water(x: float, z: float) -> bool:
	if x > 700.0 and z > -10.0:
		return true                                   # Marmara (surların güney ucunun ötesi)
	if z < 0.0 and x > marmara_x(z) and x > HORN_S_X:
		return true                                   # Marmara (şehrin güney kıyısı)
	if z < TIP.z and x > HORN_N_X:
		return z > asia_z(x)                          # Boğaz / burnun ötesi (ötesi Asya yakası)
	if x < HORN_S_X and x > horn_n_x(z) and z < 520.0:
		return true                                   # Haliç
	return false


## Asya yakasının kıyısı (Üsküdar karşıda, Kadıköy'e doğru kıyı geri çekilir): z bundan küçükse kara
static func asia_z(x: float) -> float:
	return -2120.0 - 260.0 * smoothstep(100.0, 900.0, x) + 18.0 * sin(x * 0.006)


## Dünyanın tek yükseklik fonksiyonu (uçuş çarpışması ve uzaktaki yerleşimler): bölgelerin düz alanlarında batmadan
static func ground_h(x: float, z: float) -> float:
	if z < asia_z(x):
		return HornWorld.asia_h(x, z)
	if in_city(x, z):
		return city_ground(x, z)
	if is_water(x, z):
		return SEA_Y - 2.4
	if x < horn_n_x(z) + 6.0 or (z < TIP.z and x < HORN_N_X):
		return HornWorld.north_h(x, z, true)
	return SiegeField.ground(x, z, true)


## Şehrin arazisi (SiegeField.city_ground) ve Ayasofya meydanının düzlüğü: byz_aya bölgesinin oynanış alanı her bölümde
## AYA_Y'de düz, çevresine 40 m'de rampayla iner (bölümün kendi düzlüğüyle aynı; uçuşta Ayasofya yamaca gömülmesin)
static var _aya_pad := Rect2()

static func city_ground(x: float, z: float) -> float:
	var h := SiegeField.city_ground(x, z)
	if _aya_pad.size == Vector2.ZERO:
		_aya_pad = world_rect(region("byz_aya"), Rect2(-46.0, -114.0, 64.0, 76.0))
	var dx := maxf(maxf(_aya_pad.position.x - x, 0.0), x - _aya_pad.end.x)
	var dz := maxf(maxf(_aya_pad.position.y - z, 0.0), z - _aya_pad.end.y)
	var d := Vector2(dx, dz).length()
	if d >= 40.0:
		return h
	return lerpf(h, AYA_Y - 0.05, 1.0 - smoothstep(0.0, 40.0, d))


## Görünen arazinin yüzeyi (ground_h'nin kaba ızgaralı çizilmiş hâli): dünyaya konan yapılar ve uçuşun noktaları
static func surface_h(x: float, z: float) -> float:
	if z < asia_z(x):
		return HornWorld.asia_surf(x, z)
	if in_city(x, z):
		return HornWorld.east_surf(x, z) if z < -700.0 else SiegeField.city_surf(x, z)
	if is_water(x, z):
		return SEA_Y - 2.4
	if x < horn_n_x(z) + 6.0 or (z < TIP.z and x < HORN_N_X):
		return HornWorld.north_surf(x, z)
	return SiegeField.surf(x, z)


## Haliç'in iç kolunda (surların dışı, +z) kuzey kıyı yaklaşır: kol daralır
static func horn_narrow(z: float) -> float:
	return 150.0 * smoothstep(60.0, 520.0, z)


## Kuzey kıyının x'i: iç kolda daralır; köprünün yerinde (Osmanlı köprüsü, z ≈ −90) kıyı öne çıkar (Haliç 62 m)
static func horn_n_x(z: float) -> float:
	var bulge := (HORN_S_X - BRIDGE_W) - HORN_N_X
	return HORN_N_X + horn_narrow(z) + bulge * exp(-pow((z + 90.0) / 150.0, 2.0))


# ---------------------------------------------------------------- kurucu

## Bölgenin çevresini kurar: dünyanın geri kalanı (SiegeField: sur devamı, şehir, ova, ordugâh; HornWorld: Haliç,
## kıyı surları, Galata, Boğaz, Marmara). keep_local: bölgenin kendi oynanış alanı (bölge koordinatında); oraya
## kalabalık, çadır, ev konmaz ve zemin düz kalır. Dönen bölgelerde dikdörtgenin dünyadaki sınır kutusu kullanılır.
## blend_local: rampanın ölçüldüğü düz oynanış alanı (bölgenin kendi arazisi keep'in tamamını kaplıyorsa)
static func build(parent: Node3D, region_name: String, keep_local: Array, night := true, blend_local: Array = [], kadraj := {}) -> SiegeField:
	# İstanbul v2 bağlaması (Bölüm 7, 11; güvenlik anahtarı IstBaglama.acik / --eski-dunya): bölümün çevresi v2 dünyası
	if IstBaglama.istek(region_name):
		return IstBaglama.build(parent, region_name, keep_local, night, blend_local)
	IstBaglama.emanet_dusur()
	if kadraj.is_empty():
		CityPlan.onden()
		load("res://scripts/world/ist/gorsel_dil.gd").detay_onden()
		load("res://scripts/level/onden_doku.gd").hepsi()
	var xf := region(region_name)
	var f := SiegeField.new()
	f.transform = xf.affine_inverse()
	f.region_name = region_name
	f.fill_center = region_name != "landwalls"
	f.wall_x_min = WALL_N_X
	var keep: Array = []
	for r: Rect2 in keep_local:
		keep.append(world_rect(xf, r))
	f.keep = keep
	f.keep_own = keep.duplicate()
	SiegeField.flat_rects = keep.duplicate()
	if DUZ.has(region_name):
		SiegeField.flat_rects = (DUZ[region_name] as Array).map(func(r: Rect2) -> Rect2: return world_rect(xf, r))
	# Bölgenin kendi zemini dünya zemininin üstünde kalsın: dünya, bölgenin altına iner
	SiegeField.flat_y = xf.origin.y - 0.8 if xf.origin.y < -0.1 else -0.03
	if FLAT_Y.has(region_name):
		SiegeField.flat_y = FLAT_Y[region_name]
	if BLEND.has(region_name):
		SiegeField.flat_y = xf.origin.y - 0.05        # dünya zemini bölgenin zemini olur (yerel y 0'ın hemen altı)
	# Başka bölgelerin bölümlerde kurulan yapıları (hub: kançılarya, saray avlusu, cadde) burada da durur: dünya oraya kendi
	# evini, ağacını, kalabalığını koymaz (FAR_REGIONS). Bölümün kendi alanıyla kesişirse kurulmaz.
	var far: Array = []
	for fr: String in FAR_REGIONS:
		if fr == region_name:
			continue
		var wrs: Array = []
		for lr: Rect2 in FAR_REGIONS[fr]:
			wrs.append(world_rect(region(fr), lr))
		var hit := false
		for r: Rect2 in keep:
			for wr: Rect2 in wrs:
				if r.grow(20.0).intersects(wr):
					hit = true
		if not hit:
			far.append(fr)
			f.keep.append_array(wrs)
	f.near_works = false
	f.night_build = night
	f.kadraj = SiegeField.Kadraj.tasi(kadraj, xf)      # sabit kameralı kısa sahne: yalnız kareye giren kurulur, yürünmez
	SiegeField.flat_blend = BLEND.get(region_name, 0.0)
	var br: Array = []
	for r: Rect2 in blend_local:
		br.append(world_rect(xf, r))
	SiegeField.blend_rects = br
	parent.add_child(f)
	var t0 := [Time.get_ticks_msec()]
	var olc := func(ad: String) -> void:
		LoadingScreen.nabiz(ad)
		if OS.has_environment("WORLD_PROF"):
			print("PROF %s %dms" % [ad, Time.get_ticks_msec() - int(t0[0])])
			t0[0] = Time.get_ticks_msec()
	f.build()
	olc.call("w1453_alan")
	f.set_mode("night" if night else "day")
	# Her yer yürünür: dünyanın görüntüsü katılaşır (karelere yayılarak)
	if kadraj.is_empty():
		WorldWalk.attach(f)
	olc.call("w1453_yuru")
	# Yaşayan şehir: oyuncunun çevresinde siviller ve devriyeler (dönem bölümden; testlerin dünyalarına eklenmez)
	if kadraj.is_empty() and CityLife.auto_ok(parent):
		CityLife.attach(f, CityLife.opts_for(parent, night))
	if not f._gerek("sehir"):
		far.clear()
	for fr: String in far:
		match fr:
			"byz_walls":
				ByzCity.far_hub(f, region(fr))
				olc.call("w1453_hub")
	olc.call("w1453_sehir_once")
	# İstanbul 1453 parçaları (scripts/world/ist: anıtlar, surlar, limanlar, ayrıntı): mesafeyle kurulur/boşaltılır
	if f._gerek("sehir") or f._gerek("kiyi"):
		IstSehir.attach(f)
	olc.call("w1453_sehir")
	# Ateşler: Dressing.glow kutuları (ordugâhın, ovanın, surların, kıyının gece ateşleri) alev ve haleye çevrilir
	Flame.from_glow_boxes(f)
	olc.call("w1453_alev")
	# Gölgelendiriciler yüklemede derlensin (yaklaşınca donma olmasın)
	ShaderWarmup.after_world(f)
	olc.call("w1453_isinma")
	return f


## Düz zemini oynanış alanından dar bölge (yerel x, z): kıyısı kendi arazisiyle suya iner (level/kiyi.gd), dünyanın düz levhası üstünü örtmesin
const DUZ := {"blachernae": [Rect2(-36.5, -62.0, 111.5, 130.0)]}


## Eski ad (Blakherna bölümleri)
static func surround(parent: Node3D, region_name: String, keep_local: Array, night := true) -> SiegeField:
	return build(parent, region_name, keep_local, night)


static func world_rect(xf: Transform3D, r: Rect2) -> Rect2:
	var pts := [Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y),
		Vector3(r.position.x, 0, r.end.y), Vector3(r.end.x, 0, r.end.y)]
	var out := Rect2()
	for i in pts.size():
		var w: Vector3 = xf * (pts[i] as Vector3)
		if i == 0:
			out = Rect2(Vector2(w.x, w.z), Vector2.ZERO)
		else:
			out = out.expand(Vector2(w.x, w.z))
	return out


# ---------------------------------------------------------------- uçuş (Nihat: Bölüm 7, 11)

## Uçuşun yer işaretleri, parçaları ve konma noktaları (NihatPowers biçiminde, sahne koordinatında). Kimlikler ve parça
## numaraları eski panoramayla aynı (yan görevler: seyyah, forms, perch).
static func flight_data(world: SiegeField) -> Dictionary:
	var at := func(key: String, dy: float, off := Vector3.ZERO) -> Vector3:
		var p: Vector3 = (LANDMARKS[key] as Vector3) + off
		return world.to_global(Vector3(p.x, surface_h(p.x, p.z) + dy, p.z))
	var mid := func(a: String, b: String) -> Vector3:
		return ((LANDMARKS[a] as Vector3) + (LANDMARKS[b] as Vector3)) * 0.5
	var tw: Vector3 = LANDMARKS["galata_tower"]
	var gallery := galata_top(tw) - 1.2
	var cm: Vector3 = mid.call("chain_s", "chain_n")
	var aq: Vector3 = mid.call("aqueduct_a", "aqueduct_b")
	var landmarks := [
		["AYASOFYA", at.call("ayasofya", AYA_DOME_TOP + 6.0), 48.0],
		["HIPODROM", at.call("hippodrome", 12.0), 60.0],
		["KONSTANTIN", at.call("column", ByzCity.COLUMN_TOP + 1.0), 26.0],
		["HAVARIYUN", at.call("apostles", 24.0), 38.0],
		["BOZDOGAN", world.to_global(Vector3(aq.x, ground_h(aq.x, aq.z) + 26.0, aq.z)), 34.0],
		["ZINCIR", world.to_global(Vector3(cm.x, 8.0, cm.z)), 45.0],
		["GALATA", world.to_global(Vector3(tw.x, gallery + 6.0, tw.z)), 36.0],
		["BLAKHERNA", at.call("blachernae", 16.0), 34.0],
		["SURLAR", at.call("romanos", 18.0, Vector3(0, 0, 9.0)), 30.0],
	]
	# İstanbul 1453 (IstSehir): parçaların yan görev eserleri ("gorev": true), dokuzun ardına; adı yazılmamış olan girmez
	var ist := world.get_node_or_null("IstSehir") as IstSehir
	if ist:
		for q: Array in ist.quest_marks():
			if TranslationServer.translate("LM_" + String(q[0])) != "LM_" + String(q[0]):
				landmarks.append([q[0], world.to_global(q[1]), q[2]])
	var gc: Vector3 = LANDMARKS["galata_center"]
	var e: Vector3 = LANDMARKS["eugenius"]
	var forms := [
		[1, at.call("ayasofya", AYA_DOME_TOP + 0.4, Vector3(4.0, 0, 0))],
		[2, at.call("column", ByzCity.COLUMN_TOP + 2.5)],
		[3, world.to_global(Vector3(tw.x + 7.6, gallery + 1.0, tw.z))],
		[4, at.call("hippodrome", 22.0, Vector3(0, 0, -30.0))],
		[5, world.to_global(Vector3(aq.x, ground_h(aq.x, aq.z) + 21.0, aq.z))],
		[6, at.call("apostles", 30.0)],
		[7, at.call("blachernae", 37.0, Vector3(24.0, 0, -2.0))],
		[8, world.to_global(Vector3(e.x, 24.0, e.z))],
		[9, world.to_global(Vector3(gc.x - 30.0, HornWorld.north_h(gc.x - 30.0, gc.z + 20.0, true) + 20.0, gc.z + 20.0))],
		[10, world.to_global((LANDMARKS["damalis"] as Vector3) + Vector3(0, 21.0, 0))],
		[11, at.call("romanos", 14.4, Vector3(0, 0, 9.0))],
		[12, at.call("uskudar", 22.0)],
	]
	var col: Vector3 = LANDMARKS["column"]
	var perches := [
		# kubbenin tepesindeki haçın 3,5 m yanında, kubbe yüzeyinde
		["aya", at.call("ayasofya", 19.5 + 11.1 * 0.42 * sqrt(1.0 - pow(3.5 / 11.1, 2.0)), Vector3(3.5, 0, 0)), 5.0],
		["galata", world.to_global(Vector3(tw.x, gallery, tw.z)), 9.5],
		["column", world.to_global(Vector3(col.x, HornWorld.east_surf(col.x, col.z) + ByzCity.COLUMN_UST, col.z)) + Vector3(1.1, 0, 0), 3.5],      # haçın yanı
	]
	if ist:
		for q: Array in ist.perch_marks():
			perches.append([q[0], world.to_global(q[1]), q[2]])
	return {"landmarks": landmarks, "forms": forms, "perches": perches}


## Galata Kulesi'nin feneri (GalataView top_y): HornWorld ve uçuş aynı değeri kullanır
static func galata_top(tw: Vector3) -> float:
	return HornWorld.north_surf(tw.x, tw.z) + 34.0      # kule görünen yüzeye oturur (GalataView)


# ---------------------------------------------------------------- ortak kurucuların uzak sürümü (tek harita)

## Ayasofya'nın kubbesinin tepesi (bölgenin zemininden): ByzCity.aya_exterior'ın kurşun kubbesi (y 19,5, yarıçap 11,1,
## basıklık 0,42). Uçuşun konma noktası, parçası ve yer işareti buna göre.
const AYA_DOME_TOP := 19.5 + 11.1 * 0.42


## Ayasofya'nın uzak görünüşü: bölümün kendi dış kabuğu (ByzCity.aya_exterior + Ayasofya.build'in "exterior" parçaları:
## gövde duvarları, narteks, apsis, kurşun çatı) sahne dışında kurulur ve bölgenin dünyadaki yerine tek birleşik ağ
## olarak pişirilir (iki çizim). Yerdeki Ayasofya ile aynı yer, ölçü, biçim ve renk.
static func far_aya(parent: Node3D) -> MeshInstance3D:
	var tmp := Node3D.new()
	ByzCity.aya_exterior(tmp)
	var inner := Node3D.new()
	inner.position = ByzCity.AYA
	tmp.add_child(inner)
	Ayasofya._shell_walls(inner)
	Ayasofya._narthex(inner)
	Ayasofya._apse(inner)
	Ayasofya._domes(inner)
	var list: Array = []
	for n in tmp.find_children("*", "MeshInstance3D", true, false):
		if not inner.is_ancestor_of(n) or n.has_meta("exterior") or n.get_parent().has_meta("exterior"):
			list.append(n)
	var mi := bake(list, tmp, region("byz_aya"), parent, "FarAyasofya")
	# Uzaklık katmanı: 90 m'ye kadar dokulu, dış çizgili kabuk; ötesinde küçük parçasız, tek yüzeyli, dış çizgisiz kopya
	# (siluet ve renk aynı; uzaktan dış çizgi zaten seçilmez, üçgen yarıya iner)
	var lo := bake(list, tmp, region("byz_aya"), mi, "FarAyasofyaLo", 1.2, 0, true)
	lo.transform = Transform3D.IDENTITY
	lo.material_override = Scenery._vc_mat()
	lo.set_meta("no_walk", true)            # çarpışma yakın kabuktan
	# Kenar payı (hysteresis) yok: iki katman da gizliyken arada bir ölü bant kalıyordu (ikisi de görünmüyordu)
	mi.visibility_range_end = 90.0
	lo.visibility_range_begin = 90.0
	tmp.free()
	return mi


static var _tex_avg := {}

## Pişirici (ortak arayüz): verilen MeshInstance3D'leri top düğümüne göre dönüşümleriyle, xf (top yereli → parent
## yereli) ile TEK MeshInstance3D'ye toplar. Düz renkli parçalar köşe rengiyle tek yüzeyde (Dressing malzemesi: toon + dış
## çizgi); desenli parçalar (taş, sıva, kiremit, tuğla: dünya üçlü düzlem dokusu) doku başına bir yüzeyde, renkleri köşe
## renginde (malzemenin kendisi, beyaz albedo). min_size: en uzun kenarı bundan kısa parçalar (saksı, çivi) atılır.
## max_tris > 0: üçgeni bundan çok olan hazır model parçası (Kit kiremit çatısı) kendi kutusunu dolduran beşik çatıyla
## (aynı siluet, dokusunun ortalama renginde) değiştirilir: uzaktan aynı, üçgeni yüzde biri. flat: desenler de dokunun
## ortalama rengiyle tek yüzeye (uzak sürüm: tek çizim + dış çizgi). Yakından da yerdekiyle aynı doku; çizim sayısı = farklı doku sayısı + 1
## (her biri dış çizgiyle iki). Işıklı (ateş, pencere ışığı), saydam, yazı ve 5 cm'den küçük parçalar atılır; Person
## altındakiler (insanlar) atılır.
static func bake(list: Array, top: Node3D, xf: Transform3D, parent: Node3D, node_name := "Baked", min_size := 0.05, max_tris := 0, flat := false,
		duz: Material = null, srgb := false, uzaklik := true, ertele := false, ayri: Dictionary = {}) -> MeshInstance3D:
	# duz: desensiz parçaların malzemesi (yoksa duvar malzemesi: taş sırası dokulu; ahşap ve beze giydirmeyin)
	# uzaklik: motorun uzaklık ağları da üretilsin (ağ başka ağa katılacaksa gereksiz: dizileri alınır, uzaklık ağları atılır)
	# ertele: uzaklık ağları iş parçacığında (yalnız dönen düğümün ağını hemen okumayan çağıran; aşağıda ertele_bitir)
	# ayri: {"ham": {}} verilirse dönen düğümün ağı boştur; ağ ayri_basla ile iş parçacığında kurulur, ayri_tak ile yerine konur
	# srgb: köşe rengi sRGB okunur (albedo_color ile aynı renk). Kapalıyken yakın parçalar kaynağından çok açık çıkıyordu
	# (bembeyaz çit, sarı saman). `bake_uv` metalı malzeme (damarlı ağaç) kendi doku koordinatıyla pişer.
	var duz_m: Material = duz if duz else Dressing.duvar_mat()
	if srgb:
		duz_m = srgb_mat(duz_m)
	var groups := {}           # anahtar -> hizli_pisir.gd kabı
	var onb := {}              # ağ → açılmış yüzeyleri (aynı ortak ağ bir kez okunur)
	var sonra := ayri.has("ham")
	var gm_kok := {}           # G26: G-model kökleri (pişirilmez, kopyalanır)
	var kumas_kop := []        # bayrak düğümleri: [düğüm, dönüşüm]
	for n: MeshInstance3D in list:
		LoadingScreen.nabiz("w1453_bake")
		if n.mesh == null or not n.visible:
			continue
		var sz := n.mesh.get_aabb().size * n.scale.abs()
		if maxf(sz.x, maxf(sz.y, sz.z)) < min_size:
			continue
		var rel := Transform3D.IDENTITY
		var cur: Node = n
		var skip := false
		while cur != null and cur != top:
			if cur is Person or (cur is Node3D and not (cur as Node3D).visible):
				skip = true
				break
			if cur.has_meta("gmodel"):
				# G26: G-model pişirmeye girmez (doku ortalama renge inerdi); yakın sürümde kopyası olduğu gibi taşınır
				skip = true
				if not flat and not gm_kok.has(cur):
					gm_kok[cur] = true
				break
			if cur is Node3D:
				rel = (cur as Node3D).transform * rel
			cur = cur.get_parent()
		if skip:
			continue
		var t := xf * rel
		var nb := t.basis.inverse().transposed()
		if max_tris > 0 and not (n.mesh is PrimitiveMesh):
			var tc := 0
			for si in n.mesh.get_surface_count():
				tc += n.mesh.surface_get_array_index_len(si) / 3 if n.mesh.surface_get_array_index_len(si) > 0 else n.mesh.surface_get_array_len(si) / 3
			if tc > max_tris:
				var ab := n.mesh.get_aabb()
				var m0 := n.get_active_material(0) as BaseMaterial3D
				var rc := Color(0.7, 0.36, 0.26)
				if m0:
					rc = m0.albedo_color * _avg(m0.albedo_texture)
				if not groups.has("flat"):
					groups["flat"] = _kap(Dressing.duvar_mat())
				(groups["flat"] as HIZLI).bitir()      # sıra bozulmasın: bekleyen parçalar önce
				var pm := PrismMesh.new()
				pm.size = ab.size
				var pt := t * Transform3D(Basis.IDENTITY, ab.get_center())
				var pa := pm.surface_get_arrays(0)
				var pv: PackedVector3Array = pa[Mesh.ARRAY_VERTEX]
				var pn: PackedVector3Array = pa[Mesh.ARRAY_NORMAL]
				var pidx: PackedInt32Array = pa[Mesh.ARRAY_INDEX]
				var pnb := pt.basis.inverse().transposed()
				var fst2: HIZLI = groups["flat"]
				for k in pidx:
					fst2.kose(pt * pv[k], (pnb * pn[k]).normalized(), Color(rc.r, rc.g, rc.b, 1.0))
				continue
		for si in n.mesh.get_surface_count():
			var m := n.get_active_material(si)
			var col := Color(0.8, 0.78, 0.74)
			var key := "flat"
			var gmat: Material = null
			if m is ShaderMaterial:
				# Kumaş (kumas.gd: tente, çadır bezi, bayrak) eskiden burada düşüyordu: tentelerin ve çadırların yalnız direği
				# kalıyordu. Yakında kendi malzemesiyle (bayrak dalgalansın diye düğüm kopyası), uzakta köşe renginde pişer.
				if (m as ShaderMaterial).shader == KUMAS.SHADER:
					if groups.has("flat"):
						(groups["flat"] as HIZLI).bitir()
					_kumas_pisir(n, si, t, nb, m as ShaderMaterial, groups, kumas_kop, flat, duz_m)
				continue                  # alev, su, gölgelendiricili süs: uzak kabuğa girmez
			if m is BaseMaterial3D:
				var bm := m as BaseMaterial3D
				if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and bm.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
					continue
				if bm.emission_enabled and bm.emission_energy_multiplier > 0.5:
					continue
				col = bm.albedo_color
				if not flat and bm.albedo_texture and bm.has_meta("bake_uv"):
					key = "uv|%d" % bm.get_instance_id()
					gmat = bm
				elif bm.albedo_texture and bm.uv1_triplanar and bm.uv1_world_triplanar and not flat:
					key = "%s|%s%s" % [bm.albedo_texture.get_rid(), bm.uv1_scale, "|siva" if bm.has_meta("siva") else ""]
					if not groups.has(key):
						var gm := bm.duplicate() as StandardMaterial3D
						gm.albedo_color = Color.WHITE
						gm.vertex_color_use_as_albedo = true
						if srgb:
							gm.vertex_color_is_srgb = true
						gmat = gm
				elif bm.albedo_texture:
					col = col * _avg(bm.albedo_texture)
			var a := HIZLI.ham(n.mesh, si, onb, ayri["ham"]) if sonra else HIZLI.acik(n.mesh, si, onb)
			if a.is_empty():
				continue
			if not groups.has(key):
				groups[key] = _kap(gmat if gmat else duz_m)
				(groups[key] as HIZLI).uvli = key.begins_with("uv|")
			# köşe renkli ağlar (canli_kit hayvanı, Dressing) eskiden düz beyaz pişiyordu
			var renkli := m is BaseMaterial3D and (m as BaseMaterial3D).vertex_color_use_as_albedo
			if sonra:
				(groups[key] as HIZLI).ekle_sonra(a, t, nb, col, renkli)
			else:
				(groups[key] as HIZLI).ekle(a, t, nb, col, renkli)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var dolu: Array = []       # yüzeyler (hizli_pisir.gd kapları)
	for key: String in groups:
		if not (groups[key] as HIZLI).bos():
			dolu.append(groups[key])
	LoadingScreen.nabiz("w1453_bake")
	if sonra:
		ayri["mi"] = mi
		ayri["dolu"] = dolu
		ayri["uzaklik"] = uzaklik
	elif not dolu.is_empty():
		if ertele and uzaklik:
			_ertele(mi, dolu)
		else:
			mi.mesh = _dizinle(dolu, uzaklik).get_mesh()
	LoadingScreen.nabiz("w1453_lod")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	for kk: Array in kumas_kop:
		var kd := (kk[0] as MeshInstance3D).duplicate() as MeshInstance3D
		kd.transform = kk[1]
		kd.set_meta("no_walk", true)
		mi.add_child(kd)
	# G26: G-model kökleri pişmiş ağın yanına kopyalanır (aynı paylaşılan ağ ve malzemeler; çarpışmasız, no_walk)
	for gk: Node3D in gm_kok:
		var rel := Transform3D.IDENTITY
		var cur: Node = gk
		while cur != null and cur != top:
			if cur is Node3D:
				rel = (cur as Node3D).transform * rel
			cur = cur.get_parent()
		var kop := gk.duplicate() as Node3D
		kop.transform = xf * rel
		kop.set_meta("no_walk", true)
		for c in kop.find_children("*", "MeshInstance3D", true, false):
			c.set_meta("no_walk", true)
		mi.add_child(kop)
	return mi


static func _kap(m: Material) -> HIZLI:
	var g := HIZLI.new()
	g.mat = m
	return g


## Köşeleri birleştirir ve ayrıntı düzeylerini üretir (ImporterMesh.generate_lods: uzaklaştıkça motor sadeleştirilmiş üçgen
## dizisini çizer). Yalnız hesap: iş parçacığında da çalışır.
static func _dizinle(dolu: Array, uzaklik: bool) -> ImporterMesh:
	var im := ImporterMesh.new()
	for g: HIZLI in dolu:
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, g.diziler(true), [], {}, g.mat)
	if uzaklik:
		im.generate_lods(25.0, 60.0, [])
	return im


## AYRI PİŞİRME (oyun sürerken kurulan hücreler): bake(…, ayri) parçaları toplar, ağır hesap iş parçacığında, ağ hazır olunca takılır:
##   var a := {"ham": ortak}      bake(…, a)      ayri_basla(a)      … ayri_bitti(a) …      ayri_tak(a)
## Çıkan ağ doğrudan pişirmeyle birebir aynıdır (sınama: tests/_cevre/hiz_ist.gd, HUCRE=1).
static func ayri_basla(a: Dictionary) -> void:
	var dolu: Array = a["dolu"]
	var uzaklik: bool = a["uzaklik"]
	var kutu: Array = [null]
	a["kutu"] = kutu
	var isi := func() -> void:
		for g: HIZLI in dolu:
			g.bitir()
		kutu[0] = _dizinle(dolu, uzaklik)
	a["is"] = WorkerThreadPool.add_task(isi, false, "w1453_ayri") if not dolu.is_empty() else -1


static func ayri_bitti(a: Dictionary) -> bool:
	return int(a["is"]) < 0 or WorkerThreadPool.is_task_completed(a["is"])


## Bitmemişse bekler. tak = false: yalnız bekler (iş atılıyor)
static func ayri_tak(a: Dictionary, tak := true) -> void:
	if int(a["is"]) < 0:
		return
	while tak and not WorkerThreadPool.is_task_completed(a["is"]):
		LoadingScreen.nabiz("w1453_ayri")
		Bekle.bosalt()
		OS.delay_usec(200)
	Bekle.gorev(a["is"])
	a["is"] = -1
	if tak:
		(a["mi"] as MeshInstance3D).mesh = (a["kutu"][0] as ImporterMesh).get_mesh()


## Toplu pişirme (açık dünya P7: şehrin açılıştaki ön pişirmesi). bake(…, ertele = true) hemen döner: ağ önce uzaklık
## ağları olmadan kurulur, birleştirme ve uzaklık ağları iş parçacığında hazırlanır; ertele_bitir() asıl ağları takar.
## Çıkan ağ tek tek pişirmeyle birebir aynıdır. Dönen düğümün ağını saklayan (önbellek) ya da okuyan çağıran kullanmaz.
## erteli: çağıranın kendi işareti (IstSehir._on_pisir açar, ertele_bitir kapatır).
static var erteli := false
static var _bekleyen: Array = []             # [MeshInstance3D, görev, [ImporterMesh, süre_us]]
static var _biten_us := PackedInt64Array()   # sırası gelen işin iş parçacığındaki süresi
const ERTELE_EN := 96                        # bellekte en çok bu kadar iş bekler


static func _ertele(mi: MeshInstance3D, dolu: Array) -> void:
	var on := ArrayMesh.new()
	for g: HIZLI in dolu:
		on.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g.diziler(false))
		on.surface_set_material(on.get_surface_count() - 1, g.mat)
	mi.mesh = on
	var kutu: Array = [null, 0]
	var isi := func() -> void:
		var t := Time.get_ticks_usec()
		kutu[0] = _dizinle(dolu, true)
		kutu[1] = Time.get_ticks_usec() - t
	_bekleyen.append([mi, WorkerThreadPool.add_task(isi, false, "w1453_uzaklik"), kutu])
	if _bekleyen.size() > ERTELE_EN:
		_ertelenen_tak()


static func _ertelenen_tak() -> void:
	var e: Array = _bekleyen.pop_front()
	while not WorkerThreadPool.is_task_completed(e[1]):
		LoadingScreen.nabiz("w1453_lod")
		Bekle.bosalt()
		OS.delay_usec(200)
	Bekle.gorev(e[1])
	if is_instance_valid(e[0]):
		(e[0] as MeshInstance3D).mesh = (e[2][0] as ImporterMesh).get_mesh()
	_biten_us.append(e[2][1])


## Şimdiye kadar ertelenen iş sayısı: çağıran, kendi işlerinin süresini ertele_bitir()'in dizisinden bununla bulur
static func ertele_sira() -> int:
	return _biten_us.size() + _bekleyen.size()


static func ertele_bitir() -> PackedInt64Array:
	while not _bekleyen.is_empty():
		_ertelenen_tak()
	erteli = false
	var r := _biten_us
	_biten_us = PackedInt64Array()
	return r


const KUMAS := preload("res://scripts/world/ist/kumas.gd")
const HIZLI := preload("res://scripts/world/ist/hizli_pisir.gd")

static var _srgb_mat := {}

## Köşe rengini sRGB okuyan kopya (önbellekli: hücreler aynı malzemeyi paylaşır)
static func srgb_mat(m: Material) -> Material:
	var bm := m as BaseMaterial3D
	if bm == null or bm.vertex_color_is_srgb or not bm.vertex_color_use_as_albedo:
		return m
	var k := bm.get_instance_id()
	if not _srgb_mat.has(k):
		var d := bm.duplicate() as BaseMaterial3D
		d.vertex_color_is_srgb = true
		_srgb_mat[k] = d
	return _srgb_mat[k]


## bake(): kumaş yüzeyi. Sarkık/sabit bez (kip 0, 2) yakında kendi malzemesiyle tek yüzeyde toplanır; bayrak (kip 1, ≥ 9,5
## direk ekseni ağın kökeninde) düğüm olarak kopyalanır; uzakta (flat) çift yüzlü, köşe renkli duvar ağına katılır.
static func _kumas_pisir(n: MeshInstance3D, si: int, t: Transform3D, nb: Basis, m: ShaderMaterial, groups: Dictionary,
		kop: Array, flat: bool, duz: Material) -> void:
	var arr := n.mesh.surface_get_arrays(si)
	if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2] is PackedVector2Array else PackedVector2Array()
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if not flat:
		for q in uv:
			if q.y > 0.5 and (q.y < 1.5 or q.y > 9.5):
				kop.append([n, t])
				return
	var key := "flat" if flat else "kumas|%d" % m.get_instance_id()
	if not groups.has(key):
		groups[key] = _kap((duz if duz else Dressing.duvar_mat()) if flat else m)
		(groups[key] as HIZLI).uvli = not flat
		(groups[key] as HIZLI).uv2li = not flat
	var st: HIZLI = groups[key]
	var say := ix.size() if ix.size() > 0 else v.size()
	for yuz in (2 if flat else 1):
		for k in range(0, say - 2, 3):
			for q in 3:
				var j: int = k + (q if yuz == 0 else 2 - q)
				var i: int = ix[j] if ix.size() > 0 else j
				var c := cl[i] if i < cl.size() else Color.WHITE
				if not flat:
					st.uv.append(uv[i] if i < uv.size() else Vector2.ZERO)
					st.uv2.append(uv2[i] if i < uv2.size() else Vector2.ZERO)
				var nn := (nb * nr[i]).normalized() if i < nr.size() else Vector3.UP
				st.kose(t * v[i], nn if yuz == 0 else -nn, Color(c.r, c.g, c.b, 1.0))


## Gürültü dokusu (tahta, beton) kendi iş parçacığında, ancak bir kare geçince çizilir: yükleme sırasında resmi yoktu, uzak katmanın tahtası o
## anın hızına göre bir açılışta beyaz, öbüründe doğru renkte pişiyordu. Aynı resim burada hemen çizilir (doku başına bir kez).
static func _gurultu_resmi(t: NoiseTexture2D) -> Image:
	if t.noise == null or t.as_normal_map:
		return null
	var g := t.noise.get_seamless_image(t.width, t.height, t.invert, t.in_3d_space, t.seamless_blend_skirt, t.normalize) if t.seamless \
		else t.noise.get_image(t.width, t.height, t.invert, t.in_3d_space, t.normalize)
	if g == null or t.color_ramp == null:
		return g
	var r := Image.create(t.width, t.height, false, Image.FORMAT_RGBA8)
	for y in t.height:
		for x in t.width:
			r.set_pixel(x, y, t.color_ramp.sample(g.get_pixel(x, y).get_luminance()))
	return r


## Desen dokusunun ortalama rengi (yoksa beyaz)
static func _avg(tex: Texture2D) -> Color:
	if tex == null:
		return Color.WHITE
	var kim := tex.get_instance_id()      # dokunun kendisi anahtar olunca biten bölümlerin dokuları bellekte kalıyordu
	if _tex_avg.has(kim):
		return _tex_avg[kim]
	var img := tex.get_image()
	if (img == null or img.is_empty()) and tex is NoiseTexture2D:
		img = _gurultu_resmi(tex)
	if img == null or img.is_empty():
		return Color.WHITE
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	# 24×24 örnekle ortalama (tek piksele küçültme yalnız birkaç pikseli örnekliyordu: tuğla dokusu derz renginde çıkıyordu)
	var c := Color(0, 0, 0, 0)
	var n := 0
	for j in 24:
		for i in 24:
			c += img.get_pixel(int((i + 0.5) * img.get_width() / 24.0), int((j + 0.5) * img.get_height() / 24.0))
			n += 1
	c /= float(n)
	_tex_avg[kim] = c
	return c
