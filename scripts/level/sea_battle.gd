class_name SeaBattle
extends RefCounted
## 20 Nisan 1453, Haliç'in ağzının dışı (Bölüm 29 ve 29o). SeaWalls'ın suyu, zinciri, deniz suru ve karşı kıyısı
## (Galata ve Diplokionion kıyısı, z 160–300) kullanılır; bu dosya savaşın kendisini kurar:
##   · Ceneviz karakası (nef): yüksek bordalı, baş ve kıç kasarası, iki direk, kare yelkenler (Cenova'nın kırmızı
##     haçı), güvertede tayfa. Küpeşte katıdır ve "rail" işaretlidir (kancalar buna takılır).
##   · Osmanlı savaş kadırgası: alçak, uzun, iki yanda kürekler ve kürekçiler, kıçta Baltaoğlu'nun tentesi, latin yelken.
##     Güvertesi yürünür (29o'da Tolga güvertede).
##   · Kıyı: Osmanlı ordusu, sancaklar ve Sultan atının üstünde. Sultan kıyıdan denize sürer (Fatih'in, gemiler
##     kurtulurken atını göğsüne kadar denize sürdüğü an kaynaklarda anlatılır).
##   · Gündüz: SeaWalls gece kurulur, make_day gökyüzünü ve ışığı 20 Nisan öğleden sonrasına çevirir.
## Koordinatlar SeaWalls'ınki: su y 0, zincir x 0 boyunca z 2–34, karşı kıyı z ~175'ten sonra.

