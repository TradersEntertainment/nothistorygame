#!/usr/bin/env bash
# DERLEME LİSTESİNİ YENİLE: bash alet/kaydet.sh [çıktı=<proje>_cikti]  (gölgelendirici, ışık ya da motor değişince; yaklaşık 2 dakika)
# Demoyu kayıt kipinde baştan sona oynatır (?kayit=1); motorun derlediği metinleri ve hangisinin çizildiğini kabuk/derleme.json.gz'ye yazar.
P=$(cd "$(dirname "$0")/.." && pwd -W); C=${1:-${P}_cikti}; AD=kayit_${P##*/}; K=C:/oyun/kare/web/${AD}_derleme.png
rm -f $K; bash C:/oyun/arac/web_kare.sh "${C#C:/oyun/web/}/index.html?bot=1&dil=tr&kayit=1" --ad=$AD --sn=${SN:-200} 2>&1 | grep -E "HATA|OLC (ISITMA|HAZIR|KAYIT|DERLE)"
[ -s $K ] || { echo "KAYIT GELMEDI"; exit 1; }
mv -f $K $P/kabuk/derleme.json.gz && cp $P/kabuk/derleme.json.gz "$C/derleme.sik" && ls -la $P/kabuk/derleme.json.gz
