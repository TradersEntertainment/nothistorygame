#!/bin/bash
cd /root/is/blender/garaj
nice -n 4 ../v/bin/python pisir.py duvar_on_acik 2048 1024 2>&1 | grep -E "^(UV|PIS|BITTI)|rror|line" --line-buffered >> onduvar.log
nice -n 4 ../v/bin/python gi_temiz.py >> onduvar.log 2>&1
echo ONDUVAR_BITTI >> onduvar.log
