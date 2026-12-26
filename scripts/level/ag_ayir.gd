extends RefCounted
## AĞ AYIRICI: tek ağ olarak gelen modeli birbirine değmeyen parçalarına böler (makine, araba, top arabası, yapı) ki her parça
## ayrı düğümde sökülsün, devrilsin, taşınsın.
## Kurulum: var par := AgAyir.ayir(ag, sinif)   -> {öbek adı: ArrayMesh}; malzemeyi çağıran verir
## sinif(en küçük köşe, en büyük köşe, üçgenin ortası) -> String öbek adı. tek_sinir: köşegeni bundan uzun parça üçgen üçgen
## sınıflanır (halka, kiriş gibi tek parça ağ kesilebilsin), kısası bütün olarak bir öbeğe girer.

static func ayir(ag: ArrayMesh, sinif: Callable, tek_sinir := 1.0) -> Dictionary:
	var cik := {}
	for y in ag.get_surface_count():
		var d := ag.surface_get_arrays(y)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
		var no := PackedInt32Array()
		no.resize(v.size())
		var yer := {}
		for i in v.size():      # aynı noktadaki köşeler tek köşe sayılır
			var a := Vector3i((v[i] * 10000.0).round())
			var n: int = yer.get(a, -1)
			if n < 0:
				n = yer.size()
				yer[a] = n
			no[i] = n
		var ust := PackedInt32Array()
		ust.resize(yer.size())
		for i in ust.size():
			ust[i] = i
		for i in range(0, ix.size(), 3):
			var a := no[ix[i]]
			while ust[a] != a:
				ust[a] = ust[ust[a]]
				a = ust[a]
			for j in 2:
				var b := no[ix[i + 1 + j]]
				while ust[b] != b:
					ust[b] = ust[ust[b]]
					b = ust[b]
				if a != b:
					ust[b] = a
		var en_a := {}
		var en_b := {}
		for i in v.size():
			var a := no[i]
			while ust[a] != a:
				a = ust[a]
			no[i] = a
			if en_a.has(a):
				en_a[a] = (en_a[a] as Vector3).min(v[i])
				en_b[a] = (en_b[a] as Vector3).max(v[i])
			else:
				en_a[a] = v[i]
				en_b[a] = v[i]
		var hazir := {}
		var pay := {}      # öbek -> üçgen başları
		for i in range(0, ix.size(), 3):
			var k := no[ix[i]]
			var ad: String = hazir.get(k, "")
			if ad == "":
				var a: Vector3 = en_a[k]
				var b: Vector3 = en_b[k]
				ad = sinif.call(a, b, (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0)
				if a.distance_to(b) <= tek_sinir:
					hazir[k] = ad
			if not pay.has(ad):
				pay[ad] = []
			(pay[ad] as Array).append(i)
		for ad: String in pay:
			var yeni := PackedInt32Array()
			yeni.resize(v.size())
			yeni.fill(-1)
			var sira := PackedInt32Array()
			var ucgen := PackedInt32Array()
			for t: int in pay[ad]:
				for j in 3:
					var e := ix[t + j]
					if yeni[e] < 0:
						yeni[e] = sira.size()
						sira.append(e)
					ucgen.append(yeni[e])
			var dz := []
			dz.resize(Mesh.ARRAY_MAX)
			for s: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if d[s] == null:
					continue
				var x: Variant = d[s]
				var r: int = x.size() / v.size()
				var z: Variant = x.duplicate()
				z.resize(sira.size() * r)
				for j in sira.size():
					for c in r:
						z[j * r + c] = x[sira[j] * r + c]
				dz[s] = z
			dz[Mesh.ARRAY_INDEX] = ucgen
			if not cik.has(ad):
				cik[ad] = ArrayMesh.new()
			(cik[ad] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	return cik
