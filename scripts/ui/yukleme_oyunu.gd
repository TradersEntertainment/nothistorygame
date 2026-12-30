extends RefCounted
## YÜKLEME OYUNU: perde açıkken "Gerçek mi, uydurma mı?" (LoadingScreen kurar, her adımda ciz çağırır).
## Kurulum sürerken ağaç işlemez, yalnız nabız çizer: bu yüzden Control yok, her şey RenderingServer tuval öğesine yazılır ve tuş
## pencerenin ham sinyalinden (window_input) alınır. A/D, sol/sağ ok, oyun kolunda sol/sağ omuz ya da fare. Cevap verilmezse beklemez,
## yükleme bitince perde kalkar: hiçbir şeyi geciktirmez. Puan oyun açık kaldıkça birikir. Yeni oyunda yalnız SORULAR değişir.
## Kısa geçişte görünmez (BEKLE). class_name yok: preload ile.

const BEKLE := 1.2          # sn: bundan kısa yüklemede kart hiç belirmez
const OKUMA := 4.5          # sn: açıklama ekranda kalır, sonra yeni soru
const ALTIN := Color("d9b45a")
const KAGIT := Color("efe0bd")
const MUREKKEP := Color("2d2014")
const DOGRU := Color("2f6b3a")
const YANLIS := Color("9c2b22")

## [doğru mu, tr, tr açıklama, en, en açıklama]
const SORULAR := [
	[true, "Büyük topu Osmanlı'ya Macar usta Urban döktü.", "Önce Bizans'ın kapısını çalmıştı. İmparator parasını ödeyemedi.", "The great cannon was cast for the Ottomans by a Hungarian, Urban.", "He offered himself to Byzantium first. The emperor couldn't pay him."],
	[true, "Fatih şehri aldığında 21 yaşındaydı.", "1432'de doğdu. Sen 21 yaşında ne yapıyordun?", "Mehmed was 21 when he took the city.", "Born in 1432. What were you doing at 21?"],
	[true, "Osmanlı gemileri karadan yürütülüp Haliç'e indirildi.", "22 Nisan 1453. Kızaklar yağlandı, gemiler tepeyi aştı.", "Ottoman ships were hauled overland into the Golden Horn.", "22 April 1453. Greased timbers, and over the hill they went."],
	[false, "Ordugâhta en sevilen yemek patates yahnisiydi.", "Patates Amerika'dan geldi. 1453'te oradan haber bile yoktu.", "The camp's favourite dish was potato stew.", "Potatoes came from the Americas. In 1453 nobody here had heard of them."],
	[true, "Haliç'in ağzı dev bir zincirle kapatılmıştı.", "Zincir gemileri durdurdu. Gemiler de zincirin etrafından dolaştı.", "A giant chain closed the mouth of the Golden Horn.", "The chain stopped the ships. So the ships went around the chain."],
	[false, "Kuşatma bir haftada bitti.", "6 Nisan'da başladı, 29 Mayıs'ta bitti: yedi haftadan uzun.", "The siege was over in a week.", "It ran from 6 April to 29 May: more than seven weeks."],
	[true, "Surları savunan komutan Giustiniani, Cenevizliydi.", "Yaklaşık 700 askerle kendi isteğiyle geldi.", "Giustiniani, who commanded the walls, was from Genoa.", "He came of his own accord, with about 700 men."],
	[false, "Son Bizans imparatoru Justinianus'tu.", "Son imparator XI. Konstantinos'tu. Justinianus dokuz yüz yıl önceydi.", "The last Byzantine emperor was Justinian.", "It was Constantine XI. Justinian lived nine hundred years earlier."],
	[false, "Ayasofya'yı Fatih yaptırdı.", "Ayasofya 537'de açıldı. Fatih geldiğinde dokuz yüz yaşını geçmişti.", "Hagia Sophia was built by Mehmed.", "It opened in 537. When Mehmed arrived it was over nine hundred years old."],
	[true, "Kuşatma sürerken ay tutuldu, şehirdekiler korktu.", "22 Mayıs 1453 gecesi. Bunu kötü bir işaret saydılar.", "The moon was eclipsed during the siege, and the city took fright.", "The night of 22 May 1453. They took it for a bad omen."],
	[false, "Nöbetçiler gece soğuğunda ince belli bardakta çay içerdi.", "Çay bu topraklarda yüzyıllar sonra yaygınlaştı.", "Sentries kept warm with tea in tulip-shaped glasses.", "Tea only became common here centuries later."],
	[true, "Osmanlı lağımcıları surların altına tünel kazdı.", "Savunanlar da karşı tünel kazdı. Yerin altında da savaşıldı.", "Ottoman miners dug tunnels under the walls.", "The defenders dug back. There was a war underground too."],
	[false, "Fatih şehre girerken cep saatine baktı.", "Cep saati daha icat edilmemişti. Senin telefonun sayılmaz.", "Mehmed checked his pocket watch as he rode in.", "Pocket watches hadn't been invented. Your phone doesn't count."],
	[true, "Rumeli Hisarı birkaç ayda yapıldı.", "1452'nin baharında başlandı, yaz sonunda bitti.", "Rumeli Hisarı was built in a few months.", "Begun in the spring of 1452, finished by the end of summer."],
	[false, "Mehter takımında bir de saksafon vardı.", "Saksafon 1840'larda icat edildi. Fena olmazdı ama.", "The janissary band had a saxophone.", "The saxophone was invented in the 1840s. Shame, really."],
	[true, "Kara surları kuşatmada bin yaşını geçmişti.", "Theodosius surları 5. yüzyılın başında yapıldı.", "The land walls were over a thousand years old at the siege.", "The Theodosian Walls went up in the early 5th century."],
	[true, "Bizanslılar kendilerine Bizanslı değil, Romalı derdi.", "\"Bizans\" adını tarihçiler sonradan yaygınlaştırdı.", "The Byzantines called themselves Romans, not Byzantines.", "Historians made the name \"Byzantine\" common later on."],
	[true, "Akşemseddin, Fatih'in hocalarındandı.", "Kuşatmada da yanındaydı, umudu kesmemesini yazdı.", "Akşemseddin was one of Mehmed's teachers.", "He was at the siege too, and wrote urging him not to lose heart."],
]

