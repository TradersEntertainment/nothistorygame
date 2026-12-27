class_name Quests
## Yan görevler: her eşyanın kendi görevi. Çoğu "bu eşyayı şu kişilere göster" biçimindedir;
## Player._use_held her gösterimde progress() çağırır, bölüm betiklerinin bir şey yapması gerekmez.
## Bu oyundaki ilerleme GameState.flags["quests"] içinde (kayıtla birlikte geri sarılır),
## bir kez bile tamamlananlar meta dosyasında (GameState.quests_ever) kalır.
## Selfie görevinde her yeni kişi için ekran görüntüsü user://album/ klasörüne kaydedilir.

const ANY := ["hikmet", "guards", "kadri", "lutfi", "urban", "aga", "fatih", "nihat", "niko", "emperor", "giustiniani",
	"theodoros", "tailor", "pasha", "dervish", "cameleer", "miner", "soldier", "candarli", "clerk", "wine", "notary",
	"double", "fishmonger", "calligrapher", "painter", "kid"]

## id = eşya id'si. need = kaç farklı kişi. targets boşsa ANY.
const LIST := {
	"selfie": {"need": 5, "targets": ["fatih", "emperor", "urban", "giustiniani", "guards", "kadri", "niko", "lutfi",
		"theodoros", "aga", "pasha", "dervish", "cameleer", "tailor", "miner", "wine", "soldier", "notary", "double", "fishmonger"]},
	"cube": {"need": 1, "targets": ["fatih", "dervish"]},
	"tape": {"need": 4, "targets": ["urban", "kadri", "miner", "wine", "clerk", "hikmet", "guards", "niko", "giustiniani", "notary", "fishmonger"]},
	"chickpeas": {"need": 6, "targets": []},
	"lighter": {"need": 3, "targets": ["urban", "miner", "wine", "clerk", "tailor"]},
	"thermos": {"need": 2, "targets": ["fatih", "emperor"]},
	"cologne": {"need": 7, "targets": []},
	"phone": {"need": 3, "targets": ["emperor", "theodoros", "giustiniani", "niko", "clerk"]},
	"book": {"need": 3, "targets": ["fatih", "pasha", "urban", "giustiniani", "emperor", "theodoros"]},
	"powerbank": {"need": 2, "targets": ["urban", "miner", "hikmet"]},
	# Olay görevleri: bayraklardan kaçı doğruysa ilerleme odur (hud saniyede bir kontrol eder)
	"ayasofya": {"need": 1, "flags": ["climbed_ayasofya"]},
	"galata": {"need": 1, "flags": ["climbed_galata"]},
	"bigbang": {"need": 1, "flags": ["big_bang"]},
	"engineer": {"need": 1, "flags": ["cannon_taped", "breach_taped"]},
	# İki TARAFTAN dost ister, ama 6. bölümün tarafını 4'ün sonucu seçer: tek oyunda iki taraf çoğu yolda dolmaz.
	# Dost edinilen taraf kalıcı sayaçta tutulur (DOST), görev ikinci oyunda öbür taraftan dostla biter.
	"friends": {"need": 2, "flags": ["urban_friend", "niko_friend", "guards_like_tolga"], "taraf": true},
	"kitchen": {"need": 1, "flags": ["kitchen_fire"]},
	"diver": {"need": 1, "flags": ["amphora_seen"]},
	"goatherd": {"need": 1, "flags": ["goat_caught"]},
	"chickens": {"need": 1, "flags": ["chickens_3"]},
	"column": {"need": 1, "flags": ["column_wish"]},
	"calligraphy": {"need": 1, "flags": ["calligraphy"]},
	"cat": {"need": 1, "flags": ["cat_returned"]},
	"council": {"need": 1, "flags": ["council_heard"]},
	"envoy": {"need": 1, "flags": ["envoy_heard"]},
	# Nihat'ın uçuşları (Bölüm 7 ve 11)
	"forms": {"need": 12, "flags": ["form_1", "form_2", "form_3", "form_4", "form_5", "form_6", "form_7", "form_8", "form_9", "form_10", "form_11", "form_12"]},
	"seyyah": {"need": 9, "flags": ["lm_AYASOFYA", "lm_HIPODROM", "lm_KONSTANTIN", "lm_HAVARIYUN", "lm_BOZDOGAN", "lm_ZINCIR", "lm_GALATA", "lm_BLAKHERNA", "lm_SURLAR"]},
	"perch": {"need": 3, "flags": ["perch_aya", "perch_galata", "perch_column"]},
}
const ALBUM_DIR := "user://album/"
const DOST := {"friend_O": ["urban_friend", "guards_like_tolga"], "friend_B": ["niko_friend"]}      # sayaç → bu oyunun bayrakları


