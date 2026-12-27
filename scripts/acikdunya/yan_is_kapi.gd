extends Node
## YAN İŞİN KAPISI: eli dolu, kovalanan ya da süreli iş gören oyuncuya yan oyun (pazarlık, kazan, ok, mangala, talim) açılmaz; istemi
## de çıkmaz. Elinde Sultan'ın tepsisiyle Urban'ın tezgâhının önünden geçen oyuncuya "Hatıra gülle için pazarlık" açılıyor, oyun onu
## tezgâha çekip donduruyordu (6). Oyuncu boşalınca kapı kendiliğinden açılır.
## Kurulum: YanIsKapi.kur(govde)   govde: E alanı (StaticBody3D). Props.interactable "mg:" ve "yi:" kimlikli alanlara kendisi kurar
##   YanIsKapi.mesgul(oyuncu, hud) -> String   "" serbest · "el" · "kacis" · "sure" · "is"   (yan işi kendi başlatan da buna sorar)
## Bölümün aç/kapa anahtarıyla (nokta_ac: çarpışma katı) çakışmaz: kapı yalnız E alanının biçimini uyutur.

const ON_EK := ["mg:", "yi:"]      # bu kimliklerle başlayan E alanı yan iştir
const ARA := 0.1                    # sn: yoklama aralığı
const UZAK := 14.0                  # m: bundan uzaktaki alana bakılmaz

var _t := 0.0
var _kapali := false


static func yan_is_mi(kimlik: String) -> bool:
	return ON_EK.any(func(o: String) -> bool: return kimlik.begins_with(o))


static func kur(govde: StaticBody3D) -> Node:
	var n: Node = (load("res://scripts/acikdunya/yan_is_kapi.gd") as GDScript).new()
	n.name = "YanIsKapi"
	govde.add_child(n)
	return n


## Oyuncu şu an yan işe neden başlayamaz ("" : başlayabilir)
static func mesgul(p: Player, hud: Hud) -> String:
	if p == null or not p.is_inside_tree():
		return ""
	if _el_dolu(p):
		return "el"
	if p.combat or p.is_down or p.floating or p.ladder != null:
		return "kacis"
	if hud != null:
		if hud.sureli_an():
			return "kacis"
		if hud._hedef_ham.contains("⏱"):
			return "sure"
		if hud._chase_box.visible and (hud._chase_box.get_child(0) as Label).text.contains("⏱"):
			return "sure"
	for i: Node in p.get_tree().get_nodes_in_group("is_durumu"):      # boş durmanın bedeli olan bir iş sürüyor
		if not i.is_queued_for_deletion() and not bool(i.get("bitti")) and not (i.get("kademeler") as Array).is_empty():
			return "is"
	return ""


## Elinde ya da omzunda taşıdığı bir şey var mı (tepsi, torba, kova, kalas, gösterdiği kâğıt)
static func _el_dolu(p: Player) -> bool:
	var e: Variant = p._prop_item
	if is_instance_valid(e) and (e as Node3D).is_inside_tree() and not (e as Node3D).is_queued_for_deletion() and (e as Node3D).visible:
		return true
	if p._both_r != Vector3.INF or p.free_hold != Vector3.INF or p._hizlar.has("yuk"):
		return true
	return p.camera != null and p.camera.get_children().any(func(c: Node) -> bool:
		return c.has_meta("carry_pivot") and (c as Node3D).visible and not c.is_queued_for_deletion())


func _physics_process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = ARA
	var g := get_parent() as StaticBody3D
	var p := get_tree().get_first_node_in_group("player") as Player
	if g == null or p == null or not p.is_inside_tree() or not g.is_inside_tree():
		return
	if g.global_position.distance_squared_to(p.global_position) > UZAK * UZAK:
		return
	var h := get_tree().get_first_node_in_group("hud") as Hud
	if h != null and h.mini_oyun_acik() or load("res://scripts/acikdunya/yan_is.gd").oynaniyor(get_tree()):      # oyun sürerken kendi elini (yay, kepçe, kova) dolu saymaz
		return
	var k := mesgul(p, h) != ""
	if k == _kapali:
		return
	_kapali = k
	for c in g.get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).disabled = k
