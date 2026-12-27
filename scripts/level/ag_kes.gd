extends RefCounted
## AĞ KESME: hazır bir modelin ağında kapı/pencere boşluğu açar ya da birleşik ağın bir parçasını (tek raf, tek sandık) ayırır.
##   AgKes.kutu_ac(cadir, AABB(...), uzay)            # uzay: kutunun ekseni (varsayılan dünya); kenarlar düz kesilir
##   var p := AgKes.parca_ayir(mi, AABB(...))         # {"parca": ArrayMesh, "kalan": ArrayMesh, "tam": Mesh} ya da {}
##   var s := AgKes.sec(mi, func(orta: Vector3) -> bool: return orta.y > 1.0)     # {"giden": ArrayMesh, "kalan": ArrayMesh} ya da {}
## Ayar: parca_ayir'da en_az (köşe), karart {"ust": y, "en_cok": 0-1} (y'nin üstünde pişmiş ışığın tavanı; parça yatınca parlamasın),
##   arka {"kutu": AABB, "yon": yüz yönü, "kal": kalınlık} (hazır ağda silinmiş arka yüz: kutudaki yüzün tersi eklenir)

const ARADA := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]


## kok ve altındaki ağlarda kutunun içinde kalan üçgenler gider, kutunun yüzlerinden geçenler bölünür. Döner: kesilen ağ sayısı
static func kutu_ac(kok: Node, kutu: AABB, uzay := Transform3D.IDENTITY) -> int:
	var say := 0
	if kok == null:
		return 0
	var ters := uzay.affine_inverse()
	for mi: MeshInstance3D in ([kok] if kok is MeshInstance3D else []) + kok.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin != null:
			continue
		var g := ters * mi.global_transform
		if not (g * mi.get_aabb()).intersects(kutu):
			continue
		var ag := ArrayMesh.new()
		var kesik := 0
		var ust: Array = []
		for yz in mi.mesh.get_surface_count():
			var dz: Array = mi.mesh.surface_get_arrays(yz)
			ust.append(mi.get_surface_override_material(yz))
			var y := _yuz_kes(dz, g, kutu)
			kesik += int(y[1])
			if (y[0][Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				ust.pop_back()
				continue
			ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, y[0])
			ag.surface_set_material(ag.get_surface_count() - 1, mi.mesh.surface_get_material(yz))
		if kesik == 0:
			continue
		mi.mesh = ag
		for i in ust.size():
			mi.set_surface_override_material(i, ust[i])
		mi.set_meta("birlesik", true)      # kutusu boşluğu da kapsar: görüş denetimi üçgenlere bakar
		say += 1
	return say


static func _yuz_kes(dz: Array, g: Transform3D, k: AABB) -> Array:
	var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
	var ix := PackedInt32Array()
	if dz[Mesh.ARRAY_INDEX] is PackedInt32Array and not (dz[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		ix = dz[Mesh.ARRAY_INDEX]
	else:
		ix = PackedInt32Array(range(ver.size()))
	var o: Array = []
	o.resize(Mesh.ARRAY_MAX)
	var var_olan: Array = []      # dokusuz, renksiz ağ da olur: yalnız taşıdığı özellikler ara değerlenir
	for c: int in ARADA:
		if dz[c] != null and dz[c].size() == ver.size():
			o[c] = dz[c].duplicate()
			var_olan.append(c)
	var son := k.end
	var yeni := PackedInt32Array()
	var kesik := 0
	for t in range(0, ix.size() - 2, 3):
		var p := [g * ver[ix[t]], g * ver[ix[t + 1]], g * ver[ix[t + 2]]]
		if not AABB(p[0], Vector3.ZERO).expand(p[1]).expand(p[2]).intersects(k):
			yeni.append_array([ix[t], ix[t + 1], ix[t + 2]])
			continue
		kesik += 1
		var ic: Array = []      # [kutunun uzayında yer, köşe ağırlıkları]
		for q in 3:
			ic.append([p[q], Vector3(1.0 if q == 0 else 0.0, 1.0 if q == 1 else 0.0, 1.0 if q == 2 else 0.0)])
		for d: Array in [[0, k.position.x, -1.0], [0, son.x, 1.0], [1, k.position.y, -1.0], [1, son.y, 1.0], [2, k.position.z, -1.0], [2, son.z, 1.0]]:
			var dis := _bol(ic, d[0], d[1], d[2])
			ic = _bol(ic, d[0], d[1], -float(d[2]))
			for q in range(1, dis.size() - 1):
				for e: Array in [dis[0], dis[q], dis[q + 1]]:
					var w: Vector3 = e[1]
					yeni.append(o[Mesh.ARRAY_VERTEX].size())
					for c: int in var_olan:
						var deg: Variant = dz[c][ix[t]] * w.x + dz[c][ix[t + 1]] * w.y + dz[c][ix[t + 2]] * w.z
						o[c].append(deg.normalized() if c == Mesh.ARRAY_NORMAL else deg)
			if ic.size() < 3:
				break
	o[Mesh.ARRAY_INDEX] = yeni
	return [o, kesik]


## Çokgenin e ekseninde d düzleminin yon yanında kalan parçası
static func _bol(c: Array, e: int, d: float, yon: float) -> Array:
	var o: Array = []
	for i in c.size():
		var a: Array = c[i]
		var b: Array = c[(i + 1) % c.size()]
		var ua := ((a[0] as Vector3)[e] - d) * yon
		var ub := ((b[0] as Vector3)[e] - d) * yon
		if ua >= 0.0:
			o.append(a)
		if (ua > 0.0 and ub < 0.0) or (ua < 0.0 and ub > 0.0):
			var t := ua / (ua - ub)
			o.append([(a[0] as Vector3).lerp(b[0], t), (a[1] as Vector3).lerp(b[1], t)])
	return o


## Üçgen seçer (kenar kesilmez): uyar(üçgenin ortası) doğruysa "giden"e, değilse "kalan"a. Orta, ağın yerelindedir; dunya: dünya uzayında.
## Ağa dokunmaz, iki yeni ağ verir; hiç üçgen seçilmediyse {}. Köşeler kopyalanmaz (iki ağ da bütün köşeleri taşır): küçük ağ için
static func sec(mi: MeshInstance3D, uyar: Callable, dunya := false) -> Dictionary:
	if mi == null or not mi.mesh is ArrayMesh:
		return {}
	var g := mi.global_transform if dunya else Transform3D.IDENTITY
	var kalan := ArrayMesh.new()
	var giden := ArrayMesh.new()
	for y in mi.mesh.get_surface_count():
		var d := mi.mesh.surface_get_arrays(y)
		if d.is_empty():
			return {}
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if d[Mesh.ARRAY_INDEX] != null:
			ix = d[Mesh.ARRAY_INDEX]
		if ix.is_empty():
			ix = PackedInt32Array(range(v.size()))
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var uc := PackedInt32Array([ix[i], ix[i + 1], ix[i + 2]])
			if uyar.call(g * ((v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0)):
				b.append_array(uc)
			else:
				a.append_array(uc)
		for q: Array in [[a, kalan], [b, giden]]:
			if not (q[0] as PackedInt32Array).is_empty():
				var e := d.duplicate()
				e[Mesh.ARRAY_INDEX] = q[0]
				var ag: ArrayMesh = q[1]
				ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e)
				ag.surface_set_material(ag.get_surface_count() - 1, mi.mesh.surface_get_material(y))
	return {"giden": giden, "kalan": kalan} if giden.get_surface_count() > 0 else {}


## Tek yüzlü birleşik ağdan, köşeleri kutunun içinde kalan üçgenler ayrı ağ olur (özel kanallar da taşınır). kutu: ağın yerelinde
static func parca_ayir(mi: MeshInstance3D, kutu: AABB, ayar := {}) -> Dictionary:
	if mi == null or not mi.mesh is ArrayMesh or mi.mesh.get_surface_count() != 1:
		return {}
	var dz: Array = mi.mesh.surface_get_arrays(0)
	var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
	if not dz[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return {}
	var ix: PackedInt32Array = dz[Mesh.ARRAY_INDEX]
	var yeni := PackedInt32Array()      # köşe → ayrılan ağdaki sırası
	yeni.resize(ver.size())
	yeni.fill(-1)
	var al := PackedInt32Array()
	for k in ver.size():
		if kutu.has_point(ver[k]):
			yeni[k] = al.size()
			al.append(k)
	if al.size() < int(ayar.get("en_az", 60)):
		return {}
	var raf := PackedInt32Array()
	var kalan := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if yeni[ix[t]] >= 0 and yeni[ix[t + 1]] >= 0 and yeni[ix[t + 2]] >= 0:
			raf.append_array([yeni[ix[t]], yeni[ix[t + 1]], yeni[ix[t + 2]]])
		else:
			kalan.append_array([ix[t], ix[t + 1], ix[t + 2]])
	var bic: int = (mi.mesh as ArrayMesh).surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var rz: Array = []
	rz.resize(Mesh.ARRAY_MAX)
	for c in Mesh.ARRAY_MAX:
		if dz[c] == null or c == Mesh.ARRAY_INDEX:
			continue
		var eski: Variant = dz[c]
		var bol: int = eski.size() / ver.size()
		var kop: Variant = eski.duplicate()
		kop.resize(al.size() * bol)
		for k in al.size():
			for q in bol:
				kop[k * bol + q] = eski[al[k] * bol + q]
		rz[c] = kop
	rz[Mesh.ARRAY_INDEX] = raf
	var kr: Dictionary = ayar.get("karart", {})
	if not kr.is_empty() and rz[Mesh.ARRAY_COLOR] is PackedColorArray:
		var rk: PackedColorArray = rz[Mesh.ARRAY_COLOR]
		for k in rk.size():
			if (rz[Mesh.ARRAY_VERTEX][k] as Vector3).y > float(kr["ust"]):
				rk[k] = Color(minf(rk[k].r, kr["en_cok"]), minf(rk[k].g, kr["en_cok"]), rk[k].b, rk[k].a)
		rz[Mesh.ARRAY_COLOR] = rk
	if ayar.has("arka"):
		_arka_ekle(rz, ayar["arka"])
	dz[Mesh.ARRAY_INDEX] = kalan
	var ra := ArrayMesh.new()
	ra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rz, [], {}, bic)
	ra.surface_set_material(0, mi.mesh.surface_get_material(0))
	var ka := ArrayMesh.new()
	ka.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz, [], {}, bic)
	ka.surface_set_material(0, mi.mesh.surface_get_material(0))
	return {"parca": ra, "kalan": ka, "tam": mi.mesh}


static func _arka_ekle(rz: Array, a: Dictionary) -> void:
	var yon: Vector3 = a["yon"]
	var kutu: AABB = a["kutu"]
	var ver: PackedVector3Array = rz[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = rz[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = rz[Mesh.ARRAY_INDEX]
	var kaynak := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if nor[ix[t]].dot(yon) > 0.7 and kutu.has_point(ver[ix[t]]) and kutu.has_point(ver[ix[t + 1]]) and kutu.has_point(ver[ix[t + 2]]):
			kaynak.append_array([ix[t], ix[t + 2], ix[t + 1]])      # ters sarım: arkadan görünür
	if kaynak.is_empty():
		return
	var n0 := ver.size()
	for c in Mesh.ARRAY_MAX:
		if rz[c] == null or c == Mesh.ARRAY_INDEX:
			continue
		var dizi: Variant = rz[c]
		var bol: int = dizi.size() / n0
		for i in kaynak:
			for q in bol:
				var deg: Variant = dizi[i * bol + q]
				if c == Mesh.ARRAY_VERTEX:
					deg -= yon * float(a.get("kal", 0.05))
				elif c == Mesh.ARRAY_NORMAL:
					deg = -deg
				dizi.append(deg)
		rz[c] = dizi
	for i in kaynak.size():
		ix.append(n0 + i)
	rz[Mesh.ARRAY_INDEX] = ix
