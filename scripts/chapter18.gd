extends Node3D
## Bölüm 18 — Fıçı Köprü (Tolga · Mayıs başı 1453, Haliç'in iç ucu, Osmanlı kıyısı). docs/SIEGE.md §3.
##
## Osmanlılar Haliç'in en iç kısmında, fıçıları ikişer ikişer bağlayıp üstüne kalas döşeyerek bir köprü kurar;
## köprünün üstüne top konur (Kritovoulos). Tolga köprücü ustanın yanında çalışır: her bölümde
##   fıçı çiftini suya yuvarla (E) · iki kez halatla bağla (zamanlama, E) · kalasları döşe (E).
## Bağ kaçarsa bölüm eğri durur. Altı bölüm sonunda top köprüye çekilir. Tespit karesi: köprünün üstündeki top.
##   18.1 Köprü sağlam (en çok iki kaçan bağ) · 18.2 Köprü eğri ama ayakta
## İlk gece nöbetçilerle dost olunduysa (guards_like_tolga, 4a) Hasan ile Hüseyin fıçıları tutar: bağın zamanı genişler.
## Kaçan bir bağ çantadaki koli bandıyla sarılabilir (bir şerit): bölüm doğrulur, kaçan sayılmaz.
## Kaza rotası (17.3, Dallanma v3 §3): Bizans tarafında Haliç'te ikinci kez suya düşen Tolga'yı Osmanlı kayıkçıları
## çekmiştir; bu sayfayı esir işçi olarak oynar (kart, Nihat, usta ona göre), sonunda Büro geri alır (Bizans: 19).
##   --autotest[=crooked|twins|near|tape|captive]   (varsayılan: 18.1; near: bağlar ikizsiz pencerenin hemen dışında,
##   twins: aynı bağlar ikizlerle tutar, tape: ilk dört bağ kaçar, üçü bantla sarılır)

const DON := preload("res://scripts/level/donanma.gd")
const MU := preload("res://scripts/level/mutfak.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const SUR_TOPU := Vector3(-0.25, 10.4, World1453.BRIDGE_W - 0.55)      # Haliç surundaki küçük topun ağzı (18B'deki mazgal)
const SUR_TOP_Z := World1453.BRIDGE_W + 0.75      # topun yeri: surun üstü (yüzün 1,4 m önünde, boşlukta duruyordu)
const SurOyuk := preload("res://scripts/level/sur_oyuk.gd")
const SECTIONS := 6            # Tolga'nın kurduğu bölümler
const UZUN := 11               # biten köprü: kalanını ustanın adamları kurar; boyu ve topun yeri 18b'deki gibi (uç z 35)
const SEC_LEN := 3.0
const SHORE_Z := 0.0
const DECK_Y := 0.7
const GROUND_Y := 0.3          # kıyı zemininin üstü (karakterler ve eşyalar buraya basar, zemine gömülmez)
const WIN := 0.16
const WIN_TWINS := 0.23        # ikizler fıçıyı tutar: bağın yeşil bandı genişler
const FR := 0.52               # yığındaki ve yuvarlanan fıçı (yüzen çift 0,57): küçük bir fıçı atılıyor, iki büyük fıçı çıkıyordu
const FB := 1.75
const YIGIN_X := -1.2          # fıçıların yuvarlandığı şerit

var su_yuzu := 0.0             # Haliç: bunun altındaki kumsala Tarih Defteri sayfası düşmez (lore.gd)

var player: Player
var hud: Hud
var usta: Person
var _kum_h: Callable            # kumsalın yüksekliği (x, z → y; +0,27)
var workers: Array[Person] = []
var _pushers: Array[Soldier] = []     # kıyıdaki üç işçi: topun arkasında iter (Soldier "push")
var cannon: Node3D
var sections: Array[Node3D] = []
var phase := "intro"
var _outcome := ""
var _captive := false       # kaza rotası: Haliç'ten çekilen esir işçi (Siege.captive)
var built := 0
var _tam := false           # köprü bitti: bütün bölümler yerinde
var _calkanti := 0.0        # yanına gülle düşen köprünün sallantısı (0..1)
var _kiyi_duvar: Array[StaticBody3D] = []      # su kenarındaki görünmez sınır
var _sigda := false         # oyuncu sığ suda ya da ıslak kumda
var _islandi := false
var _sig_t := 0.0
var step := ""              # "barrels" · "cek" · "lash" · "planks"
var lashes := 0
var misses := 0
var _gauge: Control
var _g := -1.0
var _g_dir := 1.0
var _g_center := 0.5
var _pile_barrel: Node3D
var _pile_plank: Node3D
var _lash_point: Node3D
var _photo := ""
var cam: TespitCam
var _t := 0.0
## 4a'nın nöbetçileri (guards_like_tolga): köprü başında fıçıları tutarlar
var hasan: Soldier
var huseyin: Soldier
var taped := 0                 # bantla sarılan kaçan bağlar


func _ready() -> void:
	GameState.snapshot(18)
	if GameState.autotest and GameState.autotest_variant == "captive":
		GameState.chapter_outcomes[17] = "17.3"
		GameState.flags["siege_side"] = "O"
		GameState.flags["siege_detour"] = {"ch": 18, "from": "B", "after": 17}
	if GameState.autotest and GameState.autotest_variant in ["twins", "near"]:
		GameState.flags["guards_like_tolga"] = GameState.autotest_variant == "twins"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	_build()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	# Gün ortası, açık gök
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4a86c8")
	sm.sky_horizon_color = Color("bcd8ec")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.9
	e.fog_enabled = true
	e.fog_light_color = Color("c8d8e8")
	e.fog_density = 0.0022
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	# Haliç: su, Osmanlı kıyısı (tepeler, ordugâh, köprü malzemesi, kadırgalar), karşıda Haliç surları ve Blakherna
	# Tek harita: köprünün yeri Haliç'in en dar yeri (62 m); çevre (şehir, Blakherna, Galata, karşı kıyılar) dünyadan
	Horn.build(self, World1453.BRIDGE_W, Rect2(-62.0, -44.0, 124.0, 44.5), Vector2.ZERO, 1801, true, false, true, "horn_bridge")
	World1453.build(self, "horn_bridge", [Rect2(-Horn.WORLD_E, -Horn.WORLD_E, Horn.WORLD_E * 2.0, Horn.WORLD_E + World1453.BRIDGE_W + 3.0)], false)
	var ground := Props.solid(self, Vector3(120, 1.0, 40), Vector3(0, -0.2, SHORE_Z - 20.0), Color.WHITE)
	ground.get_child(0).visible = false
	# ASCI 44: şev suya doğru YÜKSELİYORDU (kıyıyla arasında ince bir su şeridi kalıyordu); kıyı düzünden suya iner, 2,9 m'de su altına girer
	# (düz levhaydı) kıvrımlı kenarlı, suya doğru ıslanan kumsal; kenarda gelip giden köpük
	var kum := Node3D.new()
	kum.position.y = 0.27
	add_child(kum)
	_kum_h = DON.kumsal(kum, -60.0, 60.0, SHORE_Z - 0.4, SHORE_Z + 2.9, 0.03 - 0.27, Color("6e5e42"), 18, Color("3b3226"), Callable(), 0.16)
	# Çalışma alanının iki yanında fıçı istifleri (katı; aralarında geçit: ötesi kıyı ve ordugâh, yürünür); su kenarında
	# görünmez korkuluk
	var dd := Dressing.new(1802)
	# Çemberli gerçek fıçılar tek örnekli çizim, kalaslar tek ağ (düz silindir ve levhaydı): Horn._yigin
	var fici: Array = []
	var kalas: Array = []
	var fy := func(p: Vector3, yaw: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)
	for sx: float in [-1.0, 1.0]:
		var z := -28.0
		var n := 0
		while z < -2.0:
			n += 1
			if n % 3 == 0:
				z += 3.4
				continue        # geçit
			dd.at(Vector3(sx * 24.5, 0.3, z), PI * 0.5)
			# Her istif başka: tam, yarısı alınmış, dikili, küçük (hepsi aynı 4-3-2 yığındı). Martıların konduğu ikisi tam kalır
			var ft: int = ([0, 4, 3, 0, 1, 2, 0, 0, 5] if sx < 0.0 else [0, 1, 5, 0, 3, 1, 0, 2, 0])[mini(n, 8)]
			var fd := PI * 0.5 if sx < 0.0 or ft == 0 else -PI * 0.5      # önüne yuvarlanan alana düşer
			dd.at(Vector3(sx * 24.5, 0.3, z), fd)
			for eng: Array in Horn.fici_dagi(fici, fy.call(Vector3(sx * 24.5, 0.3, z), fd), ft, n * 3):
				dd.solid(eng[0], eng[1])
			z += 3.4
	# Alanın içi (köprü yolunun iki yanı): kalas istifleri, marangoz tezgâhı, halat, katran kazanı, dikili fıçılar
	for spec in [[Vector3(13.0, 0.3, -9.0), 0.2], [Vector3(16.5, 0.3, -16.0), -0.3]]:
		dd.at(spec[0], spec[1])
		for i in 24:
			kalas.append([fy.call(spec[0], spec[1]), Vector3(3.8 - 0.14 * ((i * 5) % 4), 0.07, 0.235), Vector3((i % 8) * 0.257 - 0.9, 0.07 + (i / 8) * 0.085, 0.07 * sin(i * 2.1)), Color("9a7248").darkened(((i * 3) % 5) * 0.05), Vector3(0, 90, 0)])
		for z2: float in [-1.4, 0.0, 1.4]:
			kalas.append([fy.call(spec[0], spec[1]), Vector3(2.1, 0.06, 0.09), Vector3(0, 0.005, z2), Color("5a4028")])
		dd.solid(Vector3(2.1, 0.25, 3.8), Vector3(-0.02, 0.125, 0))      # istifin içinden yürünmesin (üstüne çıkılır)
		DON.kangal(self, (fy.call(spec[0], spec[1]) as Transform3D) * Vector3(1.8, 0, 1.4), 0.32, 4, 0.034, Color("b89a6a"), spec[1])
	dd.at(Vector3(15.4, 0.3, -22.8), 0.4)      # (dülgerin tomruğu tezgâhın altında kalıyordu)
	dd.solid(Vector3(2.4, 0.86, 0.9), Vector3(0, 0.43, 0))      # tezgâh: üç kalas tabla, dört eğik ayak, üstünde yontulan tahta
	var ty: Transform3D = fy.call(Vector3(15.4, 0.3, -22.8), 0.4)
	for m in 3:
		kalas.append([ty, Vector3(2.4, 0.07, 0.29), Vector3(0.02 * m, 0.82, -0.3 + m * 0.3), Color("7a5634").darkened(0.06 * m)])
	for k in 4:
		var ax := -0.95 + (k % 2) * 1.9
		var az := -0.32 + (k / 2) * 0.64
		kalas.append([ty, Vector3(0.09, 0.84, 0.09), Vector3(ax * 1.05, 0.39, az * 1.15), Color("5a3e26"), Vector3(rad_to_deg(-az * 0.24), 0, ax * 6.0)])
	kalas.append([ty, Vector3(1.9, 0.045, 0.24), Vector3(0.2, 0.88, 0.1), Color("b8905a"), Vector3(0, 5, 0)])
	dd.at(Vector3(-14.0, 0.3, -12.0), 0.0)
	for k in 7:
		fici.append(fy.call(Vector3(-14.0, 0.3, -12.0), 0.0) * Transform3D(Basis(Vector3.UP, k * 2.1), Vector3((k % 4) * 0.86 - 1.2, 0.6, (k / 4) * 0.86)))
		dd.solid(Vector3(0.72, 0.95, 0.72), Vector3((k % 4) * 0.84 - 1.2, 0.475, (k / 4) * 0.84))      # dikili fıçılar katı
	dd.at(Vector3(-15.0, 0.3, -22.0), 0.0)
	dd.solid(Vector3(1.1, 0.9, 1.1), Vector3(0, 0.45, 0))      # katran kazanı (odunu ve ocağıyla model; düz silindirdi)
	if not dd.gmodel("kazan", Vector3.ZERO, 30.0, GModel.gercek_hedef("kazan", {"carpan": 1.0})):
		dd.cyl(0.6, 0.7, Vector3(0, 0.55, 0), Color("2a2622"), Vector3.ZERO, 10)
	dd.build(self)
	Scenery.smoke_column(self, Vector3(-15.0, 0.8, -22.0), false)
	# Çalışma alanının içindeki işçiler: her biri malzemesinin başında işinde (yayma P2: donuk dikilen figürlerdi).
	# Yerleri ve engelleri aynı (içlerinden geçilmez: eski Crowd katısı boyunda görünmez kutu).
	var flat := func(_x: float, _z: float) -> float: return GROUND_Y
	for spec in [[Vector3(12.8, 0.3, -21.2), Vector3(-0.3, 0, -1), "hammer_log"], [Vector3(-13.8, 0.3, -21.0), Vector3(-0.6, 0, -1), "coil_rope"],
			[Vector3(15.2, 0.3, -9.4), Vector3(-1, 0, 0.2), "saw_log"], [Vector3(-12.4, 0.3, -10.8), Vector3(1, 0, 0.25), "hammer_log"],
			[Vector3(5.6, 0.3, -21.6), Vector3(0.5, 0, -1), "chop_log"]]:
		Stage.station(self, spec[2], spec[0], spec[1], {"ground": flat, "coat": [Color("8a6a4a"), Color("6a4a3a"), Color("7a5a3a")][int(absf(spec[0].x)) % 3],
			"hat": "turban", "person": false, "live": spec[2] in ["coil_rope", "carry_barrel"]})      # tokmak/testere: donuk figür (çizim bütçesi)
		var sb := Props.solid(self, Vector3(0.5, 1.8, 0.44), spec[0] + Vector3(0, 0.9, 0), Color.WHITE)
		sb.get_child(0).visible = false
		sb.set_meta("no_climb", true)
	# Alanın iki yanı (x 27..60, kıyı düzlüğü): köprü malzemesi yığınları ve başında işçiler, fıçı taşıyan sıralar,
	# kıyıda seyreden sancaklı bölükler. Kıyı ordugâhı (Horn) buradan sonra başlar; arası boş kalmasın.
	var sd := Dressing.new(1803)
	sd.chunk = 160.0
	var crowd: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1804
	for sx: float in [-1.0, 1.0]:
		var x := 27.5
		while x < 58.0:
			var p := Vector3(sx * x, GROUND_Y, rng.randf_range(-24.0, -12.0))
			var don := rng.randf_range(-0.3, 0.3) + (PI * 0.5 if rng.randf() < 0.5 else 0.0)
			sd.at(p, don)
			var yer: Transform3D = fy.call(p, don)
			match rng.randi() % 4:
				0, 1:
					for k in 12:
						rng.randf()      # rastgele sıra eskisi gibi kalsın
					Horn.fici_dagi(fici, yer, [4, 3, 1, 2, 0, 5][int(x * 0.7) % 6], int(x))
				2:
					for i in 7:
						for m in 2:
							kalas.append([yer, Vector3(3.6 - 0.15 * ((i + m) % 3), 0.08, 0.25), Vector3(-0.14 + m * 0.28, 0.1 + i * 0.11, 0.06 * sin(i * 2.0 + m)), Color("9a7248").darkened(((i + m) % 3) * 0.07), Vector3(0, 90, 0)])
					Stage.rope_coil(self, yer * Vector3(1.2, 0, 0.8), 0.3, 3.5, 0.03)
				_:
					if not sd.gmodel("kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85})):
						sd.box(Vector3(1.6, 0.14, 2.6), Vector3(0, 0.75, 0), Horn.WOOD)
					for k in 3:
						fici.append(yer * Transform3D(Basis(Vector3.UP, k * 2.0), Vector3(1.75 - k * 0.12, 0.6, -1.0 + k * 0.95)))
			for k in rng.randi_range(2, 4):
				var q := p + Vector3(rng.randf_range(-2.4, 2.4), 0, rng.randf_range(2.2, 3.4) * (1.0 if k % 2 == 0 else -1.0))
				crowd.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q), Horn.COATS[rng.randi() % Horn.COATS.size()]])
			x += rng.randf_range(6.5, 9.5)
		# Fıçı taşıyan sıra: yığınlardan su kenarına doğru (kıyıya dik), omuz omuza
		for k in 7:
			var q := Vector3(sx * (40.0 + rng.randf_range(-0.3, 0.3)), GROUND_Y, -8.0 + k * 1.1)
			crowd.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), q), Color("8a6a4a") if k % 2 == 0 else Color("6a4a3a")])
		# Seyreden bölük: suya (+Z) bakar; yanında sancak
		var c := Vector3(sx * 48.0, GROUND_Y, -32.0)
		var coat: Color = Color("b3262d") if sx < 0.0 else Color("2f5fa8")
		for i in 7:
			for j in 4:
				crowd.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), c + Vector3((i - 3) * 1.5 + rng.randf_range(-0.1, 0.1), 0, -j * 1.5)), coat])
		var fp := c + Vector3(-sx * 6.2, 0, 0.4)
		sd.at(Vector3.ZERO, 0.0)
		sd.sancak(fp, 5.5, 2.1, 1.4, Color("2e6a3a") if sx < 0.0 else Color("b3262d"))
	# Alanın içi: arkada (çadırların önünde) bekleyen iki bölük, kıyıda iki yanda köprüyü seyreden askerler
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 17.0, GROUND_Y, -27.0)
		# Soldaki bölük mola vermiş: iki halka oturan, aralarında ayakta birkaç kişi (iki bölük de aynı sıradaydı)
		if sx < 0.0 and not Scenery.HALK0:
			var mola: Array = []
			for h: Array in [[c + Vector3(-2.5, 0, -1.3), 1.25, 5, 0.4], [c + Vector3(2.3, 0, -1.9), 1.15, 4, 1.1]]:
				for i in int(h[2]):
					var a := float(h[3]) + TAU * i / float(h[2]) + 0.2 * sin(i * 2.7)
					var yn := Vector3(sin(a), 0, cos(a))
					mola.append([Transform3D(Basis(Vector3.UP, atan2(-yn.x, -yn.z)), (h[0] as Vector3) + yn * (float(h[1]) + 0.1 * sin(i * 3.0)))])
			mola = Scenery.ates_halkasi(mola)
			Crowd.place(self, mola, true, false)
			Crowd.yumusak(self, mola)
			sd.at(c + Vector3(-2.5, 0, -1.3), 0.0).hearth(Vector3.ZERO)
			sd.at(c + Vector3(2.3, 0, -1.9), 0.3).sacks(Vector3.ZERO)
			for q: Vector3 in [Vector3(-0.1, 0, -0.2), Vector3(0.5, 0, -1.1), Vector3(-4.6, 0, -0.4), Vector3(4.4, 0, -0.5), Vector3(4.1, 0, -1.5)]:
				crowd.append([Transform3D(Basis(Vector3.UP, q.x * 1.3), c + q), Color("3a6b3a")])
		for i in (0 if sx < 0.0 and not Scenery.HALK0 else 6):
			for j in 3:
				crowd.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)),
					c + Vector3((i - 2.5) * 1.4 + rng.randf_range(-0.1, 0.1), 0, -j * 1.5)), Color("3a6b3a") if sx < 0.0 else Color("b3262d")])
		var blk := Props.solid(self, Vector3(8.6, 2.0, 4.0), c + Vector3(0, 1.0, -1.5), Color.WHITE)
		blk.get_child(0).visible = false
		blk.set_meta("no_climb", true)
		for k in 4:
			var o := Soldier.new([Color("8a6a4a"), Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][k], "stand", ["bork", "turban"][(k + int(sx)) % 2])
			o.position = Vector3(sx * (12.0 + k * 2.5), GROUND_Y, -2.2 - (k % 2) * 0.6)
			o.rotation.y = -sx * 0.25
			add_child(o)
			if k % 2 == 0:
				o.equip("spear")
			elif not Scenery.HALK0:      # ASCI 44: silahsız olan köprüyü gösterir ya da yanındakine anlatır
				o.rig.activity = "sohbet_el" if (k + int(sx)) % 4 < 2 else "goge_isaret"
				if o.rig.activity == "sohbet_el":
					o.rotation.y = -sx * PI * 0.42
	sd.build(self)
	_is_alani(fici, kalas)
	Horn._yigin(self, fici, kalas)
	# Haliç'in martıları: su üstünde dönen küçük sürü, kıyıdaki fıçı istiflerinin tepesine konmuş üç kuş
	load("res://scripts/level/gulls.gd").make(self, Vector3(16.0, 0, 28.0), 7, 18.0, 13.0, 18)
	load("res://scripts/level/gulls.gd").konan(self, [[Vector3(24.5, 2.52, -3.82), 0.6], [Vector3(24.5, 2.52, -4.64), 2.4], [Vector3(-24.5, 2.52, -7.98), -0.8]], 18)
	Horn.figures(self, crowd)
	# Yalnız su kenarı (kıyıdan düşülmesin); yanlar ve arka açık
	for spec in [[Vector3(21.0, 4.0, 0.4), Vector3(-13.1, 2.0, SHORE_Z + 0.3)], [Vector3(21.0, 4.0, 0.4), Vector3(13.1, 2.0, SHORE_Z + 0.3)]]:
		var b := Props.solid(self, spec[0], spec[1], Color.WHITE)
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
		_kiyi_duvar.append(b)
	# Osmanlı kıyısı: çadırlar (alanın arka kenarı)
	for i in 6:
		var t := Night.tent(self, Vector3(-20.0 + i * 8.0, GROUND_Y, SHORE_Z - 34.0 - (i % 2) * 3.0), 2.4)
		t.rotation.y = i * 1.1
	# Köprünün kıyı ucu: kazıklar, iskele başı
	var isk := Props.solid(self, Vector3(5.0, 0.4, 3.0), Vector3(0, DECK_Y - 0.2, SHORE_Z + 0.5), Color.WHITE)
	isk.get_child(0).visible = false
	isk.set_meta("ground", true)      # duran usta ve ikizler tahtaya basar (altındaki kumsala iniyor, dizlerine dek tahtaya gömülüyorlardı)
	DON.iskele(self, Vector3(0, DECK_Y, SHORE_Z + 0.5), 5.0, 3.0, [1.3], 18, Color("8a6440"))
	for sx: float in [-2.2, 2.2]:
		var kz := Props.cyl(self, 0.18, 3.0, Vector3(sx, 0.2, SHORE_Z + 1.8), Color("5a3e26"), Vector3.ZERO, 6)
		Props.make_solid(kz)
		kz.visible = false
	MU.direkler(self, [[Vector3(-2.2, -1.3, SHORE_Z + 1.8), Vector3(-2.22, 1.72, SHORE_Z + 1.8), 0.17], [Vector3(2.2, -1.3, SHORE_Z + 1.8), Vector3(2.17, 1.66, SHORE_Z + 1.82), 0.17]], Color("5a3e26"), 180)
	# İskele başının iki yanında korkuluk: kıyıdaki sınırla köprünün korkuluğu arası açıktı, yandan suya düşülüyordu
	for sx: float in [-1.0, 1.0]:
		Props.solid(self, Vector3(0.1, 0.9, 1.9), Vector3(sx * 2.45, DECK_Y + 0.45, SHORE_Z + 1.05), Color("6a4a2c")).get_child(0).visible = false
		DON.korkuluk(self, Vector3(sx * 2.45, DECK_Y, SHORE_Z + 1.05), 1.9, 0.9, 5 + int(sx))      # düz levhaydı: dikme, sırık, halat
	# Kıyıdan iskele başına kalas rampa (0.4 m'lik basamak yürünerek çıkılsın)
	Props.set_pattern(Props.ramp(self, Vector3(0, GROUND_Y, SHORE_Z - 2.8), Vector3(0, DECK_Y, SHORE_Z - 1.0), 4.6, Color.WHITE), Color("8a6440"), "wood")
	# Bölümler (her biri: iki fıçı, iki halat bağı, kalaslar); yapıldıkça görünür
	for i in UZUN:
		var s := Node3D.new()
		s.position = Vector3(0, 0, SHORE_Z + 2.0 + SEC_LEN * (i + 0.5))
		add_child(s)
		var barrels := Node3D.new()
		barrels.name = "Barrels"
		barrels.visible = false
		s.add_child(barrels)
		for sx: float in [-1.3, 1.3]:
			DON.fici_yatik(barrels, Vector3(sx, 0.15, 0), 0.57, 2.2)      # çemberli gerçek fıçı (on iki kenarlı silindirdi)
		var rope := Node3D.new()
		rope.name = "Rope"
		rope.visible = false
		s.add_child(rope)
		# İki bağ (her düğümde biri): fıçıların üstünden geçen kenevir halat ve fıçılara dolanan sargılar
		rope.visible = true
		for zz: float in [-0.6, 0.6]:
			var lash := Node3D.new()
			lash.position = Vector3(0, 0, zz)
			lash.visible = false
			rope.add_child(lash)
			DON.kopru_bagi(lash)      # üç tur sargı, çift gergi, ortada boğma (düz çubuk, halka ve top düğümdü)
		var deck := Node3D.new()
		deck.name = "Deck"
		deck.visible = false
		s.add_child(deck)
		DON.kopru_doseme(deck, DECK_Y + 0.005, SEC_LEN, i)
		var body := Props.solid(s, Vector3(4.2, 0.3, SEC_LEN), Vector3(0, DECK_Y - 0.15, 0), Color.WHITE)
		body.name = "Solid"
		body.get_child(0).visible = false
		body.set_meta("ground", true)
		body.process_mode = Node.PROCESS_MODE_DISABLED
		for sx: float in [-2.15, 2.15]:
			var rail := Props.solid(s, Vector3(0.1, 0.9, SEC_LEN), Vector3(sx, DECK_Y + 0.45, 0), Color("6a4a2c"))
			rail.name = "Rail"
			rail.get_child(0).visible = false
			DON.korkuluk(rail, Vector3(0, -0.45, 0), SEC_LEN, 0.9, i * 2 + int(sx > 0.0))
			rail.visible = false
			rail.process_mode = Node.PROCESS_MODE_DISABLED
		sections.append(s)
	_sal_kur()
	# Malzeme yığınları: bölüm başına taşınır (işçiler getirir). Fıçılar ayrı düğümlerdir (_ekip_kur): iş için ikisi gelir,
	# biri oyuncunun, öteki işçinin elinde suya gider; yığın bölüm bitince boştur
	_pile_barrel = Node3D.new()
	add_child(_pile_barrel)
	if not _canli():
		for z: float in [0.55, -0.55]:
			DON.fici_yatik(_pile_barrel, Vector3(0, FR, z), FR, FB, Color("7a5634"), Vector3(0, 0, 90))
	Props.interactable(_pile_barrel, "barrels", Vector3(1.8, 1.8, 2.4), Vector3(0, 0.8, 0))
	_pile_plank = Node3D.new()
	add_child(_pile_plank)
	for i in 6:      # altı kat: her bölümün kalası bir kat eksiltir (yığın hiç azalmıyordu)
		var ky: Array = []
		for m in 2:
			ky.append([Vector3(2.2 - 0.12 * ((i * 3 + m) % 3), 0.075, 0.24), Vector3(-0.13 + m * 0.26, 0.09 + i * 0.105, 0.05 * sin(i * 2.7 + m)), Color("9a7248").darkened(0.07 * ((i + m * 2) % 4)), Vector3(0, 90.0 + 2.5 * sin(i * 1.9 + m), 0)])
		var kat := Node3D.new()
		_pile_plank.add_child(kat)
		MU.kalaslar(kat, ky)
		_kat.append(kat)
	var kizak: Array = []
	for z: float in [-0.7, 0.7]:
		kizak.append([Vector3(0.56, 0.05, 0.08), Vector3(0, 0.025, z), Color("5a4028")])
	MU.kalaslar(_pile_plank, kizak)
	Props.interactable(_pile_plank, "planks", Vector3(1.0, 1.2, 2.4), Vector3(0, 0.5, 0))
	# Yığınlar ve top katıdır (içlerinden yürünüyordu); yığınlar köprü ucuna taşınırken birlikte gider
	for spec: Array in [[_pile_plank, Vector3(0.5, 0.8, 2.2), Vector3(0, 0.4, 0)]]:      # fıçıların katısı kendi üstünde (_fici_yap)
		var pb := Props.solid(spec[0], spec[1], spec[2], Color.WHITE)
		pb.get_child(0).visible = false
		pb.set_meta("no_climb", true)
	_lash_point = Node3D.new()
	add_child(_lash_point)
	Props.interactable(_lash_point, "lash", Vector3(3.6, 1.6, 2.0), Vector3(0, 0.6, 0))
	_move_piles()
	usta = Person.new({"coat": Color("6a5a3a"), "pants": Color("3a3028"), "hat": "turban", "beard": true, "mustache": true,
		"hair": Color("5a5a5a"), "apron": Color("8a7050"), "skin": Color("d9a07a")})
	usta.set_meta("spk", "SPK_USTA")
	add_child(usta)
	usta.look_target = player
	_move_piles()          # usta yerine (iskele başının üstü); yoksa ilk bölüme kadar dünya merkezinde, tahtaya gömülü kalırdı
	_ekip_kur()
	_sur_topcusu()
	if GameState.flags.get("guards_like_tolga", false):
		hasan = Soldier.new(Color("b3262d"), "stand", "bork")
		hasan.set_meta("spk", "SPK_HASAN")
		add_child(hasan)
		huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
		huseyin.set_meta("spk", "SPK_HUSEYIN")
		add_child(huseyin)
		_move_piles()
	# Top (bitişte köprüye çekilir)
	cannon = Node3D.new()
	cannon.position = Vector3(6.0, GROUND_Y, SHORE_Z - 4.0)
	add_child(cannon)
	EsyaModel.bombard(cannon, Vector3(0, 0, 0.15), 0.0, 1.08)
	var cb := Props.solid(cannon, Vector3(1.5, 1.25, 3.4), Vector3(0, 0.62, 0.1), Color.WHITE)
	cb.get_child(0).visible = false
	cb.set_meta("no_climb", true)
	# Kundağın kuyruğunda itme sırığı (yayma P2): işçilerin elleri buna dayanır (havaya itiyorlardı)
	MU.direkler(cannon, [[Vector3(-1.1, 0.98, -1.95), Vector3(1.1, 0.98, -1.95), 0.05]], Color("6a4a2c"), 181)
	MU.kalaslar(cannon, [[Vector3(0.6, 0.12, 0.1), Vector3(-0.45, 0.92, -1.68), Color("5a3e26"), Basis(Vector3.RIGHT, deg_to_rad(-40.0)) * Basis(Vector3.UP, PI * 0.5)],
		[Vector3(0.6, 0.12, 0.1), Vector3(0.45, 0.92, -1.68), Color("5a3e26"), Basis(Vector3.RIGHT, deg_to_rad(-40.0)) * Basis(Vector3.UP, PI * 0.5)]])
	_build_shore()
	_gauge = Control.new()
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge.visible = false
	_gauge.add_to_group("is_olcer")      # açıkken E düğümündür: açılış sözleri sürerken bağ atılmıyor, söz kesiliyordu (tus_sahibi.gd)
	_gauge.draw.connect(_draw_gauge)
	hud.add_child(_gauge)
	load("res://scripts/acikdunya/halic_yolu.gd").gerekirse(self, player, "horn_bridge")      # 17o→18 kıyı yolunun köprü ucu; tabloda satırı yoksa kurulmaz


