class_name NightArmy
extends Node3D
## Gece hücumunun ovası (Bölüm 30/30o, Blakherna; başka sur önlerine de konabilir): sahnenin "büyük gece hücumu"
## olarak okunması için oynanış alanının ötesini dolduran ordu.
##   · bölükler: sancaklı, mızraklı ve kalkanlı asker blokları (8–12 × 4–6), her birinde meşaleler
##   · dalgalar: ovadan birlikte kalkıp sura koşan bölükler (npc/kosu_agi.gd: herkes kendi adımında, gerçek koşu hareketiyle, kimse
##     kimsenin ve oyuncunun içinden geçmez). Bir dalga ovada saf tutar, narayla kalkar; üçer üçer taşıdıkları siperin (level/hucum_tasi.gd)
##     ardında koşar, varınca siperi diker, ardına çömelirler: çıplak duvara koşan yoktur, bir siperde en çok üç kişi. Siperine taş ya da ok
##     değen üçlü siperiyle geri çekilir, yerinde toplanır. Dalgalar art arda kalkar. Beşte birinin elinde meşale. Kimi yolda okla düşer.
##     dalga_kalkti(orta, sayı) işareti, kaldir(), tut(), yakin_dalga(), vurul() ile bölüm müziğe, söze bağlar (level/hucum_ani.gd)
##   · eslik(oyuncu): oyuncunun yolundaki dalgalar (yakin_dalga) onunla birlikte ilerler, hızına göre kalkar, çekilirken yanında döner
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
const GORUS := 40.0          # bundan uzakta karanlık: orada belirip kaybolmak görülmez

const COATS := [Color("d8cfb8"), Color("8a3a2e"), Color("6a5a48"), Color("3e4c68"), Color("b3262d"), Color("2e6a3a")]
const HATS := ["bork", "bork", "turban", "helmet", "bork", "turban"]
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
const OK_ALANI := 34.0       # m: surdan bu kadar uzağa ok düşer (koşanlar burada vurulabilir)
const YATAN := 12            # yerde aynı anda en çok bu kadar ölü kalır

var ates_bos: Array = []      # Rect2: arkadaki büyük ateşlerin düşmeyeceği yer (lağım kuyusunun ağzı)
## Bir dalgada aynı ocaktan ama ayrı adamlar koşar: [model, silah] (hepsi birden ~11 figür)
const OCAK := [
	[["azap3a", "mizrak"], ["azap3c", "mizrak"], ["osm_sarikli_er", "mizrak"], ["azap3b", "kilic"]],      # hücuma önce azaplar kalkar, yeniçeri en sona kalır
	[["sipahi", "mizrak"], ["osm_kalpak", "kilic_kalkan"], ["azap3b", "kilic"], ["osm_sarikli_er", "mizrak"]],
	[["asker_yeniceri", "kilic_kalkan"], ["asker_yeniceri_mavi", "mizrak"], ["asker_yeniceri_yesil", "kilic_kalkan"], ["osm_kalpak", "kilic_kalkan"]]]
const MESALE := [["azap3a", "mesale"], ["osm_sarikli_er", "mesale"], ["asker_yeniceri", "mesale"]]
const Tasi := preload("res://scripts/level/hucum_tasi.gd")
const DALGA_KISI := 36
const UCLU := 3               # bir siperin ardındakiler
const SIRA := 4               # bir üçlü yolunda art arda kaç siper
const SIRA_ARA := 1.7         # m: safta iki sıranın arası
const SIPER_ARA := 3.1        # m: sur önünde art arda dikilen iki siperin arası
const KAT_ARA := 13.0         # m: aynı yollardan kalkan ikinci dalganın saf yeri bu kadar geride
const YAKIN_X := 45.0         # m: bölümün kendi yolunun (skip) bu kadar çevresinde dalgalar iki kat sık
const TOPLANMA := Vector2(3.0, 6.0)      # sn: yerinde saf tutma
const DIPTE := Vector2(9.0, 20.0)        # sn: siperin ardında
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
	var siper := 0
	var sira := 0               # yolunda kaçıncı (0 en önde)
	var yan := 0.0              # dönüşte kullandığı açık yolun x'i (gerideki siperlerin yanından)
	var kay := 0.0              # eğik yolda dönüş: geldiği çizginin bu kadar yanından (0: yan'dan)
	var bas0 := Vector3.ZERO    # ovadaki asıl safı (oyuncuyla yürürken bas ilerler)
	var dip0 := Vector3.ZERO    # siperinin ardındaki asıl yeri (yolda dönerse dip kısalır)
	var siner := 0.0            # _t: buna kadar başını eğer (yanına ok iniyor)


class Siper:                    # üç kişi, bir siper: birlikte kalkar, varır, döner
	var kisi := PackedInt32Array()
	var evre := TOPLAN
	var sure := 0.0
	var dalga := 0
	var sira := 0
	var cx := 0.0
	var yer := Vector3.ZERO     # siperin dikileceği yer
	var esli := 0               # ES_*: oyuncuyla birlikte ilerleyen
	var saf_z := 0.0            # oyuncunun yanında yürürken safının gideceği z
	var carp := 1.0             # hız çarpanı
	var toplu := false          # hücumdan döndü: siperini ovaya dikti, ardında bekliyor


