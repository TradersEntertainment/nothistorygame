class_name SiegeChaos
extends Node3D
## Sur içi kargaşa (son hücum, savunan tarafı): peribolosta koşuşan savunanlar ve halk. Yedekler gediğe koşar,
## yaralılar ve kaçanlar geri, haberciler surun boyunca; arada duraksayıp geri dönen, yön değiştiren. Yerinde
## kalanlar: yerde yatan yaralının başına çökmüş arkadaşı, kalkanın altına sinmiş bölük, dua eden rahip ve kadınlar,
## taş yığınının başındakiler. (Eskiden sur içi boştu: "savunan çok az, kaos kargaşa olması gerekmez mi")
##
## Koşanlar npc/kosu_agi.gd figürleridir: halk ve bozulan asker kaçarken arkasına bakar, tökezler, kimi düşüp kalır; birbirinin, duranların ve
## oyuncunun yanından dolanır. Yollar bir ağdır: kuşağa serpilen duraklar, aralarında açık düz yollar (sandık, merdiven, kazan, barikat ve
## duran insanlara karşı denenir). Durağa varan geldiği yöne en uyan yoldan sürdürür; kimi durakta çömelip soluklanır, dışarıya bakar,
## sonra kalkar. Kimse kısa bir çizgide gidip gelmez. Kök "garrison" grubunda: Garrison.clear ile kalkar.
##
##   var ch := SiegeChaos.new(); ch.area = Rect2(...); ch.avoid = [[nokta, yarıçap], ...]; ch.player = player
##   add_child(ch)          # kurulum iki fizik karesi sonra (çarpışma gövdeleri yerleşsin)
##   ch.rout()              # bozgun: herkes iç sura doğru kaçar, ucuna varan gözden kaybolur (kapıdan çıktı)

const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
const DUSEN := 7              # bozgunda en çok bu kadar kişi düşüp yerde kalır
## Koşan savunanlar: [model, silah]. Giustiniani'nin Cenevizlileri de aralarında; yan yana koşanlar aynı adamın kopyası olmasın
const KADRO := [["biz_mizrakci", "mizrak"], ["ceneviz_asker", "kilic_kalkan"], ["biz_muhafiz", "mizrak_kalkan"], ["biz_mizrakci2", "mizrak"],
	["biz_okcu", "kilic"], ["biz_muhafiz2", "kilic"], ["biz_okcu2", "kilic"], ["ceneviz_asker", "mizrak"]]
const HALK := ["biz_erkek", "biz_kadin", "biz_erkek3", "biz_kadin2", "biz_erkek4"]
const DURAK_ALAN := 7.0       # m²: bu kadar yere bir durak
const DURAK_ARA := 2.0        # m: iki durağın en az arası
const YOL_BOY := Vector2(6.0, 24.0)
const YOL_KISA := 3.5         # m: uzun yol çıkmayan durağın en kısa yolu (dar geçit, kümelerin arası)
const AG_BOY := 25.0          # m: yolları toplamı bundan kısa kalan kopuk parçada kimse koşmaz (tek çizgide gidip gelirlerdi)
const KOSAN_ARA := 1.5        # m: koşanlar başta birbirinden bu kadar açık; ağa sığmayan konmaz
const KOMSU := 4              # duraktan çıkan yol
const SOLUK := 0.24           # durağa varanın durup çömelme olasılığı
const CIV_COATS := [Color("5a4a3a"), Color("6a5a4a"), Color("3a3430"), Color("7a6a5a"), Color("4a4038")]

var area := Rect2(-44.0, 1.4, 88.0, 10.6)     # XZ: koşulan kuşak
var avoid: Array = []                          # [[Vector3, yarıçap]]: yol buralara girmez (etkileşim yerleri, merdiven ayağı)
var avoid_lines: Array = []                    # [[a, b, yarı en]]: bu çizgilerde durulmaz (oyuncunun yolu); koşanlar geçer
var start_active := true                       # false: koşanlar başta yok, set_active(true) ile görüş dışından katılır
var n_run := 96
var n_static := 44
var civ_ratio := 0.3                           # koşanlardan halk (başı açık, kaftanlı) oranı
var seed := 26
var player: Node3D
var built := false
var bells := false                             # şehrin çanları (29 Mayıs sabahı bütün kiliselerde alarm çalındı)
var static_clear_x := 0.0                     # yerinde kalanlar |x| bundan küçükse konmaz (dövüşün döndüğü gedik çevresi)
var block_pts := PackedVector3Array()          # yerinde kalanlar: oyuncu kişi gibi yumuşakça itilir (Player)
## TAŞIMA-8: sur bağdaştırıcısı (SurSet). Verilmezse (null) ya da eski set: davranış birebir aynı. Yeni sette kuşak
## (area) yeni periboloşa kırpılır (SurSet.peribolos: sur dibi eteklerinin dışı) ve iç kuleler/etekleri, poterna yolu
## kaçınılacak çemberlere eklenir (SurSet.peribolos_engelleri). add_child'dan önce verilir.
var sur: SurSet = null

