extends Node
## G30b: öküz/koyun/deve iskeletinin bacak zincirleri (hizalı kök uzayında dinlenme pozu, model birimi) ve ölçüm özeti.
## godot --headless --path . res://tests/_hayvan30b/iskelet_probe.tscn -- okuz,koyun,deve

func _ready() -> void:
	var turler := "okuz,koyun,deve"
	for a in OS.get_cmdline_user_args():
		turler = a
	for tur in turler.split(","):
		var hm := HayvanModel.yeni(tur, 1.0, {})
		var O := hm.O
		print("== %s ad=%s cidago=%.3f taban=%.3f on_z=%.3f arka_z=%.3f boyun=%s kesit=%s on=%s arka=%s" % [tur, hm.ad, O["cidago"], O["taban"], O["on_z"], O["arka_z"],
			O.get("boyun"), O.get("boyun_kesit"), O["on"], O["arka"]])
		var sk := hm.skel
		sk.reset_bone_poses()
		var xf := hm.model.transform * HayvanModel.zincir_xf(sk, hm.model)
		for zn: String in O["bacak"]:
			var s := ""
			for b: int in O["bacak"][zn]:
				var p := xf * HayvanModel.kemik_kuresel(sk, b).origin
				s += " %s(%.2f,%.2f,%.2f)" % [sk.get_bone_name(b).trim_prefix("tripo__"), p.x, p.y, p.z]
			print("BACAK %s:%s" % [zn, s])
		for zn: String in ["bas", "sirt", "kuyruk"]:
			var s := ""
			for b: int in O[zn]:
				var p := xf * HayvanModel.kemik_kuresel(sk, b).origin
				s += " %s(%.2f,%.2f,%.2f)" % [sk.get_bone_name(b).trim_prefix("tripo__"), p.x, p.y, p.z]
			print("ZINCIR %s:%s" % [zn, s])
		var pr: PackedFloat32Array = O.get("boyun_prof", PackedFloat32Array())
		var ps := ""
		for i in pr.size():
			ps += " %.2f" % pr[i]
		print("BOYUNPROF z0=%.3f dz=%.4f hm_i=%s boyun_i=%s:%s" % [float(O.get("boyun_z0", 0)), float(O.get("boyun_dz", 0)), O.get("hm_i"), O.get("boyun_i"), ps])
		hm.free()
	get_tree().quit()
