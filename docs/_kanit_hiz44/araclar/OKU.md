# HIZ 44 ölçüm araçları (oturumun geçici klasöründen)

Betiklerin başındaki `S=/tmp/claude-0/…/scratchpad` satırını kendi çalışma klasörünle değiştir. `$S/godot/godot`: Godot 4.4.1 düzenleyicisi;
`$S/gdcpp/godot-cpp-godot-4.4.1-stable`: godot-cpp (`yayin.sh` indirip özetini denetliyor).

| dosya | iş |
|---|---|
| `sabit.sh`, `cev.sh` | betik sabitlerini dök, C++ üret (`URETIM=dizin`) |
| `cift.sh ad sen=… mod…` | iki yol aynı anda, kemik kemik kıyas (`KIT=kitaplık`) |
| `kapi158.sh kit etiket [paralel]` | 158 model × karma + tırmanma |
| `resim.sh ad sen=… adim=N` | iki yolun kareleri, piksel piksel (xvfb) |
| `oran.sh "yuru konus" 16 200` | iki yol aynı anda, süre oranı. Yük > 3 ise sayı güvenilmez |
| `ab.sh kit1 kit2 …` | iki kitaplığı kıyasla |
| `liste.sh etiket kök` | sınama listesi (`GDERI_HIZ_KIT` verilirse yerel yol) |
| `bolum.sh`, `win.sh`, `win_y.sh` | tek bölüm; Windows ikilisi wine altında (`TMPDIR` boş olmalı) |
| `olcb.sh`, `ornek3.py`, `islev.py`, `art.py` | `-DHIZ_OLC -g1` derlemesiyle çağrı sayımı ve örnekleme (`HIZ_ORNEK=dosya`) |
| `agac.gd.txt` | bir kişinin düğüm sayısı |
| `motor_modulu/` | paketleme A denemesi: motora gömen modül. **Derlemesi bitmedi, hiç çalışmadı** |
