class_name GModelEsleme
extends RefCounted
## G24: İstanbul v2 anıtı (IstSehir kimliği) → G-model eşlemesi. Bütün kayıtlar elle, yakın kareye bakılarak doğrulandı
## (docs/_kanit_gmodel24/kare/yakin_<kimlik>*.jpg; ölçüm tests/_model/gmodel24_olc.tscn).
##
## Alanlar:
##   ad      paketteki model (assets/models/g/katalog.json anahtarı; yalnız "onayli")
##   uyum    "ayak" (yatay kutu hedef ayak izine sığar, en-boy korunur) | "boy" (yükseklik) | "olcek"
##   ayak    hedef ayak izi (yerel x, z metre): bugünkü kurucunun GÖVDE izi (döşeme/avlu hariç; gmodel24_olc ölçümü),
##           üst sınır gercek_olcu × k (DÜZELTME 14). Sokak önbelleği ve ev damgası gercek_olcu × k'den: değişmez.
##   boy     uyum "boy" için yükseklik; "ayak" ile birlikte verilirse üst sınır
##   on      modelin ön yüzünün kendi eksenindeki yönü ("+z", "-z", "+x", "-x"); yerel −z'ye çevrilir (kurucuların ön
##           yüzü yerel −z)
##   yaw     ek dönüş (derece)
##   ofs     yerel kaydırma (Vector3)
##   etek    taban eteği (döşeme levhası) payı: ayak izinin bu kadar metre dışına taşar (0: etek yok)
##   not     karar notu
##
## Bileşik anıtlar (gövde = bir parça): "parca" alanı → kurucu kendi modülünün `govdesiz` bayrağıyla bir parçası
## olmadan kurulur, model o parçanın yerine (ayrıntı aşağıda, BILESIK).

