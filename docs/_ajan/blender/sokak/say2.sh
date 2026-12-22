cd /root/is/blender/sokak; /root/is/v/bin/python say.py $1 2>&1 | grep -v "^$" | head -${2:-1}
