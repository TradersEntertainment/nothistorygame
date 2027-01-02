extends RefCounted
## BÖLÜM BİLGİSİ: kapak, eldeki eşya, yüz kipi, gün gibi bölüme bağlı bilgi tek yerden okunur; ortak dosyaya bölüm adı yazılmaz.
## Sıra: sahnenin kendi metası (chapterX.tscn içinde `metadata/hold = ["tape"]`), sonra aşağıdaki KART satırı, sonra çağıranın eski
## tablosu (yedek).   const Bolum := preload("res://scripts/veri/bolum_bilgisi.gd")
##   Bolum.sahneden(get_tree().current_scene, "hold", yedek)      # açık sahne
##   Bolum.yoldan("res://scenes/chapter43o.tscn", "cover", yedek) # sahne açılmadan (yükleme ekranı, menü, harita): yalnız KART
## Alanlar: cover "ch43o" (assets/art/covers) · hold ["tape", "lighter"] (elde ne durur, sırayla) · el_bos true (savaş: el boş başlar)
##   kip "gergin" (yuz_duygu.gd KIP) · gun [gün, ay, saat] ve gun_son (gok_takvimi.gd) · ses: music, ambience, steps (audio.gd okur)
## cover, gun ve gun_son sahne açılmadan da sorulur: bunlar KART'a yazılır, yalnız metaya yazılırsa tests/_cevre/temel_dene.gd uyarır.

const SAHNESIZ := ["cover", "gun", "gun_son"]
## sahne adı (uzantısız) → alanlar. Yeni bölüm yalnız buraya yazılır.
const KART := {
	"chapter43o": {"cover": "ch43o"},
}


static func ad(yol: String) -> String:
	return yol.get_file().get_basename()


## Açık sahnenin alanı; sahne yoksa ya da yazılmamışsa yedek
static func sahneden(sahne: Node, alan: String, yedek: Variant = null) -> Variant:
	if sahne == null:
		return yedek
	if sahne.has_meta(alan):
		return sahne.get_meta(alan)
	return yoldan(sahne.scene_file_path, alan, yedek)


## Yoldan (sahne açılmadan). "chapter43o" ya da tam yol.
static func yoldan(yol: String, alan: String, yedek: Variant = null) -> Variant:
	return (KART.get(ad(yol), {}) as Dictionary).get(alan, yedek)


## Bölüm kapakları (assets/art/covers; başlık kartının arkası, yükleme ekranı). Şubeli bölümlerde sahne cover_override'ı ayarlar.
const KAPAK := {"chapter1": "ch1", "chapter2": "ch2", "chapter3": "ch3", "chapter4": "ch4a", "chapter5": "ch5",
	"chapter6": "ch6a", "chapter4b": "ch4b", "chapter6b": "ch6b", "chapter7": "ch7", "chapter8": "ch8", "chapter9": "ch9", "chapter10": "ch10", "chapter10b": "ch10b", "chapter10h": "ch10h", "chapter10z": "ch10z", "chapter10g": "ch10g", "chapter10a": "ch10a", "chapter16": "ch16", "chapter10l": "ch10l", "chapter12b": "ch12b", "chapter11": "ch11", "chapter12": "ch12",
	"chapter13": "ch13", "chapter14": "ch14", "chapter15": "ch15", "chapter17": "ch17", "chapter20": "ch20", "chapter22": "ch22", "chapter23": "ch23", "chapter18": "ch18", "chapter19": "ch19", "chapter21": "ch21", "chapter24": "ch24", "chapter25": "ch25", "chapter26": "ch26", "chapter17o": "ch17o", "chapter20o": "ch20o", "chapter21o": "ch21o", "chapter22o": "ch22o", "chapter19o": "ch19o", "chapter24o": "ch24o", "chapter26o": "ch26o", "chapter18b": "ch18b", "chapter36b": "ch36b", "chapter27": "ch27", "chapter29": "ch29", "chapter29o": "ch29o", "chapter28o": "ch28o", "chapter30": "ch30", "chapter30o": "ch30o", "chapter32o": "ch32o", "chapter37o": "ch37o", "chapter38o": "ch38o", "chapter39o": "ch39o", "chapter31o": "ch31o", "chapter33o": "ch33o", "chapter34o": "ch34o", "chapter35o": "ch35o", "chapter41o": "ch41o", "chapter42b": "ch42b", "chapter44b": "ch44b"}


## Tek sahnede iki yolu olan bölümler: sahne → [belirleyen bölüm, sonucunun başı]. O sonuçla surların içi açılır
## (chapter4._ready, chapter6._ready); adı ve kapağı sahne adının b'lisinde (UI_CH6B_TITLE, ch6b.jpg).
const IKI_YOL := {"chapter4": [2, "2.3"], "chapter6": [4, "4b"]}


## Yolun sahne adı: "res://scenes/chapter6.tscn" → surların içi yolunda "chapter6b.tscn". Açılacak dosya değildir; kayıt kartı
## ve yükleme ekranı adı ile kapağı bundan okur. sonuclar: GameState.chapter_outcomes ya da kaydın kendi sonuçları
static func yol_sahnesi(yol: String, sonuclar: Dictionary) -> String:
	var k: Array = IKI_YOL.get(ad(yol), [])
	if k.is_empty() or not str(sonuclar.get(k[0], "")).begins_with(k[1]):
		return yol
	return ad(yol) + "b.tscn"


## Sahnenin kapağı ("" yok): önce sahnenin kendi metası, sonra KART, sonra KAPAK
static func kapak(yol: String, sahne: Node = null) -> String:
	var yedek: String = KAPAK.get(ad(yol), "")
	return str(sahneden(sahne, "cover", yedek) if sahne != null else yoldan(yol, "cover", yedek))
