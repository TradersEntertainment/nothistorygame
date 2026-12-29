class_name NightArmy
extends Node3D
## Gece hücumunun ovası (Bölüm 30/30o, Blakherna; başka sur önlerine de konabilir): sahnenin "büyük gece hücumu"
## olarak okunması için oynanış alanının ötesini dolduran ordu.
##   · bölükler: sancaklı, mızraklı ve kalkanlı asker blokları (8–12 × 4–6), her birinde meşaleler
##   · dalgalar: ovadan birlikte kalkıp sura koşan bölükler (npc/kosu_agi.gd: herkes kendi adımında, gerçek koşu hareketiyle, kimse
##     kimsenin ve oyuncunun içinden geçmez). Bir dalga ovada saf tutar, narayla kalkar, sur dibinde kalkanın altına çömelir, sonra
##     bozulur: kendi yolundan geri koşar, arkasına bakar, tökezler, yerinde toplanır ve yeniden kalkar. Dalgalar art arda kalkar:
##     ovada her an hücum eden, geri kaçan ve toplanan vardır. Beşte birinin elinde meşale. Surdan atılan okla kimi yolda düşer.
##     dalga_kalkti(orta, sayı) işareti ve kaldir() ile bölüm müziğe, söze bağlayabilir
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
var bolukten := 3             # bölüklerden bu kadarı yerinde beklemez, dalga olup sura koşar (kişi sayısı aynı kalır)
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
## Bir dalgada aynı ocaktan ama ayrı adamlar koşar: [model, silah] (hepsi birden ~11 figür)
const OCAK := [
	[["asker_yeniceri", "kilic_kalkan"], ["asker_yeniceri_mavi", "mizrak"], ["asker_yeniceri_yesil", "kilic_kalkan"], ["asker_yeniceri", "mizrak"]],
	[["azap3a", "mizrak"], ["azap3c", "mizrak"], ["osm_sarikli_er", "mizrak"], ["azap3b", "kilic"]],
	[["sipahi", "mizrak"], ["osm_kalpak", "kilic_kalkan"], ["azap3b", "kilic"], ["sipahi", "mizrak"]]]
const MESALE := [["asker_yeniceri", "mesale"], ["azap3a", "mesale"], ["osm_sarikli_er", "mesale"]]
const DALGA_KISI := 34
const TOPLANMA := Vector2(3.0, 6.0)      # sn: yerinde saf tutma
const DIPTE := Vector2(5.0, 10.0)        # sn: sur dibinde kalkanın altında
const KALKIS := 3.4           # sn: art arda iki dalganın kalkışı arasında en az

signal dalga_kalkti(orta: Vector3, sayi: int)

enum {TOPLAN, HUCUM, DIP, GERI}


class Kosan:
	var bas := Vector3.ZERO     # ovadaki yeri
	var dip := Vector3.ZERO     # sur dibindeki yeri
	var boy := 1.0
	var hiz := 4.4
	var ph := 0.0               # 0 ovada, 1 sur dibinde
	var gec := 0.0              # sn: emirden sonra bu kadar geç kalkar
	var yatan := 0.0            # sn: > 0 vurulmuş
	var dalga := 0
	var sira := 0               # yolunda kaçıncı (0 en önde)


class Dalga:
	var kisi := PackedInt32Array()
	var evre := TOPLAN
	var sure := 0.0
	var orta := Vector3.ZERO


var _run: Array[Kosan] = []
var _dalga: Array[Dalga] = []
var _dalga_t := 0.0           # dalgalara bakma aralığı
var _kalkis_t := 0.0
var _bak_t := 0.0
var _kapali := PackedByteArray()      # 0,5 m'lik kareler: bölük, siper, ateş, mehter, kule, sur (koşanın gövdesi girmez)
var _kapali_en := 0
var _kapali_o := Vector2.ZERO
var agi: Node3D               # koşanlar (kosu_agi.gd); numarası _run'daki sırası
var _yatan := 0
var _lights: Array = []
var _t := 0.0


