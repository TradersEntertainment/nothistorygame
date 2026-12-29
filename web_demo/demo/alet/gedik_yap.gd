extends SceneTree
## GEDİK ÜRETİCİSİ: surun vurulan dilimini parça parça örer → pismis/gedik_0..3.scn. Tanımdan ("saha" → "sur", "gedik_yari_en"; ölçüler "yikinti").
##   godot --headless --path <proje> -s alet/gedik_yap.gd        (elle koşulur, yapımda koşmaz; sonra yap.sh yükseltiyi yeniler)
## Dilim bir kafestir; kafes düğümleri gürültüyle kaydırılır (yüz ve kenarlar yerinde kalır), hücreler taş öbeklerine bölünür. Her öbeğin hangi
## atışta düştüğü bellidir. Çıkan sahnede:
##   "Duvar"  o aşamada ayakta kalan gövde (kırık yüzleri dişli)     "Kirik"  kırık yüzlere oturmuş taşlar
##   "Yigin"  moloz yığını (Zemin + Taslar); taşlar indikçe büyütülür   "Parca"  bu aşamaya geçerken düşen öbekler (duruşlarında, gizli)
## Öbek ağları dünya yerindedir: sur.gdshader dokuyu köşenin kendi yerinden alır, bu yüzden duran parça duvarda hiç belli olmaz, düşerken de
## dokusu üstünde gider.

const SUR := "res://pismis/malz/sur.res"
const YIK := "res://pismis/malz/yikinti.res"
const SIK := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
const TON := Color(0.8863, 0.8549, 0.7882)

var a: Dictionary                      # tanım: saha.yikinti
var s: Dictionary                      # tanım: saha.sur
var W := 4.0
var X := PackedFloat32Array()
var Y := PackedFloat32Array()
var Z := PackedFloat32Array()
var nx: int
var ny: int
var nz: int
var govde: int                         # bu satırdan yukarısı korkuluk
var dugum := PackedVector3Array()
var dolu := PackedByteArray()          # baştaki doluluk
var obek := PackedInt32Array()         # hücre → öbek
var dusus: Array[int] = []             # öbek → kaçıncı atışta düşer (0: hiç)
var g: Array[FastNoiseLite] = [FastNoiseLite.new(), FastNoiseLite.new(), FastNoiseLite.new()]
var rng := RandomNumberGenerator.new()
var yuk: Dictionary
var yb: PackedByteArray


func _init() -> void:
	for ad in DirAccess.get_files_at("res://tanim"):
		var t: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tanim/" + ad)) if ad.ends_with(".json") else null
		if t is Dictionary and t.has("saha") and (t["saha"] as Dictionary).has("yikinti"):
			_kur(t["saha"])
	quit()


func _kur(saha: Dictionary) -> void:
	a = saha["yikinti"]
	s = saha["sur"]
	W = saha["gedik_yari_en"]
	yuk = JSON.parse_string(FileAccess.get_file_as_string("res://pismis/yukselti.json"))
	yb = FileAccess.get_file_as_bytes("res://pismis/yukselti.bin")
	rng.seed = int(a.get("tohum", 3))
	for i in 3:
		g[i].seed = 11 + i
		g[i].frequency = 0.55
		g[i].fractal_octaves = 2
	_kafes()
	_obekle()
	_suru_oy()
	for k in 4:
		var kok := Node3D.new()
		kok.name = "Gedik%d" % k
		var dv := _duvar(func(c: int) -> bool: return dolu[c] and (dusus[obek[c]] == 0 or dusus[obek[c]] > k))
		_ekle(kok, kok, dv[0], "Duvar", load(SUR), [dv[1], load(YIK)])
		if k > 0:
			_kirik_taslar(kok, k)
			_yigin(kok, k)
			var p := Node3D.new()
			p.name = "Parca"
			p.visible = false
			kok.add_child(p)
			p.owner = kok
			var n := 0
			for o in dusus.size():
				if dusus[o] == k:
					dv = _duvar(func(c: int) -> bool: return dolu[c] and obek[c] == o, true)
					_ekle(p, kok, dv[0], "P%d" % n, load(SUR), [dv[1], load(YIK)])
					n += 1
			print("GEDIK %d: dusen obek %d" % [k, n])
		var sc := PackedScene.new()
		sc.pack(kok)
		var h := ResourceSaver.save(sc, "res://pismis/gedik_%d.scn" % k, ResourceSaver.FLAG_COMPRESS)
		var uc := 0
		for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
			for y in m.mesh.get_surface_count():
				uc += (m.mesh as ArrayMesh).surface_get_array_index_len(y) / 3
		print("GEDIK %d yazildi hata=%d ucgen=%d %d KB" % [k, h, uc, FileAccess.get_file_as_bytes("res://pismis/gedik_%d.scn" % k).size() / 1024])
		kok.free()
	FileAccess.open("res://pismis/yukselti.bin", FileAccess.WRITE).store_buffer(yb)


