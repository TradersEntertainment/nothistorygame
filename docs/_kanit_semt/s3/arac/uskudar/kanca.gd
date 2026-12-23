extends Node3D
## Kanca sınaması (başsız): v2 oyundaki yoldan kurulur, kurucuları IstSehir'in SEMT kancası çağırır.
##   godot --headless --path . res://docs/_kanit_semt/s3/arac/uskudar/kanca.tscn -- --semt=uskudar,kiz_kulesi_damalis [--semt-arsa=1]


func _ready() -> void:
	IstSehir.on_pisirme = false
	var o := IstGeo.w2(2900.0, 1900.0)
	var d := IstDunya.build(self, false, Vector3(o.x, 10, o.y))
	await get_tree().process_frame
	for ad: String in ["ozel_uskudar", "ozel_kiz_kulesi", "ozel_uskudar_kati"]:
		var n := d.find_child(ad, true, false) as Node3D
		if n == null:
			print("KANCA %s YOK" % ad)
			continue
		var kutu := n.find_children("*", "CollisionShape3D", true, false).size()
		print("KANCA %s yol=%s cizim_dugumu=%d kutu=%d esas=%s" % [ad, d.get_path_to(n), n.find_children("*", "GeometryInstance3D", true, false).size(), kutu, n.global_transform.is_equal_approx(d.global_transform)])
	var k := d.find_child("KizKulesi", true, false)
	var acik := 0
	var hep := 0
	for g: Node in k.find_children("*", "VisualInstance3D", true, false):
		hep += 1
		acik += 1 if (g as VisualInstance3D).layers != 0 else 0
	print("KANCA eski KizKulesi cizim=%d hala_acik=%d" % [hep, acik])
	var m: Mesh = load("res://scripts/world/ist/semt/semt_kit.gd").ag("uskudar_mescit", 1)
	var y := []
	for i in m.get_surface_count():
		y.append(m.surface_get_name(i))
	print("KANCA mescit yuzeyleri %s" % [y])
	print("KANCA form12 h=%.8f" % IstGeo.h(o.x, o.y))
	get_tree().quit()