const Gemi := preload("res://scripts/level/gemi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const CARRACK_DECK := 4.6         # karakanın ana güvertesi (sudan)
const RAIL_TOP := 5.75            # küpeştenin üstü
const RAIL_X := 3.35              # küpeştenin gemi ekseninden uzaklığı
## Küpeşte dibindeki savaş basamağının yüksekliği. Gövde (dizden yukarısı, ayaktan 0,6 m) ne güvertede dururken basamağa
## ne basamakta dururken küpeştenin üstüne (1,15 m) girer: 0,55 < h < 0,6. 0,75'ken güvertedeki asker basamağın, 0,4'ken
## basamaktaki asker küpeştenin içinde kalıyordu (29 VISAUDIT insolid). Askerler çıkar (0,3 m kalkarak), oyuncu çıkmaz.
const STEP_H := 0.575
const GALLEY_DECK := 0.95
const GALLEY_RAIL_X := 1.75
## Savaşın yeri: karakalar kıyıya doğru sürüklenmiş, rüzgâr kesilmiş (kaynaklar: gemiler Diplokionion kıyısına yakın
## durdu, Sultan oradan izledi)
const BATTLE := Vector3(75.0, 0.0, 150.0)
## Sultan'ın yolu: kuru kumsaldan (görünen su kıyısı kaymayla z ≈ 206) suyun atın göğsüne geldiği yere, 6 sn'de ≈ 2 m/sn.
## Eskiden z 194 → 171 idi: at görünen yamacın 3 m altına gömülüyor, suya hiç varmıyordu.
const SULTAN_FROM := Vector3(66.0, 0.0, 164.0)
const SULTAN_TO := Vector3(70.0, 0.0, 152.0)
const SULTAN_HIZ := 2.1
const YELKEN_BEZ := Color("ddd1b3")
const C_HULL := Color("4a3424")
const C_GENOA := Color("c8262f")


## Karşı kıyının yüksekliği (SeaWalls._build_far_side ile aynı arazi)
## Tek harita (SeaWalls.in_world): karşı kıyı dünyanın kuzey kıyısıdır (yerel z ≈ 220); ordu ve Sultan oraya kayar.
## Yükseklik görünen araziden (north_surf) okunur: analitik north_h kıyıda ondan 3 m sapıyordu, at yamacın içinde kalıyordu
static var world_shift := 0.0


static func shore_y(x: float, z: float) -> float:
	if world_shift != 0.0:
		var w := World1453.to_world("horn_chain", Vector3(x, 0, z))
		return HornWorld.north_surf(w.x, w.z) - World1453.SEA_Y
	var shore := smoothstep(160.0, 186.0, z)
	return (2.0 + sin(x * 0.03) * 6.0 + cos(x * 0.05 + 1.0) * 4.0 + (z - 170.0) * 0.12) * shore - 1.5 * (1.0 - shore)


## 20 Nisan, öğleden sonra: açık gök, alçalan güneş (gece meşaleleri söner)
static func make_day(walls: SeaWalls) -> void:
	for c in walls.get_children():
		if c is WorldEnvironment:
			var e := (c as WorldEnvironment).environment
			if e.sky and e.sky.sky_material is ProceduralSkyMaterial:
				var sm := e.sky.sky_material as ProceduralSkyMaterial
				sm.sky_top_color = Color("4a86c8")
				sm.sky_horizon_color = Color("d8e2ea")
				sm.ground_horizon_color = Color("8aa0b0")
				sm.ground_bottom_color = Color("2a3a48")
			e.ambient_light_color = Color("c8ccd4")
			e.ambient_light_energy = 0.85
			e.fog_light_color = Color("c8d4e0")
			e.fog_density = 0.0025
			_gorunum(c as WorldEnvironment)
		elif c is DirectionalLight3D:
			(c as DirectionalLight3D).light_color = Color("fff0d8")
			(c as DirectionalLight3D).light_energy = 1.25
			(c as DirectionalLight3D).rotation_degrees = Vector3(-34, 120, 0)
	for l in walls.lights:
		if l is OmniLight3D:
			(l as OmniLight3D).light_energy = 0.0
	Night.mesaleler(walls, false)
	# Surun duvar fenerleri ve Aya İrini'nin ayin ışığı da gündüz söner
	load("res://scripts/level/donanma.gd").isik_gucu(0.0)
	var ayin := walls.get_node_or_null("AyaIriniIsigi") as Node3D
	if ayin:
		ayin.visible = false
	walls.niko.visible = false
	if walls.world:
		walls.world.set_mode("day")


## Ortak görünümü (Look) yeni ışığın değerleriyle baştan kur: gecenin pozlaması ve lacivert pusu üstünde kalmasın
static func _gorunum(we: WorldEnvironment) -> void:
	var e := we.environment
	if e.has_meta("look_base"):
		var b: Dictionary = e.get_meta("look_base")
		e.tonemap_exposure = float(b["exposure"])
		e.glow_intensity = float(b["glow"])
		e.remove_meta("look_base")
	Look.refresh(we)


## Akşam: rüzgâr döner, gök kızarır (gemiler zincire kayar)
static func make_dusk(walls: SeaWalls) -> void:
	for c in walls.get_children():
		if c is WorldEnvironment:
			var e := (c as WorldEnvironment).environment
			if e.sky and e.sky.sky_material is ProceduralSkyMaterial:
				var sm := e.sky.sky_material as ProceduralSkyMaterial
				sm.sky_top_color = Color("4a5a8a")
				sm.sky_horizon_color = Color("f0a070")
			e.ambient_light_color = Color("c8a8a0")
			e.ambient_light_energy = 0.7
			_gorunum(c as WorldEnvironment)
			e.fog_light_color = Color("c89880")
		elif c is DirectionalLight3D:
			(c as DirectionalLight3D).light_color = Color("ffb878")
			(c as DirectionalLight3D).light_energy = 0.9
			(c as DirectionalLight3D).rotation_degrees = Vector3(-10, 100, 0)


## Güverte ve basamak: görünen döşemenin altındaki görünmez katı. "ground": üstünde yürünen görünen yüzey sayılır
## (Unclip.standable); işaretsizken bordaya çıkan dövüşçü güverteyi görmüyor, deniz dibine inip geminin altında geziyordu.
static func _doseme(g: Node3D, boy: Vector3, merkez: Vector3) -> void:
	var b := Mutfak.kati(g, boy, merkez)
	b.remove_meta("no_climb")
	b.set_meta("ground", true)


# ================================================================ karaka

## Ceneviz karakası. Döner: düğüm; meta "crew" (Person dizisi), "sails" (yelken düğümleri), "rails" (StaticBody).
## Gemi +Z'ye (baş -Z) bakar; yan bordalar ±X.
## opts: "hac" (yelkendeki haçın rengi; bezin rengi verilirse yelken düz), "sancak" ([bez, yamalar]; varsayılan Cenova).
static func carrack(parent: Node3D, pos: Vector3, yaw: float, crew_n := 8, seed := 1, opts := {}) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	g.position = pos
	g.rotation.y = yaw
	# ASCI 44: gövde, güverte, küpeşte, yelken ve kalkanlar düz üçgen, kutu ve diskti → Gemi. Çarpışma kutuları aynı yerde (görünmez).
	var ks := [
		{"z": -12.5, "w": 0.25, "top": 7.6, "bottom": 3.2},
		{"z": -9.0, "w": 3.0, "top": 6.5, "bottom": -1.0},
		{"z": -3.0, "w": 3.62, "top": 5.72, "bottom": -1.7},
		{"z": 4.0, "w": 3.6, "top": 5.74, "bottom": -1.6},
		{"z": 9.0, "w": 3.1, "top": 7.3, "bottom": -0.8},
		{"z": 11.5, "w": 2.4, "top": 8.4, "bottom": 1.2},
	]
	g.add_child(LowPoly.hull(ks, C_HULL, Color("6a2a20"), 4.2))
	Gemi.su_kati(g, ks)
	preload("res://scripts/level/donanma.gd").su_izi(g)
	var wood := Color("a8845a")
	# Ana güverte ve kasaralar (katı: 29'da Tolga güvertede yürür)
	_doseme(g, Vector3(6.6, 0.24, 17.0), Vector3(0, CARRACK_DECK - 0.12, -0.5))
	Gemi.guverte(g, ks, CARRACK_DECK, -7.95, 7.25, wood, 0.12, seed)
	for ks2: Array in [[Vector3(5.6, 0.24, 3.4), Vector3(0, 6.3, -9.6), -11.6, -7.9], [Vector3(5.6, 0.24, 4.4), Vector3(0, 7.0, 9.4), 7.15, 11.4]]:
		_doseme(g, ks2[0], ks2[1])
		Gemi.guverte(g, ks, (ks2[1] as Vector3).y + 0.12, ks2[2], ks2[3], wood.darkened(0.1), 0.1, seed + 3)
	# Kasara bölmeleri: dik kaplama tahtaları, güverte kirişi, kapı
	var tah: Array = []
	for bol: Array in [[-7.9, 1.72, 6.3, 0.12], [7.2, 2.42, 7.0, -0.12]]:
		var bz: float = bol[0]
		var bh: float = bol[1]
		Mutfak.kati(g, Vector3(6.0, bh, 0.2), Vector3(0, CARRACK_DECK + bh * 0.5, bz)).remove_meta("no_climb")
		var yar := Gemi.en(ks, CARRACK_DECK + 0.4, bz) - 0.1
		var bn := int(yar * 2.0 / 0.27)
		for k in bn:
			var bx := -yar + (k + 0.5) * yar * 2.0 / bn
			var kapi := absf(bx) < 0.45
			tah.append([Vector3(yar * 2.0 / bn * 0.97, bh, 0.06), Vector3(bx, CARRACK_DECK + bh * 0.5, bz + (float(bol[3]) * 0.3 if kapi else 0.0)), C_HULL.lightened(0.16 if kapi else 0.1).darkened(0.05 * (k % 3))])
		tah.append([Vector3(yar * 2.0 + 0.1, 0.2, 0.2), Vector3(0, float(bol[2]) - 0.02, bz + float(bol[3])), C_HULL.lightened(0.04)])
		for y: float in [0.35, 1.25]:
			tah.append([Vector3(0.86, 0.09, 0.05), Vector3(0, CARRACK_DECK + y, bz + float(bol[3]) * 0.75), Color("2e2a28")])
	var rails: Array = []
	var pav: Array = []
	for sx: float in [-1.0, 1.0]:
		var r := Props.solid(g, Vector3(0.22, 1.15, 15.2), Vector3(sx * RAIL_X, CARRACK_DECK + 0.58, -0.3), C_HULL.lightened(0.12))
		r.get_child(0).visible = false
		r.set_meta("rail", true)
		r.set_meta("no_climb", true)
		rails.append(r)
		# Küpeştenin iç yanında savaş basamağı: tayfa bunun üstünde, göğsü küpeştenin üstünde (aşağıdan görünür)
		_doseme(g, Vector3(0.7, STEP_H, 14.6), Vector3(sx * (RAIL_X - 0.46), CARRACK_DECK + STEP_H * 0.5, -0.3))
		for k in 3:
			var kz := -5.2 + k * 4.87
			for m in 3:
				tah.append([Vector3(0.23, 0.05, 4.84), Vector3(sx * (RAIL_X - 0.7 + m * 0.24), CARRACK_DECK + STEP_H - 0.025, kz), Color("8a6a48").darkened(0.05 * ((k + m) % 3))])
			for m in 2:
				tah.append([Vector3(0.05, 0.25, 4.84), Vector3(sx * (RAIL_X - 0.79), CARRACK_DECK + 0.13 + m * 0.262, kz), Color("74573a").darkened(0.06 * ((k + m) % 2))])
		# Pavez sırası: küpeşteye dışarıdan asılı boyalı kalkanlar
		for k in 11:
			var pz := -6.2 + k * 1.16
			var px := Gemi.en(ks, RAIL_TOP - 0.5, pz) + 0.12
			var acik := Gemi.en(ks, RAIL_TOP - 0.5, pz + 0.3) - Gemi.en(ks, RAIL_TOP - 0.5, pz - 0.3)
			pav.append(Transform3D(Basis(Vector3.UP, sx * (PI * 0.5 - atan(acik / 0.6))) * Basis(Vector3.RIGHT, 0.07), Vector3(sx * px, RAIL_TOP - 0.46, pz)))
	Mutfak.kalaslar(g, tah)
	Gemi.pavezler(g, pav)
	g.set_meta("rails", rails)
	# Direkler ve kare yelkenler (Cenova'nın kırmızı haçı), çanaklık, çarmıhlar
	var sails: Array = []
	var dir: Array = []
	var car: Array = []
	for spec in [[-1.0, 23.0, 7.0], [-7.5, 16.0, 5.2], [7.8, 12.0, 0.0]]:
		var mz: float = spec[0]
		var h: float = spec[1]
		var w: float = spec[2]
		var dip := CARRACK_DECK if w == 7.0 else (6.4 if w > 0.0 else 7.1)
		dir.append([Vector3(0, CARRACK_DECK - 0.2, mz), Vector3(0, CARRACK_DECK + h, mz), 0.26 if w == 7.0 else 0.19, 0.0, null, true])
		var tep := Vector3(0, CARRACK_DECK + h * (0.86 if w > 0.0 else 0.92), mz)
		for sx: float in [-1.0, 1.0]:
			var alt: Array = []
			for k in 4:
				var az := mz + 0.35 + k * 0.62
				alt.append(Vector3(sx * (Gemi.en(ks, dip + 1.05, az) + 0.12), kesit_ust(ks, az) + 0.02, az))
			car.append([tep, alt])
		if w <= 0.0:
			# Mizana: latin yelken, serenine sarılı
			var sa := Vector3(0.16, CARRACK_DECK + h * 0.6 - 2.7, mz - 3.6)
			var sb := Vector3(0.16, CARRACK_DECK + h * 0.6 + 2.9, mz + 3.9)
			dir.append([sa, sb, 0.08])
			Gemi.sarili(g, sa.lerp(sb, 0.08) + Vector3(0, -0.12, 0), sa.lerp(sb, 0.92) + Vector3(0, -0.12, 0), 0.17, Color("c4b797"), seed)
			continue
		if w == 7.0:
			var cn := MeshInstance3D.new()
			cn.name = "Canaklik"
			cn.mesh = Props.fici_ag(0.78, 0.95, Color("5f452e"))
			cn.material_override = Props.fici_mat()
			cn.position = tep + Vector3(0, 0.5, 0)
			g.add_child(cn)
		var yard := Node3D.new()
		yard.position = Vector3(0, CARRACK_DECK + h * 0.72, mz + 0.35)
		g.add_child(yard)
		Mutfak.direkler(yard, [[Vector3(-w * 0.62, w * 0.5, 0), Vector3(0.05, w * 0.5, 0), 0.1], [Vector3(w * 0.62, w * 0.5, 0), Vector3(-0.05, w * 0.5, 0), 0.1]], Color("6a4a2c"), 4)
		car.append([Vector3(0, CARRACK_DECK + h * 0.98, mz), [Vector3(-w * 0.6, yard.position.y + w * 0.5, mz + 0.35)]])
		car.append([Vector3(0, CARRACK_DECK + h * 0.98, mz), [Vector3(w * 0.6, yard.position.y + w * 0.5, mz + 0.35)]])
		var sail := Node3D.new()
		sail.set_meta("w", w)
		yard.add_child(sail)
		Gemi.yelken(sail, w * 1.12, w * 0.98, opts.get("hac", Color("a8272d")), YELKEN_BEZ, seed + int(w))
		sail.scale.z = 0.4         # rüzgârsız: yelken sarkık
		sails.append(sail)
	car.append([Vector3(0, CARRACK_DECK + 15.4, -7.5), [Vector3(0, 7.75, -12.4)]])      # baş ıstralya
	car.append([Vector3(0, CARRACK_DECK + 21.0, -1.0), [Vector3(0, CARRACK_DECK + 11.0, -7.4)]])
	Mutfak.direkler(g, dir, Color("5a3e26"), seed)
	Gemi.carmih(g, car)
	g.set_meta("sails", sails)
	# Kıçta Cenova sancağı
	Mutfak.direkler(g, [[Vector3(0, 6.9, 11.0), Vector3(0, 10.1, 11.0), 0.045]], Color("5a3e26"), 2)
	var snc: Array = opts.get("sancak", [Color("ece6d6"), [[0.0, 0.4, 1.0, 0.6, Color("a8272d")], [0.4, 0.0, 0.55, 1.0, Color("a8272d")]]])
	preload("res://scripts/world/ist/kumas.gd").bayrak(g, Vector3(0, 10.0, 11.0), Vector3.BACK, 1.6, 1.05, snc[0], snc[1], 20, "Sancak", 0.0, false)
	# Tayfa: küpeşte boyunca, bordaya dönük (kalkan, mızrak, taş)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var crew: Array = []
	for i in crew_n:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var p := Person.new({"coat": [Color("8a8e96"), Color("2f4a6a"), Color("6a2a24"), Color("5a6a7a")][i % 4], "pants": Color("2a2226"),
			"hat": ["helm", "berretta", "helm", ""][i % 4], "mustache": i % 3 != 0, "beard": i % 2 == 0})
		p.set_meta("gderi_tip", "ceneviz_asker" if i % 4 in [0, 2] else "venedik_denizci")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		p.position = Vector3(sx * (RAIL_X - 0.42), CARRACK_DECK + STEP_H, -5.6 + (i / 2) * 2.9 + rng.randf_range(-0.3, 0.3))
		p.rotation.y = sx * PI * 0.5
		g.add_child(p)
		crew.append(p)
	g.set_meta("crew", crew)
	return g


## İmparatorluğun tahıl gemisi (kaynaklar: üç Ceneviz gemisinin yanında dördüncü): düz yelken, kıçta imparatorluk
## sancağı (kırmızıda altın haç), güvertede çuval ve fıçı, donuk tayfa. ana: Cattaneo'nun karakası; sancakta, onun
## gerisinde durur (29'da ve 29o'da aynı yer). Döner: carrack() düğümü.
const TAHIL_YERI := Vector3(11.0, 0.0, 27.0)
static func tahil_gemisi(parent: Node3D, ana: Node3D) -> Node3D:
	var al := Color("c89a34")
	var g := carrack(parent, ana.to_global(TAHIL_YERI), ana.rotation.y, 0, 32, {"hac": YELKEN_BEZ,
		"sancak": [Color("8a1a2a"), [[0.0, 0.42, 1.0, 0.58, al], [0.42, 0.0, 0.54, 1.0, al]]]})
	var d := Dressing.new(2932)
	d.sacks(Vector3(-0.9, CARRACK_DECK, 3.4))
	d.sacks(Vector3(0.9, CARRACK_DECK, -4.2))
	d.barrels(Vector3(0.9, CARRACK_DECK, 5.2))
	d.build(g)
	var items: Array = []
	for i in 9:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var z := -6.0 + (i / 2) * 2.7
		var spec := {"side": "B", "coat": Crowd.BYZ_COATS[i % Crowd.BYZ_COATS.size()], "arm": ["spear", "bow", "spear_shield"][i % 3]}
		items.append([Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * (RAIL_X - 0.42), CARRACK_DECK + STEP_H, z)), spec])
	Crowd.place(g, items, true, false, null, "saf")      # küpeştede savaş düzeni
	return g


