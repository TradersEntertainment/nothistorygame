extends Node3D
## Bölüm 37 (yalnız Osmanlı tarafı) — İlk Hücum (Tolga · 18 Nisan 1453 gecesi, Mesoteichion). docs/OTTOMAN_NEW_B.md §1.
##
## Bir haftalık bombardımandan sonra Sultan dış surun yıkılan yerine örülen barikata ilk büyük gece hücumunu emreder.
## Giustiniani'nin adamları dört saat dayanır, hücum püskürtülür. Tolga Urban'ın kâtibidir; bu gece azaplarla gider.
##   0. Batarya: Urban ve Azap Bölükbaşı Turgut; zili al (E).
##   1. Zil ve kalkan: davulla zili çal (RowMeter, Space; 16 vuruş). Ok yaylımında C basılı: hasır kalkan başın üstünde.
##   2. Kalas köprü: kalası ekiple hendeğe taşı, indir (E); üstünden ilk sen geç (BalanceMeter, A/D). Düşersen hendeğin
##      dibinden karşı duvara tırman (Space ile tutun, nefes).
##   3. Barikat: beş fıçıya kanca at (nişan + E), hep birlikte çek (Space ritmi; kaçarsa savunan ipi keser). Taş ve
##      tüfekçi. İkinci fıçıdan sonra gedikten Cenevizliler çıkar (WaveRunner). Tespit: barikatın üstünde Giustiniani.
##   4. Geri: yaralı azabın hasır kalkanını ipinden çek (W; ip kayınca E), ateş çömleklerinin birikintilerinden kaçın.
##   37O.1 Barikat yer yer söküldü (≥3 fıçı) · 37O.2 Barikat çizik almadı
##   --autotest[=lose]   (varsayılan: 37O.1; =lose: geç vurur, kalastan bir kez düşer, düelloyu kaybeder)

const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const BEATS := 16
## Eski setin (LandWalls) sayıları. Yeni sette (TAŞIMA-6) ovadakiler SurSet.ova_ofs ile yeni ovaya iner (aralarındaki
## mesafeler aynı), kalas setin kalas geçidine (x −17,9: parateikhion yalnız geçişlerde açık, poternanın önü) taşınır;
## barikatın çevresindekiler gediğin dış yüzüne (moloz sırtı) göre konur. Süreler (BEATS, STOCKADE_TIME, düello sınırı) aynı.
const MARCH_FROM_E := Vector3(-9.0, 0.0, 74.0)
const MARCH_TO_E := Vector3(-9.0, 0.0, 41.5)
const PLANK_X_E := -9.0
const PLANK_PILE_E := Vector3(-12.5, 0.0, 44.0)
const EDGE_Z_E := 37.0
const FAR_Z_E := 19.4
const BARRELS := 5
const STOCKADE_TIME := 180.0
const DRAG_FROM_E := Vector3(-9.0, 0.0, 39.5)
const DRAG_TO_E := Vector3(-9.0, 0.0, 68.0)
const SHIELD_REST := Vector3(-0.45, -1.5, -0.3)    # sırtta (görüş dışında)
## Geri dönüş anahtarı (karar 13): true → eski set (LandWalls); komut satırında --eskisur ya da --eskisur=37o
const ESKI_SUR := false
var sur: SurSet
var MARCH_FROM := MARCH_FROM_E
var MARCH_TO := MARCH_TO_E
var PLANK_X := PLANK_X_E
var PLANK_PILE := PLANK_PILE_E
var EDGE_Z := EDGE_Z_E
var FAR_Z := FAR_Z_E
var DRAG_FROM := DRAG_FROM_E
var DRAG_TO := DRAG_TO_E
## Ova kaydırması (yeni sette (0; −3,55; 10,6)); kalasın üstü / ovanın düzü (eski 0)
var O := Vector3.ZERO
var PLANK_Y := 0.0
## Barikat fıçılarının z'si (eski BREACH.z + 1,6 = 16,6: dış yüzün 0,6 m dışı, moloz sırtı) ve kanca atılan yer
var BARREL_Z := 16.6
var SPOT_Z := 22.6
## Setin kalas köprüsü (yeni; SurOyunParca.KalasKopru): ekip kalası indirince takılır
var _kalas_kopru: Node3D

var walls: LandWalls
var gun: Node3D
var player: Player
var hud: Hud
var meter: RowMeter
var balance: BalanceMeter
var cam: TespitCam
var assault: Assault
var urban: Person
var turgut: Person
var giust: Person
var wounded: Soldier
var squad: Array[Soldier] = []
var drummer: Soldier
var phase := "intro"
var _outcome := ""
var _photo := ""
var beats_good := 0
var beats_done := 0
var arrows := 0
var falls := 0
var barrels_down := 0
var cuts := 0
var _lose_cekis := 0          # test "lose": çekiş sayacı (her dördün ilki kaçar)
var stone_hits := 0
var slips := 0
var _hizir := false
var burns := 0
var gunner_shots := 0
var gunner_dodged := 0
var _duel_won := true
var _shield: Node3D
var _cymbal: Node3D
var _cym_l: Node3D          # sol eldeki zil: kalkan kalkınca iner (sol el kalkanı tutar; üç el olmasın)
var _cym_r: Node3D
const KALKAN_TUT := Vector3(0, -0.02, -0.11)      # kalkanın iç yüzündeki tutamak (kalkan yereli)
var _cam_children := 0      # zil verilmeden önce kameradaki düğüm sayısı (test: sonra eşya kalmamalı)
var trespass: Trespass
var _plank: Node3D
var _plank_carried: Node3D
var _barrels: Array[Node3D] = []
var _hook: Node3D
var _hook_target := -1
var _pull := 0
var _bal := 0.0
var _t := 0.0
var _strokes: Array = []      # RowMeter.stroke (oyuncu Space ya da test botu): sırayla işlenir
var _shield_up := false
## "Hep birlikte çek" (yayma P6): kancanın ipini oyuncuyla birlikte tutan üç azap (Bölüm 2'nin halatçıları gibi: iki
## el ipte, ayaklar zeminde, herkes kendi adımıyla). İp: fıçıdan azapların ellerinden oyuncunun iki eline.
var _haulers: Array[Soldier] = []
var _haul_far: MeshInstance3D
var _haul_near: MeshInstance3D
var _haul_held := false
var _sallying := false
var _haul_from := Vector3.ZERO
const HAUL_L := Vector3(-0.05, -0.14, -0.52)
const HAUL_R := Vector3(0.05, -0.3, -0.45)
## Ellerdeki yakın ip kameranın çerçevesinde kurulur (baş sallanınca ağ yeniden kurulmaz); uzak parçanın son ucu
var _near_root: Node3D
var _far_join := Vector3.INF


