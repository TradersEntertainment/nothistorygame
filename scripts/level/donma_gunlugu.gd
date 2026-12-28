extends Node
## Donma günlüğü: oyunun ana işi 60 saniye boyunca tek kare ilerlemezse nerede kaldığını user://donma.txt'ye yazar
## (tarih, sahne, kurulumda en son yapılan iş, boş bellek). 27 Aralık'ta 20o bir kez açılışta donmuş, günlük boş kaldığı için
## nedeni bulunamamıştı: donan oyunun kendi günlüğü diske inmiyor, bu dosya hemen kapatılır.
## Hiçbir şeyi düzeltmez ve kapatmaz, yalnız yazar. Bölümden ve yıldan bağımsızdır (kod: GameState başlatır).
## TAKILMA (28 Aralık): oynarken TAKIL_MS'yi aşan her kare user://takilma.txt'ye tek satır: saat, sahne, evre, oyuncunun yeri, süre ve sürenin
## betikte mi, çizimde mi, motorda mı geçtiği. Yükleme perdesi açıkken, odak yokken ve ilk karede yazılmaz; oturumda en çok TAKIL_EN satır.
## Bilgisayar uykuya geçerse iki sayaç birlikte durur; süre saatten değil bekleme adımından sayılır.

const Bekle := preload("res://scripts/veri/bekle.gd")

const ADIM_MS := 500
const ESIK_ADIM := 120          # 120 x 0,5 sn
const EN_BUYUK := 65536         # dosya bundan büyükse baştan başlar

const TAKIL_MS := 300
const TAKIL_EN := 150

static var son_is := ""         # LoadingScreen.nabiz yazar: kurulumda en son başlanan iş

var _kare := 0
var _sahne := ""
var _bitti := false
var _is: Thread
var esik := ESIK_ADIM
var _tk := 0                    # bu düğümün önceki _process'i, çizim başı, çizim sonu (us)
var _tk_c0 := 0
var _tk_c1 := 0
var _tk_say := 0
var _tk_perde := true


func _ready() -> void:
	name = "DonmaGunlugu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000000
	RenderingServer.frame_pre_draw.connect(func() -> void: _tk_c0 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _tk_c1 = Time.get_ticks_usec())
	_is = Thread.new()
	_is.start(_bak)


func _process(_delta: float) -> void:
	_takilma_bak()
	_kare += 1
	if _kare % 30 == 0:
		var s := get_tree().current_scene
		_sahne = s.scene_file_path.get_file() if s else "(sahne yok)"


func _takilma_bak() -> void:
	var t := Time.get_ticks_usec()
	var on := _tk
	_tk = t
	var perde: bool = GameState._loader != null or GameState.changing
	var atla := perde or _tk_perde or on == 0      # perdenin kalktığı kare de perdenin işidir
	_tk_perde = perde
	if atla or t - on < TAKIL_MS * 1000 or _tk_say >= TAKIL_EN or GameState.autotest or not (get_window().has_focus() or OS.has_environment("TAKILMA")):
		return
	_tk_say += 1
	var sc := get_tree().current_scene
	var p := get_tree().get_first_node_in_group("player") as Node3D
	var evre: Variant = sc.get("phase") if sc else null
	_satir("user://takilma.txt", "%s %s evre=%s yer=%s  %d ms = betik %d + cizim %d + motor %d  elde=%s duraklat=%s" % [Time.get_datetime_string_from_system(false, true),
		sc.scene_file_path.get_file() if sc else "-", evre if evre != null else "-", p.global_position.round() if p else "-", (t - on) / 1000,
		maxi(0, _tk_c0 - on) / 1000, maxi(0, _tk_c1 - _tk_c0) / 1000, maxi(0, t - _tk_c1) / 1000, GameState.bag[int(p.get("held")) - 1] if p and int(p.get("held") if p.get("held") != null else 0) in range(1, GameState.bag.size() + 1) else "-",
		get_tree().paused])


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
	var b := OS.get_memory_info()
	var satir := "%s %s sahne=%s son_is=%s kare=%d bos_bellek=%d MB bos_ayrilabilir=%d MB" % [Time.get_datetime_string_from_system(false, true), ne,
		_sahne, son_is, _kare, int(b.get("free", 0)) / 1048576, int(b.get("available", 0)) / 1048576]
	_satir("user://donma.txt", satir)
	print("DONMA ", satir)


static func _satir(yol: String, satir: String) -> void:
	var f := FileAccess.open(yol, FileAccess.READ_WRITE) if FileAccess.file_exists(yol) else FileAccess.open(yol, FileAccess.WRITE)
	if f:
		if f.get_length() > EN_BUYUK:
			f.resize(0)
		f.seek_end()
		f.store_line(satir)
		f.close()