static func kesit_ust(ks: Array, z: float) -> float:
	return Gemi.kesit_al(ks, z).y


## Yelkenleri rüzgârla şişir (0 sarkık … 1 dolu)
static func fill_sails(ship: Node3D, k: float) -> void:
	for s: Node3D in ship.get_meta("sails", []):
		s.scale.z = lerpf(0.4, 3.2, k)
		s.position.z = lerpf(0.0, 0.5, k)


# ================================================================ kadırga

const GALLEY_KS := [
	{"z": -12.0, "w": 0.1, "top": 1.75, "bottom": 0.8},
	{"z": -8.0, "w": 1.62, "top": 1.46, "bottom": -0.3},
	{"z": 0.0, "w": 1.92, "top": 1.42, "bottom": -0.45},
	{"z": 7.0, "w": 1.74, "top": 1.47, "bottom": -0.3},
	{"z": 10.0, "w": 1.0, "top": 2.1, "bottom": 0.5},
]


## Osmanlı savaş kadırgası: uzun, alçak; yürünür güverte, alçak katı küpeşte, iki yanda kürekler ve kürekçiler.
## Döner: düğüm; meta "rowers", "oars", "captain" (kıçtaki reis yerinin yerel konumu).
static func war_galley(parent: Node3D, pos: Vector3, yaw: float, rowers := true, flag := true, istralya := true) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	g.position = pos
	g.rotation.y = yaw
	# ASCI 44: üçgen gövde, kutu tente ve oturak, beş kenarlı direk → Gemi (çarpışma kutuları aynı)
	var ks := GALLEY_KS
	g.add_child(LowPoly.hull(ks, Color("3a2a1c"), Color("7e2420"), 0.95))
	Gemi.su_kati(g, ks)
	preload("res://scripts/level/donanma.gd").su_izi(g)
	_doseme(g, Vector3(3.4, 0.2, 18.0), Vector3(0, GALLEY_DECK - 0.1, -0.5))
	Gemi.guverte(g, ks, GALLEY_DECK, -10.6, 9.6, Color("8a6a4a"), 0.1, 5)
	for sx: float in [-1.0, 1.0]:
		Mutfak.kati(g, Vector3(0.16, 0.55, 17.0), Vector3(sx * GALLEY_RAIL_X, GALLEY_DECK + 0.27, -0.5))
	Mutfak.kati(g, Vector3(0.36, 3.2, 0.36), Vector3(0, GALLEY_DECK + 1.6, -3.0)).set_meta("wall", true)      # direk katı: içinden geçilmez, ardı görülmez
	# Mahmuz (baş uzantısı), kıçta reisin tentesi, direk ve seren
	Mutfak.direkler(g, [[Vector3(0, 1.15, -11.6), Vector3(0, 1.85, -15.6), 0.13, 0.3], [Vector3(0, GALLEY_DECK - 0.1, -3.0), Vector3(0, GALLEY_DECK + 9.9, -3.0), 0.14, 0.0, null, true],
		[Vector3(0.12, GALLEY_DECK + 8.0 - 3.0, -3.0 - 5.2), Vector3(0.12, GALLEY_DECK + 8.0 + 3.0, -3.0 + 5.2), 0.085]], Color("5f442c"), 12)
	Mutfak.tente(g, Vector3(0, GALLEY_DECK, 7.4), Vector2(2.5, 2.9), Color("8e2a26"), Color("c9a24a"), [], false)
	# Seren boyunca sarılı yelken; çarmıh ve ıstralya
	Gemi.sarili(g, Vector3(0.12, GALLEY_DECK + 5.2, -7.6), Vector3(0.12, GALLEY_DECK + 10.55, 1.7), 0.2, Color("a89a76"), 7)
	var car: Array = []
	for sx: float in [-1.0, 1.0]:
		car.append([Vector3(0, GALLEY_DECK + 9.0, -3.0), [Vector3(sx * 1.85, 1.45, -2.4), Vector3(sx * 1.86, 1.45, -1.9)]])
	if istralya:
		car.append([Vector3(0, GALLEY_DECK + 9.4, -3.0), [Vector3(0, 1.8, -11.9)]])
	Gemi.carmih(g, car, 0.018)
	if flag:
		# TUR-12: ince çift yüzlü, rüzgârda dalgalanan sancak; hilal kumaşa işli (eski: 4 cm'lik kutu + ayrı hilal)
		preload("res://scripts/world/ist/kumas.gd").bayrak(g, Vector3(0, GALLEY_DECK + 9.9, -3.0), Vector3.FORWARD, 1.6, 1.0,
			Color("b3262d"), [], 8, "Sancak", 0.0, true)
	var oars: Array = []
	for i in 9:
		var z := -6.5 + i * 1.5
		for sx: float in [-1.0, 1.0]:
			var oar := OarGrip.make_oar(g, Vector3(sx * 1.8, GALLEY_DECK + 0.45, z), sx, 1.0, 4.0, 0.04, Vector2(0.7, 0.22), 0.0)
			oar.set_meta("bench", i)
			oars.append(oar)
	if not rowers:      # HIZ: kürekçisiz (çevredeki) kadırganın kürekleri hiç oynamaz: 18 çizim yerine gemiyle yürüyen tek çizim
		_kurek_topla(g, oars)
		oars = []
	g.set_meta("oars", oars)
	g.set_meta("rowers", [])
	if rowers:
		for sx: float in [-1.0, 1.0]:
			add_rowers(g, sx, false)
	return g


