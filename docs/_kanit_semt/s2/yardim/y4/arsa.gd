extends Node3D
## --semt-arsa kapısı (kanca-1b-6, yazan S1): semt yapılarının YENİ katı kutuları gerçekten boş yerde mi. ~1 dakika.
##   godot --headless --path . res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1 [--ayrinti=1]
## Her kutunun ayak izi (dönük dikdörtgen) şunlara bakar:
##   ev     bugünkü evle kesişim > 0,3 m² · yol    sokak hücresinin (2 m) ortasını örtüyor · eser   anıtın boş bırakılan çemberinde (bilgi; kapıyı düşürmez)
##   alan   bölümün oynanış alanına giriyor · konma  konma noktasına 6 m'den yakın · su     köşesi denizde ("su": true kayıtlar hariç)
##   yer    aynı kayıttan olmayan başka semt kutusuyla kesişim > 0,3 m² (iç içe iki yeni yapı)
## Son satır: SEMTARSA OZET PASS|FAIL kutu=N ev=0 yol=0 alan=0 konma=0 su=0 yer=0 (anıt çemberinde=N). SEMTCARP silinen=0 degisen=0 ayrıca istenir.
## Neden ayrı liste (doğrulandı): _sehir_dokusu_v2 her eserin çevresini boş bırakır; "gercek_olcu" yazmayan eserde bu, r + 4 m'lik
## tam çemberdir (sokak.gd _taban_kayitlardan). Çemberi küçültmek sokak ağını ve komşu evleri kaydırır; yeni yapı ayrı dizilir.

const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")


func _ready() -> void:
	_kos.call_deferred()


static func _iz(t: Transform3D, b: Vector3) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var p := t * Vector3(q.x * b.x, 0.0, q.y * b.z)
		o.append(Vector2(p.x, p.z))
	return o


