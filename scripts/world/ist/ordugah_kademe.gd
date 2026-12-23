extends Node
## F1: ordugâhın kademeli ağları. Yüzlerce çadır, ev ve figür her uzaklıkta tam ağla (4.000–27.000 üçgen, 7 çizim) çiziliyordu. Burada her
## örnek kendi uzaklığına göre dört ağdan birini kullanır:
##   0  özgün ağ (kendi düğümünde)
##   1  sade ağ (figürde renk köşeden, ötekinde özgün doku)
##   2, 3  tek parça sade ağ, rengi dokudan örneklenmiş köşe rengi (uzakta doku kırpışmaz, benek olmaz)
## 1–3 aynı ağın 96 m'lik bölgedeki bütün örnekleri için tek çoklu ağdır (hücre hücre değil). Sade ağlar iş parçacığında çıkar, diskte
## saklanır, hazır oldukça devreye girer; o zamana dek özgün ağ görünür. Uzak bölge bir kez yazılır, sonra dokunulmaz.
## Yer, çarpışma, malzeme ve oyunun baktığı düğümler (`multimesh`, "xforms", "crowd_spec") aynı kalır.
## ORDUKADEME=0: kapalı (karşılaştırma).

const DIZIN := "user://ordugah_sade"
const SURUM := 5
const TEMEL := 5.7                              # eşikler bu boydaki (köşegen, m) eşya için; küçük eşya daha yakında sadeleşir
const ESIK := [26.0, 62.0, 140.0]
const HEDEF := [1100, 300, 80]
const KISI_ESIK := [11.0, 38.0, 90.0]
const KISI_HEDEF := [1900, 420, 90]
const SUR_ESIK := [150.0, 260.0]                # örnek sırasını başka betiklerin kullandığı kümeler (surdakiler; tekmelenen eşya): bütün düğüm
const SUR_HEDEF := [420, 90]
const MAL_ESIK := [45.0, 110.0]
const MAL_HEDEF := [260, 70]
const KIT_ESIK := [25.0, 48.0, 100.0]           # birleşik kit hücresi (~18 m)
const KIT_PAY := [0.32, 0.10, 0.03]
const BOLGE := 96.0

var _aile := {}              # ağ + malzeme + bölge → {"ag", "is": [3], "kume": [], "havuz": [3], "say", "ust", "kutu", "es", "p": son bakılan yer, "tek"}
var _sira: Array = []
var _i := 0
var _tek: Array = []         # tekil düğümler: görünürlük aralığı zinciri
var _degis: Array = []       # [çoklu ağ, iş]: zemin örtüsünün taş modeli (örneklerini zemin.gd akıtır) yerinde sadeleşir
var _is := {}                # iş anahtarı → {"ag", "hedef", "yuz", "yol", "boya", "sonuc", "gorev"}
var _son := Vector3.INF
var _kare := 0
var _kok: Node3D
var _gorulen := {}
var _olc := OS.get_environment("ORDUKADEME") == "2"
var _olcum := Vector3.ZERO
var _bitti := false
static var _hazir := {}      # iş anahtarı → ArrayMesh ya da null
static var _renk_m: StandardMaterial3D


static func kur(kok: Node3D) -> void:
	if OS.get_environment("ORDUKADEME") == "0" or kok.has_node("Kademe"):
		return
	var d := (load("res://scripts/world/ist/ordugah_kademe.gd") as GDScript).new() as Node
	d.name = "Kademe"
	d.process_mode = Node.PROCESS_MODE_ALWAYS    # giriş kartında da dağılım kurulsun
	d.process_priority = 1000                    # kamera bu karedeki yerini almış olsun
	d.set("_kok", kok)
	kok.add_child(d)


## Köşe rengi: dokusuz, sönük, iki yüzlü
static func renk_malzeme() -> StandardMaterial3D:
	if _renk_m == null:
		_renk_m = StandardMaterial3D.new()
		_renk_m.vertex_color_use_as_albedo = true
		_renk_m.vertex_color_is_srgb = true
		_renk_m.roughness = 0.92
		_renk_m.metallic_specular = 0.25
		_renk_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _renk_m


## Bölüm eşyasını kurduktan sonra çağrılır (ilk kare, sonra bir kez daha: geç eklenenler)
func _topla(kok: Node3D) -> void:
	for n in kok.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if _gorulen.has(g.get_instance_id()):
			continue
		_gorulen[g.get_instance_id()] = true
		if String(g.name).begins_with("Ortu_m_") and g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh.mesh != null:
			var om := (g as MultiMeshInstance3D).multimesh
			var ou := _say(om.mesh)
			if ou > 600:
				_degis.append([om, _iste(om.mesh, 420, ou, false, null)])
			continue
		if g.has_meta("kademe_ag"):
			_hazir_kume(g as MultiMeshInstance3D)
			continue
		if g.has_meta("kademe_yok") or g.has_meta("soft") or _ayri(g, kok):
			continue
		if g.visibility_range_begin > 0.0:      # uzak kutu siluet (surdakiler): aynısının sadesi
			if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null and (g as MultiMeshInstance3D).multimesh.mesh != null:
				var um := (g as MultiMeshInstance3D).multimesh
				if _say(um.mesh) > 400 and g.material_override is StandardMaterial3D and _boyanir(um.mesh, g.material_override):
					_degis.append([um, _iste(um.mesh, 90, _say(um.mesh), true, g.material_override)])
			continue
		if g is MultiMeshInstance3D:
			_coklu(g as MultiMeshInstance3D)
		elif g is MeshInstance3D:
			_tekil(g as MeshInstance3D)
	_sira = _aile.values()
	for k: String in _is:
		var q: Dictionary = _is[k]
		if int(q["gorev"]) != -1 or _hazir.has(k):
			continue
		q["gorev"] = WorkerThreadPool.add_task(_hesap.bind(q), false, "ordugah sade")


