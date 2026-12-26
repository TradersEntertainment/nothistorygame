class_name FinalReview
extends Control
## Final sonrası "Vaka Dosyası": oyuncu aldığı finali, kendi yolunu ve kaçırdığı finalleri görür; her kaçırılan
## final için o finale giden yolun ilk ayrıldığı bölüme tek tuşla döner (o ana kadarki seçimleri korunur).
## Amaç: finalden memnun olmayan oyuncuya diğer yolların neden ilginç olduğunu ve ne kadar yakın olduğunu göstermek.
##
## Rota: finale giden koşullar, oyundaki sırayla. Her adım bir bölüm sonucudur (ya da özel bir kural):
##   {"ch": 9, "ok": ["9.2"]}                    bu bölümde bu sonuçlardan biri
##   {"ch": 13, "not": ["13.2", "13.3"]}          bu sonuçlar dışında herhangi biri (Tolga dönmeli)
##   {"ch": 14, "nihat": true, "ok": [...]}      Nihat tarihi düzeltmemeli (seçeneği önceki bölümlerde açılır)
##   {"ch": 10, "ok": ["10H.1"], "direnc_min": 1}   heyette Bizans'a en az bir yardım; "direnc": 0 hiç yardım
##   {"ch": 15, "flag": "recalled_1977", "val": true, "key": ...}   finalde verilen bir karar (bayrak; T3'ün 1977'si)
## Ek anahtarlar: "veya": "bayrak" (sonuç yerine bu bayrak da olur) · "dunya": true (dünya herhangi bir yoldan değişmiş
## olsun, dalın dünyası da sayılır) · "bos": true ("not" adımında bölüm hiç oynanmamış da olabilir) · "eger": {17: ["17.1"],
## "bayrak": true} (adım yalnız bunların hepsi doğruyken aranır) · "sus": true (tuttuysa yazılmaz, bu oyunda
## tutmadıysa yazılır; "eger"li adımlar hep böyle). "rv_" bayrakları _kayittan'da kurulur.
## Koşullar chapter15._named_final ve bölüm geçişleriyle (chapter9/11 _next_scene) aynı olmalı: bütün adımları ✓ olan kart
## o finalin kendisidir. Adımlar oynanış sırasında yazılır.

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
signal finished(action: String, chapter: int)

