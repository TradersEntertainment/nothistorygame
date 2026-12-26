extends Node3D
## Bölüm 37 (yalnız Osmanlı tarafı) — İlk Hücum (Tolga · 18 Nisan 1453 gecesi, Mesoteichion). docs/OTTOMAN_NEW_B.md §1.
##
## Bir haftalık bombardımandan sonra Sultan dış surun yıkılan yerine örülen barikata ilk büyük gece hücumunu emreder.
## Giustiniani'nin adamları dört saat dayanır, hücum püskürtülür. Tolga Urban'ın kâtibidir; bu gece azaplarla gider.
##   0. Batarya: Urban ve Azap Bölükbaşı Turgut; zili al (E).
##   1. Zil ve kalkan: davulla zili çal (RowMeter, Space; 16 vuruş). Ok yaylımında C basılı: hasır kalkan başın üstünde.
##   2. Kalas köprü: kalası ekiple hendeğe taşı, indir (E); üstünden ilk sen geç (BalanceMeter, A/D). Düşersen hendeğin
##      dibinden karşı duvara tırman (Space ile tutun, nefes).
##   3. Barikat: gedik baştan kapalı (toprak dolu fıçı, kazık, dal örgüsü). Fıçılara kanca at (nişan + E), hep birlikte çek
##      (Space ritmi; barikatın ardındaki baltacı ipi keser). Her fıçı ardındaki örgüyü de götürür, delik büyür. Taşı ve oku
##      surda, barikatın ardında görünen kişiler atar. İkinci fıçıda geçit açılır, Cenevizliler çıkar (WaveRunner). Üçüncü
##      fıçıda yol açılır, fıçı işi biter: bölük gediğe yüklenir, Giustiniani yedekle karşılar, boru geri çağırır.
##      Tespit: barikatın üstünde Giustiniani.
##   4. Geri: yaralı azabın hasır kalkanını ipinden çek (W; ip kayınca E), ateş çömleklerinin birikintilerinden kaçın.
##   37O.1 Barikat yer yer söküldü (≥3 fıçı) · 37O.2 Barikat çizik almadı
##   --autotest[=lose]   (varsayılan: 37O.1; =lose: geç vurur, kalastan bir kez düşer, düelloyu kaybeder)

const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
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
const YOL_FICI := 3                    # bu kadar fıçı sökülünce yol açılır: kanca işi biter, gediğe yüklenilir
const FICI_SIRA := [2, 1, 3, 0, 4]     # ortadan yanlara: yan yana iki parça göçünce insan geçer
const YUKLEN_SURE := 35.0              # oyuncu gediğe gelmezse boru yine çalar
const GUDUK_Y := 1.12                  # gedikte surdan kalan alt sıranın üstü (fıçılar ve örgü bunun ya da molozun üstünde)
const ORGU_Y := 1.15                   # örgünün boyu (kazık uçları biraz daha yüksek)
const BASAMAK_Y := 0.5                 # örgünün ardındaki savunan basamağı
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
var _uyanik := 1.0        # yürüyüşün düzenine göre surdakilerin oyuncuya atma sıklığı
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
var _orgu_toprak: Array[Node3D] = []   # örgünün dibindeki toprak yığını (aynı sıra); örgü göçünce yerinde ezilir
var _orgu: Array[Node3D] = []          # her fıçının ardındaki örgü parçası (aynı sıra); fıçıyla birlikte göçer
var _basamak: Array[Node3D] = []       # parçanın ardındaki tahta basamak
var _savunan: Array[Person] = []       # basamaktaki Cenevizli (aynı sıra; 3: Giustiniani)
var _nis: Array[Node] = []             # savunanların nişancıları (aynı sıra; null olabilir)
var _baltaci: Person                   # ipi kesen
var _tasci: Array[Node] = []           # sur yolunda taş atanların nişancıları
var _haul_ben: MeshInstance3D          # oyuncunun kendi ipi (kancadan ellerine)
var _yukleniyor := false
var _yuklen_won := false
var IP_Z := 17.2                       # azapların ip yerlerinin ölçüldüğü çizgi (dış yüzün 0,6 m dışı)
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
	meter.sound = ""      # karada (zil, kanca çekme): kürek şapırtısı değil, işin kendi sesi
	hud.add_child(meter)
	meter.stroke.connect(func(good: bool): _strokes.append(good))
	balance = BalanceMeter.new()
	balance.label_text = tr("UI_OBJ37O_CROSS")
	balance.visible = false
	hud.add_child(balance)
	balance.place_bottom()
	sur = SurSet.sec("37o", ESKI_SUR)
	# 18 Nisan: hendek henüz dolmadı (ilk hücum); kalas köprüyü bölük getirir (_plank_phase): inince takılır. Hendeği yaka
	# yüksekliğinde kesen taş bölme yok: kalasın 6 m yanındaydı, üstünden yürünüyordu. Bataryanın yan sepet duvarı arkada açık:
	# Urban'la oradan ovaya çıkılır. Set emanetten istenir: 41o'dan yürüyerek gelinir.
	if sur.eski_mi:
		walls = LandWalls.new()
		walls.gun_gate = true
		walls.gun_gate_ayrinti = true
		add_child(walls)
	else:
		_yeni_yerlesim()
		walls = SurSetSahne.al(self, sur, {"dolgu": 0.0, "kalas": false, "hendek_bolme": false, "gun_gate": true, "gun_gate_ayrinti": true})
	if not sur.eski_mi:
		_kalas_kopru = (walls as SurSetSahne).kesim["parca"].get("kalas")
		_kopru_kur()
	walls.set_repair(4 if sur.eski_mi else 6)      # yeni set: gediğin ardı da dolgulu (4'te ortası açık kuruluyor, yol baştan açıktı)
	_beden_indir()
	gun = walls.build_great_gun()
	_batarya_kapisi()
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
	trespass = Trespass.attach(self, player, hud, _iceride, _stockade_spot)
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Gedikte surdan kalan sıra: görünen ağ basamak basamak 2–4 m'ye çıkıyordu, katısı ise düz 1 m. Barikatın yan fıçıları,
## savunanlar ve dövüşenler taşın içinde duruyordu. Bu bölümde görünen de katı kadar: gedikteki taşın üstü kırpılır, iki uçta
## sağlam bedene yaslanan kırık taşlar yükselir. Set sonraki bölümle ortak: asıl ağ bölümden çıkarken geri gelir.
func _beden_indir() -> void:
	if sur.eski_mi:
		return
	var z0 := sur.dis_sur_z0()
	var z1 := sur.dis_sur_z1()
	var kutu := AABB(Vector3(-3.9, 1.55, z0 + 0.1), Vector3(7.8, 2.0, z1 - z0 - 0.2))
	var mat: Material = null
	var kirpilan := 0
	var onarim := (walls as SurSetSahne).gedik_onarim
	for m: MeshInstance3D in walls.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or (onarim != null and onarim.is_ancestor_of(m)):
			continue
		if not (m.global_transform * m.get_aabb()).intersects(kutu):
			continue
		var n := _beden_kirp(m, z0 - 0.03, z1 + 0.03)
		if n > 0:
			kirpilan += n
			if mat == null:
				mat = m.material_override if m.material_override != null else m.get_active_material(0)
	print("BEDEN37O kirpilan=%d" % kirpilan)
	var rn := RandomNumberGenerator.new()
	rn.seed = 3741
	if mat != null:      # yeni sette alçak taş ve uçlardaki kırık taşlar surun kendisinden gelir (IstSurlar._gedik)
		var ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
		var en := z1 - z0
		for sx: float in [-1.0, 1.0]:
			for k in 5:
				ag.kutu(Vector3(sx * 3.87, 0.2, z0 + en / 5.0 * k), Vector3.RIGHT, Vector3.BACK, 0.26, rn.randf_range(1.6, 3.2), en / 5.0)
		ag.mesh_ekle(self, mat, "GedikBeden37o")
	var tas: Array = []
	for i in 22:
		var tx := (1.0 if i % 2 == 0 else -1.0) * rn.randf_range(1.9, 3.6)
		tas.append([Vector3(tx, GUDUK_Y - 0.03, rn.randf_range(z0 + 0.12, z0 + 0.62)), rn.randf_range(0.06, 0.17), rn.randf() < 0.25])
	var kok := Node3D.new()
	kok.name = "GudukTas"
	add_child(kok)
	Moloz.serp(kok, tas, rn, "GudukTas_Tas")


## m'nin gedik ağzındaki (|x| < 4, z0…z1) üçgenlerinden 1,55 m'yi aşanların üstünü GUDUK_Y'ye indirir; kaç üçgen kırpıldı
func _beden_kirp(m: MeshInstance3D, z0: float, z1: float) -> int:
	var g := m.global_transform
	var gi := g.affine_inverse()
	var eski := m.mesh
	var dizi: Array = []
	var n := 0
	for si in eski.get_surface_count():
		var a := eski.surface_get_arrays(si)
		dizi.append(a)
		if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			ix = a[Mesh.ARRAY_INDEX]
		var dv := g * v
		var say := (ix.size() if not ix.is_empty() else v.size()) / 3
		var degisti := false
		for t in say:
			var i0 := ix[t * 3] if not ix.is_empty() else t * 3
			var p0 := dv[i0]
			if absf(p0.x) > 4.02 or p0.z < z0 or p0.z > z1:
				continue
			var i1 := ix[t * 3 + 1] if not ix.is_empty() else t * 3 + 1
			var i2 := ix[t * 3 + 2] if not ix.is_empty() else t * 3 + 2
			var p1 := dv[i1]
			var p2 := dv[i2]
			if absf(p1.x) > 4.02 or absf(p2.x) > 4.02 or p1.z < z0 or p1.z > z1 or p2.z < z0 or p2.z > z1:
				continue
			if absf(p0.x + p1.x + p2.x) > 11.96 or maxf(p0.y, maxf(p1.y, p2.y)) < 1.55:
				continue
			for i: int in [i0, i1, i2]:
				if dv[i].y > GUDUK_Y:
					v[i] = gi * Vector3(dv[i].x, GUDUK_Y - 0.005, dv[i].z)
			degisti = true
			n += 1
		if degisti:
			a[Mesh.ARRAY_VERTEX] = v
	if n == 0:
		return 0
	var ym := ArrayMesh.new()
	for si in eski.get_surface_count():
		ym.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dizi[si])
		ym.surface_set_material(ym.get_surface_count() - 1, eski.surface_get_material(si))
	m.mesh = ym
	tree_exiting.connect(func():
		if is_instance_valid(m):
			m.mesh = eski)
	return n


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
	# Fıçılar gediğin ağzında, sur yüzünün içinde (iki yanı duvara dayanır; 0,6 m dışarıdayken yamaçta aralıklı duruyordu)
	BARREL_Z = sur.dis_sur_z1() - 0.45
	IP_Z = sur.dis_sur_z1() + 0.6
	SPOT_Z = IP_Z + (22.6 - 16.6)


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
			var boy2 := (sur.ova_y() + 0.12 - dip) / cos(deg_to_rad(15.0)) + 0.7
			var lad2 := Ladder.new(boy2, 15.0, Color("6a4a2c"))
			lad2.position = Vector3(PLANK_X + sx, dip, sur.hendek_z1() - (boy2 - 0.7) * sin(deg_to_rad(15.0)) - 0.1)
			lad2.rotation.y = PI
			add_child(lad2)
	Scenery.ground_detail(self, Rect2(-30.0, 37.5 + O.z, 60.0, 70.0), 380, func(_x: float, _z: float) -> float: return O.y, Color("2e3a24"), 3701)
	# Kalas yığını (ekip buradan alır)
	for k in 3:
		# ASCI 44: 16,5 m'lik üç düz kutuydu; ikişer boy kalas, uçları kademeli
		for s: float in [-1.0, 1.0]:
			# ikisi yan yana yerde, biri üstlerinde (basamak gibi havada duruyorlardı)
			var tahta := _kalas_yap()
			tahta.position = PLANK_PILE + Vector3([0.0, 0.36, 0.19][k] + s * 0.02, [0.06, 0.06, 0.165][k], s * (4.0 + 0.18 * (k % 2)))
			tahta.rotation_degrees.y = s * (1.0 - k) * 0.8
			tahta.set_meta("no_bake", true)      # köprüye giden yığından eksilir
			_kalaslar.append(tahta)
	Props.interactable(self, "plank", Vector3(2.2, 1.4, 4.0), PLANK_PILE + Vector3(0.5, 0.7, 0))
	Props.interactable(self, "edge", Vector3(3.0, 1.8, 1.6), Vector3(PLANK_X, PLANK_Y + 0.9, EDGE_Z + 0.4))
	# Barikatın fıçıları (gediğin moloz tepesinde, toprak dolu)
	for i in BARRELS:
		var p := _on_rubble(Vector3(-2.8 + i * 1.4, 0, BARREL_Z)) if sur.eski_mi else Vector3(-2.8 + i * 1.4, _gedik_y(-2.8 + i * 1.4, BARREL_Z), BARREL_Z)
		var b := Node3D.new()
		b.position = p
		add_child(b)
		Mutfak.fici(b, Vector3.ZERO, i * 67.0, 1.16)      # ASCI 44: silindir ve disklerdi
		_barrels.append(b)
	if not sur.eski_mi:
		_barikat_kur()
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
	for gd: Dictionary in assault._guns:      # Urban: "Bu gece toplar susuyor" (oysa bataryalar hücum bölüğünün üstünden surları dövüyordu)
		gd["timer"] = INF
	if not sur.eski_mi:
		# Oyun alanının sur tepesi canlı (yakın ±30: gerçek kişiler) ve kıpırdayan döngülerle; gediğin iki başı taşçıların yeri
		Garrison.land_walls(self, [Vector2(-7.2, -4.4), Vector2(4.4, 8.8)], [Vector2(-30, 30)], [], 3710, 47.0, true, true, true, sur)
	# Hendekte ve sur dibinde daha önceki günlerin ölüleri yok: ilk hücum. Yalnız gülle çukurları ve moloz.
	for x in [-20.0, -14.0, 6.0, 14.0, 22.0]:
		walls.lights.append(Night.torch(self, Vector3(x, 0, 46.0 + fmod(absf(x), 3.0)) + O))
	# Urban'ın bataryası: topçu ateşi ve Turgut'un yanında meşale (açılış lacivert karanlıktaydı, yüzler okunmuyordu)
	var ats := gun.position + Vector3(8.2, 0, 4.9)
	walls.lights.append(Night.campfire(self, ats, 0.85))
	Mutfak.ates_basi(self, ats, atan2(2.5, -5.0), 371, 3)
	walls.lights.append(Night.torch(self, gun.position + Vector3(-1.1, 0, 10.7), 2.2))


## Gedik ağzının zemini: moloz sırtı ya da surdan kalan alt sıra (kurulurken ışın atılamıyor)
func _gedik_y(x: float, z: float) -> float:
	return maxf(sur.moloz_y(x, z), GUDUK_Y)


## Surun içinde ve gedikte basılan gerçek yer: ışınla (hesapla konan savunan 60 cm havada duruyordu); kişiler zemin sayılmaz
func _ic_y(x: float, z: float) -> float:
	var ex: Array[RID] = [player.get_rid()]
	for k in 8:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 3.4, z), Vector3(x, -1.0, z), 1, ex)
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			break
		var c := h["collider"] as CollisionObject3D
		var u := c.get_parent()
		if u is Person or u is Soldier or u is Duelist or c is CharacterBody3D or _barrels.has(u):
			ex.append(c.get_rid())
			continue
		return (h["position"] as Vector3).y
	return sur.moloz_y(x, z)


## Barikat: her fıçının ardında yere çakılı kazıklar, aralarına örülmüş dallar, çapraz kalas, dibinde toprak. İki uç duvara
## dayanan sabit parça. Eskiden beş ayrı fıçı vardı, araları açıktı: "dibine girip durabiliyorum".
func _barikat_kur() -> void:
	for i in BARRELS:
		_orgu.append(_orgu_parca(-2.8 + i * 1.4, 1.42, i))
		_basamak.append(_basamak_parca(-2.8 + i * 1.4, 1.4, i))
	for sx: float in [-1.0, 1.0]:
		_orgu_parca(sx * 3.86, 0.72, 11 + int(sx))
		walls.lights.append(Night.torch(self, Vector3(sx * 3.62, GUDUK_Y, BARREL_Z - 1.0), 2.1))


func _orgu_parca(x: float, en: float, tohum: int) -> Node3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3700 + tohum * 17
	var n := Node3D.new()
	n.name = "Barikat_%d" % tohum
	n.position = Vector3(x, _gedik_y(x, BARREL_Z - 0.5), BARREL_Z - 0.5)
	add_child(n)
	# Kazıklar (sivri, kabuklu), boyları düzensiz
	var kz: Array = []
	var xs: Array = []
	var dik := maxi(2, roundi(en / 0.27))
	for k in dik:
		var px := -en * 0.5 + en * (k + 0.5) / dik + rn.randf_range(-0.025, 0.025)
		xs.append(px)
		var h := ORGU_Y + rn.randf_range(-0.06, 0.3)
		kz.append([Vector3(px, -0.25, 0), Vector3(px + rn.randf_range(-0.05, 0.05), h, rn.randf_range(0.0, 0.08)), rn.randf_range(0.042, 0.06), 0.16])
	Mutfak.direkler(n, kz, Color("7a5a3a"), 41 + tohum)
	# Dal örgüsü: her sıra kazıkların bir önünden bir ardından geçer, uçlar komşu parçaya taşar
	var dal: Array = []
	var y := 0.05
	var sira := 0
	while y < ORGU_Y - 0.06:
		var a := Vector3(-en * 0.5 - 0.04, y + rn.randf_range(-0.02, 0.02), 0.055 if sira % 2 == 0 else -0.055)
		for k in xs.size() + 1:
			var bx: float = xs[k] if k < xs.size() else en * 0.5 + 0.04
			var b := Vector3(bx, y + rn.randf_range(-0.02, 0.02), 0.075 if (k + sira) % 2 == 0 else -0.075)
			dal.append([a, b, rn.randf_range(0.02, 0.034)])
			a = b
		y += rn.randf_range(0.055, 0.075)
		sira += 1
	Mutfak.direkler(n, dal, Color("6a543a"), 61 + tohum)
	# Ardında iki çapraz kalas, önünde ve dibinde çalı demetiyle toprak
	var kx: Array = []
	for k in 2:
		var yy := 0.34 + k * 0.52
		var u := Vector3(1, rn.randf_range(-0.07, 0.07), 0).normalized()
		var d := Vector3(0, 0, 1)
		kx.append(Transform3D(Basis(d.cross(u).normalized() * 0.2, u * (en + rn.randf_range(0.02, 0.2)), d * 0.05), Vector3(0, yy, -0.12)))
	Mutfak.coklu(n, "esya_kalas", kx)
	# Dibindeki toprak örgüye bağlı değil: örgü yatınca onunla dikiliyor, düz altı lekeli bir levha gibi oyuncuya bakıyordu
	var tp := Moloz.topak(self, n.position + Vector3(rn.randf_range(-0.1, 0.1), -0.06, 0.02), en * 0.52, Color("5e4a32"), 90 + tohum)
	if tohum < BARRELS:
		_orgu_toprak.append(tp)
	Mutfak.kati(n, Vector3(en, 2.4, 0.34), Vector3(0, 1.0, 0))
	return n


## Savunanların bastığı tahta basamak: dört kısa kazık üstünde üç kalas
func _basamak_parca(x: float, en: float, tohum: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Basamak_%d" % tohum
	n.position = Vector3(x, _gedik_y(x, BARREL_Z - 1.15), BARREL_Z - 1.18)
	add_child(n)
	var kz: Array = []
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-0.32, 0.32]:
			kz.append([Vector3(sx * en * 0.8, -0.3, sz), Vector3(sx * en * 0.8, BASAMAK_Y - 0.05, sz), 0.05])
	Mutfak.direkler(n, kz, Color("6e4f33"), 81 + tohum)
	var kx: Array = []
	for k in 3:
		kx.append(Transform3D(Basis(Vector3(0, 0, 0.27), Vector3(en - 0.02, 0, 0), Vector3(0, 0.05, 0)), Vector3(0.01 * (k - 1), BASAMAK_Y - 0.025, -0.3 + k * 0.3)))
	Mutfak.coklu(n, "esya_kalas", kx)
	Mutfak.kati(n, Vector3(en, BASAMAK_Y, 0.92), Vector3(0, BASAMAK_Y * 0.5, 0))
	return n


## Barikatın ardı boş değil: basamakta yaylı, arbaletli, mızraklı Cenevizliler ve baltacı; sur yolunda iki taşçı. Üstümüze
## gelen her ok ve taş bunlardan birinin elinden çıkar.
func _savunan_kur() -> void:
	for i in BARRELS:
		if i == 3:
			_savunan.append(giust)
			continue
		var arm: String = ["bow", "", "spear_shield", "", "bow"][i]
		var p := _ceneviz(_basamak_yer(i, -0.3 if i < 4 else 0.3), arm, i)
		_savunan.append(p)
	_baltaci = _ceneviz(_basamak_yer(3, 0.42), "axe", 7)
	giust.position = _basamak_yer(3, -0.28) + Vector3(0, 0.22, 0)
	BattleExtras.kilic_ver(giust)      # hücumda komutanın elinde kılıcı ve kalkanı olur
	giust.equip("shield", Color("8a8e96"))
	EsyaModel.tas(_basamak[3], 0.34, _basamak_yer(3, -0.28) + Vector3(0, 0.02, 0) - _basamak[3].position, Vector3(1.0, 0.55, 0.9))      # ayağının altındaki kesme taş: basamakla birlikte çöker
	for k in 2:
		var x: float = [-5.5, 7.4][k]
		var t := Garrison.man(self, Vector3(x, sur.dis_yol_y(), sur.dis_yol_on_z() - 0.18), 0.0, 40 + k * 3, "")
		t.set_meta("no_rally", true)
		var n := Nisanci.tak(t, player, {"silah": "tas", "pay": 0.0, "bekle": Vector2(6.0, 11.0), "yurur": false})
		n.call("dur")
		n.connect("atti", _tas_atildi.bind(n))
		n.connect("dustu", _tas_dustu.bind(n))
		_tasci.append(n)


