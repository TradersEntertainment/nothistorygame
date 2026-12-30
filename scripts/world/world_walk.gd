class_name WorldWalk
extends Node
## Tek haritada her yer yürünür: dünyanın görüntüsü (SiegeField + HornWorld) çarpışmasız kurulur; bu düğüm onu
## görünenle birebir katılaştırır. Her World1453.build sonrası eklenir, kurulum karelere yayılır (yükleme takılmaz).
##   · Arazi (LowPoly.terrain, "terrain" metalı): görünen üçgenlerin kendisi; bölgenin oynanış alanında (keep) da
##     (orada dünya zemini bölümün zeminiyle aynı ya da hemen altında: döşeme bitince dünyaya inilir). Alınmayanlar:
##     dünyanın suyu (bölümün kendi su kuralı geçerli) ve bölümün verdiği delikler (hendek, lağım: add_holes).
##   · Büyük ağlar (sur, kule, kilise, Ayasofya, Galata, birleşik süs parçaları): ağın üçgenleri. Işıklı/saydam/
##     gölgelendirici malzemeler (pencere ışıkları, su, duman, alev) alınmaz.
##   · Çoklu ağlar (MultiMesh: evler, çadırlar, kiliseler): örnek başına yönlü kutu (insan, at boyundakiler alınmaz).
##   · HIZ: oyuncunun (ve kameranın) YAKIN çevresi önce ve BUDGET_MS ile katılaşır; ötesi ağır ağır, karede ortalama UZAK_MS ile. Oyuncu
##     yürüdükçe önüne gelen parça öne alınır, ışınlanırsa ayağının altı hemen. Üçgenler iş parçacığında dizilir.
##   · Su: oyuncu dünyanın suyuna (Haliç, Boğaz, Marmara; oynanış alanı dışı) girerse yüzer (ortak parça: player/su.gd),
##     kıyıya, iskeleye ya da merdivene kendi çıkar. Otomatik testte kıyıdaki son güvenli yerine döner.

const Bekle := preload("res://scripts/veri/bekle.gd")

const MM_MIN_W := 2.5       # çoklu ağ örneği: en az bu genişlik (yatay)
const MM_MIN_H := 2.3       # ve bu yükseklik
const MI_MIN := 1.2         # tek ağ: yatayda ya da düşeyde en az bu
const BUDGET_MS := 12       # bir karede en çok bu kadar kurulum
const YAKIN := 140.0        # oyuncunun ve kameranın çevresi (m): önce burası, bütün bütçeyle
const UZAK_MS := 2.5        # ötesi: karede ortalama bu kadar (uzun süren parçanın fazlası sonraki karelerden düşülür)
const DILIM := 1500         # bir şekilde en çok bu kadar üçgen: büyük ağın kurulumu tek kareyi doldurmasın
const SIRA_SN := 0.5        # bekleyenlerin oyuncuya göre yeniden sıralanma aralığı
const ELDE := 4000          # bu kadar köşeden azı iş parçacığına verilmez (beklemesi hesabından uzun)
const ONDE := 4             # aynı anda en çok bu kadar ağ iş parçacığında dizilir
const YER_DEGIS := 20.0     # oyuncu bu kadar yürüyünce bekleyenler yeniden sıralanır
const ISINLANMA := 40.0     # oyuncu iki bakış arasında bundan çok yer değiştirdiyse ışınlanmıştır

var world: SiegeField
var keep: Array = []          # dünya çerçevesinde (world.keep)
var holes: Array = []         # dünya çerçevesinde: burada dünya zemini katılaşmaz (bölümün kendi çukuru, suyu)
var body: StaticBody3D
var done := false
const EMANET := preload("res://scripts/acikdunya/emanet.gd")
var butce := BUDGET_MS      # oyuncu kurulumu beklerken artırılır (yol.gd)
var shapes := 0
var boxes := 0
var tris := 0
var _en_cok: Array = []       # yalnız WORLD_PROF: [[üçgen, düğüm yolu]…]
var _prof := OS.has_environment("WORLD_PROF")
var _sea_y := 0.0             # sahne çerçevesinde deniz yüzü
var _land := Vector3.INF      # oyuncunun sudan önceki son güvenli yeri (sahne)
var _land_body: Node3D        # o yer hareketli bir şeyin (gemi güvertesi) üstündeyse: oraya göre
var _land_local := Vector3.ZERO
var _player: Player
# Şekil sahibi → kaynağı (MeshInstance3D ya da [MultiMeshInstance3D, örnek]). Kaynağı sonradan gizlenen şekil
# (FallenCity'nin boşalttığı cadde, saklanan bina) kapatılır: görünmeyen evin kutusu görünmez duvar olmasın.
var _src := {}
var _cur: Variant = null
## HIZ A3: denetimin bir turu bu sürede biter (gizlenen evin çarpışması en geç bu kadar sonra kapanır). Eskiden her fizik adımında
## 400 şekil: 25 FPS'te karede ~1000 yoklama, bütün tur 0,1 sn'de bir baştan
const SYNC_TUR := 0.9
var _sync_pay := 0.0
## Oyuncunun uyanacağı yer (sahne): yol.gd sahne değişirken yazar, zemin oradan başlayarak katılaşır. Dünya oyuncudan önce kurulur;
## 18'de uyanılan konak sıranın sonunda kalıyor, örtü 8-11 sn boşuna bekliyordu. INF: oyuncunun durduğu yer
static var ilk_yer := Vector3.INF
var _splash_t := 0.0
var _wet_t := 0.0
const WET_WAIT := 0.8
const YUZME_MENZIL := 60.0      # kıyıdan bu kadar açılanı akıntı geri iter
var _su: Node


