extends RefCounted
## G25 eşleme: kişi (Person / Soldier / Hikmet) → kadro modeli (assets/models/g/kadro/<ad>.glb).
## Sıra: konuşan metası ("spk") > tasarlanmış yüz (Person.face_id) > başlık/kaftan/taraf (genel tip).
## Boş dönüş: model yok, kişi bugünkü yordamsal bebekle kalır (GDeri uyarı satırı yazar).
## Tablo elle, karelere bakılarak kuruldu (docs/_kanit_karakter25/rapor.md "Eşleme tablosu"). Yanlış tarafa/döneme düşen
## model HATA sayılır: belirsiz kişi (başlıksız sivil, sarıklı figüran) eski bebekte kalır.

const KATALOG := "res://assets/models/g/kadro/kadro_katalog.json"

## Adlı konuşanlar: spk → model. Modeli henüz gelmemiş adlılar "" (eski bebek; genel tipe DÜŞMEZ: Hasan sıradan
## yeniçeriyle aynı Soldier.new(...,"bork") ile kurulur, yeniçeri modeli giymemeli).
const SPK_AD := {
	"SPK_EMPEROR": "imparator", "SPK_GIUST": "giustiniani", "SPK_PASHA": "halil", "SPK_HALIL": "halil",
	"SPK_ISIDORE": "isidoros", "SPK_LUTFI": "lutfi", "SPK_NIHAT": "nihat", "SPK_MUFIDE": "saniye",
	"SPK_NOTARAS": "notaras", "SPK_THEODOROS": "theodoros", "SPK_TOLGA": "tolga", "SPK_URBAN": "urban",
	"SPK_ZAGANOS": "zaganos", "SPK_LEON": "leon", "SPK_COWORKER_B": "ece", "SPK_BAILO": "minotto",
	"SPK_BALTA": "baltaoglu", "SPK_AKSEMSEDDIN": "aksemseddin", "SPK_SARUCA": "topcubasi",
	# Kukuletalı adam (Çandarlı kılık değiştirmiş): Halil modeli kocaman sarıklı, kılıkla çelişir
	"SPK_CANDARLI": "",
}
## Genel konuşanlar: adı olmayan figüran; model başlık/taraftan çözülür.
const SPK_GENEL := ["SPK_SOLDIER", "SPK_AZAP", "SPK_AZAPBASI", "SPK_HIZIR_TAG", "SPK_CAVUS", "SPK_JANISSARY",
	"SPK_DEFENDER", "SPK_CITY_GUARD", "SPK_PATROL", "SPK_LOOKOUT", "SPK_GENOESE", "SPK_HERALD", "SPK_VOLUNTEER",
	"SPK_TOWNSMAN", "SPK_WOMAN_BYZ", "SPK_PORTER", "SPK_WORKER", "SPK_SUTLER", "SPK_MINER", "SPK_NOVOMINER",
	"SPK_ROWER", "SPK_SAILOR", "SPK_SAILOR2", "SPK_MASON", "SPK_USTA", "SPK_TOPCU", "SPK_PRIEST", "SPK_MONK",
	"SPK_STREET_MONK", "SPK_DERVISH", "SPK_CAMELEER", "SPK_DROVER", "SPK_RIDER", "SPK_WITNESS", "SPK_GUARDS"]
## Tasarlanmış yüz (CharKit.FACES) → model; koşul: o kişinin bu modelin giysisiyle göründüğü başlıklar ([] = hepsi)
const YUZ := {
	"emperor": ["imparator", ["kamelaukion", "stemma"]],
	"giustiniani": ["giustiniani", []],
	"urban": ["urban", []],
	"lutfi": ["lutfi", []],
	"cardinal": ["isidoros", ["galero"]],
	"candarli": ["halil", ["vizier", "turban"]],
	"nihat": ["nihat", ["fedora"]],
	# Tolga modeli 1453 kılığıdır (fes + redingot): yalnız fesli, pijamasız, koyu ceketli Tolga
	"tolga": ["tolga", ["fez"]],
	# Model sahibinin isteğiyle yeniden çiziliyor (Faz B): eski bebek
	"fatih": ["", []], "kadri": ["", []], "niko": ["", []],
}
## Genel tipler: başlık → aday modeller (konumdan tohumla deterministik seçim). Yalnız 1453 askerî/din başlıkları:
## başlıksız ya da sarıklı sivil hangi dönemden/taraftan olduğu kişinin kendisinden okunamadığı için eski bebekte kalır.
const SOLDIER_SAPKA := {
	"bork": ["asker_yeniceri"], "azap": ["azap"], "turban": ["azap"], "helmet": ["sipahi"], "helm": ["biz_mizrakci"],
}
const PERSON_SAPKA := {
	"bork": ["asker_yeniceri"], "azap": ["azap"], "helmet": ["sipahi"], "cicak": ["sipahi"],
	"helm": ["biz_mizrakci", "biz_mizrakci", "biz_muhafiz"], "priest": ["biz_papaz"],
}

