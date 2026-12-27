# Asker davranışı envanteri (KUM HAVUZU D0, 30 Kasım)

Bugünkü askerler **sahnelenmiş**: her davranış bir bölümün ya da sahnenin kurduğu küçük bir döngü. Emir alan, kendi karar
veren, birbiriyle savaşan bir ordu katmanı yok. Bu belge D2'de (birlik çekirdeği) neyin yeniden kullanılacağını, neyin
yeniden yazılacağını gösterir. Satır sayıları 0.99.131.

## 1. Canlı (tam karakter) davranış döngüleri

| Modül | Dosya (satır) | Ne yapar | Kullanan | D2'de |
|---|---|---|---|---|
| `ReserveLoop` | `scripts/npc/reserve_loop.gd` (147) | Yedekte bekleyen ya da iç surdaki mızraklı: bakınır (gedik, sur, gökteki oklar); ok yağmurunda bölükçe kalkan altına çöker; çavuş bağırır | Garrison | Boşta davranışın ilk takımı: birlik durumu "bekle"de en yakın N tam askere takılır |
| `ArcherLoop` | `scripts/npc/archer_loop.gd` (87) | Surdaki okçu: yayı gerer (Rig "aim"), nişan alır, oku ovaya bırakır (yay çizip saplanır), bekler | Garrison | Görünüş katmanı olarak kalır; atış kararı ve isabet çözücüden gelir |
| `SpearLoop` | `scripts/npc/spear_loop.gd` (199) | Sur yolundaki mızraklı: bakınır, siperden eğilir, merdivendekini dürter | Garrison | Aynı (yakın plan); dürtme sonucu çözücüden |
| `Rout` | `scripts/level/rout.gd` (211) | Bozgun: sur dibinden ordugâha dağınık koşu, kendi hızında, yalpalayarak; arada dönüp bakar, topallayan geride kalır | 30o | Birlik durumu "bozgun"un görünüşü; yol akış alanından |
| `Walker` | `scripts/level/walker.gd` (376) | Bir Person'u yürüyüş noktaları arasında gezdirir; açık çizgili 3–14 m'lik nokta seçer, varınca 1–5 sn durur | 13 dosya | Sivil ve ordugâh lojistiği (D5–D6) |
| `RectNav` | `scripts/level/rect_nav.gd` (102) | Düz zeminde dikdörtgen engellerin çevresinden dolanan yol (görünürlük çizgesi) | 3 dosya | Yerine akış alanı (flow field) gelir; küçük ölçekte yedek |
| `RearLife` | `scripts/world/rear_life.gd` (773) | Sur içi artçı düzen: kameraya yakın R askeri çoklu ağ figüründen çıkarıp gerçek iskeletli askere çevirir; uzakta figürler poz döngüsünde | sur bölümleri | **Tam karakter ↔ MultiMesh geçişi zaten burada**: D2'nin "en yakın N tam asker" kuralının çekirdeği |
| `CityLife` | `scripts/world/city_life.gd` (1702) | Eski dünyada oyuncunun ≈90 m çevresinde akan siviller (satıcı, hamal, devriye) | eski şehir | Kum havuzunda sivil katmanı (D5–D6) |
| `IstHayatYakin` | `scripts/world/ist/hayat_yakin.gd` (1672) | v2 karşılığı: oyuncunun çevresinde gerçek kişiler, yaşayan sokaklar | v2 hub'ları | Aynı; birlik katmanından bağımsız |
| `SiegeChaos` | `scripts/level/siege_chaos.gd` (463) | Son hücumda sur içi kargaşa: yedekler gediğe koşar, yaralılar ve kaçanlar geri, haberciler | 44b | Tepki takımı (D3): koşuşma, geri dönme |
| `WallFight` | `scripts/level/wall_fight.gd` (544) | Surdaki savaş işleri: kaynar yağ kazanları, taş atanlar, merdiven itenler | sur bölümleri | Kuşatma araçları (D4) |
| `Unclip` | `scripts/npc/unclip.gd` (655) | Karakterler nesnelere gömülmesin: doğduktan sonra kendini denetler, en yakın boş yere kayar | her yer | Aynen kullanılır |

## 2. Dövüş (oyuncu merkezli)

