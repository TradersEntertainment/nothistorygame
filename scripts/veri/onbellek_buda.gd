extends RefCounted
## ÖNBELLEK BUDAMA (ortak parça): diske pişen verinin dosya adı kod imzasıyla başlar ("1a2b3c4d_<özet>.res"). İmza değişince eski dosyalar
## bir daha okunmaz ama klasörde kalıyordu (28 Aralık: kurulu oyunda 1053 dosya, 270 MB). Oyun açıldıktan BEKLE saniye sonra, arkada:
## adı "bicim"e uyan, geçerli öneklerden biriyle başlamayan ve YAS'tan eski dosyalar silinir. Biçime uymayan dosyaya hiç dokunulmaz.
##   Buda.iste("user://crowd_cache", "^([0-9a-f]{8}_)?[0-9a-f]{32}\\.res$", func() -> Array: return ["1a2b3c4d_", …])
## Yalnız oyunun kendi pişirdiği, yeniden üretilebilen klasörde kullanılır (alt klasörlere girmez, user:// dışına çıkmaz). Geçerli önekle
## hiç dosya yoksa hiçbir şey silinmez: yeni sürüm daha bir şey pişirmemiştir. Bir günlük pay: iki sürümü aynı klasörle açan denemeler
## birbirinin verisini silmesin.

static var BEKLE := OS.get_environment("BUDA_SN").to_float() if OS.has_environment("BUDA_SN") else 60.0
static var YAS := int(OS.get_environment("BUDA_YAS")) if OS.has_environment("BUDA_YAS") else 86400
static var _istenen := {}


static func iste(klasor: String, bicim: String, onekler: Callable) -> void:
	var t := Engine.get_main_loop() as SceneTree
	if _istenen.has(klasor) or t == null or not klasor.begins_with("user://"):
		return
	_istenen[klasor] = true
	t.create_timer(BEKLE).timeout.connect(func() -> void:
		var o: Array = onekler.call()
		_bitir(WorkerThreadPool.add_task(func() -> void: buda(klasor, bicim, o), false, "onbellek_buda")))


## Görev bitince havuzdan alınır (beklenmez: bitmediyse yarım dakika sonra yine bakılır)
static func _bitir(no: int) -> void:
	(Engine.get_main_loop() as SceneTree).create_timer(30.0).timeout.connect(func() -> void:
		if WorkerThreadPool.is_task_completed(no):
			WorkerThreadPool.wait_for_task_completion(no)
		else:
			_bitir(no))


## Silinen dosya sayısı
static func buda(klasor: String, bicim: String, onekler: Array) -> int:
	var r := RegEx.create_from_string(bicim)
	if not klasor.begins_with("user://") or not r.is_valid() or onekler.is_empty() or onekler.has(""):
		return 0
	var eski: Array[String] = []
	var gecerli := 0
	for f in DirAccess.get_files_at(klasor):
		if onekler.any(func(o: String) -> bool: return f.begins_with(o)):
			gecerli += 1
		elif r.search(f) != null:
			eski.append(f)
	if gecerli == 0:
		return 0
	var sinir := int(Time.get_unix_time_from_system()) - YAS
	var n := 0
	for f in eski:
		var y := klasor.path_join(f)
		if FileAccess.get_modified_time(y) < sinir and DirAccess.remove_absolute(y) == OK:
			n += 1
	if n > 0:
		print("ONBELLEKBUDA %s: %d eski dosya silindi" % [klasor, n])
	return n
