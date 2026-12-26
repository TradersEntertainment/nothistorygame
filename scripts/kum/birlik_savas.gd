extends Node3D
## SAVAŞ YÖNETİCİSİ: sahnedeki birlikleri (birlik.gd) tek benzetimde savaştırır; sahnede bir tanedir, ilk birlik kurar.
##   const KumSavas := preload("res://scripts/kum/birlik_savas.gd")
##   KumSavas.oynat(dugum)  ·  KumSavas.durdur(dugum)  ·  KumSavas.bul(dugum).bitti.connect(func(kazanan): ...)
## Benzetim saniyede 10 adım, ayrı iş parçacığında; ekranda iki adımın arası doldurulur. Zemin ve engel çarpışmadan okunur.
## Oyuncuyla ilgisi iki sayıdır: OYUNCU_OK / OYUNCU_VURUS (can), "oyuncu": "dusman" denen birlikler için.

const C := preload("res://scripts/kum/birlik_cekirdek.gd")
const Alan := preload("res://scripts/kum/birlik_alan.gd")
const Gorunus := preload("res://scripts/kum/birlik_gorunus.gd")
const Mermi := preload("res://scripts/kum/birlik_mermi.gd")
const Efekt := preload("res://scripts/kum/birlik_efekt.gd")
const Veri := preload("res://scripts/kum/birlik_veri.gd")

const PAY := 46.0                 # birliklerin çevresinde okunan alan (m)
const OYUNCU_OK := 10.0           # oyuncuya değen ok ya da kurşun
const OYUNCU_VURUS := 8.0
const OYUNCU_SEYIR := 0.65        # merminin değdiği yerde oyuncu bu kadar yakındaysa vurulur (m)
const SES_UZAK := 55.0
const GOVDE := 10                 # oyuncunun çevresinde katı duran (içinden geçilmeyen, vurulabilen) asker sayısı
const GOVDE_UZAK := 5.0

signal bitti(kazanan: String)
signal basladi

var cekirdek: C
var gorunus: Node3D
var mermi: Node3D
var _birlik: Array = []
var _gorev := -1
var _biriken := 0.0
var _hiz := 1.0
var _durak := false
var _calisiyor := false
var _kuruluyor := false
var _bitti_dendi := false
var _oyuncu_varis: Array = []      # [kalan sn, nokta, çıkış]
var _nisancilar: Array = []
var _ses_t := {}
var _kam := Vector3.INF
var _ileri := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


## Oyuncuya nişan almış asker: nisan_isaret.gd'nin baktığı küçük düğüm
class Nisanci:
	extends Node3D
	var isaret := true
	var kisi: Node3D
	var sure := 0.0
	var toplam := 1.0
	var asker := -1
	func bana_nisan() -> float:
		return clampf(1.0 - sure / toplam, 0.05, 1.0) if sure > 0.0 else 0.0


## Oyuncunun yanındaki askerin katı gövdesi: içinden geçilmez; oyuncunun silahı ona shot() / hurt() der
class Govde:
	extends StaticBody3D
	var asker := -1
	var savas: Node
	func shot(from: Vector3) -> void:
		savas.vur(asker, 200.0, from)
	func hurt(hasar: float, from := Vector3.INF, _x: Variant = null) -> void:
		savas.vur(asker, hasar, from)


## Uzaktan vurulabilen asker (oyuncunun tüfeği): Handgun.targets = func(): return savas.hedefler("b")
class Hedef:
	extends Node3D
	var asker := -1
	var savas: Node
	func shot(from: Vector3) -> void:
		savas.vur(asker, 200.0, from)