var _rng := RandomNumberGenerator.new()
var _segs: Array = []        # [a, b, ys (PackedFloat32Array), len]
var _durak: Array[Vector3] = []
var _komsu: Array = []       # durak başına çıkan yollar [[_segs sırası, yön (1 a'dan b'ye), vardığı durak], ...]
var _gecit: Array[bool] = [] # durak canlı bölüklerin (BattleExtras) şeridinde ya da oyuncunun yolunda: geçilir, durulmaz
var _dolu := {}              # durak → orada soluklanan koşan
var _hucre := {}             # 0,5 m'lik kare → zeminin yüksekliği; NAN: girilmez (sorulunca ölçülür)
var _run: Array[Kosan] = []
var agi: Node3D              # koşanlar (kosu_agi.gd); numarası _run'daki sırası
var _dusen := 0
var _people: Array[Vector3] = []
var _obst: Array = []        # yerinde kalanlar [yer, yarıçap]: koşu yolu bunların üstünden geçmez
var _lanes: Array = []       # BattleExtras şeritleri [a, b, yarı en]: yerinde kalanlar onların yolunu kesmez
var _t := 0.0
var _rout := false
var _active := true
var _cry_t := 2.0
var _bell_t := 4.0
var _shape := CapsuleShape3D.new()


class Kosan:
	var seg := 0
	var t := 0.0
	var yon := 1.0
	var durak := -1             # vardığı durak (-1: bozgunda ağın dışında çizilen yol)
	var hiz := 3.0
	var bekle := 0.0
	var comel := false          # beklerken: çömelir ya da ayakta dışarıyı gözler
	var bakis := 0.0
	var tikali := 0.0           # sn: önü kapalı bekliyor
	var serit := 0.6            # yolunun sağında bu kadar açıktan koşar: karşıdan gelenle çarpışmaz
	var gorunur := true
	var sivil := false
	var gitti := false
	var yat := false
	var yer := Vector3.ZERO     # istenen yer


func _ready() -> void:
	add_to_group("garrison")
	add_to_group("crowd_block")
	_rng.seed = seed
	_active = start_active
	_shape.radius = 0.3
	_shape.height = 1.3
	set_process(false)
	_build.call_deferred()


func _build() -> void:
	if sur != null and not sur.eski_mi:
		area = area.intersection(sur.peribolos())
		avoid = avoid + sur.peribolos_engelleri(area.position.x - 6.0, area.end.x + 6.0)
	# Çarpışma gövdeleri ve sahnedeki insanlar yerleşsin (bölüm kurulumu bu karede sürüyor)
	for i in 3:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	# Koşup geçenler (BattleExtras) durduğu yer sayılmaz: o anda bastıkları kare yola kapanıyordu
	var gecen := {}
	for bx in get_tree().get_nodes_in_group("battle_extras"):
		for r in bx.get("_runners"):
			gecen[r["p"]] = true
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Node3D
		if p and not gecen.has(p) and p.is_visible_in_tree() and area.grow(2.0).has_point(Vector2(p.global_position.x, p.global_position.z)):
			_people.append(p.global_position)
	# Canlı koşanların (BattleExtras) şeritleri: donmuş kalabalığın katı gövdesi şeridin yanına düşerse koşanlar yana
	# kaçamaz, bir yere sıkışıp iç içe giriyordu (VISAUDIT overlap)
	for bx in get_tree().get_nodes_in_group("battle_extras"):
		var rs = bx.get("_runners")
		if rs is Array:
			for r in rs:
				if r is Dictionary and r.has("a"):
					_lanes.append([r["a"], r["b"], float(r.get("w", 0.7)) + 1.0])
	_lanes.append_array(avoid_lines)
	# Önce yerinde kalanlar (geniş yer bulsunlar), koşu yolları onların çevresinden geçer
	_make_static()
	_make_segments()
	_make_runners()
	built = true
	set_process(true)
	if GameState.autotest:
		print("SIEGECHAOS durak=%d segs=%d runners=%d static=%d" % [_durak.size(), _segs.size(), _run.size(), _static_n])


