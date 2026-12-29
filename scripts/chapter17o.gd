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
const Olay := preload("res://scripts/level/deniz_olay.gd")
const YanTop := preload("res://scripts/combat/yan_top.gd")
const YamakYukle := preload("res://scripts/combat/yamak_yukle.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const OnunuAc := preload("res://scripts/level/onunu_ac.gd")
const IsaretIsigi := preload("res://scripts/level/isaret_isigi.gd")
const Gemi := preload("res://scripts/level/gemi.gd")
const Su := preload("res://scripts/player/su.gd")
const DenizeDus := preload("res://scripts/level/denize_dus.gd")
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
## Fustanın kıyıya uzaklığı (z) ve gitmekte olduğu yer: gözcülükte sokulur, top doldurulurken yaklaşır, nişan alınırken durur
var _coco_z := 120.0
var _coco_git := 120.0
var _coco_hiz := 0.0
var _siper_set: Node3D         # topların önündeki toprak set: ağza yaklaşan üstüne basar
var _yan: Array = []            # iki yan top (YanTop): kendi adamlarıyla doldurur, öteki iki gemiye atar
var _toplar: Array = []         # [kundak, namlu pivotu]
var _kaciyor := false           # Coco batınca öteki iki gemi döner, karanlığa çekilir
var _yuzen: Array = []
var _ogren: Dictionary = {}     # "Barut nerede, gülle nerede, öğren": kimlik -> etkileşim kutusu
var _ogrendi := 0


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
	_yan_kur()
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
		# Işık şerefede, taş gövdenin dışında ve bataryaya bakan yanda yanar (17'deki gibi; gövdenin içinde kalıyor, kule
		# kapkaranlık görünüyordu)
		galata_light = World1453.region("springs").affine_inverse() * Vector3(tw.x, World1453.galata_top(tw) - 1.2, tw.z)
	galata_light += (GUN - galata_light).slide(Vector3.UP).normalized() * 7.2 + Vector3(0, 1.6, 0)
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
	add_child(LowPoly.solid(LowPoly.terrain(-170.0, tx1, -190.0, 8.0, 74, 50, lf, lcf, 0.8)))      # vadi yürünür
	if in_world:      # vadinin yanları ve ardı dünyanın sırtlarına bağlanır (kenarda uçurum vardı)
		kusak_kit.kur(self, "springs", Rect2(-170.0, -190.0, tx1 + 170.0, 190.0), lf, lcf)
	if in_world:
		world = World1453.build(self, "springs", [Rect2(-168.0, -188.0, tx1 + 166.0, 194.0)], true)
	# Suya inen ıslak kum ve kıyıda köpük (düz, boyasız bir levhaydı)
	DON.kumsal(self, WALK.get_center().x + 25.0 - WALK.size.x * 0.5 - 30.0, WALK.get_center().x + 25.0 + WALK.size.x * 0.5 + 30.0, -0.7, 1.9, WATER_Y, Color("54452f"), 17)
	# Toprak siper (katı): topların önünde
	# ASCI 44: düz kutuydu (tuğla desenli duvar gibi); görünen yüzü döküm toprak set
	Props.solid(self, Vector3(12.0, 1.1, 1.6), GUN + Vector3(0, 0.55, 1.8), Color.WHITE).get_child(0).visible = false
	_siper_set = Moloz.toprak_set(self, 12.0, 1.12, 1.6, GUN + Vector3(0, 0, 1.8), Color("6a5a40"), 1722)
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
		_toplar.append([g, pv])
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
	for x: float in [-11.0, 8.0]:      # soldaki meşale barut fıçılarından 4 m uzakta (dibinde yanıyordu)
		Night.torch(self, GUN + Vector3(x, 0, -0.6), 2.2)
	topcu = Soldier.new(Color("b3262d"), "stand", "bork")
	topcu.set_meta("spk", "SPK_TOPCU")
	topcu.position = GUN + Vector3(-3.3, 0, -4.6)      # topların arasında değil arkasında: barut ve gülle taşıyanın yolunu kesiyordu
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
	# Kıyıdan iskeleye çıkan kalas rampa: önü 0,5 m dik basamaktı, kovayla zıplamadan çıkılamıyordu
	var ramp := Props.solid(self, Vector3(2.0, 0.12, 1.86), Vector3(FIRE_GALLEY.x, 0.2, -1.32), Color.WHITE)
	ramp.rotation.x = -atan2(0.5, 1.72)
	ramp.get_child(0).visible = false
	ramp.set_meta("ground", true)
	var rk: Array = []
	for i in 7:
		rk.append([Vector3(0.27, 0.055, 1.84 + 0.05 * sin(i * 2.3)), Vector3(-0.84 + i * 0.28, 0.05 + 0.004 * (i % 2), 0.0), Color("8a6440").darkened(0.05 * ((i * 3) % 5)), Vector3.ZERO])
	for rz: float in [-0.55, 0.45]:
		rk.append([Vector3(1.96, 0.04, 0.09), Vector3(0, 0.095, rz), Color("6a4a2e"), Vector3.ZERO])
	var rkok := Node3D.new()
	rkok.transform = ramp.transform
	add_child(rkok)
	MU.kalaslar(rkok, rk)
	Props.interactable(self, "galley_fire", Vector3(3.0, 2.4, 2.0), FIRE_GALLEY + Vector3(0, 1.2, -2.4))
	if not in_world:
		_far_galata()
	# Kıyı açık: sığda yürünür, derinde yüzülür, kumsaldan yürüyerek çıkılır (4 m'lik görünmez duvar vardı). Demirli kadırgaların gövdesi
	# katı ve sudan tırmanılmaz
	for t in 2:
		for x: Transform3D in yer[t]:
			var gv := Node3D.new()
			gv.transform = x
			add_child(gv)
			_suda_kati(gv)
	_suda_kati(fg)
	_su = Su.kur(self, WATER_Y, {"alan": [Rect2(-60.0, -1.0, 190.0, 62.0)], "is": true, "kenar": 0.0, "menzil": 40.0,
		"cikis": func() -> Array: return [Vector3(clampf(player.global_position.x, WALK.position.x, WALK.end.x), 0.0, 0.2)]})
	_su.connect("girdi", _suya_girdi)
	DenizeDus.kumsal_dibi(self, WALK.position.x - 5.0, WALK.end.x + 55.0, 5.5, WATER_Y)
	_palamar_kur(fg)
	# Kara tarafı da açık: vadi ve ötesi (Pınarlar, Galata sırtları) yürünür
	lantern = IsaretIsigi.kur(self, galata_light)      # iki kez kısılıp açılır, yanar, yineler (geç dönen oyuncu da görür)
	# Yaklaşan Venedik gemileri (karanlık, fenersiz)
	coco_boat = _enemy(Vector3(30.0, 0, 120.0), 9.0)
	for i in 2:
		ships.append(_enemy(Vector3(24.0 + i * 16.0, 0, 140.0), 16.0))
	for g: Node3D in [coco_boat, ships[0], ships[1]]:      # karanlıkta gemiyi pruvasının ve küreklerinin köpüğü ele verir
		var hb: float = g.get_meta("h")
		Vfx.wake(g, WATER_Y, {"stern": Vector3(0, 0, hb + 0.8), "bow": Vector3(0, 0, -hb - 1.0), "width": hb * 0.5, "far": 160.0})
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
	# Tek haritada Galata sağ arkada (yerel 190, -140; evler x 122'den sonra): çadır ve ateş x 95'ten öteye konmaz (çadırlar
	# tarafsız kasabanın evlerine yaslanmıştı; eski dikdörtgen eski haritanın Galata'sını ayırıyordu)
	var agac_disi := [Rect2(WALK.position.x - 4.0, WALK.position.y - 4.0, WALK.size.x + 8.0, WALK.size.y + 10.0),
		Rect2(-400.0, -2.0, 800.0, 400.0)]
	if not in_world:
		agac_disi.append(Rect2(-180.0, -30.0, 120.0, 200.0))
	var avoid := agac_disi + ([Rect2(95.0, -400.0, 500.0, 420.0)] if in_world else [])
	if in_world:
		load("res://scripts/acikdunya/halic_yolu.gd").yer_ac(self, "springs")      # kıyı yolunun üstüne çadır, ağaç, ateş gelmesin
	Scenery.camp(self, Vector3(10, 0, -40), 30.0, 150.0, 320, avoid, lf, 1705, true)
	Scenery.trees(self, Vector3(10, 0, -40), 25.0, 170.0, 140, agac_disi, lf, 1706)
	var fires: Array = []
	for i in 120:
		var a := rng.randf() * TAU
		var r := rng.randf_range(35.0, 160.0)
		var p := Vector3(10.0 + sin(a) * r, 0, -40.0 + cos(a) * r)
		if Scenery._blocked(p, avoid):
			continue
		p.y = lf.call(p.x, p.z)
		var buyuk := rng.randf_range(0.8, 1.6)
		if Scenery.cadir_degiyor(self, p, 0.5, 0.0):
			continue      # ateş çadırın içinde ya da yolun üstünde yanmasın
		fires.append(Scenery._t(p, Vector3.ZERO, Vector3.ONE * buyuk))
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
	gun_crew.on_aim = func() -> void: gun_crew._tune_speed()      # fusta doldurma boyunca yaklaştı: barut şimdiki uzaklığa göre
	gun_crew.setup()
	drill.bind(gun_crew)


# ---------------------------------------------------------------- denizden ikinci yol: yanan kadırganın palamarları

## Kadırga iki palamarla iskelenin ucundaki kazıklara bağlı. Yangında oyuncu yüzüp keser: gemi çapasının üstünde açığa döner, rüzgâr ateşi
## güverteden denize savurur, yayılamaz. Kesilen her palamar kovalarla aynı sayaca işler; son birim yine oyuncunundur
const PALAMAR := [["bas", Vector3(1.28, 1.93, -5.9), -1.0], ["kic", Vector3(1.4, 2.02, 4.9), 1.0]]      # [ad, küpeştedeki yeri (geminin yereli), iskelenin yanı]
const PALAMAR_KOVA := 1.5      # bir palamar bu kadar kova sayılır (kesip dönmek de o kadar sürer)
const KES_SN := 0.8
var _su: Node
var _palamar := {}             # ad -> {ip, kutu, a, b, kes}
var _kes_t := 0.0
var _bicak: Variant = null
var _odak := ""
var _donme := 0.0
var _yol_dendi := false


func _suya_girdi() -> void:
	if carrying:      # kova suda bırakılır
		_drop()
		_update_fire_objective()


func _suda_kati(g: Node3D) -> void:
	# KADIRGA_KS omurgadan ölçülür, su_kati ise su çizgisini sıfır sayar: kaydırılmadan kutular sıfır genişlikte kalıyor, yüzen
	# oyuncu gövdenin içine giriyordu
	var kok := Node3D.new()
	kok.position.y = DON.KADIRGA_SU
	g.add_child(kok)
	var ks: Array = []
	for k: Dictionary in DON.KADIRGA_KS:
		ks.append({"z": k["z"], "w": k["w"], "top": float(k["top"]) - DON.KADIRGA_SU, "bottom": float(k["bottom"]) - DON.KADIRGA_SU})
	Gemi.su_kati(kok, ks, 1.9 - DON.KADIRGA_SU)


func _palamar_kur(fg: Node3D) -> void:
	for q: Array in PALAMAR:
		var yan: float = q[2]
		var a := fg.to_global(q[1])
		var b := Vector3(FIRE_GALLEY.x + yan * 1.12, 0.72, 4.25)      # iskelenin uç kazığı
		var yol := Stage.sag_points(a, b, 0.42, 10)
		var ip := Stage.rope(self, a, b, 0.42, 0.028, Color("a8906a"))
		Stage.rope_wrap(self, Vector3(b.x, 0.0, b.z), 0.12, 0.66, 0.76, 2.0, 0.026)
		var kes: Vector3 = yol[4]      # suya en yakın yeri, geminin yarısında
		_palamar[q[0]] = {"ip": ip, "a": a, "b": b, "kes": kes, "kutu": Props.interactable(self, "palamar_" + String(q[0]), Vector3(1.5, 1.1, 0.9), kes)}


func _palamar_adim(dt: float) -> void:
	for k: String in _palamar:
		Olay.erim(player, _palamar[k]["kutu"], _palamar[k]["kes"])
	var ad := _odak.trim_prefix("palamar_")
	if phase == "fire" and _odak.begins_with("palamar_") and _palamar.has(ad) and not player.frozen and Input.is_action_pressed("interact"):
		if _kes_t <= 0.0:
			_bicak = Olay.bicak_al(player, KES_SN + 0.15)
		_kes_t += dt
		Olay.bicak_surt(player, _bicak, _palamar[ad]["kes"], _kes_t)
		if _kes_t >= KES_SN:
			_kes_t = 0.0
			player.hand_tuck = false
			_palamar_kes(ad)
	elif _kes_t > 0.0:
		_kes_t = 0.0
		player.hand_tuck = false


func _palamar_kes(ad: String) -> void:
	var p: Dictionary = _palamar[ad]
	_palamar.erase(ad)
	var fg := get_node("FireGalley") as Node3D
	(p["kutu"] as Node).queue_free()
	Olay.ip_kopar(self, p["ip"], p["a"], p["b"], p["kes"], WATER_Y, 0.028, Color("a8906a"), fg)
	hud.set_prompt("")
	_odak = ""
	for f: Node3D in fire_nodes + [_fire_light, _smoke]:      # ateş gemiyle gider
		if is_instance_valid(f) and f.get_parent() != fg:
			f.reparent(fg)
	Audio.sfx_at("wood_creak", fg, 0.0, 0.8)
	_donme = 0.045 if not _palamar.is_empty() else 0.14
	var capa := fg.to_global(Vector3(0, 0, -9.0))      # çapa halatının bağlı olduğu baş
	var y0 := fg.rotation.y
	var y1 := deg_to_rad(88) - _donme
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(fg):
			fg.rotation.y = lerpf(y0, y1, k)
			fg.global_position += capa - fg.to_global(Vector3(0, 0, -9.0)), 0.0, 1.0, 4.5).set_trans(Tween.TRANS_SINE)
	hud._toast(tr("UI_17O_PALAMAR"), Color("9fe08a"), 3.5)
	_extinguish(PALAMAR_KOVA, _siradaki_alev())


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
	add_child(g)      # başı -z: kıyıya doğru gelir (kıçın kıçın geliyordu)
	var h := length * 0.5
	g.set_meta("h", h)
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
			bk.append([Vector3(sx * e * 0.45, 1.58, z + 0.55), Vector3(sx * (e + 2.3), -0.05, z + 0.3 + 0.1 * sin(k * 2.0))])      # sap ellerde (sırtındaydı)
			Don.kutu(ot, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * e * 0.52, 1.04, z + 0.09)), Vector3(0.3, 0.06, e * 0.84), Color("5e4a34").darkened(0.05 * (k % 3)), 0.01)
			for ax: float in [0.2, 0.84]:
				Don.kutu(ot, Transform3D(Basis(), Vector3(sx * e * ax, 0.88, z + 0.09)), Vector3(0.05, 0.27, 0.24), Color("46361f"), 0.01)
			# Kürek başında, ayrı ayrı gemiciler (hepsi elleri boş oturan aynı kırmızı takkeliydi)
			kisi.append([Transform3D(Basis(), Vector3(sx * e * 0.45, 0.75, z)),
				{"side": "C", "coat": [Color("4a4038"), Color("3a4250")][(k + int(sx > 0.0)) % 2], "hat": "none", "pose": "row", "tip": ["venedik_denizci", "latin_halk"][(k + int(sx > 0.0)) % 2]}])
	Gemi.kurekler(g, bk)
	# Baş topu: kısa tunç namlu, yanında topçusu (kıyıya düşen gülle buradan çıkar)
	DON.kutu(ot, Transform3D(Basis(), Vector3(0, 1.0, -h * 0.72)), Vector3(0.42, 0.4, 1.0), Color("4a3622"), 0.02)
	DON.silindir(ot, Vector3(0, 1.36, -h * 0.72 + 0.6), Vector3(0, 1.5, -h * 0.72 - 0.75), 0.16, 0.12, Color("7a5c2c"), 10)
	g.set_meta("top_agiz", Vector3(0, 1.52, -h * 0.72 - 0.85))
	Gemi._koy(g, ot, Gemi._iki_yuz(), "Oturaklar")
	kisi.append([Transform3D(Basis(Vector3.UP, PI - 0.5), Vector3(-0.42, 0.75, -h * 0.72 + 0.75)), {"side": "C", "coat": Color("5a4a3a"), "hat": "none", "pose": "lean_down", "tip": "venedik_denizci"}])
	g.set_meta("tayfa", Crowd.place(g, kisi, true))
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
	hud.set_objective(tr("UI_OBJ17O_TOPCU"), topcu, 2.0)
	_acilis_sozu()
	while hud.chain_busy():
		await get_tree().process_frame
	_ogren_bitir()
	# Galata'da ışık: tespit
	lantern.visible = true
	Audio.sfx("radio_beep", -10.0)
	# Topçubaşı ışığa dönüp gösterir; tespit sözle aynı anda açılır (ışık oyuncunun arkasında kalıyor, hedef söz bitince çıkıyordu)
	topcu.look_target = null
	Stage.face(topcu, galata_light)
	topcu.emote("point")
	player.frozen = false
	hud.set_objective(GameState.tr_pad("UI_OBJ17_LIGHT"), galata_light)
	Lore.scatter(self, "17o")
	if GameState.autotest:
		await hud.say("SPK_TOPCU", "D17O_A_LIGHT")
	cam = TespitCam.new(player, hud, lantern, "siege17")
	hud.add_child(cam)
	cam.max_dist = 260.0
	cam.cone_deg = 8.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	if not GameState.autotest:
		await hud.soz_akisi([["SPK_TOPCU", "D17O_A_LIGHT"]], {"is": true})
	if not cam.done:
		hud.bark("SPK_NIHAT", "D17_N_RADIO_LIGHT", 5.0)
	var t := 0.0
	if not GameState.autotest:
		cam.sure = 22.0      # ışık bu kadar yanar: kalan süre hedefin yanında sayılır (habersizce sönüyordu)
	while not cam.done and not cam.doldu and (t < 3.0 or not GameState.autotest or cam._busy):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	lantern.visible = false
	hud.set_objective("")
	topcu.look_target = player
	await hud.say("SPK_TOLGA", "D17O_T_SHOT" if cam.done else "D17O_T_MISSED")
	# Gözcülük: karanlıkta yaklaşan gemiyi gör
	phase = "watch"
	_coco_yol(80.0, 15.0)
	hud.set_objective(GameState.tr_pad("UI_OBJ17O_WATCH"))
	Stage.face(topcu, coco_boat.global_position)
	var ac := _gozcu_onu()
	if GameState.autotest:
		await hud.say("SPK_TOPCU", "D17O_A_WATCH")
		_spot()
	else:
		hud.soz_akisi([["SPK_TOPCU", "D17O_A_WATCH"]], {"is": true})      # söz sürerken de bağırılabilir
		_kurek_sesi()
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
		var gor := _looking_at(coco_boat.global_position + Vector3(0, 1, 0), 10.0)
		hud.set_prompt(tr("UI_PROMPT17O_BAGIR") if gor else "")
		if wt > 60.0:      # gözcüler görür: önce davul çalar, askerler gemiye döner, Tolga ondan sonra seslenir
			_spot()
			await get_tree().create_timer(1.8, false).timeout
		if Input.is_action_just_pressed("interact") and gor:
			_spot()
	ac.queue_free()
	_gemiye_bak(null)
	hud.set_prompt("")
	hud.set_objective("")
	await hud.soz_bitsin()
	# Top: iki atış. Oyuncu olduğu yerden kendi yürür (topun arkasına ışınlanıyordu); yan toplar ve gemiler o arada savaşır
	_savas()
	for shot in 2:
		phase = "drill"
		hud.say_chain(([["SPK_TOLGA", "D17O_T_SPOT"]] if shot == 0 else []) + [["SPK_TOPCU", "D17O_A_LOAD_%d" % (shot + 1)]])
		gun_crew.objective_head = tr("UI_OBJ17O_GUN")
		gun_crew.helped = false      # başlatmadan önce: ikinci atışta işaret ilk adım yerine nişan yerini gösteriyordu
		drill.start(0.3 + shot * 0.15, 0.2)
		if shot == 1 and not GameState.autotest:
			_barut_hazir()
		# Fusta doldurma boyunca durmadan sokulur (20 sn'de gelip topun önünde oyuncuyu bekliyordu)
		_coco_yol(64.0 if shot == 0 else 53.0, 20.0 if GameState.autotest else 45.0)
		var bos := 0.0
		var son_is := ""
		while drill.active:
			await get_tree().process_frame
			if get_tree().paused or GameState.autotest:
				continue
			if _coco_z <= _coco_git + 0.05 and _coco_z > 47.0:
				_coco_yol(46.0, 60.0)
			# Topun başına hiç gelmeyen oyuncuya yamaklar doldurur, nişan ona kalır; nişanda da durursa yandaki top atar
			var is_: String = gun_crew.state + gun_crew.carrying
			if gun_crew.state == "aim":
				is_ += "%d %d" % [roundi(gun_crew.yaw), roundi(gun_crew.elev)]
			bos = bos + get_process_delta_time() if is_ == son_is else 0.0
			son_is = is_
			if bos > BOS_T and gun_crew.state in ["powder", "wad", "ball", "ram"]:
				bos = 0.0
				_yamaklar_doldurur()
			elif bos > NISAN_T and gun_crew.state == "aim":
				_last_acc = 0.0
				drill.stop()
				shot = 1
		hud.set_objective("")
		await _shot(shot)
		if _coco_sunk:      # ilk gülle tam isabet: batmış gemiye ikinci atış yok
			break
	await _fire_step()
	await _dawn()
	await _end_chapter()


