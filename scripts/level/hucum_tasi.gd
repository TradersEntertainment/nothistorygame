extends Node3D
## HÜCUMDA TAŞINANLAR (ortak parça): koşan kalabalığın (npc/kosu_agi.gd) elindeki tahta siper, omzundaki merdiven, önündeki sancak.
## Neden: koşanlar çıplak duvara varıp orada duruyordu ("duvarın üstüne koşan askerler var, bazıları sadece koşuyor"). Artık üçer üçer bir
## siperin ardında gelirler, varınca siperi diker, ardına çömelirler: herkesin vardığı yerde bir işi vardır.
##
##   const Tasi := preload("res://scripts/level/hucum_tasi.gd")
##   var t := Tasi.new(); t.agi = agi; t.zemin = func(x, z): return y      # hepsi DÜNYA uzayında
##   add_child(t)
##   var s: int = t.siper([no, no, no], yer, yon, cati)     # yer: dikileceği nokta (zeminde) · yon: düşmana bakan yön (kosu_agi gibi) · cati: sur
##                                                          # dibinde başın üstünde eğik durur (yukarıdan taş, yağ iner)
##   t.dik(s, true)          # varıldı: toprağa dikilir            t.dik(s, false)   # yeniden ele alınır
##   t.darbe(s)              # taş ya da ok değdi: sarsılır        t.tasiyan(s, [no])   # yalnız bu kişi taşır (ötekiler merdivende)
##   var m: int = t.merdiven(boy, [no, no, no, no], ayak, son)   # ayak: dayanacağı nokta · son: dayanmış duruşu (Transform3D, +Y yukarı)
##   t.merdiven_kaldir(m, gecikme, bitince)                 # yere uzatılmışken dikilir, sura çarpar, `bitince` çağrılır
##   t.sancak([no, …], renk)                                # ilk sağ kalan taşır
##   t.siper_mi(p, r)                                       # p'nin r çevresinde dikili siper var mı (sayan sınama kullanır)
##
## Bedeli: siperler tek çizim (MultiMesh); yakındakilerin yeri her karede, uzaktakilerinki beş karede bir yazılır, dikili duran hiç yazılmaz.

const Assault_ := preload("res://scripts/level/assault.gd")
const Kumas := preload("res://scripts/world/ist/kumas.gd")
const EN := 1.7
const BOY := 1.45
const GIZLI := Transform3D(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001), Vector3(0, -300, 0))
const ON := 0.76                # m: elde taşınırken en öndekinin önünde (0,6'da öne uzanan el tahtadan çıkıyordu)
const CATI_Y := 0.8             # m: çatı gibi tutulan siperin alt kenarı; çömelenin elleri altına değer, başı ve omzu tahtaya girmez (0,5'te giriyordu)
const KATI := 6                 # oyuncunun çevresinde aynı anda katı olan siper

var agi: Node3D
var zemin: Callable = func(_x: float, _z: float) -> float: return 0.0
var alan := AABB(Vector3(-400, -40, -400), Vector3(800, 120, 800))


class S:
	var kisi := PackedInt32Array()
	var yer := Vector3.ZERO
	var yon := PI
	var cati := false
	var dikili := false
	var w := 0.0                # 0 elde, 1 toprakta
	var xf := Transform3D()
	var t := 0.0
	var sars := 0.0
	var hiz := 0.0
	var gom := -1.0             # >= 0: devrik siper toprağa iniyor
	var son := Vector3.INF
	var yazildi := false
	var on := 0.76              # m: elde taşınırken takımın ortasından bu kadar önde (en öndekinin önünde kalır)
	var sonra: Array = []       # [yer, cati]: dikili dururken verilen yeni yer, siper elden ele geçince işler


class M:
	var n: Node3D
	var boy := 1.0
	var kisi := PackedInt32Array()
	var ayak := Vector3.ZERO
	var bitis := Transform3D()
	var hal := 0                # 0 omuzda, 1 yerde, 2 kalkıyor, 3 bitti


class B:
	var n: Node3D
	var kisi := PackedInt32Array()
	var yat := 0.0