const WINDOW := {"ch": 13, "not": ["13.2", "13.3"], "key": "UI_RV_WINDOW"}
const NIHAT := {"ch": 14, "ok": ["14.2", "14.4"], "nihat": true, "key": "UI_RV_NIHAT"}
const DUZELTTI := {"ch": 14, "ok": ["14.1"]}
const HEYET := {"ch": 10, "ok": ["10H.1"], "direnc_min": 1}      # 10H.2'de gece yok: yardım edilemez (chapter10h._private)
const HELD := {"ch": 26, "ok": ["26.3"]}
## Bölüm 9'un teklifleri 6'nın sonucuna, 6'nın tarafı 2'ye bağlı (2.3 → 4b → 6b): ordugâh teklifleri için zincire çıkılmaz
const ORDUGAH := {"ch": 2, "not": ["2.3"], "sus": true}
const ZINCIR := {"ch": 2, "ok": ["2.3"]}
## Bölümü kendiliğinden bitirip Huzur'u (12) atlatan dallar (chapter11.SKIP_12) ve atlatmayan 10 sonuçları
const DAL := ["10B.1", "10B.2", "10B.3", "10Z.1", "10G.1", "10A.1", "10L.1"]
const DAL_DEGIL := ["10O.1", "10O.2", "10Z.2", "10G.2", "10A.2", "10L.2", "10L.3", "10H.1", "10H.2"]
## Görevden alınan Nihat'ın son raporunu yeni model yazar (14.5): başka seçenek çıkmaz
const GOREVDE := {"ch": 7, "not": ["7.2"], "eger": {"nihat_dismissed": true}}
## Bizans'a yardım eden Huzur'a (12) değil surlara (12B) çıkar; kuşatma tutmazsa final "Bir Akşam"dır
const YARDIMSIZ := {"ch": 10, "direnc": 0, "sus": true}
const YARDIM_TUTMADI := {"ch": 10, "direnc": 0, "eger": {"byz_reasserted": true}}
## Tutuklanan Tolga (11.1) 12'yi ve 13'ü görmez
const TUTUKSUZ := {"ch": 11, "not": ["11.1"], "bos": true, "sus": true}
const BIRAKILDI := {11: ["11.2", "11.3", "11.4", "11.5", "11.6"]}      # tutuklanmadı
const HUZURA := {"ch": 11, "not": ["11.1"], "bos": true, "eger": {10: DAL_DEGIL}}
const MAKINE := {"ch": 3, "not": ["3.1"], "sus": true}           # el konan makineyle 8.4 yok; pencere kaçarsa Mühürlü Garaj
const MECLISSIZ := {"ch": 12, "not": ["12.6"], "bos": true, "sus": true}      # Meclis'te ikisi hep birlikte döner (13.4)
const YALNIZ := {"ch": 13, "not": ["13.4"], "sus": true}         # birlikte dönerlerse final "Pijamalı Kurtarma"
## İki tanık finali Kuralsız, Neredeyse Düzeltildi ve Sıradan Pazartesi'den önce gelir
const SAKASIZ := {"ch": 24, "not": ["24O.1"], "bos": true, "eger": {17: ["17O.1"], 22: ["22O.1"]}}
const SACAKSIZ := {"ch": 27, "not": ["27.1"], "bos": true, "eger": {17: ["17.1"], 24: ["24.1"]}}
const ROUTES := {
	"two_neighbours": [MAKINE, {"ch": 8, "ok": ["8.4"]}, MECLISSIZ, {"ch": 13, "ok": ["13.2"]}],
	"empty_desk": [MAKINE, {"ch": 8, "not": ["8.4"]}, TUTUKSUZ, {"ch": 12, "not": ["12.4"], "bos": true, "sus": true}, {"ch": 13, "ok": ["13.2"]}],
	"another_year": [{"ch": 8, "not": ["8.4"], "sus": true}, TUTUKSUZ, {"ch": 12, "not": ["12.4"], "bos": true, "sus": true},
		{"ch": 13, "ok": ["13.3"]}, {"ch": 15, "flag": "recalled_1977", "val": false, "key": "UI_RV_STAY77"}],
	"late_by_49_years": [{"ch": 8, "not": ["8.4"], "sus": true}, TUTUKSUZ, {"ch": 12, "not": ["12.4"], "bos": true, "sus": true},
		{"ch": 13, "ok": ["13.3"]}, {"ch": 15, "flag": "recalled_1977", "val": true, "key": "UI_RV_RECALL"}],
	"founding_member": [ZINCIR, {"ch": 6, "ok": ["6b.1"]}, {"ch": 9, "ok": ["9.5"]}, {"ch": 10, "ok": ["10A.1"]}, WINDOW, {"ch": 14, "ok": ["14.3"]}],
	# Tutuklanma ancak Nihat Tolga'yı bulup kararı kendisi verirse: 7.2'de iz yok, 8.4'te Hikmet, leblebili Niko araya girer
	"night_shift": [{"ch": 4, "flag": "rv_niko4", "val": false, "not": ["6b.4"], "eger": BIRAKILDI},
		{"ch": 6, "flag": "niko_friend", "val": false, "not": ["6b.4"], "eger": BIRAKILDI}, {"ch": 7, "not": ["7.2"], "eger": {11: ["11.4"]}},
		{"ch": 7, "not": ["7.2"], "eger": {10: ["10A.1"]}}, {"ch": 8, "not": ["8.4"], "eger": BIRAKILDI}, {"ch": 11, "ok": ["11.1"]}, {"ch": 14, "ok": ["14.3"]}],
	"sultans_repair": [GOREVDE, YARDIMSIZ, HUZURA, {"ch": 12, "ok": ["12.4", "12.6"]}, WINDOW, NIHAT],
	# Bizans'ı Kurtar: Heyette yardım (Direniş ≥ 1), hükmü kuşatma verir (Siege.resolve): şafakta Giustiniani ayakta (26.3)
	"missing_paperwork": [ORDUGAH, {"ch": 6, "ok": ["6a.2"]}, GOREVDE, {"ch": 9, "ok": ["9.4"]}, HEYET, {"ch": 11, "not": ["11.1"]},
		{"ch": 23, "ok": ["23.2"]}, HELD, WINDOW, NIHAT],
	"long_wait": [ORDUGAH, {"ch": 6, "ok": ["6a.2"]}, GOREVDE, {"ch": 9, "ok": ["9.4"]}, HEYET, {"ch": 11, "not": ["11.1"]},
		{"ch": 20, "ok": ["20.1", "20.2"]}, {"ch": 21, "ok": ["21.1"]}, {"ch": 22, "ok": ["22.1"]}, {"ch": 23, "not": ["23.2"]}, HELD, WINDOW, NIHAT],
	# Gedik, lağım ve kule üçü birden Tolga'nın eliyle tutarsa dünya W11'dir (Uzun Bekleyiş)
	"one_more_year": [ORDUGAH, {"ch": 6, "ok": ["6a.2"]}, GOREVDE, {"ch": 9, "ok": ["9.4"]}, HEYET, {"ch": 11, "not": ["11.1"]},
		{"ch": 22, "not": ["22.1"], "eger": {20: ["20.1", "20.2"], 21: ["21.1"]}}, {"ch": 23, "not": ["23.2"]}, HELD, WINDOW, NIHAT],
	"one_evening": [ORDUGAH, {"ch": 6, "ok": ["6a.2"]}, {"ch": 9, "ok": ["9.4"]}, HEYET, {"ch": 11, "not": ["11.1"]}, {"ch": 26, "not": ["26.3"]}, WINDOW],
	"eaves_child": [GOREVDE, YARDIMSIZ, TUTUKSUZ, MECLISSIZ, {"ch": 17, "ok": ["17.1"]}, {"ch": 24, "ok": ["24.1"]}, {"ch": 27, "ok": ["27.1"]}, WINDOW, YALNIZ, DUZELTTI],
	"water_bearer": [GOREVDE, YARDIMSIZ, TUTUKSUZ, MECLISSIZ, {"ch": 17, "ok": ["17O.1"]}, {"ch": 22, "ok": ["22O.1"]}, {"ch": 24, "ok": ["24O.1"]}, WINDOW, YALNIZ, DUZELTTI],
	"sultans_table": [ORDUGAH, {"ch": 6, "ok": ["6a.1"]}, GOREVDE, {"ch": 9, "ok": ["9.1"]}, {"ch": 10, "ok": ["10Z.1"]}, TUTUKSUZ, WINDOW, NIHAT],
	# Paşa 9'da yalnız kaftanla (6a.4) ya da mektup 6'da alındıysa (6a.5) teklif getirir
	"envoy_to_venice": [ORDUGAH, {"ch": 6, "ok": ["6a.4", "6a.5"], "veya": "rv_mektup"}, {"ch": 9, "ok": ["9.3"]}, {"ch": 10, "ok": ["10G.1"]}, WINDOW, NIHAT],
	"bureau_founding": [ZINCIR, {"ch": 6, "ok": ["6b.1"]}, {"ch": 9, "ok": ["9.5"]}, {"ch": 10, "ok": ["10A.1"]}, WINDOW, NIHAT],
	"tunnel_truce": [ORDUGAH, GOREVDE, {"ch": 9, "ok": ["9.7"]}, {"ch": 10, "ok": ["10L.1"]}, TUTUKSUZ, WINDOW, NIHAT],
	"big_bang": [ORDUGAH, {"ch": 6, "ok": ["6a.3"]}, GOREVDE, {"ch": 9, "ok": ["9.2"]}, {"ch": 10, "ok": ["10B.3"]}, TUTUKSUZ, WINDOW, NIHAT],
	"master_gunner": [ORDUGAH, {"ch": 6, "ok": ["6a.3"]}, GOREVDE, {"ch": 9, "ok": ["9.2"]}, {"ch": 10, "ok": ["10B.1", "10B.2"]}, TUTUKSUZ, WINDOW, NIHAT],
	# Buradan sonrakilerde düzeltilmemiş dal dünyası (W4-W13) önce gelir
	"time_repair": [GOREVDE, YARDIMSIZ, HUZURA, {"ch": 12, "ok": ["12.1", "12.2", "12.3", "12.5"]}, WINDOW, {"ch": 14, "ok": ["14.4"], "nihat": true}],
	# Görevden alınma: 11'de iz yokken Büro Baskısı 4 olmalı (7.2 +2, 6b'de uyarı +2, 3.4 +1, 7'de uçarken görülmek +1)
	"new_model": [{"ch": 3, "ok": ["3.4"], "eger": {"rv_baski3": true}}, {"ch": 6, "ok": ["6b.5"], "veya": "giustiniani_warned", "eger": {"rv_baski6": true}},
		{"ch": 7, "ok": ["7.2"]}, YARDIM_TUTMADI, {"ch": 11, "flag": "nihat_dismissed", "val": true, "key": "UI_CH11_FIRED"}, WINDOW, {"ch": 14, "ok": ["14.5"]}],
	"sealed_garage": [{"ch": 3, "ok": ["3.1"]}, TUTUKSUZ, {"ch": 12, "not": ["12.4"], "bos": true, "eger": {8: ["8.2"]}}, {"ch": 13, "ok": ["13.2"]}],
	"pyjama_rescue": [MAKINE, GOREVDE, {"ch": 8, "ok": ["8.4"]}, YARDIM_TUTMADI, {"ch": 13, "ok": ["13.4"]}, DUZELTTI],
	"off_the_books": [GOREVDE, YARDIMSIZ, HUZURA, {"ch": 12, "ok": ["12.1", "12.5"]}, SAKASIZ, SACAKSIZ, WINDOW, YALNIZ, {"ch": 14, "ok": ["14.2"], "nihat": true}],
	"fixed_mostly": [GOREVDE, YARDIM_TUTMADI, TUTUKSUZ, {"ch": 12, "ok": ["12.2", "12.3", "12.4"], "dunya": true}, SAKASIZ, SACAKSIZ, WINDOW, YALNIZ, DUZELTTI],
	"nobody_noticed": [GOREVDE, YARDIMSIZ, HUZURA, {"ch": 12, "ok": ["12.2", "12.3"]}, WINDOW, YALNIZ, {"ch": 14, "ok": ["14.2"], "nihat": true}],
	"ordinary_monday": [GOREVDE, YARDIMSIZ, HUZURA, {"ch": 12, "ok": ["12.1", "12.5"]}, SAKASIZ, SACAKSIZ, WINDOW, YALNIZ, DUZELTTI],
}
## Kaçırılan finalin kartındaki kapak: o finalin asıl sahnesinin bölümü
const COVER := {"sultans_table": "ch10z", "master_gunner": "ch10b", "big_bang": "ch10b", "envoy_to_venice": "ch10g",
	"bureau_founding": "ch10a", "founding_member": "ch10a", "tunnel_truce": "ch10l", "missing_paperwork": "ch12b",
	"long_wait": "ch12b", "one_more_year": "ch12b", "one_evening": "ch26", "eaves_child": "ch24", "water_bearer": "ch26o", "sultans_repair": "ch12", "nobody_noticed": "ch12",
	"two_neighbours": "ch13", "empty_desk": "ch13", "another_year": "ch13", "late_by_49_years": "ch13", "pyjama_rescue": "ch13",
	"sealed_garage": "ch5", "night_shift": "ch14", "time_repair": "ch14", "new_model": "ch14", "off_the_books": "ch7",
	"fixed_mostly": "ch14", "ordinary_monday": "ch15"}
