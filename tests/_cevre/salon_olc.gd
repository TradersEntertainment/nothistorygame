extends Node3D
## KARAR 12 ölçüsü: taht salonunun oturduğu hacme (ve kapısının önüne) giren gövdeleri, ağları ve kişileri döker.
##   godot --headless --path . res://tests/_cevre/salon_olc.tscn -- --bolum=23
const KUTU := [["govde", Vector3(-33.95, 0.3, -22.55), Vector3(-15.5, 11.0, -5.45)], ["kapi_onu", Vector3(-15.4, 0.3, -16.5), Vector3(-12.5, 4.0, -11.5)]]


func _ready() -> void:
	var b := "23"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--bolum="):
			b = a.get_slice("=", 1)
	_olc.call_deferred(b)


func _olc(b: String) -> void:
	seed(1453)
	var s: Node = load("res://scenes/chapter%s.tscn" % b).instantiate()
	add_child(s)
	var t := 0.0
	while t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var kok: Node3D = self
	var c: Node = s.find_children("*", "ByzCity", true, false)[0] if not s.find_children("*", "ByzCity", true, false).is_empty() else null
	if c == null:
		for n in s.find_children("*", "Node3D", true, false):
			if n.has_method("ic_global"):
				c = n
				break
	var X: Transform3D = Transform3D(Basis.IDENTITY, c.ic_global(Vector3.ZERO)) if c != null else Transform3D.IDENTITY
	print("SALON bolum=%s kok=%s" % [b, X.origin])
	for k: Array in KUTU:
		var ku := AABB(X * (k[1] as Vector3), (k[2] as Vector3) - (k[1] as Vector3))
		for n in s.find_children("*", "", true, false):
			var o := n as Node3D
			if o == null:
				continue
			if n is Person or n.get_script() != null and n is CharacterBody3D:
				if ku.has_point(o.global_position + Vector3(0, 0.4, 0)):
					print("SALON %s KISI %s yerel=%s" % [k[0], o.get_meta("spk", o.name), (o.global_position - X.origin).snapped(Vector3.ONE * 0.01)])
			elif n is CollisionShape3D and (n as CollisionShape3D).shape != null and not n.get_parent() is Area3D:
				var bb := (n as CollisionShape3D).shape.get_debug_mesh().get_aabb()
				var g := o.global_transform * bb
				if g.intersects(ku) and maxf(g.size.x, g.size.z) < 60.0:
					print("SALON %s GOVDE %s min=%s max=%s" % [k[0], o.get_parent().name, (g.position - X.origin).snapped(Vector3.ONE * 0.01), (g.end - X.origin).snapped(Vector3.ONE * 0.01)])
			elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).is_visible_in_tree():
				var g2 := o.global_transform * (n as MeshInstance3D).get_aabb()
				if g2.intersects(ku) and maxf(g2.size.x, g2.size.z) < 60.0 and not (o.get_parent() is Person):
					var kisi := false
					var p := o.get_parent()
					while p != null and p != s:
						if p is Person:
							kisi = true
						p = p.get_parent()
					if not kisi:
						print("SALON %s AG %s/%s min=%s max=%s" % [k[0], o.get_parent().name, o.name, (g2.position - X.origin).snapped(Vector3.ONE * 0.01), (g2.end - X.origin).snapped(Vector3.ONE * 0.01)])
	get_tree().quit()
