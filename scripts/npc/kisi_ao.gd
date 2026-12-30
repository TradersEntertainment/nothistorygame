extends RefCounted
## G36 KİŞİNİN KENDİ GÖLGESİ: köşe başına ortam örtmesi (koltuk altı, kaftan kıvrımı, sarığın altı, sakalın dibi, dizin arkası,
## parmak arası). Yüklemede modelin kendi ağında ışın yürütülerek İŞ PARÇACIĞINDA pişirilir, user://isik_ao'ya yazılır (bir kez).
##
## Ağa ve köşe rengine DOKUNULMAZ (köşe rengi el tenini ve kontur maskesini taşıyor): sonuç köşe numarasıyla okunan küçük bir
## veri dokusudur (RG8: örtme + ten izni; gölgelendiricide texelFetch(is_ao, VERTEX_ID)). LOD dizinleri aynı köşeleri kullandığından aynı doku
## her uzaklıkta doğrudur.
##
## Yüz: ağız, göz, burun çukurları pişmez. Baş köşelerinde ışınlar yüzün BAS_UZAK dışından başlar: yalnız şapkanın/sarığın ve
## çenenin geniş, yumuşak gölgesi kalır; sonuç BAS_GUC ile zayıflatılır.
##
## Ten izni: ışık betiği teni dokunun renginden tanır; devetüyü ceket, deri kemer de ten rengindedir. Baş, boyun, el ve ayak
## kemiklerine bağlı olmayan köşede ten sayılmaz.

const Bekle := preload("res://scripts/veri/bekle.gd")

const SURUM := 5
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const DIZIN := "user://isik_ao"
const EN := 256                 # veri dokusunun eni
const ISIN := 24                # küme başına ışın (kosinüs ağırlıklı yarım küre)
const HUCRE := 0.0115           # hücre (model boyunun oranı, ≈ 2 cm): hem köşe kümesi hem ışının yürüdüğü ızgara
const ADIM := 9                 # ışının erimi (hücre; adım 1,35 hücre → ≈ 24 cm): daha uzaktaki parça gölgelemez
const CIKIS := 2.1              # ışının yüzeyden çıkışı (hücre): kendi yüzeyine çarpmaz
const BAS_UZAK := 3.4
const BAS_GUC := 0.6
const TEN_KEMIK := ["head", "neck", "hand", "finger", "thumb", "index", "middle", "ring", "pinky", "foot", "toe", "jaw", "eye"]

static var ACIK := not OS.has_environment("GDERI_ISIK0") and not OS.has_environment("ISIK_AO0")
static var _doku := {}          # anahtar → ImageTexture
static var _bekle := {}         # anahtar → [WeakRef malzeme, …] (pişiyor)
static var _sira: Array = []
static var _is := -1
static var _is_v := {}
static var pisen := 0
static var pisme_ms := 0.0


