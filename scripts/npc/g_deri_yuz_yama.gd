extends RefCounted
## G35 AĞIZ YAMASI sürücüsü: tools/agiz35/yama.py'nin Blender'da modellediği ağız (GLB'de ayrı düğüm "Agiz35": dudaklar,
## dişler, dil, ağız boşluğu, bıyık). Ağız şekilleri karışım şeklidir (blend shape, g_deri_yuz_yama_veri.gd SIRA); çenenin
## inişi Jaw kemiğinden gelir. Malzeme: yamanın kendi dokusu, yüzün toon ışığıyla aynı ayar; ağız içi ve diş aydınlığı
## şekle göre (IC / DIS). Yamalı modelde eski uzak-ağız gölgelendiricisi (g_deri_yuz.gd uzak_malz) kullanılmaz.

const Veri := preload("res://scripts/npc/g_deri_yuz_yama_veri.gd")
const DUGUM := "Agiz35"

const KOD := """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon, shadows_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float specular = 0.2;
uniform float roughness = 0.9;
uniform float rim = 0.12;
uniform float rim_tint = 0.5;
uniform vec4 emission : source_color = vec4(1.0);
uniform float emission_energy = 0.0;
uniform float agiz_ic = 1.0;
uniform float agiz_dis = 1.0;
uniform float ic_isik = 0.72;
uniform float ic_taban = 0.10;

void fragment() {
	// UV2.x: 1 deri/dudak/bıyık, 0 ağız içi; UV2.y: diş payı
	vec3 c = texture(texture_albedo, UV).rgb * albedo.rgb;
	float ic = 1.0 - clamp(UV2.x, 0.0, 1.0);
	float dis = clamp(UV2.y, 0.0, 1.0);
	c *= mix(1.0, mix(agiz_ic, agiz_dis, dis), ic);
	ALBEDO = c * mix(1.0, ic_isik, ic);
	METALLIC = 0.0;
	SPECULAR = specular;
	ROUGHNESS = roughness;
	RIM = rim * (1.0 - ic);
	RIM_TINT = rim_tint;
	EMISSION = c * (ic_taban * ic) + emission.rgb * c * emission_energy * (1.0 - 0.6 * ic);
}
"""
static var _sh: Shader


static func mi_mi(n: Node) -> bool:
	return n is MeshInstance3D and str(n.name).begins_with(DUGUM)


## Yamanın malzemesi: yüz malzemesinin (toon) ayarları + yamanın kendi dokusu
static func malzeme(bm: BaseMaterial3D) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = KOD
	var sm := ShaderMaterial.new()
	sm.shader = _sh
	sm.set_shader_parameter("albedo", bm.albedo_color)
	sm.set_shader_parameter("texture_albedo", bm.albedo_texture)
	sm.set_shader_parameter("specular", bm.metallic_specular)
	sm.set_shader_parameter("roughness", bm.roughness)
	sm.set_shader_parameter("rim", bm.rim if bm.rim_enabled else 0.0)
	sm.set_shader_parameter("rim_tint", bm.rim_tint)
	if bm.emission_enabled:
		sm.set_shader_parameter("emission", bm.emission)
		sm.set_shader_parameter("emission_energy", bm.emission_energy_multiplier)
	return sm
