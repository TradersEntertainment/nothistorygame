extends Node
## Oyun genelinde kalıcı durum: bayraklar, göstergeler, bölüm sonuçları,
## oyunlar arası meta kayıt (akış şeması için) ve girdi haritası.

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
## AÇILIŞ HIZI: bu dosya oyunun ilk karesinde derlenir. Ağır bir betiğin (Hud, Props, Player, Look…) sınıf adı burada geçerse bütün
## oyun o karede derlenir ve pencere 10-30 sn donar: öyle betiklere yalnız load("res://…") ile, Hazirlik.hazir() iken dokunulur.
const Hazirlik := preload("res://scripts/veri/hazirlik.gd")
const Isitma := preload("res://scripts/level/isitma.gd")
const OndenDosya := preload("res://scripts/veri/onden_dosya.gd")
const META_PATH := "user://meta.cfg"
const AUTO_PATH := "user://save_auto.dat"
const SLOT_PATH := "user://save_%d.dat"
const SETTINGS_PATH := "user://settings.cfg"
const SLOTS := 3
## Eski bir bölüme dönünce ya da başka kayıt yüklenince silinecek oyunun kopyaları ("Yükle" sayfasında yuvaların altında)
const ONCEKI_PATH := "user://save_onceki_%d.dat"
const ONCEKI := 3
## Oynanabilir en yeni bölüm (gizli Yaratıcı Menüsü ve --chapter=N buna kadar gider).
const LATEST_CHAPTER := 15

## Test ve ekran görüntüsü modları komut satırından açılır:
##   godot --path . -- --autotest
##   godot --path . -- --shots=/klasör/yolu
var autotest := false
## Tempo ölçümü (PACE ortam değişkeni): otomatik test, ama ara sahneler gerçek hızında (replikler sesi kadar sürer);
## Hud her repliği ve oyuncunun kontrolü yokken konuşmanın da olmadığı boşlukları zaman damgasıyla yazar
var pace := OS.has_environment("PACE")
var autotest_variant := ""       # "" = normal yol, "red" = kırmızı düğme, "kick" = Tolga tekme atar
var shots_dir := ""
## --dialogshots=DIR: otomatik testte diyalog anlarının ekran görüntüleri (sitenin diyalog ağacı için; Hud.say)
var dialog_shots_dir := ""
## --shotevery=N: diyalog karelerinden her N.'si (varsayılan 4); --snapevery=SN: ayrıca her SN saniyede bir oynanış karesi
## (denetim turları için: replik dışındaki anlar da görülsün). İkisi de yalnız --dialogshots ile çalışır.
var dialog_shot_every := 4
var snap_every := 0.0
var exitcheck := false           # --exitcheck: test oyuncuyu oyun alanının dışına yürütür (tests/exit_check.gd)
var start_chapter := 1
var start_scene := ""             # --chapter=10b gibi dal bölümleri için sahne yolu
var start_verildi := false        # --chapter= yazıldı: boot.gd menüyü değil o bölümü açar

## Bölüm başındaki durumun kopyası: bölüm yeniden oynanırsa buna dönülür.
var _snapshots: Dictionary = {}

var flags: Dictionary = {}
var telsiz_bag := 2
var paradox := 0
var bag: Array[String] = []
var chapter_outcomes: Dictionary = {}
var seen_outcomes: Dictionary = {}
var lore: Dictionary = {}              # Tarih Defteri: bulunan sayfalar (oyunlar arasında kalır)
var discovered: Dictionary = {}        # Yaşayan İstanbul: keşfedilen tarihî yapılar (Landmarks1453 anahtarı -> true)
var locale := "tr"
var _lang_override := ""
var _cli_tamper := false         # paketli oyunda --flag/--bag/--outcome/--chaos: kayıt ve başarım yazılmaz
## Oyunun kendini güncellemesi (scripts/ui/guncelleyici.gd): GameState'in çocuğu, menü silinince indirme sürer
var guncelleyici: Guncelleyici

## Kayıt: bölüm başları (snapshot) dosyaya yazılır. Oynama süresi ve ayarlar.
var current_chapter := 1
## Nihat'ın sayfadan sayfaya çekişi (v0.99.6): yeni sahnenin başlık kartı önce kısa girdap oynatır (Hud.card).
## {"from", "to", "caption"}; kayda yazılmaz.
var pending_jump: Dictionary = {}
var play_time := 0.0
var skip_title := false          # "Bölümün başına dön" Bölüm 1'de başlık ekranını atlar
var after_prologue := false      # soğuk açılıştan (Bölüm 0) gelindi: garajda "Beş hafta önce" kartı
var last_final := ""             # ana menüde Hikmet'in yorumu için
var quests_ever: Dictionary = {}  # yan görev id -> true (herhangi bir oyunda tamamlandı)
var achievements: Dictionary = {} # başarım id -> true
var stats: Dictionary = {}        # kalıcı sayaçlar (fes, selfie, foto, geri sarma, rekorlar...)
## Bölümün savaş sayaçları (karne): Player her bölüm başında sıfırlar; Duel, Handgun, Gunner, Player artırır
var combat: Dictionary = {}
var finals_seen: Dictionary = {}  # görülen final id -> true
## Vaka Dosyası'ndan bir finale gitmek için geri dönüldü: {"final": id, "step": "Bölüm 9 · ...", "ch": 9}; bölüm başında
## hatırlatılır, o final (ya da başka biri) görülünce silinir. Oyun sıfırlanınca da kalır (geri dönüş sıfırlar); başlık
## ekranında ve başka kayıt yüklenince silinir. Adım (step) yalnız bölümü (ch) geçilince söylenmez: hedef_adimi().
var review_goal: Dictionary = {}
var settings := {"master": 1.0, "music": 0.8, "sfx": 0.9, "voice": 1.0, "mouse": 1.0, "fullscreen": false,
	# Görüntü: quality 0 düşük (gölge yok, kontur yok, %70 çözünürlük, az kalabalık) · 1 orta · 2 yüksek
	"quality": 2, "fov": 72.0, "vsync": true, "fps": false, "subs": 1.0, "markers": true, "minimap": true,
	# Açık dünya: görevler arasında dünyada kalınır, sıradaki göreve oyuncu gider (acikdunya/yol.gd)
	"yol": true,
	# Diyalog: ses (ya da okuma süresi) bitince kendiliğinden ilerler · kararlar varsayılan süresiz (oyuncu seçene kadar)
	"auto_advance": true, "timed_choices": false,
	# Konuşma hızı: dosyalar zaten kayıttan 1,1 kat hızlı (tools/voice_tempo.py); bu ayar onun üstüne çarpan, 1,0'dan
	# başka değerde oynatıcı hızlanır/yavaşlar ve Voice yolundaki perde kaydırıcı sesi kendi perdesine getirir
	"voice_speed": 1.0,
	# Vuruş hissi: ağır çekim, donma, sarsıntı, görüş darbesi (0 kapalı; hareket hassasiyeti olanlar için)
	"fx": 1.0,
	# Zorluk: 0 kolay, 1 normal, 2 zor (rakip hasarı/becerisi/canı, parry penceresi, ok-gülle hasarı, can dolumu)
	"difficulty": 1,
	# Kontrol: ters dikey eksen, kol hassasiyeti, yeniden atanmış tuşlar (eylem -> fiziksel tuş kodu)
	"invert_y": false, "pad_sens": 1.0, "keys": {},
	# Erişilebilirlik: kafa/el sallanması (hareket rahatsızlığı), koşma ve nişan için aç/kapa (basılı tutmadan),
	# düello tepki süresi çarpanı, seslendirmesiz repliklerde okuma süresi çarpanı
	"sway": true, "toggle_hold": false, "react": 1.0, "read_time": 1.0,
	# Hareket hissi kamerası (HareketHis: koşu görüş açısı, iniş çökmesi, yatış, düşüş sarsıntısı); menü ilk açılışta da okur
	"hareket_kamera": true,
	# Arayüz ölçeği (altyazı, hedef, menüler; 3B görüntü değişmez)
	"ui_scale": 1.0,
	# Oyun testi (isteğe bağlı): bölüm sonu anketi ve yerel oturum günlüğü (user://playtest; ağa bir şey gitmez)
	"playtest": false,
	# Ana menüde yeni sürüm denetimi (Guncelleyici; yalnız sürüm bildirimi okunur, kullanıcı verisi gitmez)
	"guncelleme_denetle": true,
	# 0.99.136'ya dek "Yeni karakter modelleri" anahtarı; 0.99.137'den beri okunmaz (modeller her zaman açık, GDeri.acik)
	"gderi": false}
signal settings_changed
## Tuşları yeniden atanabilen eylemler (ayarlar sayfasındaki sırayla).
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "interact", "use_item",
	"hands_free", "bag", "map", "fez", "red_button", "outfit", "dive", "kick", "fly", "cloak", "photo_mode", "fps_toggle", "gun_reload"]
var _default_keys := {}


## Arayüz yazı tiplerinde olmayan semboller (✓ ★ ⚠ ▮ ◆ oklar) ve emojiler (📋 ☕ ⏱ 📻) kutu olarak çıkıyordu:
## oyunla gelen iki küçük yedek yazı tipi (DejaVu Sans ve Noto Color Emoji'nin yalnız kullanılan karakterleri).
var _fonts_kept: Array[Font] = []     # yüklenen yazı tipleri bellekte kalsın: bırakılırsa sonraki load yedeksiz yeni kopya verir

func _font_fallbacks() -> void:
	var fb: Array[Font] = []
	for p in ["res://assets/fonts/ui_symbols.ttf", "res://assets/fonts/ui_emoji.ttf"]:
		if ResourceLoader.exists(p):
			fb.append(load(p))
	for p in ["res://assets/fonts/ui_regular.ttf", "res://assets/fonts/ui_bold.ttf", "res://assets/fonts/title.ttf"]:
		var f := load(p) as Font
		if f:
			f.fallbacks = fb
			_fonts_kept.append(f)
	if ThemeDB.fallback_font:
		ThemeDB.fallback_font.fallbacks = fb


## Hazır veri paketi her şeyden önce bağlanır (sonraki ilk okumalar onu görsün)
func _init() -> void:
	preload("res://scripts/veri/kod_imza.gd").paketi_bagla()


func _ready() -> void:
	preload("res://scripts/autoload/fare.gd").odaksiz()
	add_child(preload("res://scripts/level/donma_gunlugu.gd").new())      # ana iş 60 sn takılırsa nerede kaldığını user://donma.txt'ye yazar
	_font_fallbacks()
	var gunc := {"kaynak": "", "oto": false, "yalniz": false, "surum_yaz": false}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest"):
			autotest = true
			if "=" in arg:
				autotest_variant = arg.split("=")[1]
		elif arg.begins_with("--chapter="):
			var v := arg.trim_prefix("--chapter=")
			start_verildi = true
			start_chapter = int(v)
			if not v.is_valid_int():
				start_scene = "res://scenes/chapter%s.tscn" % v
		elif arg.begins_with("--chaos"):
			_cli_tamper = not OS.is_debug_build()
			# Kaos botu (Chaos): --chaos=TOHUM; tohum yoksa 1
			add_child.call_deferred(load("res://scripts/autoload/chaos.gd").new(int(arg.split("=")[1]) if "=" in arg else 1))
		elif arg.begins_with("--audioaudit="):
			# Ses denetçisi (AudioAudit): replikler gerçek süresinde çalsın diye PACE de açılır
			pace = true
			add_child.call_deferred(load("res://scripts/autoload/audio_audit.gd").new(arg.trim_prefix("--audioaudit=")))
		elif arg == "--stillaudit":
			add_child.call_deferred(load("res://scripts/autoload/still_audit.gd").new())
		elif arg == "--hitchaudit":
			add_child.call_deferred(HitchAudit.new())
		elif arg == "--heldcycle":
			# Görsel denetim: bölüm oynarken eldeki eşya 3 sn'de bir sıradakine geçer (tests/visual_run.sh ile tutuşlar
			# gerçek sahne ışığında çekilir)
			# tests/ dışa aktarılmaz: sınıf adıyla değil yolla, çalışırken yüklenir (sınıf adı paketli oyunda betiği derletmiyordu)
			if ResourceLoader.exists("res://tests/held_cycle.gd"):
				add_child.call_deferred(load("res://tests/held_cycle.gd").new())
		elif arg == "--flowtrace":
			# Akış dökümü (tests/flow_trace.gd): hedef, istem, replik, donuk/serbest süreler; PACE ile gerçek süreler
			if ResourceLoader.exists("res://tests/flow_trace.gd"):
				add_child.call_deferred(load("res://tests/flow_trace.gd").new())
		elif arg == "--exitcheck":
			exitcheck = true
		elif arg.begins_with("--dialogshots="):
			dialog_shots_dir = arg.trim_prefix("--dialogshots=")
		elif arg.begins_with("--shotevery="):
			dialog_shot_every = maxi(1, int(arg.trim_prefix("--shotevery=")))
		elif arg.begins_with("--snapevery="):
			snap_every = maxf(0.0, float(arg.trim_prefix("--snapevery=")))
		elif arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
		elif arg.begins_with("--difficulty="):
			_diff_override = int(arg.trim_prefix("--difficulty="))
		elif arg.begins_with("--bag="):
			# Test/görüntü için çanta: --bag=tape,cube (boş: --bag=none)
			_cli_tamper = not OS.is_debug_build()
			for id in arg.trim_prefix("--bag=").split(",", false):
				if id != "none":
					bag.append(id)
			flags["bag_override"] = true
		elif arg.begins_with("--flag="):
			# Test için bayrak: --flag=fez:false, --flag=direnc:2, --flag=bureau_from:walls
			_cli_tamper = not OS.is_debug_build()
			var fv := arg.trim_prefix("--flag=").split(":")
			if fv.size() == 2:
				var val: Variant = fv[1]
				if fv[1] in ["true", "false"]:
					val = fv[1] == "true"
				elif fv[1].is_valid_int():
					val = int(fv[1])
				flags[fv[0]] = val
		elif arg.begins_with("--lang="):
			# Test/görüntü için dil (kayıtlı ayarı değiştirmez): --lang=en
			_lang_override = arg.trim_prefix("--lang=")
		elif arg.begins_with("--guncelleme-kaynak="):
			gunc["kaynak"] = arg.trim_prefix("--guncelleme-kaynak=")
		elif arg == "--guncelleme-oto":
			gunc["oto"] = true
		elif arg == "--guncelleme-yalniz-denetle":
			gunc["yalniz"] = true
		elif arg == "--guncelleme-surum-yaz":
			gunc["surum_yaz"] = true
		elif arg.begins_with("--outcome="):
			# Test/görüntü için önceki bölüm sonucu: --outcome=2:2.3
			_cli_tamper = not OS.is_debug_build()
			var kv := arg.trim_prefix("--outcome=").split(":")
			if kv.size() == 2:
				chapter_outcomes[int(kv[0])] = kv[1]
	# Önceki güncellemeden kalan <exe>.eski ve yarım <exe>.yeni (yalnız dışa aktarılmış pakette)
	Guncelleyici.acilis_temizligi(OS.get_executable_path())
	guncelleyici = Guncelleyici.new(gunc["kaynak"], gunc["oto"], gunc["yalniz"], gunc["surum_yaz"])
	add_child.call_deferred(guncelleyici)
	_setup_inputs()
	_load_meta()
	if _lang_override != "":
		locale = _lang_override
	if _diff_override >= 0:
		settings["difficulty"] = _diff_override
	TranslationServer.set_locale(locale)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_load_settings()
	# Oyunun ok ucu imleci (scripts/ui/game_cursor.gd; başsız koşuda kurulmaz)
	GameCursor.install(get_tree())
	if not autotest and shots_dir == "" and not exitcheck:
		SteamBridge.init()


func _exit_tree() -> void:
	_pt_close("quit")             # oyun testi: kapanırken açık bölüm kaydı yazılır
	GameCursor.uninstall()


## Bölüm 6'da bir kişiye gösterilen eşya (replikler oyuncunun gerçekten gösterdiğine göre seçilir).
func showed(npc: String, item: String) -> bool:
	return item in (flags.get("shown", {}) as Dictionary).get(npc, [])


## Bölüm 6'da gösterilen eşyalar arasından, verilen sırayla ilk bulunan ("" yoksa).
func showed_first(npc: String, items: Array) -> String:
	for it in items:
		if showed(npc, it):
			return it
	return ""


# ---------------------------------------------------------------- çanta kaynakları (docs/BRANCHING_V2.md)

