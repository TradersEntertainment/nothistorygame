class_name Yikim
extends Node3D
## GEDİK: surun vurulan dilimi, 4 aşama. Sahneler alet/gedik_yap.gd'den (pismis/gedik_0..3.scn), ölçüler tanımdan ("saha" → "yikinti").
## vur(aşama, yer, güç): duvar bir anda değişmez. Yeni aşama görünür ama kopacak öbekler boşluğu tam doldurur; sonra
##   1) vuruş yerinden dışarı çatlak dalgası yürür, öbekler birkaç santim ayrılır   2) vurulan yer fırlar, üstü desteksiz kalıp öne devrilir
##      ("levha": o yüksekliğin üstü tek parça hâlinde yatar, sonra dağılır)         3) yere inen öbek taşa bölünür, inen kadar yığın büyür
##   4) kenardan bir süre daha küçük taşlar dökülür.
## Fizik motoru yok. indi(yer, boy): bir öbek yere vurdu (ses ve sarsıntı dışarıda bağlanır).

signal indi(yer: Vector3, boy: float)

const TAS_N := 70
const TUGLA_N := 22
const YER_CEKIMI := 10.5
const DALGA := 34.0        # çatlağın yürüyüşü (m/sn)

var saha: Saha
var asama := 0
var t: Dictionary          # tanım: saha.yikinti
var _en := 4.0             # dilimin yarı eni (m)
var _on := 0.0             # surun ön yüzü (z)
var _arka := 0.0
var _dip := 0.0            # önündeki zemin
var _sahne: Array = []
var _mm: Array[MultiMesh] = []
var _dg: Array[MultiMeshInstance3D] = []      # taş havuzlarının düğümleri: boşken gizli (örneksiz MultiMesh de bir kez çiziliyor)
var _tas: Array = [[], []]      # [konum, hız, dönüş, açısal hız, boy (Vector3), durum]  durum 0 uçar 1 sekti 2 durdu
var _sira := [0, 0]
var _obek: Array = []           # kopan öbekler
var _suren := false
var _sn := 0.0
var _eski := 0
var _inen := 0.0
var _top := 1.0
var _buy := 1.0                 # yığının boyu 0..1
var _dok := 0.0
var _guc := 1.0
var _levha: Array = []          # iki yandaki yatan levhalar: [menteşe, eksen, açı, açısal hız]
var _rng := RandomNumberGenerator.new()


func kur(s: Saha) -> void:
	saha = s
	t = s.t["yikinti"]
	position = Vector3(s.hedef.x, 0, 0)
	_en = s.t["gedik_yari_en"]
	_on = s.sur["dis_z"][1]
	_arka = s.sur["dis_z"][0]
	_dip = s.ova_y
	_goster(0)
	_sahne = s.set_._asama["gedik"]
	var m: Material = load("res://pismis/malz/tas.res")
	for q: Array in [[TAS_N, false], [TUGLA_N, true]]:
		_rng.seed = 5
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Tas.ag(_rng, m, q[1])
		mm.instance_count = q[0]
		mm.visible_instance_count = 0
		_mm.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-30, -12, 0), Vector3(60, 40, 50))
		mi.visible = false
		_dg.append(mi)
		add_child(mi)


func _goster(a: int) -> void:
	asama = a
	saha.asama = a
	saha.set_.asama("gedik", a)


## Isıtma: bütün aşamalar, düşecek öbekler ve taşlar birden çizilir
func hepsi() -> void:
	saha.set_.asama_hepsi("gedik")
	for n: Node3D in _sahne:
		for c: Node3D in n.get_children():
			c.visible = true
	for i in 2:
		_dg[i].visible = true
	for mm in _mm:
		mm.visible_instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(0, 2, _on + 3.0)))
		mm.set_instance_color(0, Color.WHITE)


# ------------------------------------------------------------------ biçim
## Aşamanın kesiti: x sütununda ayakta kalan yükseklik (m). p: tanımdaki aşama satırı, h: surun boyu. Üretici de bunu kullanır
static func profil(p: Dictionary, x: float, h: float) -> float:
	var u := absf(x - float(p.get("orta", 0.0)))
	var w: Array = p["yari_en"]      # [dipteki, tepedeki] yarı en: V biçimi
	var te: float = float(w[1]) * (1.0 if x > float(p.get("orta", 0.0)) else float(p.get("sol", 1.0)))
	return lerpf(p["taban"], h + 2.6, pow(clampf((u - float(w[0])) / maxf(0.1, te - float(w[0])), 0.0, 1.0), p.get("us", 1.0)))


