p="/home/user/hiz_a/scripts/npc/g_deri.gd"
s=open(p,encoding="utf-8").read()
a="	son_us = Time.get_ticks_usec() - t0\n	_son_top += son_us\n"
assert s.count(a)==1
s=s.replace(a,'''	if _izk != "":
		for g in _hepsi:
			if is_instance_valid(g) and is_instance_valid(g.kisi) and String(g.kisi.name).begins_with(_izk) and g._ga != null and g.ap != null:
				print("IZK f=%d k=%d g=%s an=%s pos=%.4f ss=%.4f v=%.4f yon=%.4f don=%.4f dv=%.4f fa=%.4f gt=%.3f gec=%.4f sey=%d kip=%d ry=%.4f k1=%s wa=%.2f w2=%.2f yt=%.2f rs=%.3f dyk=%.3f" % [Engine.get_process_frames(), g._son_kare, str(g._guncel), g._anim, g.ap.current_animation_position, g.ap.speed_scale, g._v34, g._yon34, g._don_ofs, g._don_v, g._f_adim, g._geri_t, float(g._ga.gecikme), g._seyrek, g._ga.kip, g.kisi.rotation.y, str(g._k1), g._wa, g._w2, g._yuru_t, g.rig.speed, g._don_yakin])
'''+a)
open(p,"w",encoding="utf-8").write(s)
