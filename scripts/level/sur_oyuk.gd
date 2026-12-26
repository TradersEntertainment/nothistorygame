extends RefCounted
## DUVARDA GÜLLE OYUĞU: isabette surdan gerçek bir parça eksilir. Birleşik duvar ağından eğik kutular düşülür (dişler, korkuluk,
## yüz taşları gider, arkasından gök görünür), içi aynı taşla örülür, kenarına moloz oturur; taşlar suya ya da yere dökülür.
##   var o := SurOyuk.kur(self, yer, {"agac": sur_dugumu, "yon": Vector3(0, 0, -1)})      # bölüm açılırken: duvar sağlam görünür
##   SurOyuk.vur(self, o)                                                                  # isabet: oyuk, toz, taş, ses
## yer: vurulacak nokta (duvarın yüzünde, dünya) · yon: duvarın yüzünden dışarı · ayarlar AYAR tablosunda. Çarpışma değişmez.
## Oyuğun biçimini kendi verecek olan `hazirla` ile kutuları (Transform3D) ve duvarın dolu hacimlerini (AABB) yazar.

const AYAR := {
	"agac": null,              # duvarın ağlarının altında olduğu düğüm (boş: host)
	"yon": Vector3(0, 0, -1),
	"en": 3.2, "boy": 2.6, "derin": 1.9,
	"kalin": 3.0,              # duvarın kalınlığı (oyuğun içi bu kadar derine örülür)
	"tepe": INF,               # duvarın yürünen üstünün y'si (boş: ışınla bulunur)
	"tas": 9, "toz": 2.0,
	"su": -INF,                # altı suysa su kotu: taş suya düşer, kaybolur; değilse yerde kalır
	"tohum": 7,
}
const Moloz := preload("res://scripts/level/moloz.gd")
const KATKI := {Mesh.ARRAY_NORMAL: true, Mesh.ARRAY_COLOR: true, Mesh.ARRAY_TEX_UV: true, Mesh.ARRAY_TEX_UV2: true}


static func kur(host: Node3D, yer: Vector3, p_ayar := {}) -> Dictionary:
	var a := (AYAR as Dictionary).merged(p_ayar, true)
	var dis := ((a["yon"] as Vector3) * Vector3(1, 0, 1)).normalized()
	var b := Basis(Vector3.UP.cross(-dis), Vector3.UP, -dis)      # z: duvarın içine
	var en := float(a["en"])
	var boy := float(a["boy"])
	var der := float(a["derin"])
	var ters := host.global_transform.affine_inverse()
	var kutular: Array = []
	for k: Array in [[Vector3(0, 0.25, 0.3), Vector3(1.0, 1.0, 1.0), 0.1], [Vector3(-0.06, -0.34, 0.12), Vector3(0.56, 0.6, 0.84), 0.65],
			[Vector3(0.45, 0.16, 0.18), Vector3(0.4, 0.62, 0.88), -0.4], [Vector3(-0.45, 0.2, 0.18), Vector3(0.38, 0.6, 0.88), 0.5]]:
		var olc := Vector3(en, boy, der)
		kutular.append(ters * Transform3D(b * Basis(Vector3.BACK, k[2]) * Basis.from_scale((k[1] as Vector3) * olc), yer + b * ((k[0] as Vector3) * olc)))
	var tepe := float(a["tepe"])
	if tepe == INF:
		var ust := yer - dis * float(a["kalin"]) * 0.5
		var h := host.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ust + Vector3(0, 6, 0), ust - Vector3(0, 6, 0)))
		tepe = (h["position"] as Vector3).y if not h.is_empty() else yer.y
	var dolu: Array = []
	var kose := ters * (yer - b.x * en * 2.0)
	var kutu := AABB(Vector3(kose.x, (ters * Vector3(yer.x, yer.y - boy * 3.0, yer.z)).y, kose.z), Vector3.ZERO)
	kutu = kutu.expand(ters * (Vector3(yer.x, tepe, yer.z) + b.x * en * 2.0 - dis * float(a["kalin"])))
	dolu.append(kutu)
	var agac: Node = a["agac"] if is_instance_valid(a["agac"]) else host
	var o := hazirla(host, agac, kutular, dolu, int(a["tohum"]))
	o.merge(a)
	o["yer"] = yer
	return o


