extends Node3D
## İLK KULLANIM (ortak parça): oyun sürerken ilk kez görünecek şey (top patlaması, surdan atılan taş) yükleme perdesi altında hazırlanır; yoksa ilk
## kullanıldığı karede diskten açılıyor ve gölgelendiricisi derleniyordu: oyun o anda 40-100 ms takılıyordu.
##   const IlkKullanim := preload("res://scripts/level/ilk_kullanim.gd")
##   IlkKullanim.iste(self, "tas", ["res://…/esya_tas.glb"], func(kok: Node3D) -> void: EsyaModel.tas(kok, 0.15))
## Dosyalar iş parçacığında açılır. Perde kalkmadan (kurulum_akisi) `kur` gizli `kok`un altına birer örnek koyar: dosya ve ağ elde kalır, Isitma da
## (isitma.gd) görünmeyen örneğin malzemesini çizip derletir. Perde yoksa dosyalar okununca kurulur. Sahne başına bir kez; başsız koşuda iş yapmaz.
## BÜTÜN BİR YER (bölümün sonunda gösterilecek manzara): perde altında gizli kurulur ve ısıtılır, perde kalkınca ağaçtan alınıp sırasını bekler (oyun
## sürerken ne çizilir ne işler). 4. bölümün kapanış ovası karartmada iki karede 3,9 sn donduruyordu.
##   IlkKullanim.yer(self, "kapanis", _ova_kur)                 # _ova_kur(kok) -> Node3D: kok'un altına kurar; ortam (WorldEnvironment) ve kişi koymaz
##   var v: Node3D = IlkKullanim.yer_al(self, "kapanis", _ova_kur)      # hazırsa o, değilse o anda kurulur; iki hâlde de `self`in altında, görünür

##   IlkKullanim.gecici(self, "nihat", _nihat_yap)     # o yerde SONRA belirecek kişi: yalnız dosyası ve çizimi hazırlansın diye kurulur, perde kalkınca silinir

static var _su: Node3D          # şimdiki sahnenin hazırlayıcısı
static var _su_sahne := 0

var _isler: Array = []          # [dosya yolları, kur]
var _adlar := {}
var _yerler := {}               # ad → kurulmuş, sırasını bekleyen yer
var _gecici: Array[Node] = []   # perde kalkınca silinecekler


static func yer(d: Node, ad: String, kur: Callable) -> void:
	iste(d, "yer_" + ad, [], func(kok: Node3D) -> void: kok._yerler[ad] = kur.call(kok))


static func gecici(d: Node, ad: String, kur: Callable) -> void:
	iste(d, "gecici_" + ad, [], func(kok: Node3D) -> void:
		var n: Node = kur.call()
		kok.add_child(n)
		kok._gecici.append(n))


static func yer_al(d: Node, ad: String, kur: Callable) -> Node3D:
	var v: Variant = (_su._yerler as Dictionary).get(ad) if is_instance_valid(_su) and d.is_inside_tree() and d.is_ancestor_of(_su) else null
	if not is_instance_valid(v):
		return kur.call(d)
	_su._yerler.erase(ad)
	if (v as Node).get_parent() != null:
		(v as Node).get_parent().remove_child(v)
	d.add_child(v)
	return v


static func iste(d: Node, ad: String, yollar: Array, kur: Callable) -> void:
	if DisplayServer.get_name() == "headless" or not d.is_inside_tree():
		return
	var kok := d.get_tree().root
	var sahne := d
	while sahne.get_parent() != null and sahne.get_parent() != kok:
		sahne = sahne.get_parent()
	if not is_instance_valid(_su) or _su_sahne != sahne.get_instance_id():
		_su = new()
		_su.name = "IlkKullanim"
		_su_sahne = sahne.get_instance_id()
		sahne.add_child.call_deferred(_su)
	_su._ekle(ad, yollar, kur)


func _init() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("kurulum_akisi")


func _ekle(ad: String, yollar: Array, kur: Callable) -> void:
	if _adlar.has(ad):
		return
	_adlar[ad] = true
	var var_olan := yollar.filter(func(y: String) -> bool: return ResourceLoader.exists(y))
	for y: String in var_olan:
		if not ResourceLoader.has_cached(y):
			ResourceLoader.load_threaded_request(y, "", true)
	_isler.append([var_olan, kur])
	set_process(true)


## Perde altında (GameState._akis_bitir): okunması süren dosya beklenir
func akis_bitir() -> void:
	for i: Array in _isler:
		_kur(i)
	_isler.clear()


func _process(_d: float) -> void:
	if LoadingScreen.current != null:      # perde sürüyor: akis_bitir alacak
		return
	for i: Array in _isler:
		if i[0].all(func(y: String) -> bool: return ResourceLoader.load_threaded_get_status(y) != ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			_isler.erase(i)
			_kur(i)
			return      # karede bir iş
	if _isler.is_empty():
		for v: Variant in _yerler.values():      # ısındı: oyun sürerken çizim ve işlem yükü olmasın
			if is_instance_valid(v) and (v as Node).get_parent() == self:
				remove_child(v)
		for n in _gecici:
			if is_instance_valid(n):
				n.queue_free()
		_gecici.clear()
		set_process(false)


func _notification(ne: int) -> void:
	if ne == NOTIFICATION_PREDELETE:
		for v: Variant in _yerler.values():
			if is_instance_valid(v) and (v as Node).get_parent() == null:
				(v as Node).free()


func _kur(i: Array) -> void:
	var tut := []      # `kur` load() ile alana dek önbellekte kalsınlar
	for y: String in i[0]:
		var s := ResourceLoader.load_threaded_get_status(y)
		tut.append(ResourceLoader.load_threaded_get(y) if s == ResourceLoader.THREAD_LOAD_LOADED or s == ResourceLoader.THREAD_LOAD_IN_PROGRESS else load(y))
	(i[1] as Callable).call(self)


## Gizli örnek: malzemenin gölgelendiricisi perde altında derlensin (coklu: parçacık ve toplu çizimin kullandığı çeşit)
func ornek(m: Material, coklu := false) -> void:
	var q := QuadMesh.new()
	q.material = m
	var g: GeometryInstance3D
	if coklu:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = q
		mm.instance_count = 1
		g = MultiMeshInstance3D.new()
		(g as MultiMeshInstance3D).multimesh = mm
	else:
		g = MeshInstance3D.new()
		(g as MeshInstance3D).mesh = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
