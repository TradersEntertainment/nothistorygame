extends RefCounted
## HAZIR RESİM (ortak parça): kodla çizilen ya da başka bir dokudan türetilen resim (kalabalığın giysi dokusu, soldurulmuş çadır, kaya, kütük,
## tahta damarı) bir kez hesaplanır, diske yazılır; sonraki yüklemelerde dosyadan gelir. Bunlar her bölümde baştan hesaplanıyordu: yalnız
## kalabalığın 17 dokusu 26'da 3,0 sn, 30o'da 3,4 sn ana iş parçacığını tutuyordu. Resim bit bit aynıdır (sıkıştırma kayıpsız, küçük boyları da içinde).
##   const HazirResim := preload("res://scripts/veri/hazir_resim.gd")
##   var y := HazirResim.yol("kaya", ["res://scripts/level/nature.gd"], girdi)      # ana iş parçacığında: ad + çizen kodun özeti + girdinin izi
##   var im := HazirResim.al(y, _kaya_resmi)                                        # iş parçacığında da olur; dosya yoksa çizer ve yazar
## Kodun özeti: arac/imza_ek/resim_<tür>.json varsa yalnız çizen işlevlerin imzası, yoksa betiğin tamamı. Tür verilmezse adın kendisi (sondaki rakamsız)
## cizen() -> Image yalnız koda ve girdiye bağlı olmalı. girdi: kaynak dokunun izi (kaynak_izi), renk, ölçü. Dosya paketle de gelebilir
## (KodImza.oku_yolu: assets/onbellek/hazir_resim). HAZIRRESIM0=1: hep baştan. HAZIRRESIM_SINA=1: her okunanı yeniden çizip karşılaştırır.

const KodImza := preload("res://scripts/veri/kod_imza.gd")
const KLASOR := "user://hazir_resim/"
const ISARET := 0x31525A48      # "HZR1"
const SAKLA := 3                # aynı adın en çok bu kadar eski hâli durur (iki kopya aynı klasörü kullanabilir)

static var kapali := OS.has_environment("HAZIRRESIM0")
static var sina := OS.has_environment("HAZIRRESIM_SINA")
static var say := PackedInt32Array([0, 0, 0])      # okunan, çizilen, sınamada tutmayan
static var _klasor := false


static func yol(ad: String, kod: Array, girdi := "", tur := "") -> String:
	if not _klasor:
		_klasor = true
		DirAccess.make_dir_recursive_absolute(KLASOR)
	return KodImza.oku_yolu(KLASOR + ad + "_" + (KodImza.al("resim_" + (tur if tur != "" else ad.rstrip("0123456789")), kod) + "|" + girdi).md5_text() + ".rsm")


static func al(y: String, cizen: Callable) -> Image:
	var im := oku(y)
	if im != null:
		say[0] += 1
		if sina:
			var t: Image = cizen.call()
			if t == null or t.get_format() != im.get_format() or t.get_size() != im.get_size() or t.has_mipmaps() != im.has_mipmaps() or t.get_data() != im.get_data():
				say[2] += 1
				print("HAZIRRESIM TUTMADI ", y.get_file())
			else:
				print("HAZIRRESIM ayni ", y.get_file())
		return im
	im = cizen.call()
	say[1] += 1
	if im != null and not kapali and y.begins_with("user://"):
		if OS.get_thread_caller_id() == OS.get_main_thread_id():
			WorkerThreadPool.add_task(yaz.bind(y, im.duplicate()), false, "hazir_resim")
		else:
			yaz(y, im)
	return im


static func oku(y: String) -> Image:
	if kapali:
		return null
	var f := FileAccess.open_compressed(y, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null or f.get_32() != ISARET:
		return null
	var w := f.get_32()
	var h := f.get_32()
	var bicim := f.get_32()
	var kucuk := f.get_32() == 1
	var n := f.get_32()
	var d := f.get_buffer(n)
	if d.size() != n or w < 1 or h < 1:
		return null
	return Image.create_from_data(w, h, kucuk, bicim as Image.Format, d)


static func yaz(y: String, im: Image) -> void:
	var g := "%s.%d_%d.gec" % [y, OS.get_process_id(), OS.get_thread_caller_id()]
	var f := FileAccess.open_compressed(g, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	var d := im.get_data()
	for x: int in [ISARET, im.get_width(), im.get_height(), im.get_format(), int(im.has_mipmaps()), d.size()]:
		f.store_32(x)
	f.store_buffer(d)
	f.close()
	if DirAccess.rename_absolute(g, y) != OK:
		DirAccess.remove_absolute(g)
		return
	var on := y.get_file().left(-37)      # "_<32 hane>.rsm" düşünce: ad
	var l: Array = []
	for b in DirAccess.get_files_at(KLASOR):
		if b.ends_with(".rsm") and b.left(-37) == on:
			l.append([FileAccess.get_modified_time(KLASOR + b), b])
	l.sort()
	for i in l.size() - SAKLA:
		DirAccess.remove_absolute(KLASOR + String(l[i][1]))


## Başka bir dokudan türetilen resmin girdisi: o dokunun içe aktarılmış dosyasının izi. Boş: iz bulunamadı, resim diske konmamalı
static var _iz := {}
static var _acilis := Time.get_unix_time_from_system() - Time.get_ticks_msec() / 1000.0

static func kaynak_izi(kaynak: String) -> String:
	if _iz.has(kaynak):
		return _iz[kaynak]
	var d := kaynak.get_slice("::", 0)
	var h := ""
	if FileAccess.file_exists(d + ".import"):
		h = FileAccess.get_file_as_string(d + ".import").get_slice("\npath", 1).get_slice("=\"", 1).get_slice("\"", 0)      # path= ya da path.s3tc=
	elif FileAccess.file_exists(d):
		h = d
	var s := ""
	if h.begins_with("res://") and FileAccess.file_exists(h):
		var z := FileAccess.get_modified_time(h)
		if z < _acilis - 5.0:      # oyun açıldıktan sonra yenilendiyse hangi hâlinin yüklendiği bilinmez
			s = "%s|%s" % [kaynak, FileAccess.get_md5(h) if z == 0 or KodImza.paket_gibi() else "%d_%d" % [z, FileAccess.open(h, FileAccess.READ).get_length()]]
	_iz[kaynak] = s
	return s