## Şarjlı eşyalar: kullandıkça azalır, bitince çantadan çıkar (bir yerde harcanan, başka yerde o yolu kapatır).
## Öbür eşyalar tektir: verilene, el konulana ya da kaybedilene kadar çantada kalır.
const CHARGES := {"tape": 3, "chickpeas": 4, "thermos": 3, "cologne": 3, "powerbank": 2}
## Çantada kaç eşya taşınır (Hikmet: "Beşten fazla sığmaz. Ben denedim, çanta patladı.")
const BAG_MAX := 5
## Çanta değişti: event "spend" (şarj azaldı), "empty" (bitti), "use" (şarjsız eşya kullanıldı), "give" (birine
## verildi), "gain" (kazanıldı ya da geri alındı), "lose" (el konuldu)
signal bag_changed(item: String, event: String, use: String)


## Eşyanın kalan şarjı (şarjsız eşya: çantadaysa 1). Çantada değilse 0.
func charge(item: String) -> int:
	if not item in bag:
		return 0
	if not CHARGES.has(item):
		return 1
	return int((flags.get("charges", {}) as Dictionary).get(item, CHARGES[item]))


## Çantada ve kullanılabilir mi (şarjı bitmemiş).
func has_item(item: String) -> bool:
	return charge(item) > 0


## Bir şarj harcar ve deftere yazar ("use": nerede, ne için; metni USE_<use>). Şarj biterse eşya çantadan çıkar.
## Şarjsız eşyada yalnız deftere yazar (çakmakla fitil yakmak gibi): eşya çantada kalır. Harcanamadıysa false.
func spend(item: String, use: String, n := 1) -> bool:
	if not has_item(item):
		return false
	if not CHARGES.has(item):
		_log_item(item, use, "use")
		bag_changed.emit(item, "use", use)
		return true
	var c: Dictionary = flags.get("charges", {})
	var left := charge(item) - n
	c[item] = maxi(left, 0)
	flags["charges"] = c
	_log_item(item, use, "spend")
	if left <= 0:
		bag.erase(item)
		_log_item(item, use, "empty")
		bag_changed.emit(item, "empty", use)
	else:
		bag_changed.emit(item, "spend", use)
	return true


## Eşyayı birine bırakır: çantadan çıkar, o kişide kalır ("to": kişi kimliği; sonra given_to ile okunur).
func give(item: String, to: String, use := "") -> bool:
	if not item in bag:
		return false
	bag.erase(item)
	var g: Dictionary = flags.get("given", {})
	g[item] = to
	flags["given"] = g
	var u := use if use != "" else "give_" + to
	_log_item(item, u, "give")
	bag_changed.emit(item, "give", u)
	return true


## Eşya kimde (verilmediyse ya da geri alındıysa "").
func given_to(item: String) -> String:
	return str((flags.get("given", {}) as Dictionary).get(item, ""))


## 1453'te eşya kazanılır ya da geri alınır. Verilmiş bir eşya geri gelince şarjı kaldığı yerden devam eder.
## Çanta doluysa false (çağıran, oyuncuya neyi bırakacağını sordurur).
func gain(item: String, src: String) -> bool:
	if item in bag:
		return true
	if bag.size() >= BAG_MAX:
		return false
	bag.append(item)
	var g: Dictionary = flags.get("given", {})
	g.erase(item)
	flags["given"] = g
	_log_item(item, src, "gain")
	bag_changed.emit(item, "gain", src)
	return true


## Eşyaya el konuldu ya da kayboldu (zindan, tutuklama). Sonra gain ile geri alınabilir.
func lose(item: String, why: String) -> bool:
	if not item in bag:
		return false
	bag.erase(item)
	_log_item(item, why, "lose")
	bag_changed.emit(item, "lose", why)
	return true


## Defter: [eşya, kullanım, bölüm, tür] satırları (bayraklarda: anlık görüntüyle saklanır, bölüm yeniden oynanınca
## geri sarılır).
func item_log() -> Array:
	return flags.get("item_log", [])


func _log_item(item: String, use: String, kind: String) -> void:
	var l: Array = flags.get("item_log", [])
	l.append([item, use, current_chapter, kind])
	flags["item_log"] = l
	if autotest:
		print("ITEM %s %s %s left=%d" % [kind, item, use, charge(item)])


## Eşyanın en son harcandığı, verildiği ya da elden çıktığı yer (kullanım kimliği) ya da "".
func last_use(item: String) -> String:
	var l := item_log()
	for i in range(l.size() - 1, -1, -1):
		if l[i][0] == item and l[i][3] in ["spend", "give", "use", "lose"]:
			return str(l[i][1])
	return ""


## Bu oyunda çantaya ya da cebe girmiş mi (garajda seçildi ya da sonradan kazanıldı; bitmiş olsa bile).
func had_item(item: String) -> bool:
	if holds(item):
		return true
	for r in item_log():
		if r[0] == item:
			return true
	return false


# ---------------------------------------------------------------- cep (docs/BRANCHING_V2.md §4)

## Cepteki eşyalar: çantanın beş gözüne girmeyen, 1453'te bulunan ya da eline tutuşturulan küçük şeyler (Haliç'te
## bulunan yedek fes, Theodoros'un Misafir İzni). Açık çantada ayrı satırda görünür; defterde öbür eşyalar gibi yazılır,
## verilince given_to ile okunur.
func pocket() -> Array:
	return flags.get("pocket", [])


func in_pocket(item: String) -> bool:
	return item in pocket()


## Çantada ya da cepte mi.
func holds(item: String) -> bool:
	return item in bag or in_pocket(item)


## Cebe girer (bulundu, eline verildi, geri alındı). Zaten cepteyse bir şey olmaz.
func pocket_add(item: String, src: String) -> void:
	var p: Array = flags.get("pocket", [])
	if item in p:
		return
	p.append(item)
	flags["pocket"] = p
	var g: Dictionary = flags.get("given", {})
	g.erase(item)
	flags["given"] = g
	_log_item(item, src, "gain")
	bag_changed.emit(item, "gain", src)


## Cepten birine bırakılır: o kişide kalır (given_to). Cepte değilse false.
func pocket_give(item: String, to: String, use: String) -> bool:
	var p: Array = flags.get("pocket", [])
	if not item in p:
		return false
	p.erase(item)
	flags["pocket"] = p
	var g: Dictionary = flags.get("given", {})
	g[item] = to
	flags["given"] = g
	_log_item(item, use, "give")
	bag_changed.emit(item, "give", use)
	return true


## Verilen eşya sahibinin elinde işe yaradı (Kadri'deki termos taşan tabağı kurtardı): eşya orada kalır, defterde
## yolculuğunun bir adımı olur (Akıbet sayfası "orada kaldı" der ama ne işe yaradığını da yazar).
func note_use(item: String, use: String) -> void:
	_log_item(item, use, "use")


## Cepteki kâğıt gösterildi, işe yaradı (tezkire nöbetçiye, izin bir kapıda): cepte kalır, deftere yazılır.
## Cepte değilse false.
func pocket_use(item: String, use: String) -> bool:
	if not in_pocket(item):
		return false
	_log_item(item, use, "use")
	bag_changed.emit(item, "use", use)
	return true


## Eşya bitti ya da elden çıktı: Tolga'nın sonuncusunun nereye gittiğini söylediği cümle ("" = çantada ya da hiç
## olmadı). Hud.say metni olduğu gibi gösterir (seslendirilmez).
func gone_text(item: String) -> String:
	if holds(item) or not had_item(item):
		return ""
	var u := last_use(item)
	var fmt := "ITEM_GONE_GIVEN" if given_to(item) != "" else "ITEM_GONE_FMT"
	return TranslationServer.translate(fmt) % [TranslationServer.translate("ITEM_" + item.to_upper()),      # Items.name_key
		use_text(u) if u != "" else "—"]


## Eşyanın nereye gittiği (metni USE_<use>). Metni yazılmamış kullanımda ham kod adı ekrana çıkmaz: aynı yeri anlatan
## yazılı bir metin gösterilir (kişi varsa "kişi (bölüm)").
const USE_YAKIN := {"nihat_cologne_11": ["USE_NIHAT_LEB_11"], "bureau": ["UI_CH40_TITLE"], "bureau_return": ["UI_CH40_TITLE"],
	"giust_wound_26": ["SPK_GIUST", "UI_CH26_TITLE"], "tent_24o": ["UI_CH24O_TITLE"]}


static func use_text(use: String) -> String:
	var k := "USE_" + use.to_upper()
	var t := String(TranslationServer.translate(k))
	if t != k:
		return t
	var parca: Array = (USE_YAKIN.get(use, []) as Array).map(func(a: String) -> String:
		var s := String(TranslationServer.translate(a))
		return String(load("res://scripts/ui/final_review.gd")._cap(s.split("—")[-1].strip_edges())) if "—" in s else s)
	if parca.is_empty():
		return "—"
	return parca[0] if parca.size() == 1 else "%s (%s)" % [parca[0], parca[1]]


## Replik varyantı: anahtarın o anki duruma uyan sürümü varsa onu döndürür (Hud.say/bark ve kartlar buradan geçer).
##   _DUSK : 12B yolunda Hikmet pencereyi 26 Nisan gün batımına (07:29) aldı; "öğle", "07:15" diyen satırlar
##   _NOFEZ: Tolga'nın fesi o an başında değil; onun görünüşünü anlatan satırlar
##   ITEM_VARIANTS: verilen eşya kimdeyse onu anan sürüm (yalnız ilk tutan; önce bunlar, sonra _DUSK, _NOFEZ)
func line_variant(key: String) -> String:
	var k := key
	for suf: String in ITEM_VARIANTS:
		if _has_text(k + suf) and _item_variant(suf):
			k += suf
			break
	if k == key:
		for suf: String in FLAG_VARIANTS:
			if _has_text(k + suf) and _flag_variant(suf):
				k += suf
				break
	if flags.get("late_window", false) and _has_text(k + "_DUSK"):
		k += "_DUSK"
	if not flags.get("fez", true) and _has_text(k + "_NOFEZ"):
		k += "_NOFEZ"
	return k


static func _has_text(k: String) -> bool:
	return String(TranslationServer.translate(k)) != k


## Eşya izleri (docs/BRANCHING_V2.md §4): bir replik bu eklerden birinin sürümüne sahipse ve eşya o kişideyse o okunur.
##   _HUFEZ    : Haliç'te bulunan yedek fes Hüseyin'in başında (4a): ikizler artık kim kim, biliyor
##   _HUCUBE   : küp Hüseyin'de (4a; 9'da geri alınmadıysa)
##   _KTHERMOS : termos Kadri'de (6a kaftan takası)
##   _GLIGHTER : çakmak Giustiniani'de (6b: "Ama alırım.")
##   _GBOOK    : tarih kitabı Giustiniani'de (6b): 29 Mayıs sayfasını okumuştur
const ITEM_VARIANTS := ["_HUFEZ", "_HUCUBE", "_KTHERMOS", "_GLIGHTER", "_GBOOK", "_ULIGHTER"]


## Eylem izleri (docs/BRANCHING_V2.md §6): eşya izi yoksa bir önceki bölümde yapılan bir şeyi anan sürüm aranır.
##   _WARNED : 10H'de Giustiniani'ye "sağ omzunuza dikkat edin" dendi (Bölüm 20 ve 26'da anar)
##   _WARNED6B: 6b'de "29 Mayıs'ta yaralanacaksınız" dendi (yalnız 10H'de uyarılmadıysa; Bölüm 20 ve 26'da anar)
##   _H1453    : Hikmet 8.4'te makineye binip 1453'e gitti (Bölüm 10+ telsizleri 1453'ten konuşur)
##   _ARREST   : Tolga 11.1'de tutuklandı ve kuşatmaya Büro'dan öyle girdi (bureau_from "arrest"): dönüş Bekleme Salonu'na
##   _28OKUZ   : 28o'da Şahi'nin son metrelerini oyuncunun çağırdığı öküzler çekti (41o'nun "Önceki bölümde" satırı)
##   _28BIRAK  : 28o'da oyuncu işi bıraktı, bölük topu onsuz çekti
const FLAG_VARIANTS := ["_WARNED", "_WARNED6B", "_ARREST", "_H1453", "_28OKUZ", "_28BIRAK"]


func _flag_variant(suf: String) -> bool:
	match suf:
		"_WARNED":
			return flags.get("giust_warned", false)
		"_WARNED6B":
			return flags.get("giustiniani_warned", false)
		"_H1453":
			return str(chapter_outcomes.get(8, "")) == "8.4"
		"_ARREST":
			return str(flags.get("bureau_from", "")) == "arrest"
		"_28OKUZ":
			return str(flags.get("ch28o_yol", "")) == "okuz"
		"_28BIRAK":
			return str(flags.get("ch28o_yol", "")) == "birak"
	return false


func _item_variant(suf: String) -> bool:
	match suf:
		"_HUFEZ":
			return given_to("spare_fez") == "huseyin"
		"_HUCUBE":
			return given_to("cube") == "guards"
		"_KTHERMOS":
			return given_to("thermos") == "kadri"
		"_GLIGHTER":
			return given_to("lighter") == "giustiniani"
		"_GBOOK":
			return given_to("book") == "giustiniani"
		"_ULIGHTER":
			return given_to("lighter") == "urban"
	return false


## Tanışma kaydı: Tolga bir yerliyle gerçekten yüz yüze geldi mi (Perde II'de tanıdığı biri kuşatmada onu tanır).
func meet(who: String) -> void:
	var m: Dictionary = flags.get("met", {})
	m[who] = true
	flags["met"] = m


## Kayıtta yoksa rotadan çıkarılır: o kişiyle mutlaka karşılaştıran yollar.
func has_met(who: String) -> bool:
	if (flags.get("met", {}) as Dictionary).get(who, false):
		return true
	var o4 := str(chapter_outcomes.get(4, ""))
	var o6 := str(chapter_outcomes.get(6, ""))
	var o10 := str(chapter_outcomes.get(10, ""))
	match who:
		"guards":         # Hasan ve Hüseyin: ordugâh kapısı (4a) ya da Sorucu Ağa'nın kapısı (10O)
			return o4.begins_with("4a") or o10.begins_with("10O")
		"niko":
			return o4.begins_with("4b") or o6.begins_with("6b")
		"giustiniani":    # 6b.3'te labirentten zindana düşer, Giustiniani'ye varamaz
			return o6 in ["6b.1", "6b.2"]
		"emperor":
			return o6 in ["6b.1", "6b.2", "6b.4", "6b.6"] or o10.begins_with("10H")    # 6b.4 ve 6b.6 İmparator sahnesinden sonra
		"kadri":
			return o6 == "6a.1" or o10.begins_with("10Z") or o10 == "10O.2"
		"urban":
			return o6 == "6a.3" or o10.begins_with("10B")
		"grant":          # Tünel Sulhu yalnız lağımlar birleşince (10L.2'de buluşmadan da dönülebilir)
			return o10 == "10L.1"
	return false


## Ordugâhtaki askerin annesinden gelen cevap (Bölüm 7, 9): Bölüm 6'da Tolga mektuba ne yazdırdıysa o.
func letter_reply_key() -> String:
	if not flags.get("letter_written", false):
		return "D7_S_LETTER_NONE"
	return ["D7_S_LETTER_R1", "D7_S_LETTER", "D7_S_LETTER_R3"][clampi(int(flags.get("letter_choice", 1)), 0, 2)]


## Oynanan sahne (flags["cur_scene"]): bir sonraki bölümün _ready'sinde hâlâ öncekini gösterir, anlık görüntüyle
## saklanır. Yer değiştiren bölümler (Bölüm 13 geri çağırma) oyuncuyu en son bulunduğu yerde başlatır.
func last_place() -> String:
	var k := str(flags.get("cur_scene", ""))
	# Kuşatmadan dönüşte yer, kuşatmaya girilen sahnedir (Siege.gate kaydeder): son kuşatma sayfası (26 şehir, 27
	# Galata) değil. Tolga 26 Nisan'da Büro'dan ayrıldığı yere geri döner.
	if flags.get("siege_done", false) and flags.has("pre_siege_scene"):
		k = str(flags["pre_siege_scene"])
	if k in ["chapter6b", "chapter10a", "chapter10h", "chapter12b", "chapter23", "chapter24", "chapter25", "chapter26", "chapter26o", "chapter18b", "chapter44b"]:
		return "city"
	if k == "chapter6" and str(chapter_outcomes.get(6, "")).begins_with("6b"):
		return "city"
	if k in ["chapter10g", "chapter27"]:
		return "galata"
	return "camp"


var _float_scene := ""
var _day_t := 0.0


