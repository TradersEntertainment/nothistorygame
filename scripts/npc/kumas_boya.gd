extends Node
## Kadro modelinin kumaşını yeniden boyar: turuncu-kırmızı kumaş istenen renge döner; sırma, kürk, bordür, ten ve yüz aynı kalır.
## Kur: preload("res://scripts/npc/kumas_boya.gd").kur(kisi, {"doku": "fatih_Color", "renk": Color(…)})   (kişi sahneye girdikten sonra)
## Ayarlar: AYAR tablosu. Boyanan doku bir kez üretilir, aynı dokuyu giyen herkes paylaşır; kişi sahneden çıkınca asıl doku geri takılır.

const AYAR := {
	"doku": "",                                  # boyanacak dokunun dosya adının başı ("" = gövdenin bütün renk dokuları)
	"renk": Color(0.533, 0.0645, 0.0731),        # kumaşın yeni rengi (koyu kırmızı)
	"bekle": 40.0,                               # model geç giyilir: en çok bu kadar sn aranır
}
const YUVA := ["albedo_texture", "emission_texture", "shader_parameter/texture_albedo", "shader_parameter/texture_emission"]
## Maske: doygun ve kırmızıya yakın kumaş; küçük dokunuş desenleri için alt basamaklardan (4, 6) da bakılır
const SH := """shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D doku : filter_linear_mipmap, repeat_disable;
uniform vec3 renk = vec3(0.533, 0.0645, 0.0731);
float doygun(vec3 c) { float u = max(c.r, max(c.g, c.b)); return (u - min(c.r, min(c.g, c.b))) / max(u, 0.001); }
float kumas(vec3 c) {
	return smoothstep(0.56, 0.66, doygun(c)) * (1.0 - smoothstep(0.60, 0.68, c.g / max(c.r, 0.001))) * smoothstep(0.32, 0.42, c.r);
}
void fragment() {
	vec3 c = textureLod(doku, UV, 0.0).rgb;
	float gr = c.g / max(c.r, 0.001);
	float s = doygun(c);
	float zemin = (1.0 - smoothstep(0.42, 0.52, gr)) * smoothstep(0.66, 0.76, s) * smoothstep(0.30, 0.42, c.r);
	float m = max(max(kumas(textureLod(doku, UV, 4.0).rgb), kumas(textureLod(doku, UV, 6.0).rgb)), zemin);
	m *= smoothstep(0.45, 0.6, s) * smoothstep(0.12, 0.25, c.r) * (1.0 - smoothstep(0.85, 1.0, gr));
	float sirma = smoothstep(0.42, 0.66, gr) * 0.5;
	vec3 yeni = renk * vec3(0.35 + 1.01 * c.r, 0.4 + 1.3 * c.r, 0.4 + 1.3 * c.r);
	COLOR = vec4(mix(c, mix(yeni, c * vec3(0.8, 0.6, 0.5), sirma), m), 1.0);
}
"""
static var _hazir := {}      # "doku yolu|renk" → boyanmış doku
var _a := {}
var _eski: Array = []        # [malzeme, yuva, asıl doku]: malzeme bölümler arasında ortak


static func kur(kisi: Node3D, ayar := {}) -> Node:
	var n: Node = new()
	n.name = "KumasBoya"
	n._a = AYAR.merged(ayar, true)
	kisi.add_child(n)
	return n


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var t := 0.0
	while _eski.is_empty() and t < float(_a["bekle"]):
		for n: Node in get_parent().find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or not mi.has_meta("gderi"):
				continue
			for k in mi.mesh.get_surface_count():
				var m := mi.get_active_material(k)
				for ad: String in YUVA:
					var d := m.get(ad) as Texture2D if m else null
					if d and d.resource_path != "" and d.resource_path.get_file().begins_with(String(_a["doku"])):
						_eski.append([m, ad, d])
		if _eski.is_empty():
			await get_tree().create_timer(0.5, false).timeout
			t += 0.5
	for y: Array in _eski:
		var yeni: Texture2D = await _boya(y[2])
		if not is_inside_tree():
			return
		if yeni and y[0]:
			(y[0] as Material).set(y[1], yeni)


func _boya(src: Texture2D) -> Texture2D:
	var key := "%s|%s" % [src.resource_path, _a["renk"]]
	if _hazir.has(key):
		return _hazir[key]
	var vp := SubViewport.new()
	vp.size = Vector2i(src.get_size())
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = src.get_size()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SH
	sm.set_shader_parameter("doku", src)
	var c: Color = _a["renk"]
	sm.set_shader_parameter("renk", Vector3(c.r, c.g, c.b))
	r.material = sm
	vp.add_child(r)
	add_child(vp)
	for i in 2:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	vp.queue_free()
	if im == null or im.is_empty():
		return null
	im.generate_mipmaps()
	_hazir[key] = ImageTexture.create_from_image(im)
	return _hazir[key]


func _exit_tree() -> void:
	for y: Array in _eski:
		if y[0]:
			(y[0] as Material).set(y[1], y[2])