const BOS_T := 60.0              # doldurmada bu kadar sn hiçbir şey yapılmazsa yamaklar doldurur
const NISAN_T := 45.0            # nişanda bu kadar sn hiç kıpırdamayan oyuncunun yerine yandaki top atar


## "Barut nerede, gülle nerede, öğren" denince öğrenme başlar (üç yer Nihat daha konuşurken bitiyor, emir işten sonra geliyordu)
func _acilis_sozu() -> void:
	await hud.soz_akisi([["SPK_NIHAT", "D17O_N_01"]])
	await hud.soz_akisi([["SPK_TOPCU", "D17O_A_01", _ogren_kur], ["SPK_TOLGA", "D17O_T_01"], ["SPK_TOPCU", "D17O_A_02"]], {"is": true})


## Karanlıktan kürek sesi: fustanın yönünden, yaklaştıkça açılır ("küreğin şapırtısı" deniyor, hiç ses gelmiyordu)
func _kurek_sesi() -> void:
	var yer := Node3D.new()
	add_child(yer)
	while is_inside_tree() and phase in ["watch", "drill"] and not _coco_sunk:
		var v := coco_boat.global_position - player.global_position
		var yakin := clampf(1.0 - (v.length() - 45.0) / 80.0, 0.0, 1.0)
		yer.global_position = player.camera.global_position + v.normalized() * 14.0
		if phase == "watch":
			Audio.sfx_at("kurek", yer, lerpf(-14.0, -5.0, yakin) + 5.0, randf_range(1.18, 1.26))
			get_tree().create_timer(0.42, false).timeout.connect(func():
				if is_instance_valid(yer):
					Audio.sfx_at("gicir_ince", yer, lerpf(-22.0, -12.0, yakin) + 9.0, 1.18))
		await get_tree().create_timer(1.35, false).timeout
	yer.queue_free()


