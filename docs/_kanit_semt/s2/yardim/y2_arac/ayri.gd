extends Node
func _ready() -> void:
	OS.set_environment("SEMT", "hepsi")
	var K := "res://scripts/world/ist/semt/"
	for f: String in ["ozel_galata","ozel_galata_suru","ozel_galata_carsi","ozel_galata_kule","ozel_galata_pera","ozel_neorion","ozel_prosphorion"]:
		var yol: String = OS.get_cmdline_user_args()[0].path_join(f)
		DirAccess.make_dir_recursive_absolute(yol)
		OS.set_environment("S2_DOK", yol)
		var n := Node3D.new()
		add_child(n)
		(load(K + f + ".gd") as GDScript).call("kur", n, "")
		for c in n.find_children("*", "StaticBody3D", true, false):
			if "_sira" in str(c.get_meta("semt_carp", "")) or "duvar271" in str(c.get_meta("semt_carp", "")) or "duvar189" in str(c.get_meta("semt_carp", "")) or "duvar336" in str(c.get_meta("semt_carp", "")):
				print("Carp_ ", f, " ", c.get_meta("semt_carp"), " ", c.position.snapped(Vector3.ONE * 0.1))
	get_tree().quit()