## Pişmiş surun kendi içinde bu dilimde kalan yüzleri (son gediğin basamaklı dibi ve iki yanın dümdüz kesiği) çıkarılır: yerlerini kafes tutar.
## Köşe verisine dokunulmaz, yalnız üçgenler söndürülür; ikinci koşuda bir şey değiştirmez.
func _suru_oy() -> void:
	var yol := "res://pismis/sur.scn"
	var kok: Node = (load(yol) as PackedScene).instantiate()
	var n := 0
	for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		var y: Array = mi.mesh.get("_surfaces")
		var degis := false
		for q in y.size():
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(q)[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = mi.mesh.surface_get_arrays(q)[Mesh.ARRAY_INDEX]
			var b: PackedByteArray = y[q]["index_data"]
			var en := b.size() / ix.size()
			for i in range(0, ix.size(), 3):
				if ix[i] == ix[i + 1]:
					continue
				var ic := true
				for e in 3:
					var p := v[ix[i + e]]
					ic = ic and absf(p.x) < W + 0.01 and p.z > Z[0] - 0.05 and p.z < Z[nz] + 0.05 and p.y < Y[govde] + 0.05 and p.y > float(a["dip"]) - 0.6
				if ic:
					n += 1
					degis = true
					for e in [1, 2]:
						if en == 2:
							b.encode_u16((i + e) * 2, ix[i])
						else:
							b.encode_u32((i + e) * 4, ix[i])
			y[q]["index_data"] = b
		if degis:
			mi.mesh.set("_surfaces", y)
	if n > 0:
		var sc := PackedScene.new()
		sc.pack(kok)
		print("SUR: %d ucgen cikti, hata=%d" % [n, ResourceSaver.save(sc, yol, ResourceSaver.FLAG_COMPRESS)])
	kok.free()


## o: {"v", "n", "c", "uv", ("uv2")} · ek: aynı ağın ikinci yüzeyi [sözlük, malzeme]
func _ekle(ust: Node, kok: Node, o: Dictionary, ad: String, m: Material, ek: Array = []) -> void:
	var am := ArrayMesh.new()
	for q: Array in [[o, m]] + ([ek] if not ek.is_empty() else []):
		if (q[0]["v"] as PackedVector3Array).is_empty():
			continue
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _dizi(q[0]), [], {}, SIK)
		am.surface_set_material(am.get_surface_count() - 1, q[1])
	if am.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	mi.owner = kok


func _dizi(o: Dictionary) -> Array:
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = o["v"]
	d[Mesh.ARRAY_NORMAL] = o["n"]
	d[Mesh.ARRAY_COLOR] = o["c"]
	d[Mesh.ARRAY_TEX_UV] = o["uv"]
	var tn := PackedFloat32Array()
	tn.resize(o["v"].size() * 4)
	for i in o["v"].size():
		var n: Vector3 = o["n"][i]
		var t := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		tn[i * 4] = t.x
		tn[i * 4 + 1] = t.y
		tn[i * 4 + 2] = t.z
		tn[i * 4 + 3] = 1.0
	d[Mesh.ARRAY_TANGENT] = tn
	if o.has("uv2") and not o["uv2"].is_empty():
		d[Mesh.ARRAY_TEX_UV2] = o["uv2"]
	var st := SurfaceTool.new()      # ortak köşeler birleşir (dosya küçülür)
	st.create_from_arrays(d)
	st.index()
	return st.commit_to_arrays()


