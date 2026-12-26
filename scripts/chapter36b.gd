extends Node3D
## Bölüm 36 (Bizans tarafı) — Huruç (Tolga · 9 Nisan 1453, şafaktan önce, Mesoteichion'un önü). docs/SIEGE.md §3.
##
## Kuşatmanın ilk günlerinde, büyük bombardıman başlamadan, savunucular geceleri surdan çıkıp hendeğin önünde siper
## kazan Osmanlı öncülerine baskın yaptı. Kayıplar karşılanamayacak kadar ağır gelince İmparator ve Giustiniani
## huruçları yasakladı: adamlar bir daha surun dışına çıkmadı (Runciman; Leonardo di Chio). Tolga, Giustiniani'nin
## Cenevizlileriyle poternadan çıkar:
##   1. kalas köprüden hendeği geç · 2. siperdeki kazıcılarla çarpış (WaveRunner) · 3. meşaleyle üç ahşap siperi yak ·
##   tespit karesi: yanan siperler · 4. davullar: sipahiler gelir, geri çekil. Yolda okla vurulmuş Leon yatar:
##   kaldırılırsa omzuna dayanıp yavaş yürür; bırakılırsa poterna onsuz kapanır.
## Gece bölüm boyunca kademe kademe ağarır (siyah perde arkasında bir anda sabah olmaz); dönüşte şafak.
##   36.1 Herkes döndü (Leon da) · 36.2 Leon dışarıda kaldı
## Dallanma: Bölüm 20 (Gedik) Leon'u hatırlar (36.1: gedikte Tolga'nın yanındadır; 36.2: Giustiniani adını anar).
##   --autotest[=leave]   (varsayılan: 36.1; leave: Leon kaldırılmaz)

## Eski setin (LandWalls) sayıları (*_E). Yeni sette (TAŞIMA-7) bölüm yeni Mesoteikhion surunun SAĞLAM kipinde (9 Nisan:
## bombardıman başlamadı; eski set `intact`): setin kendi Poterna'sı (dış surun ova yüzünde; dış kuşak 3,7 m aşağıda olduğu için
## kapının önünde sahanlık ve sur yüzü boyunca terasa inen taş basamak), kalas geçidindeki KalasKopru (poternanın önü, 20 m'lik
## hendeğin üstünde; parateikhion yalnız orada açık) ve hendeğin iç yüzüne dayalı iki merdiven (düşen çıkar; eski kurtarma da
## aynı). Ovadaki her şey (siper, mantolar, kazıcılar, Leon'un düştüğü yer, atlılar) eski koordinat + SurSet.ova_ofs + şeridin
## x kayması (eski LANE_X −24 → poternanın x'i): aralarındaki mesafeler AYNI. Süreler (RIDE_TIME 34, dalga sınırı 75) aynı.
const LANE_X_E := -24.0
const POSTERN := Vector3(LANE_X_E, 0.0, LandWalls.OUTER_Z1)     # dış surun ova yüzündeki gizli kapı (eski set)
const RETURN_E := Vector3(LANE_X_E, 0.0, 17.2)                  # kapının önü (sur dibindeki set)
const BRIDGE_Z0 := 18.6
const BRIDGE_Z1 := 36.9
const BRIDGE_Y := 1.6
const MANTLETS_E := [Vector3(LANE_X_E - 7.0, 0.0, 47.0), Vector3(LANE_X_E, 0.0, 50.0), Vector3(LANE_X_E + 7.0, 0.0, 47.0)]
const TRENCH_Z_E := 54.0
const LEON_AT_E := Vector3(LANE_X_E + 3.2, 0.0, 45.2)
const RIDE_TIME := 34.0
## Geri dönüş anahtarı (karar 13): true → eski set; komut satırında --eskisur ya da --eskisur=36b
const ESKI_SUR := false
var sur: SurSet
var O := Vector3.ZERO              # ova kaydırması (eski ova → yeni ova) + şeridin x kayması
var LANE_X := LANE_X_E
var RETURN := RETURN_E             # dönüş hedefi: kapının önü (yeni: poternanın sahanlığı)
var TOPLAN := RETURN_E             # çıkış yeri (adamlar, Giustiniani, Tolga); yeni: sahanlıktan inen basamağın dibi, terasta
var MANTLETS: Array = MANTLETS_E
var TRENCH_Z := TRENCH_Z_E
var LEON_AT := LEON_AT_E
var CROSS_Z := 40.0                # "hendeği geç": oyuncu bu z'yi geçince çarpışma başlar (eski: hendeğin uzak yakası + 4)

var walls: LandWalls
var player: Player
var hud: Hud
var giust: Person
var leon: Person
var men: Array[Person] = []
var diggers: Array[Person] = []
var riders: Array[Node3D] = []
var _mantlets: Array[Node3D] = []
var _burned: Array[bool] = [false, false, false]
var burned := 0
var phase := "intro"
var _outcome := ""
var _photo := ""
var cam: TespitCam
var _torch: Node3D
var _leon_follow := false
var _trail: Array[Vector3] = []
var _ride_t := 0.0
var _fights_won := 0
var _kills := 0
var _walks: Array[Tween] = []      # köprü yürüyüşleri (içeri geçerken durdurulur: yarım kalan yürüyüş adamı dışarı çekmesin)
var _walking := {}                 # köprüden geçmekte olanlar (Person → true): dolanırken duranlardan ayırmak için
var _taken := false                # Leon'u atlılar aldı (bir kez)
const AKINCI := 2                  # köprünün ucuna dek süren atlı (yanan kalkanların ve sepetlerin arasından geçen şerit)
const CAPTOR := 3                  # riders dizisinde Leon'u alıp götürecek atlı (x'i Leon'a en yakın olan)
## Atlıların gelişi (eski ova z'si): karanlıkta beklerler, adımla iki kez yaklaşırlar, son düzlüğü dörtnala alıp süre dolarken
## varırlar. Süre ve varış yeri RIDE_TIME ile aynı; eskiden 34 sn boyunca saniyede 0,75 m kayıyorlardı.
const AT_Z0 := 93.0
const AT_Z1 := 86.0
const AT_Z2 := 76.0
const AT_ADIM := 1.5
const AT_KOS := 5.4
var _sayac := false                # atlıların süresi işliyor (konuşma bitince başlar)
var _donen := {}                   # geri dönen atlılar: sıra → kalan yol noktaları
var _esir := false                 # Leon atlının terkisinde
var _nal_t := 0.0
const DEVIR := preload("res://scripts/combat/devir.gd")
var _melee: Melee                  # süren çarpışmanın savaş katmanı
var _dost_bekle: Array[Person] = []      # çarpışmaya katılacak, henüz ovaya inmemiş adamlar
var _yer36 := {}                   # kişi → siperin önündeki yeri
var _leon_ok: Node                 # Leon'un ok atışı (çarpışma boyunca)
var _leon_tw: Tween                # Leon'un vurulacağı yere yürüyüşü
var _oku: Node3D                   # Leon'un bacağındaki ok
const NISANCI := preload("res://scripts/combat/nisanci.gd")
const DOST := preload("res://scripts/combat/dost_tepki.gd")
## Alarmla sipere koşan iki azap okçu: Leon'u vuran ok bunlardan birinin yayından çıkar, geri çekilenlere de bunlar atar
## (ok boş karanlıktan geliyordu)
var _azap_ok: Array = []           # [{"p": Person, "n": Nisanci, "tw": Tween}]


func _ready() -> void:
	GameState.snapshot(36)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.hands_free = true      # açılışta el boş (yayma P6: elde koli bandı/leblebi dikiliyordu); çantadan seçilebilir
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(false)
	hud.set_signal(0)
	sur = SurSet.sec("36b", ESKI_SUR, "mesoteikhion", true)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 0.0             # 9 Nisan: hendek dolgusu yok
		# kalas köprü poternanın önünde kurulu (eskide de bölüm başında yerinde). Gizli kurulup add_child'dan sonra tak()
		# edilir (37o'nun yolu): SurOyun.kur köprüyü kurulu (kalas true) verince kur_hepsi'nin pişirmesi tahta ağını siliyor,
		# yalnız çarpışma kalıyordu — askerler hendeğin üstünde boşlukta yürüyordu (kare c36b_yeni_tur0/an_02; görünüşe istek)
		ss.kalas = false
		ss.poterna_acik = true     # adamlar dışarı çıkmış
		walls = ss
		_yeni_yerlesim()
	walls.intact = true                 # 9 Nisan: bombardıman başlamadı, sur bütün
	# baskının alanı: ova eşyası konmaz (ova koordinatında; yeni sette şerit poternanın x'ine kayar)
	walls.field_keep = [Rect2(LANE_X - 14.0, 36.0, 28.0, 60.0)]
	add_child(walls)
	if not sur.eski_mi:
		var kk = (walls as SurSetSahne).kesim["parca"].get("kalas")
		if kk != null:
			kk.tak()
	walls.set_repair(LandWalls.STAGES)
	walls.dawn_to(0.05, 0.01)
	_build()
	set_meta("at_isit", HayvanModel.isit("at", Horse.H))      # sipahiler sonda atla çıkar: model oyun ortasında kurulurken takılmasın
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	elif GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
	else:
		_run()


# ================================================================ kurulum

## Yeni set (sağlam Mesoteikhion): şerit poternanın x'inde; ova yerleri eski + ova kaydırması + x kayması
func _yeni_yerlesim() -> void:
	LANE_X = sur.poterna_x()
	O = sur.ova_ofs() + Vector3(LANE_X - LANE_X_E, 0.0, 0.0)
	MANTLETS = MANTLETS_E.map(func(m: Vector3) -> Vector3: return m + O)
	TRENCH_Z = TRENCH_Z_E + O.z
	LEON_AT = LEON_AT_E + O + Vector3(-0.5, 0.0, 0.0)      # yarım metre yanda: yatan Leon'un kolu ovadaki kayanın içine giriyordu
	CROSS_Z = sur.hendek_z1() + 4.0
	var pt: Dictionary = sur.a.poterna()
	RETURN = sur.c(pt["sahanlik"]["yerel"])
	TOPLAN = sur.c(pt["dis"]["yerel"])


## Oyuncunun hendeğe düştüğünü sayan yükseklik (eski −1,5: ova 0, hendek dibi −2,9)
func _dus_y() -> float:
	return -1.5 if sur.eski_mi else sur.ova_y() - 1.5


## Köprünün tahta yüzü (yeni: setin KalasKopru'su, ova ile aynı düzde)
func _deck_y() -> float:
	return BRIDGE_Y if sur.eski_mi else sur.ova_y() + 0.02


## Köprüye çıkmadan önceki yer (eski: rampanın dibi; yeni: terasta, parateikhion açıklığının önü) ve karşı uçtan sonraki yer (ova)
func _kopru_once() -> Vector3:
	return Vector3(LANE_X, 0.0, 16.6) if sur.eski_mi else Vector3(LANE_X, sur.teras_y(), sur.hendek_z0() - 2.4)


func _kopru_sonra() -> Vector3:
	return Vector3(LANE_X, 0.04, BRIDGE_Z1 + 0.6) if sur.eski_mi else Vector3(LANE_X, sur.ova_y(), sur.hendek_z1() + 1.3)


func _build() -> void:
	if not sur.eski_mi:
		_build_yeni_gecit()
	else:
		_build_eski_gecit()
	var oy := O.y
	_build_ova(oy)


## Yeni set: poterna, kalas köprü ve parateikhion açıklığı setin parçası (SurSetSahne: poterna açık, kalas kurulu). Bölümün
## eklediği: köprünün iki yanında hendeğin iç yüzüne dayalı iki merdiven (düşen eskide 2,9 m'lik hendekten kurtarılıyordu;
## kurtarma aynı, merdivenle kendisi de çıkabilir: 6 m, karar 6), hendeğin dibinde düşenin göreceği çamur.
func _build_yeni_gecit() -> void:
	var dip := sur.hendek_dip_y()
	var boy := (sur.teras_y() + 0.12 - dip) / cos(deg_to_rad(15.0)) + 0.7
	for sx: float in [-2.3, 2.3]:
		var lad := Ladder.new(boy, 15.0, Color("6a4a2c"))
		lad.position = Vector3(LANE_X + sx, dip, sur.hendek_z0() + (boy - 0.7) * sin(deg_to_rad(15.0)) + 0.1)
		lad.inilir = true
		add_child(lad)
	# Gecenin ışık odağı: adamların arasında yere konmuş örtülü fener (yüzler alttan sıcak, sur dibi okunur) ve kapının içinde
	# asılı kandil. Baskın sessiz: meşale yok. (Giustiniani lacivert karanlıkta tek başına dikiliyordu.)
	_fener(_yerde(TOPLAN + Vector3(-0.15, 0, 2.95)), 1.5, 8.5)
	_fener(_yerde(TOPLAN + Vector3(3.6, 0, 1.55)), 1.1, 6.5)
	_fener(RETURN + Vector3(-0.95, 0.0, 0.12), 0.9, 6.0)
	_sur_dibi()


## Oyuncunun ilk baktığı duvar ve dibi: boydan boya tek desen, önü çıplak topraktı. Sonradan örülmüş devşirme taş yamalar, su
## izleri, çatlaklarda gebre otu (kapari); dibinde düşmüş taş, tuğla, ot; adamların duvara dayalı kalkan ve mızrakları, ok sandığı,
## zift fıçısı. Yalnız görünüş; basamak ve köprüye giden yol boş kalır.
func _sur_dibi() -> void:
	var Kit := preload("res://scripts/level/karadan_kit.gd")
	var Mut := preload("res://scripts/level/mutfak.gd")
	var yz := RETURN.z - 0.65
	var kok := Node3D.new()
	kok.name = "SurDibi"
	add_child(kok)
	var rn := RandomNumberGenerator.new()
	rn.seed = 3607
	var yer := func(dx: float, dz: float) -> Vector3: return _yerde(Vector3(TOPLAN.x + dx, TOPLAN.y, yz + dz))
	var bos := func(x: float, z: float) -> bool: return (x < LANE_X - 1.6 or x > TOPLAN.x - 0.1) and z < yz + 3.2
	# Devşirme taş yamalar: sıra sıra, duvardan bir parmak taşkın
	var bl: Array = []
	for c: Array in [[1.5, 1.9, 4, 5], [6.6, 0.8, 5, 4], [-7.4, 1.2, 4, 5], [10.6, 2.6, 3, 4]]:
		var y := TOPLAN.y + float(c[1])
		for s in int(c[2]):
			var h := rn.randf_range(0.17, 0.4)
			var x := TOPLAN.x + float(c[0]) + rn.randf_range(-0.85, 0.7)
			var bas := x
			for k in int(c[3]) - rn.randi_range(0, 2):
				var w := rn.randf_range(0.2, 0.86)
				# boyu, taşkınlığı ve tonu ayrı; kimi yer boş (düzgün dikdörtgen bir yamaydı)
				if rn.randf() > 0.14:
					var hk := h * rn.randf_range(0.8, 1.0)
					bl.append([Vector3(x + w * 0.5, y + (hk - h) * 0.5, yz - 0.078 + rn.randf_range(-0.016, 0.03)), Vector3(w - 0.03, hk - 0.022, 0.2), rn.randf_range(-2.6, 2.6),
							[Color("574a3a"), Color("4b4134"), Color("5e4c39"), Color("665946"), Color("443b30"), Color("4f3a2c")][rn.randi() % 6]])
				x += w
			y += h
			if s % 2 == 0:      # iki sırada bir tuğla dizisi (devşirme onarımın düzeltme sırası)
				for k in int((x - bas) / 0.3):
					if rn.randf() > 0.2:
						bl.append([Vector3(bas + 0.15 + k * 0.3 + rn.randf_range(-0.02, 0.02), y - h * 0.5 + 0.035, yz - 0.08 + rn.randf_range(-0.012, 0.014)),
								Vector3(0.275, 0.05, 0.2), rn.randf_range(-2.0, 2.0), [Color("5e3426"), Color("6c3f2c"), Color("4c2c22")][rn.randi() % 3]])
				y += 0.07
	Kit.yontma(kok, bl, false, "Devsirme")
	# Su ve is izleri, dipte nem: kenarı saydam ince şeritler (tek ağ)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 30:
		var x := TOPLAN.x + rn.randf_range(-11.0, 13.0)
		var ust := TOPLAN.y + rn.randf_range(2.2, 6.2)
		var boy := rn.randf_range(1.0, 3.4)
		var en := rn.randf_range(0.12, 0.42)
		var ak := i % 6 == 5      # kireç kusması
		var renk := Color(0.62, 0.6, 0.54) if ak else Color(0.07, 0.065, 0.05)
		var a0 := (0.28 if ak else 0.55) * rn.randf_range(0.6, 1.0)
		var kay := 0.0
		for j in 5:
			var t0 := j / 5.0
			var t1 := (j + 1) / 5.0
			var k1 := kay + rn.randf_range(-0.05, 0.05)
			var e0 := en * (1.0 - 0.55 * t0)
			var e1 := en * (1.0 - 0.55 * t1)
			var s0 := a0 * minf(1.0, t0 * 6.0 + 0.15) * (1.0 - t0)
			var s1 := a0 * (1.0 - t1)
			for sx: float in [-1.0, 1.0]:
				var p: Array = [[Vector3(x + kay, ust - boy * t0, 0), s0], [Vector3(x + kay + sx * e0, ust - boy * t0, 0), 0.0],
						[Vector3(x + k1, ust - boy * t1, 0), s1], [Vector3(x + k1 + sx * e1, ust - boy * t1, 0), 0.0]]
				for q: int in ([0, 1, 2, 1, 3, 2] if sx > 0.0 else [0, 2, 1, 1, 2, 3]):
					st.set_normal(Vector3.BACK)
					st.set_color(Color(renk.r, renk.g, renk.b, float(p[q][1])))
					st.add_vertex((p[q][0] as Vector3) + Vector3(0, 0, yz + 0.045))
			kay = k1
	var iz := MeshInstance3D.new()
	iz.name = "SuIzi"
	iz.mesh = st.commit()
	var im := StandardMaterial3D.new()
	im.vertex_color_use_as_albedo = true
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.cull_mode = BaseMaterial3D.CULL_DISABLED
	im.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	iz.material_override = im
	iz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	iz.set_meta("no_walk", true)
	kok.add_child(iz)
	# Çatlaklardan sarkan kapari öbekleri
	var Kume := preload("res://scripts/level/agac_kume.gd")
	if Kume.acik():
		var xs: Array = []
		var cs: Array = []
		for i in 13:
			var o := Vector3(TOPLAN.x + rn.randf_range(-10.0, 12.0), TOPLAN.y + rn.randf_range(1.9, 5.6), yz + 0.02)
			# kökü çatlakta, dalları aşağı sarkar: üstte sık, uca doğru küçülen, iki yana dağılan yaprak (yapıştırılmış yeşil toptu)
			for kol in rn.randi_range(2, 4):
				var yon := rn.randf_range(-0.55, 0.55)
				var boy := rn.randi_range(3, 7)
				for k in boy:
					var u := float(k) / boy
					var s := lerpf(0.27, 0.11, u) * rn.randf_range(0.8, 1.2)
					xs.append(Transform3D(Basis(Vector3.BACK, yon * 0.6) * Basis(Vector3.RIGHT, rn.randf_range(1.9, 2.7)) * Basis(Vector3.UP, rn.randf() * TAU)
							* Basis.from_scale(Vector3(s * 0.8, s * 1.1, s * 0.8)), o + Vector3(yon * (0.1 + 0.17 * k) + rn.randf_range(-0.03, 0.03), -0.135 * k + 0.05 * absf(yon), 0.05 * sin(u * PI))))
					cs.append(Color(0.6, 0.64, 0.55).lerp(Color(0.86, 0.84, 0.68), rn.randf()))
		Scenery.scatter(kok, Kume.ag("cali", 0.8), xs, cs, Nature._detail()).set_meta("no_walk", true)
	# Dibinde düşmüş taş ve tuğla (çoğu duvara yaslanık), ot
	var ts: Array = []
	for i in 74:
		var dx := rn.randf_range(-11.5, 13.0)
		var dz := 0.06 + pow(rn.randf(), 2.2) * 2.4
		var p: Vector3 = yer.call(dx, dz)
		if not bos.call(p.x, p.z) or (dx > 1.2 and dx < 5.2 and dz > 0.42):
			continue
		ts.append([p, lerpf(rn.randf_range(0.16, 0.46), rn.randf_range(0.06, 0.16), smoothstep(0.2, 1.3, dz)), rn.randf() < 0.3])
	preload("res://scripts/level/moloz.gd").serp(kok, ts, rn, "SurDibi_Tas")
	var h := func(x: float, z: float) -> float: return _yerde(Vector3(x, TOPLAN.y, z)).y
	Nature.ground_detail(kok, Rect2(TOPLAN.x - 11.5, yz + 0.08, 24.0, 0.75), "tall_grass", 2.6, 3608, h, bos)
	Nature.ground_detail(kok, Rect2(TOPLAN.x - 11.5, yz + 0.8, 24.0, 2.3), "grass", 1.6, 3609, h, bos)
	Nature.ground_detail(kok, Rect2(TOPLAN.x - 11.5, yz + 0.2, 24.0, 3.0), "pebble", 2.2, 3610, h, bos)
	# Adamların duvara dayalı silahı ve baskın eşyası
	for k: Array in [[1.75, 0.2], [4.75, 0.26], [5.3, 0.16]]:
		Mut.kalkan(kok, yer.call(k[0], 0.36), Vector3(0.12, 0, 1), k[1], 0.66)
	# Mızrak askısı: iki çatal ayak, iki yatay kuşak; mızraklar kuşağa yaslanır, dipleri yayılır (hiçbir yere dayanmadan dimdiktiler)
	var a0: Vector3 = yer.call(4.4, 0.42)
	var a1: Vector3 = yer.call(5.86, 0.42)
	var ay: Array = []
	for a: Vector3 in [a0, a1]:
		ay.append([a + Vector3(0, -0.08, 0.34), a + Vector3(0, 1.5, -0.04), 0.036])
		ay.append([a + Vector3(0, -0.08, -0.3), a + Vector3(0, 1.5, 0.04), 0.036])
	ay.append([a0 + Vector3(-0.16, 1.36, 0.02), a1 + Vector3(0.16, 1.38, 0.02), 0.034])
	ay.append([a0 + Vector3(-0.1, 0.42, 0.24), a1 + Vector3(0.1, 0.4, 0.24), 0.026])
	Mut.direkler(kok, ay, Color("5f4730"), 3611)
	var mz: Array = []
	for q: Array in [[4.62, 0.13], [4.84, -0.05], [5.2, 0.16], [5.44, 0.07], [5.7, -0.12]]:
		var dipte: Vector3 = yer.call(float(q[0]), 0.92)
		var kusak := Vector3(dipte.x + float(q[1]), a0.y + 1.41, a0.z + 0.06)
		mz.append(Mut.direk(dipte, dipte + (kusak - dipte) * 1.62, 0.045, float(q[0]) * 3.0))
	Mut.coklu(kok, "silah/silah_mizrak", mz)
	Mut.esya(kok, "esya_ok_sandigi", yer.call(6.62, 0.5), Vector3(0.8, 0.34, 0.4), 6.0)
	Mut.fici(kok, yer.call(7.5, 0.55), 20.0)
	Mut.fici(kok, yer.call(8.2, 0.7), 75.0, 0.86)
	Mut.esya(kok, "esya/el/esya_testi", yer.call(6.95, 0.86), Vector3(0.24, 0.36, 0.24), 40.0)
	# halat kangalı: üst üste binen turlar, ucu yerde (yassı levha gibiydi)
	var kp: Vector3 = yer.call(5.95, 1.05)
	var kn: Array = [kp + Vector3(0.62, 0.028, 0.2), kp + Vector3(0.5, 0.028, 0.26), kp + Vector3(0.36, 0.028, 0.2)]
	for i in 9 * 18:
		var tr := i / 18.0
		var kt := floorf(tr) + smoothstep(0.72, 1.0, fposmod(tr, 1.0))      # turdan tura geçiş yumuşak
		var kr := 0.265 - 0.052 * (1.0 - absf(fposmod(kt, 4.0) / 2.0 - 1.0)) + 0.008 * sin(tr * 9.1)
		kn.append(kp + Vector3(cos(tr * TAU) * kr, 0.028 + kt * 0.031, sin(tr * TAU) * kr))
	var km := MeshInstance3D.new()
	km.name = "HalatKangali"
	km.set_meta("no_walk", true)
	km.mesh = Stage.rope_mesh(kn, 0.026, Color("a8895a"))
	km.material_override = Stage.rope_material()
	kok.add_child(km)


