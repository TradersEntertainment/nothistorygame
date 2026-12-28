extends RefCounted
## AĞ BİRLEŞTİR: çok sayıda ağ örneğini malzeme başına tek yüzeyde toplar (ör. 48 m'lik hücrenin bütün evleri). Çıkan ağ SurfaceTool.append_from ile
## toplanandan ayırt edilemez; iki farkı var: ağın dizileri bir kez okunur (append_from her örnekte ekran kartından geri okuyordu) ve hesap iş
## parçacığında yapılabilir: oyun sürerken kare bölünmez. class_name YOK: preload ile kullanılır.
##   var b := BIRLES.new()      b.ekle(anahtar, malzeme, ağ, yüzey, [Transform3D, …])      # ana iş parçacığında; aynı anahtar tek yüzey olur
##   b.basla()      … b.bitti() …      var m := b.ag()                                     # basla'sız ag() SurfaceTool ile yerinde toplar
##   BIRLES.birak()                                                                        # okunmuş dizileri bırakır (iş bitince)
## Sınama: tests/_cevre/hiz_ist.gd, BIRLES=1 (iki yol bit bit aynı mı)

const Bekle := preload("res://scripts/veri/bekle.gd")

const Kayit := preload("res://scripts/level/kurulu_kayit.gd")
const TANINAN := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]

static var _ham := {}         # ağ → {yüzey → dizileri}
static var hep_eski := OS.get_environment("BIRLES_ESKI") == "1"      # sınama: her şey SurfaceTool ile, yerinde

var eski := false             # true: SurfaceTool yolu (tanınmayan yüzey; sınama)
var _gr: Array = []           # [malzeme, dizi imzası, [[diziler, [Transform3D], ağ, yüzey], …]]
var _yeri := {}
var _diz: Array = []
var _ag: ArrayMesh
var _is := -1


## İş sürerken bırakılan (bölüm kapandı, hücre uzaklaştı) nesne işin bitmesini bekler: iş bu nesneye yazıyor
func _notification(ne: int) -> void:
	if ne == NOTIFICATION_PREDELETE and _is >= 0:
		Bekle.gorev(_is)


static func birak() -> void:
	_ham.clear()


static func _oku(m: Mesh, si: int) -> Array:
	var od: Dictionary = _ham.get_or_add(m, {})
	if not od.has(si):
		od[si] = m.surface_get_arrays(si)
	return od[si]


static func _imza(a: Array) -> int:
	var k := 0
	for i in a.size():
		if a[i] == null:
			continue
		if not i in TANINAN:
			return -1
		k |= 1 << i
	return k if k & (1 << Mesh.ARRAY_VERTEX) and k & (1 << Mesh.ARRAY_INDEX) else -1


func ekle(anahtar: String, mat: Material, m: Mesh, si: int, yer: Array) -> void:
	var a := _oku(m, si)
	var im := _imza(a)
	if not _yeri.has(anahtar):
		_yeri[anahtar] = _gr.size()
		_gr.append([mat, 0, []])
	var g: Array = _gr[_yeri[anahtar]]
	eski = eski or im < 0
	g[1] = int(g[1]) | im          # yüzey, parçalarındaki dizilerin hepsini taşır; olmayanı boş değerle dolar
	(g[2] as Array).append([a, yer, m, si])


func bos() -> bool:
	return _gr.is_empty()


func basla() -> void:
	if not (eski or hep_eski) and _is < 0 and _diz.is_empty() and not _gr.is_empty():
		_is = WorkerThreadPool.add_task(_hesapla.bind(Kayit.ag_isde), false, "ag_birlestir")


func bitti() -> bool:
	return _is < 0 or WorkerThreadPool.is_task_completed(_is)


## İş parçacığını toplar (bitmediyse bekler)
func bekle() -> void:
	if _is >= 0:
		Bekle.gorev(_is)
		_is = -1


func ag() -> ArrayMesh:
	bekle()
	if eski or _diz.is_empty():
		return _eski_ag()
	if _ag == null:
		_ag = _kur()
	for i in _gr.size():
		_ag.surface_set_material(i, _gr[i][0])
	return _ag


func _hesapla(kur: bool) -> void:
	for g: Array in _gr:
		_diz.append(_topla(g[2], int(g[1])))
	if kur:
		_ag = _kur()


func _kur() -> ArrayMesh:
	var m := ArrayMesh.new()
	for d: Array in _diz:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	return m


static func _topla(l: Array, im: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	var nvar := im & (1 << Mesh.ARRAY_NORMAL) != 0
	var tvar := im & (1 << Mesh.ARRAY_TANGENT) != 0
	var cvar := im & (1 << Mesh.ARRAY_COLOR) != 0
	var uvar := im & (1 << Mesh.ARRAY_TEX_UV) != 0
	for p: Array in l:
		var a: Array = p[0]
		var dv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var di: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for xf: Transform3D in p[1]:
			var ilk := v.size()
			v.append_array(xf * dv)
			if nvar and a[Mesh.ARRAY_NORMAL] == null:
				n.resize(v.size())
			elif nvar:
				n.append_array(Transform3D(xf.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			if tvar:
				var dt := PackedFloat32Array()
				if a[Mesh.ARRAY_TANGENT] == null:
					dt.resize(dv.size() * 4)
				else:
					dt = a[Mesh.ARRAY_TANGENT]
				for j in range(0, dt.size(), 4):
					var q := xf.basis * Vector3(dt[j], dt[j + 1], dt[j + 2])
					t.append_array([q.x, q.y, q.z, 1.0])      # SurfaceTool da yönü 1 yazar
			if cvar and a[Mesh.ARRAY_COLOR] == null:
				var siyah := PackedColorArray()
				siyah.resize(dv.size())
				siyah.fill(Color.BLACK)
				c.append_array(siyah)
			elif cvar:
				c.append_array(a[Mesh.ARRAY_COLOR])
			if uvar and a[Mesh.ARRAY_TEX_UV] == null:
				u.resize(v.size())
			elif uvar:
				u.append_array(a[Mesh.ARRAY_TEX_UV])
			var i0 := ix.size()
			ix.append_array(di)
			if ilk > 0:
				for j in range(i0, ix.size()):
					ix[j] += ilk
	var r: Array = []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = v
	if nvar:
		r[Mesh.ARRAY_NORMAL] = n
	if tvar:
		r[Mesh.ARRAY_TANGENT] = t
	if cvar:
		r[Mesh.ARRAY_COLOR] = c
	if uvar:
		r[Mesh.ARRAY_TEX_UV] = u
	r[Mesh.ARRAY_INDEX] = ix
	return r


func _eski_ag() -> ArrayMesh:
	var am := ArrayMesh.new()
	for g: Array in _gr:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in g[2]:
			for xf: Transform3D in p[1]:
				st.append_from(p[2], p[3], xf)
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, g[0])
	return am