var _s: Array[S] = []
var _m: Array[M] = []
var _b: Array[B] = []
var _mm: MultiMesh
var _saat := 0.0
var _kare := 0
var _kati: Array[StaticBody3D] = []
var _kati_t := 0.0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	process_priority = 95      # koşanlar bu karede yerlerini almış olsun


# ------------------------------------------------------------------ siper

func siper(kisi: PackedInt32Array, yer: Vector3, yon: float, cati := false) -> int:
	var s := S.new()
	s.kisi = kisi
	s.yer = yer
	s.yon = yon
	s.cati = cati
	_s.append(s)
	return _s.size() - 1


## Bütün siperler eklendikten sonra bir kez
func kur() -> void:
	if _s.is_empty():
		return
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = Assault_.pavez_ag(EN, BOY, 0.08, Color("66502f"), 0.0)
	_mm.instance_count = _s.size()
	_mm.custom_aabb = alan
	var mi := MultiMeshInstance3D.new()
	mi.name = "Ahsap_TasinanSiper"
	mi.multimesh = _mm
	mi.material_override = IstSurlarKapi.kanat_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)
	for i in _s.size():
		_adim(i, _s[i], 0.0)


## Siperin yeri değişti (dalga başka yere alındı)
func siper_yeri(no: int, yer: Vector3, cati := false) -> void:
	var s := _s[no]
	if s.w > 0.0 and s.son != Vector3.INF:      # daha toprakta: bir karede öbür yere sıçramasın
		s.sonra = [yer, cati]
		s.yazildi = false
		return
	s.sonra = []
	s.yer = yer
	s.cati = cati
	s.yazildi = false
	s.son = Vector3.INF


func dik(no: int, d: bool) -> void:
	if _s[no].dikili != d:
		_s[no].dikili = d
		_s[no].yazildi = false


func tasiyan(no: int, kisi: PackedInt32Array) -> void:
	_s[no].kisi = kisi
	_s[no].gom = -1.0
	_s[no].yazildi = false


## Yerde devrik kalan siper toprağa iner (yatanlar gibi): göz önünde bir karede yok olmasın. tasiyan() geri çıkarır
func gom(no: int) -> void:
	if _s[no].gom < 0.0:
		_s[no].gom = 0.0


func gomuldu(no: int) -> bool:
	return _s[no].gom >= 1.0


func darbe(no: int) -> void:
	_s[no].sars = 1.0
	_s[no].yazildi = false


func siper_mi(p: Vector3, r: float) -> bool:
	for s in _s:
		if s.w > 0.5 and Vector2(s.yer.x - p.x, s.yer.z - p.z).length() < r:
			return true
	return false


func siper_yer(no: int) -> Vector3:
	return _s[no].xf.origin


## Sahnede ve ayakta mı (vurulan taşımaz; sırasını bekleyen gizli koşan da)
func _ayakta(no: int) -> bool:
	return not agi.dususuyor(no) and not agi._kisi[no].gizli


func _gizli_mi(kisi: PackedInt32Array) -> bool:
	for no in kisi:
		if not agi._kisi[no].gizli:
			return false
	return not kisi.is_empty()


