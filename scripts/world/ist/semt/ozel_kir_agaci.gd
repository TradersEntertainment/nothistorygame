extends RefCounted
## Sur dışının ağaçları (S3): dunya.gd _karsi_kiyilar'ın "Karsi_agac / servi / cali" öbekleri aynı yerde, aynı boyda kalır; ağ P9'un
## uzak kademesi olur (50–88 üçgen). Örnek sayısı değişmez; ağaç öbeği iki türe bölünür (öbek başına bir ek çizim).
## Uzak öbek (UZAK_M'den ötesi) aynı taç kartını 2, gövdeyi en çok 12 üçgenle çizer: eski ağacın 20 üçgeninden ucuz.
## Çarpışmaları yoktu. Rastgele sıraya dokunulmaz: tür yerden kararlı seçilir.
const SEMT := "Anadolu tepeleri"
const PARCA := ["ihlamur_a", "fistik_cami_a", "dut_a", "zeytin_a", "servi_a", "cali_a"]
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const SemtProfil := preload("res://scripts/world/ist/semt/semt_profil.gd")
## Eski ağın örnek ölçeği 1 iken boyu (dunya.gd _karsi_ag)
const BOY := {"agac": 7.5, "servi": 11.8, "cali": 1.8}
## [ağır basan, seyrek]: Boğaz ve Anadolu yakası; Trakya
const ANADOLU := ["fistik_cami", "ihlamur"]
const TRAKYA := ["ihlamur", "dut"]
## Öbek 560 m'dir, uzaklık merkezinden ölçülür: en yakın köşesi ~125 m ötedeyken uzak ağa geçer
const UZAK_M := 520.0
static var olcum := {}
static var _uzak := {}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var dunya: Node = ebeveyn
	while dunya != null and not (dunya is IstDunya):
		dunya = dunya.get_parent()
	if dunya == null:
		return
	var t0 := Time.get_ticks_usec()
	var ol := {"obek": 0, "ornek": 0, "ucgen_eski": 0, "ucgen_yakin": 0, "ucgen_uzak": 0}
	# kanca kurucuları ada göre sırayla çağırır: kurulacak köyün alanı ağaç dizilmeden önce boşaltılır
	for ad: String in Koy.Veri.KOY:
		if koy_kurulur(ad):
			Koy.kir_sil(ebeveyn, Koy.Veri.KOY[ad])
	ol["sil_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	for c: Node in dunya.get_children():
		if not (c is MultiMeshInstance3D) or not String(c.name).begins_with("Karsi_"):
			continue
		var tur := String(c.name).get_slice("_", 1)
		LoadingScreen.nabiz("s3_kir")
		if BOY.has(tur):
			_degistir(ebeveyn, c, tur, ol)
	ol["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	olcum = ol
	print("S3KIR ", JSON.stringify(ol))


static func koy_kurulur(ad: String) -> bool:
	var b := load("res://scripts/world/ist/semt/ozel_%s.gd" % ad) as GDScript
	if b == null or (Bayrak.var_mi() and not Bayrak.acik(b.SEMT)):
		return false
	for p: String in b.PARCA:
		if not S3.k().call("var_mi", p):
			return false
	return true


static func _degistir(kok: Node3D, eski: MultiMeshInstance3D, tur: String, ol: Dictionary) -> void:
	var mm := eski.multimesh
	var turler: Array = ["servi"] if tur == "servi" else ["cali"] if tur == "cali" else []
	var xf := [[], []]
	var oz := [[], []]
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i)
		if t.basis.get_scale().x < 0.001:             # kuşak ya da köy maskesiyle kaldırılmış
			continue
		if turler.is_empty():
			turler = ANADOLU if t.origin.x - IstGeo.OX > 900.0 else TRAKYA
		var s := SemtProfil.yer_tohum(t.origin.x, t.origin.z, 31)
		var j := 1 if turler.size() > 1 and s < 0.35 else 0
		xf[j].append(t)
		oz[j].append(Color(0.2 + 0.6 * SemtProfil.yer_tohum(t.origin.x, t.origin.z, 32), 0, 0, 0))
	ol["ucgen_eski"] += _ucgen(mm.mesh) * mm.instance_count
	for j in turler.size():
		if xf[j].is_empty():
			continue
		var ag: Mesh = S3.k().call("ag", S3.bitki(turler[j]), 2)
		var k: float = BOY[tur] / S3.bitki_boy(turler[j])
		for i in xf[j].size():
			var t: Transform3D = xf[j][i]
			xf[j][i] = Transform3D(t.basis.scaled(Vector3.ONE * k), t.origin)
		var ad := "Kir_%s_%s" % [turler[j], String(eski.name).trim_prefix("Karsi_")]
		var son := eski.visibility_range_end
		S3.coklu(kok, ad, ag, xf[j], [], oz[j], 0.0, UZAK_M)
		var uz := uzak_ag(turler[j])
		if tur == "cali":                             # uzakta çalı: dutun taç kartı, gövdesiz
			uz = uzak_ag("dut", false)
			for i in xf[j].size():
				var t: Transform3D = xf[j][i]
				xf[j][i] = Transform3D(t.basis.scaled(Vector3.ONE * (S3.bitki_boy("cali") / S3.bitki_boy("dut"))), t.origin)
		S3.coklu(kok, ad + "_uzak", uz, xf[j], [], oz[j], UZAK_M, son)
		ol["obek"] += 1
		ol["ornek"] += xf[j].size()
		ol["ucgen_yakin"] += _ucgen(ag) * xf[j].size()
		ol["ucgen_uzak"] += _ucgen(uz) * xf[j].size()
	eski.layers = 0


## P9 k2 ağından: taç kartının dört köşesi (CUSTOM0 titreme biti 63, UV2 kartın yarı eni ve boyu) ve gövdenin en alttaki üçgenleri
static func uzak_ag(tur: String, govde := true) -> ArrayMesh:
	var an := tur + ("|g" if govde else "")
	if _uzak.has(an):
		return _uzak[an]
	var m: Mesh = S3.k().call("ag", S3.bitki(tur), 2)
	var a := m.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var c0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ad := c0.size() / v.size()
	# taç kartının göz içi yeri CUSTOM0.x bitlerinde: evre (6 bit) = x, salınım (7 bit) = y (ist_bitki.gdshader, uzak kademe)
	var yer := func(i: int) -> Vector2:
		var b := int(c0[i * ad] + 0.5)
		return Vector2(((b >> 18) & 63) - 29.5, ((b >> 5) & 127) - 64.0)
	var kose := [-1, -1, -1, -1]                      # (−,−) (+,−) (+,+) (−,+)
	var yon := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var isaret := 0.0
	var gv: Array = []                                # [alt y, üçgen başı]
	for t in range(0, ix.size(), 3):
		if ((int(c0[ix[t] * ad] + 0.5) >> 12) & 63) == 63:
			var p: Vector2 = yer.call(ix[t])
			isaret += (yer.call(ix[t + 1]) - p).cross(yer.call(ix[t + 2]) - p)
			for j in 3:
				var i := ix[t + j]
				for q in 4:
					if kose[q] < 0 or yer.call(i).dot(yon[q]) > yer.call(kose[q]).dot(yon[q]):
						kose[q] = i
		else:
			gv.append([maxf(v[ix[t]].y, maxf(v[ix[t + 1]].y, v[ix[t + 2]].y)), t])
	var s := PackedInt32Array()
	if kose[0] >= 0:
		s = PackedInt32Array([kose[0], kose[1], kose[2], kose[0], kose[2], kose[3]])
		var al: float = (yer.call(kose[1]) - yer.call(kose[0])).cross(yer.call(kose[2]) - yer.call(kose[0]))
		if absf(al) < 100.0:
			push_error("S3KIR taç kartı boş: " + tur)      # köşeler üst üste: taç çizilmez, yalnız gövde görünür
		if signf(al) != signf(isaret):
			s = PackedInt32Array([kose[0], kose[2], kose[1], kose[0], kose[3], kose[2]])
	if govde:
		gv.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		for g: Array in gv.slice(0, 12):
			for j in 3:
				s.append(ix[int(g[1]) + j])
	a[Mesh.ARRAY_INDEX] = s
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	o.surface_set_material(0, m.surface_get_material(0))
	_uzak[an] = o
	return o


static func _ucgen(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		var i := (m as ArrayMesh).surface_get_array_index_len(s) if m is ArrayMesh else 0
		n += (i if i > 0 else (m as ArrayMesh).surface_get_array_len(s) if m is ArrayMesh else 0) / 3
	return n
