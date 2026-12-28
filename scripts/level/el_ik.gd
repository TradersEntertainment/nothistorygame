extends RefCounted
## MODELİN ELİNİ KESİN YERİNE GÖTÜRÜR (iki kemik + bilek + parmaklar). Bebeğin açılarından aktarılan kol eşyaya "yaklaşık" varıyordu:
## daktilocunun elleri tuşun üstünde havada, halayda bilek bileğe geçiyordu. Derinin (g_deri.gd) son yazımından SONRA, çizimden
## hemen önce (RenderingServer.frame_pre_draw sırasının sonunda) çağrılır; süreç adımında okunan kemik ham kliptir.
## class_name YOK: preload ile.

## Kişinin kol zinciri: yan "l"/"r" → sözlük (önbellek z["el_ik"]); model yoksa boş
static func kol(gd: Node, yan: String) -> Dictionary:
	if gd == null or gd.get("skel") == null or gd.get("_zincir") == null:
		return {}
	var skel: Skeleton3D = gd.skel
	for z: Dictionary in gd._zincir:
		if z["tur"] != "kol" or z["yan"] != yan:
			continue
		if not z.has("el_ik"):
			var on := skel.get_bone_name(z["kem"][0]).substr(0, 2)
			var p := {}
			for ad: String in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
				var l: Array = []
				for i in skel.get_bone_count():
					if skel.get_bone_name(i).begins_with(on + ad):
						l.append(i)
				l.sort_custom(func(a: int, b: int) -> bool: return _derin(skel, a) < _derin(skel, b))
				if not l.is_empty():
					p[ad] = l
			z["el_ik"] = {"gd": gd, "skel": skel, "kem": z["kem"], "yon": z["el_yon"], "p": p, "q0": {}}
			for ad: String in p:
				for i: int in p[ad]:
					z["el_ik"]["q0"][i] = skel.get_bone_rest(i).basis.get_rotation_quaternion()
		return z["el_ik"]
	return {}


static func _derin(s: Skeleton3D, i: int) -> int:
	var n := 0
	while i >= 0:
		i = s.get_bone_parent(i)
		n += 1
	return n


static func omuz(k: Dictionary) -> Vector3:
	var s: Skeleton3D = k["skel"]
	return s.global_transform * s.get_bone_global_pose(k["kem"][0]).origin


## Kişinin GERÇEK sağ/sol kolu: "sag" ya da "sol" → kol() harfi. Bebeğin "r" kolu +x yanındadır, yani kişinin SOL kolu
## (GDERI_AYNA açılınca sağ olur): "r" yazıp sağ el sanınca kollar göğsün önünde çaprazlanıyordu. "l"/"r" verilirse aynen döner.
static func taraf(kisi: Node3D, yan: String) -> String:
	if yan.length() == 1:
		return yan
	var k := kol(kisi.get_node_or_null("GDeri"), "r")
	var r_sol := k.is_empty() or (omuz(k) - kisi.global_position).dot(kisi.global_transform.basis.x) > 0.0
	return "r" if r_sol == (yan == "sol") else "l"


## Kemiği, iskelet uzayında verilen dönüşle (yerinde) çevirir
static func _don(s: Skeleton3D, i: int, q: Quaternion) -> void:
	var g := s.get_bone_global_pose(i)
	var ust := s.get_bone_parent(i)
	var u := Basis.IDENTITY if ust < 0 else s.get_bone_global_pose(ust).basis.orthonormalized()
	s.set_bone_pose_rotation(i, (u.inverse() * Basis(q) * g.basis.orthonormalized()).get_rotation_quaternion())


