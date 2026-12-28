class_name NightArmy
extends Node3D
## Gece hücumunun ovası (Bölüm 30/30o, Blakherna; başka sur önlerine de konabilir): sahnenin "büyük gece hücumu"
## olarak okunması için oynanış alanının ötesini dolduran ordu.
##   · bölükler: sancaklı, mızraklı ve kalkanlı asker blokları (8–12 × 4–6), her birinde meşaleler
##   · dalgalar: sura koşan askerler (npc/kosu_agi.gd: herkes kendi adımında, gerçek koşu hareketiyle; eskiden dört donuk poz arasında
##     zıplıyorlardı ve pozun modeli başka seçildiğinden koşarken giysileri değişiyordu). Beşte birinin elinde meşale. Sur
##     dibine varan çömelip bir süre bekler, sonra geri çekilip yeniden koşar. İki uç da görünmüyorsa ovanın gerisinde
##     belirir; görünüyorsa kendi yolundan geri koşar, arkasına bakar, tökezler. Surdan atılan okla kimi yolda düşer
##   · arkada büyük ateşler ve mehter (davul, zurna) halkası
## Koşanların yolu bekleyen bölüklerin ve engel dikdörtgenlerinin (siper, okçu, merdiven ayağı) dışından seçilir.
## Koordinatlar ebeveynin yereli: sur x boyunca, dış yüzü z = wall_z, ova +z. field: kalabalığın kurulacağı alan
## (x, z dikdörtgeni). skip: koşanların girmeyeceği x şeritleri (bölümün kendi merdiveni). ground: Callable(x, z) → y.

var field := Rect2(-60.0, 30.0, 120.0, 90.0)
var wall_z := 4.6
var skip: Array = []
var skip_w := 7.0
var ground: Callable = func(_x: float, _z: float) -> float: return 0.0
var blocks := 10
var runners := 120
var seed_value := 1205
var rng := RandomNumberGenerator.new()
## Surdan taşan kulelerin x'leri (yarı genişlik TOWER_HALF, dış yüzü wall_z + tower_out): koşanlar kulenin önünde durur
var towers: Array = []
var tower_out := 5.6
const TOWER_HALF := 4.6
## Koşanların ve bölüklerin girmeyeceği yerler (x, z dikdörtgenleri): çağıran kendi siperlerini, okçularını verir; bölükler ve
## mehter halkası eklenir
var engel: Array = []
const YOL_PAY := 0.55
const GORUS := 40.0          # bundan uzakta karanlık: orada belirip kaybolmak görülmez

const COATS := [Color("d8cfb8"), Color("8a3a2e"), Color("6a5a48"), Color("3e4c68"), Color("b3262d"), Color("2e6a3a")]
const HATS := ["bork", "bork", "turban", "helmet", "bork", "turban"]
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
const OK_ALANI := 34.0       # m: surdan bu kadar uzağa ok düşer (koşanlar burada vurulabilir)
const YATAN := 12            # yerde aynı anda en çok bu kadar ölü kalır

var ates_bos: Array = []      # Rect2: arkadaki büyük ateşlerin düşmeyeceği yer (lağım kuyusunun ağzı)
var _run: Array = []          # [from, to, speed, phase(0..1), bekleme(sn; >0 sur dibinde çömelmiş), yön (1 sura, −1 geri), dönüş açısı, yatış(sn; >0 vurulmuş)]
var agi: Node3D               # koşanlar (kosu_agi.gd); numarası _run'daki sırası
var _yatan := 0
var _lights: Array = []
var _t := 0.0


func build() -> void:
	rng.seed = seed_value
	var mc := _mehter_yeri()
	engel.append(Rect2(mc.x - 5.4, mc.z - 4.6, 10.8, 9.2))
	_blocks()
	_runners()
	_fires()
	# Ordu ekranda değilken koşanlar güncellenmez
	var uyku := SeaBattle.EkranUykusu.new()
	uyku.aabb = _alan_kutusu()
	add_child(uyku)


func _mehter_yeri() -> Vector3:
	var mc := Vector3(field.get_center().x, 0, field.end.y - 18.0)
	mc.y = ground.call(mc.x, mc.z)
	return mc


