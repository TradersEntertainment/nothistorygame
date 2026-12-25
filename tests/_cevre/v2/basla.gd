extends RefCounted
## P7 denemelerini pencereli kuyrukta koşar (bassiz.sh'nin 240 sn'si dolu makinede v2'ye yetmiyor):
## ET=v2prof SURE=600 bash C:/oyun/arac/kapak.sh 1 --bekle=1 --kodbekle=900 --kod="load('res://tests/_cevre/v2/basla.gd').kos(ch,'v2_profil')" --is=ordu
static func kos(ch: Node, ad: String) -> void:
	var r := ch.get_tree().root
	for n in r.get_children():
		if n is CanvasLayer:
			n.visible = false
	ch.queue_free()
	var d: Node = (load("res://tests/_cevre/%s.gd" % ad) as GDScript).new()
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	r.add_child.call_deferred(d)
