extends Node3D
## Oturan/ayakta dizi: uzun giysililer (etek ağırlığı + astar) önce/sonra denetimi. Kareler /root/is/m17/dizi/.
var CIKTI := OS.get_environment("DIZI_CIKTI") if OS.get_environment("DIZI_CIKTI") != "" else "/root/is/m17/dizi/"
var KIM := [["SPK_GURANI", false], ["SPK_SEHZADE", true], ["SPK_HALIL", false], ["SPK_RADU", true], ["SPK_VLAD", true], ["SPK_SINAN", false]] \
	if OS.get_environment("DIZI_KIM") == "" else _kim(OS.get_environment("DIZI_KIM"))

static func _kim(s: String) -> Array:
	var a: Array = []
	for k in s.split(","):
		a.append([k, false])
	return a

func _ready() -> void:
	calistir.call_deferred()

func _cek(ad: String) -> void:
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(CIKTI + ad + ".png")

func calistir() -> void:
	await get_tree().process_frame
	GameState.autotest = true
	var kok := Node3D.new()
	add_child(kok)
	KumOva.kur(kok)
	var kisiler: Array = []
	for i in KIM.size():
		var p := Person.new({"child": KIM[i][1], "hat": "turban", "beard": not KIM[i][1]})
		p.set_meta("spk", KIM[i][0])
		kok.add_child(p)
		p.position = Vector3((i - 2.5) * 1.1, 0, 0)
		kisiler.append(p)
	var kam := Camera3D.new()
	kam.fov = 50.0
	kok.add_child(kam)
	for i in 60:
		await get_tree().process_frame
	kam.look_at_from_position(Vector3(0, 1.1, 5.2), Vector3(0, 0.8, 0), Vector3.UP)
	await _cek("ayakta_on")
	kam.look_at_from_position(Vector3(0, 1.1, -5.2), Vector3(0, 0.8, 0), Vector3.UP)
	await _cek("ayakta_arka")
	if OS.get_environment("DIZI_YURU") != "":
		for p in kisiler:
			Walker.go(p, p.position + Vector3(0, 0, 6.0), 1.3)
		for i in 40:
			await get_tree().process_frame
		var o: Vector3 = (kisiler[0] as Node3D).global_position
		kam.look_at_from_position(o + Vector3(0.3, 1.1, 3.0), o + Vector3(0, 0.8, 0), Vector3.UP)
		await _cek("yuru_on")
		o = (kisiler[0] as Node3D).global_position
		kam.look_at_from_position(o + Vector3(-3.0, 1.0, 0.3), o + Vector3(0, 0.8, 0), Vector3.UP)
		await _cek("yuru_yan")
		get_tree().quit()
		return
	for p in kisiler:
		p.set_activity(OS.get_environment("DIZI_ETK") if OS.get_environment("DIZI_ETK") != "" else "sit_ground")
	for i in 90:
		await get_tree().process_frame
	kam.look_at_from_position(Vector3(0, 1.3, 4.6), Vector3(0, 0.3, 0), Vector3.UP)
	await _cek("oturan_on")
	kam.look_at_from_position(Vector3(0, 1.3, -4.6), Vector3(0, 0.3, 0), Vector3.UP)
	await _cek("oturan_arka")
	for p in kisiler:
		print("DIZI %s ad=%s" % [p.get_meta("spk"), str(p.get_node("GDeri").ad) if p.get_node_or_null("GDeri") else "-"])
	get_tree().quit()
