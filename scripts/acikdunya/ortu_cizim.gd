extends CanvasLayer
## Örtülü geçişin görünen örtüsü: çadır bezi, tahta kapı, sis, sudaki pus ya da eğilip geçilen taş söve. Siyah ekran yok.
## Arayüz: kur(tur, ek) · ciz(p, dt) p 0 açık … 1 kapalı · isik_ver(renk, hemen) · bekleme(sn) uzayan beklemede nöbetçinin
## gölgesi ve ipucu · huda_tak(hud) / sok(): bölümün karartmasının yerine geçer · temizle() · oda_ver(görüntü) / oda_kaldir()
## örtünün hemen altına çadırın içi (yol_oda.gd) girer · ilerleme(0–1): 3 sn'den uzayan beklemede altta ince çizgi.
## Kurulumun ortasındaki nabızda da canlıdır: yalnız gölgelendirici değeri ve modulate değişir (ikisi de doğrudan çiziciye
## yazılır; ertelenmiş kuyruk beklemez).

const SHADER := preload("res://scripts/acikdunya/ortu.gdshader")
const TURLER := {"cadir": 0, "kapi": 1, "sis": 2, "tekne": 3, "egil": 4, "duman": 5}
const GURULTU := "res://assets/textures/zemin_gurultu.png"
const LEKE := "res://assets/textures/desen/plaster.png"
const OTAG := "res://assets/models/g/mekan2/doku/otag_tavan.jpg"
const TAHTA := "res://assets/models/g/mekan2/doku/ahsap_doseme.jpg"
const TAS := "res://assets/textures/zemin_el/doseme.jpg"
const KETEN := Color(0.62, 0.52, 0.38)
const CIZGI := "shader_type canvas_item;\nrender_mode unshaded;\nuniform float v = 0.0;\nuniform float a = 0.0;\nvoid fragment() {\n	float x = UV.x;\n	float uc = smoothstep(0.0, 0.06, x) * smoothstep(1.0, 0.94, x);\n	float dolu = smoothstep(v + 0.004, v - 0.004, x);\n	float bas = exp(-pow((x - v) * 26.0, 2.0)) * dolu;\n	float dik = 1.0 - pow(abs(UV.y * 2.0 - 1.0), 3.0);\n	COLOR = vec4(mix(vec3(0.10, 0.075, 0.05), vec3(0.86, 0.68, 0.36) + 0.35 * bas, dolu), a * uc * dik * mix(0.42, 0.95, dolu));\n}\n"

var tur := "cadir"
var kok: Control
var _yuz: ColorRect
var _mat: ShaderMaterial
var _ipucu: Label
const GUN_SN := 1.7                          # sn: örtünün arkasında bir gün
const GECE := Color(0.09, 0.12, 0.20)        # gecenin ışığı (gündüzünkinin payı)
var _gunler := 0
var _gun := Color.WHITE
var _t := 0.0
var _isik := Color(1.25, 1.12, 0.92)
var _isik_hedef := Color(1.25, 1.12, 0.92)
var _golge := 0.0
var _golge_x := 0.6
var _golge_hedef := 0.0
var _golgeli := true
var _bek := 0.0
var _hud: CanvasLayer
var _hiz := 1.0                  # bezin kıpırtısı: uzun aradan sonra durgundan başlar, beklerken yavaşlar
var _oda: TextureRect
var _cizgi: ShaderMaterial
var _cizgi_v := 0.0
var _cizgi_a := 0.0


## ek: ton (bezin rengi), doku (bez ya da tahta/taş dokusunun yolu), desenli (otağ kumaşı), baslik (1 sarık, 2 miğfer),
## kor (dumanın dibindeki ateş ışığı), golge (false: arkada kimse yok), aralik (0–1: kapının tahta araları), ipucu (false: yazı çıkmaz),
## gunler (kapıda: örtü kapalıyken geçen gün sayısı)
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
	_mat.set_shader_parameter("kor", clampf(float(ek.get("kor", 0.35)), 0.0, 1.5))
	_golgeli = bool(ek.get("golge", true)) and tur in ["cadir", "kapi"]
	_gunler = maxi(0, int(ek.get("gunler", 0)))
	_yuz = ColorRect.new()
	_yuz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_yuz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_yuz.material = _mat
	kok.add_child(_yuz)
	_cizgi_kur()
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


