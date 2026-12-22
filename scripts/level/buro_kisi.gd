extends Node3D
## Nihat'ın odasındaki kişilerin ışığı (oda modeli açıkken). Asıl ışık sarkıt (buro_model.gd `SarkitKisi`); burada:
## pencerenin moru ve turuncusu yalnız pencereye dönük yüzde, bel üstünde ince bir kenar (sarkıtın en çok dörtte biri),
## halıdan dönen kırmızımsı dolgu, her ayağın altında temas gölgesi ve sarkıttan uzağa uzanan yumuşak gölge (duran eşyanın
## gölgesi pişmiş; kişinin gerçek zamanlı gölgesi bıçak gibi kesildiğinden soluk bırakılır, asıl koyuyu bu taşır).
const KATMAN := 1 << 16
const KISI := 0xFFFFFFFF ^ KATMAN
const ALAN := Rect2(-3.0, 0.0, 6.0, 6.0)      # odanın zemini (x, z)
const GOLGE := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float guc = 0.7;
uniform bool uzun = false;
void fragment() {
	ALBEDO = vec3(0.030, 0.012, 0.008);
	float a;
	if (uzun) {      // ayaktan (v = 0) lambanın tersine: uzadıkça genişler, solar
		float w = mix(0.40, 0.95, UV.y);
		float x = abs(UV.x * 2.0 - 1.0) / w;
		a = pow(1.0 - smoothstep(0.15, 1.0, x), 1.2) * pow(1.0 - UV.y, 1.1) * smoothstep(0.0, 0.10, UV.y);
	} else {
		a = pow(1.0 - smoothstep(0.0, 1.0, length((UV - vec2(0.5)) * 2.0)), 1.3);
	}
	ALPHA = guc * a;
}"
const LAMBA := Vector2(0.0, 3.0)      # sarkıtın yerdeki izi (x, z)
const AYAK := Vector3(0.0, -0.060, 0.070)      # bilek uzayında ayağın ortası
const UZUN := 1.35      # yumuşak gölgenin boyu

var _iz := {}      # Person -> [gövde, sol ayak, sağ ayak, uzun gölge]
var _sh: Shader


func kur(yeni: Array) -> void:
	for n: Node in yeni:
		if n is OmniLight3D and (n as OmniLight3D).shadow_enabled and (n as OmniLight3D).light_cull_mask == KATMAN:
			(n as OmniLight3D).shadow_blur = 4.0      # sarkıt: gerçek zamanlı gölgeyi yalnız kişi düşürür, kenarı eşyanın pişmiş gölgesi kadar yumuşak
			(n as OmniLight3D).shadow_opacity = 0.40
		if n is OmniLight3D and (n as OmniLight3D).light_cull_mask == KISI:
			var o := n as OmniLight3D
			if o.position.x > 2.0:
				o.visible = false      # iki geniş pencere lambası gövdeyi ayağa kadar mora boyuyordu
			else:      # sarkıtın kişi payı: kumaş nötr griye kaçıyordu, oda kadar ılık ve biraz güçlü
				o.light_color = Color("ffa552")
				o.light_energy *= 1.18
	for e: Array in [[Vector3(3.15, 2.05, 2.35), Color("a070ff"), 0.95], [Vector3(3.15, 1.75, 3.75), Color("ff7a90"), 0.70]]:
		var s := SpotLight3D.new()
		s.position = e[0]
		s.light_color = e[1]
		s.light_energy = e[2]
		s.spot_range = 4.6
		s.spot_attenuation = 1.0
		s.spot_angle = 24.0
		s.spot_angle_attenuation = 1.6
		s.light_specular = 0.5
		s.light_cull_mask = KISI
		add_child(s)
		s.look_at_from_position(e[0], Vector3(0.9, 1.62, 3.2))
	var d := OmniLight3D.new()
	d.position = Vector3(0.6, 0.15, 2.6)
	d.light_color = Color("e0684a")
	d.light_energy = 0.42
	d.omni_range = 3.6
	d.omni_attenuation = 0.8
	d.light_specular = 0.0
	d.light_cull_mask = KISI
	add_child(d)
	_sh = Shader.new()
	_sh.code = GOLGE


func _leke(boy: Vector2, guc: float, uzun: bool) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = boy
	var ml := ShaderMaterial.new()
	ml.shader = _sh
	ml.set_shader_parameter("guc", guc)
	ml.set_shader_parameter("uzun", uzun)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = ml
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _process(_d: float) -> void:
	for p in _iz.keys():      # türsüz: silinmiş kişi türlü değişkene atanamaz
		if not is_instance_valid(p) or not p.is_inside_tree():
			for m: Node in _iz[p]:
				m.queue_free()
			_iz.erase(p)
	for p: Node in get_tree().get_nodes_in_group("persons"):
		var k := p as Node3D
		if k == null:
			continue
		var y := to_local(k.global_position)
		var var_ := k.is_visible_in_tree() and ALAN.has_point(Vector2(y.x, y.z)) and absf(y.y) < 0.12
		if var_ and not _iz.has(p):
			_iz[p] = [_leke(Vector2(0.92, 0.70), 0.50, false), _leke(Vector2(0.27, 0.46), 0.86, false), _leke(Vector2(0.27, 0.46), 0.86, false), _leke(Vector2(0.95, UZUN), 0.62, true)]
		if not _iz.has(p):
			continue
		var iz: Array = _iz[p]
		var ry := k.global_rotation.y - global_rotation.y
		for i in 4:
			(iz[i] as Node3D).visible = var_
		if not var_:
			continue
		_koy(iz[0], Vector3(y.x, 0.0195, y.z), ry)
		for i in 2:
			var diz := p.get("_knee_l" if i == 0 else "_knee_r") as Node3D
			if diz and diz.has_node("Ankle"):
				diz = diz.get_node("Ankle") as Node3D
			var m := iz[1 + i] as MeshInstance3D
			if diz == null or not diz.is_inside_tree():
				m.visible = false
				continue
			var a := to_local(diz.global_transform * AYAK)
			_koy(m, Vector3(a.x, 0.0205 + 0.0005 * i, a.z), ry)
			# havalanan ayağın gölgesi açılır ve solar
			(m.material_override as ShaderMaterial).set_shader_parameter("guc", 0.86 * (1.0 - smoothstep(0.03, 0.20, a.y)))
		var yon := Vector2(y.x, y.z) - LAMBA
		var uz := yon.length()
		yon = yon / uz if uz > 0.05 else Vector2(0, 1)
		var u := iz[3] as MeshInstance3D
		# dörtgenin v ekseni (yerel -y) lambadan uzağa bakar
		_koy(u, Vector3(y.x + yon.x * (UZUN * 0.5 - 0.10), 0.0185, y.z + yon.y * (UZUN * 0.5 - 0.10)), atan2(yon.x, yon.y))
		(u.material_override as ShaderMaterial).set_shader_parameter("guc", 0.62 * smoothstep(0.1, 1.1, uz))


func _koy(m: Node3D, yer: Vector3, ry: float) -> void:
	m.position = yer
	m.rotation = Vector3(-PI / 2.0, ry, 0)
