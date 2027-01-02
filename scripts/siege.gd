class_name Siege
extends RefCounted
## Perde IV · Hasar Tespit (docs/SIEGE.md): kuşatma bölümlerinin ortak parçaları.
## Tolga, Büro'nun geçici tanığı olarak kuşatmanın olaylarını sırayla "tespit eder": her bölümün bir
## tespit karesi (telefonla doğru anda doğru şeyin fotoğrafı) ve sonunda Hasar Tespit Dosyası'na bir sayfası vardır.

const DosyaVar := preload("res://scripts/veri/dosya_var.gd")
const FIRST := 17
const LAST := 27
## Kuşatmanın oynanış (tarih) sırası. İç kimlikler sahne adlarıdır, tarih sırası değil: sonradan eklenenler
## 28 (11 Nisan, Şahi'nin ilk atışı), 29 (20 Nisan deniz savaşı), 30 (12 Mayıs Blakherna), 31 (30 Mayıs–1 Haziran),
## 36 (9 Nisan, Bizans'ın huruçu: surun dışına baskın; yalnız Bizans tarafı, chapter36b), talim bölümleri 41 (17 Nisan,
## Osmanlı ordugâhında azaplarla; chapter41o) ve 42 (7 Nisan, surların içinde Giustiniani'yle; chapter42b); 43 (25 Mayıs,
## Sultan'ın otağında Büro'nun dronu; yalnız Osmanlı tarafı, chapter43o); 44 (26 Mayıs, Ayasofya'nın batısında bir kuyudan
## unutulmuş Bazilika Sarnıcı'na; yalnız Bizans tarafı, chapter44b; docs/BOLUM_YEREBATAN.md).
## Bir tarafta sahnesi olmayan bölüm o taraf için atlanır (28o ve 31o yalnız Osmanlı tarafındadır).
const ORDER := [33, 34, 35, 42, 36, 28, 41, 37, 29, 17, 18, 19, 20, 30, 21, 22, 23, 24, 43, 44, 25, 32, 26, 38, 39, 31, 27]
## Kuşatmadan önceki son bölümün ekrandaki numarası (Perde III'ün sonu: BÖLÜM 12)
const NUMBER_BASE := 12
## Kuşatmadan sonra ana hikâyenin bölümleri (ekran numaraları kuşatmanın uzunluğuna göre kayar)
const AFTER := [13, 14, 15]


const PROLOGUE := "res://scenes/chapter17.tscn"
## Büro önsözünün (Bölüm 17 sahnesinin zamanın dışındaki kısmı) kayıt numarası. 28 Nisan sayfasıyla (17, 17o) aynı
## sahnededir ama ayrı kaydedilir: kuşatma iki tarafta da 17'den önce başlar (Bizans 36b → 29 → 17, Osmanlı 33o … 29o
## → 17o); sayfaya varınca önsözün başı geri yüklenmemeli. v0.99.6'ya dek yükleniyordu: Bizans tarafında önsöz
## döngüye giriyor, Osmanlı tarafında aradaki sayfaların sonuçları ve bayrakları siliniyordu (tests/siege_snap.gd).
const BUREAU := 40

## Dallanma v3 §3, kaza rotaları: büyük hata tanığı öbür tarafa düşürür. Kaynak sonuç → karşı tarafta oynanan sayfa
## (kendi tarafının o sayfasının yerine). 17.3: ikinci kez suya düşen Tolga'yı Osmanlı kayıkçıları çeker, Fıçı
## Köprü'de (18, Osmanlı tarafı) esir işçi olur. 30O.2: Blakherna'da surdan atılan kâtibi Rum devriyesi yakalar,
## Lağım'da (21, Bizans tarafı) Grant'in tercümanı olur. Sapma bir kez olur; sapma sayfasının sonunda Büro geri
## alır, kendi tarafının sırasına sapmanın ardından döner (19, 22o). Sapma sayfasında siege_side karşı taraftır;
## numara, dosya sayfası ve sayfa sayısı ev tarafınındır (home_side).
const DETOUR := {"17.3": 18, "30O.2": 21}


## Tanığın tarafı: "B" (Bizans kayıtları) ya da "O" (Osmanlı kayıtları). Büro'da seçilir.
static func side() -> String:
	return String(GameState.flags.get("siege_side", "B"))


## Tanığın kendi tarafı: kaza rotasında (sapma sayfası) karşı taraftayken de evinin tarafı; numara ve dosya bundan.
static func home_side() -> String:
	var dt: Dictionary = GameState.flags.get("siege_detour", {})
	return String(dt.get("from", side())) if not dt.is_empty() else side()


