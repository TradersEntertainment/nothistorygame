extends Node
## UZAK ÖBEK: aynı ağ, aynı malzemeyle çizilen yüzlerce küçük çoklu ağı görüntü değişmeden birkaç büyük çizimde toplar.
## Kurulum (kurucuda tek satır): UzakObek.yaz(dugum); kalabalığın siluetleri için UzakObek.yaz_halk(Crowd.place(…)). Gerisini kendi yapar.
## Ayarlar: "ayar" sözlüğü (metre). UZAKOBEK0=1: kapalı, her küçük ağ eskisi gibi kendi çizilir. Başsız koşuda hiçbir şey yapmaz.
##
## İki kat, ikisi de sahne ağacında düğüm açmadan (doğrudan çizim sunucusunda):
##   ince: aynı yerdeki (ayar.ince m'lik hücre) kümeler hep birlikte çizilir, özgün düğümleri çizilmez.
##   kaba: büyük hücredekilerin tek çizimi; yalnız kamera hepsinden uzaktayken. Yaklaşınca yerini incelere bırakır (görünürlük üst
##   nesnesi: ikisi hiçbir karede birlikte çizilmez, hiçbir karede ikisi birden eksik kalmaz).
## Ağ ve malzeme özgününkiyle aynı nesnedir; ayrıntı düzeyi öbeğin en yakın noktasına göre seçilir: en az eskisi kadar ayrıntılı.
##
## Özgün düğümler yerinde durur (çarpışma, WorldWalk, canlı kalabalık onlara bakar). Biri gizlenir, silinir, malzemesi ya da tek kopyası
## değişirse öbeği dağılır, o anki hâlinden yeniden kurulur; durmadan oynatılan küme üç denemeden sonra bırakılır.

const GRUP := &"uzak_obek"
const GRUP_HALK := &"uzak_obek_halk"

## ince: birlikte çizilen yakın hücre · kaba: büyük hücre (büyürse çizim azalır, kadraj dışında kalan üçgen artar; 26'da beş ayar ölçülüp seçildi) ·
## yakin: kaba çizim, en yakın kopyası kameraya bundan yakınken kullanılmaz · pay: geçişte titremesin
static var ayar := {"ince": 32.0, "kaba": 192.0, "yakin": 80.0, "pay": 6.0}
const PERDE_US := 9000             # yükleme perdesi açıkken kare başına iş
const KARE_US := 1500              # oyun sürerken
const DENET_US := 60               # kurulduktan sonra: karede bu kadar denetim
const DURGUN := 6                  # yeni düğüm gelmesi bu kadar kare durunca başlanır
const VAZGEC := 3                  # bu kadar dağılan küme artık birleştirilmez

static var KAPALI := OS.has_environment("UZAKOBEK0") or DisplayServer.get_name() == "headless"
static var ornek: Node = null
static var say := {"uye": 0, "ince": 0, "kaba": 0, "us": 0, "dagilan": 0}

var _sayi := -1
var _durgun := 0
var _yeni := false
var _is: Array = []                # sıradaki adaylar
var _is_i := 0
var _ham := {}                     # öbek anahtarı -> [[düğüm, orta, yarıçap]…]
var _kur_sira: Array = []
var _kumeler: Array[Dictionary] = []
var _no := 0
var _canli := {}                   # kurulu öbeklerin numarası
var _gorulen := {}                 # bakılmış düğümler (kimlik)
var _kusur := {}                   # kimlik -> kaç kez dağıldı
var _ust := {}                     # üst düğüm kimliği -> {n, xf, uygun}
var _saydam_mi := {}               # malzeme kimliği -> bool
var _den_k := 0
var _den_i := 0
var _ac := true


# ---------------------------------------------------------------- kurucular çağırır

static func yaz(n: MultiMeshInstance3D) -> void:
	if KAPALI:
		return
	n.add_to_group(GRUP)
	_kur()


## Crowd.place'in döndürdükleri: yakın kümelerin ortak silueti birleşir (yakın kümeler siluetin görünürlük çocuğu olarak kalır)
static func yaz_halk(dugumler: Array) -> void:
	if KAPALI:
		return
	for n in dugumler:
		if n is MultiMeshInstance3D:
			(n as Node).add_to_group(GRUP_HALK)
	_kur()


static func _kur() -> void:
	if ornek != null and is_instance_valid(ornek):
		return
	var ag := Engine.get_main_loop() as SceneTree
	if ag == null:
		return
	ornek = (load("res://scripts/world/uzak_obek.gd") as GDScript).new()
	ornek.name = "UzakObek"
	ornek.process_mode = Node.PROCESS_MODE_ALWAYS
	ag.root.add_child.call_deferred(ornek)


