extends Node3D
## Mızrak karesi (Blades.mizrak): mızraklı asker tam boy (uç dahil) ve ucun yakın planı.
## Kullanım: godot --path . res://tests/_karakter/mizrak_kare.tscn -- kareler=<dizin> --gderi=1
## Satır: MIZRAKKARE <dosya>

var _kam: Camera3D


func _arg(k: String, v: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.trim_prefix(k + "=")
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/mizrak_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	var s := Soldier.new(Color("6a4030"), "stand", "helm")
	s.set_meta("gderi_tip", "biz_mizrakci")
	add_child(s)
	s.call("equip", "spear")
	var p := Person.new({"coat": Color("8a2b22"), "hat": "turban"})
	p.position = Vector3(1.6, 0, 0.4)
	add_child(p)
	p.call("equip", "spear")
	for i in 60:
		await get_tree().process_frame
	var sp := s.find_child("Spear", true, false) as Node3D
	var uc := sp.to_global(Vector3(0, 2.4, 0)) if sp else Vector3(0, 2.6, 0)
	for k: Array in [["boy", Vector3(0.8, 1.45, 6.2), Vector3(0.8, 1.35, 0)], ["uc", uc + Vector3(0.25, 0.05, 0.9), uc],
			["el", Vector3(0.5, 1.1, 1.3), Vector3(0.25, 1.0, 0)]]:
		_kam.global_position = k[1]
		_kam.look_at(k[2], Vector3.UP)
		for i in 8:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var f := "%s/mizrak_%s.png" % [dir, k[0]]
		img.save_png(f)
		print("MIZRAKKARE ", f)
	get_tree().quit()