func _basamak_yer(i: int, dx := 0.0) -> Vector3:
	var x := -2.8 + i * 1.4 + dx
	return Vector3(x, _gedik_y(-2.8 + i * 1.4, BARREL_Z - 1.15) + BASAMAK_Y, BARREL_Z - 1.22)


func _ceneviz(yer: Vector3, arm: String, i: int) -> Person:
	var p := Person.new({"coat": [Color("8a8e96"), Color("7a2a24"), Color("5a6a7a")][i % 3], "pants": Color("3a2a22"), "hat": "helm",
		"mustache": i % 2 == 0, "beard": i % 3 == 0, "n": i})
	p.set_meta("gderi_tip", "ceneviz_asker" if arm != "bow" else "biz_okcu")
	p.set_meta("no_talk", true)
	p.set_meta("no_rally", true)
	p.set_meta("garrison", true)
	p.position = yer
	add_child(p)
	if arm != "":
		p.equip(arm, Color("8a8e96"))
	return p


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
	giust.visible = not sur.eski_mi      # barikatın üstünde baştan beri durur (kararmada beliriyordu)
	add_child(giust)
	if not sur.eski_mi:
		_savunan_kur()
	# Talim (41o) oynandıysa sürüklenen yaralı Hızır'dır (talimdeki mavi dolama); akıbeti çekişe bağlı (hizir_fell)
	_hizir = Siege.outcome(41) != ""
	wounded = Soldier.new(Color("2f5fa8") if _hizir else Color("b3262d"), "stand", "azap")
	wounded.set_meta("spk", "SPK_AZAP")
	wounded.visible = false
	add_child(wounded)
	# Bölük: altı azap ve davulcu (yürüyüşte oyuncunun çevresinde)
	for i in 6:
		# 3: talim (41o) oynandıysa Hızır (mavi dolama): "sol yanındayım" derken sahnede yoktu
		var hz := _hizir and i == 3
		var s := Soldier.new(Color("2f5fa8") if hz else [Color("b3262d"), Color("8a6a4a"), Color("6a4a3a")][i % 3], "stand", "azap" if i % 2 == 0 or i == 3 else "bork")      # 3: gecenin sonunda kalkanda yatan azap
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
	_ok_kalip_kur()
	_bolugu_diz()
	player.global_position = gun.position + Vector3(3.2, 0.05, 7.4)      # Urban'ın 3.4 m önü (5.7 m öteden konuşuyordu)
	urban.face_toward(player.global_position)
	player.face(urban.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı); ziller gelince iki el zillere geçer
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Donuk konuşma yok: Turgut ve bölük ovada bekler, Urban oraya kadar kâtiple yürür; sözler yolda söylenir (47 sn kilitliydi,
	# sonra kararıp bölüğün yanına konuyordu)
	player.frozen = false
	# Tarih Defteri: ikisi bataryada (ateşin ardı, topun sağı), biri kalas yığınının yanındaki meşalenin dibinde.
	Lore.scatter(self, "37o", [gun.position + Vector3(10.6, 0, 8.4), PLANK_PILE + Vector3(-2.2, 0, 3.0), gun.position + Vector3(-4.6, 0, 11.6)])
	phase = "cymbal"
	hud.set_objective(tr("UI_OBJ37O_JOIN"), turgut.global_position + Vector3(0, 2.0, 0))
	_soz([["SPK_NIHAT", "D37O_N_01"], ["SPK_TOLGA", "D37O_T_01"], ["SPK_URBAN", "D37O_U_01"], ["SPK_TOLGA", "D37O_T_U1"], ["SPK_URBAN", "D37O_U_02"]])
	_urban_yolda()
	await _cymbal_take()
	await _march()
	await _plank_phase()
	await _stockade()
	await _drag()
	await _dawn()
	await _end_chapter()


## Sözler sırayla, oyuncu serbestken (hud.say_chain): önceki dizi bitmeden yenisi başlamaz
func _soz(l: Array) -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	hud.say_chain(l)


func _soz_bitsin() -> void:
	await get_tree().process_frame
	while hud.chain_busy():
		await get_tree().process_frame


## Bölük ovada, sura bakan sırasında bekler; ikişer ikişer lafa dalmışlar (dimdik, hepsi aynı yöne bakan sıra değil)
func _bolugu_diz() -> void:
	_make_haulers()
	turgut.look_target = player
	_kol_z = MARCH_FROM.z
	_place_squad(MARCH_FROM)
	turgut.rotation.y = 0.0
	for s in squad:
		s.visible = true
		if s.get_index() % 3 != 0 and not s.has_meta("kalkanli"):      # yoldan gelince bölük iki kez dizilir: kolda tek kalkan
			s.set_meta("kalkanli", true)
			s.equip("shield")
		DostTepki.tak(s, player, {"izle": false})
	for i in 6:
		squad[i].rotation.y = [2.4, -2.2, 0.7, -0.5, 1.7, -1.5][i]      # 0 ile 2, 1 ile 3, 4 ile 5 yüz yüze
	drummer.visible = true
	drummer.rotation.y = -1.2


## Mevzinin batı yanındaki görünmez duvar, sepet sırasının bittiği yerde biter (SiegeField.GUN_GATE_Z): oradan çıkılır
func _batarya_kapisi() -> void:
	for b in gun.get_children():
		if b is StaticBody3D and is_equal_approx((b as Node3D).position.x, -12.0):
			b.queue_free()
	var son := SiegeField.GUN_GATE_Z - LandWalls.CANNON.z
	var d := Props.solid(gun, Vector3(1.3, 4.0, son + 8.0), Vector3(-13.0, 2.0, (son - 8.0) * 0.5), Color.WHITE)
	d.get_child(0).visible = false
	d.set_meta("no_climb", true)
	d.set_meta("ball_through", true)


## Urban kâtibi bölüğe kadar geçirir: önden yürür, geride kalanı bekler. Zil alınınca topunun başına döner
func _urban_yolda() -> void:
	if GameState.autotest:
		return
	# Bataryanın yan kapısı, siperin ucu, bölüğün yanı
	var yol: Array[Vector3] = [gun.position + Vector3(-11.4, 0, 7.6), gun.position + Vector3(-15.1, 0, 6.4), gun.position + Vector3(-15.1, 0, -9.0),
		MARCH_FROM + Vector3(2.5, 0, -1.7)]
	urban.look_target = null
	hud.set_objective(tr("UI_OBJ37O_JOIN"), urban)
	var n := 0
	var w: Walker = null
	while phase == "cymbal" and not _took_cymbal:
		var hedef := yol[n]
		var u := Vector2(urban.global_position.x - hedef.x, urban.global_position.z - hedef.z).length()
		if u < 0.8 and n < yol.size() - 1:
			n += 1
			if is_instance_valid(w):
				w.queue_free()
			w = null
			continue
		var son: Vector3 = yol[yol.size() - 1]
		var geride := player.global_position.distance_to(urban.global_position) > 6.5 \
			and player.global_position.distance_to(son) > urban.global_position.distance_to(son) - 1.0
		if u < 0.7 or geride:
			if is_instance_valid(w):
				w.queue_free()
			w = null
			urban.face_toward(player.global_position)
		elif not is_instance_valid(w):
			w = Walker.go(urban, hedef, 1.9)
		# Kapıdan çıkınca bölük görünür: işaret Turgut'a geçer
		if not _zil_hazir and _yer_kalkan == null and not _kalkan_aldi and player.global_position.x < gun.position.x - 13.5:
			hud.set_objective(tr("UI_OBJ37O_JOIN"), turgut)
		await get_tree().create_timer(0.2, false).timeout
	if is_instance_valid(w):
		w.queue_free()
	while hud.chain_busy():
		await get_tree().process_frame
	if phase in ["cymbal", "march"]:
		yol.reverse()
		yol.append(gun.position + Vector3(4.8, 0, 4.4))
		for k in range(1, yol.size()):
			if phase == "dawn":
				return
			w = Walker.go(urban, yol[k], 1.7)
			await w.arrived


## 0. Turgut zili uzatır: E ile alınır
var _took_cymbal := false
var _kol_z := 0.0              # bölüğün yürüyüşteki yeri


func _cymbal_take() -> void:
	# Talim (41o) oynandıysa Turgut kâtibi tanır: Hızır'ı yendiyse öne, dayak yediyse arkasına alır
	var o41 := Siege.outcome(41)
	while hud.chain_busy() or (not GameState.autotest and player.global_position.distance_to(turgut.global_position) > 6.0):
		await get_tree().process_frame
		# Oyuncu sözlerden önce vardı: beklemez, bölüğün yanında yerde duran kalkanı alır ve dener (yürüyüşte lazım olacak)
		if not GameState.autotest and _yer_kalkan == null and not _kalkan_aldi and player.global_position.distance_to(turgut.global_position) < 9.0:
			_kalkan_al()
	if GameState.autotest:
		player.global_position = turgut.global_position + Vector3(0.2, 0.05, 1.9)
		player.face(turgut.global_position + Vector3(0, 1.5, 0))
	_zil_hazir = true
	var zil := Node3D.new()      # "Al şu zili": zil Turgut'un elinde (eli boştu)
	if Mutfak.esya(zil, "esya/el/esya_zil", Vector3.ZERO, Vector3(0.24, 0.1, 0.24)) == null:
		Props.cyl(zil, 0.11, 0.015, Vector3.ZERO, Color("d8b040"), Vector3.ZERO, 16)
	turgut.hold_item(zil, false, false)
	_soz([["SPK_AZAPBASI", "D37O_AB_01_T1" if o41 == "41O.1" else ("D37O_AB_01_T2" if o41 == "41O.2" else "D37O_AB_01")]])
	hud.set_objective(tr("UI_OBJ37O_CYMBAL"), turgut.global_position + Vector3(0, 2.0, 0))      # iş zili almak; hedef "Urban'ın bataryasına git" diyordu
	player.odak_yenile()
	while not _took_cymbal:
		await get_tree().process_frame
		if GameState.autotest and not hud.chain_busy():
			_on_interact("turgut")
	# Turgut'un sözü sürerken zil denenir: ritim burada öğrenilir, sayılmaz
	_soz([["SPK_TOLGA", "D37O_T_02"]])
	hud.set_objective(tr("UI_OBJ37O_TRY"))
	_strokes.clear()
	meter.enabled = true
	await get_tree().process_frame
	# Yürüyüş oyuncu bölüğün yanındayken başlar (uzaktaysa durduğu yerden kaydırılarak getiriliyordu)
	while hud.chain_busy() or _bolukten_uzak():
		if not hud.chain_busy():
			hud.set_objective(tr("UI_OBJ37O_DON"), turgut)
		await get_tree().process_frame
		if Input.is_action_just_pressed("jump"):
			meter.press()
		if _strokes.size() > 0:
			_strike(_strokes.pop_front())


func _bolukten_uzak() -> bool:
	return not GameState.autotest and player.global_position.distance_to(turgut.global_position) > 4.0


var _zil_hazir := false
var _yer_kalkan: Node3D       # bölüğün yanında, otun üstünde duran kalkan
var _kalkan_aldi := false


func _kalkan_al() -> void:
	_yer_kalkan = Node3D.new()
	add_child(_yer_kalkan)
	_yer_kalkan.global_position = Vector3(MARCH_FROM.x - 0.9, O.y + 0.09, MARCH_FROM.z - 4.4)
	var k := Node3D.new()
	k.rotation_degrees = Vector3(-80.0, 0, 0)
	_yer_kalkan.add_child(k)
	_kalkan_modeli(k)
	Props.interactable(_yer_kalkan, "kalkan", Vector3(1.3, 0.9, 1.3), Vector3(0, 0.3, 0))
	hud.set_objective(tr("UI_OBJ37O_KALKAN"), _yer_kalkan)
	player.odak_yenile()
	while not _kalkan_aldi and not _zil_hazir:
		await get_tree().process_frame
	if not _kalkan_aldi:
		return
	var s := 0.0
	while not _zil_hazir and s < 0.7:
		_zil_hedef("UI_OBJ37O_KALKAN3")
		await get_tree().process_frame
		if player.kalkan.yukari:
			s += get_process_delta_time()
	# Zile kadar boş beklenmez: surun okçuları bölüğü yoklar, alınan kalkan hemen işe yarar
	var bekle := 0.8
	while not _zil_hazir:
		_zil_hedef("UI_OBJ37O_YOKLAMA2")
		await get_tree().process_frame
		if get_tree().paused:
			continue
		bekle -= get_process_delta_time()
		if bekle <= 0.0:
			bekle = randf_range(4.0, 5.5)
			await _yoklama()


## Sözler bitti ama oyuncu bölükten uzakta: zil Turgut'un yanında verilir, hedef onu gösterir (kalkanla bekleyene zil gelmiyordu)
func _zil_hedef(metin: String) -> void:
	if not hud.chain_busy() and player.global_position.distance_to(turgut.global_position) > 6.0:
		hud.set_objective(tr("UI_OBJ37O_CYMBAL"), turgut)
	else:
		hud.set_objective(tr(metin))


## Surdan bir avuç ok: uyarı, iki saniyelik uçuş; kalkan kalkıksa hasıra saplanır, değilse sıyırır
func _yoklama() -> void:
	hud.set_qte(tr("UI_OBJ37O_SHIELD4"))
	var p := player.global_position
	assault.volley(Vector3(p.x, 0.0, p.z), 3.6, 14, false, 2.0)
	for k in 2:
		get_tree().create_timer(0.7 + k * 0.5, false).timeout.connect(func():
			DostTepki.tehdit(get_tree(), Vector3(p.x + randf_range(-2.5, 2.5), p.y, p.z + randf_range(-3.0, 1.0)), "ok"))
	await get_tree().create_timer(1.9, false).timeout
	if player.kalkan.yukari:
		Audio.sfx("pick_tap", -6.0, 1.6)
		player.shake(0.15)
	elif Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length() < 3.0:
		player.hurt(6.0, Vector3(p.x, _sur_ust_y(), _sur_dis_z()), true)
	hud.set_qte("")


## Sırtta taşınan, yerde duran ve yaralının altındaki kalkan aynı kalkandır
func _kalkan_modeli(k: Node3D) -> void:
	Props.cyl(k, 0.42, 0.05, Vector3.ZERO, Color("c8a868"), Vector3(80, 0, 0), 14)
	EsyaModel.k38(k, "silah/silah_kalkan_osm2", {"e": [Vector3(0, 0, -1), Vector3(0.174, 0.985, 0)], "k": Vector3(1, 0, 0), "y": "merkez",
		"kutu": AABB(Vector3(-0.42, -0.406, -0.341), Vector3(0.84, 0.84, 0.84))})


func _give_cymbal() -> void:
	_took_cymbal = true
	turgut.release_item()
	player.odak_yenile()      # bakış Turgut'ta kaldıkça "E: zili al" ekranda duruyordu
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
	player.kalkan.al()        # yürüyüşün kendi kalkanı var (C ile sırttan gelir)
	player.frozen = true      # adımı davul verir; bakış serbest
	_bak_yumusak(_barikat_orta() + Vector3(0, 3.0, 0), 1.2)      # Turgut'un kuşağına bakarak yürüyordu: hedef sur ve gedik kadrajda
	turgut.look_target = null      # bölüğün önünde yürür (yalnız bataryada kalıyor, sesi gelirken sahnede olmuyordu)
	_kol_z = MARCH_FROM.z
	_donus = 1.0
	_soz([["SPK_AZAPBASI", "D37O_AB_02"]])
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
	var tolga_dedi := false      # "Ölü bölgeyi zil çalarak geçiyorum" yürürken söylenir (kalas omuzlanırken geliyordu)
	var warn := -1.0
	var bos := 0.0      # son vuruştan bu yana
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
			bos = 0.0
			_dagil = clampf(_dagil + (-0.3 if good else 0.4), 0.0, 1.0)
			_strike(good)
			if good:
				beats_good += 1
				at = at.move_toward(MARCH_TO, (MARCH_FROM.z - MARCH_TO.z) / BEATS)
				if beats_good % 5 == 0 and beats_done < BEATS - 2:      # son övgü kalas işinin üstüne kalıyordu
					hud.bark("SPK_AZAPBASI", "D37O_AB_BEAT_OK", 2.2)
			else:
				at = at.move_toward(MARCH_TO, (MARCH_FROM.z - MARCH_TO.z) / BEATS * 0.5)
				hud.bark("SPK_AZAPBASI", "D37O_AB_BEAT_BAD", 2.0)
			hud.set_objective(tr("UI_OBJ37O_BEAT") % [beats_done, BEATS])      # yürüyüş vuruş sayısıyla biter: sayaç 11/16'da kalıyordu
		if not tolga_dedi and beats_done >= 10 and warn < 0.0 and next_volley > 1.5 and not hud.chain_busy():
			tolga_dedi = true
			_soz([["SPK_TOLGA", "D37O_T_MARCH"]])
		if not hud.chain_busy():      # Turgut ritmi anlatırken dinleyen azar yemez
			bos += dt
		if bos > 5.0:      # zil susarsa bölük dağılır
			bos = 0.0
			_dagil = minf(1.0, _dagil + 0.4)
			hud.bark("SPK_AZAPBASI", "D37O_AB_BEAT_BAD", 2.0)
		_dagil_g = move_toward(_dagil_g, _dagil, dt * 0.5)
		# Bölük ve oyuncu ritimle ilerler
		var p := player.global_position
		var yer := Vector2(p.x, p.z).move_toward(Vector2(MARCH_FROM.x, at.z), dt * 2.0)
		player.global_position = Vector3(yer.x, p.y, yer.y)
		_kol_z = move_toward(_kol_z, at.z, dt * 2.0)
		_donus = maxf(0.0, _donus - dt)
		_place_squad(Vector3(MARCH_FROM.x, 0, _kol_z))
		# Ok yaylımı (8. vuruştan sonra)
		if beats_done >= 6:
			if warn < 0.0:
				next_volley -= dt
				if next_volley <= 0.0:
					warn = 0.0
					hud.set_qte(tr("UI_OBJ37O_SHIELD4"))      # kalkan havadayken zil sayılmaz: "ritmi bırakma" demesin
					hud.bark("SPK_SOLDIER", "D37O_S_VOLLEY", 2.0)
					if beats_done < 10:
						hud.bark("SPK_AZAPBASI", "D37O_AB_SHIELD", 2.5)
			else:
				var before := warn
				warn += dt
				if before < 0.4 and warn >= 0.4:
					assault.volley(Vector3(p.x, 0.0, p.z), 6.0, 40, false, 2.0)
					for k in 3:      # bölük de siner (yalnız oyuncu kalkan kaldırıyordu)
						get_tree().create_timer(0.35 + k * 0.4, false).timeout.connect(func():
							DostTepki.tehdit(get_tree(), player.global_position + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-4.0, 1.0)), "ok"))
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
	_soz([["SPK_AZAPBASI", "D37O_AB_03"]] if tolga_dedi else [["SPK_TOLGA", "D37O_T_MARCH"], ["SPK_AZAPBASI", "D37O_AB_03"]])


## Bakış bir anda dönmez: oyuncunun başı verilen noktaya yumuşakça kalkar
func _bak_yumusak(nokta: Vector3, sn: float) -> void:
	if GameState.autotest:
		player.face(nokta)
		return
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(nokta)
	var y1 := player.rotation.y
	var x1 := player.camera.rotation.x
	player.rotation.y = y0
	player.camera.rotation.x = x0
	var tw := create_tween().set_parallel()
	tw.tween_property(player, "rotation:y", y0 + wrapf(y1 - y0, -PI, PI), sn).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player.camera, "rotation:x", x1, sn).set_trans(Tween.TRANS_SINE)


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


var _dagil := 0.0       # ritim kaçtıkça 1'e gider: saf açılır, sıra bozulur; tutunca toplanır
var _dagil_g := 0.0

func _place_squad(c: Vector3) -> void:
	for i in squad.size():
		var s := squad[i]
		var off := Vector3([-1.6, 1.8, -2.8, 2.6, -1.2, 1.0][i], 0, [-2.2, -2.0, -3.6, -3.8, 1.6, 1.8][i])      # çoğu önde (görünür)
		off += Vector3([-1.5, 1.1, -2.3, 2.6, -1.9, 1.7][i], 0, [1.3, -1.6, 0.6, -0.4, 1.0, 0.3][i]) * _dagil_g
		s.position = Vector3(c.x + off.x, O.y, c.z + off.z)
		_don(s)
		if _donus <= 0.0:
			s.rotation.y = PI + [0.5, -0.7, 0.9, -0.4, 0.6, -0.8][i] * _dagil_g
	drummer.position = Vector3(c.x + 3.0, O.y, c.z - 1.2)
	_don(drummer)
	turgut.position = Vector3(c.x + 0.45, O.y, c.z - 3.1)
	if not turgut.talking or _donus > 0.0:
		_don(turgut)
	for i in _haulers.size():
		_haulers[i].position = Vector3(c.x + [-2.2, 2.4, 0.2][i], O.y, c.z + [2.6, 2.9, 3.3][i])
		_haulers[i].rotation.y = PI