## Bölümün kendi çukurları (yerel dikdörtgenler, bölge çerçevesinde): orada dünya zemini katılaşmaz
static func add_holes(w: SiegeField, rects_local: Array) -> void:
	var ww := w.get_node_or_null("WorldWalk") as WorldWalk if w else null
	if ww == null:
		return
	var xf := w.transform.affine_inverse()
	for r: Rect2 in rects_local:
		ww.holes.append(World1453.world_rect(xf, r))


static func attach(w: SiegeField) -> WorldWalk:
	if w == null or w.has_node("WorldWalk") or OS.has_environment("NO_WORLDWALK"):
		return null
	var ww := WorldWalk.new()
	ww.name = "WorldWalk"
	ww.world = w
	ww.keep = w.keep
	w.add_child(ww)
	return ww


func _ready() -> void:
	add_to_group("world_walk")
	body = StaticBody3D.new()
	body.name = "WalkSolids"
	world.add_child(body)
	_sea_y = (world.transform * Vector3(0.0, World1453.SEA_Y, 0.0)).y
	_build()


## Kurulacaklar: [düğüm, arazi mi] (yeri değişmez). Sıraları _yol'da (yakından uzağa), oradaki uzaklıkları _uzk'ta; işi biten geride kalır
var _is_sira: Array = []
var _kutu := PackedFloat32Array()        # öğe başına ağın yatay kutusu: x0, z0, x1, z1
var _arazi := PackedByteArray()
var _yol := PackedInt32Array()
var _uzk := PackedFloat32Array()
var _is_i := 0
var _diz_is := -1             # iş parçacığındaki sıralama: 12 bin parça tek karede 90 ms sürüyordu
var _diz := {}
var _atla := {}               # sıralama sürerken biten öğeler: yeni sırada geçilir
var _atla_bas := 0
var _borc := 0.0              # uzaktakilerin bütçe hesabı (ms): eksiye düşünce beklenir
var _dilim: Array = []        # iş parçacığının dizdiği üçgen parçaları, sırayla şekle çevrilir: [PackedVector3Array, Transform3D]
var _dilim_i := 0
var _hat: Array = []          # iş parçacığındaki ağlar, sırayla: [düğüm, görev, sonuç dizisi, yakın mı]
var _acele := false           # ışınlanıldı: yeni yerin çevresi bitene dek büyük bütçe
var _multi_i := -1            # yarım kalan çoklu ağın sıradaki örneği
var _bak_t := 0
var _bak_yer := Vector3.INF
var _sure := {"topla": 0, "dizi": 0, "sekil": 0, "coklu": 0}      # yalnız WORLD_PROF (µs)