## Bütün koşu alanı (zemin inip çıktığı için yükseklikte pay var)
func _alan_kutusu() -> AABB:
	return AABB(Vector3(field.position.x - 6.0, -6.0, wall_z - 4.0), Vector3(field.size.x + 12.0, 26.0, field.end.y - wall_z + 8.0))


func _engelde(r: Rect2) -> bool:
	for e: Rect2 in engel:
		if e.intersects(r):
			return true
	return false


## a → b düz yolu engellere değmiyor mu
func _yol_acik(a: Vector3, b: Vector3) -> bool:
	var p := Vector2(a.x, a.z)
	var v := Vector2(b.x, b.z) - p
	for e0: Rect2 in engel:
		var e := e0.grow(YOL_PAY)
		var t0 := 0.0
		var t1 := 1.0
		for k in 2:
			if absf(v[k]) < 0.0001:
				if p[k] < e.position[k] or p[k] > e.end[k]:
					t1 = -1.0
				continue
			var u0: float = (e.position[k] - p[k]) / v[k]
			var u1: float = (e.end[k] - p[k]) / v[k]
			t0 = maxf(t0, minf(u0, u1))
			t1 = minf(t1, maxf(u0, u1))
		if t0 <= t1:
			return false
	return true


func _free_x(x: float, w := 0.0) -> bool:
	for sx: float in skip:
		if absf(x - sx) < skip_w + w:
			return false
	return true


func _blocks() -> void:
	var items: Array = []
	var d := Dressing.new(seed_value + 1)
	d.chunk = 120.0
	var placed: Array = []
	var engel_bolukler: Array = []
	var tries := 0
	while placed.size() < blocks and tries < blocks * 30:
		tries += 1
		var c := Vector3(rng.randf_range(field.position.x + 8.0, field.end.x - 8.0), 0, rng.randf_range(field.position.y + 14.0, field.end.y - 6.0))
		var clash := false
		for q: Vector3 in placed:
			if absf(q.x - c.x) < 18.0 and absf(q.z - c.z) < 12.0:
				clash = true
		if clash or not _free_x(c.x, 9.0) and c.z < field.position.y + 30.0:
			continue
		if _engelde(Rect2(c.x - 9.6, c.z - 5.2, 19.2, 10.0)):
			continue
		placed.append(c)
		var cols := rng.randi_range(8, 12)
		var rows := rng.randi_range(4, 6)
		# Bölüğün kapladığı yer: saflar, önündeki meşaleler, yanındaki sancak
		engel_bolukler.append(Rect2(c.x - cols * 0.75 - 0.9, c.z - rows * 0.75 - 1.4, cols * 1.5 + 1.9, rows * 1.5 + 2.4))
		var k := rng.randi() % COATS.size()
		var arm: String = ["spear", "spear", "sword_shield", "bow"][rng.randi() % 4]
		for i in cols:
			for j in rows:
				# ASCI 44: cetvelle dizilmiş dimdik sıralar değil: hücumu bekleyen kalabalık (saf dağınık, omuzlar başka yöne dönük)
				var p := c + Vector3((i - (cols - 1) * 0.5) * 1.5 + rng.randf_range(-0.42, 0.42) + sin(j * 1.9 + c.x) * 0.35, 0, (j - (rows - 1) * 0.5) * 1.5 + rng.randf_range(-0.42, 0.42) + sin(i * 0.9 + c.z) * 0.5)
				p.y = ground.call(p.x, p.z)
				items.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.42, 0.42)), p),
					{"side": "O", "coat": COATS[(k + (j % 2)) % COATS.size()], "hat": HATS[k], "arm": arm}])
		# Sancak ve iki meşale (önde)
		var fp := c + Vector3(cols * 0.75 + 0.6, 0, -(rows - 1) * 0.75)
		fp.y = ground.call(fp.x, fp.z)
		d.sancak(fp, 6.0, 2.4, 1.6, [Color("b3262d"), Color("2e6a3a"), Color("f0ece0"), Color("c98a3a")][rng.randi() % 4])
		for s: float in [-1.0, 1.0]:
			var tp := c + Vector3(s * cols * 0.6, 0, -(rows - 1) * 0.75 - 1.2)
			tp.y = ground.call(tp.x, tp.z)
			d.cyl(0.04, 2.2, tp + Vector3(0, 1.1, 0), Color("4a3020"), Vector3.ZERO, 5)
			d.glow(Vector3(0.35, 0.55, 0.35), tp + Vector3(0, 2.4, 0), Color("ffb040"))
		if _lights.size() < 8:
			var l := OmniLight3D.new()
			l.light_color = Color("ff9a40")
			l.light_energy = 2.2
			l.omni_range = 16.0
			l.position = c + Vector3(0, 3.0, -(rows - 1) * 0.75)
			l.position.y += ground.call(c.x, c.z)
			add_child(l)
			_lights.append(l)
	engel.append_array(engel_bolukler)
	Crowd.place(self, items, true, true, null, "saf")      # içlerinden yürünmez; hücum düzeni
	Flame.from_glow_boxes(d.build(self))      # meşale ucu sarı kutu değil alev (Dünya 1453 dışında çevrilmiyordu)