func build() -> void:
	rng.seed = seed_value
	_o = global_position
	var mc := _mehter_yeri()
	engel.append(Rect2(mc.x - 5.4, mc.z - 4.6, 10.8, 9.2))
	var boluk := blocks
	blocks = maxi(blocks - bolukten, 0)
	_dalga_yerleri(runners + (boluk - blocks) * 48)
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
		if _engelde(Rect2(c.x - 9.6, c.z - 5.2, 19.2, 10.0)) or _koridor.any(func(r: Rect2) -> bool: return r.intersects(Rect2(c.x - 9.6, c.z - 6.0, 19.2, 11.0))):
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


## Dalgaların ovadaki yerleri. Önce sura dek açık koşu yolları bulunur (siperlerin, bölüklerin, ateşlerin arasından, 1-1,4 m arayla); her dalga yan
## yana sekiz dokuz yolu alır, bir yolda dört beş kişi art arda koşar: kimsenin yolu kimseninkiyle kesişmez, siperin yanında sıkışılmaz.
## Bölükler sonra, bu koridorların dışına kurulur
var _koridor: Array = []      # Rect2 (x, z)

func _dalga_yerleri(kisi: int) -> void:
	var yollar := PackedFloat32Array()
	var x := field.position.x + 1.0
	while x < field.end.x - 1.0:
		var serit := Rect2(x - 0.5, wall_z + 1.0, 1.0, field.position.y + 26.0 - wall_z)
		if _free_x(x) and not engel.any(func(e: Rect2) -> bool: return e.intersects(serit)):
			yollar.append(x)
			x += rng.randf_range(1.0, 1.4)
		else:
			x += 0.25
	var n := maxi(1, roundi(float(kisi) / DALGA_KISI))
	var en := clampi(yollar.size() / n, 1, 9)
	for i in n:
		var d := Dalga.new()
		var ilk := int(float(i) * yollar.size() / n)
		var z := field.position.y + rng.randf_range(8.0, 15.0) + (7.0 if i % 2 else 0.0)
		var sag := yollar[mini(ilk + en, yollar.size()) - 1]
		d.orta = Vector3((yollar[ilk] + sag) * 0.5, 0, z + 3.0)
		_koridor.append(Rect2(yollar[ilk] - 1.0, wall_z + 1.0, sag - yollar[ilk] + 2.0, z + 11.0 - wall_z))
		var kay := PackedFloat32Array()      # yolun safı biraz ileride ya da geride: cetvelle dizilmiş durmaz
		var hiz := PackedFloat32Array()
		for y in en:
			kay.append(rng.randf_range(0.0, 1.4))
			hiz.append(rng.randf_range(4.1, 4.8))
		for j in DALGA_KISI:
			var k := Kosan.new()
			var y := j % en
			var sira := j / en
			var tx := yollar[ilk + y] + rng.randf_range(-0.12, 0.12)
			k.dalga = _dalga.size()
			k.sira = sira
			k.hiz = hiz[y] + rng.randf_range(-0.12, 0.12)
			k.bas = Vector3(tx, 0, z + kay[y] + sira * 1.7 + rng.randf_range(-0.25, 0.25))
			var dip := wall_z + 1.35 + sira * 1.05 + rng.randf_range(-0.12, 0.12)
			for t: float in towers:
				if absf(tx - t) < TOWER_HALF + 0.6:
					dip = maxf(dip, wall_z + tower_out + 0.8 + sira * 1.05)
			k.dip = Vector3(tx, 0, dip)
			d.kisi.append(_run.size())
			_run.append(k)
		_dalga.append(d)


