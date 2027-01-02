extends RefCounted
## GÜVENLİ BEKLEYİŞ (ortak parça): ana iş parçacığı havuzdaki bir işi beklerken çizim sunucusunun sırasını da boşaltır.
## NEDEN (28 Aralık): havuzdaki iş bir ağı ya da dokuyu ekran belleğinden geri okursa (surface_get_arrays, get_mesh_arrays, get_faces, SurfaceTool.create_from,
## Texture.get_image, MultiMesh.buffer, ağ içeren ResourceSaver.save, SubViewport.new) cevabı ana işten bekler; ana iş de WorkerThreadPool.wait_for_task_completion
## içindeyse sırayı boşaltmaz ve İKİSİ DE SONSUZA DEK BEKLER: 26 boş makinede açılırken böyle dondu, bir günde 11 koşu daha. Beş satırlık projede her seferinde
## yinelendi; sırayı boşaltan bekleyişte olmadı. Kural: oyunda düz wait_for_task_completion / wait_for_group_task_completion / Thread.wait_to_finish YAZILMAZ.
##   const Bekle := preload("res://scripts/veri/bekle.gd")
##   Bekle.gorev(id)   ·   Bekle.obek(id)   ·   var r: Variant = Bekle.is_parcasi(thread)   ·   var s := Bekle.yukle(yol) as PackedScene
## DOSYA DA ÖYLE (2 Ocak): önden istenmiş (load_threaded_request) ve hâlâ okunan dosya ana işte düz load() ile alınırsa ana iş yükleyiciyi bekler, yükleyici de
## havuzda yer: havuzun yerleri ekran belleğinden okuyan işlerle doluysa kimse ilerlemez (30o ve 38o açılırken "DONDU 300 sn", 28-29 Aralık). Kural: önden
## istenebilen dosya ana işte load() ile değil Bekle.yukle() ile alınır.
## Bitmiş işte ek yük yok (tek soru). Ana iş parçacığı değilse motorun kendi beklemesi (havuz o sırada başka iş yapar).

const HIZLI := 40            # önce 50 µs arayla (2 ms), sonra işlemciyi bırakarak
const ARA_HIZLI := 50
const ARA := 2100


static func gorev(id: int) -> Error:
	if id < 0:
		return ERR_INVALID_PARAMETER
	if _ana():
		var n := 0
		while not WorkerThreadPool.is_task_completed(id):
			n = _bosalt(n)
	return WorkerThreadPool.wait_for_task_completion(id)


static func obek(id: int) -> void:
	if id < 0:
		return
	if _ana():
		var n := 0
		while not WorkerThreadPool.is_group_task_completed(id):
			n = _bosalt(n)
	WorkerThreadPool.wait_for_group_task_completion(id)


static func is_parcasi(t: Thread) -> Variant:
	if _ana():
		var n := 0
		while t.is_alive():
			n = _bosalt(n)
	return t.wait_to_finish()


## load() gibi; dosya o sırada iş parçacığında okunuyorsa bitene dek çizim sırasını boşaltarak bekler. Okunmuyorsa ek yük tek sorudur
static func yukle(yol: String) -> Resource:
	if _ana():
		var n := 0
		while ResourceLoader.load_threaded_get_status(yol) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			n = _bosalt(n)
	return load(yol)


## Kendi yoklama döngüsü olanlar (ag_is.gd) her turda çağırır
static func bosalt() -> void:
	RenderingServer.force_sync()


static func _ana() -> bool:
	return OS.get_thread_caller_id() == OS.get_main_thread_id()


static func _bosalt(n: int) -> int:
	RenderingServer.force_sync()
	OS.delay_usec(ARA_HIZLI if n < HIZLI else ARA)
	return n + 1