## Bu bölüm şu an esir olarak (kaza rotasıyla karşı tarafta) mı oynanıyor?
static func captive(ch: int) -> bool:
	var dt: Dictionary = GameState.flags.get("siege_detour", {})
	return not dt.is_empty() and int(dt.get("ch", 0)) == ch


## Bu sayfanın sonucu tanığı karşı tarafa düşürür mü: düşürürse orada oynanacak bölüm, yoksa 0 (sapma bir kez olur).
static func detour_target(ch: int) -> int:
	var o := outcome(ch)
	if not DETOUR.has(o) or GameState.flags.get("siege_detour_done", false):
		return 0
	return int(DETOUR[o])


## Osmanlı tarafında bölüm başında "Önceki bölümde…", akış şemasında "Sırada…" satırı (kind: "PREV" / "NEXT").
## Anahtar: UI_RECAP_<sahne kimliği>_<kind> (chapter26o → 26O, chapter25 → 25). Yoksa ya da Bizans tarafıysa "".
## Sapma sayfasında ve ondan dönülen sayfada özet yok (önceki sayfa bu tarafın sayfası değildi).
static func recap(scene: String, kind: String) -> String:
	if side() != "O" or not (GameState.flags.get("siege_detour", {}) as Dictionary).is_empty():
		return ""
	var f := scene.get_file().get_basename()
	if not f.begins_with("chapter"):
		return ""
	if kind == "PREV" and f.trim_prefix("chapter").to_int() == int(GameState.flags.get("siege_detour_back", -1)):
		return ""
	# Sayfanın sonucu tanığı karşı tarafa düşürüyorsa (30O.2) "Sırada" satırı bu tarafın sırasını söyler, yanlıştır:
	# şemanın altbilgisi (UI_FLOW_DETOUR_*) sıradaki sayfayı zaten söylüyor
	if kind == "NEXT" and detour_target(f.trim_prefix("chapter").to_int()) > 0:
		return ""
	var key := GameState.line_variant("UI_RECAP_%s_%s" % [f.trim_prefix("chapter").to_upper(), kind])
	# "Büro seni 26 Nisan öğlesine bırakacak": tutuklu Tolga Bekleme Salonu'na döner, ona söylenmez
	if kind == "NEXT" and key == "UI_RECAP_27_NEXT" and tutuklu():
		return ""
	var t := TranslationServer.translate(key)
	return "" if t == key else String(t)


## Bölümün bu taraftaki sahnesi: chapterNo (Osmanlı) / chapterNb (Bizans) varsa o, yoksa ortak chapterN.
static func scene_path(ch: int, for_side := "") -> String:
	var sd := for_side if for_side != "" else side()
	var own := "res://scenes/chapter%d%s.tscn" % [ch, "o" if sd == "O" else "b"]
	if DosyaVar.var_mi(own):
		return own
	return "res://scenes/chapter%d.tscn" % ch


## Kuşatmanın sıradaki bölümü; kuşatma bittiyse "" (çağıran dönüş yoluna gider). Kaza rotası: sayfanın sonucu
## DETOUR'daysa sıradaki sayfa karşı tarafta oynanır (taraf geçici olarak değişir); sapma sayfası bitince Büro geri
## alır, taraf evine döner ve sıra sapmanın ardından sürer.
static func next_path(ch: int) -> String:
	if captive(ch):
		var dt: Dictionary = GameState.flags.get("siege_detour", {})
		GameState.flags["siege_side"] = String(dt.get("from", side()))
		GameState.flags.erase("siege_detour")
		GameState.flags["siege_detour_done"] = true
	else:
		var t := detour_target(ch)
		if t > 0 and _plays(t, true, "O" if side() == "B" else "B"):
			var home := side()
			var other := "O" if home == "B" else "B"
			GameState.flags["siege_detour"] = {"ch": t, "from": home, "after": ch}
			GameState.flags["siege_side"] = other
			GameState.flags["siege_captive_%d" % t] = true        # dönülen sayfa (19, 22o) esirliği hatırlar
			return scene_path(t, other)
	var i := ORDER.find(ch)
	for k in range(i + 1, ORDER.size()):
		if _plays(ORDER[k], true):
			if GameState.flags.get("siege_detour_done", false) and not GameState.flags.has("siege_detour_back"):
				GameState.flags["siege_detour_back"] = ORDER[k]
			return scene_path(ORDER[k])
	return ""


## Bu taraf bu bölümü oynar mı. Şehir düşmediyse fetihten sonraki bölümler (31: Kayser'in sarayı, 27: Galata'nın
## ahitnamesi) yazılmaz; held_check false ise bu koşula bakılmaz (menüler ve sayfa sayısı bütün listeyi gösterir).
static func _plays(ch: int, held_check := false, for_side := "") -> bool:
	if held_check and ch in [38, 39, 31, 27] and GameState.flags.get("siege_held", false):
		return false
	return DosyaVar.var_mi(scene_path(ch, for_side))


