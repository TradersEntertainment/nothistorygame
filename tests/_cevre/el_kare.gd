extends Node
## Eşya tutan kişilere yakın bakış: spk listesi, her birine önden-yandan iki kare. n.liste = ["SPK_ZEKI", …], n.ad = önek
var liste: Array = []
var ad := "el"
var bekle := 6.0

func _ready() -> void:
	await get_tree().create_timer(bekle).timeout
	var cam := Camera3D.new()
	cam.fov = 45.0
	get_tree().root.add_child(cam)
	for spk: String in liste:
		for p in get_tree().root.find_children("*", "Node3D", true, false):
			if (p is Person or p is Soldier) and String(p.get_meta("spk", "")) == spk and p.is_visible_in_tree():
				for k in 2:
					cam.make_current()
					for i in 12:
						var t: Vector3 = p.global_transform * Vector3(0, 1.05, 0.25)
						cam.global_position = p.global_transform * (Vector3(1.75, 1.45, 0.55) if k == 0 else Vector3(-1.2, 1.5, 1.75))
						cam.look_at(t)
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/%s_%s_%d.jpg" % [ad, spk.to_lower(), k], 0.9)
				break
	print("ELKARE bitti")
