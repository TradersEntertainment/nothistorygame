extends RefCounted
## Karanlık sahnede oyuncunun kolu simsiyah kütüğe dönmesin: ortam ışığı çok azken kolun ve ceketin biçimi belli olacak kadar
## açılır. Sahnenin ışığı değişmez, yalnız oyuncunun kol malzemelerine ince bir kat eklenir; aydınlık sahnede o kat yoktur.
## Kur: KolDolgu.guncelle(player) (Player saniyede dört kez çağırır; bölüm bir şey yapmaz).
## GECE: kişilerin gece dolgusunun (g_deri.gd GECE_DOLGU: dokunun kendisi hafif ışır) kola düşen eşi. Güneş ve ortam aynı eşiklerin altındaysa
## yumuşakça açılır, gün ağarınca söner: kolun kumaşı gece de yandaki kişinin giysisi gibi kendi renginde okunur.
## Ayar: sahnenin meta'sı "kol_dolgu" 0..1 (verilmezse sahnenin ortam ışığından bulunur) · aşağıdaki sabitler.

const KARANLIK := 0.015      # ortam ışığı (doğrusal parlaklık) bunun altındaysa dolgu tam
const AYDINLIK := 0.04       # bunun üstündeyse hiç
const KUMAS := 0.0115        # eklenen renksiz pay (koyu ceket ekranda yaklaşık 28/255 açılır)
const TEN := 0.012           # eklenen, kendi rengiyle
const HIZ := 0.15            # bir çağrıda en çok değişim
const GECE_GUNES := 0.35     # yere düşen güneş bunun altında ve
const GECE_ORTAM := 0.9      # ortam ışığı bunun altındaysa gece (g_deri.gd _gece ile aynı eşikler)
const GECE_DOLGU := 0.32     # g_deri.gd GECE_DOLGU
const Isik := preload("res://scripts/level/isik.gd")

const KOD := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D doku : source_color, hint_default_white, filter_linear_mipmap;
uniform vec3 renk = vec3(1.0);
uniform float kumas = 0.0;
uniform float ten = 0.0;
void fragment() {
	// Üstten ve bakandan gelen yumuşak ışık gibi: kolun yuvarlağı okunur
	float yuz = 0.25 + 0.75 * clamp(0.25 + 0.6 * NORMAL.y + 0.35 * NORMAL.z, 0.0, 1.0);
	ALBEDO = (texture(doku, UV).rgb * renk * ten + vec3(kumas)) * yuz;
}
"""

static var _golge: Shader
static var _guc := 0.0
static var _gece_guc := -1.0      # -1: daha bakılmadı (ilk bakışta hemen yerine oturur)


static func guncelle(player: Node) -> void:
	var cam: Camera3D = player.get("camera")
	if cam == null or not cam.is_inside_tree():
		return
	_gece(cam)
	var h := hedef(cam)
	if _guc == 0.0 and h == 0.0:
		return
	_guc = move_toward(_guc, h, HIZ)
	for m: Material in HandRig._malz.values():
		_kat(m as BaseMaterial3D, _guc)


static func _gece(cam: Camera3D) -> void:
	var h := gece_hedef(cam)
	_gece_guc = h if _gece_guc < 0.0 else move_toward(_gece_guc, h, HIZ)
	for m: Material in HandRig._malz.values():
		var b := m as BaseMaterial3D
		if b != null and b.has_meta("kol_gece") and not is_equal_approx(b.emission_energy_multiplier, GECE_DOLGU * _gece_guc):
			b.emission_energy_multiplier = GECE_DOLGU * _gece_guc


## 1: gece ya da güneşsiz loş yer, 0: aydınlık
static func gece_hedef(cam: Camera3D) -> float:
	var e: Environment = cam.environment if cam.environment else cam.get_world_3d().environment
	if e == null or e.ambient_light_energy >= GECE_ORTAM or Isik.ornek == null:
		return 0.0
	for n: Variant in Isik.ornek._gunesler:
		if not is_instance_valid(n):
			continue
		var g := n as DirectionalLight3D
		if g.is_inside_tree() and g.is_visible_in_tree() and g.sky_mode != DirectionalLight3D.SKY_MODE_SKY_ONLY \
				and g.light_energy * maxf(0.0, -g.global_basis.z.y) >= GECE_GUNES:
			return 0.0
	return 1.0


## Dolgunun gücü: bölümün ayarı, yoksa ortam ışığından
static func hedef(cam: Camera3D) -> float:
	var sc := cam.get_tree().current_scene
	if sc and sc.has_meta("kol_dolgu"):
		return clampf(float(sc.get_meta("kol_dolgu")), 0.0, 1.0)
	var e: Environment = cam.environment if cam.environment else cam.get_world_3d().environment
	if e == null:
		return 0.0
	var p := 1.0
	match e.ambient_light_source:
		Environment.AMBIENT_SOURCE_DISABLED:
			p = 0.0
		Environment.AMBIENT_SOURCE_COLOR:
			p = e.ambient_light_color.srgb_to_linear().get_luminance() * e.ambient_light_energy
		_:
			if e.background_mode == Environment.BG_COLOR:
				p = e.background_color.srgb_to_linear().get_luminance() * e.ambient_light_energy
	return 1.0 - smoothstep(KARANLIK, AYDINLIK, p)


static func _kat(m: BaseMaterial3D, guc: float) -> void:
	if m == null:
		return
	var k := m.next_pass as ShaderMaterial
	if m.next_pass != null and (k == null or k.shader != _golge):
		return      # başka bir işin katı var: dokunma
	if guc <= 0.0:
		m.next_pass = null
		return
	if k == null:
		if _golge == null:
			_golge = Shader.new()
			_golge.code = KOD
		k = ShaderMaterial.new()
		k.shader = _golge
		if m.albedo_texture:
			k.set_shader_parameter("doku", m.albedo_texture)
		k.set_shader_parameter("renk", Vector3(m.albedo_color.srgb_to_linear().r, m.albedo_color.srgb_to_linear().g, m.albedo_color.srgb_to_linear().b))
		m.next_pass = k
	k.set_shader_parameter("kumas", KUMAS * guc)
	k.set_shader_parameter("ten", TEN * guc)
