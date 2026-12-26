extends Node3D
## Bölüm 19 — Brigantin (Tolga · 3 Mayıs gecesi → 23 Mayıs 1453). docs/SIEGE.md §3.
##
## Türk kılığına girmiş küçük bir gemi (on iki kişi, sarık ve Osmanlı sancağı) gece Haliç'ten çıkar; Venedik
## donanmasını aramaya gider (Barbaro). Ege'de yirmi gün: tek yelken yok. Tayfa oylar: kaçıp kurtulmak mı, şehre
## dönmek mi? Tarihte döndüler; döneriz. Tolga'nın oyu yalnız kendi sayfasını değiştirir.
## Oynanış: zincir indirilir, gemi Haliç'ten çıkar, Tolga yelken halatında; dışarıda fenerli bir Osmanlı devriyesi dolaşır,
## çırpınan yelkeni duyar, yanaşır: Tolga "tercüman" olur (seçim). Ege: güverte serbest; boş ufkun karesi (tespit). Şafakta
## oylama (el kaldırarak). 23 Mayıs'ta gün doğarken dönüş: arkada devriye, önde zincir; rıhtımda halat Niko'ya atılır.
##   19.1 Dönmek için oy · 19.2 Kaçmak için oy (tayfa yine döner)
##   Sultan'ın tezkiresi cepteyse (Bölüm 12) devriyeye tuğra gösterilebilir: şüphe doğmaz, ama tayfa da görür
##   (brig_tezkire: oylama, dönüş ve Bölüm 27'de Galata rıhtımı).
##   Bölüm 17'de Haliç'te sudan çekilen denizcilerden biri bu tayfadadır (siege_saved): oylamada dönmekten yana konuşur.
##   Dallanma v3: 20 Nisan'da (29) imparatorluğun tahıl gemisinde olan tayfa Tolga'yı Cattaneo'nun güvertesinden
##   hatırlar. Gemi bütün girdiyse (29.1) oyu Tolga'nınkini izler; yaralı girdiyse (29.2) Tolga'nın oyunu yarım sayar.
##   --autotest[=flee|tezkire|saved|ship_ok|ship_bad|ship_ok_flee]   (varsayılan: 19.1; ship_ok: 29.1, ship_bad: 29.2)