## Bakış denetimi (LOOKAUDIT; testi düşürmez, yalnız raporlar): iş yapan kişinin gövdesi işine değil başka yere dönükse
## "LOOKAUDIT backturn <kişi> <bölüm> <açı> kind=..." basar (kişi başına tür başına bir kez; 0,5 sn sürerse). İlk aşım ayrıca "LOOKAUDIT raw ..." olarak yazılır. Türler: grip (Stage.grip_hold
## tutuşu: gövde yönü ile tutulan noktanın yönü), work (iş hareketindeki kişi look_target yüzünden işinden >100° döndü:
## iş başındaki yönüne göre), walk (look_target varken yürüdüğü yöne sırtı dönük; "walk_back" işaretlilerde geri geri çekilmek serbest).
var _look_acc := 0.0
var _look_scene := ""
var _look_data := {}
var _look_done := {}
const _LOOK_FREE_ACT := ["", "carry", "sit", "sit_ground", "write", "write_desk", "sit_astride", "read_ground"]
const _LOOK_SKIP_ACT := ["ride", "row", "swim", "fly", "hover", "lie", "sleep", "doze", "crouch"]


## Başkasının ittiği kişinin kayması kendi yürüyüşü değildir: bakış denetiminin son konumunu o kadar kaydırır.
func look_audit_shift(p: Node3D, local_step: Vector3) -> void:
	var d = _look_data.get(p.get_instance_id())
	if d is Dictionary and d.get("pos", Vector3.INF) != Vector3.INF:
		d["pos"] = d["pos"] + local_step


func _look_audit(delta: float) -> void:
	var sc := get_tree().current_scene
	if sc == null or sc.scene_file_path == "" or sc.scene_file_path.contains("/tests/") or get_tree().paused:
		return
	if _look_scene != sc.scene_file_path:
		_look_scene = sc.scene_file_path
		_look_data.clear()
		_look_done.clear()
		_look_acc = -1.5
	_look_acc += delta
	if _look_acc < 0.25:
		return
	var dt := _look_acc
	_look_acc = 0.0
	var scene := sc.scene_file_path.get_file()
	for grp in ["persons", "soldiers"]:
		for node in get_tree().get_nodes_in_group(grp):
			var p := node as Node3D
			if p == null or not p.is_inside_tree():
				continue
			var id := p.get_instance_id()
			var d: Dictionary = _look_data.get(id, {})
			var lp := p.position
			var prev: Vector3 = d.get("pos", Vector3.INF)
			d["pos"] = lp
			_look_data[id] = d
			if prev == Vector3.INF or not p.is_visible_in_tree() or not p.can_process() or p.get_meta("hologram", false) \
					or p.has_meta("corpse") or p.has_meta("climber") or p.has_meta("no_look_audit"):
				continue      # "no_audit" (zemin/içinden geçme muafiyeti) bakış denetimini susturmaz; yalnız "no_look_audit"
			var rg = p.get("rig")
			var act := str(p.get("activity")) if grp == "persons" else (str(rg.activity) if rg != null else "")
			if act in _LOOK_SKIP_ACT:
				continue
			if _binekte(p):
				continue
			var fwd := p.global_transform.basis.z
			fwd.y = 0.0
			if fwd.length() < 0.01:
				continue
			fwd = fwd.normalized()
			var lt = p.get("look_target")
			var gpos := p.global_position
			var mv := lp - prev
			var mvg := mv
			if p.get_parent() is Node3D:
				mvg = (p.get_parent() as Node3D).global_transform.basis * mv
			mvg.y = 0.0
			var spd := mvg.length() / dt
			var cands: Array = []        # [tür, açı]
			var walk_now: bool = spd > (0.25 if d.get("walking", false) else 0.35) and mvg.length() < 2.0      # gaze_dir ile aynı eşik/histerezis
			d["walking"] = walk_now
			if p.has_meta("grip_tw") and p.get("work_at") is Vector3 and p.get("work_at") != Vector3.INF:
				var to: Vector3 = p.get("work_at") - gpos
				to.y = 0.0
				if to.length() > 0.5:      # kalçadaki ip tutamağı gibi gövdenin dibindeki iş noktası ölçülmez
					cands.append(["grip", rad_to_deg(fwd.angle_to(to.normalized()))])
			if lt != null and walk_now and not p.get_meta("walk_back", false):
				cands.append(["walk", rad_to_deg(fwd.angle_to(mvg.normalized()))])
			if not (act in _LOOK_FREE_ACT) and grp == "persons":
				if lt == null and spd < 0.3:
					d["yaw0"] = fwd
				elif lt != null and d.has("yaw0"):
					cands.append(["work", rad_to_deg(fwd.angle_to(d["yaw0"]))])
			# Sürekli sapma sayılır (2 örnek = 0,5 sn): dönüş geçişinde (yürüyüş ya da tutuş başlarken gövde yarım saniyede
			# döner) "backturn" basmaz; ilk aşım "raw" satırı olarak her durumda yazılır (sayım karşılaştırması için)
			var over := {}
			for c in cands:
				if float(c[1]) > 100.0:
					over[c[0]] = c[1]
			for kn in ["grip", "walk", "work"]:
				d["n_" + kn] = (int(d.get("n_" + kn, 0)) + 1) if over.has(kn) else 0
			for c in cands:
				if float(c[1]) <= 100.0:
					continue
				var nn := int(d.get("n_" + str(c[0]), 0))
				var label := ""
				var key := "%d:%s" % [id, c[0]]
				if nn >= 2 and not _look_done.has(key):
					_look_done[key] = true
					label = "backturn"
				elif nn == 1 and not _look_done.has(key + ":raw"):
					_look_done[key + ":raw"] = true
					label = "raw"
				if label != "":
					var who := "Person" if grp == "persons" else "Soldier"
					var fid = p.get("face_id")
					if fid != null and str(fid) != "":
						who += "(" + str(fid) + ")"
					if p.has_meta("spk"):
						who += "[" + str(p.get_meta("spk")) + "]"
					if str(p.name).begins_with("@") == false:
						who += ":" + str(p.name).replace(" ", "_")
					print("LOOKAUDIT %s %s %s %d kind=%s act=%s pose=%s look=%s talking=%s pos=%s" % [label, who, scene, int(c[1]), c[0], act,
						str(p.get("pose")), (str(lt.name) if lt != null else "-"), str(p.get("talking")), gpos.snapped(Vector3.ONE * 0.1)])


func _process(delta: float) -> void:
	var sc := get_tree().current_scene
	if sc and sc.scene_file_path != "" and not sc.scene_file_path.contains("/tests/"):
		flags["cur_scene"] = sc.scene_file_path.get_file().get_basename()
		if autotest and _float_scene != sc.scene_file_path:
			_float_scene = sc.scene_file_path
			get_tree().create_timer(3.0).timeout.connect(_float_audit)
	if autotest:
		_look_audit(delta)
	SteamBridge.tick()
	_pt_track(sc)
	if not get_tree().paused:
		play_time += delta
	_day_t -= delta
	if _day_t <= 0.0 and Hazirlik.hazir():
		_day_t = 0.3
		if _alev == null:
			_alev = load("res://scripts/level/flame.gd")
		_alev.update_day(get_viewport())


var _alev: GDScript


## Atın ya da oyuncunun üstündeki (altındaki düğüm) kişi: duruş denetimleri onu ölçmez
func _binekte(p: Node) -> bool:
	var at: GDScript = load("res://scripts/npc/horse.gd")
	var oyuncu: GDScript = load("res://scripts/player/player.gd")
	var q: Node = p.get_parent()
	while q:
		if is_instance_of(q, at) or is_instance_of(q, oyuncu):
			return true
		q = q.get_parent()
	return false


## Otomatik test denetimi: havada duran karakter (ayağının 0.35 m altında zemin yok). "VISAUDIT float" basar,
## testi düşürmez. Ata biner, oturur, yatar, uçar, kürek çeker, yüzerken ya da hologramken sayılmaz.
## Aday bulunursa iki fizik karesi sonra yeniden ölçülür: o karede kurulan zemin (17'de Büro, sahne açılışından ~3 sn
## sonra) fizik dünyasına henüz yazılmamış olur, ışın çarpmazdı (CI'da 12b → 17 zincirinde Saniye "below=none").
func _float_audit() -> void:
	var sc := get_tree().current_scene
	if sc == null:
		return
	# Dünyanın zemini (WorldWalk) karelere yayılarak katılaşır: yükte 3 sn'de bitmemiş olabiliyor, uzaktaki kişi
	# (36b'de siperdeki kazıcı) "below=none" düşüyordu. Bitene kadar (en çok 30 sn) beklenir.
	var ww := sc.find_child("WorldWalk", true, false)
	var t0 := Time.get_ticks_msec()
	while ww != null and is_instance_valid(ww) and not bool(ww.get("done")) and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
		if get_tree().current_scene != sc:
			return
	var cand: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group("persons"):
		var p := node as Node3D
		if p != null and _floats(p):
			cand.append(p)
	if cand.is_empty():
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	sc = get_tree().current_scene
	if sc == null:
		return
	var n := 0
	for p in cand:
		if not is_instance_valid(p) or not p.is_inside_tree() or not _floats(p):
			continue
		var gp := p.global_position
		n += 1
		if n <= 24:
			# Altında ne var (20 m içinde ilk çarpışma): zeminin nerede kaldığı düzeltmeyi gösterir
			var dq := PhysicsRayQueryParameters3D.create(gp + Vector3(0, 0.3, 0), gp + Vector3(0, -20.0, 0), 1)
			var dh := p.get_world_3d().direct_space_state.intersect_ray(dq)
			var hud_b: GDScript = load("res://scripts/ui/hud.gd")
			var below := "none" if dh.is_empty() else "%.2f:%s" % [(dh["position"] as Vector3).y, hud_b.audit_src(dh["collider"])]
			print("VISAUDIT float scene=%s who=%s pos=%s act=%s meta=%s src=%s below=%s" % [sc.scene_file_path.get_file(), p.name, gp.snapped(Vector3.ONE * 0.1),
				str(p.get("activity")), ",".join(p.get_meta_list()), hud_b.audit_src(p), below])
	if n > 24:
		print("VISAUDIT float scene=%s more=%d" % [sc.scene_file_path.get_file(), n - 24])


## Ayakta, görünür ve ayağının altında (0,35 m) zemin ya da üstünde durduğu görünür bir eşya yok mu
func _floats(p: Node3D) -> bool:
	if not p.is_visible_in_tree() or p.get_meta("hologram", false):
		return false
	# Donmuş dünya (Bölüm 0'ın donan karesi: world.process_mode DISABLED): Godot çarpışma gövdelerini fizik uzayından
	# çıkarır, herkes "below=none" görünür. Denetim yük altında geç başlayıp tam o ana denk gelince yerdekiler dahil
	# 60 kişi havada sayılıyordu. İşlenmeyen kişi ölçülmez.
	if not p.can_process():
		return false
	if p.has_meta("climber") or p.has_meta("corpse") or p.has_meta("no_ground") or p.has_meta("no_audit"):
		# merdivende, ipte, mazgalda (kendi işareti), yerde yatan ceset ya da denetim dışı arka plan (SiegeField
		# RearLife: yük altında uzak zemin henüz kurulmadan ölçülüp "below=none" düşüyordu; Hud._ground_audit ve
		# Unclip de no_audit'i atlar)
		return false
	var act := str(p.get("activity"))
	if act.begins_with("sit") or act in ["ride", "lie", "sleep", "row", "swim", "fly", "hover"]:
		return false
	if _binekte(p):
		return false
	var gp := p.global_position
	var ray := PhysicsRayQueryParameters3D.create(gp + Vector3(0, 0.3, 0), gp + Vector3(0, -0.35, 0), 1)
	if p is CollisionObject3D:
		ray.exclude = [(p as CollisionObject3D).get_rid()]
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and not bool(load("res://scripts/npc/unclip.gd").on_mesh(p, gp))


func reset_run() -> void:
	_snapshots.clear()
	_sonraki = {}
	current_chapter = 1
	play_time = 0.0
	flags.clear()
	telsiz_bag = 2
	paradox = 0
	bag.clear()
	chapter_outcomes.clear()


## Bölüme doğrudan başlanıyorsa (test, geliştirme) önceki bölümlerin makul sonuçlarını kurar.
func ensure_defaults_for(chapter: int) -> void:
	if chapter >= 2 and bag.is_empty() and not flags.get("bag_override", false):
		bag = ["phone", "tape", "chickpeas", "cube", "cologne"] as Array[String]
		if not flags.has("fez"):          # --flag=fez:false ile fessiz başlatılabilir
			flags["fez"] = true
		chapter_outcomes[1] = "1.1"
	if chapter >= 2 and not flags.has("start_bag"):
		flags["start_bag"] = bag.duplicate()
	if chapter >= 3 and not chapter_outcomes.has(2):
		chapter_outcomes[2] = "2.1"
		telsiz_bag = maxi(telsiz_bag, 3)
	if chapter >= 4 and not chapter_outcomes.has(3):
		chapter_outcomes[3] = "3.3"
		flags["sadakat"] = 55
		flags["machine"] = "free"
		flags["nihat_card"] = true
	if chapter >= 5 and not chapter_outcomes.has(4):
		chapter_outcomes[4] = "4a.1"
	if chapter >= 6 and not chapter_outcomes.has(5):
		chapter_outcomes[5] = "5.1"
	if chapter >= 7 and not chapter_outcomes.has(6):
		chapter_outcomes[6] = "6a.1"
		flags["route"] = "A"
		if "chickpeas" in bag:
			flags["leblebi_given"] = true      # mutfak yolu leblebiyle açıldı (varsayılan çantada leblebi var)
			flags["shown"] = {"kadri": ["chickpeas"]}
	if chapter >= 8 and not chapter_outcomes.has(7):
		chapter_outcomes[7] = "7.1"
	if chapter >= 9 and not chapter_outcomes.has(8):
		chapter_outcomes[8] = "8.1"
	if chapter >= 10 and not chapter_outcomes.has(9):
		chapter_outcomes[9] = "9.6"
	if chapter >= 11 and not chapter_outcomes.has(10):
		chapter_outcomes[10] = "10O.1"
		if not flags.has("fatih_name"):
			flags["fatih_name"] = true         # kapıda Sorucu Ağa'ya adını söyledi
	if chapter >= 12 and not chapter_outcomes.has(11):
		chapter_outcomes[11] = "11.2"
	if chapter >= 13 and not chapter_outcomes.has(12):
		chapter_outcomes[12] = "12.1"
	if chapter >= 14 and not chapter_outcomes.has(13):
		chapter_outcomes[13] = "13.1"
		flags["tolga_fate"] = "T1"
	if chapter >= 15 and not chapter_outcomes.has(14):
		chapter_outcomes[14] = "14.1"
		flags["nihat_fate"] = "N1"


## Oynanış sırası: kuşatma (17–26) ana hikâyenin içinde, Bölüm 12 ile 13/14 arasında oynanır.
## Oyuncuya gösterilen bölüm numarası: oynanış sırası. Dosyalar ve sonuç kimlikleri eski numaralarla kalır
## (kuşatma 17–27, sonra 13–15); ekranda kuşatma 13–23, dönüş 24–26 olur. Gizli Bölüm 16 (Gıdak) numarasızdır: "G".
## Gizli bölüm (16) "G". Kuşatma bölümleri ve kuşatmadan sonraki 13–15 Siege.number_of'tan gelir: kuşatmanın
## uzunluğu tarafa göre değişir (yalnız Osmanlı tarafında oynanan bölümler var).
const DISPLAY_NO := {16: -1}
## Ara Bölüm "Beyaz Havlu" (scripts/chapter8y.gd, sahnesi chapter8y.tscn): kayıt ve bölüm listesi için sahte bölüm
## numarası (Büro önsözünün Siege.BUREAU'su gibi); sonucu chapter_outcomes[80] ("8Y.1"–"8Y.3")
const INTERLUDE_8Y := 80


static func display_no(ch: int) -> String:
	if ch == BolumSirasi.BUREAU:
		return "B"          # Büro önsözü: numarası yok (bölüm listesinde 12 ile kuşatma arasında)
	if ch == INTERLUDE_8Y:
		return "A"          # Ara Bölüm "Beyaz Havlu": numarası yok (bölüm listesinde 8 ile 9 arasında)
	var sn := BolumSirasi.number_of(ch)
	if sn > 0:
		return str(sn)
	if ch in BolumSirasi.ORDER:
		return "—"          # bu tarafta oynanmayan kuşatma bölümü
	var n: int = DISPLAY_NO.get(ch, ch)
	return "G" if n < 0 else str(n)


