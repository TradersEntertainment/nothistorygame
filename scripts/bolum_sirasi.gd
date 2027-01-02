extends RefCounted
## BÖLÜM SIRASI: "bu bölümden sonra hangisi, numarası kaç, kartında ne yazar" sorusunun tek kapısı. Alt klasörlerdeki ortak kod
## (ui, autoload, combat, acikdunya, world) oyunun kendi sırasını buradan sorar; Siege'i yalnız 1453'ün bölümleri çağırır.
##   const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
##   BolumSirasi.number_of(28, "O")      BolumSirasi.next_path(17)      BolumSirasi.fill_number("Bölüm {N}")
## Yeni oyunda yalnız bu dosya değişir: aynı adlar o oyunun sırasını döndürür (sırası düz olan oyunda ORDER ve AFTER boş dizi,
## taraf "" olabilir). Burada kural yok, yalnız yönlendirme var: davranış siege.gd'dedir.

const ORDER := Siege.ORDER                  # özel sıradaki bölüm numaraları (oynanış sırasıyla)
const FIRST := Siege.FIRST
const AFTER := Siege.AFTER                  # sıradan sonra gelen ana hikâye bölümleri
const NUMBER_BASE := Siege.NUMBER_BASE      # sıranın ilk bölümünden önceki bölüm sayısı
const PROLOGUE := Siege.PROLOGUE            # sıranın önsözü (Büro)
const BUREAU := Siege.BUREAU                # önsözün kayıt numarası


# ---------------------------------------------------------------- sıra

## Hangi tarafın hikâyesi ("B", "O"; tek taraflı oyunda "")
static func side() -> String:
	return Siege.side()


static func chapters(for_side := "") -> Array[int]:
	return Siege.chapters(for_side)


static func scene_path(ch: int, for_side := "") -> String:
	return Siege.scene_path(ch, for_side)


## Bu tarafın ilk sahnesi
static func first_path() -> String:
	return Siege.first_path()


## Sıradaki sahne; sıra bittiyse "". Kaydı ilerletir (sapma bayrakları): yalnız gerçekten geçerken çağır
static func next_path(ch: int) -> String:
	return Siege.next_path(ch)


## Sıradaki sahne, kayda dokunmadan
static func next_peek(ch: int) -> String:
	return Siege.next_peek(ch)


## Sıra bitince dönülen sahne
static func return_path() -> String:
	return Siege.return_path()


## Bu sahneden sonra açılacak sahne, kayda dokunmadan ("": bilinmiyor). Yalnız dosyaları önden okumak içindir (OndenDosya.sessizce):
## yanılırsa zararı yok, geçişi yine bölümün kendisi yapar
const DUZ := {"chapter0": "chapter1", "chapter1": "chapter2", "chapter2": "chapter3", "chapter3": "chapter4", "chapter4": "chapter5", "chapter5": "chapter6",
	"chapter6": "chapter7", "chapter7": "chapter8", "chapter8y": "chapter9", "chapter10": "chapter11", "chapter10b": "chapter11", "chapter10h": "chapter11",
	"chapter10l": "chapter11", "chapter10z": "chapter11", "chapter13": "chapter14", "chapter14": "chapter15", "chapter16": "chapter14"}

static func sonraki_sahne(sahne: Node) -> String:
	if sahne == null or sahne.scene_file_path == "":
		return ""
	var ad := sahne.scene_file_path.get_file().get_basename()
	if DUZ.has(ad):
		return "res://scenes/%s.tscn" % DUZ[ad]
	var sabit: Dictionary = (sahne.get_script() as Script).get_script_constant_map() if sahne.get_script() != null else {}
	if sabit.has("NEXT_SCENE"):
		return String(sabit["NEXT_SCENE"].get(sahne.get("_outcome"), ""))
	if sahne.has_method("_next_scene"):
		var f: Dictionary = GameState.flags      # kuşatma kapısı (Siege.gate) bayrak yazar: geri alınır
		var eski := f.duplicate()
		var p := String(sahne.call("_next_scene"))
		f.clear()
		f.merge(eski)
		return p
	if ad in ["chapter12", "chapter12b"]:
		return "res://scenes/chapter13.tscn" if GameState.flags.get("siege_done", false) else PROLOGUE
	var no := ad.trim_prefix("chapter").to_int()
	return next_peek(no) if no in ORDER else ""


# ---------------------------------------------------------------- numara ve yazı

static func number_of(ch: int, for_side := "") -> int:
	return Siege.number_of(ch, for_side)


## Yazıdaki {N} ve {N13} gibi yer tutucuları bölüm numarasıyla doldurur
static func fill_number(text: String, scene := "") -> String:
	return Siege.fill_number(text, scene)


## "Önceki / Sırada" satırı; kind: "PREV" ya da "NEXT"
static func recap(scene: String, kind: String) -> String:
	return Siege.recap(scene, kind)


static func jump_label(path: String) -> String:
	return Siege.jump_label(path)


static func jump_from_label() -> String:
	return Siege.jump_from_label()


static func sayfa_yazi(on_ek: String, ch: int, taraf := "") -> String:
	return Siege.sayfa_yazi(on_ek, ch, taraf)


static func lower(s: String) -> String:
	return Siege.lower(s)


static func upper(s: String) -> String:
	return Siege.upper(s)


## Bölüm adı menüde: "THE CHRONO-MATIC" -> "The Chrono-Matic"
static func baslik(s: String) -> String:
	return Siege.baslik(s)


# ---------------------------------------------------------------- sonuç ve dosya sayfası

## Bölümün oynanmış sonucu ("36.2"); oynanmadıysa ""
static func outcome(ch: int) -> String:
	return Siege.outcome(ch)


static func tutuklu() -> bool:
	return Siege.tutuklu()


static func kadri_ally() -> bool:
	return Siege.kadri_ally()


static func page_total() -> int:
	return Siege.page_total()


static func page_count() -> int:
	return Siege.page_count()


static func kose_karti(hud: CanvasLayer, ch: int, sonuc_yazi := "") -> void:      # hud'un türü yazılmaz: yazılırsa açılışta bütün oyun derlenir
	Siege.kose_karti(hud, ch, sonuc_yazi)


static func kagit(hud: CanvasLayer, ch: int) -> PanelContainer:
	return Siege.kagit(hud, ch)


static func damga(hud: CanvasLayer) -> Label:
	return Siege.damga(hud)


static func damga_koy(stamp: Label, paper: Control) -> void:
	Siege.damga_koy(stamp, paper)