## Bu tarafta (ya da verilen tarafta) oynanan kuşatma bölümleri, oynanış sırasıyla. Taraf verilmezse tanığın ev
## tarafı: kaza rotasındaki sapma sayfası ev tarafının sırasında sayılır (numara, "sayfa 3 / 13").
static func chapters(for_side := "") -> Array[int]:
	var sd := for_side if for_side != "" else home_side()
	var out: Array[int] = []
	for ch: int in ORDER:
		if _plays(ch, false, sd):
			out.append(ch)
	return out


## Büro'dan sonra gidilen ilk bölüm.
static func first_path() -> String:
	return scene_path(chapters()[0])


## Tespit dosyasının sayfa sayısı (bu tarafın bölüm sayısı).
static func page_total() -> int:
	return chapters().size()


## Bölümün bu taraftaki sırası (1'den); kuşatma bölümü değilse 0.
static func index_of(ch: int) -> int:
	return chapters().find(ch) + 1


## Ekrandaki bölüm numarası: sahne yolundan (chapter17o.tscn → 17). Kuşatma bölümleri Perde III'ün ardından sırayla
## numaralanır; kuşatmadan sonraki ana hikâye bölümleri (13, 14, 15) kuşatmanın bu taraftaki uzunluğu kadar kayar.
## Bilinmeyen sahne: 0.
static func number(scene: String) -> int:
	var f := scene.get_file().get_basename()
	if not f.begins_with("chapter"):
		return 0
	var digits := ""
	for c in f.trim_prefix("chapter"):
		if c >= "0" and c <= "9":
			digits += c
		else:
			break
	if digits == "":
		return 0
	# Tarafa özgü sahne (chapter28o, chapter18b) kendi tarafının listesinde sayılır (taraf bayrağı yokken de); kaza
	# rotasının sapma sayfası (esir) ev tarafının numarasını taşır
	if captive(int(digits)):
		return number_of(int(digits), home_side())
	var rest := f.trim_prefix("chapter" + digits)
	var sd := "O" if rest == "o" else ("B" if rest == "b" else "")
	return number_of(int(digits), sd)


## İç kimliğin ekrandaki numarası (kuşatma ya da kuşatmadan sonraki ana hikâye bölümü değilse 0).
static func number_of(ch: int, for_side := "") -> int:
	var list := chapters(for_side)
	var i := list.find(ch) + 1
	if i > 0:
		return NUMBER_BASE + i
	var a := AFTER.find(ch)
	if a >= 0:
		return NUMBER_BASE + list.size() + a + 1
	return 0


## Metindeki "{N}" yerine geçerli sahnenin ekran numarası (başlık kartları ve akış şeması başlığı buradan geçer).
static func fill_number(text: String, scene := "") -> String:
	if not text.contains("{N"):
		return text
	# {N13} {N14} {N15}: kuşatmadan sonraki ana hikâye bölümlerinin numarası ("Sıradaki: Bölüm {N13} — …")
	for k: int in AFTER:
		text = text.replace("{N%d}" % k, str(number_of(k)))
	if not text.contains("{N}"):
		return text
	var scene_bos := scene == ""
	if scene_bos:
		var tree := Engine.get_main_loop() as SceneTree
		if tree and tree.current_scene:
			scene = tree.current_scene.scene_file_path
	var n := number(scene)
	if n <= 0 and scene_bos:      # bölüm ağaçta ama henüz "geçerli sahne" değil (film ve kapak koşuları): kartta numara boş kalıyordu
		for c in (Engine.get_main_loop() as SceneTree).root.get_children():
			n = maxi(n, number(c.scene_file_path))
	return text.replace("{N}", str(n) if n > 0 else "")


## Türkçe büyük harf (i → İ, ı → I); Godot'nun to_upper'ı dilden bağımsızdır.
static func upper(s: String) -> String:
	if TranslationServer.get_locale().begins_with("tr"):
		s = s.replace("i", "İ").replace("ı", "I")
	return s.to_upper()


## Türkçe küçük harf (I → ı, İ → i); to_lower() I'yı da i yapıyor ("Yağli kizaklar").
static func lower(s: String) -> String:
	if TranslationServer.get_locale().begins_with("tr"):
		s = s.replace("I", "ı").replace("İ", "i")
	return s.to_lower()


