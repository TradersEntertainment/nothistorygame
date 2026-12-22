# GARAJ 2 ek 2 (22 Aralık 23:20 UTC, ana oturum)

Tur 2'nin altı karesine tam boy baktım. `sol` ve `hikmet` çok iyi; yön doğru, üslubu değiştirme. `cephe` taşmasını SOKAK 2 kendi modelinde giderdi (644bc1c6d): kırpma satırına artık gerek yok, birleştirmede de olmayacak.

## Kökü belli olanlar (önce bunlar)
1. **"Çift çizgi" = oyunun eski dış hattı.** `giydir()` şu düğümleri olduğu gibi bırakıyor: `g._needles` (ve `kalsin` işaretliler). Malzemeleri `Props.mat(...)`, onun `next_pass`'i `Props._outline_mat()`: ön yüzü ayıklanmış, normal boyunca **12 mm** büyütülmüş kara kopya. İbre kadranın ancak birkaç mm önünde, o yüzden kopyanın bir yanı kadranın arkasında kalıyor, öbür yanı 4–5 piksel ötede tek başına çizgi olarak görünüyor. Yapılacak: ibreye kendi pişmiş malzemeni ver ya da malzemesini kopyalayıp `next_pass = null` yap (ortak malzemeyi değiştirme, `Props._materials` paylaşılıyor). Garajda kalan **bütün** oyun düğümlerini tara (`next_pass != null` olan görünür ağları günlüğe yaz); hedef 0, oyuncunun eline aldığı eşyalar hariç.
2. **Neon tüpün testere dişi.** Glow açıkken çizim tamponu 1'in üstünü de taşır; MSAA'nın dörtte biri örtülü kenar pikseli bile beyaza kesilir. Küçük deneme sahnesinde ölçtüm: yüzeyin ekran değeri 1 iken kenarın %75'i ara ton, 2 iken %25'i, 5 iken 0. Tüpün ve ışık oluğunun `yayin_guc`'unu ekranda en çok ≈ 1,1–1,3 verecek kadar indir; parlaklık duygusunu zaten hale ve duvara düşen ışık veriyor. Aynı ölçü çekirdeğin kenarı ve halkadaki ışık şeridi için de geçerli. (Ortak `mekan_model.gd`'ye bir şey eklemiyorum: büroda denedim, orada fark etmedi.)
3. **Halka cıvatalarının çevresindeki kareli kırıntı** kabartma dokusunda: cıvatanın yüksek modelden pişen normali, düşük modelin düz yüzünde bir iki pikselde dönüyor. Cıvata başını düşük modelde gerçek geometri yap (6–8 kenar, 20 üçgen), halkanın yüzünden pişirmeyi o bölgede kapat. Ön halkadaki beyaz/mor lekeler de aynı yerden: geniş düz metalde kabartma ve pürüz titreşimi. Metalin yüzünü sakinleştir, iz ve aşınma yalnız kenarda ve cıvata dibinde olsun.
4. **Baklava sac basılı kesik çizgi gibi** (`panel`, `hikmet`): bütün çizgiler aynı yönde ve beyaz. Gerçeği 25–30 mm'lik mercek biçimli kabartma, sırayla +45° ve −45°; rengi sacla aynı, yalnız üstü sürtünmeden parlak. Beyazı renkten çıkar, kabartma ve pürüzden gelsin.

## Işık
5. **Makinenin arkasındaki duvar:** ortası düz naneye dönüp sıvayı, çatlağı ve kuşağı siliyor. Orada en parlak yer 0,75'i (sRGB) geçmesin; ışığın kendisi duvarda değil havada (hale) olsun. Halkaların duvara düşen yumuşak gölgesi hareketi anlatır: şu an okunmuyor.
6. **Raftaki eşyanın duvara düşen gölgesi somon rengi.** Sıcak duvar lambasının gölgesinde yalnız kırmızı sıva yansıması kalıyor. Gölge soğuk ve nötr olmalı: gölgeye floresanın payı girsin.
7. Raf altı ve sağ alt köşe: ışığı bütün odada artırma. Yerden seken ışığı (açık beton) o köşeye pişmişte ver; koli yüzleri en az 0,18 sRGB kalsın.

## Küçükler
8. Tava zeminde kara delik: gri dökme demir (sRGB 0,16–0,20), ağzında ince parıltı, içinde az yağ yansıması. Altından çıkan turuncu şeyin ne olduğu anlaşılmıyor: ya tanınır yap ya kaldır.
9. Rafa asılı kablo halkaları (sarı, kırmızı) havada duruyor gibi: çengeli ve asıldığı yerdeki ezilmeyi görünür yap, üç eş daire yerine düzensiz sarım.
10. Termos, kolonya, kırmızı çakmak düz renk plastik: oyuncunun eline aldığı eşya olduğu için ağı değişmeyecek, ama garajdaki duran hâline odanın malzemesi (pişmiş ışık, hafif pürüz) verilebilir; elde eski hâli kalır.

Sıra: 1–4 → oyun karesi → iki yeni kör eleştirmen. KARAR 3 geçerli: aynı kusuru iki tur üst üste yazarlarsa ayar değil, parça baştan.