## Göğün, ağacın, dökümhanenin düğümleri ve canlı kişiler kendi düzeninde kalır
func _ayri(g: Node, kok: Node) -> bool:
	var p := g
	while p != null and p != kok:
		if p is Skeleton3D or p is CharacterBody3D or p is Person or String(p.name) in ["Hava", "DokumYeri", "MutfakYeri", "CityPanorama"]:
			return true
		p = p.get_parent()
	return false


static func _say(m: Mesh) -> int:
	if not m is ArrayMesh:
		return 0
	var u := 0
	for i in m.get_surface_count():
		if (m as ArrayMesh).surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return 0
		var ix := (m as ArrayMesh).surface_get_array_index_len(i)
		u += (ix if ix > 0 else (m as ArrayMesh).surface_get_array_len(i)) / 3
	return u


## Rengi köşeye alınabilir mi: bütün yüzeyler düz StandardMaterial3D (saydam, ışıyan, ayrıntılı değil)
static func _boyanir(m: Mesh, ust: Material) -> bool:
	for i in m.get_surface_count():
		var t := (ust if ust != null else m.surface_get_material(i)) as StandardMaterial3D
		if t == null or t.emission_enabled or t.detail_enabled or t.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			return false
	return true


func _coklu(mi: MultiMeshInstance3D) -> void:
	var mm := mi.multimesh
	if mm == null or mm.mesh == null or mm.use_custom_data or mm.transform_format != MultiMesh.TRANSFORM_3D or mm.visible_instance_count == 0:
		return
	if mi.visibility_range_end > 0.0 and not mi.has_meta("crowd_twin"):      # şehir evleri: kendi uzak ağı var
		return
	var u := _say(mm.mesh)
	if EsyaFizik._ag_kume.has(mm.mesh) or String(mi.name).begins_with("Props_"):      # tekmelenen eşya: örnek sırası oyunun elinde
		_zincir(mi, u, MAL_ESIK, MAL_HEDEF)
		return
	var kisi := mi.has_meta("crowd_spec")
	if kisi and str((mi.get_meta("crowd_spec") as Dictionary).get("side", "O")) == "B":      # surdakiler: WallCrowd ve FarSway örnek sırasını kullanır
		_zincir(mi, u, SUR_ESIK, SUR_HEDEF)
		return
	var xs: Array = mi.get_meta("xforms", [])      # yoksa örneklerini başka betik yürütüyor olabilir: dokunma
	if xs.is_empty() and mm.use_colors and mi.has_meta("no_walk") and mm.mesh.get_aabb().size.x > 1.9 and mm.mesh.get_aabb().size.y > 3.0:
		for i in mm.instance_count:      # uzak çadırlar (scenery.gd _coklu_cadir): kaydı silinmiş, yerleri sabit
			xs.append(mm.get_instance_transform(i))
	if u < 200 or xs.size() != mm.instance_count or xs.is_empty():
		return
	var kose := mm.mesh.get_aabb().size.length() * (xs[0] as Transform3D).basis.get_scale().x
	if kose > 40.0:
		return
	var h: Array = KISI_HEDEF if kisi else [HEDEF[0], mini(HEDEF[1], u * 45 / 100), HEDEF[2]]
	var olc := 1.0 if kisi else clampf(kose / TEMEL, 0.18, 2.6)
	var es: Array = (KISI_ESIK if kisi else ESIK).map(func(e: float) -> float: return e * olc)
	var ust := mi.material_override
	var yr := (mi.global_transform * (xs[0] as Transform3D)).origin / BOLGE
	var a := "%d|%d|%d|%d" % [mm.mesh.get_instance_id(), ust.get_instance_id() if ust != null else 0, floori(yr.x), floori(yr.z)]
	if not _aile.has(a):
		var boya := not mm.use_colors and _boyanir(mm.mesh, ust)
		var is_: Array = []
		for i in 3:
			is_.append(_iste(mm.mesh, h[i], u, boya and (i > 0 or kisi or mm.mesh.get_surface_count() > 2), ust))
		_aile[a] = {"ag": mm.mesh, "is": is_, "kume": [], "havuz": [null, null, null], "say": 0, "ust": ust, "p": Vector3.INF, "tek": -1}
	if (_aile[a]["is"] as Array) != ["", "", ""]:
		_kume_ekle(_aile[a], mi, xs, es)
	if mi.has_meta("crowd_twin") and is_instance_valid(mi.get_meta("crowd_twin")):
		(mi.get_meta("crowd_twin") as Node3D).visible = false      # kutu siluet: yerine aynı figürün sade ağı
		mi.visibility_range_end = 0.0