## Büyük harfle yazılmış bölüm adının okunur hâli: "BÜYÜK ATIŞ" -> "Büyük Atış", "THE CHRONO-MATIC" -> "The Chrono-Matic", "VAKA 1453-T" ->
## "Vaka 1453-T", "BIRD'S-EYE" -> "Bird's-Eye". İngilizcenin küçük sözcükleri (of, in, the) başta değilse küçük kalır. Karışık yazılmış ad değişmez.
const KUCUK_SOZ := ["the", "a", "an", "of", "in", "on", "at", "to", "and", "or", "for", "ve", "ile"]

static func baslik(s: String) -> String:
	if s != s.to_upper():
		return s
	var kucuk := lower(s)
	var out := ""
	var i := 0
	while i < s.length():
		if s[i] in [" ", "-", "("]:
			out += s[i]
			i += 1
			continue
		var j := i
		while j < s.length() and not s[j] in [" ", "-", "("]:
			j += 1
		var bas: bool = i == 0 or s[i - 1] != " " or (i > 1 and s[i - 2] in [":", "."])
		var soz := kucuk.substr(i, j - i)
		out += soz if soz in KUCUK_SOZ and not bas else s[i] + soz.substr(1)
		i = j
	return out


## Işınlanma girdabının (v0.99.6) hedef yazısı: kuşatma sayfasıysa tarihi ("28 NİSAN 1453"), kuşatma bittiyse ve dönüş
## sahnesiyse Tolga'nın ayrıldığı an; yoksa "" (girdap yok).
static func jump_label(path: String) -> String:
	if GameState.flags.get("siege_done", false) and path == return_path():
		return upper(TranslationServer.translate("UI_JUMP_BUREAU" if tutuklu() else "UI_JUMP_RETURN"))
	var f := path.get_file().get_basename()
	if not f.begins_with("chapter"):
		return ""
	var d := ""
	for c in f.trim_prefix("chapter"):
		if c >= "0" and c <= "9":
			d += c
		else:
			break
	if d == "" or not int(d) in ORDER:
		return ""
	return date_label(int(d))


## Tolga kuşatmaya tutuklu olarak mı girdi (11.1): dönüşü 26 Nisan'a değil, zamanın dışındaki Bekleme Salonu'nadır.
static func tutuklu() -> bool:
	return String(GameState.flags.get("bureau_from", "")) == "arrest"


## Sayfanın tarihi ("SIEGE_DATE") ya da olayı ("SIEGE_EV"): iki taraf aynı günü ayrı yaşar (20 surda gece, topun başında
## gündüzdür; 25'te Ayasofya'daki ayini yalnız Bizans tarafı görür). Tarafın kendi satırı varsa o, yoksa ortak satır.
static func sayfa_yazi(on_ek: String, ch: int, taraf := "") -> String:
	var ortak := "%s_%d" % [on_ek, ch]
	var kendi := ortak + (taraf if taraf != "" else side())
	var t := String(TranslationServer.translate(kendi))
	return t if t != kendi else String(TranslationServer.translate(ortak))


## Dosyadaki sayfa hangi taraftan yazıldı (eski kayıtta yazmaz: kaza sayfası karşı tarafın, ötekiler evin)
static func _sayfa_tarafi(d: Dictionary) -> String:
	var ev := home_side()
	return String(d.get("taraf", ("O" if ev == "B" else "B") if d.get("captive", false) else ev))


## Sayfanın tarihi, girdabın sayacı için ("28 Nisan 1453, gece" → "28 NİSAN 1453").
static func date_label(ch: int) -> String:
	return upper(sayfa_yazi("SIEGE_DATE", ch).split(",")[0].strip_edges())


## Şimdi oynanan sayfanın tarihi (girdabın çıkış yazısı); kuşatma sayfası değilse "" (Büro'dan çıkışta asansör kendi
## girdabını oynatır).
static func jump_from_label() -> String:
	var ch := GameState.current_chapter
	return date_label(ch) if ch in ORDER else ""


## Bölüm 17 sahnesi (chapter17.tscn) açılırken kaydını alır ya da geri yükler. Büro'yu oynayacak giriş (huzurdan
## gelen, ya da kayıttan/bölüm listesinden Büro'ya dönen) Büro'nun kaydını, 28 Nisan sayfasına varış 17'yi alır.
static func snapshot_scene17() -> void:
	var cur := GameState.current_chapter
	if cur == BUREAU or (cur != 17 and not GameState.flags.get("siege_bureau_done", false)):
		GameState.snapshot(BUREAU)
	else:
		snapshot_page17()


