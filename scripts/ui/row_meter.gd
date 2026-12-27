class_name RowMeter
extends Control
## Kürek ritmi (Bölüm 17): ibre bir kürek çekişini (1 evre) soldan sağa geçer; yeşil pencerede Space'e basılırsa
## kürek suya sessiz girer ve kayık hızlanır. Erken ya da geç basış şapırtı yapar (gürültü artar).
## Kürekçiler de ibrenin evresiyle birlikte çeker (Rig.row_phase).

signal stroke(good: bool)
## İbre yeşil pencereye girdi (ritim işareti: kızak çekenlerin davulu, Bölüm 28o)
signal beat

const G := preload("res://scripts/ui/gosterge.gd")
const PERIOD := 1.5
const WIN_A := 0.72
const WIN_B := 0.9

var bekle := false      # şimdi basılmaz (28o: kütük öne konmadı): yeşil bölge söner
var phase := 0.0
var noise := 0.0
var streak := 0
var enabled := false
var _flash := 0.0
var _flash_good := true
var _flash_x := 0.0
var _pressed_this := false
## Basışın sesi. Kürekte "splash"; KARADAKİ ritim işinde "" verilir (işin kendi sesi çalar, kürek şapırtısı ve gürültü çubuğu yok)
var sound := "kurek"
var show_noise := true
## Yalnız otomatik testte: pencerenin tam ortasında sorulur, "false" derse bot bu evreyi basmadan geçer (34o: ustabaşını bekler).
## Kararı bölüm kendi _process'inde verince, uzun karede ibre onun göremediği anda ortayı geçip kendisi basıyordu
var bot_basar := Callable()
## İbrenin üstünde kısa yazı (iyi/erken/geç geri bildirimi), rengiyle; caption_t saniye görünür
var caption := ""
var caption_col := Color("fff3d6")
var caption_t := 0.0


func _ready() -> void:
	add_to_group("ritim_olcer")      # konuşma sürerken Space işin olsun (tus_sahibi.gd)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -220.0
	offset_right = 220.0
	offset_top = -150.0
	offset_bottom = -96.0


## Ritim işi iki elledir: gösterge açıkken eldeki telefon, telsiz cebe iner, iş bitince geri gelir (33o'da kürek
## çekerken elde telefon duruyordu). Player'ın sayacıyla iç içe çalışır: bölümün kendi stow_hands'i bozulmaz.
var _cepte: Player = null
var _cep_t := 0.0

func _cebe(delta: float) -> void:
	if enabled:
		_cep_t = 0.6      # gösterge bir an kapanıp açılınca (kaçan kütük, uzaklaşan halat) eşya belirip kaybolmasın
		if not is_instance_valid(_cepte):
			_cepte = get_tree().get_first_node_in_group("player") as Player
			if _cepte:
				_cepte.stow_hands(true)
	elif is_instance_valid(_cepte):
		_cep_t -= delta
		if _cep_t <= 0.0:
			_cepte.stow_hands(false)
			_cepte = null


func _process(delta: float) -> void:
	visible = enabled
	_cebe(delta)
	if not enabled:
		return
	# Altyazı açıkken onun üstüne çıkar (eskiden altyazı kutusunun ortasına çiziliyordu)
	var p := get_parent()
	var up: bool = p != null and p.has_method("is_talking") and p.is_talking()
	offset_top = -260.0 if up else -150.0
	# İki satırlık ani uyarı kutusu göstergenin üstüne biniyordu: kutu uzunsa gösterge hemen altına iner
	var uy: Control = p.get("_qte") if p != null else null
	if uy and uy.visible and not up:
		offset_top = clampf(uy.get_global_rect().end.y + 8.0 - get_viewport_rect().size.y, -150.0, -62.0)
	elif uy and uy.visible:      # altyazı da uyarı da açık: gösterge uyarının yazısını örtmesin, üstüne çıkar
		offset_top = minf(-260.0, uy.get_global_rect().position.y - get_viewport_rect().size.y - 62.0)
	offset_bottom = offset_top + 54.0
	var before := phase
	phase = fmod(phase + delta / PERIOD, 1.0)
	# Otomatik test pencerenin ortasında basar, kare süresinden bağımsız: test 3 kat hızda koşar, yük altında ibre bir
	# karede pencerenin sonunu aşıyor, bot geç basıyordu (35o'da 56 kayma, yalnız paralel koşuda)
	var mid := (WIN_A + WIN_B) * 0.5
	if GameState.autotest and enabled and not _pressed_this and before < mid and before + delta / PERIOD >= mid:
		phase = mid
	if before < WIN_A and phase >= WIN_A:
		beat.emit()
	caption_t = maxf(0.0, caption_t - delta)
	if phase < before:
		# Evre bitti: basılmadıysa seri bozulur (kayık yavaşlar, ses yok)
		if not _pressed_this:
			streak = 0
		_pressed_this = false
	noise = maxf(0.0, noise - delta * 0.08)
	_flash = maxf(0.0, _flash - delta * 3.0)
	if GameState.autotest and not _pressed_this and phase >= mid:
		if bot_basar.is_valid() and not bot_basar.call():
			_pressed_this = true
		else:
			press()
	queue_redraw()


