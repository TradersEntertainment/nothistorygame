#!/usr/bin/env bash
# ortak_al.sh (yazan S1): ist3d ailesinin (P4, P5, P15, P16) istediği ortak dokuları KENDİ ağacında üretir: assets/ist3d/doku/*
#   tools/ist3d/ortak_al.sh <boş çalışma klasörü>      (yaklaşık 6 dakika, 4 çekirdek; numpy, scipy ve Pillow ister)
# Dokular kayda girmez (sahibi P6; .git/info/exclude'a yazılır). Zincir P6'nın yenile.sh'ıyla aynıdır:
#   P1 55592ab0 (geçerli gövde; ANA_KARAR 3) katman.py → otur.py → tools/ist3d/doku.py → palet eki.
# mstrbought herkese açık ve SALT OKUNUR. Ardından: godot --headless --path . --import   (eğim dokusunun BC7'si 3 dakika sürer)
set -e
[ -n "$1" ] || { sed -n 2,7p "$0"; exit 2; }
mkdir -p "$1"; A="$(cd "$1" && pwd)"; cd "$(dirname "$0")/../.."; OYUN="$PWD"; PY="${PYTHON:-python3}"
"$PY" -c "import numpy, scipy, PIL"
al() {   # al <pN> <kayıt ya da dal> <yollar…>
  local p="$1" k="$2" d="$A/$1"; shift 2; mkdir -p "$d"
  [ -d "$d/.git" ] || { git -C "$d" init -q; git -C "$d" remote add origin https://github.com/tradersentertainment/mstrbought
    git -C "$d" config remote.origin.promisor true; git -C "$d" config remote.origin.partialclonefilter blob:none; git -C "$d" config gc.auto 0; }
  git -C "$d" fetch -q --filter=tree:0 origin "wip/ist3d-$p"
  git -C "$d" sparse-checkout set --no-cone "$@"
  [ "$k" = dal ] && k=FETCH_HEAD
  git -C "$d" checkout -q --detach "$k"; echo "$p $(git -C "$d" log -1 --format=%h)"
}
al p1 55592ab0 /devir/ist3d/p1/arac/ /devir/ist3d/p1/cikti/ /devir/ist3d/ortak/ref/
al p2 dal '/devir/ist3d/p2/cikti/uzak_sur_*'
al p4 dal '/devir/ist3d/p4/cikti/uzak_ev_*'
al p5 dal '/devir/ist3d/p5/cikti/dunya_31o*' '/devir/ist3d/p5/arac/*.py'
mkdir -p "$A/is/kat" "$A/is/katbc"
( cd "$A/p1/devir/ist3d/p1/arac"; KAT="$A/is/kat" OMP_NUM_THREADS=1 "$PY" katman.py; P1_IS="$A/is" "$PY" otur.py )
grep -qs "^assets/ist3d/doku/" .git/info/exclude || printf 'assets/ist3d/doku/\nassets/ist3d/dunya/\n' >> "$(git rev-parse --git-path info/exclude)"
"$PY" tools/ist3d/doku.py "$A" "$A/is/katbc"
"$PY" -c "import sys; sys.path.insert(0,'tools/ist3d'); import tas_dil; tas_dil.palet_ek('assets/ist3d/doku/ist_palet.png')"
echo "ORTAKDOKU tamam: $OYUN/assets/ist3d/doku"
