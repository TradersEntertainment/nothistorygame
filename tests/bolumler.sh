#!/usr/bin/env bash
# Bölüm listesi TEK YER: sahne klasöründen kendiliğinden çıkar (scenes/chapter*.tscn), yeni bölüm hiçbir test listesinde unutulmaz.
# Kullanım (oyunun kökünden):  source tests/bolumler.sh; CHAPTERS=($(bolumler))      hepsi, oynanış numarasına göre sıralı
#                              CHAPTERS=($(bolumler 0 15))                          bunlar dışında hepsi (nedenini çağıran yazar)
bolumler() {
  local f b
  for f in scenes/chapter*.tscn; do b=${f#scenes/chapter}; echo "${b%.tscn}"; done | sort -V | while read -r b; do
    case " $* " in *" $b "*) ;; *) echo "$b" ;; esac
  done
}
