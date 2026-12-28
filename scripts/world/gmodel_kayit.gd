extends RefCounted
## GMODEL KAYDI (ortak parça): modelin açılışta köşe köşe hesaplanan verisi bir kez hesaplanır, diske yazılır, sonra oradan gelir:
##   1) sablon: kopuk kırıntı taraması (kopuk), kutusu ve köşe noktaları (noktalar). Her model her açılışta baştan taranıyordu.
##   2) ag: hedefe göre köşelerine dönüşüm gömülmüş ağ, ayrıntı düzeyleriyle (pisir). Ordugâhın tek bataryası 0,6 sn tutuyordu.
## Dosya adı: modelin izi (içe aktarılmış dosya) + bu betiğin özeti + dönüşüm. Hesap yalnız bu üçüne bağlıdır; hesabı değiştiren kod BU
## dosyada durur. Malzeme yazılmaz, çağıran verir. Yüzeyler motorun kendi verisiyle saklanır (bit bit aynı).
##   GMODEL_KAYIT=0: hep baştan.   GMODEL_KAYIT_SINA=1: her okunanı yeniden hesaplayıp karşılaştırır, tutmayanı yazar.

const Ben := preload("res://scripts/world/gmodel_kayit.gd")
const IceIz := preload("res://scripts/npc/ice_iz.gd")
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const Bekle := preload("res://scripts/veri/bekle.gd")
const KLASOR := "user://ist_onbellek/gmodel/"
const SURUM := 1

static var acik := OS.get_environment("GMODEL_KAYIT") != "0"
static var sina := OS.has_environment("GMODEL_KAYIT_SINA")
static var say := {"okunan": 0, "hesap": 0, "tutmayan": 0, "oku_us": 0, "hesap_us": 0}
static var _iz := {}                 # .glb yolu → izi ("" = kayda alınmaz)
static var _isler: Array = []
static var _klasor := false


## Modelin izi: pakette dosyanın özeti, geliştirmede içe aktarılmış dosyanın zamanı ve boyu. Oyun açıkken yenilenen modele kayıt yok.
static func iz(glb: String) -> String:
	if not _iz.has(glb):
		var h := IceIz.hedef(glb)
		var s := ""
		if h != "" and not IceIz.yeni(glb):
			var z := 0 if KodImza.paket_gibi() else FileAccess.get_modified_time(h)
			if z > 0:
				var f := FileAccess.open(h, FileAccess.READ)
				s = "%d,%d" % [z, f.get_length() if f else 0]
			else:
				s = IceIz.iz(glb)
		_iz[glb] = s
	return _iz[glb]


static func _yol(tur: String, ad: String, glb: String, girdi: String) -> String:
	if not acik or iz(glb) == "":
		return ""
	if not _klasor:
		_klasor = true
		DirAccess.make_dir_recursive_absolute(KLASOR)
	var o := "%s|%s|%d|%s|%s" % [ad, iz(glb), SURUM, KodImza.al("gmodel_kayit", ["res://scripts/world/gmodel_kayit.gd"]), girdi]
	return KodImza.oku_yolu("%s%s_%s_%s.bin" % [KLASOR, tur, ad.validate_filename().left(40), o.md5_text()])


