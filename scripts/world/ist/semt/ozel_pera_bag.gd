extends RefCounted
## PERA BAĞLARI (y3): Galata surunun kuzeybatısında, Kasımpaşa'ya inen batı yamacı. Beş işaret: taraça taraça bağ, taş bağ kulesi · kuru taş duvar ·
## kızıl sürülmüş toprak · bağcı, çoban ağılı · asma, badem. Eğim: x −250'de 2 m, −160'ta 14 m; taraçalar yamaca dik, her biri ~12 m derin.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Pera bağları"
const PARCA := ["koy_bagevi", "bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_c", "bag_kuru60_yikik", "bag_kuru30_kapi", "bag_kuru_kose", "enkaz_kucuk14_a", "bag_agil75", "bag_dalcit30", "asma_a", "badem_a", "zeytin_a", "cali_a", "ot_a_a", "ot_kuru_a", "gelincik_a", "bostan_kulube",
	"kiyi_dip31_a", "kiyi_dip31_b", "kiyi_ust31", "uskudar_ek_c", "rumeli_merdiven", "esya_sepet_a", "esya_sepet_b", "esya_kup_b", "su_yalak_a", "yol_toprak25_a"]
const GIZLE := ["galata_bag"]          # F1'in düz levhalı bağı (ana kaydın kit parçası gelmedi): aynı katıların üstüne _eski_bag kurar
const X := [-250.0, -238.0, -226.5, -215.0, -203.5, -192.0, -180.5]     # taraça duvarları (alt kenar)
const Z0 := -800.0
const Z1 := -712.0


