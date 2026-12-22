extends RefCounted
## IST3D eski çizimin kesilmesi (P6). Kitin kapladığı hacimlerde (ALAN) eski ağların üçgenleri, çoklu ağların örnekleri, parçacık ve
## lambaları susar. Çarpışma, düğüm ağacı, adlar ve rastgele sayı sırası bugünkü gibi kalır: eski kod olduğu gibi koşar, yalnız ÇİZİMİ kesilir.
## Büyük levha (cadde döşemesi, sur yolu) alan sınırında gerçekten bölünür (üçgen – kutu kesimi), dışarıda kalan parçası durur.
##
## Alanlar bölgenin kendi çerçevesindedir (31o: kapı ortası x 0, iç surun şehir yüzü z −4). "kal": bu alanda duran yatay yüzeyler
## [y alt, y üst] (kule terası y 19,12: kit yalnız dikey yüzü, saçağı ve korkuluğu getirir; terasın üstündeki eşya kabuğun içinde kalır, kesilmez).

const TERAS := [19.05, 19.2]
const ALAN := {
	"cadde": [
		{"kutu": AABB(Vector3(-15.2, -0.6, -34.0), Vector3(30.4, 45.0, 30.35))},                          # cadde, evler, yan aralıklar, sur dibi (z −34…−3,65)
		{"kutu": AABB(Vector3(-30.02, -0.6, -12.0), Vector3(60.04, 14.6, 8.44))},                         # iki duvar kolu ve sur dibi eteği (z −12…−3,56)
		{"kutu": AABB(Vector3(-17.6, 12.0, -5.2), Vector3(35.2, 12.0, 1.64)), "kal": TERAS},              # kule üstlerinin şehir yüzü ve ön korkuluk (z −5,2…−3,56)
		{"kutu": AABB(Vector3(-17.6, 13.95, -3.6), Vector3(1.05, 10.0, 8.95)), "kal": TERAS},             # kule yan kabukları (yüz + saçak + korkuluk, z ≤ 5,35)
		{"kutu": AABB(Vector3(-3.55, 13.95, -3.6), Vector3(0.85, 10.0, 8.95)), "kal": TERAS},
		{"kutu": AABB(Vector3(2.70, 13.95, -3.6), Vector3(0.85, 10.0, 8.95)), "kal": TERAS},
		{"kutu": AABB(Vector3(16.55, 13.95, -3.6), Vector3(1.05, 10.0, 8.95)), "kal": TERAS},
		{"kutu": AABB(Vector3(-3.46, 17.95, 5.3), Vector3(0.76, 6.05, 0.9))},                               # kulelerin arka köşesinde eski silmenin kit silmesinden taşan ucu (konsolların arasından da görünüyordu)
		{"kutu": AABB(Vector3(2.70, 17.95, 5.3), Vector3(0.76, 6.05, 0.9))},
		{"kutu": AABB(Vector3(-3.90, 18.05, 5.6), Vector3(0.52, 1.8, 1.0))},
		{"kutu": AABB(Vector3(3.38, 18.05, 5.6), Vector3(0.52, 1.8, 1.0))},
		{"kutu": AABB(Vector3(-6.35, 19.13, -3.25), Vector3(0.5, 4.0, 2.15))},                             # eski sancak ve direği: kitinki aynı yerde (kule31_*_tepe, _sancak)
		{"kutu": AABB(Vector3(-3.76, -0.6, -4.2), Vector3(7.52, 14.6, 22.74))},                           # kapı gözü, oda, koridor, dış kapı (z ≤ 18,54)
	],
}
## Bu düğümlerin altı hiç kesilmez (kişi, eşya, kit)
const DOKUNMA := ["ist3d", "walker"]


static func _disla(n: Node) -> bool:
	if n is CharacterBody3D or n is Skeleton3D or n is Person:
		return true
	for m in DOKUNMA:
		if n.has_meta(m):
			return true
	return false


static var _son := 0          # ana iş parçacığındaki sürekli işin başı (usec)


