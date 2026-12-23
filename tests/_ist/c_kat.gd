extends Node3D
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
func _ready() -> void:
	for ad: String in ["esya_cali_a", "esya_cali_b", "esya_ot_b", "esya_ot_c", "esya_tas_a", "esya_dokuntu_a"]:
		var a := Kit.ag(ad, 0).surface_get_arrays(0)
		var cu: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var say := {}
		var st := cu.size() / (a[0] as PackedVector3Array).size()
		for i in range(0, cu.size(), st):
			var k := int(cu[i] + 0.5)
			var s := "%d/%d" % [k & 31, (k >> 5) & 127]
			say[s] = int(say.get(s, 0)) + 1
		var c := Color(0, 0, 0, 0)
		if a[Mesh.ARRAY_COLOR] != null:
			for q: Color in a[Mesh.ARRAY_COLOR]: c += q
			c /= float((a[0] as PackedVector3Array).size())
		print("KAT ", ad, " ", say, " renk=", c, " boy=", Kit.ag(ad, 0).get_aabb().size)
	get_tree().quit()
