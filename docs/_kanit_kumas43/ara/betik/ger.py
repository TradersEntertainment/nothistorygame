import glob,re,sys,os
S='/tmp/claude-0/s/986356826775/scratchpad/%s/'%sys.argv[1]; n=0
for f in sorted(glob.glob(S+'*.log'),key=os.path.getmtime):
    t=open(f).read()
    if ' en kötü' not in t: continue
    n+=1; r=[(h,float(a),float(b)) for h,a,b in re.findall(r'(\w+)=([\d.]+)>([\d.]+)',t)]
    ad=re.search(r'(α[-\d.]+ diz[\d.]+|DEĞİŞMEDİ) +en kötü \w+ %([\d.]+)(?: > (\w+) %([\d.]+) göz %([\d.]+) yama %([\d.]+))?',t)
    q=sorted([(b-a,h,a,b) for h,a,b in r if b>a+.2 or (h in('dur','konus') and b>a+.05)],reverse=True)
    if ad[1][0]=='D': print('%-18s değişmedi %s'%(os.path.basename(f)[:-4],ad[2])); continue
    if q or float(ad[4])>float(sys.argv[2]): print('%-18s %s %s>%s(%s) göz %s yama %s |'%(os.path.basename(f)[:-4],ad[1],ad[2],ad[4],ad[3],ad[5],ad[6]),' '.join('%s %.2f>%.2f'%z[1:] for z in q[:5]))
print(n)
