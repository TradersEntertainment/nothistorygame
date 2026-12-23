#!/usr/bin/env bash
# yalnız kendi başlattığım sunucuyu PID ağacıyla durdur
agac() { for c in $(pgrep -P $1); do agac $c; done; kill $1 2>/dev/null; }
for f in "$@"; do p=$(cat $f/pid); [ -n "$p" ] && agac $p; mv $f/pid $f/pid.eski; done