## Kişinin malzemesine örtme dokusunu bağla (GDeri._malzeme). mesh'in SON hâliyle çağrılır (astar, yen düzeltmesi yapılmış).
static func iste(m: Material, ad: String, model: Node3D, mi: MeshInstance3D, si: int, diske := true) -> void:
	if not ACIK or DisplayServer.get_name() == "headless" or m == null:
		return
	var n: int = (mi.mesh as ArrayMesh).surface_get_array_len(si) if mi.mesh is ArrayMesh else 0
	if n < 24:
		return
	var k := "%s_%s_%d_%d_%d" % [ad.validate_filename(), str(mi.name).validate_filename(), si, n, SURUM]
	m.set_meta("kisi_ao", k)
	if _doku.has(k) or _bekle.has(k):
		return
	var yol := KodImza.oku_yolu(DIZIN.path_join(k + ".bin"))
	if FileAccess.file_exists(yol):
		var b := FileAccess.get_file_as_bytes(yol)
		if b.size() == n * 2:
			_doku[k] = _yap(b)
			return
	_bekle[k] = true
	# Ağ dizileri ana iş parçacığında okunur (çizim sunucusu), ışınlar iş parçacığında
	var ag := []
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var q := c as MeshInstance3D
		if q.mesh is ArrayMesh and q.skin != null and not q.has_meta("pabuc"):
			for i in q.mesh.get_surface_count():
				if (q.mesh as ArrayMesh).surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES:
					var a := q.mesh.surface_get_arrays(i)
					ag.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], q == mi and i == si, a[Mesh.ARRAY_NORMAL]])
	# Ten izni: köşenin en ağır kemiği baş/boyun/el/kol/ayak mı
	var dz := mi.mesh.surface_get_arrays(si)
	var izin := PackedByteArray()
	izin.resize(n)
	izin.fill(255)
	if dz[Mesh.ARRAY_BONES] is PackedInt32Array and mi.skin != null:
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var ten := {}
		for b in mi.skin.get_bind_count():
			var ba := str(mi.skin.get_bind_name(b))
			if ba == "" and sk != null and mi.skin.get_bind_bone(b) >= 0:
				ba = sk.get_bone_name(mi.skin.get_bind_bone(b))
			ba = ba.to_lower()
			for p in TEN_KEMIK:
				if ba.contains(p):
					ten[b] = true
		var bo: PackedInt32Array = dz[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = dz[Mesh.ARRAY_WEIGHTS]
		var adim := bo.size() / n
		if not ten.is_empty():
			for i in n:
				var top := 0.0
				for j in adim:
					if ten.has(bo[i * adim + j]):
						top += we[i * adim + j]
				izin[i] = roundi(255.0 * smoothstep(0.25, 0.6, top))
	_sira.append([k, ag, izin, diske])


static func doku(m: Material) -> Texture2D:
	return _doku.get(m.get_meta("kisi_ao", ""))


## Her kare (isik.gd): sıradaki modeli iş parçacığına ver, bitenin dokusunu kur. Döndürdüğü: yeni biten anahtar ("" yok)
static func isle() -> String:
	if _is >= 0:
		if not WorkerThreadPool.is_task_completed(_is):
			return ""
		Bekle.gorev(_is)
		_is = -1
		var k: String = _is_v["k"]
		var b: PackedByteArray = _is_v["b"]
		pisen += 1
		pisme_ms += float(_is_v["ms"])
		var diske: bool = _is_v["diske"]      # içe aktarması süren modelin gölgesi yalnız bu açılışta (ice_iz.gd)
		_is_v = {}
		_bekle.erase(k)
		if b.is_empty():
			return ""
		if diske:
			DirAccess.make_dir_recursive_absolute(DIZIN)
			var f := FileAccess.open(DIZIN.path_join(k + ".bin"), FileAccess.WRITE)
			if f:
				f.store_buffer(b)
		_doku[k] = _yap(b)
		return k
	if not _sira.is_empty():
		var s: Array = _sira.pop_front()
		var v := {"k": s[0], "b": PackedByteArray(), "ms": 0.0, "diske": s[3]}
		_is_v = v
		_is = WorkerThreadPool.add_task(_pisir.bind(s[1], s[2], v), false, "kisi_ao")
	return ""


static func _yap(b: PackedByteArray) -> ImageTexture:
	var h := ceili(b.size() / float(EN * 2))
	var d := b.duplicate()
	d.resize(EN * h * 2)
	return ImageTexture.create_from_image(Image.create_from_data(EN, h, false, Image.FORMAT_RG8, d))


static func _pisir(ag: Array, izin: PackedByteArray, v: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	for a: Array in ag:
		if a[2]:
			V = a[0]
			N = a[3]
	if V.is_empty() or N.size() != V.size():
		return
	var o := ortme(ag, V, N)
	var b := PackedByteArray()
	b.resize(o.size() * 2)
	for i in o.size():
		b[i * 2] = o[i]
		b[i * 2 + 1] = izin[i]
	v["b"] = b
	v["ms"] = (Time.get_ticks_usec() - t0) / 1000.0


## Köşe başına örtme (0 tam örtülü … 255 açık). Modelin bütün ağları ince bir hücre ızgarasına yazılır; köşeler hücre + normal
## yönüyle kümelenir, kümede bir kez ISIN ışın ızgarada yürütülür, komşu kümelerle yumuşatılıp köşelere dağıtılır.
static func ortme(ag: Array, V: PackedVector3Array, N: PackedVector3Array) -> PackedByteArray:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for a: Array in ag:
		for p in (a[0] as PackedVector3Array):
			lo = lo.min(p)
			hi = hi.max(p)
	var boy := maxf(hi.y - lo.y, 0.01)
	var h := boy * HUCRE
	var pay := ADIM + 6
	var o0 := lo - Vector3.ONE * h * pay
	var nx := int((hi.x - lo.x) / h) + pay * 2 + 1
	var ny := int((hi.y - lo.y) / h) + pay * 2 + 1
	var nz := int((hi.z - lo.z) / h) + pay * 2 + 1
	var dolu := PackedByteArray()
	dolu.resize(nx * ny * nz)
	var ih := 1.0 / h
	for a: Array in ag:
		var av: PackedVector3Array = a[0]
		var ix: PackedInt32Array = a[1] if a[1] is PackedInt32Array else PackedInt32Array(range(av.size()))
		for i in range(0, ix.size() - 2, 3):
			var A := (av[ix[i]] - o0) * ih
			var B := (av[ix[i + 1]] - o0) * ih
			var C := (av[ix[i + 2]] - o0) * ih
			var m := ceili(maxf(maxf(A.distance_to(B), B.distance_to(C)), C.distance_to(A)) * 1.2)
			if m <= 1:
				var q := (A + B + C) / 3.0
				dolu[int(q.x) + nx * (int(q.y) + ny * int(q.z))] = 1
				continue
			m = mini(m, 60)
			for u in m + 1:
				for w in m + 1 - u:
					var q := A + (B - A) * (float(u) / m) + (C - A) * (float(w) / m)
					dolu[int(q.x) + nx * (int(q.y) + ny * int(q.z))] = 1
	var kume := {}               # Vector4i(hücre, yön) → sıra
	var kp := PackedVector3Array()
	var kn := PackedVector3Array()
	var kw := PackedFloat32Array()
	var ki := PackedInt32Array()
	ki.resize(V.size())
	for i in V.size():
		var g := (V[i] - o0) * ih
		var n := N[i]
		var ey := absf(n.x)
		var yon := 0 if n.x > 0.0 else 1
		if absf(n.y) > ey:
			ey = absf(n.y)
			yon = 2 if n.y > 0.0 else 3
		if absf(n.z) > ey:
			yon = 4 if n.z > 0.0 else 5
		var k := Vector4i(int(g.x), int(g.y), int(g.z), yon)
		var s: int = kume.get(k, -1)
		if s < 0:
			s = kp.size()
			kume[k] = s
			kp.append(Vector3.ZERO)
			kn.append(Vector3.ZERO)
			kw.append(0.0)
		kp[s] += g
		kn[s] += n
		kw[s] += 1.0
		ki[i] = s
	var yonler := PackedVector3Array()
	for j in ISIN:
		var r := sqrt((j + 0.5) / ISIN)
		var f := j * 2.39996323
		yonler.append(Vector3(r * cos(f), r * sin(f), sqrt(maxf(1.0 - r * r, 0.0))) * 1.35)
	var agir := PackedFloat32Array()
	for j in ADIM:
		var u := (j + 1.0) / (ADIM + 1.0)
		agir.append(u * u)
	var bas_y := pay + 0.8 / HUCRE
	var ham := PackedFloat32Array()
	ham.resize(kp.size())
	for s in kp.size():
		var p := kp[s] / kw[s]
		var n := kn[s].normalized()
		if n == Vector3.ZERO:
			ham[s] = 1.0
			continue
		var bas := smoothstep(bas_y, bas_y + 2.5, p.y)
		var o := p + n * lerpf(CIKIS, BAS_UZAK, bas)
		var t := n.cross(Vector3.RIGHT if absf(n.x) < 0.7 else Vector3.UP).normalized()
		var b := n.cross(t)
		var acik := 0.0
		for d: Vector3 in yonler:
			var w := t * d.x + b * d.y + n * d.z
			var q := o
			var e := 1.0
			for j in ADIM:
				q += w
				if dolu[int(q.x) + nx * (int(q.y) + ny * int(q.z))] != 0:
					e = agir[j]
					break
			acik += e
		ham[s] = lerpf(acik / ISIN, 1.0, bas * (1.0 - BAS_GUC))
	# Komşu kümelerle yumuşat (iki tur; yalnız benzer yöne bakanlar)
	for tur in 2:
		var yeni := ham.duplicate()
		for k: Vector4i in kume:
			var s: int = kume[k]
			var top := ham[s] * 2.0
			var say := 2.0
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for dz in range(-1, 2):
						var q: int = kume.get(Vector4i(k.x + dx, k.y + dy, k.z + dz, k.w), -1)
						if q >= 0 and q != s:
							top += ham[q]
							say += 1.0
			yeni[s] = top / say
		ham = yeni
	var r := PackedByteArray()
	r.resize(V.size())
	for i in V.size():
		r[i] = clampi(roundi(ham[ki[i]] * 255.0), 0, 255)
	return r
