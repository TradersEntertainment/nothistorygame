p='scripts/npc/g_deri.gd'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a[:60],s.count(a)); s=s.replace(a,b)
r('''	if _otur37:
		_og_gx = skel.global_transform if skel != null else Transform3D.IDENTITY
''','''	if _otur37:
		_og_gx = skel.global_transform if skel != null else Transform3D.IDENTITY
		if _oturesya:
			_og_esya_yaz()
''')
r('''	_og_a = [null, null]
	_og_diz = [Vector3.ZERO, Vector3.ZERO]
''','''	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			z.erase("og_rel")
			var ox: Array = z.get("og_x", [])
			if ox.size() == 2 and is_instance_valid(ox[0]):
				var eg: Transform3D = gx * skel.get_bone_global_pose(z["kem"][2])
				z["og_rel"] = [ox[0], Transform3D(eg.basis.orthonormalized(), eg.origin).affine_inverse() * (ox[1] as Transform3D)]
	_og_a = [null, null]
	_og_diz = [Vector3.ZERO, Vector3.ZERO]
''')
r('''	# Gövde ve kollar eski pozdan yenisine; öne eğim kalça yükselirken en çok
	var e := smoothstep(0.0, 1.0, u)
''','''	# Gövde ve kollar eski pozdan yenisine; öne eğim kalça yükselirken en çok
	var e := smoothstep(0.0, 1.0, u)
	var eller := _og_el_planla(gx) if _oturesya else []
''')
r('''		skel.set_bone_pose_rotation(kem[2], (r[1] as Quaternion).inverse() * (gqi * kq * q))
	_guncelle()
''','''		skel.set_bone_pose_rotation(kem[2], (r[1] as Quaternion).inverse() * (gqi * kq * q))
	_og_el_tasi(gx, eller, e)
	_guncelle()


## G38 (17e, Gürânî'nin değneği): oturup kalkma geçişi kolun kemiklerini eski pozdan yenisine karıştırıyor, elde tutulan eşya
## (bebeğin dirseğinin çocuğu) ve kavrama hedefi ise yeni pozdaki yerindeydi: el değnekten 7-20 cm ayrılıyor, 0,95 sn'de
## yetişiyordu (KAVRAMAAUDIT rod is=sit_ground). Geçişte eşyayı çizilen el taşır: eşyanın ele göre yeri geçişin başındakinden
## (son çizilen kare) yeni tutuştakine kayar, kavrama hedefi eşyayla gider. Eşya sonraki aktarımın başında bebeğin elindeki
## yerine döner (_kay_esya_geri). GDERI_OTURESYA0=1: eskisi
static var _oturesya := not OS.has_environment("GDERI_OTURESYA0")

## Elinde eşya olan kolların çizilen karedeki eşya yeri (geçiş başlarsa eşyanın ele göre yeri bundan)
func _og_esya_yaz() -> void:
	if _seyrek != 1:
		return
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var n := _og_esya(z)
		if n != null:
			z["og_x"] = [n, n.global_transform]
		elif z.has("og_x"):
			z.erase("og_x")


## Kolun bu karede kavradığı eşya (bebeğin o elinin çocuğu); yoksa null
func _og_esya(z: Dictionary) -> Node3D:
	if not z.get("ik_bu", false) or not z.has("kv_e"):
		return null
	var e: Array = z["kv_e"]
	if e.size() < 2 or not is_instance_valid(e[1]) or not (e[1] is Node3D):
		return null
	var n: Node3D = e[1]
	return n if is_instance_valid(z["piv"][1]) and (z["piv"][1] as Node3D).is_ancestor_of(n) and n.is_visible_in_tree() else null


## [kol, eşya, elin hedef pozu (dünya), eşyanın hedef yeri]: kemikler karışmadan önce
func _og_el_planla(gx: Transform3D) -> Array:
	var c := []
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var n := _og_esya(z)
		if n == null or (rig._held != null and n == rig._held):
			continue
		var t: Transform3D = gx * skel.get_bone_global_pose(z["kem"][2])
		c.append([z, n, Transform3D(t.basis.orthonormalized(), t.origin), n.global_transform])
	return c


func _og_el_tasi(gx: Transform3D, eller: Array, e: float) -> void:
	for c: Array in eller:
		var z: Dictionary = c[0]
		var n: Node3D = c[1]
		var t: Transform3D = gx * skel.get_bone_global_pose(z["kem"][2])
		var rel: Transform3D = (c[2] as Transform3D).affine_inverse() * (c[3] as Transform3D)
		var o: Array = z.get("og_rel", [])
		if o.size() == 2 and is_instance_valid(o[0]) and o[0] == n:
			rel = (o[1] as Transform3D).interpolate_with(rel, e)
		var x0 := n.transform
		n.global_transform = Transform3D(t.basis.orthonormalized(), t.origin) * rel
		if n.has_meta(KAY_ESYA_META):
			x0 = (n.get_meta(KAY_ESYA_META) as Array)[0]
		n.set_meta(KAY_ESYA_META, [x0, n.basis, n.get_parent()])
		if not n in _kalk_tasinan:
			_kalk_tasinan.append(n)
		_ciz(n)
		var Dw := n.global_transform * (c[3] as Transform3D).affine_inverse()
		if z.has("kv_P"):
			z["kv_P"] = Dw * (z["kv_P"] as Vector3)
		for k in ["kv_A", "kv_N"]:
			if z.has(k):
				z[k] = (Dw.basis * (z[k] as Vector3)).normalized()
		if z.has("hedef_w"):
			z["hedef_w"] = Dw * (z["hedef_w"] as Vector3)
''')
r('''## G38 (26, koşan''','''## G38 (26, koşan''',0) if False else None
open(p,'w').write(s)
