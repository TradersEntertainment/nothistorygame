class_name ThraceRoad
extends Node3D
const Moloz := preload("res://scripts/level/moloz.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const NamluCember := preload("res://scripts/level/namlu_cember.gd")
## Bölüm 35o (Mart 1453): Trakya'da sırtlar arasından inen 300 m'lik yol. docs/OTTOMAN_NEW_A.md §3.2
##   Taşkın dere (14 m, kahverengi, köpüklü) ve yarım ahşap köprü: dört sehpa, iki yürünür kiriş, altı kalas yuvası.
##   Karşı kıyıda çamurlu düzlük (teker izleri, birikintiler), sonra 70 m'lik yokuş (iki fren kazığı, yan hendekler),
##   dipte gece konağı (ateşler, çadırlar, kazığa bağlı öküzler, koru). Ufukta sırtlar ve köyler; ilk bahar.
##   Konvoy: önde çift çift on iki öküz, altı bağlı araba, üstünde kızaktaki Şahi, iki yanda ip tutan adamlar.
## Dünya: yol +z yönünde iner; dere x boyunca +x'e akar.

const WATER_Y := -1.5
const BED_Y := -2.7
const BEAM_X := 0.9
const BEAM_Y := 0.12
const BEAM_Z := 8.6
const TRESTLES := [-4.8, -1.6, 1.6, 4.8]
const PLANKS := [-6.5, -3.9, -1.3, 1.3, 3.9, 6.5]
const PLANK_LEN := 2.55
const LASH_X := -1.55
const Mutfak := preload("res://scripts/level/mutfak.gd")
const RAMPA := 2.2                           # kıyı ayağından yola inen toprak rampanın boyu
const CONVOY_WAIT := -54.0                    # köprü kurulurken konvoyun beklediği yer (öküzler yığının gerisinde)
const PILE := Vector3(-3.4, 0.0, -12.2)     # kalas yığını (yakın kıyı, yolun solu)
const MUD_Z := 24.0
const BUNDLES := Vector3(5.6, 0.0, 19.0)
const SLOPE_Z0 := 40.0
const SLOPE_Z1 := 110.0
const SLOPE_DROP := 15.0
const POST1 := Vector3(3.9, 0.0, 44.0)
const POST3 := Vector3(3.9, 0.0, 84.0)      # yokuşun en dik yerinde: top ikinci kazıktan 45 m uzaklaşıp gözden küçülüyordu
const POST2 := Vector3(3.9, 0.0, 64.0)      # ilk kazıktan 20 m aşağıda (6 m arayla dikiliydi: ip niye taşınıyor belli değildi, top uzakta noktaydı)
const CAMP := Vector3(0.0, 0.0, 138.0)
const STAKES_Z := 150.0
const GROVE := Vector3(22.0, 0.0, 160.0)

const C_WOOD := Color("6a4a2c")
const C_ROAD := Color("6e5a42")
const C_BRONZE := Color("7a5a2c")

var sun: DirectionalLight3D
var env: WorldEnvironment
var _night_nodes: Array[Node] = []
var planks: Array[Node3D] = []        # kalaslar (bölüm kayar, bağlar)
var plank_bodies: Array[StaticBody3D] = []
var lash_posts: Array[Vector3] = []
var trestle_nodes: Array[Node3D] = []
var convoy: Array[Dictionary] = []    # {"n": Node3D, "d": float, "x": float, "kind": String}
var wagons: Array[Node3D] = []
var wheels: Array[Node3D] = []        # öndeki arabanın tekerleri (dönen)
var oxen: Array[Ox] = []
var men: Array[Person] = []
var gun: Node3D
var drover: Person
var camp_oxen: Array[Ox] = []
var fires: Array[Node3D] = []
var tents: Array[Node3D] = []
var _man_ropes: Array[MeshInstance3D] = []
var _man_handles: Array[Node3D] = []      # adamların iki elinin tuttuğu ip noktası (her karede ipin üstüne)
var _yoke_chain: MultiMeshInstance3D      # arabanın önünden boyunduruklara uzanan çeki zinciri (tek çoklu ağ)
var _t := 0.0
var convoy_s := CONVOY_WAIT
var sink := 0.0                       # öndeki arabanın çamura gömülmesi (0..0.5 m)


## Derenin ekseni köprüden uzaklaştıkça kıvrılır (vadi boyunca cetvelle çizilmiş kanal gibi ufka uzanıyordu); |x| < 40 düz
static func dere_z(x: float) -> float:
	var ax := absf(x)
	return signf(x) * 20.0 * smoothstep(40.0, 150.0, ax) + 7.0 * sin(x * 0.03) * smoothstep(60.0, 130.0, ax)


## Kıyının karaya girişi (m): küçük koy ve burunlar, iki yakada ayrı; köprü başı düz (kıyı cetvelle çizilmiş gibiydi)
static func kiyi_gir(x: float, z: float) -> float:
	var yan := 1.0 if z > dere_z(x) else -1.0
	return smoothstep(4.6, 9.5, absf(x)) * (0.3 + 0.8 * sin(x * 0.23 + 1.3 * yan + 0.4) + 0.5 * sin(x * 0.51 + 2.0 * yan) + 0.28 * sin(x * 1.13 + yan))


## Kıyı inişleri: köprünün iki yanında (x 18 ve −20) kıyı 31 dereceye yatar; dereye inen buradan yürüyerek çıkar (başka yerde
## kıyı 52-58 derece, oyuncunun sınırı 45). Döner: kıyının kaç metre genişlediği
static func inis(x: float) -> float:
	var d := absf(x - (18.0 if x > 0.0 else -20.0))
	return 4.2 * (1.0 - smoothstep(2.0, 6.5, d))


## Taşkın derenin içinde mi (yatakta, su yüzünün altında). Yatak yamaçlara doğru genişler ve kıvrılır: sabit z sınırıyla
## bakınca uzakta oyuncu göğsüne kadar suda derenin karşısına yürüyordu.
static func derede(p: Vector3) -> bool:
	return p.y < WATER_Y + 0.35 and absf(p.z - dere_z(p.x)) - kiyi_gir(p.x, p.z) < 9.6 + inis(p.x) + 30.0 * smoothstep(24.0, 95.0, absf(p.x))


static func ground_y(x: float, z: float) -> float:
	var h := 0.0
	# Vadi yamaçları
	h += 18.0 * smoothstep(22.0, 95.0, absf(x))
	# Arkada (Edirne yönü) hafif sırt
	h += 4.0 * smoothstep(-40.0, -130.0, z)
	# Dere yatağı: köprüde dar ve dik kıyılı, yamaçlara doğru genişler (tepeyi 2,6 m'de dimdik kesen bir yarıktı)
	var ch := 1.0 - smoothstep(7.0, 9.6 + inis(x) + 30.0 * smoothstep(24.0, 95.0, absf(x)), absf(z - dere_z(x)) - kiyi_gir(x, z))
	h = lerpf(h, BED_Y, ch)
	# Yokuş
	h -= SLOPE_DROP * smoothstep(SLOPE_Z0, SLOPE_Z1, z)
	# Yokuşta yol kenarı hendekleri
	if z > SLOPE_Z0 - 2.0 and z < SLOPE_Z1 + 4.0:
		var ax := absf(x)
		# geniş, yuvarlak kenarlı, derinliği değişen hendek (bıçakla kesilmiş dik yarıktı)
		h -= (0.55 + 0.12 * sin(z * 0.37 + x)) * smoothstep(3.1, 4.6, ax) * (1.0 - smoothstep(4.9, 6.6, ax)) * smoothstep(SLOPE_Z0 - 2.0, SLOPE_Z0 + 3.0, z) * (1.0 - smoothstep(SLOPE_Z1 - 1.0, SLOPE_Z1 + 4.0, z))
	# Çamur düzlüğünde hafif çukur
	h -= 0.18 * (1.0 - smoothstep(2.0, 9.0, Vector2(x, z - MUD_Z).length()))
	return h


## Konvoyun bastığı yükseklik: köprü açıklığında ve ayaklarda döşemenin üstü (eskiden arazi yüksekliğini izliyordu:
## arabalar, öküzler köprünün altından dere yatağına iniyordu)
static func road_y(x: float, z: float) -> float:
	var g := ground_y(x, z)
	if absf(z) < BEAM_Z + 1.4 and absf(x) < 2.1:
		return maxf(g, BEAM_Y + 0.1)
	if absf(z) < BEAM_Z + 1.4 + RAMPA and absf(x) < 2.1:      # kıyı ayağının toprak rampası
		return maxf(g, lerpf(BEAM_Y + 0.1, g, (absf(z) - BEAM_Z - 1.4) / RAMPA))
	return g


## Köprüde yan yan yürüyenler döşemenin kenarına çekilir (2,9 m'lik döşemede arabanın iki yanında tek sıra)
static func bridge_x(x: float, z: float) -> float:
	if absf(x) <= 1.2:
		return x
	var k := 1.0 - smoothstep(BEAM_Z + 1.4, BEAM_Z + 4.0, absf(z))
	return lerpf(x, signf(x) * 1.2, k)


func _ready() -> void:
	_env()
	_ground()
	_stream()
	_bridge()
	_mud()
	_slope()
	_camp()
	_horizon()
	_build_convoy()
	_details()
	update_convoy(convoy_s)
	# İp tutan adamların elleri ipte (kendi pozlarından sonra uygulanır)
	for i in men.size():
		if i < _man_handles.size():
			Stage.grip_hold(men[i], _man_handles[i], [Vector3(0.13, 0, 0), Vector3(-0.13, 0, 0)])


func _process(delta: float) -> void:
	_t += delta
	sarsinti = move_toward(sarsinti, 0.0, delta * 1.5)
	_konak_bak(delta)
	# G30c: boyunduruklar öküzlerin boynunu izler (yatınca iner): zincir ve ok her karede onlara
	_lay_chain()
	# Adamların ipleri (yayma P4): arabanın yan tahtasındaki halkadan adamın iki eline sarkarak gelir, ellerin ardından
	# kalçanın yanından yere iner, ucu yerde sürünür. Eller ipte (Stage.grip_hold, her adamın tutamak düğümü ipin
	# üstünde). Eskiden göğüsten arabaya gergin düz çubuktu, eller boştaydı.
	for i in men.size():
		if i < _man_ropes.size():
			_man_rope(i)
	# molada arada bir su içer, terini siler
	_mola_t -= delta
	if _mola_t <= 0.0 and not men.is_empty() and men[0].has_meta("mola"):
		_mola_t = randf_range(1.6, 3.2)
		var m := men[randi() % men.size()]
		if m.activity == "" and m.rig:
			m.rig.emote(["sip_su", "facepalm", "nod", "laugh"][randi() % 4])


var _mola_t := 2.0


## Köprüde arabanın yanında adama yer yok (döşeme 2,9 m, araba 2,5 m: adamlar tekerin içinden yürüyordu). İlk dört arabanın
## sekiz adamı önden geçip karşıda yerini alır ("serbest"); son iki arabanın dört adamı ipi bırakıp en arkadan iter (arka_k)
const ARKADAN := 8                    # men[8..11]
var yol_ac := 0.0                     # 1: öndeki adamlar ipleriyle yana açılır (çalı demeti atılırken tekerin önü boş)
var arka_k := 0.0                     # 0: yerlerinde, 1: son arabanın ardında


## Adam konvoyla taşınmaz, yerini bölüm verir; ipi arabada toplanır
func adam_ayir(i: int) -> void:
	var m := men[i]
	m.remove_meta("mola")
	m.set_meta("serbest", true)
	Stage.grip_release(m)
	m.set_activity("")


## i. adamın konvoydaki yeri (molada: ikişerli durdukları yer)
func adam_yer(i: int, molada := false) -> Vector3:
	for it: Dictionary in convoy:
		if it["n"] != men[i]:
			continue
		var z: float = convoy_s + float(it["d"])
		var x := bridge_x(it["x"], z)
		if molada:
			z -= 0.55 if (i / 2) % 2 == 0 else -0.55
			x += signf(x) * (0.55 + 0.25 * ((i * 5) % 3))
		elif i < 4 and yol_ac > 0.0:
			x += signf(x) * (1.5 if i < 2 else 0.7) * smoothstep(0.0, 1.0, yol_ac)
		return Vector3(x, road_y(x, z), z)
	return men[i].global_position


## Konvoydaki yerine döner; ipi yarım saniye sonra ele alır
func adam_al(i: int) -> void:
	var m := men[i]
	if not m.has_meta("serbest"):
		return
	m.look_target = null
	m.remove_meta("serbest")
	m.set_activity("")
	get_tree().create_timer(0.5, false).timeout.connect(func():
		if is_instance_valid(m) and not m.has_meta("serbest") and not m.has_meta("mola") and i < _man_handles.size():
			Stage.grip_hold(m, _man_handles[i], [Vector3(0.13, 0, 0), Vector3(-0.13, 0, 0)]))


## Son iki arabanın adamları geriye geçer (k 1) ya da yerlerine döner (k 0)
func arkaya(k: float, sn := 0.0) -> void:
	for i in range(ARKADAN, men.size()):
		if k > 0.0:
			Stage.grip_release(men[i])
	if sn <= 0.0:
		arka_k = k
		update_convoy(convoy_s)
	else:
		create_tween().tween_property(self, "arka_k", k, sn)
	if k <= 0.0:
		for i in range(ARKADAN, mini(men.size(), 12)):
			Stage.grip_hold(men[i], _man_handles[i], [Vector3(0.13, 0, 0), Vector3(-0.13, 0, 0)])


## Konvoy adamı olmayan biri (Urban) öndeki arabanın ipine girer: halkadan ellerine gelen kendi ipi olur (boş elle asılıyordu)
func ip_ver(kisi: Person) -> void:
	if men.has(kisi):
		return
	men.append(kisi)
	_man_ropes.append(Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.022, Color("c8b080")))
	var hd := Node3D.new()
	add_child(hd)
	_man_handles.append(hd)
	_man_rope(men.size() - 1)
	Stage.grip_hold(kisi, hd, [Vector3(0.13, 0, 0), Vector3(-0.13, 0, 0)])


func ip_al(kisi: Person) -> void:
	var i := men.find(kisi)
	if i < 12:
		return
	Stage.grip_release(kisi)
	men.remove_at(i)
	_man_ropes[i].queue_free()
	_man_ropes.remove_at(i)
	_man_handles[i].queue_free()
	_man_handles.remove_at(i)


