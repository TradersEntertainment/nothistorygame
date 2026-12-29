extends Node
## KOŞANLARI SAYAR (npc/kosu_agi.gd): bölümün içinde iç içe geçen çift, kişinin içinden geçen, gidişine ters bakan, oyuncuya en yakın.
##   … --kodbekle=9999 '--kod=load("res://tests/_cevre/kosu_say.gd").new().basla(ch, pl, {"sn": 8, "once": "…", "onune": true, "onek": "C:/oyun/kare/x/30o"})'
## onune: oyuncu sıradaki koşanın yoluna konur, gözünden 0,1 sn arayla çekilir (onek verilirse); kaç koşanın onu nasıl geçtiği yazılır
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
var _o := {}
var _ch: Node
var _pl: Node3D


func basla(ch: Node, pl: Node3D, o := {}) -> void:
	_ch = ch
	_pl = pl
	_o = o
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ch.get("hud") != null:
		ch.hud.menu_kapali = true
	await get_tree().create_timer(float(o.get("bekle", 9.0))).timeout
	if o.has("once"):
		soyle(str(o["once"]))
		await get_tree().create_timer(float(o.get("once_sn", 1.0))).timeout
	if o.get("onune", false):
		for deneme in int(o.get("deneme", 3)):
			await _onune(deneme)
	else:
		await _say(float(o.get("sn", 8.0)), "")
	print("SAYIM bitti")
	get_tree().quit()


func soyle(soz: String) -> Variant:
	var e := Expression.new()
	if e.parse(soz, ["ch", "pl"]) != OK:
		print("SAYIM soz: ", e.get_error_text())
		return null
	return e.execute([_ch, _pl], self)


func agilar() -> Array:
	return get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == KosuAgi and (n as Node3D).is_visible_in_tree())


## Bir koşanın 7-12 m önüne geçer, ona bakarak durur; 2,4 sn izler
func _onune(deneme: int) -> void:
	for tur in 80:
		var iyi := INF
		var sec: Array = []
		for a in agilar():
			for i in a.sayi():
				var k = a._kisi[i]
				if k.gizli or k.taze or a.dususuyor(i) or k.v < 2.5:
					continue
				var u: float = absf(_pl.global_position.distance_to(k.y1) - 9.0)
				if u < iyi:
					iyi = u
					sec = [a, i]
		if sec.is_empty():
			await get_tree().create_timer(0.25).timeout
			continue
		var a: Node3D = sec[0]
		var k = a._kisi[sec[1]]
		var on := Vector3(sin(k.d1), 0, cos(k.d1))
		var g: Vector3 = k.y1 + on * 8.0
		if a.zemin.is_valid():
			g.y = a.zemin.call(g.x, g.z)
		if a.yasak.is_valid() and a.yasak.call(g.x, g.z):
			await get_tree().create_timer(0.25).timeout
			continue
		_pl.global_position = g + Vector3(0, 0.05, 0)
		_pl.set("velocity", Vector3.ZERO)
		var kam: Camera3D = _pl.camera
		_pl.rotation.y = atan2(on.x, on.z)      # koşana döner
		if _pl.get("look_yaw") != null:
			_pl.set("look_yaw", _pl.rotation.y)
		await get_tree().process_frame
		var enyakin := INF
		var kac := {}
		for f in 24:
			var kp := kam.global_position
			for b in agilar():
				for i in b.sayi():
					var kk = b._kisi[i]
					if kk.gizli or kk.taze or b.dususuyor(i):
						continue
					var q: Vector3 = b.yer(i)
					var u := Vector2(q.x - kp.x, q.z - kp.z).length()
					if absf(q.y - kp.y + 1.6) < 1.0:
						if u < 1.6:
							kac["%s-%d" % [b.get_instance_id(), i]] = minf(u, kac.get("%s-%d" % [b.get_instance_id(), i], 9.0))
						enyakin = minf(enyakin, u)
			if _o.has("onek"):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_onune%d_%02d.jpg" % [_o["onek"], deneme, f], 0.85)
			print("SAYIM onune%d %02d koşan %s oyuncuya %.2f m, bakış %.0f°, oyuncu %s" % [deneme, f, a.yer(sec[1]), Vector2(a.yer(sec[1]).x - kp.x, a.yer(sec[1]).z - kp.z).length(), rad_to_deg(k.d1), _pl.global_position])
			for w in 3:
				await get_tree().process_frame
		print("SAYIM onune%d: 2,4 sn'de kameraya en yakın %.2f m, 1,6 m'den yakın geçen %d" % [deneme, enyakin, kac.size()])
		return


