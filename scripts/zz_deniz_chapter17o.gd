extends Node3D
## Bölüm 17 (Osmanlı tarafı) — Kundak (Tolga · 28 Nisan 1453 gecesi, Haliç'in kuzey kıyısı, kıyı topları).
##
## Aynı gece, öbür kıyıdan: donanma Pınarlar Vadisi'nde demirli; kıyıda toplar. Galata'da bir ışık yanar
## (tespit karesi; kaynaklar kimin yaktığını tartışır). Tolga topçuların yanındadır: karanlıkta yaklaşan gemileri
## görür (bak ve E), topu doldurur ve nişan alır (GunDrill). Coco'nun fustası batar (tarih). Bir ateş çömleği demirli
## bir kadırgaya düşer: kova zinciriyle yangın söndürülür.
##   17O.1 Yangın çabuk söndü · 17O.2 Kadırganın kıçı yandı, ama gemi kurtuldu
## Perde II'de Kadri'nin mutfağına iyilik edildiyse (Siege.kadri_ally: 6a.1 yamaklık, 10Z.1 ziyafet, termos Kadri'de)
## Kadri yamaklarıyla gelir: kova zinciri hızlanır (Sakabaşı'na yeni bir yol). Mutfak 10Z'de yandıysa gelmez.
##   --autotest[=slow|kadri|alone]   (varsayılan: 17O.1; kadri/alone: iki kova, yangın kendi süresinde söner ya da sönmez)

const DON := preload("res://scripts/level/donanma.gd")
const MU := preload("res://scripts/level/mutfak.gd")
const WATER_Y := -0.35   # dalga tepesi (0.35) kıyı seviyesini (0) aşmasın
const GUN := Vector3(0.0, 0.0, -1.0)
const GALATA_LIGHT := Vector3(-70.0, 38.0, 30.0)
const GALATA_C := Vector2(-82.0, 42.0)   # Galata tepesinin merkezi (Haliç'e uzanan burun)
## Tek harita: Haliç, karşı şehir ve Galata World1453'ten gelir; ışık dünyanın Galata Kulesi'nde yanar
var in_world := true
var world: SiegeField
var galata_light := GALATA_LIGHT
const WALK := Rect2(-40.0, -38.0, 100.0, 38.7)   # oyuncunun dolaşabildiği kıyı alanı (x, z)
const FIRE_GALLEY := Vector3(18.0, 0.0, 7.0)
const GEMI_Y := -0.95           # kadırganın karinası yerelde 0,2: 0,4 m su çeker (-0,3 iken gövde suyun üstünde asılıydı)
const YANGIN_Y := 1.35          # güvertenin bir metre üstü: ateş, duman ve kova suyunun hedefi
const BUCKETS := Vector3(11.0, 0.0, -0.6)
const FIRE_TIME := 40.0
const KADRI_AT := Vector3(13.0, 0.0, 0.5)        # kıyının kenarında, zincirin deniz tarafında

var player: Player
var hud: Hud
var topcu: Soldier
## Kadri ve iki yamağı (müttefik): yangında gelir
var kadri: Person
var _kadri_crew: Array[Person] = []
var crew: Array[Soldier] = []
var drill: GunDrill
var gun_root: Node3D
var gun_pivot: Node3D
var gun_muzzle: Node3D
var gun_crew: CannonCrew
var cam: TespitCam
var lantern: Node3D
var _lantern_light: OmniLight3D
var coco_boat: Node3D
var ships: Array[Node3D] = []
var fire_nodes: Array[Node3D] = []
var _fire_snd: AudioStreamPlayer3D
var _coco_sunk := false     # vuruldu: batış tween'i sürer, _process yerini yazmaz (fusta yalnız yatıyordu)
var fire_glow: Node3D = null        # yangın kadırgasının turuncu lambası: söndürünce kapanır
var _fire_light: OmniLight3D
var _smoke: Node3D
var phase := "intro"
var _outcome := ""
var _photo := ""
var _acc := 0.0
var _last_acc := 0.0
var _spotted := false
var _water := 0
var _carry: Node3D
var carrying := false
var _carry_c: Carry
var _fire_t := 0.0
var _t := 0.0
var _approach := 0.0