static func _oku(y: String) -> Dictionary:
	if y == "":
		return {}
	var f := FileAccess.open_compressed(y, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var v: Variant = f.get_var(false) if f else null
	return v if v is Dictionary and int((v as Dictionary).get("surum", 0)) == SURUM else {}


## Arkada yazar: geçici ada, bitince yerine
static func _yaz(y: String, v: Dictionary) -> void:
	if not y.begins_with("user://"):
		return
	v["surum"] = SURUM
	for i in range(_isler.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_isler[i]):
			WorkerThreadPool.wait_for_task_completion(_isler[i])
			_isler.remove_at(i)
	_isler.append(WorkerThreadPool.add_task(func() -> void:
		var g := "%s.%d.tmp" % [y, OS.get_process_id()]
		var f := FileAccess.open_compressed(g, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		if f == null:
			return
		f.store_var(v, false)
		f = null
		DirAccess.rename_absolute(g, y), false, "gmodel_kayit"))


## Bekleyen yazımlar (sınamada: yarım kalmasın)
static func bekle() -> void:
	for id: int in _isler:
		Bekle.gorev(id)
	_isler.clear()


static func _yuzler(m: Mesh) -> Array:
	var l: Array = []
	for y: Dictionary in m.get("_surfaces"):
		var y2 := y.duplicate()
		y2.erase("material")
		l.append(y2)
	return l


static func _saglam(yuzler: Array, m: Mesh) -> bool:
	return m.get_surface_count() > 0 and yuzler.size() == m.get_surface_count() and yuzler.all(func(y: Dictionary) -> bool:
		return int(y.get("vertex_count", 0)) > 0 and not (y.get("vertex_data", PackedByteArray()) as PackedByteArray).is_empty())


static func _ag_kur(yuzler: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.set("_surfaces", yuzler)
	return m


# ---------------------------------------------------------------- şablon

## parcalar: [[ağ, modeldeki yeri], …] → {"ab": AABB, "n": köşe noktaları, "a": [temiz ağ | null, …]} (null: ağ boş)
## Temizlenen ağın malzemesi asıl ağınkidir. `son` (isteğe bağlı): temizlenen ağı değiştiren ek iş (tezgâh); verilirse kayıt kullanılmaz.
static func sablon(ad: String, glb: String, parcalar: Array, son := Callable()) -> Dictionary:
	var y := "" if son.is_valid() else _yol("s", ad, glb, str(parcalar.map(func(p: Array) -> String: return "%d%s" % [(p[0] as Mesh).get_surface_count(), var_to_str(p[1])])))
	var t := Time.get_ticks_usec()
	var k := _oku(y)
	if not k.is_empty():
		var a: Array = []
		for i in parcalar.size():
			var m: Mesh = parcalar[i][0]
			if (k["t"] as Dictionary).has(i):
				m = _ag_kur(k["t"][i])
				for s in m.get_surface_count():
					(m as ArrayMesh).surface_set_material(s, (parcalar[i][0] as Mesh).surface_get_material(s))
			a.append(m)
		say["okunan"] += 1
		say["oku_us"] += Time.get_ticks_usec() - t
		var r := {"ab": k["ab"], "n": k["n"], "a": a}
		if sina:
			var h := _sablon_hesap(ad, parcalar, son)
			var ayni: bool = h["ab"] == r["ab"] and h["n"] == r["n"]
			for i in a.size():
				ayni = ayni and var_to_bytes(_yuzler(h["a"][i])) == var_to_bytes(_yuzler(a[i]))
			_sonuc(ayni, y)
		return r
	var h := _sablon_hesap(ad, parcalar, son)
	say["hesap"] += 1
	say["hesap_us"] += Time.get_ticks_usec() - t
	if y != "" and h["tam"]:
		var d := {}
		for i in parcalar.size():
			if h["a"][i] != parcalar[i][0]:
				d[i] = _yuzler(h["a"][i])
				if not _saglam(d[i], h["a"][i]):
					return h
		_yaz(y, {"ab": h["ab"], "n": h["n"], "t": d})
	return h


static func _sonuc(ayni: bool, y: String) -> void:
	if not ayni:
		say["tutmayan"] += 1
	print("GMODELKAYIT %s %s" % ["ayni" if ayni else "TUTMADI", y.get_file()])


static func _sablon_hesap(ad: String, parcalar: Array, son: Callable) -> Dictionary:
	var ab := AABB()
	var pts := PackedVector3Array()
	var a: Array = []
	var tam := true
	for i in parcalar.size():
		var xf: Transform3D = parcalar[i][1]
		var temiz := kopuk(ad, parcalar[i][0])
		if son.is_valid():
			temiz = son.call(temiz, i)
		a.append(temiz)
		var b := xf * temiz.get_aabb()
		ab = b if i == 0 else ab.merge(b)
		for si in temiz.get_surface_count():
			var arr := temiz.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				tam = false      # yarım yüklenmiş kaynak: kayda girmez
				continue
			pts.append_array(xf * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return {"ab": ab, "n": pts, "a": a, "tam": tam and not pts.is_empty()}


static func _kok(par: PackedInt32Array, x: int) -> int:
	while par[x] != x:
		par[x] = par[par[x]]
		x = par[x]
	return x


## Kopuk parça temizliği: üretici kimi modelde ana gövdeden ayrık, havada duran küçük parçalar bırakıyor (Pantepoptes'in
## kubbesinin üstünde bir kırıntı; HAVADA DURAN HİÇBİR ŞEY OLMAZ). Üçgenler konumu ortak köşelerle bileşenlere ayrılır;
## en büyük bileşenin kutusuna (2 % büyütülmüş) değmeyen, toplamın %3'ünden küçük bileşenler atılır. Temizlenen ağ
## yeniden kurulur (LOD'suz: model ~2–6 bin üçgen); temiz modelin ağı olduğu gibi kalır.
static func kopuk(ad: String, mesh: Mesh) -> Mesh:
	if mesh == null:
		return mesh
	var am := ArrayMesh.new()
	var atilan := 0
	var toplam := 0
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		# G26b: yüzey dizisi boş olabilir (yük altında bölüm kapanırken yarım yüklenmiş kaynak; tam koşuda Bölüm 15 sonu):
		# temizlik yapılmaz, ağ olduğu gibi döner
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			return mesh
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ia = arr[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = ia if ia is PackedInt32Array else PackedInt32Array()
		if idx.is_empty():
			idx.resize(vs.size())
			for i in vs.size():
				idx[i] = i
		# birleşim-bulma: aynı konumdaki köşeler bir
		var anahtar := {}
		var par := PackedInt32Array()
		par.resize(vs.size())
		for i in vs.size():
			var q := Vector3i(roundi(vs[i].x * 2000.0), roundi(vs[i].y * 2000.0), roundi(vs[i].z * 2000.0))
			if anahtar.has(q):
				par[i] = int(anahtar[q])
			else:
				anahtar[q] = i
				par[i] = i
		for t in range(0, idx.size() - 2, 3):
			var a: int = _kok(par, idx[t])
			for j in [1, 2]:
				var b: int = _kok(par, idx[t + j])
				if a != b:
					par[b] = a
		# bileşen kutuları ve üçgen sayıları
		var kutu_c := {}
		var say := {}
		for t in range(0, idx.size() - 2, 3):
			var r: int = _kok(par, idx[t])
			say[r] = int(say.get(r, 0)) + 1
			var bb := AABB(vs[idx[t]], Vector3.ZERO).expand(vs[idx[t + 1]]).expand(vs[idx[t + 2]])
			kutu_c[r] = (kutu_c[r] as AABB).merge(bb) if kutu_c.has(r) else bb
		var ana := -1
		for r: int in say:
			if ana < 0 or int(say[r]) > int(say[ana]):
				ana = r
		var tri_n := idx.size() / 3
		toplam += tri_n
		var ana_k: AABB = kutu_c[ana]
		ana_k = ana_k.grow(ana_k.size.length() * 0.02)
		var at := {}
		for r: int in say:
			if r != ana and int(say[r]) < tri_n * 0.03 and not ana_k.intersects(kutu_c[r]):
				at[r] = true
		if at.is_empty():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(si))
			continue
		var yeni := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if at.has(_kok(par, idx[t])):
				atilan += 1
				continue
			yeni.append(idx[t])
			yeni.append(idx[t + 1])
			yeni.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = yeni
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(si))
	if atilan == 0:
		return mesh
	print("GMODEL kopuk ad=%s atilan_ucgen=%d toplam=%d" % [ad, atilan, toplam])
	return am


# ---------------------------------------------------------------- pişmiş ağ

## src'nin köşelerine mxf gömülü, ayrıntı düzeyleri üretilmiş, malzemesiz ağ. no: şablonun kaçıncı parçası. Boş ağ: kaynak yarım yüklenmiş
static func ag(ad: String, glb: String, no: int, src: Mesh, mxf: Transform3D, kayitli := true) -> ArrayMesh:
	var y := _yol("a", ad, glb, "%d|%s" % [no, var_to_bytes(mxf).hex_encode()]) if kayitli else ""
	var t := Time.get_ticks_usec()
	var k := _oku(y)
	if not k.is_empty():
		var r := _ag_kur(k["y"])
		say["okunan"] += 1
		say["oku_us"] += Time.get_ticks_usec() - t
		if sina:
			_sonuc(var_to_bytes(_yuzler(pisir(src, mxf)[0])) == var_to_bytes(_yuzler(r)), y)
		return r
	var p := pisir(src, mxf)
	say["hesap"] += 1
	say["hesap_us"] += Time.get_ticks_usec() - t
	if y != "" and p[1]:
		var l := _yuzler(p[0])
		if _saglam(l, p[0]):
			_yaz(y, {"y": l})
	return p[0]


## → [ağ, kaynağın bütün yüzeyleri okunabildi mi]
static func pisir(src: Mesh, mxf: Transform3D) -> Array:
	var im := ImporterMesh.new()
	var nb := mxf.basis.inverse().transposed()
	var tam := true
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			tam = false
			continue          # 0.99.136: yarım yüklenmiş kaynak (yük altında bölüm kapanırken; tam136 Bölüm 6/16)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		arr[Mesh.ARRAY_VERTEX] = mxf * vs
		var ns = arr[Mesh.ARRAY_NORMAL]
		if ns is PackedVector3Array and (ns as PackedVector3Array).size() == vs.size():
			var nn := PackedVector3Array()
			nn.resize(vs.size())
			for i in vs.size():
				nn[i] = (nb * (ns as PackedVector3Array)[i]).normalized()
			arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TANGENT] = null
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	# ayrıntı düzeyleri (pişirme köşeleri yeniden kurduğu için içe aktarmanın LOD'ları kalmaz: yeniden üret)
	im.generate_lods(25.0, 60.0, [])
	return [im.get_mesh(), tam]
