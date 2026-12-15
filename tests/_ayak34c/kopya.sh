#!/usr/bin/env bash
# G34c: karşılaştırma için hafif proje kopyası (disk sınırlı: tam klon/worktree yok). Kopya dizininde her şey çalışma
# ağacına bağlantı (assets, sahneler, testler, .godot içe aktarma önbelleği KOPYA), yalnız scripts/ altında <commit>'te
# çalışma ağacından farklı olan dosyalar o commit'ten yazılır.
# Kullanım: [ANLIK=1] tests/_ayak34c/kopya.sh <commit> <kopya dizini>   (ANLIK=1: scripts/ ve tests/ commit'ten tam)
set -eu
C="$1"; D="$2"
K="$(cd "$(dirname "$0")/../.." && pwd)"
mkdir -p "$D"
cd "$K"
for e in $(ls -A "$K"); do
  case "$e" in
    .git|scripts|.godot) ;;
    *) ln -sfn "$K/$e" "$D/$e" ;;
  esac
done
# .godot: içe aktarma önbelleği (imported/ bağlantı; küçük dosyalar kopya: Godot yazar)
mkdir -p "$D/.godot"
for e in $(ls -A "$K/.godot"); do
  if [ "$e" = "imported" ]; then ln -sfn "$K/.godot/imported" "$D/.godot/imported"; else cp -a "$K/.godot/$e" "$D/.godot/"; fi
done
# scripts: dizin ağacı gerçek, dosyalar bağlantı; commit'te farklı olanlar o commit'ten
( cd "$K/scripts" && find . -type d ) | while read -r d; do mkdir -p "$D/scripts/$d"; done
( cd "$K/scripts" && find . -type f ) | while read -r f; do ln -sfn "$K/scripts/$f" "$D/scripts/$f"; done
if [ "${ANLIK:-0}" = "1" ]; then
  # Anlık görüntü: scripts/ ve tests/ commit'ten tam kopya (çalışma ağacında düzenleme sürerken uzun koşular için)
  rm -rf "$D/scripts" "$D/tests"
  git archive "$C" scripts tests | tar -x -C "$D"
  echo "kopya (anlık) $C -> $D"
  exit 0
fi
git diff --name-only "$C" -- scripts | while read -r f; do
  rm -f "$D/$f"
  if git cat-file -e "$C:$f" 2>/dev/null; then git show "$C:$f" > "$D/$f"; fi
done
echo "kopya $C -> $D: $(git diff --name-only "$C" -- scripts | wc -l) dosya commit'ten"
