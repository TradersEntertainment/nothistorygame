extends RefCounted
## ŞİŞ KEBAP: yontulmuş tahta çubukta et ve soğan; pişerken birlikte kızarır.
##   var s := KebapSisi.kur(izgara, Vector3(0, 0.03, 0))      # çubuk z boyunca yatar (ucu −z), 0,8 m
##   KebapSisi.pisir([s, …], 0.0 … 1.0, 1.0)                  # pişme payı; son sayı: 1 kararmamış, 0,65 yanık
## ayar: "sebze" (ikinci parçanın rengi; hazır modeldeki yeşil halkalar bu renge döner: yeşil biber Amerika'dan geldi, 1492'den önce
## yoktur) · "cubuk" (esya/el modeli; demir şiş istenirse "" yazılır, modelin kendi demiri kalır)

const AYAR := {"sebze": Color(0.80, 0.69, 0.50), "cubuk": "kazik"}
const CIG := Color(1.0, 0.66, 0.62)
const PISMIS := Color(0.86, 0.78, 0.7)
const SH := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform vec4 renk : source_color = vec4(1.0);
uniform vec4 sebze : source_color = vec4(0.8, 0.69, 0.5, 1.0);
uniform vec2 dolu = vec2(-0.168, 0.119);
varying float boyu;
void vertex() {
	boyu = VERTEX.y;
}
void fragment() {
	if (boyu < dolu.x || boyu > dolu.y) {
		discard;
	}
	vec3 c = texture(doku, UV).rgb;
	float yesil = smoothstep(0.98, 1.12, c.g / max(c.r, 0.001));
	float isik = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, sebze.rgb * (0.62 + 2.6 * isik), yesil);
	ALBEDO = c * renk.rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
"""
static var _sh: Shader


static func kur(host: Node, yer: Vector3, p_ayar := {}) -> Node3D:
	var a := (AYAR as Dictionary).merged(p_ayar, true)
	var s := Node3D.new()
	s.name = "KebapSisi"
	host.add_child(s)
	s.position = yer
	var yat := Basis(Vector3.RIGHT, PI * 0.5)
	var cubuk := String(a["cubuk"])
	var malz: Array = []
	var et := EsyaModel.k38_el(s, "et_sisi", Transform3D(yat, Vector3.ZERO))
	if et != null:
		if _sh == null:
			_sh = Shader.new()
			_sh.code = SH
		for mi: MeshInstance3D in et.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := ShaderMaterial.new()
				m.shader = _sh
				var eski := mi.get_active_material(i) as BaseMaterial3D
				if eski:
					m.set_shader_parameter("doku", eski.albedo_texture)
				m.set_shader_parameter("sebze", a["sebze"])
				if cubuk == "":
					m.set_shader_parameter("dolu", Vector2(-9, 9))
				mi.set_surface_override_material(i, m)
				malz.append(m)
	else:
		for j in 5:
			var p := Props.ball(s, 0.027, Vector3(0, 0, -0.14 + j * 0.065), Color.WHITE, Vector3(1, 1, 1.1), 8)
			var m := StandardMaterial3D.new()
			m.set_meta("ana", Color("b4363a") if j % 2 == 0 else Color("f0e6d0"))
			p.material_override = m
			malz.append(m)
	if cubuk != "" or et == null:
		var c := Node3D.new()
		s.add_child(c)
		if cubuk == "" or EsyaModel.k38_el(c, cubuk, Transform3D(yat * Basis.from_scale(Vector3(0.4, 1.1, 0.4)), Vector3(0, 0, 0.05))) == null:
			Props.cyl(c, 0.007, 0.8, Vector3.ZERO, Color("c8a878"), Vector3(90, 0, 0), 5)
	s.set_meta("malz", malz)
	pisir([s], 0.0)
	return s


static func pisir(sisler: Array, p: float, yanik := 1.0) -> void:
	var r := CIG.lerp(PISMIS, clampf(p, 0.0, 1.0)) * yanik
	r.a = 1.0
	for s: Variant in sisler:
		if not is_instance_valid(s):
			continue
		for m: Material in s.get_meta("malz", []):
			if m is ShaderMaterial:
				(m as ShaderMaterial).set_shader_parameter("renk", r)
			else:
				(m as StandardMaterial3D).albedo_color = (m.get_meta("ana") as Color) * r
