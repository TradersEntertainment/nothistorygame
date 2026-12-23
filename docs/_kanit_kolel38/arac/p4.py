p='scripts/npc/g_deri.gd'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a[:60],s.count(a)); s=s.replace(a,b)
r('''			rel = (o[1] as Transform3D).interpolate_with(rel, e)
''','''			rel = _og_rel_karis(z, o[1], rel, c[4], e)
''')
r('''		c.append([z, n, Transform3D(t.basis.orthonormalized(), t.origin), n.global_transform])
	return c
''','''		var el := Transform3D(t.basis.orthonormalized(), t.origin)
		var b: Dictionary = z.get("kv_b", {})
		var av := el.affine_inverse() * (gx * skel.get_bone_global_pose(b["avuc_i"]).origin) if b.has("avuc_i") else Vector3.ZERO
		c.append([z, n, el, n.global_transform, av])
	return c


## Eşyanın ele göre yeri a'dan b'ye (e: 0..1): el sapı bırakmaz. Kavranan nokta (avucun karşısında, sapın ekseninde) elde
## neredeyse sabittir; sap onun çevresinde döner ve boyunca kayar. Dönüşümü bütün olarak karıştırınca (interpolate_with) uzun
## sapın kökü yay çizmeden kayıyor, sap avuçtan 3-8 cm çıkıyordu
func _og_rel_karis(z: Dictionary, a: Transform3D, b: Transform3D, av: Vector3, e: float) -> Transform3D:
	var t: Dictionary = Kavrama.TABLO.get(str((z["kv_e"] as Array)[0]), {})
	var qa := a.affine_inverse() * av
	var qb := b.affine_inverse() * av
	if t.has("eksen") and str(t.get("tur", "")) not in ["kalkan", "duz"]:
		var ek: Vector3 = (t["eksen"] as Vector3).normalized()
		var o: Vector3 = t.get("o", Vector3.ZERO)
		qa = o + ek * (qa - o).dot(ek)
		qb = o + ek * (qb - o).dot(ek)
	var x := a.interpolate_with(b, e)
	x.origin = (a * qa).lerp(b * qb, e) - x.basis * qa.lerp(qb, e)
	return x
''')
open(p,'w').write(s)