## Oyuncunun yolunda gösterilen bölümler (kararın finali etkilediği yerler)
const KEY_CHAPTERS := [2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 17, 20, 21, 22, 23, 24, 26, 27, 13, 14]
const FINALS_ORDER := ["two_neighbours", "sealed_garage", "empty_desk", "late_by_49_years", "another_year", "founding_member", "night_shift", "sultans_repair",
	"missing_paperwork", "long_wait", "one_more_year", "sultans_table", "envoy_to_venice", "bureau_founding", "tunnel_truce",
	"one_evening", "big_bang", "master_gunner", "time_repair", "new_model", "pyjama_rescue", "nobody_noticed",
	"eaves_child", "water_bearer", "off_the_books", "fixed_mostly", "ordinary_monday"]
## Finalin alt yazısı yalnız gerçekten yaşananı anar (final kartı ve dosya aynı cümleyi yazar): kaftan, surdaki bant, leblebi, kaçan servis
static func sub_key(fid: String, h: String) -> String:
	var fl: Dictionary = GameState.flags
	var k := "UI_CH15_FINAL_" + fid.to_upper() + "_SUB"
	var plain := false
	match fid:
		"ordinary_monday":
			if h == "H3":
				return k + ("_H3_GEC" if str(GameState.chapter_outcomes.get(13, "")) == "13.5" else "_H3")
			plain = not fl.get("has_kaftan", false)
		"one_evening":
			plain = not (fl.get("breach_taped", false) or fl.get("breach_night_taped", false))
		"sultans_table":
			plain = not fl.get("leblebi_given", false)
	return k + "_PLAIN" if plain else k


const WORLD_FINAL := {"W4": "sultans_repair", "W5": "master_gunner", "W5B": "big_bang", "W6": "envoy_to_venice", "W7": "sultans_table",
	"W8": "bureau_founding", "W10": "one_more_year", "W11": "long_wait", "W12": "missing_paperwork", "W13": "tunnel_truce", "W2": "nobody_noticed", "W3": "nobody_noticed"}

const C_PAPER := Color("efe6cf")
const C_PAPER2 := Color("e4d8b9")
const C_INK := Color("2a2622")
const C_MUTED := Color("6f6553")
const C_STAMP := Color("c8262f")
const C_GOLD := Color("ffd24a")
const C_OK := Color("3f7a3a")

var final_id := ""
var _alt: Array = []      # alt çubuğun düğmeleri
var outcomes: Dictionary = {}
var flags: Dictionary = {}
var _font_title: Font
var _first_btn: Button
var _primary: Button


## Bir finale giden rotada bu oyunun ilk tutmayan adımı (-1: hepsi tuttu). outcomes/flags: bu oyunun sonuçları.
static func first_gap(route: Array, outs: Dictionary, fl: Dictionary) -> int:
	for i in route.size():
		if not step_ok(route[i], outs, fl):
			return i
	return -1


static func step_ok(step: Dictionary, outs: Dictionary, fl: Dictionary) -> bool:
	var kosul: Dictionary = step.get("eger", {})
	for k in kosul:
		if k is int and not str(outs.get(k, "")) in kosul[k] or k is String and bool(fl.get(k, false)) != bool(kosul[k]):
			return true      # bu oyunda aranmayan adım
	var got: String = str(outs.get(int(step["ch"]), ""))
	if step.has("direnc") and int(fl.get("direnc", 0)) != int(step["direnc"]):
		return false
	if step.has("direnc_min") and int(fl.get("direnc", 0)) < int(step["direnc_min"]):
		return false
	if step.has("flag"):
		return bool(fl.get(step["flag"], false)) == bool(step["val"])
	if step.get("dunya", false):
		return got != "12.6" and world_of(outs, fl) != "W1"      # 12.6 hep 13.4 verir: Pijamalı Kurtarma
	if step.has("ok"):
		return got in step["ok"] or step.has("veya") and bool(fl.get(step["veya"], false))
	if step.has("not"):
		return not (got in step["not"]) and (got != "" or step.get("bos", false))
	return true