class Dalga:
	var kisi := PackedInt32Array()
	var siper := PackedInt32Array()
	var orta := Vector3.ZERO
	var kalkis := 0             # kaç kez kalktı
	var kat := 0                # 0 en öndeki saf
	var once := 0               # büyüğü önce kalkar


var tutuluyor := false        # true: dalgalar kendiliğinden kalkmaz, saf bekler (kaldir() ile kalkar)
var gerilim := 0.0            # 0..1: bekleyen saf öne abanır (işaretten önceki nefes)
var tasi: Node3D              # siperler, merdivenler, sancaklar (level/hucum_tasi.gd)
var _siper: Array[Siper] = []
var _odak := 0.0
var _yakin_say := 0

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
					{"side": "O", "coat": COATS[(k + (j % 2)) % COATS.size()], "hat": HATS[k], "arm": arm, "cosku": true}])      # hücum anı: beklerken coşar (kalabalik_canli.gd)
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


## Dalgaların ovadaki yerleri. Önce sura dek açık koşu yolları bulunur (siperlerin, bölüklerin, ateşlerin arasından); yan yana üç yol bir
## ÜÇLÜ olur, art arda dört üçlü aynı yollardan koşar; bir dalga yan yana iki üç üçlü yolundan oluşur. Bölümün kendi yolunun çevresinde aynı
## yollara ikinci bir dalga daha dizilir (KAT_ARA geride): oyuncunun baktığı yer kalabalıktır. Bölükler sonra, bu koridorların dışına kurulur
var _koridor: Array = []      # Rect2 (x, z)

func _dalga_yerleri(kisi: int) -> void:
	var yollar := PackedFloat32Array()
	var x := field.position.x + 1.0
	while x < field.end.x - 1.0:
		var serit := Rect2(x - 0.5, wall_z + 1.0, 1.0, field.position.y + 40.0 - wall_z)
		if _free_x(x) and not engel.any(func(e: Rect2) -> bool: return e.intersects(serit)):
			yollar.append(x)
			x += rng.randf_range(1.0, 1.3)
		else:
			x += 0.25
	_odak = float(skip[0]) if not skip.is_empty() else field.get_center().x
	var uc: Array[PackedFloat32Array] = []
	var i := 0
	while i + 2 < yollar.size():
		if yollar[i + 2] - yollar[i] < 3.3:
			uc.append(PackedFloat32Array([yollar[i], yollar[i + 1], yollar[i + 2]]))
			i += 3
		else:
			i += 1
	var seritler: Array = []      # [üçlü yolları]
	i = 0
	while i < uc.size():
		var s: Array = [uc[i]]
		while s.size() < 3 and i + s.size() < uc.size() and uc[i + s.size()][0] - uc[i][0] < 17.0:
			s.append(uc[i + s.size()])
		i += s.size()
		seritler.append(s)
	var uzak := func(s: Array) -> float: return absf((s[0][0] + s[-1][2]) * 0.5 - _odak)
	seritler.sort_custom(func(a: Array, b: Array) -> bool: return uzak.call(a) < uzak.call(b))
	var yakin := seritler.filter(func(s: Array) -> bool: return uzak.call(s) < YAKIN_X)
	var irak := seritler.filter(func(s: Array) -> bool: return uzak.call(s) >= YAKIN_X)
	# Sıra: önündekiler, sonra dönüşümlü olarak uzaktakiler ve yakının ikinci katı
	var sirali: Array = yakin.map(func(s: Array) -> Array: return [s, 0])
	for k in maxi(yakin.size(), irak.size()):
		if k < yakin.size():
			sirali.append([yakin[k], 1])
		if k < irak.size():
			sirali.append([irak[k], 0])
	var ilk_z := {}
	for e: Array in sirali:
		if _run.size() >= kisi:
			break
		var s: Array = e[0]
		var kat: int = e[1]
		var z := field.position.y + rng.randf_range(12.0, 18.0)      # ovada duran oyuncunun gerisinden: hücum iki yanından geçer
		if kat > 0:
			z = float(ilk_z.get(s[0][0], z)) + KAT_ARA * kat
		else:
			ilk_z[s[0][0]] = z
		_dalga_kur(s, kat, z)


func _dalga_kur(s: Array, kat: int, z: float) -> void:
	var d := Dalga.new()
	d.kat = kat
	var x0: float = s[0][0]
	var x1: float = s[-1][2]
	d.orta = Vector3((x0 + x1) * 0.5, 0, z + SIRA * SIRA_ARA * 0.5)
	_koridor.append(Rect2(x0 - 1.0, wall_z + 1.0, x1 - x0 + 2.0, z + SIRA * SIRA_ARA + 2.5 - wall_z))
	for u in s.size():
		var yol: PackedFloat32Array = s[u]
		var kay := rng.randf_range(-0.7, 0.7)      # safı biraz ileride ya da geride: cetvelle dizilmiş durmaz
		var hiz := rng.randf_range(4.15, 4.75)
		for r in SIRA:
			var g := Siper.new()
			g.dalga = _dalga.size()
			g.sira = r
			g.cx = yol[1]
			g.yer = _siper_yeri(yol[1] + rng.randf_range(-0.2, 0.2), r + kat * SIRA)
			for m in UCLU:
				var k := Kosan.new()
				k.dalga = _dalga.size()
				k.siper = _siper.size()
				k.sira = r
				k.hiz = hiz + rng.randf_range(-0.12, 0.12)
				k.bas = Vector3(yol[m] + rng.randf_range(-0.12, 0.12), 0, z + kay + r * SIRA_ARA + rng.randf_range(-0.2, 0.2))
				k.dip = g.yer + Vector3((m - 1) * 0.72, 0, 0.78 + rng.randf_range(-0.06, 0.1))
				k.yan = yol[0] if m == 0 or (m == 1 and r % 2 == 0) else yol[2]
				d.kisi.append(_run.size())
				g.kisi.append(_run.size())
				_run.append(k)
			d.siper.append(_siper.size())
			_siper.append(g)
	_dalga.append(d)


