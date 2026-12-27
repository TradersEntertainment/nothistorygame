extends Node3D
## Ortak parçaların ekransız sınaması: YerSor.y/bic, AgKes.sec, Savrulan (eski iki döngüyle bire bir), Kadraj (alan kareye girer mi, bakış sınırı), YuruBot (yürür, varır, takılır, E'ye basar).
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/temel_parca.tscn
const YerSor := preload("res://scripts/level/yer_sor.gd")
const AgKes := preload("res://scripts/level/ag_kes.gd")
const Savrulan := preload("res://scripts/level/savrulan.gd")
const Kadraj := preload("res://scripts/level/kadraj.gd")
const YuruBot := preload("res://scripts/player/yuru_bot.gd")
var _n := 0
var _hata := 0


func _b(ad: String, ok: bool, ek: Variant = "") -> void:
	_n += 1
	if not ok:
		_hata += 1
		print("TEMELPARCA KALDI %s %s" % [ad, ek])


func _tepe(x: float, z: float) -> float:
	return x * 0.1 + z


func _tepe_v(p: Vector3) -> Vector3:
	return Vector3(p.x, _tepe(p.x, p.z), p.z)


func _tepe_y(p: Vector3) -> float:
	return p.y + 1.0


func _ready() -> void:
	_yer()
	_ag()
	_savrul()
	_kadraj()
	await _yuru()
	print("TEMELPARCA %s %d sinama, %d hata" % ["PASS" if _hata == 0 else "FAIL", _n, _hata])
	get_tree().quit(0 if _hata == 0 else 1)


func _yer() -> void:
	var p := Vector3(10, 5, 2)
	_b("y (x, z)", is_equal_approx(YerSor.y(self, _tepe, p), 3.0))
	_b("y Vector3 -> Vector3", is_equal_approx(YerSor.y(self, _tepe_v, p), 3.0))
	_b("y Vector3 -> y (yüksekliği görür)", is_equal_approx(YerSor.y(self, _tepe_y, p), 6.0))
	_b("y lambda", is_equal_approx(YerSor.y(self, func(x: float, _z: float) -> float: return x, p), 10.0))
	_b("y bağlı", is_equal_approx(YerSor.y(self, (func(x: float, z: float, ek: float) -> float: return x + z + ek).bind(0.5), p), 12.5))
	_b("y boş: yer yoksa p.y", is_equal_approx(YerSor.y(self, Callable(), p), 5.0))
	_b("y boş: yedek", is_equal_approx(YerSor.y(self, Callable(), p, -4.0), -4.0))
	_b("bic boş", not YerSor.bic(Callable()).is_valid())
	var fener := preload("res://scripts/level/fener_dizisi.gd")      # ordugâhın gece feneri eski biçimle verir (CampDay._illuminate)
	_b("fener direği eski biçim", (fener._yere(self, p, _tepe_v) as Vector3).is_equal_approx(_tepe_v(p)))
	_b("fener direği (x, z)", (fener._yere(self, p, _tepe) as Vector3).is_equal_approx(_tepe_v(p)))
	_b("bic eski biçim", is_equal_approx(YerSor.bic(_tepe_v).call(10.0, 2.0), 3.0))
	var c := Node.new()
	add_child(c)
	YerSor.kur(c, _tepe)
	_b("y bölümün zemini", is_equal_approx(YerSor.y(self, Callable(), p), 3.0))
	_b("ayar bölümden önce", is_equal_approx(YerSor.y(self, _tepe_y, p), 6.0))
	remove_child(c)
	c.free()
	_b("bölüm gidince temiz", not YerSor.zemin.is_valid())


