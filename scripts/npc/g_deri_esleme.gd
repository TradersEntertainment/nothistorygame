extends RefCounted
## G25 eşleme: kişi (Person / Soldier / Hikmet) → kadro modeli (assets/models/g/kadro/<ad>.glb).
## Sıra (G25b): "gderi_tip" metası (kuran dosya kişinin tarafını/dönemini/rolünü bilir) > konuşan metası ("spk") >
## tasarlanmış yüz (Person.face_id) > başlık/kaftan/taraf (genel tip).
## Boş dönüş: model yok, kişi bugünkü yordamsal bebekle kalır (GDeri uyarı satırı yazar; neden "model bekleniyor",
## "model iste" ya da "bilerek"). Tablo elle, karelere bakılarak kuruldu (docs/_kanit_karakter25b/rapor.md). Yanlış
## tarafa/döneme düşen model HATA sayılır: belirsiz kişi kuran dosyada tip metası almadıkça eski bebekte kalır.

const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const KATALOG := "res://assets/models/g/kadro/kadro_katalog.json"

## Kadronun kendisi ayrı veri dosyasında (kim hangi modeli giyer); burada yalnız seçme kuralı durur. Yeni oyun ya da dönem kendi
## g_deri_kadro_….gd dosyasını yazar, alttaki tek satırı değiştirir. Kadro dosyası Crowd._cache_path ve GDeriPisir.tuz listelerindedir.
const Kadro := preload("res://scripts/npc/g_deri_kadro_1453.gd")
const SPK_AD := Kadro.SPK_AD
static var donem_ek := {}      # spk → model: başka dönemin konuşanları (Donem.konusanlar_ver doldurur, sahne bitince boşalır)
const SPK_NEDEN := Kadro.SPK_NEDEN
const SPK_TIPI := Kadro.SPK_TIPI
const SPK_GENEL := Kadro.SPK_GENEL
const TIP := Kadro.TIP
const YUZ := Kadro.YUZ
const SOLDIER_SAPKA := Kadro.SOLDIER_SAPKA
const PERSON_SAPKA := Kadro.PERSON_SAPKA
const COCUK_MODEL := Kadro.COCUK_MODEL
const COCUK_AD := Kadro.COCUK_AD
const YENISI := Kadro.YENISI
const YUZSUZ := Kadro.YUZSUZ
const OKCU := Kadro.OKCU


## Yeniden üretilen modelin yenisi (yoksa "")
static func guncel(ad: String) -> String:
	if not YENISI.has(ad):
		return ad
	var y := str(YENISI[ad])
	return y if var_mi(y) else ""

static var _katalog: Dictionary = {}


static func katalog() -> Dictionary:
	if _katalog.is_empty() and FileAccess.file_exists(KATALOG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(KATALOG))
		if d is Dictionary:
			_katalog = d
	return _katalog


static func var_mi(ad: String) -> bool:
	return ad != "" and katalog().has(ad) and Cesit.hazir("res://assets/models/g/kadro/%s.glb" % ad)


## Kişinin modeli ("" yok), gerekçesi ve figüran mı (figürana kod tarafında ton çeşidi verilir): [ad, neden, figuran]
static func coz(n: Node3D) -> Array:
	son_aday = []
	var c := _coz(n)
	if YENISI.has(str(c[0])):
		var y := guncel(str(c[0]))
		c[1] = "%s → %s" % [c[1], y if y != "" else str(YENISI[c[0]]) + " model bekleniyor"]
		c[0] = y
	var p: Dictionary = n.get("gderi_p") if n is Person and n.get("gderi_p") is Dictionary else {}
	if bool(p.get("child", false)) and COCUK_AD.has(str(c[0])) and var_mi(str(COCUK_AD[c[0]])):
		c[1] = "%s → çocukluğu" % c[1]
		c[0] = str(COCUK_AD[c[0]])
	if bool(p.get("child", false)) and str(c[0]) != "" and not str(c[0]) in COCUK_MODEL:
		return ["", "child (%s)" % c[1], false]
	if c.size() < 3:
		c.append(false)
	if bool(c[2]) and OKCU.has(str(c[0])) and not n.has_meta("gderi_model") and n.find_child("Bow", true, false):
		var ok := _sec(n, OKCU[c[0]])
		if ok != "" and not (ok in YUZSUZ and _konusan(n)):
			c = [ok, "%s, yaylı" % c[1], true]
	return c