## Art arda gelen siperlerin yeri: ilki sur dibinde, sonrakiler ovaya doğru; kulenin önünde kulenin dibinden başlar
func _siper_yeri(x: float, basamak: int) -> Vector3:
	var z0 := wall_z + 1.5
	for t: float in towers:
		if absf(x - t) < TOWER_HALF + 1.6:
			z0 = wall_z + tower_out + 1.0
	return Vector3(x, 0, z0 + basamak * SIPER_ARA + rng.randf_range(-0.35, 0.35))


func _runners() -> void:
	_kapali_kur()
	agi = KosuAgi.new()
	agi.name = "Kosanlar"
	agi.alev = 1.4
	add_child(agi)
	for i in _run.size():
		var r := _run[i]
		r.bas0 = r.bas
		r.dip0 = r.dip
		r.boy = maxf(r.bas.distance_to(r.dip), 1.0)
		var ocak: Array = OCAK[r.dalga % OCAK.size()]
		var f: Array = MESALE[r.dalga % OCAK.size()] if i % 5 == 0 else ocak[(i + r.sira) % ocak.size()]
		agi.ekle({"model": f[0], "silah": f[1], "ton": (i * 5 + i / 7) % 6})
	# Sahne açılınca hücum sürüyordur: dalgalar ayrı evrelerden başlar (bölüm tut() derse hepsi safta başlar)
	for i in _dalga.size():
		var evre: int = [HUCUM, GERI, TOPLAN, DIP][i % 4]
		var ph: float = [rng.randf_range(0.05, 0.6), rng.randf_range(0.3, 0.9), 0.0, 1.0][i % 4]
		for g in _dalga[i].siper:
			_siper[g].evre = evre
			_siper[g].sure = -rng.randf_range(1.0, 6.0)
			for no in _siper[g].kisi:
				_run[no].ph = clampf(ph + (rng.randf_range(-0.04, 0.04) if ph > 0.0 and ph < 1.0 else 0.0), 0.0, 1.0)
	agi.zemin = _zemin_dunya
	agi.yasak = _yasak
	agi.kur()
	agi.adimla = _kosan_adim
	tasi = Tasi.new()
	tasi.name = "Tasinan"
	tasi.agi = agi
	tasi.zemin = _zemin_dunya
	tasi.alan = AABB(_o + _alan_kutusu().position, _alan_kutusu().size)
	add_child(tasi)
	for g in _siper:
		tasi.siper(g.kisi, _dunya(g.yer), PI, g.yer.z < wall_z + 2.6)
		tasi.dik(_siper.find(g), g.evre == DIP)
	tasi.kur()
	for i in _dalga.size():      # her dalganın bir sancağı: ikinci sıranın ortasındaki taşır, düşerse yanındaki alır
		var g := _siper[_dalga[i].siper[1]]
		tasi.sancak(PackedInt32Array([g.kisi[1], g.kisi[0], g.kisi[2]]), [Color("b3262d"), Color("2e6a3a"), Color("f0ece0"), Color("c98a3a")][i % 4])


func _dunya(p: Vector3) -> Vector3:
	var q := p + _o
	q.y = _zemin_dunya(q.x, q.z)
	return q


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
	_es_sira.clear()
	_es_kosan.clear()
	_art_sec()
	for g in _siper.size():
		if _siper[g].esli != ES_ART:
			_siper[g].esli = ES_YOK
			_siper_emir(g, GERI)


## Saf tutulur: dalgalar kendiliğinden kalkmaz, kaldir() bekler. Sahne daha açılmadan çağrılırsa herkes safındaki yerinde başlar
func tut(t: bool) -> void:
	tutuluyor = t
	if not t:
		return
	for g in _siper.size():
		var s := _siper[g]
		if s.evre == TOPLAN:
			continue
		if _t < 0.4:
			s.evre = TOPLAN
			s.sure = 0.0
			tasi.dik(g, false)
			for no in s.kisi:
				_run[no].ph = 0.0
		else:
			_siper_emir(g, GERI)


## Dalga kaldırır (n: kaç dalga): önce hiç kalkmamış ve öndeki saflar, sonra en az kalkan. Bölümün müziği, borusu, sözü buradan hücum
## başlatır. Dönen: kalkan dalga
func kaldir(n := 1) -> int:
	var say := 0
	if not _es_sira.is_empty() and not _es_acik:      # müziğin vuruşu: oyuncunun yanındaki saflar da kopar (_eslik kendi sırasıyla salar)
		_es_acik = true
		_es_t = 0.0
		say += 1
	for _k in n:
		var iyi: Dalga = null
		var en := INF
		for d in _dalga:
			if _cekiliyor or not _safta(d) or _siper[d.siper[0]].esli == ES_SIRA:
				continue
			var puan := d.kalkis * 1000.0 + d.kat * 200.0 + absf(d.orta.x - _odak) - d.once * 10000.0
			if puan < en:
				en = puan
				iyi = d
		if iyi == null:
			break
		_emir(iyi)
		say += 1
	return say