static func bul(d: Node) -> Node:
	var ag := d.get_tree()
	for s in ag.get_nodes_in_group("kum_savas"):
		if not s.is_queued_for_deletion():
			return s
	# Ağaca bir sonraki boşta girer; o ana dek grupta görünmez, aynı karede ikinci birlik ayrı savaş açmasın
	var bekleyen: Variant = ag.get_meta("kum_savas") if ag.has_meta("kum_savas") else null
	if is_instance_valid(bekleyen) and not (bekleyen as Node).is_inside_tree() and not (bekleyen as Node).is_queued_for_deletion():
		return bekleyen
	var s = new()
	ag.set_meta("kum_savas", s)
	s.name = "KumSavas"
	s.add_to_group("kum_savas")
	# En üstteki 3B düğüm: birlikler ayrı ayrı yerlere asılsa da savaş tektir
	var ust := d
	var p := d.get_parent()
	while p != null and p != ag.root:
		if p is Node3D:
			ust = p
		p = p.get_parent()
	if ust == d and d.get_parent() != null:
		ust = d.get_parent()
	ust.add_child.call_deferred(s)
	return s


static func oynat(d: Node) -> void:
	for b in _altindaki(d):
		b.basla()


static func durdur(d: Node) -> void:
	for s in d.get_tree().get_nodes_in_group("kum_savas"):
		s.dur()


static func _altindaki(d: Node) -> Array:
	var o := []
	if d.has_method("yerel_kutu") and d.has_method("devret"):
		o.append(d)
	for c in d.get_children():
		o.append_array(_altindaki(c))
	return o


func kat(b: Node) -> void:
	if b in _birlik:
		return
	_birlik.append(b)
	if _calisiyor:
		_ekle(b)


func cik(b: Node) -> void:
	_birlik.erase(b)
	if _birlik.is_empty():
		dur()


func birlikler(taraf := "") -> Array:
	return _birlik.filter(func(b: Node) -> bool: return taraf == "" or str(b.ayar["taraf"]) == taraf)


func sayim() -> Dictionary:
	_bekle()
	return cekirdek.sayim() if cekirdek != null else {}


func duraklat(ac: bool) -> void:
	_durak = ac


func hiz(k: float) -> void:
	_hiz = clampf(k, 0.05, 8.0)


## Zararsızca tekrar çağrılabilir: kuruluş bir sonraki fizik karesinde, bütün birlikler eklenmişken olur
func basla() -> void:
	if _calisiyor or _kuruluyor:
		return
	_kuruluyor = true
	_basla.call_deferred()


func _basla() -> void:
	if not is_inside_tree():
		await tree_entered
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not _kuruluyor or _birlik.is_empty():
		_kuruluyor = false
		return
	var r := Rect2(_v2(_birlik[0].global_position), Vector2.ZERO)
	var bas := []
	var tohum := 17
	for b in _birlik:
		r = r.expand(_v2(b.global_position))
		bas.append(b.global_position)
		tohum = hash([tohum, int(b.ayar.get("tohum", 1)), str(b.ayar["tur"]), int(b.ayar["sayi"])])
	var alan: Alan = Alan.oku(self, r.grow(PAY), bas)
	cekirdek = C.new(tohum, alan)
	_rng.seed = tohum
	for b in _birlik:
		var tv: Variant = b.ayar.get("taraf_veri")
		if tv is Dictionary and (tv as Dictionary).get("dusman") is Array:
			cekirdek.dusman[str(b.ayar["taraf"])] = tv["dusman"]
	gorunus = Gorunus.kur(self, cekirdek)
	mermi = Mermi.kur(self)
	_kuruluyor = false
	_calisiyor = true
	_bitti_dendi = false
	_biriken = 0.0
	for b in _birlik:
		_ekle(b)
	gorunus.adimla(_kam, _ileri)
	gorunus.yaz()
	gorunus.ara = 1.0
	basladi.emit()


func _ekle(b: Node) -> void:
	_bekle()
	var w: Transform3D = b.global_transform
	var q := cekirdek.birim_ekle(Veri.tur(str(b.ayar["tur"])), str(b.ayar["taraf"]), int(b.ayar["sayi"]), _v2(w.origin), atan2(w.basis.z.x, w.basis.z.z), b._sec(b.ayar))
	b.gorunus_ayari(q, b.ayar)
	q.set_meta("dugum", b)
	gorunus.birim_ekle(q)
	b.devret(q)


