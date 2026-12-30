extends RefCounted
## GÖLGELENDİRİCİ ÖNBELLEĞİ (ortak parça). Motor (4.4 ve 4.8, gl_compatibility) her 3B gölgelendirici için ilk kullanımda dört ÖNTANIMLI çeşidi de derleyip
## user://shader_cache'e yazar; oyun bunların hiçbiriyle çizmez (çizilen çeşidin anahtarı ışığa ve gölgeye göre her zaman başkadır). Dosyaların çoğunda
## 6-7 programın 4'ü budur: ilk açılışta derlenir, sonraki her yüklemede boşuna okunur (dosya başına ~1 MB).
##   GolgeOnbellek.tohumla()     # açılışta, 3B çizimden önce: adı bilinen gölgelendiricilere 0 programlı geçerli dosya koyar; motor yalnız gerekeni derler
##   GolgeOnbellek.incelt()      # arka planda (menü, oyun içi): öntanımlı çeşitleri var olan dosyalardan çıkarır
## Çizilen programlara dokunulmaz, görüntü değişmez: eksik çeşit gerekirse motor onu o an derler. Dosya biçimi başka bir motor sürümünde
## değişebilir: yalnız ONTANIMLAR'daki sürümlerde çalışır, dosyanın boyu bire bir tutmazsa ona dokunulmaz.
## AD listesi (golge_ad.txt, satır başına bir ad) arac/golge_ad.py ile ölçüm klasörlerinden çıkarılır: ad, gölgelendiricinin kodundan gelir, ekran kartından değil.

const Bekle := preload("res://scripts/veri/bekle.gd")

# Motor sürümü → scene.glsl öntanımlı özelleşmesinin anahtarı (özelleşme listesi uzadıkça bitler kayar; 4.8: gerçek 109 dosyada doğrulandı).
# Dosya biçimi (başlık, sürüm 3, 4 çeşit) ikisinde aynı. Listede olmayan sürümde bu parça çalışmaz
const ONTANIMLAR := {"4.4.1": 0x280090, "4.8": 0x2800220}
const KOK := "user://shader_cache/SceneShaderGLES3"
const ISARET := 0x43534C47          # "GLSC"
const CESIT := 4                    # renk, renk (çoğaltma), derinlik, derinlik (çoğaltma)
const AD := "res://scripts/veri/golge_ad.txt"
const TAZE := 8                     # sn: motorun az önce yazdığı dosyaya dokunma

static var kapali: bool = OS.has_environment("GOLGE_ONBELLEK0") or not ONTANIMLAR.has(_surum())
static var ONTANIM: int = ONTANIMLAR.get(_surum(), -1)
static var _is := -1
static var _dur := false


static func _surum() -> String:
	return str(Engine.get_version_info()["string"]).get_slice("-", 0)


static func _klasorler() -> PackedStringArray:
	var r := PackedStringArray()
	for d in DirAccess.get_directories_at(KOK):
		r.append(KOK + "/" + d + "/")
	return r


## Döndürdüğü: konan dosya sayısı. Motor klasörü (kartın sınırlarına göre adlanır) açılışta kendisi açar
static func tohumla() -> int:
	if kapali or DisplayServer.get_name() == "headless" or not FileAccess.file_exists(AD):
		return 0
	var ad := FileAccess.get_file_as_string(AD)
	var iz := ad.md5_text()
	var bos := PackedByteArray()
	bos.resize(12 + CESIT * 4)
	bos.encode_u32(0, ISARET)
	bos.encode_u32(4, 3)
	bos.encode_u32(8, CESIT)
	var n := 0
	for k in _klasorler():
		if FileAccess.get_file_as_string(k + "tohum.iz") == iz:
			continue
		for a in ad.split("\n", false):
			if a.length() == 40 and not FileAccess.file_exists(k + a + ".cache"):
				var f := FileAccess.open(k + a + ".cache", FileAccess.WRITE)
				if f == null or not f.store_buffer(bos):
					return n
				n += 1
		var s := FileAccess.open(k + "tohum.iz", FileAccess.WRITE)
		if s != null:
			s.store_string(iz)
	return n


## Arka planda; bir oturumda art arda çağrılabilir (yalnız yeni yazılmış dosyalar okunur)
static func incelt() -> void:
	if kapali or DisplayServer.get_name() == "headless" or (_is >= 0 and not WorkerThreadPool.is_task_completed(_is)):
		return
	if _is >= 0:
		Bekle.gorev(_is)
	_dur = false
	_is = WorkerThreadPool.add_task(_incelt, false, "golge_onbellek")


## Yükleme başlarken: diski bölüme bırak (elindeki dosyayı bitirir, ~10 ms)
static func dur() -> void:
	_dur = true


static func _incelt() -> void:
	var n := 0
	var b0 := 0
	var b1 := 0
	for k in _klasorler():
		for a in DirAccess.get_files_at(k):
			if _dur:
				return
			if not a.ends_with(".cache"):
				continue
			var y := k + a
			if not _kalin(y):
				continue
			var t := FileAccess.get_modified_time(y)
			if Time.get_unix_time_from_system() - t < TAZE:
				continue
			var b := FileAccess.get_file_as_bytes(y)
			var c := ince(b)
			if c.is_empty():
				continue
			var g := "%s.%d.gec" % [y, OS.get_process_id()]
			var f := FileAccess.open(g, FileAccess.WRITE)
			if f == null:
				return
			var tamam := f.store_buffer(c)
			f.close()
			if tamam and FileAccess.get_modified_time(y) == t and DirAccess.rename_absolute(g, y) == OK:
				n += 1
				b0 += b.size()
				b1 += c.size()
			else:
				DirAccess.remove_absolute(g)
				if not tamam:      # disk dolu
					return
			OS.delay_msec(4)
	if n > 0:
		print("GOLGE onbellek inceldi dosya=%d %d -> %d MB" % [n, b0 / 1000000, b1 / 1000000])


## Yalnız başına bakar: ilk çeşidin ilk programı öntanımlı mı (motor onu hep başa yazar)
static func _kalin(y: String) -> bool:
	var f := FileAccess.open(y, FileAccess.READ)
	if f == null or f.get_length() < 28 or f.get_32() != ISARET:
		return false
	f.seek(8)
	return f.get_32() == CESIT and f.get_32() > 0 and f.get_64() == ONTANIM


## Öntanımlı çeşitler çıkarılmış dosya; biçim tutmuyorsa ya da çıkacak bir şey yoksa boş
static func ince(b: PackedByteArray) -> PackedByteArray:
	if b.size() < 12 or b.decode_u32(0) != ISARET or b.decode_u32(8) != CESIT:
		return PackedByteArray()
	var o := b.slice(0, 12)
	var p := 12
	var atilan := 0
	for v in CESIT:
		if p + 4 > b.size():
			return PackedByteArray()
		var c := b.decode_u32(p)
		p += 4
		var kac := 0
		var parca := PackedByteArray()
		for i in c:
			if p + 12 > b.size():
				return PackedByteArray()
			var anahtar := b.decode_u64(p)
			var boy := b.decode_u32(p + 8)
			var son := p + 12 + (4 + boy if boy > 0 else 0)
			if son > b.size():
				return PackedByteArray()
			if anahtar == ONTANIM:
				atilan += 1
			else:
				parca.append_array(b.slice(p, son))
				kac += 1
			p = son
		var s := PackedByteArray()
		s.resize(4)
		s.encode_u32(0, kac)
		o.append_array(s)
		o.append_array(parca)
	return o if p == b.size() and atilan > 0 else PackedByteArray()
