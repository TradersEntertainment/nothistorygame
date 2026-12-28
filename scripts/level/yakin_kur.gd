extends Node
## YAKLAŞINCA KUR: ancak belli bir uzaklığa dek çizilen (visibility_range_end) ağır parça, oyuncu o uzaklığa yaklaşana dek kurulmaz.
##   const YakinKur := preload("res://scripts/level/yakin_kur.gd")
##   YakinKur.ekle(host, kutu, 420.0, 32, hesap, koy)
## kutu: parçanın sardığı yer (AABB, host'un yerelinde) · menzil: görünürlük uzaklığı (m) · parca: iş kaça bölünür
## hesap(i) -> Variant: ağır iş, sırayla, iş parçacığında (sahne ağacına ve çizime dokunmaz) · koy(i, sonuc): ana iş parçacığında, karede bir parça
## Uzaklık kutunun en yakın yerine ölçülür, motor ortasına bakar: parça görünmeden önce hazır olur, geç kalmaz. İlk bakışta zaten
## menzildeyse (bölüm orada açıldı, perde inik) beklemeden kurulur.

const Bekle := preload("res://scripts/veri/bekle.gd")

const PAY := 150.0      # menzilin dışında kalan hazırlık payı (at 10 m/sn: 15 sn)
const ARA := 0.25       # sn: uzaklık ne sıklıkla sorulur

var _host: Node3D
var _kutu: AABB
var _menzil: float
var _parca: int
var _hesap: Callable
var _koy: Callable
var _is := -1
var _dur := false
var _hazir: Array = []      # iş parçacığının bitirdikleri; ana iş parçacığı kilitle alır
var _kilit := Mutex.new()
var _konan := 0
var _t := 0.0
var _baktim := false


static func ekle(host: Node3D, kutu: AABB, menzil: float, parca: int, hesap: Callable, koy: Callable) -> Node:
	var y := new()
	y.name = "YakinKur"
	y._host = host
	y._kutu = kutu
	y._menzil = menzil
	y._parca = parca
	y._hesap = hesap
	y._koy = koy
	host.add_child(y)
	return y


## Dikdörtgenlerden biri (x, z; kutuyla aynı eksende) parçayı görecek kadar yakın mı: bölüm orada geçiyorsa baştan kurulsun
static func yakin(kutu: AABB, menzil: float, alanlar: Array) -> bool:
	var k := Rect2(kutu.position.x, kutu.position.z, kutu.size.x, kutu.size.z).grow(menzil)
	return alanlar.any(func(r: Rect2) -> bool: return k.intersects(r))


static func hemen(parca: int, hesap: Callable, koy: Callable, ad: String) -> void:
	for i in parca:
		koy.call(i, hesap.call(i))
		LoadingScreen.nabiz(ad)


func _uzaklik() -> float:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return INF
	var p := _host.global_transform.affine_inverse() * kam.global_position
	return p.distance_to(p.clamp(_kutu.position, _kutu.end))


func _process(dt: float) -> void:
	if _is >= 0:
		_kilit.lock()
		var var_mi := _konan < _hazir.size()
		var s: Variant = _hazir[_konan] if var_mi else null
		if var_mi:
			_hazir[_konan] = null
		_kilit.unlock()
		if var_mi:
			_koy.call(_konan, s)
			_konan += 1
		if _konan >= _parca:
			queue_free()
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = ARA
	var u := _uzaklik()
	if u == INF:
		return
	if not _baktim and u <= _menzil:
		hemen(_parca, _hesap, _koy, "yakin_kur")
		queue_free()
		set_process(false)
		return
	_baktim = true
	if u <= _menzil + PAY:
		_is = WorkerThreadPool.add_task(_calis, false, "yakin_kur")


func _calis() -> void:
	for i in _parca:
		if _dur:
			return
		var s: Variant = _hesap.call(i)
		_kilit.lock()
		_hazir.append(s)
		_kilit.unlock()


func _exit_tree() -> void:
	_dur = true      # süren parça biter, gerisi yapılmaz
	if _is >= 0:
		Bekle.gorev(_is)
		_is = -1
