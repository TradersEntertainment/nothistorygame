extends Node3D
## Yatan denetiminin sınaması: sur eteğine başını sokan, düzgün yatan, yorgan altındaki, havada yatan. Beklenen: 1 gomuk, 1 havada.
class Oyuncu extends Player:
	func _ready() -> void: pass
	func _process(_d: float) -> void: pass
	func _physics_process(_d: float) -> void: pass
var player: Player
class SahteHud extends Node:
	var _fade := ColorRect.new()
	var kisiler: Array = []
	func _audit_chars() -> Array: return kisiler
func _kutu(b: Vector3, p: Vector3) -> void:
	var m := MeshInstance3D.new(); var k := BoxMesh.new(); k.size = b; m.mesh = k; m.position = p; add_child(m)
func _ready() -> void:
	player = Oyuncu.new(); add_child(player); player.position = Vector3(0, 0, 3)
	var c := Camera3D.new(); c.position = Vector3(0, 1.6, 3); add_child(c); c.current = true
	_kutu(Vector3(40, 0.2, 40), Vector3(0, -0.1, 0))
	_kutu(Vector3(3, 3, 1.0), Vector3(-6, 1.5, -1.9))          # sur: yüzü z -1,4
	_kutu(Vector3(1.4, 0.06, 1.9), Vector3(4, 0.42, -0.8))      # üstünde yorgan gibi örtü
	var h := SahteHud.new(); add_child(h); h._fade.color.a = 0.0
	var ad := ["duvarda", "duz", "ortulu", "havada"]
	for i in 4:
		var s := Soldier.new(Color("b3262d"), "stand", "azap")
		s.set_meta("spk", ad[i]); s.position = Vector3([-6.0, -2.0, 4.0, 8.0][i], [0.12, 0.12, 0.12, 0.9][i], 0)
		s.rotation = Vector3(-PI * 0.5, 0, 0); add_child(s); h.kisiler.append(s)
	var d: Node = load("res://tests/_denetim17/denetim17.gd").new(); d.set("hud", h); add_child(d)
	await get_tree().create_timer(6.0).timeout
	print("YATAN DENEME BITTI"); get_tree().quit()
