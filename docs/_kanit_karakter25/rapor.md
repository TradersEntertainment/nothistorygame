# G25 raporu: kadro modelleri oyunun insanlarına (GDeri "deri" katmanı)

Dal: `wip/karakter25` (taban `wip/ist2-birlesik` 5aba7aac + `origin/wip/gkadro-paket` 63dc37f8 birleştirildi; 34 model).
Kod: `scripts/npc/g_deri.gd` (katman), `scripts/npc/g_deri_esleme.gd` (eşleme). Kancalar: `person.gd` +6 satır
(`gderi_p` görünüş sözlüğü, `_make_rig()` sonrası tek çağrı, preload), `soldier.gd` +1, `hikmet.gd` +1 (`Rig.new`
sonrası). `rig.gd`, `crowd.gd`, `pose_crew.gd`, `night_army.gd` DEĞİŞMEDİ (gerekmedi: Rig'in `_holding`, `_durus`,
`kumas` alanları okunuyor/kapatılıyor). `asker_olcum.gd`: ölçüm satırına model/kemik/aktarım süresi. `run_tests.sh`:
iki yeni test. Bayrak: `GDERI=0` ortam değişkeni ya da `--gderi=0` → bugünkü bebekler.

## Nasıl çalışıyor (kısa)
- Kanca `_ready` içinde yalnız gizlenecek ağların listesini alır ve kişiye `GDeri` çocuğu ekler. Model çözümü ve kurulum
  kişinin İLK `_process`'ine ertelenir (spk metası `add_child`'dan sonra konuyor). Bu yüzden `Crowd._bake`,
  `PoseCrew`, `NightArmy` gibi kişiyi kurup aynı karede ağlarını toplayan yollar modeli HİÇ görmez (T-pozlu beyaz ağ
  riski yok; madde 17) ve PortraitStudio ikizi `portrait_double` metasıyla atlanır (madde 19).
- Model `rig.body` pivotunun çocuğu (madde 8), −90° Y (madde 5), ölçek `rig.head` hizası − 0,15 m'nin modelin `Head`
  kemiğine oranı (madde 7; AABB değil). `rig.head` pivotu modelin başına çekilir. Bebeğin pivotları, `Wrist`/`Ankle`
  düğümleri kalır; kanca anındaki BÜTÜN ağlar gizlenir (Baked, ağız, fes düğümü, terlik, kravat…; madde 2); sonradan
  takılan eşya görünür kalır. Baş pivotuna sonradan eklenen ağ (DeadEyes, şapka çıkarınca takke) gizlenir: baş modelin.
- Malzeme: model başına önbellek (madde 21): toon, gölge almaz, kenar ışığı, `Props` konturu ölçeğe bölünmüş kalınlıkla
  (`next_pass` iskeletli ağda çalışıyor: karelerde kontur var). `birlik_yok` metası, kök adı `GDeriModel` (madde 20).
- **Katman 1** (yalnız yürüyen/koşan/duran, eli boş, işsiz, kilitsiz, konuşmayan, dik kişi; madde 10–11): modelin kendi
  `idle/standing_relax/look_around` (tohumlu geçiş), `walk/run` animasyonu; hız `Rig.speed`'den, modelin doğal hızı
  başta ölçülür (basan ayağın geriye kayma hızının ortancası). Hip'in animasyona göre sabit yatay farkı (ortalaması)
  çıkarılır, adım içi salınım kalır (madde 6). **Basan ayak kilidi**: ayak animasyonun en alçak noktasına indiğinde
  dünyada kilitlenir, bacak iki kemikli IK ile oraya uzanır, yetmezse topuk kalkar (kayan ayak testi bununla geçti).
- **Katman 2** (geri kalan her şey): Rig pivot dönüşleri kemiklere aktarılır (T-poz → "kollar aşağı" başvuru pozu başta
  bir kez; omurga dinlenmede, eğilme gövde pivotundan gelir). Kol: eşya tutan ya da iş yapan elde iki kemikli IK, el
  bebeğin avuç noktasına (eşya pivotta kalır; madde 12); uzun eşyada (mızrak, haç, kürek sapı) el sapın kol erimine
  düşen yerini tutar; asılı eşyada (kova, buhurdan) kol en çok %25 uzar. Bacak: IK ile bebeğin bileğine; oturan/çömelen
  kişide model kökü kalça farkı kadar iner.
- Aktarım karenin EN SONUNDA: `RenderingServer.frame_pre_draw` (başsızda sonraki karenin `process_frame`'i); iskelet
  aynı karede `NOTIFICATION_UPDATE_SKELETON` ile güncellenir (madde 9). Dış yazar algısı: kişinin `_process`'inden hemen
  sonra (GDeri kişinin çocuğu, ondan sonra işler) pivotlar kaydedilir; kare sonunda farklıysa 0,3 sn katman 2.
  Katmanlar arası 0,2 sn karışım; animasyonlar arası 0,2 sn.
- Seyreltme (madde 23): animasyon elle adımlanır; kameraya 22 m'ye dek her kare, 45 m'ye dek 2, ötesi 4 karede bir;
  görünmeyen kişide durur.
- `GDERIAUDIT_ADAY` (madde 15, yalnız otomatik testte, testi düşürmez): ayak–zemin (havada > 8 / gömük > 6 cm), katman
  1'de Hip–kök yatay (> 15 cm), eşyalı el–IK hedefi (> 6 cm), model başı–`rig.head` (> 25 cm).

__DOLDUR__