# ---------------------------------------------------------------- yollar

func _make_segments() -> void:
	var want := clampi(int(area.get_area() / DURAK_ALAN), 16, 96)
	for deneme in want * 14:
		if _durak.size() >= want:
			break
		var q := Vector3(_rng.randf_range(area.position.x, area.end.x), 0, _rng.randf_range(area.position.y, area.end.y))
		if is_nan(_kare(q.x, q.z)) or _durak.any(func(o: Vector3) -> bool: return Vector2(o.x - q.x, o.z - q.z).length() < DURAK_ARA):
			continue
		# Şeritte durulmaz, içinden geçilir. (Oraya hiç durak konmuyordu: 26'nın sur içi şeritle kaplı, 13 durak 1 yol kalmış,
		# 96 kişi aynı köşede birbirini bekliyordu; 0'da 4 yol.)
		_gecit.append(_lanes.any(func(ln: Array) -> bool: return Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z),
				Vector2(ln[0].x, ln[0].z), Vector2(ln[1].x, ln[1].z)).distance_to(Vector2(q.x, q.z)) < float(ln[2]) + 0.3))
		_durak.append(q)
		_komsu.append([])
	for i in _durak.size():
		_yollar(i, YOL_BOY.x, YOL_BOY.y, KOMSU, 24)
	for i in _durak.size():
		if (_komsu[i] as Array).size() < KOMSU:
			_yollar(i, YOL_KISA, YOL_BOY.x, KOMSU, 12)
	_kopuklari_at()


## i durağından, boyu alt..ust m olan boş yollar (en çok `en_cok` komşuya dek, `deneme` aday)
func _yollar(i: int, alt: float, ust: float, en_cok: int, deneme: int) -> void:
	var adaylar: Array = range(_durak.size()).filter(func(j: int) -> bool:
		var u := _durak[i].distance_to(_durak[j])
		return j != i and u >= alt and u <= ust)
	for _k in mini(adaylar.size(), deneme):
		if (_komsu[i] as Array).size() >= en_cok:
			return
		var no := _rng.randi() % adaylar.size()
		var j: int = adaylar[no]
		adaylar.remove_at(no)
		if (_komsu[i] as Array).any(func(k: Array) -> bool: return k[2] == j):
			continue
		var ys := _clear_line(_durak[i], _durak[j])
		if ys.is_empty():
			continue
		_segs.append([_durak[i], _durak[j], ys, _durak[i].distance_to(_durak[j]), i, j])
		(_komsu[i] as Array).append([_segs.size() - 1, 1.0, j])
		(_komsu[j] as Array).append([_segs.size() - 1, -1.0, i])


## Ağın öbür yollarına bağlanmayan kısa parçaların duraklarını yolsuz bırakır (koşan oraya konmaz); hepsi kısaysa en uzunu kalır
func _kopuklari_at() -> void:
	var parca := PackedInt32Array()
	parca.resize(_durak.size())
	parca.fill(-1)
	var boy: Array[float] = []
	for i in _durak.size():
		if parca[i] >= 0:
			continue
		var sira: Array[int] = [i]
		parca[i] = boy.size()
		var u := 0.0
		while not sira.is_empty():
			for k: Array in _komsu[sira.pop_back()]:
				u += float(_segs[k[0]][3]) * 0.5      # iki ucundan da sayılır
				if parca[k[2]] < 0:
					parca[k[2]] = boy.size()
					sira.append(k[2])
		boy.append(u)
	var en: float = boy.max() if not boy.is_empty() else 0.0
	for i in _durak.size():
		if boy[parca[i]] < minf(AG_BOY, en):
			_komsu[i] = []


## Karenin (0,5 m) zemini: ışınla bulunur; bir şeyin üstü (> 1,2 m), gövde boyunda dolu yer, kaçınılacak çember ya da duran insanın dibi NAN.
## Bir kez ölçülür: yollar ve koşanların yana açılması aynı kareleri sorar
func _kare(x: float, z: float) -> float:
	var kx := floori(x * 2.0)
	var kz := floori(z * 2.0)
	var no := (kx + 8192) * 16384 + kz + 8192
	var y: Variant = _hucre.get(no)
	if y == null:
		y = _kare_olc(kx * 0.5 + 0.25, kz * 0.5 + 0.25)
		_hucre[no] = y
	return y