const ESLE := {
	# --- Ayasofya (IstSehir._make_aya; holder ölçeği yok, −103° dönüş korunur) ---
	"ayasofya": {"ad": "ayasofya", "ayak": Vector2(64.0, 74.0), "on": "+x", "etek": 0.0, "not": ""},
	# --- kiliseler / manastırlar ---
	"aya_irini": {"ad": "aya_irini2", "ayak": Vector2(28.4, 77.7), "boy": 32.7, "on": "+x", "not": "G26: bazilika (yeniden üretildi; apsis −z)"},
	"sergios": {"ad": "sergios", "ayak": Vector2(32.1, 34.6), "boy": 33.3, "on": "-z", "not": ""},
	"havariyun": {"ad": "havariyun", "ayak": Vector2(40.0, 40.0), "boy": 26.5, "on": "-z", "not": ""},
	"pantokrator": {"ad": "pantokrator", "ayak": Vector2(42.0, 42.0), "boy": 27.8, "on": "-z", "not": ""},
	"khora": {"ad": "khora", "ayak": Vector2(20.6, 25.5), "boy": 20.8, "on": "-z", "not": ""},
	"pammakaristos": {"ad": "pammakaristos", "ayak": Vector2(18.4, 24.0), "boy": 22.1, "on": "-z", "not": ""},
	"lips": {"ad": "lips", "ayak": Vector2(16.2, 22.6), "boy": 20.0, "on": "-z", "not": ""},
	"pantepoptes": {"ad": "pantepoptes", "ayak": Vector2(14.8, 11.1), "boy": 18.6, "on": "-z", "not": ""},
	"kalenderhane": {"ad": "kalenderhane", "ayak": Vector2(19.9, 16.5), "boy": 22.8, "on": "-z", "not": ""},
	"gul": {"ad": "gul", "ayak": Vector2(18.0, 14.8), "boy": 20.8, "on": "-x", "not": ""},
	"vefa": {"ad": "vefa", "ayak": Vector2(12.4, 9.4), "boy": 17.0, "on": "-x", "not": ""},
	"myrelaion": {"ad": "myrelaion", "ayak": Vector2(14.2, 18.3), "boy": 18.9, "on": "-x", "not": ""},
	"andreas": {"ad": "andreas", "ayak": Vector2(17.6, 15.8), "boy": 16.2, "on": "+z", "not": ""},
	"diomedes": {"ad": "diomedes", "ayak": Vector2(11.3, 10.9), "boy": 8.4, "on": "+z", "not": ""},
	"peribleptos": {"ad": "peribleptos", "ayak": Vector2(24.0, 24.0), "boy": 14.3, "on": "-x", "not": ""},
	"studios": {"ad": "studios", "ayak": Vector2(30.0, 44.0), "boy": 18.1, "on": "+z", "not": ""},
	"petra": {"ad": "petra", "ayak": Vector2(16.2, 23.4), "boy": 13.4, "on": "-z", "not": ""},
	"blakhernai_kilise": {"ad": "blakhernai_kilise", "ayak": Vector2(26.2, 23.6), "boy": 9.6, "on": "-z", "not": ""},
	# --- saray / anıt ---
	"tekfur": {"ad": "tekfur2", "ayak": Vector2(44.2, 32.2), "boy": 19.4, "on": "+x", "not": "G26: avlulu saray (yeniden üretildi)"},
	"bukoleon": {"ad": "bukoleon2", "ayak": Vector2(42.1, 28.7), "boy": 18.2, "etek": 0.0, "on": "+x", "not": "G26: uzun deniz cephesi (yeniden üretildi)"},
	"galata_kulesi": {"ad": "galata_kulesi", "uyum": "boy", "boy": 45.0, "on": "-z", "not": ""},
	"palazzo_comune": {"ad": "palazzo_comune", "ayak": Vector2(23.6, 15.2), "boy": 21.2, "on": "-x", "not": ""},
	"san_domenico": {"ad": "san_domenico", "ayak": Vector2(21.4, 32.9), "boy": 38.5, "on": "+z", "not": ""},
	"san_francesco": {"ad": "san_francesco", "ayak": Vector2(14.9, 20.4), "boy": 24.2, "on": "+z", "not": ""},
	"san_benedetto": {"ad": "san_benedetto", "ayak": Vector2(11.1, 16.0), "boy": 16.9, "on": "+z", "not": ""},
	"san_michele": {"ad": "san_michele", "ayak": Vector2(9.6, 16.0), "boy": 13.0, "on": "-z", "not": ""},
	"galata_loca": {"ad": "galata_loca", "ayak": Vector2(12.5, 7.0), "boy": 11.3, "on": "+x", "not": ""},
	"ceneviz_evi": {"ad": "ceneviz_evi", "ayak": Vector2(9.6, 11.7), "boy": 15.5, "on": "-z", "not": ""},
	"galata_ambar": {"ad": "galata_ambar", "ayak": Vector2(31.9, 14.7), "boy": 16.1, "on": "-z", "not": ""},
	"anemodoulion": {"ad": "anemodoulion", "uyum": "boy", "boy": 16.9, "on": "-z", "not": ""},
	"arkadius": {"ad": "arkadius", "uyum": "boy", "boy": 36.0, "on": "-z", "not": ""},
	"markianos": {"ad": "markianos", "uyum": "boy", "boy": 11.4, "on": "-z", "not": ""},
	"philadelphion": {"ad": "philadelphion", "ayak": Vector2(18.6, 16.2), "boy": 14.2, "on": "-z", "not": ""},
	"milion": {"ad": "milion", "ayak": Vector2(12.0, 12.0), "boy": 14.0, "on": "-z", "not": ""},
	"polyeuktos": {"ad": "polyeuktos2", "ayak": Vector2(35.4, 41.9), "boy": 11.0, "on": "-z", "not": "G26: yayılmış harabe alanı (yeniden üretildi)"},
	"zeuksippos": {"ad": "zeuksippos", "ayak": Vector2(25.0, 39.3), "boy": 11.2, "on": "-z", "not": ""},
	"nea": {"ad": "nea", "ayak": Vector2(24.7, 45.0), "boy": 28.1, "on": "-z", "not": ""},
	"kopru": {"ad": "kopru2", "ayak": Vector2(8.0, 21.1), "boy": 5.5, "etek": 0.0, "on": "-z", "not": "G26: tek gözlü taş köprü (yeniden üretildi)"},
	"degirmen": {"ad": "degirmen", "ayak": Vector2(8.9, 14.2), "boy": 9.2, "etek": 0.0, "on": "-z", "not": ""},
	"kayikhane": {"ad": "kayikhane", "ayak": Vector2(20.4, 11.3), "boy": 13.6, "etek": 0.0, "on": "-z", "not": ""},
}