## Sonuç kimliğinin ekrandaki hali: "17.1" → "13.1", "17O.1" → "13O.1", "16.2" → "G.2" (öbürleri aynen).
static func display_outcome(id: String) -> String:
	var dot := id.find(".")
	if dot < 0:
		return id
	var head := id.substr(0, dot)
	var digits := ""
	for c in head:
		if c.is_valid_int():
			digits += c
		else:
			break
	if digits == "":
		return id
	var no := display_no(int(digits))
	if no == "—" and head.ends_with("O"):      # Osmanlı bölümü, kayıt öbür tarafta (bölüm listesinden açıldı): kendi tarafının numarası
		no = str(BolumSirasi.number_of(int(digits), "O"))
	return no + head.substr(digits.length()) + id.substr(dot)


## Metindeki {o:13.6} gibi sonuç anmaları ekrandaki numarayla yazılır (taraf ve sıra değişse de doğru kalır):
## akış şeması etiketleri ve tespit notları sabit numara taşımaz.
static func fill_outcomes(text: String) -> String:
	var i := text.find("{o:")
	while i >= 0:
		var j := text.find("}", i)
		if j < 0:
			break
		var shown := display_outcome(text.substr(i + 3, j - i - 3))
		text = text.substr(0, i) + shown + text.substr(j + 1)
		i = text.find("{o:", i + shown.length())
	return text


static func play_order(ch: int) -> float:
	if ch == BolumSirasi.BUREAU:
		return 12.49          # Büro önsözü: Bölüm 12'den sonra, kuşatmanın ilk sayfasından önce
	if ch == INTERLUDE_8Y:
		return 8.5            # Ara Bölüm "Beyaz Havlu" (yalnız Bizans yolu): Bölüm 8'den sonra, 9'dan önce
	if ch in BolumSirasi.ORDER:
		return 12.5 + BolumSirasi.ORDER.find(ch) * 0.01
	if ch == 16:
		return 13.5           # Gizli Bölüm 16 (Gıdak): 13'ten sonra, 14'ten önce (oynanış sırası 13 → 16 → 14 → 15)
	return float(ch)


func snapshot(chapter: int) -> void:
	current_chapter = chapter
	if _snapshots.has(chapter):
		# Yeniden oynanıyor (ya da kayıttan/bölüm listesinden dönüldü): bölüm başındaki duruma dön
		var snap: Dictionary = _snapshots[chapter]
		flags = snap["flags"].duplicate(true)
		telsiz_bag = snap["telsiz_bag"]
		paradox = snap["paradox"]
		bag.assign(snap["bag"])
		if snap.has("outcomes"):
			chapter_outcomes = (snap["outcomes"] as Dictionary).duplicate()
		# Sonraki bölümlerin eski başlangıçları geçersiz: yeniden oynandıkça yeniden yazılır
		for k in _snapshots.keys():
			if play_order(int(k)) > play_order(chapter):
				_snapshots.erase(k)
	else:
		_snapshots[chapter] = {"flags": flags.duplicate(true), "telsiz_bag": telsiz_bag, "paradox": paradox,
			"bag": bag.duplicate(), "outcomes": chapter_outcomes.duplicate(), "scene": ""}
	_sonraki = {}      # sıradaki bölüm açıldı: kayıt artık onun başıdır
	_autosave.call_deferred(chapter)


# ---------------------------------------------------------------- kayıt

## Zorluk çarpanı: kolay / normal / zor
const DIFF := {
	"foe_dmg": [0.6, 1.0, 1.3], "foe_skill": [-0.15, 0.0, 0.1], "foe_hp": [0.8, 1.0, 1.15],
	"parry": [0.4, 0.28, 0.22], "hazard": [0.6, 1.0, 1.25], "regen": [1.5, 1.0, 0.8],
	"gun_sway": [0.6, 1.0, 1.3], "gun_aim": [1.7, 1.3, 1.0],
}
var _diff_override := -1


func diff(key: String) -> float:
	var row: Array = DIFF[key]
	var v := float(row[clampi(int(settings.get("difficulty", 1)), 0, 2)])
	if key == "parry":
		v *= clampf(float(settings.get("react", 1.0)), 1.0, 2.0)      # erişilebilirlik: tepki süresi
	return v


## Basılı tutma yerine aç/kapa (ayar): tuşa basınca eylem açılır, bir daha basınca kapanır. Input eylemin durumunu
## olaydan önce günceller; bırakma olayı onu kapatınca burada yeniden basılı yapılır.
const TOGGLE_ACTIONS := ["sprint", "gun_aim"]
var _toggled := {}
var _toggle_basili := {}      # tuş ya da tetik o an basılı mı: yalnız yeni basış çevirir


## Açık kalan aç/kapa eylemlerini bırakır (tüfek ele alınırken, ayar kapatılınca)
func toggle_birak(eylemler: Array = TOGGLE_ACTIONS) -> void:
	for a: String in eylemler:
		if _toggled.get(a, false) and InputMap.has_action(a):
			Input.action_release(a)
		_toggled[a] = false


func _toggle_hold(event: InputEvent) -> void:
	if not bool(settings.get("toggle_hold", false)) or autotest:
		return
	for a: String in TOGGLE_ACTIONS:
		if not InputMap.has_action(a) or not event.is_action(a) or event.is_echo():
			continue
		# Kolun tetiği eksendir: çekilirken her küçük değişim yeni bir "basılı" olayıdır, nişan açılıp kapanıyordu
		var once: bool = _toggle_basili.get(a, false)
		var simdi := event.is_pressed()
		if event is InputEventJoypadMotion:
			simdi = absf((event as InputEventJoypadMotion).axis_value) >= (0.3 if once else 0.5)
		if simdi and not once:
			_toggled[a] = not _toggled.get(a, false)
		_toggle_basili[a] = simdi
		if _toggled.get(a, false):
			Input.action_press(a)
		else:
			Input.action_release(a)


## Test koşusu, görüntü çekimi ya da (paketli oyunda) durumu elle kuran bir test bayrağı: kayıt, ayar ve başarım
## dosyalarına dokunulmaz.
func _saving_disabled() -> bool:
	return autotest or shots_dir != "" or _cli_tamper


## Yaratıcı Menüsü'nden açılan deneme koşusu: hikâyenin otomatik kaydına ("Devam et") yazmaz; yuvaya elle kaydedilebilir.
## Başlık ekranına dönünce ya da bir kayıt yüklenince biter.
var deneme_kosusu := false


func _autosave(chapter: int) -> void:
	var scene := get_tree().current_scene
	if scene != null and _snapshots.has(chapter):
		_snapshots[chapter]["scene"] = scene.scene_file_path
	if not _saving_disabled() and not deneme_kosusu:
		_write(AUTO_PATH, run_data())


## Bu oyunun kaydı: bütün bölüm başları, şimdiki bölüm, süre ve tarih. Bölüm bittiyse sıradakinin başı ("sonraki") ve
## açık dünyada yolda olunduğu ("yol") da yazılır: otomatik kayıt da elle kaydedilen yuva da biten bölümün başına dönmez.
func run_data() -> Dictionary:
	var d := {"version": 1, "chapter": current_chapter, "snapshots": _snapshots.duplicate(true),
		"play_time": play_time, "date": Time.get_datetime_string_from_system(false, true)}
	if not _sonraki.is_empty():
		d["sonraki"] = _sonraki.duplicate(true)
	var y: Dictionary = yol_gd().durum()
	if not y.is_empty():
		d["yol"] = y
	return d


## Biten bölümün ardından gelen bölüm ve o anki durum (_sonraki_yaz doldurur, bölüm açılınca snapshot boşaltır)
var _sonraki := {}
## Son yazılan bölüm sonucu ve hangi sahnede yazıldığı (yolun tablosu buna bakar): {"yol", "id"}
signal sonuc_yazildi          # bölüm sonucu yazıldı (zincir botu sıradakine buradan geçer)
var son_sonuc := {}
var _yol_aday := ""      # sıradaki bölüm olarak istenen sahne: anket ve "Geri" change_scene'i ikinci kez çağırınca işaret kaybolmasın
var _yol_betik: GDScript


## Açık dünya: görevden göreve oyuncunun kendi gittiği yolun yönetmeni (scripts/acikdunya/yol.gd; hepsi static işlev)
func yol_gd() -> GDScript:
	if _yol_betik == null:
		_yol_betik = load("res://scripts/acikdunya/yol.gd")
	return _yol_betik


## Oyuncu göreve vardı: otomatik kayıttan yol parçası kalkar, "Devam Et" bölümü kendi başından açar
func yol_kaydi_sil() -> void:
	if _saving_disabled() or deneme_kosusu:
		return
	var d := read_auto()
	if d.has("yol") and int(d.get("chapter", -1)) == current_chapter:
		d.erase("yol")
		_write(AUTO_PATH, d)


## Kayıt önce geçici dosyaya yazılır, sonra yerine taşınır; eski kayıt .bak olarak kalır. Yazım ortasında oyun
## kapanırsa (elektrik, çökme) kayıt yarım kalıp silinmesin: read_save bozuk dosyada yedeğe döner.
func _write(path: String, data: Dictionary) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(var_to_str(data))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(tmp, path) != OK and FileAccess.file_exists(path + ".bak"):
		DirAccess.rename_absolute(path + ".bak", path)


func read_save(path: String) -> Dictionary:
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var v: Variant = str_to_var(FileAccess.get_file_as_string(p))
		if v is Dictionary and (v as Dictionary).has("snapshots"):
			return v
	return {}


func read_auto() -> Dictionary:
	return read_save(AUTO_PATH)


## 1..SLOTS yuvalar; ardından gelenler (SLOTS + 1 ..) geri dönmeden önceki oyunların kopyaları
func read_slot(i: int) -> Dictionary:
	return read_save(SLOT_PATH % i if i <= SLOTS else ONCEKI_PATH % (i - SLOTS))


func save_slot(i: int) -> void:
	if not _saving_disabled():
		yol_gd().kazanc_yaz()      # açık dünyada yoldaysa kesedeki akçe ve çanta da yuvaya girer (yolda değilse bir şey yapmaz)
		_write(SLOT_PATH % i, run_data())


## a kaydındaki her bölüm başı (ve varsa sıradaki bölümü) b'de de aynen var mı: varsa a silinince ilerleme kaybolmaz.
static func _icinde(a: Dictionary, b: Dictionary) -> bool:
	if not (a.get("sonraki", {}) as Dictionary).is_empty() and var_to_str(a["sonraki"]) != var_to_str(b.get("sonraki", {})):
		return false
	var bs: Dictionary = b["snapshots"]
	for k in (a["snapshots"] as Dictionary).keys():
		if not bs.has(k) or var_to_str(a["snapshots"][k]) != var_to_str(bs[k]):
			return false
	return true


## Otomatik kayıttaki oyun, yüklenen oyunda (kalan) olmayan bölümler taşıyorsa üzerine yazılmadan önce ayrı dosyaya
## kopyalanır. Eskiden 25. bölümden 4'e yalnız bakıp çıkan oyuncunun 5-25'i hemen ve sessizce siliniyordu. Yer dolunca
## saklananların en az ilerlemişi gider: küçük geri dönüşler uzun oyunun kopyasını ezmez.
func _onceki_yedekle(kalan: Dictionary) -> void:
	if _saving_disabled():
		return
	var eski := read_auto()
	if eski.is_empty() or _icinde(eski, kalan):
		return
	var yer := 1
	var en_az := INF
	for i in range(1, ONCEKI + 1):
		var d := read_save(ONCEKI_PATH % i)
		var ile := -1.0                         # boş yer, ya da yeni kopyanın zaten içerdiği oyun: önce o kullanılır
		if not d.is_empty():
			if _icinde(eski, d):
				return
			if not _icinde(d, eski):
				ile = play_order(int(d["chapter"]))
		if ile < en_az:
			en_az = ile
			yer = i
	_write(ONCEKI_PATH % yer, eski)


## Sahne değişiyor: yeni bölümün HUD'u kurulana kadar duraklatma menüsü açılmaz (açılırsa yeni bölüm
## duraklatılmış başlar ve oyun donmuş görünür). Hud._ready sıfırlar.
var changing := false
## Süren (ya da son) sahne değişiminin hedefi
var gidilen_sahne := ""
## Akış şeması ekranda ve sıradaki bölüm açık (Hud.show_flowchart açar, change_scene kapatır)
var sema_bekliyor := false
## Şemadan çıkış isteği: "cik" (Q, duraklatmada Çıkış, pencereyi kapatma) ya da "menu" (Ana menü). Sıradaki sahneyi yalnız
## bölümün "next" dalı bilir: şema "next" döner, change_scene o yolu otomatik kayda yazıp sahneyi açmadan çıkar.
## "dur": şemada duraklatma menüsü istendi. Yol yine önce yazılır, şema ekranda kalır ve menü açılır (Hud.sema_surdur):
## yuvaya kaydetmek, geri dönmek ve başka kayıt yüklemek de biten bölümü kaybettirmez.
var cikista_kaydet := ""


func sema_ac(on: bool) -> void:
	sema_bekliyor = on
	get_tree().auto_accept_quit = not on and not playtest_on()      # pencere kapatılırken de önce kayıt yazılsın


## Bölüm bitti: otomatik kayda sıradaki bölümün başı da yazılır (yol ve o anki durum). Sıradaki bölüm açılınca kendi kaydı
## bunun yerine geçer; ondan önce çıkılırsa (şemada "Çık", yüklenirken kapanma) "Devam Et" bitirilen bölümün başını değil
## sıradakini açar. Eski kayıtlarda bu alan yoktur, eskisi gibi açılırlar.
func _sonraki_yaz(path: String) -> void:
	var ad := path.get_file().get_basename()
	if _saving_disabled() or not ad.begins_with("chapter") or ad in ["chapter0", "chapter1"] or not ResourceLoader.exists(path):
		return
	_sonraki = {"path": path, "flags": flags.duplicate(true), "telsiz_bag": telsiz_bag, "paradox": paradox,
		"bag": bag.duplicate(), "outcomes": chapter_outcomes.duplicate(),
		"chapter": BolumSirasi.BUREAU if path == BolumSirasi.PROLOGUE and not flags.get("siege_bureau_done", false) else ad.to_int()}
	if not deneme_kosusu:             # deneme koşusu yalnız yuvaya elle kaydedilir
		_write(AUTO_PATH, run_data())


func _semadan_cik(path: String, jump: bool) -> void:
	var nasil := cikista_kaydet
	cikista_kaydet = ""
	if nasil == "dur":
		get_tree().get_first_node_in_group("hud").sema_surdur(path, jump)
	elif nasil == "menu":
		skip_title = false
		change_scene("res://scenes/chapter1.tscn")
	elif not await quit_game():
		change_scene(path, jump)      # oyun testi kartında "Geri": oyun sıradaki bölümle sürer


const ANA_MENU := "res://scenes/main.tscn"
const BOLUM_1 := "res://scenes/chapter1.tscn"


## Ana menü: açılışın hafif sahnesi (boot.gd → ana_menu.gd), Bölüm 1 kurulmadan. skip_title isteyen Bölüm 1'in kendisini ister;
## test ve çekim eskisi gibi Bölüm 1'den geçer.
func menu_yolu(path: String) -> String:
	if path == BOLUM_1 and not skip_title and not autotest and shots_dir == "" and not exitcheck:
		return ANA_MENU
	return path


## Arkadaki hazırlık (Hazirlik) sürerken istenen bölüm: perde hemen gelir, iş hazırlık bitince olağan yoldan yapılır
func _hazir_olunca(path: String, olacak: Callable) -> void:
	changing = true
	gidilen_sahne = path
	if _perde_olur():
		_show_loader(true, path)
	while Hazirlik.suruyor():
		await get_tree().process_frame
		if _loader != null:
			_loader.set_progress(Hazirlik.pay() * 0.3)
	changing = false
	olacak.call()


