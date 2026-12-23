extends Node
## Setin iç zemin levhasının v2 yüksekliği (sur_kesim.py SET bununla aynı olmalı)
func _ready() -> void:
	var s := SurSetSahne.new()
	s.sur = SurSet.yeni("mesoteikhion")
	add_child(s)
	var x: Transform3D = s.sur.a.xf * Transform3D(Basis.IDENTITY, -s.sur.ofs)
	for n: Node in s.find_children("Toprak_Zemin*", "", true, false):
		var g := (n as Node3D).global_transform
		var sh := (n.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).shape as BoxShape3D
		for z: float in [-0.5, 0.5]:
			var p: Vector3 = s.global_transform.affine_inverse() * g * Vector3(sh.size.x * 0.5, sh.size.y * 0.5, sh.size.z * z)
			print("OLC ", n.name, " set=", p, " v2=", x * p, " O=", s.sur.a.xf.origin)
	get_tree().quit(0)