## i. adamın ipi ve tutamağı: halka (arabada) → sarkma → iki el → kalçadan yere → yerde uç
func _man_rope(i: int) -> void:
	var m := men[i]
	var toplu := m.has_meta("serbest") or (i >= ARKADAN and i < 12 and arka_k > 0.0)
	_man_ropes[i].visible = not toplu
	if toplu:
		return
	var w := wagons[mini((i / 2) % 6, wagons.size() - 1)]
	var side := signf(m.global_position.x - w.global_position.x)
	if side == 0.0:
		side = 1.0
	var hk: Vector3 = w.get_meta("halka", Vector3(1.12, 1.12, 0.35))
	var ring := w.to_global(Vector3(side * hk.x, hk.y, hk.z))
	var fwd := Vector3(sin(m.global_rotation.y), 0, cos(m.global_rotation.y))
	var inb := Vector3(-side, 0, 0)
	var h := m.global_position + Vector3(0, 0.98, 0) + inb * 0.3 + fwd * 0.22
	var u := (ring - h).normalized()
	var p1 := h + u * 0.13
	var p2 := h - u * 0.13
	var hip := m.global_position + Vector3(0, 0.62, 0) - inb * 0.2 - fwd * 0.12
	var g0 := m.global_position - inb * 0.45 - fwd * 0.55
	g0.y = road_y(g0.x, g0.z) + 0.03
	var g1 := m.global_position - inb * 0.6 - fwd * 1.25
	g1.y = road_y(g1.x, g1.z) + 0.03
	if m.has_meta("mola"):
		# Mola: ip bırakılmış; halkadan tekerin yanına sarkar, yerde kıvrılır, ucu adamın ayağının dibinde
		var yer := func(p: Vector3) -> Vector3: return Vector3(p.x, road_y(p.x, p.z) + 0.025, p.z)
		var dip: Vector3 = yer.call(ring + Vector3(side * 0.34, 0, -0.1))
		var s1: Array = [ring, ring.lerp(dip, 0.35) + Vector3(side * 0.05, -0.18, 0), dip + Vector3(-side * 0.05, 0.16, 0.02), dip]
		s1.append(yer.call(dip + Vector3(side * 0.35, 0, 0.42)))
		s1.append(yer.call(dip + Vector3(side * 0.78, 0, 0.18)))
		s1.append(yer.call(dip + Vector3(side * 0.7, 0, -0.42)))
		s1.append(yer.call(dip + Vector3(side * 1.05, 0, -0.75)))
		_ip_ver(i, ring, _yumusat(s1, 5))
		return
	var pts: Array = Stage.sag_points(ring, p1, 0.06, 5)
	# Elden sonrası tek yumuşak kavis: kalçadan yere iner, yerde S çizerek sürünür (cetvelle kırılmış gibi köşeliydi)
	pts.append_array(_yumusat([p2, hip, (hip + g0) * 0.5 - inb * 0.1 - fwd * 0.1 + Vector3(0, -0.12, 0), g0, g0.lerp(g1, 0.5) + inb * 0.1, g1], 4))
	_ip_ver(i, ring, pts)
	if i < _man_handles.size():
		var hd := _man_handles[i]
		var x := u
		var y := Vector3.UP - x * x.dot(Vector3.UP)
		y = y.normalized() if y.length() > 0.01 else Vector3.FORWARD
		hd.global_transform = Transform3D(Basis(x, y, x.cross(y)), h)


## HIZ: ip düğümü arabanın halkasıyla yürür, noktalar halkaya göredir: adam arabayla birlikte yürürken ipin biçimi değişmez,
## Stage.rope_to ağı yeniden kurmaz (dünya koordinatındayken konvoy yürüdükçe 12 ip her karede baştan örülüyordu)
func _ip_ver(i: int, ring: Vector3, pts: Array) -> void:
	for k in pts.size():
		pts[k] = (pts[k] as Vector3) - ring
	_man_ropes[i].position = ring
	Stage.rope_to(_man_ropes[i], pts)


## Noktalardan geçen yumuşak eğri (Catmull-Rom), aralık başına n parça
static func _yumusat(p: Array, n: int) -> Array:
	var o: Array = []
	for i in p.size() - 1:
		var a: Vector3 = p[maxi(i - 1, 0)]
		var d: Vector3 = p[mini(i + 2, p.size() - 1)]
		for k in n:
			o.append((p[i] as Vector3).cubic_interpolate(p[i + 1], a, d, float(k) / n))
	o.append(p[-1])
	return o


## Konvoy köprüyü beklerken mola: adamlar ipi bırakır; kimi yere oturur, kimi arabaya yaslanıp dirsek dinlendirir, kimi yanındakiyle
## konuşur. Eskiden on iki adam da ipi gererek kıpırtısız dikiliyordu.
var _mola_n: Node3D
var _mola_say := 0
func mola(on: bool) -> void:
	_mola_say += 1
	for i in men.size():
		var m := men[i]
		if m.has_meta("serbest"):      # yerini bölüm veriyor
			continue
		if on:
			m.set_meta("mola", true)
			Stage.grip_release(m)
			m.set_activity(["sit_ground", "arms_folded", "", "sit_ground", "hands_behind", ""][(i / 2 + (i % 2) * 2) % 6])
		else:
			m.remove_meta("mola")
			m.set_activity("")
	update_convoy(convoy_s)
	if is_instance_valid(_mola_n):
		_mola_n.queue_free()
	if not on:
		# İp ayağa kalkınca ele alınır: hemen tutunca duruş kilitleniyor, molada oturanlar bütün yolu oturarak kayıyordu
		var say := _mola_say
		get_tree().create_timer(0.7, false).timeout.connect(func():
			if say != _mola_say:
				return
			for i in mini(men.size(), _man_handles.size()):
				if men[i].has_meta("serbest") or (i >= ARKADAN and arka_k > 0.0):
					continue
				Stage.grip_hold(men[i], _man_handles[i], [Vector3(0.13, 0, 0), Vector3(-0.13, 0, 0)]))
		return
	# Azık: oturanların önünde kilim, testi, kâse, ekmek sepeti
	_mola_n = Node3D.new()
	add_child(_mola_n)
	for i in men.size():
		if (i / 2 + (i % 2) * 2) % 3 != 0 or men[i].has_meta("serbest"):
			continue
		var m := men[i]
		var on_ := m.global_transform.basis.z
		var y := func(q: Vector3) -> Vector3: return Vector3(q.x, road_y(q.x, q.z), q.z)
		var yan := Vector3(on_.z, 0, -on_.x)
		Mutfak.esya(_mola_n, "esya/el/esya_testi", y.call(m.position + on_ * 0.72 + yan * 0.34), Vector3(0.21, 0.36, 0.21), i * 70.0)
		Mutfak.esya(_mola_n, "esya/el/esya_corba_kasesi", y.call(m.position + on_ * 0.66 - yan * 0.08), Vector3(0.17, 0.075, 0.17), i * 40.0)
		if i % 4 < 2:
			Mutfak.esya(_mola_n, "esya_sepet", y.call(m.position + on_ * 0.5 - yan * 0.62), Vector3(0.44, 0.36, 0.44), i * 33.0)


func _env() -> void:
	sun = Night.environment(self, 0.0)
	for c in get_children():
		if c is WorldEnvironment:
			env = c
		elif c is MultiMeshInstance3D and c.get_script() != null:      # SkyBody kendisi güneşe döner
			_night_nodes.append(c)
	make_day()


func make_day() -> void:
	for n in _night_nodes:
		(n as Node3D).visible = false
	sun.rotation_degrees = Vector3(-34, 150, 0)
	sun.light_color = Color("fff2e0")
	sun.light_energy = 1.05
	if env:
		var e := env.environment
		var sm := e.sky.sky_material as ProceduralSkyMaterial
		if sm:
			sm.sky_top_color = Color("6a94c4")
			sm.sky_horizon_color = Color("d8dee4")
			sm.ground_horizon_color = Color("8a9a7a")
		Look.refresh(env)          # pozlama, ortam ve pus ortak görünümden (LandWalls.make_day gibi)
		e.ambient_light_color = Color("c4c8cc")
	Night.mesaleler(self, false)


func make_afternoon() -> void:
	sun.rotation_degrees = Vector3(-16, 230, 0)
	sun.light_color = Color("ffd8a8")
	sun.light_energy = 0.9
	if env:
		env.environment.fog_light_color = Color("d8c8b0")


var _koy: Array = []      # uzak köyler: [çoklu ağlar, gece yanan pencereler]
var _koy_isik := false

func make_night() -> void:
	Night.mesaleler(self, true)
	if not _koy.is_empty() and not _koy_isik:      # bir kez kurulur; gündüz make_day gizler
		_koy_isik = true
		var pi: Node3D = Kit.pencere_isigi(self, _koy[1])
		if pi != null:
			_night_nodes.append(pi)
	for n in _night_nodes:
		(n as Node3D).visible = true
	sun.rotation_degrees = Vector3(-38, -150, 0)
	sun.light_color = Color("9fb4ff")
	sun.light_energy = 0.4
	if env:
		var e := env.environment
		var sm := e.sky.sky_material as ProceduralSkyMaterial
		if sm:
			sm.sky_top_color = Color("0a1020")
			sm.sky_horizon_color = Color("1a2238")
			sm.ground_horizon_color = Color("10141c")
		e.ambient_light_color = Color("3a4460")
		e.ambient_light_energy = 0.45
		e.fog_light_color = Color("1a2240")
		e.fog_density = 0.006


# ---------------------------------------------------------------- zemin

func _col(x: float, z: float, y: float, steep: float) -> Color:
	var c := Color("6a7a44").lerp(Color("8a7a58"), clampf(0.5 + 0.5 * sin(x * 0.07 + z * 0.05), 0.0, 1.0) * 0.6)
	# İlk bahar: yer yer yeşil
	c = c.lerp(Color("5a8a3a"), clampf(0.5 + 0.5 * sin(x * 0.031 - z * 0.044 + 1.1) - 0.45, 0.0, 0.5))
	# Yol kenarı dalgalı ve çiğnenmiş otla karışarak biter (iki yanı cetvelle çekilmiş gibiydi)
	var yk := signf(x) * 1.7
	var yw := 3.3 + 0.62 * sin(z * 0.23 + yk) + 0.4 * sin(z * 0.61 + yk * 2.3) + 0.25 * sin(z * 1.37 + yk)
	var yt := 1.0 - smoothstep(yw - 0.8, yw + 1.1, absf(x))
	if yt > 0.0:
		var yc := C_ROAD.darkened(0.06 * (0.5 + 0.5 * sin(z * 0.9)))
		if absf(absf(x) - 1.3) < 0.25:
			yc = yc.darkened(0.18)     # teker izleri
		yc = yc.lerp(Color("77704a"), 0.45 * (1.0 - smoothstep(0.2, 0.9, absf(x))) * smoothstep(-0.1, 0.6, sin(z * 0.19 + 0.8)))      # tekerlerin arasında yer yer ot
		c = c.lerp(Color("7c6a46"), minf(1.0, yt * 1.6)).lerp(yc, yt)
	if absf(z - dere_z(x)) - kiyi_gir(x, z) < 9.6 + inis(x) * 0.8 + 0.5 * sin(x * 0.7 + z * 0.4):
		c = Color("6a5638").lerp(Color("7a6a44"), clampf(0.5 + 0.5 * sin(x * 0.4), 0.0, 1.0) * 0.4)
		return c.darkened(clampf(steep * 0.2, 0.0, 0.12))
	var cu := Vector2(x, z - MUD_Z)
	c = c.lerp(Color("4a3a28"), 1.0 - smoothstep(7.6, 10.2, cu.length() + 0.9 * sin(cu.angle() * 5.0) + 0.5 * sin(cu.angle() * 9.0 + 1.0)))
	return c.darkened(clampf(steep * 0.5, 0.0, 0.25))


func _ground() -> void:
	var hf := func(x: float, z: float) -> float:
		return ground_y(x, z)
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		return _col(x, z, y, steep)
	# ZEMİN: yöre paleti, dere kıyısı (su_z: yokuş da suyun yüksekliğinden geçer; orada yamaç boyu köpüklü bir şerit çiziliyordu)
	load("res://scripts/level/zemin.gd").yore("trakya", self, {"su_y": WATER_Y, "su_z": Vector2(-1000000.0, 50.0), "cakil_carpan": 0.3, "yol_camur": 0.7,
		"yamac": 1.0, "ciceksiz": 1.0, "c_ot": Color("5f6a38"), "c_ot2": Color("4b5a2c"), "kuruluk": 0.46})      # Mart başı: ağaçlar çıplak, çayır henüz çiçeksiz; geçen yılın kuru otu arasından yeni ot
	var near := LowPoly.terrain(-40.0, 40.0, -80.0, 180.0, 80, 260, hf, cf, 1.0)      # köşe normali yumuşak: dik kıyı testere dişi gibi üçgenleniyordu
	# G30d (DÜZELTME 22): yakın arazinin yer örtüsü (zemin.gd ZeminOrtu; turuncu "odun yığını" = `m_dal` türü
	# `ortu_dal_yigini`) konvoy şeridine (|x| < 1,6: öküzler, oklar, arabalar) ve konak kazık sırasına konmaz (öküz yığının
	# içinde duruyordu). Süzgeç örtünün rastgele çekimlerinden sonra uygulanır; atlanan örnekten sonraki örnekler kayar
	# (yerel tohum; yalnız görsel)
	var ortu := near.get_node_or_null("ZeminOrtu")
	if ortu != null:
		(ortu.get("ayar") as Dictionary)["cicek"] = 0.0
		(ortu.get("ayar") as Dictionary)["yok"] = ["m_papatya", "m_gelincik", "m_devedikeni", "m_cali"]      # çiçek mevsimi değil; çalıyı bahar_koru diker (hazır çalı köşeli yeşil topaktı)
		# Saz ve süsen yalnız derenin kıyısında (yokuşun altı su düzeyinden alçak diye bütün yamaçta bitiyordu)
		(ortu.get("ayar") as Dictionary)["saz"] = func(x: float, z: float) -> bool: return absf(z - dere_z(x)) - kiyi_gir(x, z) < 12.5
		(ortu.get("ayar") as Dictionary)["tut"] = func(x: float, z: float) -> bool:
			if absf(x) < 1.6:
				return false
			return not (x > -16.5 and x < 0.5 and z > STAKES_Z - 1.0 and z < STAKES_Z + 4.5)
	add_child(near)
	near.set_meta("solid_terrain", true)    # aynı ızgaradan yükseklik gövdesi var (ikinci üçgen gövde gerekmez)
	_height_body(-40.0, 40.0, -80.0, 180.0, 1.0)
	# Yan araziler üç parça: derenin geçtiği şerit yakın arazi gibi 1 m aralıklı (10 m'lik ızgara yatağı daraltıyor, x ±40'ta
	# iki arazinin arasından gök görünüyordu)
	# (genişleyen vadi yamacı ±42 m: kaba parça vadinin ortasından başlayınca tepede dikey bir gölge basamağı görünüyordu)
	for r: Array in [[-500.0, -40.0, -400.0, -66.0, 46, 34], [-500.0, -40.0, -66.0, 30.0, 46, 96], [-500.0, -40.0, 30.0, 600.0, 46, 57],
			[40.0, 500.0, -400.0, -30.0, 46, 37], [40.0, 500.0, -30.0, 66.0, 46, 96], [40.0, 500.0, 66.0, 600.0, 46, 54],
			[-40.0, 40.0, 180.0, 600.0, 40, 42], [-40.0, 40.0, -400.0, -80.0, 40, 32]]:      # 2 m sütun: yol uzakta da yol eninde
		var far := LowPoly.terrain(r[0], r[1], r[2], r[3], r[4], r[5], hf, cf, 1.0)
		add_child(far)
		LowPoly.solid(far)
	# (Yatakta x ±39,5'te duran iki görünmez duvar kalktı: dere her yerde akıntıya kaptırır, derede())


