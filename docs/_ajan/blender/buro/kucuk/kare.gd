extends Node3D
## kare.tscn -- out=<dizin> [yalniz=ad,ad] [kisisiz=1] [en=1600] : tests/_cevre/buro_kare.gd ile aynı kameralar
const A := {
	"oyuncu": [Vector3(0.0, 1.62, 1.2), Vector3(0.1, 1.15, 4.6), 75.0],
	"giris": [Vector3(-0.35, 1.62, 0.25), Vector3(0.5, 1.05, 4.8), 75.0],
	"pencere": [Vector3(-1.6, 1.62, 1.7), Vector3(3.0, 1.35, 3.1), 75.0],
	"dolap": [Vector3(1.3, 1.62, 1.6), Vector3(-2.9, 1.1, 3.4), 75.0],
	"masa": [Vector3(-0.35, 1.62, 3.0), Vector3(0.15, 0.8, 4.35), 62.0],
	"geri": [Vector3(-1.9, 1.62, 5.4), Vector3(0.9, 1.0, 0.0), 75.0],
	# yakın planlar (yalnız benim denetimim için)
	"y_cam_orta": [Vector3(1.9, 1.62, 3.0), Vector3(3.38, 1.62, 3.0), 75.0],
	"y_cam_sag": [Vector3(2.0, 1.62, 2.1), Vector3(3.38, 1.55, 3.7), 75.0],
	"y_cam_sol": [Vector3(2.0, 1.62, 4.0), Vector3(3.38, 1.60, 2.4), 75.0],
	"y_cam_masa": [Vector3(0.9, 1.35, 4.9), Vector3(3.38, 1.60, 2.9), 60.0],
	"y_minder": [Vector3(1.75, 1.25, 2.2), Vector3(2.75, 0.55, 3.0), 55.0],
	"y_portmanto": [Vector3(1.05, 1.45, 1.75), Vector3(2.45, 1.05, 0.45), 55.0],
	"y_perde": [Vector3(1.9, 1.45, 3.9), Vector3(2.9, 1.2, 4.75), 50.0],
	"y_boru": [Vector3(-0.45, 1.45, 3.6), Vector3(-0.75, 1.12, 4.6), 52.0],
	"y_lamba": [Vector3(-0.1, 1.25, 3.95), Vector3(-0.32, 0.98, 4.62), 50.0],
	"y_daktilo": [Vector3(0.2, 1.3, 3.7), Vector3(0.45, 0.9, 4.25), 50.0],
	"y_koltuk": [Vector3(0.2, 1.35, 5.2), Vector3(0.1, 0.8, 4.2), 62.0],
	"y_sepet": [Vector3(-0.6, 1.25, 3.4), Vector3(-0.86, 0.85, 3.98), 45.0],
	"y_takvim": [Vector3(-1.9, 1.7, 4.3), Vector3(-3.0, 1.75, 4.4), 45.0],
	"y_saat": [Vector3(-1.7, 1.75, 3.0), Vector3(-3.0, 2.05, 3.0), 50.0],
	"y_bati": [Vector3(0.6, 1.5, 3.9), Vector3(-3.0, 1.3, 3.9), 62.0],
	"y_kiris": [Vector3(-1.2, 1.7, 3.2), Vector3(-2.6, 2.95, 4.6), 55.0],
	"y_parke": [Vector3(-1.6, 1.5, 3.6), Vector3(-2.6, 0.0, 4.2), 50.0],
	"y_lambaust": [Vector3(0.0, 1.9, 1.2), Vector3(0.0, 2.68, 3.0), 36.0],
	"y_wiki": [Vector3(-0.8, 1.6, 1.4), Vector3(-3.0, 1.5, 1.0), 55.0],
	"y_yastik": [Vector3(2.0, 1.0, 2.6), Vector3(2.85, 0.7, 2.2), 45.0],
	"y_masaalti": [Vector3(0.0, 1.3, 2.6), Vector3(0.0, 0.35, 3.9), 60.0],
	"y_guney": [Vector3(0.6, 1.5, 3.2), Vector3(1.7, 1.4, 0.0), 60.0],
}
func _arg(ad: String, v: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.trim_prefix(ad + "=")
	return v
func _ready() -> void:
	var out := _arg("out", "/root/is/kare")
	DirAccess.make_dir_recursive_absolute(out)
	var b := BuroOda.new()
	b.set_script(load("res://tests/_buro2/buro_oda.gd"))
	add_child(b)
	# buro_kare.gd'deki Bureau ile aynı ortam: Look, sınıf adına bakar
	if b.env_node:
		b.env_node.set_meta("look", "office")
		Look.refresh(b.env_node)
	var n: Person = null
	if _arg("kisisiz", "0") != "1":
		n = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true, "hair": Color("3a2a1e"), "skin": Color("ecb892")})
		n.position = Bureau.NIHAT_OFFICE_POS
		add_child(n)
		n.face_toward(Bureau.SPAWN_POS)
	var gizle := _arg("gizle", "")
	if gizle != "":
		for ad in gizle.split(","):
			for q in b.find_children("M_" + ad, "", true, false):
				(q as Node3D).visible = false
	_koridor()
	if _arg("golgekal", "") != "":
		RenderingServer.positional_soft_shadow_filter_set_quality(int(_arg("golgekal", "2")) as RenderingServer.ShadowQuality)
	var c := Camera3D.new()
	add_child(c)
	c.make_current()
	# kişi duruşuna otursun: beklerken 3B çizilmez (yazılımsal GL yavaş), zaman --fixed-fps ile belirli akar
	get_viewport().disable_3d = true
	for i in int(_arg("bekle", "180")):
		await get_tree().process_frame
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	var yalniz := _arg("yalniz", "oyuncu,giris,pencere,masa,dolap,geri")
	for k: String in A:
		if not k in yalniz.split(",") and yalniz != "hepsi":
			continue
		c.fov = A[k][2]
		c.global_position = A[k][0]
		c.look_at(A[k][1])
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, k])
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


## Deneme projesinde koridor boştur (oyunda bureau.gd kurar). Kapı boşluğundan görünen: koridor.py'nin eşikten bakan pişmiş
## panoraması, koridorun iç yüzlerine (4 x 3,4 m) yansıtılır.
func _koridor() -> void:
	var yol := "res://tests/_buro2/koridor.exr"
	if not ResourceLoader.exists(yol):
		return
	var sh := Shader.new()
	sh.code = "shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
uniform sampler2D pano : filter_linear_mipmap;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(p - vec3(0.0, 1.5, -0.30));
	vec2 uv = vec2(0.5 + atan(d.x, -d.z) / TAU, acos(d.y) / PI);
	vec3 c = textureLod(pano, uv, 0.0).rgb;
	ALBEDO = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.62) * 1.15 + vec3(0.026, 0.021, 0.022);
}"
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("pano", load(yol))
	var k := BoxMesh.new()
	k.size = Vector3(4.0, 3.4, 60.0)
	var g := MeshInstance3D.new()
	g.mesh = k
	g.material_override = m
	g.position = Vector3(0, 1.7, -30.12)
	add_child(g)
