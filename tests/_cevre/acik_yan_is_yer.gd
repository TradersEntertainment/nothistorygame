extends Node
## Yan işlere gerçek bölümde yer arar (görüntüsüz): boş yer ve açık atış hattı; bulamazsa en çok neyin engellediğini yazar.
##   SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_yan_is_yer.tscn bolum=chapter9 kayit=D:/…/y.txt
const YanIs := preload("res://scripts/acikdunya/yan_is.gd")
var _f: FileAccess


func _ready() -> void:
	var b := "chapter9"
	for a: String in OS.get_cmdline_user_args():
		if a.trim_prefix("--").begins_with("bolum="):
			b = a.get_slice("=", 1)
		if a.trim_prefix("--").begins_with("kayit="):
			_f = FileAccess.open(a.get_slice("=", 1), FileAccess.WRITE)
	_yaz("YER acildi")
	var ch: Node3D = (load("res://scenes/%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(2.0).timeout
	for i in 3:
		await get_tree().physics_frame
	var pl: Node3D = ch.get("player")
	_yaz("YER oyuncu %s" % pl.global_position)
	for m: Vector3 in [Vector3(-40, 0, 40), Vector3(50, 0, 55), Vector3(0, 0, 80), pl.global_position]:
		for r: float in [8.0, 6.0, 4.5]:
			_yaz("YER merkez=%s r=%.1f -> %s" % [m, r, YanIs.bos_yer(ch, m, r, 60.0)])
		_yaz(_neden(ch, m, 6.0))
	for boy: float in [11.0, 34.0, 58.0]:      # hattı açık yerler
		var n := 0
		for x in range(-120, 121, 12):
			for z in range(-120, 121, 12):
				var p := YanIs.bos_yer(ch, Vector3(x, 0, z), 4.5, 0.0)
				if p != Vector3.INF:
					var y := YanIs.yon_bul(ch, p, boy)
					if not is_nan(y) and n < 14:
						n += 1
						_yaz("YER hat=%.0f %s yon=%.2f" % [boy, p, y])
			await get_tree().process_frame
	_yaz("YER bitti")
	get_tree().quit()


func _neden(kok: Node3D, m: Vector3, r: float) -> String:
	var uzay := kok.get_world_3d().direct_space_state
	var say := {}
	var sekil := CylinderShape3D.new()
	sekil.radius = r
	sekil.height = 2.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sekil
	q.collision_mask = 1
	for h in range(0, 16):
		for k in maxi(1, h * 5):
			var a := TAU * k / maxi(1, h * 5)
			var p := m + Vector3(cos(a), 0, sin(a)) * h * 4.0
			var z := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p - Vector3(0, 30, 0), 1))
			var ad := "zemin yok"
			if not z.is_empty():
				p = z["position"]
				q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.75, 0))
				var l := uzay.intersect_shape(q, 4)
				ad = "bos" if l.is_empty() else ""
				for e in l:
					var c := e["collider"] as Node
					ad += "%s/%s " % [c.get_parent().name, c.name.rstrip("0123456789")]
			say[ad] = int(say.get(ad, 0)) + 1
	var d := say.keys()
	d.sort_custom(func(x, y) -> bool: return say[x] > say[y])
	return "YER neden %s: %s" % [m, ", ".join(d.slice(0, 8).map(func(x) -> String: return "%s=%d" % [x, say[x]]))]


func _yaz(s: String) -> void:
	s += "  [%.0f sn]" % (Time.get_ticks_msec() / 1000.0)
	print(s)
	if _f:
		_f.store_line(s)
		_f.flush()
