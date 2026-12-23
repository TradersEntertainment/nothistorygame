// UFUK (S3), saydam yüzey: sırttaki ağaç çizgisi (a < 0,9) ve uzak duman (a = 1). UV: x yol boyu (m) ya da duman eni (−1..1 + tohum), y 0..1.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://assets/ist3d/s3/ufuk_ortak.gdshaderinc"
varying vec3 dw;
varying vec3 yp;

void vertex() {
	yp = VERTEX;
	dw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	float d = length(dw);
	if (COLOR.a > 0.9) {
		float x = UV.x - floor((UV.x + 2.0) / 10.0 + 0.0) * 10.0, y = UV.y, t = TIME * 0.02;
		float tohum = floor((UV.x + 2.0) / 10.0);
		float k = gn(vec2(x * 1.6 + tohum * 9.0, y * 5.0 - t * 3.0)) * 0.6 + gn(vec2(x * 4.0 + tohum, y * 13.0 - t * 7.0)) * 0.4;
		float a = smoothstep(1.0, 0.15, abs(x) + (k - 0.5) * 0.7) * smoothstep(0.0, 0.05, y) * pow(1.0 - y, 1.3) * (0.45 + 0.6 * k);
		ALBEDO = puslu(topla(dog(COLOR.rgb) * ortam, dog(COLOR.rgb) * gunes * 0.5), d, 60.0, dw);
		ALPHA = a * 0.72;
	} else {
		float fx = fwidth(UV.x), fy = max(fwidth(UV.y), 1e-4);
		float yogun = (COLOR.a - 0.25) * 4.0;
		// taç dizisi: iki ölçekte yuvarlak tepe, arada boşluk
		float b1 = UV.x / 11.0, b2 = UV.x / 6.1 + 3.3;
		float t1 = sqrt(max(1.0 - pow(fract(b1) * 2.0 - 1.0, 2.0), 0.0)) * (0.35 + 0.65 * hs(vec2(floor(b1), 1.0)));
		float t2 = sqrt(max(1.0 - pow(fract(b2) * 2.0 - 1.0, 2.0), 0.0)) * (0.25 + 0.60 * hs(vec2(floor(b2), 5.0)));
		float tep = max(t1, t2), son = smoothstep(4.0, 12.0, fx);
		tep = mix(tep, 0.42, son) * smoothstep(0.42, 0.80, gn(vec2(UV.x / 120.0, 2.0)) * 0.75 + gn(vec2(UV.x / 37.0, 4.0)) * 0.25 + yogun * 0.32);
		float yap = 0.0;
		if (yapili > 0.5) {                                                 // yakın bakış (35o): taçlar birbirine geçer, kenar yaprak öbeğiyle kırılır
			float x = UV.x + 5.0 * gn(vec2(UV.x / 8.0, 21.0));
			float g1 = gn(vec2(x / 7.5, 31.0)), g2 = gn(vec2(x / 3.1, 37.0)), g3 = gn(vec2(x / 1.1, UV.y * 7.0 + 41.0));
			tep = clamp((0.30 + 0.55 * g1 + 0.30 * (g2 - 0.5) + 0.20 * (g3 - 0.5)) * smoothstep(0.10, 0.34, gn(vec2(UV.x / 23.0, 51.0))), 0.02, 1.0);
			yap = gn(vec2(x / 1.7, UV.y * 5.5 + 3.0)) * 0.6 + gn(vec2(x / 0.7, UV.y * 12.0)) * 0.4 - 0.5;
		}
		tep = 0.21 + 0.79 * tep;                                            // alt pay sırtın içinde
		float a = 1.0 - smoothstep(tep - fy, tep + fy, UV.y);
		vec3 c = dog(COLOR.rgb) * (yapili > 0.5 ? 1.0 + 0.95 * yap : 0.75 + 0.5 * hs(vec2(floor(b1), 9.0))) * (0.62 + 0.62 * clamp(UV.y / max(tep, 0.05), 0.0, 1.0));      // tepe ışıkta, dip koyu
		ALBEDO = puslu(topla(c * ortam * 0.8, c * gunes * 0.42), d, yp.y, dw);
		ALPHA = a;
	}
}
