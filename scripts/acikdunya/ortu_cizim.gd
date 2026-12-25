extends CanvasLayer
## Örtülü geçişin görünen örtüsü: çadır bezi, tahta kapı, sis, sudaki pus ya da eğilip geçilen taş söve. Siyah ekran yok.
## Arayüz: kur(tur, ek) · ciz(p, dt) p 0 açık … 1 kapalı · isik_ver(renk, hemen) · bekleme(sn) uzayan beklemede nöbetçinin
## gölgesi ve ipucu · huda_tak(hud) / sok(): bölümün karartmasının yerine geçer · temizle().
## Kurulumun ortasındaki nabızda da canlıdır: yalnız gölgelendirici değeri ve modulate değişir (ikisi de doğrudan çiziciye
## yazılır; ertelenmiş kuyruk beklemez).

const SHADER := preload("res://scripts/acikdunya/ortu.gdshader")
const TURLER := {"cadir": 0, "kapi": 1, "sis": 2, "tekne": 3, "egil": 4}
const GURULTU := "res://assets/textures/zemin_gurultu.png"
const LEKE := "res://assets/textures/desen/plaster.png"
const OTAG := "res://assets/models/g/mekan2/doku/otag_tavan.jpg"
const TAHTA := "res://assets/models/g/mekan2/doku/ahsap_doseme.jpg"
const TAS := "res://assets/textures/zemin_el/doseme.jpg"
const KETEN := Color(0.62, 0.52, 0.38)

var tur := "cadir"
var kok: Control
var _yuz: ColorRect
var _mat: ShaderMaterial
var _ipucu: Label
var _t := 0.0
var _isik := Color(1.25, 1.12, 0.92)
var _isik_hedef := Color(1.25, 1.12, 0.92)
var _golge := 0.0
var _golge_x := 0.6
var _golge_hedef := 0.0
var _golgeli := true
var _bek := 0.0
var _hud: CanvasLayer


## ek: ton (bezin rengi), doku (bez ya da tahta/taş dokusunun yolu), desenli (otağ kumaşı), baslik (1 sarık, 2 miğfer),
## golge (false: arkada kimse yok), aralik (0–1: kapının tahta araları), ipucu (false: yazı çıkmaz)
func kur(p_tur: String, ek := {}) -> void:
	tur = p_tur if TURLER.has(p_tur) else "cadir"
	layer = 119
	process_mode = Node.PROCESS_MODE_ALWAYS
	kok = Control.new()
	kok.name = "Ortu"
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kok)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("tur", TURLER[tur])
	_mat.set_shader_parameter("gurultu", load(GURULTU))
	_mat.set_shader_parameter("leke", load(LEKE))
	var d := String(ek.get("doku", ""))
	var desenli := bool(ek.get("desenli", false))
	if d == "":
		d = TAHTA if tur == "kapi" else (TAS if tur == "egil" else (OTAG if desenli else ""))
	if d != "" and ResourceLoader.exists(d):
		_mat.set_shader_parameter("doku", load(d))
		_mat.set_shader_parameter("desenli", tur == "cadir")
	var c: Color = ek.get("ton", KETEN)
	_mat.set_shader_parameter("ton", Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("baslik", int(ek.get("baslik", 1)))
	_mat.set_shader_parameter("kolon", clampf(float(ek.get("aralik", 1.0)), 0.0, 1.0))
	_golgeli = bool(ek.get("golge", true)) and tur in ["cadir", "kapi"]
	_yuz = ColorRect.new()
	_yuz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_yuz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_yuz.material = _mat
	kok.add_child(_yuz)
	if bool(ek.get("ipucu", true)):
		_ipucu_kur()
	ciz(0.0, 0.0)


## Uzun beklemede altta küçük bilgi (yükleme ekranının ipuçları). Baştan çizilir, saydam bekler: kurulumun ortasında yeni
## yazı çizilemez, yalnız saydamlığı değişir.
func _ipucu_kur() -> void:
	_ipucu = Label.new()
	_ipucu.text = TranslationServer.translate("UI_LOADTIP_%d" % (1 + randi() % LoadingScreen.TIPS))
	_ipucu.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_ipucu.offset_left = 160.0
	_ipucu.offset_right = -160.0
	_ipucu.offset_top = -120.0
	_ipucu.offset_bottom = -44.0
	_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ipucu.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_ipucu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ipucu.add_theme_font_size_override("font_size", 19)
	_ipucu.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90))
	_ipucu.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_ipucu.add_theme_constant_override("shadow_offset_y", 2)
	_ipucu.add_theme_constant_override("shadow_outline_size", 8)
	_ipucu.modulate.a = 0.0
	kok.add_child(_ipucu)


