extends Node
## G27 Faz 0 (boy ve en): her kadro modelinin dinlenme pozundaki ölçüleri (model birimi). Satır:
## OLCEKOLC ad=.. bas=<Head kemiği y> boyun=.. tepe=<Head'e ağırlıklı köşelerin en üstü> tepe_kafa=<şapkasız kestirim>
##   ust=<bütün ağın en üstü> omuz=<omuz genişliği> govde_z=<göğüs kalınlığı> kalca=<Hip y>
## godot --headless --path . res://tests/_karakter/olcek_olc.tscn [-- adlar=a,b]
const GDeriS := preload("res://scripts/npc/g_deri.gd")


func _ready() -> void:
	var adlar: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("adlar="):
			adlar = Array(a.substr(6).split(","))
	if adlar.is_empty():
		for f in DirAccess.get_files_at("res://assets/models/g/kadro"):
			if f.ends_with(".glb"):
				adlar.append(f.get_basename())
	adlar.sort()
	for ad in adlar:
		var ps := load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene
		if ps == null:
			continue
		var root := ps.instantiate() as Node3D
		add_child(root)
		var sk := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var o: Dictionary = GDeriS.model_olcu(sk, ad)
		print("OLCEKOLC ad=%s bas=%.3f boyun=%.3f tepe=%.3f tepe_kafa=%.3f ust=%.3f omuz=%.3f govde_x=%.3f govde_z=%.3f kalca=%.3f" % [ad,
			o["bas"], o["boyun"], o["tepe"], o["tepe_kafa"], o["ust"], o["omuz"], o["govde_x"], o["govde_z"], o["kalca"]])
		root.queue_free()
	get_tree().quit()
