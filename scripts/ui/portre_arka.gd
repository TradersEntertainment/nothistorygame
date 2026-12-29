extends MeshInstance3D
## Konuşma kartında kafanın ARKASI (ortak parça): stüdyoda çekilen konuşmacının ardına, oyun dünyasında onun gerçekten arkasında duran yeri
## koyar. Oyuncunun kendisi konuşurken dünyaya onun başından geriye bakılır; konuşan sahnede ama uzaktaysa onun başının arkasına.
## Düzlem stüdyo kamerasının çocuğudur ve kareyi tam doldurur. Dünya her karede değil, bakış değiştikçe (yoksa saniyede birkaç kez) çekilir.
## Sahnede OLMAYAN konuşmacının (telsizdeki Nihat, Hikmet) arkasına resim(yol) ile onun bulunduğu yerin hazır resmi konur; kimin nerede
## olduğu veri dosyasında: scripts/veri/telsiz_yeri.gd. Bölüm ve dönem koşulu yok. PORTREARKA0=1: eskisi (düz renkli fon)
static var ACIK := not OS.has_environment("PORTREARKA0")
const CIHAZ := ["radio", "loudspeaker"]
const UZAK := 3.4                 # m: düzlemin stüdyo kamerasına uzaklığı (kafanın arkasında)
const MERCEK := 34.0              # derece: arkanın çekildiği açı (yer tanınsın)
const ONDE := 0.3                 # m: göz başın önünde durur; oyuncunun kendi gövdesi yakın düzlemin gerisinde kalır
const YAKIN := 0.42
const DURGUN := 9                 # kare: bakış değişmiyorken yenileme aralığı
const OYNAK := 2
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D arka : source_color, filter_linear, repeat_disable;
// Dünya karesi zaten ton eşlemesinden geçti; stüdyonunki (Filmic) ikinci kez karartmasın diye tersi alınır
const float KA = 0.88; const float KB = 0.6; const float KC = 0.1; const float KD = 0.2; const float KE = 0.01; const float KF = 0.3;
float ileri(float x) { return (x * (KA * x + KC * KB) + KD * KE) / (x * (KA * x + KB) + KD * KF) - KE / KF; }
vec3 ters(vec3 y) {
	vec3 k = min(y, vec3(0.97)) * ileri(1.0) + KE / KF;
	vec3 a = KA * (1.0 - k);
	vec3 b = KB * (KC - k);
	vec3 c = KD * (KE - KF * k);
	return (-b + sqrt(max(b * b - 4.0 * a * c, vec3(0.0)))) / (2.0 * a);
}
void fragment() {
	vec3 r = texture(arka, vec2(UV.x, UV.y)).rgb;
	float v = smoothstep(0.85, 0.3, length(UV - vec2(0.5, 0.46)));
	ALBEDO = ters(r * mix(0.62, 0.94, v));
}
"""
static var _kod: Shader

var _vp: SubViewport
var _kam: Camera3D
var _ana: Viewport
var _kisi: Node3D
var _say := 0
var _son := Transform3D.IDENTITY


func kur(mercek: float) -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(224, 224)
	_vp.own_world_3d = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_kam = Camera3D.new()
	_kam.fov = MERCEK
	_kam.near = YAKIN
	_kam.far = 400.0
	_kam.cull_mask = LivePortrait.KATMAN      # oyuncunun elleri ve aynadaki yansıması arkada görünmesin
	_vp.add_child(_kam)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0 * UZAK * tan(deg_to_rad(mercek * 0.5)) * 1.01
	mesh = q
	position = Vector3(0, 0, -UZAK)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _kod == null:
		_kod = Shader.new()
		_kod.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _kod
	material_override = m
	visible = false


## true: arka hazır
func ac(ana: Viewport, kisi: Node3D = null) -> bool:
	if not ACIK or ana == null or ana.get_camera_3d() == null:
		return false
	_ana = ana
	_kisi = kisi
	_vp.world_3d = ana.world_3d
	visible = true
	# ağaca girdikten sonra bağlanır: _init sırasında alınan dokunun kimliği boştu (fon bembeyaz kalıyordu)
	(material_override as ShaderMaterial).set_shader_parameter("arka", _vp.get_texture())
	_cek(_bakis())
	return true


## Hazır resim: konuşan bu sahnede değil, arkasında kendi yeri görünür. true: arka hazır
func resim(yol: String) -> bool:
	var d := load(yol) as Texture2D if ACIK and ResourceLoader.exists(yol) else null
	if d == null:
		return false
	_ana = null
	_kisi = null
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	(material_override as ShaderMaterial).set_shader_parameter("arka", d)
	visible = true
	return true


func kapat() -> void:
	visible = false
	_ana = null
	_kisi = null
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func surdur() -> void:
	if not visible or _ana == null or _ana.get_camera_3d() == null:
		return
	_say += 1
	var t := _bakis()
	var oynadi := t.origin.distance_to(_son.origin) > 0.02 or t.basis.z.angle_to(_son.basis.z) > 0.01
	if _say >= (OYNAK if oynadi else DURGUN):
		_cek(t)


func _cek(t: Transform3D) -> void:
	_say = 0
	_son = t
	_kam.global_transform = t
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Konuşanın yüzüne bakan göz: başının biraz önünde, geriye bakar
func _bakis() -> Transform3D:
	var bas: Vector3
	var on: Vector3
	if _kisi != null and is_instance_valid(_kisi) and _kisi.is_inside_tree():
		bas = LivePortrait.head_of(_kisi)
		on = _kisi.global_basis.z
	else:
		var c := _ana.get_camera_3d()
		bas = c.global_position
		on = -c.global_basis.z
	on.y = 0.0
	on = on.normalized() if on.length() > 0.05 else Vector3.FORWARD
	return Transform3D(Basis.looking_at(-on, Vector3.UP), bas + on * ONDE)
