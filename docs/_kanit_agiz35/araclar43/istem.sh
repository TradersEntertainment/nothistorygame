# istem.sh <tur> <1|2>: kör eleştirmen istemi (istem.md metni + resim yolları)
SP=/tmp/claude-0/s/980901168020/scratchpad
python3 - $1 $2 <<'P'
import sys
SP="/tmp/claude-0/s/980901168020/scratchpad"
m=[l[2:].rstrip() if l.startswith('> ') else '' for l in open('/home/user/nothistorygame/docs/_kanit_agiz35/istem.md') if l.startswith('>')]
t='\n'.join(m); y=open(f'{SP}/t/{sys.argv[1]}/liste{sys.argv[2]}.txt').read().strip()
print(t.replace('klasör listeleme): …','klasör listeleme):\n'+y))
P
