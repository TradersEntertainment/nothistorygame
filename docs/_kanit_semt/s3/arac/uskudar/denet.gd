extends RefCounted
## Üsküdar ve Kız Kulesi yer denetimi (başsız koşar): hafif.tscn `denet=1`. Kurucuların kendi hesabını değil, çizilen arazi ağını ve kurulan düğümleri ölçer.
const U := preload("res://scripts/world/ist/semt/ozel_uskudar.gd")
const V := preload("res://scripts/world/ist/semt/ozel_uskudar_veri.gd")
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")


static func kos(dunya: Node3D) -> void:
	var F := IstGeo.w2(2900.0, 1900.0)
	print("DENET form12 h=%.8f (beklenen 5.71661615) form10 kok h=%.6f" % [IstGeo.h(F.x, F.y), maxf(IstGeo.h(701.75, -486.5), 0.3)])
	var su := 0
	var gomuk := 0
	var havada := 0
	var enk := INF
	var set_ := []
	var kose := 0
	for i in V.EV.size():
		var e: Array = V.EV[i]
		var g: Array = V.GOVDE[e[0]]
		var xf := U._yer(e[1], e[2], e[3])
		var kot: float = U._kot(e)
		var x0: float = g[0] - 0.35
		var x1: float = g[1] + 0.35
		var z0: float = g[2] - 0.30
		var z1: float = g[3] + 1.4
		var enaz := INF
		var encok := -INF
		for a in 9:
			for b in 9:
				var p := xf * Vector3(lerpf(g[0], g[1], a / 8.0), 0, lerpf(g[2], g[3], b / 8.0))
				var h: float = U.yuz(p.x, p.z)
				enaz = minf(enaz, h)
				encok = maxf(encok, h)
				kose += 1
		enk = minf(enk, enaz)
		if enaz < 0.3:
			su += 1
		if encok > kot + 0.16:
			gomuk += 1
		set_.append(kot - enaz)
		# set duvarının altı: köşeleri toprağın 40 cm altında, arada doğrusal; çizilen yüzün üstüne çıkıyor mu?
		var k := [Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0), Vector2(x0, z0)]
		var acik := false
		for s in 4:
			var A: Vector2 = k[s]
			var B: Vector2 = k[(s + 1) % 4]
			var m := maxi(1, ceili(A.distance_to(B) / 1.9))
			for q in m * 8:
				var t := float(q) / (m * 8)
				var j := floori(t * m)
				var pa := xf * Vector3(A.lerp(B, float(j) / m).x, 0, A.lerp(B, float(j) / m).y)
				var pb := xf * Vector3(A.lerp(B, float(j + 1) / m).x, 0, A.lerp(B, float(j + 1) / m).y)
				var pc := xf * Vector3(A.lerp(B, t).x, 0, A.lerp(B, t).y)
				var alt := lerpf(U.yuz(pa.x, pa.z), U.yuz(pb.x, pb.z), t * m - j) - 0.4
				if alt > U.yuz(pc.x, pc.z) and alt < kot:
					acik = true
		if acik:
			havada += 1
	set_.sort()
	print("DENET ev=%d nokta=%d suda=%d gomuk=%d havada=%d en_alcak_toprak=%.2f set_yuksekligi ortanca=%.2f en_cok=%.2f" % [V.EV.size(), kose, su, gomuk, havada, enk, set_[set_.size() / 2], set_[-1]])
	# ağaç, eşya: kök toprağın üstünde mi, konma düzüne uzaklık
	var yakin := INF
	var ad := ""
	var ters := 0
	var ornek := 0
	for c: Node in dunya.find_children("*", "MultiMeshInstance3D", true, false):
		if not String(c.get_path()).contains("Ozel_"):
			continue
		var mi := c as MultiMeshInstance3D
		for q in mi.multimesh.instance_count:
			var xf := mi.multimesh.get_instance_transform(q)
			ornek += 1
			if xf.basis.determinant() <= 0.0:
				ters += 1
			if String(mi.name).begins_with("Agac") or String(mi.name).begins_with("Bag") or String(mi.name).begins_with("Ot_"):
				var d := Vector2(xf.origin.x, xf.origin.z).distance_to(F)
				if d < yakin:
					yakin = d
					ad = mi.name
	for q: Array in V.ESYA:
		var ab: AABB = S3.k().ag(q[0], 0).get_aabb()
		var r := Vector2(ab.size.x, ab.size.z).length() * 0.5 * float(q[4])
		var d := Vector2(q[1], q[2]).distance_to(F) - r
		if d < yakin:
			yakin = d
			ad = q[0]
	for e: Array in V.EV:
		var g: Array = V.GOVDE[e[0]]
		var q := U._yer(e[1], e[2], e[3]).affine_inverse() * Vector3(F.x, 0, F.y)
		var d := Vector2(maxf(maxf(float(g[0]) - 0.35 - q.x, q.x - float(g[1]) - 0.35), 0.0), maxf(maxf(float(g[2]) - 0.3 - q.z, q.z - float(g[3]) - 1.4), 0.0)).length()
		if d < yakin:
			yakin = d
			ad = e[0]
	print("DENET ornek=%d ters_determinant=%d form12'ye en yakin=%.2f m (%s)" % [ornek, ters, yakin, ad])
	var kati := {}
	for c: Node in dunya.find_children("*", "CollisionShape3D", true, false):
		var y := "bizim" if String(c.get_path()).contains("Ozel_") else "eski"
		kati[y] = int(kati.get(y, 0)) + 1
	print("DENET carpisma sekli=%s" % kati)
	for c: Node in dunya.find_children("Uskudar_kati", "StaticBody3D", true, false):
		var en := INF
		for s: CollisionShape3D in c.get_children():
			var q := s.global_transform.affine_inverse() * Vector3(F.x, IstGeo.h(F.x, F.y) + 1.0, F.y)
			var b := (s.shape as BoxShape3D).size * 0.5
			en = minf(en, Vector2(maxf(absf(q.x) - b.x, 0), maxf(absf(q.z) - b.z, 0)).length())
		print("DENET kati kutu=%d form12'ye en yakin=%.2f m" % [c.get_child_count(), en])
	var k := dunya.find_child("KizKulesi", true, false)
	if k != null:
		var gz := 0
		var n := 0
		for g: Node in k.find_children("*", "VisualInstance3D", true, false):
			n += 1
			gz += 1 if (g as VisualInstance3D).layers == 0 else 0
		print("DENET eski KizKulesi cizim=%d layers0=%d carpisma=%d" % [n, gz, k.find_children("*", "CollisionShape3D", true, false).size()])
	print("DENET gizlenen_eski_ornek=%s zemin_hucre=%s set_ucgen=%s" % [U.sayim.get("gizlenen"), U.sayim.get("zemin_hucre"), U.sayim.get("set_ucgen")])