## Kürekçiler oturduktan sonra çağrılır: başında kimse olmayan kürekler küpeşteden içeri uzanıp durmaz; içeri çekilir, bordanın
## dibinde istiflenip bağlanır
static func bos_kurekleri_bagla(g: Node3D) -> void:
	var kalan: Array = []
	var bos := {-1.0: 0, 1.0: 0}
	for o: Node3D in g.get_meta("oars", []):
		if o.has_meta("manned"):
			kalan.append(o)
		else:
			bos[signf(float(o.get_meta("side")))] += 1
			o.queue_free()
	g.set_meta("oars", kalan)
	var yer: Array = []
	for sx: float in [-1.0, 1.0]:
		var n: int = bos[sx]
		for q: Array in [[-6.1, -0.85, (n + 1) / 2], [-0.35, 4.9, n / 2]]:
			var u: Array = []
			for z: float in [q[0], q[1]]:
				u.append(Vector3(sx * (Gemi.en(GALLEY_KS, GALLEY_DECK + 0.12, z) - 0.13), GALLEY_DECK, z))
			yer.append([u[0], u[1], q[2]])
	Gemi.kurek_istifi(g, yer)


static func _kurek_topla(g: Node3D, oars: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var mi := MultiMeshInstance3D.new()
	mi.name = "Kurekler"
	for i in oars.size():
		var o: Node3D = oars[i]
		var k: MeshInstance3D = o.get_node("Kurek")
		if i == 0:
			mm.mesh = k.mesh
			mm.instance_count = oars.size()
			mi.material_override = k.material_override
		mm.set_instance_transform(i, o.transform * k.transform)
		o.free()
	mi.multimesh = mm
	g.add_child(mi)


## Uzaktaki kadırgaların tayfası (donuk kalabalık, çoklu ağ): oturaklarda kürekçiler, başta ve kıçta okçu, mızraklı ve
## reis; kancaya hazır. Kadırgalar savaşın ortasında bomboş duruyordu. latin: Venedik kadırgası
static func tayfa_kalabalik(parent: Node3D, kadirgalar: Array, latin := false) -> Array:
	var items: Array = []
	var ag := Gemi.Ag.new()
	var Don := preload("res://scripts/level/donanma.gd")
	var ters := parent.global_transform.affine_inverse()
	var kur := [{"side": "C", "coat": Color("7a5a3a"), "hat": "turban", "tip": "osm_isci", "pose": "row"},
		{"side": "O", "coat": Color("6a4a3a"), "hat": "turban", "arm": "", "pose": "row", "model": "azap3a"},
		{"side": "O", "coat": Color("2f5fa8"), "hat": "turban", "arm": "", "pose": "row", "model": "azap3c"}]
	var sav := [{"side": "O", "coat": Color("8a6a4a"), "hat": "turban", "arm": "bow"},
		{"side": "O", "coat": Color("6a4a3a"), "hat": "turban", "arm": "spear", "model": "azap3b"},
		{"side": "O", "coat": Color("b3262d"), "hat": "bork", "arm": "sword_shield"}]
	if latin:
		kur = [{"side": "C", "coat": Color("4a4038"), "hat": "none", "tip": "venedik_denizci", "pose": "row"},
			{"side": "C", "coat": Color("3a4250"), "hat": "none", "tip": "latin_halk", "pose": "row"}]
		sav = [{"side": "C", "coat": Color("6a2a24"), "hat": "none", "tip": "ceneviz_asker"},
			{"side": "C", "coat": Color("4a4038"), "hat": "none", "tip": "venedik_denizci"}]
	for n in kadirgalar.size():
		var t: Transform3D = ters * (kadirgalar[n] as Node3D).global_transform
		for i in 9:
			for sx: float in [-1.0, 1.0]:
				var z := -6.5 + i * 1.5
				Don.kutu(ag, t * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * 1.1, GALLEY_DECK + 0.29, z - 0.41)), Vector3(0.3, 0.06, 1.12), Color("7a5a3a").darkened(0.05 * (i % 3)), 0.01)
				Don.kutu(ag, t * Transform3D(Basis(), Vector3(sx * 1.1, GALLEY_DECK + 0.13, z - 0.41)), Vector3(0.7, 0.26, 0.06), Color("5a3e26"), 0.01)
				if kadirgalar.size() > 1 and (i * 3 + n + int(sx > 0.0) * 2) % 5 == 0:      # boş oturağın küreği de yok
					var km := (kadirgalar[n] as Node3D).get_node_or_null("Kurekler") as MultiMeshInstance3D
					if km and km.multimesh.instance_count == 18:
						km.multimesh.set_instance_transform(i * 2 + int(sx > 0.0), Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, GALLEY_DECK - 0.3, z)))
				else:
					items.append([t * Transform3D(Basis(), Vector3(sx * 1.0, GALLEY_DECK, z - 0.5)), kur[(i + n + int(sx > 0.0)) % kur.size()]])
		for k: Array in [[Vector3(-0.35, GALLEY_DECK, -8.4), PI + 0.3, 0], [Vector3(0.45, GALLEY_DECK, -7.6), PI - 0.35, 1], [Vector3(0.0, GALLEY_DECK, -4.4), PI + 0.8, 2], [Vector3(0.0, GALLEY_DECK, 6.4), PI, 0]]:
			items.append([t * Transform3D(Basis(Vector3.UP, k[1]), k[0]), sav[(int(k[2]) + n) % sav.size()]])
	Gemi._koy(parent, ag, Gemi._iki_yuz(), "TayfaOturaklari")
	return Crowd.place(parent, items, true, false, null, "saf")


