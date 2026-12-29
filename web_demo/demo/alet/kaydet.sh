#!/usr/bin/env bash
# DERLEME LİSTESİNİ YENİLE: bash C:/oyun/web/demo/alet/kaydet.sh  (gölgelendirici, ışık ya da motor değişince; yaklaşık 2 dakika)
# Demoyu kayıt kipinde baştan sona oynatır (?kayit=1); motorun derlediği metinleri ve hangisinin çizildiğini kabuk/derleme.json.gz'ye yazar.
P=C:/oyun/web/demo; C=${1:-C:/oyun/web/demo_cikti}; K=C:/oyun/kare/web/kayit_derleme.png
rm -f $K; bash C:/oyun/arac/web_kare.sh "${C#C:/oyun/web/}/index.html?bot=1&dil=tr&kayit=1" --ad=kayit --sn=${SN:-200} 2>&1 | grep -E "HATA|OLC (ISITMA|HAZIR|KAYIT|DERLE)"
[ -s $K ] || { echo "KAYIT GELMEDI"; exit 1; }
mv -f $K $P/kabuk/derleme.json.gz && cp $P/kabuk/derleme.json.gz "$C/derleme.sik" && ls -la $P/kabuk/derleme.json.gz