## Bu oyunun dünyası, chapter15._resolve_fates'in kuralıyla: W2, W3, W4 bayrağa yazılmaz, 12'nin sonucundan gelir.
static func world_of(outs: Dictionary, fl: Dictionary) -> String:
	var ch12 := str(outs.get(12, ""))
	if (ch12 != "" and not ch12.begins_with("12B")) or not fl.has("world10"):
		return {"12.2": "W2", "12.3": "W3", "12.4": "W4", "12.6": "W4"}.get(ch12, "W1")
	return str(fl["world10"])


## Bölüm oynanmadan sonucu yazıldı mı: arşiv ve elçilik dalı (10A.1, 10G.1) 11'i atlar ama kod için sonucunu kendisi yazar.
static func skipped(ch: int, outs: Dictionary) -> bool:
	return ch == 11 and str(outs.get(10, "")) in ["10A.1", "10G.1"]


## Kartların sorduğu ama finale gelene dek değişen bilgiler, o bölümün başındaki kayıttan: Paşa'nın mektubu (9'da geri
## verilebilir), Kural Sadakati ile Büro Baskısı (7'nin başı), Niko'nun leblebiyi 4'te mi 6'da mı tattığı.
static func _kayittan(snaps: Dictionary, outs: Dictionary, fl: Dictionary) -> Dictionary:
	var bas := {}
	for ch: int in [6, 7, 9]:
		bas[ch] = (snaps.get(ch, {}) as Dictionary).get("flags", {})
	var baski := int(bas[7].get("buro_baskisi", 0))
	var bizans := str(outs.get(6, "")).begins_with("6b")
	var az: bool = not fl.get("nihat_dismissed", false)
	var bol := {}      # 8-11'in başında Nihat'la durum (_nihat_sonra)
	for ch: int in [8, 9, 10, 11]:
		var f: Dictionary = (snaps.get(ch, {}) as Dictionary).get("flags", {})
		if not f.is_empty():
			bol[ch] = {"hn_rel": int(f.get("hn_rel", 0)), "kural": bool(f.get("nihat_rulefree", false)), "sadakat": int(f.get("sadakat", 60)),
				"baski": int(f.get("buro_baskisi", 0))}
	return {"rv_bas": bol, "rv_mektup": bool(bas[9].get("candarli_letter", false)), "rv_sadakat7": int(bas[7].get("sadakat", 60)),
		"rv_niko4": bool(bas[6].get("niko_friend", false)), "rv_baski3": az and not bizans and baski < 1,
		"rv_baski6": az and bizans and baski < 2 and not fl.get("giustiniani_warned", false)}


## Kartın durduğu adım ve "dene" düğmesinin döneceği bölüm: [adım, bölüm]; hepsi tuttuysa [-1, 15]. Sonraki bir adımın
## kapısı daha erken bir bölümde açılıyorsa (Nihat'ın seçeneği 3, 5 ya da 7'de) önce orası gösterilir: yoksa oyuncu 12'yi
## düzeltip 14'e gelir, seçeneği yine kapalı bulur.
static func next_try(route: Array, outs: Dictionary, fl: Dictionary, reached: Array) -> Array:
	var adim := -1
	var back := 15
	for i in route.size():
		if step_ok(route[i], outs, fl):
			continue
		var b := rewind_chapter(route[i], fl, reached, route_side(route), outs)
		if adim < 0 or GameState.play_order(b) < GameState.play_order(back):
			adim = i
			back = b
	# Seçenek bugün açık olsa da dönülen yerden 11'e gelene dek yeniden kapanabilir: kapanacaksa onu açan bölüme dönülür
	if adim >= 0 and GameState.play_order(back) >= 8.0 and GameState.play_order(back) <= 11.0:
		for i in route.size():
			if not route[i].get("nihat", false):
				continue
			var b := rewind_chapter(route[i], _nihat_sonra(route, outs, fl, back), reached, route_side(route), outs)
			if GameState.play_order(b) < GameState.play_order(back):
				adim = i
				back = b
	return [adim, back]


## 8-11'den birine dönülüp rota izlenince 14'e varıldığında Nihat'la durum: 11'de açılan kural defteri geri alınır, Hikmet
## makineye bindiyse (8.4) 11'deki kavga ilişkiyi yeniden düşürür. Arşiv ve elçilik dalı 11'i oynatmaz.
static func _nihat_sonra(route: Array, outs: Dictionary, fl: Dictionary, back: int) -> Dictionary:
	var b: Dictionary = (fl.get("rv_bas", {}) as Dictionary).get(back, {})
	if b.is_empty():
		return fl
	var on_bir := true
	for step: Dictionary in route:
		if int(step["ch"]) == 10 and step.has("ok") and skipped(11, {10: step["ok"][0]}):
			on_bir = false
	var bindi := str(outs.get(8, "")) == "8.4" and back > 8
	var yardim: bool = on_bir and int(b["sadakat"]) < 35 and not bindi and str(outs.get(7, "")) != "7.2" and not fl.get("niko_friend", false)
	var r := fl.duplicate()
	r["hn_rel"] = int(b["hn_rel"]) - (1 if on_bir and bindi else 0)
	r["rv_kavga"] = on_bir and bindi
	r["nihat_rulefree"] = bool(b["kural"]) or yardim
	r["hikmet_fate"] = "H1"      # 13 yeniden oynanır
	return r


## 7'ye ya da öncesine dönülürken: rotanın istediği Nihat seçeneği o bölümün başında henüz açık değil, yeniden açılması gerek
static func _nihat_reopen(route: Array, back: int) -> bool:
	if GameState.play_order(back) > 7.0:
		return false
	var basta: Dictionary = (GameState._snapshots.get(back, {}) as Dictionary).get("flags", {})
	for step: Dictionary in route:
		if step.get("nihat", false):
			return not ("14.4" in step["ok"] and int(basta.get("hn_rel", 0)) >= 1)
	return false