## Kürekçiler (kıça bakar) ve kürekleri: `side` tarafında çift (odd false) ya da tek sıralara. Iskarmoz kürekçinin
## yarım metre kıç tarafında: sap önünden geçer, iki eli sapta (OarGrip). Kürekçisi olmayan kürek dinlenir.
## `avoid`: oyuncunun durduğu yerler (teknenin yerelinde): oraya kürekçi oturmaz.
static func add_rowers(g: Node3D, side: float, odd: bool, avoid: Array = [], hat := "") -> void:
	var rws: Array = g.get_meta("rowers", [])
	var sira := Node3D.new()          # G38: kürekçilerin oturakları (havada çömeliyorlardı); tek ağ
	sira.name = "Oturaklar"
	g.add_child(sira)
	var otu: Array = []
	for o: Node3D in g.get_meta("oars", []):
		var i: int = o.get_meta("bench", 0)
		if float(o.get_meta("side")) != side or (i % 2 == 1) != odd or o.has_meta("manned"):
			continue
		var seat := Vector3(side * 1.0, 0.0, o.position.z - 0.5)
		if avoid.any(func(a: Vector3) -> bool: return Vector2(a.x - seat.x, a.z - seat.z).length() < 1.2):
			continue
		var r := Person.new({"coat": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a"), Color("e8e0d0")][(i + int(side)) % 4],
			"pants": Color("e8e0d0"), "hat": hat if hat != "" else ("bork" if side > 0.0 else "turban"), "mustache": true})
		r.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		preload("res://scripts/level/donanma.gd").tayfa(r, i * 2 + (1 if side > 0.0 else 0))      # hepsi aynı adamdı: beş ayrı gemici
		r.set_meta("no_talk", true)
		r.position = Vector3(side * 1.0, GALLEY_DECK, o.position.z - 0.5)
		g.add_child(r)
		r.set_activity("row")
		r.rig.row_phase = Rig.ROW_REST
		OarGrip.attach(r, [[o, "both"]])
		var oz := o.position.z - 0.41      # oturağın üstü kalçanın altında: 0,32 m (ölçüldü; uyluğun içinden geçiyordu)
		otu.append([Vector3(1.12, 0.06, 0.3), Vector3(side * 1.1, GALLEY_DECK + 0.29, oz), Color("7a5a3a").darkened(0.05 * (i % 3))])
		for ax: float in [0.62, 1.34]:
			otu.append([Vector3(0.24, 0.27, 0.06), Vector3(side * ax, GALLEY_DECK + 0.135, oz), Color("5a3e26"), Vector3(0, 90, 0)])
		o.set_meta("manned", true)
		rws.append(r)
	if not otu.is_empty():
		Mutfak.kalaslar(sira, otu)
	g.set_meta("rowers", rws)