func _runners() -> void:
	_kapali_kur()
	agi = KosuAgi.new()
	agi.name = "Kosanlar"
	agi.alev = 1.4
	add_child(agi)
	for i in _run.size():
		var r := _run[i]
		r.boy = maxf(r.bas.distance_to(r.dip), 1.0)
		var ocak: Array = OCAK[r.dalga % OCAK.size()]
		var f: Array = MESALE[r.dalga % OCAK.size()] if i % 5 == 0 else ocak[(i + r.sira) % ocak.size()]
		agi.ekle({"model": f[0], "silah": f[1], "ton": (i * 5 + i / 7) % 6})
	# Sahne açılınca hücum sürüyordur: dalgalar ayrı evrelerden başlar
	for i in _dalga.size():
		var d := _dalga[i]
		d.evre = [HUCUM, GERI, TOPLAN, DIP][i % 4]
		d.sure = rng.randf_range(1.0, 6.0)
		var ph: float = [rng.randf_range(0.05, 0.6), rng.randf_range(0.3, 0.9), 0.0, 1.0][i % 4]
		for no in d.kisi:
			_run[no].ph = clampf(ph + (rng.randf_range(-0.04, 0.04) if ph > 0.0 and ph < 1.0 else 0.0), 0.0, 1.0)
	agi.zemin = _zemin_dunya
	agi.yasak = _yasak
	agi.kur()
	agi.adimla = _kosan_adim


func _kapali_kur() -> void:
	_kapali_o = Vector2(field.position.x - 6.0, wall_z - 1.0)
	_kapali_en = ceili((field.size.x + 12.0) * 2.0)
	var boy := ceili((field.end.y + 6.0 - _kapali_o.y) * 2.0)
	_kapali.resize(_kapali_en * boy)
	var l: Array = engel.duplicate()
	l.append(Rect2(_kapali_o.x, _kapali_o.y, field.size.x + 12.0, 1.5))      # surun yüzü
	for t: float in towers:
		l.append(Rect2(t - TOWER_HALF, wall_z, TOWER_HALF * 2.0, tower_out + 0.3))
	for e0: Rect2 in l:
		var e := e0.grow(0.15)
		for x in range(maxi(0, floori((e.position.x - _kapali_o.x) * 2.0)), mini(_kapali_en, ceili((e.end.x - _kapali_o.x) * 2.0))):
			for z in range(maxi(0, floori((e.position.y - _kapali_o.y) * 2.0)), mini(boy, ceili((e.end.y - _kapali_o.y) * 2.0))):
				_kapali[z * _kapali_en + x] = 1


## Dünya koordinatı bu düğümün yereline (ova döndürülmüş kurulmaz: yalnız yeri kayabilir)
func _yasak(x: float, z: float) -> bool:
	var i := int((x - _o.x - _kapali_o.x) * 2.0)
	var j := int((z - _o.z - _kapali_o.y) * 2.0)
	if i < 0 or j < 0 or i >= _kapali_en:
		return false
	var no := j * _kapali_en + i
	return no < _kapali.size() and _kapali[no] != 0


var _o := Vector3.ZERO

func _zemin_dunya(x: float, z: float) -> float:
	return float(ground.call(x - _o.x, z - _o.z)) + _o.y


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
	for d in _dalga:
		_emir(d, GERI)


## Dalga kaldırır (n: kaç dalga; en uzun süredir bekleyenler). Bölümün müziği, borusu, sözü buradan hücum başlatır. Dönen: kalkan dalga
func kaldir(n := 1) -> int:
	var say := 0
	for _k in n:
		var iyi: Dalga = null
		for d in _dalga:
			if d.evre == TOPLAN and not _cekiliyor and (iyi == null or d.sure < iyi.sure):
				iyi = d
		if iyi == null:
			break
		_emir(iyi, HUCUM)
		say += 1
	return say


func _emir(d: Dalga, evre: int) -> void:
	d.evre = evre
	d.sure = 0.0
	for no in d.kisi:      # öndekiler önce kalkar, arkadakiler üstlerine yığılmaz
		var r := _run[no]
		r.gec = rng.randf_range(0.0, 0.3) + (0.22 * r.sira if evre == HUCUM else 0.2 * maxf(4 - r.sira, 0.0))
	if evre == HUCUM:
		_kalkis_t = KALKIS
		var g := to_global(d.orta)
		dalga_kalkti.emit(g, d.kisi.size())
		var kam := get_viewport().get_camera_3d()
		if kam != null and kam.global_position.distance_to(g) < 70.0:
			Audio.sfx_at("war_cry", g + Vector3(0, 1.6, 0), -7.0, rng.randf_range(0.9, 1.08))