func _build() -> void:
	# Dünyanın kurulumu (lite yolunda kareye yayılır) bitmeden ağlar eksik olur: bir kare bekle
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var list: Array = []
	_collect(world, list)
	var topla := Time.get_ticks_msec() - t0
	_sure["topla"] = topla * 1000
	for n: Node in list:
		var ar := n.has_meta("terrain")
		var k := _yatay_kutu(n)
		_yol.append(_is_sira.size())
		_is_sira.append([n, ar])
		_arazi.append(int(ar))
		for x in [k.x, k.y, k.z, k.w]:
			_kutu.append(x)
	_sirala(true)
	if ilk_yer != Vector3.INF:      # örtü bunu bekliyor: süre nereye gidiyor (YOL_YER satırıyla birlikte okunur)
		var arazi := Array(_yol).filter(func(i: int) -> bool: return _arazi[i] == 1)
		print("WORLDWALK ilk_yer topla_ms=%d parca=%d arazi=%d yakin=%s" % [topla, list.size(), arazi.size(), arazi.slice(0, 4).map(func(i: int) -> Array:
			var n: Node = _is_sira[i][0]
			return [String(n.name), snappedf(_kutu_uzak(_kutu, i, ilk_yer), 0.1), (n as MeshInstance3D).mesh.get_faces().size() / 3 if n is MeshInstance3D else 0])])
	list.clear()
	await get_tree().process_frame
	while _is_i < _yol.size() or _dilim_i < _dilim.size() or not _hat.is_empty():
		if not is_inside_tree() and EMANET.tasinir(self):
			await tree_entered      # dünya sıradaki bölüme taşınıyor: kurulum orada kaldığı yerden sürer
		if not is_inside_tree() or not is_instance_valid(world):
			return
		_kare()
		await get_tree().process_frame
	if not is_instance_valid(world):
		return
	_cur = null
	_diz_bekle()
	_is_sira.clear()
	_yol.clear()
	_kutu.clear()
	# Kurulum sürerken gizlenen kaynaklar (kurulum karelere yayılır)
	var anahtar := _src.keys()
	for i in anahtar.size():
		_esle(anahtar[i])
		if i % 600 == 599:
			await get_tree().process_frame
			if not is_inside_tree() and EMANET.tasinir(self):
				await tree_entered
			if not is_inside_tree() or not is_instance_valid(world):
				return
	done = true
	if _prof or GameState.autotest:
		print("WORLDWALK region=%s shapes=%d boxes=%d tris=%d ms=%d" % [world.region_name, shapes, boxes, tris, Time.get_ticks_msec() - t0])
	if _prof:
		print("WORLDWALK_SURE ms: %s" % str(_sure))
		_en_cok.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for e: Array in _en_cok.slice(0, 10):
			print("WORLDWALK_EN_COK ucgen=%d %s" % e)
		_en_cok.clear()


## Bir karelik kurulum. Yakındakiler butce kadar; uzaktakiler ortalama UZAK_MS (bekleyen bir örtü varsa, butce artırılmışsa, tam hız)
func _kare() -> void:
	var now := Time.get_ticks_msec()
	if now - _bak_t > int(SIRA_SN * 1000.0):
		var y := _odak()
		if not y.is_empty() and (_bak_yer == Vector3.INF or _bak_yer.distance_to(y[0]) > YER_DEGIS):
			var isin := _bak_yer != Vector3.INF and _bak_yer.distance_to(y[0]) > ISINLANMA
			_acele = _acele or isin
			_sirala(isin or GameState.autotest)
		_bak_t = now
	if _diz_is >= 0 and WorkerThreadPool.is_task_completed(_diz_is):
		_diz_bekle()
	var tam := butce > BUDGET_MS or GameState.autotest
	var en := float(maxi(butce, 40) if _acele else butce)
	var t0 := Time.get_ticks_usec()
	_borc = minf(_borc + UZAK_MS, UZAK_MS)
	while _is_i < _yol.size() or _dilim_i < _dilim.size() or not _hat.is_empty():
		var yakin: bool = tam or (_is_i < _yol.size() and _uzk[_is_i] < YAKIN) or _dilim_yakin or (not _hat.is_empty() and _hat[0][3])
		var gecen := (Time.get_ticks_usec() - t0) / 1000.0
		if gecen >= en:
			return
		if not yakin:
			_acele = false
			if _borc <= 0.0:
				return
		var u := Time.get_ticks_usec()
		if not _adim(yakin):
			return            # iş parçacığı sürüyor: sıradaki karede bakılır
		if not yakin:
			_borc -= (Time.get_ticks_usec() - u) / 1000.0


var _dilim_yakin := false
var _yakin_is := false


## Tek küçük iş: bir parça şekle çevrilir, çoklu ağın bir dilimi kurulur ya da sıradaki ağ iş parçacığına verilir. false: iş parçacığı bekleniyor
func _adim(yakin: bool) -> bool:
	if _dilim_i < _dilim.size():
		var d: Array = _dilim[_dilim_i]
		_dilim[_dilim_i] = null
		_dilim_i += 1
		if is_instance_valid(_cur):
			_koy(_sekil(d[0]), d[1], (d[0] as PackedVector3Array).size() / 3)
		if _dilim_i >= _dilim.size():
			_dilim.clear()
			_dilim_i = 0
			_dilim_yakin = false
		return true
	if not _hat.is_empty() and WorkerThreadPool.is_task_completed(_hat[0][1]):
		var h: Array = _hat.pop_front()
		Bekle.gorev(h[1])
		_cur = h[0]
		_dilim = h[2]
		_dilim_yakin = h[3] and not _dilim.is_empty()
		return true
	if _is_i >= _yol.size() or _hat.size() >= ONDE:
		return false
	var e: Array = _is_sira[_yol[_is_i]]
	if not is_instance_valid(e[0]) or (_is_i >= _atla_bas and _atla.has(_yol[_is_i])):
		_is_i += 1
		return true
	_cur = e[0]
	if e[0] is MultiMeshInstance3D:
		var u := Time.get_ticks_usec()
		_multi_i = _multi(e[0], world.global_transform.affine_inverse(), maxi(_multi_i, 0))
		_sure["coklu"] += Time.get_ticks_usec() - u
		if _multi_i < 0:
			_is_i += 1
		return true
	_is_i += 1
	_yakin_is = yakin
	if e[1]:
		_terrain(e[0], world.global_transform.affine_inverse())
	else:
		_mesh(e[0], world.global_transform.affine_inverse())
	return true


