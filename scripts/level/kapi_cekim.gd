extends Node
## AÇIKLIĞIN İÇİNE ÇEKİLME: kamera bakılan sahnenin içine süzülür, görüntü burgaçlanır, ışık dolar; verilen işlev ekran örtülüyken çağrılır.
## Kurulur: KapiCekim.kur(host, sahne, bitince, {ayar}) — sahne: içine girilecek Node3D, +z'si bakana dönük. Oyuncuyu ve arayüzü kendisi
##   dondurur, sonunda geri verir (oyuncu "player", arayüz "hud" grubundan). Sonu beklenecekse: await KapiCekim.kur(…).bitti
## Ayarlar: AYAR tablosu (süre sn, yer sahnenin yerel ekseninde metre). Sahnede "goz" damgası (Vector3) varsa göz oraya oturur:
##   kabartma dioramalar yalnız o noktadan bozulmadan görünür. "geri": false → örtü ve kamera birak() çağrılana dek kalır.

signal bitti

const AYAR := {
	"goz": Vector3(0.0, 0.91, 1.45), "hedef": Vector3(0.0, 0.30, 0.05), "fov": 62.0,
	"yaklas": 1.1, "bekle": 0.45, "cek": 1.7, "acilis": 0.9,      # göze oturma, tutulma, içeri çekilme, örtünün açılması
	"dal": 0.60, "nefes": 9.0, "fov_son": 20.0,      # yolun ne kadarı yürünür, çekilmeden önce açılan açı, dipteki açı
	"burgac": 1.0, "ortu": Color("f6ead0"), "ses": "whoosh_fly", "ses_db": -7.0, "ses_perde": 0.55, "geri": true}

const ORTU := """shader_type canvas_item;
uniform sampler2D ekran : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 merkez = vec2(0.5);
uniform float guc = 0.0;
uniform float oran = 1.78;
uniform float dolu = 0.0;
uniform vec4 renk : source_color = vec4(1.0);
void fragment() {
	vec2 d = (SCREEN_UV - merkez) * vec2(oran, 1.0);
	float r = length(d);
	float a = guc * guc * 1.5 * smoothstep(0.05, 0.75, r);      // ortası sakin kalır, kenarlar döner
	d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float k = 1.0 - guc * 0.32 * smoothstep(0.02, 0.6, r) * float(i) / 11.0;
		c += textureLod(ekran, merkez + d * k / vec2(oran, 1.0), 0.0).rgb;
	}
	c /= 12.0;
	c *= 1.0 - guc * 0.55 * smoothstep(0.25, 0.95, r);
	c += renk.rgb * guc * guc * 0.35 * (1.0 - smoothstep(0.0, 0.35, r));
	COLOR = vec4(mix(c, renk.rgb, dolu), 1.0);
}
"""

var _a: Dictionary
var _sahne: Node3D
var _bitince: Callable
var _kam: Camera3D
var _eski: Camera3D
var _bas: Transform3D
var _bas_fov := 70.0
var _m: ShaderMaterial
var _katman: CanvasLayer
var _pl: Node
var _donuk := false
var _hud: Node
var _sinema := false
var _t := 0.0
var _hiz := 1.0
var _cagrildi := false
var _birak := false
var _ses := false


static func kur(host: Node, sahne: Node3D, bitince: Callable, ayar := {}) -> Node:
	var n: Node = (load("res://scripts/level/kapi_cekim.gd") as GDScript).new()
	n._a = AYAR.duplicate()
	if sahne.has_meta("goz"):
		n._a["goz"] = sahne.get_meta("goz")
	n._a.merge(ayar, true)
	n._sahne = sahne
	n._bitince = bitince
	host.add_child(n)
	return n


## "geri": false ile kurulduysa: örtü şimdi açılır, kamera ve oyuncu geri verilir
func birak() -> void:
	_birak = true


