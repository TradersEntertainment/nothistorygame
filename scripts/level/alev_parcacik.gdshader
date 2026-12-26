shader_type spatial;
// ASCI 44: kare dizili alev parçacığı. Alev düzlemi surun ya da yerin içine girince bıçakla kesilmiş gibi duruyordu:
// derinliği `on` metre kameraya yakın yazılır (ekrandaki yeri ve boyu değişmez), kesişme görünmez.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
uniform int sutun = 8;
uniform int satir = 8;
uniform float on = 1.6;
uniform float zemin = -100000.0;      // yere girdiği yerde eriyerek biter (cetvelle kesilmiş gibi duruyordu)
uniform float erime = 0.6;
varying float wy;

void vertex() {
	mat4 d = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float a = INSTANCE_CUSTOM.x;
	d = d * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	mat4 mv = VIEW_MATRIX * d * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = mv;
	wy = (INV_VIEW_MATRIX * mv * vec4(VERTEX, 1.0)).y;
	float top = float(sutun * satir);
	float k = clamp(floor(INSTANCE_CUSTOM.z * top), 0.0, top - 1.0);
	UV = (UV + vec2(mod(k, float(sutun)), floor((k + 0.5) / float(sutun)))) / vec2(float(sutun), float(satir));
	vec4 g = mv * vec4(VERTEX, 1.0);
	vec4 c = PROJECTION_MATRIX * g;
	vec4 y = PROJECTION_MATRIX * vec4(g.xy, min(g.z + on, -0.12), 1.0);
	POSITION = vec4(c.xy, y.z / y.w * c.w, c.w);
}

void fragment() {
	vec4 t = texture(doku, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a * COLOR.a * smoothstep(zemin, zemin + erime, wy);
}
