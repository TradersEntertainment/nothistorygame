extends Node3D
## GÜLLEYLE AÇILAN GEDİK (20o): bölüm başında sur sağlamdır, önünde moloz yoktur; her İSABET bir aşama açar (kör oynanış puanı,
## 26 Aralık: "ilk gülle değdiğinde açıklık ve moloz zaten hazır; üç atışın sonucu birbirine benziyor").
##   0 sağlam · 1 dişler ve üst sıralar düşer · 2 yüz taşı soyulur, ortası bele dek çöker · 3 gedik: moloz rampası hendeğe akar
## Yeni setin (SurSetSahne) kendi gediğini ve moloz yamacını örter, sırası gelince açar; zemin soruları (SurSet._moloz) da
## aşamaya uyar. Duvar aynı kesme taş deseniyle kurulur (desen dünya koordinatından gelir: ek yeri görünmez).
##   var yikim = SurYikim.kur(walls, sur)
##   yikim.ilerle(yer)          # isabet: sıradaki aşama, taş dökülür
##   yikim.gece(en)             # hücum: en (m) genişliğinde gedik, tam moloz

const KULE := preload("res://scripts/world/ist/sur_kule.gd")
const AG := preload("res://scripts/world/ist/sur_oyun_ag.gd")
const Yigilma := preload("res://scripts/npc/yigilma.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const SurDoku := preload("res://scripts/world/ist/sur_doku.gd")
const YARI := 4.0              # gediğin yarı eni (IstSurlar.GEDIK_W / 2)
const SIRA := 0.44             # taş sırası: kırık kenar sıra sıra basamaklanır
const PAY := 0.015             # duvarın iki yüzünün önünde: arkadaki kalıntıyla çakışıp titremesin

var walls: Node3D
var sur: SurSet
var asama := 0
var en := 0.0                  # gece açıklığı (m)
var ustunde: Array = []        # ilk isabette düşecek savunucular
var topcu: Array = []          # surdaki küçük topun iki topçusu: ikinci isabette topla birlikte düşer
var top: Node3D                # surdaki küçük top (gediğin sol ucu, ovaya bakar)
var _duvar: Node3D
var _yigin: Array = []         # 1. ve 2. aşamanın sur dibindeki taş yığını
var _rampa: Array = []         # setin kendi moloz yamacı (görüntü ve çarpışma)
var _moloz: Array = []
var _parca: Array = []         # dökülen taşlar: [ağ, hız, dönüş, taban y]


static func kur(p_walls: Node3D, p_sur: SurSet) -> Node3D:
	if p_sur == null or p_sur.eski_mi or p_walls.get("gedik_onarim") == null:
		return null
	var y: Node3D = load("res://scripts/level/sur_yikim.gd").new()
	y.name = "SurYikim"
	y.set("walls", p_walls)
	y.set("sur", p_sur)
	p_walls.add_child(y)
	return y


func _ready() -> void:
	_moloz = sur._moloz
	for r in (walls.get("gedik_onarim") as Node).get_children():
		if r is Node3D and r.name != "Asama":      # yamaç, taşları, ayak izleri, çarpışması (onarım katmanı ayrı)
			_rampa.append(r)
	_rampa_goster(false)
	for i in 2:
		_yigin.append(_yigin_kur(i + 1))
	_duvar_kur()
	_ustune_koy()
	_top_kur()


## Surdaki küçük topun ağzı (dünya); top düştüyse INF
func top_agzi() -> Vector3:
	return top.to_global(Vector3(0, 0.62, 1.0)) if is_instance_valid(top) else Vector3.INF


func _top_kur() -> void:
	top = Node3D.new()
	top.position = Vector3(-3.35, _tepe(), sur.dis_sur_z1() - 1.05)
	add_child(top)
	var agac := Color("4a3626")
	Props.set_pattern(Props.box(top, Vector3(0.5, 0.3, 1.3), Vector3(0, 0.3, -0.1), agac), agac.lightened(0.1), "wood")
	for x: float in [-0.3, 0.3]:
		Props.cyl(top, 0.22, 0.09, Vector3(x, 0.22, 0.25), agac.darkened(0.2), Vector3(0, 0, 90), 12)
	var tunc := Props.mat(Color("574a30")).duplicate() as StandardMaterial3D      # kararmış tunç (parlak turuncu ağız, düşünce boruya benziyordu)
	tunc.metallic = 0.15
	tunc.roughness = 0.6
	for s: Array in [[0.14, 1.7, 0.1, 0.11], [0.16, 0.12, 0.92, 0.16], [0.155, 0.1, 0.2, 0.155], [0.17, 0.16, -0.72, 0.17]]:
		Props.cyl(top, s[0], s[1], Vector3(0, 0.62, s[2]), Color("6e5426"), Vector3(90, 0, 0), 14, s[3]).material_override = tunc
	Props.cyl(top, 0.075, 0.03, Vector3(0, 0.62, 0.975), Color("0e0c0a"), Vector3(90, 0, 0), 10)
	for i in 2:
		var p := Person.new({"coat": [Color("6a5a3a"), Color("7a2a24")][i], "pants": Color("3a3a40"), "hat": "helm", "mustache": true, "skin": Color("e0b08a")})
		p.set_meta("no_talk", true)
		p.set_meta("no_rally", true)
		p.position = top.position + Vector3([-0.62, 0.7][i], 0, [-0.35, -0.75][i])
		p.rotation.y = [0.7, -0.5][i]
		add_child(p)
		if i == 1:
			p.set_activity("crouch")
		topcu.append(p)


## Top ve topçuları yıkılan duvarla aşağı gider
func _top_dus() -> void:
	if is_instance_valid(top):
		var t := top
		top = null
		_parca.append([t, Vector3(0.6, 1.5, 3.2), Vector3(0.8, 0.1, 0.5).normalized(), 0.25])
	_dussun(topcu)


func _dussun(l: Array) -> void:
	for p: Person in l:
		if is_instance_valid(p):
			Yigilma.baslat(p, {"itme": Vector3(randf_range(-0.8, 0.8), 0.6, -2.4), "h": 1.3, "v0": Vector3(0, 1.0, -1.6), "diz": 0.6, "sure": 2.0})
			_kaldir(p)
	l.clear()


## Üst sınır (dilim yereli değil, bölüm çerçevesi)
func _tepe() -> float:
	return sur.dis_yol_y()


## Duvarın x'teki kalan yüksekliği; kat 0 iç yüz, 1 çekirdek, 2 ova yüzü (yüz taşı önce dökülür)
func _kalan(x: float, kat: int, rng: RandomNumberGenerator) -> float:
	var t := absf(x)
	var h := _tepe()
	match asama:
		1:
			h -= 2.7 * maxf(0.0, 1.0 - pow(t / 3.0, 2.0)) + (0.9 if kat == 2 and t < 2.5 else 0.0)
		2:
			h -= 6.2 * maxf(0.0, 1.0 - pow(t / 3.7, 2.6)) + ([0.0, 0.5, 1.7][kat] if t < 3.2 else 0.0)
		3:
			var k := t - en * 0.5
			if k < 0.0:
				return -INF
			h = lerpf(h * 0.42, h * 0.97, clampf(k / maxf(YARI - en * 0.5, 0.3), 0.0, 1.0)) - ([0.0, 0.3, 0.9][kat])
	h += rng.randf_range(-0.55, 0.35) if h < _tepe() - 0.1 else 0.0
	return minf(_tepe(), snappedf(h, SIRA))


func _duvar_kur() -> void:
	if _duvar != null:
		_duvar.queue_free()
	_duvar = Node3D.new()
	_duvar.name = "Duvar"
	add_child(_duvar)
	var tas := IstSurlar.C_STONE.darkened(0.04)
	var z0 := sur.dis_sur_z0() - PAY
	var z1 := sur.dis_sur_z1() + PAY
	var dip := sur.teras_y() - 0.6
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453 + asama
	var ag = KULE.Ag.new()
	var ic = KULE.Ag.new()      # kırık yerde görünen çekirdek: harçlı moloz dolgu
	if asama == 0:
		ag.kutu(Vector3(0, dip, z0), Vector3.RIGHT, Vector3.BACK, YARI * 2.0, _tepe() - dip, z1 - z0)
		_kati(-YARI, YARI, _tepe(), z0, z1, dip)
	else:
		var n := 18
		for i in n:
			var xa := -YARI + YARI * 2.0 * i / n
			var xb := -YARI + YARI * 2.0 * (i + 1) / n
			var kalin := (z1 - z0) / 3.0
			var en_ust := -INF
			for kat in 3:
				var h := _kalan((xa + xb) * 0.5, kat, rng)
				if h < dip + 0.3:
					continue
				en_ust = maxf(en_ust, h)
				(ic if kat == 1 else ag).kutu(Vector3((xa + xb) * 0.5, dip, z0 + kalin * kat), Vector3.RIGHT, Vector3.BACK, xb - xa, h - dip, kalin)
			if en_ust > -INF:
				_kati(xa, xb, en_ust, z0, z1, dip)
	# Korkuluk ve dişler: sağlamken boydan boya, sonra yalnız iki uçta kalan
	for on: bool in [true, false]:
		var z := (sur.dis_sur_z1() - IstSurlar.PARAPET_T) if on else sur.dis_sur_z0()
		for i in 8:
			var xa := -YARI + i
			var orta := absf(xa + 0.5)
			if asama == 1 and orta < 3.2 or asama >= 2:
				continue
			ag.kutu(Vector3(xa + 0.5, _tepe(), z), Vector3.RIGHT, Vector3.BACK, 1.0, IstSurlar.PARAPET_H, IstSurlar.PARAPET_T, Color(1, 1, 1, 0.9))
			if i % 2 == 0:
				ag.kutu(Vector3(xa + 0.5, _tepe() + IstSurlar.PARAPET_H, z), Vector3.RIGHT, Vector3.BACK, 1.0, 0.6, IstSurlar.PARAPET_T, Color(1, 1, 1, 0.9))
	ag.mesh_ekle(_duvar, KULE._tas_mat(tas, 0), "Tas_YikimDuvar")
	ic.mesh_ekle(_duvar, Props.mat(Color("8d7f6a"), 0.0, false, "rubble"), "Tas_YikimCekirdek")
	SurDoku.uygula(_duvar, 0)      # setin sur taşı gölgelendiricisi: parça yanındaki duvardan sarı ve iri taşlı ayrılıyordu


func _kati(xa: float, xb: float, ust: float, z0: float, z1: float, dip: float) -> void:
	var b := StaticBody3D.new()
	b.set_meta("no_climb", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(xb - xa, ust - dip, z1 - z0)
	cs.shape = bs
	b.add_child(cs)
	b.position = Vector3((xa + xb) * 0.5, (ust + dip) * 0.5, (z0 + z1) * 0.5)
	_duvar.add_child(b)


## Sur dibinde biriken taş (1: dişlerden dökülen alçak yığın, 2: göğüs boyu yamaç)
func _yigin_kur(k: int) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Yigin%d" % k
	add_child(kok)
	var z1 := sur.dis_sur_z1()
	var ty := sur.teras_y()
	var pts: Array = [Vector2(z1 - 0.4, ty + 1.5), Vector2(z1 + 0.7, ty + 1.25), Vector2(z1 + 2.2, ty + 0.5), Vector2(z1 + 3.6, ty + 0.03)]
	if k == 2:
		pts = [Vector2(z1 - 0.4, ty + 3.5), Vector2(z1 + 1.0, ty + 3.0), Vector2(z1 + 3.2, ty + 1.5), Vector2(z1 + 5.4, ty + 0.5), Vector2(z1 + 6.8, ty + 0.03)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + k
	AG._tumsek(kok, 0.0, pts, 2.6 if k == 1 else 4.6, 1.5, func(_z: float) -> float: return ty, IstSurlar.C_STONE.darkened(0.12), "Toprak_YikimYigin", rng)
	var taslar: Array = []
	for i in (26 if k == 1 else 44):
		var x := rng.randfn(0.0, 1.7 + 0.5 * k)
		var z := z1 + 0.5 + absf(rng.randfn(0.0, 1.5 + k))
		taslar.append([Vector3(x, maxf(ty, AG._profil_y(pts, z) if absf(x) < 2.0 + 0.6 * k else ty), z), rng.randf_range(0.14, 0.5), rng.randf() < 0.2])
	preload("res://scripts/level/moloz.gd").serp(kok, taslar, rng, "Tas_Yikim", Color(0.8, 0.74, 0.66))
	_ac(kok, false)
	return kok


func _ac(n: Node, acik: bool) -> void:
	(n as Node3D).visible = acik
	for b in ([n] if n is StaticBody3D else []) + n.find_children("*", "StaticBody3D", true, false):
		(b as StaticBody3D).collision_layer = 1 if acik else 0


func _rampa_goster(acik: bool) -> void:
	for r: Node in _rampa:
		_ac(r, acik)
	sur._moloz = _moloz if acik else []


## Sağlam surun üstünde, gülleyi bekleyen iki savunucu
func _ustune_koy() -> void:
	for i in 2:
		var p := Person.new({"coat": [Color("7a2a24"), Color("5a6a7a")][i], "pants": Color("3a3a40"), "hat": "helm", "mustache": true, "beard": i == 0,
			"skin": Color("e0b08a")})
		p.set_meta("no_talk", true)
		p.set_meta("no_rally", true)
		p.position = Vector3([-1.5, 0.6][i], _tepe(), sur.dis_yol_on_z() - 0.35)
		p.rotation.y = [0.25, -0.3][i]
		add_child(p)
		p.equip("spear" if i == 0 else "spear_shield")
		ustunde.append(p)


## İsabet: sıradaki aşama açılır. yer: güllenin değdiği nokta
func ilerle(yer := Vector3.INF) -> void:
	if asama >= 3:
		return
	asama += 1
	en = YARI * 2.0
	var z := sur.dis_sur_z1() + 0.3
	var at := Vector3(clampf(yer.x, -2.5, 2.5) if yer != Vector3.INF else 0.0, [0.0, _tepe() - 1.2, 4.6, 2.6][asama], z)
	_duvar_kur()
	for i in _yigin.size():
		_ac(_yigin[i], asama == i + 1)
	if asama == 3:
		_rampa_goster(true)
		_ortu_kur()
	_dokul(at, [0, 16, 26, 38][asama])
	Vfx.masonry(walls, at, [0.0, 1.0, 1.35, 1.7][asama], Vector3(0, 0.45, 1.0))
	for i in asama + 1:
		Vfx.dust(walls, Vector3(at.x + randf_range(-3.0, 3.0), sur.teras_y() + 0.6 + i * 1.4, z + randf_range(0.6, 2.2)), 2.2 + 0.5 * asama)
	Audio.sfx_at("moloz" if asama < 2 else "cokme", at, -5.0 + asama, [1.0, 1.05, 0.98, 0.9][asama], 12.0, 200.0)
	Fx.trauma(0.2 + 0.12 * asama)
	_dussun(ustunde)
	if asama >= 2:
		_top_dus()


func _kaldir(p: Person) -> void:
	await get_tree().create_timer(1.6, false).timeout
	if is_instance_valid(p):
		p.queue_free()


## Gece hücumu: gedik en metre açık, moloz yamacı tam (ıska geçen günün ardından dar)
func gece(p_en: float) -> void:
	asama = 3
	en = clampf(p_en, 3.0, YARI * 2.0)
	_duvar_kur()
	for y in _yigin:
		_ac(y, false)
	_rampa_goster(true)
	_ortu_kur()
	for n in ustunde + topcu + [top]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	ustunde.clear()
	topcu.clear()
	top = null


const YIGIN_RENK := Color("7c705c")      # surlar.gd "GedikMoloz" ile aynı: açık taş renginde örtü gece beyaz levha okunuyordu

## Gediğin eşiği: duvarın kopan dibi iki yanda düz, kapkara bir taş döşeme gibi açıkta kalıyordu. Üstü dökülen toprak ve
## kırıkla örtülür; duvarın uçlarına doğru yükselir. Çarpışmasız (en çok bir karış)
const ORTU_IC := 0.9              # orta yolun yarı eni: yığının sırtı zaten toprak
const ORTU_YUKSEK := 0.34         # duvar ucundaki kalınlık (m)
const ORTU_TAS := 150
var _ortu: Node3D

func _ortu_kur() -> void:
	if is_instance_valid(_ortu):
		_ortu.queue_free()
	_ortu = Node3D.new()
	_ortu.name = "GedikEsigi"
	add_child(_ortu)
	var kok := _ortu
	for i in 2:      # yıkılan parçanın çarpışması kalksın: zemin ışınla ölçülür
		await get_tree().physics_frame
	if not is_instance_valid(kok) or kok.is_queued_for_deletion():
		return
	var zemin := func(x: float, z: float) -> float:
		var y0 := sur.on_rubble(Vector3(x, 0, z)).y
		var y1 := Unclip.floor_y(self, Vector3(x, y0, z), 1.2, 2.5)
		return y0 if is_nan(y1) else maxf(y0, y1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	var nz := FastNoiseLite.new()
	nz.seed = 31
	nz.frequency = 0.35
	var hw := en * 0.5 + 0.35
	var za := sur.dis_sur_z0() - 0.7
	var zb := sur.dis_sur_z1() + 0.6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NX := 10
	var NZ := 12
	for yan: float in [-1.0, 1.0]:
		for i in NX + 1:
			for j in NZ + 1:
				var u := float(i) / NX
				var v := float(j) / NZ
				var x := yan * lerpf(ORTU_IC, hw, u)
				var z := lerpf(za, zb, v)
				var kenar := minf(1.0, minf(v, 1.0 - v) * 5.0) * minf(1.0, u * 4.0)      # kenarları yere dalar
				var y: float = float(zemin.call(x, z)) + lerpf(-0.12, 0.05 + ORTU_YUKSEK * u * u + 0.07 * nz.get_noise_2d(x * 3.0, z * 3.0), kenar)
				st.set_color(Color.WHITE)
				st.add_vertex(Vector3(x, y, z))
	for k in 2:
		var t0 := k * (NX + 1) * (NZ + 1)
		for i in NX:
			for j in NZ:
				var a := t0 + i * (NZ + 1) + j
				var b := a + NZ + 1
				for q: int in ([a, b + 1, b, a, a + 1, b + 1] if k == 0 else [a, b, b + 1, a, b + 1, a + 1]):
					st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Toprak_GedikEsigi"
	mi.mesh = st.commit()
	mi.material_override = Moloz.toprak_mat(YIGIN_RENK)
	mi.set_meta("no_walk", true)
	kok.add_child(mi)
	var ts: Array = []
	for i in ORTU_TAS:
		var u := pow(rng.randf(), 0.6)
		var x := lerpf(ORTU_IC, hw, u) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := rng.randf_range(za + 0.2, zb)
		ts.append([Vector3(x, float(zemin.call(x, z)) + ORTU_YUKSEK * u * u * 0.8, z), 0.07 + 0.34 * pow(rng.randf(), 2.2) * (0.5 + u), rng.randf() < 0.35])
	Moloz.serp(kok, ts, rng, "Tas_Esik", Color(0.76, 0.68, 0.58))


## Kopan taşlar: surdan ovaya savrulur, sur dibine düşüp kalır
## Beşte üçü biçimsiz kırık taş, gerisi harcıyla kopmuş duvar parçası (sıra taş, tuğla hatıl, moloz dolgu). Örgü desenli düzgün
## taşlardı: yere düşünce gediğin dibinde kızıl şeritli dev kutular olarak kalıyorlardı.
static var _tas_ag: Array = []

func _dokul(at: Vector3, n: int) -> void:
	if _tas_ag.is_empty():
		for i in 6:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			Moloz._ekle(st, Moloz.kiriklar()[i % 3], Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 1.0))),
				((Moloz.TAS_RENK[i % 5] if i < 5 else Moloz.TUGLA_RENK[1]) as Color).darkened(0.18) * Color(0.92, 0.85, 0.75), 0.3)
			_tas_ag.append(st.commit())
	for i in n:
		var t := MeshInstance3D.new()
		var b := 0.16 + 0.5 * pow(randf(), 1.8)
		if i % 5 < 3:
			t.mesh = _tas_ag[(i + asama) % _tas_ag.size()]
			t.scale = Vector3.ONE * b
		else:
			t.mesh = Moloz.duvar_parcalari()[Moloz.parca_turu(i + asama)]
			var k := randf_range(0.32, 0.62)
			t.scale = Vector3.ONE * k
			b = k * 1.1
		t.material_override = Moloz.tas_mat()
		t.set_meta("no_walk", true)
		add_child(t)
		t.position = at + Vector3(randf_range(-2.4, 2.4), randf_range(-1.0, 1.4), randf_range(0.0, 0.5))
		_parca.append([t, Vector3(randf_range(-3.0, 3.0), randf_range(-0.5, 5.0), randf_range(1.5, 7.5)), Vector3(randf(), randf(), randf()).normalized(), b * 0.25])


func _process(delta: float) -> void:
	for i in range(_parca.size() - 1, -1, -1):
		var a: Array = _parca[i]
		var t: Node3D = a[0]
		var v: Vector3 = a[1]
		v.y -= 9.8 * delta
		t.position += v * delta
		t.rotate(a[2], delta * 5.0)
		var y := sur.dis_zemin_y(t.position.x, t.position.z) + float(a[3])
		if t.position.y <= y and v.y < 0.0:
			t.position.y = y
			if v.y < -4.0:      # bir kez seker
				a[1] = Vector3(v.x * 0.35, -v.y * 0.22, v.z * 0.35)
				continue
			_parca.remove_at(i)
			continue
		a[1] = v