## Yere konmuş gemici feneri: model, içinde küçük alev, gölgesiz sıcak ışık
func _fener(p: Vector3, guc: float, menzil: float) -> void:
	var f := Node3D.new()
	add_child(f)
	f.global_position = p
	preload("res://scripts/level/mutfak.gd").esya(f, "esya_fener", Vector3.ZERO, Vector3(0.21, 0.36, 0.21), p.x * 50.0)
	Flame.glow(f, Vector3(0, 0.17, 0), 0.55, 0.8)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 0.55, 0)
	l.light_color = Color("ffab58")
	l.light_energy = guc
	l.omni_range = menzil
	l.omni_attenuation = 1.1
	f.add_child(l)
	l.set_meta("base", guc)
	walls.lights.append(l)


func _build_eski_gecit() -> void:
	# Poterna: dış surun dibinde alçak, demir kuşaklı meşe kapı (ova yüzünde), üstünde taş kemer
	var wood := Color("5a3e26")
	Props.box(self, Vector3(1.5, 2.2, 0.12), POSTERN + Vector3(0, 1.1, 0.07), wood.darkened(0.15))
	for y: float in [0.5, 1.1, 1.7]:
		Props.box(self, Vector3(1.52, 0.07, 0.03), POSTERN + Vector3(0, y, 0.145), Color("2e2a28"))
	Props.box(self, Vector3(2.0, 0.35, 0.2), POSTERN + Vector3(0, 2.38, 0.1), LandWalls.C_STONE.lightened(0.1))
	# Kapının önünden hendeğin karşı yakasına kalas köprü: önce set duvarının (korkuluk) üstüne rampa, sonra hendeğin
	# üstünden ovaya inen kalaslar; altında payandalar (havada durmaz)
	var ramp_len := Vector2(BRIDGE_Z0 - 16.2, BRIDGE_Y).length()
	var ramp_ang := rad_to_deg(atan2(BRIDGE_Y, BRIDGE_Z0 - 16.2))
	Props.make_solid(Props.box(self, Vector3(2.0, 0.18, ramp_len), Vector3(LANE_X, BRIDGE_Y * 0.5 - 0.05, (16.2 + BRIDGE_Z0) * 0.5),
		Color("7a5634"), Vector3(-ramp_ang, 0, 0)))
	var b_len := Vector2(BRIDGE_Z1 - BRIDGE_Z0, BRIDGE_Y - 0.04).length()
	var b_ang := rad_to_deg(atan2(BRIDGE_Y - 0.04, BRIDGE_Z1 - BRIDGE_Z0))
	Props.make_solid(Props.box(self, Vector3(2.0, 0.18, b_len), Vector3(LANE_X, (BRIDGE_Y + 0.04) * 0.5 - 0.05, (BRIDGE_Z0 + BRIDGE_Z1) * 0.5),
		Color("7a5634"), Vector3(b_ang, 0, 0)))
	for k in 12:
		var z := BRIDGE_Z0 + 0.8 + k * (BRIDGE_Z1 - BRIDGE_Z0 - 1.6) / 11.0
		Props.box(self, Vector3(2.04, 0.03, 0.12), Vector3(LANE_X, _bridge_y(z) + 0.05, z), Color("4a3422"))
	for z: float in [23.0, 28.0, 33.0]:
		var top := _bridge_y(z) - 0.14
		var bot := Assault.ground_y(LANE_X, z)
		for sx: float in [-0.85, 0.85]:
			Props.box(self, Vector3(0.18, top - bot, 0.18), Vector3(LANE_X + sx, (top + bot) * 0.5, z), wood)


