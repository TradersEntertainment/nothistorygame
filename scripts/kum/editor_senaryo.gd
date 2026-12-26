extends PanelContainer
## SENARYO PANELİ (Kum Havuzu): bölümün adımları listeden eklenir, sırası değişir, alanları doldurulur; dosya elle yazılmaz.
## Kurulum: var p := Senaryo.new(); ust.add_child(p); p.kur(func() -> Dictionary: return adlar); p.goster(senaryo); p.degisti.connect(…)
## Ayarlar: ALANLAR (adım türü → alanlar). adlar(): {ad: "nokta"|"tetik"|"varlik"}. Yazı alanına strings.csv anahtarı ya da düz yazı girilir.

signal degisti

const Ayar := preload("res://scripts/kum/editor_ayar.gd")
const EN := 430.0
## Alan → türü: yer (nokta, alan ya da adlı varlık), nokta, varlik, adlar (virgüllü), satirlar, metin, evet, [en az, en çok, adım, varsayılan]
const ALANLAR := {
	"git": {"yer": "yer", "yari": [1.0, 20.0, 0.5, 2.2]},
	"konus": {"kisi": "varlik", "satirlar": "satirlar", "yaklas": true},
	"al": {"varlik": "varlik", "istem": "metin"},
	"birak": {"yer": "yer", "tuket": false, "istem": "metin"},
	"kullan": {"varlik": "varlik", "istem": "metin", "sure": [0.0, 20.0, 0.5, 0.0]},
	"bekle": {"sn": [0.5, 120.0, 0.5, 2.0]},
	"yuru": {"kisi": "varlik", "nokta": "nokta", "hiz": [0.8, 5.0, 0.1, 1.5], "bekleme": false},
	"gez": {"kisi": "varlik"},
	"dovus": {"rakipler": "adlar", "ustalik": [0.1, 0.9, 0.05, 0.35], "can": [20.0, 200.0, 10.0, 80.0], "dost": [0.0, 4.0, 1.0, 0.0]},
	"savas": {"sure": [30.0, 600.0, 30.0, 240.0]},
	"goster": {"varlik": "varlik"},
	"gizle": {"varlik": "varlik"},
	"kart": {"satirlar": "satirlar", "sn": [0.5, 20.0, 0.5, 2.0]},
	"ses": {"ad": "metin", "db": [-30.0, 6.0, 1.0, 0.0]},
	"bitir": {"sonraki": "metin"},
}
const ORTAK := {"hedef": "metin", "kayit": false}
## Bölümün kendisi (listenin ilk satırı)
const BOLUM := {"ad": "metin", "muzik": "metin", "ambiyans": "metin", "gizli": "adlar", "kisiler": "konusanlar"}

var senaryo := {}
var secili := 0                  # 0: bölüm, 1…: adım
var _adlar := Callable()
var _liste: ItemList
var _alan: VBoxContainer
var _uyari: Label
var _ekle: OptionButton


func kur(p_adlar: Callable) -> void:
	_adlar = p_adlar
	var k := VBoxContainer.new()
	add_child(k)
	_liste = ItemList.new()
	_liste.custom_minimum_size = Vector2(EN - 20, 190)
	_liste.focus_mode = Control.FOCUS_NONE
	_liste.item_selected.connect(func(i: int) -> void:
		secili = i
		_alan_kur())
	k.add_child(_liste)
	var d := HBoxContainer.new()
	k.add_child(d)
	_ekle = OptionButton.new()
	_ekle.focus_mode = Control.FOCUS_NONE
	_ekle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ekle.clip_text = true
	_ekle.fit_to_longest_item = false
	_ekle.add_item(tr("UI_KUM_SEN_EKLE"))
	for t: String in ALANLAR:
		_ekle.add_item(tur_ad(t))
	_ekle.item_selected.connect(func(i: int) -> void:
		_ekle.select(0)
		if i > 0:
			ekle(String(ALANLAR.keys()[i - 1])))
	d.add_child(_ekle)
	for b: Array in [["↑", func() -> void: kaydir(-1)], ["↓", func() -> void: kaydir(1)], [tr("UI_KUM_SEN_SIL"), sil]]:
		var bt := Button.new()
		bt.text = String(b[0])
		bt.focus_mode = Control.FOCUS_NONE
		bt.pressed.connect(b[1])
		d.add_child(bt)
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.custom_minimum_size = Vector2(EN - 20, 300)
	k.add_child(s)
	_alan = VBoxContainer.new()
	_alan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(_alan)
	_uyari = Label.new()
	_uyari.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_uyari.custom_minimum_size = Vector2(EN - 24, 0)
	_uyari.add_theme_font_size_override("font_size", 13)
	_uyari.modulate = Color("ff9d7a")
	k.add_child(_uyari)


