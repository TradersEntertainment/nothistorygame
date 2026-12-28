extends RefCounted
## ARA POZ (28 Aralık, kasma): kişinin tam hesabı (GDeri) artık her karede değil, kişi sırası (kisi_sirasi.gd) gerek görünce yapılıyor. Tam
## hesabın pozu (B) birden çizilmez: ekrandaki pozdan (A) B'ye bir aralık boyunca her karede geçilir; hareket akar, basamaklanmaz.
## Yalnız kemikler, model düğümü ve ele/gövdeye takılı eşya yazılır; hepsi AYNI oranda gider: el aletten, ayak yerden ayrılmaz.
## Yakında yürüyende geçiş kökün ebeveyni uzayındadır (kok): basan ayak dünyada durur. Uzakta ve duranda model kökle gider.
## Tam hesaptan önce geri(): iskelet, model ve eşya son TAM poza BİRE BİR döner (GDeri'nin geri aldığı ek dönüşler iskelette kendi
## yazdığını bekler; yuvarlanmış değer eğilmeyi biriktirirdi). KISI_ARA0=1: kapalı (poz tam hesapta birden değişir).

static var acik := not OS.has_environment("KISI_ARA0")
const YAKIN := 14.0
const SURE_EN := 0.7             # sn: en uzun geçiş
const PAY := 1.12                # beklenen aralıktan biraz uzun: hesap gecikince duraklamasın
const AYNI := 0.99999994         # iki dönüş aynı (0,04 dereceden az)
const PIKSEL := 0.4              # bundan az oynayacaksa bu kare yazılmaz
const DON_ANI := 0.9925          # kökün bir karedeki ani dönüşü (cos 7 derece): gövde geri kalır, sonra döner
const ISIN := 1.0                # m: ışınlanma
const ANA := ["Hip", "Pelvis", "Waist", "Spine", "NeckTwist", "Head", "Clavicle", "Upperarm", "Forearm", "Hand", "Thigh", "Calf", "Foot"]
const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")

static var say := PackedInt64Array([0, 0, 0])      # ölçüm: yazılan kare, geri, us
static var don0 := OS.has_environment("KISI_ARADON0")
static var sina := OS.has_environment("KISI_ARA_SINA")      # geri()'nin bire bir olduğunu sınar
static var sina_kotu := 0

var g: Node                      # GDeri
var sr                           # KisiSirasi.K
var kisi: Node3D
var sk: Skeleton3D
var m: Node3D                    # model
var suruyor := false             # A'dan B'ye geçiş sürüyor
var kirli := false               # iskelette / modelde / eşyada B yerine ara değer var
var kok := false                 # geçiş kökün ebeveyni uzayında
var kem := PackedInt32Array()
var ana := PackedByteArray()
var aq: Array[Quaternion] = []
var bq: Array[Quaternion] = []
var cq: Array[Quaternion] = []   # çizilen
var ay := PackedVector3Array()
var by := PackedVector3Array()
var cy := PackedVector3Array()
var ao := PackedVector3Array()
var bo := PackedVector3Array()
var co := PackedVector3Array()
var deg := PackedInt32Array()    # bu geçişte dönen kemikler (kem sırası)
var dkon := PackedInt32Array()   # yeri / ölçüsü değişen
var ga := Transform3D()          # iskeletin yeri (kisi ya da ebeveyn uzayında): A, B, çizilen
var gb := Transform3D()
var gc := Transform3D()
var mb := Transform3D()          # model.transform (B)
var sky := Transform3D()         # iskelet -> model
var t := 0.0
var sure := 0.1
var _bek := 0.0
var _u := 1.0                    # son yazılan oran
var _onk := Transform3D()        # kökün geçen karedeki yeri
var _ilk := true
var _es: Array[E] = []
var _es_ls: Array = []           # listenin kurulduğu _cz_ls
var _piv := {}                   # bebek pivotu -> kemik
var _gogus := -1
var _sn: Array = []


class E extends RefCounted:
	var n: Node3D
	var par: Node
	var b := 0                   # izlediği kemik
	var ra := Transform3D()      # kemiğe göre yeri: A, B, çizilen
	var rb := Transform3D()
	var rc := Transform3D()
	var yerel := Transform3D()   # B'deki yerel dönüşümü
	var yaz := Transform3D()     # bizim yazdığımız yerel dönüşüm
	var yazdi := false
	var var_mi := false


static func kur(gd: Node, k) -> RefCounted:
	if not acik or gd._ayna_n != null:
		return null
	var a = (load("res://scripts/npc/ara_poz.gd") as GDScript).new()
	a.g = gd
	a.sr = k
	a.kisi = gd.kisi
	a.sk = gd.skel
	a.m = gd.model
	for i in a.sk.get_bone_count():
		var ad: String = a.sk.get_bone_name(i)
		if Yuz.yuz_kemigi(ad):
			continue
		a.kem.append(i)
		var an := 0
		for x: String in ANA:
			if ad.ends_with(x) or ad.contains(x + "0"):
				an = 1
				break
		a.ana.append(an)
		if a._gogus < 0 and ad.contains("Spine02"):
			a._gogus = i
	if a._gogus < 0:
		a._gogus = maxi(gd._hip_i, 0)
	for z: Dictionary in gd._zincir:
		for p in z["piv"]:
			if p is Node3D:
				a._piv[p] = int((z["kem"] as Array)[2])
	var r: Rig = gd.rig
	if r.head != null and gd._bas_i >= 0:
		a._piv[r.head] = gd._bas_i
	if r.body != null:
		a._piv[r.body] = a._gogus
	return a