# ------------------------------------------------------------------ kafes ve öbekler
func _kafes() -> void:
	var adim: float = a["kafes"]
	nx = int(round(2.0 * W / adim))
	for i in nx + 1:
		X.append(-W + 2.0 * W * i / nx)
	var h: float = s["dis_h"]
	var dip: float = a["dip"]
	govde = int(round((h - dip) / adim))
	for j in govde + 1:
		Y.append(lerpf(dip, h, j / float(govde)))
	for y: float in a["korkuluk"]:
		Y.append(y)
	ny = Y.size() - 1
	for z: float in a["derin"]:
		Z.append(z)
	nz = Z.size() - 1
	for j in ny + 1:
		for k in nz + 1:
			for i in nx + 1:
				var p := Vector3(X[i], Y[j], Z[k])
				var d := Vector3(g[0].get_noise_3dv(p * 1.7), g[1].get_noise_3dv(p * 1.7), g[2].get_noise_3dv(p * 1.7)) * 0.30 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.075
				d = d.clamp(Vector3.ONE * -0.2, Vector3.ONE * 0.2)
				if i == 0 or i == nx:
					d.x = 0.0
				if k == 0 or k == nz:
					d.z = 0.0
				if j == 0 or j >= govde:
					d = Vector3.ZERO
				dugum.append(p + d)
	for j in ny:
		for k in nz:
			for i in nx:
				var d := true
				if j >= govde:
					d = k == 0 or k == nz - 1
					if j == ny - 1:      # diş: bir metre dolu, bir metre boş
						d = d and int(floor(X[i] + W + 0.01)) % 2 == 0
				dolu.append(1 if d else 0)


func _h(i: int, j: int, k: int) -> int:
	return (j * nz + k) * nx + i


func _d(i: int, j: int, k: int) -> Vector3:
	return dugum[(j * (nz + 1) + k) * (nx + 1) + i]


## O aşamada ayakta kalan yükseklik; x: gediğin ortasından
func kalan(x: float, k: int) -> float:
	return Yikim.profil(a["asama"][k - 1], x, s["dis_h"])


func _obekle() -> void:
	obek.resize(dolu.size())
	obek.fill(-1)
	var on: int = a["on_kat"]      # ön yaprağın kafes kalınlığı
	for yap: Array in [[nz - on, nz, [2, 1, 2, 2, 1, 2], 2, 4], [0, nz - on, [3, 2, 2, 3], 2, 3]]:      # [k0, k1, sıra boyları, en az en, en çok en]
		var j := 0
		var sr := 0
		while j < govde:
			var bj := mini(yap[2][sr % (yap[2] as Array).size()], govde - j)
			sr += 1
			var i := 0
			var ilk := rng.randi_range(1, 2)      # sıralar şaşırtmalı
			while i < nx:
				var bi: int = ilk if i == 0 else rng.randi_range(yap[3], yap[4])
				bi = mini(bi, nx - i)
				if nx - i - bi == 1:
					bi += 1
				_obek_yaz(i, bi, j, bj, yap[0], yap[1])
				i += bi
			j += bj
	for k: int in [0, nz - 1]:      # korkuluk: dişiyle birlikte birer metre
		for i in range(0, nx, 2):
			_obek_yaz(i, 2, govde, ny - govde, k, k + 1)
	_dayanak()