func _ready() -> void:
	GameState.snapshot(37)
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.hands_free = true      # açılışta el boş (yayma P6: elde koli bandı/leblebi dikiliyordu); çantadan seçilebilir
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	hud.add_child(meter)
	meter.stroke.connect(func(good: bool): _strokes.append(good))
	balance = BalanceMeter.new()
	balance.label_text = tr("UI_OBJ37O_CROSS")
	balance.visible = false
	hud.add_child(balance)
	balance.place_bottom()
	sur = SurSet.sec("37o", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 0.0           # 18 Nisan: hendek henüz dolmadı (ilk hücum)
		ss.kalas = false         # kalas köprüyü bölük getirir (_plank_phase): inince takılır
		walls = ss
		_yeni_yerlesim()
	add_child(walls)
	if not sur.eski_mi:
		_kalas_kopru = (walls as SurSetSahne).kesim["parca"].get("kalas")
	walls.set_repair(4)                 # erken barikat: fıçı, kalas, toprak
	gun = walls.build_great_gun()
	if not sur.eski_mi:      # hendeğin dolgusu ve kıyısı ova toprağıyla (düz gri plaka gibi duruyordu; 22 ve 26 ile aynı)
		load("res://scripts/level/savas_alani.gd").hendek.call_deferred(walls)
	_build_field()
	_build_people()
	# Barikatın ardı (peribolos) boş değil: taş ve su taşıyan, gedik ağzında kalkan kalkana duran savunucular. Oyuncu
	# barikattan içeri atlarsa uyarılır, savunucular üstüne koşar, yakalanıp dışarı atılır (Trespass)
	var bx := BattleExtras.new()
	bx.side = "byz"
	add_child(bx)
	bx.hit_every = 0.0
	if sur.eski_mi:
		bx.populate(Vector3(-16.0, 0, 7.0), Vector3(16.0, 0, 7.0), 5.0, 8, 0, 8, 3718)
	else:
		# Yeni peribolos (z 2,4–10,6): eski şerit (z 7 ± 2,5) iç kulenin (x 0,2…9,2, z ≤ 8) ve deponun (x −11,5, z 4,2)
		# içinden geçiyordu (VISAUDIT sunk: depo toprak yığınında koşan). Şerit dış surun dibine yakın, kule ve deponun önünde.
		# Gedik ağzındaki kalkan kümesi (n_wall; BattleExtras'ta sabit LandWalls.BREACH − 3,2 = z 11,8) kurulmaz: yeni setin
		# moloz sırtı (y 1,3) kanca yerinden gövdelerini örtüyor, yalnız baş üstü kalkanlar görünüp havada disk gibi duruyordu
		# (kare c37o_yeni an_04). Eskide de bu küme ovadan görünmüyordu.
		var zl := sur.peribolos().end.y - 1.7
		bx.populate(Vector3(-16.0, 0, zl), Vector3(16.0, 0, zl), 2.2, 8, 0, 0, 3718)
		_moloz_etek()
		# Meşalenin dibinden geçenin yüzü ve gömleği yanıp düz kalıyordu: iç meydanın meşaleleri biraz kısık, ışığı daha yaygın
		for l in walls.lights:
			if l is OmniLight3D and (l as OmniLight3D).global_position.z < sur.peribolos().end.y + 1.0 and l.has_meta("base"):
				l.set_meta("base", float(l.get_meta("base")) * 0.62)
				(l as OmniLight3D).light_energy *= 0.62
				(l as OmniLight3D).omni_range += 1.5
	trespass = Trespass.attach(self, player, hud, func(p: Vector3) -> bool: return p.z < (LandWalls.OUTER_Z0 if sur.eski_mi else sur.dis_sur_z0()) - 0.3,
		_stockade_spot, Vector3(6.0, 0.0, 2.0))
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Gedik molozunun eteği iç meydanın toprağına keskin, köşeli bir çizgiyle bitiyordu: çizgi boyunca dökülmüş kırık taş, çakıl ve
## kenarı eriyen toz lekeleri. Yalnız görünüş.
func _moloz_etek() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3737
	var pb := sur.peribolos()
	var h := func(x: float, z: float) -> float: return maxf(sur.moloz_y(x, z), 0.0)
	var kenar: Array = []
	for iz in int(pb.size.y / 0.3):
		var z := pb.position.y + iz * 0.3
		var son := false
		for ix in 160:
			var x := -8.0 + ix * 0.1
			var ic: bool = sur.moloz_y(x, z) > 0.035
			if ic != son and ix > 0:
				kenar.append([Vector3(x, 0, z), -1.0 if ic else 1.0])
			son = ic
	var tas: Array = []
	var leke: Array = []
	var cakil: Array = []
	for k: Array in kenar:
		var p: Vector3 = k[0]
		for i in 2:
			leke.append(p + Vector3(rn.randf_range(-0.7, 0.7), 0, rn.randf_range(-0.3, 0.3)))
		for i in 5:
			cakil.append(p + Vector3(float(k[1]) * (rn.randf_range(-0.5, 0.35) + pow(rn.randf(), 2.0) * 1.3), 0, rn.randf_range(-0.3, 0.3)))
		if rn.randf() < 0.75:
			var q := p + Vector3(float(k[1]) * (rn.randf_range(-0.45, 0.2) + pow(rn.randf(), 2.0) * 1.1), 0, rn.randf_range(-0.2, 0.2))
			q.y = float(h.call(q.x, q.z)) - 0.02
			tas.append([q, rn.randf_range(0.07, 0.24), rn.randf() < 0.25])
	if kenar.is_empty():
		return
	var kok := Node3D.new()
	kok.name = "MolozEtek"
	add_child(kok)
	Nature._scatter_at(kok, "camp_mud", leke, 3738, h)
	Nature._scatter_at(kok, "pebble", cakil, 3739, h)
	Moloz.serp(kok, tas, rn, "MolozEtek_Tas")


# ================================================================ yerleşim

## Yeni setin sayıları (TAŞIMA-6). Ova: eski koordinat + ova kaydırması (yürüyüş 32,5 m, kalas yığını ↔ kıyı, sürükleme
## 28,5 m aynı). Kalas: setin kalas geçidi (x −17,9; eski −9): yürüyüş, kalas yığını ve sürükleme aynı x farkıyla kayar.
## Hendek 16 × 2,9 → 20 × 6: kıyı (EDGE_Z) uzak yakanın 1 m ötesi (eski de öyle), karşı uç (FAR_Z) yakın yakanın 0,6 m berisi
## (eski de öyle). Barikat: eski fıçılar dış yüzün 0,6 m dışında, moloz sırtındaydı; yeni de öyle (dış yüz z 16,6 → 17,2).
## Kanca atılan yer fıçılardan eskisi gibi 6 m (moloz yamacının ortası, terasın üstü).
func _yeni_yerlesim() -> void:
	O = sur.ova_ofs()
	for g: Dictionary in sur.gecisler():
		if String(g["tur"]) == "kalas":
			PLANK_X = float(g["x"])
	var dx := PLANK_X - PLANK_X_E
	var kx := Vector3(dx, 0, 0)
	# yürüyüş eski x'inde (kalasla birlikte −8,9 kaydırınca başı yeni setin x −24'teki batarya yuvasının dibine düşüyordu:
	# kare c37o_yeni_tur1/an_01); kalas yığını yürüyüşün sonu ile kalasın arasında (yürüme 8,3 + 5,5 m; eski 4,3 + 7,5)
	MARCH_FROM = MARCH_FROM_E + O
	MARCH_TO = MARCH_TO_E + O
	PLANK_PILE = Vector3(PLANK_X + 1.0, 0.0, PLANK_PILE_E.z) + O
	# 4,5 m doğuda: yaralı, kalas yığınının ve kayanın içinden sürükleniyordu
	DRAG_FROM = DRAG_FROM_E + O + kx + Vector3(4.5, 0, 0)
	DRAG_TO = DRAG_TO_E + O + kx + Vector3(4.5, 0, 0)
	EDGE_Z = sur.hendek_z1() + (EDGE_Z_E - 36.0)
	FAR_Z = sur.hendek_z0() + (FAR_Z_E - 20.0)
	PLANK_Y = sur.ova_y()
	BARREL_Z = sur.dis_sur_z1() + 0.6
	SPOT_Z = BARREL_Z + (22.6 - 16.6)


## Eski/yeni ortak zemin: dışarıdaki görünen zemin (eski LandWalls.outside_y)
func _out_y(x: float, z: float) -> float:
	return LandWalls.outside_y(x, z) if sur.eski_mi else sur.dis_zemin_y(x, z)


func _on_rubble(p: Vector3) -> Vector3:
	return LandWalls.on_rubble(p) if sur.eski_mi else sur.on_rubble(p)


## Barikatın ortası (eski BREACH + (0, 0, 1,6): fıçı sırasının ortası); bakış hedefleri bunun üstüne
func _barikat_orta() -> Vector3:
	return LandWalls.BREACH + Vector3(0, 0, 1.6) if sur.eski_mi else Vector3(0.0, sur.moloz_y(0.0, BARREL_Z), BARREL_Z)


## Kalasın karşı ucundaki zemin (eski: düz 0; yeni: terasın parateikhion açıklığı)
func _far_y() -> float:
	return 0.0 if sur.eski_mi else sur.dis_zemin_y(PLANK_X, FAR_Z - 0.4)


## Dış surun ova yüzü ve sur yolu (taş, çömlek, okun geldiği yer)
func _sur_ust_y() -> float:
	return LandWalls.OUTER_H if sur.eski_mi else sur.dis_yol_y()


func _sur_dis_z() -> float:
	return LandWalls.OUTER_Z1 if sur.eski_mi else sur.dis_sur_z1()


func _build_field() -> void:
	# Ova yürünür; sınır yok (ötesi dünyanın ovası ve ordugâhı, WorldWalk). Hendeğe düşülebilir (oyunun parçası).
	var pad := Props.solid(self, Vector3(84, 1.2, 76), Vector3(0, -0.6, 74.0) + O, Color("3a3e2a"))
	pad.get_child(0).visible = false
	if sur.eski_mi:
		# Hendeğin iki duvarı katı ve görünür: düşen oyuncu tutunup tırmanır (Traversal)
		# (gediğin önündeki moloz dili hariç: orada yamaç). Yeni sette hendeğin kendi taş duvarları var.
		for spec: Array in [[36.0, -32.0, 32.0], [20.2, -32.0, -LandWalls.TONGUE_W * 0.5], [20.2, LandWalls.TONGUE_W * 0.5, 32.0]]:
			var z: float = spec[0]
			var w := Props.solid(self, Vector3(spec[2] - spec[1], 3.0, 0.5), Vector3((spec[1] + spec[2]) * 0.5, -1.5, z), Color.WHITE)
			Props.set_pattern(w, LandWalls.C_STONE.darkened(0.3), "ashlar")
	else:
		# Kalastan düşen hendeğin dibinden çıkar (sahibin 6. kararı: hendek 20 × 6 kalır, düşmenin cezası 2× olmaz): eskide
		# 2,9 m'lik duvara tutunup çıkılıyordu; 6 m'lik taş yüze tırmanış nefesi ve süreyi iki katına çıkarırdı. Kalasın iki
		# yanında hendeğin iç (sur) yüzüne dayalı birer hücum merdiveni (azapların getirdiği; W ile tırmanılır).
		var dip := sur.hendek_dip_y()
		var boy := (sur.teras_y() + 0.12 - dip) / cos(deg_to_rad(15.0)) + 0.7
		for sx: float in [-2.3, 2.3]:
			var lad := Ladder.new(boy, 15.0, Color("6a4a2c"))
			lad.position = Vector3(PLANK_X + sx, dip, sur.hendek_z0() + (boy - 0.7) * sin(deg_to_rad(15.0)) + 0.1)
			add_child(lad)
			_hendek_merdiven[signf(sx)] = lad.position
	Scenery.ground_detail(self, Rect2(-30.0, 37.5 + O.z, 60.0, 70.0), 380, func(_x: float, _z: float) -> float: return O.y, Color("2e3a24"), 3701)
	# Kalas yığını (ekip buradan alır)
	for k in 3:
		# ASCI 44: 16,5 m'lik üç düz kutuydu; ikişer boy kalas, uçları kademeli
		for s: float in [-1.0, 1.0]:
			var tahta := Node3D.new()
			# ikisi yan yana yerde, biri üstlerinde (basamak gibi havada duruyorlardı)
			tahta.position = PLANK_PILE + Vector3([0.0, 0.47, 0.25][k] + s * 0.03, [0.06, 0.06, 0.165][k], s * (4.2 + 0.18 * (k % 2)))
			tahta.rotation_degrees.y = s * (1.0 - k) * 0.8
			add_child(tahta)
			Props.box(tahta, Vector3(0.4, 0.1, 8.0), Vector3.ZERO, Color("6a4a2c"))
			EsyaModel.k38(tahta, "esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"})
	Props.interactable(self, "plank", Vector3(2.2, 1.4, 4.0), PLANK_PILE + Vector3(0.5, 0.7, 0))
	Props.interactable(self, "edge", Vector3(3.0, 1.8, 1.6), Vector3(PLANK_X, PLANK_Y + 0.9, EDGE_Z + 0.4))
	# Barikatın fıçıları (gediğin moloz tepesinde, toprak dolu)
	for i in BARRELS:
		var p := _on_rubble(Vector3(-2.8 + i * 1.4, 0, BARREL_Z))
		var b := Node3D.new()
		b.position = p
		add_child(b)
		Mutfak.fici(b, Vector3.ZERO, i * 67.0, 1.16)      # ASCI 44: silindir ve disklerdi
		_barrels.append(b)
	# Ordu: sancaklı bölükler, bataryalar, surda savunanlar (gece)
	assault = Assault.new()
	assault.sur = null if sur.eski_mi else sur
	assault.night = true
	assault.keep = Rect2(-40.0, 36.4 + O.z, 80.0, 72.6)
	# Yeni sette dış surun dişleri insan boyu: Assault'un sur yolundaki savunanları ovadan görünmüyordu (kare c37o_yeni_tur1
	# an_02: sur tepesi boş; eskide kalabalık). 22o'nun kalıbı: Garrison "dense" mazgallara da dizer.
	assault.with_defenders = sur.eski_mi
	add_child(assault)
	assault.build_calm()
	if not sur.eski_mi:
		Garrison.land_walls(self, [], [], [], 3710, 47.0, true, true, false, sur)
	# Hendekte ve sur dibinde daha önceki günlerin ölüleri yok: ilk hücum. Yalnız gülle çukurları ve moloz.
	for x in [-20.0, -14.0, 6.0, 14.0, 22.0]:
		walls.lights.append(Night.torch(self, Vector3(x, 0, 46.0 + fmod(absf(x), 3.0)) + O))
	# Urban'ın bataryası: topçu ateşi ve Turgut'un yanında meşale (açılış lacivert karanlıktaydı, yüzler okunmuyordu)
	var ats := gun.position + Vector3(8.2, 0, 4.9)
	walls.lights.append(Night.campfire(self, ats, 0.85))
	Mutfak.ates_basi(self, ats, atan2(2.5, -5.0), 371, 3)
	walls.lights.append(Night.torch(self, gun.position + Vector3(-1.1, 0, 10.7), 2.2))


func _build_people() -> void:
	urban = Person.new({"coat": Color("6a4a2c"), "pants": Color("3a2a1e"), "hat": "kalpak", "face": "urban", "mustache": true, "beard": true,
		"hair": Color("8a5a2a"), "apron": Color("4a3020"), "skin": Color("e8b894")})
	urban.set_meta("spk", "SPK_URBAN")
	urban.position = gun.position + Vector3(4.8, 0, 4.4)
	add_child(urban)
	urban.look_target = player
	turgut = Person.new({"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true,
		"skin": Color("c89070")})
	turgut.set_meta("spk", "SPK_AZAPBASI")
	turgut.position = gun.position + Vector3(0.6, 0, 11.0)
	turgut.rotation.y = PI
	add_child(turgut)
	turgut.look_target = player
	Props.interactable(turgut, "turgut", Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))
	giust = Person.new({"face": "giustiniani", "coat": Color("8a8e96"), "pants": Color("3a3a40"), "hat": "condottiero",
		"beard": true, "skin": Color("e0b08a")})
	giust.set_meta("spk", "SPK_GIUST")
	giust.position = LandWalls.on_rubble(LandWalls.BREACH + Vector3(0.4, 0, -0.6)) if sur.eski_mi else sur.on_rubble(sur.gedik() + Vector3(0.4, 0, -0.6))
	giust.visible = false
	add_child(giust)
	# Talim (41o) oynandıysa sürüklenen yaralı Hızır'dır (talimdeki mavi dolama); akıbeti çekişe bağlı (hizir_fell)
	_hizir = Siege.outcome(41) != ""
	wounded = Soldier.new(Color("2f5fa8") if _hizir else Color("b3262d"), "stand", "azap")
	wounded.set_meta("spk", "SPK_AZAP")
	wounded.visible = false
	add_child(wounded)
	# Bölük: altı azap ve davulcu (yürüyüşte oyuncunun çevresinde)
	for i in 6:
		var s := Soldier.new([Color("b3262d"), Color("8a6a4a"), Color("6a4a3a")][i % 3], "stand", "azap" if i % 2 == 0 else "bork")
		if i == 0:
			s.set_meta("spk", "SPK_SOLDIER")      # "Oklar! Kalkanlar yukarı!" diyen bölük eri
		s.visible = false
		add_child(s)
		squad.append(s)
	drummer = Soldier.new(Color("b3262d"), "stand", "bork")
	drummer.visible = false
	add_child(drummer)
	# Davul göğüste (eskiden sırtta asılıydı, önüne boşluğa vuruyordu); ses oyuncunun zil vuruşlarıyla çalınır
	DrumBeat.attach(drummer, Color("8a5a2a"), false)


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH37O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH37O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.global_position = gun.position + Vector3(3.2, 0.05, 7.4)      # Urban'ın 3.4 m önü (5.7 m öteden konuşuyordu)
	urban.face_toward(player.global_position)
	player.face(urban.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı); ziller gelince iki el zillere geçer
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_NIHAT", "D37O_N_01")
	# Urban'ın sözleri oyuncu serbestken söylenir (bataryada, düşme yok)
	player.frozen = false
	# Tarih Defteri: ikisi bataryada (ateşin ardı, Turgut'un arkası), biri kalas yığınının yanındaki meşalenin dibinde.
	# Oyuncu yalnız buralarda serbest dolaşır (zil alınana ve kalas kalkana dek süre yok).
	Lore.scatter(self, "37o", [gun.position + Vector3(10.6, 0, 8.4), PLANK_PILE + Vector3(-2.2, 0, 3.0), gun.position + Vector3(-4.6, 0, 11.6)])
	hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_URBAN"), urban, 1.9)
	hud.say_chain([["SPK_TOLGA", "D37O_T_01"], ["SPK_URBAN", "D37O_U_01"], ["SPK_TOLGA", "D37O_T_U1"], ["SPK_URBAN", "D37O_U_02"]])
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true
	await _cymbal_take()
	await _march()
	await _plank_phase()
	await _stockade()
	await _drag()
	await _dawn()
	await _end_chapter()


## 0. Turgut zili uzatır: E ile alınır
var _took_cymbal := false


func _cymbal_take() -> void:
	phase = "cymbal"
	player.face(turgut.global_position + Vector3(0, 1.5, 0))
	# Talim (41o) oynandıysa Turgut kâtibi tanır: Hızır'ı yendiyse öne, dayak yediyse arkasına alır
	var o41 := Siege.outcome(41)
	await hud.say("SPK_AZAPBASI", "D37O_AB_01_T1" if o41 == "41O.1" else ("D37O_AB_01_T2" if o41 == "41O.2" else "D37O_AB_01"))
	await hud.say("SPK_TOLGA", "D37O_T_02")
	player.frozen = false
	hud.set_objective(tr("UI_OBJ37O_CYMBAL"), turgut.global_position + Vector3(0, 2.0, 0))      # iş zili almak; hedef "Urban'ın bataryasına git" diyordu
	while not _took_cymbal:
		await get_tree().process_frame
		if GameState.autotest:
			_on_interact("turgut")
	hud.set_objective("")
	player.frozen = true


