extends Node
## UZAK ÖBEK: aynı ağ, aynı malzemeyle çizilen yüzlerce küçük çoklu ağı görüntü değişmeden birkaç büyük çizimde toplar.
## Kurulum (kurucuda tek satır): UzakObek.yaz(dugum) yerinden oynamayan eşya; UzakObek.yaz_uzak(dugum) yalnız uzaktayken toplansın;
## Dressing.build, Crowd.uzak_kur ve Scenery.scatter kendi düğümlerini kendileri yazar. Gerisini kendi yapar.
## Ayarlar: "ayar" sözlüğü (metre). UZAKOBEK0=1: kapalı, her küçük ağ eskisi gibi kendi çizilir. Başsız koşuda hiçbir şey yapmaz.
##
## Katlar, hepsi sahne ağacında düğüm açmadan (doğrudan çizim sunucusunda):
##   ince: aynı yerdeki (ayar.ince m'lik hücre) kümeler hep birlikte çizilir, özgün düğümleri çizilmez (yalnız "yaz" ile yazılanlar).
##   uzak katlar: ayar.kaba, 2 ve 4 katı büyüklükte hücreler; her biri yalnız kamera içindekilerin hepsinden uzaktayken çizilir. Yaklaşınca
##   yerini bir alttakilere bırakır (görünürlük üst nesnesi: ikisi hiçbir karede birlikte çizilmez, hiçbir karede ikisi birden eksik kalmaz).
## Ağ ve malzeme özgününkiyle aynı nesnedir; ayrıntı düzeyi öbeğin en yakın noktasına göre seçilir: en az eskisi kadar ayrıntılı.
##
## Özgün düğümler yerinde durur (çarpışma, WorldWalk, canlı kalabalık onlara bakar). Gizlenen, silinen ya da taşınan üyenin öbeği aynı karede
## çözülür; tek tek kopyası değişenin öbeğinde yalnız o kopya yenilenir; malzemesi değişen, durmadan oynatılan üç denemeden sonra bırakılır.

const GRUP := &"uzak_obek"
const GRUP_HALK := &"uzak_obek_halk"      # yalnız uzak katlar: siluetler, Dressing eşyası

## ince: birlikte çizilen yakın hücre · kaba: en küçük uzak hücre (26'da beş ayar ölçülüp seçildi) · yakin: uzak kat, en yakın kopyası kameraya
## bundan yakınken kullanılmaz · pay: geçişte titremesin · kose: büyük katta bir çizime girecek en çok köşe (kadraj dışında kalan boşa işlenmesin)
static var ayar := {"ince": 32.0, "kaba": 192.0, "yakin": 80.0, "pay": 6.0, "kose": 300000}
const KAT := 3                     # uzak kat sayısı: kaba, 2 kaba, 4 kaba
const PERDE_US := 9000             # yükleme perdesi açıkken kare başına iş
const KARE_US := 1500              # oyun sürerken
const DENET_US := 60               # kurulduktan sonra: karede bu kadar denetim
const DENET_ILK_US := 400          # kuruluştan sonraki ilk tur: durmadan oynatılan küme hemen bulunsun
const SICAK := 30                  # kopyası değişen küme bu kadar kare boyunca her karede denetlenir (hareketi kesik kesik görünmesin)
const DURGUN := 6                  # yeni düğüm gelmesi bu kadar kare durunca başlanır
const VAZGEC := 3                  # bu kadar bozulan küme artık birleştirilmez
const YAMA_EN := 8                 # kopyaları bu kadar kez değişen (balık sürüsü gibi durmadan oynatılan) küme de

static var KAPALI := OS.has_environment("UZAKOBEK0") or DisplayServer.get_name() == "headless"
static var ornek: Node = null
static var say := {"uye": 0, "ince": 0, "kaba": 0, "us": 0, "us_bak": 0, "dagilan": 0, "yama": 0}
static var DOK := OS.has_environment("OBEK_DOK")