static func title_key(id: String) -> String:
	return "QUEST_%s_T" % id.to_upper()


static func hint_key(id: String) -> String:
	return "QUEST_%s_H" % id.to_upper()


## Eşya görevinde eşyanın adı, olay görevinde nerede olduğu.
static func where_text(id: String) -> String:
	return TranslationServer.translate("QUEST_%s_W" % id.to_upper()) if is_event(id) else TranslationServer.translate("ITEM_" + id.to_upper())      # Items.name_key


static func is_event(id: String) -> bool:
	return LIST[id].has("flags")


## "clerk:2" -> "clerk", Hasan/Hüseyin tek kişi sayılır.
static func who(target: String) -> String:
	var w := target.trim_prefix("npc:").get_slice(":", 0)
	return "guards" if w in ["hasan", "huseyin"] else w


static func state() -> Dictionary:
	if not GameState.flags.has("quests"):
		GameState.flags["quests"] = {}
	return GameState.flags["quests"]


static func progress_of(id: String) -> int:
	if LIST[id].get("taraf", false):
		var t := 0
		for k: String in DOST:
			if _dost(k):
				t += 1
		return t
	if is_event(id):
		var n := 0
		for f in LIST[id]["flags"]:
			if GameState.flags.get(f, false):
				n += 1
		return n
	return (state().get(id, []) as Array).size()


## Bu taraftan dost edinildi mi (bu oyunda ya da daha önce)
static func _dost(k: String) -> bool:
	return int(GameState.stats.get(k, 0)) > 0 or (DOST[k] as Array).any(func(f: String) -> bool: return GameState.flags.get(f, false))


## Bu oyunda edinilen dostun tarafı kalıcı sayaca (her taraf bir kez yazılır)
static func _dost_yaz() -> void:
	for k: String in DOST:
		if int(GameState.stats.get(k, 0)) <= 0 and _dost(k):
			GameState.bump_stat(k, 1, true)


## Yeni tamamlanan olay görevleri (bir kez döner; bu oyunda hatırlanır).
static func check_events() -> Array[String]:
	var out: Array[String] = []
	var st := state()
	var seen: Array = st.get("_events", [])
	_dost_yaz()
	for id in LIST:
		if is_event(id) and not id in seen and is_done(id):
			seen.append(id)
			# Sayacı oyunlar arası kalan görev yalnız bir kez kutlanır (yoksa her yeni oyunun ilk saniyesinde yeniden)
			if LIST[id].get("taraf", false) and GameState.quests_ever.has(id):
				continue
			GameState.mark_quest_ever(id)
			out.append(id)
	st["_events"] = seen
	return out


static func is_done(id: String) -> bool:
	return progress_of(id) >= int(LIST[id]["need"])


static func done_count() -> int:
	var n := 0
	for id in LIST:
		if is_done(id):
			n += 1
	return n


## Bir gösterim. Yeni ilerleme varsa "progress" ya da "done", yoksa "".
static func progress(target: String, item: String) -> String:
	if not LIST.has(item) or target == "" or is_event(item):
		return ""
	var w := who(target)
	var q: Dictionary = LIST[item]
	var targets: Array = q["targets"] if not (q["targets"] as Array).is_empty() else ANY
	if not w in targets or is_done(item):
		return ""
	var st := state()
	var got: Array = st.get(item, [])
	if w in got:
		return ""
	got.append(w)
	st[item] = got
	if got.size() >= int(q["need"]):
		GameState.mark_quest_ever(item)
		return "done"
	return "progress"


## Eşya konuşma menüsünden gösterildi ya da ikram edildi: Player._use_held bunu görmez, aynı sayım ve rozet buradan.
## Eşya konuşması bitince çağrılır. Selfie sayılmaz: menüden uzatılan çubukla albüme fotoğraf çekilmez.
static func menuden(hud: CanvasLayer, target: String, item: String) -> void:
	var r := "" if item == "selfie" else progress(target, item)
	if r != "":
		hud.quest_update(item, target, r == "done")


## Albümdeki fotoğrafların yolları (en yeni önce).
static func album() -> Array[String]:
	var out: Array[String] = []
	if preload("res://scripts/veri/hazirlik.gd").hazir():
		load("res://scripts/ui/hud.gd").foto_bekle()      # az önce çekilen fotoğraf arka planda yazılıyor olabilir
	if not DirAccess.dir_exists_absolute(ALBUM_DIR):
		return out
	var files := DirAccess.get_files_at(ALBUM_DIR)
	for f in files:
		if f.ends_with(".png"):
			out.append(ALBUM_DIR + f)
	out.sort()
	out.reverse()
	return out
