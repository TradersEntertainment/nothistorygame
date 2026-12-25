extends Node
func _ready() -> void:
	var g := GDScript.new()
	var s := FileAccess.get_file_as_string("D:/oyun_gecici/b3/sinav.gd")
	var a := s.find("func resim(")
	var b := s.find("\n\n\n", a)
	s = s.substr(0, a) + "func resim(_ad: String) -> void:\n\tawait get_tree().process_frame" + s.substr(b)
	g.source_code = s
	print("B3 yukle ", g.reload())
	var n = g.new()
	n.ch = Node.new()
	add_child.call_deferred(n.ch)
	n.hangi = "HH"
	get_tree().root.add_child.call_deferred(n)