## Nihat'ın raporunda istenen seçeneği açan bölüm (14: zaten açık). Tahrifat (14.2) Yönetmelik Duvarı'yla: Sadakat 35'in
## altında olmalı, 7'nin çay molası ya da sohbeti 10 düşürür. İstifa (14.4) Hikmet'le arası iyiyse ve Hikmet döndüyse: 3'te
## çay, kartviziti bıraktıysa 5'te telefon; 11'deki kavga (11.5, Hikmet makineye bindiyse) ilişkiyi bir düşürür.
static func _nihat_chapter(ok: Array, outs: Dictionary, fl: Dictionary) -> int:
	var hn := int(fl.get("hn_rel", 0))
	var ch := 3
	if "14.2" in ok:
		if fl.get("nihat_rulefree", false):
			return 14
		if int(fl.get("rv_sadakat7", 60)) < 45:
			ch = 7
	if "14.4" in ok:
		if hn >= 1:
			return 13 if str(fl.get("hikmet_fate", "H1")) == "H3" else 14
		if hn == 0 and bool(fl.get("rv_kavga", str(outs.get(11, "")) == "11.5")):
			return 8
		if fl.get("nihat_card", false):
			ch = maxi(ch, 5)
	return ch


## Görülen finaller: yalnız 27 finalden olanlar (kırmızı düğmenin erken sonu da finals_seen'e yazılır, sayılmaz).
static func seen_count() -> int:
	var n := 0
	for id in FINALS_ORDER:
		if GameState.finals_seen.has(id):
			n += 1
	return n


## Rotanın istediği kuşatma tarafı: "O" (sonuç kimliği 17O.1 gibi), "B" ya da "" (iki taraftan da olur).
static func route_side(route: Array) -> String:
	var taraf := ""
	for step: Dictionary in route:
		if not int(step["ch"]) in BolumSirasi.ORDER or not step.has("ok"):
			continue
		for id: String in step["ok"]:
			if id.get_slice(".", 0).ends_with("O"):
				return "O"
		taraf = "B"
	return taraf


## Bu oyunda tanığın tarafı (kaza rotasında evinin tarafı)
static func _taraf(fl: Dictionary) -> String:
	var dt: Dictionary = fl.get("siege_detour", {})
	return str(dt.get("from", fl.get("siege_side", "B")))


## Bir bölümden finale (15) kadar oynanacak bölüm sayısı, o bölüm dahil: ana hikâye ve kuşatmanın o taraftaki sayfaları.
static func chapters_left(back: int, taraf: String) -> int:
	var n := 0
	var hepsi: Array = range(1, 16)
	hepsi.append_array(BolumSirasi.chapters(taraf))
	for ch: int in hepsi:
		if GameState.play_order(ch) >= GameState.play_order(back):
			n += 1
	return maxi(n, 1)


## Bu adımı değiştirmek için dönülecek bölüm. Nihat adımı: seçenek hiç açılmadıysa açıldığı bölüme dönülür (_nihat_chapter).
## Adımın bölümüne bu oyunda hiç gelinmediyse (dal başarıyla bitince 11/12 atlanır) yol ayrımı olan Bölüm 9'a, Tolga
## tutuklandığı için gelinmediyse (11.1) 11'e dönülür.
## taraf: rotanın istediği kuşatma tarafı (route_side). Bu oyunun tarafı değilse o finale kuşatmanın içinden ulaşılmaz:
## tarafın seçildiği Büro önsözüne dönülür (önsözü ayrı kaydetmeyen eski kayıtta eskisi gibi).
static func rewind_chapter(step: Dictionary, fl: Dictionary, reached: Array, taraf := "", outs := {}) -> int:
	var ch := int(step["ch"])
	if ch in BolumSirasi.ORDER and taraf != "" and taraf != _taraf(fl) and BolumSirasi.BUREAU in reached:
		return BolumSirasi.BUREAU
	if step.get("nihat", false):
		ch = _nihat_chapter(step["ok"], outs, fl)
	elif str(step.get("flag", "")) == "nihat_dismissed":
		# Karar 11'in başındaki baskıya bakar (chapter11._lost); 11'in kendi artırdığı sayılmaz
		var baski := int(((fl.get("rv_bas", {}) as Dictionary).get(11, {}) as Dictionary).get("baski", fl.get("buro_baskisi", 0)))
		if str(outs.get(7, "")) != "7.2" or baski < 4:
			ch = 7
		elif str(outs.get(10, "")) in ["10L.3", "10A.2"]:
			ch = 9      # Nihat Tolga'yı topraktan çıkardı ya da arşivde tanıdı: iz kaybolmaz (chapter11._ready)
	if not (ch in reached) and ch >= BolumSirasi.FIRST:
		# Kuşatma adımı (taraf ya da şehrin düşmediği sabah yüzünden oynanmamış): taraf Büro'da (Bölüm 17) seçilir
		ch = BolumSirasi.FIRST if BolumSirasi.FIRST in reached else 9
	elif not (ch in reached) and ch >= 10:
		var tutuklu := str(outs.get(11, "")) == "11.1" and (ch == 13 or ch == 12 and not str(outs.get(10, "")) in DAL)
		ch = 11 if tutuklu else 9
	var best := 1
	for r in reached:
		if GameState.play_order(int(r)) <= GameState.play_order(ch) and GameState.play_order(int(r)) > GameState.play_order(best):
			best = int(r)
	return best


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font_title = load(Hud.FONT_TITLE)
	if outcomes.is_empty():
		outcomes = GameState.chapter_outcomes.duplicate()
	if flags.is_empty():
		flags = GameState.flags.duplicate()
	flags.merge(_kayittan(GameState._snapshots, outcomes, flags), true)
	_build()