## Ölçüm ve kare karşılaştırması: öbekleri geçici olarak kapatır (kapalıyken özgün düğümler çizilir)
static func goster(ac: bool) -> void:
	if ornek == null or not is_instance_valid(ornek):
		return
	ornek._ac = ac
	for k: Dictionary in ornek._kumeler:
		ornek._goster(k)


## Bütün öbekleri dağıtıp o anki "ayar" ile yeniden kurar (ölçüm)
static func yenile() -> void:
	if ornek == null or not is_instance_valid(ornek):
		return
	for i in range(ornek._kumeler.size() - 1, -1, -1):
		ornek._dagit(i, false)
	ornek._kusur.clear()
	ornek._gorulen.clear()
	ornek._sayi = -1


static func bitti() -> bool:
	return ornek != null and is_instance_valid(ornek) and ornek._sayi > 0 and not ornek._yeni and ornek._is.is_empty() and ornek._kur_sira.is_empty()


# ---------------------------------------------------------------- iş

func _process(_d: float) -> void:
	var t0 := Time.get_ticks_usec()
	var ag := get_tree()
	var n := ag.get_node_count_in_group(GRUP) + ag.get_node_count_in_group(GRUP_HALK)
	if n != _sayi:
		_sayi = n
		_durgun = 0
		_yeni = n > 0
		if n == 0:
			_gorulen.clear()
			_kusur.clear()
	elif _yeni:
		_durgun += 1
	if _yeni and _durgun >= DURGUN and _is.is_empty() and _kur_sira.is_empty():
		_yeni = false
		_is = ag.get_nodes_in_group(GRUP) + ag.get_nodes_in_group(GRUP_HALK)
		_is_i = 0
	if _is.is_empty() and _kur_sira.is_empty():
		if not _kumeler.is_empty():
			_denetle(t0 + DENET_US)
		return
	var son := t0 + (PERDE_US if LoadingScreen.current != null else KARE_US)
	while _is_i < _is.size() and Time.get_ticks_usec() < son:
		var q = _is[_is_i]
		_is_i += 1
		if is_instance_valid(q):
			_bak(q)
	if _is_i >= _is.size() and not _is.is_empty():
		_is.clear()
		_kur_sira = _ham.values()
		_ham.clear()
	while _is.is_empty() and not _kur_sira.is_empty() and Time.get_ticks_usec() < son:
		_kume_kur(_kur_sira.pop_back())
	say["us"] = int(say["us"]) + Time.get_ticks_usec() - t0
	if _is.is_empty() and _kur_sira.is_empty() and OS.has_environment("OBEK_DOK"):
		print("UZAKOBEK ", say, " ayar ", ayar)


## Aday uygunsa öbeğinin listesine girer
func _bak(aday: Node) -> void:
	var n := aday as MultiMeshInstance3D
	if n.has_meta("crowd_twin"):
		var s = n.get_meta("crowd_twin")
		if not is_instance_valid(s):
			return
		n = s
	elif not n.is_in_group(GRUP):
		return
	var id := n.get_instance_id()
	if _gorulen.has(id) or not n.is_inside_tree() or not n.is_visible_in_tree():
		return      # görünmeyen: eskisi gibi kendi çizilir, sonraki turda yeniden bakılır
	_gorulen[id] = true
	var mm := n.multimesh
	if int(_kusur.get(id, 0)) >= VAZGEC or mm == null or mm.mesh == null or mm.instance_count == 0 or mm.mesh.get_surface_count() == 0 \
			or mm.transform_format != MultiMesh.TRANSFORM_3D or mm.use_custom_data \
			or (mm.visible_instance_count >= 0 and mm.visible_instance_count != mm.instance_count):
		return
	if n.visibility_range_end > 0.0 or n.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED \
			or n.transparency > 0.0 or n.sorting_offset != 0.0 or _saydam(n, mm.mesh):
		return
	var ust := n.get_parent() as Node3D
	if ust == null or not _ust_uygun(ust):
		return
	var xf := n.global_transform
	if not _ust[ust.get_instance_id()]["bir"] or (n.transform != Transform3D.IDENTITY and not xf.basis.get_scale().is_equal_approx(Vector3.ONE)):
		return      # ayrıntı düzeyi düğümün ölçeğine bağlı
	var kutu := xf * (n.custom_aabb if n.custom_aabb.has_volume() else n.get_aabb())
	var c := kutu.get_center()
	var r := kutu.size.length() * 0.5
	var h: float = ayar["kaba"]
	if r > h * 0.45:
		return      # zaten büyük
	var k := [Vector2i(floori(c.x / h), floori(c.z / h)), mm.mesh, ust, n.material_override, n.material_overlay, n.cast_shadow, n.layers, mm.use_colors,
		n.lod_bias, n.visibility_range_begin, n.visibility_range_begin_margin, n.transform]
	if not _ham.has(k):
		_ham[k] = []
	(_ham[k] as Array).append([n, c, r])