var _donus := 0.0      # > 0: yürüyüşün ilk saniyesi, bölük sura döner (tek karede değil)

func _don(who: Node3D) -> void:
	who.rotation.y = PI if _donus <= 0.0 else lerp_angle(who.rotation.y, PI, 0.12)


# ---------------------------------------------------------------- 2. kalas

var _plank_down := false
var _carrying_plank := false
var _hendek_merdiven := {}      # -1 / 1 (kalasın solu, sağı) → hendekten çıkılan merdivenin dibi


func _plank_phase() -> void:
	phase = "plank"
	_yigin_kur()
	player.frozen = false
	# Kalas inmeden hendeğe düşen de tırmanıp çıkabilsin (tırmanma ancak kalastan sonra açılıyordu)
	player.enable_climb([Rect2(-32.0, 14.0, 64.0, 98.0)])
	hud.set_objective(tr("UI_OBJ37O_PLANK"), PLANK_PILE + Vector3(0, 1.2, 0))
	# Ekip yığının başına, Turgut kıyıya yürür; kalası omuzlayınca önde onlar taşır
	for i in 3:
		Stage.walk_on_ground(squad[i], PLANK_PILE + Vector3(1.5, 0, [-2.6, -0.9, -4.2][i]), _ova_yer, 2.4, PLANK_PILE)
	Stage.walk_on_ground(turgut, Vector3(PLANK_X - 2.6, 0, EDGE_Z + 2.2), _ova_yer, 2.4, Vector3(PLANK_X, O.y + 1.0, EDGE_Z + 4.0))
	if _plank and not GameState.autotest:      # öteki üç azap ilk kalası hemen kaldırır: köprü oyuncunun gözü önünde kalas kalas kurulur
		_ekip_var = true
		_ekip_dongu([squad[3], squad[4], squad[5]])
	var t := 0.0
	while not _plank_down:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		if _carrying_plank:
			_kalas_tasi(dt)
			hud.set_objective(tr("UI_OBJ37O_CARRY"), Vector3(PLANK_X, PLANK_Y + 1.0, EDGE_Z + 0.4))
		if GameState.autotest and t > 0.6:
			if not _carrying_plank:
				player.global_position = PLANK_PILE + Vector3(2.0, 0.05, 0)
				_on_interact("plank")
			elif not _kalas_iniyor:
				player.global_position = Vector3(PLANK_X, PLANK_Y + 0.05, EDGE_Z + 1.6)
				_on_interact("edge")
	_soz([["SPK_TOLGA", "D37O_T_PLANK"]])
	# Kalastan geç: A/D dengede tutar; ibre kenara giderse düşülür. Düşen hendekten tırmanır.
	_kx = _sira_x(0) if _ekip_var else 0.0
	hud.set_objective(tr("UI_OBJ37O_CROSS"), Vector3(PLANK_X, _far_y() + 1.0, FAR_Z))
	player.enable_climb([Rect2(-32.0, 14.0, 64.0, 98.0)])
	balance.show_keys = true
	var gust := 0.0
	var arrow_t := 1.2
	var ok_yan := 1.0
	var ok_var := 0.0
	var fell_once := false
	var gecti := false
	t = 0.0
	while player.global_position.z > FAR_Z + 0.2 or player.global_position.y < _far_y() - 0.6:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var p := player.global_position
		if not gecti and p.z < lerpf(EDGE_Z, FAR_Z, 0.45):      # oyuncu yarıyı geçince bölük ardından gelir
			gecti = true
			_karsiya_gec()
		var on := p.z < EDGE_Z - 0.6 and p.z > FAR_Z + 0.6 and p.y > PLANK_Y - 0.4 and absf(p.x - PLANK_X) < 0.8
		var tek := _ekip_var and not _kopru_tamam()      # ikinci sıra gelene dek 32 cm'lik tek kalas: denge zor, kalas çok esner
		_kx = move_toward(_kx, _sira_x(0) if tek else 0.0, dt * 0.3)
		_kalas_esne(p.z if on else INF, 0.045 if tek else 0.025, dt)
		balance.visible = on
		player.speed_mult = 0.6 if on else 1.0      # dar kalasta koşulmaz
		if on:
			gust = lerpf(gust, sin(t * 1.3) * 0.5 + sin(t * 3.1) * 0.25, dt * 2.0)
			var input := Input.get_axis("move_left", "move_right")
			if GameState.autotest:
				input = -signf(_bal) * 0.9 if absf(_bal) > 0.15 else 0.0
				if GameState.autotest_variant == "lose" and not fell_once:
					input = 1.0
				player.global_position.z = move_toward(p.z, FAR_Z, dt * 1.6)
			arrow_t -= dt
			if arrow_t <= 0.0:      # ok bir yandan vınlar geçer (görünür), Tolga öbür yana yatar
				arrow_t = 2.0
				ok_yan = -1.0 if randf() < 0.5 else 1.0
				ok_var = 0.55
				assault.volley(Vector3(p.x + ok_yan * 0.8, 0.0, p.z - 0.9), 0.35, 3, false, 0.8)
				Audio.sfx("whoosh_fly", -8.0, 1.3)
			if ok_var > 0.0:
				ok_var -= dt
				if ok_var <= 0.0:
					_bal -= ok_yan * randf_range(0.2, 0.35)
			# Denge kendi hâline bırakılınca büyüyerek bozulur: A/D'ye hiç basmayan düşer, karşılayan geçer
			_bal += (gust * 0.5 + _bal * (0.9 if tek else 0.75) + input * 1.5) * dt
			balance.value = _bal
			# Oyuncu kalasın üstünde kalır; A/D yalnız dengeyi değiştirir, gövde yalpalar
			player.global_position.x = PLANK_X + _kx + _bal * 0.2 if GameState.autotest \
				else move_toward(p.x, PLANK_X + _kx + _bal * (0.12 if tek else 0.2), dt * 4.0)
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
				hud.set_objective(tr("UI_OBJ37O_CLIMBOUT2"), (_hendek_merdiven[yan] as Vector3) + Vector3(0, 1.2, 0)
					if _hendek_merdiven.has(yan) else Vector3(PLANK_X, _far_y() + 0.5, FAR_Z))
				if GameState.autotest:
					await get_tree().create_timer(1.5, false).timeout
					player.global_position = Vector3(PLANK_X + 1.4, _far_y() + 0.05, FAR_Z - 0.4)
		else:
			player.camera.rotation.z = lerpf(player.camera.rotation.z, 0.0, dt * 6.0)
			if GameState.autotest and p.y > PLANK_Y - 0.4 and p.z >= EDGE_Z - 0.6:
				player.global_position = Vector3(PLANK_X, PLANK_Y + 0.15, EDGE_Z - 0.8)
			elif GameState.autotest and p.z <= FAR_Z + 0.6 and p.y > PLANK_Y - 0.6:      # bot kalasın son adımında 70 sn dikiliyordu
				player.global_position = Vector3(PLANK_X, _far_y() + 0.05, FAR_Z - 0.4)
		if t > 90.0:
			player.global_position = Vector3(PLANK_X, _far_y() + 0.05, FAR_Z - 0.4)
	balance.visible = false
	player.speed_mult = 1.0
	if GameState.autotest:
		print("TASIMA6FAZ faz=kalas t=%.1f p=%s" % [t, player.global_position.snapped(Vector3.ONE * 0.1)])
	player.camera.rotation.z = 0.0
	_kalas_esne(INF, 0.0, 1.0)
	player.disable_climb()
	hud.set_objective("")
	if not gecti:
		_karsiya_gec()


func _ova_yer(_x: float, _z: float) -> float:
	return O.y


var _kalas_yaw := 0.0
var _kalas_iniyor := false

## Kalas dört omuzda: oyuncu arka ucu sağ omzunda tutar, üç azap önde kalasın altında yürür. Kalas ağırdır: dönüşü geç
## izler; öndeki kıyıya gelince durur ve "indir" istemi çıkar (eskiden kalas kameranın önünde tek başına gidiyordu).
func _kalas_tasi(dt: float) -> void:
	if not is_instance_valid(_plank_carried):
		return
	if Vector2(player.velocity.x, player.velocity.z).length() > 0.4:
		_kalas_yaw = rotate_toward(_kalas_yaw, player.rotation.y, dt * 1.1)
	var d := Vector3(-sin(_kalas_yaw), 0, -cos(_kalas_yaw))
	var sag := Vector3(-d.z, 0, d.x)
	var p := player.global_position
	# Öndeki azap kıyıyı aşmaz
	var uc := p + d * 6.6
	if uc.z < EDGE_Z + 0.5:
		p.z += EDGE_Z + 0.5 - uc.z
		player.global_position.z = p.z
	var kok := Vector3(p.x, O.y + 1.47, p.z) + sag * 0.36
	_plank_carried.global_transform = Transform3D(Basis(sag, Vector3.UP, -d), kok + d * 3.3)
	for i in 3:
		var s := squad[i]
		var y: Vector3 = kok + d * [2.0, 4.3, 6.6][i] + sag * 0.42
		y.y = O.y
		var uz := Vector2(s.global_position.x - y.x, s.global_position.z - y.z).length()
		s.global_position = s.global_position.move_toward(y, dt * (5.0 if uz > 0.4 else 12.0))
		s.rotation.y = lerp_angle(s.rotation.y, atan2(d.x, d.z), clampf(dt * 8.0, 0.0, 1.0))
	# Oyuncunun iki eli kalasın yanında; başka yana bakınca eller iner
	var cm := player.camera
	var bak := -cm.global_basis.z
	bak.y = 0.0
	if bak.normalized().dot(d) > 0.9:
		var ek := cm.global_basis.inverse() * d
		player.iki_tut(cm.to_local(kok + d * 0.95 - sag * 0.17 - Vector3(0, 0.06, 0)), ek, cm.to_local(kok + d * 0.62 - sag * 0.12 - Vector3(0, 0.06, 0)), ek)
	else:
		player.release_both()
	var yakin := uc.z < EDGE_Z + 2.0 and absf(uc.x - PLANK_X) < 2.6 and not _kopru_mesgul      # öteki ekip kalas sürerken beklenir
	_kiyida = uc.z < EDGE_Z + 3.0
	if yakin and _istem == "":
		hud.set_prompt(tr("UI_PROMPT37O_DROP"))
		_istem = hud.prompt_text()
	elif not yakin and _istem != "":
		hud.set_prompt("")
		_istem = ""
	if yakin and Input.is_action_just_pressed("interact"):
		_on_interact("edge")


# ---------------------------------------------------------------- 3. barikat

var _stone_t := 9.0
var _shadow: Node3D
var _gn: Gunner
var _sally_done := false


var _kesik := 0                # ipe inen balta
var _balta_t := 0.0
var _kesilen := 0              # aynı fıçıda kesilen ip
var _balta_yazi := false       # "Balta ipte!" ekranda
var _istem := ""               # ekrana yazdığımız kanca istemi
var _gir_t := 0.0              # Giustiniani'nin sıradaki işi


## Kalastan inen oyuncu barikata kendi yürür (kararıp oraya konuyordu); bölük ardından tek sıra geçip yerini alır.
func _stockade() -> void:
	phase = "stockade"
	_make_haulers()
	player.kalkan.ver("osm")      # yürüyüşte sırta atılan kalkan: barikatın okçusuna karşı C ile kalkar
	if GameState.autotest:
		player.global_position = _stockade_spot()
	player.frozen = false
	meter.enabled = false
	_soz([["SPK_AZAPBASI", "D37O_AB_04"], ["SPK_TOLGA", "D37O_T_03"]])
	# Tespit karesi: barikatın üstünde Giustiniani (faz boyunca açık)
	var target := Node3D.new()
	giust.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	cam = TespitCam.new(player, hud, target, "siege37o")
	hud.add_child(cam)
	cam.max_dist = 40.0
	cam.cone_deg = 7.0
	cam.shutter.connect(func():      # deklanşöre hemen basılsa da baskıda yüzü seçilir ve ortadadır
		player.face(target.global_position - Vector3(0, 0.1, 0))
		player._fov_to(0.17, 0.01)
		for k in player.kalkan.get_children():      # "Sana nişan alıyor!" yazısı kâğıda, Giustiniani'nin üstüne düşüyordu
			if k is CanvasLayer:
				(k as CanvasLayer).visible = false
				get_tree().create_timer(0.4, false).timeout.connect(func():
					if is_instance_valid(k):
						(k as CanvasLayer).visible = true))
	cam.taken.connect(func(path: String):
		_photo = path
		hud.bark("SPK_NIHAT", "D37O_N_PHOTO_OK", 3.0))
	var t := 0.0
	var yol := 0.0
	while not _barikat_yakin() and yol < 90.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		yol += get_process_delta_time()
		hud.set_objective(tr("UI_OBJ37O_HOOK") % [0, YOL_FICI], _barrels[_next_barrel()].global_position + Vector3(0, 1.4, 0))
	giust.look_target = player
	_ilk_hal_yaz()
	_nisan_ac()
	cam.start()
	_giust_sozu()
	# 1. fıçı: ok ve taş. 2. fıçı: surda tüfekçi belirir. 3. fıçı (çıkıştan sonra): baltacı hızlanır, fıçı dört çekişte gider
	var lose := GameState.autotest_variant == "lose"
	# Süre dolduğunda en az bir fıçı gittiyse iş yarım kalmaz: kalanı bölük söker (2/3'te boru çalıyor, Tolga da "bir çizik
	# bile almadı" diyordu)
	while barrels_down < YOL_FICI and (t < STOCKADE_TIME or barrels_down >= 1):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		_stockade_objective()
		_yer_t -= dt
		if _yer_t <= 0.0:
			_yer_t = 0.4
			_yer_ac()
		_dibinde_dur(dt)
		if t >= STOCKADE_TIME:
			_ekip_soker(dt)
		# Taş: surdaki taşçı taşı kaldırıp atar; düşeceği yerde gölge büyür, yana çekil
		_tas_dongu(dt)
		_bos_durma(dt)
		for k: int in [0, 1, 4]:
			if k < _nis.size() and is_instance_valid(_nis[k]):
				_nis[k].set("pay", 0.0 if _haul_held else NIS_PAY[k] * _uyanik)
		if barrels_down >= 1 and _gn == null:
			_gn = Gunner.spawn(self, Vector3(5.6, LandWalls.OUTER_H, LandWalls.OUTER_Z1 - 0.6) if sur.eski_mi else Vector3(5.6, sur.dis_yol_y(), sur.dis_yol_on_z()), player, hud, 5.0, Color("7a2a24"), "helm")
		# Test "trespass": bot barikatın ardına (peribolosa) atlar; savunucular yakalayıp dışarı atmalı
		if GameState.autotest and GameState.autotest_variant == "trespass" and trespass.caught == 0 and t > 2.0 and t < 2.0 + dt * 1.5:
			player.global_position = Vector3(5.0, 0.05, 10.0)
		var nisan := _nisanlanan()
		_kanca_istemi(nisan)
		if not cam.done:      # ip iki eldeyken makine kalkmaz; Giustiniani yamacın ardındayken de ("yüzü belli" derken toprak çıkıyordu)
			var acik := _hook == null and (GameState.autotest or (_kare_istendi and giust.activity != "crouch" and _giust_gorunur()))
			if cam.active and not acik and not cam._busy and (cam._in or cam._far):      # yüz siperin ardında kaldı: makine iner, görüş açılır
				player.camera_raise(false)
			cam.active = acik
			if cam._in != _kare_yakin:      # 8–11 m'deki yüz baskıda seçilsin
				_kare_yakin = cam._in
				if _kare_yakin:
					player._fov_to(0.36, 0.3)
		# Bot: fotoğraf, nişan, kanca, çekiş
		if GameState.autotest and not (GameState.autotest_variant == "trespass" and player.global_position.z < (LandWalls.OUTER_Z0 if sur.eski_mi else sur.dis_sur_z0())):
			if not cam.done and t > 1.0:
				player.face(giust.global_position + Vector3(0, 1.6, 0))
			elif _hook == null and fmod(t, 0.8) < dt * 3.0:
				var i := _next_barrel()
				if i >= 0:
					player.face(_barrels[i].global_position + Vector3(0, 0.7, 0))
					_throw_hook()
		elif Input.is_action_just_pressed("interact") and _hook == null and _atabilir() and (_istem != "" or cam.done):
			_throw_hook()
		# Çekiş: kanca takılıyken Space ritmi
		if _hook != null and _hook_target >= 0:
			if not meter.enabled:
				_strokes.clear()
			meter.enabled = true
			# Yana atılma (tüfekçiden A/D + Boşluk) çekiş sayılmaz: bir tuş bir iş
			if Input.is_action_just_pressed("jump") and not player.diving() \
					and not (player.dive_ready > 0 and absf(Input.get_axis("move_left", "move_right")) > 0.3):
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
			_balta_adim(dt)
		else:
			meter.enabled = false
		# Gedikten çıkış: ikinci fıçıdan sonra (yan yana iki parça göçtü, geçit açık)
		if barrels_down >= 2 and barrels_down < YOL_FICI and not _sally_done:
			_sally_done = true
			meter.enabled = false
			await get_tree().create_timer(1.0, false).timeout      # örgü göçsün, delik görünsün
			await _sally()
			if not _duel_won:
				break
	meter.enabled = false
	_kanca_istemi(-1)
	if GameState.autotest:
		print("TASIMA6FAZ faz=barikat t=%.1f" % t)
	_clear_hook()
	if _duel_won and barrels_down >= YOL_FICI:
		await _yuklen()
	if _gn:
		await _gn.settle_test()
		_tufekci_sus()
	cam.stop()
	hud.set_objective("")
	hud.set_qte("")
	hud.bark("SPK_GIUST", "D37O_G_02", 3.0)
	_nisan_kapat()
	if not GameState.autotest and not sur.eski_mi:      # söz duyulsun, gedikteki duvar görünsün; boru ona yanıttır
		giust.emote("point")
		await get_tree().create_timer(2.4, false).timeout
	Audio.sfx("horn", -4.0, 0.9)
	_geri_kac()
	_soz([["SPK_SOLDIER", "D37O_S_RETREAT"]])      # koşarken duyulur: bitmesi beklenmez


var _gg_t := 0.0
var _gg := false
var _kare_yakin := false
var _kare_istendi := false      # Nihat "Kayda alın" dedi mi (kare sözden önce çekilebiliyordu)

## Giustiniani'nin yüzü oyuncunun gözünden açık mı (saniyede beş kez ışın)
func _giust_gorunur() -> bool:
	if _t < _gg_t:
		return _gg
	_gg_t = _t + 0.2
	var a := player.camera.global_position
	var b := giust.global_position + Vector3(0, 1.62, 0)
	var ex: Array[RID] = [player.get_rid()]
	_gg = true
	for k in 6:
		var q := PhysicsRayQueryParameters3D.create(a, b, 1, ex)
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty() or (h["position"] as Vector3).distance_to(b) < 0.45:
			break
		var c := h["collider"] as CollisionObject3D
		var ust := c.get_parent()
		if ust is Person or ust is Soldier or (h["position"] as Vector3).z < BARREL_Z + 0.9 \
				and (h["position"] as Vector3).y > _gedik_y((h["position"] as Vector3).x, BARREL_Z) + 0.35:      # kişiler oynar; örgü ve fıçının katısı görünenden yüksek, yüz üstünden seçiliyor
			ex.append(c.get_rid())
			continue
		_gg = false
		break
	return _gg


var _it_t := 0.0

## Barikatın dibinde durulmaz: tepeye çıkan oyuncuyu en yakın savunan iter, oyuncu yamaçtan geri kayar (fıçının üstünde 45 sn
## yüz yüze durulabiliyordu)
func _dibinde_dur(dt: float) -> void:
	_it_t = maxf(0.0, _it_t - dt)
	var p := player.global_position
	if GameState.autotest or sur.eski_mi or _it_t > 0.0 or player.frozen or player.is_down or absf(p.x) > 4.4 \
			or p.z > BARREL_Z + 2.0 or p.z < BARREL_Z - 1.0:
		return
	var kim: Node3D = null
	for w: Node3D in _savunan + [_baltaci]:
		if _ayakta(w) and w.visible and (kim == null or w.global_position.distance_to(p) < kim.global_position.distance_to(p)):
			kim = w
	if kim == null:
		return
	_it_t = 1.6
	kim.call("face_toward", p)
	kim.call("set_activity", "thrust_b")
	Audio.sfx("whoosh_fly", -6.0, 0.8)
	get_tree().create_timer(0.7, false).timeout.connect(func():
		if is_instance_valid(kim) and kim.get("activity") == "thrust_b":
			kim.call("set_activity", ""))
	await get_tree().create_timer(0.22, false).timeout
	if player.is_down or player.frozen or phase != "stockade":
		return
	Audio.sfx("kick_metal", -4.0, 0.8)
	Fx.trauma(0.4)
	if not player.kalkan.yukari:
		player.hurt(8.0, kim.global_position + Vector3(0, 1.4, 0), true)
	player.stagger(0.5)
	var a := player.global_position
	var bx := clampf(a.x, -1.2, 1.2) if barrels_down > 0 else a.x      # yana devrilen fıçılara çarpmasın
	var k := 0.0
	while k < 1.0 and not player.frozen:
		await get_tree().physics_frame
		k = minf(1.0, k + get_physics_process_delta_time() / 0.5)
		var e := 1.0 - (1.0 - k) * (1.0 - k)
		var x := lerpf(a.x, bx, e)
		var z := lerpf(a.z, BARREL_Z + 4.2, e)
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(x, _floor_y(x, z) + 0.05, z)


var _ekip_t := 0.0