func _ready() -> void:
	var v := GameState.autotest_variant
	if GameState.autotest and v in ["kadri", "alone"]:
		GameState.chapter_outcomes[6] = "6a.1" if v == "kadri" else "6b.1"
		GameState.chapter_outcomes.erase(10)
		var g: Dictionary = GameState.flags.get("given", {})
		g.erase("thermos")
		GameState.flags["given"] = g
	Siege.snapshot_page17()
	GameState.flags["siege_side"] = "O"
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	drill = GunDrill.new()
	hud.add_child(drill)
	drill.fired.connect(_on_fired)
	_build()
	_setup_gun_crew()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	Night.environment(self, 0.008)
	if in_world:
		var tw: Vector3 = World1453.LANDMARKS["galata_tower"]
		galata_light = World1453.region("springs").affine_inverse() * Vector3(tw.x, HornWorld.north_h(tw.x, tw.z, true) + 33.0, tw.z)
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 400)
	pm.subdivide_width = 100
	pm.subdivide_depth = 80
	w.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	w.material_override = sh
	w.position = Vector3(0, WATER_Y, 201.5)   # su kıyıdan (z 0) 1.5 m açıkta başlar: bataryaya taşmasın
	if not in_world:
		add_child(w)
	# Kıyı: kum, iskele, kıyı bataryası (toprak siper, üç top)
	# Kara: yürünen düz alan (bataryanın çevresi) + arkada ve yanlarda yükselen vadi yamaçları (Pınarlar Vadisi)
	var ground := Props.solid(self, Vector3(200, 1.0, 61), Vector3(0, -0.5, -29.5), Color.WHITE)
	ground.get_child(0).visible = false
	var noise := FastNoiseLite.new()
	noise.seed = 1704
	noise.frequency = 0.04
	var kusak_kit: GDScript = load("res://scripts/level/kenar_kusagi.gd")
	var lf := func(x: float, z: float) -> float:
		var dx := maxf(0.0, WALK.position.x - x) + maxf(0.0, x - WALK.end.x)
		var dz := maxf(0.0, WALK.position.y - z)
		var r := sqrt(dx * dx + dz * dz)
		var h := pow(r, 1.15) * 0.2 * clampf(-z / 25.0, 0.15, 1.0) + noise.get_noise_2d(x, z) * minf(r * 0.1, 2.5)
		if z > 1.0:
			h = lerpf(h, -2.5, clampf((z - 1.0) / 5.0, 0.0, 1.0))
		if in_world:
			# Kenarlarda dünyanın arazisiyle buluşur (Kasımpaşa sırtları, Galata tepesi)
			var wp := World1453.to_world("springs", Vector3(x, 0, z))
			var wh := HornWorld.north_h(wp.x, wp.z, true)
			# Bitiş çizgisinde dünyanın çizilen (iri ızgaralı) yüzeyi: kıyıda dünyanın kumsalı cetvelle kesilmiş dil gibi çıkıyordu
			var kenar := minf(minf(x + 170.0, 120.0 - x), z + 190.0)
			if kenar < 45.0:
				wh = lerpf(float(kusak_kit.dunya_y(wp.x, wp.z)), wh, smoothstep(0.0, 45.0, kenar))
			wh -= World1453.region("springs").origin.y
			h = lerpf(h, wh, smoothstep(40.0, 95.0, r))
		return h
	var lcf := func(x: float, z: float, y: float, steep: float) -> Color:
		var c := Color("26301f").lerp(Color("3a4228"), clampf(noise.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5, 0.0, 1.0))
		if y < 0.4 and z > -40.0:
			c = Color("5a4a36").lerp(Color("4a3e2e"), noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5)
		if in_world:
			# Kenara doğru dünyanın çimenine döner (HornWorld'ün rengi): bölgenin bittiği yerde cetvelle çizilmiş renk dikişi vardı
			var kenar := minf(minf(x + 170.0, 120.0 - x), z + 190.0) + noise.get_noise_2d(x * 1.5, z * 1.5) * 14.0
			var w2 := World1453.to_world("springs", Vector3(x, 0, z))
			c = c.lerp(Color("5e6a3e").lerp(Color("7a7048"), (0.5 + 0.5 * sin(w2.x * 0.011 + w2.z * 0.007)) * 0.5), 1.0 - smoothstep(6.0, 52.0, kenar))
		return c
	var tx1 := 120.0 if in_world else 200.0
	add_child(LowPoly.solid(LowPoly.terrain(-170.0, tx1, -190.0, 8.0, 74, 50, lf, lcf)))      # vadi yürünür
	if in_world:      # vadinin yanları ve ardı dünyanın sırtlarına bağlanır (kenarda uçurum vardı)
		kusak_kit.kur(self, "springs", Rect2(-170.0, -190.0, tx1 + 170.0, 190.0), lf, lcf)
	if in_world:
		world = World1453.build(self, "springs", [Rect2(-168.0, -188.0, tx1 + 166.0, 194.0)], true)
	# Suya inen ıslak kum ve kıyıda köpük (düz, boyasız bir levhaydı)
	DON.kumsal(self, WALK.get_center().x + 25.0 - WALK.size.x * 0.5 - 30.0, WALK.get_center().x + 25.0 + WALK.size.x * 0.5 + 30.0, -0.7, 1.9, WATER_Y, Color("54452f"), 17)
	# Toprak siper (katı): topların önünde
	# ASCI 44: düz kutuydu (tuğla desenli duvar gibi); görünen yüzü döküm toprak set
	Props.solid(self, Vector3(12.0, 1.1, 1.6), GUN + Vector3(0, 0.55, 1.8), Color.WHITE).get_child(0).visible = false
	preload("res://scripts/level/moloz.gd").toprak_set(self, 12.0, 1.12, 1.6, GUN + Vector3(0, 0, 1.8), Color("6a5a40"), 1722)
	for i in 3:
		var gx := -4.0 + i * 4.0
		var g := Node3D.new()
		g.position = GUN + Vector3(gx, 0, 0)
		add_child(g)
		# Kundak ve tekerlekler katı: topun içinden yürünmez (arkasına geçilir)
		Props.make_solid(Props.box(g, Vector3(1.4, 0.5, 2.6), Vector3(0, 0.3, 0), Color("5a3e26")))
		for sx: float in [-0.75, 0.75]:
			Props.make_solid(Props.cyl(g, 0.45, 0.14, Vector3(sx, 0.45, 0.6), Color("3a2a1c"), Vector3(0, 0, 90), 10))
		# Namlu muylu ekseninde döner (nişan): pivot çocukları
		var pv := Node3D.new()
		pv.name = "Pivot"
		pv.position = Vector3(0, 0.85, 0.2)
		pv.rotation.x = deg_to_rad(-9)
		g.add_child(pv)
		Props.cyl(pv, 0.34, 2.6, Vector3(0, 0, 0.45), Color("7a5a2a"), Vector3(90, 0, 0), 12)
		Props.cyl(pv, 0.42, 0.3, Vector3(0, 0, 1.62), Color("6a4a20"), Vector3(90, 0, 0), 12)
		Props.cyl(pv, 0.3, 0.2, Vector3(0, 0, -0.9), Color("6a4a20"), Vector3(90, 0, 0), 12)
		Props.cyl(pv, 0.2, 0.04, Vector3(0, 0, 1.78), Color("15120f"), Vector3(90, 0, 0), 12)
		if i == 1:
			gun_root = g
			gun_pivot = pv
			gun_muzzle = Node3D.new()
			gun_muzzle.position = Vector3(0, 0, 1.8)
			gun_muzzle.basis = Basis.looking_at(Vector3(0, 0, 1))
			pv.add_child(gun_muzzle)
		EsyaModel.top_bombard(g, pv)      # G28: yeni modeller açıkken kızak ve namlu modelle (nişan, ateş noktası aynı)
	Props.interactable(self, "gun", Vector3(1.8, 1.6, 2.8), GUN + Vector3(0, 0.8, 0.2))
	# Barut fıçıları, gülleler
	for i in 3:
		var bf := Props.cyl(self, 0.3, 0.7, GUN + Vector3(-7.0 + i * 0.7, 0.35, -1.8), Color("2e2a26"), Vector3.ZERO, 10)
		Props.make_solid(bf)
		if MU.esya(self, "esya_barut_fici", GUN + Vector3(-7.0 + i * 0.7, 0, -1.8), Vector3(0.62, 0.74, 0.62), i * 80.0) != null:
			bf.visible = false      # çemberli barut fıçısı (düz siyah silindirdi)
	for i in 6:
		var bl := Props.ball(self, 0.22, GUN + Vector3(6.5 + (i % 3) * 0.46, 0.22 + (i / 3) * 0.38, -1.6), Color("4e4c4a"), Vector3.ONE, 8)
		Props.make_solid(bl)
		EsyaModel.gulle(bl)      # G28: taş gülle modeli (katılık aynı)
	for x: float in [-8.0, 8.0]:
		Night.torch(self, GUN + Vector3(x, 0, -0.6), 2.2)
	topcu = Soldier.new(Color("b3262d"), "stand", "bork")
	topcu.set_meta("spk", "SPK_TOPCU")
	topcu.position = GUN + Vector3(-2.2, 0, -1.4)
	add_child(topcu)
	# Öbür iki topun başındaki topçular (orta top oyuncunun; yol açık)
	for i in 4:
		var s := Soldier.new([Color("2f5fa8"), Color("6a4a3a"), Color("8a6a4a"), Color("2f5fa8")][i], "stand", "bork" if i % 2 == 0 else "turban")
		s.position = GUN + Vector3([-4.9, -3.1, 3.1, 4.9][i], 0, -0.2)
		add_child(s)
		crew.append(s)
	_build_valley_camp(lf)
	# Demirli donanma: kıçları kıyıya, başları denize; ateş hattının (sol-ön) dışında, sağda sıra sıra
	var rng := RandomNumberGenerator.new()
	rng.seed = 1704
	var fg := _galley(FIRE_GALLEY, deg_to_rad(88))
	fg.name = "FireGalley"
	fire_glow = fg.get_meta("glow_ball") as Node3D
	var yer: Array = [[], []]      # iki ayrı kadırga örneği, her biri tek çizimde çoğalır (güvertesiz boş gövdelerdi)
	for i in 9:
		var p := Vector3(30.0 + i * 8.5, 0, 11.0 + rng.randf_range(-0.8, 0.8))
		yer[i % 2].append(Transform3D(Basis(Vector3.UP, PI + deg_to_rad(rng.randf_range(-5, 5))), p + Vector3(0, GEMI_Y, 0)))
	for i in 7:
		var p := Vector3(55.0 + i * 13.0, 0, 34.0 + rng.randf_range(-4, 4))
		yer[i % 2].append(Transform3D(Basis(Vector3.UP, PI + deg_to_rad(rng.randf_range(-20, 20))), p + Vector3(0, GEMI_Y, 0)))
	DON.filo(self, yer[0], func(o: Node3D) -> void: DON.kadirga(o, {"tohum": 1}), "Donanma0")
	DON.filo(self, yer[1], func(o: Node3D) -> void: DON.kadirga(o,
		{"tohum": 2, "tente": Color("4a5a3a"), "serit": Color("cfc09a"), "renk": Color("46321f"), "bant": Color("8a6a2a")}), "Donanma1")
	var isiklar: Array = []
	for t in 2:
		for k in yer[t].size():
			if (k + t) % 2 == 0:
				var fn := Node3D.new()
				fn.transform = yer[t][k]
				add_child(fn)
				DON.fener(fn, Vector3(0, 3.35, 6.95), 0.17)
				isiklar.append(fn.transform * Vector3(0, 3.5, 7.4))
	DON.fener_yansimasi(self, isiklar, WATER_Y, Vector4(0, 1, 2.6, 1))
	# Gemi nöbeti: başta denizi gözleyen, ortada usulca konuşan ikili, oturakta dinlenen (kadırgalar bomboştu)
	var tayfa: Array = []
	var sira := 0
	for t in 2:
		for x: Transform3D in yer[t]:
			sira += 1
			var bas := Transform3D(Basis(Vector3.UP, PI + 0.3 * sin(sira * 2.1)), Vector3(0.15 * sin(sira * 3.7), DON.KADIRGA_GUVERTE, -6.1))
			tayfa.append([x * bas, Scenery._H_AZAP.merged({"pose": "sit_ground" if sira % 3 == 0 else "sohbet_dinle"})])
			if sira % 2 == 0:
				var z := -1.6 - 0.5 * (sira % 4)
				tayfa.append([x * Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.0, DON.KADIRGA_GUVERTE + 0.295, z)), Scenery._H_ISCI.merged({"pose": "sohbet_el"})])
				tayfa.append([x * Transform3D(Basis(Vector3.UP, PI - 0.1), Vector3(0.03, DON.KADIRGA_GUVERTE + 0.295, z + 0.95)), Scenery._H_AZAP.merged({"pose": "sohbet_dinle"})])
			else:
				tayfa.append([x * Transform3D(Basis(Vector3.UP, 2.4), Vector3(0.0, DON.KADIRGA_GUVERTE + 0.295, 0.6)), Scenery._H_KIRMIZI.merged({"pose": "sit_ground"})])
	Crowd.place(self, tayfa, true)
	# Kova yığını (su kıyısında)
	for i in 5:
		if MU.esya(self, "esya_kova", BUCKETS + Vector3(-0.6 + (i % 3) * 0.44, 0, (i / 3) * 0.44), Vector3(0.4, 0.42, 0.4), i * 67.0) == null:
			Props.cyl(self, 0.18, 0.3, BUCKETS + Vector3(-0.6 + (i % 3) * 0.4, 0.15, (i / 3) * 0.4), Color("8a6440"), Vector3.ZERO, 8, 0.22)
	Props.interactable(self, "buckets", Vector3(1.8, 1.2, 1.6), BUCKETS + Vector3(0, 0.6, 0))
	# İskele: kıyıdan yanan kadırganın borda iskelesine
	var isk_kati := Props.solid(self, Vector3(2.2, 0.3, 5.0), Vector3(FIRE_GALLEY.x, 0.35, 2.0), Color.WHITE)
	isk_kati.get_child(0).visible = false
	isk_kati.set_meta("ground", true)      # duran kişi tahtaya basar (görünmez katı sayılmıyor, altındaki kıyıya iniyordu)
	DON.iskele(self, Vector3(FIRE_GALLEY.x, 0.5, 2.0), 2.2, 5.0, [-2.1, 0.1, 2.25], 17)
	Props.interactable(self, "galley_fire", Vector3(3.0, 2.4, 2.0), FIRE_GALLEY + Vector3(0, 1.2, -2.4))
	if not in_world:
		_far_galata()
	# Kıyı sınırı: sudan düşülmesin (iskele girişi açık), kara kenarları, iskelenin yanları ve ucu
	for seg in [[WALK.position.x, FIRE_GALLEY.x - 1.15], [FIRE_GALLEY.x + 1.15, WALK.end.x]]:
		var bw: float = seg[1] - seg[0]
		_barrier(Vector3(bw, 4.0, 0.4), Vector3(seg[0] + bw * 0.5, 2.0, 0.7))
	for sx: float in [-1.15, 1.15]:
		_barrier(Vector3(0.2, 4.0, 5.0), Vector3(FIRE_GALLEY.x + sx, 2.0, 2.0))
	_barrier(Vector3(2.4, 4.0, 0.2), Vector3(FIRE_GALLEY.x, 2.0, 4.6))
	# Kara tarafı açık: vadi ve ötesi (Pınarlar, Galata sırtları) yürünür
	lantern = Node3D.new()
	lantern.position = galata_light
	lantern.visible = false
	add_child(lantern)
	DON.isaret_feneri(lantern)      # parlayan küreydi
	_lantern_light = OmniLight3D.new()
	_lantern_light.light_color = Color("ffc060")
	_lantern_light.light_energy = 6.0
	_lantern_light.omni_range = 40.0
	lantern.add_child(_lantern_light)
	# Yaklaşan Venedik gemileri (karanlık, fenersiz)
	coco_boat = _enemy(Vector3(30.0, 0, 120.0), 9.0)
	for i in 2:
		ships.append(_enemy(Vector3(24.0 + i * 16.0, 0, 140.0), 16.0))
	if in_world:      # 17o→18 kıyı yolu; yol tablosunda satırı yoksa kurulmaz
		load("res://scripts/acikdunya/halic_yolu.gd").gerekirse(self, player, "springs")