func _label(text: String, size: int, color: Color, parent: Control, title := false, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if title:
		l.add_theme_font_override("font", _font_title)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _box(bg: Color, radius := 14, border := Color(0, 0, 0, 0), bw := 0, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.75
	s.content_margin_bottom = pad * 0.75
	return s


func _button(text: String, cb: Callable, parent: Control, strong := false, size := 13) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", size)
	var base := C_STAMP if strong else Color(1, 1, 1, 0.08)
	b.add_theme_color_override("font_color", Color.WHITE if strong else Color("f2e6c9"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _box(base, 8, Color(0, 0, 0, 0), 0, 9))
	b.add_theme_stylebox_override("hover", _box(base.lightened(0.15), 8, C_GOLD, 2, 9))
	b.add_theme_stylebox_override("focus", _box(base.lightened(0.15), 8, C_GOLD, 2, 9))
	b.add_theme_stylebox_override("pressed", _box(base.darkened(0.2), 8, C_GOLD, 2, 9))
	b.pressed.connect(func():
		Audio.sfx("ui_confirm", -8.0)
		cb.call())
	b.focus_entered.connect(func(): Audio.sfx("ui_select", -16.0))
	parent.add_child(b)
	if _first_btn == null:
		_first_btn = b
	return b


static func _outcome_label(id: String) -> String:
	var k := "FLOW_" + id.replace(".", "_").to_upper()
	var t := TranslationServer.translate(k)
	if t == k:
		return id
	return GameState.fill_outcomes(t.trim_prefix(GameState.display_outcome(id) + " ").trim_prefix(id + " "))


static func _chapter_title(n: int, outcome_id := "") -> String:
	var key := "UI_CH%d_TITLE" % n
	for pre in ["10Z", "10B", "10G", "10H", "10A", "10L", "12B"]:
		if outcome_id.begins_with(pre):
			key = "UI_CH%s_TITLE" % pre
	if n == 10 and (outcome_id == "" or outcome_id.begins_with("10O")):
		key = "UI_CH10O_TITLE"
	# Sayfanın o tarafa özgü başlığı varsa o (17O.1 → "UI_CH17O_TITLE")
	var kendi := "UI_CH%s_TITLE" % outcome_id.get_slice(".", 0).to_upper()
	if String(TranslationServer.translate(kendi)) != kendi:
		key = kendi
	var t := String(TranslationServer.translate(key))
	return _cap(t.split("—")[-1].strip_edges() if "—" in t else t)


## "BÜYÜK ATIŞ" -> "Büyük Atış" (Türkçe I/İ doğru küçülür)
static func _cap(s: String) -> String:
	var tr_ := TranslationServer.get_locale().begins_with("tr")
	var out: PackedStringArray = []
	for w in s.split(" ", false):
		if w.to_upper() != w or w.is_valid_int() or w.contains("-") and w.to_upper() == w and w.length() < 7:
			out.append(w)
			continue
		var low := BolumSirasi.lower(w)
		var first := low.substr(0, 1)
		first = ("İ" if first == "i" else ("I" if first == "ı" else first.to_upper())) if tr_ else first.to_upper()
		out.append(first + low.substr(1))
	return " ".join(out)


## Türkçe ek sayının okunuşuna uyar (1–49): 5'ten, 10'dan, 13'ten, 26'dan
static func _den(n: int) -> String:
	if n % 10 == 0:
		return ["den", "dan", "den", "dan", "tan"][clampi(n / 10, 0, 4)]
	return ["", "den", "den", "ten", "ten", "ten", "dan", "den", "den", "dan"][n % 10]


## "↺ Bölüm 25'ten dene · 6 bölüm": numara ekrandaki numaradır. Numarası olmayan bölüm (Büro önsözü) adıyla yazılır.
func _try_text(back: int, taraf: String) -> String:
	var n := chapters_left(back, taraf if back == BolumSirasi.BUREAU and taraf != "" else _taraf(flags))
	var no := GameState.display_no(back)
	if no.is_valid_int():
		var t := tr("UI_RV_TRY") % [int(no), n] if n != 1 else tr("UI_RV_TRY_1") % int(no)
		return t.replace(no + "'den", no + "'" + _den(int(no)))
	return "↺ %s · %s" % [GameMenu.chapter_title(back), tr("UI_RV_TRY").get_slice(" · ", 1) % n]


## Adımın okunur hâli: "Bölüm 10 · Büyük Atış: Büyük Patlama". taraf: rotanın tarafı (kuşatma numarası tarafa göre değişir)
func _step_text(step: Dictionary, taraf := "") -> String:
	var ch := int(step["ch"])
	var sn := BolumSirasi.number_of(ch, taraf)
	var head := tr("UI_RV_CHAPTER") % (str(sn) if sn > 0 else GameState.display_no(ch))
	if step.has("key"):
		return "%s · %s" % [head, tr(step["key"])]
	if step.get("nihat", false):
		var ids: Array = step["ok"]
		return "%s · %s (%s)" % [head, tr("UI_RV_NIHAT"), " / ".join(ids.map(func(i): return _outcome_label(i)))]
	if step.has("direnc"):
		return "%s · %s: %s" % [head, _chapter_title(10, "10H"), tr("UI_RV_DIRENC") % int(step["direnc"])]
	if step.has("direnc_min"):
		return "%s · %s: %s · %s" % [head, _chapter_title(10, "10H"), _outcome_label(step["ok"][0]), tr("UI_RV_DIRENC") % int(step["direnc_min"])]
	if step.get("dunya", false) and step_ok(step, outcomes, flags) and not str(outcomes.get(ch, "")) in step["ok"]:
		# Dünya 12'de değil bir dalda (10) ya da kuşatmada (26.3) değişti: orası yazılır
		var yer := 26 if str(outcomes.get(26, "")) == "26.3" else 10
		return _step_text({"ch": yer, "ok": [str(outcomes.get(yer, ""))]}, taraf)
	if step.has("not"):
		return "%s · %s" % [head, tr("UI_RV_NOT") % " / ".join((step["not"] as Array).map(func(i): return _outcome_label(i)))]
	var ok: Array = step["ok"]
	return "%s · %s: %s" % [head, _chapter_title(ch, ok[0]), " / ".join(ok.map(func(i): return _outcome_label(i)))]


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.09, 0.15, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	margin.add_child(root)

	# ---------------------------------------------------------------- başlık: bu final + ilerleme
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	root.add_child(head)
	var hl := VBoxContainer.new()
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_theme_constant_override("separation", 2)
	head.add_child(hl)
	_label(tr("UI_RV_KICKER"), 12, Color(1, 1, 1, 0.55), hl)
	_label(tr("UI_CH15_FINAL_" + final_id.to_upper()), 30, C_GOLD, hl, true)
	_label(tr(sub_key(final_id, str(GameState.flags.get("hikmet_fate", "H1")))), 13, Color(1, 1, 1, 0.8), hl)
	var hr := VBoxContainer.new()
	hr.custom_minimum_size = Vector2(240, 0)
	hr.add_theme_constant_override("separation", 6)
	head.add_child(hr)
	var total := Achievements.FINALS_TOTAL
	var seen := seen_count()
	var cnt := _label(tr("UI_RV_SEEN") % [seen, total], 20, Color.WHITE, hr, true, false)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bar := ProgressBar.new()
	bar.max_value = total
	bar.value = seen
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(240, 9)
	bar.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.12), 7, Color(0, 0, 0, 0), 0, 0))
	bar.add_theme_stylebox_override("fill", _box(C_GOLD, 7, Color(0, 0, 0, 0), 0, 0))
	hr.add_child(bar)
	var left_n := total - seen
	var sub := _label(tr("UI_RV_LEFT") % left_n if left_n > 0 else tr("UI_RV_ALL"), 12, Color(1, 1, 1, 0.65), hr)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Büyük bir dal yaşandı ama Nihat tarihi düzeltti: bunu açıkça söyle (en sık "neden bu final?" sorusu)
	var world := world_of(outcomes, flags)
	if final_id == "fixed_mostly" and WORLD_FINAL.has(world):
		var lost: String = WORLD_FINAL[world]
		var note := PanelContainer.new()
		note.add_theme_stylebox_override("panel", _box(Color(0.78, 0.15, 0.18, 0.22), 10, C_STAMP, 2, 10))
		root.add_child(note)
		var nv := VBoxContainer.new()
		note.add_child(nv)
		_label(tr("UI_RV_LOST_WORLD") % tr("UI_CH15_FINAL_" + lost.to_upper()), 15, Color.WHITE, nv, true)
		_label(tr("UI_RV_LOST_HOW"), 12, Color(1, 1, 1, 0.8), nv)

	# ---------------------------------------------------------------- gövde: yol + kaçırılanlar
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)
	_build_path(body)
	_build_missed(body)

	# ---------------------------------------------------------------- alt çubuk
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	root.add_child(foot)
	_label(tr("UI_RV_FOOT"), 12, Color(1, 1, 1, 0.5), foot).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alt.append(_button(tr("UI_RV_JOURNEY"), func(): finished.emit("journey", 0), foot))
	_alt.append(_button(tr("UI_RV_MAP"), func(): OS.shell_open("https://tradersentertainment.github.io/nothistorygamedemo/story.html?lang=" + TranslationServer.get_locale().substr(0, 2)), foot))
	_alt.append(_button(tr("UI_RV_MENU"), func(): finished.emit("menu", 0), foot))
	_focus_top.call_deferred()