static func _x(i: int, z: float) -> float:                               # duvar çizgisi yamaçla birlikte dalgalanır
	return float(X[i]) + 2.6 * sin(z * 0.045 + i * 0.7) + 1.2 * sin(z * 0.11 + i)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kz.karsi_temizle(ebeveyn, [[-210, -756, 66], [-140, -830, 50], [-203, -826, 48]])
	var d := Kz.diz(SEMT, 59)
	Kz.boya(ebeveyn, "PeraToprak", Rect2(-262, -812, 104, 112), func(x: float, z: float) -> Array:
		var g := Kz.gur(x, z, 8.0)
		var ic := smoothstep(Z0 - 3.0, Z0 + 1.0, z) * (1.0 - smoothstep(Z1 - 1.0, Z1 + 3.0, z)) * smoothstep(-252.0, -249.0, x) * (1.0 - smoothstep(-172.0, -168.0, x))
		var sira := 0.5 + 0.5 * cos((x - 2.6 * sin(z * 0.045)) * TAU / 2.9)
		var c := Color("6d3f2a").lerp(Color("8f5b3b"), clampf(sira * 0.75 + 0.25 * g, 0.0, 1.0)).lerp(Color("66703a"), clampf(0.3 * Kz.gur(x, z, 3.0) - 0.05, 0.0, 0.4))
		var pat := maxf(Kz.leke(x, z, Vector2(-212, -756), Vector2(60, 2.8)), 0.0)
		return [c.lerp(Color("8d7452"), pat), ic * (0.92 + 0.08 * g)], {"ciplak": 0.75})
	var D := ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_a", "bag_kuru60_c", "bag_kuru60_b", "bag_kuru60_yikik"]
	var babalar: Array = []
	for i in X.size():
		for y: Array in [[Z0, -758.6], [-753.4, Z1]]:        # patika (z −756) her duvarda kapı aralığı bırakır
			var L: Array = []
			var n := 7
			for k in n + 1:
				var z: float = lerpf(float(y[0]) + (2.2 if y[0] == Z0 else 0.0), y[1], float(k) / n)
				L.append(Vector2(_x(i, z), z))
			var kim := "PeraTaraca"
			d.duvar(L, D, 6.0, {"kimlik": kim})
			# açık uçlar: patika yanında taş babalar, yan duvara değen uçta moloz
			for u: Vector2 in [L[0], L[n]]:
				if absf(u.y + 756.0) < 4.0:
					var uy := u + Vector2(0, 0.25 if u.y < -756.0 else -0.25)
					Kz.kuru_baba(d, babalar, uy, i * 83.0 + (7.0 if u.y < -756.0 else 0.0), kim, 1.2 + 0.08 * sin(i * 2.0))
				else:
					d.koy("enkaz_kucuk14_a", u.x, u.y, i * 50.0, {"egik": true, "olcek": 1.1})
		# asma sıraları: taraçada üç sıra, duvara koşut
		var son := float(X[i + 1]) if i + 1 < X.size() else -170.0
		var ns := 3
		for s in ns:
			var z: float = Z0 + 3.0 + d.r.randf()
			while z < Z1 - 2.0:
				if absf(z + 756.0) > 3.2 and d.r.randf() > 0.07:
					var xx := _x(i, z) + 3.0 + s * 2.9
					if xx < son + 2.4 * sin(z * 0.045 + (i + 1) * 0.7) - 1.6 and not (xx > -178.0 and z < -761.0):
						d.koy("asma_a" if (floori(xx / 12.0) + floori(z / 12.0)) % 2 == 0 else "asma_b", xx, z, 90.0 + d.r.randf_range(-6, 6), {"olcek": Vector3(0.62, d.r.randf_range(0.46, 0.56), 0.36), "dy": -0.06, "ton": d.r.randf_range(0.25, 0.85)})
				z += 3.55
	Kz.yay(ebeveyn, "PeraBaba", [Kz.kuru_baba_ag()], babalar, {"uz2": 260.0})
	# yan duvarlar, kapı
	d.duvar([Vector2(-251, Z0), Vector2(-236, Z0 - 1), Vector2(-214, Z0 - 0.5), Vector2(-196, Z0 - 1), Vector2(-176, Z0)], D, 6.0, {"kimlik": "PeraTaraca"})
	d.duvar([Vector2(-251, Z1), Vector2(-236, Z1 + 1), Vector2(-214, Z1 + 0.5), Vector2(-192, Z1 + 1), Vector2(-172, Z1)], D, 6.0, {"kimlik": "PeraTaraca"})
	d.koy("bag_kuru30_kapi", _x(0, -756.0), -756.0, 90.0)
	# taş bağ kulesi: üst taraçada, köşede; merdiven, sundurma
	var t := Vector2(-174.5, -748.0)
	var y0: float = d.h(t.x, t.y) - 0.3
	d.tas_duvar([t + Vector2(-2.3, -2.3), t + Vector2(2.3, -2.3), t + Vector2(2.3, 2.3), t + Vector2(-2.3, 2.3), t + Vector2(-2.3, -2.3)], 7.2, 0.6, {"y": y0})
	for a: Vector2 in [Vector2(-2.2, -2.2), Vector2(2.2, -2.2), Vector2(2.2, 2.2), Vector2(-2.2, 2.2)]:
		d.tas_duvar([t + a + Vector2(-0.6, 0), t + a + Vector2(0.6, 0)], 0.9, 0.9, {"y": y0 + 7.2, "carp": "yok"})
	var dos: Array = []
	for i in 12:
		dos.append(Transform3D(Basis.IDENTITY, Vector3(t.x, y0 + 6.7, t.y - 2.2 + i * 0.4)))
	Kz.yay(ebeveyn, "BagKuleDam", [Kz.kiris(5.4, 0.38, 0.2)], dos, {"uz2": 300.0})
	d.koy("rumeli_merdiven", t.x - 2.75, t.y + 0.9, 270.0, {"y": y0 + 0.1, "olcek": Vector3(1.0, 0.82, 1.0)})
	d.koy("bostan_kulube", -171.0, -760.5, 280.0, {"carp": "ekle", "otur": "min"})
	# çoban ağılı ve açık kır: bağın kuzeyi
	d.koy("bag_agil75", -196.0, -826.0, 200.0, {"carp": "ekle", "otur": "min", "olcek": 1.3})
	d.duvar([Vector2(-222, -822), Vector2(-216, -838), Vector2(-198, -844), Vector2(-182, -838), Vector2(-178, -824)], D, 6.0)
	Kz.hayvan(ebeveyn, "koyun", [[-204, -830, 30], [-202, -833, 80], [-206, -834, 200], [-199, -836, 310], [-208, -829, 140], [-194, -834, 250], [-212, -832, 10], [-190, -832, 60], [-201, -828, 170]], {"poz": "otla"})
	Kz.hayvan(ebeveyn, "keci", [[-187, -829, 100], [-214, -826, 220]], {"poz": "dur"})
	for p: Array in [["badem", -248, -806, 1.0], ["badem", -226, -757.5, 0.9], ["badem", -203, -754, 1.0], ["badem", -186, -770, 1.0], ["badem", -178, -728, 1.1], ["badem", -243, -722, 0.9], ["badem", -168, -738, 1.05], ["zeytin", -164, -752, 1.0], ["zeytin", -258, -770, 1.0],
			["zeytin", -170, -806, 1.0], ["badem", -190, -808, 1.0], ["zeytin", -224, -845, 1.1], ["badem", -176, -846, 1.0], ["badem", -258, -735, 1.0]]:
		d.bitki(p[0], p[1], p[2], {"olcek": p[3]})
	d.serp(["ot_a", "ot_kuru", "gelincik", "ot_c"], -210.0, -756.0, 50.0, 260, 1.3)
	d.serp(["ot_a", "ot_kuru", "cali", "ot_b"], -200.0, -835.0, 30.0, 80, 1.5)
	for p: Array in [["esya_sepet_a", -218.0, -755.2], ["esya_sepet_b", -219.2, -757.0], ["esya_kup_b", -172.6, -756.6], ["esya_sepet_a", -172.0, -751.6], ["esya_sepet_a", -195.0, -756.8]]:
		d.koy(p[0], p[1], p[2], 40.0)
	_eski_bag(ebeveyn, d)
	Kz.hafiflet(ebeveyn, d, {"asma_a": [8.0, 36.0, 420.0, 12.0], "asma_b": [8.0, 36.0, 420.0, 12.0]})
	d.bitir(ebeveyn)


