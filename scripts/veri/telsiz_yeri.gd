extends RefCounted
## TELSİZLE KONUŞANIN YERİ: konuşma kartında, sahnede olmayan (telsizden, uzaktan konuşan) kişinin arkasında görünecek yer.
## Resimler oyunun içinden, o yerde başın önünden geriye bakılarak çekildi (kare, hafif bulanık).
##   const TelsizYeri := preload("res://scripts/veri/telsiz_yeri.gd")
##   var yol := TelsizYeri.resim("SPK_NIHAT")      # "" : yeri bilinmiyor (kart eskisi gibi düz fonlu)
## Yeni konuşmacı ya da yeni yer: DIZIN'e resmi koy, yer() içine satırını yaz. Kişi bölümden bölüme yer değiştiriyorsa sonuçlardan okunur.

const DIZIN := "res://assets/ui/portre/%s.jpg"


static func resim(konusan: String) -> String:
	var ad := yer(konusan)
	var yol := DIZIN % ad
	return yol if ad != "" and ResourceLoader.exists(yol) else ""


static func yer(konusan: String) -> String:
	match konusan:
		"SPK_NIHAT":
			return "nihat_oda"          # Büro'daki odası, zaman penceresinin önü
		"SPK_MUFIDE":
			return "saniye_masa"        # danışma masası, arkasında teşkilat şeması
		"SPK_RIZA":
			return "kostum_depo"
		"SPK_HIKMET":
			# 8.4: makineye bindi, sonraki bölümlerde 1453'ten, Urban'ın dökümhanesinden konuşur (repliklerin _H1453 sürümü)
			return "dokumhane" if GameState._flag_variant("_H1453") else "hikmet_garaj"
		"SPK_TOLGA":
			return _tolga()
	return ""


## Tolga telsizde: oyuncu Hikmet ya da Nihat'ken (3, 5, 8). Yeri, o an söylediği replikle birlikte bir önceki 1453 bölümünün
## sonucundan gelir (D3_T_RADIO_1_HIDE "bir pazar tezgâhının altındayım", _CHAIN "Haliç'in ortasında bir zincire tutunuyorum")
static func _tolga() -> String:
	var agac := Engine.get_main_loop() as SceneTree
	var sahne := agac.current_scene.scene_file_path.get_file().get_basename() if agac and agac.current_scene else ""
	var son: Dictionary = GameState.chapter_outcomes
	match sahne:
		"chapter3":
			return {"2.2": "pazar_gunduz", "2.3": "halic_gunduz"}.get(str(son.get(2, "")), "kiyi_gunduz")
		"chapter5":
			if not str(son.get(4, "")).begins_with("4b"):
				return "ordugah_gece"
			return "hucre_gece" if str(son.get(4, "")) == "4b.3" and not GameState.flags.get("sinerji", false) else "sehir_gece"
		"chapter8":
			return "sehir_gunduz" if str(son.get(6, "")).begins_with("6b") else "ordugah_gunduz"
	return "ordugah_gunduz"
