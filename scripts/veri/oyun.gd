extends RefCounted
## OYUNUN KİMLİĞİ: hangi oyun olduğu ve güncellemesini nereden aldığı. Yeni oyunda yalnız bu dosya değişir.
##   const Oyun := preload("res://scripts/veri/oyun.gd")      Oyun.KIMLIK      Oyun.DEPO
## Güncelleme bildiriminde (guncelleme.json) "oyun" alanı varsa KIMLIK ile aynı olmalı; tutmazsa güncelleme sunulmaz, bir oyun
## öbürünün üstüne inmez. Alan yoksa denetim yoktur (bugüne kadarki bildirimler). KIMLIK yayımlandıktan sonra değiştirilmez.
## DİKKAT: bu denetimden önce yayımlanmış sürümler kimliğe bakmaz; yeni oyun kendi indirme deposunda yayımlanır (DEPO).

const KIMLIK := "gercek-tarih-1453"
const DEPO := "https://github.com/TradersEntertainment/nothistorygamedemo"
const DEGISIKLIK_URL := "https://raw.githubusercontent.com/TradersEntertainment/nothistorygamedemo/main/data/changelog.json"


## Bildirim bu oyunun mu: "oyun" alanı yoksa evet
static func bildirim_bizim(d: Dictionary) -> bool:
	return not d.has("oyun") or (d["oyun"] is String and String(d["oyun"]) == KIMLIK)