## Yeniçerinin modeli dolamasının renginden: sahne kırmızı, mavi, yeşil dolama veriyordu ama hepsi kırmızı modeli giyip aynı adam oluyordu
static func yeniceri(c: Color) -> String:
	if c.s < 0.15:
		return "asker_yeniceri"
	if c.h > 0.47 and c.h < 0.78:
		return "asker_yeniceri_mavi"
	return "asker_yeniceri_yesil" if c.h > 0.2 and c.h <= 0.47 else "asker_yeniceri"


static func _konusan(n: Node3D) -> bool:
	return n.has_meta("spk") and str(n.get_meta("spk")) != ""


## Geliştirme uyarısı: tarafı ve tipi yazılmamış kişi başlığından 1453'lü sayıldı. Yeni sahnede gderi_model ya da gderi_tip yaz
static var _tipsizler := {}


static func _tipsiz(n: Node3D, neden: String) -> void:
	if not OS.is_debug_build():
		return
	var yer := str(n.owner.name) if n.owner else str(GameState.current_chapter)
	if not _tipsizler.has(yer + neden):
		_tipsizler[yer + neden] = true
		print("KADRO tipsiz kişi (%s, %s): 1453 kadrosundan giydirildi; gderi_model ya da gderi_tip metası yaz" % [yer, neden])


