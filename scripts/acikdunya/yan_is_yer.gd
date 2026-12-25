extends RefCounted
## Yan iş noktasına boş yer arar (YanIs.yer_bul). Dekorun bastığı her daire (AYAK: kütük, davulcu, tezgâh, hedef) tek tek
## sınanır: düz mü, katı bir şey ya da kişi var mı. Atış hattı (HAT) baştan sona boş olmalı; oturanlar, Soldier'lar ve donmuş
## kalabalık (Crowd.place) da sayılır. bul() karelere yayılır: kare başına en çok ms, yavaş karede karenin onda biri (yoksa dolu makinede dakikalar sürüyordu).
## Dönen: kur()'a verilecek yer ya da null.

const H := 8.0      # kişi ızgarasının gözü
const PAY := 0.6    # kişinin yarı eni
const ARA := 60.0   # iki nokta arası: aynı anda tek dekor durur, yakın olurlarsa oyuncu değiş tokuşu görür (yer yoksa vazgeçilir)

## [x, z, yarıçap], noktanın yerelinde: yan_is_ortam.gd'nin (ve kazanda mini oyunun) kişi ve eşya koyduğu yerler
const AYAK := {
	"okculuk": [[0.0, 1.2, 2.9], [2.8, 2.6, 0.9], [-0.4, -5.6, 2.2], [0.0, -9.0, 1.7], [-5.8, 1.0, 1.4], [5.45, 0.8, 1.0], [-4.6, 4.2, 0.6]],
	"kazan": [[0.0, 0.0, 2.6], [0.1, -3.4, 2.4], [-3.95, -1.7, 1.1], [-4.75, 0.3, 0.8], [2.8, 1.5, 1.4], [-5.4, 2.4, 1.4], [0.0, 3.4, 1.0]],
	"kilic": [[0.0, 0.0, 4.9], [3.0, -5.3, 0.6], [-6.1, -1.2, 1.4], [5.55, 0.9, 1.0], [6.1, -1.6, 0.6], [-5.2, 3.0, 0.6], [0.0, 6.3, 1.2]],
	"top": [[0.0, 0.0, 2.2], [0.8, 1.9, 3.2], [-4.0, 3.2, 0.9], [2.9, 4.0, 0.6], [-5.6, 5.4, 1.4], [4.75, 5.15, 1.0], [-3.0, 6.6, 0.6], [0.0, -54.0, 3.6]],
	"tufek": [[-1.6, 1.6, 1.5], [1.6, 1.6, 1.5], [0.0, 2.6, 1.0], [3.9, 2.6, 1.3], [5.3, 2.5, 0.5], [-4.9, 3.6, 1.4], [-2.9, 5.6, 0.6],
		[-4.2, -13.0, 0.9], [3.4, -15.5, 0.9], [-1.2, -19.0, 0.9], [5.6, -23.0, 0.9], [1.4, -28.0, 0.9], [-5.2, -32.3, 1.8], [0.0, -33.0, 1.8], [5.2, -32.3, 1.8]],
	"pazarlik": [[-0.75, -0.55, 1.6], [1.35, 0.0, 0.7], [0.0, 1.9, 1.1], [-1.9, 2.85, 1.2], [-2.8, -0.6, 1.0]],
}
## [yarı en, boy]: hedefin arkasında da pay var (aşan gülle ordugâha düşmesin)
const HAT := {"okculuk": [2.6, 11.0], "tufek": [6.6, 36.0], "top": [4.0, 70.0]}


## Dekorun sığdığı yarıçap (uzaktaki hedefler sayılmaz)
static func yaricap(ayak: Array) -> float:
	var r := 3.0
	for d: Array in ayak:
		if d[1] > -12.0:
			r = maxf(r, Vector2(d[0], d[1]).length() + d[2])
	return r


