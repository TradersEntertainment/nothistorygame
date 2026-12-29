class_name Kopru
extends Node
## TARAYICI KÖPRÜSÜ: HTML kabuğuyla (kabuk/kabuk.html, window.demo) konuşur. Kabuk → oyun: basla, durdur, surdur. Oyun → kabuk: ilerle,
## hazir, bitti. Tarayıcı dışında (deneme) hemen başlar. Adres seçenekleri param("bot") ile okunur (?bot=1&adim=atis3).

signal baslat
signal durum_degisti(durdu: bool)
signal kilit_degisti(var_mi: bool)      # tarayıcı fareyi kilitledi mi (Girdi okur)

var basladi := false
var durdu := false
var _js: JavaScriptObject
var _tut: Array = []


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"):
		return
	_js = JavaScriptBridge.get_interface("demo")
	if _js == null:
		return
	for a: Array in [["basla", _basla], ["durdur", _durdur], ["surdur", _surdur], ["kare_iste", _kare_iste], ["kilit", _kilit]]:
		var c := JavaScriptBridge.create_callback(a[1])
		_tut.append(c)      # tutulmazsa toplanır, kabuk boşa seslenir
		_js[a[0]] = c


func param(ad: String, yoksa := "") -> String:
	if OS.has_feature("web"):
		var v: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search)).get('%s')||''" % ad, true)
		return String(v) if v != null and String(v) != "" else yoksa
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return yoksa


func dil() -> String:
	return String(_js["dil"]) if _js != null else param("dil", "tr")


func ilerle(oran: float, ad: String) -> void:
	if _js != null:
		_js.ilerle(oran, ad)


## Kabuğun koşut derlemesi ne kadar bitti (0..1; kabuk yoksa 1)
func derleme() -> float:
	return float(_js.derleme()) if _js != null else 1.0


## Ekran kartının sıradaki işi bitirmesini bekler (ısıtma sonunda)
func ekran_bekle() -> void:
	if _js != null:
		_js.ekran_bekle()


func hazir() -> void:
	if _js != null:
		_js.hazir()
	else:
		_basla([])


func bitti(veri: Dictionary) -> void:
	if _js != null:
		_js.bitti(JSON.stringify(veri))


func agir() -> void:
	if _js != null:
		_js.agir()


## Karenin gerçek işi: başladı, çizildi, oku (ms; ölçülemiyorsa -1). Bak: Olcer
func olc_bas() -> void:
	if _js != null:
		_js.olc_bas()


func olc_son() -> void:
	if _js != null:
		_js.olc_son()


func olc_oku() -> float:
	return float(_js["is_ms"]) if _js != null else -1.0


func _kilit(a: Array) -> void:
	kilit_degisti.emit(bool(a[0]))


func _basla(_a: Array) -> void:
	if not basladi:
		basladi = true
		baslat.emit()


func _durdur(_a: Array) -> void:
	durdu = true
	get_tree().paused = true
	durum_degisti.emit(true)


func _surdur(_a: Array) -> void:
	durdu = false
	get_tree().paused = false
	durum_degisti.emit(false)


## Kabuk o anki kareyi istedi: çizim biter bitmez haber verilir, resmi kabuk ekrandan kendi alır (kareyi geri okumak ve JPEG'e
## çevirmek oyunu 100 ms'den uzun durduruyordu)
func _kare_iste(_a: Array) -> void:
	await RenderingServer.frame_post_draw
	_js.kare(false)


## Bu kareyi sakla: bitiş kartının ve "Kareyi kaydet"in resmi odur
func kare_tut() -> void:
	await RenderingServer.frame_post_draw
	if _js != null:
		_js.kare(true)
