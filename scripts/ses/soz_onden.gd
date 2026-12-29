extends RefCounted
## SÖZÜN SESİ ÖNDEN (ortak parça): seslendirme dosyası iş parçacığında okunur, söz açılırken oyun takılmaz. Dosyayı o anda açmak 21-26 ms tutuyordu
## (26. bölüm, 29 Aralık ölçümü: tests/_cevre/kart_olc.gd "ses"); her söz bir uzun kareydi.
##   const SozOnden := preload("res://scripts/ses/soz_onden.gd")
##   SozOnden.iste(yol)  söz istenir istenmez   ·   SozOnden.hazir(yol)  beklemeden alınabilir mi   ·   SozOnden.al(yol)  akış ya da null
## Ayar: TUT, son okunan kaç ses elde tutulur (aynı söz yinelenince yeniden okunmaz; söylenmekten vazgeçilen söz burada kalıp düşer).

const TUT := 16

static var _var := {}          # yol → dosya var mı (her soruş diske gidiyordu, 0,3 ms)
static var _istek := {}        # yol → true: iş parçacığında okunuyor
static var _elde: Array = []   # [yol, akış], en yenisi sonda


static func var_mi(yol: String) -> bool:
	if not _var.has(yol):
		_var[yol] = ResourceLoader.exists(yol)
	return _var[yol]


static func iste(yol: String) -> void:
	if _istek.has(yol) or not var_mi(yol) or ResourceLoader.has_cached(yol):
		return
	for y: String in _istek.keys():      # istenip söylenmeyenler toplanır
		if hazir(y):
			al(y)
	if ResourceLoader.load_threaded_request(yol) == OK:
		_istek[yol] = true


static func hazir(yol: String) -> bool:
	return not _istek.has(yol) or ResourceLoader.load_threaded_get_status(yol) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


static func al(yol: String) -> AudioStream:
	if not var_mi(yol):
		return null
	var s: AudioStream = null
	if _istek.erase(yol):
		s = ResourceLoader.load_threaded_get(yol) as AudioStream
	if s == null:
		s = load(yol) as AudioStream
	for i in _elde.size():
		if _elde[i][0] == yol:
			_elde.remove_at(i)
			break
	_elde.append([yol, s])
	if _elde.size() > TUT:
		_elde.pop_front()
	return s
