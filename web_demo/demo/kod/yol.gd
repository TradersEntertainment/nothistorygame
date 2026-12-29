class_name Yol
extends RefCounted
## YOL: engel kutularının çevresinden yürünecek yolu bulur (kareli ızgara). Yamaklar, gezen kişiler ve bot kullanır.
##   Yol.kur(engeller, alan) · Yol.bul(a, b) → ara noktalar (köşeler düzeltilmiş, sonuncusu b)

const HUCRE := 0.25
const PAY := 0.34      # kişinin yarı eni

static var _g: AStarGrid2D
static var _alan: Rect2


static func kur(engeller: Array, alan: Rect2) -> void:
	_alan = alan
	_g = AStarGrid2D.new()
	_g.region = Rect2i(Vector2i.ZERO, Vector2i((alan.size / HUCRE).ceil()) + Vector2i.ONE)
	_g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_g.update()
	for i in _g.region.size.x:
		for j in _g.region.size.y:
			var p := alan.position + Vector2(i, j) * HUCRE
			for e: Array in engeller:
				var y := (p - (e[0] as Vector2)).rotated(-float(e[2])).abs()
				if y.x < e[1].x + PAY and y.y < e[1].y + PAY:
					_g.set_point_solid(Vector2i(i, j))
					break


static func _h(p: Vector2) -> Vector2i:
	var h := Vector2i(((p - _alan.position) / HUCRE).round()).clamp(Vector2i.ZERO, _g.region.size - Vector2i.ONE)
	if not _g.is_point_solid(h):
		return h
	for r in range(1, 12):      # engelin içindeki nokta: en yakın boş hücre
		var en := Vector2i(-1, -1)
		var u := INF
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var q := h + Vector2i(i, j)
				if _g.is_in_boundsv(q) and not _g.is_point_solid(q) and Vector2(i, j).length() < u:
					u = Vector2(i, j).length()
					en = q
		if u < INF:
			return en
	return h


static func _acik(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / (HUCRE * 0.5)) + 1
	for i in n + 1:
		var h := Vector2i(((a.lerp(b, i / float(n)) - _alan.position) / HUCRE).round())
		if not _g.is_in_boundsv(h) or _g.is_point_solid(h):
			return false
	return true


static func bul(a: Vector3, b: Vector3) -> Array[Vector3]:
	var son: Array[Vector3] = []
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	if _g != null and not _acik(p, q):
		var l := _g.get_id_path(_h(p), _h(q), true)
		var on := p
		for i in l.size():
			var x := _alan.position + Vector2(l[i]) * HUCRE
			var sonra := q if i + 1 >= l.size() else _alan.position + Vector2(l[i + 1]) * HUCRE
			if i > 0 and not _acik(on, sonra):
				son.append(Vector3(x.x, 0, x.y))
				on = x
	son.append(Vector3(b.x, 0, b.z))
	return son
