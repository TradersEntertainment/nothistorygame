extends Node
## Haliç kuzey yolunun zemin ölçümü: dünya (x, z) noktalarında aşağı ışın. Çıktı: D:/oyun_gecici/halic/olc_<ad>.txt
var ch: Node3D
var bolge := "springs"
var ad := "17o"


func _ready() -> void:
	var f := FileAccess.open("D:/oyun_gecici/halic/olc_%s.txt" % ad, FileAccess.WRITE)
	var xf := World1453.region(bolge).affine_inverse()
	var sp := ch.get_world_3d().direct_space_state
	var ww := get_tree().get_first_node_in_group("world_walk")
	f.store_line("walk done=%s" % [ww.get("done") if ww else "yok"])
	for z in range(-1230, 60, 10):
		var s := "%d kiyi=%.0f |" % [z, World1453.horn_n_x(z)]
		for x in range(-1010, -750, 10):
			var p := xf * Vector3(x, 0, z)
			var h := Unclip.floor_hit(ch, Vector3(p.x, 0, p.z), 45.0, 12.0)
			s += " " + ("%.1f" % (float(h[0]) - xf.origin.y * 0.0) if not h.is_empty() else "--")
		f.store_line(s)
	f.close()
	print("OLC bitti ", ad, " ", sp != null)
	queue_free()