var _sayi := -1
var _durgun := 0
var _yeni := false
var _hepsi := false                # bütün adaylar yeniden taranacak (yeni düğüm geldi); yoksa yalnız dağılanlar
var _dagilan: Array = []           # çözülen öbeklerin üyeleri: bir daha bakılacak
var _gizli := false                # perde kalkana dek birleşik çizimler gizli: Isitma özgün parçaları azar azar hazırlar
var _is: Array = []                # sıradaki adaylar
var _is_i := 0
var _ham := {}                     # öbek anahtarı -> [[düğüm, orta, yarıçap]…]
var _kur_sira: Array = []
var _kumeler: Array[Dictionary] = []
var _no := 0
var _canli := {}                   # numara -> kurulu öbek
var _kirli := {}                   # numara -> true: üyesi gizlendi, açıldı ya da taşındı, çizimden önce bakılacak
var _gorulen := {}                 # bakılmış düğümler (kimlik)
var _kusur := {}                   # kimlik -> kaç kez bozuldu
var _yamali := {}                  # kimlik -> kopyaları kaç kez değişti
var _ust := {}                     # üst düğüm kimliği -> {n, xf, uygun, bir, tasindi}
var _saydam_mi := {}               # malzeme kimliği -> bool
var _lamba: Array = []
var _lamba_sinir := int(ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object", 8))
var _den_k := 0
var _den_i := 0
var _den_ilk := false              # kuruluştan sonraki ilk denetim turu sürüyor
var _den_kare := 0
var _oz_k := 0
var _sicak := {}                   # üye kimliği -> [öbek, sırası, kalan kare]
var _ac := true


## Üst düğümün taşındığını aynı karede haber verir (iç çocuk: get_children'da görünmez)
class Nobet extends Node3D:
	var kime := Callable()

	func _init() -> void:
		set_notify_transform(true)

	func _notification(w: int) -> void:
		if w == NOTIFICATION_TRANSFORM_CHANGED and kime.is_valid():
			kime.call()


# ---------------------------------------------------------------- kurucular çağırır

static func yaz(n: MultiMeshInstance3D) -> void:
	if KAPALI:
		return
	n.add_to_group(GRUP)
	_kur()


## Yakından eskisi gibi kendi çizilir; yalnız uzaktayken toplanır
static func yaz_uzak(n: MultiMeshInstance3D) -> void:
	if KAPALI:
		return
	n.add_to_group(GRUP_HALK)
	_kur()


## Crowd.place'in döndürdükleri: yakın kümelerin ortak silueti birleşir (yakın kümeler siluetin görünürlük çocuğu olarak kalır).
## Crowd.uzak_kur siluetleri kendi yazar; bu, silueti başka yerde kurulmuş listeler içindir.
static func yaz_halk(dugumler: Array) -> void:
	for n in dugumler:
		if n is MultiMeshInstance3D and (n as Node).has_meta("crowd_twin") and is_instance_valid(n.get_meta("crowd_twin")):
			yaz_uzak(n.get_meta("crowd_twin"))


## Kökün altındaki bütün çoklu ağlar (elle "yaz" ile yazılmışlar öyle kalır)
static func yaz_hepsi(kok: Node) -> void:
	if KAPALI:
		return
	for n in kok.find_children("*", "MultiMeshInstance3D", true, false):
		if not n.is_in_group(GRUP):
			yaz_uzak(n)


static func _kur() -> void:
	if ornek != null and is_instance_valid(ornek):
		return
	var ag := Engine.get_main_loop() as SceneTree
	if ag == null:
		return
	ornek = (load("res://scripts/world/uzak_obek.gd") as GDScript).new()
	ornek.name = "UzakObek"
	ornek.process_mode = Node.PROCESS_MODE_ALWAYS
	ornek.add_to_group("kurulum_akisi")
	ag.root.add_child.call_deferred(ornek)


## Ölçüm ve kare karşılaştırması: öbekleri geçici olarak kapatır (kapalıyken özgün düğümler çizilir)
static func goster(ac: bool) -> void:
	if ornek == null or not is_instance_valid(ornek):
		return
	ornek._ac = ac
	for k: Dictionary in ornek._kumeler:
		ornek._goster(k, ac and k["g"])


## Bütün öbekleri dağıtıp o anki "ayar" ile yeniden kurar (ölçüm)
static func yenile() -> void:
	if ornek == null or not is_instance_valid(ornek):
		return
	while not ornek._kumeler.is_empty():
		ornek._dagit(ornek._kumeler.back(), false)
	ornek._kusur.clear()
	ornek._gorulen.clear()
	ornek._sayi = -1


static func bitti() -> bool:
	return ornek != null and is_instance_valid(ornek) and ornek._sayi > 0 and not ornek._yeni and ornek._bos()


# ---------------------------------------------------------------- iş

## Bölüm kuruldu, perde kalkmadan (GameState._akis_bitir): hepsi burada, tek seferde kurulur; oyunun ilk saniyelerine yayılmaz.
## Birleşik çizimler perde kalkana dek gizli kalır: Isitma özgün parçaları azar azar hazırlar
func akis_bitir() -> void:
	_gizli = LoadingScreen.current != null
	_say()
	_basla()
	while not _bos():
		_calis(Time.get_ticks_usec() + PERDE_US)
		LoadingScreen.nabiz("obek")      # çark dönsün


func _process(_d: float) -> void:
	var t0 := Time.get_ticks_usec()
	_say()
	if _gizli and LoadingScreen.current == null:
		_gizli = false
		for k: Dictionary in _kumeler:
			_goster(k, _ac and k["g"])
	if _durgun >= DURGUN:
		_basla()
	if not _bos():
		_calis(t0 + (PERDE_US if LoadingScreen.current != null else KARE_US))
	elif not _kumeler.is_empty():
		_denetle(t0 + (DENET_ILK_US if _den_ilk else DENET_US))


func _bos() -> bool:
	return _is.is_empty() and _kur_sira.is_empty()


## Yeni düğüm geldi mi (gelmesi durunca başlanır)
func _say() -> void:
	var ag := get_tree()
	var n := ag.get_node_count_in_group(GRUP) + ag.get_node_count_in_group(GRUP_HALK)
	if n != _sayi:
		if DOK:
			print("UZAKOBEK %d ms aday %d -> %d perde %s" % [Time.get_ticks_msec(), _sayi, n, LoadingScreen.current != null])
		_sayi = n
		_durgun = 0
		_yeni = n > 0
		_hepsi = _yeni
		if n == 0:
			_gorulen.clear()
			_kusur.clear()
			_yamali.clear()
			_dagilan.clear()
	elif _yeni:
		_durgun += 1


func _basla() -> void:
	if not _yeni or not _bos():
		return
	_yeni = false
	_durgun = 0
	_is = (get_tree().get_nodes_in_group(GRUP) + get_tree().get_nodes_in_group(GRUP_HALK)) if _hepsi else _dagilan
	_hepsi = false
	_dagilan = []
	_is_i = 0


func _calis(son: int) -> void:
	var t0 := Time.get_ticks_usec()
	while _is_i < _is.size() and Time.get_ticks_usec() < son:
		var q = _is[_is_i]
		_is_i += 1
		if is_instance_valid(q):
			_bak(q)
	say["us_bak"] += Time.get_ticks_usec() - t0
	if _is_i >= _is.size() and not _is.is_empty():
		_is = []
		_lamba_oku()
		_kur_sira = _ham.values()
		_ham.clear()
	while _is.is_empty() and not _kur_sira.is_empty() and Time.get_ticks_usec() < son:
		_kume_kur(_kur_sira.pop_back())
	say["us"] = int(say["us"]) + Time.get_ticks_usec() - t0
	if _bos():
		_den_ilk = true
		_den_kare = 0
		_den_k = 0
		_den_i = 0
		if DOK:
			print("UZAKOBEK %d ms bitti " % Time.get_ticks_msec(), say, " ayar ", ayar)


## Aday uygunsa öbeğinin listesine girer
func _bak(aday: Node) -> void:
	var id := aday.get_instance_id()
	var n := aday as MultiMeshInstance3D
	if _gorulen.has(id) or n == null or not n.is_inside_tree():
		return
	if not n.is_visible_in_tree():
		_dagilan.append(n)      # görünmeyen: eskisi gibi kendi çizilir, sonraki turda yeniden bakılır
		return
	_gorulen[id] = true
	var mm := n.multimesh
	if int(_kusur.get(id, 0)) >= VAZGEC or mm == null or mm.mesh == null or mm.instance_count == 0 or mm.mesh.get_surface_count() == 0 \
			or mm.transform_format != MultiMesh.TRANSFORM_3D or (mm.visible_instance_count >= 0 and mm.visible_instance_count != mm.instance_count):
		return
	if n.visibility_range_end > 0.0 or n.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED \
			or not n.visibility_parent.is_empty() or n.transparency > 0.0 or n.sorting_offset != 0.0 or _saydam(n, mm.mesh):
		return
	var ust := n.get_parent() as Node3D
	if ust == null or not _ust_uygun(ust):
		return
	var xf := n.global_transform
	if not _ust[ust.get_instance_id()]["bir"] or (n.transform != Transform3D.IDENTITY and not xf.basis.get_scale().is_equal_approx(Vector3.ONE)):
		return      # ayrıntı düzeyi düğümün ölçeğine bağlı
	var kutu := (xf * (n.custom_aabb if n.custom_aabb.has_volume() else n.get_aabb())).grow(n.extra_cull_margin)
	var c := kutu.get_center()
	var r := kutu.size.length() * 0.5
	if r > float(ayar["kaba"]) * 0.45:
		return      # zaten büyük
	var ince := n.visibility_range_begin <= 0.0 and n.is_in_group(GRUP)
	var h := float(ayar["kaba"]) * (1 << (KAT - 1))
	var k := [Vector2i(floori(c.x / h), floori(c.z / h)), mm.mesh, n.get_world_3d(), n.material_override, n.material_overlay, n.cast_shadow, n.layers,
		mm.use_colors, mm.use_custom_data, n.lod_bias, n.visibility_range_begin, n.visibility_range_begin_margin, ince]
	if not _ham.has(k):
		_ham[k] = []
	(_ham[k] as Array).append([n, c, r, kutu])


## Üst düğüm: atalarının hiçbiri görünürlük üst nesnesine bağlı değilse uygundur. Taşınınca öbekleri çözülür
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
		_ust[id] = {"n": u, "xf": u.global_transform, "uygun": uygun, "bir": u.global_basis.get_scale().is_equal_approx(Vector3.ONE), "tasindi": 0}
		if uygun:
			u.tree_exiting.connect(_ust_gitti.bind(id), CONNECT_ONE_SHOT)
			var b := Nobet.new()
			b.kime = _ust_kipirdadi.bind(id)
			_ust[id]["nobet"] = b
			u.add_child(b, false, Node.INTERNAL_MODE_BACK)
	return _ust[id]["uygun"]


func _ust_kipirdadi(id: int) -> void:
	if not _ust.has(id):
		return
	var u: Dictionary = _ust[id]
	if not is_instance_valid(u["n"]) or not (u["n"] as Node3D).is_inside_tree():
		return
	var xf := (u["n"] as Node3D).global_transform
	if xf == u["xf"]:
		return
	u["xf"] = xf
	u["bir"] = xf.basis.get_scale().is_equal_approx(Vector3.ONE)
	u["tasindi"] += 1
	if int(u["tasindi"]) >= VAZGEC:
		u["uygun"] = false      # durmadan taşınan: öbeklenmez
		if is_instance_valid(u.get("nobet")):
			(u["nobet"] as Node).queue_free()
	for k in _kumeler:
		if (k["ust"] as Dictionary).has(id):
			k["tasindi"] = true
			_kirlet(k["no"])


func _ust_gitti(id: int) -> void:
	_ust.erase(id)
	_sayi = -1      # bölüm yeniden başlarsa düğüm sayısı aynı çıkabilir: yine de yeniden bakılsın


## Üye silinmeden ÖNCE öbeği çözülür: çizim sunucusunda silinmiş çocuğa bakan üst nesne kalmasın
func _uye_gitti(no: int) -> void:
	if _canli.has(no):
		_dagit(_canli[no], true)


## Üye gizlendi ya da açıldı, üstü taşındı: bir bölge gizlenince binlercesi birden haber verir, öbeğe çizimden önce bir kez bakılır
func _kirlet(no: int) -> void:
	if _kirli.is_empty():
		RenderingServer.frame_pre_draw.connect(_kirli_bak, CONNECT_ONE_SHOT)
	_kirli[no] = true


func _kirli_bak() -> void:
	var l := _kirli.keys()
	_kirli = {}
	for no: int in l:
		if not _canli.has(no):
			continue
		var k: Dictionary = _canli[no]
		var acik := 0
		for n in k["uye"]:
			if (n as Node3D).is_visible_in_tree():
				acik += 1
		if k["tasindi"] or (acik > 0 and acik < (k["uye"] as Array).size()):
			_dagit(k, true)      # yalnız bir kısmı gizli
			continue
		k["g"] = acik > 0
		_goster(k, _ac and k["g"] and not _gizli)


func _goster(k: Dictionary, g: bool) -> void:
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
						or kod.contains("depth_test_disabled") or kod.contains("NODE_POSITION") or kod.contains("INSTANCE_ID") or kod.contains("instance uniform")
			_saydam_mi[id] = s
		if _saydam_mi[id]:
			return true
	return false


## l: [[düğüm, orta, yarıçap, kutu]…], hepsi aynı ağ, malzeme ve ayarda.
## Parça: {r: çizim, c: orta, yk: [[orta, kullanılabileceği en küçük uzaklık]…], kutu, top: kopyalar (k.xf uzayında), kose, uye: [[üye, ilk kopya]…]}
func _kume_kur(l: Array) -> void:
	l = l.filter(func(e: Array) -> bool: return is_instance_valid(e[0]) and (e[0] as Node3D).is_inside_tree() and (e[0] as Node3D).is_visible_in_tree())
	if l.size() < 2:
		return
	var n0 := l[0][0] as MultiMeshInstance3D
	var xf := n0.global_transform
	for e: Array in l:      # hepsi aynı uzaydaysa kopyalar olduğu gibi alınır; değilse dünya uzayına çevrilir
		if (e[0] as Node3D).global_transform != xf:
			xf = Transform3D.IDENTITY
			break
	var k := {"xf": xf, "ust": {}, "uye": [], "mm": [], "tampon": [], "yer": [], "ciz": [], "ag": [], "mesh": n0.multimesh.mesh,
		"malz": n0.material_override, "katman": n0.layers, "golge": n0.cast_shadow, "g": true, "tasindi": false, "oz": -1,
		"adim": 12 + (4 if n0.multimesh.use_colors else 0) + (4 if n0.multimesh.use_custom_data else 0)}
	var kose := (n0.multimesh.mesh as ArrayMesh).surface_get_array_len(0) if n0.multimesh.mesh is ArrayMesh else 1000
	var parca: Array = []
	for i in l.size():
		var n := l[i][0] as MultiMeshInstance3D
		var mm := n.multimesh
		mm.get_instance_transform(0)      # motor yerlerin işlemcideki kopyasını tutsun: okuyan ekran kartını bekletmez
		var b := mm.buffer
		if b.size() != mm.instance_count * int(k["adim"]):
			return
		k["uye"].append(n)
		k["mm"].append(mm)
		k["tampon"].append(b)
		k["yer"].append([])
		k["ust"][n.get_parent().get_instance_id()] = true
		var r: float = l[i][2]
		var en_az := r + float(ayar["yakin"])
		if n.visibility_range_begin > 0.0:
			en_az = n.visibility_range_begin + n.visibility_range_begin_margin + 1.0
			if n.has_meta("vary_base"):
				en_az = maxf(en_az, r + 141.0)      # FarSway 140 m'ye dek kıpırdatır
		parca.append({"r": n.get_instance(), "c": l[i][1], "yk": [[l[i][1], en_az]], "kutu": l[i][3], "top": _cevir(b, n.global_transform, k), "kose": kose * mm.instance_count,
			"uye": [[i, 0]]})
	# ince: yalnız kendi görünürlük aralığı olmayanlar (siluetin yakın kümeleri onun aralığına bakar, silueti gizlenemez)
	if n0.visibility_range_begin <= 0.0 and n0.is_in_group(GRUP):
		parca = _kat_kur(k, n0, parca, ayar["ince"], -1)
	for kat in KAT:
		parca = _kat_kur(k, n0, parca, float(ayar["kaba"]) * (1 << kat), kat)
	if (k["ciz"] as Array).is_empty():
		return
	say["uye"] += (k["uye"] as Array).size()
	_no += 1
	k["no"] = _no
	_canli[_no] = k
	for n: Node3D in k["uye"]:
		n.tree_exiting.connect(_uye_gitti.bind(_no), CONNECT_ONE_SHOT)
		n.visibility_changed.connect(_kirlet.bind(_no))
	_kumeler.append(k)
	if not _ac or _gizli:
		_goster(k, false)


## Kopyaların yerleri düğümün uzayından öbeğinkine (kopya başına üç satır, dörder sayı: satırlar vektör olarak toplanır, tek tek sayıdan hızlı)
func _cevir(b: PackedFloat32Array, xf: Transform3D, k: Dictionary) -> PackedFloat32Array:
	if xf == k["xf"]:
		return b
	var x: Transform3D = (k["xf"] as Transform3D).affine_inverse() * xf if k["xf"] != Transform3D.IDENTITY else xf
	var bx := x.basis.x
	var by := x.basis.y
	var bz := x.basis.z
	var ox := Vector4(0, 0, 0, x.origin.x)
	var oy := Vector4(0, 0, 0, x.origin.y)
	var oz := Vector4(0, 0, 0, x.origin.z)
	var ham := PackedByteArray()
	ham.resize(8)
	ham.encode_s32(0, TYPE_PACKED_VECTOR4_ARRAY)
	ham.encode_s32(4, b.size() / 4)
	ham.append_array(b.to_byte_array())
	var v: PackedVector4Array = bytes_to_var(ham)
	var s: int = int(k["adim"]) / 4
	for i in range(0, v.size(), s):
		var p: Vector4 = v[i]
		var q: Vector4 = v[i + 1]
		var r: Vector4 = v[i + 2]
		v[i] = p * bx.x + q * by.x + r * bz.x + ox
		v[i + 1] = p * bx.y + q * by.y + r * bz.y + oy
		v[i + 2] = p * bx.z + q * by.z + r * bz.z + oz
	return var_to_bytes(v).slice(8).to_float32_array()


## Parçaları h m'lik hücrelerde toplar; kat < 0: ince (uzaklığa bakmaz). Dönen: bir üst katın parçaları
func _kat_kur(k: Dictionary, n0: MultiMeshInstance3D, parca: Array, h: float, kat: int) -> Array:
	if parca.size() < 2:
		return parca
	var g := {}
	for p: Dictionary in parca:
		var hc := Vector2i(floori((p["c"] as Vector3).x / h), floori((p["c"] as Vector3).z / h))
		if not g.has(hc):
			g[hc] = []
		(g[hc] as Array).append(p)
	var ust: Array = []
	for hc: Vector2i in g:
		var l: Array = g[hc]
		if l.size() < 2 or (kat > 0 and l.reduce(func(t: int, p: Dictionary) -> int: return t + int(p["kose"]), 0) > int(ayar["kose"])):
			ust.append_array(l)
			continue
		var kutu: AABB = l[0]["kutu"]
		for p: Dictionary in l:
			kutu = kutu.merge(p["kutu"])
		if kat >= 0:
			# Bir çizime en çok bu kadar lamba değer: daha çoğu varsa lambanın değdiği parçalar kendi çiziminde kalır
			var lamba := _lambalar(kutu)
			if lamba.size() > _lamba_sinir:
				var ayri: Array = []
				var kalan: Array = []
				for p: Dictionary in l:
					var r := (p["kutu"] as AABB).size.length() * 0.5
					(ayri if lamba.any(func(s: Array) -> bool: return (s[0] as Vector3).distance_to(p["c"]) < float(s[1]) + r) else kalan).append(p)
				ust.append_array(ayri)
				l = kalan
				if l.size() < 2:
					ust.append_array(l)
					continue
				kutu = l[0]["kutu"]
				for p: Dictionary in l:
					kutu = kutu.merge(p["kutu"])
		ust.append(_birlestir(k, n0, l, kutu, kat))
	return ust


func _birlestir(k: Dictionary, n0: MultiMeshInstance3D, l: Array, kutu: AABB, kat: int) -> Dictionary:
	var top := PackedFloat32Array()
	var yk: Array = []
	var uye: Array = []
	var kose := 0
	var s: int = k["adim"]
	for p: Dictionary in l:
		var ilk := top.size() / s
		for u: Array in p["uye"]:
			uye.append([u[0], ilk + int(u[1])])
		top.append_array(p["top"])
		yk.append_array(p["yk"])
		kose += int(p["kose"])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = n0.multimesh.use_colors
	mm.use_custom_data = n0.multimesh.use_custom_data
	mm.mesh = n0.multimesh.mesh
	mm.instance_count = top.size() / s
	mm.set_instance_transform(0, Transform3D.IDENTITY)      # yerlerin işlemcideki kopyası: tek kopya yenilenince ekran kartı beklenmez
	mm.buffer = top
	var c := kutu.get_center()
	var xf: Transform3D = k["xf"]
	var r := RenderingServer.instance_create2(mm.get_rid(), n0.get_world_3d().scenario)
	RenderingServer.instance_set_transform(r, xf)
	# Kutu sabit: kopyalardan biri saklanınca (yerin altına yazılır) geçiş uzaklığının ortası kaymasın
	RenderingServer.instance_set_custom_aabb(r, xf.affine_inverse() * kutu)
	RenderingServer.instance_set_layer_mask(r, n0.layers)
	RenderingServer.instance_geometry_set_cast_shadows_setting(r, n0.cast_shadow as RenderingServer.ShadowCastingSetting)
	RenderingServer.instance_geometry_set_lod_bias(r, n0.lod_bias)
	if n0.material_override:
		RenderingServer.instance_geometry_set_material_override(r, n0.material_override.get_rid())
	if n0.material_overlay:
		RenderingServer.instance_geometry_set_material_overlay(r, n0.material_overlay.get_rid())
	if kat >= 0:
		c = xf * (xf.affine_inverse() * kutu).get_center()
		var b := 0.0
		for y: Array in yk:
			b = maxf(b, (y[0] as Vector3).distance_to(c) + float(y[1]))
		var pay: float = ayar["pay"]
		RenderingServer.instance_geometry_set_visibility_range(r, b + pay, 0.0, pay, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
		k["kaba"] = [c, b, l.size()]      # orta, kullanıldığı en küçük uzaklık, yerine geçtiği çizim (deneme bakar)
	for p: Dictionary in l:
		RenderingServer.instance_set_visibility_parent(p["r"], r)
	for u: Array in uye:
		(k["yer"][u[0]] as Array).append([mm, u[1]])
	k["ciz"].append(r)
	k["ag"].append(mm)
	say["ince" if kat < 0 else "kaba"] += 1
	return {"r": r, "c": c, "yk": yk, "kutu": kutu, "top": top, "kose": kose, "uye": uye}


## Kutuya değen, yanan lambalar: [[yer, menzil]…]. Liste tur başına bir kez okunur (_lamba_oku)
func _lambalar(kutu: AABB) -> Array:
	var l: Array = []
	for e: Array in _lamba:
		var p: Vector3 = e[0]
		if p.distance_to(p.clamp(kutu.position, kutu.end)) < float(e[1]):
			l.append(e)
	return l


func _lamba_oku() -> void:
	_lamba.clear()
	var isik = load("res://scripts/level/isik.gd")
	if not is_instance_valid(isik.ornek):
		return
	for s in isik.ornek.lambalar:
		if is_instance_valid(s) and (s as Node3D).is_inside_tree():
			_lamba.append([(s as Node3D).global_position, (s as OmniLight3D).omni_range if s is OmniLight3D else (s as SpotLight3D).spot_range])
	if _lamba.size() <= _lamba_sinir:
		_lamba.clear()      # hepsi birden değse de sınırı aşmaz


## Özgün düğümler geri gelir. yeniden: o anki hâlleriyle bir daha öbeklenirler
func _dagit(k: Dictionary, yeniden: bool) -> void:
	var no: int = k["no"]
	for i in _kumeler.size():
		if _kumeler[i]["no"] == no:
			_kumeler.remove_at(i)
			break
	_canli.erase(no)
	for n in k["uye"]:
		if not is_instance_valid(n):
			continue
		if (n as Node).tree_exiting.is_connected(_uye_gitti.bind(no)):
			(n as Node).tree_exiting.disconnect(_uye_gitti.bind(no))
		if (n as Node3D).visibility_changed.is_connected(_kirlet.bind(no)):
			(n as Node3D).visibility_changed.disconnect(_kirlet.bind(no))
		RenderingServer.instance_set_visibility_parent((n as VisualInstance3D).get_instance(), RID())
		_gorulen.erase((n as Node).get_instance_id())
		if yeniden:
			_dagilan.append(n)
	for r: RID in k["ciz"]:
		RenderingServer.free_rid(r)
	if yeniden:
		say["dagilan"] += 1
		_yeni = true
		_durgun = 0


## Üyeler yerinde mi: az önce değişene her karede; sürenin üçte ikisinde kopyalara (yalnız karşılaştırma, çok ucuz), kalanında malzeme, gölge,
## katman gibi özelliklere bakılır: her öbeğin sıradaki üyesi (böyle değişiklik hep toptan yapılır, ilk üyelerde görülür)
func _denetle(son: int) -> void:
	_den_kare += 1
	for id: int in _sicak.keys():
		var e: Array = _sicak[id]
		e[2] -= 1
		if int(e[2]) < 0 or not _canli.has(e[0]["no"]):
			_sicak.erase(id)
		else:
			_uye_dene(e[0], e[1])
	var ay := son - (son - Time.get_ticks_usec()) / 3
	var sur := true
	while sur and _den_k < _kumeler.size():
		var k := _kumeler[_den_k]
		var mml: Array = k["mm"]
		var tam: Array = k["tampon"]
		var n := mml.size()
		while _den_i < n:
			var i := _den_i
			_den_i += 1
			if (mml[i] as MultiMesh).buffer != tam[i] and not _uye_dene(k, i):
				_den_i = 0
				return
			if i & 7 == 7 and Time.get_ticks_usec() >= ay:
				sur = false
				break
		if _den_i >= n:
			_den_k += 1
			_den_i = 0
			sur = sur and Time.get_ticks_usec() < ay
	if _den_k >= _kumeler.size():
		if DOK and _den_ilk:
			print("UZAKOBEK ilk denetim turu %d kare, yama %d, dagilan %d" % [_den_kare, say["yama"], say["dagilan"]])
		_den_ilk = false
		_den_kare = 0
		_den_k = 0
		_den_i = 0
	while Time.get_ticks_usec() < son and not _kumeler.is_empty():
		_oz_k = (_oz_k + 1) % _kumeler.size()
		var k := _kumeler[_oz_k]
		k["oz"] = (int(k["oz"]) + 1) % (k["uye"] as Array).size()
		_uye_dene(k, k["oz"])


## Üye öbeğe uygun değilse öbek çözülür, yanlış döner
func _uye_dene(k: Dictionary, i: int) -> bool:
	var m := k["uye"][i] as MultiMeshInstance3D
	var mm: MultiMesh = k["mm"][i]
	if m.multimesh == mm and mm.mesh == k["mesh"] and m.material_override == k["malz"] and m.layers == k["katman"] and m.cast_shadow == k["golge"] \
			and m.visibility_range_end == 0.0 and (mm.visible_instance_count < 0 or mm.visible_instance_count == mm.instance_count) and _yamala(k, i, mm):
		return true
	var id := m.get_instance_id()
	_kusur[id] = int(_kusur.get(id, 0)) + 1
	_dagit(k, true)
	return false


## Değişen kopyalar öbeğin çizimlerine de yazılır (canlanan nöbetçi, düşen asker). Kopya sayısı değiştiyse yanlış döner
func _yamala(k: Dictionary, i: int, mm: MultiMesh) -> bool:
	var b := mm.buffer
	var e: PackedFloat32Array = k["tampon"][i]
	if b == e:
		return true
	if b.size() != e.size():
		return false
	var s: int = k["adim"]
	var nx := (k["uye"][i] as Node3D).global_transform
	var ayni: bool = nx == k["xf"]
	for j in b.size() / s:
		if b.slice(j * s, j * s + s) == e.slice(j * s, j * s + s):
			continue
		var t := mm.get_instance_transform(j)
		if not ayni:
			t = nx * t
		for y: Array in k["yer"][i]:
			var h := y[0] as MultiMesh
			h.set_instance_transform(int(y[1]) + j, t)
			if mm.use_colors:
				h.set_instance_color(int(y[1]) + j, mm.get_instance_color(j))
			if mm.use_custom_data:
				h.set_instance_custom_data(int(y[1]) + j, mm.get_instance_custom_data(j))
	k["tampon"][i] = b
	say["yama"] += 1
	var id: int = k["uye"][i].get_instance_id()
	_yamali[id] = int(_yamali.get(id, 0)) + 1
	_sicak[id] = [k, i, SICAK]
	if int(_yamali[id]) >= YAMA_EN:
		_kusur[id] = VAZGEC
		return false
	return true


func _exit_tree() -> void:
	while not _kumeler.is_empty():
		_dagit(_kumeler.back(), false)
