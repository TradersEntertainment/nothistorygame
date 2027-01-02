extends Node
## Kapalı büyük mekân (Ayasofya): oyuncu içerideyken ortam ışığı, pozlama ve güneş yavaşça kısılır (göz alışır), çıkınca
## dışarının O ANKİ değerine döner. Dışarının değeri saklanıp geri yazılmaz: bölüm, gün akışı ya da hava bu değerleri
## içerideyken değiştirirse yeni değer "dışarısı" sayılır. (Girişte saklanan değer, geçiş bitmeden geri girilince
## kısılmış ışığı asıl değer sanıyor, dışarısı her seferinde biraz daha kararıyordu.)

const ORTAM := 0.12                # içerideki ortam ışığı (akşam ayini, sis; gündüz sahnesi kendi değerini verir: ic_ortam, ic_poz)
const POZ := 0.6
const GUNES := 0.15                # güneşin içeride kalan payı
const GIRIS := 1.2                 # sn
const CIKIS := 1.0

var ortam: Environment
var gunes: DirectionalLight3D
var ic_ortam := ORTAM
var ic_poz := POZ
var icerde := false:
	set(v):
		icerde = v
		set_process(true)

var _k := 0.0
var _dis := {}                     # ad -> dışarıdaki değer
var _yaz := {}                     # ad -> bizim son yazdığımız


func _ready() -> void:
	process_priority = 90          # gün akışından (50) ve bölümden sonra
	set_process(icerde)
	RenderingServer.frame_pre_draw.connect(_uygula)      # aynı karede sonradan yazan geçişler de kısılsın


func _process(delta: float) -> void:
	_k = move_toward(_k, 1.0 if icerde else 0.0, delta / (GIRIS if icerde else CIKIS))
	_uygula()
	if _k <= 0.0 and not icerde:
		_dis.clear()
		_yaz.clear()
		set_process(false)


func _uygula() -> void:
	if (_k <= 0.0 and _yaz.is_empty()) or ortam == null:
		return
	_kis(ortam, "ambient_light_energy", ic_ortam, 0.0)
	_kis(ortam, "tonemap_exposure", ic_poz, 0.0)
	if is_instance_valid(gunes):
		_kis(gunes, "light_energy", 0.0, GUNES)


## hedef: içerideki değer; pay > 0 ise dışarıdaki değerin payı. Dışarısı zaten daha loşsa aydınlatmaz.
func _kis(o: Object, ad: String, hedef: float, pay: float) -> void:
	var su_an: float = o.get(ad)
	if not _yaz.has(ad) or not is_equal_approx(su_an, _yaz[ad]):
		_dis[ad] = su_an
	var d: float = _dis[ad]
	o.set(ad, lerpf(d, minf(d, d * pay if pay > 0.0 else hedef), _k))
	_yaz[ad] = float(o.get(ad))