func _height_body(x0: float, x1: float, z0: float, z1: float, step: float) -> void:
	var nx := int(round((x1 - x0) / step)) + 1
	var nz := int(round((z1 - z0) / step)) + 1
	var data := PackedFloat32Array()
	data.resize(nx * nz)
	for j in nz:
		for i in nx:
			data[j * nx + i] = ground_y(x0 + i * step, z0 + j * step) / step
	var hm := HeightMapShape3D.new()
	hm.map_width = nx
	hm.map_depth = nz
	hm.map_data = data
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3.ONE * step
	body.position = Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	body.set_meta("adim", "soft")      # toprak yol
	body.add_child(cs)
	add_child(body)


# ---------------------------------------------------------------- dere ve köprü

func _stream() -> void:
	# Taşkın deresi: bulanık, akan su (kırışıklık ve köpük çizgileri akıntıyla +x yönünde kayar). Eskiden opak kahverengi
	# düzlem ve üstünde beyaz köpük kutularıydı: uzaktan çamurlu bir yol ve şerit çizgisi gibi görünüyordu.
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900.0, 84.0)      # kıvrılan, genişleyen yatağı kıyıya kadar doldurur; köprüde fazlası toprağın altında
	pm.subdivide_width = 300
	pm.subdivide_depth = 36
	w.mesh = pm
	w.position = Vector3(0, WATER_Y, 0)
	w.name = "Stream"
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	sh.set_shader_parameter("shallow_color", Color(0.42, 0.40, 0.29))
	sh.set_shader_parameter("deep_color", Color(0.30, 0.31, 0.24))
	sh.set_shader_parameter("foam_color", Color(0.86, 0.84, 0.76))
	sh.set_shader_parameter("under_color", Color(0.25, 0.24, 0.17))
	sh.set_shader_parameter("sky_tint", Color(0.66, 0.74, 0.78))
	sh.set_shader_parameter("fresnel_strength", 0.35)
	sh.set_shader_parameter("wave_height", 0.06)
	sh.set_shader_parameter("calm_inner", 0.0)
	sh.set_shader_parameter("calm_outer", 1.0)
	sh.set_shader_parameter("shore_z", -999.0)      # düz köpük çizgisi kıvrılan derede suyun ortasından geçerdi; kıyı köpüğü _details'te
	sh.set_shader_parameter("foam_width", 0.6)
	sh.set_shader_parameter("ripple", 0.22)
	sh.set_shader_parameter("glint", 0.6)
	sh.set_shader_parameter("flow", Vector2(2.6, 0.0))
	sh.set_shader_parameter("streaks", 0.55)
	w.material_override = sh
	add_child(w)
	preload("res://scripts/ses/su_sesi.gd").koy(self, Vector3(0, WATER_Y, 0), "dere", -9.0,
		func(k: Vector3) -> Vector3: return Vector3(k.x, WATER_Y, clampf(k.z, dere_z(k.x) - 4.0, dere_z(k.x) + 4.0)))      # taşkın sessiz akıyordu
	# Kıyıdaki sazlar ve kıyı bandı: _details (tek çoklu ağlar)


func _bridge() -> void:
	# Sehpalar: iki ayak suya iner, üstte başlık kirişi (uçlarında sırıkçılar durur); köpük halkası
	for tz: float in TRESTLES:
		var t := Node3D.new()
		add_child(t)
		t.position = Vector3(0, 0, tz)
		var ay: Array = []
		for sx: float in [-1.6, 1.6]:
			ay.append([Vector3(sx * 1.05, BED_Y - 0.25, 0), Vector3(sx, BEAM_Y - 0.13, 0), 0.155])
			Kit.kopuk(t, Vector3(sx * 1.03 + 0.42, WATER_Y + 0.06, 0), Vector2(2.4, 1.3))      # kazığın akıntı ardındaki köpüğü (beyaz tabaktı)
		var bk := Props.solid(t, Vector3(4.2, 0.22, 0.3), Vector3(0, BEAM_Y - 0.28, 0), C_WOOD)
		(bk.get_child(0) as Node3D).visible = false
		bk.set_meta("ground", true)      # görünen kirişle aynı yükseklik: üstünde duran kişi buraya basar (Unclip.standable)
		# Yuvarlak kazıklar, iki yanından makas gibi bağlayan çapraz sırıklar (düz çıta kutulardı)
		for s: float in [-1.0, 1.0]:
			ay.append([Vector3(-1.72 * s, WATER_Y + 0.08, 0.19 * s), Vector3(1.66 * s, BEAM_Y - 0.5, 0.19 * s), 0.055])
		Mutfak.direkler(t, ay, C_WOOD.lightened(0.02), 350 + int(tz * 2.0))
		Mutfak.kalaslar(t, [[Vector3(4.24, 0.22, 0.3), Vector3(0, BEAM_Y - 0.28, 0), C_WOOD.lightened(0.04), Vector3(0, tz * 0.25, 0)]])
		trestle_nodes.append(t)
	# İki kiriş (yürünür); görünen: sehpaların üstünde birbirine eklenmiş üçer kalın kiriş
	var ki: Array = []
	for bx: float in [-BEAM_X, BEAM_X]:
		var b := Props.solid(self, Vector3(0.35, 0.24, BEAM_Z * 2.0), Vector3(bx, BEAM_Y - 0.12, 0), C_WOOD.lightened(0.05))
		b.set_meta("no_climb", true)
		(b.get_child(0) as Node3D).visible = false
		b.set_meta("ground", true)
		var yon := signf(bx)
		for e: Array in [[-BEAM_Z, -1.6, 0.05], [-1.6, 4.8, 0.11], [4.8, BEAM_Z, 0.0]]:
			var boy: float = e[1] - e[0]
			ki.append([Vector3(0.345, 0.24, boy - 0.02), Vector3(bx, BEAM_Y - 0.12, yon * (float(e[0]) + boy * 0.5)), C_WOOD.lightened(float(e[2]))])
	# Dülgerlerin iskele tahtası: kirişlerin arasında, sehpa başlıklarına oturur, boydan boya (oyuncu kalası bunun
	# üstünden taşır; kalın: üstüne konan kalas oyuncuyu aşağı itemesin)
	var cw := Props.solid(self, Vector3(0.8, 0.2, BEAM_Z * 2.0), Vector3(0, BEAM_Y - 0.1, 0), C_WOOD.lightened(0.16))
	cw.set_meta("no_climb", true)
	(cw.get_child(0) as Node3D).visible = false
	cw.set_meta("ground", true)
	# üç sıra tahta, ekleri şaşırtmalı; altından çakılı kuşaklar
	for k in 3:
		var z0 := -BEAM_Z
		var z1 := -BEAM_Z + [4.1, 5.8, 2.9][k] as float
		var j := 0
		while z0 < BEAM_Z - 0.05:
			z1 = minf(z1, BEAM_Z)
			ki.append([Vector3(0.262, 0.1, z1 - z0 - 0.015), Vector3((k - 1) * 0.268, BEAM_Y - 0.051 - 0.004 * ((k + j) % 2), (z0 + z1) * 0.5),
					C_WOOD.lightened(0.12 + 0.05 * ((k * 2 + j) % 3)), Vector3(0, 0, 0.7 * ((k + j) % 3 - 1))])
			z0 = z1
			z1 += 5.75
			j += 1
	for k in 9:
		ki.append([Vector3(0.84, 0.07, 0.14), Vector3(0, BEAM_Y - 0.14, -BEAM_Z + 1.0 + k * 1.95), C_WOOD.darkened(0.2)])
	Mutfak.kalaslar(self, ki)
	# Kıyı ayakları: taş, üstü döşemeyle bir hizada (kıyıdan köprüye basamaksız çıkılır; konvoy da bu yükseklikte yürür)
	for sz: float in [-1.0, 1.0]:
		_kiyi_ayagi(sz)
	# Kalaslar: yakın kıyıda, yolun solunda yığılı (oyuncu taşır); her yuvada bağ direği
	var bd: Array = []
	for i in PLANKS.size():
		var pz: float = PLANKS[i]
		lash_posts.append(Vector3(LASH_X, BEAM_Y + 0.35, pz))
		bd.append([Vector3(LASH_X, BEAM_Y - 0.24, pz), Vector3(LASH_X, BEAM_Y + 0.43, pz), 0.066])
		var p := Node3D.new()
		add_child(p)
		p.position = PILE + Vector3(0.04 * (i % 2), 0.17 + i * 0.105, -0.05 * i)
		p.rotation.y = deg_to_rad(1.5 * ((i * 7) % 5 - 2))
		# döşeme takımı: yan yana sekiz tahta, altında kirişlerin arasına giren iki kuşak (tek düz levhaydı)
		var dt: Array = []
		var en := (PLANK_LEN - 0.08) / 8.0
		for k in 8:
			var kay := 0.035 * float((k * 5 + i * 3) % 4 - 1)
			dt.append([Vector3(2.88 - absf(kay), 0.07, en - 0.012), Vector3(kay * 0.5, 0.015, -(PLANK_LEN - 0.08) * 0.5 + en * (k + 0.5)),
					C_WOOD.lightened(0.08 + 0.035 * float((k * 3 + i) % 5))])
		for sx: float in [-0.56, 0.56]:
			dt.append([Vector3(0.13, 0.034, PLANK_LEN - 0.3), Vector3(sx, -0.034, 0), C_WOOD.darkened(0.15)])
		# Oyuncunun omuzladığı tahta ("Tek") ile iki dülgerin getirdiği ötekiler ("Kalan") ayrı ağ: koca takım tek elde yok
		# olup omuzda bir tahtaya, yuvada yine sekiz tahtaya dönüşüyordu
		var tek := Node3D.new()
		tek.name = "Tek"
		p.add_child(tek)
		Mutfak.kalaslar(tek, [dt[3]])
		dt.remove_at(3)
		var kalan := Node3D.new()
		kalan.name = "Kalan"
		p.add_child(kalan)
		Mutfak.kalaslar(kalan, dt)
		planks.append(p)
	# bağ direklerini taşıyan boyuna sırık: sehpa başlıklarına oturur (direkler suyun üstünde boşlukta duruyordu)
	for e: Array in [[-BEAM_Z - 0.1, -1.45], [-1.75, 4.95], [4.65, BEAM_Z + 0.1]]:
		bd.append([Vector3(LASH_X, BEAM_Y - 0.105, e[0]), Vector3(LASH_X, BEAM_Y - 0.105, e[1]), 0.062])
	Mutfak.direkler(self, bd, C_WOOD.darkened(0.05), 356)
	# Yığının altında iki takoz; yığın katı (içinden geçilmez), kalas aldıkça alçalır
	var tk: Array = []
	for sz: float in [-0.8, 0.8]:
		tk.append([PILE + Vector3(-1.5, 0.06, sz), PILE + Vector3(1.5, 0.06, sz + 0.04), 0.06])
	Mutfak.direkler(self, tk, C_WOOD.darkened(0.2), 357)
	_pile_body = StaticBody3D.new()
	_pile_body.set_meta("esya", 0)      # kalaslar ayrı düğümde: yürüyen kişi yığının çevresinden dolaşsın (Stage._dolas)
	var pcs := CollisionShape3D.new()
	pcs.shape = BoxShape3D.new()
	_pile_body.add_child(pcs)
	add_child(_pile_body)
	update_pile()


var _pile_body: StaticBody3D


