extends Node
## ASCI 44: 2B gölgelendiricilerin `hint_screen_texture`'ı motorda (4.4.1, Compatibility) siyah geliyordu: ekran
## kopyasının dokusu ancak 3B sahnede ekranı okuyan bir malzeme en az bir kez çizilince kuruluyor, görünümün boyu ya da
## kenar yumuşatması değişince de siliniyor. Oyuncu bunu simsiyah "TOLGA" donma karesi (Bölüm 0), kapkara fes kenarı,
## siyah fotoğraf süzgeci ve zaman girdabı olarak görüyordu.
## Çare: etkin kameranın önüne üç kare boyunca iğne ucu kadar, saydam, ekranı okuyan bir dörtgen konur; sonra kalkar.
## Fx (autoload) her yeni kamerada ve boy değişiminde kendisi çağırır; ekranı okuyan örtüler açılırken de çağırabilir.

const KOD := """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D ekran : hint_screen_texture, filter_linear_mipmap;
void fragment() { ALBEDO = texture(ekran, SCREEN_UV).rgb; ALPHA = 0.004; }
"""
const KARE := 3

static var _malzeme: ShaderMaterial
var _iz := 0          # hazırlanan görünümün boyu + kenar yumuşatması (değişince yeniden)
var _dortgen: MeshInstance3D
var _kalan := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000


static func _malz() -> ShaderMaterial:
	if _malzeme == null:
		var sh := Shader.new()
		sh.code = KOD
		_malzeme = ShaderMaterial.new()
		_malzeme.shader = sh
	return _malzeme


func _process(_d: float) -> void:
	var vp := get_viewport()
	if vp == null or DisplayServer.get_name() == "headless":
		return
	if _dortgen != null:
		if is_instance_valid(_dortgen) and _dortgen.is_inside_tree():
			_kalan -= 1
			if _kalan > 0:
				return
			_dortgen.queue_free()
		else:
			_iz = 0            # kamera üç kare dolmadan gitti: yeni kamerada baştan
		_dortgen = null
		return
	var iz := hash([vp.size, vp.msaa_3d, vp.scaling_3d_scale, vp.use_hdr_2d, vp.get_viewport_rid()])
	if iz == _iz:
		return
	var cam := vp.get_camera_3d()
	if cam == null or not cam.is_visible_in_tree():
		return
	_iz = iz
	_kalan = KARE
	_dortgen = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.002, 0.002)
	_dortgen.mesh = q
	_dortgen.material_override = _malz()
	_dortgen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dortgen.set_meta("no_audit", true)
	cam.add_child(_dortgen)
	_dortgen.position = Vector3(0, 0, -(cam.near + 0.35))
	# kameranın gördüğü bir katmanda olsun (birinci şahıs kameraları katman maskeli)
	for i in 20:
		if cam.get_cull_mask_value(i + 1):
			_dortgen.layers = 1 << i
			break
