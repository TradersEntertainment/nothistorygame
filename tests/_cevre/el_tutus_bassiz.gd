extends "res://tests/_cevre/k15_akis.gd"
## avuc_isi.gd ekransız sınama: avuç ve parmak uçları eşyanın verilen noktasında mı, sarma hesabı kaç ms, bırakınca eller geri iniyor mu
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/el_tutus_bassiz.tscn
const AvucIsi := preload("res://scripts/player/avuc_isi.gd")
const Kese := preload("res://scripts/level/barut_kesesi.gd")


func _kos() -> void:
	ch = _bos_sahne()
	pl = ch.player
	await get_tree().create_timer(1.0).timeout
	pl.frozen = true
	for kol: String in ["kol_nihat", "kol_tolga", "kol_tolga_pijama", "kol_hikmet"]:
		preload("res://tests/_cevre/el_tutus_kare.gd").giy(pl, kol)
		await _k(3)
		_bak(kol + " modeli", pl.rig.kol == kol and pl.free_rig.kol == kol, pl.rig.kol)
		var n: Node3D = load("res://scripts/uc_sekme_1815.gd").new()._esya("esya_fr_saat")
		pl.camera.add_child(n)
		n.position = Vector3(0, -0.04, -0.30)
		n.rotation.x = -0.17
		_bak("sağ el önce gizli", not pl.hand.visible)
		var a := 0.0
		var once := -1.0
		var geri := false
		for i in 60:
			var g: float = pl.avucta_cevir(n, Vector3.INF, Vector3.INF, a)
			geri = geri or g < once - 0.001
			once = g
			a += 6.0
			await get_tree().process_frame
		_bak("anahtar hep ileri, sonda tam tur", not geri and absf(pl.avucta_cevir(n, Vector3.INF, Vector3.INF, 360.0) - 360.0) < 0.01)
		pl.avucta_cevir(n, Vector3.INF, Vector3.INF, 24.0)
		await get_tree().create_timer(0.8).timeout
		_bak("gizli sağ el iş için geldi", pl.hand.visible)
		var p: Node = pl.get_node("AvucIsi")
		var K: Dictionary = AvucIsi.KOL[HandRig.EL_KOLU.get(kol, kol)]
		var l: Vector3 = pl.camera.to_local(pl.free_rig.palm.to_global(Vector3(AvucIsi.AVUC["x"], K["avuc"]["y"], AvucIsi.AVUC["z"])))
		var r: Vector3 = pl.camera.to_local(pl.rig.palm.to_global(K["kistir"]["o"]))
		var lh: Vector3 = n.transform * Vector3(0, 0, -0.009)
		var rh: Vector3 = n.transform * (AvucIsi.ESYA["fr_saat"]["kistirma"] as Vector3)
		var ilk := r.distance_to(rh)
		var en := 0.0
		for i in 13:      # bir tutuş boyunca: ön kol ile el arasındaki en büyük bükülme
			pl.avucta_cevir(n, Vector3.INF, Vector3.INF, 60.0 + i * 5.0)
			await _k(2)
			en = maxf(en, rad_to_deg(pl.rig.palm.basis.z.normalized().angle_to(Vector3.BACK)))
		pl.avucta_cevir(n, Vector3.INF, Vector3.INF, 24.0)
		for i in 4:
			await _k(2)
			r = pl.camera.to_local(pl.rig.palm.to_global(K["kistir"]["o"]))
			print("K15 %s ilk=%.1f sonra=%.1f mm avuc=%s kademe=%s" % [kol, ilk * 1000.0, r.distance_to(rh) * 1000.0, pl.rig.palm.rotation_degrees.snappedf(0.1), p._kademe()])
		_bak("bilek doğal bükülür", en < 55.0, "%.0f derece" % en)
		_bak("sol avuç saatin sırtında", l.distance_to(lh) < 0.004, "%.1f mm w=%.2f" % [l.distance_to(lh) * 1000.0, p._w])
		_bak("sağ parmaklar anahtarda", r.distance_to(rh) < 0.004, "%.1f mm" % (r.distance_to(rh) * 1000.0))
		pl.release_both()
		n.queue_free()
		await get_tree().create_timer(0.7).timeout
		_bak("iş bitince yine gizli", not pl.hand.visible)
		_bak("bırakınca biter", pl.get_node_or_null("AvucIsi") == null and pl.free_rig.palm.rotation.length() < 0.01)
		for q: Array in [["kese", Kese.yap({"boy": 0.5}), Vector3(0, -0.16, -0.56)], ["gulle", _kup(0.118), Vector3(0, -0.14, -0.46)], ["tabak", _kutu(Vector3(0.3, 0.04, 0.3)), Vector3(0, -0.24, -0.55)]]:
			var y: Node3D = q[1]
			pl.camera.add_child(y)
			y.position = q[2]
			pl.iki_kolla(y)
			var t0 := Time.get_ticks_usec()
			pl.get_node("AvucIsi")._process(0.016)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			await get_tree().create_timer(0.6).timeout
			var son: Array = pl.get_node("AvucIsi")._son
			print("K15 %s %s ilk hesap %.1f ms sol=%s bas=%s  bilek %s / %s" % [kol, q[0], ms, son[0]["parmak"], son[0]["bas"], pl.free_hand.position.snapped(Vector3.ONE * 0.001), pl.hand.position.snapped(Vector3.ONE * 0.001)])
			_bak("eller iki yanda", pl.free_hand.position.x < -0.02 and pl.hand.position.x > 0.02)
			pl.release_both()
			y.queue_free()
			await get_tree().create_timer(0.4).timeout
	_son()


func _kup(r: float) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = SphereMesh.new()
	m.mesh.radius = r * 0.5
	m.mesh.height = r
	n.add_child(m)
	return n


func _kutu(b: Vector3) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = b
	n.add_child(m)
	return n