static func _kesisim(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var s := 0.0
	for p: PackedVector2Array in Geometry2D.intersect_polygons(a, b):
		var u := 0.0
		for i in p.size():
			u += p[i].cross(p[(i + 1) % p.size()])
		s += absf(u) * 0.5
	return s


func _kos() -> void:
	var dunya := IstDunya.build(self)
	dunya.process_mode = Node.PROCESS_MODE_DISABLED
	var s := IstSehir.active
	var kok := s.get_node_or_null("Semt")
	print("SEMTARSA arsa=%s %s" % [Bayrak.arsa_acik(), Kur.ozet])
	var kutu: Array = []                     # [iz, ad, y0, y1, su]
	if kok != null:
		var suda := {}
		for r: Dictionary in Kur.kayitlar():
			if bool(r.get("su", false)):
				suda[String(r["id"])] = true
		for c: CollisionShape3D in kok.find_children("*", "CollisionShape3D", true, false):
			if not c.shape is BoxShape3D:
				continue
			var b := (c.shape as BoxShape3D).size
			var g := c.get_parent()
			var id := String(g.get_meta("semt_carp", g.name))
			var t := c.global_transform
			kutu.append([_iz(t, b), id, t.origin.y - b.y * 0.5, t.origin.y + b.y * 0.5, suda.has(id) or bool(g.get_meta("su", false))])
	var evler := {}                          # 32 m hücre → [iz]
	for h: Dictionary in s.sokak.houses:
		var dm := IstEvler.dims(int(h["v"]))
		var c: Vector2 = h["c"]
		var iz := _iz(Transform3D(Basis(Vector3.UP, float(h["yaw"])), Vector3(c.x, 0, c.y)), dm)
		_koy(evler, iz, iz)
	var yeni := {}
	for i in kutu.size():
		_koy(yeni, kutu[i][0], i)
	var konma: Array = []
	for p: Array in s.perch_marks():
		var q: Vector3 = p[1]
		konma.append(Vector2(q.x, q.z))
	for q: String in s.quest2:
		var qp: Vector3 = s.quest2[q]["p"]
		konma.append(Vector2(qp.x, qp.z))
	for p: Array in s.perch_marks():
		print("KONMA ", p)
	for q: String in s.quest2:
		print("KONMA2 ", q, " ", s.quest2[q]["p"])
	var say := {"ev": 0, "yol": 0, "eser": 0, "alan": 0, "konma": 0, "su": 0, "yer": 0}
	var bag := []
	for i in kutu.size():
		var iz: PackedVector2Array = kutu[i][0]
		var kt := {}
		for e: PackedVector2Array in _bak(evler, iz):
			if _kesisim(iz, e) > 0.3:
				kt["ev"] = true
		var r := Rect2(iz[0], Vector2.ZERO)
		for q in iz:
			r = r.expand(q)
			if not kutu[i][4] and IstGeo.su(q.x, q.y):
				kt["su"] = true
		var g := IstSokak.G
		var x := floorf((r.position.x - s.sokak.x0) / g) * g + s.sokak.x0 + g * 0.5
		while x < r.end.x:
			var z := floorf((r.position.y - s.sokak.z0) / g) * g + s.sokak.z0 + g * 0.5
			while z < r.end.y:
				if Geometry2D.is_point_in_polygon(Vector2(x, z), iz):
					var h: int = s.sokak.cell(x, z)
					if h == 1:
						kt["yol"] = true
					elif h == 3:
						kt["eser"] = true
				z += g
			x += g
		for a: Rect2 in s.oyun_alanlari():
			if a.intersects(r):
				kt["alan"] = true
		for k: Vector2 in konma:
			var u := 0.0 if Geometry2D.is_point_in_polygon(k, iz) else INF
			for j in 4:
				u = minf(u, k.distance_to(Geometry2D.get_closest_point_to_segment(k, iz[j], iz[(j + 1) % 4])))
			if u < 6.0:
				kt["konma"] = true
		for j: int in _bak(yeni, iz):
			if j > i and kutu[j][1] != kutu[i][1] and minf(kutu[i][3], kutu[j][3]) - maxf(kutu[i][2], kutu[j][2]) > 0.3 and _kesisim(iz, kutu[j][0]) > 0.3:
				kt["yer"] = true
				bag.append("yer %s × %s" % [kutu[i][1], kutu[j][1]])
		for k: String in kt:
			say[k] += 1
			if k != "yer":
				var e := IstGeo.real(iz[0].x, iz[0].y)
				bag.append("%s %s e=%.0f n=%.0f" % [k, kutu[i][1], e.x, e.y])
	var uz := 1 << 30 if "--ayrinti=1" in OS.get_cmdline_user_args() else 20
	if uz == 20:
		bag = bag.filter(func(b: String) -> bool: return not b.begins_with("eser "))
	for b: String in bag.slice(0, uz):
		print("SEMTARSA ", b)
	# "eser" hücresi arsanın kendisidir (boş bırakılan çember): bilgi satırı, kapıyı düşürmez
	var kotu: int = say["ev"] + say["yol"] + say["alan"] + say["konma"] + say["su"] + say["yer"]
	print("SEMTARSA OZET %s kutu=%d ev=%d yol=%d alan=%d konma=%d su=%d yer=%d (anıt çemberinde=%d)" % ["PASS" if kotu == 0 else "FAIL", kutu.size(), say["ev"], say["yol"],
		say["alan"], say["konma"], say["su"], say["yer"], say["eser"]])
	get_tree().quit(0 if kotu == 0 else 1)


static func _koy(d: Dictionary, iz: PackedVector2Array, ne: Variant) -> void:
	for h: Vector2i in _hucre(iz):
		if not d.has(h):
			d[h] = []
		d[h].append(ne)


static func _hucre(iz: PackedVector2Array) -> Array:
	var r := Rect2(iz[0], Vector2.ZERO)
	for q in iz:
		r = r.expand(q)
	var o: Array = []
	for i in range(floori(r.position.x / 32.0), floori(r.end.x / 32.0) + 1):
		for j in range(floori(r.position.y / 32.0), floori(r.end.y / 32.0) + 1):
			o.append(Vector2i(i, j))
	return o


static func _bak(d: Dictionary, iz: PackedVector2Array) -> Array:
	var o: Array = []
	for h: Vector2i in _hucre(iz):
		for n: Variant in d.get(h, []):
			if not n in o:
				o.append(n)
	return o
