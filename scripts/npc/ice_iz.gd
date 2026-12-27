extends RefCounted
## İÇE AKTARILMIŞ MODELİN İZİ (26 Aralık). Disk önbellekleri (user://gderi_ag, isik_ao, crowd_cache) kaynak .glb'nin özetiyle ya da
## katalogdaki baytıyla anahtarlıydı. Oyun ise .glb'yi değil, .godot/imported içindeki içe aktarılmış ağı yükler: yeni .glb konup
## içe aktarma bitmeden koşan oyun ESKİ ağı YENİ anahtarla yazıyordu; doku yeni, köşe dokusu (UV) eski kalan kişiler paramparça görünüyordu.
## Şimdi: 1) anahtar, yüklenen içe aktarılmış dosyanın kendi özeti; 2) oyun açıldıktan sonra yenilenen modelin ağı diske YAZILMAZ
## (hangi hâlinin yüklendiği bilinemez; bir sonraki açılış yazar). Paketli oyunda dosyalar değişmez, ek denetim yapılmaz.

const KOK := "res://assets/models/g/"
const PAY := 5.0                 # sn: içe aktarmanın son dosyası yazılırken açılan oyun da "yeni" sayılır

static var _acilis := Time.get_unix_time_from_system() - Time.get_ticks_msec() / 1000.0
static var _hedef := {}          # .glb yolu → içe aktarılmış dosyanın yolu
static var _iz := {}
static var _liste := {}          # klasör → [.glb yolları]
static var _yeni := {}            # klasör listesi → true (bir kez görülen yenilik kalıcıdır)
static var _paket := -1          # dosyalar paketin içinde mi (yazılış zamanı 0): -1 bakılmadı
static var _bakis := {}           # klasör listesi → biri_yeni son bakış (ms)


static func hedef(glb: String) -> String:
	if not _hedef.has(glb):
		# Godot'un adlandırması: <dosya>-<kaynak yolunun md5'i>.scn (298 .import dosyası açılmasın); tutmazsa kayıttan okunur
		var h := "res://.godot/imported/%s-%s.scn" % [glb.get_file(), glb.md5_text()]
		if not FileAccess.file_exists(h):
			h = ""
		if h == "" and FileAccess.file_exists(glb + ".import"):
			h = FileAccess.get_file_as_string(glb + ".import").get_slice("\npath=\"", 1).get_slice("\"", 0)
			if not h.begins_with("res://"):
				h = ""
		_hedef[glb] = h
	return _hedef[glb]


## Yüklenen dosyanın kendi özeti (dosya okunur: tek model için). Boş: içe aktarılmamış
static func iz(glb: String) -> String:
	if not _iz.has(glb):
		var h := hedef(glb)
		_iz[glb] = FileAccess.get_md5(h) if h != "" and FileAccess.file_exists(h) else ""
	return _iz[glb]


## Klasördeki bütün modellerin izi: içe aktarılmış dosyaların yazılış zamanları (dosya açılmaz). Paketli oyunda boş (zaman 0)
static func klasor(ad: String) -> String:
	if _paket == 1:
		return ""
	var s := ""
	for g: String in _glbler(ad):
		var h := hedef(g)
		var z := FileAccess.get_modified_time(h) if h != "" else 0
		if _paket < 0 and h != "":
			_paket = int(z == 0)
		if _paket == 1:
			return ""
		s += "%d," % z
	return s.md5_text()


## Model oyun açıldıktan sonra yeniden içe aktarıldı mı (paket içindeki dosyanın zamanı 0'dır)
static func yeni(glb: String) -> bool:
	var h := hedef(glb)
	return h != "" and FileAccess.get_modified_time(h) >= _acilis - PAY


## Verilen klasörlerdeki modellerden biri oyun açıldıktan sonra yenilendi mi
static func biri_yeni(adlar: Array) -> bool:
	var l := "|".join(adlar)
	if _yeni.has(l) or _paket == 1 or Time.get_ticks_msec() - int(_bakis.get(l, -10000)) < 2000:      # yüklemede art arda pişen ağlar için bir bakış yeter
		return _yeni.has(l)
	_bakis[l] = Time.get_ticks_msec()
	for ad: String in adlar:
		for g: String in _glbler(ad):
			if yeni(g):
				_yeni[l] = true
				return true
	return false


static func _glbler(ad: String) -> Array:
	if not _liste.has(ad):
		var l := []
		for f in DirAccess.get_files_at(KOK + ad):
			if f.ends_with(".glb.import"):
				l.append(KOK + ad + "/" + f.trim_suffix(".import"))
		l.sort()
		_liste[ad] = l
	return _liste[ad]