## İkinci atış: barutla tapayı Topçubaşı koyar, oyuncu gülleden sürdürür (aynı beş adım baştan yineleniyordu)
func _barut_hazir() -> void:
	YamakYukle.kur(self, gun_crew, topcu, {"zemin": _zemin, "surer": func() -> bool: return drill.active,
		"bak": func() -> Vector3: return coco_boat.global_position})


## Bataryada ayağın bastığı yer: toprak setin görünen yüzü ya da düz kıyı (adamlar setin içinde bellerine kadar gömülüydü)
func _zemin(x: float, z: float) -> float:
	return Moloz.set_y(_siper_set, x, z, 0.0)


## Oyuncu topun başına gelmedi: elindekini bırakır, yamaklar doldurur
func _yamaklar_doldurur() -> void:
	gun_crew.carrying = ""
	if is_instance_valid(gun_crew._held):
		gun_crew._held.queue_free()
		gun_crew._held = null
	gun_crew._release_two()
	player.free_hold = Vector3.INF
	player.hiz_al("top")
	gun_crew.helped = true


## Topçular ve usta buna bakar (null: serbest)
func _gemiye_bak(nereye: Node3D) -> void:
	for s in crew + [topcu]:
		if is_instance_valid(s):
			s.look_target = nereye


## Gözcülükte topçular da denize bakar; oyuncuyla gemi arasına giren kenara çekilir (yeniçeri nişan noktasını kapatıyordu)
func _gozcu_onu() -> Node:
	# Bakışı bölüm verir: verilmezse usta konuşurken hepsi ustaya dönüyor, söz bitince denize sırtları dönük kalıyordu
	_gemiye_bak(coco_boat)
	return OnunuAc.kur(self, player, coco_boat, crew + [topcu], {"menzil": 7.0, "zemin": _zemin,
		"uygun": func(q: Vector3) -> bool:      # topun üstüne çıkmaz
			for t: Array in _toplar:
				if absf(q.x - (t[0] as Node3D).global_position.x) < 1.05:
					return false
			return true})


## Coco'nun fustası `z`ye `sn` saniyede sokulur
func _coco_yol(z: float, sn: float) -> void:
	_coco_git = minf(z, _coco_z)
	_coco_hiz = absf(_coco_z - _coco_git) / maxf(sn, 0.1)


# ---------------------------------------------------------------- topun başını öğren

const OGREN := {"powder": "UI_17O_OGREN_POWDER", "ball": "UI_17O_OGREN_BALL", "rammer": "UI_17O_OGREN_RAMMER"}

## Topçubaşı "Barut nerede, gülle nerede, öğren" derken oyuncu gerçekten öğrenir: üç yere bakıp dokunur
func _ogren_kur() -> void:
	for k: String in OGREN:
		var p: Vector3 = gun_crew.supplies[k]
		_ogren[k] = Props.is_kutusu(self, "ogren_" + k, Vector3(1.6, 1.5, 1.6), p + Vector3(0, 0.75, 0))
	hud.set_objective(tr("UI_OBJ17O_OGREN") % 0, hud.spot(["ogren_powder", "ogren_ball", "ogren_rammer"]))


func _ogren_al(k: String) -> void:
	var b := _ogren.get(k) as Node3D
	if b == null:
		return
	_ogren.erase(k)
	b.queue_free()
	_ogrendi += 1
	Audio.sfx("sandik", -14.0, lerpf(1.0, {"powder": 1.5, "ball": 0.8, "rammer": 1.25}[k], 0.35))
	hud._toast(tr(OGREN[k]), Color("f2e6c9"), 3.5)
	hud.set_prompt("")
	if _ogren.is_empty():
		topcu.emote("cheer")
		hud.set_objective(tr("UI_OBJ17O_SIPER"), GUN + Vector3(2.0, 0.6, -0.9), 0.4)      # iş bitti, söz sürüyor: "dinle" değil, sıradaki iş
		_siperde()
	else:
		hud.set_objective(tr("UI_OBJ17O_OGREN") % _ogrendi, hud.spot(["ogren_powder", "ogren_ball", "ogren_rammer"]))


## Siperin başına varınca o hedef biter (varılsa da yazı kalıyordu)
func _siperde() -> void:
	while is_inside_tree() and phase == "intro" and not lantern.visible:
		var v := player.global_position - (GUN + Vector3(2.0, 0, -0.9))
		if Vector2(v.x, v.z).length() < 1.7:
			hud.set_objective("")
			Audio.sfx("inis", -18.5, 1.21)
			return
		await get_tree().process_frame


func _ogren_bitir() -> void:
	for k: String in _ogren:
		(_ogren[k] as Node3D).queue_free()
	_ogren.clear()
	hud.set_prompt("")
	hud.set_objective("")


# ---------------------------------------------------------------- karşılıklı ateş

