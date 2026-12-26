extends Node3D
## GÖLGE PERDESİ: iki kanatlı, pileli kapı perdesi. Ardındaki kişinin gölgesi kandille kumaşa vurur; perde iki yana toplanır, kapanır.
##   var p := GolgePerde.kur(self, yer, {"kes": cadir})      # yer: eşiğin ortası (Vector3 ya da Transform3D), perdenin yüzü +z
##   p.golge_vur(kisi)   ·   p.ac(true)   ·   p.ac(false)      # kisi geçidin içinde, perdenin ardında durur
## Ayarlar: AYAR tablosu. "kes" verilirse o modelin ağında gerçek kapı boşluğu açılır, "gecit" > 0 ise ardına loş geçit kurulur.

const AgKes := preload("res://scripts/level/ag_kes.gd")
const MekanDoku := preload("res://scripts/level/mekan_doku.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")

const AYAR := {
	"yari_en": 1.28, "alt": 0.03, "ust": 3.3,                       # açıklığın yarı eni, kumaşın alt ve üst kenarı (m)
	"kumas": "otag_tavan", "renk": Color(0.62, 0.42, 0.42), "ic_renk": Color(0.36, 0.20, 0.20),
	"pile": {"karo": 1.5, "dik": 2.2, "pile": 4.5, "derin": 0.06, "sark": 0.02, "aski": 6},
	"ic_pile": {"karo": 1.5, "dik": 2.2, "pile": 3.0, "derin": 0.05, "sark": 0.02, "aski": 5},
	"gecit": 2.6, "hali": Vector2(2.3, 1.5),                        # ardındaki geçidin derinliği (0: kurulmaz) ve halısı
	"fener": "otag_ici_fener", "isik": Color("ffb060"), "guc": 1.1,
	"kes": null, "kes_derin": 3.55,                                 # kapı boşluğu açılacak model
	"lamba": 2.0, "golge_boy": 3.5, "golge_orta": 1.12,             # kandilin perdeye uzaklığı, gölge resminin boyu ve orta yüksekliği (m)
	"parlak": Color(1.0, 0.52, 0.22), "koyu": Color(0.045, 0.012, 0.018),
	"toplu": Vector3(0.30, 1.0, 1.9), "ac_sn": 1.3, "kapa_sn": 1.5, "ses": "cloth",
}
const KAT := 1 << 13      # gölge resmi yalnız kişiyi çeker