static func tur_ad(t: String) -> String:
	return Ayar.etiket("UI_KUM_ST_", t)


func goster(s: Dictionary) -> void:
	senaryo = s
	secili = clampi(secili, 0, adimlar().size())
	_yenile()


func adimlar() -> Array:
	return senaryo.get("adimlar", [])


func uyar(l: Array) -> void:
	_uyari.text = "\n".join(l.slice(0, 5))


# --- İşlemler ---------------------------------------------------------------------------------------------------------

func ekle(tur: String, alanlar := {}) -> Dictionary:
	if not senaryo.has("adimlar"):
		senaryo["adimlar"] = []
	var a := {"tur": tur}
	a.merge(alanlar, true)
	var yer := adimlar().size() if secili == 0 else secili
	# Bitir hep sonda kalsın: sondaki bitirin ardına eklenen, önüne girer
	if yer == adimlar().size() and yer > 0 and String((adimlar()[yer - 1] as Dictionary).get("tur", "")) == "bitir" and tur != "bitir":
		yer -= 1
	adimlar().insert(yer, a)
	secili = yer + 1
	_oldu()
	return a


func sil() -> void:
	if secili > 0:
		adimlar().remove_at(secili - 1)
		secili = mini(secili, adimlar().size())
		_oldu()


func kaydir(y: int) -> void:
	var i := secili - 1
	if i < 0 or i + y < 0 or i + y >= adimlar().size():
		return
	var a: Dictionary = adimlar().pop_at(i)
	adimlar().insert(i + y, a)
	secili += y
	_oldu()


func _oldu() -> void:
	_yenile()
	degisti.emit()


# --- Görünüş ----------------------------------------------------------------------------------------------------------

func _yenile() -> void:
	_liste_yaz()
	_alan_kur()


func _liste_yaz() -> void:
	_liste.clear()
	_liste.add_item(tr("UI_KUM_SEN_BOLUM") + ("  ·  " + tr(String(senaryo["ad"])) if String(senaryo.get("ad", "")) != "" else ""))
	var n := 1
	for a: Dictionary in adimlar():
		_liste.add_item("%d. %s%s%s" % [n, tur_ad(String(a.get("tur", ""))), _ozet(a), "  ●" if bool(a.get("kayit", false)) else ""])
		n += 1
	_liste.select(secili)
	_liste.ensure_current_is_visible()


static func _ozet(a: Dictionary) -> String:
	for k: String in ["kisi", "varlik", "nokta", "tetik", "sn"]:
		if a.has(k) and str(a[k]) != "":
			return "  ·  " + str(a[k])
	return "  ·  " + ", ".join(a["rakipler"]) if a.has("rakipler") else ""


func _alan_kur() -> void:
	for c in _alan.get_children():
		_alan.remove_child(c)
		c.queue_free()
	var hedef: Dictionary = senaryo
	var alanlar: Dictionary = BOLUM
	if secili > 0:
		hedef = adimlar()[secili - 1]
		alanlar = (ALANLAR.get(String(hedef.get("tur", "")), {}) as Dictionary).duplicate()
		alanlar.merge(ORTAK)
	var tablo := {}
	var deger := {}
	for a: String in alanlar:
		tablo[a] = _tablo(alanlar[a])
		deger[a] = _oku(hedef, a, alanlar[a], (tablo[a] as Dictionary)["varsayilan"])
	Ayar.kur(_alan, tablo, deger, {"on": "UI_KUM_SA_"}, func(a: String, x: Variant) -> void:
		yaz(hedef, a, alanlar[a], x)
		_liste_yaz()
		degisti.emit())