func _build_ova(oy: float) -> void:
	# Osmanlı öncülerinin işi: hendeğe 50 m'de kazılan siper (toprak set, sepetler) ve önünde üç tekerlekli ahşap
	# kalkan (mantelet). Kazıcılar gece çalışır, fenerleri yanar.
	var earth := Color("6a5a44")
	# ASCI 44: set düz levha, sepetler çemberli silindirdi; ortak toprak set ve örgü siper sepetleri
	var Ortak := preload("res://scripts/level/mutfak.gd")
	Ortak.kati(self, Vector3(26.0, 0.38, 1.6), Vector3(LANE_X, oy + 0.19, TRENCH_Z - 1.2))
	preload("res://scripts/level/moloz.gd").toprak_set(self, 26.6, 0.42, 2.0, Vector3(LANE_X, oy, TRENCH_Z - 1.2), earth, 36)
	# Kazılan yer: taze, nemli toprak, iki yanında kürekle atılmış sırt (dümdüz koyu bir levhaydı); aralarda toprak öbekleri
	var Kit := preload("res://scripts/level/karadan_kit.gd")
	Kit.taze_toprak(self, Vector3(LANE_X, oy, TRENCH_Z + 0.45), Vector2(26.0, 1.9), Color("5e4a36"), 361)
	for k in 5:
		preload("res://scripts/level/moloz.gd").topak(self, Vector3(LANE_X - 8.0 + k * 4.0 + 0.3 * sin(k * 2.0), oy, TRENCH_Z + 1.35), 0.55 + 0.1 * (k % 3), Color("5e4a36"), 40 + k)
	var sp: Array = []
	for k in 9:
		var gp := Vector3(LANE_X - 12.0 + k * 3.0, oy + 0.34, TRENCH_Z - 1.2 + 0.08 * sin(k * 2.0))
		sp.append(Transform3D(Basis(Vector3.UP, k * 0.8) * Basis.from_scale(Vector3(0.44, 0.92 + 0.07 * (k % 3), 0.44)), gp))
		Ortak.kati(self, Vector3(0.8, 0.95, 0.8), gp + Vector3(0, 0.48, 0))
	Ortak.sepetler(self, sp)
	# Kazıcıların toprak dolu küfeleri, setin önünde (yakmada devrilir): kökü ön kenarında, oradan devrilir
	for k in 2:
		var kf := Node3D.new()
		kf.name = "Kufe%d" % k
		add_child(kf)
		kf.position = Vector3(LANE_X + 5.6 + 1.6 * k, oy, TRENCH_Z - 2.45)
		Ortak.toprak_kufe(kf, Vector3(0, 0, -0.3), Vector3(0.6, 0.54, 0.6), 30.0 * k, earth, 5 + k)
		_kufeler.append(kf)
	for i in MANTLETS.size():
		_mantlets.append(_mantlet(MANTLETS[i], i))
	for k in 3:
		Night.torch(self, Vector3(LANE_X - 9.0 + k * 9.0, oy, TRENCH_Z + 1.4), 1.8, true)      # üçü de aydınlatır: karşı siper uzaktan ışıklı hedef
	# Kazıcılar (çarpışma başlayınca kalkıp kılıca sarılırlar: yerlerinden WaveRunner'ın rakipleri koşar)
	for i in 6:
		var dg := Person.new({"coat": [Color("8a6a4a"), Color("6a4a3a"), Color("7a5a3a")][i % 3], "pants": Color("e8e0d0"), "hat": "turban",
			"mustache": true, "beard": i % 2 == 0})
		dg.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		dg.position = Vector3(LANE_X - 10.0 + i * 4.0, oy, TRENCH_Z + 0.6)
		dg.rotation.y = PI
		dg.set_meta("no_talk", true)
		add_child(dg)
		dg.set_activity("chop")
		# Elde iş aleti (yayma P6): kazmacı ile kürekçi sırayla; "chop" eskiden boş elle havayı dövüyordu
		dg.give_tool("pickaxe" if i % 2 == 0 else "shovel")
		diggers.append(dg)
	# Giustiniani ve adamları kapının önünde, setin üstünde (dışarı çıkmış, sessiz)
	giust = Person.new({"face": "giustiniani", "coat": Color("8a8e96"), "pants": Color("3a3a40"), "hat": "condottiero",
		"beard": true, "skin": Color("e0b08a")})
	# yeni: basamağın dibinde, basamağın önünde (eski yer basamağın üstüne düşerdi)
	giust.position = RETURN + Vector3(-1.6, 0, 0.2) if sur.eski_mi else _yerde(TOPLAN + Vector3(-0.6, 0, 2.1))
	giust.set_meta("no_yield", true)
	add_child(giust)
	giust.look_target = player
	preload("res://scripts/level/battle_extras.gd").kilic_ver(giust)      # baskına çıkan komutan silahlı
	for i in 5:
		var d := Person.new({"coat": [Color("8a8e96"), Color("7a2a24"), Color("5a6a7a")][i % 3], "pants": Color("3a2a22"), "hat": "helm",
			"beard": i % 2 == 0, "mustache": true})
		d.set_meta("no_talk", true)
		d.set_meta("spk", "SPK_DEFENDER")
		# Giustiniani'nin adamları karışık: Cenevizli ve Rum, zırhı ayrı (beşi de aynı pelerinli mızrakçıydı)
		d.set_meta("gderi_tip", ["ceneviz_asker", "biz_muhafiz", "biz_mizrakci", "ceneviz_asker", "biz_mizrakci"][i])
		d.set_meta("gderi_tohum", i / 2)
		# Rampanın (x LANE_X ± 1) yanında, kenarından uzak: dibindeki adam rampanın kenarına itilip havada kalıyordu
		d.position = TOPLAN + Vector3(2.4 + (i % 3) * 1.0, 0, -0.3 + (i / 3) * 0.8)
		if not sur.eski_mi:
			d.position = _yerde(TOPLAN + Vector3(2.0 + (i % 3) * 1.0, 0, 0.2 + (i / 3) * 0.8))
		add_child(d)
		if i % 2 == 0:
			d.equip("spear_shield", Color("5a2a24"))
		else:
			preload("res://scripts/level/battle_extras.gd").kilic_ver(d)
		men.append(d)
	# Leon: Rum okçu, Giustiniani'nin bölüğünde. Baskının sonunda okla vurulup siperin önüne düşer.
	leon = Person.new({"coat": Color("5a6a7a"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": false})
	leon.set_meta("no_talk", true)
	leon.set_meta("spk", "SPK_LEON")          # ayrı konuşmacı: kart "Okçu Leon" der, yakındaki savunucu onun yerine konuşmaz
	# Savunucuların grubunun arkasında-yanında, Tolga'nın bakışı arada adam olmadan ona düşer. Korkuluğun (z 18,8–19,6)
	# içinde: eskiden z 20'de, korkuluğun hendek tarafındaydı; köprüye yürürken korkuluğun üstünden süzülüp setin
	# üstünde havada kalıyordu (VISAUDIT float, koşuların ~%15'i)
	leon.position = RETURN + Vector3(2.3, 0, 1.15) if sur.eski_mi else _yerde(TOPLAN + Vector3(1.9, 0, 1.75))
	add_child(leon)
	leon.equip("bow")                         # "okçuyum" diyordu, elinde yay yoktu
	men.append(leon)
	# Surda okçular ve nöbetçiler (kapının iki yanında; dönerken örtü ateşi açarlar)
	# yeni: sur yolunun savunanları ovadan görünür (dense: 22o/37o kalıbı; yeni dış surun dişleri insan boyu)
	Garrison.land_walls(self, [Vector2(LANE_X - 2.5, LANE_X + 2.5)], [Vector2(LANE_X - 12.0, LANE_X + 12.0)], [], 36, 47.0, true,
		not sur.eski_mi, false, null if sur.eski_mi else sur)
	Garrison.sakin_yap(self)      # huruç boyunca oklar kendi adamlarının yoluna iniyordu: atlılar çıkınca başlar


func _bridge_y(z: float) -> float:
	if z <= BRIDGE_Z0:
		return clampf((z - 16.2) / (BRIDGE_Z0 - 16.2), 0.0, 1.0) * BRIDGE_Y
	return lerpf(BRIDGE_Y, 0.04, clampf((z - BRIDGE_Z0) / (BRIDGE_Z1 - BRIDGE_Z0), 0.0, 1.0))


## Tekerlekli ahşap kalkan: dikine kalaslar, iki tekerlek, arkasında destek ayağı; atış delikleri
func _mantlet(p: Vector3, i: int) -> Node3D:
	var m := Node3D.new()
	m.name = "Mantlet%d" % i
	m.position = p
	add_child(m)
	preload("res://scripts/level/mutfak.gd").manto(m, 2.55, 2.1, true, i)      # ASCI 44: kutulardı; atış deliği de gerçek boşluk
	var s := Props.solid(m, Vector3(2.6, 2.3, 0.4), Vector3(0, 1.15, 0.0), Color.WHITE)
	s.get_child(0).visible = false
	Props.interactable(m, "mantlet_%d" % i, Vector3(3.0, 2.4, 2.2), Vector3(0, 1.2, -0.9))
	return m


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH36B_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH36B_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.global_position = TOPLAN + Vector3(1.5, 0.05, 0.3)      # rampanın yanında (eskiden rampanın içinde doğuyordu)
	if not sur.eski_mi:
		player.global_position = _yerde(TOPLAN + Vector3(0.6, 0.0, 1.0)) + Vector3(0, 0.05, 0)      # basamağın dibi, adamların yanı
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.2)
	# Dört söz tek zincir, oyuncu serbest. Adamlar Giustiniani "Kalas köprüden geçin" derken yürür (emir herkes geçtikten sonra,
	# kazıcıların önünde söyleniyordu); oyuncu köprüye erken çıkarsa o an. Leon'un sözü ancak oyuncu yanındayken (_leon_tanisir).
	# Talim (42b) oynandıysa Leon tercümanı tanır
	var o42 := Siege.outcome(42)
	_l01 = "D36_L_01_T1" if o42 == "42.1" else ("D36_L_01_T2" if o42 == "42.2" else "D36_L_01")
	phase = "cross"
	walls.dawn_to(0.12, 60.0)
	Lore.scatter(self, "36b")
	player.frozen = false
	# Önce silah: Giustiniani köprünün başına yürürken Tolga yere saplı kılıcı ve kalkanı alır
	_kusam_kur()
	hud.set_objective(tr("UI_OBJ36_KUSAN"), _kusam.global_position + Vector3(0, 1.0, 0))
	var sozler: Array = [["SPK_NIHAT", "D36_N_01"], ["SPK_GIUST", "D36_G_01"], ["SPK_TOLGA", "D36_T_01"], ["SPK_GIUST", "D36_G_02", _cikis_emri]]
	if GameState.autotest:
		_l01_dendi = true
		sozler.append(["SPK_LEON", _l01])
	hud.say_chain(sozler)
	_giust_basa()
	_leon_tanisir()
	if GameState.autotest:
		_on_interact("kusam")
	var bos := 0.0
	while not (_cikildi and _kusandi):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if player.global_position.z > _kopru_once().z + 1.5:
			_cikis_emri()
			break
		if _kusandi:
			if _yatay(player.global_position, _kopru_once()) < 2.6:
				_gec_hedefi()          # köprünün başına vardı: iş bitti, sıradaki hedef hemen
			continue
		bos += get_process_delta_time()
		if bos > 25.0:              # almadı: adamlardan biri getirip verir
			await _kusam_getir()
	_gec_hedefi()
	if GameState.autotest:
		while hud.chain_busy():
			await get_tree().process_frame
		player.global_position = Vector3(LANE_X + 1.0, O.y + 0.05, CROSS_Z + 1.5)
	# Hendek geçildi: söz beklenmez. Dövüşe girecek üç kişi ovaya inince (ya da en geç on dört saniyede) baskın başlar
	var bek := 0.0
	var sin_yaz := false
	while true:
		await get_tree().process_frame
		if get_tree().paused or player.global_position.z < CROSS_Z or player.global_position.y < O.y - 0.5:
			continue
		bek += get_process_delta_time()
		if GameState.autotest:
			break
		var hazir := _ovada(men[0]) and _ovada(men[1]) and _ovada(giust)
		if bek >= 14.0 or (hazir and not hud.chain_busy()):
			break
		if not sin_yaz:
			sin_yaz = true
			hud.set_objective(tr("UI_OBJ36_HAZIR"), Vector3(LANE_X + 1.5, O.y + 1.0, 44.0 + O.z))
	await _fight()
	await _burn_phase()
	await _photo_phase()
	await _retreat()
	await _back_inside()
	await _end_chapter()


var _kusam: Node3D
var _kusandi := false
var _cikildi := false              # adamlar köprüye yürüdü (G_02 ya da oyuncu köprüye çıktı)
var _gec_yazildi := false
var _l01 := "D36_L_01"
var _l01_dendi := false


## "Kalas köprüden geçin": adamlar bu sözle yürür
func _cikis_emri() -> void:
	if _cikildi:
		return
	_cikildi = true
	_advance_men()
	if _kusandi:
		_gec_hedefi()


func _gec_hedefi() -> void:
	if _gec_yazildi or phase != "cross":
		return
	_gec_yazildi = true
	hud.set_objective(tr("UI_OBJ36_CROSS"), ObjectiveMarker.yol([_kopru_once() + Vector3(0, 1.5, 0), _kopru_sonra() + Vector3(0, 1.5, 0),
		Vector3(LANE_X, O.y + 1.2, CROSS_Z + 1.0)]))


func _ovada(m: Node3D) -> bool:
	return m.global_position.z > (BRIDGE_Z1 if sur.eski_mi else sur.hendek_z1()) + 2.0


## Leon kendini oyuncunun yanındayken tanıtır (altı metre ötede, sırtı dönük söylüyordu): köprüde ya da siperin önünde. O ana dek
## yanına düşmezse yakma sırasında, konuşma mesafesinde
func _leon_tanisir() -> void:
	while is_inside_tree() and not _l01_dendi and not phase in ["retreat", "home"]:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused or not _cikildi or not phase in ["cross", "burn", "photo"] or hud.chain_busy() or hud.line_open or player.frozen:
			continue
		if not is_instance_valid(leon) or not leon.visible or _yatay(leon.global_position, player.global_position) > (4.5 if phase == "cross" else 9.0):
			continue
		_l01_dendi = true
		if not _walking.has(leon):
			leon.face_toward(player.global_position)
		hud.soz_akisi([["SPK_LEON", _l01]], {"konusan": leon, "menzil": 11.0})


## Tolga'nın silahı: toprağa saplı kılıç, yanına dayalı kalkan (dövüşte elinde yoktan beliriyordu)
func _kusam_kur() -> void:
	_kusam = Node3D.new()
	_kusam.name = "Kusam"
	add_child(_kusam)
	_kusam.global_position = _yerde(TOPLAN + (Vector3(-2.2, 0, 1.0) if sur.eski_mi else Vector3(-3.3, 0, 2.3)))
	if not sur.eski_mi:      # kalkanın yüzü ve kılıcın düzü oyuncunun geldiği yana (arkadaki kazık ve namlunun sırtı görünüyordu)
		_kusam.rotation.y = atan2(3.9, -1.3)
	var k := Node3D.new()
	k.name = "Kilic"
	_kusam.add_child(k)
	var Mut := preload("res://scripts/level/mutfak.gd")
	k.position = Vector3(0.24, 0.0, 0)
	Mut.coklu(k, "silah/silah_spathion", [Mut._yasli_kilic(Vector3(0.05, 0.84, 0.02), Vector3(-0.02, -0.12, 0))])      # ucu toprakta
	var g := Node3D.new()
	g.name = "Kalkan"
	_kusam.add_child(g)
	g.position = Vector3(-0.2, 0.0, 0.1)
	var yat := Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.UP, -PI * 0.5)
	Mut.coklu(g, "silah/silah_bizans_kalkan", [Transform3D(yat * Basis.from_scale(Vector3(0.32, 0.95, 0.62)), yat * Vector3(0, 0.475, 0))], {"duz": true})
	var kaz := Node3D.new()      # kalkanın dayandığı kazık
	_kusam.add_child(kaz)
	Mut.direkler(kaz, [[Vector3(-0.2, -0.1, -0.16), Vector3(-0.2, 0.92, -0.2), 0.035]], Color("5a4028"), 8)
	Props.interactable(_kusam, "kusam", Vector3(1.2, 1.3, 1.2), Vector3(0, 0.65, 0))


func _kusan() -> void:
	if _kusandi:
		return
	_kusandi = true
	hud.set_prompt("")
	var it := _kusam.get_node_or_null("Interact_kusam")
	if it:
		it.queue_free()
	if not Stage.fast():
		for ad: String in ["Kalkan", "Kilic"]:
			var n := _kusam.get_node_or_null(ad) as Node3D
			if n == null:
				continue
			player.reach_grab(n.global_position + Vector3(0, 0.6, 0))
			await get_tree().create_timer(0.28, false).timeout
			Audio.sfx("sword_clash" if ad == "Kilic" else "cloth", -16.0 if ad == "Kilic" else -10.0, 1.3)
			var tw := n.create_tween().set_parallel()
			tw.tween_property(n, "global_position", player.camera.global_transform * Vector3(0.45 if ad == "Kilic" else -0.5, -0.75, -0.3), 0.35).set_trans(Tween.TRANS_SINE)
			await tw.finished
			n.visible = false
			player.release_grab()
	_kusam.visible = false
	if phase == "cross" and _cikildi:
		_gec_hedefi()
	elif phase == "cross" and player.global_position.z < _kopru_once().z:
		hud.set_objective(tr("UI_OBJ36_BASA"), _kopru_once() + Vector3(0, 1.5, 0))


## Boş duran oyuncuya silahını yakındaki bir savunucu getirir
func _kusam_getir() -> void:
	var a: Person = null
	for m in men:
		if m != leon and not _walking.has(m) and _yatay(m.global_position, _kusam.global_position) < 9.0 \
				and (a == null or _yatay(m.global_position, _kusam.global_position) < _yatay(a.global_position, _kusam.global_position)):
			a = m
	if a:
		var q := _yerde(_kusam.global_position + Vector3(0.9, 0, 0.2))
		a.face_toward(q)
		var tw := a.create_tween()
		tw.tween_property(a, "global_position", q, maxf(0.2, a.global_position.distance_to(q) / 2.2))
		await tw.finished
		if _kusandi or not is_instance_valid(a):
			return
		a.emote("reach")
		await get_tree().create_timer(0.4, false).timeout
	_kusan()


## Giustiniani önden köprünün başına yürür, geçenlerin yolunun kenarında durup bekler
func _giust_basa() -> void:
	if sur.eski_mi or Stage.fast():
		return
	var q := _yerde(_kopru_once() + Vector3(-1.75, 0, -0.5))
	await get_tree().create_timer(2.5, false).timeout
	giust.face_toward(q)
	var tw := giust.create_tween()
	var p0 := giust.global_position
	tw.tween_method(func(k: float) -> void: giust.global_position = _yerde(p0.lerp(q, k)), 0.0, 1.0, p0.distance_to(q) / 1.9)
	await tw.finished
	if not _walking.has(giust):
		giust.face_toward(player.global_position + Vector3(0, 1.5, 0))


## Adamlar köprüden geçip siperin önüne yayılır (yürüyerek; kendi şeritlerinde)
func _advance_men() -> void:
	var spots: Array[Vector3] = []
	for i in men.size():
		spots.append(Vector3(LANE_X - 6.0 + i * 2.2, O.y, 42.5 + O.z + (i % 2) * 1.0))
		_yer36[men[i]] = spots[i]
	spots.append(Vector3(LANE_X - 2.0, O.y, 41.0 + O.z))     # Giustiniani
	_yer36[giust] = spots.back()
	var all: Array[Person] = men.duplicate()
	all.append(giust)
	# Rampanın dibine yakın olan önce çıkar ve aynı şeritte arka arkaya gelenler arasında rampaya varış payı kalır:
	# setin üstünde rampanın başından ileride duranlar önce geri yürüyüp sonra rampaya dönüyor, önden çıkanla aynı
	# şeritte karşı karşıya gelip iç içe kalıyordu (0,75 sn arayla; v0.99.74'te de 6 koşunun 2'sinde VISAUDIT overlap)
	var order := range(all.size())
	var bas := _kopru_once()
	order.sort_custom(func(a: int, b: int): return all[a].global_position.distance_to(bas) < all[b].global_position.distance_to(bas))
	if not sur.eski_mi and not Stage.fast():
		order.erase(all.size() - 1)      # Giustiniani köprünün başında emrini verir, en son o geçer
		order.append(all.size() - 1)
	for k in order.size():
		var i: int = order[k]
		var yan := -0.45 if k % 2 == 0 else 0.45
		if not sur.eski_mi:
			# yeni: köprüden hedefinin yanındaki şeritten iner (sol şeritten inip sağa dönen sağ şeritten ineninin yolunu
			# kesiyordu: köprünün ucunda VISAUDIT overlap, tur0_yeni_def_2)
			yan = 0.45 if spots[i].x > LANE_X + 0.1 else -0.45
		_walk_bridge(all[i], spots[i], 1.5 * k, false, yan)


## Köprü yolu: kapının önü → rampa → kalas → ova; sonra hedef. Adım hızında, kalasın üstünde.
func _walk_bridge(p: Person, to: Vector3, delay: float, back := false, side := 0.0, sira_z := -1.0) -> void:
	# Önceki yürüyüşü (çıkış) hâlâ sürüyorsa durur. Otomatik testte (zaman ölçeği 3) geri çekilme çıkış bitmeden
	# başlıyordu: iki yürüyüş aynı adamı çekiştirdi (ışınlanır gibi sıçradı), eskisi bitince _walking'den silindi, adam
	# bir başkasıyla aynı noktadan aynı anda yola çıkıp köprü boyunca onunla iç içe yürüdü (VISAUDIT overlap (−17,5; 47,2),
	# t36b sondası). Sıra çağrıda alınır: beklemesi uzun eski bir çağrı yenisini durduramaz.
	var no := int(_yurume_no.get(p, 0)) + 1
	_yurume_no[p] = no
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if not is_instance_valid(p) or phase == "home" or int(_yurume_no.get(p, 0)) != no:
		return
	var eski = _yurume_tw.get(p)
	if eski is Tween and (eski as Tween).is_valid():
		(eski as Tween).kill()
	var pts: Array[Vector3] = []
	# Köprüde iki sıra (kalas iki metre): arka arkaya gidenler iç içe girmesin
	var lane := LANE_X + side
	if not sur.eski_mi:
		# yeni: teras (parateikhion açıklığının önü) → köprünün yakın ucu → karşı uç → ova (yükseklik zeminden: _walk_y)
		var on := _kopru_once() + Vector3(side, 0, 0)
		var sn := _kopru_sonra() + Vector3(side, 0, 0)
		var y0 := Vector3(lane, 0.0, sur.hendek_z0() - 0.4)
		var y1 := Vector3(lane, 0.0, sur.hendek_z1() + 0.4)
		pts.assign([sn, y1, y0, on, to] if back else [on, y0, y1, sn, to])
		if back and sira_z >= 0.0:
			pts.insert(0, sn + Vector3(0, 0, 0.6 + sira_z))      # sıra yeri: şeridin önünde, köprü ucundan geriye
		elif back:
			# Sırasız geri yürüyüş (köprüde durdurulan savunucu, Giustiniani): geçtiği noktalara geri yürümez, eve doğru (−z)
			# önündeki ilk noktadan sürer (köprüdeki adam ovaya, sıraya inenlerin akışına karşı yürüyordu: CI #351, t36c)
			var zp := p.global_position.z
			while pts.size() > 1 and pts[0].z > zp - 0.2:
				pts.remove_at(0)
	elif back:
		pts = [Vector3(lane, 0, BRIDGE_Z1 + 0.6), Vector3(lane, _bridge_y(BRIDGE_Z0), BRIDGE_Z0), Vector3(lane, 0, 16.6), to]
	else:
		pts = [Vector3(lane, 0, 16.6), Vector3(lane, _bridge_y(BRIDGE_Z0), BRIDGE_Z0), Vector3(lane, 0.04, BRIDGE_Z1 + 0.6), to]
		# Setin üstünde yanda duran, rampaya dibinden girer: çapraz yürüyen rampanın yan yüzüne (0,5–0,9 m) sıçrıyordu
		var dx := p.global_position.x - LANE_X
		if sur.eski_mi and absf(dx) > 1.0 and p.global_position.z > 16.1 and p.global_position.z < BRIDGE_Z0:
			pts.insert(0, Vector3(LANE_X + signf(dx) * 1.25, 0.0, 16.5))
	_walking[p] = true
	var n := 0
	var detoured := false
	var _dolandi := {}      # yeni sette geri yürüyüşte dolanılan bacaklar (ilk ve son)
	while n < pts.size():
		var q: Vector3 = pts[n]
		# Son bacak (kalasın ucundan yerine): önceden varıp duran birinin içinden geçecekse yanından dolanır (önce
		# çıkan Giustiniani yerinde dururken arkadan gelen savunucu düz yolda onun içinden yürüyordu: VISAUDIT overlap)
		# yeni set: geri çekilmenin ilk bacağında da (yayıldığı yerden sıra yerine giderken yerinde duran Giustiniani'nin içinden
		# geçiyordu: VISAUDIT overlap (−19,9; 51,6))
		var son_bacak := n == pts.size() - 1
		if ((not back and son_bacak and not detoured) or (back and not sur.eski_mi and (n == 0 or son_bacak) and not _dolandi.has(n))):
			detoured = true
			_dolandi[n] = true
			var via := _detour(p, p.global_position, q)
			if via != Vector3.INF:
				pts.insert(n, via)
				q = via
		n += 1
		if _sonda36:
			_bacak36[p] = "%d/%d>%s" % [n, pts.size(), (q * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.1)]
		var from := p.global_position
		var d := from.distance_to(q)
		if d < 0.05:
			continue
		_yon[p] = Vector2(q.x - from.x, q.z - from.z).normalized()
		if phase == "home" and back:
			if int(_yurume_no.get(p, 0)) == no:
				_walking.erase(p)
			return
		var tw := p.create_tween()
		_walks.append(tw)
		_yurume_tw[p] = tw
		tw.tween_method(func(k: float):
			var at := from.lerp(q, k)
			at.y = _walk_y(at)
			# Aynı yöne yürüyenin 0,75 m gerisine girecek adım atılmaz, yerinde beklenir: hızlandırılmış testte yükte bir kare
			# 0,4–1 m sürüyor; adımdan sonra durmak arkadakini öndekinin 0,17 m yanına bırakıyordu (sonda t36c)
			if not sur.eski_mi and _takipte_dur(p, at, q - from):
				tw.set_speed_scale(0.001)
				return
			p.global_position = at
			# Aynı şeritte önündeki adama yetişirse yavaşlar (farklı yerden çıkıp aynı hızla yürüyenler köprünün
			# dibinde iç içe giriyordu: yükte VISAUDIT overlap). Çıkışta da: şeride varış yolu kişiden kişiye farklı,
			# arkadan gelen öndekine köprünün başında yetişip içine giriyordu (Giustiniani ve bir savunucu, %30 koşu)
			var hiz := 0.12 if _lane_blocked(p, at, q - from) else 1.0
			if not sur.eski_mi and _yol_ver(p, at, q):
				hiz = 0.02
			tw.set_speed_scale(hiz * (1.6 if phase == "fight" and not back else 1.0))      # çarpışma başladı: geride kalan koşar
			if (q - from).length() > 0.1:
				p.look_at(p.global_position + Vector3(q.x - from.x, 0, q.z - from.z), Vector3.UP)
				p.rotate_y(PI), 0.0, 1.0, d / 2.6)
		await tw.finished
		if int(_yurume_no.get(p, 0)) != no:
			return          # yeni yürüyüş başladı (o _walking'i tutar)
	if int(_yurume_no.get(p, 0)) == no:
		_walking.erase(p)


var _yurume_no := {}      # kişi → son başlayan köprü yürüyüşünün sırası (eskisi durur)
var _yurume_tw := {}      # kişi → o yürüyüşün tween'i
var _yon := {}            # kişi → yürüdüğü bacağın yönü (yerde, birim)


## Yürüyen biri (karşıdan gelmeyen) p'nin gideceği yerin 0,75 m önünde, 0,5 m yanında mı: o zaman p adım atmaz, bekler.
## Hız sıfır değil 0,001: tween'in geri çağrısı sürsün, önü açılınca yürüyüş kendiliğinden devam etsin. Yalnız aynı yöne
## gidenler sayılınca dolanma bacağında yana yürüyen öndeki atlanıyor, arkadaki köprü başında onun 0,1 m'sine basıyordu
## (sonda t36c). Karşıdan gelen (yönler 107°'den açık) sayılmaz: ikisi de durup kalırdı, onu _yol_ver çözer. Kesişen
## yollarda ikisi de birbirini önünde sayarsa listede önce gelen geçer; üst üste olanlardan listede sonra gelen bekler.
## Yürümeyen sayılmaz (onu _detour dolandırır, _lane_blocked yavaşlatır). "0,45 m içindekine yaklaştıran adım atılmaz"
## kuralı da denendi: varış yerlerinde yeni yakınlaşmalar doğurdu (40 koşuda eşik altı 0,05 → 0,25 sn), geri alındı.
func _takipte_dur(p: Person, at: Vector3, dir: Vector3) -> bool:
	var d := Vector2(dir.x, dir.z)
	if d.length() < 0.01:
		return false
	d = d.normalized()
	var hep: Array = men + [giust]
	for o in hep:
		if o == p or not is_instance_valid(o) or not o.visible or not _walking.has(o):
			continue
		var oy: Vector2 = _yon.get(o, Vector2.ZERO)
		if oy.dot(d) < -0.3:
			continue
		var rel := Vector2(o.global_position.x - at.x, o.global_position.z - at.z)
		if rel.length() < 0.3:
			if hep.find(o) < hep.find(p):
				return true
			continue
		var along := rel.dot(d)
		if along <= 0.0 or along >= 0.75 or absf(rel.cross(d)) >= 0.5:
			continue
		var ters := -rel
		var o_along := ters.dot(oy)
		if o_along > 0.0 and o_along < 0.75 and absf(ters.cross(oy)) < 0.5 and hep.find(p) < hep.find(o):
			continue
		return true
	return false


## Süren köprü yürüyüşünü durdurur: kişi yerinde kalır, yürüyüş sırası geçersizleşir (bekleyen çağrı da başlamaz).
func _yurume_dur(p: Person) -> void:
	_yurume_no[p] = int(_yurume_no.get(p, 0)) + 1
	var tw = _yurume_tw.get(p)
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	_walking.erase(p)


## Yeni set (TAŞIMA-7): birleşme noktasında yol verme. Geri çekilmede herkes yayıldığı yerden aynı noktaya (köprünün uzak ucu,
## şeridin girişi) farklı yönlerden yürüyor; _lane_blocked yalnız kendi yürüme yönüne baktığı için iki kişi oraya aynı anda
## varıp iç içe giriyordu (VISAUDIT overlap (−17,5; 47,7), sonda SONDA36YAKIN). 0,8 m içindeki yürüyen biri p'nin hedefine
## p'den yakınsa p bekler (o geçince devam eder).
func _yol_ver(p: Person, at: Vector3, q: Vector3) -> bool:
	var dq := Vector2(at.x - q.x, at.z - q.z).length()
	for o in men + [giust]:
		if o == p or not is_instance_valid(o) or not o.visible or not _walking.has(o):
			continue
		var op: Vector3 = o.global_position
		var ileri := Vector2(op.x - at.x, op.z - at.z).dot(Vector2(q.x - at.x, q.z - at.z)) > 0.0      # o, p'nin önünde (hedef yönünde)
		if ileri and Vector2(op.x - at.x, op.z - at.z).length() < 0.8 and Vector2(op.x - q.x, op.z - q.z).length() < dq - 0.05:
			if _sonda36:
				print("SONDA36YOLVER p=%s o=%s at=%s" % [p.name.right(4), o.name.right(4), (at * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.01)])
			return true
	return false


## Yürünen yerin yüksekliği: rampa ve kalas (2 m eninde) ya da setin zemini. Yeni: aşağı ışın (sahanlık, basamak, köprü,
## teras, ova; kişiler sayılmaz), ışın yoksa setin zemini.
func _walk_y(at: Vector3) -> float:
	if not sur.eski_mi:
		return _yer_y(at)
	if at.z > 16.1 and at.z < BRIDGE_Z1 + 0.2 and absf(at.x - LANE_X) < 1.0:
		return _bridge_y(at.z)
	return Assault.ground_y(at.x, at.z) if at.z > 16.1 else 0.0


## a→b düz yolu (yerde) duran birinin 0,75 m yakınından geçiyorsa onun yanından dolanma noktası; yoksa INF. Yürüyenler
## sayılmaz (önden giden ilerler; ona yetişmeyi _lane_blocked yavaşlatır): ilk bulunan yürüyen olunca yerinde duran atlanıyordu.
func _detour(p: Person, a: Vector3, b: Vector3) -> Vector3:
	var a2 := Vector3(a.x, 0, a.z)
	var b2 := Vector3(b.x, 0, b.z)
	for o in men + [giust]:
		if o == p or not is_instance_valid(o) or not o.visible or _walking.has(o):
			continue
		var op := Vector3(o.global_position.x, 0, o.global_position.z)
		if op.distance_to(a2) < 0.8:
			continue
		var c := Geometry3D.get_closest_point_to_segment(op, a2, b2)
		if c.distance_to(op) >= 0.75:
			continue
		# Duranın oyuncudan uzak yanından: yakın yandan geçen, konuşan Giustiniani ile kamera arasına giriyordu
		# (D36_G_BURN VISAUDIT personhidden, (-24,8, 41,1))
		var perp := (b2 - a2).cross(Vector3.UP).normalized()
		var pp := Vector3(player.global_position.x, 0, player.global_position.z) if is_instance_valid(player) else op
		var away := perp if (op + perp).distance_to(pp) > (op - perp).distance_to(pp) else -perp
		var via := op + away * 1.2          # _lane_blocked'ın 1,1 m'sinin dışında: yanından geçerken sürünmesin
		via.y = _walk_y(via)
		return via
	return Vector3.INF


## Yürüdüğü yönde (dir: bacağın yönü) 1,1 m içinde, 0,5 m yanında biri var mı. Eskiden "önde" köprü yönüne (+z) göre
## ölçülüyordu: rampanın dibine geri (-z) ya da yana inen, önündekini arkasında sayıp içine yürüyordu (Leon ve bir
## savunucu rampanın dibinde, CI VISAUDIT overlap (-23,2, 16,5)).
func _lane_blocked(p: Person, at: Vector3, dir: Vector3) -> bool:
	var d := Vector2(dir.x, dir.z)
	if d.length() < 0.01:
		return false
	d = d.normalized()
	var hep: Array = men + [giust]
	for o in hep:
		if o == p or not is_instance_valid(o) or not o.visible:
			continue
		var rel := Vector2(o.global_position.x - at.x, o.global_position.z - at.z)
		# Tam üst üste (aynı noktadan aynı anda yola çıkan iki kişi): ikisi de öbürünü önünde saymıyordu (along 0), köprü
		# boyunca iç içe yürüdüler (t36b sondası). Listede sonra gelen bekler.
		if rel.length() < 0.05:
			if hep.find(o) < hep.find(p):
				return true
			continue
		var along := rel.dot(d)
		if along > 0.0 and along < 1.1 and absf(rel.cross(d)) < 0.5:
			return true
	return false


func _fight() -> void:
	phase = "fight"
	if hud.chain_busy():      # köprüde başlayan söz siperin dibinde sürmez
		hud.zincir_birak()
		while hud.chain_busy():
			await get_tree().process_frame
	hud.set_objective("")
	# Biri gölgeyi görür, kazmalar durur, başlar çevrilir; emir o an gelir (kazıcılar on metre ötedeki söze aldırmıyordu)
	for i in diggers.size():
		_kazici_gorur(diggers[i], 0.12 * absf(i - 2.5))
	await hud.say("SPK_GIUST", "D36_G_GO")
	Audio.sfx("war_cry", -4.0, 1.05)
	Audio.intensity(2, "walls_night")
	# Kazıcılar kazmayı atıp ordugâha kaçar; önlerine nöbetçi azaplar karanlıktan koşarak gelir (kazıcı göz önünde başka bir
	# askere dönüşüyordu, sonra "Kazıcılar kaçtı" deniyordu). Rakip sayısı, gücü ve dövüş yeri aynı
	var spots: Array = []
	var from: Array = []
	for i in diggers.size():
		var dg := diggers[i]
		spots.append(dg.global_position + Vector3(0, 0, 1.5))
		from.append(dg.global_position + (Vector3(0, 0, 1.5) if Stage.fast() else Vector3(1.6, 0, 12.0)))
		_kazici_kacar(dg, i)
	diggers.clear()
	giust.look_target = null
	# Leon arkadan siperin ötesine ok atar (yerinden kıpırdamadan bakıyordu)
	_leon_ok = preload("res://scripts/npc/archer_loop.gd").new()
	_leon_ok.set("reach", Vector2(15.0, 24.0))
	_leon_ok.set("yan", 2.5)
	leon.add_child(_leon_ok)
	var r: Dictionary = await WaveRunner.run(self, hud, player, [
		{"specs": _foe_specs(6, spots), "max_active": 2, "skill": 0.3, "allies": 3, "limit": 75.0, "from": from, "rally": 0.0,
			"intro": _dostlar}], "spathion")
	_dost_bekle.clear()
	_giust_yerinde()
	giust.look_target = player
	if is_instance_valid(_leon_ok):
		_leon_ok.set("sakin", true)
	_fights_won += int(r["won"])
	_kills += int(r.get("kills", 0))
	Audio.intensity(1, "walls_night")
	walls.dawn_to(0.3, 70.0)


func _kazici_gorur(dg: Person, sn: float) -> void:
	if Stage.fast():
		return
	await get_tree().create_timer(0.05 + sn, false).timeout
	if not is_instance_valid(dg):
		return
	dg.set_activity("")
	dg.face_toward(player.global_position)
	dg.emote("surprise")


## Kazmayı, küreği olduğu yere atar, ordugâha koşar, meşalelerin ışığından çıkıp karanlıkta kaybolur
func _kazici_kacar(dg: Person, i: int) -> void:
	if Stage.fast():
		dg.queue_free()
		return
	dg.set_activity("")
	dg.drop_tools()
	var alet := Items.tool_model("pickaxe" if i % 2 == 0 else "shovel")
	add_child(alet)
	var yer := _yerde(dg.global_position + Vector3(0.55, 0.3, -0.15 + 0.1 * (i % 3)))
	alet.global_position = dg.global_position + Vector3(0.2, 0.9, 0.2)
	alet.rotation = Vector3(0.3, 0.7 * i, PI * 0.5)
	var at := alet.create_tween().set_parallel()
	at.tween_property(alet, "global_position", yer + Vector3(0, 0.06, 0), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	at.tween_property(alet, "rotation:x", 0.0, 0.32)
	at.chain().tween_callback(func() -> void: Audio.sfx_at("land_thud", alet, -14.0, 1.5))
	await get_tree().create_timer(0.1 + 0.13 * ((i * 2) % 5), false).timeout
	if not is_instance_valid(dg):
		return
	if i % 2 == 0:
		Audio.sfx_at("crowd_gasp", dg, -10.0, 0.95 + 0.04 * i)
	var a := dg.global_position
	var b := Vector3(a.x - 1.2 + 0.5 * (i % 4), a.y, 94.0 + O.z + (i % 3) * 1.5)
	var tw := dg.create_tween()
	tw.tween_method(func(k: float) -> void:
		var q := a.lerp(b, k)
		q.y = _walk_y(q)
		dg.global_position = q
		dg.face_toward(Vector3(b.x, q.y, b.z + 4.0)), 0.0, 1.0, a.distance_to(b) / (4.3 + 0.12 * i))
	await tw.finished
	if is_instance_valid(dg):
		dg.queue_free()


## Dövüş bitti: Giustiniani bulunduğu yerde kendisidir (yerine koşup orada belirmez; söz sırası onda)
func _giust_yerinde() -> void:
	if not is_instance_valid(_melee):
		return
	for r: Dictionary in _melee._risen.duplicate():
		if r["src"] != giust:
			continue
		var d = r["d"]
		if is_instance_valid(d) and d.alive():
			var yer := Vector3(d.global_position.x, _walk_y(d.global_position), d.global_position.z)
			var don: float = d.global_rotation.y
			DEVIR.birak(d, true, false, true)
			giust.global_position = yer
			giust.rotation = Vector3(0, don, 0)
			d.queue_free()
		giust.visible = true
		giust.process_mode = Node.PROCESS_MODE_INHERIT
		_melee._risen.erase(r)


## Yardıma koşan üç kişi Giustiniani'nin kendi adamlarıdır: eskiden yoktan üç yabancı geliyor, adamlar kazıcıların
## arasında dikilip bakıyor, yabancılar da dövüşten sonra ovada unutuluyordu. Sayı ve güç aynı (110 can, 16 hasar).
## Üçten biri Giustiniani'dir: "Şimdi! Kalkanlara!" deyip kılıcı elinde seyrediyordu.
func _dostlar() -> void:
	_melee = get_node_or_null("Melee") as Melee
	if _melee == null:
		return
	_melee.rallied_allies = 3      # WaveRunner taze dost çağırmasın
	_dost_bekle.assign([men[1], giust, men[0]])


const DOST_CEKIL := 45.0           # bu cana inen dost yerine çekilir ("Kayıp: yok"); payı canına eklenir, dövüşte dayanması aynı

func _dost_yokla(delta: float) -> void:
	if not is_instance_valid(_melee):
		return
	for m: Person in _dost_bekle.duplicate():
		if not is_instance_valid(m) or (not sur.eski_mi and m.global_position.z < sur.hendek_z1() + 2.0):
			continue               # köprüde: ovaya inince katılır
		_dost_bekle.erase(m)
		_yurume_dur(m)
		var d := Duelist.new({}, "spathion", 0.45, m == men[0], m)      # aynı adam: kendi gövdesi (Devir)
		d.name_key = "SPK_DEFENDER"
		d.max_hp = 110.0 + DOST_CEKIL
		d.hp = d.max_hp
		d.damage = 16.0
		d.team = 0
		if m == giust:
			d.name_key = "SPK_GIUST"
		_melee._raise(m, d)
		# Dövüşten sonra siperin önündeki yerine döner
		var ev := _yerde(_yer36.get(m, d.global_position))
		DEVIR.yeni_yer(d, ev)
		(_melee._risen.back() as Dictionary)["home"] = ev
	for r: Dictionary in _melee._risen:
		var d = r["d"]
		if r["back"] or not is_instance_valid(d) or not d.alive() or d.hp > DOST_CEKIL:
			continue
		d.team = 2                 # rakipler onu bırakır
		_melee.allies.erase(d)
		if d.state in [Duelist.St.DOWN, Duelist.St.STAGGER]:
			continue               # önce ayağa kalkar
		d.target = null
		d.hold_back = false
		var ev: Array[Vector3] = [r["home"]]
		d.path = ev
		d.run_speed = 2.6
		r["back"] = true
		r["t"] = 0.0
	# Kalanlar kazıcılara döner
	var bakan: Array[Person] = [giust]
	bakan.append_array(men)
	for p in bakan:
		if not p.visible or _walking.has(p) or p.get_parent() is Duelist:
			continue
		var yakin := INF
		var yon := Vector3.ZERO
		for f in _melee.foes:
			if is_instance_valid(f) and f.alive():
				var v: Vector3 = f.global_position - p.global_position
				if v.length() < yakin:
					yakin = v.length()
					yon = v
		if yakin < INF and Vector2(yon.x, yon.z).length() > 0.3:
			p.rotation.y = lerp_angle(p.rotation.y, atan2(yon.x, yon.z), clampf(delta * 4.0, 0.0, 1.0))
	# Köprü ağzını tutanlar seyretmez: ara ara seslenir, yeni geleni gösterir
	_nara_t -= delta
	if _nara_t <= 0.0:
		_nara_t = randf_range(2.4, 4.4)
		var p: Person = [men[2], men[3], men[4]][randi() % 3]
		if p.visible and not _walking.has(p):
			p.emote("cheer" if randf() < 0.5 else "point")
			Audio.sfx_at("heave_shout", p, -9.0, randf_range(0.95, 1.12))


var _nara_t := 2.0


func _foe_specs(n: int, spots: Array) -> Array:
	var out := []
	for i in n:
		out.append({"pos": spots[i % spots.size()], "blade": "kilij", "shield": i % 3 == 1, "name": "SPK_AZAP",
			"look": {"coat": [Color("8a6a4a"), Color("6a4a3a"), Color("7a5a3a")][i % 3], "pants": Color("e8e0d0"), "hat": "turban",
			"mustache": true, "beard": i % 2 == 0}})
	return out


## Meşale: adamlardan biri yakıp verir; üç kalkanı yak
func _burn_phase() -> void:
	phase = "burn"
	_atlilari_hazirla()
	# Giustiniani herkes yerine varınca konuşur: hızlandırılmış testte çıkış yürüyüşü sürerken "yakın" repliği başlıyordu,
	# köprüden yürüyen savunucu oyuncuyla onun arasından geçti (VISAUDIT personhidden D36_G_BURN, sonda t36c). Normal
	# oyunda dövüş boyunca hepsi çoktan varmış olur: bekleme yok.
	var bekle := 0.0
	while bekle < 8.0 and not _walking.is_empty():
		bekle += get_process_delta_time()
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
	if not Stage.fast():
		_mesale_getir()          # söz sürerken yola çıkar: sonra beklenmez
	giust.emote("point")
	await hud.say("SPK_GIUST", "D36_G_BURN")
	await _take_torch()
	player.frozen = false      # meşale elde: söz siperlere yürürken
	hud.say_chain([["SPK_TOLGA", "D36_T_TORCH"]])
	_update_objective()
	_yakma_isleri()
	if GameState.autotest:
		for i in 3:
			player.global_position = (MANTLETS[i] as Vector3) + Vector3(0, 0.05, -2.2)
			await get_tree().process_frame
			_on_interact("mantlet_%d" % i)
	# Boş durulursa iş beklemez: yarım dakika sonra adamlardan biri kendi meşalesiyle en yakın kalkanı yakar
	var bos := 0.0
	var son := burned
	while burned < 3:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		bos = bos + get_process_delta_time() if son == burned else 0.0
		son = burned
		if bos > 30.0:
			bos = 0.0
			_adam_yakar()
	hud.set_prompt("")
	if not Stage.fast():
		await get_tree().create_timer(1.0, false).timeout      # son uzatma görünür, sonra meşale atılır
	_drop_torch()
	walls.dawn_to(0.45, 60.0)


## Yakma sürerken bölük boş durmaz, oyuncuyla kalkanların arasından da çıkar: üç mızraklı siperin önünde ordugâha dönük kalkan
## sırası kurar, iki kılıçlı kazıcıların toprak dolu küfelerini devirir
var _kufeler: Array[Node3D] = []

func _yakma_isleri() -> void:
	if Stage.fast() or sur.eski_mi:
		return
	var z := TRENCH_Z - 2.7
	for k in 3:
		var m: Person = men[[2, 4, 0][k]]
		var on := func() -> void:
			m.create_tween().tween_property(m, "rotation:y", 0.0, 0.35)
		_ise_yuru(m, [Vector3(LANE_X - 3.4 - 0.25 * k, O.y, 47.2 + O.z), Vector3(LANE_X - 2.6 - 1.25 * k, O.y, z)], on, 0.3 + 0.8 * k)
	for k in 2:
		var kf := _kufeler[k]
		var m: Person = men[[3, 1][k]]
		_ise_yuru(m, [Vector3(LANE_X + 3.7, O.y, 46.4 + O.z), Vector3(kf.global_position.x - 0.35, O.y, kf.global_position.z - 0.95)],
			_kufe_devir.bind(m, kf), 0.6 + 1.0 * k)


## Kendi işine yürür (köprü yürüyüşüyle aynı defter: geri çekilme emri gelince _walk_bridge devralır)
func _ise_yuru(p: Person, yol: Array, isi: Callable, gecik: float) -> void:
	await get_tree().create_timer(gecik, false).timeout
	var t := 0.0
	while is_inside_tree() and is_instance_valid(p) and (not p.visible or _walking.has(p) or p == _mesaleci or _mesgul(p)) and t < 14.0:
		t += get_process_delta_time()
		await get_tree().process_frame
	if not is_instance_valid(p) or not p.visible or _mesgul(p) or not phase in ["burn", "photo"]:
		return
	var no := int(_yurume_no.get(p, 0)) + 1
	_yurume_no[p] = no
	_walking[p] = true
	p.look_target = null
	for q: Vector3 in yol:
		var a := p.global_position
		var u := _yatay(a, q)
		if u < 0.1:
			continue
		_yon[p] = Vector2(q.x - a.x, q.z - a.z).normalized()
		var tw := p.create_tween()
		_walks.append(tw)
		_yurume_tw[p] = tw
		tw.tween_method(func(k: float) -> void:
			var at := a.lerp(q, k)
			at.y = _walk_y(at)
			var pu := _yatay(at, player.global_position)
			if (pu < 0.9 and pu < _yatay(p.global_position, player.global_position)) or _takipte_dur(p, at, q - a):
				tw.set_speed_scale(0.001)      # oyuncunun içinden yürümez, çekilmesini bekler
				return
			tw.set_speed_scale(1.0)
			p.global_position = at
			p.face_toward(at + Vector3(q.x - a.x, 0, q.z - a.z)), 0.0, 1.0, u / 2.7)
		await tw.finished
		if int(_yurume_no.get(p, 0)) != no:
			return
	_walking.erase(p)
	if phase in ["burn", "photo"]:
		isi.call()


func _kufe_devir(m: Person, kf: Node3D) -> void:
	m.face_toward(kf.global_position)
	m.emote("swing")
	await get_tree().create_timer(0.38, false).timeout
	if not is_instance_valid(kf):
		return
	Audio.sfx_at("land_thud", kf, -7.0, 0.9)
	var tw := kf.create_tween()
	tw.tween_property(kf, "rotation:x", PI * 0.5, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Vfx.dust(self, kf.global_position + Vector3(0, 0.15, 0.6), 0.8)
	preload("res://scripts/level/moloz.gd").topak(self, _yerde(kf.global_position + Vector3(0, 0.6, 0.72)), 0.42, Color("5e4a36"), 77)


func _adam_yakar() -> void:
	var i := -1
	for k in 3:
		if not _burned[k] and (i < 0 or _yatay(MANTLETS[k], giust.global_position) < _yatay(MANTLETS[i], giust.global_position)):
			i = k
	var a: Person = null
	for m in men:
		if m != leon and is_instance_valid(m) and m.visible and not _mesgul(m) and (a == null or _yatay(m.global_position, MANTLETS[i]) < _yatay(a.global_position, MANTLETS[i])):
			a = m
	if a == null:
		return
	_yurume_dur(a)
	a.hold_item(_mesale_yap(), false, false)
	var ev := a.global_position
	for q: Vector3 in [MANTLETS[i] + Vector3(0.5, 0, -1.7), ev]:
		q.y = _walk_y(q)
		a.face_toward(q)
		var tw := create_tween()
		tw.tween_property(a, "global_position", q, maxf(0.2, a.global_position.distance_to(q) / 2.6))
		await tw.finished
		if not is_instance_valid(a) or phase != "burn":
			break
		if q != ev and not _burned[i]:
			a.face_toward(MANTLETS[i])
			a.emote("point")
			await get_tree().create_timer(0.5, false).timeout
			_burn_mantlet(i, false)
			await get_tree().create_timer(0.8, false).timeout
	if is_instance_valid(a):
		a.release_item()


func _mesale_yap() -> Node3D:
	var mesale := Node3D.new()
	Flame.add(mesale, Vector3(0, 0.27, 0), 0.16, 0.32, 0.7).name = "Alev"
	EsyaModel.alet(mesale, "esya_mesale", 0.0, 0.0, AABB(Vector3(-0.05, -0.34, -0.05), Vector3(0.1, 0.64, 0.1)), ["Alev"])
	return mesale


## Gövdesi hâlâ dövüşçüde ya da oradan dönüyor: ona iş verilmez (meşaleyi alan adam önce ters yöne, siperdeki yerine yürüyordu)
func _mesgul(p: Person) -> bool:
	return Stage.dovuste(p) or p.has_meta("devir_donuyor")


var _mesaleci: Person              # meşaleyi getiren (kılıcını kınına sokar)
var _mesale_el: Node3D             # onun elindeki meşale
var _mesaleci_geldi := false

## Kılıçlılardan yakın olanı kılıcını kınına sokar, yanan meşaleyi oyuncunun yanına getirir (eli boş geliyor, meşale önünde
## havada beliriyordu)
func _mesale_getir() -> void:
	for l: Array in [[men[3], men[1]], [men[2], men[4], men[0]]]:
		for m: Person in l:
			if m.visible and not _walking.has(m) and not _mesgul(m) and (_mesaleci == null or _yatay(m.global_position, player.global_position) < _yatay(_mesaleci.global_position, player.global_position)):
				_mesaleci = m
		if _mesaleci != null:
			break
	var g := _mesaleci
	if g == null:
		_mesaleci_geldi = true
		return
	_yurume_dur(g)
	g.look_target = null
	g.unequip("Kilic")
	Audio.sfx_at("cloth", g, -8.0)
	_mesale_el = _mesale_yap()
	g.hold_item(_mesale_el, false, false)
	var t := 0.0
	while t < 9.0 and is_instance_valid(g) and phase == "burn":
		var pp := player.global_position
		var v := Vector3(pp.x - g.global_position.x, 0, pp.z - g.global_position.z)
		if v.length() <= 1.4:
			break
		var dt := 0.0 if get_tree().paused else get_process_delta_time()
		var at := g.global_position + v.normalized() * minf(2.9 * dt, v.length() - 1.35)
		at.y = _walk_y(at)
		g.global_position = at
		g.face_toward(pp)
		t += dt
		await get_tree().process_frame
	_mesaleci_geldi = true


func _take_torch() -> void:
	if _torch:
		return
	# Adamlardan biri yanına gelip yanan meşaleyi uzatır ("Meşaleyi al": kimse vermiyordu, elde beliriyordu)
	var giver: Person = _mesaleci
	if giver != null:
		var t := 0.0
		while not _mesaleci_geldi and t < 9.0:
			t += get_process_delta_time()
			await get_tree().process_frame
		giver.face_toward(player.global_position)
		player.frozen = true
		await Stage.oyuncu_don(player, giver.global_position + Vector3(0, 1.35, 0), 0.35)
	else:
		for m in men:
			if m != leon and is_instance_valid(m) and m.visible and not _mesgul(m) and (giver == null or m.global_position.distance_to(player.global_position) < giver.global_position.distance_to(player.global_position)):
				giver = m
	if giver and _mesaleci == null:
		var to := player.global_position
		to.y = giver.global_position.y
		var gap := giver.global_position.distance_to(to)
		if gap > 1.6:
			giver.face_toward(to)
			var tw := create_tween()
			tw.tween_property(giver, "global_position", giver.global_position.move_toward(to, gap - 1.3), 0.05 if Handover.instant() else minf(1.6, (gap - 1.3) / 1.6))
			await tw.finished
		player.face(giver.global_position + Vector3(0, 1.5, 0))
	Audio.sfx("fire_crackle", -10.0)
	_torch = Node3D.new()
	_torch.set_meta("transient", true)
	player.camera.add_child(_torch)
	_torch.position = Vector3(-0.3, -0.42, -0.62)      # sol elde (kameraya sabit, elsizdi)
	_torch.rotation_degrees = Vector3(18, 0, 8)
	Props.cyl(_torch, 0.025, 0.6, Vector3(0, -0.1, 0), Color("4a3020"), Vector3.ZERO, 6)
	Props.cyl(_torch, 0.045, 0.12, Vector3(0, 0.22, 0), Color("2a2420"), Vector3.ZERO, 8)
	Flame.add(_torch, Vector3(0, 0.27, 0), 0.16, 0.32, 0.7).name = "Alev"
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a40")
	l.light_energy = 1.4
	l.omni_range = 7.0
	l.position = Vector3(0, 0.45, 0)
	_torch.add_child(l)
	# G38: bezi ziftli meşale; alev ve ışık aynı
	EsyaModel.alet(_torch, "esya_mesale", 0.0, 0.0, AABB(Vector3(-0.05, -0.34, -0.05), Vector3(0.1, 0.64, 0.1)), ["Alev"])
	var tut := _torch.position
	if giver:
		var tgt := _torch.position
		_torch.global_position = giver.global_position + Vector3(0, 1.25, 0) + (player.global_position - giver.global_position).normalized() * 0.4
		if is_instance_valid(_mesale_el) and _mesale_el.is_inside_tree():
			_torch.global_position = _mesale_el.global_position      # onun elinden seninkine
			giver.release_item()
			_kilic_ceker(giver)
		var tt := create_tween()
		tt.tween_property(_torch, "position", tgt, 0.05 if Handover.instant() else 0.4).set_trans(Tween.TRANS_SINE)
	player.free_hold = Vector3(-0.3, -0.5, -0.58)
	if _torch.has_node("GModel"):
		player.sol_tut(tut, _torch.basis.y)


func _kilic_ceker(p: Person) -> void:
	await get_tree().create_timer(1.1, false).timeout
	_mesaleci = null           # işine gidebilir (_ise_yuru)
	if is_instance_valid(p) and p in [men[1], men[3]]:
		preload("res://scripts/level/battle_extras.gd").kilic_ver(p)
		Audio.sfx_at("sword_clash", p, -20.0, 1.5)


## Meşale elden yok olmaz: yere atılır, yerde yanmayı sürdürür
func _drop_torch() -> void:
	player.free_hold = Vector3.INF
	if _torch == null:
		return
	var t := _torch
	_torch = null
	if Stage.fast() or not is_instance_valid(t) or not t.is_inside_tree():
		t.queue_free()
		return
	if t.has_meta("transient"):
		t.remove_meta("transient")
	t.reparent(self, true)
	var on := -player.global_transform.basis.z
	var yer := _yerde(player.global_position + on * 0.9 - player.global_transform.basis.x * 0.5 + Vector3(0, 0.3, 0)) + Vector3(0, 0.05, 0)
	var a := t.global_transform
	var b := Transform3D(Basis(Vector3.UP, player.rotation.y + 0.6) * Basis(Vector3.BACK, PI * 0.47), yer)
	var tw := t.create_tween()
	tw.tween_method(func(k: float) -> void:
		t.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)),
			a.origin.lerp(b.origin, k) + Vector3(0, 0.5 * k * (1.0 - k), 0)), 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void:
		Audio.sfx_at("land_thud", t, -10.0, 1.3)
		Vfx.sparks(self, t.global_position + Vector3(0, 0.1, 0)))