## İsabet anı. ek: bu vuruşa özel ayar (yer, yon, yari, tas, toz, su)
static func vur(host: Node3D, o: Dictionary, ek := {}) -> void:
	var a := (AYAR as Dictionary).merged(o, true).merged(ek, true)
	var yer: Vector3 = a["yer"]
	var dis := ((a["yon"] as Vector3) * Vector3(1, 0, 1)).normalized()
	ac(o)
	var toz := float(a["toz"])
	Audio.sfx_at("gulle_duvar", yer, -7.5, 0.82)
	Audio.sfx_at("cokme", yer, -4.0 - 5.0 * clampf(2.0 - toz, 0.0, 1.0), 1.05, 10.0, 160.0)
	Vfx.masonry(host, yer, 0.8 * toz, dis + Vector3(0, 0.8, 0))
	Vfx.dust(host, yer + Vector3(0, 0.4, 0) - dis * 0.4, toz)
	Vfx.dust(host, yer + Vector3.UP.cross(dis) * -1.6 + Vector3(0, -1.0, 0) + dis * 0.3, toz * 0.75)
	tas_dok(host, yer, dis, float(a.get("yari", float(a["en"]) * 0.45)), int(a["tas"]), float(a["su"]))


## Kopan taşlar duvarın dibine dökülür: suda sıçratıp batar, yerde seker ve kalır
static func tas_dok(host: Node3D, yer: Vector3, dis: Vector3, yari: float, n: int, su := -INF) -> void:
	var yan := Vector3.UP.cross(dis)
	var uz := host.get_world_3d().direct_space_state
	for i in n:
		var r := randf_range(0.2, 0.46)
		var p0 := yer + yan * randf_range(-yari, yari) + Vector3(0, randf_range(-0.7, 0.9), 0) + dis * randf_range(-0.3, 0.2)
		var v := yan * randf_range(-1.1, 1.1) + dis * randf_range(1.4, 3.6) + Vector3(0, randf_range(0.0, 3.2), 0)
		var alt := su
		if su == -INF:
			var h := uz.intersect_ray(PhysicsRayQueryParameters3D.create(p0 + dis * (1.0 + v.dot(dis) * 1.1), p0 + dis * (1.0 + v.dot(dis) * 1.1) - Vector3(0, 40, 0)))
			alt = (h["position"] as Vector3).y + r * 0.6 if not h.is_empty() else p0.y - 12.0
		var t := EsyaModel.tas(host, r, host.to_local(p0))
		var sure := (v.y + sqrt(maxf(0.0, v.y * v.y + 19.6 * (p0.y - alt)))) / 9.8
		var don := Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5))
		var tw := t.create_tween()
		tw.tween_interval(randf_range(0.0, 0.22))
		tw.tween_method(func(s: float) -> void:
			t.global_position = p0 + v * s - Vector3(0, 4.9 * s * s, 0)
			t.rotation = don * s, 0.0, sure, sure)
		tw.tween_callback(func() -> void:
			if su > -INF:
				Vfx.splash(host, Vector3(t.global_position.x, su + 0.05, t.global_position.z), 0.7 + r)
				if randf() < 0.4:
					Audio.sfx_at("splash", t, -8.0, randf_range(0.8, 1.1))
				t.queue_free()
			else:
				Vfx.dust(host, t.global_position, 0.4)
				if randf() < 0.5:
					Audio.sfx_at("tas", t, -16.5, randf_range(1.04, 1.18)))


## Kutuları elle verenler için. kutular: birim kutunun Transform3D'leri (ebeveynin uzayı) · dolu: duvarın dolu hacimleri (AABB):
## oyuğun içi yalnız burada görünür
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
