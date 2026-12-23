extends Node
## İkinci göz (C): yarıda kesilen işler gerçek bölümde. --yarim=kucak|ip|kaldir (31o ev süresi biter), --yarim=dikis (39o süresi dikişte biter)
var _kip := ""
var _asama := 0
var _t := 0.0
var _n := 0

func _ready() -> void:
	if name == "T":
		var n: Node = get_script().new()
		n.name = "Sonda"
		get_tree().root.add_child.call_deferred(n)
		get_tree().change_scene_to_file.call_deferred(str(ProjectSettings.get_setting("application/run/main_scene")))
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--yarim="):
			_kip = a.trim_prefix("--yarim=")


func _process(d: float) -> void:
	var c := get_tree().current_scene
	if _kip == "" or c == null or not c.scene_file_path.get_file().begins_with("chapter"):
		return
	if _kip == "dikis":
		_dikis(c, d)
	else:
		_ev(c, d)


func _ipler(c: Node) -> int:
	# pencerede asılı ip: 2,5 cm yarıçaplı, birim boylu silindir (Props.cyl)
	return c._stage.get_children().filter(func(m): return m is MeshInstance3D and m.mesh is CylinderMesh and absf(m.mesh.top_radius - 0.025) < 0.001 and m.position.y > 1.0).size()


func _ev(c: Node, d: float) -> void:
	if _asama == 0 and c.phase == "house" and c.house_left > 0.0:
		var kes := false
		match _kip:
			"kucak": kes = c._arms != null
			"ip": kes = c.child != null and c.child.has_meta("no_audit") and c.child.visible and c._arms == null
			"kaldir": kes = c.azap != null and c.azap.rig.lock > 0
		if kes:
			_n += 1
			if _n < 1:
				return
			print("YARIM %s kesildi: kucak=%s cocuk gorunur=%s kilit=%d ip=%d free_hold=%s" % [_kip, str(c._arms != null), str(c.child.visible), c.azap.rig.lock, _ipler(c), str(c.player.free_hold)])
			c.house_left = -1.0
			c.player.hp = c.player.hp
			_asama = 1
	elif _asama == 1:
		_t += d
		if _t < 2.0 or c.child == null or c.child.global_position.y > 1.0:
			if _t > 20.0:
				print("YARIM %s 20 sn'de yere inmedi" % _kip)
				get_tree().quit()
			return
		print("YARIM %s sonra: kucak=%s kamerada kisi=%d cocuk gorunur=%s yer=%s no_audit=%s etkinlik=%s kilit=%d ip=%d free_hold=%s eksen=%s" % [_kip, str(c._arms != null),
			c.player.camera.find_children("*", "Person", true, false).size(), str(c.child.visible), c.child.global_position.snapped(Vector3.ONE * 0.01), str(c.child.has_meta("no_audit")),
			c.child.activity, c.azap.rig.lock, _ipler(c), str(c.player.free_hold), str(c.player.free_eksen)])
		get_tree().quit()


func _dikis(c: Node, d: float) -> void:
	if _asama == 0 and c.phase == "flags" and c._planting and c.flags_done >= 1:
		_t += d
		if _t > 0.3:
			print("YARIM dikis kesildi: done=%d lost=%d demet=%s" % [c.flags_done, c.flags_lost, str(is_instance_valid(c._flag_bundle))])
			c.flags_lost = 6 - c.flags_done      # döngü bu karede biter (süre dolması gibi)
			_asama = 1
			_t = 0.0
	elif _asama == 1:
		_t += d
		_n += int(not is_instance_valid(c._flag_bundle) and c._planting)
		if _t > 1.6:
			print("YARIM dikis sonra: done=%d planting=%s donuk=%s demet=%s demetsiz dikis karesi=%d free_hold=%s nobetci=%d" % [c.flags_done, str(c._planting), str(c.player.frozen), str(is_instance_valid(c._flag_bundle)), _n,
				str(c.player.free_hold), c.guards.size()])
			get_tree().quit()