func _adim(i: int, s: S, dt: float) -> void:
	if _gizli_mi(s.kisi):      # taşıyanları sahnede değil: siper de yok, sahibiyle birlikte çıkar
		s.son = Vector3.INF
		s.hiz = 0.0
		s.w = 0.0
		s.xf = GIZLI
		if _mm != null:
			_mm.set_instance_transform(i, GIZLI)
		return
	var f := Vector3(sin(s.yon), 0.0, cos(s.yon))
	var don := Basis(Vector3.UP, s.yon + PI)
	s.w = move_toward(s.w, 1.0 if s.dikili and s.sonra.is_empty() else 0.0, dt * 2.4)
	if s.w <= 0.0 and not s.sonra.is_empty():
		s.yer = s.sonra[0]
		s.cati = s.sonra[1]
		s.sonra = []
	s.sars = maxf(0.0, s.sars - dt * 2.6)
	var o := Vector3.ZERO
	var n := 0
	for no in s.kisi:
		if _ayakta(no):
			o += agi.yer(no)
			n += 1
	var elde: Transform3D
	if n > 0:
		# Üçü bir hizada değildir: siper en öndekinin de önünde kalır (ortadan 62 cm öndeyken önde giden tahtanın içinden geçiyordu)
		var bas := 0.0
		for no in s.kisi:
			if _ayakta(no):
				bas = maxf(bas, (agi.yer(no) - o / n).dot(f))
		s.on = move_toward(s.on, minf(bas, 1.5) + ON, dt * 2.5) if s.son != Vector3.INF else minf(bas, 1.5) + ON
		var p := o / n + f * s.on
		if s.son == Vector3.INF:
			s.son = p
		if dt > 0.0:
			s.hiz = lerpf(s.hiz, Vector2(p.x - s.son.x, p.z - s.son.z).length() / dt, clampf(dt * 5.0, 0.0, 1.0))
		s.son = p
		var kos := clampf(s.hiz / 2.6, 0.0, 1.0)
		p.y = float(zemin.call(p.x, p.z)) + kos * (0.36 + 0.05 * sin(_saat * 10.5 + i * 1.7))
		elde = Transform3D(don * Basis(Vector3.RIGHT, lerpf(-0.12, 0.08, kos)) * Basis(Vector3.BACK, kos * 0.05 * sin(_saat * 5.2 + i)), p)
	else:      # tutanı kalmadı: olduğu yere devrilir
		var p := s.xf.origin
		if s.gom >= 0.0:
			s.gom = minf(s.gom + dt, 1.0)
		p.y = float(zemin.call(p.x, p.z)) + 0.08 - 0.3 * maxf(s.gom, 0.0)
		elde = Transform3D(don * Basis(Vector3.RIGHT, 1.45), p)
		elde = s.xf.interpolate_with(elde, clampf(dt * 5.0, 0.0, 1.0)) if s.son != Vector3.INF else elde
	var dik_: Transform3D
	if s.cati:      # sur dibinde: ayağı dizlerin önünde, tepesi arkaya yatık, başların üstünde
		dik_ = Transform3D(don * Basis(Vector3.RIGHT, 0.72 + 0.1 * s.sars), s.yer + Vector3(0, CATI_Y - 0.08 * s.sars, 0))
	else:
		dik_ = Transform3D(don * Basis(Vector3.RIGHT, -0.2 + 0.16 * s.sars), s.yer)
	s.xf = elde if s.w <= 0.0 else dik_ if s.w >= 1.0 else elde.interpolate_with(dik_, smoothstep(0.0, 1.0, s.w))
	s.yazildi = s.dikili and s.sonra.is_empty() and s.w >= 1.0 and s.sars <= 0.0
	if _mm != null:
		_mm.set_instance_transform(i, s.xf)


# ------------------------------------------------------------------ merdiven

## Omuzda taşınan merdiven: önde ayağı, geride ucu. Görünüşü sura dayanacak olanla aynı (Ladder.agac)
func merdiven(boy: float, kisi: PackedInt32Array, ayak: Vector3, bitis: Transform3D, renk := Color("6a4a2c"), aralik := Ladder.RUNG) -> int:
	var m := M.new()
	m.n = Node3D.new()
	m.n.name = "TasinanMerdiven"
	add_child(m.n)
	Ladder.agac(m.n, boy, renk, Ladder.WIDTH, aralik)
	m.boy = boy
	m.kisi = kisi
	m.ayak = ayak
	m.bitis = bitis
	_m.append(m)
	_merdiven_adim(m)
	return _m.size() - 1


func merdiven_yerde(no: int) -> bool:
	return _m[no].hal == 1


