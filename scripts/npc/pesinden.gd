extends RefCounted
## Oyuncunun peşinden gelen küçük hayvan (Sinerji, Galata'nın kayıp kedisi) için ortak yürüyüş. Eskiden hedefe dümdüz
## kayılıyordu: evlerin ve kule duvarının içinden geçiyor, oyuncu tırmanınca onunla havaya kalkıyor, koşana yetişemiyordu.
## Burada: yükseklik hayvanın KENDİ altındaki zeminden; adım katıya, kenara ve suya atılmaz (yana kayar); önü kapalıysa
## oyuncunun bastığı noktalar sırayla izlenir; uzaklaştıkça hızlanır; çok geride kalırsa ve kamera ikisini de görmüyorsa
## oyuncunun geçtiği bir noktaya konur. Çarpışmasız zeminde (yalnız görünen döşeme) eski düz yol sürer.

const IZ_ARA := 0.45        # izlenen noktaların arası (m)
const IZ_EN := 160          # en çok bu kadar nokta (~70 m)
const BASAMAK := 0.45       # tek adımda çıkılan
const INIS := 0.6           # tek adımda inilen; fazlası kenardır
const UZAK := 17.0
const YANLAR: Array[float] = [0.0, 0.7, -0.7, 1.4, -1.4]

var h: Node3D
var r := 0.16
var yakin_hiz := 4.0
var uzak_hiz := 6.2
var hiz := 0.0              # bu karede gidilen yolun hızı (m/sn)
var _iz: Array[Vector3] = []
var _q: PhysicsShapeQueryParameters3D
var _dusun := 0.0
var _dogrudan := true
var _hedef_iyi := true
var _takili := 0.0


func _init(p_h: Node3D, p_r := 0.16) -> void:
	h = p_h
	r = p_r


## Liderin peşinde hedefe bir kare yürür. dur: hedefe bu kadar kala durulur. Yürüdüyse true.
func adim(delta: float, lider: Node3D, hedef: Vector3, dur := 0.4) -> bool:
	hiz = 0.0
	if not h.is_inside_tree() or delta <= 0.0:
		return false
	var lp := lider.global_position
	_iz_yaz(lider)
	var p := h.global_position
	var ilk := p
	var taban := _zemin(p, 0.6, 1.4)
	if is_nan(taban):
		return _serbest(delta, lp, hedef, dur)
	p.y = taban
	var uz := Vector2(p.x - lp.x, p.z - lp.z).length()
	if uz > UZAK and _yetis(lp):
		return true
	_dusun -= delta
	if _dusun <= 0.0:
		_dusun = 0.2
		var hz := _zemin(hedef, 0.6, 0.9)
		_hedef_iyi = not is_nan(hz) and absf(hz - lp.y) < 0.8 and not _dolu(Vector3(hedef.x, hz, hedef.z))
		_dogrudan = _acik(p, hedef if _hedef_iyi else lp)
	var g := hedef if _hedef_iyi else lp
	var son := dur if _hedef_iyi else maxf(dur, 1.1)
	if _dogrudan:
		_iz.clear()
	else:
		while not _iz.is_empty() and Vector2(p.x - _iz[0].x, p.z - _iz[0].z).length() < 0.4 and absf(p.y - _iz[0].y) < 0.8:
			_iz.remove_at(0)
		if not _iz.is_empty():
			g = _iz[0]
			son = 0.2
	var to := Vector3(g.x - p.x, 0, g.z - p.z)
	var l := to.length()
	var yurudu := false
	if l > son:
		var pay := minf(l, delta * lerpf(yakin_hiz, uzak_hiz, clampf((uz - 2.0) / 4.0, 0.0, 1.0)))
		var n := clampi(ceili(pay / 0.14), 1, 8)
		for i in n:
			var y := _bir(p, to.normalized(), pay / n, g)
			if y == Vector3.INF:
				break
			p = y
			yurudu = true
		_takili = 0.0 if yurudu else _takili + delta
		if _takili > 1.5 and not _iz.is_empty():      # ulaşılmayan nokta (dama çıkılan yer): sıradakini dener
			_takili = 0.0
			_iz.remove_at(0)
	hiz = Vector2(p.x - ilk.x, p.z - ilk.z).length() / delta
	h.global_position = Vector3(p.x, lerpf(ilk.y, p.y, 1.0 - exp(-14.0 * delta)), p.z)
	return yurudu


func _iz_yaz(lider: Node3D) -> void:
	var p := lider.global_position
	if lider is CharacterBody3D:
		if not (lider as CharacterBody3D).is_on_floor():
			return
	else:
		var z := _zemin(p, 0.5, 0.6) if _iz.is_empty() or _iz[-1].distance_squared_to(p) > IZ_ARA * IZ_ARA else NAN
		if is_nan(z):
			return
		p.y = z
	if _iz.is_empty() or _iz[-1].distance_squared_to(p) > IZ_ARA * IZ_ARA:
		_iz.append(p)
		if _iz.size() > IZ_EN:
			_iz.remove_at(0)


