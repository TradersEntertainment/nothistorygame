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
