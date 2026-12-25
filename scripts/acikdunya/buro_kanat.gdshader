shader_type spatial;
// Asansör kanadı: açılınca kasanın içine kayar. Kasa kanattan dar olduğundan kasanın dışına taşan kısmı çizilmez.
render_mode diffuse_burley, specular_schlick_ggx;
uniform mat4 kapi_ters;              // dünyadan kapının yereline
uniform float sinir = 0.70;
varying float kx;
void vertex() { kx = (kapi_ters * MODEL_MATRIX * vec4(VERTEX, 1.0)).x; }
void fragment() {
	if (abs(kx) > sinir) discard;
	ALBEDO = COLOR.rgb;              // Compatibility: köşe rengi olduğu gibi (ofis.gd "parlak")
	ROUGHNESS = 0.32;
	SPECULAR = 0.6;
}