func _give_cymbal() -> void:
	_took_cymbal = true
	var gercek := EsyaModel.K38 and EsyaModel.acik() and EsyaModel.var_mi("esya/el/esya_zil")
	player.show_remote(gercek)            # iki el zillerde: sağ eldeki eşya cebe (gerçek zilde sağ el de zilin kayışında)
	_cam_children = player.camera.get_child_count()
	_cymbal = Node3D.new()
	_cymbal.position = Vector3(0.0, -0.4, -0.7)
	player.camera.add_child(_cymbal)
	# İki zil, yüzleri bize dönük, iki elde (birbirine çarpar). Sol zil ayrı düğümde: kalkan kalkınca iner
	for sx: float in [-0.2, 0.2]:
		var hand := Node3D.new()
		_cymbal.add_child(hand)
		if sx < 0.0:
			_cym_l = hand
		else:
			_cym_r = hand
		Props.cyl(hand, 0.11, 0.015, Vector3(sx, 0, 0), Color("d8b040"), Vector3(80, 0, sx * 120.0), 16)
		Props.ball(hand, 0.03, Vector3(sx, 0.0, 0.01), Color("8a6a2a"), Vector3.ONE, 6)
		EsyaModel.k38_el(hand, "zil", _zil_yer(sx))      # G38
	Props.strip_outlines(_cymbal)
	_zil_tut(false)
	Audio.sfx("kick_metal", -10.0, 1.6)


## Gerçek zilin yeri: çukur yüzler birbirine bakar, kubbe ve kayış dışarıda ve biraz bize dönük; kayış dik (yumruk sarar)
func _zil_yer(sx: float) -> Transform3D:
	var y := Vector3(signf(sx) * 0.8, 0.12, 0.58).normalized()
	var x := (Vector3.UP - y * y.y).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), Vector3(sx, 0, 0))


## İki yumruk zillerin kayışında; kalkan kalkıkken sol yumruk kalkanın tutamağında
func _zil_tut(kalkan: bool) -> void:
	if _cym_l == null or not _cym_l.has_node("GModel"):
		return
	var l := _cymbal.transform * _cym_l.transform * _zil_yer(-0.2)
	var r := _cymbal.transform * _cym_r.transform * _zil_yer(0.2)
	var lp := l * Vector3(0, 0.085, 0)
	var le := l.basis.x
	if kalkan and _shield:
		lp = _shield.transform * KALKAN_TUT
		le = _shield.basis.x
	player.iki_tut(lp, le, r * Vector3(0, 0.085, 0), r.basis.x)


## 1. Davulla zil, ok yaylımında kalkan. Her iyi vuruşta bölük 0,6 m … (16 vuruşta kıyıya)
func _march() -> void:
	phase = "march"
	await hud.fade_to(1.0, 0.5)
	_ok_kalip_kur()
	player.global_position = MARCH_FROM + Vector3(0, 0.05, 0)
	player.face(Vector3(0, 4.0, 15.0))
	_place_squad(MARCH_FROM)
	for s in squad:
		s.visible = true
	drummer.visible = true
	await hud.fade_to(0.0, 0.5)
	await hud.say("SPK_AZAPBASI", "D37O_AB_02")
	# Hasır kalkan sırtta asılı (görünmez); C basılıyken sol kola alınır ve başın üstüne kalkar, sol zil iner
	_shield = Node3D.new()
	_shield.position = SHIELD_REST
	_shield.visible = false
	player.camera.add_child(_shield)
	Props.cyl(_shield, 0.42, 0.05, Vector3.ZERO, Color("c8a868"), Vector3(80, 0, 0), 14)
	Props.ring(_shield, 0.3, 0.42, Vector3(0, 0, 0.01), Color("8a6a3a"), Vector3(80, 0, 0))
	Props.strip_outlines(_shield)
	# G38: gerçek kalkan (ön yüz modelde +X; kalkınca yukarı bakar, tutamağı bize)
	EsyaModel.k38(_shield, "silah/silah_kalkan_osm2", {"e": [Vector3(0, 0, -1), Vector3(0.174, 0.985, 0)], "k": Vector3(1, 0, 0), "y": "merkez",
		"kutu": AABB(Vector3(-0.42, -0.406, -0.341), Vector3(0.84, 0.84, 0.84))})
	hud.set_objective(tr("UI_OBJ37O_BEAT") % [0, BEATS])
	_strokes.clear()
	meter.enabled = true
	var at := MARCH_FROM
	var warn := -1.0
	var next_volley := 4.5
	var t := 0.0
	var lose := GameState.autotest_variant == "lose"
	while beats_done < BEATS:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var shield_up := Input.is_action_pressed("dive") or (GameState.autotest and warn >= 0.0)
		_shield.position = _shield.position.lerp(Vector3(-0.1, 0.18, -0.55) if shield_up else SHIELD_REST, minf(1.0, dt * 10.0))
		_shield.rotation.x = lerpf(_shield.rotation.x, deg_to_rad(-80.0) if shield_up else 0.0, minf(1.0, dt * 10.0))
		_shield.visible = _shield.position.distance_to(SHIELD_REST) > 0.12
		if _cym_l:
			_cym_l.position.y = lerpf(_cym_l.position.y, -0.75 if shield_up else 0.0, minf(1.0, dt * 12.0))
		# Sol el: kalkan kalkınca kalkanı, inince sol zili tutar (zil ve kalkan elsizdi)
		if _cym_l and _cym_l.has_node("GModel"):
			_zil_tut(shield_up)
		else:
			player.free_hold = (_shield.position + Vector3(-0.12, -0.12, 0.06)) if shield_up else Vector3(-0.2, -0.4, -0.66)
		# Kalkan havadayken vuruş sayılmaz (38O'daki gibi): "kalkanı kaldır" denirken her vuruş kötü sayılıp azar yiyordu
		if Input.is_action_just_pressed("jump") and not shield_up:
			meter.press()
		_shield_up = shield_up
		if _strokes.size() > 0:
			var good: bool = _strokes.pop_front() and not shield_up
			if GameState.autotest and lose and beats_done % 3 != 0:
				good = false
			beats_done += 1
			_strike(good)
			if good:
				beats_good += 1
				at = at.move_toward(MARCH_TO, (MARCH_FROM.z - MARCH_TO.z) / BEATS)
				if beats_good % 5 == 0:
					hud.bark("SPK_AZAPBASI", "D37O_AB_BEAT_OK", 2.2)
			else:
				at = at.move_toward(MARCH_TO, (MARCH_FROM.z - MARCH_TO.z) / BEATS * 0.5)
				hud.bark("SPK_AZAPBASI", "D37O_AB_BEAT_BAD", 2.0)
			hud.set_objective(tr("UI_OBJ37O_BEAT") % [beats_good, BEATS])
		# Bölük ve oyuncu ritimle ilerler
		var p := player.global_position
		player.global_position = Vector3(p.x, p.y, move_toward(p.z, at.z, dt * 2.0))
		_place_squad(Vector3(MARCH_FROM.x, 0, player.global_position.z))
		# Ok yaylımı (8. vuruştan sonra)
		if beats_done >= 6:
			if warn < 0.0:
				next_volley -= dt
				if next_volley <= 0.0:
					warn = 0.0
					hud.set_qte(tr("UI_OBJ37O_SHIELD"))
					hud.bark("SPK_SOLDIER", "D37O_S_VOLLEY", 2.0)
					if beats_done < 10:
						hud.bark("SPK_AZAPBASI", "D37O_AB_SHIELD", 2.5)
			else:
				var before := warn
				warn += dt
				if before < 0.4 and warn >= 0.4:
					assault.volley(Vector3(p.x, 0.0, p.z), 6.0, 40, false, 2.0)
				if warn >= 2.4:
					warn = -1.0
					next_volley = randf_range(4.5, 6.5)
					hud.set_qte("")
					if not shield_up:
						arrows += 1
						player.hurt(20.0, Vector3(p.x, _sur_ust_y(), _sur_dis_z()))
						player.stagger(0.5)
					else:
						Audio.sfx("pick_tap", -6.0, 1.6)      # oklar hasıra saplanır
						_stick_arrows()
		if t > 120.0:
			break
	meter.enabled = false
	if GameState.autotest:
		print("TASIMA6FAZ faz=yuruyus t=%.1f" % t)
	hud.set_qte("")
	hud.set_objective("")
	# Yürüyüş bitti: zil davulcuya, kalkan sırta. Eskiden ikisi de kameraya bağlı kalıyordu (C basılıyken bitince kalkan
	# bölüm sonuna dek başın üstünde, zillerle birlikte "üç el"; düelloda kılıçla dört)
	_drop_cymbal_and_shield()
	await hud.say("SPK_TOLGA", "D37O_T_MARCH")


func _strike(good: bool) -> void:
	if _cymbal:
		var tw := _cymbal.create_tween()
		if _cym_l.has_node("GModel"):
			# G38: ziller ezilmeden birbirine vurur, eller onlarla gider
			tw.tween_property(_cym_l, "position:x", 0.11, 0.05)
			tw.parallel().tween_property(_cym_r, "position:x", -0.11, 0.05)
			tw.tween_property(_cym_l, "position:x", 0.0, 0.12)
			tw.parallel().tween_property(_cym_r, "position:x", 0.0, 0.12)
		else:
			tw.tween_property(_cymbal, "scale", Vector3(0.45, 1.0, 1.0), 0.05)
			tw.tween_property(_cymbal, "scale", Vector3.ONE, 0.12)
	Audio.sfx("kick_metal", -6.0 if good else -12.0, 1.8 if good else 1.1)
	Audio.sfx("drum_boom", -8.0, 1.0)
	if good:
		Vfx.dust(self, player.global_position + Vector3(0, 1.3, -0.8), 0.15)
	else:
		player.shake(0.2)


## Kalkana saplanan okun kalıbı, kararmada bir kez: EsyaModel.alet ekseni her çağrıda bütün köşelerden çözüyor; yaylımda üç ok
## aynı karede kurulunca ritim oyunu takılıyordu (ok başına 15-40 ms). Saplanan oklar bunun kopyası
var _ok_kalip: Node3D


func _ok_kalip_kur() -> void:
	if not EsyaModel.acik():
		return
	_ok_kalip = Node3D.new()
	_ok_kalip.visible = false
	add_child(_ok_kalip)
	Props.cyl(_ok_kalip, 0.008, 0.68, Vector3.ZERO, Color("6a4a2c"))
	EsyaModel.alet(_ok_kalip, "esya_ok", 0.0)
	for g in _ok_kalip.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _stick_arrows() -> void:
	if _shield == null:
		return
	for k in 3:
		var at := Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), -0.25)
		var don := Vector3(randf_range(60, 100), randf_range(-20, 20), 0)
		if _shield.has_node("GModel"):
			# G38: gerçek ok; temreni tahtayı 14 cm delip alttan görünür, gövdesi üstte
			var ok := _ok_kalip.duplicate() as Node3D
			_shield.add_child(ok)
			ok.visible = true
			ok.position = at * Vector3(1, 1, 0) + Vector3(0, 0, 0.2)
			ok.rotation_degrees = don
			continue
		var a := Props.cyl(_shield, 0.008, 0.5, at, Color("6a4a2c"), don, 4)
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _place_squad(c: Vector3) -> void:
	for i in squad.size():
		var s := squad[i]
		var off := Vector3([-1.6, 1.8, -2.8, 2.6, -1.2, 1.0][i], 0, [-2.2, -2.0, -3.6, -3.8, 1.6, 1.8][i])      # çoğu önde (görünür)
		s.position = Vector3(c.x + off.x, O.y, c.z + off.z)
		s.rotation.y = PI
	drummer.position = Vector3(c.x + 3.0, O.y, c.z - 1.2)
	drummer.rotation.y = PI


# ---------------------------------------------------------------- 2. kalas

var _plank_down := false
var _carrying_plank := false
var _hendek_merdiven := {}      # -1 / 1 (kalasın solu, sağı) → hendekten çıkılan merdivenin dibi


