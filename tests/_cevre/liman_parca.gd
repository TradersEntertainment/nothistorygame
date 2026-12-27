extends Node3D
## Liman parçaları boş sahnede tek başına kurulur mu: brigantin, açılır zincir, duvar halkı, eldeki atışlık, açık görüş yeri, kürek yeri

func _ready() -> void:
	var kusur: Array[String] = []
	var g: Node3D = load("res://scripts/level/brigantin.gd").kur(self, Vector3(0, 0, 0), {"sancak": [Color("f4f1ea"), [], false], "ters_sarik": true})
	if (g.get("tayfa")["crew"] as Array).size() != 5 or (g.get("yelkenler") as Array).size() != 2:
		kusur.append("brigantin")
	var z: Node = load("res://scripts/level/acilir_zincir.gd").kur(self, Vector3(40, 0, 0), Vector3(40, 0, 40), {"adim": 6.0})
	z.call("ac")
	await get_tree().create_timer(1.8).timeout
	var y0: float = (z.get("govde") as Node3D).position.y
	z.call("kapat")
	await z.gerildi
	await get_tree().create_timer(3.0).timeout
	var y1: float = (z.get("govde") as Node3D).position.y
	if y0 > -3.0 or absf(y1) > 0.05 or (z.get("yerler") as Array).size() != 6:
		kusur.append("zincir %.2f %.2f %d" % [y0, y1, (z.get("yerler") as Array).size()])
	var duvar := Node3D.new()
	add_child(duvar)
	for q: Array in [[Vector3(30, 8, 3), Vector3(0, 4, -21.5)], [Vector3(30, 1.0, 0.5), Vector3(0, 8.5, -20.25)],
			[Vector3(3.2, 0.9, 0.5), Vector3(-1.4, 9.45, -20.25)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[0]
		m.mesh = b
		duvar.add_child(m)
		m.position = q[1]
	var h: Node3D = load("res://scripts/npc/duvar_halki.gd").kur(self, duvar, Vector3(12, 0, -10), Vector3(-12, 0, -10), {"ara": 4.0, "sancak": [Color("8a1a2a"), []]})
	var l: Array = h.get("kisiler")
	if l.size() != 7 or absf((l[0] as Node3D).global_position.y - 8.0) > 0.05 or absf((l[0] as Node3D).global_rotation.y) > 0.05:
		kusur.append("duvar halkı %d %s" % [l.size(), (l[0] as Node3D).global_transform if not l.is_empty() else "yok"])
	for p: Node3D in l:      # ortadaki yüksek dişin ardında kimse kalmaz: yanındaki boşluğa kayar
		if absf(p.global_position.x + 1.4) < 1.0:
			kusur.append("mazgal %s" % p.global_position)
	h.call("sevin")
	# Yüksek zeminde (a.y 30) aynı duvar bulunmaz; brigantinin çarpışması ve işleri tablodan gelir
	if not (load("res://scripts/npc/duvar_halki.gd").kur(self, duvar, Vector3(12, 30, -10), Vector3(-12, 30, -10)).get("kisiler") as Array).is_empty():
		kusur.append("en_alcak")
	# Sarılan yelkenin bezi güvertede dolaşan adamın başının üstünde kalır (bordadan içeride, güverteden 2,2 m)
	var BR: GDScript = load("res://scripts/level/brigantin.gd")
	BR.call("yelken_sar", g.get("yelkenler"))
	var guv: float = (BR.call("_guv", g) as Vector3).y
	for sr: Node3D in g.get("yelkenler"):
		var sm := sr.get_node("Sarili") as MeshInstance3D
		var dip := 99.0
		var dy := Vector3.ZERO
		for v in sm.mesh.get_faces():
			var w := g.to_local(sm.to_global(v))
			if absf(w.x) < 1.4 and absf(w.z) < 5.0 and w.y < dip:
				dip = w.y
				dy = w
		print("LIMANPARCA sarılı bez en alçak ", snappedf(dip - guv, 0.01), " m, ", dy.snapped(Vector3.ONE * 0.1), " seren ", sr.get_meta("seren"), " y ", snappedf(sr.position.y, 0.01))
		if dip - guv < 2.2:
			kusur.append("sarılı bez %.2f" % (dip - guv))
	# Bağlama halatı: küpeştenin (yan sınırın) üstünden geçer, tahtanın içinden değil
	for yan: float in [-1.0, 1.0]:
		var hp: Array = BR.halat_yolu(g, Vector3(1.62 * yan, 1.6, 0.9))
		var h1 := g.to_local(hp[1])
		var h2 := g.to_local(hp[2])
		# Kapak: üstü 1,67 m, en dışı 1,82 m, iç kenarı 1,60 m
		if hp.size() != 3 or minf(h1.y, h2.y) < 1.68 or absf(h2.x) < 1.82 or absf(h1.x) > 1.6 or signf(h2.x) != yan:
			kusur.append("halat yolu %s %s" % [h1, h2])
	# Dövme demir kanca: kapalı, elle tutulur boyda
	var kd: MeshInstance3D = load("res://scripts/level/kanca_demiri.gd").kur(self, {"olcek": 1.0})
	var kb := kd.get_aabb().size
	if kb.y < 0.4 or kb.y > 0.6 or kb.x < 0.2 or kb.x > 0.45:
		kusur.append("kanca boyu %s" % kb)
	# Kürek yeri: oturuş hangi yöne dönerse dönsün sap oturanın önünde, erişilecek yükseklikte
	var tk := Node3D.new()
	add_child(tk)
	tk.position = Vector3(-60, 0, 0)
	tk.rotation.y = 0.7
	var kr := OarGrip.make_oar(tk, Vector3(0.95, 0.75, 1.5), 1.0, 0.85, 2.4, 0.035, Vector2(0.55, 0.2), 0.12)
	var kv := OarGrip.phantom(tk, Transform3D(Basis(), Vector3(0.45, 0.25, 1.0)), [[kr, "both"]])
	for pruva: bool in [true, false, true]:
		load("res://scripts/player/kurek_yeri.gd").cevir(kv, pruva)
		for ev: float in [0.0, 0.4, 0.8]:
			kv.phase = ev
			await get_tree().process_frame
			await get_tree().process_frame
			var sp := tk.to_local(kv.handle_point) - Vector3(0.45, 0.25, 1.0)
			var on := -sp.z if pruva else sp.z
			if on < 0.1 or on > 1.0 or sp.y < 0.4 or sp.y > 1.1:
				kusur.append("kürek %s %.1f %s" % [pruva, ev, sp])
	var yk: Person = g.get("tayfa")["ek"][4]
	var yalniz := Node3D.new()
	add_child(yalniz)
	load("res://scripts/level/brigantin.gd").carpisma(yalniz)
	var govdeler := yalniz.find_children("*", "StaticBody3D", true, false).size()
	if yk.position.distance_to(Vector3(-0.41, 1.0, 4.2)) > 0.02 or govdeler != 9:      # güverte, dört küpeşte, dört sınır
		kusur.append("tekne %s %d" % [yk.position, govdeler])
	for sb: Node in g.find_children("*", "StaticBody3D", true, false):
		if sb.get_parent() != g:
			print("LIMANPARCA ek gövde ", g.get_path_to(sb))
	var gy: GDScript = load("res://scripts/level/gorus_yeri.gd")
	var yer: Vector3 = gy.bul(Vector3(0, 0, 5), [Vector3(0, 0, -50)], [[Vector3.ZERO, 0.4]], [Vector3(0.2, 0, 5), Vector3(2, 0, 5), Vector3(1.2, 0, 5)])
	if yer != Vector3(1.2, 0, 5) or gy.bul(Vector3(3, 0, 5), [Vector3(3, 0, -50)], [[Vector3.ZERO, 0.4]], []) != Vector3.INF:
		kusur.append("görüş %s" % yer)
	await get_tree().create_timer(2.0).timeout
	print("LIMANPARCA %s" % ("TAMAM" if kusur.is_empty() else "KUSUR " + " · ".join(kusur)))
	get_tree().quit()
