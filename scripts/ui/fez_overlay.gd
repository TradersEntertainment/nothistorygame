class_name FezOverlay
extends Control
## Birinci şahıs şapka görünümü: ekranın üst kenarında fesin keçe ağzı ve ipek püskülü; Nihat oynanırken fötrün siperi.
## Çizimler Blender'dan (docs/_ajan/blender/fes/fes_ciz.py): oyunun 70 derecelik gözünden, 1280x720 düzeninde iki kat
## çözünürlükte. Parlaklık ve renk sahneden gelir: gölgelendirici ekranın bulanık kademesini okur (gecede koyulaşır, meşalenin
## yandığı taraf aydınlanır). Eskiden düz renk çokgendi (kenarı tırtıklı kırmızı bir tente gibi duruyordu).

const FES := preload("res://assets/art/fes/fes_kenar.png")
const FOTR := preload("res://assets/art/fes/fotr_siper.png")
const PUSKUL := preload("res://assets/art/fes/puskul.png")
const UST := 110.0            # çizimde ekranın üst kenarı bu satırda (720'lik düzende); üstü fes kayınca görünür
const PUSKUL_BOY := 172.0
const PUSKUL_EN := 43.0
const IPEK := Color(0.72, 0.7, 0.74)   # siyah ipek: açık göğün önünde griye kaçmasın
const PARCA := 14             # püskülün büküldüğü dilim sayısı

const KOD := """shader_type canvas_item;
uniform sampler2D ekran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
void fragment() {
	// COLOR burada çizimin rengi x köşe rengidir (doku ikinci kez çarpılmaz)
	vec3 genel = (textureLod(ekran, vec2(0.2, 0.45), 6.0).rgb + textureLod(ekran, vec2(0.5, 0.55), 6.0).rgb
		+ textureLod(ekran, vec2(0.8, 0.45), 6.0).rgb) / 3.0;
	vec3 yakin = textureLod(ekran, vec2(SCREEN_UV.x, 0.28), 6.0).rgb;
	vec3 isik = mix(genel, yakin, 0.4);
	float p = max(dot(isik, vec3(0.3, 0.59, 0.11)), 0.004);
	float guc = clamp(1.42 * pow(p, 0.72), 0.16, 1.16);
	COLOR.rgb *= guc * mix(vec3(1.0), isik / p, 0.45);
}
"""

var motion := 0.0      # oyuncunun yatay hızı (0..~5)
var style := "fez"     # "fez" ya da "fedora" (Nihat)
var _t := 0.0
var _swing := 0.0      # püskülün kordonu (radyan)
var _swing_v := 0.0
var _uc := 0.0         # saçağın ucu kordonu gecikerek izler
var _uc_v := 0.0
var _slip := 0.0       # yüksekten düşünce fes gözlerin üstüne kayar; Tolga bir saniyede düzeltir
var _bak := Vector2.INF
var _katman: CanvasLayer
var _yuzey: Control


## Fes kayar (0..1): kenar ekranda aşağı iner, püskül savrulur. Yalnız görsel; fes durumu değişmez.
func knock(amount := 1.0) -> void:
	_slip = maxf(_slip, clampf(amount, 0.0, 1.0))
	_swing_v += 5.0 * amount


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Kendi katmanı: ekranı okuyan gölgelendirici arayüzün (katman 10) öbür ekran etkilerinin kopyasını değiştirmesin
	_katman = CanvasLayer.new()
	_katman.layer = 8
	add_child(_katman)
	_yuzey = Control.new()
	_yuzey.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_yuzey.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_yuzey.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sh := Shader.new()
	sh.code = KOD
	var m := ShaderMaterial.new()
	m.shader = sh
	_yuzey.material = m
	_yuzey.draw.connect(_ciz)
	_katman.add_child(_yuzey)
	visibility_changed.connect(_gorunur)
	_gorunur()


func _gorunur() -> void:
	_katman.visible = is_visible_in_tree() and _kendi_gozu()


