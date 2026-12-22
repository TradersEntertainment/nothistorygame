extends "res://tests/_ist/ist3d_tezgah.gd"
## IST3DYUZ (ŞARTNAME §6.3): 0,25 m ızgarada ışınla görünen yüz − çarpışma yüzü (dışarı +). Sınırlar: sur ve kapı −6…+1 cm, yürünen yüz −3…+1 cm,
## ev dışarı ≤ 15 cm; kapı boşluğunda oyuncu boyuna (y ≤ 2,2) giren ağ köşesi 0. Kapı tonozu ve odası çarpışmadan geride kalabilir ("geride" sayılır).
##   godot --headless --path . res://tests/_ist/ist3d_yuz.tscn -- --ist3d=cadde [--ist3d-ara] [dok=DOSYA]
## Ayrı yazılan, sınırı şartnamedeki yapıdan gelen yüzeyler: kule nişi (P2 İş B: "gerçek derinlikte"), silme kuşakları (y 12,25 ve 18,5'in üstü) ve ev saçağı (duvar yüzü değil;
## oyuncunun 3 m'den çok üstünde, bugünkü saçak kadar: ≤ 55 cm). Bölgedeki görünmez sınır kutuları (yan aralık, eskiden de çizimsiz) ev yüzü sayılmaz.
## Yürünen yüzde çarpışma basamağının kenarı: nokta sınır dışıysa 12 cm çevresindeki çarpışma yüksekliklerine bakılır; görünen yüz onların arasındaysa
## (yuvarlanmış kenar, yayılmış toprak) sayılmaz, "kenar=" diye yazılır.
## Kit ağları yalnız bu sınamada, ayrı katmanlarda çarpışma gövdesi olur (k0). Yürünen yüz: tests/_ist/ist3d_zemin.res (yalnız zemin parçaları; moloz, ot, taş değil).
## Satır: IST3DYUZ <yüzey> n=… icinde=%… disari=N (en çok … cm) geride=N (en çok … cm) bosluk=N · IST3DYUZ OZET PASS|FAIL
const ADIM := 0.25
const SUR := 1 << 20
const EV := 1 << 21
const ZEMIN := 1 << 22
var uzay: PhysicsDirectSpaceState3D
var kotu := 0
var dok: PackedStringArray = []