## İnce altın çizgi: kurulum uzarsa ne kadar kaldığı görünsün. Nabızda da yürür (yalnız gölgelendirici değeri)
func _cizgi_kur() -> void:
	var c := ColorRect.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.anchor_left = 0.36
	c.anchor_right = 0.64
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_top = -32.0
	c.offset_bottom = -28.0
	_cizgi = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = CIZGI
	_cizgi.shader = sh
	c.material = _cizgi
	kok.add_child(c)


## v: ne kadarı bitti (geri gitmez). gorun: beklemenin 3. saniyesinden sonra
func ilerleme(v: float, gorun: bool, dt: float) -> void:
	if _cizgi == null:
		return
	_cizgi_v = maxf(_cizgi_v, lerpf(_cizgi_v, clampf(v, 0.0, 1.0), clampf(dt * 4.0, 0.0, 1.0)))
	_cizgi_a = move_toward(_cizgi_a, 1.0 if gorun else 0.0, minf(dt, 0.25) * (1.6 if gorun else 3.2))
	_cizgi.set_shader_parameter("v", _cizgi_v)
	_cizgi.set_shader_parameter("a", _cizgi_a)


func oda_ver(doku: Texture2D) -> void:
	_oda = TextureRect.new()
	_oda.set_anchors_preset(Control.PRESET_FULL_RECT)
	_oda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_oda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_oda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_oda.texture = doku
	kok.add_child(_oda)
	kok.move_child(_oda, 0)


func oda_kaldir() -> void:
	if is_instance_valid(_oda):
		_oda.queue_free()
	_oda = null


func ciz(p: float, dt: float) -> void:
	if _mat == null:
		return
	# Nabız seyrek gelir (150 ms ve üstü): uzun aralıkta zaman kısılır, bez sıçramaz. Kurulum bir an durursa bez de durgundan
	# yeniden kıpırdar; beklerken esinti iyice hafifler: kısa duraklama göze batmaz
	if dt > 0.35:
		_hiz = 0.15
	_hiz = move_toward(_hiz, lerpf(1.0, 0.45, smoothstep(0.4, 2.2, _bek)) if p > 0.99 else 1.0, minf(dt, 0.12) * 1.3)
	_t += minf(dt, 0.12) * _hiz
	_isik = _isik.lerp(_isik_hedef, clampf(dt * 1.6, 0.0, 1.0))
	_golge = move_toward(_golge, _golge_hedef if p > 0.99 else 0.0, dt * 0.55)
	_mat.set_shader_parameter("p", clampf(p, 0.0, 1.0))
	_mat.set_shader_parameter("t", _t)
	if p < 0.99:
		_gun = _gun.lerp(Color.WHITE, clampf(dt * 4.0, 0.0, 1.0))
	_mat.set_shader_parameter("isik", Vector3(_isik.r * _gun.r, _isik.g * _gun.g, _isik.b * _gun.b))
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
	# Evde geçen günler: kapının aralıklarından sızan ışık her gece söner, her sabah döner
	if _gunler > 0:
		var k := clampf((sn - 0.3) / GUN_SN, 0.0, _gunler)
		_gun = GECE.lerp(Color.WHITE, smoothstep(0.12, 0.88, 0.5 + 0.5 * cos(k * TAU)))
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
		# Bölümün başlığı yazılıyorsa ipucu çekilir: ikisi ekranın aynı yerinde, üst üste biniyordu
		var h := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
		var kart: Variant = h.get("_card") if h else null
		if kart is Control and (kart as Control).get_child_count() > 0:
			_ipucu.modulate.a = 0.0


func ipucu_kapat() -> void:
	_golge_hedef = 0.0
	if _ipucu:
		var tw := _ipucu.create_tween()
		tw.tween_property(_ipucu, "modulate:a", 0.0, 0.1)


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