## Dalganın üçlülerinin çoğu yerinde mi
func _safta(d: Dalga) -> bool:
	var n := 0
	for g in d.siper:
		if _siper[g].evre == TOPLAN:
			n += 1
	return n * 4 >= d.siper.size() * 3


func _emir(d: Dalga) -> void:
	d.kalkis += 1
	d.once = 0
	for g in d.siper:
		if _siper[g].evre == TOPLAN:
			_siper_emir(g, HUCUM)
	_kalkis_t = KALKIS
	var o := to_global(d.orta)
	dalga_kalkti.emit(o, d.kisi.size())
	var kam := get_viewport().get_camera_3d()
	if kam != null and kam.global_position.distance_to(o) < 70.0:
		Audio.sfx_at("war_cry", o + Vector3(0, 1.6, 0), -7.0, rng.randf_range(0.9, 1.08))


func _siper_emir(g: int, evre: int) -> void:
	var s := _siper[g]
	if s.evre == evre:
		return
	s.evre = evre
	s.sure = 0.0
	s.carp = 1.0
	tasi.dik(g, false)
	if s.toplu:
		s.toplu = false
		tasi.siper_yeri(g, _dunya(s.yer), s.yer.z < wall_z + 2.6)
	# Öndekiler önce kalkar, arkadakiler üstlerine yığılmaz; üçlü bir anda davranır (biri önden fırlayınca siperin içinden geçiyordu)
	var gec := rng.randf_range(0.0, 0.25) + (0.3 * s.sira if evre == HUCUM else 0.12 * maxf(4 - s.sira, 0.0))
	for no in s.kisi:
		var r := _run[no]
		r.gec = gec + rng.randf_range(0.0, 0.07)
		if evre == HUCUM:
			r.dip = r.dip0
		elif r.bas != r.bas0 or r.ph > 0.0 and r.ph < 1.0:      # asıl safına, bulunduğu yerden döner
			var p := r.bas.lerp(r.dip, r.ph)
			r.bas = r.bas0
			r.dip = p
			r.ph = 1.0
		r.boy = maxf(r.bas.distance_to(r.dip), 1.0)


## Üçlülerin evresi: vardı mı (siperini diker), döndü mü, sıradaki dalga kim
func _dalgalar(delta: float) -> void:
	_kalkis_t -= delta
	_dalga_t -= delta
	if _dalga_t > 0.0:
		return
	var gecen := 0.3 - _dalga_t
	_dalga_t = 0.3
	for g in _siper.size():
		var s := _siper[g]
		s.sure += gecen
		match s.evre:
			HUCUM, GERI:
				var hedef := 1.0 if s.evre == HUCUM else 0.0
				var kalan := 0
				var gelen := 0
				for no in s.kisi:
					var r := _run[no]
					if r.yatan > 0.0:
						continue
					var yol := absf(r.ph - hedef) * r.boy
					if yol > 0.05:
						kalan += 1 if yol < 10.0 else 0      # düşenin yerine çok geriden gelen beklenmez
					else:
						gelen += 1
				if kalan == 0 and gelen > 0 or s.sure > 45.0:
					s.evre = DIP if s.evre == HUCUM else TOPLAN
					s.sure = -rng.randf_range(DIPTE.x, DIPTE.y) if s.evre == DIP else -rng.randf_range(TOPLANMA.x, TOPLANMA.y)
					if s.evre == TOPLAN:      # hücumdan dönen siperini ovaya diker, ardına siner (açıkta sura bakıp dikiliyordu)
						var o := Vector3.ZERO
						var onde := INF      # en öndekinin önüne dikilir (ortalamaya dikilince önde çömelenin eli tahtadan çıkıyordu)
						for no in s.kisi:
							o += _run[no].bas / s.kisi.size()
							onde = minf(onde, _run[no].bas.z)
						s.toplu = true
						tasi.siper_yeri(g, _dunya(Vector3(o.x, o.y, onde - 0.8)))
					elif s.esli == ES_KOSAN:
						s.esli = ES_YOK
					tasi.dik(g, true)
			DIP:
				if s.sure >= 0.0 and not _cekiliyor:
					_siper_bozul(g)
	if _kalkis_t <= 0.0 and not _cekiliyor and not tutuluyor:
		for d in _dalga:
			if _safta(d) and d.siper.size() > 0 and _siper[d.siper[0]].sure >= 0.0:
				kaldir(1)
				break


## Siperine yukarıdan taş ya da ok değer: sarsılır, kimi zaman biri vurulur; kalanlar siperiyle geri çekilir (dönenin bir sebebi vardır)
func _siper_bozul(g: int) -> void:
	var s := _siper[g]
	var p := _dunya(s.yer)
	tasi.darbe(g)
	var kam := get_viewport().get_camera_3d()
	if kam != null and kam.global_position.distance_to(p) < 45.0:
		Audio.sfx_at("ok_tahta" if g % 3 else "tahta_kir", p + Vector3.UP, -4.0, rng.randf_range(0.85, 1.05))
		Vfx.dust(self, to_local(p + Vector3(0, 1.0, 0)), 0.5)
	if _yatan < YATAN and rng.randf() < 0.3:
		vur(s.kisi[rng.randi() % s.kisi.size()], true)
	_siper_emir(g, GERI)
	for no in s.kisi:
		_run[no].gec += 0.35