## Başın şapkası yalnız oyuncunun kendi gözünden görünür: ara sahne kamerası karşıdan bakarken ekranın üstünde siper asılı
## kalıyordu (3: Nihat'ın garaja inişi ve Hikmet'in telsize fısıltısı)
func _kendi_gozu() -> bool:
	if not is_inside_tree():
		return true
	var kam := get_viewport().get_camera_3d()
	var pl := get_tree().get_first_node_in_group("player")
	return kam == null or pl == null or pl.is_ancestor_of(kam)


func _process(delta: float) -> void:
	_gorunur()
	if not _katman.visible or delta <= 0.0:
		_bak = Vector2.INF
		return
	_t += delta
	var dt := minf(delta, 0.05)
	# Başın dönüşü püskülü geride bırakır
	var kam := get_viewport().get_camera_3d()
	if kam:
		var b := Vector2(kam.global_rotation.y, kam.global_rotation.x)
		if _bak != Vector2.INF:
			var hiz := clampf(angle_difference(_bak.x, b.x) / dt, -6.0, 6.0)
			_swing_v += (hiz * 1.1 - signf(hiz) * minf(absf(hiz), 0.15)) * dt * 6.0
		_bak = b
	# Yay ve sönüm: yürüdükçe sallanır, durunca hafifçe oynar
	var drive := sin(_t * (3.0 + motion)) * (0.05 + motion * 0.07)
	_swing_v += (drive - _swing) * 42.0 * dt
	_swing_v *= exp(-3.2 * dt)
	_swing = clampf(_swing + _swing_v * dt, -1.1, 1.1)
	_uc_v += (_swing - _uc) * 60.0 * dt
	_uc_v *= exp(-4.5 * dt)
	_uc = clampf(_uc + _uc_v * dt, -1.5, 1.5)
	if _slip > 0.0:
		_slip = maxf(0.0, _slip - delta * (0.5 if _slip > 0.6 else 1.1))
	_yuzey.queue_redraw()


func _ciz() -> void:
	var w := _yuzey.size.x
	var k := w / 1280.0
	var dy := _slip * 90.0 + sin(_t * (3.0 + motion) * 2.0) * motion * 0.35
	var dx := sin(_t * (3.0 + motion)) * motion * 0.5
	if style == "fedora":
		_yuzey.draw_texture_rect(FOTR, Rect2(dx - 8.0, dy - UST * k, w + 16.0, 180.0 * k), false)
		return
	_puskul(Vector2(w * 0.62 + dx, dy + 6.0 * k), k)
	_yuzey.draw_texture_rect(FES, Rect2(dx - 8.0, dy - UST * k, w + 16.0, 180.0 * k), false)


## Kordon ve saçak tek resim: kökünden ucuna eğilen bir şerit üstüne serilir. Kordonun başı fesin ağzının arkasındadır.
func _puskul(kok: Vector2, k: float) -> void:
	var nokta := PackedVector2Array()
	var uv := PackedVector2Array()
	var renk := PackedColorArray()
	var dizin := PackedInt32Array()
	var p := kok
	var ac := clampf(absf(_uc_v) * 0.05, 0.0, 0.3)
	for i in PARCA + 1:
		var s := float(i) / PARCA
		var a := 0.05 + lerpf(_swing, _uc + (_uc - _swing) * 0.6, smoothstep(0.45, 1.0, s))
		var yon := Vector2(sin(a), cos(a))
		if i > 0:
			p += yon * PUSKUL_BOY * k / PARCA
		var yan := Vector2(yon.y, -yon.x) * PUSKUL_EN * k * 0.5 * (1.0 + ac * smoothstep(0.7, 1.0, s))
		nokta.append(p - yan)
		nokta.append(p + yan)
		uv.append(Vector2(0.0, s))
		uv.append(Vector2(1.0, s))
		renk.append(IPEK)
		renk.append(IPEK)
		if i < PARCA:
			dizin.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	RenderingServer.canvas_item_add_triangle_array(_yuzey.get_canvas_item(), dizin, nokta, renk, uv,
		PackedInt32Array(), PackedFloat32Array(), PUSKUL.get_rid())
