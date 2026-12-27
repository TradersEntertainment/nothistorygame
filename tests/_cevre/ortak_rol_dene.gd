extends Node3D
## Bölümsüz deneme: RolKisi, BurcNobeti ve SurYasami dönem paketinden kişi alıyor mu.  bassiz.sh res://tests/_cevre/ortak_rol_dene.tscn
const RolKisi := preload("res://scripts/level/rol_kisi.gd")
const BurcNobeti := preload("res://scripts/level/burc_nobeti.gd")
const SurYasami := preload("res://scripts/npc/sur_yasami.gd")


func _ready() -> void:
	var z := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var kb := BoxShape3D.new()
	kb.size = Vector3(60, 1, 60)
	cs.shape = kb
	z.add_child(cs)
	z.position.y = -0.5
	add_child(z)
	for a: Dictionary in [{}, {"rol": "biz_nobetci"}, {"donem": "1453", "taraf": "osmanli"}, {"donem": "1815"}, {"donem": "yok"}]:
		var r := RolKisi.sec(a)
		print("ROL ", a, " -> ", r.get("ad", {}).get("tr", "(yok)"), " figur=", RolKisi.kalabalik(r).size())
	for a: Dictionary in [{}, {"rol": "biz_nobetci"}, {"donem": "1815"}]:
		var b := BurcNobeti.kur(self, [[Vector3(0, 3, 0), Vector2(3, 3)]], a)
		print("ROL burc ", a, " kume=", b.get_child_count())
		b.queue_free()
		var y := SurYasami.kur(self, a.merged({"devriye": [{"yol": [Vector3(-4, 0, 0), Vector3(4, 0, 0)]}], "nobetci": [{"yer": Vector3(0, 0, 4)}]}))
		for i in 12:
			await get_tree().physics_frame
		for p in y.find_children("*", "Person", true, false) + y.get_children().filter(func(c: Node) -> bool: return c is Person):
			print("ROL sur ", a, " ", p.get_meta("gderi_model", p.get_meta("gderi_tip", "-")), " taraf=", p.get_meta("taraf", "-"), " silahli=", p.has_meta("armed"))
		y.queue_free()
		await get_tree().process_frame
	print("ROL bitti")
	get_tree().quit()
