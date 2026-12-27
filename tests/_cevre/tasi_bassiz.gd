extends "res://tests/_cevre/el_tutus_bassiz.gd"
## Taşıma, koyma ve tüfek ekransız sınaması: iki_kisi_tasi.gd (taşıyanların ayağı yerde, iki elleri iki sırıkta), yerine_koy.gd (eller eşyayı
## yerine kadar götürüyor), birlik_talim.gd (hiçbir duruşta ve geçişte namlu/süngü ucu yere 10 cm'den çok yaklaşmıyor)
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/tasi_bassiz.tscn
const Tasi := preload("res://scripts/level/iki_kisi_tasi.gd")
const Ik := preload("res://scripts/level/el_ik.gd")
const Canli := preload("res://scripts/kum/varlik_canli.gd")

var tk: Node3D
var kis: Array = []


func _kos() -> void:
	ch = _bos_sahne()
	pl = ch.player
	await get_tree().create_timer(1.0).timeout
	pl.frozen = true
	await _koyma()
	await _tufek()
	var yuk := Node3D.new()
	ch.add_child(yuk)
	yuk.position = Vector3(0, 0, -4.0)
	var ust := Canli.kisi_yap(yuk, "napolyon", 1769)
	ust.position = Vector3(0, 0.45, 0.02)
	for i in 2:
		var p := Canli.kisi_yap(ch, ["fr_topcu", "fr_topcu2"][i], 300 + i * 17)
		p.position = Vector3(3.0 - 7.0 * i, 0, -3.0 - 2.5 * i)
		p.rotation.y = 0.8
		kis.append(p)
	await get_tree().create_timer(2.0).timeout
	pl.face(yuk.global_position + Vector3(0, 0.8, 0))
	tk = Tasi.kur(yuk, kis)
	await tk.kaldir()
	await get_tree().create_timer(0.5).timeout
	print("K15 TASI cizim oncesi cagriliyor mu: %s" % RenderingServer.frame_pre_draw.is_connected(tk._kollar))
	_yaz("kalkis", yuk)
	_bak("yuk kalkti", yuk.position.y > 0.25 and absf(tk.yuksek - yuk.position.y) < 0.01, "%.2f" % yuk.position.y)
	var t := 0.0
	var sonraki := 0.4
	while t < 3.0:
		var d := get_process_delta_time()
		t += d
		yuk.position = Vector3(0, tk.yuksek, -4.0 - t * 1.15)
		yuk.rotation.y = lerp_angle(yuk.rotation.y, PI, d * 3.0)
		tk.bas(tk.yuksek)
		await _cizim()
		if t > sonraki:
			sonraki += 0.8
			_yaz("%.1f" % t, yuk)
	for i in 2:
		_bak("ayak yerde", absf(kis[i].global_position.y) < 0.03, "%.2f" % kis[i].global_position.y)
		_bak("el sirikta", _el(i) < 0.12, "%.0f mm" % (_el(i) * 1000.0))
	await tk.indir()
	_bak("yuk yerde", absf(yuk.position.y) < 0.01, "%.2f" % yuk.position.y)
	await get_tree().create_timer(0.8).timeout
	_bak("indirince birakir", kis[0].get_parent() == ch and kis[0]._uzan_w == 0.0)
	_son()


func _koyma() -> void:
	preload("res://tests/_cevre/el_tutus_kare.gd").giy(pl, "kol_tolga")
	pl.frozen = false
	await _k(4)
	for q: Array in [["yakin", Vector3(0.1, 1.05, -0.8), null], ["uzak", Vector3(0.6, 1.05, -2.3), Vector3(0.9, 1.05, -3.1)], ["alcak", Vector3(0.0, 0.42, -1.3), null], ["arkada", Vector3(0.5, 1.1, 1.6), null]]:
		pl.global_position = Vector3(0, 0.1, 0)
		pl.rotation.y = 0.0
		pl.camera.rotation.x = 0.0
		var g: Node3D = _kup(0.118)
		pl.camera.add_child(g)
		g.position = Vector3(0, -0.14, -0.5)
		pl.iki_kolla(g)
		await get_tree().create_timer(0.6).timeout
		var k: Node = preload("res://scripts/player/yerine_koy.gd").gotur(pl, g, ch, q[1], {"it": q[2]})
		var bit := [false, false]
		k.koydu.connect(func() -> void: bit[0] = true)
		k.bitti.connect(func() -> void: bit[1] = true)
		var en := 0.0
		var elsiz := 0
		var t := 0.0
		var ot := 0.0
		while not bit[1] and t < 5.0:
			await _cizim()
			t += get_process_delta_time()
			if bit[0]:
				continue
			ot = t
			if pl._both_r == Vector3.INF:
				elsiz += 1
			elif t > 0.1:
				en = maxf(en, maxf(pl.free_rig.palm.global_position.distance_to(g.global_position), pl.rig.palm.global_position.distance_to(g.global_position)))
		_bak("koyma %s: bitti" % q[0], bit[1] and k_sn(ot, q[1]), "%.2f sn (varis %.2f) ayak %s" % [t, ot, pl.global_position.snappedf(0.01)])
		_bak("koyma %s: eller yol boyunca esyada" % q[0], elsiz == 0 and en < 0.26, "elsiz kare %d, bilek en uzak %.2f m" % [elsiz, en])
		_bak("koyma %s: yerinde" % q[0], is_instance_valid(g) and g.global_position.distance_to(q[2] if q[2] != null else q[1]) < 0.01)
		await get_tree().create_timer(0.8).timeout
		_bak("koyma %s: eller bos, hiz ve boy geri" % q[0], pl._both_r == Vector3.INF and not pl._hizlar.has("yerine_koy") and absf(pl.eye_height - pl.eye_rest) < 0.02, "%s goz %.2f" % [pl._hizlar, pl.eye_height])
		g.queue_free()
	pl.global_position = Vector3(0, 0.1, 0)
	pl.frozen = true


