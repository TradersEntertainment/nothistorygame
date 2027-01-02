extends Node
## Örtülü geçişin arka plan yükleyicisi: oyuncu kapıya yürürken sıradaki bölümün sahnesi, kişi ve dünya modelleri, istenen dosyalar
## iş parçacığında belleğe alınır; bölüm kurulurken `load` diskten değil bellekten döner.
## Arayüz: iste(yol, dosyalar) · hazir() · oran() 0–1 · birak() (yeni bölüm açıldı ya da vazgeçildi).
## Aynı anda en çok ES dosya (yürüyen oyunun çekirdekleri boş kalsın). Kuyruk bitince _process durur: boşta sıfır iş.
## Başsız kipte yüklemez: sahte çizicinin ağ kaydı iş parçacığına dayanıklı değil (GModel.on_yukle'deki gibi).

const ES := 2
const LISTE := preload("res://scripts/acikdunya/gecis_liste.gd")
const ONDEN := preload("res://scripts/veri/onden_dosya.gd")
const KADRO := "res://assets/models/g/kadro/%s.glb"

var yol := ""
var _bekleyen: Array[String] = []
var _suren: Array[String] = []
var _yetim: Array[String] = []
var _tut := {}                 # yol → Resource
var _hepsi := 0
var ms := 0                    # ölçüm: ilk istekten son dosyaya
var _t0 := 0


func _init() -> void:
	name = "GecisYukle"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func iste(p_yol: String, dosyalar: Array = []) -> void:
	if p_yol != yol:
		birak()
		yol = p_yol
		_t0 = Time.get_ticks_msec()
		ms = 0
		_ekle(p_yol)
		var bolum := p_yol.get_file().get_basename()
		for a: String in LISTE.KISI.get(bolum, []):
			_ekle(KADRO % a)
		for k: String in LISTE.KURAN.get(bolum, []):
			for a: String in LISTE.MODEL[k]:
				_ekle(GModel.yol(a))
	for d in dosyalar:
		_ekle(String(d))
	if DisplayServer.get_name() == "headless":
		_bekleyen.clear()
		return
	set_process(not _bekleyen.is_empty() or not _suren.is_empty())


func _ekle(d: String) -> void:
	if d == "" or _tut.has(d) or d in _bekleyen or d in _suren:
		return
	_bekleyen.append(d)
	_hepsi += 1


func _process(_d: float) -> void:
	for i in range(_yetim.size() - 1, -1, -1):
		if ResourceLoader.load_threaded_get_status(_yetim[i]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ResourceLoader.load_threaded_get(_yetim[i])
			_yetim.remove_at(i)
	for i in range(_suren.size() - 1, -1, -1):
		var d := _suren[i]
		var st := ResourceLoader.load_threaded_get_status(d)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_suren.remove_at(i)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_tut[d] = ResourceLoader.load_threaded_get(d)
		else:
			_hepsi -= 1            # yüklenemedi: bölüm kendi yolundan dener
		return                     # karede en çok bir dosya teslim alınır
	while _suren.size() < ES and not _bekleyen.is_empty():
		var d2: String = _bekleyen.pop_front()
		if ResourceLoader.exists(d2) and ResourceLoader.load_threaded_request(d2) == OK:      # varlık sorusu burada: 60'ı birden bir kareyi tutardı
			_suren.append(d2)
		else:
			_hepsi -= 1
	if _suren.is_empty():
		if ms == 0:
			ms = Time.get_ticks_msec() - _t0
			if yol != "":
				ONDEN.sessizce(yol)      # kapının beklediği liste bitti: oyuncu yürürken bölümün öbür dosyaları da okunur (kapı bunları beklemez)
		set_process(not _yetim.is_empty())


func hazir() -> bool:
	return _bekleyen.is_empty() and _suren.is_empty()


func oran() -> float:
	return 1.0 if _hepsi <= 0 else clampf(float(_tut.size()) / _hepsi, 0.0, 1.0)


## Süren istek yarıda kesilemez (motor iptal bilmez): bitince teslim alınıp atılır
func birak() -> void:
	_bekleyen.clear()
	_tut.clear()
	_hepsi = 0
	if yol != "" and not GameState.changing:
		ONDEN.birak()      # bölüm açılmadan vazgeçildi: önden okunanlar bellekte kalmasın
	yol = ""
	_yetim.append_array(_suren)
	_suren.clear()
	set_process(not _yetim.is_empty())