## Yan toplar kendi adamlarıyla öteki iki gemiye atar; gemiler baş toplarından karşılık verir (karşı taraf hiç atmıyordu)
func _yan_kur() -> void:
	for j in 2:
		var t: Array = _toplar[j * 2]
		var y := YanTop.tak(t[0], t[1], [crew[j * 2], crew[j * 2 + 1]], {"agiz": 1.8, "su_y": WATER_Y, "acik": false, "bekle": Vector2(6.0, 11.0), "kenar": [-1.0, 1.0][j],
			"zemin": _zemin, "hedef": _yan_hedef.bind(j)})
		_yan.append(y)
	DostTepki.tak(topcu, player)
	for s in crew:
		DostTepki.tak(s, player, {"is": true})


## Yan topun güllesi: gemilerin çevresine düşer (Coco oyuncunun hedefi, onu vurmaz)
func _yan_hedef(j: int) -> Vector3:
	if is_instance_valid(_kayik):
		return _kayik.global_position + Vector3(randf_range(-5, 5), 0.0, randf_range(3, 8))
	if _kaciyor:
		return Vector3.INF
	var p := ships[j].global_position
	return Vector3(p.x + [-1.0, 1.0][randi() % 2] * randf_range(5.0, 11.0), WATER_Y, p.z - randf_range(1.0, 12.0))


func _savas() -> void:
	for y in _yan:
		y.set("acik", true)
	_gemi_atesi()


func _gemi_atesi() -> void:
	var n := 0
	await get_tree().create_timer(7.0, false).timeout
	while is_inside_tree() and not _kaciyor and phase == "drill":
		var g: Node3D = coco_boat if n % 3 == 2 and not _coco_sunk else ships[n % 2]      # öndeki fusta da atar
		# Üçte biri kumsala, kalanı kıyının önündeki suya; oyuncunun üstüne düşmez
		var yer := Vector3(randf_range(-20.0, -14.0), 0.0, randf_range(-6.0, -3.0)) if n % 3 == 1 else Vector3(randf_range(-13.0, 9.0), WATER_Y, randf_range(7.0, 15.0))
		if yer.distance_to(player.global_position) < 8.0:
			yer = Vector3(player.global_position.x + 12.0, WATER_Y, 10.0)
		await Olay.gulle_at(self, g.to_global(g.get_meta("top_agiz")), yer, WATER_Y, 0.5, -9.0)
		if not is_inside_tree():
			return
		if gun_crew.state != "aim":
			player.shake(clampf(3.0 / maxf(yer.distance_to(player.global_position), 1.0), 0.05, 0.35))
		n += 1
		await get_tree().create_timer(randf_range(8.0, 13.0), false).timeout


# ---------------------------------------------------------------- kundakçı kayığı

var _kayik: Node3D
const KAYIK_ATIS := Vector3(9.5, 0.0, 18.0)

## Ateş çömleği yoktan patlamaz: karanlıktan küçük bir kayık sokulur, içindeki gemici yanan çömleği kaldırıp atar
var _kayik_at: Person
var _kayik_vardi := false
var _kayik_comlek: Node3D
var _haber := false

func _kundakci_kur() -> void:
	if is_instance_valid(_kayik):
		return
	var g := Node3D.new()
	g.name = "KundakciKayik"
	add_child(g)
	_kayik = g
	g.position = Vector3(-16.0, WATER_Y, 92.0) if not Stage.fast() else KAYIK_ATIS + Vector3(0, WATER_Y, 0)
	DON.kayik_ic(g, Color("2a2018"), Color("2a3a5a"), {"esya": false, "kurek": false, "tohum": 5})
	var kur := Person.new({"coat": Color("3a4250"), "pants": Color("2e2a28"), "hat": "none", "beard": true})
	var at := Person.new({"coat": Color("5a3a30"), "pants": Color("2e2a28"), "hat": "none", "mustache": true})
	for p: Person in [kur, at]:
		p.set_meta("gderi_tip", "venedik_denizci")
		p.set_meta("no_talk", true)
		p.set_meta("no_audit", true)
		g.add_child(p)
	kur.position = Vector3(0, 0.12, 0.16)
	kur.set_activity("row")
	at.position = Vector3(0, 0.12, -1.0)
	at.rotation.y = PI
	var ok: Array = []
	for s: float in [-1.0, 1.0]:
		ok.append([OarGrip.make_oar(g, Vector3(s * 0.72, 0.68, 0.66), s, 0.62, 1.7, 0.03, Vector2(0.45, 0.16), 0.12), "auto"])
	OarGrip.attach(kur, ok)
	_kayik_comlek = Olay.comlek_tut(self, at)      # yaklaşırken çömlek elinde yanar: karanlıkta önce bu ışık görülür
	_kayik_at = at
	await _kayik_sur(g, Vector3(2.0, 0, 47.0), 5.2)
	await _kayik_sur(g, KAYIK_ATIS, 5.2)
	_kayik_vardi = true


var _gozcude := false

## Kayık yaklaşırken oyuncu ona bakıp haber verebilir. Fusta batarken sözler sürer, bu da sürer: erken haber zincire vakit bırakır
func _gozcu() -> void:
	if _gozcude or _kayik_vardi or not is_instance_valid(_kayik):
		return
	_gozcude = true
	player.frozen = false
	hud.set_objective(tr("UI_OBJ17O_KAYIK2"), _kayik, 1.8)
	while not _haber and not _kayik_vardi and is_instance_valid(_kayik):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var gor := _looking_at(_kayik.global_position + Vector3(0, 0.8, 0), 12.0)
		hud.set_prompt(tr("UI_PROMPT17O_HABER") if gor else "")
		if gor and Input.is_action_just_pressed("interact"):
			_haber_ver()
	hud.set_prompt("")


## Oyuncu kayığı görünce haber verir: yan toplar ona döner, askerler kovalara önceden koşar, güverteyi ıslatır (yalnız seyrediyordu)
func _haber_ver() -> void:
	_haber = true
	_pours = 0.0
	hud.set_prompt("")
	Audio.sfx("drum_boom", -6.0, 1.3)
	Stage.face(topcu, _kayik.global_position)
	topcu.emote("point")
	for y in _yan:
		var sap := Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(3.0, 7.0))
		y.call("at_simdi", func() -> Vector3: return _kayik.global_position + sap if is_instance_valid(_kayik) and _kayik.is_inside_tree() else Vector3.INF)
	_start_brigade()
	hud.set_objective(tr("UI_OBJ17O_KOVAKOS"), BUCKETS + Vector3(0, 1.0, 0))


func _kundakci() -> void:
	_kundakci_kur()
	var g := _kayik
	var at := _kayik_at
	_gozcu()
	while not _kayik_vardi and is_instance_valid(g):
		await get_tree().process_frame
	if not is_instance_valid(at):
		return
	await Olay.comlek_at(self, at, FIRE_GALLEY + Vector3(-1.6, YANGIN_Y - 0.6, 0.2), 0.9, 3.6, _kayik_comlek)
	if not _haber:
		hud.set_objective("")
	_kayik_kac(g)


func _kayik_sur(g: Node3D, yer: Vector3, hiz: float) -> void:
	while is_instance_valid(g):
		var to := Vector3(yer.x - g.position.x, 0, yer.z - g.position.z)
		if to.length() < 1.6 or Stage.fast():
			return
		var d: float = await Olay._kare(self)
		if not is_instance_valid(g):
			return
		g.rotation.y = lerp_angle(g.rotation.y, atan2(-to.x, -to.z), clampf(d * 1.5, 0.0, 1.0))
		g.position += -g.basis.z.normalized() * hiz * d
		g.position.y = WATER_Y + sin(_t * 1.7) * 0.04


func _kayik_kac(g: Node3D) -> void:
	await _kayik_sur(g, Vector3(-4.0, 0, 26.0), 4.6)
	await _kayik_sur(g, Vector3(-6.0, 0, 80.0), 5.6)
	if is_instance_valid(g):
		g.queue_free()


func _looking_at(p: Vector3, cone: float) -> bool:
	var cam3 := player.camera
	var to := p - cam3.global_position
	return rad_to_deg((-cam3.global_transform.basis.z).angle_to(to.normalized())) < cone


func _spot() -> void:
	if _spotted:
		return
	_spotted = true
	# Alarm davulla verilir (1453 ordugâhında kilise çanı çalıyordu)
	Audio.sfx("drum_boom", -6.0, 1.2)
	get_tree().create_timer(0.3, false).timeout.connect(Audio.sfx.bind("drum_boom", -6.0, 1.2))
	for s in crew:
		s.look_target = coco_boat


var _atesledi := false            # oyuncu topu en az bir kez kendi ateşledi
const YAKIN_ACC := 0.88           # gülle fustanın 9 m yakınına düştü (0,5: 20 m)

func _on_fired(acc: float) -> void:
	_atesledi = true
	_acc = maxf(_acc, acc)
	_last_acc = acc


## Fustayı Tolga'nın güllesi vurdu mu. Elle atışta yalnız gerçek çarpma (17 m açığa düşen gülle de isabet sayılıyordu)
func _vurdu() -> bool:
	return _last_acc >= (0.99 if drill.physical else 0.6)


