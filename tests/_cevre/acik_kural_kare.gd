extends RefCounted
## Yer kuralının görünen yanı için kapak karesi düzeni (kapak.sh --kod): ordugâh yolunda saman yüklü kağnı, tahta sıra, nöbetçi çadırı,
## "Dur!" diyen yeniçeri, Bizans ve Ceneviz nöbetçisi, şüphe gözünün beş hâli. Noktalar --kok=KuralKok ile bu düğümün yerelinde.
const YK := preload("res://scripts/acikdunya/yer_kurali.gd")
const Goz := preload("res://scripts/acikdunya/kusku_gozu.gd")


static func kur(ch: Node, pl: Player, m := Vector3(0, 0, -36)) -> void:
	var k := Node3D.new()
	k.name = "KuralKok"
	ch.add_child(k)
	k.global_position = Vector3(m.x, _y(pl, m), m.z)
	var yk: Node = YK.kur(ch, pl, ch.get("hud"), {"bolgeler": [], "cerceve": Transform3D.IDENTITY, "sessiz": true})
	yk.saman_arabasi(_p(pl, m + Vector3(2.5, 0, 0)), 0.0)
	yk.bank(_p(pl, m + Vector3(-3.4, 0, 0)), 90.0)
	yk.nobetci_cadiri("O", _p(pl, m + Vector3(-1.0, 0, -14.0)), 0.0)
	# Göz hizası (0, 1,62, 7)'deki Tolga'ya "Dur!"
	for s: Array in [["O", Vector3(0.15, 0, 4.4), 0.0], ["O", Vector3(-1.5, 0, 1.6), 8.0], ["B", Vector3(-3.0, 0, 5.6), 40.0], ["G", Vector3(2.6, 0, 5.4), -30.0]]:
		var n: Dictionary = yk._nobetci_yap(s[0])
		var g: Person = n["n"]
		n["gorev"] = "poz"
		g.visible = true
		g.global_position = _p(pl, m + (s[1] as Vector3))
		g.rotation_degrees.y = s[2]
		g.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 5:      # göz: bakış, dur, eşlik, kovalama, saklanırken
		var sv := SubViewport.new()
		sv.size = Vector2i(288, 176)
		sv.transparent_bg = true
		sv.canvas_transform = Transform2D(0.0, Vector2(4, 4), 0.0, Vector2.ZERO)
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		k.add_child(sv)
		var g := Goz.new()
		sv.add_child(g)
		g.goster([0.25, 0.5, 0.6, 0.95, 0.3][i], [1, 2, 3, 4, 1][i], i == 4)
		g.set_deferred("position", Vector2.ZERO)
		var sp := Sprite3D.new()
		sp.texture = sv.get_texture()
		sp.pixel_size = 0.0022
		sp.position = Vector3(6.0 + i * 0.7, 2.2, 7.0)
		sp.no_depth_test = true
		k.add_child(sp)


static func _y(pl: Player, p: Vector3) -> float:
	var y := Unclip.floor_y(pl, Vector3(p.x, 6.0, p.z), 6.0, 20.0)
	return CampDay.height(p.x, p.z) if is_nan(y) else y


static func _p(pl: Player, p: Vector3) -> Vector3:
	return Vector3(p.x, _y(pl, p), p.z)