func _merdiven_adim(m: M) -> void:
	if m.hal != 0:
		return
	var o := Vector3.ZERO
	var n := 0
	for no in m.kisi:
		if _ayakta(no):
			o += agi.yer(no)
			n += 1
	var geri := m.bitis.basis * Vector3(0, 1, 0)
	geri = -Vector3(geri.x, 0, geri.z).normalized()      # surdan ovaya
	if m.kisi.is_empty():      # taşıyanı yok: baştan ayağında yatar
		m.hal = 1
		var uz := m.ayak + geri * m.boy
		uz.y = float(zemin.call(uz.x, uz.z)) + 0.1
		var a := m.ayak + Vector3(0, 0.08, 0)
		m.n.global_transform = Transform3D(_yatik(m, (uz - a).normalized()), a)
		return
	if n == 0:
		return
	o /= n
	var bas := o - geri * (m.boy * 0.42)
	# Ayağına vardı: ekip merdivenin ayağını yerine oturtup ucunu yere bırakır, işareti bekler
	var kalan := (bas - m.ayak).dot(geri)
	if kalan < 0.6:
		_yere(m)
		return
	var b := m.n.global_transform.origin
	var yan := clampf(1.0 - kalan / 5.0, 0.0, 1.0)      # son beş metrede ayağının hizasına kayar
	var p := bas.lerp(Vector3(m.ayak.x, 0, m.ayak.z) + geri * kalan, yan)
	p.y = float(zemin.call(p.x, p.z)) + 1.42 + 0.03 * sin(_saat * 10.5 + b.x)
	var uc := p + geri * m.boy
	uc.y = float(zemin.call(uc.x, uc.z)) + 1.42
	m.n.global_transform = Transform3D(_yatik(m, (uc - p).normalized()), p)