## Varış beklenen sürede (süre dolup eşya ışınlanmadı)
func k_sn(ot: float, h: Vector3) -> bool:
	return ot < (1.2 if h.z < 0.0 and h.z > -1.5 else 2.0)


func _tufek() -> void:
	var hat: Node3D = preload("res://scripts/kum/birlik_hat.gd").kur(ch, {"sayi": 8, "aralik": 0.72, "islak": 1.0, "sungu": true, "sonuc": ["cit", "cit", "cit", "cit", "cit", "cit", "cit", "ciliz"],
		"yer": Transform3D(Basis(), Vector3(0, 0, -5))})
	await get_tree().create_timer(1.5).timeout
	for ad: String in ["sungu", "nisan", "ates", "bosalt", "doldur", "tut"]:
		var son := [false]
		var f := func() -> void:
			await hat.call(ad)
			son[0] = true
		f.call()
		var en := 9.0
		var kim := ""
		var t := 0.0
		while not son[0] and t < 12.0:
			await _cizim()
			t += get_process_delta_time()
			for i in hat.talimler.size():
				var h: float = hat.talimler[i].uc().y - hat.erler[i].global_position.y
				if h < en:
					en = h
					kim = "%d %s" % [i, hat.talimler[i].faz]
		_bak("tufek ucu yerden yuksek: " + ad, en >= 0.1, "%.2f m (%s) %.1f sn" % [en, kim, t])
	hat.queue_free()
	await _k(2)


## Yakın elin bileği ile sırık arasındaki uzaklık (m; avuç payı 9 cm düşülür)
func _el(i: int) -> float:
	tk._kollar()      # ekransızda çizim yok: çizim öncesi yazım elle çağrılır
	var en := 0.0
	for yan: String in ["l", "r"]:
		var k := Ik.kol(kis[i].get_node_or_null("GDeri"), yan)
		if k.is_empty():
			return 9.0
		var s: Skeleton3D = k["skel"]
		var el: Vector3 = s.global_transform * s.get_bone_global_pose(k["kem"][2]).origin
		var om := Ik.omuz(k)
		var b0: Vector3 = s.global_transform * s.get_bone_global_pose(k["kem"][1]).origin
		print("K15 KOL %d %s omuz-sirik %.2f kol %.2f donus %.2f" % [i, yan, om.distance_to(tk._tutus(i, yan)), om.distance_to(b0) + b0.distance_to(el), kis[i].rotation.y])
		en = maxf(en, maxf(el.distance_to(tk._tutus(i, yan)) - 0.09, 0.0))
	return en


func _yaz(ad: String, yuk: Node3D) -> void:
	for i in 2:
		var gd: Node = kis[i].get_node_or_null("GDeri")
		print("K15 TASI %s %d y=%.2f yerel=%s w=%.2f sol=%s el=%.0f mm sirik=%.2f bilek=%s etkinlik=%s seyrek=%s" % [ad, i, kis[i].global_position.y, kis[i].position.snappedf(0.01), kis[i]._uzan_w, kis[i]._uzan_sol,
			_el(i) * 1000.0, tk._s.global_position.y, _bilek(i).snappedf(0.01), kis[i].rig.activity, gd.get("_seyrek") if gd else "yok"])


func _bilek(i: int) -> Vector3:
	var k := Ik.kol(kis[i].get_node_or_null("GDeri"), "l" if kis[i]._uzan_sol else "r")
	return Vector3.INF if k.is_empty() else kis[i].to_local((k["skel"] as Skeleton3D).global_transform * (k["skel"] as Skeleton3D).get_bone_global_pose(k["kem"][2]).origin)
