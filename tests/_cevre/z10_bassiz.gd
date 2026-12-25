extends Node
## 10z turu görüntüsüz (z10_sur + z10_tur): --sen=yangin|ziyafet
func _ready() -> void:
	var s := "yangin"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sen="):
			s = a.trim_prefix("--sen=")
	var g := load("res://tests/_cevre/z10_sur.gd") as GDScript
	g.yaz("Z10 basladi " + s)
	var bos := Node.new()
	add_child(bos)
	g.tur(bos, s)