## Havada taş kalmaz: altının yarısı düşen korkuluk ile altı da yanı da boş kalan gövde öbeği aynı atışta düşer
func _dayanak() -> void:
	for a_ in range(1, 4):
		var degis := true
		while degis:
			degis = false
			var alt := {}      # öbek → [altındaki yüz, ayakta olan alt yüz, yan yüz, ayakta olan yan yüz]
			var ayakta := func(c: int) -> bool: return dolu[c] and not (dusus[obek[c]] > 0 and dusus[obek[c]] <= a_)
			for j in ny:
				for k in nz:
					for i in nx:
						var c := _h(i, j, k)
						if not ayakta.call(c):
							continue
						var l: Array = alt.get_or_add(obek[c], [0, 0, 0, 0, j >= govde])
						if j > 0 and obek[_h(i, j - 1, k)] != obek[c]:
							l[0] += 1
							l[1] += 1 if ayakta.call(_h(i, j - 1, k)) else 0
						elif j == 0:
							l[0] += 1
							l[1] += 1
						for y: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
							var q := Vector2i(i + y.x, k + y.y)
							if q.y < 0 or q.y >= nz or q.x >= 0 and q.x < nx and obek[_h(q.x, j, q.y)] == obek[c]:
								continue
							l[2] += 1
							l[3] += 1 if q.x < 0 or q.x >= nx or ayakta.call(_h(q.x, j, q.y)) else 0
			for o: int in alt:
				var l: Array = alt[o]
				if l[4] and l[1] * 2 <= l[0] or not l[4] and l[1] == 0 and l[3] * 3 < l[2]:
					dusus[o] = a_
					degis = true


func _obek_yaz(i0: int, bi: int, j0: int, bj: int, k0: int, k1: int) -> void:
	var no := dusus.size()
	var o := Vector3.ZERO
	var n := 0
	for j in range(j0, j0 + bj):
		for k in range(k0, k1):
			for i in range(i0, i0 + bi):
				obek[_h(i, j, k)] = no
				o += Vector3((X[i] + X[i + 1]) * 0.5, (Y[j] + Y[j + 1]) * 0.5, (Z[k] + Z[k + 1]) * 0.5)
				n += 1
	o /= n
	var on := k1 == nz and j0 < govde
	var d := 0
	for k in range(1, 4):
		var p: Dictionary = a["asama"][k - 1]
		var ust := kalan(o.x, k) + rng.randf_range(-1.0, 1.0) * float(p.get("dis", 0.6))
		if not on and j0 < govde:
			ust += float(p.get("arka", 0.0))      # arka yaprak daha yüksek kalır: yüz taşı önce dökülür
		var y := o.y
		if y > ust:
			d = k
			break
		if p.has("yol"):      # yürünecek koridor [yarı en, yükseklik]: içine taşan ve o boyu aşan her öbek düşer, basamak kalmaz
			var yl: Array = p["yol"]
			if Y[j0 + bj] > float(yl[1]) and X[i0] < float(yl[0]) - 0.1 and X[i0 + bi] > 0.1 - float(yl[0]):
				d = k
				break
		if on:      # güllenin yüzde açtığı oyuk
			for q: Array in p.get("oyuk", []):
				if Vector2((o.x - float(q[0])) / float(q[2]), (o.y - float(q[1])) / float(q[3])).length() < 1.0:
					d = k
			if d > 0:
				break
	dusus.append(d)


