extends RefCounted
## KİŞİYE ÖZGÜ EVRE (ortak parça): salınım, soluk, göz kırpma gibi "herkes aynı anda oynamasın" payları düğümün kimliğinden, adından ve saatten
## geliyordu. Oyunda yaşayan kişide sakıncası yok; ama DİSKE PİŞEN figür her pişmede birkaç mm başka çıkıyordu (önbelleğin doğru olduğu
## sınanamıyor, iki oyuncu iki ayrı kalabalık görüyordu). Pişirirken paylar figürün ANAHTARINDAN gelir: aynı anahtar, aynı ağ.
## Kapsam: evre, rastgele pay, saat, "kaçıncı kişi" sayacı (person.gd, soldier.gd), komşuya göre boy (g_deri_cesit.gd)
##   Evre.no(dugum)       kişinin sayısı (get_instance_id yerine)        Evre.saat()    saniye (Time.get_ticks_msec yerine)
##   Evre.pay(uretec)     0-1 arası pay (üreteç yerine)
##   var d := Evre.basla(anahtar) … kişi kurulur, pozu okunur … Evre.bitir(d)      # Crowd.ottoman, byzantine, civilian

static var _sabit := -1
static var _kapali := OS.has_environment("EVRE0")      # deneme: eski hâl (boş önbellekle kullanılır)


static func no(n: Object) -> int:
	return _sabit if _sabit >= 0 else n.get_instance_id()


static func saat() -> float:
	return 0.0 if _sabit >= 0 else Time.get_ticks_msec() * 0.001


static func pay(r: RandomNumberGenerator) -> float:
	return float(_sabit % 9973) / 9973.0 if _sabit >= 0 else r.randf()


static func pisiyor() -> bool:
	return _sabit >= 0


## Oyunun rastgele dizisi de (randf) bu süre için anahtardan gelir; dönen değer bitir'e verilir, dizi oradan sürer
static func basla(anahtar: String) -> int:
	if _kapali:
		return -1
	var devam := randi()
	_sabit = hash(anahtar)
	seed(_sabit)
	return devam


static func bitir(devam: int) -> void:
	if devam < 0:
		return
	_sabit = -1
	seed(devam)