func _kare_olc(x: float, z: float) -> float:
	if x < area.position.x - 0.3 or x > area.end.x + 0.3 or z < area.position.y - 0.3 or z > area.end.y + 0.3:
		return NAN
	for av: Array in avoid:
		var c: Vector3 = av[0]
		if Vector2(x - c.x, z - c.z).length() < float(av[1]):
			return NAN
	for pp in _people:
		if Vector2(x - pp.x, z - pp.z).length() < 0.6:
			return NAN
	for ob: Array in _obst:
		var oc: Vector3 = ob[0]
		if Vector2(x - oc.x, z - oc.z).length() < float(ob[1]) + 0.35:
			return NAN
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 4.0, z), Vector3(x, -3.0, z)))
	if hit.is_empty():
		return NAN
	var y: float = hit["position"].y
	if y > 1.2:
		return NAN
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform = Transform3D(Basis.IDENTITY, Vector3(x, y + 1.0, z))
	return y if space.intersect_shape(q, 1).is_empty() else NAN


func _yasak(x: float, z: float) -> bool:
	return is_nan(_kare(x, z))


## Yol boyunca (0,5 m'de bir) zemin; girilmez kare ya da ani basamak (> 0,35 m) yolu bozar: boş dizi
func _clear_line(a: Vector3, b: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := maxi(2, ceili(a.distance_to(b) / 0.5))
	var prev := NAN
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		var y := _kare(p.x, p.z)
		if is_nan(y) or (not is_nan(prev) and absf(y - prev) > 0.35):
			return PackedFloat32Array()
		out.append(y)
		prev = y
	return out


func _seg_point(s: Array, t: float) -> Vector3:
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var ys: PackedFloat32Array = s[2]
	var f := clampf(t, 0.0, 1.0) * (ys.size() - 1)
	var i := mini(int(f), ys.size() - 2)
	var p := a.lerp(b, t)
	p.y = lerpf(ys[i], ys[i + 1], f - i)
	return p


# ---------------------------------------------------------------- koşanlar

func _make_runners() -> void:
	if _segs.is_empty():
		return
	agi = KosuAgi.new()
	agi.name = "Kosanlar"
	add_child(agi)
	# Yollara boyuna göre, aralıklı dağılırlar. Dar kuşağa sığmayan konmaz: üst üste binip birbirinin önünü kapatıyorlardı
	var acik: Array = range(_segs.size()).filter(func(q: int) -> bool: return not (_komsu[_segs[q][4]] as Array).is_empty())
	var top := 0.0
	for q: int in acik:
		top += float(_segs[q][3])
	var yerler: Array[Vector3] = []
	for i in n_run:
		var r := Kosan.new()
		var kondu := false
		for deneme in 40:
			var z := _rng.randf() * top
			for q: int in acik:
				z -= float(_segs[q][3])
				if z <= 0.0:
					r.seg = q
					break
			r.yon = 1.0 if _rng.randf() < 0.5 else -1.0
			r.durak = _segs[r.seg][5 if r.yon > 0.0 else 4]
			r.t = _rng.randf()      # yolun ortasında bir yerde
			var p := _seg_point(_segs[r.seg], r.t)
			if not yerler.any(func(o: Vector3) -> bool: return Vector2(o.x - p.x, o.z - p.z).length() < KOSAN_ARA):
				yerler.append(p)
				kondu = true
				break
		if not kondu:
			break
		r.sivil = _rng.randf() < civ_ratio
		r.gorunur = start_active
		r.hiz = _rng.randf_range(3.0, 4.7) if not r.sivil else _rng.randf_range(2.6, 3.8)
		r.serit = _rng.randf_range(0.25, 1.0)
		_run.append(r)
		var k: Array = [HALK[i % HALK.size()], ""] if r.sivil else KADRO[i % KADRO.size()]
		agi.gizle(agi.ekle({"model": k[0], "silah": k[1], "ton": _rng.randi() % 6}), not start_active)
	agi.yasak = _yasak
	agi.kur()
	agi.adimla = _step


## Koşan bu yola girer (yol: _komsu kaydı)
func _yola(r: Kosan, yol: Array) -> void:
	r.seg = yol[0]
	r.yon = yol[1]
	r.durak = yol[2]
	r.t = 0.0 if r.yon > 0.0 else 1.0


static func _seg_yon(s: Array, dir: float) -> Vector3:
	var v: Vector3 = (s[1] as Vector3) - (s[0] as Vector3)
	v.y = 0.0
	return v.normalized() * dir


func _process(delta: float) -> void:
	_kam = get_viewport().get_camera_3d()
	# Oyuncu uzaktayken (açık dünya) sesleri duyulmaz
	_uzak = _kam != null and _uzaklik(_kam.global_position) > UZAK
	_pp = player.global_position if player and is_instance_valid(player) else Vector3.INF
	if agi:
		agi.isle()
	if _active and not _rout and not _uzak:
		_sounds(delta)


const UZAK := 150.0
var _uzak := false
var _kam: Camera3D
var _pp := Vector3.INF

## Kuşağa (area) yatay uzaklık
func _uzaklik(p: Vector3) -> float:
	return Vector2(p.x, p.z).distance_to(Vector2(p.x, p.z).clamp(area.position, area.end))


## Oyuncu bu noktadaki kişiyi görmüyor mu: kadraj dışı, çok uzak ya da önünde duvar/kule var
func _gorulmez(cam: Camera3D, p: Vector3) -> bool:
	if cam == null:
		return true
	var h := p + Vector3(0, 1.0, 0)
	if cam.global_position.distance_to(h) > 70.0 or not (cam.is_position_in_frustum(h) or cam.is_position_in_frustum(h + Vector3(0, 0.8, 0))):
		return true
	for y: float in [0.6, 1.65]:
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p + Vector3(0, y, 0), 1)).is_empty():
			return false
	return true


