extends RefCounted
## HIZ: bölümün ortasında ilk kez görünen kişilerin modelleri bölüm açılırken, yükleme perdesi altında belleğe alınır
## (GameState._on_scene_changed). Yoksa her biri ilk göründüğü karede diskten yükleniyor, oyun o anda takılıyordu.
## Kişi kurulmaz, rastgele sayı çekilmez, oyunda doğan figüranın çeşit havuzu değişmez (GDeri.on_yukle, cesitte=false):
## kimin neyi giydiği aynı kalır. Liste, bölümlerin oyun testi kayıtlarındaki "GDERI giydi" satırlarından: açılış
## karelerinden sonra ilk giyilen modeller. Tutulanlar bir sonraki bölüm açılırken bırakılır.

const GDERI := preload("res://scripts/npc/g_deri.gd")

const KISI := {
	"chapter0": ["tolga2"],
	"chapter3": ["nihat2"],
	"chapter4": ["nihat2"],
	"chapter7": ["biz_mizrakci", "tolga2"],
	"chapter8": ["ajan", "fotrlu_1920"],
	"chapter8y": ["biz_kadin3"],
	"chapter10b": ["ulak"],
	"chapter10z": ["vezir"],
	"chapter11": ["nihat2"],
	"chapter17o": ["kadri"],
	"chapter21": ["hamal2", "kasim"],
	"chapter21o": ["biz_mizrakci"],
	"chapter22o": ["biz_muhafiz"],
	"chapter26": ["fatih", "vezir"],
	"chapter26o": ["fatih", "vezir"],
	"chapter30": ["asker_yeniceri_mavi", "biz_muhafiz"],
	"chapter30o": ["biz_muhafiz"],
	"chapter32o": ["fatih"],
	"chapter33o": ["zaganos", "fatih", "halil2", "firuz", "ceneviz_asker", "venedik_denizci", "rizzo", "urban"],
	"chapter34o": ["osm_sarikli_er", "osmanli_isci", "osm_cocuk", "fatih", "asker_yeniceri_kirmizi"],
	"chapter35o": ["karaca_bey", "asker_yeniceri_kirmizi"],
	"chapter37o": ["asker_yeniceri_yesil"],
	"chapter38o": ["biz_kadin3", "hamal2", "biz_erkek", "biz_papaz", "biz_erkek4", "biz_kesis", "biz_kadin", "biz_erkek2", "biz_cocuk", "biz_erkek3"],
	"chapter39o": ["osm_sarikli_er", "biz_kadin3", "hamal2", "biz_cocuk", "biz_erkek2"],
}

## Düellolu bölümler: bitiricide görünen Tolga ikizi (fesli ve fessiz) ile iki kılıç ve iki kalkanın gerçek modeli
const DUELLO := ["chapter20", "chapter20o", "chapter21o", "chapter22o", "chapter26", "chapter26o", "chapter29", "chapter30",
	"chapter30o", "chapter36b", "chapter37o", "chapter41o", "chapter42b", "arena"]


static func yukle(sahne: Node) -> void:
	GDERI.onden_bosalt()
	LipSync.hazirla()      # dudak verisi ilk konuşmada değil burada okunur (dil başına bir kez)
	if sahne == null:
		return
	LivePortrait.engel_onden(sahne)      # konuşma kartının engel sınaması: ilk sözde çevredeki duvarlar tek karede hazırlanıyordu
	Unclip.mz_onden(sahne)      # görünen zeminin listesi: ilk soran kişi oyun ortasında gelince takılıyordu
	var ad := sahne.scene_file_path.get_file().get_basename()
	GDERI.on_yukle(KISI.get(ad, []), [], false)
	if ad in DUELLO:
		Vfx.puf(0.1)      # kan ve toz bulutunun dokusu ilk isabette değil burada çizilir (süreçte bir kez)
		for t: String in Audio.INTENSITY_TRACKS.get(Audio.CHAPTER_MUSIC.get(ad, ""), ["tension", "confrontation", "chase"]):      # dövüş kızıştıkça geçilen parçalar (Audio.intensity)
			Audio._music_stream(t)
		var p: Variant = sahne.get("player")
		if p is Player:
			GDERI.on_yukle([(p as Player)._me_model(0), (p as Player)._me_model(1)], ["sword", "spathion", "shield_osm", "shield_biz"], false)