## kokler: eski görünüşün kökleri. Dönen {"ucgen": kesilen üçgen, "dugum", "en_uzun": usec (ana iş parçacığında kesintisiz en uzun iş)}
static func uygula(kokler: Array, bolge: String, bol := true) -> Dictionary:
	var o := {"ucgen": 0, "dugum": 0, "ornek": 0, "isik": 0, "parcacik": 0, "en_uzun": 0, "en_uzun_ad": ""}
	var alan: Array = ALAN[bolge]
	var kume: Array[Node] = []
	_son = Time.get_ticks_usec()
	for k: Node in kokler:
		if is_instance_valid(k):
			_topla(k, kume)
	await _nefes(o, bol, "topla")
	for n: Node3D in kume:
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		if n is MeshInstance3D:
			await _ag(n as MeshInstance3D, alan, o, bol)
		elif n is MultiMeshInstance3D:
			_coklu(n as MultiMeshInstance3D, alan, o)
		elif n is Light3D or n is GPUParticles3D or n is CPUParticles3D:
			if _icinde(n.global_position, alan):
				n.visible = false
				if n is GPUParticles3D:
					(n as GPUParticles3D).emitting = false
				elif n is CPUParticles3D:
					(n as CPUParticles3D).emitting = false
				o["isik" if n is Light3D else "parcacik"] += 1
		await _nefes(o, bol, String(n.name))
	return o


static func _topla(n: Node, kume: Array[Node]) -> void:
	if _disla(n):
		return
	if n is MeshInstance3D or n is MultiMeshInstance3D or (n is Light3D and not n is DirectionalLight3D) or n is GPUParticles3D or n is CPUParticles3D:
		kume.append(n)
	for c in n.get_children():
		_topla(c, kume)


static func icinde(p: Vector3, bolge: String) -> bool:
	return _icinde(p, ALAN[bolge])


static func _icinde(p: Vector3, alan: Array) -> bool:
	for a: Dictionary in alan:
		if (a["kutu"] as AABB).has_point(p):
			return true
	return false


static func _coklu(n: MultiMeshInstance3D, alan: Array, o: Dictionary) -> void:
	var mm := n.multimesh
	if mm == null or mm.instance_count == 0:
		return
	var gx := n.global_transform
	var kal := PackedInt32Array()
	for i in mm.instance_count:
		if not _icinde(gx * mm.get_instance_transform(i).origin, alan):
			kal.append(i)
	if kal.size() == mm.instance_count:
		return
	o["ornek"] += mm.instance_count - kal.size()
	if kal.is_empty():
		n.visible = false
		return
	var y := MultiMesh.new()
	y.transform_format = mm.transform_format
	y.use_colors = mm.use_colors
	y.use_custom_data = mm.use_custom_data
	y.mesh = mm.mesh
	y.instance_count = kal.size()
	for j in kal.size():
		y.set_instance_transform(j, mm.get_instance_transform(kal[j]))
		if mm.use_colors:
			y.set_instance_color(j, mm.get_instance_color(kal[j]))
		if mm.use_custom_data:
			y.set_instance_custom_data(j, mm.get_instance_custom_data(kal[j]))
	n.multimesh = y


