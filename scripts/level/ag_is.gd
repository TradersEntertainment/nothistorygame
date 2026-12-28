extends RefCounted
## AĞ İŞİ: saf hesapla örülen ağlar (direk, tezgâh malı, kiremit çatı) iş parçacıklarında örülür; ana iş parçacığı yalnız düğümü ekler ve
## hazır diziyi ağa koyar. Kapsam açıkken verilen işler yan yana koşar, kapsam kapanınca hepsi yerindedir: çağıran farkı görmez.
##   const AgIs := preload("res://scripts/level/ag_is.gd")
##   AgIs.ac();  AgIs.ver(hesap, koy) …;  AgIs.kapat()        # kapat(): iç içe açılabilir, en dıştaki kapanınca hepsi bitmiştir
##   AgIs.arkada(func() -> void: tezgah_kur(…))               # oyun sürerken: beklemez, bitenler karede bir parça yerine konur
## hesap() -> Variant: iş parçacığında (sahne ağacına, çizime, ortak rastgele üretece dokunmaz) · koy(sonuc): ana iş parçacığında, verilen
## sırayla. Kapsam açık değilse ya da ana iş parçacığında değilse iş o anda, yerinde yapılır (eski davranış).

const Bekle := preload("res://scripts/veri/bekle.gd")

static var _derin := 0
static var _arka := 0
static var _bek: Array = []          # [görev, kutu, koy]: kapsam kapanınca beklenir
static var _sonra: Array = []        # aynısı: arkada bitecekler
static var _gec := false             # şu an konan, oyun sürerken gelen bir ağ


static func _ana() -> bool:
	return OS.get_thread_caller_id() == OS.get_main_thread_id()


static func acik() -> bool:
	return _derin > 0 and _ana()


static func ac() -> void:
	if _ana():
		_derin += 1


## oyunda: bölüm kurulmuyor, oyun sürüyorsa bekleme (yaklaşınca kurulan parça: ağları iş parçacığında örülür, birkaç karede yerine konur)
static func kapat(oyunda := false) -> void:
	if not _ana():
		return
	_derin = maxi(_derin - 1, 0)
	if _derin == 0:
		if _arka > 0 or (oyunda and not LoadingScreen.nabiz_acik()):
			_arkaya()
		else:
			bitir()


static func ver(hesap: Callable, koy: Callable) -> void:
	if not acik():
		koy.call(hesap.call())
		return
	var kutu := []
	_bek.append([WorkerThreadPool.add_task(func() -> void: kutu.append(hesap.call()), true, "ag_is"), kutu, koy])


## Tek büyük iş, parçaları yan yana: parcalar[i]() -> yüzey dizileri; koy(d): parçalar sırayla uç uca eklenmiş (dizinsiz, aynı biçimli)
static func ver_parcali(parcalar: Array, koy: Callable) -> void:
	var toplam := []
	for i in parcalar.size():
		var son := i == parcalar.size() - 1
		ver(parcalar[i], func(d: Array) -> void:
			toplam.append(d)
			if son:
				koy.call(_ekle(toplam)))


static func _ekle(p: Array) -> Array:
	var o: Array = p[0]
	for a in o.size():
		if o[a] == null:
			continue
		var h: Variant = o[a]
		for i in range(1, p.size()):
			h.append_array(p[i][a])
		o[a] = h
	return o


## Kapsamda verilenleri bekler ve yerine koyar (ağı hemen okuyacak olan da çağırabilir)
static func bitir() -> void:
	while not _bek.is_empty():
		var l := _bek
		_bek = []
		for e: Array in l:
			while not WorkerThreadPool.is_task_completed(e[0]):
				LoadingScreen.nabiz("ag_is")
				Bekle.bosalt()      # iş ağ okuyorsa cevabı ana işten bekler (veri/bekle.gd)
				OS.delay_usec(150)
			Bekle.gorev(e[0])
			(e[2] as Callable).call(e[1][0])


## Oyun sürerken arkaya bırakılanlar da dahil hepsi (sınama ve kare araçları)
static func hepsini_bitir() -> void:
	while not _sonra.is_empty():
		var e: Array = _sonra.pop_front()
		Bekle.gorev(e[0])
		_gec = true
		(e[2] as Callable).call(e[1][0])
		_gec = false
	bitir()


static func arkada(is_: Callable) -> void:
	if not _ana():
		is_.call()
		return
	bitir()
	_arka += 1
	ac()
	is_.call()
	kapat()
	_arka -= 1


static func _arkaya() -> void:
	var agac := Engine.get_main_loop() as SceneTree
	if agac == null:
		bitir()
		return
	_sonra.append_array(_bek)
	_bek = []
	if not _sonra.is_empty() and not agac.process_frame.is_connected(_kare):
		agac.process_frame.connect(_kare)


static func _kare() -> void:
	if not _sonra.is_empty() and WorkerThreadPool.is_task_completed(_sonra[0][0]):
		var e: Array = _sonra.pop_front()
		Bekle.gorev(e[0])
		_gec = true
		(e[2] as Callable).call(e[1][0])
		_gec = false
	if _sonra.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_kare)


## Ağı sonra dolacak düğüm: dizi gelince ağı takar (düğüm o arada silindiyse atlar). dizi boşsa boş ağ
static func aga(mi: MeshInstance3D, hesap: Callable) -> void:
	ver(hesap, func(d: Array) -> void: tak(mi, ag(d)))


## Oyun sürerken gelen ağ: ışık, dış hat ve gölge ayarı ağaca giren düğüme bir kez, ağına bakarak verilir (Isik, IstGorselDil). Düğüm o an
## ağsızdı: ağı gelince ağaca yeniden girer
static func tak(mi: MeshInstance3D, m: Mesh) -> void:
	if not is_instance_valid(mi):
		return
	mi.mesh = m
	var p := mi.get_parent()
	if _gec and p != null:
		var i := mi.get_index()
		p.remove_child(mi)
		p.add_child(mi)
		p.move_child(mi, i)


static func ag(d: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if not d.is_empty() and d[Mesh.ARRAY_VERTEX] != null and not (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	return m