func _runners() -> void:
	var groups := {}
	for i in runners:
		var from := Vector3.ZERO
		var to := Vector3.ZERO
		for deneme in 90:
			var x := rng.randf_range(field.position.x + 2.0, field.end.x - 2.0)
			if not _free_x(x):
				continue
			from = Vector3(x + rng.randf_range(-2.0, 2.0), 0, rng.randf_range(field.position.y + 10.0, field.end.y - 10.0))
			var tx := x + rng.randf_range(-1.5, 1.5)
			var stop := wall_z + rng.randf_range(1.5, 3.5)
			for t: float in towers:
				if absf(tx - t) < TOWER_HALF + 0.6:
					stop = wall_z + tower_out + rng.randf_range(0.8, 2.6)
			to = Vector3(tx, 0, stop)
			if _yol_acik(from, to):
				break
			if deneme > 45:      # arkada boş koridor kalmadı: bölüklerin önünden, ovanın ortasından kalkar
				from.z = field.position.y + rng.randf_range(6.0, 12.0)
				if _yol_acik(from, to):
					break
		_run.append([from, to, rng.randf_range(3.0, 4.9), rng.randf(), 0.0, 1.0, atan2(to.x - from.x, to.z - from.z), 0.0])
	agi = KosuAgi.new()
	agi.name = "Kosanlar"
	agi.sahibi = self
	agi.alev = 1.4
	add_child(agi)
	for i in runners:
		var k := i % COATS.size()
		agi.ekle({"side": "O", "coat": COATS[k], "hat": HATS[k], "arm": "torch" if i % 5 == 0 else ["spear", "sword_shield", "spear", "spear", "spear", "spear"][k]})
	agi.kur()
	agi.adimla = _kosan_adim


func _fires() -> void:
	# Arkada büyük ateşler (gerçek ışık birkaçında) ve mehter halkası
	var x := field.position.x + 10.0
	var n := 0
	while x < field.end.x - 10.0:
		var p := Vector3(x + rng.randf_range(-4.0, 4.0), 0, field.end.y - rng.randf_range(2.0, 10.0))
		p.y = ground.call(p.x, p.z)
		if ates_bos.any(func(r: Rect2) -> bool: return r.has_point(Vector2(p.x, p.z))):
			pass
		elif n % 3 == 0:
			Night.campfire(self, p, 1.4)
		else:
			Night.campfire(self, p, 1.9).queue_free()      # odunu, taşı, közü var; gerçek ışık yalnız üçte birinde
		n += 1
		x += rng.randf_range(14.0, 22.0)
	preload("res://scripts/level/mehter.gd").halka(self, _mehter_yeri(), ground)


## Bu nokta oyuncudan görülmez mi: karanlıkta uzakta ya da kadrajın dışında
static func _gorulmez(kam: Camera3D, g: Vector3) -> bool:
	if kam == null or kam.global_position.distance_to(g) > GORUS:
		return true
	var q := g + Vector3.UP
	var yan := kam.global_basis.x * 1.3
	return not (kam.is_position_in_frustum(q) or kam.is_position_in_frustum(q + yan) or kam.is_position_in_frustum(q - yan))