## Oyuncunun oturduğu yerin küreği (pruvaya bakar: sapı iterek çeker). Kürek oyuncunun yarım metre önüne alınır;
## hayalet kürekçi tayfayla aynı evreden çeker (row_oars).
static func player_oar(g: Node3D, seat: Vector3) -> void:
	var best: Node3D = null
	for o: Node3D in g.get_meta("oars", []):
		if signf(o.position.x) == signf(seat.x) and (best == null or absf(o.position.z - seat.z) < absf(best.position.z - seat.z)):
			best = o
	if best == null:
		return
	best.position.z = seat.z - 0.5
	best.set_meta("manned", true)
	var ph := OarGrip.phantom(g, Transform3D(Basis(Vector3.UP, PI), Vector3(seat.x, GALLEY_DECK, seat.z)), [[best, "both"]], 0.0, true)
	g.set_meta("phantoms", [ph])


## Kürekçiler evreyle (RowMeter evresi `ph`) çeker; moving false iken kürek başında dinlenir. Kürekleri ve elleri
## kürekçinin OarGrip'i sürer; kürekçisi olmayan kürek kıpırdamaz.
static func row_oars(galley: Node3D, ph: float, moving: bool) -> void:
	var sp := OarGrip.meter(ph) if moving else Rig.ROW_REST
	for r: Person in galley.get_meta("rowers", []):
		if is_instance_valid(r) and r.rig:
			r.rig.row_phase = sp
	for g: OarGrip in galley.get_meta("phantoms", []):
		if is_instance_valid(g):
			g.phase = sp


# ================================================================ kanca

## Bordaya takılmış kanca ve aşağıdaki kadırgaya inen ip (dünya koordinatlarıyla). Döner: düğüm (silinince ip kopar).
static func hook(parent: Node3D, top: Vector3, bottom: Vector3) -> Node3D:
	var h := Node3D.new()
	parent.add_child(h)
	h.global_position = top
	demir_kanca(h, 1.15)
	var d := bottom - top
	var rope := Props.cyl(h, 0.025, d.length(), Vector3.ZERO, Color("b89a6a"), Vector3.ZERO, 4)
	rope.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), top + d * 0.5)
	return h


## Dövme demir çengel: sapın ucunda halka, tepesinden çıkıp dışa ve geriye kıvrılan üç sivri kol (kollar gövdeye değmeyen
## ayrı çubuklardı). Sap y ekseninde: halka −0,2, kolların kökü +0,2. Döner: ağ düğümü
static var _kanca_ag: ArrayMesh

static func demir_kanca(parent: Node3D, olcek := 1.0) -> MeshInstance3D:
	if _kanca_ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_cubuk(st, [Vector3(0, -0.17, 0), Vector3(0, 0.0, 0), Vector3(0, 0.2, 0)], 0.021, 0.026)
		var hal: Array = []
		for i in 11:
			var a := TAU * i / 10.0
			hal.append(Vector3(cos(a) * 0.036, -0.2 + sin(a) * 0.036, 0))
		_cubuk(st, hal, 0.01, 0.01)
		for k in 3:
			var d := Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0))
			_cubuk(st, [Vector3(0, 0.17, 0), d * 0.03 + Vector3(0, 0.235, 0), d * 0.09 + Vector3(0, 0.265, 0), d * 0.15 + Vector3(0, 0.235, 0),
				d * 0.178 + Vector3(0, 0.165, 0), d * 0.172 + Vector3(0, 0.09, 0), d * 0.155 + Vector3(0, 0.045, 0)], 0.021, 0.004)
		st.generate_normals()
		_kanca_ag = st.commit()
	return _kanca_koy(parent, _kanca_ag, olcek)


