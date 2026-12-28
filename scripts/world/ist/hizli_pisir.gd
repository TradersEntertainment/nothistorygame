extends RefCounted
## AÇIK DÜNYA P7 · TOPLU PİŞİRME. Bir yüzeyde toplanan üçgenlerin köşe dizileri. Eskiden World1453.bake ve ordugâhın uzak ağı
## her köşe için ayrı ayrı SurfaceTool.set_color / set_normal / add_vertex çağırıyordu (v2 kurulumunun en uzun iki işi).
## Burada bir parçanın köşeleri tek çağrıda dönüşür (Transform3D * PackedVector3Array) ve eklenir: üçgen sırası, yer, yön ve
## renk aynı. Aynı ağın (Props'un ortak kutusu, çadır örneği) dizileri bir pişirme boyunca bir kez okunur.
## class_name YOK: preload ile kullanılır.

const Kap := preload("res://scripts/world/ist/hizli_pisir.gd")

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var mat: Material
var uvli := false
var uv2li := false


## Yüzeyin dizinsiz (üçgen sırasında açılmış) köşeleri: [yer, yön, renk, doku yeri, renk düz mü]; bozuk yüzeyde []
## onb: çağıranın bu pişirmelik sözlüğü (ağ + yüzey → dizi)
static func acik(m: Mesh, si: int, onb: Dictionary) -> Array:
	var od: Dictionary = onb.get_or_add(m, {})
	if not od.has(si):
		od[si] = ac(m.surface_get_arrays(si))
	return od[si]


## Ham yüzey dizilerini açar (yalnız hesap: iş parçacığında da çalışır; gelen dizilere yazmaz)
static func ac(arr: Array) -> Array:
	# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
	if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return []
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vs
	if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array and (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == vs.size():
		a[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
	if arr[Mesh.ARRAY_COLOR] is PackedColorArray and (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() == vs.size():
		a[Mesh.ARRAY_COLOR] = arr[Mesh.ARRAY_COLOR]
	if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array and (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == vs.size():
		a[Mesh.ARRAY_TEX_UV] = arr[Mesh.ARRAY_TEX_UV]
	if arr[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		a[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.deindex()
		a = st.commit_to_arrays()
	var dc: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var dolu := true
	for q in dc:
		if q.a != 1.0:
			dolu = false
			break
	return [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array(), dc,
		a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array(), dolu]


## Ayrı pişirme (World1453.bake'in ayri'si): yüzeyin ham dizileri ana iş parçacığında okunur (çizim motoruna sorulur), açma, dönüşüm
## ve ekleme bitir() ile iş parçacığında, aynı sırayla yapılır. onb: bu pişirmenin kutuları; ortak: pişirmeler arasında ham diziler
static func ham(m: Mesh, si: int, onb: Dictionary, ortak: Dictionary) -> Array:
	var od: Dictionary = onb.get_or_add(m, {})
	if not od.has(si):
		var oh: Dictionary = ortak.get_or_add(m, {})
		if not oh.has(si):
			oh[si] = m.surface_get_arrays(si)
		var arr: Array = oh[si]
		od[si] = [arr, null] if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array else []
	return od[si]


var bek: Array = []       # sırası gelecek parçalar: [ham kutusu, dönüşüm, yön tabanı, renk, renkli]

func ekle_sonra(k: Array, t: Transform3D, nb: Basis, col: Color, renkli: bool) -> void:
	if not (k[0][Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		bek.append([k, t, nb, col, renkli])


func bitir() -> void:
	for b: Array in bek:
		var k: Array = b[0]
		if k[1] == null:
			k[1] = ac(k[0])
		ekle(k[1], b[1], b[2], b[3], b[4])
	bek.clear()


## acik() yüzeyini t ile dönüştürüp ekler. col: parçanın rengi; renkli: köşe rengi varsa col ile çarpılır. Döner: köşe sayısı
func ekle(a: Array, t: Transform3D, nb: Basis, col: Color, renkli: bool) -> int:
	if a.is_empty():
		return 0
	var dv: PackedVector3Array = a[0]
	var k := dv.size()
	v.append_array(t * dv)
	n.append_array(yonler(nb, a[1], k))
	var dc: PackedColorArray = a[2]
	if renkli and dc.size() == k:
		if col.r == 1.0 and col.g == 1.0 and col.b == 1.0 and a[4]:
			c.append_array(dc)
		else:
			var rc := PackedColorArray()
			rc.resize(k)
			for i in k:
				var q := dc[i]
				rc[i] = Color(col.r * q.r, col.g * q.g, col.b * q.b, 1.0)
			c.append_array(rc)
	else:
		duz_renk(Color(col.r, col.g, col.b, 1.0), k)
	if uvli:
		var du: PackedVector2Array = a[3]
		if du.size() != k:
			du = PackedVector2Array()
			du.resize(k)
		uv.append_array(du)
	return k


func duz_renk(col: Color, k: int) -> void:
	var rc := PackedColorArray()
	rc.resize(k)
	rc.fill(col)
	c.append_array(rc)


## Tek köşe (seyrek yollar: çatı prizması, kumaş)
func kose(p: Vector3, yon: Vector3, col: Color) -> void:
	v.append(p)
	n.append(yon)
	c.append(col)


## Yönler nb ile döner, boyu 1 kalır. Her yönde eşit ölçekte (parçaların çoğu) tek çağrı; ezik ölçekte tek tek.
static func yonler(nb: Basis, dn: PackedVector3Array, k: int) -> PackedVector3Array:
	var r: PackedVector3Array
	if dn.size() != k:
		r = PackedVector3Array()
		r.resize(k)
		r.fill((nb * Vector3.UP).normalized())
		return r
	var lx := nb.x.length()
	var tol := lx * 1e-5
	if absf(nb.y.length() - lx) < tol and absf(nb.z.length() - lx) < tol and absf(nb.x.dot(nb.y)) < tol * lx and absf(nb.x.dot(nb.z)) < tol * lx and absf(nb.y.dot(nb.z)) < tol * lx:
		return Transform3D(Basis(nb.x / lx, nb.y / lx, nb.z / lx), Vector3.ZERO) * dn
	r = PackedVector3Array()
	r.resize(k)
	var son := Vector3.INF
	var s := Vector3.UP
	for i in k:
		var q := dn[i]
		if q != son:
			son = q
			s = (nb * q).normalized()
		r[i] = s
	return r


func bos() -> bool:
	return v.is_empty() and bek.is_empty()


## Yüzey dizileri. dizinli: aynı köşeler birleşir (SurfaceTool.index; uzaklık ağları için gerekli)
func diziler(dizinli: bool) -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	if uvli:
		a[Mesh.ARRAY_TEX_UV] = uv
	if uv2li:
		a[Mesh.ARRAY_TEX_UV2] = uv2
	if not dizinli:
		return a
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.index()
	return st.commit_to_arrays()