func _burn_mantlet(i: int, oyuncu := true) -> void:
	if _burned[i]:
		return
	_burned[i] = true
	burned += 1
	var m := _mantlets[i]
	if oyuncu and is_instance_valid(_torch):
		# Meşale kalkana uzatılır, alev değince geri çekilir (E'ye basınca kalkan kendiliğinden yanıyordu)
		var home := _torch.position
		var hold := player.free_hold
		var fast := 0.05 if Handover.instant() else 0.0
		var tw := _torch.create_tween()
		tw.tween_property(_torch, "position", home + Vector3(0.2, 0.1, -0.45), fast if fast > 0.0 else 0.22).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(player, "free_hold", hold + Vector3(0.2, 0.1, -0.45), fast if fast > 0.0 else 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(fast if fast > 0.0 else 0.3)
		tw.tween_property(_torch, "position", home, fast if fast > 0.0 else 0.35).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(player, "free_hold", hold, fast if fast > 0.0 else 0.35).set_trans(Tween.TRANS_SINE)
	Audio.sfx("fire_crackle", -4.0, 0.9 + i * 0.05)
	Vfx.fire(m, Vector3(0, 0.4, 0.1), 1.1)
	for c in m.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var mat := mi.get_active_material(0)
			if mat is BaseMaterial3D:
				var dm := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				dm.albedo_color = dm.albedo_color.darkened(0.55)
				mi.material_override = dm
		elif c is MultiMeshInstance3D:      # perdenin kalasları (Mutfak.manto) da kararır
			var mm := ((c as MultiMeshInstance3D).multimesh.duplicate()) as MultiMesh
			for k in mm.instance_count:
				mm.set_instance_color(k, mm.get_instance_color(k).darkened(0.6))
			(c as MultiMeshInstance3D).multimesh = mm
	var it := m.get_node_or_null("Interact_mantlet_%d" % i)
	if it:
		it.queue_free()
	if oyuncu:
		hud.bark("SPK_TOLGA", "D36_T_BURN_%d" % burned, 2.2)
	_update_objective()


func _photo_phase() -> void:
	phase = "photo"
	player.frozen = true
	if is_instance_valid(_leon_ok):
		_leon_ok.queue_free()
		leon.set_activity("")
	_leon_yerine()
	_okcular_gelir()
	_atlilar_belirir()             # "ordugâh uyanıyor": uzakta birer birer meşaleli atlılar
	player.frozen = false      # ordugâh uyanırken donuk beklenmez
	hud.say_chain([["SPK_NIHAT", "D36_N_PHOTO"]])
	# Nihat "yanan kalkanlar, arkada surlar" ister: kare kalkanların siper tarafından, surlara doğru çekilir (şehir tarafından
	# çekilen karede arkada Osmanlı siperi duruyordu). Vizör yalnız orada açılır
	var target := Node3D.new()
	_mantlets[1].add_child(target)
	target.position = Vector3(2.6, 2.6, -5.0)
	var yer := Vector3(LANE_X + 1.6, O.y + 1.3, TRENCH_Z - 1.1)
	hud.set_objective(tr("UI_OBJ36_PHOTO2"), yer)
	cam = TespitCam.new(player, hud, target, "siege36")
	hud.add_child(cam)
	cam.max_dist = 45.0
	cam.cone_deg = 22.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	var orada := false
	while not cam.done and t < (3.0 if GameState.autotest else 40.0):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest or cam._busy:
			continue
		var simdi := player.global_position.z > (MANTLETS[1] as Vector3).z + 0.9 and absf(player.global_position.x - LANE_X) < 11.0
		cam.active = simdi
		if simdi != orada:
			orada = simdi
			if simdi:
				hud.set_objective(tr("UI_OBJ36_PHOTO"), target.global_position)
			else:
				hud.set_objective(tr("UI_OBJ36_PHOTO2"), yer)
	cam.stop()
	hud.set_objective("")


## Davullar: sipahiler ordugâhtan çıkar. Geri çekil; Leon'u kaldır ya da bırak.
func _retreat() -> void:
	phase = "retreat"
	Audio.sfx("drum_boom", -2.0, 0.8)
	var taban := get_tree().create_timer(0.1 if Stage.fast() else 11.5, false)      # süre çubuğu eskisi kadar sonra başlar
	await get_tree().create_timer(0.4, false).timeout
	Audio.sfx("drum_boom", -2.0, 0.75)
	Audio.intensity(2, "walls_night")
	hud.bark("SPK_DEFENDER", "D36_D_RIDERS", 3.0)
	_spawn_riders()
	_okcular_uyan()
	walls.dawn_to(0.7, RIDE_TIME + 10.0)
	if is_instance_valid(_melee):
		_melee.restore_now()       # dönüşü bitmemiş dost kalmasın: herkes köprüye
	_giust_yerinde()
	# Emir, dönüş ve hedef davulla birlikte (on iki saniye kimse kıpırdamıyor, oyuncunun hedefi olmuyordu)
	hud.say_chain([["SPK_GIUST", "D36_G_BACK"]])
	_donus_hedefi()
	_leon_onu_acilir()
	_adamlar_doner()
	# Leon okla vurulur, siperin önüne düşer
	await _leon_down(not Stage.fast())
	player.frozen = false      # tehlike sürerken donulmaz: emir ve yardım çağrısı koşarken duyulur
	if phase == "retreat":
		_donus_hedefi()
		if GameState.autotest:
			await _yardim_cagirir()
		else:
			_yardim_cagirir()
			_tehlike()
	while phase == "retreat" and taban.time_left > 0.0:
		await get_tree().process_frame
	if phase == "retreat":         # söz bitmeden içeri giren oyuncunun ardından çubuk başlamaz
		_ride_t = 0.0
		_okcular_ates()
		_sayac = true
	if GameState.autotest:
		if GameState.autotest_variant != "leave":
			player.global_position = LEON_AT + Vector3(0.8, 0.05, -0.6)
			await get_tree().process_frame
			_on_interact("leon")
		await get_tree().create_timer(0.5, false).timeout
		if sur.eski_mi:
			player.global_position = RETURN + Vector3(1.5, 0.05, 0.6)
			if _leon_follow:
				leon.global_position = RETURN + Vector3(2.2, 0.0, 1.0)      # korkuluğun (z 18,8) önünde, içine girmeden
		else:
			# yeni: sahanlıkta (kapının önü); Leon bir basamak aşağıda, arkasında
			player.global_position = RETURN + Vector3(0.2, 0.05, 0.3)
			if _leon_follow:
				leon.global_position = _yerde(RETURN + Vector3(1.9, 0.0, 0.65))
		# Leon'suz varış bölümü bitirmez: kapı E ile onaylanır (ya da süre dolar)
		while phase == "retreat" and GameState.autotest_variant == "leave":
			await get_tree().process_frame
			if _kapi_acik:
				_on_interact("kapi")
	while phase == "retreat":
		await get_tree().process_frame
	hud.set_chase("", 0.0)
	hud.set_objective("")


var _lhelp := false

## Leon'un yardım çağrısı: emrin ardından, o hâlâ yerdeyse. Bakış yalnız oyuncu duruyorsa yumuşakça ona döner (emre uyup koşan
## oyuncunun başı bir anda geri çevriliyordu)
func _yardim_cagirir() -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	if phase != "retreat" or _leon_follow or _taken:
		return
	if Vector2(player.velocity.x, player.velocity.z).length() < 0.4 and not player.frozen:
		Stage.oyuncu_don(player, leon.global_position + Vector3(0, 0.5, 0), 0.8)
	_lhelp = true
	await hud.say_chain([["SPK_LEON", "D36_L_HELP"]])
	_lhelp = false


func _adamlar_doner() -> void:
	# Yeni sette (TAŞIMA-7): köprünün uzak ucuna en yakın olan önce, sırayla; her biri şeridin önünde kendi sıra yerine
	# (köprü ucundan 1,2 m arayla geriye) yürür, oradan tek sıra köprüye girer. Herkes aynı noktaya farklı yönlerden yürüyünce
	# iki kişi oraya aynı anda varıp iç içe giriyordu (VISAUDIT overlap (−17,5; 47,7), sonda SONDA36YAKIN).
	var sira: Array = []
	for i in men.size():
		if men[i] != leon:
			sira.append(i)
	# Yeni sette köprüde (ya da surun tarafında) olan ovadaki sıraya geri yürümez. Otomatik testte (zaman ölçeği 3) çıkış
	# yürüyüşü bitmeden geri çekilme başlıyor: köprünün üstündeki adama uzaklık sırasında sıranın en arkası düşüyordu; ovaya,
	# sıraya inenlerin akışına karşı aynı şeritte yürüdü, ikisi de öbürüne yol verip yarım metrede kaldı (CI #351 VISAUDIT
	# overlap (−17,7; 49,8), sonda t36c). Emir anında köprüdekilerin çıkış yürüyüşü durur; onlar surun tarafına yakın olan
	# önce, sırasız, bulundukları yerden eve gider; ovadakilerin sırası (köprü ucuna yakın olan önce) bunlardan sonra başlar.
	var yolda := func(m: Node3D) -> bool: return not sur.eski_mi and m.global_position.z < sur.hendek_z1() + 0.5
	if not sur.eski_mi:
		# Yalnız köprüdekiler durur: ovada yürürken durdurulan, yanından geçtiği Giustiniani'nin 0,3 m yanında donup
		# sırasını bekliyordu (sonda t36c, 1/6|5/5). Ovadakiler eskisi gibi yürüyüşlerini sürdürüp sıraya oradan çıkar.
		for i in sira:
			if yolda.call(men[i]):
				_yurume_dur(men[i])
		var uc := _kopru_sonra()
		sira.sort_custom(func(a: int, b: int) -> bool:
			var ya: bool = yolda.call(men[a])
			if ya != yolda.call(men[b]):
				return ya
			if ya:
				return men[a].global_position.z < men[b].global_position.z
			return men[a].global_position.distance_to(uc) < men[b].global_position.distance_to(uc))
	var sira_no := 0
	for r in sira.size():
		var i: int = sira[r]
		# Savunucular sağa (çıktıkları yere) gider: hepsi sağ şeritten sırayla iner; Giustiniani sola gider, sol şeritten.
		# Şerit hedefin tarafında: sol şeritten inip sağa dönen, sağ şeritten inenin yolunu kesip içine giriyordu
		if sur.eski_mi:
			_walk_bridge(men[i], TOPLAN + Vector3(2.4 + (i % 3) * 1.0, 0, -0.3 + (i / 3) * 0.8), 0.8 + 0.8 * i, true, 0.45)
		elif yolda.call(men[i]):
			_walk_bridge(men[i], TOPLAN + Vector3(2.0 + (i % 3) * 1.0, 0, 0.2 + (i / 3) * 0.8), 0.8 + 0.9 * r, true, 0.45)
		else:
			_walk_bridge(men[i], TOPLAN + Vector3(2.0 + (i % 3) * 1.0, 0, 0.2 + (i / 3) * 0.8), 0.8 + 0.9 * r, true, 0.45, 1.2 * sira_no)
			sira_no += 1
	# yeni: Giustiniani'nin dönüş yeri savunucuların köprü başından toplanma yerine giden yolunun 1,5 m dışında (eski yeri
	# TOPLAN + (−0,6; 2,1) o yolun tam üstündeydi: arkadan gelen savunucu yerinde duran Giustiniani'nin içinden geçiyordu,
	# VISAUDIT overlap (−11,7; 19,4), sonda c36b_s15/s17). TOPLAN + (0; 3,8) de köprü ucundan doğudaki yerlerine çapraz
	# yürüyen savunucuların yolundaydı: 8 sondalı koşunun 6'sında biri 0,07–0,5 m yanından geçti, CI #345 VISAUDIT overlap
	# (−11,1; 21,0). Yeni yer basamak dibinin batısında, yolun güneyinde: 8 koşunun bütün izlerine en az 2,1 m.
	_walk_bridge(giust, TOPLAN + (Vector3(-2.6, 0, 0.5) if sur.eski_mi else Vector3(-2.4, 0, 0.8)), 4.2, true, -0.45)


## Leon bölümün asıl kararı: adıyla işaretlenir (hedef yalnız "Poternaya dön" diyordu; kapıya varınca bölüm bitiyordu).
## Omuzlanınca ya da götürülünce hedef kutusundaki satırı da kalkar.
func _donus_hedefi() -> void:
	var sec: Array = []
	if _leon_yerde and not _leon_follow and not _taken:
		sec = [[func(): return leon if not _leon_follow and not _taken and is_instance_valid(leon) and leon.visible else null,
			GameState.pad_text(tr("UI_OBJ36_LEON")), 1.0]]
	# İşaret hendeğin üstünden düz çizgide poternayı gösteriyordu: önce köprünün iki ucu, sonra poterna
	var yol: Array = []
	if player.global_position.distance_to(RETURN) > _kopru_once().distance_to(RETURN) + 0.5:
		yol = [_kopru_sonra() + Vector3(0, 1.5, 0), _kopru_once() + Vector3(0, 1.5, 0)]
	yol.append(RETURN + Vector3(0, 1.6, 0))
	hud.set_objective(tr("UI_OBJ36_BACK"), ObjectiveMarker.yol(yol), 1.6, sec, tr("UI_OBJ36_POSTERN"))


## Ordugâhtan iki okçu karanlıktan koşup sepetlerin ardına girer
func _okcular_gelir() -> void:
	if not _azap_ok.is_empty():
		return
	for i in 2:
		var a := Person.new({"coat": [Color("7a5a3a"), Color("5a3a2a")][i], "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": i == 1})
		a.set_meta("no_talk", true)
		var x := LANE_X + (-10.5 if i == 0 else 11.4)      # fotoğraf siperin üstünden çekilir: oyuncunun dibinde değil, iki uçta
		var son := Vector3(x, 0.0, TRENCH_Z + 0.75)
		var bas := Vector3(x + (0.6 if i == 0 else -0.6), 0.0, TRENCH_Z + 25.0 + i * 2.0)
		add_child(a)
		a.global_position = son if Stage.fast() else bas
		a.global_position.y = _walk_y(a.global_position)
		a.rotation.y = PI
		var n: Node = NISANCI.tak(a, player, {"silah": "yay", "pay": 0.3, "hasar": 0.0, "bekle": Vector2(3.0, 5.0), "menzil": 40.0, "yurur": false,
			"siper": func() -> bool: return not _sayac and _ride_t >= RIDE_TIME})
		n.call("dur")
		var kayit := {"p": a, "n": n, "tw": null}
		if not Stage.fast():
			var tw := a.create_tween()
			tw.tween_interval(0.5 + 0.7 * i)
			tw.tween_method(func(k: float) -> void:
				var at := bas.lerp(son, k)
				at.y = _walk_y(at)
				a.global_position = at, 0.0, 1.0, bas.distance_to(son) / 3.6)
			kayit["tw"] = tw
		_azap_ok.append(kayit)


## Geri çekilme boyunca okçular çekilenlere (arada oyuncuya) nişan alır; surdan yaylım gelince sepetlerin ardına siner
func _okcular_ates() -> void:
	for k: Dictionary in _azap_ok:
		if k["tw"] is Tween and (k["tw"] as Tween).is_running():
			continue
		k["n"].set("dost", men.filter(func(m: Person) -> bool: return m != leon) + [giust])
		k["n"].call("surdur")
	for m: Person in men + [giust]:
		if m != leon and is_instance_valid(m):
			DOST.tak(m, player, {"is": true, "izle": false})


## Leon'a en yakın okçu nişan alır ve atar; ok varana dek bekler. Atacak kimse yoksa false
func _leona_at(hedef: Vector3) -> bool:
	var sec: Dictionary = {}
	for k: Dictionary in _azap_ok:
		if sec.is_empty() or (k["p"] as Node3D).global_position.distance_to(hedef) < (sec["p"] as Node3D).global_position.distance_to(hedef):
			sec = k
	if sec.is_empty():
		return false
	if sec["tw"] is Tween and (sec["tw"] as Tween).is_valid():
		(sec["tw"] as Tween).kill()
	var n: Node = sec["n"]
	n.call("surdur")
	if not bool(n.call("at_simdi", hedef)):
		return false
	NISANCI.ses_at(sec["p"], "war_cry", -4.0, 1.1)
	var cikti := [false]
	n.connect("atti", func(_y: Vector3) -> void: cikti[0] = true, CONNECT_ONE_SHOT)
	var t := 0.0
	while not cikti[0] and t < 4.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	if not cikti[0]:
		return false
	await get_tree().create_timer(maxf(0.05, float(n.call("_ucus", n.call("_el_yeri"), hedef)) - 0.02), false).timeout
	# Uçan ok Leon'un bacağındakine dönüşür
	for u in (get_tree().current_scene if get_tree().current_scene else get_tree().root).get_children():
		if "omur" in u and "atan" in u and u.get("atan") == sec["p"]:
			u.queue_free()
	return true


## Fotoğraf çekilirken Leon siperin önüne, vurulacağı yere yürür (davul çalınca iki buçuk metre öteye ışınlanıyordu)
func _leon_yerine() -> void:
	if Stage.fast() or not leon.visible or _walking.has(leon):
		return
	var a := leon.global_position
	var b := LEON_AT
	var d := Vector2(b.x - a.x, b.z - a.z).length()
	if d < 0.4:
		return
	var tw := leon.create_tween()
	_leon_tw = tw
	tw.tween_method(func(k: float) -> void:
		var at := a.lerp(b, k)
		at.y = _walk_y(at)
		var pp := player.global_position
		var u := Vector2(at.x - pp.x, at.z - pp.z).length()
		if u < 0.9 and u < Vector2(leon.global_position.x - pp.x, leon.global_position.z - pp.z).length():
			tw.set_speed_scale(0.001)      # oyuncunun içinden yürümez, çekilmesini bekler
			return
		tw.set_speed_scale(1.0)
		leon.global_position = at
		leon.face_toward(Vector3(b.x, at.y, b.z)), 0.0, 1.0, d / 1.8)
	tw.tween_property(leon, "rotation:y", 0.4, 0.5)


## Leon okla vurulup yere düşer. canli: ok gelir, Leon sendeler, sırtüstü yıkılır, yayı elinden düşer; değilse doğrudan yatar.
## Yatışı battle_extras._lay ile aynı (kök sırtüstü döner, gövde zemine değer). Ok bacağında kalır; kalkınca kök dikleşir
## (_on_interact).
const OK_YER := Vector3(0.1, 0.62, 0.1)            # okun girdiği yer (Leon'un yereli: sağ uyluğun önü)
const OK_YON := Vector3(0.0, -0.2, -1.0)

func _leon_down(canli := false) -> void:
	if _leon_tw != null and _leon_tw.is_valid():
		_leon_tw.kill()
	var p0 := leon.global_position
	if canli and not _walking.has(leon) and p0.z > sur.hendek_z1() + 1.5 and Vector2(p0.x - LEON_AT.x, p0.z - LEON_AT.z).length() < 4.0:
		LEON_AT = Vector3(p0.x, LEON_AT.y, p0.z)      # yolu kesildiyse durduğu yerde vurulur
	else:
		canli = false
	var yon := OK_YON.normalized()
	_oku = MeshInstance3D.new()
	(_oku as MeshInstance3D).mesh = Assault.arrow_mesh()
	(_oku as MeshInstance3D).material_override = Crowd.material()
	_oku.set_meta("transient", true)
	var takili := Transform3D(Basis.looking_at(-yon, Vector3.UP), OK_YER - yon * 0.4)
	var zemin := Assault.ground_y(LEON_AT.x, LEON_AT.z)
	if canli:
		var hedef: Vector3 = leon.global_transform * OK_YER
		var cikis := hedef + Vector3(-3.0, 6.0, 26.0)
		var atildi: bool = await _leona_at(hedef)
		for k: Dictionary in _azap_ok:
			cikis = (k["p"] as Node3D).global_position + Vector3(0, 1.4, 0) if cikis.y > hedef.y + 3.0 else cikis
		add_child(_oku)
		_oku.visible = not atildi
		var ot := _oku.create_tween()
		ot.tween_method(func(k: float) -> void:
			var at := cikis.lerp(hedef, k) + Vector3(0, 1.6 * k * (1.0 - k), 0)
			_oku.global_transform = Transform3D(Basis.looking_at(-(hedef - cikis).normalized(), Vector3.UP), at), 0.0, 1.0, 0.02 if atildi else 0.45)
		await ot.finished
		_oku.visible = true
		remove_child(_oku)
		leon.add_child(_oku)
		_oku.transform = takili
		Audio.sfx_at("land_thud", leon, -4.0, 1.4)
		Duel.blood(self, hedef, (cikis - hedef).normalized(), 0.45)
		leon.look_target = null
		leon.set_meta("no_yield", true)
		# Sendeler: vurulan bacağının üstüne çöker gibi olur, sonra sırtüstü yıkılır
		var yaw := leon.rotation.y
		var st := leon.create_tween()
		st.tween_property(leon, "rotation", Vector3(0.16, yaw, -0.17), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		st.tween_property(leon, "rotation", Vector3(-0.12, yaw, 0.06), 0.24).set_trans(Tween.TRANS_SINE)
		await st.finished
		_yay_birak()
		leon.set_activity("dead")
		var dt := leon.create_tween().set_parallel()
		dt.tween_property(leon, "rotation", Vector3(-PI * 0.5, yaw, 0.0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		dt.tween_property(leon, "global_position:y", zemin + 0.13, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await dt.finished
		Audio.sfx_at("land_thud", leon, 0.0, 0.8)
		Vfx.dust(self, leon.global_position + Vector3(0, 0.1, 0), 0.5)
	else:
		leon.global_position = Vector3(LEON_AT.x, zemin + 0.13, LEON_AT.z)
		_yay_birak()
		leon.set_activity("dead")
		leon.rotation = Vector3(-PI * 0.5, 0.4, 0.0)
		leon.add_child(_oku)
		_oku.transform = takili
	_leon_yerde = true
	Props.interactable(self, "leon", Vector3(1.6, 1.4, 1.6), LEON_AT + Vector3(0, 0.6, 0))


var _leon_yerde := false           # vuruldu (işareti ve etkileşimi ondan sonra)


## Oyuncuyla Leon'un arasında duran bir adım yana çekilir (vuruluşu ve düşüşü bir savunucunun arkasında kalıyordu)
func _leon_onu_acilir() -> void:
	var a := player.global_position
	var b := leon.global_position
	var yon := Vector3(b.x - a.x, 0, b.z - a.z)
	if yon.length() < 1.5:
		return
	var boy := yon.length()
	yon /= boy
	var sag := yon.cross(Vector3.UP)
	for m: Person in men + [giust]:
		if m == leon or not is_instance_valid(m) or not m.visible or _walking.has(m):
			continue
		var v := m.global_position - a
		var ileri := v.x * yon.x + v.z * yon.z
		var yan := v.x * sag.x + v.z * sag.z
		if ileri < 0.4 or ileri > boy + 0.4 or absf(yan) > 1.1:
			continue
		var q := m.global_position + sag * ((1.5 if yan >= 0.0 else -1.5) - yan)
		q.y = _walk_y(q)
		m.create_tween().tween_property(m, "global_position", q, 0.7).set_trans(Tween.TRANS_SINE)


## Yay elinden düşer, yanında yerde kalır
func _yay_birak() -> void:
	leon.unequip("Bow")
	var y := Node3D.new()
	add_child(y)
	y.global_position = Vector3(LEON_AT.x - 0.65, Assault.ground_y(LEON_AT.x - 0.65, LEON_AT.z - 0.1) + 0.03, LEON_AT.z - 0.1)
	preload("res://scripts/level/mutfak.gd").coklu(y, "silah/silah_yay", [Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.09, 0.26, 0.98)), Vector3.ZERO)], {"duz": true})


## Surdaki okçular geri çekilenleri örter: oklar kendi adamlarının yoluna değil, atlıların duracağı yere düşer. Mızraklılar
## sakin kalır (aşağıda dürtecek kimse yok).
func _okcular_uyan(hemen := false) -> void:
	for n in get_tree().get_nodes_in_group("sur_dongu"):
		if not is_ancestor_of(n) or not "reach" in n:
			continue
		var o := n.get_parent() as Node3D
		if o == null:
			continue
		var uz := 60.0 + O.z - o.global_position.z
		n.set("reach", Vector2(uz - 1.0, uz + 8.0))
		n.set("sakin", false)
		if hemen:
			n.set("_t", 99.0)


func _at_ekle(i: int, gorunur := true) -> void:
	var h := Horse.new([Color("5a3a24"), Color("2a2420"), Color("8a6a4a")][i % 3], [Color("b3262d"), Color("2e4a7a")][i % 2])
	h.position = Vector3(LANE_X - 9.0 + i * 3.6, O.y, AT_Z0 + O.z + (i % 2) * 2.5)
	h.rotation.y = PI
	h.visible = gorunur
	riders.append(h)
	add_child(h)
	var rd := Person.new({"coat": [Color("2e4a7a"), Color("b3262d"), Color("3e4c68")][i % 3], "pants": Color("e8e0d0"), "hat": "helm",
		"mustache": true, "beard": i % 2 == 0})
	rd.set_meta("no_talk", true)
	add_child(rd)
	h.mount(rd)
	# Üç atlı meşaleyi elinde taşır, öbürleri mızraklı (meşale atın yanında, kimse tutmadan dimdik gidiyordu). Leon'u alacak
	# atlının iki eli boş kalmasın diye onda meşale yok
	if i in [0, AKINCI, 5]:
		rd.equip("torch")
		var tc := rd.find_child("Torch", true, false) as Node3D
		if tc:
			var l := OmniLight3D.new()
			l.position = Vector3(0, 0.95, 0)
			l.light_color = Color("ff9a40")
			l.light_energy = 2.2
			l.omni_range = 9.0
			tc.add_child(l)
	else:
		rd.equip("spear")


## Altı atlı yakma sırasında, kare kare ve gizli kurulur (hepsi davulla aynı karede kuruluyordu)
func _atlilari_hazirla() -> void:
	while riders.size() < 6 and phase in ["burn", "photo"]:
		_at_ekle(riders.size(), false)
		await get_tree().process_frame


## Karanlıkta, siperin kırk metre gerisinde birer birer görünürler: meşalesini yakan atlı seçilir (ovanın ortasında
## oyuncunun gözü önünde belirmeleri yerine)
func _atlilar_belirir() -> void:
	for i in 6:
		if not Stage.fast():
			await get_tree().create_timer(0.7 if i == 0 else 0.45, false).timeout
		if phase != "photo":
			return
		if i < riders.size() and is_instance_valid(riders[i]):
			riders[i].visible = true


func _spawn_riders() -> void:
	while riders.size() < 6:
		_at_ekle(riders.size())
	for h in riders:
		h.visible = true


## Kazılan siperin önündeki toprak setin üstünden geçen at yükselir (içinden geçiyordu; görünmez çarpışması var)
func _set_y(z: float) -> float:
	return 0.52 * (1.0 - smoothstep(0.5, 1.7, absf(z - (TRENCH_Z - 1.2))))


## i. atlının t anındaki hedefi ve hızı: [z, m/sn]. Karanlıktan adımla çıkar, bir daha yaklaşır, süre dolarken varacak gibi
## son düzlüğü dörtnala alır.
func _at_plan(i: int, t: float) -> Array:
	var ek := O.z + (i % 2) * 1.5
	# Okçuların menzili (z 58): atlılar orada durur. Leon yerdeyse onu alacak atlı yanına kadar iner.
	var son := 58.5 + ek
	if i == CAPTOR and not _leon_follow:
		son = LEON_AT.z + 1.4
	elif i == AKINCI:
		# Biri yaylım gelmeden köprünün ucuna dek sürer; oyuncunun yedi metre gerisinde kalır
		son = (BRIDGE_Z1 if sur.eski_mi else sur.hendek_z1()) + 5.5
		if player.global_position.z > son - 12.0:
			son = clampf(player.global_position.z + 7.0, son, 58.5 + ek)
	if i == CAPTOR and not _leon_follow:
		var h := riders[i] as Node3D
		var pp := player.global_position
		if absf(pp.x - h.position.x) < 1.4 and pp.z < h.position.z:
			son = maxf(son, pp.z + 2.2)      # oyuncunun üstüne binmez
	if t >= RIDE_TIME - (AT_Z2 + ek - son) / AT_KOS:
		return [son, AT_KOS]
	if t >= 13.0 + 0.3 * i:
		return [AT_Z2 + ek, AT_ADIM]
	if t >= 0.4 * i:
		return [AT_Z1 + ek, AT_ADIM]
	return [INF, 0.0]


func _atlilar(delta: float) -> void:
	if riders.is_empty():
		return
	if _sayac and phase == "retreat":
		_ride_t += delta
		hud.set_chase(tr("UI_CH36_RIDERS"), clampf(_ride_t / RIDE_TIME, 0.0, 1.0))
	var kosan := 0
	var yakin := INF
	for i in riders.size():
		var h: Horse = riders[i] as Horse if is_instance_valid(riders[i]) else null
		if not is_instance_valid(h):
			continue
		if _donen.has(i):
			_at_don(h, _donen[i], delta)
		elif phase == "retreat":
			var g := _at_plan(i, _ride_t)
			var z := h.position.z
			var yeni := move_toward(z, float(g[0]), float(g[1]) * delta) if float(g[0]) < z and _ride_t > 0.0 else z
			h.position = Vector3(h.position.x, O.y + _set_y(yeni), yeni)
			h.speed = float(g[1]) if yeni < z else 0.0
		if h.speed > 0.1:
			kosan += 1 + int(h.speed > 3.0)
			yakin = minf(yakin, h.global_position.distance_to(player.global_position))
	if _esir and riders.size() > CAPTOR and is_instance_valid(riders[CAPTOR]):
		leon.global_transform = _terki(riders[CAPTOR] as Horse)
	# Nal sesi: uzaktan boğuk, yaklaştıkça belirgin
	_nal_t -= delta
	if kosan > 0 and _nal_t <= 0.0:
		_nal_t = randf_range(0.16, 0.3) / (1.0 + kosan * 0.18)
		Audio.sfx("footstep_soft", lerpf(-11.0, -27.0, clampf((yakin - 6.0) / 44.0, 0.0, 1.0)) + randf_range(-2.0, 1.0), randf_range(0.6, 0.74))
	if _sayac and _ride_t >= RIDE_TIME:
		_sure_doldu()


## Dönüş: önce yerinde dolanır, sonra yol noktalarını izleyip karanlığa uzaklaşır; varınca durur
func _at_don(h: Horse, yol: Array, delta: float) -> void:
	if yol.is_empty():
		h.speed = 0.0
		return
	var d: Vector3 = (yol[0] as Vector3) - h.position
	d.y = 0.0
	if d.length() < 1.2:
		yol.remove_at(0)
		return
	var aci := atan2(d.x, d.z)
	h.rotation.y = rotate_toward(h.rotation.y, aci, 2.6 * delta)
	var v := AT_KOS if absf(angle_difference(h.rotation.y, aci)) < 0.6 else 2.0
	var p := h.position + h.basis.z * v * delta
	p.y = O.y + _set_y(p.z)
	h.position = p
	h.speed = v


func _geri_don(i: int) -> void:
	if _donen.has(i) or i >= riders.size() or not is_instance_valid(riders[i]):
		return
	var h := riders[i] as Horse
	var yol: Array = [Vector3(LANE_X - 9.0 + i * 3.6, 0, AT_Z0 + 3.0 + O.z)]
	if h.position.z < TRENCH_Z:      # siperi geçmiş olan sepetlerin arasından döner
		var gx := LANE_X + (-4.5 if i == AKINCI else 4.5)
		yol = [Vector3(gx, 0, 50.5 + O.z), Vector3(gx, 0, AT_Z0 + 3.0 + O.z)]
	h.rotation.y = PI - 0.05         # hepsi aynı yana dolanır
	_donen[i] = yol


## Süre doldu: surdaki okçuların yaylımı atlıları durdurur, çubuk kalkar, atlılar döner. Leon hâlâ yerdeyse yanına inen
## atlı onu alıp götürür.
func _sure_doldu() -> void:
	_sayac = false
	hud.set_chase("", 0.0)
	if not _leon_follow and leon.visible:
		_leon_taken()
	_yaylim()
	for i in riders.size():
		if i == CAPTOR and _taken:
			continue
		get_tree().create_timer(1.1 + 0.17 * i, false).timeout.connect(_geri_don.bind(i))


func _yaylim() -> void:
	_okcular_uyan(true)
	var kaynak: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group("sur_dongu"):
		if is_ancestor_of(n) and n.get_parent() is Node3D:
			kaynak.append((n.get_parent() as Node3D).global_position + Vector3(0, 1.5, 0.5))
	if kaynak.is_empty() or riders.is_empty():
		return
	Audio.sfx("war_cry", -12.0, 0.9)
	for k in 20:
		var i := k % riders.size()
		if (i == CAPTOR and _taken) or not is_instance_valid(riders[i]):
			continue
		var h := riders[i].global_position + Vector3(randf_range(-1.9, 1.9), 0, randf_range(-3.6, -1.3))
		h.y = Assault.ground_y(h.x, h.z)
		_ok_dusur(kaynak[randi() % kaynak.size()], h, 0.05 * k + randf_range(0.0, 0.1))


## Surdan yay çizip yere saplanan ok
func _ok_dusur(q: Vector3, hedef: Vector3, gecik: float) -> void:
	var a := MeshInstance3D.new()
	a.mesh = Assault.arrow_mesh()
	a.material_override = Crowd.material()
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.visible = false
	add_child(a)
	var u := q.distance_to(hedef)
	var yer := func(t: float) -> Vector3: return q.lerp(hedef, t) + Vector3(0, u * 0.32 * t * (1.0 - t), 0)
	var tw := a.create_tween()
	tw.tween_interval(maxf(0.01, gecik))
	if randf() < 0.35:
		tw.tween_callback(func() -> void: Audio.sfx("whoosh_fly", -13.0, randf_range(1.15, 1.45)))
	tw.tween_method(func(t: float) -> void:
		a.visible = true
		var yon: Vector3 = ((yer.call(minf(1.0, t + 0.02)) as Vector3) - (yer.call(maxf(0.0, t - 0.02)) as Vector3)).normalized()
		a.global_transform = Transform3D(Basis.looking_at(-yon, Vector3.UP if absf(yon.y) < 0.95 else Vector3.RIGHT), (yer.call(t) as Vector3) - yon * 0.39),
		0.0, 1.0, clampf(u / 38.0, 0.5, 1.5))
	tw.tween_callback(func() -> void:
		Vfx.dust(self, hedef, 0.3)
		if hedef.distance_to(player.global_position) < 5.0:
			Audio.sfx_at("land_thud", a, -11.0, 1.8))
	tw.tween_interval(20.0)
	tw.tween_callback(a.queue_free)


## Dönüşün tehlikesi: iki azap okçu oyuncunun yürüdüğü yere atar (oklar bir iki metre yanına, önüne saplanır; can götürmez),
## bir savunucu kolundan vurulur. Süre, hız ve çubuk aynı
func _tehlike() -> void:
	_yarala()
	while is_inside_tree() and phase == "retreat":
		await get_tree().create_timer(randf_range(1.5, 2.7), false).timeout
		if not is_inside_tree() or phase != "retreat" or (not _sayac and _ride_t >= RIDE_TIME):
			return
		if player.global_position.z > (BRIDGE_Z0 if sur.eski_mi else sur.hendek_z0()) - 1.0:
			_yakina_ok()


func _yakina_ok() -> void:
	var k: Dictionary = {}
	for j: Dictionary in _azap_ok:
		if is_instance_valid(j["p"]) and not (j["tw"] is Tween and (j["tw"] as Tween).is_running()) and (k.is_empty() or randf() < 0.5):
			k = j
	if k.is_empty():
		return
	var pp := player.global_position
	var bak := -player.global_transform.basis.z
	var yan := player.global_transform.basis.x
	var v := Vector3(player.velocity.x, 0, player.velocity.z).limit_length(4.5)
	var koprude := pp.z < (BRIDGE_Z1 if sur.eski_mi else sur.hendek_z1()) + 0.5
	for dene in 4:
		var sag := 1.0 if (dene + randi()) % 2 == 0 else -1.0
		var h := pp + bak * randf_range(1.0, 2.6) + yan * sag * (0.75 if koprude else randf_range(1.2, 2.2))
		var bos := true
		for m: Person in men + [giust]:
			if is_instance_valid(m) and m.visible and _yatay(m.global_position, h + v * 0.9) < 0.9:
				bos = false
		if not bos:
			continue
		# Nişancı gerçekten gerer ve atar; o an atamıyorsa ok yine onun yerinden kalkar
		if bool(k["n"].call("at_simdi", _yerde(h + v * 1.3 + Vector3(0, 0.6, 0)))):
			return
		var yer := _yerde(h + v * 0.7 + Vector3(0, 0.6, 0))
		var q: Vector3 = (k["p"] as Node3D).global_position + Vector3(0, 1.45, 0)
		_ok_dusur(q, yer, 0.0)
		DOST.tehdit(get_tree(), yer, "ok", clampf(q.distance_to(yer) / 38.0, 0.5, 1.5))
		return


var _yarali: Person

## Köprüye koşan kılıçlılardan biri sol kolundan vurulur: kılıcı düşer, öbür eliyle yarasını tutarak yürümeyi sürdürür
func _yarala() -> void:
	await get_tree().create_timer(1.6, false).timeout
	if phase != "retreat" or _azap_ok.is_empty():
		return
	var m: Person = null
	for a: Person in [men[3], men[1]]:
		if a.visible and _ovada(a) and (m == null or _yatay(a.global_position, player.global_position) < _yatay(m.global_position, player.global_position)):
			m = a
	if m == null or m.rig == null or m.rig.arm_l == null:
		return
	var q := Vector3.INF
	for k: Dictionary in _azap_ok:
		var p := (k["p"] as Node3D).global_position + Vector3(0, 1.45, 0)
		if q == Vector3.INF or p.distance_to(m.global_position) < q.distance_to(m.global_position):
			q = p
	var ok := MeshInstance3D.new()
	ok.mesh = Assault.arrow_mesh()
	ok.material_override = Crowd.material()
	ok.set_meta("transient", true)
	add_child(ok)
	var kol := m.rig.arm_l
	var tw := ok.create_tween()
	tw.tween_method(func(k: float) -> void:
		var h := kol.global_position + Vector3(0, -0.12, 0)
		var yon := (h - q).normalized()
		ok.global_transform = Transform3D(Basis.looking_at(-yon, Vector3.UP), q.lerp(h, k) + Vector3(0, 1.5 * k * (1.0 - k), 0) - yon * 0.39), 0.0, 1.0, 0.6)
	await tw.finished
	if not is_instance_valid(m) or phase != "retreat":
		ok.queue_free()
		return
	ok.reparent(kol, true)
	ok.scale = Vector3(1, 1, 0.6)
	Audio.sfx_at("fall_scream", m, -11.0, 1.2)
	Audio.sfx_at("land_thud", m, -7.0, 1.5)
	Duel.blood(self, kol.global_position, (q - kol.global_position).normalized(), 0.35)
	_yarali = m
	var kl := m.rig.elbow_r.get_node_or_null("Kilic") as Node3D
	if kl:
		var yk := Node3D.new()
		add_child(yk)
		yk.global_position = _yerde(m.global_position + m.global_transform.basis.x * -0.5 + Vector3(0, 0.4, 0)) + Vector3(0, 0.03, 0)
		preload("res://scripts/level/mutfak.gd").coklu(yk, "silah/silah_spathion", [Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.2, 0.92, 0.05)), Vector3.ZERO)], {"duz": true})
		m.unequip("Kilic")
	var tt := m.create_tween().set_loops()
	tt.tween_method(func(_k: float) -> void:
		var tut := m.rig.lock == 0
		m._uzan_w = move_toward(m._uzan_w, 1.0 if tut else 0.0, 4.0 * get_process_delta_time())
		if tut:
			var yara := kol.global_transform * Vector3(0.0, -0.16, 0.07)
			m._uzan_sol = false
			m._uzan_hedef = yara      # model eli yaraya değer (bebeğin açısıyla yirmi santim açıkta kalıyordu; Leon'un omuz kolundaki kusur)
			Rig.reach(m.rig.arm_r, m.rig.elbow_r, yara, Vector3.DOWN), 0.0, 1.0, 1.0)


