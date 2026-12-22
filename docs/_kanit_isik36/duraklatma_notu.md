# Duraklatmada gövde kayması (G36 ek 2, madde 4)

**Belirti:** oyun duraklatılınca (`get_tree().paused = true`; `hud.gd:648` ve `:3370`, `photo_mode.gd:59` böyle yapar) o an yürüyen
kişilerin kalça kemiği kişinin kökünden uzaklaşmayı sürdürüyor. Menü uzun açık kalınca gövde metrelerce uzakta ya da parçalanmış görünür.

**Ölçüm** (Bölüm 13 `city`, `D13_N_MISSED_STRANGER` anı, sabit 30 kare/sn, sahnede görünen 42 kişi; ölçü: kalça kemiğinin dünya
konumu − kişi kökü, duraklatma anına göre fark):

| Duraklatmadan sonra (kare) | 5 cm'den çok kayan | En büyük sapma |
|---|---|---|
| +30 | 5 / 42 | 1,37 m |
| +150 | 5 / 42 | 6,29 m |
| +450 | 5 / 42 | 18,60 m |

Sapma kare başına yaklaşık 4–6 cm, doğrusal; öbür 37 kişi kaymıyor. Kayan beş kişinin o anki hareketi betikte okunamadı (alan adı
tutmadı); ilk gözlemde kayanlar yürüyenlerdi.

**Olası kök** (koddan okuma, düzeltmeyle sınanmadı): `GDeri._tum` `RenderingServer.frame_pre_draw`'a bağlı (`g_deri.gd:1614`), bu
sinyal duraklatmada da her çizimde gelir. `AnimationPlayer` ise durur, pozu yeniden yazmaz; `_son()` kalçaya bir önceki karenin
sonucunun üstüne pay ekler, birikir. Çekim betiği `_tum`'u söküp takınca (`tests/_isik36/kare.gd` `_dondur`) kayma görülmüyor.

**Yeniden üretme:** 13'ü aç (`--chapter=13 --autotest=city`), sokakta yürüyenler varken duraklatma menüsünü aç, 10 sn bekle, menüyü
kapat ya da fotoğraf kipinde yürüyen birine bak. Betikle: `get_tree().paused = true`, kare say, her `GDeri` için
`skel.global_transform * skel.get_bone_global_pose(_b["Hip"]).origin - kisi.global_position` değerini ilk kareyle karşılaştır.

**Düzeltme önerisi** (bu dalda yapılmadı): `_tum` başında `if (Engine.get_main_loop() as SceneTree).paused: return`. Duraklatmada
çalışması gereken sahne (fotoğraf kipinde poz değiştirme gibi) varsa ayrıca denenmeli. Işık değişikliğinden bağımsızdır.
