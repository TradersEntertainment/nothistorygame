# F3 — Lağım: Bizans'ın ve Osmanlı'nın yeraltı tünelleri, karşı lağım odası, sorgu odası

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453). Oyuncu 10L'de Novo Brdo'lu madencilerle surun altına kazar; 21'de karşı lağımla onları karşılar; 21o'da aynı tüneli Osmanlı tarafından oynar.

## Neden
Envanterde (E41) puanı en düşük aile: iki kör eleştirmen tünele 3/3, karşı lağım odasına 2,5/2,5 verdi. Bugünkü kareler `docs/_kanit_envanter41/sayfa_lagim.jpg`. Bugün: düz kahverengi levha duvar, altı kenarlı silindir direk, kutu kiriş; kazı yüzü sıva desenli kutu; masadaki yiyecek tanınmaz kutular; tavanda üçgen açıklık. 21o'da toprak tünel iri kesme taşla kaplı; girişteki iki konuşma (toplam 40 saniye) **simsiyah boşlukta** geçiyor: karanlık kalsın ama kuyu ağzından süzülen ışık, ıslak toprak ve ağaç dikme seçilsin. Dar ve kapalı bir yer: az parçayla film karesi olur, dört bölüm birden düzelir. **Baskı, nem, karanlık ve tek mum** hissi bu bölümlerin bütün derdi.

**Geçme notu:** aşağıdaki **yedi karenin hepsi iki taze kör Opus 5.6 eleştirmenden ≥ 8/10** (10 = yüksek bütçeli canlandırma filmi karesi; 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz). Her tura yeni eleştirmen, yalnız tam boy kareye bakar, sürümü bilmez. Aynı kusur iki tur üst üste yazılırsa ayarı bırak, o parçayı sıfırdan kur.

## Taban
Dalın `wip/f3-lagim` (tek dalın); tabanını ana oturum verir. Önce hazır olanı kullan:
- Pişmiş ışıklı iç mekân hattı (yalnız oku, `git show origin/wip/buro-atolye:<yol>`): `scripts/level/mekan_model.gd`, `docs/_ajan/blender/{buro,garaj}/` (`malz.py`, `pisir.py`, `hepsini_pisir.sh`), kare aracı `tests/_cevre/*_kare.gd`, küçük proje kalıbı. **Dikkat:** burada oyuncunun mumu hareketlidir; duvar kandilleri pişer, mum gerçek zamanlı kalır.
- Toprak, kalas, çuval, fıçı: `wip/batarya40` `docs/_ajan/blender/batarya/`, `scripts/world/ist/batarya_kit.gd`.
- Oyundaki modeller: `assets/models/g/lagim/` (`lagim_destek_cercevesi`, `lagim_kazma_kurek`, `lagim_toprak_sepeti`, `lagim_su_kovasi`, `lagim_kandil_nisi`, `lagim_havalandirma_korugu`, `lagim_barut_odasi`), `duvar_kandili2`. 10L ve 21 bunları hiç kullanmıyor.

## Yapılacaklar
1. **Tünel dilimi** (tek kit, üç bölüm): kazma izli killi toprak, gömülü taş ve kök, damlayan su, çökük köşeler; tavan kalas ve sıkıştırma takozu; iç kesit düzgün kutu değil, yüksekliği ve eni ±10 cm oynar. En az dört dilim, dönüp ayna olur; ek yeri görünmez. Zemin: tahta yürüme yolu, çamur, su birikintisi, talaş, dökülmüş toprak.
2. **Destek çerçevesi:** kabuklu meşe dikme, geçme başlık, takoz, çivi; **`scale.y` 0,05 → 1 ile yerden kalkar**, bu yüzden kökü y 0'da tek parça. Yeni takılan ile eskisi ayrı okunur.
3. **Kazı yüzü:** kazıldıkça geri çekilen ıslak toprak ve taş yüz, kazma izi, dibinde moloz; ışığı mumdan alır. 10L'de üç adımda bir çatlak artar (`_unsupported` 1/2) — yalnız görüntü.
4. **Giriş kuyusu:** düz sarı ışık kutusu (`Props.box … 0,8`) yerine gerçek ışık hüzmesi ve toz, ağaç kaplama, merdiven, makara, sepet, ip.
5. **Karşı lağım odası** (10L sonu) ve 21'in **sorgu odası:** taş temel ve toprak, tonoz payandası, su kapları (Grant'in titreyen kapları), harita, kandil, ip, tabure; masadaki yemek tanınır olsun; masa üstü ışıkta sarıya patlamasın.
6. **21'in Osmanlı lağımı** (6 m, yüz açılınca görünür): aynı kitin Osmanlı kademesi, barut fıçıları, kandil.
7. **Yan duvar yarığı** (21o baskını) ve çökme/su sahneleri aynı dilde. `props.gd:84-96` ters kabuk çizgisini kullanma: köşeli parçada parçalanıyor.