# ------------------------------------------------------------------ yüzler
## var_mi(hücre) doğru olan hücrelerin açıkta kalan yüzleri: [dış yüz (sur dokusu), kırık yüz (harçlı moloz çekirdek)].
## parca: duvarın yan uçları da kapanır (tek başına uçan öbek)
func _duvar(var_mi: Callable, parca := false) -> Array:
	var o := [_bos(), _bos()]
	var var_ := PackedByteArray()
	for c in dolu.size():
		var_.append(1 if var_mi.call(c) else 0)
	var ic := func(q: Vector3i) -> bool: return q.x >= 0 and q.x < nx and q.y >= 0 and q.y < ny and q.z >= 0 and q.z < nz
	var kap := func(i: int, j: int, k: int) -> float:      # düğümün çevresindeki dolu hücre payı: iç köşe koyu, dış köşe açık
		var n := 0.0
		for e in 8:
			var q := Vector3i(i - (e & 1), j - ((e >> 1) & 1), k - ((e >> 2) & 1))
			if ic.call(q):
				n += var_[_h(q.x, q.y, q.z)]
			elif not parca and (q.x < 0 or q.x >= nx) and q.y < govde:
				n += 1.0
		return n / 8.0
	for j in ny:
		for k in nz:
			for i in nx:
				if not var_[_h(i, j, k)]:
					continue
				for y: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.DOWN, Vector3i.UP, Vector3i.FORWARD, Vector3i.BACK]:
					var q := Vector3i(i, j, k) + y
					var var_ic: bool = ic.call(q)
					if var_ic and var_[_h(q.x, q.y, q.z)]:
						continue
					if not var_ic and (q.x < 0 or q.x >= nx) and not parca and j < govde:
						continue      # yanında surun kendisi var
					if not var_ic and q.y < 0 and not parca:
						continue
					var dis: bool = (not var_ic and q.x >= 0 and q.x < nx and q.y >= 0) or (var_ic and not dolu[_h(q.x, q.y, q.z)])
					_yuz(o, i, j, k, y, dis, kap)
	if not parca:      # dilimin iki yanında surun kendi kesiti: düşen hücrenin yanında kalan komşu taş
		for j in govde:
			for k in nz:
				for s: int in [0, 1]:
					var i := 0 if s == 0 else nx - 1
					if not var_[_h(i, j, k)] and _d(0, j + 1, k).y > float(a["dip"]) + 0.6:
						_yuz(o, i, j, k, Vector3i.LEFT if s == 0 else Vector3i.RIGHT, false, kap, true)
	return o


func _bos() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array()}


## yan: komşu surun gediğe bakan kesiti (yüz ters döner, pürüzü içeri taşar)
func _yuz(o: Array, i: int, j: int, k: int, y: Vector3i, dis: bool, kap: Callable, yan := false) -> void:
	var l: Array[Vector3i] = []
	var i1 := i + 1 if y.x >= 0 else i
	if y.x != 0:
		l = [Vector3i(i1, j, k), Vector3i(i1, j + 1, k), Vector3i(i1, j + 1, k + 1), Vector3i(i1, j, k + 1)]
	elif y.y != 0:
		var j1 := j + 1 if y.y > 0 else j
		l = [Vector3i(i, j1, k), Vector3i(i, j1, k + 1), Vector3i(i + 1, j1, k + 1), Vector3i(i + 1, j1, k)]
	else:
		var k1 := k + 1 if y.z > 0 else k
		l = [Vector3i(i, j, k1), Vector3i(i + 1, j, k1), Vector3i(i + 1, j + 1, k1), Vector3i(i, j + 1, k1)]
	if (y.x + y.y + y.z < 0) != yan:
		l.reverse()
	var p: Array[Vector3] = []
	for q in l:
		var u := _d(q.x, q.y, q.z)
		if yan and q.z > 0 and q.z < nz and q.y < govde:
			u.x -= y.x * (0.03 + 0.24 * fposmod(sin(u.y * 91.7 + u.z * 47.3 + u.x) * 437.5, 1.0))
		p.append(u)
	if yan:
		y = -y
	if dis:
		var r := Color(TON, 0.898 if j >= govde else 1.0)
		for u: Array in [[0, 1, 2], [0, 2, 3]]:
			_uc(o[0], [p[u[0]], p[u[1]], p[u[2]]], [r, r, r], Vector3(y), 1.0)
		return
	# kırık yüz: ortası da kaymış dört üçgen (kayma yalnız yüzün yerine bağlı: iki yanı birbirine tam oturur)
	var m := (p[0] + p[1] + p[2] + p[3]) * 0.25
	var mk := Vector3(g[1].get_noise_3dv(m * 9.0), g[2].get_noise_3dv(m * 9.0), g[0].get_noise_3dv(m * 9.0)) * 0.26
	m += y * (absf(mk.x) + 0.02) if yan else mk
	var c: Array[Color] = []
	var ort := 0.0
	for q in l:
		var t := lerpf(1.10, 0.46, clampf((float(kap.call(q.x, q.y, q.z)) - 0.25) / 0.6, 0.0, 1.0))
		t *= lerpf(1.0, 0.58, smoothstep(0.1, 1.2, minf(Z[nz] - Z[q.z], Z[q.z] - Z[0])))      # duvarın içine doğru gölge: oyuk uzaktan da delik gibi okunur
		ort += t * 0.25
		c.append(Color(0.5 * t, 0.5 * t, 0.5 * t))
	var h := 0.92 + 0.16 * fposmod(sin(m.x * 91.7 + m.y * 47.3 + m.z * 71.9) * 437.5, 1.0)
	for q in 4:
		_uc(o[1], [p[q], p[(q + 1) % 4], m], [c[q], c[(q + 1) % 4], Color(0.5 * ort * h, 0.5 * ort * h, 0.5 * ort * h)], Vector3(y), 0.62)