## Kıyı ayağı: harçsız örülmüş kırma taş, üstünde enine meşe hatıllar, yola inen toprak rampa. Eskiden düz gri bir levhaydı
## (oyuncunun ilk gördüğü şey). Çarpışma aynı kutu; rampa 22 cm'lik basamağı da kaldırır.
func _kiyi_ayagi(sz: float) -> void:
	var ust := BEAM_Y + 0.1
	var zc := sz * (BEAM_Z + 0.65)
	var govde := Props.solid(self, Vector3(4.0, 1.4, 1.5), Vector3(0, ust - 0.7, zc), Color("5e584e"))
	(govde.get_child(0) as Node3D).visible = false
	govde.set_meta("ground", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3530 + int(sz)
	# taş örgü: suya bakan yüz ve iki yan; sıralar şaşırtmalı, taşlar hafif girintili çıkıntılı
	var tas: Array = []
	for r in 4:
		var y := ust - 0.12 - (r + 1) * 0.36
		var x := -2.0 - (0.22 if r % 2 == 0 else 0.0)
		while x < 1.98:
			var w := rng.randf_range(0.42, 0.72)
			w = minf(w, 2.06 - x)
			if w > 0.16:
				tas.append([Vector3(x + w * 0.5, y, sz * (BEAM_Z + 0.08 + rng.randf_range(-0.03, 0.03))), Vector3(w - 0.015, 0.35, 0.44), rng.randf_range(-2.5, 2.5),
						(Moloz.TAS_RENK[rng.randi() % 5] as Color).darkened(rng.randf_range(0.0, 0.2) + (0.25 if y < WATER_Y + 0.4 else 0.0))])
			x += w
		for sx: float in [-1.0, 1.0]:
			var z := 0.34
			while z < 1.5:
				var d := rng.randf_range(0.36, 0.6)
				tas.append([Vector3(sx * (1.84 + rng.randf_range(-0.03, 0.03)), y, sz * (BEAM_Z - 0.1 + z + d * 0.5)), Vector3(0.44, 0.35, d - 0.015), rng.randf_range(-3.0, 3.0),
						(Moloz.TAS_RENK[rng.randi() % 5] as Color).darkened(rng.randf_range(0.05, 0.25))])
				z += d
	Kit.yontma(self, tas, false, "Tas_Ayak")
	# döşeme: enine meşe hatıllar (kalasların başladığı yer), aralarında toprak
	var hat: Array = []
	for i in 6:
		hat.append([Vector3(4.02 + rng.randf_range(-0.06, 0.1), 0.12, 0.235), Vector3(rng.randf_range(-0.04, 0.04), ust - 0.055 + rng.randf_range(-0.004, 0.004), sz * (BEAM_Z + 0.03 + i * 0.25)),
				Color("8a6440").darkened(rng.randf_range(0.0, 0.26)), Vector3(0, rng.randf_range(-0.7, 0.7), 0)])
	Mutfak.kalaslar(self, hat)
	# rampa: yoldan hatıllara çıkan sıkışmış toprak (görünen + çarpışma)
	var z0 := sz * (BEAM_Z + 1.36)
	var z1 := sz * (BEAM_Z + 1.36 + RAMPA)
	var a := Vector3(0, ust, z0)
	var b := Vector3(0, ground_y(0, z1) - 0.02, z1)
	var rb := Props.ramp(self, a, b, 4.2, C_ROAD)
	(rb.get_child(0) as Node3D).visible = false
	rb.set_meta("ground", true)
	rb.set_meta("no_climb", true)
	var y_al := func(xl: float, z: float) -> float:
		var u := clampf((absf(z) - absf(z0)) / RAMPA, 0.0, 1.0)
		var yan := smoothstep(2.0, 2.75, absf(xl))
		return lerpf(lerpf(ust - 0.035, ground_y(xl, z) - 0.02, u), ground_y(xl, z) - 0.06, yan)
	Moloz.tumsek(self, 0.0, minf(z0, z1), maxf(z0, z1), 2.1, 0.0, y_al, func(z: float) -> float: return ground_y(0, z), C_ROAD.lightened(0.04), "Toprak_Rampa", false)


## Yığında kalan kalaslar (yuvaya oturmamış, taşınmayan)
func pile_nodes() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p in planks:
		if p.visible and p.get_meta("slot", -1) < 0 and not p.has_meta("alindi"):
			out.append(p)
	return out


## Yığının çarpışma kutusu kalan kalasların boyuna göre (boşsa kalkar)
func update_pile() -> void:
	var n := pile_nodes().size()
	if _pile_body == null:
		return
	var h := 0.12 + n * 0.105
	_pile_body.position = PILE + Vector3(0, h * 0.5, -0.1)
	(_pile_body.get_child(0) as CollisionShape3D).shape.size = Vector3(3.0, h, PLANK_LEN + 0.2)
	_pile_body.process_mode = Node.PROCESS_MODE_INHERIT if n > 0 else Node.PROCESS_MODE_DISABLED
	(_pile_body.get_child(0) as CollisionShape3D).disabled = n == 0


## Yığının en üstündeki kalas (alınacak olan)
func pile_top() -> Node3D:
	var best: Node3D = null
	for p in pile_nodes():
		if best == null or p.position.y > best.position.y:
			best = p
	return best


## Kalas yuvasına oturur: katı olur. node verilirse o kalas bu yuvaya geçer (planks dizisinde yer değiştirir)
func set_plank(i: int, node: Node3D = null, solid := true) -> void:
	if node != null and planks[i] != node:
		var j := planks.find(node)
		if j >= 0:
			planks[j] = planks[i]
		planks[i] = node
	var p := planks[i]
	p.visible = true
	p.remove_meta("alindi")
	(p.get_node("Tek") as Node3D).visible = true
	p.set_meta("slot", i)
	p.position = Vector3(0, BEAM_Y + 0.05, PLANKS[i])
	p.rotation = Vector3.ZERO
	update_pile()
	if p.has_meta("body") or not solid:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.9, 0.1, PLANK_LEN - 0.08)
	cs.shape = bs
	body.add_child(cs)
	# G30: gövde kalasın görünen ağının çocuğu (Unclip.standable: görünen yüzey). Kardeşken basılamaz sayılıyordu: öküzler
	# (AyakHayvan) kalasın 10 cm içine, alttaki kirişe/iskele tahtasına iniyordu
	var gorunen: Node = null
	for c in p.find_children("*", "GeometryInstance3D", true, false):
		gorunen = c
		break
	(gorunen if gorunen else p).add_child(body)
	p.set_meta("body", body)


## Bağ: direğe sarım halkaları (n: 1 ya da 2), gevşekse sarkık
func lash_rings(i: int, n: int, loose: bool) -> void:
	var pid := "Lash%d" % i
	var old := get_node_or_null(pid)
	if old:
		old.name = pid + "_old"
		old.queue_free()
	var g := Node3D.new()
	g.name = pid
	add_child(g)
	var lp := lash_posts[i]
	for k in n:
		var r := Props.ring(g, 0.07, 0.11, lp + Vector3(0, -0.12 + k * 0.1 - (0.08 if loose else 0.0), 0), Color("c8b080"),
			Vector3(0 if not loose else 20, 0, 0))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Direkten kalasın kenarına inen ip (sıkıysa gergin, gevşekse sarkık)
	var rope := Props.cyl(g, 0.018, 0.34, lp + Vector3(0.12, -0.24 - (0.05 if loose else 0.0), 0), Color("c8b080"), Vector3(0, 0, 50 if not loose else 25), 5)
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mud() -> void:
	# Su birikintileri ve çalı demeti yığını
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3524
	for k in 9:
		var p := Vector3(-2.6 + (k % 5) * 1.3 + rng.randf_range(-0.3, 0.3), 0, MUD_Z - 4.0 + (k % 3) * 3.4 + rng.randf_range(-0.6, 0.6))
		var ek := SurfaceTool.new()
		ek.begin(Mesh.PRIMITIVE_TRIANGLES)
		Nature._soft_blob(ek, rng, Vector2.ZERO, rng.randf_range(0.5, 1.15), 18, 0.92)
		# zemine uyar: her birikinti kendi yerinin eğimine yatırılır
		var gy := func(x: float, z: float) -> Vector3: return Vector3(x, ground_y(x, z) + 0.022, z)
		var a: Vector3 = gy.call(p.x, p.z)
		var ex: Vector3 = (gy.call(p.x + 0.8, p.z) - a).normalized()
		var ez: Vector3 = (gy.call(p.x, p.z + 0.8) - a).normalized()
		# −ex: lekenin üçgenleri alta bakıyor, birikintiler yukarıdan hiç görünmüyordu
		Nature._append_soft(st, ek.commit(), Transform3D(Basis(-ex, ez.cross(ex).normalized(), ez), a))
	var su := MeshInstance3D.new()
	su.name = "Birikinti"
	su.mesh = st.commit()
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.albedo_color = Color(0.17, 0.14, 0.105, 0.9)      # çamurlu su: koyu, göğü yansıtır (gri-mavi düz disklerdi)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.08
	sm.metallic_specular = 0.65
	su.material_override = sm
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	su.set_meta("no_walk", true)
	su.set_meta("no_bake", true)
	add_child(su)
	for k in 6:
		# Her demet kendi yerinin zeminine oturur ve eğimine yatar (yığın çukura inen yerde yarım metre havada duruyordu)
		var bx := BUNDLES.x + (k % 3) * 0.7 - 0.7 + (0.18 if k > 2 else 0.0)
		var y0 := ground_y(bx, BUNDLES.z - 0.75)
		var y1 := ground_y(bx, BUNDLES.z + 0.75)
		var b := Props.cyl(self, 0.32, 1.6, Vector3(bx, (y0 + y1) * 0.5 + 0.24 + (k / 3) * 0.47, BUNDLES.z), Color("7a6a3a"), Vector3(90, 0, 0), 7)
		var kat := Props.make_solid(b, 0.9)      # yığının içinden yürünmesin; alınınca kalkar
		var d := Node3D.new()      # elde taşınanla aynı çalı demeti modeli (düz silindirdi)
		add_child(d)
		d.position = b.position
		d.rotation.x = -atan2(y1 - y0, 1.5)
		remove_child(b)
		d.add_child(b)
		b.position = Vector3.ZERO
		EsyaModel.k38_el(d, "cali_demeti", Transform3D(Basis(Vector3.UP, 0.12 * ((k * 5) % 3 - 1)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.05, 1.2, 1.05)), Vector3.ZERO))
		d.name = "Bundle%d" % k
		d.set_meta("body", kat)


func bundle_node(k: int) -> Node3D:
	return get_node_or_null("Bundle%d" % k)


func _slope() -> void:
	# Fren kazıkları: kalın meşe direk, halat sarılı
	for pp: Vector3 in [POST1, POST2, POST3]:
		var y := ground_y(pp.x, pp.z)
		Props.cyl(self, 0.24, 1.6, Vector3(pp.x, y + 0.7, pp.z), Color("4a3424"), Vector3.ZERO, 10)
		# Kazığa iki buçuk tur sarılı ip (volta): fren ipi buradan arabaya ve oyuncunun eline gider (eskiden üç düz halka)
		var wrap := MeshInstance3D.new()
		wrap.set_meta("no_walk", true)
		wrap.mesh = tube_mesh(wrap_points(Vector3(pp.x, y, pp.z), 0.258, 0.95, 1.25, 2.5), 0.017, Color("c8b080"))
		wrap.material_override = tube_material()
		add_child(wrap)
		# Kazığın dibinde ipin sürtünmesiyle kazınmış toprak
		Props.cyl(self, 0.42, 0.06, Vector3(pp.x, y + 0.01, pp.z), Color("4a3a28"), Vector3.ZERO, 9)
	# Yol kenarında taşlar: _details


func _camp() -> void:
	var c := CAMP
	# Üçüncü ateş öküz sırasının 4 m gerisinde (sıranın önündeydi: sekizinci öküzün başı alevin üstündeydi)
	# (ilk ateş −7'deydi: odun yığını yandaki çadırın içinde kalıyordu)
	for fp: Vector3 in [c + Vector3(-5.5, 0, -4.0), c + Vector3(6.0, 0, 4.0), c + Vector3(-7.0, 0, 19.0)]:
		var p := Vector3(fp.x, ground_y(fp.x, fp.z), fp.z)
		var fire := Node3D.new()
		add_child(fire)
		fire.position = p
		fires.append(fire)
	for k in 6:
		var tp := c + Vector3(-16.0 + (k % 3) * 6.0, 0, -2.0 + (k / 3) * 9.0)
		if k % 3 == 2:
			tp.x = 14.0
		tents.append(Night.tent(self, Vector3(tp.x, ground_y(tp.x, tp.z), tp.z), 1.8, Color("d8cbb0"), Color("6a2a22")))
	# Öküz kazıkları sırası
	var okz: Array = []
	for k in 10:
		var sp := Vector3(-14.0 + k * 1.6, 0, STAKES_Z)
		sp.y = ground_y(sp.x, sp.z)
		okz.append([sp + Vector3(0, -0.1, 0), sp + Vector3(0.03 * (k % 3 - 1), 0.82, 0), 0.05])
	Mutfak.direkler(self, okz, C_WOOD, 358)
	# Gündüz: sönmüş ocaklar, oturma kütükleri, odun ve kaplar. Kafileden önce gelen boş bir çayırda altı çadır görüyordu;
	# akşam light_camp bunların yerine yanan ateşleri ve oturanları kurar
	_konak_gunduz = Node3D.new()
	_konak_gunduz.name = "KonakGunduz"
	add_child(_konak_gunduz)
	for i in fires.size():
		var oc := Node3D.new()
		oc.position = fires[i].position
		_konak_gunduz.add_child(oc)
		Mutfak.yer_ocagi(oc, 0.5, 361 + i, false)
		Mutfak.ates_basi(_konak_gunduz, fires[i].position, -PI * 0.5, 351 + i, 0, func(x: float, z: float) -> float: return ground_y(x, z))
	# Koru
	var koru := func(r: RandomNumberGenerator) -> Vector3:
		var a := r.randf() * TAU
		var u := sqrt(r.randf_range(0.03, 1.0)) * 14.0
		return GROVE + Vector3(sin(a) * u, 0, cos(a) * u)
	Kit.bahar_koru(self, 26, koru, [], func(x: float, z: float) -> float: return ground_y(x, z), [0.72, 0.0, 0.28], 3503)


var _konak_gunduz: Node3D
var _konak_t := 0.0


## Açık dünyada saat yürüyorsa (acikdunya/gun_akisi.gd) kafile dibe inmişken gece olunca konak bölüm söylemeden de dolar
func _konak_bak(delta: float) -> void:
	_konak_t -= delta
	if _konak_t > 0.0 or not camp_oxen.is_empty() or convoy_s < SLOPE_Z1:
		return
	_konak_t = 1.0
	# kurulu değilse yüklenmez: açık dünya betiklerini oyun sürerken derlemek 0,2 sn takılmaydı (hayat_yakin.gd _saat_oku ile aynı kural)
	var ak = load("res://scripts/acikdunya/gun_akisi.gd").ornek if ResourceLoader.has_cached("res://scripts/acikdunya/gun_akisi.gd") else null
	if is_instance_valid(ak) and (ak as Node).is_node_ready() and float(ak.y) < -4.0:
		light_camp()


## Gece: ateşler yanar, öküzler kazıklarda
func light_camp() -> void:
	if not camp_oxen.is_empty():
		return
	if is_instance_valid(_konak_gunduz):
		_konak_gunduz.queue_free()
	for f: Node3D in fires:
		Night.campfire(self, f.position, 1.0)
	# Ateş başları: kütük, kilim, odun, testi ve oturan konvoy adamları (üç ateş ıssız yanıyordu); açık yön öküzlere
	for i in fires.size():
		Mutfak.ates_basi(self, (fires[i] as Node3D).position, -PI * 0.5, 351 + i, 3 if i > 0 else 2, func(x: float, z: float) -> float: return ground_y(x, z))
	var coats := [Color("8a5a36"), Color("6a4a2a"), Color("c8a878"), Color("4a3a2a"), Color("9a6a40"), Color("b89870")]
	for k in 8:
		var o := Ox.new(coats[k % coats.size()])
		add_child(o)
		var sp := Vector3(-14.0 + k * 1.6 + (0.8 if k > 3 else 0.0), 0, STAKES_Z + 1.6)
		o.position = Vector3(sp.x, ground_y(sp.x, sp.z), sp.z)
		o.rotation.y = PI
		camp_oxen.append(o)
	# Meşaleler topun iki yanında, ikisi ağzın, ikisi kuyruğun hizasında ("meşale ışığında top" deniyordu, top karanlıktaydı:
	# ışıklı olanlar 7 m ötede, öndeki boş arabanın yanındaydı). Ağız ile konak arasında direk yok
	var tz := gun.position.z if gun != null and convoy_s > SLOPE_Z1 else CAMP.z - 18.0
	for k in 4:
		var mp := Vector3([-4.3, -4.5, 4.3, 4.5][k], 0, tz + [2.2, -3.6][k % 2])
		var isik := Night.torch(self, Vector3(mp.x, ground_y(mp.x, mp.z), mp.z), 2.2, k % 2 == 0)
		if isik:
			isik.omni_range = 11.0
			isik.light_energy = 2.6
			isik.set_meta("base", isik.light_energy)


