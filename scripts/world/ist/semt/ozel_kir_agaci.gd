extends RefCounted
## Sur dışının ağaçları (S3): dunya.gd _karsi_kiyilar'ın "Karsi_agac / servi / cali" öbekleri aynı yerde, aynı boyda kalır; ağ P9'un
## uzak kademesi olur (50–88 üçgen). Öbek düğümü ve örnek sayısı değişmez; ağaç öbeği iki türe bölünür (öbek başına bir ek çizim).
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
static var olcum := {}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var dunya: Node = ebeveyn
	while dunya != null and not (dunya is IstDunya):
		dunya = dunya.get_parent()
	if dunya == null:
		return
	var t0 := Time.get_ticks_usec()
	var ol := {"obek": 0, "ornek": 0, "ucgen_eski": 0, "ucgen_yeni": 0}
	# kanca kurucuları ada göre sırayla çağırır: kurulacak köyün alanı ağaç dizilmeden önce boşaltılır
	for ad: String in Koy.Veri.KOY:
		if koy_kurulur(ad):
			Koy.kir_sil(ebeveyn, Koy.Veri.KOY[ad])
	for c: Node in dunya.get_children():
		if not (c is MultiMeshInstance3D) or not String(c.name).begins_with("Karsi_"):
			continue
		var tur := String(c.name).get_slice("_", 1)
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
		var k: float = BOY[tur] / maxf(ag.get_aabb().end.y, 0.1)
		for i in xf[j].size():
			var t: Transform3D = xf[j][i]
			xf[j][i] = Transform3D(t.basis.scaled(Vector3.ONE * k), t.origin)
		var mi := S3.coklu(kok, "Kir_%s_%s" % [turler[j], String(eski.name).trim_prefix("Karsi_")], ag, xf[j], [], oz[j], 0.0, eski.visibility_range_end)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ol["obek"] += 1
		ol["ornek"] += xf[j].size()
		ol["ucgen_yeni"] += _ucgen(ag) * xf[j].size()
	eski.layers = 0


static func _ucgen(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		var i := (m as ArrayMesh).surface_get_array_index_len(s) if m is ArrayMesh else 0
		n += (i if i > 0 else (m as ArrayMesh).surface_get_array_len(s) if m is ArrayMesh else 0) / 3
	return n
