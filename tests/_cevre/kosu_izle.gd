extends Node
## KOŞANLARI İZLER (npc/kosu_agi.gd): bölümün içinden, oyuncunun gözünden aynı askeri 0,1 sn arayla çeker.
##   bash C:/oyun/arac/kapak.sh 30o --bekle=1 --kodbekle=9999 '--kod=load("res://tests/_cevre/kosu_izle.gd").new().basla(ch, pl, "C:/oyun/kare/savas30/K1/30o", {"kac": "ch.walls.geri_cekil()"})'
## motor --fixed-fps 30 ile açılır. seçenekler: bekle (sn), kare (12), yakin/uzak (m), kac (kaçışı başlatan söz), yer (Vector3: göz oraya gider) ya da yer_soz (ch, pl'li ifade), kimin ("Assault", "SiegeChaos"), yalniz_kac, acik (görüş açısı), genis (tam kare de çeker), vur (true/false: seçilen vurulur, düşüşü çekilir; true olduğu yere yığılır, false hamlesiyle öne kapaklanır)
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
var _k: Camera3D
var _pl: Node3D
var _o := {}


func basla(ch: Node, pl: Node3D, onek: String, o := {}) -> void:
	_pl = pl
	_o = o
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ch.get("hud") != null:
		ch.hud.menu_kapali = true      # pencere odaksız: duraklatma menüsü açılmasın
	await get_tree().create_timer(float(o.get("bekle", 9.0))).timeout
	_k = Camera3D.new()
	_k.far = 3000.0
	_k.cull_mask = pl.camera.cull_mask
	_k.attributes = pl.camera.attributes
	add_child(_k)
	_k.global_transform = pl.camera.global_transform
	_k.current = true
	if o.has("once"):
		_soyle(ch, str(o["once"]))
		await get_tree().create_timer(float(o.get("once_sn", 1.0))).timeout
	if o.has("yer_soz"):
		var e := Expression.new()
		e.parse(str(o["yer_soz"]), ["ch", "pl"])
		_o["yer"] = e.execute([ch, _pl], self)
		print("IZLE göz ", _o["yer"])
	if not o.has("yalniz_kac"):
		await _film(onek + "_hucum", "ileri")
	if o.has("kac"):
		_soyle(ch, str(o["kac"]))
		await get_tree().create_timer(float(o.get("kac_sn", 2.5))).timeout
		await _film(onek + "_kacis", "geri")
	print("IZLE bitti")
	get_tree().quit()


func _soyle(ch: Node, soz: String) -> void:
	var e := Expression.new()
	if e.parse(soz, ["ch", "pl"]) == OK:
		e.execute([ch, _pl], self)
	else:
		print("IZLE soz: ", e.get_error_text())


func _goz() -> Vector3:
	return _o["yer"] if _o.has("yer") else _pl.camera.global_position


func _agilar() -> Array:
	return get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == KosuAgi \
			and (not _o.has("kimin") or (n.get_parent().get_script() as Script).get_global_name() == StringName(_o["kimin"])))


func _film(onek: String, yon: String) -> void:
	var en: Array = [null, -1]
	var say := 0
	for deneme in 60:
		var iyi := INF
		say = 0
		for a in _agilar():
			for i in a.sayi():
				var k = a._kisi[i]
				say += 1
				if k.gizli or k.taze or a.dususuyor(i) or k.hiz < 2.0:
					continue
				if (yon == "geri") != (k.hal == KosuAgi.KAC):
					continue
				var u: float = _goz().distance_to(k.y1)
				if u < float(_o.get("yakin", 7.0)) or u > float(_o.get("uzak", 45.0)):
					continue
				var q := PhysicsRayQueryParameters3D.create(_goz(), k.y1 + Vector3(0, 1.2, 0))
				if not get_viewport().find_world_3d().direct_space_state.intersect_ray(q).is_empty():
					continue
				if u < iyi:
					iyi = u
					en = [a, i]
		if en[0] != null:
			break
		_k.global_position = _goz()
		_k.rotate_y(1.0)      # ekranda olmayan ordu uyur (EkranUykusu): bakış dolaşır ki uyansın
		await get_tree().create_timer(0.3).timeout
	print("IZLE %s koşan %d, seçilen %s" % [yon, say, en[1]])
	if en[0] == null:
		for a in _agilar():
			var hl := {}
			var hizli := 0
			var yakin := INF
			for k in a._kisi:
				hl[KosuAgi.KLIP[k.hal]] = int(hl.get(KosuAgi.KLIP[k.hal], 0)) + 1
				hizli += int(k.hiz >= 2.0)
				yakin = minf(yakin, _goz().distance_to(k.y1))
			print("IZLE bulunamadı: göz %s, %s sayi %d hâller %s hızlı %d en yakın %.1f isle %d/%d" % [_goz(), a.get_parent().name, a.sayi(), hl, hizli, yakin, a._isle, Engine.get_process_frames()])
		get_viewport().get_texture().get_image().save_jpg(onek + "_yok.jpg", 0.88)
		return
	var a: Node3D = en[0]
	var no: int = en[1]
	var n := int(_o.get("kare", 12))
	var i := 0
	var oy: Vector3 = a.yer(no)
	while i < n:
		_k.global_position = _goz()
		var p: Vector3 = a.yer(no) + Vector3(0, 1.0, 0)
		_k.look_at(p)
		var u := _k.global_position.distance_to(p)
		_k.fov = clampf(rad_to_deg(2.0 * atan(1.9 / u)), 4.0, 75.0) if not _o.has("acik") else float(_o["acik"])
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.save_jpg("%s_%02d.jpg" % [onek, i], 0.88)
		var k = a._kisi[no]
		print("IZLE %s %02d yer %s hız %.2f klip %s/%s %.2f model %s" % [yon, i, a.yer(no), (a.yer(no) as Vector3).distance_to(oy) / 0.1, KosuAgi.KLIP[k.a], KosuAgi.KLIP[k.b], k.w1, a._tanim[k.tur]["model"]])
		oy = a.yer(no)
		i += 1
		if i == 2 and _o.has("vur"):
			a.vur(no, bool(_o["vur"]))
		for q in 3:      # --fixed-fps 30: kareler arası tam 0,1 sn (28 Aralık akşamına dek 2 idi: kareler 0,067 sn arayla, hız olduğundan düşük yazılıyordu)
			await get_tree().process_frame
	_k.global_transform = _pl.camera.global_transform if not _o.has("yer") else _k.global_transform
	_k.look_at(a.yer(no) + Vector3(0, 1.0, 0))
	_k.fov = 70.0
	for q in 3:
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_genis%d.jpg" % [onek, q], 0.88)
