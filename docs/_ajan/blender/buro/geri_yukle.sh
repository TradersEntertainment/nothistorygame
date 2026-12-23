#!/bin/bash
# geri_yukle.sh : boş kapta tur 6'yı kaldığı yerden sürdürmeye hazırlar (23 Aralık duruşu). Boş kapta denenmedi; adımlar tek tek de çalışır.
S=/home/user/nothistorygame; B=$S/docs/_ajan/blender/buro; A=$B/ara
bash $B/kur_yeni_kap.sh                                   # Blender, Godot, kaynaklar, desenler, /root/is/kucuk (~3 dk)
mkdir -p /root/is/{dn,w,capa} /root/is/blender/buro/{out,log,d,kut_out}
cp -p $A/out/* /root/is/blender/buro/out/ && xz -df /root/is/blender/buro/out/*_yayin.exr.xz      # pişmiş dokular, bitmiş ışıklar
cp $A/capa/* /root/is/capa/; cp $A/kor/* /root/is/w/      # kör setin çapaları (c1 8,5 · c2 8 · c4 7) ve eski set anahtarları
cp $B/arac/hat/*.{sh,py,md} /root/is/; cp $B/arac/hat/dn/* /root/is/dn/; chmod +x /root/is/*.sh
[ -d /root/is/kucuk_A ] || cp -r /root/is/kucuk /root/is/kucuk_A       # oda deneme projesi (kareler burada çekilir)
# koridor deneme projesi (tam Bureau): kucuk_A + öbür model klasörleri
if [ ! -d /root/is/kucuk_K ]; then cp -r /root/is/kucuk_A /root/is/kucuk_K; for d in buro mekan2 esya seri arsiv; do cp -r $S/assets/models/g/$d /root/is/kucuk_K/assets/models/g/; done
  cp $S/assets/models/g/katalog.json /root/is/kucuk_K/assets/models/g/; cp $B/kucuk/koridor_kare.* /root/is/kucuk_K/tests/_buro2/; sed -i 's#^run/main_scene=.*#run/main_scene="res://tests/_buro2/koridor_kare.tscn"#' /root/is/kucuk_K/project.godot; fi
echo GERI_YUKLENDI