## Örnek sırasına dokunulmayan küme: uzakta bütün düğüm yerini sade ikizine bırakır
func _zincir(mi: MultiMeshInstance3D, u: int, es: Array, h: Array) -> void:
	if u < 400 or mi.visibility_range_end > 0.0 or mi.multimesh.use_colors or not _boyanir(mi.multimesh.mesh, mi.material_override):
		return
	var is_: Array = []
	for i in 2:
		is_.append(_iste(mi.multimesh.mesh, h[i], u, true, mi.material_override))
	_tek.append({"mi": mi, "is": is_, "esik": es})


func _kume_ekle(a: Dictionary, mi: MultiMeshInstance3D, xs: Array, es: Array) -> void:
	var mm := mi.multimesh
	var ab := mm.mesh.get_aabb()
	var gx := mi.global_transform
	var kutu := (gx * (xs[0] as Transform3D)) * ab
	var yer := PackedVector3Array()
	var renk := PackedColorArray()
	var dx: Array = []
	for i in xs.size():
		var x: Transform3D = gx * (xs[i] as Transform3D)
		kutu = kutu.merge(x * ab)
		dx.append(x)
		yer.append(x.origin)
		if mm.use_colors:
			renk.append(mm.get_instance_color(i))
	(a["kume"] as Array).append({"mi": mi, "xs": xs, "dx": dx, "yer": yer, "renk": renk, "esik": es, "c": kutu.get_center(), "r": kutu.size.length() * 0.5,
		"katman": mi.layers, "kd": PackedByteArray(), "goz": false, "tek": -1})
	a["say"] += xs.size()
	a["kutu"] = (a["kutu"] as AABB).merge(kutu) if a.has("kutu") else kutu
	a["es"] = maxf(a.get("es", 0.0), es[2])


## Sadesi elle verilmiş çoklu ağ (ot): "kademe_ag" [ağ ya da null × 3], "kademe_esik" [3], örnekler "olc_xf"
func _hazir_kume(mi: MultiMeshInstance3D) -> void:
	var a := "%d|h" % mi.multimesh.mesh.get_instance_id()
	if not _aile.has(a):
		var is_: Array = []
		for m: Mesh in mi.get_meta("kademe_ag"):
			var k := ""
			if m != null:
				k = "%d|0" % m.get_instance_id()
				_hazir[k] = m
			is_.append(k)
		_aile[a] = {"ag": mi.multimesh.mesh, "is": is_, "kume": [], "havuz": [null, null, null], "say": 0, "ust": mi.material_override, "p": Vector3.INF, "tek": -1}
	_kume_ekle(_aile[a], mi, mi.get_meta("olc_xf"), mi.get_meta("kademe_esik"))


func _tekil(mi: MeshInstance3D) -> void:
	var u := _say(mi.mesh)
	if u < 900 or mi.skin != null or mi.visibility_range_end > 0.0 or mi.get_child_count() > 0:
		return
	var kose := (mi.global_transform.basis * mi.mesh.get_aabb().size).length()
	var kit := mi.has_meta("ordu_kit")
	if kose > (40.0 if kit else 15.0):
		return
	var olc := clampf(kose / TEMEL, 0.18, 2.6)
	var k := {"mi": mi, "is": [], "esik": KIT_ESIK if kit else ESIK.map(func(e: float) -> float: return e * olc)}
	var ust := mi.material_override
	if mi.mesh.get_surface_count() == 1 and mi.get_surface_override_material(0) != null:
		ust = mi.get_surface_override_material(0)
	var boya := not kit and _boyanir(mi.mesh, ust)
	for i in 3:
		(k["is"] as Array).append(_iste(mi.mesh, int(u * KIT_PAY[i]) if kit else HEDEF[i], u, boya and i > 0, ust))
	_tek.append(k)


## Sade ağın işi: özgün ağ zaten hedefe yakınsa "" (o kademe bir öncekini kullanır)
func _iste(m: Mesh, hedef: int, u: int, boya: bool, ust: Material) -> String:
	if u < hedef * 5 / 4 and not (boya and m.get_surface_count() > 1):
		return ""
	var k := "%d|%d|%d|%d" % [m.get_instance_id(), hedef, int(boya), ust.get_instance_id() if boya and ust != null else 0]
	if _hazir.has(k) or _is.has(k):
		return k
	var iz := hash([hedef, SURUM, boya, u, m.get_aabb()])
	var yuz: Array = []
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		iz = hash([iz, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_TEX_UV]])
		var y := {"a": a}
		if boya:
			var t := (ust if ust != null else m.surface_get_material(i)) as StandardMaterial3D
			y["ton"] = t.albedo_color
			y["kose"] = t.vertex_color_use_as_albedo
			y["kes"] = t.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			y["uv"] = [t.uv1_scale, t.uv1_offset, t.uv1_triplanar]
			y["doku"] = t.albedo_texture
			iz = hash([iz, t.albedo_color, t.uv1_scale, t.albedo_texture.resource_path if t.albedo_texture != null else "", t.albedo_texture.get_size() if t.albedo_texture != null else Vector2.ZERO])
		yuz.append(y)
	var yol := DIZIN + "/%x.res" % iz
	if boya and not FileAccess.file_exists(yol):
		for y: Dictionary in yuz:
			y["resim"] = _resim(y["doku"])
	_is[k] = {"ag": m, "hedef": hedef, "yuz": yuz, "yol": yol, "boya": boya, "sonuc": [], "gorev": -1}
	return k