## Süre doldu: üç azap kendi iplerini kendileri çeker, fıçı 5 sn'de bir iner
func _ekip_soker(dt: float) -> void:
	var i := _next_barrel()
	if i < 0 or _hook != null and _pull > 0:
		return
	_ekip_t += dt
	if _ekip_t < 5.0:
		return
	_ekip_t = 0.0
	_clear_hook()
	Audio.sfx("heave_shout", -3.0, 1.0)
	for s in _haulers:
		if not s.has_meta("stage_walk"):
			s.emote("cheer")
	_topple(i)


## Barikatın sağlam hâli: şafakta Rumların onardığı barikat bu yerlere geri konur
var _ilk_hal: Array = []

func _ilk_hal_yaz() -> void:
	for n: Node3D in _barrels + _orgu + _orgu_toprak + _basamak + _savunan:
		_ilk_hal.append([n, n.transform])


func _barikat_onar() -> void:
	for e: Array in _ilk_hal:
		if not is_instance_valid(e[0]) or (e[0] is Person and not _ayakta(e[0])):
			continue
		(e[0] as Node3D).transform = e[1]
		(e[0] as Node3D).remove_meta("indi")
		if not e[0] is Person:
			for c in (e[0] as Node3D).find_children("*", "CollisionShape3D", true, false):
				(c as CollisionShape3D).set_deferred("disabled", false)
	if not _ilk_hal.is_empty():
		walls.set_repair(4 if sur.eski_mi else 6)


func _barikat_yakin() -> bool:
	var p := player.global_position
	return p.z < SPOT_Z + 3.0 and absf(p.x) < 6.0


## "Tenete!" sözü oyuncu barikatın önüne varınca, sonra Nihat'ın tespit isteği (Turgut'un ve Tolga'nın sözleri bitince)
func _giust_sozu() -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	if phase != "stockade":
		return
	giust.emote("point")
	hud.bark("SPK_GIUST", "D37O_G_01", 3.0)
	if cam != null and not cam.done:
		hud.line_shown.connect(func(k: String) -> void:
			if k.begins_with("D37O_N_PHOTO"):
				_kare_istendi = true)
		await hud.bark("SPK_NIHAT", "D37O_N_PHOTO", 4.0)
		_kare_istendi = true      # söz sıraya girip atlandıysa da makine açılır


## Nişangâhın üstünde olduğu fıçı (koni 9°, 18 m); yoksa -1
func _nisanlanan() -> int:
	var c := player.camera
	var fwd := -c.global_transform.basis.z
	var best := -1
	var en := 9.0
	for i in _barrels.size():
		if _barrels[i].has_meta("down"):
			continue
		var to := _barrels[i].global_position + Vector3(0, 0.7, 0) - c.global_position
		if to.length() < 18.0:
			var a := rad_to_deg(fwd.angle_to(to))
			if a < en:
				en = a
				best = i
	return best


## E kancanın mı: oyuncu serbest, barikatın önünde ve vizör açık değil (vizör açıkken E deklanşördür)
func _atabilir() -> bool:
	return not player.frozen and not player.is_down and not player.combat and not hud.is_faded() \
		and _barikat_yakin() and player.global_position.z > BARREL_Z + 0.4


## Fıçıya nişan alınınca "E: kancayı at". Çekilmemiş kare varken istem ancak nişangâh fıçıya Giustiniani'den yakınsa çıkar;
## istem ekrandayken vizör kapanır (TespitCam._sira_bende), yoksa E tek basışta iki iş yapıyordu.
func _kanca_istemi(i: int) -> void:
	var ac := i >= 0 and _hook == null and _atabilir()
	if ac and cam != null and not cam.done and cam.active:      # Giustiniani görünmüyorsa vizör yok: istem kısılmaz
		var c := player.camera
		var fwd := -c.global_transform.basis.z
		var g := giust.global_position + Vector3(0, 1.6, 0) - c.global_position
		var f := _barrels[i].global_position + Vector3(0, 0.7, 0) - c.global_position
		ac = fwd.angle_to(f) < fwd.angle_to(g) * 0.75
	if ac:
		if _istem == "":
			hud.set_prompt(tr("UI_PROMPT37O_HOOK"))
			_istem = hud.prompt_text()
	elif _istem != "":
		if hud.prompt_text() == _istem:
			hud.set_prompt("")
		_istem = ""


## Üstümüze bir şey atılabilir mi: kararmada, kartta, donukken, dövüşte ve barikatın içindeyken hayır
func _tehdit() -> bool:
	return phase in ["stockade", "yuklen"] and not _sallying and not player.frozen and not player.is_down and not hud.is_faded() \
		and not get_tree().paused and get_tree().get_first_node_in_group("active_duel") == null \
		and player.global_position.z > BARREL_Z + 1.6


# ------------------------------------------------------------------ savunanlar ve bölük

## Barikat dövüşü başladı: okçular ve arbaletçi nişan alır, bizim iki okçu karşılık verir, herkes tepki verir
func _nisan_ac() -> void:
	if sur.eski_mi:
		return
	var bizim: Array = []
	for s in squad:
		bizim.append(s)
	for s in _haulers:
		bizim.append(s)
	bizim.append(turgut)
	# Yürüyüşün karşılığı: davula uyan kol surdakileri hazırlıksız yakalar, dağınık gelen kolu ok ve taşla beklerler
	if not GameState.autotest:
		var duzgun := beats_good >= 10
		_uyanik = 0.6 if duzgun else 1.4
		_stone_t = _stone_t + 5.0 if duzgun else minf(_stone_t, 3.0)
		hud._toast(tr("UI_OBJ37O_DUZEN" if duzgun else "UI_OBJ37O_DAGIN"), Color("ffcf4a") if duzgun else Color("ffb040"), 4.5)
	for i in BARRELS:
		var n: Node = null
		if i != 3 and is_instance_valid(_savunan[i]):
			n = Nisanci.tak(_savunan[i], player, {"silah": ["yay", "arbalet", "mizrak", "", "yay"][i], "dost": bizim, "pay": NIS_PAY[i] * _uyanik,
				"hasar": 8.0, "bekle": Vector2(4.0, 8.0), "menzil": 34.0, "yurur": false})
		_nis.append(n)
	for n in _tasci:
		n.set("dost", bizim)
		n.call("surdur")
	var onlar: Array = []
	for p in _savunan:
		onlar.append(p)
	onlar.append(_baltaci)
	for k in [4, 5]:
		_dost_okcu(squad[k], onlar)
	for b in bizim:
		if b == squad[4] or b == squad[5]:      # okçular siperini kendi alır (Nisanci); iki tepki aynı gövdeyi çekiştirmesin
			_tepki_sok(b)
		else:
			DostTepki.tak(b, player, {"is": b is Soldier and b in _haulers})


## Okçumuz ancak yerine varınca atar (kalas döşeyip geçerken yay germesin)
func _dost_okcu(s: Soldier, onlar: Array) -> void:
	var t := 0.0
	while _ekip_var and s.has_meta("geciyor") and t < 45.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	if not phase in ["plank", "stockade"] or not _ayakta(s):
		return
	_kusan(s, func(): s.equip("bow"))
	_nis.append(Nisanci.tak(s, player, {"silah": "yay", "dost": onlar, "pay": 0.0, "bekle": Vector2(2.6, 5.5), "menzil": 34.0, "yurur": false}))


func _tepki_sok(who: Node3D) -> void:
	var d := who.get_node_or_null("DostTepki")
	if d != null:
		d.name = "DostTepkiEski"
		d.queue_free()


func _ayakta(who: Node3D) -> bool:
	return is_instance_valid(who) and not who.has_meta("yarali") and not who.has_meta("yigilma") and not who.has_meta("corpse")


## Kanca atılmadan durulursa bedeli görünür: 18 sn'de bir açıkta bekleyen okçularımızdan biri vurulur, yanındaki geri çeker
var _bos_t := 0.0

func _bos_durma(dt: float) -> void:
	if _hook != null or not _tehdit():
		_bos_t = maxf(0.0, _bos_t - dt * 3.0)
		return
	_bos_t += dt
	if _bos_t < 18.0 or sur.eski_mi:
		return
	_bos_t = 4.0
	for k: int in [5, 4]:
		var s := squad[k]
		if not _ayakta(s) or s.has_meta("stage_walk"):
			continue
		var n := s.get_node_or_null("Nisanci")
		if n != null:
			n.call("dur")
		s.set_meta("no_rally", true)
		var d := DostTepki.tak(s, player, {"vurulabilir": true})
		d.call("vurul", _barikat_orta() + Vector3(0, 1.4, 0))
		if turgut.rig and turgut.rig.lock == 0:
			turgut.emote("point")
		return


func _nisan_kapat() -> void:
	for n in _nis + _tasci:
		if is_instance_valid(n):
			n.call("dur")


## Baltacı kancanın takıldığı fıçıya yürür; varınca ipe vurur (üçüncü balta keser). Kaçan çekiş ona bir vuruş kazandırır.
func _balta_adim(dt: float) -> void:
	if _hook_target < 0 or not is_instance_valid(_baltaci) or sur.eski_mi:
		return
	if _baltaci.has_meta("stage_walk") or absf(_baltaci.global_position.x - _balta_yeri(_hook_target).x) > 0.35:
		return
	_balta_t += dt
	if _balta_t > (3.4 if barrels_down < 2 else 2.5) + minf(2.4, _kesilen * 0.8):      # üst üste kesilen ipte ekip baltacıyı taşa tutar
		_balta_vur()


func _balta_yeri(i: int) -> Vector3:
	return _basamak_yer(i, 0.42 if i < 4 else -0.42)


func _balta_git(i: int) -> void:
	if not is_instance_valid(_baltaci) or sur.eski_mi:
		return
	_balta_t = 0.0
	_balta_is("")
	var y := _balta_yeri(i)
	Stage.walk_on_ground(_baltaci, y, _floor_y, 2.4, y + Vector3(0, 0, 4))


func _balta_is(a: String) -> void:
	if is_instance_valid(_baltaci):
		_baltaci.activity = a
		if _baltaci.rig:
			_baltaci.rig.activity = a


func _balta_vur(kacti := false) -> void:
	_balta_t = 0.0
	_kesik += 1
	var hedef := _hook_target
	_balta_is("chop")
	await get_tree().create_timer(0.55, false).timeout
	if _hook == null or _hook_target != hedef:
		_balta_is("")
		return
	Audio.sfx("chop", -4.0, 1.2)
	Vfx.dust(self, _barrels[hedef].global_position + Vector3(0, 1.05, 0), 0.15)
	if _kesik >= 3 or (kacti and GameState.autotest_variant == "lose"):      # test: kaçan çekişte ip hemen kesilir
		cuts += 1
		_kesilen += 1
		hud.bark("SPK_AZAPBASI", "D37O_AB_CUT", 2.5)
		_clear_hook()
	elif _kesik == 2:
		hud.set_qte(tr("UI_OBJ37O_BALTA"))
		_balta_yazi = true
	await get_tree().create_timer(0.7, false).timeout
	_balta_is("")


## Giustiniani heykel değil: adamlarına işaret eder, kancayı gösterir, ok gelince kalkan ardına iner, bir iki adım gezinir
func _giust_adim(dt: float) -> void:
	if not is_instance_valid(giust) or not giust.visible or giust.talking or giust.has_meta("stage_walk") or giust.rig == null or giust.rig.lock > 0:
		return
	if _doruk and phase == "yuklen":      # "Bu gece geçemezsiniz!" oyuncunun yüzüne söylenir: o an yanındakine dönmez
		return
	_gir_t -= dt
	if _gir_t > 0.0:
		return
	if giust.activity == "crouch":
		giust.set_activity("")
		_gir_t = randf_range(1.2, 2.4)
		return
	_gir_t = randf_range(3.2, 6.0)
	var q := randf()
	if _hook != null and _hook_target >= 0 and q < 0.65:
		giust.look_target = _baltaci if randf() < 0.5 else player
		giust.emote("point")
	elif q < 0.35:
		giust.look_target = _savunan[[0, 1, 2, 4][randi() % 4]]
		giust.emote(["point", "wave"][randi() % 2])
	elif phase == "yuklen":      # gedikte: kılıcıyla adamlarını sürer, bize bakar
		giust.look_target = player
		giust.emote("swing" if q < 0.7 else "point")
		_gir_t = randf_range(1.8, 3.2)
	elif q < 0.6 and phase == "stockade" and (cam == null or cam.done or not _kare_istendi):      # kare çekilirken yüzü siperin üstünde kalır
		giust.set_activity("crouch")
		_gir_t = randf_range(1.0, 1.9)
	else:
		giust.look_target = player


## Göçen parçanın savunanı yere iner, geri çekilir ve gediği kalkanla/mızrakla tutar
func _savunan_in(i: int) -> void:
	var p := _savunan[i]
	if not is_instance_valid(p):
		return
	if i < _nis.size() and _nis[i] != null:
		(_nis[i] as Node).call("dur")
	if p.rig and p.rig.lock == 0:
		p.emote("surprise")
	var x := clampf(p.global_position.x * 1.15, -3.2, 3.2)
	var z := BARREL_Z - 2.6
	if absf(x) < 1.0:      # ortadaki, adamlarının çıkacağı yolu ve oyuncunun önünü kapatıyordu: yana açılır
		x = -2.35
		z = BARREL_Z - 3.2
	var tw := p.create_tween()
	tw.tween_property(p, "global_position", Vector3(p.global_position.x, _gedik_y(p.global_position.x, BARREL_Z - 1.6), BARREL_Z - 1.75), 0.45).set_ease(Tween.EASE_IN)
	var a := Vector3(p.global_position.x, 0, BARREL_Z - 1.75)
	tw.tween_method(func(k: float) -> void:      # bastığı yeri izler (ardındaki dolgu o sırada açılıyor)
		var px := lerpf(a.x, x, k)
		var pz := lerpf(a.z, z, k)
		p.global_position = Vector3(px, move_toward(p.global_position.y, _ic_y(px, pz), 0.12), pz), 0.0, 1.0, 0.9)
	tw.tween_callback(func():
		if not is_instance_valid(p):
			return
		p.set_meta("indi", true)
		p.face_toward(player.global_position)
		p.look_target = player      # geriye inen savunan gediğe bakar (sırtı dönük kalıyordu)
		if p == giust:
			pass
		elif i < _nis.size() and _nis[i] != null:
			_nis[i] = Nisanci.tak(p, player, {"silah": ["yay", "arbalet", "mizrak", "", "yay"][i], "pay": 0.3, "hasar": 8.0, "bekle": Vector2(3.5, 7.0), "menzil": 34.0, "yurur": false}))


## Bölüğün barikat önündeki yerleri: [kişi, yer, bakış]. Hızır oyuncunun solunda, Turgut sağ önünde, okçular arkada
func _bolum_yerleri() -> Array:
	var b := _barikat_orta() + Vector3(0, 1.4, 0)
	var ip := _haul_spots(_next_barrel(), Vector3.INF)
	return [[turgut, Vector3(2.5, 0, SPOT_Z - 2.6), b],
		[_haulers[0], ip[0][0], b], [_haulers[1], ip[1][0], b], [_haulers[2], ip[2][0], b],
		[squad[3], Vector3(-1.7, 0, SPOT_Z + 0.9), b], [squad[4], Vector3(1.5, 0, SPOT_Z + 1.3), b], [squad[5], Vector3(3.0, 0, SPOT_Z + 0.6), b]]


## Bölük kalastan tek sıra geçer, barikatın önüne koşar
func _karsiya_gec() -> void:
	_make_haulers()
	for k in [4, 5]:
		_yay_kusan(squad[k])
	_kusan(turgut, _turgut_kilic)
	var l := _bolum_yerleri()
	for k in l.size():
		_gec_biri(l[k][0], l[k][1], l[k][2], k * 0.75)


## Kalas taşırken yay kuşanılmaz
func _yay_kusan(s: Soldier) -> void:
	var t := 0.0
	while _ekip_var and not _kopru_tamam() and t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	_kusan(s, func(): s.equip("bow"))


## Silah göz önünde yoktan belirmez: kişi kadrajdan çıkınca kuşanır (en geç 25 sn)
func _kusan(who: Node3D, is_: Callable) -> void:
	if who.has_meta("kusandi"):
		return
	who.set_meta("kusandi", true)
	var t := 0.0
	while not GameState.autotest and is_instance_valid(who) and t < 25.0 and who.visible \
			and player.camera.is_position_in_frustum(who.global_position + Vector3(0, 1.0, 0)):
		await get_tree().process_frame
		t += get_process_delta_time()
	if is_instance_valid(who):
		is_.call()


## Bölükbaşı hücuma kılıç kalkanla çıkar; kılıcı gedikte kâtibe uzatır ("şu kılıcı al")
func _turgut_kilic() -> void:
	var er: Node3D = turgut.rig.elbow_r if turgut.rig else null
	if er == null:
		return
	turgut.set_meta("armed", true)
	_tkilic = Node3D.new()
	_tkilic.name = "Kilic"
	_tkilic.set_meta("esya_tur", "sword")
	er.add_child(_tkilic)
	_tkilic.position = Vector3(0, -0.28, 0.02)
	_tkilic.rotation_degrees = Vector3(60, 0, 0)
	Blades.kilij(_tkilic)
	turgut.equip("shield")


var _tkilic: Node3D
var _yigin: Array[Node3D] = []      # terasta, ipçilerin bıraktığı kılıç kalkan

## İpçiler iki elle ip çeker: kılıç kalkanları terasta, ayak altında olmayan yerde yatar; hücumda eğilip alırlar
func _yigin_kur() -> void:
	if sur.eski_mi or not _yigin.is_empty():
		return
	var z := float(sur.teras()["z1"]) - 1.1
	for k in 3:
		var x := 3.3 + k * 1.05
		var n := Node3D.new()
		n.position = Vector3(x, sur.dis_zemin_y(x, z) + 0.07, z + 0.15 * (k % 2))
		n.rotation.y = 0.5 * (k - 1)
		add_child(n)
		var kl := Node3D.new()
		kl.rotation_degrees = Vector3(-80.0, 0, 0)
		n.add_child(kl)
		_kalkan_modeli(kl)
		var kk := Node3D.new()
		kk.position = Vector3(0.52, -0.03, -0.25)
		kk.rotation_degrees = Vector3(90.0, 12.0, 0)
		n.add_child(kk)
		Blades.kilij(kk)
		_yigin.append(n)


## İpi bırakan azap silahına koşar, eğilir, kuşanıp gediğe yüklenir
func _silah_al(k: int) -> void:
	var w := _haulers[k]
	if k >= _yigin.size() or not is_instance_valid(_yigin[k]):
		w.equip("sword_shield")
		return
	var y := _yigin[k]
	await Stage.walk_on_ground(w, y.global_position + Vector3(-0.2, 0, -0.55), _floor_y, 4.2, y.global_position)
	if not is_instance_valid(w):
		return
	w.rig.activity = "crouch"
	await get_tree().create_timer(0.45, false).timeout
	if is_instance_valid(y):
		y.queue_free()
	Audio.sfx_at("kick_metal", w, -14.0, 1.5)
	w.equip("sword_shield")
	await get_tree().create_timer(0.25, false).timeout
	if is_instance_valid(w) and w.rig:
		w.rig.activity = ""


## "Kâtip, şu kılıcı al": Turgut yanına koşar, kılıcını uzatır; kılıç o an oyuncunun eline geçer. Kendisi baltasını çeker.
func _kilic_uzat() -> void:
	if not is_instance_valid(_tkilic):
		turgut.equip("axe")
		return
	turgut.set_meta("veriyor", true)
	if not GameState.autotest:
		var d := turgut.global_position - player.global_position
		d.y = 0.0
		if d.length() < 12.0:
			if d.length() > 1.5:
				var q := player.global_position + d.normalized() * 1.1
				await Stage.walk_on_ground(turgut, q, _floor_y, 4.8, player.global_position)
			turgut.face_toward(player.global_position)
			turgut.reach_to(player.global_position + Vector3(0, 1.15, 0) + d.normalized() * 0.35, 0.35)
			await get_tree().create_timer(0.5, false).timeout
	if is_instance_valid(_tkilic):
		_tkilic.queue_free()
	player.hand_gesture("throw")
	Audio.sfx("sword_clash", -14.0, 1.6)
	get_tree().create_timer(0.6 if not GameState.autotest else 0.05, false).timeout.connect(func():
		if is_instance_valid(turgut):
			turgut.remove_meta("veriyor")
			turgut.equip("axe")
			if GameState.autotest:
				turgut.emote("swing")
			else:
				_turgut_yana())


## Kılıcı veren Turgut oyuncunun önünden çekilir, sağ yanında gediğe döner (gelenleri örtüp yüzümüze bakarak duruyordu)
func _turgut_yana() -> void:
	var d := _barikat_orta() - player.global_position
	d.y = 0.0
	d = d.normalized()
	var q := player.global_position + d.cross(Vector3.UP) * 2.0 + d * 0.7
	q.x = clampf(q.x, -4.6, 4.6)
	turgut.look_target = null
	await Stage.walk_on_ground(turgut, q, _floor_y, 3.4, _barikat_orta() + Vector3(0, 1.0, 0))
	if is_instance_valid(turgut) and _sallying:
		turgut.emote("swing")