## a-b-c dışarıdan bakınca saat yönünün tersine; e: yüzün ana yönü, duz: düz yüz payı (1: keskin, 0: yalnız ana yön)
func _uc(o: Dictionary, p: Array, renk: Array, e: Vector3, duz: float) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if n.length_squared() < 1e-10:
		return
	n = (n.normalized() * duz + e * (1.0 - duz)).normalized()
	var m: float = a["doku_m"]
	for i: int in [0, 2, 1]:
		var x: Vector3 = p[i]
		o["v"].append(x)
		o["n"].append(n)
		o["c"].append(renk[i])
		if duz >= 1.0:
			o["uv"].append(Vector2(x.x, x.z))
			o["uv2"].append(Vector2(x.y, 0.0))
		else:
			o["uv"].append((Vector2(x.z, -x.y) if e.x != 0.0 else Vector2(x.x, x.z) if e.y != 0.0 else Vector2(x.x, -x.y)) / m)


# ------------------------------------------------------------------ kırık yüzlerdeki taşlar
func _ag(o: Orgu) -> Dictionary:
	return {"v": o.v, "n": o.n, "c": o.c, "uv": o.uv}


func _tasla(o: Orgu, p: Vector3, b: float, gom := 0.3) -> void:
	var tg := rng.randf() < 0.17
	var bb := Vector3(b * 0.8, b * 0.26, b * 0.5) if tg else Vector3(b, b * rng.randf_range(0.55, 0.85), b * rng.randf_range(0.6, 0.95))
	var t := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
	Tas.ekle(o, p + Vector3(0, bb.y * (0.5 - gom), 0), bb, rng, Orgu.ton(rng.randf_range(0.86, 1.12)), Tas.TUGLALAR[rng.randi() % 3] if tg else Tas.TASLAR[rng.randi() % 8], t, 5 if tg else rng.randi_range(7, 11))


func _kirik_taslar(kok: Node, asama: int) -> void:
	var o := Orgu.new()
	for j in ny:
		for k in nz:
			for i in nx:
				var c := _h(i, j, k)
				if j + 1 >= govde or not dolu[c] or (dusus[obek[c]] > 0 and dusus[obek[c]] <= asama):
					continue
				var u := _h(i, j + 1, k)
				if dusus[obek[u]] > 0 and dusus[obek[u]] <= asama and rng.randf() < 0.75:      # üstü açılmış hücre
					var m := (_d(i, j + 1, k) + _d(i + 1, j + 1, k) + _d(i, j + 1, k + 1) + _d(i + 1, j + 1, k + 1)) * 0.25
					m.z = clampf(m.z, Z[0] + 0.35, Z[nz] - 0.38)      # taş yüzün önüne taşmaz
					_tasla(o, m + Vector3(rng.randf_range(-0.2, 0.2), 0.0, 0.0), rng.randf_range(0.18, 0.46), 0.28)
	_ekle(kok, kok, _ag(o), "Kirik", _tasmal())