## Kurulumun çevresinde toplandığı yerler (sahne): uyanılacak yer ya da oyuncu, bir de kamera (ara sahne başka yeri gösterebilir)
func _odak() -> Array:
	var l: Array = []
	if ilk_yer != Vector3.INF:
		l.append(ilk_yer)
	else:
		var o := get_tree().get_first_node_in_group("player") as Node3D
		if o != null and o.is_inside_tree():
			l.append(o.global_position)
	var kam := get_viewport().get_camera_3d()
	if kam != null:
		l.append(kam.global_position)
	return l


## Bekleyenler: yakın arazi, yakın ağlar, uzak arazi, uzak ağlar; her küme yakından uzağa. Yer, üstündeki evlerden ve surlardan önce
## katılaşır (18'in kıyısında uyanan oyuncu boşluğa düşüyordu). Yarım kalan çoklu ağ yerinde sürer
## simdi: ışınlanınca ve kurulumun başında hemen; yürürken iş parçacığında (bitene dek eski sırayla sürer)
func _sirala(simdi: bool) -> void:
	_diz_bekle()
	var l := _odak()
	_bak_yer = l[0] if not l.is_empty() else Vector3.INF
	var bas := _is_i + (1 if _multi_i > 0 else 0)
	_diz = {"bas": bas, "l": PackedVector3Array(l), "kalan": _yol.slice(bas), "kutu": _kutu, "arazi": _arazi}
	if simdi:
		_dizer(_diz)
		_diz_koy()
	else:
		_diz_is = WorkerThreadPool.add_task(_dizer.bind(_diz), false, "yuru_sira")


static func _dizer(v: Dictionary) -> void:
	var l: PackedVector3Array = v["l"]
	var kalan: PackedInt32Array = v["kalan"]
	var kutu: PackedFloat32Array = v["kutu"]
	var arazi: PackedByteArray = v["arazi"]
	var g := PackedInt64Array()
	var u := PackedFloat32Array()
	g.resize(kalan.size())
	u.resize(kalan.size())
	for j in kalan.size():
		var i := kalan[j]
		var d := 0.0 if l.is_empty() else INF
		for p in l:
			d = minf(d, _kutu_uzak(kutu, i, p))
		u[j] = d
		g[j] = (roundi((minf(d, 9e5) + (0.0 if d < YAKIN else 2e6) + (0.0 if arazi[i] == 1 else 1e6)) * 1000.0) << 24) | j
	g.sort()
	var yol := PackedInt32Array()
	var uzk := PackedFloat32Array()
	yol.resize(g.size())
	uzk.resize(g.size())
	for j in g.size():
		var i: int = g[j] & 0xFFFFFF
		yol[j] = kalan[i]
		uzk[j] = u[i]
	v["yol"] = yol
	v["uzk"] = uzk


## Süren sıralama varsa bitmesini bekler ve yerine koyar
func _diz_bekle() -> void:
	if _diz_is < 0:
		return
	Bekle.gorev(_diz_is)
	_diz_is = -1
	_diz_koy()


func _diz_koy() -> void:
	var bas := _is_i + (1 if _multi_i > 0 else 0)
	for j in range(int(_diz["bas"]), bas):      # sıralama sürerken alınanlar
		_atla[_yol[j]] = true
	_atla_bas = bas
	_yol.resize(bas)
	_yol.append_array(_diz["yol"])
	_uzk.resize(bas)
	_uzk.append_array(_diz["uzk"])
	_diz = {}


## Ağın yatay kutusu (x0, z0, x1, z1); ağı olmayanda sınırsız: uzaklığı 0
static func _yatay_kutu(n: Node) -> Vector4:
	var mi := n as GeometryInstance3D
	if mi == null or (mi is MeshInstance3D and (mi as MeshInstance3D).mesh == null) or (mi is MultiMeshInstance3D and (mi as MultiMeshInstance3D).multimesh == null):
		return Vector4(-INF, -INF, INF, INF)
	var k := mi.global_transform * mi.get_aabb()
	return Vector4(k.position.x, k.position.z, k.end.x, k.end.z)


## i numaralı kutunun p'ye yatay uzaklığı (içindeyse 0)
static func _kutu_uzak(kutu: PackedFloat32Array, i: int, p: Vector3) -> float:
	return Vector2(p.x - clampf(p.x, kutu[i * 4], kutu[i * 4 + 2]), p.z - clampf(p.z, kutu[i * 4 + 1], kutu[i * 4 + 3])).length()


