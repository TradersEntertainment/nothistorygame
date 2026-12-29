extends Node
## SAP TUT SINAMASI: oyuncunun önüne bir kadro kişisi ile bir asker koyar, durt/sallan/dik sırasını kare kare çeker ve
## sapın yataydan açısını yazar (dik ~80°, öne yatmış < 25°).
##   ET=sap_37o bash C:/oyun/arac/kapak.sh 37o --adet=0 --bekle=2 --kodbekle=9999 '--kod=load("res://tests/_cevre/sap_dene.gd").new().basla(ch, pl)'
const SapTut := preload("res://scripts/npc/sap_tut.gd")
var _k: Array[Node3D] = []
var _no := 0

func basla(ch: Node, pl: Node3D) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch.get_tree().root.add_child(self)
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/sap2")
	var kam := get_viewport().get_camera_3d()
	var ileri := -kam.global_basis.z.slide(Vector3.UP).normalized()
	var yan := ileri.cross(Vector3.UP)
	for i in 3:
		var n: Node3D
		if i == 0:
			n = Soldier.new()
		else:
			n = Person.new({"coat": Color("6a3a2a"), "hat": "helmet"}) if i == 1 else Soldier.new(Color("3a4a5a"), "stand", "helmet")
		ch.add_child(n)
		n.equip("spear") if n.has_method("equip") else null
		n.global_position = pl.global_position + ileri * 3.4 + yan * (float(i) - 1.0) * 1.5
		n.set_meta("no_unclip", true)
		n.call("face_toward", n.global_position + yan * 3.0 - ileri * 1.5)      # yandan görünür: sap ekranı çaprazlar
		_k.append(n)
	for j in 12:
		await get_tree().create_timer(0.25).timeout
		for i in 3:      # oyuncu sahnede yürütülürse önünde kalsınlar
			_k[i].global_position = pl.global_position + ileri * 3.4 + yan * (float(i) - 1.0) * 1.5
	print("SAP yer ", _k.map(func(n): return kam.is_position_in_frustum(n.global_position + Vector3.UP)))
	print("SAP giyili ", _k.map(func(n): return SapTut.MizrakHamle.olur(n, n.find_child("Spear", true, false))))
	await _cek("dik")
	for n in _k:
		print("SAP durt ", SapTut.durt(n, 0.42))
	for i in 4:
		await get_tree().create_timer(0.2).timeout
		await _cek("durt%d" % i)
	await get_tree().create_timer(0.6).timeout
	await _cek("nobet")
	for n in _k:
		SapTut.git(n, "dik")
	for i in 14:
		await get_tree().create_timer(0.06).timeout
		await _cek("in%02d" % i)
	await get_tree().create_timer(1.0).timeout
	await _cek("indi")
	print("SAP parca kaldi ", _k.map(func(n): return n.get_node_or_null("SapTut") != null), " is ", _k.map(func(n): return n.rig.activity))
	get_tree().quit()

func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/sap2/%02d_%s.jpg" % [_no, ad], 0.9)
	_no += 1
	print("SAP %s aci %s" % [ad, _k.map(func(n): return int(rad_to_deg(asin(clampf((n.find_child("Spear", true, false) as Node3D).global_basis.y.normalized().y, -1.0, 1.0)))))])