func ciz(p: float, dt: float) -> void:
	if _mat == null:
		return
	# Nabız seyrek gelir (150 ms ve üstü): uzun aralıkta zaman kısılır, bez sıçramaz
	_t += minf(dt, 0.12)
	_isik = _isik.lerp(_isik_hedef, clampf(dt * 1.6, 0.0, 1.0))
	_golge = move_toward(_golge, _golge_hedef if p > 0.99 else 0.0, dt * 0.55)
	_mat.set_shader_parameter("p", clampf(p, 0.0, 1.0))
	_mat.set_shader_parameter("t", _t)
	_mat.set_shader_parameter("isik", Vector3(_isik.r, _isik.g, _isik.b))
	_mat.set_shader_parameter("golge", _golge)
	_mat.set_shader_parameter("golge_x", _golge_x)


## Örtünün arkasındaki ışık: girilen yerinkinden çıkılacak yerinkine yumuşakça döner
func isik_ver(c: Color, hemen := false) -> void:
	_isik_hedef = c
	if hemen:
		_isik = c


func goz(v: float) -> void:
	_mat.set_shader_parameter("goz", v)


## Örtü kapalı bekliyor (sn: kapanalı beri). Çadırda nöbetçi bir süre örtünün arkasında durur, kapıda aralıklardan geçer.
func bekleme(sn: float) -> void:
	var dt := maxf(0.0, sn - _bek)
	_bek = sn
	if _golgeli:
		var tut := fposmod(sn - 1.2, 11.0)
		if sn < 1.2:
			_golge_hedef = 0.0
		elif tur == "kapi":
			_golge_hedef = 0.95 if tut < 7.0 else 0.0
			_golge_x = lerpf(-0.15, 1.15, clampf(tut / 7.0, 0.0, 1.0))
		else:
			_golge_hedef = 0.9 if tut < 7.5 else 0.0
			if tut < 0.2 and _golge < 0.05:
				_golge_x = 0.30 if int((sn - 1.2) / 11.0) % 2 == 1 else 0.68
			_golge_x += sin(_t * 0.55) * 0.004 * minf(dt, 0.12) * 8.0
	if _ipucu:
		_ipucu.modulate.a = move_toward(_ipucu.modulate.a, 0.9 if sn > 3.0 else 0.0, minf(dt, 0.25) * 1.2)


func ipucu_kapat() -> void:
	_golge_hedef = 0.0
	if _ipucu:
		var tw := _ipucu.create_tween()
		tw.tween_property(_ipucu, "modulate:a", 0.0, 0.3)


## Bölümün HUD'unda karartmanın yerine geçer: karartmanın örttüğü her şeyi örter, başlık yazısı ve menü üstünde kalır
func huda_tak(hud: CanvasLayer) -> void:
	var f: Control = hud.get("_fade")
	if f == null or kok == null:
		return
	kok.get_parent().remove_child(kok)
	hud.add_child(kok)
	hud.move_child(kok, f.get_index() + 1)
	kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud = hud


func temizle() -> void:
	if is_instance_valid(kok):
		kok.queue_free()
	kok = null
	_mat = null