func _tasmal() -> Material:
	return load("res://pismis/malz/tas.res")


# ------------------------------------------------------------------ moloz yığını
func _zemin(x: float, z: float) -> float:
	var on: float = s["dis_z"][1]
	if z > on - 0.1 and z < on + 1.0:      # duvarın dibi: ızgara iki yakanın ortasını verir, dışarının zemini alınır
		z = on + 1.0
	var ad: float = yuk["adim"]
	var u := (x - float(yuk["x0"])) / ad
	var w := (z - float(yuk["z0"])) / ad
	var en := int(yuk["en"])
	var c := int(w) * en + int(u)
	return lerpf(lerpf(yb.decode_half(c * 2), yb.decode_half(c * 2 + 2), fposmod(u, 1.0)), lerpf(yb.decode_half((c + en) * 2), yb.decode_half((c + en) * 2 + 2), fposmod(u, 1.0)), fposmod(w, 1.0))


## Yığının üst yüzü (dünya y'si). sirt: [[z, y, yarı düzlük], …] arkadan öne; yan: yanlara eğim; gurultu: pürüz (m)
func yigin_y(x: float, z: float, k: int) -> float:
	var p: Dictionary = a["yigin"][k - 1]
	var l: Array = p["sirt"]
	if z <= float(l[0][0]) or z >= float(l[-1][0]):
		return -99.0
	var y := 0.0
	var w := 0.0
	for i in range(1, l.size()):
		if z <= float(l[i][0]):
			var t := (z - float(l[i - 1][0])) / (float(l[i][0]) - float(l[i - 1][0]))
			y = lerpf(l[i - 1][1], l[i][1], t)
			w = lerpf(l[i - 1][2], l[i][2], t)
			break
	var on: float = s["dis_z"][1]
	var u := absf(x - float(p.get("orta", 0.0)) + g[0].get_noise_2d(z * 1.4, 3.0) * 0.8)
	var icte := float(l[0][0]) < float(s["dis_z"][0]) and z < on - 0.05 and z > float(s["dis_z"][0]) - 0.1 and u < W + 0.3      # iki kırık yan arasında: kenardan kenara dolu
	var ega: float = p["yan"]
	if u > w:
		var f := u - w
		y -= ega * (0.35 if icte else 1.0) * (f - 0.6 + 0.6 * exp(-f / 0.6))      # kenar yumuşak başlar
	var pr := smoothstep(0.6, 2.2, u)      # ortası yürünür düzlük: orada pürüz az
	y += (g[1].get_noise_2d(x * 0.85, z * 0.85) * 0.55 + g[2].get_noise_2d(x * 2.6, z * 2.6) * 0.16) * lerpf(0.35, 1.0, pr) * float(p.get("puruz", 1.0))
	return y