func _tablo(t: Variant) -> Dictionary:
	var K := KumKatalog
	if t is Array:
		return K._sayi(t[0], t[1], t[2], t[3])
	if t is bool:
		return K._sec([true, false], t)
	match String(t):
		"yer", "nokta", "varlik":
			var l: Array = [""]
			var ad := {}
			var hepsi: Dictionary = _adlar.call() if _adlar.is_valid() else {}
			for x: String in hepsi:
				if String(t) == "yer" or String(hepsi[x]) == String(t):
					l.append(x)
					ad[x] = {"tr": x, "en": x}
			return {"tur": "liste", "secenek": l, "varsayilan": "", "alan": "", "adlar": ad}
		"satirlar", "konusanlar":
			return {"tur": "uzun", "varsayilan": ""}
	return K._metin("")


## Senaryodaki değer → panelde gösterilen
static func _oku(d: Dictionary, a: String, t: Variant, vars: Variant) -> Variant:
	if t is String:
		match String(t):
			"yer":
				for k: String in ["nokta", "tetik", "varlik"]:
					if d.has(k):
						return d[k]
				return ""
			"adlar":
				return ", ".join(d.get(a, []))
			"satirlar":
				var l := PackedStringArray()
				for s: Array in d.get(a, []):
					l.append("%s: %s" % [s[0], s[1]] if s.size() > 1 and String(d.get("tur", "")) == "konus" else str(s[0]))
				return "\n".join(l)
			"konusanlar":
				var l := PackedStringArray()
				for k: String in d.get(a, {}):
					l.append("%s: %s" % [k, d[a][k]])
				return "\n".join(l)
	return d.get(a, vars)


## Panelde yazılan → senaryodaki değer. Boş alan silinir (dosya kısa kalsın)
func yaz(d: Dictionary, a: String, t: Variant, x: Variant) -> void:
	if t is String:
		match String(t):
			"yer":
				for k: String in ["nokta", "tetik", "varlik"]:
					d.erase(k)
				if String(x) != "":
					d[String((_adlar.call() as Dictionary).get(x, "nokta"))] = x
				return
			"adlar":
				var l: Array = []
				for s: String in String(x).split(",", false):
					if s.strip_edges() != "":
						l.append(s.strip_edges())
				x = l
			"satirlar":
				var l: Array = []
				for s: String in String(x).split("\n", false):
					if s.strip_edges() == "":
						continue
					var i := s.find(":")
					if String(d.get("tur", "")) != "konus":
						l.append([s.strip_edges()])
					else:
						l.append([s.left(i).strip_edges() if i > 0 else "", s.substr(i + 1).strip_edges()])
				x = l
			"konusanlar":
				var m := {}
				for s: String in String(x).split("\n", false):
					var i := s.find(":")
					if i > 0:
						m[s.left(i).strip_edges()] = s.substr(i + 1).strip_edges()
				x = m
	if (x is String and x == "") or (x is Array and (x as Array).is_empty()) or (x is Dictionary and (x as Dictionary).is_empty()) or (t is bool and x == t):
		d.erase(a)
	else:
		d[a] = x


# --- Dosya ------------------------------------------------------------------------------------------------------------

static func dosya(yol: String) -> String:
	return yol.get_basename() + ".senaryo.json"


static func oku(yol: String) -> Dictionary:
	var sy := dosya(yol)
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(sy)) if FileAccess.file_exists(sy) else null
	return j if j is Dictionary else {}


## Adım başına bir satır: elle de okunur
static func metin(s: Dictionary) -> String:
	var l := PackedStringArray()
	for k: String in s:
		if k != "adimlar":
			l.append(" %s: %s" % [JSON.stringify(k), JSON.stringify(s[k], "", false)])
	var ad := PackedStringArray()
	for a: Dictionary in s.get("adimlar", []):
		ad.append("  " + JSON.stringify(a, "", false))
	l.append(" \"adimlar\": [\n%s\n ]" % ",\n".join(ad))
	return "{\n" + ",\n".join(l) + "\n}\n"


static func yaz_dosya(yol: String, s: Dictionary) -> int:
	var sy := dosya(yol)
	if (s.get("adimlar", []) as Array).is_empty() and not FileAccess.file_exists(sy):
		return OK
	s["saha"] = yol.get_file()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(sy.get_base_dir()))
	var f := FileAccess.open(sy, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(metin(s))
	return OK