## Çalışma alanının ortası (ikinci tur): bomboş çakıldı. Köprü yolu (|x| < 4) ve topun yolu açık kalır; iki yanda ters
## çevrilip kalafatlanan kayık, çember çakılan fıçı, yemek ocağı ve başında oturanlar, palamar kangalları, tomruk, balya,
## yüklenen kağnı, çadır önünde mızraklık, zırh, çamaşır, su fıçısı; arada fıçı ve kalas taşıyan iki kişi gidip gelir.
func _is_alani(fici: Array, kalas: Array) -> void:
	var G := GROUND_Y
	var d := Dressing.new(1820)
	var kisi: Array = []
	var flat := func(_x: float, _z: float) -> float: return GROUND_Y
	var yer := func(p: Vector3, bak: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP, atan2(bak.x, bak.z)), p)
	var alet := func(p: Vector3, bak: Vector3, tur: String, durus: String, kaftan: Color) -> void:
		kisi.append([yer.call(p, bak), {"side": "O", "coat": kaftan, "hat": "turban", "arm": "tool:" + tur, "pose": durus}])
	# Kayık onarımı: iki sehpanın üstünde ters kayık; biri katran sürer, biri kalafat tokmaklar
	var kp := Vector3(-12.4, G, -16.4)
	var kb := Basis(Vector3.UP, 0.95)
	var kayik := DON.kayik(self, kp + Vector3(0, 1.36, 0), 0.95, 1.0, Color("6a4c30"), Color("7a5a34"), {"esya": false, "kurek": false, "tohum": 4})
	kayik.rotation.z = PI
	var ayak: Array = []
	for z: float in [-1.1, 1.2]:
		kalas.append([Transform3D(kb, kp), Vector3(1.9, 0.09, 0.11), Vector3(0, 0.61, z), Color("6a4c30")])
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-0.3, 0.3]:
				ayak.append([kp + kb * Vector3(sx * 0.86, -0.08, z + sz), kp + kb * Vector3(sx * 0.7, 0.6, z), 0.04])
	d.at(kp, 0.95).solid(Vector3(1.7, 1.5, 4.4), Vector3(0, 0.75, 0))
	alet.call(kp + kb * Vector3(1.2, 0, 0.5), kb * Vector3(-1, 0, 0), "hammer", "hammer", Color("8a6a4a"))      # fırçalı duruşta el boş kalıyordu
	alet.call(kp + kb * Vector3(-1.36, 0, -0.5), kb * Vector3(1, 0, 0), "hammer", "hammer", Color("6a4a3a"))
	# Kalafat demirleri tekneye çakılı, zift kabı ve üstüpü tomarı sehpanın dibinde
	var demir: Array = []
	for z: float in [0.12, 0.34, -0.7]:
		demir.append([kp + kb * Vector3(0.6 if z > 0.0 else -0.6, 1.04, z), kp + kb * Vector3(0.84 if z > 0.0 else -0.84, 1.12, z + 0.03), 0.014])
	MU.direkler(self, demir, Color("4a4644"), 1833)
	DON.kangal(self, kp + kb * Vector3(-1.5, 0, 0.5), 0.15, 3, 0.026, Color("a08a60"), 1.0)
	Stage._st_bucket(self, kp + kb * Vector3(-1.35, 0, -1.25), Color("1a1612"))
	Stage._st_bucket(self, kp + kb * Vector3(1.3, 0, -0.35), Color("1a1612"))
	DON.Gemi.kurekler(self, [[kp + kb * Vector3(-2.5, 0.05, -1.7), kp + kb * Vector3(-2.35, 0.05, 1.6)], [kp + kb * Vector3(-2.7, 0.05, -1.5), kp + kb * Vector3(-2.75, 0.05, 1.8)]], 0.03, Color("9a7a50"))
	# Çemberi çakılan fıçı: iki takozun üstünde yatık, iki yanında tokmaklı iki fıçıcı; yanında bitmişler
	var fp := Vector3(-7.6, G, -11.4)
	var fb := Basis(Vector3.UP, 0.35)
	fici.append(Transform3D(fb * Basis(Vector3.RIGHT, PI * 0.5), fp + Vector3(0, 0.47, 0)))
	for z: float in [-0.36, 0.36]:
		kalas.append([Transform3D(fb, fp), Vector3(1.0, 0.09, 0.12), Vector3(0, 0.03, z), Color("5a4028")])
	alet.call(fp + fb * Vector3(0.92, 0, 0.2), fb * Vector3(-1, 0, 0), "hammer", "hammer", Color("8a6a4a"))      # tokmağın başı kütük kadardı
	alet.call(fp + fb * Vector3(-0.92, 0, -0.25), fb * Vector3(1, 0, 0), "hammer", "hammer", Color("6a4a3a"))
	d.at(fp, 0.35).solid(Vector3(0.9, 0.9, 1.3), Vector3(0, 0.45, 0))
	for i in 3:
		var q := fp + fb * Vector3(-0.6 + i * 0.88, 0, -1.9 - 0.25 * (i % 2))
		if i == 1:      # ortadakinin kapağı daha takılmadı: içi ziftlenmiş, kapağı yanına dayalı
			var af := MeshInstance3D.new()
			af.mesh = DON.fici_ince(2, 0.41, 1.2, Horn.WOOD)
			af.material_override = Props.fici_mat()
			af.transform = Transform3D(Basis(Vector3.UP, 0.7), q + Vector3(0, 0.6, 0))
			add_child(af)
		else:
			fici.append(Transform3D(Basis(Vector3.UP, i * 2.0), q + Vector3(0, 0.6, 0)))
		d.at(q).solid(Vector3(0.75, 1.2, 0.75), Vector3(0, 0.6, 0))
	# Katran kazanını karıştıran
	alet.call(Vector3(-15.0, G, -22.95), Vector3(0, 0, 1), "ladle", "stir", Color("8a6a4a"))
	# Yemek ocağı, başında oturan dört kişi ve anlatan biri; odunu yanında
	var at := Vector3(-19.4, G, -14.0)
	d.at(at, 0.0).hearth(Vector3.ZERO)
	var halka: Array = []
	for a: float in [0.35, 1.5, 2.55, 3.7, 4.75]:
		var y := Vector3(sin(a), 0, cos(a))
		halka.append([yer.call(at + y * (1.75 + 0.12 * sin(a * 5.0)), -y)])
	kisi.append_array(Scenery.ates_halkasi(halka))
	d.at(at + Vector3(0.6, 0, -3.3), 0.5).firewood(Vector3.ZERO)
	# Palamar kangalları (köprüyü bağlayan kalın halat)
	for s: Array in [[Vector3(-9.6, G, -8.6), 0.58, 5, 0.055], [Vector3(-8.0, G, -7.6), 0.46, 3, 0.05], [Vector3(7.7, G, -14.0), 0.6, 6, 0.055], [Vector3(9.4, G, -14.9), 0.48, 4, 0.05], [Vector3(-5.6, G, -15.0), 0.54, 4, 0.05]]:
		DON.kangal(self, s[0], s[1], s[2], s[3], Color("b89a6a").darkened(0.05 * (int(absf((s[0] as Vector3).x)) % 3)), (s[0] as Vector3).x)
		d.at(s[0]).solid(Vector3(float(s[1]) * 1.7, 0.09 * float(s[2]), float(s[1]) * 1.7), Vector3(0, 0.045 * float(s[2]), 0))
	# Kampın ortası boştu: çadırların önünde ikinci ocak, başında oturanlar
	var oo := Vector3(1.6, G, -25.6)
	d.at(oo, 0.6).hearth(Vector3.ZERO)
	var halka2: Array = []
	for a: float in [0.1, 1.2, 2.5, 3.6, 5.2]:
		var y := Vector3(sin(a), 0, cos(a))
		halka2.append([yer.call(oo + y * (1.7 + 0.12 * sin(a * 3.0)), -y)])
	kisi.append_array(Scenery.ates_halkasi(halka2))
	# Yüklenen kağnı; yanında iki fıçı ve konuşan üç kişi
	var ka := Vector3(-6.2, G, -23.4)
	if d.at(ka, 0.5).gmodel("kagni2", Vector3.ZERO, 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.9})):
		d.solid(Vector3(1.7, 1.2, 2.8), Vector3(0, 0.6, 0))
	for i in 2:
		var q := ka + Vector3(2.1 + 0.2 * i, 0, 0.9 - i * 0.9)
		fici.append(Transform3D(Basis(Vector3.UP, i + 0.4), q + Vector3(0, 0.6, 0)))
		d.at(q).solid(Vector3(0.75, 1.2, 0.75), Vector3(0, 0.6, 0))
	var uc := Vector3(-6.6, G, -19.6)
	for k: Array in [[Vector3(-0.75, 0, 0.1), Scenery._H_ESNAF, "sohbet_iki_el"], [Vector3(0.7, 0, 0.35), Scenery._H_KIRMIZI, "sohbet_dinle"], [Vector3(0.15, 0, -0.8), Scenery._H_MAVI, "sohbet_gul"]]:
		var sp: Dictionary = (k[1] as Dictionary).duplicate()
		sp["pose"] = k[2]
		kisi.append([yer.call(uc + (k[0] as Vector3), -(k[0] as Vector3)), sp])
	# Sağ yan: tomruk istifi (baltacının önü), balyalar, çuvallar, küçük kalas istifi
	var tp := Vector3(9.0, G, -25.0)
	var tb := Basis(Vector3.UP, 1.25)
	var tomruk: Array = []
	for r in 3:
		for k in 4 - r:
			var c := tp + tb * Vector3((k - (3 - r) * 0.5) * 0.4, 0.18 + r * 0.33, 0.12 * sin(k * 2.0 + r))
			tomruk.append([c - tb * Vector3(0, 0, 2.3), c + tb * Vector3(0, 0, 2.3), 0.2])
	MU.direkler(self, tomruk, Color("7c6448"), 1821)
	d.at(tp, 1.25).solid(Vector3(1.6, 1.0, 4.6), Vector3(0, 0.5, 0))
	DON.balya_yigini(self, Vector3(9.4, G, -19.4), 3, 2, 2, Color("dcc79c"))
	d.at(Vector3(9.4, G, -19.4)).solid(Vector3(3.0, 1.0, 1.2), Vector3(0, 0.5, 0))
	d.at(Vector3(11.9, G, -18.7), 0.4).sacks(Vector3.ZERO)
	var kk := Transform3D(Basis(Vector3.UP, 1.3), Vector3(8.0, G, -10.4))
	for i in 9:
		kalas.append([kk, Vector3(2.7 - 0.12 * ((i * 5) % 4), 0.07, 0.235), Vector3((i % 3) * 0.255 - 0.25, 0.09 + (i / 3) * 0.085, 0.06 * sin(i * 2.1)), Color("a27a50").darkened(((i * 3) % 5) * 0.05), Vector3(0, 90, 0)])
	d.at(kk.origin, 1.3).solid(Vector3(0.8, 0.32, 2.6), Vector3(0, 0.16, 0))
	# Fıçı yolu: istiften ve fıçıcılardan rampaya döşenmiş iki sıra kalas (fıçı çakılda değil bunun üstünde yuvarlanır;
	# yere gömülü, çarpışmasız), yolda takozlanmış bir fıçı
	for y: Array in [[Vector3(-6.2, G, -9.6), Vector3(-0.9, G, -3.0)], [Vector3(6.4, G, -12.6), Vector3(1.3, G, -3.0)]]:
		var a: Vector3 = y[0]
		var b: Vector3 = y[1]
		var yo := (b - a).normalized()
		var yf := Transform3D(Basis(Vector3.UP, atan2(yo.x, yo.z)), a)
		var L := a.distance_to(b)
		for sx: float in [-0.36, 0.36]:
			var s := 0.0
			var n := 0
			while s < L - 0.6:
				var w := minf(2.3 + 0.5 * sin(n * 2.7 + sx * 9.0), L - s)
				kalas.append([yf, Vector3(w - 0.04, 0.05, 0.27), Vector3(sx + 0.03 * sin(n * 3.1 + sx * 5.0), 0.012, s + w * 0.5), Color("8a6a46").darkened(0.06 * ((n * 3 + int(sx > 0.0)) % 4)), Vector3(0, 90.0 + 1.6 * sin(n * 4.0 + sx * 7.0), 0)])
				s += w
				n += 1
	var tf := Transform3D(Basis(Vector3.UP, atan2(5.3, 6.6)), Vector3(-6.2, G, -9.6).lerp(Vector3(-0.9, G, -3.0), 0.3))
	fici.append(tf * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.44, 0)))
	for sz: float in [-0.36, 0.36]:
		kalas.append([tf, Vector3(0.5, 0.1, 0.12), Vector3(0, 0.07, sz), Color("5a4028")])
	d.at(tf.origin, atan2(5.3, 6.6)).solid(Vector3(1.2, 0.86, 0.84), Vector3(0, 0.43, 0))
	# Köprü fıçılarının çapaları: üçü yan yana, birine halatını bağlayan işçi (akıntı köprüyü sürüklemesin)
	var ca: RefCounted = DON.Gemi.Ag.new()
	for i in 3:
		DON.capa(ca, Transform3D(Basis(Vector3.UP, 0.5 + 0.12 * sin(i * 2.0)), Vector3(4.6 + i * 1.62, G - 0.035, -16.9 + i * 0.45)), 1.0 - 0.06 * i)
	DON.Gemi._koy(self, ca, DON.Gemi._iki_yuz(), "Capalar")
	d.at(Vector3(6.22, G, -16.45), -0.27).solid(Vector3(4.4, 0.3, 1.5), Vector3(0, 0.15, 0))
	Stage.station(self, "coil_rope", Vector3(4.6, G, -18.9), Vector3(-0.1, 0, 1), {"ground": flat, "coat": Color("7a5a3a"), "hat": "turban", "person": false})
	Stage.rope(self, Vector3(4.24, G + 0.15, -17.72), Vector3(4.66, G + 0.05, -18.4), 0.05, 0.022)
	# Çadırların önü: mızraklık, zırh askısı, çamaşır ipi, su fıçısı ve başında içen
	d.at(Vector3(-9.4, G, -29.4), 0.15).spear_rack(Vector3.ZERO)
	d.at(Vector3(-6.9, G, -29.2), -0.2).armor_stand(Vector3.ZERO)
	ayak.append([Vector3(0.9, G - 0.2, -30.4), Vector3(0.86, G + 2.15, -30.42), 0.05])
	ayak.append([Vector3(7.0, G - 0.2, -31.0), Vector3(7.05, G + 2.15, -30.98), 0.05])
	d.at(Vector3.ZERO).laundry(Vector3(0.9, G + 2.05, -30.4), Vector3(7.0, G + 2.05, -31.0))
	MU.direkler(self, ayak, Color("6a4c30"), 1822)
	MU.su_ficisi(self, Vector3(9.8, G, -28.9))
	Stage.station(self, "drink", Vector3(8.8, G, -28.4), Vector3(0.4, 0, 1), {"ground": flat, "coat": Color("2f5fa8"), "hat": "bork"})
	d.build(self)
	Crowd.place(self, kisi, true, true)
	# Zemin: talaş, saman, kül, kenarlarda ot tutamı
	Nature.ground_detail(self, Rect2(-16.0, -19.0, 11.0, 9.5), "chips", 0.45, 1823, flat)
	Nature.ground_detail(self, Rect2(4.2, -28.0, 9.0, 9.0), "chips", 0.6, 1824, flat)
	Nature.ground_detail(self, Rect2(7.0, -22.0, 7.0, 5.0), "straw", 0.7, 1825, flat)
	Nature.ground_detail(self, Rect2(-7.0, -21.0, 14.0, 17.0), "chips", 0.16, 1829, flat)
	Nature.ground_detail(self, Rect2(-7.0, -21.0, 14.0, 17.0), "straw", 0.1, 1830, flat)
	Nature.ground_detail(self, Rect2(-22.0, -28.0, 44.0, 23.0), "cobble_weed", 0.22, 1831, flat, func(x: float, z: float) -> bool: return absf(x) > 3.0 or z < -12.0)
	Nature.ground_detail(self, Rect2(-20.6, -15.2, 2.4, 2.4), "ash", 1.6, 1826, flat)
	Nature.ground_detail(self, Rect2(-24.0, -36.0, 48.0, 6.0), "grass", 0.8, 1827, flat)
	for sx: float in [-1.0, 1.0]:
		Nature.ground_detail(self, Rect2(sx * 24.6 - 1.4, -30.0, 2.8, 28.0), "grass", 1.1, 1828 + int(sx), flat)
	_zemin_izleri(flat)
	# Gidip gelenler: istiften kıyıya fıçı, dülgere kalas
	for s: Array in [["barrel", Vector3(-20.8, G, -10.4), Vector3(-9.8, G, -6.6), Color("8a6a4a")], ["plank", Vector3(20.6, G, -13.2), Vector3(9.4, G, -12.2), Color("7a5a3a")], ["sack", Vector3(-3.6, G, -22.2), Vector3(-2.6, G, -7.4), Color("6a4a3a")]]:
		var p: Person = Stage._st_person(self, s[3], "turban", s[1])
		p.carry(s[0])
		_tasi(p, s[1], s[2])