static var _resimler := {}
static func _resim(t: Texture2D) -> Image:
	if t == null:
		return null
	if not _resimler.has(t.get_instance_id()):
		var im := t.get_image()
		if im != null and im.is_compressed():
			im.decompress()
		_resimler[t.get_instance_id()] = im
	return _resimler[t.get_instance_id()]


## İş parçacığı: yalnız diziler
static func _hesap(q: Dictionary) -> void:
	if FileAccess.file_exists(q["yol"]):
		return
	var alan := 0.0
	for y: Dictionary in q["yuz"]:
		var v: PackedVector3Array = y["a"][Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if y["a"][Mesh.ARRAY_INDEX] != null:
			ix = y["a"][Mesh.ARRAY_INDEX]
		if ix.is_empty():
			ix = PackedInt32Array(range(v.size()))
		for t in range(0, ix.size(), 3):
			alan += (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).length() * 0.5
		y["ix"] = ix
	var h := sqrt(2.0 * alan / float(q["hedef"]))
	if q["boya"]:
		q["sonuc"] = [boya_yuz(q["yuz"], h)]
		return
	var s: Array = []
	for y: Dictionary in q["yuz"]:
		s.append(sade_yuz(y["a"], y["a"][Mesh.ARRAY_VERTEX], y["ix"], h))
	q["sonuc"] = s


## Bütün yüzeyler tek ağ: köşeler h boyundaki hücrede ve baktığı yöne göre birleşir, renk o hücreye düşen yüzeyin dokusundan (alan ağırlıklı)
static func boya_yuz(yuzler: Array, h: float) -> Array:
	var yer := {}                       # hücre → [toplam, ağırlık]
	var no := {}                        # hücre + yön → köşe
	var kh: Array = []
	var kn := PackedVector3Array()
	var kr := PackedVector3Array()
	var ka := PackedFloat32Array()
	var son := PackedInt32Array()
	var gorulen := {}
	for y: Dictionary in yuzler:
		var a: Array = y["a"]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = y["ix"]
		var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var rk: PackedColorArray = a[Mesh.ARRAY_COLOR] if y["kose"] and a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var im: Image = y.get("resim")
		var ton: Color = y["ton"]
		var uo: Array = y["uv"]
		var duz: bool = uv.is_empty() or bool(uo[2])
		var ort := Vector3.ONE
		if im != null and duz:          # üç yönlü doku: ortalama renk
			var t := Vector3.ZERO
			for i in 256:
				var c := im.get_pixel((i % 16) * im.get_width() / 16, (i / 16) * im.get_height() / 16)
				t += Vector3(c.r, c.g, c.b)
			ort = t / 256.0
		for t in range(0, ix.size(), 3):
			var i0 := ix[t]
			var i1 := ix[t + 1]
			var i2 := ix[t + 2]
			var fn := (v[i2] - v[i0]).cross(v[i1] - v[i0])
			var al := fn.length() * 0.5 + 1e-7
			var c := ort
			if im != null and not duz:
				c = Vector3.ZERO
				var gor := 0.0
				for b: Vector3 in [Vector3(0.34, 0.33, 0.33), Vector3(0.7, 0.15, 0.15), Vector3(0.15, 0.7, 0.15), Vector3(0.15, 0.15, 0.7)]:
					var w := uv[i0] * b.x + uv[i1] * b.y + uv[i2] * b.z
					var px := im.get_pixel(int(fposmod(w.x * uo[0].x + uo[1].x, 1.0) * (im.get_width() - 1)), int(fposmod(w.y * uo[0].y + uo[1].y, 1.0) * (im.get_height() - 1)))
					c += Vector3(px.r, px.g, px.b)
					gor += px.a
				c *= 0.25
				if y["kes"] and gor < 1.6:
					continue
			if not rk.is_empty():
				var o := (rk[i0] + rk[i1] + rk[i2]) / 3.0
				c *= Vector3(o.r, o.g, o.b)
			c *= Vector3(ton.r, ton.g, ton.b)
			var q := [0, 0, 0]
			var hc := [Vector3i.ZERO, Vector3i.ZERO, Vector3i.ZERO]
			for j in 3:
				var i := ix[t + j]
				var hu := Vector3i((v[i] / h).floor())
				hc[j] = hu
				if not yer.has(hu):
					yer[hu] = [Vector3.ZERO, 0.0]
				yer[hu][0] += v[i] * al
				yer[hu][1] += al
				var n := nr[i] if not nr.is_empty() else fn.normalized()
				var na := n.abs()
				var yon := 0 if na.x > na.y and na.x > na.z else (2 if na.y > na.z else 4)
				if n[yon / 2] < 0.0:
					yon += 1
				var ky: int = no.get_or_add(Vector4i(hu.x, hu.y, hu.z, yon), kh.size())
				if ky == kh.size():
					kh.append(hu)
					kn.append(Vector3.ZERO)
					kr.append(Vector3.ZERO)
					ka.append(0.0)
				kn[ky] += n * al
				kr[ky] += c * al
				ka[ky] += al
				q[j] = ky
			if hc[0] == hc[1] or hc[1] == hc[2] or hc[0] == hc[2]:
				continue
			var sir := hc.duplicate()
			sir.sort()
			if gorulen.has(sir):        # iki yüzlü malzeme: aynı üç hücre bir kez
				continue
			gorulen[sir] = true
			son.append_array(q)
	if son.is_empty():
		return []
	var p := PackedVector3Array()
	var cl := PackedColorArray()
	for i in kh.size():
		var e: Array = yer[kh[i]]
		p.append(e[0] / e[1])
		kn[i] = kn[i].normalized() if kn[i].length_squared() > 1e-16 else Vector3.UP
		var c := kr[i] / ka[i]
		cl.append(Color(c.x, c.y, c.z))
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = p
	b[Mesh.ARRAY_NORMAL] = kn
	b[Mesh.ARRAY_COLOR] = cl
	b[Mesh.ARRAY_INDEX] = son
	return b


## Köşeler h boyundaki hücrelerde birleşir; doku adaları ayrı kalır (ada içinde doku yeri ortalanır, dikişte yırtık olmaz çünkü yer ortaktır).
## Motorun sadeleştiricisi parçalı adalı figürlerde 4.000 üçgende takılıyordu.
static func sade_yuz(a: Array, v: PackedVector3Array, ix: PackedInt32Array, h: float) -> Array:
	var n := v.size()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var rk: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	# aynı yerdeki aynı doku köşesi tek sayılır; üçgenle bağlı köşeler bir ada
	var ata := PackedInt32Array()
	ata.resize(n)
	var ayni := {}
	for i in n:
		ata[i] = ayni.get_or_add([v[i], uv[i] if not uv.is_empty() else Vector2.ZERO], i)
	for t in range(0, ix.size(), 3):
		var r := ix[t]
		while ata[r] != r:
			ata[r] = ata[ata[r]]
			r = ata[r]
		for j in [1, 2]:
			var q := ix[t + j]
			while ata[q] != q:
				ata[q] = ata[ata[q]]
				q = ata[q]
			if q != r:
				ata[q] = r
	var hucre := {}
	var yer := PackedVector3Array()      # hücrenin ortalama yeri
	var say := PackedFloat32Array()
	var kose := {}
	var yeni := PackedInt32Array()       # köşe → yeni köşe
	yeni.resize(n)
	var kh := PackedInt32Array()
	var ku := PackedVector2Array()
	var ku2 := PackedVector2Array()
	var kn := PackedVector3Array()
	var kr := PackedColorArray()
	var ks := PackedFloat32Array()
	var kt := PackedVector3Array()
	var kw := PackedFloat32Array()
	for i in n:
		var hi: int = hucre.get_or_add(Vector3i((v[i] / h).floor()), yer.size())
		if hi == yer.size():
			yer.append(Vector3.ZERO)
			say.append(0.0)
		yer[hi] += v[i]
		say[hi] += 1.0
		var r := i
		while ata[r] != r:
			ata[r] = ata[ata[r]]
			r = ata[r]
		var yi: int = kose.get_or_add(Vector2i(hi, r), kh.size())
		if yi == kh.size():
			kh.append(hi)
			ku.append(Vector2.ZERO)
			ku2.append(Vector2.ZERO)
			kn.append(Vector3.ZERO)
			kr.append(Color(0, 0, 0, 0))
			ks.append(0.0)
			kt.append(Vector3.ZERO)
			kw.append(1.0)
		yeni[i] = yi
		ks[yi] += 1.0
		if not uv.is_empty():
			ku[yi] += uv[i]
		if not uv2.is_empty():
			ku2[yi] += uv2[i]
		if not nr.is_empty():
			kn[yi] += nr[i]
		if not rk.is_empty():
			kr[yi] += rk[i]
		if not tg.is_empty():
			kt[yi] += Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])
			kw[yi] = tg[i * 4 + 3]
	var p := PackedVector3Array()
	p.resize(kh.size())
	var ty := PackedFloat32Array()
	for i in kh.size():
		p[i] = yer[kh[i]] / say[kh[i]]
		ku[i] /= ks[i]
		ku2[i] /= ks[i]
		kn[i] = kn[i].normalized() if kn[i].length_squared() > 1e-8 else Vector3.UP
		kr[i] = kr[i] / ks[i]
		if not tg.is_empty():
			var t := kt[i] - kn[i] * kt[i].dot(kn[i])
			t = t.normalized() if t.length_squared() > 1e-8 else kn[i].cross(Vector3(0.31, 0.87, 0.39)).normalized()
			ty.append_array([t.x, t.y, t.z, kw[i]])
	var son := PackedInt32Array()
	var gorulen := {}
	for t in range(0, ix.size(), 3):
		var q0 := yeni[ix[t]]
		var q1 := yeni[ix[t + 1]]
		var q2 := yeni[ix[t + 2]]
		var h0 := kh[q0]
		var h1 := kh[q1]
		var h2 := kh[q2]
		if h0 == h1 or h1 == h2 or h0 == h2:
			continue
		var z := mini(h0, mini(h1, h2))      # aynı üç hücre (aynı yönde) bir kez
		var k3 := Vector3i(h0, h1, h2) if z == h0 else (Vector3i(h1, h2, h0) if z == h1 else Vector3i(h2, h0, h1))
		if gorulen.has(k3):
			continue
		gorulen[k3] = true
		son.append_array([q0, q1, q2])
	if son.is_empty():
		return []
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = p
	if not uv.is_empty():
		b[Mesh.ARRAY_TEX_UV] = ku
	if not uv2.is_empty():
		b[Mesh.ARRAY_TEX_UV2] = ku2
	if not nr.is_empty():
		b[Mesh.ARRAY_NORMAL] = kn
	if not rk.is_empty():
		b[Mesh.ARRAY_COLOR] = kr
	if not tg.is_empty():
		b[Mesh.ARRAY_TANGENT] = ty
	b[Mesh.ARRAY_INDEX] = son
	return b