func _uzay(kk: bool) -> Transform3D:
	if not kk:
		return kisi.global_transform
	var e := kisi.get_parent() as Node3D
	return e.global_transform if e != null else Transform3D.IDENTITY


## Kökü dünyada kıpırdayan ya da dünyadaki bir şeye bağlı olan: ayağı dünyada sabit tutulmaz, kökle gider
func _bagli() -> bool:
	return kisi.has_meta("grip_tw") or kisi.has_meta("geri_yuru") or g.rig.lock > 0 or g.rig.activity == "ride" or g.rig.activity == "row"


## Tam hesap bitti (iskelette B var). kes: geçişsiz, B hemen çizilir. dt: bu karenin süresi
func al(aralik: float, kes: bool, dt: float) -> void:
	var gx := sk.global_transform
	var yk: bool = sr.d < YAKIN and (sr.hiz > 0.05 or sr.don > 0.1) and not _bagli()
	var s1 := _uzay(yk)
	var x := kisi.global_transform
	var u0 := _uzay(kok)
	if not don0 and not kok and not _ilk and not _bagli() and x.origin.distance_to(_onk.origin) < ISIN:
		u0 = _onk if yk else Transform3D(_onk.basis, x.origin)      # son ÇİZİLEN karedeki dönüş: kök bu karede birikmiş süreyle döndü, gövde birden dönmesin
	var once := s1.affine_inverse() * u0 * gc
	_onk = x
	kok = yk
	gb = s1.affine_inverse() * gx
	mb = m.transform
	sky = gx.affine_inverse() * m.global_transform
	var n := kem.size()
	if _ilk:
		_ilk = false
		kes = true
		bq.resize(n)
		by.resize(n)
		bo.resize(n)
	for i in n:
		var b := kem[i]
		bq[i] = sk.get_bone_pose_rotation(b)
		by[i] = sk.get_bone_pose_position(b)
		bo[i] = sk.get_bone_pose_scale(b)
	kirli = false
	_bek = 1e9
	_esya_oku()
	if kes or aralik <= dt * 1.4:
		cq = bq.duplicate()
		cy = by.duplicate()
		co = bo.duplicate()
		gc = gb
		for e in _es:
			e.rc = e.rb
		suruyor = false
		return
	ga = once
	aq = cq.duplicate()
	ay = cy.duplicate()
	ao = co.duplicate()
	deg.clear()
	dkon.clear()
	var uz: bool = sr.d > YAKIN
	for i in n:
		if absf(aq[i].dot(bq[i])) < AYNI:
			if uz and ana[i] == 0:
				cq[i] = bq[i]
			else:
				deg.append(i)
		if ay[i] != by[i] or ao[i] != bo[i]:
			dkon.append(i)
	for e in _es:
		e.ra = e.rc
	sure = clampf(aralik * PAY, dt, SURE_EN)
	t = 0.0
	suruyor = true
	kare(dt)


