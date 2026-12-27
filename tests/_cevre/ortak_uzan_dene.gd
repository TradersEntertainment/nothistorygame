extends Node3D
## Bölümsüz deneme: UzanipAl gerçek modelle (g_deri): el eşyaya varıyor mu, el ve dirsek yüz hizasına çıkıyor mu, sonda eşya
## yalnız hold_item çağrılan kişideki yerde mi (uzanmanın dönüşü kolu yana indirmesin). Görüntüsüz koşuda modelin eli eşyayı
## tutarken de yanda okunur (ikisinde aynı): tutuşa karede bakın.  bassiz.sh res://tests/_cevre/ortak_uzan_dene.tscn
const UzanipAl := preload("res://scripts/npc/uzanip_al.gd")
const KISILER := {"SPK_URBAN": 1.29}      # tutulan yerin yüksekliği (m)


func _ready() -> void:
	var z := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var kb := BoxShape3D.new()
	kb.size = Vector3(60, 1, 60)
	cs.shape = kb
	z.add_child(cs)
	z.position.y = -0.5
	add_child(z)
	var cam := Camera3D.new()
	cam.position = Vector3(1.5, 1.6, 2.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.2, 0))
	cam.make_current()
	var x := 0.0
	for ad: String in KISILER:
		await dene(ad, x, KISILER[ad])
		x += 3.0
		await dene(ad, x, KISILER[ad], false)
		x += 3.0
	print("UZ bitti")
	get_tree().quit()


func dene(ad: String, x: float, h: float, uzan := true) -> void:
	var p := Person.new(PortraitLooks.LOOKS[ad])
	p.set_meta("spk", ad)
	p.position = Vector3(x, 0, 0)
	add_child(p)
	await get_tree().create_timer(1.5).timeout
	var sk: Skeleton3D = null
	for s: Skeleton3D in p.find_children("*", "Skeleton3D", true, false):
		if s.find_bone("R_Hand") >= 0:
			sk = s
	print("UZ ", ad, " uzan=", uzan, " iskelet=", sk != null, " model=", p.get_meta("gderi_model", "-"))
	if sk == null:
		return
	yaz(ad + " once", sk, Vector3.INF)
	var e := Node3D.new()
	add_child(e)
	e.global_position = Vector3(x, h, 0.46)
	var hedef := e.global_position
	var b43: Node = load("res://scripts/chapter43o.gd").new()      # bölümün gerçek parçası
	var el: Node3D = b43._erimis_parca()
	b43.free()
	var olc := [true, INF]
	var izle := func() -> void:
		while olc[0]:
			await get_tree().process_frame
			olc[1] = minf(olc[1], kemik(sk, "L_Hand").distance_to(hedef))      # Rig.arm_r modelin L_Hand kemiğini sürer
	izle.call()
	if uzan:
		await UzanipAl.al(p, e, el)
	else:      # karşılaştırma: yalnız hold_item (kare d2_43g'de doğru)
		p.hold_item(el, false, false)
	yaz(ad + " tuttu", sk, hedef)
	olc[0] = false
	print("UZ ", ad, " el en yakin=%.3f" % olc[1])
	for i in 4:
		await get_tree().create_timer(0.5).timeout
		yaz(ad + " elde%d" % i, sk, el.global_position)


func kemik(sk: Skeleton3D, ad: String) -> Vector3:
	var i := sk.find_bone(ad)
	return (sk.global_transform * sk.get_bone_global_pose(i)).origin if i >= 0 else Vector3.INF


func yaz(ad: String, sk: Skeleton3D, esya: Vector3) -> void:
	var bas := kemik(sk, "Head")
	var s := "UZ %s bas_y=%.2f" % [ad, bas.y]
	for b: String in ["R_Hand", "R_Forearm", "L_Hand", "L_Forearm"]:
		var k := kemik(sk, b)
		s += " %s=(%.2f %.2f %.2f)" % [b, k.x - floorf(k.x / 3.0 + 0.5) * 3.0, k.y, k.z] if k != Vector3.INF else " %s=yok" % b
	print(s, " esya=(%.2f %.2f %.2f) esya_uzak=%.3f" % [esya.x - floorf(esya.x / 3.0 + 0.5) * 3.0, esya.y, esya.z, kemik(sk, "L_Hand").distance_to(esya)] if esya != Vector3.INF else "")