## Bir adım: önü kapalı ya da kenarsa ±40°, ±80° dener (hedefe yaklaştırmayan yan adım atılmaz). Olmazsa INF.
func _bir(p: Vector3, yon: Vector3, s: float, g: Vector3) -> Vector3:
	var icinde := _dolu(p)      # zaten bir katının içindeyse çıkabilsin
	var d0 := Vector2(g.x - p.x, g.z - p.z).length()
	for a in YANLAR:
		var y := p + yon.rotated(Vector3.UP, a) * s
		if a != 0.0 and Vector2(g.x - y.x, g.z - y.z).length() >= d0:
			continue
		var z := _zemin(y, 0.6, 0.9)
		if is_nan(z) or z - p.y > BASAMAK or p.y - z > INIS:
			continue
		y.y = z
		if not icinde and _dolu(y):
			continue
		return y
	return Vector3.INF


## Hayvandan hedefe düz yol açık mı: arada duvar yok, zemin kesilmiyor
func _acik(p: Vector3, g: Vector3) -> bool:
	var d := Vector2(g.x - p.x, g.z - p.z).length()
	if d > 9.0 or absf(g.y - p.y) > 1.2:
		return false
	var ust := Vector3(0, 0.45, 0)
	var q := PhysicsRayQueryParameters3D.create(p + ust, g + ust, 1)
	var c := h.get_world_3d().direct_space_state.intersect_ray(q)
	if not c.is_empty() and c["collider"] is StaticBody3D:
		return false
	var onceki := p.y
	var n := ceili(d)
	for i in range(1, n + 1):
		var a := p.lerp(g, float(i) / n)
		a.y = onceki
		var z := _zemin(a, 0.7, 0.9)
		if is_nan(z) or absf(z - onceki) > 0.7:
			return false
		onceki = z
	return true


## Basılan zemin (oyuncunun bastığı katı: görünmez rampa da sayılır; kişilerin gövdesi katman 2'de, girmez)
func _zemin(p: Vector3, ust: float, alt: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, ust, 0), p + Vector3(0, -alt, 0), 1)
	var sp := h.get_world_3d().direct_space_state
	for i in 4:
		var c := sp.intersect_ray(q)
		if c.is_empty():
			return NAN
		var col: Object = c["collider"]
		if not (col is StaticBody3D) or h.is_ancestor_of(col as Node):
			q.exclude = q.exclude + [c["rid"]]
			continue
		return (c["position"] as Vector3).y
	return NAN


## Gövde (basamaktan yüksek kısım: yerden 26 cm yukarısı) bir katıya değiyor mu
func _dolu(p: Vector3) -> bool:
	if _q == null:
		_q = PhysicsShapeQueryParameters3D.new()
		var k := SphereShape3D.new()
		k.radius = r
		_q.shape = k
		_q.collision_mask = 1
	_q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.26 + r, 0))
	for c in h.get_world_3d().direct_space_state.intersect_shape(_q, 4):
		var col: Object = c["collider"]
		if col is StaticBody3D and not h.is_ancestor_of(col as Node):
			return true
	return false


## Çok geride kaldı: ne kendisi ne varacağı yer görünüyorsa oyuncunun 2-6 m gerisindeki geçtiği noktaya konur
func _yetis(lp: Vector3) -> bool:
	var cam := h.get_viewport().get_camera_3d()
	if cam == null or cam.is_position_in_frustum(h.global_position + Vector3(0, 0.2, 0)):
		return false
	for i in range(_iz.size() - 1, -1, -1):
		var d := _iz[i].distance_to(lp)
		if d > 6.0:
			return false
		if d < 2.0 or cam.is_position_in_frustum(_iz[i] + Vector3(0, 0.2, 0)) or _dolu(_iz[i]):
			continue
		h.global_position = _iz[i]
		_iz = _iz.slice(i + 1)
		_dusun = 0.0
		return true
	return false


## Çarpışmasız zemin: eski düz yol, yükseklik liderden
func _serbest(delta: float, lp: Vector3, hedef: Vector3, dur: float) -> bool:
	var p := h.global_position
	var to := Vector3(hedef.x - p.x, 0, hedef.z - p.z)
	var yurudu := to.length() > dur
	if yurudu:
		p += to.normalized() * minf(to.length(), delta * yakin_hiz)
		hiz = yakin_hiz
	p.y = lerpf(p.y, lp.y, clampf(delta * 6.0, 0.0, 1.0))
	h.global_position = p
	return yurudu