## Sahne değişimi tek kapıdan: duraklatma kalkar, zaman ölçeği ve ses durumu sıfırlanır, üst üste çağrı yok sayılır.
func change_scene(path: String, jump := true) -> void:
	if changing or _pt_survey_busy:
		return
	path = menu_yolu(path)
	if Hazirlik.suruyor():
		_hazir_olunca(path, change_scene.bind(path, jump))
		return
	if sema_bekliyor:
		sema_ac(false)
		if jump:                      # "Bölümü yeniden oyna", geri dönüş ve kayıt yükleme jump = false ile gelir
			_sonraki_yaz(path)
			_yol_aday = path
		else:
			_yol_aday = ""            # şema menü için durdurulmuştu, oyuncu başka yere gidiyor
	if cikista_kaydet != "":
		_semadan_cik(path, jump)
		return
	# Oyun testi: bölüm bittiyse (sonucu yazıldı) sıradaki sahneden önce kısa anket; sonra bölüm kaydı kapanır
	if playtest_on() and not _pt_seg.is_empty() and _pt_seg.has("outcome") and not _pt_seg.has("survey"):
		_pt_survey_then(path, jump)
		return
	_pt_close("done" if _pt_seg.has("outcome") else "left")
	# Açık dünya: bu geçişi oyuncu kendisi yürüyecekse sahne şimdi değişmez (yol.gd; satırı yoksa bugünkü geçiş)
	if _yol_aday == path and yol_gd().basla(get_tree().current_scene, path):
		_yol_aday = ""
		return
	_yol_aday = ""
	yol_gd().degisiyor(path)
	pending_jump = {}
	if jump:
		var from := BolumSirasi.jump_from_label()
		var to := BolumSirasi.jump_label(path)
		if from != "" and to != "" and from != to:
			var back: bool = flags.get("siege_done", false) and path == BolumSirasi.return_path()
			# Tutuklu (11.1) ayrıldığı ana değil Büro'nun Bekleme Salonu'na döner: "Sizi alıyorum" (Siege.jump_label)
			var donus := "UI_JUMP_CAP_IN" if BolumSirasi.tutuklu() else "UI_JUMP_CAP_RETURN"
			pending_jump = {"from": from, "to": to, "caption": TranslationServer.translate(
				donus if back else "UI_JUMP_CAP_%d" % (1 + absi(hash(path)) % 4))}
	# Bayrağı iki yolun kendisi indirir (_change_with_loader, _unlock_after_change). Motorun scene_changed sinyaline BAĞLANMAZ: 4.4'te yoktu,
	# 4.8'de var; işlev iki kez koşuyor, perde çizim hazırlığından (Isitma) ÖNCE kalkıyordu: çark donuk kalıyor, sırasını bekleyen yerler ısınmıyordu
	changing = true
	gidilen_sahne = path
	_yerlesme_bitir()
	get_tree().paused = false
	Audio.hold(false)             # menü açıkken sahne değiştiyse müzik ve ortam sesi durdurulmuş kalmasın
	Engine.time_scale = 1.0
	Audio.voice_space("outdoor")
	LoadingScreen.olcum_ac("sahne", true)       # G19: YUKLEMEAUDIT (yalnız ölçüm kipinde)
	if autotest or shots_dir != "" or DisplayServer.get_name() == "headless" or not ResourceLoader.exists(path):
		_onbellek_supur()
		yol_gd().sahne_bosaliyor()
		preload("res://scripts/acikdunya/emanet.gd").devret(get_tree().current_scene, path)      # zincir botu da oyuncunun yolunu sınasın
		get_tree().change_scene_to_file.call_deferred(path)
		_unlock_after_change()
	else:
		_change_with_loader(path)


## BELLEK44: önbelleklerde biten bölümün kullanmadığı (daha eski bölümlerden kalan) model, ağ ve malzemeler bırakılır
## (scripts/level/bellek.gd); yoksa her bölümün modelleri oyun kapanana dek bellekte birikiyordu
func _onbellek_supur() -> void:
	var r: Array = preload("res://scripts/level/bellek.gd").supur()
	if int(r[0]) > 0:
		print("BELLEK supur kayit=%d ms=%d" % r)


## Perdesiz değişimde (test, çekim) bayrak iki kare sonra iner: Godot 4.4'te scene_changed sinyali yok, bayrak
## inmezse aynı süreçte sonraki her change_scene yutuluyordu (zincirli testte 13 → 16 → ...).
func _unlock_after_change() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if preload("res://scripts/acikdunya/emanet.gd").hep and preload("res://scripts/acikdunya/emanet.gd").var_mi():
		preload("res://scripts/acikdunya/emanet.gd").birak()
	changing = false


## Oyuncunun gördüğü sahne değişimi (devam et, bölümün başına dön, kayıt yükle, bölüm geçişleri): önce kararır ve
## "Yükleniyor" yazar, sahnenin kaynakları arka planda yüklenirken pencere çizmeye devam eder. Eskiden ağır bir bölüm
## (26, Edirne) yüklenirken ekran saniyelerce donuk kalıyor, oyun çöktü sanılıyordu (Windows "yanıt vermiyor").
var _loader: LoadingScreen


func _change_with_loader(path: String) -> void:
	_show_loader(true, path)
	# Kararma ve yazı çizilsin
	await get_tree().process_frame
	await get_tree().process_frame
	# Eski bölüm yüklemeden önce boşaltılır. Eskiden perdenin arkasında duraklatılmış bekliyordu: yükleme saniyeler
	# sürerken onun zamanlayıcıları dolmaya devam ediyor, yeni sahneye geçilen karede hepsi birden ağaçtan çıkmış
	# Hud'a ve bölüm yönetmenine (Edirne) sesleniyordu (yüzlerce hata; Windows'ta "bölümün başına dön" ve "kaldığım
	# yerden devam et" çökmesi). Silinmiş nesnenin bekleyen işi uyanınca sessizce düşer.
	var t_bos := Time.get_ticks_msec()
	_onbellek_supur()
	yol_gd().sahne_bosaliyor()
	preload("res://scripts/acikdunya/emanet.gd").devret(get_tree().current_scene, path)      # aynı dünya sıradakinde de varsa ayakta kalır
	get_tree().unload_current_scene()
	LoadingScreen.olcum_bosalt(Time.get_ticks_msec() - t_bos)
	await get_tree().process_frame
	var ok := ResourceLoader.load_threaded_request(path) == OK
	OndenDosya.iste(path)      # bölümün model, doku ve sesleri de aynı anda okunur
	var t := 0.0
	while ok and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		t += get_process_delta_time()
		var prog := []
		ResourceLoader.load_threaded_get_status(path, prog)
		if _loader != null and not prog.is_empty():
			_loader.set_progress(float(prog[0]) * 0.4)      # G19: dosya yüklemesi çubuğun ilk %40'ı; kalanı kurulum
	var ps: PackedScene = null
	if ok and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		ps = ResourceLoader.load_threaded_get(path) as PackedScene
	await get_tree().process_frame
	# İlk 3B kare tek seferde 6-16 sn sürüyordu: sahne kurulana dek 3B çizilmez, sonra perdenin arkasında parça parça çizilir
	var isit := Isitma.acik() and path != ANA_MENU
	if isit:
		get_tree().root.disable_3d = true
	if ps != null:
		get_tree().change_scene_to_packed(ps)
	else:
		get_tree().change_scene_to_file(path)
	# Perde yeni bölüm kurulunca kalkar. Godot 4.4'te SceneTree.scene_changed yok (4.5'te geldi): v0.99.13'te perde
	# yalnız o sinyale bağlıydı, hiç kalkmıyordu ("Yükleniyor" ekranda kaldı, oyun arkasında sesiyle sürüyordu).
	var wait := 0
	while (get_tree().current_scene == null or not get_tree().current_scene.is_node_ready()) and wait < 600:
		await get_tree().process_frame
		wait += 1
	if preload("res://scripts/acikdunya/emanet.gd").hep and preload("res://scripts/acikdunya/emanet.gd").var_mi():
		preload("res://scripts/acikdunya/emanet.gd").birak()      # yeni bölüm istemediyse eski dünya bellekte kalmasın
	_on_scene_changed(isit)


func _show_loader(on: bool, path := "") -> void:
	if on and _loader == null:
		_loader = LoadingScreen.new(path)
		add_child(_loader)
	elif not on and _loader != null:
		# Perde yumuşakça açılır (yeni bölüm kendi kararmasından gelir). G19: kalkan perde nabızda çizilmez (0,4 sn'lik
		# solmada Props/v2 nabzı perdeyi yeniden çizip titretiyordu)
		if LoadingScreen.current == _loader:
			LoadingScreen.current = null
		var old := _loader
		_loader = null
		old.gecikme_bitti()
		for c in old.get_children():
			if c is CanvasItem:
				old.create_tween().tween_property(c, "modulate:a", 0.0, 0.35)
		get_tree().create_timer(0.4, true, false, true).timeout.connect(old.queue_free)


## G19 — Bölüm ortası yeniden kurulum (31o Eyüp/Ayasofya evresi, 24 → Ayasofya, 13/26 dünyaları): eşzamanlı (await'siz)
## perde. Otomatik test/çekim/başsızda yalnız kurulum kapsamı ve ölçüm açılır. perde=false: beyaz kararmalı yerlerde
## (13, 26) koyu perde açılmaz, yalnız nabız (kapsam). Çağıran kurulum bitince kurulum_perdesi_kapat()'ı çağırır.
func kurulum_perdesi_ac(path: String, evre: String, perde := true, oyuncu: Node = null) -> void:
	_kurulum_ac(evre, oyuncu)
	if not perde or not _perde_olur() or _loader != null:
		return
	_show_loader(true, path)
	_loader.kapak_hemen()
	# Perde bir kez hemen çizilir (bekleme yok): kurulum bu karede başlar
	var root := get_tree().root
	var was := root.gui_disable_input
	root.gui_disable_input = true
	DisplayServer.process_events()
	root.gui_disable_input = was
	_loader._process(0.0)
	var d3 := root.disable_3d
	root.disable_3d = true
	RenderingServer.force_draw(true, 0.0)
	root.disable_3d = d3
	_kurulum_perdeli = true


## Bekleyebilen çağıran için (await): perde kurulumdan iki kare önce kurulur, yerleşimi ve çizimi o karelerde yapılır
## (ertelenmiş kuyruk; kurulumun ortasında işlenmez). Yalnız PERDE_GEC'ten uzun süren kurulumda belirir. Testte, çekimde ve
## açılış perdesi hâlâ dururken beklemeden döner. Ekran karartılmışken çağrılır.
const PERDE_GEC := 600

func kurulum_perdesi_bekle(path: String, evre: String, oyuncu: Node = null) -> void:
	_kurulum_ac(evre, oyuncu)
	if not _perde_olur() or _loader != null:
		return
	_show_loader(true, path)
	_loader.gecik(PERDE_GEC)
	_kurulum_perdeli = true
	await get_tree().process_frame
	if _loader != null:
		_loader.kapak_hemen()
	await get_tree().process_frame


func _perde_olur() -> bool:
	return not (autotest or shots_dir != "" or DisplayServer.get_name() == "headless")


var _kurulum_ani := [0, ""]      # bölüm ortası kurulumun başladığı an ve evresi: yarım saniyeyi aşan günlüğe yazılır

func _kurulum_ac(evre: String, oyuncu: Node) -> void:
	_kurulum_ani = [Time.get_ticks_msec(), evre]
	# Önceki kurulumun perdesi daha kalkmadıysa bu kurulum onu devralır
	_yerlesme += 1
	LoadingScreen.yerlesiyor = false
	if _yerlesen != null and _yerlesen == _loader:
		_kurulum_perdeli = true
	_yerlesen = null
	LoadingScreen.olcum_ac(evre, false)
	LoadingScreen.kurulum_basla(evre)
	# Yutulan girdi Input tekil durumunu yine günceller (is_action_just_pressed): oyuncu kurulum bitene + 2 kare donuk
	_kurulum_oyuncu = null
	if oyuncu != null and is_instance_valid(oyuncu) and not bool(oyuncu.get("frozen")):
		oyuncu.set("frozen", true)
		_kurulum_oyuncu = oyuncu


var _kurulum_perdeli := false
var _kurulum_oyuncu: Node = null


## Perde açıldıysa kişiler giyinip süs yerleşene kadar kalır (_yerlesme_bekle); `await` eden çağıran o ana dek bekler,
## etmeyen sürer. Testte ve çekimde beklemeden döner.
func kurulum_perdesi_kapat() -> void:
	if _kurulum_ani[0] > 0 and Time.get_ticks_msec() - int(_kurulum_ani[0]) > 500:
		print("KURULUM %s %s %d ms" % [get_tree().current_scene.scene_file_path.get_file() if get_tree().current_scene else "-", _kurulum_ani[1], Time.get_ticks_msec() - int(_kurulum_ani[0])])
	_kurulum_ani[0] = 0
	LoadingScreen.kurulum_bitir()
	LoadingScreen.olcum_kapat()
	if _kurulum_oyuncu != null:
		_kurulum_coz(_kurulum_oyuncu)
		_kurulum_oyuncu = null
	if _kurulum_perdeli:
		_kurulum_perdeli = false
		await _yerlesme_bekle(_loader)
	elif _loader == null:
		_yerlesme_bekle(null)      # perdesiz (beyaz) kararma: yalnız nabız sürer


## Kişilerin modeli ilk _process'te (GDeri._kur), süs ve yürüyen halk iki fizik karesi sonra (Dressing.auto) kurulur:
## kurulumun en ağır kareleri perdenin dışında kalıyordu. En az 3, en çok YERLESME_KARE kare.
const YERLESME_KARE := 8
var _yerlesme := 0
var _yerlesen: LoadingScreen
var _yer_isit := false      # bölüm ortası kurulumda 3B çizim perde kalkana dek kapalı

func _yerlesme_bekle(perde: LoadingScreen) -> void:
	_yerlesme += 1
	var ben := _yerlesme
	_yerlesen = perde
	LoadingScreen.yerlesiyor = true
	# Yeni yerin ilk çizimi de perdenin arkasında parça parça (açılıştaki gibi): tek karede 1-3 sn donuyordu
	if perde != null and Isitma.acik() and not get_tree().root.disable_3d:
		get_tree().root.disable_3d = true
		_yer_isit = true
	for k in YERLESME_KARE:
		await get_tree().process_frame
		if ben != _yerlesme:
			return            # yeni bir kurulum ya da sahne değişimi perdeyi devraldı
		if k == 1 and perde != null:
			_akis_bitir()
		if k >= 2 and not _yerlesmedi():
			break
	_yerlesme_bitir()


## Kendi bütçesiyle akan kurulumlar (ordugâhın yakın çadırları, mahallenin avluları): kameranın çevresindekiler perde altında biter. Perde
## kalkınca akarlarsa oyunun ilk saniyeleri saniyede 4-5 kareye düşüyordu (23, 31o, 8y). Kamera yerini almış olmalı: en az iki kare sonra çağrılır
func _akis_bitir() -> void:
	var t0 := Time.get_ticks_msec()
	var sure := {}
	for n in get_tree().get_nodes_in_group("kurulum_akisi"):
		var t1 := Time.get_ticks_msec()
		n.call("akis_bitir")
		sure[String(n.name)] = Time.get_ticks_msec() - t1
	if Time.get_ticks_msec() - t0 > 20:
		print("AKISBITIR %d ms %s" % [Time.get_ticks_msec() - t0, sure])


func _yerlesmedi() -> bool:
	return LoadingScreen.is_suren() or load("res://scripts/npc/g_deri.gd").giyinen_var()


func _yerlesme_bitir() -> void:
	_yerlesme += 1
	LoadingScreen.yerlesiyor = false
	if _yer_isit:
		_yer_isit = false
		if not changing:
			Isitma.kos(_loader)
		get_tree().root.disable_3d = false
	if _yerlesen != null and _yerlesen == _loader:
		_show_loader(false)
	_yerlesen = null


## Çağıranı bekletmeden: iki kare sonra oyuncu çözülür (kurulumdan önce donuk değilse ve hâlâ donuksa)
func _kurulum_coz(oyuncu: Node) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(oyuncu) and bool(oyuncu.get("frozen")):
		oyuncu.set("frozen", false)


func _on_scene_changed(isit := false) -> void:
	changing = false
	if _loader != null:
		load("res://scripts/npc/onden_liste.gd").yukle(get_tree().current_scene)      # bölüm ortasında ilk görünecek kişilerin modelleri perde altında
		# Yeni bölüm kendi kararmasından açılır: bir iki kare sonra perde kalkar
		await get_tree().process_frame
		await get_tree().process_frame
		_akis_bitir()
		# Dünyasını ilk karelerde kuran bölümde (44b) kişiler daha giyinmemiş, süs yerleşmemiş olabilir: en çok 4 kare daha
		var k := 0
		while k < 4 and not changing and _yerlesmedi():
			LoadingScreen.yerlesiyor = true
			await get_tree().process_frame
			k += 1
		if k > 0:
			LoadingScreen.yerlesiyor = false
		if isit:
			if not changing:
				Isitma.kos(_loader)
			get_tree().root.disable_3d = false
		if not changing:      # bu arada yeni bir sahne değişimi başladıysa perde onundur
			OndenDosya.birak()
			_show_loader(false)
	elif isit:
		get_tree().root.disable_3d = false