const SeaBattle := preload("res://scripts/level/sea_battle.gd")
const DON := preload("res://scripts/level/donanma.gd")
const Olay := preload("res://scripts/level/deniz_olay.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const Gemi := preload("res://scripts/level/gemi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
# Haliç'in içinden (yerel +x) zincirin dışına: zincir x ~104'te. Eskiden tersiydi, gemi dışarıdan zincire doğru gidiyordu
const PATH := [Vector3(138, 0, 34), Vector3(128, 0, 38), Vector3(104, 0, 42), Vector3(70, 0, 50), Vector3(28, 0, 60), Vector3(8, 0, 65)]
const PATROL_AT := 0.57
const ZINCIR_D := 35.0        # yolun zinciri kestiği yer (m)
const HIZ := 3.6
const ISKOTA := Vector3(0.1, 3.65, 1.96)      # ön yelkenin alt köşesi (geminin yereli): halat buraya bağlı
const BABA := Vector3(-1.64, 1.6, 0.55)       # tutulmadan önce halatın bağlı olduğu armadora çeliği (halat küpeştenin 30 cm berisinde, havada bitiyordu)
const DECK_Y := 1.0
const YANAS := 11.0            # devriyenin merkezi bu kadar yaklaşınca borda bordaya: yetişti
const RIHTIM_X := 1.6          # x 1'deki babanın önü

var walls: SeaWalls
var _fez_was_on := true
var sea: Node3D
var player: Player
var hud: Hud
var ship: Node3D
var crew: Array[Person] = []
var captain: Person
var patrol: Node3D
var patrol_reis: Soldier
var _patrol_rowers: Array = []
var phase := "intro"
var _outcome := ""
var _d := 0.0
var _total := 0.0
var _suspicion := 0
var _tezkire := false          # devriyeye Sultan'ın tezkiresi gösterildi
var _saved_aboard := false     # Bölüm 17'de sudan çekilen denizci tayfada
var _vote := 0
var _grain := 0               # 20 Nisan (29): 1 tahıl gemisinin tayfası Tolga'nın oyunu izler, −1 yarım sayar
var _photo := ""
var cam: TespitCam
var horizon: Node3D
var _t := 0.0
var _v := 0.0                  # geminin o anki hızı (birden durmasın, birden kalkmasın)
var _kapi: Node3D              # zincirin indirilen parçası
var _kapi_y := 0.0
var _kapi_gergin := 0.0      # kalkan zincir gerilince bir an sudan çıkar
var _volta: Node3D            # halatın çelikteki sarımı
var _ip: MeshInstance3D        # elden (ya da babadan) yelkenin köşesine giden halat
var _halat_al := false
var _yelken: Node3D
var _dev_a := 0.0              # devriyenin dolaştığı yolun açısı
var _dikkat := 0.0
var _fener: SpotLight3D        # surdaki fener: yelken çırpınınca gemiye döner
var _okcu: Soldier
var _okcu_n: Node
var _yelkenler: Array[Node3D] = []      # [ön, kıç] seren ve yelken
var _fener_yer := Vector3.ZERO          # surdaki nöbetçinin feneri
var _guverte_fener: Array[Node3D] = []
var _sonuk := 0
var _soz_n := 0
var _halat_sirasi := false
var _dev_kip := ""             # yoklamadan sonra: "yan" (inanmadı, yanda gelir), "git" (uzaklaşır)
var _dev_t := 0.0
var _dev_yon := Vector3.ZERO
var _dev_v := 0.0
var _dev_isik: SpotLight3D
var _yakalandi := false
var _deneme := 0
var _pek := -1                 # dağıtılan peksimet (-1: iş yok)
var _donus := 0.0
var _tayfa_ek: Array[Person] = []
var _ara := 0.0                # dönüşte devriyeyle ara (m)
var _bagli := false


func _ready() -> void:
	GameState.snapshot(19)
	if GameState.autotest and GameState.autotest_variant == "captive18":
		GameState.flags["siege_captive_18"] = true       # 17.3 → 18 (Osmanlı, esir) → buraya dönüş
	if GameState.autotest and GameState.autotest_variant == "tezkire":
		GameState.pocket_add("tezkire", "tezkire_12")
	if GameState.autotest and GameState.autotest_variant == "saved":
		GameState.flags["siege_saved"] = 3            # Bölüm 17: üç denizci de kurtarıldı
	if GameState.autotest and GameState.autotest_variant.begins_with("ship_"):
		GameState.chapter_outcomes[29] = "29.2" if GameState.autotest_variant == "ship_bad" else "29.1"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	# Gemi Türk kılığında: fes takılır (Nihat'ın brifingi takılmadan önceki duruma göre konuşur)
	_fez_was_on = GameState.flags.get("fez", true)
	hud.set_fez(true)
	GameState.flags["fez"] = true
	hud.set_signal(0)
	for i in PATH.size() - 1:
		_total += (PATH[i] as Vector3).distance_to(PATH[i + 1])
	walls = SeaWalls.new()
	walls.bolum = "19"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	_ay_gizle()
	_build_ship()
	_build_patrol()
	brig_gece(ship, crew, _tayfa_ek, patrol)
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _along(d: float) -> Array:
	d = clampf(d, 0.0, _total)
	for i in PATH.size() - 1:
		var a: Vector3 = PATH[i]
		var b: Vector3 = PATH[i + 1]
		var l := a.distance_to(b)
		if d <= l or i == PATH.size() - 2:
			return [a.lerp(b, clampf(d / l, 0.0, 1.0)), (b - a).normalized()]
		d -= l
	return [PATH[-1], Vector3.FORWARD]


func _place_ship(d: float) -> void:
	var p: Vector3 = _along(d)[0]
	# Dönüşler yayılır: köşede burun tek karede dönmez
	var dir: Vector3 = ((_along(d + 7.0)[0] as Vector3) - (_along(d - 7.0)[0] as Vector3)) * Vector3(1, 0, 1)
	if phase in ["donus", "kapandi"]:
		dir = -dir
	ship.global_position = p + Vector3(0, sin(_t * 1.1) * 0.06, 0)
	ship.look_at(p + dir.normalized(), Vector3.UP)
	ship.rotation.z = sin(_t * 0.8) * 0.03


# ---------------------------------------------------------------- ortak gemi: 19o da bunları çağırır (aynı gemi, aynı adamlar)

const BRIG_KS := [
	{"z": -7.0, "w": 0.08, "top": 2.3, "bottom": 1.0},
	{"z": -4.0, "w": 1.6, "top": 1.66, "bottom": -0.3},
	{"z": 0.0, "w": 1.8, "top": 1.56, "bottom": -0.4},
	{"z": 4.0, "w": 1.6, "top": 1.7, "bottom": -0.2},
	{"z": 5.6, "w": 0.95, "top": 2.2, "bottom": 0.6},
]
const BRIG_DIREK := [[Vector3(0, DECK_Y, -2.0), 8.0], [Vector3(0, DECK_Y, 2.2), 6.5]]


## Gövde, güverte, dümen ve yekesi (gemiyi kimse yönetmiyordu: dümen hiç yoktu)
static func brig_govde(g: Node3D) -> void:
	g.add_child(LowPoly.hull(BRIG_KS, Color("4a3322"), Color("7a2a24"), 1.35))
	Gemi.guverte(g, BRIG_KS, DECK_Y + 0.01, -6.4, 5.5, Color("a8845a"), 0.1, 19)
	Mutfak.kalaslar(g, [[Vector3(0.1, 2.75, 0.44), Vector3(0, 1.02, 5.93), Color("4a3322")], [Vector3(0.09, 1.5, 0.34), Vector3(0, 0.35, 6.28), Color("54391f")],
		[Vector3(0.14, 0.06, 0.8), Vector3(0, 0.1, 6.08), Color("3a3733")], [Vector3(0.14, 0.06, 0.8), Vector3(0, 0.85, 6.08), Color("3a3733")], [Vector3(0.14, 0.06, 0.5), Vector3(0, 1.9, 5.9), Color("3a3733")]])
	Mutfak.direkler(g, [[Vector3(0, 2.33, 5.98), Vector3(0.03, 1.96, 3.6), 0.04]], Color("6a4c30"), 12)


## Direk, çarmıh ve sancak sabit; seren ile yelken ayrı düğümde: çırpınır, öbür yana geçer, boşalınca iner. Döner: [ön, kıç]
static func brig_yelken(g: Node3D) -> Array[Node3D]:
	var l: Array[Node3D] = []
	for q: Array in BRIG_DIREK:
		var dip: Vector3 = q[0]
		var h: float = q[1]
		Mutfak.direkler(g, [[dip - Vector3(0, 0.2, 0), dip + Vector3(0, h, 0), 0.03 + h * 0.011, 0.0, null, true]], Color("5f442c"), int(h * 7.0))
		var car: Array = []
		for sx: float in [-1.0, 1.0]:
			var alt: Array = []
			for k in 3:
				var z := dip.z + 0.15 + k * h * 0.055
				alt.append(Vector3(sx * (Gemi.kesit_al(BRIG_KS, z).x + 0.05), Gemi.kesit_al(BRIG_KS, z).y + 0.03, z))
			car.append([dip + Vector3(0, h * 0.9, 0), alt])
		Gemi.carmih(g, car, 0.016)
		preload("res://scripts/world/ist/kumas.gd").bayrak(g, dip + Vector3(0, h + 0.02, 0), Vector3.BACK, 1.35, 0.85, Color("b3262d"), [], 8, "Sancak", 0.0, true)
		var sr := Node3D.new()
		sr.name = "Seren%d" % l.size()
		sr.position = dip + Vector3(0, h * 0.7, 0.2)
		g.add_child(sr)
		# Yelken baş hizasının üstünde (alt kenarı güverteden ~2.6 m yukarıda): güvertede konuşanları örtmesin
		var sd := Vector3(0, 0.574, 0.819) * h * 0.55
		var a := Vector3(0.1, 0, 0) - sd
		var b := Vector3(0.1, 0, 0) + sd
		Mutfak.direkler(sr, [[a, b, 0.035 + h * 0.0045]], Color("5f442c"), int(h * 7.0) + 1)
		var bez := Node3D.new()      # yalnız bez: söner, öbür yana geçer (seren kalınlığını yitirmesin)
		bez.name = "Bez"
		sr.add_child(bez)
		Gemi.latin(bez, a.lerp(b, 0.03) - Vector3(0, 0.05, 0), a.lerp(b, 0.97) - Vector3(0, 0.05, 0), Vector3(0.1, 2.65 - h * 0.7, b.z + 0.02 * h), Vector3(h * 0.09, 0, 0))
		l.append(sr)
	return l


## On iki kişi: kaptan ve on bir tayfa, hepsi Osmanlı sivili kılığında (kaptan bereli Venedikli modeliyle duruyordu). Model ve
## doku sabit: 19 ile 19o'da aynı adamlar. Döner: {"kaptan", "crew" (5), "ek" (6)}
static func brig_kisiler(g: Node3D, sinif: GDScript = null) -> Dictionary:
	var crew: Array[Person] = []
	var ek: Array[Person] = []
	var renk := ["6a5040", "5a6a7a", "7a4a3a", "8a7a5a", "4a4a5a", "5a4a5a", "6a5a3a", "3a4a4a", "7a5a4a", "4a3a2a", "5a5a6a"]
	var yer := [Vector3(-0.8, 0, -4.2), Vector3(0.85, 0, -3.0), Vector3(-1.1, 0, -1.9), Vector3(0.6, 0, -1.55), Vector3(-0.8, 0, 1.8),
		Vector3(0.75, 0, -4.9), Vector3(-0.6, 0, -5.2), Vector3(1.15, 0, -0.5), Vector3(-1.15, 0, 3.05), Vector3(-0.41, 0, 4.2), Vector3(1.2, 0, 2.1)]
	var yon := [PI, -PI * 0.5, -PI * 0.5, -2.21, 0.0, PI, PI, PI * 0.5, -PI * 0.5, PI - 0.45, -0.3]
	for i in 11:
		var oz := {"coat": Color(str(renk[i])), "pants": Color("3a3028"), "hat": "turban", "beard": i % 2 == 0, "mustache": true}
		var c: Person = sinif.new(oz) if sinif else Person.new(oz)
		c.set_meta("gderi_tip", "osm_isci")
		DON.tayfa(c, i)
		c.set_meta("gderi_sabit", true)
		c.set_meta("gderi_tohum", i * 5)
		c.set_meta("no_talk", true)
		c.set_meta("no_chat", true)
		c.position = (yer[i] as Vector3) + Vector3(0, DECK_Y, 0)
		c.rotation.y = yon[i]
		g.add_child(c)
		(crew if i < 5 else ek).append(c)
	var k := Person.new({"coat": Color("6a4a2c"), "pants": Color("2a2226"), "hat": "turban", "beard": true, "mustache": true, "skin": Color("dcae88"),
		"face": {"nose": "long", "brow": 1.2, "beard": "short", "head": Vector3(1.0, 1.05, 1.0)}})
	k.set_meta("spk", "SPK_BRIG")
	k.set_meta("gderi_model", "osm_sarikli_sivil")
	k.set_meta("gderi_sabit", true)
	k.set_meta("gderi_tohum", 0)
	# Kıçta, sancak yanında: koltuktan (x −0,7, z 0,5) bakınca kıç direği (x 0, z 2,2) tam önüne gelmesin
	k.position = Vector3(1.1, DECK_Y, 3.8)
	k.rotation.y = PI
	g.add_child(k)
	for p: Person in [k, crew[0], crew[2], ek[3]]:
		ters_sarik(p)
	return {"kaptan": k, "crew": crew, "ek": ek}


## "Sarıklar ters sarılmış" (19o): sarığın ucu arkaya değil, alnın yanından öne sarkar. Uç, modelin kendi yüzeyinin 1 cm önünden iner
static func ters_sarik(p: Person) -> void:
	var gd: Node = null
	for i in 600:
		if not is_instance_valid(p) or not p.is_inside_tree():
			await (Engine.get_main_loop() as SceneTree).process_frame
			if not is_instance_valid(p):
				return
			continue
		gd = p.get_node_or_null("GDeri")
		if gd != null and gd.giyili():
			break
		await p.get_tree().process_frame
		if not is_instance_valid(p):
			return
	if gd == null or not gd.giyili():
		return
	var sk: Skeleton3D = gd.skel
	var bas := sk.find_bone("Head")
	if bas < 0:
		return
	# Yüzey: bacak ve kol dışında kalan köşelerin, ucun ineceği dar şeritteki en öndeki noktası (model +x'e bakar, boyu 1).
	# Uç şakaktan iner, gözü kapatmaz
	var z0 := 0.047
	var kat := {}
	var bez: Material = null      # sarığın kendi kumaşı: aynı boya, aynı ışık (düz, soğuk beyaz şerit karton gibi duruyordu)
	var uv0 := Vector2.ZERO
	var en_on := Vector2(-1.0, 0.0)
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null:
			continue
		for yz in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(yz)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV] if ar[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			for n in v.size():
				var q := v[n]
				if q.y > 0.66 and absf(q.z - z0) < 0.016 and q.x > 0.0:
					var k := int(q.y * 50.0)
					kat[k] = maxf(float(kat.get(k, 0.0)), q.x)
				if q.y > 0.945 and q.x > 0.0 and absf(q.z - z0) < 0.02 and q.x > en_on.x and uv.size() > n:
					en_on = Vector2(q.x, q.y)
					uv0 = uv[n]
					bez = mi.get_active_material(yz)
	if kat.is_empty():
		return
	var ust: int = kat.keys().max()
	var y0 := (ust - 1.5) / 50.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var once: Array = []
	var x := 0.0
	const SUT := 9
	for i in 13:
		var y := y0 - i * 0.0135
		var h := float(kat.get(int(y * 50.0), 0.0))
		x = maxf(h + 0.005, x - 0.0045)      # kaşın ve yanağın üstünden düz iner, içeri kıvrılmaz
		var en := lerpf(0.0125, 0.0175, smoothstep(0.0, 8.0, i)) + 0.0015 * sin(i * 0.9)
		var sira: Array = []
		for j in SUT:
			var u := float(j) / (SUT - 1) * 2.0 - 1.0
			var kiv := 0.0032 * sin(u * 7.5 + i * 0.22) + 0.0012 * sin(u * 13.0 - i * 0.5)      # boyuna kumaş kıvrımları
			var uc_y := 0.004 * sin(u * 5.0) if i == 12 else 0.0
			sira.append([Vector3(x + kiv - 0.006 * u * u, y + uc_y, z0 + en * u + 0.002 * sin(i * 0.55)), uv0 + Vector2(u * 0.0006, i * 0.0002)])
		if not once.is_empty():
			for j in SUT - 1:
				for t: Array in [once[j], sira[j], once[j + 1], once[j + 1], sira[j], sira[j + 1]]:
					st.set_uv(t[1])
					st.add_vertex(t[0])
		once = sira
	st.index()
	st.generate_normals()
	st.generate_tangents()
	if bez == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("b9ad96")
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		bez = m
	var uc := MeshInstance3D.new()
	uc.name = "TersSarikUcu"
	uc.mesh = st.commit()
	uc.material_override = bez
	var ba := BoneAttachment3D.new()
	ba.name = "TersSarik"
	ba.bone_name = "Head"
	sk.add_child(ba)
	uc.transform = sk.get_bone_global_rest(bas).affine_inverse()
	ba.add_child(uc)


## İşler: kişinin elleri gerçekten bir şeyde. İp kişiyle birlikte kalkar (brig_birak)
static func brig_birak(p: Person) -> void:
	if not is_instance_valid(p):
		return
	Stage.grip_release(p)
	var ip = p.get_meta("is_ip") if p.has_meta("is_ip") else null
	if is_instance_valid(ip):
		(ip as Node).queue_free()
	p.remove_meta("is_ip")
	p.set_activity("")
	p.look_target = null


static func _ip_kur(p: Person, g: Node3D, noktalar: Array, r := 0.02) -> void:
	var ip := Stage.rope(g, noktalar[0], noktalar[-1], 0.0, r)
	Stage.rope_to(ip, noktalar)
	p.set_meta("is_ip", ip)


## Yekede: iki eli dümen kolunda
static func is_yeke(g: Node3D, p: Person) -> void:
	brig_birak(p)
	p.position = Vector3(-0.41, DECK_Y, 4.2)
	p.rotation.y = PI - 0.45
	Stage.grip_hold(p, g, [Vector3(0.028, 1.988, 3.77), Vector3(0.024, 2.036, 4.07)], -1.0, 0.0, {"eksen": Vector3(-0.013, 0.16, 1.0), "r": 0.036})


## Kıç yelkenin iskotası: yelkenin köşesinden iki eline, oradan küpeştedeki babaya
static func is_iskota(g: Node3D, p: Person) -> void:
	brig_birak(p)
	p.position = Vector3(1.2, DECK_Y, 2.1)
	p.rotation.y = -0.3
	var u := Vector3(1.07, 2.4, 2.53)
	var a := Vector3(1.13, 2.04, 2.42)
	_ip_kur(p, g, [Vector3(0.1, 3.65, 5.46), u, a, Vector3(1.5, 1.66, 2.25)], 0.016)
	Stage.grip_hold(p, g, [u, a], -1.0, -0.06, {"r": 0.018})


## Ön direğin kandilisası: seren halatına asılan adam (yan: +1 sancak, −1 iskele)
static func is_kandilisa(g: Node3D, p: Person, yan := 1.0) -> void:
	brig_birak(p)
	p.position = Vector3(0.6 * yan, DECK_Y, -1.55)
	p.rotation.y = -2.21 * yan
	var x := 0.25 * yan
	var u := Vector3(x, 2.46, -1.8)
	var a := Vector3(x, 2.1, -1.8)
	_ip_kur(p, g, [Vector3(0.1 * yan, 6.5, -1.86), u, a, Vector3(0.12 * yan, 1.7, -1.92)], 0.016)
	Stage.grip_hold(p, g, [u, a], -1.0, -0.08, {"eksen": Vector3.UP, "r": 0.018})


## İki elinde kendir kangalı (10g ve 17'deki gibi)
static func is_kangal(p: Person) -> void:
	brig_birak(p)
	var h := Node3D.new()
	h.name = "Kangal"
	h.position = Vector3(0, 1.02, 0.34)
	h.rotation = Vector3(-0.35, 0, 0)
	p.add_child(h)
	if EsyaModel.k38_el(h, "halat_kangali") == null:
		h.queue_free()
		return
	p.set_meta("is_ip", h)
	Stage.grip_hold(p, h, [Vector3(-0.186, 0.02, 0), Vector3(0.186, 0.02, 0)], -1.0, 0.0, {"eksen": Vector3.UP, "r": 0.028})


## Çömelmiş, önündeki halatı roda ediyor: ip kangaldan iki elinden geçer (elleri boştu, halat yerdeydi)
static func is_roda(g: Node3D, p: Person) -> void:
	brig_birak(p)
	p.set_activity("crouch")
	var kok := Node3D.new()
	g.add_child(kok)
	kok.position = p.position
	kok.rotation.y = p.rotation.y
	Stage.rope_coil(kok, Vector3(0.05, 0.01, 0.62), 0.24, 4.0, 0.024)
	var ip := Stage.rope(kok, Vector3.ZERO, Vector3.UP, 0.0, 0.02)
	Stage.rope_to(ip, [Vector3(0.24, 0.07, 0.66), Vector3(0.13, 0.62, 0.4), Vector3(-0.13, 0.58, 0.4), Vector3(-0.3, 0.05, 0.42), Vector3(-0.42, 0.03, 0.1)])
	p.set_meta("is_ip", kok)
	Stage.grip_hold(p, p, [Vector3(0.13, 0.62, 0.4), Vector3(-0.13, 0.58, 0.4)], -1.0, 0.0, {"eksen": Vector3.RIGHT, "r": 0.02})


## Gece seyri: yekede biri, iskotada biri, kandilisada biri, halat işinde ikisi, başta çömelmiş iki göz; dördü küpeştede `bak`ı gözler
static func brig_gece(g: Node3D, crew: Array[Person], ek: Array[Person], bak: Node3D) -> void:
	is_yeke(g, ek[4])
	is_iskota(g, ek[5])
	is_kandilisa(g, crew[3])
	is_kangal(crew[1])
	is_roda(g, crew[4])
	ek[0].set_activity("crouch")
	ek[1].set_activity("crouch")
	for p: Person in [crew[0], crew[2], ek[3]]:
		p.look_target = bak


## Brigantin: dar gövde, iki direk, Latin yelkenleri, direkte Osmanlı sancağı (kılık), sarıklı tayfa.
func _build_ship() -> void:
	ship = Node3D.new()
	add_child(ship)
	# ASCI 44: güverte, küpeşte ve yelken kutuydu → Gemi; küpeşte gövdenin kendisi (güverteden 0,6 m)
	brig_govde(ship)
	var deck := Props.solid(ship, Vector3(3.0, 0.2, 10.5), Vector3(0, DECK_Y - 0.1, -0.5), Color("a8845a"))
	deck.get_child(0).visible = false
	# Üstü görünen tahta güverteyle aynı yükseklikte (DECK_Y): görünen zeminin çarpışmasıdır. İşaretsizken Unclip.floor_y
	# bunu zemin saymıyor, yana çekilen tayfayı küpeşte üstüne koyuyordu (CI 0.99.140, 19: VISAUDIT float).
	deck.set_meta("ground", true)
	for s in [-1.0, 1.0]:
		var rl := Props.solid(ship, Vector3(0.12, 0.6, 10.0), Vector3(s * 1.5, DECK_Y + 0.3, -0.5), Color("5a3e26"))
		rl.set_meta("no_climb", true)
		rl.get_child(0).visible = false
	for z: float in [-5.6, 4.6]:
		var ru := Props.solid(ship, Vector3(3.0, 0.6, 0.12), Vector3(0, DECK_Y + 0.3, z), Color("5a3e26"))
		ru.set_meta("no_climb", true)
		ru.set_meta("ball_through", true)      # ok görünmez sınıra saplanmasın (kıçta ayrı siper: _ok_siperi)
		ru.get_child(0).visible = false
	# Küpeşteden (0,6 m) zıplayıp denize atlanmasın: üstünde görünmez sınır (denizin çarpışması yok, düşen suyun
	# içinden boşluğa iniyordu)
	for spec: Array in [[Vector3(0.12, 1.2, 10.0), Vector3(-1.5, 0, -0.5)], [Vector3(0.12, 1.2, 10.0), Vector3(1.5, 0, -0.5)],
			[Vector3(3.0, 1.2, 0.12), Vector3(0, 0, -5.6)], [Vector3(3.0, 1.2, 0.12), Vector3(0, 0, 4.6)]]:
		var g := Props.solid(ship, spec[0], (spec[1] as Vector3) + Vector3(0, DECK_Y + 1.2, 0), Color.WHITE)
		g.get_child(0).visible = false
		g.set_meta("no_climb", true)
		g.set_meta("ball_through", true)
	_yelkenler = brig_yelken(ship)
	_yelken = _yelkenler[0]      # ön yelken: çırpınınca sallanır
	var k := brig_kisiler(ship)
	captain = k["kaptan"]
	crew.assign(k["crew"])
	_tayfa_ek.assign(k["ek"])
	_ip = Stage.rope(ship, BABA, ISKOTA, 0.1, 0.016)
	_celik_kur()
	Props.interactable(ship, "halat", Vector3(0.7, 1.3, 0.9), Vector3(-1.2, DECK_Y + 0.7, 0.5))
	Vfx.wake(ship, 0.0, {"stern": Vector3(0, 0, 5.4), "bow": Vector3(0, 0, -6.8), "width": 3.0})


## Küpeştenin içindeki armadora: çakılı kalasa geçme ağaç çelik, halat ona volta edilir, artanı kangal olup çelikten sarkar.
## Oyuncu halatı alınca voltalar çözülür (çelik ile kangal kalır)
func _celik_kur() -> void:
	var y := BABA.y
	Mutfak.kalaslar(ship, [[Vector3(0.12, 0.07, 0.62), Vector3(BABA.x - 0.02, y - 0.12, BABA.z), Color("5f442c")]])
	Mutfak.direkler(ship, [[BABA - Vector3(0, 0.32, 0), BABA + Vector3(0, 0.12, 0), 0.02], [BABA + Vector3(0, 0.02, 0.2) - Vector3(0, 0.34, 0), BABA + Vector3(0, 0.12, 0.2), 0.02]], Color("7a5a38"), 31)
	_volta = Node3D.new()
	_volta.name = "Volta"
	ship.add_child(_volta)
	Stage.rope_wrap(_volta, BABA, 0.036, -0.06, 0.03, 2.5, 0.015)
	Stage.rope_wrap(_volta, BABA, 0.036, -0.29, -0.18, 3.0, 0.015)
	for k in 3:
		var pts: Array = []
		for i in 19:
			var a := TAU * i / 18.0
			pts.append(BABA + Vector3(0.045 + 0.012 * k, -0.2 - (0.17 + 0.012 * k) * (1.0 - cos(a)), 0.2 + sin(a) * (0.085 + 0.01 * k)))
		var ru := Stage.rope(ship, pts[0], pts[1], 0.0, 0.015)
		Stage.rope_to(ru, pts)


func _build_patrol() -> void:
	patrol = Node3D.new()
	add_child(patrol)
	# Osmanlı devriye kayığı: uzun, dar, kıç yüksek; kara gövde, kırmızı küpeşte; iki çift kürekçi
	var ks := [
		{"z": -4.2, "w": 0.05, "top": 1.35, "bottom": 0.75},
		{"z": -3.2, "w": 0.7, "top": 1.1, "bottom": 0.1},
		{"z": -1.2, "w": 1.05, "top": 1.0, "bottom": -0.15},
		{"z": 1.0, "w": 1.05, "top": 1.0, "bottom": -0.15},
		{"z": 2.8, "w": 0.8, "top": 1.1, "bottom": 0.05},
		{"z": 3.7, "w": 0.35, "top": 1.3, "bottom": 0.5},
	]
	patrol.add_child(LowPoly.hull(ks, Color("3a2a1c"), Color("7e2420"), 0.9))
	# Dip tahtaları ve başta reisin durduğu yarım güverte (döşemesi yoktu: kürekçilerin ayağı, reis havadaydı)
	Gemi.guverte(patrol, ks, 0.4, -1.12, 3.3, Color("8a6a4a"), 0.08, 190)
	Gemi.guverte(patrol, ks, 0.6, -3.7, -1.1, Color("7d6044"), 0.08, 192)
	preload("res://scripts/level/mutfak.gd").kalaslar(patrol, [[Vector3(1.94, 0.2, 0.04), Vector3(0, 0.49, -1.1), Color("5a3e26")]])
	for k in 2:
		var tz := -0.6 + k * 1.4
		preload("res://scripts/level/mutfak.gd").kalaslar(patrol, [[Vector3(1.96, 0.06, 0.28), Vector3(0, 0.69, tz + 0.09), Color("6a4c30")],
			[Vector3(0.24, 0.27, 0.05), Vector3(0, 0.535, tz + 0.09), Color("5a3e26"), Vector3(0, 90, 0)]])
		var rower := Person.new({"coat": [Color("b3262d"), Color("6a4a3a")][k], "pants": Color("e8e0d0"), "hat": "turban",
			"mustache": true, "skin": Color("d9a07a")})
		rower.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		preload("res://scripts/level/donanma.gd").tayfa(rower, k + 1)
		rower.set_meta("no_talk", true)
		rower.position = Vector3(0, 0.4, tz)
		patrol.add_child(rower)
		rower.rotation.y = 0.0
		rower.set_activity("row")             # Person.activity da: denetçi kürekte oturanı ayakta gömülü saymasın
		rower.rig.row_phase = Rig.ROW_REST          # bordada dururken kürek başında bekler
		_patrol_rowers.append(rower)
		# Her ele bir kürek; ıskarmoz kürekçinin yarım metre kıç tarafında (OarGrip: kürek elden çıkmaz)
		var pair: Array = []
		for sx: float in [-1.0, 1.0]:
			pair.append([OarGrip.make_oar(patrol, Vector3(sx * 0.95, 1.0, tz + 0.5), sx, 0.85, 2.0, 0.035, Vector2(0.5, 0.18), 0.12), "auto"])
		OarGrip.attach(rower, pair)
	patrol_reis = Soldier.new(Color("2f5fa8"), "stand", "bork")
	patrol_reis.set_meta("spk", "SPK_PATROL")
	patrol_reis.set_meta("afar", true)      # devriye kayığından gemiye seslenir (borda borda yanaşmaz)
	patrol_reis.position = Vector3(0, 0.6, -1.5)
	patrol.add_child(patrol_reis)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.25, -2.75)
	lamp.light_color = Color("ffb060")
	lamp.light_energy = 2.0
	lamp.omni_range = 10.0
	patrol.add_child(lamp)
	# Fener baştaki direğin tepesinde, demir kafesli (reisin yanında havada duran parlak küreydi)
	preload("res://scripts/level/mutfak.gd").direkler(patrol, [[Vector3(0, 0.55, -3.0), Vector3(0, 1.95, -3.0), 0.035]], Color("5a3e26"), 9)
	preload("res://scripts/level/donanma.gd").fener(patrol, Vector3(0, 1.95, -3.0), 0.12, true, 0.8)
	# Kıçta okçu: 23 Mayıs'ta kovalarken atan odur (geceki yoklamada oturur)
	_okcu = Soldier.new(Color("6a4a3a"), "stand", "azap")
	_okcu.position = Vector3(0, 0.4, 2.55)
	_okcu.rotation.y = PI
	patrol.add_child(_okcu)
	patrol.position = _dev_yer()
	Vfx.wake(patrol, 0.0, {"stern": Vector3(0, 0, 3.6), "bow": Vector3(0, 0, -4.2), "width": 1.6})


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH19_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH19_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	_kapi_kur()
	_fenerler_kur()
	_place_ship(0.0)
	player.show_remote(true)        # el açık, elde eşya
	player.global_position = ship.to_global(Vector3(0.45, DECK_Y + 0.05, 0.9))
	player.face(captain.global_position + Vector3(0, 1.6, 0))
	_capture_mouse()
	_fener_kur()
	await hud.fade_to(0.0, 1.0)
	player.frozen = false
	_captive_back = GameState.flags.get("siege_captive_18", false)
	var soz := [["SPK_NIHAT", "D19_N_01" if _fez_was_on else "D19_N_01_NOFEZ"]]
	# Kaza rotasından dönüş (17.3 → 18): Türklerin köprüsünde fıçı taşıyan Tolga'yı tayfa görmüştü
	if _captive_back:
		soz += [["SPK_BRIG", "D19_C_01_CAPTIVE"], ["SPK_TOLGA", "D19_T_01_CAPTIVE"]]
	else:
		soz += [["SPK_BRIG", "D19_C_01"], ["SPK_TOLGA", "D19_T_01"]]
	(soz[-1] as Array).append(func(): _soz_n = 1)
	# Sözler işin anına bağlı (halat 20 saniyedir eldeyken "şu halatı tut" deniyordu): gemi zincire ağır ağır süzülürken Tolga
	# güverte fenerlerini söndürür; "Sessiz" karanlıkta, zincire 15-20 m kala; halat ancak kaptan isteyince
	soz += [["SPK_BRIG", "D19_C_02"], ["SPK_BRIG", "D19_C_SHEET", func(): _halat_sirasi = true]]
	hud.soz_akisi(soz, {"is": true, "bekle": func() -> bool: return _soz_n == 1 and _sonuk < 2})
	await _fener_isi()
	hud.set_objective(tr("UI_OBJ19_SAIL"))
	while not _halat_sirasi:
		await get_tree().process_frame
	await _halati_al("UI_OBJ19_HALAT")
	player.pinned = true
	_take_sheet()
	hud.set_objective(tr("UI_OBJ19_SHEET"))
	phase = "sail"
	if GameState.autotest:
		while hud.chain_busy():
			await get_tree().process_frame
	while _d < _total * PATROL_AT:
		await get_tree().process_frame
	await _patrol_scene()
	phase = "sail2"
	while _d < _total - 1.0:
		await get_tree().process_frame
	await _aegean()
	await _vote_scene()
	await _return()
	await _end_chapter()