## Tek harita dışı: karşı kıyının surları ve kıyıda Galata tepesi (yerel)
func _far_galata() -> void:
	Scenery.city_walls(self, 180.0, 260.0, 1.0, 1453)
	# Galata: Pınarlar Vadisi'yle aynı kıyıda, Haliç'e doğru uzanan tepe; üstünde Ceneviz kasabası ve kule
	var hf := func(x: float, z: float) -> float:
		var e := pow((x - GALATA_C.x) / 48.0, 2.0) + pow((z - GALATA_C.y) / 38.0, 2.0)
		return 17.0 * exp(-e) - 3.0
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		return Color("1e2418").lerp(Color("2c2a22"), clampf(y / 14.0, 0.0, 1.0))
	add_child(LowPoly.terrain(-175.0, 5.0, -20.0, 110.0, 48, 34, hf, cf))
	GalataView.build(self, hf, Vector2(GALATA_LIGHT.x, GALATA_LIGHT.z), GALATA_LIGHT.y, GALATA_C, 36.0, WATER_Y + 0.35)


## Pınarlar Vadisi'nde donanma ordugâhı (gece): yürünen alanın kenarında çadırlar, ateş başında oturan askerler,
## bağlı atlar, arabalar, erzak; yamaçlarda yüzlerce çadır ve ateş, servi ve çınarlar. Hiçbir yön boş kalmaz.
func _build_valley_camp(lf: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var colors := [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8"), Color("b8a888")]
	var bands := [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a")]
	# Yakın çadırlar (alanın arka ve yan kenarı)
	var near_tents := [Vector3(-33, 0, -33), Vector3(-21, 0, -35), Vector3(-8, 0, -34.5), Vector3(6, 0, -35), Vector3(20, 0, -33.5),
		Vector3(34, 0, -34), Vector3(48, 0, -32), Vector3(55, 0, -21), Vector3(-36, 0, -20), Vector3(56, 0, -9), Vector3(-36, 0, -8)]
	for i in near_tents.size():
		var t := Night.tent(self, near_tents[i], rng.randf_range(1.8, 2.6), colors[i % 4], bands[i % 4])
		t.rotation.y = rng.randf() * TAU
	# Ateş başları: oturan askerler, kazan
	for fp: Vector3 in [Vector3(-22, 0, -24), Vector3(14, 0, -26), Vector3(42, 0, -18), Vector3(-28, 0, -10)]:
		Night.campfire(self, fp, 1.0)
		for k in 4:
			var a := TAU * k / 4.0 + rng.randf_range(-0.3, 0.3)
			var sp := Person.new({"coat": [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8"), Color("3a6b3a")][k], "pants": Color("e8e0d0"),
				"hat": "bork" if k % 2 == 0 else "turban", "mustache": true, "beard": k == 1, "skin": Color("d9a07a")})
			sp.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
			sp.set_meta("no_talk", true)
			sp.position = fp + Vector3(cos(a), 0, sin(a)) * 1.5
			sp.rotation.y = atan2(-cos(a), -sin(a))
			add_child(sp)
			sp.set_activity("sit_ground")
	# Kenar donatısı: atlar, arabalar, çuvallar, fıçılar, mızrak sehpaları, sandıklar (toplu çizim)
	var dd := Dressing.new(1704)
	var spots := [[Vector3(-30, 0, -28), "_c_horses"], [Vector3(26, 0, -28), "_c_horses"], [Vector3(-12, 0, -29), "_c_armory"],
		[Vector3(4, 0, -28), "_c_barrel_pile"], [Vector3(38, 0, -26), "_c_table"], [Vector3(50, 0, -14), "_c_sacks"],
		[Vector3(-34, 0, -14), "_c_crates"], [Vector3(52, 0, -2), "_c_barrels"], [Vector3(-16, 0, -18), "_c_spears"],
		[Vector3(28, 0, -12), "_c_crates"], [Vector3(-34, 0, -1), "_c_firewood"], [Vector3(24, 0, -20), "_c_cart"]]
	for sp in spots:
		dd.at(sp[0], rng.randf() * TAU)
		dd.call(sp[1])
	# Bataryayla ordugâh arası: cephane yığınları, barut çadırı, at sırası, arabalar (topçu yolları açık kalır)
	var mid := [[Vector3(-26, 0, -12), "_c_barrel_pile"], [Vector3(-18, 0, -13), "_c_crates"], [Vector3(-10, 0, -16), "_c_sacks"],
		[Vector3(8, 0, -15), "_c_barrels"], [Vector3(16, 0, -13), "_c_crates"], [Vector3(34, 0, -6), "_c_cart"],
		[Vector3(40, 0, -26), "_c_horses"], [Vector3(46, 0, -28), "_c_horses"], [Vector3(-4, 0, -24), "_c_hay"],
		[Vector3(-30, 0, -22), "_c_spears"], [Vector3(30, 0, -20), "_c_firewood"], [Vector3(-40, 0, -30), "_c_barrels"]]
	for sp in mid:
		dd.at(sp[0], rng.randf() * TAU)
		dd.call(sp[1])
	dd.build(self)
	# İkinci sıra çadırlar (öbekler, arada geçit)
	for tp: Vector3 in [Vector3(-28, 0, -26), Vector3(-14, 0, -22), Vector3(2, 0, -21), Vector3(18, 0, -23), Vector3(32, 0, -27),
			Vector3(-6, 0, -30), Vector3(44, 0, -10)]:
		var t := Night.tent(self, tp, rng.randf_range(1.6, 2.2), colors[rng.randi() % 4], bands[rng.randi() % 4])
		t.rotation.y = rng.randf() * TAU
	# Güllelerin piramidi ve barut deposu (topların arkasında, yolun kenarında)
	for k in 10:
		var lay := 0 if k < 6 else (1 if k < 9 else 2)
		var idx := k if lay == 0 else (k - 6 if lay == 1 else 0)
		var bl := Props.ball(self, 0.22, GUN + Vector3(10.0 + (idx % 3) * 0.44 + lay * 0.22, 0.22 + lay * 0.36, -3.2 + (idx / 3) * 0.44 + lay * 0.22), Color("4e4c4a"), Vector3.ONE, 8)
		EsyaModel.gulle(bl)
	# Dolaşan askerler: nöbet, su taşıyan, sohbet eden
	var nodes: Array[Vector3] = []
	for k in 24:
		nodes.append(Vector3(rng.randf_range(WALK.position.x + 3.0, WALK.end.x - 3.0), 0.0, rng.randf_range(-32.0, -8.0)))
	for k in 7:
		var w := Person.new({"coat": [Color("b3262d"), Color("2f5fa8"), Color("6a4a3a"), Color("3a6b3a")][k % 4], "pants": Color("e8e0d0"),
			"hat": "bork" if k % 2 == 0 else "turban", "mustache": true, "skin": Color("d9a07a")})
		w.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
		w.set_meta("no_talk", true)
		w.position = nodes[k * 3]
		add_child(w)
		var wk := Walker.new()
		wk.person = w
		wk.nodes = nodes
		wk.seed_value = 40 + k
		wk.space_owner = self
		add_child(wk)
	# Yamaçlar: yüzlerce çadır ve ateş, ağaçlar (deniz ve Galata tarafı hariç)
	var avoid := [Rect2(WALK.position.x - 4.0, WALK.position.y - 4.0, WALK.size.x + 8.0, WALK.size.y + 10.0),
		Rect2(-400.0, -2.0, 800.0, 400.0), Rect2(-180.0, -30.0, 120.0, 200.0)]
	Scenery.camp(self, Vector3(10, 0, -40), 30.0, 150.0, 320, avoid, lf, 1705, true)
	Scenery.trees(self, Vector3(10, 0, -40), 25.0, 170.0, 140, avoid, lf, 1706)
	var fires: Array = []
	for i in 120:
		var a := rng.randf() * TAU
		var r := rng.randf_range(35.0, 160.0)
		var p := Vector3(10.0 + sin(a) * r, 0, -40.0 + cos(a) * r)
		if Scenery._blocked(p, avoid):
			continue
		p.y = lf.call(p.x, p.z)
		fires.append(Scenery._t(p, Vector3.ZERO, Vector3.ONE * rng.randf_range(0.8, 1.6)))
	DON.atesler(self, fires)      # taş halkalı, odunlu, alevli (yerden 30 cm yukarıda duran parlak kürelerdi)


## Orta top: elle doldurma, nişan, balistik atış (CannonCrew). Malzeme yerleri bataryanın arkasında.
func _setup_gun_crew() -> void:
	gun_crew = CannonCrew.new()
	add_child(gun_crew)
	gun_crew.player = player
	gun_crew.hud = hud
	gun_crew.pivot = gun_pivot
	gun_crew.muzzle = gun_muzzle
	gun_crew.recoil_node = gun_root
	gun_crew.aim_spot = GUN + Vector3(0, 0, -3.4)
	gun_crew.supplies = {"powder": GUN + Vector3(-6.3, 0, -2.9), "wad": GUN + Vector3(-1.4, 0, -3.6),
		"ball": GUN + Vector3(6.95, 0, -2.7), "rammer": GUN + Vector3(1.9, 0, -3.6)}
	gun_crew.spawn = ["wad"]
	gun_crew.target = func() -> Vector3: return coco_boat.global_position + Vector3(0, 0.8, 0)
	gun_crew.hit_radius = 5.5
	gun_crew.tolerance = 30.0
	gun_crew.ground_y = WATER_Y
	gun_crew.design_elev = 8.0
	gun_crew.pitch_min = -3.0
	gun_crew.pitch_max = 25.0
	gun_crew.yaw_limit = 30.0
	gun_crew.setup()
	drill.bind(gun_crew)


## Görünmez duvar (kıyı ve kara kenarı).
func _barrier(size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	add_child(b)


func _galley(p: Vector3, yaw: float) -> Node3D:
	var g := Node3D.new()
	g.position = p + Vector3(0, GEMI_Y, 0)
	g.rotation.y = yaw
	add_child(g)
	DON.kadirga(g, {"tohum": 3})
	var f := DON.fener(g, Vector3(0, 3.35, 6.95), 0.17)
	g.set_meta("glow_ball", f)      # yangın kadırgasında söndürünce kapanır (_dawn)
	return g


func _enemy(p: Vector3, length: float) -> Node3D:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = PI
	add_child(g)
	var h := length * 0.5
	var ks := [
		{"z": -h - 0.6, "w": 0.06, "top": 1.7, "bottom": 0.9},
		{"z": 0.0, "w": length * 0.14, "top": 1.3, "bottom": -0.35},
		{"z": h + 0.4, "w": length * 0.07, "top": 1.8, "bottom": 0.5},
	]
	g.add_child(LowPoly.hull(ks, Color("2a2018"), Color("2a3a5a"), 1.15))
	# Güverte, sarılı yelken, suda kürekler ve kürekçiler: karanlıktan gelen Venedik kadırgası (tek çubuklu boş gövdeydi)
	var Gemi := preload("res://scripts/level/gemi.gd")
	Gemi.guverte(g, ks, 0.75, -h * 0.9, h * 0.9, Color("5a4630"), 0.08, int(length))
	Gemi.latin_takim(g, ks, Vector3(0, 0.75, -length * 0.08), length * 0.7, {"acik": false, "hilal": false, "bayrak": Color("7a1e22")})
	var bk: Array = []
	var kisi: Array = []
	var say := int(length * 0.55)
	var Don := preload("res://scripts/level/donanma.gd")
	var ot := Gemi.Ag.new()      # oturaklar (kürekçiler havada çömeliyordu): üstü kalçanın altında
	for k in say:
		var z := lerpf(-h * 0.55, h * 0.6, float(k) / maxf(1.0, say - 1))
		for sx: float in [-1.0, 1.0]:
			var e: float = Gemi.en(ks, 1.2, z)
			bk.append([Vector3(sx * (e * 0.45 - 0.3), 1.68, z + 0.52), Vector3(sx * (e + 2.7), -0.05, z + 0.3 + 0.1 * sin(k * 2.0))])      # sap ellerde (ölçüldü; sırtındaydı)
			Don.kutu(ot, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * e * 0.52, 1.04, z + 0.09)), Vector3(0.3, 0.06, e * 0.84), Color("5e4a34").darkened(0.05 * (k % 3)), 0.01)
			for ax: float in [0.2, 0.84]:
				Don.kutu(ot, Transform3D(Basis(), Vector3(sx * e * ax, 0.88, z + 0.09)), Vector3(0.05, 0.27, 0.24), Color("46361f"), 0.01)
			# Kürek başında, ayrı ayrı gemiciler (hepsi elleri boş oturan aynı kırmızı takkeliydi)
			kisi.append([Transform3D(Basis(), Vector3(sx * e * 0.45, 0.75, z)),
				{"side": "C", "coat": [Color("4a4038"), Color("3a4250")][(k + int(sx > 0.0)) % 2], "hat": "none", "pose": "row", "tip": ["venedik_denizci", "latin_halk"][(k + int(sx > 0.0)) % 2]}])
	Gemi.kurekler(g, bk)
	Gemi._koy(g, ot, Gemi._iki_yuz(), "Oturaklar")
	Crowd.place(g, kisi, true)
	return g


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH17O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH17O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.global_position = GUN + Vector3(1.6, 0.05, -2.6)
	player.face(topcu.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Topçubaşı'nın sözleri oyuncu serbestken (30 sn donuk açılış); ışık ancak söz bitince görünür
	player.frozen = false
	hud.set_objective(tr("UI_OBJ17O_LISTEN"), topcu, 1.9)
	# 29o'da Baltaoğlu'nun kürekçisiydi: neden kıyı topçusunun yamağı olduğu (öteki Osmanlı sayfaları gibi Nihat açar)
	hud.say_chain([["SPK_NIHAT", "D17O_N_01"], ["SPK_TOPCU", "D17O_A_01"], ["SPK_TOLGA", "D17O_T_01"], ["SPK_TOPCU", "D17O_A_02"]])
	while hud.chain_busy():
		await get_tree().process_frame
	# Galata'da ışık: tespit
	lantern.visible = true
	Audio.sfx("radio_beep", -10.0)
	await hud.say("SPK_TOPCU", "D17O_A_LIGHT")
	hud.bark("SPK_NIHAT", "D17_N_RADIO_LIGHT", 5.0)
	player.frozen = false
	hud.set_objective(GameState.tr_pad("UI_OBJ17_LIGHT"), galata_light)
	Lore.scatter(self, "17o")
	cam = TespitCam.new(player, hud, lantern, "siege17")
	hud.add_child(cam)
	cam.max_dist = 260.0
	cam.cone_deg = 8.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else 22.0):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	lantern.visible = false
	hud.set_objective("")
	await hud.say("SPK_TOLGA", "D17O_T_SHOT" if cam.done else "D17O_T_MISSED")
	# Gözcülük: karanlıkta yaklaşan gemiyi gör
	phase = "watch"
	hud.set_objective(GameState.tr_pad("UI_OBJ17O_WATCH"))
	await hud.say("SPK_TOPCU", "D17O_A_WATCH")
	if GameState.autotest:
		_spot()
	# Karanlıkta gemiyi göremeyen oyuncu burada sonsuza dek kalıyordu (işaret, hatırlatma, süre yoktu): 25 sn'de işaret
	# belirir, 60 sn'de gözcü kendisi görür
	var wt := 0.0
	var marked := false
	while not _spotted:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		wt += get_process_delta_time()
		if wt > 25.0 and not marked:
			marked = true
			hud.set_objective(GameState.tr_pad("UI_OBJ17O_WATCH"), coco_boat, 2.0)
		if wt > 60.0:
			_spot()
		if Input.is_action_just_pressed("interact") and _looking_at(coco_boat.global_position + Vector3(0, 1, 0), 10.0):
			_spot()
	hud.set_objective("")
	# Top: iki atış
	player.frozen = true
	player.global_position = GUN + Vector3(0.0, 0.05, -2.3)
	player.face(coco_boat.global_position + Vector3(0, 1.0, 0))
	for shot in 2:
		phase = "drill"
		await hud.say("SPK_TOPCU", "D17O_A_LOAD_%d" % (shot + 1))
		gun_crew.objective_head = tr("UI_OBJ17O_GUN")
		drill.start(0.3 + shot * 0.15, 0.2)
		while drill.active:
			await get_tree().process_frame
		hud.set_objective("")
		await _shot(shot)
		if _coco_sunk:      # ilk gülle tam isabet: batmış gemiye ikinci atış yok
			break
	await _fire_step()
	await _dawn()
	await _end_chapter()


func _looking_at(p: Vector3, cone: float) -> bool:
	var cam3 := player.camera
	var to := p - cam3.global_position
	return rad_to_deg((-cam3.global_transform.basis.z).angle_to(to.normalized())) < cone


func _spot() -> void:
	if _spotted:
		return
	_spotted = true
	Audio.sfx("church_bell", -8.0, 1.8)
	hud.bark("SPK_TOLGA", "D17O_T_SPOT", 3.0)
	for s in crew:
		s.look_target = coco_boat


func _on_fired(acc: float) -> void:
	_acc = maxf(_acc, acc)
	_last_acc = acc


## Fustayı Tolga'nın güllesi vurdu mu. Elle atışta yalnız gerçek çarpma (17 m açığa düşen gülle de isabet sayılıyordu)
func _vurdu() -> bool:
	return _last_acc >= (0.99 if drill.physical else 0.6)


func _shot(n: int) -> void:
	# Elle atışta (CannonCrew) alev, duman, geri tepme ve güllenin düştüğü yer zaten gösterildi
	if not drill.physical:
		Audio.sfx("cannon", 0.0)
		Vfx.explosion(self, GUN + Vector3(0, 1.0, 2.6), 0.7)
		player.shake(0.6)
		await get_tree().create_timer(1.0, false).timeout
	var hitp := coco_boat.global_position
	# İlk atış tam isabetse gemi o anda batar ("İSABET!" yazıp patlayan gemiye "Yakın! Bir daha!" deniyordu)
	if n == 0 and not (drill.physical and _vurdu()):
		if not drill.physical:
			Vfx.explosion(self, hitp + Vector3(randf_range(-6, 6), 0.3, randf_range(-6, 6)), 0.5)
			Audio.sfx("splash", -2.0)
		# "Nişanı sola" yalnız gülle sağa kaçtıysa; öteki ıskada yönü ekrandaki ölçü söyler
		if _last_acc >= 0.5:
			await hud.say("SPK_TOPCU", "D17O_A_NEAR")
		elif not drill.physical or gun_crew.miss_dir == "right":
			await hud.say("SPK_TOPCU", "D17O_A_MISS")
		else:
			await get_tree().create_timer(1.6, false).timeout
		return
	if drill.physical and not _vurdu():
		# Iskaladık: yandaki top ateşler ve Coco'nun fustasını o vurur
		await get_tree().create_timer(0.6, false).timeout
		Audio.sfx("cannon", -2.0, 0.9)
		Vfx.explosion(self, GUN + Vector3(4.0, 1.3, 2.4), 0.8)
		await get_tree().create_timer(1.3, false).timeout
		hitp = coco_boat.global_position      # fusta o arada yol aldı
	# Coco'nun fustası vurulur (tarih). Kimin topuyla olduğunu isabet belirler.
	Vfx.explosion(self, hitp + Vector3(0, 0.6, 0), 1.2)
	Audio.sfx("explosion_big", -2.0)
	var fire := OmniLight3D.new()
	fire.light_color = Color("ff8a3a")
	fire.light_energy = 5.0
	fire.omni_range = 20.0
	fire.position = Vector3(0, 2.0, 0)
	coco_boat.add_child(fire)
	_coco_sunk = true
	_wreck_swimmers()
	var crackle := Audio.loop_at("fire_crackle", coco_boat, -6.0)
	Audio.sfx_at("wood_creak", coco_boat, -2.0)
	for k in 3:
		get_tree().create_timer(1.6 + k * 1.9, false).timeout.connect(func():
			if is_instance_valid(coco_boat):
				Audio.sfx_at("splash", coco_boat, -4.0 - k * 2.0))
	var tw := create_tween().set_parallel()
	if crackle:
		tw.tween_property(crackle, "volume_db", -40.0, 6.5)
	tw.tween_property(coco_boat, "rotation:x", deg_to_rad(-20), 5.0)
	tw.tween_property(coco_boat, "position:y", -3.0, 7.0)
	tw.tween_property(fire, "light_energy", 0.0, 7.0)
	GameState.flags["siege_gun_hit"] = _vurdu()
	await hud.say("SPK_TOPCU", "D17O_A_HIT_YOU" if _vurdu() else "D17O_A_HIT_OTHER")
	await hud.say("SPK_TOLGA", "D17O_T_HIT")


## Batan fustadan suya atlayanlar ("Suda insanlar var": suda kimse yoktu)
func _wreck_swimmers() -> void:
	var base := coco_boat.global_position
	for i in 3:
		var s := Person.new({"coat": [Color("5a6a7a"), Color("7a4a3a"), Color("6a5a40")][i], "pants": Color("3a3028")})
		s.set_meta("gderi_tip", "venedik_denizci")      # G25b: kadro modeli tipi
		s.set_meta("no_talk", true)
		s.set_meta("no_audit", true)
		add_child(s)
		s.global_position = Vector3(base.x + [-3.5, 2.5, 4.5][i], -1.25, base.z + [-4.0, -6.5, 2.0][i])
		s.rotation.y = randf() * TAU
		s.set_activity("swim")


func _fire_step() -> void:
	# Ateş çömleği demirli bir kadırgaya düşer
	var g := get_node_or_null("FireGalley") as Node3D
	var fp := FIRE_GALLEY + Vector3(0, YANGIN_Y, 0)
	Vfx.explosion(self, fp, 0.8)
	Audio.sfx("explosion_small", -2.0)
	_fire_light = OmniLight3D.new()
	_fire_light.position = fp + Vector3(0, 1.0, 0)
	_fire_light.light_color = Color("ff8a3a")
	_fire_light.light_energy = 6.0
	_fire_light.omni_range = 18.0
	add_child(_fire_light)
	_fire_snd = Audio.loop_at("fire_crackle", _fire_light, -2.0)    # kadırga 40 sn çıtırtısız yanıyordu
	for i in 6:
		var f := Flame.blaze(self, 0.35, 1.4, fp + Vector3(randf_range(-1.5, 1.5), 0.2, randf_range(-3, 3)))      # alev (eskiden turuncu koni)
		fire_nodes.append(f)
	# Duman ve kıvılcım sütunu (yangın söndükçe azalır)
	_smoke = Vfx.smolder(self, fp + Vector3(0, 0.5, 0), 1.4, true)
	await hud.say("SPK_TOPCU", "D17O_A_FIRE")
	player.frozen = false
	phase = "fire"
	_fire_t = FIRE_TIME
	_pours = 0.0
	_start_brigade()
	_update_fire_objective()
	if GameState.autotest:
		var v := GameState.autotest_variant
		var n := 1 if v in ["slow", "kadri", "alone"] else 4
		for i in n:
			_on_interact("buckets")
			_on_interact("galley_fire")
		if v == "slow":
			_fire_t = 0.01
		elif v in ["kadri", "alone"]:
			# İki kova: biri hemen, sonuncusu süre bitmeden (zincir son birimi bırakır: son kovayı oyuncu döker)
			_last_bucket_bot()
		else:
			_pours = POUR_GOAL
	while phase == "fire":
		await get_tree().process_frame
	_stop_brigade()
	hud.set_chase("", 0.0)
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	if carrying:
		_drop()


## kadri/alone testleri: ikinci (son) kova yangının son iki saniyesinde dökülür.
func _last_bucket_bot() -> void:
	while phase == "fire" and _fire_t > 2.0:
		await get_tree().process_frame
	if phase == "fire":
		_on_interact("buckets")
		_on_interact("galley_fire")


func _update_fire_objective() -> void:
	var done := mini(int(round(_pours)), POUR_GOAL)
	if carrying:
		hud.set_objective(tr("UI_OBJ17O_POUR") % [done, POUR_GOAL], FIRE_GALLEY + Vector3(0, 1.4, -2.6))
	else:
		hud.set_objective(tr("UI_OBJ17O_BUCKET") % [done, POUR_GOAL], BUCKETS + Vector3(0, 1.0, 0))


# ---------------------------------------------------------------- kova zinciri
## Yangında bütün askerler katılır: biri denizden kovayı doldurur, kova elden ele iskeleye geçer, sondaki asker
## suyu alevlere savurur (su yayı, buhar). Askerlerin her kovası yangını biraz söndürür; oyuncu kendi kovalarıyla
## yetişirse vaktinde söner.
const POUR_GOAL := 10
const CHAIN_PTS := [Vector3(12.2, 0.0, 0.35), Vector3(13.6, 0.0, -0.15), Vector3(15.0, 0.0, -0.45), Vector3(16.4, 0.0, -0.6),
	Vector3(17.15, 0.5, 0.7), Vector3(18.85, 0.5, 1.8), Vector3(17.15, 0.5, 2.9), Vector3(18.85, 0.5, 4.0)]
const NPC_POUR := 0.28          # bir asker kovası: yangının ~%3'ü
var _pours := 0.0
var _chain: Array[Soldier] = []
var _chain_t := 0.0
var _brigade_on := false


func _start_brigade() -> void:
	_brigade_on = true
	_chain_t = 1.8
	var coats := [Color("2f5fa8"), Color("6a4a3a"), Color("8a6a4a"), Color("b3262d"), Color("3a6b3a")]
	for i in CHAIN_PTS.size():
		var s := Soldier.new(coats[i % coats.size()], "stand", "bork" if i % 2 == 0 else "turban")
		# Bataryadan ve ordugâhtan koşarak gelirler
		s.position = GUN + Vector3(-6.0 + i * 1.7, 0, -6.0 - (i % 3) * 1.5)
		add_child(s)
		s.rig.activity = "carry"
		_chain.append(s)
		var to: Vector3 = CHAIN_PTS[i]
		# İskeledekiler (y 0,5) önce iskelenin başına (z -0,5) koşar, oradan kalasa basar: eskiden iskelenin ayak izinde
		# yerde (y 0) durup kalasın içinden yükseliyorlardı
		var mid := Vector3(to.x, 0.0, minf(to.z, -0.9 if to.y > 0.1 else -0.4))
		s.rotation.y = atan2(mid.x - s.position.x, mid.z - s.position.z)
		var d := s.position.distance_to(mid)
		var tw := create_tween()
		tw.tween_property(s, "position", mid, d / 4.5 if not GameState.autotest else 0.05)
		tw.tween_callback(func(): s.rotation.y = atan2(to.x - mid.x, to.z - mid.z))
		if to.y > 0.1:
			tw.tween_property(s, "position", Vector3(to.x, to.y, -0.45), 0.25 if not GameState.autotest else 0.05)
		tw.tween_property(s, "position", to, 0.4 if not GameState.autotest else 0.05)
		tw.tween_callback(func(): s.look_target = fire_nodes[0] if not fire_nodes.is_empty() else null)
	# Topçubaşı da bağırarak yönetir
	topcu.look_target = _chain[0]
	if Siege.kadri_ally():
		_kadri_arrives()


## Kovalarla koşup gelir: varış noktasının 9 m gerisinden (mutfak tarafı) koşar.
func _run_in(p: Person, to: Vector3) -> void:
	# Koşu topların önündeki toprak siperin (x −6..6, z 0..1,6; satır 145) içinden başlamasın: başlangıç siperin doğu
	# ucunun ötesinde (Kadri x 4'ten koşuyor, siperin içinden geçiyordu: PACE VISAUDIT insolid)
	var back := 9.0
	if absf(to.z - (GUN.z + 1.8)) < 1.3:
		back = minf(back, maxf(to.x - 6.6, 0.5))
	p.position = to - Vector3(sin(p.rotation.y), 0, cos(p.rotation.y)) * back
	if Stage.fast():
		p.position = to
		return
	var tw := p.create_tween()
	tw.tween_property(p, "position", to, 2.6)


## Kadri ve iki yamağı mutfaktan kovalarla koşar: kıyının kenarında dururlar, zincir onlarla hızlanır.
func _kadri_arrives() -> void:
	kadri = Person.new({"face": "kadri", "coat": Color("f3efe4"), "pants": Color("6a5a48"), "hat": "cook", "mustache": true,
		"hair": Color("2a1e14"), "apron": Color("e8e2d4"), "skin": Color("d9a07a")})
	kadri.set_meta("spk", "SPK_KADRI")
	kadri.set_meta("no_talk", true)
	add_child(kadri)
	kadri.rotation.y = PI * 0.5
	_kovali(kadri)
	_run_in(kadri, KADRI_AT)       # mutfaktan koşarak gelir (kıyıda tek karede beliriyordu)
	for k in 2:
		var y := Person.new({"coat": Color("e8e2d4"), "pants": Color("6a5a48"), "hat": "none", "apron": Color("d8d0c0"),
			"hair": [Color("3a2a1e"), Color("5a3a1e")][k], "n": 170 + k})
		y.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		y.set_meta("no_talk", true)
		add_child(y)
		y.rotation.y = PI * 0.5
		_kovali(y)
		_run_in(y, KADRI_AT + Vector3(1.3 + k * 1.3, 0, -0.05 - k * 0.1))
		_kadri_crew.append(y)
	hud.bark("SPK_KADRI", "D17O_K_COME", 3.5)


## G38: kovayla koşar (elleri boş, yük taşır gibi uzanmıştı; repliği "kovaları getirdik"). GDERI_KOVA170=1: eskisi
static var KOVA := not OS.has_environment("GDERI_KOVA170")

func _kovali(p: Person) -> void:
	if KOVA:
		p.give_tool("bucket")
	else:
		p.set_activity("carry")


func _stop_brigade() -> void:
	_brigade_on = false
	for s in _chain:
		if is_instance_valid(s):
			s.rig.activity = ""
			s.look_target = null


func _brigade_tick(delta: float) -> void:
	if not _brigade_on:
		return
	_chain_t -= delta
	if _chain_t > 0.0:
		return
	_chain_t = 1.0 if kadri else 1.5          # Kadri'nin yamakları kovaları doldurup uzatır
	# İlk asker kovayı denizden doldurur, kova elden ele geçer
	var b := Node3D.new()
	add_child(b)
	Props.cyl(b, 0.2, 0.34, Vector3.ZERO, Color("8a6440"), Vector3.ZERO, 8, 0.24)
	Props.cyl(b, 0.2, 0.02, Vector3(0, 0.15, 0), Color("4a78a8"), Vector3.ZERO, 8)
	if KOVA:
		EsyaModel.degistir(b, "esya_kova", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 1), "y": "merkez", "golge": false})      # elden ele geçen kova da model
	b.position = (CHAIN_PTS[0] as Vector3) + Vector3(0, 0.3, 0.9)
	Audio.sfx("splash", -20.0, 1.3)
	var dip := (CHAIN_PTS[0] as Vector3) + Vector3(0, 0, 0.9)
	Vfx.water_ring(self, dip, WATER_Y, 0.2, 0.9, 1.0, 0.45)      # kova suya daldırılır (yayma P2)
	Vfx.water_drops(self, Vector3(dip.x, WATER_Y, dip.z), WATER_Y, 4)
	var tw := create_tween()
	tw.tween_property(b, "position", (CHAIN_PTS[0] as Vector3) + Vector3(0, 1.05, 0.3), 0.35)
	for i in range(1, CHAIN_PTS.size()):
		tw.tween_property(b, "position", (CHAIN_PTS[i] as Vector3) + Vector3(0, 1.05, 0.3), 0.26).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _npc_throw(b))