## İlk odak en yakın finalin "dene" düğmesinde; listeler en üstten başlar (odak kaydırması düzeltilir)
func _focus_top() -> void:
	var f := _primary if _primary else _first_btn
	if f:
		f.grab_focus()
	for i in 2:
		await get_tree().process_frame
		for sc in find_children("*", "ScrollContainer", true, false):
			(sc as ScrollContainer).scroll_vertical = 0
	_komsular()


## Kol/ok tuşuyla gezinme: Godot'nun yakınlık araması uzun listede atlıyor, alttaki üç düğmeye hiç inmiyordu. Sütunlar
## (yolun, sol kartlar, sağ kartlar) yukarıdan aşağı sıralı; en alttan alt çubuğa inilir.
func _komsular() -> void:
	var sut: Array = []
	for sc in find_children("*", "ScrollContainer", true, false):
		var sol: Array = []
		var sag: Array = []
		var orta := (sc as Control).get_global_rect().get_center().x
		var iki: bool = (sc as Node).get_child(0) is GridContainer
		for b in (sc as Node).find_children("*", "Button", true, false):
			(sag if iki and (b as Control).get_global_rect().position.x > orta else sol).append(b)
		sut.append_array([sol, sag])
	sut = sut.filter(func(l: Array) -> bool: return not l.is_empty())
	var bag := func(a: Control, yon: String, b: Control) -> void:
		a.set("focus_neighbor_" + yon, a.get_path_to(b))
	for si in sut.size():
		var l: Array = sut[si]
		for i in l.size():
			bag.call(l[i], "top", l[maxi(i - 1, 0)])
			bag.call(l[i], "bottom", l[i + 1] if i < l.size() - 1 else _alt[mini(si, _alt.size() - 1)])
			for yan: Array in [["left", si - 1], ["right", si + 1]]:
				var hedef: Control = l[i]
				if int(yan[1]) >= 0 and int(yan[1]) < sut.size():
					var en := INF
					for o: Control in sut[int(yan[1])]:
						var dy := absf(o.global_position.y - (l[i] as Control).global_position.y)
						if dy < en:
							en = dy
							hedef = o
				bag.call(l[i], str(yan[0]), hedef)
	for i in _alt.size():
		if not sut.is_empty():
			bag.call(_alt[i], "top", (sut[mini(i, sut.size() - 1)] as Array).back())
		bag.call(_alt[i], "bottom", _alt[i])
		bag.call(_alt[i], "left", _alt[maxi(i - 1, 0)])
		bag.call(_alt[i], "right", _alt[mini(i + 1, _alt.size() - 1)])


## Sol: bu oyunda finali etkileyen kararlar, her birinden yeniden oynama.
func _build_path(parent: Control) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(330, 0)
	panel.add_theme_stylebox_override("panel", _box(C_PAPER, 12, Color(0, 0, 0, 0), 0, 12))
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	_label(tr("UI_RV_PATH"), 19, C_INK, v, true)
	_label(tr("UI_RV_PATH_SUB"), 12, C_MUTED, v)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	sc.add_child(list)
	var reached := GameState.reached_chapters(GameState.run_data())
	for ch in KEY_CHAPTERS:
		if not outcomes.has(ch) or skipped(ch, outcomes):
			continue
		var o := str(outcomes[ch])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_theme_constant_override("separation", 0)
		row.add_child(txt)
		_label("%s · %s" % [tr("UI_RV_CHAPTER") % GameState.display_no(ch), _chapter_title(ch, o)], 12, C_MUTED, txt)
		_label("%s  %s" % [GameState.display_outcome(o), _outcome_label(o)], 13, C_INK, txt)
		if ch in reached:
			var b := _button("↺", func(): finished.emit("rewind", ch), row, false, 14)
			b.tooltip_text = tr("UI_RV_REPLAY")
			b.custom_minimum_size = Vector2(34, 28)
			b.add_theme_color_override("font_color", C_INK)
			b.add_theme_stylebox_override("normal", _box(C_PAPER2, 10, Color(0, 0, 0, 0), 0, 8))
		var sep := HSeparator.new()
		sep.add_theme_color_override("separator", Color(0, 0, 0, 0.08))
		list.add_child(sep)


