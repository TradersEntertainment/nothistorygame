extends Node3D
## Dinlenme yerinin görüntüsüz mantık denemesi: bash arac/bassiz.sh res://tests/_cevre/yol_durak_dene.tscn
## Vakit hesabı, çentik sayısı ve süreler, durağın yeri, çadırın içinden sahne değişimi (hedef sahne acik_gecis_ic.tscn)
const DURAK := preload("res://scripts/acikdunya/yol_durak.gd")
const ODA := preload("res://scripts/acikdunya/yol_oda.gd")
const T := preload("res://scripts/acikdunya/gok_takvimi.gd")
const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const IC := "res://tests/_cevre/acik_gecis_ic.tscn"
var player: Player
var hud: Hud


func _ready() -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(120, 1, 120)
	c.shape = s
	b.add_child(c)
	b.position.y = -0.5
	add_child(b)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(0, 0.05, 0)
	hud.set_fade(0.0)
	var n := Surucu.new()
	n.d = self
	get_tree().root.add_child.call_deferred(n)


class Surucu extends Node:
	var d: Node3D
	var iyi := 0
	var kotu := 0

	func bak(ad: String, k: bool, ek: Variant = "") -> void:
		iyi += int(k)
		kotu += int(not k)
		print("DURAKDENE %s %s %s" % ["TAMAM" if k else "KALDI", ad, ek])

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		await get_tree().create_timer(0.3).timeout
		_vakit()
		_yer()
		_oda()
		await _gecis()
		print("DURAKDENE SONUC iyi=%d kotu=%d" % [iyi, kotu])
		get_tree().quit(0 if kotu == 0 else 1)

	func _vakit() -> void:
		for q: Array in [["29", 20.0, 45.0], ["32o", 30.0, 65.0], ["31o", 30.0, 65.0]]:
			var v := T.bolum_vakti(q[0])
			var y := T.gunes_y(v[0], v[1])
			bak("gunes_%s" % q[0], y > q[1] and y < q[2], "%.1f derece" % y)
		var gec := T.bolum_vakti("38o")
		var ogle := T.bolum_vakti("38o", true)
		bak("38o", T.gunes_y(gec[0], gec[1]) < -6.0 and ogle[1] == 12.0, [gec, ogle])
		var a := DURAK.an({"bas": [25, 5, 17.0], "son": [27, 5, 21.5]})
		bak("an", int(a[1][0]) - int(a[0][0]) == 2 and a[0][1] == 17.0 and a[1][1] == 21.5, a)
		a = DURAK.an({"bas": [27, 5, 20.0], "son": [25, 5, 9.0]})
		bak("an_geride", int(a[1][0]) - int(a[0][0]) == 1, a)
		a = DURAK.an({"bas": [], "son": [25, 5, 9.0]})
		bak("an_bossa", int(a[0][0]) == int(a[1][0]) - 1, a)

	func _yer() -> void:
		bak("tur_yok", DURAK.kur(d, {"tur": "kisi", "yer": Vector3.ZERO}, {}) == null)
		var yon := 0.7
		var ile := Vector3(-sin(yon), 0, -cos(yon))
		var m := DURAK.kur(d, {"tur": "ates", "yer": Vector3(10, 0, 5), "yon": yon, "hazir": true}, {"evre": 1})
		var ot := (m.get_node("Oturak") as Node3D).global_position
		bak("oturak", Vector2(ot.x - 10, ot.z - 5).distance_to(Vector2(-ile.x, -ile.z) * 1.72) < 0.05, ot)
		m.free()
		m = DURAK.kur(d, {"tur": "ates", "yer": Vector3(10, 0, 5) - ile * 1.62, "yon": yon, "hazir": true}, {"evre": 3})
		var o2 := (m.get_node("Oturak") as Node3D).global_position
		bak("oturak_uyanis", ot.distance_to(o2) < 0.02, o2)
		m.free()
		m = DURAK.kur(d, {"tur": "cadir", "yer": Vector3(-10, 0, 5), "yon": yon}, {"evre": 1})
		var ca := m.get_child(0) as Node3D
		bak("cadir_kapisi", ca != null and ca.global_basis.z.normalized().dot(ile) > 0.99 and Vector2(ca.global_position.x + 10, ca.global_position.z - 5).distance_to(Vector2(-ile.x, -ile.z) * 2.55) < 0.05, ca.global_position)
		m.free()

	## [gün farkı, başlangıç, bitiş saati, çentik]
	func _oda() -> void:
		for q: Array in [[0, 7.5, 15.0, 0], [1, 20.0, 8.0, 1], [2, 17.0, 21.5, 2], [2, 23.0, 21.5, 2], [5, 17.0, 9.0, 5]]:
			for adim: float in [0.016, 0.15]:
				for hazir_t: float in [1.5, 12.0]:
					var o: Node = ODA.new()
					d.add_child(o)
					o.kur({"bas": [T.gun(20, 5), q[1]], "son": [T.gun(20, 5) + int(q[0]), q[2]], "yon": 0.0, "kuzey": Basis.IDENTITY})
					o.basla()
					var t := 0.0
					var son_z := 0.0
					var geri := false
					var erken := false
					while not o.bitti() and t < 30.0:
						o.adim(adim)
						t += adim
						geri = geri or o.saat_gecti < son_z
						son_z = o.saat_gecti
						if t >= hazir_t and o.degissin():
							o.sabah()
						elif o._kalk >= 0.0:
							erken = true
					var ad := "oda_%d_gun_%s_%s" % [q[0], adim, "hizli" if hazir_t < 5.0 else "yavas"]
					var en := 6.4 if adim < 0.1 else 9.0
					bak(ad, o.bitti() and is_equal_approx(o._centik, float(q[3])) and not geri and not erken and absf(son_z - o._uzun) < 0.03
						and (t < en if hazir_t < 5.0 else t < 12.0 + 4.0), "sure=%.1f centik=%.0f" % [t, o._centik])
					o.free()

	func _gecis() -> void:
		var pl: Player = d.player
		var o: Node = ODA.new()
		d.add_child(o)
		o.kur({"bas": [T.gun(25, 5), 17.0], "son": [T.gun(27, 5), 21.5], "yon": 0.0, "kuzey": Basis.IDENTITY})
		var g: Node = GECIS.gec(IC, {"tur": "cadir", "yon": 0.0, "oda": o, "sure": [0.6, 0.7], "varis_boy": 1.14, "oyala": "yok", "donus": false})
		bak("gec", g != null)
		var iz: Array = []
		var goz := 9.0
		var cizgi_erken := false
		var v0 := 0.0
		var geri := false
		var t0 := Time.get_ticks_msec()
		var eski := get_tree().current_scene
		while is_instance_valid(g) and not g.is_queued_for_deletion() and Time.get_ticks_msec() - t0 < 60000:
			if iz.is_empty() or iz[-1] != g.evre:
				iz.append(g.evre)
			if g._c:
				var sn: float = (Time.get_ticks_msec() - g._kapali_t) / 1000.0 if g._kapali_t > 0 else 0.0
				cizgi_erken = cizgi_erken or (g._c._cizgi_a > 0.0 and sn < 2.9)
				geri = geri or g._c._cizgi_v < v0
				v0 = g._c._cizgi_v
			if g.evre == g.Evre.ACILIR and is_instance_valid(g._pl):
				goz = minf(goz, g._pl.eye_height)
			await get_tree().process_frame
		bak("evreler", iz == [1, 6, 2, 3, 7, 4] or iz == [1, 6, 2, 3, 7, 4, 5], iz)
		var sc := get_tree().current_scene
		bak("sahne", sc != eski and sc != null and sc.scene_file_path == IC)
		bak("3b_acik", not get_tree().root.disable_3d)
		bak("cizgi", not cizgi_erken and not geri, "son=%.2f" % v0)
		bak("goz_kalkti", goz < 1.3 and is_equal_approx(sc.player.eye_height, Player.EYE), "%.2f → %.2f" % [goz, sc.player.eye_height])
		bak("yurur", sc.player.is_physics_processing())
		bak("oda_silindi", not is_instance_valid(o) or o.is_queued_for_deletion())
