extends RefCounted
## EL DENETİMİNİN ağ ölçüsü (yalnız ELDENET=1 iken kullanılır): bir dünya noktası kişinin ÇİZİLEN derisinin / giysisinin kaç m içinde. Giysi kesiti
## (GDeri._sark_profil) her yükseklikte en geniş yeri tutar: önü açık hırka, V yaka gibi girintide boşluğu da "içeride" sayıyordu. Burada her köşe ağırlığı en
## büyük kemiğinin uzayında durur; nokta o kemiklerin uzayına çevrilip en yakın köşe ve normaliyle sınanır. Kol ve el kemikleri katılmaz.
const KOL := ["Upperarm", "Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc", "Elbow"]
const ARAMA := 0.10      # m: bu uzaklıkta yüzey yoksa karar kesite kalır

static var _on := {}     # model adı + ağ kimlikleri -> [[kemik, köşeler, normaller, ızgara], …]


static func _kur(g) -> Array:
	var ms: Array = []
	var im := ""
	for mi: MeshInstance3D in (g.skel as Skeleton3D).find_children("*", "MeshInstance3D", true, false):
		if mi.skin != null and mi.mesh != null and mi.is_visible_in_tree():
			ms.append(mi)
			im += "%d|" % mi.mesh.get_instance_id()
	if _on.has(im):
		return _on[im]
	var hucre := ARAMA * 0.5 / absf((g.skel as Skeleton3D).global_basis.get_scale().x)
	var kv := {}
	for mi: MeshInstance3D in ms:
		var bi := PackedInt32Array()
		var bp: Array = []
		for b in mi.skin.get_bind_count():
			var k := mi.skin.get_bind_bone(b)
			if k < 0:
				k = g.skel.find_bone(mi.skin.get_bind_name(b))
			if k >= 0:
				var ad: String = g.skel.get_bone_name(k)
				if KOL.any(func(x: String) -> bool: return ad.contains(x)):
					k = -1
			bi.append(k)
			bp.append(mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			if ar[Mesh.ARRAY_BONES] == null or ar[Mesh.ARRAY_NORMAL] == null:
				continue
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var no: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
			var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var n := int(bo.size() / maxi(v.size(), 1))
			for i in v.size():
				var en := i * n
				for k in range(i * n + 1, i * n + n):
					if we[k] > we[en]:
						en = k
				var b := bo[en]
				if bi[b] < 0:
					continue
				if not kv.has(bi[b]):
					kv[bi[b]] = [PackedVector3Array(), PackedVector3Array(), {}]
				var e: Array = kv[bi[b]]
				var q: Vector3 = (bp[b] as Transform3D) * v[i]
				var h := Vector3i((q / hucre).floor())
				(e[2] as Dictionary).get_or_add(h, []).append((e[0] as PackedVector3Array).size())
				e[0].append(q)
				e[1].append(((bp[b] as Transform3D).basis * no[i]).normalized())
	var r: Array = []
	for k: int in kv:
		r.append([k, kv[k][0], kv[k][1], kv[k][2], hucre])
	_on[im] = r
	return r


## Noktaların en derini (m, artı içeride); yakınında yüzey yoksa NAN, hepsi dışarıdaysa -1
static func derin(g, noktalar: PackedVector3Array) -> float:
	var gx: Transform3D = (g.skel as Skeleton3D).global_transform
	var ws := absf(gx.basis.get_scale().x)
	var ls := _kur(g)
	var ters: Array = []
	for e: Array in ls:
		ters.append((gx * (g.skel as Skeleton3D).get_bone_global_pose(e[0])).affine_inverse())
	var en := -1.0
	var bulundu := false
	for p in noktalar:
		var ya: Array = []      # [uzaklık², iç çarpım]
		var dk := 1e9
		for j in ls.size():
			var e: Array = ls[j]
			var q: Vector3 = (ters[j] as Transform3D) * p
			var h := Vector3i((q / float(e[4])).floor())
			var iz: Dictionary = e[3]
			for x in range(h.x - 2, h.x + 3):
				for y in range(h.y - 2, h.y + 3):
					for z in range(h.z - 2, h.z + 3):
						var k := Vector3i(x, y, z)
						if not iz.has(k):
							continue
						for i: int in iz[k]:
							var f: Vector3 = q - (e[1] as PackedVector3Array)[i]
							var d := f.length_squared()
							if d < dk * 1.6 + 1e-9:
								dk = minf(dk, d)
								ya.append([d, f.dot((e[2] as PackedVector3Array)[i])])
		if ya.is_empty():
			continue
		bulundu = true
		var oy := 0.0
		for a: Array in ya:
			if a[0] <= dk * 1.6 + 1e-9:
				oy += signf(a[1]) / (sqrt(a[0]) + 1e-6)
		if oy < 0.0:
			en = maxf(en, sqrt(dk) * ws)
	return en if bulundu else NAN