func _plank_phase() -> void:
	phase = "plank"
	await hud.say("SPK_AZAPBASI", "D37O_AB_03")
	player.frozen = false
	# Kalas inmeden hendeğe düşen de tırmanıp çıkabilsin (tırmanma ancak kalastan sonra açılıyordu)
	player.enable_climb([Rect2(-32.0, 14.0, 64.0, 98.0)])
	hud.set_objective(tr("UI_OBJ37O_PLANK"), PLANK_PILE + Vector3(0, 1.2, 0))
	var t := 0.0
	while not _plank_down:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		if _carrying_plank:
			# Dört omuz: ekip oyuncunun iki yanında, kalas omuz hizasında onlarla birlikte
			var f := player.global_position
			for i in 3:
				squad[i].position = Vector3(f.x + [-0.7, 0.7, 0.0][i], PLANK_Y, f.z + [2.5, 5.0, 7.5][i])
				squad[i].rotation.y = player.rotation.y
			hud.set_objective(tr("UI_OBJ37O_PLANK"), Vector3(PLANK_X, PLANK_Y + 1.0, EDGE_Z + 0.4))
		if GameState.autotest and t > 0.6:
			if not _carrying_plank:
				player.global_position = PLANK_PILE + Vector3(2.0, 0.05, 0)
				_on_interact("plank")
			else:
				player.global_position = Vector3(PLANK_X, PLANK_Y + 0.05, EDGE_Z + 1.6)
				_on_interact("edge")
	hud.set_objective("")
	await hud.say("SPK_TOLGA", "D37O_T_PLANK")
	# Kalastan geç: A/D dengede tutar; ibre kenara giderse düşülür. Düşen hendekten tırmanır.
	hud.set_objective(tr("UI_OBJ37O_CROSS"), Vector3(PLANK_X, _far_y() + 1.0, FAR_Z))
	player.enable_climb([Rect2(-32.0, 14.0, 64.0, 98.0)])
	var gust := 0.0
	var arrow_t := 2.0
	var fell_once := false
	t = 0.0
	while player.global_position.z > FAR_Z + 0.2 or player.global_position.y < _far_y() - 0.6:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var p := player.global_position
		var on := p.z < EDGE_Z - 0.6 and p.z > FAR_Z + 0.6 and p.y > PLANK_Y - 0.4 and absf(p.x - PLANK_X) < 0.8
		balance.visible = on
		if on:
			gust = lerpf(gust, sin(t * 1.3) * 0.5 + sin(t * 3.1) * 0.25, dt * 2.0)
			var input := Input.get_axis("move_left", "move_right")
			if GameState.autotest:
				input = -signf(_bal) * 0.9 if absf(_bal) > 0.15 else 0.0
				if GameState.autotest_variant == "lose" and not fell_once:
					input = 1.0
				player.global_position.z = move_toward(p.z, FAR_Z, dt * 1.6)
			arrow_t -= dt
			if arrow_t <= 0.0:
				arrow_t = 2.0
				_bal += randf_range(-0.35, 0.35)          # kalasın yanına saplanan ok ibreyi iter
				Audio.sfx("whoosh_fly", -10.0, 1.3)
			_bal += (gust * 0.5 + input * 1.5) * dt
			balance.value = _bal
			# Oyuncu kalasın üstünde kalır; A/D yalnız dengeyi değiştirir, gövde yalpalar
			player.global_position.x = PLANK_X + _bal * 0.2
			player.camera.rotation.z = -_bal * 0.12
			_plank.rotation.z = sin(t * 4.0) * 0.01 * absf(_bal)
			if absf(_bal) >= 1.0:
				# Düşüş: kalastan yana, hendeğin dibine
				falls += 1
				fell_once = true
				balance.visible = false
				player.camera.rotation.z = 0.0
				var yan := signf(_bal)
				player.global_position.x = PLANK_X + yan * 1.2
				_bal = 0.0
				Audio.sfx("land_thud", -2.0, 0.7)
				hud.bark("SPK_AZAPBASI", "D37O_AB_FALL", 3.0)
				await get_tree().create_timer(1.0, false).timeout
				player.hurt(20.0, Vector3.INF, true)
				hud.bark("SPK_TOLGA", "D37O_T_FALL", 3.0)
				# İşaret düşülen yandaki merdivenin dibinde (hendeğin duvarına tırmanılmıyor)
				hud.set_objective(tr("UI_OBJ37O_CLIMBOUT"), (_hendek_merdiven[yan] as Vector3) + Vector3(0, 1.2, 0)
					if _hendek_merdiven.has(yan) else Vector3(PLANK_X, _far_y() + 0.5, FAR_Z))
				if GameState.autotest:
					await get_tree().create_timer(1.5, false).timeout
					player.global_position = Vector3(PLANK_X + 1.4, _far_y() + 0.05, FAR_Z - 0.4)
		else:
			player.camera.rotation.z = lerpf(player.camera.rotation.z, 0.0, dt * 6.0)
			if GameState.autotest and p.y > PLANK_Y - 0.4 and p.z >= EDGE_Z - 0.6:
				player.global_position = Vector3(PLANK_X, PLANK_Y + 0.15, EDGE_Z - 0.8)
		if t > 90.0:
			player.global_position = Vector3(PLANK_X, _far_y() + 0.05, FAR_Z - 0.4)
	balance.visible = false
	if GameState.autotest:
		print("TASIMA6FAZ faz=kalas t=%.1f p=%s" % [t, player.global_position.snapped(Vector3.ONE * 0.1)])
	player.camera.rotation.z = 0.0
	player.disable_climb()
	hud.set_objective("")
	player.frozen = true


# ---------------------------------------------------------------- 3. barikat

var _stone_t := 9.0
var _shadow: Node3D
var _gn: Gunner
var _sally_done := false


func _stockade() -> void:
	phase = "stockade"
	await hud.fade_to(1.0, 0.4)
	player.global_position = _stockade_spot()
	player.face(_barikat_orta() + Vector3(0, 2.0, 0))
	giust.visible = true
	giust.look_target = player
	for s in squad:
		s.visible = false
	for i in 3:
		var s := squad[3 + i]
		s.visible = true
		var sz := SPOT_Z + 1.4                 # eski 24,0 (kanca yerinin 1,4 m ardı)
		s.position = Vector3(-1.6 + i * 1.6, _floor_y(-1.6 + i * 1.6, sz), sz)      # dilin görünen yüzü
		s.rotation.y = PI
		s.pose = "stand"      # özgünde "pull": boşa (ipsiz) çekiyorlardı; yerleri ve çıkıştaki rolleri aynı
	_make_haulers()
	_haul_place(_haul_spots(_next_barrel(), player.global_position), true)
	await hud.fade_to(0.0, 0.4)
	await hud.say("SPK_AZAPBASI", "D37O_AB_04")
	await hud.say("SPK_TOLGA", "D37O_T_03")
	hud.bark("SPK_GIUST", "D37O_G_01", 3.0)
	player.frozen = false
	meter.enabled = false
	# Tespit karesi: barikatın üstünde Giustiniani (faz boyunca açık)
	var target := Node3D.new()
	giust.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	cam = TespitCam.new(player, hud, target, "siege37o")
	hud.add_child(cam)
	cam.max_dist = 40.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String):
		_photo = path
		hud.bark("SPK_NIHAT", "D37O_N_PHOTO_OK", 3.0))
	cam.start()
	hud.bark("SPK_NIHAT", "D37O_N_PHOTO", 4.0)
	var t := 0.0
	var gunner_at := 12.0
	var lose := GameState.autotest_variant == "lose"
	while barrels_down < BARRELS and t < STOCKADE_TIME:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		_stockade_objective()
		# Taş: yere gölge, 1,2 sn içinde yana çekil
		_stone_t -= dt
		if _stone_t <= 0.0:
			_stone_t = randf_range(8.0, 10.0)
			_drop_stone()
		if t > gunner_at and _gn == null:
			_gn = Gunner.spawn(self, Vector3(5.6, LandWalls.OUTER_H, LandWalls.OUTER_Z1 - 0.6) if sur.eski_mi else Vector3(5.6, sur.dis_yol_y(), sur.dis_yol_on_z()), player, hud, 5.0, Color("7a2a24"), "helm")
		# Test "trespass": bot barikatın ardına (peribolosa) atlar; savunucular yakalayıp dışarı atmalı
		if GameState.autotest and GameState.autotest_variant == "trespass" and trespass.caught == 0 and t > 2.0 and t < 2.0 + dt * 1.5:
			player.global_position = Vector3(5.0, 0.05, 10.0)
		# Bot: fotoğraf, nişan, kanca, çekiş
		if GameState.autotest and not (GameState.autotest_variant == "trespass" and player.global_position.z < (LandWalls.OUTER_Z0 if sur.eski_mi else sur.dis_sur_z0())):
			if not cam.done and t > 1.0:
				player.face(giust.global_position + Vector3(0, 1.6, 0))
			elif _hook == null and fmod(t, 0.8) < dt * 3.0:
				var i := _next_barrel()
				if i >= 0:
					player.face(_barrels[i].global_position + Vector3(0, 0.7, 0))
					_throw_hook()
		elif Input.is_action_just_pressed("interact") and _hook == null:
			_throw_hook()
		# Çekiş: kanca takılıyken Space ritmi
		if _hook != null and _hook_target >= 0:
			if not meter.enabled:
				_strokes.clear()
			meter.enabled = true
			if Input.is_action_just_pressed("jump"):
				meter.press()
			while _strokes.size() > 0 and _hook != null:
				var good: bool = _strokes.pop_front()
				# Test "lose": her dört çekişin ilki kaçar (ip kesilir), sonraki üçü fıçıyı devirir. Eskiden yazı turaydı
				# (%50); devirmek art arda üç iyi çekiş istediğinden koşuların ~%6'sında ikinci fıçı 180 sn'de devrilmiyor,
				# çıkış (düello) hiç olmuyor, sonuç "kazandı" kalıyordu (tam128: 1/1, yükte yeniden: 1/4)
				if GameState.autotest and lose:
					good = good and _lose_cekis % 4 != 0
					_lose_cekis += 1
				_heave(good)
		else:
			meter.enabled = false
		# Gedikten çıkış: ikinci fıçıdan sonra
		if barrels_down >= 2 and not _sally_done:
			_sally_done = true
			meter.enabled = false
			await _sally()
			if not _duel_won:
				break
	meter.enabled = false
	if GameState.autotest:
		print("TASIMA6FAZ faz=barikat t=%.1f" % t)
	_clear_hook()
	if _gn:
		await _gn.settle_test()
		gunner_shots = _gn.shots
		gunner_dodged = _gn.dodged
		_gn.stop()
	cam.stop()
	hud.set_objective("")
	hud.set_qte("")
	player.frozen = true
	hud.bark("SPK_GIUST", "D37O_G_02", 3.0)
	await hud.say("SPK_SOLDIER", "D37O_S_RETREAT")


## Barikata kanca atılan yer: moloz dilinin ortası (fıçılara 6–7 m)
func _stockade_spot() -> Vector3:
	return Vector3(0.0, _out_y(0.0, SPOT_Z) + 0.05, SPOT_Z)


func _stockade_objective() -> void:
	if _hook != null:
		hud.set_objective(tr("UI_OBJ37O_PULL"))
	else:
		var i := _next_barrel()
		hud.set_objective(tr("UI_OBJ37O_HOOK") % [barrels_down, BARRELS], _barrels[i].global_position + Vector3(0, 1.4, 0) if i >= 0 else Vector3.INF)


func _next_barrel() -> int:
	for i in _barrels.size():
		if not _barrels[i].has_meta("down"):
			return i
	return -1


## Kanca: bakılan fıçıya (koni 9°, 18 m) uçar; takılırsa ip gerilir. Iska: kanca yere düşer, 2 sn sarılır.
func _throw_hook() -> void:
	var best := -1
	var cam3 := player.camera
	var fwd := -cam3.global_transform.basis.z
	for i in _barrels.size():
		if _barrels[i].has_meta("down"):
			continue
		var to := _barrels[i].global_position + Vector3(0, 0.7, 0) - cam3.global_position
		if to.length() < 18.0 and rad_to_deg(fwd.angle_to(to)) < 9.0:
			best = i
	# İp sağ elden çıkar (kameranın içinden değil)
	var from := player.global_position + Vector3(0, 1.1, 0) + player.camera.global_transform.basis.x * 0.4
	var at: Vector3 = (_barrels[best].global_position + Vector3(0, 0.9, 0)) if best >= 0 else from + fwd * 9.0
	at.y = maxf(at.y, 0.2)
	if best < 0:
		at.y = _out_y(at.x, at.z) + 0.12      # ıska: kanca yere düşer (havada asılı kalıyordu)
	player.hand_gesture("throw")        # kanca savrulur
	Audio.sfx("whoosh_fly", -6.0, 1.1)
	_hook = SeaBattle.hook(self, at, from)
	_hook_target = best
	_pull = 0
	# Kancanın düz çubuk ipi yerine: takılınca fıçıdan azapların ve oyuncunun ellerinden geçen ip (_haul_tick),
	# ıskada yere düşen kancadan oyuncunun eline sarkan ip
	for c in _hook.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).global_position.distance_to(at) > 0.6:
			(c as Node3D).visible = false
	if best >= 0:
		_haul_on(at)
	else:
		_haul_make()
		var hand: Vector3 = player.rig.socket.global_position if player.rig and player.rig.socket else from
		Bogaz.rope(_haul_far, at, hand, 0.35)
		_haul_far.visible = true
	if best < 0:
		var tw := _hook.create_tween()
		tw.tween_interval(1.6)
		tw.tween_callback(_clear_hook)
	else:
		Audio.sfx("kick_metal", -6.0, 1.4)       # "klank": kanca çembere takıldı
		Vfx.dust(self, at, 0.2)


func _clear_hook() -> void:
	if is_instance_valid(_hook):
		_hook.queue_free()
	_hook = null
	_hook_target = -1
	_haul_off()


## Azapların ipteki yeri: kancanın atıldığı andaki oyuncudan fıçıya giden çizginin iki yanında sırayla, moloz
## yamacının basamak ortalarında (z 20,75 / 18,8 / 18,0), yanlamasına 0,5–0,6 m (ip kalçalarının yanından geçer).
## Zemin yüksekliği yerin gerçek yüzeyinden (ışın): dilin ve basamakların görünen yüzü outside_y'den sapıyordu.
func _haul_spots(i: int, from: Vector3) -> Array:
	var tgt: Vector3 = _barrels[i].global_position if i >= 0 else _barikat_orta()
	var d := Vector3(tgt.x - from.x, 0, tgt.z - from.z)
	var ln := d.length()
	d = d / ln if ln > 0.01 else Vector3.FORWARD
	var out: Array = []
	if Soldier.HALAT:
		return _haul_yerler(from, tgt + Vector3(0, 0.9 if i >= 0 else 0.4, 0), d)
	for zt: float in [BARREL_Z + 4.15, BARREL_Z + 2.2, BARREL_Z + 1.4]:      # eski 20,75 / 18,8 / 18,0
		var k := out.size()
		var p := from + d * ((from.z - zt) / maxf(0.2, -d.z))
		p.x += float([0.62, -0.6, 0.5][k])
		p.z = zt
		out.append([Vector3(p.x, _floor_y(p.x, p.z), p.z), atan2(d.x, d.z)])
	return out


