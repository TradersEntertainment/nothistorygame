extends Node3D
## G30d (DÜZELTME 16): yatan öküz kuyruğunun bükülme araması (başsız; CPU derilemesi). YAT_DENE ile kuyruk, kuyruk_yan,
## kuyruk_egri, kuyruk_yan2 ızgarası; her deneme KUYRUKDENE satırı (püskül cm, zemin altı, açı).
##   godot --headless --path . res://tests/_hayvan30d/kuyruk_dene.tscn

const O30D := preload("res://tests/_hayvan30d/olcu30d.gd")


func _ready() -> void:
	var hm := HayvanModel.yeni("okuz", 1.48, {})
	add_child(hm)
	await get_tree().process_frame
	var sk := hm.skel
	var kz: Array = hm.O.get("kuyruk", [])
	if kz.is_empty():
		kz = hm.O.get("kuyruk_adsiz", [])
	print("KUYRUKKEMIK %s" % [kz.map(func(b: int) -> String: return sk.get_bone_name(b))])
	var en := INF
	var en_s := ""
	for k0: float in [0.4, 0.72, 1.0]:
		for eg: float in [-2.0, -1.5, -1.0, -0.5, 0.5, 1.0, 1.5, 2.0]:
			var s := "kuyruk:%.2f;kuyruk_egri:%.2f" % [k0, eg]
			OS.set_environment("YAT_DENE", s)
			hm.poz_hemen("yat")
			var k: Dictionary = O30D.kuyruk(hm, 0.0)
			print("KUYRUKDENE %s puskul_cm=%.1f alti=%d aci=%.1f" % [s, k["puskul_cm"], k["alti"], k["aci"]])
			var c := absf(float(k["puskul_cm"]) - 1.5) + 10.0 * int(k["alti"]) + maxf(35.0 - float(k["aci"]), 0.0)
			if c < en:
				en = c
				en_s = s
	print("KUYRUKEN %s" % en_s)
	get_tree().quit()
