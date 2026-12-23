p='/root/is/p/jest/scripts/npc/g_deri.gd'; s=open(p).read()
a='''		_alet_s[bu] = _alet_ara(tn, T, kollar, skel_inv, olc, wb)
'''
assert s.count(a)==1
s=s.replace(a,'''		var us := Time.get_ticks_usec()
'''+a+'''		us = Time.get_ticks_usec() - us
		var dd: Array = _alet_s[bu]
		var ss := ""
		var gx9 := kisi.global_transform.affine_inverse() * skel.global_transform
		var y9 := _alet_yeri(tn, T, wb, dd[0], dd[1])
		for z: Dictionary in kollar:
			var h: Array = _alet_eli(tn, y9[0], z, z["kv_b"], skel_inv, olc, dd[2 if z["yan"] == "l" else 3], y9[1])
			ss += " | %s P=%s W=%s D=%s uz=%.2f gir=%.3f" % [z["yan"], (gx9 * (h[0] as Vector3)).snapped(Vector3.ONE * 0.01), (gx9 * (h[5] as Vector3)).snapped(Vector3.ONE * 0.01), (gx9 * (h[6] as Vector3)).snapped(Vector3.ONE * 0.01), ((h[5] as Vector3) - (z["s"] as Vector3)).length() / (float(z["a"]) + float(z["b"])), _alet_giris(z, h, _govde_yuz(olc), olc)]
		print("ALETD ", bu.replace("(", "").substr(0, 60), bu.right(2), " us=", us, " d=", dd, " gk=", _gk.x, " el=", y9[1], ss)
''')
open(p,'w').write(s)