## Zincirin geçilecek parçası ayrı düğüme alınır: gemi yaklaşınca suya iner, arkasından kapanır
func _kapi_kur() -> void:
	_kapi = SeaBattle.zincir_kapisi(walls, 26.0, 60.0)
	_kapi_y = _kapi.position.y if _kapi else 0.0


## Bölümün gecesi 3 Mayıs: ay ince hilaldi ve sabaha karşı doğdu; gökte dolunay durmaz (24o tutulması 22 Mayıs'ta). Işık aynı kalır
func _ay_gizle() -> void:
	for c in walls.get_children():
		if c is SkyBody:
			(c as SkyBody).visible = false


## Güvertede iki yanan fener: kaptan "Sessiz" demeden önce Tolga söndürür (E). Oyalanana kaptan bekletmez, tayfa söndürür
func _fenerler_kur() -> void:
	for q: Array in [[Vector3(0.0, 2.62, 1.94), 2.12], [Vector3(0.0, 2.62, -1.72), -1.9]]:
		var g := Node3D.new()
		ship.add_child(g)
		g.position = q[0]
		Mutfak.direkler(g, [[Vector3(0, 0.4, float(q[1]) - (q[0] as Vector3).z), Vector3(0, 0.4, 0), 0.012]], Color("3a3530"), 5)
		DON.fener(g, Vector3.ZERO, 0.1, true, 0.8)
		var l := OmniLight3D.new()
		l.light_color = Color("ffb060")
		l.light_energy = 1.6
		l.omni_range = 6.5
		l.position = Vector3(0, 0.2, 0.25 if (q[0] as Vector3).z < 0.0 else -0.25)
		g.add_child(l)
		Props.interactable(g, "fener%d" % _guverte_fener.size(), Vector3(0.7, 0.9, 0.7), Vector3(0, 0.15, 0))
		_guverte_fener.append(g)


func _fener_sondur(i: int) -> void:
	var g := _guverte_fener[i]
	if g.has_meta("sonuk"):
		return
	g.set_meta("sonuk", true)
	_sonuk += 1
	for c in g.get_children():
		if c is OmniLight3D or c.name.begins_with("Fener") or c.name.begins_with("Interact"):
			c.queue_free()
	DON.fener(g, Vector3.ZERO, 0.1, false, 0.0)
	Vfx.smoke_wisp(g, Vector3(0, 0.38, 0), 0.8)
	Audio.sfx_at("cloth", g, -8.0, 1.5)


func _fener_isi() -> void:
	var t := 0.0
	var son := -1
	while _sonuk < 2 and not GameState.autotest:
		if _sonuk != son:
			son = _sonuk
			hud.set_objective(tr("UI_OBJ19_FENER") % _sonuk, hud.spot(["fener0", "fener1"]))
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if t > 32.0:      # başındaki tayfa uzanıp söndürür
			break
	for i in 2:
		_fener_sondur(i)
	hud.set_prompt("")


## Oyuncu halatın başına gelip E'ye basana dek bekler
func _halati_al(hedef: String) -> void:
	_halat_al = false
	hud.set_objective(tr(hedef), hud.spot("halat"))
	while not _halat_al and not GameState.autotest:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_objective("")
	_halat_al = true


func _on_focus(id: String) -> void:
	var k := ""
	if id == "halat" and not _halat_al and (phase == "oy_bitti" or (phase == "intro" and _halat_sirasi)):
		k = "UI_PROMPT19_HALAT"
	elif id.begins_with("fener") and phase == "intro":
		k = "UI_PROMPT19_FENER"
	elif id.begins_with("pek") and _pek >= 0:
		k = "UI_PROMPT19_PEKSIMET"
	elif id == "bagla" and phase == "rihtim" and not _bagli:
		k = "UI_PROMPT19_BAGLA"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	if id == "halat" and (phase == "oy_bitti" or (phase == "intro" and _halat_sirasi)):
		_halat_al = true
	elif id.begins_with("fener") and phase == "intro":
		player.reach_grab(_guverte_fener[int(id.trim_prefix("fener"))].global_position + Vector3(0, 0.15, 0))
		get_tree().create_timer(0.45, false).timeout.connect(player.release_grab)
		_fener_sondur(int(id.trim_prefix("fener")))
	elif id.begins_with("pek") and _pek >= 0:
		_peksimet_ver(id)
	elif id == "bagla" and phase == "rihtim":
		_bagli = true


# ---------------------------------------------------------------- devriye: zincirin dışında dolaşır, yelkeni duyar

