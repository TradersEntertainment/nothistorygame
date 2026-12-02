extends Node3D
## G30 geçici yoklama: ayak kemiklerinin kök uzayında yürüme döngüsü yörüngesi (y, z)
func _ready() -> void:
	for ad in ["okuz", "at_sipahi"]:
		var m := (load("res://assets/models/g/hayvan/%s.glb" % ad) as PackedScene).instantiate() as Node3D
		var ap := m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var an := ap.get_animation(ap.get_animation_list()[0])
		var izl := HayvanModel.iz_listesi(sk, an)
		var kx := HayvanModel.zincir_xf(sk, m)
		var O := HayvanModel.olcum(ad)
		for b: int in O["ayak"]:
			var s := "%s %s:" % [ad, sk.get_bone_name(b)]
			for f in 27:
				HayvanModel.anim_uygula(sk, an, izl, an.length * f / 26.0)
				var p := kx * HayvanModel.kemik_kuresel(sk, b).origin
				s += " %.2f/%.3f" % [p.z, p.y]
			print("YORUNGE ", s)
		m.free()
	get_tree().quit()