func _shot(n: int) -> void:
	# Elle atışta (CannonCrew) alev, duman, geri tepme ve güllenin düştüğü yer zaten gösterildi
	if not drill.physical:
		Audio.sfx_at("top", GUN + Vector3(0, 1.0, 2.6), 4.0)
		Vfx.explosion(self, GUN + Vector3(0, 1.0, 2.6), 0.7)
		player.shake(0.6)
		await get_tree().create_timer(1.0, false).timeout
	var hitp := coco_boat.global_position
	# İlk atış tam isabetse gemi o anda batar ("İSABET!" yazıp patlayan gemiye "Yakın! Bir daha!" deniyordu)
	if n == 0 and not (drill.physical and _vurdu()):
		if not drill.physical:
			DON.su_sutunu(self, Vector3(hitp.x + randf_range(-6, 6), WATER_Y, hitp.z + randf_range(-6, 6)), 6.0)
			Audio.sfx_at("sutun", Vector3(hitp.x, WATER_Y, hitp.z), 2.5)
		# "Nişanı sola" yalnız gülle sağa kaçtıysa; öteki ıskada yönü ekrandaki ölçü söyler
		if _last_acc >= (YAKIN_ACC if drill.physical else 0.5):
			await hud.say("SPK_TOPCU", "D17O_A_NEAR")
		elif not drill.physical or gun_crew.miss_dir == "right":
			await hud.say("SPK_TOPCU", "D17O_A_MISS")
		else:
			await get_tree().create_timer(1.6, false).timeout
		return
	if drill.physical and not _vurdu():
		# Iskaladık: yandaki top, kendi adamlarıyla ateşler ve Coco'nun fustasını o vurur
		_yan[0].set("acik", false)
		player.frozen = false
		hud.set_objective(tr("UI_OBJ17O_BAK"), coco_boat, 2.0)
		Stage.face(topcu, coco_boat.global_position)
		topcu.emote("point")
		var bt := 0.0      # oyuncu fustaya dönsün: bölümün en önemli anı arkasında oluyordu
		while not Stage.fast() and bt < 4.5 and not (bt > 0.8 and _looking_at(coco_boat.global_position, 26.0)):
			await get_tree().process_frame
			if not get_tree().paused:
				bt += get_process_delta_time()
		await _yan[1].call("at_simdi", func() -> Vector3: return coco_boat.global_position + Vector3(0, 0.8, 0))
		hitp = coco_boat.global_position      # fusta o arada yol aldı
	# Coco'nun fustası vurulur (tarih). Kimin topuyla olduğunu isabet belirler.
	Olay.kiymik(self, hitp + Vector3(0, 0.6, 0), 1.8)      # taş gülle patlamaz: bordayı kırar, su fışkırır
	DON.su_sutunu(self, Vector3(hitp.x, WATER_Y, hitp.z - 1.2), 7.0)
	Audio.sfx_at("tahta_kir", coco_boat, -1.5, 0.86)
	Audio.sfx("tahta_kir", -7.0, 1.18)
	# Alev, geminin taşıdığı ateş çömleklerinden: donanmayı yakmaya geliyordu
	var fire := OmniLight3D.new()
	fire.light_color = Color("ff8a3a")
	fire.light_energy = 5.0
	fire.omni_range = 20.0
	fire.position = Vector3(0, 2.0, 0)
	coco_boat.add_child(fire)
	# Alevin kendisi de görünür: 57 m'den batan gemi karanlıkta seçilmiyordu (yalnız ışığı vardı)
	for k in 3:
		var al := Flame.blaze(coco_boat, 0.4, 1.8 - 0.3 * k, Vector3(0.3 * (k - 1), 0.75, -1.4 + 1.5 * k))
		get_tree().create_timer(4.4 + 0.5 * k, false).timeout.connect(func() -> void:
			if is_instance_valid(al):
				Vfx.steam(self, al.global_position, true, 3.0)
				al.queue_free())
	_coco_sunk = true
	_kaciyor = true         # öteki iki gemi döner, karanlığa çekilir
	_wreck_swimmers()
	var crackle := Audio.loop_at("yangin", coco_boat, -5.0)
	Audio.sfx_at("wood_creak", coco_boat, -2.0)
	for k in 3:
		get_tree().create_timer(1.6 + k * 1.9, false).timeout.connect(func():
			if is_instance_valid(coco_boat):
				Audio.sfx_at("dalis", coco_boat, -4.0 - k * 2.0 + 5.5))
	var tw := create_tween().set_parallel()
	if crackle:
		tw.tween_property(crackle, "volume_db", -40.0, 6.5)
	# Önce yana yatar ("Fusta yan yattı!"), sonra dalar
	tw.tween_property(coco_boat, "rotation:z", deg_to_rad(36), 3.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(coco_boat, "rotation:x", deg_to_rad(-16), 4.0).set_delay(2.6)
	tw.tween_property(coco_boat, "position:y", -3.6, 5.6).set_delay(2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(fire, "light_energy", 0.0, 7.0)
	for tn: Node3D in coco_boat.get_meta("tayfa", []):
		tw.tween_property(tn, "visible", false, 0.01).set_delay(5.0)      # batan gövdede kürek çekmeyi sürdürmezler
	GameState.flags["siege_gun_hit"] = _vurdu()
	if not Stage.fast():
		_kundakci_kur()      # sözler sürerken uzaktan, karanlıktan sokulur (47 m'de birden beliriyordu)
	hud.set_objective("")
	if _vurdu():
		await hud.say("SPK_TOPCU", "D17O_A_HIT_YOU")
	elif not drill.physical or (_atesledi and _last_acc >= YAKIN_ACC):      # "Seninki de yakındı": yalnız gerçekten yakına düştüyse
		await hud.say("SPK_TOPCU", "D17O_A_HIT_OTHER")
	_gozcu()
	await hud.soz_akisi([["SPK_TOLGA", "D17O_T_HIT"]], {"is": true})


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
		s.rotation.y = PI + randf_range(-0.4, 0.4)      # kıyıya yüzerler
		s.set_activity("swim")
		_yuzen.append(s)


func _fire_step() -> void:
	# Ateş çömleği demirli bir kadırgaya düşer
	var g := get_node_or_null("FireGalley") as Node3D
	var fp := FIRE_GALLEY + Vector3(0, YANGIN_Y, 0)
	phase = "kayik"
	player.frozen = false      # nişandan sonra kilitli kalmasın: kayığa dönüp bakabilir, kovalara koşabilir
	for y in _yan:
		y.set("acik", true)
	await _kundakci()
	# Haber vermeyenin güvertesi kuru: ateş altı yerden sarar. Haber verildiyse o ana dek dökülen su ateşi küçük tutar
	if not _haber:
		_pours = 0.0
	var islak := _pours > 0.0
	Vfx.explosion(self, fp + Vector3(-1.6, 0, 0), 0.45 if islak else 0.8)
	Audio.sfx_at("patlama", fp, -9.0 if islak else -6.0)
	if islak:
		for k in 3:
			Vfx.steam(self, fp + Vector3(-2.4 + k * 0.9, -0.5, 0.2 * (k - 1)), true, 3.0)
		Audio.sfx_at("sondur", fp, 1.0)
		hud._toast(tr("UI_17O_ISLAK").replace(": ", ":\n"), Color("9fe08a"), 3.5)      # iki satır: yangın süresinin yazısını örtmesin
	DostTepki.tehdit(get_tree(), fp, "top")
	_fire_light = OmniLight3D.new()
	_fire_light.position = fp + Vector3(0, 1.0, 0)
	_fire_light.light_color = Color("ff8a3a")
	_alev_k = 0.7 if islak else 1.0
	_fire_light.light_energy = 6.0 * (1.0 - _pours / POUR_GOAL) * _alev_k
	_fire_light.omni_range = 18.0
	add_child(_fire_light)
	_fire_snd = Audio.loop_at("yangin", _fire_light, -5.0 if islak else -1.0)    # kadırga 40 sn çıtırtısız yanıyordu
	_alevler(fp, true, 6 - ceili(_pours))
	# Duman ve kıvılcım sütunu (yangın söndükçe azalır)
	_smoke = Vfx.smolder(self, fp + Vector3(0, 0.5, 0), 0.9 if islak else 1.4, true)
	if GameState.autotest:
		await hud.say("SPK_TOPCU", "D17O_A_FIRE")
	player.frozen = false
	phase = "fire"
	_fire_t = FIRE_TIME
	_start_brigade()
	_update_fire_objective()
	if not GameState.autotest:
		# "Kovaları kapın!" denirken kovalar çalışır; süre ve asker zinciri söz bitince işler (denge aynı)
		_fire_bekle = true
		player.odak_yenile()
		await hud.soz_akisi([["SPK_TOPCU", "D17O_A_FIRE"]], {"is": true})
		_fire_bekle = false
		if not _haber:      # haber verildiyse zincir çoktan kurulu, hiç durmadı
			_chain_t = 1.8
	for s in _chain:
		s.look_target = fire_nodes[0] if not fire_nodes.is_empty() else null
	if Siege.kadri_ally():
		_kadri_arrives()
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
	hud.set_chase("", 0.0)
	hud.set_objective("")
	hud.set_prompt("")
	if _pours < POUR_GOAL and not Stage.fast():
		await _son_kovalar()
	_stop_brigade()
	player.frozen = true
	if carrying:
		_drop()


## Alevler güvertenin üstünde, çömleğin düştüğü yerden kıça (x +) yayılır (yarısı geminin iki yanında, suyun üstünde yanıyordu:
## kadırga x boyunca yatar). Söndürülürken iskeleye yakın olan önce söner, kıçtaki en sona kalır.
func _alevler(fp: Vector3, yayil: bool, kac := 6) -> void:
	for i in range(6 - kac, 6):      # ıslak güvertede ateş kıça varamaz
		var f := Flame.blaze(self, 0.35, 1.4, fp + Vector3(4.6 - i * 1.25, 0.2, 0.55 * sin(i * 2.4)))
		fire_nodes.append(f)
		if yayil and i < 4 and not Stage.fast():
			f.visible = false
			get_tree().create_timer(0.8 + (3 - i) * 1.1, false).timeout.connect(func():
				if is_instance_valid(f):
					f.visible = true)


## kadri/alone testleri: ikinci (son) kova yangının son iki saniyesinde dökülür.
func _last_bucket_bot() -> void:
	while phase == "fire" and _fire_t > 2.0:
		await get_tree().process_frame
	if phase == "fire":
		_on_interact("buckets")
		_on_interact("galley_fire")


var _fire_bekle := false          # "Kovalar!" sözü sürüyor: süre daha işlemez
var _alev_g := 1.0                # süre geçtikçe kalan alevler büyür
var _alev_k := 1.0                # ıslak güvertede alevler bodur
const ISLAK_EN := 2.0             # ateş düşmeden dökülen su en çok bu kadar kova sayılır


## Kovaların işi var mı: yangında, bir de haber verildiyse ateş daha düşmeden
func _su_isi() -> bool:
	return phase == "fire" or (phase == "kayik" and _haber)


## Ateş düşmeden güverteye dökülen su: tahta ıslanır, çömlek düşünce ateş küçük kalır
func _islat(m: float, at: Vector3) -> void:
	_pours = minf(_pours + m, ISLAK_EN)
	var yer := Vector3(at.x, GEMI_Y + DON.KADIRGA_GUVERTE, at.z)
	Vfx.wet_mark(self, yer, randf() * TAU, false, 60.0, 1.8, true)
	Vfx.water_drops(self, yer, yer.y, 8, 2.0)
	Audio.sfx_at("dok", yer, -1.0, 0.9)
	if _elden_kova:      # oyuncu kovaların başına vardı: sayı işler
		_update_fire_objective()


var _elden_kova := false          # oyuncu haberden sonra ilk kovasını doldurdu


## Süre doldu: zincir bırakmaz, kalan alevleri art arda dört kovayla söndürür (kıç yanarken herkes durup "kurtardık" deniyordu)
func _son_kovalar() -> void:
	for k in 4:
		if fire_nodes.is_empty() or _chain.is_empty():
			return
		var son: Soldier = _chain[_chain.size() - 1 - (k % 2)]
		son.rig.egil(-0.18, 0.15, 0.3)
		var yer := _siradaki_alev()
		_water_arc(son.global_position + Vector3(0, 1.25, 0.3), yer)
		await get_tree().create_timer(0.45, false).timeout
		Vfx.steam(self, yer, true, 3.0)
		Audio.sfx("sondur", -1.5)
		for j in ceili(fire_nodes.size() / float(4 - k)):
			(fire_nodes.pop_back() as Node3D).queue_free()
		if _fire_light:
			_fire_light.light_energy *= 0.55
		await get_tree().create_timer(0.55, false).timeout


## Sıradaki (en önce sönecek) alevin yeri: su hep geminin ortasına dökülüyor, kıçtaki kendi kendine sönüyordu
func _siradaki_alev() -> Vector3:
	if fire_nodes.is_empty():
		return FIRE_GALLEY + Vector3(randf_range(-2.4, 0.4) if phase == "kayik" else 0.0, YANGIN_Y, -0.2)
	return (fire_nodes[-1] as Node3D).global_position + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.25, 0.25))