## dolu: başka noktalar [{"yer": Transform3D, "r": yarıçap, "hat": [yarı en, boy] ya da []}]. Merkezden dışa halka halka bakar;
## kacin: dekorun da atış hattının da girmeyeceği alanlar (Rect2, dünya x-z: meydan, otağ yolu). 60 m'den ötede aday aralığı 4 yerine 8 m. Sıra ucuzdan pahalıya: kişi listesi, merkez dairesi (yön bağımsız, bir kez), hat, ayaklar.
static func bul(kok: Node3D, ayak: Array, hat: Array, merkez: Vector3, uzak: float, dolu: Array, ms: float, kacin: Array = [], ara := ARA) -> Variant:
	var agac := kok.get_tree()
	var uzay := kok.get_world_3d().direct_space_state
	var kisi := kisiler(agac)
	var r := yaricap(ayak)
	var orta: Array = ayak[0] if ayak[0][0] == 0.0 and ayak[0][1] == 0.0 else [0.0, 0.0, 1.5]
	var kalan := ayak.slice(1) if orta == ayak[0] else ayak
	var saat := Time.get_ticks_usec()
	var pay := ms * 1000.0
	var h := 0.0
	while h <= uzak:
		var adim := 4.0 if h < 60.0 else 8.0
		var n := maxi(1, roundi(TAU * h / adim))
		for i in n:
			var p := merkez + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * h
			var a0 := atan2(merkez.x - p.x, merkez.z - p.z)      # giriş aranan merkeze bakar, atış ondan uzağa
			if _yasak(p, r, kacin) or dolu.any(func(o: Dictionary) -> bool: return Vector2(o["yer"].origin.x - p.x, o["yer"].origin.z - p.z).length() < ara):
				continue
			for k in 16:
				if ms > 0.0 and Time.get_ticks_usec() - saat > pay:
					await agac.process_frame
					if not is_instance_valid(kok) or not kok.is_inside_tree():
						return null
					uzay = kok.get_world_3d().direct_space_state
					pay = maxf(ms * 1000.0, minf(kok.get_process_delta_time(), 0.3) * 100000.0)
					saat = Time.get_ticks_usec()
				if k == 0:
					var z := _zemin(uzay, p, 30.0, 60.0)
					if is_nan(z) or absf(z - merkez.y) > maxf(2.5, h * 0.1):      # dam ve kule tepesi yer sayılmaz
						break
					p.y = z
					if not _sigar(uzay, kisi, Transform3D(Basis(), p), [orta]):
						break
				var yer := Transform3D(Basis(Vector3.UP, a0 + TAU / 16.0 * ceili(k / 2.0) * (1 if k % 2 else -1)), p)
				if not _carpar(yer, r, hat, dolu) and _hat_serbest(yer, hat, kacin) and (hat.is_empty() or _hat_acik(uzay, kisi, yer, hat)) and _sigar(uzay, kisi, yer, kalan):
					return yer
		h += adim
	if ara > 0.0 and not dolu.is_empty():
		return await bul(kok, ayak, hat, merkez, uzak, dolu, ms, kacin, 0.0)
	return null


static func _yasak(p: Vector3, r: float, kacin: Array) -> bool:
	for a: Rect2 in kacin:
		if a.grow(r).has_point(Vector2(p.x, p.z)):
			return true
	return false


static func _hat_serbest(yer: Transform3D, hat: Array, kacin: Array) -> bool:
	if hat.is_empty() or kacin.is_empty():
		return true
	for i in ceili(float(hat[1]) / 4.0) + 1:
		if _yasak(yer * Vector3(0, 0, -4.0 * i), hat[0], kacin):
			return false
	return true


## Bu yer hâlâ uygun mu (elle yazılmış ya da eskiden bulunmuş yer için)
static func uygun(kok: Node3D, yer: Transform3D, ayak: Array, hat: Array) -> bool:
	var uzay := kok.get_world_3d().direct_space_state
	var kisi := kisiler(kok.get_tree())
	return _sigar(uzay, kisi, yer, ayak) and (hat.is_empty() or _hat_acik(uzay, kisi, yer, hat))


## Sahnedeki herkes: Person, Soldier, donmuş kalabalık (katı gövdeleri yoktur, ışın görmez). göz → [dünya noktası]
static func kisiler(agac: SceneTree) -> Dictionary:
	var g := {}
	for grup: String in ["persons", "soldiers"]:
		for n in agac.get_nodes_in_group(grup):
			if n is Node3D and (n as Node3D).is_visible_in_tree():
				_yaz(g, (n as Node3D).global_position)
	for n in agac.get_nodes_in_group("crowd_block"):
		if n is Node3D and (n as Node3D).is_visible_in_tree() and n.get("_hucre") is Dictionary:
			for l: PackedVector3Array in (n.get("_hucre") as Dictionary).values():
				for q in l:
					_yaz(g, (n as Node3D).global_transform * q)
	for m in agac.root.find_children("*", "MultiMeshInstance3D", true, false):
		if m.has_meta("crowd_spec") and m.has_meta("xforms") and (m as Node3D).is_visible_in_tree():
			for x: Transform3D in m.get_meta("xforms"):
				_yaz(g, (m as Node3D).global_transform * x.origin)
	return g


static func _yaz(g: Dictionary, p: Vector3) -> void:
	var k := Vector2i(floori(p.x / H), floori(p.z / H))
	if not g.has(k):
		g[k] = []
	(g[k] as Array).append(p)


static func _biri(g: Dictionary, p: Vector3, r: float) -> bool:
	for x in range(floori((p.x - r) / H), floori((p.x + r) / H) + 1):
		for z in range(floori((p.z - r) / H), floori((p.z + r) / H) + 1):
			for q: Vector3 in g.get(Vector2i(x, z), []):
				if absf(q.y - p.y) < 4.0 and Vector2(q.x - p.x, q.z - p.z).length_squared() < r * r:
					return true
	return false


