extends Node3D
## G30c: dokulu pişmiş öküz ağının (HayvanPisir.ag) çoklu ağda örnek rengiyle görünüşü (28o uzak sürü), stüdyoda.
##   xvfb-run … res://tests/_hayvan30c/suru_dene.tscn -- kareler=<dizin>
const HP := preload("res://scripts/npc/hayvan_pisir.gd")

func _ready() -> void:
	KumOva.kur(self)
	var dir := "docs/_kanit_hayvan30c/kare/studyo"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kareler="):
			dir = a.substr(8)
	var ag := HP.ag("okuz", 1.48, "dur", 0)
	var xs: Array = []
	var cs: Array = []
	var donlar := [Color("8a5a36"), Color("b89868"), Color("6a4a2a"), Color("9a6a40")]
	for i in 4:
		xs.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.0 + i * 2.0, 0, 0)))
		cs.append(HayvanModel.don_carpan("okuz", donlar[i]))
	var mat := (HP.malzeme("okuz", false) as BaseMaterial3D).duplicate() as BaseMaterial3D
	var mm := Scenery.scatter(self, ag, xs, cs, mat)
	print("SURUDENE yuzey=%d ucgen=%d doku=%s renk=%s" % [ag.get_surface_count(), ag.surface_get_array_index_len(0) / 3, mat.albedo_texture, cs])
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 2.2, 7.5)
	kam.look_at(Vector3(0, 0.8, 0))
	kam.current = true
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + "/suru_dene.png")
	get_tree().quit()