## Çoklu ağ örneğinin dönüşümü: kurulumda yazılan "xforms" (başsız sunucu MultiMesh dönüşümünü saklamaz) ya da MultiMesh
static func inst_xf(mmi: MultiMeshInstance3D, i: int) -> Transform3D:
	var xfs: Array = mmi.get_meta("xforms", [])
	return xfs[i] if i < xfs.size() else mmi.multimesh.get_instance_transform(i)


## Çoklu ağın bir örneğini gizler (ölçek ~0). "xforms" da güncellenir: WorldWalk ve denetimler aynı şeyi görür.
static func hide_inst(mmi: MultiMeshInstance3D, i: int) -> void:
	var h := Transform3D(Basis().scaled(Vector3.ONE * 0.0001), inst_xf(mmi, i).origin)
	mmi.multimesh.set_instance_transform(i, h)
	var xfs: Array = mmi.get_meta("xforms", [])
	if i < xfs.size():
		xfs[i] = h
		mmi.set_meta("xforms", xfs)


## Gizli örnek: "xforms"ta ya da (başsız sunucu dışında) MultiMesh'te ölçeği ~0 (bazı yerler yalnız MultiMesh'i küçültür)
static func _inst_hidden(mmi: MultiMeshInstance3D, i: int) -> bool:
	if inst_xf(mmi, i).basis.get_scale().length() < 0.05:
		return true
	return DisplayServer.get_name() != "headless" and i < mmi.multimesh.instance_count \
		and mmi.multimesh.get_instance_transform(i).basis.get_scale().length() < 0.05


func _hidden(src: Variant) -> bool:
	if src is Array:
		var mmi = src[0]
		if not is_instance_valid(mmi) or not (mmi as Node3D).is_visible_in_tree():
			return true
		return _inst_hidden(mmi, int(src[1]))
	return not is_instance_valid(src) or not (src as Node3D).is_visible_in_tree()


## Bütün şekilleri kaynağın görünürlüğüne göre hemen açar/kapatır (alan boşaltıldıktan sonra çağrılır). Döner: kapalı sayısı
func sync() -> int:
	var off := 0
	for k: Array in _kume:
		k[3] = -1      # dolaşan denetim baştan bakar
	_ks = 0
	for own in _src:
		off += int(_esle(own))
	return off


func _esle(own: int) -> bool:
	var h := _hidden(_src[own])
	if body.is_shape_owner_disabled(own) != h:
		body.shape_owner_set_disabled(own, h)
	return h


func _collect(n: Node, out: Array) -> void:
	if n == body or n is Person or n is Soldier:
		return
	if n is Node3D and not (n as Node3D).visible:
		return
	if n.has_meta("no_walk"):
		return                    # görünür kaplama (sokak döşemesi): zemin altındaki arazidir
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _skip_mat(m: Material) -> bool:
	if m == null:
		return false
	if m is ShaderMaterial:
		return true
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return b.emission_enabled or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	return false


func _in_keep(p: Vector3) -> bool:
	for r in keep:
		if (r as Rect2).has_point(Vector2(p.x, p.z)):
			return true
	return false


func _in_hole(p: Vector3) -> bool:
	for r in holes:
		if (r as Rect2).has_point(Vector2(p.x, p.z)):
			return true
	return false


## Arazi: üçgenler dünya çerçevesinde. Oynanış alanında dünyanın suyu ve bölümün delikleri atlanır
func _terrain(mi: MeshInstance3D, inv: Transform3D) -> void:
	var u := Time.get_ticks_usec()
	var f := mi.mesh.get_faces()
	_sure["dizi"] += Time.get_ticks_usec() - u
	var sonuc: Array = []
	_ver(sonuc, _terrain_diz.bind(sonuc, f, inv * mi.global_transform, keep.duplicate(), holes.duplicate()), f.size() < ELDE)


## İş parçacığında: düğüme dokunmaz
func _terrain_diz(sonuc: Array, f: PackedVector3Array, xf: Transform3D, kl: Array, hl: Array) -> void:
	f = xf * f
	var out := PackedVector3Array()
	for i in range(0, f.size(), 3):
		var m := (f[i] + f[i + 1] + f[i + 2]) / 3.0
		var p := Vector2(m.x, m.z)
		var at := false
		for r: Rect2 in hl:
			if r.has_point(p):
				at = true
				break
		if not at:
			for r: Rect2 in kl:
				if r.has_point(p):
					at = World1453.is_water(m.x, m.z)
					break
		if at:
			continue
		out.append(f[i])
		out.append(f[i + 1])
		out.append(f[i + 2])
	sonuc.append_array(_bol(out, Transform3D.IDENTITY))


