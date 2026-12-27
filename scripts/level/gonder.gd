extends Node3D
## Gönderli bayrak: yere dikili ya da duvara yaslı durur; bezi rüzgârla oynar. Elinde bayrak taşıyan kişi onu bir yere bırakınca da bu konur.
## Kurmak: load("res://scripts/level/gonder.gd").kur(host, yer, {"renk": Color.WHITE, "egim": 10.0})      (yer: gönderin dibi, dünya)
## ayar: renk · boy (m, 2.45) · egim (derece; yaslı duruş, gönderin ucu "yasli" yönüne yatar) · yasli (Vector3, dünya; -X) ·
## bez (Vector2 en×boy, 0.8×0.56) · yon (Vector3: bezin uçtuğu yön, +Z) · sap (Color).

static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var g := (load("res://scripts/level/gonder.gd") as GDScript).new() as Node3D
	g.name = "Gonder"
	host.add_child(g)
	g.global_position = yer
	var boy := float(ayar.get("boy", 2.45))
	var bez: Vector2 = ayar.get("bez", Vector2(0.8, 0.56))
	var yasli: Vector3 = (ayar.get("yasli", Vector3.LEFT) as Vector3).normalized()
	var egim := deg_to_rad(float(ayar.get("egim", 0.0)))
	if absf(egim) > 0.001:
		g.global_basis = Basis(Vector3.UP.cross(yasli).normalized(), egim)
	Props.cyl(g, 0.019, boy, Vector3(0, boy * 0.5, 0), ayar.get("sap", Color("5a4028")), Vector3.ZERO, 9, 0.016)
	Props.ball(g, 0.036, Vector3(0, boy + 0.01, 0), Color("c9a24a"), Vector3(1, 1.15, 1), 10)
	load("res://scripts/world/ist/kumas.gd").bayrak(g, Vector3(0, boy - 0.07, 0), ayar.get("yon", Vector3(0, 0, 1)), bez.x, bez.y,
		ayar.get("renk", Color("f4f1ea")), [], 8, "Sancak", 0.0, false, true)
	Props.strip_outlines(g)
	return g