func _update_fire_objective() -> void:
	var done := mini(int(_pours + 0.001), POUR_GOAL)      # aşağı yuvarlanır: 9,6'da "10/10" yazıp iş bitmiyordu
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
	if _brigade_on:      # kayık haber verildiyse önceden koştular
		return
	_brigade_on = true
	_chain_t = 1.8
	_el_kur()
	var coats := [Color("2f5fa8"), Color("6a4a3a"), Color("8a6a4a"), Color("b3262d"), Color("3a6b3a")]
	for i in CHAIN_PTS.size():
		var s := Soldier.new(coats[i % coats.size()], "stand", "bork" if i % 2 == 0 else "turban")
		# Bataryadan ve ordugâhtan koşarak gelirler
		s.position = Vector3(9.5 + i * 0.7 if i < 4 else 16.2 + i * 0.7, 0, -23.0 - (i % 3) * 1.4)      # çadırların arasından (topların dibinde beliriyorlardı)
		add_child(s)
		_chain.append(s)
		var to: Vector3 = CHAIN_PTS[i]
		# İskeledekiler (y 0,5) önce iskelenin başına (z -0,5) koşar, oradan kalasa basar: eskiden iskelenin ayak izinde
		# yerde (y 0) durup kalasın içinden yükseliyorlardı
		var mid := Vector3(to.x, 0.0, minf(to.z, -0.9 if to.y > 0.1 else -0.4))
		s.rotation.y = atan2(mid.x - s.position.x, mid.z - s.position.z)
		var d := s.position.distance_to(mid)
		var tw := create_tween()
		tw.tween_property(s, "position", mid, d / 5.6 if not GameState.autotest else 0.05)
		tw.tween_callback(func(): s.rotation.y = atan2(to.x - mid.x, to.z - mid.z))
		if to.y > 0.1:
			tw.tween_property(s, "position", Vector3(to.x, to.y, -0.45), 0.25 if not GameState.autotest else 0.05)
		tw.tween_property(s, "position", to, 0.4 if not GameState.autotest else 0.05)
		tw.tween_callback(func(): _zincire_gir(i))
	# Topçubaşı da iskelenin başına koşar, oradan yönetir (sözleri 20 m geriden geliyordu)
	topcu.look_target = null
	Stage.walk_on_ground(topcu, Vector3(14.6, 0, -2.7), func(_x: float, _z: float) -> float: return 0.0, 4.4, FIRE_GALLEY)


## Zincirdekilerin elleri: boş beklerken belde hazır durur, kova gelince ona uzanır ve onunla gider (kova, elleri havada
## duran sekiz kişinin önünden kendi kendine kayıyordu)
var _eller: Array[Node3D] = []
var _kovalar: Array[Node3D] = []
var _boslar: Array[Node3D] = []      # iskelenin ucuna bırakılan boş kovalar
const KOVA_EL := 0.17                # iki elin kovanın yanlarındaki açıklığı


func _el_kur() -> void:
	for e in _eller:
		if is_instance_valid(e):
			e.queue_free()
	_eller.clear()
	for i in CHAIN_PTS.size():
		var e := Node3D.new()
		add_child(e)
		_eller.append(e)


## Kovanın i. kişinin önündeki yeri: kişinin kendi yüzünün önü
func _kova_yeri(i: int) -> Vector3:
	var s: Soldier = _chain[i]
	var on := s.global_basis.z * Vector3(1, 0, 1)
	return s.global_position + on.normalized() * 0.4 + Vector3(0, 1.0, 0)


func _zincire_gir(i: int) -> void:
	if i >= _chain.size() or not is_instance_valid(_chain[i]) or not _brigade_on:
		return
	var s := _chain[i]
	# Kovanın geldiği yana değil suya ve gemiye dönük: ikişer ikişer karşılıklı dururlar
	var h := FIRE_GALLEY if i >= 4 else (CHAIN_PTS[i] as Vector3) + Vector3(0.9, 0, 2.0)
	s.rotation.y = atan2(h.x - s.position.x, h.z - s.position.z)
	var e := _eller[i]
	e.global_transform = Transform3D(Basis(Vector3.UP, s.rotation.y), _kova_yeri(i) - Vector3(0, 0.12, 0))
	Stage.grip_hold(s, e, [Vector3(-KOVA_EL, 0, 0), Vector3(KOVA_EL, 0, 0)])


func _eller_tick(dt: float) -> void:
	for i in _eller.size():
		if i >= _chain.size() or not is_instance_valid(_chain[i]) or not _chain[i].has_meta("grip_tw"):
			continue
		var dur := _kova_yeri(i)
		var h := dur - Vector3(0, 0.12, 0)
		for b in _kovalar:
			if is_instance_valid(b) and b.global_position.distance_to(dur) < 0.55:
				h = b.global_position
		var e := _eller[i]
		e.global_position = e.global_position.lerp(h, minf(1.0, dt * 16.0))


## Kovalarla koşup gelir: varış noktasının 9 m gerisinden (mutfak tarafı) koşar.
func _run_in(p: Person, to: Vector3) -> void:
	# Koşu topların önündeki toprak siperin (x −6..6, z 0..1,6; satır 145) içinden başlamasın: başlangıç siperin doğu
	# ucunun ötesinde (Kadri x 4'ten koşuyor, siperin içinden geçiyordu: PACE VISAUDIT insolid)
	# Ordugâh yanından, ikişer metre arayla (üçü de aynı noktadan iç içe doğup siperin önünden kayıyordu)
	if Stage.fast():
		p.position = to
		return
	var son := p.rotation.y
	p.position = to + Vector3(-2.6 + _kadri_crew.size() * 0.8, 0, -10.5 - _kadri_crew.size() * 1.6)
	var v := to - p.position
	p.rotation.y = atan2(v.x, v.z)
	var tw := p.create_tween()
	tw.tween_property(p, "position", to, v.length() / 4.1)
	tw.tween_callback(func(): p.rotation.y = son)