func _horizon() -> void:
	Kit.sirtlar(self, Vector3(0, 0, 80), 430.0, 760.0, -45.0, Vector2(20.0, 74.0), 3504)
	# Uzak köyler (yamaçlarda)
	var xs: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3505
	# Dört beş mezra: öbek öbek kerpiç ev, iki katlı konak, saz çatılı ahır (yamaca serpilmiş iki metrelik beyaz küplerdi)
	# (dereye yakın ikisi yatağın genişleyen kıyısının gerisinde)
	for m: Vector3 in [Vector3(92, 0, -68), Vector3(-104, 0, 66), Vector3(118, 0, 100), Vector3(-88, 0, 128), Vector3(104, 0, 186), Vector3(-126, 0, 205)]:
		var kac := rng.randi_range(6, 9)
		for i in kac:
			var a := TAU * i / kac + rng.randf_range(-0.35, 0.35)
			var p := m + Vector3(cos(a) * rng.randf_range(9.0, 24.0), 0, sin(a) * rng.randf_range(9.0, 26.0))
			for dn in 24:      # evler iç içe girmesin: en yakın komşuya 10 m
				var bos := true
				for q: Array in xs:
					if Vector2((q[0] as Vector3).x - p.x, (q[0] as Vector3).z - p.z).length() < 10.0:
						bos = false
						break
				if bos:
					break
				a += 0.42
				p = m + Vector3(cos(a), 0, sin(a)) * (12.0 + dn * 0.8)
			p.y = ground_y(p.x, p.z) + 0.1
			# Ön yüz köyün ortasına ya da yamaçtan aşağı (yola) bakar
			var yon := (Vector3(m.x, 0, m.z) - Vector3(p.x, 0, p.z)) if i % 3 == 0 else Vector3(-signf(p.x), 0, rng.randf_range(-0.5, 0.5))
			xs.append([p, atan2(yon.x, yon.z), 2 if i % 4 == 3 else (1 if rng.randf() < 0.3 else 0)])
	_koy = Kit.koy(self, xs, 3505)
	# Mart: yaz yeşili çınar ve servi yerine yapraksız meşe koruları, köylerin çevresinde çiçekte erik ve badem, çalı
	var dere := [Rect2(-12.0, -60.0, 24.0, 260.0), Rect2(-40.0, -12.0, 80.0, 24.0),
			Rect2(-70.0, -24.0, 140.0, 48.0), Rect2(-400.0, -62.0, 330.0, 90.0), Rect2(70.0, -28.0, 330.0, 90.0)]      # derenin yatağı
	for q: Array in xs:      # ağaç evin içinden çıkmasın
		dere.append(Rect2((q[0] as Vector3).x - 5.0, (q[0] as Vector3).z - 5.0, 10.0, 10.0))
	var hf := func(x: float, z: float) -> float: return ground_y(x, z)
	var nz := FastNoiseLite.new()
	nz.seed = 3506
	nz.frequency = 0.022
	var kir := func(r: RandomNumberGenerator) -> Vector3:
		var p := Vector3.ZERO
		for i in 6:      # koru koru: gürültünün yüksek yeri aranır
			var a := r.randf() * TAU
			var u := sqrt(r.randf_range(0.03, 1.0)) * 170.0
			p = Vector3(sin(a) * u, 0, 60.0 + cos(a) * u)
			if nz.get_noise_2d(p.x, p.z) > 0.12:
				break
		return p
	Kit.bahar_koru(self, 130, kir, dere, hf, [0.62, 0.05, 0.33], 3507)
	var bahce := func(r: RandomNumberGenerator) -> Vector3:
		var m: Vector3 = [Vector3(92, 0, -68), Vector3(-104, 0, 66), Vector3(118, 0, 100), Vector3(-88, 0, 128), Vector3(104, 0, 186), Vector3(-126, 0, 205)][r.randi() % 6]
		var a := r.randf() * TAU
		var u := r.randf_range(26.0, 38.0)
		return m + Vector3(cos(a) * u, 0, sin(a) * u)
	Kit.bahar_koru(self, 34, bahce, dere, hf, [0.15, 0.7, 0.15], 3508)


# ---------------------------------------------------------------- konvoy

func _build_convoy() -> void:
	var coats := [Color("8a5a36"), Color("6a4a2a"), Color("c8a878"), Color("4a3a2a"), Color("9a6a40"), Color("b89870")]
	# Öküzler: altı çift, boyunduruk
	for k in 6:
		for sx: float in [-0.75, 0.75]:
			var o := Ox.new(coats[(k * 2 + int(sx > 0)) % coats.size()])
			add_child(o)
			oxen.append(o)
			convoy.append({"n": o, "d": 3.4 + k * 2.9, "x": sx, "kind": "ox"})
		var yoke := Node3D.new()
		add_child(yoke)
		# G30: gerçek öküz modeli varken boyunduruk da model (edirne_okuz_boyunduruk): kiriş öküzlerin boyun üstünde,
		# U kayışlar boyunları sarar (kutu kiriş modelli öküzün başının üstünde havada kalıyordu)
		var hm = oxen[-1].get("_hm")
		if hm != null:
			var bn: Vector3 = (hm as HayvanModel).boyunduruk_noktasi()
			if HayvanModel.boyunduruk(yoke, 1.5, Vector3(0, bn.y, 0)) != null:
				yoke.set_meta("zincir_y", bn.y - 0.12)
				convoy.append({"n": yoke, "d": 3.4 + k * 2.9 + bn.z, "x": 0.0, "kind": "yoke"})
				continue
		# G30b (KARARLARIM 1): yedekte (HAYVAN=0 / GMODEL=0) kutu kiriş ve çubuk dikmeler yerine canli_kit'in boru
		# boyunduruğu (yuvarlak kiriş, boyun yayları); zincir halkası kirişin altında
		HayvanModel.boyunduruk_yedek(yoke, 1.5, 1.75, 0.0)
		Props.ring(yoke, 0.05, 0.08, Vector3(0, 1.52, 0.0), Color("3a3a40"), Vector3(90, 0, 0))
		Props.bake_static(yoke, yoke.get_children())
		convoy.append({"n": yoke, "d": 3.4 + k * 2.9 + 0.95, "x": 0.0, "kind": "yoke"})
	# Arabalar: bağlı altı araba
	# G30 (KARAR 4): modelli öküzlerle araba da model: kagni2 (15. yy kağnısı, gerçek boy 1,3 m: tekerlek 1,2 m, kasa
	# 2,5 × 1,2 m, ok). okuz_arabasi katalogda 1:1:1 oranlı iri bir çizgi araba (2,9 m'lik arabada 2,7 m boy): seçilmedi.
	var kagni := HayvanModel.var_mi("okuz") and GModel.var_mi("kagni2")
	for k in 6:
		var w := Node3D.new()
		add_child(w)
		if kagni and _kagni_kur(w, k == 0):
			_araba_kati(w, Vector3(0, 0.95, 0.08))
			wagons.append(w)
			convoy.append({"n": w, "d": -1.6 - k * 3.15, "x": 0.0, "kind": "wagon"})
			continue
		Props.box(w, Vector3(2.2, 0.22, 2.9), Vector3(0, 0.95, 0), C_WOOD)
		for sx: float in [-1.0, 1.0]:
			Props.box(w, Vector3(0.1, 0.35, 2.9), Vector3(sx * 1.05, 1.2, 0), C_WOOD.darkened(0.1))
		Props.cyl(w, 0.08, 2.5, Vector3(0, 0.55, 0.95), C_WOOD.darkened(0.3), Vector3(0, 0, 90), 6)
		Props.cyl(w, 0.08, 2.5, Vector3(0, 0.55, -0.95), C_WOOD.darkened(0.3), Vector3(0, 0, 90), 6)
		for wz: float in [0.95, -0.95]:
			for sx: float in [-1.2, 1.2]:
				var wh := Node3D.new()
				wh.position = Vector3(sx, 0.55, wz)
				w.add_child(wh)
				Props.cyl(wh, 0.55, 0.14, Vector3.ZERO, Color("4a3424"), Vector3(0, 0, 90), 12)
				for s in 3:
					var sp := Props.box(wh, Vector3(0.06, 1.0, 0.06), Vector3.ZERO, Color("6a4a2c"))
					sp.rotation.x = s * PI / 3.0
				if k == 0:
					wheels.append(wh)
		# Önde çeki oku ve halkası (zincir buraya bağlı)
		Props.cyl(w, 0.06, 0.7, Vector3(0, 0.62, 1.7), C_WOOD.darkened(0.3), Vector3(90, 0, 0), 6)
		Props.ring(w, 0.05, 0.08, Vector3(0, 0.62, 2.07), Color("3a3a40"), Vector3(90, 0, 0))
		if k > 0:
			Props.bake_static(w, w.get_children())      # dönmeyen arabalar tek ağ (çizim sayısı)
		_araba_kati(w, Vector3(0, 0.95, 0))
		wagons.append(w)
		convoy.append({"n": w, "d": -1.6 - k * 3.15, "x": 0.0, "kind": "wagon"})
	# Şahi: kızakta, arabaların üstünde (zincirle bağlı)
	gun = Node3D.new()
	add_child(gun)
	# G30b: Şahi modeli (oyunun topu, camp_day gibi): tunç namlu `esya_bombard_namlu` 7,2 m (ağzı +z, ekseni kökün 0,8 m
	# üstünde: foto hedefi aynı), iki ağır ahşap yatakta (`esya_bombard_kizak`, namlu boyunca ön ve arkada; altı kökün
	# 0,125 m altında: arabaların kasasına oturur). Düz gölgeli silindir ve kutu kızak yalnız model yokken (GMODEL=0).
	if _top_model():
		convoy.append({"n": gun, "d": -7.9, "x": 0.0, "kind": "gun"})
	else:
		_top_eski()
	# İki yanda ip tutan adamlar
	_ip_adamlari()


## Arabanın katısı: tekerleriyle 2,4 m en, 2,75 m boy, üstündeki topla 1,9 m (oyuncu tonlarca tuncun içinden yürüyüp
## geçiyordu). Arabayla taşınır. Üstündeki Şahi arabalardan dar olduğundan ayrı kutu istemez.
func _araba_kati(w: Node3D, orta: Vector3) -> void:
	var b := StaticBody3D.new()
	b.name = "ArabaBody"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 1.9, 2.75)
	cs.shape = bs
	cs.position = orta
	b.add_child(cs)
	b.set_meta("no_climb", true)
	b.set_meta("esya", 0)      # yürüyen kişi arabanın çevresinden dolaşsın (Stage._dolas)
	w.add_child(b)


## G30c: Şahi'nin (model) konvoy düğümündeki z kaydırması (m)
const TOP_Z := -0.7
## Ağza yakın üç çember (z, yarıçap): ilki z 1,1'deki dökme bileziğin gerisinde, ikisi önünde (34o ve 20o'daki gibi)
const AGIZ_CEMBER := [Vector2(0.89, 0.773), Vector2(1.31, 0.786), Vector2(1.67, 0.796)]


## G30b: Şahi namlusu ve iki yatağı model (bkz. _build_convoy). false: model yok (eski düz silindir kurulur).
func _top_model() -> bool:
	if not (GModel.acik() and GModel.var_mi("esya_bombard_namlu") and GModel.var_mi("esya_bombard_kizak")):
		return false
	var nk := GModel.kutu("esya_bombard_namlu")
	var nl := 7.2 / nk.size.z
	var nr := nk.size.y * nl * 0.5
	# namlunun altı ekseninden nr aşağıda; model GModel.koy'da tabanı konuma oturur
	# G30c (madde 8): namlu ve yatakları konvoy içinde TOP_Z kadar geride (ön ucu ilk kağnının korkuluğuna giriyordu)
	preload("res://scripts/level/namlu_ici.gd").koy(GModel.koy(gun, "esya_bombard_namlu", Vector3(0, 0.8 - nr, TOP_Z), 0.0, {"uyum": "olcek", "olcek": nl, "kat": "metal", "gomme": 0.0, "kabuk": true}))
	# yatak: tabanı kasada (−0,125), oluğu namlunun altında (yatak yüksekliği modelde 0,078 × ölçek; camp_day ölçüsü)
	var alt := 0.8 - nr + 0.02
	var ks := clampf((alt + 0.125) / 0.078, 0.6, 2.4)
	for z: float in [-2.2, 2.0]:
		GModel.koy(gun, "esya_bombard_kizak", Vector3(0, -0.125, z + TOP_Z), 0.0, {"uyum": "olcek", "olcek": ks, "on": "+x", "kat": "ahsap", "gomme": 0.0, "kabuk": true})
	return true


## Topun yarası. Yarıçaplar modelden ölçüldü (tests/_cevre/cember_olc.gd): kulplarla ağız bileziğini de sayan kutu ölçüsü 6-10 cm
## havada duruyordu. agizda: dökümhanede geçirilmiş üç çember, ağza yakın (34o avlusu ve 20o bataryasıyla aynı yer: çatlağın üstü);
## yoksa namlunun ortasında üç çember ve aralarında sıkı ip sargısı
func cember_sar(agizda := false) -> void:
	var model := GModel.acik() and GModel.var_mi("esya_bombard_namlu")
	if agizda:
		for c: Vector2 in AGIZ_CEMBER:
			NamluCember.halka(gun, c.x, c.y if model else 0.62, 0.8)
		return
	for c: Vector2 in [Vector2(-0.33, 0.742), Vector2(0.0, 0.748), Vector2(0.32, 0.753)]:      # kulplar z 0,4'te başlar
		NamluCember.halka(gun, c.x, c.y if model else 0.62, 0.8)
	NamluCember.sargi(gun, -0.26, -0.07, 0.734 if model else 0.62, 0.738 if model else 0.62, 0.8)
	NamluCember.sargi(gun, 0.06, 0.13, 0.738 if model else 0.62, 0.74 if model else 0.62, 0.8)      # sonrası dökme bilezik