## F1'in "galata_bag"ı (sur dışında üç basamaklı bağ): katı basamakları, kulübesi ve konma noktası yerinde durur; üstüne aynı ölçüde kızıl
## bağ toprağı, kuru duvar, asma ve bağ evi gelir
static func _eski_bag(e: Node3D, d: RefCounted) -> void:
	var w: Object = Kz.dunya(e)
	if w == null or IstSehir.active == null:
		return
	for it: Dictionary in IstSehir.active.get("items"):
		if String(it["id"]) != "galata_bag":
			continue
		var o: Vector3 = (it["pos"] as Vector3) - Kz.kay()
		var b := Basis(Vector3.UP, float(it["yaw"]))
		var don := rad_to_deg(float(it["yaw"]))
		var W := maxf(50.0 * float(it["k"]), 30.0)
		var D := maxf(40.0 * float(it["k"]), 26.0)
		var v := PackedVector3Array()
		var nr := PackedVector3Array()
		var cl := PackedColorArray()
		var ix := PackedInt32Array()
		var nx := ceili(W / 1.0)
		var nz := ceili(D / 3.0 / 0.8)
		for t in 3:
			var z1 := D * 0.5 - t * D / 3.0
			var bas := v.size()
			for j in nz + 1:
				for i in nx + 1:
					var p := o + b * Vector3(-W * 0.5 + W * i / nx, 0.4 * (t + 1) + 0.015, z1 - D / 3.0 * j / nz)
					var g := Kz.gur(p.x, p.z, 7.0)
					v.append(p + Kz.kay())
					nr.append(Vector3.UP)
					var c := Color("6d3f2a").lerp(Color("8f5b3b"), clampf(0.55 + 0.45 * g + 0.25 * float(j % 2), 0.0, 1.0)).lerp(Color("66703a"), clampf(0.45 * Kz.gur(p.x, p.z, 3.0), 0.0, 0.45))
					c.a = 0.3
					cl.append(c)
			for j in nz:
				for i in nx:
					var q := bas + j * (nx + 1) + i
					for k: int in [q, q + nx + 1, q + 1, q + 1, q + nx + 1, q + nx + 2]:
						ix.append(k)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nr
		arr[Mesh.ARRAY_COLOR] = cl
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "EskiBagToprak"
		mi.mesh = m
		mi.material_override = w._zemin_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for a: String in ["no_walk", "no_bake", "birlik_yok"]:
			mi.set_meta(a, true)
		e.add_child(mi)
		var yer := func(x: float, z: float) -> Vector2:
			var p := o + b * Vector3(x, 0, z)
			return Vector2(p.x, p.z)
		# çevre duvarı (basamakların dik yüzünü örter; önde orta açık: çıkış yeri), iki iç basamağın alçak taş dizisi
		var hx := W * 0.5
		var hz := D * 0.5
		var DV := ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_c"]
		for L: Array in [[[-1.9, hz], [-hx, hz], [-hx, 0.0], [-hx, -hz], [0.0, -hz], [hx, -hz], [hx, 0.0], [hx, hz], [1.9, hz]]]:
			d.duvar(L.map(func(q: Array) -> Vector2: return yer.call(q[0], q[1])), DV, 6.0, {"kimlik": "EskiBag"})
		var sira: Array = []
		for t in 2:
			var n := ceili(W / 5.4)
			for i in n:
				var p := o + b * Vector3(-hx + W * (i + 0.5) / n, 0.4 * (t + 1) - 0.12, hz - (t + 1) * D / 3.0 + 0.12)
				sira.append(Transform3D(b * Basis.from_scale(Vector3(W / n / 5.9, 0.44, 0.62)), p))
		Kz.yay(e, "EskiBagSira", [Kz.Kit.ag("bag_kuru60_b", 0), Kz.Kit.ag("bag_kuru60_b", 1)], sira, {"uz": 24.0, "uz2": 260.0})
		var kx := W * 0.32
		var kz := -D * 0.2
		for t in 3:
			var zc := hz - D / 6.0 - t * D / 3.0
			for s: float in [-1.0, 1.0]:
				var x := -hx + 3.0
				while x < hx - 2.0:
					var p: Vector2 = yer.call(x, zc + s * D / 13.0)
					if Vector2(x - kx, zc + s * D / 13.0 - kz).length() > 5.6:
						d.koy("asma_a" if (floori(p.x / 12.0) + floori(p.y / 12.0)) % 2 == 0 else "asma_b", p.x, p.y, don + d.r.randf_range(-5, 5), {"olcek": Vector3(0.62, d.r.randf_range(0.46, 0.56), 0.36), "y": o.y + 0.4 * (t + 1) - 0.06, "ton": d.r.randf_range(0.25, 0.85)})
					x += 3.6
		var ev: Vector2 = yer.call(kx, kz)
		d.koy("koy_bagevi", ev.x, ev.y, don + 180.0, {"y": o.y + 1.2, "olcek": 0.72})
		for q: Array in [["esya_sepet_a", -3.4, 1.5], ["esya_kup_b", -3.9, 0.3], ["esya_sepet_b", -3.0, 2.4]]:
			var p: Vector2 = yer.call(kx + float(q[1]), kz + float(q[2]))
			d.koy(q[0], p.x, p.y, 30.0, {"y": o.y + 1.2})
		for i in 4:
			var p: Vector2 = yer.call(-W * 0.4 + i * W * 0.25, -D * 0.35 + (i % 2) * 2.0)
			if p.distance_to(ev) > 4.5:
				d.koy("zeytin_a" if i % 2 == 0 else "zeytin_b", p.x, p.y, i * 77.0, {"y": o.y + 1.15, "olcek": 0.8})