static func _kanca_koy(parent: Node3D, ag: ArrayMesh, olcek := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ag
	m.material_override = Props.mat(Color("3a3a40"))
	m.scale = Vector3.ONE * olcek
	parent.add_child(m)
	return m


## Yol boyunca incelen yuvarlak demir çubuk
static func _cubuk(st: SurfaceTool, yol: Array, r0: float, r1: float, kose := 6) -> void:
	var hal: Array = []
	var yan := Vector3.ZERO
	for i in yol.size():
		var p: Vector3 = yol[i]
		var t := ((yol[mini(i + 1, yol.size() - 1)] as Vector3) - (yol[maxi(i - 1, 0)] as Vector3)).normalized()
		yan = (yan - t * yan.dot(t)) if yan != Vector3.ZERO else t.cross(Vector3.RIGHT if absf(t.x) < 0.8 else Vector3.UP)
		yan = yan.normalized()
		var ust := t.cross(yan)
		var r := lerpf(r0, r1, float(i) / float(yol.size() - 1))
		var h: Array = []
		for k in kose:
			var a := TAU * k / float(kose)
			h.append(p + (yan * cos(a) + ust * sin(a)) * r)
		hal.append(h)
	for i in yol.size() - 1:
		for k in kose:
			var n := (k + 1) % kose
			for v: Vector3 in [hal[i][k], hal[i][n], hal[i + 1][n], hal[i][k], hal[i + 1][n], hal[i + 1][k]]:
				st.add_vertex(v)


## Kanca ve ipi (yayma P3): hook() gibi, ama ip Stage'in burgulu, hafif sarkan halatıdır ve kancanın sapından aşağıdaki
## teknenin küpeştesine bağlıdır (düz silindir çubuk karede seçilmiyordu). Noktalar dünya koordinatı. Döner: düğüm
## (meta "bottom": ipin alt ucu; cut_hook ile kesilir). hook()'u kullanan öbür bölümler (37o) değişmez.
## Örnek: var h := SeaBattle.hook_line(self, kupeste, kadirga_kupestesi)
static var _kanca_yatik: ArrayMesh

static func hook_line(parent: Node3D, top: Vector3, bottom: Vector3, sag := 0.06, over := Vector3.ZERO) -> Node3D:
	var h := Node3D.new()
	parent.add_child(h)
	h.global_position = top
	var iron := Node3D.new()
	iron.name = "Iron"
	h.add_child(iron)
	var c := Color("3a3a40")
	h.set_meta("bottom", bottom)
	if over != Vector3.ZERO:
		# Küpeşte modu (yayma P3, 29): top küpeştenin dış kenarı, over dış kenardan iç kenara (küpeşte genişliği).
		# Kanca küpeştenin üstüne oturur: sap küpeştenin üstünde, iki diş iç yüzden aşağı kıvrılır; ip sapın halkasına
		# düğümlü, kuyruğu küpeştenin üstünde içeri uzanır, gergin parçası dış kenardan aşağıdaki tekneye iner.
		# İçerideki oyuncu (küpeştenin 1 m içi) düğümü, kuyruğu ve kenardaki gergin ipi görür.
		var inn := over.normalized()
		var ring := over * 0.3 + Vector3(0, 0.035, 0)
		iron.position = ring
		iron.basis = Basis.looking_at(-inn, Vector3.UP)      # yerel +z: içeri
		Props.ring(iron, 0.03, 0.05, Vector3(0, 0.0, -0.03), c, Vector3(0, 90, 0))               # sapın halkası
		if _kanca_yatik == null:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_cubuk(st, [Vector3(0, 0.0, -0.01), Vector3(0, 0.005, 0.08), Vector3(0, 0.005, 0.18)], 0.02, 0.026)      # sap küpeştenin üstünde
			for sx: float in [-1.0, 1.0]:      # iç yüzden aşağı kıvrılan iki diş
				_cubuk(st, [Vector3(0, 0.005, 0.16), Vector3(sx * 0.04, 0.012, 0.215), Vector3(sx * 0.068, -0.025, 0.245), Vector3(sx * 0.074, -0.1, 0.245), Vector3(sx * 0.074, -0.18, 0.215)], 0.021, 0.004)
			_cubuk(st, [Vector3(0, 0.005, 0.16), Vector3(0, 0.045, 0.22), Vector3(0, 0.11, 0.235), Vector3(0, 0.18, 0.2)], 0.021, 0.004)      # üçüncü diş yukarı
			st.generate_normals()
			_kanca_yatik = st.commit()
		_kanca_koy(iron, _kanca_yatik)
		var side := inn.cross(Vector3.UP).normalized()
		var w := over.length()            # küpeştenin genişliği: iç kenar inn * w
		var rr := 0.026                   # ipin yarıçapı + pay: küpeştenin üstünde yatan parça gömülmez
		# İpin düğümden artan ucu küpeştenin üstünden içeri uzanır, iç kenardan iç yüze sarkar (içeriden açıkça görünür);
		# düğüm sapın halkasında; gergin parça dış kenardan aşağıdaki tekneye iner
		var pts: Array = [inn * (w + 0.03) + side * 0.17 + Vector3(0, -0.34, 0),
			inn * (w + 0.03) + side * 0.16 + Vector3(0, -0.14, 0),
			inn * (w + 0.005) + side * 0.13 + Vector3(0, rr - 0.004, 0),
			ring + inn * 0.08 + side * 0.07 + Vector3(0, rr - 0.035, 0),
			ring + inn * 0.035 + Vector3(0, 0.02, 0), ring + Vector3(0, 0.05, 0), ring - inn * 0.035 + Vector3(0, -0.005, 0),
			Vector3(0, rr, 0) - inn * 0.005, Vector3(0, -0.07, 0) - inn * 0.05]       # dış kenardan aşağı
		pts.append_array(Stage.sag_points(pts[pts.size() - 1], h.to_local(bottom), sag, 6).slice(1))
		var lnc := Stage.rope(h, pts[0], pts[1], 0.0, 0.024, Color("c8a878"))
		Stage.rope_to(lnc, pts)
		lnc.name = "Line"
		return h
	demir_kanca(iron, 1.1).position.y = 0.08
	var ln := Stage.rope(h, Vector3(0, -0.14, 0), h.to_local(bottom), sag, 0.024, Color("b89a6a"))
	ln.name = "Line"
	return h


## Kancanın ipi kesilir: kanca küpeşteden düşer, kopan ip aşağıdaki teknenin küpeştesinden sarkar, kanca suya düşünce
## halka ve damla; birkaç saniye sonra silinir. Etkileşim kutusu hemen kalkar. h: hook_line düğümü (değilse silinir).
static func cut_hook(h: Node3D, water_y := 0.0) -> void:
	if not is_instance_valid(h):
		return
	var ln := h.get_node_or_null("Line") as MeshInstance3D
	if ln == null or not h.has_meta("bottom"):
		h.queue_free()
		return
	for ch in h.get_children():
		if ch is StaticBody3D:
			ch.queue_free()
	var bottom: Vector3 = h.get_meta("bottom")
	var top := h.global_position
	# Küpeştenin üstünden dışarı, ipin çektiği yana aşar (gemiye doğru savrulup tahtanın içinden geçiyordu)
	var out := Vector3(bottom.x - top.x, 0, bottom.z - top.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.RIGHT
	# Kanca kadırganın bordasıyla karakanın arasındaki suya düşer (ipin boyu kadar uzağa gidemez)
	var land := Vector3(lerpf(top.x, bottom.x, 0.55), water_y + 0.05, lerpf(top.z, bottom.z, 0.55))
	var fast := Stage.fast()
	var tw := h.create_tween()
	tw.tween_method(func(k: float):
		if not is_instance_valid(h) or not is_instance_valid(ln):
			return
		var p := top.lerp(land, k * k) + out * sin(k * PI) * 0.4 + Vector3.UP * 0.35 * sin(minf(k * 3.0, 1.0) * PI)
		h.global_position = p
		h.rotation.z = k * 2.4
		var b := h.to_local(bottom)
		var hp := h.to_local(p)
		Stage.rope_to(ln, Stage.sag_points(hp, b, 0.15 + 0.5 * k, 8)), 0.0, 1.0, 0.05 if fast else 0.8)
	tw.tween_callback(func():
		if not is_instance_valid(h):
			return
		var par := h.get_parent()
		if par:
			Vfx.water_ring(par, land, water_y, 0.12, 0.9, 1.2, 0.5)
			Vfx.water_drops(par, land, water_y, 6, 1.4)
			# İpin kopuk ucu kanca batarken suda yüzer: ikinci, geniş halka
			par.get_tree().create_timer(0.3, false).timeout.connect(func():
				if is_instance_valid(par) and par.is_inside_tree():
					Vfx.water_ring(par, land, water_y, 0.3, 1.5, 1.4, 0.3))
		var iron := h.get_node_or_null("Iron") as Node3D
		if iron:
			iron.visible = false)
	tw.tween_interval(0.3 if fast else 2.4)
	tw.tween_callback(h.queue_free)


# ================================================================ kıyı

## HIZ: kıyıdaki asker kadrajın dışındayken durur (40'tan çok askeri kimse görmezken her karede canlandırılıyordu). Yerleşsin
## diye ilk 3 saniye herkes işlenir; kutu gövdenin 4 m çevresi: kadraja girmeden uyanır. Kendi saati durduğu yerden sürdüğü
## için uyanınca duruşu atlamaz. Asker silinince onunla gider.
class EkranUykusu extends VisibleOnScreenNotifier3D:
	var _t := 3.0

	func _init() -> void:
		aabb = AABB(Vector3(-4.0, -3.0, -4.0), Vector3(8.0, 9.0, 8.0))

	func _process(delta: float) -> void:
		_t -= delta
		if _t > 0.0:
			return
		set_process(false)
		if DisplayServer.get_name() == "headless":      # başsız sunucu görünürlük bildirmez
			return
		var asker := get_parent()
		screen_entered.connect(asker.set_process.bind(true))
		screen_exited.connect(asker.set_process.bind(false))
		asker.set_process(is_on_screen())


## Diplokionion kıyısı: ordu, sancaklar, Sultan atının üstünde. Döner {"horse", "sultan", "army"}.
static func shore(parent: Node3D) -> Dictionary:
	var army: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	var in_kiyi := world_shift != 0.0
	for i in 46:
		var x := rng.randf_range(30.0, 120.0)
		var z := rng.randf_range(186.0, 204.0) + world_shift
		if Vector2(x, z).distance_to(Vector2(66.0, 194.0 + world_shift)) < 5.0:      # Sultan'ın ardı açık
			continue
		if in_kiyi and i % 3 == 1:      # üçte biri suya inmiş, üçer dörder öbek (hepsi sırtta tek sıra noktaydı); Sultan'ın iki yanı açık
			var ob := (i / 3) % 4
			x = [46.0, 52.5, 88.0, 94.0][ob] + rng.randf_range(-1.7, 1.7)
			z = [169.0, 175.0, 167.5, 174.0][ob] + rng.randf_range(-1.5, 1.5) + world_shift
		var s := Soldier.new([Color("2f5fa8"), Color("b3262d"), Color("e8e0d0"), Color("3a6b3a")][i % 4], "stand",
			["bork", "turban", "bork", "helm"][i % 4])
		s.set_meta("no_talk", true)
		s.position = Vector3(x, shore_y(x, z), z)
		s.rotation.y = PI + rng.randf_range(-0.4, 0.4)       # denize (−Z) bakar
		parent.add_child(s)
		if i % 3 == 0:
			s.equip("spear")
		elif not Scenery.HALK0:      # ASCI 44: kıyıdaki ordu savaşı seyreder: gösteren, elini siper eden, yanındakine anlatan
			s.rig.activity = ["", "goge_siper", "sohbet_el", "", "goge_isaret", "sohbet_dinle", "", "sohbet_iki_el", "goge_siper"][i % 9]
		s.add_child(EkranUykusu.new())
		army.append(s)
	for k in 7:
		var x := 36.0 + k * 13.0
		var z := 196.0 + (k % 2) * 4.0 + world_shift
		var y := shore_y(x, z)
		Props.cyl(parent, 0.06, 6.0, Vector3(x, y + 3.0, z), Color("4a3420"), Vector3.ZERO, 5)
		preload("res://scripts/world/ist/kumas.gd").bayrak(parent, Vector3(x, y + 5.85, z + 0.05), Vector3.BACK, 2.2, 1.4, [Color("b3262d"), Color("2e6a3a"), Color("e8e0d0")][k % 3], [], 8, "Sancak")
	var horse := Horse.new(Color("e4e0d8"), Color("b3262d"), "at_sultan")
	parent.add_child(horse)
	var sultan := Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	sultan.set_meta("spk", "SPK_FATIH")
	horse.mount(sultan)
	horse.position = Vector3(SULTAN_FROM.x, shore_y(SULTAN_FROM.x, SULTAN_FROM.z + world_shift), SULTAN_FROM.z + world_shift)
	horse.rotation.y = PI
	return {"horse": horse, "sultan": sultan, "army": army}


## Sultan'ın atı kıyıdan denize iner: t 0 kıyıda … 1 su göğsüne kadar (deniz dibine basar, su 1,15 m yukarıda)
static func ride_in(horse: Horse, t: float) -> void:
	var p := SULTAN_FROM.lerp(SULTAN_TO, clampf(t, 0.0, 1.0)) + Vector3(0, 0, world_shift)
	p.y = maxf(shore_y(p.x, p.z), -1.15)
	horse.position = p
	horse.speed = SULTAN_HIZ if t > 0.0 and t < 1.0 else 0.0


## Atın ayağı suda mı (tespit karesi ancak o zaman çekilir)
static func denizde(horse: Horse, derin := 0.2) -> bool:
	return horse.position.y < -derin


# ================================================================ zincir

## Zincirin z0–z1 (SeaWalls yereli) arasındaki kütüklerini ayrı düğüme alır: gemiler geçerken o parça suya indirilir
## (düğümün position.y'si). HornWorld bütün kütükleri tek ağda örüyor; o ağ gizlenir, aynı ölçülerle iki parça kurulur.
## Bulunamazsa null (eski sahne). Örnek: var kapi := SeaBattle.zincir_kapisi(walls, 133.0, 172.0)
static func zincir_kapisi(walls: SeaWalls, z0: float, z1: float) -> Node3D:
	if walls.world == null or walls.world.horn == null:
		return null
	var hw: Node3D = walls.world.horn
	var a: Vector3 = World1453.LANDMARKS["chain_s"]
	var b: Vector3 = World1453.LANDMARKS["chain_n"]
	var eski := hw.get_node_or_null("ZincirHatti") as Node3D
	if eski == null:
		return null
	eski.visible = false
	var yer := World1453.region("horn_chain").affine_inverse()
	var n := int(a.distance_to(b) / 6.0)
	var kapida := func(k: int) -> bool:
		var z := (yer * a.lerp(b, (k + 0.5) / n)).z
		return z > z0 and z < z1
	var DON = load("res://scripts/level/donanma.gd")
	var a1 := Vector3(a.x, -1.35, a.z)
	var b1 := Vector3(b.x, -1.35, b.z)
	DON.zincir_hatti(hw, a1, b1, n, func(k: int) -> bool: return not bool(kapida.call(k)), "ZincirSabit")
	return DON.zincir_hatti(hw, a1, b1, n, kapida, "ZincirKapisi")
