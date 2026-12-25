extends Node
## hikaye_bayrak mantık denemesi: Eşyaların Akıbeti (kim döndü), 20o eski şerit, küpün çözülen yüzü
var hata := 0


func _bak(ok: bool, ad: String) -> void:
	if not ok:
		hata += 1
	print("HBM %s %s" % ["iyi" if ok else "KALDI", ad])


func _ready() -> void:
	GameState.bag.assign(["phone", "tape", "chickpeas", "cube", "cologne", "lighter", "thermos", "powerbank", "selfie", "book"])
	GameState.pocket_add("spare_fez", "fez_halic_2")
	GameState.pocket_add("guest_pass", "permit_6b")
	GameState.pocket_use("guest_pass", "pass_25")
	GameState.spend("cologne", "lutfi_cologne_6a")
	GameState.spend("tape", "cannon_10b")
	for d: Array in [[true, true], [true, false], [false, true], [false, false]]:
		var kalan: Array = []
		for id: String in ItemFates.items():
			var iz := ItemFates.trace(id, d[0], d[1])
			if iz != "":
				kalan.append(id)
				if not d[0]:
					_bak(not "Tolga'n" in iz and not "Hikmet" in iz and not "garaj" in iz and not "servis" in iz.to_lower(), "tolga yok: %s: %s" % [id, iz])
				elif not d[1]:
					_bak(not "Hikmet" in iz and not "garaj" in iz, "hikmet yok: %s: %s" % [id, iz])
		print("HBM tolga=%s hikmet=%s izli=%s satir=%d" % [d[0], d[1], kalan, ItemFates.rows(d[0], d[1]).size()])
		_bak(d != [true, true] or kalan.size() == ItemFates.items().size(), "ikisi döndüyse her eşyanın izi var")
	var c: Node = (load("res://scripts/chapter20o.gd") as GDScript).new()
	for d: Array in [[false, false, false], [true, false, true], [true, true, false], [false, true, false]]:
		GameState.flags["cannon_taped"] = d[0]
		GameState.flags["big_bang"] = d[1]
		_bak(c._eski_serit() == d[2], "eski şerit bant=%s patlama=%s" % [d[0], d[1]])
	c.free()
	for by: bool in [false, true]:
		GameState.flags["cube_one_face"] = by
		var k := Items.build("cube")
		var on := {}
		var sari := 0
		for m: Node in k.get_children():
			var mi := m as MeshInstance3D
			if mi and mi.mesh is not BoxMesh:
				var r: Color = (mi.material_override as StandardMaterial3D).albedo_color
				sari += int(r.is_equal_approx(Color("f2c230")))
				if mi.position.z > 0.09:
					on[r.to_html()] = true
		_bak((on.size() == 1 and sari == 9) if by else on.size() > 1, "küp bir_yuz=%s ön renk=%d sarı=%d" % [by, on.size(), sari])
		k.free()
	print("HBM BITTI hata=", hata)
	get_tree().quit()
