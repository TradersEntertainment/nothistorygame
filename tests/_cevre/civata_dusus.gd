extends Node
## Gevşeyen cıvata nereye düşer: 5'in garajında her iş için bir cıvata kurulur, bırakılır, yerdeki yüksekliği ölçülür.
##   SURE=235 N=400 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/civata_dusus.tscn   → "CIVATA …" satırları ve SONUC PASS|FAIL
const Civata := preload("res://scripts/level/civata.gd")
const YER_SOR := preload("res://scripts/level/yer_sor.gd")
var ch: Node


func _ready() -> void:
	GameState.skip_title = true
	GameState.flags["machine"] = "free"
	GameState.flags["panel_cracked"] = true
	ch = (load("res://scenes/chapter5.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	while not is_instance_valid(ch.get("player")) or str(ch.get("phase")) != "protect":
		await get_tree().process_frame
		if ch.get("hud") and ch.hud.get("line_open"):
			var e := InputEventAction.new()
			e.action = "advance"
			e.pressed = true
			Input.parse_input_event(e)
			await get_tree().process_frame
			e = e.duplicate()
			e.pressed = false
			Input.parse_input_event(e)
	ch._ag_hazirla()
	YER_SOR.kur(ch, ch._garaj_zemini)
	var kotu := 0
	var say := 0
	var zemin_fark := 0.0
	for is_: Dictionary in ch._is_listesi():
		if not is_.has("civata"):
			continue
		for tek: bool in [true, false]:      # bölümün verdiği zemin; hiçbiri verilmeden (ışın, sonra ust'ün tabanı)
			if not tek:
				YER_SOR.zemin = Callable()
			var ust: Node3D = ch.garage
			var c: Node3D = Civata.kur(ust, is_["civata"], {})
			await get_tree().process_frame
			var b: Node3D = c.bas
			var ilk := b.global_position
			c.birak()
			YER_SOR.zemin = ch._garaj_zemini
			await get_tree().create_timer(2.5, false).timeout
			if not is_instance_valid(b):
				print("CIVATA %s yok oldu" % str(is_.get("ad", "?")))
				kotu += 1
				continue
			var y: float = ch._garaj_zemini(b.global_position.x, b.global_position.z)
			var f := b.global_position.y - y
			say += 1
			zemin_fark = maxf(zemin_fark, absf(f))
			var iyi := f > 0.005 and f < 0.05 or (not tek and is_zero_approx(b.global_position.y - 0.018))      # ayarsızda kaide bilinmez: garajın tabanı
			kotu += 0 if iyi else 1
			print("CIVATA %s %s ilk=%s son=%s zemin=%.3f fark=%.3f %s" % [str(is_.get("ad", "?")), "bolum" if tek else "isin", ilk.snapped(Vector3.ONE * 0.01), b.global_position.snapped(Vector3.ONE * 0.001), y, f, "" if iyi else "KOTU"])
	print("CIVATA SONUC %s sayi=%d kotu=%d en_cok=%.3f" % ["PASS" if kotu == 0 and say > 0 else "FAIL", say, kotu, zemin_fark])
	_bos_yer(AABB(Vector3(-3.95, 0.915, -0.2), Vector3(0.95, 0.35, 1.7)))
	get_tree().quit()


## Kutunun içindeki ağların üstten haritası (2 cm'lik gözler; harf: en yüksek nokta, a = 2 cm, b = 4 cm …; "." boş). Satır x, sütun z
func _bos_yer(k: AABB) -> void:
	var g := {}
	for mi: MeshInstance3D in ch.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or not (mi.global_transform * mi.get_aabb()).intersects(k):
			continue
		for y in mi.mesh.get_surface_count():
			var d := mi.mesh.surface_get_arrays(y)
			var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			var ix := PackedInt32Array(range(v.size()))
			if d[Mesh.ARRAY_INDEX] != null and not (d[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				ix = d[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size() - 2, 3):
				var a := mi.global_transform * v[ix[i]]
				var b := mi.global_transform * v[ix[i + 1]]
				var c := mi.global_transform * v[ix[i + 2]]
				if not AABB(a, Vector3.ZERO).expand(b).expand(c).intersects(k):
					continue
				var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / 0.015), 1, 60)
				for p in n + 1:
					for q in n + 1 - p:
						var o := a + (b - a) * (float(p) / n) + (c - a) * (float(q) / n)
						if k.has_point(o):
							var h := Vector2i(int((o.x - k.position.x) / 0.02), int((o.z - k.position.z) / 0.02))
							g[h] = maxf(g.get(h, 0.0), o.y - 0.9)
	print("BOS x0=%.2f z0=%.2f (goz 2 cm)" % [k.position.x, k.position.z])
	for x in int(k.size.x / 0.02):
		var s := ""
		for z in int(k.size.z / 0.02):
			s += "." if not g.has(Vector2i(x, z)) else char(97 + clampi(int(g[Vector2i(x, z)] / 0.02), 0, 25))
		print("BOS %.2f %s" % [k.position.x + x * 0.02, s])