## Eski Şahi (GMODEL=0): kutu kızak, düz silindir namlu
func _top_eski() -> void:
	Props.box(gun, Vector3(1.6, 0.25, 9.0), Vector3(0, 0.0, 0), C_WOOD.darkened(0.15))
	Props.cyl(gun, 0.62, 7.2, Vector3(0, 0.8, 0), C_BRONZE, Vector3(90, 0, 0), 16)
	Props.cyl(gun, 0.73, 0.5, Vector3(0, 0.8, 3.35), C_BRONZE.darkened(0.12), Vector3(90, 0, 0), 16)
	Props.cyl(gun, 0.38, 0.06, Vector3(0, 0.8, 3.62), Color("1a1410"), Vector3(90, 0, 0), 14)
	for z: float in [-2.4, 0.0, 2.4]:
		Props.cyl(gun, 0.67, 0.18, Vector3(0, 0.8, z), C_BRONZE.darkened(0.2), Vector3(90, 0, 0), 16)
		Props.box(gun, Vector3(1.7, 0.05, 0.08), Vector3(0, 0.15, z + 0.5), Color("4a4a50"))
	convoy.append({"n": gun, "d": -7.9, "x": 0.0, "kind": "gun"})


func _ip_adamlari() -> void:
	var mc := [Color("7a6a50"), Color("8a6a4a"), Color("6a5040"), Color("5a4a3a")]
	for k in 6:
		for sx: float in [-1.0, 1.0]:
			var m := Person.new({"coat": mc[(k + int(sx > 0)) % mc.size()], "pants": Color("e8e0d0"), "hat": "bork" if k % 2 == 0 else "turban",
				"mustache": true, "skin": Color("c89070")})
			m.set_meta("gderi_tip", ["osm_isci", "osm_deveci", "osm_isci", "osm_azap", "osm_azap", "osm_isci"][(k * 2 + int(sx > 0)) % 6])      # G25b: kadro modeli tipi (on iki adamın hepsi aynı giysideydi)
			m.set_meta("no_talk", true)
			add_child(m)
			men.append(m)
			convoy.append({"n": m, "d": -1.0 - k * 3.15, "x": sx * 2.55, "kind": "man"})
			_man_ropes.append(Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.022, Color("c8b080")))
			var hd := Node3D.new()
			add_child(hd)
			_man_handles.append(hd)
	# G30b: halka 5 cm en, 7,8 cm boy (gerçek koşum zinciri; 12 cm'lik halka baş büyüklüğünde görünüyordu)
	# G30c: tel 1,25 cm (uzaktan okunur; halka boyu 7,8 cm aynı)
	_yoke_chain = Stage.chain(self, Vector3.ZERO, Vector3(0, 0, 1), 0.0, 0.05, Color("4a4a50"), 0.25)
	drover = Person.new({"coat": Color("5a4a36"), "pants": Color("4a3a2a"), "hat": "bork", "beard": true, "hair": Color("c8c4b8"), "skin": Color("c08868")})
	drover.set_meta("spk", "SPK_DROVER")
	add_child(drover)
	convoy.append({"n": drover, "d": 20.6, "x": -1.9, "kind": "man"})


## G30: kağnı modeli (kagni2) arabanın düğümüne: tekerlek dingili kökün z'sinde, ok önde (+z). Birinci arabanın
## tekerlekleri ağdan ayrılıp dingil çevresinde döner (spin_wheels). Bölümün kullandığı noktalar metada:
## on_teker (ön/sol tekerlek), arka_dingil, halka_y/halka_x (ip halkası), ok_ucu (çeki zinciri), kasa_ust (Şahi kızağı).
const KAGNI_OLCEK := 1.3 / 0.291          # katalog gerçek boy 1,3 m / model kutusunun boyu
const KAGNI_TEKER_Z := -0.206             # model biriminde tekerlek (dingil) z'si, y'si; tekerlek |x| > 0,2
const KAGNI_TEKER_Y := -0.035
const KAGNI_TEKER_X := 0.2

func _kagni_kur(w: Node3D, donen: bool) -> bool:
	var s := KAGNI_OLCEK
	var ab := GModel.kutu("kagni2")
	var m := GModel.kur(w, "kagni2", {"uyum": "olcek", "olcek": s, "on": "-z", "gomme": 0.0,
		"ofs": Vector3(0, 0, -KAGNI_TEKER_Z * s), "kabuk": true, "kat": "ahsap"}, 0)
	if m == null:
		return false
	var dingil := Vector3(0, (KAGNI_TEKER_Y - ab.position.y) * s, 0)
	w.set_meta("on_teker", Vector3(-ab.end.x * s * 0.85, 0.0, 0.0))
	w.add_to_group("tekerli")      # yürürken tekerlek takırtısı (ses/is_sesi.gd)
	w.set_meta("arka_dingil", dingil)
	w.set_meta("halka", Vector3(0.62, (0.134 - ab.position.y) * s - 0.05, 0.35))
	w.set_meta("ok_ucu", Vector3(0, (-0.112 - ab.position.y) * s + 0.1, (ab.end.z - KAGNI_TEKER_Z) * s))
	w.set_meta("kasa_ust", (0.134 - ab.position.y) * s)
	w.set_meta("teker_r", (KAGNI_TEKER_Y - ab.position.y) * s)
	if donen:
		# tekerlek üçgenleri (bütün köşeleri |x| > 0,2 model birimi) ayrı ağa; dingil çevresinde döner
		for c in m.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var parca := _teker_ayir(mi, KAGNI_TEKER_X / ab.size.x * (mi.get_aabb().size.x))
			if parca.is_empty():
				continue
			mi.mesh = parca[0]
			for yan in 2:
				var piv := Node3D.new()
				w.add_child(piv)
				piv.position = dingil
				var tm := MeshInstance3D.new()
				tm.mesh = parca[1 + yan]
				tm.material_override = mi.get_active_material(0)
				piv.add_child(tm)
				# teker ağının köşeleri mi'nin yerelinde: pivotun tersi × mi'nin w'ye göre dönüşümü
				tm.transform = Transform3D(Basis.IDENTITY, -dingil) * HayvanModel.zincir_xf(mi, w)
				wheels.append(piv)
	return true


## Ağdan tekerlek üçgenlerini ayırır (yerel x eşiği): [gövde ağı, sol teker, sağ teker] ya da [] (tek yüzeyli değilse)
static func _teker_ayir(mi: MeshInstance3D, esik: float) -> Array:
	if mi.mesh == null or mi.mesh.get_surface_count() != 1:
		return []
	var arr := mi.mesh.surface_get_arrays(0)
	if arr.size() <= Mesh.ARRAY_INDEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return []
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if ix.is_empty():
		return []
	var cx := mi.mesh.get_aabb().get_center().x
	var govde := PackedInt32Array()
	var sol := PackedInt32Array()
	var sag := PackedInt32Array()
	for t in range(0, ix.size() - 2, 3):
		var a := v[ix[t]].x - cx
		var b := v[ix[t + 1]].x - cx
		var c := v[ix[t + 2]].x - cx
		if a > esik and b > esik and c > esik:
			sag.append_array([ix[t], ix[t + 1], ix[t + 2]])
		elif a < -esik and b < -esik and c < -esik:
			sol.append_array([ix[t], ix[t + 1], ix[t + 2]])
		else:
			govde.append_array([ix[t], ix[t + 1], ix[t + 2]])
	if sol.is_empty() or sag.is_empty():
		return []
	var out: Array = []
	for d: PackedInt32Array in [govde, sol, sag]:
		var a2 := arr.duplicate()
		a2[Mesh.ARRAY_INDEX] = d
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		am.surface_set_material(0, mi.mesh.surface_get_material(0))
		out.append(am)
	return out


## Çeki zinciri: öndeki arabanın ok ucundaki halkadan birinci boyunduruğa, oradan her boyunduruğa (iki öküzün
## arasından, sarkarak). Tek çoklu ağ.
## G30c: kağnının oku en arkadaki çiftin boyunduruğuna kadar uzar (ok_uzat; ok sağrıda/yerde bitmiyordu, zincir oktan
## öküzün kuyruğuna gidiyor gibiydi): zincir yalnız boyunduruktan boyunduruğa, her açıklıkta açıklığın %14'ü sarkar.
func _lay_chain() -> void:
	if _yoke_chain == null or wagons.is_empty():
		return
	var pts: Array = [wagons[0].to_global(wagons[0].get_meta("ok_ucu", Vector3(0, 0.62, 2.07)))]
	var ilk := true
	for it: Dictionary in convoy:
		if it["kind"] == "yoke":
			var y: Node3D = it["n"]
			var q := y.global_position + Vector3(0, float(y.get_meta("zincir_y", 1.5)), 0)
			# G30b: model boyunduruğun kökü öküzlerin boynunu izler: zincir kirişin altındaki halkaya (kökün 3 cm altı)
			var kk = y.get_meta("boyunduruk_kok") if y.has_meta("boyunduruk_kok") else null
			if kk is Node3D and is_instance_valid(kk):
				q = (kk as Node3D).global_position + Vector3(0, -0.03, 0)
			if ilk:
				ilk = false
				if _ok_ek == null and wagons[0].has_meta("ok_ucu"):
					_ok_ek = ok_uzat(wagons[0], wagons[0].get_meta("ok_ucu"), wagons[0].to_local(q))
				if _ok_ek != null:
					ok_yonelt(_ok_ek, wagons[0].to_local(q))
					pts = [q]
					continue
			var a: Vector3 = pts[-1]
			# sarkık zincir (zincir eğrisi; iki öküzün arasından yere doğru sarkar, havada yatay durmaz)
			pts.append_array(Stage.sag_points(a, q, zincir_sarkma(a, q), 10).slice(1))
	Stage.chain_to(_yoke_chain, pts)


var _ok_ek: Node3D


## Zincir açıklığının sarkması (m): açıklığın %14'ü (en az 0,25 m): ağır demir zincir yere doğru belirgin sarkar
static func zincir_sarkma(a: Vector3, b: Vector3) -> float:
	return maxf(a.distance_to(b) * 0.14, 0.25)


## G30d (madde 4; DÜZELTME 5): kağnının KENDİ oku (G30c'nin ayrı silindir uzantısı, üç düzlemli benekli doku ve ek
## yerindeki kırık açı kalktı). Okun üçgenleri gövde ağından ayrılır (_teker_ayir kalıbı; ölçüt araba düğümünün yerelinde:
## z > OK_Z0 kasanın ön traversinin önü ve |x| < OK_X tekerlek eşiğinin içi; tests/_hayvan30d/kagni_probe), kökünde
## (ön travers) menteşeli düğüme konur; köşeler boy ekseninde uzar (kesit ve UV aynı: ölçek yalnız okun ekseninde), her
## karede hedefe (boyunduruğun ortasındaki halka) döner. Okun ucundaki yere basan ayak (OK_AYAK_Y altı) atılır: ok artık
## boyunduruğa asılı. w: araba düğümü (kagni2 modeli altında), ok_ucu ve hedef w yerelinde. Dönen düğümün "uc" metası
## (kendi yerelinde) okun ucu: zincir/çeki buradan. Model ağı bulunamazsa null.
## Ölçüler model biriminde, modelin kutusunun ortasına göre (araba yerelinde ölçeğe bölünmüş; tests/_hayvan30d/kagni_probe:
## gövde z ≤ 0,125'te biter, ok |x| < 0,024 boyunca z 0,125 … 0,499, y −0,04'ten −0,125'e iner; z 0,40-0,42'de okun altından
## yere (y −0,1455) inen ayak): ok z > OK_Z0 ve |x| < OK_X; ayak z OK_AYAK_Z0 … OK_AYAK_Z1 içinde ve ağırlık merkezi
## y < OK_AYAK_Y.
const OK_Z0 := 0.13
const OK_X := 0.04
const OK_AYAK_Z0 := 0.38
const OK_AYAK_Z1 := 0.435
const OK_AYAK_Y := -0.112

static func ok_uzat(w: Node3D, ok_ucu: Vector3, hedef: Vector3) -> Node3D:
	var mi: MeshInstance3D = null
	for c in w.find_children("*", "MeshInstance3D", true, false):
		var q: Node = c.get_parent()
		if q != null and String(q.get_meta("gmodel", "")) == "kagni2" and (c as MeshInstance3D).mesh != null:
			mi = c
			break
	if mi == null or mi.mesh.get_surface_count() != 1:
		return null
	var xf := HayvanModel.zincir_xf(mi, w)
	var s := xf.basis.get_scale().x                          # model birimi → araba yereli (35o 4,47; gülle arabası ×0,85·gerçek)
	var mab := xf * mi.mesh.get_aabb()
	var cw := mab.get_center()
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if ix.is_empty():
		return null
	var govde := PackedInt32Array()
	var ok := PackedInt32Array()
	var ayak_n := 0
	var wv := PackedVector3Array()
	wv.resize(v.size())
	for i in v.size():
		wv[i] = xf * v[i]
	for t in range(0, ix.size() - 2, 3):
		var a := wv[ix[t]]
		var b := wv[ix[t + 1]]
		var c := wv[ix[t + 2]]
		var z0 := cw.z + OK_Z0 * s
		var okta := a.z > z0 and b.z > z0 and c.z > z0 and absf(a.x - cw.x) < OK_X * s and absf(b.x - cw.x) < OK_X * s and absf(c.x - cw.x) < OK_X * s
		if not okta:
			govde.append_array([ix[t], ix[t + 1], ix[t + 2]])
		elif (a.y + b.y + c.y) / 3.0 < cw.y + OK_AYAK_Y * s and (a.z + b.z + c.z) / 3.0 > cw.z + OK_AYAK_Z0 * s and (a.z + b.z + c.z) / 3.0 < cw.z + OK_AYAK_Z1 * s:
			ayak_n += 1                                     # okun ucundaki ayak: atılır
		else:
			ok.append_array([ix[t], ix[t + 1], ix[t + 2]])
	if ok.is_empty():
		return null
	# okun ekseni: kökü (en arkadaki köşelerin ortası) ve ucu (en öndekilerin ortası), araba yerelinde
	var zmin := INF
	var zmax := -INF
	for k in ok:
		zmin = minf(zmin, wv[k].z)
		zmax = maxf(zmax, wv[k].z)
	var kok := Vector3.ZERO
	var uc := Vector3.ZERO
	var nk := 0
	var nu := 0
	for k in ok:
		if wv[k].z < zmin + 0.015 * s:
			kok += wv[k]
			nk += 1
		if wv[k].z > zmax - 0.015 * s:
			uc += wv[k]
			nu += 1
	kok /= maxi(nk, 1)
	uc /= maxi(nu, 1)
	var L0 := kok.distance_to(uc)
	# okun kendi çerçevesi: z ekseni kökten uca, y yukarıya yakın
	var ez := (uc - kok).normalized()
	var ex := Vector3.UP.cross(ez).normalized()
	var B0 := Basis(ex, ez.cross(ex).normalized(), ez)
	var ters := Transform3D(B0, kok).affine_inverse() * xf
	var a2 := arr.duplicate()
	a2[Mesh.ARRAY_INDEX] = ok
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	vv.resize(v.size())
	nn.resize(nr.size())
	for i in v.size():
		vv[i] = ters * v[i]
	for i in nr.size():
		nn[i] = (ters.basis * nr[i]).normalized()
	a2[Mesh.ARRAY_VERTEX] = vv
	a2[Mesh.ARRAY_NORMAL] = nn
	var mat := mi.get_active_material(0)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	var a3 := arr.duplicate()
	a3[Mesh.ARRAY_INDEX] = govde
	var gm := ArrayMesh.new()
	gm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a3)
	mi.mesh = gm
	mi.set_surface_override_material(0, mat)
	var n := Node3D.new()
	n.name = "OkKok"
	n.set_meta("ok_ucu", ok_ucu)
	n.set_meta("no_walk", true)
	n.set_meta("L0", L0)
	n.set_meta("ayak_atilan", ayak_n)
	w.add_child(n)
	n.position = kok
	var om := MeshInstance3D.new()
	om.name = "Ok"
	om.mesh = am
	om.set_surface_override_material(0, mat)
	om.set_meta("no_walk", true)
	om.set_meta("gmodel_kat", "ahsap")
	om.set_meta("birlik_yok", true)
	n.add_child(om)
	ok_yonelt(n, hedef)
	return n


