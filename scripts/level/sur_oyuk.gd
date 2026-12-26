extends RefCounted
## SURDA GÜLLE OYUĞU (18): isabette surdan gerçek bir parça eksilir. Birleşik sur ağından eğik kutular düşülür (dişler, korkuluk ve
## yüz taşları gider, arkasından gök görünür); oyuğun içi aynı taşla örülür, kırık kenarına moloz oturur. Çarpışma değişmez.
## (18 filmi: dev alev, duman; duman dağılınca surda tek taş bile oynamamış, iz yoktu.)
##   var o := SurOyuk.hazirla(self, get_node("HornDenizSur"), kutular, dolu)      # bölüm açılırken: sur sağlam görünür
##   SurOyuk.ac(o)                                                               # isabet: oyuk açılır
## kutular: birim kutunun Transform3D'leri (ebeveynin uzayı) · dolu: surun dolu hacimleri (AABB): oyuğun içi yalnız burada görünür

const Moloz := preload("res://scripts/level/moloz.gd")
const KATKI := {Mesh.ARRAY_NORMAL: true, Mesh.ARRAY_COLOR: true, Mesh.ARRAY_TEX_UV: true, Mesh.ARRAY_TEX_UV2: true}


static func hazirla(ebeveyn: Node3D, agac: Node, kutular: Array, dolu: Array, tohum := 7) -> Dictionary:
	var o := {"es": [], "ic": null}
	if agac == null or kutular.is_empty():
		return o
	var duz: Array = []
	var bolge := AABB((kutular[0] as Transform3D).origin, Vector3.ZERO)
	for k: Transform3D in kutular:
		bolge = bolge.merge(k * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE))
		duz.append(_duzlem(k))
	var ters := ebeveyn.global_transform.affine_inverse()
	var malz: Material = null
	for c in agac.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var rel := ters * mi.global_transform
		if not (rel * mi.mesh.get_aabb()).intersects(bolge):
			continue
		var y := _kes(mi.mesh, rel, duz, bolge)
		if y != null:
			(o["es"] as Array).append([mi, y])
			malz = mi.material_override if malz == null else malz
	var ic := Node3D.new()
	ic.name = "SurOyukIci"
	ebeveyn.add_child(ic)
	ic.visible = false
	o["ic"] = ic
	_ici(ic, kutular, duz, dolu, malz, tohum)
	return o


static func ac(o: Dictionary) -> void:
	for e: Array in o["es"]:
		if is_instance_valid(e[0]):
			(e[0] as MeshInstance3D).mesh = e[1]
	if is_instance_valid(o["ic"]):
		(o["ic"] as Node3D).visible = true


static func _duzlem(k: Transform3D) -> Array:
	var out: Array = []
	for i in 3:
		var e: Vector3 = k.basis[i]
		for s: float in [1.0, -1.0]:
			out.append(Plane(e.normalized() * s, k.origin + e * 0.5 * s))
	return out


## Çokgeni düzlemle böler: [dışarıda kalan, içeride kalan]
static func _bol(p: PackedVector3Array, d: Plane) -> Array:
	var dis := PackedVector3Array()
	var ic := PackedVector3Array()
	var n := p.size()
	for i in n:
		var a := p[i]
		var b := p[(i + 1) % n]
		var da := d.distance_to(a)
		var db := d.distance_to(b)
		if da >= -1e-5:
			dis.append(a)
		if da <= 1e-5:
			ic.append(a)
		if (da > 1e-5 and db < -1e-5) or (da < -1e-5 and db > 1e-5):
			var m := a.lerp(b, da / (da - db))
			dis.append(m)
			ic.append(m)
	return [dis, ic]


## Çokgenlerden dışbükey hacimleri (düzlem takımları) düşer
static func _cikar(parca: Array, duz: Array, atla := -1) -> Array:
	for j in duz.size():
		if j == atla:
			continue
		var yeni: Array = []
		for p: PackedVector3Array in parca:
			var kalan := p
			var disi: Array = []
			for d: Plane in duz[j]:
				var b := _bol(kalan, d)
				if (b[0] as PackedVector3Array).size() >= 3:
					disi.append(b[0])
				kalan = b[1]
				if kalan.size() < 3:
					break
			if kalan.size() < 3:      # bu hacme hiç girmemiş: bölünmeden kalır
				yeni.append(p)
			else:
				yeni.append_array(disi)
		parca = yeni
	return parca