## Kadri ile yamakları kovayı denize daldırır, zincirin başındakine uzatır (varınca kovayla dikiliyorlardı)
func _kadri_is() -> void:
	await get_tree().create_timer(3.4, false).timeout
	var n := 0
	var l: Array[Person] = [kadri]
	l.append_array(_kadri_crew)
	while is_inside_tree() and _brigade_on:
		var p := l[n % l.size()]
		p.face_toward(p.global_position + Vector3(0.1, 0, 1.0))
		p.emote("bow")
		Vfx.water_ring(self, p.global_position + Vector3(0, 0, 0.9), WATER_Y, 0.2, 0.8, 1.0, 0.45)
		Audio.sfx_at("doldur", p, -9.0, 1.10)
		await get_tree().create_timer(0.75, false).timeout
		if not is_inside_tree() or not is_instance_valid(p):
			return
		var al: Node3D = _chain[mini(n % l.size(), _chain.size() - 1)]
		p.face_toward(al.global_position)
		p.reach_to(p.global_position.lerp(al.global_position, 0.45) + Vector3(0, 1.05, 0), 0.7)
		await get_tree().create_timer(0.5, false).timeout
		n += 1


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
	if not Stage.fast():
		_kadri_is()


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
			Stage.grip_release(s)
			s.look_target = null


func _brigade_tick(delta: float) -> void:
	if not _brigade_on:
		return
	_eller_tick(delta)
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
	Audio.sfx("doldur", -15.0, 1.10)
	var dip := (CHAIN_PTS[0] as Vector3) + Vector3(0, 0, 0.9)
	Vfx.water_ring(self, dip, WATER_Y, 0.2, 0.9, 1.0, 0.45)      # kova suya daldırılır (yayma P2)
	Vfx.water_drops(self, Vector3(dip.x, WATER_Y, dip.z), WATER_Y, 4)
	var tw := create_tween()
	_kovalar.append(b)
	tw.tween_property(b, "global_position", _kova_yeri(0), 0.35)
	for i in range(1, CHAIN_PTS.size()):
		tw.tween_interval(0.07)
		tw.tween_property(b, "global_position", _kova_yeri(i), 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _npc_throw(b))


func _npc_throw(b: Node3D) -> void:
	if not _brigade_on or (fire_nodes.is_empty() and phase != "kayik"):
		_kovalar.erase(b)
		b.queue_free()
		return
	var last: Soldier = _chain[_chain.size() - 1]
	last.rig.egil(-0.18, 0.15, 0.3)
	var aim := _siradaki_alev()
	_water_arc(b.global_position + Vector3(0, 0.2, 0), aim)
	_bosalt(b, last)
	await get_tree().create_timer(0.45, false).timeout
	if phase == "kayik":
		_islat(NPC_POUR, aim)
	if phase != "fire":      # yangın o arada bitti: silinen hedef geri yazılmasın
		return
	if _pours >= POUR_GOAL - 1.0:      # son birim oyuncunun: asker kovası alevi yalnız bastırır
		Vfx.steam(self, aim, true, 3.0)
		Audio.sfx("sondur", -3.5)
		return
	_extinguish(NPC_POUR, aim)