## +Y'si verilen yöne bakan, eni sura koşut duruş (dayanmış hâliyle aynı eksende döner)
func _yatik(m: M, y: Vector3) -> Basis:
	var x := m.bitis.basis.x.normalized()
	x = (x - y * x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _yere(m: M) -> void:
	m.hal = 1
	var geri := m.bitis.basis * Vector3(0, 1, 0)
	geri = -Vector3(geri.x, 0, geri.z).normalized()
	var a := m.ayak + Vector3(0, 0.08, 0)
	var uc := m.ayak + geri * m.boy
	uc.y = float(zemin.call(uc.x, uc.z)) + 0.1
	var son := Transform3D(_yatik(m, (uc - a).normalized()), a)
	var ilk := m.n.global_transform
	var tw := m.n.create_tween()
	tw.tween_method(func(u: float) -> void:
		if m.hal == 1:
			m.n.global_transform = ilk.interpolate_with(son, u), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## Yerden kalkar, tepeden aşıp sura çarpar; hepsi birden çağrılınca merdivenler aynı anda kalkar
func merdiven_kaldir(no: int, gecikme := 0.0, bitince := Callable()) -> void:
	var m := _m[no]
	if m.hal >= 2:
		return
	if m.hal == 0:
		_yere(m)
	m.hal = 2
	await get_tree().create_timer(maxf(gecikme, 0.01), false).timeout
	if not is_instance_valid(m.n):
		return
	Audio.sfx_at("asil", m.ayak + Vector3(0, 1.4, 1.0), -3.0, randf_range(0.92, 1.06))
	var ilk := m.n.global_transform
	var tw := m.n.create_tween()
	tw.tween_method(func(u: float) -> void:
		m.n.global_transform = ilk.interpolate_with(m.bitis, u), 0.0, 1.0, 1.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_instance_valid(m.n):
		return
	var tepe := m.bitis * Vector3(0, m.boy * 0.97, 0)
	Audio.sfx_at("merdiven", tepe, 2.0, randf_range(0.8, 0.92))
	Vfx.dust(self, tepe, 0.7)
	var sek := m.bitis * Transform3D(Basis(Vector3.RIGHT, 0.035), Vector3.ZERO)
	tw = m.n.create_tween()
	tw.tween_method(func(u: float) -> void:
		m.n.global_transform = m.bitis.interpolate_with(sek, u), 0.0, 1.0, 0.09)
	tw.tween_method(func(u: float) -> void:
		m.n.global_transform = sek.interpolate_with(m.bitis, u), 0.0, 1.0, 0.12)
	await tw.finished
	m.hal = 3
	if bitince.is_valid():
		bitince.call()
	if is_instance_valid(m.n):
		m.n.queue_free()


# ------------------------------------------------------------------ sancak

func sancak(kisi: PackedInt32Array, renk: Color, boy := 3.3) -> int:
	var b := B.new()
	b.kisi = kisi
	b.n = Node3D.new()
	b.n.name = "KosanSancak"
	add_child(b.n)
	Props.cyl(b.n, 0.028, boy, Vector3(0, boy * 0.5, 0), Color("4a3420"), Vector3.ZERO, 5)
	Props.ball(b.n, 0.06, Vector3(0, boy + 0.04, 0), Color("c8a040"), Vector3.ONE, 5)
	Kumas.bayrak(b.n, Vector3(0, boy - 0.12, 0), Vector3.BACK, 1.55, 0.95, renk, [], 8, "Sancak", 0.4, true)
	_b.append(b)
	return _b.size() - 1


func _sancak_adim(b: B, dt: float) -> void:
	b.n.visible = not _gizli_mi(b.kisi)
	for no in b.kisi:
		if not _ayakta(no):
			continue
		var a: float = agi.yonu(no)
		var f := Vector3(sin(a), 0.0, cos(a))
		var p: Vector3 = agi.yer(no) + f * 0.3 + Vector3(f.z, 0.0, -f.x) * 0.2      # kalkanın ardında, sol eli önünde
		var v := Vector2(p.x - b.n.position.x, p.z - b.n.position.z).length() / maxf(dt, 0.001)
		b.yat = lerpf(b.yat, clampf(v / 4.5, 0.0, 1.0) * 0.3, clampf(dt * 4.0, 0.0, 1.0))
		b.n.transform = Transform3D(Basis(Vector3(f.z, 0.0, -f.x), b.yat + 0.03 * sin(_saat * 5.0 + p.x)), Vector3(p.x, p.y + 0.12, p.z))
		return
	# Taşıyan kalmadı: sancak yere yatar
	b.yat = move_toward(b.yat, 1.45, dt * 2.0)
	b.n.transform.basis = Basis(Vector3.RIGHT, b.yat)


# ------------------------------------------------------------------

func _process(delta: float) -> void:
	_saat += delta
	_kare += 1
	var kam := get_viewport().get_camera_3d()
	var kp := kam.global_position if kam != null else Vector3.ZERO
	for i in _s.size():
		var s := _s[i]
		s.t += delta
		if s.yazildi:
			s.t = 0.0
			continue
		var u := absf(s.xf.origin.x - kp.x) + absf(s.xf.origin.z - kp.z)
		if (i + _kare) % (1 if u < 30.0 else 2 if u < 55.0 else 5) != 0:
			continue
		_adim(i, s, minf(s.t, 0.3))
		s.t = 0.0
	for m in _m:
		if m.hal == 0:
			_merdiven_adim(m)
	for b in _b:
		_sancak_adim(b, delta)
	_kati_t -= delta
	if _kati_t <= 0.0:
		_kati_t = 0.4
		_katilas()


## Oyuncunun dibindeki dikili siperlerin içinden yürünmez (hepsine gövde koymak yerine en yakın birkaçına)
func _katilas() -> void:
	var oy := get_tree().get_first_node_in_group("player") as Node3D
	if oy == null:
		return
	var p := oy.global_position
	var yakin: Array = []
	for s in _s:
		if not s.cati and s.w >= 1.0:
			var u := Vector2(s.yer.x - p.x, s.yer.z - p.z).length()
			if u < 7.0 and u > 1.1:
				yakin.append([u, s])
	yakin.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	while _kati.size() < mini(yakin.size(), KATI):
		var g := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var k := BoxShape3D.new()
		k.size = Vector3(EN, BOY, 0.16)
		c.shape = k
		c.position = Vector3(0, BOY * 0.5, 0)
		g.add_child(c)
		add_child(g)
		_kati.append(g)
	for i in _kati.size():
		if i < yakin.size():
			_kati[i].transform = (yakin[i][1] as S).xf
		else:
			_kati[i].position = Vector3(0, -300, 0)