## Üst düğüm: atalarının hiçbiri görünürlük üst nesnesine bağlı değilse uygundur. Gizlenince, taşınınca, ağaçtan çıkınca öbekleri de
func _ust_uygun(u: Node3D) -> bool:
	var id := u.get_instance_id()
	if not _ust.has(id):
		var uygun := true
		var a: Node = u
		while a != null:
			if a is Node3D and not (a as Node3D).visibility_parent.is_empty():
				uygun = false
				break
			a = a.get_parent()
		_ust[id] = {"n": u, "xf": u.global_transform, "uygun": uygun, "bir": u.global_basis.get_scale().is_equal_approx(Vector3.ONE)}
		if uygun:
			u.visibility_changed.connect(_ust_goster.bind(id))
			u.tree_exiting.connect(_ust_gitti.bind(id), CONNECT_ONE_SHOT)
	return _ust[id]["uygun"]


func _ust_goster(id: int) -> void:
	for k in _kumeler:
		if k["ust"] == id:
			_goster(k)


func _ust_gitti(id: int) -> void:
	for i in range(_kumeler.size() - 1, -1, -1):
		if _kumeler[i]["ust"] == id:
			_dagit(i, false)
	var u: Node3D = _ust[id]["n"]
	if u.visibility_changed.is_connected(_ust_goster.bind(id)):
		u.visibility_changed.disconnect(_ust_goster.bind(id))
	_ust.erase(id)
	_sayi = -1      # bölüm yeniden başlarsa düğüm sayısı aynı çıkabilir: yine de yeniden bakılsın


## Üye silinmeden ÖNCE öbeği çözülür: çizim sunucusunda silinmiş çocuğa bakan üst nesne kalmasın
func _uye_gitti(no: int) -> void:
	if not _canli.has(no):
		return
	for i in _kumeler.size():
		if _kumeler[i]["no"] == no:
			_dagit(i, true)
			return


func _goster(k: Dictionary) -> void:
	var u = _ust[k["ust"]]["n"]
	var g: bool = _ac and is_instance_valid(u) and (u as Node3D).is_inside_tree() and (u as Node3D).is_visible_in_tree()
	for r: RID in k["ciz"]:
		RenderingServer.instance_set_visible(r, g)


## Saydam yüzey uzaktan yakına sıralanır, öbekte sırası değişirdi: birleştirilmez
func _saydam(n: MultiMeshInstance3D, mesh: Mesh) -> bool:
	var l: Array = [n.material_overlay]
	if n.material_override:
		l.append(n.material_override)
	else:
		for i in mesh.get_surface_count():
			l.append(mesh.surface_get_material(i))
	for m: Material in l:
		if m == null:
			continue
		var id := m.get_instance_id()
		if not _saydam_mi.has(id):
			var s := false
			if m is BaseMaterial3D:
				var b := m as BaseMaterial3D
				s = b.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS] \
						or b.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or b.no_depth_test
			elif m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				var kod := (m as ShaderMaterial).shader.code
				s = (kod.contains("ALPHA") and not kod.contains("ALPHA_SCISSOR_THRESHOLD")) or kod.contains("blend_") \
						or kod.contains("depth_test_disabled") or kod.contains("NODE_POSITION") or kod.contains("INSTANCE_ID")
			_saydam_mi[id] = s
		if _saydam_mi[id]:
			return true
	return false