| Modül | Dosya (satır) | Ne yapar | D2'de |
|---|---|---|---|
| `Duelist` | `scripts/combat/duelist.gd` (1862) | Kılıçlı rakip: yönlü dövüş (sol/sağ/üst), muhafız yönü, tepki süresi, kalkan, tekme | Yalnız oyuncu göz hizasında savaşırken (planla aynı) |
| `Melee` | `scripts/combat/melee.gd` (757) | Oyuncunun düellosu çevresinde iki tarafın gerçek çarpışması; bir `Player` ister, oyuncuya en çok 2 | Birlikler arası çarpışmaya uymaz; yerine **istatistiksel temas hattı çözücüsü** |
| `WaveRunner` | `scripts/combat/wave_runner.gd` (312) | Dalgalı çarpışma: rakipler giriş noktasından bölük hâlinde koşarak gelir | Doğma ve takviye kalıbı olarak örnek |
| `StoryDuel` | `scripts/combat/story_duel.gd` (185) | Hikâyede düello, oyuncunun gerçek canıyla | Değişmez (hikâye) |
| `Assault` | `scripts/level/assault.gd` (1695) | Son hücum: kara surları önünde savaş kalabalığı (LandWalls düzeni, gedik x=0) | Sahne ve görünüş kaynakları (uzak siluet ağları `soldier_mesh/defender_mesh`) |
| `CannonCrew` | `scripts/combat/cannon_crew.gd` | Oyuncunun top doldurma mini oyunu | Birlik topçusu için yeni: doldur–ateş döngüsü + balistik gülle |
| `Gunner` | `scripts/combat/gunner.gd` | Yalnız oyuncuya nişan alan tüfekçi | Birlik tüfekçisi yeni; uyarı/atılma oyuncu için kalır |

## 3. Kalabalık görünüş katmanları (çizim)

| Katman | Dosya | Ne yapar | Ölçüm sahnesindeki kip |
|---|---|---|---|
| `Crowd` | `scripts/npc/crowd.gd` (351) | Karakterin pişmiş donmuş kopyası, MultiMesh, 64 m hücre, 150 m ötesi siluet, disk önbelleği | **donuk** |
| `PoseCrew` | `scripts/level/pose_crew.gd` (295) | Her poz bir MultiMesh; kişi o an yalnız kendi pozunun ağında (sıkı yuva); döngüler: archer, cover, lean, thrust, throw, pass | **poz** |
| `NightArmy` | `scripts/level/night_army.gd` (239) | Dört karelik koşu (run_a, run_m, run_b, run_m) + çömelme; her kare dönüşüm yazılır | **koşu** (aynı yöntem, sıkı yuvayla) |
| `Soldier` / `Person` | `scripts/npc/soldier.gd`, `person.gd` (1482) | Tam karakter: Rig, kumaş (Kumas), yüz, silah | **tam** |

## 4. Rig: hazır pozlar ve işler (`scripts/npc/rig.gd`)

- **Pozlar (28):** yüz ifadeleri (happy, angry, surprised, sad, worried, skeptic); koşu `run_a/run_m/run_b` ve meşaleli
  `run_ta/run_tm/run_tb`; leap, climb_a, climb_b, aim, fall, lean_down, thrust_a, thrust_b, throw_up, throw_down, dead,
  crouch, stretch_up, stretch_pull, stretch_low.
- **İşler (27):** carry, chop, dig, doze, fall, fly, halay, halay_lead, hammer, hands_behind, hold_paper, hover, paint,
  push, read_ground, ride, row, saw, sit, sit_astride, sit_ground, stir, sweep, swim, whittle, write, write_desk.
- MultiMesh'e pişirilebilen her poz ve iş birliğin uzak katmanında kullanılabilir (`Crowd._pose`).

## 5. D2 için eksikler (yeni yazılacak)

1. **Veri odaklı asker kaydı:** dizilerde konum, hız, yön, taraf, birlik, rol, can, moral, yorgunluk, durum. Sabit
   10 Hz karar adımı, kare başına ara değer, tohumlu rastgele.
2. **Uzamsal ızgara:** komşu ve düşman araması, iç içe girmeyi önleme.
3. **Akış alanı ve düzen:** birlik hedefine yol; saf, kare, dağınık, kama düzenleri.
4. **Birlik durumları (fayda puanıyla):** bekle, ilerle, saldır, siper al, tut, geri çekil, bozgun, toplan.
5. **Çözücüler:** temas hattında istatistiksel yakın dövüş; ok ve tüfek yağmuru; top balistiği ve sur hasarı.
6. **Tam ↔ MultiMesh geçişi:** `RearLife`'ın yöntemi genelleşir. N (aynı anda tam karakter sayısı) ölçüm sahnesinin
   sahibinin makinesindeki sonuçlarından belirlenir.

## 6. Ölçüm sahnesinden bulgular (kapta)

- **Pişmiş asker modeli en ayrıntılı katmanda ≈ 20 bin üçgen** (Crowd yakın ağı; Godot uzakta kaba katmana iner).
  Plandaki asker bütçesi 1,5–3 bin üçgen: G-model'in asker örneği bunu hedeflemeli.
- **Tam karakter pahalı:** 250 tam asker ≈ 10 bin düğüm ve ≈ 14 bin çizim çağrısı. 1000 tam asker ≈ 45 bin düğüm; kurulumu
  başsız kapta ≈ 14 sn.
- **Uyumluluk (OpenGL) çizicisinde** binlerce tam karakterde "global shader instance" sınırı aşılıyor (kumaşın kişi
  başı gölgelendirici değişkenleri, `Kumas`). Forward+ (Vulkan) sınırı çok daha yüksek. Sahibinin makinesindeki ölçüm
  bunu da gösterecek.
