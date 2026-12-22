extends Node3D
## garaj_kare2.tscn -- out=<dizin> : altı kamera, floresan sabit (SONUK=1: titreyip söndüğü an). YALNIZ=oyuncu,sag… KISISIZ=1: Hikmet yok. DISARI=1: kapı yarım açık.
## Kameralar tests/_cevre/garaj_kare.gd ile aynı; fazladan yakın bakışlar (y_…).
const K := {"y_ayak": [Vector3(-0.95, 0.10, 1.05), Vector3(-0.40, 0.10, 0.33)], "y_ayak2": [Vector3(0.45, 1.62, 1.75), Vector3(-0.38, 0.0, 0.33)], "oyuncu": [Vector3(0, 1.62, 2.3), Vector3(0, 1.3, -1.6)], "hikmet": [Vector3(0.45, 1.62, 1.75), Vector3(-0.6, 1.25, 0.2)], "sol": [Vector3(-0.6, 1.62, 1.6), Vector3(-3.4, 1.15, -0.8)],
	"sag": [Vector3(0.8, 1.62, 0.6), Vector3(3.4, 1.35, -1.2)], "panel": [Vector3(0.75, 1.6, 0.35), Vector3(1.6, 1.0, -1.1)], "kapi": [Vector3(-1.2, 1.62, -0.6), Vector3(0.4, 0.9, 3.6)],
	"y_ayna": [Vector3(2.5, 1.6, 1.5), Vector3(3.9, 1.3, 1.95)], "y_tezgah": [Vector3(-2.2, 1.6, 0.2), Vector3(-3.4, 1.0, -0.2)], "y_raf": [Vector3(2.4, 1.6, 0.1), Vector3(3.8, 1.3, 0.2)], "y_kol": [Vector3(0.3, 1.5, 1.5), Vector3(0.0, 0.3, 3.0)],
	"y_kose": [Vector3(-2.2, 1.6, 1.4), Vector3(-3.4, 1.0, 3.0)], "arka": [Vector3(0.6, 1.62, -0.3), Vector3(-0.6, 1.3, 3.0)], "ac_b": [Vector3(0.0, 0.55, 3.6), Vector3(-0.55, 1.3, 0.35)], "cerceve": [Vector3(-1.9, 1.6, -1.2), Vector3(-2.6, 1.8, -3.0)], "yuz": [Vector3(-0.25, 1.56, 1.05), Vector3(-0.53, 1.5, 0.36)]}


func _ready() -> void:
	var out := "/root/is/k0/kare"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var g := Garage.new()
	g.outside = OS.get_environment("DISARI") == "1"
	add_child(g)
	var h := Hikmet.new()
	h.position = Vector3(-0.55, 0, 0.35)
	h.rotation.y = 0.25
	add_child(h)
	var c := Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.make_current()
	var sonuk := OS.get_environment("SONUK") == "1"
	g._flicker_t = 1e9
	g.fluoro_light.light_energy = 0.35 if sonuk else 1.3
	g.fluoro_tube.material_override = Props.mat(Color("e8f4ff"), 0.3 if sonuk else 2.5)
	for i in 12:
		await get_tree().process_frame
	var ek := "_sonuk" if sonuk else ("_acik" if g.outside else ("_bos" if OS.get_environment("KISISIZ") == "1" else ""))
	for k in OS.get_environment("YALNIZ").split(","):
		h.visible = k in ["hikmet", "oyuncu", "yuz", "ac_b", "y_ayak", "y_ayak2"] and OS.get_environment("KISISIZ") != "1"
		c.global_position = K[k][0]
		c.look_at(K[k][1])
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s%s.jpg" % [out, k, ek], 0.92)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