## Akış şemasındaki "Tekrar oyna": aynı bölüm yükleme perdesiyle baştan açılır (bölüm kendi başlangıç kaydına döner,
## snapshot). Eskiden reload_current_scene: eski bölümün bekleyen işleri yeni sahne kurulurken uyanıyordu.
func replay_scene() -> void:
	var sc := get_tree().current_scene
	var yol := sc.scene_file_path if sc and sc.scene_file_path != "" else "res://scenes/chapter1.tscn"
	if yol == "res://scenes/chapter1.tscn":
		skip_title = true             # yoksa başlık ekranı açılır, "Yeni oyun" da Bölüm 0'a gider
	change_scene(yol, false)


## Kayıttan bir bölümün başına döner (chapter = -1: kayıttaki son bölüm). deneme: Yaratıcı Menüsü'nün denemesi sürüyor
## (otomatik kayda yazılmaz, yedek de gerekmez).
func load_run(data: Dictionary, chapter := -1, deneme := false) -> void:
	if changing:
		return
	if Hazirlik.suruyor():
		_hazir_olunca(kayit_yolu(data, chapter), load_run.bind(data, chapter, deneme))
		return
	deneme_kosusu = deneme
	review_goal = {}                  # başka oyunun hedefi
	var yol := prepare_load(data, chapter)
	if not deneme:
		_onceki_yedekle({"snapshots": _snapshots, "sonraki": data.get("sonraki", {}) if chapter < 0 else {}})
	change_scene(yol, false)


## load_run'ın durum kısmı (sahne değiştirmeden; tests/siege_snap.gd de kullanır): bölüme kadarki kayıtları kurar,
## açılacak sahneyi döner.
func prepare_load(data: Dictionary, chapter := -1) -> String:
	var snaps: Dictionary = data["snapshots"]
	var sonraki: Dictionary = data.get("sonraki", {}) if chapter < 0 else {}
	yol_gd().durum_yukle(data.get("yol", {}) if chapter < 0 else {})      # yolda kaydedildiyse oyuncu dinlendiği yerde uyanır
	if chapter < 0:
		chapter = int(data["chapter"])
	elif play_order(chapter) <= play_order(int(data.get("chapter", 0))):
		stats["rewinds"] = int(stats.get("rewinds", 0)) + 1
	reset_run()
	for k in snaps.keys():
		if play_order(int(k)) <= play_order(chapter):
			_snapshots[int(k)] = (snaps[k] as Dictionary).duplicate(true)
	play_time = float(data.get("play_time", 0.0))
	current_chapter = chapter
	if not sonraki.is_empty() and ResourceLoader.exists(String(sonraki["path"])):
		# Bölüm bitince çıkılmıştı: durum o anki hâliyle kurulur, sıradaki bölüm açılınca kendi kaydını alır
		flags = (sonraki["flags"] as Dictionary).duplicate(true)
		telsiz_bag = int(sonraki["telsiz_bag"])
		paradox = int(sonraki["paradox"])
		bag.assign(sonraki["bag"])
		chapter_outcomes = (sonraki["outcomes"] as Dictionary).duplicate()
		return String(sonraki["path"])
	var path := _kayit_sahnesi(_snapshots, chapter)
	if path == BOLUM_1:
		skip_title = true
	return path


func _kayit_sahnesi(snaps: Dictionary, chapter: int) -> String:
	if chapter <= 1 or not snaps.has(chapter):
		return BOLUM_1
	var path: String = snaps[chapter].get("scene", "")
	if path == "":
		path = BolumSirasi.PROLOGUE if chapter == BolumSirasi.BUREAU else "res://scenes/chapter%d.tscn" % chapter
	if not ResourceLoader.exists(path):
		# Eski kayıt, adı değişmiş ya da kaldırılmış bir sahneyi gösteriyor: bölümün kendi sahnesine, o da yoksa başa dön
		path = "res://scenes/chapter%d.tscn" % chapter
		if not ResourceLoader.exists(path):
			path = BOLUM_1
	return path


## Kaydın açacağı sahne, hiçbir şeyi değiştirmeden (yükleme perdesinin adı ve kapağı; menünün önden hazırlığı)
func kayit_yolu(data: Dictionary, chapter := -1) -> String:
	if data.is_empty():
		return BOLUM_1
	var sonraki: Dictionary = data.get("sonraki", {}) if chapter < 0 else {}
	if not sonraki.is_empty() and ResourceLoader.exists(String(sonraki["path"])):
		return String(sonraki["path"])
	return _kayit_sahnesi(data["snapshots"], int(data["chapter"]) if chapter < 0 else chapter)


## Bu oyunun içinden bir bölümün başına dön (duraklatma menüsü).
func rewind_to(chapter: int) -> void:
	var hedef := review_goal          # Vaka Dosyası'ndan seçilen hedef geri dönüşte kalır
	load_run(run_data(), chapter, deneme_kosusu)
	review_goal = hedef


## Vaka Dosyası hedefinin söylediği karar. O bölüm geçildiyse boş (kutuda yalnız final kalır); bölüme yeniden dönülünce
## yine söylenir: karar bir daha verilecek.
func hedef_adimi() -> String:
	return str(review_goal.get("step", "")) if play_order(current_chapter) <= play_order(int(review_goal.get("ch", 0))) else ""


## Hikâye kaydı tutmayan sahneler: açılıştaki gedik (Bölüm 0), Sonsuz Kuşatma ve Kum Havuzu'ndan yapılan bölümler. current_chapter orada 1'dir.
func kayitsiz_sahne() -> String:
	var sc := get_tree().current_scene
	var ad := sc.scene_file_path.get_file().get_basename() if sc else ""
	if ad in ["arena", "chapter0"]:
		return ad
	# Kum Havuzu'ndan yapılan bölüm (scripts/kum/bolum.gd "kayitsiz" metasını koyar)
	return (ad if ad != "" else "kum") if sc != null and sc.has_meta("kayitsiz") else ""


## Duraklatma menüsündeki "Bölümün başına dön". Kayıtsız sahne kendi başından açılır: rewind_to(1) garajı açıyor,
## Sonsuz Kuşatma'dan dönünce hikâyenin otomatik kaydını da boş koşuyla eziyordu.
func restart_chapter() -> void:
	if kayitsiz_sahne() != "":
		replay_scene()
	else:
		rewind_to(current_chapter)


func reached_chapters(data: Dictionary) -> Array[int]:
	var out: Array[int] = [1]
	if data.is_empty():
		return out
	for k in (data["snapshots"] as Dictionary).keys():
		if int(k) > 1:
			out.append(int(k))
	out.sort_custom(func(a: int, b: int) -> bool: return play_order(a) < play_order(b))
	return out


# ---------------------------------------------------------------- ayarlar

func _setup_buses() -> void:
	for b in ["Music", "SFX", "Voice"]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	# Konuşma hızı: oynatıcılar pitch_scale ile hızlanır, bu kaydırıcı sesi kayıttaki perdeye geri indirir. Yankıdan
	# önce gelsin (Audio.voice_space yankıyı sona ekler)
	var vbus := AudioServer.get_bus_index("Voice")
	var has_shift := false
	for i in AudioServer.get_bus_effect_count(vbus):
		if AudioServer.get_bus_effect(vbus, i) is AudioEffectPitchShift:
			has_shift = true
	if not has_shift:
		var ps := AudioEffectPitchShift.new()
		ps.fft_size = AudioEffectPitchShift.FFT_SIZE_2048
		ps.oversampling = 8
		AudioServer.add_bus_effect(vbus, ps, 0)
	# Konuşma müziği bastırmasın: Music yolunda Voice'a bağlı (sidechain) kompresör; biri konuşurken müzik 9-13 dB
	# iner, susunca yavaşça döner (ses denetimi: 6 bölümde müzik konuşmayla aynı yükseklikteydi)
	var mbus := AudioServer.get_bus_index("Music")
	var has_duck := false
	for i in AudioServer.get_bus_effect_count(mbus):
		if AudioServer.get_bus_effect(mbus, i) is AudioEffectCompressor:
			has_duck = true
	if not has_duck:
		var comp := AudioEffectCompressor.new()
		comp.sidechain = &"Voice"
		comp.threshold = -32.0
		comp.ratio = 1.5      # söz sürerken müzik 9-13 dB iner (3,0 yazılınca 18-26 dB iniyor, müzik her sözde kesiliyordu; Godot payı 2,08 ile çarpar: kompresor_dene)
		comp.attack_us = 20000.0
		comp.release_ms = 450.0
		comp.gain = 0.0
		AudioServer.add_bus_effect(mbus, comp, 0)
	# Seviye düzeltmesi (VoiceGain) bazı satırların tepesini 0 dBFS üstüne taşıyor: çıkışta kırpılmasın
	var master := AudioServer.get_bus_index("Master")
	var has_limiter := false
	for i in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter:
			has_limiter = true
	if not has_limiter:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.2      # örnek arası tepe de -1 dB'yi aşmasın
		lim.pre_gain_db = -2.0     # ses karışımı -16 LUFS dolayı (ölçüm: bölüm 17 -15,2, 20 -12,6 idi)
		AudioServer.add_bus_effect(master, lim)


func _load_settings() -> void:
	var cfg: ConfigFile = null if _saving_disabled() else _load_cfg(SETTINGS_PATH)
	if cfg != null:
		for k in settings.keys():
			settings[k] = cfg.get_value("settings", k, settings[k])
	apply_settings.call_deferred()


## Bölüm içinde seçilen en düşük zorluk (Player._ready başlatır): "Zor Pazartesi" bölümün sonundaki ayara bakmasın
var en_dusuk_zorluk := 1


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	if key == "difficulty":
		en_dusuk_zorluk = mini(en_dusuk_zorluk, int(value))
	if key == "toggle_hold" and not bool(value):
		toggle_birak()
	apply_settings(key == "quality")      # HIZ: ses, fare, yazı ayarı bütün sahnenin güneş ve ortamlarını yeniden kurmaz
	if _saving_disabled():
		return
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	_save_cfg(cfg, SETTINGS_PATH)


## Yeniden atanmış tuşlar: eylemin ilk klavye tuşu değiştirilir (ok tuşları, kol ve fare atamaları kalır).
func _apply_keys() -> void:
	for action in REBINDABLE:
		if not InputMap.has_action(action):
			continue
		var first: InputEventKey = null
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				first = ev
				break
		if not _default_keys.has(action):
			_default_keys[action] = first.physical_keycode if first else 0
		var want: int = int((settings["keys"] as Dictionary).get(action, _default_keys[action]))
		if first and first.physical_keycode != want and want != 0:
			first.physical_keycode = want
		elif first == null and want != 0:
			var e := InputEventKey.new()
			e.physical_keycode = want
			InputMap.action_add_event(action, e)


func key_name(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return OS.get_keycode_string((ev as InputEventKey).physical_keycode)
	return "—"


func rebind(action: String, keycode: int) -> void:
	var k: Dictionary = settings["keys"]
	k[action] = keycode
	set_setting("keys", k)
	pad_changed.emit(pad)      # ekranda duran istem yeni tuş adıyla yazılsın


func reset_keys() -> void:
	set_setting("keys", {})
	pad_changed.emit(pad)


## Grafik kalitesi: gölgeler ve 3B çözünürlük hemen, kalabalık bir sonraki sahnede.
func _apply_quality() -> void:
	var q := int(settings["quality"])
	if OS.get_environment("KONTUR") == "1":      # Props.KONTUR_ESKI (deneme): eski kontur çizgisi; olağan oyunda hep kapalı
		var props: GDScript = load("res://scripts/level/props.gd")
		if props.outlines != (q >= 1):
			props.outlines = q >= 1
			props._materials.clear()
			var sus: GDScript = load("res://scripts/level/dressing.gd")
			sus._mat = null
			sus._duvar = null
	var root := get_tree().root
	root.scaling_3d_scale = [0.7, 0.85, 1.0, 1.0][clampi(q, 0, 3)]
	# Fragman kaydı (ekran kartsız, yazılımla çizim): 4x MSAA kare başına en pahalı adım; FXAA ile değiştirilir,
	# kenarlar kurguda küçültmeyle yumuşar (tools/trailer/shorts.sh)
	if OS.get_environment("CAPTURE_AA") == "fxaa":
		root.msaa_3d = Viewport.MSAA_DISABLED
		root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	for n in root.find_children("*", "DirectionalLight3D", true, false):
		_light_quality(n as DirectionalLight3D)
	for n in root.find_children("*", "WorldEnvironment", true, false):
		_env_quality(n as WorldEnvironment)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)
	preload("res://scripts/level/isik.gd").kur(self)      # G36: doğru toplanan ışık (GDERI_ISIK0=1: eski görünüş)


func _on_node_added(n: Node) -> void:
	if n is DirectionalLight3D:
		_light_quality.call_deferred(n)
	elif n is WorldEnvironment:
		_env_quality.call_deferred(n)


## Ortak görünüm (Look): ton eşleme, ortam kapanması, pus, renk düzeltmesi
## Ertelenmiş çağrıda düğüm o arada silinmiş olabilir: parametre türsüz (türlüyken "Cannot convert argument" hatası basıyordu)
func _env_quality(w) -> void:
	if is_instance_valid(w) and w is WorldEnvironment:
		load("res://scripts/level/look.gd").apply_env(w, int(settings["quality"]))


func _light_quality(l) -> void:
	if not is_instance_valid(l) or not (l is DirectionalLight3D):
		return
	var q := int(settings["quality"])
	if not l.has_meta("q_shadow"):
		l.set_meta("q_shadow", l.shadow_enabled)
		l.set_meta("q_dist", l.directional_shadow_max_distance)
	l.shadow_enabled = bool(l.get_meta("q_shadow")) and q >= 1
	# Orta 45 m, yüksek 70 m, çok yüksek sahnenin kendi mesafesi (çoğunda 100 m)
	var cap: float = [45.0, 45.0, 70.0, 1000.0][clampi(q, 0, 3)]
	l.directional_shadow_max_distance = minf(float(l.get_meta("q_dist")), cap)
	load("res://scripts/level/look.gd").apply_sun(l, q)


## Kalabalık çarpanı (yürüyen halk sayısı): düşük %30, orta %70, yüksek ve çok yüksek %100.
func crowd() -> float:
	return [0.3, 0.7, 1.0, 1.0][clampi(int(settings["quality"]), 0, 3)]


## Konuşma hızı katı (ayar 0,8-1,8). Seslendirme oynatıcıları pitch_scale'i buna kurar; süre hesapları voice_len'le.
func voice_speed() -> float:
	return clampf(float(settings.get("voice_speed", 1.0)), 0.8, 1.8)


## Seslendirme dosyasının oyunda süreceği süre (konuşma hızına bölünmüş).
func voice_len(vs: AudioStream) -> float:
	return vs.get_length() / voice_speed() if vs else 0.0


## Oyunun sürümü (res://VERSION, ör. "0.99.112"); dosya yoksa "" (menülerdeki sürüm etiketi gösterilmez).
static func version_text() -> String:
	if not FileAccess.file_exists("res://VERSION"):
		return ""
	return FileAccess.get_file_as_string("res://VERSION").strip_edges()


func apply_settings(kalite := true) -> void:
	# Oyun testi açıkken pencere kapatma beklenir (çıkış kartı); kapalıyken motor her zamanki gibi hemen kapatır
	if is_inside_tree():
		get_tree().auto_accept_quit = not playtest_on() and not sema_bekliyor
	var vbus := AudioServer.get_bus_index("Voice")
	for i in AudioServer.get_bus_effect_count(vbus):
		var e := AudioServer.get_bus_effect(vbus, i)
		if e is AudioEffectPitchShift:
			(e as AudioEffectPitchShift).pitch_scale = 1.0 / voice_speed()
			AudioServer.set_bus_effect_enabled(vbus, i, absf(voice_speed() - 1.0) > 0.001)
	# Ana ses (Master) kaydırıcısı: öbür kanalların hepsini birlikte kısar
	for pair in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"], ["Voice", "voice"]]:
		var idx := AudioServer.get_bus_index(pair[0])
		var v: float = settings[pair[1]]
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(idx, v <= 0.001)
	if DisplayServer.get_name() != "headless":
		var fs: bool = settings["fullscreen"]
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and (fs or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(want)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(settings["vsync"]) else DisplayServer.VSYNC_DISABLED)
	if is_inside_tree():
		if kalite:
			_apply_quality()
		get_tree().root.content_scale_factor = clampf(float(settings.get("ui_scale", 1.0)), 0.7, 1.25)
	_apply_keys()
	FpsOverlay.show_overlay(self, bool(settings["fps"]))
	settings_changed.emit()


