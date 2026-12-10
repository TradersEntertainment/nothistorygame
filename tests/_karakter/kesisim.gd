extends RefCounted
## 0.99.144 tanı: elin derisi (iskeletle eğilmiş deri ağı) ile tutulan yaprağın kesişimi. Yandan yakın karede kâğıdın
## köşesi avucun/başparmak kökünün içinden geçiyordu (inceleme11: "kâğıdın köşesi ele giriyor, tırtıklı kesişim").
## Elin her üçgeninin yaprağın orta düzlemini kestiği parça, yaprağın dikdörtgeninin içinde kalan boyu (cm) toplanır;
## en çok kesen kemikler ve kesişimin yaprak üstündeki yeri (alt kenardan, ortadan; cm) basılır. 0 = kâğıt elin içinden
## geçmiyor (başparmak kenarın dışından dolanır).


## g: GDeri, m: yaprağın ağlarını taşıyan düğüm (Rig._held'in ilk çocuğu), yan: "r" / "l"
static func olc(g, m: Node3D, yan := "r") -> String:
	if g == null or m == null or not g.giyili():
		return "kesisim=-"
	var skel: Skeleton3D = g.skel
	var el := {}
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol" or z["yan"] != yan:
			continue
		var hb: int = z["kem"][2]
		el[hb] = true
		var y := skel.get_bone_name(hb).substr(0, 2)
		for i in skel.get_bone_count():
			var n := skel.get_bone_name(i)
			if n.begins_with(y) and (n.contains("Thumb") or n.contains("Index") or n.contains("Middle") \
					or n.contains("Ring") or n.contains("Pinky")):
				el[i] = true
	if el.is_empty():
		return "kesisim=-"
	var k: AABB = g._yaprak(m)
	if k.size == Vector3.ZERO:
		return "kesisim=-"
	var ni := k.get_shortest_axis_index()
	var li := k.get_longest_axis_index()
	var mi := 3 - ni - li
	var cz := k.get_center()[ni]
	var sc := m.global_basis.get_scale()
	var inv := m.global_transform.affine_inverse() * skel.global_transform
	var toplam := 0.0
	var yuz := 0.0
	var v_top := 0.0
	var u_top := 0.0
	var kemik := {}
	# Yaprağın dikdörtgeni içindeki köşelerin orta düzleme uzaklığı (m): başparmak ve öbür parmaklar ayrı
	var bas_d: Array[float] = []
	var dig_d: Array[float] = []
	var isa_d: Array[float] = []
	var grup := {}
	for mi_n in (g.model as Node3D).find_children("*", "MeshInstance3D", true, false):
		var mn := mi_n as MeshInstance3D
		if mn.skin == null or mn.mesh == null:
			continue
		var skin := mn.skin
		var bind_bone := PackedInt32Array()
		var bind_xf: Array[Transform3D] = []
		for j in skin.get_bind_count():
			var bb := skin.get_bind_bone(j)
			if bb < 0:
				bb = skel.find_bone(skin.get_bind_name(j))
			bind_bone.append(bb)
			bind_xf.append(skel.get_bone_global_pose(bb) * skin.get_bind_pose(j) if bb >= 0 else Transform3D())
		for s in mn.mesh.get_surface_count():
			var ar := mn.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bs = ar[Mesh.ARRAY_BONES]
			var ws = ar[Mesh.ARRAY_WEIGHTS]
			var ix = ar[Mesh.ARRAY_INDEX]
			if bs == null or ws == null or vs.is_empty():
				continue
			var nb: int = (bs as PackedInt32Array).size() / vs.size()
			# Elin köşeleri: el kemiklerine ağırlığı 0,05'ten çok
			var yerel := {}
			var bas_kem := {}
			for v in vs.size():
				var ew := 0.0
				var bw := 0.0
				var bk := -1
				for t in nb:
					var w: float = ws[v * nb + t]
					var bi: int = bs[v * nb + t]
					var kb: int = bind_bone[bi] if bi < bind_bone.size() else -1
					if kb >= 0 and el.has(kb):
						ew += w
					if w > bw:
						bw = w
						bk = kb
				if ew < 0.05:
					continue
				var p := Vector3.ZERO
				for t in nb:
					var w: float = ws[v * nb + t]
					if w <= 0.0:
						continue
					var bi: int = bs[v * nb + t]
					p += (bind_xf[bi] * vs[v]) * w
				yerel[v] = inv * p
				bas_kem[v] = bk
				var lp: Vector3 = yerel[v]
				if lp[li] > k.position[li] and lp[li] < k.end[li] and lp[mi] > k.position[mi] and lp[mi] < k.end[mi]:
					var dd := (lp[ni] - cz) * sc[ni]
					var grp := "Hand"
					if bk >= 0:
						for gn in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
							if skel.get_bone_name(bk).contains(gn):
								grp = gn
					var mm: Vector2 = grup.get(grp, Vector2(INF, -INF))
					grup[grp] = Vector2(minf(mm.x, dd), maxf(mm.y, dd))
					if bk >= 0 and skel.get_bone_name(bk).contains("Thumb"):
						bas_d.append(dd)
					elif bk >= 0 and skel.get_bone_name(bk).contains("Index"):
						isa_d.append(dd)
					else:
						dig_d.append(dd)
			var tri: PackedInt32Array = ix if ix != null else PackedInt32Array(range(vs.size()))
			for t in range(0, tri.size() - 2, 3):
				var a: int = tri[t]
				var b: int = tri[t + 1]
				var c: int = tri[t + 2]
				if not (yerel.has(a) and yerel.has(b) and yerel.has(c)):
					continue
				var P: Array = [yerel[a], yerel[b], yerel[c]]
				for pz in 3:
					var dz := cz + (pz - 1) * k.size[ni] * 0.5
					var kes: Array = []
					for e in 3:
						var p0: Vector3 = P[e]
						var p1: Vector3 = P[(e + 1) % 3]
						var d0 := p0[ni] - dz
						var d1 := p1[ni] - dz
						if (d0 < 0.0) != (d1 < 0.0):
							kes.append(p0.lerp(p1, d0 / (d0 - d1)))
					if kes.size() < 2:
						continue
					var q0: Vector3 = kes[0]
					var q1: Vector3 = kes[1]
					var ic := 0
					var su := 0.0
					var sv := 0.0
					for i in 9:
						var q := q0.lerp(q1, (i + 0.5) / 9.0)
						if q[li] > k.position[li] and q[li] < k.end[li] and q[mi] > k.position[mi] and q[mi] < k.end[mi]:
							ic += 1
							sv += (q[li] - k.position[li]) * sc[li]
							su += (q[mi] - k.get_center()[mi]) * sc[mi]
					if ic == 0:
						continue
					var boy := ((q1 - q0) * sc).length() * ic / 9.0
					if pz != 1:
						yuz += boy
						continue
					toplam += boy
					v_top += sv / ic * boy
					u_top += su / ic * boy
					var ad := skel.get_bone_name(int(bas_kem[a])) if int(bas_kem[a]) >= 0 else "?"
					kemik[ad] = float(kemik.get(ad, 0.0)) + boy
	# Geçiş: başparmak kendi yanından (köşelerinin ortancası) orta düzlemin öbür yanına en çok ne kadar geçiyor; öbür
	# parmaklar başparmağın yanına ne kadar geçiyor (mm)
	var gecis := ""
	if not bas_d.is_empty():
		var sd := bas_d.duplicate()
		sd.sort()
		var ts := signf(float(sd[sd.size() / 2]) + 1e-6)
		var bg := 0.0
		for d: float in bas_d:
			bg = maxf(bg, -ts * d)
		var dg := 0.0
		for d: float in dig_d:
			dg = maxf(dg, ts * d)
		# İşaret: başparmağın yanına geçişi (artı) ya da arka yüzden açıklığı (eksi, en yakın köşe)
		var ig := -1.0
		for d: float in isa_d:
			ig = maxf(ig, ts * d)
		gecis = " bas_gecis=%.1fmm isaret_gecis=%.1fmm diger_gecis=%.1fmm" % [bg * 1000.0, ig * 1000.0, dg * 1000.0]
		# Kümeler: kartın dikdörtgeni içindeki köşelerin başparmak yanına işaretli uzaklığı [en az, en çok] (mm)
		for gn in grup:
			var mm: Vector2 = grup[gn]
			gecis += " %s[%.0f,%.0f]" % [gn, mm.x * ts * 1000.0 if ts > 0 else -mm.y * 1000.0, mm.y * ts * 1000.0 if ts > 0 else -mm.x * 1000.0]
	if toplam <= 0.0:
		return "kesisim=0.0cm yuz=%.1fcm%s" % [yuz * 100.0, gecis]
	var ks := kemik.keys()
	ks.sort_custom(func(x, y): return float(kemik[x]) > float(kemik[y]))
	var en := ""
	for i in mini(3, ks.size()):
		en += "%s:%.1f " % [ks[i], float(kemik[ks[i]]) * 100.0]
	return "kesisim=%.1fcm yuz=%.1fcm alt=%.1fcm orta=%.1fcm [%s]%s" % [toplam * 100.0, yuz * 100.0, v_top / toplam * 100.0, u_top / toplam * 100.0, en.strip_edges(), gecis]
