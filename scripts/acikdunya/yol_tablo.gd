extends RefCounted
## AÇIK DÜNYA · YOLUN TABLOSU. Yalnız veri. Bir satır = "M bitince N'e oyuncu kendisi gider" (PLAN.md 4.2). Satır yoksa o geçiş
## bugünkü gibidir (kâğıt, kararma, şema, yükleme). Her paket kendi satırlarını ayrı dosyada tutar: yol_satir_p3.gd, _p5, _p6,
## _p7, _p8; içinde `const SATIR := [ {…}, … ]`. Dosya yoksa atlanır, bir satır silinince yalnız o geçiş eski hâline döner.
##
## SATIR: "id" "43o>25" · "m" "chapter43o" · "sonuc" [] (boş: hepsi; ["43O.1"]) · "n" "chapter25" · "bitis" [ay günü, ay, saat]
##   "durak" {"tur": "cadir"|"ates"|"kapi"|"tekne"|"buro"|"kisi"|"yok"|"lagim" (kuyu ağzı, "agiz"), "yer": Vector3, "yon": yaw, "r": 2.2}   yerler DÜNYA konumu
##       "yon": çadırda kapının baktığı yön, kapıda (ev) içeri bakış, ateşte oturanın baktığı yön
##   "emanet" "camp" (dünya ayakta) | "" (tam kurulum) · "cikis" {"yer", "yon"} N'de uyandığı yer
##       "cikis" yoksa ("kart": "cikis" ile): kapalı yerde açılan bölüm (lağım, arşiv, otağ) oyuncuyu kendi yerine kendi koyar
##   "ortu" yoksa örtü (dünya ayakta ya da kurulum ≤ 30 sn) · "perde": N daha uzun kuruluyor; oyuncu durağa yürür, uyur ya da bekler,
##       ekran kararır, olağan yükleme ekranı geçer ve N bugünkü gibi açılır ("cikis", "varis" istemez) · "girdap": Büro kapısı
##   "yoldas" {"kim": M'deki değişkenin adı, "hiz", "yan", "bayrak"} durağa önden götüren kişi (yol.gd _yoldas_kur); içerikte "iz" olmalı
##   "varis" {"yer", "r": 3.0, "kart": "varis"|"cikis", "in": {"yer", "r": 6.0}}   "in": at burada bırakılır, kalanı yürünür (atın
##       sığmadığı iş alanı); yoksa görevin 7 m önünde inilir · "cikis": başlık hemen yazar, bölümün kendi yürüyüşü oynanır
##   "kip" "yaya" · "icerik" ["yan_is", "karsilasma"] · "yazi_m", "yazi_n" hedef yazısının anahtarı ("A|B": A tabloya girene
##   dek B), "yazi_bas" (kart "cikis"ken: bölüm kendi hedefini açana dek duran yazı) · "yer_kurali" {} aranan Tolga'nın yolunda (yer_kurali.gd ops) · "ek" {} ortulu_gecis'e
##   "hazirla" [["_islev", değer…]] N'nin kart sonrası çağırdığı kurucular: yoldaki oyuncu görevin yerini hazır görür
##   "kapi" ["kopru"] N'nin kendi kurduğu, yol ağında kapalı duran geçit: altın iz oradan geçsin
##   "engel" [[orta, boy]…] görevin başında duran büyük eşya (sedye) yoldayken katıdır: oyuncu içinden geçip içinde durmaz
const DOSYALAR := ["yol_satir_p3.gd", "yol_satir_p5.gd", "yol_satir_p6.gd", "yol_satir_p7.gd", "yol_satir_p8.gd"]

static var _hepsi: Array = []
static var _okundu := false


static func satirlar() -> Array:
	if not _okundu:
		_okundu = true
		for d: String in DOSYALAR:
			var yol := "res://scripts/acikdunya/" + d
			if not ResourceLoader.exists(yol):
				continue
			var g := load(yol) as GDScript
			var t: Variant = g.get_script_constant_map().get("SATIR", []) if g else []
			if t is Array:
				_hepsi.append_array((t as Array).duplicate(true))      # const dizi salt okunurdur; yol yerleri zemine oturtur
	return _hepsi


## Belgeden (Kum Havuzu) ya da başka oyundan satır ekler; aynı kimlik varsa yerine geçer. Alanlar yukarıdaki gibidir
static func ekle(s: Dictionary) -> void:
	var l := satirlar()
	for i in l.size():
		if String(l[i].get("id", "")) == String(s.get("id", "")):
			l[i] = s.duplicate(true)
			return
	l.append(s.duplicate(true))


## Denemeler kendi satırını verir (dosyadakilerin yerine); [] tabloyu boşaltır
static func deneme(liste: Array) -> void:
	_okundu = true
	_hepsi = liste.duplicate(true)


## n verilirse yalnız o bölüme götüren satır (aynı sonuç iki ayrı bölüme gidebilir: 11.2 → 12, 12b ya da 13)
static func bul(m: String, sonuc: String, n := "") -> Dictionary:
	var ad := m.get_file().get_basename()
	var hedef := n.get_file().get_basename()
	for s: Dictionary in satirlar():
		if String(s.get("m", "")) != ad or (hedef != "" and String(s.get("n", "")) != hedef):
			continue
		var so: Array = s.get("sonuc", [])
		if so.is_empty() or sonuc in so:
			return s
	return {}


static func n_icin(n: String) -> Dictionary:
	var ad := n.get_file().get_basename()
	for s: Dictionary in satirlar():
		if String(s.get("n", "")) == ad:
			return s
	return {}


static func kimlik(id: String) -> Dictionary:
	for s: Dictionary in satirlar():
		if String(s.get("id", "")) == id:
			return s
	return {}
