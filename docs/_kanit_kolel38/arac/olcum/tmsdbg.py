f='/root/is/p/kolel/scripts/npc/g_deri.gd'
s=open(f).read()
a='''	if uz - r > kol * TEMAS_ERIM:
'''
assert s.count(a)==1
s=s.replace(a,'''	if kisi.has_meta("geri_yuru") and Engine.get_process_frames() % 6 == 0:
		var os0 := {}
		for q: Dictionary in _zincir:
			if q["tur"] == "kol":
				os0[q["yan"]] = kisi.global_transform.affine_inverse() * (gx * (q["s"] as Vector3))
		print("TMSDBG %s uz=%.3f kol=%.3f P=%s omuz l=%s r=%s body=%s don=%.3f model=%s on=%s v=%.2f w2=%.2f anim=%s" % [z["yan"], uz, kol, str((kisi.global_transform.affine_inverse() * P).snappedf(0.01)), str((os0["l"] as Vector3).snappedf(0.01)), str((os0["r"] as Vector3).snappedf(0.01)), str(rig.body.rotation.snappedf(0.01)), _don_ofs, str((kisi.global_transform.affine_inverse() * gx).origin.snappedf(0.01)), str(_on_a), _don_v, _w2, _anim])
'''+a)
open(f,'w').write(s)
