extends RefCounted
## KURULUM PAYI (ortak parça): oyun sürerken arkadan kurulan işler (arazi ayrıntısı, ordugâh, mahalle, sokak eşyası…) karenin AYNI payını bölüşür.
## Eskiden her parçanın kendi 4-9 ms'si vardı; şehirde dördü aynı kareye düşünce kare 20 ms'den çok uzuyor, oyun kasıyordu.
##   const KurPayi := preload("res://scripts/veri/kur_payi.gd")
##   var us := KurPayi.al("ordugah", 6000)      # bu karede bana düşen süre; 0: bu kare sıra başkasında
##   var t0 := Time.get_ticks_usec()
##   … en çok us kadar iş …
##   KurPayi.ver(Time.get_ticks_usec() - t0)
## Kimse aç kalmaz: BEKLE karedir pay alamayana en az AZ_US verilir. İşi olmayan `al` çağırmaz.

const TOPLAM_US := 6000
const AZ_US := 1200
const BEKLE := 3

static var _kare := -1
static var _harcanan := 0
static var _ac := {}      # ad → kaç karedir pay alamadı


static func al(ad: String, istek_us: int) -> int:
	var k := Engine.get_process_frames()
	if k != _kare:
		_kare = k
		_harcanan = 0
	var kal := TOPLAM_US - _harcanan
	if kal < AZ_US:
		_ac[ad] = int(_ac.get(ad, 0)) + 1
		if int(_ac[ad]) < BEKLE:
			return 0
		kal = AZ_US
	_ac[ad] = 0
	return mini(istek_us, kal)


static func ver(us: int) -> void:
	_harcanan += us
