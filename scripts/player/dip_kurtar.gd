extends Node
## DİPTEN KURTARMA: çıkışı olmayan bir yere (hendek, çukur, iskelenin altı) düşen oyuncu orada kalmaz; ekran kısa süre
## kararır, oyuncu güvenli yerde, işine dönük kalkar. Her karede kendi bakar; bölümün akışı beklemez.
##   var dip := preload("res://scripts/player/dip_kurtar.gd").kur(self, player, hud, {"dip_y": -6.0, "yer": Vector3(0, 0, 48)})
##   dip.yer = tepe          ·   dip.bak = usta          ·   dip.acik = false
##   await dip.bitsin()      # bölüm oyuncuyu dondurmadan ÖNCE çağırır: kararma sürerken dondurursa açılışta donma çözülürdü
## Ayarlar: "dip_y" (float: bunun altı dip) ya da "dipte" (Callable(Vector3) -> bool: şekli karışık çukur), "yer" (Vector3 ya da
## Callable -> Vector3: kalkacağı yer), "bak" (Vector3, Node3D ya da Callable -> Vector3: kalkınca baktığı), "evre" (Callable: kararırken
## değeri değişirse bölüm başka işe geçmiştir, oyuncuya dokunulmaz).

signal alindi

var oyuncu: Player
var hud: Hud
var dipte := Callable()
var dip_y := -INF
var yer: Variant = null
var bak: Variant = null
var evre := Callable()
var acik := true
var aliniyor := false
var sayi := 0                     # kaç kez alındı


static func kur(host: Node, p_oyuncu: Player, p_hud: Hud, ayar := {}) -> Node:
	var n: Node = load("res://scripts/player/dip_kurtar.gd").new()
	n.name = "DipKurtar"
	n.set("oyuncu", p_oyuncu)
	n.set("hud", p_hud)
	for ad: String in ["dipte", "dip_y", "yer", "bak", "evre", "acik"]:
		if ayar.has(ad):
			n.set(ad, ayar[ad])
	host.add_child(n)
	return n


func _process(_delta: float) -> void:
	if not acik or aliniyor or not is_instance_valid(oyuncu) or oyuncu.frozen or oyuncu.is_down:
		return
	var p := oyuncu.global_position
	if p.y < dip_y or (dipte.is_valid() and bool(dipte.call(p))):
		_al()


## Süren kurtarma bitene dek bekler (yoksa hemen döner)
func bitsin() -> void:
	while aliniyor and is_inside_tree():
		await get_tree().process_frame


func _al() -> void:
	aliniyor = true
	sayi += 1
	var e: Variant = evre.call() if evre.is_valid() else null
	oyuncu.frozen = true
	await hud.fade_to(1.0, 0.3)
	if _ayni(e):
		var g: Variant = _nokta(yer)
		if g is Vector3:
			oyuncu.velocity = Vector3.ZERO
			oyuncu.global_position = (g as Vector3) + Vector3(0, 0.05, 0)
		var b: Variant = _nokta(bak)
		if b is Vector3:
			oyuncu.face((b as Vector3) + Vector3(0, 1.6 if bak is Node3D else 0.0, 0))
		await hud.fade_to(0.0, 0.3)
		if _ayni(e):
			oyuncu.frozen = false
	aliniyor = false
	alindi.emit()


func _ayni(e: Variant) -> bool:
	return is_inside_tree() and is_instance_valid(oyuncu) and (not evre.is_valid() or evre.call() == e)


static func _nokta(x: Variant) -> Variant:
	match typeof(x):      # silinmiş kişiye "is" sorulmaz (hata verir)
		TYPE_CALLABLE:
			return x.call() if (x as Callable).is_valid() else null
		TYPE_OBJECT:
			return (x as Node3D).global_position if is_instance_valid(x) and x is Node3D else null
	return x
