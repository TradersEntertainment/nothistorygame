# kopya.sh <model…>: depodaki ağız dosyalarını ve modelleri y13'e gerçek kopya olarak yazar (bağ kırılır)
D=/home/user/nothistorygame; Y=/home/user/y13
k() { cp "$D/$1" "$Y/$1.yeni" && mv -f "$Y/$1.yeni" "$Y/$1"; }
cd $D
for f in scripts/npc/g_deri_yuz*.gd scripts/npc/lip_sync.gd scripts/npc/yuz_duygu.gd scripts/npc/g_deri.gd tests/_agiz35/*.gd tests/_agiz35/*.tscn tests/_agiz35/*.sh project.godot; do k "$f"; done
for m in "$@"; do for f in .godot/imported/$m.glb-*.scn .godot/imported/$m.glb-*.md5 .godot/imported/${m}_agiz35.png-* assets/models/g/kadro/${m}_agiz35.png assets/models/g/kadro/${m}_agiz35.png.import assets/models/g/kadro/$m.glb; do [ -f "$f" ] && k "$f"; done; done; echo KOPYA $*
