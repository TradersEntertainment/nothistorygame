extends Node
## TOPLU PİŞİRME EŞLİĞİ (28 Aralık): Crowd.toplu ile pişen ağlar tek tek pişenle bit bit aynı mı, ne kadar kısa sürüyor.
## CROWD_SOGUK=1 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/pisir_dene.tscn
## tests/_cevre/_eski_crowd.gd varsa (git'teki eski kopya) onunla da karşılaştırır.

func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	var sp: Array = []
	for i in 6:
		sp.append(Crowd.ott(i))
		sp.append(Crowd.ott(i, "sword_shield"))
		sp.append(Crowd.byz(i, ["spear", "bow", "spear_shield"][i % 3]))
	for h in ["turban", "", "scarf"]:
		sp.append({"side": "C", "coat": Color("6a5040"), "hat": h, "pose": "otur_tabure" if h == "" else ""})
	sp.append({"side": "O", "coat": Color("b3262d"), "hat": "bork", "arm": "torch"})
	sp.append({"side": "O", "coat": Color("7a5232"), "hat": "turban", "arm": "", "pose": "bagdas"})
	sp.append({"side": "B", "coat": Crowd.BYZ_COATS[0], "arm": "bow", "pose": "aim"})
	var E = load("res://tests/_cevre/_eski_crowd.gd") if FileAccess.file_exists("res://tests/_cevre/_eski_crowd.gd") else null
	var adlar := ["isinma", "tek", "toplu"]
	if E:
		adlar.append("eski")
	var sure := {}
	for ad: String in adlar:
		var K = E if ad.begins_with("eski") else Crowd
		K._meshes.clear()
		seed(1453)      # Rig'in nefes ve kıpırtı evresi genel rastgele üreteçten: aynı tohum, aynı poz
		var t := Time.get_ticks_usec()
		if ad.begins_with("toplu"):
			Crowd.onden_pisir(sp)
		for s: Dictionary in sp:
			K._near_mesh(s)
		sure[ad] = (Time.get_ticks_usec() - t) / 1000.0
	print("PISIRDENE sure_ms ", sure)
	# EŞLİK: aynı kişinin aynı pozu iki yoldan hesaplanır (kişinin nefes evresi her kuruluşta başka: ayrı kurulan iki kişi zaten aynı değildir)
	var P = load("res://scripts/npc/g_deri_pisir.gd")
	var kotu := 0
	var kose := 0
	for i in 14:
		var s: Dictionary = sp[i]
		var n: Node3D
		if s["side"] == "O":
			n = Soldier.new(s["coat"], "stand", s["hat"])
			n.set_meta("gderi_model", Crowd._model_sec("O", s["hat"], s["arm"], i, s["coat"]))
		else:
			n = Person.new({"coat": s["coat"], "pants": Color("3a2a22"), "hat": "helm", "n": 900 + i})
			n.set_meta("no_talk", true)
			n.set_meta("gderi_model", Crowd._model_sec("B", "helm", s["arm"], i))
		n.visible = false
		GameState.add_child(n)
		n.equip(s["arm"])
		var g = P.hazirla(n)
		var inv := n.global_transform.affine_inverse()
		var y := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
		P.deri_ekle(g, inv, P.ton_rengi(n), y[0], y[1], y[2], y[3], y[4])
		var d := {"parca": [], "gad": str(g.ad), "byz": P.beyaz_uv(str(g.ad)), "el": PackedVector3Array(), "deri": P.deri_topla(g, inv, P.ton_rengi(n))}
		var d2 := d.duplicate()
		Crowd._hesapla(d)
		WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(Crowd._hesapla.bind(d2)))
		var a := ArrayMesh.new()
		var b := ArrayMesh.new()
		Crowd._doldur(a, d)
		Crowd._doldur(b, d2)
		var es := "yok"
		if E:
			var OP = load("res://tests/_cevre/_eski_pisir.gd")
			var x := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
			OP.deri_ekle(g, inv, OP.ton_rengi(n), x[0], x[1], x[2], x[3], x[4])
			var ar := []
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX] = x[0]
			ar[Mesh.ARRAY_NORMAL] = x[1]
			ar[Mesh.ARRAY_COLOR] = x[2]
			ar[Mesh.ARRAY_TEX_UV] = x[3]
			ar[Mesh.ARRAY_INDEX] = x[4]
			es = _imza0(OP.lodlu_ag(ar))
		kose += (y[0] as PackedVector3Array).size()
		if _imza0(a) != _imza0(b) or (E and _imza0(a) != es) or y[0] != d["diziler"][Mesh.ARRAY_VERTEX]:
			kotu += 1
			print("PISIRDENE FARK ", s, " ", _imza0(a), " ", _imza0(b), " ", es)
		GameState.remove_child(n)
		n.queue_free()
	print("PISIRDENE eslik 14 kisi, kose=%d, farkli=%d, eskiyle=%s" % [kose, kotu, E != null])
	print("PISIRDENE ", "PASS" if kotu == 0 else "FAIL")
	get_tree().quit()


func _imza0(m: ArrayMesh) -> String:
	return var_to_bytes(m.get("_surfaces")).hex_encode().md5_text()