## Dalgaların evresi: vardı mı, döndü mü, sıra kimde
func _dalgalar(delta: float) -> void:
	_kalkis_t -= delta
	_dalga_t -= delta
	if _dalga_t > 0.0:
		return
	var gecen := 0.3 - _dalga_t
	_dalga_t = 0.3
	var bekleyen := false
	for d in _dalga:
		d.sure += gecen
		match d.evre:
			HUCUM, GERI:
				var hedef := 1.0 if d.evre == HUCUM else 0.0
				var kalan := 0
				for no in d.kisi:
					var r := _run[no]
					if r.yatan <= 0.0 and absf(r.ph - hedef) > 0.001:
						kalan += 1
				if kalan * 8 <= d.kisi.size() or d.sure > 45.0:
					d.evre = DIP if d.evre == HUCUM else TOPLAN
					d.sure = -rng.randf_range(DIPTE.x, DIPTE.y) if d.evre == DIP else -rng.randf_range(TOPLANMA.x, TOPLANMA.y)
			DIP:
				if d.sure >= 0.0:
					_emir(d, GERI)
			TOPLAN:
				bekleyen = bekleyen or d.sure >= 0.0
	if bekleyen and _kalkis_t <= 0.0 and not _cekiliyor:
		var iyi: Dalga = null
		for d in _dalga:
			if d.evre == TOPLAN and (iyi == null or d.sure > iyi.sure):
				iyi = d
		_emir(iyi, HUCUM)


## Koşanın bir adımı (kosu_agi.gd saniyede on kez sorar)
func _kosan_adim(i: int, delta: float) -> void:
	var r := _run[i]
	var d := _dalga[r.dalga]
	if r.yatan > 0.0:
		# Vurulmuş: yerde kalır; bakan yokken ovadaki yerinde bir başkası belirir
		r.yatan -= delta
		if r.yatan <= 0.0:
			var kam := get_viewport().get_camera_3d()
			if _cekiliyor or not _gorulmez(kam, agi.yer(i)) or not _gorulmez(kam, to_global(r.bas)):
				r.yatan = 1.0
			else:
				_yatan -= 1
				r.yatan = 0.0
				r.ph = 0.0
				agi.isinla(i, to_global(r.bas), PI + global_rotation.y, 0.0, 0.0)
				return
		var a: float = float(agi.yonu(i)) - global_rotation.y
		agi.koy(i, agi.yer(i), 0.0, "dus", _egim(to_local(agi.yer(i)), a))
		return
	var hal := "dur"
	var yuz := PI      # sura bakar
	if r.gec > 0.0:
		r.gec -= delta
	elif d.evre == HUCUM or d.evre == DIP:
		if r.ph < 1.0:
			r.ph = minf(r.ph + delta * r.hiz / r.boy * float(agi.serbest(i)), 1.0)
			hal = "kos"
	elif r.ph > 0.0:
		r.ph = maxf(r.ph - delta * r.hiz * 0.95 / r.boy * float(agi.serbest(i)), 0.0)
		hal = "kac"
	if hal == "dur" and (r.ph >= 1.0 or _cekiliyor and i % 3 != 0):
		hal = "comel"
	var p := r.bas.lerp(r.dip, r.ph)
	if hal != "dur" and hal != "comel" and p.z < wall_z + OK_ALANI and r.ph > 0.1 and _yatan < YATAN and rng.randf() < delta * 0.022:
		_yatan += 1
		r.yatan = rng.randf_range(9.0, 20.0)
		agi.vur(i, hal == "kos" and rng.randf() < 0.45)
	agi.koy(i, to_global(p), yuz + global_rotation.y, hal)


## Yamaçta yatan toprağa uyar
func _egim(p: Vector3, a: float) -> float:
	var y := Vector3(sin(a), 0, cos(a)) * 0.8
	return -atan2(float(ground.call(p.x + y.x, p.z + y.z)) - float(ground.call(p.x - y.x, p.z - y.z)), 1.6)


func _process(delta: float) -> void:
	_t += delta
	agi.isle()
	_dalgalar(delta)