## l: [[düğüm, orta, yarıçap]…], hepsi aynı ağ, malzeme, ayar ve üst düğümde
func _kume_kur(l: Array) -> void:
	l = l.filter(func(e: Array) -> bool: return is_instance_valid(e[0]) and (e[0] as Node).is_inside_tree())
	if l.size() < 2:
		return
	var n0 := l[0][0] as MultiMeshInstance3D
	var k := {"ust": n0.get_parent().get_instance_id(), "uye": [], "mm": [], "tampon": [], "ciz": [], "ag": [], "mesh": n0.multimesh.mesh,
		"malz": n0.material_override, "katman": n0.layers, "golge": n0.cast_shadow}
	if not _ust.has(k["ust"]):
		return
	# ince: yalnız kendi görünürlük aralığı olmayanlar (siluetin yakın kümeleri onun aralığına bakar, silueti gizlenemez)
	var parca: Array = []      # [RID, orta, yarıçap, [tampon…], [[düğüm, tampon]…]]
	var tek: Array = []
	if n0.visibility_range_begin <= 0.0:
		var g := {}
		var h: float = ayar["ince"]
		for e: Array in l:
			var hc := Vector2i(floori((e[1] as Vector3).x / h), floori((e[1] as Vector3).z / h))
			if not g.has(hc):
				g[hc] = []
			(g[hc] as Array).append(e)
		for hc: Vector2i in g:
			if (g[hc] as Array).size() < 2:
				tek.append_array(g[hc])
				continue
			var tam: Array = []
			var top := PackedFloat32Array()
			for e: Array in g[hc]:
				var b := (e[0] as MultiMeshInstance3D).multimesh.buffer
				top.append_array(b)
				tam.append([e[0], b])
			var mm := _ag_kur(n0, top)
			var r := _ciz(n0, mm)
			k["ciz"].append(r)
			k["ag"].append(mm)
			for t: Array in tam:
				RenderingServer.instance_set_visibility_parent((t[0] as VisualInstance3D).get_instance(), r)
			var kt := n0.global_transform * mm.get_aabb()
			parca.append([r, kt.get_center(), kt.size.length() * 0.5, top, tam])
			say["ince"] += 1
	else:
		tek = l
	for e: Array in tek:
		var b := (e[0] as MultiMeshInstance3D).multimesh.buffer
		parca.append([(e[0] as VisualInstance3D).get_instance(), e[1], e[2], b, [[e[0], b]]])
	_kaba_kur(k, n0, parca)
	if (k["ciz"] as Array).is_empty():
		return
	for p: Array in parca:
		for t: Array in p[4]:
			k["uye"].append(t[0])
			k["mm"].append((t[0] as MultiMeshInstance3D).multimesh)
			k["tampon"].append(t[1])
	say["uye"] += (k["uye"] as Array).size()
	_no += 1
	k["no"] = _no
	_canli[_no] = true
	for n: Node in k["uye"]:
		n.tree_exiting.connect(_uye_gitti.bind(_no), CONNECT_ONE_SHOT)
	_kumeler.append(k)
	if not _ac or not (_ust[k["ust"]]["n"] as Node3D).is_visible_in_tree():
		_goster(k)