var _fall_t := 0.0
var _fall_busy := false


## Korkuluksuz köprüden hendeğe düşen oyuncu köprünün başına geri alınır (bu bölümde tırmanma yok; çıkış 40 m ötedeki
## rampaydı, geçiş ve dönüş döngüleri sonsuza dek bekliyordu)
func _fall_rescue(delta: float) -> void:
	if not phase in ["cross", "retreat"] or _fall_busy or player.frozen or player.global_position.y > _dus_y():
		_fall_t = 0.0
		return
	_fall_t += delta
	if _fall_t < 1.5:
		return
	_fall_busy = true
	await hud.fade_to(1.0, 0.3)
	player.velocity = Vector3.ZERO
	if sur.eski_mi:
		player.global_position = Vector3(LANE_X, BRIDGE_Y + 0.15, BRIDGE_Z1 - 1.5 if phase == "retreat" else BRIDGE_Z0 + 1.5)
	else:
		player.global_position = Vector3(LANE_X, _deck_y() + 0.15, sur.hendek_z1() - 1.0 if phase == "retreat" else sur.hendek_z0() + 1.0)
	if _leon_follow:
		# Leon da köprüye alınır: hendekte kalıyor, kapıda "Leon geride" kuralı bölümü bitirmiyordu
		_trail.clear()
		leon.global_position = Vector3(LANE_X, _deck_y(), player.global_position.z + 1.2)
		leon.face_toward(player.global_position)
	await hud.fade_to(0.0, 0.3)
	_fall_t = 0.0
	_fall_busy = false