func _mesh(mi: MeshInstance3D, inv: Transform3D) -> void:
	if mi.mesh == null or _skip_mat(mi.material_override):
		return
	var xf := inv * mi.global_transform
	var ab := xf * mi.get_aabb()
	if maxf(ab.size.x, ab.size.z) < MI_MIN and ab.size.y < MI_MIN:
		return
	if _in_keep(ab.get_center()) and ab.size.x < 200.0 and ab.size.z < 200.0:
		return
	# Ölçek/eğiklik varsa üçgenlere işlenir (ölçekli içbükey şekil güvenilmez)
	var sc := xf.basis.get_scale()
	var olcekli := absf(sc.x - 1.0) > 0.01 or absf(sc.y - 1.0) > 0.01 or absf(sc.z - 1.0) > 0.01
	var yer := Transform3D.IDENTITY if olcekli else xf.orthonormalized()
	var boy := 0
	for s in mi.mesh.get_surface_count():
		boy += maxi(mi.mesh.surface_get_array_index_len(s), mi.mesh.surface_get_array_len(s)) if mi.mesh is ArrayMesh else 0
	var u := Time.get_ticks_usec()
	var diziler: Array = []
	# Kabartmalı kiremit çatı: çarpışma sade yüzden (Props.cati_sade); çizilen ağ aynı
	var sade: bool = mi.mesh.has_meta("yuru_yuz")
	if sade:
		diziler.append([mi.mesh.get_meta("yuru_yuz"), PackedInt32Array()])
	for s in (0 if sade else mi.mesh.get_surface_count()):
		if mi.material_override == null and _skip_mat(mi.mesh.surface_get_material(s)):
			continue
		var arr := mi.mesh.surface_get_arrays(s)
		# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		diziler.append([arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()])
	_sure["dizi"] += Time.get_ticks_usec() - u
	if not diziler.is_empty():
		var sonuc: Array = []
		_ver(sonuc, _mesh_diz.bind(sonuc, diziler, xf if olcekli else Transform3D.IDENTITY, olcekli, yer), boy < ELDE and not sade)


## İş parçacığında: düğüme dokunmaz
func _mesh_diz(sonuc: Array, diziler: Array, xf: Transform3D, olcekli: bool, yer: Transform3D) -> void:
	var faces := PackedVector3Array()
	for d: Array in diziler:
		var v: PackedVector3Array = d[0]
		var idx: PackedInt32Array = d[1]
		if idx.is_empty():
			faces.append_array(v)
		else:
			var ilk := faces.size()
			faces.resize(ilk + idx.size())
			for k in idx.size():
				faces[ilk + k] = v[idx[k]]
	sonuc.append_array(_bol(xf * faces if olcekli else faces, yer))


## Üçgen dizisi en çok DILIM üçgenlik parçalara
static func _bol(f: PackedVector3Array, yer: Transform3D) -> Array:
	var out: Array = []
	var adet := ceili(f.size() / 3.0 / DILIM)
	for i in adet:
		out.append([f.slice(f.size() / 3 * i / adet * 3, f.size() / 3 * (i + 1) / adet * 3) if adet > 1 else f, yer])
	return out


func _ver(sonuc: Array, is_: Callable, elde: bool) -> void:
	if elde:
		is_.call()
		_dilim = sonuc
		_dilim_yakin = _yakin_is and not sonuc.is_empty()
	else:
		_hat.append([_cur, WorkerThreadPool.add_task(is_, false, "world_walk"), sonuc, _yakin_is])


## Çoklu ağın örnekleri, [from]'dan başlayarak bir dilim. Döner: sıradaki örnek, bittiyse -1
func _multi(mm_i: MultiMeshInstance3D, inv: Transform3D, from: int) -> int:
	var mm := mm_i.multimesh
	if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D:
		return -1
	if _skip_mat(mm_i.material_override):
		return -1
	var base := inv * mm_i.global_transform
	var mab := mm.mesh.get_aabb()
	# Örnek dönüşümleri kurulurken düğüme yazılır (Scenery.scatter, Kit.batch); yoksa MultiMesh'ten okunur
	var xfs: Array = mm_i.get_meta("xforms", [])
	var n := xfs.size() if not xfs.is_empty() else (mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count)
	var son := mini(from + 48, n)
	for i in range(from, son):
		var ixf := base * (xfs[i] as Transform3D if not xfs.is_empty() else mm.get_instance_transform(i))
		var sc := ixf.basis.get_scale()
		var size := mab.size * sc
		if maxf(size.x, size.z) < MM_MIN_W or size.y < MM_MIN_H:
			continue
		if _inst_hidden(mm_i, i):
			continue
		var center := ixf * mab.get_center()
		if _in_keep(center):
			continue
		var bs := BoxShape3D.new()
		bs.size = size * Vector3(0.94, 1.0, 0.94)
		var own := body.create_shape_owner(body)
		body.shape_owner_add_shape(own, bs)
		body.shape_owner_set_transform(own, Transform3D(ixf.basis.orthonormalized(), center))
		_src[own] = [mm_i, i]
		shapes += 1
		boxes += 1
	return son if son < n else -1


