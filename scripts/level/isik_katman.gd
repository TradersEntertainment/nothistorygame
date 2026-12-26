extends RefCounted
## Katmanlı ışık (Light3D.light_cull_mask): kişi, eşya ya da el o ışığın katmanına girer, çıkar.
## Kurulum: load("res://scripts/level/isik_katman.gd").ver(kok, katman)      çıkarmak için: ver(kok, katman, false)
## Ayar yok. Motor, sahnede duran ağın katmanı değişince ışıklarını yeniden eşlemiyor (kişi ışık altında simsiyah kalıyordu);
## burada görünürlüğü bir an kapatılıp açılır, eşleme yenilenir, düğümler bunu görmez.


static func ver(kok: Node, katman: int, on := true) -> void:
	if kok is GeometryInstance3D:
		_bir(kok, katman, on)
	for n in kok.find_children("*", "GeometryInstance3D", true, false):
		_bir(n, katman, on)


static func _bir(g: GeometryInstance3D, katman: int, on: bool) -> void:
	var yeni := g.layers | katman if on else g.layers & ~katman
	if yeni == g.layers:
		return
	g.layers = yeni
	if g.is_inside_tree() and g.is_visible_in_tree():
		RenderingServer.instance_set_visible(g.get_instance(), false)
		RenderingServer.instance_set_visible(g.get_instance(), true)