func _gec_biri(who: Node3D, hedef: Vector3, bak: Vector3, gecik: float) -> void:
	who.visible = true
	if GameState.autotest or sur.eski_mi:
		who.global_position = Vector3(hedef.x, _floor_y(hedef.x, hedef.z), hedef.z)
		who.call("face_toward", bak)
		return
	who.set_meta("geciyor", true)
	who.set("look_target", null)
	await get_tree().create_timer(gecik, false).timeout
	if _ekip_var and who is Soldier and (who as Soldier) in squad:      # ikinci sırayı döşeyenler iş bitince geçer
		var bek := 0.0
		while not _kopru_tamam() and bek < 40.0:
			await get_tree().process_frame
			bek += get_process_delta_time()
		await get_tree().create_timer(0.2 + 0.7 * maxi(squad.find(who as Soldier) - 3, 0), false).timeout
	var teras_z := float(sur.teras()["z1"]) - 1.4
	var kx := PLANK_X if _kopru_tamam() or not _ekip_var else PLANK_X + _sira_x(0)
	for q: Vector3 in [Vector3(kx, 0, EDGE_Z + 0.4), Vector3(kx, 0, FAR_Z - 1.0), Vector3(PLANK_X + 2.6, 0, teras_z), Vector3(-3.4, 0, teras_z)]:
		if not is_instance_valid(who):
			return
		await _yandan(who, q, 3.8)
		await Stage.walk_on_ground(who, q, _floor_y, 3.8)
	if is_instance_valid(who):
		await _yandan(who, hedef, 3.4)
		await Stage.walk_on_ground(who, hedef, _floor_y, 3.4, bak)
		who.remove_meta("geciyor")


## Yolunda duran oyuncunun içinden geçmez: yanından dolaşır (sur tarafından; kalasın üstünde dolaşılmaz)
func _yandan(who: Node3D, q: Vector3, hiz: float) -> void:
	var a := Vector2(who.global_position.x, who.global_position.z)
	var b := Vector2(q.x, q.z)
	var p := Vector2(player.global_position.x, player.global_position.z)
	var y := Geometry2D.get_closest_point_to_segment(p, a, b)
	if y.distance_to(p) > 0.75 or y.distance_to(a) < 0.3 or p.y > FAR_Z - 0.4:
		return
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	if n.y > 0.0 or (absf(n.y) < 0.3 and n.x < 0.0):
		n = -n
	var m := p + n * 1.05
	await Stage.walk_on_ground(who, Vector3(m.x, 0, m.y), _floor_y, hiz)


## Bizans'ın elindeki yer barikat çizgisinden başlar (peribolostan değil); gediğe yüklenirken birkaç adım içeri girilir
func _iceride(p: Vector3) -> bool:
	if sur.eski_mi:
		return p.z < LandWalls.OUTER_Z0 - 0.3
	if absf(p.x) > 4.2:
		return p.z < sur.dis_sur_z0() - 0.3
	return p.z < (sur.dis_sur_z0() - 2.6 if _yukleniyor else BARREL_Z - 1.1)


func _stockade_spot() -> Vector3:
	return Vector3(0.0, _out_y(0.0, SPOT_Z) + 0.05, SPOT_Z)


func _stockade_objective() -> void:
	if _hook != null and _hook_target >= 0:
		hud.set_objective(tr("UI_OBJ37O_PULL"))
	else:
		var i := _next_barrel()
		hud.set_objective(tr("UI_OBJ37O_HOOK") % [barrels_down, YOL_FICI], _barrels[i].global_position + Vector3(0, 1.4, 0) if i >= 0 else Vector3.INF)


func _next_barrel() -> int:
	for i: int in FICI_SIRA:
		if i < _barrels.size() and not _barrels[i].has_meta("down"):
			return i
	return -1


## Kanca: bakılan fıçıya (koni 9°, 18 m) uçar; takılırsa ip gerilir. Iska: kanca yere düşer, 2 sn sarılır.
func _throw_hook() -> void:
	var best := _nisanlanan()      # nişangâha en yakın fıçı (sonuncu seçiliyordu)
	var fwd := -player.camera.global_transform.basis.z
	_kesik = 0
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
		Bogaz.rope(_haul_ben, at, hand, 0.35)
		_haul_ben.visible = true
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
	if _balta_yazi:
		_balta_yazi = false
		hud.set_qte("")
	_haul_off()


## Azapların ipteki yeri: kancanın atıldığı andaki oyuncudan fıçıya giden çizginin iki yanında sırayla, moloz
## yamacının basamak ortalarında (z 20,75 / 18,8 / 18,0), yanlamasına 0,5–0,6 m (ip kalçalarının yanından geçer).
## Zemin yüksekliği yerin gerçek yüzeyinden (ışın): dilin ve basamakların görünen yüzü outside_y'den sapıyordu.
## Azaplar kendi iplerini çeker: aynı çemberden yana açılan ikinci ip. Eskiden oyuncunun ipinde, fıçıyla arasında dururlardı:
## üç sırt fıçıyı ve Giustiniani'yi örtüyordu.
func _ip_ucu(i: int) -> Vector3:
	var bx: float = _barrels[i].global_position.x if i >= 0 else 0.0
	var x := -4.6 if bx < 0.5 else 4.6
	return Vector3(x, _floor_y(x, SPOT_Z + 0.2), SPOT_Z + 0.2)


func _haul_spots(i: int, from: Vector3) -> Array:
	if not sur.eski_mi or from == Vector3.INF:
		from = _ip_ucu(i)
	var tgt: Vector3 = _barrels[i].global_position if i >= 0 else _barikat_orta()
	var d := Vector3(tgt.x - from.x, 0, tgt.z - from.z)
	var ln := d.length()
	d = d / ln if ln > 0.01 else Vector3.FORWARD
	var out: Array = []
	if Soldier.HALAT:
		return _haul_yerler(from, tgt + Vector3(0, 0.9 if i >= 0 else 0.4, 0), d)
	for zt: float in [IP_Z + 4.15, IP_Z + 2.2, IP_Z + 1.4]:      # eski 20,75 / 18,8 / 18,0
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
		var zt: float = IP_Z + ([5.2, 4.0, 2.8] if Soldier.HALAT_GOVDE else [4.9, 4.0, 3.2])[k]      # çekişte eller 60 cm açık: aralık büyüdü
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
	# Oyuncu ve kişiler de değildir: geri itilen oyuncu kendi başının üstünü zemin sanıp kare kare göğe çıkıyordu
	var haric: Array[RID] = [player.get_rid()]
	for f in _barrels:
		if is_instance_valid(f):
			for g in f.find_children("*", "CollisionObject3D", true, false):
				haric.append((g as CollisionObject3D).get_rid())
	for k in 6:
		q.exclude = haric
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		var c := hit["collider"] as CollisionObject3D
		var u := c.get_parent()
		if u is Soldier or u is Person or u is Duelist or c is CharacterBody3D:
			haric.append(c.get_rid())
			continue
		return (hit["position"] as Vector3).y
	return _out_y(x, z)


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
	_haul_from = _ip_ucu(_hook_target)
	if not _haulers.is_empty() and not _haulers[0].has_meta("geciyor"):
		_haul_place(_haul_spots(_hook_target, _haul_from), false)
	_balta_git(_hook_target)
	if turgut.global_position.distance_to(player.global_position) < 12.0:
		turgut.emote("point")
	_far_join = Vector3.INF
	_ip_q = Vector3.INF
	_ben_join = Vector3.INF
	_haul_make()
	_haul_held = true
	player.hold_both(HAUL_L, HAUL_R)
	_haul_far.visible = true
	_haul_ben.visible = true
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
		_haul_ben = Bogaz.make_rope(self, Color("b89a6a"), 0.018)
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
		_haul_ben.visible = false
		_haul_near.visible = false


## İpi bırakan (x) ya da yerine yeni varan (y) azabın kolu önce iner, sonra ipe uzanır (sn): inerken uzanınca iki geçiş üst üste
## biniyor, gövde asılırken el ipten 25-60 cm geride geliyordu. Yürüyenin kolu yolda iner, beklemesi kısa
const HALAT_DUR := Vector2(1.7, 0.4)
const NIS_PAY := [0.35, 0.3, 0.0, 0.0, 0.3]      # savunanların oyuncuya attığı atış oranı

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
	if _ben_join.distance_to(join) > 0.06:
		_ben_join = join
		Stage.rope_to(_haul_ben, [at, join])
	if Soldier.HALAT:
		_ip_azap(at)
	elif _far_join.distance_to(_haul_from) > 0.1:
		_far_join = _haul_from
		Bogaz.rope(_haul_far, at, _haul_from + Vector3(0, 0.9, 0), 0.0)
	for s in _haulers:
		if s.has_meta("stage_walk") or s.has_meta("geciyor"):
			s.pose = "stand"
			s.rope = []
			s.set_meta("halat_t", maxf(_t + HALAT_DUR.y, float(s.get_meta("halat_t", 0.0))))
		elif s.pose == "haul" or _t >= float(s.get_meta("halat_t", 0.0)):
			s.pose = "haul"
			s.rope = [at, at + (_ip_q - at) * 1.3] if Soldier.HALAT else [at, hi]


var _ben_join := Vector3.INF

## G38: ip fıçıdan azapların ellerinden düz geçer, en arkadaki azabın ardında oyuncunun eline kırılır (_ip_q). Eskiden
## fıçıdan oyuncuya tek düz çizgiydi: oyuncu yana kayınca (0,6 m'ye dek azaplar yer değiştirmez) ip azapların gövdesinden
## geçiyor ya da ellerinden uzaklaşıyordu. Azaplar yerinde değilken kırık nokta düz çizgiye yumuşakça döner
var _ip_q := Vector3.INF

func _ip_azap(at: Vector3) -> void:
	var arka: Soldier = null
	for s in _haulers:
		if not s.has_meta("stage_walk") and not s.has_meta("geciyor") and (arka == null or s.global_position.z > arka.global_position.z):
			arka = s
	var u := _haul_from + Vector3(0, 1.45, 0)
	var z := (arka.global_position.z if arka != null else lerpf(at.z, u.z, 0.7)) + 0.4
	var t := clampf((z - at.z) / maxf(0.1, u.z - at.z), 0.1, 0.98)
	var hdf := at.lerp(u, t)
	_ip_q = hdf if _ip_q == Vector3.INF else _ip_q.move_toward(hdf, get_process_delta_time() * 1.5)
	# Son azabın elinden sonra ip yere sarkar
	var son := Vector3(_ip_q.x + (_ip_q.x - at.x) * 0.08, 0, _ip_q.z + 0.55)
	son.y = _haul_from.y + 0.04
	if _far_join.distance_to(_ip_q) > 0.03:
		_far_join = _ip_q
		Stage.rope_to(_haul_far, [at, _ip_q, _ip_q.lerp(son, 0.6) + Vector3(0, -0.12, 0), son])


## Bir "hey": arkadaki azaplar geriye yaslanır; iyi çekişte fıçı sallanır, üçüncüde devrilir. Kaçan çekişte savunan
## ipi baltayla keser.
func _heave(good: bool) -> void:
	if _hook_target < 0:
		return
	var b := _barrels[_hook_target]
	if not good:
		# Ritim kaçtı: baltacı fırsatı kullanır (gelmediyse ip yalnız gevşer)
		if is_instance_valid(_baltaci) and not _baltaci.has_meta("stage_walk"):
			_balta_vur(true)
		else:
			Audio.sfx("cloth", -8.0, 1.3)      # ip gevşer: boşa giden çekiş de duyulur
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
	if _pull >= (3 if barrels_down < 2 or sur.eski_mi else 4):
		_topple(_hook_target)
		_clear_hook()


func _topple(i: int) -> void:
	var b := _barrels[i]
	b.set_meta("down", true)
	barrels_down += 1
	_kesilen = 0
	# Yer, düşeceği noktanın KENDİ yüzeyinden sorulur: b.position'ın yüksekliği moloz tepesiydi ve _on_rubble ikisinin büyüğünü
	# aldığı için fıçı da dökülen toprağı da aşağıda tepe yüksekliğinde havada kalıyordu (sahibi, 26 Aralık)
	var a := b.position
	var dx := a.x + randf_range(-0.5, 0.5)
	var dz := a.z + 3.6
	var yan := 0.25
	if not sur.eski_mi:
		# Yamacın iki yanına yuvarlanır, gediğin önü açık kalır (üçü yan yana durunca bölüğün de oyuncunun da yolunu kapatıyordu)
		var yer: Vector2 = {2: Vector2(2.15, 2.5), 1: Vector2(-2.35, 2.7), 3: Vector2(3.0, 3.1)}.get(i, Vector2(signf(a.x) * 3.3, 2.4))
		dx = yer.x + randf_range(-0.1, 0.1)
		dz = a.z + yer.y
		yan = signf(yer.x) * 0.45
	var to := Vector3(dx, _floor_y(dx, dz) + 0.4, dz)
	var tw := b.create_tween()
	tw.tween_property(b, "rotation:x", deg_to_rad(92.0), 0.4).set_ease(Tween.EASE_IN)
	# Yamaçtan aşağı, yere yapışık kayar (düz çizgide sırtın içinden geçiyordu)
	tw.tween_method(func(k: float) -> void:
		var z := lerpf(a.z, dz, k)
		var x := lerpf(a.x, dx, pow(k, 1.5))
		var y0 := _floor_y(x, z)
		var y1 := _floor_y(x, z + 1.0)
		b.position = Vector3(x, y0 + 0.4, z)
		b.rotation.x = PI * 0.5 + atan2(y0 - y1, 1.0)
		b.rotation.y = yan * k, 0.0, 1.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Vfx.dust(self, to, 1.4)
		Audio.sfx("land_thud", -2.0, 0.6)
		# Kapağı açılır, toprak dökülür
		_toprak_dok(to.x + (0.0 if sur.eski_mi else signf(yan) * 0.45), to.z + 1.1, 0.85 if sur.eski_mi else 0.7, 7 + i))
	_orgu_goc(i)
	if sur.eski_mi:
		walls.set_repair(maxi(0, 4 - barrels_down))
	elif barrels_down == 2:
		walls.set_repair(4)      # ardındaki dolgunun ortası açılır: Cenevizliler oradan çıkar
	elif barrels_down >= YOL_FICI:
		walls.set_repair(2)
	Fx.trauma(0.3)
	if _next_barrel() >= 0 and not _haulers.is_empty() and (barrels_down != 2 or _sally_done or sur.eski_mi):
		get_tree().create_timer(0.8, false).timeout.connect(func():
			if phase == "stockade" and barrels_down < YOL_FICI and _hook == null and _next_barrel() >= 0 and not _sallying and not _haulers[0].has_meta("geciyor"):
				_haul_place(_haul_spots(_next_barrel(), Vector3.INF), false))
	if barrels_down == 1:
		hud.bark("SPK_AZAPBASI", "D37O_AB_PULL_1", 2.5)
	elif barrels_down == 3:
		hud.bark("SPK_AZAPBASI", "D37O_AB_PULL_3", 2.5)


## Dökülen toprak yamacın kendi yüzeyine oturur ve eğimine yatar (fıçının yüksekliğine konuyordu: düz tabanı havadaydı)
func _toprak_dok(x: float, z: float, r: float, tohum: int) -> void:
	var gx := (_floor_y(x + 0.5, z) - _floor_y(x - 0.5, z))
	var gz := (_floor_y(x, z + 0.5) - _floor_y(x, z - 0.5))
	var n := Moloz.topak(self, Vector3(x, _floor_y(x, z) - 0.06, z), r, Color("6a5236"), tohum)
	n.quaternion = Quaternion(Vector3.UP, Vector3(-clampf(gx, -1.2, 1.2), 1.0, -clampf(gz, -1.2, 1.2)).normalized())


## Fıçının ardındaki örgü de göçer: kazıklar yamaca yatar, ardındaki basamak çöker, savunan geri iner; delik gözle görülür
func _orgu_goc(i: int) -> void:
	if i >= _orgu.size():
		return
	var n := _orgu[i]
	for c in n.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)
	var bas := _basamak[i]
	for c in bas.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)
	_savunan_in(i)
	if i == 2 or i == 3:
		_balta_geri()
	var tw := n.create_tween()
	tw.tween_interval(0.3)
	tw.tween_callback(func():
		Audio.sfx("wood_creak", -2.0, 0.7)
		Vfx.dust(self, n.position + Vector3(0, 0.8, 0.3), 1.6))
	tw.tween_property(n, "rotation:x", PI * 0.5 + _yamac_egimi(n.global_position), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "rotation:y", randf_range(-0.12, 0.12), 0.75)
	tw.tween_callback(func():
		Vfx.dust(self, n.position + Vector3(0, 0.1, 1.0), 1.2)
		Audio.sfx("land_thud", -3.0, 0.85)
		Fx.trauma(0.25))
	if i < _orgu_toprak.size():
		var tt := _orgu_toprak[i].create_tween()
		tt.tween_interval(0.4)
		tt.tween_property(_orgu_toprak[i], "scale", Vector3(1.1, 0.5, 1.3), 0.7).set_ease(Tween.EASE_OUT)
	var tb := bas.create_tween()
	tb.tween_interval(0.35)
	tb.tween_property(bas, "rotation:x", -0.62, 0.5).set_ease(Tween.EASE_IN)
	tb.parallel().tween_property(bas, "position:y", bas.position.y - 0.16, 0.5).set_ease(Tween.EASE_IN)


## Yatan örgünün açısı: ucu yamaca değene dek iner (yatay yatınca dik yamacın üstünde toprağıyla havada duruyordu)
func _yamac_egimi(k: Vector3) -> float:
	if sur.eski_mi:
		return 0.1
	var e := 0.1
	for i in 6:
		var z := k.z + 1.5 * cos(e)
		e = lerpf(e, clampf(atan2(k.y - _floor_y(k.x, z), 1.5 * cos(e)), 0.05, 1.15), 0.7)
	return e


## Bastığı yer göçen baltacı sağlam basamağa geçer
func _balta_geri() -> void:
	for i: int in [4, 0, 3, 1]:
		if not _barrels[i].has_meta("down"):
			_balta_git(i)
			return


var _tas_n: Node                # taşı kaldırmış, atmak üzere olan taşçı
var _tas_gol: Node3D


## Taş döngüsü: 8–10 sn'de bir surdaki taşçılardan yakın olanı taşı kaldırır (Turgut bağırır: "Yukarı bak!"); eli bırakana
## dek oyuncuyu izler, bırakınca düşeceği yer gölgelenir. Oyuncu gölgeden çıkarsa boşa düşer.
func _tas_dongu(dt: float) -> void:
	if is_instance_valid(_tas_n):
		if _tas_n.get("durum") in ["al", "nisan"]:
			if not _tehdit():      # kararma, dövüş, barikatın içi: taş elde kalır, atılmaz
				_tas_n.call("dur")
				_tas_n.call("surdur")
				_tas_n = null
			else:
				_tas_n.set("_nokta", _tas_hedef())
		return
	_stone_t -= dt
	if _stone_t > 0.0 or not _tehdit():
		return
	_stone_t = randf_range(8.0, 10.0)
	_drop_stone()


func _tas_hedef() -> Vector3:
	var p := player.global_position
	return Vector3(p.x, _floor_y(p.x, p.z) + 0.05, p.z)


func _drop_stone() -> void:
	var l := _tasci.duplicate()
	var px := player.global_position.x
	l.sort_custom(func(a: Node, b: Node) -> bool:
		return absf((a.get("kisi") as Node3D).global_position.x - px) < absf((b.get("kisi") as Node3D).global_position.x - px))
	for n: Node in l:
		if n.call("at_simdi", _tas_hedef()):
			_tas_n = n
			hud.bark("SPK_AZAPBASI", "D37O_AB_STONE", 1.6)
			turgut.emote("point")
			return


func _tas_atildi(yer: Vector3, n: Node) -> void:
	if n != _tas_n:
		return
	if is_instance_valid(_tas_gol):
		_tas_gol.queue_free()
	_tas_gol = Kit.leke(self, yer + Vector3(0, 0.03, 0), Vector2(2.3, 2.3), Color(0.03, 0.03, 0.03, 0.85))      # yumuşak gölge (kapkara diskti)
	_tas_gol.scale = Vector3(0.3, 1, 0.3)
	_tas_gol.create_tween().tween_property(_tas_gol, "scale", Vector3.ONE, 1.3)
	if GameState.autotest:
		# Bot gölgeyi görüp yana çekilir
		get_tree().create_timer(0.35, false).timeout.connect(func():
			if is_instance_valid(player) and not player.frozen:
				player.global_position.x = clampf(yer.x + (-1.6 if yer.x > 0.4 else 1.6), -2.4, 2.4))


func _tas_dustu(yer: Vector3, n: Node) -> void:
	if n != _tas_n:
		return
	_tas_n = null
	if is_instance_valid(_tas_gol):
		_tas_gol.queue_free()
	Vfx.dust(self, yer, 0.8)
	Audio.sfx("land_thud", -4.0, 1.0)
	for k in 4:
		var c := EsyaModel.tas(self, 0.09, yer + Vector3(0, 0.12, 0))
		var ct := c.create_tween()
		var q := yer + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
		ct.tween_property(c, "position", Vector3(q.x, _floor_y(q.x, q.z) + 0.04, q.z), 0.35)
	if Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() < 0.9 and _tehdit():
		if bool(player.get_meta("kalkan_yukari", false)):      # taşı kalkan tutar, kolu sarsar
			player.hurt(6.0, yer + Vector3(0, 6, 0))
			return
		stone_hits += 1
		player.hurt(25.0, yer + Vector3(0, 6, 0))
		hud.bark("SPK_TOLGA", "D37O_T_HIT", 3.0)


## Barikattaki en geniş delik: (ortası x, eni). Yoksa eni 0
func _gecit() -> Vector2:
	var best := Vector2.ZERO
	var bas := -1
	for i in BARRELS + 1:
		var acik := i < BARRELS and _barrels[i].has_meta("down")
		if acik and bas < 0:
			bas = i
		elif not acik and bas >= 0:
			var en := (i - bas) * 1.4
			if en > best.y:
				best = Vector2(-2.8 + (bas + i - 1) * 0.7, en)
			bas = -1
	return best