## Zemin (üçüncü tur): bütün alan tek renk çakıldı. Aşınma maskesine ayakla sıkışmış yollar, araba yolunda çamur, ıslak
## yamalar, ocak dibinde is, istif ve çadır diplerinde kararma boyanır; üstüne teker izi, su birikintisi, kırık tahta, ot öbeği
func _zemin_izleri(flat: Callable) -> void:
	var Z: GDScript = load("res://scripts/level/zemin.gd")
	var yollar: Array = [      # [noktalar, en, kanal, güç]
		[[Vector2(-12, -34), Vector2(-9.5, -26), Vector2(-3.6, -18), Vector2(-2.4, -10), Vector2(-0.4, -3)], 2.4, Z.YOL, 1.0],
		[[Vector2(12, -33), Vector2(11.5, -27.6), Vector2(3.2, -21), Vector2(2.0, -11), Vector2(0.6, -3)], 2.2, Z.YOL, 1.0],
		[[Vector2(-23, -10.9), Vector2(-15.5, -8.4), Vector2(-9, -6.2), Vector2(-1.5, -4.2)], 1.8, Z.YOL, 0.95],
		[[Vector2(23, -11.5), Vector2(16, -12.9), Vector2(9.4, -12.2), Vector2(4.5, -7.8), Vector2(1, -4)], 1.8, Z.YOL, 0.95],
		[[Vector2(-23, -4.6), Vector2(-12, -4.0), Vector2(-3, -3.6)], 1.5, Z.YOL, 0.8],
		[[Vector2(-21, -21.2), Vector2(-14.5, -19.4), Vector2(-8.5, -20.6), Vector2(-3.8, -18.5)], 1.6, Z.YOL, 0.85],
		[[Vector2(-6.4, -26.5), Vector2(-4.7, -21), Vector2(-3.4, -14), Vector2(-1.9, -8), Vector2(-0.8, -3.6)], 1.5, Z.CAMUR, 0.62],
		[[Vector2(22.5, -21.3), Vector2(14.5, -13.4), Vector2(8.6, -8.4), Vector2(3.4, -5.4)], 1.4, Z.CAMUR, 0.6]]
	var ns := FastNoiseLite.new()
	ns.seed = 1840
	ns.frequency = 0.17
	var rn := RandomNumberGenerator.new()
	rn.seed = 1841
	var yolda := func(x: float, z: float, pay: float) -> bool:
		var q := Vector2(x, z)
		for y: Array in yollar:
			for i in (y[0] as Array).size() - 1:
				if Geometry2D.get_closest_point_to_segment(q, y[0][i], y[0][i + 1]).distance_to(q) < float(y[1]) * 0.5 + pay:
					return true
		return false
	var a: Dictionary = Z._sahne
	if not a.is_empty():
		for y: Array in yollar:
			Z.asinma_yol(a, PackedVector2Array(y[0]), y[1], y[2], y[3])
		# Islak yamalar: su fıçısı, katran kazanı ve kayık altı, kıyıya yakın sızıntı, yolun çukurları
		for c: Array in [[9.8, -28.4, 1.9], [-12.4, -16.0, 1.7], [-13.6, -21.4, 1.5], [-5.2, -13.0, 1.6], [3.1, -14.6, 1.9], [4.4, -9.2, 1.3], [-17.6, -6.4, 2.0], [12.6, -5.2, 2.2],
				[18.2, -3.4, 2.4], [-11.2, -3.2, 1.8], [-20.5, -2.6, 2.2], [8.4, -2.6, 1.6], [-2.6, -22.8, 1.5], [14.2, -25.4, 1.6]]:
			Z.asinma_daire(a, Vector2(c[0], c[1]), c[2], Z.CAMUR, 0.95)
			Z.asinma_daire(a, Vector2(c[0] + c[2] * 0.8, c[1] + 0.5), float(c[2]) * 0.6, Z.CAMUR, 0.8)
		for c: Array in [[-19.4, -14.0, 1.7], [-15.0, -22.0, 1.5], [1.6, -25.6, 1.6], [-19.5, -28.3, 1.4], [18.8, -20.2, 1.3]]:      # yanan ve sönmüş ocaklar
			Z.asinma_daire(a, Vector2(c[0], c[1]), c[2], Z.IS, 1.0)
		for c: Array in [[13, -9, 2.3], [16.5, -16, 2.3], [9, -25, 2.6], [9.4, -19.4, 1.9], [8, -10.4, 1.5], [-14, -11.6, 1.9], [-6.2, -23.4, 1.9], [15.4, -22.8, 1.6]]:
			Z.asinma_daire(a, Vector2(c[0], c[1]), c[2], Z.TEMAS, 0.75)
		Z.asinma_uygula(a)
	Nature.trail(self, [Vector3(-6.0, 0, -25.5), Vector3(-4.6, 0, -20.5), Vector3(-3.4, 0, -14.0), Vector3(-2.2, 0, -8.6), Vector3(-1.0, 0, -4.2)], "wheel_ruts", flat, 1.2, 31)
	Nature.trail(self, [Vector3(21.5, 0, -20.8), Vector3(14.6, 0, -13.6), Vector3(9.0, 0, -8.5), Vector3(4.4, 0, -5.8)], "wheel_ruts", flat, 1.2, 32)
	# Teker çukurlarında ve ıslak yamalarda sığ su
	var su: Array = []
	for c: Array in [[-4.95, -21.2, 0.5], [-3.0, -13.2, 0.42], [3.3, -14.7, 0.75], [10.4, -10.3, 0.5], [12.8, -5.0, 0.85], [-17.4, -6.2, 0.8], [9.3, -27.9, 0.6], [18.4, -3.3, 0.9], [-11.0, -3.0, 0.65]]:
		su.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(float(c[2]) * 1.35, 1.0, c[2])), Vector3(c[0], GROUND_Y + 0.016, c[1])))
	var wm := StandardMaterial3D.new()
	wm.vertex_color_use_as_albedo = true
	wm.roughness = 0.08
	wm.metallic_specular = 0.9
	wm.metallic = 0.25
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED      # ağın üçgenleri alta bakıyor (zemin.gd): su hiç görünmüyordu
	var bi := Scenery.scatter(self, Z._ag("birikinti"), su, [], wm)
	bi.name = "Birikinti"
	bi.set_meta("no_walk", true)
	# Kırık tahta, yonga: dülgerlerin ve istiflerin çevresinde
	var kirik: Array = []
	for i in 46:
		var m: Array = [[13.6, -20.6, 3.2], [15.0, -11.6, 3.0], [-12.0, -13.4, 3.2], [-7.6, -13.2, 2.6], [7.4, -22.6, 2.8], [6.2, -9.6, 2.4], [-20.8, -18.0, 2.6]][i % 7]
		var w := rn.randf() * TAU
		var o := Vector3(float(m[0]) + cos(w) * float(m[2]) * sqrt(rn.randf()), GROUND_Y + 0.012, float(m[1]) + sin(w) * float(m[2]) * sqrt(rn.randf()))
		kirik.append([Vector3(rn.randf_range(0.18, 0.95), 0.028, rn.randf_range(0.05, 0.19)), o, Color("a07a50").lerp(Color("6e5a44"), rn.randf()), Basis.from_euler(Vector3(rn.randf_range(-0.05, 0.05), rn.randf() * TAU, rn.randf_range(-0.04, 0.04)))])
	MU.kalaslar(self, kirik)
	for c: Array in [[12.8, -20.8], [15.2, -10.2], [-12.4, -10.2], [5.9, -22.4], [-11.6, -15.6], [15.4, -21.8]]:
		Nature.ground_detail(self, Rect2(float(c[0]) - 1.5, float(c[1]) - 1.5, 3.0, 3.0), "chips", 4.5, 1850 + int(c[0]), flat)
	for c: Array in [[9.4, -19.4, 2.4], [11.9, -18.4, 1.6], [-6.4, -23.2, 2.4], [-19.4, -10.8, 1.6]]:
		Nature.ground_detail(self, Rect2(float(c[0]) - float(c[2]), float(c[1]) - float(c[2]), float(c[2]) * 2.0, float(c[2]) * 2.0), "straw", 1.6, 1860 + int(c[0]), flat)
	# Ot: çiğnenmeyen yerde öbek öbek; taş: kenarlarda
	var otlu := func(x: float, z: float) -> bool: return ns.get_noise_2d(x, z) > 0.2 and not yolda.call(x, z, 0.5) and (absf(x) > 3.4 or z < -9.0)
	Nature.ground_detail(self, Rect2(-23.5, -33.0, 47.0, 31.0), "grass", 4.5, 1870, flat, otlu, 5000)
	Nature.ground_detail(self, Rect2(-23.5, -33.0, 47.0, 31.0), "cobble_weed", 3.0, 1871, flat, func(x: float, z: float) -> bool: return ns.get_noise_2d(x + 3.0, z) > 0.12 and not yolda.call(x, z, 0.2), 5000)
	Nature.ground_detail(self, Rect2(-23.5, -33.0, 47.0, 31.0), "stone", 0.35, 1872, flat, func(x: float, z: float) -> bool: return ns.get_noise_2d(x, z + 40.0) > 0.26 and not yolda.call(x, z, 0.6) and absf(x) > 5.0)


## Yükünü b'ye götürür, boş döner
func _tasi(p: Person, a: Vector3, b: Vector3) -> void:
	var duz := func(_x: float, _z: float) -> float: return GROUND_Y
	await get_tree().process_frame
	while is_instance_valid(p) and p.is_inside_tree():
		await Stage.walk_on_ground(p, b, duz, 1.35)
		await get_tree().create_timer(1.2, false).timeout
		if not is_instance_valid(p):
			return
		p._carried.visible = false
		p.set_activity("")
		await Stage.walk_on_ground(p, a, duz, 1.5)
		await get_tree().create_timer(1.6, false).timeout
		if not is_instance_valid(p):
			return
		p._carried.visible = true
		p.set_activity("carry")


## Kıyı (yayma P2): toprak şev suya keskin bir kenarla iniyordu, çalışma alanı tek renk düz topraktı. Şevin su
## yüzünde ıslak koyu bant, yosun ve köpük çizgisi (quay_band: dik kenar); şevin üstünde ıslak leke, kıyıya vurmuş
## yosun, çakıl; çalışma alanında çiğnenmiş çamur, ayak izi, talaş, köprü yolunda tekerlek izi. Hepsi çarpışmasız.
func _build_shore() -> void:
	var keep_path := func(x: float, z: float) -> bool: return absf(x) > 2.8 or z < SHORE_Z - 3.2
	# Şevin üstü (kıyı düzünden suya iner): su kenarına yakın ıslak bant, kıyıya vurmuş yosun, çakıl
	var bank := func(_x: float, z: float) -> float:
		return float(_kum_h.call(_x, z)) + 0.27 + 0.012
	var on_bank := func(x: float, z: float) -> bool: return absf(x) > 2.8 and z > SHORE_Z + 1.4
	Nature.ground_detail(self, Rect2(-58.0, SHORE_Z + 1.4, 116.0, 1.7), "wet", 0.8, 1813, bank, on_bank)
	Nature.ground_detail(self, Rect2(-58.0, SHORE_Z + 1.7, 116.0, 0.8), "wrack", 0.35, 1814, bank, on_bank)
	Nature.ground_detail(self, Rect2(-58.0, SHORE_Z + 1.4, 116.0, 1.7), "pebble", 0.8, 1815, bank, on_bank)
	# Kıyı zemini (y 0,3): şeve yakın çakıl ve ıslak lekeler, çalışma alanında çamur, iz, talaş
	var flat := func(_x: float, _z: float) -> float: return GROUND_Y
	var area := Rect2(-24.0, -30.0, 48.0, 29.6)
	Nature.ground_detail(self, area, "mud", 0.02, 1816, flat, keep_path)      # seyrek: koyu leke gibi okunmasın
	Nature.ground_detail(self, area, "footprint", 0.12, 1817, flat, keep_path)
	Nature.ground_detail(self, Rect2(8.0, -24.0, 12.0, 18.0), "chips", 0.6, 1818, flat)
	Nature.trail(self, [Vector3(6.0, 0, SHORE_Z - 4.0), Vector3(2.0, 0, SHORE_Z - 3.6), Vector3(0.0, 0, SHORE_Z - 3.2)], "wheel_ruts", flat)


## Yığınlar ve bağ noktası: köprünün ucuna taşınır. İlk yerleşimden sonra her bölümde yürüyerek/taşınarak gelirler
## (usta, ikizler ve yığınlar tek karede 3 m ileri sıçrıyordu).
var _piles_placed := false


func _glide(n: Node3D, to: Vector3) -> void:
	if not _piles_placed or Stage.fast():
		n.position = to
		return
	var tw := n.create_tween()
	if n is Person or n is Soldier:
		# Kişiler rampadan iskeleye yürür: her adımda ayak rampanın üstünde (düz çizgide rampaya gömülüyordu)
		var from := n.position
		tw.tween_method(func(t: float):
			var q := from.lerp(to, t)
			n.position = Vector3(q.x, _deck_y(q.z) if absf(q.x) < 2.3 else q.y, q.z), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE)
		return
	tw.tween_property(n, "position", to, 1.3).set_trans(Tween.TRANS_SINE)


func _move_piles() -> void:
	var head_z := SHORE_Z + 2.0 + SEC_LEN * (UZUN if _tam else built)
	if built >= SECTIONS and _canli():      # iş bitti: yeni malzeme gelmez, boş kızak kalır
		for c in _pile_plank.get_children():
			if c is CollisionObject3D:
				(c as CollisionObject3D).collision_layer = 0
		return
	# İlk bölümden önce de yığınlar iskele başının üstündedir (DECK_Y): tahtaya gömülmesinler
	if _canli() and _piles_placed:      # fıçıları işçiler yuvarlar (_isci), kalas kızağını biri iter (kendi kendine kayıyorlardı)
		_pile_barrel.position = Vector3(YIGIN_X, DECK_Y, head_z - 2.2)
		_kalas_it(Vector3(1.5, DECK_Y, head_z - 2.2))
	else:
		_glide(_pile_barrel, Vector3(YIGIN_X, DECK_Y, head_z - 2.2))
		_glide(_pile_plank, Vector3(1.5, DECK_Y, head_z - 2.2))
	_pile_barrel.visible = not _tam      # malzeme bitti
	_pile_plank.visible = not _tam
	if _tam:
		_pile_barrel.position.y = -30.0
		_pile_plank.position.y = -30.0
	if built < SECTIONS:
		_lash_point.position = sections[built].position + Vector3(0, 0, 0)
	if usta:
		# Köprünün ucunda, sağ köşede durur: iş orada, kalası oradan çakar. İkizler varken köşeler onlarındır: usta kızağı itenin
		# arkasında, korkulukta bekler, kalası çakmaya uca gelir (_usta_uca)
		var uz := head_z - (0.55 if hasan == null or built == 0 else 5.6)
		if hasan and built > 0 and _canli():
			_usta_git([Vector3(0.5, 0, uz), Vector3(1.6, 0, uz)], 2.0)
		else:
			_glide(usta, Vector3(1.55, _deck_y(uz), uz))
	if hasan and _tam:
		for tw: Soldier in [hasan, huseyin]:      # iskele başının yanında topu seyrederler
			tw.position = Vector3(1.85, DECK_Y, SHORE_Z + (3.0 if tw == hasan else 4.2))
			tw.look_target = cannon
	elif hasan and built > 0 and _canli():
		_ikiz_koseye(hasan, -1.8, head_z - 0.45)
		_ikiz_koseye(huseyin, 1.8, head_z - 0.45)
	elif hasan:
		# İkizler köprü başının öbür yanında, tahta yığınının kıyı tarafında (yolu kesmeden): fıçıyı onlar tutar
		var hz := head_z - 4.2
		# Köprü başı kıyıdayken (ilk bölüm) rampanın sağında, oyuncunun başladığı yerden uzakta; sonra iskelede
		var tx := 1.3 if hz > SHORE_Z - 1.0 else 2.7
		_glide(hasan, Vector3(tx, _deck_y(hz), hz))
		_glide(huseyin, Vector3(tx, _deck_y(hz - 1.1), hz - 1.1))
		for tw: Soldier in [hasan, huseyin]:
			tw.rotation.y = atan2(-0.4, 1.0)
	_piles_placed = true