## G38: azaplar ipin iki yanında, ipin bel–göğüs hizasından geçtiği yerlerde (eller ipi tutsun: ip oyuncunun elinden fıçının
## çemberine düz iner, moloz basamaklı; sabit yerlerde ip dizden göğse değişiyordu) ve ipe dönük
func _haul_yerler(from: Vector3, at: Vector3, d: Vector3) -> Array:
	var out: Array = []
	var el := Vector3(from.x, from.y + 1.45, from.z)
	var son := INF
	for k in 3:
		var yan: float = [1.0, -1.0, 1.0][k]
		var zt: float = BARREL_Z + ([5.2, 4.0, 2.8] if Soldier.HALAT_GOVDE else [4.9, 4.0, 3.2])[k]      # çekişte eller 60 cm açık: aralık büyüdü
		var en := INF
		var sec := []
		for j in range(-7, 8):
			var z := zt + j * 0.1
			if z > son - (1.1 if Soldier.HALAT_GOVDE else 0.75):
				continue
			var t := (from.z - z) / maxf(0.2, -d.z)
			var c := from + d * t
			var ip_y := lerpf(el.y, at.y, clampf(t / maxf(0.1, Vector2(at.x - from.x, at.z - from.z).length()), 0.0, 1.0))
			# Alçaktan geçen ipe daha yakın durur (uzak kol yetişsin)
			var acik := clampf(Soldier.HALAT_YAN + 0.04 - (1.2 - ip_y + _floor_y(c.x, z)) * 0.5, 0.16, Soldier.HALAT_YAN + 0.04)
			var p := Vector3(c.x, 0, z) + Vector3(-d.z, 0, d.x) * yan * acik
			p.y = _floor_y(p.x, p.z)
			var ip := ip_y - p.y
			var puan := absf(ip - (Soldier.HALAT_Y + 0.05 if Soldier.HALAT_GOVDE else 1.22)) + absf(j) * 0.02
			if puan < en:
				en = puan
				sec = [p, atan2(d.x, d.z) + yan * Soldier.HALAT_DON]
		if sec.is_empty():
			var c2 := from + d * ((from.z - zt) / maxf(0.2, -d.z))
			sec = [Vector3(c2.x + yan * 0.5, _floor_y(c2.x + yan * 0.5, zt), zt), atan2(d.x, d.z)]
		son = (sec[0] as Vector3).z
		out.append(sec)
	return out


## Yerin görünen yüzü (aşağı ışın; kişiler sayılmaz). Işın bir şey bulamazsa LandWalls.outside_y.
func _floor_y(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 4.0, z), Vector3(x, -5.0, z)) if sur.eski_mi \
		else PhysicsRayQueryParameters3D.create(Vector3(x, 6.0, z), Vector3(x, sur.hendek_dip_y() - 1.0, z))
	q.collision_mask = 1
	# Barikatın fıçıları zemin değildir: devrilen fıçının üstünü yer sanıp ipçiyi havadaki fıçıya koyuyordu (sahibi, 26 Aralık)
	var haric: Array[RID] = []
	for f in _barrels:
		if is_instance_valid(f):
			for g in f.find_children("*", "CollisionObject3D", true, false):
				haric.append((g as CollisionObject3D).get_rid())
	q.exclude = haric
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit["collider"] as Node).get_parent() is Soldier or (hit["collider"] as Node).get_parent() is Person:
		return _out_y(x, z)
	return (hit["position"] as Vector3).y


## Azaplar yerlerine: now (kararmada ya da kurulurken) ışınlanır; değilse yürür. Yerinden 0,5 m'den az oynayan yürümez.
func _haul_place(spots: Array, now: bool) -> void:
	for k in _haulers.size():
		var s := _haulers[k]
		var tgt: Vector3 = spots[k][0]
		if Vector2(s.global_position.x - tgt.x, s.global_position.z - tgt.z).length() < (0.15 if Soldier.HALAT else 0.5) and not now:
			continue
		if now:
			s.global_position = tgt
			s.rotation.y = spots[k][1]
		else:
			Stage.walk_on_ground(s, tgt, _floor_y, 1.6, tgt + Vector3(sin(spots[k][1]), 0.4, cos(spots[k][1])) * 3.0)


## İp çeken azaplar (yayma P6): bölüğün üç azabı (squad[3..5]) özgündeki gibi oyuncunun ardında (z 24) durur ve
## çıkışta dövüşe kalkar (Melee.rally); ipi ayrı üç azap tutar. Bunlar dövüşe kalkmaz (no_rally), konuşmaz, kılıçsızdır.
func _make_haulers() -> void:
	if not _haulers.is_empty():
		return
	for k in 3:
		var s := Soldier.new([Color("b3262d"), Color("8a6a4a"), Color("6a4a3a")][k], "stand", ["azap", "bork", "azap"][k])
		s.set_meta("no_rally", true)
		s.set_meta("no_talk", true)
		add_child(s)
		_haulers.append(s)
		# Gölgesiz (kameranın önündeki üç figürün gölge geçişi üçgen bütçesini +%6 aşırıyordu; gece, ay ışığında seçilmiyor)
		for mi in s.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Kanca takıldı: azaplar (yerindeyseler) ipi kavrar, oyuncunun iki eli ipte (eşya cebe)
func _haul_on(at: Vector3) -> void:
	for s in _haulers:
		s.heave = 0.0
	if absf(player.global_position.x) < 3.0:
		_haul_from = player.global_position
		_haul_place(_haul_spots(_hook_target, _haul_from), false)
	_far_join = Vector3.INF
	_ip_q = Vector3.INF
	_haul_make()
	_haul_held = true
	player.hold_both(HAUL_L, HAUL_R)
	_haul_far.visible = true
	_haul_far.set_meta("at", at)
	# Yakın parça kameranın çerçevesinde, ellerin hold_both noktalarından geçer: bir kancada bir kez kurulur
	var cam := player.camera
	var dl := (cam.global_basis.inverse() * (at - cam.to_global(HAUL_L))).normalized()
	var down := cam.global_basis.inverse() * Vector3.DOWN
	var hl := HAUL_L + Vector3(0, 0.03, 0)
	var ll := HAUL_R + Vector3(0, 0.03, 0)
	_haul_near.set_meta("dl", dl)
	_haul_near.mesh = ThraceRoad.tube_mesh([hl + dl * 1.0, hl, ll, ll + down * 0.25 + dl * 0.05, ll + down * 0.6], 0.009, Color("c8b080"))
	_haul_near.visible = true
	_haul_tick()


func _haul_make() -> void:
	if _haul_far == null:
		_haul_far = Bogaz.make_rope(self, Color("b89a6a"), 0.018)
		_near_root = Node3D.new()
		add_child(_near_root)
		_haul_near = MeshInstance3D.new()
		_haul_near.set_meta("no_walk", true)
		_haul_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_haul_near.material_override = LandWalls.hemp_material()
		_near_root.add_child(_haul_near)


func _haul_off() -> void:
	for s in _haulers:
		if is_instance_valid(s):
			if s.pose == "haul":
				s.set_meta("halat_t", _t + HALAT_DUR.x)
			s.pose = "stand"
			s.rope = []
	if _haul_held:
		_haul_held = false
		player.release_both()
	if _haul_far:
		_haul_far.visible = false
		_haul_near.visible = false


## İpi bırakan (x) ya da yerine yeni varan (y) azabın kolu önce iner, sonra ipe uzanır (sn): inerken uzanınca iki geçiş üst üste
## biniyor, gövde asılırken el ipten 25-60 cm geride geliyordu. Yürüyenin kolu yolda iner, beklemesi kısa
const HALAT_DUR := Vector2(1.7, 0.4)

## Her kare (ucuz): yakın ip kameraya bağlı (ağ kurulmaz); uzak parça fıçıdan yakın parçanın ucuna, ucu 10 cm'den çok
## oynayınca kurulur. Azaplar yerindeyse iki eli ipin üstünde ("haul"), yürürken ayakta; kancanın ömrü boyunca yer
## değiştirmezler (oyuncu taştan kaçıp 0,6 m'den çok yana geçerse yeni yerlerine yürürler).
func _haul_tick() -> void:
	if not _haul_held or _haul_far == null:
		return
	var at: Vector3 = _haul_far.get_meta("at")
	var cam := player.camera
	_near_root.global_transform = cam.global_transform
	var dl: Vector3 = _haul_near.get_meta("dl", Vector3.FORWARD)
	var hi := cam.to_global(HAUL_L + Vector3(0, 0.03, 0))
	var join := cam.to_global(HAUL_L + Vector3(0, 0.03, 0) + dl * 0.9)
	if Soldier.HALAT:
		_ip_azap(at, join)
	elif _far_join.distance_to(join) > 0.1:
		_far_join = join
		Bogaz.rope(_haul_far, at, join, 0.0)
	if Vector2(player.global_position.x - _haul_from.x, player.global_position.z - _haul_from.z).length() > 0.6 and absf(player.global_position.x) < 3.0:
		_haul_from = player.global_position
		_haul_place(_haul_spots(_hook_target, _haul_from), false)
	# Oyuncu taştan kaça kaça moloz dilinin dışına (|x| > 3) çıktıysa azaplar dilin üstünde kalır, ipi tutmaz (ip onlardan
	# uzaktan geçer; basamakların kenarında havada/gömülü duruyorlardı)
	var off := absf(_haul_from.x - player.global_position.x) > 1.2
	for s in _haulers:
		if s.has_meta("stage_walk") or off:
			s.pose = "stand"
			s.rope = []
			s.set_meta("halat_t", maxf(_t + HALAT_DUR.y, float(s.get_meta("halat_t", 0.0))))
		elif s.pose == "haul" or _t >= float(s.get_meta("halat_t", 0.0)):
			s.pose = "haul"
			s.rope = [at, at + (_ip_q - at) * 1.3] if Soldier.HALAT else [at, hi]


## G38: ip fıçıdan azapların ellerinden düz geçer, en arkadaki azabın ardında oyuncunun eline kırılır (_ip_q). Eskiden
## fıçıdan oyuncuya tek düz çizgiydi: oyuncu yana kayınca (0,6 m'ye dek azaplar yer değiştirmez) ip azapların gövdesinden
## geçiyor ya da ellerinden uzaklaşıyordu. Azaplar yerinde değilken kırık nokta düz çizgiye yumuşakça döner
var _ip_q := Vector3.INF

func _ip_azap(at: Vector3, join: Vector3) -> void:
	var arka: Soldier = null
	for s in _haulers:
		if not s.has_meta("stage_walk") and (arka == null or s.global_position.z > arka.global_position.z):
			arka = s
	var u := join
	if arka != null and absf(_haul_from.x - player.global_position.x) <= 1.2:
		u = Vector3(_haul_from.x, _haul_from.y + 1.45, _haul_from.z)
	var z := (arka.global_position.z if arka != null else lerpf(at.z, join.z, 0.7)) + 0.4
	var t := clampf((z - at.z) / maxf(0.1, u.z - at.z), 0.1, 0.95)
	var hdf := at.lerp(u, t)
	_ip_q = hdf if _ip_q == Vector3.INF else _ip_q.move_toward(hdf, get_process_delta_time() * 1.5)
	if _far_join.distance_to(join + _ip_q) > 0.03:
		_far_join = join + _ip_q
		Stage.rope_to(_haul_far, [at, _ip_q, join] if _ip_q.z < join.z - 0.1 else [at, _ip_q])


## Bir "hey": arkadaki azaplar geriye yaslanır; iyi çekişte fıçı sallanır, üçüncüde devrilir. Kaçan çekişte savunan
## ipi baltayla keser.
func _heave(good: bool) -> void:
	if _hook_target < 0:
		return
	var b := _barrels[_hook_target]
	for i in 3:
		squad[3 + i].position.z += 0.0
	if not good:
		if randf() < 0.5 or GameState.autotest_variant == "lose":
			cuts += 1
			Audio.sfx("chop", -4.0, 1.2)
			hud.bark("SPK_AZAPBASI", "D37O_AB_CUT", 2.5)
			_clear_hook()
		return
	_pull += 1
	# Azaplar oyuncuyla birlikte geriye yaslanır; her biri kendi gecikmesiyle (aynı fazda değil)
	for s in _haulers:
		var hs := s
		get_tree().create_timer(randf_range(0.0, 0.28), false).timeout.connect(func():
			if is_instance_valid(hs) and hs.pose == "haul":
				hs.heave = randf_range(0.85, 1.0))
	Audio.sfx("ship_haul", -6.0, randf_range(0.95, 1.1))
	var tw := b.create_tween()
	tw.tween_property(b, "rotation:x", deg_to_rad(10.0 * _pull), 0.15)
	tw.tween_property(b, "rotation:x", deg_to_rad(6.0 * _pull), 0.25)
	if _pull >= 3:
		_topple(_hook_target)
		_clear_hook()


func _topple(i: int) -> void:
	var b := _barrels[i]
	b.set_meta("down", true)
	barrels_down += 1
	# Yer, düşeceği noktanın KENDİ yüzeyinden sorulur: b.position'ın yüksekliği moloz tepesiydi ve _on_rubble ikisinin büyüğünü
	# aldığı için fıçı da dökülen toprağı da aşağıda tepe yüksekliğinde havada kalıyordu (sahibi, 26 Aralık)
	var dx := b.position.x + randf_range(-0.6, 0.6)
	var dz := b.position.z + 3.6
	var to := Vector3(dx, _floor_y(dx, dz) + 0.4, dz)
	var tw := b.create_tween()
	tw.tween_property(b, "rotation:x", deg_to_rad(95.0), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(b, "position", to, 0.7).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		Vfx.dust(self, to, 1.4)
		Audio.sfx("land_thud", -2.0, 0.6)
		# Kapağı açılır, toprak dökülür
		Moloz.topak(self, to + Vector3(0, -0.42, 0.6), 0.85, Color("6a5236"), 7 + i))
	walls.set_repair(maxi(0, 4 - barrels_down))
	Fx.trauma(0.3)
	if _next_barrel() >= 0 and not _haulers.is_empty():
		get_tree().create_timer(0.8, false).timeout.connect(func():
			if phase == "stockade" and _hook == null and _next_barrel() >= 0 and not _sallying and absf(player.global_position.x) < 3.0:
				_haul_place(_haul_spots(_next_barrel(), player.global_position), false))
	if barrels_down == 1:
		hud.bark("SPK_AZAPBASI", "D37O_AB_PULL_1", 2.5)
	elif barrels_down == 3:
		hud.bark("SPK_AZAPBASI", "D37O_AB_PULL_3", 2.5)


