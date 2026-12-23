# kon.sh <ad…>: tam cümle önce/sonra + mp4
SP=/tmp/claude-0/s/980901168020/scratchpad; R=/home/user/nothistorygame; export GODOT=/opt/godot/Godot_v4.4.1-stable_linux.x86_64 PY=/opt/bvenv/bin/python
for a in "$@"; do bash $R/tests/_agiz35/konusma.sh cek /home/user/once $SP/kon/once $a; bash $R/tests/_agiz35/konusma.sh cek /home/user/y13 $SP/kon/sonra $a; bash $R/tests/_agiz35/konusma.sh bir $SP/kon/once $SP/kon/sonra $a $SP/kon/${a}_konusma.mp4; ls -la $SP/kon/${a}_konusma.mp4 | cut -c20-120; done; echo KON BITTI
