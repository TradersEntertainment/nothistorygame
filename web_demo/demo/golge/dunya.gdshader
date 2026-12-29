shader_type spatial;
render_mode cull_back;
// Tek ortak malzeme (eldeki eşya, kol, düşen taş, gülle, kırıntı): doku × köşe rengi × ton. Işığı pişmiş setinkiyle aynı (isik.gdshaderinc),
// aynı kod = tarayıcıda tek derleme.
#include "res://pismis/golge/isik.gdshaderinc"
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ton = vec3(1.0);      // köşe rengi 0,5 olan ağlarda 2,0
uniform float doygun = 1.0;
uniform float ten = 0.0;           // 1: insan teni (gölge yüzü dolgulu, bak: is_tendolgu)
varying vec3 is_l;
varying float isg_s;
void fragment() {
	vec3 t = texture(doku, UV).rgb * COLOR.rgb * ton;
	t = mix(vec3(dot(t, vec3(0.3, 0.59, 0.11))), t, doygun);
	ALBEDO = is_yuzey(mix(is_toprak(t), t, ten), 0.0, is_t0.w * mix(1.0, 0.55, ten));
	ROUGHNESS = 0.85;
	SPECULAR = 0.1;
	METALLIC = 0.0;
	float ny = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	vec3 e = mix(is_alt.rgb, is_ust.rgb, 0.5 + 0.5 * ny) * mix(vec3(1.0), is_ust.w * is_tendolgu(t), ten * is_tenmi(t, true));
	e += is_nokta((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	IRRADIANCE = vec4(e, 1.0);
	RADIANCE = vec4(vec3(0.004), 1.0);
	is_l = dog(ALBEDO) * e;
	isg_s = is_sispay(length(VERTEX));
}
void light() {
	vec3 e = LIGHT_COLOR * (ATTENUATION / IS_PI);
	if (LIGHT_IS_DIRECTIONAL) e *= is_gun.rgb; else e = is_doy(is_lamba(e) * is_havuz(ATTENUATION));
	vec3 y = e * max((dot(NORMAL, LIGHT) + 0.16 * ten) / (1.0 + 0.16 * ten), 0.0);
	if (SPECULAR_LIGHT.x > 0.0) {
		DIFFUSE_LIGHT += y;
	} else {
		vec3 g = ALBEDO * y;
		if (g.r + g.g + g.b > 1e-5) SPECULAR_LIGHT += is_ekle(is_l, g, isg_s);
	}
}
