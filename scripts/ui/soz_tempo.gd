extends RefCounted
## Sözler arasındaki ara. Eskiden her sözden sonra aynı 0,35 sn bekleniyordu: konuşma metronom gibiydi (gerçek hızda
## oynanmış 519 replik arasında kulağa gelen boşluk ortanca 0,65 sn; insanda 0,2). Ara artık sıradaki söze göre
## seçilir ve onun başında beklenir (Hud.say). Bölüm betiklerinde bir şey değişmez; özel es gereken söz ES tablosuna yazılır.
##   const SozTempo := preload("res://scripts/ui/soz_tempo.gd")
##   SozTempo.ara("SPK_VLAD", "D17E_V_POL", "SPK_TOLGA", "D17E_T_POL_2") -> sn

## SOZTEMPO0=1: eskisi (her sözden sonra aynı 0,35 sn)
static var ACIK := not OS.has_environment("SOZTEMPO0")

## Sözden ÖNCEKİ es (sn), türün önüne geçer: esprinin vuruşu, düşünüp cevap verme. Çoğu eskiden sesin sonundaki sessizlikten
## şans eseri doğuyordu; sesler kırpılınca kaybolmasın diye tek tek okunup buraya yazıldı.
const ES := {
	"D8Y_NIKO_BYE": 0.9,      # "Bir gün sana bir poliçe yapacağım." ... "Yapma."
	"D17E_V_POL_3": 0.7,      # "Hayır, poliçe." ... "Kazık."
	"BUR_FG_NAP_4": 0.6,      # "Ben... okumadım." ... "Belli."
	"D17_TR_02": 0.8,         # "Kano yaptım. Bir kere. Göletteydi." ... "Coco önden gidecek"
	"D4A_HU_FEZ_1": 0.5,      # "Haliç'ten bir hediye. Yedeğim." ... "Kırmızı külah!"
	"D4A_ITEM_TAPE_3": 0.6,   # "Her şey." ... "Beni bağlama."
	"D17E_M_BRUTUS_2": 0.7,   # "Efendim?" ... "Hiç. Git, ben gelirim."
	"D17E_G_FLAT": 0.5,       # "Bîrûnî ölçtü!" ... "Sen kimi okudun?"
	"D2_H_04": 0.5,           # "Tepeden... bir gemi geliyor." ... "Gemi mi? Yokuşta mı?"
	"D43O_N_HAND": 0.5,       # "Çekin elinizi." ... "Çekiyorum. Ama bunu tutanağa yazıyorum."
	"D10B_U_CAST_GOOD": 0.6,  # "Macarca bilmiyorum ama o cümleyi anladım."
	"D8Y_T_WARN_3": 0.6,      # "Atmadım. Kayda geçsin." ... "İki taraf da bana nişan aldı."
	"D1P_H_06": 0.6,          # "Dokuzda poliçe toplantım var..." ... "Sabah dokuz... Ne kadar da göreceli bir kavram."
	"D4B_N_ISTANBUL": 0.5,    # "burası İstanbul'un neresi?" ... "İs-tin-polin?"
	"D17E_R_KEB": 0.4,        # "biraz soğan, ateş…" yarıda kesilmez, havada kalır
	# Espri değil, ağırlık: gerilim, bakıp anlama, kapanış
	"D10A_F_2": 1.1,          # "Kimse nefes almıyor. Ben de." ... "Kısa. Açık."
	"D43O_F_END_BAD": 0.9,    # "Kellesi için emir verin." ... "Zincire vurun."
	"D19_P_TEZKIRE": 0.8,     # feneri tutup bakar: "Hünkârın tuğrası..."
	"D15_G_PYJAMA_2": 0.8,    # "Radyoda ne çalıyor?" ... "1977. O düğünün şarkısı."
	"D13_T_ALONE_2": 1.0,     # cevap gelmez: "Radyo hâlâ açık." ... "Servis saati geçmiş."
	"D25_N_END": 0.9,
	"D23_N_END_TRUE": 0.7,
	"D17_N_END_ANY": 0.5,
	"D36_G_ORDER": 0.6,
	"D32O_H_GO": 0.6,
	"D4B_H_02": 0.6,
}

## Bölümün iki sözün arasına kendi koyduğu es (sabit bekleme): eskiden üstüne her sözün 0,35 sn'si de biniyordu. O esler
## kısalmasın diye bu sözlerden önce BOLUM_PAY daha beklenir. Yeni es buraya değil ES'e yazılır.
const BOLUM_ESI := ["D31O_T_END", "D4B_N_HAT", "D15_O_IDK_2", "D15_G_T3_2", "D26_N_AYA", "D10B_F_B3_1", "D10G_C_VENICE",
	"D44B_Y_BUCKET_KID", "D44B_Y_02", "D9_T_THEO_YES", "D12B_K_END"]
const BOLUM_PAY := 0.29

const SON_PAY := 0.35         # son sözün bitişi ile kararma ya da kart arasında en az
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
