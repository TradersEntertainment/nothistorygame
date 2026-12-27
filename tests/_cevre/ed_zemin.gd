extends Node3D
## Eski dünyada zemin boşluğu taraması: her 20 m'de yukarıdan aşağı ışın; görünen zemin yüksekliğinde katı var mı.
## bassiz.sh res://tests/_cevre/ed_zemin.tscn [bölge]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var b: String = a[0] if a.size() > 0 else "slipway"
	var t := Time.get_ticks_msec()
	var w := World1453.build(self, b, [Rect2(-60, -160, 120, 170)], false)
	printraw("ZEM kuruldu ms=%d\n" % (Time.get_ticks_msec() - t))
	var ww: WorldWalk = w.get_node_or_null("WorldWalk")
	if ww == null:
		ww = WorldWalk.attach(w)
	for i in 4000:
		await get_tree().process_frame
		if ww.done:
			break
	for i in 4:
		await get_tree().physics_frame
	tara(w, b)
	get_tree().quit()


## Oyunun içinden de çağrılır (ed_gez2 "TARA"): w dünya, b bölge
static func tara(w: SiegeField, b: String) -> void:
	var ww: WorldWalk = w.get_node_or_null("WorldWalk")
	print("ZEM bolge=%s bitti=%s sekil=%d ucgen=%d" % [b, ww.done, ww.shapes, ww.tris])
	var sp := w.get_world_3d().direct_space_state
	var x := w.global_transform
	var bos := {}
	var alcak := {}
	var say := 0
	for ix in range(-760, 780, 20):
		for iz in range(-2100, 640, 20):
			if World1453.is_water(ix, iz):
				continue
			var y := HornWorld.kiyi_surf(ix, iz) if HornWorld._yamac_y(ix, iz) > -3.0 or ix < -690 else World1453.surface_h(ix, iz)
			if y < World1453.SEA_Y + 0.2:
				continue
			say += 1
			var ust := x * Vector3(ix + 0.13, y + 2.2, iz + 0.17)
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(ust, x * Vector3(ix + 0.13, y - 40.0, iz + 0.17)))
			var k := "%d,%d" % [int(floor(ix / 100.0)) * 100, int(floor(iz / 100.0)) * 100]
			if hit.is_empty():
				bos[k] = int(bos.get(k, 0)) + 1
			else:
				var f := y - (x.affine_inverse() * (hit["position"] as Vector3)).y
				if f > 0.6:
					if not alcak.has(k):
						alcak[k] = [0, 0.0]
					alcak[k][0] += 1
					alcak[k][1] = maxf(alcak[k][1], f)
	print("ZEM nokta=%d bos hucre=%d alcak hucre=%d" % [say, bos.size(), alcak.size()])
	print("ZEM bos: ", bos)
	print("ZEM alcak: ", alcak)
	for q: Vector2 in [Vector2(-492, -45), Vector2(-540, -910), Vector2(540, -158), Vector2(-719, -500), Vector2(-50, -1019)]:
		var hits := PackedStringArray()
		var y0 := 60.0
		for n in 6:
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(x * Vector3(q.x, y0, q.y), x * Vector3(q.x, -40, q.y)))
			if hit.is_empty():
				break
			var hy := (x.affine_inverse() * (hit["position"] as Vector3)).y
			hits.append("%.2f" % hy)
			y0 = hy - 0.05
		print("ZEM %s yuzey=%.2f vurus=%s" % [q, World1453.surface_h(q.x, q.y), ", ".join(hits)])
