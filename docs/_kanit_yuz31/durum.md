# G31 durum: SÜRÜYOR

Taban `wip/b137` 18036cdd9; dal `wip/yuz31`.

## Faz 0: TAMAM
- **Yöntem kararı (KARARLARIM 1): kemik.** Head'in çocuğu 7 kemik: `Jaw` (çene menteşesi: kulak önü, burun–ağız
  arası yükseklik), `Agiz_R/L` (dudak köşeleri), `Kas_R/L` (kaş ortası), `Kapak_R/L` (göz kapağı, göz ortasının
  0,55 ipd gerisinde döner). İfade adları (`agiz_ac`, `agiz_o`, `agiz_e`, `gulumse`, `uzgun`, `kas_kalk`, `kas_cat`,
  `goz_kirp`, `alay`) bu kemiklerin POZLARI (`scripts/npc/g_deri_yuz.gd` POZ = `tools/yuz/sayfa.py` POZ). Morph yok:
  blend shape olmadığından GDeri ağ yolunda kayıp yok, ek çizim geçişi yok, iki ağ düzenine gerek yok (DÜZELTME 2/4).
- **Araç `tools/yuz/`** (numpy/scipy/PIL, GLB yerinde; kaynak HER ZAMAN tabandaki temiz git kopyası → tekrar koşulabilir):
  - `bul.py`: önden dokulu z-tampon çizimi (512²) + geometri. Burun ucu = baş bandında en öne çıkan, ten renginde,
    yana yayılmayan (siper değil) çıkıntı; göz = koyuluk × çukurluk × ak; kaş = gözün üstünde en koyu satır; ağız =
    diş bandı / dudak kırmızılığı / koyu çukur satırı (öngörü burun + 0,29 u). Ağız genişliği dudak bandının uzanımı.
  - `yuz.py`: nirengi → kemikler, ağırlıklar (Head ağırlığından pay; Head < 0,5 köşeye yüz ağırlığı verilmez; 4 etki,
    en küçüğü atılıp normalleşir), **dudak yarığı** (köşeden köşeye kaynaşık köşe grafında en kısa yol; bedel
    uzunluk × doku koyuluğu × hedef eğriden sapma; yoldaki her iç köşenin yelpazesi yol kenarlarıyla ikiye bölünür, alt
    parça köşe kopyası kullanır → yırtık yok), **koyu kırmızı ağız içi perdesi** (dinlenmede çökük; üst sıra Head, alt sıra
    alt dudakla aynı mercek ağırlığı), **göz kapağı yaması** (göz başına 4 parça, dinlenmede çökük, göz–kaş arası ten
    rengi). Çene ağırlığı dudak hizasında mercek biçiminde köşelere söner (köşe kıpırdamaz), çenede yanlara çene
    genişliğinde söner. Model başına **+20..+36 üçgen** (ölçüt ≤ +60), köşe +40..+60.
  - `kapak_denetim.py` (KARAR 2): kapak kapalıyken göz kutusunun ≥ %70'i kapakla örtülü (önde görünür) mü.
  - `sayfa.py`: Python ifade sayfası (doğrusal deri; oyundaki POZ tablosuyla aynı).
  - `veri.py` → `scripts/npc/g_deri_yuz_veri.gd`; `duygu_pisir.py` → `scripts/npc/yuz_duygu.gd`.
  - Ölçüler ve elle nirengi: `tools/yuz/olcu.json` (`elle`: 512'lik önden karede piksel).
- **5 pilot** (fatih, giustiniani, tolga, hikmet, asker_yeniceri): nirengi kareleri `kare/nirengi/`, ifade sayfası
  `kare/ifade/pilot5_python.png` (önden + 3/4, nötr + 9 ifade). Pilotların hepsinde dudak yarığı, koyu ağız içi ve
  kapak çalışıyor; dikiş/yırtık yok.
- **Boyalı ifade taraması**: bütün kadro gözle (önden kare) tarandı; `model_iste.md` (30 model: 20 sırıtma/gülümseme,
  8 çatık/kalkık kaş, 2 kısık/kapalı göz). Oyunda: boyalı sırıtmada `gulumse` 0, `alay` ≤ 0,3, `uzgun` ≤ 0,4,
  `kas_cat` ≤ 0,5; boyalı kaşta `kas_cat` ≤ 0,5, `kas_kalk` ≤ 0,6.
- Ölçülen: Python önizlemede pilotlarda `agiz_ac` tam açık çene inişi boyun ≈ %2'si (Godot denetimi Faz A'da).

## Faz A: SÜRÜYOR
- Bütün kadro (148): 146 yüzlü, 2 yüz yok (`robot_stajyer`: ekran yüz; `aksemseddin`: ağız bölgesi boyun ağırlıklı,
  Head < 0,5). Elle doğrulanan/düzeltilen 37 model (önemli 20 dahil); 120 modelde kapak denetimi geçti (kırpma açık),
  26'da kırpma yok (kötü kırpma hiç olmamasından kötü).
- GDeri kancaları (`g_deri.gd`): yüz kemikleri dinlenmeye çekilmez (`zk`), `_process` başında yüz güncellemesi
  (seyreltme ve "pivot kıpırdamadı" dönüşünden önce), ağ önbelleği anahtarına GLB imzası (boyut + md5) ve yüklemede köşe
  sayısı karşılaştırması (DÜZELTME 3). Çalışma kodu `g_deri_yuz.gd` (DÜZELTME 14).
- `hud.gd` tek ek: `simdiki` (konuşan kişi, anahtar, süre, sesli mi) + `satir_konum()` (DÜZELTME 6).
- Bekleyen: Godot içe aktarımı (ilk tam içe aktarma bellek yüzünden kesildi; ses ve belge klasörleri geçici
  `.gdignore` ile dışarıda), oyun motorunda ifade sayfası ve konuşma kareleri, testler.
