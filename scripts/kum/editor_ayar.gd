extends RefCounted
## KUM AYAR PANELİ: bir kaydın ayar tablosundan (KumKatalog kaydı "ayarlar") denetimleri kurar: seçenek, sayı, yazı, uzun liste, ad.
## Kurulum: Ayar.kur(kutu: Container, tablo: Dictionary, degerler: Dictionary, {"donem": "1453", "adlar": [..]}, func(ad, deger): …)
##   Seçeneğin adı tabloda da gelebilir: {"adlar": {seçenek: {tr, en}}} (birlik türleri, taraflar)
## Ayarlar: tablo türleri KumKatalog._sec / _sayi / _metin / _liste / _ref. Etiketler strings.csv'de UI_KUM_A_<AD>, UI_KUM_S_<SEÇENEK> (yoksa ham ad)

const Donem := preload("res://scripts/kum/donem.gd")
const SOZLUK := ["roller", "taraflar"]      # dönem paketinde kimlik → {ad…} olanlar; ötekiler desen listesi


static func etiket(on: String, ad: String) -> String:
	var k := on + ad.to_upper()
	var t := TranslationServer.translate(k)
	return String(t) if String(t) != k else ad.replace("_", " ").capitalize()


static func secenek_ad(x: Variant, alan := "", adlar := {}) -> String:
	if adlar.has(x):
		return Donem.ad_sec(adlar[x], str(x))
	if x is bool:
		return etiket("UI_KUM_S_", "true" if x else "false")
	if x is String:
		if x == "":
			return etiket("UI_KUM_S_", "bos")
		if alan in SOZLUK:
			return Donem.ad_sec((Donem.hepsi(alan).get(x, {}) as Dictionary).get("ad"), x)
		if alan != "":
			return String(x).replace("_", " ").capitalize()
		return etiket("UI_KUM_S_", x)
	return str(x)


static func kur(kutu: Container, tablo: Dictionary, deger: Dictionary, o: Dictionary, degisti: Callable) -> void:
	for a: String in tablo:
		var t: Dictionary = tablo[a]
		var cur: Variant = deger.get(a, t["varsayilan"])
		var et := Label.new()
		et.text = etiket(String(o.get("on", "UI_KUM_A_")), a)
		et.add_theme_font_size_override("font_size", 13)
		et.modulate = Color(0.85, 0.88, 0.9)
		kutu.add_child(et)
		match String(t.get("tur", "secenek")):
			"sayi":
				var sb := SpinBox.new()
				sb.min_value = float(t["en_az"])
				sb.max_value = float(t["en_cok"])
				sb.step = float(t["adim"])
				sb.value = float(cur)
				sb.value_changed.connect(func(x: float) -> void: degisti.call(a, KumBelge._yuv(x)))
				kutu.add_child(sb)
			"metin":
				var le := LineEdit.new()
				le.text = str(cur)
				le.text_submitted.connect(func(x: String) -> void: degisti.call(a, x.strip_edges()))
				le.focus_exited.connect(func() -> void:
					if le.text.strip_edges() != str(cur):
						degisti.call(a, le.text.strip_edges()))
				kutu.add_child(le)
			"uzun":                      # çok satırlı yazı
				var te := TextEdit.new()
				te.text = str(cur)
				te.custom_minimum_size = Vector2(0, 84)
				te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
				te.focus_exited.connect(func() -> void:
					if te.text != str(cur):
						degisti.call(a, te.text))
				kutu.add_child(te)
			"liste":
				var hepsi: Array = t["secenek"]
				var alan := String(t.get("alan", ""))
				var donem := String(o.get("donem", ""))
				var sec: Array = []
				if alan in SOZLUK:
					var r: Dictionary = Donem.hepsi(alan)
					sec = hepsi.filter(func(x: Variant) -> bool: return donem == "" or String((r.get(x, {}) as Dictionary).get("donem", "")) == donem)
				else:
					sec = Donem.suz(hepsi.filter(func(x: Variant) -> bool: return String(x) != ""), donem, alan)
					if hepsi.has(""):
						sec.push_front("")
				if not sec.has(cur):
					sec.push_front(cur)
				kutu.add_child(_secici(sec, cur, alan, func(x: Variant) -> void: degisti.call(a, x), t.get("adlar", {})))
			"ref":
				var sec: Array = [""] + (o.get("adlar", []) as Array)
				if not sec.has(cur):
					sec.append(cur)
				var ob := _secici(sec, cur, "ref", func(x: Variant) -> void: degisti.call(a, x))
				ob.set_item_text(0, etiket("UI_KUM_S_", "bos"))
				for i in range(1, sec.size()):
					ob.set_item_text(i, String(sec[i]))
				kutu.add_child(ob)
			_:
				kutu.add_child(_secici(t["secenek"], cur, "", func(x: Variant) -> void: degisti.call(a, x)))


static func _secici(sec: Array, cur: Variant, alan: String, secti: Callable, adlar := {}) -> OptionButton:
	var ob := OptionButton.new()
	ob.focus_mode = Control.FOCUS_NONE
	ob.clip_text = true
	ob.fit_to_longest_item = false
	for i in sec.size():
		ob.add_item(secenek_ad(sec[i], alan, adlar))
		if str(sec[i]) == str(cur) or (sec[i] is float and cur is float and is_equal_approx(sec[i], cur)):
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void: secti.call(sec[i]))
	return ob