## 28 Nisan sayfası (chapter17'nin sayfa kısmı ve chapter17o) açılırken kaydını alır ya da geri yükler. Eski kayıtlarda
## Büro önsözü 17 numarasıyla alınmıştı: sayfaya ilk varışta o kayıt Büro'nun olur, sayfa temiz kaydedilir.
static func snapshot_page17() -> void:
	var snaps: Dictionary = GameState._snapshots
	if GameState.current_chapter != 17 and snaps.has(17) and GameState.flags.get("siege_bureau_done", false):
		var old: Dictionary = (snaps[17] as Dictionary).get("flags", {})
		if not old.get("siege_bureau_done", false):
			if not snaps.has(BUREAU):
				snaps[BUREAU] = snaps[17]
			snaps.erase(17)
	GameState.snapshot(17)


## Kuşatma ana hikâyenin içindedir: Bölüm 13'e (ya da tutuklanan Tolga için 14'e) giden her yol, kuşatma bu
## oyunda henüz oynanmadıysa önce Büro'ya (Bölüm 17) uğrar. Büro zamanın dışındadır: Tolga bir ay tanıklık eder ve
## ayrıldığı ana (26 Nisan öğlesi; 12B'de gün batımı) geri bırakılır; Hikmet'in penceresi kaçmaz.
## from: Büro'nun Tolga'yı nereden aldığı ("audience" huzurdan, "walls" 12B surları, "arrest", "elsewhere").
static func gate(next: String, from := "audience") -> String:
	if GameState.flags.get("siege_done", false):
		return next
	GameState.flags["bureau_from"] = from
	GameState.flags["siege_return"] = next
	# Dönüşte Bölüm 13 Tolga'yı bu sahnenin yerine koyar (last_place): kuşatmanın son sayfası (27 Galata, 26 şehir) değil
	GameState.flags["pre_siege_scene"] = str(GameState.flags.get("cur_scene", ""))
	# Kuşatma Tolga'ya fes giydirir (17, 19); dönüşte ayrıldığı andaki hâli geri gelir (fes_geri)
	GameState.flags["pre_siege_fez"] = GameState.flags.get("fez", true)
	GameState.flags.erase("siege_bureau_done")
	return PROLOGUE


## Kuşatma bitti (siege_done): Tolga ayrıldığı ana döner, fesini çıkarmışsa yine fessizdir. Yoksa 13 ve 15'in fessiz
## Tolga'ya yazılmış sözleri hiç çalmıyordu.
static func fes_geri() -> void:
	if GameState.flags.has("pre_siege_fez"):
		GameState.flags["fez"] = GameState.flags["pre_siege_fez"]
		GameState.flags.erase("pre_siege_fez")


## Akış şemasının "Sıradaki" satırı: Bölüm 13/14'e giden yol kuşatma oynanmadıysa önce Büro'ya uğrar.
static func next_line(key: String) -> String:
	if GameState.flags.get("siege_done", false):
		return TranslationServer.translate(key)
	return TranslationServer.translate("UI_FLOW_NEXT_SIEGE")


## Kuşatma bitince hikâyenin döneceği sahne.
static func return_path() -> String:
	return String(GameState.flags.get("siege_return", "res://scenes/chapter13.tscn"))


## Kuşatmanın hükmü (Bölüm 26, 29 Mayıs şafağı). Perde II'de Bizans'a yardım eden Tolga (Heyet, Direniş ≥ 1)
## bir değişiklik iddia etmişti; 12B'de İmparator "Yetecek mi?" diye sordu. Cevabı kuşatma verir:
##   Tolga Bizans tarafındaysa ve şafakta Giustiniani vurulmazsa (Tolga uyarır ve İmparator'un güveni ona geçmiştir,
##   ya da powerbank "zırh ısıtıcısı" kurşunu tutar) son hücum püskürtülür, şehir o sabah düşmez. Erteleme:
##     23.2 (yaratıcı tercüme: teslim teklifi evrakta kaybolur)                  → W12 Ertelendi
##     gedik (20.1/20.2) + lağım (21.1) + kule (22.1), üçü de Tolga'nın eliyle    → W11 1455 (kuşatma donanımı kalmadı)
##     yalnız şafak tuttu                                                          → W10 1454
##   Tutmazsa (Osmanlı tarafında tanıklık da dahil) fetih 1453'te olur: dünya W1'e döner, final "Bir Akşam".
## Direniş 0 ise iddia yoktur: Perde II'nin dünyası olduğu gibi kalır.
static func has_claim() -> bool:
	return int(GameState.flags.get("direnc", 0)) >= 1


## Kadri'nin mutfağına Perde II'de iyilik edildi mi (6a.1 yamaklık, 10Z.1 ziyafet ya da termos kaftanla takasta
## Kadri'de) ve mutfak 10Z'de Tolga yüzünden yanmadı mı. Osmanlı tarafında Kadri ve yamakları yardıma gelir (17o, 26o).
## 6a.4 tek başına sayılmaz: kaftan pazar yolunda tüccardan da gelir (keçi, yüzük, mektup), Kadri hiç görülmeden.
static func kadri_ally() -> bool:
	var o10 := str(GameState.chapter_outcomes.get(10, ""))
	if o10 == "10Z.2":
		return false
	return str(GameState.chapter_outcomes.get(6, "")) == "6a.1" or o10 == "10Z.1" or GameState.given_to("thermos") == "kadri"