static var puan := 0
static var sorulan := 0
static var _deste: Array = []
static var _son := -1

var _ci: RID
var _kok: Control
var _yazi: Font
var _baslik: Font
var _s := 0
var _cevap := -1            # -1 bekliyor, 0 uydurma, 1 gerçek
var _t := 0.0
var _cevap_t := 0.0
var _kutu := [Rect2(), Rect2()]      # gerçek, uydurma (fare için)
var _bagli := false
var _saat := 0


func _init(kok: Control) -> void:
	_kok = kok
	_ci = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci, kok.get_canvas_item())
	RenderingServer.canvas_item_set_draw_index(_ci, 1000)      # perdenin kapağının ve yazılarının üstünde
	_yazi = ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() != null and ThemeDB.get_project_theme().default_font != null else ThemeDB.fallback_font
	_baslik = load("res://assets/fonts/title.ttf") if ResourceLoader.exists("res://assets/fonts/title.ttf") else _yazi
	_yeni()


func birak() -> void:
	var r := (Engine.get_main_loop() as SceneTree).root
	if _bagli and r.window_input.is_connected(_tus):
		r.window_input.disconnect(_tus)
	_bagli = false
	if _ci.is_valid():
		RenderingServer.free_rid(_ci)
		_ci = RID()


func _yeni() -> void:
	if _deste.is_empty():
		_deste = range(SORULAR.size())
		_deste.shuffle()
		if _deste[-1] == _son:      # deste dönünce aynı soru üst üste gelmesin
			_deste.reverse()
	_s = _deste.pop_back()
	_son = _s
	_cevap = -1
	_cevap_t = 0.0


func _tus(e: InputEvent) -> void:
	if _cevap >= 0 or _t < BEKLE:
		return
	var c := -1
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_A or e.keycode == KEY_LEFT:
			c = 1
		elif e.physical_keycode == KEY_D or e.keycode == KEY_RIGHT:
			c = 0
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_LEFT_SHOULDER or e.button_index == JOY_BUTTON_DPAD_LEFT:
			c = 1
		elif e.button_index == JOY_BUTTON_RIGHT_SHOULDER or e.button_index == JOY_BUTTON_DPAD_RIGHT:
			c = 0
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = _kok.get_viewport().get_final_transform().affine_inverse() * e.position
		c = 1 if _kutu[0].has_point(p) else (0 if _kutu[1].has_point(p) else -1)
	if c >= 0:
		cevapla(c)


func cevapla(c: int) -> void:
	_cevap = c
	_cevap_t = 0.0
	sorulan += 1
	if (c == 1) == bool(SORULAR[_s][0]):
		puan += 1


