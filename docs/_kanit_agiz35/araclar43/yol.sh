# yol.sh <model> <uzak> <say> [ek]
cd /home/user/nothistorygame; timeout 100 /opt/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --path . res://tests/_agiz35/yol.tscn -- --model=$1 --uzak=$2 --say=$3 $4 $5 $6 2>&1 | grep "YOL35\|^  \|SCRIPT\|KARE\|SES"
