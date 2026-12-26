class_name Mirror
extends Node3D
## Gerçek ayna: ikinci bir kamera oyuncunun kamerasını ayna düzlemine göre yansıtıp bir SubViewport'a çizer,
## cam o görüntüyü ekran koordinatlarıyla (yatay çevrilmiş) gösterir. Tolga birinci şahısta bedensiz olduğu için
## yalnızca aynanın gördüğü katmanda bir Tolga modeli oyuncuyu izler (fes, kaftan o anki duruma göre).
## Yerel +Z aynanın baktığı yöndür; cam yerel XY düzleminde, merkezde.

const REFLECT_LAYER := 1 << 19   # yalnızca aynada görünür (Tolga'nın yansıması)
const HIDE_LAYER := 1 << 13      # aynanın arkası (duvar, çerçeve): yansımada görünmez. 18 olamaz: Player.VM_LAYER ile aynıydı, ara sahne kamerası garajın sağ duvarını çizmiyordu
const RANGE := 9.0

var size := Vector2(0.66, 1.7)
var oran := 0.5                  # yansımanın çözünürlüğü (ekranın payı); garajda 1: ayna yakından ve uzaktan net okunur
var dik := false                 # yansıma kamerası cama dik bakar, yakın düzlemi camın kendisidir: aynanın arkasındaki duvar, komşu bina görüntüye giremez
var _vp: SubViewport
var _cam: Camera3D
var _glass: MeshInstance3D
var _notifier: VisibleOnScreenNotifier3D
var _me: Person
var _me_key := ""


## pos: camın merkezi; facing: aynanın baktığı yön (yatay).
static func make(parent: Node3D, glass_size: Vector2, pos: Vector3, facing: Vector3) -> Mirror:
	var m := Mirror.new()
	m.size = glass_size
	parent.add_child(m)
	m.position = pos
	m.rotation.y = atan2(facing.x, facing.z)
	return m


