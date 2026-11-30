extends Node
## 0.99.132 tam paketi: CITYCHECK 24 v2 @(-1283, -293) "evde=1" (tek sefer). Sonda iki şeyi sayar:
##  (1) durağan: sokak yolu noktaları ve aradaki parçalar (0,5 m adım) ev hücresinde / ev ayak izinde mi
##  (2) devingen: oyuncu üç noktada 20'şer sn tutulurken her kare evde sayılan ajanın kaydı (kip, sokak, base, off, bad)
## Kullanım: godot --headless --path . res://tests/_denetim132/evde_sonda.tscn  (EVDE_CH=24,31o)

var _player: Node3D
var _hold := Vector3.INF


func _ready() -> void:
	set_meta("citylife", true)
	GameState.settings["auto_advance"] = false
	var chs := ["24", "31o"]
	if OS.get_environment("EVDE_CH") != "":
		chs = Array(OS.get_environment("EVDE_CH").split(",", false))
	for ch: String in chs:
		await _bolum(ch)
	print("EVDESONDA BITTI")
	get_tree().quit(0)


func _process(_d: float) -> void:
	if _hold != Vector3.INF and is_instance_valid(_player):
		_player.global_position = _hold
		if _player is CharacterBody3D:
			(_player as CharacterBody3D).velocity = Vector3.ZERO


func _evde(yk: IstHayatYakin, x: float, z: float) -> String:
	var c := yk.sokak.cell(x, z)
	if c == 2 or c == 3 or c == 4:
		return "hucre%d" % c
	if yk._in_house(x, z, 0.0):
		return "ev"
	return ""


func _bolum(ch: String) -> void:
	var root: Node = (load("res://scenes/chapter%s.tscn" % ch) as PackedScene).instantiate()
	add_child(root)
	var yk: IstHayatYakin = null
	var t := 0.0
	while t < 120.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		yk = IstHayatYakin.aktif
		if yk != null and is_instance_valid(yk) and yk.is_inside_tree() and yk.graph_ready and yk.active_list().size() >= 6:
			break
	if yk == null or not yk.graph_ready:
		print("EVDESONDA %s: v2 kalabalık yok" % ch)
		root.queue_free()
		await get_tree().process_frame
		return
	# (1) durağan
	var nokta := 0
	var parca := 0
	var ornek := 0
	for k in yk._s0.size():
		var s0: int = yk._s0[k]
		var sn: int = yk._sn[k]
		for b in sn:
			var p: Vector2 = yk._P[s0 + b]
			var e := _evde(yk, p.x, p.y)
			if e != "":
				nokta += 1
				if ornek < 25:
					ornek += 1
					print("EVDESONDA %s nokta sokak=%d tur=%s w=%.1f i=%d/%d @(%.1f, %.1f) %s" % [ch, k, yk._stur[k], yk._sw[k], b, sn, p.x, p.y, e])
			if b + 1 < sn:
				var q: Vector2 = yk._P[s0 + b + 1]
				var L := p.distance_to(q)
				var m := int(L / 0.5)
				for j in range(1, m):
					var r := p.lerp(q, float(j) / m)
					var er := _evde(yk, r.x, r.y)
					if er != "":
						parca += 1
						if parca <= 40:
							print("EVDESONDA %s parca sokak=%d tur=%s i=%d @(%.1f, %.1f) %s" % [ch, k, yk._stur[k], b, r.x, r.y, er])
						break
	print("EVDESONDA %s durağan sokak=%d nokta=%d evde_nokta=%d evde_parca=%d" % [ch, yk._s0.size(), yk._P.size(), nokta, parca])
	# (2) devingen
	_player = get_tree().get_first_node_in_group("player") as Node3D
	var dn := yk.get_parent() as Node3D
	var g := dn.global_transform
	var yerel: Array = [Vector2(-1248, -271), Vector2(-1283, -293), Vector2(-1181, -263)] if ch == "24" else [Vector2(-1684, -309), Vector2(-1654, -239), Vector2(-1704, -242)]
	var olay := 0
	var kare := 0
	for lp: Vector2 in yerel:
		var w := g * Vector3(lp.x, IstGeo.h(lp.x, lp.y), lp.y)
		_hold = w
		var tt := 0.0
		while tt < 20.0:
			await get_tree().process_frame
			tt += get_process_delta_time()
			kare += 1
			for ag in yk.active_list():
				var e := _evde(yk, ag.pos.x, ag.pos.z)
				if e == "":
					continue
				olay += 1
				if olay <= 40:
					var be := _evde(yk, ag.base.x, ag.base.y) if ag.kind != "patrol" else "?"
					print("EVDESONDA %s ajan kip=%s tur=%s rol=%s sokak=%d i=%d d=%d pos=(%.2f, %.2f) base=(%.2f, %.2f) base_evde=%s off=(%.2f, %.2f) bad=%.2f wait=%.2f near=%s %s" % [
						ch, ag.mode, ag.kind, ag.role, ag.s, ag.i, ag.d, ag.pos.x, ag.pos.z, ag.base.x, ag.base.y, be, ag.off.x, ag.off.y, ag.bad, ag.wait, ag.near, e])
	_hold = Vector3.INF
	print("EVDESONDA %s devingen kare=%d evde_ajan_kare=%d" % [ch, kare, olay])
	root.queue_free()
	for k in 3:
		await get_tree().process_frame