## p'nin (dünya) çevresine ok iniyor: ayakta bekleyen `sn` kadar siner (yanına ateşli ok düşen kıpırdamadan sura bakıyordu)
func siper_al(p: Vector3, yaricap: float, sn := 2.4) -> void:
	for no in _run.size():
		var q: Vector3 = agi.yer(no)
		if absf(q.x - p.x) < yaricap and absf(q.z - p.z) < yaricap:
			_run[no].siner = _t + sn * rng.randf_range(0.6, 1.4)


# ---- OYUNCUYLA BİRLİKTE. Sahibi: "hiç gerçek savaş kaosu yok". Oyuncu hızlı koşunca ordu arkada kalıyor, son yirmi metreyi boş ovada yalnız
# koşuyordu. Bölümün yolundaki dalgalar (yakin_dalga) işarete dek oyuncunun hızında ilerler: en öndeki üç saf hep önünde, ötekiler yanında ve
# ardında. Vuruştan sonra önünde koşan azaldıkça sıradaki saf kalkar: yavaş yürüyenin yanından uzun uzun, hızlı koşanın yanından sık geçerler;
# sura yaklaşınca kalanlar hep birden yüklenir. Çekilirken: oyuncu surdan inene dek dibinde siper tutar, sonra onunla birlikte dönerler.
enum {ES_YOK, ES_SIRA, ES_KOSAN, ES_ART}
const ES_AYAR := {
	"oyuncu": null,
	"once": 6.5,                 # m: en öndeki safın oyuncudan önde gideceği
	"ara": 1.9,                  # m: iki safın arası
	"onde": 6,                   # oyuncunun çevresinde aynı anda koşan üçlü
	"sura": 13.0,                # m: sura bu kadar kalınca bekleyenlerin hepsi kalkar
	"art": 8,                    # çekilirken oyuncuyu bekleyen üçlü
	"art_x": 13.0,               # m: oyuncunun bu kadar sağından solundan
}
var nefes := false            # işaret verildi, vuruş bekleniyor: saflar oyuncunun hızında yürür
var _es := {}
var _es_sira := PackedInt32Array()      # sırasını bekleyen üçlüler, önden arkaya
var _es_kosan := PackedInt32Array()     # oyuncuyla koşanlar
var _es_acik := false
var _es_t := 0.0              # sıradakinin kalkışına kalan
var _es_bak := 0.0
var _art := PackedInt32Array()
var _art_t := 0.0


## Yakın dalgalar bundan sonra oyuncuyla birlikte ilerler (yakin_dalga çağrılarından sonra bir kez). a: ES_AYAR'ın değişenleri
func eslik(oyuncu: Node3D, a := {}) -> void:
	_es = ES_AYAR.duplicate()
	_es.merge(a, true)
	_es["oyuncu"] = oyuncu
	var l: Array = []
	for d in _dalga:
		if d.once > 0:
			for g in d.siper:
				l.append(g)
	l.sort_custom(func(p: int, q: int) -> bool: return _run[_siper[p].kisi[1]].bas.z < _run[_siper[q].kisi[1]].bas.z)
	for g: int in l:
		_siper[g].esli = ES_SIRA
		_siper[g].saf_z = _run[_siper[g].kisi[1]].bas.z
		_es_sira.append(g)


func _es_yer() -> Vector3:
	return to_local((_es["oyuncu"] as Node3D).global_position)


func _eslik(delta: float) -> void:
	_es_bak -= delta
	_es_t -= delta
	if _es_bak > 0.0 or _es.is_empty() or not is_instance_valid(_es["oyuncu"]):
		return
	_es_bak = 0.15
	var p := _es_yer()
	if _cekiliyor:
		_art_don(p, 0.15)
		return
	if _es_sira.is_empty() and _es_kosan.is_empty():
		return
	# Oyuncuyla koşanlar: geride kalan hızlanır, çok önde giden yavaşlar
	var onde := 0
	for k in range(_es_kosan.size() - 1, -1, -1):
		var s := _siper[_es_kosan[k]]
		if s.evre != HUCUM:
			_es_kosan.remove_at(k)
			continue
		var u := p.z - to_local(agi.yer(s.kisi[1])).z
		s.carp = clampf(1.0 + (6.0 - u) * 0.028, 0.96, 1.24)
		if u < 13.0:
			onde += 1
	if not nefes and not _es_acik:
		return
	# Bekleyen saflar oyuncunun önünde, yanında ve ardında yürür
	var serit := {}
	for g in _es_sira:
		var s := _siper[g]
		var n: int = serit.get(s.cx, 0)
		serit[s.cx] = n + 1
		s.saf_z = maxf(minf(s.saf_z, p.z - ((float(_es["once"]) if nefes else -1.6) - n * float(_es["ara"]))), wall_z + 9.0)
	if not _es_acik:
		return
	var hepsi := p.z < wall_z + float(_es["sura"])
	while not _es_sira.is_empty() and _es_t <= 0.0 and (hepsi or onde < int(_es["onde"])):
		var ilk := _es_sira[0]
		_es_kaldir(ilk)
		onde += 1
		if not _es_sira.is_empty() and _siper[_es_sira[0]].cx != _siper[ilk].cx:      # iki yanda birer saf birlikte
			_es_kaldir(_es_sira[0])
			onde += 1
		_es_t += 0.3 if hepsi else 0.45
	_es_t = maxf(_es_t, 0.0)