## Bozgunda yolunun ucuna varana yeni parça: önce iç sura (alçak z), oradan surun dibi boyunca oyuncudan uzağa.
## Boş yer bulunamazsa false (aynı yolda koşmayı sürdürür, sonraki uçta yeniden denenir).
func _kac(r: Kosan, p: Vector3, pp: Vector3) -> bool:
	var ic := p.z <= area.position.y + 2.5
	var kac := 1.0 if pp.x == INF or p.x >= pp.x else -1.0
	for i in 5:
		var b: Vector3
		if ic:
			b = Vector3(p.x + kac * _rng.randf_range(7.0, 18.0) * (1.0 if i < 4 else -1.0), 0, area.position.y + _rng.randf_range(0.0, 2.2))
		else:
			b = Vector3(p.x + _rng.randf_range(-3.0, 9.0) * kac, 0, area.position.y + _rng.randf_range(0.0, 1.8))
		b.x = clampf(b.x, area.position.x, area.end.x)
		var a := Vector3(p.x, 0, p.z)
		if a.distance_to(b) < 2.0:
			continue
		var ys := _clear_line(a, b)
		if ys.is_empty():
			continue
		_segs.append([a, b, ys, a.distance_to(b), -1, -1])
		r.seg = _segs.size() - 1
		r.t = 0.0
		r.yon = 1.0
		r.durak = -1
		return true
	return false


## Kameranın çevresinde rastgele bir yön: bağırış hep başka taraftan gelir
func _cevre_yeri() -> Vector3:
	var kam := get_viewport().get_camera_3d()
	var y := kam.global_position if kam else Vector3.ZERO
	return y + Vector3(_rng.randf_range(14.0, 22.0), 1.0, 0.0).rotated(Vector3.UP, _rng.randf() * TAU)


## Kargaşanın sesi: uzaktan narası, kılıç şakırtısı, bağırış, düşenin çığlığı; şehrin çanları
func _sounds(delta: float) -> void:
	_cry_t -= delta
	if _cry_t <= 0.0:
		_cry_t = _rng.randf_range(2.2, 5.5)
		var pick := _rng.randi() % 4
		Audio.sfx_at(["war_cry", "heave_shout", "sword_clash", "fall_scream"][pick], _cevre_yeri(), [-9.0, -7.0, -8.0, -13.0][pick], _rng.randf_range(0.88, 1.12))
	if bells:
		_bell_t -= delta
		if _bell_t <= 0.0:
			_bell_t = _rng.randf_range(9.0, 16.0)
			Audio.sfx("church_bell", -21.0, _rng.randf_range(0.78, 0.92))


## Durağa vardı: geldiği yöne en uyan yoldan sürdürür (geri dönmez). Çıkmazsa false
func _surdur(r: Kosan, geri := false) -> bool:
	if r.durak < 0:
		return false
	var on := _seg_yon(_segs[r.seg], r.yon)
	var top := 0.0
	var agir := PackedFloat32Array()
	var komsu: Array = _komsu[r.durak]
	for k: Array in komsu:
		var w := 0.0
		if geri:
			w = 1.0 if k[0] != r.seg else 0.15
		elif k[0] != r.seg:
			w = maxf(_seg_yon(_segs[k[0]], k[1]).dot(on) + 0.25, 0.0)
			w = w * w
		if _rout:      # bozgunda dışarı, gediğe doğru koşan olmaz
			w *= 0.02 if (_durak[k[2]] as Vector3).z > _durak[r.durak].z + 1.5 else 1.0
		agir.append(w)
		top += w
	if top <= 0.0001:
		return false
	var z := _rng.randf() * top
	for i in komsu.size():
		z -= agir[i]
		if z <= 0.0 and agir[i] > 0.0:
			_yola(r, komsu[i])
			return true
	return false