## Sağ: kaçırılan finaller, en az tekrarla ulaşılabilenden başlayarak.
func _build_missed(parent: Control) -> void:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	parent.add_child(v)
	_label(tr("UI_RV_MISSED"), 19, Color.WHITE, v, true)
	_label(tr("UI_RV_MISSED_SUB"), 12, Color(1, 1, 1, 0.6), v)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	v.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	var reached := GameState.reached_chapters(GameState.run_data())
	var items: Array = []
	for fid in FINALS_ORDER:
		if fid == final_id:
			continue
		var route: Array = ROUTES[fid]
		if route.is_empty():
			items.append({"id": fid, "gap": -2, "back": 0, "unreached": false, "seen": GameState.finals_seen.has(fid)})
			continue
		var hedef := next_try(route, outcomes, flags, reached)
		var gap: int = hedef[0]
		items.append({"id": fid, "gap": gap, "back": hedef[1], "seen": GameState.finals_seen.has(fid),
			"unreached": gap >= 0 and int(route[gap]["ch"]) >= 10 and not int(route[gap]["ch"]) in reached})
	# Görülmemişler önce; her grupta en yakın (en geç bölümden dönülen) önce
	var own: String = WORLD_FINAL.get(world_of(outcomes, flags), "")
	items.sort_custom(func(a, b):
		if a["seen"] != b["seen"]:
			return not a["seen"]
		if (a["id"] == own) != (b["id"] == own):
			return a["id"] == own
		if (int(a["gap"]) == -2) != (int(b["gap"]) == -2):
			return int(b["gap"]) == -2
		return GameState.play_order(int(a["back"])) > GameState.play_order(int(b["back"])))
	for it in items:
		_final_card(grid, it)


## Bu oyunda tutmayan sessiz adım: hedef o olmasa da kartta yazılır, yoksa oyuncu hedefi düzeltip aynı finale döner. Hiç
## oynanmamış bölümün yasağı yazılmaz (tutuklanan oyuncu 13'ü görmedi: orada bir şeyi yanlış yapmış değil).
func _sessiz_engel(step: Dictionary) -> bool:
	return outcomes.has(int(step["ch"])) and not step_ok(step, outcomes, flags)


## Nihat'ın istenen seçeneğini yalnız Hikmet'in 1453'te kalması (13.5) mı kapatıyor: istifa (14.4) onsuz çıkmaz. Hedef 13'ten
## önceki bir adımsa bu da ayrıca yazılır.
func _hikmet_kaldi(step: Dictionary) -> bool:
	if not step.get("nihat", false) or str(outcomes.get(13, "")) != "13.5" or step_ok(step, outcomes, flags):
		return false
	return not "14.2" in step["ok"] or _nihat_chapter(step["ok"], outcomes, flags) == 13


func _final_card(grid: GridContainer, it: Dictionary) -> void:
	var fid: String = it["id"]
	var route: Array = ROUTES[fid]
	var gap: int = it["gap"]
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.06) if it["seen"] else Color(0.16, 0.17, 0.27, 1.0), 10, Color(1, 1, 1, 0.1), 1, 9))
	grid.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	card.add_child(h)
	var cov := TextureRect.new()
	cov.custom_minimum_size = Vector2(104, 58)
	cov.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cov.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var cp := "res://assets/art/covers/%s.jpg" % COVER.get(fid, "ch15")
	if ResourceLoader.exists(cp):
		cov.texture = load(cp)
	if it["seen"]:
		cov.modulate = Color(1, 1, 1, 0.5)
	cov.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(cov)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	var name := tr("UI_CH15_FINAL_" + fid.to_upper())
	_label(("✓ " if it["seen"] else "") + name, 15, C_GOLD if not it["seen"] else Color(1, 1, 1, 0.55), v, true)
	if not it["seen"]:
		var tk := "UI_RV_TEASE_" + fid.to_upper()
		if tr(tk) != tk:      # metni yazılmamış final: anahtar adı ekrana çıkmasın
			_label(tr(tk), 13, Color(1, 1, 1, 0.85), v)
	if gap == -2:
		_label(tr("UI_RV_SECRET"), 12, Color(1, 1, 1, 0.6), v)
		return
	# Rota: tutan adımlar ✓, ilk değiştirilecek karar →, sonrakiler ve tutmayan öbür koşullar ·
	var sessiz := {}      # aynı yazı iki koşuldan gelebilir (night_shift'te 7.2)
	for i in route.size():
		if i != gap and (route[i].get("sus", false) or route[i].has("eger")):
			var engel := _step_text(route[i], route_side(route))
			if not _sessiz_engel(route[i]) or sessiz.has(engel) or gap >= 0 and engel == _step_text(route[gap], route_side(route)):
				continue
			sessiz[engel] = true
		if i != gap and _hikmet_kaldi(route[i]):
			_label("· " + _step_text({"ch": 13, "not": ["13.5"]}), 12, Color(1, 1, 1, 0.6), v)
		var mark := "→" if i == gap else ("✓" if (gap < 0 or i < gap) and step_ok(route[i], outcomes, flags) else "·")
		var col := Color(0.55, 0.85, 0.6) if mark == "✓" else (Color.WHITE if mark == "→" else Color(1, 1, 1, 0.6))
		_label("%s %s" % [mark, _step_text(route[i], route_side(route))], 12, col, v)
	if it["unreached"] and int(it["back"]) == 9:
		_label(tr("UI_RV_UNREACHED") % GameState.display_no(int(route[gap]["ch"])), 12, Color(1, 0.8, 0.5), v)
	var back: int = it["back"]
	var hedef := _step_text(route[gap], route_side(route)) if gap >= 0 else ""
	var hedef_ch := int(route[gap]["ch"]) if gap >= 0 else 0
	if gap >= 0 and route[gap].get("nihat", false) and back < 14:
		# Hikmet 1453'te kaldıysa (13.5) ya da makineye binip Nihat'la kavga ettiyse (8.4) istifayı kapatan o karardır
		if back in [8, 13]:
			hedef = _step_text({"ch": back, "not": ["8.4" if back == 8 else "13.5"]})
			hedef_ch = back
			_label("→ " + hedef, 12, Color(1, 0.8, 0.5), v)
		else:
			_label(tr("UI_RV_NIHAT_HOW"), 12, Color(1, 0.8, 0.5), v)
	elif gap >= 0 and _nihat_reopen(route, back):
		_label(tr("UI_RV_NIHAT_HOW"), 12, Color(1, 0.8, 0.5), v)
	if gap >= 0:
		var b := _button(_try_text(back, route_side(route)), func():
			GameState.review_goal = {"final": fid, "step": hedef, "ch": hedef_ch}
			finished.emit("rewind", back), v, not it["seen"], 12)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if _primary == null and not it["seen"]:
			_primary = b