## Bu kuşatma sayfasının sonucu ("34O.2"); oynanmadıysa "". Dallanma v3 (docs/BRANCHING_V3.md): kötü iş de iyi iş de
## sonraki sayfada hatırlanır; okunmayan sonuç tests/check_outcomes.py'de hata.
## Dallanma v3 §4: tanığın sicili (Son Form, Bölüm 14). Dosyadaki her sayfa iyi (X.1) ya da kötü (X.2, X.3) sayılır.
## Karar sayfaları iş değildir, sayılmaz: 19 ve 19o (oy, ihbar), 27 (kalanlar ve gidenler). 26.3 (şehir düşmedi) iki iyi.
const SICIL_SKIP := [19, 27, 41, 42]      # 41, 42: talim (iş değil, ders)


static func sicil() -> Dictionary:
	var dossier: Dictionary = GameState.flags.get("dossier", {})
	var good := 0
	var bad := 0
	var pages: Array = []
	for ch: int in ORDER:
		var o := outcome(ch)
		if o == "" or ch in SICIL_SKIP or not dossier.has(str(ch)):
			continue
		if o == "26.3":
			good += 2
		elif o.ends_with(".1"):
			good += 1
		else:
			bad += 1
		pages.append([ch, o])
	return {"good": good, "bad": bad, "pages": pages}


## Sicilin kademesi: "good" (kötü yok ya da iyi, kötünün en az iki katı), "bad" (kötü çok), "mid"; sayfa yoksa "".
static func sicil_tier() -> String:
	var s := sicil()
	if int(s["good"]) + int(s["bad"]) == 0:
		return ""
	if int(s["bad"]) == 0 or int(s["good"]) >= int(s["bad"]) * 2:
		return "good"
	return "bad" if int(s["bad"]) > int(s["good"]) else "mid"


static func outcome(ch: int) -> String:
	return str(GameState.chapter_outcomes.get(ch, ""))


## Şafakta Giustiniani'nin vurulmasını önleyebilir mi (uyarının dinlenmesi için İmparator'un güveni gerekir)?
static func can_hold() -> bool:
	return side() == "B" and has_claim()


## Şafak tutarsa yazılacak dünya (Büro'daki alarmda kapının yıl yazısı da buna döner).
static func pending_world(held: bool) -> String:
	if not held:
		return "W1"
	var o := GameState.chapter_outcomes
	if o.get(23, "") == "23.2":
		return "W12"
	if o.get(20, "") in ["20.1", "20.2"] and o.get(21, "") == "21.1" and o.get(22, "") == "22.1":
		return "W11"
	return "W10"


static func resolve(held: bool) -> String:
	var f := GameState.flags
	f["siege_held"] = held
	if not has_claim():
		return String(f.get("world10", ""))
	var w := pending_world(held)
	f["byz_reasserted"] = not held
	f["world10"] = w
	return w


## Dosyaya sayfa: fotoğraf yolu (yoksa ""), Tolga'nın notu (çeviri anahtarı).
static func record(ch: int, photo: String, note_key: String) -> void:
	var d: Dictionary = GameState.flags.get("dossier", {})
	d[str(ch)] = {"photo": photo, "note": note_key, "taraf": side()}
	if captive(ch):
		d[str(ch)]["captive"] = true          # kaza rotası: sayfa karşı tarafta, esirken yazıldı
	GameState.flags["dossier"] = d


static func page_count() -> int:
	return (GameState.flags.get("dossier", {}) as Dictionary).size()


## next_path'in yan etkisiz hâli: sıradaki bölüm sorulur, taraf ve sapma bayrakları eski hâlinde kalır.
static func next_peek(ch: int) -> String:
	var f: Dictionary = GameState.flags
	var eski := f.duplicate()
	var p := next_path(ch)
	f.clear()
	f.merge(eski)
	return p if p != "" else return_path()


