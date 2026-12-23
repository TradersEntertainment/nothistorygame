extends Node3D
## koridor_kare.tscn -- out=<dizin> [yalniz=ad,ad] [kisisiz=1] : Zaman Bürosu'nun koridoru, bekleme salonu ve çay ocağı; oyuncunun durduğu yerlerden (Bureau'nun tamamı kurulur)
const A := {
	"kapi": [Vector3(0.0, 1.62, -0.5), Vector3(0.05, 1.35, -12.0), 75.0],
	"koridor": [Vector3(-0.5, 1.62, -9.4), Vector3(0.7, 1.40, -20.0), 75.0],
	"donus": [Vector3(0.4, 1.62, -13.2), Vector3(-0.1, 1.40, 0.0), 75.0],
	"cay": [Vector3(-0.6, 1.62, -4.4), Vector3(6.0, 1.10, -4.9), 75.0],
	"cay_ic": [Vector3(2.55, 1.62, -2.95), Vector3(6.3, 1.0, -6.3), 75.0],
	"bekleme": [Vector3(-0.6, 1.62, -6.3), Vector3(-8.0, 1.15, -7.7), 75.0],
	"bekleme_ic": [Vector3(-7.9, 1.62, -11.0), Vector3(-3.4, 1.35, -5.0), 75.0],
}
func _arg(ad: String, v: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.trim_prefix(ad + "=")
	return v
func _ready() -> void:
	var out := _arg("out", "/root/is/kare")
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var b := Bureau.new()
	add_child(b)
	print("KURULUM ms=", Time.get_ticks_msec() - t0)
	if b.env_node:
		Look.refresh(b.env_node)
	var c := Camera3D.new()
	add_child(c)
	c.make_current()
	get_viewport().disable_3d = true
	for i in int(_arg("bekle", "60")):
		await get_tree().process_frame
	if _arg("kisisiz", "0") == "1":
		for p in b.find_children("*", "Node3D", true, false):
			if p is Person:
				(p as Node3D).visible = false
	get_viewport().disable_3d = false
	var yalniz := _arg("yalniz", "")
	for k: String in A:
		if yalniz != "" and not k in yalniz.split(","):
			continue
		c.fov = A[k][2]
		c.global_position = A[k][0]
		c.look_at(A[k][1])
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, k])
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