func kalan(x: float, a: int) -> float:
	var h: float = saha.sur["dis_h"]
	return h + 1.2 if a == 0 or absf(x) >= _en else minf(h + 1.2, profil(t["asama"][a - 1], x, h))


## Dünya x'inde şu an duran yükseklik (gülle buradan geçer mi)
func kalan_simdi(x: float) -> float:
	var u := x - position.x
	return kalan(u, asama) if absf(u) < _en else 99.0


# ------------------------------------------------------------------ vuruş
func vur(yeni: int, yer: Vector3, guc := 1.0) -> void:
	_bitir()
	_eski = asama
	_goster(clampi(yeni, 0, 3))
	if asama <= _eski:
		return
	_rng.seed = 100 + asama
	_guc = guc
	_sn = 0.0
	_inen = 0.0
	_top = 0.0
	_dok = 0.9
	_obek.clear()
	_levha.clear()
	var y: Node3D = _sahne[asama]
	var e: Node3D = _sahne[_eski]
	e.visible = true      # eski yığın yenisi onu örtene dek durur
	e.get_node("Duvar").visible = false
	y.get_node("Kirik").visible = false
	_yigin(0.0)
	var vp := yer - position
	var lv: float = (t["asama"][asama - 1] as Dictionary).get("levha", 99.0)
	for s: float in [-1.0, 1.0]:
		_levha.append([Vector3(s * _en * 0.8, lv, _on), Vector3(1.0, 0.0, s * 0.42).normalized(), 0.0, 0.16 + _rng.randf() * 0.10])
	var kok: Node3D = y.get_node("Parca")
	kok.visible = true
	for d: MeshInstance3D in kok.get_children():
		var k := d.mesh.get_aabb()
		var c := k.get_center()
		var b := pow(k.size.x * k.size.y * k.size.z, 1.0 / 3.0)
		var uz := Vector2(c.x - vp.x, c.y - vp.y).length()
		var on := c.z > _on - 1.2
		var yon := Vector3((c.x - vp.x) / maxf(1.0, uz), (c.y - vp.y) / maxf(1.0, uz) * 0.5, 0.0)
		var o := {"d": d, "c": c, "p": c, "b": Basis.IDENTITY, "boy": b, "yari": k.size * 0.5, "hacim": k.size.x * k.size.y * k.size.z, "hal": 0, "levha": -1,
			"ta": uz / DALGA, "ay": yon * _rng.randf_range(0.01, 0.05) * guc + Vector3(0, -0.01, _rng.randf_range(0.02, 0.07) * guc) * (1.0 if on else 0.3),
			"ad": Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * 0.022 * guc, "v": Vector3.ZERO, "w": Vector3.ZERO, "tk": 0.0}
		var it := clampf(1.0 - uz / (2.3 + guc), 0.0, 1.0)      # vuruşun savurması
		if it > 0.05:
			o["tk"] = o["ta"] + _rng.randf_range(0.02, 0.10)
			o["v"] = Vector3(yon.x * 3.4 + _rng.randf_range(-1.0, 1.0), yon.y * 3.0 + _rng.randf_range(0.6, 2.6), _rng.randf_range(3.6, 7.0)) * (0.45 + 0.75 * it) * sqrt(guc) if on else Vector3(_rng.randf_range(-1, 1), 1.0, _rng.randf_range(-5.0, -2.0))
			o["w"] = Vector3(_rng.randf_range(0.5, 4.0), _rng.randf_range(-2.0, 2.0), -yon.x * 2.0 + _rng.randf_range(-1.5, 1.5))
		elif c.y > lv:
			o["levha"] = 0 if c.x < 0.0 else 1
			o["tk"] = 0.30 + _rng.randf_range(0.46, 0.80)      # levhada: bu açıya gelince kopar (radyan)
		else:      # desteksiz kalan üst: gecikip öne devrilir
			o["tk"] = o["ta"] + 0.18 + uz * 0.065 + _rng.randf_range(0.0, 0.20)
			var one := 1.0 if on or _rng.randf() < 0.55 else -1.0      # arka yaprağın bir kısmı içeri düşer
			o["v"] = Vector3(_rng.randf_range(-0.5, 0.5) - signf(c.x) * 0.3, _rng.randf_range(-0.2, 0.5), (_rng.randf_range(0.9, 2.2) if on else _rng.randf_range(2.0, 3.4)) * one)
			o["w"] = Vector3(_rng.randf_range(0.7, 1.9) * one, _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.6, 0.6))
		_top += o["hacim"]
		d.transform = Transform3D.IDENTITY
		d.visible = true
		_obek.append(o)
	for i in int(10 + 12 * guc):      # vuruş yerinden kopan ufak taşlar
		var a := _rng.randf() * TAU
		var u := sqrt(_rng.randf()) * 0.9
		_sac(vp + Vector3(cos(a) * u, sin(a) * u, 0.1), Vector3(cos(a) * _rng.randf_range(1, 5), sin(a) * _rng.randf_range(0, 4) + 2.0, _rng.randf_range(3.0, 11.0)) * sqrt(guc), 0.10 + 0.32 * pow(_rng.randf(), 2.0))
	_suren = true


