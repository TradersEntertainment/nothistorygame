extends "res://tests/_cevre/k15_akis.gd"
## İki elin eşyaya oturuşu (scripts/player/avuc_isi.gd) oyuncunun gözünden: 1815'te torba ve saat gerçek oyunda, ardından başka eşyalar ve
## başka kollar aynı yerde ele verilir. Kareler: kare/ajan/tarayici/el_*.jpg
##   Yol: tarayici_kare.gd "zincir:el" · ekransız akış: SURE=230 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/el_tutus_kare.tscn

signal bitti                # tarayici_kare.gd "el" yolu bunu bekler; tek başına koşuda oyun kapanır

const Kese := preload("res://scripts/level/barut_kesesi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")


func _kos() -> void:
	if DisplayServer.get_name() != "headless":
		kare = "C:/oyun/kare/ajan/tarayici/el_"
	preload("res://tests/_cevre/k16_taslak.gd").yukle()
	ch = _bos_sahne()
	pl = ch.player
	await get_tree().create_timer(1.0).timeout
	kb = ch.get_node_or_null("KapiBolumu")
	if kb == null:
		print("EL: kapi yok")
		return _son()
	pl.frozen = false
	kb.on_yukle()
	await _bekle(func() -> bool: kb._process(1.0); return kb._yuklendi, 60.0)
	kb.gir()
	if not await _bekle(func() -> bool: return is_instance_valid(kb.saha), 20.0):
		_bak("saha", false)
		return _son()
	s = kb.saha
	s.atla = "islak"
	if not await _an("islak", 60.0):
		return _son()
	await _doldur(true, true)
	await _nisan(0.0, 6.0, "ates")
	if not await _an("saat", 60.0):
		return _son()
	var sa: Vector3 = s.saat.global_position
	await _git(sa + Vector3(0.1, 0, 1.25), sa)
	await _bekle(func() -> bool: return pl.focus_id == "k15_saat", 3.0)
	await _e()
	for i in 3:
		await get_tree().create_timer(0.16).timeout
		await _cek("saat_0_al%d" % i)
	await get_tree().create_timer(0.6).timeout
	await _cek("saat_1_bas")
	_bas("interact", true)
	for i in 9:
		await get_tree().create_timer(0.7).timeout
		await _cek("saat_2_cevir%d" % i)
	await _bekle(func() -> bool: return s.camur.islak <= 0.305 or s.an != "saat", 170.0)
	await _cek("saat_3_son")
	_bas("interact", false)
	await _an("ilktop", 40.0)
	await _galeri()
	await _merdiven()
	_son()


func _son() -> void:
	print("K15 BITTI hata=%d" % hata)
	if bitti.get_connections().is_empty():
		get_tree().quit()
	bitti.emit()


func _namlu() -> void:
	var m: Vector3 = s.crew.muzzle.global_position
	await _git(m + Vector3(-1.1, -m.y, -0.7), m)
	await get_tree().create_timer(0.4).timeout
	await _cek("namlu_" + s.crew.carrying)
	await _e()
	await get_tree().create_timer(0.12).timeout
	await _cek("namlu_surus_" + s.crew.state)
	await get_tree().create_timer(0.8).timeout


