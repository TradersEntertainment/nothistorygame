# dur1.sh <model> [aci] [sekil] [uzak]: yamalı GLB'yi duran karede çizer
SP=/tmp/claude-0/s/980901168020/scratchpad; mkdir -p $SP/g/d; cp $SP/g/q_$1.glb $SP/g/d/$1.glb; cd /home/user/nothistorygame
timeout 55 xvfb-run -a /opt/godot/Godot_v4.4.1-stable_linux.x86_64 --path . --rendering-driver opengl3 --resolution 400x400 res://tests/_agiz35/duran.tscn -- --glb=$SP/g/d/$1.glb --cikti=$SP/g/d/q$1.png --sekil=${3:-rest,A,E,O,U,S} --aci=${2:-0,35} --uzak=${4:-0.6} --boy=400 2>&1 | grep "KAYIT\|HATA\|SCRIPT"