static func _ag(n: MeshInstance3D, alan: Array, o: Dictionary, bol: bool) -> void:
	if n.mesh == null or not n.visible:
		return
	var gx := n.global_transform
	var kutu := gx * n.mesh.get_aabb()
	var ilgili: Array = []
	for a: Dictionary in alan:
		var k: AABB = a["kutu"]
		if not k.intersects(kutu):
			continue
		if k.encloses(kutu) and not a.has("kal"):
			n.visible = false
			o["dugum"] += 1
			return
		ilgili.append(a)
	if ilgili.is_empty() or n.skin != null:
		return
	# Diziler ana iş parçacığında okunur, kesim işçide yapılır, yeni yüzey ana iş parçacığında kurulur
	var eski: Array = []
	for s in n.mesh.get_surface_count():
		if n.mesh is ArrayMesh and (n.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return
		eski.append(n.mesh.surface_get_arrays(s))
		await _nefes(o, bol, "oku %s/%d %d" % [n.name, s, (eski[-1][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])
	var sonuc: Array = []
	sonuc.resize(eski.size())
	var is_ := func(s: int) -> void: sonuc[s] = _kes(eski[s], gx, ilgili)
	if bol:
		var gr := WorkerThreadPool.add_group_task(is_, eski.size(), -1, false, "ist3d kesim")
		while not WorkerThreadPool.is_group_task_completed(gr):
			await (Engine.get_main_loop() as SceneTree).process_frame
			_son = Time.get_ticks_usec()
		WorkerThreadPool.wait_for_group_task_completion(gr)
	else:
		for s in eski.size():
			is_.call(s)
	if not is_instance_valid(n) or sonuc.all(func(r): return int(r[1]) == 0):
		return
	o["dugum"] += 1
	var y := ArrayMesh.new()
	for s in eski.size():
		o["ucgen"] += int(sonuc[s][1])
		var oz: Array = sonuc[s][0]
		if (oz[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			continue
		var bayrak := 0
		if n.mesh is ArrayMesh:
			for c in 4:                                                       # özel kanal biçimleri aynen
				bayrak |= (n.mesh as ArrayMesh).surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, oz, [], {}, bayrak)
		var om := n.get_surface_override_material(s) if n.material_override == null else null
		y.surface_set_material(y.get_surface_count() - 1, om if om != null else n.mesh.surface_get_material(s))
		await _nefes(o, bol, "yaz %s/%d %d" % [n.name, s, (oz[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])
	if not is_instance_valid(n):
		return
	if y.get_surface_count() == 0:
		n.visible = false
		return
	for s in n.get_surface_override_material_count():
		n.set_surface_override_material(s, null)
	n.mesh = y


## Kesintisiz işin süresini yazar; 3,5 ms'yi aştıysa kareyi bırakır (sınır: tek iş ≤ 6 ms)
static func _nefes(o: Dictionary, bol: bool, ad: String) -> void:
	var g := Time.get_ticks_usec() - _son
	if g > int(o["en_uzun"]):
		o["en_uzun"] = g
		o["en_uzun_ad"] = ad
	if bol and g > 3500:
		if g > 6000:
			o["agir"] = String(o.get("agir", "")) + "%s=%.1f " % [ad, g / 1000.0]
		await (Engine.get_main_loop() as SceneTree).process_frame
		_son = Time.get_ticks_usec()
	elif not bol:
		_son = Time.get_ticks_usec()


## Üçgenler alan kutularıyla kesilir (iş parçacığında da çalışır). Dönen [diziler, kesilen üçgen sayısı]. Köşe verisi (normal, renk, uv…) doğrusal ara değerle taşınır.
static func _kes(d: Array, gx: Transform3D, alan: Array) -> Array:
	var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if ix.is_empty():
		ix.resize(v.size())
		for i in v.size():
			ix[i] = i
	var w := gx * v
	var kal := PackedInt32Array()
	var ek: Array = []                # yeni köşe: [a, b, t] zinciri çözülmüş ağırlıklar → [[i, j, k], [wa, wb, wc]]
	var kesilen := 0
	for q in range(0, ix.size(), 3):
		var ia := ix[q]
		var ib := ix[q + 1]
		var ic := ix[q + 2]
		var a := w[ia]
		var b := w[ib]
		var c := w[ic]
		var kucuk := a.min(b).min(c)
		var buyuk := a.max(b).max(c)
		var deger := false
		for z: Dictionary in alan:
			var k: AABB = z["kutu"]
			if buyuk.x > k.position.x and kucuk.x < k.end.x and buyuk.y > k.position.y and kucuk.y < k.end.y and buyuk.z > k.position.z and kucuk.z < k.end.z:
				deger = true
				break
		if not deger:
			kal.append(ia); kal.append(ib); kal.append(ic)
			continue
		var n := (c - a).cross(b - a)
		var yukari := n.y > 0.9 * n.length()
		var cok: Array = [[[a, Vector3(1, 0, 0)], [b, Vector3(0, 1, 0)], [c, Vector3(0, 0, 1)]]]
		var dokundu := false
		for z: Dictionary in alan:
			if yukari and z.has("kal") and a.y > float(z["kal"][0]) and a.y < float(z["kal"][1]):
				continue
			var yeni: Array = []
			for p: Array in cok:
				var r: Array = _kutu_disi(p, z["kutu"])
				if r[1]:
					dokundu = true
				yeni.append_array(r[0])
			cok = yeni
		if not dokundu:
			kal.append(ia); kal.append(ib); kal.append(ic)
		else:
			kesilen += 1
			for p: Array in cok:
				for i in range(1, p.size() - 1):
					for u in [p[0], p[i], p[i + 1]]:
						kal.append(v.size() + ek.size())
						ek.append([ia, ib, ic, u[1]])
	if kesilen == 0:
		return [d, 0]
	return [_topar(d, kal, ek), kesilen]


## Dışbükey çokgenin kutu DIŞINDA kalan parçaları. p: [[konum, ağırlık], …]; Dönen [parçalar, içeride bir şey kaldı mı]
static func _kutu_disi(p: Array, k: AABB) -> Array:
	var dis: Array = []
	var ic := p
	for e in 3:
		for yon in 2:
			var s: float = k.position[e] if yon == 0 else k.end[e]
			var isr := -1.0 if yon == 0 else 1.0
			var di: Array = []
			var ii: Array = []
			var m := ic.size()
			for i in m:
				var a: Array = ic[i]
				var b: Array = ic[(i + 1) % m]
				var da := ((a[0] as Vector3)[e] - s) * isr
				var db := ((b[0] as Vector3)[e] - s) * isr
				if da >= -1e-5:
					di.append(a)
				if da <= 1e-5:
					ii.append(a)
				if (da > 1e-5 and db < -1e-5) or (da < -1e-5 and db > 1e-5):
					var f := da / (da - db)
					var y := [(a[0] as Vector3).lerp(b[0], f), (a[1] as Vector3).lerp(b[1], f)]
					di.append(y)
					ii.append(y)
			if ii.size() < 3:
				return [[p], false]
			if di.size() >= 3 and _alan(di) > 1e-8:
				dis.append(di)
			ic = ii
	if _alan(ic) < 1e-8:
		return [[p], false]
	return [dis, true]


static func _alan(p: Array) -> float:
	var t := Vector3.ZERO
	for i in range(1, p.size() - 1):
		t += ((p[i][0] as Vector3) - p[0][0]).cross((p[i + 1][0] as Vector3) - p[0][0])
	return t.length()


## Kalan üçgenler → sıkı diziler (kullanılmayan köşe taşınmaz)
static func _topar(d: Array, kal: PackedInt32Array, ek: Array) -> Array:
	var nv := (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var es := {}
	var sira := PackedInt32Array()
	var yx := PackedInt32Array()
	yx.resize(kal.size())
	for i in kal.size():
		var k := kal[i]
		var j: int = es.get(k, -1)
		if j < 0:
			j = sira.size()
			es[k] = j
			sira.append(k)
		yx[i] = j
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	for s in Mesh.ARRAY_MAX:
		if s == Mesh.ARRAY_INDEX or d[s] == null:
			continue
		var boy: int = d[s].size() / nv
		if boy == 0:
			continue
		var y = d[s].duplicate()
		y.resize(sira.size() * boy)
		for i in sira.size():
			var k := sira[i]
			for c in boy:
				if k < nv:
					y[i * boy + c] = d[s][k * boy + c]
				else:
					var e: Array = ek[k - nv]
					var g: Vector3 = e[3]
					y[i * boy + c] = d[s][int(e[0]) * boy + c] * g.x + d[s][int(e[1]) * boy + c] * g.y + d[s][int(e[2]) * boy + c] * g.z
		r[s] = y
	r[Mesh.ARRAY_INDEX] = yx
	return r
