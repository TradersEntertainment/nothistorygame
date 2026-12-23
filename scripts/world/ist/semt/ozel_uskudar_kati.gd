extends RefCounted
## ÜSKÜDAR'ın çarpışma kutuları (ev, set, merdiven, mescit, iskele, iri eşya): bugün boş olan yer, bu yüzden yalnız --semt-arsa=1.
## Yer ve kot ozel_uskudar.gd'nin aynı hesabından; form 12'nin 6 m çevresinde kutu yok.
const SEMT := "Üsküdar"
const BOLUM := []
const DUNYA := "v2"
const ARSA := true
const U := preload("res://scripts/world/ist/semt/ozel_uskudar.gd")
const PARCA := U.PARCA
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const V := preload("res://scripts/world/ist/semt/ozel_uskudar_veri.gd")


static func _kutu(sb: StaticBody3D, xf: Transform3D, a: Vector3, b: Vector3) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = (b - a).abs()
	c.shape = s
	c.transform = xf * Transform3D(Basis.IDENTITY, (a + b) * 0.5)
	sb.add_child(c)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if not S3.tam(PARCA):
		return
	U._yh.clear()
	var kot := PackedFloat32Array()
	for e: Array in V.EV:
		kot.append(U._kot(e))
	var sb := StaticBody3D.new()
	sb.name = "Uskudar_kati"
	ebeveyn.add_child(sb)
	for i in V.EV.size():
		var e: Array = V.EV[i]
		var g: Array = V.GOVDE[e[0]]
		var xf := U._yer(e[1], e[2], e[3], kot[i])
		var x0: float = g[0] - 0.35
		var x1: float = g[1] + 0.35
		var dip := minf(U._ayak(xf, x0, x1, float(g[2]) - 0.3, float(g[3]) + 1.4).x - kot[i], 0.0) - 0.4
		_kutu(sb, xf, Vector3(g[0], -0.03, g[2]), Vector3(g[1], g[5], g[3]))
		_kutu(sb, xf, Vector3(x0, dip, float(g[2]) - 0.3), Vector3(x1, -0.03, float(g[3]) + 1.4))
		if e[6] == 0:
			continue
		var s: float = e[5]      # merdiven: eğik kutu
		var bx := x1 if s > 0 else x0
		var adet := 0
		while adet < 20:
			var p := xf * Vector3(bx + s * (adet + 0.5) * 0.29, 0, float(g[3]) + 0.75)
			if kot[i] - 0.03 - 0.2 * (adet + 1) <= U.yuz(p.x, p.z) - 0.02:
				break
			adet += 1
		if adet > 0:
			var egik := Transform3D(Basis(Vector3(0, 0, 1), -s * atan2(0.2, 0.29)), Vector3(bx + s * adet * 0.145, -adet * 0.1 - 0.13, float(g[3]) + 0.75))
			var yb := Vector2(adet * 0.29, adet * 0.2).length() * 0.5
			_kutu(sb, xf * egik, Vector3(-yb, -0.3, -0.64), Vector3(yb, 0.0, 0.64))
	var mx := U._yer(V.MESCIT[0], V.MESCIT[1], V.MESCIT[2], U._mescit_kot())
	for q: Array in [[Vector3(-6, 0, -6), Vector3(6, 7, 6)], [Vector3(6.28, 0, -5.72), Vector3(8.52, 12, -3.48)], [Vector3(-9.8, -1, 10.8), Vector3(-1.4, 1.25, 11.2)], [Vector3(1.4, -1, 10.8), Vector3(10.8, 1.25, 11.2)],
			[Vector3(-9.8, -1, -8.6), Vector3(-9.4, 1.25, 11.2)], [Vector3(10.4, -1, -8.6), Vector3(10.8, 1.25, 11.2)], [Vector3(-10.3, -4.5, -9.2), Vector3(11.3, -0.03, 11.7)]]:
		_kutu(sb, mx, q[0], q[1])
	var ix := U._yer(V.ISKELE[0], V.ISKELE[1], V.ISKELE[2])
	_kutu(sb, ix, Vector3(-13, -2.2, -7), Vector3(12, 1, 1.6))
	_kutu(sb, ix, Vector3(-1.5, 0.7, 1.6), Vector3(1.5, 1.05, 25))
	for q: Array in V.ESYA:
		if q[5] == 2 or q[0] in ["avlu_ip34_a", "kiyi_ag_yigin", "koy_esya_horoz", "koy_esya_tavuk_a", "koy_esya_tavuk_b", "esya_testi_a", "esya_testi_b"]:
			continue
		var ab: AABB = S3.k().ag(q[0], 0).get_aabb()
		_kutu(sb, U._esya_yer(q).orthonormalized(), ab.position * float(q[4]), ab.end * float(q[4]))
	print("USKUDAR kati=%d" % sb.get_child_count())