var _sonda36 := OS.get_cmdline_user_args().has("--sonda36")
var _sonda36_t := 0.0
var _bacak36 := {}


func _process(delta: float) -> void:
	_fall_rescue(delta)
	if _sonda36 and phase in ["cross", "fight", "burn", "photo", "retreat"]:
		# TAŞIMA-7 sondası (yalnız --sonda36): iki kişi 0,5 m'ye yaklaştığı her karede ikisinin bacağı; 0,25 sn'de bir hepsi
		var hep: Array = men + [giust]
		for i in hep.size():
			for j in range(i + 1, hep.size()):
				var a: Node3D = hep[i]
				var b: Node3D = hep[j]
				if a.visible and b.visible and Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length() < 0.5:
					print("SONDA36YAKIN t=%.2f faz=%s a=%s%s %s %s b=%s%s %s %s" % [Time.get_ticks_msec() / 1000.0, phase, a.name.right(4), "*" if _walking.has(a) else "",
						(a.global_position * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.01), _bacak36.get(a, "-"), b.name.right(4), "*" if _walking.has(b) else "",
						(b.global_position * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.01), _bacak36.get(b, "-")])
		_sonda36_t -= delta
		if _sonda36_t <= 0.0:
			_sonda36_t = 0.25
			# giust_y / toplan_y: Giustiniani'nin dönüş yeri basamak dibinin terasında mı (CI #345 sonrası yeni yer)
			var sat := "SONDA36 t=%.2f giust_y=%.2f toplan_y=%.2f" % [Time.get_ticks_msec() / 1000.0, giust.global_position.y, TOPLAN.y]
			for m in men + [giust]:
				sat += " | %s%s p=%s" % [m.name.right(4), "*" if _walking.has(m) else "", (m.global_position * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.01)]
			print(sat)
	if phase == "fight":
		_dost_yokla(delta)
	if phase in ["photo", "retreat", "home"]:
		_atlilar(delta)
	if phase == "retreat":
		_leon_step(delta)
		_kapida(delta)