static func _zemin(uzay: PhysicsDirectSpaceState3D, p: Vector3, ust: float, alt: float) -> float:
	var y := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, ust, 0), p - Vector3(0, alt - ust, 0), 1))
	return NAN if y.is_empty() else (y["position"] as Vector3).y


## p'nin r çevresinde diz ile tepe arasında katı bir şey ya da başka bir E alanı yok
static func _bos(uzay: PhysicsDirectSpaceState3D, p: Vector3, r: float) -> bool:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = 3
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.35, 0))
	return uzay.intersect_shape(q, 1).is_empty()


static func _sigar(uzay: PhysicsDirectSpaceState3D, kisi: Dictionary, yer: Transform3D, ayak: Array) -> bool:
	for d: Array in ayak:      # önce ucuz olan: kişi
		if _biri(kisi, yer * Vector3(d[0], 0, d[1]), d[2] + PAY):
			return false
	for d: Array in ayak:
		var p := yer * Vector3(d[0], 0, d[1])
		var pay := 0.35 + 0.045 * Vector2(d[0], d[1]).length()
		var y := _zemin(uzay, p, pay + 2.2, pay * 2.0 + 4.4)
		if is_nan(y) or absf(y - p.y) > pay:
			return false
		p.y = y
		for i in 8 if d[2] > 2.0 else 4:
			var e := _zemin(uzay, p + Vector3(cos(TAU * i / 8.0 * (1 if d[2] > 2.0 else 2)), 0, sin(TAU * i / 8.0 * (1 if d[2] > 2.0 else 2))) * d[2], 2.2, 4.4)
			if is_nan(e) or absf(e - y) > minf(0.15 + 0.12 * d[2], 0.4):
				return false
		if not _bos(uzay, p, d[2]):
			return false
	return true


## Hattın içinde kimse durmuyor, oturmuyor; önünde çadır, eşya, tümsek yok
static func _hat_acik(uzay: PhysicsDirectSpaceState3D, kisi: Dictionary, yer: Transform3D, hat: Array) -> bool:
	var en: float = hat[0]
	var boy: float = hat[1]
	var ters := yer.affine_inverse()
	var a := yer.origin
	var b := yer * Vector3(0, 0, -boy)
	var gorulen := {}
	for i in ceili(boy / 4.0) + 1:
		var c := a.lerp(b, minf(1.0, i * 4.0 / boy))
		for x in range(floori((c.x - en - PAY) / H), floori((c.x + en + PAY) / H) + 1):
			for z in range(floori((c.z - en - PAY) / H), floori((c.z + en + PAY) / H) + 1):
				var g := Vector2i(x, z)
				if gorulen.has(g):
					continue
				gorulen[g] = true
				for q: Vector3 in kisi.get(g, []):
					var l := ters * q
					if absf(l.x) < en + PAY and l.z < -1.0 and l.z > -boy and absf(l.y) < 6.0:
						return false
	var son := _zemin(uzay, b, 8.0, 16.0)
	if is_nan(son) or absf(son - a.y) > maxf(1.0, boy * 0.06):
		return false
	for k: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for y: float in [0.8, 1.6]:
			var u := yer * Vector3(k * en, 0, -boy)
			if not uzay.intersect_ray(PhysicsRayQueryParameters3D.create(yer * Vector3(k * en, y, -3.0), Vector3(u.x, son + y, u.z), 1)).is_empty():
				return false
	return true


## Başka bir noktanın dekoruyla ya da atış hattıyla kesişiyor mu (uzaktaki noktanın dekoru kurulu değildir, ışın görmez)
static func _carpar(yer: Transform3D, r: float, hat: Array, dolu: Array) -> bool:
	for d: Dictionary in dolu:
		var o: Transform3D = d["yer"]
		var ohat: Array = d["hat"]
		if _uzaklik(yer, hat, o, ohat, false, false) < r + float(d["r"]):
			return true
		if not hat.is_empty() and _uzaklik(yer, hat, o, ohat, true, false) < float(hat[0]) + float(d["r"]):
			return true
		if not ohat.is_empty() and _uzaklik(yer, hat, o, ohat, false, true) < r + float(ohat[0]):
			return true
		if not hat.is_empty() and not ohat.is_empty() and _uzaklik(yer, hat, o, ohat, true, true) < float(hat[0]) + float(ohat[0]):
			return true
	return false


static func _uzaklik(a: Transform3D, ahat: Array, b: Transform3D, bhat: Array, a_hat: bool, b_hat: bool) -> float:
	var a2 := a * Vector3(0, 0, -float(ahat[1])) if a_hat else a.origin + Vector3(0.01, 0, 0)
	var b2 := b * Vector3(0, 0, -float(bhat[1])) if b_hat else b.origin + Vector3(0.01, 0, 0)
	var c := Geometry2D.get_closest_points_between_segments(Vector2(a.origin.x, a.origin.z), Vector2(a2.x, a2.z), Vector2(b.origin.x, b.origin.z), Vector2(b2.x, b2.z))
	return c[0].distance_to(c[1])
