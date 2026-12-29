extends SceneTree
## Yıkıntının iki malzemesi (var olan dunya.gdshader ile; yeni gölgelendirici yok): pismis/malz/tas.res, yikinti.res. Bir kez koşulur.
func _init() -> void:
	for q: Array in [["tas", "res://doku/tas.jpg", Vector3(1.94, 1.75, 1.45), 0.92], ["yikinti", "res://doku/yikinti.jpg", Vector3(1.90, 1.80, 1.62), 1.0]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://golge/dunya.gdshader")
		m.set_shader_parameter("doku", load(q[1]))
		m.set_shader_parameter("ton", q[2])
		m.set_shader_parameter("doygun", q[3])
		print("MALZ ", q[0], " ", ResourceSaver.save(m, "res://pismis/malz/%s.res" % q[0]))
	quit()
