extends Node3D
## Nihat'ın odasındaki kişilerin ışığı (oda modeli açıkken). Asıl ışık sarkıt (buro_model.gd `SarkitKisi`); burada:
## pencerenin moru ve turuncusu yalnız pencereye dönük yüzde, bel üstünde ince bir kenar (sarkıtın en çok dörtte biri),
## halıdan dönen kırmızımsı dolgu ve ayak altında yumuşak temas gölgesi (duran eşyanın gölgesi pişmiş, kişininki değil).
const KATMAN := 1 << 16
const KISI := 0xFFFFFFFF ^ KATMAN
const ALAN := Rect2(-3.0, 0.0, 6.0, 6.0)      # odanın zemini (x, z)
const GOLGE := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float r = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.020, 0.010, 0.007);
	ALPHA = 0.72 * pow(1.0 - smoothstep(0.0, 1.0, r), 1.3);
}"

var _iz := {}      # Person -> MeshInstance3D
var _mal: ShaderMaterial
var _ag: QuadMesh


func kur(yeni: Array) -> void:
	for n: Node in yeni:
		if n is OmniLight3D and (n as OmniLight3D).shadow_enabled and (n as OmniLight3D).light_cull_mask == KATMAN:
			(n as OmniLight3D).shadow_blur = 4.0      # sarkıt: gerçek zamanlı gölgeyi yalnız kişi düşürür, kenarı eşyanın pişmiş gölgesi kadar yumuşak
			(n as OmniLight3D).shadow_opacity = 0.72
		if n is OmniLight3D and (n as OmniLight3D).light_cull_mask == KISI and (n as OmniLight3D).position.x > 2.0:
			(n as OmniLight3D).visible = false      # iki geniş pencere lambası gövdeyi ayağa kadar mora boyuyordu
	for e: Array in [[Vector3(3.15, 2.05, 2.35), Color("b684ff"), 0.50], [Vector3(3.15, 1.75, 3.75), Color("ff8a5c"), 0.42]]:
		var s := SpotLight3D.new()
		s.position = e[0]
		s.light_color = e[1]
		s.light_energy = e[2]
		s.spot_range = 4.6
		s.spot_attenuation = 1.0
		s.spot_angle = 26.0
		s.spot_angle_attenuation = 1.6
		s.light_specular = 0.5
		s.light_cull_mask = KISI
		add_child(s)
		s.look_at_from_position(e[0], Vector3(0.6, 2.25, 3.0))
	var d := OmniLight3D.new()
	d.position = Vector3(0.6, 0.15, 2.6)
	d.light_color = Color("e0684a")
	d.light_energy = 0.42
	d.omni_range = 3.6
	d.omni_attenuation = 0.8
	d.light_specular = 0.0
	d.light_cull_mask = KISI
	add_child(d)
	var g := Shader.new()
	g.code = GOLGE
	_mal = ShaderMaterial.new()
	_mal.shader = g
	_ag = QuadMesh.new()
	_ag.size = Vector2(0.86, 0.66)


func _process(_d: float) -> void:
	for p in _iz.keys():      # türsüz: silinmiş kişi türlü değişkene atanamaz
		if not is_instance_valid(p) or not p.is_inside_tree():
			(_iz[p] as Node).queue_free()
			_iz.erase(p)
	for p: Node in get_tree().get_nodes_in_group("persons"):
		var k := p as Node3D
		if k == null:
			continue
		var y := to_local(k.global_position)
		var var_ := k.is_visible_in_tree() and ALAN.has_point(Vector2(y.x, y.z)) and absf(y.y) < 0.12
		if var_ and not _iz.has(p):
			var m := MeshInstance3D.new()
			m.mesh = _ag
			m.material_override = _mal
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_iz[p] = m
		if _iz.has(p):
			var g := _iz[p] as MeshInstance3D
			g.visible = var_
			g.position = Vector3(y.x, 0.020, y.z)
			g.rotation = Vector3(-PI / 2.0, k.global_rotation.y - global_rotation.y, 0)