static func _kes(ag: Mesh, rel: Transform3D, duz: Array, bolge: AABB) -> ArrayMesh:
	var out := ArrayMesh.new()
	var degisti := false
	for s in ag.get_surface_count():
		var ar := ag.surface_get_arrays(s)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if ar[Mesh.ARRAY_INDEX] != null:
			idx = ar[Mesh.ARRAY_INDEX]
		else:
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		var kalan := PackedInt32Array()
		var ek: Array = []      # [a, b, c, kesilen çokgenler]
		var e0 := bolge.position
		var e1 := bolge.end
		for t in range(0, idx.size(), 3):
			var a := rel * v[idx[t]]
			var b := rel * v[idx[t + 1]]
			var c := rel * v[idx[t + 2]]
			var disarda := maxf(a.x, maxf(b.x, c.x)) < e0.x or minf(a.x, minf(b.x, c.x)) > e1.x \
				or maxf(a.y, maxf(b.y, c.y)) < e0.y or minf(a.y, minf(b.y, c.y)) > e1.y \
				or maxf(a.z, maxf(b.z, c.z)) < e0.z or minf(a.z, minf(b.z, c.z)) > e1.z
			if not disarda:
				var ilk := PackedVector3Array([a, b, c])
				var p := _cikar([ilk], duz)
				if p.size() != 1 or (p[0] as PackedVector3Array) != ilk:
					ek.append([idx[t], idx[t + 1], idx[t + 2], a, b, c, p])
					continue
			kalan.append(idx[t])
			kalan.append(idx[t + 1])
			kalan.append(idx[t + 2])
		if not ek.is_empty():
			degisti = true
			_ekle(ar, kalan, ek, rel)
		ar[Mesh.ARRAY_INDEX] = kalan
		if kalan.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		out.surface_set_material(out.get_surface_count() - 1, ag.surface_get_material(s))
	return out if degisti else null


## Kesilen çokgenleri yelpaze üçgenlerle diziye ekler; köşe değerleri eski üçgenden ağırlıkla alınır
static func _ekle(ar: Array, kalan: PackedInt32Array, ek: Array, rel: Transform3D) -> void:
	var ters := rel.affine_inverse()
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var tan: Variant = ar[Mesh.ARRAY_TANGENT]
	for e: Array in ek:
		var ia: int = e[0]
		var ib: int = e[1]
		var ic: int = e[2]
		var a: Vector3 = e[3]
		var b: Vector3 = e[4]
		var c: Vector3 = e[5]
		var n := (b - a).cross(c - a)
		var nn := maxf(n.length_squared(), 1e-12)
		for p: PackedVector3Array in e[6]:
			var bas := v.size()
			for q in p:
				var wb := (q - a).cross(c - a).dot(n) / nn
				var wc := (b - a).cross(q - a).dot(n) / nn
				var wa := 1.0 - wb - wc
				v.append(ters * q)
				for k: int in KATKI:
					if ar[k] != null:
						ar[k].append(ar[k][ia] * wa + ar[k][ib] * wb + ar[k][ic] * wc)
				if tan != null:
					for z in 4:
						ar[Mesh.ARRAY_TANGENT].append(ar[Mesh.ARRAY_TANGENT][ia * 4 + z])
			for i in range(1, p.size() - 1):
				kalan.append(bas)
				kalan.append(bas + i)
				kalan.append(bas + i + 1)
	ar[Mesh.ARRAY_VERTEX] = v


## Oyuğun içi: kutuların yüzleri içe dönük örülür (öteki kutuların içinde kalan yer ve surun dışı atılır), üstüne kırık taş oturur
static func _ici(ic: Node3D, kutular: Array, duz: Array, dolu: Array, malz: Material, tohum: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tas: Array = []
	for j in kutular.size():
		var k: Transform3D = kutular[j]
		for i in 3:
			for s: float in [1.0, -1.0]:
				var e: Vector3 = k.basis[i] * 0.5 * s
				var u: Vector3 = k.basis[(i + 1) % 3] * 0.5
				var w: Vector3 = k.basis[(i + 2) % 3] * 0.5
				var o := k.origin + e
				var nrm := -e.normalized()
				var yuz := PackedVector3Array([o - u - w, o + u - w, o + u + w, o - u + w])
				if (yuz[1] - yuz[0]).cross(yuz[2] - yuz[0]).dot(nrm) > 0.0:      # Godot'ta ön yüz saat yönünde sarılır
					yuz.reverse()
				for p: PackedVector3Array in _cikar([yuz], duz, j):
					for h: AABB in dolu:
						var q := p
						for d: Plane in _duzlem(Transform3D(Basis.from_scale(h.size), h.get_center())):
							q = _bol(q, d)[1]
							if q.size() < 3:
								break
						if q.size() < 3:
							continue
						for t in range(1, q.size() - 1):
							for x: Vector3 in [q[0], q[t], q[t + 1]]:
								var ton := rng.randf_range(0.5, 0.66)
								st.set_color(Color(ton, ton * 0.95, ton * 0.86))
								st.set_normal(nrm)
								st.set_uv(Vector2(x.x, x.y))
								st.add_vertex(x)
							var alan := (q[t] - q[0]).cross(q[t + 1] - q[0]).length() * 0.5
							for z in int(alan * 2.6 + rng.randf()):
								var r1 := sqrt(rng.randf())
								var r2 := rng.randf()
								var yer := q[0] * (1.0 - r1) + q[t] * (r1 * (1.0 - r2)) + q[t + 1] * (r1 * r2)
								tas.append([yer + e.normalized() * 0.1 - Vector3(0, 0.1, 0), rng.randf_range(0.22, 0.5), rng.randf() < 0.16])
	var mi := MeshInstance3D.new()
	mi.name = "Ici"
	mi.mesh = st.commit()
	if mi.mesh.get_surface_count() == 0:
		mi.free()
		return
	mi.material_override = malz
	mi.set_meta("no_walk", true)
	ic.add_child(mi)
	Moloz.serp(ic, tas, rng, "OyukTas")