func _sekil(faces: PackedVector3Array) -> ConcavePolygonShape3D:
	var u := Time.get_ticks_usec()
	var cp := ConcavePolygonShape3D.new()
	cp.backface_collision = true
	cp.set_faces(faces)
	_sure["sekil"] += Time.get_ticks_usec() - u
	return cp


func _koy(cp: ConcavePolygonShape3D, xf: Transform3D, ucgen: int) -> void:
	var own := body.create_shape_owner(body)
	body.shape_owner_add_shape(own, cp)
	body.shape_owner_set_transform(own, xf)
	if _cur != null and not (_cur as Node).has_meta("terrain"):
		_src[own] = _cur
	shapes += 1
	tris += ucgen
	if _prof:
		_en_cok.append([ucgen, str((_cur as Node).get_path()) if _cur is Node else "?"])


# ---------------------------------------------------------------- su

func _physics_process(delta: float) -> void:
	_splash_t -= delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	var p := _player.global_position
	var wp := world.global_transform.affine_inverse() * p
	if _player.is_on_floor() and p.y > _sea_y + 0.4 and _player.ladder == null:
		# Işınlanmanın ilk karesinde is_on_floor eski yerden kalır: suyun üstü kara sayılmasın
		if _in_keep(wp) or not World1453.is_water(wp.x, wp.z):
			_land = p + Vector3(0, 0.1, 0)
			_land_body = _floor_body()
			if _land_body:
				_land_local = _land_body.global_transform.affine_inverse() * _land
		return
	if p.y > _sea_y + 0.2 or _splash_t > 0.0 or _land == Vector3.INF or _player.frozen:
		_wet_t = 0.0
		return
	if _player.move_mode != "walk" or _player.pinned or not _player.gravity_on:
		_wet_t = 0.0
		return
	if _player.powers and (_player.powers.flying or _player.powers.landing):
		_wet_t = 0.0
		return
	# Oynanış alanında: bölümün suyu çarpışmasız (bölümün kendi kuralı yoksa oyuncu batar gider): zeminsiz ve denizin
	# 4 m altına batmışsa. Dışarıda: dünyanın suyu
	var deep := p.y < _sea_y - 4.0 and not _player.is_on_floor()
	# Oynanış alanındaki deniz de denizdir: kıyıdan yürüyen ya da güverteden düşen yüzer (dibinde yürünüyordu)
	var suda := p.y < _sea_y - 1.1 and yuzulur_mu(p) and not (GameState.autotest and not GameState.pace)
	if _in_keep(wp):
		if not deep and not suda:
			_wet_t = 0.0
			return
	elif not World1453.is_water(wp.x, wp.z) and not suda:
		_wet_t = 0.0
		return
	# Bölümlerin kendi su kuralları önce gelir (düşeni tayfa çeker, kayık alır, hapse girilir: oyuncuyu dondururlar):
	# bir süre kimse almazsa dünya kıyıya çıkarır
	_wet_t += delta
	if _wet_t < WET_WAIT:
		return
	_wet_t = 0.0
	_splash_t = 1.0
	if (suda or World1453.is_water(wp.x, wp.z)) and not (GameState.autotest and not GameState.pace):
		if not is_instance_valid(_su):
			_su = (load("res://scripts/player/su.gd") as GDScript).call("kur", self, _sea_y, {"kendi": false, "menzil": YUZME_MENZIL,
				"cikis": func() -> Array: return [_kara_yeri()]})
		if _su.call("basla"):
			print("WORLDWALK_WATER yuzuyor pos=%s" % p)
			return
	# Su değil, bölümün zeminsiz boşluğu (ya da otomatik test): kıyıya dön
	Audio.sfx("dalis", 1.5)
	_player.velocity = Vector3.ZERO
	_player.global_position = _kara_yeri()
	print("WORLDWALK_WATER pos=%s" % p)


## p'nin üstü ve çevresi açık deniz mi (gemi ambarı, mahzen, hendek değil). Haliç yanındaki ova suya kıyı çizgisinden önce girer: orası da deniz
func yuzulur_mu(p: Vector3) -> bool:
	var wp := world.global_transform.affine_inverse() * p
	if not World1453.is_water(wp.x, wp.z) and not (wp.z > 4.6 and wp.z < 560.0 and wp.x >= World1453.HORN_S_X and wp.x < World1453.HORN_S_X + 20.0 and not _in_keep(wp)):
		return false
	var uz := world.get_world_3d().direct_space_state
	var o := Vector3(p.x, _sea_y - 0.3, p.z)
	var haric: Array[RID] = []
	if is_instance_valid(_player):
		haric.append(_player.get_rid())
	if not uz.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3(0, 3.5, 0), 1, haric)).is_empty():
		return false
	var acik := 0
	for i in 8:
		if uz.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * 4.0, 1, haric)).is_empty():
			acik += 1
	return acik >= 4      # rıhtımın dibi yarım açıktır, ambarın içi kapalı


