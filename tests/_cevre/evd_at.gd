extends RefCounted
## Geçici (şehir/doğa şeridi): açılmış kapak koşusunu dört bölümlük tura çevirir (evd_tur.gd)
static func kur(ch: Node) -> void:
	var kok := ch.get_tree().root
	for n in kok.get_children():
		var s := n.get_script() as Script
		if s and s.resource_path.ends_with("kapak_aday.gd"):
			n.queue_free()
	var t := Node.new()
	t.set_script(load("res://tests/_cevre/evd_tur.gd"))
	t.set("ch0", ch)
	kok.add_child.call_deferred(t)
