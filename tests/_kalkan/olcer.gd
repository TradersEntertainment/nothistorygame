extends RefCounted
## ÇİZİLEN AĞDAN kalkan ölçüsü: skin uygulanmış kol (üst kol, ön kol, yen, el) üçgenleri kalkanın levha uzayında 1 cm'lik
## ızgaraya dökülür. Ön yüzün önünde (> 2 mm) ve dış hattın içinde kalan hücreler: "on" (cm2, en derin cm). Arka yüzü geçip
## levhanın içinde/önünde kalan: "gom". Kol ve kalkanın gövdeye (radyal yükseklik haritası) girmesi: "kg", "sg".
const HU := 0.01
static var _kal := {}      # kalkan ağı -> {on: {hücre: z}, arka: {hücre: z}, duz}
static var _mod := {}      # model adı -> [kol köşeleri/üçgenleri, gövde köşeleri]


static func kalkan_dugumu(rig: Rig) -> Node3D:
	var n: Node3D = rig.arm_shield if is_instance_valid(rig.arm_shield) else rig.shield_node
	if n == null or not is_instance_valid(n):
		return null
	if n.has_meta("esya_kok") and is_instance_valid(n.get_meta("esya_kok")):
		n = n.get_meta("esya_kok")
	return n


static func _kalkan(n: Node3D) -> Dictionary:
	if not n.has_meta("gderi_silah"):
		return {}
	var m: Node3D = (n.get_meta("gderi_silah") as Array)[0]
	var inv := n.global_transform.affine_inverse()
	var uc := PackedVector3Array()
	var an := ""
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if String(mi.name).begins_with("KalkanKayis"):
			continue
		an += str(mi.mesh.get_rid().get_id())
		var xf := inv * mi.global_transform
		for v in mi.mesh.get_faces():
			uc.append(xf * v)
	if n.has_meta("olcer_k") and n.get_meta("olcer_k")["an"] == an:
		return n.get_meta("olcer_k")
	var nt := Vector3.ZERO
	for t in uc.size() / 3:
		var cr := (uc[t * 3 + 1] - uc[t * 3]).cross(uc[t * 3 + 2] - uc[t * 3])
		nt += cr * signf(cr.z) if absf(cr.z) > 1e-9 else Vector3.ZERO
	var duz := Basis(Quaternion(nt.normalized(), Vector3.BACK))
	# Tutamak ve kendi kemeri arka yüz sayılmaz (yumruk onu kavrar): levhanın arkasındaki parçalar "arka"ya girmez
	var osm: bool = String(m.scene_file_path).contains("kalkan_osm")
	var don := duz if not osm else Basis(Vector3.BACK, -PI * 0.5) * duz
	var on := {}
	var ar := {}
	var bos := {}
	for t in uc.size() / 3:
		var tut := false
		for q in 3:
			var v: Vector3 = don * uc[t * 3 + q]
			tut = tut or (v.z < -0.033 and absf(v.x + (0.0155 if osm else 0.0245)) < 0.042 and absf(v.y) < 0.2 and v.length() < 0.24) \
				or (osm and v.z < -0.05 and v.x > 0.04 and v.x < 0.118 and absf(v.y) < 0.24)
		_dok(duz * uc[t * 3], duz * uc[t * 3 + 1], duz * uc[t * 3 + 2], on, bos if tut else ar)
	var o := {"on": on, "arka": ar, "duz": duz, "an": an}
	n.set_meta("olcer_k", o)
	return o


static func _dok(a: Vector3, b: Vector3, c: Vector3, en_ust: Dictionary, en_alt) -> void:
	var m := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / (HU * 0.7)), 1, 24)
	for i in m + 1:
		for j in m + 1 - i:
			var p := a + (b - a) * (float(i) / m) + (c - a) * (float(j) / m)
			var k := Vector2i(floori(p.x / HU), floori(p.y / HU))
			if p.z > float(en_ust.get(k, -INF)):
				en_ust[k] = p.z
			if en_alt != null and p.z < float(en_alt.get(k, INF)):
				en_alt[k] = p.z


