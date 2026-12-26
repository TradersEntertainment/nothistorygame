extends Node
## Ayağın altında ne var? Bölümü bot oynarken oyuncunun ve yakındaki kişilerin altına ışın atar; katının adını, atalarını ve en yakın
## modelin doku adını sayar. scripts/ses/zemin_ses.gd'nin tablosu bununla kurulur ve denetlenir. bassiz.sh ile: -- --izle=17 --sn=170
var say := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_parent() == get_tree().root and get_tree().current_scene != self:
		kos()
		return
	# Sahne değişince silinmesin: köke ayrı bir kopya konur
	var r: Node = (get_script() as GDScript).new()
	r.name = "ZeminTaraKok"
	get_tree().root.add_child.call_deferred(r)


func _arg(ad: String, v: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + ad + "="):
			return a.get_slice("=", 1)
	return v


func kos() -> void:
	var b := _arg("izle", "9")
	var sn := float(_arg("sn", "170"))
	var Z: Script = load("res://scripts/ses/zemin_ses.gd") if ResourceLoader.exists("res://scripts/ses/zemin_ses.gd") else null
	GameState.autotest = true
	print("ZT basladi ", b)
	GameState.change_scene("res://scenes/chapter%s.tscn" % b, false)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sn * 1000.0 and Time.get_ticks_msec() < 205000:      # bassiz.sh 235 sn'de keser
		await get_tree().create_timer(0.35, true, false, true).timeout
		var sc := get_tree().current_scene
		var pl: Variant = sc.get("player") if sc else null
		if say.size() > 0 and int(Time.get_ticks_msec() / 40000) != _yazildi:      # yarida kesilirse elde kalsin
			_yazildi = int(Time.get_ticks_msec() / 40000)
			_yaz(b)
		if not is_instance_valid(pl) or not (pl as Node3D).is_inside_tree():
			continue
		var sp: PhysicsDirectSpaceState3D = (pl as Node3D).get_world_3d().direct_space_state
		var N: Array[Vector3] = [(pl as Node3D).global_position]
		for i in 6:
			N.append(N[0] + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))
		for j in N.size():
			var q := PhysicsRayQueryParameters3D.create(N[j] + Vector3.UP * 0.5, N[j] + Vector3.DOWN * 1.2, 1, [(pl as CollisionObject3D).get_rid()])
			var r := sp.intersect_ray(q)
			var ad := "BOSLUK"
			if not r.is_empty():
				ad = _ad(r["collider"])
				if Z != null:
					ad = "%s\t%s" % [Z.call("bul", pl, N[j]), ad]
			var k := ("O " if j == 0 else "C ") + ad
			say[k] = int(say.get(k, 0)) + 1
	_yaz(b)
	get_tree().quit()


var _yazildi := -1

func _yaz(b: String) -> void:
	var K := say.keys()
	K.sort_custom(func(x: String, y: String) -> bool: return say[x] > say[y])
	var f := FileAccess.open("C:/oyun/log/zemin/%s_zt.txt" % b, FileAccess.WRITE)      # günlük hata satırlarıyla dolup kesiliyordu
	f.store_line("%s varsayilan=%s ms=%d" % [b, Audio.step_surface, Time.get_ticks_msec()])
	for k: String in K.slice(0, 60):
		f.store_line("%d\t%s" % [say[k], k])
	f.close()


func _ad(n: Node) -> String:
	var P: PackedStringArray = []
	var k := n
	for i in 5:
		if k == null or k == get_tree().current_scene:
			break
		P.append(String(k.name).lstrip("@").rstrip("0123456789@"))
		k = k.get_parent()
	return "<".join(P) + "\t" + _doku(n)


func _doku(n: Node) -> String:
	var A: Array = [n.get_parent()] + n.get_children() + (n.get_parent().get_children().slice(0, 12) if n.get_parent() else [])
	for m: Variant in A:
		if m is MeshInstance3D and (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).mesh.get_surface_count() > 0:
			var mt := (m as MeshInstance3D).get_active_material(0)
			if mt is BaseMaterial3D and (mt as BaseMaterial3D).albedo_texture != null:
				return (mt as BaseMaterial3D).albedo_texture.resource_path.get_file().get_basename()
			if mt is ShaderMaterial and (mt as ShaderMaterial).shader != null:
				return "sh:" + (mt as ShaderMaterial).shader.resource_path.get_file().get_basename()
	return "-"