## Açık dünya: görev bitince büyük kâğıt yerine sağ üstte küçük kart. Fotoğraf, sonucun notu, altında "Sırada: …". Oyunu
## durdurmaz, kendiliğinden çekilir; kâğıt Vaka Dosyası'nda durur. ch 0: sayfası olmayan bölüm, yalnız sonuç yazısı.
## hud'un türü (Hud) bu dosyada yazılmaz: açılışta derlenir, sınıf adı geçerse bütün oyunu ilk karede derletir (Hazirlik).
static func kose_karti(hud: CanvasLayer, ch: int, sonuc_yazi := "") -> void:
	var d: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get(str(ch), {})
	var sc := hud.get_tree().current_scene
	var sirada := recap(sc.scene_file_path if sc else "", "NEXT")
	var metin := GameState.fill_outcomes(hud.tr(String(d["note"]))) if d.has("note") else sonuc_yazi
	if metin == "" and sirada == "":
		return
	var kart := PanelContainer.new()
	kart.name = "KoseKarti"
	kart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tema: GDScript = load("res://scripts/ui/tema.gd")      # dönemin kâğıdı (öbür kutularla aynı ortak parça)
	kart.add_theme_stylebox_override("panel", tema.kutu("belge"))
	kart.custom_minimum_size = Vector2(470 if ch > 0 or sirada != "" else 300, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	kart.add_child(col)
	if ch > 0:
		col.add_child(_l("%s  ·  %d / %d" % [sayfa_yazi("SIEGE_DATE", ch, _sayfa_tarafi(d)), index_of(ch), page_total()], 14, Color("7a6f60")))
	elif metin != "":      # dosya sayfası olmayan bölüm: başlıksız "Aşçı yamağı" yazan boş bir yazı alanı gibi duruyordu
		var bas := _l(hud.tr("UI_KUM_OYNA_BITTI"), 15, Color("7a6f60"))
		tema.boya(bas, "soluk")
		col.add_child(bas)
	if metin != "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		col.add_child(row)
		var photo: String = d.get("photo", "")
		hud.foto_bekle()      # kare arka planda yazılıyor olabilir
		if photo != "" and FileAccess.file_exists(photo):
			var tex := TextureRect.new()
			tex.texture = ImageTexture.create_from_image(Image.load_from_file(photo))
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tex.custom_minimum_size = Vector2(132, 84)
			tex.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(tex)
		var not_ := _l(metin, 16 if ch > 0 else 22, Color("2a2622"))
		tema.boya(not_, "yazi" if ch > 0 else "baslik")
		not_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		not_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		not_.custom_minimum_size.x = 290.0 if ch > 0 or sirada != "" else 240.0
		row.add_child(not_)
	if sirada != "":
		var s := _l(hud.tr("UI_RECAP_NEXT_HEAD") + " " + sirada, 16, Color("a8262f"))
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.custom_minimum_size.x = 440.0
		col.add_child(s)
	hud.kose_koy(kart, 13.0)
	Audio.sfx("stamp", -10.0)


## Hasar Tespit Tutanağı: kâğıt sayfa, fotoğraf, not ve "KAYNAK" damgası. İlerleme tuşuyla (E, Boşluk, tık) ya da 7 sn sonra kapanır.
static func show_page(hud: CanvasLayer, ch: int) -> void:
	# Açık dünya: oyuncu sıradaki göreve kendisi gidecekse kâğıt ekranı kaplamaz
	var sahne := hud.get_parent()
	if sahne != null and GameState.yol_gd().satir_var(sahne.scene_file_path, outcome(ch)):
		GameState.yol_gd().kapanis(hud)
		kose_karti(hud, ch)
		return
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	# Bölümün son sözü sürüyorsa ("Kaydınız alındı…") konuşma kutusu kâğıdın önünde kalır, kâğıt onun üstüne çekilir
	var soz: bool = hud.chain_busy()
	if soz:
		hud.move_child(root, hud._sub_box.get_index())
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.05, 0.07, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var paper := kagit(hud, ch)
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	paper.rotation = -0.012
	root.add_child(paper)
	(paper.get_child(0) as VBoxContainer).add_child(_l(GameState.pad_text(hud.tr("UI_SIEGE_PAGE_SIGN")), 14, Color("7a6f60")))      # "[E] Devam": kolda X
	var stamp := damga(hud)
	root.add_child(stamp)
	paper.modulate.a = 0.0
	stamp.modulate.a = 0.0
	await hud.get_tree().process_frame
	if not is_instance_valid(hud) or not hud.is_inside_tree():
		if is_instance_valid(root):
			root.queue_free()
		return
	var vs := hud.get_viewport().get_visible_rect().size
	paper.position = (vs - paper.size) * 0.5
	if soz:
		paper.position.y = maxf(12.0, minf(paper.position.y, hud._sub_box.global_position.y - paper.size.y - 14.0))
	damga_koy(stamp, paper)
	if GameState.autotest:
		root.queue_free()
		return
	Audio.sfx("paper_tear", -14.0, 1.4)
	var tw := hud.create_tween()
	tw.tween_property(paper, "modulate:a", 1.0, 0.4)
	await tw.finished
	await hud.get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(hud) or not hud.is_inside_tree():
		return
	stamp.scale = Vector2.ONE * 2.2
	var st := hud.create_tween().set_parallel()
	st.tween_property(stamp, "modulate:a", 0.9, 0.12)
	st.tween_property(stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.sfx("stamp", -2.0)
	# E, Boşluk, Enter ya da tıklama geçer (altyazı ve kartlar gibi); o basış arkadaki işi başlatmaz. Menüde süre işlemez
	var t := 0.0
	hud.kart_bekliyor = true
	while t < 7.0 or (hud.chain_busy() and t < 25.0):      # söz bitmeden kapanmaz; sürerken basış sözü geçer
		await hud.get_tree().process_frame
		if not is_instance_valid(hud) or not hud.is_inside_tree():
			return
		if hud.get_tree().paused:
			continue
		t += hud.get_process_delta_time()
		if hud._pressed("advance") and t > 1.2 and not hud.chain_busy():
			break
	hud.kart_bekliyor = false
	var out := hud.create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.35)
	await out.finished
	root.queue_free()


## Kâğıdın damgası ("KAYNAK"): kâğıdın sağ alt köşesine eğik (damga_koy)
static func damga(hud: CanvasLayer) -> Label:
	var stamp := _l(hud.tr("UI_SIEGE_STAMP"), 40, Color("c8262f"))
	stamp.add_theme_color_override("font_outline_color", Color("c8262f"))
	stamp.add_theme_constant_override("outline_size", 2)
	return stamp


static func damga_koy(stamp: Label, paper: Control) -> void:
	stamp.pivot_offset = stamp.size * 0.5
	stamp.position = paper.position + Vector2(paper.size.x - stamp.size.x - 40, paper.size.y - stamp.size.y - 30)
	stamp.rotation = -0.22


## Tutanağın kâğıdı (tarih, olay, fotoğraf, not): bölüm sonunda ekranın ortasında (show_page), açık dünyada menüde
static func kagit(hud: CanvasLayer, ch: int) -> PanelContainer:
	var d: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get(str(ch), {})
	var paper := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("efe6cf")
	sb.border_color = Color("2a2622")
	sb.set_border_width_all(2)
	sb.set_content_margin_all(26)
	paper.add_theme_stylebox_override("panel", sb)
	paper.custom_minimum_size = Vector2(820, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	paper.add_child(col)
	var ink := Color("2a2622")
	var head := _l(hud.tr("UI_SIEGE_PAGE_HEAD") % [index_of(ch), page_total()], 15, Color("7a6f60"))
	col.add_child(head)
	if d.get("captive", false):
		col.add_child(_l(hud.tr("UI_SIEGE_CAPTIVE"), 15, Color("a8262f")))
	col.add_child(_l(sayfa_yazi("SIEGE_DATE", ch, _sayfa_tarafi(d)), 26, ink))
	# Sonucu tarihten ayrılan sayfanın kendi olay satırı (26.3'te şehir düşmedi; kâğıt sancağı ve Ayasofya'yı yazıyordu)
	var sonuc_ev := String(d.get("note", "")).replace("SIEGE_NOTE_", "SIEGE_EV_")
	var olay_yazi := hud.tr(sonuc_ev)
	var olay := _l(olay_yazi if sonuc_ev != "" and olay_yazi != sonuc_ev else sayfa_yazi("SIEGE_EV", ch, _sayfa_tarafi(d)), 18, Color("4a4038"))
	olay.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # uzun olayda kâğıt ekrandan geniş oluyor, iki ucu kesiliyordu
	olay.custom_minimum_size.x = 764.0
	olay.size.x = 764.0
	col.add_child(olay)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	var pic := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("f8f4ea")
	psb.set_content_margin_all(8)
	pic.add_theme_stylebox_override("panel", psb)
	pic.rotation = 0.03
	row.add_child(pic)
	var photo: String = d.get("photo", "")
	hud.foto_bekle()      # kare arka planda yazılıyor olabilir
	if photo != "" and FileAccess.file_exists(photo):
		var tex := TextureRect.new()
		tex.texture = ImageTexture.create_from_image(Image.load_from_file(photo))
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.custom_minimum_size = Vector2(340, 214)
		pic.add_child(tex)
	else:
		var none := _l(hud.tr("UI_SIEGE_NO_PHOTO"), 16, Color("7a6f60"))
		none.custom_minimum_size = Vector2(340, 214)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pic.add_child(none)
	var note := _l(GameState.fill_outcomes(hud.tr(String(d.get("note", "")))), 18, ink)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(380, 0)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(note)
	return paper


static func _l(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
