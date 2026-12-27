extends RefCounted
## KAŞ VURGUSU, DİNLEYEN YÜZÜ, KIRPMA — bölümün içinde sayım: bash C:/oyun/arac/kapak.sh <bolum> --bekle=6 --adet=0 --kod=C:/oyun/ot/tests/_cevre/yuz_vurgu_sina.gd --kodbekle=<sn + 10> --sn=80
## Günlükte VURGU …: vurgu sayısı ve kaşın en yüksek payı, satır başına dinleyen tepkisi ve gecikmesi, kişi başına kırpma aralığı

static func kos(ch, _pl):
	var tree: SceneTree = ch.get_tree()
	var sn := 80.0
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--sn="):
			sn = float(s.substr(5))
	var y := {}            # kimlik → Yuz
	var on := {}           # kimlik → {vur, kapali}
	var vurgu := 0
	var kas: Array[float] = []
	var bos: Array[float] = []
	var firsat := 0
	var tepki := 0
	var gec: Array[float] = []
	var kirpma := {}
	var bakis_sn := {}
	var tara := 0.0
	var t := 0.0
	while t < sn and is_instance_valid(ch):
		var dt: float = ch.get_process_delta_time()
		t += dt
		tara -= dt
		if tara <= 0.0:
			tara = 1.0
			for g in tree.root.find_children("GDeri", "", true, false):
				if g.get("_yuz") != null:
					y[g._yuz.get_instance_id()] = g._yuz
		for id in y.keys():
			var u = y[id]
			if u == null or not is_instance_valid(u.kisi) or not u._kapi:
				continue
			var o: Dictionary = on.get_or_add(id, {"v": false, "k": false, "s": "", "e": 0.0, "g": false})
			var v: bool = u._vur > 0.99
			if v and not o["v"]:
				vurgu += 1
			if v:
				kas.append(maxf(float(u.w.get("kas_kalk", 0.0)), float(u.w.get("kas_cat", 0.0))))
			elif u._vur <= 0.0 and u.rig.vurgu > 0.0:
				bos.append(float(u.w.get("kas_kalk", 0.0)))
			o["v"] = v
			if str(u._satir) != str(o["s"]):
				o["s"] = str(u._satir)
				if o["s"] != "":
					firsat += 1
					if not (u._tepki as Dictionary).is_empty():
						tepki += 1
						gec.append(-float(u._tep_t))
			if u.kirp:
				bakis_sn[id] = float(bakis_sn.get(id, 0.0)) + dt
				var kp: bool = u.kirp.g > 0.6
				if kp and not o["k"]:
					kirpma[id] = int(kirpma.get(id, 0)) + 1
				o["k"] = kp
		await tree.process_frame
	kas.sort()
	bos.sort()
	gec.sort()
	var or_t := func(a: Array[float]) -> float: return a[a.size() / 2] if a.size() > 0 else -1.0
	print("VURGU vurgu=%d kas_vurguda=%.2f kas_arada=%.2f (orta deger)" % [vurgu, or_t.call(kas), or_t.call(bos)])
	print("VURGU dinleyen firsat=%d tepki=%d (%%%d) gecikme=%.2f..%.2f" % [firsat, tepki, 100 * tepki / maxi(firsat, 1), gec[0] if gec else -1.0, gec[-1] if gec else -1.0])
	var ts := 0.0
	var tk := 0
	for id in bakis_sn:
		ts += float(bakis_sn[id])
		tk += int(kirpma.get(id, 0))
	print("VURGU kirpma=%d kisi_sn=%.0f ortalama_ara=%.1f sn kisi=%d" % [tk, ts, ts / maxi(tk, 1), bakis_sn.size()])
	tree.quit()