## Surdan taş: önce yere gölge düşer, 1,2 sn sonra taş iner; gölgenin içindeyse yaralar
func _drop_stone() -> void:
	var at := player.global_position
	at.y = _out_y(at.x, at.z) + 0.03
	_shadow = Kit.leke(self, at, Vector2(2.3, 2.3), Color(0.03, 0.03, 0.03, 0.85))      # yumuşak gölge (kapkara diskti)
	_shadow.scale = Vector3(0.3, 1, 0.3)
	hud.bark("SPK_AZAPBASI", "D37O_AB_STONE", 1.6)
	var tw := _shadow.create_tween()
	tw.tween_property(_shadow, "scale", Vector3.ONE, 1.2)
	var stone := EsyaModel.tas(self, 0.3, Vector3(at.x, _sur_ust_y() + 2.0, LandWalls.OUTER_Z0 if sur.eski_mi else sur.dis_sur_z0()))
	var st := stone.create_tween()
	st.tween_property(stone, "position", at + Vector3(0, 0.3, 0), 1.2).set_ease(Tween.EASE_IN)
	if GameState.autotest:
		# Bot gölgeyi görüp yana çekilir
		get_tree().create_timer(0.4, false).timeout.connect(func():
			if is_instance_valid(player):
				player.global_position.x += 1.8)
	await st.finished
	var shadow := _shadow
	if is_instance_valid(shadow):
		shadow.queue_free()
	if not is_instance_valid(stone):
		return
	Vfx.dust(self, stone.position, 0.8)
	Audio.sfx("land_thud", -4.0, 1.0)
	for k in 4:
		var c := EsyaModel.tas(self, 0.12, stone.position)
		var ct := c.create_tween()
		ct.tween_property(c, "position", stone.position + Vector3(randf_range(-0.8, 0.8), -0.2, randf_range(-0.8, 0.8)), 0.4)
	stone.queue_free()
	var d := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
	if d < 0.9 and phase == "stockade" and not player.frozen:
		stone_hits += 1
		player.hurt(25.0, at + Vector3(0, 6, 0))
		hud.bark("SPK_TOLGA", "D37O_T_HIT", 3.0)


