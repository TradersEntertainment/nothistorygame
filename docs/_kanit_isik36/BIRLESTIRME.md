# G36 birleştirme notu

Yüzler, modeller, dokular, replik, denge, sahne düzeni ve hareket DEĞİŞMEZ; yalnız ışık değişir. A (kişiler) ile B (bütün
çevre) aynı anahtarla birlikte açılır. Kapatma: `GDERI_ISIK0=1` (yayınlanmış görünüş; hiçbir malzeme bağlanmaz).

## Yeni dosyalar (çakışmaz, olduğu gibi alınır)
| Dosya | İş |
|---|---|
| `scripts/level/isik.gd` | Tek merkez: denge tablosu (`DENGE`), malzemeleri ışıklı eşlerine bağlar, ortamı/güneşi küresel değerlere yazar |
| `scripts/shaders/isik.gdshaderinc` | Ortak işlevler: `is_l`, `T`, `Ti`, `is_ekle`, yarım küre ortam, ten, yaprak, toprak, lamba |
| `scripts/npc/kisi_ao.gd` | Kişinin kendi gölgesi: köşe başına örtme, iş parçacığında pişer, `user://isik_ao` önbelleği |
| `scripts/npc/temas_golge.gd` | Ayak altı temas gölgesi, lambalı yerde gövdenin yere ve yakın duvara düşen yumuşak gölgesi (tek MultiMesh), kişinin bastığı yerin rengi |
| `scripts/npc/temas_esya.gd` | Yere/tezgâha oturan eşyanın temas gölgesi (aynı MultiMesh'in satırları; ek çizim çağrısı yok) |
| `tests/_isik36/kare.gd`, `kare.tscn` | Kanıt karesi: aynı an, aynı kamera, önce/sonra; `--ilk` ilk çizim sürelerini yazar |

## Var olan dosyalarda değişen satırlar
| Dosya | Değişiklik |
|---|---|
| `project.godot` | Sonuna `[shader_globals]` bölümü: `is_t0`, `is_gun`, `is_ust`, `is_alt`, `is_sis` (5 vec4) ve `is_zemin` (sampler2D). Başka bölüm değişmez |
| `scripts/autoload/game_state.gd` | `_ready` içinde 1 satır: `preload("res://scripts/level/isik.gd").kur(self)` |
| `scripts/npc/g_deri.gd` | 2 satır: `const KisiAo := preload(...)` ve `_malzeme()` içinde `KisiAo.iste(m, ad, model, mi, i)` |
| `scripts/npc/kisi_isik.gd` | Malzemenin ışık ayarlarına artık dokunmaz; `kisi_isik` işaretini koyar, ShaderMaterial kodunun başına `//KISI_ISIK` yazar |

## Öbür ekiplerle uyum
- Kendi `light()` işlevi olan ya da içinde `is_l` geçen gölgelendirici ÇEVRİLMEZ: yeni İstanbul kiti (`is_l`/`T`/`Ti`) kendi ışığıyla
  kalır, iki kez uygulanmaz.
- Özgün `Shader.code` değişmez, `BaseMaterial3D` nesnesi ve özellikleri aynı kalır (`RenderingServer.material_set_shader`): malzemeyi
  sonradan değiştiren betikler (ıslaklık, `//YAMA_KENAR`, `albedo_color` geçişleri) çalışır. Bir özellik gölgelendirici türünü
  değiştirirse malzeme yeniden bağlanır.
- Yeni malzeme/sahne için yapılacak iş yok: ağaca eklenen her `GeometryInstance3D` kendiliğinden bağlanır.
- `unshaded`, ışımalı düz yüzeyler, gök ve duman/alev çevrilmez. Çarpan katman (`blend_mul`) yazan ekip `docs/_ajan/gorev/G36_ek1.md`
  6. maddeye uysun.
- **Örnek değişkeni (`instance uniform`) kullanılmaz:** gl_compatibility'de sınır 4096 öğe, ağ başına 16 öğe; 26'da taşma hatası verdi.
  Kişinin bastığı yerin rengi 32×32'lik `is_zemin` haritasından okunur (`temas_golge.gd` yazar).
- Aynı kodu taşıyan ayrı `Shader` nesneleri tek ışıklı eşi paylaşır (`isik.gd` `_es`; çevrilince aynı koda varanlar da: `_cikan`): kendi kopyasını kuran betikler derleme sayısını artırmaz.
- Çalışırken geçici değiştirilen sahne değerleri (hepsi `isik.gd`'de, özgün değer düğümün/ortamın `meta`'sında durur, `onceye_don()` geri
  koyar): iç mekân `OmniLight3D.omni_range` (`is_menzil`), güneşin `shadow_bias`/`shadow_normal_bias` (`is_pay`), gündüz `Environment`
  doygunluk/karşıtlık (`is_ayar`) ve gündüz pusu `fog_density` × 0,62 (`is_pus`; 0,03'ten yoğun sahne dumanına dokunulmaz).
- Ekran türeviyle (`dFdx`) kabartma normali kuran taş gölgelendiricilerinde eğim ~27° ile sınırlanır (`KABARTMA`; su hariç).
- Elde/masada ince açık yaprak (kâğıt, form) ışığı öbür yüzüne geçirir (`_ince`; malzemeye `is_yaprak` işareti koyar).
- Işıklar: yanında lambası olmayan en yakın alevin (`Flame.add`) yerine TEK paylaşılan gölgesiz ışık gelir (`AlevIsigi`, `isik.gd`'nin
  çocuğu). Doygun kırmızı (ikaz) lambanın payı 0,22'tür (`is_lamba`).
- `is_t0.y` artık yalnız 0/1 değil: 1'in üstü lambaların "havuz" payıdır (`is_havuz`). `son` sınayan kod `> 0.5` diye baksın.
- `is_ortam(ny)` kalktı; yerine `is_dik(ny, dy)` (gök payı). Dik yüzeyde açık havada göz hizasının altı yerden seken sıcak ışığı, üstü göğü daha çok alır; `mix(is_alt.rgb, is_ust.rgb, is_dik(...))`.
- `is_doy(e)`: lambanın dibindeki yüzey yumuşakça doyar (tavan ve duvar bembeyaz yanmaz). Yalnız kişi olmayan malzemede; kişinin kendi eğrisi var.
- Sürekli tarama kare başına en çok 0,5 ms (`TARA_US`; yeni bölümün ilk turunda 2 ms: 3'te ≈90, 13'te ≈220, 43o'da ≈300 kare sürer); ağaç yeniden aranmaz, giren düğümler listede tutulur.
- Çarpışma kutusu olmayan ince yatay levha (tezgâh üstü, raf tahtası) eşya gölgesi için katı sayılır (`temas_esya.gd` `_levha`). Yeni
  mekânda tezgâh kalınlığı 10 cm'yi geçmesin ya da çarpışma kutusu üst yüze kadar gelsin; yoksa üstündeki eşya gölgesiz kalır.
- Temas lekesinin çoklu ağ satırında dik eksenin boyu (1–10) derinlik payını taşır; satırı yazan kod 1'in altına inmesin (duvar sayılır).
- Duvarın 6-60 cm önünde asılı ince levha (askıdaki kumaş, perde, sancak) lambalı yerde arkasındaki duvara yumuşak gölge düşürür
  (`temas_esya.gd` `_asili`; duvarın görünen düz bir yüz olması şart: `temas_golge.gd` `_gorunen_duvar`). İstenmeyen nesneye
  `set_meta("is_golgesiz", true)`.
- Kişide lambanın payı yakında doyar (`isik_kodu`: `e *= 1.6 / (1.0 + 1.6 * parlaklık)`): yakın lamba beyaz kumaşı yakmaz. Sahne lambasını
  kişiyi parlatmak için güçlendirmek işe yaramaz; yerini değiştirin.
- Gündüz ortamının gücü bölümden bölüme ortak değere çekilir (`ORTAM_GUC` 0,135; güneş `GUNES_GUC` 1,3): sahnede `ambient_light_energy`
  değiştirmek gündüz görünüşünü az etkiler; şafak ve gün batımı (güneş 0,7 altı) sahnenin kendi değeriyle kalır.
- Pürüzü 0,35'in altında sabit yazan gölgelendirici SU sayılır: gövde rengi sönükleştirilir (`son(..., su)`).
- İçeride dik yüzeylerin ortamı göz hizasına göre tavandan yere söner (`is_yuk`): dışarıda etkisi yok.
- Bölüm bölüm ayar YOK. Denge `isik.gd` → `DENGE` (gunduz / gece / ic).