### Sözleşme (değişmez; metre, kazı yönü −z)
- **10L** (`scripts/chapter10l.gd` `_build` 80, `_add_segment`, `_add_support`): SEG 2,0, GOAL 6; iç kesit 2,3 en × 2,4 boy; duvar x ±1,3 (0,3 kalın), taban y 0, tavan altı 2,4; kuyu 3×3×4 (z −1…3, arka duvar z 3); dikme x ±1,05, başlık y 2,35; yüz z = −(ilerleme+1)·2 − 0,2; karşı oda merkezi (0;0;−15,6), 5×3×5; oda ışığı (0;2,4;−15,4). Dilimler oyun sırasında `_add_segment` ile **tek tek** eklenir: kurulum ≤ 4 ms.
- **21o** (`chapter21o.gd` `_build` 66, `_segment` 128, `_support`): SEG 2,5, dokuz dilim, duvar x ±1,2 (0,2 kalın), tavan altı 2,2; kandil (0,93;1,62), çift dilimlerde; kuyu z 0…4; destek yığını (1;·;2,4), etkileşim `supports` 1,2³; yüz z = −2,5·(kazı+1) − 0,2.
- **21** (`chapter21.gd` `_build_tunnel` 162, `_build_capture_room` 573): TUN (60;−30;0), boy 16 (+6), kesit 21o gibi, çerçeve her 2,5 m, dört kandil z −1,5/−5,5/−9,5/−13,5; Osmanlı lağımı merkezi z −19,4, 2,4×2,4×6; sorgu odası CAP (60;−30;40), 7×2,8×7, masa (1,6;0,78;0,4) 1,6×0,9, direk (−0,6;·;−1,25), tabure (−0,6;0,225;−0,95), kapı (−1,8;·;−3,22).
- Üçünde de `face` etkileşimi 2×2×0,8 yüzün 0,5 m önünde, `_face`/`face` düğümü hareket eder. Bütün çarpışma kutuları, kişilerin yeri, replik, ses, mum süresi ve denge aynen. Karanlık oynanışı bozmaz: yüz ve destek noktası bugünkünden koyu okunmaz.
- Yeni kod `scripts/level/lagim_kit.gd` (`class_name` yok, `preload`); eski işlevlerde yalnız çağrı. Model yoksa eski hâl kurulur.

## Kare aracı ve yedi kare
`tests/_cevre/lagim_kare.{gd,tscn}`; göz y 1,62, fov 72, 1600×900. İlk iş bugünkü yedi kare + başlangıç notu.
1. `giris` 10L (−0,2;2,55) → (1,6;1,1;−1,5) · 2. `tunel` 10L, dört dilim açık (0;−1) → (0;1,2;−9) · 3. `yuz` 10L, yüzün 1,6 m önü · 4. `karsi` 10L (0;−12,6) → (0;1,4;−17) · 5. `masa` 10L (0;−12,6) → (0;0,8;−13,5) · 6. `osmanli` 21o (0;−4) → (0,9;1,4;−9) · 7. `sorgu` 21 CAP + (2,6;2,4) → CAP + (−0,6;1,1;−1).

## Denetim ve bütçe
- Bugün 10L'de 420–570 çizim, 86–138 bin üçgen. Hedef: tünel ≤ 250 çizim, ≤ 200 bin üçgen; paket ≤ 25 MB. Hiçbir karede bugünkünden çok çizim yok.
- Her gönderimden önce: PARSECHECK PASS; 10l (`=collapse`, `=retreat`, `=leb`), 21 (`=fight`, `=captive`), 21o (`=ear`), 9 (`=lagim`) `--autotest` PASS, SCRIPT ERROR 0, VISAUDIT/KAVRAMAAUDIT/ESYAAUDIT 0.
- Godot 4.4.1; ilk iş `--headless --import` (`assets/audio/voice` için geçici `.gdignore`, KAYDETME). Blender: `pip install bpy==5.3.1 numpy scipy pillow`. ALBEDO/EMISSION'a doğrusal değer yazma.

## Yasaklar
PR, `main`, başka dal, mstrbought'a yazmak, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, ücretli hizmet, hazır model/fotoğraf; `*.import` (kendi eklediğin modelinki hariç), `_Color_*.jpg`, izlenmeyen `.uid` kaydetmek; **denetim gevşetmek ya da susturmak**; KUTU (ilkel kutu/prizma/silindir görünen herhangi bir şey); havada duran herhangi bir şey; görsel indirim; ikinci bir görsel dil. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).

## Teslim
Her doğrulanmış adımda kaydet ve gönder. `docs/_kanit_f3/durum.md` (ilk satır `# F3 durum: SÜRÜYOR` / `BİTTİ`; her adımda UTC saat, ne bitti, puanlar, hâlâ kötü olan); kareler `docs/_kanit_f3/kare/turN/`; `rapor.md` (ölçüler, puan tablosu, dürüst "hâlâ kötü"); kaynak betikler `docs/_ajan/blender/lagim/`. Sahte ölçüm yazma; kötüyse kötü yaz.