var _kapi_acik := false
var _gitti_t := 0.0

## Poternaya varış. Leon omuzdaysa ya da götürüldüyse içeri girilir. Leon hâlâ dışarıdaysa karar oyuncunundur: geri dönebilir, süre
## dolana dek bekleyebilir ya da kapıda E ile onu bırakır (kapıya yaklaşmak kararı kendiliğinden veriyordu). Kapıyı tutan
## Giustiniani hendeğin iç yanına geçmeden kapanmaz
func _kapida(delta: float) -> void:
	if _taken:
		_gitti_t += delta
	var pp := player.global_position
	if Vector2(pp.x - RETURN.x, pp.z - RETURN.z).length() >= 2.6 or absf(pp.y - RETURN.y) >= 1.0:
		return
	if _leon_follow or (_taken and _gitti_t > 4.5):
		_arrived()
	elif not _kapi_acik and _leon_yerde and not _taken and giust.global_position.z < (BRIDGE_Z0 if sur.eski_mi else sur.hendek_z0()):
		_kapi_acik = true
		Props.interactable(self, "kapi", Vector3(1.7, 2.1, 0.9), RETURN + Vector3(0, 1.1, -0.5))
		hud.set_objective(tr("UI_OBJ36_DOOR"), leon, 1.0)


func _leon_spot() -> Vector3:
	var back := player.global_transform.basis.z
	var side := player.global_transform.basis.x
	for off in [Vector3.ZERO, side * 0.8, -side * 0.8, back * 0.6, side * 1.4, -side * 1.4]:
		var p: Vector3 = player.global_position + back * 1.2 + off
		p.y = _walk_y(p)
		var free := true
		for m in men:
			if m != leon and is_instance_valid(m) and m.visible and Vector2(m.global_position.x - p.x, m.global_position.z - p.z).length() < 0.75:
				free = false
				break
		if free:
			return p
	var q := player.global_position + back * 1.2
	q.y = _walk_y(q)
	return q


## Leon Tolga'nın izinden yürür (oyuncunun geçtiği yerden: köprünün kenarından düşmesin), bir adım geride. İz yalnız
## oyuncu yere basarken yazılır, uzaklık yerde (x, z) ölçülür: oyuncu bir kez zıplayınca Leon havadaki noktanın altında
## sonsuza dek bekliyor, kapıda "Leon geride" kuralı bölümü bitirmiyordu.
var _leon_bekle := 0.0
var _kalkiyor := false
var _leon_y := INF

## Omuzdaki yeri: oyuncunun sol yanı (kolu ve omzu kadrajın sol kenarında). Zemin yoksa (köprünün kenarı) ya da duvar varsa daha
## geriden; hiçbiri olmazsa INF: Leon izden yürür
var OMUZ_YER := [Vector2(0.5, 0.12), Vector2(0.5, -0.1), Vector2(0.36, -0.42)]      # [sol, ileri] m

func _omuz_yeri() -> Vector3:
	var b := player.global_transform.basis
	var pp := player.global_position
	var py := _walk_y(pp)
	for o: Vector2 in OMUZ_YER:
		var p := pp - b.x * o.x - b.z * o.y
		p.y = _walk_y(Vector3(p.x, py + 0.3, p.z))
		if absf(p.y - py) < 0.42 and not Unclip.in_solid(leon, p):
			return p
	return Vector3.INF


func _leon_step(delta: float) -> void:
	if not _leon_follow or not is_instance_valid(leon):
		return
	var pp := player.global_position
	if player.is_on_floor() and (_trail.is_empty() or _yatay(_trail[_trail.size() - 1], pp) > 0.3):
		_trail.append(pp)
	if _kalkiyor:
		return
	var lp := leon.global_position
	var yan := _omuz_yeri()
	if yan != Vector3.INF and _yatay(lp, pp) < 2.4 and absf(yan.y - lp.y) < 1.2:
		while _trail.size() > 1:
			_trail.pop_front()
		_leon_bekle = 0.0
		yan += Vector3(player.velocity.x, 0, player.velocity.z) * 0.07      # yürürken geride kalmaz (izleme gecikmesi kadar)
		var u := _yatay(lp, yan)
		var ad := minf(u * (1.0 - exp(-14.0 * delta)), 4.6 * delta)
		var q := lp + (Vector3(yan.x - lp.x, 0, yan.z - lp.z) / maxf(u, 0.001)) * ad
		_leon_y = yan.y if _leon_y == INF else lerpf(_leon_y, _walk_y(Vector3(q.x, yan.y + 0.3, q.z)), 1.0 - exp(-16.0 * delta))
		var hiz := Vector2(player.velocity.x, player.velocity.z).length()
		var cok := 0.0
		if hiz > 0.3:
			_topal += delta * lerpf(4.4, 7.2, clampf(hiz / 3.2, 0.0, 1.0))
			cok = maxf(0.0, sin(_topal))
		q.y = _leon_y - 0.05 * cok
		leon.global_position = q
		# Oyuncuya yaslanır; yaralı bacağına basınca üstüne çöker, sağlam bacağıyla doğrulur
		leon.rotation = Vector3(0.07 + 0.05 * cok, lerp_angle(leon.rotation.y, player.rotation.y + PI, 1.0 - exp(-10.0 * delta)), 0.06 + 0.07 * cok)
		return
	_leon_y = INF
	while _trail.size() > 1 and _yatay(lp, _trail[0]) < 0.35:
		_trail.remove_at(0)
	# Güvence: iki saniye yerinden kıpırdamayan Leon, oyuncu uzaktaysa izin oyuncuya en yakın noktasına geçer
	_leon_bekle += delta
	if _yatay(lp, pp) < 4.0:
		_leon_bekle = 0.0
	elif _leon_bekle > 2.0:
		_leon_bekle = 0.0
		while _trail.size() > 1 and _yatay(_trail[_trail.size() - 1], pp) < 1.2:
			_trail.pop_back()
		if not _trail.is_empty():
			leon.global_position = _trail[_trail.size() - 1]
			_trail.clear()
		return
	if _trail.is_empty() or _yatay(lp, pp) < 1.3:
		return
	var adim := Vector3(_trail[0].x - lp.x, 0.0, _trail[0].z - lp.z)
	var d := adim.length()
	if d < 0.01:
		return
	var at := lp + adim / d * minf(d, 3.0 * delta)
	# Yükseklik izden değil zeminden: rampadan inip köşeden kesince havada kalıyordu (yükte VISAUDIT float)
	at.y = _walk_y(at)
	leon.global_position = at
	_leon_bekle = 0.0
	if d > 0.05:
		leon.look_at(leon.global_position + adim, Vector3.UP)
		leon.rotate_y(PI)
		# Yaralı bacağına basınca yana çöker, sağlam bacağıyla doğrulur (sapasağlam yürüyordu)
		_topal += delta * 6.4
		var cok := maxf(0.0, sin(_topal))
		leon.rotation.x = 0.13 + 0.05 * cok
		leon.rotation.z = 0.05 + 0.13 * cok
		leon.global_position.y -= 0.05 * cok


var _topal := 0.0
var _omuz_tw: Tween
var OMUZ_EL := Vector3(-0.12, -0.17, -0.38)      # omuzdan sarkan elinin yeri (oyuncunun gözüne göre)
var OMUZ_IK := true
var OMUZ_DIRSEK := Vector3(-0.1, 0.6, 0.35)      # dirseğin çıktığı yan: oyuncunun omzunun üstü, gerisi

## Leon'un sağ kolu oyuncunun omzunda, eli göğsünde: kendi yürüyüş pozu yazıldıktan sonra her karede
func _kol_sar() -> void:
	if not _leon_follow or not is_instance_valid(leon) or leon.rig == null or leon.rig.arm_r == null:
		return
	var yakin := _yatay(leon.global_position, player.global_position) <= 0.95 and not _kalkiyor
	leon._uzan_sol = false
	leon._uzan_w = move_toward(leon._uzan_w, 1.0 if yakin and OMUZ_IK else 0.0, 3.0 * get_process_delta_time())
	if not yakin:
		return
	var b := player.global_transform
	var el := b * (OMUZ_EL + Vector3(0, player.eye_height, 0))
	leon._uzan_hedef = el      # model eli tam oraya gider (bebeğin kol açısı modelde yirmi santim yukarı düşüyordu)
	Rig.reach(leon.rig.arm_r, leon.rig.elbow_r, el, b.basis * OMUZ_DIRSEK)


static func _yatay(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _leon_taken() -> void:
	if _taken:
		return
	_taken = true
	# Atlılar siperin önüne varır: Leon'un yanına inen atlı onu terkisine çekip götürür (esir). Kapı onsuz kapanacak.
	hud.bark("SPK_DEFENDER", "D36_D_LEON_TAKEN", 3.0)
	var it := get_node_or_null("Interact_leon")
	if it:
		it.queue_free()
	hud.set_prompt("")
	if phase != "retreat":
		return                 # kapı kapanıyor: ekran kararır, _back_inside gizler
	_donus_hedefi()
	var h: Horse = null
	if riders.size() > CAPTOR and is_instance_valid(riders[CAPTOR]):
		h = riders[CAPTOR] as Horse
	if h == null:
		leon.visible = false
		return
	Audio.sfx_at("cloth", leon, -4.0)
	var a := leon.global_transform
	var tw := leon.create_tween()
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(h):
			return
		if k > 0.45 and leon.activity != "ride":
			leon.set_activity("ride")
		var b := _terki(h)
		leon.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)),
			a.origin.lerp(b.origin, k) + Vector3(0, 0.35 * sin(k * PI), 0)), 0.0, 1.0, maxf(1.2, _yatay(a.origin, h.global_position) / 2.5)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if phase != "retreat" or not is_instance_valid(h):
		return
	_esir = true
	await get_tree().create_timer(0.35, false).timeout
	_geri_don(CAPTOR)


## Atlının terkisi (binicinin hemen arkası): esir burada götürülür
func _terki(h: Horse) -> Transform3D:
	return h.global_transform * h.rider.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, -0.44))


func _arrived() -> void:
	if phase != "retreat":
		return
	if _leon_follow and leon.global_position.distance_to(player.global_position) > 4.0:
		return       # Leon geride: onu beklemeden kapıdan girilmez (köprünün üstündeyken)
	phase = "home"
	_outcome = "36.1" if _leon_follow else "36.2"
	_sayac = false
	hud.set_chase("", 0.0)
	if not _leon_follow and not _taken:
		_leon_taken()       # kapıya varınca atlılar Leon'a ulaşır; ekran kararınca kalkar (_back_inside)
	player.speed_mult = 1.0


func _back_inside() -> void:
	player.frozen = true
	Audio.sfx("door_open", -4.0, 0.8)
	await hud.fade_to(1.0, 0.6)
	hud.set_chase("", 0.0)
	_sayac = false
	var ki := get_node_or_null("Interact_kapi")
	if ki:
		ki.queue_free()
	if _omuz_tw != null and _omuz_tw.is_valid():
		_omuz_tw.kill()
	leon._uzan_w = 0.0
	leon.remove_meta("no_block")
	leon.rotation = Vector3(0, leon.rotation.y, 0)
	for tw in _walks:
		if tw and tw.is_valid():
			tw.kill()
	_walks.clear()
	for h in riders:
		if is_instance_valid(h):
			h.queue_free()
	riders.clear()
	for k: Dictionary in _azap_ok:
		if is_instance_valid(k["p"]):
			(k["p"] as Node).queue_free()
	_azap_ok.clear()
	for d: Person in men + [giust]:
		var dt := d.get_node_or_null("DostTepki")
		if dt:
			dt.queue_free()
	_leon_follow = false
	_esir = false
	Duelist.dismiss_idle(self)
	for d in men:
		if d != leon:              # çarpışmaya katılan herkes içeride
			d.visible = true
			d.process_mode = Node.PROCESS_MODE_INHERIT
	giust.unequip("Kilic")         # içeride kılıç kında
	if giust.has_meta("armed"):
		giust.remove_meta("armed")
	if not sur.eski_mi and walls is SurSetSahne:
		var po = (walls as SurSetSahne).kesim["parca"].get("poterna")
		if po != null:
			po.ac(false, false)      # içeride: poterna arkalarından kapandı
			# Dış surun örtücüsü kapı boşluğunu da kaplıyor: kanat içeriden çizilmiyor, kapalı kapı açık görünüyordu
			for g in po.kanat.find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).ignore_occlusion_culling = true
	# İçeride: peribolos, kapının arkası. Adamlar sayılır.
	player.global_position = Vector3(LANE_X + 0.6, 0.05, 9.0)
	giust.global_position = Vector3(LANE_X - 1.2, 0.0, 10.2)
	giust.set_activity("")
	# Adamlar oyuncunun bakış koninde kalsın (Giustiniani'nin arkasında); Leon yaralı, Giustiniani'nin yanında oturur
	var i := 0
	for d in men:
		if d == leon:
			if _outcome != "36.1":
				d.visible = false
				continue
			d.set_activity("sit_ground")
			d.global_position = Vector3(LANE_X + 1.4, 0.0, 10.4)      # Giustiniani'nin arkasında değil, yanında (oyuncunun görüşünde)
			continue
		d.set_activity("")
		d.global_position = Vector3(LANE_X - 4.0 + (i % 4) * 1.3, 0.0, 11.4 + (i / 4) * 1.2)
		i += 1
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	walls.dawn_to(1.0, 20.0)
	Audio.intensity(0)
	await hud.fade_to(0.0, 0.8)
	if _outcome == "36.1":
		await hud.say("SPK_GIUST", "D36_G_ALL")
		player.face(leon.global_position + Vector3(0, 1.0, 0))      # teşekkür eden Leon kadrajda olsun
		leon.face_toward(player.global_position)      # oturduğu yerde Tolga'ya döner (sırtı dönük teşekkür ediyordu)
		player.frozen = false      # içeride, güvende: kalan sözler gezerken
		await hud.say_chain([["SPK_LEON", "D36_L_THANKS"]])
	else:
		await hud.say("SPK_GIUST", "D36_G_LEON")
		player.frozen = false
		await hud.say_chain([["SPK_TOLGA", "D36_T_LEON"]])
	await hud.say_chain([["SPK_GIUST", "D36_G_ORDER"], ["SPK_NIHAT", "D36_N_END"]])
	player.frozen = true
	GameState.flags["leon_saved"] = _outcome == "36.1"
	Siege.record(36, _photo, "SIEGE_NOTE_36_%s" % _outcome.split(".")[1])


