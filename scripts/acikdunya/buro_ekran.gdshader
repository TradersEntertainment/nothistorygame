shader_type canvas_item;
render_mode unshaded;
// Yolculuk sürerken kabinin ekranı kaplayan görüntüsü. sars ve isik betikten gelir: kurulumun ortasındaki nabızda da canlı kalır.
uniform vec2 sars = vec2(0.0);
uniform float isik = 1.0;
uniform float ton = 0.0;             // 0 sütlü lamba, 1 camgöbeği (kabin yolda)
void fragment() {
	vec2 u = (UV - 0.5) * 0.985 + 0.5 + sars;
	vec3 c = texture(TEXTURE, u).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, mix(vec3(l), c, 0.45) * vec3(0.62, 1.10, 1.16), ton * 0.75) * isik;
	vec2 e = (UV - 0.5) * vec2(1.0, 0.85);
	c *= 1.0 - 0.45 * ton * smoothstep(0.30, 0.75, length(e));
	COLOR = vec4(c, COLOR.a);
}