## Bileşik anıtlar: yalnız bir parça değişir (meydan, döşeme, revak, spina platformu bugünkü gibi). Kimlik → parçalar
## (ad: model; parca: modülün `govdesiz` anahtarı). Konum ve boy IstSehir._gm_parca_hedef'te modülün kendi ölçülerinden.
const BILESIK := {
	"konstantin": [{"ad": "konstantin_sutun", "parca": "konstantin"}],
	"tauri": [{"ad": "tauri_tak", "parca": "tauri"}],
	"augustaion": [{"ad": "augustaion_sutun", "parca": "augustaion"}],
	"hipodrom": [{"ad": "dikili_tas", "parca": "dikili_tas"}, {"ad": "yilanli_sutun", "parca": "yilanli_sutun"},
		{"ad": "orme_dikili", "parca": "orme_dikili"}],
}

## Çıkarılanlar (kimlik → gerekçe; rapora da yazılır): bugünkü kurucu kalır. G26 (KARAR 3): dördü yeniden üretildi
## (bukoleon2, tekfur2, kopru2, polyeuktos2) ve yakın karelerle sınandı (docs/_kanit_mekan26/kare/anit/); sonuç ESKI_CIKAN'da.
const ESKI_CIKAN := {
	"bukoleon": "kötü: model yalnız ince bir cephe dilimi; bugünkü 42 m'lik deniz sarayının yerinde küçük ve tek başına kalıyor (yakin_bukoleon_tepe)",
	"tekfur": "kötü: model düz bir küp; surun kulelerine gömülüyor, bugünkü avlulu saray daha iyi okunuyor (yakin_tekfur_tepe)",
	"kopru": "kötü: model sarı-yeşil lekeli moloz yığını, köprü okunmuyor (yakin_kopru_tepe)",
	"polyeuktos": "kötü: harabe alanının döşemesi ve sütun tamburları kalkıyor, geniş boş bir arsanın ortasında küçük bir parça kalıyor (yakin_polyeuktos_tepe)",
}
const CIKAN := {}


static func kayit(id: String) -> Dictionary:
	if CIKAN.has(id):
		return {}
	return ESLE.get(id, {})


static func eslenen_ids() -> Array:
	var out: Array = []
	for id: String in ESLE:
		if not CIKAN.has(id):
			out.append(id)
	for id: String in BILESIK:
		if not CIKAN.has(id):
			out.append(id)
	return out


static func parcalar(id: String) -> Array:
	if CIKAN.has(id):
		return []
	return BILESIK.get(id, [])


## GModel.kur hedefi: tablodaki ayak/boy; yoksa verilen ölçüm (gmodel24_olc)
static func hedef(id: String, ayak_olc := Vector2.ZERO, boy_olc := 0.0) -> Dictionary:
	var e: Dictionary = kayit(id)
	var h := {"uyum": String(e.get("uyum", "ayak")), "on": String(e.get("on", "-z"))}
	if e.has("ayak"):
		h["ayak"] = e["ayak"]
	elif ayak_olc != Vector2.ZERO:
		h["ayak"] = ayak_olc
	if e.has("boy"):
		h["boy"] = e["boy"]
	elif String(h["uyum"]) == "boy" and boy_olc > 0.0:
		h["boy"] = boy_olc
	for a: String in ["yaw", "ofs", "olcek", "gomme"]:
		if e.has(a):
			h[a] = e[a]
	return h