func _yigin(kok: Node, k: int) -> void:
	var p: Dictionary = a["yigin"][k - 1]
	var y := Node3D.new()
	y.name = "Yigin"
	kok.add_child(y)
	y.owner = kok
	var o := Orgu.new()
	var ad := 0.4
	var x1: float = a["yigin_x"]
	var z0: float = p["sirt"][0][0]
	var z1: float = p["sirt"][-1][0]
	var n := int(ceil(2.0 * x1 / ad))
	var m := int(ceil((z1 - z0) / ad))
	var h := func(x: float, z: float) -> float:
		var hh := yigin_y(x, z, k)
		var zz := _zemin(x, z)
		if z > 25.4 and z < 26.8 and absf(x) > 3.8:
			return -99.0      # hendek kıyısındaki alçak duvar
		return maxf(hh, zz - 0.35) if hh > zz - 1.2 else -99.0
	var nk := func(x: float, z: float) -> Vector3:
		return Vector3(yigin_y(x - 0.25, z, k) - yigin_y(x + 0.25, z, k), 0.5, yigin_y(x, z - 0.25, k) - yigin_y(x, z + 0.25, k)).normalized()
	var gr := PackedVector3Array()
	for j in m + 1:
		for i in n + 1:
			var x: float = -x1 + i * ad
			var z: float = z0 + 0.01 + j * (z1 - z0 - 0.02) / m
			x += g[0].get_noise_2d(x * 7.0, z * 7.0) * 0.22
			gr.append(Vector3(x, h.call(x, z), z))
	var ey := Vector2(sqrt(1.0 + pow(p["yan"], 2.0)), 1.12)      # yamaç boyu: doku eğimde uzamaz
	for j in m:
		for i in n:
			var q := [j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1]
			var acik := false
			var kap := true
			for e: int in q:
				acik = acik or gr[e].y > _zemin(gr[e].x, gr[e].z) - 0.30
				kap = kap and gr[e].y > -90.0
			if not acik or not kap:
				continue
			for t: Array in [[0, 2, 3], [0, 1, 2]]:
				for e: int in [q[t[0]], q[t[2]], q[t[1]]]:
					var v := gr[e]
					o.v.append(v)
					o.n.append(nk.call(v.x, v.z))
					var r := 0.94 + 0.35 * g[2].get_noise_2d(v.x * 2.0 + 40.0, v.z * 2.0)
					var sc := 0.03 + 0.06 * g[0].get_noise_2d(v.x + 9.0, v.z)
					o.c.append(Color(0.5 * r * (1.0 + sc), 0.5 * r, 0.5 * r * (1.0 - sc)))
					o.uv.append(Vector2(v.x, v.z) * ey / float(a["doku_m"]))
	_ekle(y, kok, _ag(o), "Zemin", load("res://pismis/malz/yikinti.res"))
	# üstündeki taşlar
	o = Orgu.new()
	var say: int = p["tas"]
	var de := 0
	while say > 0 and de < 20000:
		de += 1
		var x := rng.randf_range(-x1, x1)
		var z := rng.randf_range(z0, z1 + 0.6)
		var yy: float = h.call(x, z)
		var zm := _zemin(x, z)
		if yy < -90.0 or yy < zm + 0.02:
			continue
		var orta := absf(x) < 1.5 and k == 3
		var b := 0.14 + pow(rng.randf(), 2.6) * float(p["iri"])
		if orta:
			b = minf(b, 0.34)
		_tasla(o, Vector3(x, yy, z), b, 0.62 if orta else 0.34)
		say -= 1
	# çevreye saçılmış olanlar
	var sac: int = p["sac"]
	while sac > 0 and de < 40000:
		de += 1
		var ac := rng.randf_range(-0.2, PI + 0.2)
		var r := rng.randf_range(4.0, 9.0 + 2.0 * k)
		var x := cos(ac) * r
		var z := 17.0 + sin(ac) * r
		if z < 16.9:
			continue
		var zm := _zemin(x, z)
		var egim := maxf(absf(_zemin(x + 0.5, z) - zm), absf(_zemin(x, z + 0.5) - zm))
		if egim > 0.45 or absf(_zemin(x - 0.5, z) - zm) > 0.45 or absf(_zemin(x, z - 0.5) - zm) > 0.45 or (z > 25.0 and z < 27.2) or h.call(x, z) > zm - 0.1:
			continue
		_tasla(o, Vector3(x, zm, z), 0.12 + pow(rng.randf(), 3.0) * 0.55, 0.3)
		sac -= 1
	_ekle(y, kok, _ag(o), "Taslar", _tasmal())
	# yürünen zemin (yukselti.bin, kat k): yığının üst yüzü
	var ka: float = yuk["adim"]
	var en := int(yuk["en"])
	var boy := int(yuk["boy"])
	for j in boy:
		for i in en:
			var x := float(yuk["x0"]) + i * ka
			var z := float(yuk["z0"]) + j * ka
			if absf(x) > x1 + 2.0 or z < 4.0 or z > 26.5:
				continue
			yb.encode_half((k * boy * en + j * en + i) * 2, maxf(yb.decode_half((j * en + i) * 2) if z < float(s["dis_z"][1]) - 0.1 else _zemin(x, z), h.call(x, z)))