## Modelin kol (kalkan kolu) ve gövde köşeleri: [mi, yüzey, köşe dizileri...]
static func _model(g) -> Array:
	var skel: Skeleton3D = g.skel
	var on := ""
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol" and z["yan"] == "l":
			on = skel.get_bone_name(z["kem"][0]).substr(0, 2)
	var ky := "%s|%s" % [g.ad, on]
	if _mod.has(ky):
		return _mod[ky]
	var out: Array = []
	for c in (g.model as Node3D).find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skin := mi.skin
		var bb := PackedInt32Array()
		var tk := PackedInt32Array()      # bağ: 1 kol (dirsekten ele), 2 üst kol, 3 gövde/bacak/baş, 0 öbür kol
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(skin.get_bind_name(b))
			bb.append(bi)
			var nm := skel.get_bone_name(maxi(bi, 0))
			var s := 3
			var kol := nm.contains("arm") or nm.contains("Hand") or nm.contains("Thumb") or nm.contains("Index") or nm.contains("Middle") or nm.contains("Ring") or nm.contains("Pinky") or nm.contains("Yen")
			if kol:
				s = 0 if not nm.begins_with(on) else (2 if nm.contains("Upperarm") else 1)
			tk.append(s)
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var bpv := bo.size() / maxi(v.size(), 1)
			var snf := PackedInt32Array()
			snf.resize(v.size())
			for k in v.size():
				var t := [0.0, 0.0, 0.0, 0.0]
				for j in bpv:
					t[tk[bo[k * bpv + j]]] += we[k * bpv + j]
				var e := 0
				for q in 4:
					if t[q] > t[e]:
						e = q
				snf[k] = e
			var ak := PackedInt32Array()      # kol üçgenleri (sınıf 1, 2)
			var gk := PackedInt32Array()      # gövde üçgenleri
			for t in ix.size() / 3:
				var a := ix[t * 3]; var b := ix[t * 3 + 1]; var d := ix[t * 3 + 2]
				var s0 := snf[a]
				if s0 in [1, 2] and snf[b] in [1, 2] and snf[d] in [1, 2]:
					ak.append(a); ak.append(b); ak.append(d)
				elif s0 == 3 and snf[b] == 3 and snf[d] == 3:
					gk.append(a); gk.append(b); gk.append(d)
			out.append({"mi": String((g.model as Node3D).get_path_to(mi)), "v": v, "bo": bo, "we": we, "bpv": bpv, "bb": bb, "snf": snf, "ak": ak, "gk": gk})
	_mod[ky] = out
	return out


