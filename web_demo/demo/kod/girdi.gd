class_name Girdi
extends Node
## GİRDİ: oyuncunun bütün tuşları tek yerde. Bot da (kod/bot.gd) aynı alanları yazar; böylece sınanan yol oyuncunun yoludur.
## Ctrl hiç kullanılmaz (Ctrl+W sekmeyi kapatır). basildi("kullan"): bu karede yeni basıldı · basili("kullan"): basılı duruyor.
## FARE KİLİTLENEMEZSE (tarayıcı reddederse, sayfa başka bir sayfanın içindeyse) oyun yine oynanır: bakış imlecin yolunu izler, imleç pencerenin
## kenarına dayanınca o yana dönmeyi sürdürür. İmleç pencereden çıkınca dönme durur.

const TUS := {
	KEY_E: "kullan", KEY_ENTER: "kullan", KEY_SPACE: "gec", KEY_SHIFT: "kos", KEY_1: "sec1", KEY_2: "sec2", KEY_KP_1: "sec1", KEY_KP_2: "sec2",
	KEY_W: "ileri", KEY_UP: "ileri", KEY_S: "geri", KEY_DOWN: "geri", KEY_A: "sol", KEY_LEFT: "sol", KEY_D: "sag", KEY_RIGHT: "sag",
}
const KENAR := 0.13              # pencerenin bu kadarlık kenar şeridi döndürür
const KENAR_HIZ := 620.0         # şeridin en dışında saniyede bu kadar piksellik fare yolu
const KENAR_NISAN := 110.0       # nişan alırken çok daha ağır: namlu kaçmasın

var bot := false
var yon := Vector2.ZERO          # x: sağ, y: ileri
var bakis := Vector2.ZERO        # bu karedeki fare yolu (piksel)
var durgun := 0.0                # oyuncu kaç saniyedir hiçbir şey yapmadı (gerçek süre; oyun durunca saymaz)
var kilitsiz := false            # fare kilidi yok: kenar döndürmesi açık
var _imlec := Vector2(0.5, 0.5)  # 0..1
var _icerde := false
var _tut := {}
var _yeni := {}


func _init() -> void:
	process_priority = 1000      # herkes okuduktan sonra temizlenir


func _unhandled_input(e: InputEvent) -> void:
	if bot:
		return
	if e is InputEventMouseMotion:
		var m := (e as InputEventMouseMotion).relative
		if m != Vector2.ZERO:
			durgun = 0.0
		bakis += m.limit_length(400.0)      # kilit alınırken tarayıcının attığı tek dev sıçrama görüşü çevirmesin
		_imlec = (e as InputEventMouseMotion).position / get_viewport().get_visible_rect().size
		_icerde = true
	elif e is InputEventMouseButton:
		if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			ver("ates", e.pressed)
	elif e is InputEventKey and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		var ad: String = TUS.get(k if k != 0 else (e as InputEventKey).keycode, "")
		if ad != "":
			ver(ad, e.pressed)


func ver(ad: String, basili_mi: bool) -> void:
	if basili_mi and not _tut.get(ad, false):
		_yeni[ad] = true
	_tut[ad] = basili_mi


func basildi(ad: String) -> bool:
	return _yeni.has(ad)


## E ya da sol tık: "yap"
func yap() -> bool:
	return _yeni.has("kullan") or _yeni.has("ates")


func yap_basili() -> bool:
	return _tut.get("kullan", false) or _tut.get("ates", false)


func basili(ad: String) -> bool:
	return _tut.get(ad, false)


func birak() -> void:
	_tut.clear()
	_yeni.clear()
	bakis = Vector2.ZERO


func _notification(n: int) -> void:
	if n == NOTIFICATION_WM_WINDOW_FOCUS_OUT or n == NOTIFICATION_PAUSED:
		birak()
		_icerde = false
	elif n == NOTIFICATION_WM_MOUSE_EXIT:
		_icerde = false


## Kenar şeridinin itişi: şeridin içinden dışına doğru 0 → tam hız
func _kenar(u: float) -> float:
	return signf(u - 0.5) * clampf((absf(u - 0.5) - (0.5 - KENAR)) / KENAR, 0.0, 1.0)


func _process(d: float) -> void:
	var g := d / maxf(Engine.time_scale, 0.05)
	durgun = 0.0 if not _yeni.is_empty() or yon != Vector2.ZERO or _tut.values().has(true) or (bot and bakis != Vector2.ZERO) else durgun + g
	_yeni.clear()
	bakis = Vector2.ZERO
	if kilitsiz and _icerde and not bot:      # sonraki karede okunur
		bakis = Vector2(_kenar(_imlec.x), _kenar(_imlec.y) * 0.6) * (KENAR_NISAN if Demo.o.istek.has("nisan") else KENAR_HIZ) * minf(g, 0.05)
	if not bot:
		yon = Vector2(float(basili("sag")) - float(basili("sol")), float(basili("ileri")) - float(basili("geri")))