## Devriyenin dolaştığı halka; dikkatini çektikçe (çırpınan yelken) geminin yoluna sokulur
func _dev_yer() -> Vector3:
	var m := Vector3(40, 0, 96).lerp(Vector3(58, 0, 76), _dikkat)
	return m + Vector3(cos(_dev_a) * 15.0, 0, sin(_dev_a) * 6.0)


func _devriye(dt: float) -> void:
	_dikkat = move_toward(_dikkat, clampf(_luff_pre / 3.0, 0.0, 1.0), dt * 0.25)
	_dev_a += dt * 0.2
	var yer := _dev_yer()
	_kayik_yuru(patrol, yer, 4.6, dt)
	patrol_reis.look_target = player if _dikkat > 0.2 else null


func _kayik_yuru(g: Node3D, yer: Vector3, hiz: float, dt: float) -> void:
	var v := (yer - g.global_position) * Vector3(1, 0, 1)
	g.global_position = g.global_position.move_toward(yer, hiz * dt)
	g.global_position.y = sin(_t * 1.3) * 0.04
	if v.length() > 0.1:
		g.rotation.y = lerp_angle(g.rotation.y, atan2(-v.x, -v.z), clampf(dt * 1.6, 0.0, 1.0))


## Surdaki fener: kulede (x 58) duran nöbetçinin elinde yanar; yelken çırpınınca ışığı gemiye döner ("fener bize döndü"
## deniyordu, ışık surun üstünde boş bir noktadan geliyordu)
func _fener_kur() -> void:
	_fener_yer = Vector3(59.6, SeaWalls.QUAY_Y + SeaWalls.WALL_H + 6.0, SeaWalls.WALL_Z + 1.55)
	var nob := Person.new({"coat": Color("6a3a32"), "pants": Color("3a3028"), "hat": "helm", "mustache": true})
	nob.set_meta("gderi_tip", "biz_muhafiz")
	nob.set_meta("no_talk", true)
	nob.set_meta("no_chat", true)
	nob.position = _fener_yer + Vector3(-0.42, -1.0, -0.22)
	add_child(nob)
	# Fener mazgalın ardındaki kazığın başında, nöbetçinin iki eli kazıkta (çeviren o)
	Mutfak.direkler(self, [[_fener_yer - Vector3(0, 1.02, 0), _fener_yer - Vector3(0, 0.24, 0), 0.03]], Color("4a3020"), 7)
	DON.fener(self, _fener_yer - Vector3(0, 0.25, 0), 0.16, true, 1.4)
	Stage.grip_hold(nob, self, [_fener_yer - Vector3(0, 0.36, 0), _fener_yer - Vector3(0, 0.56, 0)], -1.0, 0.0, {"eksen": Vector3.UP, "r": 0.03})
	_fener = SpotLight3D.new()
	_fener.light_color = Color("ffc070")
	_fener.light_energy = 0.0
	_fener.spot_range = 110.0
	_fener.spot_angle = 6.5
	_fener.spot_angle_attenuation = 0.6
	_fener.shadow_enabled = false
	add_child(_fener)
	_fener.position = _fener_yer


## Yoklamadan sonra devriye: "yan" gemiyle bir gider, fener ışığı güvertede gezer; "git" dönüp karanlığa çekilir
func _devriye_ayril(dt: float) -> void:
	if _dev_kip == "yan":
		_dev_t -= dt
		var yer := ship.to_global(Vector3(-5.4, 0, -0.5)) * Vector3(1, 0, 1)
		patrol.global_position = patrol.global_position.move_toward(yer, 5.0 * dt)
		patrol.global_position.y = sin(_t * 1.3) * 0.04
		patrol.global_rotation.y = lerp_angle(patrol.global_rotation.y, ship.global_rotation.y, clampf(dt * 2.0, 0.0, 1.0))
		if is_instance_valid(_dev_isik):
			_dev_isik.look_at(ship.to_global(Vector3(-0.4, DECK_Y + 1.1, 0.4 + 3.4 * sin(_t * 0.75))), Vector3.UP)
		if _dev_t <= 0.0:
			_dev_kip = "git"
			patrol_reis.look_target = null
			patrol_reis.emote("shrug")
			if is_instance_valid(_dev_isik):
				var tw := _dev_isik.create_tween()
				tw.tween_property(_dev_isik, "light_energy", 0.0, 0.8)
				tw.tween_callback(_dev_isik.queue_free)
	elif _dev_kip == "git":
		_dev_v = move_toward(_dev_v, 5.2, dt * 0.8)
		# Bordadan açılırken döner: önce gemiyle aynı yöne, sonra açığa (tek karede 90 derece dönüyordu)
		patrol.global_rotation.y = lerp_angle(patrol.global_rotation.y, atan2(-_dev_yon.x, -_dev_yon.z), clampf(dt * 0.9, 0.0, 1.0))
		patrol.global_position += (_dev_yon * 0.75 - patrol.global_basis.z * Vector3(1, 0, 1) * 0.6) * _dev_v * dt
		patrol.global_position.y = sin(_t * 1.3) * 0.04


func _fener_doner() -> void:
	if not is_instance_valid(_fener):
		return
	var tw := _fener.create_tween()
	tw.tween_method(func(k: float):
		var h := ship.global_position + Vector3(9.0 * (1.0 - k), 2.0, 7.0 * (1.0 - k))
		_fener.look_at(h, Vector3.UP)
		_fener.light_energy = 24.0 * minf(1.0, k * 1.6), 0.0, 1.0, 0.7)
	tw.tween_method(func(_k: float): _fener.look_at(ship.global_position + Vector3(0, 2.0, 0), Vector3.UP), 0.0, 1.0, 2.2)
	tw.tween_property(_fener, "light_energy", 0.0, 0.6)


func _seat() -> void:
	if player.pinned:
		player.eye_height = Player.EYE
		player.global_position = ship.to_global(Vector3(-0.7, DECK_Y + 0.05, 0.5))   # iki direk arası: kıç yelkenin (alt kenarı ~2,1–2,7 m, z 2–5,4) altında değil


func _patrol_scene() -> void:
	while hud.chain_busy():          # açılış sözleri bitmeden devriye başlamasın
		await get_tree().process_frame
	phase = "patrol"
	player.frozen = true
	# Zincirden çıkarken iki kez çırpınan yelken devriyenin dikkatini çekmişti
	if _luff_pre >= 2:
		_suspicion += 1
	hud.set_objective("")
	# Dolaşan kayık bordaya (sola, açık suya) yanaşır; reis fenerin ışığında oyuncuya bakar. Yelkeni duyduysa zaten yakındır
	var start := patrol.global_position
	var q0 := patrol.global_basis.get_rotation_quaternion()
	for r: Person in _patrol_rowers:
		r.rig.row_phase = -1.0
	patrol_reis.look_target = player
	player.free_look = true
	player.face(patrol.global_position + Vector3(0, 1.0, 0))
	Audio.sfx("splash", -16.0, 0.8)
	var ptw := create_tween()
	var psn := 0.05 if Stage.fast() else clampf(start.distance_to(ship.global_position) / 5.5, 3.0, 9.0)
	ptw.tween_method(func(k: float):
		# gemi yavaşlarken yer onunla kayar; son çeyrekte bordaya paralel döner
		var dock := ship.to_global(Vector3(-5.2, 0, -0.5)) * Vector3(1, 0, 1)
		var yon := dock - start
		var q1 := Basis(Vector3.UP, atan2(-yon.x, -yon.z)).get_rotation_quaternion()
		var q2 := Basis(Vector3.UP, ship.global_rotation.y).get_rotation_quaternion()
		patrol.global_position = start.lerp(dock, k)
		patrol.global_basis = Basis(q0.slerp(q1, smoothstep(0.0, 0.25, k)).slerp(q2, smoothstep(0.72, 1.0, k))), 0.0, 1.0, psn).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Kaptan güverteden oyuncunun yanına yürür (yanına ışınlanıyordu)
	var cap_to := ship.to_global(Vector3(0.6, DECK_Y, 0.9))
	var ctw := create_tween()
	ctw.tween_property(captain, "position", Vector3(0.6, DECK_Y, 0.9), 0.05 if Stage.fast() else 2.2)
	captain.face_toward(cap_to)
	await ptw.finished
	for r: Person in _patrol_rowers:
		r.rig.row_phase = Rig.ROW_REST
	if ctw.is_running():
		await ctw.finished
	captain.look_target = patrol_reis
	player.face(patrol_reis.global_position + Vector3(0, 1.5, 0))
	Audio.sfx("wood_creak", -8.0)
	await hud.say("SPK_PATROL", "D19_P_01")
	await hud.say("SPK_BRIG", "D19_C_WHISPER")
	var opts := ["UI_C19_SALAM", "UI_C19_INSURE", "UI_C19_SILENT"]
	# Sultan'ın tezkiresi cepteyse (Bölüm 12) dördüncü cevap: tuğrayı fenerin ışığına tutmak
	if GameState.in_pocket("tezkire"):
		opts.append("UI_C19_TEZKIRE")
	var c := await hud.choose(opts, 10.0, 3 if GameState.autotest_variant == "tezkire" else 0)
	match c:
		0:
			await hud.say("SPK_TOLGA", "D19_T_SALAM")
			await hud.say("SPK_PATROL", "D19_P_SALAM")
		1:
			_suspicion += 1
			await hud.say("SPK_TOLGA", "D19_T_INSURE")
			await hud.say("SPK_PATROL", "D19_P_INSURE")
		3:
			await _show_tezkire()
		_:
			_suspicion += 1
			await hud.say("SPK_BRIG", "D19_C_BROKEN")
			await hud.say("SPK_PATROL", "D19_P_BROKEN")
	# Verdiğimiz cevap ve yelkenin sesi ayrılışta görünür: inanan reis el sallar, kayık döner gider; şüphelenen fenerini güverteye
	# tutup bir süre yanda gelir, sonra bırakır (üç cevapta da aynı biçimde uzaklaşıyordu). Kovalamanın ilk arası da buna bağlı
	_dev_yon = ((patrol.global_position - ship.global_position) * Vector3(1, 0, 1)).normalized()
	captain.look_target = null
	for r: Person in _patrol_rowers:
		r.rig.row_phase = -1.0                  # kendi temposuyla çekerler
	_dev_v = 0.0
	if _suspicion >= 2 and not GameState.autotest:
		_dev_kip = "yan"
		_dev_t = 9.5
		_dev_isik = SpotLight3D.new()
		_dev_isik.light_color = Color("ffb868")
		_dev_isik.light_energy = 7.0
		_dev_isik.spot_range = 16.0
		_dev_isik.spot_angle = 17.0
		_dev_isik.spot_angle_attenuation = 0.7
		_dev_isik.shadow_enabled = false
		_dev_isik.position = Vector3(0, 2.2, -2.8)
		patrol.add_child(_dev_isik)
	else:
		_dev_kip = "git"
		if _suspicion == 0:
			patrol_reis.look_target = null
			patrol_reis.emote("bow" if _tezkire else "wave")
	hud.set_objective(tr("UI_OBJ19_SAIL2"))
	player.free_look = false
	player.frozen = false
	# Sözler halat yeniden elde, gemi yol alırken (15 sn kilitli dinleniyordu)
	var soz := [["SPK_BRIG", "D19_C_PASSED"]]
	if _tezkire:
		# Devriye eğildi ama kaptan da gördü: Venedik gemisinin tercümanının cebinde Sultan'ın kâğıdı
		captain.look_target = player
		soz += [["SPK_BRIG", "D19_C_TEZKIRE"], ["SPK_TOLGA", "D19_T_TEZKIRE_2"], ["SPK_BRIG", "D19_C_TEZKIRE_2"]]
	hud.soz_akisi(soz, {"is": true, "bekle": func() -> bool: return _dev_kip == "yan"})      # kayık yandayken "geçtik" denmez
	var kt := captain.create_tween()      # sözünü söyler, kıçtaki yerine döner
	kt.tween_interval(0.05 if Stage.fast() else 5.0)
	kt.tween_callback(func(): captain.look_target = null)
	kt.tween_property(captain, "position", Vector3(1.1, DECK_Y, 3.8), 0.05 if Stage.fast() else 2.4)
	kt.tween_property(captain, "rotation:y", PI, 0.4)
	if GameState.autotest:
		await hud.soz_bitsin()


## Tuğralı kâğıt fenere tutulur: reis eğilir, kayık yol verir. Şüphe doğmaz; ama tayfa da görür (brig_tezkire:
## oylamada, dönüşte Niko'ya rapor verilirken ve Galata rıhtımında anılır).
func _show_tezkire() -> void:
	_tezkire = true
	GameState.flags["brig_tezkire"] = true
	GameState.pocket_use("tezkire", "brigantine_19")
	player.show_prop("tezkire", 2.6)
	await hud.say("SPK_TOLGA", "D19_T_TEZKIRE")
	patrol_reis.emote("bow")
	await hud.say("SPK_PATROL", "D19_P_TEZKIRE")