func _ready() -> void:
	_eski = get_viewport().get_camera_3d()
	_hiz = 2.5 if GameState.autotest else 1.0
	_kam = Camera3D.new()
	add_child(_kam)
	if _eski:
		_bas = _eski.global_transform
		_bas_fov = _eski.fov
		_kam.near = minf(_eski.near, 0.05)
		_kam.far = _eski.far
		_kam.cull_mask = _eski.cull_mask
		_kam.environment = _eski.environment
		_kam.attributes = _eski.attributes
	else:
		_bas = _goz()
	_kam.global_transform = _bas
	_kam.fov = _bas_fov
	_kam.make_current()
	_pl = get_tree().get_first_node_in_group("player")
	if _pl and "frozen" in _pl:
		_donuk = _pl.frozen
		_pl.frozen = true
		if "velocity" in _pl:
			_pl.velocity = Vector3.ZERO
	_hud = get_tree().get_first_node_in_group("hud")
	if _hud and _hud.has_method("set_cinematic"):
		_sinema = _hud.cinematic
		_hud.set_cinematic(true)
	_katman = CanvasLayer.new()
	_katman.layer = 90
	add_child(_katman)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = ORTU
	_m = ShaderMaterial.new()
	_m.shader = sh
	_m.set_shader_parameter("renk", _a["ortu"])
	r.material = _m
	_katman.add_child(r)
	_katman.visible = false


func _goz() -> Transform3D:
	var g := _sahne.to_global(_a["goz"])
	return Transform3D(Basis.looking_at(_sahne.to_global(_a["hedef"]) - g, Vector3.UP), g)


func _process(dt: float) -> void:
	_t += minf(dt, 0.1) * _hiz
	var t1: float = _a["yaklas"]
	var t2: float = t1 + float(_a["bekle"])
	var t3: float = t2 + float(_a["cek"])
	if not is_instance_valid(_sahne) and not _cagrildi:
		_t = maxf(_t, t3)
	if _t < t3:
		var g := _goz()
		var fov: float = _a["fov"]
		if _t < t1:
			var u := smoothstep(0.0, 1.0, _t / t1)
			_kam.global_transform = Transform3D(Basis(_bas.basis.get_rotation_quaternion().slerp(g.basis.get_rotation_quaternion(), u)), _bas.origin.lerp(g.origin, u))
			_kam.fov = lerpf(_bas_fov, fov, u)
			return
		var b := smoothstep(0.0, 1.0, clampf((_t - t1 * 0.7) / (t2 - t1 * 0.7), 0.0, 1.0))
		var c := clampf((_t - t2) / (t3 - t2), 0.0, 1.0)
		if c > 0.0 and not _ses:
			_ses = true
			Audio.sfx(_a["ses"], _a["ses_db"], _a["ses_perde"])
		var p := pow(c, 2.4)
		g.origin = g.origin.lerp(_sahne.to_global(_a["hedef"]), p * float(_a["dal"]))
		g.basis = g.basis * Basis(Vector3.BACK, 0.10 * p * float(_a["burgac"]))
		_kam.global_transform = g
		_kam.fov = lerpf(fov + float(_a["nefes"]) * b, float(_a["fov_son"]), p)
		var ek := get_viewport().get_visible_rect().size
		_katman.visible = true
		_m.set_shader_parameter("oran", ek.x / maxf(ek.y, 1.0))
		_m.set_shader_parameter("merkez", _kam.unproject_position(_sahne.to_global(_a["hedef"])) / ek)
		_m.set_shader_parameter("guc", (0.16 * b + 0.84 * p) * float(_a["burgac"]))
		_m.set_shader_parameter("dolu", smoothstep(0.70, 0.99, c))
		return
	if not _cagrildi:
		_cagrildi = true
		_katman.visible = true
		_m.set_shader_parameter("dolu", 1.0)
		if _bitince.is_valid():
			_bitince.call()
		return
	if not (bool(_a["geri"]) or _birak):
		_t = t3
		return
	if _kam.current:
		_t = t3
		_m.set_shader_parameter("guc", 0.0)
		if is_instance_valid(_eski):
			_eski.make_current()
		else:
			_kam.current = false
		_geri_ver()
	var s := (_t - t3) / float(_a["acilis"])
	_m.set_shader_parameter("dolu", 1.0 - smoothstep(0.0, 1.0, s))
	if s >= 1.0:
		bitti.emit()
		queue_free()


func _geri_ver() -> void:
	if is_instance_valid(_pl) and "frozen" in _pl:
		_pl.frozen = _donuk
	if is_instance_valid(_hud) and _hud.has_method("set_cinematic"):
		_hud.set_cinematic(_sinema)
	_pl = null
	_hud = null


func _exit_tree() -> void:
	_geri_ver()