# ================================================================ her kare
func _process(_delta: float) -> void:
	if _olc:
		var t := Time.get_ticks_usec()
		_adim()
		t = Time.get_ticks_usec() - t
		_olcum = Vector3(_olcum.x + t, maxf(_olcum.y, t if _bitti else 0), _olcum.z + 1.0)
		if int(_olcum.z) % 100 == 0:
			print("KADEMEHIZ ortalama ", _olcum.x / 100.0, " us, en çok ", _olcum.y, " us, aile ", _sira.size())
			_olcum = Vector3(0, 0, _olcum.z)
	else:
		_adim()


func _adim() -> void:
	_kare += 1
	if _kare in [1, 45] and is_instance_valid(_kok):
		_bitti = false
		_topla(_kok)
		_son = Vector3.INF
	if not _bitti:
		_topla_sonuc()
	var cam := get_viewport().get_camera_3d()
	if cam == null or _sira.is_empty():
		return
	if _kare in [6, 40, 200]:
		_esle()
	var p := cam.global_position
	# sıçrayış (kesme): hepsi birden; yoksa sırayla, karede birkaç bölge
	var hepsi := p.distance_squared_to(_son) > 6.0
	_son = p
	if hepsi:
		for a: Dictionary in _sira:
			_dagit(a, p)
		return
	var bas := Time.get_ticks_usec()
	for q in mini(40, _sira.size()):
		_i = (_i + 1) % _sira.size()
		_dagit(_sira[_i], p)
		if Time.get_ticks_usec() - bas > 700:
			break