static func _coz(n: Node3D) -> Array:
	var spk := str(n.get_meta("spk", "")) if n.has_meta("spk") else ""
	var p: Dictionary = n.get("gderi_p") if n is Person and n.get("gderi_p") is Dictionary else {}
	var tip := str(n.get_meta("gderi_tip", "")) if n.has_meta("gderi_tip") else ""
	# Kalabalık pişirme (Crowd): model spec'ten (silah/başlık/taraf) seçilmiş
	if n.has_meta("gderi_model"):
		var zm := str(n.get_meta("gderi_model"))
		return [zm if var_mi(zm) else "", "model=" + zm, true]
	# Adlı konuşan önce: tip metası figüran içindir (adlıyı genel tipe düşürmez)
	if spk != "" and not spk in SPK_GENEL and not SPK_TIPI.has(spk):
		var ad := str(donem_ek.get(spk, SPK_AD.get(spk, "")))
		if ad == "tolga":
			ad = _tolga_ad(n)
			if ad == "":
				return ["", "spk=%s kılık" % spk]
		if ad == "":
			return ["", "spk=%s %s" % [spk, SPK_NEDEN.get(spk, "iste")]]
		return [ad if var_mi(ad) else "", "spk=" + spk]
	if tip == "" and SPK_TIPI.has(spk):
		tip = str(SPK_TIPI[spk])
	tip = _gorunus_tipi(n, tip)
	if tip != "":
		if not TIP.has(tip):
			# tip yerine doğrudan model adı yazılmış (mehter takımı "osm_sarikli_er" eski bebekte kalıyordu)
			if var_mi(tip):
				return [tip, "tip=" + tip, true]
			push_warning("GDeri: bilinmeyen gderi_tip " + tip)
			return ["", "tip=%s bilinmiyor" % tip]
		var adaylar: Array = TIP[tip]
		if adaylar.is_empty():
			return ["", "tip=%s model iste" % tip]
		return [_sec(n, adaylar), "tip=" + tip, true]
	if n is Person:
		var fid := str((n as Person).face_id)
		var hat := str((n as Person).hat)
		if fid == "tolga":
			var ta := _tolga_ad(n)
			if ta == "":
				return ["", "face=tolga kılık hat=%s" % hat]
			return [ta if var_mi(ta) else "", "face=tolga"]
		if fid != "" and YUZ.has(fid):
			var y: Array = YUZ[fid]
			var sapkalar: Array = y[1]
			if not sapkalar.is_empty() and not hat in sapkalar:
				return ["", "face=%s hat=%s" % [fid, hat]]
			if str(y[0]) == "":
				return ["", "face=%s bekleniyor" % fid]
			return [str(y[0]) if var_mi(str(y[0])) else "", "face=" + fid]
		if fid != "":
			return ["", "face=" + fid]
		# Kamelaukion çok kişide (saray memuru, ressam, rahip): yalnız siyah cüppeli olan Ortodoks rahip
		if hat == "kamelaukion" and (n as Person).robe.a > 0.0 and (n as Person).robe.v < 0.2:
			return [_sec(n, ["biz_papaz"]), "hat=kamelaukion+kara cüppe", true]
		if PERSON_SAPKA.has(hat):
			return [_sec(n, PERSON_SAPKA[hat]), "hat=" + hat, true]
		# ASCI 44: 1453'te tipsiz sarıklı eski bebekte kalıyordu (41o azapları, 19 ve 38o devriyesi); cüppeli olan esnaf
		if hat == "turban" and GameState.current_chapter >= 8:
			_tipsiz(n, "hat=turban")
			return [_sec(n, TIP["osm_esnaf"] if (n as Person).robe.a > 0.0 else TIP["osm_azap"]), "hat=turban", true]
		# Türü yazılmamış, 1453 başlıklı son kişiler: kimse eski bebeğe düşmesin (çağdaş sahnelerde bu başlıklar yok)
		var son_tip := str({"hood": "biz_kesis", "plume": "ceneviz_tuccar", "berretta": "ceneviz_tuccar",
			"scarf": "biz_kadin" if (n as Person).skirt else "osm_isci", "bun": "biz_kadin"}.get(hat, ""))
		if son_tip != "" and GameState.current_chapter >= 8 and TIP.has(son_tip) and not (TIP[son_tip] as Array).is_empty():
			_tipsiz(n, "hat=" + hat)
			return [_sec(n, TIP[son_tip]), "hat=" + hat, true]
		return ["", "hat=" + hat]
	if n is Soldier:
		var sh := str((n as Soldier).hat)
		if sh == "bork":
			return [_sec(n, [yeniceri((n as Soldier).coat)]), "soldier hat=bork", true]
		if SOLDIER_SAPKA.has(sh):
			return [_sec(n, SOLDIER_SAPKA[sh]), "soldier hat=" + sh, true]
		if sh in ["", "none"]:      # başı açık er (siperde soyunmuş kazıcı): ordugâh işçisi
			return [_sec(n, TIP["osm_isci"]), "soldier başı açık", true]
		return ["", "soldier hat=" + sh]
	if n is Hikmet:
		# G27: Hikmet'in modeli (pijama, hırka, gözlük; yüzü sözlük olduğundan YUZ tablosuna düşmez)
		return [_sec(n, ["hikmet"]) if var_mi("hikmet") else "", "hikmet"]
	return ["", n.get_class()]


## Görünüşten çözülen tipler (kuran dosya yalnız tarafı/dönemi söyler, kişinin rolünü görünüşü söyler):
##   "biz_sivil": 1453 Bizans şehir halkı (etek → kadın, çocuk → çocuk, kukuleta → keşiş, miğfer/kamelaukion → başlık
##                kuralı, öbürü erkek)
##   "latin_sivil": Galata (Ceneviz) halkı (etek → kadın, tüylü/berretta → Cenevizli tüccar, sarık → Osmanlı esnafı)
##   "osm_asker": 1453 Osmanlı ordugâhı (börk → yeniçeri, kızıl börk → azap, sipahi miğferi → sipahi, sarık → azap,
##                başı açık → işçi)
static func _gorunus_tipi(n: Node3D, tip: String) -> String:
	if tip != "biz_sivil" and tip != "osm_asker" and tip != "latin_sivil":
		return tip
	var hat := str(n.get("hat"))
	if tip == "latin_sivil":
		if n is Person and (n as Person).skirt:
			return "biz_kadin"
		return {"plume": "ceneviz_tuccar", "berretta": "ceneviz_tuccar", "turban": "osm_esnaf", "helm": "ceneviz_asker"}.get(hat, "latin_halk")
	if tip == "biz_sivil":
		var pr := n as Person
		if pr == null:
			return ""
		if pr.child:
			return "biz_cocuk"
		if pr.skirt:
			return "biz_kadin"
		if hat in ["helm", "kamelaukion", "priest"]:
			return ""
		if hat == "hood":
			# kukuletalı keşiş cüppelidir; cüppesiz kukuletalı kentli (44b komşusu) kukuletalı Bizans erkeği
			return "biz_kesis" if pr.robe.a > 0.0 else "biz_kukuleta"
		return "biz_erkek"
	match hat:
		"bork":
			return "osm_yeniceri"
		"azap", "turban":
			return "osm_azap"
		"helmet", "cicak":
			return "osm_sipahi"
		"none", "":
			return "osm_isci"
	return ""