func _say(sn: float, ad: String) -> void:
	var cift := {}
	var yakin := {}
	var kisi := {}
	var ters := 0
	var ornek := 0
	var enyakin := INF
	var once := {}
	var kisiler: Array = get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers")
	var goren := {}      # oyuncuya 25 m'den yakınken olan çift
	var n := int(sn * 10.0)
	for f in n:
		var kp: Vector3 = _pl.camera.global_position
		for a in agilar():
			var aid: int = a.get_instance_id()
			var goz := {}
			var ys: Array = []
			for i in a.sayi():
				var k = a._kisi[i]
				var y := Vector3.INF
				if not (k.gizli or k.taze or a.dususuyor(i)):
					y = a.yer(i)
					(goz.get_or_add(Vector2i(floori(y.x), floori(y.z)), []) as Array).append(i)
					var g: Vector3 = y - (once.get([aid, i], y) as Vector3)
					ornek += 1
					if Vector2(g.x, g.z).length() > 0.12 and absf(wrapf(atan2(g.x, g.z) - lerpf(k.d0, k.d1, 0.5), -PI, PI)) > 1.0:
						ters += 1
					once[[aid, i]] = y
					if absf(y.y - kp.y + 1.6) < 1.2:
						enyakin = minf(enyakin, Vector2(y.x - kp.x, y.z - kp.z).length())
				ys.append(y)
			for i in ys.size():
				var y: Vector3 = ys[i]
				if y == Vector3.INF:
					continue
				for cx in 3:
					for cz in 3:
						for j: int in goz.get(Vector2i(floori(y.x) + cx - 1, floori(y.z) + cz - 1), []):
							if j <= i:
								continue
							var u := Vector2(ys[j].x - y.x, ys[j].z - y.z).length()
							if u < 0.4 and absf(ys[j].y - y.y) < 1.0:
								if u < float((cift.get([aid, i, j], [9.0]) as Array)[0]):
									var ki = a._kisi[i]
									var kj = a._kisi[j]
									cift[[aid, i, j]] = [snappedf(u, 0.01), KosuAgi.KLIP[ki.hal], KosuAgi.KLIP[kj.hal], snappedf(ki.v, 0.1), snappedf(kj.v, 0.1),
										int(rad_to_deg(absf(wrapf(ki.d1 - kj.d1, -PI, PI)))), "%.1f gerili %.1f %.1f" % [kp.distance_to(y), ki.ger, kj.ger], f, y.snapped(Vector3.ONE * 0.1)]
								if kp.distance_to(y) < 25.0:
									goren[[aid, i, j]] = true
							if u < 0.55:
								yakin[[aid, i, j]] = true
			for p in kisiler:
				if not is_instance_valid(p) or not (p as Node3D).is_visible_in_tree():
					continue
				var o: Vector3 = (p as Node3D).global_position
				for cx in 3:
					for cz in 3:
						for j: int in goz.get(Vector2i(floori(o.x) + cx - 1, floori(o.z) + cz - 1), []):
							if Vector2(ys[j].x - o.x, ys[j].z - o.z).length() < 0.4 and absf(ys[j].y - o.y) < 1.2:
								if not kisi.has([aid, j, p.get_instance_id()]):
									var ebp: Node = p.get_parent()
									kisi[[aid, j, p.get_instance_id()]] = "%s/%s %s hal %s v %.1f kare %d uzak %.0f bilinen %s boş %d" % [ebp.name, (p.get_script() as Script).resource_path.get_file() if p.get_script() else "?", o.snapped(Vector3.ONE * 0.1),
										KosuAgi.KLIP[a._kisi[j].hal], a._kisi[j].v, f, kp.distance_to(o),
										[a._kisi_yeri.get(p.get_instance_id(), -1), a._hc[a._kisi_yeri.get(p.get_instance_id(), 0)], a._alan_alt.snapped(Vector3.ONE), a._alan_ust.snapped(Vector3.ONE)], a._bos_yer.size()]
		await get_tree().create_timer(0.1).timeout
	for c in cift.values().slice(0, int(_o.get("dok", 25))):
		print("SAYIM çift ", c)
	for c in kisi.values().slice(0, int(_o.get("dok", 25))):
		print("SAYIM kişi ", c)
	var kim := {}
	for a in agilar():
		var hl := {}
		for k in a._kisi:
			var h: String = "gizli" if k.gizli else KosuAgi.KLIP[k.hal]
			hl[h] = int(hl.get(h, 0)) + 1
		var ebv: Node = a.get_parent()
		kim[ebv.name if ebv.get_script() == null else (ebv.get_script() as Script).resource_path.get_file()] = [a.sayi(), hl]
	print("SAYIM %s%.0f sn: 0,4 m'den yakın çift %d (oyuncunun 25 m yakınında %d), 0,55'ten yakın %d, kişinin içinden %d %s, gidişine ters %d/%d, kameraya en yakın %.2f m; %s" % [
		ad, sn, cift.size(), goren.size(), yakin.size(), kisi.size(), "", ters, ornek, enyakin, kim])