func _es_kaldir(g: int) -> void:
	var s := _siper[g]
	_es_sira.remove_at(_es_sira.find(g))
	_es_kosan.append(g)
	s.esli = ES_KOSAN
	s.sira = 0
	_dalga[s.dalga].kalkis += 1
	_siper_emir(g, HUCUM)


## Sırasını bekleyen, safıyla birlikte oyuncunun hızında yürür. Dönen: yürüdü mü
func _es_yuru(r: Kosan, s: Siper, i: int, delta: float) -> bool:
	var kalan := r.bas.z - (s.saf_z + 0.14 * sin(i * 2.7))
	if kalan < 0.06:
		return false
	if kalan > 9.0 and _gorulmez(get_viewport().get_camera_3d(), agi.yer(i)):      # oyuncu çok uzaklaştı, buraya bakmıyor: arası kapanır
		r.bas.z -= kalan - 3.0
		agi.isinla(i, to_global(r.bas), PI + global_rotation.y, 0.0, 2.5)
		return true
	r.bas.z -= minf(kalan, clampf(1.2 + kalan * 1.4, 1.2, 4.6) * delta * float(agi.serbest(i)))
	return true


## Boru çaldı ama oyuncu daha surda: sura en yakın sekiz üçlü dibinde kalır, inenlerin ardını tutar
func _art_sec() -> void:
	_art.clear()
	if _es.is_empty() or not is_instance_valid(_es["oyuncu"]) or _t < 1.0:
		return
	var p := _es_yer()
	if p.y < 3.0:      # zaten aşağıda: herkes birlikte döner
		return
	var kam := get_viewport().get_camera_3d()
	var l: Array = []
	for g in _siper.size():
		var s := _siper[g]
		var u := absf(s.yer.x - p.x)
		if u < float(_es["art_x"]) and s.yer.z < wall_z + 16.0:
			l.append([u + s.yer.z * 0.5 + (0.0 if s.evre == DIP else 20.0), g])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in l:
		if _art.size() >= int(_es["art"]):
			break
		var g: int = e[1]
		var s := _siper[g]
		if s.evre != DIP:
			if s.evre != HUCUM:      # ovada: ancak kimse görmüyorken siperine geçmiş olur
				if not _gorulmez(kam, _dunya(s.yer)) or not _gorulmez(kam, agi.yer(s.kisi[1])):
					continue
				_siper_emir(g, HUCUM)
				for no in s.kisi:
					var r := _run[no]
					if r.yatan <= 0.0:
						r.gec = 0.0
						r.ph = 1.0
						agi.isinla(no, _dunya(r.dip), PI + global_rotation.y, 0.0, 0.0)
		s.esli = ES_ART
		_art.append(g)


## Oyuncu yere inince ardını tutanlar üçer üçer kalkıp onunla birlikte döner: kimi önünden, kimi yanından; son ikisi o geçene dek bekler
func _art_don(p: Vector3, delta: float) -> void:
	if _art.is_empty() or p.y > 2.6:
		return
	_art_t += delta
	for k in _art.size():
		var g := _art[k]
		var s := _siper[g]
		var sirasi := p.z > s.yer.z + 0.5 or _art.size() > 2 and fposmod(_art_t, 1.1) < delta or _art_t > 40.0
		if sirasi:
			_art.remove_at(k)
			s.esli = ES_YOK
			_siper_emir(g, GERI)
			for no in s.kisi:
				_run[no].gec = rng.randf_range(0.0, 0.2)
			return


## Kişi vurulur ve düşer; bakan yokken safındaki yerinde bir başkası belirir
func vur(no: int, geri := false) -> bool:
	var r := _run[no]
	if r.yatan > 0.0 or _yatan >= YATAN:
		return false
	_yatan += 1
	r.yatan = rng.randf_range(9.0, 20.0)
	agi.vur(no, geri)
	return true


## p'nin (dünya) çevresinde koşanlardan en çok n kişi vurulur (ok yağmuru indi). Dönen: düşen
func vurul(p: Vector3, yaricap: float, n: int) -> int:
	var say := 0
	var bas := rng.randi() % maxi(_run.size(), 1)
	for k in _run.size():
		if say >= n:
			break
		var no := (bas + k * 7) % _run.size()
		var r := _run[no]
		if r.yatan > 0.0 or r.ph <= 0.08 or r.ph >= 1.0 or agi.dususuyor(no):
			continue
		var q: Vector3 = agi.yer(no)
		if Vector2(q.x - p.x, q.z - p.z).length() < yaricap and vur(no, rng.randf() < 0.4):
			say += 1
	return say