func _npc_throw(b: Node3D) -> void:
	if not _brigade_on or fire_nodes.is_empty():
		b.queue_free()
		return
	var last: Soldier = _chain[_chain.size() - 1]
	last.rig.egil(-0.18, 0.15, 0.3)
	var aim := FIRE_GALLEY + Vector3(randf_range(-2.5, 2.5), YANGIN_Y, randf_range(-0.8, 0.6))
	_water_arc(b.global_position + Vector3(0, 0.2, 0), aim)
	b.queue_free()
	await get_tree().create_timer(0.45, false).timeout
	_extinguish(NPC_POUR, aim)


## Su yayı: kovadan savrulan damlalar parabolle ateşe düşer.
func _water_arc(from: Vector3, to: Vector3) -> void:
	DON.su_savur(self, from, to)


## Yangın biraz söner: buhar, ses; her tam birimde bir alev kaybolur, ışık azalır.
func _extinguish(amount: float, at: Vector3) -> void:
	var before := int(_pours)
	_pours += amount
	Vfx.steam(self, at, true, 3.0)
	Audio.sfx("splash", -8.0, randf_range(0.8, 1.1))
	if int(_pours) > before:
		var remove := int(_pours) - before
		for i in remove:
			if fire_nodes.size() > int(float(POUR_GOAL - int(_pours)) * 0.6) and not fire_nodes.is_empty():
				var f: Node3D = fire_nodes.pop_back()
				f.queue_free()
		if _fire_light:
			_fire_light.light_energy = 6.0 * clampf(1.0 - _pours / POUR_GOAL, 0.0, 1.0)
		if _fire_snd:
			_fire_snd.volume_db = lerpf(-2.0, -30.0, clampf(_pours / POUR_GOAL, 0.0, 1.0))
		if _smoke:
			_smoke.scale = Vector3.ONE * clampf(1.0 - _pours / POUR_GOAL, 0.25, 1.0)
	_update_fire_objective()


