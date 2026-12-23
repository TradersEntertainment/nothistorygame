f='/home/user/nothistorygame/docs/_kanit_kolel38/durum.md'
s=open(f).read().rstrip('\n')
s+="\n"+open('/tmp/claude-0/s/752809200498/scratchpad/satir.txt').read().strip()+"\n"
open(f,'w').write(s)
