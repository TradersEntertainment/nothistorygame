extends Node3D
## BilektenCek ölçümü (görünmeden): el ele uzaklık, yüzün ekrandaki yeri, gövdenin taşa gömülmesi. bash C:/oyun/arac/bassiz.sh res://tests/_cevre/bilekten_dene.tscn
const CEK := preload("res://scripts/npc/bilekten_cek.gd")
var pl: Player
var k: Person
var g: Node
const UST := 1.2


func _ready() -> void:
	Props.solid(self, Vector3(20, 1.2, 10), Vector3(0, 0.6, 5.0), Color.WHITE)
	pl = Player.new()
	pl.hand_style = "tolga"
	add_child(pl)
	pl.camera.current = true
	pl.global_position = Vector3(-0.2, UST + 0.05, 0.6)
	pl.rotation.y = 0.0
	pl.frozen = true
	k = Person.new({"coat": Color("7a4a3a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true})
	k.set_meta("spk", "SPK_SAILOR")
	k.set_meta("climber", true)
	add_child(k)
	k.global_position = Vector3(0, -1.0, -1.2)
	k.set_activity("swim")
	for i in 400:
		await get_tree().process_frame
		g = k.get_node_or_null("GDeri")
		if g and g.get("skel"):
			break
	await get_tree().create_timer(0.6).timeout
	print("BC model=", g, " kemikler=", _ad() if g and g.get("skel") else "")
	var c = CEK.kur(pl, k, Transform3D(Basis(), Vector3(0, UST, 0)))
	var t := 0.0
	var oran := 0.0
	var yaz := 0.0
	while t < 5.6:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var tut := t > 1.0 and not (t > 3.2 and t < 4.0)
		if tut:
			oran = minf(1.0, oran + dt / 3.0)
		c.sur(dt, tut, oran, clampf(1.0 - absf(t - 3.7) / 0.3, 0.0, 1.0))
		yaz -= dt
		if yaz <= 0.0:
			yaz = 0.4
			_olc("sur t=%.1f tut=%s oran=%.2f" % [t, tut, oran])
	c.cikar(true)
	t = 0.0
	while t < 3.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		yaz -= get_process_delta_time()
		if yaz <= 0.0:
			yaz = 0.25
			_olc("cik u=%.2f" % (t / 2.8))
	OS.kill(OS.get_process_id())


func _ad() -> String:
	var l: Array = []
	for i in g.skel.get_bone_count():
		l.append(g.skel.get_bone_name(i))
	return " ".join(l)


func _kemik(ad: String) -> Vector3:
	var i: int = g.skel.find_bone(ad)
	return (g.skel.global_transform * g.skel.get_bone_global_pose(i)).origin if i >= 0 else Vector3.INF


func _ekran(p: Vector3) -> String:
	var y := pl.camera.to_local(p)
	if y.z > -0.05:
		return "arkada"
	var f := tan(deg_to_rad(pl.camera.fov * 0.5))
	return "%.2f,%.2f" % [0.5 + y.x / -y.z / f * 0.5 * 9.0 / 16.0, 0.5 - y.y / -y.z / f * 0.5]


func _y(p: Vector3) -> String:
	return "(%.2f %.2f %.2f)" % [p.x, p.y - UST, p.z]


func _olc(ad: String) -> void:
	var fh := pl.free_hand
	var yum := fh.global_transform * Player.YUMRUK
	var a: Array = g.avuc("r")
	var bil: Vector3 = g.el_konumu("r")
	var bas := _kemik("Head")
	print("BC %s goz=%s egim=%.0f | avuc-bilek=%.3f yumruk-bilek=%.3f el_gor=%s | bas ekr=%s yer=%s avuc ekr=%s yum ekr=%s | kalca=%s ayak=%s solel=%s" % [ad, _y(pl.camera.global_position), rad_to_deg(pl.camera.rotation.x),
		(a[0] as Vector3).lerp(a[1], 0.5).distance_to(fh.global_position), bil.distance_to(yum), fh.visible, _ekran(bas), _y(bas), _ekran((a[0] as Vector3).lerp(a[1], 0.5)), _ekran(yum),
		_y(_kemik("Hip")), _y(_kemik("R_Foot")), _y(g.el_konumu("l"))])