func _is() -> void:
	if kit == null:
		print("IST3DYUZ OZET FAIL kit kurulmadı")
		return
	var kap: Array = []
	var k0lar := {}
	for n: MeshInstance3D in kit.find_children("*_k0", "MeshInstance3D", true, false):
		k0lar[String(n.name).trim_suffix("_k0")] = true
	for n: MeshInstance3D in kit.find_children("*", "MeshInstance3D", true, false):
		var ad := String(n.name)
		var gr := String(n.get_meta("ist3d", ""))
		if (ad.ends_with("_k1") and k0lar.has(ad.trim_suffix("_k1"))) or ad.ends_with("_k2") or n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or ad.contains("temas") or ad.contains("_iz") or ad.contains("sancak"):
			continue
		if gr in ["sur", "kapi"]:
			_govde(n.mesh, SUR)
			kap.append(n)
		elif gr == "ev":
			_govde(n.mesh, EV)
	_govde(load("res://tests/_ist/ist3d_zemin.res"), ZEMIN)
	for i in 5:
		await get_tree().physics_frame
	uzay = get_world_3d().direct_space_state
	# 1) iki duvar kolu ve kulelerin şehir yüzü: −z'den +z'ye
	var a := {}
	var nis := {}
	var sil := {}
	for ix in range(-119, 120):
		for iy in range(1, 92):
			var x := ix * ADIM + 0.07                     # tam köşe çizgisine denk gelmesin (|x| 17,00)
			var y := iy * ADIM
			if absf(x) < 3.4 and y < 6.0:
				continue                                  # kapı gözü ayrı bakılır
			_olc(sil if (y > 18.5 and y < 19.62) or (y > 12.1 and y < 12.4) else (nis if absf(absf(x) - 10.1) < 1.15 and y < 3.3 else a), Vector3(x, y, -5.4), Vector3(0, 0, 1), 2.0, SUR)
	var yuva := {"n": 0, "liste": []}                    # mazgal, pencere ve örülü pencere yuvası: elin yetişmediği yerde (y > 5) gerçek derinlik ≤ 50 cm
	var duz: Array = []
	for q: Array in a["liste"]:
		if q[1].y > 5.0 and q[0] < -0.065 and q[0] > -8.0:
			yuva["n"] += 1
			yuva["liste"].append(q)
		else:
			duz.append(q)
	a["liste"] = duz
	a["n"] = duz.size()
	_yaz("sur_yuz", a, 0.01, -0.06)
	_yaz("mazgal_yuvasi", yuva, 0.01, -0.50)
	_yaz("kule_nisi", nis, 0.01, -0.60)
	# 2) kulelerin kapı arasına bakan yan yüzleri (kapı üstünden yukarı)
	a = {}
	for iz in range(-13, 21):
		for iy in range(57, 92):
			for s: float in [-1.0, 1.0]:
				_olc(sil if iy * ADIM > 18.5 and iy * ADIM < 19.62 else a, Vector3(0, iy * ADIM, iz * ADIM), Vector3(s, 0, 0), 4.0, SUR)
	_yaz("kule_yan", a, 0.01, -0.06)
	_yaz("kule_silmesi", sil, 0.55, -0.06)
	# 3) kapı gözü, oda ve koridor yan duvarları (oyuncu boyu; üstü kemer ve tonoz)
	a = {}
	for iz in range(-15, 74):
		for iy in range(1, 9):
			for s: float in [-1.0, 1.0]:
				_olc(a, Vector3(0, iy * ADIM, iz * ADIM), Vector3(s, 0, 0), 4.5, SUR)
	_yaz("kapi_ic", a, 0.01, -INF)
	# 4) yürünen yüz
	a = {}
	for iz in range(-135, 75):
		for ix in range(-17, 18):
			if iz > -16 and absf(ix * ADIM) > 2.4:
				continue
			_olc(a, Vector3(ix * ADIM + 0.03, 1.2, iz * ADIM + 0.03), Vector3(0, -1, 0), 1.6, ZEMIN, 0.12 if iz < 64 else 0.20)      # dış kapının eşiği (z ≥ 16) çarpışmada 0,17
	_yaz("zemin", a, 0.01, -0.03)
	# 5) evler: caddeden iki yana
	a = {}
	sil = {}
	for iz in range(-135, -21):
		for iy in range(1, 34):
			for s: float in [-1.0, 1.0]:
				_olc(sil if iy * ADIM > 5.9 else a, Vector3(s * 2.0, iy * ADIM, iz * ADIM), Vector3(s, 0, 0), 9.0, EV)
	_yaz("ev", a, 0.15, -INF)
	_yaz("ev_sacagi", sil, 0.55, -INF)
	# 6) kapı boşluğuna giren köşe
	var n := 0
	var en := 0.0
	var agda := {}
	for m: MeshInstance3D in kap:
		for v: Vector3 in m.global_transform * (m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if absf(v.x) < 3.4 and v.y > 0.01 and v.y <= 2.2 and v.z > -4.0 and v.z < 18.5:
				var t := -INF
				for o: Vector3 in [Vector3.ZERO, Vector3(0.02, 0, 0), Vector3(-0.02, 0, 0), Vector3(0, 0, 0.02), Vector3(0, 0, -0.02), Vector3(0, 0, 0.17), Vector3(0, 0, -0.17)]:
					var tt := _isin(Vector3(v.x, 1.2, v.z) + o, Vector3(0, -1, 0), 1.6, 1)
					if not tt.is_empty():
						t = maxf(t, tt["position"].y)
				if v.y <= t + (0.11 if m.name.begins_with("kapi_koridor") else 0.0155):
					continue                              # yürünen yüzün kendisi (eşik taşı) ve şartnamenin istediği "geçitteki küçük taşlar" (yumruk boyu, ≤ 11 cm)
				var s := 1.0 if v.x >= 0.0 else -1.0
				var h := {}                               # çarpışma kutusunun kenarı: 6 cm yanındaki de sayılır (en yakın yüz)
				for dz: float in [0.0, 0.06, -0.06]:
					var hh := _isin(Vector3(0, maxf(v.y, 0.4), v.z + dz), Vector3(s, 0, 0), 4.5, 1)
					if not hh.is_empty() and (h.is_empty() or absf(hh["position"].x) < absf(h["position"].x)):
						h = hh
				if not h.is_empty() and absf(h["position"].x) - absf(v.x) > 0.01:
					n += 1
					var cm := 100.0 * (absf(h["position"].x) - absf(v.x))
					agda[m.name] = [int(agda.get(m.name, [0, 0.0])[0]) + 1, maxf(agda.get(m.name, [0, 0.0])[1], cm)]
					if n % 40 == 1:
						dok.append("bosluk_ornek %s %.3v taban=%.3f" % [m.name, v, t])
					if absf(h["position"].x) - absf(v.x) > en:
						en = absf(h["position"].x) - absf(v.x)
						dok.append("bosluk %s %.3v %.3f" % [m.name, v, en])
	kotu += n
	print("IST3DYUZ kapi_boslugu kose=%d en_cok_cm=%.1f %s" % [n, en * 100.0, agda])
	print("IST3DYUZ OZET %s kotu=%d" % ["PASS" if kotu == 0 else "FAIL", kotu])
	if arg.has("dok"):
		var f := FileAccess.open(arg["dok"], FileAccess.WRITE)
		f.store_string("\n".join(dok))


func _govde(m: Mesh, katman: int) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = katman
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = m.create_trimesh_shape()
	b.add_child(c)
	_stage.add_child(b)


func _isin(o: Vector3, y: Vector3, boy: float, katman: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(o, o + y * boy, katman)
	q.hit_from_inside = false
	return uzay.intersect_ray(q)


## ust: çarpışma bu yükseklikten yukarıdaysa (moloz, eşya kutusu) nokta sayılmaz
func _olc(a: Dictionary, o: Vector3, y: Vector3, boy: float, katman: int, ust := INF) -> void:
	var c := _isin(o, y, boy, 1)
	if not c.is_empty() and (c["collider"] as Node).has_meta("no_climb") and (c["collider"] as Node).get_child(0) is MeshInstance3D and not ((c["collider"] as Node).get_child(0) as Node3D).visible:
		return                                            # görünmez sınır kutusu
	if c.is_empty() or absf((c["normal"] as Vector3).dot(y)) < 0.9 or c["position"].y > ust:
		return
	var k := _isin(o, y, boy, katman)
	a["n"] = int(a.get("n", 0)) + 1
	if k.is_empty():
		a["bosluk"] = int(a.get("bosluk", 0)) + 1
		(a.get_or_add("liste", []) as Array).append([-9.0, c["position"]])
		return
	var fark := ((c["position"] as Vector3) - (k["position"] as Vector3)).dot(y)
	if katman == ZEMIN and (fark > 0.0105 or fark < -0.0305):
		var en_ust: float = c["position"].y
		var en_alt: float = en_ust
		for i in 8:
			var h := _isin(o + Vector3(0.12, 0, 0).rotated(Vector3.UP, i * PI / 4.0), y, boy, 1)
			if not h.is_empty():
				en_ust = maxf(en_ust, h["position"].y)
				en_alt = minf(en_alt, h["position"].y)
		if en_ust - en_alt > 0.03 and k["position"].y <= en_ust + 0.01 and k["position"].y >= en_alt - 0.03:
			a["kenar"] = int(a.get("kenar", 0)) + 1
			return
	(a.get_or_add("liste", []) as Array).append([((c["position"] as Vector3) - (k["position"] as Vector3)).dot(y), c["position"]])


func _yaz(ad: String, a: Dictionary, ust: float, alt: float) -> void:
	var dis := 0
	var ger := 0
	var en := -INF
	var en_g := 0.0
	var yer := Vector3.ZERO
	for q: Array in a.get("liste", []):
		if q[0] > ust + 0.0005:
			dis += 1
			dok.append("%s %+.3f %.2v" % [ad, q[0], q[1]])
		elif q[0] < alt - 0.0005 and q[0] > -8.0:
			ger += 1
			en_g = minf(en_g, q[0])
			dok.append("%s %+.3f %.2v" % [ad, q[0], q[1]])
		elif q[0] < -8.0:
			dok.append("%s BOSLUK %.2v" % [ad, q[1]])
		if q[0] > en:
			en = q[0]
			yer = q[1]
	kotu += dis
	if ad == "zemin":
		kotu += ger + int(a.get("bosluk", 0))
	var n := maxi(1, int(a.get("n", 0)))
	print("IST3DYUZ %s n=%d icinde=%%%.1f disari=%d en_cok_cm=%+.1f (%.2v) geride=%d en_cok_cm=%+.1f bosluk=%d kenar=%d" % [ad, n, 100.0 * (n - dis - ger - int(a.get("bosluk", 0))) / n, dis, en * 100.0, yer, ger, en_g * 100.0, int(a.get("bosluk", 0)), int(a.get("kenar", 0))])