## Kıyıda, rampada ya da iskelede bir noktanın zemin yüksekliği (rampanın genişliği dışında kıyı zemini).
func _on_ground(p: Vector3) -> Vector3:
	var y := _deck_y(p.z)
	if p.z < SHORE_Z - 1.0 and absf(p.x) > 2.3:
		y = GROUND_Y
	return Vector3(p.x, y, p.z)


## Top çekilirken işçiler topa bağlı yürür: her karede ayakları kendi altlarındaki zemine (rampa, kıyı) oturur.
func _ground_pushers(tw: Tween) -> void:
	while is_inside_tree() and tw.is_valid() and tw.is_running():
		for w in _pushers:
			if is_instance_valid(w):
				w.global_position = _on_ground(w.global_position)
		await get_tree().physics_frame


## Köprü başında (ya da kıyıdan iskeleye çıkan rampada) durulacak yükseklik.
func _deck_y(z: float) -> float:
	if z < SHORE_Z - 1.0:
		return lerpf(GROUND_Y, DECK_Y, clampf((z - (SHORE_Z - 2.8)) / 1.8, 0.0, 1.0))
	return DECK_Y


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	_captive = Siege.captive(18)
	var alt := tr("UI_CH18_SUB")
	if _captive and alt.get_slice_count(" · ") == 3:      # Haliç'e 28 Nisan gecesi düştü, hâlâ ıslak: kartta tarih yazmaz, yer yazar
		alt = alt.get_slice(" · ", 1) + " · " + alt.get_slice(" · ", 2)
	var card := [[tr("UI_CH18_TITLE"), 44, Color("f2e6c9")], [alt, 20, Color(1, 1, 1, 0.7)]]
	if _captive:
		card.append([tr("UI_CH18_CAPTIVE"), 18, Color("ff8a70")])
	await hud.card(card, 2.8)
	# Nihat bölüm başlığının altında konuşur: usta oyuncu serbest kalınca başlar ("Sıra şu" ikinci fıçıdan sonraya kalıyordu)
	var sfx := "_CAPTIVE" if _captive else ""
	await hud.say("SPK_NIHAT", "D18_N_01" + sfx)
	hud.clear_card()
	player.global_position = Vector3(0.8, GROUND_Y + 0.05, SHORE_Z - 3.5)
	player.face(Vector3(0, 1.0, 40.0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	if _captive:      # sudan yeni çıktı (usta: "Islaksın"): giysisi damlar, ayak izi ıslak
		Vfx.water_exit(player, func(_x: float, _z: float) -> float: return GROUND_Y, 8.0, player.camera)
	await hud.fade_to(0.0, 1.0)
	# Ustanın sözleri oyuncu serbestken söylenir (35-53 sn donuktu); iş sırasını anlattığı söz başlayınca fıçılar açılır
	var lines: Array = [["SPK_USTA", "D18_U_01" + sfx], ["SPK_TOLGA", "D18_T_01" + sfx], ["SPK_USTA", "D18_U_02" + sfx, _ise_basla]]
	player.face(usta.global_position + Vector3(0, 1.5, 0))      # usta konuşurken kadrajda (fıçılara bakılıyordu)
	if hasan:
		hasan.look_target = player      # sözleri ikinci bölümün başında (_ikiz_sozu): köprü yarılanınca söylüyorlardı
		huseyin.look_target = player
	Lore.scatter(self, "18")
	player.frozen = false
	phase = "build"
	step = "dinle"
	_update_objective()
	hud.say_chain(lines)
	if _canli():
		_ekip_basla()
	# İş durunca usta seslenir (köprünün ucunda bekleyen oyuncuya kimse bir şey demiyordu)
	IsDurumu.tak(self, {"ad": "kopru", "bitti": func() -> bool: return built >= SECTIONS, "iz": func() -> Array: return [built, step, lashes, _surukle < 0.9],
		"canli": func() -> bool: return not hud.chain_busy() and not player.frozen and not _swimming_back,
		"kademeler": [[20.0, func() -> void: IsDurumu.seslen([usta], player, "heave_shout", -8.0)]], "tekrar": 20.0})
	if GameState.autotest:
		while hud.chain_busy():      # test botu ışınlanır: konuşan görüşten çıkmasın
			await get_tree().process_frame
		_auto()
	while built < SECTIONS:
		await get_tree().process_frame
	await _finish_bridge()
	await _end_chapter()


## Usta iş sırasını anlatmaya başladı: ilk fıçı çifti açılır
func _ise_basla() -> void:
	if step == "dinle":
		step = "barrels"
		_update_objective()
		_istem_yenile()


## İkinci bölümün başı: ikizler gelip fıçıları tutmaya başlar. Söz bitince oyuncuyu izlemeyi bırakırlar
func _ikiz_sozu() -> void:
	hud.say_chain([["SPK_HASAN", "D18_HA_01" if GameState.flags.get("fez", true) else "D18_HA_01_NOFEZ"],
		["SPK_HUSEYIN", "D18_HU_01"], ["SPK_USTA", "D18_U_TWINS"]])
	while hud.chain_busy():
		await get_tree().process_frame
	if hasan:
		hasan.look_target = null
		huseyin.look_target = null


func _update_objective() -> void:
	if phase != "build":
		hud.set_objective("")
		return
	if built >= SECTIONS:
		hud.set_objective("")          # son bölüm döşendi ("bölüm 7/6" yazıyordu)
		return
	if step == "dinle":
		hud.set_objective(tr("UI_OBJ18_GIT"), usta, 1.9)
		return
	if step == "usta":      # sıra öğrenildi, kalası usta çakar (hedef hiçbir şey demeden fıçıya atlıyordu)
		hud.set_objective(tr("UI_OBJ18_USTA") % [built + 1, SECTIONS])
		return
	if step == "barrels" and not _fici_hazir():      # hedef, E çalışınca fıçıyı gösterir
		hud.set_objective(tr("UI_OBJ18_BEKLE") % [built + 1, SECTIONS])
		return
	if step == "lash" and lashes == 0 and not _yuzuyor():      # çift daha suya inmedi: bağlanacak bir şey yok
		hud.set_objective(tr("UI_OBJ18_BARRELS") % [built + 1, SECTIONS])
		return
	var k := "UI_OBJ18_" + step.to_upper()
	# İşaret düğümü izler: yığınlar yeni köprü ucuna taşınırken eski yerlerinde (3 m geride) kalıyordu
	var target: Node3D = {"barrels": _pile_barrel, "cek": _lash_point, "lash": _lash_point, "planks": _pile_plank}[step]
	var yazi := tr(k) if step == "cek" else tr(k) % [built + 1, SECTIONS]
	if _menzilde and step != "planks":      # son bölüm: gülleler yaklaşıyor
		yazi = tr("UI_OBJ18_SON")
	if step == "lash":
		yazi += " · %d/2" % lashes      # atılan bağ (ilk düğümden sonra yazı hiç değişmiyordu)
	hud.set_objective(yazi, target, 1.4)


## Bölümün fıçı çifti suya indi mi (yuvarlanan fıçı düşene dek bağlanacak bir şey yok)
func _yuzuyor() -> bool:
	return built < SECTIONS and not _dalga_gelecek and (sections[built].get_node("Barrels") as Node3D).visible


## Bakılan şey aynı kalırken adım değişti: istem yenilenir
func _istem_yenile() -> void:
	if not player.frozen:
		_on_focus(player.focus_id)


## Sol el işin yapıldığı yere uzanır, kısa bir süre sonra bırakır (fıçı, halat, kalas elsizdi)
func _hand_work(at: Vector3, secs := 0.7) -> void:
	player.reach_grab(at)
	get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else secs, false).timeout.connect(player.release_grab)


func _do_barrels() -> void:
	var s := sections[built]
	var b: Node3D = s.get_node("Barrels")
	var end := b.position
	# Fıçı oyuncunun iki elinin altında yuvarlanır: yığından alınır, iki elle köprü ucuna itilir, kenardan suya düşer
	# (yayma P2: yumruk havada kalıyor, fıçı kadrajda görünmüyordu). Çift suya düşünce bölümün fıçıları yüzer.
	if GameState.autotest and not GameState.pace:
		b.visible = true
		b.position = end
		Vfx.water_entry(self, s.global_position, 0.0, 1.5)
	else:
		_suda = 0
		if is_instance_valid(_yfici[0]):      # öndeki fıçı oyuncunun eline geçer, arkadakini işçi yuvarlar
			_yfici[0].queue_free()
		_yfici[0] = null
		_ikinci = built
		_roll_barrel(s, b, end)
	Audio.sfx("wood_creak", -8.0, 0.7)
	Audio.sfx("land_thud", -12.0, 0.6)
	step = "lash"
	lashes = 0
	if GameState.shots_dir == "":
		# Atışlar kamera fıçıdan kalktıktan sonra (namlu parlarken bakış yere eğikti)
		if built == 2:      # karşı kıyı köprüyü gördü: ilk gülle uzağa düşer, dalgası gelmez ("Sallanmıyor" sözü bundan sonra)
			_karsi_atis(-1.0, 16.0, false, 2.1, true)
		elif built == 4:      # ikincisi yaklaşır: dalgası fıçı çiftini hizadan koparır
			_dalga_gelecek = true
			_karsi_atis(-1.0, 6.0, true, 2.1)
		elif built == SECTIONS - 1:      # son bölüm: topçu menzili buluyor
			_menzilde = true
			_son_atislar()
	if built == 0:
		_suya_de()
	elif built < 2:      # iş öğrenildi: aynı buyruk altı kez söylenmesin
		hud.bark("SPK_USTA", "D18_U_BARRELS", 2.5)
	_update_objective()
	_istem_yenile()


## "Suya! İkisi yan yana! Şimdi bağla!": usta iş sırasını anlatıyorsa sözü bitince, iş hâlâ oradaysa
func _suya_de() -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	if built == 0 and step == "lash" and phase == "build":
		hud.bark("SPK_USTA", "D18_U_BARRELS", 2.5)


var _look_tw: Tween
var _roll_tws: Array[Tween] = []


## Yığından alınan fıçı oyuncunun önünde yere iner, iki el üstünde (hold_both) köprü ucuna doğru itilir, ellerden
## çıkınca yuvarlanmayı sürdürür, kenardan suya düşer (Vfx.water_entry); bölümün fıçı çifti sudan yüzeye çıkıp oturur.
## Oynanış aynı: adım hemen "lash"a geçer, oyuncu donmaz; düğüm fıçılar suya inince atılır (_yuzuyor).
func _roll_barrel(s: Node3D, b: Node3D, end: Vector3) -> void:
	var head_z := SHORE_Z + 2.0 + SEC_LEN * built
	# Fıçı oyuncunun önüne, köprü ucuna doğru iner; oyuncu o yöne döner (tur 2: kameranın baktığı yöne indiğinde ustanın
	# ya da yığının gövdesinin içine düşüyor, kamera fıçının dibinde kalıyordu)
	var fwd := Vector3(clampf(player.global_position.x, -1.3, 1.3), 0, head_z + 0.5) - player.global_position
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.3 else Vector3.BACK
	var yaw_to := atan2(-fwd.x, -fwd.z)
	var turn := create_tween()
	turn.tween_method(func(t: float): player.rotation.y = lerp_angle(player.rotation.y, yaw_to, t), 0.0, 1.0, 0.3)
	var r := FR
	var p0 := player.global_position + fwd * 1.2
	p0 = _on_ground(p0) + Vector3(0, r, 0)
	var edge := Vector3(clampf(p0.x, -0.5, 0.5), DECK_Y + r, head_z + 0.2)      # köşelerde usta ve ikizler durur
	if edge.z < p0.z + 0.5:
		edge.z = p0.z + 0.5
	var drop := Vector3(edge.x, 0.05, s.global_position.z - 0.4)
	var carrier := Node3D.new()
	carrier.name = "BarrelRoll"
	add_child(carrier)
	carrier.global_position = p0
	var dir := edge - p0
	dir.y = 0.0
	carrier.rotation.y = atan2(dir.x, dir.z)
	var spin := Node3D.new()
	carrier.add_child(spin)
	DON.fici_yatik(spin, Vector3.ZERO, FR, FB, Color("7a5634"), Vector3(0, 0, 90))
	# Yığından ellerin önüne iner, sonra iki el üstünde itilir
	carrier.global_position = p0 + Vector3(0, 0.5, 0) - fwd * 0.12
	player.hold_both(Vector3(-0.26, 0.4, -0.27), Vector3(0.26, 0.4, -0.27), carrier)
	# Bakış ellere iner (fıçı göz hizasının çok altında: ekranın dışında kalıyordu), itiş bitince geri kalkar
	var pitch0 := player.camera.rotation.x
	if _look_tw and _look_tw.is_valid():
		_look_tw.kill()
	var look := create_tween()
	_look_tw = look
	var asagi := minf(pitch0, -0.5)
	look.tween_property(player.camera, "rotation:x", asagi, 0.3).set_trans(Tween.TRANS_SINE)
	look.tween_interval(1.0)
	look.tween_callback(func():
		# Oyuncu bu arada başını kendisi oynattıysa ya da halata geçtiyse bakışına karışılmaz
		if _g >= 0.0 or player.frozen or absf(player.camera.rotation.x - asagi) > 0.02:
			return
		_look_tw = create_tween()
		_look_tw.tween_property(player.camera, "rotation:x", pitch0, 0.5).set_trans(Tween.TRANS_SINE))
	var tw := create_tween()
	_roll_tws.append(tw)
	tw.tween_property(carrier, "global_position", p0, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Audio.sfx("land_thud", -14.0, 0.8))
	var dist := p0.distance_to(edge)
	var push := minf(1.0, dist * 0.45)
	var roll_to := func(t: float, a: Vector3, bb: Vector3) -> void:
		var q := a.lerp(bb, t)
		q.y = maxf(q.y, _deck_y(q.z) + r) if absf(q.x) < 2.3 else q.y
		carrier.global_position = q
		spin.rotation.x = carrier.global_position.distance_to(p0) / r
	var mid := p0.lerp(edge, push / maxf(dist, 0.01))
	tw.tween_method(func(t: float): roll_to.call(t, p0, mid), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(player.release_both)
	tw.tween_method(func(t: float): roll_to.call(t, mid, edge), 0.0, 1.0, maxf(0.35, (dist - push) / 2.4))
	# Kenardan devrilip suya: kısa yay
	var spin0 := [0.0]
	tw.tween_callback(func(): spin0[0] = spin.rotation.x)
	tw.tween_method(func(t: float):
		var q := edge.lerp(drop, t)
		q.y = lerpf(edge.y, drop.y, t * t) + sin(t * PI) * 0.15
		carrier.global_position = q
		spin.rotation.x = spin0[0] + t * 1.6, 0.0, 1.0, 0.42)
	tw.tween_callback(func():
		carrier.queue_free()
		_fici_dustu(s, b, end, drop))


var _suda := 0      # bu bölümde suya düşen fıçı


## Bir fıçı suya düştü; ikincisi de düşünce çift yüzeye çıkar, yan yana döner ve bağlanmayı bekler
func _fici_dustu(s: Node3D, b: Node3D, end: Vector3, drop: Vector3) -> void:
	Vfx.water_entry(self, drop, 0.0, 1.5)
	_suda += 1
	if _suda < (2 if _canli() else 1) or b.visible or phase != "build":
		return
	b.visible = true
	b.position = end + Vector3(0, -0.7, 0)
	var up := create_tween()
	up.tween_property(b, "position", end + Vector3(0, 0.08, 0), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	up.tween_property(b, "position", end, 0.4).set_trans(Tween.TRANS_SINE)
	for f: Node3D in b.get_children():      # suya enine düştüler: suda uzunlamasına dönerler
		var y1 := f.rotation.y
		f.rotation.y = y1 + (0.9 if f.position.x < 0.0 else -0.9)
		create_tween().tween_property(f, "rotation:y", y1, 0.8).set_trans(Tween.TRANS_SINE)
	for sx: float in [-1.3, 1.3]:
		Vfx.water_ring(self, s.global_position + Vector3(sx, 0, 0), 0.0, 0.5, 1.8, 1.5, 0.4)
	if _canli():      # çekme halatı baştan fıçının üstünde, ucu köprüde (dalgadan sonra birden beliriyordu)
		_halat_koy()
		_halat_ciz(b, false)
		_ikiz_tut(b)
	if step == "lash":
		_update_objective()
	_istem_yenile()      # şimdi bağlanabilir


func _halat_koy() -> void:
	if not is_instance_valid(_cek_halat):
		_cek_halat = Stage.rope(self, Vector3.ZERO, Vector3(0, 0, 0.1), 0.05, 0.028)


func _halat_ciz(b: Node3D, asil: bool) -> void:
	if not is_instance_valid(_cek_halat):
		return
	var uc := b.to_global(Vector3(-_surukle_yan * 1.3, 0.74, -0.7))
	var el := player.camera.to_global(Vector3(0.0, -0.3, -0.5)) if asil else Vector3(0.0, DECK_Y + 0.05, SHORE_Z + 2.0 + SEC_LEN * built - 0.5)
	var pts := Stage.sag_points(el, uc, 0.03 if asil else 0.22, 8)
	if not asil:      # boşta: döşemenin kenarından suya sarkar
		pts = [el + Vector3(0.5, 0, -0.5), el, Vector3(0.0, DECK_Y + 0.05, el.z + 0.5)] + Stage.sag_points(Vector3(0.02, DECK_Y - 0.05, el.z + 0.56), uc, 0.1, 5)
	Stage.rope_to(_cek_halat, pts)


## Dalganın sürüklediği fıçı çifti: halatın ucu köprüde kalmıştır. Oyuncu E'yi basılı tutarak asılır, fıçılar kulaç kulaç
## hizaya döner; bırakırsa akıntı yavaşça geri götürür. Süre sınırı yok, kaçan bağ sayılmaz.
var _dalga_gelecek := false      # gülle havada: fıçılar daha bağlanamaz
var _menzilde := false           # son bölüm: her gülle daha yakına düşer
var _surukle := 0.0              # 0 hizada · 1 en uzakta
var _surukle_yan := 1.0
var _cek_halat: MeshInstance3D
var _cekiyor := false
var _cek_t := 0.0
var cekildi := false             # test: sürüklenen çift geri çekildi


func _surukleme(yan: float) -> void:
	_dalga_gelecek = false
	step = "cek"
	_surukle_yan = -yan      # sütunun kalktığı yandan öteye
	var b: Node3D = sections[built].get_node("Barrels")
	for t in _roll_tws:
		if t.is_valid():
			t.custom_step(5.0)      # hâlâ yuvarlanıyorsa suya düşsün
	b.visible = true
	create_tween().tween_property(self, "_surukle", 1.0, 0.05 if Stage.fast() else 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_halat_koy()
	Audio.sfx("wood_creak", -5.0, 0.6)
	_update_objective()
	_istem_yenile()


func _cek_isle(delta: float) -> void:
	var b: Node3D = sections[built].get_node("Barrels")
	var asil := GameState.autotest or (player.focus_id == "lash" and not player.frozen and Input.is_action_pressed("interact"))
	if asil != _cekiyor:
		_cekiyor = asil
		if asil:
			player.hold_both(Vector3(-0.1, -0.3, -0.42), Vector3(0.12, -0.26, -0.58))
		else:
			player.release_both()
	if asil:
		var t0 := _cek_t
		_cek_t += delta
		# Kulaç kulaç: her 0,75 sn'de bir asılış
		var u := fposmod(_cek_t, 0.75) / 0.75
		_surukle -= delta * 0.52 * sin(u * PI)
		player.hold_both(Vector3(-0.1, -0.3, -0.42 + 0.12 * sin(u * PI)), Vector3(0.12, -0.26, -0.58 + 0.16 * sin(u * PI)))
		if int(_cek_t / 0.75) != int(t0 / 0.75):
			Audio.sfx("cloth", -9.0, 0.7)
			Audio.sfx("wood_creak", -14.0, 1.2)
			Vfx.water_ring(self, b.global_position * Vector3(1, 0, 1), 0.0, 0.5, 1.6, 1.2, 0.4)
	else:
		_surukle = minf(1.0, _surukle + delta * 0.05)
	b.position = Vector3(_surukle_yan * 2.1 * _surukle, 0, 0.5 * _surukle)
	b.rotation.y = _surukle_yan * 0.4 * _surukle
	_halat_ciz(b, asil)
	_ikiz_ip_ciz(b)
	if _surukle <= 0.0:
		_cek_bitti()


func _cek_bitti() -> void:
	var b: Node3D = sections[built].get_node("Barrels")
	b.position = Vector3.ZERO
	b.rotation = Vector3.ZERO
	_surukle = 0.0
	if _cekiyor:
		_cekiyor = false
		player.release_both()
	if _canli():
		_halat_ciz(b, false)      # ilk bağa dek fıçının üstünde kalır
	elif is_instance_valid(_cek_halat):
		_cek_halat.queue_free()
		_cek_halat = null
	cekildi = true
	step = "lash"
	Audio.sfx("land_pot", -8.0, 0.8)
	usta.emote("nod")
	_update_objective()
	_istem_yenile()


func _start_lash() -> void:
	if _g >= 0.0:
		return
	_g = 0.0
	_g_dir = 1.0
	_g_center = randf_range(0.35, 0.75)
	_gauge.visible = true
	player.frozen = true
	player.reach_grab(_lash_point.global_position)           # el halatta: düğüm atılırken tutar
	hud.set_prompt(tr("UI_PROMPT18_TIE"))


func _tie() -> void:
	if _g < 0.0:
		return
	var ok := absf(_g - _bant()) <= _win()
	_g = -1.0
	get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else 0.45, false).timeout.connect(player.release_grab)
	_gauge.visible = false
	hud.set_prompt("")
	Lore.scatter(self, "18")
	player.frozen = false
	lashes += 1
	if is_instance_valid(_cek_halat):      # çekme halatı bağa dolanır
		_cek_halat.queue_free()
	_cek_halat = null
	if lashes >= 2:
		_ikiz_birak()
	elif built >= 2 and hasan and _canli():      # iki fıçı da suda, yol boş: usta son bağ atılırken uca gelir
		_usta_uca()
	if ok:
		Audio.sfx("land_pot", -8.0, 1.3)
	else:
		misses += 1
		Audio.sfx("cartoon_boing", -10.0)
		var mk := "D18_U_MISS_%d" % mini(misses, 3)
		if mk == "D18_U_MISS_3" and not GameState.has_item("tape"):
			mk = "D18_U_MISS_3_NOTAPE"           # bant yokken "koli bandı mı düşünüyorsun" denmez
		hud.bark("SPK_USTA", mk, 2.5)
		sections[built].rotation.z = deg_to_rad(randf_range(5.0, 8.0) * (1.0 if randf() < 0.5 else -1.0))    # eğri okunsun (±4° görünmüyordu)
	# Bu düğümün halatı görünür: gerilerek yerine oturur, fıçılardan su sıçrar (kaçan düğüm eğri kalır)
	var ropes := sections[built].get_node("Rope").get_children()
	if lashes - 1 < ropes.size():
		var lash: Node3D = ropes[lashes - 1]
		lash.visible = true
		lash.scale = Vector3(0.05, 1.0, 1.0)
		lash.rotation.y = 0.0 if ok else deg_to_rad(randf_range(-9.0, 9.0))
		var tw := create_tween()
		tw.tween_property(lash, "scale", Vector3(1.08, 1.0, 1.0), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(lash, "scale", Vector3.ONE, 0.12)
		Audio.sfx("cloth", -9.0, 0.7)              # halat sürtünür, gerilir
		Audio.sfx("wood_creak", -14.0, 1.4)
		for sx: float in [-1.3, 1.3]:
			var su: Vector3 = sections[built].global_position + Vector3(sx, 0, lash.position.z)
			su.y = 0.0
			Vfx.water_ring(self, su, 0.0, 0.4, 1.4, 1.1, 0.4)      # fıçı suya bastırılır (suyun üstünde kahverengi toz kalkıyordu)
			Vfx.water_drops(self, su, 0.0, 5)
	if not ok and GameState.has_item("tape"):
		await _offer_tape(ropes[lashes - 1] if lashes - 1 < ropes.size() else null)
	if lashes >= 2:
		step = "planks"
		_update_objective()
		if built >= 2:      # sıra öğrenildi: kalası artık usta çakar, oyuncu yeni fıçıya geçer (otuz altı kez aynı E)
			_do_planks(true)
		return
	_update_objective()
	if built == SECTIONS - 1 and GameState.shots_dir == "":
		_dalga_gelecek = not Stage.fast()      # gülle havadayken düğüm atılmaz
		_karsi_atis(-1.0, 3.3)      # en yakını: köprü sallanırken son düğüm
	elif built >= 1 and not Stage.fast():      # halat elde: ikinci bağ ayrıca istenmez
		var bol := built
		await get_tree().create_timer(0.55, false).timeout
		if step == "lash" and built == bol and lashes == 1 and _g < 0.0 and not player.frozen and player.focus_id == "lash":
			_start_lash()


## Yeşil bandın yeri: köprü dalgayla sallanırken bant da salınır (genişliği aynı; dalga geçince durur)
func _bant() -> float:
	if Stage.fast():
		return _g_center
	return clampf(_g_center + sin(_t * 2.6) * 0.13 * _calkanti, _win(), 1.0 - _win())


## Bağın yeşil bandının yarı genişliği: ikizler fıçıyı tutuyorsa geniş.
func _win() -> float:
	return WIN_TWINS if hasan else WIN


## Kaçan bağ: koli bandıyla sarılırsa (bir şerit) halat yerine oturur, bölüm doğrulur, kaçan sayılmaz.
func _offer_tape(lash: Node3D) -> void:
	player.frozen = true
	var c := await hud.choose(["UI_C18_TAPE", "UI_C18_NOTAPE"], 0.0, 0 if GameState.autotest_variant == "tape" else 1)
	if c == 0 and GameState.spend("tape", "bridge_18"):
		misses -= 1
		taped += 1
		player.show_prop("tape", 1.8)
		# Bant halata sarılır: gri şerit görünür, bölüm yavaşça doğrulur (anında ve görünmeden oluyordu)
		Audio.sfx("paper_tear", -8.0, 0.8)
		var straighten := create_tween()
		straighten.tween_property(sections[built], "rotation:z", 0.0, 0.05 if (GameState.autotest and not GameState.pace) else 0.6)
		if lash:
			lash.rotation.y = 0.0
			for bx: float in [-0.25, 0.0, 0.25]:
				Props.cyl(lash, 0.078, 0.11, Vector3(bx, 0.63, 0), Color("b8b8b0"), Vector3(0, 0, 90), 14)      # halata sarılı bant (gerginin altında, görünmüyordu)
		Audio.sfx("land_pot", -8.0, 1.3)
		hud.bark("SPK_USTA", "D18_U_TAPE" if taped == 1 else "D18_U_TAPE_2", 3.0)
		preload("res://scripts/ui/tutanak.gd").yaz("kopru", 0.8)
	player.frozen = _g >= 0.0


func _do_planks(ustadan := false) -> void:
	if not ustadan:
		_hand_work(_pile_plank.global_position + Vector3(0, 0.5, 0))
	var s := sections[built]
	var deck: Node3D = s.get_node("Deck")
	if ustadan and _canli() and await _usta_doser(s, deck):
		_doseme_bitti(s)
		return
	deck.visible = true
	if not ustadan:
		Stage.hammer_swings(player, 4)        # kalaslar tokmakla çakılır (elde alet yokken "tık" diye oturuyordu)
	# Kalaslar tek tek inip yerine oturur
	var k := 0
	# Bağlar döşemenin altında ezilir (halat turları kalasların üstünden çıkıyordu)
	create_tween().tween_property(s.get_node("Rope"), "position:y", -0.085, 0.3)
	for p in deck.get_children():
		if p is MultiMeshInstance3D and p.has_meta("xforms"):
			# Döşeme tek örnekli çizim: her kalas kendi sırasında iner (yoksa bütün bölüm tek parça düşer)
			var mm: MultiMesh = (p as MultiMeshInstance3D).multimesh
			var xs: Array = p.get_meta("xforms")
			var son: float = xs.size() * 0.07 + 0.18
			var indir := func(t: float) -> void:
				for i in xs.size():
					var u := clampf((t - i * 0.07) / 0.18, 0.0, 1.0)
					mm.set_instance_transform(i, (xs[i] as Transform3D).translated(Vector3(0, 0.7 * (1.0 - u * u), 0)))
			indir.call(0.0)
			var it := create_tween()
			it.tween_method(indir, 0.0, son, son)
			var ses := create_tween()
			for i in range(0, xs.size(), 2):
				ses.tween_interval(0.14)
				ses.tween_callback(func(): Audio.sfx("pick_tap", -10.0, randf_range(0.8, 0.95)))      # kalas çakılır
		elif p is Node3D:
			var end: float = (p as Node3D).position.y
			(p as Node3D).position.y = end + 0.7
			var tw := create_tween()
			tw.tween_interval(k * 0.07)
			tw.tween_property(p, "position:y", end, 0.18).set_ease(Tween.EASE_IN)
			if k % 2 == 0:
				tw.tween_callback(func(): Audio.sfx("pick_tap", -10.0, randf_range(0.8, 0.95)))   # kalas çakılır
			k += 1
	_doseme_bitti(s)


func _doseme_bitti(s: Node3D) -> void:
	_bas(s)
	Audio.sfx("land_thud", -8.0, 1.1)
	if built < _kat.size():
		_kat[_kat.size() - 1 - built].visible = false      # yığından bir kat eksildi
	built += 1
	lashes = 0      # işçiler sıradaki çifti bağlar tamamlanınca sokar: eski bölümün iki bağı sayılmasın
	if built in [2, 4]:
		hud.bark("SPK_USTA", "D18_U_SECTION_%d" % built, 3.0)
	elif built == 1:      # üç kez aynen söyleniyordu
		hud.bark("SPK_TOLGA", "D18_T_SECTION", 2.2)
		if hasan:
			_ikiz_sozu()
	step = "barrels"
	_move_piles()
	_update_objective()
	_istem_yenile()


var _usta_yol := 0


## Usta verilen noktalardan geçerek yürür; yeni yol eskisinin süren adımı bitince başlar
func _usta_git(yol: Array, hiz: float) -> void:
	_usta_yol += 1
	var no := _usta_yol
	while usta.has_meta("stage_walk"):
		await get_tree().process_frame
	for p: Vector3 in yol:
		if no != _usta_yol:
			return
		usta.look_target = null
		await Stage.walk_on_ground(usta, p, func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y, hiz)
	if no == _usta_yol:
		usta.look_target = player


## İkizli yolda çakmaya gelir: kızağın (x 1,2-1,8) yanından dolanır, Hüseyin'in önünde durur
func _usta_uca() -> void:
	var h := _bas_z(built)
	await _usta_git([Vector3(0.5, 0, h - 3.4), Vector3(0.9, 0, h - 0.55)], 3.0)


## Üçüncü bölümden sonra kalası usta çakar: köprünün ucunda durur, her tokmak vuruşunda bir küme kalas yerine iner (kalaslar
## kendiliğinden iniyor, usta sonradan bitmiş bölümün üstünde boşluğa vuruyordu). En çok 2,5 sn sürer.
func _usta_doser(s: Node3D, deck: Node3D) -> bool:
	var mi: MultiMeshInstance3D = null
	for p in deck.get_children():
		if p is MultiMeshInstance3D and p.has_meta("xforms"):
			mi = p
	if mi == null:
		return false
	step = "usta"
	_update_objective()
	_istem_yenile()
	var xs: Array = mi.get_meta("xforms")
	var mm := mi.multimesh
	var n := xs.size()
	var kalas := n - 3      # son üçü boyuna kirişler: ilk vuruşta onlar iner
	var kume: Array = [[n - 3, n - 2, n - 1, 0, 1], [], [], []]
	for i in range(2, kalas):
		kume[mini(1 + (i - 2) * 3 / maxi(kalas - 2, 1), 3)].append(i)
	for i in n:
		mm.set_instance_transform(i, (xs[i] as Transform3D).translated(Vector3(0, -40.0, 0)))
	deck.visible = true
	create_tween().tween_property(s.get_node("Rope"), "position:y", -0.085, 0.3)
	if absf(usta.global_position.z - _bas_z(built)) > 1.5:
		await _usta_uca()
	usta.look_target = null
	Stage.face(usta, Vector3(s.global_position.x, 0, s.global_position.z))
	usta.give_tool("mallet", {"activity": "hammer"})
	usta.rig._t = 0.42 / 1.4      # tokmak kalkarken başlar: ilk vuruş çeyrek saniyede
	var ev := fmod(usta.rig._t * 1.4, 1.0)
	for g: Array in kume:
		var top := 0.0
		while phase == "build" and top < 0.9:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			top += get_process_delta_time()
			var e2 := fmod(usta.rig._t * 1.4, 1.0)
			var k := clampf(e2 / 0.78, 0.0, 1.0)      # kalkan tokmakla birlikte havada bekler, vuruşta oturur
			for i: int in g:
				mm.set_instance_transform(i, (xs[i] as Transform3D).translated(Vector3(0, 0.5 * (1.0 - k * k * k), 0)))
			if ev < 0.78 and e2 >= 0.78 or e2 < ev - 0.3:
				ev = e2
				break
			ev = e2
		for i: int in g:
			mm.set_instance_transform(i, xs[i])
		Audio.sfx_at("pick_tap", usta, -4.0, randf_range(0.8, 0.95))
		Vfx.water_ring(self, s.global_position * Vector3(1, 0, 1), 0.0, 1.2, 2.4, 1.2, 0.25)
	usta.drop_tools()
	usta.set_activity("")
	usta.look_target = player
	return true


# ---------------------------------------------------------------- ekip

var _yfici: Array[Node3D] = [null, null]      # uçtaki yığın: öndeki oyuncunun, arkadaki işçinin
var _ficilar: Array[Node3D] = []
var _kat: Array[Node3D] = []
var _stok: Array[Node3D] = []
var _ekip: Array[Soldier] = []      # iki nöbet, ikişer kişi: tek ve çift bölümlerin fıçılarını getirirler
var _kalasci: Soldier               # kalas kızağını iter
var _ikinci := -1                   # işçinin ikinci fıçıyı suya yuvarlayacağı bölüm
var _sin := 0.0                     # top patladı: herkes bir an siner


## Yük gerçekten taşınıyor mu (hızlı testte ve toplu çekimde malzeme yerinde belirir)
func _canli() -> bool:
	return not Stage.fast() and GameState.shots_dir == ""


func _fici_hazir() -> bool:
	return not _canli() or is_instance_valid(_yfici[0])


func _bas_z(n: int) -> float:
	return SHORE_Z + 2.0 + SEC_LEN * n


func _fici_yap(p: Vector3) -> Node3D:
	var f := Node3D.new()
	add_child(f)
	var don := Node3D.new()
	f.add_child(don)
	DON.fici_yatik(don, Vector3.ZERO, FR, FB, Color("7a5634"), Vector3(0, 0, 90))
	var kt := AnimatableBody3D.new()
	kt.sync_to_physics = false
	kt.set_meta("no_climb", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(FB, FR * 2.0, FR * 1.8)
	cs.shape = bs
	kt.add_child(cs)
	f.add_child(kt)
	f.set_meta("kati", kt)
	var q := _on_ground(p)
	f.global_position = q + Vector3(0, FR, 0)
	_ficilar.append(f)
	return f


## Duran fıçı katıdır, yuvarlanan değil (oyuncuyu iterdi); oyuncu dibindeyse çekilince katılaşır
func _kati(f: Node3D, dur: bool) -> void:
	var kt: AnimatableBody3D = f.get_meta("kati")
	if not dur:
		kt.collision_layer = 0
		return
	while is_instance_valid(f) and phase == "build" and Vector2(player.global_position.x - f.global_position.x, player.global_position.z - f.global_position.z).length() < 1.35:
		await get_tree().process_frame
	if is_instance_valid(f):
		kt.collision_layer = 1


func _yuva(n: int, s: int) -> Vector3:      # uçtaki yığında
	return Vector3(YIGIN_X, 0, _bas_z(n) - 2.2 + (0.55 if s == 0 else -0.55))


func _sira(n: int, s: int) -> Vector3:      # n bölümü yapılırken arkada bekleyen çift
	return Vector3(YIGIN_X, 0, _bas_z(n) - 4.6 - s * 2.2)


func _ekip_kur() -> void:
	var renk := [Color("8a6a4a"), Color("6a4a3a"), Color("7a5a3a"), Color("5a5a48"), Color("6e4a30")]
	for i in 5:
		var w := Soldier.new(renk[i], "stand", "turban")
		w.position = Vector3(-6.0 + i * 1.5, GROUND_Y, SHORE_Z - 3.0)
		add_child(w)
		if i < 4:
			_ekip.append(w)
		else:
			_kalasci = w
			w.position = Vector3(1.5, _deck_y(-1.9), -1.95)
		if i < 3:
			_pushers.append(w)
	if not _canli():
		return
	# Kıyıda istif: her fıçı buradan alınır, istif azalır
	for kt: Array in [[4, 0, FR], [3, 1, FR + 0.9], [2, 2, FR + 1.8], [1, 3, FR + 2.7]]:
		for j in int(kt[0]):
			var f := DON.fici_yatik(self, Vector3(-4.9, GROUND_Y + float(kt[2]), SHORE_Z - 6.4 + (j + int(kt[1]) * 0.5) * 1.05), FR, FB, Color("7a5634"), Vector3(0, 0, 90))
			_stok.append(f)
	var sk := Props.solid(self, Vector3(FB, 1.9, 4.2), Vector3(-4.9, GROUND_Y + 0.95, SHORE_Z - 4.8), Color.WHITE)
	sk.get_child(0).visible = false
	sk.set_meta("no_climb", true)
	# İlk çift uçta, ikincisi sırada
	for s in 2:
		_yfici[s] = _fici_yap(_yuva(0, s))
		_fici_yap(_sira(0, s))
	var yer: Array = [Vector3(-2.9, 0, SHORE_Z - 6.2), _yuva(0, 1) - Vector3(0, 0, 0.95), _sira(0, 0) - Vector3(0, 0, 0.95), _sira(0, 1) - Vector3(0, 0, 0.95)]
	for i in 4:
		_ekip[i].position = _on_ground(yer[i])


func _ekip_basla() -> void:
	for i in 4:
		_isci(_ekip[i], i / 2, i % 2, _ficilar[[0, 2, 1, 3][i]])


## Bir işçinin işi: sırası gelen bölümün fıçısını istiften alır, köprüye yuvarlar, ucun arkasında bekletir, bölüm bitince
## uca sürer. Çiftin arkadakini (s 1) oyuncunun fıçısının ardından suya da o yuvarlar.
func _isci(w: Soldier, k: int, s: int, ilk: Node3D) -> void:
	var n := k
	var f := ilk
	while n < SECTIONS and phase == "build":
		if n >= 2:
			f = await _stoktan(w, n, s)
			if f == null:
				break
		if n > 0:
			while phase == "build" and built < n and not (built == n - 1 and lashes >= 2):
				await get_tree().process_frame
			if built < n:      # bağlar tamam: ucun dibine sokulur, kalas bitince öne geçer
				await _isci_git(w, f, [Vector3(YIGIN_X, 0, _bas_z(n - 1) - 1.65 - s * 1.5)], 2.3)
			while phase == "build" and built < n:
				await get_tree().process_frame
			await _isci_git(w, f, [_yuva(n, s)], 2.3)
			if phase != "build":
				break
			_yfici[s] = f
			_kati(f, true)
			if s == 0 and step == "barrels":
				_update_objective()
			_istem_yenile()
		if s == 1:
			while phase == "build" and _ikinci < n:
				await get_tree().process_frame
			await get_tree().create_timer(0.45, false).timeout
			await _suya_yuvarla(w, f, n)
		n += 2
	_isci_dur(w)
	if phase == "build" and is_instance_valid(w):      # işi bitti: kıyıya döner, köprüyü seyreder
		await _isci_git(w, null, [Vector3(0.3, 0, SHORE_Z - 3.4), Vector3(-2.6 - s * 0.9 - k * 0.5, 0, SHORE_Z - 2.6 - k * 0.8)], 1.7)
		if is_instance_valid(w) and phase == "build":
			w.look_target = usta


func _stoktan(w: Soldier, n: int, s: int) -> Node3D:
	if w.global_position.z > SHORE_Z - 3.0:
		await _isci_git(w, null, [Vector3(0.3, 0, w.global_position.z - 0.6), Vector3(0.3, 0, SHORE_Z - 3.4)], 2.0)
	await _isci_git(w, null, [Vector3(-2.9, 0, SHORE_Z - 6.2 + s * 0.9)], 1.9)
	while phase == "build" and built < n - 1:      # öndeki çift uca geçmeden sıraya girilmez
		await get_tree().process_frame
	if s == 1:
		await get_tree().create_timer(1.5, false).timeout
	if phase != "build":
		return null
	if not _stok.is_empty():
		(_stok.pop_back() as Node3D).visible = false
	var f := _fici_yap(Vector3(-2.9, 0, SHORE_Z - 4.7))
	f.rotation.y = PI * 0.3
	await _isci_git(w, f, [Vector3(YIGIN_X, 0, SHORE_Z - 3.9), _sira(n - 1, s)], 1.75)
	if phase != "build":
		return null
	_kati(f, true)
	return f


## İşçi yürür; f verilirse önündeki fıçıyı yuvarlayarak. Top patlayınca siner, oyuncu önündeyse bekler
func _isci_git(w: Soldier, f: Node3D, yol: Array, hiz: float) -> void:
	w.look_target = null
	if f:
		_kati(f, false)
	for hedef: Vector3 in yol:
		var a: Vector3 = f.global_position if f else w.global_position
		a.y = 0.0
		var b := Vector3(hedef.x, 0, hedef.z)
		var d := a.distance_to(b)
		if d < 0.05:
			continue
		var yon := (b - a) / d
		var yaw := atan2(yon.x, yon.z)
		var don: Node3D = f.get_child(0) if f else null
		var spin0 := don.rotation.x if don else 0.0
		var git := 0.0
		var bekle := 0.0
		while git < d:
			await get_tree().process_frame
			if phase != "build" or not is_instance_valid(w) or (f != null and not is_instance_valid(f)):
				_isci_dur(w)
				return
			if get_tree().paused:
				continue
			var dt := get_process_delta_time()
			var q := (f if f else w).global_position
			var o := player.global_position - q
			o.y = 0.0
			var onde := bekle < 2.5 and o.dot(yon) > 0.0 and o.length() < 1.5 and absf(o.cross(yon).y) < (1.1 if f else 0.45)
			if _sin > 0.0 or onde:
				bekle += dt if onde else 0.0
				_isci_dur(w)
				w.rig.activity = "crouch" if _sin > 0.0 else ""
				continue
			if w.rig.activity == "crouch":
				w.rig.activity = ""
			git = minf(d, git + hiz * dt)
			var p := a + yon * git
			if f:
				if w.pose != "push":
					w.pose = "push"
					Stage.grip_hold(w, w, [Vector3(-0.28, 1.02, 0.6), Vector3(0.28, 1.02, 0.6)], -1.0, 0.3)
				f.global_position = _on_ground(p) + Vector3(0, FR, 0)
				f.rotation.y = lerp_angle(f.rotation.y, yaw, 1.0 - exp(-dt * 6.0))
				don.rotation.x = spin0 + git / FR
				w.global_position = _on_ground(w.global_position.lerp(p - yon * 0.95, 1.0 - exp(-dt * 9.0)))
				if randf() < dt * 1.2:
					Audio.sfx_at("wood_creak", f, -14.0, randf_range(0.7, 0.9))
			else:
				w.global_position = _on_ground(p)
			w.rotation.y = lerp_angle(w.rotation.y, yaw, 1.0 - exp(-dt * 8.0))
	_isci_dur(w)


func _isci_dur(w: Soldier) -> void:
	if is_instance_valid(w) and w.pose == "push":
		Stage.grip_release(w)
		w.pose = "stand"


## İkinci fıçı: işçi onu uçtan suya yuvarlar
func _suya_yuvarla(w: Soldier, f: Node3D, n: int) -> void:
	if phase != "build" or not is_instance_valid(f):
		return
	_yfici[1] = null
	var kenar := Vector3(-0.35, 0, _bas_z(n) - 0.1)
	await _isci_git(w, f, [kenar], 2.5)
	if phase != "build" or not is_instance_valid(f):
		return
	var a := f.global_position
	var s := sections[n]
	var drop := Vector3(-0.6, 0.05, s.global_position.z - 0.2)
	var don: Node3D = f.get_child(0)
	var r0 := don.rotation.x
	var tw := f.create_tween()
	tw.tween_method(func(t: float) -> void:
		var q := a.lerp(drop, t)
		q.y = lerpf(a.y, drop.y, t * t) + sin(t * PI) * 0.15
		f.global_position = q
		don.rotation.x = r0 + t * 1.6, 0.0, 1.0, 0.42)
	await tw.finished
	_ficilar.erase(f)
	f.queue_free()
	var b: Node3D = s.get_node("Barrels")
	_fici_dustu(s, b, b.position, drop)


## Kalas kızağı: biri arkasından iter
func _kalas_it(to: Vector3) -> void:
	var a := _pile_plank.position
	if a.distance_to(to) < 0.1:
		return
	_kalasci.look_target = null
	_kalasci.rotation.y = 0.0
	_kalasci.pose = "push"
	Stage.grip_hold(_kalasci, _pile_plank, [Vector3(-0.18, 0.72, -1.1), Vector3(0.18, 0.72, -1.1)], -1.0, 0.42)
	Audio.sfx_at("wood_creak", _pile_plank, -8.0, 0.8)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		_pile_plank.position = a.lerp(to, t)
		_kalasci.position = _on_ground(_pile_plank.position + Vector3(0, 0, -1.95)), 0.0, 1.0, 1.8).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_isci_dur(_kalasci)
	_kalasci.look_target = usta


# ---------------------------------------------------------------- ikizler

var _ikiz_ip: Array[MeshInstance3D] = []


## Köprünün ucunda kendi köşesine yürür
func _ikiz_koseye(w: Soldier, x: float, z: float) -> void:
	w.look_target = null
	var zemin := func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y
	if absf(w.global_position.x - x) > 0.6:      # ilk gelişte yolun ortasından
		await Stage.walk_on_ground(w, Vector3(0.35, 0, z - 3.2), zemin, 2.0)
	await Stage.walk_on_ground(w, Vector3(x, 0, z), zemin, 2.0, Vector3(x * 0.6, 0, z + 3.0))


## Fıçı çifti suda: ikizler köprünün iki köşesinde çömelir, birer halatla fıçıları yerinde tutar (söz bunu diyordu, ikisi
## altı metre geride kollar yanda dikiliyordu)
func _ikiz_tut(b: Node3D) -> void:
	if hasan == null or built < 1:
		return
	_ikiz_birak()
	for i in 2:
		var w: Soldier = [hasan, huseyin][i]
		var x := -1.8 if i == 0 else 1.8
		if w.global_position.distance_to(Vector3(x, DECK_Y, _bas_z(built) - 0.45)) > 0.9:
			continue      # daha gelmedi
		w.look_target = null
		Stage.face(w, Vector3(x * 0.6, 0, w.global_position.z + 3.0))
		w.rig.activity = "crouch"
		Stage.grip_hold(w, w, [Vector3(0.1, 0.62, 0.44), Vector3(-0.1, 0.52, 0.52)], -1.0, 0.1)
		_ikiz_ip.append(Stage.rope(self, w.to_global(Vector3(0, 0.57, 0.48)), b.global_position, 0.1, 0.024))
		_ikiz_ip[-1].set_meta("kim", w)
	_ikiz_ip_ciz(b)


func _ikiz_ip_ciz(b: Node3D) -> void:
	for ip in _ikiz_ip:
		var w: Soldier = ip.get_meta("kim")
		Stage.rope_to(ip, Stage.sag_points(w.to_global(Vector3(0, 0.57, 0.48)), b.to_global(Vector3(1.3 * signf(w.global_position.x), 0.62, -0.8)), 0.12, 6))


func _ikiz_birak() -> void:
	for ip in _ikiz_ip:
		if is_instance_valid(ip):
			ip.queue_free()
	_ikiz_ip.clear()
	if hasan == null:
		return
	for w: Soldier in [hasan, huseyin]:
		Stage.grip_release(w)
		if w.rig.activity == "crouch":
			w.rig.activity = ""


# ---------------------------------------------------------------- öteki takım: hazır parça

var _salci: Array[Soldier] = []


## Köprünün kalan beş bölümünü ikinci bir takım yanda, suda hazırlar (yalnız çekiç sesi vardı: köprü kararmada kendi uzuyordu)
func _sal_kur() -> void:
	for i in range(SECTIONS, UZUN):
		var s := sections[i]
		s.position.x = SAL_X
		for ad in ["Barrels", "Rope", "Deck"]:
			(s.get_node(ad) as Node3D).visible = true
		for bag in s.get_node("Rope").get_children():
			(bag as Node3D).visible = true
		(s.get_node("Rope") as Node3D).position.y = -0.085      # bağlar döşemenin altında ezilir (_do_planks)
	for k in 3:
		var w := Soldier.new([Color("5a4a3a"), Color("8a5a3a"), Color("4a5a4a")][k], "stand", "turban")
		w.position = Vector3([-1.2, 1.1, -1.7][k], DECK_Y, [0.4, -0.6, 0.9][k])
		w.rotation.y = [0.6, -2.2, 1.4][k]
		sections[[6, 8, 10][k]].add_child(w)
		if k < 2:
			w.give_tool("mallet", {"activity": "hammer"})
		_salci.append(w)


# ---------------------------------------------------------------- karşı sur

const SAL_X := 13.0
var _sur_top: Node3D
var _topcu: Person
var _sur_hedef: Node3D
var _sur_er: Array[Person] = []
var _oyuk: Array = []


## Karşı surdaki küçük top ve topçusu: 18b'de Tolga'nın durduğu yer (atışlar boş mazgaldan geliyordu)
func _sur_topcusu() -> void:
	var y := 9.6
	var z := World1453.BRIDGE_W
	_sur_top = Node3D.new()
	_sur_top.position = Vector3(-0.25, y, SUR_TOP_Z)
	add_child(_sur_top)
	Props.box(_sur_top, Vector3(0.9, 0.35, 1.8), Vector3(0, 0.3, 0.2), Color("5a3e26"))
	for sx: float in [-0.5, 0.5]:
		Props.cyl(_sur_top, 0.3, 0.1, Vector3(sx, 0.3, 0.6), Color("3a2a1c"), Vector3(0, 0, 90), 10)
	var pv := Node3D.new()
	pv.name = "Pivot"
	pv.position = Vector3(0, 0.7, 0.2)
	_sur_top.add_child(pv)
	Props.cyl(pv, 0.2, 1.8, Vector3(0, 0, -0.4), Color("7a5020"), Vector3(90, 0, 0), 10)
	Props.cyl(pv, 0.25, 0.18, Vector3(0, 0, -1.25), Color("6a4418"), Vector3(90, 0, 0), 10)
	EsyaModel.top_kucuk(_sur_top, pv)
	_topcu = Person.new({"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": true, "mustache": true, "skin": Color("e0b08a")})
	_topcu.set_meta("no_talk", true)
	_topcu.position = Vector3(0.95, y, z + 1.3)
	_topcu.rotation.y = PI
	add_child(_topcu)
	_sur_hedef = Node3D.new()
	_sur_hedef.position = SUR_TOPU
	add_child(_sur_hedef)
	if not _canli():
		return
	# Topun iki yanındaki mazgallarda dört savunucu: gülle vurunca siner, yakındakiler kaçar
	for q: Array in [[-5.25, "bow", 31], [4.75, "spear", 32], [-7.75, "spear", 33], [7.25, "bow", 34]]:
		_sur_er.append(Garrison.man(self, Vector3(q[0], y, z + 1.05), PI, q[2], q[1]))
	# Son atışın açacağı oyuk şimdiden hesaplanır: önce topun mazgalı ve iki dişi, az sonra yanındaki diş de çöker
	var kutu := func(o: Vector3, b: Vector3, egik: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, egik) * Basis.from_scale(b), o)
	var k1: Array = [kutu.call(Vector3(-0.25, 10.6, z + 0.9), Vector3(4.3, 3.2, 2.6), 0.1), kutu.call(Vector3(-0.5, 9.2, z + 0.6), Vector3(2.4, 1.9, 2.2), 0.65),
		kutu.call(Vector3(1.7, 10.4, z + 0.7), Vector3(1.7, 2.0, 2.3), -0.4), kutu.call(Vector3(-2.2, 10.5, z + 0.7), Vector3(1.6, 1.9, 2.3), 0.5)]
	var dolu: Array = [AABB(Vector3(-12, 3, z), Vector3(24, 6.6, 3.0)), AABB(Vector3(-12, 9.6, z), Vector3(24, 0.5, 0.6))]
	var sur := get_node_or_null("HornDenizSur")
	_oyuk = [SurOyuk.hazirla(self, sur, k1, dolu)]
	_oyuk.append(SurOyuk.hazirla(self, sur, k1 + [kutu.call(Vector3(-3.6, 10.7, z + 0.6), Vector3(2.2, 1.9, 2.2), 0.25)], dolu, 9))


## Top sesi: kıyıdakiler surdaki dumana döner ve siner
func _sindir() -> void:
	_sin = 1.3
	var bos: Array = [_kalasci] if _kalasci and _kalasci.pose == "stand" else []
	if hasan and _ikiz_ip.is_empty():
		bos.append_array([hasan, huseyin])
	var cekic: Array = []
	for w in _salci:
		if w.rig.activity == "hammer":
			cekic.append(w)
			w.rig.activity = "crouch"
	for w: Soldier in bos:
		w.look_target = _sur_hedef
		w.rig.activity = "crouch"
	if usta and usta.activity == "":
		usta.look_target = _sur_hedef
		usta.emote("surprise")
	await get_tree().create_timer(1.5, false).timeout
	for w: Soldier in bos:
		if is_instance_valid(w) and w.rig.activity == "crouch":
			w.rig.activity = ""
			w.look_target = usta
	for w: Soldier in cekic:
		if is_instance_valid(w) and w.rig.activity == "crouch":
			w.rig.activity = "hammer" if not _tam and phase == "build" else ""
	if usta and usta.look_target == _sur_hedef:
		usta.look_target = player


## Son bölümde oyalanana karşı sur ateşi sürdürür: yalnız görüntü, ses ve hafif sarsıntı (yeşil bant ve sonuç değişmez).
## "Son bölümü yetiştir" deniyor, beklenince hiçbir şey olmuyordu
func _son_atislar() -> void:
	if not _canli():
		return
	var yan := 1.0
	await get_tree().create_timer(4.5, false).timeout
	while phase == "build" and built == SECTIONS - 1:
		if step in ["barrels", "lash"] and lashes == 0 and not _dalga_gelecek:
			_karsi_atis(yan, randf_range(5.8, 7.4), false, 0.0, true)
			yan = -yan
		await get_tree().create_timer(randf_range(8.0, 11.0), false).timeout


## Bölümün döşemesi ve korkuluğu katı olur, korkuluk görünür
func _bas(s: Node3D) -> void:
	for c in s.get_children():
		if c.name == "Solid" or c.name.begins_with("Rail"):
			c.visible = true
			c.process_mode = Node.PROCESS_MODE_INHERIT


## Karşı kıyı köprüyü görüyor (D18_U_SECTION_2): Haliç surundaki küçük top gülle atar (öbür yüzü 18B, orada da üç atış).
## İlki uzağa düşer, ikincisi beşinci bölümün fıçılarını sürükler (_surukleme), üçüncüsü son bölümü sallar.
## uzak: köprünün ekseninden kaç metre öteye düşer · gecik: E'den kaç saniye sonra ateşlenir (kamera kalkmış olsun)
## gozdagi: yalnız görüntü ve ses; dalgası bandı oynatmaz, işi durdurmaz
func _karsi_atis(yan: float, uzak: float, surukle := false, gecik := 0.9, gozdagi := false) -> void:
	var fast := Stage.fast()
	if surukle and fast:      # test botu beklemez: çift hemen sürüklenir
		_surukleme(yan)
	await get_tree().create_timer(0.05 if fast else maxf(gecik, 0.05), false).timeout
	while _g >= 0.0:      # düğüm atılırken göz göstergede: bağ bitsin
		await get_tree().process_frame
	if phase != "build" and not (gozdagi and phase == "done"):
		_dalga_gelecek = false
		return
	var agiz := SUR_TOPU
	var su := Vector3(yan * uzak, 0.03, SHORE_Z + (11.0 if uzak > 5.5 else 6.5) + SEC_LEN * built)
	Vfx.explosion(self, agiz, 0.45)
	Audio.sfx("cannon", -11.0, 1.25)
	if is_instance_valid(_sur_top):      # geri teper
		var tz := SUR_TOP_Z
		var tep := create_tween()
		tep.tween_property(_sur_top, "position:z", tz + 0.45, 0.09)
		tep.tween_property(_sur_top, "position:z", tz, 1.6).set_trans(Tween.TRANS_SINE)
	if not fast:
		_sindir()
	var top := Props.ball(self, 0.2, agiz, Color("2a2624"), Vector3.ONE, 8)
	var g: Node3D = EsyaModel.gulle(top)      # model varsa top kaldırılır, dönen düğüm uçar
	if g == null:
		g = top
	g.name = "KarsiGulle"
	Vfx.iz(g)
	var tw := g.create_tween()
	tw.tween_method(func(t: float) -> void: g.position = agiz.lerp(su, t) + Vector3(0, 9.0 * t * (1.0 - t), 0), 0.0, 1.0, 0.1 if fast else 1.25)
	await tw.finished
	g.queue_free()
	DON.su_sutunu(self, su, 5.5)
	Audio.sfx("splash", -3.0, 0.75)
	if gozdagi:
		player.shake(0.15)
		var sl := create_tween()
		sl.tween_property(self, "_salla", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
		sl.tween_property(self, "_salla", 0.0, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return
	if phase != "build":
		_dalga_gelecek = false
		return
	player.shake(0.25 if uzak > 5.5 else 0.4)
	if uzak < 4.0:      # sütunun suyu üstümüze yağar
		Vfx.water_exit(player, func(_x: float, z: float) -> float: return _deck_y(z), 3.0, player.camera)
	if surukle and not fast:
		_surukleme(yan)
	elif _dalga_gelecek:
		_dalga_gelecek = false
		_istem_yenile()
	var sal := create_tween()
	sal.tween_property(self, "_calkanti", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	sal.tween_property(self, "_calkanti", 0.0, 5.5 if uzak > 4.0 else 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Audio.sfx("wood_creak", -8.0, 0.8)


var _salla := 0.0      # uzağa düşen güllenin dalgası: yalnız görüntü


func _finish_bridge() -> void:
	phase = "done"
	if _look_tw and _look_tw.is_valid():
		_look_tw.kill()           # son fıçının bakış inişi top sahnesinin bakışını ezmesin
	for t in _roll_tws:
		if t.is_valid():
			t.kill()                  # son fıçı hâlâ yuvarlanıyorsa top sahnesinde kıyıda kalmasın
	_roll_tws.clear()
	for i in built:
		var bb: Node3D = sections[i].get_node("Barrels")
		bb.visible = true
		bb.position = Vector3.ZERO
	for c in get_children():
		if "BarrelRoll" in String(c.name):
			c.queue_free()
	player.release_both()
	hud.set_objective("")
	hud.set_prompt("")
	_ikiz_birak()
	# Son kalaslar yerine otursun, süren söz bitsin, suya düşen kıyıya çıksın. Sonra öteki takımın yanda hazırladığı parça halatla
	# çekilip köprünün ucuna yanaşır; işçiler topu rampaya getirir, oyuncu kendi ayağıyla kıyıya döner ve topu onlarla iter
	# (perde kapanıp köprü kendi uzuyor, oyuncu kıyıya ışınlanıyor, topun geçişi seyrediliyordu)
	var cabuk := Stage.fast()
	await get_tree().create_timer(0.05 if cabuk else 1.4, false).timeout
	while hud.chain_busy() or _swimming_back:
		await get_tree().process_frame
	var bitti := ("D18_U_DONE" if misses == 0 else "D18_U_DONE_LOOSE") if misses <= 2 else "D18_U_CROOKED"
	var end := Vector3(0, DECK_Y, SHORE_Z + 2.0 + SEC_LEN * (UZUN - 1))
	var foot := Vector3(0, GROUND_Y, SHORE_Z - 3.4)
	if cabuk:
		_kalanini_kur()
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(-3.0, GROUND_Y + 0.05, SHORE_Z - 2.0)
		usta.global_position = Vector3(-1.5, DECK_Y, SHORE_Z + 7.4)
		await hud.say("SPK_USTA", bitti)
		cannon.rotation.y = 0.0
		for i in _pushers.size():
			_itici(i, Vector3.ZERO, Callable())
		await hud.say("SPK_TOLGA", "D18_T_CANNON")
		cannon.position = end
	else:
		usta.look_target = player
		hud.say_chain([["SPK_USTA", bitti]])
		_topu_getir(foot)
		await _sali_getir()
		_kalanini_kur()
		while hud.chain_busy():
			await get_tree().process_frame
		var zemin := func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y
		usta.look_target = null
		Stage.walk_on_ground(usta, Vector3(-1.75, 0, SHORE_Z + 25.0), zemin, 1.5)
		hud.set_objective(tr("UI_OBJ18_IT"), _it_yer, 0.6)
		hud.say_chain([["SPK_TOLGA", "D18_T_CANNON"]])
		while not _top_hazir:
			await get_tree().process_frame
		await _topu_it(end)
	for i in _pushers.size():
		var w := _pushers[i]
		Stage.grip_release(w)
		w.pose = "stand"              # top durdu: işçiler bırakır, yanlara çekilir (tespit karesinde topu örtüyorlardı)
		w.rotation = Vector3.ZERO
		# Oyuncu sırığın solunda: işçiler kendi yanlarına, sağa çekilir (sola geçerken oyuncunun yüzünden geçiyorlardı)
		create_tween().tween_property(w, "position", Vector3(-1.55, 0.0, -0.5 - i * 0.95), 0.05 if cabuk else 1.2)
	Lore.scatter(self, "18")
	var target := Node3D.new()
	cannon.add_child(target)
	target.position = Vector3(0, 1.0, 0)
	hud.set_objective(tr("UI_OBJ18_PHOTO"), cannon.global_position + Vector3(0, 1.2, 0))
	cam = TespitCam.new(player, hud, target, "siege18")
	hud.add_child(cam)
	cam.max_dist = 16.0      # kare kurduğu köprünün üstünden çekilir: kıyıdan top 34 m ötede, korkuluğun arkasında seçilmiyordu
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	while _swimming_back:
		await get_tree().process_frame
	player.frozen = true
	hud.set_objective("")
	await _top_atesle()
	# Usta oyuncunun yanına gelir, sözler oyuncu köprüsünün üstünde serbestken söylenir (kararma ve ışınlama yok)
	player.frozen = false
	await _usta_gelsin()
	if not Stage.fast():      # sözü söyleyen görünsün: bakış arkada kaldıysa bir kez ustaya döner
		var yon := usta.global_position + Vector3(0, 1.5, 0) - player.camera.global_position
		if (-player.camera.global_basis.z).angle_to(yon) > 0.6:
			_don(usta.global_position + Vector3(0, 1.5, 0), 0.7)
	await hud.say_chain([["SPK_USTA", "D18_U_END"], ["SPK_TOLGA", "D18_T_END_CAPTIVE" if _captive else "D18_T_END"], ["SPK_NIHAT", "D18_N_END_CAPTIVE" if _captive else "D18_N_END"]])
	while _swimming_back:
		await get_tree().process_frame
	player.frozen = true
	_outcome = "18.1" if misses <= 2 else "18.2"
	Siege.record(18, _photo, "SIEGE_NOTE_18_%s" % _outcome.split(".")[1])


## Köprünün kalanı: son bölümler bitmiş hâliyle yerine konur; yığınlar ve ikizler yeni uca geçer
func _kalanini_kur() -> void:
	_tam = true
	for i in range(SECTIONS, UZUN):
		var s := sections[i]
		for ad in ["Barrels", "Rope", "Deck"]:
			(s.get_node(ad) as Node3D).visible = true
		for bag in s.get_node("Rope").get_children():
			(bag as Node3D).visible = true
		(s.get_node("Rope") as Node3D).position.y = -0.085      # bağlar döşemenin altında ezilir (_do_planks)
		_bas(s)
	if _canli():      # yığınlar bitti; ikizler köşelerinden topu seyreder, boşta kalan işçiler korkuluğa çekilir
		_pile_barrel.position.y = -30.0
		var zemin := func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y
		for w: Soldier in [_ekip[3], _kalasci]:
			_isci_dur(w)
			if w.global_position.z > SHORE_Z - 1.0:
				Stage.walk_on_ground(w, Vector3(-1.85 if w == _kalasci else 1.85, 0, clampf(w.global_position.z - 3.0, SHORE_Z + 2.0, SHORE_Z + 12.0)), zemin, 1.6)
			w.look_target = cannon
		if hasan:
			hasan.look_target = cannon
			huseyin.look_target = cannon
		return
	_piles_placed = false      # test: yürümeden yerlerine geçerler
	_move_piles()


# ---------------------------------------------------------------- top köprüye çıkar

const FALYA := Vector3(0, 1.26, -0.35)     # topun yerelinde: fitilin değdiği yer
var _itme := false          # top itiliyor
var _itiyor := false        # oyuncu E'de, omuz veriyor
var _top_hazir := false     # top rampanın dibinde
var _iten := 0
var _it_yer: Node3D


## Hazır parça halatla çekilip köprünün ucuna yanaşır
func _sali_getir() -> void:
	for w in _salci:
		w.drop_tools()
		w.rig.activity = ""
	var on := _salci[0]
	on.rotation.y = -PI * 0.5 - 0.25
	on.look_target = null
	Stage.grip_hold(on, on, [Vector3(0.1, 1.02, 0.42), Vector3(-0.1, 0.96, 0.56)], -1.0, -0.12)
	var baba := Vector3(1.7, DECK_Y + 0.28, _bas_z(SECTIONS) - 0.35)      # halatın bağlı olduğu yer: köprünün ucundaki direk
	MU.direkler(self, [[Vector3(baba.x, DECK_Y - 0.1, baba.z), Vector3(baba.x, DECK_Y + 0.55, baba.z), 0.07]], Color("6a4a2c"), 182)
	var ip := Stage.rope(self, baba, on.global_position + Vector3(0, 1.0, 0), 0.4, 0.03)
	Audio.sfx("heave_shout", -10.0)
	var gecen := 0.0
	var ses := 0.0
	const SN := 6.5
	while gecen < SN:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		gecen = minf(SN, gecen + dt)
		var k := gecen / SN
		k = k * k * (3.0 - 2.0 * k)
		for i in range(SECTIONS, UZUN):
			sections[i].position.x = lerpf(SAL_X, 0.0, k)
		if is_instance_valid(ip):
			Stage.rope_to(ip, Stage.sag_points(baba, on.to_global(Vector3(0, 0.99, 0.5)), 0.05 + 0.25 * absf(sin(gecen * 2.4)), 8))
		ses -= dt
		if ses <= 0.0:      # suyu yararak gelir
			ses = 0.5
			Audio.sfx_at("wood_creak", sections[SECTIONS], -8.0, randf_range(0.7, 0.9))
			var s := sections[SECTIONS + randi() % (UZUN - SECTIONS)]
			Vfx.water_ring(self, Vector3(s.global_position.x - 1.9, 0, s.global_position.z), 0.0, 0.5, 2.0, 1.4, 0.4)
	if is_instance_valid(ip):
		ip.queue_free()
	Stage.grip_release(on)
	Audio.sfx_at("land_thud", sections[SECTIONS], -2.0, 0.7)
	player.shake(0.12)
	for i in _salci.size():      # köprü birleşti: topun yolundan korkuluğun dibine çekilirler
		var w := _salci[i]
		w.look_target = cannon
		# namlunun yanında kalacak olan geriye gelir
		Stage.walk_on_ground(w, Vector3(1.85 if i % 2 == 0 else -1.85, 0, minf(w.global_position.z, SHORE_Z + SEC_LEN * (UZUN - 1) - 2.1)), func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y, 1.4)


## İşçi topun arkasında itme sırığına geçer
func _itici(i: int, yer: Vector3, zemin: Callable) -> void:
	var w := _pushers[i]
	w.look_target = null
	if zemin.is_valid():
		await Stage.walk_on_ground(w, yer, zemin, 2.4)
	if not is_instance_valid(w):
		return
	w.reparent(cannon, true)
	var gx := -0.95 + i * 0.6      # sağdaki dördüncü yer oyuncunun
	w.position = Vector3(gx, 0.0, -1.95 - Slipway.IRGAT_GERI)
	w.rotation = Vector3.ZERO
	w.pose = "push"
	Stage.grip_hold(w, cannon, [Vector3(gx - 0.2, 0.98, -1.97), Vector3(gx + 0.2, 0.98, -1.97)], -1.0, 0.42, {"r": 0.055, "kay": Vector3(0, 0, 0.02), "it": true})
	_iten += 1


## İşçiler topu kıyıdaki yerinden rampanın dibine getirir; rampaya üç kişiyle çıkmaz
func _topu_getir(foot: Vector3) -> void:
	_it_yer = Node3D.new()
	cannon.add_child(_it_yer)
	_it_yer.position = Vector3(0.9, 0.98, -1.97)
	var zemin := func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y
	for i in _pushers.size():
		_itici(i, cannon.to_global(Vector3(-0.95 + i * 0.6, 0, -1.95 - Slipway.IRGAT_GERI)), zemin)
	while _iten < _pushers.size():
		await get_tree().process_frame
	var from := cannon.position
	var tw := create_tween()
	tw.tween_property(cannon, "rotation:y", atan2(foot.x - from.x, foot.z - from.z), 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(t: float) -> void: cannon.position = _on_ground(from.lerp(foot, t)), 0.0, 1.0, 3.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cannon, "rotation:y", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	Audio.sfx_at("heave_shout", cannon, -6.0)
	_ground_pushers(tw)
	await tw.finished
	var kt := Props.interactable(cannon, "it", Vector3(2.4, 1.5, 1.3), Vector3(0.1, 0.8, -2.1))
	kt.set_meta("no_walk", true)
	_itme = true
	_top_hazir = true
	_istem_yenile()


## Oyuncu E'yi basılı tutup dördüncü kişi olarak iter. Rampada tek başlarına çıkaramazlar; köprüde bırakırsa ağır ağır sürer.
## Top her bölümün eğikliğine yatar, kaçan bağın üstünden silkinerek geçer
func _topu_it(end: Vector3) -> void:
	var z0 := cannon.position.z
	var uz := end.z - z0
	var git := 0.0
	var hiz := 0.0
	var bol := -1
	var ses := 0.0
	var atis: Array = [[10.0, 1.0, 7.5], [22.0, -1.0, 6.0]]
	hud.set_objective(tr("UI_OBJ18_IT"), _it_yer, 0.6)
	while git < uz:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var asil: bool = GameState.autotest or (not _swimming_back and Input.is_action_pressed("interact") and (_itiyor or player.focus_id == "it"))
		if asil != _itiyor:
			_it_tut(asil)
		var on := player.global_position - cannon.global_position
		var onunde := not asil and absf(on.x) < 1.25 and on.z > 0.0 and on.z < 3.9 and on.y < 1.2      # topun önünde duran ezilmez: beklerler
		hiz = move_toward(hiz, 2.0 if asil else (0.0 if onunde or cannon.position.z < SHORE_Z + 1.5 else 0.75), dt * (6.0 if onunde else 1.5))
		git = minf(uz, git + hiz * dt)
		var z := z0 + git
		var h0 := _deck_y(z - 1.0)
		var h1 := _deck_y(z + 1.0)
		var n := clampi(int((z - SHORE_Z - 2.0) / SEC_LEN), 0, UZUN - 1) if z > SHORE_Z + 2.0 else -1
		var yat := sections[n].rotation.z if n >= 0 else 0.0
		if n != bol:
			bol = n
			Audio.sfx_at("wood_creak", cannon, -5.0, randf_range(0.7, 0.9))
			if absf(yat) > 0.05:      # gevşek bağın üstünde silkinir
				hiz *= 0.35
				player.shake(0.2)
				Audio.sfx_at("land_thud", cannon, -6.0, 0.8)
		var bk := 0.0 if git <= 0.0 else sin(git * 5.0) * 0.006
		cannon.position = Vector3(0, (h0 + h1) * 0.5 + bk + (sections[n].position.y if n >= 0 else 0.0), z)
		cannon.rotation.x = lerp_angle(cannon.rotation.x, -atan2(h1 - h0, 2.0), 1.0 - exp(-dt * 6.0))
		cannon.rotation.z = lerp_angle(cannon.rotation.z, yat, 1.0 - exp(-dt * 7.0))
		for w in _pushers:      # gövde dik, ayak kendi altındaki tahtada
			w.global_position = _on_ground(w.global_position)
			w.rotation = Vector3(-cannon.rotation.x, 0, -cannon.rotation.z)
		if asil:
			var yer := _on_ground(cannon.global_position + Vector3(0.88, 0, -2.6)) + Vector3(0, 0.05, 0)
			player.global_position = player.global_position.lerp(yer, 1.0 - exp(-dt * 9.0))
			player.velocity = Vector3.ZERO
		ses -= dt * (0.4 + hiz)
		if ses <= 0.0:
			ses = 2.2
			Audio.sfx_at("wood_creak", cannon, -7.0, randf_range(0.8, 1.0))
			if randf() < 0.3:
				Audio.sfx_at("heave_shout", cannon, -11.0)
		if not atis.is_empty() and git > float(atis[0][0]):
			_karsi_atis(float(atis[0][1]), float(atis[0][2]), false, 0.0, true)
			atis.pop_front()
	if _itiyor:
		_it_tut(false)
	_itme = false
	cannon.position = end
	hud.set_prompt("")


func _it_tut(asil: bool) -> void:
	_itiyor = asil
	player.frozen = asil
	player.free_look = asil
	if asil:
		hud.set_prompt("")
		player.hold_both(Vector3(0.72, 1.03, -1.97), Vector3(1.04, 1.03, -1.97), cannon)
	else:
		player.release_both()
		_istem_yenile()


## Köprüdeki top, bize atan surdaki topu susturur: fitil, ateş, geri tepme; bakış güllenin vurduğu mazgala döner, küçük top
## devrilir, topçusu kaçar (top ateşliyor, bakış surdan çevrilip ustaya döndüğü için vuruş hiç görülmüyordu)
func _top_atesle() -> void:
	var fast := Stage.fast()
	var agiz := cannon.to_global(Vector3(0, 1.08, 2.35))
	var falya := cannon.to_global(FALYA)
	if not fast:
		var ates := _pushers[0]
		ates.look_target = null
		_don(cannon.global_position + Vector3(0, 1.0, 0), 0.5)
		var yer := cannon.to_global(Vector3(-1.25, 0, -0.75))
		await Stage.walk_on_ground(ates, yer, func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y, 1.8, falya)
		_fitil_cubugu(ates.give_tool("handspike", {"aim": falya, "aim_world": true}))
		await get_tree().create_timer(0.35, false).timeout
		Audio.sfx("fuse_burn", -8.0)
		for k in 4:
			Vfx.sparks(self, falya, 0.8)
			await get_tree().create_timer(0.25, false).timeout
	Audio.sfx("cannon", -2.0)
	player.shake(0.4)
	if fast:
		Vfx.explosion(self, agiz, 0.8)
		return
	_namlu_atesi(agiz)
	_irkil()
	var tz := cannon.position.z
	var tep := create_tween()
	tep.tween_property(cannon, "position:z", tz - 0.5, 0.1).set_ease(Tween.EASE_OUT)
	tep.tween_property(cannon, "position:z", tz - 0.35, 0.8).set_trans(Tween.TRANS_SINE)
	_salla = 1.0
	create_tween().tween_property(self, "_salla", 0.0, 4.0)
	await get_tree().create_timer(0.18, false).timeout
	_don(SUR_TOPU + Vector3(0, -0.6, 0), 0.4)
	# Uzaktaki mazgal seçilsin diye bakış daralır, sonra eski açısına döner
	var fov0 := player.camera.fov
	create_tween().tween_property(player.camera, "fov", fov0 * 0.55, 0.5).set_trans(Tween.TRANS_SINE)
	var vur := Vector3(-0.1, 9.7, World1453.BRIDGE_W - 0.1)
	var g := Props.ball(self, 0.26, agiz, Color("b8b0a2"), Vector3.ONE, 10)
	Vfx.iz(g)
	var uc := g.create_tween()
	uc.tween_method(func(t: float) -> void: g.position = agiz.lerp(vur, t) + Vector3(0, 5.0 * t * (1.0 - t), 0), 0.0, 1.0, 0.75)
	await uc.finished
	g.queue_free()
	# Dişler, korkuluk ve yüz taşları gider: oyuk kalır, taşlar suya dökülür (duman dağılınca surda tek taş oynamamıştı)
	Audio.sfx("land_thud", -2.0, 0.5)
	SurOyuk.ac(_oyuk[0])
	Vfx.masonry(self, vur, 1.6, Vector3(0, 0.8, -1.0))
	Vfx.dust(self, vur + Vector3(0, 0.4, 0.4), 2.0)
	Vfx.dust(self, vur + Vector3(1.6, -1.0, -0.3), 1.5)
	_tas_dok(Vector3(-0.2, 9.8, World1453.BRIDGE_W + 0.2), 1.9, 9)
	var dev := _sur_top.create_tween().set_parallel()
	dev.tween_property(_sur_top, "rotation", Vector3(-0.5, 0.5, 1.25), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	dev.tween_property(_sur_top, "position", _sur_top.position + Vector3(-0.3, -0.5, 0.25), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Audio.sfx("collapse", -7.0, 1.1)
	_sur_sin()
	player.frozen = false      # oyuncu isabeti görür görmez serbest; geri kalanı o dolaşırken sürer
	_top_sonrasi()
	await get_tree().create_timer(1.5, false).timeout
	create_tween().tween_property(player.camera, "fov", fov0, 0.6).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.35, false).timeout


## Gündüz namlu ateşi: kısa parlama, ileri püsküren kirli beyaz barut dumanı (küre gibi alev ve savrulan toprak vardı: burası su üstü,
## kara duman güllenin sura vurduğu anı da örtüyordu)
func _namlu_atesi(agiz: Vector3) -> void:
	Vfx.sheet(self, agiz + Vector3(0, 0.1, 0.5), "patlama_kucuk", 8, 8, 2.6, 0.75)
	var duman := Vfx._burst(self, agiz + Vector3(0, 0, 0.4), 20, Vfx.puf(0.5, Color(1, 1, 1, 0.9)),
		Vfx._grad([Color("f2ede2"), Color("d2ccc0"), Color("b4aea4"), Color(0.66, 0.64, 0.6, 0.0)]), 3.4, Vector2(4.0, 11.0), 16.0,
		Vector3(0, 0.25, 0), Vector2(1.0, 2.4), Vector3(0, 0.04, 1).normalized())
	duman.damping_min = 3.0
	duman.damping_max = 5.0
	Vfx._burst(self, agiz, 26, Vfx.koz(0.04), Vfx._grad([Color("fff4c0"), Color("ffb040"), Color(1, 0.4, 0.1, 0.0)]),
		0.9, Vector2(9.0, 18.0), 20.0, Vector3(0, -6.0, 0), Vector2(0.8, 1.3), Vector3(0, 0.1, 1).normalized())
	Vfx.water_ring(self, Vector3(agiz.x, 0, agiz.z + 2.6), 0.0, 0.8, 5.0, 1.6, 0.4)      # basınç suyu dövür
	var isik := OmniLight3D.new()
	isik.position = agiz + Vector3(0, 0.5, 0.6)
	isik.light_color = Color("ffb050")
	isik.light_energy = 7.0
	isik.omni_range = 16.0
	add_child(isik)
	var tw := isik.create_tween()
	tw.tween_property(isik, "light_energy", 0.0, 0.5)
	tw.tween_callback(isik.queue_free)


## Top patlayınca yanındakiler geri sıçrar, büzülür, sonra vurulan mazgala bakar; gülle değince bağrışırlar
func _irkil() -> void:
	var yakin: Array = []
	for w: Node3D in _pushers + _salci + [hasan, huseyin, usta]:
		if is_instance_valid(w) and not w.has_meta("stage_walk") and w.global_position.distance_to(cannon.global_position) < 8.0:
			yakin.append(w)
	for w: Node3D in yakin:
		var uz := (w.global_position - cannon.to_global(Vector3(0, 0, 0.8))) * Vector3(1, 0, 1)
		var q := w.global_position + uz.normalized() * 0.4
		q.x = clampf(q.x, -1.9, 1.9)
		w.set("look_target", null)
		create_tween().tween_property(w, "global_position", _on_ground(q), 0.16).set_ease(Tween.EASE_OUT)
		w.get("rig").activity = "crouch"
	await get_tree().create_timer(0.85, false).timeout
	for w: Node3D in yakin:
		if is_instance_valid(w) and w.get("rig").activity == "crouch":
			w.get("rig").activity = ""
			w.set("look_target", _sur_hedef)
	await get_tree().create_timer(0.55, false).timeout
	Audio.sfx_at("heave_shout", cannon, 0.0, 1.12)
	for i in yakin.size():
		if is_instance_valid(yakin[i]):
			yakin[i].emote("cheer")
			await get_tree().create_timer(0.13, false).timeout
	Audio.sfx_at("heave_shout", cannon, -4.0, 1.25)


## Oyuktan kopan taşlar surun dibindeki suya düşer
func _tas_dok(yer: Vector3, yari: float, n: int) -> void:
	for i in n:
		var r := randf_range(0.2, 0.46)
		var t := EsyaModel.tas(self, r, yer + Vector3(randf_range(-yari, yari), randf_range(-0.7, 0.9), randf_range(-0.2, 0.3)))
		var y0 := t.position.y
		var vx := randf_range(-1.1, 1.1)
		var vy := randf_range(0.0, 3.2)
		var vz := randf_range(-3.6, -1.4)
		var p0 := t.position
		var sure := (vy + sqrt(vy * vy + 19.6 * y0)) / 9.8
		var don := Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5))
		var tw := t.create_tween()
		tw.tween_interval(randf_range(0.0, 0.22))
		tw.tween_method(func(s: float) -> void:
			t.position = p0 + Vector3(vx * s, vy * s - 4.9 * s * s, vz * s)
			t.rotation = don * s, 0.0, sure, sure)
		tw.tween_callback(func() -> void:
			Vfx.splash(self, Vector3(t.position.x, 0.05, t.position.z), 0.7 + r)
			if randf() < 0.4:
				Audio.sfx_at("splash", t, -8.0, randf_range(0.8, 1.1))
			t.queue_free())


## Surdakiler: hepsi siner; oyuğun iki yanındakiler ve topçu kaçar, ötekiler az sonra başını çıkarır
func _sur_sin() -> void:
	var yol := func(_x: float, _z: float) -> float: return 9.6
	_topcu.look_target = null
	Stage.walk_on_ground(_topcu, Vector3(2.6, 0, World1453.BRIDGE_W + 2.6), yol, 4.2)
	for w in _sur_er:
		w.set_activity("crouch")
	await get_tree().create_timer(0.7, false).timeout
	Stage.walk_on_ground(_topcu, Vector3(13.0, 0, World1453.BRIDGE_W + 2.4), yol, 4.2)
	await get_tree().create_timer(0.5, false).timeout
	for i in 2:
		_sur_er[i].set_activity("")
		Stage.walk_on_ground(_sur_er[i], Vector3(-15.0 if i == 0 else 15.0, 0, World1453.BRIDGE_W + 2.0), yol, 3.6)
	await get_tree().create_timer(4.0, false).timeout
	for i in range(2, _sur_er.size()):
		_sur_er[i].set_activity("")


## Atıştan sonrası (oyuncu serbest, usta yanına gelir): yandaki diş de çöker, işçiler geri tepen topu yeniden yerine iter
func _top_sonrasi() -> void:
	_pushers[0].drop_tools()      # bakış surdayken fitil çubuğunu bırakır
	await get_tree().create_timer(2.9, false).timeout
	var yer := Vector3(-3.7, 10.2, World1453.BRIDGE_W + 0.2)
	(_oyuk[0]["ic"] as Node3D).visible = false
	SurOyuk.ac(_oyuk[1])
	Audio.sfx("collapse", -12.0, 1.2)
	Vfx.dust(self, yer, 1.5)
	_tas_dok(yer, 0.9, 6)
	await get_tree().create_timer(1.3, false).timeout
	if phase != "done" or not is_instance_valid(cannon):
		return
	var zemin := func(px: float, pz: float) -> float: return _on_ground(Vector3(px, 0, pz)).y
	var kim: Array[Soldier] = [_pushers[2], _pushers[1]]      # arkadaki uzak yere geçer: yolları kesişmez
	for k in 2:
		kim[k].look_target = null
		Stage.walk_on_ground(kim[k], cannon.to_global(Vector3(-0.35 - k * 0.6, 0, -1.95 - Slipway.IRGAT_GERI)), zemin, 1.7, cannon.to_global(Vector3(-0.35 - k * 0.6, 0, 3.0)))
	await get_tree().create_timer(2.2, false).timeout
	while kim[0].has_meta("stage_walk") or kim[1].has_meta("stage_walk"):
		await get_tree().process_frame
	for k in 2:
		var gx := -0.35 - k * 0.6
		kim[k].rotation = Vector3.ZERO
		kim[k].pose = "push"
		Stage.grip_hold(kim[k], cannon, [Vector3(gx - 0.2, 0.98, -1.97), Vector3(gx + 0.2, 0.98, -1.97)], -1.0, 0.42, {"r": 0.055, "kay": Vector3(0, 0, 0.02), "it": true})
	await get_tree().create_timer(0.5, false).timeout
	Audio.sfx_at("heave_shout", cannon, -5.0)
	Audio.sfx_at("wood_creak", cannon, -5.0, 0.85)
	var it := create_tween()
	it.tween_property(cannon, "position:z", cannon.position.z + 0.35, 1.9).set_trans(Tween.TRANS_SINE)
	await it.finished
	Audio.sfx_at("land_thud", cannon, -9.0, 0.9)
	await get_tree().create_timer(0.4, false).timeout
	for w in kim:
		Stage.grip_release(w)
		w.pose = "stand"
		w.look_target = _sur_hedef


## Fitil çubuğu: manivelanın kalın gövdesi inceltilir (kılıç gibi okunuyordu), ucunda için için yanan fitil durur
func _fitil_cubugu(t: Node3D) -> void:
	if t == null:
		return
	for c in t.get_children():
		if c is Node3D:
			var n := c as Node3D
			n.transform = Transform3D(Basis.from_scale(Vector3(0.45, 0.45, 1.0)), Vector3.ZERO) * n.transform
	var uc := Vector3(0, 0, float(t.get_meta("len", 1.18)))
	for q: Array in [[0.034, Color("4a3a2a"), Vector3(1, 1, 2.6), -0.05, 0.0], [0.03, Color("ff7a2a"), Vector3.ONE, 0.03, 2.6]]:
		var f := Props.ball(t, float(q[0]), uc + Vector3(0, 0, float(q[3])), q[1], q[2], 8)
		if float(q[4]) > 0.0:
			f.material_override = Props.mat(q[1], float(q[4]), false, "", false)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Usta konuşmaya oyuncunun yanına gelir; oyuncu yürürse ardından gider
func _usta_gelsin() -> void:
	if Stage.fast():
		return
	usta.look_target = null
	var t := 0.0
	while t < 14.0:
		var p := player.global_position
		var u := usta.global_position
		var d := Vector2(p.x - u.x, p.z - u.z)
		if d.length() < 2.6 and not _swimming_back:
			break
		t += get_process_delta_time()
		if d.length() > 2.0 and not _swimming_back:
			var q := u + Vector3(d.x, 0, d.y).normalized() * minf(2.2 * get_process_delta_time(), d.length() - 2.0)
			q.x = clampf(q.x, -1.75, 1.75) if q.z > SHORE_Z - 1.0 else q.x
			if absf(q.z - cannon.global_position.z) < 2.6 and absf(q.x) < 1.6:      # topun yanından dolanır
				q.x = move_toward(u.x, 1.7 * (signf(u.x) if u.x != 0.0 else 1.0), 2.2 * get_process_delta_time())
			usta.set_meta("stage_walk", true)
			Stage.face(usta, q + (q - u).normalized())
			usta.global_position = _on_ground(q)
		await get_tree().process_frame
	usta.remove_meta("stage_walk")
	usta.look_target = player
	Stage.face(usta, player.global_position)


## Oyuncunun başı yumuşakça döner (perde açıkken face tek karede sıçrar)
func _don(p: Vector3, sure := 0.6) -> void:
	if Stage.fast():
		player.face(p)
		return
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(p)
	var y1 := player.rotation.y
	var x1 := player.camera.rotation.x
	player.rotation.y = y0
	player.camera.rotation.x = x0
	create_tween().tween_method(func(t: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, t)
		player.camera.rotation.x = lerpf(x0, x1, t), 0.0, 1.0, sure).set_trans(Tween.TRANS_SINE)


var _swimming_back := false
var _ring_t := 0.0

## Suya düşen Tolga (yayma P2: kararma + ışınlamaydı): suyun yüzünde sıçrama ve halkalar, kısa dalış (boğuk ses),
## yüzeye çıkış, kıyıya yüzüş (köprünün yanından, iskele başının yanındaki şeve), şevden çıkış; sonra damlayan giysi ve
## ıslak ayak izleri. Kesme yok. Varış yeri ve oynanış aynı (kıyıda, iskele başının yanında, oyuncu yeniden serbest).
func _swim_back() -> void:
	_swimming_back = true
	_islandi = false      # damlayan giysi aşağıda, bir kez
	var was := player.frozen
	player.frozen = true
	player.pinned = true
	player.velocity = Vector3.ZERO
	player.stow_hands(true)
	player.flail(1.2)
	var fall := player.global_position
	var at := Vector3(fall.x, 0.0, fall.z)
	# Halka ve damla (Vfx.water_entry'nin köpük küreleri oyuncunun kendi düşüşünde kameranın içinde dev küre oluyordu)
	Audio.sfx("splash", -2.0, 0.9)
	Vfx.water_ring(self, at, 0.0, 0.5, 2.4, 1.2, 0.55)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Vfx.water_drops(self, at + Vector3(cos(a), 0, sin(a)) * 1.2, 0.0, 5)
	player.shake(0.5)
	var eye := Player.EYE
	var surf := Vector3(fall.x, -eye + 0.22, fall.z)
	var fast := GameState.autotest and not GameState.pace
	hud.set_underwater(true)
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(fall.x, -eye - 1.0, fall.z), 0.05 if fast else 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.05 if fast else 0.35)
	tw.tween_property(player, "global_position", surf, 0.05 if fast else 0.5).set_trans(Tween.TRANS_SINE)
	await tw.finished
	hud.set_underwater(false)
	Vfx.water_ring(self, at, 0.0, 0.4, 2.2, 1.6, 0.5)
	Vfx.water_drops(self, at, 0.0, 8)
	Audio.sfx("splash", -10.0, 1.3)
	player.su_y = 0.0      # kulaç, köpük, iz: scripts/player/yuzme.gd
	player.floating = true
	# Kıyıya: iskele başının yanındaki şevin dibi (köprü korkuluklu; fıçıların yanından yüzülür)
	var sx := -1.0 if fall.x < 0.0 else 1.0
	var bx := sx * clampf(absf(fall.x), 3.4, 22.0)      # açıkta suya giren kendi hizasından çıkar
	if is_instance_valid(cannon) and cannon.position.z < SHORE_Z and absf(bx - cannon.position.x) < 2.2:
		bx = cannon.position.x + (2.4 if bx > cannon.position.x else -2.4)      # topun namlusunun dibine çıkmasın
	var bank := Vector3(bx, -eye + 0.22, SHORE_Z + 3.7)
	var mid := Vector3(sx * maxf(absf(fall.x), 3.4), -eye + 0.22, fall.z)      # önce yana: köprünün altından geçilmez
	var path: Array = [mid, bank]
	for q: Vector3 in path:
		player.face(Vector3(q.x, 0.8, q.z))
		var d := player.global_position.distance_to(q)
		if d < 0.05:
			continue
		if d > 12.0 and not fast:      # köprünün uzak ucundan: yolun ortası kısa perdede geçer (15 m'yi 1,6 sn'de yüzüyordu)
			var ilk := create_tween()
			ilk.tween_property(player, "global_position", player.global_position.move_toward(q, 3.0), 1.0)
			Audio.sfx("splash", -14.0, 1.3)
			await ilk.finished
			await hud.fade_to(1.0, 0.3)
			player.global_position = q.move_toward(player.global_position, 4.0)
			await hud.fade_to(0.0, 0.4)
			d = 4.0
		var sw := create_tween()
		sw.tween_property(player, "global_position", q, 0.05 if fast else clampf(d / 3.2, 0.3, 1.6)).set_trans(Tween.TRANS_SINE)
		await sw.finished
	# Şevden tırmanıp kıyıya çıkar (şev suya iner; ötesi kıyı zemini)
	player.floating = false
	player.su_y = INF
	var out := Vector3(bx, GROUND_Y + 0.05, SHORE_Z - 0.6)
	player.face(Vector3(out.x, 0.7, out.z - 4.0))
	var cl := create_tween()
	cl.tween_property(player, "global_position", Vector3(bank.x, 0.16, SHORE_Z + 1.6), 0.05 if fast else 0.45).set_trans(Tween.TRANS_SINE)
	cl.tween_property(player, "global_position", out, 0.05 if fast else 0.5).set_trans(Tween.TRANS_SINE)
	await cl.finished
	Vfx.water_exit(player, func(_x: float, _z: float) -> float: return GROUND_Y, 6.0, player.camera)
	player.velocity = Vector3.ZERO
	player.pinned = false
	player.stow_hands(false)
	player.frozen = was
	_swimming_back = false


## Altında kumsal var ve ona yakın (dalınacak derinlik yok)
func _dipte(p: Vector3) -> bool:
	return _kum_h.is_valid() and p.z < SHORE_Z + 6.4 and absf(p.x) < 58.0 and p.y > float(_kum_h.call(p.x, p.z)) + 0.27 - 0.35


## Köprünün ucu ilk iki bölümde kıyıya yakındır: oradan inen yüzmez, bileğine dek suda yürür. Su kenarındaki görünmez sınır
## yalnız kıyıdan suya inmeyi keser; sudan gelene açılır, Tolga kıyıya kendi ayağıyla çıkar (arada sıkışıp kalıyordu).
func _sig_su(delta: float) -> void:
	var p := player.global_position
	var yer := float(_kum_h.call(p.x, p.z)) + 0.27
	if not _sigda:
		if p.z < SHORE_Z + 0.7 or p.z > SHORE_Z + 6.4 or p.y > yer + 0.12:
			return
		_sigda = true
		_islandi = false
		for d in _kiyi_duvar:
			d.collision_layer = 0
	if p.z < SHORE_Z - 0.35 or (p.y > yer + 0.3 and player.is_on_floor()):      # kıyıya ya da köprüye çıktı
		_sigda = false
		for d in _kiyi_duvar:
			d.collision_layer = 1
		if _islandi:
			Vfx.water_exit(player, func(_x: float, _z: float) -> float: return GROUND_Y, 6.0, player.camera)
		return
	_sig_t -= delta
	if yer < 0.0 and p.y < yer + 0.12 and _sig_t <= 0.0 and (not _islandi or Vector2(player.velocity.x, player.velocity.z).length() > 0.6):
		Audio.sfx("splash", -17.0 if _islandi else -8.0, randf_range(1.2, 1.45))
		_islandi = true
		_sig_t = 0.55
		Vfx.water_ring(self, p, 0.0, 0.25, 1.2, 1.1, 0.4)
		Vfx.water_drops(self, p, 0.0, 4)


func _process(delta: float) -> void:
	_t += delta
	_sin = maxf(0.0, _sin - delta)
	if player and not _swimming_back and _kum_h.is_valid():
		_sig_su(delta)
	# Suya düşen oyuncu kıyıya döner (boşluğa düşmesin). Altında kumsal varsa dalmaz: ayağı dibe basar, yürür (birinci
	# bölümün ucunda dibe değmeden önceki karede dalış başlıyor, kamera kumun altına iniyordu)
	if player and player.global_position.y < -0.5 and not _swimming_back and not player.is_on_floor() and not _dipte(player.global_position):
		_swim_back()
	# Yüzen fıçıların çevresinde seyrek halka (su onlara değsin)
	_ring_t -= delta
	var duran := UZUN if _tam else built
	if _ring_t <= 0.0 and duran > 0:
		_ring_t = randf_range(0.7, 1.4)
		var sec := sections[randi() % duran]
		Vfx.water_ring(self, sec.global_position + Vector3(-1.3 if randf() < 0.5 else 1.3, 0, randf_range(-0.9, 0.9)), 0.0, 0.55, 1.1, 2.0, 0.22)
	if step == "cek" and phase == "build":
		_cek_isle(delta)
	if _g >= 0.0:
		_g += _g_dir * delta * 1.1
		if _g >= 1.0:
			_g = 1.0
			_g_dir = -1.0
		elif _g <= 0.0 and _g_dir < 0.0:
			_g = 0.0
			_g_dir = 1.0
		_gauge.queue_redraw()
	for i in duran:
		sections[i].position.y = sin(_t * 1.2 + i * 0.7) * 0.03 + sin(_t * 2.6 + i * 0.9) * 0.05 * _calkanti + sin(_t * 2.2 + i * 0.9) * 0.04 * _salla
	if not _tam:
		for i in range(SECTIONS, UZUN):      # yanda bekleyen parça da yüzer
			sections[i].position.y = sin(_t * 1.1 + i * 0.5) * 0.03 + sin(_t * 2.2 + i * 0.9) * 0.04 * _salla


func _draw_gauge() -> void:
	if _g < 0.0:
		return
	var vs := _gauge.size
	var r := Rect2(Vector2(vs.x * 0.5 - 200, vs.y * 0.62), Vector2(400, 18))
	_gauge.draw_rect(r.grow(3), Color(0, 0, 0, 0.5))
	_gauge.draw_rect(r, Color("2a2622"))
	_gauge.draw_rect(Rect2(r.position + Vector2(r.size.x * (_bant() - _win()), 0), Vector2(r.size.x * _win() * 2.0, r.size.y)), Color("5fcf6a"))
	var x := r.position.x + r.size.x * _g
	_gauge.draw_rect(Rect2(Vector2(x - 3, r.position.y - 6), Vector2(6, r.size.y + 12)), Color("fff3d6"))
	preload("res://scripts/ui/gosterge.gd").yazi_zemin(_gauge, ThemeDB.fallback_font, r.position + Vector2(0, -16), tr("UI_CH18_ROPE"), 17, Color("f2e6c9"), r.size.x)


func _unhandled_input(event: InputEvent) -> void:
	if _g >= 0.0 and event.is_action_pressed("interact"):
		_tie()
		get_viewport().set_input_as_handled()


func _on_focus(id: String) -> void:
	# Fıçı daha suya düşmeden halata basan oyuncunun E'si açılış sözünü geçmesin (istem yokken E söze gider)
	hud.konusurken_is = id == "lash" and phase == "build" and step in ["lash", "cek"]
	if _itme:
		hud.konusurken_is = id == "it"
		hud.set_prompt(tr("UI_PROMPT18_IT") if id == "it" and not _itiyor else "")
		return
	if phase != "build":
		hud.set_prompt("")
		return
	match id:
		"barrels":
			hud.set_prompt(tr("UI_PROMPT18_BARRELS") if step == "barrels" and _fici_hazir() else "")
		"lash":
			hud.set_prompt(tr("UI_PROMPT18_CEK") if step == "cek" else (tr("UI_PROMPT18_LASH") if step == "lash" and _g < 0.0 and _yuzuyor() else ""))
		"planks":
			hud.set_prompt(tr("UI_PROMPT18_PLANKS") if step == "planks" else "")
		_:
			if _g < 0.0:
				hud.set_prompt("")


func _on_interact(id: String) -> void:
	if phase != "build":
		return
	match id:
		"barrels":
			if step == "barrels" and _fici_hazir():
				_do_barrels()
		"lash":
			if step == "lash" and _yuzuyor():
				_start_lash()
		"planks":
			if step == "planks":
				_do_planks()


func _auto() -> void:
	var v := GameState.autotest_variant
	for i in SECTIONS:
		await get_tree().create_timer(0.1, false).timeout
		while step != "barrels" or not _fici_hazir():      # gerçek hızda: usta kalası çakar, işçiler fıçıyı getirir
			await get_tree().process_frame
		if not Stage.fast():
			player.global_position = Vector3(YIGIN_X + 1.3, DECK_Y + 0.05, _bas_z(built) - 3.2)
			player.face(_pile_barrel.global_position + Vector3(0, 0.5, 0))
			await get_tree().create_timer(0.8, false).timeout
		_on_interact("barrels")
		if i == 4 and Stage.fast():
			await get_tree().process_frame
			_cek_bitti()
		while i == 4 and not cekildi:      # gerçek hızda (--pace): gülle düşer, çift sürüklenir, halatla çekilir
			await get_tree().process_frame
		for k in 2:
			while not Stage.fast() and (step != "lash" or not _yuzuyor()):
				await get_tree().process_frame
			if not Stage.fast() and _g < 0.0:      # ikinci bağ kendiliğinden başlar
				player.global_position = Vector3(0.0, DECK_Y + 0.05, _bas_z(built) - 0.7)
				player.face(_lash_point.global_position + Vector3(0, 0.3, 0))
				await get_tree().create_timer(0.7, false).timeout
			_on_interact("lash")
			if not Stage.fast():
				await get_tree().create_timer(0.7, false).timeout
			_g_center = 0.5
			_g = 0.5
			if v == "crooked" or (v == "tape" and i < 2):
				_g = 0.95
			elif v in ["twins", "near"]:
				_g = 0.5 + 0.2          # ikizsiz bandın (0,16) dışında, ikizlinin (0,23) içinde
			await _tie()
		_on_interact("planks")


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(18, _outcome)
	await Siege.show_page(hud, 18)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(18)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW18_TITLE")
	c.nodes = [
		{"id": "build", "key": "FLOW18_BUILD", "pos": Vector2(0.5, 0.14)},
		{"id": "18.1", "key": "FLOW_18_1", "pos": Vector2(0.3, 0.36), "outcome": true},
		{"id": "18.2", "key": "FLOW_18_2", "pos": Vector2(0.7, 0.36), "outcome": true},
		{"id": "cannon", "key": "FLOW18_CANNON", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["build", "18.1"], ["build", "18.2"], ["18.1", "cannon"], ["18.2", "cannon"]]
	for k in ["build", "cannon", _outcome]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH18_STATS") % [misses, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "18.1", "crooked": "18.2", "twins": "18.1", "near": "18.2", "tape": "18.1", "captive": "18.1"}.get(v, "18.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("18", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and built == SECTIONS
	ok = ok and (hasan != null) == (v == "twins") and (taped == 3) == (v == "tape") and cekildi
	# Esir sayfası: Bizans sırasının numarası ve sayfa sırası (3/13), dosyada "esir"; sonra Büro geri alır → 19 (Bizans)
	var nxt := ""
	if v == "captive":
		ok = ok and _captive and page.get("captive", false) and Siege.number("res://scenes/chapter18.tscn") == Siege.number_of(18, "B") \
			and Siege.index_of(18) == Siege.index_of(17) + 1 and Siege.page_total() == Siege.chapters("B").size()
		nxt = Siege.next_path(18)
		ok = ok and nxt == "res://scenes/chapter19.tscn" and Siege.side() == "B" and not Siege.captive(18) \
			and int(GameState.flags.get("siege_detour_back", 0)) == 19
	else:
		ok = ok and not _captive and not page.get("captive", false)
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=18 variant=%s outcome=%s built=%d misses=%d taped=%d twins=%s captive=%s next=%s" % ["PASS" if ok else "FAIL", v,
		_outcome, built, misses, taped, hasan != null, _captive, nxt.get_file()])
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
	phase = "build"
	for i in 3:
		step = "barrels"
		_do_barrels()
		lashes = 2
		sections[built].get_node("Rope").visible = true
		_do_planks()
	_do_barrels()
	player.global_position = Vector3(0.6, DECK_Y + 0.05, SHORE_Z + 2.0 + SEC_LEN * 2.6)
	await get_tree().create_timer(0.8, false).timeout
	player.face(_lash_point.global_position + Vector3(0, 0.3, 0))
	_g = 0.3
	_g_center = 0.55
	_gauge.visible = true
	await _shot("c18_01_lash.png")
	_g = -1.0
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(9.0, 4.0, SHORE_Z - 6.0)
	cv.look_at(Vector3(0, 0.5, SHORE_Z + 10.0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot("c18_cover.png")
	get_tree().quit()
