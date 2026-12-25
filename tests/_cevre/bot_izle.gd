extends Node
## Bölüm botu nerede kalıyor: N=4000 SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/bot_izle.tscn --izle=9
## 8 saniyede bir evre, oyuncunun yeri, hedef, söz ve kare sayısı ("BI …"). Ana iş parçacığı takılırsa gözcü iş parçacığı
## son eklenen düğümleri ve betiklerini yazar ("BT …"): kilitlenen kurulum böyle bulunur. Hüküm vermez, yalnız gösterir.
var surucu := false
var kare := 0
var son: Array = []
var kilit := Mutex.new()
var gozcu: Thread
var nabiz := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if surucu:
		return
	var r: Node = load("res://tests/_cevre/bot_izle.gd").new()
	r.surucu = true
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()


func _process(_d: float) -> void:
	kare += 1
	nabiz = Time.get_ticks_msec()


func _eklendi(n: Node) -> void:
	var b := ""
	var k := n
	var i := 0
	while k != null and i < 9:
		var s: Script = k.get_script()
		b += "/" + (s.resource_path.get_file() if s != null and s.resource_path != "" else String(k.name))
		k = k.get_parent()
		i += 1
	kilit.lock()
	son.append("%d %s" % [Time.get_ticks_msec(), b])
	if son.size() > 6:
		son.pop_front()
	kilit.unlock()


func _gozle() -> void:
	while true:
		OS.delay_msec(12000)
		if Time.get_ticks_msec() - nabiz > 9000:
			kilit.lock()
			var l := son.duplicate()
			kilit.unlock()
			print("BT %d ana is parcacigi %d ms durdu; son dugumler: %s" % [Time.get_ticks_msec(), Time.get_ticks_msec() - nabiz, "  |  ".join(l)])


func kos() -> void:
	var b := "9"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--izle="):
			b = a.get_slice("=", 1)
		if a.begins_with("--yan="):
			GameState.flags["siege_side"] = a.get_slice("=", 1)
	get_tree().node_added.connect(_eklendi)
	gozcu = Thread.new()
	gozcu.start(_gozle)
	GameState.autotest = not "--botsuz" in OS.get_cmdline_user_args()
	GameState.change_scene("res://scenes/chapter%s.tscn" % b, false)
	var t0 := Time.get_ticks_msec()
	while true:
		await get_tree().create_timer(8.0, true, false, true).timeout
		var sc := get_tree().current_scene
		var hud: Variant = sc.get("hud") if sc else null
		var pl: Variant = sc.get("player") if sc else null
		print("BI %.0f sn kare=%d evre=%s mesgul=%s yer=%s donuk=%s hedef=%s soz=%s" % [(Time.get_ticks_msec() - t0) / 1000.0, kare,
			sc.get("phase") if sc else "?", sc.get("_busy") if sc else "?", pl.global_position.snappedf(0.1) if is_instance_valid(pl) else "-",
			pl.frozen if is_instance_valid(pl) else "-", String(hud._objective.text).left(50) if is_instance_valid(hud) else "-",
			hud.get("simdiki").get("anahtar", "") if is_instance_valid(hud) else "-"])
		for q in OS.get_cmdline_user_args():
			if q.begins_with("--yakin=") and sc:
				_kisiler(sc, q.get_slice("=", 1).split_floats(","))


## --yakin=x,z,r: o noktanın çevresinde kim var, ne yapıyor, hangi düğümün altında ("BK …")
func _kisiler(sc: Node, d: PackedFloat64Array) -> void:
	for n: Node in sc.find_children("*", "Node3D", true, false):
		if not (n is Person or n is Soldier):
			continue
		var p: Vector3 = n.global_position
		if Vector2(p.x - d[0], p.z - d[1]).length() > d[2]:
			continue
		var ust := ""
		var k: Node = n.get_parent()
		while k != null and k != sc:
			ust += "<" + String(k.name)
			k = k.get_parent()
		var rg: Variant = n.get("rig")
		print("BK %s yer=%s gorunur=%s is=%s kilit=%s spk=%s kurucu=%s meta=%s" % [n.name, p.snappedf(0.1), n.is_visible_in_tree(),
			rg.get("activity") if rg else "?", rg.get("lock") if rg else "?", n.get_meta("spk", ""), ust, n.get_meta_list()])