## Tolga yüzlü kişinin kılığına göre modeli (oyuncunun Player._me_model'iyle aynı aile): pijama, kaftan (cüppe), fesli ya
## da fessiz takım. Önlüğün modeli yok: takımı giyer. Eskiden yalnız fesli takım tutuyordu; 6 → 7'de fessiz hologram
## modelsiz kalıp "ya hep ya hiç" kuralıyla bütün sahneyi (22 kişi) eski bebeğe çeviriyordu. "" = tutmayan kılık.
static func _tolga_ad(n: Node3D) -> String:
	if not n is Person:
		return ""
	var pr := n as Person
	# 15'in pijamalı kurtarışı Tolga'yı pijama mavisiyle kurar (pyjama bayrağı olmadan)
	if pr.pyjama or (pr.coat.is_equal_approx(Color("7fa7d6")) and pr.pants.is_equal_approx(Color("7fa7d6"))):
		return "tolga_pijama"
	if pr.robe.a > 0.0:
		return "tolga_kaftan"
	if not pr.coat.is_equal_approx(Color("23262d")):
		return ""
	if pr.hat == "fez":
		return "tolga"
	return "tolga_fessiz" if pr.hat in ["none", ""] else ""


## Kişinin kararlı tohumu: "gderi_tohum" metası > Person görünüş tohumu (aynı görünüşteki figüranlar sırayla farklı;
## havuz gövdesinde de konumdan bağımsız) > doğduğu konum (aynı sahne her açılışta aynı)
static func tohum(n: Node3D) -> int:
	if n.has_meta("gderi_tohum"):
		return absi(int(n.get_meta("gderi_tohum")))
	if n is Person:
		return absi((n as Person)._kit)
	var gp := n.global_position if n.is_inside_tree() else n.position
	var h := hash(Vector3i(roundi(gp.x * 10.0), roundi(gp.y * 10.0), roundi(gp.z * 10.0)))
	if n is Soldier:
		h = hash([h, (n as Soldier).coat.to_html()])
	return absi(h)


## Aynı tipte birden çok aday: kişinin tohumundan seçim. son_aday: bu seçimin öbür adayları (g_deri_cesit.gd komşusuna bakıp değiştirir)
static var son_aday: Array = []

static func _sec(n: Node3D, adaylar: Array) -> String:
	var var_olan: Array = []
	for a in adaylar:
		var g := guncel(str(a))
		if var_mi(g):
			var_olan.append(g)
	if _konusan(n):
		var yuzlu := var_olan.filter(func(a): return not a in YUZSUZ)
		if not yuzlu.is_empty():
			var_olan = yuzlu
	son_aday = var_olan
	if var_olan.is_empty():
		return ""
	return var_olan[tohum(n) % var_olan.size()]


## Figüran ton çeşidi (aynı modelin kopyaları yan yana tıpatıp durmasın): dokunun üstüne hafif renk çarpanı.
## 0 her zaman nötr; kalabalıkta da aynı tablo kullanılır.
const TONLAR := [Color(1, 1, 1), Color(0.9, 0.88, 0.86), Color(1.0, 0.94, 0.88), Color(0.88, 0.91, 0.96),
	Color(0.95, 0.95, 0.9), Color(0.82, 0.8, 0.78)]


static func ton(sayi: int) -> int:
	return absi(sayi / 7) % TONLAR.size()
