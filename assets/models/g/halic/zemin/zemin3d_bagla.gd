extends RefCounted
## ZEMİN 3B bağlayıcı (class_name YOK). Dokuları ve ışığı zemin malzemesine yazar.
##   bagla(m)            dokular (bir kez; Zemin.malzeme() içinde)
##   isik(m, gun)        GUN tablosu satırı: {"gok": Vector3, "ufuk":, "zemin":, "poz":, "son":, "gunes": Vector3 (güneşe doğru)}
const YOL := "res://assets/models/g/halic/zemin/"


static func bagla(m: ShaderMaterial, yol := YOL) -> void:
	m.set_shader_parameter("d_renk", load(yol + "zemin3d_renk.webp"))
	m.set_shader_parameter("d_normal", load(yol + "zemin3d_normal.jpg"))
	m.set_shader_parameter("makro_a", load(yol + "zemin3d_makro_a.webp"))
	m.set_shader_parameter("makro_b", load(yol + "zemin3d_makro_b.webp"))
	m.set_shader_parameter("doku_var", 1.0)
	m.set_shader_parameter("doku_yeni", 1.0)
	m.set_shader_parameter("makro_var", 1.0)


static func isik(m: ShaderMaterial, gun: Dictionary) -> void:
	for k: String in gun:
		m.set_shader_parameter(k, gun[k])
	m.set_shader_parameter("isik_var", 1.0)