## bilek: hedef (dünya); kutup: dirseğin baktığı yön; parmak: elin doğrultusu; capraz: serçeden işarete giden yön (dünya).
## w: 0…1 karışım (0: derinin kendi pozu)
static func uygula(k: Dictionary, bilek: Vector3, kutup: Vector3, parmak: Vector3, capraz: Vector3, w := 1.0) -> void:
	var s: Skeleton3D = k["skel"]
	var sr = k["gd"].get("_sr") if k.has("gd") and is_instance_valid(k["gd"]) else null
	if sr != null:
		sr.ik_kare = Engine.get_process_frames()      # eli hesaptan sonra yazılan kişi her karede hesaplanır (kisi_sirasi.gd)
	var ters := s.global_transform.affine_inverse()
	var tb := ters.basis.orthonormalized()
	var kem: Array = k["kem"]
	var a := s.get_bone_global_pose(kem[0]).origin
	var b := s.get_bone_global_pose(kem[1]).origin
	var c := s.get_bone_global_pose(kem[2]).origin
	var h := c.lerp(ters * bilek, w)
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var d := clampf(a.distance_to(h), absf(l1 - l2) * 1.05 + 0.001, (l1 + l2) * 0.995)
	var u := (h - a).normalized()
	h = a + u * d
	var dog := (b - a).normalized()          # w küçükken dirsek kendi yerinden ayrılmasın
	var kt := dog.lerp((tb * kutup).normalized(), w)
	kt = kt - u * kt.dot(u)
	if kt.length_squared() < 1e-8:
		return
	kt = kt.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var e := a + u * x + kt * sqrt(maxf(0.0, l1 * l1 - x * x))
	_don(s, kem[0], Quaternion((b - a).normalized(), (e - a).normalized()))
	b = s.get_bone_global_pose(kem[1]).origin
	c = s.get_bone_global_pose(kem[2]).origin
	_don(s, kem[1], Quaternion((c - b).normalized(), (h - b).normalized()))
	# Bilek: parmak doğrultusu ve el ayasının dönüşü; burulmanın yarısı ön kola (bilek bez gibi burulmasın)
	var p: Dictionary = k["p"]
	if not p.has("Index") or not p.has("Pinky"):
		return
	for tur in 2:
		var g := s.get_bone_global_pose(kem[2])
		var f0 := (g.basis.orthonormalized() * (k["yon"] as Vector3)).normalized()
		var c0 := s.get_bone_global_pose(p["Index"][0]).origin - s.get_bone_global_pose(p["Pinky"][0]).origin
		var f1 := (tb * parmak).normalized()
		var c1 := tb * capraz
		c0 = (c0 - f0 * c0.dot(f0)).normalized()
		c1 = (c1 - f1 * c1.dot(f1)).normalized()
		var hq := Basis(f1, c1, f1.cross(c1)) * Basis(f0, c0, f0.cross(c0)).inverse()
		var q := Quaternion.IDENTITY.slerp(hq.get_rotation_quaternion(), w)
		if tur == 0:
			var ek := (g.origin - s.get_bone_global_pose(kem[1]).origin).normalized()
			var ac := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ek), q.w)
			_don(s, kem[1], Quaternion(ek, wrapf(ac, -PI, PI) * 0.55))
		else:
			_don(s, kem[2], q)


## Parmağı dinlenme pozundan büker (rad; eklem başına), avuca doğru. aya: avucun baktığı yön (dünya)
static func buk(k: Dictionary, ad: String, aci: Array, aya: Vector3, w := 1.0) -> void:
	var s: Skeleton3D = k["skel"]
	var l: Array = (k["p"] as Dictionary).get(ad, [])
	if l.size() < 2:
		return
	for j in l.size():
		var i: int = l[j]
		var q0: Quaternion = k["q0"][i]
		s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(q0, w))
	var n := (s.global_transform.basis.inverse() * aya).normalized()
	for j in mini(l.size() - 1, aci.size()):
		var a := s.get_bone_global_pose(l[j]).origin
		var f := (s.get_bone_global_pose(l[j + 1]).origin - a).normalized()
		var ek := f.cross(n - f * n.dot(f)).normalized()
		n = n.rotated(ek, float(aci[j]) * w)          # sonraki eklem bükülmüş parmağın kendi ayasına döner
		_don(s, l[j], Quaternion(ek, float(aci[j]) * w))


static func bitir(k: Dictionary) -> void:
	(k["skel"] as Skeleton3D).notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


## Parmak ucunun dünya yeri (uç kemiği yoksa son boğumun devamı)
static func uc(k: Dictionary, ad: String) -> Vector3:
	var s: Skeleton3D = k["skel"]
	var l: Array = (k["p"] as Dictionary).get(ad, [])
	if l.size() < 2:
		return Vector3.INF
	var a := s.get_bone_global_pose(l[-2]).origin
	var b := s.get_bone_global_pose(l[-1]).origin
	return s.global_transform * (b + (b - a) * (0.8 if l.size() < 4 else 0.0))
