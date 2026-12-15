# G34b — yöntem (yere basma 2. tur)

Taban `wip/taban35` 9634d267. G34'ün yöntemi: [`../_kanit_ayak34/yontem.md`](../_kanit_ayak34/yontem.md). Bu tur:

## Dosyalar
- `scripts/npc/g_ayak.gd`: merdiven kesiti (`_kesit_yer`), eğim/basamak ayrımı (`_egim_y`), modelin ağından ayak boyu
  (`ayak_olcu`), salınan ayağın burnu, inişte yerine yaklaşma, dönüşte iniş yeri/ayrım/yay (`a_yan`), diz yönü
  (`diz_yonu`), adımın aynı karede kalkması (`_adim_kare`), "yerdeki ayak kaymaz" (`YUKSEL`), iki ayak havadayken duruşa
  geçiş, görünen ağın zemini (çarpışma yoksa), zemin tazelemesi 0,3–0,4 sn.
- `scripts/npc/klip_duzelt.gd` (YENİ): klip başına ölçülmüş öne eğiklik/kalça inişi düzeltmesi (eşik aşılmazsa hiçbir
  şey yapmaz). `g_deri.gd`'de tek çağrı satırı (katman 1, `_hip_sabitle`'den sonra).
- `scripts/npc/g_deri.gd`: yalnız G34 ayak satırları: `a34`'e animasyonun ayak dönüşü, bacak IK'sına diz yönü, ve
  klip düzeltmesinin tek çağrısı.
- `scripts/npc/unclip.gd`: `mesh_floor_y` (görünen ağın en yüksek yüzeyi; ağ başına üçgen ızgarası, 8 m'lik aday ızgarası).
- `scripts/npc/ayak_denet.gd`: kayma ve hız taşıyıcı (ebeveyn) uzayında; iki ayak da çarpışma zeminine değmiyorsa
  görünen ağın yüzeyi; "ayak_kok_havada/gomuk" ayrımı; bacağı bebekten olan (GDeri _wa 0) kişi "is";
  tanı (`AYAKKAYMA_TANI=1`: satırın yanında ebeveyn, GAyak durumu, ayakların altındaki çarpışmalar ve ağ).
- `tests/check_keys.py`: `OS.get/has/set/unset_environment("…")` argümanı metin anahtarı sayılmaz.
- `tests/_ayak34/sahne.gd` (test aracı): işaret ayak kalktığı karede silinir (G34'te 0,05 sn gecikmeli: kalkmış ayağın
  işareti bir iki kare yerde kalıyor, inceleyiciler kayma sanıyordu); merdivende yan kamera basamağın yan yüzünün
  üstünden (alçak kamerada basamağın yan duvarı ayağı örtüyordu); `EGIKOLC=1` (gövde eğikliği ve baş yüksekliği ölçüsü),
  `GOVDEKAM=1` (sol kamera bütün gövde). Taban ve son çekimler aynı araçla.
- `tests/_ayak34b/`: `klip_olc.tscn` (kadro modellerinin klip ölçüsü), `bak.tscn` (bölümde bir noktaya bakan tek kare +
  çevredeki kişilerin AYAKTANI satırı).

## Taban kopyası
`git archive 9634d267` + aynı `.godot` içe aktarma önbelleği + izlenmeyen `.import` dosyaları, sesler `.gdignore` ile
dışarıda (G34'ün yaptığı gibi). Taban taraması, taban videoları ve taban başarımı bu kopyada; test aracı (`sahne.gd`)
G34b sürümüne eşitlendi (aynı kamera ve işaret).
