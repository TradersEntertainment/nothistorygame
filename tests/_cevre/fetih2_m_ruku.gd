extends RefCounted
# Rükû: ortak parça; avuç ile diz arası ölçülür, çizim için dökülür
func k(o, _p) -> void:
	var DK = load("C:/oyun/log/ekip/fetih2/dok2.gd")
	var R = load("res://scripts/npc/dize_egil.gd")
	var tree: SceneTree = o.get_tree()
	var l: Array = []
	var s := Person.new(PortraitLooks.LOOKS["SPK_FATIH"])
	s.set_meta("spk", "SPK_FATIH")
	var im := Person.new({"coat": Color("ece6d6"), "robe": Color("3a5a4a"), "hat": "turban", "beard": true})
	im.set_meta("gderi_tip", "osm_ulema")
	var v := Person.new({"coat": Color("4a3a6a"), "robe": Color("5a4a7a"), "hat": "vizier", "beard": true})
	v.set_meta("gderi_tip", "osm_vezir")
	var d := Person.new({"coat": Color("6a5a48"), "robe": Color("6a5a48"), "hat": "turban", "beard": true})
	d.set_meta("spk", "SPK_DERVISH")
	var az := Person.new({"coat": Color("8a3a2e"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true})
	az.set_meta("spk", "SPK_AZAP")
	var c := Person.new({"coat": Color("7a6a50"), "pants": Color("4a4038"), "hat": "turban", "beard": true, "n": 3})
	c.set_meta("gderi_tip", "osm_esnaf")
	l = [s, im, v, d, az, c]
	for i in l.size():
		l[i].set_meta("no_talk", true)
		o.add_child(l[i])
		l[i].position = Vector3(-4.0 + i * 1.1, 0, 0)
	for i in 8:
		await tree.process_frame
	for p in l:
		p.set_activity("sit_ground")
	await tree.create_timer(2.0).timeout
	R.kiyam(l)
	await tree.create_timer(2.4).timeout
	var kam := [[[1.6, 1.5, 3.2], [-1.4, 0.75, 0.0], 48], [[3.4, 1.0, 0.3], [-1.4, 0.7, 0.1], 40]]
	await tree.process_frame
	await tree.process_frame
	DK.dok(o, "D:/oyun_gecici/f2bak/kiyam.bin", kam)
	R.saf(l, {"tut": 60.0, "pay": 0.0})
	await tree.create_timer(1.6).timeout
	await tree.process_frame
	await tree.process_frame
	DK.dok(o, "D:/oyun_gecici/f2bak/ruku_kaba.bin", kam)
	for p in l:
		var ga = p.get_node_or_null("GDeri")
		if ga:
			print("M kaba %s avuc=%s %s" % [ga.ad, p.to_local(ga.avuc("l")[1]).snapped(Vector3.ONE * 0.01), p.to_local(ga.avuc("r")[1]).snapped(Vector3.ONE * 0.01)])
	var t0 := Time.get_ticks_usec()
	for p in l:      # eller bu karede bizden sonra yazılıyor: ölçümden önce çağır
		for c2 in p.get_children():
			if c2.get_script() == R:
				c2._eller()
	print("M sure %.2f ms, kisi=%d" % [(Time.get_ticks_usec() - t0) / 1000.0, l.size()])
	for p in l:
		var gd = p.get_node_or_null("GDeri")
		if gd == null or gd.skel == null:
			continue
		var y := ""
		for z in gd._zincir:
			if z["tur"] == "bacak":
				y += " diz_%s=%s" % [z["yan"], p.to_local(gd.skel.global_transform * gd.skel.get_bone_global_pose(z["kem"][1]).origin).snapped(Vector3.ONE * 0.01)]
			else:
				var av: Array = gd.avuc(z["yan"])
				y += " avuc_%s=%s" % [z["yan"], p.to_local(av[1]).snapped(Vector3.ONE * 0.01)]
		print("M %s egim=%.2f%s" % [gd.ad, p.rig.bel_egim, y])
	DK.dok(o, "D:/oyun_gecici/f2bak/ruku.bin", kam)
	print("M BITTI")
	tree.quit()
