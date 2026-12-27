shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float kabart_var = 0.0;
uniform vec4 renk : source_color = vec4(1.0);
uniform vec3 uv_k = vec3(1.0);
uniform vec3 uv_o = vec3(0.0);
uniform vec3 orta = vec3(0.0);      // çadırın dibi ve dikey yönü (ağın yereli): çadır uçarken de onunla döner
uniform vec3 yukari = vec3(0.0, 1.0, 0.0);
uniform float siddet = 1.0;
void vertex() {
	UV = UV * uv_k.xy + uv_o.xy;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 c = (MODEL_MATRIX * vec4(orta, 1.0)).xyz;
	vec3 u = mat3(MODEL_MATRIX) * yukari;
	float h = dot(w - c, u);
	float b = smoothstep(0.05, 0.6, h) * (1.0 - smoothstep(2.4, 3.1, h));
	float d = sin(dot(w, vec3(2.6, 1.3, 1.9)) - TIME * 10.0) * 0.6 + sin(dot(w, vec3(-1.4, 4.1, 3.3)) - TIME * 17.0) * 0.35;
	// Direkten dışa itilir: her yüz kendi yönüne itilince bezin içi dışını deliyor, dikişler açılıyordu
	vec3 dis = w - c - u * h;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (dis / max(length(dis), 0.05) * (d * 0.075 * siddet * b));
}
void fragment() {
	ALBEDO = (texture(doku, UV) * renk).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	if (kabart_var > 0.5) { NORMAL_MAP = texture(kabart, UV).rgb; }
}
