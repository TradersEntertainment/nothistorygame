extends RefCounted
## ÖNDEN DOKU: kodla çizilen doku resimleri (tahta damarı, yaprak, kütük, kaya, sürülmüş tarla) yüklemenin başında iş parçacıklarında
## çizilmeye başlar; isteyen hazır resmi alır, bitmediyse bekler, hiç başlatılmadıysa o an yerinde çizilir. Resim her yolda aynıdır.
##   OndenDoku.iste("kanat", _kanat_resmi, KOD)     # başlat   ·   OndenDoku.al("kanat", _kanat_resmi, KOD) -> Image
## KOD: resmi çizen betik(ler): verilirse resim diskte de saklanır, sonraki yüklemede çizilmez, okunur (veri/hazir_resim.gd)
##   OndenDoku.hepsi()                              # RESSAM'daki betiklerin onden() işlevi: her biri elinde olmayanı ister
## cizen() -> Image: saf hesap (sahneye, ortak rastgele üretece, saklanan değişkene dokunmaz). Yalnız ana iş parçacığından çağrılır.

const Bekle := preload("res://scripts/veri/bekle.gd")

const RESSAM := ["res://scripts/world/ist/surlar_kapi.gd", "res://scripts/level/agac_kume.gd", "res://scripts/level/slipway.gd", "res://scripts/level/nature.gd"]

const HazirResim := preload("res://scripts/veri/hazir_resim.gd")

static var _is := {}      # ad → [görev, [resim]]


static func hepsi() -> void:
	for y: String in RESSAM:
		(load(y) as GDScript).call("onden")
	IstBitkiYama.isit()


static func iste(ad: String, cizen: Callable, kod: Array = []) -> void:
	if _is.has(ad):
		return
	var kutu := []
	var y := HazirResim.yol(ad, kod) if not kod.is_empty() else ""
	_is[ad] = [WorkerThreadPool.add_task(func() -> void: kutu.append(cizen.call() if y == "" else HazirResim.al(y, cizen)), false, "onden_doku"), kutu]


static func al(ad: String, cizen: Callable, kod: Array = []) -> Image:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return cizen.call()
	if not _is.has(ad):
		return cizen.call() if kod.is_empty() else HazirResim.al(HazirResim.yol(ad, kod), cizen)
	var e: Array = _is[ad]
	_is.erase(ad)
	Bekle.gorev(e[0])
	return e[1][0]
