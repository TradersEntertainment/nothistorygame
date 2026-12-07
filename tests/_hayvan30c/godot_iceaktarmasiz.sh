#!/usr/bin/env bash
# G30c: tests/run_tests.sh'in GODOT'u için sarmalayıcı: `--import` çağrısını atlar (bu makinede içe aktarma süreci bellek
# sızdırıp öldürülüyor ve dört parça aynı anda içe aktarınca bellek bitiyor: DÜZELTME 15 "ilk içe aktarma tek süreç");
# öbür bütün çağrılar gerçek Godot'ya aynen gider. GODOT_GERCEK: gerçek Godot yolu.
for a in "$@"; do
  if [ "$a" = "--import" ]; then
    exit 0
  fi
done
exec "${GODOT_GERCEK:?GODOT_GERCEK yok}" "$@"