## Bölümün kendi yolunun iki yanından, oyuncunun yanından geçen dalga: en uzaktaki dalga buraya taşınır (kişi sayısı aynı). a (yerel): "yol":
## [[x, x, x], …] üçlü yolları · "z": en öndeki safın yeri · "adet": dalganın kaç siperi (yoksa hepsi; kalanı başka çağrı alır) · "dip": [Vector2(x, z), …] siperlerin dikileceği yerler (üçlü yollarına sırayla). · "egik": yollar sura eğik iner (dip x'i yolun x'inden başka), dönüş de aynı çizgiden
## Sahne açılmadan çağrılır. Dönen: dalganın sırası (-1: dalga yok)
func yakin_dalga(a: Dictionary) -> int:
	var en := -1
	for i in _dalga.size():
		if _dalga[i].once == 0 and (en < 0 or absf(_dalga[i].orta.x - _odak) > absf(_dalga[en].orta.x - _odak)):
			en = i
	if en < 0:
		return -1
	var d := _dalga[en]
	var adet := int(a.get("adet", d.siper.size()))
	if adet < d.siper.size():      # dalganın yalnız bir bölümü: kendi başına kalkan yeni bir dalga olur, kendi sancağıyla
		var y := Dalga.new()
		y.siper = d.siper.slice(0, adet)
		d.siper = d.siper.slice(adet)
		d.kisi.clear()
		for h: Dalga in [y, d]:
			for g in h.siper:
				h.kisi.append_array(_siper[g].kisi)
		for g in y.siper:
			_siper[g].dalga = _dalga.size()
		_dalga.append(y)
		if d.siper.size() > 1:
			var b := _siper[d.siper[1]].kisi
			tasi.sancak(PackedInt32Array([b[1], b[0], b[2]]), Color("c98a3a"))
		d = y
	_yakin_say += 1
	d.once = 100 - _yakin_say      # çağrıldıkları sırayla kalkarlar
	d.kat = 0
	var yollar: Array = a["yol"]
	var dip: Array = a["dip"]
	var z0 := float(a["z"])
	var o := Vector3.ZERO
	var orta := 0.0
	for y: Array in yollar:
		orta += float(y[1]) / yollar.size()
	for i in d.siper.size():
		var g := d.siper[i]
		var s := _siper[g]
		var c := i % yollar.size()
		var yol: Array = yollar[c]
		s.sira = i / yollar.size()
		s.cx = float(yol[1])
		var y: Vector2 = dip[mini(i, dip.size() - 1)]
		s.yer = Vector3(y.x, 0, y.y)
		_yer_ac(g, orta, func(h: int) -> bool: return _dalga[_siper[h].dalga].once > 0)
		s.evre = TOPLAN
		tasi.siper_yeri(g, _dunya(s.yer), s.yer.z < wall_z + 2.6)
		tasi.dik(g, false)
		for m in s.kisi.size():
			var k := _run[s.kisi[m]]
			k.sira = s.sira
			k.ph = 0.0
			k.bas = Vector3(float(yol[m]) + rng.randf_range(-0.12, 0.12), 0, z0 + s.sira * SIRA_ARA + rng.randf_range(-0.2, 0.2))
			k.dip = s.yer + Vector3((m - 1) * 0.72, 0, 0.78 + rng.randf_range(-0.06, 0.1))
			k.bas0 = k.bas
			k.dip0 = k.dip
			k.yan = float(yol[0]) if m == 0 or (m == 1 and s.sira % 2 == 0) else float(yol[2])
			if a.get("egik", false):
				k.kay = -1.1 if k.yan < s.cx else 1.1
			k.boy = maxf(k.bas.distance_to(k.dip), 1.0)
			o += k.bas
		# Ordunun kendi dalgalarından birinin siperi bu üçlünün üstüne düşüyorsa o yana çekilir (üçlü başkasının siperinin önünde açıkta çömeliyordu)
		for h in _siper.size():
			var t := _siper[h]
			if _dalga[t.dalga].once == 0 and _binmis(t.yer, s.yer) and _yer_ac(h, orta, func(_j: int) -> bool: return true):
				tasi.siper_yeri(h, _dunya(t.yer), t.yer.z < wall_z + 2.6)
				for m in t.kisi.size():
					var k := _run[t.kisi[m]]
					k.dip = t.yer + Vector3((m - 1) * 0.72, 0, 0.78 + rng.randf_range(-0.06, 0.1))
					k.dip0 = k.dip
					k.boy = maxf(k.bas.distance_to(k.dip), 1.0)
	d.orta = o / d.kisi.size()
	return en


## İki siperin üçlüleri birbirinin yerine düşüyor mu
static func _binmis(a: Vector3, b: Vector3) -> bool:
	return absf(a.x - b.x) < 1.9 and absf(a.z - b.z) < 1.7


## Siper g başka bir üçlünün yerindeyse (bak: hangi siperler sayılsın) en yakın boş yere çekilir; orta: yaklaşmayacağı çizgi (oyuncunun yolu, x)
func _yer_ac(g: int, orta: float, bak: Callable) -> bool:
	var y0 := _siper[g].yer
	var dolu := func(y: Vector3) -> bool:
		for h in _siper.size():
			var q := _siper[h].yer
			if h != g and _binmis(q, y) and bak.call(h):
				return true
		return false
	if not dolu.call(y0):
		return false
	for r in range(1, 9):
		for a in 12:
			var y := y0 + Vector3(sin(a * TAU / 12.0), 0, cos(a * TAU / 12.0)) * r * 0.5
			if y.z < wall_z + 1.2 or absf(y.x - orta) < absf(y0.x - orta) - 0.01 or dolu.call(y):
				continue
			var w := _dunya(y)
			if _yasak(w.x - 0.85, w.z) or _yasak(w.x + 0.85, w.z) or _yasak(w.x, w.z + 0.9):
				continue
			_siper[g].yer = y
			return true
	return false


