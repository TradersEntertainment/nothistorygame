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
	"ayasofya": {"ad": "ayasofya", "uyum": "boy", "boy": 36.6, "on": "-z", "etek": 0.0, "not": ""},
	# --- kiliseler / manastırlar ---
	"aya_irini": {"ad": "aya_irini", "on": "-z", "not": ""},
	"sergios": {"ad": "sergios", "on": "-z", "not": ""},
	"havariyun": {"ad": "havariyun", "on": "-z", "not": ""},
	"pantokrator": {"ad": "pantokrator", "on": "-z", "not": ""},
	"khora": {"ad": "khora", "on": "-z", "not": ""},
	"pammakaristos": {"ad": "pammakaristos", "on": "-z", "not": ""},
	"lips": {"ad": "lips", "on": "-z", "not": ""},
	"pantepoptes": {"ad": "pantepoptes", "on": "-z", "not": ""},
	"kalenderhane": {"ad": "kalenderhane", "on": "-z", "not": ""},
	"gul": {"ad": "gul", "on": "-z", "not": ""},
	"vefa": {"ad": "vefa", "on": "-z", "not": ""},
	"myrelaion": {"ad": "myrelaion", "on": "-z", "not": ""},
	"andreas": {"ad": "andreas", "on": "-z", "not": ""},
	"diomedes": {"ad": "diomedes", "on": "-z", "not": ""},
	"peribleptos": {"ad": "peribleptos", "on": "-z", "not": ""},
	"studios": {"ad": "studios", "on": "-z", "not": ""},
	"petra": {"ad": "petra", "on": "-z", "not": ""},
	"blakhernai_kilise": {"ad": "blakhernai_kilise", "on": "-z", "not": ""},
	# --- saray / anıt ---
	"tekfur": {"ad": "tekfur", "on": "-z", "not": ""},
	"bukoleon": {"ad": "bukoleon", "on": "-z", "not": ""},
	"galata_kulesi": {"ad": "galata_kulesi", "on": "-z", "not": ""},
	"palazzo_comune": {"ad": "palazzo_comune", "on": "-z", "not": ""},
	"san_domenico": {"ad": "san_domenico", "on": "-z", "not": ""},
	"san_francesco": {"ad": "san_francesco", "on": "-z", "not": ""},
	"san_benedetto": {"ad": "san_benedetto", "on": "-z", "not": ""},
	"san_michele": {"ad": "san_michele", "on": "-z", "not": ""},
	"galata_loca": {"ad": "galata_loca", "on": "-z", "not": ""},
	"ceneviz_evi": {"ad": "ceneviz_evi", "on": "-z", "not": ""},
	"galata_ambar": {"ad": "galata_ambar", "on": "-z", "not": ""},
	"anemodoulion": {"ad": "anemodoulion", "on": "-z", "not": ""},
	"arkadius": {"ad": "arkadius", "on": "-z", "not": ""},
	"markianos": {"ad": "markianos", "on": "-z", "not": ""},
	"philadelphion": {"ad": "philadelphion", "on": "-z", "not": ""},
	"milion": {"ad": "milion", "on": "-z", "not": ""},
	"polyeuktos": {"ad": "polyeuktos", "on": "-z", "not": ""},
	"zeuksippos": {"ad": "zeuksippos", "on": "-z", "not": ""},
	"nea": {"ad": "nea", "on": "-z", "not": ""},
	"kopru": {"ad": "kopru", "on": "-z", "not": ""},
	"degirmen": {"ad": "degirmen", "on": "-z", "not": ""},
	"kayikhane": {"ad": "kayikhane", "on": "-z", "not": ""},
}

## Çıkarılanlar (kimlik → gerekçe; rapora da yazılır): bugünkü kurucu kalır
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
	return out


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