## Hücum bitti (boru): koşanlar geri döner, çıktıkları yere varınca çömelip kalır; bir daha kimse sura koşmaz
var _cekiliyor := false

func geri_cekil() -> void:
	_cekiliyor = true
	for r: Array in _run:
		r[5] = -1.0
		if float(r[4]) > 0.0:
			r[4] = minf(float(r[4]), rng.randf_range(0.1, 2.5))


## Koşanın bir adımı (kosu_agi.gd saniyede on kez sorar)
func _kosan_adim(i: int, delta: float) -> void:
	var r: Array = _run[i]
	var from: Vector3 = r[0]
	var to: Vector3 = r[1]
	var length := from.distance_to(to)
	var hal := "kos" if float(r[5]) > 0.0 else "kac"
	var p: Vector3
	if float(r[7]) > 0.0:
		# Vurulmuş: yerde kalır; bakan yokken yerine arkadan bir başkası koşar
		r[7] = float(r[7]) - delta
		p = from.lerp(to, r[3])
		p.y = ground.call(p.x, p.z)
		if float(r[7]) <= 0.0:
			if _cekiliyor or not _gorulmez(get_viewport().get_camera_3d(), to_global(p)):
				r[7] = 1.0
			else:
				_yatan -= 1
				r[7] = 0.0
				r[3] = 0.0
				r[5] = 1.0
				var b := from
				b.y = ground.call(b.x, b.z)
				agi.isinla(i, to_global(b), _dunya_yonu(r[6]))
				return
		agi.koy(i, to_global(p), _dunya_yonu(r[6]), "dus", _egim(p, r[6]))
		return
	if float(r[4]) > 0.0:
		# Sur dibinde çömelmiş bekler; süre dolunca ya ovanın gerisinden yeniden koşar ya da (bakan varsa) geri çekilir
		r[4] = float(r[4]) - delta
		p = to
		hal = "comel"
		if float(r[4]) <= 0.0:
			var kam := get_viewport().get_camera_3d()
			var bas := from + Vector3(0, float(ground.call(from.x, from.z)), 0)
			if not _cekiliyor and _gorulmez(kam, to_global(to)) and _gorulmez(kam, to_global(bas)):
				r[3] = 0.0
				agi.isinla(i, to_global(bas), _dunya_yonu(r[6]))
				return
			r[5] = -1.0
	else:
		var ph := float(r[3]) + float(r[5]) * delta * float(r[2]) / maxf(length, 1.0)
		if ph >= 1.0:
			ph = 1.0
			r[4] = rng.randf_range(3.0, 9.0)
		elif ph <= 0.0 and float(r[5]) < 0.0:
			ph = 0.0
			if not _cekiliyor:
				r[5] = 1.0
		r[3] = ph
		p = from.lerp(to, ph)
		if _cekiliyor and ph <= 0.0:
			hal = "comel" if i % 3 != 0 else "dur"
		elif p.z < wall_z + OK_ALANI and ph > 0.1 and _yatan < YATAN and rng.randf() < delta * 0.022:
			_yatan += 1
			r[7] = rng.randf_range(9.0, 20.0)
			agi.vur(i, float(r[5]) > 0.0 and rng.randf() < 0.45)
	p.y += ground.call(p.x, p.z)
	var yuz := atan2(to.x - from.x, to.z - from.z) + (PI if float(r[5]) < 0.0 and float(r[3]) > 0.0 else 0.0)
	r[6] = rotate_toward(float(r[6]), yuz, 6.0 * delta)
	agi.koy(i, to_global(p), _dunya_yonu(r[6]), hal)


func _dunya_yonu(a: float) -> float:
	return a + global_rotation.y


## Yamaçta yatan toprağa uyar
func _egim(p: Vector3, a: float) -> float:
	var y := Vector3(sin(a), 0, cos(a)) * 0.8
	return -atan2(float(ground.call(p.x + y.x, p.z + y.z)) - float(ground.call(p.x - y.x, p.z - y.z)), 1.6)


func _process(delta: float) -> void:
	_t += delta
