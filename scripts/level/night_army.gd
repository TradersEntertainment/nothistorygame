class_name NightArmy
extends Node3D
## Gece hücumunun ovası (Bölüm 30/30o, Blakherna; başka sur önlerine de konabilir): sahnenin "büyük gece hücumu"
## olarak okunması için oynanış alanının ötesini dolduran ordu.
##   · bölükler: sancaklı, mızraklı ve kalkanlı asker blokları (8–12 × 4–6), her birinde meşaleler
##   · dalgalar: sura koşan askerler (dört karelik koşu: adım, geçiş, adım, geçiş; hafif sekme). Beşte birinin sağ
##     elinde başının üstünde meşale (sap ve alev; eskiden sapsız, başın yanında süzülen sarı bir küreydi). Sur
##     dibine varan çömelip bir süre bekler, sonra geri çekilip yeniden koşar. İki uç da görünmüyorsa ovanın gerisinde
##     belirir; görünüyorsa kendi yolundan geri koşar (eskiden oyuncunun gözü önünde bir karede yok oluyordu)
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

var ates_bos: Array = []      # Rect2: arkadaki büyük ateşlerin düşmeyeceği yer (lağım kuyusunun ağzı)
var _run: Array = []          # [from, to, speed, phase(0..1), bekleme(sn; >0 sur dibinde çömelmiş), yön (1 sura, −1 geri), dönüş açısı]
## [[ağ: a, m, b, çömelik], [indeks], meşaleli, [düğüm…]]. Sıkı yerleşim (PoseCrew gibi): kişi yalnız kendi pozunun ağında,
## ilk visible_instance_count yuvada; boş ağ çizilmez. Eskiden herkes dört ağda birden çiziliyordu (üçü 1 mm'ye küçük, y −200'de).
var _sets: Array = []
var _flames: MultiMeshInstance3D
var _glows: MultiMeshInstance3D
var _flame_of := {}           # koşan → meşale örneği
var _tip := Vector3(0.3, 2.2, 0.35)     # meşalenin ucu (koşanın yerelinde; ilk kurulumda modelden okunur)
var _tip_crouch := Vector3(0.3, 1.0, 0.5)
var _hidden := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -200, 0))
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
		_run.append([from, to, rng.randf_range(3.0, 4.6), rng.randf(), 0.0, 1.0, atan2(to.x - from.x, to.z - from.z)])
		var torch := i % 5 == 0
		var k := (i % COATS.size()) * 2 + (1 if torch else 0)
		if not groups.has(k):
			groups[k] = []
		(groups[k] as Array).append(i)
	_tip = _torch_tip("run_ta", _tip)
	_tip_crouch = _torch_tip("crouch", _tip_crouch)
	var pisecek: Array = []      # HIZ: koşu pozları topluca pişer (Crowd.toplu)
	for k: int in groups:
		for pose: String in (["run_ta", "run_tm", "run_tb", "crouch"] if k % 2 == 1 else ["run_a", "run_m", "run_b", "crouch"]):
			pisecek.append(Crowd.ottoman.bind(COATS[k / 2], HATS[k / 2], "torch" if k % 2 == 1 else "spear", pose))
	Crowd.toplu(pisecek)
	for k: int in groups:
		var ids: Array = groups[k]
		var torch: bool = k % 2 == 1
		var c: Color = COATS[k / 2]
		var h: String = HATS[k / 2]
		var xs: Array = []
		for i in ids:
			xs.append(_hidden)
		var meshes: Array = []
		var dugum: Array = []
		var poses: Array = ["run_ta", "run_tm", "run_tb", "crouch"] if torch else ["run_a", "run_m", "run_b", "crouch"]
		for pose in poses:
			var om := Crowd.ottoman(c, h, "torch" if torch else "spear", pose)
			var mi := Scenery.scatter(self, om, xs, [], Crowd.mat_for(om))
			mi.multimesh.visible_instance_count = 0
			mi.multimesh.custom_aabb = _alan_kutusu()
			mi.visible = false
			meshes.append(mi.multimesh)
			dugum.append(mi)
		_sets.append([meshes, ids, torch, dugum])
	var fx: Array = []
	for i in runners:
		if i % 5 == 0:
			_flame_of[i] = fx.size()
			fx.append(_hidden)
	_flames = Flame.scatter_flames(self, fx, 1.4)
	_glows = Flame.scatter_glows(self, fx, 0.5)
	# Görünürlük kutusu bütün koşu alanı (ilk dönüşümler gizli noktada: kutu oradan hesaplanınca alevler hep kırpılıyordu)
	var box := _alan_kutusu()
	_flames.multimesh.custom_aabb = box
	_glows.multimesh.custom_aabb = box