## Tam hesabı olmayan kare (ve al'ın kendi karesi)
func kare(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_kare(dt)
	say[2] += Time.get_ticks_usec() - t0


func _kare(dt: float) -> void:
	var x := kisi.global_transform
	if not kok and x.basis.z.dot(_onk.basis.z) < DON_ANI and x.origin.distance_to(_onk.origin) < ISIN and not _bagli():
		# Kök bir karede döndürüldü (sahne betiği): gövde yerinde kalır, sıradaki tam hesap doğal hızla döndürür
		var f := _uzay(true).affine_inverse() * _onk
		ga = f * ga
		gb = f * gb
		gc = f * gc
		kok = true
		sr.t = INF
	elif kok and x.origin.distance_to(_onk.origin) > ISIN:      # ışınlandı: kökle git
		gb = _onk.affine_inverse() * _uzay(true) * gb
		ga = gb
		gc = gb
		kok = false
		sr.t = INF
	_onk = x
	if not suruyor and not kok:
		return
	var u := 1.0
	if suruyor:
		t += dt
		_bek += (sr.v + (sr.hiz if kok else 0.0)) * dt * sr.px
		u = minf(t / sure, 1.0)
		if _bek < PIKSEL and u < 1.0:
			if not kok:
				return
		else:
			_bek = 0.0
			_u = u
			if u >= 1.0:
				for i in deg:
					cq[i] = bq[i]
					sk.set_bone_pose_rotation(kem[i], bq[i])
				for i in dkon:
					cy[i] = by[i]
					co[i] = bo[i]
					sk.set_bone_pose_position(kem[i], by[i])
					sk.set_bone_pose_scale(kem[i], bo[i])
				gc = gb
				suruyor = false
			else:
				for i in deg:
					var q := aq[i].slerp(bq[i], u)
					cq[i] = q
					sk.set_bone_pose_rotation(kem[i], q)
				for i in dkon:
					cy[i] = ay[i].lerp(by[i], u)
					co[i] = ao[i].lerp(bo[i], u)
					sk.set_bone_pose_position(kem[i], cy[i])
					sk.set_bone_pose_scale(kem[i], co[i])
				gc = ga.interpolate_with(gb, u)
			if not g._bassiz:
				sk.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	say[0] += 1
	kirli = true
	if not suruyor and not kok:
		geri()      # bitti: her şey B'de, bire bir
	else:
		m.transform = (m.get_parent() as Node3D).global_transform.affine_inverse() * _uzay(kok) * gc * sky
		if not _es.is_empty():
			_esya_yaz(_u)
	g._ciz_model(false)


## Sıradaki tam hesaptan (ve bebeğin adımından) ÖNCE: iskelet, model ve eşya son tam poza bire bir
func geri() -> void:
	if not kirli:
		return
	kirli = false
	say[1] += 1
	for i in deg:
		sk.set_bone_pose_rotation(kem[i], bq[i])
	for i in dkon:
		sk.set_bone_pose_position(kem[i], by[i])
		sk.set_bone_pose_scale(kem[i], bo[i])
	m.transform = mb
	for e in _es:
		if e.yazdi:
			e.yazdi = false
			if is_instance_valid(e.n) and e.n.get_parent() == e.par and e.n.transform == e.yaz:      # başkası oynattıysa onunki kalır
				e.n.transform = e.yerel
	if sina:
		for i in kem.size():
			if sk.get_bone_pose_rotation(kem[i]) != bq[i] or sk.get_bone_pose_position(kem[i]) != by[i] or sk.get_bone_pose_scale(kem[i]) != bo[i]:
				sina_kotu += 1
				if sina_kotu % 40 == 1:
					print("ARA_SINA %s %s dq=%s dp=%s ds=%s kare=%d" % [kisi.name, sk.get_bone_name(kem[i]), str(sk.get_bone_pose_rotation(kem[i]) - bq[i]), str(sk.get_bone_pose_position(kem[i]) - by[i]), str(sk.get_bone_pose_scale(kem[i]) - bo[i]), Engine.get_process_frames()])


## Eşyanın tam hesaptaki yeri (ara değerle çizilirken de): GDeri._alet_uclari alet oynadı mı diye buna bakar
func b_yeri(n: Node3D) -> Transform3D:
	if kirli:
		for e in _es:
			if e.n == n:
				return (n.get_parent() as Node3D).global_transform * e.yerel if e.yazdi and n.transform == e.yaz else n.global_transform
	return n.global_transform


## Bebeğin eline, başına, gövdesine takılı görünen eşya (kılıç, mızrak, kalkan, tepsi, sadak): izleyeceği kemikle
func _esya_oku() -> void:
	if not is_same(_es_ls, g._cz_ls):
		_es_ls = g._cz_ls
		var eski := {}
		for e in _es:
			eski[e.n] = e
		_es.clear()
		var kokte: Array = []
		var ts = kisi.get("_tools")
		if ts is Array:
			kokte.append_array(ts)
		kokte.append(kisi.get("_carried"))
		var gor := {}
		for c in _es_ls:
			if not is_instance_valid(c) or c == m or m.is_ancestor_of(c):
				continue
			var n := c as Node3D
			var p := n.get_parent()
			while p != null and p != kisi and not _piv.has(p):
				n = p as Node3D
				p = p.get_parent() if n != null else null
			if n == null or p == null or gor.has(n) or (p == kisi and not n in kokte):
				continue
			gor[n] = true
			var e: E = eski.get(n)
			if e == null or e.par != p:
				e = E.new()
				e.n = n
				e.par = p
				e.b = int(_piv.get(p, _gogus))
			_es.append(e)
	var gx := sk.global_transform
	for e in _es:
		if not is_instance_valid(e.n) or e.n.get_parent() != e.par:
			e.yazdi = false
			_es_ls = []
			continue
		e.yerel = e.n.transform
		e.rb = (gx * sk.get_bone_global_pose(e.b)).affine_inverse() * e.n.global_transform
		if not e.var_mi:
			e.var_mi = true
			e.rc = e.rb


func _esya_yaz(u: float) -> void:
	var gx := sk.global_transform
	for e in _es:
		if not is_instance_valid(e.n) or e.n.get_parent() != e.par:
			continue
		if e.yazdi and e.n.transform != e.yaz:      # başkası oynatıyor (tween, sahne): sıradaki karede tam hesap
			sr.t = INF
			e.yazdi = false
			continue
		e.rc = e.rb if u >= 1.0 or e.ra == e.rb else e.ra.interpolate_with(e.rb, u)
		e.n.global_transform = gx * sk.get_bone_global_pose(e.b) * e.rc
		e.yaz = e.n.transform
		e.yazdi = true
