extends RefCounted
## YER SOR: "bu noktada zemin kaç metre, burası su mu" sorusunun bölüme göre cevabı. Askerler, okçular, at ve bölük yerini
## bundan bulur; verilmezse herkes bugünkü yoluna bakar (1453'ün sur kesiti ve suyu).
##   const YerSor := preload("res://scripts/level/yer_sor.gd")
##   YerSor.kur(self, func(x: float, z: float) -> float: return tepe_y(x, z), func(p: Vector3) -> bool: return p.y < 0.3)
## Bölümün _ready'sinde bir kez; ikisi de isteğe bağlı. Kuran düğüm ağaçtan çıkınca kendiliğinden temizlenir, sonraki bölüme sızmaz.
## Okuyanlar: Assault.ground_y (hücum, PoseCrew, BattleExtras, Nisanci) ve Binek._su. Tek atın suyu için Binek "su_sor" yeter.

## PARÇALARIN "zemin" AYARI: tek biçim (x, z) -> y (metre, dünya). Parça ayarı kendi okumaz, şunu yazar:
##   p.y = YerSor.y(self, ayar["zemin"], p)      # ayar > bölümün zemini > ışın > yedek (verilmezse p.y)
##   var f := YerSor.bic(ayar["zemin"])           # ayar > bölümün zemini; ikisi de yoksa geçersiz Callable (yükseklik değişmesin)
## Eski biçimler, (Vector3) -> y ve (Vector3) -> Vector3, okunur; yeni kod yazmaz.

static var zemin := Callable()      # (x, z) -> y
static var su := Callable()         # (Vector3) -> bool
static var _sahip := 0


static func kur(sahip: Node, p_zemin := Callable(), p_su := Callable()) -> void:
	zemin = p_zemin
	su = p_su
	_sahip = sahip.get_instance_id()
	sahip.tree_exiting.connect(_birak.bind(_sahip), CONNECT_ONE_SHOT)


static func y(host: Node3D, ayar: Callable, p: Vector3, yedek := NAN) -> float:
	if ayar.is_valid() and ayar.get_argument_count() == 1:      # eski biçim
		return _sayi(ayar.call(p))
	var f := ayar if ayar.is_valid() else zemin
	if f.is_valid():
		return float(f.call(p.x, p.z))
	var h := Unclip.floor_y(host, p, 1.2, 60.0, true)
	if not is_nan(h):
		return h
	return p.y if is_nan(yedek) else yedek


static func bic(ayar: Callable) -> Callable:
	if not ayar.is_valid():
		return zemin
	if ayar.get_argument_count() != 1:
		return ayar
	return func(x: float, z: float) -> float: return _sayi(ayar.call(Vector3(x, 0.0, z)))


static func _sayi(v: Variant) -> float:
	return (v as Vector3).y if v is Vector3 else float(v)


## Yeni bölüm eskisinden önce kurulduysa eskinin gidişi yeninin cevabını silmez
static func _birak(kim: int) -> void:
	if kim == _sahip:
		zemin = Callable()
		su = Callable()
		_sahip = 0