func _kaba_kur(k: Dictionary, n0: MultiMeshInstance3D, parca: Array) -> void:
	if parca.size() < 2:
		return
	var kutu := AABB(parca[0][1], Vector3.ZERO)
	for p: Array in parca:
		kutu = kutu.merge(AABB(p[1], Vector3.ZERO).grow(p[2]))
	# Bir çizime en çok bu kadar lamba değer: daha çoğu varsa lambanın değdiği parçalar kendi çiziminde kalır
	var lamba := _lambalar(kutu)
	if lamba.size() > int(ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object", 8)):
		parca = parca.filter(func(p: Array) -> bool:
			return not lamba.any(func(s: Array) -> bool: return (s[0] as Vector3).distance_to(p[1]) < float(s[1]) + float(p[2])))
		if parca.size() < 2:
			return
	var top := PackedFloat32Array()
	for p: Array in parca:
		top.append_array(p[3])
	var mm := _ag_kur(n0, top)
	var c := (n0.global_transform * mm.get_aabb()).get_center()
	var b := 0.0
	var pay: float = ayar["pay"]
	for p: Array in parca:
		var u := (p[1] as Vector3).distance_to(c)
		b = maxf(b, u + (float(p[2]) + float(ayar["yakin"]) if n0.visibility_range_begin <= 0.0
				else n0.visibility_range_begin + n0.visibility_range_begin_margin + 1.0))
	var r := _ciz(n0, mm)
	RenderingServer.instance_geometry_set_visibility_range(r, b + pay, 0.0, pay, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
	for p: Array in parca:
		RenderingServer.instance_set_visibility_parent(p[0], r)
	k["ciz"].append(r)
	k["ag"].append(mm)
	k["kaba"] = [c, b, parca.size()]      # orta, kabanın kullanıldığı en küçük uzaklık, yerine geçtiği çizim
	say["kaba"] += 1


## Kutuya değen, yanan lambalar: [[yer, menzil]…]
func _lambalar(kutu: AABB) -> Array:
	var isik = load("res://scripts/level/isik.gd")
	var l: Array = []
	if not is_instance_valid(isik.ornek):
		return l
	for s in isik.ornek.lambalar:
		if not is_instance_valid(s) or not (s as Node3D).is_inside_tree():
			continue
		var m: float = (s as OmniLight3D).omni_range if s is OmniLight3D else (s as SpotLight3D).spot_range
		var p: Vector3 = (s as Node3D).global_position
		if p.distance_to(p.clamp(kutu.position, kutu.end)) < m:
			l.append([p, m])
	return l


func _ag_kur(n0: MultiMeshInstance3D, top: PackedFloat32Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = n0.multimesh.use_colors
	mm.mesh = n0.multimesh.mesh
	mm.instance_count = top.size() / (16 if mm.use_colors else 12)
	mm.set_instance_transform(0, Transform3D.IDENTITY)      # motor yerlerin işlemcideki kopyasını tutsun: okuyan ekran kartını bekletmez
	mm.buffer = top
	return mm


func _ciz(n0: MultiMeshInstance3D, mm: MultiMesh) -> RID:
	var r := RenderingServer.instance_create2(mm.get_rid(), n0.get_world_3d().scenario)
	RenderingServer.instance_set_transform(r, n0.global_transform)
	RenderingServer.instance_set_layer_mask(r, n0.layers)
	RenderingServer.instance_geometry_set_cast_shadows_setting(r, n0.cast_shadow as RenderingServer.ShadowCastingSetting)
	RenderingServer.instance_geometry_set_lod_bias(r, n0.lod_bias)
	if n0.material_override:
		RenderingServer.instance_geometry_set_material_override(r, n0.material_override.get_rid())
	if n0.material_overlay:
		RenderingServer.instance_geometry_set_material_overlay(r, n0.material_overlay.get_rid())
	return r


## Özgün düğümler geri gelir. yeniden: o anki hâlleriyle bir daha öbeklenirler
func _dagit(sira: int, yeniden: bool) -> void:
	var k := _kumeler[sira]
	_kumeler.remove_at(sira)
	_canli.erase(k["no"])
	for n in k["uye"]:
		if not is_instance_valid(n):
			continue
		if (n as Node).tree_exiting.is_connected(_uye_gitti.bind(k["no"])):
			(n as Node).tree_exiting.disconnect(_uye_gitti.bind(k["no"]))
		RenderingServer.instance_set_visibility_parent((n as VisualInstance3D).get_instance(), RID())
		if yeniden:
			var id := (n as Node).get_instance_id()
			_kusur[id] = int(_kusur.get(id, 0)) + 1
			_gorulen.erase(id)
	for r: RID in k["ciz"]:
		RenderingServer.free_rid(r)
	if yeniden:
		say["dagilan"] += 1
		_yeni = true
		_durgun = 0


## Üyeler yerinde mi: karede birkaçına bakılır
func _denetle(son: int) -> void:
	while Time.get_ticks_usec() < son:
		if _den_k >= _kumeler.size():
			_den_k = 0
			_den_i = 0
			for id: int in _ust.keys():
				var u: Dictionary = _ust[id]
				if u["uygun"] and is_instance_valid(u["n"]) and (u["n"] as Node3D).global_transform != u["xf"]:
					u["uygun"] = false      # taşınan üst: öbeklenmez
					for i in range(_kumeler.size() - 1, -1, -1):
						if _kumeler[i]["ust"] == id:
							_dagit(i, false)
			return
		var k := _kumeler[_den_k]
		if _den_i >= (k["uye"] as Array).size():
			_den_k += 1
			_den_i = 0
			continue
		var i := _den_i
		_den_i += 1
		var n = k["uye"][i]
		var saglam: bool = is_instance_valid(n) and (n as Node).is_inside_tree()
		if saglam:
			var m := n as MultiMeshInstance3D
			var mm: MultiMesh = k["mm"][i]
			saglam = m.visible and m.multimesh == mm and mm.mesh == k["mesh"] and m.material_override == k["malz"] and m.layers == k["katman"] \
					and m.cast_shadow == k["golge"] and (mm.visible_instance_count < 0 or mm.visible_instance_count == mm.instance_count) \
					and mm.buffer == k["tampon"][i]
		if not saglam:
			_dagit(_den_k, true)
			_den_i = 0


func _exit_tree() -> void:
	for i in range(_kumeler.size() - 1, -1, -1):
		_dagit(i, false)