## Oku hedefe çevirir: kökten hedefe tek doğru (menteşe kökte), boy ekseninde ölçek (kesit aynı)
static func ok_yonelt(n: Node3D, hedef: Vector3) -> void:
	var L0 := float(n.get_meta("L0", 1.0))
	var d := hedef - n.position
	var L := d.length()
	if L < 0.01:
		return
	var ez := d / L
	var ex := Vector3.UP.cross(ez)
	if ex.length() < 0.01:
		ex = Vector3.RIGHT
	ex = ex.normalized()
	var B := Basis(ex, ez.cross(ex).normalized(), ez)
	n.basis = B * Basis.from_scale(Vector3(1.0, 1.0, L / maxf(L0, 0.01)))
	n.set_meta("uc", Vector3(0, 0, L0))
	n.set_meta("boy", L)


## G30d (madde 3; DÜZELTME 10): sur setinin gülle arabalarının (siege_field._gunners_camp) koşumu: kök = Dressing kökü,
## arabalar = her arabanın Dressing çerçevesi (kök yereli; kağnı modeli −z'ye bakar, z −0,85'te). Öküzler 28o sürüsüyle
## AYNI dokulu pişmiş ağ ve malzeme (HayvanPisir.ag katman 0, örnek rengi don_carpan × 0,75), gölgeli; boyunduruk
## modeli (boyunduruk_ag); kağnının kendi oku boyunduruğun halkasına uzanır (ok_uzat). Çarpışma yok.
static func gulle_arabasi_kos(kok: Node3D, arabalar: Array) -> void:
	const HP := preload("res://scripts/npc/hayvan_pisir.gd")
	var ag := HP.ag("okuz", 1.48, "dur", 0)
	if ag == null or ag.get_surface_count() == 0:
		return
	var sa := ag.surface_get_arrays(0)
	if sa.size() <= Mesh.ARRAY_INDEX or not (sa[Mesh.ARRAY_VERTEX] is PackedVector3Array) or (sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		ag = HP._katman_ag(HP._derile("okuz", 1.48, "dur"), 0, true)
	var bn := HayvanModel.boyun_noktasi_tur("okuz", 1.48)
	var oz := -3.7 - 0.95
	var oxf: Array = []
	var ocs: Array = []
	var yxf: Array = []
	var kagnilar: Array = []
	for c in kok.get_children():
		if c is Node3D and String(c.get_meta("gm_ad", "")).begins_with("kagni2"):
			kagnilar.append(c)
	for k in arabalar.size():
		var fr: Transform3D = arabalar[k]
		var cift := fr * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, oz))
		for j in 2:
			var sx := -0.75 if j == 0 else 0.75
			oxf.append(cift * Transform3D(Basis(Vector3.UP, deg_to_rad(-sx * 4.0)), Vector3(sx, 0, 0)))
			ocs.append(HayvanModel.don_carpan("okuz", Color("6a4a2a") if j == 0 else Color("8a5a36")) * Color(0.75, 0.75, 0.75))
		yxf.append(cift * Transform3D(Basis.IDENTITY, bn))
		# bu arabanın kağnısı (çerçevenin z −0,85'i) ve oku: boyunduruğun halkasına (kirişin alt yüzünün 3 cm altı)
		var hedef_k := fr * Vector3(0, 0, -0.85)
		for g: Node3D in kagnilar:
			if g.position.distance_to(hedef_k) < 0.5:
				var halka := g.transform.affine_inverse() * (cift * (bn + Vector3(0, -0.03, 0)))
				var on := ok_uzat(g, Vector3.ZERO, halka)
				if on == null:
					push_warning("G30d: gülle arabasının oku ayrılamadı")
				break
	var mat := (HP.malzeme("okuz", false) as BaseMaterial3D).duplicate() as BaseMaterial3D
	# Eşi bir ayağını öne atmış: iki öküz birbirinin aynası gibi, aynı duruşta kameraya bakıyordu
	var ag2 := HP.ag("okuz", 1.48, "yuru0", 0)
	if ag2 == null or ag2.get_surface_count() == 0:
		ag2 = ag
	else:
		var sb := ag2.surface_get_arrays(0)
		if sb.size() <= Mesh.ARRAY_INDEX or not (sb[Mesh.ARRAY_VERTEX] is PackedVector3Array) or (sb[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			ag2 = HP._katman_ag(HP._derile("okuz", 1.48, "yuru0"), 0, true)
	for j in 2:
		var xs: Array = []
		var cs: Array = []
		for i in range(j, oxf.size(), 2):
			xs.append(oxf[i] if j == 0 else (oxf[i] as Transform3D).scaled_local(Vector3(0.97, 0.97, 0.95)))
			cs.append(ocs[i])
		var mm := Scenery.scatter(kok, ag if j == 0 else ag2, xs, cs, mat)
		mm.name = "GulleOkuz" if j == 0 else "GulleOkuz2"
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mm.set_meta("birlik_yok", true)
		mm.set_meta("hayvan_model", "okuz")
		mm.set_meta("no_walk", true)
	var yk := HayvanModel.boyunduruk_ag(1.5)
	if yk != null:
		var ym := Scenery.scatter(kok, yk, yxf, [], null)
		ym.material_override = null
		ym.name = "GulleBoyunduruk"
		ym.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		ym.set_meta("gmodel", HayvanModel.BOYUNDURUK)
		ym.set_meta("no_walk", true)


## Zemin ayrıntısı (yayma P4): yolda çamur, tekerlek ve toynak izi, kenarlarda ayak izi; tarlada ot ve taş; dere
## kıyısında ıslak bant, köpük, saz; yokuş kenarında taşlar; konakta saman ve çiğnenmiş çamur. Her tür tek çoklu ağ.
## Eskiden yol ve tarlalar düz boyalı, kıyıda 40 ayrı saz silindiri, yokuşta 30 ayrı taş vardı.
func _details() -> void:
	# 2. tur: yalnız yol şeridi ve oyuncunun geçtiği yerler (köprü başı z −24'ten konağa); tarladaki ot/taş kaldırıldı
	# (üçgen bütçesi: ilk turda +%20)
	var hf := func(x: float, z: float) -> float: return ground_y(x, z)
	var off_bridge := func(x: float, z: float) -> bool: return absf(z) > 9.9
	Nature.ground_detail(self, Rect2(-3.0, -24.0, 6.0, 164.0), "mud", 0.12, 3511, hf, off_bridge)
	Nature.ground_detail(self, Rect2(-9.0, MUD_Z - 9.0, 18.0, 18.0), "camp_mud", 0.2, 3512, hf,
		func(x: float, z: float) -> bool: return Vector2(x, z - MUD_Z).length() < 8.5)
	# Tekerlek izi (3. tur): trail'in "wheel_ruts" şeridi yolda tekrarlı koyu dikdörtgenler diziyordu; yerine iki
	# tekerlek hattında dar, rastgele dönük çamur lekeleri
	for rx: float in [-1.25, 1.25]:
		Nature.ground_detail(self, Rect2(rx - 0.22, 10.4, 0.44, 60.0), "mud", 1.6, 3516 + int(rx * 10.0), hf)
	Nature.trail(self, [Vector3(0, 0, 14.0), Vector3(0, 0, 60.0)], "hoofprint", hf, 0.9, 3519, 0.9)
	# İki tekerlek hattı bütün yol boyunca, köprünün iki yanında (geniş toprak yol boş ve lekeliydi)
	var Zm: GDScript = load("res://scripts/level/zemin.gd")
	var mask: Dictionary = Zm._sahne_al(Zm._kok(self), Rect2(-3.0, -60.0, 6.0, 200.0))
	for uc: Vector2 in [Vector2(-62.0, -10.5), Vector2(10.5, 150.0)]:
		for hat: Array in [[-0.85, 0.62, 0.0], [0.85, 0.66, 0.0], [1.75, 0.3, 1.9]]:
			var yol := PackedVector2Array()
			var z := uc.x
			while z < uc.y:
				yol.append(Vector2(float(hat[0]) + 0.28 * sin(z * 0.11 + float(hat[2])) + 0.12 * sin(z * 0.31), z))
				z += 2.0
			Zm.asinma_yol(mask, yol, 0.5, Zm.CAMUR, float(hat[1]))
	Zm.asinma_uygula(mask)
	# Su kenarında yarı gömülü dere taşları: kıyı çizgisi bıçakla kesilmiş gibiydi. Yer: arazinin su yüzünü kestiği z
	var tr := RandomNumberGenerator.new()
	tr.seed = 3551
	var tas: Array = []
	for sx: float in [-1.0, 1.0]:
		for i in 74:
			var x := tr.randf_range(-44.0, 44.0)
			var secim := tr.randf()
			var r := tr.randf_range(0.10, 0.24) if secim < 0.8 else tr.randf_range(0.3, 0.52)
			if absf(x) < 3.4 or sin(x * 0.42 + sx * 1.7) + 0.5 * sin(x * 1.1) < -0.35:      # öbek öbek; köprü altı boş
				continue
			var z := dere_z(x) + sx * 5.0
			while absf(z - dere_z(x)) < 34.0 and ground_y(x, z) < WATER_Y - 0.04:
				z += sx * 0.12
			z += sx * tr.randf_range(-0.5, 0.35)
			tas.append([Vector3(x, minf(ground_y(x, z), WATER_Y + 0.2) - r * 0.28, z), r, false])
	Moloz.serp(self, tas, tr, "DereTasi")
	# Kereste yerinden köprü başına yonga ve talaş
	Nature.ground_detail(self, Rect2(-6.6, -16.4, 9.4, 5.6), "chips", 1.6, 3549, hf, func(x: float, z: float) -> bool: return sin(x * 1.3 + 0.6) + sin(z * 1.7) + 0.5 * sin(x * 3.1 - z * 2.3) > 0.2)
	# Yokuş kenarı taşları (eskiden 30 ayrı top)
	Nature.ground_detail(self, Rect2(-7.6, SLOPE_Z0, 15.2, SLOPE_Z1 - SLOPE_Z0), "stone", 0.05, 3502, hf,
		func(x: float, _z: float) -> bool: return absf(x) > 5.2)
	# Kıyı (köprü çevresi): sazlar (eskiden 40 ayrı silindir), ıslak bant, köpük, yosun
	Nature.ground_detail(self, Rect2(-14.0, 7.3, 28.0, 2.2), "tall_grass", 0.3, 3501, hf,
		func(x: float, _z: float) -> bool: return absf(x) > 3.0)
	Nature.ground_detail(self, Rect2(-14.0, -9.5, 28.0, 2.2), "tall_grass", 0.3, 3522, hf,
		func(x: float, _z: float) -> bool: return absf(x) > 3.0)
	var bank_keep := func(x: float, _z: float) -> bool: return absf(x) > 2.3
	Nature.shore_band(self, Vector3(-36.0, 0, -9.8), Vector3(36.0, 0, -9.8), Vector3(0, 0, 1), WATER_Y, hf, 3523, bank_keep)
	Nature.shore_band(self, Vector3(-36.0, 0, 9.8), Vector3(36.0, 0, 9.8), Vector3(0, 0, -1), WATER_Y, hf, 3524, bank_keep)
	_koprubasi()
	# Yolun iki kenarı: çiğnenmiş toprak çimene dil dil taşar, kenarda ot öbekleri (yol çimenden cetvelle ayrılmıştı)
	for sx: float in [-1.0, 1.0]:
		var ser := Rect2(minf(sx * 2.7, sx * 4.5), -56.0, 1.8, 46.0)
		Nature.ground_detail(self, ser, "mud", 0.5, 3530 + int(sx), hf)
		Nature.ground_detail(self, ser, "grass", 1.5, 3533 + int(sx), hf)
		Nature.ground_detail(self, ser, "pebble", 0.9, 3536 + int(sx), hf)
		ser.position.y = 10.4
		ser.size.y = 100.0
		Nature.ground_detail(self, ser, "mud", 0.4, 3539 + int(sx), hf)
		Nature.ground_detail(self, ser, "grass", 1.0, 3552 + int(sx), hf, func(x: float, z: float) -> bool: return Vector2(x, z - MUD_Z).length() > 9.0)
	# Gece konağı: kazık sırasında saman ve toynak izi
	Nature.ground_detail(self, Rect2(-16.0, STAKES_Z - 1.0, 18.0, 5.0), "straw", 0.8, 3525, hf)
	Nature.ground_detail(self, Rect2(-16.0, STAKES_Z - 2.0, 18.0, 6.0), "hoofprint", 0.4, 3526, hf)


## Köprü başındaki dülger yeri (kör tur: yakın kıyı boş çimendi). Yolun (konvoy ve ip adamları, |x| < 4,4) dışında: sehpada
## yontulan kiriş, kütük istifi, alet sandığı, yedek halat; solda geceyi burada geçirenlerin ateşi. Çamurda yedek takozlar
func _koprubasi() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3541
	var yer := func(x: float, z: float, y := 0.0) -> Vector3: return Vector3(x, ground_y(x, z) + y, z)
	var hf := func(x: float, z: float) -> float: return ground_y(x, z)
	# Sehpa ve kiriş
	var s0: Vector3 = yer.call(7.6, -13.2)
	var ay: Array = []
	for sx: float in [-1.1, 1.1]:
		for sz: float in [-1.0, 1.0]:
			ay.append([s0 + Vector3(sx, -0.06, sz * 0.42), s0 + Vector3(sx, 0.74, -sz * 0.16), 0.045])
	Mutfak.direkler(self, ay, Color("6d5438"), 3542)
	Mutfak.direkler(self, [[s0 + Vector3(-1.9, 0.8, 0.02), s0 + Vector3(1.85, 0.8, -0.02), 0.2]], Color("a07f55"), 3543)
	Mutfak.kati(self, Vector3(3.6, 1.0, 0.7), s0 + Vector3(0, 0.5, 0))
	Mutfak.esya(self, "esya/esya_balta", s0 + Vector3(0.75, 1.0, 0.0), Vector3(0.24, 0.1, 0.72), 68.0)
	# İstif: kabuklu kütükler, iki yanında kazık
	var i0: Vector3 = yer.call(11.6, -15.4)
	var ist: Array = []
	for i in 9:
		var kat := 0 if i < 4 else (1 if i < 7 else 2)
		var oz: float = (float(i - int([0, 4, 7][kat])) - (3 - kat) * 0.5) * 0.4
		ist.append([i0 + Vector3(-1.9 + rn.randf_range(-0.25, 0.2), 0.16 + kat * 0.33, oz), i0 + Vector3(1.9 + rn.randf_range(-0.2, 0.25), 0.16 + kat * 0.33, oz + rn.randf_range(-0.04, 0.04)), rn.randf_range(0.165, 0.195)])
	for sx: float in [-1.2, 1.2]:
		for sz: float in [-1.0, 1.0]:
			ist.append([i0 + Vector3(sx, -0.2, sz * 0.86), i0 + Vector3(sx, 0.95, sz * 0.9), 0.05])
	Mutfak.direkler(self, ist, Color("6b543a"), 3544)
	Mutfak.kati(self, Vector3(3.9, 1.0, 1.7), i0 + Vector3(0, 0.5, 0))
	# Kıyıya indirilmiş yedek kirişler, halatlar, alet sandığı, çivi küfesi
	var yd: Array = []
	for i in 3:
		yd.append([yer.call(5.0 + rn.randf_range(-0.15, 0.15), -12.0 + i * 0.36, 0.09), yer.call(8.9 + rn.randf_range(-0.3, 0.3), -11.5 + i * 0.3, 0.09), 0.1])
	Mutfak.direkler(self, yd, Color("80643f"), 3545)
	Stage.rope_coil(self, yer.call(4.75, -13.2, 0.04), 0.42, 4.0, 0.034)
	Stage.rope_coil(self, yer.call(4.78, -13.18, 0.105), 0.38, 3.5, 0.034, Color("a8895a"))
	var a0: Vector3 = yer.call(5.4, -14.6)
	Mutfak.sandik(self, a0, Vector3(0.95, 0.5, 0.55), -14.0)
	Mutfak.kati(self, Vector3(0.95, 0.5, 0.6), a0 + Vector3(0, 0.25, 0), -14.0)
	Mutfak.esya(self, "esya_sepet", yer.call(6.35, -14.9), Vector3(0.46, 0.36, 0.46), 30.0)
	Mutfak.su_ficisi(self, yer.call(5.1, -16.2), 0.42, 0.95)
	Mutfak.esya(self, "esya/el/esya_testi", yer.call(5.75, -16.4), Vector3(0.24, 0.4, 0.24), 15.0)
	Nature.ground_detail(self, Rect2(4.8, -15.0, 6.0, 3.8), "chips", 2.2, 3546, hf)
	# Dülgerlerin ateşi
	var o0: Vector3 = yer.call(-11.4, -16.6)
	Mutfak.ates_basi(self, o0, PI * 0.35, 7, 3, hf)
	var at := Node3D.new()
	add_child(at)
	at.position = o0
	Mutfak.yer_ocagi(at, 0.42, 3547)
	Mutfak.catma(self, yer.call(-15.0, -15.2), 5)
	Nature.ground_detail(self, Rect2(-15.0, -20.0, 8.0, 8.0), "straw", 0.5, 3548, hf)
	# Çamurun başında yedek takoz, kürek ve su fıçısı
	var t0: Vector3 = yer.call(8.2, 21.6)
	Mutfak.su_ficisi(self, t0, 0.42, 0.95)
	Mutfak.direkler(self, [[yer.call(7.0, 22.8, 0.12), yer.call(8.9, 23.3, 0.12), 0.13], [yer.call(7.1, 23.1, 0.12), yer.call(8.8, 23.65, 0.12), 0.12], [yer.call(7.05, 22.98, 0.35), yer.call(8.85, 23.45, 0.35), 0.12]], Color("6b543a"), 3549)


## Tek tek arabaların yoldan sapması: sıra → [x (m), y (m), yan yatış (rad), yön (rad)]. Teker dereye inince yalnız o araba yatar,
## yokuşta yalnız son iki araba hendeğe kayar (bütün konvoy ve top yerinde 11 derece eğiliyordu)
var kay := {}
var sarsinti := 0.0                   # tümsek: 1'den 0'a söner, arabalar ve top zıplar


## Bir arabanın sapması süreyle değişir
func kaydir(sira: int, son: Array, sn: float, gecis := Tween.TRANS_QUAD) -> void:
	var bas: Array = kay.get(sira, [0.0, 0.0, 0.0, 0.0])
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		kay[sira] = [lerpf(bas[0], son[0], k), lerpf(bas[1], son[1], k), lerpf(bas[2], son[2], k), lerpf(bas[3], son[3], k)]
		update_convoy(convoy_s), 0.0, 1.0, sn).set_trans(gecis).set_ease(Tween.EASE_IN_OUT)


## Konvoyu yola oturt: s = öndeki arabanın önünün z'si. Her parça kendi z'sinde zemine oturur, arabalar eğime göre eğilir.
func update_convoy(s: float) -> void:
	convoy_s = s
	for it: Dictionary in convoy:
		var n: Node3D = it["n"]
		if n.has_meta("serbest"):
			continue
		var z: float = s + float(it["d"])
		var kind: String = it["kind"]
		var x: float = it["x"] if kind != "man" else bridge_x(it["x"], z)
		var sapma: Array = []
		if kind == "wagon" and not kay.is_empty():
			sapma = kay.get(wagons.find(n), [])
			if not sapma.is_empty():
				x += float(sapma[0])
		elif kind == "man" and n != drover:
			var mi := men.find(n)
			if mi >= ARKADAN and arka_k > 0.0:
				var u := smoothstep(0.0, 1.0, arka_k)
				z = lerpf(z, s - 19.45 - float((mi - ARKADAN) / 2) * 1.0, u)
				x = lerpf(x, signf(float(it["x"])) * 0.55, u)
			elif mi < 4 and yol_ac > 0.0:
				x += signf(x) * (1.5 if mi < 2 else 0.7) * smoothstep(0.0, 1.0, yol_ac)
			elif not kay.is_empty() and kay.has(mi / 2) and signf(float(kay[mi / 2][0])) == signf(x):
				x += float(kay[mi / 2][0]) * 1.1      # araba o yana kayınca adam da önünden kaçar
		var y := road_y(x, z)
		match kind:
			"wagon", "gun":
				var half := 1.4 if kind == "wagon" else 4.3
				var ya := road_y(x, z - half)
				var yb := road_y(x, z + half)
				var pitch := atan2(ya - yb, half * 2.0)
				var base := (ya + yb) * 0.5
				if kind == "gun":
					# kızağın altı arabaların kasasının üstünde (G30 kağnı: kasa_ust metası; kutu arabada 1,075)
					base += float(wagons[0].get_meta("kasa_ust", 1.075)) + 0.125 if not wagons.is_empty() else 1.2
				elif n == wagons[0]:
					base -= sink
				var ti := 0.0
				var yo := 0.0
				if not sapma.is_empty():
					base += float(sapma[1])
					ti = float(sapma[2])
					yo = float(sapma[3])
				if sarsinti > 0.0:
					var fz := _t * 34.0 + z * 1.7
					base += sarsinti * (0.075 if kind == "wagon" else 0.045) * absf(sin(fz))
					ti += sarsinti * (0.05 if kind == "wagon" else 0.022) * sin(fz * 0.6)
				n.position = Vector3(x, base, z)
				n.rotation = Vector3(pitch, yo, ti)
			"ox":
				n.position = Vector3(x, y, z)
				n.rotation = Vector3(0, 0, 0)
				(n as Ox).lean = clampf((road_y(x, z - 1.0) - road_y(x, z + 1.0)) * 0.6, -1.0, 1.0)
			"yoke":
				n.position = Vector3(x, y, z)
			_:
				n.position = Vector3(x, y, z)
				# İp tutan adam yürüdüğü yöne bakar, gövdesi arabaya (ipe) hafif dönük
				n.rotation = Vector3(0, -signf(x) * 0.45 if absf(x) > 1.5 and n != drover else 0.0, 0)
				if n.has_meta("mola"):      # molada: ikişer ikişer birbirine dönük, yoldan biraz açıkta
					var i := men.find(n)
					var es := 1.0 if (i / 2) % 2 == 0 else -1.0
					var mz := z - es * 0.55
					var mx := x + signf(x) * (0.55 + 0.25 * ((i * 5) % 3))
					n.position = Vector3(mx, road_y(mx, mz), mz)
					n.rotation = Vector3(0, (PI if es < 0.0 else 0.0) - es * signf(x) * 0.35, 0)
	_lay_chain()          # adamların ipleri _process'te (karede bir kez)


func spin_wheels(delta_m: float) -> void:
	var r := float(wagons[0].get_meta("teker_r", 0.55)) if not wagons.is_empty() else 0.55
	for w in wheels:
		w.rotation.x += delta_m / r

# ---------------------------------------------------------------- yakın plan ip (yayma P4, 3. tur)
static var _tube_mat: StandardMaterial3D


## Yuvarlak kesitli, dış çizgisiz, yumuşak gölgeli ip ağı (10 köşe); burgu yalnız hafif sarmal ton farkı. Stage.rope'un
## şeritli/dış çizgili borusu kameraya yakın (fren ipi, volta, kangal) damalı karton cetvel gibi görünüyordu.
static func tube_material() -> StandardMaterial3D:
	if Stage.ROPE_DOKU:      # yakında da örgülü halat: düz boru gibi duruyordu, yanındaki adamların ipi örgülüydü
		return Stage.rope_material()
	if _tube_mat == null:
		_tube_mat = StandardMaterial3D.new()
		_tube_mat.vertex_color_use_as_albedo = true
		_tube_mat.vertex_color_is_srgb = true
		_tube_mat.roughness = 0.95
		# Üçgenler dışa dönük (saat yönü = ön yüz): arka yüz ayıklanır; kameranın yakın düzlemi boruyu keserse içi
		# görünmez (4. tur: iç yüz koyu zeytin düz tahta gibi görünüyordu)
		_tube_mat.cull_mode = BaseMaterial3D.CULL_BACK
		# Gece ışığında da kenevir rengi okunsun: hafif kendinden aydınlık
		_tube_mat.emission_enabled = true
		_tube_mat.emission = Color("c8b080")
		_tube_mat.emission_energy_multiplier = 0.12
	return _tube_mat


static func tube_mesh(pts: Array, r: float, col: Color) -> ArrayMesh:
	if Stage.ROPE_DOKU:
		return Stage.rope_mesh(pts, r, col)
	# Kısa parçalara böl (köşelerde kırık görünmesin): her parça en çok 6 cm
	var q: Array = [pts[0]]
	for i in range(1, pts.size()):
		var a: Vector3 = q[-1]
		var b: Vector3 = pts[i]
		var n := maxi(1, int(ceil(a.distance_to(b) / 0.06)))
		for k in range(1, n + 1):
			q.append(a.lerp(b, float(k) / n))
	const SIDES := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	var along := 0.0
	var prev_side := Vector3.ZERO
	for i in q.size():
		var p: Vector3 = q[i]
		var t: Vector3 = ((q[mini(i + 1, q.size() - 1)] as Vector3) - (q[maxi(i - 1, 0)] as Vector3)).normalized()
		if i > 0:
			along += p.distance_to(q[i - 1])
		var side := t.cross(Vector3.UP) if absf(t.y) < 0.95 else t.cross(Vector3.RIGHT)
		if prev_side != Vector3.ZERO:
			side = (side if side.dot(prev_side) >= 0.0 else -side)
		side = side.normalized()
		prev_side = side
		var up := side.cross(t).normalized()
		var ring: Array = []
		for k in SIDES:
			var a := TAU * k / SIDES
			var nrm := side * cos(a) + up * sin(a)
			var shade := 0.86 + 0.14 * (0.5 + 0.5 * sin(a * 2.0 + along * 70.0))
			ring.append([p + nrm * r, nrm, Color(col.r * shade, col.g * shade, col.b * shade)])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in SIDES:
			var k2 := (k + 1) % SIDES
			for v: Array in [rings[i][k], rings[i][k2], rings[i + 1][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]]:
				st.set_color(v[2])
				st.set_normal(v[1])
				st.add_vertex(v[0])
	return st.commit()


## Yerde kangal: dıştan içe düz sarmal (merkez yerel sıfır)
static func coil_points(r: float, turns: float, thick: float) -> Array:
	var pts: Array = []
	var steps := int(turns * 16.0)
	for i in steps + 1:
		var k := float(i) / steps
		var a := k * turns * TAU
		var rr := lerpf(r, r * 0.35, k)
		pts.append(Vector3(cos(a) * rr, thick + k * thick * 1.4, sin(a) * rr))
	return pts


## Direğe/kazığa sarılı ip turları (volta), dünya noktaları
static func wrap_points(center: Vector3, radius: float, y0: float, y1: float, turns: float) -> Array:
	var pts: Array = []
	var steps := int(turns * 14.0)
	for i in steps + 1:
		var k := float(i) / steps
		var a := k * turns * TAU
		pts.append(center + Vector3(cos(a) * radius, lerpf(y0, y1, k), sin(a) * radius))
	return pts
