extends "res://tests/_cevre/kapak_aday.gd"
## Geçici (şehir/doğa şeridi): tek açılışta 17o, 33o, 10h, 31o kareleri
var ch0: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_o = "C:/oyun/kare/kapak"
	await get_tree().process_frame
	await _bolum("17o", ch0, "", "evd_bati,-140,14,-35,-190,0,-70,75;evd_kuzey,-40,34,-150,-60,8,-205,75;evd_dogu,95,24,-50,145,2,-85,75")
	var ch := await _ac("33o", 8.0)
	await _bolum("33o", ch, "", "evd_ucd,240,2.7,-6,330,3,-30,70;evd_dagk,-14,35.5,-122,-4,29,-92,65;evd_arka,110,36,-128,20,30,-90,70;evd_kale,0,3,70,0,18,-60,70;evd_tepe2,0,16.4,-38,0,24,-92,75", true)
	ch = await _ac("10h", 10.0)
	await _bolum("10h", ch, "SarayKok", "evd_kemer,-1.5,1.7,6.5,-8,3.2,6.5,70;evd_kilise,-9,6.5,14,-17,2.5,6,65;evd_kilise2,-26,3,14,-17,3,6,65;evd_hucre,-12.5,1.8,-26,-18,1.4,-26,75;evd_mah,-24,16,4,-48,0,-20,70;evd_mah2,-20,18,14,-10,0,-10,75;evd_sokak,0,1.7,8,-3,2.6,-12,75")
	ch = await _ac("31o", 10.0)
	_eyup(ch)
	await get_tree().create_timer(100.0).timeout
	await _bolum("31o", ch, "", "evd_dogu,196,15,-60,250,9,-110,72;evd_arka,110,33,-190,130,16,-260,72;evd_bati,-190,16,-150,-240,0,-110,72")
	get_tree().quit()


func _eyup(ch: Node) -> void:
	await ch._clear_stage()
	ch._eyup_phase()


func _ac(b: String, bekle: float) -> Node:
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	await get_tree().create_timer(bekle).timeout
	var son := Time.get_ticks_msec() + 240000
	while Time.get_ticks_msec() < son and not is_instance_valid(ch.get("player")):
		await get_tree().create_timer(1.0).timeout
	return ch


func _bolum(b: String, ch: Node, kok: String, nokta: String, at := false) -> void:
	_b = b
	_pl = ch.get("player")
	_c = Camera3D.new()
	_c.far = 3000.0
	if is_instance_valid(_pl) and _pl.camera:
		_c.cull_mask = _pl.camera.cull_mask
		_c.attributes = _pl.camera.attributes
	get_tree().root.add_child(_c)
	var kk := get_tree().root.find_child(kok, true, false) as Node3D if kok != "" else null
	if kok != "" and kk == null:
		print("EVD kok YOK ", kok)
	var kx := kk.global_transform if kk else Transform3D.IDENTITY
	for n: String in nokta.split(";", false):
		var p := n.split(",")
		await _cek(p[0], kx * Vector3(float(p[1]), float(p[2]), float(p[3])), kx * Vector3(float(p[4]), float(p[5]), float(p[6])), float(p[7]), ch)
	if at:
		await _at(ch)
	print("EVD %s bitti" % b)
	_c.queue_free()
	_pl = null
	ch.queue_free()
	for k in 4:
		await get_tree().process_frame


## Ordugâhın ilk at sırası: yandan ve önden
func _at(ch: Node) -> void:
	var hm := Scenery.horse_mesh()
	for m: MultiMeshInstance3D in ch.find_children("*", "MultiMeshInstance3D", true, false):
		if m.multimesh and m.multimesh.mesh == hm and m.multimesh.instance_count > 5:
			var o := (m.global_transform * m.multimesh.get_instance_transform(4)).origin
			print("EVD at n=%d yer=%s" % [m.multimesh.instance_count, o])
			await _cek("evd_at1", o + Vector3(6, 3.2, 6), o + Vector3(0, 0.8, 0), 70.0, ch)
			await _cek("evd_at2", o + Vector3(-7, 2.0, 1), o + Vector3(0, 1.0, 0), 70.0, ch)
			return
	print("EVD at sirasi yok")
