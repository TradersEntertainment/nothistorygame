extends RefCounted
## HIZ 44: sıcak karakter kodunun yerel (C++) yolu. `tools/hiz/cevir.py` GDScript işlevlerini C++'a çevirir; kaynak GDScript
## kalır. Kütüphane yoksa, açılmazsa ya da bu betiklerden üretilmediyse `al()` null döner ve oyun GDScript yoluyla aynen çalışır.
## GDERI_HIZ0=1: yerel yolu kapat (eski yol; eşdeğerlik sınaması bununla). GDERI_HIZ_KIT=/yol/libhiz.so: geliştirme kütüphanesi.

static var _y: Object
static var _soruldu := false
static var _tut: Object      # GDERI_HIZ0 kıyasında: nesne serbest kalırsa yeri sonrakine verilir, kişilerin kimliği (rasgele tohum) kayar


## Yerel giriş nesnesi (HizYerel) ya da null. İlk kişi kurulurken açılır (betikler yüklenirken değil: döngüsel yükleme)
static func al() -> Object:
	if not _soruldu:
		_soruldu = true
		_y = _ac()
	return _y


static func _ac() -> Object:
	# Kıyasta (GDERI_HIZ_KIT verilmişse) eski yol da kitaplığı açar, yalnız kullanmaz: nesne kimlikleri (evreler
	# get_instance_id'den seçiliyor) iki koşuda aynı kalsın
	var kapali := OS.has_environment("GDERI_HIZ0") and OS.get_environment("GDERI_HIZ0") != "0"
	if kapali and not OS.has_environment("GDERI_HIZ_KIT"):
		return null
	var kit := _kitaplik()
	if kit == "":
		return null
	DirAccess.make_dir_recursive_absolute("user://hiz")
	var gde := "user://hiz/hiz_%d.gdextension" % OS.get_process_id()
	var f := FileAccess.open(gde, FileAccess.WRITE)
	if f == null:
		return null
	f.store_string("[configuration]\nentry_symbol = \"hiz_ac\"\ncompatibility_minimum = \"4.4\"\ncompatibility_maximum = \"4.4\"\n[libraries]\n%s = \"%s\"\n"
			% [OS.get_name().to_lower(), kit.replace("\\", "/")])      # ters bölü ayar dosyasında kaçış imi
	f.close()
	var d := GDExtensionManager.load_extension(gde)
	DirAccess.remove_absolute(gde)
	if d != GDExtensionManager.LOAD_STATUS_OK or not ClassDB.class_exists(&"HizYerel"):
		push_warning("HIZ yerel kitaplık açılmadı (%d): GDScript yolu" % d)
		return null
	var n: Object = ClassDB.instantiate(&"HizYerel")
	# Kaynak değiştiyse kitaplık bayattır (dışa aktarılmış oyunda kaynak metni yoktur: kitaplık aynı yayında üretilir)
	var oz: Dictionary = n.call("ozetler")
	for b: String in oz:
		if FileAccess.file_exists(b) and FileAccess.get_file_as_string(b).replace("\r", "").md5_text() != oz[b]:
			print("HIZ yerel kitaplık bayat (%s değişmiş): GDScript yolu" % b.get_file())
			return null
	if not n.call("baslat"):
		return null
	_tut = n
	print("HIZ yerel yol ", "kapalı (GDERI_HIZ0)" if kapali else "açık")
	return null if kapali else n


## Kitaplık yolu. Paketli oyunda kitaplık paketin içindedir (res://hiz/, yayında üretilir): güncelleyici yalnız ana dosyayı
## değiştirir, yanına konan DLL eskirdi. İlk açılışta user://hiz/<özet>/ altına çıkar; her açılışta özetiyle doğrulanır.
## Yazılamıyorsa, silinmişse ya da tutmuyorsa "" döner: GDScript yolu
static func _kitaplik() -> String:
	if OS.has_environment("GDERI_HIZ_KIT"):
		return OS.get_environment("GDERI_HIZ_KIT")
	var ic := "res://hiz/hiz.%s.%s.bin" % [OS.get_name().to_lower(), "universal" if OS.get_name() == "macOS" else Engine.get_architecture_name()]
	if not FileAccess.file_exists(ic):
		return ""
	var oz := FileAccess.get_sha256(ic)
	var uz: String = {"Windows": "dll", "macOS": "dylib"}.get(OS.get_name(), "so")
	var d := "user://hiz/" + oz.left(16)
	var yol := "%s/hiz.%s" % [d, uz]
	if not (FileAccess.file_exists(yol) and FileAccess.get_sha256(yol) == oz):
		DirAccess.make_dir_recursive_absolute(d)
		# Geçici adla yazılıp yeniden adlandırılır: yarıda kesilen yazım ya da aynı anda açılan ikinci oyun bozuk dosya bırakmaz
		var g := "%s/%d.tmp" % [d, OS.get_process_id()]
		var f := FileAccess.open(g, FileAccess.WRITE)
		if f == null:
			return ""
		f.store_buffer(FileAccess.get_file_as_bytes(ic))
		f.close()
		if FileAccess.get_sha256(g) == oz:
			DirAccess.rename_absolute(g, yol)
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(g)
		if not FileAccess.file_exists(yol) or FileAccess.get_sha256(yol) != oz:
			push_warning("HIZ yerel kitaplık çıkarılamadı: GDScript yolu")
			return ""
		_eskileri_sil(oz.left(16))
	return ProjectSettings.globalize_path(yol)


## Önceki sürümlerin kitaplıkları (yalnız user://hiz/<16 hane>/hiz.*). Açık bir eski oyun kullanıyorsa Windows silmez: kalır
static func _eskileri_sil(kalan: String) -> void:
	for d in DirAccess.get_directories_at("user://hiz"):
		if d == kalan or d.length() != 16 or not d.is_valid_hex_number():
			continue
		for f in DirAccess.get_files_at("user://hiz/" + d):
			if f.begins_with("hiz.") or f.ends_with(".tmp"):
				DirAccess.remove_absolute("user://hiz/%s/%s" % [d, f])
		DirAccess.remove_absolute("user://hiz/" + d)