func _aegean() -> void:
	phase = "aegean"
	await hud.soz_bitsin()
	captain.look_target = null
	hud.set_objective("")
	_drop_sheet()
	await hud.fade_to(1.0, 1.0)
	walls.queue_free()
	walls = null
	_kapi = null
	patrol.visible = false      # 23 Mayıs'ta yine o devriye kovalar
	await get_tree().process_frame
	_build_sea()
	# Ege, gündüz: açık deniz rüzgârı ve gemi gıcırtısı (gece sur müziği ve gece denizi çalıyordu)
	Audio.music("tender", 1.5)
	Audio.ambience("amb_shore_day")
	Audio.voice_space("outdoor")
	ship.global_position = Vector3(0, 0, 0)
	ship.rotation = Vector3.ZERO
	player.pinned = false
	captain.position = Vector3(0.6, DECK_Y, 2.8)      # devriyede oyuncunun dibine yürümüştü, orada kalıyordu; iskota halatının berisinde (halat yüzünü kesiyordu)
	captain.rotation.y = PI
	_ege_yerlesim()
	# Kaptanın 1.8 m önünde, direğin (z 2.2) görüşü kesmediği yanda: boş denizi 8.8 m öteden anlatıyordu (SAYDIST)
	player.global_position = ship.to_global(Vector3(0.55, DECK_Y + 0.05, 1.0))
	player.face(Vector3(0, 1.0, -200.0))
	for key in ["UI_CH19_DAY_1", "UI_CH19_DAY_2", "UI_CH19_DAY_3"]:
		await hud.card([[tr(key), 26, Color("f2e6c9")]], 1.6)
		hud.clear_card()
	if is_instance_valid(captain):
		player.face(captain.global_position + Vector3(0, 1.6, 0))      # boş denizi anlatan kaptana dönük
	await hud.fade_to(0.0, 1.2)
	# Güverte serbest: sözler gezerken duyulur, ufuk o sırada da çekilir
	player.frozen = false
	hud.say_chain([["SPK_BRIG", "D19_C_EMPTY"], ["SPK_TOLGA", "D19_T_EMPTY"]])
	var uc := UfukCam.new(player, hud, horizon, "siege19")
	uc.kisiler = crew + _tayfa_ek + [captain]
	uc.gemi = ship
	uc.adalar = _adalar
	horizon.global_position = uc.bosluk()      # işaret gerçekten boş duran ufukta (pruvada direk ile tayfanın arkasındaydı)
	hud.set_objective(tr("UI_OBJ19_UFUK"), horizon.global_position)
	cam = uc
	hud.add_child(cam)
	cam.max_dist = 600.0
	cam.cone_deg = 14.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # ufuk kaçmıyor: görev süreyle kapanmaz
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if uc.kapali > 2.0:      # vizör neden açılmıyor: bir kez söylenir, sürerse yinelenir
			uc.kapali = -7.0
			hud._toast(tr("UI_19_UFUK_KAPALI"), Color("ffd98a"), 2.6)
	cam.stop()
	hud.set_objective("")
	while hud.chain_busy():
		await get_tree().process_frame
	if cam.done:      # kare çekilmediyse "bir hiçliği fotoğrafladınız" denmez
		hud.say_chain([["SPK_NIHAT", "D19_N_EMPTY"]])
	await _kaptana_git()
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true


## Ufka bakan sancak yanı boş kalır (karenin ortasında kollarını kavuşturmuş bir tayfa duruyordu): seyir işi olanlar kıçta,
## ötekiler iskele küpeştesinde denize bakar
func _ege_yerlesim() -> void:
	var yer := {crew[0]: Vector3(-0.85, 0, -4.1), crew[1]: Vector3(-1.05, 0, -3.0), crew[2]: Vector3(-1.15, 0, -1.9), crew[3]: Vector3(-1.15, 0, -0.75),
		_tayfa_ek[0]: Vector3(-1.2, 0, 2.6), _tayfa_ek[1]: Vector3(-0.6, 0, -5.1), _tayfa_ek[2]: Vector3(-1.2, 0, 0.55), _tayfa_ek[3]: Vector3(-1.2, 0, 3.4)}
	for p: Person in yer:
		brig_birak(p)
		p.position = (yer[p] as Vector3) + Vector3(0, DECK_Y, 0)
		p.rotation.y = -PI * 0.5
	crew[0].rotation.y = PI
	crew[2].set_activity("arms_folded")
	_tayfa_ek[1].set_activity("crouch")
	_tayfa_ek[1].rotation.y = PI
	_tayfa_ek[0].set_activity("crouch")
	is_kangal(crew[1])


## Boş ufuk hangi yanda aranırsa aransın sayılır; ama karenin ortasına adam, direk ya da ada giriyorsa kare boş ufuk değildir
class UfukCam extends TespitCam:
	var kisiler: Array = []
	var gemi: Node3D
	var adalar: Array = []            # [yer, yarıçap]
	const ACIK := 8.0                 # derece

	func _init(p_player: Player, p_hud: Hud, p_target: Node3D, p_who: String) -> void:
		super(p_player, p_hud, p_target, p_who)

	var kapali := 0.0                 # ufka bakılıyor ama önünde biri ya da bir şey var (sn)

	func _aim() -> int:
		if player == null or not is_instance_valid(gemi):
			return 0
		var f := -player.camera.global_transform.basis.z
		if absf(rad_to_deg(asin(clampf(f.y, -1.0, 1.0)))) > 9.0:
			return 0
		if not acik(Vector2(f.x, f.z)):
			kapali += get_process_delta_time()
			return 0
		kapali = minf(kapali, 0.0)
		_dist = 400.0
		return 2

	func acik(yon: Vector2) -> bool:
		var goz := player.camera.global_position
		var engel: Array = []
		for p in kisiler:
			if is_instance_valid(p):
				engel.append([(p as Node3D).global_position, 0.34, 9.0])
		for z: float in [-2.0, 2.2]:
			engel.append([gemi.to_global(Vector3(0, DECK_Y, z)), 0.12, 7.0])
		for a: Array in adalar:
			engel.append([a[0], float(a[1]), 2.5])
		for e: Array in engel:
			var v := (e[0] as Vector3) - goz
			var d := Vector2(v.x, v.z)
			if absf(rad_to_deg(yon.angle_to(d))) < rad_to_deg(atan2(float(e[1]), maxf(d.length(), 0.2))) + float(e[2]):
				return false
		return true

	## Oyuncunun durduğu yerden en geniş boş ufuk (pruvanın iki yanında 110 derece): işaretin yeri
	func bosluk() -> Vector3:
		var ileri := -gemi.global_basis.z
		var bas := Vector2(ileri.x, ileri.z).normalized()
		var en := 0
		var orta := 60.0
		var n := 0
		for k in 112:
			var aci := -110.0 + k * 2.0
			if k < 111 and acik(bas.rotated(deg_to_rad(aci))):
				n += 1
				continue
			if n > en:
				en = n
				orta = aci - n - 1.0
			n = 0
		var y := bas.rotated(deg_to_rad(orta)) * 400.0
		var g := player.global_position
		return Vector3(g.x + y.x, 2.0, g.z + y.y)