func set_outcome(chapter: int, outcome_id: String) -> void:
	if not _pt_seg.is_empty():
		_pt_seg["outcome"] = outcome_id
	chapter_outcomes[chapter] = outcome_id
	son_sonuc = {"yol": get_tree().current_scene.scene_file_path if get_tree().current_scene else "", "id": outcome_id}
	sonuc_yazildi.emit()
	seen_outcomes[outcome_id] = true
	_save_meta()


# ---------------------------------------------------------------- oyun testi

## Oyun testi kiti (ayar "playtest", varsayılan kapalı; otomatik testte ve çekimde hiç çalışmaz). Eğlenceyi ölçmek
## için: Claude ve test botları oyunun çalıştığını ölçer, eğlenceli olup olmadığını yalnız oyuncu söyler. Her bölüm
## için süre, ölüm/tekrar sayaçları (stats ve combat farkı), atlanan replik, duraklatma, bölüm yarıda bırakıldıysa son
## hedef ve konum, bitince 1-5 puan ve iki serbest cevap user://playtest/oturum_<tarih>.json'a yazılır. Ağ çağrısı
## yoktur. Oyuncu dosya aramaz: çıkarken (menü ya da pencere kapatma) gönderilmemiş cevap varsa kart çıkar, "Kopyala"
## hepsini panoya alır, oyuncu WhatsApp/Discord/e-postaya yapıştırır (quit_game, playtest_clip_text). Klasör düğmesi
## de durur. Toplama: tools/playtest_report.py (dosya ya da yapıştırılmış metin; aynı oturum iki kez gelirse bir sayılır).
var playtest_dir := "user://playtest"   # testler kendi klasörünü verir (gerçek veriye dokunmaz)
var _pt_path := ""
var _pt_data := {}
var _pt_seg := {}
var _pt_scene := 0              # sahne örneğinin kimliği (aynı bölüm yeniden açılınca da yeni kayıt)
var _pt_survey_busy := false
var _pt_send_open := false      # çıkış kartı açık (ikinci kapatma isteği beklemeden çıkar)
const PT_CLIP_TAG := "GTBD-PT "  # panodaki her oturum satırının başı (rapor aracı bunu arar)


func playtest_on() -> bool:
	return bool(settings.get("playtest", false)) and not autotest and shots_dir == ""


## Hud ve oyuncu sayar: "skips" (ses bitmeden geçilen replik), "pauses"
func playtest_event(kind: String) -> void:
	if not _pt_seg.is_empty():
		_pt_seg[kind] = int(_pt_seg.get(kind, 0)) + 1


func _pt_is_chapter(path: String) -> bool:
	var f := path.get_file()
	return f.begins_with("chapter") or f.begins_with("interlude")


func _pt_track(sc: Node) -> void:
	var path := sc.scene_file_path if sc else ""
	var sid := sc.get_instance_id() if sc else 0
	if sid == _pt_scene:
		return
	if not _pt_seg.is_empty():
		_pt_close("left")
	_pt_scene = sid
	if not playtest_on() or not _pt_is_chapter(path):
		return
	_pt_seg = {"scene": path.get_file().get_basename(), "chapter": current_chapter, "t0": play_time,
		"stats0": stats.duplicate(true), "combat0": combat.duplicate(true), "started": Time.get_datetime_string_from_system()}


func _pt_close(how: String) -> void:
	if _pt_seg.is_empty():
		return
	var seg := _pt_final(_pt_seg, how)
	_pt_seg = {}
	_pt_session()
	(_pt_data["chapters"] as Array).append(seg)
	# Çıkış kartında süren hâliyle kopyalanmış ve hemen çıkılmışsa yeniden sorulmaz (bitirip ankete girdiyse yeni bilgi)
	if seg.has("copied") and how == "quit" and int(_pt_data.get("copied_n", 0)) == (_pt_data["chapters"] as Array).size() - 1:
		_pt_data["copied_n"] = (_pt_data["chapters"] as Array).size()
	seg.erase("copied")
	_pt_write()


## Süren bölüm kaydının kapanmış hâli (kaydı değiştirmez: çıkış kartı süren bölümü de kopyalar).
func _pt_final(src: Dictionary, how: String) -> Dictionary:
	var seg := src.duplicate(true)
	seg["end"] = how
	seg["seconds"] = snappedf(play_time - float(seg.get("t0", play_time)), 0.1)
	# Sayaç farkları: bu bölümde artanlar (ölüm, düşme, tekrar, parry...)
	var d := {}
	for pair in [[stats, seg.get("stats0", {})], [combat, seg.get("combat0", {})]]:
		var now: Dictionary = pair[0]
		var before: Dictionary = pair[1]
		for k in now:
			if (now[k] is int or now[k] is float) and float(now[k]) > float(before.get(k, 0)):
				d[k] = now[k] - before.get(k, 0)
	seg["counters"] = d
	for k in ["t0", "stats0", "combat0"]:
		seg.erase(k)
	if how != "done":
		var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
		var o = hud.get("_objective") if hud else null
		seg["last_objective"] = (o as Label).text if o is Label else ""
		var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
		seg["last_pos"] = str(pl.global_position.snapped(Vector3.ONE * 0.1)) if pl else ""
	seg.erase("copied_at")
	if src.has("copied_at"):
		seg["copied"] = true
	return seg


func _pt_session() -> void:
	if not _pt_data.is_empty():
		return
	var ver := FileAccess.get_file_as_string("res://VERSION").strip_edges()
	# id: aynı oturum panodan iki kez gelirse rapor aracı birini sayar
	_pt_data = {"id": "%08x%08x" % [randi(), randi()], "version": ver, "locale": TranslationServer.get_locale(),
		"started": Time.get_datetime_string_from_system(), "chapters": []}
	_pt_path = playtest_dir.path_join("oturum_%s.json" % Time.get_datetime_string_from_system().replace(":", "-"))


func _pt_write() -> void:
	_pt_store(_pt_path, _pt_data)


func _pt_store(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(playtest_dir)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp, path)


## Önceki açılışlardan kalan, panoya hiç kopyalanmamış oturum dosyaları (bu oturumun dosyası hariç).
func _pt_unsent_files() -> Array:
	var out: Array = []
	var dir := DirAccess.open(playtest_dir)
	if dir == null:
		return out
	for fn in dir.get_files():
		if not fn.ends_with(".json"):
			continue
		var path := playtest_dir.path_join(fn)
		if path == _pt_path:
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary and not d.get("copied", false) and not (d.get("chapters", []) as Array).is_empty():
			out.append(path)
	return out


## Çıkışta sorulacak, gönderilmemiş cevap var mı: önceki dosyalar, bu oturumun kopyalanmamış bölümleri ya da 20 sn'den
## uzun süren bölüm (kopyalandıktan sonra bir dakika daha oynandıysa yine sayılır).
func playtest_pending() -> bool:
	if not playtest_on():
		return false
	if not _pt_seg.is_empty():
		var t := play_time - float(_pt_seg.get("t0", play_time))
		if t > 20.0 and (not _pt_seg.has("copied_at") or play_time - float(_pt_seg["copied_at"]) > 60.0):
			return true
	if not _pt_data.is_empty() and (_pt_data["chapters"] as Array).size() > int(_pt_data.get("copied_n", 0)):
		return true
	return not _pt_unsent_files().is_empty()


## Gönderilmemiş bütün oturumları panoya koyar (oyuncu yapıştırıp gönderir); kopyalananlar işaretlenir. Döner:
## [metin, bölüm sayısı]. Biçim: başlık satırı + her oturum için "GTBD-PT {json}" (tek satır; WhatsApp'ta bozulmaz,
## Discord uzun metni dosyaya çevirir). Oyuncu ne gönderdiğini görür: şifreli değil.
func playtest_clip_text() -> Array:
	var lines: Array[String] = [tr("UI_PT_CLIP_HEAD")]
	var n := 0
	for path: String in _pt_unsent_files():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var send := d.duplicate(true)
		send.erase("copied")
		if not send.has("id"):
			send["id"] = "%s/%s" % [send.get("started", ""), path.get_file()]
		lines.append(PT_CLIP_TAG + JSON.stringify(send))
		n += (send["chapters"] as Array).size()
		d["copied"] = true
		_pt_store(path, d)
	if not _pt_seg.is_empty():
		_pt_session()
	if not _pt_data.is_empty():
		var cur: Dictionary = _pt_data.duplicate(true)
		cur.erase("copied_n")
		if not _pt_seg.is_empty():
			_pt_seg["copied_at"] = play_time
			var live := _pt_final(_pt_seg, "quit")
			live.erase("copied")
			(cur["chapters"] as Array).append(live)
		lines.append(PT_CLIP_TAG + JSON.stringify(cur))
		n += (cur["chapters"] as Array).size()
		_pt_data["copied_n"] = (_pt_data["chapters"] as Array).size()
		_pt_write()
	var text := "\n".join(lines) + "\n"
	DisplayServer.clipboard_set(text)
	return [text, n]


## Oyundan çıkış (menüdeki "Çık" ve pencereyi kapatma). Oyun testi açıksa ve gönderilmemiş cevap varsa önce "Kopyala /
## Çık / Geri" kartı. true: çıkılıyor; false: oyuncu "Geri" dedi (menü yeniden açılır).
func quit_game() -> bool:
	if Hazirlik.hazir():          # arkada derlenirken yol yoktur, betiği beklemek çıkışı dondururdu
		yol_gd().kazanc_yaz()     # yolda çıkılıyorsa sıradaki bölümün başı son eşyalarla yazılır
	if playtest_pending() and not _pt_send_open:
		_pt_send_open = true
		var was_paused := get_tree().paused
		var prev_mouse := Input.mouse_mode
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var layer := CanvasLayer.new()
		layer.layer = 120
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child(layer)
		var card := PlaytestSend.new()
		layer.add_child(card)
		var res: String = await card.done
		layer.queue_free()
		_pt_send_open = false
		get_tree().paused = was_paused
		Input.mouse_mode = prev_mouse
		if res != "quit":
			return false
	_pt_close("quit")
	_pencere_indir()
	get_tree().quit()
	return true


## Kapanışta motor sahneyi ve arkada derlenen betikleri bırakana dek birkaç saniye donmuş pencere kalıyordu: önce pencere iner
func _pencere_indir() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)


func _pt_survey_then(path: String, jump: bool) -> void:
	_pt_survey_busy = true
	var hud := get_tree().get_first_node_in_group("hud")
	var ans := {}
	if hud and hud.has_method("playtest_survey"):
		ans = await hud.playtest_survey()
	if not _pt_seg.is_empty():
		_pt_seg["survey"] = ans
	_pt_survey_busy = false
	change_scene(path, jump)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if sema_bekliyor and cikista_kaydet in ["", "dur"]:
			cikista_kaydet = "cik"      # şema bir sonraki karede görür; ikinci kapatma beklemeden çıkar
		elif get_tree().auto_accept_quit:
			if Hazirlik.hazir():
				yol_gd().kazanc_yaz()
			_pt_close("quit")           # motor kendisi kapatır
			_pencere_indir()
		elif _pt_send_open:
			_pt_close("quit")           # kart açıkken ikinci kapatma: beklemeden çık
			_pencere_indir()
			get_tree().quit()
		else:
			# Bildirim kökten yayılırken köke çocuk eklenemez: gönderim kartı yayılma bitince açılır (eskiden kart
			# ağaca giremiyor, oyun duraklı kalıyor, pencere ancak ikinci kapatmada kapanıyordu)
			quit_game.call_deferred()


func playtest_folder() -> void:
	DirAccess.make_dir_recursive_absolute(playtest_dir)
	OS.shell_open(ProjectSettings.globalize_path(playtest_dir))


## Tarih Defteri sayfası bulundu; yeniyse true.
func find_lore(id: String) -> bool:
	if lore.has(id):
		return false
	lore[id] = true
	_save_meta()
	return true


## Tarihî yapı keşfedildi (CityLife): ilk kezse true; oyunlar arasında kalır
func discover(key: String) -> bool:
	if discovered.has(key):
		return false
	discovered[key] = true
	_save_meta()
	return true


func has_seen(outcome_id: String) -> bool:
	return seen_outcomes.has(outcome_id)


func toggle_locale() -> void:
	locale = "en" if locale == "tr" else "tr"
	stats["lang_switch"] = int(stats.get("lang_switch", 0)) + 1
	TranslationServer.set_locale(locale)
	_save_meta()


func _load_meta() -> void:
	if _saving_disabled():
		return
	var cfg := _load_cfg(META_PATH)
	if cfg != null:
		seen_outcomes = cfg.get_value("meta", "seen", {})
		locale = cfg.get_value("meta", "locale", "tr")
		last_final = cfg.get_value("meta", "last_final", "")
		quests_ever = cfg.get_value("meta", "quests", {})
		achievements = cfg.get_value("meta", "achievements", {})
		stats = cfg.get_value("meta", "stats", {})
		finals_seen = cfg.get_value("meta", "finals", {})
		lore = cfg.get_value("meta", "lore", {})
		discovered = cfg.get_value("meta", "discovered", {})


func _save_meta() -> void:
	if _saving_disabled():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "seen", seen_outcomes)
	cfg.set_value("meta", "locale", locale)
	cfg.set_value("meta", "last_final", last_final)
	cfg.set_value("meta", "quests", quests_ever)
	cfg.set_value("meta", "achievements", achievements)
	cfg.set_value("meta", "stats", stats)
	cfg.set_value("meta", "finals", finals_seen)
	cfg.set_value("meta", "lore", lore)
	cfg.set_value("meta", "discovered", discovered)
	_save_cfg(cfg, META_PATH)


## Ayar ve meta dosyaları da kayıtlar gibi yazılır: önce .tmp, sonra yerine; eskisi .bak kalır. Yazım ortasında
## oyun kapanırsa başarımlar, finaller ve ayarlar sıfırlanmasın: _load_cfg bozuk ya da boş dosyada yedeğe döner.
func _save_cfg(cfg: ConfigFile, path: String) -> void:
	var tmp := path + ".tmp"
	if cfg.save(tmp) != OK:
		return
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(tmp, path) != OK and FileAccess.file_exists(path + ".bak"):
		DirAccess.rename_absolute(path + ".bak", path)


func _load_cfg(path: String) -> ConfigFile:
	for p in [path, path + ".bak"]:
		var cfg := ConfigFile.new()
		if FileAccess.file_exists(p) and cfg.load(p) == OK and not cfg.get_sections().is_empty():
			return cfg
	return null