func press() -> void:
	if not enabled or _pressed_this:
		return
	_pressed_this = true
	var good := phase >= WIN_A and phase <= WIN_B
	if good:
		streak = mini(streak + 1, 6)
		if sound != "":
			Audio.sfx(sound, -7.0)     # iyi vuruş da duyulsun (-22'de denizin altında kalıyordu)
	else:
		streak = 0
		noise = minf(1.0, noise + 0.3)
		if sound != "":
			Audio.sfx(sound, -3.0, 0.9)
	_flash = 1.0
	_flash_good = good
	_flash_x = phase
	if not good:
		Fx.trauma(0.07)
	stroke.emit(good)


## İbrenin üstünde kısa geri bildirim yazısı
func say(text: String, col := Color("fff3d6"), secs := 1.1) -> void:
	caption = text
	caption_col = col
	caption_t = secs


## 0 (duruyor) .. 1 (tam hız): seriye bağlı
func speed_factor() -> float:
	return 0.35 + 0.65 * float(streak) / 6.0


func _draw() -> void:
	var f := get_theme_default_font()
	var r := Rect2(Vector2(8, 16), Vector2(size.x - 16, 18))
	G.oluk(self, r)
	# Pencere ibre yaklaştıkça ışır; içindeyken en parlak
	var yakin := clampf((phase - WIN_A + 0.3) / 0.3, 0.0, 1.0) if phase <= WIN_B else 0.0
	G.bolge(self, r, WIN_A, WIN_B, Color("6b655a") if bekle else G.YESIL, 0.0 if bekle else maxf(yakin * yakin * (0.35 if _pressed_this else 0.85), _flash if _flash_good else 0.0))
	var renk := G.YESIL.lightened(0.35) if _flash_good else Color("ff6a4a")
	G.ibre(self, r, r.position.x + r.size.x * phase, G.KREM.lerp(renk, _flash), _flash * 0.8)
	# Basışın yeri bir an işaretli kalır (erken mi geç mi görülsün)
	if _flash > 0.0:
		var p := Vector2(r.position.x + r.size.x * _flash_x, r.get_center().y)
		G.halka(self, p, _flash, renk)
		draw_line(p + Vector2(0, -13), p + Vector2(0, 13), Color(renk, _flash), 4.0, true)
	if caption_t > 0.0 and caption != "":
		G.yazi(self, f, Vector2(0, -12), caption, 22, Color(caption_col, minf(1.0, caption_t * 2.0)), size.x)
	# Seri: dolan elmaslar
	for i in 6:
		var dolu := i < streak
		var son := dolu and i == streak - 1
		G.elmas(self, Vector2(18 + i * 19, 0), 5.0 + (4.0 * _flash if son and _flash_good else 0.0), G.ALTIN if dolu else Color(0.35, 0.3, 0.24, 0.8))
	if not show_noise or sound == "":      # gürültü küreğin su sesidir: karadaki ritim işinde (balya, sandık, halat) gösterilmez
		return
	# Gürültü: sağda dalga çubukları
	for i in 5:
		var on := noise > float(i) / 5.0
		draw_style_box(G.kutu(Color("ff8a4a") if on else Color(0.35, 0.3, 0.24, 0.8), Color(0.05, 0.03, 0.02, 0.85), 3, 1), Rect2(Vector2(size.x + 16 + i * 11, 34 - i * 5), Vector2(8, 7 + i * 5)))