func _ag() -> void:
	var mi := MeshInstance3D.new()
	var bm := SphereMesh.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bm.get_mesh_arrays())
	var mal := StandardMaterial3D.new()
	am.surface_set_material(0, mal)
	mi.mesh = am
	add_child(mi)
	mi.global_position = Vector3(0, 10, 0)
	var ix: PackedInt32Array = am.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var v: PackedVector3Array = am.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	for i in range(0, ix.size(), 3):      # 5. bölümün eski döngüsü
		(b if ((v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0).y > 0.2 else a).append_array([ix[i], ix[i + 1], ix[i + 2]])
	var s := AgKes.sec(mi, func(o: Vector3) -> bool: return o.y > 0.2)
	_b("sec kalan aynı", (s["kalan"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] == a)
	_b("sec giden aynı", (s["giden"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] == b)
	_b("sec malzeme", (s["giden"] as ArrayMesh).surface_get_material(0) == mal)
	_b("sec dünya", (AgKes.sec(mi, func(o: Vector3) -> bool: return o.y > 10.2, true)["giden"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] == b)
	_b("sec boş", AgKes.sec(mi, func(_o: Vector3) -> bool: return false).is_empty())


## Aynı adımlarla eski döngü (karsi_ates._ucur ve sur_yikim._process) ve Savrulan aynı yolu izler
func _savrul() -> void:
	var zemin := func(x: float, z: float) -> float: return 0.05 * x - 0.02 * z
	for tur in 2:
		for i in 20:
			seed(500 + i)
			var hiz := Vector3(randf_range(-3, 3), randf_range(-0.5, 6), randf_range(1, 7))
			var eks := Vector3(randf(), randf(), randf()).normalized()
			var yuk := 0.55 if i % 2 == 0 else 0.08
			var x := Node3D.new()
			var y := Node3D.new()
			add_child(x)
			add_child(y)
			x.position = Vector3(1, 6, 2)
			y.position = x.position
			var ayar := {"zemin": zemin, "eksen": eks, "yuk": yuk, "ses": "", "yatis": Vector2(0.0 if yuk < 0.3 else PI * 0.5, 0.0)}
			if tur == 1:
				ayar = {"zemin": zemin, "eksen": eks, "yuk": yuk, "don": 5.0, "don_sekme": 1.0, "sekme": Vector2(0.35, 0.22), "dur": 4.0}
			Savrulan.at(y, hiz, ayar)
			var s := get_node("Savrulan")
			s.set_process(false)
			var v := hiz
			var don := 6.0
			var bitti := false
			var en := 0.0
			for k in 400:
				if not bitti:
					v.y -= 9.8 / 60.0
					x.position += v / 60.0
					x.rotate(eks, (don if tur == 0 else 5.0) / 60.0)
					var t: float = float(zemin.call(x.position.x, x.position.z)) + yuk
					if x.position.y <= t and v.y < 0.0:
						x.position.y = t
						if tur == 0:
							if v.y > -2.5:
								x.rotation.x = 0.0 if yuk < 0.3 else PI * 0.5
								x.rotation.z = 0.0
								bitti = true
							else:
								v = Vector3(v.x * 0.4, -v.y * 0.25, v.z * 0.4)
								don *= 0.4
						elif v.y < -4.0:
							v = Vector3(v.x * 0.35, -v.y * 0.22, v.z * 0.35)
						else:
							bitti = true
				s.call("_process", 1.0 / 60.0)
				en = maxf(en, x.position.distance_to(y.position) + (x.basis.x - y.basis.x).length())
			_b("savrulan tur %d no %d" % [tur, i], en < 0.001 and bitti and (s.get("_liste") as Array).is_empty(), en)
			x.free()
			y.free()


func _kutu(yer: Vector3, boy: Vector3) -> void:
	var g := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = boy
	c.shape = b
	g.add_child(c)
	add_child(g)
	g.position = yer


## Kamera (0, 0), +z'ye bakar
func _kadraj() -> void:
	var k := Kadraj.kur(Vector3.ZERO, Vector3(0, 0, 10), {"aci": 60.0, "uzak": 300.0, "yakin": 20.0})
	_b("kadraj önde", Kadraj.girer(k, Rect2(-10, 100, 20, 20)))
	_b("kadraj arkada", not Kadraj.girer(k, Rect2(-500, -400, 1000, 350)))
	_b("kadraj arkada ama dibinde", Kadraj.girer(k, Rect2(-10, -40, 20, 25)))
	_b("kadraj uzakta", not Kadraj.girer(k, Rect2(-10, 330, 20, 20)))
	_b("kadraj yanda, açının dışında", not Kadraj.girer(k, Rect2(200, 0, 50, 50)))
	_b("kadraj kenarından giren", Kadraj.girer(k, Rect2(100, 40, 400, 60)))
	_b("kadraj kamerayı içine alan", Kadraj.girer(k, Rect2(-900, -900, 1800, 1800)))
	_b("kadraj boşsa hepsi", Kadraj.girer({}, Rect2(-10, -900, 1, 1)))
	var d := Kadraj.tasi(k, Transform3D(Basis(Vector3.UP, PI), Vector3(30, 0, 418)))
	_b("kadraj dünyaya taşınır", (d["goz"] as Vector2).is_equal_approx(Vector2(30, 418)) and (d["yon"] as Vector2).is_equal_approx(Vector2(0, -1)), d)
	var p := Player.new()
	add_child(p)
	p.rotation.y = 3.0      # ±180 dönüşünün dibinde de şaşmaz
	p.bakis_sinirla(20.0)
	p._yaw(1.0)
	_b("bakış sınırı sol", absf(angle_difference(3.0, p.rotation.y) - deg_to_rad(20.0)) < 0.001, p.rotation.y)
	p._yaw(-3.0)
	_b("bakış sınırı sağ", absf(angle_difference(3.0, p.rotation.y) + deg_to_rad(20.0)) < 0.001, p.rotation.y)
	p.bakis_sinirla(0.0)
	p._yaw(1.0)
	_b("bakış serbest", absf(angle_difference(3.0, p.rotation.y)) > 0.6, p.rotation.y)
	p.free()


func _yuru() -> void:
	_kutu(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	_kutu(Vector3(0, 1, -12), Vector3(8, 2, 0.4))
	var p := Player.new()
	add_child(p)
	p.global_position = Vector3(0, 0.1, 0)
	for k in 20:
		await get_tree().physics_frame
	p.frozen = false
	var sayac := {"bacak": 0, "takilma": 0, "dusme": 0, "sure": 0.0, "yol": 0.0}
	var r: Dictionary = await YuruBot.git(p, Vector3(0, 0, -5), {"bak": Vector3(5, 1.5, -5), "ad": "duz", "etiket": "TEMELPARCAYURU", "sayac": sayac})
	_b("yürüdü, vardı", p.global_position.distance_to(Vector3(0, 0, -5)) < 0.8 and r["takil"] == 0 and r["yol"] > 4.0, [p.global_position, r])
	_b("hedefe döndü", (-p.global_transform.basis.z).dot(Vector3(1, 0, 0)) > 0.95, p.rotation)
	r = await YuruBot.git(p, Vector3(0, 0, -20), {"ad": "duvar", "takil_sn": 1.5, "sayac": sayac})
	_b("duvarda takıldı", r["takil"] == 1 and p.global_position.z > -12.0, [p.global_position, r])
	var n := [0]
	r = await YuruBot.git(p, Vector3(0, 0, 0), {"iptal": func() -> bool:
		n[0] += 1
		return n[0] > 10, "sayac": sayac})
	_b("yarıda kesildi", r["kesik"] and r["sure"] < 0.5, r)
	_b("sayaç", sayac["bacak"] == 3 and sayac["takilma"] == 1 and sayac["yol"] > 8.0, sayac)
	var gor := [0, 0]
	var bak := func() -> void:
		if Input.is_action_pressed("interact"):
			gor[0] += 1
		else:
			gor[1] += 1
	get_tree().physics_frame.connect(bak)
	await YuruBot.bas(p)
	get_tree().physics_frame.disconnect(bak)
	_b("E basıldı ve bırakıldı", gor[0] >= 2 and gor[0] <= 4 and gor[1] >= 5 and not Input.is_action_pressed("interact"), gor)