func _setup_inputs() -> void:
	# Klavye/fare ve kol (Xbox düzeni; PlayStation'da aynı yerlerdeki düğmeler):
	# sol çubuk yürü · sağ çubuk bak · A zıpla/ilerlet · X etkileşim · Y çanta · B kırmızı düğme (basılı tut)
	# LB/RB eşya değiştir · RT eşyayı kullan/tekme · LT dal · L3 koş · R3 kendine bak · Select fes · Start duraklat
	# D-pad ← ↑ → ↓ seçim 1-4 · LB/RB seçim 5-6 (mangala)
	_bind("move_forward", [KEY_W, KEY_UP], [], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_bind("move_back", [KEY_S, KEY_DOWN], [], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_bind("move_left", [KEY_A, KEY_LEFT], [], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_bind("move_right", [KEY_D, KEY_RIGHT], [], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_bind("look_left", [], [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_bind("look_right", [], [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_bind("look_up", [], [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_bind("look_down", [], [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_bind("jump", [KEY_SPACE], [], [JOY_BUTTON_A])
	_bind("sprint", [KEY_SHIFT], [], [JOY_BUTTON_LEFT_STICK])
	_bind("interact", [KEY_E], [], [JOY_BUTTON_X])
	_bind("advance", [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_A, JOY_BUTTON_X])
	_bind("fez", [KEY_H], [], [JOY_BUTTON_BACK])
	_bind("bag", [KEY_TAB], [], [JOY_BUTTON_Y])
	_bind("red_button", [KEY_R], [], [JOY_BUTTON_B])
	_bind("dive", [KEY_CTRL, KEY_C], [], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_bind("kick", [KEY_F], [MOUSE_BUTTON_LEFT], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_bind("continue", [KEY_ENTER, KEY_KP_ENTER], [], [JOY_BUTTON_A, JOY_BUTTON_START])
	_bind("pause", [KEY_ESCAPE], [], [JOY_BUTTON_START])
	_bind("language", [KEY_L])
	_bind("outfit", [KEY_V], [], [JOY_BUTTON_RIGHT_STICK])
	# Nihat: uç (F) · görünmez ol (Q); kolda LB / RB (Nihat eşya taşımaz)
	_bind("fly", [KEY_F], [], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("cloak", [KEY_Q], [], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("photo_mode", [KEY_F2])
	_bind("bug_report", [KEY_F8])
	# Harita (v0.90): M; kolda D-pad aşağı (seçenek yokken; seçeneklerde 4. seçenek)
	_bind("map", [KEY_M], [], [JOY_BUTTON_DPAD_DOWN])
	_bind("use_item", [KEY_G], [MOUSE_BUTTON_RIGHT], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_bind("item_next", [], [MOUSE_BUTTON_WHEEL_DOWN], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("hands_free", [KEY_X, KEY_0], [], [JOY_BUTTON_PADDLE1])
	_bind("item_prev", [], [MOUSE_BUTTON_WHEEL_UP], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("quit", [KEY_Q], [], [JOY_BUTTON_BACK])
	_bind("fps_toggle", [KEY_F3])
	_bind("sword_attack", [], [MOUSE_BUTTON_LEFT], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_bind("sword_block", [], [MOUSE_BUTTON_RIGHT], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_bind("sword_kick", [KEY_F], [], [JOY_BUTTON_B])
	_bind("sword_finish", [KEY_E], [], [JOY_BUTTON_Y])
	# Tüfek: sağ tık nişan, sol tık ateş, R doldur
	_bind("gun_aim", [], [MOUSE_BUTTON_RIGHT], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_bind("gun_fire", [], [MOUSE_BUTTON_LEFT], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_bind("gun_reload", [KEY_R], [], [JOY_BUTTON_Y])
	var pad_choice := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN,
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
	for i in range(1, 10):
		_bind("choice_%d" % i, [KEY_0 + i, KEY_KP_0 + i], [], [pad_choice[i - 1]] if i <= 6 else [])
	# Godot 4.4'ün hazır arayüz eylemlerinde kol düğmesi yok: menülerde odak geziyor ama A hiçbir düğmeye basmıyordu
	for u: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var jb := InputEventJoypadButton.new()
		jb.button_index = u[1]
		if not InputMap.action_has_event(u[0], jb):
			InputMap.action_add_event(u[0], jb)


func _bind(action: String, keys: Array, mouse_buttons: Array = [], joy_buttons: Array = [], joy_axes: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.35)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in mouse_buttons:
		var mb := InputEventMouseButton.new()
		mb.button_index = b
		InputMap.action_add_event(action, mb)
	for j in joy_buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = j
		InputMap.action_add_event(action, jb)
	for ax in joy_axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = ax[0]
		jm.axis_value = ax[1]
		InputMap.action_add_event(action, jm)


## Olay bu eylemin YENİ basışı mı. Kolun tetikleri eksendir: Godot, ölü bölgenin üstündeki her titremede yeniden
## "basıldı" der; RT bırakılırken ikinci vuruş çıkıyor, LT oynadıkça karşılama penceresi yenileniyordu.
var _basis_kare := {}
func yeni_basis(event: InputEvent, eylem: String) -> bool:
	if not event.is_action_pressed(eylem):
		return false
	if not (event is InputEventJoypadMotion):
		return true
	var kare := Engine.get_process_frames()
	if not Input.is_action_just_pressed(eylem) or _basis_kare.get(eylem, -1) == kare:
		return false
	_basis_kare[eylem] = kare
	return true


## Son kullanılan giriş aygıtı kol mu? (Ekrandaki tuş ipuçları buna göre değişir.)
var pad := false
signal pad_changed(on: bool)


func _input(event: InputEvent) -> void:
	_toggle_hold(event)
	if event.is_action_pressed("fps_toggle"):
		set_setting("fps", not bool(settings["fps"]))
	if event.is_action_pressed("bug_report"):
		bug_report()
	# Tam ekran kısayolu: F11 ya da Alt+Enter (Ayarlar → Görüntü → Tam ekran ile aynı ayar; kaydedilir)
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.physical_keycode == KEY_F11 or (ke.alt_pressed and ke.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]):
			set_setting("fullscreen", not bool(settings["fullscreen"]))
			get_viewport().set_input_as_handled()
			return
	var now := pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		now = true
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 4.0):
		now = false
	if now != pad:
		pad = now
		pad_changed.emit(pad)


# ---------------------------------------------------------------- hata bildirimi (F8)

var recent_lines: Array[String] = []     # son replik anahtarları (hata raporu için)


func note_line(key: String) -> void:
	recent_lines.append(key)
	if recent_lines.size() > 12:
		recent_lines.pop_front()


## Oyuncu bir tuhaflık görünce F8'e (ya da duraklatma menüsünde "Hata bildir"e) basar: ekran görüntüsü ve o anın
## durumu user://reports/<zaman>/ klasörüne yazılır, oyuncu klasörü bize yollar. Otomatik testler ekranı "güzel mi"
## diye göremiyor; insan gözünün bulduğunu kaybetmeden yeniden üretmek için.
func bug_report() -> void:
	await get_tree().process_frame
	await get_tree().process_frame      # menüden geldiyse menü kapanmış olsun
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var dir := "user://reports/" + stamp
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_jpg(dir + "/screen.jpg", 0.9)
	var sc := get_tree().current_scene
	var p: Node3D = sc.get("player") if sc else null
	var lines := PackedStringArray([
		"version: " + (FileAccess.get_file_as_string("res://VERSION").strip_edges() if FileAccess.file_exists("res://VERSION") else "?"),
		"time: " + Time.get_datetime_string_from_system(),
		"locale: " + TranslationServer.get_locale(),
		"scene: " + (sc.scene_file_path if sc else ""),
		"chapter: %d" % current_chapter,
		"player: " + (str(p.global_position.snapped(Vector3.ONE * 0.01)) if p and p.is_inside_tree() else "-"),
		"music: " + Audio.current_music(),
		"bag: " + ", ".join(bag),
		"recent lines: " + ", ".join(recent_lines),
		"flags: " + JSON.stringify(flags),
		"settings: " + JSON.stringify(settings),
	])
	var f := FileAccess.open(dir + "/report.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines) + "\n")
		f.close()
	# Oyunun kendi günlüğünün sonu (Godot dosya günlüğü açıksa)
	var logp := "user://logs/godot.log"
	if FileAccess.file_exists(logp):
		var t := FileAccess.get_file_as_string(logp).split("\n")
		var lf := FileAccess.open(dir + "/log_tail.txt", FileAccess.WRITE)
		if lf:
			lf.store_string("\n".join(t.slice(maxi(0, t.size() - 300))))
			lf.close()
	var path := ProjectSettings.globalize_path(dir)
	print("BUG_REPORT " + path)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("_toast"):
		hud._toast(tr("UI_BUG_SAVED") % path, Color("9fe0ff"), 7.0)


## Ekranda gösterilecek tuş adı: kol kullanılıyorsa kol düğmesi.
const PAD_GLYPH := {"1": "◀", "2": "▲", "3": "▶", "4": "▼", "5": "LB", "6": "RB", "E": "X", "UI_KEY_SPACE": "A",
	"Shift": "L3", "WASD": "L", "1–6": "◀▲▶▼ LB RB", "Tab": "Y", "H": "Select", "R": "B", "G": "RT", "V": "R3", "Esc": "Start", "CTRL": "LT"}


func key_hint(k: String) -> String:
	return PAD_GLYPH.get(k, k) if pad else k


## Kol kullanılırken ekrandaki ipucunda geçen klavye/fare tuş adlarını kol düğmesine çevirir (hedef, istem, QTE).
## _PAD sürümü yazılmış metinler önce gelir (tr_pad); bu, sürümü olmayan ~140 ipucu içindir. Sıra önemli: hareket
## tuşları (A/D, W, S) Boşluk → A çevirisinden önce; tek başına "A"/"D" çevrilmez (İngilizce "A fork!" gibi).
const _PAD_RULES := [
	["G ya da sağ tık|G or right click", "RT"],      # eşya kullanma: tek tek çevrilince "RT ya da LT" çıkıyordu
	["W/S/A/D|WASD", "L"], ["A ?/ ?D|A-D|A ya da D|A or D", "L◀▶"], ["W-S", "L▲▼"], ["W'yi", "çubuğu"], ["W", "L▲"],
	["S", "L▼"], ["Fare|Mouse", "R"],
	["Sol tık|sol tık|Left-click|left-click|Left click|left click", "RT"],
	["Sağ tık|sağ tık|Right-click|right-click|Right click|right click", "LT"],
	["Space|SPACE|Boşluk|BOŞLUK|Enter(?! the)", "A"], ["Shift", "L3"], ["Ctrl|CTRL|C", "LT"], ["E'yi", "X'i"], ["E", "X"], ["F", "B"],
	["G", "RT"],
	["Tab", "Y"], ["Esc", "Start"],
]
var _pad_res: Array = []
## Yazıda etkileşim tuşunu anlatan E. Dokunulmayanlar: kılıç talimindeki bitirici (sword_finish, tuşu sabit: "sendeleyince E",
## "D + E"), sözü geçen sabit tuşlar ("E / Boşluk / Tık") ve foto/kum kamerasının Q/E'si.
const _E_KALIP := "(?<![^\\s(\\[·:,/])(?<!Q/)(?<!D \\+ )(?<!sendeleyince )(?<!yerdeyken )(?<!then )(?!E / (?:Boşluk|Space))E(?=$|[\\s)\\]·:,!/'’.])"
## Atanabilir tuşların yazıdaki yeri: [eylem, varsayılan ad, kalıp]. Kalıplar dar tutulur, aynı harf sabit bir tuşu da
## anlatabiliyor: akış şemasındaki "[R] Yeniden oyna", kılıcın F'si, "E / Boşluk / Tık" ve dalışın C'si değişmez.
const _TUS_KALIP := [
	["interact", "E", _E_KALIP],
	["move_right", "D", r"(?:(?<=[\s(·:,/+]A[/-])|(?<=^A[/-])|(?<=[\s(]A / )|(?<=^A / )|(?<=[\s(]A ya da )|(?<=[\s(]A or ))D(?=$|[\s)·:,!.])"],
	["move_left", "A", r"(?<![^\s(\[·:,/+])A(?=(?: ?[/-] ?| ya da | or )[D\x{E001}](?:$|[\s)·:,!.]))"],
	["move_forward", "W", r"(?<![^\s(\[·:,/])W(?=\)|-S| ile | basılı|'yi|: )|(?:(?<=hold )|(?<=with )|(?<=release )|(?<=go of ))W(?=$|[\s)·,.:])"],
	["move_back", "S", r"(?<=\x{E003}-)S(?=:)|(?<![^\s(\[·:,/])S(?= ile in|: in|: climb| to climb)"],
	["jump", "Space", r"(?<![^\s(\[·:,/])(?<! / )(?:Boşluk|BOŞLUK|Space|SPACE)(?! / )(?=$|[\s)\]·:,!.])"],
	["sprint", "Shift", r"(?<![^\s(\[·:,/])Shift(?=$|[\s)\]·:,!.])"],
	["dive", "Ctrl", r"(?<![^\s(\[·:,/])(?:Ctrl|CTRL)(?=$|[\s)\]·:,!.])"],
	["bag", "Tab", r"(?<![^\s(\[·:,/])Tab(?=$|[\s)\]·:,!.])"],
	["red_button", "R", r"(?<=\[)R(?=\] (?:basılı|hold))|(?<!\S)R(?= \((?:basılı|3 sn|hold))"],
	["fez", "H", r"(?<=\[)H(?=\])|(?<!\S)H(?=: fe[sz])"],
	["kick", "F", r"(?<=\[)F(?=\])|(?<=· )F(?=:? (?:geri|reject))|(?<!\S)F(?= / (?:SOL TIK|LEFT CLICK))"],
	["outfit", "V", r"(?<!\S)V(?=: (?:kendine|look))"],
	["map", "M", r"(?<!\S)M(?=: (?:harita|map|kapat|close))"],
	["use_item", "G", r"(?<=/)G(?=: | ile at)|(?<=\()G(?= ya da sağ tık| or right click)"],
	["gun_reload", "R", r"(?:(?<=Doldur: )|(?<=Reload: )|(?<=ortadayken )|(?<=press ))R(?=$|\s)"],
	["fly", "F", r"^F(?= · (?:Uç|Fly))"],
	["cloak", "Q", r"^Q(?= · (?:Zaman|Time))"],
]
var _tus_res: Array = []
var _c_ctrl: RegEx


## Klavyede tuşu değiştirilen eylemler yazıda yeni adıyla görünür. İki tuş yer değiştirdiyse (E ↔ R) biri ötekini
## ezmesin diye önce yer tutucu konur, adlar sonra yazılır.
## Çömelme tuşunun iki bağı var (Ctrl, C), yazılar karışıktı: ekranda hep tek ad (Ctrl), atanınca onun adı.
func _atanmis_tuslar(t: String) -> String:
	if t.contains("C"):
		if _c_ctrl == null:
			_c_ctrl = RegEx.create_from_string(r"(?<=\()C(?=\))|(?<![^\s(])C(?= basılı| bırak| to let go)|(?<=[Hh]old )C(?=$|[\s):,.])")
		t = _c_ctrl.sub(t, "Ctrl", true)
	if (settings["keys"] as Dictionary).is_empty():
		return t
	if _tus_res.is_empty():
		for r: Array in _TUS_KALIP:
			_tus_res.append(RegEx.create_from_string(r[2]))
	var tek := true      # WASD'nin dört harfi (tablodaki 3, 2, 4, 1); uzun adlar arasına çizgi girer: "Up/Left/Down/Right"
	for i in [3, 2, 4, 1]:
		tek = tek and key_name(_TUS_KALIP[i][0]).length() == 1
	t = t.replace("WASD", ("" if tek else "/").join(["\uE003", "\uE002", "\uE004", "\uE001"]))
	t = t.replace("W/S/A/D", "\uE003/\uE004/\uE002/\uE001")
	for i in _TUS_KALIP.size():
		if key_name(_TUS_KALIP[i][0]) != _TUS_KALIP[i][1]:
			t = (_tus_res[i] as RegEx).sub(t, String.chr(0xE000 + i), true)
	for i in _TUS_KALIP.size():
		t = t.replace(String.chr(0xE000 + i), key_name(_TUS_KALIP[i][0]))
	return t


## Kontrol satırı (alttaki kart, duraklatma menüsü): kolda _PAD sürümü, klavyede atanmış tuş adlarıyla.
func tus_satiri(key: String) -> String:
	var t := tr_pad(key)
	return t if pad else _atanmis_tuslar(t)


func pad_text(t: String) -> String:
	if t == "":
		return t
	if not pad:
		return _atanmis_tuslar(t)      # "[E]", "(E)", "E basılı", "yeşildeyken Boşluk", "[R] basılı tut"…
	t = t.replace("[F]", "[RT]")      # köşeli [F] ışığı yakan tekme tuşu: kolda RT (düz F kılıç tekmesi: B)
	if _pad_res.is_empty():
		for r: Array in _PAD_RULES:
			var re := RegEx.new()
			re.compile("(^|[\\s(\\[·:,/])(" + r[0] + ")(?=$|[\\s)\\]·:,!/'’.+\\-])")
			_pad_res.append([re, r[1]])
	for pr: Array in _pad_res:
		t = (pr[0] as RegEx).sub(t, "$1" + pr[1], true)
	return t


## İstem satırı (Hud.set_prompt)
func istem_text(t: String) -> String:
	return pad_text(t)


## Tuş adı geçen metin: kol kullanılıyorsa ANAHTAR_PAD sürümü (varsa), yoksa klavye metni.
func tr_pad(key: String) -> String:
	if pad:
		var k := key + "_PAD"
		var t := tr(k)
		if t != k:
			return t
	return tr(key)


func mark_quest_ever(id: String) -> void:
	if not quests_ever.has(id):
		quests_ever[id] = true
		_save_meta()


## Kalıcı sayaç (başarımlar için). max_mode: değeri artırmak yerine en yükseği tutar (rekor).
func combat_add(key: String, n := 1) -> void:
	combat[key] = int(combat.get(key, 0)) + n


func bump_stat(key: String, n := 1, max_mode := false) -> void:
	var v := int(stats.get(key, 0))
	if max_mode and v >= n and stats.has(key):
		return      # HIZ: rekor değişmedi: aynı dosya diske yeniden yazılmaz
	stats[key] = maxi(v, n) if max_mode else v + n
	_save_meta()


func unlock_achievement(id: String) -> bool:
	if achievements.has(id):
		return false
	achievements[id] = true
	_save_meta()
	SteamBridge.unlock(id)
	return true


func set_last_final(id: String) -> void:
	last_final = id
	review_goal = {}
	if id != "":
		finals_seen[id] = true
	_save_meta()