func _solukla(r: Kosan, i: int, sn: Vector2) -> void:
	r.bekle = _rng.randf_range(sn.x, sn.y)
	r.comel = _rng.randf() < 0.55 or _rout
	r.bakis = _rng.randf_range(-0.7, 0.7)      # dış sura bakar
	if r.durak >= 0:
		_dolu[r.durak] = i


## Koşanın bir adımı (kosu_agi.gd saniyede on kez sorar)
func _step(i: int, delta: float) -> void:
	var r := _run[i]
	if r.gitti:
		return
	if r.yat:      # düştü, kalkmıyor
		agi.koy(i, r.yer, 0.0, "dus")
		return
	var cam := _kam if is_instance_valid(_kam) else null
	if r.gorunur != _active:
		# Katılma/çekilme yalnız oyuncunun görmediği yerde (gözünün önünde belirip kaybolmasın)
		var here := _seg_point(_segs[r.seg], r.t)
		if not _active:
			here = agi.yer(i)
		var h := here + Vector3(0, 1.0, 0)
		if cam == null or not cam.is_position_in_frustum(h) or cam.global_position.distance_to(h) > 70.0:
			r.gorunur = _active
			agi.gizle(i, not _active)
			if _active:
				var on := _seg_yon(_segs[r.seg], r.yon)
				agi.isinla(i, here, atan2(on.x, on.z))
	if not r.gorunur:
		r.t = fmod(r.t + delta * 0.05, 1.0)
		return
	if r.bekle > 0.0:
		r.bekle -= delta
		agi.koy(i, r.yer, r.bakis, "comel" if r.comel else "dur")
		if r.bekle > 0.0:
			return
		if _dolu.get(r.durak, -1) == i:
			_dolu.erase(r.durak)
		if not _surdur(r):
			_surdur(r, true)
	var s: Array = _segs[r.seg]
	var acik: float = agi.serbest(i)
	r.tikali = r.tikali + delta if acik < 0.15 else 0.0
	if r.tikali > 0.6 and not _rout and int(s[4]) >= 0:      # önü kapandı, açılmıyor: geri döner, başka yoldan gider
		r.tikali = -1.2
		r.yon = -r.yon
		r.durak = s[5 if r.yon > 0.0 else 4]
		# İstenen yeri kalabalığın öbür yanında kalmıştı: dönen onu yine karşısında buluyor, herkes yerinde bekliyordu. Durduğu yerden döner
		var g: Vector3 = agi.yer(i)
		var a := Vector2(s[0].x, s[0].z)
		var ab := Vector2(s[1].x, s[1].z) - a
		r.t = clampf((Vector2(g.x, g.z) - a).dot(ab) / maxf(ab.length_squared(), 0.01), 0.02, 0.98)
	r.t += r.yon * r.hiz * delta * acik / float(s[3])
	if r.t >= 1.0 or r.t <= 0.0:
		r.t = clampf(r.t, 0.0, 1.0)
		var dur := true
		if _rout:
			# Bozgun: iç sura varan, oyuncu görmüyorsa kapıdan çıkmış sayılır; görüyorsa sur dibinden koşmayı sürdürür
			var g: Vector3 = agi.yer(i)
			var uc := _seg_point(s, r.t)
			if uc.z <= area.position.y + 2.5 and _gorulmez(cam, g):
				r.gitti = true
				agi.gizle(i, true)
				return
			dur = not _kac(r, uc, _pp) and not _surdur(r)
		elif r.durak >= 0 and not _gecit[r.durak] and not _dolu.has(r.durak) and _rng.randf() < SOLUK:
			_solukla(r, i, Vector2(1.6, 5.0))
			dur = false
		else:
			dur = not _surdur(r)
		if dur and not _rout and r.durak >= 0 and (_gecit[r.durak] or _dolu.has(r.durak)):      # çıkmazda durulacak yer yok ya da dolu: hemen döner
			dur = not _surdur(r, true)
		if dur:      # çıkmaz: durur, soluklanır, sonra başka yola döner
			_solukla(r, i, Vector2(1.2, 3.0))
		if r.bekle > 0.0:
			r.yer = _yan_yer(s, r)
			agi.koy(i, r.yer, r.bakis, "comel" if r.comel else "dur")
			return
		s = _segs[r.seg]
	r.yer = _yan_yer(s, r)
	if _rout and _dusen < DUSEN and (_pp.x == INF or _pp.distance_to(r.yer) > 4.0) and _rng.randf() < delta * 0.012:
		_dusen += 1
		r.yat = true
		agi.vur(i)
	agi.koy(i, r.yer, 0.0, "kac" if _rout or r.sivil else "kos")