## Oyuncunun sudan önce bastığı son yer (gemi güvertesiyse gemiyle birlikte gider)
func _kara_yeri() -> Vector3:
	return _land_body.global_transform * _land_local if is_instance_valid(_land_body) else _land


## Dolaşan denetim: tur SYNC_TUR sn'ye yayılır; sonradan gizlenen/gösterilen dünya parçaları bir saniye içinde uyar.
## Çoklu ağın örneklerine yalnız dönüşümleri değiştiyse (tampon özeti) tek tek bakılır: binlerce kutu her saniye yeniden soruluyordu
func _process(delta: float) -> void:
	if not done or _src.is_empty():
		return
	if _kume.is_empty():
		_kume_kur()
	_sync_pay = minf(_sync_pay + float(_kume.size()) * delta / SYNC_TUR, float(_kume.size()))
	var kalan := SYNC_KARE
	while _sync_pay >= 1.0 and kalan > 0:
		var k: Array = _kume[_ki]
		var kaynak: Variant = k[0]
		var sah: PackedInt32Array = k[1]
		if _ks == 0:
			var gor := is_instance_valid(kaynak) and (kaynak as Node3D).is_visible_in_tree()
			var ozet := 0
			if gor and kaynak is MultiMeshInstance3D:
				ozet = _cok_ozet(kaynak)
			if k[3] == int(gor) and k[4] == ozet:
				_sync_pay -= 1.0
				_ki = (_ki + 1) % _kume.size()
				continue
			k[3] = int(gor)
			k[4] = ozet
		var son := mini(_ks + kalan, sah.size())
		for i in range(_ks, son):
			var h: bool = k[3] == 0 or not is_instance_valid(kaynak) or (not (k[2] as PackedInt32Array).is_empty() and _inst_hidden(kaynak, k[2][i]))
			if body.is_shape_owner_disabled(sah[i]) != h:
				body.shape_owner_set_disabled(sah[i], h)
		kalan -= son - _ks
		_ks = son
		if _ks >= sah.size():
			_ks = 0
			_sync_pay -= 1.0
			_ki = (_ki + 1) % _kume.size()


const SYNC_KARE := 200      # değişen kümelerde bir karede en çok bu kadar şekil
## Kaynağına göre şekiller: [kaynak, sahipler, örnekler (tek ağda boş), son görünürlük (-1: bakılmadı), son özet]
var _kume: Array = []
var _ki := 0
var _ks := 0                # kümenin içinde kalınan yer


func _kume_kur() -> void:
	var yer := {}
	for own: int in _src:
		var src: Variant = _src[own]
		var kay: Variant = src[0] if src is Array else src
		var no: int = (kay as Object).get_instance_id() if is_instance_valid(kay) else 0
		if not yer.has(no):
			yer[no] = _kume.size()
			_kume.append([kay if no != 0 else null, PackedInt32Array(), PackedInt32Array(), -1, 0])
		var k: Array = _kume[yer[no]]
		k[1].append(own)
		if src is Array:
			k[2].append(int(src[1]))
	_ki = 0
	_ks = 0


## Örnek dönüşümlerinin özeti: "xforms" ve (başsız sunucu dışında) MultiMesh'in kendi tamponu
static func _cok_ozet(mmi: MultiMeshInstance3D) -> int:
	var o := hash(mmi.get_meta("xforms", []))
	return o if DisplayServer.get_name() == "headless" or mmi.multimesh == null else o ^ (hash(mmi.multimesh.buffer) << 1)


## Oyuncunun bastığı gövde (gemi güvertesi gibi hareket edebilen; dünyanın kendi gövdesi değil)
func _floor_body() -> Node3D:
	for i in _player.get_slide_collision_count():
		var c := _player.get_slide_collision(i)
		if c.get_normal().y > 0.6:
			var b := c.get_collider() as Node3D
			if b and b != body:
				return b
	return null


## Taşınırken kimse istemeyip silinen dünyanın süren işleri beklenir (o sırada ağaçta değildir, _exit_tree çalışmaz)
func _notification(ne: int) -> void:
	if ne == NOTIFICATION_PREDELETE:
		_isleri_bekle()


func _exit_tree() -> void:
	if EMANET.tasinir(self):
		return            # dünya sıradaki bölüme taşınıyor: katılar ve süren kurulum onunla gider
	_isleri_bekle()
	if is_instance_valid(body):
		body.queue_free()


func _isleri_bekle() -> void:
	if _diz_is >= 0:
		Bekle.gorev(_diz_is)
		_diz_is = -1
	for h: Array in _hat:
		Bekle.gorev(h[1])
	_hat.clear()
