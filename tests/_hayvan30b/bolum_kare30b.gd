extends "res://tests/_hayvan30/bolum_kare.gd"
## G30b bölüm kareleri: G30'un aracı (bolum_kare) + her yakın hayvan karesinde gövde dokusu ölçüsü (DOKU satırı; aynı
## karede at varsa DOKUORAN) ve isteğe bağlı sınıf süzgeci. Önce|sonra aynı araçla (önce: taban ağacında HAYVAN_TUM=1).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##     res://tests/_hayvan30b/bolum_kare30b.tscn -- bolum=35o shots=KLASÖR bas=20 [sinif=Ox] [en_cok=3] [onek=sonra_] [uzak=1]
##     [tur=okuz] (yalnız bu türün modelli hayvanları)

const OLCU := preload("res://tests/_hayvan30b/olcu.gd")
var tur_suz := ""


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2 and kv[0] == "tur":
			tur_suz = kv[1]
	super._ready()


func _hayvanlar() -> Array:
	var out: Array = super._hayvanlar()
	if tur_suz == "":
		return out
	var s: Array = []
	for n: Node3D in out:
		var hm := _hm(n)
		if hm and hm.tur in tur_suz.split(","):
			s.append(n)
	return s


func _hm(n: Node) -> HayvanModel:
	if n is HayvanModel:
		return n
	if n.get_parent() is HayvanModel:
		return n.get_parent()
	for c in n.find_children("*", "HayvanModel", true, false):
		return c
	return null


func _kaydet(ad: String) -> void:
	await super._kaydet(ad)
	# gövde dokusu: karede görünen modelli hayvanlar (kameraya en yakın 3)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var im := get_viewport().get_texture().get_image()
	var hl: Array = []
	for n in get_tree().root.find_children("*", "HayvanModel", true, false):
		var hm := n as HayvanModel
		if not hm.is_visible_in_tree() or cam.is_position_behind(hm.global_position):
			continue
		hl.append(hm)
	hl.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(cam.global_position) < b.global_position.distance_to(cam.global_position))
	var at_s := -1.0
	for hm: HayvanModel in hl.slice(0, 4):
		if hm.tur.begins_with("at") and at_s < 0.0:
			var r0 := OLCU.govde_rect(cam, hm)
			if r0.size.x > 12 and r0.size.y > 8:
				at_s = float(OLCU.doku(im, r0)[0])
	for hm: HayvanModel in hl.slice(0, 4):
		var r := OLCU.govde_rect(cam, hm)
		if r.size.x < 12 or r.size.y < 8:
			continue
		var d: Array = OLCU.doku(im, r)
		print("DOKU kare=%s tur=%s renk=%s sapma=%.4f doygunluk=%.3f parlaklik=%.3f uzak=%.1f" % [ad, hm.tur,
			(hm.renk as Color).to_html(false) if hm.renk is Color else "-", d[0], d[1], d[2], hm.global_position.distance_to(cam.global_position)])
		if at_s > 0.0 and not hm.tur.begins_with("at"):
			print("DOKUORAN kare=%s tur=%s at=%.4f oran=%.2f" % [ad, hm.tur, at_s, float(d[0]) / at_s])
