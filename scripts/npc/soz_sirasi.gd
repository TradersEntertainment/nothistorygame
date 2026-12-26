extends Node
## Söz sırası: oyuncu SERBESTKEN akan sözler (hud.soz_akisi) üst üste binmeden söylenir. Bölüm iş akışını bekletmez; söz sürerken
## bir sonraki iş başlayabilir.
##   const SozSirasi := preload("res://scripts/npc/soz_sirasi.gd")
##   sozler = SozSirasi.kur(hud)
##   sozler.ekle([["SPK_USTA", "D32O_U_01"], ["SPK_TOLGA", "D32O_T_U1"]], {"konusan": usta, "menzil": 14.0})     # beklenmez
##   sozler.ekle([["SPK_AZAP", "D32O_AZ_01"]], {"one": 2})      # süren SATIR bitince, sırada bekleyenlerin önüne geçer
##   sozler.bos()                                                # söylenecek söz kalmadı mı
##   await sozler.bitsin()     ·     sozler.birak()              # bekleyenleri bırak (iş çoktan ilerledi)
## opts: "one": int (0)          büyük olan önce; eşitlerde geliş sırası
##       "gecerli": Callable     sırası gelen satır hâlâ yerinde mi (bitmiş işin tarifi yeni iş sürerken gelmesin); değilse atlanır
##       "konusan", "menzil"     oyuncu ondan uzaktayken satır bekler, sırada bekleyen öbür sözler o arada söylenir
## Atlanan satırlar `dusen`de birikir (PACE koşusunda "PACE drop" diye yazılır).

var hud: Hud
var dur := Callable()      # true döndükçe sıradaki satır bekler (süreli iş sürerken sakin söz gelmez: 32o Rum ateşi); söylenen satır kesilmez
var dusen: Array[String] = []
var _kuyruk: Array[Dictionary] = []      # {"no", "one", "k": konuşan, "menzil"}
var _no := 0
var _satirda := false                    # şu an bir satır söyleniyor
var _bitsin := 0                         # bölüm sıranın bitmesini bekliyor: uzaktaki konuşan da söyler, yoksa ikisi de beklerdi


static func kur(p_hud: Hud) -> Node:
	var n: Node = load("res://scripts/npc/soz_sirasi.gd").new()
	n.set("hud", p_hud)
	n.name = "SozSirasi"
	p_hud.add_child(n)
	return n


func ekle(satirlar: Array, opts := {}) -> void:
	var o := opts.duplicate()
	_no += 1
	var e := {"no": _no, "one": int(o.get("one", 0)), "k": o.get("konusan"), "menzil": float(o.get("menzil", 9.0)), "kalan": satirlar.duplicate()}
	var g: Callable = o.get("gecerli", Callable())
	for ad in ["one", "konusan", "menzil", "gecerli"]:
		o.erase(ad)
	var yer := _kuyruk.size()
	while yer > 0 and int(_kuyruk[yer - 1]["one"]) < int(e["one"]):
		yer -= 1
	_kuyruk.insert(yer, e)
	await get_tree().process_frame      # çağıran aynı karede evresini değiştirebilir, öne geçecek sözü de ekleyebilir: ilk satıra ondan sonra bakılır
	if not is_inside_tree():
		return
	for l: Array in satirlar:
		while _sirada(e) and not _soyle_bilir(e):
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if l in _saklanan:      # birak() bu satırı geri verdi: bölüm yeniden sıraya koyar, düşmüş sayılmaz
			_saklanan.erase(l)
			continue
		(e["kalan"] as Array).erase(l)
		if not _sirada(e) or (g.is_valid() and not g.call()):
			dusen.append(String(l[1]))
			if GameState.pace:
				print("PACE drop key=%s sira" % l[1])
			continue
		_satirda = true
		await hud.soz_akisi([l], o)
		_satirda = false
	for i in _kuyruk.size():
		if _kuyruk[i]["no"] == e["no"]:
			_kuyruk.remove_at(i)
			break


func _sirada(e: Dictionary) -> bool:
	return _kuyruk.any(func(x: Dictionary) -> bool: return x["no"] == e["no"])


## Sıra bunda mı: süren satır yok, `dur` izin veriyor, önündekilerin hepsi uzakta kalan konuşanını bekliyor
func _soyle_bilir(e: Dictionary) -> bool:
	if _satirda or (dur.is_valid() and dur.call()):
		return false
	for x in _kuyruk:
		if x["no"] == e["no"]:
			return not _uzakta(x)
		if not _uzakta(x):
			return false
	return false


## Oyuncu konuşandan uzaklaştıysa söz bekler. Akış ilerlediyse (bölüm sözü bekliyor, oyuncu kilitli) beklemez: yoksa bölüm,
## oyuncunun geri dönemeyeceği bir sözde kilitlenirdi
func _uzakta(e: Dictionary) -> bool:
	if GameState.autotest and not GameState.pace:
		return false
	if not is_instance_valid(e["k"]) or _bitsin > 0 or int(hud.get("_zincir_beklenen")) > 0:
		return false
	var pl := get_tree().get_first_node_in_group("player") as Player
	return pl != null and not pl.frozen and pl.global_position.distance_to((e["k"] as Node3D).global_position) > float(e["menzil"])


func bos() -> bool:
	return _kuyruk.is_empty()


func bitsin() -> void:
	_bitsin += 1
	while is_inside_tree() and not bos():
		await get_tree().process_frame
	_bitsin -= 1


var _saklanan: Array = []

## Bekleyen sözler söylenmez, söylenen satır kesilmez (iş çoktan ilerledi: oyuncu boş ovada eski sözlerin bitmesini beklemesin).
## sakla: henüz söylenmemişse geri verilecek anahtarlar (yere bağlı olmayan sözler sonraki işin arasına konur, kaybolmaz)
func birak(sakla: Array = []) -> Array:
	var geri: Array = []
	for e in _kuyruk:
		for l: Array in e["kalan"]:
			if String(l[1]) in sakla:
				geri.append(l)
	_saklanan.append_array(geri)
	_kuyruk.clear()
	return geri