## Meşalenin ucu koşanın yerelinde: aynı pozdaki bir askerden okunur (kol pozu üç karede de aynı)
func _torch_tip(pose: String, fallback: Vector3) -> Vector3:
	var s := Soldier.new(COATS[0], "stand", HATS[0])
	add_child(s)
	s.equip("torch")
	Crowd._pose(s, pose)
	var tip := s.find_child("TorchTip", true, false) as Node3D
	var at := s.to_local(tip.global_position) if tip else fallback
	s.free()
	return at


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


func _process(delta: float) -> void:
	_t += delta
	var kam := get_viewport().get_camera_3d()
	for grp: Array in _sets:
		var mms: Array = grp[0]
		var ids: Array = grp[1]
		var say := [0, 0, 0, 0]
		for j in ids.size():
			var i: int = ids[j]
			var r: Array = _run[i]
			var from: Vector3 = r[0]
			var to: Vector3 = r[1]
			var length := from.distance_to(to)
			var hold: float = r[4]
			var frame := 0
			var p: Vector3
			var ph: float = r[3]
			if hold > 0.0:
				# Sur dibinde çömelmiş bekler; süre dolunca ya ovanın gerisinden yeniden koşar ya da (bakan varsa) geri çekilir
				hold -= delta
				r[4] = hold
				p = to
				frame = 3
				if hold <= 0.0:
					if not _cekiliyor and _gorulmez(kam, to_global(to)) and _gorulmez(kam, to_global(from + Vector3(0, float(ground.call(from.x, from.z)), 0))):
						r[3] = 0.0
					else:
						r[5] = -1.0
			else:
				ph += float(r[5]) * delta * float(r[2]) / maxf(length, 1.0)
				if ph >= 1.0:
					ph = 1.0
					r[4] = rng.randf_range(3.0, 9.0)
				elif ph <= 0.0 and float(r[5]) < 0.0:
					ph = 0.0
					if not _cekiliyor:
						r[5] = 1.0
				r[3] = ph
				p = from.lerp(to, ph)
				var cyc := fmod(ph * length * 0.9 + float(i) * 0.37, 1.0)
				frame = [0, 1, 2, 1][int(cyc * 4.0) % 4]
				p.y += 0.05 * absf(sin(cyc * TAU))
				if _cekiliyor and ph <= 0.0:
					frame = 3
			p.y += ground.call(p.x, p.z)
			var yuz := atan2(to.x - from.x, to.z - from.z) + (PI if float(r[5]) < 0.0 and float(r[3]) > 0.0 else 0.0)
			r[6] = rotate_toward(float(r[6]), yuz, 7.0 * delta)
			var xf := Transform3D(Basis(Vector3.UP, float(r[6])), p)
			(mms[frame] as MultiMesh).set_instance_transform(int(say[frame]), xf)
			say[frame] += 1
			if _flame_of.has(i):
				var tp := xf * (_tip if frame != 3 else _tip_crouch)
				var fl: int = _flame_of[i]
				_flames.multimesh.set_instance_transform(fl, Transform3D(Basis.from_scale(Vector3(0.3, 0.52, 0.3)), tp))
				_glows.multimesh.set_instance_transform(fl, Transform3D(Basis.from_scale(Vector3.ONE * 1.1), tp + Vector3(0, 0.16, 0)))
		for m in mms.size():
			var mm := mms[m] as MultiMesh
			if mm.visible_instance_count != int(say[m]):
				mm.visible_instance_count = int(say[m])
				((grp[3] as Array)[m] as Node3D).visible = int(say[m]) > 0