## Başka eşya, başka kol: aynı parça, aynı yer
func _galeri() -> void:
	pl.global_position += Vector3(0, 0.0, 2.0)
	for kol: String in ["kol_nihat", "kol_tolga", "kol_tolga_pijama", "kol_hikmet"]:
		giy(pl, kol)
		await _k(3)
		var ad := String(pl.rig.kol)
		_bak("kol " + kol, ad == kol)
		for q: Array in [["saat", s._esya("esya_fr_saat"), Vector3(0, -0.04, -0.30), Vector3(-0.17, 0, 0)],
				["torba", s._malzeme_yap("powder"), s.TORBA_ELDE, Vector3.ZERO],
				["kese", Kese.yap({"boy": 0.5}), Vector3(0, -0.13, -0.6), Vector3(-0.12, 0.1, 0)],
				["cuval", _dugum("esya_barut_torbasi", Vector3(0, -0.115, 0), Vector3(0.23, 0.253, 0.207)), Vector3(0, -0.21, -0.52), Vector3(0.14, 0, 0)],
				["testi", _dugum("esya/el/esya_testi", Vector3(0, -0.16, 0), Vector3(0.2, 0.32, 0.2)), Vector3(0.05, -0.29, -0.5), Vector3(0, 0, -0.08)],
				["crew_barut", _crew_esya("powder"), Vector3(0, -0.2, -0.62), Vector3.ZERO],
				["crew_gulle", _crew_esya("ball"), Vector3(0, -0.25, -0.58), Vector3.ZERO],
				["tabak", _tabak(), Vector3(0, -0.24, -0.55), Vector3.ZERO],
				["odun", _odun(), Vector3(0, -0.21, -0.52), Vector3.ZERO]]:
			if kol in ["kol_tolga_pijama", "kol_hikmet"] and q[0] in ["kese", "testi", "odun", "crew_barut", "crew_gulle", "tabak"]:
				(q[1] as Node3D).free()
				continue
			var n: Node3D = q[1]
			pl.camera.add_child(n)
			n.position = q[2]
			n.rotation = q[3]
			if q[0] == "saat":
				pl.avucta_cevir(n, Vector3.INF, Vector3.INF, 24.0)
			else:
				pl.iki_kolla(n, {"kutu": AABB(Vector3(-0.075, -0.075, -0.25), Vector3(0.15, 0.15, 0.5))} if q[0] == "kese" else {})
			await get_tree().create_timer(0.7).timeout
			await _cek("g_%s_%s" % [ad, q[0]])
			if q[0] == "testi" and kol == "kol_tolga":      # dökerken eller testiyle kalır
				create_tween().tween_property(n, "rotation", Vector3(-1.25, 0, 0.15), 0.4)
				await get_tree().create_timer(0.7).timeout
				await _cek("g_%s_testi_dokerken" % ad)
			pl.release_both()
			n.queue_free()
			await get_tree().create_timer(0.35).timeout


## Merdivende eller (player.gd _basamak_eli): ortada, yana sarkarken, en üstte
func _merdiven() -> void:
	giy(pl, "kol_tolga")
	pl.frozen = false
	var m := Ladder.new(3.6, 15.0)
	s.add_child(m)
	m.global_position = pl.global_position + pl.global_basis.z * 3.0
	m.global_basis = pl.global_basis.orthonormalized()
	await _k(4)
	pl.global_position = m.to_global(Vector3(0, 0.05, 0.75))
	pl.velocity = Vector3.ZERO
	pl.face(m.to_global(Vector3(0, 1.6, 0)))
	await _k(4)
	_bas("move_forward", true)
	_bak("merdivene tutundu", await _bekle(func() -> bool: return pl.ladder != null, 5.0))
	await get_tree().create_timer(0.9).timeout
	await _cek("m_1_orta")
	_bas("move_forward", false)
	_bas("move_right", true)
	await get_tree().create_timer(0.8).timeout
	await _cek("m_2_sarkma")
	_bas("move_right", false)
	_bas("move_forward", true)
	for i in 9:
		await get_tree().create_timer(0.16).timeout
		if pl.ladder == null:
			break
		await _cek("m_3_yukari%d" % i)
	_bas("move_forward", false)


## Kolu Player'ın kendi kıyafet seçimiyle değiştirir (kol_kur tek başına bir sonraki tutuşta geri döner)
static func giy(o: Player, kol: String) -> void:
	o.hand_style = {"kol_nihat": "nihat", "kol_hikmet": "hikmet"}.get(kol, "tolga")
	o.pyjama = kol == "kol_tolga_pijama"
	o._kol_guncelle()


func _dugum(ad: String, yer: Vector3, boy: Vector3) -> Node3D:
	var n := Node3D.new()
	Mutfak.esya(n, ad, yer, boy)
	return n


func _crew_esya(ad: String) -> Node3D:
	var c := CannonCrew.new()
	var n: Node3D = c._item_mesh(ad)
	c.free()
	return n


func _tabak() -> Node3D:
	var c: Node = load("res://scripts/chapter10z.gd").new()
	var n: Node3D = c._plate_model(1)
	c.free()
	return n


func _odun() -> Node3D:
	var n := Node3D.new()
	Mutfak.direkler(n, [[Vector3(-0.24, 0, 0), Vector3(0.24, 0, 0), 0.055]], Color("6f5b45"), 77)
	return n
