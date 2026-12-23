import sys,subprocess; from PIL import Image
out,tip,ks,e1,e0=sys.argv[1:6]; I=[]
for a in sys.argv[6:]:
    subprocess.run(['python3','sr.py','k/_t.png',tip+'_'+a,'tam',ks,e1+','+e0]); I.append(Image.open('k/_t.png').convert('RGB'))
w=max(i.size[0] for i in I); o=Image.new('RGB',(w,sum(i.size[1] for i in I))); y=0
for i in I: o.paste(i,(0,y)); y+=i.size[1]
s=min(1,1900/w); o.resize((int(w*s),int(y*s))).save(out)