## Oylama kaptanın yanına gidilince başlar (çok oyalanırsa kaptan kendisi çağırır)
func _kaptana_git() -> void:
	hud.set_objective(tr("UI_OBJ19_KAPTAN"), captain, 1.9)
	var t := 0.0
	while t < 70.0 and not GameState.autotest:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var v := captain.global_position + Vector3(0, 1.4, 0) - player.camera.global_position
		var yakin := not hud.chain_busy() and v.length() < 2.6 and (-player.camera.global_basis.z).angle_to(v) < 0.7
		hud.set_prompt(tr("UI_PROMPT_TALK_TO") % tr("SPK_BRIG") if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			break
	hud.set_prompt("")
	hud.set_objective("")


## Şafak ışığı (oylama "şafak" diyor, sahne öğle ışığındaydı)
func _deniz_safagi() -> void:
	for c in sea.get_children():
		if c is WorldEnvironment:
			var e := (c as WorldEnvironment).environment
			var sm := e.sky.sky_material as ProceduralSkyMaterial
			sm.sky_top_color = Color("4a5a8a")
			sm.sky_horizon_color = Color("f0a878")
			e.ambient_light_energy = 0.75
		elif c is DirectionalLight3D:
			(c as DirectionalLight3D).light_color = Color("ffc890")
			(c as DirectionalLight3D).light_energy = 1.1
			(c as DirectionalLight3D).rotation_degrees = Vector3(-12, -28, 0)


var _adalar: Array = []

## Açık deniz: gündüz, adalar, boş ufuk (tespit hedefi).
func _build_sea() -> void:
	sea = Node3D.new()
	add_child(sea)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3a7ac8")
	sm.sky_horizon_color = Color("d8e8f4")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	sea.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_energy = 1.2
	sea.add_child(sun)
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	pm.subdivide_width = 100
	pm.subdivide_depth = 100
	w.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	w.material_override = sh
	sea.add_child(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 5:
		var a := rng.randf_range(0.6, 2.4) * (1.0 if i % 2 == 0 else -1.0)
		var r := rng.randf_range(160.0, 320.0)
		var p := Vector3(sin(a) * r, 0.0, cos(a) * r)
		# Kireçtaşı yarlı, makili ada, kıyısında köpük (dokuz kenarlı düz koniydi)
		var ar := rng.randf_range(26.0, 50.0)
		DON.ada(sea, p, ar, rng.randf_range(12.0, 25.0), 190 + i)
		_adalar.append([p, ar])
	# Geminin ardına takılmış martılar
	load("res://scripts/level/gulls.gd").make(sea, Vector3(4.0, 0, -8.0), 7, 20.0, 13.0, 19)
	horizon = Node3D.new()
	horizon.position = Vector3(0, 2.0, -400.0)
	sea.add_child(horizon)


func _vote_scene() -> void:
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH19_VOTE"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	_deniz_safagi()
	# Kaptan ön direğin önünde, tayfa iki yanında: oyuncu hepsini ve kalkan elleri görür (tayfa arkada kalıyordu, biri direğin içindeydi).
	# On iki kişinin on ikisi de oylamadadır (altısı işine bakıyordu, en çok beş el kalkıyordu); yekedeki elini bırakmaz
	captain.position = Vector3(0.0, DECK_Y, -1.25)
	captain.rotation.y = 0.0
	var hepsi: Array = crew + [_tayfa_ek[0], _tayfa_ek[1], _tayfa_ek[2], _tayfa_ek[3], _tayfa_ek[5]]
	for i in hepsi.size():
		var p: Person = hepsi[i]
		brig_birak(p)
		p.position = [Vector3(-1.12, DECK_Y, -1.0), Vector3(1.12, DECK_Y, -0.9), Vector3(0.75, DECK_Y, -2.35), Vector3(-1.15, DECK_Y, 0.15), Vector3(1.15, DECK_Y, 0.25),
			Vector3(-0.8, DECK_Y, -2.3), Vector3(-0.45, DECK_Y, -3.35), Vector3(0.55, DECK_Y, -3.45), Vector3(-1.2, DECK_Y, 2.35), Vector3(1.2, DECK_Y, 1.9)][i]
		var v := captain.position - p.position
		p.rotation.y = atan2(v.x, v.z)
	# Oylamada konuşan iki tayfa öndekiler (kartta sarıklı kılıklarıyla görünürler)
	crew[3].set_meta("spk", "SPK_SAILOR")
	crew[4].set_meta("spk", "SPK_SAILOR2")
	_sepet_kur()
	player.global_position = ship.to_global(Vector3(0.0, DECK_Y + 0.05, 1.5))
	player.face(captain.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 1.0)
	player.frozen = false      # tartışma sürerken güvertede gezebilir
	var soz := [["SPK_BRIG", "D19_C_VOTE"], ["SPK_SAILOR", "D19_S_FLEE"], ["SPK_SAILOR2", "D19_S_RETURN"]]
	# 20 Nisan (29): "Venedik'e derim" diyen tayfa o gün tahıl gemisindeydi; Cattaneo'nun karakasına bağlıydılar.
	# Tezkireyi gördüyse (brig_tezkire) Tolga'yı kâğıttan tanır: o zaman 20 Nisan'ı anmaz.
	if not _tezkire:
		match Siege.outcome(29):
			"29.1":
				_grain = 1
				soz.append(["SPK_SAILOR", "D19_S_GRAIN_OK"])
			"29.2":
				_grain = -1
				soz.append(["SPK_SAILOR", "D19_S_GRAIN_BAD"])
	# Bölüm 17: 28 Nisan gecesi Haliç'te sudan çekilen Venedikli denizcilerden biri bu tayfada
	_saved_aboard = int(GameState.flags.get("siege_saved", 0)) > 0
	if _saved_aboard:
		soz.append(["SPK_SAILOR2", "D19_S2_SAVED"])
	soz.append(["SPK_BRIG", "D19_C_ASK"])
	if _tezkire:
		soz.append(["SPK_SAILOR", "D19_S_TEZKIRE"])       # tuğralı kâğıdı gören tayfa oyu tartar
	_peksimet_isi()
	await hud.say_chain(soz)
	_peksimet_bitir()
	var c := await hud.choose(["UI_C19_RETURN", "UI_C19_FLEE"], 0.0, 1 if GameState.autotest_variant.ends_with("flee") else 0)
	_vote = c
	# Oy el kaldırarak verilir: önce Tolga ve onunla aynı oyu verenler, karardan önce ötekiler (yanlış kişiler kaldırıyordu)
	player.reach_grab(player.camera.global_position - player.camera.global_basis.z * 0.6 + Vector3(0, 0.3, 0))
	get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else 1.4, false).timeout.connect(player.release_grab)
	# On iki oydan sekizi dönmekten yana (kaptan ve yedi tayfa), ikisi kaçmaktan; biri başını eğer, dümendeki kararı bekler
	var donen := [crew[0], crew[1], crew[2], crew[4], _tayfa_ek[0], _tayfa_ek[1], _tayfa_ek[5]]
	var kacan := [crew[3], _tayfa_ek[2]]
	_el_kaldir(donen + [captain] if c == 0 else kacan)
	_tayfa_ek[3].emote("sigh")
	soz = [["SPK_TOLGA", "D19_T_RETURN" if c == 0 else "D19_T_FLEE"]]
	if _grain == 1:
		soz.append(["SPK_SAILOR", "D19_S_GRAIN_RETURN" if c == 0 else "D19_S_GRAIN_FLEE"])
	elif _grain == -1:
		soz.append(["SPK_BRIG", "D19_C_GRAIN_HALF"])
	if _tezkire:
		if c == 0:
			soz.append(["SPK_SAILOR2", "D19_S2_TEZKIRE_RETURN"])
		else:
			soz.append(["SPK_SAILOR", "D19_S_TEZKIRE_FLEE"])
	await hud.say_chain(soz)
	if c == 1:
		_el_kaldir(donen + [captain])
	else:
		_el_kaldir(kacan)      # tahıl gemisindeki tayfa "o zaman ben de dönerim" dediyse onun eli de dönüşe kalkar
	# Karar: tayfa işinin başına dağılır, oyuncu halatın başına geçince gemi döner
	soz = [["SPK_BRIG", "D19_C_DECIDED"]]
	if c == 1:
		soz.append(["SPK_TOLGA", "D19_T_ASHAMED"])
	hud.say_chain(soz)
	phase = "oy_bitti"
	get_tree().create_timer(0.1 if GameState.autotest else 2.6, false).timeout.connect(_tayfa_isbasi)
	await _halati_al("UI_OBJ19_DON")
	await _gemi_don()
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true
	_drop_sheet()


## "Tayfa, yelkenleri çevirin. Şehre": halat Tolga'nın elinde, gemi döner, ufuk ve güneş yer değiştirir, yelken öbür yana geçer (halatı
## alınca hiçbir şey olmadan ekran kararıyordu). Çırpınan yelken dönüşü geciktirir
func _gemi_don() -> void:
	phase = "donuyor"
	player.pinned = true
	_trim = 0.0
	_wind = 0.0
	_off_t = 0.0
	_slow_t = 0.0
	_take_sheet()
	hud.set_objective(tr("UI_OBJ19_SHEET"))
	Audio.sfx("wood_creak", -4.0, 0.8)
	Audio.sfx("cloth", -4.0, 0.8)
	var y0 := ship.rotation.y
	_donus = 0.0
	var ses := false
	while _donus < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		_donus = minf(1.0, _donus + dt / (0.4 if GameState.autotest else 8.0) * (0.4 if _slow_t > 0.0 else 1.0))
		var k := smoothstep(0.0, 1.0, _donus)
		var y := y0 + PI * 0.86 * k
		player.rotation.y += y - ship.rotation.y
		ship.rotation.y = y
		ship.rotation.z = sin(_t * 0.8) * 0.03 + 0.1 * sin(k * PI)
		ship.global_position -= ship.global_basis.z * Vector3(1, 0, 1) * 1.6 * dt
		for i in 2:      # ön yelken önce geçer, kıç yelken ardından
			var g := lerpf(1.0, -1.0, smoothstep(0.38 + i * 0.12, 0.56 + i * 0.12, k))
			_yelkenler[i].get_node("Bez").scale.x = g if absf(g) > 0.04 else 0.04 * (1.0 if g >= 0.0 else -1.0)
		if k > 0.45 and not ses:
			ses = true
			Audio.sfx("cloth", 0.0, 0.7)
			player.shake(0.12)
	hud.set_objective("")
	await get_tree().create_timer(0.05 if Stage.fast() else 1.2, false).timeout


# ---------------------------------------------------------------- oylama beklerken: peksimet

const PEK := ["pek0", "pek1", "pek2"]

func _sepet_kur() -> void:
	_sepet = Mutfak.esya(ship, "esya_sepet", Vector3(-0.28, DECK_Y + 0.01, 1.78), Vector3(0.4, 0.22, 0.4), 20.0)
	if _sepet == null:
		return
	var b := Mutfak.Boya.new()
	for i in 5:
		Mutfak.somun(b, Vector3(cos(i * 1.4) * 0.09, 0.13 + 0.012 * i, sin(i * 1.4) * 0.09), i * 0.7, 0.5)
	b.kur(_sepet)


var _sepet: Node3D

## Yarım dakikalık tartışma işsiz dinlenmesin: Tolga iki yandaki üç tayfaya peksimet verir. Bitmese de oylama başlar
func _peksimet_isi() -> void:
	if GameState.autotest:
		return
	_pek = 0
	var kim := [crew[1], crew[0], _tayfa_ek[5]]
	for i in 3:
		(Props.interactable(kim[i], PEK[i], Vector3(0.75, 1.7, 0.75), Vector3(0, 0.95, 0))).set_meta("kim", kim[i])
	hud.set_objective(tr("UI_OBJ19_PEKSIMET") % 0, hud.spot(PEK))


func _peksimet_ver(id: String) -> void:
	for p: Person in [crew[0], crew[1], _tayfa_ek[5]]:
		var g := p.get_node_or_null("Interact_" + id)
		if g == null:
			continue
		g.queue_free()
		_pek += 1
		var m := Node3D.new()
		var b := Mutfak.Boya.new()
		Mutfak.somun(b, Vector3(0, -0.02, 0), 0.4, 0.5)
		b.kur(m)
		hud.set_prompt("")
		if _pek < 3:
			hud.set_objective(tr("UI_OBJ19_PEKSIMET") % _pek, hud.spot(PEK))
		else:
			hud.set_objective("")
		await Handover.pass_to(self, player, p, m)
		if is_instance_valid(p) and phase == "aegean":
			p.emote("nod")
		return


func _peksimet_bitir() -> void:
	_pek = -1
	hud.set_prompt("")
	hud.set_objective("")
	for p: Person in [crew[0], crew[1], _tayfa_ek[5]]:
		for id: String in PEK:
			var g := p.get_node_or_null("Interact_" + id)
			if g:
				g.queue_free()
		Handover.release(p)      # el kaldıracak: ekmeği ağzına attı


func _el_kaldir(l: Array) -> void:
	for p: Person in l:
		var sn := randf_range(0.05, 0.5)
		get_tree().create_timer(sn, false).timeout.connect(func():
			if is_instance_valid(p):
				p.reach_to(p.global_transform * Vector3(-0.22, 2.35, 0.2), 0.05 if Stage.fast() else 2.8))


## Karardan sonra herkes işinin başına yürür: yekedeki yerinde, iskota ve kandilisa tutulur, ötekiler küpeşteye çekilir
func _tayfa_isbasi() -> void:
	if not is_inside_tree() or not phase in ["oy_bitti", "donuyor"]:
		return
	var is_yeri := [[crew[0], Vector3(-0.8, DECK_Y, -4.2), Callable()], [crew[1], Vector3(1.1, DECK_Y, -3.2), Callable()],
		[crew[2], Vector3(-0.6, DECK_Y, -1.55), is_kandilisa.bind(ship, crew[2], -1.0)], [crew[3], Vector3(0.6, DECK_Y, -1.55), is_kandilisa.bind(ship, crew[3], 1.0)],
		[crew[4], Vector3(1.15, DECK_Y, -0.4), Callable()], [_tayfa_ek[5], Vector3(1.2, DECK_Y, 2.1), is_iskota.bind(ship, _tayfa_ek[5])],
		[_tayfa_ek[0], Vector3(-1.15, DECK_Y, -2.7), Callable()], [_tayfa_ek[3], Vector3(-1.15, DECK_Y, 3.1), Callable()]]
	for q: Array in is_yeri:
		var c: Person = q[0]
		var to: Vector3 = q[1]
		var tw := c.create_tween()
		var v := to - c.position
		c.rotation.y = atan2(v.x, v.z)
		tw.tween_property(c, "position", to, maxf(v.length() / 1.6, 0.05))
		if (q[2] as Callable).is_valid():
			tw.tween_callback(q[2])
		else:
			tw.tween_property(c, "rotation:y", PI * 0.5 if to.x > 0.0 else -PI * 0.5, 0.4)
	var kt := captain.create_tween()
	captain.rotation.y = 0.3
	kt.tween_property(captain, "position", Vector3(0.75, DECK_Y, 0.9), 1.4)
	kt.tween_property(captain, "position", Vector3(0.62, DECK_Y, 3.1), 1.4)
	kt.tween_property(captain, "position", Vector3(1.1, DECK_Y, 3.8), 0.6)
	kt.tween_property(captain, "rotation:y", PI, 0.5)


func _return() -> void:
	await hud.fade_to(1.0, 1.0)
	sea.queue_free()
	sea = null
	await get_tree().process_frame
	await GameState.kurulum_perdesi_bekle(scene_file_path, "donus")      # siyah kararma altında: sur ve liman yeniden kurulur
	walls = SeaWalls.new()
	walls.bolum = "19"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	Audio.music("walls_night", 1.5)
	Audio.ambience("amb_sea_night")
	preload("res://scripts/level/night.gd").dawn(walls)      # 19o'da aynı dönüş şafakta kovalanıyor
	DON.isik_gucu(0.3)
	_kapi_kur()
	# Zincire dönüş: Haliç'in ağzına dışarıdan gelinir, geceki devriye bu kez kovalar
	if is_instance_valid(_sepet):
		_sepet.queue_free()
	for y in _yelkenler:
		(y.get_node("Bez") as Node3D).scale.x = 1.0
	for c in walls.get_children():      # 23 Mayıs: dolunay yeni geçti, şafakta gökte
		if c is SkyBody:
			(c as SkyBody).visible = true
	_ok_siperi()
	_kacis_yerlesim()
	_okcu.equip("bow")
	_okcu_n = Nisanci.tak(_okcu, player, {"silah": "yay", "pay": 0.0, "yurur": false, "menzil": 90.0})
	_okcu_n.connect("dustu", _ok_dustu)
	for r: Person in _patrol_rowers:
		r.rig.row_phase = -1.0
	_kovala_kur()
	await GameState.kurulum_perdesi_kapat()
	await hud.card([[tr("UI_CH19_BACK2"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	while true:
		_take_sheet()
		hud.set_objective(tr("UI_OBJ19_KAC"))
		player.frozen = false
		await hud.fade_to(0.0, 1.0)
		_ok_dongusu()
		while _d > ZINCIR_D - 13.0 and not _yakalandi:
			await get_tree().process_frame
		if not _yakalandi:
			break
		await _yetisti()
	await _zincir_kapandi()
	player.frozen = true
	await _rihtim()
	_outcome = "19.1" if _vote == 0 else "19.2"
	GameState.flags["brig_vote"] = _vote
	Siege.record(19, _photo, "SIEGE_NOTE_19_%s" % _outcome.split(".")[1])


## Kovalamacanın başı. Ara, geceki yoklamadaki şüpheye bağlı; yetişildikten sonra her denemede biraz açık başlar
func _kovala_kur() -> void:
	phase = "donus"
	_yakalandi = false
	_d = _total - 6.0
	_v = HIZ
	_slow_t = 0.0
	_off_t = 0.0
	_luffs = 0
	_trim = 0.0
	_wind = 0.0
	_wind_to = 0.0
	_wind_t = 1.5
	_place_ship(_d)
	player.pinned = true
	_seat()
	patrol.visible = true
	_dev_kip = ""
	var geri := (ship.global_basis.z * Vector3(1, 0, 1)).normalized()
	patrol.global_position = ship.global_position + geri * (34.0 - 2.0 * _suspicion + 5.0 * _deneme) + Vector3(0, 0, 6.0)
	patrol.rotation.y = ship.rotation.y
	player.face(ship.to_global(Vector3(0, 3.0, -30.0)))


## Kaçışta herkesin işi var: yeke, iskota ve iki kişi kandilisada; ötekiler kıça bakar, ok gelince eğilir (ok yağarken kimse
## dönüp bakmıyordu), başta iki göz
func _kacis_yerlesim() -> void:
	is_yeke(ship, _tayfa_ek[4])
	is_iskota(ship, _tayfa_ek[5])
	is_kandilisa(ship, crew[3], 1.0)
	is_kandilisa(ship, crew[2], -1.0)
	captain.position = Vector3(1.05, DECK_Y, 3.7)
	captain.rotation.y = 0.15
	captain.look_target = null
	var yer := {crew[0]: [Vector3(-0.8, 0, -4.2), PI], crew[1]: [Vector3(1.15, 0, -3.3), 0.1], crew[4]: [Vector3(1.2, 0, -0.35), 0.0],
		_tayfa_ek[0]: [Vector3(-1.15, 0, -3.0), 0.0], _tayfa_ek[1]: [Vector3(0.45, 0, -5.0), PI], _tayfa_ek[2]: [Vector3(-1.2, 0, 2.2), 0.1], _tayfa_ek[3]: [Vector3(-1.15, 0, 3.3), 0.0]}
	for p: Person in yer:
		brig_birak(p)
		p.position = (yer[p][0] as Vector3) + Vector3(0, DECK_Y, 0)
		p.rotation.y = yer[p][1]
		DostTepki.tak(p, player, {"izle": false})
	for p: Person in [_tayfa_ek[4], _tayfa_ek[5], crew[3], crew[2]]:
		DostTepki.tak(p, player, {"is": true})
	DostTepki.tak(captain, player, {"izle": false})


## Okun saplandığı görünen tahta: kıç aynası, kıçın iki bordası, güverte (kutuların ağı gizli, siper boyunda)
func _ok_siperi() -> void:
	for q: Array in [[Vector3(1.7, 1.3, 0.1), Vector3(0, 1.55, 5.62), 0.0], [Vector3(0.1, 0.72, 3.1), Vector3(1.42, 1.5, 4.0), -13.0], [Vector3(0.1, 0.72, 3.1), Vector3(-1.42, 1.5, 4.0), 13.0],
			[Vector3(1.35, 0.06, 4.2), Vector3(0.7, DECK_Y - 0.02, 2.4), 0.0], [Vector3(1.35, 0.06, 4.2), Vector3(-0.7, DECK_Y - 0.02, 2.4), 0.0]]:
		Mutfak.kati(ship, q[0], q[1], q[2])


## Saplanan ok geminin tahtasında kalır (gemi yürüyüp gidiyor, ok arkada suyun üstünde asılı duruyordu)
func _ok_dustu(p: Vector3) -> void:
	await get_tree().process_frame
	for e in Nisanci._sapli:
		if is_instance_valid(e) and is_instance_valid(e.model) and not ship.is_ancestor_of(e.model) and (e.model as Node3D).global_position.distance_to(p) < 1.4:
			(e.model as Node3D).reparent(ship)
	if p.y > 0.6 and p.distance_to(player.global_position) < 5.0:
		player.shake(0.12)
	elif p.y < 0.4:
		DON.su_sutunu(self, Vector3(p.x, 0.0, p.z), 0.7)


## Devriye borda bordaya geldi: reis kancayı kıça atar, ekran kararır; kovalama bir öncekinden biraz açık başlar
func _yetisti() -> void:
	_deneme += 1
	hud.set_chase("", 0.0)
	hud.set_objective("")
	_okcu_n.call("dur")
	player.frozen = true
	_drop_sheet()
	Stage.oyuncu_don(player, patrol_reis.global_position + Vector3(0, 1.3, 0), 0.6)
	patrol_reis.look_target = ship
	await Olay.kanca_at(self, patrol_reis, ship.to_global(Vector3(0.75, 2.2, 5.1)), 0.5, 1.6)
	Audio.sfx("land_thud", -2.0, 0.7)
	player.shake(0.4)
	await hud.fade_to(1.0, 0.7)
	await hud.card([[tr("UI_CH19_YETISTI"), 26, Color("f2e6c9")]], 2.4)
	hud.clear_card()
	patrol_reis.look_target = null
	_okcu_n.call("surdur")
	_kovala_kur()


## Zincirin inip kalkan parçasındaki (SeaWalls yereli z 26-60) kütüklerin su yüzündeki yerleri (dünya)
static func zincir_yerleri(walls: SeaWalls) -> Array:
	var l: Array = []
	var a: Vector3 = World1453.LANDMARKS["chain_s"]
	var b: Vector3 = World1453.LANDMARKS["chain_n"]
	var yer := World1453.region("horn_chain").affine_inverse()
	var n := int(a.distance_to(b) / 6.0)
	for k in n:
		var p := yer * a.lerp(b, (k + 0.5) / n)
		if p.z > 26.0 and p.z < 60.0:
			l.append(walls.to_global(Vector3(p.x, 0.0, p.z)))
	return l


## Baklalar babadan boşanır ya da toplanır: demir gürültüsü, her kütüğün yerinde kalkan su ve halka
static func zincir_yurur(host: Node3D, yer: Array) -> void:
	Audio.sfx("wood_creak", -4.0, 0.55)
	for i in yer.size():
		var p: Vector3 = yer[i]
		Audio.sfx("kick_metal", -7.0, randf_range(0.42, 0.6))
		if i % 2 == 0:
			Audio.sfx("splash", -9.0, randf_range(0.7, 0.9))
		DON.su_sutunu(host, p, 1.7)
		Vfx.water_ring(host, p, 0.02, 0.8, 5.0, 2.4, 0.7)
		await host.get_tree().create_timer(0.02 if Stage.fast() else 0.2, false).timeout
		if not is_instance_valid(host) or not host.is_inside_tree():
			return


## Zincir gerildi: bir an sudan çıkar (host'un _kapi_gergin'i), baklalardan su boşalır
static func zincir_gerilir(host: Node3D, yer: Array) -> void:
	Audio.sfx("kick_metal", -1.0, 0.4)
	Audio.sfx("wood_creak", -2.0, 0.7)
	var tw := host.create_tween()
	tw.tween_property(host, "_kapi_gergin", 0.75, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.5)
	tw.tween_property(host, "_kapi_gergin", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	var boyu := Vector3(0, 0, 1)
	if yer.size() > 1:
		boyu = ((yer[1] as Vector3) - (yer[0] as Vector3)).normalized()
	for p: Vector3 in yer:
		for k: float in [-1.6, 0.2, 1.9]:
			DON.su_savur(host, p + boyu * k + Vector3(0, 0.95, 0), p + boyu * (k + 0.3) + Vector3(-0.35, 0.0, 0), 0.55)
		Vfx.water_ring(host, p, 0.02, 0.6, 3.6, 1.8, 0.6)


## Zincir gemi geçince arkasından kalkar, devriye önünde kalır. Kaçışın bittiği yer görünsün: bakış kıça döner, tayfa sevinir
## (oyuncunun yüzü pruvadaydı, 2,6 sn sonra ekran kararıyordu)
func _zincir_kapandi() -> void:
	phase = "kapandi"
	var yer := zincir_yerleri(walls)
	zincir_yurur(self, yer)
	hud.set_chase("", 0.0)
	_okcu_n.call("dur")
	_drop_sheet()
	var orta := Vector3(104.0, 1.2, 43.0)
	hud.set_objective(tr("UI_OBJ19_KAPANDI"), orta, 0.6)
	Audio.sfx("kick_metal", -4.0, 0.5)
	Audio.sfx("wood_creak", -2.0, 0.6)
	Stage.oyuncu_don(player, orta + Vector3(-6, 1.0, 0), 1.3)
	for p: Person in [crew[1], crew[4], _tayfa_ek[0], _tayfa_ek[2], _tayfa_ek[3], captain]:
		var d := p.get_node_or_null("DostTepki")
		if d:
			d.queue_free()
		p.set_activity("")
	await get_tree().create_timer(0.1 if Stage.fast() else 1.9, false).timeout
	zincir_gerilir(self, yer)
	Audio.sfx("war_cry", -15.0, 1.08)
	patrol_reis.emote("facepalm")
	for p: Person in [captain, crew[1], crew[4], _tayfa_ek[2], _tayfa_ek[3]]:
		p.emote("cheer")
	await get_tree().create_timer(0.1 if Stage.fast() else 3.4, false).timeout
	hud.set_objective("")


## Rıhtım: gemi yanaşırken halat Niko'ya atılır, o çeker; rapor o sırada verilir (kapanış yaklaşık bir dakika donuktu)
func _rihtim() -> void:
	await hud.fade_to(1.0, 0.7)
	phase = "rihtim"
	patrol.visible = false
	# Rıhtım x −5…20: gemi x 1'deki babanın önüne yanaşır, Niko babanın yanında (kulenin öbür yanında, suyun üstünde boşlukta
	# duruyordu). Orada bağlı duran kayık (x 7) babalardan birine, x 17,6'ya çekilir: geminin kıçı ona girmesin
	for c in walls.get_children():
		if c is Node3D and (c as Node3D).position.distance_to(Vector3(7.0, SeaWalls.WATER_Y, 2.6)) < 0.3:
			(c as Node3D).position = Vector3(17.6, SeaWalls.WATER_Y, 2.8)
	_yanas_z = 6.6
	ship.global_position = Vector3(RIHTIM_X, 0, _yanas_z)
	ship.rotation = Vector3(0, PI * 0.5, 0)
	walls.niko.position = Vector3(1.95, SeaWalls.QUAY_Y, -0.8)
	walls.niko.look_target = player
	var ky := ship.to_local(walls.niko.global_position)      # Niko'nun olduğu borda
	var bs := signf(ky.x)
	player.pinned = false
	player.global_position = ship.to_global(Vector3(0.0, DECK_Y + 0.05, 0.0))
	player.face(walls.niko.global_position + Vector3(0, 1.5, 0))
	# Halatın başı oyuncunun: 1,2 m çevresi boş (bir tayfa kangalın üstünde, kaptan başka birinin içinde duruyordu). Yelkeni iki kişi
	# indirir, yekedeki ve iskotadaki yerinde, ötekiler rıhtıma bakar
	for p: Person in crew + _tayfa_ek + [captain]:
		var dt := p.get_node_or_null("DostTepki")
		if dt:
			dt.queue_free()
	var yer := {captain: Vector3(bs * 0.95, 0, -2.8), crew[0]: Vector3(bs * 0.55, 0, -4.7), crew[1]: Vector3(-bs * 1.1, 0, -3.3), crew[4]: Vector3(-bs * 1.2, 0, 1.2),
		_tayfa_ek[0]: Vector3(-bs * 0.5, 0, -5.0), _tayfa_ek[1]: Vector3(-bs * 1.15, 0, -0.9), _tayfa_ek[2]: Vector3(-bs * 1.2, 0, 2.3), _tayfa_ek[3]: Vector3(-bs * 1.2, 0, 3.3)}
	for p: Person in yer:
		brig_birak(p)
		p.position = (yer[p] as Vector3) + Vector3(0, DECK_Y, 0)
		p.look_target = walls.niko
	is_kandilisa(ship, crew[2], -1.0)
	is_kandilisa(ship, crew[3], 1.0)
	for i in 2:      # yelkenler iner: boşalmış, serenleri alçakta
		_yelkenler[i].position.y -= 1.1
		(_yelkenler[i].get_node("Bez") as Node3D).scale.x = 0.35
	var hy := Vector3(bs * 1.3, DECK_Y + 0.6, 0.9)
	Props.interactable(ship, "bagla", Vector3(0.8, 1.2, 0.9), hy)
	var kangal := Node3D.new()
	ship.add_child(kangal)
	Stage.rope_coil(kangal, Vector3(bs * 1.15, DECK_Y + 0.02, 0.9), 0.24, 4.0, 0.024)
	await hud.fade_to(0.0, 0.8)
	player.frozen = false
	var soz := [["SPK_NIKO", "D19_NK_01"], ["SPK_BRIG", "D19_C_REPORT"]]
	if _tezkire:
		soz += [["SPK_BRIG", "D19_C_REPORT_TEZKIRE"], ["SPK_NIKO", "D19_NK_TEZKIRE"]]
	soz += [["SPK_NIKO", "D19_NK_02"], ["SPK_NIHAT", "D19_N_END_TEZKIRE" if _tezkire else "D19_N_END"]]
	# Takvim geri sarılır (20 Mayıs'taki Bizans sayfası 7 Mayıs'ta açılır). Osmanlı tarafında bu satır UI_RECAP_19O_NEXT'te;
	# Bizans tarafında Siege.recap boş döner, o yüzden burada söylenir.
	if Siege.side() == "B":
		soz.append(["SPK_NIHAT", "D19_N_BACK_B"])
	hud.say_chain(soz)
	hud.set_objective(tr("UI_OBJ19_BAGLA"), hud.spot("bagla"))
	var t := 0.0
	while not _bagli and not GameState.autotest and t < 40.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	_bagli = true
	hud.set_prompt("")
	hud.set_objective("")
	kangal.queue_free()
	player.reach_grab(player.camera.global_position - player.camera.global_basis.z * 0.55)
	get_tree().create_timer(0.35, false).timeout.connect(player.release_grab)
	Audio.sfx("whoosh_fly", -8.0, 0.8)
	var ip := Stage.rope(self, ship.to_global(hy), ship.to_global(hy) + Vector3(0, 0.1, 0), 0.0, 0.024)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var a := ship.to_global(hy)
		var b := a.lerp(walls.niko.global_position + Vector3(0.0, 1.15, 0.4), k) + Vector3(0, sin(k * PI) * 1.3, 0)
		Stage.rope_to(ip, Stage.sag_points(a, b, 0.25, 8)), 0.0, 1.0, 0.05 if Stage.fast() else 0.8)
	await tw.finished
	var el := Node3D.new()      # Niko'nun iki elindeki ip
	add_child(el)
	el.global_position = walls.niko.global_position + Vector3(0.0, 1.12, 0.36)
	Stage.grip_hold(walls.niko, el, [Vector3(-0.13, 0.02, 0.02), Vector3(0.13, -0.02, -0.02)], -1.0, -0.1, {"r": 0.026})
	# Niko çeker, gemi rıhtıma yanaşır; borda taşa değer (3,2 m açıkta çarpma sesi geliyordu), ip babaya sarılır
	var z0 := ship.global_position.z
	tw = create_tween()
	tw.tween_method(func(k: float):
		ship.global_position.z = lerpf(z0, 2.2, k)
		if not player.pinned:
			player.global_position.z += lerpf(z0, 2.2, k) - _yanas_z
		_yanas_z = lerpf(z0, 2.2, k)
		Stage.rope_to(ip, Stage.sag_points(ship.to_global(hy), el.global_position, 0.18 * (1.0 - k) + 0.05, 8)), 0.0, 1.0, 0.05 if Stage.fast() else 4.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		Audio.sfx("land_thud", -6.0, 0.7)
		player.shake(0.12)
		Stage.grip_release(walls.niko)
		walls.niko.reach_to(Vector3(1.05, SeaWalls.QUAY_Y + 0.5, -0.35), 0.05 if Stage.fast() else 1.0)
		Stage.rope_wrap(self, Vector3(1.0, 0, -0.35), 0.215, SeaWalls.QUAY_Y + 0.34, SeaWalls.QUAY_Y + 0.48, 2.5)
		Stage.rope_to(ip, Stage.sag_points(ship.to_global(hy), Vector3(1.0, SeaWalls.QUAY_Y + 0.42, -0.14), 0.06, 8))
		el.queue_free())
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true


var _yanas_z := 6.6


## Kovalayan kayığın okçusu görünür, nişan alır, atar. Ok geminin vardığında olacağı yere gider (eski yerine atılıyordu, hepsi kıçın
## gerisinde suya düşüyordu): ara açıkken suya, yaklaştıkça kıç aynasına, küpeşteye, güverteye saplanır
const OK_YER := [Vector3(0.4, 1.75, 5.6), Vector3(-0.35, 1.5, 5.6), Vector3(1.4, 1.62, 3.4), Vector3(-1.4, 1.62, 4.4), Vector3(0.45, 1.0, 3.3), Vector3(-0.25, 1.0, 1.75), Vector3(0.5, 1.0, 1.1)]

func _ok_dongusu() -> void:
	var tur := _deneme
	while is_inside_tree() and phase == "donus" and not _yakalandi and tur == _deneme:
		await get_tree().create_timer(clampf(_ara / 9.0, 1.7, 4.5), false).timeout
		if not is_inside_tree() or phase != "donus" or _yakalandi or tur != _deneme or _d < ZINCIR_D - 6.0:
			return
		var y := Vector3(randf_range(1.8, 3.2) * (1.0 if randf() < 0.5 else -1.0), -1.0, randf_range(2.0, 9.0))      # bordanın yanında suya
		if _ara < 29.0:
			y = OK_YER[randi() % (4 if _ara > 20.0 else OK_YER.size())]
		var p := ship.to_global(y)
		p -= (ship.global_basis.z * Vector3(1, 0, 1)).normalized() * _v * float(_okcu_n.call("varis_sn", p))
		_okcu_n.call("at_simdi", p)


func _kovala(dt: float) -> void:
	# Yelken doluyken ara gözle açılır, çırpınınca kapanır (kayık her durumda daha hızlıydı, sonra gemiyle aynı hıza geçip orada
	# kalıyordu: ne iyi tutan arayı açıyor ne bırakan yakalanıyordu). Zincirin önünde durur
	var geri := (ship.global_basis.z * Vector3(1, 0, 1)).normalized()
	var arka := ship.global_position + geri * 8.0 + geri.cross(Vector3.UP) * 3.2
	var hiz := 3.9 if _slow_t > 0.0 else 3.3
	if ship.global_position.x > 92.0 and patrol.global_position.x > 88.0:
		hiz = 0.0
		for r: Person in _patrol_rowers:
			r.rig.row_phase = Rig.ROW_REST
	_kayik_yuru(patrol, arka, hiz, dt)
	_ara = patrol.global_position.distance_to(ship.global_position)
	if phase == "donus":
		hud.set_chase(tr("UI_CH19_ARA") % int(_ara), clampf(1.0 - (_ara - YANAS) / 26.0, 0.0, 1.0))
		if _ara < YANAS and not GameState.autotest:
			_yakalandi = true


func _process(delta: float) -> void:
	_t += delta
	if ship == null:
		return
	if _kapi:
		var acik := _d > ZINCIR_D - 24.0 and _d < ZINCIR_D + 12.0 and phase != "intro"
		if phase in ["donus", "kapandi"]:
			acik = _d < ZINCIR_D + 24.0 and phase == "donus"
		_kapi.position.y = move_toward(_kapi.position.y, _kapi_y + _kapi_gergin - (3.6 if acik else 0.0), delta * 2.4)
	match phase:
		"intro", "sail", "sail2", "patrol", "donus", "kapandi":
			_slow_t = maxf(0.0, _slow_t - delta)
			var hv := (7.0 if GameState.autotest else HIZ) * (0.45 if _slow_t > 0.0 else 1.0)
			if phase == "intro":      # zincire dek akıntıyla süzülür, halat tutulmadan geçmez
				hv = 0.75 if _d < ZINCIR_D - 13.0 and not hud.is_faded() else 0.0
			elif phase == "patrol" or _yakalandi:
				hv = 0.0
			elif phase == "kapandi":
				hv = 1.3 if _d > 7.0 else 0.0
			_v = move_toward(_v, hv, delta * (2.6 if not GameState.autotest else 9.0))
			_d = clampf(_d + _v * delta * (-1.0 if phase in ["donus", "kapandi"] else 1.0), 0.0, _total)
			_place_ship(_d)
			_seat()
			if phase in ["intro", "sail"]:
				_devriye(delta)
			elif phase in ["donus", "kapandi"]:
				if not _yakalandi:
					_kovala(delta)
			elif phase == "sail2":
				_devriye_ayril(delta)
			_sheet_step(delta)
		"donuyor":
			_slow_t = maxf(0.0, _slow_t - delta)
			ship.global_position.y = sin(_t * 1.1) * 0.08
			_seat()
			_sheet_step(delta)
		"rihtim":
			ship.global_position.y = sin(_t * 1.1) * 0.05
		"aegean", "oy_bitti":
			ship.global_position.y = sin(_t * 1.1) * 0.08
			ship.rotation.z = sin(_t * 0.8) * 0.03
	if is_instance_valid(_ip):
		var el := BABA
		_volta.visible = not is_instance_valid(_sheet_rope)
		if is_instance_valid(_sheet_rope):
			el = ship.to_local(_sheet_rope.global_position)
		Stage.rope_to(_ip, Stage.sag_points(el, ISKOTA, 0.02 if is_instance_valid(_sheet_rope) else 0.1, 6))


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(19, _outcome)
	await Siege.show_page(hud, 19)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(19)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW19_TITLE")
	c.nodes = [
		{"id": "out", "key": "FLOW19_OUT", "pos": Vector2(0.5, 0.12)},
		{"id": "empty", "key": "FLOW19_EMPTY", "pos": Vector2(0.5, 0.3)},
		{"id": "19.1", "key": "FLOW_19_1", "pos": Vector2(0.3, 0.5), "outcome": true},
		{"id": "19.2", "key": "FLOW_19_2", "pos": Vector2(0.7, 0.5), "outcome": true},
	]
	c.edges = [["out", "empty"], ["empty", "19.1"], ["empty", "19.2"]]
	for k in ["out", "empty", _outcome]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH19_STATS") % [_suspicion, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Kaza rotasından dönüş (siege_captive_18): kaptan Tolga'yı Türklerin köprüsünden tanır
var _captive_back := false

# ---------------------------------------------------------------- yelken halatı (v0.99.95)
# Zincirden kaçış eskiden seyirdi: gemi kendi gidiyor, oyuncu güvertede bekliyordu. Artık Tolga yelkenin halatını tutar;
# rüzgâr döndükçe A/D ile salar ya da çeker. Yelken çırpınırsa ses çıkar: gemi yavaşlar, kaptan fısıldar; devriyeden
# önce iki kez çırpınan yelken devriyenin şüphesini artırır (_suspicion).
var sheet_meter: BalanceMeter
var _sheet_rope: Node3D
var _wind := 0.0
var _wind_to := 0.0
var _wind_t := 0.0
var _trim := 0.0
var _off_t := 0.0
var _luffs := 0
var _luff_pre := 0
var _slow_t := 0.0


func _take_sheet() -> void:
	_sheet_rope = Node3D.new()
	_sheet_rope.set_meta("transient", true)
	player.camera.add_child(_sheet_rope)
	# Eldeki kısa parça; gerisi _ip: elden ön yelkenin alt köşesine (kameraya yapışık 1,8 m'lik düz çubuktu)
	Props.cyl(_sheet_rope, 0.016, 0.5, Vector3(0, -0.02, 0), Color("c8b48a"), Vector3.ZERO, 6)
	Props.strip_outlines(_sheet_rope)
	_sheet_rope.position = Vector3(-0.2, -0.42, -0.5)
	_sheet_rope.rotation_degrees = Vector3(-38, 0, 15)
	player.free_hold = Vector3(-0.2, -0.42, -0.5)
	if EsyaModel.k38_el(_sheet_rope, "halat_duz") != null:      # G38: bükümlü kendir, yumruğun içinden geçer
		player.sol_tut(_sheet_rope.position, _sheet_rope.basis.y)
	Audio.sfx("cloth", -10.0, 0.9)
	sheet_meter = BalanceMeter.new()
	sheet_meter.label_text = tr("UI_CH19_SAIL")
	sheet_meter.show_keys = true
	hud.add_child(sheet_meter)
	sheet_meter.place_bottom(220.0)          # güvertedeki tayfanın yüz hizasının altında (ortada yüzleri örtüyordu)


func _drop_sheet() -> void:
	if is_instance_valid(_sheet_rope):
		_sheet_rope.queue_free()
	_sheet_rope = null
	if is_instance_valid(sheet_meter):
		sheet_meter.queue_free()
	sheet_meter = null
	player.free_hold = Vector3.INF


func _sheet_step(dt: float) -> void:
	if sheet_meter == null:
		return
	sheet_meter.visible = not player.frozen
	# Eldeki parça yelkenin köşesine doğru gerilir
	if is_instance_valid(_sheet_rope):
		var u := (ship.to_global(ISKOTA) - _sheet_rope.global_position).normalized()
		var yz := u.cross(player.camera.global_basis.x)
		if yz.length() > 0.05:
			yz = yz.normalized()
			_sheet_rope.global_basis = Basis(u.cross(yz).normalized() * -1.0, u, yz * -1.0).orthonormalized()
	if player.frozen or get_tree().paused:
		return
	_wind_t -= dt
	if _wind_t <= 0.0:
		_wind_t = randf_range(2.0, 4.0)
		_wind_to = randf_range(-0.9, 0.9)
		if phase == "donus":      # şafak rüzgârı serttir: halatı bırakan kaçamaz
			_wind_to = randf_range(0.45, 0.95) * (1.0 if randf() < 0.5 else -1.0)
	_wind = move_toward(_wind, _wind_to, dt * (0.42 if phase == "donus" else 0.35))
	if GameState.autotest:
		_trim = _wind
	else:
		_trim = clampf(_trim + Input.get_axis("move_left", "move_right") * dt * 0.9, -1.0, 1.0)
	var err := _trim - _wind
	sheet_meter.value = clampf(err, -1.0, 1.0)
	if is_instance_valid(_sheet_rope):
		_sheet_rope.position = Vector3(-0.2 - _trim * 0.05, -0.42 - _trim * 0.05, -0.5 + _trim * 0.08)     # çekince el geri gelir, salınca gider
		if _sheet_rope.has_node("GModel"):
			player.sol_tut(_sheet_rope.position, _sheet_rope.basis.y)
		else:
			player.free_hold = _sheet_rope.position
	# Boşa düşen yelken gözle görülür çırpınır
	if is_instance_valid(_yelken):
		var cr := smoothstep(0.35, 0.8, absf(err)) + (0.8 if _slow_t > 0.0 else 0.0)
		_yelken.rotation.z = sin(_t * 17.0) * 0.022 * cr
		_yelken.position.x = sin(_t * 23.0) * 0.05 * cr
	if absf(err) > 0.55:
		_off_t += dt
	else:
		_off_t = maxf(0.0, _off_t - dt * 2.0)
	if _off_t > 1.2:
		_luff()


func _luff() -> void:
	_off_t = 0.0
	_luffs += 1
	if phase == "sail":
		_luff_pre += 1
	_slow_t = 2.0
	Audio.sfx("cloth", -2.0, 0.7)
	Audio.sfx("wood_creak", -8.0, 0.9)
	player.shake(0.15)
	# Uyarı konuşmanın iki satırı arasına girer (söz zinciri bekletip düşürüyordu); "Fener bize döndü" yalnız fener dönünce
	var fener := phase == "sail" and _luffs % 2 == 0
	if fener:
		_fener_doner()
	if phase != "donuyor":      # açık denizde fısıldanacak kimse yok
		hud.bark("SPK_BRIG", "D19_C_LUFF_2" if fener else "D19_C_LUFF_1", 2.6, true)


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "19.1", "flee": "19.2", "ship_ok_flee": "19.2"}.get(v, "19.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("19", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	ok = ok and _sonuk == 2 and _donus >= 1.0 and _deneme == 0 and _ara > YANAS
	# Tezkire yalnız cepteyken seçenek olur: gösterilince şüphe doğmaz, bayrak Galata'ya taşınır
	ok = ok and _tezkire == (v == "tezkire") and GameState.flags.get("brig_tezkire", false) == _tezkire
	ok = ok and _saved_aboard == (v == "saved") and _captive_back == (v == "captive18")
	ok = ok and _grain == {"ship_ok": 1, "ship_ok_flee": 1, "ship_bad": -1}.get(v, 0)
	if v == "tezkire":
		ok = ok and _suspicion == 0 and GameState.last_use("tezkire") == "brigantine_19"
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=19 variant=%s outcome=%s suspicion=%d tezkire=%s saved=%s grain=%d" % ["PASS" if ok else "FAIL", v, _outcome,
		_suspicion, _tezkire, _saved_aboard, _grain])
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
	_d = _total * PATROL_AT
	_place_ship(_d)
	player.pinned = true
	phase = "patrol"
	_seat()
	patrol.visible = true
	for r: Person in _patrol_rowers:
		r.rig.row_phase = Rig.ROW_REST
	var at: Array = _along(_d)
	var side := (at[1] as Vector3).cross(Vector3.UP).normalized()
	patrol.global_position = ship.global_position + side * 5.5 + (at[1] as Vector3) * 3.0
	patrol.look_at(ship.global_position, Vector3.UP)
	await get_tree().create_timer(0.6, false).timeout
	player.face(patrol_reis.global_position + Vector3(0, 1.5, 0))
	hud.bark("SPK_PATROL", "D19_P_01", 30.0)
	await _shot("c19_01_patrol.png")
	hud.bark("SPK_PATROL", "", 0.01)
	phase = "aegean"
	walls.queue_free()
	walls = null
	patrol.visible = false
	await get_tree().process_frame
	_build_sea()
	ship.global_position = Vector3.ZERO
	ship.rotation = Vector3.ZERO
	player.pinned = false
	player.global_position = ship.to_global(Vector3(0.0, DECK_Y + 0.05, -5.0))
	await get_tree().create_timer(0.5, false).timeout
	player.face(Vector3(0, 1.0, -200.0))
	await _shot("c19_02_empty.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(9.0, 4.0, 12.0)
	cv.look_at(Vector3(0, 3.0, -2.0), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await _shot("c19_cover.png")
	get_tree().quit()