static func olc(g, n: Node3D, govde := true) -> Dictionary:
	var o := {"on": 0.0, "on_d": 0.0, "gom": 0.0, "gom_d": 0.0, "kg": 0.0, "kg_d": 0.0, "sg": 0.0, "sg_d": 0.0, "bosluk": INF}
	var K := _kalkan(n) if n != null else {}
	var skel: Skeleton3D = g.skel
	var gx := skel.global_transform
	var kr := (g.kisi as Node3D).global_transform.affine_inverse()
	var L := Transform3D()
	var sc := 1.0
	if not K.is_empty():
		L = Transform3D(K["duz"] as Basis, Vector3.ZERO) * n.global_transform.affine_inverse()
		sc = absf(n.global_basis.get_scale().x)
	var gov := {}                    # (yükseklik, açı) -> en dış yarıçap
	var kolp := PackedVector3Array()  # kişi uzayında kol köşeleri (dirsekten ele)
	var kh := {}                     # levha hücresi -> kolun en öndeki z'si
	for d: Dictionary in _model(g):
		var mi := (g.model as Node3D).get_node(NodePath(d["mi"])) as MeshInstance3D
		var bx: Array[Transform3D] = []
		var bb: PackedInt32Array = d["bb"]
		for b in bb.size():
			bx.append(gx * skel.get_bone_global_pose(maxi(bb[b], 0)) * mi.skin.get_bind_pose(b))
		var v: PackedVector3Array = d["v"]
		var bo: PackedInt32Array = d["bo"]
		var we: PackedFloat32Array = d["we"]
		var bpv: int = d["bpv"]
		var snf: PackedInt32Array = d["snf"]
		var w := PackedVector3Array()
		w.resize(v.size())
		for k in v.size():
			var s := snf[k]
			if s == 0 or (s == 3 and not govde):
				continue
			var p := Vector3.ZERO
			for j in bpv:
				var a := we[k * bpv + j]
				if a > 0.0:
					p += (bx[bo[k * bpv + j]] * v[k]) * a
			w[k] = p
			if s == 1:
				kolp.append(kr * p)
		if not K.is_empty():
			var ak: PackedInt32Array = d["ak"]
			for t in ak.size() / 3:
				_dok(L * w[ak[t * 3]], L * w[ak[t * 3 + 1]], L * w[ak[t * 3 + 2]], kh, null)
		if govde:
			var gk: PackedInt32Array = d["gk"]
			for t in gk.size() / 3:
				var a := kr * w[gk[t * 3]]
				var b := kr * w[gk[t * 3 + 1]]
				var c := kr * w[gk[t * 3 + 2]]
				var m := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.02), 1, 8)
				for i in m + 1:
					for j in m + 1 - i:
						var p := a + (b - a) * (float(i) / m) + (c - a) * (float(j) / m)
						var kk := Vector2i(floori(p.y / 0.02), floori(rad_to_deg(atan2(p.x, p.z)) / 6.0))
						var r := Vector2(p.x, p.z).length()
						if r > float(gov.get(kk, 0.0)):
							gov[kk] = r
	if not K.is_empty():
		var on: Dictionary = K["on"]
		var ar: Dictionary = K["arka"]
		var hc := HU * HU * sc * sc * 1e4
		for k in kh:
			if not on.has(k) or not ar.has(k):
				continue
			var z: float = kh[k]
			var f := (z - float(on[k])) * sc * 100.0
			var b := (z - float(ar[k])) * sc * 100.0
			o["bosluk"] = minf(o["bosluk"], -b)
			if f > 0.2:
				o["on"] += hc
				o["on_d"] = maxf(o["on_d"], f)
			if b > 0.2:
				o["gom"] += hc
				o["gom_d"] = maxf(o["gom_d"], b)
	if govde:
		var hg := {}
		for p in kolp:
			var kk := Vector2i(floori(p.y / 0.02), floori(rad_to_deg(atan2(p.x, p.z)) / 6.0))
			if gov.has(kk):
				var e := (float(gov[kk]) - Vector2(p.x, p.z).length()) * 100.0
				if e > 0.5:
					hg[kk] = true
					o["kg_d"] = maxf(o["kg_d"], e)
		o["kg"] = hg.size() * 0.02 * 0.17 * 0.105 * 1e4
		if not K.is_empty():
			var sgh := {}
			var kx := kr * n.global_transform * Transform3D((K["duz"] as Basis).inverse(), Vector3.ZERO)
			for k: Vector2i in (K["arka"] as Dictionary):
				var p := kx * Vector3((k.x + 0.5) * HU, (k.y + 0.5) * HU, float(K["arka"][k]))
				var kk := Vector2i(floori(p.y / 0.02), floori(rad_to_deg(atan2(p.x, p.z)) / 6.0))
				if gov.has(kk):
					var e := (float(gov[kk]) - Vector2(p.x, p.z).length()) * 100.0
					if e > 0.5:
						sgh[k] = true
						o["sg_d"] = maxf(o["sg_d"], e)
			o["sg"] = sgh.size() * HU * HU * sc * sc * 1e4
	return o
