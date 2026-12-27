extends RefCounted
## ÖNDEN DOKU: kodla çizilen doku resimleri (tahta damarı, yaprak, kütük, kaya, sürülmüş tarla) yüklemenin başında iş parçacıklarında
## çizilmeye başlar; isteyen hazır resmi alır, bitmediyse bekler, hiç başlatılmadıysa o an yerinde çizilir. Resim her yolda aynıdır.
##   OndenDoku.iste("kanat", _kanat_resmi)          # başlat   ·   OndenDoku.al("kanat", _kanat_resmi) -> Image
##   OndenDoku.hepsi()                              # RESSAM'daki betiklerin onden() işlevi: her biri elinde olmayanı ister
## cizen() -> Image: saf hesap (sahneye, ortak rastgele üretece, saklanan değişkene dokunmaz). Yalnız ana iş parçacığından çağrılır.

const RESSAM := ["res://scripts/world/ist/surlar_kapi.gd", "res://scripts/level/agac_kume.gd", "res://scripts/level/slipway.gd", "res://scripts/level/nature.gd"]

static var _is := {}      # ad → [görev, [resim]]


static func hepsi() -> void:
	for y: String in RESSAM:
		(load(y) as GDScript).call("onden")
	IstBitkiYama.isit()


static func iste(ad: String, cizen: Callable) -> void:
	if _is.has(ad):
		return
	var kutu := []
	_is[ad] = [WorkerThreadPool.add_task(func() -> void: kutu.append(cizen.call()), false, "onden_doku"), kutu]


static func al(ad: String, cizen: Callable) -> Image:
	if OS.get_thread_caller_id() != OS.get_main_thread_id() or not _is.has(ad):
		return cizen.call()
	var e: Array = _is[ad]
	_is.erase(ad)
	WorkerThreadPool.wait_for_task_completion(e[0])
	return e[1][0]