## Koşanın yolundaki yeri: yolunun sağından (serit); orası doluysa çizginin üstünden
func _yan_yer(s: Array, r: Kosan) -> Vector3:
	var p := _seg_point(s, r.t)
	var on := _seg_yon(s, r.yon)
	var q := p + Vector3(-on.z, 0, on.x) * r.serit
	return p if _yasak(q.x, q.z) else q


## Koşanlar sahneye katılır (true) ya da çekilir (false): oyuncunun görmediği yerde, birer birer.
func set_active(on: bool) -> void:
	_active = on


## Bozgun: herkes iç sura (alçak z) doğru, daha hızlı koşar; yolu iç sura varmayan ucunda yeni yol bulur (_kac).
func rout() -> void:
	_rout = true
	for r in _run:
		var s: Array = _segs[r.seg]
		var ic: float = 1.0 if (s[1] as Vector3).z < (s[0] as Vector3).z else -1.0
		if ic != r.yon:
			r.yon = ic
			r.durak = s[5 if ic > 0.0 else 4]
		r.hiz *= 1.25
		r.bekle = minf(r.bekle, _rng.randf_range(0.0, 0.8))


# ---------------------------------------------------------------- yerinde kalanlar

var _static_n := 0

## Yaralının başında diz çökmüş arkadaşı, kalkanın altına sinmiş üçlü, dua eden rahip ve kadınlar, ayakta bekleyen
## yedekler. Yerleri kapsülle denenir; oyuncu içlerinden geçmez (block_pts).
func _make_static() -> void:
	var items: Array = []
	# Döngülü olanlar (kalkanın altına bölükçe çöküp kalkanlar, yük kaldıranlar) donuk durmaz: PoseCrew
	var crew := PoseCrew.new(seed + 5)
	add_child(crew)
	var tries := 0
	while _static_n < n_static and tries < n_static * 30:
		tries += 1
		var c := Vector3(_rng.randf_range(area.position.x + 1.0, area.end.x - 1.0), 0, _rng.randf_range(area.position.y + 0.4, area.end.y - 0.4))
		if absf(c.x) < static_clear_x:
			continue
		var kind := _rng.randi() % 5
		var spots: Array = _vignette(kind, c)
		var ok := true
		var placed: Array = []
		for sp: Array in spots:
			var p: Vector3 = sp[0]
			var y := _spot_y(p, float(sp[3]))
			if is_nan(y):
				ok = false
				break
			placed.append([p + Vector3(0, y, 0), sp[1], sp[2], sp[3]])
		if not ok:
			continue
		for pl: Array in placed:
			var xf: Transform3D = pl[1]
			xf.origin = (pl[0] as Vector3) + xf.origin
			var spec: Dictionary = pl[2]
			if spec.has("cycle"):
				crew.add(xf, spec, spec["cycle"], tries if spec["cycle"] == "cover" else -1)
			else:
				items.append([xf, spec])
			_people.append(pl[0])
			_obst.append([pl[0], pl[3]])
			block_pts.append(pl[0])
			_static_n += 1
	if not items.is_empty():
		# Katı değil (bkz. block_pts): katı gövdenin üstünü başka kişilerin zemin ışını zemin sanıyordu
		Crowd.place(self, items, true, false, null, "saf")      # çarpışma
	crew.build()