const GOLGE_KOD := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D iz : filter_linear, repeat_disable;
uniform mat4 ters;
uniform vec3 alan;
uniform vec3 parlak;
uniform vec3 koyu;
uniform float guc = 0.0;
varying vec3 yp;
void vertex() { yp = (ters * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = vec2(0.5 - (yp.x - alan.x) / alan.z, 0.5 - (yp.y - alan.y) / alan.z);
	float ti = sin(TIME * 2.3) * 0.6 + sin(TIME * 5.9) * 0.4;      // kandil titredikçe gölge de oynar
	u = (u - vec2(0.5, 0.9)) * (1.0 - 0.012 * ti) + vec2(0.5 + 0.003 * sin(TIME * 1.7), 0.9);
	float a = 0.0;
	for (int i = -2; i <= 2; i++) for (int j = -2; j <= 2; j++) a += texture(iz, clamp(u + vec2(float(i), float(j)) * 0.0045, vec2(0.0), vec2(1.0))).a;
	a = smoothstep(0.08, 0.92, a / 25.0);
	float h = smoothstep(1.75, 0.15, distance(yp.xy, vec2(alan.x, alan.y + 0.35))) * (0.94 + 0.06 * ti);
	ALBEDO = mix(parlak, koyu, a);
	ALPHA = guc * mix(0.30 * h, 0.84, a);
}
"""

var ayar: Dictionary
var kanatlar: Array[Node3D] = []
var acik := false
var degisen_kes := false
var kesilen := 0      # kapı boşluğu açılan ağ sayısı
var _mal: ShaderMaterial


static func kur(host: Node, yer: Variant, degis := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/level/golge_perde.gd") as GDScript).new()
	n.name = "GolgePerde"
	n.ayar = AYAR.merged(degis, true)
	n.degisen_kes = degis.has("kes")
	n.transform = yer if yer is Transform3D else Transform3D(Basis.IDENTITY, yer)
	host.add_child(n)
	n._kur()
	return n


func _kur() -> void:
	var w: float = ayar["yari_en"]
	for s: float in [-1.0, 1.0]:
		var k := Node3D.new()      # kanat dış kenarından toplanır
		k.position = Vector3(s * w, 0, 0.02)
		add_child(k)
		var on := 0.035 if s > 0.0 else 0.0      # sağ kanat öne biner: arada ışık çizgisi kalmaz
		OtagHall.pileli(k, Vector3(0, 0, on), Vector3(-s * (w + 0.06), 0, on), ayar["alt"], ayar["ust"], ayar["kumas"], ayar["renk"], ayar["pile"]).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		kanatlar.append(k)
	if ayar["kes"] is Node:
		kesilen = AgKes.kutu_ac(ayar["kes"], AABB(Vector3(-w + 0.12, -1.0, -0.05 - float(ayar["kes_derin"])), Vector3(2.0 * w - 0.24, float(ayar["ust"]) + 0.84, ayar["kes_derin"])), global_transform)
	if degisen_kes and kesilen == 0:
		push_warning("GolgePerde: kapı boşluğu açılamadı (kes modeli yok ya da perdeye değmiyor)")
	if float(ayar["gecit"]) > 0.0:
		_gecit_kur(w - 0.04, float(ayar["gecit"]), float(ayar["ust"]) - 0.06)


## Perdenin ardı: yan ve arka perdeler, tavan, halı, yanan fener
func _gecit_kur(w: float, d: float, h: float) -> void:
	var ton: Color = ayar["ic_renk"]
	for s: float in [-1.0, 1.0]:
		OtagHall.pileli(self, Vector3(s * w, 0, -0.03), Vector3(s * w, 0, -d), 0.0, h, ayar["kumas"], ton, ayar["ic_pile"])
	OtagHall.pileli(self, Vector3(-w - 0.04, 0, -d + 0.05), Vector3(w + 0.04, 0, -d + 0.05), 0.0, h, ayar["kumas"], ton, ayar["ic_pile"])
	MekanDoku.zemin(self, Vector3(0, h - 0.04, -d * 0.5), Vector2(w * 2.0 + 0.22, d + 0.1), ayar["kumas"], ton, -1.0, 0.0, true)
	if ayar["hali"] != Vector2.ZERO:
		Mutfak.hali(self, Vector3(0, 0.014, -d * 0.52), 90.0, ayar["hali"])
	if String(ayar["fener"]) != "":
		GModel.koy(self, ayar["fener"], Vector3(w - 0.38, 0, -d + 0.5), 0.0, {"uyum": "boy", "boy": 1.45, "kat": "metal"})
	var l := OmniLight3D.new()
	l.position = Vector3(w - 0.74, 1.55, -d + 0.6)
	l.light_color = ayar["isik"]
	l.light_energy = ayar["guc"]
	l.omni_range = d + 0.8
	add_child(l)


## Kandilin gözünden kişinin karaltısı bir kez çekilir, kumaşa vurulur: gölge gerçek duruşundan gelir. bekle: duruş otursun (sn)
func golge_vur(kisi: Node3D, bekle := 0.9) -> void:
	if kanatlar.is_empty() or not is_instance_valid(kisi) or DisplayServer.get_name() == "headless":
		return
	if bekle > 0.0:
		await get_tree().create_timer(bekle, false).timeout
	if not is_instance_valid(kisi) or not is_inside_tree():
		return
	for v in kisi.find_children("*", "VisualInstance3D", true, false):
		(v as VisualInstance3D).layers |= KAT
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.cull_mask = KAT
	cam.environment = Environment.new()
	cam.near = 0.05
	cam.far = float(ayar["lamba"]) + 0.3
	cam.fov = rad_to_deg(2.0 * atan(float(ayar["golge_boy"]) * 0.5 / float(ayar["lamba"])))
	vp.add_child(cam)
	add_child(vp)
	var m := Vector3(to_local(kisi.global_position).x, ayar["golge_orta"], 0.02)
	cam.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), m - Vector3(0, 0, ayar["lamba"]))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var sh := Shader.new()
	sh.code = GOLGE_KOD
	_mal = ShaderMaterial.new()
	_mal.shader = sh
	_mal.set_shader_parameter("iz", vp.get_texture())
	_mal.set_shader_parameter("ters", global_transform.affine_inverse())
	_mal.set_shader_parameter("alan", Vector3(m.x, m.y, ayar["golge_boy"]))
	_mal.set_shader_parameter("parlak", ayar["parlak"])
	_mal.set_shader_parameter("koyu", ayar["koyu"])
	_mal.set_shader_parameter("guc", 0.0 if acik else 1.0)
	for k in kanatlar:
		for a in k.get_children():
			(a as MeshInstance3D).material_overlay = _mal


## Kanatlar iki yana toplanır (gölge solar) ya da kapanır (gölge geri gelir)
func ac(on: bool) -> void:
	acik = on
	Audio.sfx(ayar["ses"], -5.0, 0.7 if on else 0.8)
	var hizli := Stage.fast()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for k in kanatlar:
		tw.tween_property(k, "scale", ayar["toplu"] if on else Vector3.ONE, 0.05 if hizli else float(ayar["ac_sn" if on else "kapa_sn"]))
	if _mal:
		tw.tween_method(func(v: float) -> void: _mal.set_shader_parameter("guc", v), 1.0 if on else 0.0, 0.0 if on else 1.0, 0.05 if hizli else 0.7) \
			.set_delay(0.0 if on or hizli else 0.8)
