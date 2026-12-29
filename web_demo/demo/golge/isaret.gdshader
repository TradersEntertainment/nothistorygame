shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, blend_mix;
// Nişan yayı, düşüş halkası, hedef işareti, yerdeki kızıl halka: düz renk, dünyanın önünde.
uniform vec4 renk : source_color = vec4(1.0, 0.82, 0.29, 1.0);
void fragment() {
	ALBEDO = renk.rgb;
	ALPHA = renk.a * COLOR.a;
	FOG = vec4(0.0);
}
