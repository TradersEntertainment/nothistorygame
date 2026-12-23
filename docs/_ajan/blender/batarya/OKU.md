# Batarya (B40) Blender kaynakları
Mevzinin bütün parçaları kodla modellenir, Cycles ile tek atlasa pişirilir. bpy 5.3.1, numpy, scipy, pillow, fonttools.

- `batarya.py` siperlik, iskele, bocurgat, halat · `batarya2.py` örme sepetler, torba, kazık, çalı, ok · `batarya3.py` küp, su fıçısı, gülleler, meşale, çit, sehpa, sancak, tahta, örtü, kırıntı · `batarya4.py` döşeme, komşu bataryalar, uzak düzey
- `batarya_yer.py` yerleşimin tek kaynağı (oyunun `scripts/world/ist/batarya_yer.gd`'si ve yerin gölgesi buradan)
- `batarya_zemin.py harita|ao` yerin ağı, iz kabartması, çamur/saman/is maskesi, yer gölgesi
- `kume.py` atlas kümeleri · `pisir.py <küme> <boy> <örnek>` pişirme · `bat_paket.py <küme>… | yer | yerlesim` oyuna taşıma
- `firca_yazi.py` tahtanın fırça yazı tipi · `duman.py` uzak duman öbekleri · `bat_on.py` hızlı önizleme
- Ortak hat (`araz`, `malzeme`, `sahne`, kit) dökümhanenin `devir/blender/toplar` hattından kopyalanıp geliştirildi; `kit`, `malz`, `kucuk_top`, `dev_top`, `bombard`, `esya` orada durur.
- Sıra: `pisir.py bat_iskele 2048 12` · `bat_siperlik 3072` · `bat_depo 2048` · `bat_sepet 3072` · `bat_doseme 2048` · `bat_uzak 1024` → `batarya_zemin.py harita` → `ao` → `bat_paket.py yerlesim yer duman bat_iskele …` → `godot --headless --import`