## Bir küme: [[yer (y'siz), yerel dönüşüm (yükseklik farkı kökende), spec, yarıçap], ...]
func _vignette(kind: int, c: Vector3) -> Array:
	var yaw := _rng.randf() * TAU
	var b := Basis(Vector3.UP, yaw)
	var i := _rng.randi()
	match kind:
		0:
			# Yerde yatan yaralı, başında diz çökmüş arkadaşı. Yaralı DURUŞ "sirt_uzan" ile eklemlerinden yatar (kökü dik;
			# eskiden ayakta kalıp bütün hâlde yatırılıyordu: kaskatı kukla)
			var lie := Transform3D(b, Vector3.ZERO)
			var kneel := Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), Vector3.ZERO)
			return [[c, lie, {"side": "B", "coat": Crowd.BYZ_COATS[i % 6], "arm": "", "pose": "sirt_uzan"}, 1.0],
				[c + b * Vector3(0.9, 0, 0.2), kneel, {"side": "B", "coat": Crowd.BYZ_COATS[(i + 2) % 6], "arm": "", "pose": "crouch"}, 0.45]]
		1:
			# Ok yağmurunda kalkanın altına sinen üçlü: yağmur dinince doğrulup bakar, yeni yağmurda yine çöker
			var out: Array = []
			for k in 3:
				out.append([c + b * Vector3((k - 1) * 0.85, 0, (k % 2) * 0.5), Transform3D(Basis(Vector3.UP, yaw + _rng.randf_range(-0.3, 0.3)), Vector3.ZERO),
					{"side": "B", "coat": Crowd.BYZ_COATS[(i + k) % 6], "arm": "spear_shield", "pose": "crouch", "cycle": "cover"}, 0.45])
			return out
		2:
			# Dua eden rahip ve iki kadın (başları eğik)
			return [[c, Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO), {"side": "C", "coat": Color("1e1e22"), "hat": "kamelaukion", "pose": "bow"}, 0.45],
				[c + b * Vector3(-0.8, 0, 0.6), Transform3D(Basis(Vector3.UP, yaw + 0.3), Vector3.ZERO), {"side": "C", "coat": CIV_COATS[1], "hat": "", "pose": "bow"}, 0.45],
				[c + b * Vector3(0.8, 0, 0.6), Transform3D(Basis(Vector3.UP, yaw - 0.3), Vector3.ZERO), {"side": "C", "coat": CIV_COATS[4], "hat": "", "pose": "bow"}, 0.45]]
		3:
			# Gediğe gidecek yedekler (dış sura bakar): ok yağmurunda hep birlikte kalkanın altına çöker, biri yük (ok demeti)
			# kaldırıp indirir (eskiden dördü donuk dikiliyordu)
			var out: Array = []
			var face := Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4))
			for k in 4:
				var carry := k == 3
				out.append([c + face * Vector3((k % 2) * 1.0 - 0.5, 0, -floorf(k / 2.0) * 1.1), Transform3D(face * Basis(Vector3.UP, _rng.randf_range(-0.35, 0.35)), Vector3.ZERO),
					{"side": "B", "coat": Crowd.BYZ_COATS[(i + k) % 6], "arm": "" if carry else "spear_shield", "pose": "", "cycle": "pass" if carry else "cover"}, 0.45])
			return out
		_:
			# Yerde yatan ölü (üstü örtülmemiş). Kökü ayağında: 0,85 m geri alınır ki beden denenen yerin (c, 1 m) ortasında
			# kalsın; eskiden başı duvarın, yığının içine girebiliyor, koşanlar üstünden geçiyordu
			var lie := Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.13, 0) + b * Vector3(0, 0, -0.85))
			return [[c, lie, {"side": "B", "coat": Crowd.BYZ_COATS[(i + 4) % 6], "arm": "", "pose": "dead"}, 1.0]]


## Bir kişilik yerin zemini: yarıçap içinde kapsül boş, insan yok, zemin düz (≤ 1,2 m yükseklikte). Yoksa NAN.
func _spot_y(p: Vector3, rad: float) -> float:
	var space := get_world_3d().direct_space_state
	for av: Array in avoid:
		var c: Vector3 = av[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < float(av[1]) + rad:
			return NAN
	for pp in _people:
		if Vector2(p.x - pp.x, p.z - pp.z).length() < 0.55 + rad:
			return NAN
	for ob: Array in _obst:
		var oc: Vector3 = ob[0]
		if Vector2(p.x - oc.x, p.z - oc.z).length() < float(ob[1]) + rad + 0.15:
			return NAN
	for s: Array in _segs:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var q2 := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		if q2.distance_to(Vector2(p.x, p.z)) < 0.9 + rad:
			return NAN      # koşu yolunun üstüne kimse oturmasın
	for ln: Array in _lanes:
		var a: Vector3 = ln[0]
		var b: Vector3 = ln[1]
		var q3 := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		if q3.distance_to(Vector2(p.x, p.z)) < float(ln[2]) + rad:
			return NAN
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, 4.0, p.z), Vector3(p.x, -3.0, p.z))
	var hit := space.intersect_ray(ray)
	if hit.is_empty():
		return NAN
	var y: float = hit["position"].y
	if y > 1.2:
		return NAN
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = maxf(0.3, rad)
	cap.height = maxf(1.3, cap.radius * 2.0 + 0.1)
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, y + 0.35 + cap.height * 0.5, p.z))
	if not space.intersect_shape(q, 1).is_empty():
		return NAN
	return y