## Merdiven taşıtılır: ayak (dünya) hizasına en yakın dalganın iki üçlüsü omuzlar; siperlerini üçüncüleri taşır. bitis: sura dayanmış duruşu.
## Dönen: hucum_tasi.gd'deki merdiven numarası (-1: yakında dalga yok)
func merdiven_tasit(boy: float, ayak: Vector3, bitis: Transform3D, renk := Color("6a4a2c"), aralik := Ladder.RUNG) -> int:
	var x := ayak.x - _o.x
	var en := -1
	var uz := 6.5
	for i in _dalga.size():
		var d := _dalga[i]
		if d.kat > 0 or d.once > 0:
			continue
		for u in d.siper.size() / SIRA:
			var f := absf(_siper[d.siper[u * SIRA]].cx - x)
			if f < uz and not _yuklu.has(d.siper[u * SIRA]):
				uz = f
				en = d.siper[u * SIRA]
	if en < 0:
		return -1
	_yuklu[en] = true
	var tas := PackedInt32Array()
	for r in [0, 2]:
		var s := _siper[en + r]
		tas.append(s.kisi[0])
		tas.append(s.kisi[2])
		tasi.tasiyan(en + r, PackedInt32Array([s.kisi[1]]))
	return tasi.merdiven(boy, tas, ayak, bitis, renk, aralik)


var _yuklu := {}


## Koşanın bir adımı (kosu_agi.gd saniyede on kez sorar)
func _kosan_adim(i: int, delta: float) -> void:
	var r := _run[i]
	var evre := _siper[r.siper].evre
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
				r.bas = r.bas0
				r.dip = r.dip0
				r.boy = maxf(r.bas.distance_to(r.dip), 1.0)
				agi.isinla(i, to_global(r.bas), PI + global_rotation.y, 0.0, 0.0)
				return
		var a: float = float(agi.yonu(i)) - global_rotation.y
		agi.koy(i, agi.yer(i), 0.0, "dus", _egim(to_local(agi.yer(i)), a))
		return
	var hal := "dur"
	var yuz := PI      # sura bakar
	var s := _siper[r.siper]
	if r.gec > 0.0:
		r.gec -= delta
	elif evre == HUCUM or evre == DIP:
		if r.ph < 1.0:
			var h := r.hiz * s.carp
			var b := _run[s.kisi[1]]      # ortadakiyle omuz omuza: siper üçünün önünde
			if b != r and b.yatan <= 0.0:
				h *= clampf(1.0 + (b.ph * b.boy - r.ph * r.boy) * 0.6, 0.75, 1.3)
			r.ph = minf(r.ph + delta * h / r.boy * float(agi.serbest(i)), 1.0)
			hal = "kos"
	elif s.esli == ES_SIRA and _es_yuru(r, s, i, delta):
		hal = "kos"
	elif r.ph > 0.0:
		r.ph = maxf(r.ph - delta * r.hiz * 0.95 / r.boy * float(agi.serbest(i)), 0.0)
		hal = "kac"
	if hal == "dur" and (_cekiliyor and i % 3 != 0 or r.ph <= 0.0 and i % 5 == 2 and gerilim <= 0.0      # toplanırken kimi diz üstünde bekler; işaret gelince kalkar
			or s.toplu and fposmod(_t * 0.09 + i * 0.618, 1.0) > 0.22      # hücumdan dönen siperinin ardında soluklanır, arada doğrulup bakar
			or r.siner > _t
			or r.ph >= 1.0 and (evre == HUCUM or s.yer.z < wall_z + 2.6 or fposmod(_t * 0.11 + i * 0.618, 1.0) > 0.16)):      # siperin ardındaki siner, arada kalkıp sura bakar; siperi daha gelmeyen ve surun dibinde siperi başının üstünde tutan hep çömelir
		hal = "comel"
	var p := _yolda(r, hal == "kac")
	if hal == "dur" and r.ph <= 0.0 and gerilim > 0.0 and s.esli != ES_SIRA:
		p.z -= gerilim * (0.75 + 0.3 * sin(i * 1.7))      # işaretten önce saf öne abanır
	if hal != "dur" and hal != "comel" and p.z < wall_z + OK_ALANI and r.ph > 0.1 and rng.randf() < delta * 0.022:
		vur(i, hal == "kos" and rng.randf() < 0.45)
	agi.koy(i, to_global(p), yuz + global_rotation.y, hal)


## Yolundaki yeri. Giderken düz koşar (önünde dikili siper yoktur: önce öndekiler gider); dönerken gerideki siperlerin yanındaki açık yoldan çıkar
func _yolda(r: Kosan, donus: bool) -> Vector3:
	var p := r.bas.lerp(r.dip, r.ph)
	if donus:
		var u := p.z - r.dip.z      # siperinden uzaklığı
		var cik := smoothstep(0.0, 1.6, u)
		if r.kay != 0.0:
			p.x += r.kay * cik * smoothstep(0.0, 0.2, r.ph)
			return p
		p.x = lerpf(lerpf(r.dip.x, r.yan, cik), r.bas.x, smoothstep(0.55, 0.0, r.ph))
	return p


## Yamaçta yatan toprağa uyar
func _egim(p: Vector3, a: float) -> float:
	var y := Vector3(sin(a), 0, cos(a)) * 0.8
	return -atan2(float(ground.call(p.x + y.x, p.z + y.z)) - float(ground.call(p.x - y.x, p.z - y.z)), 1.6)


func _process(delta: float) -> void:
	_t += delta
	agi.isle()
	_eslik(delta)
	_dalgalar(delta)
