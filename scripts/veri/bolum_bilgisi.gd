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
