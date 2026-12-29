class_name Girdi
extends Node
## GİRDİ: oyuncunun bütün tuşları tek yerde. Bot da (kod/bot.gd) aynı alanları yazar; böylece sınanan yol oyuncunun yoludur.
## Ctrl hiç kullanılmaz (Ctrl+W sekmeyi kapatır). basildi("kullan"): bu karede yeni basıldı · basili("kullan"): basılı duruyor.

const TUS := {
	KEY_E: "kullan", KEY_ENTER: "kullan", KEY_SPACE: "gec", KEY_SHIFT: "kos", KEY_1: "sec1", KEY_2: "sec2", KEY_KP_1: "sec1", KEY_KP_2: "sec2",
	KEY_W: "ileri", KEY_UP: "ileri", KEY_S: "geri", KEY_DOWN: "geri", KEY_A: "sol", KEY_LEFT: "sol", KEY_D: "sag", KEY_RIGHT: "sag",
}

var bot := false
var yon := Vector2.ZERO          # x: sağ, y: ileri
var bakis := Vector2.ZERO        # bu karedeki fare yolu (piksel)
var _tut := {}
var _yeni := {}


func _init() -> void:
	process_priority = 1000      # herkes okuduktan sonra temizlenir


func _unhandled_input(e: InputEvent) -> void:
	if bot:
		return
	if e is InputEventMouseMotion:
		var m := (e as InputEventMouseMotion).relative
		bakis += m.limit_length(400.0)      # kilit alınırken tarayıcının attığı tek dev sıçrama görüşü çevirmesin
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


func _process(_d: float) -> void:
	_yeni.clear()
	bakis = Vector2.ZERO
	if not bot:
		yon = Vector2(float(basili("sag")) - float(basili("sol")), float(basili("ileri")) - float(basili("geri")))
