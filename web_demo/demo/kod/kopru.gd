class_name Kopru
extends Node
## TARAYICI KÖPRÜSÜ: HTML kabuğuyla (kabuk/kabuk.html, window.demo) konuşur. Kabuk → oyun: basla, durdur, surdur. Oyun → kabuk: ilerle,
## hazir, bitti. Tarayıcı dışında (deneme) hemen başlar. Adres seçenekleri param("bot") ile okunur (?bot=1&adim=atis3).

signal baslat
signal durum_degisti(durdu: bool)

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
	for a: Array in [["basla", _basla], ["durdur", _durdur], ["surdur", _surdur], ["kare_iste", _kare_iste]]:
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


## "Kareyi kaydet": o anki görüntü kabuğa gider; kabuk oyunun adını yazıp indirir
func _kare_iste(_a: Array) -> void:
	await RenderingServer.frame_post_draw
	var r := get_viewport().get_texture().get_image()
	_js.kare(Marshalls.raw_to_base64(r.save_jpg_to_buffer(0.92)))
