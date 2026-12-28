extends Node
## Donma günlüğü: oyunun ana işi 60 saniye boyunca tek kare ilerlemezse nerede kaldığını user://donma.txt'ye yazar
## (tarih, sahne, kurulumda en son yapılan iş, boş bellek). 27 Aralık'ta 20o bir kez açılışta donmuş, günlük boş kaldığı için
## nedeni bulunamamıştı: donan oyunun kendi günlüğü diske inmiyor, bu dosya hemen kapatılır.
## Hiçbir şeyi düzeltmez ve kapatmaz, yalnız yazar. Bölümden ve yıldan bağımsızdır (kod: GameState başlatır).
## Bilgisayar uykuya geçerse iki sayaç birlikte durur; süre saatten değil bekleme adımından sayılır.

const Bekle := preload("res://scripts/veri/bekle.gd")

const ADIM_MS := 500
const ESIK_ADIM := 120          # 120 x 0,5 sn
const EN_BUYUK := 65536         # dosya bundan büyükse baştan başlar

static var son_is := ""         # LoadingScreen.nabiz yazar: kurulumda en son başlanan iş

var _kare := 0
var _sahne := ""
var _bitti := false
var _is: Thread
var esik := ESIK_ADIM


func _ready() -> void:
	name = "DonmaGunlugu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is = Thread.new()
	_is.start(_bak)


func _process(_delta: float) -> void:
	_kare += 1
	if _kare % 30 == 0:
		var s := get_tree().current_scene
		_sahne = s.scene_file_path.get_file() if s else "(sahne yok)"


func _exit_tree() -> void:
	_bitti = true
	if _is and _is.is_started():
		Bekle.is_parcasi(_is)


## İş parçacığında: yalnız sayaca bakar, sahne ağacına dokunmaz
func _bak() -> void:
	var son := -1
	var durgun := 0
	while not _bitti:
		OS.delay_msec(ADIM_MS)
		if _kare != son:
			if durgun >= esik:
				_yaz("COZULDU %d sn sonra" % (durgun * ADIM_MS / 1000))
			son = _kare
			durgun = 0
			continue
		durgun += 1
		if durgun == esik or durgun == esik * 5:
			_yaz("DONDU %d sn" % (durgun * ADIM_MS / 1000))


func _yaz(ne: String) -> void:
	const YOL := "user://donma.txt"
	var b := OS.get_memory_info()
	var satir := "%s %s sahne=%s son_is=%s kare=%d bos_bellek=%d MB bos_ayrilabilir=%d MB" % [Time.get_datetime_string_from_system(false, true), ne,
		_sahne, son_is, _kare, int(b.get("free", 0)) / 1048576, int(b.get("available", 0)) / 1048576]
	var f := FileAccess.open(YOL, FileAccess.READ_WRITE) if FileAccess.file_exists(YOL) else FileAccess.open(YOL, FileAccess.WRITE)
	if f:
		if f.get_length() > EN_BUYUK:
			f.resize(0)
		f.seek_end()
		f.store_line(satir)
		f.close()
	print("DONMA ", satir)