func _update_objective() -> void:
	if phase == "burn":
		hud.set_objective(tr("UI_OBJ36_BURN") % burned, _next_mantlet())


func _next_mantlet() -> Vector3:
	for i in _burned.size():
		if not _burned[i]:
			return (MANTLETS[i] as Vector3) + Vector3(0, 1.6, 0)
	return Vector3.INF


func _on_focus(id: String) -> void:
	if id.begins_with("mantlet_") and phase == "burn":
		hud.set_prompt(GameState.tr_pad("UI_PROMPT36_BURN"))
	elif id == "kusam" and not _kusandi:
		hud.set_prompt(GameState.tr_pad("UI_PROMPT36_KUSAN"))
	elif id == "leon" and phase == "retreat" and not _leon_follow:
		hud.set_prompt(GameState.tr_pad("UI_PROMPT36_LEON"))
	elif id == "kapi" and phase == "retreat" and _kapi_acik and not _leon_follow:
		hud.set_prompt(GameState.tr_pad("UI_PROMPT36_DOOR"))
	else:
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if id.begins_with("mantlet_") and phase == "burn":
		_burn_mantlet(int(id.trim_prefix("mantlet_")))
	elif id == "kusam":
		_kusan()
	elif id == "leon" and phase == "retreat" and not _leon_follow and not _taken and leon.visible:
		_leon_follow = true
		_trail.clear()
		if is_instance_valid(_oku):
			_oku.scale = Vector3(1.0, 1.0, 0.5)      # kalkarken okun sapı kırılır (yürürken önünde boydan boya duruyordu)
		if _lhelp:
			hud.zincir_birak()      # kaldırıldı: "Kalkamıyorum!" yarıda kalır (ayakta duran adam söylüyordu)
		leon.set_activity("")
		leon.set_meta("no_yield", true)
		leon.set_meta("no_block", true)      # omuzda: oyuncuyu itmez
		# Kalkar: yatık gövde bir saniyede doğrulur, oyuncunun sol yanına, omzuna gelir. Hızlı testte: oyuncunun bir adım arkası,
		# başka bir savunucunun içine düşmeyecek bir yer. CI/yerel VISAUDIT float ve overlap.
		if Stage.fast():
			leon.rotation = Vector3(0.0, leon.rotation.y, 0.0)
			leon.global_position = _leon_spot()
		else:
			_kalkiyor = true
			player.reach_grab(leon.global_position + Vector3(0, 0.45, 0))
			var a := leon.global_transform
			var ltw := create_tween()
			ltw.tween_method(func(k: float) -> void:
				var y := _omuz_yeri()
				if y == Vector3.INF:
					y = _leon_spot()
				var br := Basis(Vector3.UP, player.rotation.y + PI)
				leon.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(br.get_rotation_quaternion(), smoothstep(0.0, 0.85, k))),
					a.origin.lerp(y, k)), 0.0, 1.0, 1.2).set_trans(Tween.TRANS_SINE)
			ltw.tween_callback(func() -> void:
				_kalkiyor = false
				player.release_grab())
			_omuz_tw = leon.create_tween().set_loops()
			_omuz_tw.tween_method(func(_k: float) -> void: _kol_sar(), 0.0, 1.0, 1.0)
		player.speed_mult = 0.62
		_donus_hedefi()
		hud.set_prompt("")
		var it := get_node_or_null("Interact_leon")
		if it:
			it.queue_free()
		hud.bark("SPK_LEON", "D36_L_UP", 2.6, true)
	elif id == "kapi" and phase == "retreat" and _kapi_acik and not _leon_follow:
		_arrived()


func _end_chapter() -> void:
	player.frozen = true
	_drop_torch()
	GameState.set_outcome(36, _outcome)
	await Siege.show_page(hud, 36)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(36)
			if nxt != "":
				GameState.change_scene(nxt)
			else:
				GameState.change_scene(Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW36_TITLE")
	c.nodes = [
		{"id": "out", "key": "FLOW36_OUT", "pos": Vector2(0.5, 0.12)},
		{"id": "fire", "key": "FLOW36_FIRE", "pos": Vector2(0.5, 0.3)},
		{"id": "36.1", "key": "FLOW_36_1", "pos": Vector2(0.3, 0.56), "outcome": true},
		{"id": "36.2", "key": "FLOW_36_2", "pos": Vector2(0.7, 0.56), "outcome": true},
	]
	c.edges = [["out", "fire"], ["fire", "36.1"], ["fire", "36.2"]]
	c.taken["out"] = true
	c.taken["fire"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH36_STATS") % [burned, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "36.1", "leave": "36.2"}.get(v, "36.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("36", {})
	var ok: bool = _outcome == expected and not page.is_empty() and burned == 3 and cam != null and cam.done
	ok = ok and bool(GameState.flags.get("leon_saved", false)) == (expected == "36.1")
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (yanan=%d sayfa=%s foto=%s)" % [expected, _outcome, burned, not page.is_empty(),
			cam != null and cam.done])
	print("AUTOTEST %s chapter=36 variant=%s outcome=%s burned=%d fights=%d kills=%d sur=%s" % ["PASS" if ok else "FAIL", v, _outcome, burned,
		_fights_won, _kills, "eski" if sur.eski_mi else "yeni"])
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
	player.show_remote(false)
	walls.dawn_to(0.35, 0.01)
	await get_tree().create_timer(1.0, false).timeout
	player.global_position = Vector3(LANE_X + 0.3, _bridge_y(18.0) + 0.05, 18.0)      # rampanın üstünden köprü ve ova
	if not sur.eski_mi:
		player.global_position = _kopru_once() + Vector3(0.3, 0.05, 1.0)
	player.face(Vector3(LANE_X, O.y + 1.0, 45.0 + O.z))
	await _shot("c36b_01_bridge.png")
	_advance_men()
	await get_tree().create_timer(7.0, false).timeout
	for i in 3:
		_burn_mantlet(i)
	_spawn_riders()
	await get_tree().create_timer(1.5, false).timeout
	player.global_position = Vector3(LANE_X + 4.0, O.y + 0.05, 40.0 + O.z)
	player.face(MANTLETS[1] + Vector3(0, 1.2, 0))
	await _shot("c36b_02_fire.png")
	hud.visible = false
	_leon_down()
	var cl := Camera3D.new()          # yatık Leon'a yakın kamera (oyuncunun kendi konumu kadraja bağlı kalmasın)
	add_child(cl)
	cl.global_position = LEON_AT + Vector3(-2.6, 1.8, 2.8)
	cl.look_at(LEON_AT + Vector3(0, 0.2, 0), Vector3.UP)
	cl.fov = 55.0
	cl.make_current()
	await _shot("c36b_03_leon.png")
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(LANE_X + 9.0, O.y + 7.5, 33.0 + O.z)
	cv.look_at(Vector3(LANE_X, O.y + 1.5, 49.0 + O.z), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot("c36b_cover.png")
	get_tree().quit()


# ================================================================ yardımcılar (TAŞIMA-7) ve yürüyüş kanıtı (=yuru, =kare)

## Noktanın altındaki yürünür yükseklik (yeni set): aşağı ışın (kişiler ve çarpışmasız eşya sayılmaz); yoksa setin zemini
func _yer_y(p: Vector3) -> float:
	if sur.eski_mi:
		return p.y
	if is_inside_tree():
		var ust := maxf(p.y, sur.ova_y()) + 1.6
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, ust, p.z), Vector3(p.x, sur.hendek_dip_y() - 1.0, p.z))
		q.collision_mask = 1
		var ex: Array[RID] = []
		for k in 6:
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if h.is_empty():
				break
			var c := h["collider"] as Node
			if c != null and (c.get_parent() is Person or c is CharacterBody3D or c.get_parent() is Soldier):
				ex.append(h["rid"])
				q.exclude = ex
				continue
			return (h["position"] as Vector3).y
	return sur.zemin_y(p.x, p.z)


func _yerde(p: Vector3) -> Vector3:
	if sur.eski_mi:
		return p
	var q := p
	q.y = maxf(p.y, 0.5)
	return Vector3(p.x, _yer_y(q), p.z)


## TAŞIMA-7. Gerçek Player botu bölümün yürünen yolunu gerçek ileri tuşuyla yürür, etkileşimleri gerçek E tuşuyla yapar:
## poternanın önü (yeni: basamağın dibi, terasta) → köprünün başı → kalas köprüden karşı uca → ova (çarpışmanın yeri) →
## [çarpışma ölçülmez] → meşaleyle üç mantoyu yak (E) → Leon'u kaldır (E) → Leon'la geri: ova → köprü → teras → (yeni:
## basamaktan) poternanın önü. Leon izinden yürür; dönüşte Leon'un en derin batışı/yüksekte kalışı ölçülür.
## Satırlar: TASIMA36BYURU bacak=… ; son: TASIMA36BYURU OZET … ; mesafe: TASIMA36BMESAFE …
## =kare: aynı yol, bacaklar ışınlanır; oyuncunun kamerasından 6 an (--dialogshots; TASIMA36BKARE).
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "tus_yok": 0, "sure": 0.0, "yol": 0.0}
var _kare_n := 0
var _leon_en := {"alt": 0.0, "ust": 0.0}
var _dusur36 := OS.get_cmdline_user_args().has("--dusur36")      # =yuru: Leon'a dek ışınlan, dönüşte zıpla ve köprüden düş


func _kare_mi() -> bool:
	return GameState.autotest_variant == "kare"


func _yuru() -> void:
	Engine.time_scale = 1.0
	var set_ad := "eski" if sur.eski_mi else "yeni"
	hud.set_fade(0.0)
	for i in 10:
		await get_tree().physics_frame
	var bas := TOPLAN + Vector3(1.5, 0.0, 0.3) if sur.eski_mi else _yerde(TOPLAN + Vector3(0.6, 0.0, 1.0))
	var once := _kopru_once()
	var sonra := _kopru_sonra()
	var hedef := Vector3(LANE_X, O.y, CROSS_Z + 1.0)
	print("TASIMA36BYURU set=%s lane_x=%.1f toplan=%s donus=%s kopru=%s>%s cross_z=%.1f manto=%s leon=%s O=%s" % [set_ad, LANE_X,
		TOPLAN.snapped(Vector3.ONE * 0.01), RETURN.snapped(Vector3.ONE * 0.01), once.snapped(Vector3.ONE * 0.01), sonra.snapped(Vector3.ONE * 0.01),
		CROSS_Z, MANTLETS, LEON_AT, O])
	for m: Array in [["baslangic_kopru_basi", bas, once], ["kopru", once, sonra], ["kopru_ucu_hedef", sonra, hedef],
			["hedef_manto0", hedef, MANTLETS[0]], ["manto0_manto1", MANTLETS[0], MANTLETS[1]], ["manto1_manto2", MANTLETS[1], MANTLETS[2]],
			["manto2_leon", MANTLETS[2], LEON_AT], ["leon_kopru_ucu", LEON_AT, sonra], ["kopru_basi_donus", once, RETURN],
			["kopru_siper", sonra, Vector3(LANE_X, O.y, TRENCH_Z)], ["siper_atli_dur", Vector3(LANE_X, O.y, TRENCH_Z), Vector3(LANE_X, O.y, 58.5 + O.z)],
			["donus_iceri", RETURN, Vector3(LANE_X + 0.6, 0.0, 9.0)]]:
		var a: Vector3 = m[1]
		var b: Vector3 = m[2]
		print("TASIMA36BMESAFE set=%s %s=%.1f dy=%.1f" % [set_ad, m[0], Vector2(a.x - b.x, a.z - b.z).length(), b.y - a.y])
	player.global_position = bas + Vector3(0, 0.05, 0)
	player.frozen = false
	phase = "cross"
	_advance_men()          # adamlar köprüden geçip siperin önüne yayılır (bölümdeki gibi; meşaleyi biri getirir)
	# Tolga ardından çıkar: adamlar köprüye girene dek bekler (bot, sırayla rampaya/köprüye çıkanların arasına dalıyordu)
	# (=kare: adamlar köprüyü geçip siperin önüne yayılana dek: köprü boş görünsün, kamera adamların içine düşmesin)
	await get_tree().create_timer(30.0 if _kare_mi() else (0.5 if _dusur36 else 10.0), false).timeout
	if sur.eski_mi:
		# eski: rampa sur yüzünden başlar, dibinden yandan girilir (adamların yolu gibi: _walk_bridge)
		# rampanın ayağı sur yüzüne dayalı (0,2 m): yandan çıkılır (kenarı alçak basamaktan yüksek: bot zıplar, oyuncu da)
		await _yb("rampa_yani", Vector3(LANE_X + 1.25, 0.0, 16.45), Vector3(LANE_X, 1.0, 20.0))
		await _yb("rampa_ust", Vector3(LANE_X, BRIDGE_Y, BRIDGE_Z0 - 0.3), Vector3(LANE_X, 1.0, 30.0), true)
	else:
		await _yb("kopru_basi", once, Vector3(LANE_X, O.y + 1.2, CROSS_Z))
	await _kare("cikis")
	await _yb("kopru_ortasi", (once + sonra) * 0.5, Vector3(LANE_X, O.y + 1.4, TRENCH_Z))
	await _kare("kopru")
	await _yb("kopru_ucu", sonra, Vector3(LANE_X, O.y + 1.2, TRENCH_Z))
	await _yb("hedef", hedef, (MANTLETS[1] as Vector3) + Vector3(0, 1.2, 0))
	await _kare("siper")
	# meşale: adamlardan biri yanına gelir (yeni sette kimse çıkmadı: elde belirir; eskide de bu kipte aynı)
	phase = "burn"
	await _take_torch()
	for i in 3:
		var m: Vector3 = MANTLETS[i]
		await _yb("manto%d" % i, m + Vector3(0, 0, -2.2), m + Vector3(0, 1.2, 0))
		await _tus()
		if not _burned[i]:
			_yz["tus_yok"] += 1
			print("TASIMA36BYURU tus_yok manto%d odak=%s" % [i, player.focus_id])
			_burn_mantlet(i)
	await get_tree().create_timer(0.8, false).timeout
	player.face((MANTLETS[1] as Vector3) + Vector3(0, 1.2, 0))
	await _kare("yanan")
	_drop_torch()
	# Leon
	phase = "retreat"
	_leon_down()
	await _yb("leon", LEON_AT + Vector3(0.8, 0, -0.6), leon.global_position + Vector3(0, 0.4, 0))
	await _kare("leon")
	await _tus()
	if not _leon_follow:
		_yz["tus_yok"] += 1
		print("TASIMA36BYURU tus_yok leon odak=%s" % player.focus_id)
		_on_interact("leon")
	await get_tree().create_timer(1.4, false).timeout
	await _yb("geri_kopru_ucu", sonra, Vector3(LANE_X, _deck_y() + 1.2, once.z), true)      # zıplayarak: Leon izin havadaki noktasında kalıyordu
	if _dusur36 and not sur.eski_mi:
		# Leon omuzdayken köprüden düşme: ikisi de köprüye alınmalı
		player.global_position = Vector3(LANE_X + 2.6, _deck_y() + 0.1, (sur.hendek_z0() + sur.hendek_z1()) * 0.5)
		for k in 240:
			await get_tree().physics_frame
		print("TASIMA36BYURU dustu oyuncu=%s leon=%s" % [player.global_position.snapped(Vector3.ONE * 0.1), leon.global_position.snapped(Vector3.ONE * 0.1)])
	await _yb("geri_kopru_basi", once, RETURN + Vector3(0, 1.4, 0))
	if not sur.eski_mi:
		await _yb("basamak_dibi", TOPLAN + Vector3(0.6, 0, 0.3), RETURN + Vector3(0, 1.4, 0))
		await _yb("basamak_ust", RETURN + Vector3(1.2, 0, 0.0), RETURN + Vector3(0, 1.4, 0))
	await _yb("poterna", RETURN + Vector3(0.2, 0, 0.1), Vector3(LANE_X, O.y + 1.0, CROSS_Z))
	await get_tree().create_timer(1.0, false).timeout
	if _kare_mi():
		# geri bakış: ovadan köprüye, poternaya ve sura (eski ve yeni aynı yerden)
		player.global_position = Vector3(LANE_X + 4.0, O.y + 0.05, CROSS_Z + 6.0)
		player.face(Vector3(LANE_X, _deck_y() + 2.0, once.z))
		await _kare("geri_bakis")
		print("TASIMA36BKARE BITTI")
		get_tree().quit(0)
		return
	var ld := leon.global_position.distance_to(player.global_position)
	print("TASIMA36BYURU OZET set=%s bacak=%d takilma=%d dusme=%d tus_yok=%d sure=%.1f yol=%.1f yanan=%d leon=%s leon_uzak=%.1f leon_alt=%.2f leon_ust=%.2f varis=%s" % [
		set_ad, _yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["tus_yok"], _yz["sure"], _yz["yol"], burned, _leon_follow, ld,
		_leon_en["alt"], _leon_en["ust"], phase == "home"])
	get_tree().quit(0)


## Gerçek etkileşim tuşu (bas, 3 kare, bırak)
func _tus() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	for k in 3:
		await get_tree().physics_frame
	var ev2 := InputEventAction.new()
	ev2.action = "interact"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	for k in 6:
		await get_tree().physics_frame


## Tek bacak: hedefe yürü (gerçek ileri tuşu), varınca bak. Leon izliyorsa zemine göre yeri ölçülür. =kare: ışınlanır.
func _yb(ad: String, to: Vector3, bak: Vector3, zipla := false) -> void:
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	if _kare_mi() or (_dusur36 and not _leon_follow):
		player.global_position = _yerde(Vector3(to.x, to.y + 0.3, to.z)) + Vector3(0, 0.05, 0)
		player.velocity = Vector3.ZERO
		if _leon_follow:
			leon.global_position = _leon_spot()
	else:
		if zipla:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			Input.action_press("jump")
			for k in 3:
				await get_tree().physics_frame
			Input.action_release("jump")
		while t < 40.0:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if p.y < _dus_y():
				dus += 1          # hendeğe düştü (köprüden)
			if _leon_follow and leon.visible:
				var lp := leon.global_position
				var zy := _yer_y(lp + Vector3(0, 0.6, 0)) if not sur.eski_mi else _walk_y(lp)
				_leon_en["alt"] = minf(_leon_en["alt"], lp.y - zy)
				_leon_en["ust"] = maxf(_leon_en["ust"], lp.y - zy)
			var dd := Vector2(p.x - to.x, p.z - to.z).length()
			if dd < best - 0.2:
				best = dd
				iz = t
			if dd < 0.35:
				break
			if t - iz > 6.0:
				takil += 1
				break
		Input.action_release("move_forward")
	for k in 4:
		await get_tree().physics_frame
	player.face(bak)
	for k in 4:
		await get_tree().physics_frame
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += mini(dus, 1)
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA36BYURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d son=%s odak=%s" % [ad, t, yol, takil, dus,
		player.global_position.snapped(Vector3.ONE * 0.1), player.focus_id])


func _kare(ad: String) -> void:
	if not _kare_mi():
		return
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):      # tests/ pakete girmez: preload bölümü indirilen oyunda derletmiyordu
		load("res://tests/_ist/tasima7_pik.gd").uygula(self)
	for k in 20:
		await get_tree().process_frame
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):
		load("res://tests/_ist/tasima7_pik.gd").yaz(self, ad)
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA36BKARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])
