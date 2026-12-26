extends RefCounted
## Sözler arasındaki ara. Eskiden her sözden sonra aynı 0,35 sn bekleniyordu: konuşma metronom gibiydi (gerçek hızda
## oynanmış 519 replik arasında kulağa gelen boşluk ortanca 0,65 sn; insanda 0,2). Ara artık sıradaki söze göre
## seçilir ve onun başında beklenir (Hud.say). Bölüm betiklerinde bir şey değişmez; özel es gereken söz ES tablosuna yazılır.
##   const SozTempo := preload("res://scripts/ui/soz_tempo.gd")
##   SozTempo.ara("SPK_VLAD", "D17E_V_POL", "SPK_TOLGA", "D17E_T_POL_2") -> sn

## Sözden ÖNCEKİ es (sn), türün önüne geçer: esprinin vuruşu, düşünüp cevap verme
const ES := {
	"D8Y_NIKO_BYE": 0.9,
	"D17E_V_POL_3": 0.7,      # "Hayır, poliçe." ... "Kazık."
	"BUR_FG_NAP_4": 0.6,      # "Ben... okumadım." ... "Belli."
}

const SORU := 0.18            # soru -> cevap
const SORU_KISA := 0.10       # soru -> kısa cevap ("Evet." "Yok.")
const HARARET := 0.10         # ünlemle biten söze karşılık
const KARSILIK := 0.22        # düz karşılık
const AYNI := 0.30            # aynı kişi sürdürüyor
const YARIM := 0.05           # yarıda kalan söze öbürü giriyor
const DUSUNUR := 0.45         # "..." ile başlayan söz
const VURUS := 0.45           # uzun sözün ardından tek sözcük (espri vuruşu)


static func _duz(key: String) -> String:
	var tr_o := TranslationServer.get_translation_object("tr")
	var s := String(tr_o.get_message(key)) if tr_o else ""
	if s == "":
		s = TranslationServer.translate(key)
	while true:      # "(Fısıltıyla)" gibi sahne notu konuşulmaz
		var a := s.find("(")
		var b := s.find(")", a)
		if a < 0 or b < 0:
			break
		s = s.substr(0, a) + s.substr(b + 1)
	return s.strip_edges()


## Önceki söz bitince sıradaki sözün sesine dek kulağa gelecek ara (sn)
static func ara(once_kim: String, once_key: String, kim: String, key: String) -> float:
	if ES.has(key):
		return ES[key]
	var o := _duz(once_key)
	var s := _duz(key)
	if o == "" or s == "":
		return KARSILIK
	var sn: float
	var yarim := o.ends_with("...") or o.ends_with("…") or o.ends_with("—") or o.ends_with("-")
	if s.begins_with("...") or s.begins_with("…"):
		sn = DUSUNUR
	elif kim == once_kim:
		sn = AYNI
	elif yarim:
		sn = YARIM
	elif o.length() > 45 and s.length() <= 12 and not s.contains(" "):
		sn = VURUS
	elif o.ends_with("?"):
		sn = SORU_KISA if s.length() <= 18 else SORU
	elif o.ends_with("!"):
		sn = HARARET
	else:
		sn = KARSILIK
	# Hep aynı ara yine metronom olurdu: anahtardan türeyen, her oynayışta aynı kalan küçük oynama (±%25)
	return sn * (0.75 + 0.5 * float(absi(key.hash()) % 1000) / 1000.0)
