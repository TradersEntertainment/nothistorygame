# ag.sh : yeni.glb'ye gercek agiz (tools/agiz35, ayar.json "fatih") -> yeni_ag.glb + ag_doku.png; scripts/npc/g_deri_yuz_yama_veri.gd yenilenir
cd /d/oyun_gecici/FATIH; export PYTHONUTF8=1 YUZ_KADRO=C:/oyun/f2r/assets/models/g/kadro; P=C:/oyun/pisir/env/Scripts/python.exe; set -e
$P C:/oyun/ot/tools/agiz35/yama.py fatih --kaynak=D:/oyun_gecici/FATIH/yeni.glb --cikti=D:/oyun_gecici/FATIH/yeni_ag.glb --ornek=48 2>&1 | grep AGIZ35
sed -i 's/\r$//' C:/oyun/ot/scripts/npc/g_deri_yuz_yama_veri.gd
$P -c "
import json,struct
b=open('yeni_ag.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); v=j['bufferViews'][j['images'][1]['bufferView']]; o=20+n+8+v['byteOffset']; open('ag_doku.png','wb').write(b[o:o+v['byteLength']])"
$P agz_ciz.py yeni_ag.glb C:/oyun/kare/gece28/FATIH/z_ag2.jpg 2>&1 | grep -i error || true