## Cenevizlilerin yolu: surun ardındaki iki köşeden (delikten bakan oyuncu görmez; meydanın ortasında beliriyorlardı) deliğe
func _ic_yol() -> Dictionary:
	var g := _gecit()
	var on := Vector3(g.x, _floor_y(g.x, BARREL_Z + 1.0), BARREL_Z + 1.0)
	var ara := Vector3(g.x, _gedik_y(g.x, BARREL_Z - 1.6), BARREL_Z - 1.6)
	var z := sur.dis_sur_z0() - 1.3
	var kose: Array = []
	for x: float in [-7.2, 7.2, -8.4]:
		kose.append(Vector3(x, _ic_y(x, z), z))
	return {"from": kose, "via": [Vector3(g.x, _ic_y(g.x, z), z), ara, on]}


## 3b. Gedikten çıkan Cenevizliler: bölükbaşı ve iki azap yanında
func _sally() -> void:
	_sallying = true      # devrilen fıçının ardından azapları ipe yürüten zamanlayıcı çıkışta onları düellocuların yoluna sokmasın
	_clear_hook()
	_isci_sakla()
	hud.bark("SPK_AZAPBASI", "D37O_AB_SALLY", 3.0)
	hud.set_objective(tr("UI_OBJ37O_SALLY"))
	await _kilic_uzat()
	if _hizir:
		# "Sol yanındayım": Hızır (mavi dolamalı) gerçekten sola gelir. Sözü bitince adsız asker olur, dövüşe kalkar
		var hz := squad[3]
		var sol := player.global_position - player.global_transform.basis.x * 1.3 - player.global_transform.basis.z * 0.5
		Stage.walk_on_ground(hz, sol, _floor_y, 3.4, _barikat_orta() + Vector3(0, 1.4, 0))
		await get_tree().create_timer(1.4, false).timeout
		hz.set_meta("spk", "SPK_AZAP")
		hud.bark("SPK_AZAP", "D37O_HZ_SALLY", 3.0)
		await get_tree().create_timer(2.2, false).timeout
		hz.remove_meta("spk")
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
		var dp := crest + Vector3(-1.2 + k * 1.2, 0, -0.6)
		if not sur.eski_mi:      # delikten çıkıp yamacın başında yayılırlar (sağlam duran fıçıların içinden değil)
			dp = Vector3(_gecit().x + (k - 1) * 1.3, 0, BARREL_Z + 2.4 + absf(k - 1.0) * 0.5)
			dp.y = _floor_y(dp.x, dp.z)
		specs.append({"pos": dp, "blade": "spathion", "shield": k != 1, "name": "SPK_GENOESE",
			"look": {"coat": Color("8a8e96"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": k == 0}})
	var dalga := {"specs": specs, "max_active": 2, "skill": 0.4 if not lose else 0.9, "allies": 1 if not lose else 0, "limit": 45.0}
	if not sur.eski_mi:
		dalga.merge(_ic_yol())
	var r: Dictionary = await WaveRunner.run(self, hud, player, [dalga], "kilij")
	_duel_won = r["won"]
	if not _duel_won:
		# Yenilgi: Tolga yere serildi; azaplar ayağından tutup barikatın önüne, moloz dilinin dibine çeker. Kılıç
		# bölükbaşına döndü (düello bitti); bu gece yeniden kılıç yok: geri çekilme borusu çalar.
		await hud.say("SPK_TOLGA", "D37O_T_SALLY_LOST")
		await hud.fade_to(1.0, 0.4)
		_barikat_onar()      # "Deliği arkalarından kapattılar": kararma açılınca geçit gerçekten kapalıdır
		player.global_position = _stockade_spot()
		player.face(_barikat_orta() + Vector3(0, 2.0, 0))
		await hud.card([[tr("UI_CH37O_SALLY_LOST"), 22, Color("f2e6c9")]], 2.6 if not GameState.autotest else 0.3)
		hud.clear_card()
		await hud.fade_to(0.0, 0.4)
	elif _next_barrel() >= 0:
		# Dövüş bitti: kararma yok, azaplar ipin başına yürüyerek döner (oyuncu kararıp kanca yerine konuyordu)
		_haul_place(_haul_spots(_next_barrel(), player.global_position), false)
		# Dövüşenler de yerlerine çekilir: yamacın ortasında durup fıçıyı kapatmasınlar
		for e: Array in _bolum_yerleri():
			if e[0] in _haulers or not _ayakta(e[0]) or sur.eski_mi:
				continue
			_yerine_don(e[0], e[1], e[2])
	_sallying = false
	player.frozen = false


## Dövüşen asker kendi gövdesiyle yerine döner (devir.gd): o yürürken bölüm ikinci bir yere çekmez
func _devir_bitsin(who: Node3D) -> void:
	var t := 0.0
	while t < 3.0 and is_instance_valid(who) and (who.get_parent() is Duelist or who.has_meta("devir_donuyor")):
		await get_tree().process_frame
		t += get_process_delta_time()


func _yerine_don(who: Node3D, hedef: Vector3, bak: Vector3) -> void:
	await _devir_bitsin(who)
	if not _ayakta(who):
		return
	await _yandan(who, hedef, 3.0)
	if is_instance_valid(who) and phase == "stockade":
		await Stage.walk_on_ground(who, hedef, _floor_y, 3.0, bak)


## Bölükten biri oyuncunun burnunun dibinde durup yüzüyle görüşü kapatmaz: önde 1,9 m'den yakınsa yanına açılır
## (dövüşenler, yürüyenler, ipçiler sayılmaz)
var _yer_t := 0.0

func _yer_ac() -> void:
	if GameState.autotest or sur.eski_mi:
		return
	var p := player.global_position
	var ileri := -player.camera.global_basis.z
	ileri.y = 0.0
	if ileri.length() < 0.1:
		return
	ileri = ileri.normalized()
	var yan := ileri.cross(Vector3.UP)
	var bolukten: Array = [turgut, squad[3], squad[4], squad[5]]
	var son_z := float(sur.teras()["z1"]) - 0.7
	for who: Node3D in bolukten:
		if not _ayakta(who) or not who.visible or who.get_parent() is Duelist \
				or ["stage_walk", "geciyor", "devir_donuyor", "veriyor"].any(func(m: String) -> bool: return who.has_meta(m)):
			continue
		var v := (who.global_position - p) * Vector3(1, 0, 1)
		if v.length() > 1.9 or v.dot(ileri) < v.length() * 0.1:
			continue
		var y := 1.0 if v.dot(yan) >= 0.0 else -1.0
		for a: Vector2 in [Vector2(y * 2.6, 1.0), Vector2(y * 2.4, -0.8), Vector2(-y * 2.6, 1.0), Vector2(-y * 2.4, -0.8)]:
			var q := p + yan * a.x + ileri * a.y
			if absf(q.x) > 5.2 or q.z > son_z or q.z < BARREL_Z + 2.6:
				continue
			q.y = _floor_y(q.x, q.z)
			if absf(q.y - who.global_position.y) > 1.1 or (bolukten + _haulers).any(func(b: Node3D) -> bool:
					return b != who and is_instance_valid(b) and Vector2(b.global_position.x - q.x, b.global_position.z - q.z).length() < 0.9):
				continue
			if who is Soldier:
				(who as Soldier).pose = "stand"
			Stage.walk_on_ground(who, q, _floor_y, 2.6, _barikat_orta() + Vector3(0, 1.4, 0))
			return


## Silahsız ipçiler dövüşün içinde durmaz: gedikle oyuncu arasındaki çizgiden uzakta, terasın ucunda çömelip beklerler
func _isci_sakla() -> void:
	var z := (float(sur.teras()["z1"]) - 0.7) if not sur.eski_mi else SPOT_Z + 3.0
	while _sallying and is_inside_tree():
		var p := Vector2(player.global_position.x, player.global_position.z)
		var g := Vector2(_gecit().x, BARREL_Z)
		var yer: Array = [-5.0, -3.6, -2.2, 2.2, 3.6, 5.0]
		yer.sort_custom(func(a: float, b: float) -> bool:
			var va := Vector2(a, z)
			var vb := Vector2(b, z)
			return Geometry2D.get_closest_point_to_segment(va, p, g).distance_to(va) > Geometry2D.get_closest_point_to_segment(vb, p, g).distance_to(vb))
		for k in _haulers.size():
			var s := _haulers[k]
			if not _ayakta(s) or s.has_meta("stage_walk"):
				continue
			var q := Vector3(yer[k], _floor_y(yer[k], z), z)
			if Vector2(s.global_position.x - q.x, s.global_position.z - q.z).length() > 1.7:
				if s.rig:
					s.rig.activity = ""
				Stage.walk_on_ground(s, q, _floor_y, 3.4, _barikat_orta() + Vector3(0, 1.4, 0))
			elif s.rig and s.rig.activity == "":
				s.rig.activity = "crouch"
		_yer_ac()
		await get_tree().create_timer(0.7, false).timeout
	for s in _haulers:
		if is_instance_valid(s) and s.rig and s.rig.activity == "crouch":
			s.rig.activity = ""


## 3c. Yol açıldı: fıçı işi biter, bölük bağırarak gediğe yüklenir. Oyuncu da gelirse tepede Giustiniani'nin yedeğiyle kısa
## bir çarpışma olur; gelmezse bölük bir süre dayanır, sonra boru geri çağırır (tarih: bu gece geçilemedi).
func _yuklen() -> void:
	phase = "yuklen"
	_haul_off()
	_kanca_istemi(-1)
	await get_tree().create_timer(1.3, false).timeout      # örgü göçsün, delik görünsün
	_yukleniyor = true
	if is_instance_valid(_baltaci):
		_baltaci.look_target = player      # fıçı işi bitti: gediğe bakar (sırtı dönük duruyordu)
	_takviye_kur()
	squad[3].set_meta("no_rally", true)      # dövüşe kalkmaz: gedikte vurulacak azap o
	var g := _gecit()
	var tepe := Vector3(g.x, _floor_y(g.x, BARREL_Z - 0.2), BARREL_Z - 0.2)
	hud.set_objective(tr("UI_OBJ37O_RUSH"), tepe + Vector3(0, 1.4, 0))
	Audio.sfx("war_cry", -1.0, 0.95)
	turgut.emote("cheer")
	var bol: Array = [squad[3], squad[4], squad[5], _haulers[0], _haulers[1], _haulers[2], turgut]
	for k in bol.size():
		var w: Node3D = bol[k]
		if not _ayakta(w):
			continue
		if k == 1 or k == 2:      # okçular yayını bırakmaz: yamacın iki ucuna sokulup atışı sürdürür
			_okcu_sokul(w as Soldier, clampf(g.x + (-3.4 if k == 1 else 3.4), -3.9, 3.9))
			continue
		# Ortadan oyuncu geçer: bölük yolun iki yanından tırmanır
		var x: float = clampf(g.x + [-1.35, 1.35, 1.75, -1.7, -2.6, -1.9, 2.0][k], -3.6, 3.6)
		var z: float = BARREL_Z + [0.9, 1.0, 2.2, 2.1, 3.9, 3.6, 4.3][k]
		if k >= 3 and k < 6:
			_yuklenen_ipci(k - 3, Vector3(x, 0, z))
		else:
			_kos(w, Vector3(x, 0, z), 0.12 * k)
	var t := 0.0
	var vardi := false
	while t < YUKLEN_SURE and not vardi:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var p := player.global_position
		if GameState.autotest:
			var q := Vector3(move_toward(p.x, g.x, dt * 3.0), 0, move_toward(p.z, BARREL_Z + 1.4, dt * 4.0))
			player.global_position = Vector3(q.x, _floor_y(q.x, q.z) + 0.05, q.z)
		vardi = p.z < BARREL_Z + 3.0 and absf(p.x - g.x) < 3.2
		if fmod(t, 6.0) < dt:
			Audio.sfx("heave_shout" if randf() < 0.5 else "war_cry", -7.0, randf_range(0.9, 1.1))
	if vardi:
		_tepede = true
		var lose := GameState.autotest and GameState.autotest_variant == "lose"
		var specs := []
		for k in 3:
			var dp := Vector3(clampf(g.x + (k - 1) * 1.0, -2.4, 2.4), 0, BARREL_Z - 0.6 - absf(k - 1.0) * 0.5)
			dp.y = _floor_y(dp.x, dp.z)
			specs.append({"pos": dp, "blade": "spathion", "shield": k != 0, "name": "SPK_GENOESE",
				"look": {"coat": [Color("8a8e96"), Color("7a2a24"), Color("5a6a7a")][k], "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": k == 2}})
		var dalga := {"specs": specs, "max_active": 2, "skill": 0.35 if not lose else 0.9, "allies": 1, "limit": 28.0}
		dalga.merge(_ic_yol())
		var rr: Dictionary = await WaveRunner.run(self, hud, player, [dalga], "kilij")
		_yuklen_won = rr["won"]
	if GameState.autotest:
		print("TASIMA6FAZ faz=yuklen t=%.1f vardi=%s" % [t, vardi])
	await _takviye(vardi and _yuklen_won)
	_yukleniyor = false
	_tepede = false


func _yuklenen_ipci(k: int, hedef: Vector3) -> void:
	await _silah_al(k)
	if is_instance_valid(_haulers[k]) and phase == "yuklen":
		_haulers[k].remove_meta("no_rally")
		_kos(_haulers[k], hedef, 0.0)


func _okcu_sokul(w: Soldier, x: float) -> void:
	var ni := w.get_node_or_null("Nisanci")
	if ni != null:
		ni.call("dur")
	await Stage.walk_on_ground(w, Vector3(x, 0, BARREL_Z + 5.0), _floor_y, 3.8, _barikat_orta() + Vector3(0, 1.4, 0))
	if is_instance_valid(w) and ni != null and is_instance_valid(ni) and phase == "yuklen":
		ni.call("surdur")


var _takv: Array[Person] = []      # iç meydandan yetişen yedek
var _ilerle := 0.0                 # kazanılan çarpışmadan sonra bölüğün öne aldığı yol

## Yedek, surun ardında (gedikten görünmeyen iki köşede) bekler; birer birer kurulur
func _takviye_kur() -> void:
	if sur.eski_mi:
		return
	for k in 6:
		var yan := -1.0 if k % 2 == 0 else 1.0
		var x := yan * (8.4 + int(k / 2) * 0.95)
		var z := sur.dis_sur_z0() - 1.0 - int(k / 2) * 0.35
		var p := _ceneviz(Vector3(x, _ic_y(x, z), z), "spear_shield", 20 + k)
		p.face_toward(Vector3(0, p.global_position.y, z))
		_takv.append(p)
		await get_tree().create_timer(0.25, false).timeout


## Gedik neden geçilemedi, görünür: kazanan bölük bağırıp bir adım ilerler; surun ardından koşan yedek kalkan duvarıyla
## deliği doldurur, Giustiniani ortasına geçer, oyuncu kalkanla geri itilir. Boru bundan sonra çalar.
func _takviye(kazandi: bool) -> void:
	if sur.eski_mi or _takv.is_empty():
		return
	hud.set_objective("")
	var g := _gecit()
	_doruk = true
	giust.look_target = player
	# Gediği dolduran yedek bölümün doruğu: o an oyuncuya nişan alınmaz, uyarı yazıları yüzlerin üstüne binmez
	if not GameState.autotest:
		_tufekci_sus()
		for n in _nis:
			if is_instance_valid(n):
				n.set("pay", 0.0)
	if kazandi:
		_tepede = false
		_ilerle = 0.8
		Audio.sfx("war_cry", -2.0, 1.05)
		for w: Node3D in [squad[3], _haulers[1], turgut]:
			if _ayakta(w) and w.visible and not w.get_parent() is Duelist:
				w.call("emote", "cheer")
		await get_tree().create_timer(2.0, false).timeout
	_ilerle = 0.0
	Audio.sfx("war_cry", -3.0, 0.82)
	_bak_yumusak(Vector3(g.x, _gedik_y(g.x, BARREL_Z - 2.0) + 1.3, BARREL_Z - 2.4), 0.8)
	var xs: Array = [-1.75, 1.75, -0.8, 0.8, -1.3, 1.3]
	for k in _takv.size():
		var z := BARREL_Z - (1.75 if k < 4 else 2.7)
		_takviye_kos(_takv[k], Vector3(clampf(g.x + float(xs[k]), -3.4, 3.4), 0, z), k * 0.14)
	if giust.rig and not giust.has_meta("stage_walk"):
		Stage.walk_on_ground(giust, Vector3(g.x, 0, BARREL_Z - 1.55), _ic_y, 2.2, player.global_position)
	await get_tree().create_timer(2.3 if not GameState.autotest else 0.4, false).timeout
	# Kalkan duvarı bir adım yürür: gedikteki oyuncu geri itilir, bölük yüzü düşmanda geriler
	Audio.sfx("kick_metal", -3.0, 0.75)
	Fx.trauma(0.35)
	_vurulan_dusur()
	if player.global_position.z < BARREL_Z + 1.4 and not GameState.autotest:
		player.stagger(0.5)
		await _geri_it(BARREL_Z + 2.6)
	await get_tree().create_timer(0.5, false).timeout


## Tüfekçi susar ama surda kalır (Gunner.stop gövdeyi de siliyor, göz önünde yok oluyordu); oyuncu bakmıyorken gider
func _tufekci_sus() -> void:
	if _gn == null or not is_instance_valid(_gn):
		return
	var g := _gn
	_gn = null
	gunner_shots = g.shots
	gunner_dodged = g.dodged
	if not GameState.autotest:
		g._dive_arm(false)
		g.state = "wait"
		g._spark.visible = false
		g._fuse.light_energy = 0.0
		g.set_process(false)
		await _goz_disinda_gizle(g)
	if is_instance_valid(g):
		g.stop()


func _takviye_kos(p: Person, hedef: Vector3, gecik: float) -> void:
	await get_tree().create_timer(gecik, false).timeout
	if not is_instance_valid(p):
		return
	var yan := signf(p.global_position.x)
	await Stage.walk_on_ground(p, Vector3(yan * 3.4, 0, sur.dis_sur_z0() - 1.2), _ic_y, 5.6)
	if is_instance_valid(p):
		await Stage.walk_on_ground(p, hedef, _ic_y, 5.0, hedef + Vector3(0, 0, 6.0))
	# Duvarda dikilmez: kısa aralarla mızrağını uzatır
	while is_instance_valid(p) and p.is_inside_tree() and phase in ["yuklen", "stockade", "cekil"]:
		p.look_target = player
		p.set_activity("thrust_b")
		await get_tree().create_timer(0.8, false).timeout
		if is_instance_valid(p):
			p.set_activity("")
		await get_tree().create_timer(randf_range(0.9, 2.4), false).timeout


## Oyuncu yüzü önde geri itilir (yamaçtan kayar)
func _geri_it(z1: float) -> void:
	var a := player.global_position
	var k := 0.0
	while k < 1.0 and not player.frozen:
		await get_tree().physics_frame
		k = minf(1.0, k + get_physics_process_delta_time() / 0.6)
		var z := lerpf(a.z, z1, 1.0 - (1.0 - k) * (1.0 - k))
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(a.x, _floor_y(a.x, z) + 0.05, z)


## Yaralının nereden geldiği görülür: gedikte soldaki azap mızrak yiyip yığılır (arkadaşları çeker, sonra ovada kalkanda yatar)
func _vurulan_dusur() -> void:
	var h := squad[3]
	if GameState.autotest or not _ayakta(h) or not h.visible or h.get_parent() is Duelist:
		return
	var d := h.get_node_or_null("DostTepki")
	if d == null:
		return
	d.set("geri", Vector3(0, 0, 1))
	d.call("vurul", Vector3(h.global_position.x, h.global_position.y, h.global_position.z - 2.0))


func _kos(who: Node3D, hedef: Vector3, gecik: float) -> void:
	await get_tree().create_timer(gecik, false).timeout
	if not is_instance_valid(who):
		return
	await Stage.walk_on_ground(who, hedef, _floor_y, 4.2, _barikat_orta() + Vector3(0, 1.4, -3.0))
	# Tepede itişme: bir hamle öne, yüzü düşmanda bir adım geri; arada bağırır (dikilip beklemezler). Oyuncu dövüşe girince
	# dövüşe kalkmayanlar yamacın iki yanına açılır: oyuncunun önünü ve yüzünü kapatmazlar
	while is_instance_valid(who) and phase == "yuklen" and who.is_inside_tree() and who.visible:
		await get_tree().create_timer(randf_range(0.4, 1.3), false).timeout
		if not is_instance_valid(who) or phase != "yuklen" or not _yukleniyor or not who.is_inside_tree() or who.get_parent() is Duelist \
				or not _ayakta(who) or who.get("rig") == null or (who.get("rig") as Rig).lock > 0:
			continue
		var bak := _barikat_orta() + Vector3(0, 1.4, -3.0)
		var yan := signf(who.global_position.x - _gecit().x)
		if _tepede and absf(hedef.x) < 2.7:
			hedef = Vector3((yan if yan != 0.0 else 1.0) * randf_range(2.8, 3.6), 0, clampf(who.global_position.z + randf_range(0.2, 1.2), BARREL_Z + 1.7, BARREL_Z + 4.6))
			await Stage.walk_on_ground(who, hedef, _floor_y, 3.0, bak)
		elif randf() < 0.3:
			who.call("emote", "cheer")
		elif who.global_position.z > hedef.z - _ilerle - 0.15:
			await Stage.walk_on_ground(who, hedef + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.7, -0.35) - _ilerle), _floor_y, 2.2, bak)
		else:
			await _geri_adim(who, hedef)


var _tepede := false      # oyuncu gediğe vardı, çarpışma başladı
var _doruk := false       # yedek gediği dolduruyor

## Yüzü önde kalarak geri çekilir (dönüp sırtını düşmana vermez)
func _geri_adim(who: Node3D, q: Vector3) -> void:
	who.set_meta("geri_yuru", true)
	var a := who.global_position
	var t := 0.0
	while t < 0.7 and is_instance_valid(who) and who.is_inside_tree() and not who.get_parent() is Duelist:
		await get_tree().process_frame
		if get_tree().paused or not is_instance_valid(who):
			continue
		t += get_process_delta_time()
		var p := a.lerp(q, clampf(t / 0.7, 0.0, 1.0))
		who.global_position = Vector3(p.x, _floor_y(p.x, p.z), p.z)
	if is_instance_valid(who):
		who.remove_meta("geri_yuru")


## Boru çaldı: bölük yamaçtan kalasa doğru geri koşar
func _geri_kac() -> void:
	if sur.eski_mi or GameState.autotest:      # bot kararmada geçer: bölük de o sırada konur (_geri_kur)
		return
	var teras_z := float(sur.teras()["z1"]) - 1.4
	_geri_yer_kur()
	for k in _geri.size():
		var w: Node3D = _geri[k][0]
		if not _ayakta(w) or w == squad[0]:      # squad[0] ovadaki kıyıda bekliyordu
			continue
		if w is Soldier:
			(w as Soldier).pose = "stand"
			(w as Soldier).rope = []
		var u := DRAG_FROM + (_geri[k][1] as Vector3)
		_kac(w, [Vector3(-3.4 - k * 0.25, 0, teras_z - (k % 3) * 0.7), Vector3(PLANK_X + 2.6, 0, teras_z), Vector3(PLANK_X, 0, FAR_Z - 1.0),
			Vector3(PLANK_X, 0, EDGE_Z + 0.4), Vector3(u.x, 0, u.z)], k * 0.25)


func _kac(who: Node3D, yol: Array, gecik: float) -> void:
	who.set_meta("geciyor", true)
	await get_tree().create_timer(gecik, false).timeout
	await _devir_bitsin(who)
	for q: Vector3 in yol:
		if not is_instance_valid(who) or not phase in ["yuklen", "stockade", "cekil", "drag"]:
			break
		await _yandan(who, q, 5.8)      # oyuncudan hızlı: kalasta tam önünde koşup görüşü kapatıyordu
		await Stage.walk_on_ground(who, q, _floor_y, 5.8)
	if is_instance_valid(who):
		who.remove_meta("geciyor")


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


## Boru çaldı: oyuncu bölükle kalastan ovaya kendi döner, ardından oklar gelir (birkaç adım atınca ekran kararıyor, oyuncu
## hendeğin öte yakasına konuyordu). Varmazsa (düştü, durdu) eskisi gibi kararıp konur.
func _cekil() -> void:
	phase = "cekil"
	_yarali_kur()
	if GameState.autotest or sur.eski_mi:
		await hud.fade_to(1.0, 0.3)
		player.global_position = DRAG_FROM + Vector3(0, 0.05, 0)
		_geri_kur()
		await hud.fade_to(0.0, 0.3)
		return
	player.enable_climb([Rect2(-32.0, 14.0, 64.0, 98.0)])      # kalastan düşen yan merdivenden çıkar
	var t := 0.0
	var ok_t := 1.5
	while t < 70.0 and Vector2(player.global_position.x - DRAG_FROM.x, player.global_position.z - DRAG_FROM.z).length() > 3.2:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var p := player.global_position
		if p.z < FAR_Z + 1.0:
			hud.set_objective(tr("UI_OBJ37O_CEKIL"), Vector3(PLANK_X, _far_y() + 1.3, FAR_Z))
		else:
			hud.set_objective(tr("UI_OBJ37O_YARALI"), DRAG_FROM + Vector3(0, 1.3, -2.2))
			if p.y > PLANK_Y - 0.5 and p.z < EDGE_Z - 0.4 and absf(p.x - PLANK_X) < 0.9:      # koşarken kalastan kaymaz
				player.global_position.x = move_toward(p.x, PLANK_X, dt * 2.5)
		ok_t -= dt
		if ok_t <= 0.0:
			ok_t = randf_range(2.2, 3.4)
			assault.volley(Vector3(p.x + randf_range(-3.0, 3.0), 0, p.z - 4.5), 3.5, 9, false, 1.6)
	player.disable_climb()
	if Vector2(player.global_position.x - DRAG_FROM.x, player.global_position.z - DRAG_FROM.z).length() > 3.2:
		await hud.fade_to(1.0, 0.5)
		player.global_position = DRAG_FROM + Vector3(0, 0.05, 0)
		player.face(DRAG_TO)
		_geri_kur()
		await hud.fade_to(0.0, 0.5)


## Yaralı kıyıda, kalkanın üstünde yatar: başı ipin ucunda, ayakları yerde sürünür (yalnız ayağı kalkandaydı, kalkan boş görünüyordu)
func _yarali_kur() -> void:
	_sled = Node3D.new()
	add_child(_sled)
	_sled.position = DRAG_FROM + Vector3(0, 0, -2.2)
	# ASCI 44: düz diskti; sırtta taşınan kalkanın kendisi, yüzü yere (yaralı içinde yatar)
	# Kalkan ters durur: göbeği yerde, içi yukarı, kenarı bir karış havada (sivri göbek yaralının karnından çıkıyordu)
	var kizak := Node3D.new()
	kizak.position = Vector3(0, 0.171, 0.12)
	kizak.rotation_degrees.x = 100.0
	kizak.scale = Vector3.ONE * 1.6
	_sled.add_child(kizak)
	_kalkan_modeli(kizak)
	_kalkan_canak(kizak)
	# İpin bağlı olduğu demir halka, kalkanın öndeki kenarında
	var halka := MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.026
	hm.outer_radius = 0.04
	halka.mesh = hm
	halka.material_override = Props.mat(Color("4a4a50"), 0.0, false, "", false)
	halka.position = KALKAN_HALKA
	halka.rotation_degrees = Vector3(62.0, 0, 0)
	_sled.add_child(halka)
	wounded.visible = true
	_sled.visible = false
	_yarali_goster()
	wounded.position = Vector3.ZERO
	remove_child(wounded)
	_sled.add_child(wounded)
	wounded.position = Vector3(0, 0.27, -1.05)      # sırtı çanağın içinde, dizinin ardı kenarın üstünde
	wounded.rotation = Vector3(-PI * 0.5 - 0.05, PI, 0)
	# Göğe bakar. Kendi bakışı olmayan askeri HUD söz boyunca konuşana çeviriyor; yatan kişi ayak ucundan dönüp kalkanın
	# bir metre ötesine savruluyor, kalkan boş görünüyordu
	var gok := Node3D.new()
	gok.position = Vector3(0, 40.0, -5.0)
	_sled.add_child(gok)
	wounded.look_target = gok
	wounded.set_meta("no_face_player", true)
	wounded.set_meta("no_turn", true)
	Mutfak.esya(_sled, "esya/el/esya_zil", Vector3(0.4, 0.17, 0.26), Vector3(0.24, 0.1, 0.24))      # "Zilini düşürmüşsün. Ben aldım"


const KALKAN_HALKA := Vector3(0, 0.215, 0.82)

## Kalkanın ağı yaralı taşıyacak biçime getirilir: sivri göbek kubbeye, içteki kayışlar iç yüze bastırılır; içi deri kaplı
## çanak olur. Ağ yalnız bu kopyada değişir. h: kalınlık (0 kayış yüzü … 1 göbeğin ucu), r: ortadan uzaklık; ikisi de yarıçap oranı
func _kalkan_canak(k: Node3D) -> void:
	var nn := Vector3(0, 0.1736, 0.9848)
	var c := Vector3(0, 0.014, 0.079)
	var R := 0.42
	var ic := func(u: float) -> float: return 0.30 + 0.20 * (1.0 - u * u)
	var dis := func(u: float) -> float: return 0.35 + 0.23 * (1.0 - u * u)
	for n in k.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var T := k.global_transform.affine_inverse() * mi.global_transform
		var Ti := T.affine_inverse()
		var yeni := ArrayMesh.new()
		for si in mi.mesh.get_surface_count():
			var d := mi.mesh.surface_get_arrays(si)
			if d.size() <= Mesh.ARRAY_VERTEX or not (d[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var vv: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			for i in vv.size():
				var p := T * vv[i] - c
				var h := p.dot(nn)
				var yan := p - nn * h
				var u := yan.length() / R
				if u < 0.86:
					h = clampf(h / R + 0.517, float(ic.call(u)), float(dis.call(u)))
					vv[i] = Ti * (c + yan + nn * (h - 0.517) * R)
			d[Mesh.ARRAY_VERTEX] = vv
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
			yeni.surface_set_material(si, mi.get_active_material(si))
		mi.mesh = yeni
	# Deri iç yüz
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t1 := Vector3.RIGHT
	var t2 := nn.cross(t1)
	for j in 9:
		var u := 0.93 * j / 8.0
		for i in 37:
			var a := TAU * i / 36.0
			var y := t1 * cos(a) + t2 * sin(a)
			st.set_normal((-nn - y * 0.5 * u).normalized())
			st.set_uv(Vector2(cos(a), sin(a)) * u * 0.8)
			st.add_vertex(c + y * u * R + nn * (float(ic.call(u)) - 0.517 - 0.012) * R)
	for j in 8:
		for i in 36:
			var q := j * 37 + i
			for w: int in [q, q + 1, q + 37, q + 1, q + 38, q + 37]:
				st.add_index(w)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mt := Props.mat(Color("5c3a28"), 0.0, false, "cloth", false)
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mt
	k.add_child(m)


## Aynı kişi iki yerde görünmez: düşen azap gözden çıkınca (ya da oyuncu kıyıya yaklaşırken) kalkandaki beden gelir
func _yarali_goster() -> void:
	while is_instance_valid(_sled) and phase == "cekil" and squad[3].visible \
			and player.global_position.distance_to(DRAG_FROM) > 24.0:
		await get_tree().process_frame
	squad[3].visible = false
	if is_instance_valid(_sled):
		_sled.visible = true


func _drag() -> void:
	await _cekil()
	phase = "drag"
	_drop_cymbal_and_shield()
	player.kalkan.al()            # iki el kızakta
	_bak_yumusak(DRAG_TO + Vector3(0, 1.4, 0), 0.9)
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
	turgut.face_toward(_sled.position)
	turgut.emote("point")
	_soz([["SPK_AZAPBASI", "D37O_AB_05"], ["SPK_AZAP", ("D37O_HZ_01_T1" if Siege.outcome(41) == "41O.1" else "D37O_HZ_01") if _hizir else "D37O_AZ_01"]])
	player.frozen = false
	player.hold_both(DRAG_L, DRAG_R)      # iki el kalkanın ipinde (varsayılan eşya cebe)
	hud.set_objective(tr("UI_OBJ37O_DRAG"), DRAG_TO + Vector3(0, 1.4, 0))
	var t := 0.0
	var pot_t := 5.0
	var said := false
	var kay := 0.0             # ip kaydı: kızağın geri gideceği yol (m)
	var dedi := false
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
		if _slip_t <= 0.0 and _slipping < 0.0 and (not hud.line_open or _slip_t < -4.0):      # uyarı o anki satırın altında kalmasın
			_slipping = 0.0
			hud.set_prompt(tr("UI_PROMPT37O_GRIP"))
			hud.bark("SPK_AZAPBASI", "D37O_AB_SLIP", 1.5, true)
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
				kay = 2.0
				Audio.sfx("cloth", -4.0, 0.7)
		if kay > 0.0:      # kızak yamaçtan geri kayar (bir karede 2 m sıçrıyor, oyuncuyu da çekiyordu)
			var g := minf(kay, dt * 4.0)
			kay -= g
			_sled.position.z -= g
		# Kızak ipin ucunda oyuncunun ardından gelir (en çok 1,4 m/sn); ip gerilir
		# İp boyu: oyuncu kızaktan 3,2 m'den fazla uzaklaşamaz (kızağı çekmeden koşulmaz)
		var away := player.global_position - _sled.position
		away.y = 0.0
		if away.length() > 3.2:
			var fixp := _sled.position + away.normalized() * 3.2
			player.global_position = Vector3(fixp.x, player.global_position.y, fixp.z)
		var tgt := Vector3(player.global_position.x, O.y, player.global_position.z - 2.4)
		if _slipping < 0.0 and kay <= 0.0 and _sled.position.distance_to(tgt) > 0.2:
			_sled.position = _sled.position.move_toward(tgt, dt * 1.4)
		_geri_yuru(dt)
		var a := _sled.position + KALKAN_HALKA + Vector3(0, 0.01, 0.03)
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
		if pot_t <= 0.0 and (said or not hud.line_open or pot_t < -4.0):
			# Gedikte yenilen kolun ardından daha sık atarlar; püskürtülmeden önce yenilenler toparlanamamıştır
			pot_t = randf_range(3.0, 4.5) if GameState.autotest else (randf_range(4.0, 5.5) if _yuklen_won else randf_range(2.6, 3.6))
			# "Sağa çek": ilki hemen önünde, solunda (oyuncu +z'ye bakar, sağı −x) yanar
			var cy := Vector3(player.global_position.x + (randf_range(-2.0, 2.0) if said else 0.7), O.y, player.global_position.z + randf_range(3.0, 6.0))
			if cy.z < DRAG_TO.z - 9.0:      # surdan atılan çömlek düzlüğe yetişmez (son sözler alevin dibindeydi)
				_throw_pot(cy)
				if not said:
					said = true
					hud.bark("SPK_AZAPBASI", "D37O_AB_POT", 2.5, true)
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
		if not dedi and _sled.position.z > DRAG_FROM.z + 5.0 and not hud.chain_busy():      # çukurdaki kalaslar önünde görünürken
			dedi = true
			hud.bark("SPK_TOLGA", "D37O_T_DRAG", 3.0)
		# Kalaslar geçildi, burası düzlük: son sözler ip çekilirken söylenir (çekiş bitince durup 12 sn dinleniyordu)
		if not _son_soz and not GameState.autotest and _sled.position.z > DRAG_TO.z - 10.0 and not hud.chain_busy() \
				and not (_hizir and (slips >= 3 or t >= 120.0)):      # yetişemeyen Hızır'ın vedası çekiş bitince, başında
			_son_sozler(t)
	hud.set_prompt("")
	hud.set_objective("")
	if GameState.autotest:
		print("TASIMA6FAZ faz=surukle t=%.1f" % t)
	player.release_both()                    # ip bırakılır
	phase = "duzluk"
	for pot: Array in _pots:      # geride kalan ateşler söner
		if is_instance_valid(pot[0]):
			var sn := (pot[0] as Node3D).create_tween()
			sn.tween_property(pot[0], "scale", Vector3(0.05, 0.05, 0.05), 1.4)
			sn.tween_callback((pot[0] as Node3D).queue_free)
	_pots.clear()
	_son_sozler(t)
	await _soz_bitsin()
	await get_tree().process_frame
	while hud.chain_busy():
		await get_tree().process_frame


var _son_soz := false

func _son_sozler(t: float) -> void:
	if _son_soz:
		return
	_son_soz = true
	if _hizir:
		# Hızır'ın akıbeti: ip üç kez kaydıysa ya da çekiş uzadıysa (ateş birikintilerinde oyalanıldı) yetişmez
		var fell := slips >= 3 or t >= 120.0
		GameState.flags["hizir_fell"] = fell
		_soz([["SPK_AZAP", "D37O_HZ_FELL" if fell else "D37O_HZ_02"], ["SPK_AZAPBASI", "D37O_AB_06"]] + _gece_sonu())
	else:
		_soz([["SPK_AZAP", "D37O_AZ_02"], ["SPK_AZAPBASI", "D37O_AB_06"]] + _gece_sonu())


## Tolga'nın gece raporu. İki fıçı devrilip çıkışta yenilince "bir çizik bile almadı" denmez (yerde yatarken zaten söyledi)
func _gece_sonu() -> Array:
	if barrels_down >= 3:
		return [["SPK_TOLGA", "D37O_T_END_OK"]]
	return [["SPK_TOLGA", "D37O_T_END_BAD"]] if barrels_down == 0 else []


## Çekilen bölük: Turgut sağ yanında yürür (sesi gelirken sahnede yoktu), ötekiler önde, arkalarına bakarak ordugâha döner.
## Yolun ortasında çamur çukuruna atılmış iki kalas var: Tolga'nın "kalası geçince düzlük" dediği yer.
var _geri: Array = []

func _geri_yer_kur() -> void:
	if not _geri.is_empty():
		return
	for n in _haulers + squad:
		n.set_meta("no_rally", true)
	turgut.look_target = null
	_geri = [[turgut, Vector3(2.1, 0, 0.5)], [squad[4], Vector3(-2.6, 0, 4.2)], [squad[5], Vector3(1.0, 0, 6.3)],
		[_haulers[0], Vector3(-1.1, 0, 7.8)], [_haulers[1], Vector3(3.1, 0, 8.6)], [squad[0], Vector3(-3.4, 0, 9.4)], [_haulers[2], Vector3(-4.6, 0, 6.8)]]
	_goz_disinda_gizle(squad[3])      # kalkanda yatan o
	var cz := DRAG_FROM.z + 15.0
	Kit.leke(self, Vector3(DRAG_FROM.x, O.y + 0.012, cz), Vector2(6.5, 3.6), Color(0.13, 0.095, 0.06, 0.92), 0.2)
	var kx: Array = []
	for k in 5:
		kx.append(Transform3D(Basis(Vector3(0.36, 0, 0), Vector3(0, 0, 4.4 - 0.2 * (k % 2)), Vector3(0, -0.07, 0)), Vector3(DRAG_FROM.x - 0.78 + k * 0.39, O.y + 0.035, cz + 0.08 * (k % 3))))
	Mutfak.coklu(self, "esya_kalas", kx)


## Kişi oyuncunun gözü önünde yok olmaz: kadrajdan çıkınca gizlenir
func _goz_disinda_gizle(who: Node3D) -> void:
	var t := 0.0
	while is_instance_valid(who) and t < 40.0 and player.camera.is_position_in_frustum(who.global_position + Vector3(0, 1.0, 0)):
		await get_tree().process_frame
		t += get_process_delta_time()
	if is_instance_valid(who):
		who.visible = false


## Kararmada: çekilen bölük ovadaki yerlerine konur (bot ve yetişemeyen oyuncu)
func _geri_kur() -> void:
	_geri_yer_kur()
	for n in _haulers + squad:
		if _ayakta(n):
			n.pose = "stand"
			n.rope = []
	for w in [squad[1], squad[2]]:
		w.visible = false
	for g: Array in _geri:
		if not _ayakta(g[0]):      # dövüşte düşen geri gelmez
			continue
		(g[0] as Node3D).visible = true
		(g[0] as Node3D).global_position = Vector3(DRAG_FROM.x, O.y, DRAG_FROM.z) + (g[1] as Vector3)
		(g[0] as Node3D).rotation.y = 0.0


func _geri_yuru(dt: float) -> void:
	for g: Array in _geri:
		var w := g[0] as Node3D
		if not _ayakta(w) or w.has_meta("geciyor") or w.has_meta("devir_donuyor") or w.get_parent() is Duelist:      # kalası hâlâ geçiyor ya da dövüşten dönüyor
			continue
		var h := Vector3(DRAG_FROM.x, O.y, _sled.position.z + 2.4) + (g[1] as Vector3)
		if w == turgut:
			h.x = clampf(player.global_position.x + 2.1, PLANK_X - 9.0, PLANK_X + 13.0)
		for pot: Array in _pots:      # yanan yerin içinden yürümez
			var c: Vector3 = pot[1]
			if Vector2(h.x - c.x, h.z - c.z).length() < 1.9:
				h.x = c.x + (1.9 if h.x >= c.x else -1.9)
		w.global_position = w.global_position.move_toward(h, dt * 1.7)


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
	pot.create_tween().tween_property(pot, "rotation", Vector3(randf_range(5.0, 9.0), 0, randf_range(-1.5, 1.5)), 1.9)
	Audio.sfx("whoosh_fly", -8.0, 0.9)
	var mark := Kit.leke(self, at + Vector3(0, 0.03, 0), Vector2(2.7, 2.7), Color(0.05, 0.03, 0.02, 0.85))
	mark.scale = Vector3(0.35, 1, 0.35)
	mark.create_tween().tween_property(mark, "scale", Vector3.ONE, 1.9)
	# Sur başından mancınıkla atılmış gibi yay çizerek gelir (1 sn'de düz çizgiyle iniyordu; görüp kaçmaya vakit yoktu)
	var a0 := pot.position
	var a1 := at + Vector3(0, 0.2, 0)
	var tw := pot.create_tween()
	tw.tween_method(func(q: float) -> void: pot.position = a0.lerp(a1, q) + Vector3(0, 7.0 * 4.0 * q * (1.0 - q), 0), 0.0, 1.0, 1.9)
	tw.tween_callback(func():
		pot.queue_free()
		if is_instance_valid(mark):
			mark.queue_free()
		Audio.sfx("explosion_small", -6.0, 1.1)
		for k in 5:
			var sh := Props.ball(self, 0.08, at + Vector3(0, 0.3, 0), Color("8a5a3a"), Vector3.ONE, 4)
			var st := sh.create_tween()
			st.tween_property(sh, "position", at + Vector3(randf_range(-1, 1), 0.05, randf_range(-1, 1)), 0.3)
		if phase != "drag":      # çekiş bitti: havadaki son çömlek sönük düşer
			return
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
	player.frozen = true
	phase = "dawn"
	# Barikattan Urban'ın topuna geçiş başlıksızdı (17o/22o/32o'daki kalıp: kararmada yer ve saat kartı)
	await hud.card([[tr("UI_CH37O_DAWN"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	if is_instance_valid(_rope):
		_rope.queue_free()
	if is_instance_valid(_drag_root):
		_drag_root.queue_free()
	walls.make_dawn(2.0)      # kararma açılmadan ağarır (0,01: ilk yarım dakika hâlâ geceydi)
	for p in _takv:
		if is_instance_valid(p):
			p.queue_free()
	_takv.clear()
	_barikat_onar()      # "Sabaha barikat yine ayakta olur": gece açılan yol sabah kapalı
	# Siperin ucunda buluşurlar: Urban'ın yanından sur ve onarılmış barikat görünür (topun başında sepetler kapatıyordu)
	var yer := gun.position + Vector3(-15.4, 0.0, -10.4)
	var ona := _barikat_orta() - yer
	ona.y = 0.0
	ona = ona.normalized()
	player.global_position = yer + Vector3(0, 0.05, 0)
	for c in get_children():      # yolda kalmış olmasın: şafakta topunun başında
		if c is Walker and (c as Walker).person == urban:
			c.queue_free()
	urban.position = yer + ona * 2.9 + Vector3(ona.z, 0, -ona.x) * 1.25
	urban.look_target = player
	urban.face_toward(player.global_position)
	player.face(urban.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	player.frozen = false
	var ok := barrels_down >= 3
	var l: Array = [["SPK_URBAN", "D37O_U_03"], ["SPK_TOLGA", "D37O_T_U2"], ["SPK_URBAN", "D37O_U_04"]]
	# Urban'la konuşurken gözü surda: söz bitene dek işsiz dinlenmez, onarılan barikatı kendi bulur
	_soz(l)
	hud.set_objective(tr("UI_OBJ37O_BAK"), _barikat_orta() + Vector3(0, 1.4, 0))
	await _barikata_bak()
	await _soz_bitsin()
	player._fov_to(0.3, 1.2)
	_soz([["SPK_NIHAT", "D37O_N_END"]])
	await _soz_bitsin()
	hud.set_objective("")
	player.frozen = true
	player._fov_to(1.0, 0.8)
	_outcome = "37O.1" if ok else "37O.2"
	Siege.record(37, _photo, "SIEGE_NOTE_37O_%s" % _outcome.split(".")[1])


## Oyuncu barikata gerçekten bakınca (6°) görüş yavaşça yaklaşır: gece açılan yol kapanmış, savunanlar yerinde
func _barikata_bak() -> void:
	var t := 0.0
	var s := 0.0
	while s < 0.4 and t < 14.0 and not GameState.autotest:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var c := player.camera
		var a := rad_to_deg((-c.global_basis.z).angle_to(_barikat_orta() + Vector3(0, 1.0, 0) - c.global_position))
		s = s + get_process_delta_time() if a < 6.0 else 0.0
	if t >= 14.0:
		_bak_yumusak(_barikat_orta() + Vector3(0, 1.0, 0), 1.0)
	player._fov_to(0.6, 0.9)      # konuşan Urban da kadrajda kalır; sözler bitince barikata yaklaşır
	hud.set_objective("")


func _on_focus(id: String) -> void:
	var k := ""
	match id:
		"turgut":
			if phase == "cymbal" and _zil_hazir and not _took_cymbal:
				k = "UI_PROMPT37O_CYMBAL"
		"kalkan":
			if phase == "cymbal" and not _kalkan_aldi and not _zil_hazir:
				k = "UI_PROMPT37O_KALKAN"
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
			if phase == "cymbal" and _zil_hazir and not _took_cymbal:
				_give_cymbal()
		"kalkan":
			if phase == "cymbal" and not _kalkan_aldi and not _zil_hazir:
				_kalkan_aldi = true
				_yer_kalkan.queue_free()
				player.kalkan.ver("osm")
				player.hand_gesture("throw")
				Audio.sfx("cloth", -6.0, 0.8)
				hud.set_prompt("")
		"plank":
			if phase == "plank" and not _carrying_plank and not _plank_down and not _kalas_iniyor:
				_carrying_plank = true
				hud.set_prompt("")      # "E: kalası omuzla" taşırken de duruyordu
				player.speed_mult = 0.6
				_kalas_yaw = player.rotation.y
				_plank_carried = _kalas_yap()
				_plank_carried.global_position = PLANK_PILE + Vector3(0, 0.3, 0)
				if _kalaslar.size() > 4:
					_kalaslar[4].visible = false      # omuza alınan, yığının üstündeki
				for i in 3:
					squad[i].set_meta("shoulder_load", true)
					if squad[i].rig:
						squad[i].rig.activity = "carry"
				Audio.sfx("wood_creak", -6.0, 0.9)
		"edge":
			if phase == "plank" and _carrying_plank and (GameState.autotest or not _kopru_mesgul):
				_carrying_plank = false
				player.speed_mult = 1.0
				player.release_both()
				if _istem != "":
					hud.set_prompt("")
					_istem = ""
				for i in 3:
					squad[i].remove_meta("shoulder_load")
					if squad[i].rig:
						squad[i].rig.activity = ""
				if _plank and _ekip_var and is_instance_valid(_plank_carried):
					_oyuncu_kalasi()
					return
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


## KÖPRÜ, KALAS KALAS (sahibinin ilk şikâyeti: "kalas koyuyoruz, köprü varken"). Hendekte iki ağaç sehpa hazır bekler, üstleri
## boştur. Kurulan şey taşınan kalasların kendisidir: her kalas (32 cm × 7,6 m) kıyıdan sürülür, önündekileri ileri iter; üçü
## bir sıra olur ve karşıya yetişir. İkinci sıra yanına gelir. Üstünde yürünen genişlik o an döşeli kalaslardır.
const KALAS_EN := 0.32
const KALAS_BOY := 7.6
const KALAS_GIRIS := 15.2              # kıyıda sürülmeye hazır kalasın ortası (köprü ortasından, +z)
const YIGIN_SIRA := [5, 2, 0, 3, 1]    # ekiplerin yığından alma sırası; 4'ü oyuncu omuzlar
var _kalaslar: Array[Node3D] = []
var _siralar: Array = [[], []]
var _kopru_n := 0
var _kopru_mesgul := false
var _ekip_var := false
var _ekip_i := 0
var _kiyida := false                   # oyuncunun kolu kalasla kıyıda bekliyor
var _oyuncu_koydu := false
var _kx := 0.0


func _kopru_tamam() -> bool:
	return _kopru_n >= 6 and not _kopru_mesgul


func _sira_x(r: int) -> float:
	return (KALAS_EN * 0.5 + 0.005) * (-1.0 if r == 0 else 1.0)


func _kalas_yap() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	Props.box(n, Vector3(KALAS_EN, 0.1, KALAS_BOY), Vector3.ZERO, Color("6a4a2c"))
	Props.strip_outlines(n)
	EsyaModel.k38(n, "esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"})      # G38
	return n


## Setin hazır köprüsünün ağı gizli kalır (çarpışması ve "kalas takılı" bilgisi kullanılır); yerine iki sehpa
func _kopru_kur() -> void:
	if _kalas_kopru == null:
		return
	var orta := Vector3(PLANK_X, PLANK_Y, (sur.hendek_z0() + sur.hendek_z1()) * 0.5)
	_plank = Node3D.new()
	_plank.name = "KalasSirasi"
	_plank.set_meta("no_bake", true)
	add_child(_plank)
	_plank.global_position = orta
	var k := _kalas_kopru
	var gt := k.global_transform
	k.get_parent().remove_child(k)
	_plank.add_child(k)
	k.global_transform = gt
	for m in k.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visible = false
	var ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	var dip := sur.hendek_dip_y() - 0.15
	for s: float in [-1.0, 1.0]:
		var c := orta + Vector3(0, -0.055, s * KALAS_BOY * 0.5)      # kalasların ek yeri sehpanın başlığında
		ag.kutu(c + Vector3(0, -0.18, -0.13), Vector3.RIGHT, Vector3.BACK, 1.5, 0.18, 0.26, Color.WHITE, true)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_dikme(ag, Vector3(c.x + sx * 1.15, dip, c.z + sz * 0.7), c + Vector3(sx * 0.5, -0.12, sz * 0.05), 0.15)
			_dikme(ag, Vector3(c.x + sx * 1.0, dip + 1.4, c.z - 0.52), Vector3(c.x + sx * 1.0, dip + 1.4, c.z + 0.52), 0.09)
		_dikme(ag, Vector3(c.x - 0.98, dip + 1.7, c.z), Vector3(c.x + 0.68, dip + 4.4, c.z), 0.1)
		_dikme(ag, Vector3(c.x + 0.98, dip + 1.7, c.z + 0.06), Vector3(c.x - 0.68, dip + 4.4, c.z + 0.06), 0.1)
		for sx: float in [-1.0, 1.0]:      # ayakların içinden geçilmez
			var b := StaticBody3D.new()
			b.set_meta("no_climb", true)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.35, 3.0, 1.2)
			cs.shape = bs
			b.add_child(cs)
			add_child(b)
			b.global_position = Vector3(c.x + sx * 1.0, dip + 1.5, c.z)
	ag.mesh_ekle(self, Props.mat(Color("6a4a2c"), 0.0, false, "wood"), "KalasSehpa")


static func _dikme(ag, a: Vector3, b: Vector3, t: float) -> void:
	load("res://scripts/world/ist/sur_oyun_parca.gd").KalasKopru._dikme(ag, a, b, t)


## Sınama ve ekipsiz yol: altı kalas birden yerinde
func _kalas_indir() -> void:
	_kalas_iniyor = true
	Audio.sfx("wood_creak", -4.0, 0.75)
	await get_tree().create_timer(1.5, false).timeout
	while _kopru_n < 6:
		var n := _kalas_yap()
		n.reparent(_plank, false)
		n.position = Vector3(_sira_x(_kopru_n / 3), -0.005, (float(_kopru_n % 3) - 1.0) * KALAS_BOY)
		(_siralar[_kopru_n / 3] as Array).append(n)
		_kopru_n += 1
	for t in _kalaslar:
		t.visible = false
	_kopru_carp()
	_kopru_acildi()


func _kopru_acildi() -> void:
	_plank_down = true
	_kalas_iniyor = false


## Çarpışma o an döşeli kalasları izler: önündeki boşluğa adım atan düşer
func _kopru_carp() -> void:
	var a: Array = _siralar[0]
	if a.is_empty():
		return
	_kalas_kopru.call("tak")
	for m in _kalas_kopru.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visible = false
	var uc := INF
	for n: Node3D in a:
		uc = minf(uc, n.position.z - KALAS_BOY * 0.5)
	var ard := 1.5 * KALAS_BOY
	var cift := (_siralar[1] as Array).size() >= 3
	var g := _kalas_kopru.get("govde") as StaticBody3D
	var bs := (g.get_child(0) as CollisionShape3D).shape as BoxShape3D
	bs.size = Vector3(KALAS_EN * 2.0 + 0.1 if cift else KALAS_EN + 0.2, 0.12, ard - uc)
	g.global_position = _plank.to_global(Vector3(0.0 if cift else _sira_x(0), 0.045 - 0.06, (ard + uc) * 0.5))


## Üstünden geçilirken basılan açıklık çöker, ek yerlerinde (sehpada) düzelir
func _kalas_esne(z: float, en_cok: float, dt: float) -> void:
	if _plank == null or _kalas_kopru == null:
		return
	var h := 0.0
	if z != INF:
		var u := z - _plank.global_position.z
		var b := KALAS_BOY * 0.5
		var y := (sur.hendek_z1() - sur.hendek_z0()) * 0.5
		if absf(u) < b:
			h = sin(PI * (u + b) / (2.0 * b))
		elif absf(u) < y:
			h = sin(PI * (absf(u) - b) / (y - b))
	_plank.global_position.y = move_toward(_plank.global_position.y, PLANK_Y - maxf(h, 0.0) * en_cok, dt * 0.12)


## Oyuncunun kolu kalası kıyıya indirdi
func _oyuncu_kalasi() -> void:
	var n := _plank_carried
	_plank_carried = null
	var ekip: Array = [squad[0], squad[1], squad[2]]
	_kalas_iniyor = true
	_oyuncu_koydu = true
	await _kopru_it(n, ekip)
	if _kopru_n < 3:
		hud.set_objective(tr("UI_OBJ37O_SIRA"), Vector3(PLANK_X, PLANK_Y + 1.0, EDGE_Z + 0.4))
	_ekip_dongu(ekip)


## Üç kişilik ekip yığından kalas alıp getirir, köprü bitene dek. Oyuncunun kalası gelmeden ilk sıra tamamlanmaz.
func _ekip_dongu(kisi: Array) -> void:
	while _ekip_i < YIGIN_SIRA.size() and is_inside_tree():
		if _ekip_i >= 2 and not _oyuncu_koydu:
			await get_tree().create_timer(0.2, false).timeout
			continue
		var t0 := _kalaslar[YIGIN_SIRA[_ekip_i]]
		_ekip_i += 1
		await _ekip_kalas(kisi, t0)
	for i in kisi.size():      # iş bitti: kıyıda, geçişin iki yanında bekler
		if _ayakta(kisi[i]) and not kisi[i].has_meta("geciyor"):
			var yan := -1.0 if kisi[0] == squad[0] else 1.0
			Stage.walk_on_ground(kisi[i], Vector3(PLANK_X + yan * (1.5 + i * 0.7), 0, EDGE_Z + 1.0 + i * 0.9), _ova_yer, 2.6, Vector3(PLANK_X, O.y + 1.0, FAR_Z))


const EKIP_ARA := [-2.5, 0.0, 2.5]      # kalas boyunca üç kişi

func _ekip_kalas(kisi: Array, t0: Node3D) -> void:
	for i in 3:
		Stage.walk_on_ground(kisi[i], Vector3(t0.global_position.x + 0.44, 0, t0.global_position.z + EKIP_ARA[i]), _ova_yer, 3.4, t0.global_position + Vector3(0, 0.3, EKIP_ARA[i]))
	var t := 0.0
	while t < 6.0 and kisi.any(func(k: Node3D) -> bool: return k.has_meta("stage_walk")):
		await get_tree().process_frame
		t += get_process_delta_time()
	var n := _kalas_yap()
	n.global_transform = t0.global_transform
	t0.visible = false
	for k: Soldier in kisi:
		k.set_meta("shoulder_load", true)
		if k.rig:
			k.rig.activity = "carry"
	Audio.sfx_at("wood_creak", n, -8.0)
	var omuz := O.y + 1.47
	var giris := _plank.global_position.z + KALAS_GIRIS
	await _kalas_gotur(n, kisi, Vector3(n.global_position.x, omuz, n.global_position.z), 0.55)
	var serit := Vector3(PLANK_X + 1.45, omuz, giris)      # kıyıda sıra beklenen yer
	await _kalas_gotur(n, kisi, serit, maxf(n.global_position.distance_to(serit) / 2.4, 0.5))
	while _kopru_mesgul or (_carrying_plank and _kiyida):
		await get_tree().process_frame
	_kopru_mesgul = true
	await _kalas_gotur(n, kisi, Vector3(PLANK_X + _sira_x(0 if _kopru_n < 3 else 1), omuz, giris), 0.6)
	await _kopru_it(n, kisi)


## Omuzdaki kalası taşıyanlarıyla birlikte götürür (kalas kişilerin solunda, −z'ye doğru)
func _kalas_gotur(n: Node3D, kisi: Array, hedef: Vector3, sure: float) -> void:
	var a := n.global_position
	var yb := n.rotation.y
	var t := 0.0
	while t < sure and is_instance_valid(n):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var q := clampf(t / sure, 0.0, 1.0)
		q = q * q * (3.0 - 2.0 * q) if sure < 1.0 else q
		n.global_position = a.lerp(hedef, q)
		n.rotation.y = lerp_angle(yb, 0.0, q)
		for i in 3:
			var k := kisi[i] as Soldier
			var y := Vector3(n.global_position.x + 0.42, O.y, n.global_position.z + EKIP_ARA[i])
			k.global_position = k.global_position.move_toward(y, dt * 5.0)
			k.rotation.y = lerp_angle(k.rotation.y, PI, clampf(dt * 8.0, 0.0, 1.0))
		_yol_ver(n.global_position)


## Kalas yere iner, kıyıdan sürülür: sıranın bütünü bir kalas boyu ileri gider
func _kopru_it(n: Node3D, kisi: Array) -> void:
	_kopru_mesgul = true
	var r := 0 if _kopru_n < 3 else 1
	n.reparent(_plank, true)
	var a := n.transform
	var b := Transform3D(Basis.IDENTITY, Vector3(_sira_x(r), 0.05, KALAS_GIRIS))
	for k: Soldier in kisi:
		k.remove_meta("shoulder_load")
		if k.rig:
			k.rig.activity = "push"
	var t := 0.0
	while t < 0.4:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		n.transform = a.interpolate_with(b, smoothstep(0.0, 0.4, t))
		_yol_ver(n.global_position)
		_iten_yer(n, kisi, 0.0, get_process_delta_time())
	Audio.sfx_at("wood_creak", n, -2.0)
	var sira: Array = _siralar[r]
	sira.append(n)
	var bas: Array = sira.map(func(m: Node3D) -> Vector3: return m.position)
	t = 0.0
	while t < 1.15:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var q := clampf(t / 1.15, 0.0, 1.0)
		q = q * q * (3.0 - 2.0 * q)
		for i in sira.size():
			var h: Vector3 = bas[i]
			(sira[i] as Node3D).position = Vector3(h.x, lerpf(h.y, -0.005, q) + 0.1 * sin(PI * q), h.z - KALAS_BOY * q)
		_yol_ver(n.global_position)
		_iten_yer(n, kisi, q, get_process_delta_time())
	_kopru_n += 1
	var uc: Vector3 = _plank.to_global((sira[0] as Node3D).position - Vector3(0, 0, KALAS_BOY * 0.5))
	Vfx.dust(self, uc + Vector3(0, 0.1, 0.4), 0.5)
	Vfx.dust(self, Vector3(PLANK_X, PLANK_Y + 0.1, EDGE_Z), 0.4)
	Audio.sfx_at("land_thud", n, -2.0)
	for k: Soldier in kisi:
		if k.rig:
			k.rig.activity = ""
	_kopru_carp()
	_kopru_mesgul = false
	if _kopru_n == 3:
		_kopru_acildi()


## İtenler kalasın sağında, eğilip kıyıya kadar birlikte yürür
func _iten_yer(n: Node3D, kisi: Array, q: float, dt: float) -> void:
	for i in 3:
		var k := kisi[i] as Soldier
		var z := maxf(_plank.global_position.z + KALAS_GIRIS + EKIP_ARA[i] - KALAS_BOY * q, EDGE_Z + 0.6 + i * 0.85)
		k.global_position = k.global_position.move_toward(Vector3(n.global_position.x + 0.44, O.y, z), dt * 6.0)
		k.rotation.y = lerp_angle(k.rotation.y, PI, clampf(dt * 8.0, 0.0, 1.0))


## Kalasın yolunda dikilen oyuncu yana itilir: kalas ve taşıyanlar içinden geçmez
func _yol_ver(orta: Vector3) -> void:
	var p := player.global_position
	if p.z < EDGE_Z + 0.1 or absf(p.z - orta.z) > KALAS_BOY * 0.5 + 0.4 or p.y > PLANK_Y + 1.2:
		return
	var d := p.x - orta.x
	if d > -0.75 and d < 0.95:
		player.global_position.x += (1.0 if d > 0.35 else -1.0) * get_process_delta_time() * 3.2


var _ayak_t := 0.0

func _process(delta: float) -> void:
	_t += delta
	if phase in ["stockade", "yuklen"]:
		_giust_adim(delta)
		_ayak_t -= delta
		if _ayak_t <= 0.0 and not sur.eski_mi:      # dolgu her fıçıda biraz daha açılır: içeridekiler yere basar
			_ayak_t = 0.25
			for q: Person in _savunan + _takv:
				if is_instance_valid(q) and (q.has_meta("indi") or q in _takv) and _ayakta(q) and not q.has_meta("stage_walk") and q.is_visible_in_tree():
					Stage.plant_feet(q, _ic_y, 0.12)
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
		{"id": "37O.2", "key": "FLOW_37O_2B" if _outcome == "37O.2" and barrels_down > 0 else "FLOW_37O_2", "pos": Vector2(0.7, 0.72), "outcome": true},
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
		tr("UI_CH37O_STATS") % [beats_good, BEATS, barrels_down, YOL_FICI, falls, Siege.page_count(), Siege.page_total()],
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
	print("AUTOTEST %s chapter=37o variant=%s outcome=%s beats=%d/%d arrows=%d falls=%d barrels=%d/%d cuts=%d stones=%d slips=%d burns=%d duel=%s caught=%d sur=%s yuklen=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, beats_good, BEATS, arrows, falls, barrels_down, YOL_FICI, cuts, stone_hits, slips, burns, _duel_won,
		trespass.caught, "eski" if sur.eski_mi else "yeni", _yuklen_won])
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
	_zil_hazir = true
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
	if not _plank_down and not _kalas_iniyor:
		_yz["tus_yok"] += 1
		_on_interact("edge")
	await get_tree().create_timer(2.0, false).timeout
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
