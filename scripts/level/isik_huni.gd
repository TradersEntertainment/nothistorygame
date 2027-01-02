extends MeshInstance3D
## FENER IŞIĞININ HAVADA GÖRÜNEN HUNİSİ: kenarı, ucu ve kameraya yakın yeri erir (düz renkli saydam koni ekranı gri perde gibi kaplıyordu).
## Kurulum: Huni.kur(host, 5.1, 24.0, {"renk": Color("ffeebc")})   huni host'un yerel -y yönünde açılır; host ile döner ve gizlenir
## Ayarlar (AYAR): renk, guc (0…1), agiz (m, dar uç), yakin (m: kamera bundan yakınken görünmez → iki katında tam). class_name YOK: preload ile.

const AYAR := {"renk": Color(1.0, 0.94, 0.75), "guc": 0.34, "agiz": 0.035, "yakin": 0.8}
const GOLGE := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color;
uniform float guc;
uniform float yakin;
void fragment() {
	float u = clamp(UV.y * 2.0, 0.0, 1.0);
	float kenar = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.8);
	float boy = smoothstep(0.0, 0.03, u) * pow(1.0 - u, 1.25);
	float uzak = smoothstep(yakin, yakin * 2.0, length(VERTEX));
	ALBEDO = renk;
	ALPHA = guc * kenar * boy * uzak;
}
"""
static var _sh: Shader


## boy: huninin uzunluğu (m); aci: eksenden kenara (derece)
static func kur(host: Node3D, boy: float, aci: float, ayar := {}) -> MeshInstance3D:
	var a := AYAR.merged(ayar, true)
	var c := CylinderMesh.new()
	c.top_radius = a.agiz
	c.bottom_radius = tan(deg_to_rad(aci)) * boy
	c.height = boy
	c.radial_segments = 32
	c.rings = 6
	c.cap_top = false
	c.cap_bottom = false
	if _sh == null:
		_sh = Shader.new()
		_sh.code = GOLGE
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("renk", a.renk)
	m.set_shader_parameter("guc", a.guc)
	m.set_shader_parameter("yakin", a.yakin)
	var h := MeshInstance3D.new()
	h.name = "IsikHuni"
	h.mesh = c
	h.material_override = m
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.position = Vector3(0, -boy * 0.5, 0)
	host.add_child(h)
	return h
