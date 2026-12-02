extends SceneTree
## G29b Faz C: tools/ev3/ayrinti_doku.py çıktısını (PNG) mip'li ImageTexture kaynağına çevirir (içe aktarma gerektirmez).
##   godot --headless --path . -s tests/_ev29b/ayrinti_res.gd

func _init() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/ev3_ayrinti.png"))
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	var e := ResourceSaver.save(t, "res://assets/textures/ev3_ayrinti.res", ResourceSaver.FLAG_COMPRESS)
	print("AYRINTI_RES ", e, " ", img.get_width(), " mip=", img.has_mipmaps())
	quit(0)