## Perde her adımında (kare ya da nabız) çağırır
func ciz() -> void:
	# Gerçek saat: yüklemede kareler takılır, kare sürelerinin toplamı geride kalıyordu
	var simdi := Time.get_ticks_msec()
	var dt := (simdi - _saat) / 1000.0 if _saat > 0 else 0.0
	_saat = simdi
	_t += dt
	if not _ci.is_valid():
		return
	if not _bagli:
		(Engine.get_main_loop() as SceneTree).root.window_input.connect(_tus)
		_bagli = true
	RenderingServer.canvas_item_clear(_ci)
	if _t < BEKLE or _kok.size.x < 100.0:
		return
	if _cevap >= 0:
		_cevap_t += dt
		if _cevap_t > OKUMA:
			_yeni()
	var tr_ := TranslationServer.get_locale().begins_with("tr")
	var q: Array = SORULAR[_s]
	var g := minf(760.0, _kok.size.x - 80.0)
	var k := Rect2((_kok.size.x - g) * 0.5, maxf(40.0, _kok.size.y * 0.5 - 210.0), g, 230.0)
	RenderingServer.canvas_item_set_modulate(_ci, Color(1, 1, 1, clampf((_t - BEKLE) / 0.35, 0.0, 1.0)))
	_dolu(Rect2(k.position + Vector2(0, 6), k.size), Color(0, 0, 0, 0.45))
	_dolu(k, KAGIT)
	_cerceve(k.grow(-7.0), Color(MUREKKEP, 0.55), 1.5)
	_yaz(_baslik, "GERÇEK Mİ, UYDURMA MI?" if tr_ else "TRUE OR MADE UP?", Vector2(k.position.x, k.position.y + 40.0), g, 24, YANLIS)
	if sorulan > 0:
		_yazi.draw_string(_ci, k.position + Vector2(0, 39.0), "%d / %d" % [puan, sorulan], HORIZONTAL_ALIGNMENT_RIGHT, g - 24.0, 18, Color(MUREKKEP, 0.75))
	var ust := k.position.y + 82.0
	_yazi.draw_multiline_string(_ci, Vector2(k.position.x + 40.0, ust), q[1] if tr_ else q[3], HORIZONTAL_ALIGNMENT_CENTER, g - 80.0, 22, 2, MUREKKEP)
	if _cevap < 0:
		var w := 230.0
		for i in 2:
			var b := Rect2(k.position.x + g * 0.5 + (-w - 14.0 if i == 0 else 14.0), k.end.y - 74.0, w, 46.0)
			_kutu[i] = Rect2(_kok.get_global_transform() * b.position, b.size)
			_dolu(b, DOGRU if i == 0 else YANLIS)
			_cerceve(b.grow(-3.0), Color(KAGIT, 0.5), 1.0)
			var ad: String = (["GERÇEK", "UYDURMA"] if tr_ else ["TRUE", "MADE UP"])[i]
			_yaz(_yazi, "[%s]  %s" % ["A" if i == 0 else "D", ad], Vector2(b.position.x, b.position.y + 30.0), w, 19, KAGIT)
	else:
		var bildi := (_cevap == 1) == bool(q[0])
		var renk := DOGRU if bildi else YANLIS
		# Mühür: basılır gibi büyükten küçüğe iner, hafif eğik durur
		var ol := 1.0 + 0.7 * maxf(0.0, 1.0 - _cevap_t / 0.18)
		var ad: String = ("GERÇEK" if q[0] else "UYDURMA") if tr_ else ("TRUE" if q[0] else "MADE UP")
		var muhur := ("%s · %s" % ["BİLDİN" if bildi else "BİLEMEDİN", ad]) if tr_ else ("%s · %s" % ["CORRECT" if bildi else "WRONG", ad])
		var mg := _baslik.get_string_size(muhur, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 36.0
		RenderingServer.canvas_item_add_set_transform(_ci, Transform2D(-0.045, Vector2(ol, ol), 0.0, Vector2(k.get_center().x, k.position.y + 142.0)))
		_cerceve(Rect2(-mg * 0.5, -20.0, mg, 40.0), renk, 3.0)
		_yaz(_baslik, muhur, Vector2(-mg * 0.5, 9.0), mg, 24, renk)
		RenderingServer.canvas_item_add_set_transform(_ci, Transform2D())
		_yazi.draw_multiline_string(_ci, Vector2(k.position.x + 40.0, k.end.y - 38.0), q[2] if tr_ else q[4], HORIZONTAL_ALIGNMENT_CENTER, g - 80.0, 18, 2, Color(MUREKKEP, 0.9))


func _dolu(r: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_rect(_ci, r, c)


func _cerceve(r: Rect2, c: Color, w: float) -> void:
	RenderingServer.canvas_item_add_polyline(_ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]), PackedColorArray([c]), w, true)


func _yaz(f: Font, s: String, p: Vector2, g: float, boy: int, c: Color) -> void:
	f.draw_string(_ci, p, s, HORIZONTAL_ALIGNMENT_CENTER, g, boy, c)