func _yigin(b: float) -> void:
	_buy = clampf(b, 0.0, 1.0)
	if _sahne[asama].has_node("Yigin"):
		var y: Node3D = _sahne[asama].get_node("Yigin")
		var k := maxf(0.02, _buy)
		y.scale = Vector3(1.0, k, 1.0)
		y.position.y = (_dip - 0.75) * (1.0 - k)      # yerin altından büyür: başta zeminin üstünde ince bir örtü görünmez
		y.visible = _buy > 0.03


## Geçiş bitti: eski aşama kalkar, öbekler gizlenir, yığın tam boy
func _bitir() -> void:
	_suren = false
	_obek.clear()
	for i in _sahne.size():
		var n: Node3D = _sahne[i]
		n.visible = i == asama
		for c: Node3D in n.get_children():
			c.visible = c.name != "Parca"
	_yigin(1.0)


## Baştaki aşamaya sessizce geçer (adım atlama, geri sarma)
func kur_asama(a: int) -> void:
	_goster(a)
	_bitir()
	for i in 2:
		_tas[i].clear()
		_sira[i] = 0
		_mm[i].visible_instance_count = 0
		_dg[i].visible = false


## Havada taş kalmadı mı (kamera dökülme bitmeden dönmesin)
func dindi() -> bool:
	return not _suren or _inen >= _top * 0.985 and _buy > 0.97


# ------------------------------------------------------------------ zemin
## O noktada taşın duracağı yer: ova ya da büyüyen yığın; duvarın içinde ayakta kalan gövde
func _taban(x: float, z: float) -> float:
	if z < _on - 0.05 and z > _arka and absf(x) < _en:
		var k := kalan(x, asama)
		if k > 1.6:
			return k
	var a: float = saha.set_.yukselti(position.x + x, z, _eski)
	var b: float = saha.set_.yukselti(position.x + x, z, asama)
	if is_nan(a) or is_nan(b):
		return saha.zemin_y(position.x + x, z)
	return lerpf(a, b, _buy) if b > a else b


# ------------------------------------------------------------------ küçük taşlar
func _sac(p: Vector3, h: Vector3, boy: float) -> void:
	var tur := 1 if _rng.randf() < 0.22 else 0
	var l: Array = _tas[tur]
	var b := Vector3(boy, boy * _rng.randf_range(0.7, 1.1), boy * _rng.randf_range(0.7, 1.1))
	if tur == 1:
		b = Vector3.ONE * clampf(boy, 0.16, 0.36)
	var q := [p, h, Basis.from_euler(Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU), Vector3(_rng.randf_range(-8, 8), _rng.randf_range(-5, 5), _rng.randf_range(-8, 8)), b, 0]
	var i: int = _sira[tur] % _mm[tur].instance_count      # havuz dolunca en eski taşın yeri alınır
	_sira[tur] += 1
	if i < l.size():
		l[i] = q
	else:
		l.append(q)
	_mm[tur].visible_instance_count = l.size()
	_dg[tur].visible = true
	_mm[tur].set_instance_color(i, (Color(1.06, 1.0, 0.92) if tur == 0 else Color.WHITE) * _rng.randf_range(0.85, 1.15))
	_mm[tur].set_instance_transform(i, Transform3D((q[2] as Basis) * Basis.from_scale(b), p))


