extends SiegeField
## İstanbul v2'nin kökü: kurulmamış SiegeField kabuğu (IstBaglama.build), acikdunya/emanet.gd sözleşmesiyle. "emanet"
## kümesinde, anahtarı "v2": şehir, sıradaki bölüm aynı bölgede geçiyorsa (23 → 24) YENİDEN KURULMADAN ona verilir.
## Bölümün kendi yeri (hub: ByzCity) taşınmaz, yeni bölüm onu kurar. class_name YOK: load ile kullanılır.

## Kurulumu süren şehir taşınmaz (filolar ilk karelerde ertelenmiş kurulur)
func emanet_olur() -> bool:
	return IstBaglama.kok == self and IstBaglama.son != null and is_instance_valid(IstBaglama.son) and IstBaglama.son.oturdu()


## ayar: IstBaglama.v2_ayar (bölge, gece, bölünmüş hub, oyun alanları). Biri başkaysa şehir yeniden kurulur
func emanet_uyar(ayar: Dictionary) -> bool:
	return get_meta("v2_ayar", {}) == ayar


func emanet_temizle() -> void:
	if IstBaglama.DEPO.acik:
		IstBaglama.depola(self)
	IstBaglama.birak()
