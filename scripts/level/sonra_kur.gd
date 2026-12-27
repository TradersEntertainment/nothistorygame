extends Node3D
## GÖRÜNECEKSE KUR: sokak aralarında kalan küçük ama pahalı parçalar (pazar tezgâhı) yüklemede değil, kameranın görebileceği yere
## gelince kurulur; o zamana dek hiç çizilmez, çarpışması olan kutuları çağıran baştan koyar.
##   SonraKur.ekle(host, [[Transform3D, Callable(düğüm)], …], [Rect2, …])   isler: Dressing._isler biçiminde (host'un yerelinde)
## Görebilir: MENZIL'den yakın ya da kamera parçadan, arada kalan evlerin üstünden bakacak kadar yüksekte (EGIM). alanlar (x, z): bölümün
## geçtiği yerler; oradan MENZIL içinde kalan parça ekle() çağrısında hemen kurulur. bitir(): kalanların hepsi (sınama, kare araçları)

const AgIs := preload("res://scripts/level/ag_is.gd")
const MENZIL := 320.0       # m: 2,5 m'lik tezgâh bu uzaklıkta 4 nokta kalır, çevresi 7 m'lik evlerle kapalıdır
const EGIM := 0.08          # kamera yüksekliği / uzaklık: karşı sıra evin damı üstünden meydanın içi ancak bundan dik görünür
const EN_UZAK := 900.0      # m: yüksekten de bakılsa pusta bundan ötesi seçilmez
const ARA := 0.35           # sn: iki kurulum arası (yürürken üst üste binip takılmasın); ACIL'den yakındaki beklemez
const ACIL := 150.0

var isler: Array = []
var _t := 0.0


static func ekle(host: Node3D, isler_: Array, alanlar: Array) -> Node3D:
	var s := new()
	s.name = "SonraKur"
	s.add_to_group("sonra_kur")
	host.add_child(s)
	for i: Array in isler_:
		var p := (i[0] as Transform3D).origin
		if alanlar.any(func(r: Rect2) -> bool: return Vector2(p.x, p.z).distance_to(Vector2(p.x, p.z).clamp(r.position, r.end)) < MENZIL):
			s._kur(i)
		else:
			s.isler.append(i)
	if s.isler.is_empty():
		s.set_process(false)
	return s


func _kur(i: Array) -> void:
	var n := Node3D.new()
	n.transform = i[0]
	add_child(n)
	(i[1] as Callable).call(n)
	LoadingScreen.nabiz("sonra_kur")


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = ARA
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	var k := global_transform.affine_inverse() * kam.global_position
	var en := -1
	var enu := INF
	for j in isler.size():
		var p := (isler[j][0] as Transform3D).origin
		var u := k.distance_to(p)
		if u < enu and (u < MENZIL or (u < EN_UZAK and k.y - p.y > u * EGIM)):
			en = j
			enu = u
	if en < 0:
		return
	AgIs.arkada(_kur.bind(isler[en]))      # ağlar iş parçacığında örülür, kare takılmaz
	isler.remove_at(en)
	if enu < ACIL:
		_t = 0.0
	if isler.is_empty():
		set_process(false)


func bitir() -> void:
	AgIs.ac()
	while not isler.is_empty():
		_kur(isler.pop_front())
	AgIs.kapat()
	set_process(false)