func _drop() -> void:
	carrying = false
	if _carry:
		_carry.queue_free()
		_carry = null
		player.free_hold = Vector3.INF
	player.speed_mult = 1.0


func _dawn() -> void:
	var quick := _pours >= POUR_GOAL
	for f in fire_nodes:
		f.visible = false
	if fire_glow:
		fire_glow.visible = false       # kadırganın turuncu lambası da söner: ekranda alev kalmaz
	if _fire_light:
		_fire_light.light_energy = 0.0
	Night.dawn(self)                    # şafak kartından sonra gök ağarır (gece kalıyordu)
	DON.isik_gucu(0.25)                 # fenerlerin sudaki ışığı da solar
	if _fire_snd:
		_fire_snd.stop()
	if _smoke and quick:
		_smoke.queue_free()
		_smoke = null
	await hud.say("SPK_TOPCU", "D17O_A_OUT" if quick else "D17O_A_BURNED")
	await hud.fade_to(1.0, 1.0)
	await hud.card([[tr("UI_CH17O_DAWN"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_TOPCU", "D17O_A_DAWN_SAVED" if quick else "D17O_A_DAWN")    # kurtulan kadırgaya "yandı" denmesin
	await hud.say("SPK_TOLGA", "D17O_T_END")
	if kadri:
		# Tolga kıyıda Kadri'nin yanına gider (zincirdekilerin arasından değil, önünden bakar)
		await hud.fade_to(1.0, 0.4)
		kadri.set_activity("")
		player.global_position = KADRI_AT + Vector3(-0.4, 0.05, -2.0)
		player.face(kadri.global_position + Vector3(0, 1.5, 0))
		kadri.look_target = player
		await hud.fade_to(0.0, 0.4)
		kadri.talking = true
		await hud.say("SPK_KADRI", "D17O_K_DAWN" if quick else "D17O_K_DAWN_BURNED")
		kadri.talking = false
	await hud.say("SPK_NIHAT", "D17_N_END_ANY")     # kalan kayıt sayısı tarafa ve yola göre değişir (Siege.ORDER)
	_outcome = "17O.1" if quick else "17O.2"
	Siege.record(17, _photo, "SIEGE_NOTE_17O_%s" % _outcome.split(".")[1])


func _process(delta: float) -> void:
	_t += delta
	# Düşme kurtarması: bir yerden kayıp haritanın altına düşerse bataryaya dön
	if player and player.global_position.y < -3.0:
		player.global_position = GUN + Vector3(0.0, 0.05, -2.3)
		player.velocity = Vector3.ZERO
	if lantern and lantern.visible:
		_lantern_light.light_energy = 6.0 if fmod(_t, 1.2) < 0.7 else 1.0
	if phase in ["watch", "drill"]:
		_approach = minf(_approach + delta * 0.08, 1.0)
		if not _coco_sunk:
			coco_boat.position = Vector3(30.0, sin(_t) * 0.05, lerpf(120.0, 55.0, _approach))
		for i in ships.size():
			ships[i].position = Vector3(24.0 + i * 16.0, sin(_t + i) * 0.05, lerpf(140.0, 85.0, _approach))
	for f in fire_nodes:
		if f.visible:
			f.scale.y = 1.0 + sin(_t * 9.0 + f.position.x) * 0.25
	if phase == "fire":
		_fire_t -= delta
		hud.set_chase(tr("UI_CH17O_TIME") % maxi(0, int(ceil(_fire_t))), 1.0 - _fire_t / FIRE_TIME)
		_brigade_tick(delta)
		if _fire_t <= 0.0 or _pours >= POUR_GOAL:
			phase = "fire_done"


func _on_focus(id: String) -> void:
	match id:
		"buckets":
			hud.set_prompt(tr("UI_PROMPT17O_BUCKET") if phase == "fire" and not carrying else "")
		"galley_fire":
			hud.set_prompt(tr("UI_PROMPT17O_POUR") if phase == "fire" and carrying else "")
		_:
			hud.set_prompt("")


func _on_interact(id: String) -> void:
	if phase != "fire":
		return
	match id:
		"buckets":
			if carrying:
				return
			carrying = true
			_carry = Node3D.new()
			_carry.position = Vector3(0.3, -0.78, -1.05)
			_carry.scale = Vector3.ONE * 0.6
			player.camera.add_child(_carry)
			Props.cyl(_carry, 0.2, 0.36, Vector3.ZERO, Color("8a6440"), Vector3.ZERO, 8, 0.24)
			Props.cyl(_carry, 0.22, 0.02, Vector3(0, 0.16, 0), Color("4a78a8"), Vector3.ZERO, 8)
			# Kulp ve onu tutan el (kova havada asılı duruyordu)
			Props.box(_carry, Vector3(0.42, 0.025, 0.025), Vector3(0, 0.42, 0), Color("4a3a2a"))
			for sx in [-0.2, 0.2]:
				Props.box(_carry, Vector3(0.025, 0.26, 0.025), Vector3(sx, 0.3, 0), Color("4a3a2a"))
			Props.ball(_carry, 0.07, Vector3(0, 0.45, 0.02), Color("e6ad88"), Vector3(1.2, 0.9, 1.0), 8)
			Props.box(_carry, Vector3(0.13, 0.5, 0.13), Vector3(0.05, 0.75, 0.12), Color("23262d"), Vector3(-20, 0, -12))
			Props.strip_outlines(_carry)
			# G38: gerçek kova, oyuncunun kendi sol elinde (küreden yumruk ve kutudan yen kalktı)
			if EsyaModel.k38_el(_carry, "kova") != null:
				_carry.scale = Vector3.ONE
				_carry.position = Vector3(-0.3, -0.3, -0.8)
				player.sol_tut(_carry.position, Vector3.RIGHT)
			player.speed_mult = 0.8
			_carry_c = Carry.attach(player, _carry, {"weight": 0.6, "balance": true})
			Audio.sfx("splash", -12.0, 1.2)
			_update_fire_objective()
		"galley_fire":
			if not carrying:
				return
			var fill := _carry_c.fill if is_instance_valid(_carry_c) else 1.0     # yolda dökülen su söndürmez
			_drop()
			_water += 1
			var aim := FIRE_GALLEY + Vector3(randf_range(-1.5, 1.5), YANGIN_Y, -0.4)
			_water_arc(player.camera.global_position + Vector3(0, -0.3, 0) - player.camera.global_basis.z * 0.6, aim)
			Audio.sfx("splash", -2.0, 0.9)
			_extinguish(fill, aim)
			# Yalnız yangın gerçekten söndüğünde "Söndü!"; 3. kovadan sonra nötr replik (sayı sabitlenmesin)
			var line := "D17O_T_POUR_OUT" if _pours >= POUR_GOAL else ("D17O_T_POUR_%d" % _water if _water <= 2 else "D17O_T_POUR_MORE")
			hud.bark("SPK_TOLGA", line, 2.2)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(17, _outcome)
	await Siege.show_page(hud, 17)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(17)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW17O_TITLE")
	c.nodes = [
		{"id": "light", "key": "FLOW17_LIGHT", "pos": Vector2(0.5, 0.12)},
		{"id": "gun", "key": "FLOW17O_GUN", "pos": Vector2(0.5, 0.3)},
		{"id": "17O.1", "key": "FLOW_17O_1", "pos": Vector2(0.3, 0.52), "outcome": true},
		{"id": "17O.2", "key": "FLOW_17O_2", "pos": Vector2(0.7, 0.52), "outcome": true},
	]
	c.edges = [["light", "gun"], ["gun", "17O.1"], ["gun", "17O.2"]]
	for k in ["gun", _outcome]:
		c.taken[k] = true
	if cam and cam.done:
		c.taken["light"] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH17O_STATS") % [int(_acc * 100.0), _water, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "17O.1", "slow": "17O.2", "osm": "17O.1", "kadri": "17O.1", "alone": "17O.2"}.get(v, "17O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("17", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and _spotted
	# İki kovayla yangın yalnız Kadri'nin yamaklarıyla vaktinde söner
	if v in ["kadri", "alone"]:
		ok = ok and (kadri != null) == (v == "kadri") and _water == 2
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=17o variant=%s outcome=%s acc=%.2f water=%d pours=%.1f kadri=%s" % ["PASS" if ok else "FAIL", v, _outcome, _acc,
		_water, _pours, kadri != null])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot_png(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	phase = "drill"
	_approach = 0.6
	player.global_position = GUN + Vector3(0.0, 0.05, -2.3)
	await get_tree().create_timer(0.8, false).timeout
	player.face(coco_boat.global_position + Vector3(0, 1.0, 0))
	drill.start(0.0, 0.2)
	# Elle doldurma adımları: gülle taşıma, tokmak, nişan, uçuş
	player.global_position = GUN + Vector3(5.5, 0.05, -2.8)
	player.face(gun_muzzle.global_position)
	gun_crew.state = "ball"
	gun_crew._take("ball")
	await _shot_png("c17o_01a_carry.png")
	gun_crew._held.queue_free()
	gun_crew._held = null
	gun_crew.carrying = ""
	gun_crew.state = "ram"
	gun_crew._take("rammer")
	player.global_position = GUN + Vector3(1.3, 0.05, -0.4)
	player.face(gun_muzzle.global_position)
	gun_crew.ram_phase = 0.5
	gun_crew._ram_stroke()
	await get_tree().create_timer(0.1, false).timeout
	await _shot_png("c17o_01b_ram.png")
	gun_crew._held.queue_free()
	gun_crew._held = null
	gun_crew.carrying = ""
	gun_crew.state = "aim"
	gun_crew._start_aim()
	gun_crew._solve_aim()
	gun_crew._apply_aim()
	await _shot_png("c17o_01c_aim.png")
	gun_crew._fire()
	await get_tree().create_timer(0.75, false).timeout
	await _shot_png("c17o_01d_fire.png")
	await get_tree().create_timer(1.2, false).timeout
	await _shot_png("c17o_01e_flight.png")
	while gun_crew.state == "fly":
		await get_tree().process_frame
	await _shot_png("c17o_01f_impact.png")
	drill.stop()
	phase = "fire"
	_fire_step_visual()
	_pours = 0.0
	_fire_t = FIRE_TIME
	_start_brigade()
	player.global_position = FIRE_GALLEY + Vector3(-7.0, 0.05, -5.0)
	player.face(FIRE_GALLEY + Vector3(-2.0, 1.5, 0))
	await get_tree().create_timer(5.2, false).timeout
	await _shot_png("c17o_02_fire.png")
	await get_tree().create_timer(0.9, false).timeout
	hud.visible = false
	var cc := Camera3D.new()
	add_child(cc)
	cc.global_position = Vector3(9.0, 3.2, -5.0)
	cc.look_at(Vector3(16.5, 1.0, 2.0), Vector3.UP)
	cc.make_current()
	await _shot_png("c17o_02b_chain.png")
	hud.visible = true
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = GUN + Vector3(-5.0, 3.0, -6.0)
	cv.look_at(GUN + Vector3(4.0, 1.0, 12.0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot_png("c17o_cover.png")
	get_tree().quit()


func _fire_step_visual() -> void:
	var fp := FIRE_GALLEY + Vector3(0, YANGIN_Y, 0)
	var l := OmniLight3D.new()
	l.position = fp + Vector3(0, 1.0, 0)
	l.light_color = Color("ff8a3a")
	l.light_energy = 6.0
	l.omni_range = 18.0
	add_child(l)
	_fire_light = l
	for i in 6:
		var f := Flame.blaze(self, 0.35, 1.4, fp + Vector3(randf_range(-1.5, 1.5), 0.2, randf_range(-3, 3)))      # alev (eskiden turuncu koni)
		fire_nodes.append(f)
	_smoke = Vfx.smolder(self, fp + Vector3(0, 0.5, 0), 1.4, true)