## Kova ateşe doğru devrilir, boşalınca iskelenin ucuna bırakılır (su savrulurken kova elde yok oluyordu)
func _bosalt(b: Node3D, kim: Soldier) -> void:
	var on := (kim.global_basis.z * Vector3(1, 0, 1)).normalized()
	var yan := on.cross(Vector3.UP).normalized()
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", b.global_position + on * 0.22 + Vector3(0, 0.12, 0), 0.14)
	tw.parallel().tween_property(b, "quaternion", Quaternion(yan, -1.5), 0.16)
	tw.tween_interval(0.12)
	tw.tween_property(b, "quaternion", Quaternion.IDENTITY, 0.2)
	tw.tween_callback(func(): _kovalar.erase(b))
	var n := _boslar.size()
	var yer := Vector3(19.0 - (n % 3) * 0.42, 0.67, 4.36 - (0.42 if n % 6 >= 3 else 0.0))
	tw.tween_property(b, "global_position", yer, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_boslar.append(b)
	if n >= 6 and is_instance_valid(_boslar[n - 6]):      # aynı yere konan eskisi kalkar
		tw.tween_callback(_boslar[n - 6].queue_free)


## Su yayı: kovadan savrulan damlalar parabolle ateşe düşer.
func _water_arc(from: Vector3, to: Vector3) -> void:
	DON.su_savur(self, from, to)


## Yangın biraz söner: buhar, ses; her tam birimde bir alev kaybolur, ışık azalır.
func _extinguish(amount: float, at: Vector3) -> void:
	var before := int(_pours)
	_pours += amount
	Vfx.steam(self, at, true, 3.0)
	Audio.sfx("sondur", -2.5)
	if int(_pours) > before:
		var remove := int(_pours) - before
		for i in remove:
			if fire_nodes.size() > ceili(float(POUR_GOAL - int(_pours)) * 0.6) and not fire_nodes.is_empty():
				var f: Node3D = fire_nodes.pop_back()
				f.queue_free()
		if _fire_light:
			_fire_light.light_energy = 6.0 * clampf(1.0 - _pours / POUR_GOAL, 0.0, 1.0) * _alev_k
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
		player.show_remote(true)
	player.hiz_al("kova")


func _dawn() -> void:
	var quick := _pours >= POUR_GOAL
	for y in _yan:
		y.set("acik", false)
	if quick:
		_alev_kapa()
		if _smoke:
			_smoke.queue_free()
			_smoke = null
	# Yetişmediyse kıç hâlâ yanarken söylenir (süre dolunca alevler tek karede yok oluyordu)
	player.frozen = false
	await hud.soz_akisi([["SPK_TOPCU", "D17O_A_OUT" if quick else "D17O_A_BURNED"]])
	player.frozen = true
	await hud.fade_to(1.0, 1.0)
	await hud.card([[tr("UI_CH17O_DAWN"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	_safak(quick)      # gök, ekran karanlıkken ağarır
	_safak_yerleri()
	await hud.fade_to(0.0, 1.0)
	player.frozen = false      # şafakta kıyı serbest (30 sn kilitli dinleniyordu)
	await hud.soz_akisi([["SPK_TOPCU", "D17O_A_DAWN_SAVED" if quick else "D17O_A_DAWN"], ["SPK_TOLGA", "D17O_T_END"]])    # kurtulan kadırgaya "yandı" denmesin
	if kadri:
		kadri.set_activity("")
		kadri.look_target = player
		if GameState.autotest:
			player.global_position = KADRI_AT + Vector3(-0.4, 0.05, -2.0)
			player.face(kadri.global_position + Vector3(0, 1.5, 0))
		var yaninda := GameState.autotest or await _kadriye_git()
		await hud.soz_akisi([["SPK_KADRI", "D17O_K_DAWN" if quick else "D17O_K_DAWN_BURNED"]], {"konusan": kadri, "menzil": 5.0} if yaninda else {})
		hud.set_objective("")
	await hud.soz_akisi([["SPK_NIHAT", "D17_N_END_ANY"]])     # kalan kayıt sayısı tarafa ve yola göre değişir (Siege.ORDER)
	player.frozen = true
	_outcome = "17O.1" if quick else "17O.2"
	Siege.record(17, _photo, "SIEGE_NOTE_17O_%s" % _outcome.split(".")[1])


## Karanlıkta: gece boyu kova taşıyanlar kıyıda oturmuş dinlenir, Topçubaşı oyuncunun yanına gelmiştir (şafak sözü 5-15 m
## geriden, görünmeyen birinden geliyordu); arkasında yanan kadırga görünür
func _safak_yerleri() -> void:
	if GameState.autotest:
		return
	if player.floating or player.global_position.y < -0.2:      # sabaha dek suda kalmadı: kumsala çıkmış
		_su.call("_birak")
		player.global_position = Vector3(clampf(player.global_position.x, WALK.position.x, FIRE_GALLEY.x - 2.2), 0.05, -0.8)
		player.velocity = Vector3.ZERO
	var pp := player.global_position
	for i in _chain.size():
		var s := _chain[i]
		if not is_instance_valid(s):
			continue
		var yer := Vector3(9.4 + i * 1.15, 0, -5.4 - (i % 2) * 1.1)
		if Vector2(yer.x - pp.x, yer.z - pp.z).length() < 1.8:
			yer.z -= 2.4
		s.position = yer
		s.rotation.y = 0.35 * float(i % 3 - 1)
		s.look_target = null
		s.rig.activity = "sit_ground"
	var ali := Vector3.ZERO
	if absf(pp.x - FIRE_GALLEY.x) < 1.4 and pp.z > -2.4:      # iskelede: gemiyle oyuncunun arasında, yana kaçık
		var ileri := pp.z + 2.0 < 4.2
		ali = Vector3(FIRE_GALLEY.x + (0.6 if pp.x < FIRE_GALLEY.x else -0.6), 0, pp.z + 2.0 if ileri else pp.z - 2.0)
		ali.y = 0.5 * clampf((ali.z + 2.25) / 1.8, 0.0, 1.0)
	else:
		var d := ((FIRE_GALLEY - pp) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.42)
		ali = Vector3(pp.x + d.x * 2.2, 0, minf(pp.z + d.z * 2.2, -0.6))
	topcu.remove_meta("stage_walk")
	topcu.rig.activity = ""
	topcu.global_position = ali
	topcu.look_target = player
	Stage.face(topcu, pp)
	player.face((ali + Vector3(0, 1.5, 0)).lerp(FIRE_GALLEY + Vector3(0, 1.2, 0), 0.12))


## Kadri'nin yanına oyuncu kendi yürür (kararıp yanında beliriyordu); oyalanırsa Kadri gelir. Döner: yanına vardı mı (dakika
## dolduysa hedef durur, söz oyuncuyu beklemeden söylenir: hedef siliniyor, söz de hiç başlamıyordu)
func _kadriye_git() -> bool:
	var t := 0.0
	var geldi := false
	hud.set_objective(tr("UI_PROMPT_TALK_TO") % tr("SPK_KADRI"), kadri, 1.9)
	while player.global_position.distance_to(kadri.global_position) > 2.6 and t < 60.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if t > 25.0 and not geldi:
			geldi = true
			kadri.emote("wave")
			Stage.approach(kadri, player.global_position, 1.8, 2.0)
	var vardi := player.global_position.distance_to(kadri.global_position) <= 2.7
	if vardi:
		hud.set_objective("")
	return vardi


func _alev_kapa() -> void:
	for f in fire_nodes:
		if is_instance_valid(f):
			f.visible = false
	if fire_glow:
		fire_glow.visible = false       # kadırganın turuncu lambası da söner: ekranda alev kalmaz
	if _fire_light:
		_fire_light.light_energy = 0.0
	if _fire_snd:
		_fire_snd.stop()


## Kart karanlığında: gök ağarır, düşman gemileri gitmiş, kıyıya çıkan denizciler yakalanmış, yanan yer isli
func _safak(quick: bool) -> void:
	_alev_kapa()
	Night.dawn(self)
	DON.isik_gucu(0.25)                 # fenerlerin sudaki ışığı da solar
	for g in ships:
		g.visible = false
	if is_instance_valid(_kayik):
		_kayik.queue_free()
	var fg := get_node_or_null("FireGalley") as Node3D
	if fg != null:
		_kavur(fg, -3.0 if quick else -1.0, 1.5 if quick else 7.8, 0.55 if quick else 0.93)
		if not quick:
			for ad in ["Tente"]:
				var tn := fg.find_child(ad, true, false) as Node3D
				if tn != null:
					tn.visible = false      # bez tente yandı, kasnakları kaldı
	# Esirler (LORE_17O_3): yüzerek kıyıya çıkanlar kumsalda oturur, başlarında nöbetçi
	for i in _yuzen.size():
		var s := _yuzen[i] as Person
		s.global_position = Vector3(6.6 + i * 1.1, 0.0, -7.6 - 0.25 * (i % 2))
		s.rotation = Vector3(0, 0.25 * (i - 1), 0)
		s.set_activity("sit_ground")
	if not _yuzen.is_empty():
		var nb := Soldier.new(Color("b3262d"), "stand", "bork")
		nb.position = Vector3(9.9, 0, -6.6)
		add_child(nb)
		nb.rotation.y = atan2(-2.4, -1.0)


## Isli, kömürleşmiş tahta: geminin yerelinde z0..z1 arasındaki köşelerin rengi kararır (kadırgada hiç yanık izi yoktu)
func _kavur(g: Node3D, z0: float, z1: float, guc: float) -> void:
	var ters := g.global_transform.affine_inverse()
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var am := mi.mesh as ArrayMesh
		if am == null:
			continue
		var tf := ters * mi.global_transform
		var ym := ArrayMesh.new()
		var oldu := false
		for s in am.get_surface_count():
			var a := am.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_COLOR] != null:
				var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
				for i in c.size():
					var p := tf * v[i]
					var k := smoothstep(z0 - 1.2, z0 + 0.8, p.z) * (1.0 - smoothstep(z1 - 0.8, z1 + 1.2, p.z)) * smoothstep(0.6, 1.8, p.y)
					k *= guc * (0.8 + 0.2 * sin(p.z * 3.1 + p.x * 5.0))
					if k > 0.01:
						c[i] = c[i].lerp(Color(0.045, 0.04, 0.038, c[i].a), k)
						oldu = true
				a[Mesh.ARRAY_COLOR] = c
			ym.add_surface_from_arrays(am.surface_get_primitive_type(s), a)
			ym.surface_set_material(s, am.surface_get_material(s))
		if oldu:
			mi.mesh = ym


func _process(delta: float) -> void:
	_t += delta
	# Düşme kurtarması: bir yerden kayıp haritanın altına düşerse bataryaya dön
	if player and player.global_position.y < -3.0 and not player.floating:
		player.global_position = GUN + Vector3(0.0, 0.05, -2.3)
		player.velocity = Vector3.ZERO
	if phase in ["watch", "drill"] and not _coco_sunk:
		if gun_crew.state in ["aim", "fly"]:
			_coco_z = maxf(_coco_z - 0.35 * delta, 44.0)      # nişan alınırken küreği yavaşlatır, ağır ağır kayar
		else:
			_coco_z = move_toward(_coco_z, _coco_git, _coco_hiz * delta)
		coco_boat.position = Vector3(30.0, sin(_t) * 0.05, _coco_z)
		for i in ships.size():
			ships[i].position = Vector3(24.0 + i * 16.0, sin(_t + i) * 0.05, remap(_coco_z, 120.0, 53.0, 140.0, 88.0))
	elif _kaciyor and phase != "dawn":
		for i in ships.size():
			var g := ships[i]
			g.rotation.y = move_toward(g.rotation.y, PI * (1.0 if i == 0 else -1.0), delta * 0.22)
			g.position += -g.basis.z * delta * 2.6
			g.position.y = sin(_t + i) * 0.05
			if g.position.z > 175.0:
				g.visible = false
		for s: Person in _yuzen:
			if is_instance_valid(s) and s.position.z > 14.0 and s.activity == "swim":
				s.position += Vector3(-0.12, 0, -0.45) * delta
	for f in fire_nodes:
		if f.visible:
			f.scale = Vector3(sqrt(_alev_g), _alev_g * (1.0 + sin(_t * 9.0 + f.position.x) * 0.25), sqrt(_alev_g))
	for g: Node3D in [coco_boat] + ships:      # kürekler çekilir (donuk duruyorlardı)
		var kr := g.get_node_or_null("BosKurekler") as Node3D if is_instance_valid(g) else null
		if kr != null and not (g == coco_boat and _coco_sunk):
			var fz := _t * 4.6 + g.position.x
			kr.position = Vector3(0, 0.1 * maxf(cos(fz), -0.2), 0.32 * sin(fz))
	_palamar_adim(delta)
	if phase == "fire":
		if not _fire_bekle:
			_fire_t -= delta
			if not _yol_dendi and _fire_t < FIRE_TIME - 5.0 and not GameState.autotest:
				_yol_dendi = true
				hud._toast(tr("UI_17O_PALAMAR_YOL"), Color("ffd98a"), 4.5)
		_alev_g = _alev_k * (1.0 + 0.9 * (1.0 - clampf(_fire_t / FIRE_TIME, 0.0, 1.0)))      # "Yangın yayılıyor": kalan alevler büyür
		if _kes_t > 0.0:
			hud.set_chase(tr("UI_CH29_CUT"), _kes_t / KES_SN, false, false)
		else:
			hud.set_chase(tr("UI_CH17O_TIME") % maxi(0, int(ceil(_fire_t))), 1.0 - _fire_t / FIRE_TIME)
		if not _fire_bekle or _haber:
			_brigade_tick(delta)
		if _fire_t <= 0.0 or _pours >= POUR_GOAL:
			phase = "fire_done"
	elif _su_isi() and not GameState.autotest:
		_brigade_tick(delta)


func _on_focus(id: String) -> void:
	_odak = id
	match id:
		"palamar_bas", "palamar_kic":
			hud.set_prompt(tr("UI_PROMPT29_CUT") if phase == "fire" else "")
		"buckets":
			hud.set_prompt(tr("UI_PROMPT17O_BUCKET") if _su_isi() and not carrying else "")
		"galley_fire":
			hud.set_prompt(tr("UI_PROMPT17O_POUR") if _su_isi() and carrying else "")
		"ogren_powder", "ogren_ball", "ogren_rammer":
			hud.set_prompt(tr("UI_PROMPT17O_OGREN"))
		_:
			hud.set_prompt("")


func _on_interact(id: String) -> void:
	if id.begins_with("ogren_"):
		_ogren_al(id.trim_prefix("ogren_"))
		return
	if not _su_isi():
		return
	match id:
		"buckets":
			if carrying:
				return
			carrying = true
			_elden_kova = true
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
			player.show_remote(false)      # boştaki sağ el havada yumruk duruyordu
			player.hiz_ver("kova", 0.8)
			_carry_c = Carry.attach(player, _carry, {"weight": 0.6, "balance": true})
			Audio.sfx("doldur", -7.0, 1.07)
			_update_fire_objective()
			_on_focus(player.focus_id)      # "[E] Kovayı doldur" bakış dönene dek kalıyordu
		"galley_fire":
			if not carrying:
				return
			var fill := _carry_c.fill if is_instance_valid(_carry_c) else 1.0     # yolda dökülen su söndürmez
			_drop()
			_water += 1
			var aim := _siradaki_alev()
			_water_arc(player.camera.global_position + Vector3(0, -0.3, 0) - player.camera.global_basis.z * 0.6, aim)
			Audio.sfx("dok", 3.5, 0.96)
			if phase == "kayik":
				_islat(fill, aim)
				_on_focus(player.focus_id)
				return
			_extinguish(fill, aim)
			# Yalnız yangın gerçekten söndüğünde "Söndü!"; 3. kovadan sonra nötr replik (sayı sabitlenmesin)
			var line := "D17O_T_POUR_OUT" if _pours >= POUR_GOAL else ("D17O_T_POUR_%d" % _water if _water <= 2 else "D17O_T_POUR_MORE")
			hud.bark("SPK_TOLGA", line, 2.2)
			_on_focus(player.focus_id)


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
	c.taken[_outcome] = true
	if _atesledi:      # topu hiç ateşlemeyene "Kıyı topu ateşlendi" denmesin
		c.taken["gun"] = true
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
	_coco_z = 81.0
	_coco_git = 81.0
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
	_alevler(fp, false)
	_smoke = Vfx.smolder(self, fp + Vector3(0, 0.5, 0), 1.4, true)