func _taslar(dt: float) -> bool:
	var suren := false
	for tur in 2:
		var l: Array = _tas[tur]
		for i in l.size():
			var q: Array = l[i]
			if q[5] >= 2:
				continue
			suren = true
			q[1].y -= YER_CEKIMI * dt
			q[0] += q[1] * dt
			var w: Vector3 = q[3]
			if w.length() > 0.01:
				q[2] = Basis(w.normalized(), w.length() * dt) * (q[2] as Basis)
			var p: Vector3 = q[0]
			var yer: float = _taban(p.x, p.z) + q[4].y * 0.22
			if p.y < yer:
				q[0].y = yer
				var eg := Vector2(_taban(p.x + 0.3, p.z) - _taban(p.x - 0.3, p.z), _taban(p.x, p.z + 0.3) - _taban(p.x, p.z - 0.3)) / 0.6
				if q[1].y < -1.6 or eg.length() > 0.35 and q[5] == 0:      # seker, yamaçta aşağı yuvarlanır
					var e2 := eg.limit_length(1.2)
					q[1] = Vector3(q[1].x * 0.5 - e2.x * 1.8, clampf(-q[1].y * 0.26, 0.4, 2.6), q[1].z * 0.5 - e2.y * 1.8)
					q[3] *= 0.75
					q[5] = 1 if q[1].y < 0.9 else 0
				else:
					q[5] = 2
			_mm[tur].set_instance_transform(i, Transform3D((q[2] as Basis) * Basis.from_scale(q[4]), q[0]))
	return suren


# ------------------------------------------------------------------ sürüş
func _process(dt: float) -> void:
	if _suren:
		_sn += dt
		_obekler(dt)
		var ef: Efekt = Demo.o.efekt
		var pay := _inen / maxf(0.1, _top)
		var ist := smoothstep(0.0, 0.92, pay) if _sn < 5.0 else 1.0
		_yigin(move_toward(_buy, maxf(_buy, ist), dt * 0.6))
		if _sn > 0.45 and not _sahne[asama].get_node("Kirik").visible:
			_sahne[asama].get_node("Kirik").visible = true
			if _sahne[_eski].has_node("Kirik"):
				_sahne[_eski].get_node("Kirik").visible = false
		_dok -= dt
		if _dok <= 0.0 and _sn < 6.0:      # kenardan dökülenler gitgide seyrekleşir
			_dok = _rng.randf_range(0.05, 0.16) * (0.6 + _sn * 0.55)
			var s := -1.0 if _rng.randf() < 0.5 else 1.0
			var x := s * _rng.randf_range(0.2, 1.0) * _en
			var y := minf(kalan(x, asama), float(saha.sur["dis_h"]))
			if y > 1.5:
				_sac(Vector3(x, y - _rng.randf_range(0.0, 0.8), _on + 0.05), Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(0, 0.6), _rng.randf_range(0.7, 2.0)), _rng.randf_range(0.10, 0.26))
				if _rng.randf() < 0.16:
					ef.puf(position + Vector3(x, y, _on + 0.3), Vector3(0, -1.2, 0.8), 0.3, 1.5, 1.3, Efekt.TOZ * 0.9, 0.42, 0.0, 0.0, 1.4, -0.5, 0.8)
		if _sn > 6.0 and _buy >= 1.0:
			_bitir()
	if _suren or not _tas[0].is_empty():
		_taslar(dt)


