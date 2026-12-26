extends Node
## Söz sırası: oyuncu SERBESTKEN akan sözler (hud.soz_akisi) eklendikleri sırayla, üst üste binmeden söylenir. Bölüm iş akışını
## bekletmez; söz sürerken bir sonraki iş başlayabilir.
##   const SozSirasi := preload("res://scripts/npc/soz_sirasi.gd")
##   sozler = SozSirasi.kur(hud)
##   sozler.ekle([["SPK_USTA", "D32O_U_01"], ["SPK_TOLGA", "D32O_T_U1"]], {"konusan": usta, "menzil": 14.0})     # beklenmez
##   sozler.ayak("SPK_AZAP", "D32O_AZ_B1", 3.5)      # ayak üstü söz: süren sözler bitince söylenir (6 sn bekleyip düşmez)
##   sozler.bos()                                      # söylenecek söz kalmadı mı (ok yaylımı bunu bekler)
##   await sozler.bitsin()

var hud: Hud
var _verilen := 0
var _biten := 0
var dur := Callable()      # true döndükçe sıradaki satır bekler (süreli iş sürerken sakin söz gelmez: 32o Rum ateşi); söylenen satır kesilmez


static func kur(p_hud: Hud) -> Node:
	var n: Node = load("res://scripts/npc/soz_sirasi.gd").new()
	n.set("hud", p_hud)
	n.name = "SozSirasi"
	p_hud.add_child(n)
	return n


## opts "gecerli": Callable -> bool: sırası gelen satır işi bittiyse söylenmez (bitmiş işin tarifi yeni iş sürerken gelmesin)
func ekle(satirlar: Array, opts := {}) -> void:
	var sira := _verilen
	_verilen += 1
	while _biten < sira:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if dur.is_valid():      # satır satır: iş, zincirin ortasında başlarsa kalanı bekler
		var g0: Callable = opts.get("gecerli", Callable())
		var bekci := func() -> bool: return not g0.is_valid() or g0.call()
		opts = opts.merged({"gecerli": bekci}, true)
	var o := opts.duplicate()
	var k = o.get("konusan")
	if k is Node3D:
		o.erase("konusan")
		var menzil := float(o.get("menzil", 9.0))
		o["bekle"] = func() -> bool: return _uzakta(k, menzil, sira)
	if o.has("gecerli"):
		var g: Callable = o["gecerli"]
		o.erase("gecerli")
		for l: Array in satirlar:
			while dur.is_valid() and dur.call():
				await get_tree().process_frame
				if not is_inside_tree():
					return
			if g.call():
				await hud.soz_akisi([l], o)
	else:
		await hud.soz_akisi(satirlar, o)
	_biten = sira + 1


## Oyuncu konuşandan uzaklaştıysa söz bekler. Akış ilerlediyse (arkada söz ya da say() bekliyor, oyuncu kilitli) beklemez: yoksa
## bölüm, oyuncunun geri dönemeyeceği bir sözde kilitlenirdi
func _uzakta(k, menzil: float, sira: int) -> bool:
	if not is_instance_valid(k) or _verilen > sira + 1 or int(hud.get("_zincir_beklenen")) > 0:
		return false
	var pl := get_tree().get_first_node_in_group("player") as Player
	return pl != null and not pl.frozen and pl.global_position.distance_to((k as Node3D).global_position) > menzil


func bos() -> bool:
	return _biten >= _verilen


func bitsin() -> void:
	while is_inside_tree() and not bos():
		await get_tree().process_frame


## gecerli: sıra gelince söz hâlâ yerinde mi (altıncı demetten sonra "Bir. Hendek derin…" denmesin)
func ayak(konusan: String, anahtar: String, sn := 3.5, gecerli := Callable()) -> void:
	await bitsin()
	while is_inside_tree() and dur.is_valid() and dur.call():
		await get_tree().process_frame
	if is_inside_tree() and (not gecerli.is_valid() or gecerli.call()):
		hud.bark(konusan, anahtar, sn)