static var _katalog: Dictionary = {}


static func katalog() -> Dictionary:
	if _katalog.is_empty() and FileAccess.file_exists(KATALOG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(KATALOG))
		if d is Dictionary:
			_katalog = d
	return _katalog


static func var_mi(ad: String) -> bool:
	return ad != "" and katalog().has(ad) and ResourceLoader.exists("res://assets/models/g/kadro/%s.glb" % ad)


## Kişinin modeli ("" yok) ve gerekçesi: [ad, neden]
static func coz(n: Node3D) -> Array:
	var spk := str(n.get_meta("spk", "")) if n.has_meta("spk") else ""
	var p: Dictionary = n.get("gderi_p") if n is Person and n.get("gderi_p") is Dictionary else {}
	if bool(p.get("child", false)):
		return ["", "child"]
	if spk != "" and not spk in SPK_GENEL:
		var ad := str(SPK_AD.get(spk, ""))
		if ad == "tolga" and not _tolga_kilik(n, p):
			return ["", "spk=%s kılık" % spk]
		return [ad if var_mi(ad) else "", "spk=" + spk]
	if n is Person:
		var fid := str((n as Person).face_id)
		var hat := str((n as Person).hat)
		if fid != "" and YUZ.has(fid):
			var y: Array = YUZ[fid]
			var sapkalar: Array = y[1]
			if not sapkalar.is_empty() and not hat in sapkalar:
				return ["", "face=%s hat=%s" % [fid, hat]]
			if fid == "tolga" and not _tolga_kilik(n, p):
				return ["", "face=tolga kılık"]
			return [str(y[0]) if var_mi(str(y[0])) else "", "face=" + fid]
		if fid != "":
			return ["", "face=" + fid]
		# Kamelaukion çok kişide (saray memuru, ressam, rahip): yalnız siyah cüppeli olan Ortodoks rahip
		if hat == "kamelaukion" and (n as Person).robe.a > 0.0 and (n as Person).robe.v < 0.2:
			return [_sec(n, ["biz_papaz"]), "hat=kamelaukion+kara cüppe"]
		if PERSON_SAPKA.has(hat):
			return [_sec(n, PERSON_SAPKA[hat]), "hat=" + hat]
		return ["", "hat=" + hat]
	if n is Soldier:
		var sh := str((n as Soldier).hat)
		if SOLDIER_SAPKA.has(sh):
			return [_sec(n, SOLDIER_SAPKA[sh]), "soldier hat=" + sh]
		return ["", "soldier hat=" + sh]
	return ["", n.get_class()]


static func _tolga_kilik(n: Node3D, p: Dictionary) -> bool:
	if not n is Person:
		return false
	var pr := n as Person
	return pr.hat == "fez" and not pr.pyjama and pr.robe.a <= 0.0 and pr.apron.a <= 0.0 \
		and pr.coat.is_equal_approx(Color("23262d"))


## Aynı tipte birden çok aday: kişinin doğduğu konumdan tohum (aynı sahne her açılışta aynı)
static func _sec(n: Node3D, adaylar: Array) -> String:
	var var_olan: Array = []
	for a in adaylar:
		if var_mi(str(a)):
			var_olan.append(str(a))
	if var_olan.is_empty():
		return ""
	var gp := n.global_position if n.is_inside_tree() else n.position
	var h := absi(hash(Vector3i(roundi(gp.x * 10.0), roundi(gp.y * 10.0), roundi(gp.z * 10.0))))
	return var_olan[h % var_olan.size()]
