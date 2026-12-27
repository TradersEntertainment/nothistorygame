# KUMAŞ 43 · giysinin içinden çıkan bacak ve içlik (ana oturum, 23 Aralık 08:45 UTC)

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453).

## Kusur
20o'da Urban'ın deri önlüğünün önünde köşeli, kapkara bir delik var; adım attıkça büyüyor (`onluk.jpg`: solda eski görünüş, ortada bugün, sağda akşam). Büyük olasılıkla koyu pantolonun üçgenleri önlüğün önüne çıkıyor; önce bunu kanıtla (pantolon mu, önlüğün astarı mı, delik mi). Aynı kusur öbür etekli ve önlüklü kişilerde de olabilir. Sahibinin en eski kuralı: iç içe geçen hiçbir şey olmayacak.

## İş
1. **Ölçü aracı** (`tests/_kumas43/`): kadrodaki bütün modelleri (`assets/models/g/kadro/`, 158) oyunun kendi giydirmesiyle (`Person` + `g_deri.gd`) boşta, konuşurken, yürürken, koşarken, çömelirken ve otururken adım adım gezer; her adımda giysinin (etek, önlük, kaftan) dış yüzünden dışarı çıkan bacak/pantolon/içlik alanını ölçer. Ölçü: deri + kaplanmış köşelerle üçgen kesişimi ya da sekiz yönden iki renkli boyama (iç katman saf kırmızı, dış katman saf yeşil; kırmızı görünen piksel). Model × hareket tablosu, en kötü 20'nin karesi.
2. **Kök düzeltme**, en kötüden başlayarak: giysi köşesinin ağırlığı altındaki bacakla aynı yöne gitsin (`tools/model/etek_agirlik.py`, `tools/model/kumas_sarkit.py` var; önce oku), ya da giysi altında hiç görünmeyen bacak üçgenleri atılsın (hiçbir pozda görünmediği kanıtlanırsa). Yüz, el, ayak, doku ve siluet değişmez.
3. **Kalabalık pişirmesi** aynı ağları kullanır: `g_deri_pisir.gd` önbellek tuzu katalogdaki `bayt`; model değişince `kadro_katalog.json`'da güncelle.
4. Her değişen model için önce/sonra: önden, 3/4, yandan; ayakta ve adımda.

## Bitti sayılır
- Tablo: 158 modelin bütün hareketlerinde dışarı çıkan alan 0 (ya da gövde boyunun ≤ %0,1'i, tek karede bile göze batmaz; istisna adıyla yazılır).
- En kötü 20 modelin adım karesi iki taze kör eleştirmenden "giysiden geçen bir şey yok" ve ≥ 8.
- PARSECHECK PASS (`ortak=6`); 20o, 28o, 10a, 13:city, 26, 17, 3 PASS, SCRIPT ERROR 0, VISAUDIT/KAVRAMAAUDIT 0.

## Sınır
- Taban `wip/birlesik42` (b71fb4a97). Dalın yalnız `wip/kumas43`. Bu dosyalara dokunma (başka ekiplerde): `g_deri_yuz*.gd`, `rig.gd`, `kavrama.gd`, `g_ayak.gd`, `chapter*.gd`. `g_deri.gd` gerekiyorsa yalnız giysi bölümünde, küçük ve bayraklı (`GDERI_KUMAS0=1` eskisi).
- Ağız ekibi kadro GLB'lerinden yedisini değiştiriyor olabilir (fatih, nihat2, hikmet, tolga2, theodoros, imparator, giustiniani2): bunlarda düzeltmeyi GLB'ye değil, araca (aynı girdiye uygulanır betik) yaz.
- Dokusu olmayan ya da hazır olmayan klon yok: ortam için `docs/_ajan/gorev/ORTAK_DEVAM.md`.
- Durum satırı: `docs/_kanit_kumas43/durum.md`.