## 3b. Gedikten çıkan Cenevizliler: bölükbaşı ve iki azap yanında
func _sally() -> void:
	_sallying = true      # devrilen fıçının ardından azapları ipe yürüten zamanlayıcı çıkışta onları düellocuların yoluna sokmasın
	_clear_hook()
	# Azaplar ipi bırakıp oyuncunun arkasına çekilir (çıkan Cenevizlilerin yolu açık kalsın)
	var back: Array = []
	for k in _haulers.size():
		var bx: float = [-3.2, 3.0, -2.4][k]
		var bz: float = SPOT_Z + [2.8, 3.0, 3.8][k]
		if not sur.eski_mi:
			bz = minf(bz, float(sur.teras()["z1"]) - 0.3 - (0.6 - k * 0.3))      # terasın ucu (ötesi parateikhion ve hendek)
		back.append([Vector3(bx, _floor_y(bx, bz), bz), PI])
	_haul_place(back, false)
	hud.bark("SPK_AZAPBASI", "D37O_AB_SALLY", 3.0)
	if _hizir:
		await get_tree().create_timer(2.2, false).timeout
		hud.bark("SPK_AZAP", "D37O_HZ_SALLY", 3.0)
	hud.set_objective(tr("UI_OBJ37O_SALLY"))
	var lose := GameState.autotest and GameState.autotest_variant == "lose"
	var crest := LandWalls.on_rubble(LandWalls.BREACH + Vector3(0, 0, 1.2)) if sur.eski_mi else sur.moloz_sirti()
	# Kaybetme testinde bölük azapları dövüşe kalkmaz (WaveRunner ally_cap 0): oyuncunun ardında (x −1,6/0/1,6, z 24)
	# dikilirlerse oyuncuyu geri iten Cenevizli ortadakinin içinde duruyordu (tam142, VISAUDIT overlap 37o =lose). Düellonun
	# yolundan iki yana çekilirler; sıraları korunur (biri ötekinin içinden geçmez), ip çekenlerin arka yerlerinden ≥ 1,5 m.
	if lose:
		for i in 3:
			var s := squad[3 + i]
			var sx: float = [-3.8, 2.8, 4.2][i]
			var sz: float = s.position.z
			Stage.walk_on_ground(s, Vector3(sx, _floor_y(sx, sz), sz), _floor_y, 1.6, crest + Vector3(0, 1.4, 0))
	var specs := []
	for k in 3:
		specs.append({"pos": crest + Vector3(-1.2 + k * 1.2, 0, -0.6), "blade": "spathion", "shield": k != 1, "name": "SPK_GENOESE",
			"look": {"coat": Color("8a8e96"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": k == 0}})
	var r: Dictionary = await WaveRunner.run(self, hud, player, [
		{"specs": specs, "max_active": 2, "skill": 0.4 if not lose else 0.9, "allies": 2 if not lose else 0, "limit": 45.0}], "kilij")
	_duel_won = r["won"]
	if not _duel_won:
		# Yenilgi: Tolga yere serildi; azaplar ayağından tutup barikatın önüne, moloz dilinin dibine çeker. Kılıç
		# bölükbaşına döndü (düello bitti); bu gece yeniden kılıç yok: geri çekilme borusu çalar.
		await hud.say("SPK_TOLGA", "D37O_T_SALLY_LOST")
		await hud.fade_to(1.0, 0.4)
		player.global_position = _stockade_spot()
		player.face(_barikat_orta() + Vector3(0, 2.0, 0))
		await hud.card([[tr("UI_CH37O_SALLY_LOST"), 22, Color("f2e6c9")]], 2.6 if not GameState.autotest else 0.3)
		hud.clear_card()
		await hud.fade_to(0.0, 0.4)
	else:
		# Düellodan sonra kanca atılan yere dön (gediğin molozunun içinde kalınmasın)
		await hud.fade_to(1.0, 0.25)
		# Dövüşe kalkan bölük azapları kararmada yerlerine (özgünde 6,5 sn sonra kendiliğinden konuyorlardı; ikinci çekişte
		# kılıçlarıyla kameranın dibinden geçiyorlardı)
		for m in get_children():
			if m is Melee:
				(m as Melee).restore_now()
		player.global_position = _stockade_spot()
		if _next_barrel() >= 0:
			_haul_place(_haul_spots(_next_barrel(), player.global_position), true)
		player.face(_barikat_orta() + Vector3(0, 2.0, 0))
		await hud.fade_to(0.0, 0.25)
	_sallying = false
	player.frozen = false


# ---------------------------------------------------------------- 4. geri: yaralıyı sürükle

var _sled: Node3D
var _rope: MeshInstance3D
var _drag_near: MeshInstance3D
var _drag_root: Node3D
var _drag_join := Vector3.INF
var _drag_a := Vector3.INF
const DRAG_L := Vector3(-0.16, -0.3, -0.5)
const DRAG_R := Vector3(0.1, -0.24, -0.58)
var _slip_t := 6.0
var _slipping := -1.0
var _pots: Array = []      # [düğüm, konum, kalan süre]


func _drag() -> void:
	phase = "drag"
	await hud.fade_to(1.0, 0.6)
	_drop_cymbal_and_shield()
	player.global_position = DRAG_FROM + Vector3(0, 0.05, 0)
	player.face(DRAG_TO)
	# Yaralı hasır kalkanın üstünde yatar, kalkanın ipi oyuncunun elinde
	_sled = Node3D.new()
	add_child(_sled)
	_sled.position = DRAG_FROM + Vector3(0, 0, -2.2)
	# ASCI 44: düz diskti; sırtta taşınan kalkanın kendisi, yüzü yere (yaralı içinde yatar)
	var kizak := Node3D.new()
	kizak.position.y = 0.1
	kizak.rotation_degrees.x = -80.0
	kizak.scale = Vector3.ONE * 1.3
	_sled.add_child(kizak)
	Props.cyl(kizak, 0.42, 0.05, Vector3.ZERO, Color("c8a868"), Vector3(80, 0, 0), 14)
	EsyaModel.k38(kizak, "silah/silah_kalkan_osm2", {"e": [Vector3(0, 0, -1), Vector3(0.174, 0.985, 0)], "k": Vector3(1, 0, 0), "y": "merkez",
		"kutu": AABB(Vector3(-0.42, -0.406, -0.341), Vector3(0.84, 0.84, 0.84))})
	wounded.visible = true
	wounded.position = Vector3.ZERO
	remove_child(wounded)
	_sled.add_child(wounded)
	wounded.position = Vector3(0, 0.1, 0)
	wounded.rotation = Vector3(-PI * 0.5, 0, 0)
	# Kalkanın ipi (yayma P6): kalkanın önündeki halkadan sarkarak oyuncunun sol eline gelir; elin yakınındaki parça
	# ince yuvarlak ip (eskiden düz, sarkmayan çubuktu)
	_rope = Bogaz.make_rope(self, Color("b89a6a"), 0.018)
	_drag_near = MeshInstance3D.new()
	_drag_near.set_meta("no_walk", true)
	_drag_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drag_near.material_override = LandWalls.hemp_material()
	_drag_root = Node3D.new()
	add_child(_drag_root)
	_drag_root.add_child(_drag_near)
	# İp iki yumruğun içinden geçer (önde sağ, arkada sol), sol yumruktan aşağı-geri omzun yanından kalkana iner. Yakın
	# parça kameranın çerçevesinde bir kez kurulur; uzak parça ucu 25 cm oynayınca (her karede değil).
	_drag_near.mesh = ThraceRoad.tube_mesh([DRAG_R + Vector3(0.06, 0.05, -0.1), DRAG_R, DRAG_L, DRAG_L + Vector3(-0.08, -0.22, 0.12),
		DRAG_L + Vector3(-0.12, -0.6, 0.45)], 0.009, Color("c8b080"))
	await hud.fade_to(0.0, 0.6)
	await hud.say("SPK_AZAPBASI", "D37O_AB_05")
	await hud.say("SPK_AZAP", ("D37O_HZ_01_T1" if Siege.outcome(41) == "41O.1" else "D37O_HZ_01") if _hizir else "D37O_AZ_01")
	player.frozen = false
	player.hold_both(DRAG_L, DRAG_R)      # iki el kalkanın ipinde (varsayılan eşya cebe)
	hud.set_objective(tr("UI_OBJ37O_DRAG"), DRAG_TO + Vector3(0, 1.4, 0))
	var t := 0.0
	var pot_t := 3.0
	var said := false
	while _sled.position.z < DRAG_TO.z - 2.5 and t < 150.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		if GameState.autotest:
			var goal := Vector3(_dodge_x(), O.y + 0.05, _sled.position.z + 3.2)
			player.global_position = player.global_position.move_toward(goal, dt * 3.0)
		# İp kayması: 1 sn içinde E
		_slip_t -= dt
		if _slip_t <= 0.0 and _slipping < 0.0:
			_slipping = 0.0
			hud.set_prompt(tr("UI_PROMPT37O_GRIP"))
			hud.bark("SPK_AZAPBASI", "D37O_AB_SLIP", 1.5)
		if _slipping >= 0.0:
			_slipping += dt
			if Input.is_action_just_pressed("interact") or (GameState.autotest and _slipping > 0.4):
				_slipping = -1.0
				_slip_t = randf_range(5.0, 7.0)
				hud.set_prompt("")
				Audio.sfx("cloth", -8.0, 1.2)
			elif _slipping > 1.0:
				_slipping = -1.0
				_slip_t = randf_range(5.0, 7.0)
				slips += 1
				hud.set_prompt("")
				_sled.position.z -= 2.0
				Audio.sfx("cloth", -4.0, 0.7)
		# Kızak ipin ucunda oyuncunun ardından gelir (en çok 1,4 m/sn); ip gerilir
		# İp boyu: oyuncu kızaktan 3,2 m'den fazla uzaklaşamaz (kızağı çekmeden koşulmaz)
		var away := player.global_position - _sled.position
		away.y = 0.0
		if away.length() > 3.2:
			var fixp := _sled.position + away.normalized() * 3.2
			player.global_position = Vector3(fixp.x, player.global_position.y, fixp.z)
		var tgt := Vector3(player.global_position.x, O.y, player.global_position.z - 2.4)
		if _slipping < 0.0 and _sled.position.distance_to(tgt) > 0.2:
			_sled.position = _sled.position.move_toward(tgt, dt * 1.4)
		var a := _sled.position + Vector3(0, 0.15, 0.55)
		_drag_root.global_transform = player.camera.global_transform
		var join := player.camera.to_global(DRAG_L + Vector3(-0.12, -0.6, 0.45))
		if join.distance_to(_drag_join) > 0.25 or a.distance_to(_drag_a) > 0.25:
			_drag_join = join
			_drag_a = a
			Bogaz.rope(_rope, a, join, clampf((3.4 - a.distance_to(join)) * 0.12, 0.0, 0.18))
		if fmod(t, 0.5) < dt:
			Kit.leke(self, _sled.position + Vector3(0, 0.015, 0), Vector2(0.95, 1.35), Color(0.24, 0.18, 0.12, 0.6))      # toprakta sürükleme izi (kutucuklardı)
		# Ateş çömlekleri: ıslık + gölge, sonra 2 m'lik yanan birikinti (8 sn)
		pot_t -= dt
		if pot_t <= 0.0:
			pot_t = randf_range(3.0, 4.5)
			_throw_pot(Vector3(player.global_position.x + randf_range(-2.0, 2.0), O.y, player.global_position.z + randf_range(3.0, 6.0)))
			if not said:
				said = true
				hud.bark("SPK_AZAPBASI", "D37O_AB_POT", 2.5)
		for pot: Array in _pots.duplicate():
			pot[2] -= dt
			if pot[2] <= 0.0:
				if is_instance_valid(pot[0]):
					(pot[0] as Node3D).queue_free()
				_pots.erase(pot)
				continue
			var c: Vector3 = pot[1]
			for who: Vector3 in [player.global_position]:
				if Vector2(who.x - c.x, who.z - c.z).length() < 1.1 and pot.size() <= 3:
					pot.append(true)
					burns += 1
					player.hurt(20.0, c)
					hud.bark("SPK_TOLGA", "D37O_T_BURN", 2.0)      # yerdeki ateş (taş repliği çalıyordu)
		if t > 14.0 and t < 14.0 + dt * 2.0:
			hud.bark("SPK_TOLGA", "D37O_T_DRAG", 3.0)
	hud.set_prompt("")
	hud.set_objective("")
	if GameState.autotest:
		print("TASIMA6FAZ faz=surukle t=%.1f" % t)
	player.release_both()                    # ip bırakılır
	player.frozen = true
	if _hizir:
		# Hızır'ın akıbeti: ip üç kez kaydıysa ya da çekiş uzadıysa (ateş birikintilerinde oyalanıldı) yetişmez
		var fell := slips >= 3 or t >= 120.0
		GameState.flags["hizir_fell"] = fell
		await hud.say("SPK_AZAP", "D37O_HZ_FELL" if fell else "D37O_HZ_02")
	else:
		await hud.say("SPK_AZAP", "D37O_AZ_02")
	await hud.say("SPK_AZAPBASI", "D37O_AB_06")


func _dodge_x() -> float:
	var x := player.global_position.x
	for pot: Array in _pots:
		var c: Vector3 = pot[1]
		if absf(c.z - player.global_position.z) < 3.0 and absf(c.x - x) < 1.8:
			x = c.x + (2.2 if c.x <= x else -2.2)
	return clampf(x, PLANK_X - 11.0, PLANK_X + 11.0)      # eski −20 … 2 (kalas x −9)


func _throw_pot(at: Vector3) -> void:
	# Ateş çömleği: ağzı bezle tıkalı testi, düşerken döner (düz bir küreydi)
	var pot := Node3D.new()
	add_child(pot)
	pot.position = Vector3(at.x, _sur_ust_y() + 1.5, _sur_dis_z())
	if Mutfak.esya(pot, "esya/el/esya_testi", Vector3(0, -0.2, 0), Vector3(0.32, 0.42, 0.32), 0.0) == null:
		Props.ball(pot, 0.18, Vector3.ZERO, Color("8a5a3a"), Vector3.ONE, 8)
	Flame.add(pot, Vector3(0, 0.2, 0), 0.16, 0.34, 0.6)
	pot.create_tween().tween_property(pot, "rotation", Vector3(randf_range(3.0, 5.0), 0, randf_range(-1.5, 1.5)), 1.0)
	Audio.sfx("whoosh_fly", -8.0, 0.9)
	var mark := Kit.leke(self, at + Vector3(0, 0.03, 0), Vector2(2.7, 2.7), Color(0.05, 0.03, 0.02, 0.85))
	var tw := pot.create_tween()
	tw.tween_property(pot, "position", at + Vector3(0, 0.2, 0), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		pot.queue_free()
		if is_instance_valid(mark):
			mark.queue_free()
		Audio.sfx("explosion_small", -6.0, 1.1)
		for k in 5:
			var sh := Props.ball(self, 0.08, at + Vector3(0, 0.3, 0), Color("8a5a3a"), Vector3.ONE, 4)
			var st := sh.create_tween()
			st.tween_property(sh, "position", at + Vector3(randf_range(-1, 1), 0.05, randf_range(-1, 1)), 0.3)
		var f := Vfx.fire(self, at, 1.0)
		_pots.append([f, at, 8.0]))


func _drop_cymbal_and_shield() -> void:
	for n in [_cymbal, _shield]:
		if is_instance_valid(n):
			# Aşağı, görüşün dışına iner, sonra silinir
			var tw := (n as Node3D).create_tween()
			tw.tween_property(n, "position", (n as Node3D).position + Vector3(0, -0.9, 0.2), 0.3)
			tw.tween_callback(n.queue_free)
	_cymbal = null
	_shield = null
	_cym_l = null
	_cym_r = null
	player.release_both()
	player.free_hold = Vector3.INF
	player.show_remote(true)


# ---------------------------------------------------------------- şafak

func _dawn() -> void:
	await hud.fade_to(1.0, 0.8)
	# Barikattan Urban'ın topuna geçiş başlıksızdı (17o/22o/32o'daki kalıp: kararmada yer ve saat kartı)
	await hud.card([[tr("UI_CH37O_DAWN"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	if is_instance_valid(_rope):
		_rope.queue_free()
	if is_instance_valid(_drag_root):
		_drag_root.queue_free()
	walls.make_dawn(0.01)
	player.global_position = gun.position + Vector3(3.2, 0.05, 7.4)      # Urban'ın 3.4 m önü (5.7 m öteden konuşuyordu)
	urban.face_toward(player.global_position)
	player.face(urban.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	var ok := barrels_down >= 3
	await hud.say("SPK_TOLGA", "D37O_T_END_OK" if ok else "D37O_T_END_BAD")
	await hud.say("SPK_URBAN", "D37O_U_03")
	await hud.say("SPK_TOLGA", "D37O_T_U2")
	await hud.say("SPK_URBAN", "D37O_U_04")
	await hud.say("SPK_NIHAT", "D37O_N_END")
	_outcome = "37O.1" if ok else "37O.2"
	Siege.record(37, _photo, "SIEGE_NOTE_37O_%s" % _outcome.split(".")[1])


func _on_focus(id: String) -> void:
	var k := ""
	match id:
		"turgut":
			if phase == "cymbal" and not _took_cymbal:
				k = "UI_PROMPT37O_CYMBAL"
		"plank":
			if phase == "plank" and not _carrying_plank and not _plank_down:
				k = "UI_PROMPT37O_PLANK"
		"edge":
			if phase == "plank" and _carrying_plank:
				k = "UI_PROMPT37O_DROP"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	match id:
		"turgut":
			if phase == "cymbal" and not _took_cymbal:
				_give_cymbal()
		"plank":
			if phase == "plank" and not _carrying_plank and not _plank_down:
				_carrying_plank = true
				player.speed_mult = 0.6
				_plank_carried = Node3D.new()
				_plank_carried.position = Vector3(-0.45, -0.25, -4.0)      # sol omuzda, sol el tutar (havada asılıydı)
				player.camera.add_child(_plank_carried)
				player.free_hold = Vector3(-0.4, -0.32, -0.7)
				Props.box(_plank_carried, Vector3(0.4, 0.1, 8.0), Vector3.ZERO, Color("6a4a2c"))
				Props.strip_outlines(_plank_carried)
				if EsyaModel.k38(_plank_carried, "esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez", "golge": false}) != null:      # G38
					player.sol_tut(Vector3(-0.27, -0.27, -0.72), Vector3.FORWARD)      # yumruk kalasın iç kenarında
				Audio.sfx("wood_creak", -6.0, 0.9)
		"edge":
			if phase == "plank" and _carrying_plank:
				_carrying_plank = false
				player.speed_mult = 1.0
				player.free_hold = Vector3.INF
				if is_instance_valid(_plank_carried):
					_plank_carried.queue_free()
				if _kalas_kopru:
					_kalas_indir()
					return
				# Kalas kıyıdan kıyıya iner: uçlar kıyılara çarpar, toz
				_plank = Node3D.new()
				add_child(_plank)
				_plank.position = Vector3(PLANK_X, 0.06, (EDGE_Z + FAR_Z) * 0.5 - 0.6)
				var body := Props.solid(_plank, Vector3(0.55, 0.12, EDGE_Z - FAR_Z + 1.6), Vector3.ZERO, Color("6a4a2c"))
				body.set_meta("no_climb", true)
				_plank.rotation.x = deg_to_rad(-60.0)
				var tw := _plank.create_tween()
				tw.tween_property(_plank, "rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func():
					Vfx.dust(self, Vector3(PLANK_X, 0.1, FAR_Z), 0.6)
					Vfx.dust(self, Vector3(PLANK_X, 0.1, EDGE_Z), 0.6)
					Audio.sfx("land_thud", -2.0, 0.8))
				_plank_down = true
				for i in 3:
					squad[i].position = Vector3(PLANK_X + [-1.4, 1.4, 2.4][i], 0.0, EDGE_Z + 1.6 + i * 0.6)


## Yeni set: ekibin getirdiği kalas setin kalas köprüsüdür (SurOyunParca.KalasKopru, hendeği ayaklarıyla aşan ≥ 21,8 m kalas).
## Köprünün ortasında bir mil (pivot) düğümüne alınır: eski kalas gibi ucu kalkık gelip kıyılara oturur, üstünde yürünürken
## dengeyle hafifçe yalpalar (_plank.rotation.z). Çarpışması inince açılır (tak).
func _kalas_indir() -> void:
	var k := _kalas_kopru
	var orta := Vector3(PLANK_X, PLANK_Y, (sur.hendek_z0() + sur.hendek_z1()) * 0.5)
	_plank = Node3D.new()
	add_child(_plank)
	_plank.global_position = orta
	var gt := k.global_transform
	k.get_parent().remove_child(k)
	_plank.add_child(k)
	k.global_transform = gt
	k.call("tak")
	_plank.rotation.x = deg_to_rad(-14.0)          # uzak ucu havada gelir (eski −60°: 18 m'lik kalas, 22 m'lik köprü)
	_plank.position.y += 1.2
	var tw := _plank.create_tween()
	tw.tween_property(_plank, "rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_plank, "position:y", orta.y, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		Vfx.dust(self, Vector3(PLANK_X, _far_y() + 0.1, FAR_Z), 0.6)
		Vfx.dust(self, Vector3(PLANK_X, PLANK_Y + 0.1, EDGE_Z), 0.6)
		Audio.sfx("land_thud", -2.0, 0.8))
	_plank_down = true
	for i in 3:
		squad[i].position = Vector3(PLANK_X + [-1.4, 1.4, 2.4][i], PLANK_Y, EDGE_Z + 1.6 + i * 0.6)


func _process(delta: float) -> void:
	_t += delta
	if phase == "stockade" and not _haulers.is_empty():
		_haul_tick()
		for s in _haulers:
			if is_instance_valid(s) and s.visible and not s.has_meta("stage_walk"):
				Stage.plant_feet(s, _floor_y)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(37, _outcome)
	await Siege.show_page(hud, 37)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(37)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW37O_TITLE")
	c.nodes = [
		{"id": "urban", "key": "FLOW37O_URBAN", "pos": Vector2(0.5, 0.1)},
		{"id": "beat", "key": "FLOW37O_BEAT", "pos": Vector2(0.5, 0.22)},
		{"id": "plank", "key": "FLOW37O_PLANK", "pos": Vector2(0.5, 0.34)},
		{"id": "stockade", "key": "FLOW37O_STOCKADE", "pos": Vector2(0.5, 0.46)},
		{"id": "drag", "key": "FLOW37O_DRAG", "pos": Vector2(0.5, 0.58)},
		{"id": "37O.1", "key": "FLOW_37O_1", "pos": Vector2(0.3, 0.72), "outcome": true},
		{"id": "37O.2", "key": "FLOW_37O_2", "pos": Vector2(0.7, 0.72), "outcome": true},
	]
	c.edges = [["urban", "beat"], ["beat", "plank"], ["plank", "stockade"], ["stockade", "drag"], ["drag", "37O.1"], ["drag", "37O.2"]]
	for k in ["urban", "beat", "plank", "stockade", "drag"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("37o"),
		tr("UI_CH37O_STATS") % [beats_good, BEATS, barrels_down, BARRELS, falls, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "37O.1", "lose": "37O.2"}.get(v, "37O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("37", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and _took_cymbal and _plank_down
	ok = ok and beats_done == BEATS and _sled != null and _sled.position.z >= DRAG_TO.z - 2.6
	if v in ["", "trespass"]:
		# Kalkan kalkıkken vurulan zil kötü sayılır; yaylımlar rastgele aralıkla gelir (4,5–6,5 sn), bot her yaylımda kalkanı
		# kaldırır ve 2–3 vuruş kaybeder: iyi vuruş 11–14 arası oynar. 10 altı ritim denetiminin bozulduğunu gösterir.
		ok = ok and beats_good >= 10 and arrows == 0 and falls == 0 and barrels_down >= 3 and _duel_won and cam.done
		# Zil ve kalkan yürüyüşten sonra elde/kamerada kalmaz
		ok = ok and _cymbal == null and _shield == null and player.camera.get_child_count() == _cam_children
		if v == "trespass":
			ok = ok and trespass.caught >= 1
	else:
		ok = ok and falls >= 1 and not _duel_won
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s zil=%d/%d ok=%d düşüş=%d fıçı=%d düello=%s foto=%s kızak=%s plank=%s)" % [expected, _outcome,
			not page.is_empty(), beats_good, beats_done, arrows, falls, barrels_down, _duel_won, cam != null and cam.done,
			_sled.position if _sled else null, _plank_down])
	print("AUTOTEST %s chapter=37o variant=%s outcome=%s beats=%d/%d arrows=%d falls=%d barrels=%d/%d cuts=%d stones=%d slips=%d burns=%d duel=%s caught=%d sur=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, beats_good, BEATS, arrows, falls, barrels_down, BARRELS, cuts, stone_hits, slips, burns, _duel_won,
		trespass.caught, "eski" if sur.eski_mi else "yeni"])
	get_tree().quit(0 if ok else 1)


# ================================================================ yürüyüş kanıtı (=yuru) ve kareler (=kare)

## TAŞIMA-6. Gerçek Player botu bölümün yürünen yollarını gerçek ileri tuşuyla yürür, etkileşimleri gerçek E tuşuyla yapar:
## batarya (Turgut, zil) → [yürüyüş ritimdir, bölüm iter: ölçülmez] → kalas yığını (E) → kıyı (E: kalas iner) → kalasın
## üstünden karşı uca → parateikhion açıklığından terasa → moloz eteği → kanca yeri → [düello ve çekiş ölçülmez] →
## sürükleme yolu (DRAG_FROM → DRAG_TO). Denge ibresi ve ritim bu kipte çalışmaz (yalnız zemin ve yol). Satır:
## TASIMA37OYURU bacak=… sure=… yol=… takilma=… dusme=… ; son satır TASIMA37OYURU OZET …
## =kare: aynı yol, oyuncunun kamerasından 6 an (--dialogshots klasörüne an_XX_*.jpg; bütçe satırı TASIMA37OKARE).
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "tus_yok": 0, "sure": 0.0, "yol": 0.0}
var _kare_n := 0


func _yuru() -> void:
	Engine.time_scale = 1.0
	var kare := GameState.autotest_variant == "kare"
	var set_ad := "eski" if sur.eski_mi else "yeni"
	hud.set_fade(0.0)
	for i in 10:
		await get_tree().physics_frame
	var teras_z := 19.0 if sur.eski_mi else float(sur.teras()["z1"]) - 1.0
	print("TASIMA37OYURU set=%s kalas_x=%.1f kiyi_z=%.1f uc_z=%.1f yuruyus=%s>%s fici_z=%.1f kanca=%s surukle=%s>%s teras_z=%.1f" % [set_ad,
		PLANK_X, EDGE_Z, FAR_Z, MARCH_FROM, MARCH_TO, BARREL_Z, _stockade_spot().snapped(Vector3.ONE * 0.1), DRAG_FROM, DRAG_TO, teras_z])
	# 0. Batarya: Turgut zili uzatır (E)
	player.global_position = gun.position + Vector3(3.2, 0.05, 7.4)
	phase = "cymbal"
	player.frozen = false
	var tg := turgut.global_position
	var yon := player.global_position - tg
	yon.y = 0.0
	await _yb("turgut", tg + yon.normalized() * 1.3, tg + Vector3(0, 1.5, 0))
	await _tus()
	if not _took_cymbal:
		_yz["tus_yok"] += 1
		_give_cymbal()
	# 1. Yürüyüşün başı (bölük ve davulcu); ritim bacağı ölçülmez
	player.global_position = MARCH_FROM + Vector3(0, 0.05, 0)
	_place_squad(MARCH_FROM)
	for s in squad:
		s.visible = true
	drummer.visible = true
	player.face(Vector3(0, 4.0, 15.0))
	if "--sonda37" in OS.get_cmdline_user_args():
		# kameranın önünde 14 m içindeki görünen ağlar (kare an_01'de sol üstteki yakın yapı)
		await get_tree().process_frame
		var eye := player.camera.global_position
		var fwd := -player.camera.global_transform.basis.z
		for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			var g := n as GeometryInstance3D
			if not g.is_visible_in_tree():
				continue
			var bb := g.get_aabb()
			if g is MultiMeshInstance3D:
				continue
			var c := g.global_transform * bb.get_center()
			var to := c - eye
			if to.length() < 14.0 and to.normalized().dot(fwd) > 0.2:
				print("SONDA37 %s c=%s d=%.1f boy=%s ebeveyn=%s ova=%s zemin=%.2f" % [str(g.get_path()).right(110), c.snapped(Vector3.ONE * 0.1), to.length(),
					bb.size.snapped(Vector3.ONE * 0.1), (g.get_parent() as Node3D).global_position.snapped(Vector3.ONE * 0.01) if g.get_parent() is Node3D else Vector3.INF,
					assault._ova.global_position if assault._ova else Vector3.INF, sur.dis_zemin_y(c.x, c.z)])
	if kare:
		await _kare("yuruyus")
	player.global_position = MARCH_TO + Vector3(0, 0.05, 0)
	_place_squad(MARCH_TO)
	_drop_cymbal_and_shield()
	# 2. Kalas: yığından al (E), kıyıya taşı (E)
	phase = "plank"
	await _yb("kalas_yigini", PLANK_PILE + Vector3(2.0, 0, 0), PLANK_PILE + Vector3(0.5, 0.5, 0))
	await _tus()
	if not _carrying_plank:
		_yz["tus_yok"] += 1
		_on_interact("plank")
	await _yb("kiyi", Vector3(PLANK_X, 0, EDGE_Z + 1.6), Vector3(PLANK_X, PLANK_Y + 0.6, EDGE_Z))
	await _tus()
	if not _plank_down:
		_yz["tus_yok"] += 1
		_on_interact("edge")
	await get_tree().create_timer(1.0, false).timeout
	if kare:
		player.face(Vector3(PLANK_X, _far_y() + 1.5, FAR_Z))
		await _kare("kalas_indi")
	# 3. Kalasın üstünden karşıya (zemin: kalas; düşen sayılır)
	await _yb("kalas_orta", Vector3(PLANK_X, 0, (EDGE_Z + FAR_Z) * 0.5), _barikat_orta() + Vector3(0, 1.5, 0))
	if kare:
		await _kare("kalas_ortasi")
	await _yb("kalas_uc", Vector3(PLANK_X, 0, FAR_Z - 0.4), Vector3(PLANK_X, _far_y() + 1.5, teras_z))
	# 4. Terasa (yeni: parateikhion yalnız kalasın önünde açık), moloz eteği, kanca yeri
	if not sur.eski_mi:
		# eski sette kalasın ucu moloz dilinin yanında, düz zeminde: doğrudan kanca yerine
		await _yb("teras", Vector3(PLANK_X, 0, teras_z), Vector3(0.0, 1.0, teras_z))
		await _yb("yamac_etegi", Vector3(-3.5, 0, teras_z), _barikat_orta() + Vector3(0, 1.0, 0))
	phase = "stockade"
	giust.visible = true
	giust.look_target = player
	for i in 3:
		var s := squad[3 + i]
		var sz := SPOT_Z + 1.4
		s.position = Vector3(-1.6 + i * 1.6, _floor_y(-1.6 + i * 1.6, sz), sz)
		s.rotation.y = PI
	for i in 3:
		squad[i].visible = false
	drummer.visible = false
	_make_haulers()
	_haul_place(_haul_spots(_next_barrel(), _stockade_spot()), true)      # ip çekenler yerlerinde (kökte iç içe durmasınlar)
	await _yb("kanca_yeri", _stockade_spot(), _barikat_orta() + Vector3(0, 0.8, 0))
	if "--sonda37" in OS.get_cmdline_user_args():
		_sonda37_kanca()
	if kare:
		await _kare("barikat")
		# yandan (ip çekenler kanca yeriyle fıçı arasında: Giustiniani'yi örtmesinler)
		var yan := _stockade_spot() + Vector3(2.2, 0, 0.4)
		player.global_position = Vector3(yan.x, _out_y(yan.x, yan.z) + 0.05, yan.z)
		player.face(giust.global_position + Vector3(0, 1.6, 0))
		await _kare("giustiniani")
	# 5. Geri: sürükleme yolu (ova)
	phase = "drag"
	for s in _haulers:
		s.visible = false
	player.global_position = DRAG_FROM + Vector3(0, 0.05, 0)
	await _yb("surukle", DRAG_TO, DRAG_TO + Vector3(0, 1.4, 0))
	if kare:
		player.global_position = DRAG_FROM + Vector3(0, 0.05, 8.0)
		player.face(_barikat_orta() + Vector3(0, 3.0, 0))
		await _kare("geri_bakis")
		print("TASIMA37OKARE BITTI")
		get_tree().quit(0)
		return
	print("TASIMA37OYURU OZET set=%s bacak=%d takilma=%d dusme=%d tus_yok=%d sure=%.1f yol=%.1f zil=%s kalas=%s" % [set_ad,
		_yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["tus_yok"], _yz["sure"], _yz["yol"], _took_cymbal, _plank_down])
	get_tree().quit(0)


## Sonda (yalnız --sonda37): kanca yerinin kamerasının önünde 12 m içindeki görünen her şey (ağlar ve MultiMesh örnekleri),
## altındaki zemin (aşağı ışın) ile: kare an_04'teki gri çokgenler ne, havada mı
func _sonda37_kanca() -> void:
	var eye := player.camera.global_position
	var fwd := -player.camera.global_transform.basis.z
	var zem := func(p: Vector3) -> float:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.05, 0), p - Vector3(0, 6.0, 0))
		q.collision_mask = 1
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		return (h["position"] as Vector3).y if not h.is_empty() else -INF
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		if g is MultiMeshInstance3D and g.has_meta("xforms"):
			for xf: Transform3D in g.get_meta("xforms"):
				var c := g.global_transform * xf.origin
				var to := c - eye
				if to.length() < 12.0 and to.normalized().dot(fwd) > 0.5:
					print("SONDA37K mm %s c=%s zemin=%.2f fark=%.2f" % [str(g.get_path()).right(70), c.snapped(Vector3.ONE * 0.01), zem.call(c), c.y - float(zem.call(c))])
		elif not (g is MultiMeshInstance3D):
			var c := g.global_transform * g.get_aabb().get_center()
			var to := c - eye
			if to.length() < 12.0 and to.normalized().dot(fwd) > 0.5 and g.get_aabb().size.length() > 0.5:
				print("SONDA37K ag %s c=%s boy=%s" % [str(g.get_path()).right(90), c.snapped(Vector3.ONE * 0.01), g.get_aabb().size.snapped(Vector3.ONE * 0.1)])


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


## Tek bacak: hedefe yürü (gerçek ileri tuşu), varınca bak. =kare: ışınlanır (zemine).
func _yb(ad: String, to: Vector3, bak: Vector3) -> void:
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	if GameState.autotest_variant == "kare":
		player.global_position = Vector3(to.x, _out_y(to.x, to.z) + 0.05, to.z)
		player.velocity = Vector3.ZERO
	else:
		while t < 40.0:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if player.velocity.y < -7.0:
				dus += 1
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
	_yz["dusme"] += dus
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA37OYURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d son=%s odak=%s" % [ad, t, yol, takil, dus,
		player.global_position.snapped(Vector3.ONE * 0.1), player.focus_id])


func _kare(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):      # tests/ pakete girmez: preload bölümü indirilen oyunda derletmiyordu
		load("res://tests/_ist/tasima7_pik.gd").uygula(self)
	for k in 20:
		await get_tree().process_frame
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):
		load("res://tests/_ist/tasima7_pik.gd").yaz(self, ad)      # --pik7=x,y;… (TAŞIMA-7 sondası; argümansız hiçbir şey yapmaz)
	# bütçe: bu bakışta 4 karenin ortalama çizim çağrısı ve ilkel sayısı (eski ↔ yeni aynı kameradan)
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA37OKARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])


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
	# Yürüyüş: bölük, davulcu, zil
	_give_cymbal()
	player.global_position = Vector3(PLANK_X, PLANK_Y + 0.05, 52.0 + O.z)
	_place_squad(Vector3(PLANK_X, 0, 52.0 + O.z))
	for s in squad:
		s.visible = true
	drummer.visible = true
	player.face(Vector3(0, 4.0, 15.0))
	meter.enabled = true
	await get_tree().create_timer(0.8, false).timeout
	await _shot_png("c37o_01_march.png")
	meter.enabled = false
	# Barikat: fıçılar, Giustiniani, kanca
	giust.visible = true
	player.global_position = _stockade_spot()
	player.face(_barikat_orta() + Vector3(0, 2.0, 0))
	_hook = SeaBattle.hook(self, _barrels[1].global_position + Vector3(0, 0.9, 0), player.global_position + Vector3(0.4, 1.1, 0))
	await get_tree().create_timer(0.5, false).timeout
	await _shot_png("c37o_02_stockade.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	if sur.eski_mi:
		cv.global_position = Vector3(-14.0, 3.5, 40.0)
		cv.look_at(Vector3(-2.0, 1.0, 18.0), Vector3.UP)
	else:
		# aynı bakış (kıyının ardından kalasa ve gediğe), yeni hendeğin yerinde
		cv.global_position = Vector3(PLANK_X - 5.0, PLANK_Y + 3.5, EDGE_Z + 3.0)
		cv.look_at(_barikat_orta() + Vector3(-2.0, 0.0, 1.4), Vector3.UP)
	cv.fov = 62.0
	cv.make_current()
	_on_interact_force_plank()
	await get_tree().create_timer(0.8, false).timeout
	await _shot_png("c37o_cover.png")
	get_tree().quit()


func _on_interact_force_plank() -> void:
	phase = "plank"
	_carrying_plank = true
	_on_interact("edge")