func dur() -> void:
	_kuruluyor = false
	if not _calisiyor:
		return
	_bekle()
	_calisiyor = false
	for b in _birlik:
		if is_instance_valid(b):
			b.devret(null)
	for d in [gorunus, mermi]:
		if d != null:
			d.queue_free()
	gorunus = null
	mermi = null
	cekirdek = null
	for n in _nisancilar:
		n.queue_free()
	_nisancilar.clear()
	for g in _govdeler:
		g.queue_free()
	_govdeler.clear()
	_oyuncu_varis.clear()


func emir(b: Node, tip: String, a: Variant = null, ek: Variant = null) -> void:
	if cekirdek == null or b.birim == null:
		return
	_bekle()
	if tip == "saldir":
		if not (a is Node) or a.birim == null:
			return
		a = a.birim.no
	cekirdek.emir(b.birim, tip, a, ek)


static func _v2(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _bekle() -> void:
	if _gorev >= 0:
		WorkerThreadPool.wait_for_task_completion(_gorev)
		_gorev = -1
		_sonuc()


func _exit_tree() -> void:
	if _gorev >= 0:
		WorkerThreadPool.wait_for_task_completion(_gorev)
		_gorev = -1


# ------------------------------------------------------------------ akış

func _process(dt: float) -> void:
	if not _calisiyor or _durak:
		return
	var kam := get_viewport().get_camera_3d()
	if kam != null:
		_kam = kam.global_position
		_ileri = -kam.global_basis.z
	mermi.hiz = _hiz
	_biriken += dt * _hiz
	if _gorev < 0 and not _hazir:
		_adim_at()
	if _biriken >= C.DT:
		if _gorev >= 0 and WorkerThreadPool.is_task_completed(_gorev):
			WorkerThreadPool.wait_for_task_completion(_gorev)
			_gorev = -1
			_hazir = true
		if _hazir:
			_hazir = false
			_biriken = minf(_biriken - C.DT, C.DT)
			_sonuc()
			_adim_at()
		else:
			_biriken = C.DT      # benzetim yetişemedi: son hâlde bekler, atlamaz
	gorunus.ara = clampf(_biriken / C.DT, 0.0, 1.0)
	_oyuncu_adim(dt * _hiz)


var _hazir := false


func _adim_at() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	cekirdek.oy_var = p != null and p.is_visible_in_tree() and not bool(p.get("is_down"))
	if p != null:
		cekirdek.oy_poz = _v2(p.global_position)
	_gorev = WorkerThreadPool.add_task(_is, true, "birlik")


func _is() -> void:
	cekirdek.adim()
	gorunus.adimla(_kam, _ileri)


## Adım bitti: satırlar ekran kartına, olaylar sahneye
func _sonuc() -> void:
	_hazir = false
	gorunus.yaz()
	for o: Array in cekirdek.olaylar:
		_olay(o)
	_govde_diz()


func _dugum(no: int) -> Node:
	return cekirdek.birimler[no].get_meta("dugum")


func _yer(p: Vector2, ek := 0.0) -> Vector3:
	return Vector3(p.x, cekirdek.alan.yukseklik(p) + ek, p.y)


func _uzak(p: Vector3) -> float:
	return 0.0 if _kam == Vector3.INF else p.distance_to(_kam)


## Aynı türden ses üst üste binmesin
func _ses(ad: String, yer: Vector3, db: float, perde: float, ara: float, uzak := SES_UZAK) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _uzak(yer) > uzak or t - float(_ses_t.get(ad, -9.0)) < ara:
		return
	_ses_t[ad] = t
	Efekt.ses(self, ad, yer, db, perde, uzak)


func _olay(o: Array) -> void:
	match str(o[0]):
		"durum":
			var b := _dugum(o[1])
			if is_instance_valid(b):
				b.durum_degisti.emit(C.DURUM_ADI[o[2]], C.DURUM_ADI[o[3]])
		"dagildi":
			var b := _dugum(o[1])
			if is_instance_valid(b):
				b.dagildi.emit()
		"ates":
			_atis(o)
		"top_ates":
			var a := _yer(o[3], 1.0)
			var y := _yer(o[4])
			var mz: Vector3 = gorunus.top_atis(int(o[1]), int(o[2]))
			if mz != Vector3.INF:
				a = mz
			var yn := (y - a).normalized()
			Efekt.namlu(self, a, yn, {"duman": 2.0, "ses": 2.0})
			if not bool(o[6]):
				mermi.gulle(a, y, float(o[5]))
			_tehdit(y, "top", float(o[5]))
		"gulle":
			mermi.sek(_yer(o[1]), Vector3((o[2] as Vector2).x, 0, (o[2] as Vector2).y), float(o[3]))
		"savustu":
			_ses("blade_clash", gorunus.asker_yeri(int(o[1])) + Vector3(0, 1.2, 0), -9.0, _rng.randf_range(0.85, 1.2), 0.16, 38.0)
		"sancak":
			gorunus.olay(o)
		"oldu":
			_ses("body_fall", gorunus.asker_yeri(int(o[1])), -10.0, _rng.randf_range(0.85, 1.1), 0.3, 30.0)
			if _uzak(gorunus.asker_yeri(int(o[1]))) < 45.0:
				Vfx.dust_puff(self, gorunus.asker_yeri(int(o[1])) + Vector3(0, 0.1, 0), 0.7)
		"oy_nisan":
			_nisan_al(int(o[1]), float(o[2]))
		"oy_vurus":
			var p := get_tree().get_first_node_in_group("player") as Node3D
			var a: Vector3 = gorunus.asker_yeri(int(o[1]))
			if p != null and p.has_method("hurt") and _v2(p.global_position).distance_to(_v2(a)) < float(o[3]) + 0.5:
				p.hurt(OYUNCU_VURUS, a)
		"bitti":
			if not _bitti_dendi:
				_bitti_dendi = true
				bitti.emit(str(o[1]))
				var s := {"kazanan": str(o[1]), "sayim": cekirdek.sayim(), "sure": cekirdek.tik * C.DT}
				for b in _birlik:
					b.bitti.emit(s)


## Atış: yay ok uçurur, tüfek alev ve duman çıkarır
func _atis(o: Array) -> void:
	var i := int(o[1])
	var sn := float(o[3])
	var a: Vector3 = gorunus.agiz(i)
	var h := _yer(o[2], 1.1 if int(o[5]) == C.OYUNCU else 0.0)
	if str(o[4]) == "yay":
		mermi.ok(a, h, sn)
		_ses("bow", a, -12.0, _rng.randf_range(0.9, 1.15), 0.09, 40.0)
	else:
		var yn := Vector3(sin(cekirdek.yon[i]), 0.02, cos(cekirdek.yon[i]))
		Efekt.namlu(self, a, yn, {"ses": -6.0 - _uzak(a) * 0.05})
	if int(o[5]) == C.OYUNCU:
		_oyuncu_varis.append([sn, h, a])
		for n: Nisanci in _nisancilar:
			if n.asker == i:
				n.sure = 0.0


func _tehdit(yer: Vector3, tur: String, sn: float) -> void:
	if _uzak(yer) < 40.0:
		load("res://scripts/combat/dost_tepki.gd").tehdit(get_tree(), yer, tur, sn)


# ------------------------------------------------------------------ oyuncu

## Bir askere dışarıdan hasar (oyuncunun silahı, patlama). asker: çekirdek numarası; yakin_asker() verir
func vur(asker: int, hasar: float, nereden := Vector3.INF) -> void:
	if cekirdek == null or asker < 0:
		return
	_bekle()
	cekirdek.yarala(asker, hasar, _v2(nereden) if nereden != Vector3.INF else cekirdek.poz[asker] + Vector2(0, 1), "oyuncu")


## Bir noktaya en yakın ayaktaki asker (yoksa -1). taraf: yalnız o taraftan
func yakin_asker(p: Vector3, r := 2.0, taraf := "") -> int:
	if cekirdek == null:
		return -1
	_bekle()
	var iyi := -1
	var u := r
	for i in cekirdek.n:
		var d := cekirdek.poz[i].distance_to(_v2(p))
		if d < u and cekirdek.durum[i] != C.OLU and (taraf == "" or cekirdek.taraflar[cekirdek.birimler[cekirdek.birim_no[i]].taraf] == taraf):
			u = d
			iyi = i
	return iyi


var _hedefler: Array = []

## Oyuncunun ateşli silahına hedef listesi: o taraftan ayakta, oyuncuya yakın en çok `en_cok` asker (o anki yerinde)
func hedefler(taraf := "", uzak := 90.0, en_cok := 48) -> Array:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if cekirdek == null or p == null:
		return []
	_bekle()
	var o := _v2(p.global_position)
	var l := []
	for i in cekirdek.n:
		var u := cekirdek.poz[i].distance_to(o)
		if u < uzak and cekirdek.durum[i] != C.OLU and (taraf == "" or cekirdek.taraflar[cekirdek.birimler[cekirdek.birim_no[i]].taraf] == taraf):
			l.append([u, i])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	l = l.slice(0, en_cok)
	while _hedefler.size() < l.size():
		var h := Hedef.new()
		h.savas = self
		add_child(h)
		_hedefler.append(h)
	for k in l.size():
		var h: Hedef = _hedefler[k]
		h.asker = l[k][1]
		h.remove_meta("gun_down")
		h.global_position = gorunus.asker_yeri(h.asker)
	return _hedefler.slice(0, l.size())


var _govdeler: Array = []

## Adım sonunda (benzetim durmuşken): oyuncunun çevresindekilere katı gövde
func _govde_diz() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	var l := []
	if p != null:
		var o := _v2(p.global_position)
		for i in cekirdek.n:
			if cekirdek.durum[i] != C.OLU:
				var u := cekirdek.poz[i].distance_squared_to(o)
				if u < GOVDE_UZAK * GOVDE_UZAK and u > 0.3:      # üst üste binen itmesin
					l.append([u, i])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	while _govdeler.size() < mini(GOVDE, l.size()):
		var g := Govde.new()
		g.savas = self
		g.set_meta("no_walk", true)
		g.set_meta("ball_through", true)      # arkadakinin oku, kurşunu yanındakine takılmaz
		g.add_to_group("kum_asker")
		var s := CollisionShape3D.new()
		var k := CapsuleShape3D.new()
		k.radius = 0.27
		k.height = 1.75
		s.shape = k
		s.position.y = 0.88
		g.add_child(s)
		g.position = Vector3(0, -500, 0)
		add_child(g)
		_govdeler.append(g)
	for k in _govdeler.size():
		var g: Govde = _govdeler[k]
		g.asker = int(l[k][1]) if k < l.size() else -1
		g.global_position = gorunus.asker_yeri(g.asker) if g.asker >= 0 else Vector3(0, -500, 0)


func _nisan_al(i: int, sn: float) -> void:
	var p := get_tree().get_first_node_in_group("player")
	var n: Nisanci = null
	for q: Nisanci in _nisancilar:
		if q.sure <= 0.0:
			n = q
	if n == null:
		n = Nisanci.new()
		n.kisi = n
		n.add_to_group("nisanci")
		add_child(n)
		_nisancilar.append(n)
	n.asker = i
	n.sure = sn
	n.toplam = maxf(sn, 0.1)
	n.global_position = gorunus.asker_yeri(i)
	if p is Player:
		load("res://scripts/combat/nisan_isaret.gd").kur(p)


func _oyuncu_adim(dt: float) -> void:
	for n: Nisanci in _nisancilar:
		n.sure = maxf(0.0, n.sure - dt)
	for v: Array in _oyuncu_varis.duplicate():
		v[0] -= dt
		if float(v[0]) > 0.0:
			continue
		_oyuncu_varis.erase(v)
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p == null or not p.has_method("hurt"):
			continue
		# Yerinden ayrılan ya da siper alan kurtulur
		if _v2(p.global_position).distance_to(_v2(v[1])) < OYUNCU_SEYIR and p is Player \
				and load("res://scripts/combat/nisanci.gd").acik_mi(self, v[2], p.global_position + Vector3(0, 1.1, 0), p):
			p.hurt(OYUNCU_OK, v[2])
