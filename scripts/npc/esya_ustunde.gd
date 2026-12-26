extends RefCounted
## EŞYA ÜSTÜNDE DURAN KİŞİ (sandalye, sandık, fıçı, masa üstü): ayak yerleştirme zemini ışınla arar; eşyanın üstünde çarpışma yoksa
## alttaki toprağı bulur, bacak eşyanın içinden yere uzar ya da dönerken havada kalır. Burada ayağın altına ince bir döşeme konur.
##   const EsyaUstunde := preload("res://scripts/npc/esya_ustunde.gd")
##   EsyaUstunde.kur(kisi)                                    # kişi yerine konduktan sonra, bir kez
##   EsyaUstunde.kur(kisi, {"boy": Vector2(0.42, 0.40)})      # üst yüzün eni ve derinliği (m)
## Döşeme kişinin ebeveynine bağlanır: ikisi aynı düğümün çocuğuysa (sandalye) birlikte taşınır, batar. Oyuncuya çarpmaz.

const KALIN := 0.03


static func kur(kisi: Node3D, ayar := {}) -> StaticBody3D:
	var boy: Vector2 = ayar.get("boy", Vector2(0.42, 0.40))
	var b := StaticBody3D.new()
	b.name = "UstDoseme"
	b.collision_layer = 1      # ayak ışınının baktığı katman (npc/ayak.gd)
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = Vector3(boy.x, KALIN, boy.y)
	s.shape = k
	b.add_child(s)
	kisi.get_parent().add_child(b)
	b.position = kisi.position - Vector3(0, KALIN * 0.5, 0)
	b.rotation = kisi.rotation
	var pl := kisi.get_tree().get_first_node_in_group("player") as PhysicsBody3D
	if pl:
		b.add_collision_exception_with(pl)
	if kisi.has_meta("no_ground"):
		kisi.remove_meta("no_ground")
	return b
