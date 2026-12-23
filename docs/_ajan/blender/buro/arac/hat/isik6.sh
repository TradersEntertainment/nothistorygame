#!/bin/bash
cd /root/is; date -u; env -u GRUPLU -u HAM IS="zemin:1024:48
mob:1024:48
oda:1280:40
esya:1024:48
duvar:512:64
yer:384:64
kure,cekmece,kurucu,takvim:256:64
cita,damga,kol,saathalka:128:64" bash blender/buro/isik_takim2.sh 1; date -u; echo ISIK6_BITTI