## Aynanın kendi duvarını ve çerçevesini yansımadan çıkarır (düzlemin arkasında kalıp görüntüyü kapatmasın).
static func hide_from_reflection(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = HIDE_LAYER
	for c in node.get_children():
		hide_from_reflection(c)


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(480, 270)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.cull_mask = (0xFFFFF | REFLECT_LAYER) & ~HIDE_LAYER & ~(1 << 18)      # 18: Player.VM_LAYER (oyuncunun elleri)
	_vp.add_child(_cam)

	_glass = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	_glass.mesh = q
	_glass.layers = HIDE_LAYER | 1
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform bool live = false;
uniform float eski = 0.0;            // 1: yıllanmış ayna: kenarda sır dökülmesi, sağ üst köşe kırık (düşen parçanın altında tahta)
uniform bool dik = false;            // görüntü ekrana değil cama oturur
uniform vec2 boy = vec2(0.66, 1.7);
float h1(float x) { return fract(sin(x * 91.17) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 c = mix(vec3(0.10, 0.12, 0.14), vec3(0.03, 0.04, 0.05), smoothstep(0.2, 0.9, UV.y + 0.25 * UV.x));   // uzaktan: loş cam
	vec2 kay = vec2(0.0);
	vec2 p = UV * boy;
	float cizgi = 0.0;
	float kirik = 0.0;      // çatlağın bir yanında camın ışık tutan ince kenarı
	float dusuk = 0.0;
	if (eski > 0.5) {
		vec2 q = p - vec2(boy.x - 0.115, 0.150);         // darbe noktası
		float r = length(q);
		float a = atan(q.y, q.x) + 3.14159265;
		float dl = 7.0;
		float s = a / 6.2831853 * dl;
		float k = floor(s);
		float f = fract(s);
		float egri = 0.03 * sin(r * 46.0 + k * 2.1);
		float ke = min(abs(f + egri - 0.04), abs(1.0 + egri - f));
		float uzun = 0.13 + 0.30 * h1(k + 3.0);
		float cp = max(length(fwidth(p)) * 0.42, 0.0007);      // çatlak uzaktan da ince bir hat: parça parça görünmez
		cizgi = (1.0 - smoothstep(cp * 0.4, cp * 1.4, ke * r * 6.2831853 / dl)) * (1.0 - smoothstep(uzun * 0.75, uzun, r));
		float yan = min(abs(f + egri - 0.04 - cp * 1.9 / max(r * 6.2831853 / dl, 1e-3)), 1.0);
		kirik = (1.0 - smoothstep(cp * 0.5, cp * 1.5, yan * r * 6.2831853 / dl)) * (1.0 - smoothstep(uzun * 0.55, uzun * 0.9, r)) * (0.35 + 0.65 * h1(k + 5.0));
		float hal = abs(r - 0.052 - 0.010 * sin(a * 5.0));
		cizgi = max(cizgi, (1.0 - smoothstep(0.0004, 0.0013, hal)) * step(0.35, h1(k + 9.0)));
		kay = (vec2(h1(k), h1(k + 17.0)) - 0.5) * 0.005 * (1.0 - smoothstep(uzun * 0.6, uzun, r));
		float kose = (boy.x - p.x) / 0.105 + p.y / 0.135 + 0.10 * (gur(p * 60.0) - 0.5);
		dusuk = 1.0 - smoothstep(0.985, 1.0, kose);
		cizgi = max(cizgi, (1.0 - smoothstep(0.0, 0.035, abs(kose - 1.02))) * 0.9);
	}
	if (live) {
		vec2 yu = dik ? clamp(vec2(1.0 - UV.x, UV.y) + kay * 2.2, vec2(0.002), vec2(0.998)) : vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + kay;
		c = texture(reflection, yu).rgb * vec3(0.92, 0.96, 1.0);
	}
	if (eski > 0.5) {
		vec2 ek = min(p, boy - p);
		float kn = min(ek.x, ek.y);
		float px = max(length(fwidth(p)) * 0.7, 1e-5);                // bir ekran pikselinin camdaki boyu: ince gürültü uzakta söner, kenar basamaklanmaz
		float ince = mix(gur(p * 110.0), 0.5, smoothstep(0.0015, 0.005, px));
		float gen = 0.13 + px * 40.0;
		float sir = smoothstep(0.59 - gen, 0.59 + gen, gur(p * 34.0) * 0.6 + ince * 0.4 + 0.50 * (1.0 - smoothstep(0.0, 0.06, kn)) - 0.34 * smoothstep(0.015, 0.09, kn));
		c = mix(c, vec3(0.055, 0.045, 0.035) + c * 0.18, sir * 0.62);
		c = mix(c, c * 0.8 + vec3(0.035, 0.032, 0.026), smoothstep(0.35, 0.8, gur(p * vec2(5.0, 3.0))) * 0.35);      // el değmiş, tozlu
		c *= vec3(0.80, 0.86, 0.84);                                  // eski sır ışığın bir kısmını yutar, parlak yer camda patlamaz
		float pl = max(max(c.r, c.g), c.b);
		if (pl > 0.30) c *= (0.30 + 0.28 * (1.0 - exp(-(pl - 0.30) / 0.28))) / pl;
		c = c * 0.94 + vec3(0.012, 0.013, 0.012) * (0.6 + 0.8 * gur(p * vec2(9.0, 4.0)));      // tozun yaydığı oda ışığı: karanlığı yansıtırken de cam olduğu görülür
		float pah = smoothstep(0.017 - max(0.001, px), 0.017 + max(0.001, px), kn);                     // 17 mm pahlı kenar: ince parlak hat
		c = mix(c * 1.12 + 0.012, c, pah);
		c += vec3(0.10, 0.12, 0.13) * min(1.0, 0.0012 / px) * (1.0 - smoothstep(0.0, max(0.0012, px * 1.6), abs(kn - 0.017)));
		c = mix(c, vec3(0.05, 0.034, 0.022) * (0.7 + 0.6 * gur(p * vec2(20.0, 160.0))), dusuk);
		c = mix(c, c * 0.22 + vec3(0.008, 0.009, 0.009), cizgi * (1.0 - dusuk) * 0.70);
		c += vec3(0.13, 0.16, 0.16) * (kirik * (1.0 - cizgi) * (1.0 - dusuk));
		// çatlak camın içindeki gölgedir: açık çizgi cama yapışmış örümcek ağı gibi okunuyordu
	}
	// Kenarlara doğru hafif buğu
	vec2 e = abs(UV - 0.5) * 2.0;
	c *= 1.0 - 0.12 * smoothstep(0.75, 1.0, max(e.x, e.y));
	ALBEDO = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("reflection", _vp.get_texture())
	_glass.material_override = mat
	add_child(_glass)

	mat.set_shader_parameter("boy", size)

	# Yalnız aynadaki Tolga'yı aydınlatan yumuşak ışık (oda değişmez): koyu redingot loş garajda kapkara bir lekeydi
	var isik := OmniLight3D.new()
	isik.position = Vector3(0.5, 0.75, 0.75)
	isik.omni_range = 3.6
	isik.light_energy = 1.5
	isik.light_color = Color("ffe4bd")
	isik.light_cull_mask = REFLECT_LAYER
	isik.shadow_enabled = false
	add_child(isik)

	_notifier = VisibleOnScreenNotifier3D.new()
	_notifier.aabb = AABB(Vector3(-size.x / 2, -size.y / 2, -0.05), Vector3(size.x, size.y, 0.1))
	add_child(_notifier)


## Yıllanmış cam (kırık köşe, sırı dökülmüş kenar) ve istenen çözünürlük
func eskit(yeni_oran := 1.0) -> void:
	oran = yeni_oran
	dik = true
	(_glass.material_override as ShaderMaterial).set_shader_parameter("eski", 1.0)
	(_glass.material_override as ShaderMaterial).set_shader_parameter("dik", true)


func _exit_tree() -> void:
	if is_instance_valid(_me):
		_me.queue_free()


func _process(_delta: float) -> void:
	var main := get_viewport().get_camera_3d()
	var p := main.get_parent() as Player if main else null
	var n := global_transform.basis.z.normalized()
	# Oyuncunun kamerası da ara sahne/fragman kamerası da yansır; Tolga'nın yansıması yalnız kendi kamerasında kurulur
	var active := main != null and _notifier.is_on_screen() \
		and (main.global_position - global_position).dot(n) > 0.05 \
		and main.global_position.distance_to(global_position) < RANGE
	_update_me(p if p != null and main == p.camera else null, active)
	(_glass.material_override as ShaderMaterial).set_shader_parameter("live", active)
	if not active:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	main.cull_mask &= ~REFLECT_LAYER
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if dik:
		_dik_kur(main)
		return
	var full := get_viewport().get_visible_rect().size
	var want := Vector2i(maxi(64, int(full.x * oran)), maxi(64, int(full.y * oran)))
	if _vp.size != want:
		_vp.size = want

	# Kamerayı düzleme göre yansıt; aynalı taban (det -1) yerine x ekseni çevrilmiş düzgün taban,
	# görüntü de camda yatay çevrilerek okunur.
	var o := global_position
	var c := main.global_position
	var b := main.global_transform.basis.orthonormalized()
	var rx := _refl(b.x, n)
	var ry := _refl(b.y, n)
	var rz := _refl(b.z, n)
	_cam.global_transform = Transform3D(Basis(-rx, ry, rz), c - 2.0 * (c - o).dot(n) * n)
	_cam.fov = main.fov
	_cam.far = main.far
	_cam.keep_aspect = main.keep_aspect
	# Yakın düzlem: camın en yakın köşesine kadar (aradaki her şey aynanın arkasındadır)
	var fwd := -_cam.global_transform.basis.z
	var nearest := INF
	var gb := global_transform.basis
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			var corner: Vector3 = o + gb.x * (size.x * sx) + gb.y * (size.y * sy)
			nearest = minf(nearest, (corner - _cam.global_position).dot(fwd))
	_cam.near = maxf(0.05, nearest - 0.05)


## Camın çerçevesi = kameranın görüş çerçevesi (yakın düzlem camın 5 mm önü). Görüntü yalnız camı kaplar: tam ekran çizmekten ucuz ve net
func _dik_kur(main: Camera3D) -> void:
	var l := to_local(main.global_position)
	var gb := global_transform.basis.orthonormalized()
	_cam.global_transform = Transform3D(Basis(-gb.x, gb.y, -gb.z), to_global(Vector3(l.x, l.y, -l.z)))
	var yk := maxf(l.z + 0.005, 0.06)
	var k := yk / l.z
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.set_frustum(size.y * k, Vector2(l.x, -l.y) * k, yk, main.far)
	var px := get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(main.fov) * 0.5) * maxf(l.length(), 0.3)) * size.y * oran * 1.9
	var h := clampi(int(ceilf(px / 128.0)) * 128, 256, 1408)      # basamaklı: yürürken her karede yeniden boyutlanmasın
	var want := Vector2i(maxi(64, int(h * size.x / size.y)), h)
	if _vp.size != want:
		_vp.size = want


static func _refl(v: Vector3, n: Vector3) -> Vector3:
	return v - 2.0 * v.dot(n) * n


## Aynadaki Tolga: yalnızca aynanın katmanında, oyuncunun yerinde ve yönünde.
func _update_me(p: Player, active: bool) -> void:
	if not active or p == null:
		if is_instance_valid(_me):
			_me.visible = false
		return
	var key := "%s|%s|%s|%s" % [p.wears_fez(), p.wears_kaftan(), p.hand_style, p.pyjama]
	if key != _me_key or not is_instance_valid(_me):
		_me_key = key
		if is_instance_valid(_me):
			_me.queue_free()
		_me = p._me_person()
		get_parent().add_child(_me)
		_me.remove_from_group("persons")
		_set_layers(_me)
		_me_t = 0
		if not get_tree().node_added.is_connected(_ek_katman):
			get_tree().node_added.connect(_ek_katman)
		_me.set_process(true)
		# Rig bazı parçaları sonradan ekler
		get_tree().process_frame.connect(func():
			if is_instance_valid(_me):
				_set_layers(_me), CONNECT_ONE_SHOT)
	# G28: yeni karakter modeli (GDeri) kişinin ilk _process'inde sonradan eklenir; katmanı o gelince bir kez daha
	# (yoksa model oyuncunun kamerasında, başının içinde görünür)
	if not _me.has_meta("g28_katman") and _me.find_child("GDeriModel", true, false) != null:
		_me.set_meta("g28_katman", true)
		_set_layers(_me)
	# Model parçaları (yüz, saç) saniyeler sonra da takılabilir: katmanı kaçan parça oyuncunun gözünün önünde dev bir yüz oluyordu
	_me_t += 1
	if _me_t < 300 or _me_t % 20 == 0:
		_set_layers(_me)
	_me.visible = true
	_me.global_position = p.global_position
	_me.rotation.y = p.rotation.y + PI


var _me_t := 0


func _ek_katman(n: Node) -> void:
	if n is VisualInstance3D and is_instance_valid(_me) and _me.is_ancestor_of(n):
		(n as VisualInstance3D).layers = REFLECT_LAYER


static func _set_layers(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = REFLECT_LAYER
	for c in node.get_children():
		_set_layers(c)