func _exit_tree() -> void:
	for k: String in _is:
		if int(_is[k]["gorev"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(_is[k]["gorev"]))
			_is[k]["gorev"] = -1


func _topla_sonuc() -> void:
	var kalan := 0
	var is_sayisi := 0
	var bas := Time.get_ticks_usec()
	for k: String in _is:
		var q: Dictionary = _is[k]
		if int(q["gorev"]) < 0:
			continue
		if (is_sayisi >= 6 and Time.get_ticks_usec() - bas > 8000) or not WorkerThreadPool.is_task_completed(int(q["gorev"])):      # karede en çok ~8 ms
			kalan += 1
			continue
		WorkerThreadPool.wait_for_task_completion(int(q["gorev"]))
		q["gorev"] = -1
		is_sayisi += 1
		var m: Mesh = q["ag"]
		var o: ArrayMesh = null
		if FileAccess.file_exists(q["yol"]):
			o = ResourceLoader.load(q["yol"], "ArrayMesh") as ArrayMesh
		elif not (q["sonuc"] as Array).has([]):
			o = ArrayMesh.new()
			for b: Array in q["sonuc"]:
				o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			DirAccess.make_dir_recursive_absolute(DIZIN)
			ResourceSaver.save(o, q["yol"])
		if o != null and q["boya"]:
			o.surface_set_material(0, renk_malzeme())
		elif o != null and o.get_surface_count() == m.get_surface_count():
			for i in m.get_surface_count():
				o.surface_set_material(i, m.surface_get_material(i))
		else:
			o = null
		_hazir[k] = o
		q["yuz"] = []
		q["sonuc"] = []
	if is_sayisi > 0:
		for a: Dictionary in _sira:
			a["p"] = Vector3.INF
			a["tek"] = -1
			for k: Dictionary in a["kume"]:
				k["tek"] = -1
	if kalan == 0:
		_bitti = true
		if OS.get_environment("ORDUKADEME") == "2":      # döküm: aile başına üçgenler
			for a: Dictionary in _sira:
				print("AILE u=", _say(a["ag"]), " n=", a["say"], " ", (a["is"] as Array).map(func(q: String) -> String: return ("-" if q == "" else "%d%s" % [_say(_hazir.get(q)) if _hazir.get(q) != null else -1, "b" if q.ends_with("|1|0") or "|1|" in q else ""])), " ", (a["kume"][0]["mi"] as Node).name if not (a["kume"] as Array).is_empty() else "", " ", (a["kume"][0]["mi"] as Node).get_meta("crowd_spec", {}) if not (a["kume"] as Array).is_empty() else "")
		_resimler.clear()
		for a: Dictionary in _sira:      # sonradan büyüyen aile
			for i in 3:
				if a["havuz"][i] != null and (a["havuz"][i] as MultiMeshInstance3D).multimesh.instance_count < int(a["say"]):
					(a["havuz"][i] as MultiMeshInstance3D).multimesh.instance_count = a["say"]
					for k: Dictionary in a["kume"]:
						k["goz"] = false
					a["p"] = Vector3.INF
		for q: Array in _degis:
			if _hazir.get(q[1]) != null:
				(q[0] as MultiMesh).mesh = _hazir[q[1]]
		for k: Dictionary in _tek:
			_tek_kur(k)


func _isaretle(c: GeometryInstance3D) -> void:
	for a: String in ["no_outline", "no_walk", "no_bake", "soft", "kademe_yok", "birlik_yok"]:
		c.set_meta(a, true)


func _havuz(a: Dictionary, i: int) -> MultiMesh:
	if a["havuz"][i] == null:
		var mi: MultiMeshInstance3D = a["kume"][0]["mi"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = mi.multimesh.use_colors
		mm.mesh = _hazir[a["is"][i]]
		mm.instance_count = a["say"]
		mm.visible_instance_count = 0
		var c := MultiMeshInstance3D.new()
		c.name = "Kademe%d" % (i + 1)
		c.multimesh = mm
		if mm.mesh.surface_get_material(0) != renk_malzeme():
			c.material_override = a["ust"]
		c.cast_shadow = mi.cast_shadow if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.custom_aabb = a["kutu"]
		_isaretle(c)
		add_child(c, true)
		a["havuz"][i] = c
	return (a["havuz"][i] as MultiMeshInstance3D).multimesh


## Bölgenin örneklerini uzaklığına göre dört ağa dağıtır; dağılım değişmediyse dokunmaz
func _dagit(a: Dictionary, p: Vector3) -> void:
	var kare := Engine.get_process_frames()
	var ku: AABB = a["kutu"]
	if p.distance_squared_to(a["p"]) < 1.0 and kare < int(a.get("bak", 0)):      # kıpırdamadık: yalnız arada bir görünürlük
		return
	var uzak: bool = p.distance_to(ku.get_center()) - ku.size.length() * 0.5 > float(a["es"])
	if uzak and a["tek"] == 3 and kare < int(a.get("bak", 0)):
		return
	a["p"] = p
	a["bak"] = kare + 90
	var degisti := false
	var bekle := false
	var hz := [true, _hazir.get(a["is"][0]) != null, _hazir.get(a["is"][1]) != null, _hazir.get(a["is"][2]) != null]
	var ilk := func(q: int) -> int:      # hazır olmayan kademe bir yakındakini kullanır
		while not hz[q]:
			q -= 1
		return q
	var kod := [0, ilk.call(1), ilk.call(2), ilk.call(3)]
	for k: Dictionary in a["kume"]:
		var mi: MultiMeshInstance3D = k["mi"]
		var gor := is_instance_valid(mi) and mi.is_visible_in_tree()
		if gor != k["goz"]:
			k["goz"] = gor
			degisti = true
		if not gor:
			continue
		var es: Array = k["esik"]
		var d := p.distance_to(k["c"])
		var r: float = k["r"]
		var tek: int = kod[3] if d - r > es[2] else (0 if d + r < es[0] else -1)
		if tek >= 0 and tek == k["tek"]:
			continue
		var kd := PackedByteArray()
		var yer: PackedVector3Array = k["yer"]
		kd.resize(yer.size())
		if tek >= 0:
			kd.fill(tek)
		else:
			for i in yer.size():
				var u := p.distance_to(yer[i])
				kd[i] = 0 if u < es[0] else kod[1 if u < es[1] else (2 if u < es[2] else 3)]
		if kd != k["kd"]:
			if not _kipirti_dur(k, mi):
				bekle = true
				continue
			k["kd"] = kd
			degisti = true
			_yakin(k, mi)
		k["tek"] = tek
	a["tek"] = 3 if uzak and hz[3] and not bekle else -1
	if bekle:
		a["bak"] = kare + 10
	if not degisti:
		return
	var say := [0, 0, 0]
	var ag: Array = [null, null, null]
	for k: Dictionary in a["kume"]:
		if not k["goz"]:
			continue
		var kd: PackedByteArray = k["kd"]
		var dx: Array = k["dx"]
		var renk: PackedColorArray = k["renk"]
		for i in kd.size():
			var q := kd[i] - 1
			if q < 0:
				continue
			if ag[q] == null:
				ag[q] = _havuz(a, q)
			(ag[q] as MultiMesh).set_instance_transform(say[q], dx[i])
			if not renk.is_empty():
				(ag[q] as MultiMesh).set_instance_color(say[q], renk[i])
			say[q] += 1
	for q in 3:
		var c: MultiMeshInstance3D = a["havuz"][q]
		if c != null:
			c.multimesh.visible_instance_count = say[q]
			c.visible = say[q] > 0


## Kalabalık kıpırtısı (crowd.gd idle_vary) örneğe sıra numarasıyla yazar: sıra değişmeden yenisi başlatılmaz, dönenler yerine gelir.
## Boş numarası kalmayan kümede kıpırtı başlamaz. true: sıra değişebilir
func _kipirti_dur(k: Dictionary, mi: MultiMeshInstance3D) -> bool:
	if not mi.has_meta("vary_base"):
		return true
	var b: Dictionary = mi.get_meta("vary_busy", {})
	if not k.has("dur"):
		if b.is_empty():
			return true
		k["dur"] = b.keys()
		for i in (mi.get_meta("vary_base") as Array).size():
			b[i] = true
		mi.set_meta("vary_busy", b)
		return false
	for i in k["dur"]:
		if b.has(i):
			return false
	k.erase("dur")
	mi.set_meta("vary_busy", {})
	return true


## Özgün düğümde yalnız yakındakiler kalır
func _yakin(k: Dictionary, mi: MultiMeshInstance3D) -> void:
	var kd: PackedByteArray = k["kd"]
	var xs: Array = k["xs"]
	var renk: PackedColorArray = k["renk"]
	var n := 0
	var kalan: Array = []
	for i in kd.size():
		if kd[i] == 0:
			mi.multimesh.set_instance_transform(n, xs[i])
			if not renk.is_empty():
				mi.multimesh.set_instance_color(n, renk[i])
			kalan.append(xs[i])
			n += 1
	mi.multimesh.visible_instance_count = n
	mi.layers = int(k["katman"]) if n > 0 else 0      # görünür örneği 0 olan çoklu ağı motor yine de bir kez çiziyor
	if mi.has_meta("vary_base"):
		if n > 0:
			mi.set_meta("vary_base", kalan)
		else:
			var b := {}
			for i in (mi.get_meta("vary_base") as Array).size():
				b[i] = true
			mi.set_meta("vary_busy", b)
			k["dur"] = []


func _tek_kur(k: Dictionary) -> void:
	if not is_instance_valid(k["mi"]) or k.has("cocuk"):
		return
	var mi: GeometryInstance3D = k["mi"]
	var es: Array = k["esik"]
	var son: GeometryInstance3D = mi
	k["cocuk"] = [null, null, null]
	for i in (k["is"] as Array).size():
		var o: Mesh = _hazir.get(k["is"][i])
		if o == null:
			continue
		var c: GeometryInstance3D
		if mi is MultiMeshInstance3D:
			var mm := (mi as MultiMeshInstance3D).multimesh.duplicate() as MultiMesh
			mm.mesh = o
			c = MultiMeshInstance3D.new()
			(c as MultiMeshInstance3D).multimesh = mm
		else:
			c = MeshInstance3D.new()
			(c as MeshInstance3D).mesh = o
		c.name = "Kademe%d" % (i + 1)
		c.cast_shadow = mi.cast_shadow if i == 0 and mi is MeshInstance3D else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_isaretle(c)
		son.visibility_range_end = es[i]
		c.visibility_range_begin = es[i]
		mi.add_child(c)
		k["cocuk"][i] = c
		son = c
	_esle_tek(k)


func _esle_tek(k: Dictionary) -> void:
	if not k["mi"] is MeshInstance3D:
		return
	var mi: MeshInstance3D = k["mi"]
	for i in 3:
		var c: MeshInstance3D = k["cocuk"][i]
		if c == null or c.mesh.surface_get_material(0) == renk_malzeme():
			continue
		c.material_override = mi.material_override
		for y in mini(c.mesh.get_surface_count(), mi.get_surface_override_material_count()):
			c.set_surface_override_material(y, mi.get_surface_override_material(y))


## Görünüş düzeni (look.gd) özgün düğümün malzemesini sonradan değiştirmiş olabilir: dokulu kademeler aynısını alır
func _esle() -> void:
	for k: Dictionary in _tek:
		if k.has("cocuk") and is_instance_valid(k["mi"]):
			_esle_tek(k)
	for a: Dictionary in _sira:
		var mi: MultiMeshInstance3D = a["kume"][0]["mi"] if not (a["kume"] as Array).is_empty() else null
		if mi == null or not is_instance_valid(mi):
			continue
		a["ust"] = mi.material_override
		for c: MultiMeshInstance3D in a["havuz"]:
			if c != null and c.multimesh.mesh.surface_get_material(0) != renk_malzeme():
				c.material_override = mi.material_override