func _obekler(dt: float) -> void:
	for l: Array in _levha:
		if _sn > 0.30:
			l[3] += (0.35 + 3.4 * sin(l[2])) * dt
			l[2] += l[3] * dt
	for o: Dictionary in _obek:
		var h: int = o["hal"]
		if h >= 5 or h == 0 and _sn < float(o["ta"]):
			continue
		var d: MeshInstance3D = o["d"]
		if h < 3:
			o["hal"] = 1
			var k := smoothstep(0.0, 1.0, clampf((_sn - float(o["ta"])) / 0.06, 0.0, 1.0)) * (1.0 + clampf(_sn - 0.2, 0.0, 1.0) * 0.8)
			var ad: Vector3 = o["ad"] * k
			var x := Transform3D(Basis.from_euler(ad), o["c"] + o["ay"] * k)
			var lv: int = o["levha"]
			if lv >= 0:
				var l: Array = _levha[lv]
				var r := Transform3D(Basis(l[1], l[2]), l[0] - Basis(l[1], l[2]) * l[0])
				x = r * x
				if l[2] > float(o["tk"]) - 0.30:
					o["hal"] = 3
					o["w"] = l[1] * l[3] + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6))
					o["v"] = (l[1] * l[3]).cross(x.origin - l[0]) + Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.2, 0.7))
					for i in 2:
						_sac(x.origin + Vector3(_rng.randf_range(-0.6, 0.6), 0, 0.5), o["v"] * 0.9 + Vector3(_rng.randf_range(-1, 1), 0.8, _rng.randf_range(0, 1)), _rng.randf_range(0.14, 0.36))
			elif _sn >= float(o["tk"]):
				o["hal"] = 3
			o["p"] = x.origin
			o["b"] = x.basis
			d.transform = Transform3D(x.basis, x.origin - x.basis * o["c"])
			continue
		var p: Vector3 = o["p"]
		var v: Vector3 = o["v"]
		var w: Vector3 = o["w"]
		if h == 3:
			v.y -= YER_CEKIMI * dt
			p += v * dt
			if w.length() > 0.01:
				o["b"] = Basis(w.normalized(), w.length() * dt) * (o["b"] as Basis)
			o["iz"] = float(o.get("iz", 0.0)) - dt
			if o["iz"] <= 0.0 and o["boy"] > 0.8 and p.z > _on - 0.6:      # düşerken ardında harç tozu bırakır
				o["iz"] = _rng.randf_range(0.13, 0.30)
				(Demo.o.efekt as Efekt).puf(position + p + Vector3(0, 0.3, 0.2), v * 0.42 + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(0, 0.8)), 1.0 * float(o["boy"]), 2.9 * float(o["boy"]), _rng.randf_range(0.7, 1.2), Efekt.TOZ * _rng.randf_range(0.74, 0.90), 0.27, 0.0, 0.0, 1.5, 0.0, 1.0, 0.62)      # hızı yönünde uzar: boncuk dizisi değil perde
			var yer := _taban(p.x, p.z)
			var yk: float = float(o["boy"]) * 0.30
			if p.y - yk < yer:
				if p.z > _arka and p.z < _on and yer > 1.7:      # ayakta kalan gövdenin üstünden öne devrilir
					p.y = yer + yk
					v = Vector3(v.x * 0.6, absf(v.y) * 0.12, maxf(v.z, 3.2))
					w = Vector3(maxf(w.x, 2.4), w.y * 0.5, w.z * 0.5)
				else:
					o["hal"] = 4
					o["ts"] = 0.0
					_inen += o["hacim"]
					_dagil(p, v, o["boy"])
					v *= 0.25
		else:      # yığına gömülür
			o["ts"] += dt
			v *= exp(-7.0 * dt)
			p += v * dt + Vector3(0, -float(o["boy"]) * 2.6 * dt, 0)
			o["b"] = Basis(w.normalized(), w.length() * 0.3 * dt) * (o["b"] as Basis) if w.length() > 0.01 else o["b"]
			if o["ts"] > 0.45:
				o["hal"] = 5
				d.visible = false
		o["p"] = p
		o["v"] = v
		o["w"] = w
		d.transform = Transform3D(o["b"], p - (o["b"] as Basis) * o["c"])


## Yere vuran öbek: taşa bölünür, dibinden toz kabarır
func _dagil(p: Vector3, v: Vector3, boy: float) -> void:
	for i in 2 + int(boy * 2.4):
		_sac(p + Vector3(_rng.randf_range(-0.5, 0.5), 0.1, _rng.randf_range(-0.4, 0.4)) * boy, Vector3(v.x * 0.4 + _rng.randf_range(-2.6, 2.6), _rng.randf_range(1.2, 3.6), maxf(v.z * 0.5, 0.0) + _rng.randf_range(-0.6, 3.2)), _rng.randf_range(0.16, 0.30 + 0.26 * boy))
	var e: Efekt = Demo.o.efekt
	if p.z > _on - 0.5:
		var g := position + p
		for i in 2:
			var a := _rng.randf_range(-0.3, PI + 0.3)
			e.puf(g + Vector3(cos(a) * 0.5, 0.15, 0.4), Vector3(cos(a) * _rng.randf_range(2.5, 6.5), _rng.randf_range(0.3, 1.2), absf(sin(a)) * _rng.randf_range(2.0, 6.0)), 0.9 * boy, _rng.randf_range(3.4, 5.6) * sqrt(boy), _rng.randf_range(1.4, 2.6), Efekt.TOZ * _rng.randf_range(0.74, 0.92), 0.48, 0.0, i * 0.05, 2.2, 0.12, 1.0)
	indi.emit(position + p, boy)
